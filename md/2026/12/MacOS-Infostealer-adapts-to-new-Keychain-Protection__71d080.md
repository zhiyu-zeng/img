---
title: MacOS Infostealer "adapts" to new Keychain Protection
source: https://pberba.github.io/security/2026/10/20/amos-keychain/
source_host: pberba.github.io
clip_date: 2026-12-21T10:41:41+08:00
trace_id: b2774abf-5fb5-460c-98e4-53d24b6b4f11
content_hash: adab208f90c1ebeb38544877c91386bac1d0030021dfbf654c9d1148d6e16068
status: synced
tags:
  - 恶意样本
  - 设备指纹
series: null
feed_source: pberba·macOS恶意软件分析
ai_summary: 新分析样本会根据 macOS 版本切换窃取钥链的方式：低于 26.4 时，它会弹出假密码框让用户输入密码；26.4 及以上且有 Chrome 时，它改为调用 `security find-generic-password` 直接向系统请求 Chrome 凭据，以绕过 Apple 在 26.4 中新增的 Keychain 保护。
ai_summary_style: key-points
images_status:
  total: 6
  succeeded: 6
  failed_urls: []
notion_page_id: 43d75244-d011-81bf-8ef0-ff53195f08f8
ioc:
  cves: []
  cwes: []
  hashes:
    - 3a7f5fdf0716ffa57e0a32f1f9ff37ae07c7617040ce57aba93f232b57e081b7
    - 7f877c932d9a462d9a01ba938231ec71
    - a6dd7a9332bed9225f0db4fe9453d4d1
  domains:
    - okaloq.com
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> 新分析样本会根据 macOS 版本切换窃取钥链的方式：低于 26.4 时，它会弹出假密码框让用户输入密码；26.4 及以上且有 Chrome 时，它改为调用 `security find-generic-password` 直接向系统请求 Chrome 凭据，以绕过 Apple 在 26.4 中新增的 Keychain 保护。
> 
> - **旧流程失效：** 从 MacStealer 到 AMOS 的典型流程是：假密码弹窗获取密码、窃取 `~/Library/Keychains/login.keychain-db`、再窃取 `~/Library/Application Support/Google/Chrome/Default/Cookies`，全部离线解密；Apple 的 26.4 更新阻断了这种解密方式。
> - **版本分支验证：** 样本调用 `sw_vers -productVersion` 检测系统版本；作者伪造 `~/fakebin/sw_vers` 并把它加入 PATH，把版本值伪装成 26.4，从而复现这一分支切换。
> - **新分支行为：** 伪装成 26.4 时，样本不再弹出假密码框；它先触发 `Chrome Safe Storage` 的 security ACL 提示，并使用 `security find-generic-password -ga "Chrome"`。
> - **样本特征：** 该样本与 AMOS/Odyssey 特征一致；代码被混淆，字符串用基于 Murmur3/SplitMix32 的算法加密，作者用 AI 辅助逆向但未完成。
> - **并非首例：** 类似做法在 2023 年初的 Pureland 已出现；Group-IB 的 ClickLock 同样强制触发 Chrome Safe Storage 弹窗，Netskope 记录的 ClickFix stealer 则用 `security unlock-keychain -p <钓鱼密码>`。旧技术因系统控件变化而回归。

### TLDR

