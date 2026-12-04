---
title: 【微信】2026 ISCC 博弈对抗赛 WP（二）：Reverse 与 Mobile
source: https://mp.weixin.qq.com/s/JNHmMBgNJkR1IgzcvDjsrw
source_host: mp.weixin.qq.com
clip_date: 2026-12-04T08:51:07+08:00
trace_id: 94a5c031-19f9-4197-8c9c-f8fe912962fb
content_hash: f4cdd70613fac4f8a1cc0dca45c909d57823ea1bea1f4dc62643f980234e2a0a
status: synced
tags:
  - 微信
  - CTF
  - Android逆向
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: 逆向题包含 Windows 侧的反向程序（虚拟机解释器和 z3 求解）与 Android 侧的一款 APK（JNI 注册 + 多层编码链），最终得到两个 flag。
ai_summary_style: key-points
images_status:
  total: 24
  succeeded: 24
  failed_urls: []
notion_page_id: 42c75244-d011-8193-b34b-d19bb08c6d49
ioc:
  cves: []
  cwes: []
  hashes:
    - 1889fda412fc0920896909a74fc23e57063099563290e1a3bc3fb5d93cc3b954
    - 196e32f2114023244feff77e5b2a8cc5
    - 1b432d1571304d741e3f2e11044348756d352e670f433e011036236572433e73
    - 90a1c79b70200cde3e97b4e98a850eb832ced3f08ecb4db2ee0bb81b3e25ceac
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 逆向题包含 Windows 侧的反向程序（虚拟机解释器和 z3 求解）与 Android 侧的一款 APK（JNI 注册 + 多层编码链），最终得到两个 flag。
> 
> - **Reverse 主流程：** 程序从数据帧中解析出 10 个字符的映射表，再区分两条指令通道；每条指令通道的字节要与 A50 生成的 key 进行异或运算，然后才会被识别为操作码。这意味着需要先还原帧结构和执行模型，才能反汇编出逻辑。
> - **字节码语义：** 解释器包含 11 个操作：取字符、赋立即数、异或、加法、8 位循环左移、比较并失败返回、状态更新、跳转、结束、交换，以及一个混合操作（涉及两字节混淆和大表运算）。校验逻辑是 30 轮“加法/异或后再比较”。
> - **Reverse 求解：** 将逐轮约束交给 z3，字符集限制为数字和大小写字母，得到 26 字符中间串 `x52So5srqAZIPtrsaY9IrdEnUZ`，flag 为 `ISCC{...}`。
> - **Mobile 结构：** `libbistro.so` 通过 `JNI_OnLoad` 动态注册 10 个 native 方法（f1/f2/f3/f9 返回 key，f4/f7/f8 返回 int，f10 汇总四段 16 字符组成目标哈希），Java 层 A5 校验 `C3.f0(C3.f0(input)) == N0.f10()`；另有一处 `R3.f0()` 是故意设置的假哈希。
> - **Mobile 解码链：** 12 轮每轮对应不同操作组合（AES-CBC、异或+倒序、CRC32 置换+base64 等）；逆序解密后，每轮只要取 f4/f8 的两个位置字符（p1/p2），再按 mark 序列排序，即可拼出 24 字符串 `!VZCZWhzw@b._TP7SsLK77q^`。

**ljnljn学习之路** *2026年12月2日 00:00*

## reverse

先看一下main函数

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/363f0de35bec1201.jpg)

首先定位到了sub_140002050处理的是v5的数据帧

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/63b584ea1879cadf.jpg)

主要是抛出异常然后进行处理

看一下Handler

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fd1293f0c4739f29.jpg)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a6cd74f78821ebda.jpg)

sub_140001FD0是负责处理的函数

追到了sub_140001B40 先更新了一下标志位, 然后最后的二和三的数据帧负责具体的执行

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b206b4325c21d7f1.jpg)

拿到了sub_140001480 解释器

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9112442eb83caccb.jpg)

0: 取一个字符  
1: 把下一个数作为立即数放进v10  
2: v16 ^= v10  
3: v16 += v10  
4: v16 = rol8(v16, n)  
5: if (v16!= n) return 0  
6: 更新状态  
7: jump  
8: end  
9: swap(v16, v10)

10: 复杂变换，更新 v16/v48/v11

用本地AI搓了一个小型的解释器

