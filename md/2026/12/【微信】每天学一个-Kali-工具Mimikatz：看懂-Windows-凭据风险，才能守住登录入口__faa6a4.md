---
title: 【微信】每天学一个 Kali 工具Mimikatz：看懂 Windows 凭据风险，才能守住登录入口
source: https://mp.weixin.qq.com/s/XK-4MO4_ZsMcw1bxLabkqg
source_host: mp.weixin.qq.com
clip_date: 2026-12-02T12:03:22+08:00
trace_id: 996810d5-f51e-4d5a-bc3e-51184d20d1ba
content_hash: 6429eb665d862b4c5175ff7f79f0b34f39a477c2aebb37f56ee1ef9e04bff0cc
status: synced
tags:
  - 微信
series: null
feed_source: 公众号聚合·Doonsec
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 42a75244-d011-816e-b617-cdca32c52e41
ioc: null
---

## DAY 55 · 每天学一个 Kali 工具Mimikatz：看懂 Windows 凭据风险，才能守住登录入口

**0day收割机** *2026年12月1日 14:27*

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/97cfcc81ce4176a2.gif)

DAY 55 · 每天学一个 Kali 工具

## Mimikatz：看懂 Windows 凭据风险，才能守住登录入口

**一句话认识 Mimikatz：** 一个研究 Windows 安全机制的工具，能够从内存等位置提取明文密码、哈希、PIN 与 Kerberos 票据，也支持 Pass-the-Hash、Pass-the-Ticket 等实验。它的价值不只是“能提取”，更在于让防御方看清： **为什么一次登录，会留下可以被再次利用的凭据材料。**  
Kali 包版本 2.2.0 ｜ arch: all ｜ 安装包约 2.54 MB ｜ 分类 Pass-the-Hash / OS Credential Dumping

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b6c12c822038dd5d.png)

## 写在前面：今天不把它当“神器”，而是当一面镜子

Windows 登录并不是“输入一次密码就结束”。系统为了完成单点登录、网络访问、域认证和票据续期，会在多个位置维护凭据材料。攻击者一旦取得相应权限，就可能把这些材料拿出来，在另一台机器、另一个会话中继续使用。

Mimikatz 最有教育意义的地方，是把这条链路摆到了台面上： **登录 → 凭据进入内存 → 形成哈希或票据 → 被提取 → 被重新利用。** 对防守方而言，真正要问的不是“这个工具能不能运行”，而是“哪一层防护失效了，哪一条日志本应提前暴露异常”。

**边界先说清楚：** 本文只讲原理、防御和隔离实验中的观察方法，不展开黄金票据、DCSync、票据伪造等可直接造成域环境失陷的利用细节。所有命令仅限 **自有设备、书面授权、CTF 或完全隔离的实验环境**。

## 一、Mimikatz 到底是什么

**上游定位：** Mimikatz 是作者用于学习 C 语言和实验 Windows 安全机制的工具。上游 README 说明，它可以从内存中提取明文密码、哈希、PIN 和 Kerberos 票据，也可以执行 Pass-the-Hash、Pass-the-Ticket 或构建黄金票据等操作。  
它既不是“密码查看器”那么简单，也不是脱离 Windows 机制独立存在的魔法。很多能力依赖管理员或 SYSTEM 权限、目标进程状态以及系统安全配置。

|     |     |
| --- | --- |
| 运行平台 | Windows。核心程序是 PE 文件，不是 Linux 原生程序。 |
| Kali 中的角色 | Windows 资源包，提供 Win32 / x64 程序与配套文件，方便在授权实验中使用。 |
| 安装命令 | `sudo apt install mimikatz` |
| 典型分类 | 凭据访问、哈希复用、票据复用、Windows 安全研究。 |
| 防御视角 | 验证 LSASS 保护、凭据隔离、最小权限、NTLM 限制与检测告警是否有效。 |

## 二、Kali 里安装后，为什么不是直接“跑起来”

这是很多初学者最容易误判的地方。Kali 工具页给出的 `mimikatz -h` 输出不是交互式控制台，而是资源目录列表：

```sql
/usr/share/windows-resources/mimikatz
|-- Win32
|   |-- mimikatz.exe
|   |-- mimilib.dll
|   |-- mimidrv.sys
|   `-- mimispool.dll
|-- kiwi_passwords.yar
|-- mimicom.idl
`-- x64
    |-- mimikatz.exe
    |-- mimilib.dll
    |-- mimidrv.sys
    `-- mimispool.dll
