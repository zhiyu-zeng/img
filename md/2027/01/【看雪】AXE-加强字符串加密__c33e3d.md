---
title: 【看雪】AXE 加强字符串加密
source: https://bbs.kanxue.com/thread-294121.htm
source_host: bbs.kanxue.com
clip_date: 2027-01-02T12:39:52+08:00
trace_id: 85df9c93-d988-4347-ac76-ed6cbc4a05c4
content_hash: 4fc9b88d376db06d34fda1251af2fd56f1b28f1d39861dcbe780938f92955877
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·逆向工程
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44975244-d011-811d-9a21-d487f88ec255
ioc: null
---

```python
import io
import os
import struct
import sys
import zipfile
 
XOR_KEY = b'0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ'
 
POOL1_START = 0x4C01D6
POOL1_END = 0x4CD679
SBOX_OFF = 0x4754D1
 
POOL2_TABLES = [
    ('gg_xscript',    0x495B96, 0x4961E4, 11),
    ('speed_tools',   0x496210, 0x496A34, 16),
    ('scancode',      0x496BAC, 0x496D5C, 4),
    ('cheat_tools',   0x496F14, 0x4981BC, 32),
    ('risk_score',    0x498DAD, 0x498E54, 4),
    ('virtual_app',   0x4AC1E4, 0x4ABF94, 148),
    ('root_autoclk',  0x4B0C74, 0x4B1700, 13),
    ('builtin_emu',   0x4B4513, 0x4B7500, 75),
    ('LeiDianX86',    0x4B762C, 0x4B8AF8, 130),
    ('NoxX86',        0x4B8D00, 0x4B93A8, 41),
    ('NeteaseX86',    0x4B944C, 0x4BA54C, 112),
    ('XiaoYaoX86',    0x4BA70C, 0x4BAC84, 52),
    ('TianTianX86',   0x4BAD54, 0x4BB704, 74),
    ('LuDaShiX86',    0x4BB82C, 0x4BBF70, 54),
    ('TencentX86',    0x4BC048, 0x4BCCAC, 94),
    ('BlueStacksX86', 0x4BCE24, 0x4BDC5C, 113),
    ('TencentAoYYB',  0x4BDE20, 0x4BF648, 117),
    ('Win11X86',      0x4BF81C, 0x4C0008, 42),
    ('GoogleX86',     0x4C00B0, 0x4C016C, 5),
]
 
CLOUD_ZIPS = [
    ('cloud_feature.xml',  0x4B1734, 6731),
    ('cloud_feature3.xml', 0x4B317F, 0x1394),
]
 
 
def xor36(buf):
    n = len(XOR_KEY)
    return bytes(b ^ XOR_KEY[i % n] for i, b in enumerate(buf))
 
 
def sbox_dec(buf, sbox):
    return bytes(sbox[b ^ 0x23] for b in buf)
 
 
def dec_pool1_one(pool, off):
    seed = pool[off]
    length = pool[off + 1] ^ seed
    k = off % 100
    step = 7 - (k % 7)
 
    key = seed
    out = bytearray(length)
    chk = 0
    for i in range(length):
        c = pool[off + 2 + i] ^ (key & 0xFF)
        out[i] = c
        chk ^= c
        key = (((key + i) ^ k) + step) & 0xFFFFFFFF
 
    ok = (seed ^ pool[off + 2 + length]) == chk
    return bytes(out), length, ok
 
 
def dump_pool1(data):
    pool = data[POOL1_START:POOL1_END]
    res = []
    off = 0
    while off < len(pool):
        raw, ln, ok = dec_pool1_one(pool, off)
        if not ok:
            print(f'pool1 checksum mismatch @ {off}')
        res.append((off, raw.decode('utf-8', 'replace')))
        off += ln + 3
    return res
 
 
def dec_pool2_entry(data, base, rel):
    p = base + rel
    ln = data[p]
    return xor36(data[p + 2:p + 2 + ln]).decode('utf-8', 'replace')
 
 
def dump_pool2(data):
    res = {}
    for name, base, tbl, cnt in POOL2_TABLES:
        offs = struct.unpack_from(f'<{cnt}I', data, tbl)
        res[name] = [dec_pool2_entry(data, base, o) for o in offs]
    return res
 
 
def dump_cloud_xml(data, sbox):
    res = {}
    for name, off, size in CLOUD_ZIPS:
        with zipfile.ZipFile(io.BytesIO(data[off:off + size])) as zf:
            raw = zf.read('cloud_feature.xml')
        # 4B date + 4B big-endian payload len
        plen = struct.unpack_from('>I', raw, 4)[0]
        res[name] = sbox_dec(raw[8:8 + plen], sbox).decode('utf-8', 'replace')
    return res
 
 
def dump_a64(data, sbox):
    start = 0x475816
    eocd = data.find(b'PK\x05\x06', start, 0x494E20)
    with zipfile.ZipFile(io.BytesIO(data[start:eocd + 22])) as zf:
        a64 = zf.read('a64.dat')
 
    magic, cnt = struct.unpack_from('>II', a64, 0)
    if magic != 0x20220118:
        raise ValueError(f'bad a64 magic: {magic:#x}')
 
    mods = {}
    pos = 8
    for _ in range(cnt):
        nlen = struct.unpack_from('>I', a64, pos)[0]
        pos += 4
        mname = xor36(a64[pos:pos + nlen]).decode('ascii')
        pos += nlen
 
        mlen = struct.unpack_from('>I', a64, pos)[0]
        pos += 4
        mods[mname] = sbox_dec(a64[pos:pos + mlen], sbox)
        pos += mlen
    return mods
 
 
def main():
    so_path = sys.argv[1] if len(sys.argv) > 1 else 'libtersafe.so'
    out_dir = sys.argv[2] if len(sys.argv) > 2 else 'out'
    os.makedirs(out_dir, exist_ok=True)
 
    with open(so_path, 'rb') as f:
        data = f.read()
 
    sbox = data[SBOX_OFF:SBOX_OFF + 256]
 
    p1 = dump_pool1(data)
    with open(os.path.join(out_dir, 'pool1.txt'), 'w', encoding='utf-8') as f:
        for off, s in p1:
            f.write(f'{off:5d}\t{s}\n')
    print(f'pool1: {len(p1)} strings')
 
    p2 = dump_pool2(data)
    total_p2 = 0
    with open(os.path.join(out_dir, 'pool2.txt'), 'w', encoding='utf-8') as f:
        for name, items in p2.items():
            total_p2 += len(items)
            f.write(f'[{name}] ({len(items)})\n')
            for s in items:
                f.write(f'{s}\n')
            f.write('\n')
    print(f'pool2: {total_p2} strings')
 
    for name, xml in dump_cloud_xml(data, sbox).items():
        with open(os.path.join(out_dir, name), 'w', encoding='utf-8') as f:
            f.write(xml)
        print(f'pool3: {name} ({len(xml)} bytes)')
 
    for name, img in dump_a64(data, sbox).items():
        with open(os.path.join(out_dir, name), 'wb') as f:
            f.write(img)
        print(f'pool4: {name} ({len(img)} bytes)')
 
 
if __name__ == '__main__':
    main()
```
