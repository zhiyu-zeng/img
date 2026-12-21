---
title: 【看雪】VMP 3.12.0 IAT 笔记
source: https://bbs.kanxue.com/thread-293962.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-21T12:16:31+08:00
trace_id: 88f32cdf-9843-4d07-a186-80957add5162
content_hash: 25c75f251416880777f84734f285a7baed05d393faf7e0c38770a7538be4eb02
status: synced
tags:
  - 看雪
  - VM保护
  - Android逆向
series: null
feed_source: 看雪·逆向工程
ai_summary: VMP 3.12.0 开了导入保护后，原 `call [IAT]` 被替换为跳板，经多层 `call` 进入 VM，最终在寄存器中算出 `_crt_atexit`、`_configthreadlocale` 等 API 地址并跳入。
ai_summary_style: key-points
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43d75244-d011-8172-87de-c0d65b3cef9d
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> VMP 3.12.0 开了导入保护后，原 `call [IAT]` 被替换为跳板，经多层 `call` 进入 VM，最终在寄存器中算出 `_crt_atexit`、`_configthreadlocale` 等 API 地址并跳入。
> 
> - **跳板形式：** 原 6 字节 `call [IAT]` 变成 5 字节 `call 0x65F973`，该处保存现场后 `call 0x529726`。
> - **栈顶篡改：** `0x52972C` 对 `[esp]` 加 `0x2BCB2C`，把返回地址 `0x65F98F` 改成 `0x91C4BB`，随后它被当指针在 `.O-7` 段中读出已被运行时修改的 dword。
> - **地址还原：** `.O-7` 读出 `0xACB83F67`，在 `0x8F099E` 减去常数 `0x367F97F7` 得 `0x7638A770`，即 `ucrtbase!_crt_atexit`，与原 IAT 目标一致。
> - **现场一致性：** 进入真实 API 时 `eax/esi/edi/ebp/esp/eflags` 与栈内容同原调用点一致，仅 `ebx`、`ecx` 两个 cdecl 易失寄存器被壳用作临时变量。
> - **IAT 修复：** 脚本先放开 `0x401000`/`0x402000` 页权限，再按符号逐个写槽并回填 `FF 25` 间接跳转，仅适用于 x86 本地研究。

好久没写东西了，最近手痒，又把 VMP 捡起来折腾了一阵。以前一直没细看过导入保护：开了以后，原来那条 `call` 到底怎么走。这次拿 3.12.0 给自己的程序加了个壳，挑了两处导入调用往下跟。外面那条 `call` 一个字节都没变，跟进去才发现跳板换了，再往里就是虚拟机。

## 一、样本

壳是自己加的，没接 SDK。这篇只记 IAT 这一段，VM 还原不碰。

保护选项全勾，一个没剩，就想看看 3.12.0 的 IAT 保护做到什么程度。

## 二、OEP

找OEP的方法很简单直接就能找

```
0x401340: E8 1B 03 00 00        call project2.vmp.401660
0x401345: E9 06 FE FF FF        jmp  project2.vmp.401150
0x40134A: CC                    int3
```

入口第一句是 `call 0x401660` 。 `0x401660` 只是 OEP 进来以后调的第一个函数，不是入口，也不是导入跳板，别弄混。

加壳版里这个 `call` ：

```
call  project2.vmp.401D3C
```

可以看到这个call \[iat\]以前是6个字节现在是5个字节

```
0x401D3C: E8 32 DC 25 00        call project2.vmp.65F973
```

看到这层 `call` ，第一反应是进 VM 了。先不下结论，跟进去看它实际干了什么。这条线后面进的是 `0x529726`

## 四、0x65F973 开头几条

```yaml
0x65F973: 52                    push edx
0x65F974: 53                    push ebx
0x65F975: 9C                    pushfd
0x65F976: BB B1 98 8C FA        mov  ebx, FA8C98B1
0x65F97B: 0B DB                 or   ebx, ebx
0x65F97D: F7 C3 3F AB 8F F8     test ebx, F88FAB3F
0x65F983: 8D 1C 9D BB 96 9E 4C  lea  ebx, [ebx*4 + 4C9E96BB]
0x65F98A: E8 97 9D EC FF        call project2.vmp.529726
```

前三条压 edx、ebx 和标志位，保存现场。后面几条乍看像凑数的，其实不是： `test` 写了标志位， `lea` 和 `call` 都不动标志位，进 `0x529726` 第一条 `jge` 就要看这个结果； `lea` 算出来的 `EBX` 在 `0x529726` 里也被读到了。指令长得怪不代表没用。

## 五、0x529726 这一段

F7 单步从 `0x529726` 进来， `jge` 没跳，落到 `0x52972C` ：

