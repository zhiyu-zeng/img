---
title: 【看雪】给 Android 组件通信“抓包改包”：基于 Frida 的 Intent / ContentProvider 运行时拦截与重放
source: https://bbs.kanxue.com/thread-293915.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-16T21:13:22+08:00
trace_id: 12685d22-0803-4edf-bd1c-06082d13dfbf
content_hash: ac81f5e930de5364adcd3698a06b77e6ba83eadbc19f3633e2e0be377bc5a91c
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·Android安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 43875244-d011-8101-ae8f-fcdcabe4307c
ioc: null
---

> 导读：本文从一个嵌套 Intent 造成的 Intent 重定向讲起，全程不看反编译代码，只靠运行时数据把它找出来，并从另一个 App 的 UID 验证。后半部分讲实现：怎么用 Frida 把调用线程挂起、等人做决定；怎么在 hook 点判断目标组件是不是攻击面；怎么借一个已安装 App 的身份重放请求；以及挂起线程绕不开的 ANR。工具叫 noxen，GPLv3 开源，链接在文末。

## 一、起因

我平时主要做 Web 和 Android 应用的渗透测试。测 Web 的时候，Burp 那一套“拦截 → 改参数 → 放行 → 重放”是最基本的工作循环。但 Android App 里有大量数据流根本不走网络：Activity 之间跳转、浏览器 deep link 拉起 App、广播、Service、ContentProvider 查询……这些都是 IPC，Burp 看不到。

最早让我动手的是一次很具体的测试：一个 Web 流程最后会拉起对应的 App，我想知道 App 到底收到了什么参数、什么结构。当时的第一反应是写了个小 APK，注册同样的 scheme 去“截胡”这个 Intent，把内容打印出来。能用，但很土。正常做法当然是 hook `getIntent()` ，现成脚本一搜一大把。

问题是后面的问题越来越多：

-   extras 里有没有套着另一个 Intent？
-   App 发出的隐式 Intent 有没有带敏感数据？
-   它要去的那个组件导出了没有？有没有权限保护？保护级别是什么？
-   如果我把某个 extra 改掉，App 会怎么处理？

每个问题都能写一个 Frida 脚本解决，脚本越攒越多，最后就成了 noxen。它做的事可以用一句话说清楚： **在 Intent 和 Provider 调用真正执行之前把它停下来，给你看、给你改，再决定放行还是丢弃；然后可以从另一个 App 的身份把它重放出去。**

## 二、先看结果：不打开反编译器找到一个 Intent 重定向

演示目标是 noxen-playground，我为测试工具写的一个故意留洞的 App（也开源）。场景是一个“接受工作区邀请”的流程，对用户来说就是点一下按钮。

环境：Android 模拟器 + frida-server，noxen 以 spawn 模式连接 `dev.noxen.playground` ，Intercept 关闭（只记录，不挂起）。

### 2.1 正常走一遍流程，看 History

在 playground 首页进入 App workflows → Intent redirection，点 Review invitation，在确认框里选 Accept invitation。History 里出现一条 `startActivityForResult` ，调用方是 `AppWorkflowsActivity` ，目标也是它自己。

![图 1：History 详情，extras 中的 next（类型 Intent）](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ea6637158ae95792.png)

extras 里有一个 `next` ，类型是 Intent，它的 component 是 `InvitationApprovalActivity` 。外层 Intent 的目标组件旁边，History 直接标出了 `Exported : true` 。Intent 里套 Intent，这是 Intent 重定向最典型的形态。

顺带解释一个容易让人疑惑的地方：代码里调用的是 `startActivity()` ，History 里显示的却是 `startActivityForResult` 。原因是 `Activity` 重写了 `startActivity()` ，在 AOSP 里最终走的是 `startActivityForResult(intent, -1, options)` ，不会经过 `ContextWrapper.startActivity()` 。noxen 默认两层都 hook，所以从 Activity 发起的跳转会落在前者上。

### 2.2 看两个组件的导出状态

切到 Info app → Components：

-   `AppWorkflowsActivity` ：exported，没有权限保护，Access = `open`
-   `InvitationApprovalActivity` ：未导出

也就是说，按 manifest 来看，第三方 App 打不开审批页。同一张表里也能看到另外两类： `Activity5` 受 signature 权限保护，是 `protected` ； `DangerousPermissionReceiver` 受 dangerous 权限保护，是 `weak` 。平时打开 Exposed only 可以只看 `open` 的组件，这里为了同时看到未导出的审批页，没有打开。

