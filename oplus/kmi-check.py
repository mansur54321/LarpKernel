#!/usr/bin/env python3
"""Compare the symbol versions of a built kernel with the ABI reference of its source tree.

A GKI source tree carries the list of symbols that vendor modules may import, each with
the CRC of its type signature: gki/aarch64/abi.stg in 6.12, android/abi_gki_aarch64.stg
before that, .xml in older trees.
The build writes the CRC of every symbol vmlinux exports to vmlinux.symvers. A module
built for the stock kernel loads only when the CRC of each symbol it imports is unchanged.

A reference symbol that vmlinux exports with another CRC fails the check. A reference
symbol that vmlinux does not export is counted and not judged: the GKI modules
(bluetooth, can, zram and others) export part of the reference, and this build
compiles no modules.

    kmi-check.py <abi file> <symvers file> [--allow FILE] [--device NAME]

Exit status: 0 when no CRC changed or every change is allowed, 1 otherwise.
"""
import argparse
import fnmatch
import re
import sys


def read_reference(path):
    """Return {symbol: crc} from an STG text file or a libabigail XML file."""
    text = open(path, encoding='utf-8', errors='replace').read()
    ref = {}
    if path.endswith('.xml'):
        for tag in re.findall(r'<elf-symbol\b[^>]*>', text):
            name = re.search(r"\bname='([^']+)'", tag)
            crc = re.search(r"\bcrc='(0x[0-9a-fA-F]+)'", tag)
            if name and crc:
                ref[name.group(1)] = int(crc.group(1), 16)
        return ref
    for block in re.findall(r'^elf_symbol \{\n(.*?)^\}', text, re.S | re.M):
        name = re.search(r'^\s*name: "([^"]+)"', block, re.M)
        crc = re.search(r'^\s*crc: (0x[0-9a-fA-F]+)', block, re.M)
        if name and crc:
            ref[name.group(1)] = int(crc.group(1), 16)
    return ref


def read_symvers(path):
    """Return {symbol: crc} for the symbols vmlinux exports."""
    built = {}
    for line in open(path, encoding='utf-8', errors='replace'):
        fields = line.rstrip('\n').split('\t')
        if len(fields) >= 3 and fields[2] == 'vmlinux':
            built[fields[1]] = int(fields[0], 16)
    return built


def read_allowed(path, device):
    """Return {symbol: reason} for the lines of the allowlist that apply to this device.

    Line format: symbols, comma-separated <TAB> device globs, comma-separated <TAB> reason.
    """
    allowed = {}
    for line in open(path, encoding='utf-8'):
        line = line.rstrip('\n')
        if not line or line.startswith('#'):
            continue
        symbols, globs, reason = line.split('\t', 2)
        if any(fnmatch.fnmatchcase(device, g.strip()) for g in globs.split(',')):
            for symbol in symbols.split(','):
                allowed[symbol.strip()] = reason
    return allowed


def main():
    p = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    p.add_argument('abi')
    p.add_argument('symvers')
    p.add_argument('--allow', help='allowlist of symbols that may differ')
    p.add_argument('--device', default='', help='device file name, matched against the allowlist')
    p.add_argument('--max', type=int, default=40, help='how many differing symbols to print')
    a = p.parse_args()

    ref = read_reference(a.abi)
    built = read_symvers(a.symvers)
    if not ref:
        sys.exit(f'kmi-check: no symbol with a CRC in {a.abi}')
    if not built:
        sys.exit(f'kmi-check: no vmlinux symbol in {a.symvers}')
    allowed = read_allowed(a.allow, a.device) if a.allow else {}

    absent = sum(1 for s in ref if s not in built)
    changed = sorted(s for s in ref if s in built and built[s] != ref[s])
    bad = [s for s in changed if s not in allowed]
    waived = [s for s in changed if s in allowed]

    print(f'kmi-check: {len(ref)} reference symbols, {len(ref) - absent} in vmlinux, '
          f'{len(bad)} changed, {len(waived)} allowed')
    for reason in dict.fromkeys(allowed[s] for s in waived):
        names = ', '.join(s for s in waived if allowed[s] == reason)
        print(f'  allowed  {names}: {reason}')
    for s in bad[:a.max]:
        print(f'  changed  {s}: reference {ref[s]:#010x}, built {built[s]:#010x}')
    if len(bad) > a.max:
        print(f'  and {len(bad) - a.max} more')
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
