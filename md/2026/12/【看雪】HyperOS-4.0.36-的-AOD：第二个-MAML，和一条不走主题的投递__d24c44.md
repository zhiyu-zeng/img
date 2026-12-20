---
title: 【看雪】HyperOS 4.0.36 的 AOD：第二个 MAML，和一条不走主题的投递
source: https://bbs.kanxue.com/thread-293953.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-20T14:29:09+08:00
trace_id: d72002cc-c6df-4a62-830b-82a80d87c6fa
content_hash: 053fa8ef81d7f73c5b8217d1425a873479a11b74d8314092de8a305646708a1d
status: synced
tags:
  - 看雪
  - Android逆向
  - 内核
series: null
feed_source: 看雪·Android安全
ai_summary: "**TL;DR：** 4.0.36 的 MAML 反射黑名单只覆盖 5 个 APK，未被覆盖的 com.miui.aod（system_app）可通过两条 Settings.Secure 记录投递恶意 MAML，并可经 /dev/xiaomi-touch 实现内核任意读写。"
ai_summary_style: key-points
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43c75244-d011-81d1-af85-d6774b267bd0
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> **TL;DR：** 4.0.36 的 MAML 反射黑名单只覆盖 5 个 APK，未被覆盖的 com.miui.aod（system_app）可通过两条 Settings.Secure 记录投递恶意 MAML，并可经 /dev/xiaomi-touch 实现内核任意读写。
> 
> - **黑名单覆盖范围：** 392 个 APK 中有 15 个带 MAML 解释器，其中只有 5 个（SystemUI、MIUIThemeManager、MiWallpaper、subscreencenter、MIUIPersonalAssistantPhoneOS4）有 4.0.36 的反射黑名单；AOD 与 MIUISystemUIPlugin 完全没有黑名单，其余 8 个 APK 的 MAML 不可控。
> - **权限域差异：** com.miui.aod 属于 system_app，而 SystemUI 属于 platform_app；`system_app_202604` 对权限为 0666 的 `/dev/xiaomi-touch` 有 open/ioctl/mmap 的 allow 许可，这正是 system_app 比 platform_app 多出的一档权限。
> - **投递链：** 写入 `aod_category_name=maml` 与 `maml={"theme_style_info":{"theme_dir_name":"../../../../../../sdcard/aodpoc"}}`；`getMamlFilePath` 只做字符串拼接、没有 `..` 过滤，再由 `FolderResourceLoader` 读取 `manifest.xml`，该配置会在下一次进入 doze 时重建样式并生效，而且不经过 ThemeManager，也不发送广播。
> - **Secure 的写入方式：** Shell.apk 声明了 WRITE_SECURE_SETTINGS，并与 android 使用同一签名；`SettingsProvider` 只轮询校验这一条权限，因此 `settings put secure` 可以直接写入。
> - **进入内核的入口：** `xiaomi_touch.ko` 的 mmap 直接调用 `remap_pfn_range`，pfn 没有边界校验、`vm_pgoff` 由用户 64 位可控，因此可映射任意 DRAM 页、改写内核 text 或 `cred`；类型 1、2、4 的 `base_phys` 由 probe 时的 kzalloc 缓冲填好。

> **机型：** Xiaomi 18 Pro Max（madrid）｜HyperOS 4.0.36，Android 17
> 
> **性质：** 静态分析（APK 反编译、AndroidManifest、SELinux 策略）。没有真机，文中没有实测结论。

* * *

## 0\. 一句话

> 上一份《从一张主题到内核任意读写》里，MAML 的代码执行段在 4.0.36 被 SystemUI 的反射黑名单挡住了；这篇给出另一个宿主 `com.miui.aod` （域是 **system_app**，黑名单没打到它），以及一条不用主题应用的投递：两行 `settings put secure` 加 `/sdcard` 上的一个 `manifest.xml` 。

* * *

## 1\. 口径

-   全部结论来自 4.0.36 固件（ `system` / `system_ext` / `product` / `vendor` 解包 + framework 的 smali）。
-   没有真机。写「成立」的地方指静态证据闭合，不指运行期观察过。
-   涉及行号的地方以解包出来的 smali 为准。

* * *

## 2\. 先补上篇的两个更正

上篇有两处要更正，都跟 4.0.36 的 SystemUI 有关：

