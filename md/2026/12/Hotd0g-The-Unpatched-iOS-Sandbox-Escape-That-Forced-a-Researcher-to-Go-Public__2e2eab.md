---
title: "Hotd0g: The Unpatched iOS Sandbox Escape That Forced a Researcher to Go Public"
source: https://garrettstimpson.ca/posts/2026/12/16/hotd0g-ios-sandbox-escape-zero-day/
source_host: garrettstimpson.ca
clip_date: 2026-12-16T20:05:08+08:00
trace_id: 062007ac-07a5-448b-9e42-c468cbc30536
content_hash: c91bbf35a497286eac6e17d6a9369a399eb538bcc43fc6d017d6f8dbee566e28
status: synced
tags:
  - iOS逆向
  - 漏洞分析
series: null
feed_source: Garrett Stimpson
ai_summary: Hotd0g 是影响 iOS 15.0–27.3 的未修复沙箱逃逸链，可让任意 App 读写 `mobile` 用户绝大多数数据，因苹果近五个月未修而被迫公开为零日。
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43875244-d011-8170-8693-cab8185dd6e6
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> Hotd0g 是影响 iOS 15.0–27.3 的未修复沙箱逃逸链，可让任意 App 读写 `mobile` 用户绝大多数数据，因苹果近五个月未修而被迫公开为零日。
> 
> - **漏洞链三环：** `siriactionsd` 的 `resolveBookmarkData:completion:` 漏掉 `VCAccessSpecifier.allowFileBookmarksAccess` 校验；bookmark HMAC 在解析路径上未被验证，可保留真 HMAC 而替换 provider/item；再借 `PhotosFileProvider` 路径穿越（`../../../../Data/Application`）与 `LocalStorage` 的 `fid=<inode>`＋`fsgetpath` 扩大范围。
> - **可达范围：** 读取并写入 `/private/var/mobile/Containers`（他应用数据库、token、缓存密钥）、`Media`（照片视频录音）、`Library`（含其他系统进程后续读取的数据）。
> - **受限项：** Keychain、TCC 隐私数据库、实时健康数据不在影响范围；不构成内核代码执行，属数据窃取与完整性破坏。
> - **披露动机：** 报告滞留约五个月未修复，且至少两方独立持有同一能力；按赏金规则先公开即失效奖金、署名归首发，故 2026-12-11 于 GitHub 发布，稳定版 27.3 仍未修、无 CVE。
> - **修复建议：** 补上 bookmarks 权限门、在解析路径上校验 HMAC、修补 PhotosFileProvider 穿越、重审惩罚首个报告者的赏金与披露政策。

