---
title: 【微信】PhantomPulse RAT 新增进程内 PowerShell 与加密区块链 C2
source: https://mp.weixin.qq.com/s?__biz=MjM5NjA0NjgyMA==&mid=2651353027&idx=4&sn=b427e17e20adbe8e564c207775f92242&chksm=bc0939db179c4681d8bb1f15fcfb911f86eeb8c398e2ae33345b569bed8b94558a3f3171cd7f
source_host: mp.weixin.qq.com
clip_date: 2026-12-17T00:02:20+08:00
trace_id: 82818ae8-d68f-4e48-a808-f6d4ee2b7908
content_hash: 83c905179add3b00f4e2c2d9773ff68ad27b62217d277dd3008156a9682be498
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
notion_page_id: 43875244-d011-8191-883a-d1e198939635
ioc: null
---

Windows平台远程访问木马（RAT）PhantomPulse现已支持无需启动powershell.exe即可运行PowerShell。这款更新后的恶意软件还调整了命令与控制（C2）服务器的寻址机制：其仍会仍然会读取公有区块链上的交易记录，但服务器地址的提取难度大幅提升，同时新增的发送方校验机制，阻断了旧版本中可行的C2重定向攻击手段。

这些更新直接削弱了防御方原本可用于检测或阻断该恶意软件的两种便捷方法。仅靠进程树监控无法发现隐藏的PowerShell活动，旧的区块链交易搜索规则也无法匹配识别更新后的C2记录。

此前曾有报道披露攻击者滥用Obsidian插件传播PhantomPulse，但这只是该恶意软件过往的传播路径，无法确认此次更新版本通过何种渠道投递到受害者设备。Elastic安全实验室的研究人员发现了这款更新后的植入体，还找回了一个独立加载器，其中携带了加密版本的PhantomPulse样本。

12月10日，研究人员Salim Bitam发布了针对PhantomPulse的技术分析，提到监测到数个疑似攻击者使用的管理面板短暂上线后随即下线。Elastic尚未确认这些面板是否为攻击者的操作接口。

Part01

新增进程内 PowerShell 执行

规避进程树检测

PhantomPulse借助名为PSBridge的.NET辅助程序开启PowerShell运行空间（runspace），这是一种可在多条命令之间保留执行状态的环境。运行空间常驻后，攻击者不需要为每个脚本启动全新会话，可以直接复用已有的执行状态。

该辅助程序在恶意软件当前进程内部运行，不会生成独立的powershell.exe进程触发告警。这与此前报道中PhantomPulse使用的进程注入技术的检测特征完全不同。

不过这种PowerShell活动仍会留下痕迹。PhantomPulse会将辅助程序写入Windows临时目录，文件命名格式为psb\_<大写十六进制字符>.dll。

脚本执行输出会写入psb\_<十六进制字符>.out文件，植入体读取完文件内容后会尝试将其删除。Elastic研究人员发现，该恶意软件最多可将240 KiB的捕获输出回传至C2服务器。

域名解密与校验逻辑伪代码（来源：Elastic）

由于这些文件存活时间极短，监控文件创建记录比事后扫描临时目录的检测价值更高。在C2寻址阶段，PhantomPulse会查询Blockscout区块链浏览器，获取以太坊、Base、Optimism三条链上预设钱包地址的相关交易。

恶意软件从加密的交易数据中解析出C2服务器URL，随后直接与该服务器建立通信。区块链仅用于下发C2地址，不承载后续的命令传输流量。这种模式在其他区块链C2攻击活动中也很常见，攻击者无需替换已投放的恶意软件样本，只需修改公有链上的记录即可更换C2地址。

新版地址解析逻辑内置了加密密钥，仅掌握钱包地址已无法提取出有效的C2 URL。交易数据也不再包含防御方此前搜索时依赖的固定前缀。

此外，恶意软件新增了交易发送方校验逻辑，只有来自预设钱包地址的交易才会被采信，外部人员无法再利用旧版本的沉洞思路提交伪造交易，重定向受感染主机的流量。Elastic研究人员从2026年6月和7月的以太坊交易中提取到两个C2服务器地址，其中一个与植入体内置的备用地址完全匹配。

Part02

加载器具备反分析能力

明确多维度检测线索

加载器在解包植入体前，会先检测调试环境、虚拟化环境、恶意软件分析工具的痕迹。检测通过后才会解密载荷，并将其加载到自身进程内存中。

Elastic研究人员发现，加载器既可以复用合法Windows DLL对应的内存区域加载载荷，也可以回退到申请私有内存空间的方式完成加载。如果多次连接C2失败，植入体还会启动退避机制暂时休眠，因此短时间的网络流量捕获无法排除主机感染的可能。

XOR解密逻辑伪代码（来源：Elastic）

调查人员可以将临时目录中的PSBridge文件与创建这些文件的进程活动关联分析，同时检查DNS或代理日志中是否出现已披露的恶意域名。

针对EtherRAT基础设施的相关研究显示，区块链查询机制被多个恶意软件家族使用。因此，仅监测到Blockscout请求不足以判定主机感染PhantomPulse，还需要结合预设钱包地址、已知文件哈希或匹配的终端活动等更具特异性的线索。

Part03

入侵指标（IoCs）

注： 所有IP地址与域名均已做去危化处理（如使用\[.\]替代点号），防止意外解析或跳转。请仅在MISP、VirusTotal或内部SIEM等受控威胁情报平台中恢复原始地址。

参考来源：

PhantomPulse RAT Adds In-Process PowerShell and Encrypted Blockchain C2 Communications

https://cybersecuritynews.com/phantompulse-rat/