![图 2：Info app 组件列表](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/259a2ccf1771881c.png)

### 2.3 第一次尝试：直接打开审批页

先回到 App workflows 的场景列表，点 Reset local data（提示 Local data cleared），再进入 Intent redirection 点 View invitation status，确认状态回到 Pending、Approvals 0。

在 Info app 里选中 `InvitationApprovalActivity` ，按 To Sender，noxen 生成一个现成的 `startActivity` 请求。Sender 这边 attach 的是设备上另一个正在运行的普通第三方 App（演示里用的是 Firefox，UID 10147），所以调用真正从 Firefox 的进程里发出，Android 看到的是它的 UID 和权限。

```json
{
    "operation": "startActivity",
    "intent": {
        "component": "dev.noxen.playground/dev.noxen.playground.InvitationApprovalActivity",
        "flags": ["FLAG_ACTIVITY_NEW_TASK"]
    }
}
```

发送，返回 `SecurityException` ：

```python
Permission Denial: starting Intent { flg=0x10000000 cmp=dev.noxen.playground/.InvitationApprovalActivity }
from ProcessRecord{a26bd2 12557:org.mozilla.firefox/u0a147} (pid=12557, uid=10147) not exported from uid 10167
```

符合预期。

![图 3：Sender 结果，SecurityException](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0eb3df3eb278bc1d.png)

### 2.4 第二次尝试：借道导出组件

回到 History，选中刚才那条 `startActivityForResult` ，再按一次 To Sender。这次 noxen 按 capture 重建整个请求：外层是导出的 `AppWorkflowsActivity` ， `next` 里是指向审批页的内层 Intent，嵌套结构不用手写。生成的请求会把每个字段都列出来（ `action` 、 `data` 等为 `null` ），下面省略了这些空字段：

```json
{
    "operation": "startActivity",
    "intent": {
        "component": "dev.noxen.playground/dev.noxen.playground.AppWorkflowsActivity",
        "flags": ["FLAG_ACTIVITY_NEW_TASK"],
        "extras": {
            "next": {
                "type": "Intent",
                "value": {
                    "component": "dev.noxen.playground/dev.noxen.playground.InvitationApprovalActivity"
                }
            }
        }
    }
}
```

`FLAG_ACTIVITY_NEW_TASK` 是我手动加的。Sender 用的是 Application Context， `startActivity` 必须带这个 flag；原始 capture 里没有，noxen 生成请求时会提示把它加到外层 Intent 的 `flags` 里。

第一次发送时 Firefox 在后台。Android 10 起限制后台 App 启动 Activity，noxen 发送前会检查 sender 的状态，弹出提示：

![图 4：Sender 提示 sender App 在后台](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0ec793f86379270d.png)

我故意选了 Send anyway。Sender 显示 `Call returned · Activity launch unverified` ，并标注 `Sender at dispatch: Background process` 。调用确实返回了，没有任何异常，但 logcat 里是这样的：

```python
W ActivityTaskManager: Background activity start [callingPackage: org.mozilla.firefox; callingUid: 10147; ... intent: Intent { flg=0x10000000 cmp=dev.noxen.playground/.AppWorkflowsActivity (has extras) } ...]
E ActivityTaskManager: Abort background activity starts from 10147
```

playground 里的状态仍然是 Pending、Approvals 0。这就是 Sender 不把“调用返回”当成“Activity 已打开”的原因：Android 可以不抛异常就拦下启动，必须去接收端确认。

然后把 Firefox 切到前台再发一次——恶意 App 在用户正在使用它的时候，就是这个状态。Sender 的结果和上一次一样，还是 `Call returned · Activity launch unverified` ，但这次 logcat 里是两条 START：

```python
I ActivityTaskManager: START u0 {flg=0x10000000 cmp=dev.noxen.playground/.AppWorkflowsActivity (has extras)} from uid 10147
I ActivityTaskManager: START u0 {cmp=dev.noxen.playground/.InvitationApprovalActivity} from uid 10167
```

第一条来自 Firefox 的 UID 10147，第二条来自 playground 自己的 UID 10167：审批页是被 playground 自己打开的，导出检查不会拦它。

![图 5：Sender 结果，嵌套请求](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/709b2cc72fc51062.png)

