---
title: 【看雪】古法逆向：使用ebpf追踪和kpm模块绕过ijm企业壳的frida检测
source: https://bbs.kanxue.com/thread-293994.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-23T22:09:06+08:00
trace_id: 604b4fd9-207b-43df-81a6-124927b4d0c2
content_hash: 16d869590a15496a59283992770af73c77b8969b1b18551ba95826f59ccaee94
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·Android安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 40
  succeeded: 40
  failed_urls: []
notion_page_id: 43f75244-d011-81ce-a7c1-f261edda3b5b
ioc: null
---

### 前言：

好久没有写文章了一晃过去好几年了，最近逛看雪论坛，发现论坛里的大佬绕过Bangcle的Frida反调试的文章比较多，而对于ijm的Frida反调试的文章比较少，于是整理了一下自己最近的一点点实践，抛砖引玉，写了一篇关于绕过ijm企业壳Frida检测的文章。小子才疏学浅，有写的不对/不好的地方，还请各位大佬多多提点。

### 预览：

> 测试工具：OnePlus 8T、KernelPatch + KPM、stackplz、Frida。
> 
> 速览：ijm企业壳的检测分四层  
> ①输入层 `/proc/self/maps` 文本里的 4 个 Frida 特征串；  
> ②输入层 >2MB 匿名 `r-xp` 映射内的 ELF 内存特征；  
> ③ `w5=2` 字节码压入 VM 栈的判决值；  
> ④ worker 线程检查 `ctx+0x338` 状态字补刀。  
> 最终用 KPM 在读侧改写 `maps` 文本与映射区间，再用两处 Frida hook 把 VM 判决值与状态字归零，最终Frida注入成功

### 详情：

先拉出我们本期要测试的样本app

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c61170e20843ef52.webp)

使用Frida的 `spawn` 模式进行hook，发现app直接闪退。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b8297425903ee5ff.webp)

再来尝试一把Frida的 `attach` ，比刚才的 `spawn` 稍微强点，没有立刻闪退，大概2-3秒后闪退

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/997844aeddca87a3.webp)

接下来我们开始追踪，看看到底咋回事，目标App在 `spawn` 或 `attach` 后几秒内就退出，一般退出方式只有几种：进程自己调用 `kill` ，或调用 `tgkill / exit_group` 。这些操作最终都要进入内核的 `syscall` ，所以我们直接在内核层追踪 `syscall` ，stackplz 是一个 `eBPF syscall` 追踪器：它把钩子装进内核，目标进程每调用一次指定 `syscall` ，就记录一行日志。

```json
{
  "type": "syscall",
  "points": [
    {"nr": 134, "name": "rt_sigaction", "params": [
      {"name": "signum", "type": "int"}, {"name": "act", "type": "ptr"},
      {"name": "oldact", "type": "ptr"}, {"name": "sigsetsize", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 220, "name": "clone", "params": [
      {"name": "flags", "type": "int"}, {"name": "stack", "type": "ptr"},
      {"name": "ptid", "type": "ptr"}, {"name": "ctid", "type": "ptr"},
      {"name": "tls", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 260, "name": "wait4", "params": [
      {"name": "pid", "type": "int"}, {"name": "wstatus", "type": "ptr"},
      {"name": "options", "type": "int"}, {"name": "rusage", "type": "ptr"},
      {"name": "ret", "type": "int"}]},
    {"nr": 93, "name": "exit", "params": [
      {"name": "status", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 94, "name": "exit_group", "params": [
      {"name": "status", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 129, "name": "kill", "params": [
      {"name": "pid", "type": "int"}, {"name": "sig", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 131, "name": "tgkill", "params": [
      {"name": "tgid", "type": "int"}, {"name": "tid", "type": "int"},
      {"name": "sig", "type": "int"}, {"name": "ret", "type": "int"}]}
  ]
}
```

保存上述 JSON 为文件，push 到手机中，使用下面命令：`./stackplz -c /data/local/tmp/xxxxxxxxx.json -u 10079,99000-99099 -j --showtime --getoff -o zz.log`  
`-u` 按 UID 过滤，10079 是目标 App 的 UID，逗号后的 UID 范围一并纳入追踪，避免漏掉辅助进程。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/23e95893ffc39063.webp)

打印出来好多日志，筛选一下： `grep '"point_name":"kill"' zz.log | head`

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bb3f5766881539d8.webp)

### 从 kill 日志还原现场

拿第一个进程 **22172** （Frida spawn 的主进程）来拆：

**① 谁杀了谁**：日志里有一条 `kill(pid=22172, sig=9)` ，被杀的 `pid` 正好是进程自己；执行这次 `syscall` 的是 `tid=22201` ，也就是进程内的一个线程。所以不是外部进程来杀，而是 **进程内线程自杀**。

**② 这个线程从哪来**：往前 3.2ms 有一条 `clone(flags=331537, …, ret=22201)` ——22172 刚 `clone` 出 22201 号线程，紧接着这个线程就执行了 `kill` 。两条记录的地址也挨得很近：

| 事件  | PC  | LR  |
| --- | --- | --- |
| `clone` | `0x7baa69323c` | `0x7baa69320c` |
| `kill` | `0x7baa6935a0` | `0x7baa6b0608` |

`clone` 与 `kill` 的 PC 只差 `0x364` 字节，落在同一片地址范围里，说明创建线程和自杀的代码在同一个模块里。

**③ 排掉 fork 反调试**：22172 这条进程里 **没有** `clone(flags=18874385)` ；日志中 59 条 `flags=18874385` 全属于后面 AMS 重新拉起的 22203 等进程。也就是说，spawn 进程在走到 `0x84920` 那条 fork 反调试之前就已经死了，眼下这条 `kill` 是更早触发的杀线。（22203 活了 14 秒，22230 的 `kill(6) → kill(9)` 属于别的子进程，先放一边。）

**④ 卡在哪**：stackplz 打印的 `lr_off / pc_off` 全是 `NOTFOUND` 。原因是它要解析地址归属哪个模块时，进程已经退出，读不到 `/proc/<pid>/maps` ；手里只剩上表的绝对地址，没法换算成相对 VMP 段的偏移，也就对不上 IDA 里的具体指令。

**⑤ 下一步怎么拿 base**：写个脚本每 5ms 把 `/proc/self/maps` 写到 App 目录，在 `spawn` 后的短暂窗口里把短命进程的 `maps` 抢下来；再拿同一次注入记录的 `kill` PC，减去 `maps` 中 VMP 匿名段的起始地址，就得到这一轮的 `base` 。

```javascript
setInterval(function () {
  try {
    var s = File.readAllText('/proc/self/maps');
    var f = new File('/data/user/0/com.xxxxxx.xxxx/maps.txt', 'w');
    f.write(s);
    f.flush();
    f.close();
  } catch (e) {}
}, 5);
```

前面 `attach` 有 2–3 秒、spawn 后也有短暂窗口，脚本能在壳完成检测前装上并跑起来。我们再次注入，把 `xxxxx.log` 里的地址与 `xxxxx.txt` 对照，可以发现：

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/44a54654d7805966.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f15f6cee854190af.webp)

  

| xxxxx.log 里 pid 16156 的地址 | xxxxx.txt 里落在哪 |
| --- | --- |
| `kill` `pc=0x7ba60b35a0` 、 `lr=0x7ba60d0608` | `7ba60b0000-7ba6160000` （第 32 行匿名段）内 |
| `clone` 的 `lr=0x7ba60b320c` 、 `pc=0x7ba60b323c` | 同上，也在 `7ba60b0000-7ba6160000` 内 |

用我们拿到的地址，做一下减法

```
pc − base = 0x7ba60b35a0 − 0x7ba60b0000 = 0x35a0
lr − base = 0x7ba60d0608 − 0x7ba60b0000 = 0x20608
```

然后换成 IDA 里可直接跳转的地址： `vaddr = 段内偏移 + 0x40000` 。 `+0x40000` 是因为 SoFixer `dump` 出的这份 so 里， `libexec.so` 的 r-xp 段占 vaddr `0..0x40000` ，运行期解密的匿名 VMP 段对应 `dump` 偏移 `0x40000` 之后。后文 `0x63xxx / 0x77xxx` 这类 IDA vaddr 与 `0x23xxx / 0x37xxx` 这类段内偏移，都按这个关系换算。

