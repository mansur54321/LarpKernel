#!/usr/bin/env python3
"""Writes the title and the notes of a release from the .info files of its kernels.

usage: release-notes.py <dir with *.info> --repo owner/name --tag TAG --run-url URL --commit SHA [--title]

--title prints the release title instead of the notes."""
import argparse
import collections
import pathlib
import re

p = argparse.ArgumentParser()
p.add_argument('dist')
p.add_argument('--repo', required=True)
p.add_argument('--tag', required=True)
p.add_argument('--run-url', required=True)
p.add_argument('--commit', required=True)
p.add_argument('--title', action='store_true')
a = p.parse_args()

infos = []
for f in sorted(pathlib.Path(a.dist).glob('*.info')):
    infos.append(dict(line.split('=', 1) for line in f.read_text().splitlines() if '=' in line))
if not infos:
    raise SystemExit(f'no .info file in {a.dist}')

def natural(text):
    return [int(x) if x.isdigit() else x.lower() for x in re.split(r'(\d+)', text)]

def version(info):  # android15-6.6.89 -> ('android15-6.6', '6.6.89')
    line, sub = info['kernel'].rsplit('.', 1)
    return line, f"{line.split('-')[1]}.{sub}"

def link(info):
    return f"[{version(info)[1]}](https://github.com/{a.repo}/releases/download/{a.tag}/{info['zip']})"

def links(group):
    return ' · '.join(link(i) for i in sorted(group, key=lambda i: natural(version(i)[1])))

generic = [i for i in infos if i['model'] == 'GKI']
phones = [i for i in infos if i['model'] != 'GKI']
models = collections.defaultdict(lambda: collections.defaultdict(list))
for i in phones:
    models[i['model']][i['os']].append(i)
oses = sorted({i['os'] for i in phones}, key=natural)

def android(os_list):
    nums = [o[1:] for o in os_list]
    return nums[0] if len(nums) == 1 else f'{nums[0]} to {nums[-1]}'

parts = []
if phones:
    parts.append(f'OnePlus on Android {android(oses)}')
if generic:
    parts.append('generic GKI for realme and OPPO')
kernels = 'kernel' if len(infos) == 1 else 'kernels'
if a.title:
    print(f"{len(infos)} {kernels}: {', '.join(parts)}")
    raise SystemExit

docs = f'https://github.com/{a.repo}/blob/main'
out = []
with_what = ' and '.join(
    f"{name} {', '.join(sorted({i[key] for i in infos}, key=natural))}"
    for name, key in (('KernelSU-Next', 'ksun'), ('SUSFS', 'susfs')))
out.append(f"{len(infos)} {kernels} with {with_what}.")
out.append('')
if phones:
    per = ', one per model' if len(phones) == len(models) else f' for {len(models)} models'
    out.append(f"- OnePlus: {len(phones)} kernel{'s' if len(phones) != 1 else ''}{per}, Android {android(oses)}")
if generic:
    out.append(f"- realme and OPPO: {len(generic)} generic GKI kernel{'s' if len(generic) != 1 else ''}, one per kernel version")
out += [
    '',
    '> [!WARNING]',
    '> These kernels are compiled, not booted: nobody has flashed a build from this release.',
    '> Keep the stock `boot` image of your firmware at hand before you flash.',
    '',
    '### Pick your kernel',
    '',
    '1. On the phone, `adb shell uname -r` prints the kernel it runs, for example `6.6.89-android15-8-o-g…`: version 6.6.89 of the line `android15-6.6`.',
    '2. Take the link with that version from the table of your brand below. No link with your version means this release has no kernel for your firmware.',
    f'3. Flash the zip with Kernel Flasher. The [install steps]({docs}/README.md#install) say what to update and back up first.',
]
if phones:
    out += [
        '',
        '### OnePlus',
        '',
        f'Find your model, then the column of your Android version. The [device table]({docs}/oplus/README.md#devices) says which phone a name such as `OP13` stands for.',
        '',
        '| Model | ' + ' | '.join(f'Android {o[1:]}' for o in oses) + ' |',
        '| --- |' + ' --- |' * len(oses),
    ]
    for model in sorted(models, key=natural):
        out.append(f'| `{model}` | ' + ' | '.join(links(models[model].get(o, [])) for o in oses) + ' |')
if generic:
    lines = collections.defaultdict(list)
    for i in generic:
        lines[version(i)[0]].append(i)
    out += [
        '',
        '### realme and OPPO',
        '',
        f'These are generic GKI kernels, one per kernel version. Take the link whose line and version match `uname -r`. The model pages list the versions each phone runs: [realme]({docs}/oplus/realme.md), [OPPO]({docs}/oplus/oppo.md).',
        '',
        '| Kernel line | Versions |',
        '| --- | --- |',
    ]
    for line in sorted(lines, key=natural):
        out.append(f'| `{line}` | {links(lines[line])} |')
out += [
    '',
    '### About this build',
    '',
    f'Built by [this workflow run]({a.run_url}) from commit `{a.commit}`. Kernel source, KernelSU-Next, SUSFS and the compilers are pinned in [`oplus/`]({docs}/oplus). `SHA256SUMS` holds the checksum of every zip.',
]
applied = [int(i['cve'].split()[0]) for i in infos if i.get('cve', '')[:1].isdigit()]
if applied:
    span = str(min(applied)) if min(applied) == max(applied) else f'{min(applied)} to {max(applied)}'
    text = f'[CVE fixes]({docs}/oplus/README.md#cve-fixes) from mainline went in where the source lacked them: {span} per kernel.'
    nofit = sum('no fit:' in i.get('cve', '') for i in infos)
    if nofit:
        text += f' On {nofit} of the {len(infos)} kernels some fixes of the set did not fit the source and were left out; the build log of each kernel names them.'
    out += ['', text]
if all(i.get('kmi') for i in infos):
    text = f'Each kernel passed the [KMI check]({docs}/oplus/README.md#kmi-check): the symbols that stock modules may import have the CRCs of the ABI reference in the source tree.'
    waived = sum(not i['kmi'].endswith(' 0 allowed') for i in infos)
    if waived:
        text += f' For {waived} of them the check allowed listed exceptions, where the vendor source itself gives a symbol another CRC than its reference.'
    out += ['', text]
if any(i.get('adios') == '1' for i in infos):
    out += [
        '',
        f'These kernels carry the [ADIOS I/O scheduler]({docs}/oplus/README.md#adios-io-scheduler) next to the stock ones.',
    ]
print('\n'.join(out))