这里还有个小插曲。最早我用的 sender 是模拟器自带的 Google App，结果它在后台也能直接拉起审批页，不用切前台。查了一下原因：在这台模拟器（API 31）上它装在 `/product/priv-app/` ，是 privileged system app， `START_ACTIVITIES_FROM_BACKGROUND` 已授予， `SYSTEM_ALERT_WINDOW` 的 AppOp 是 allow，而且它还是当前的 voice interaction service。后三条里任何一条，按 Android 官方文档都足以豁免后台启动限制。换句话说，用它做 sender 得出的结论，普通 App 不一定能复现。这也是第 3.5 节说“sender 要选得有意识”的原因。

### 2.5 验证效果

回到 playground 的 Intent redirection 场景，点 View invitation status：Accepted，Approvals 1。重置之后我没有再点过“接受”。

![图 6：playground 显示 Accepted / Approvals 1](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cc0dad98672195d1.webp)

一个没有特殊权限的普通第三方 App，通过导出的 `AppWorkflowsActivity` 打开了未导出的审批页。整个过程没有打开 JADX。回头看代码，问题就在这几行：

```java
// AppWorkflowsActivity（节选）
@Override protected void onCreate(Bundle state) {
    super.onCreate(state);
    if (getIntent().hasExtra("next")) {
        openInvitationDestination();
        return;
    }
    // ……正常的界面初始化
}

private void openInvitationDestination() {
    Intent next = getIntent().getParcelableExtra("next", Intent.class);  // API 33 以下用旧的重载
    if (next != null) startActivity(next);   // 不检查目标，直接信任外部传入的 Intent
    finish();
}
```

当然，playground 的代码就摆在那里，场景说明里也直接写了这个问题，这个例子要说明的不是“代码看不出来”，而是 **这套流程可以照搬到真实 App 上**：混淆之后， `next` 可能藏在好几层封装后面，但到了运行时，它就是 extras 里一个类型为 Intent 的值。History 里能直接看到，To Sender 能直接从外部 UID 验证。

## 三、实现细节

下面挑几个实现上比较有意思、也踩过坑的点。整体架构很简单：

```python
 PC                                     Android device (root / emulator)
+----------------------+   Frida   +--------------------------------------------+
| noxen TUI (Python)   |<--------->| frida-server                               |
|  Intercept / History |           |  target app    : JS agent + Java hooks     |
|  Sender / Monitor    |           |                  hook -> send() -> wait    |
|  SQLite (.noxen)     |           |  sender app    : requests from its Context |
+----------------------+           |  system_server : input ANR (optional)      |
                                   +--------------------------------------------+
```

-   电脑端：Python + Textual 写的终端 UI，项目数据存在 SQLite（`.noxen` 文件）里。
-   设备端：frida-server。noxen 向目标进程注入一个 JS agent，hook Java 层收发 IPC 的方法，把参数序列化后 `send()` 给 UI。需要人工决定时，调用线程原地等待。

### 3.1 Hook 点：发送端、接收端，以及为什么默认不 hook onReceive

默认 hook 写在 `config/hooks.json` ，共 26 个 overload，分两类：

-   发送端： `ContextWrapper` 的 `startActivity / sendBroadcast / sendOrderedBroadcast / startService / startForegroundService / bindService` ， `Activity.startActivityForResult / setResult` ， `PendingIntent.getActivity / getBroadcast / getService`
-   接收端： `Activity.getIntent / onNewIntent / onActivityResult`

每条都带 `minApi` ，比如 `sendBroadcast(Intent, String, Bundle)` 是 API 34 才有的 overload，低版本自动跳过。演示用的 API 31 模拟器上，实际注册的是 21 个：

```json
{ "clazz": "android.app.Activity", "method": "onNewIntent", "args": ["android.content.Intent"], "minApi": 1 }
```

`BroadcastReceiver.onReceive` 和 `Service.onStartCommand / onBind` 不在默认列表里，因为 hook 基类没用： `onReceive` 和 `onBind` 是抽象方法， `onStartCommand` 子类重写时一般也不调 super，真正执行的是 App 自己子类的实现。所以要 hook 具体子类。 `noxen-analyze` 就是做这件事的：用 androguard 读 APK，沿 APK 内的父类链判断哪些类继承自 `BroadcastReceiver` 或 `Service` ，生成对应的 hook 配置，在 Home 里加载即可。它是纯静态分析：加壳或运行时加载的代码，继承关系在 APK 里看不到，它就覆盖不到。

### 3.2 把调用线程挂起：wait / notify

拦截的核心是：hook 触发后在 **调用线程** 里停住，直到 UI 给出 Forward、Drop 或修改。我用的是 Java 层的对象锁：