```python
import struct  

FRAMES = [  
    "000001013a6d253f70d2eabf8b131e77398908f5915824b7",  
    "01000101dafcb04e0fd9b8938a03960872288f39d0a041a9",  
    "02000101512e18767578fb9baa976b71f0caec96f358e72e",  
    "03000101fab99838994b02c9280f7391e28e3150309846d9",  
    "040001016206bd4f92be404fb4807e4c0af76b31f0bf2a79",  
    "040001016206bc4e92be404fb4807e4c0af76b31f0bf2a79",  
    "0500010121b13a00e64288379654f554085356e89936c09d",  
    "06000101064c16e54a2b5486f07e6e671c0b484fcaac35f7",  
    "07000101f52dbb7790a2df5221c6eab9dfdce4cb029f654e",  
    "0800010182f73d8f57c9a62a141c988ee1226d9c311d2fa2",  
    "090001016b86d0ffb4a7f31e109bd0c4f35a0809dfc2f651",  
    "0a00010172b18e5a00bf9a018bb60fef4ab7b2d8ed99cd65",  
    "0b0001013dcc5f1286106f95c82205e9941066f1ddf28860",  
    "0c000101e8522c3b1d9bfdc4fd86be27b33fbeb24d08a1c1",  
    "0d00010132cad4fa20e13f4acfdef2d539ecd94337eb364d",  
    "0c000101e8522cbb1d9bfdc4fd86be27b33fbeb24d08a1c1",  
    "0e00010118fecf467d541303986f0894b843078b6b61990c",  
    "0f000101a79108cbe7c44df035e4921ea453c25611353cd4",  
    "100001014a58002f188207903a258c3d21dc0b41e90883ef",  
    "11000101fa4bc367fc085f4af46780ac92fa29e82c478d54",  
    "1200010190c483893527fdfd693ab996f476627aa1d8e72a",  
    "13000101781235cb63d484207edf0672529898dfdf6c65e5",  
    "140001016eff94ef86c38e9111b7f6e518521565359488d9",  
    "150001013f63bda732bdfd1e319404a1795696473b9aef64",  
    "160001013110f1d98e5871b0dc1c10aad62a1714462d12a2",  
    "17000101e8f5bd3536c6e1d00f9bc350c064c6d3c6c14c11",  
    "160001017110f1d98e5871b0dc1c10aad62a1714462d12a2",  
    "1800010112bd1ee7886adec4de72900d55c6ce166d85c84a",  
    "190001018b1c57aab6468a4a69f3c487c80c5a04778914c1",  
    "1a000202b26f22f1389eca8e171fb35cb7ee9ea7c950e76f",  
    "1b000202bb381fcf7ca64f8b919b241d98462401f250a5a9",  
    "1c000202e70b1163bf760723b2a0b9de7fe4f97fc3c76cb7",  
    "1d0002022bbc3f4f86c984b00e5a1d05d9b89577fd22d2d5",  
    "1e0002020a42ae2e5d1e9dec8a7770e25e814107d4d6e886",  
    "1f0002029d59f1b830aed8a51cd9b8a61fc55ebde73ab48d",  
    "20000202da0787ea601fe905c27813ba436e8869042edd28",  
    "210002021a26061e0d50b7a8fc03efebf28a138c6df8a299",  
    "22000202d3f20cadde74e60a813fd68eb4804a634f442e24",  
    "23000202fe4ee2c648969b4bb7fd2e39d854a3c440fe3935",  
    "210002021a66061e0d50b7a8fc03efebf28a138c6df8a299",  
    "240002026d501979c419bfa551d68e96ff98cda60286530a",  
    "2500020234d5966100bb2f79746b03fef923dd58cc650429",  
    "260002022cf4d93e105f38e1f739ac75a4bd96f8db6baf47",  
    "27000202cfbdd61d2fab806705714ab4a932b51515180d1f",  
    "28000202a26871bb4224249a77c02db109a8adfb699e2472",  
    "29000202aaeb18ae52694473985d65908aed6df06e8c7750",  
    "2a000202f1059cb19c7af394983ad20f4edc57efa977eefa",  
    "2b0002023a952425206bc8204c7e47ea9bffc773382e5f9b",  
    "2c000303e3fcd81adf180c2d265b461873e251fd3ae8114b",  
    "2d000303216e3f165e44669fd0a4840cab0526a5c28a23c9",  
    "2e00030305260bb366e143cbe59a558ca6758f6152396901",  
    "2b0002033a952425206bc8204c7e47ea9bffc773382e5f9b",  
    "2f000303f0e1e075acbebedd5c72473c0a4c0ac0d4afda85",  
    "300003036acd59b885fd504b548d350cd6fb9e0b0cf15e56",  
    "310003033bbddf865dd4147534dbe5f196b7a26f36dd71bd",  
    "3200030312af21bcca1e8de55b35086af426efb11d463ec0",  
    "330003037dbb3276b679deecae0be01fe7512b121fd66b07",  
    "340003036809e1495bb82531c82a2c8f873ae19693c2d533",  
    "350003032d87ded92b3a4edf1bf82251cc9df6ff60212695",  
    "360003031e582d87b0678d42e63536433b6ecf48df2ea70e",  
    "330003027dbb3276b679deecae0be01fe7512b121fd66b07",  
    "37000303a545b01d9aa9728ff35fd5e5bca2bda2418dc60d"]  

TABLE = [0xA6, 0xB1, 0xC2, 0xD3, 0xE4, 0xF5, 0x86, 0x97, 0x78, 0x69]  


def rol32(x, r):  
    r &= 31  
    return ((x << r) | (x >> (32 - r))) & 0xffffffff  


def mix(fid, seed, typ, i):  
    v5 = ((270549121 * typ) & 0xffffffff) ^ ((seed << 11) & 0xffffffff)  
    v6 = (fid + i + typ + 2 * i) & 0x1f  
    v7 = ((2135587861 * i) & 0xffffffff) ^ ((73244475 * fid) & 0xffffffff) ^ v5 ^ 0x9E3779B9  
    return rol32(v7, v6)  


def decode_frame(fr):  
    fid = struct.unpack_from('<H', fr, 0)[0]  
    t2 = fr[2]  
    t3 = fr[3]  
    seed = struct.unpack_from('<H', fr, 4)[0]  
    payload = struct.unpack_from('<4I', fr, 8)  
    dec = [payload[i] ^ mix(fid, seed, t3, i) for i in range(4)]  
    return fid, t2, t3, dec  


def A50(x):  
    return (x ^ ((x + 17) & 0xff) ^ ((41 * x) & 0xff) ^ 0x5A) & 0xff  


def build():  
    mapping = [0] * 26  
    code = [[], []]  
    accepted = 0  

    for hexstr in FRAMES:  
        fr = bytes.fromhex(hexstr)  
        fid, t2, t3, dec = decode_frame(fr)  
        v21, v22, v23, v24 = dec  

        if t2 != t3 or t2 not in (1, 2, 3) or fid != accepted:  
            continue  

        if t2 == 1:  
            sym = (v21 >> 16) & 0xff  
            if (v21 & 0xff) != 1 or ((v21 >> 8) & 0xff) != fid or sym >= 26 or v22 != 0x54574154:  
                continue  
            mapping[fid] = sym  
        else:  
            if ((v21 >> 24) & 0xff) != 0xD2:  
                continue  
            if ((v21 >> 16) & 0xff) != t2:  
                continue  
            if ((v21 >> 8) & 0xff) != fid:  
                continue  
            if (v21 & 0xff) != 12:  
                continue  
            code[t2 - 2] += list(struct.pack('<III', v22, v23, v24))  

        accepted += 1  

    return mapping, code  


def opcode(byte, key):  
    t = byte ^ key  
    if t == 0x4B:  
        return 10  
    if t == 0x5C:  
        return 10  
    if t in TABLE:  
        return TABLE.index(t)  
    return -1  


def disasm(code, key, name):  
    print()  
    print(name)  
    print('-' * 50)  

    pc = 0  
    while pc < len(code):  
        start = pc  
        op = opcode(code[pc], key)  

        if op == 0:  
            x = code[pc + 1]  
            print('v16 = cred[perm[%d]]' % x)  
            pc += 2  

        elif op == 1:  
            x = code[pc + 1]  
            print('v10 = %d' % x)  
            pc += 2  

        elif op == 2:  
            print('v16 ^= v10')  
            pc += 1  

        elif op == 3:  
            print('v16 += v10')  
            pc += 1  

        elif op == 4:  
            x = code[pc + 1]  
            print('v16 = rol8(v16, %d)' % (x & 7))  
            pc += 2  

        elif op == 5:  
            x = code[pc + 1]  
            print('if (v16 != %d) return 0' % x)  
            pc += 2  

        elif op == 6:  
            print('state = rol8(state ^ v11, 1)')  
            pc += 1  

        elif op == 7:  
            x = code[pc + 1]  
            print('pc += %d' % (x + 2))  
            pc += 2 + x  

        elif op == 8:  
            print('return 1')  
            break  

        elif op == 9:  
            print('swap(v16, v10)')  
            pc += 1  

        elif op == 10:  
            a, b, c = code[pc + 1], code[pc + 2], code[pc + 3]  
            print('mix cred[perm[%d]], cred[perm[%d]]' % (a, b))  
            pc += 4  

        else:  
            print('???')  
            break  


def main():  
    mapping, code = build()  

    print('mapping =', mapping)  
    print('channel0 length =', len(code[0]))  
    print('channel1 length =', len(code[1]))  

    disasm(code[0], A50(2), 'channel 0')  
    disasm(code[1], A50(3), 'channel 1')  

    print()  
    print('channel 0 compares:')  
    pc = 0  
    while pc < len(code[0]):  
        op = opcode(code[0][pc], A50(2))  
        if op == 5:  
            print(code[0][pc + 1], end=' ')  
            pc += 2  
        elif op in (0, 1, 4):  
            pc += 2  
        elif op == 10:  
            pc += 4  
        elif op == 7:  
            pc += 2 + code[0][pc + 1]  
        else:  
            pc += 1  
    print()  

    print('channel 1 compares:')  
    pc = 0  
    while pc < len(code[1]):  
        op = opcode(code[1][pc], A50(3))  
        if op == 5:  
            print(code[1][pc + 1], end=' ')  
            pc += 2  
        elif op in (0, 1, 4):  
            pc += 2  
        elif op == 10:  
            pc += 4  
        elif op == 7:  
            pc += 2 + code[1][pc + 1]  
        else:  
            pc += 1  
    print()  


main()
```

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a42a437d0430d4ac.jpg)

