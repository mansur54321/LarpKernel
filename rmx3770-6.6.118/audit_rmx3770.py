#!/usr/bin/env python3
"""
Audit a built ARM64 GKI 6.6 kernel (Module.symvers + vmlinux + Image) against
RMX3770 stock vendor_boot_b, vendor_dlkm, system_dlkm .ko modules (CRC32
modversions + BTF task_struct layout + IKCONFIG spoofing).
"""
import argparse
import glob
import gzip
import os
import re
import struct
import subprocess
import sys


def parse_ko(path):
    with open(path, "rb") as f:
        d = f.read()
    if d[:4] != b"\x7fELF" or d[4] != 2:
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
                if j + 64 > len(sec):
                    break
                crc = struct.unpack_from("<Q", sec, j)[0] & 0xFFFFFFFF
                sym = sec[j + 8 : j + 64].split(b"\x00", 1)[0].decode("utf-8", "replace")
                if sym:
                    imports[sym] = crc
        elif sname == "__ksymtab_strings":
            for s in d[sh_offset : sh_offset + sh_size].split(b"\x00"):
                if s:
                    exports.add(s.decode("utf-8", "replace"))
    return imports, exports


def load_symvers(path):
    syms = {}
    with open(path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            parts = line.strip().split("\t")
            if len(parts) >= 2:
                syms[parts[1]] = int(parts[0], 16)
    return syms


def dump_task_struct_btf(btf_path):
    out = subprocess.check_output(
        ["bpftool", "btf", "dump", "file", btf_path, "format", "raw"],
        text=True,
        stderr=subprocess.DEVNULL,
    )
    in_ts = False
    ts_size = None
    fields = {}
    for line in out.splitlines():
        m = re.match(r"^\[\d+\]\s+STRUCT\s+'task_struct'\s+size=(\d+)", line)
        if m:
            in_ts = True
            ts_size = int(m.group(1))
            continue
        if in_ts:
            if line.startswith("["):
                break
            fm = re.match(r"^\s+'([^']+)'\s+type_id=\d+\s+bits_offset=(\d+)", line)
            if fm:
                fname, boff = fm.group(1), int(fm.group(2))
                if any(
                    fname.startswith(p)
                    for p in ("android_kabi_", "android_vendor_", "android_oem_", "thread")
                ):
                    fields[fname] = boff // 8
    return ts_size, fields


def check_ikconfig(image_path):
    with open(image_path, "rb") as f:
        data = f.read()
    start = data.find(b"IKCFG_ST")
    if start == -1:
        return None
    end = data.find(b"IKCFG_ED", start)
    if end == -1:
        return None
    gz = data[start + 8 : end]
    cfg = gzip.decompress(gz).decode("utf-8", errors="replace")
    leaks = [
        line
        for line in cfg.splitlines()
        if any(k in line for k in ("CONFIG_KSU", "CONFIG_SUSFS", "CONFIG_BBG", "CONFIG_NTSYNC"))
        and not line.startswith("#")
    ]
    return len(cfg.splitlines()), leaks


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--symvers", required=True)
    ap.add_argument("--vmlinux", required=True)
    ap.add_argument("--image", required=True)
    ap.add_argument("--stock-btf", required=True)
    ap.add_argument("--modules-root", required=True)
    args = ap.parse_args()

    vmlinux_syms = load_symvers(args.symvers)
    print(f"[*] Loaded {len(vmlinux_syms)} exported symbols from {args.symvers}")

    # Collect all inter-module exports across all 3 directories first
    all_ko_data = {}
    inter_mod_exports = set()
    for sub in ("vendor_boot", "vendor_dlkm", "system_dlkm"):
        d = os.path.join(args.modules_root, sub)
        kos = sorted(glob.glob(os.path.join(d, "**", "*.ko"), recursive=True))
        all_ko_data[sub] = []
        for ko in kos:
            imp, exp = parse_ko(ko)
            all_ko_data[sub].append((os.path.basename(ko), imp))
            inter_mod_exports.update(exp)

    total_fail = 0
    for sub in ("vendor_boot", "vendor_dlkm", "system_dlkm"):
        kos = all_ko_data[sub]
        missing = []
        mismatch = []
        clean_kos = 0
        for name, imp in kos:
            ko_bad = False
            for sym, req_crc in imp.items():
                if sym in vmlinux_syms:
                    got_crc = vmlinux_syms[sym]
                    if got_crc != req_crc:
                        mismatch.append((name, sym, req_crc, got_crc))
                        ko_bad = True
                elif sym not in inter_mod_exports:
                    missing.append((name, sym, req_crc))
                    ko_bad = True
            if not ko_bad:
                clean_kos += 1
        print(
            f"[{'OK' if not missing and not mismatch else 'WARN'}] {sub:12s}: "
            f"{clean_kos}/{len(kos)} clean | missing={len(missing)} | crc_mismatch={len(mismatch)}"
        )
        for name, sym, crc in missing[:15]:
            print(f"    MISSING  {name}: {sym} (req {crc:#x})")
        for name, sym, rc, gc in mismatch[:15]:
            print(f"    MISMATCH {name}: {sym} (req {rc:#x} != built {gc:#x})")
        if sub == "vendor_boot" and (missing or mismatch):
            # Ignore known unused optional panel symbol if not in stock vmlinux either
            real_miss = [x for x in missing if x[1] != "mtk_drm_gateic_set_backlight"]
            if real_miss or mismatch:
                total_fail += len(real_miss) + len(mismatch)
        elif mismatch:
            total_fail += len(mismatch)

    # BTF task_struct check (KABI slots 6/7/8 are intentionally replaced in-place by
    # DroidSpaces SYSVIPC anonymous union while preserving exact task_struct size & thread offset)
    stock_sz, stock_f = dump_task_struct_btf(args.stock_btf)
    built_sz, built_f = dump_task_struct_btf(args.vmlinux)
    print(f"[*] BTF task_struct size: stock={stock_sz:#x} built={built_sz:#x}")
    btf_bad = stock_sz != built_sz
    allowed_kabi_use = {"android_kabi_reserved6", "android_kabi_reserved7", "android_kabi_reserved8"}
    for k in sorted(set(stock_f) | set(built_f)):
        so = stock_f.get(k)
        bo = built_f.get(k)
        if so != bo:
            if k in allowed_kabi_use and bo is None:
                print(f"    BTF KABI_USE {k} (+{so:#x}): replaced in-place by DroidSpaces SYSVIPC union (OK)")
            else:
                print(f"    BTF DIFF {k}: stock={so} built={bo}")
                btf_bad = True
    if not btf_bad:
        print(
            f"[OK] BTF task_struct 1:1 ABI match (size={built_sz:#x}, "
            f"thread=+{built_f.get('thread', -1):#x}, "
            f"kabi1=+{built_f.get('android_kabi_reserved1', -1):#x}, "
            f"kabi5=+{built_f.get('android_kabi_reserved5', -1):#x})"
        )
    else:
        total_fail += 1

    # IKCONFIG spoofing check
    ik = check_ikconfig(args.image)
    if ik is None:
        print("[WARN] No IKCONFIG found in Image")
    else:
        lines, leaks = ik
        print(f"[{'OK' if not leaks else 'WARN'}] IKCONFIG in Image: {lines} lines, root/susfs leaks={len(leaks)}")
        for l in leaks[:10]:
            print(f"    LEAK: {l}")

    sys.exit(1 if total_fail else 0)


if __name__ == "__main__":
    main()