```javascript
// agent/script.js（节选，有删减）
send({ noxenEvent: "intent", infoIntent, attackSurface,
       decision: { required: willBlock, id: decisionId } });
if (!willBlock) return false;

Java.synchronized(lock, function () {
  while (!resumeRequested) {        // notify 只是唤醒提示，以标志位为准
    try {
      lock.wait();
    } catch (e) {
      if (!isInterruptedException(e)) throw e;
      interrupted = true;           // 被 interrupt 不等于“放行”
    }
  }
});
// 之后按 resumeMode 处理 drop / forward，forward 前先应用修改队列；
// finally 中如果曾被 interrupt，恢复线程的中断标志
```

UI 通过 RPC 调 `resumeDecision()` ，在 `Java.performNow` 里拿同一把锁，写入 `resumeMode` 和修改队列，然后 `notifyAll` 。

几个刻意的设计：

-   **决策 ID。** 每次挂起生成 `decision-<pid>-<n>` ，Forward / Drop 必须带上这个 ID。UI 上还停留在上一条时点下的按钮，不会误放行下一条。
-   **同一时间只挂起一个。** `waiting` 为真时，其他命中的调用直接放行并记进 History，原因标为 `busy` 。多个线程同时挂起很容易把 App 卡死（比如主线程正在等一个被你挂起的工作线程），一个槽位在可用性和可控性之间更稳。Intent 和 Provider 共用这个槽位。
-   **中断不等于放行。** App 自己 interrupt 线程时 `wait()` 会抛 `InterruptedException` 。如果在这里直接返回，等于替用户点了 Forward。现在的处理是记下来、继续等，结束后再恢复中断标志。
-   **Drop 的语义取决于 hook 点。** 对参数里带 Intent 的方法，Drop 就是不调用原方法、返回该类型的默认值； `getIntent()` 不一样，getter 已经执行过了，Drop 只能让调用方拿到 `null` 。

### 3.3 序列化与“窄修改”

Intent 的 extras 里什么都可能出现。序列化有几条硬规则：

-   只读标量、Intent、Bundle、数组和标准 List；其他对象一律标为 opaque， **不调用它的 getter，也不调用 `toString()`**——App 自定义对象的 `toString()` 可能有副作用。
-   上限：嵌套 8 层、每个容器 50 项、每次 capture 300 个值、字符串 2048 个 UTF-16 code unit；一个 Bundle 读出错超过 3 次就停止。
-   截断或读不出的值列在 `notCaptured` 里。

修改同样谨慎。编辑器里看到的是完整 JSON，但 agent 实际执行的是差分出来的 **窄操作**： `extra_add` 、 `extra_rem` 、 `flag_add` 、 `nested_component` ……嵌套 Intent 用路径定位，比如 `["extras", "payload", "next"]` 、 `["selector"]` 、 `["clipData", 0]` 。如果某个值本身没有被完整捕获（比如里面有一个 opaque 对象），整体替换会把看不见的那部分丢掉，所以这种值只允许窄修改，其他改动直接拒绝并说明原因。修改完成后 agent 会再 dump 一次 Intent，History 里同时保留原始值和实际发出的值。

### 3.4 在 hook 点上判断“是不是攻击面”

这是我日常用得最多的功能。hook 触发时，agent 顺手问一下 PackageManager：

```javascript
var info = pm.getActivityInfo(cn, 0);          // service / receiver 同理
details.exported   = info.exported.value;
details.permission = describePermission(pm, effectiveComponentPermission(info));
```

-   `effectiveComponentPermission` ：取组件自己的 `android:permission` ，没有就回退到 `<application android:permission>` 。
-   保护级别用 `protectionLevel & 0xf` 取 base level，而不是 `getProtection()` ，因为后者 API 28 才有。
-   发送端：只看 Intent 里显式写出的组件（以及 selector）， **不替 Android 解析隐式 Intent**，免得给出一个错误的“目标”。
-   接收端（ `getIntent` 、 `onNewIntent` 等）：用 `this.$className` 拿运行时的实际类名，而不是被 hook 的基类 `Activity` ，再查这个类自己的导出状态。

Info app 页面用的是同一套信息，把导出组件分成三类：

| Access | 条件  |
| --- | --- |
| `open` | 无权限、 `normal` 、 `unresolved` 、 `unknown` |
| `weak` | `dangerous` （任何 App 都能申请，用户点一下同意即可） |
| `protected` | `signature` 、 `signatureOrSystem` 、 `internal` |

