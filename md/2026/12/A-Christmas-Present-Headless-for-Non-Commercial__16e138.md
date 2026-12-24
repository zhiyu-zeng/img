---
title: "A Christmas Present: Headless for Non-Commercial"
source: https://binary.ninja/2026/12/24/headless-for-non-commercial.html
source_host: binary.ninja
clip_date: 2026-12-25T07:00:06+08:00
trace_id: b3f28455-aad8-4898-8029-b95120af46e1
content_hash: d254e54c7a76b667a0126e98be6697ba3ee9e0b61b2c0b31248890094b934998
status: synced
tags: []
series: null
feed_source: Binary Ninja Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 44075244-d011-81ae-ac88-c6488e56aca4
ioc: null
---

![The Binary Ninja characters in a sleigh pulled by reindeer Phido and Philine. >](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/56590bcc436127a3.jpg)

Merry Christmas from all of us at Vector 35! This year we have a present for all Non-Commercial users: headless automation is no longer limited to Commercial and Ultimate. Starting with development build 6.1.11379, Binary Ninja Non-Commercial can use the API without the UI too!

With a Non-Commercial license you can now:

-   Run Python scripts without the UI using either the bundled `bnpython3`, or run [`install_api.py`](https://dev-docs.binary.ninja/dev/batch.html#install-the-api) and `import binaryninja` from your own Python environment.
-   Write standalone C++ and Rust programs that load the core directly.
-   Use the headless MCP server. The standalone `binaryninja_mcp` stdio server ships with Non-Commercial on macOS and Linux, alongside the MCP server built into the UI. Unfortunately Windows does not support the headless MCP due to file system locking making it problematic with our update infrastructure. See the [MCP guide](https://dev-docs.binary.ninja/guide/mcp.html) for client setup.

The [batch processing guide](https://dev-docs.binary.ninja/dev/batch.html) has a lot of information on using headless that you may find helpful.

## Dev Only

This change is only in development builds until the next stable release. The rest of the website, including the [purchase page](https://binary.ninja/purchase/) and the stable documentation, won’t reflect these changes until after the [next release](https://github.com/Vector35/binaryninja-api/milestone/32).

If you aren’t already on dev and want to try it out, open the `Update Channel` dialog (`[CMD/CTRL] p`, then `Update Channel`), choose the “Development” channel, and update to the latest build. Development builds are available to anyone with active support.

## Remaining Restrictions

The [Non-Commercial license](https://docs.binary.ninja/about/license/noncommercial.html) itself hasn’t changed. It’s still for non-commercial use only, and it still allows one running instance of Binary Ninja at a time, so a headless script counts as that instance just like the UI does. Projects also remain a Commercial and Ultimate feature.

If you run into problems, let us know on [Slack](https://slack.binary.ninja/) or [GitHub](https://github.com/Vector35/binaryninja-api/issues).

## Happy New Year

We hope you enjoy this (slightly early) Christmas present from all of us at Vector 35. As a small aside, we’re taking a break from support for the next week, so if you reach out to us, please be aware the team is taking a much-deserved rest. We’re looking forward to showing you what our plans are for 2027. Happy holidays, and happy reversing!