分析结果说明这是一个30轮对字符进行加法或异或后进行比较的运算

写出解题脚本

```python
from z3 import *  

perm = [23, 9, 15, 1, 10, 3, 13, 20, 7, 19, 17, 4, 2, 14, 18, 0, 22, 16, 11, 25, 21, 8, 6, 12, 24, 5]  

code0 = bytes.fromhex(  
    "bf 00 52 05 0b 03 ec 6f 9f bf 01 45 06 0c 03 a8 d9 db ec a6 9f "  
    "bf 02 45 07 0d 06 a8 2c ca ec d7 9f bf 03 52 08 0e 02 ec 1e 9f "  
    "bf 04 45 09 0f 07 a8 95 db ec ae 9f bf 05 52 0a 00 06 a8 91 ca "  
    "ec 7d 9f 8e 01 ff bf 06 45 0b 01 05 ec 88 9f bf 07 45 0c 02 05 "  
    "a8 8e db ec 51 9f bf 08 45 0d 03 04 a8 83 ca ec f8 9f bf 09 45 "  
    "0e 04 02 ec 42 9f bf 0a 52 0f 05 04 a8 5c db ec 12 9f bf 0b 45 "  
    "00 06 02 a8 37 ca ec ce 9f 8e 01 ff bf 0c 45 01 07 06 ec 5a 9f "  
    "bf 0d 45 02 08 03 a8 23 db ec 47 9f bf 0e 45 03 09 03 a8 e8 ca "  
    "ec 0d 9f bf 0f 45 04 0a 02 ec c7 9f bf 00 52 05 0b 07 a8 51 db "  
    "ec 00 9f bf 01 52 06 0c 02 a8 b3 ca ec a0 9f 61 00 00 00 00 00 "  
    "00 00 00 00 00"  
)  

code1 = bytes.fromhex(  
    "90 00 6a 10 13 04 c3 3b b0 90 05 6a 11 14 04 87 06 f4 c3 f6 b0 "  
    "90 0a 7d 12 15 04 87 5c e5 c3 24 b0 90 00 7d 13 16 04 c3 f1 b0 "  
    "90 05 6a 14 17 05 87 33 f4 c3 40 b0 90 0a 7d 15 18 06 87 54 e5 "  
    "c3 1f b0 a1 01 ff 90 00 7d 16 19 06 c3 b8 b0 90 05 7d 17 10 03 "  
    "87 ca f4 c3 ea b0 90 0a 7d 18 11 03 87 61 e5 c3 7a b0 90 00 6a "  
    "19 12 03 c3 d2 b0 90 05 6a 10 13 04 87 86 f4 c3 1f b0 90 0a 7d "  
    "11 14 03 87 79 e5 c3 e4 b0 a1 01 ff 4e 00 00 00 00 00 00 00 00 "  
    "00 00 00"  
)  

T = [0xA6, 0xB1, 0xC2, 0xD3, 0xE4, 0xF5, 0x86, 0x97, 0x78, 0x69]  


def rol8(x, r):  
    r = r & 7  
    return ((x << r) | LShR(x, (8 - r) & 7)) & 0xff  


cred = [BitVec('c%d' % i, 8) for i in range(26)]  
s = Solver()  

for c in cred:  
    s.add(Or(And(c >= 0x30, c <= 0x39),  
             And(c >= 0x41, c <= 0x5a),  
             And(c >= 0x61, c <= 0x7a)))  

state = BitVecVal(0x42, 8)  

for code, key in ((code0, 0x19), (code1, 0x36)):  
    pc = 0  
    v16 = BitVecVal(0, 8)  
    v10 = BitVecVal(0, 8)  
    v11 = BitVecVal(0, 8)  
    v48 = state & 1  

    while True:  
        t = code[pc] ^ key  

        if t == 0x4B:  
            s.add(v48 == 0)  
            op = 10  
        elif t == 0x5C:  
            op = 10  
        else:  
            op = T.index(t)  

        if op == 0:  
            v16 = cred[perm[code[pc + 1]]]  
            pc += 2  

        elif op == 1:  
            v10 = BitVecVal(code[pc + 1], 8)  
            pc += 2  

        elif op == 2:  
            v16 = v16 ^ v10  
            pc += 1  

        elif op == 3:  
            v16 = (v16 + v10) & 0xff  
            pc += 1  

        elif op == 4:  
            v16 = rol8(v16, BitVecVal(code[pc + 1], 8))  
            pc += 2  

        elif op == 5:  
            s.add(v16 == BitVecVal(code[pc + 1], 8))  
            pc += 2  

        elif op == 6:  
            state = rol8(state ^ v11, BitVecVal(1, 8))  
            pc += 1  

        elif op == 7:  
            pc = pc + 2 + code[pc + 1]  

        elif op == 8:  
            break  

        elif op == 9:  
            v16, v10 = v10, v16  
            pc += 1  

        elif op == 10:  
            a, b, c = code[pc + 1], code[pc + 2], code[pc + 3]  
            pc += 4  

            A = cred[perm[a]]  
            B = cred[perm[b]]  

            r13 = rol8(v16, BitVecVal(1, 8)) ^ B  
            r13 = (r13 + (rol8(A, BitVecVal(3, 8)) ^ v16)) & 0xff  
            r13 = r13 ^ If(v48 == 0, BitVecVal(0, 8), rol8(B, BitVecVal(2, 8)))  

            v16 = (rol8(((v16 + A) & 0xff) ^ B, BitVecVal(c, 8) + v48) + (r13 ^ BitVecVal(0x5D, 8))) & 0xff  
            v48 = (v48 ^ (LShR(r13, 1) ^ state)) & 1  
            v11 = r13  

print(s.check())  

m = s.model()  
inner = ''.join(chr(m[c].as_long()) for c in cred)  
print(inner)  
print('ISCC{' + inner + '}')
```

