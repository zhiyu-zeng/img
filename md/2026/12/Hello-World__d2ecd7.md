---
title: Hello World
source: https://www.cnblogs.com/xtyuns/p/19671105
source_host: www.cnblogs.com
clip_date: 2026-12-22T10:34:39+08:00
trace_id: 0a3298a6-fd42-42ac-8e60-51f03919ae8e
content_hash: 70c77bc8c3e36814c17cc42679bb8c8aa9bee3a42e401cc16d004735a11c81cb
status: synced
tags:
  - 协议分析
  - Android逆向
series: null
feed_source: xtyuns·Android逆向/JSVMP
ai_summary: TL;DR：对 TRPC 消息 `trpc.msg.register_proxy.RegisterProxy.SsoInfoSync` 的完整 protobuf 逐字段解码，字段编号、长度前缀、varint 与嵌套结构均已标明。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43e75244-d011-8150-986a-ee0b25325bab
ioc:
  cves: []
  cwes: []
  hashes:
    - ecdff7e6a99ef7c531bf95553bbcdeb6
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> TL;DR：对 TRPC 消息 `trpc.msg.register_proxy.RegisterProxy.SsoInfoSync` 的完整 protobuf 逐字段解码，字段编号、长度前缀、varint 与嵌套结构均已标明。
> 
> - **顶层字段：** 编号 1–11 依次为 sync_flag(1)、req_random(2)、current_active_stats(4)、group_last_msg_time(5)、c2c_info(6)、normal_cfg(8)、register_info(9)、unknown_f10(10)、app_state(11)，其中字段 4、5、8、9 的实际 tag 表明字段号是跳号排列，说明原协议中还有已删除或未使用的字段。
> - **c2c_info：** 包含 `msg_cookie`、`last_msg_time`、`last_msg_cookie` 三个子项，其中 `msg_cookie` 与 `last_msg_cookie` 同为 `C2cMsgCookie`，且两者携带的 last_msg_time 字节完全一致，而外层 `last_msg_time` 比它们晚约 6 秒。
> - **register_info(PBRegisterRequest)：** 长度 173 字节，内含 32 字节 guid 字符串、`current_version`（应为 "33870"）、`locale_id`=2052（简体中文）以及 `kick_pc`、`set_mute`、`register_type` 等标志位。
> - **device_info 指纹：** 设备名 "samsung-SM-N9700"、vendor_os "d1q"、vendor_name "SAMSUNG"、内核 "12"，`vendor_os_lower` 为完整指纹串 "d1qzc-user 12 SP1A.210812.016 N9700ZCU5HWB2 release-keys"，是一组典型 Android 设备指纹字段。
> - **app_state：** 6 字节，含 `is_delay_request`、"app_state`=1、`silence_state`=0，用于上报客户端前后台与静音状态。

