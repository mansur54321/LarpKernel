#!/usr/bin/env python3
"""Report kernels that firmware runs and this repository does not cover yet.

    monitor.py <dir with oneplus.json, realme.json, oppo.json> [--accept]

The JSON files come from https://github.com/luigimak/oem-kernel-build-version (data/).
Prints a Markdown report; prints nothing when there is no news.

Two checks:
- realme and OPPO: kernel versions with no generic file devices/GKI-<KMI>.<sublevel>.conf.
- OnePlus: a model, Android version and kernel version that monitor-seen.tsv does not list.
  --accept rewrites monitor-seen.tsv from the JSON, after the news has been dealt with.
"""
import collections
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent
SEEN = ROOT / 'monitor-seen.tsv'
# Versions no file can be written for, with the reason.
NO_FILE = {
    'android14-6.1.25': 'the SUSFS patch does not apply',
    'android17-6.18': 'SUSFS has no branch for this kernel line',
}
RELEASE = re.compile(r'^(\d+\.\d+)\.(\d+)-(android\d+)-')


def rows(path):
    """Yield (device, model code, Android version, KMI, kernel version) for firmware with a GKI kernel."""
    for r in json.load(open(path, encoding='utf-8')):
        m = RELEASE.match(r.get('kernel_release') or '')
        if r.get('ok') and m and str(r.get('android_version', '')).isdigit():
            line, sub, android = m.groups()
            yield r['device'], r['model'], int(r['android_version']), f'{android}-{line}', f'{line}.{sub}'


def main():
    args = [a for a in sys.argv[1:] if a != '--accept']
    if len(args) != 1:
        sys.exit(__doc__)
    db = pathlib.Path(args[0])
    out = []

    have = {p.stem[len('GKI-'):] for p in (ROOT / 'devices').glob('GKI-*.conf')}
    gaps = collections.defaultdict(set)
    for brand in ('realme', 'oppo'):
        for device, code, android, kmi, ver in rows(db / f'{brand}.json'):
            name = f'{kmi.split("-")[0]}-{ver}'
            if name not in have and name not in NO_FILE and kmi not in NO_FILE:
                gaps[name].add(f'{"OPPO" if brand == "oppo" else brand} {device} ({code}), Android {android}')
    if gaps:
        out += ['### Kernel versions without a generic file', '']
        for name in sorted(gaps, key=lambda n: [int(x) for x in re.findall(r'\d+', n)]):
            phones = sorted(gaps[name])
            more = f' and {len(phones) - 5} more' if len(phones) > 5 else ''
            out.append(f'- `{name}`: {"; ".join(phones[:5])}{more}')
        out.append('')

    now = sorted({f'{device}\tA{android}\t{ver}' for device, code, android, kmi, ver in rows(db / 'oneplus.json')
                  if android >= 14})
    if '--accept' in sys.argv:
        SEEN.write_text('# OnePlus firmware kernels already dealt with: model, Android version, kernel version.\n'
                        + '\n'.join(now) + '\n', encoding='utf-8')
        return
    seen = set(SEEN.read_text(encoding='utf-8').splitlines()) if SEEN.exists() else set()
    new = [line for line in now if line not in seen]
    if new:
        out += ['### OnePlus firmware with a kernel not seen before', '']
        out += [f'- OnePlus {d}, Android {a[1:]}: {v}' for d, a, v in (line.split('\t') for line in new)]
        out += ['', 'After the device files are in place, run `python3 oplus/monitor.py <data dir> --accept` and commit `oplus/monitor-seen.tsv`.', '']
    if out:
        print('\n'.join(out))


if __name__ == '__main__':
    main()
