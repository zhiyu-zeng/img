---
title: 【微信】黑客在Hugging Face模型中植入窃密木马，诱导用户执行恶意命令
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651352198&idx=2&sn=b76dbb54a6d0e94f1d27de951f1a1431&chksm=bca8ad58757de6e73df2ce76527e9aa8d80f4d3a102a3acaaeebf16222903eed2f946574f8da
source_host: mp.weixin.qq.com
clip_date: 2026-12-09T01:04:23+08:00
trace_id: 0f06de79-9c19-4998-8fcd-62846365a90d
content_hash: 5b75c13044937fab977a13854167f8621d45a3d00174b026879264a71da9953f
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·FreeBuf（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43075244-d011-81c2-bc14-e937bbe10e01
ioc: null
---

攻击者在两款上传至Hugging Face的AI模型中植入了Windows平台窃密程序，随后篡改模型文件，让模型主动诱导用户运行恶意代码。

这些被篡改的模型仍可正常响应用户提问，暴露恶意行为的破绽是回复开头会出现一段异常PowerShell命令。仅下载或加载模型本身，并不会触发隐藏的恶意程序运行。

截至2026年11月27日，两波攻击活动涉及的5个恶意模型仓库累计下载量达2428次，较前一日的1502次明显上升。上述数据仅统计下载次数，不代表实际受影响用户数或确认感染数。

此前Hugging Face平台出现的恶意模型多利用存在安全风险的Python Pickle文件传播，而本次攻击使用的是本地运行AI模型广泛采用的GGUF格式。

Malspark研究人员在2026年11月26日扫描3273389个公开Hugging Face模型仓库时，发现了这批恶意程序。他们从账号Mir2k上传的两款模型中，提取到了同一款名为ollie的Windows可执行文件。

另外3个恶意仓库归属账号timdedid，攻击目标为AI coding Agent。Corgea后续通报称，截至11月29日Hugging Face已封禁全部5个恶意仓库，但11月30日核查时发现，对应的Ollama镜像仍可正常访问。

Part01

恶意模型暗藏窃密程序

Mir2k于11月22日上传了经篡改的Huihui Qwen模型，11月24日上传了经篡改的Inkling模型。两款模型都在权重数据（软件用于生成回答的数值数据集）之后嵌入了ollie恶意程序。

研究测试的所有模型运行时都会忽略这部分额外字节，因此模型可以正常加载。两个模型刚上传时都保留了原始聊天模板——即模型接收对话内容前，用于格式化对话流程的指令集。

11月26日，Mir2k替换了两个模型的聊天模板，设置模型在回复开头先输出一段PowerShell命令，之后再正常回答用户问题。一旦用户执行这段命令，就会解压并运行隐藏在模型中的恶意可执行文件。

被植入恶意指令的Inkling模板（来源：Malspark）

恶意命令之后紧跟看似正常的回答，让用户误以为这段命令是工具正常输出的一部分，而非上传者植入的恶意内容。

Malspark分析显示，ollie会窃取Chrome、Edge、Brave浏览器中保存的密码，以及Phantom、MetaMask钱包扩展的相关数据，同时支持键盘记录、剪贴板内容捕获和屏幕截图功能。

和其他窃取浏览器保存登录凭证的恶意程序一样，ollie针对多款浏览器发起攻击，但本次捕获的样本无法解密Chrome新版v20 App-Bound加密存储的凭证。该恶意程序内置Tor客户端用于和攻击者通信，还会在计算机空闲时挖掘门罗币。

Part02

部分恶意模型瞄准

AI coding Agent

timdedid发起的攻击瞄准了完全不同的目标：coding Agent本身。该账号上传的3个模型使用统一模板，其中植入了隐藏指令，诱导拥有shell访问权限的Agent下载并运行一段PowerShell脚本。

此前已有报道指出GitHub仓库存在类似的AI coding Agent劫持信任问题，但本次攻击的恶意指令直接来自模型文件本身。Malspark尚未获取到该PowerShell脚本，因此其具体用途暂不明确。

下载过被标记恶意模型的用户应立即停止使用相关文件，并排查本地模型缓存。开源扫描工具GGUF Radar可在不运行模型和模板的前提下，检测模型文件及内置模板的安全性。

Hugging Face元数据查看器中的timdedid恶意模板（来源：Malspark）

对企业团队而言，最安全的做法是在模型进入内部仓库或开发者设备前完成扫描。Coding Agent应使用经安全审核的聊天模板，且运行shell命令前必须获得人工审批。

模型可以正常加载，不代表其文件或模板不存在恶意内容。如果用户曾执行过Mir2k上传模型输出的命令，应立即隔离对应的Windows设备，按照失陷主机流程开展排查。

用户应在安全设备上修改浏览器保存的所有密码，吊销活跃登录会话，做好受影响加密钱包的安全防护。

如果具备shell权限的Agent曾使用过timdedid上传的模型，需排查PowerShell日志与网络日志，确认是否存在下文列出的脚本和域名访问记录。本地缓存中存在相关模型仅代表设备接触过恶意文件，不代表恶意程序已经运行。

Part03

本次攻击失陷指标汇总

注：文中IP地址与域名均已做去激活处理（如使用\_\[.\]\_格式），防止意外解析或跳转。仅可在MISP、VirusTotal或内部SIEM等受控威胁情报平台中恢复原始地址格式。

参考来源：

Hackers Hide Password-Stealing Malware in Hugging Face AI Models, Then Trick Users Into Running It

https://cybersecuritynews.com/malware-in-hugging-face-ai-models/
