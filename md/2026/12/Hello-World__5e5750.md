---
title: Hello World
source: https://www.cnblogs.com/xtyuns/p/19647747
source_host: www.cnblogs.com
clip_date: 2026-12-22T10:34:18+08:00
trace_id: 9afc27bd-350f-4d63-bee1-a38a0db309b9
content_hash: 5f20c1cbd9116232367565da3d53249a12bca59ff13bdde04149ce41b61d9486
status: synced
tags:
  - 协议分析
  - 密码学
series: null
feed_source: xtyuns·Android逆向/JSVMP
ai_summary: 这里构造了一个 TARS 协议请求包，还给出两个辅助算法：LCG 序列生成与魔改 MurmurHash64。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43e75244-d011-81ca-9c4e-e3eaa6f15cf9
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 这里构造了一个 TARS 协议请求包，还给出两个辅助算法：LCG 序列生成与魔改 MurmurHash64。
> 
> - **封包结构：** `build_tars_req_packet` 以 `10032c3c4003` 为协议版本头，接着拼接 `0x56 + 长度 + servant_name`、`0x66 + 长度 + func_name`，把业务请求用 JceDict 按 `{7: {0: {'req': ...}}}` 嵌套序列化后追加在中间；末尾固定 `8c980ca80c` 作为 context data，最后以 `(字节长度 >> 1) + 4` 生成 4 字节十六进制包头。
> - **LCG 序列：** `generate_lcg_hex` 使用典型 MSVC 参数 `seed = (214013*seed + 2531011) >> 16 & 0x7FFF`，循环 `v5 // 4 + 1` 次，每次取低 15 位拼接成 hex，常用于生成密钥或校验串。
> - **哈希算法：** `hash_murmurhash64` 是 64 位 MurmurHash64 变体，乘子 `0xC6A4A7935BD1E995`、移位 47，初始化时用常量 `0x2733A5BFD097A4DE`、`0xD8CC5A402F685B21`、`0x2F685B21` 对长度与 seed 做位掩码混合，随后按 8 字节分块处理并补尾块。
> - **元信息：** 作者为 xtyuns，发布于 cnblogs，采用 CC BY-NC-SA 4.0 许可。

```python
def build_tars_req_packet(servant_name, func_name, req):
    req_buffer = dumps(JceDict({
        7: dumps(JceDict({
            0: {
                'req': dumps(req)
            }
        }))
    }))
    req_packet_hex = '10032c3c4003'  # protocol version
    req_packet_hex += '56' + format(len(servant_name), '02x') + servant_name.encode().hex()
    req_packet_hex += '66' + format(len(func_name), '02x') + func_name.encode().hex()
    req_packet_hex += req_buffer.hex()
    req_packet_hex += '8c980ca80c'  # context data
    logger.debug("req_packet: %s", loads(bytes.fromhex(req_packet_hex)))
    r_head = format((len(req_packet_hex) >> 1) + 4, '08x')
    return r_head + req_packet_hex

def generate_lcg_hex(seed: int, v5: int) -> str:
    result = []
    loop_count = v5 // 4 + 1

    for _ in range(loop_count):
        v20 = (214013 * seed + 2531011) >> 16
        seed = v20 & 0x7FFF
        result.append(f"{seed:x}")

    return "".join(result)

def hash_murmurhash64(data_str: str, seed: int) -> int:
    MASK64 = 0xFFFFFFFFFFFFFFFF
    M = 0xC6A4A7935BD1E995
    R = 47

    CONST2 = 0x2733A5BFD097A4DE
    CONST3 = 0xD8CC5A402F685B21
    CONST4 = 0x2F685B21

    data_bytes = data_str.encode()
    data_len = len(data_bytes)

    v3 = (M * data_len) & MASK64
    h = ((~v3 & CONST2) | (v3 & CONST3)) ^ ((~seed & CONST2) | (seed & CONST4))

    block_size = data_len >> 3
    mv = memoryview(data_bytes)
    for i in range(block_size):
        k = int.from_bytes(mv[i * 8:(i + 1) * 8], 'little')

        k = (k * M) & MASK64
        k ^= k >> R
        k = (k * M) & MASK64

        h ^= k
        h = (h * M) & MASK64

    remaining = data_len & 7
    if remaining > 0:
        tail_index = block_size * 8
        tail = 0
        for i in range(remaining):
            tail |= mv[tail_index + i] << (8 * i)
        h ^= tail
        h = (h * M) & MASK64

    h ^= h >> R
    h = (h * M) & MASK64
    h ^= h >> R

    return h
```

作者：xtyuns

出处： [https://www.cnblogs.com/xtyuns/p/19647747](https://www.cnblogs.com/xtyuns/p/19647747)

版权：本作品采用「 [署名-非商业性使用-相同方式共享 4.0 国际](https://creativecommons.org/licenses/by-nc-sa/4.0/) 」许可协议进行许可。

posted @ [xtyuns](https://www.cnblogs.com/xtyuns) 阅读(34) 评论(0) 收藏