*Original research and disclosure by **lostfnm** (GitHub: [lostfnm/hotd0g](https://github.com/lostfnm/hotd0g), Discord: @lostfnm). This post is a deep technical breakdown of their work, written to give the discovery the visibility it deserves. All credit for the finding belongs to lostfnm.*

## TL;DR

On December 11, 2026, security researcher **lostfnm** published [hotd0g](https://github.com/lostfnm/hotd0g), a working sandbox escape affecting **iOS 15.0 through 27.3 (RC)**. As of publication it is an **unpatched zero day**: Apple has not shipped a fix, and no CVE has been assigned yet.

Hotd0g lets a malicious app read and write **anything owned by the `mobile` user** under these roots (excluding the Keychain, TCC database, and live Health data):

-   `/private/var/mobile/Containers`
-   `/private/var/mobile/Media`
-   `/private/var/mobile/Library`

That means the data containers of *other apps*, the user’s media, and large parts of the mobile user’s Library. A malicious App Store app could steal sensitive data, tamper with other apps’ files, and plant data where other processes will pick it up.

## Why it exists: the bug chain

Hotd0g is not one bug but a chain of three weaknesses in Apple’s file-provider and bookmark-resolution machinery.

### 1\. siriactionsd forgot the permission check

`siriactionsd` is the system daemon that coordinates running and syncing of Shortcuts. It runs as the `mobile` user, carries a generous set of sandbox exceptions, and exposes an XPC interface: the mach service `com.apple.siri.VoiceShortcuts.xpc`, which vends `VCVoiceShortcutManagerXPCInterface` with roughly 70 methods.

The interesting one is `-[VCVoiceShortcutManagerAccessWrapper resolveBookmarkData:completion:]`. On iOS, a process can mint a **sandbox extension** for a path it could not otherwise touch, and one way to obtain one is by resolving an `NSURL` bookmark: you hand the system bookmark data, it figures out what file it points to, and returns a URL carrying the sandbox extension.

Every comparable method on this interface is gated by a `VCAccessSpecifier` whose `allowFileBookmarksAccess` property decides whether the calling app may resolve file bookmarks at all. The sibling method `resolveFilePath:workflowID:completion:` does exactly this: it checks `allowFileBookmarksAccess` first, and it looks up the bookmark in `WFDatabase` by `workflowID` rather than trusting caller-supplied data.

`resolveBookmarkData:completion:` does neither. It takes the bookmark straight from the caller and never consults the access specifier. In lostfnm’s words: *“It looks like Apple just forgot to add the check LOL.”*

### 2\. The bookmark integrity check is resolved on a path that never validates it

An `NSURL` bookmark is a table of records. The record that matters here is the FileProvider identifier, which looks like:

```
fp://<provider>/<domain>/<item>
fp://com.apple.CloudDocs.iCloudDriveFileProvider//__fp/fs/fileID(58147)
```

-   `<provider>` names which FileProvider owns the file.
-   `<domain>` selects the domain, since a provider can serve more than one.
-   `<item>` is the file to be resolved.

There is also an HMAC-SHA256 integrity field over provider/domain/item, a per-app keyed check on the identifier. The problem: `siriactionsd` resolves the blob **on a path that never actually checks it**. So an attacker can take a genuinely-valid bookmark blob, keep the real HMAC, and swap the `<provider>` and `<item>` fields to point anywhere. The forged identifier still resolves, and the sandbox extension gets minted for whatever path the attacker chose.

### 3\. Escalation via PhotosFileProvider and LocalStorage

A forged bookmark alone would be limited in impact. lostfnm chained it with a second bug in `PhotosFileProvider`, which is vulnerable to a **path traversal** out of its own tree. By setting the provider to `PhotosFileProvider` and the item to:

```
<item> = ../../../../Data/Application
```

…the resolution escapes into `/private/var/mobile/Containers` and `/private/var/mobile/Media`. The only remaining limit is `PhotosFileProvider` ’s own sandbox grants, which is exactly what makes this read-and-write access to *other apps’ containers*.

The same forgery works against `LocalStorage`, which accepts items of the form `fid=<inode>`. Using `fsgetpath` (the syscall that turns an inode into its real path and back), the exploit resolves arbitrary inodes and thereby reaches `/private/var/mobile/Library` as well.

## Impact

Put together: any app on a vulnerable device, from its sandbox, can read and write:

| Root | What that buys an attacker |
| --- | --- |
| `/private/var/mobile/Containers` | Other apps’ data containers: databases, tokens, cached secrets |
| `/private/var/mobile/Media` | The user’s photos, videos, recordings |
| `/private/var/mobile/Library` | Large parts of the mobile user’s Library, including data other system processes will later read |

Excluded: the Keychain, the TCC privacy database, and live Health data. Everything else owned by `mobile` is in scope. This is a data-theft and integrity attack surface, not (by itself) kernel code execution, but it is a full collapse of the sandbox boundary that App Store review is supposed to enforce.

## The disclosure story: why this is a zero day

This is the part that deserves as much attention as the technical work. lostfnm did not want to release this unfixed. From the README’s “Notes to Apple”:

> “I really didn’t want to drop this as a 0 day. I know the risks that come with releasing it before it’s fixed, but your actions force me to do it. I have not shared this exploit with anyone, yet at least two different people also have it in hand. I wanted to just get a bounty and go down the good path, but I cannot do that anymore. I know that I will not receive a payout if anyone releases this publicly before it’s patched, and I will also get no recognition if I am not first to release it. If your system would still award researchers who reported issues first, instead of screwing all of us over, I wouldn’t be forced to drop it as a 0 day.”

The claim: the report sat with Apple for **almost five months** without a fix, while the researcher says at least two other parties independently had the same capability. Under Apple’s bounty rules, a public release before a patch voids the payout, and credit goes to whoever publishes first. The researcher judged that a public drop was the only way to retain any recognition at all, and published on GitHub on Friday, December 11, 2026. Coverage in [The Register](https://www.theregister.com/security/2026/12/15/researcher-forfeits-bug-bounty-publishes-ios-sandbox-escape-zero-day/5316850), [Cyber Insider](https://cyberinsider.com/hotd0g-ios-sandbox-escape-zero-day-exploit/), and [App Developer Magazine](https://appdevelopermagazine.com/iOS-Sandbox-Escape-Hotd0g-Goes-Public/) followed within days.

As of this writing, the bug reportedly persists in the **stable release of iOS 27.3**. No CVE has been assigned. Watch the [hotd0g repository](https://github.com/lostfnm/hotd0g) for updates once Apple patches.

## What Apple needs to fix

1.  Gate `resolveBookmarkData:completion:` behind `VCAccessSpecifier.allowFileBookmarksAccess`, like every sibling method.
2.  Actually validate the bookmark HMAC on the path used to resolve caller-supplied blobs, so provider/item swapping fails.
3.  Fix the `PhotosFileProvider` path traversal so items cannot escape the provider’s tree.
4.  Re-examine a bounty and disclosure policy that punishes first reporters when duplicate holders race to publish.

## Credit

All research, analysis, and the exploit chain are the work of **lostfnm**. If you can extend the impact, they have asked to hear from you: reach out on Discord at **@lostfnm** or submit a PR to the repository.

-   Original advisory and PoC: [github.com/lostfnm/hotd0g](https://github.com/lostfnm/hotd0g)
-   Press coverage: [The Register](https://www.theregister.com/security/2026/12/15/researcher-forfeits-bug-bounty-publishes-ios-sandbox-escape-zero-day/5316850), [Cyber Insider](https://cyberinsider.com/hotd0g-ios-sandbox-escape-zero-day-exploit/), [Cybernews](https://cybernews.com/security/apple-zero-day-vulnerability-ios-apps/), [App Developer Magazine](https://appdevelopermagazine.com/iOS-Sandbox-Escape-Hotd0g-Goes-Public/)
