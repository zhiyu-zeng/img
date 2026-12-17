---
title: 【看雪】一种更优的SELinux隐藏实现方式：avc_denied+劫持策略写入
source: https://bbs.kanxue.com/thread-293924.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-17T12:23:07+08:00
trace_id: fa9da955-0e81-41f9-bbdf-e10256cd3d3e
content_hash: d36b59604e240a5ddb1f682312b15c7f99958de3c2ae22de51325248e9fb78b7
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·Android安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43975244-d011-8134-a0f8-e463f2f732eb
ioc: null
---

## SELinux隐藏要解决什么

Android 的 SELinux 通过内核策略决定进程能访问哪些资源。Root 管理器需要让 su 或组件域获得额外权限，同时避免普通应用通过 selinuxfs 接口读到这些额外规则。因此隐藏方案通常要处理两类观察者：

-   普通应用：查询权限、上下文、策略或状态时，不应看到 Root 相关改动
-   Root 侧工具：仍需正常的查询结果和 SELinux 权限，否则 Root 功能无法工作

传统做法以 KernelSU 为代表：修改当前生效的 live 策略，向其中加入 su 域规则；同时保留修改前的干净策略备份，应用查询走备份，特权查询和权限判定走修改后的 live 策略

SELinux_hide_Ind 的思路是：阻止改写 live 策略的操作，将其劫持到私有副本处理，并让查询和权限分别由副本与内核决策点承接

## 方案核心：阻止改写 live 策略，把操作劫持到私有副本

模块在首次有进程执行时完成引擎初始化：读取当前内核生效策略的序列化内容，标定策略结构中的关键位置，再解析出一份独立的内核策略副本

副本不替代 live 策略，也不单独创建 sidtab，而是复用 live 策略对应的 sidtab 做 context 与 SID 转换。模块向副本写入：

-   组件域对全部 class 和属性类型的全允许规则；取不到属性列表时回退为全部具体 type。组件域优先尝试 live 中已存在的 magisk 类型，否则使用 su
-   按 KernelSU 规则集写入其他域指向组件域的 inbound 规则，涉及 domain、init、servicemanager、logd、hwservicemanager、system_server 等源域
-   组件域的 permissive 位，以及对条件节点重新求值

写入这些规则前，模块先把副本序列化为镜像保存在内核内存中。镜像保存的是写入模块规则之前的策略内容；在 `/load` 劫持路径下，保存的是新 blob 写入模块规则前的累积状态，因此镜像与私有副本并不完全相同

系统中同时存在三份数据：

1.  **live 策略**：模块阻止改写 live 的操作并把规则写入劫持到副本，例如特权 `/load` 写入会被吸收，不落到 live；内核重载或外部原地注入造成的 live 变化由重标定和组件域升级适配
2.  **私有副本**：承接被劫持的规则写入并包含组件域规则，供特权查询使用
3.  **序列化镜像**：写入模块规则前的策略快照，供特权 `/policy` 读取门返回

当检测到 live 策略变化时，后台重标定流程核对策略容器指针、长度和 policyvers，重新读取策略并重建副本，同时刷新 AVC 缓存。重标定失败或累计重标定次数超过 8 次后进入降级状态， `/access` 、 `/context` 、 `/load` 和 exec 切域回落原内核路径

## 不同进程看到不同结果

模块以 UID 10000 作为分界：

-   **UID 小于 10000 的特权进程**： `/access` 权限查询和 `/context` 查询由私有副本处理； `/load` 规则写入被拦截并劫持到新副本和镜像；特权打开 `/policy` 且镜像可用时返回镜像拷贝； `/status` 走原内核读函数
-   **UID 大于等于 10000 的普通应用**： `/access` 、 `/context` 走内核原有逻辑，面对 live 策略； `/status` 返回冻结的 20 字节快照。非特权读取前，模块会把快照写回内核状态页，read 与 mmap 看到同一份内容

模块对 `/load` 的劫持不是简单丢弃：特权写入先检查大小并拷贝到内核缓冲，再交给 worker（线程不可用时同步处理）：

