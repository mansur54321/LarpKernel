#!/usr/bin/env python3
"""
Verify a compiled ARM64 GKI kernel Image against stock boot_a.img and all
vendor_boot_a.img .ko modules (CRC32 modversions + BTF task_struct KABI layout).

The feature list is checked against the build's real .config (--config). The
config embedded in the Image, which the device shows as /proc/config.gz, is
checked the other way round: root options visible there are reported as leaks.
"""
import argparse
import glob
import gzip
import os
import struct
import sys


def parse_ko(path):
    d = open(path, "rb").read()
    if d[:4] != b"\x7fELF":
        return {}, set()
    e_shoff = struct.unpack_from("<Q", d, 40)[0]
    e_shentsize, e_shnum, e_shstrndx = struct.unpack_from("<HHH", d, 58)
    shstr_off = struct.unpack_from("<Q", d, e_shoff + e_shstrndx * e_shentsize + 24)[0]
    shstr_sz = struct.unpack_from("<Q", d, e_shoff + e_shstrndx * e_shentsize + 32)[0]
    shstr = d[shstr_off : shstr_off + shstr_sz]
    imports, exports = {}, set()
    for i in range(e_shnum):
        sh = e_shoff + i * e_shentsize
        sh_name, _, _, _, sh_offset, sh_size = struct.unpack_from("<IIQQQQ", d, sh)
        sname = shstr[sh_name : shstr.find(b"\x00", sh_name)].decode("utf-8", "replace")
        if sname == "__versions":
            sec = d[sh_offset : sh_offset + sh_size]
            for j in range(0, len(sec), 64):
                crc = struct.unpack_from("<I", sec, j)[0]
                sym = sec[j + 8 : j + 64].split(b"\x00", 1)[0].decode("utf-8", "replace")
                if sym:
                    imports[sym] = crc
        elif sname == "__ksymtab_strings":
            for s in d[sh_offset : sh_offset + sh_size].split(b"\x00"):
                if s:
                    exports.add(s.decode("utf-8", "replace"))
    return imports, exports


def extract_symvers_from_file(symvers_path):
    syms = {}
    with open(symvers_path, "r") as f:
        for line in f:
            parts = line.strip().split("\t")
            if len(parts) >= 2:
                syms[parts[1]] = int(parts[0], 16)
    return syms


