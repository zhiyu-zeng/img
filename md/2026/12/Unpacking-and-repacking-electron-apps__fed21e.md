---
title: Unpacking and repacking electron apps
source: https://noh.am/en/posts/unpacking-and-repacking-electron-apps/
source_host: noh.am
clip_date: 2026-12-11T10:46:25+08:00
trace_id: 229795a0-76cc-4e3d-b6b7-879d61aadb43
content_hash: 248e46fdf62b948c81fcc941f4da3482ffa39d5536bb5da2718455bb4e363465
status: synced
tags: []
series: null
feed_source: Noham·iOS逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43375244-d011-819d-a0ff-c5af604d77ff
ioc:
  cves:
    - CVE-2023-44402
    - CVE-2024-46992
    - CVE-2025-55305
  cwes: []
  hashes:
    - 21378a34c05cba766f2b87b851626e964ffe6c7ff8590bffc8543863d670c8aa
    - ec96f212196f42e4f5261ad3deb01004f27c81bc53e4bd602ddaf2c5e427d795
  domains: []
  tools: []
  techniques: []
---

> Disclaimer: This article is for educational and research purposes only. Modifying commercial software may violate licenses or laws. Use these techniques responsibly, the goal here is to understand how Electron apps are built, debug issues, or customize behavior in a safe context.

I’ve been diving into Electron app reverse engineering lately, and I’m honestly surprised by how straightforward the process is. While most Electron apps are essentially glorified web frontends making API calls (with critical logic enforced server-side), there’s still plenty of value in cracking them open. Whether you’re trying to bypass license checks, modify UI behavior, or just satisfying curiosity, unpacking Electron apps is surprisingly accessible.

## Locating the ASAR archive

On Windows, resources usually live in:

```
C:\Users\\<user>\\AppData\\Local\\<app>\\resources\\
```

On macOS, they’re inside the app bundle:

```
<App>.app/Contents/Resources/
```

Some apps also declare integrity checks in their Info.plist. On macOS, you can inspect them with `PlistBuddy`:

```bash
/usr/libexec/PlistBuddy -c "Print :ElectronAsarIntegrity" Termius.app/Contents/Info.plist
```

```
Dict {
    Resources/app.asar = Dict {
        hash = 21378a34c05cba766f2b87b851626e964ffe6c7ff8590bffc8543863d670c8aa
        algorithm = SHA256
    }
}
```

Not all apps include this, some skip `Info.plist` integrity data and rely only on runtime checks.

## Extracting ASAR files