-   4.0.36 的 `MiuiSystemUI.apk` （ `system_ext/priv-app` ）manifest 是 `sharedUserId="android.uid.systemui"` 、targetSdk 37。它的 uid 在 app 区间，不是 1000； `plat_seapp_contexts` 里没有它的具名规则，走 `user=_app` 那条，落到 **platform_app**。上篇写的「uid 1000 / system_app」是 2.0.6 的结论，4.0.36 不成立。
-   因此 4.0.36 里「MAML → system_app」这条本来是断的：SystemUI 现在是 **platform_app**，够不到只有 **system_app** 才碰得到的那些内核接口。上篇对应的 `/sys/powersave/limit_buf` 入口在 4.0.36 上也不成立（勘误里已说明），这篇不再接它；下面接的是 `xiaomi_touch.ko` 。

* * *

## 3\. 4.0.36 的 MAML 黑名单只打了一半

4.0.36 给 SystemUI 的 `BaseMethodCommand` 加了 4 个检查方法：

-   `isReflectionClassDenied(String)`
-   `isReflectionClassDenied(Class)`
-   `containsDeniedReflectionParamTypes()`
-   `isReflectionAccessDenied()`

外加两张表：

-   `DENIED_REFLECTION_CLASSES` （12 个）： `android.os.Process` 、 `android.app.ActivityThread` 、 `java.lang.Runtime` 、 `ProcessBuilder` 、 `Process` 、 `java.lang.System` 、 `Class` 、 `ClassLoader` 、 `Thread` 、 `dalvik.system.DexClassLoader` 、 `PathClassLoader` 、 `android.os.ServiceManager`
-   `DENIED_REFLECTION_PACKAGE_PREFIXES` （6 个）： `javax.crypto.`、 `sun.misc.`、 `java.lang.reflect.`、 `java.io.`、 `java.nio.file.`、 `java.net.`

黑名单能不能绕（比如 `android.system.Os.execv` 不在表里）上篇写过，这里不重复。这里看的是它覆盖了谁。

把 **392 个 APK 的 dex** 按 `BaseMethodCommand` 扫一遍，带 MAML 解释器的有 **15 个**。里面有 4.0.36 黑名单（ `DENIED_REFLECTION` ）的只有 **5 个**：

-   `MiuiSystemUI`
-   `MIUIThemeManager`
-   `MiWallpaper`
-   `subscreencenter`
-   `MIUIPersonalAssistantPhoneOS4`

没有黑名单的 **10 个**：

| APK | 是否可控 | 说明  |
| --- | --- | --- |
| `MIUIAod` | **是** | 本文第 4–8 节 |
| `MIUISystemUIPlugin` | **是** | 第 9 节 |
| `MIGalleryLockscreen` | 否   | `/data/system/theme/lockscreen` 只是 `File.exists()` 一下，MAML 来自 APK 自带 assets |
| `MIUINotes` | 否   | 用 assets 的 animtheme |
| `MIUICalendar` | 否   | MAML 是 assets |
| `MIUIContactsT` | 否   | MAML 是 assets |
| `Settings` | 否   | MAML 是死代码 |
| `MIUIFileExplorer` | 否   | 引用的 `maml/emptyView` assets 在 APK 里不存在 |
| `DownloadProviderUi` | 否   | MAML 是 assets |
| `MIUISecurityCenter` | 否   | 没有 theme MAML 路径 |

这 10 个里，真的会加载攻击者可控 MAML 的有两个： `MIUIAod` （本文第 4–8 节）和 `MIUISystemUIPlugin` （第 9 节）。其余几家： `MIGalleryLockscreen` 的 `/data/system/theme/lockscreen` 只是 `File.exists()` 一下，MAML 来自 APK 自带 assets； `Settings` 的 MAML 是死代码； `Calendar` 、 `ContactsT` 、 `DownloadProviderUi` 的 MAML 是 assets； `Notes` 用 assets 的 animtheme； `SecurityCenter` 没有 theme MAML 路径； `FileExplorer` 引用的 `maml/emptyView` assets 在 APK 里不存在。

* * *

## 4\. com.miui.aod：域和解释器

manifest： `package="com.miui.aod"` ， `android:sharedUserId="android.uid.system"` ， `android:defaultToDeviceProtectedStorage="true"` 。

`plat_seapp_contexts` 第 3 行：

```
user=system seinfo=platform domain=system_app type=system_app_data_file
```

四份 seapp 里没有 `name=com.miui.aod` 的具名规则，所以它就是这个 **system_app**。