```
0x35a0  + 0x40000 = 0x435a0
0x20608 + 0x40000 = 0x60608
```

跳转到 `0x435a0` 后看上下文，往上翻一点，可以看到一整段 `sleep → kill6 → sleep → kill9 → brk` ：

```
0x43514  mov x8,#0x65 ; svc       ← nanosleep
0x43534  mov x0,x19 ; mov w1,#6 ; mov x8,#0x81 ; svc   ← kill(self,6)
0x43570  mov x8,#0x65 ; svc       ← nanosleep
0x43590  mov x0,x19 ; mov w1,#9 ; mov x8,#0x81 ; svc   ← kill(self,9) ←  pc 0x435a0 就在这 svc 后面
0x435b4  brk #1
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/74108c84be09c072.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e01df014b39817a7.webp)

  

跳转到 `0x60608` ，看上下文：

```
lr=0x60608 → G 到 0x60604，能看到：
0x605d0 ldr x8,[x28]
0x605d4 mov w9,#0x15
0x605dc str w9,[x8,#0x338] ← 把 state（ctx+0x338）写成 0x15 (21)
...
0x605fc mov w1,#0x15
0x60600 mov x0,x19
0x60604 blr x8 ←  LR = 0x60608
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/abdbccc64ad6ac6e.webp)

为什么走到 `0x605d0` ，看它上面 `0x605ac` ：