```

原因很直接： **Kali 打包的是 Windows 二进制资源。** 因此，正确理解是“Kali 提供了实验材料”，而不是“Linux 下可以直接读取 Windows 内存”。实际运行仍需在对应架构的 Windows 实验机中进行，并满足权限、驱动与系统版本要求。

**工程建议：** 做防御验证时，优先使用虚拟机快照、隔离网络和一次性测试账号。实验前记录系统版本、补丁级别、Credential Guard 状态、LSA Protection 状态与 EDR 策略，实验后恢复快照，避免测试状态污染生产基线。

## 三、先理解五个关键词

| 概念  | 它是什么 | 为什么重要 |
| --- | --- | --- |
| LSASS | 本地安全授权子系统服务，参与身份验证与会话管理。 | 内存中的登录会话可能包含可复用凭据。 |
| NTLM 哈希 | Windows 认证中与凭据验证相关的哈希材料。 | 某些场景下可不使用明文密码完成认证。 |
| Kerberos 票据 | 域环境中的认证凭证，如 TGT、服务票据。 | 票据被窃取后，可能在有效期内被重放。 |
| DPAPI | Windows 用于保护应用秘密数据的接口。 | 浏览器、应用保存的凭据可能依赖它。 |
| SAM / LSA 机密 | 本地账户数据库与系统中受保护的秘密数据。 | 高权限失陷后可能成为横向移动起点。 |

可以把它们理解成不同形态的“钥匙”：明文密码是钥匙本身，NTLM 哈希像经过单向处理的凭证，Kerberos 票据像带有有效期和用途的通行证，DPAPI 则像保护应用数据的保险箱。 **攻击者不一定需要原始密码，只要拿到可被系统接受的凭证形态，就可能继续访问。**

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c09373bf357fb2e1.png)

## 四、常见命令速查：先看能力边界，再进实验

下面只列出与理解、检测和防御验证直接相关的常见模块。命令均应在隔离实验机中执行；输出中的密码、哈希、SID、票据文件名一律视为敏感信息。

| 命令 / 模块 | 作用  | 防守关注点 |
| --- | --- | --- |
| `privilege::debug` | 请求调试权限 | 高权限操作是否可被审计 |
| `sekurlsa::logonpasswords` | 显示登录会话相关凭据信息 | LSASS 访问与提取行为 |
| `sekurlsa::tickets` | 列出当前票据 | 异常票据访问与导出 |
| `kerberos::list` | 列出 Kerberos 票据 | 票据与登录事件是否匹配 |
| `vault::cred` | 查看 Windows 凭据保管库相关条目 | 应用凭据的暴露面 |
| `lsadump::sam` | 读取 SAM 数据库信息 | 本地账户与离线攻击风险 |
| `lsadump::secrets` | 读取 LSA 机密信息 | 服务账户与系统秘密风险 |
| `token::elevate` | 提升当前令牌权限 | 异常提权与父子进程关系 |

```
:: 仅在隔离 Windows 实验机中执行
:: 使用一次性测试账号，不连接生产域