得到flag: ISCC{x52So5srqAZIPtrsaY9IrdEnUZ}

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bee646efb2141e13.jpg)

## mobile

MainActivity负责加载 bistro以及调用 stringFromJNI()。  
需要分析一下libbistro.so

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9dd79d9cac9ebc18.jpg)

N0 列出 10 个 native (f5/f6 是两个字符串变换，f1/f2/f3/f9 返回 key，f4/f7/f8 返回 int，f10 返回最终哈希)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6f5dec6d46847b6b.jpg)

A4 调 C1，C1 先调 C0 做变换，再和 M0.f4() 比较  
下面是区分大小写的 equals

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dca3cdcdf58771b4.jpg)

C0 就是按 R1 给的顺序依次调用 O0~O5

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bb7ea5fce1a9267c.jpg)

最终校验 A5：C3.f0(C3.f0(input)) 和 N0.f10()  
上面还有一处 R3.f0()是诱饵哈希

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a4749c172823f97c.jpg)

R0 是 12 轮数据，第 5 个参数就是每道菜的码

```java
arrayList.add(new M0(1, "Moon Rabbit", "Sugar Toast", "Mint", "160a0d3b0901440866151b20", 1, 0));        arrayList.add(new M0(2, "Little Fox", "Milk Pudding", "Cream", "K[zwu}#35bS@", 2, 0));  
        arrayList.add(new M0(3, "Sleepy Bear", "Honey Cake", "Peach", "17720240251008E52B31480697", 3, 0));  
        arrayList.add(new M0(4, "Blue Cat", "Berry Pie", "Lemon", "196E32F2114023244FEFF77E5B2A8CC5", 4, 0));  
        arrayList.add(new M0(5, "Tiny Duck", "Matcha Roll", "Mint", "144D50177E5253524E2E2B1E", 5, 0));  
        arrayList.add(new M0(6, "Red Panda", "Cocoa Tart", "Cream", "4LWzsLW/v7/ov+u9uqD0o6GlpKCiqq78", 6, 0));  
        arrayList.add(new M0(7, "Cloud Deer", "Vanilla Soup", "Peach", "3DD80DF2240A9C4608989E4AAC", 7, 0));  
        arrayList.add(new M0(8, "Star Mouse", "Apple Crepe", "Lemon", "90A1C79B70200CDE3E97B4E98A850EB832CED3F08ECB4DB2EE0BB81B3E25CEAC", 8, 0));  
        arrayList.add(new M0(9, "Soft Bunny", "Lemon Pie", "Mint", "t8bAw7a/vsu+ubzNuKWmo9Ws0aGmrqHco66krqiYmOA", 9, 0));  
        arrayList.add(new M0(10, "Night Owl", "Rose Jelly", "Cream", "19645E256810273A19602F261B1621471F135E5415615142191E5E556912533A6A132A2115115742191E2722191E53406D11", 10, 0));  
        arrayList.add(new M0(11, "White Hamster", "Caramel Toast", "Peach", "1B432D1571304D741E3F2E11044348756D352E670F433E011036236572433E73", 11, 0));  
        arrayList.add(new M0(12, "Small Dragon", "Sesame Cake", "Lemon", "s7e3t+G7u7y7tb+6vaako6GkoqKira/+", 12, 0));
```

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/88a7d35aeb84cdd2.jpg)