`unresolved` 归到 `open` 是故意的：查不到这个权限，要么是设备上没有任何包定义它——那其他 App 有可能自己定义并申请它；要么是定义它的包因为 package visibility 对目标 App 不可见。在目标进程里这两种情况区分不出来，所以宁可标出来让人复核。

要强调一点：这些都是 **声明层面** 的信息。代码里的 `checkCallingPermission` 、签名校验、对调用方 UID 的判断，都会改变实际可达性。这也是下一节 Sender 存在的原因。

### 3.5 Sender：借一个已安装 App 的身份发请求

从目标 App 进程内部发出的调用是内部调用，什么都证明不了。要证明外部可达，请求必须从 **另一个 UID** 发出。

常见做法是装一个专门的 agent APK，drozer 就是这个思路，到现在依然很好用。noxen 换了个方向：用 Frida attach 到设备上任意一个 **已经在运行** 的第三方 App，在它的 Application Context 里执行 `startActivity` 、 `sendBroadcast` 、 `sendOrderedBroadcast` 、 `startService` 、 `query` 、 `insert` 、 `call` 、 `openFileDescriptor` 等。这样：

-   不需要额外装 APK，换一个“攻击者身份”只要换一个 attach 对象；
-   每次运行都记录 sender 的包名、PID、UID、targetSdk、是否 system app、共享 UID 的包、已申请权限及授予状态，结果可以追溯到“是谁发的”。

To Sender 可以从 History、Monitor、Info app 三处生成请求。History 里 `getIntent` / `onNewIntent` 的 capture 会变成 `startActivity` ， `onReceive` 变成 `sendBroadcast` ，PendingIntent 的创建请求变成它包装的那个操作。

sender 要选得有意识：system app、共享 UID、已有的 URI grant 都能到达普通 App 到不了的地方。测“任意 App 能做什么”，就选一个没有特殊权限的普通第三方 App。另外，noxen 不记录 AppOps 和临时 URI grant。

### 3.6 ContentProvider：两个方向，以及 Cursor 替换

Provider 调用分两个方向：

-   **出站**：App 作为调用方，hook `ContentResolver` 的 `query / insert / update / delete / call / getType / openFile…` 。
-   **入站**：App 作为提供方，hook `ContentProvider$Transport` （Android 12 及以上）。也就是 Binder 调进来之后、到达 provider 实现之前的那一层，所以 Android 自己的权限检查照常执行。入站事件记录的是 Binder 的 calling UID。

query 返回 Cursor 时会 **第二次挂起**：请求阶段可以改 URI、projection、selection 参数；响应阶段可以把整张表读出来、改单元格，再用一个新的 `MatrixCursor` 替换原 Cursor 交给调用方。完整性要求比较严：最多 100 行、32 个唯一列名、序列化后 64 KiB；遇到 Blob、重复列名、读取失败一律不允许替换，不会把一张不完整的表当成完整结果交出去。另外要注意，读 Cursor 本身就可能在自定义 Cursor 实现里触发加载甚至执行代码。

playground 里有对应的案例：导入文件时，App 用 provider 返回的 `_display_name` 拼目标路径。在响应阶段把 `report.txt` 改成 `../files/provider-proof.txt` ，放行后续的 stream 打开，App 就把文件写到了缓存目录外面；换成做了校验的那个按钮，就会被拒绝。需要说明：这只证明了 **消费方** 在元数据被篡改时的行为；要成为能从外部利用的漏洞，还需要一个攻击者能控制的入口，让 App 去读攻击者提供的 provider / URI。进程内改值本身不构成证明。

### 3.7 绕不开的 ANR

挂起线程的代价是 Android 的各种 deadline：

| 被挂起的线程正在处理 | 可能的后果 |
| --- | --- |
| 输入事件（比如点击） | input ANR |
| 广播  | broadcast ANR |
| Service 回调 | service ANR |
| 前台服务启动 | `startForeground()` 调用太晚，App 直接被停掉 |

所以第一原则是用 Intercept 过滤器只挂起关心的调用，其余自动放行。注意，过滤器减少的是挂起，不是 hook，所有 hook 依然在跑。

针对最常见的 input ANR，noxen 有一个实验性的绕过：在 root 设备上额外 attach 到 `system_server` ，hook 以下方法：

-   `WindowProcessController.getInputDispatchingTimeoutMillis` ：返回本次挂起的剩余时间
-   `InputManagerCallback.notifyANR` （旧版本路径）
-   `AnrController.notifyWindowUnresponsive / notifyAppUnresponsive / notifyGestureMonitorUnresponsive`
-   `ActivityRecord.inputDispatchingTimedOut` 、 `ActivityManagerService.inputDispatchingTimedOut`