mimikatz.exe
privilege::debug
sekurlsa::logonpasswords
sekurlsa::tickets
kerberos::list
exit
```

**输出处理：** 不要把包含真实用户名、NTLM 哈希、SID 或票据的终端截图直接发到群里。用于报告时，应遮蔽密码与哈希，必要时用固定占位符替代，并说明“已脱敏”。本文不展示任何可复用的真实凭据值。

## 五、攻击链视角：凭据丢失之后会发生什么

把 Mimikatz 放进 ATT&CK 框架，会更容易理解防御重点。它通常不是终点，而是凭据访问与横向移动之间的“连接器”。

| 技术编号 | 技术名称 | 典型风险 |
| --- | --- | --- |
| T1003.001 | LSASS Memory | 从 LSASS 内存获取凭据材料并复用。 |
| T1550.002 | Pass the Hash | 使用哈希进行认证，不依赖明文密码。 |
| T1550.003 | Pass the Ticket | 使用被盗 Kerberos 票据获得访问能力。 |

一个典型的风险链条是： **管理员会话被控制 → LSASS 中的凭据被读取 → 得到 NTLM 哈希或票据 → 在其他终端发起异常登录 → 访问文件共享、数据库或远程服务。** 如果所有管理员共用同一个本地密码，风险还会从一台主机扩散到多台主机。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2c56d40655c35d23.png)

## 六、防御怎么做：不要只靠一个“开关”

### 1\. 启用 LSA Protection，减少内存暴露

LSA Protection 为 LSA 进程增加保护层，降低普通凭据转储方式直接读取其内存的可能性。它是一层重要防护，但不能替代补丁、最小权限和检测响应。

### 2\. 使用 Credential Guard，隔离部分凭据秘密

Credential Guard 基于虚拟化安全，将 NTLM 哈希、Kerberos TGT 和应用保存的域凭据隔离到独立进程中，降低凭据转储工具直接读取这些材料的风险。微软当前文档说明，符合条件的域加入 Windows 11 22H2 与 Windows Server 2025 系统默认启用，但它 **不是万能兜底**：域控制器上的 AD 数据库、部分凭据输入链路等场景仍需单独考虑。

### 3\. 减少高权限账号的“日常暴露”

管理员不应每天使用高权限账号浏览网页、打开邮件和处理普通文档。采用分层管理模型，把日常办公账号、服务器管理账号、域管理账号分开；配合 PAW、Just-in-Time 管理和唯一本地管理员密码，降低一台终端失陷后横向扩散的概率。

### 4\. 限制 NTLM，治理票据与票据续期

在兼容性允许的范围内推动 Kerberos，限制 NTLM，发现老旧系统与遗留应用中的 NTLM 依赖。结合日志分析异常票据请求、异常续期和不符合业务模式的认证路径。

### 5\. 用 EDR、ASR 与审计形成最后一道网

EDR 可以关联 LSASS 访问、进程创建、驱动加载与异常网络行为；Microsoft Defender ASR 中的“阻止从 Windows 本地安全授权子系统窃取凭据”规则可作为补充。关键是先观察、再测试、逐步推广，避免高影响策略直接打断业务。

## 七、检测侧看哪些信号

单条日志未必能说明问题，价值在于把多个信号串起来。建议至少关联以下四类数据：

| 信号类别 | 重点观察 | 需要关联 |
| --- | --- | --- |
| 进程行为 | 异常进程访问 LSASS、加载驱动、创建子进程。 | 用户登录、父进程、命令行与文件路径。 |
| NTLM 登录 | Type 3 网络登录增多，但缺少预期交互登录。 | 源主机、目标主机、账号与访问时间。 |
| Kerberos 活动 | 4768 / 4769 异常，但缺少对应 4624。 | 服务名、票据加密类型、网络位置。 |
| 横向访问 | 短时间从一台主机访问大量管理共享或服务。 | 资产角色、管理路径、账号历史基线。 |

**检测设计原则：** 不要只告警“Mimikatz 进程名”。攻击者可以重命名文件，真正稳定的往往是行为组合——对 LSASS 的异常访问、权限变化、票据访问和后续 NTLM 登录之间的关系。

## 八、一份可直接落地的防护清单

**1.** 确认终端是否支持并启用 Credential Guard，定期检查实际状态。  
**2.** 为核心服务器启用 LSA Protection，并验证业务兼容性。  
**3.** 将日常办公、服务器管理、域管理账号分层，禁止混用。  
**4.** 清理共享本地管理员密码，部署 LAPS 或等效机制。  
**5.** 建立 NTLM 使用清单，推动遗留系统改造。  
**6.** 对 LSASS 访问、异常票据请求和横向登录建立关联检测。  
**7.** 在隔离环境中验证 EDR 与 ASR 规则，保留测试记录。  
**8.** 报告与截图中严格脱敏，不传播真实哈希、票据和密码。

**合规提醒：** Mimikatz 涉及凭据提取与认证复用，风险高、影响大。仅限 **自有系统、书面授权范围、CTF 或完全隔离的实验环境**；不得扫描、登录或提取无关第三方系统的凭据。未经授权访问计算机信息系统、非法获取数据或破坏系统正常运行，可能触犯《网络安全法》与《刑法》第 285、286 条。

## 今日小结

**1.** Mimikatz 是 Windows 安全研究与凭据访问工具，Kali 包提供的是 Windows 资源。  
**2.** 风险核心不是“密码是否复杂”，而是登录后留下的哈希、票据和会话材料是否可被复用。  
**3.** LSA Protection、Credential Guard、分层管理与唯一本地管理员密码需要组合使用。  
**4.** 检测要关联 LSASS 访问、NTLM 登录与 Kerberos 活动，不能只盯进程名。  
**5.** 理解攻击链，是为了更早发现和阻断，不是为了复现更多攻击。

如果今天这篇帮到了你，欢迎 **点赞、在看、转发** 给同样在学安全的朋友。

![图片](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/208cf2a829014401.gif)

关注我，每天学一个 Kali 工具

从入门到实战，一天一个工具，建立你的 Kali 工具箱  
原理拆解 + 实战速查 + 合规提醒，学得会、用得上、不踩线

**参考来源：**  
· Kali 官方工具页：https://www.kali.org/tools/mimikatz/  
· 上游 GitHub：https://github.com/gentilkiwi/mimikatz  
· 上游 README：https://github.com/gentilkiwi/mimikatz/blob/master/README.md  
· MITRE ATT&CK T1003.001：https://attack.mitre.org/techniques/T1003/001/  
· MITRE ATT&CK T1550.002：https://attack.mitre.org/techniques/T1550/002/  
· MITRE ATT&CK T1550.003：https://attack.mitre.org/techniques/T1550/003/  
· Microsoft Credential Guard：https://learn.microsoft.com/windows/security/identity-protection/credential-guard/  
说明：Kali 包版本、安装方式与资源目录依据 Kali 官方工具页；工具能力依据上游 README；防御与检测内容结合 MITRE ATT&CK 与 Microsoft 官方文档整理。上游仓库未发现可直接使用的运行截图，因此本期三张配图为自制示意图；代码示例不包含真实凭据值。

随手记 · 目录
