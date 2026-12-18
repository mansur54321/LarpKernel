"""Extract the RMX3770 F.44 recovery images on the host. ADB is read-only."""

import bz2
import hashlib
import io
import json
import lzma
import os
import re
import struct
import subprocess
import tempfile
import urllib.request
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from cryptography import x509
from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import padding, rsa


SERIAL = os.environ.get('ADB_SERIAL', '')
BUILD = 'realme/RMX3770/RE5869:15/AP3A.240617.008/T.2452fdf_1:user/release-keys'
OTA = 'RMX3770_11.F.44_2440_202606150843'
URL = 'https://componentota-manual-cn.allawnfs.com/component-ota/26/06/16/8599b20ed9cc47bc8f66ace19de07091.zip'
ZIP_SIZE = 7173895541
PAYLOAD_OFFSET = 2938
PAYLOAD_SIZE = 7173888921
METADATA_SHA256 = '3c573bd656036a4c6dee68255754e4db9528a72d2b649afe8e92c1fdde0ddab9'
CERT_SHA256 = '28e58616f0baef859f43fa81fc29780e221e8e7237ea96dc778790d86988abc6'
WANTED = {'boot': 41943040, 'init_boot': 8388608, 'vbmeta': 8192}
STOCK = Path(__file__).resolve().parents[1] / 'stock'
OUT = STOCK / 'factory-RMX3770-F44-1910-CN01'


def require(ok, message):
    if not ok:
        raise ValueError(message)


def device(*args):
    cmd = ['adb', '-s', SERIAL, *args] if SERIAL else ['adb', *args]
    return subprocess.check_output(cmd, timeout=15)


def fetch(pos, count):
    require(0 < count <= 16 * 1024**2 and 0 <= pos <= ZIP_SIZE-count, 'Invalid HTTP range')
    interval = f'{pos}-{pos+count-1}'
    req = urllib.request.Request(URL, headers={'Range': f'bytes={interval}', 'Accept-Encoding': 'identity'})
    with urllib.request.urlopen(req, timeout=30) as resp:
        require(resp.status == 206 and resp.headers.get('Content-Range') == f'bytes {interval}/{ZIP_SIZE}',
                f'CDN did not return the exact range {interval}')
        blob = resp.read(count+1)
    require(len(blob) == count, 'Truncated range')
    return blob


def fields(data):
    pos = 0

    def take(n):
        nonlocal pos
        require(0 <= n <= len(data)-pos, 'Invalid protobuf field length')
        result = data[pos:pos+n]
        pos += n
        return result

    def varint():
        result = 0
        for shift in range(0, 70, 7):
            byte = take(1)[0]
            result |= (byte & 127) << shift
            if byte < 128:
                return result
        raise ValueError('Overlong protobuf varint')

    while pos < len(data):
        key = varint()
        wire = key & 7
        if wire == 0:
            value = varint()
        elif wire == 2:
            value = take(varint())
        elif wire in (1, 5):
            value = int.from_bytes(take(8 if wire == 1 else 4), 'little')
        else:
            raise ValueError(f'Unsupported wire type {wire}')
        yield key >> 3, value


def authenticate():
    require(device('shell', 'getprop', 'ro.build.fingerprint').decode().strip() == BUILD,
            'Connected device fingerprint does not match the OTA')
    require(device('shell', 'getprop', 'ro.build.version.ota').decode().strip() == OTA,
            'Connected device OTA version differs')
    with zipfile.ZipFile(io.BytesIO(device('exec-out', 'cat', '/system/etc/security/otacerts.zip'))) as z:
        cert = x509.load_pem_x509_certificate(z.read('local_OTA.x509.pem'))
    require(cert.fingerprint(hashes.SHA256()).hex() == CERT_SHA256, 'Unexpected OTA certificate')
    data = fetch(0, PAYLOAD_OFFSET+251504+267)
    meta = dict(v.split('=', 1) for v in data[69:69+1136].decode().splitlines() if '=' in v)
    require(meta['post-build'] == BUILD and meta['pre-device'] == 'RE5869' and meta['ota-type'] == 'AB',
            'Wrong OTA metadata')
    header = data[PAYLOAD_OFFSET:PAYLOAD_OFFSET+251504]
    require(struct.unpack_from('>4sQQI', header) == (b'CrAU', 2, 251480, 267), 'Wrong payload header')
    require(hashlib.sha256(header).hexdigest() == METADATA_SHA256, 'Wrong payload metadata digest')
    key = cert.public_key()
    require(isinstance(key, rsa.RSAPublicKey), 'Unexpected key type')
    for k, s in fields(data[PAYLOAD_OFFSET+len(header):]):
        if k != 1:
            continue
        attrs = dict(fields(s)); signature = attrs[2][:attrs.get(3, len(attrs[2]))]
        try:
            key.verify(signature, header, padding.PKCS1v15(), hashes.SHA256())
            print('Signed payload metadata OK:', OTA, flush=True)
            return list(fields(header[24:])), len(data)
        except InvalidSignature:
            continue
    raise ValueError('No valid signature on payload metadata')


