---
title: 【微信】Vite曝严重漏洞！黑客植入后门，Claude Code、Codex等AI工具凭证成窃取目标
source: https://mp.weixin.qq.com/s?__biz=MjM5NTc2MDYxMw==&mid=2458625316&idx=2&sn=020b907fcbcdc711a1a77a41b489f691&scene=58&subscene=0
source_host: mp.weixin.qq.com
clip_date: 2026-12-16T23:01:04+08:00
trace_id: d68ba631-866a-4877-9a29-046c1251d490
content_hash: 886fb2a7a23537450904790daed785045bc4b705a2f248a054113590432a16c2
status: synced
tags:
  - 微信
series: null
feed_source: 公众号·看雪学院（weread）
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43875244-d011-8175-83f9-cd4f7aca4713
ioc:
  cves:
    - CVE-2026-140097
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

近日，安全研究公司 Lupovis 披露了一起针对 Vite 开发服务器的攻击活动。攻击者利用 Vite 严重安全漏洞 CVE-2026-140097，向开发者环境植入恶意后门，重点窃取 Claude Code、OpenAI Codex、Google Antigravity、Gemini CLI 等 AI 编程工具的登录凭证和访问令牌。

这意味着，开发者本地的 AI 工具账号、代码仓库权限，甚至云服务密钥，都可能成为攻击目标。

此次攻击利用的漏洞编号为 CVE-2026-140097，CVSS 评分为 9.1，属于严重级别的安全漏洞。

攻击成立的一个重要条件是：Vite 开发服务器能够从网络访问，尤其是通过 --host 参数或 server.host 配置暴露到外部网络。

攻击者成功利用漏洞后，会在开发服务器中植入名为 /\_sw_rpc 的隐藏接口，并通过篡改 Node.js HTTP/HTTPS 请求处理机制，实现恶意代码的注入与执行。

值得注意的是，该后门并不只是针对传统系统凭证，而是将 AI 编程工具的身份认证信息列为优先窃取目标。

二、Claude Code、Codex等成为重点窃取目标

根据 Lupovis 披露的信息，恶意程序会扫描开发者本地文件、配置目录及环境变量，收集多种敏感信息。

重点涉及的目标包括：

-   Anthropic Claude：Claude Code 登录凭证及 macOS 钥匙串中的相关认证信息。
    
-   OpenAI Codex：本地 OAuth 认证信息。
    
-   Google AI 工具：Antigravity 和 Gemini CLI 的 OAuth 令牌及相关配置。
    
-   其他 AI 工具：OpenCode、OpenClaw、Hermes 等相关凭证。
    
-   开发与云服务环境：.env 文件、AWS、Docker、Kubernetes、Supabase、Firebase、Cloudflare 等配置和访问凭证。
    

可以看到，攻击者关注的不只是 AI 工具本身，更是这些工具背后关联的开发者身份、企业代码资源和云平台访问权限。

图：恶意程序重点窃取的目标，涵盖 AI 编程工具凭证、云平台密钥、代码仓库信息及主机访问权限。

对于习惯使用 AI Agent 辅助开发的技术人员而言，本地认证信息可能已经成为新的高价值攻击目标。

此次攻击还有一个值得警惕的地方：恶意程序不仅窃取凭证，还试图获取更高的系统权限。

如果当前用户具备免密码 sudo 权限，恶意程序便可能直接利用这一条件提升权限。

如果用户能够访问 Docker Socket，攻击者还可能借助 Docker 容器权限访问宿主机关键配置，从而获得更高权限。

此外，攻击者还会植入 SSH 公钥，并尝试获取受害者的私钥，进一步扩大对开发环境的控制能力。

与传统依赖独立命令与控制服务器（C2）的恶意软件不同，这次攻击可以将窃取结果直接通过攻击者发起的请求返回，增加了发现和追踪的难度。

Lupovis 表示，在 2026 年 12 月 12 日的约 7 小时内，研究人员发现了三个不同版本的恶意植入程序。

截至披露时，已有来自 20 个国家、39 个网络的 48 个 IP 地址被发现携带相关攻击活动。

与此同时，美国网络安全和基础设施安全局（CISA）已将 CVE-2026-140097 纳入已知遭利用漏洞（KEV）目录，并要求联邦机构在 2026 年 12 月 14 日前完成修复。

针对本次攻击，使用 Vite 的开发者和企业安全团队应重点做好以下检查：

1.  检查 Vite 暴露情况：排查是否存在可从公网访问的开发服务器，避免不必要的网络暴露。
    
2.  及时修复漏洞：升级至官方已修复的 Vite 版本，并检查相关依赖。
    
3.  排查入侵痕迹：重点检查开发服务器异常进程、可疑文件、SSH 授权公钥及异常权限配置。
    
4.  轮换敏感凭证：如果怀疑环境已被入侵，应撤销 AI 工具登录会话，轮换 API Key、OAuth 令牌、云服务密钥及其他可能泄露的凭证。
    
5.  加强开发环境隔离：避免开发服务器直接暴露公网，限制 Docker Socket 等高权限接口的访问。
    

值得注意的是，AI 编程工具正在逐渐成为开发者访问代码仓库、企业知识库和云服务的重要入口。

当 AI 工具拥有越来越多的系统权限时，其本地凭证也随之成为攻击者重点关注的目标。未来，开发环境安全不仅要保护代码和服务器，也必须重视 AI 工具及 Agent 的身份认证与权限管理。

\*注：漏洞修复版本及具体受影响范围请以 Vite 官方公告为准。