**system_app 在 4.0.36 里对 `touchfeature_device` 有 allow** （ `vendor_sepolicy.cil:44027` 的 `system_app_202604` ：chr_file 的 ioctl / read / write / map / open …），也就是能开 `/dev/xiaomi-touch` 。 `/dev/xiaomi-touch` 的节点权限是 `0666` （ `v436/etc/ueventd.rc:240` ）；对该节点有 allow 的域只有：

-   `system_app_202604`
-   `system_server_202604`
-   `hal_touchfeature_xiaomi`
-   `hal_touchfeature_default`
-   `touchreport`
-   `tpevent`

（ `vendor_sepolicy.cil:43640/43757/44027/44060/44086/44231` ）

4.0.36 的 SystemUI（platform_app）不在其中。这就是 **system_app 比它高一档的地方**。

AOD 自己带一份 MAML 解释器：dex 里 `BaseMethodCommand` 2 处、 `MethodCommand` 6 处、 `FieldCommand` 3 处； `DENIED_REFLECTION` 、 `isReflectionClassDenied` 、 `containsDeniedReflectionParamTypes` 都是 **0 命中**。4.0.36 只给 SystemUI 那几家加了黑名单，这一份没加。

* * *

## 5\. 投递：Settings.Secure 里的两个值

AOD 的「当前样式」不是从 `/data/system/theme/aod` 来的（那条是 ThemeReceiver 走的 theme 路径），它还有一条从 **Settings.Secure** 读样式的路：

-   `aod_category_name` ：类别名。
-   以类别名为 key 的 JSON：样式参数。

写入方自己的代码就是这么写的： `Utils.setAodUsingCategory(ctx, cat, json)` 里 `Secure.putString(cr, "aod_category_name", cat)` ，再 `Secure.putString(cr, cat, json)` 。

### 5.1 读取链

读的链（行号来自反编译）：

1.  `Utils.getAodUsingCategoryName` 读 `Secure["aod_category_name"]` ； `Utils.getAodUsingCategoryParam(ctx, name)` 读 `Secure[name]` 。
2.  `CategoryFactory.createStyleInfo(ctx, name)` ： `sCategoryMap.containsKey(name)` 不过就退回默认类别；过了则取 `getAodUsingCategoryParam` 那个 JSON， `Gson.fromJson(json, sCategoryMap.get(name))` 。 `sCategoryMap` 里 `"maml"` → `MamlCategoryInfo` （ `CategoryFactory.<clinit>` 里就是这一对）。
3.  JSON 的字段名： `theme_style_info` → `MamlCategoryInfo.mThemeStyleBean` ， `theme_dir_name` → `ThemeBean.mThemeDirName` （两者都带 `@SerializedName` ； `MamlThemeBean` 继承 `ThemeBean` ）。
4.  `ThemeUtils.getMamlFilePath(ctx, bean, "content")` = `getRootDir(ctx)` + `/` + `mThemeDirName` + `/` + `content` 。就一句 StringBuilder 拼接， **没有 `..` 过滤，没有 startsWith**。 `getRootDir` = `ctx.getDir("themes", 0).getAbsolutePath()` = `/data/user_de/0/com.miui.aod/app_themes/themes` （application 上 `defaultToDeviceProtectedStorage="true"` ，走 DE 目录）。
5.  `MamlCategoryInfo.isValidForShow` 只查 `FileUtil.isFileExist(getMamlFilePath(…, "content"))` 。
6.  `MamlClock.update` → `getMamlFilePath(…, "content")` → `MamlViewContainer.setLocalResourcePath(ctx, path, duration)` ： `Config.path = path` ， `Config.mode = 3` ， `new MamlView(ctx, config)` 。

### 5.2 三件投递物

所以投递只要三件东西：

```
settings put secure aod_category_name maml
settings put secure maml '{"theme_style_info":{"theme_dir_name":"../../../../../../sdcard/aodpoc"}}'
# 放 /sdcard/aodpoc/content/manifest.xml
```

从 `/data/user_de/0/com.miui.aod/app_themes/themes` 往上 6 级 `..` 到 `/` （ `/data/user/0/...` 也是 6 级，两种都到根），再拼 `sdcard/aodpoc/content` 。

`MamlView` 的 mode 3 走 `FolderResourceLoader` ，它的 `getInputStream(name)` 是 `new FileInputStream(mResourcePath + "/" + name)` ； `ResourceLoader` 默认的 manifest 名就是 `manifest.xml` 。