def extract(name, partition, block_size, blob_offset, dest, pool):
    part = dict(partition)
    require(6 not in part, f'{name}: delta payload not supported')
    info = dict(fields(part[7]))
    size, expected = info[1], info[2]
    require(size == WANTED[name] and size % block_size == 0 and len(expected) == 32, 'Wrong image size/hash')
    operations = []
    for k, raw in partition:
        if k != 8:
            continue
        op = list(fields(raw)); d = dict(op)
        spans = []
        for field, raw_extent in op:
            if field == 6:
                e = dict(fields(raw_extent)); a, b = e.get(1, 0), e[2]
                require(b > 0 and 0 <= a and a+b <= size//block_size, 'Invalid extent')
                spans.append((a*block_size, b*block_size))
        require(spans and d[1] in (0, 1, 6, 8), 'Unexpected operation')
        if d[1] == 6:
            require(d.get(3, 0) == 0, 'Unexpected zero operation payload')
            req = None
        else:
            a, n = d.get(2, 0), d[3]
            require(blob_offset+a+n <= PAYLOAD_OFFSET+PAYLOAD_SIZE and len(d[8]) == 32, 'Operation outside payload or missing hash')
            req = pool.submit(fetch, blob_offset+a, n)
        operations.append((d, spans, req))
    image = bytearray(size)
    occupied = bytearray(size//block_size)
    for d, spans, req in operations:
        total = sum(n for _, n in spans)
        if req is not None:
            blob = req.result()
            require(hashlib.sha256(blob).digest() == d[8], f'{name}: operation hash mismatch')
            if d[1] == 0:
                buf = blob
            else:
                dec = bz2.BZ2Decompressor() if d[1] == 1 else lzma.LZMADecompressor(format=lzma.FORMAT_XZ, memlimit=256*1024**2)
                buf = dec.decompress(blob, max_length=total+1)
                require(dec.eof and not dec.unused_data, f'{name}: malformed compressed stream')
            require(len(buf) == total, f'{name}: decompressed size mismatch')
        pos = 0
        for start, n in spans:
            a, b = start//block_size, (start+n)//block_size
            require(not any(occupied[a:b]), 'Overlapping extents')
            occupied[a:b] = b'\x01'*(b-a)
            if req is not None:
                image[start:start+n] = buf[pos:pos+n]
            pos += n
    require(all(occupied) and hashlib.sha256(image).digest() == expected, f'{name}: incomplete or wrong image')
    require(image.startswith(b'AVB0' if name == 'vbmeta' else b'ANDROID!'), f'{name}: wrong image magic')
    path = dest / (name+'.img')
    with path.open('xb') as f:
        f.write(image)
    require(hashlib.file_digest(path.open('rb'), 'sha256').digest() == expected, 'On-disk readback mismatch')
    print(f'{name}.img {size} bytes SHA256={expected.hex()}', flush=True)
    return expected.hex()


def main():
    os.umask(0o077)
    manifest, offset = authenticate()
    block_size = dict(manifest).get(3, 4096)
    require(block_size == 4096, 'Unexpected block size')
    parts = {}
    for k, raw in manifest:
        if k == 13:
            part = list(fields(raw)); name = dict(part)[1].decode()
            if name in WANTED:
                require(name not in parts, 'Duplicate target partition'); parts[name] = part
    require(parts.keys() == WANTED.keys(), 'Missing target partitions')
    if OUT.exists():
        for name in WANTED:
            expected = dict(fields(dict(parts[name])[7]))[2]
            with (OUT/(name+'.img')).open('rb') as f:
                require(hashlib.file_digest(f, 'sha256').digest() == expected, 'Existing backup mismatch; not replacing it')
        print('Previously verified images match the signed manifest:', OUT);return
    with tempfile.TemporaryDirectory(prefix='.factory-check-', dir=STOCK) as t:
        dest = Path(t)/'images'; dest.mkdir()
        with ThreadPoolExecutor(max_workers=4) as pool:
            hashes_out = {k: extract(k, parts[k], block_size, offset, dest, pool) for k in WANTED}
        (dest/'SHA256SUMS').write_text(''.join(f'{v}  {k}.img\n' for k,v in hashes_out.items()))
        (dest/'source.json').write_text(json.dumps({'build': BUILD, 'ota': OTA, 'url': URL,
            'verified_payload_metadata_sha256': METADATA_SHA256, 'device_ota_signer_sha256': CERT_SHA256}, indent=2)+'\n')
        dest.rename(OUT)
    print('Host-only extraction complete:', OUT)


if __name__ == '__main__':
    main()