```
0x529726: 0F 8D 4F E9 29 00        jge  project2.vmp.7C807B
0x52972C: 81 44 24 00 2C CB 2B 00  add  dword ptr [esp], 2BCB2C
0x529734: 8B D3                    mov  edx, ebx
0x529736: 0F B7 DA                 movzx ebx, dx
0x529739: E8 9A 7D 1F 00           call project2.vmp.7214D8
```

能确定的是栈顶：原来是 `call` 压进去的 `0x65F98F` ， `add` 完变成 `0x91C4BB` 。然后 `EDX` 拿到 `EBX` 的原值 `0x36D0F97F` ， `EBX` 只留低 16 位 `0xF97F` ，接着进 `0x7214D8` 。 `0x91C4BB` 不是跳转目标，第六节会看到它被当成指针，从 `.O-7` 里读了一个 dword。线性反汇编里后面那条 `jmp ebp` ，这次没走到。

## 六、0x91C4BB 到 \_crt_atexit

第五节停在 `0x7214D8` 门口，F7 进去：

```
0x7214D8: push esi
0x7214D9: mov edx, dword ptr ss:[esp+8]     ; 0x91C4BB
0x7214DD: mov edx, dword ptr ds:[edx]       ; 0xACB83F67
0x7214DF: call project2.vmp.5BB076
```

`[esp+8]` 就是刚才 `add` 出来的 `0x91C4BB` ， `mov edx, [edx]` 读出 `0xACB83F67` 。这个 dword 在 `.O-7` 段里，磁盘上是 `0x2C516079` ，运行到这儿已经被改过了。

再往下：

```yaml
0x5BB076: mov dword ptr ss:[esp+C], ebx
0x5BB07A: call project2.vmp.8F0996
0x8F0996: mov esi, dword ptr ss:[esp+10]
0x8F099A: push ebx
0x8F099B: not bx
0x8F099E: lea edx, dword ptr ds:[edx-367F97F7]
0x8F09A4: call project2.vmp.61742E
0x61742E: not byte ptr ss:[esp+4]
0x617432: neg ebx
```

关键在 `0x8F099E` ： `EDX` 还是 `0xACB83F67` ，这里减掉一个常数：

```
0xACB83F67 - 0x367F97F7 = 0x7638A770
```

`0x7638A770` 就是 `ucrtbase!_crt_atexit` ，跟原版 `0x401D3C` 指向的 `_crt_atexit` 对上了。到 `0x617432` 时寄存器长这样：

```toml
eax = 0x402580   ebx = 0x680       ecx = 0x300BF659
edx = 0x7638A770 esi = 0xF97F      edi = 0x4020CC
ebp = 0x19FF14   esp = 0x19FEDC    eflags = 0x216
```

接着跑，断在 `ucrtbase!_crt_atexit` 入口：

```
0x7638A770: mov edi, edi
```

进门时寄存器和栈：

```
eax=0x402580  ebx=0x23E000  ecx=0x4F00004A  edx=0
esi=0x401910  edi=0x4020CC  ebp=0x19FF14    esp=0x19FF08
```

```
0x19FF08: 26 16 40 00   ; 0x401626，调用者那条 call 的返回地址
0x19FF0C: 10 19 40 00   ; 0x401910，arg1（传给 _crt_atexit 的函数指针）
0x19FF10: 70 10 40 00   ; 0x401070
0x19FF14: 2C FF 19 00   ; 0x19FF2C
```

跟 `0x401D3C` 那一刻对一下： `eax` 、 `esi` 、 `edi` 、 `ebp` 、 `esp` 、 `eflags` 都一样，栈也一样， `[esp]` 还是 `0x401626` 。只有 `ebx` （ `0x30D000` → `0x23E000` ）和 `ecx` （ `0x300BF659` → `0x4F00004A` ）变了，这两个是 `cdecl` 里调用者不管的寄存器，壳拿去当临时变量了。

### API 地址是在Reg里出现的

顺着跟，还没进 API 就先在寄存器里看到地址了。跟踪停在 `project2.vmp` 的 `0x9A21F3` ，这时 `EBP` 已经是 `_configthreadlocale` ：

```
0x9A21F3: C1 64 24 00 C4   shl  dword ptr ss:[esp], C4
0x9A21F8: 55               push ebp
0x9A21F9: 0F 88 97 FF B9 FF js  project2.vmp.542196
...
```

寄存器：

```toml
ebp = 0x763A4B50      ; ucrtbase._configthreadlocale
eax = 0x0
ebx = 0x3E7000
ecx = 0x30000
edx = 0x0
esi = 0x401070
edi = 0xCC58F000
esp = 0x19FEFC
```

后面紧挨着一条 `push ebp` 。这张现场只能说明值在 `EBP` 里，它是怎么算出来的看不出来，也不能拿它证明最后跳进 API 用的是哪个槽。

### API 入口的栈

再跑，停在 `ucrtbase` 函数入口：

