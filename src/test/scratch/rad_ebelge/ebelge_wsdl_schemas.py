"""Split the schemas embedded in a WSDL into standalone XSD files MSXML6 can load.

faz4-provider.md Section 13.1-2: the envelope test validates each request body against the WSDL's
types. Each xs:schema gets the namespace declarations it inherits from wsdl:definitions, and every
xs:import without schemaLocation gets one pointing at the sibling file. Writes <ns-index>.xsd and
index.txt (namespace TAB file) into the output folder. Usage: ebelge_wsdl_schemas.py <wsdl> <outdir>.

Izibiz (JAX-WS) keeps its schemas out of the WSDL, as ?xsd=N files saved next to it under the name
<service>_xsd_N.xsd. Mode "izibiz" copies each service's set into <outdir>/<service> with the remote
schemaLocation URLs pointed at the sibling files. Usage: ebelge_wsdl_schemas.py izibiz <wsdldir> <outdir>.
"""
import os
import re
import sys


def main(wsdl, out):
    text = open(wsdl, encoding='utf-8').read()
    root = re.search(r'<wsdl:definitions\b[^>]*>', text).group(0)
    root_ns = dict(re.findall(r'\sxmlns:([\w.-]+)="([^"]*)"', root))
    blocks = re.findall(r'<xs:schema\b.*?</xs:schema>', text, re.S)
    files = {}
    for i, block in enumerate(blocks):
        tns = re.search(r'targetNamespace="([^"]*)"', block).group(1)
        files[tns] = f'schema{i}.xsd'
    os.makedirs(out, exist_ok=True)
    for block in blocks:
        start = re.match(r'<xs:schema\b[^>]*>', block).group(0)
        own = set(re.findall(r'\sxmlns:([\w.-]+)=', start))
        extra = ''.join(f' xmlns:{p}="{u}"' for p, u in root_ns.items() if p not in own)
        tns = re.search(r'targetNamespace="([^"]*)"', start).group(1)
        body = block.replace(start, start[:-1] + extra + '>', 1)

        def locate(m):
            ns = m.group(1)
            return f'<xs:import namespace="{ns}" schemaLocation="{files[ns]}"/>' if ns in files else m.group(0)

        body = re.sub(r'<xs:import namespace="([^"]*)"\s*/>', locate, body)
        with open(os.path.join(out, files[tns]), 'w', encoding='utf-8') as f:
            f.write('<?xml version="1.0" encoding="utf-8"?>' + body)
    with open(os.path.join(out, 'index.txt'), 'w', encoding='utf-8') as f:
        for ns, name in files.items():
            f.write(f'{ns}\t{name}\n')
    print(f'WSDL SCHEMAS: {len(blocks)} -> {out}')
    return 0


IZIBIZ = {'auth': 'AuthenticationWS', 'efatura': '443_EFaturaOIB', 'earsiv': 'EIArchiveWS_EFaturaArchive'}


def izibiz(wsdldir, out):
    count = 0
    for service, prefix in IZIBIZ.items():
        target = os.path.join(out, service)
        os.makedirs(target, exist_ok=True)
        index = []
        for name in sorted(os.listdir(wsdldir)):
            if not (name.startswith(prefix + '_xsd_') and name.endswith('.xsd')):
                continue
            text = open(os.path.join(wsdldir, name), encoding='utf-8').read()
            text = re.sub(r'schemaLocation="https://[^"?]*\?xsd=(\d+)"',
                          lambda m: f'schemaLocation="{prefix}_xsd_{m.group(1)}.xsd"', text)
            with open(os.path.join(target, name), 'w', encoding='utf-8') as f:
                f.write(text)
            tns = re.search(r'targetNamespace="([^"]*)"', text).group(1)
            index.append(f'{tns}\t{name}\n')
            count += 1
        with open(os.path.join(target, 'index.txt'), 'w', encoding='utf-8') as f:
            f.writelines(index)
    print(f'IZIBIZ SCHEMAS: {count} -> {out}')
    return 0 if count else 1


if __name__ == '__main__':
    if sys.argv[1] == 'izibiz':
        sys.exit(izibiz(sys.argv[2], sys.argv[3]))
    sys.exit(main(sys.argv[1], sys.argv[2]))