```
0x605ac  bl 0x67774
0x605b0  tst w0,#0xff
0x605b4  mov w8,#0x1f
0x605b8  cinc w8,w8,ne          ← w0&0xff != 0 → w8=0x20，否则 0x1f
0x605bc  ldr x8,[x21,w8,uxtw #3]  (x21 = 0x101920 的跳转表)
...
0x605cc  br x8
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f9bba41e4978ce97.webp)

查跳转表算出来： `0x1f → 0x60608` （继续）， `0x20 → 0x605d0` （写 `state=0x15` → 杀）。也就是 `0x67774` 返回的 `w0 & 0xff != 0` → 设 `state=21` → 调 `w1=0x15` → `0x43590 kill(9)` 。所以 `0x67774` 就是这条检测路径的判定函数。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/73f8d9d9506e0b80.webp)

`0x67774` 在判什么呢？

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c39025f50f15e6c4.webp)

这个函数被 VMP 混淆过，里面全是花指令，所以只看它调用谁：函数开头 `0x677c4 bl 0x63174` 。这里先看 `0x63174` 。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/31d3feea18a37385.webp)

`0x63174` 里是三组 `svc` ：就是「打开一个文件 → 整个读进 `buffer` （上限 1MB）→ 关掉」。下列 `svc` 地址按后面 stackplz 日志中记录的 PC（即 `svc` 的下一条指令）反推校准：

```
0x63204  MOV   X8, #0x38 ; 0x63208  SVC #0 → openat(AT_FDCWD, sp+8, 0, 0x100)   ; 下一条 0x6320C ← 日志 PC
0x6329C  MOV   X8, #0x3F ; 0x632A0  SVC #0 → read(fd, buf+已读, 0x100000-已读)   ; 下一条 0x632A4 ← 日志 PC，循环累计到 1MB
0x6333C  SVC   #0 (X8=0x39) → close(fd)                                         ; 下一条 0x63340 ← 日志 PC
```

怎么知道它打开的是啥呢？这里我们用 stackplz 追踪一下：`./stackplz -c /data/local/tmp/xxxxxxxxx.json -u 10079,99000-99099 --showtime -o xxxxxxxxx.log`

```json
{
  "type": "syscall",
  "points": [
    {"nr": 56, "name": "openat", "params": [
      {"name": "dirfd", "type": "int"}, {"name": "pathname", "type": "str"},
      {"name": "flags", "type": "int"}, {"name": "mode", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 63, "name": "read", "params": [
      {"name": "fd", "type": "int"}, {"name": "buf", "type": "ptr"},
      {"name": "count", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 78, "name": "readlinkat", "params": [
      {"name": "dirfd", "type": "int"}, {"name": "pathname", "type": "str"},
      {"name": "buf", "type": "ptr"}, {"name": "bufsiz", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 279, "name": "memfd_create", "params": [
      {"name": "name", "type": "str"}, {"name": "flags", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 222, "name": "mmap", "params": [
      {"name": "addr", "type": "ptr"}, {"name": "length", "type": "int"},
      {"name": "prot", "type": "int"}, {"name": "flags", "type": "int"},
      {"name": "fd", "type": "int"}, {"name": "offset", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 215, "name": "munmap", "params": [
      {"name": "addr", "type": "ptr"}, {"name": "length", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 226, "name": "mprotect", "params": [
      {"name": "addr", "type": "ptr"}, {"name": "len", "type": "int"},
      {"name": "prot", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 46, "name": "ftruncate", "params": [
      {"name": "fd", "type": "int"}, {"name": "length", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 79, "name": "newfstatat", "params": [
      {"name": "dirfd", "type": "int"}, {"name": "pathname", "type": "str"},
      {"name": "statbuf", "type": "ptr"}, {"name": "flags", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 48, "name": "faccessat", "params": [
      {"name": "dirfd", "type": "int"}, {"name": "pathname", "type": "str"},
      {"name": "mode", "type": "int"}, {"name": "flags", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 178, "name": "gettid", "params": [
      {"name": "ret", "type": "int"}]},
    {"nr": 172, "name": "getpid", "params": [
      {"name": "ret", "type": "int"}]},
    {"nr": 57, "name": "close", "params": [
      {"name": "fd", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 129, "name": "kill", "params": [
      {"name": "pid", "type": "int"}, {"name": "sig", "type": "int"},
      {"name": "ret", "type": "int"}]}
  ]
}
```

执行以后筛选日志： `grep 'proc/self/maps' xxxxxxxxx.log | head -3`

```
[18531023065752|12541|12568|com.xxxxxx.xxxx] openat(dirfd=-100, pathname=0x7ba9cff5f8(/proc/self/maps), flags=0, mode=256) LR:0x1000000 PC:0x7bb18c320c SP:0x141
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4d1b421d0d404339.webp)

记住这里的 `pid=12541` 、 `tid=12568` 。接下来用这个筛： `grep '|12541|12568|' xxxxxxxxx.log | grep -v 'read(fd=' | head -60`

```
[18531023310231|12541|12568|com.xxxxxx.xxxx] openat(..., ret=184)
[18531061570391|12541|12568|com.xxxxxx.xxxx] close(fd=184) LR:0x7c3a600228 PC:0x7bb18c3340 SP:0x9
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a60869b13cd9df45.webp)

继续筛： `grep '|12541|12568|' xxxxxxxxx.log | grep 'read(fd=' | head -5`

```
[18531023351325|...] read(fd=184, buf=..., count=1048576) LR:0x7c3a600228 PC:0x7bb18c32a4 SP:0x9
[18531023517002|...] read(fd=184, buf=..., count=1044486) LR:0x7c3a600228 PC:0x7bb18c32a4 SP:0x9
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ac7c4fb4a33b51c5.webp)

`openat` 的 `PC 0x7bb18c320c` 对应 IDA vaddr `0x6320c` （ `0x63208` 那条 `openat svc` 的下一条），减去 `0x40000` 得段内偏移 `0x2320c` ，于是：

```
0x7bb18c320c − 0x2320c = 0x7bb18a0000 → base
```

`read` 的 `PC 0x7bb18c32a4` → 段内 `0x232a4 → vaddr 0x632a4` （ `0x632a0` 那条 `read svc` 的下一条）； `close` 的 `PC 0x7bb18c3340` → 段内 `0x23340 → vaddr 0x63340` （ `0x6333c` 那条 `close svc` 的下一条）——全在 `0x63174` 里。

`read` 的 `count` 从 `1048576` 一路递减到读完（ `maps` 共 182 行，约 91 次 `read` ）→ 整份 `maps` 全读。

读进来的这份 `maps` 交给谁了？回到 `0x67774：0x677c4 bl 0x63174` 回来后， `0x67850 mov x19,x0` —— `x19` 就是装着 `maps` 的 `buffer` 。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/31440d07dc2451ab.webp)

然后函数跳到 `0x67de4` 这一块： `0x67e80 mov x0,x19` 把 `maps` 交进去， `0x67e84 bl 0x802cc` 逐行切出来。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/495051bb9069c72a.webp)

`0x680c4 bl 0x7fc24` （ `strstr` ）逐行比对特征串。命中就 `mov w20,#1` 返回 1 → 回到 `0x605b0 tst w0,#0xff` → 设 `state=0x15 → 0x43590 kill(9)` 。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9f6431ec13b7052a.webp)

那我们怎么知道 `0x7fc24` （ `strstr` ）逐行比了哪些特征串呢？由于 `0x7fc24` 位于运行期解密的 VMP 匿名段，直接 inline hook 会被后续写入覆盖，所以改用「mprotect 去 X + 异常接管」：在指令执行时读取参数，并在 JS 里模拟 `strstr` 。脚本如下：

```javascript
// xxxxxxxxx.js — libexec.so 一出现就把 0x3fc24 所在页 mprotect 去 X，不等目标地址就绪
// 通过 SIGSEGV 接管读参，在 JS 里模拟 strstr，不写 VMP 字节
var T0 = Date.now();
var LOGF = null;
try { LOGF = new File('/data/user/0/com.xxxxxx.xxxx/xxxxxxxxx.log', 'w'); } catch (e) {}
function L(s) {
  s = '[+' + (Date.now() - T0) + 'ms] ' + s;
  try { if (LOGF) { LOGF.write(s + '\n'); LOGF.flush(); } } catch (e) {}
  try { console.log(s); } catch (e) {}
}
var pageSize = Process.pageSize;
var target = null, pageAddr = null, installed = false, pollN = 0, excN = 0;
var seen = {}, detail = 0, total = 0;

function keepNoX() {
  try { Memory.protect(pageAddr, pageSize, 'rw-'); } catch (e) {}
}

Process.setExceptionHandler(function (d) {
  excN++;
  try {
    var pc = (d.context && d.context.pc) ? d.context.pc : NULL;
    if (!target || pc.compare(target) !== 0) return false;
    var hayPtr = d.context.x0, ndPtr = d.context.x1, lr = d.context.lr;
    var nd = '', hy = '', ret = NULL;
    try { nd = ndPtr.isNull() ? '' : ndPtr.readCString(); } catch (e) {}
    try { hy = hayPtr.isNull() ? '' : hayPtr.readCString(); } catch (e) {}
    var idx = (nd.length > 0) ? hy.indexOf(nd) : -1;
    if (idx >= 0) ret = hayPtr.add(idx);
    total++;
    if (!seen[nd]) { seen[nd] = true; L('NEW needle=' + JSON.stringify(nd)); }
    if (detail < 80) {
      detail++;
      L('[7fc24] needle=' + JSON.stringify(nd) +
        ' hay=' + JSON.stringify(hy.slice(0, 160)) +
        ' hit=' + (idx >= 0) + ' lr=' + lr);
    }
    d.context.x0 = ret;
    d.context.pc = lr;
    keepNoX();
    return true;
  } catch (e) {
    L('[exc#' + excN + '] HANDLER ERR ' + e);
    return false;
  }
});

setInterval(function () {
  pollN++;
  if (installed) { keepNoX(); return; }
  try {
    var mm = Process.findModuleByName('libexec.so');
    if (!mm) return;
    var base = mm.base.add(0x40000);
    target = base.add(0x3fc24);
    pageAddr = target.sub(target.and(ptr(pageSize - 1)));
    installed = true;
    keepNoX();
    L('[zzs] early install base=' + base + ' target=' + target +
      ' page=' + pageAddr + ' 0x3fc24=' + base.add(0x3fc24).readU32().toString(16));
  } catch (e) { L('[zzs] install ERR ' + e); }
}, 1);
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c2730f38810fa8e5.webp)

另外也可以纯静态反汇编验证。 `0x67774` 从 `0x677C0` 开始读 `maps` 并在栈上拼 needle：

```ruby
0x677C0  ADD   X0, SP, #0x150+var_118                 ; 传入栈上缓冲区地址
0x677C4  BL    sub_63174                              ; 读 /proc/self/maps，返回 X0
0x677CC  CBZ   X0, 0x67D40                            ; 读失败直接跳走
0x677D0  SUB   W8, W23, #0x22                         ; 0x677D0~0x67874 为算术混淆
0x67834  MSUB  W10, W10, W13, W8                      ; W13=0x1E，算出 mod 30 的分支条件
0x67844  ADRP  X11, #(qword_28048+0xC0)@PAGE          ; 索引表 0x28108
0x67848  ADRP  X8,  #byte_10073D@PAGE                 ; 字母表 0x10073D
0x67850  MOV   X19, X0                                ; X19 = maps buffer
0x67854  SUB   X9,  X29, #-var_88                     ; X9  = [X29-0x88]（另一组 needle 缓冲区）
0x67858  ADD   X11, X11, #(qword_28048+0xC0)@PAGEOFF  ; X11 = 0x28108
0x6785C  ADD   X8,  X8,  #byte_10073D@PAGEOFF         ; X8  = 0x10073D
0x67864  SUB   X13, X29, #-var_30                     ; X13 = [X29-0x30]（本组 needle 输出）
0x67868  STP   XZR, XZR, [X29,#var_30]                ; 清零 16B
0x6786C  STURH WZR, [X29,#var_20]                     ; 再清零 2B（共 18B = 17 字符 + NUL）
0x67870  STR   WZR, [SP,#0x150+var_110]               ; 计数器 i = 0
0x67874  CBNZ  W10, 0x678A8
0x67878  B     0x678A0                                ; 查表循环在 0x678A0 / 0x678A8
```

逐条对账：

-   `0x677C4 BL sub_63174` 读回 `maps` ， `0x67850 MOV X19, X0` 把 `maps buffer` 存进 `X19` ；
-   `0x677D0~0x67874` 那一大段乘法 / `SMULL` / `MSUB` 是算术混淆，只为算出 `W13=0x1E` （mod 30）相关的分支条件，与字符串内容无关；
-   拼串用的两张表是 `0x28108` （符号 `qword_28048+0xC0` ，索引表）和 `0x10073D` （ `byte_10073D` ，字母表），本组输出落在 `[X29-0x30]` ，并先清零 18 字节（正好容纳 17 字节 needle + NUL）；
-   真正的查表循环体在 `0x678A0 / 0x678A8` （在上面片段之后）。核心运算是 `out[i] = byte[0x10073D + byte[0x28108 + i]]` ，没有 XOR、没有解密，只是「索引表 → 字母表」两级查表，循环 17 次拼出 `frida-agent-64.so` ，与动态解出的 needle 一致。

手工验证前 6 个字节

从文件里读 `0x28108` 处的 6 个索引字节： `52 76 7e e7 0d 38` ，拿每个索引去 `0x10073d` 这张表里查：拼起来 `frida-` ；跑满 17 次就是 `frida-agent-64.so` 。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d510e2aa8cfb6746.webp)

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d4e024e1b6a37b0d.webp)

  

同样的循环还有 3 处，只换两个常量，在 `0x67774` 里找 `adrp x11,#0x28000 / add x11,x11,#imm` 和 `cmp ..., #len` ，一共 4 组：

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b6d2074ab54ffdbd.webp)

据此可以确定第一层判定： `0x67774` = 读 `/proc/self/maps` → 逐行 strstr 找 4 个 needle → 命中即返回 1 → `0x43590 kill(9)` 。4 个特征串是： `frida-agent-64.so`,`re.frida.server`,`/data/local/`,`/data/adb/`

动态印证也对上了：实测命中 `/memfd:frida-agent-64.so (deleted)` 这一行，needle= `"frida-agent-64.so"` 、 `hit=true` ，随后进程自杀。

### 绕过思路：不改判定，改输入

为什么不直接动 `0x67774` ？两个原因：  
① 它和 `strstr` 实现都在运行期解密的 VMP 匿名段里，Frida inline hook 写进去的跳板会被后续写入覆盖，不稳定；  
② 判定结果接在 CFF 状态机 + 跳转表后面（ `0x605b0 → state=0x15 → 0x43590` ），硬拨分支要碰一堆状态字节，牵一发动全身。

改输入只需要一件事：让壳通过 `openat("/proc/self/maps") + read` 读到的文本里不出现这 4 个串。于是 `0x7fc24` 的 `strstr` 全 miss → `0x67774` 返回 0 → `0x605b0 tst w0,#0xff` 为 0 → `cinc` 得 `w8=0x1f` → 跳表走 `0x60608` 继续，不写 `state=0x15` ，也就到不了 `0x43590` 的 `kill(9)` 。

这件事不能放在 Frida 的 JS 层做：  
壳直接内联 `svc` 调 `openat/read` 读 `maps` ，不经过 libc 的 `fopen/fgets` ，JS hook 拦不到；而且检测本身就在找 Frida，JS 层动手等于告诉它「我在」。

所以放到内核 `/proc/self/maps` 的读侧（ `show_map_vma` 这类 `seq_show` 回调的输出层），对目标进程做 **等长改写**：命中 4 个 needle 的字节等长替换成空格，保持行长和总行数不变—— `0x802cc` 按行切分再比对，删行或改长度反而容易露破绽；且只影响目标进程的读，不干扰系统其它进程。 `/memfd:frida-agent-64.so (deleted)` 那一行改写后， `strstr` 自然 miss。

写 KPM 模块，关键代码

1）4 个 needle（静态两级查表解出）

```c
static const char *const needles[4] = {
    "frida-agent-64.so",  /* 17B，0x28108 -> [x29-0x30] */
    "re.frida.server",    /* 15B，0x280f9 -> [x29-0x40] */
    "/data/local/",       /* 12B，0x2812a -> [x29-0x78] */
    "/data/adb/",         /* 10B，0x28136 -> [x29-0x88] */
};
static const unsigned int needle_lens[4] = { 17, 15, 12, 10 };
```

2）读侧 hook（ `show_map_vma` 是 `seq_file` 的 `show` 回调， `args->arg0` 即 `struct seq_file *` ； `m->count` 是当前已写入的累计偏移，before/after 两次取值之差正好是本次回调输出的那一行，再按读进程 `tgid` 过滤）

```c
typedef struct zz_seq_head {
    char *buf; unsigned long size; unsigned long from; unsigned long count;
} zz_seq_head_t;

static void zz_before(hook_fargs2_t *args, void *udata)
{
    zz_seq_head_t *m = (zz_seq_head_t *)args->arg0;
    if (m != 0) args->local.data0 = m->count;
}

static void zz_after(hook_fargs2_t *args, void *udata)
{
    zz_seq_head_t *m = (zz_seq_head_t *)args->arg0;
    unsigned long start, end;
    if (m == 0 || !is_target_reader()) return;      /* ctl0 <pid> 指定读者 */
    start = (unsigned long)args->local.data0;
    end = m->count;
    if (m->size != 0 && end > m->size) end = m->size;
    zz_cloak_range(m->buf, start, end);             /* 等长改写 [start,end) */
}
```

3）等长替换（核心：只改内容，不改 `m->count` / 行长 / 权限）

```c
static int zz_cloak_line(char *line, unsigned long len)
{
    int i;
    for (i = 0; i < 4; i++) {
        unsigned int nl = needle_lens[i];
        unsigned long pos = 0;
        while (pos + nl <= len) {
            const char *hit = zz_find(line + pos, len - pos, needles[i], nl);
            unsigned long off;
            unsigned int k;
            if (hit == 0) break;
            off = (unsigned long)(hit - line);
            for (k = 0; k < nl; k++) line[off + k] = ' ';   /* 等长空格 */
            pos = off + nl;
        }
    }
    return 0;
}
```

4）安装点 + 控制口

```c
kf_show_map_vma = (void *)kallsyms_lookup_name("show_map_vma");
kf_show_smap    = (void *)kallsyms_lookup_name("show_smap");
hook_wrap2(kf_show_map_vma, zz_before, zz_after, 0);
hook_wrap2(kf_show_smap,    zz_before, zz_after, 0);
/* ctl0: -1 关闭（默认） / 0 所有读者 / <pid> 仅该 tgid */
```

这个KPM模块的作用就是：  
壳读 `maps` → 内核输出时把 4 个 needle 等长抹成空格 → `strstr` 全 miss → `0x67774` 返回 0 → 走 `0x60608` ，不进 `kill` 。  
加载 KPM 模块以后，我们用脚本读一下 `/proc/self/maps` ，关键代码如下：

```javascript
var keys = ['frida-agent-64.so', 're.frida.server', '/data/local/', '/data/adb/'];
var n = 0;
setInterval(function () {
  if (++n > 12) return;
  try {
    var s = File.readAllText('/proc/self/maps');
    var out = '[' + n + '] lines=' + s.split('\n').length;
    for (var i = 0; i < keys.length; i++) out += ' ' + keys[i] + '=' + (s.split(keys[i]).length - 1);
    console.log('[ZZZERO] ' + out);
  } catch (e) {}
}, 50);
```

可以看到之前的特征计数都是0。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/57eaa2321493ceb6.webp)

但是还是闪退了，说明还有别的检测点。继续用同一份 `xxxxxxxxx.json` 追踪（这次加上 `-j --getoff` ）：`./stackplz -c /data/local/tmp/xxxxxxxxx.json -u 10079,99000-99099 -j --showtime --getoff -o /data/local/tmp/xxxxxxxxx.log`

配置文件与前面完全相同，此处不再重复贴出。把生成的 `xxxxxxxxx.log` 拉到本机分析，先看 kill，锁定被杀的主进程和 PC，筛选命令： `grep '"event":"sys_enter","comm":"com.xxxxxx.xxxx".*"point_name":"kill"' xxxxxxxxx.log | grep -oE '"ts":[0-9]+|"pc":"[^"]+"|"arg_name":"(pid|sig)","[^}]*"arg_value":"[0-9]+"'`

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ca4b1334f149436f.webp)

取被杀进程（ `pid=19118` ）死前窗口的日志，筛选命令： `grep '"event":"sys_enter"' xxxxxxxxx.log | grep '"pid":19118,' | sed -E 's/.*"ts":([0-9]+).*/\1 &/' | sort -n | tail -12 | grep -oE '"ts":[0-9]+|"point_name":"[^"]+"|"pc":"[^"]+"|"pc_off":"[^"]+"'`

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4df83e8191952c63.webp)

手工计算基准：  
本轮 `openat("/proc/self/maps")` 的 `pc=0x752768320c` 对应 IDA `vaddr 0x6320c` （段内偏移 `0x2320c` ），得 `base = 0x752768320c − 0x2320c = 0x7527660000` ；  
IDA `vaddr = (pc − base) + 0x40000` 。据此对上面日志中的地址逐行换算：

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9297e4ad7a9faaa7.webp)

这里我们已经把 4 个 needle 等长抹成空格了，为什么还杀在 `0x435a0` ？

抹除是生效的：自检脚本里 4 个 needle 计数全 0。可进程还是死，并且这轮（ `xxxxxxxxx.log` ）死前窗口里仍是 `kill(self, 9)` ，pc 折算回偏移 = `0x435a0` ，与抹除前是同一处；上游那条链也还是： `0x435a0 ← 0x60604 blr x8 ← 0x605d0（str w9,[x8,#0x338]` 写 `state=0x15）← 0x605ac bl 0x67774` 返回非 0。

所以不是文本抹除没生效，而是 `0x67774` 还有另一条返回 1 的路：  
除了逐行比对 4 个 needle，它还会从 `maps` 文本里解析映射区间，直接读取满足条件的映射内存做特征扫描。

看 `0x67774` 的第二支：

```c
0x680ac bl 0x802cc      ; strtok_r(..., "\n", ...) 取一行
0x680c4 bl 0x7fc24      ; strstr(line, "frida-agent-64.so")
0x680d4 bl 0x7fc24      ; strstr(line, "re.frida.server")
0x680e4 bl 0x63368      ; 行/子串检查
0x68114 bl 0xeeb90      ; sscanf(line, "%lx-%lx %s", &start, &end, perms)
0x68118 ldp x8, x9, [sp, #0x10]     ; x8=end, x9=start
0x6811c sub x8, x8, x9             ; size = end - start
0x68120 cmp x8, #0x200, lsl #12     ; 0x200<<12 = 0x200000（2MB）
0x68124 b.le 0x681f4                ; size ≤ 2MB → 跳过
0x68130 bl 0x7fc24      ; strstr(perms, "r")
0x68148 bl 0x7fc24      ; strstr(perms, "p")
0x68160..0x68174        ; [start]==0x7f 且 [start+1]=='E'（ELF 魔数）
0x6817c add x10, x8, #0x200, lsl #12  ; start + 2MB
0x68180..0x68184        ; 只扫 min(end, start+2MB)
0x68194..0x681f0        ; 在这段内存里找 20 字节模式（[x29-0x68]）
0x6832c mov w9, #0x15 → 0x6825c str w9,[x8,#0x338]  ; ctx+0x338 = 0x15
0x682c8 mov w20, #1                                 ; 返回 1
```

翻译成人类能看懂的，代码如下：

```c
for (line = strtok_r(buf, "\n", &save); line; line = strtok_r(NULL, "\n", &save)) {
    if (strstr(line, "frida-agent-64.so")) return 1;
    if (strstr(line, "re.frida.server"))   return 1;
    sscanf(line, "%lx-%lx %s", &start, &end, perms);
    if (end - start <= 0x200000) continue;                    // 只要 > 2MB
    if (!strstr(perms, "r") || !strstr(perms, "p")) continue;
    if (*(uint8_t *)start != 0x7f || *((uint8_t *)start + 1) != 'E') continue;
    scan_end = min(end, start + 0x200000);                    // 只看前 2MB
    if (memmem(start, scan_end - start, "FridaAgentStopReason", 20)) {
        ctx->state = 0x15;                                     // 21
        return 1;
    }
}
```

这一分支不看maps文本，它只挑满足条件的映射： `size > 2MB` 、权限含 `r/p` 、 `ELF` 开头，然后读它的前 2MB 内存找 `FridaAgentStopReason` 。  
我们这轮 spawn 里被挑中的，就是那条 `36MB` 的匿名 `r-xp` （Frida agent 的代码页， `/proc/self/maps` 里没有名字）。虽然我们的 KPM 模块把 4 个 needle 抹掉、文本分支检查全 `miss` 了，但这一支照旧命中 → `0x67774` 仍返回 1 → `0x605d0` 写 `state=0x15 → 0x435a0` 的 `kill(9)` 。  
于是给 KPM 模块再加一处：把这条 >2MB 匿名 `r-xp` 行的 end 等长缩短为 `start + 0x100000` ，让它在 `0x68120` 的 `size` 检查处被跳过。

关键代码如下：

```c
/* 匿名 r-xp 行（行尾 " r-xp 00000000 00:00 0"）且 size>2MB → end 等长改成 start+0x100000 */
static int zz_fix_big_anon_rx(char *line, unsigned long len)
{
    ...
    /* 解析行首 start-end，校验行尾 == " r-xp 00000000 00:00 0" + 空格补满 */
    if (end <= start || end - start <= 0x200000UL) return 0;

    unsigned long ne = start + 0x100000UL;     /* ≤2MB，壳的 size 检查跳过 */
    for (k = 0; k < w; k++) {                  /* 按原 end 的 hex 宽度等长写回 */
        int d = ne & 0xF;
        tmp[w - 1 - k] = d < 10 ? '0' + d : 'a' + d - 10;
        ne >>= 4;
    }
    if (ne != 0) return 0;                     /* 放不下原宽度就放弃（行长不变） */
    memcpy(line + i - w, tmp, w);
    cloak_hits++;
    return 1;
}
```

调用点放在 `zz_cloak_line` 的最后，在 4 个 needle 归一之后再执行：

```
changed += zz_fix_big_anon_rx(line, len);
```

加载 KPM 模块后重新注入测试，发现被杀了。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9300bf72c02ecf51.webp)

写脚本验证一下， KPM模块是否生效：

```javascript
// 进程内统计 4 个 needle + 最大匿名 r-xp 行大小
var keys = ['frida-agent-64.so', 're.frida.server', '/data/local/', '/data/adb/'];
var n = 0;
var iv = setInterval(function () {
  n++;
  if (n > 30) { clearInterval(iv); return; }
  try {
    var s = File.readAllText('/proc/self/maps');
    var ls = s.split('\n'), counts = {}, maxAnonRx = 0;
    for (var k = 0; k < keys.length; k++) counts[keys[k]] = s.split(keys[k]).length - 1;
    for (var i = 0; i < ls.length; i++) {
      if (/ r-xp 00000000 00:00 0\s*$/.test(ls[i])) {
        var m = /^([0-9a-f]+)-([0-9a-f]+) /.exec(ls[i]);
        if (m) {
          var sz = parseInt(m[2], 16) - parseInt(m[1], 16);
          if (sz > maxAnonRx) maxAnonRx = sz;
        }
      }
    }
    console.log('[V' + n + '] lines=' + ls.length +
      ' frida-agent-64.so=' + counts['frida-agent-64.so'] +
      ' re.frida.server=' + counts['re.frida.server'] +
      ' /data/local/=' + counts['/data/local/'] +
      ' /data/adb/=' + counts['/data/adb/'] +
      ' max_anon_rxp=0x' + maxAnonRx.toString(16));
  } catch (e) {}
}, 20);
```

测试结果证明 KPM 模块已经生效，但是依旧被杀了。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/92d18b35b73b561a.webp)

使用stackplz继续追踪：`./stackplz -c /data/local/tmp/xxxxxxxxx.json -u 10079 -j --showtime --getoff -o xxxxxxxxx.log`

```json
{
  "type": "syscall",
  "points": [
    {"nr": 56, "name": "openat", "params": [
      {"name": "dirfd", "type": "int"}, {"name": "pathname", "type": "str"},
      {"name": "flags", "type": "int"}, {"name": "mode", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 63, "name": "read", "params": [
      {"name": "fd", "type": "int"}, {"name": "buf", "type": "ptr"},
      {"name": "count", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 57, "name": "close", "params": [
      {"name": "fd", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 48, "name": "faccessat", "params": [
      {"name": "dirfd", "type": "int"}, {"name": "pathname", "type": "str"},
      {"name": "mode", "type": "int"}, {"name": "flags", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 79, "name": "newfstatat", "params": [
      {"name": "dirfd", "type": "int"}, {"name": "pathname", "type": "str"},
      {"name": "statbuf", "type": "ptr"}, {"name": "flags", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 78, "name": "readlinkat", "params": [
      {"name": "dirfd", "type": "int"}, {"name": "pathname", "type": "str"},
      {"name": "buf", "type": "ptr"}, {"name": "bufsiz", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 172, "name": "getpid", "params": [{"name": "ret", "type": "int"}]},
    {"nr": 178, "name": "gettid", "params": [{"name": "ret", "type": "int"}]},
    {"nr": 129, "name": "kill", "params": [
      {"name": "pid", "type": "int"}, {"name": "sig", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 131, "name": "tgkill", "params": [
      {"name": "tgid", "type": "int"}, {"name": "tid", "type": "int"},
      {"name": "sig", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 93, "name": "exit", "params": [
      {"name": "status", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 94, "name": "exit_group", "params": [
      {"name": "status", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 220, "name": "clone", "params": [
      {"name": "flags", "type": "int"}, {"name": "stack", "type": "ptr"},
      {"name": "ptid", "type": "ptr"}, {"name": "ctid", "type": "ptr"},
      {"name": "tls", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 134, "name": "rt_sigaction", "params": [
      {"name": "signum", "type": "int"}, {"name": "act", "type": "ptr"},
      {"name": "oldact", "type": "ptr"}, {"name": "sigsetsize", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 279, "name": "memfd_create", "params": [
      {"name": "name", "type": "str"}, {"name": "flags", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 226, "name": "mprotect", "params": [
      {"name": "addr", "type": "ptr"}, {"name": "len", "type": "int"},
      {"name": "prot", "type": "int"}, {"name": "ret", "type": "int"}]},
    {"nr": 222, "name": "mmap", "params": [
      {"name": "addr", "type": "ptr"}, {"name": "length", "type": "int"},
      {"name": "prot", "type": "int"}, {"name": "flags", "type": "int"},
      {"name": "fd", "type": "int"}, {"name": "offset", "type": "int"},
      {"name": "ret", "type": "int"}]}
  ]
}
```

筛选被杀的日志： `grep '"event":"sys_enter"' /data/local/tmp/xxxxxxxxx.log | grep '"point_name":"kill"'`

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1727172d2fe834de.webp)

还是用之前的方案进行反推：  
同一轮日志里有几条落在 VMP 匿名段内的 `libc` 调用 PC，它们在 IDA 里对应的静态指令是固定的， `0x2320c` 对应 `openat("/proc/self/maps")` 的 svc 下一条（IDA `0x6320c` ，前文已确认）， `0x21880` 、 `0x22714` 按同一换算分别对应 IDA `0x61880` 、 `0x62714` 处的调用下一条：

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/adbaf7c530b31e27.webp)

用「绝对 PC − 已知偏移」反推 `base` ，三处交叉验证，这三条不同路径算出同一个值 `0x6fb7ee0000` ，这轮 VMP 段基址就可以确定了。

```
0x6fb7f01880 − 0x21880 = 0x6fb7ee0000
0x6fb7f02714 − 0x22714 = 0x6fb7ee0000
0x6fb7f0320c − 0x2320c = 0x6fb7ee0000
```

最后再按同一口径（ `段内偏移 + 0x40000` ）把 `kill` 的 `PC / LR` 落到 IDA 地址：

```
pc - base = 0x6fb7f188e4 - 0x6fb7ee0000 = 0x388e4   → IDA vaddr 0x788e4 
lr - base = 0x6fb7f17630 - 0x6fb7ee0000 = 0x37630   → IDA vaddr 0x77630
```

拿到了这个地址，我们发现死点不再是之前的 `0x435a0` 。KPM模块把 needle 文本和大匿名 r-xp 都处理掉后， `0x67774` 那条路被掐断，出现了新的死点 `0x388e4` 。所以我们跳转到 `0x77630` ，往上翻，能看到完整的一段：

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f11dab601225f1b9.webp)

这一段就干一件事：  
调 `0x7762C BLR X9` ，拿它的返回值 `W0` 做判断。 `TST W0,#0xFF` 判低字节是不是 0； `CSEL` 给出跳转表索引（为 0 选 `0x14` ，非 0 选 `0x37` ），最后 `BR X8` 间接跳走。

本轮 stackplz 追踪出的 `kill` 事件 `lr-base=0x37630` （IDA `0x77630` ）正是 `0x7762C` 的下一条：后续跳到 `0x788E0` 执行 `kill` 时没有覆盖 `x30` ，所以 `LR` 仍指向这里。

```
0x77628  LDR  X9, [X9, #8]
0x7762C  BLR  X9            ; 0x7762C + 4 = 0x77630 ← 我们的 lr
0x77630  TST  W0, #0xFF     ; ← stackplz 记下的 lr
```

`pc-base=0x388e4` 正好是 `0x788E0` 的 svc kill 下一条

```
0x788D8  MOV  W1, #9
0x788DC  MOV  X8, #0x81     ; __NR_kill
0x788E0  SVC  #0            ; 0x788E0 + 4 = 0x788E4 ← 我们的 pc
0x788E4  MOV  W9, #0xA8     ; ← stackplz 记下的 pc
```

说明进程走的就是非 0 那条分支。也就是说：给出「该杀」结论的，是 `0x7762C BLR X9` 的返回值。

`0x7762C` 和 `0x788E0` 只告诉我们：这个线程先调了判决函数，随后执行了 `kill(self, 9)` 。 `TST W0,#0xFF` 之后的 `0x14 / 0x37` 是跳转表索引，最终地址由 `0x77648 BR X8` 查运行时表 `[X23 + W8*8] + X26` 决定（表内容在壳解密后的匿名内存里）；不过结合 `kill` 的 PC 落在 `0x788E4` 这一实锤，可以确定本轮走的是非 `0 → 0x37` 这条杀线。

所以接下来跑这个脚本（用文件标记记录时序，再按时间戳与 stackplz 日志对齐），同时前台开 stackplz 抓 `xxxxxxxxx.json` ，脚本关键部分如下：

```javascript
Interceptor.attach(base.add(0x20384), {          // MK20384 标记，与 stackplz 对齐
  onEnter: function () { mark('MK20384_ENTER'); },
  onLeave: function () { mark('MK20384_LEAVE_1'); }
});
Interceptor.attach(base.add(0xa2e00), {          // w5 分发器
  onEnter: function () { this.w5 = this.context.x5.toInt32(); L('w5in ' + this.w5); },
  onLeave: function (r) { L('w5out ' + this.w5 + ' r=' + r); }
});
Interceptor.attach(base.add(0xa7fa0), {          // VM 栈 pop32
  onEnter: function () { this.lr = this.context.lr; },
  onLeave: function (r) { L('POP_VERDICT lr=0x' + this.lr.sub(base).toString(16) + ' val=' + r); }
});
Interceptor.attach(base.add(0x84190), {          // 写 ctx+0x338
  onEnter: function () {
    if (STADDR && this.context.x9.equals(STADDR)) L('state_write v=' + this.context.x10.toUInt32());
  }
});
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8d15fe0ed7c3d9a3.webp)

脚本结果如下：

同一轮 stackplz 抓到的标记与 `kill` ： `MK20384_ENTER（15869111478218）、MK20384_LEAVE_1（15869129213011），以及 pid=28021 的 kill(28021, 9)（15869129418219，pc=0x6fb64a88e4）` 。

```bash
OnePlus8T:/data/local/tmp # grep MK20384 /data/local/tmp/xxxxxxxx.log | sed -E 's/.*"ts":([0-9]+).*"value":"([^"]*MK20384[^"]*)".*/\1  \2/'
15869111478218  /data/user/0/com.xxxxxx.xxxx/MK20384_ENTER
15869129213011  /data/user/0/com.xxxxxx.xxxx/MK20384_LEAVE_1

OnePlus8T:/data/local/tmp # grep '"pid":28021,' /data/local/tmp/xxxxxxxx.log | grep '"event":"sys_enter"' | grep openat | grep -E '/proc/self/(maps|status)' | grep '"pc":"0x6fb64' | sed -E 's/.*"ts":([0-9]+).*"pc":"([^"]+)".*"value":"([^"]*)".*/\1  pc=\2  \3/' | head -6

15869075213995  pc=0x6fb649320c  /proc/self/maps
15869075392901  pc=0x6fb6491880  /proc/self/status
15869076673839  pc=0x6fb6491880  /proc/self/status
15869090825768  pc=0x6fb6478abc  /proc/self/maps
15869098785143  pc=0x6fb6478abc  /proc/self/maps
15869108116030  pc=0x6fb6491880  /proc/self/status

（MK20384 标记所在事件的 PC 落在 libc 区域，不在 VMP 段内；我们只用它们的时间戳做对齐：）

OnePlus8T:/data/local/tmp # grep MK20384 /data/local/tmp/xxxxxxxx.log | cut -c1-300

{"event":"sys_enter","comm":"com.xxxxxx.xxxx","ts":15869111478218,"event_id":456,"host_tid":28021,"host_pid":28021,"tid":28021,"pid":28021,"uid":10079,"arg_num":9,"lr":"0x70eb4f9040","sp":"0x7fd709b6d0","pc":"0x70eb54079c","lr_off":"NOTFOUND + 0x70eb4f9040","pc_off":"NOTFOUND + 0x70eb54079c","nr":56

{"event":"sys_enter","comm":"com.xxxxxx.xxxx","ts":15869129213011,"event_id":456,"host_tid":28021,"host_pid":28021,"tid":28021,"pid":28021,"uid":10079,"arg_num":9,"lr":"0x70eb4f9040","sp":"0x7fd709b700","pc":"0x70eb54079c","lr_off":"NOTFOUND + 0x70eb4f9040","pc_off":"NOTFOUND + 0x70eb54079c","nr":56

OnePlus8T:/data/local/tmp # grep '"point_name":"kill"' /data/local/tmp/xxxxxxxx.log | grep com.xxxxxx.xxxx

{"event":"sys_exit","comm":"com.xxxxxx.xxxx","ts":15869129710824,"event_id":457,"host_tid":28021,"host_pid":28021,"tid":28021,"pid":28021,"uid":10079,"arg_num":4,"nr":129,"point_name":"kill","point_str":"","point_value":[{"arg_name":"pid","reg_index":0,"save_index":1,"reg_value":"0x6d75","arg_type":"int","arg_value":"28021"},

{"arg_name":"sig","reg_index":1,"save_index":2,"reg_value":"0x9","arg_type":"int","arg_value":"9"},

{"arg_name":"ret","reg_index":33,"save_index":3,"reg_value":"0x0","arg_type":"int","arg_value":"0"}],"stack_str":""}

{"event":"sys_enter","comm":"com.xxxxxx.xxxx","ts":15869129418219,"event_id":456,"host_tid":28021,"host_pid":28021,"tid":28021,"pid":28021,"uid":10079,"arg_num":6,"lr":"0x6fbcf24310","sp":"0x7fd709c210","pc":"0x6fb64a88e4","lr_off":"NOTFOUND + 0x6fbcf24310","pc_off":"NOTFOUND + 0x6fb64a88e4","nr":129,"point_name":"kill","point_str":"","point_value":[{"arg_name":"pid","reg_index":0,"save_index":4,"reg_value":"0x6d75","arg_type":"int","arg_value":"28021"},

{"arg_name":"sig","reg_index":1,"save_index":5,"reg_value":"0x9","arg_type":"int","arg_value":"9"}],"stack_str":""}

{"event":"sys_exit","comm":"com.xxxxxx.xxxx","ts":15869339662772,"event_id":457,"host_tid":28092,"host_pid":28092,"tid":28092,"pid":28092,"uid":10079,"arg_num":4,"nr":129,"point_name":"kill","point_str":"","point_value":[{"arg_name":"pid","reg_index":0,"save_index":1,"reg_value":"0x6dbc","arg_type":"int","arg_value":"28092"},

{"arg_name":"sig","reg_index":1,"save_index":2,"reg_value":"0x6","arg_type":"int","arg_value":"6"},

{"arg_name":"ret","reg_index":33,"save_index":3,"reg_value":"0x0","arg_type":"int","arg_value":"0"}],"stack_str":""}

{"event":"sys_exit","comm":"com.xxxxxx.xxxx","ts":15869339781209,"event_id":457,"host_tid":28092,"host_pid":28092,"tid":28092,"pid":28092,"uid":10079,"arg_num":4,"nr":129,"point_name":"kill","point_str":"","point_value":[{"arg_name":"pid","reg_index":0,"save_index":1,"reg_value":"0x6dbc","arg_type":"int","arg_value":"28092"},

{"arg_name":"sig","reg_index":1,"save_index":2,"reg_value":"0x9","arg_type":"int","arg_value":"9"},

{"arg_name":"ret","reg_index":33,"save_index":3,"reg_value":"0x0","arg_type":"int","arg_value":"0"}],"stack_str":""}

{"event":"sys_enter","comm":"com.xxxxxx.xxxx","ts":15869339718501,"event_id":456,"host_tid":28092,"host_pid":28092,"tid":28092,"pid":28092,"uid":10079,"arg_num":6,"lr":"0x7103645600","sp":"0x6fbf70e360","pc":"0x70eb53ff9c","lr_off":"UNKNOWN + 0x7103645600","pc_off":"UNKNOWN + 0x70eb53ff9c","nr":129,"point_name":"kill","point_str":"","point_value":[{"arg_name":"pid","reg_index":0,"save_index":4,"reg_value":"0x6dbc","arg_type":"int","arg_value":"28092"},

{"arg_name":"sig","reg_index":1,"save_index":5,"reg_value":"0x9","arg_type":"int","arg_value":"9"}],"stack_str":""}

{"event":"sys_enter","comm":"com.xxxxxx.xxxx","ts":15869339626261,"event_id":456,"host_tid":28092,"host_pid":28092,"tid":28092,"pid":28092,"uid":10079,"arg_num":6,"lr":"0x7020554984","sp":"0x6fbf70f5c0","pc":"0x7020554994","lr_off":"UNKNOWN + 0x7020554984","pc_off":"UNKNOWN + 0x7020554994","nr":129,"point_name":"kill","point_str":"","point_value":[{"arg_name":"pid","reg_index":0,"save_index":4,"reg_value":"0x6dbc","arg_type":"int","arg_value":"28092"},

{"arg_name":"sig","reg_index":1,"save_index":5,"reg_value":"0x6","arg_type":"int","arg_value":"6"}],"stack_str":""}
```

先用同轮两条 VMP 区的 `libc` 调用反推 `base` 做交叉验证：

```
openat("/proc/self/maps")   pc − 0x2320c = 0x6fb6470000
openat("/proc/self/status") pc − 0x21880 = 0x6fb6470000
```

与脚本的 `install base=0x6fb6470000` 完全一致。再算 `kill` 的 PC：

```
pc − base = 0x6fb64a88e4 − 0x6fb6470000 = 0x388e4  → IDA 0x788E4
```

`0x788E4` 正是 `0x788E0 SVC #0（kill(self,9)）` 的下一条，和上一轮 log 的 `pc−base=0x388e4` 是同一个函数。

按时间戳把对齐脚本和 stackplz 两边拼起来： `MK20384_ENTER（15869111478218）→ MK20384_LEAVE_1（15869129213011）` 窗口 17.73ms，对应 `base+0x20384（IDA 0x60384）` 这个 `w5=2 wrapper` 的进入与退出；205ms 后 15869129418219 就是 `pid=28021` 的 `kill(28021, 9)` ，落在 `0x788E0` 。

再看 hook 脚本这轮打出的判决过程： `w5in 2` 与 `MK20384_ENTER` 同时出现，说明执行进了 `0x60384` 这条 `w5=2` 的判决路径； `state_write v=3` 说明 `ctx+0x338` 被写成 3。

`POP_VERDICT lr=0x20378` 来自 `w5=1` 的 `wrapper（0x20378 = 0x20374 BL #0xE7FA0 + 4）` ；在另一轮 `pop32` 能执行完的复现里， `w5=2` 这一路还抓到过 `POP_VERDICT lr=0x203D8 val=1` 与 `w5out 2 r=0x1` （ `0x203D8 = 0x203D4 BL #0xE7FA0 + 4` ， `0x203D4` 正好在 `0x20384` 函数体内）。

两个调用点把 `0xE7FA0 pop32` 钉在 `w5=1 / w5=2` 两个 wrapper 上， `w5=2` 弹出的判决值是 1，正是 `0x77630 TST W0,#0xFF` 判的那个非 0 值。

```
[+122ms] [ALIGN] install base=0x6fb6470000
[+122ms] STADDR=0x6fb65494e8
[+132ms] w5in 0
[+132ms] w5out 0 r=0xb400007044af7a90
[+133ms] w5in 1
[+136ms] w5out 1 r=0x0
[+136ms] POP_VERDICT lr=0x20378 val=0x0
[+136ms] [MARK] MK20384_ENTER
[+136ms] w5in 2
[+154ms] state_write v=3
Process terminated
```

去看 `0x60384` ，看它为什么给 1：

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2e5a006763acbaaf.webp)

`0x603CC` 调完 `0xE2E00` 后返回值根本没保存， `0x603D0` 立刻把 `X0` 覆盖了；真正作为判决返回给 `0x77630` 的是 `0x603D4 BL #0xE7FA0` 的结果

```python
0x60384  STP   X29, X30, [SP, #-0x20]!
0x60390  MOV   X19, X0
0x60394  BL    #0xE2D48        ; 初始化 VM 上下文
0x603A0  BL    #0xE2E10        ; 绑定路径
0x603C4  MOV   W5, #2          ; ← w5=2 的来历
0x603CC  BL    #0xE2E00        ; w5 分发器，返回值不使用
0x603D0  MOV   X0, X20
0x603D4  BL    #0xE7FA0        ; ← 判决用这一条的返回值
0x603E0  RET
```

看 `0xE7FA0`

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/252b5baa582c33ab.webp)

`0xE7FA0` 只有五条指令，从 VMP 栈弹一个 32 位数：

```
0xE7FA0  LDR   X9, [X0, #8]
0xE7FA4  LDR   W8, [X9, #-4]!
0xE7FA8  STR   X9, [X0, #8]
0xE7FAC  MOV   W0, W8
0xE7FB0  RET
```

到此可以看出：KPM 模块把 `maps` 文本和 36MB 匿名 `r-xp` 都处理掉后， `0x67774` 那条死法确实断了，但 `w5=2` 的字节码把 1 压进 VM 栈，外层靠 `0xE7FA0` 判死。

这里我们写脚本，让 `0xE7FA0 pop32` 在判决调用点返回 0。原因：回看 `0x77630：TST W0,#0xFF` 后面 `CSEL` 只分两路，低字节为 0 走 `0x14` （继续），非 0 走 `0x37` （跳到 `0x788E0` 自杀）。要想继续，就得让 `W0` 的低字节为 0。

```
0x77630  TST  W0, #0xFF
0x77634  MOV  W8, #0x37
0x77638  MOV  W9, #0x14
0x7763C  CSEL W8, W9, W8, EQ   ; (W0 & 0xff)==0 → 0x14（继续）；否则 0x37（杀）
```

关键代码如下：

```javascript
Interceptor.attach(base.add(0xa7fa0), {
  onEnter: function () { this.lr = this.context.lr; },
  onLeave: function (ret) {
    var off = this.lr.sub(base).toUInt32();
    if (off === 0x203d8 || off === 0x32e64) ret.replace(ptr(0)); // 按 LR 过滤两处 pop32 判决调用点；0x203d8 已在前面确认
  }
});
```

发现依旧被杀，且这次死点变了，说明还有别的杀线。继续追踪：

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2e640209d9a8e6c7.webp)

继续进行追踪，命令：`./stackplz -c /data/local/tmp/xxxxxxxx.json -u 10079 -j --showtime --getoff -o zz_pop0.log`

```json
{
  "type": "syscall",
  "points": [
    {"nr": 56, "name": "openat", "params": [
      {"name": "dirfd", "type": "int"}, {"name": "pathname", "type": "str"},
      {"name": "flags", "type": "int"}, {"name": "mode", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 48, "name": "faccessat", "params": [
      {"name": "dirfd", "type": "int"}, {"name": "pathname", "type": "str"},
      {"name": "mode", "type": "int"}, {"name": "flags", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 172, "name": "getpid", "params": [
      {"name": "ret", "type": "int"}]},
    {"nr": 129, "name": "kill", "params": [
      {"name": "pid", "type": "int"}, {"name": "sig", "type": "int"},
      {"name": "ret", "type": "int"}]},
    {"nr": 131, "name": "tgkill", "params": [
      {"name": "tgid", "type": "int"}, {"name": "tid", "type": "int"},
      {"name": "sig", "type": "int"}, {"name": "ret", "type": "int"}]}
  ]
}
```

执行 Frida 注入后

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e32122eeb27618ac.webp)

进行日志筛选：

```bash
OnePlus8T:/data/local/tmp # grep '"event":"sys_enter"' /data/local/tmp/xxxxxxx.log  | grep '"point_name":"kill"'  | grep "\"arg_value\":\"1021\"" | grep '"arg_value":"9"'

{"event":"sys_enter","comm":"com.xxxxxx.xxxx","ts":20872815582011,"event_id":456,"host_tid":1060,"host_pid":1021,"tid":1060,"pid":1021,"uid":10079,"arg_num":6,"lr":"0x6fb8892470","sp":"0x6fb791b7e0","pc":"0x6fb88927f0","lr_off":"anon@0x6fb8880000(r-xp) + 0x12470","pc_off":"anon@0x6fb8880000(r-xp) + 0x127f0","nr":129,"point_name":"kill","point_str":"","point_value":[{"arg_name":"pid","reg_index":0,"save_index":4,"reg_value":"0x3fd","arg_type":"int","arg_value":"1021"},

{"arg_name":"sig","reg_index":1,"save_index":5,"reg_value":"0x9","arg_type":"int","arg_value":"9"}],"stack_str":""}

OnePlus8T:/data/local/tmp # grep '"pid":1021,' /data/local/tmp/xxxxxxx.log | grep '"event":"sys_enter"' | grep openat | grep -E '/proc/self/(maps|status)' | sed -E 's/.*"pc":"([^"]+)".*"value":"([^"]*)".*/\1  \2/' | head -4

0x70f766f5d0  /proc/self/maps
0x70eb54079c  /proc/self/maps
0x70eb54079c  /proc/self/maps
0x70eb54079c  /proc/self/maps
```

根据上面筛选出来的日志，可以看到 `kill` 那一行，已经给出了段内偏移

```
20872815582011  pid=1021  tid=1060  host_pid=1021  kill(pid=1021, sig=9)
lr=0x6fb8892470  lr_off="anon@0x6fb8880000(r-xp) + 0x12470"
pc=0x6fb88927f0  pc_off="anon@0x6fb8880000(r-xp) + 0x127f0"
```

这是新出现的 `kill` 点

```
pc − base = 0x127f0  → IDA vaddr 0x527F0
lr − base = 0x12470  → IDA vaddr 0x52470
```

仔细观察日志可以发现，执行 `kill` 的是 `tid=1060` 而不是主进程 `pid=1021` ，说明这次不是主线程自杀，而是 worker 线程杀了主进程；死点也不再是 `0x788E4` （段内 `0x388e4` ），说明前面把 `0xE7FA0` 返回值强制改 0 确实断掉了那条线。

接下来我们去看 `0x52470` 这段代码

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8e4e046db07303d9.webp)

`lr−base=0x12470` （IDA `0x52470` ）落在状态字检查块的入口， `pc−base=0x127f0` （IDA `0x527F0` ）是 `0x527EC SVC #0` 的下一条； `0x52478 CBNZ` 非 0 跳进 `0x525DC` 的自杀块后走到这里。worker 不看 VM 栈，只看 `ctx+0x338` ：非 0 就杀主进程。

```python
0x52470  LDR   X8, [X22]
0x52474  LDR   W26, [X8, #0x338]   ; 读状态字 ctx+0x338
0x52478  CBNZ  W26, #0x525DC       ; 非 0 → 跳进自杀块
...
0x527E0  MOV   X0, X20
0x527E4  MOV   W1, #9
0x527E8  MOV   X8, #0x81           ; __NR_kill
0x527EC  SVC   #0                  ; kill(pid=1021, 9)
0x527F0  CMN   X0, #0xFFF          ; ← 本轮 pc−base=0x127f0
```

前一轮 hook 脚本打出的 `state_write v=3` 正好对上。于是两条杀线的关系清楚了：

`w5=2` 一边把判决 1 压进 VM 栈（外层经 `0xE7FA0` 给 `0x77630` 的 `TST W0,#0xFF` 判死，走 `0x788E0` ），一边把 `ctx+0x338` 写成 3（worker 在 `0x527EC` 补刀）。  
两条线互相独立，只改一处会被另一处干掉；这也与本轮观测一致——进程最终死在 worker 的 `0x527EC` 。所以第二处也一并归零，让 `w5=2` 的判决值为 0、 `ctx+0x338=0` ：

关键代码如下：

```javascript
Interceptor.attach(base.add(0x84190), {
  onEnter: function () {
    if (STADDR && this.context.x9.equals(STADDR)) this.context.x10 = ptr(0);
  }
});
```

将其和前面的 `0xE7FA0` Frida hook脚本 合并在一起，重新尝试注入，注入成功。至此我们已经成功绕过ijm企业壳的 Frida 检测。

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/643e1932962095bd.webp)

### 结论

| 层级  | 检测点 | 处理手段 | 断掉的杀线 |
| --- | --- | --- | --- |
| 输入层 | `/proc/self/maps` 里 4 个 needle（ `frida-agent-64.so / re.frida.server / /data/local/ / /data/adb/` ） | KPM 在读侧（ `show_map_vma` / `show_smap` ）等长抹成空格 | `0x67774` 文本分支 → `0x43590` |
| 输入层 | \>2MB 匿名 r-xp 映射内 `FridaAgentStopReason` | KPM 把该行 end 等长缩短为 `start+0x100000` | `0x67774` 内存扫描分支 → `0x43590` |
| 判决层 | w5=2 压入 VM 栈的判决值 1 | Frida hook `0xE7FA0 pop32` ，在判决调用点返回 0 | `0x77630 TST W0,#0xFF` → `0x788E0` |
| 补刀层 | `ctx+0x338 = 3` | Frida hook `0x84190` 写状态字处，强制写 0 | worker `0x527EC` kill 主进程 |