```
0x763A4B50  mov edi, edi        ; _configthreadlocale
```

进门时寄存器和栈：

```
eax=0  ebx=0x3E7000  ecx=0x30000  edx=0
esi=0x401070  edi=0x4020CC  ebp=0x19FF2C  esp=0x19FF18
```

```
0x19FF10: 50 4B 3A 76   ; 栈顶下方也有一份 0x763A4B50
0x19FF14: 23 1D 40 00   ; 0x401D23，跳板内那条 call 的下一条指令
0x19FF18: F8 10 40 00   ; 0x4010F8，当前 [esp]，API 的返回地址
0x19FF1C: 00 00 00 00   ; arg1 = 0
```

先看栈： `[esp]` 是 `0x4010F8` ，正好是外面 `call 0x401D1E` 的下一条，参数 `0` 跟在后头。 `0x401D23` 也在栈上，但不在栈顶。按这个现场，API 返回时回到 `0x4010F8` 。

## 附：IAT 修复脚本（x86，仅本地研究用）

不放出实际应用代码

```bash
setpagerights 0x401000, "ExecuteReadWrite"
setpagerights 0x402000, "ReadWrite"

[0x402028] = vcruntime140:__current_exception
mov 0x401CAC, #FF 25 28 20 40 00#

[0x402024] = vcruntime140:__current_exception_context
mov 0x401CB2, #FF 25 24 20 40 00#

[0x40202C] = vcruntime140:_except_handler4_common
mov 0x401CB8, #FF 25 2C 20 40 00#

[0x402060] = ucrtbase:_seh_filter_exe
mov 0x401CBE, #FF 25 60 20 40 00#

[0x40207C] = ucrtbase:_set_app_type
mov 0x401CC4, #FF 25 7C 20 40 00#

[0x402044] = ucrtbase:__setusermatherr
mov 0x401CCA, #FF 25 44 20 40 00#

[0x402090] = ucrtbase:_configure_narrow_argv
mov 0x401CD0, #FF 25 90 20 40 00#

[0x40208C] = ucrtbase:_initialize_narrow_environment
mov 0x401CD6, #FF 25 8C 20 40 00#

[0x402058] = ucrtbase:_get_initial_narrow_environment
mov 0x401CDC, #FF 25 58 20 40 00#

[0x402094] = ucrtbase:_initterm
mov 0x401CE2, #FF 25 94 20 40 00#

[0x402064] = ucrtbase:_initterm_e
mov 0x401CE8, #FF 25 64 20 40 00#

[0x40205C] = ucrtbase:exit
mov 0x401CEE, #FF 25 5C 20 40 00#

[0x402088] = ucrtbase:_exit
mov 0x401CF4, #FF 25 88 20 40 00#

[0x4020A8] = ucrtbase:_set_fmode
mov 0x401CFA, #FF 25 A8 20 40 00#

[0x402080] = ucrtbase:__p___argc
mov 0x401D00, #FF 25 80 20 40 00#

[0x402068] = ucrtbase:__p___argv
mov 0x401D06, #FF 25 68 20 40 00#

[0x40204C] = ucrtbase:_cexit
mov 0x401D0C, #FF 25 4C 20 40 00#

[0x402050] = ucrtbase:_c_exit
mov 0x401D12, #FF 25 50 20 40 00#

[0x402054] = ucrtbase:_register_thread_local_exe_atexit_callback
mov 0x401D18, #FF 25 54 20 40 00#

[0x40203C] = ucrtbase:_configthreadlocale
mov 0x401D1E, #FF 25 3C 20 40 00#

[0x402034] = ucrtbase:_set_new_mode
mov 0x401D24, #FF 25 34 20 40 00#

[0x4020AC] = ucrtbase:__p__commode
mov 0x401D2A, #FF 25 AC 20 40 00#

[0x402084] = ucrtbase:_initialize_onexit_table
mov 0x401D30, #FF 25 84 20 40 00#

[0x40206C] = ucrtbase:_register_onexit_function
mov 0x401D36, #FF 25 6C 20 40 00#

[0x402070] = ucrtbase:_crt_atexit
mov 0x401D3C, #FF 25 70 20 40 00#

[0x402074] = ucrtbase:_controlfp_s
mov 0x401D42, #FF 25 74 20 40 00#

[0x402078] = ucrtbase:terminate
mov 0x401D48, #FF 25 78 20 40 00#

log "iat fix"
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/41cac856df50609a.webp)

[#调试逆向](https://bbs.kanxue.com/forum-4-1-1.htm) [#系统底层](https://bbs.kanxue.com/forum-4-1-2.htm) [#软件保护](https://bbs.kanxue.com/forum-4-1-3.htm) [#VM保护](https://bbs.kanxue.com/forum-4-1-4.htm) [#加密算法](https://bbs.kanxue.com/forum-4-1-5.htm)
