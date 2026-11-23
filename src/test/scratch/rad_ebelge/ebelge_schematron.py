"""e-Belge phase 3: runs the GİB schematron over the original and the re-written invoices.

The GİB schematron (e-FaturaPaketi/schematron) cannot run as shipped; three measured problems are
patched in a build copy, never in the source:

1. No queryBinding: SchXslt reads it as XSLT 1.0 and refuses ("query language 'xslt' is not
   supported"), while the rules use XPath 2.0. -> queryBinding="xslt2".
2. Nine "General Rules" (Main:84-113) sit outside any pattern. SchXslt drops them silently.
   -> wrapped in their own pattern "general".
3. <let name="type" value="efatura"/> is an unquoted path that yields an empty sequence; the rules
   treat that as e-Fatura. An e-Arşiv invoice needs 'earchive' (Açıklamalar.txt). -> a second build
   with value="'earchive'", used for ProfileID EARSIVFATURA.

Pass criteria (faz3-ubl-yazma.md section 6):
- a re-written sample adds no finding to its original's, and loses only findings about what the
  writer does not carry on purpose: the signature area (ext:UBLExtensions, kept by the host as
  original bytes) and xsi:schemaLocation (never written);
- HandBuilt.xml yields no finding.

Tools (test only, outside git): data\\tools\\Saxon-HE-12.9.jar, xmlresolver-5.3.3.jar and the
SchXslt 1.10.1 stylesheets extracted under data\\tools\\schxslt. Java 11+ is needed: RAD_JAVA,
JAVA_HOME or a JDK under Program Files.

Usage: python -I ebelge_schematron.py <data folder: src\\test\\data\\ebelge>
"""
import glob
import os
import re
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET

SVRL = '{http://purl.oclc.org/dsdl/svrl}'
CBC = '{urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2}'
MAIN = 'UBL-TR_Main_Schematron.xml'
HAND_BUILT = 'HandBuilt.xml'


def not_carried(finding):
    """A finding the re-written file may lose: it is about something the writer does not write."""
    return 'UBLExtensions' in finding or 'xsi:schemaLocation' in finding


def java_major(path):
    try:
        out = subprocess.run([path, '-version'], capture_output=True, text=True, timeout=30).stderr
    except OSError:
        return 0
    m = re.search(r'version "(\d+)(?:\.(\d+))?', out)
    if not m:
        return 0
    major = int(m.group(1))
    return int(m.group(2)) if major == 1 else major


def find_java():
    candidates = [os.environ.get('RAD_JAVA')]
    if os.environ.get('JAVA_HOME'):
        candidates.append(os.path.join(os.environ['JAVA_HOME'], 'bin', 'java.exe'))
    candidates += sorted(glob.glob(r'C:\Program Files\*\jdk-*\bin\java.exe'), reverse=True)
    candidates.append('java')
    for path in candidates:
        if path and java_major(path) >= 11:
            return path
    sys.exit('Java 11+ bulunamadi (RAD_JAVA ya da JAVA_HOME verin)')


class Saxon:
    def __init__(self, data):
        tools = os.path.join(data, 'tools')
        self.classpath = os.pathsep.join(os.path.join(tools, j) for j in ('Saxon-HE-12.9.jar', 'xmlresolver-5.3.3.jar'))
        self.pipeline = os.path.join(tools, 'schxslt', 'xslt', '2.0', 'pipeline-for-svrl.xsl')
        for path in self.classpath.split(os.pathsep) + [self.pipeline]:
            if not os.path.exists(path):
                sys.exit('Sematron araci yok: %s (faz3-ubl-yazma.md Bolum 6)' % path)
        self.java = find_java()

    def transform(self, source, stylesheet, output):
        cmd = [self.java, '-cp', self.classpath, 'net.sf.saxon.Transform',
               '-s:' + source, '-xsl:' + stylesheet, '-o:' + output]
        result = subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8', errors='replace')
        if result.returncode != 0:
            sys.exit('Saxon basarisiz: %s\n%s' % (' '.join(cmd), result.stderr[-3000:]))