The heart of any Electron app is the `.asar` file - [Atom Shell Archive](https://github.com/electron/asar) format that bundles all the JavaScript, HTML, CSS, and assets into a single archive. Think of it as a specialized ZIP file optimized for Electron. Extraction is simple with the `asar` CLI:

```bash
# Install globally if you haven't already
npm install -g asar

# Extract everything
asar extract app.asar ./extracted_app

# Or grab specific files
asar extract-file app.asar main.js
```

I prefer using `npx` to avoid global installs cluttering my system:

```bash
npx asar extract app.asar ./extracted_app
```

Alternative: use [`Azar7z`](https://www.tc4shell.com/en/7zip/asar/) with `7-Zip` if you prefer GUI tools. Python users might also like [`asar-tools`](https://pypi.org/project/asar-tools/).

Once unpacked, you’ll see a familiar web-app structure with minified JavaScript, HTML templates, and assets. The entry point is often `main.js` or `index.js`.

## Making sense of minified code

The extracted JavaScript is usually minified and obfuscated. A quick [prettify](https://github.com/prettier/prettier) step makes it much more readable:

```bash
npx prettier --write extracted_app/main.js
```

After prettifying, you can actually understand what the app is doing. I often find interesting API endpoints, authentication logic, or even hardcoded secrets that developers thought were “hidden” in the binary.

## Debugging the app

There are two types of debugging.

### Remote Debugging

Start the Electron application from the command line with the parameter `--remote-debugging-port=xxxx` to open the remote debugging port. Then, attach it to Chrome via the `chrome://inspect/` page.

### Opening DevTools in Code

To open the console in Electron, you must use `BrowserWindow` to open it:

```javascript
BrowserWindow().webContents.openDevTools()
```

Perform a global search for `BrowserWindow(` to find the code for creating the window. Locate it and add the following line after creating the BrowserWindow:

```javascript
// ... existing code ...
(this.browserWindow = new q.BrowserWindow(p)),
PE.enable(this.browserWindow.webContents),
// Add: this.browserWindow.webContents.openDevTools(),
(this.id = this.browserWindow.id),
// ... rest of the code ...
```

## Repacking the ASAR archive

Once you’ve made your modifications, you can minify (here using [`terser`](https://github.com/terser/terser)) the code again if you want to maintain the original file sizes:

```bash
npx terser extracted_app/main.js -o extracted_app/main.js --compress --mangle
```

And then you can repack the ASAR archive:

```bash
asar pack extracted_app app.asar
```

For apps with native modules, I sometimes need to leave certain files unpacked:

```bash
asar pack extracted_app app.asar --unpack "*.node"
```

This creates both `app.asar` and `app.asar.unpacked` directory containing the native binaries.

## Handling integrity checks part 1

This is where things get tricky. Modern Electron apps often implement [integrity checks](https://www.electronjs.org/docs/latest/tutorial/asar-integrity) to prevent exactly what we’re doing. When I try to repack and run a modified app. If you run a modified app and see:

```
[40181:0824/143525.740030:FATAL:asar_util.cc(164)] Integrity check failed for asar archive (21378a34c05cba766f2b87b851626e964ffe6c7ff8590bffc8543863d670c8aa vs ec96f212196f42e4f5261ad3deb01004f27c81bc53e4bd602ddaf2c5e427d795)
zsh: trace trap  Termius.app/Contents/MacOS/Termius
```

That means the archive’s hash doesn’t match. The simplest fix: update the `Info.plist` with the new hash:

The good news? Electron helpfully tells us exactly what the new hash should be. I can update the `Info.plist` file with the correct hash:

```bash
/usr/libexec/PlistBuddy -c "Set :ElectronAsarIntegrity:Resources/app.asar:hash ec96f212196f42e4f5261ad3deb01004f27c81bc53e4bd602ddaf2c5e427d795" Termius.app/Contents/Info.plist
```

You can also calculate the hash yourself. Electron hashes only the ASAR header, not the full file:

```javascript
const fs = require('fs');
const asar = require('@electron/asar');
const crypto = require('crypto');

function calculateAsarHash(filePath) {
    console.log(`[+] Calculating hash for ${filePath}`);
    try {
        const rawHeader = asar.getRawHeader(filePath);
        const hash = crypto.createHash('sha256')
            .update(rawHeader.headerString)
            .digest('hex');
        console.log(`[+] New ASAR hash: ${hash}`);
        return hash;
    } catch (error) {
        console.error(`[!] Error: ${error.message}`);
        return null;
    }
}

// Usage
const newHash = calculateAsarHash('./app.asar');
```

Note: some apps also implement runtime integrity checks in JavaScript code. In such cases, patching `Info.plist` isn’t enough, you’ll need to inspect the verification logic in the unpacked source.

## Handling integrity checks part 2

The Electron project provides the tool [Fuses](https://www.electronjs.org/docs/latest/tutorial/fuses) to enforce integrity checking on executable script components.

> For a subset of Electron functionality it makes sense to disable certain features for an entire application. Fuses are the solution to this problem, at a high level they are “magic bits” in the Electron binary that can be flipped when packaging your Electron app to enable / disable certain features / restrictions. Source: [Electron Documentation](https://www.electronjs.org/docs/latest/tutorial/fuses)

These fuses are not on by default, and must be explicitly enabled by the developer.

Here are two exemples bellow:

```bash
npx @electron/fuses read --app /Applications/Notion.app/Contents/MacOS/Notion
Analyzing app: Notion
Fuse Version: v1
  RunAsNode is Disabled
  EnableCookieEncryption is Enabled
  EnableNodeOptionsEnvironmentVariable is Disabled
  EnableNodeCliInspectArguments is Disabled
  EnableEmbeddedAsarIntegrityValidation is Enabled
  OnlyLoadAppFromAsar is Enabled
  LoadBrowserProcessSpecificV8Snapshot is Disabled
  GrantFileProtocolExtraPrivileges is Enabled
```

```bash
npx @electron/fuses read --app /Applications/Termius.app/Contents/MacOS/Termius
Analyzing app: Termius
Fuse Version: v1
  RunAsNode is Enabled
  EnableCookieEncryption is Disabled
  EnableNodeOptionsEnvironmentVariable is Enabled
  EnableNodeCliInspectArguments is Enabled
  EnableEmbeddedAsarIntegrityValidation is Disabled
  OnlyLoadAppFromAsar is Disabled
  LoadBrowserProcessSpecificV8Snapshot is Disabled
```

Let’s take a closer look at the ASAR-related fuses:

-   `EnableEmbeddedAsarIntegrityValidation`: Electron enforces integrity checks (hash/signature) on files loaded from within `app.asar`.
-   `OnlyLoadAppFromAsar`: Electron restricts loading application files exclusively from the `.asar` archive, preventing execution of unpacked JavaScript files from disk.

With these settings, Notion applies stricter controls by requiring code to remain inside the `.asar` and enforcing integrity validation, while Termius is more permissive and allows running unpacked files.

Combined with OS-level code signing, these mechanisms help ensure the application executes only the code originally distributed by the developer.

If you want to read more about abuse of Electron applications without integrity checking, you can check MITRE ATT&CK technique entry [T1218.015](https://attack.mitre.org/techniques/T1218/015/). I also came across [Loki](https://github.com/boku7/Loki/) a “command and control (C2) framework written in Node.js, built to script-jack vulnerable Electron apps”

## V8 heap snapshot vulnerabilities

Some apps use V8 heap snapshots to speed up startup times. Here is how it works:

> The JavaScript specification includes a lot of built-in functionality, from math functions to a full-featured regular expression engine. Every newly-created V8 context has these functions available from the start. \[…\] Fortunately, V8 uses a shortcut to speed things up: just like thawing a frozen pizza for a quick dinner, we deserialize a previously-prepared snapshot directly into the heap to get an initialized context. On a regular desktop computer, this can bring the time to create a context from 40 ms down to less than 2 ms. On an average mobile phone, this could mean a difference between 270 ms and 10 ms. Source: [V8 Blog](https://v8.dev/blog/custom-startup-snapshots)

Electron apps, like other Chromium-based software, use V8 heap snapshots to accelerate startup by restoring pre-initialized JavaScript engine state. These snapshots are loaded into V8 isolates for main, preload, and renderer processes. Although heap snapshots aren’t directly executable, they can be manipulated to alter built-in JavaScript functions, potentially enabling code execution if an attacker finds a suitable gadget.

Historically, Electron’s integrity checks (`EnableEmbeddedAsarIntegrityValidation`, `OnlyLoadAppFromAsar`) overlooked heap snapshots, leaving them unprotected. Chromium itself also skips integrity validation for these files. This oversight means that if an app is installed in a user-writable location (like `%AppData%\Local` on Windows or `/Applications` on macOS), an attacker with write access can inject a backdoor via a tampered heap snapshot, bypassing OS code-signing and integrity checks.

This issue is tracked as [CVE-2025-55305](https://www.cve.org/CVERecord?id=CVE-2025-55305). For a practical demonstration and deeper technical details, see the Trail of Bits post: [Subverting Code Integrity Checks to Locally Backdoor Signal, 1Password, Slack, and More](https://blog.trailofbits.com/2025/09/03/subverting-code-integrity-checks-to-locally-backdoor-signal-1password-slack-and-more/).

## Other ASAR integrity vulnerabilities

Beyond the V8 heap snapshot issue, several other vulnerabilities have been discovered in Electron’s ASAR integrity validation system:

### CVE-2023-44402: ASAR Integrity bypass via filetype confusion

This vulnerability (CVSS 7.0 HIGH) affected Electron versions up to 27.0.0-alpha6 and allowed attackers to bypass ASAR integrity checks through filetype confusion. The issue specifically impacted macOS apps with the `embeddedAsarIntegrityValidation` and `onlyLoadAppFromAsar` fuses enabled.

The vulnerability exploited the way Electron validated file types when loading from the ASAR archive. An attacker with write access to the application’s `.app` bundle could craft malicious files that passed integrity checks but loaded unexpected content, effectively bypassing the protection these fuses were designed to provide. References:

-   [GitHub Security Advisory GHSA-7m48-wc93-9g85](https://github.com/electron/electron/security/advisories/GHSA-7m48-wc93-9g85)
-   [CVE Details](https://www.cve.org/CVERecord?id=CVE-2023-44402)

### CVE-2024-46992: ASAR Integrity bypass by modifying content

This more recent vulnerability (CVSS 7.8 HIGH) was discovered in Electron 30.0.0 and 31.0.0 beta versions, specifically affecting Windows systems. Unlike `CVE-2023-44402` which targeted macOS, this bypass worked by directly modifying ASAR content and exploiting improper validation of integrity check values.

Apps using `embeddedAsarIntegrityValidation` and `onlyLoadAppFromAsar` fuses on Windows were vulnerable to this attack. An attacker with filesystem write access could modify the ASAR archive’s content in a way that bypassed integrity validation, allowing arbitrary code execution despite the presence of protection mechanisms. References:

-   [GitHub Security Advisory GHSA-xw5q-g62x-2qjc](https://github.com/electron/electron/security/advisories/GHSA-xw5q-g62x-2qjc)
-   [CVE Details](https://www.cve.org/CVERecord?id=CVE-2024-46992)

Have fun:p