A recent [sample](https://www.virustotal.com/gui/file/3a7f5fdf0716ffa57e0a32f1f9ff37ae07c7617040ce57aba93f232b57e081b7/) I’ve analyzed changed it’s behaviour depending on the macOS version it is running on:

-   `< 26.4`: it does the typical fake password dialog flow.
-   `>= 26.4` and has Google Chrome: it will use `security find-generic-password`

This is probably as a direct response to [Apple’s additional keychain protections on 26.4](https://appleinsider.com/articles/26/09/13/macos-tahoe-264-update-stops-you-from-copying-your-login-keychain) which prevents keychains from being decrypted when it copied out of the machine.

### Background

Since the first wave of macOS infostealers in 2023 ([MacStealer](https://www.uptycs.com/blog/threat-research-report-team/macstealer-command-and-control-c2-malware), then [AMOS](https://cyble.com/blog/threat-actor-selling-new-atomic-macos-amos-stealer-on-telegram/)), the macOS malware playbook has been fairly stable. There are a ton of different [macOS infostealer families](https://github.com/stuartjash/macos-malware-kb/tree/main/families/infostealer), and the most common set of techniques is:

1.  Display a fake password prompt to collect the user’s password
2.  Steal the macOS keychain `~/Library/Keychains/login.keychain-db`
3.  Steal browser cookies and other sensitive files (example: `~/Library/Application Support/Google/Chrome/Default/Cookies`)

With the user’s password, the keychain and the browser cookie DB, the attacker would be able to decrypt and extract all of the user’s sessions offline. However, because of Apple’s update to MacOS keychain, this flow doesn’t work anymore.

### 3a7f5fdf0716ffa57e0a32f1f9ff37ae07c7617040ce57aba93f232b57e081b7

A new [sample](https://www.virustotal.com/gui/file/3a7f5fdf0716ffa57e0a32f1f9ff37ae07c7617040ce57aba93f232b57e081b7/) I was analyzing, which is consistent with AMOS/Odyssey indicators, looked almost like your typical infostealer. However, when I ran this on a sandbox `26.6` I had, the behaviour I observed was slightly different.

For most sandbox environments, I would see usual fake password prompt

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/a0f68cc1851ecb69.png)

However, in my sandbox, I found that the first action was the security ACL prompt for `Chrome Safe Storage`

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/f4625d512caef46c.png)

I tested this in my older sandbox that was still `26.2` and saw password prompt.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/979661413cc308b3.png)

To demonstrate the different behaviours, I mocked `sw_vers` by overriding the path. The sample runs `sw_vers -productVersion` to check the OS version, so by mocking it, we can see what it does for different MacOS versions.

```bash
cat > ~/fakebin/sw_vers <<'EOF'
#!/bin/sh
case "$1" in
  -productVersion) echo "26.4" ;;
  *) printf 'ProductName:\t\tmacOS\nProductVersion:\t\t26.4\nBuildVersion:\t\t25E246\n' ;;
esac
EOF
chmod +x ~/fakebin/sw_vers

export PATH="$HOME/fakebin:$PATH" 
./3a7f5fdf0716ffa57e0a32f1f9ff37ae07c7617040ce57aba93f232b57e081b7
```

Once we override it to trick the sample into thinking that it’s `26.4`, we see that it will use `security find-generic-password -ga "Chrome"` instead

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d6a5c0bf1bece56e.png)

The sample is obfuscated and strings are encrypted using an algorithm based on Murmur3/SplitMix32, [according to VT CodeInsights](https://www.virustotal.com/gui/file/3a7f5fdf0716ffa57e0a32f1f9ff37ae07c7617040ce57aba93f232b57e081b7/detection). Tried to vibe-reverse it but didn’t finish.

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b5c06df3c6daeff2.png)

### Conclusion

This isn’t new behaviour. In fact, it’s something we’ve seen even before AMOS, (See: [Pureland](https://objective-see.org/blog/blog_0x77.html)) back in early 2023. It’s also not the only recent samples going for `Chrome Safe Storage`

-   Group-IB’s [ClickLock](https://www.group-ib.com/blog/clicklock-stealer-macos-malware/) forces the same Chrome Safe Storage prompt
-   Netskope documented a [ClickFix stealer](https://www.netskope.com/blog/macos-clickfix-lures-deploy-applescript-stealer-persistent-rat) that instead runs `security unlock-keychain -p` with the phished password

It’s interesting how some of the old techniques we’ve seen before come back because of the changes in controls.

### IOCs

```bash
# Sample
MD5     a6dd7a9332bed9225f0db4fe9453d4d1
SHA-256 3a7f5fdf0716ffa57e0a32f1f9ff37ae07c7617040ce57aba93f232b57e081b7

# Network (stage 1, from the binary)
okaloq[.]com / hxxps://okaloq[.]com/log      exfil panel (POST)
193.178.159[.]129                            stage-2 host
hxxp://193.178.159[.]129/web/bot             backdoor binary
hxxp://193.178.159[.]129/web/ledger.zip, /web/ledgerwallet.zip, /web/trezor.zip   trojanised wallet apps
HTTP headers: buildid: 7f877c932d9a462d9a01ba938231ec71 / username: 9j6tz0rkos

# Host (stage 1, from the binary)
/tmp/lksopo/, /tmp/lksopo.zip                staging (deleted after exfil)
/tmp/binaryexe                               stage-2 bot
~/.pwd ~/.phost ~/.bhost ~/.username ~/.botid
```

![Pepe Berba](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9f747bcb1dcb97dd.png)

\`