def dump_btf_task_struct(img_path):
    k = open(img_path, "rb").read()
    pos = 0
    btf = None
    while True:
        idx = k.find(b"\x9f\xeb\x01\x00\x18\x00\x00\x00", pos)
        if idx == -1:
            break
        to, tl, so, sl = struct.unpack_from("<IIII", k, idx + 8)
        if tl > 100000 and sl > 100000 and idx + 24 + so + sl <= len(k):
            btf = k[idx : idx + 24 + so + sl]
            break
        pos = idx + 2
    if not btf:
        return None, []
    _, _, _, hdr_len, type_off, type_len, str_off, str_len = struct.unpack_from("<HBBIIIII", btf, 0)
    strs = btf[hdr_len + str_off : hdr_len + str_off + str_len]

    def get_str(o):
        e = strs.find(b"\x00", o)
        return strs[o:e].decode("utf-8", "replace")

    types_raw = btf[hdr_len + type_off : hdr_len + type_off + type_len]
    types = {}
    off, tid = 0, 1
    task_tid = None
    while off < len(types_raw):
        name_off, info, sot = struct.unpack_from("<III", types_raw, off)
        off += 12
        kind, vlen = (info >> 24) & 0x1F, info & 0xFFFF
        name = get_str(name_off)
        extra = None
        if kind in (4, 5):
            extra = []
            for i in range(vlen):
                mo, mt, mbit = struct.unpack_from("<III", types_raw, off + i * 12)
                extra.append((get_str(mo), mt, mbit))
            if kind == 4 and name == "task_struct" and task_tid is None:
                task_tid = tid
            off += vlen * 12
        elif kind == 1:
            off += 4
        elif kind == 3:
            off += 12
        elif kind in (6, 13):
            off += vlen * 8
        elif kind == 14:
            off += 4
        elif kind in (15, 19):
            off += vlen * 12
        types[tid] = (kind, name, sot, extra)
        tid += 1

    fields = []

    def walk(t, base=0):
        kind, _, _, extra = types[t]
        if kind in (4, 5) and extra:
            for mname, mtype, moff in extra:
                bit = base + moff
                if 0xBD0 * 8 <= bit <= 0xE60 * 8:
                    mk, mtn, _, _ = types.get(mtype, (0, "?", 0, None))
                    if mname:
                        fields.append((bit // 8, mname, mtn))
                    elif mk in (4, 5):
                        walk(mtype, bit)

    walk(task_tid)
    return types[task_tid][2], fields


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("image", metavar="built_Image")
    ap.add_argument("symvers", metavar="Module.symvers")
    ap.add_argument("modules_dir", metavar="vendor_boot_modules_dir", help="*.ko files and modules.load")
    ap.add_argument("stock_image", metavar="stock_Image", nargs="?")
    ap.add_argument("extra_dirs", metavar="extra_ko_dir", nargs="*")
    ap.add_argument("--config", help="the build's out/.config; without it the feature list is read from the Image")
    args = ap.parse_args()

    img_path, symvers_path, mod_dir = args.image, args.symvers, args.modules_dir
    stock_img = args.stock_image
    extra_dirs = args.extra_dirs

    ksyms = extract_symvers_from_file(symvers_path)
    print(f"[*] Loaded {len(ksyms)} exported symbols from {symvers_path}")

    kos = sorted(glob.glob(os.path.join(mod_dir, "*.ko")))
    first_stage = set(
        l.strip() for l in open(os.path.join(mod_dir, "modules.load")) if l.strip()
    )
    extra_kos = []
    for ed in extra_dirs:
        extra_kos.extend(sorted(glob.glob(os.path.join(ed, "**", "*.ko"), recursive=True)))

    mod_exports, ko_imps = {}, {}
    for ko in kos + extra_kos:
        bn = os.path.basename(ko)
        imps, exps = parse_ko(ko)
        if bn not in ko_imps:
            ko_imps[bn] = imps
        for e in exps:
            mod_exports[e] = bn

    m1, mm1, d1 = [], [], []
    ma, mma, da = [], [], []
    for bn, imps in ko_imps.items():
        for sym, crc in imps.items():
            if sym in mod_exports:
                if sym in ksyms:
                    (d1 if bn in first_stage else da).append((bn, sym, hex(crc), hex(ksyms[sym])))
                continue
            if sym not in ksyms:
                (m1 if bn in first_stage else ma).append((bn, sym, hex(crc)))
            elif ksyms[sym] != crc:
                (mm1 if bn in first_stage else mma).append((bn, sym, hex(crc), hex(ksyms[sym])))

    print(f"\n=== CRC & SYMBOL AUDIT against {len(ko_imps)} unique modules ({len(kos)} vendor_boot + {len(extra_kos)} dlkm) ===")
    print(f"  FIRST-STAGE ({len(first_stage)} mods): missing={len(m1)}, crc_mismatch={len(mm1)}, dup_with_ko={len(d1)}")
    for x in m1:
        print("    [FAIL] MISSING 1st:", x)
    for x in mm1:
        print("    [FAIL] MISMATCH 1st:", x)
    for x in d1:
        print("    [FAIL] DUP 1st:", x)

    print(f"  OTHER ({len(ko_imps)-len(first_stage)} mods): missing={len(ma)}, crc_mismatch={len(mma)}, dup_with_ko={len(da)}")
    other_miss_by_mod = {}
    for bn, sym, crc in ma:
        other_miss_by_mod.setdefault(bn, []).append(sym)
    for bn, syms in sorted(other_miss_by_mod.items()):
        print(f"    missing in {bn}: {len(syms)} ({', '.join(syms[:4])}{'...' if len(syms)>4 else ''})")
    for x in mma:
        print("    [FAIL] MISMATCH other:", x)
    for x in da:
        print("    [FAIL] DUP other:", x)

    print("\n=== BTF task_struct KABI AUDIT ===")
    btf_fail = []
    sz, fields = dump_btf_task_struct(img_path)
    if sz is None:
        btf_fail.append("no BTF found in the built Image")
    else:
        print(f"  Built Image task_struct size = 0x{sz:x} ({sz}B)")
        for off, nm, tn in fields:
            if not nm.startswith("android_kabi_reserved"):
                print(f"    +0x{off:04x}: {nm} ({tn})")
    if stock_img and sz is not None:
        ssz, sfields = dump_btf_task_struct(stock_img)
        if ssz is None:
            btf_fail.append("no BTF found in the stock Image")
        else:
            print(f"  Stock Image task_struct size = 0x{ssz:x} ({ssz}B)")
            if sz != ssz:
                btf_fail.append(f"task_struct size mismatch: built=0x{sz:x} vs stock=0x{ssz:x}")
            built_map = {nm: off for off, nm, _ in fields}
            stock_map = {nm: off for off, nm, _ in sfields}
            for key in ("android_vendor_data1", "android_oem_data1", "saved_state", "dmabuf_info", "thread"):
                if key not in built_map or built_map[key] != stock_map.get(key):
                    btf_fail.append(f"offset mismatch for {key}: built={built_map.get(key)} vs stock={stock_map.get(key)}")
                else:
                    print(f"    [OK] {key} @ +0x{built_map[key]:04x} matches stock!")
            if "sched_prop" in built_map:
                btf_fail.append("sched_prop must not occupy task_struct+0xe20")
            elif built_map.get("android_kabi_reserved3") != 0xE20:
                btf_fail.append(f"expected android_kabi_reserved3 @ 0xe20, got {built_map.get('android_kabi_reserved3')}")
            else:
                print("    [OK] task_struct+0xe20 is zeroed android_kabi_reserved3 (safe for oplus_bsp_sched_assist.ko cbz)")
    for x in btf_fail:
        print("    [FAIL]", x)

    k = open(img_path, "rb").read()
    idx = k.find(b"IKCFG_ST")
    end = k.find(b"IKCFG_ED", idx)
    ikconfig = gzip.decompress(k[idx + 8 : end]).decode("utf-8", "replace").splitlines()

    print("\n=== FEATURE CHECK ===")
    if args.config:
        with open(args.config, "r", encoding="utf-8", errors="replace") as f:
            cfg = f.read().splitlines()
        print(f"  (from {args.config})")
    else:
        cfg = ikconfig
        print("  (from the config embedded in the Image; pass --config out/.config when a stock config is embedded)")
    want = [
        "CONFIG_KSU=y",
        "CONFIG_KSU_SUSFS=y",
        "CONFIG_KSU_SUSFS_SUS_PATH=y",
        "CONFIG_KSU_SUSFS_SUS_MAP=y",
        "CONFIG_KSU_SUSFS_PRIORITY_UID_FILTER=y",
        "CONFIG_BBG=y",
        "CONFIG_TCP_CONG_BBR=y",
        "CONFIG_TCP_CONG_BBR3=y",
        "CONFIG_NTSYNC=y",
        "CONFIG_OPLUS_SDP_900MA=y",
        "CONFIG_LTO_CLANG_THIN=y",
        "CONFIG_DEBLOAT_VENDOR_MODULES=",
    ]
    absent = [w for w in want if not any(line.startswith(w) for line in cfg)]
    for w in want:
        print(f"  {'[MISSING]' if w in absent else '[OK]'} {w}")

    # Same definition as audit_rmx3770.py: root options visible in /proc/config.gz are a leak.
    print("\n=== /proc/config.gz LEAK CHECK ===")
    leaks = [
        line
        for line in ikconfig
        if any(key in line for key in ("CONFIG_KSU", "CONFIG_SUSFS", "CONFIG_BBG", "CONFIG_NTSYNC"))
        and not line.startswith("#")
    ]
    print(f"  [{'OK' if not leaks else 'WARN'}] embedded config: {len(ikconfig)} lines, root/susfs leaks={len(leaks)}")
    for line in leaks[:10]:
        print(f"    LEAK: {line}")
    if leaks:
        print("    (put the stock /proc/config.gz into stock/config.gz before building to embed it instead)")

    if m1 or mm1 or d1 or mma or da or btf_fail or absent:
        sys.exit(2)
    print("\n✅ ALL AUDITS PASSED!")


if __name__ == "__main__":
    main()
