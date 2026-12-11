---
title: "NemesIIS: Pre-Authentication Remote Code Execution in Microsoft IIS and ASP.NET Framework"
source: https://www.slcyber.io/research/nemesiis
source_host: www.slcyber.io
clip_date: 2026-12-11T11:04:46+08:00
trace_id: 30a6efe7-5461-419e-a61f-483ebab70508
content_hash: 7ddc6fc51a444023ad14c8c81f092d7f94da1465a8d1b922ebf7945d65d238fa
status: synced
tags: []
series: null
feed_source: Searchlight Cyber·漏洞研究
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43375244-d011-815d-899b-f6e2ed00bd1a
ioc:
  cves:
    - CVE-2026-142748
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

### Table of Contents

As the frontier of AI capability continues to expand so too does the ability for researchers to tackle more complex and impactful targets in an increasingly time-effective manner. This expansion of model capability in the hands of our experienced security research team continues to bolster our efforts to help secure core, widely-deployed technologies at scale. One technology we have been focused on is Microsoft IIS. Microsoft IIS is a complex target but one with an impactful scope and comparatively larger out-of-the-box attack surface than other commonly used web-servers.

Over the past month Adam Kues from the Searchlight Cyber research team has been carrying out an in-depth review of Microsoft IIS assisted by OpenAI's Daybreak models. As a result of this research we have identified NemesIIS, a pre-authentication, remote code execution vulnerability affecting Microsoft IIS and ASP.NET Framework.

Unlike many of the recently disclosed remote code execution vulnerabilities NemesIIS does not depend on a specific application, a non-default configuration or prior access to the server. This vulnerability is entirely logic-based and does not rely on memory corruption and can be exploited with a single HTTP request.

We confirmed the vulnerability on a fresh Windows installation with IIS and ASP.NET enabled and the default website configuration unchanged. The issue exists in the platform itself rather than in any application hosted on it, so a server does not need to run a custom ASP.NET site to be affected.

IIS instances with ASP.NET Framework ranging from Windows Server 2012 to Windows Server 2025 (all current versions) are vulnerable to NemesIIS.

Here is a preview of the vulnerability and exploit in action across a range of targets:

[Working together with OpenAI](https://openai.com/index/vulnerability-response-with-ai/) and utilizing extended access to their cyber-capable frontier Daybreak models we were able to further map out the extent of the affected systems and develop multiple mitigation options for this vulnerability. These were shared with both Cloudflare and Akamai to incorporate into their product as a first line of defence.

Searchlight Cyber and OpenAI jointly reported the vulnerability to Microsoft on 2 December 2026 and the vulnerability has been assigned CVE-2026-142748. A link to Microsoft's Security Bulletin can be found [here](https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-142748).

Given the widespread use of Microsoft IIS and the easy-to-exploit nature of the vulnerability we will not be publishing our detailed technical writeup initially. The writeup will include technical details, affected versions, test results, detection guidance and recommended mitigations and will be released on the Searchlight Cyber Research Blog.