def patch_main(text, earchive):
    text, n1 = re.subn(r'<sch:schema\b', '<sch:schema queryBinding="xslt2"', text, count=1)
    start, end = text.find('<!--General Rules-->'), text.find('<!-- Package -->')
    if n1 != 1 or start < 0 or end < start:
        sys.exit('Main sematron beklenen bicimde degil; yamalar uygulanamadi')
    text = text[:start] + '<sch:pattern id="general">' + text[start:end] + '</sch:pattern>\n\t' + text[end:]
    if earchive:
        text, n2 = re.subn(r'<let name="type" value="efatura"/>', '<let name="type" value="\'earchive\'"/>', text)
        if n2 != 1:
            sys.exit('type parametresi bulunamadi')
    return text


def compile_variants(saxon, data, build):
    source = os.path.join(data, 'schematron', 'src')
    compiled = {}
    for variant in ('efatura', 'earchive'):
        folder = os.path.join(build, variant)
        os.makedirs(folder, exist_ok=True)
        for name in os.listdir(source):
            shutil.copy(os.path.join(source, name), folder)
        main = os.path.join(folder, MAIN)
        with open(main, encoding='utf-8') as f:
            text = f.read()
        with open(main, 'w', encoding='utf-8', newline='') as f:
            f.write(patch_main(text, variant == 'earchive'))
        compiled[variant] = os.path.join(build, variant + '.xsl')
        saxon.transform(main, saxon.pipeline, compiled[variant])
    return compiled


def variant_of(path):
    profile = ET.parse(path).getroot().find(CBC + 'ProfileID')
    return 'earchive' if profile is not None and (profile.text or '').strip() == 'EARSIVFATURA' else 'efatura'


def run_set(saxon, compiled, build, name, folder):
    """Validates every invoice of folder; returns {file: [finding, ...]}."""
    stage = os.path.join(build, 'stage', name)
    out = os.path.join(build, 'svrl', name)
    for path in (stage, out):
        shutil.rmtree(path, ignore_errors=True)
    for path in glob.glob(os.path.join(folder, '*.xml')):
        target = os.path.join(stage, variant_of(path))
        os.makedirs(target, exist_ok=True)
        shutil.copy(path, target)
    for variant in os.listdir(stage):
        os.makedirs(os.path.join(out, variant), exist_ok=True)
        saxon.transform(os.path.join(stage, variant), compiled[variant], os.path.join(out, variant))
    findings = {}
    for path in glob.glob(os.path.join(out, '*', '*.xml')):
        root = ET.parse(path).getroot()
        items = []
        for kind in ('failed-assert', 'successful-report'):
            for e in root.iter(SVRL + kind):
                text = ' '.join(''.join(e.find(SVRL + 'text').itertext()).split())
                items.append('%s %s: %s' % (kind, e.get('location'), text))
        findings[os.path.basename(path)] = sorted(items)
    return findings


def main():
    data = os.path.abspath(sys.argv[1])
    build = os.path.join(data, 'schematron', 'build')
    saxon = Saxon(data)
    compiled = compile_variants(saxon, data, build)
    original = run_set(saxon, compiled, build, 'gib', os.path.join(data, 'gib'))
    rewritten = run_set(saxon, compiled, build, 'written', os.path.join(data, 'written'))
    failures = expected_losses = 0
    for name in sorted(set(original) | set(rewritten)):
        want = [] if name == HAND_BUILT else original.get(name)
        got = rewritten.get(name)
        if want is None or got is None:
            failures += 1
            print('== %s: %s' % (name, 'yazilmamis' if got is None else 'ozgun ornek yok'))
            continue
        added = [f for f in got if f not in want]
        removed = [f for f in want if f not in got and not not_carried(f)]
        expected_losses += sum(1 for f in want if f not in got and not_carried(f))
        if added or removed:
            failures += 1
            print('== %s' % name)
            print('\n'.join(['  + ' + f for f in added] + ['  - ' + f for f in removed]))
    total = sum(len(v) for v in original.values())
    dirty = sum(1 for v in original.values() if v)
    print('sematron: ozgun %d ornekte %d bulgu (%d ornek temiz degil); imza alani ve schemaLocation icin '
          'beklenen %d kayip; %d dosya karsilastirildi, %d farkli'
          % (len(original), total, dirty, expected_losses, len(rewritten), failures))
    sys.exit(1 if failures else 0)


if __name__ == '__main__':
    main()