R1 给定了每轮循环的操作

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d1929a488547fc7c.jpg)

O0/O1/O2把数据传给native O3 是标准 AES，key/iv 分别来自来自 f1()/f2()

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/650c1d7f0846833e.jpg)

E 先把字节和 V0^V1 异或，整体倒序，再异或 f3()）

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/88e30e02b1ce0b8f.jpg)

F 用 CRC32(“moe-kitchen-2026”) 做置换，再异或 (i+crc)&0xFF，最后 base64 去 padding

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/eda1d6585abbfe1d.jpg)

JNI_OnLoad 先 vm->GetEnv，再依次调三个辅助函数，往 N0 和 MainActivity 注册方法  

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9aed1eced1da4b46.jpg)

注册表在.data.rel.ro  
得到了对应的地址

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/99a5cfccda895128.jpg)

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b7dc6b614b2a1ac8.jpg)

  

拿到了f1和f8的key

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6cd7d3bd504c0962.jpg)

f10 把四段 16 字符拼起来，就是最终目标哈希

1889fda412fc0920 + 896909a74fc23e57 + 063099563290e1a3 + bc3fb5d93cc3b954  
\= 1889fda412fc0920896909a74fc23e57063099563290e1a3bc3fb5d93cc3b954

mark = \[4,9,2,7,12,11,5,1,8,10,3,6\]

  
解密后校验, 返回高24位