-   校验 SELinux magic、 `policydb_read` 、策略类数与当前副本一致，以及 blob 长度不小于当前镜像长度
-   校验通过后先捕获镜像，再写入组件规则并换代副本
-   校验不通过的 blob 会被丢弃， `/load` 写入口仍返回写入长度，表现为假成功；只有大小为 0、超过上限、分配失败或拷贝失败才返回负错误码
-   异步路径入队后即返回 size，解析和换代在 worker 中完成

## 权限如何生效

在规则写入被劫持、live 策略不被模块改写的前提下，Root 权限由 exec 切域和 AVC 最终拒绝判定点共同完成：

-   **exec 阶段切换身份**：bprm 钩子执行原函数后，当 UID 为 0 且 bprm 字符串槽中存在以 `/data/adb/` 开头的路径时，通过安全上下文覆盖接口修改 `bprm->cred` 的 sid。目标默认为 su 域；如果 live 中存在 magisk 类型，则优先使用 magisk 域。该行为仅在未降级且引擎就绪时执行，新进程随后以组件域身份运行
-   **AVC 最终拒绝判定点接管**：在 `avc_denied` 入口按内核版本适配 9 参带 state、8 参、9 参带 base_perm 三种 ABI：
    -   源域为 su 或组件域时，将 `allowed` 置为 `0xffffffff` ，清除审计字段并返回 0
    -   目标域为 su 或组件域（inbound）时，按 KernelSU 规则集的类与权限掩码处理： `init` 源全类放行；binder、fd、fifo_file、unix_stream_socket、memfd_file、process、dir、file 按规则集掩码命中。全掩码直接翻转，部分命中只将通过 `requested & mask` 的位写入 `allowed` 并清除对应 `auditdeny` ；未命中的请求不翻转，清除对应 `auditdeny` 后走原判定
    -   与 su/组件域无关的请求直接透传原函数

查询隐藏与真实权限分开完成： `/access` 、 `/context` 由副本回答查询，exec 切域和 `avc_denied` 负责在权限检查中放行 Root 进程

## 完整实现方案-简图

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/df67e94d3b4b9a6a.webp)

## 与其他方案的对比

| 方案  | live 策略 | 干净/目标策略 | 普通应用查询 | 特权查询 | 权限来源 | 状态页 |
| --- | --- | --- | --- | --- | --- | --- |
| SELinux_hide_Ind | 阻止规则写入并劫持到副本（特权 `/load` 被吸收） | live 序列化重建的私有 policydb 副本，复用 live sidtab；镜像为写入模块规则前快照 | 走原内核路径，读取 live 策略 | 由私有副本处理 | exec 阶段切换凭据 sid + AVC 最终拒绝点翻转 | 冻结快照 + 状态页回写 + 读取按 UID 分流 |
| KernelSU | 写入 ksu 规则并替换 live 策略 | 修改前复制的干净策略，独立 sidtab 并加载初始 SID | 由干净备份策略计算 | 由修改后的 live 策略处理 | live 策略中注入的 su 规则 | 普通应用打开时使用假状态页 |
| selinux_hook 新版 | 由外部 Root 管理器修改 | `security_load_policy` 后置钩子保存无标记 blob，或首次快照读取 live 策略；重建 policydb + 独立 sidtab | 在 clean_eval 作用域内重定向到干净副本 | 走修改后的 live 策略 | live 策略中已有的规则 | 合成状态字节并接管读取、mmap |
| selinux_maf_fork | 由外部 Root 管理器修改 | 读取 `/.magisk/selinux/load` 或从 `security_load_policy` 参数捕获 blob，只建干净 policydb，不建独立 sidtab | 在 clean_eval 中替换权限与 context 解析使用的 policydb | 走修改后的 live 策略 | live 策略中已有的规则 | 返回假状态页替换状态页查询 |

* * *

## 总结

> 我将用最直白最、最简单、最不绕弯子、最硬核、最干脆、最不废话、最不墨迹、最不啰嗦的话总结

**该方案0触碰内核SELinux规则策略，在隐蔽性角度上是最优解，同时又保证了模块正常工作，几乎是不存在任何强有力证据可检测手段**