> **这条投递和已经公开的 theme 投递不冲突也不重叠**：不写 `/data/system` ，不走 ThemeManager，不发 `AOD_CHANGED` 广播。

* * *

## 6\. shell 为什么写得进 Settings.Secure

-   `Shell.apk` （ `/system/priv-app/Shell` ）的 manifest 第 126 行请求了 `android.permission.WRITE_SECURE_SETTINGS` 。
-   framework-res 里 `WRITE_SECURE_SETTINGS` 的 `protectionLevel` 是 `0x04000132` ：基类 signature，带 privileged / development / installer / role 标志。
-   Shell 的签名证书和 `android` 是同一张（sha256 `c9009d01…2149025` ）。services 里 `PermissionManagerServiceImpl.shouldGrantPermissionBySignature` 的判定是：取权限来源包的 signing details，和调用方做 `hasCommonSignerWithCapability` / `hasAncestorOrSelf` / `checkCapability` ，任一成立就授予。Shell 命中。
-   命令路径： `/system/bin/settings` 是 sh 脚本，内容是 `cmd settings "$@"` ； `SettingsService$MyShellCommand.putForUser` 组 Bundle， `IContentProvider.call(…, "settings", "PUT_secure", key, bundle)` 给到 SettingsProvider； `SettingsProvider.mutateSecureSetting` 里 `enforceHasAtLeastOnePermission(new String[]{"android.permission.WRITE_SECURE_SETTINGS"})` ，这个函数就是循环 `checkCallingOrSelfPermission` ，有一个过就 return，否则抛 SecurityException，没有别的条件。

* * *

## 7\. 什么时候生效

-   `SettingsHolder.<init>` 里： `mCategoryNameContentObserver = SettingsHolder$13` ， `mCategoryParamContentObserver = SettingsHolder$14` 。 `SettingsHolder.settingsInit` 对 `Settings.Secure.getUriFor("aod_category_name")` 注册了 ContentObserver。 `$13.onChange` 重读 `getAodUsingCategoryName` 并重新注册类别名那个 key 的 observer； `$14.onChange` 读 `Secure[类别名]` 到 `mCategoryParam` 。
-   就算不看 observer，渲染路径也会读新值： `DozeHost.prepareAodViewAndShow` → `AODStyleController.inflateView` → `getAodUsingCategoryName` → `createStyleInfo` 。AOD 进程里 `createStyleInfo` 每次重新 `Gson.fromJson` ，不走 infoCache（那个 LruCache 只在别的进程里走）。所以改完 Secure，下一次灭屏（doze）就会重建样式、读到新值。
-   SELinux： `system_app` 在 `appdomain` 里。 `base_typeattr_272` 的定义是 `(and (appdomain ) (not (isolated_app_all ephemeral_app sdk_sandbox_all pcc_component )))` ，它对 `fuse` 的 dir/file 有 read/write 的 allow。读 `/sdcard` 没问题。

* * *

## 8\. 接上 xiaomi_touch.ko：system_app → 任意物理内存读写

**system_app 能开 `/dev/xiaomi-touch`** （§4 的 SELinux allow）。这个节点 `0666` （ `v436/etc/ueventd.rc:240` ）， `xiaomi_touch.ko` 的 open 也没有权限检查。它的 mmap 里有一条没有边界校验的 `remap_pfn_range` ：

-   先 `ioctl(fd, 0x5400|3, idx)` （ `idx ∈ {0,1}` ）设 data 下标，再 `ioctl(fd, 0x5400|2, type)` 设 `data_type` （1..4），然后 `mmap(NULL, len, PROT_READ|PROT_WRITE, MAP_SHARED, fd, off)` 。
-   mmap 的处理（`.text+0x5f00` ）： `remap_pfn_range(vma, vm_start, (base_phys + (vm_pgoff << 12)) >> 12, vm_end - vm_start, 0x0068_0000_0000_0fc3)` 。这个 prot 逐位等于 `_PAGE_SHARED` （可写的 normal 用户页；DBM 置位，硬件可写）；pfn 没有范围检查，没有 `pfn_valid` ， `vm_pgoff` 是 64 位用户可控的。
-   `base_phys` 不是 0： `data_type=1` 取 `data[idx]+0x18` （ `register_touch_panel` 里 kzalloc 缓冲的物理地址）， `type=2` 取 `data[idx]+0x38` ， `type=4` 取 `.bss+0xebb0` （ `register_xiaomi_input_dev` 的 kzalloc）。 `goodix_core.ko` 和 `goodix_core_9926.ko` 在 probe 时调这两个导出函数，现场是填好的。 `type=3` 要 `init_input_event_timeline()` 的使能字节，静态看可能是 0，用不到。
-   `pfn < 2^36` （ `PA_BITS=48` ）就能覆盖全部 DRAM。映射出来的是普通的用户可写页 —— 内核 `.text` / `.data` 、页表页、 `cred` 都能直接改。 **这就是 4.0.36 上的内核任意读写入口。**

