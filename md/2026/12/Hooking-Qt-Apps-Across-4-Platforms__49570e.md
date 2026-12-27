---
title: Hooking Qt Apps Across 4 Platforms
source: https://noh.am/en/posts/hooking/
source_host: noh.am
clip_date: 2026-12-28T06:22:15+08:00
trace_id: 64c41415-4921-4b53-9908-c1862d12deac
content_hash: 026136e738d50336d4ef89cfab2c1908478c027e3f5f1069329821693676ef41
status: synced
tags: []
series: null
feed_source: Noham·iOS逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 44375244-d011-818b-a375-c8a7f1b30296
ioc: null
---

I own a [reMarkable Paper Pro](https://remarkable.com/products/remarkable-paper/pro). It’s a nice e-ink tablet for taking notes, but the cloud sync behind it, [reMarkable Connect](https://remarkable.com/shop/connect), costs 3.99€/month or 39.90€/year. I already run a server 24/7, so paying for storage I already have felt wrong. I also care about my data staying on infrastructure I control.

So I set up [rmfakecloud](https://github.com/ddvk/rmfakecloud) on my server and [rmfakecloud-proxy](https://github.com/ddvk/rmfakecloud-proxy) on the tablet. Documents started syncing fine, but I lost one of the main features of the cloud: the desktop and mobile apps.

Even if you get your documents out of the cloud, the file format doesn’t help. The `.rmdoc` files used by the tablet are proprietary, and opening them outside the reMarkable app is a pain. There are projects like [rmscene-39](https://github.com/RedTTG/rmscene-39) and [librm_lines](https://github.com/RedTTGMoss/librm_lines) that can parse those files and produce PDFs, but building that into a workflow is way more tedious than just using the native app.

The community workaround is to mess with DNS or `/etc/hosts` on every device to point reMarkable’s servers at your own. [Some people wrote about it](https://blog.scottlabs.io/2025/10/selfhosting-a-remarkable-cloud/), and there’s an [official guide](https://ddvk.github.io/rmfakecloud/remarkable/desktop-client/#manual-setup-hosts-file) for it. But editing DNS across your computer, phone, and especially iOS (where it’s a pain) gets old fast. I wanted to fix this once and for all in the apps themselves.

## The hooking idea

While looking for solutions I found [xovi-rmfakecloud](https://github.com/asivery/xovi-rmfakecloud), a tweak for the reMarkable tablet itself. Instead of editing hosts, it hooks into the running process. The tablet runs Linux, so [xovi](https://github.com/asivery/xovi) uses `LD_PRELOAD` -style injection to load custom code into the app.

Reading the [network hook](https://github.com/asivery/xovi-rmfakecloud/blob/main/src/networkaccess-part.cpp) and the [websocket hook](https://github.com/asivery/xovi-rmfakecloud/blob/main/src/websocket-part.cpp) showed me something useful: the reMarkable software stack is built on [Qt](https://www.qt.io/). The tablet firmware, the desktop app, and the mobile apps are all Qt applications. That means the networking code follows the same patterns everywhere.

Qt apps funnel their HTTP traffic through `QNetworkAccessManager::createRequest`, from the [`QtNetwork`](https://doc.qt.io/qt-6/qnetworkaccessmanager.html) library, and WebSocket connections through `QWebSocket::open` from the [`QtWebSockets`](https://doc.qt.io/qt-6/qwebsocket.html) library. If I could hook these two functions and rewrite the destination host, I could redirect all reMarkable cloud traffic to my server.

The hook logic is simple. Inside the hooked function, check if the outgoing request targets a known reMarkable domain. If it does, clone the request, swap the host and port for the configured ones (pointing to the self-hosted server), and call the original function with the modified request. If it’s not a reMarkable domain, pass it through untouched.

The domains to intercept ([source](https://github.com/asivery/xovi-rmfakecloud/blob/main/src/commons.cpp#L47)) are:

```
internal.cloud.remarkable.com
my.remarkable.com
ping.remarkable.com
eu.tectonic.remarkable.com
hwr-production-dot-remarkable-production.appspot.com
service-manager-production-dot-remarkable-production.appspot.com
local.appspot.com
backtrace-proxy.cloud.remarkable.engineering
dev.ping.remarkable.com
dev.tectonic.remarkable.com
dev.internal.cloud.remarkable.com
eu.internal.tctn.cloud.remarkable.com
webapp-prod.cloud.remarkable.engineering
```

## What “hooking” means at the OS level

The reMarkable app is my target here, but every platform below has a different loader, binary format, security model, and calling convention, so the actual hooking process ends up looking quite different even when the logic inside the hook is identical.

A hook always has two parts:

1.  Injection: getting your code loaded into the target process.
2.  Interception: making the target call your function instead of the original.

At the system level, interception usually boils down to one of a few techniques:

-   Inline hooking: overwrite the first instructions of the target function with a jump to your replacement. The overwritten instructions are copied into a small trampoline that jumps back to the rest of the original function, so your hook can still call the original. This is the most general technique: it works even on functions with no exported symbol, and it doesn’t depend on how the caller reaches the function. The catch is that it has to be reimplemented for each CPU architecture, since instruction lengths and relative-jump ranges differ. Tools like [tinyhook](https://github.com/Antibioticss/tinyhook), [MinHook](https://github.com/TsudaKageyu/minhook), [Dobby](https://github.com/jmpews/Dobby), [ShadowHook](https://github.com/bytedance/android-inline-hook), and Substrate’s [`MSHookFunction`](https://www.cydiasubstrate.com/api/c/MSHookFunction/) all do this.
-   Import/PLT hooking: instead of patching the function itself, patch the caller’s pointer to the function: the Windows Import Address Table or an ELF PLT/GOT entry. It’s simpler and less invasive, but only catches calls that go through that specific table entry, not direct or inlined calls.
-   Dynamic symbol interposition: change which symbol the dynamic linker resolves to your implementation (`LD_PRELOAD`, `DYLD_INSERT_LIBRARIES`, `DLL` export forwarding). This works only when the target resolves symbols dynamically in the first place.

Whichever mechanism you pick, two things always apply:

-   [`ASLR`](https://en.wikipedia.org/wiki/Address_space_layout_randomization) moves code around: Because of `ASLR`, you rarely know the runtime address in advance, so you have to resolve symbols at runtime or compute `runtime_address = module_base + offset`.
-   C++ ABI matters: The hook function must match the original’s calling convention and parameter types, and on Apple/Android/Windows the mangled symbol names differ (Itanium ABI vs MSVC). The easiest way to get this right is to compile against the same Qt headers and toolchain family the app was built with.

For each platform, you need a way in, a way to find the function, and a way to patch it.

## Hooking on macOS

### How code gets in

macOS uses the [`Mach-O`](https://developer.apple.com/library/archive/documentation/Performance/Conceptual/CodeFootprint/Articles/MachOOverview.html) binary format and the `dyld` dynamic linker. A `.app` bundle’s main executable lists its shared library dependencies as load commands (`LC_LOAD_DYLIB` entries), and `dyld` maps those images at launch, resolves symbols, and runs their initializers. App bundles usually keep third-party libraries in `Contents/Frameworks/` and refer to them through `@executable_path` or `@rpath`. Objective-C classes add a second runtime layer on top: the `ObjC` runtime discovers classes and calls `+load` when an image loads, which makes it a natural constructor for a dylib.

There are two practical ways to inject a dylib:

-   `DYLD_INSERT_LIBRARIES` works like `LD_PRELOAD` on Linux, but hard limits apply: injected libraries are ignored by protected system binaries and usually by hardened-runtime binaries with library validation enabled. To use it you need to [disable](https://developer.apple.com/documentation/security/disabling-and-enabling-system-integrity-protection) System Integrity Protection (SIP). It’s handy for testing your own app, not for a signed App Store app.
-   Add an `LC_LOAD_DYLIB` load command to the `Mach-O` header with a tool like [`optool`](https://github.com/alexzielenski/optool). This works on any locally installed binary, but editing the header invalidates the code signature, so you have to strip the old signature and re-sign.

Code signing is the important macOS constraint here. Every part of the bundle is covered by the signature; if the binary changes, the OS refuses to launch it. App Store apps also carry entitlements such as the sandbox and App Store receipt. After patching, the workflow is:

```bash
$ ./optool install -c load \
    -p @executable_path/../Resources/Hook.dylib \
    -t App.app/Contents/MacOS/App
$ codesign --remove-signature App.app/Contents/MacOS/App
$ codesign -f -s - --timestamp=none --all-architectures \
    App.app/Contents/MacOS/App
$ rm -rf App.app/Contents/_MASReceipt
```

A single `Mach-O` file can be a universal binary (fat binary) containing both `x86_64` and `arm64` slices, which is why `--all-architectures` matters: each slice needs its own valid signature. Re-signing ad-hoc has consequences: the original entitlements are gone, so a sandboxed app starts using non-sandboxed paths, and a fresh signature means you’ll need to re-clear quarantine attributes with `xattr -cr`.

### Finding and patching the function

Because `.app` bundles ship Qt as frameworks under `Contents/Frameworks/`, the Qt code is loaded dynamically and its symbols are exported. Unlike the main executable, a shared library has to keep its exported symbols so other images can link against it; that’s what makes macOS relatively painless.

At runtime you can enumerate loaded images with `_dyld_image_count()` / `_dyld_get_image_name()`, find the image by basename (`QtNetwork`), and resolve the mangled C++ symbol. `dlsym` works, or a hooking library can parse the `Mach-O` symbol/export tables itself:

```objc
+ (int)indexForImageWithName:(NSString *)imageName {
    uint32_t imageCount = _dyld_image_count();
    for (uint32_t i = 0; i < imageCount; i++) {
        const char* currentImageName = _dyld_get_image_name(i);
        NSString *currentImageNameString = [NSString stringWithUTF8String:currentImageName];
        
        if ([currentImageNameString.lastPathComponent isEqualToString:imageName]) {
            return i;
        }
    }
    
    return -1;
}
```

> Source: [NohamR/RMHook/src/utils/MemoryUtils.m#L9](https://github.com/NohamR/RMHook/blob/85daf2902a5db5572af4cfe68125fbf9113f6374/src/utils/MemoryUtils.m#L9)

For functions in the main executable that aren’t exported, you can still hardcode an offset from IDA and add the image’s `ASLR` slide, available from `_dyld_get_image_vmaddr_slide(imageIndex)`. This is the same offset-based technique iOS needs everywhere, but on macOS the shared frameworks usually save you from it.

The actual patch is an inline hook: [`tinyhook`](https://github.com/Antibioticss/tinyhook) overwrites the prologue with a branch to your function and hands you back a trampoline for the original. Since the dylib is Objective-C++, you get `Foundation` and `AppKit` for configuration, logging, and UI tricks, plus direct C++ access to the Qt types (`QNetworkRequest`, `QUrl`, `QString`) by compiling against Qt’s macOS headers:

```objc
int imageIndex = [self indexForImageWithName:imageName];
void *symbolAddress = symtbl_solve(imageIndex, symbolName.UTF8String);
if (!symbolAddress) {
    symbolAddress = symexp_solve(imageIndex, symbolName.UTF8String);
}
tiny_hook(symbolAddress, hookFunction, originalFunction);
```

> Source: [NohamR/RMHook/src/utils/MemoryUtils.m#L61](https://github.com/NohamR/RMHook/blob/85daf2902a5db5572af4cfe68125fbf9113f6374/src/utils/MemoryUtils.m#L61)

The hook body needs the same Qt headers too. The hooked function’s signature has to match the original exactly, and it needs to call real `QUrl` / `QNetworkRequest` methods to clone the request and rewrite the host and port. On Apple platforms those C++ symbols use the Itanium ABI, so the mangled name is stable across app updates as long as Qt’s ABI doesn’t change.

On reMarkable, the app fits this model well: Qt lives in the frameworks, so the project is just an Objective-C++ dylib that hooks `QNetworkAccessManager::createRequest` and `QWebSocket::open` by symbol name. App updates mostly don’t break anything because the exported Qt symbols are still there.

## Hooking on Windows

### How code gets in

Windows uses the [PE/COFF format](https://en.wikipedia.org/wiki/Portable_Executable) for `.exe` and `.dll` files. A `PE` file’s import directory lists the DLLs and functions it needs; the Windows loader maps those DLLs and fills the executable’s `Import Address Table` (`IAT`) with their addresses. DLLs expose functions through an export table, which can export by name, by ordinal, or via forwarder strings that point to another DLL.

There’s no `dyld` and no `LD_PRELOAD`. The usual ways to inject code are:

-   `DLL` proxying / side-loading: replace a `DLL` the target imports with your own `DLL` of the same name. The loader loads it automatically as a dependency. To avoid breaking the app, the proxy must export every function the original exported, forwarding each one to the real `DLL` (which you rename and load yourself). Since the proxy is a normal dependency, the app doesn’t need to be modified or re-signed.
-   Remote-thread injection: open the target process, allocate memory, write a `DLL` path, and call `LoadLibrary` in a new thread.
-   `IAT` patching: overwrite a function pointer in the target’s import table, often done from a debugger or a tiny loader.

`DLL` proxying works because of how the Windows loader searches for a DLL. When a `PE` file imports a `DLL` by name, without a full path, the loader looks for it in a fixed order. With the default safe `DLL` search mode on modern Windows, that order is:

1.  The directory containing the application’s executable (for example `C:\Program Files\App\`).
2.  The system directory (`C:\Windows\System32`).
3.  The 16-bit system directory (`C:\Windows\System`, kept for legacy compatibility).
4.  The Windows directory (`C:\Windows`).
5.  The current working directory.
6.  Each directory listed in the `PATH` environment variable.

For example, if an app in `C:\Program Files\reMarkable\` imports `WinSparkle.dll`, the install directory looks like this after proxying:

```
C:\Program Files\reMarkable\
├── reMarkable.exe
├── WinSparkle.dll        <- our proxy DLL
└── WinSparkle_orig.dll   <- the original DLL, renamed
```

When `reMarkable.exe` starts, the loader sees the import for `WinSparkle.dll`, checks `C:\Program Files\reMarkable\` first, and loads the proxy without needing a modified executable, a registry key, or a change to `PATH`. The proxy’s `DllMain` then loads `WinSparkle_orig.dll` explicitly and resolves the original exports. Loading it under the original name would just return the already-loaded proxy, since the loader matches a module by basename once it’s in memory, which is why the original has to be renamed.

To see which DLLs a binary actually imports, I used [`CFF Explorer`](https://ntcore.com/explorer-suite/), part of the [Explorer Suite](https://ntcore.com/explorer-suite/). It’s a `PE` viewer/editor: open the executable, expand the `Import Directory` in the left tree, and you get the full list of imported DLLs along with their import counts, `OFT` s, and `IAT` entries. Opening a DLL’s `Export Directory` the same way shows what your proxy has to forward. For reMarkable’s Windows app, the import table looks like this:

![CFF Explorer showing the Import Directory of reMarkable.exe, including WinSparkle.dll](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/247ccaab1c418642.png)

![CFF Explorer showing the Import Directory of reMarkable.exe, including WinSparkle.dll](https://noh.am/en/posts/hooking/imports_hu_cb5690dd006ccf25.webp "CFF Explorer showing the Import Directory of reMarkable.exe, including WinSparkle.dll")

CFF Explorer showing the Import Directory of reMarkable.exe, including WinSparkle.dll

For the `WinSparkle.dll`, the export table looks like this:

![CFF Explorer showing the Export Directory of WinSparkle.dll, including 31 exported functions](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/22bad19a0eac6102.png)

![CFF Explorer showing the Export Directory of WinSparkle.dll, including 31 exported functions](https://noh.am/en/posts/hooking/exports_hu_46367a84b24ffb96.webp "CFF Explorer showing the Export Directory of WinSparkle.dll, including 31 exported functions")

CFF Explorer showing the Export Directory of WinSparkle.dll, including 31 exported functions

In this view `WinSparkle.dll` shows up with 12 imported functions, which tells you the proxy needs to forward those exports. The other rows (`Qt6Core.dll`, `Qt6Network.dll`, `Qt6WebSockets.dll`, the MSVC runtime, and so on) are the rest of the app’s dependencies. The same kind of inspection is how you choose a good proxy target in the first place.

`DLL` proxying is attractive because it’s self-contained: install the files on disk, and the next launch is hooked. But there’s a subtle constraint: every export must be forwarded. If the proxy is missing an export the app imports, the loader fails before your hook code even runs. Generating the proxy from the original DLL’s export table (tools like [dll-proxy-generator](https://github.com/maluramichael/dll-proxy-generator) produce `.def`, `.cpp`, and `.asm` files) gives each export a matching stub:

```asm
FORWARD_EXPORT fakeName, targetName
EXTERN targetName:QWORD
PUBLIC fakeName
fakeName PROC
    jmp QWORD PTR [targetName]
fakeName ENDP
ENDM
```

> Source: [NohamR/RMHook-Win/rm-proxy/WinSparkle.asm](https://github.com/NohamR/RMHook-Win/blob/main/rm-proxy/WinSparkle.asm)

The `.def` file exposes `fakeName` under the original’s exported name, and `DllMain` loads the real `DLL` (`LoadLibrary("Original_orig.dll")`) and resolves all `targetName` pointers with `GetProcAddress`. An alternative to stubs is a `PE` export forwarder, where the export table itself says “this function lives in `other.dll` ”. The assembly trampoline approach is easy to generate and works across compilers.

`DllMain` runs with reason `DLL_PROCESS_ATTACH` when the proxy is loaded, which is where the hook installer goes:

```cpp
BOOL APIENTRY DllMain(HMODULE hModule, DWORD reason, LPVOID reserved) {
    if (reason == DLL_PROCESS_ATTACH) {
        DisableThreadLibraryCalls(hModule);
        originalDLL = LoadLibrary("Original_orig.dll");
        LoadForwardedExports();
        InstallHooks();
    }
    return TRUE;
}
```

> Source: [NohamR/RMHook-Win/rm-proxy/main.cpp](https://github.com/NohamR/RMHook-Win/blob/main/rm-proxy/main.cpp#L10)

Two Windows-specific details can cause trouble here. First, `DllMain` executes under the loader lock, so initialisation there has to be careful, since doing anything that waits on other loader work can deadlock. Second, Windows may load Qt DLLs lazily or later than your proxy, so `GetModuleHandle("Qt6Network.dll")` can return `NULL` during `DLL_PROCESS_ATTACH`. A common workaround is to poll for the module (or queue the hook installation on another thread) rather than assuming the target is already mapped.

Not every `DLL` makes a good proxy target. It has to be a `DLL` the app actually imports at load time, its architecture (x86 vs x64) has to match the executable, and all of its exports have to be forwarded accurately. Some DLLs are popular choices because almost every Windows process loads them or because they have a small, stable export table:

-   Graphics: `dxgi.dll`, `d3d9.dll`, `d3d11.dll`, `d3d12.dll` used by ReShade, ENB, and other graphics mods or overlays.
-   Input and audio: `dinput8.dll`, `xinput1_3.dll`, `xinput1_4.dll`, `dsound.dll`, `winmm.dll` classic mod loaders and input wrappers.
-   Utility and networking: `version.dll`, `winhttp.dll`, `wininet.dll`, `ws2_32.dll`; `version.dll` is a common general-purpose proxy because it exports only a handful of functions, while networking DLLs are used to intercept or redirect traffic.
-   Application-specific: `steam_api.dll` / `steam_api64.dll` for Steam emulators and wrappers, updater DLLs such as `WinSparkle.dll`, or whatever third-party runtime the app ships.

For example, reMarkable’s Windows build previously proxied `paho-mqtt3as.dll` before later versions moved to `WinSparkle.dll`.

### Finding and patching the function

Once the Qt DLLs are loaded, finding the target is a `GetModuleHandle` + `GetProcAddress` pair. MSVC mangles C++ symbols differently from the Itanium ABI. The name encodes return type, calling convention, parameter types, and class in a `?...@@...` format:

```cpp
void *createRequest = (void *)GetProcAddress(qtNetwork,
    "?createRequest@QNetworkAccessManager@@MEAAPEAVQNetworkReply@@W4Operation@1@AEBVQNetworkRequest@@PEAVQIODevice@@@Z");
```

> Source: [NohamR/RMHook-Win/rm-proxy/hook.cpp](https://github.com/NohamR/RMHook-Win/blob/main/rm-proxy/hook.cpp#L452)

Hooking is again an inline detour, this time with [MinHook](https://github.com/TsudaKageyu/minhook). `MH_CreateHook` writes the jump and builds the trampoline, and `MH_EnableHook` activates it (MinHook briefly suspends other threads while patching so nobody executes half-modified code):

```cpp
MH_Initialize();
MH_CreateHook(createRequest, &hookedCreateRequest, (void **)&originalCreateRequest);
MH_EnableHook(MH_ALL_HOOKS);
```

On reMarkable’s Windows build, the current proxy replaces `WinSparkle.dll` (the auto-updater), which is imported across app versions; older builds proxied `paho-mqtt3as.dll` for MQTT, until that `DLL` disappeared from the installer. The proxy forwards all the original exports, then installs MinHook hooks on `Qt6Network.dll` and `Qt6WebSockets.dll` from `DllMain`, polling until those DLLs show up.

## Hooking on iOS

### How code gets in

iOS shares `Mach-O` and `dyld` with macOS, but the security model is much stricter. Every executable and library must be signed and validated by the kernel; App Store binaries are additionally encrypted with FairPlay. There is no user-approved `DYLD_INSERT_LIBRARIES` path, no writable app bundle to drop a library into, and the sandbox is mandatory.

That leaves two realistic routes:

-   Jailbroken devices: a tweak injection framework ([Cydia Substrate](https://www.cydiasubstrate.com/), [libhooker](https://libhooker.com/docs/index.html), [ElleKit](https://github.com/tealbathingsuit/ellekit)) loads dynamic libraries into selected apps at launch. A tweak is packaged as a `.deb` containing a dylib plus a filter plist that lists the bundle identifiers it should be injected into. On modern rootless jailbreaks everything lives under `/var/jb`. [Theos](https://theos.dev/) is the usual build system: it compiles the tweak, runs the Logos preprocessor over Objective-C++ files, and packages the result.
-   Non-jailbroken devices: patch the IPA so the app itself loads the dylib, then sideload it. The same `LC_LOAD_DYLIB` technique from macOS applies, except the resulting binary must be signed with a certificate the device trusts. Tools like [Cyan](https://github.com/asdfzxcvbn/cyan) automate the IPA patching and injection, and [AltStore](https://github.com/altstoreio/AltStore), [Sideloadly](https://sideloadly.io/), [SideStore](https://github.com/SideStore/SideStore) or [TrollStore](https://github.com/opa334/TrollStore) handle installation.

The important architectural difference is that a tweak dylib is just another image loaded into the app’s address space. Once it’s there, the hooking primitives look familiar; and the hard part is finding the addresses.

### Finding the function without symbols

On desktop, Qt is a set of shared frameworks with an export table. In the iOS app, Qt is statically linked into the app’s main executable. There is no `libQt6Network.dylib` to `dlopen` and no exported `QNetworkAccessManager::createRequest` to look up. Worse, release builds are stripped: function names and the symbol table are gone, so even `dlsym` on the main executable has nothing to offer.

So the target has to be located statically, in a disassembler. The usual workflow:

1.  Open the app binary in IDA or Ghidra (you’ll also need to decrypt the App Store binary first if it’s FairPlay-encrypted).
2.  Find the function by its behaviour rather than its name: search for strings it references or nearby RTTI/vtable data, then follow cross-references. For Qt networking, strings like `"local+http"`, `"https"`, `"unix"`, `"data"`, `"qrc"`, and `"Invalid URL."` narrow things down, and the `QNetworkAccessManager` vtable points at `createRequest`.
3.  Note the function’s address as shown by the disassembler, relative to the default image base (`0x100000000` on arm64 iOS).
4.  Repeat for every app version you care about.

At runtime you find the main executable’s actual load address and add the difference. That difference is the `ASLR` slide; the executable’s `__TEXT` section starts at a randomized page-aligned base each launch, but internal offsets stay the same:

```objc
// Tweak.xm
#define TARGET_MODULE "AppBinary"
#define IDA_BASE      0x100000000

#if V3_25_0
#define Target_createRequest 0x1017FB9F4
#define Target_open          0x100526A18
#elif V3_27_1
#define Target_createRequest 0x10192472C
#define Target_open          0x100564A24
#endif

static uintptr_t findModuleBase(const char *name) {
    for (uint32_t i = 0; i < _dyld_image_count(); i++) {
        if (strstr(_dyld_get_image_name(i), name))
            return (uintptr_t)_dyld_get_image_header(i);
    }
    return 0;
}

%ctor {
    uintptr_t base = findModuleBase(TARGET_MODULE);
    MSHookFunction((void *)(base + (Target_createRequest - IDA_BASE)),
        (void *)hooked_createRequest,
        (void **)&original_createRequest);
    MSHookFunction((void *)(base + (Target_open - IDA_BASE)),
        (void *)hooked_open,
        (void **)&original_open);
}
```

> Source: [NohamR/RMHook-iOS/src/Tweak.xm](https://github.com/NohamR/RMHook-iOS/blob/main/src/Tweak.xm)

`%ctor` is Logos syntax for a constructor that runs when the tweak dylib loads. `MSHookFunction` is Substrate’s inline hooking API (also provided by libhooker/ElleKit): it patches the first instructions at the address, relocates them into a trampoline, and returns the original pointer.

Because the target is inside the main executable, there’s no dynamic linking boundary to patch around and no stable symbol name. The C++ code must still be called with the correct ABI, which is why the tweak compiles against Qt for iOS headers installed with `aqtinstall`:

```
$ aqt install-qt mac ios 6.8.2 -m qtwebsockets --outputdir ~/Qt
```

On reMarkable’s iOS app, this is the entire story: offsets for `QNetworkAccessManager::createRequest` and `QWebSocket::open` are kept in tables keyed by app version and rebased at load. Each new app release can shift the binary, so the offset table has to be updated and the tweak rebuilt. iOS is the hardest platform here because of that maintenance burden. The hook logic itself is the easy part.

## Hooking on Android

### How the app is built and loaded

An Android app is an `APK`, which is a `ZIP` archive containing `AndroidManifest.xml`, resources, `DEX` files (Dalvik bytecode compiled from Java/Kotlin and run by `ART`), and optional native libraries under `lib/<abi>/`. Modern apps are commonly distributed as split `APK` s: a base `APK` plus config splits selected per device, such as `split_config.arm64_v8a.apk` for native libraries and `split_config.xxhdpi.apk` for resources. The Android package manager checks the signature of the installed `APK` s; modifying any file means re-signing, and installing an `APK` signed with a different key requires uninstalling the existing app first.

You can hook two layers on Android:

-   Java/Kotlin code, running on `ART`. Hooking at this level needs Xposed/LSPosed or a custom class loader, since the bytecode is managed code.
-   Native C/C++ code, compiled into `ELF` shared objects (`.so`) and loaded into the process with the standard Linux dynamic linker. Qt on Android lives here: `libQt6Network_arm64-v8a.so`, `libQt6Core_arm64-v8a.so`, and so on, linked as normal shared libraries.

For a native hook, you need a way to make the app load your `.so`. The usual method is to edit the app’s `DEX` so that some Java code calls `System.loadLibrary("hook")` early in startup. `System.loadLibrary` loads a library from the `APK` ’s native library directory, so you also drop your `.so` file into the `arm64` split. On rooted or modded devices there are alternatives (Zygisk modules, Frida, or `LD_PRELOAD` -based injection), but repackaging the `APK` works without root.

### Finding and patching the function

Because Qt is shipped as ordinary `ELF` shared objects with exported symbols, Android is conceptually close to macOS: no offsets needed, just `dlopen` + `dlsym`. The library names carry the ABI suffix:

```cpp
static const char *kLibQtNetwork = "libQt6Network_arm64-v8a.so";

void *address = resolve_qt_symbol(kLibQtNetwork,
    "_ZN21QNetworkAccessManager13createRequestENS_9OperationERK15QNetworkRequestP9QIODevice");
// resolve_qt_symbol() = dlopen(lib, RTLD_NOW) + dlsym(handle, symbol)
```

> Source: [NohamR/RMHook-Android/src/rmhook.cpp](https://github.com/NohamR/RMHook-Android/blob/main/src/rmhook.cpp)

The mangled name is the same Itanium ABI name as on macOS/iOS, and compiling with the Android NDK + matching Qt for Android headers gives you the real `QNetworkRequest` and `QUrl` types. The entry point for the native library is `JNI_OnLoad(JavaVM *vm, void *reserved)`, which `ART` calls after loading the library and running its constructors. That’s a better place to install hooks than a plain constructor: `JNI_OnLoad` receives the Java VM, so the library can call back into Java via `JNI` (for example to read the app’s `SharedPreferences`) and can start a thread for hook installation without fighting C++ static initialisation order.

For the actual patch, the project uses [ShadowHook](https://github.com/bytedance/android-inline-hook), which handles the architecture-specific parts, such as changing page permissions, allocating a trampoline within branch range, and relocating the overwritten instructions:

```cpp
shadowhook_init(SHADOWHOOK_MODE_UNIQUE, false);
shadowhook_hook_sym_addr(address, replacement, (void **)&original);
```

The two main `ELF` techniques are inline hooking and `PLT` / `GOT` hooking. In an `ELF` binary, a call to an imported function usually goes through a `PLT` stub in the caller’s module, which jumps through an address stored in the `GOT`; the linker fills the `GOT` at load time. Patching a `GOT` slot redirects every call from that module without touching the target’s code, but only calls that go through that table are affected. Inline patching modifies the function prologue itself, so any caller is intercepted, regardless of how it reached the function.

Finally, the APK repackaging itself:

```bash
apktool d -r base.apk -o base_unpacked
# inject System.loadLibrary("rmhook") into MainActivity.<clinit>
apktool b base_unpacked -o base_patched.apk
# add librmhook.so to lib/arm64-v8a/ inside the arm64 split
zipalign -p -f 4 base_patched.apk base_aligned.apk
apksigner sign --ks debug.keystore --out base_signed.apk base_aligned.apk
```

`apktool` disassembles the `DEX` into `smali`, a human-readable representation of Dalvik bytecode; injecting the library load is just adding two instructions to a static initializer (`const-string v0, "rmhook"` followed by `invoke-static {v0}, Ljava/lang/System;->loadLibrary(Ljava/lang/String;)V`). The native `.so` files must be stored uncompressed and page-aligned (`zipalign -p 4`) so Android can map them directly from the `APK`, and every split must be signed with the same key and installed together with `adb install-multiple`. On reMarkable’s Android app, this four-step cycle is what turns the unmodified store `APK` into a patched set of splits that loads the hook library when the app starts.

## Putting it together

All four projects live under [github.com/NohamR](https://github.com/NohamR):

| Platform | Repo | How code gets in | How the target is found | Hook mechanism |
| --- | --- | --- | --- | --- |
| macOS | [RMHook](https://github.com/NohamR/RMHook) | `LC_LOAD_DYLIB` + ad-hoc re-sign | exported symbols in Qt frameworks | [tinyhook](https://github.com/Antibioticss/tinyhook) inline trampoline |
| Windows | [RMHook-Win](https://github.com/NohamR/RMHook-Win) | `DLL` proxy replacing an imported `DLL` | `GetProcAddress` with MSVC-mangled names | [MinHook](https://github.com/TsudaKageyu/MinHook) inline hook |
| iOS | [RMHook-iOS](https://github.com/NohamR/RMHook-iOS) | Theos tweak (`.deb`) or patched IPA | hardcoded IDA offsets + `ASLR` slide | `MSHookFunction` ([Substrate](https://www.cydiasubstrate.com/)) |
| Android | [RMHook-Android](https://github.com/NohamR/RMHook-Android) | repackaged APK + `System.loadLibrary` | `dlopen` / `dlsym` on exported symbols | [ShadowHook](https://github.com/bytedance/android-inline-hook) inline hook |

The hook body is the same everywhere: check the destination host, rewrite it, and call the original function. What changes per platform is how the loader lets you in, how you find the function’s address, and how you redirect the CPU to your code.

The difficulty mostly depends on how much the loader gives you for free:

-   macOS and Android are the easiest. Both load third-party libraries dynamically with an export table, so `dlopen` / `dlsym` -style or `dyld` symbol lookup works and the hooks survive app updates as long as the Qt symbols and ABI stay put. macOS has the extra hurdle of code signing and re-signing an app bundle; Android has the extra hurdle of repackaging and re-signing an APK.
-   Windows sits in between. Qt DLLs export their symbols and `GetProcAddress` works, but passive injection requires proxying an imported `DLL` and faithfully forwarding all of its exports, plus dealing with lazy loading and loader-lock timing.
-   iOS is the hardest. The app is signed, sandboxed, and statically linked against Qt, and the binary is stripped, so there’s no symbol to resolve. You only have a hardcoded offset and an `ASLR` slide, and you have to find the offset again in a disassembler after every app update.

That’s it! I hope this post helps you to understand better how hooking works on different platforms, and how to intercept any function in a closed-source app:p
