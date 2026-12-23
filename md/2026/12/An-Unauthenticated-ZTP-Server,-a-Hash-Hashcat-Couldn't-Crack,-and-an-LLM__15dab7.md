---
title: An Unauthenticated ZTP Server, a Hash Hashcat Couldn't Crack, and an LLM
source: https://trustedsec.com/blog/an-unauthenticated-ztp-server-a-hash-hashcat-couldnt-crack-and-an-llm
source_host: trustedsec.com
clip_date: 2026-12-23T12:43:27+08:00
trace_id: 3c9e399b-7379-441a-8ae2-75d947809b4a
content_hash: 6158105d645a538ea3b6c18e3efb90c4d09d2334d3de2ddf5423234f98f8045d
status: synced
tags: []
series: null
feed_source: TrustedSec
ai_summary: null
ai_summary_style: null
images_status:
  total: 3
  succeeded: 3
  failed_urls: []
notion_page_id: 43f75244-d011-814c-92fe-dc82bb07a592
ioc: null
---

During a recent internal engagement, I found a Cisco Zero-Touch Provisioning (ZTP) web service that answered to anyone who asked. No authentication. I had found it through my normal methodology of active reconnaissance scans via [SpooNMAP](https://github.com/trustedsec/spoonmap), then piping those results to [gowitness](https://github.com/sensepost/gowitness).

ZTP exists so a new switch can pull its configuration on first boot without anyone touching it. That is convenient, and it means the server holds configuration files for real devices. After downloading *config.cfg*, I found something we all hope for in a config file: a secret.

```swift
enable secret 9 $14$AbCd$ScryptSalt1234$6ANdbAfckKgvBODdwJlBHwrj.yQxwFJNWU1VFhlQ1LY
```

That `$14$` prefix is not one I had seen before. Hashcat's [example page](https://hashcat.net/wiki/doku.php?id=example_hashes) showed no matches.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0a2e610100266574.jpg)

## A Hash That Wasn't $9$

Further searching turned up what the format is. Cisco's IOS XE 16.12 [documentation](https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst3650/software/release/16-12/configuration_guide/sec/b_1612_sec_3650_cg/controlling_switch_access_with_passwords_and_privilege_levels.pdf) calls it a "convoluted" Type 9 secret. When a device running an older release is upgraded, its legacy ***Type 5*** (MD5-crypt) secrets are converted to ***Type 9*** the next time the config is written. The conversion has a problem: the plaintext password is not available at that point. Only the ***Type 5*** hash is.

So, Cisco does the only thing it can. It runs scrypt over the existing ***Type 5*** hash string. Cisco's own documented example:

```swift
Type 5:  $1$dNmW$7jWhqdtZ2qBVz2R4CSZZC0
Type 9:  $14$dNmW$QykGZEEGmiEGrE$C9D/fD0czicOtgaZAa1CTa2sgygi0Leyw3/cLqPY426
```

The password is never scrypted directly; the MD5-crypt output is. Recovering it means running MD5-crypt, then scrypt, for every candidate.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/e8587943e8c46e46.jpg)

## Why I Didn't Just Write a Script

The scope was only a few days, and a Python script running md5_crypt and then scrypt on every candidate would crawl compared to a GPU. A one-off script would have recovered a handful of weak passwords. A Hashcat module would give me GPU speed, rules, masks and the rest of the tooling I already use on every engagement, and it would help the next person who finds one of these. (Shameless plug for [hate_crack](https://github.com/trustedsec/hate_crack))

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bc5a3b7680f708dd.jpg)

## Bringing in Claude

Mid-engagement, I gave Claude the task of reversing this mysterious "convoluted" ***Type 9*** format and help build a Hashcat module for it.

This is what came back:

1.  **The wire format.** `$14$<type5 salt, 4>$<type9 salt, 14>$<digest, 43>`, with field lengths and alphabets checked against the sample and Cisco's example.
2.  **The algorithm.** `scrypt(md5_crypt(password, type5_salt), type9_salt, N=16384, r=1, p=1)`, cross-checked against Cisco's documentation and a public proof-of-concept password recovery tool.
3.  **A design that reused Hashcat's own parts.** Stage One is mode 500's MD5-crypt, Stage Two is mode 9300's scrypt, and the glue between them follows the two-stage kernel pattern mode 14800 already uses. The only new code is what turns Stage One's digest into the 30-byte string scrypt takes as its password.
4.  **A test vector made from scratch.** Cisco does not publish the plaintext for its example, so it can't serve as a self-test. The vector was generated from the algorithm using independent implementations (`passlib` for MD5-crypt, the `scrypt` package for Stage Two), so the module is checked against something other than itself.

Within the hour, I had a fully functional module that was able to successfully recover the plaintext password.

## From Engagement to Upstream

The module was merged into Hashcat on October 08, 2026 as mode 38200 ([PR #4957](https://github.com/hashcat/hashcat/pull/4957)). It started life as 9301 and was renumbered before the merge. I don't know how Jens Steube keeps up with these pull requests, but it was live in less than a day.

## What This Changes About Pentesting

I've been working in IT for over 30 years and pentesting for more than half of that time. Putting LLMs in the hands of experienced practitioners significantly augments what we can accomplish. Engagements are scoped in days, not weeks, and building a new Hashcat module from scratch is not something that would have fit in that window. Previously, this finding would likely have ended with "found a hash we couldn't recover." Instead, I recovered the plaintext password within the hour, and the module I built is now available to the rest of the community.

That said, the LLM did not replace expertise; it amplified it. Knowing what to ask for, recognizing when the output was correct, and validating the module against real data before submitting it upstream all depended on experience. The value lies in the combination: a practitioner who can direct and verify the work, and a tool that compresses days of research and development into hours.