结合本地ai作出一个对于每一轮的逆序脚本

```python
import base64, zlib  
from Crypto.Cipher import AES  

sugar = b"MoeSugar"  
milk  = b"MoeMilk"  
cute  = b"CuteCafe"  
key   = b"BistroKey2026!@#"  
iv    = b"MoeKitchen2026!?"  
ekey  = b"SoftFork"  
crc   = zlib.crc32(b"moe-kitchen-2026")  

def ror(x, n):  
    return ((x >> n) | (x << (8 - n))) & 0xff  

def inv_a(s):  
    b = bytes.fromhex(s)  
    return bytes(b[i] ^ sugar[i % 8] for i in range(len(b))).decode()  

def inv_b(s):  
    b = bytearray(s.encode())  
    for i in range(len(b) // 2):  
        j = len(b) - 1 - i  
        x, y = b[i], b[j]  
        b[i] = (x & 0x70) | (y & 0x8f)  
        b[j] = (y & 0x70) | (x & 0x8f)  
    return b.decode()  

def inv_c(s):  
    b = bytes.fromhex(s)[:-1]  
    return bytes(ror(b[i], (3 * i) % 8) ^ milk[i % 7] for i in range(len(b))).decode()  

def inv_d(s):  
    p = AES.new(key, AES.MODE_CBC, iv).decrypt(bytes.fromhex(s))  
    return p[:-p[-1]].decode()  

def inv_e(s):  
    b = bytes(x ^ cute[i % 8] for i, x in enumerate(bytes.fromhex(s)))[::-1]  
    return bytes(x ^ ekey[i % 8] for i, x in enumerate(b)).decode()  

def inv_f(s):  
    b = base64.b64decode(s + "=" * (-len(s) % 4))  
    b = bytes(x ^ ((i + crc) & 0xff) for i, x in enumerate(b))  
    n = len(b)  
    perm = list(range(n))  
    for i in range(n):  
        j = (i * 7 + crc) % n  
        perm[i], perm[j] = perm[j], perm[i]  
    out = bytearray(n)  
    for i in range(n):  
        out[perm[i]] = b[i]  
    return out.decode()  

codes = {  
    1:  "160a0d3b0901440866151b20",  
    2:  "K[zwu}#35bS@",  
    3:  "17720240251008E52B31480697",  
    4:  "196E32F2114023244FEFF77E5B2A8CC5",  
    5:  "144D50177E5253524E2E2B1E",  
    6:  "4LWzsLW/v7/ov+u9uqD0o6GlpKCiqq78",  
    7:  "3DD80DF2240A9C4608989E4AAC",  
    8:  "90A1C79B70200CDE3E97B4E98A850EB832CED3F08ECB4DB2EE0BB81B3E25CEAC",  
    9:  "t8bAw7a/vsu+ubzNuKWmo9Ws0aGmrqHco66krqiYmOA",  
    10: "19645E256810273A19602F261B1621471F135E5415615142191E5E556912533A6A132A2115115742191E2722191E53406D11",  
    11: "1B432D1571304D741E3F2E11044348756D352E670F433E011036236572433E73",  
    12: "s7e3t+G7u7y7tb+6vaako6GkoqKira/+",  
}  

ops = {  
    1: "A", 2: "B", 3: "C", 4: "D", 5: "E", 6: "AF",  
    7: "BC", 8: "CD", 9: "DF", 10: "ACE", 11: "BDE", 12: "ABF",  
}  

inv = {"A": inv_a, "B": inv_b, "C": inv_c, "D": inv_d, "E": inv_e, "F": inv_f}  

for r in range(1, 13):  
    s = codes[r]  
    for op in ops[r][::-1]:  
        s = inv[op](s)  
    print(r, ops[r], repr(s))
```

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/dc528f34f04dbc81.jpg)

得到了每一轮的输出

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bd327efa71a9ffea.jpg)

S1里有提示: 每道菜码只有两个地方,就是 f4f8的p1p2

|     |     |     |     |     |
| --- | --- | --- | --- | --- |
| 轮   | p1  | p2  | 取出  | mark |
| 1   | 3   | 8   | hz  | 4   |
| 2   | 2   | 6   | Ss  | 9   |
| 3   | 1   | 10  | ZC  | 2   |
| 4   | 4   | 9   | \_T | 7   |
| 5   | 5   | 11  | q^  | 12  |
| 6   | 3   | 7   | 77  | 11  |
| 7   | 2   | 12  | w@  | 5   |
| 8   | 1   | 5   | !V  | 1   |
| 9   | 6   | 10  | P7  | 8   |
| 10  | 4   | 8   | LK  | 10  |
| 11  | 7   | 11  | ZW  | 3   |
| 12  | 3   | 9   | b.  | 6   |

按 mark 升序排：8,3,11,1,7,12,4,9,2,10,6,5，拼出 24 字符：

`!VZCZWhzw@b._TP7SsLK77q^`

得到flag

ljnljn的CTF WriteUp · 目录