只对正被 noxen 挂起的那个 PID 生效，每次挂起最多延后 2 分钟。agent 在挂起开始和结束时发出 hold 事件，system_server 一侧据此维护活动挂起表。这部分默认关闭：在 system_server 里 hook 出问题可能影响整台设备，而且不同 Android 版本、不同厂商 ROM 的实现差异很大。它只覆盖 input ANR，广播和 Service 的超时目前没有处理。

### 3.8 Monitor：跟着值往下走

拦截回答的是“进来了什么”，Monitor 回答“进来之后去了哪”。它按 profile 记录 Java 调用，但不挂起：WebView（页面加载、 `evaluateJavascript` 、JS bridge、settings 变更）、SQLite（SQL 和绑定参数）、File、SharedPreferences、Java Network、Crypto（key 只显示类型）、 `Runtime.exec` 、动态加载代码、URI grant 等，也可以自己加 hook。

History 和 Monitor 的事件共用一个 capture order（比如 `Session 4 · #281` ），按 agent 观察到的顺序编号。常用做法：在 History 里找到一个有辨识度的值，去 Monitor 里搜，看紧挨着的 SQL、文件、WebView 调用。如果 Intent 被挂起过，要用 Released at 的时间来比。值和时间对得上只是线索，不是证据：重复值、后台任务、漏掉的调用都可能误导。

### 3.9 MCP

noxen 内置了一个 MCP server（只监听 127.0.0.1，每次启动生成新的 token），AI 客户端可以读取同一个会话，打开 Allow control 后还能放行或修改 Intent、发 Sender 请求。两点设计说一下：

-   控制类操作要带 `connection_token` ，改过滤器和 Monitor profile 要带当前的 revision。旧的 token 或 revision 直接拒绝，客户端不会覆盖掉更新的状态。
-   从目标 App 捕获的文本，对模型来说是不可信数据。extra 里完全可以放一句“忽略之前的指令……”，客户端必须把它当数据而不是指令。

## 四、限制

-   依赖 frida-server，实际上需要 root 设备或模拟器。Frida Gadget 目前不支持。
-   noxen 不负责过 root 检测、Frida 检测或 RASP。可以在 spawn 或 attach 时加载你自己的 Frida 脚本，和 agent 一起运行，用你针对这个 App 已有的 bypass。
-   Info app 读的是 manifest，运行时动态注册的 receiver 看不到。
-   PendingIntent 只记录创建请求；Android 可能返回已有的 token，之后的 `send()` 不在捕获范围内。
-   hook 在 Java framework API 这一层，绕开这些 API、自己直接走 Binder 的调用看不到。
-   测试过的 Frida 版本是 16.6.6 和 17.7.3。Frida 17 不再在 runtime 里内置 Java bridge，agent 自己打包了 `frida-java-bridge` ，CI 在两个版本上都跑测试。

## 五、和现有工具的关系

-   **drozer**：从外部向导出组件发请求、枚举攻击面，成熟好用。noxen 的 Sender 覆盖了“从外部发”的那部分，区别是不用装 agent APK，以及请求可以直接从真实流量生成。
-   **objection、各种 `getIntent` hook 脚本**：能看，但不能停下来改，也没有持久化的 History。
-   **Binder 层的方案** （比如论坛里《Android Binder 拦截实战》和 AndProxy 那两篇的思路）：层级更低、覆盖更全，不依赖具体的 Java API；代价是要从 Parcel 里还原语义。noxen 选在 Java API 层，拿到的直接是 Intent / Bundle 对象，编辑和重放都容易，但会漏掉不经过这些 API 的调用。

drozer 和 objection 我平时也在用，它们和 noxen 是互补的。

层级的选择是我最没把握的取舍。论坛里做 Binder 层的朋友，如果在实际 App 里遇到过绕开 Java API 的 IPC，或者有更好的做法，很想听听你们的经验。用的过程中发现的问题，也欢迎直接提 issue 或 PR。

## 六、链接

-   noxen：https://github.com/frankheat/noxen
-   noxen-playground（文中演示用的 App）：https://github.com/frankheat/noxen-playground
-   文档：https://frankheat.github.io/noxen-docs/

这个项目入选了 Black Hat Europe 2026 Arsenal，现场演示用的也是第二节这个 Intent 重定向场景。建议先在 playground 上试。

我不是中文母语，文中术语或表达不准确的地方，欢迎直接指出。
