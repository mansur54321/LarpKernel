#!/usr/bin/env python3
"""
Verify a compiled ARM64 GKI kernel Image against stock boot_a.img and all
vendor_boot_a.img .ko modules (CRC32 modversions + BTF task_struct KABI layout).
"""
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
    if len(sys.argv) < 4:
        print("Usage: audit_image.py <built_Image> <Module.symvers> <vendor_boot_modules_dir> [stock_Image] [extra_ko_dirs...]")
        sys.exit(1)

    img_path, symvers_path, mod_dir = sys.argv[1], sys.argv[2], sys.argv[3]
    stock_img = sys.argv[4] if len(sys.argv) > 4 else None
    extra_dirs = sys.argv[5:]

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
    sz, fields = dump_btf_task_struct(img_path)
    print(f"  Built Image task_struct size = 0x{sz:x} ({sz}B)")
    for off, nm, tn in fields:
        if not nm.startswith("android_kabi_reserved"):
            print(f"    +0x{off:04x}: {nm} ({tn})")
    if stock_img:
        ssz, sfields = dump_btf_task_struct(stock_img)
        print(f"  Stock Image task_struct size = 0x{ssz:x} ({ssz}B)")
        assert sz == ssz, f"task_struct size mismatch: built=0x{sz:x} vs stock=0x{ssz:x}!"
        built_map = {nm: off for off, nm, _ in fields}
        stock_map = {nm: off for off, nm, _ in sfields}
        for key in ("android_vendor_data1", "android_oem_data1", "saved_state", "dmabuf_info", "thread"):
            assert built_map.get(key) == stock_map.get(key), (
                f"Offset mismatch for {key}: built={built_map.get(key)} vs stock={stock_map.get(key)}"
            )
            print(f"    [OK] {key} @ +0x{built_map[key]:04x} matches stock!")
        assert "sched_prop" not in built_map, "sched_prop must not occupy task_struct+0xe20!"
        assert built_map.get("android_kabi_reserved3") == 0xE20, (
            f"Expected android_kabi_reserved3 @ 0xe20, got {built_map.get('android_kabi_reserved3')}"
        )
        print("    [OK] task_struct+0xe20 is zeroed android_kabi_reserved3 (safe for oplus_bsp_sched_assist.ko cbz)")

    print("\n=== IKCONFIG FEATURE CHECK ===")
    k = open(img_path, "rb").read()
    idx = k.find(b"IKCFG_ST")
    end = k.find(b"IKCFG_ED", idx)
    cfg = gzip.decompress(k[idx + 8 : end]).decode("utf-8", "replace")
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
        "CONFIG_SYSVIPC=y",
        "CONFIG_OPLUS_SDP_900MA=y",
        "CONFIG_LTO_CLANG_THIN=y",
        "CONFIG_DEBLOAT_VENDOR_MODULES=",
    ]
    for w in want:
        present = any(line.startswith(w) for line in cfg.splitlines())
        print(f"  {'[OK]' if present else '[MISSING]'} {w}")

    if m1 or mm1 or d1 or mma or da:
        sys.exit(2)
    print("\n✅ ALL AUDITS PASSED!")


if __name__ == "__main__":
    main()
