"""e-Belge phase 3: holds the written invoices against an independent reading.

RunEBelgeTests writes every re-written GİB sample and the hand-built invoice to data\\ebelge\\written.
ebelge_expected.py (Python ElementTree, not OmniXML) then dumps that folder. This script compares:

- each re-written sample's dump with the original sample's dump (gib\\expected.tsv): writing loses or
  changes nothing the model covers;
- HandBuilt.xml's dump with HandBuilt.model.tsv, the Delphi model it was written from: the five
  fields no GİB sample carries reach the XML under the right names.

Numbers ('N' rows) compare by value; text compares exactly.

Usage: python -I ebelge_compare.py <gib folder> <written folder>
"""
import os
import sys

HAND_BUILT = 'HandBuilt.xml'


def unescape(value):
    out, i = [], 0
    while i < len(value):
        if value[i] == '\\' and i + 1 < len(value):
            i += 1
            out.append({'t': '\t', 'n': '\n', 'r': '\r'}.get(value[i], value[i]))
        else:
            out.append(value[i])
        i += 1
    return ''.join(out)


def load_dump(path):
    """{file: {key: (kind, value)}} from an ebelge_expected.py output."""
    result = {}
    with open(path, encoding='utf-8') as f:
        for line in f.read().splitlines():
            name, key, kind, value = line.split('\t')
            result.setdefault(name, {})[key] = (kind, unescape(value))
    return result


def load_model(path):
    """{key: value} from RunEBelgeTests' TUblModelDump output."""
    with open(path, encoding='utf-8-sig') as f:
        return dict((k, unescape(v)) for k, v in (line.split('\t') for line in f.read().splitlines() if line))


def same(kind, want, got):
    if kind == 'N':
        try:
            return abs(float(want) - float(got)) <= 1e-9 * max(1.0, abs(float(want)))
        except ValueError:
            pass
    return want == got


def diff(expected, actual):
    """expected: {key: value}; actual: {key: (kind, value)} from the written XML."""
    lines = []
    for key, want in expected.items():
        if key not in actual:
            lines.append('%s: XML-de yok, beklenen [%s]' % (key, want))
        elif not same(actual[key][0], want, actual[key][1]):
            lines.append('%s: [%s] <> beklenen [%s]' % (key, actual[key][1], want))
    lines.extend('%s: XML-de fazla [%s]' % (key, actual[key][1]) for key in actual if key not in expected)
    return sorted(lines)


def main():
    gib, written = sys.argv[1], sys.argv[2]
    original = load_dump(os.path.join(gib, 'expected.tsv'))
    rewritten = load_dump(os.path.join(written, 'expected.tsv'))
    failures = 0
    for name in sorted(set(original) | set(rewritten) | {HAND_BUILT}):
        if name == HAND_BUILT:
            expected = load_model(os.path.join(written, 'HandBuilt.model.tsv'))
        else:
            expected = dict((k, v) for k, (_, v) in original.get(name, {}).items())
        lines = diff(expected, rewritten.get(name, {}))
        if lines:
            failures += 1
            print('== %s' % name)
            print('\n'.join('  ' + line for line in lines))
    print('%d dosya karsilastirildi, %d farkli' % (len(set(original) | {HAND_BUILT}), failures))
    sys.exit(1 if failures else 0)


if __name__ == '__main__':
    main()