* * *

## 9\. 另一个宿主：MIUISystemUIPlugin（uid 1000）

同一个普查里， `MIUISystemUIPlugin` （package `miui.systemui.plugin` ， `sharedUserId="android.uid.system"` ）也带没有黑名单的 MAML 解释器，而且真的在用：

-   `AppIconsManager` （ `smali_classes2/miui/systemui/drawable/AppIconsManager.smali:592` ）调 `AppIconsHelper.getIconDrawable(ctx, item, pm)` → `getAdaptiveDrawable` → `IconCustomizer.getMamlAdaptiveIconRelativePath` → `ConfigFile.loadByIconStream(rel + "config.xml")` → `FancyIconResourceLoader` → `ThemeResourcesSystem.getIconStream` → `ThemeZipFile` 。
-   `rel` 是 `layer_animating_icons/<iconName>/` ， `iconName` 从 `getIconNames(pkg, className)` 来。
-   两个 gate 都不拦它： `isModIconEnabledForPackageName` 恒 true； `shouldBlockMamlIconForSystemUi` 只在「图标包是 `com.miui.weather2` 且调用方包名是 `com.android.systemui` 」时返回 true，plugin 的 Context 包名是 `miui.systemui.plugin` 。
-   投递要经过主题： `ThemeZipFile` 的路径是 `mThemePath + "icons"` = `/data/system/theme/icons` 。 `system_app` 对 `theme_data_file` 有全写（ `system_ext_sepolicy.cil:10109/10113/10117` ），所以拿到 §4 的 system_app 之后，可以直接写这个 zip 里的 `layer_animating_icons/<name>/…/config.xml` ，等通知/灵动岛画图标时加载。
-   补一句： `ThemeZipFile.checkUpdate` 比 mtime 决定要不要重开 zip；但它的前提是 `ThemeCompatibility.isCompatibleResource(path)` 为真，而这个函数在 `/data/system/theme/compatibility-v12/` 存在时返回 false。真碰到这种情况，重启 SystemUI 进程就会重新打开。

* * *

## 10\. 边界

-   全部是静态。没有在真机上跑过 `settings put secure` ，没有看过 doze 之后的 AOD 画面，也没有实际执行过 MAML。
-   §8 的 `xiaomi_touch.ko` 细节来自 12-19 的专项复核（ `AUDIT-XIAOMI-TOUCH-MMAP` ）：prot 位、 `base_phys` 来源、无边界检查都逐条走过；同样只有静态，没有真机。
-   `getCapability(0x4)` 的构造器路径检查存在（ `ScreenElementRoot` 的构造器路径）， `MethodCommand` / `FieldCommand` 路径不受这个限制；没细读它的语义，不影响本文的链。
-   §9 的 `compatibility-v12` 目录在本机是否存在，静态看不出来。

* * *

## 11\. 修复建议

1.  10 个没黑名单的 MAML 宿主和 SystemUI 同源处理；更彻底的是把 `MethodCommand` / `FieldCommand` 的反射删掉（设计师要的能力改成白名单 API）。
2.  `getMamlFilePath` 对 `mThemeDirName` 做 `..` / `/` 过滤，或 `getCanonicalPath().startsWith(rootDir)` 后再用。
3.  AOD 的样式不要从 `Settings.Secure` 读路径：能写 Secure 的人（shell、特权 app）都能改它。至少把 key 挪进有权限保护的 Provider，或者校验路径。
4.  4.0.36 那套 SystemUI 黑名单建议换「能力白名单」，不要继续点名。
5.  `xiaomi_touch.ko` 的 mmap：对 `vm_pgoff` 做范围校验（只能落在驱动自己分配的缓冲区内，或加 `pfn_valid` ），prot 别用可写组合。
