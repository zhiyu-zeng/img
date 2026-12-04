---
title: frida.re
source: https://frida.re/news/2026/11/29/frida-17-29-0-released/
source_host: frida.re
clip_date: 2026-12-04T18:01:32+08:00
trace_id: ba8e48da-3b4f-470c-b324-35ca83442ff8
content_hash: 4059da75c936436852d494c3f166a2b3a6aa176951a3ec11b86ce4ecc14244b9
status: synced
tags:
  - Frida
  - Hook
series: null
feed_source: Frida Releases
ai_summary: Frida 17.29.0 改进了 Pattern 解码，新增状态、测量与偏移，并修复 iOS RootHide 打包及 teardown 挂起问题。
ai_summary_style: key-points:weak
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 42c75244-d011-81a1-ae71-e4095fcfab78
ioc: null
---

> 💡 **AI 总结（key-points:weak）**
>
> Frida 17.29.0 改进了 Pattern 解码，新增状态、测量与偏移，并修复 iOS RootHide 打包及 teardown 挂起问题。
> 
> - **状态取代 truncated：** `PatternValue` 的 `truncated` 标志被 `status`（complete、truncated、failed）和 `error` 取代；内部的失败会向上传递到根，且优先级高于截断；缺少数据一律算作截断，因此 error 始终表示解码本身失败。读取 `truncated` 的调用方需要更新。
> - **measure() 方法：** `PatternModule.measure()` 与 `decode()` 相同，但只返回值本身（size、status、error、scalar），不返回字段、元素、格式化或可视化，适合只关心长度的场景，例如流分帧。
> - **offset 选项：** `PatternDecodeOptions` 新增 `offset`，用于指明值在数据中的起始位置；传入整个缓冲区后，值可以通过指针跟随到其中的其他位置。
> - **call_function() 签名变化：** pattern 与 function 参数前移，后续参数与 `decode()` 一致，调用方需要适配。
> - **iOS RootHide 支持：** 由 @zqxwce 贡献，frida-server 包以 iphoneos-arm64e 架构发布，与其他两个 iOS 包并列，apt 可识别。
> - **teardown 修复：** 由 @kkuehl 贡献，待回复调用改为按 serial 追踪并逐个移除，避免计数绕过零；`frida_deinit()` 会先要求 agent 卸载，再关闭连接，防止阻塞。

## Frida 17.29.0 Released

release

A release for those decoding data with patterns. A decoded value now says whether it is complete, truncated or failed, and why. There is a cheap way to ask only for a value’s size, and a value placed inside a larger buffer can follow pointers to all of it. Two of these change the API, so check your callers. Beyond patterns, [@zqxwce](https://github.com/zqxwce) added a frida-server package for RootHide jailbreaks, and [@kkuehl](https://github.com/kkuehl) fixed two more hangs on teardown.

## Patterns

### Complete, truncated or failed

A *PatternValue* used to carry a single *truncated* flag, and dropped any error, so a decode that had failed could pass as clean. It now has a *status*, one of *complete*, *truncated* and *failed*, and an *error* holding the message from where it failed. Both cover the value and everything decoded within it: a failure anywhere inside carries up to the root, and outranks truncation. Running out of data is always truncation rather than an error, so an error always means the decode itself failed.

```python
value = module.decode("Packet", data, address)
if value.status == "failed":
    print(value.error)
```

This replaces *truncated*, so code reading that property needs updating.

### Measuring

*PatternModule.measure()* decodes just like *decode()*, but returns only the value itself: its size, status, error and scalar, without fields, elements, formatting or a visualizer. That is for callers that only need to know how large a value is, such as a stream framer deciding where one message ends and the next begins.

```python
size = module.measure("Packet", data, address).size
```

### Values inside a buffer

*PatternDecodeOptions* gained an *offset*, which says where in the data the value starts. Hand over the whole buffer along with the offset, and a value that points elsewhere in it can follow those pointers, which it couldn’t when given only its own slice.

```python
value = module.decode("Packet", data, address, offset=64)
```

### call_function()

The pattern and function name now come first in *call_function()*, so the parameters after them read the same as *decode()* ’s. This is the other change that callers need to adapt to.

### Fixes

-   A bitfield is read in its own byte order.
-   A bitfield’s members can be reached through *parent*.
-   A *while* array whose condition reads nothing that advances now stops once its data runs out, rather than never ending.
-   Decoding goes on past a placement that is cut off. It is away from the cursor, so what follows doesn’t need its size.
-   A placement that gets decoded again keeps its format, name and color, is the one that gets formatted, and stays attached, so the root’s status follows what it now decodes to.

## iOS

[@zqxwce](https://github.com/zqxwce) added a frida-server package for RootHide. It is published next to our other two iOS packages, with the same binaries, under the *iphoneos-arm64e* architecture, so that *apt* on a RootHide device finds it. Thanks!

## Teardown

[@kkuehl](https://github.com/kkuehl) followed up on the hang he fixed in 17.27.5, where the agent’s count of pending calls could wrap below zero. A reply arriving after the connection had closed could still do that, so calls expecting a reply are now tracked by their serial, and each is removed on its reply. He also fixed *frida_deinit()* blocking when the agent in our own process had delegated its code memory: closing the connection alone didn’t make such an agent unload, so it is now asked to first. Thanks!

Enjoy!

### Changelog

-   compiler: Give pattern values a status, and expose their errors, replacing *PatternValue.truncated*.
-   compiler: Add *PatternModule.measure()*.
-   compiler: Add an offset to *PatternDecodeOptions*.
-   compiler: Put *call_function()* ’s pattern and function first.
-   compiler: Read bitfield members through *parent*.
-   patterns: Read a bitfield in its own byte order.
-   patterns: Stop a *while* array that can never end.
-   patterns: Read a cut-off value as truncation, and carry a value’s error up to the root.
-   patterns: Go on past a cut-off placement.
-   patterns: Format a re-decoded placement itself, re-apply its field attributes, and keep it attached.
-   fruity: Package frida-server for RootHide. Thanks [@zqxwce](https://github.com/zqxwce)!
-   agent: Track pending calls by serial. Thanks [@kkuehl](https://github.com/kkuehl)!
-   agent-container: Unload the agent before closing. Thanks [@kkuehl](https://github.com/kkuehl)!
-   swift: Bind pattern measuring, offsets and value status.