```javascript
trpc.msg.register_proxy.RegisterProxy.SsoInfoSync
08 // 1 varint sync_flag
    DF 0D // 1759
10 // 2 varint req_random
    F2 BE 85 C7 05 // 1491165042
20 // 4 varint current_active_stats
    02 // 2
28 // 5 varint group_last_msg_time
    DD FD 9E CD 06 // 1772601053
32 // 6 Length-delimited c2c_info
16 // len: 22 SsoC2cInfo
    0A // 6-1 Length-delimited msg_cookie
    06 // len: 6 C2cMsgCookie
        08 // 6-1-1 varint last_msg_time
            9E CF 9E CD 06 // 1772595102
    10 // 6-2 varint last_msg_time
        BD FD 9E CD 06 // 1772601021
    1A // 6-3 Length-delimited last_msg_cookie
    06 // len: 6 C2cMsgCookie
        08 // 6-3-1 varint last_msg_time
        9E CF 9E CD 06 // 1772595102
42 // 8 Length-delimited normal_cfg
0D // len: 13 NormalCfg
    0A // 8-1 Length-delimited
    04 // len: 4
        08 // 8-1-1 varint
            2E // 46
        10 // 8-1-2 varint
            00 // 0
    0A // 8-1 Length-delimited
    05 // len: 5
        08 // 8-1-1 varint
            9B 02 // 283
        10 // 8-1-2 varint
            00 // 0
4A // 9 Length-delimited register_info
AD 01 // len: 173 PBRegisterRequest
    0A // 9-1 Length-delimited guid
    20 // len: 32 string
        65 63 64 66 66 37 65 36 61 39 39 65 66 37 63 35 33 31 62 66 39 35 35 35 33 62 62 63 64 65 62 36 // "ecdff7e6a99ef7c531bf95553bbcdeb6"
    10 // 9-2 varint kick_pc
        00 // 0
    1A // 9-3 Length-delimited current_version
    05 // len: 5 string
        // 33 33 38 37 30 // "33870"
    20 // 9-4 varint field_4
        01 // 1
    28 // 9-5 varint locale_id
        84 10 // 2052
    32 // 9-6 Length-delimited device_info
    5E // len: 94 DeviceInfo 
        0A // 9-6-1 Length-delimited device_name
        10 // len: 16 string
            73 61 6D 73 75 6E 67 2D 53 4D 2D 4E 39 37 30 30 // "samsung-SM-N9700"
        12 // 9-6-2 Length-delimited vendor_os
        03 // len: 3 string
            64 31 71 // "d1q"
        1A // 9-6-3 Length-delimited system_kernel
        02 // len: 2 string
            31 32 // "12"
        22 // 9-6-4 Length-delimited vendor_name
        07 // len: 7 string
            53 41 4D 53 55 4E 47 // "SAMSUNG"
        2A // 9-6-5 Length-delimited vendor_os_lower
        38 // len: 56 string
            64 31 71 7A 63 2D 75 73 65 72 20 31 32 20 53 50 31 41 2E 32 31 30 38 31 32 2E 30 31 36 20 4E 39 37 30 30 5A 43 55 35 48 57 42 32 20 72 65 6C 65 61 73 65 2D 6B 65 79 73 // "d1qzc-user 12 SP1A.210812.016 N9700ZCU5HWB2 release-keys"
    38 // 9-7 varint set_mute
        00 // 0
    40 // 9-8 varint register_vendor_type
        01 // 1
    48 // 9-9 varint register_type
        00 // 0
    52 // 9-10 Length-delimited
    04 // len: 4
        08 01 10 01
    58 // 9-11 varint
        00 // 0
    72 // 9-14 Length-delimited
    04 // len: 4
        08 00 10 00
    80 01 // 9-16 varint
        07 // 7
    88 01 // 9-17 varint
        00 // 0
    90 01 // 9-18 varint
        00 // 0
52 // 10 Length-delimited unknown_f10
1A // len 26
    10 // 10-2 varint grp_code
        00 // 0
    22 // 10-4 Length-delimited
    16 // len: 22
        08 // 10-4-1 varint
            00 // 0
        10 // 10-4-2 varint
            9B 8D 9C CD 06 // 1772553883
        1A // 10-4-3 Length-delimited
        0C // len: 12
            08 // 10-4-3-1 varint
            FC D7 FC A6 97 9E 8E AC 09 // 673350753990945788
        10 00
5A // 11 Length-delimited app_state
06 // len: 6 CurrentAppState
    08 // 11-1 varint is_delay_request
        00 // 0
    10 // 11-2 varint app_state
        01 // 1
    18 // 11-3 varint silence_state
        00 // 0
```

作者：xtyuns

出处： [https://www.cnblogs.com/xtyuns/p/19671105](https://www.cnblogs.com/xtyuns/p/19671105)

版权：本作品采用「 [署名-非商业性使用-相同方式共享 4.0 国际](https://creativecommons.org/licenses/by-nc-sa/4.0/) 」许可协议进行许可。

posted @ [xtyuns](https://www.cnblogs.com/xtyuns) 阅读(27) 评论(0) 收藏
