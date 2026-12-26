---
title: 【看雪】AI 逆向实战：某购物 App 10.70.20 libsgmainso.so 的 x-sign / x-mini-wua / x-sgext 与设备注册全链路纯算法还原
source: https://bbs.kanxue.com/thread-294028.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-26T18:35:42+08:00
trace_id: 401c7495-c457-4019-9863-b0d15ad54ec8
content_hash: 33ab6c364162b4c95a11b794a5d8964e47bbc84ab9e839a8c61cf32eda57630c
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·Android安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 44275244-d011-8157-83f1-c2b17c223708
ioc:
  cves: []
  cwes: []
  hashes:
    - f2438a7500e0d6ac7535327b67b67b8e
  domains: []
  tools: []
  techniques: []
---

目标：某购物 App（Android 10.70.20 / 872）设备注册全链路与 MTOP 请求签名的纯算法还原——本地纯 Python 生成 `x-sign` 、 `x-mini-wua` 、 `x-sgext` 、长 WUA（ `wua` ）与 `x-gst` ，并拆清设备初始化读取的手机信息、上报字段与持久化闭环。难点在于签名逻辑跑在 `libsgmainso.so` （SG 6.8.261102）自建 VM 内且结构较 6.4.x 已变，身份材料又分散在多个存储文件与加密槽位中。结果：全套签名算法与全新虚拟设备注册均在严格验签网关通过正反对照。

## 产物与复现

-   DecryptHub 文章（可丢给AI复现）： [https://decrypthub.com/p/app-10-70-20-66c51a](https://decrypthub.com/p/app-10-70-20-66c51a)
-   分析所用 Skill（通用逆向分析方法论）： [https://decrypthub.com/resources/reverse-engineering-analysis](https://decrypthub.com/resources/reverse-engineering-analysis)
-   工具 ADH（AndroidDecryptHub，MIT）： [https://github.com/decrypthub/AndroidDecryptHub](https://github.com/decrypthub/AndroidDecryptHub)
-   开源产物复现：https://github.com/taisuii/reverse-engineering-cases/tree/main/android/shopping-xsign-wua

> 逆向教程， ADH安装好之后，将以下内容发给Claude Code：
> 
> /goal 连接手机上的ADH，分析淘宝APP的数据请求包（任务点1：先抓取到数据包），分析请求包中x-\*算法（任务点2：完全密码学分析，包含复杂的VMP，本地生成，不能黑盒交付，必须还原细节），并且分析设备注册相关前置接口（任务点3：包含设备DFP上传拿到eeid，注册接口复现），全部分析出来，然后自己想办法验收，我要睡觉了，手机交给你，我不操作
> 
> 总共耗时大概十几二十个小时，包含设备申请流程，最终接口请求通，风控是有的，只做学习研究，切勿投入灰产

## 抓包定位签名边界与调用链

先在 `InnerProtocolParamBuilderImpl.buildParams` （MTOP 组装最终请求参数的入口）挂 Java Hook，首轮冷启动拿到 89 条完整请求。随后把钩子前移到 `tb.n9f.f/r` （MTOP 签名适配类）和 `JNICLibrary.doCommandNative` （安全 SDK 命令总入口），拿到 59 条 70102 事件，并用 `libtb_ssl.so!tb_SSL_write` 的 inline hook 核对发出明文与参数表一致。

### App 内签名调用流程图

```css
业务请求入口
  InnerProtocolParamBuilderImpl.buildParams(paramsMap)
    入参: data / api / v / t / deviceId / utdid / sid / ttid / extdata ...
    返回: 含 x-sign / x-sgext / x-mini-wua / x-umt 的请求 map
      │
      ▼
  tb.n9f.r(paramsMap, extMap, appKey, authCode, useWua, requestId)
    ├─ tb.n9f.f(paramsMap, appKey, useWua)
    │    入参: 22 个签名字段
    │    返回: {"INPUT": <签名原文>}
    └─ IUnifiedSecurityComponent.getSecurityFactors(factors)
         入参: data=INPUT, api, useWua, extendParas, bizId, requestId ...
         返回: HashMap{x-sgext, x-umt, x-mini-wua, x-sign [, wua] [, x-gst]}
           │
           ▼
       C0060.m207 (sgmain.dex) ──► doCommandNative(70102, [12 个参数])
         落入 native: libsgmainso.so (SG 6.8.261102，堆内多模块自建 VM)
         返回: 同上 HashMap
           │
           ▼
  InnerNetworkConverter.getHeaderConversionMap()
    入参: 签名 map + 请求参数
    输出: HTTP headers (x-sign/x-sgext/x-mini-wua/x-umt/x-utdid/x-devid ...)
          请求体仅保留 data（可选 wua 走 URL query ?wua=）
```

### 70102 入参、INPUT 公式与组包规则

反编译内存 dump 出的 `sgmain.dex` 里 `C0060.m207` （70102 Java 包装方法）与 `tb.n9f.f` ，核对出精确调用契约：

```javascript
-- doCommandNative(70102, Object[12]) --------------------------------------
[0]  appkey      String    "<appKey>"
[1]  data        String    INPUT 签名原文
[2]  useWua      Boolean   false / true（为 true 时额外输出长 wua）
[3]  env         Integer   0（线上）
[4]  api         String    "mtop.sys.newdeviceid"
[5]  extendParas String    URL-encoded pageId / pageName
[6]  authCode    String    null
[7]  signKey     String    null
[8]  miniWua     String    null
[9]  requestId   String    "r_31" 等 MtopBuilder 请求 ID
[10] bizId       Integer   0（无业务态）
[11] flag        Integer   0
```

`tb.n9f.f` 生成 `INPUT` 的 22 字段拼接逻辑：

```python
def build_input(p: dict, app_key: str, use_wua: bool = False) -> str:
    a = lambda v: "" if v is None or v == "null" else str(v)
    md5_data = hashlib.md5(p.get("data", "").encode("utf-8")).hexdigest()
    head = "&".join([
        a(p.get("utdid")), a(p.get("uid")), a(p.get("reqbiz-ext")), str(app_key),
        md5_data, a(p.get("t")), a(p.get("api")).lower(), a(p.get("v")),
        a(p.get("sid")), a(p.get("ttid")), a(p.get("deviceId")), a(p.get("lat")), a(p.get("lng")),
    ]) + "&"
    ext = a(p.get("extdata"))
    # use_wua=True 时即使 extdata 为空也会多拼一个 '&'
    mid = (ext + "&") if (use_wua or ext) else ""
    tail = "&".join([
        a(p.get("x-features")), a(p.get("routerId")), a(p.get("placeId")),
        a(p.get("open-biz")), a(p.get("mini-appkey")), a(p.get("req-appkey")),
        a(p.get("accessToken")), a(p.get("open-biz-data")),
    ])
    return head + mid + tail
```

组包硬规则：URL 路径为 `/gw/<lower(api)>/<v>/` ；header 值做 Java `URLEncoder` 编码（保留 `A-Za-z0-9-_.*` ，空格转 `+` ， `~` 转 `%7E` ）；未登录时 `sid` / `uid` 为 null 必须省略 `x-sid` / `x-uid` （发 `"null"` 必报 `FAIL_SYS_ILEGEL_SIGN` ），并补齐 `x-pv=6.3` 、 `x-bx-version=6.8.261102` 、 `x-region-channel=CN` 、 `x-system-lang=zh-CN` 、 `x-social-attr=3` 、 `cro-privacy-recommend-switch=noUid` 。

部分未登录接口（如 `mtop.common.getTimestamp` 、 `/repTd.json` ）本身不验签，后续签名验证统一走严格校验的 `mtop.sys.newdeviceid` v4.0。

## 设备注册与指纹采集全链路

业务请求里的四个 `x-*` 参数与长 `wua` 并非独立于设备存在：它们在每次请求时都要嵌入设备初始化阶段落盘的身份材料（ `UTDID` 、 `device_id` 、 `EEID` 、 `x-umt` 、 `wua_uuid` ）。整条初始化与注册链路分四步推进，下图是 App 内的完整调用流：

### App 内设备注册调用流程图

```bash
冷启动 / 首次初始化
  │
  ├─[1] UTDID 生成（UTDevice.getUtdid）
  │       输出: utdid (24 字符) ──► shared_prefs/Alvin2.xml (键 UTDID2)
  │
  ├─[2] MTOP 设备注册（DeviceIDManager.getRemoteDeviceID）
  │       入参: device_global_id=utdid, new_device=true,
  │             c0=Build.BRAND, c1=Build.MODEL, c2..c6=""
  │       请求: POST /gw/mtop.sys.newdeviceid/4.0/（需带初始 x-* 签名）
  │       返回: device_id (44 字符)
  │       落盘: shared_prefs/MtopConfigStore.xml
  │             (MTOPSDK_DEVICEID_STORE.<appKey>deviceId + deviceId_created=1)
  │
  ├─[3] SG 采集手机信息 + UMID/DFP 上报
  │       Java 采集器: DeviceInfoCapturer / DeviceInfoCapturerFull / 广播 C0116
  │       native 命令: DeviceSecuritySDKImpl ──► 22301(init) / 22302(get) / 22304(reset)
  │       上报桥接:    DataReportJniBridge.sendReportBridgeHttps / sendReportBridgeMtop
  │         ├─ HTTPS: /repTg.json, /repEd.json, /repTd.json, /sg/data.json
  │         └─ MTOP : cro.umid.reped, cro.ds.reptg ──► SUCCESS|{"ck":..,"dt":..}
  │       输出: x-umt (32 字符 UMID token；未就绪回退 24 字符 utdid)
  │
  └─[4] SG 持久化落盘 ──► 供后续每次请求生成 x-* / wua
          ├─ files/.4jjd/<dir>/<file>    AES-128-CBC 槽位: EEID(98B) + x-umt(32c)
          ├─ files/.uu212/ut_u211        缓存安全包: x-sign&x-mini-wua&x-sgext&x-umt
          └─ SG 安装级存储 (wua_key_index) "FKr2" + wua_uuid (UUIDv4)
```

### 阶段 1：mtop.sys.newdeviceid 上报字段与落库

抓 `buildParams` 时看到请求里已带 44 字符 `deviceId` ，但此时 `MtopConfigStore.xml` 为空。把钩子移到 `DeviceIDManager.getRemoteDeviceID` （MTOP 远端设备 ID 管理类），确认了字段来源与落库时机：

```lua
-- MtopSysNewDeviceIdRequest（POST /gw/mtop.sys.newdeviceid/4.0/）----------
字段              值来源（手机侧）               含义与观测
----------------------------------------------------------------------------
device_global_id  Alvin2.xml → UTDID2 (24c)     本机全局标识 UTDID（非 deviceId）
new_device        固定布尔 true                  声明新设备注册
c0                android.os.Build.BRAND         设备品牌（如 OnePlus）
c1                android.os.Build.MODEL         设备型号（如 PGP110）
c2 .. c6          固定空串 ""                    预留设备扩展位（10.70.20 置空）

-- 响应与落库 --------------------------------------------------------------
响应 data.device_id : 44 字符设备 ID（联网后实测 172 ms 返回）
落库文件            : shared_prefs/MtopConfigStore.xml
落库键              : MTOPSDK_DEVICEID_STORE.<appKey>deviceId = <44c>
                      MTOPSDK_DEVICEID_STORE.<appKey>deviceId_created = "1"
内存注册            : Mtop.registerDeviceId(device_id)
```

首次清数据离线冷启动时该请求失败， `deviceId` 保持空；开网后同一入口重试，172 ms 即完成返回与落库。

### 阶段 2：DFP / UMID 上报通道、明文字段与 e 事件码

`DeviceSecuritySDKImpl` （安全 SDK 的 UMID 外壳）通过命令号驱动 native 采集并经 `DataReportJniBridge` （上报桥接类）发包，按网络与 MTOP 就绪状态走直接 HTTPS 或 MTOP 通道：

```swift
-- 1) 直接 HTTPS 通道（URL.openConnection + sendReportBridgeHttps）---------
端点与冷启动抓包频次:
  https://<dfp-init-host>/repTg.json    (37x)  初始化设备特征上报
  https://<dfp-ed-host>/repEd.json      (21x+21x 主备域名) e=1000 指纹上报
  https://<dfp-td-host>/repTd.json      (10x)  e=2040 / e=2059 遥测上报
  https://<dfp-td-host>/sg/data.json    (3x+1x) evt=9000 SG 事件上报
  http://<probe-host>/u6vr/...          (18x)  探针拉取

统一 Query 字段字典:
  utdid  24c UTDID              pn   包名 <pkg>          pv  App 版本 10.70.20
  pt     固定 "1"               nv   协议版本 "3.0"      os  "0" (Android)
  os2    "a" (Android)          sv   SDK/子版本或 (null) lt  本机 epoch 秒
  e      事件码: 1000=初始 repEd | 1011/1012=后续 | 2040/2059=repTd | 9000=sg/data

实测 e=2059 repTd 完整报文边界:
  额外 Header: keyindex=wb_sc_int_res_k1, x-sgte(36c/26B), x-bx-version=6.8.261102,
               x-sgext(1016c), x-mini-wua(281c: 98B EEID + 40B ext),
               x-umt(32c), x-devid(44c), x-sign(102c), x-game=0, x-biz=0
  Body       : 96B ASCII 密文
  响应       : HTTP 200 {"dt":"success","ec":200}（本地重放一致）

-- 2) MTOP 回退通道（sendReportBridgeMtop → <guide-host>）------------------
接口: cro.umid.reped v1.0 (40x) / cro.ds.reptg v1.0 (34x)
data 外层固定包装在 request 字符串内:
  {"request": "{\"os\":\"0\",\"pt\":\"1\",\"e\":\"1000|1011|1012\",
    \"pv\":\"10.70.20\",\"utdid\":\"<UTDID>\",\"nv\":\"3.0\",\"sv\":\"144\",
    \"body\":\"<base64 密文>\",\"pn\":\"<pkg>\",\"os2\":\"a\"}"}
体量观测: reped 40 次重试出现 11 组 body（4656B→6208c b64；e=1011/1012 达 116KB）
          reptg body 1680~1776B
响应格式: SUCCESS|{"ck":"<32hex 校验/会话键>","dt":"<base64 密文回包>"}

-- 3) UMID 原生控制命令与重置实测（DeviceSecuritySDKImpl）------------------
22301 initUMIDNative(env)          触发 UMID 初始化与 DFP 上报
22302 getSecurityTokenNative       读 32c x-umt（未就绪回退 24c UTDID）
22303 setOnlineHostNative(host)    设置上报域名
22304 resetClientDataNative(env)   清空本地缓存，强制重新注册

重放验证: 22302(旧 32c token) → 22304(true) → 22301(1) → 22302(全新 32c token)
```

未初始化完成时 `22302` 返回 24 字符 UTDID，初始化完成后 `AppInfo.mUmidToken` 写入 32 字符 token，这也解释了早期冷启动抓包里 `x-umt` 在 24 与 32 字符间跳变的原因。

### 阶段 3：SG 从手机读取的设备信息明细

DFP 上报的 `body` 密文在 native 组装，内存 dump 出的 `sgmain.dex` 完整暴露了 Java 侧向 native 喂数的三个采集类： `one.android.inner.DeviceInfoCapturer` （基础采集）、 `DeviceInfoCapturerFull` （全量风控采集）与 `adapter.datacollection.DeviceInfoCapturer` + `C0116` （广播采集）。按采集维度整理每个命令号读取的手机来源与含义：

```css
-- A. 硬件与系统基线（DeviceInfoCapturer & Full）---------------------------
cmd   读取来源（Android API / 系统文件）             字段含义
----------------------------------------------------------------------------
3/4   Display.getMetrics / getRealMetrics           应用可用 / 真实分辨率 (w*h)
F:0   xdpi/ydpi + Display.getRefreshRate()          物理尺寸(寸)*刷新率 w*h*fps
F:1   DisplayMetrics.densityDpi                     屏幕像素密度 DPI
F:2   DisplayMetrics width/height                   归一化分辨率 min*max
F:3   screenLayout / UiModeManager / tv feature     设备形态: Phone/Tablet/TV
5     SystemProperties.get("gsm.version.baseband")  基带版本
6     /sys/devices/system/cpu/cpu[0-9]+ 计数        CPU 核心数
7     /sys/.../cpu0/cpufreq/cpuinfo_max_freq        CPU 最高频(回退 BogoMIPS)
8/10  StatFs(getDataDirectory / ExternalStorage)    /data 与外部存储总字节
9     /proc/meminfo 首行 MemTotal                   物理内存总量 (kB)
F:4   /proc/meminfo + StatFs(/data, sdcard)         JSON: ram/rom/sdcard t/f/a
19    currentTimeMillis() - elapsedRealtime()       系统开机毫秒时间戳
F:10  TimeZone.getDefault()                         时区 ID + 显示名
F:11  new Paint().getTextSize()                     系统默认字体缩放基准
F:36  EGL14/GLES20 glGetString + vulkan feature     JSON: renderer/vendor/gl/vk

-- B. 设备与硬件身份标识 ---------------------------------------------------
18    Settings.Secure.getString("android_id")       Android ID (adapter 130)
23    UTDevice.getUtdid(ctx)                        24c UTDID (adapter 135)
24    com.google.android.gms ads.identifier Binder  Google 广告 ID (GAID)
25    com.huawei.hwid OPENIDS_SERVICE Binder        华为/荣耀 OAID (SDK>24)
26    com.android.id.IdentifierManager.getOAID      小米系 OAID
27    content://com.vivo.vms.IdProvider/.../OAID    vivo OAID
28    com.heytap.openid.IdentifyService Binder      OPPO / Realme / OnePlus OAID
30    CloudUUID.getCloudUUID()                      云设备 UUID
F:23  MediaDrm(Widevine UUID).deviceUniqueId        Widevine DRM ID (API 18..29)
F:26  AndroidKeyStore EC 密钥 + 8B 随机 challenge   硬件 Key Attestation 证书链
      校验扩展 OID 1.3.6.1.4.1.11129.2.1.17         （识别 Bootloader/云机）
F:29  Settings.System "com.baidu.deviceid.v2"(AES)  跨应用第三方设备 ID

-- C. 运行环境、传感器与动态广播 -------------------------------------------
12/32 TelephonyManager Network/SimOperatorName      网络与 SIM 运营商名
13    TelephonyManager / ConnectivityManager        网络制式(WIFI=-1/2G..5G)
17    SensorManager.getSensorList(-1)               传感器 name+ver+vendor 哈希
F:6   System.getProperty("http.proxyHost") / Proxy  HTTP 代理检测标志
F:8   ACTION_BATTERY_CHANGED + BatteryManager       JSON: 电量/电压/温度/充电/电流
F:24  PackageManager.getSystemAvailableFeatures()   系统特性列表 (H.* / S.*)
audio AudioManager getDevices(2) / StreamVolume(3)  音频路由类型与媒体音量比
C0116 doCommand(13805) 拉 action 列表注册广播        触发后打包 extras 经 13802 回传

-- D. 应用与签名完整性 -----------------------------------------------------
20/21 Context.getPackageName / versionName          包名与版本名 (adapter 122/123)
22    PackageInfo(GET_SIGNATURES).signatures[0]     APK 签名证书哈希
F:21  PackageManager.getPackageInfo("android", 64)  系统包 android 签名哈希
31    PackageInfo.firstInstallTime                  首次安装时间 (F:14 距今时长)
F:15  PackageInfo.lastUpdateTime                    最近更新时间戳
F:16  ApplicationInfo.flags (SYSTEM & !UPDATED)     是否系统预装应用
F:17  ApmMonitorAdapter.isForeground()              前后台状态 ("1"/"0")
F:18  StaticDataStoreComp.getAppKeyByIndex(0)       安全图片静态 appKey
F:19  PackageInfo.requestedPermissions (GRANTED)    已授权权限列表
F:20  ApplicationInfo + PackageInfo                 JSON: flag/dlp(应用名)/fi/lu
F:12  Login.getNick() / getGlobalUserData()         账号昵称与全局数据 (121/147)
```

> 边界说明：以上清单源自 `sgmain.dex` 静态反编译；这些采集结果由 native 层打包加密进入 `repTg` / `repEd` / `repTd` 的密文 `body` ， `body` 内部二进制编码尚未逐字节解开，但已明确设备端究竟读取了哪些敏感维度。

### 阶段 4：本地持久化存储与六类身份材料提取

顺着注册完成后的文件系统变更扫了一遍沙盒目录，最终确认后续签名所需的六类设备材料全部落在五个位置：

```css
材料         格式         手机持久化路径与提取方式                  进入的请求参数
-----------------------------------------------------------------------------------
UTDID        24 字符      shared_prefs/Alvin2.xml → UTDID2          INPUT[0], x-utdid,
                                                                    device_global_id
device_id    44 字符      shared_prefs/MtopConfigStore.xml          INPUT[10], x-devid
                          → MTOPSDK_DEVICEID_STORE.<appKey>deviceId
x-umt        32 字符(24B) 双源互证:                                 x-umt,
                          ① files/.uu212/ut_u211 解码按 '&' 第 4 段 x-sign M[61:104]
                          ② files/.4jjd 偏移 1232 (32c+NUL, 0x0f)
EEID         98 字节      双源互证:                                 x-mini-wua TLV1,
             (头 335800)  ① files/.4jjd 384B 槽位 448/832/1312      长 wua 明文前 98B
                            AES-128-CBC 解 base64(EEID)+NUL(133B)
                          ② 对比 ut_u211 缓存 TLV1 → 锁定 1312 槽
bool7/nib11/ 7/11/32B     files/.uu212/ut_u211 第 2 段 x-mini-wua   x-mini-wua
fixed32 模板              解容器取第 2/3/4 个 TLV                   TLV2 / TLV3 / TLV4
wua_uuid     UUIDv4       SG 安装级持久化 (wua_key_index →          长 wua AES key/iv
                          "FKr2"+uuid 40c；磁盘无明文，跨重启不变)  md5(uuid)[:16]
```

`.4jjd` 最初明文搜索找不到 EEID，改扫 16B 对齐块并用存储层固定 key/iv（ASCII `3d318bdc2603c531` / `2ab0c8cd2eb2e682` ，与 token 密钥无关）做 AES-128-CBC 试解，才在 `448/832/1312` 槽位解出三条 `33 58 00` 开头的记录。

拿 `ut_u211` 里最新 `x-mini-wua` 的 TLV1 逐字节比对，只有偏移 1312 槽位完全一致，据此锁定活跃 EEID。只读拉取这几处文件并用纯 Python AES-128-CBC 解密交叉校验，即可完成全部身份材料提取，不依赖原厂 `.so` 或 70102 调用。

### 阶段 5：纯算法注册一台全新虚拟设备

有了材料映射后，直接合成一套全新虚拟设备材料：24 字符新 UTDID、随机 98B EEID（保留 `33 58 00` 头）、新 UUIDv4 `wua_uuid` ，随机化 `pid` /计数器 `L` /会话时间（可选随机化 `x-umt` ），纯 Python 签名直调注册接口：

```
1. 合成虚拟材料 → POST /gw/mtop.sys.newdeviceid/4.0/ (device_global_id = 新 utdid)
   返回: HTTP 200 SUCCESS::调用成功，下发全新 44 字符 device_id
2. 写回新 device_id → POST /gw/home.location/1.0/?wua=<新 wua> (WUA 模式 x-sign)
   返回: HTTP 200 SUCCESS::调用成功，返回真实位置数据
```

继续做边界测试：在未登录严格网关上，把 `EEID` 、 `wua_uuid` 、 `x-umt` 全部换成随机值再发带 WUA 的请求，依然返回 `SUCCESS` ，说明未登录严格网关只校验密码学一致性，不把这三项与注册记录强绑定。

## 反编译产物与 libsgmainso.so 内部调用链蓝图

把前面的 Java 反编译产物、运行时内存 dump 出的 `sgmain.dex` （251,280 B，215 个类）与 `libsgmainso-6.8.261102.so` （3,135,180 B，SHA-256 `2f5c6e00…404a5` ）串在一起，整条调用链从 DEX 入口到堆内 VM 字节码模块、再到 `NewStringUTF` 回写 HashMap 的精确地址如下：

### 1\. DEX 与 libsgmainso.so 跨层调用总图

```sql
[主包 DEX: classes12.dex]
  InnerProtocolParamBuilderImpl.buildParams()
    └─ tb.n9f.r()
         ├─ tb.n9f.f()                         → 拼 22 字段 INPUT
         └─ IUnifiedSecurityComponent.getSecurityFactors()
              │
[内存加载 DEX: sgmain.dex (251KB)]
              ▼
  middletierplugin.*.C0060.m207()              (InvocationHandler 代理)
    ├─ doCommand(70103, [bizId])               → 设置业务态
    └─ doCommand(70102, Object[12]) ──► JNICLibrary.doCommandNative()
              │
[Native 解释器: libsgmainso-6.8.261102.so (所有偏移均为静态文件 RVA)]
              ▼
  70102 分发至短命 worker 线程 → 进入自建 VM 解释器
    寄存器约定: x21=当前 16B 字节码  x23=堆内 827 项 handler 表
               x25=VM 寄存器堆 VR (V8..V11 入参, V14 帧指针, V15 返回 PC)
    +0x185f9c  op588 序言 handler (所有 VM 函数必经，拷 V8..11→V24..27；uprobe 挂钩点)
    +0x17cc58 / +0x17e2fc  典型 handler (尾部 ldrh [x21,#0x10]!; ldr x8,[x23,op,lsl#3]; br x8)
    +0x161500  VM→Native 桥 (blr x21，单次 70102 实测 2,493 次调用)
    +0x160ca8 / +0x16037c / +0x161110  CALL/RET 与原生桥目标解析器
              │
[堆内 2MB VM 字节码模块 (按模块内相对偏移定位，不受 ASLR 影响)]
              ├─ VM_HASH (样本基址 0x6cac200000)
              │    +0xecc60  MD5 包装 (V8=in, V9=inlen, V10=out) ← INPUT&xmw&&xsg
              │    +0xebf60 → +0xecd70  MD5 核心与 64B 块压缩轮函数 (标准 IV/T 表)
              │    +0x13d200 模块内 memcpy
              │
              ├─ VM_SIGN (样本基址 0x6c83e00000)
              │    +0x5fd90  x-sign 外层拼装主函数 (栈帧 -0x1db0)
              │    +0x6f4f0  主函数内调 SHA-1 调用点 (V8=Maddr, V9=113)
              │    +0x48f30  SHA-1 一次性哈希 (标准 IV，入口直抓完整 113B M)
              │    +0x5a5e0  周期循环 XOR 叶子 (buf[i] ^= key[i%period]，处理 65B t65)
              │    +0x49980  Base64 编码器 (69B partB → 92c，拼 "azYBCM007x")
              │    +0x8a800  模块内 memcpy (跨模块拷贝需与 VM_HASH+0x13d200 同追)
              │
              └─ VM_WUA  (样本基址 0x6ce3c00000，仅 useWua=true 进入)
                   +0x12fcd0 WUA 构造入口 (读 wua_key_index → "FKr2"+uuid 算 MD5 密钥)
                   +0x160ca8(bridge id=10) 压缩/加密 → +0xa47b0 Base64 编码 + "FKr2_"
              │
[回写 Java HashMap: libsgmainso-6.8.261102.so]
              ▼
    +0xcf93c → +0x154eac (HashMap 构造) → +0x1518e0 (JNIEnv->NewStringUTF 返回点)
      单次 70102 固定触发 10 次 NewStringUTF (5 key + 5 value)
      另 +0x1b7ea0 为 x-umt (32c UMID) 构造调用点
              │
              ▼
  InnerNetworkConverter.getHeaderConversionMap() (classes12.dex) → 输出 HTTP Headers
```

### 2\. 反编译产物与关键定位点对照

复现分析时，从反编译产物里直接按以下落点查代码、挂钩或做无侵入观测：

```
定位目标              产物/模块                    精确落点与用途
----------------------------------------------------------------------------
签名原文拼装          classes12.dex               tb.n9f.f()（22 字段 INPUT 公式）
70102 参数组装        sgmain.dex                  middletierplugin.*.C0060.m207()
设备注册请求/落库     classes12.dex               DeviceIDManager.getRemoteDeviceID()
UMID 命令与上报桥     sgmain.dex                  DeviceSecuritySDKImpl / DataReportJniBridge
设备信息 Java 采集    sgmain.dex                  DeviceInfoCapturer / DeviceInfoCapturerFull
零噪声抓 70102 输出   libart.so + libsgmainso.so  hook NewStringUTF，过滤 LR=base+0x1518e0
VM 函数无侵入观测     libsgmainso.so              root perf_event uprobe + BPF 挂 +0x185f9c
时间源拦截            libc.so                     gettimeofday 入口 inline hook (GOT 会被绕过)
本地存储解密          files/.4jjd / .uu212        AES-128-CBC 扫 384B 槽位 + ut_u211 互证
```

之所以不用 ptrace / 硬件断点而改用 root `perf_event` uprobe + BPF 挂 `+0x185f9c` （ `op588` ），是因为 70102 每次在新建短命线程执行且对调试/热函数补丁敏感；uprobe 按被武装的 `tid` 门控、在入口按 1KB 分块读 `VR` 与栈内存，不改进程代码就能直接拍到 `VM_HASH+0xecc60` 的 MD5 原文和 `VM_SIGN+0x48f30` 的 113B `M` ，并在返回后 0.08 ms 内完整录下 `t65` 拼装、XOR 与 Base64。

## 核心参数纯算法还原

设备材料闭环后，所有 `x-*` 与 `wua` 的依赖关系收束成一张总览图：先各自算完 `x-mini-wua` 、 `x-sgext` （以及可选的长 `wua` ），再把它们和 `INPUT` 一起送进 `x-sign` 的 MD5；各参数的逐字节计算细节按板块拆开。

### 算法结构图（全局依赖总览）

```haskell
请求参数 (api/v/data/t/extdata...) + 设备材料 (utdid/device_id/EEID/x-umt/wua_uuid)
  │
  ├─[1] INPUT ──────► 22 字段 '&' 拼接（含 md5hex(data)）
  ├─[2] x-mini-wua ─► 14B 头 + 5 TLV(98B EEID) → 交替 XOR → 跳块+DES-ECB → "a"+b64
  ├─[3] x-sgext ────► 13B magic + 45头/22动态字段 → 交替 XOR → 4B外头+b64
  ├─[4] wua (可选) ─► 98B EEID + 22B头 + 微秒戳/版本 → XOR → zlib → AES-CBC → "FKr2_"+b64
  │
  ▼ (输入 [1] + [2] + [3] [+ 4] + x-umt + L)
  ├─[5] x-sign ─────► MD5 得 M[0:16] → 113B M → SHA1[1:10]+后56B → XOR → "azYBCM007x"+b64
  └─[6] x-gst(可选) ► 2B 会话头(^0x0c) + 40B PRNG 随机体 + 2B 会话尾(^0x0d) → b64(60c)
```

### x-mini-wua：TLV 封包、交替 XOR 与跳块 DES-ECB

早期把 `body[5:9]` 当成 CRC32 试了所有常见多项式都对不上；解出容器后才明白那只是 `[5:]` 异或后的密文流字节。 `fixed32[6:10]` 的时间源通过冻结 libc `gettimeofday` 确认（SG 缓存了函数指针，GOT hook 失效，挂入口 inline hook 才冻住）。

以下完整实现覆盖 14B 头、5 个单字节长度前缀 TLV（ `EEID` 、 `bool7` 、 `nib11` 、 `fixed32` 、可选 40B `ext` ）、 `[5:]` 交替 XOR、按 `len - 2` 对齐的 `1..7B` 填充以及跳块 DES-ECB，对 89 条抓包加长形态 91/91 精确往返：

```python
WUA_DES_KEY = b"639d7z1a"

def build_xmw_ext40(seq: int, evt_ts: int, now_ts: int) -> bytes:
    """40B 客户端遥测块；带上后 token 为 281 字符长形态（不带为 229 字符）。"""
    c11 = (8 + seq) & 0xff
    c16 = (0x0c4e + seq * 0x101) & 0xffff
    c18 = (0x0c4b00 + seq * 0x101) & 0xffffff
    return (
        bytes([0x28, 0xff, 0x1f, 0x07, 0x00, 0x43, 0x00, 0x02, 0x00,
               (0x10 + seq) & 0xff, 0x00, c11, 0x00])
        + struct.pack(">H", c16) + b"\x00\x43\x00" + c18.to_bytes(3, "big")
        + b"\x01" + struct.pack(">II", evt_ts, now_ts)
        + bytes([0x01, 0, 0, 0, 0, 0, 0, 0x03, 0x0c, 0x00])
    )

def encode_xminiwua(eeid: bytes, bool7: bytes, nib11: bytes, tail22: bytes,
                    pid: int, counter: int, ts_sec: int, des_ecb_enc,
                    ext: bytes = b"") -> str:
    # 14B 头: [0]=跳块种子 r0, [3]/[4]=交替 XOR 密钥, [10]=0x3f(含EEID)/0x3e(无)
    r = os.urandom(7)
    hdr10 = 0x3f if eeid else 0x3e
    hdr = bytes([r[0], 0x04, 0x21, r[1], r[2], r[3], r[4], r[5], r[6],
                 0x00, hdr10, 0x05, 0x00, 0x00])

    # fixed32 (32B): 4B 状态头 + 00 + 1B 计数 + 4B 大端秒 + 22B 尾(嵌入 pid)
    t22 = bytearray(tail22)
    t22[8:10] = struct.pack(">H", pid & 0xffff)
    t22[20] = os.urandom(1)[0]
    t22[21] = 0x04
    fixed32 = (b"\x01\x09\x23\x50\x00" + bytes([counter & 0xff])
               + struct.pack(">I", ts_sec) + bytes(t22))

    # 拼装 5 个 1B 长度前缀 TLV
    buf = bytearray(hdr)
    for comp in (eeid, bool7, nib11, fixed32, ext):
        buf.append(len(comp) & 0xff)
        buf.extend(comp)

    # Step 1: 仅对 [5:] 交替 XOR（i 奇用 buf[3]，i 偶用 buf[4]），前 5B 自描述保留
    for i in range(5, len(buf)):
        buf[i] ^= buf[3 + ((~i) & 1)]

    # Step 2: 按 len(buf)-2 做 8B 对齐（仅补 1..7B，整除时不补 8B）
    pad = (-(len(buf) - 2)) % 8
    if pad:
        buf.extend(bytes([pad]) * pad)

    # Step 3: 前 2B 原样输出；后 n 块中第 j=buf[0]%n 块做 XOR buf[0]，其余 DES-ECB
    n = (len(buf) - 2) // 8
    j = buf[0] % n
    out = bytearray(buf[:2])
    for idx in range(n):
        blk = bytes(buf[2 + idx * 8 : 10 + idx * 8])
        out.extend(bytes(b ^ buf[0] for b in blk) if idx == j else des_ecb_enc(blk))
    return "a" + base64.b64encode(bytes(out)).decode("ascii")
```

解码严格逆序：去掉前缀 `'a'` 并 Base64 解码 → 保留前 2B，第 `j = raw[0] % n` 块 XOR `raw[0]` 、其余块 DES-ECB 解密 → 检查末尾 `1 <= pad <= 7` 去填充 → 对 `[5:]` 再做一次相同交替 XOR → 拆出 14B 头与 5 个 TLV。

在严格网关上做内层变异（每次同步重算 `x-sign` ）：把 `x-mini-wua` 换成随机 EEID、空 EEID、随机 `bool7/nib11/fixed32` 甚至 5 组件全随机，全部返回 `SUCCESS` ；未登录严格网关只把它当整串纳入 `x-sign` 的 MD5，生成器默认仍填真实 98B EEID 与合规 40B `ext` 。

### x-sgext：13B 魔数头、22 动态字段与周期 2 掩码

早期只输出 45 字段 `head` 加 `anon` ，严格网关就能过。为了对齐真机登录态形态，从同会话抓包里取到一条 45 项 `head` 完全吻合的样本（ `L=157` 、 `variant=0x14` 、尾带 `_` ），结合 408 条去重真机 token 还原出全部 22 个动态字段及容器封装逻辑：

```python
XSGEXT_MAGIC = bytes.fromhex("a103156b0a05b1264609100a00")

def _b64d(s: str) -> bytes:
    return base64.b64decode(s + "=" * ((4 - len(s) % 4) % 4))

def update_sgext_fields(tpl_fields: list[tuple[str, str]], call_n: int, now_ms: int):
    """按真实 22 字段顺序 (9,a,b,d,f,12,13,14,16,1b,1c,1d,1e,20,23,24,33,28,31,29,32,34) 更新。"""
    # field 14 含多个 '&' 分段，计算时间戳平移量 delta 以保持各时间戳相对间隔
    f14_tpl = next((v for k, v in tpl_fields if k == "14"), "")
    f14_parts = f14_tpl.split("&") if f14_tpl else []
    tpl_max_ms = max(
        (int.from_bytes(_b64d(p)[j:j+8], "little")
         for p in f14_parts for j in range(len(_b64d(p)) - 7)
         if _b64d(p)[j+4:j+8] == b"\xa2\x01\x00\x00"),
        default=now_ms,
    )
    delta = now_ms - tpl_max_ms
    b_base = next((int(m.group(2)) for k, v in tpl_fields if k == "b"
                   for m in [re.match(r"^(.*-3-\d+&)(\d+)(&)(\d+)(&.*)$", v)] if m), 0)

    out = []
    for k, v in tpl_fields:
        if k == "b":          # 第二段计数 +1，末段 20..99 随机
            m = re.match(r"^(.*-3-\d+&)(\d+)(&)(\d+)(&.*)$", v)
            if m:
                v = f"{m.group(1)}{int(m.group(2))+call_n}&{20 + os.urandom(1)[0]%80}{m.group(5)}"
        elif k == "f":        # 末位数字 +1
            v = re.sub(r"(\d+)$", lambda m: str(int(m.group(1)) + call_n), v)
        elif k == "23":       # 两处计数同步 +1（保持差值）
            m = re.match(r"^(\d+&-1\.0000&0&0&0&)(\d+)(&0&0&0&0&)(\d+)$", v)
            if m:
                v = f"{m.group(1)}{int(m.group(2))+call_n}{m.group(3)}{int(m.group(4))+call_n}"
        elif k == "28":       # 5B: 03 7f <seq+1> <rand2>
            raw = bytearray(_b64d(v))
            raw[1], raw[2], raw[3:5] = 0x7f, (raw[2] + call_n) & 0xff, os.urandom(2)
            v = base64.b64encode(bytes(raw)).decode()
        elif k == "31":       # 8B: 01 + rand2 + 03 + rand4
            v = base64.b64encode(b"\x01" + os.urandom(2) + b"\x03" + os.urandom(4)).decode()
        elif k == "32":       # 10B 随机
            v = base64.b64encode(os.urandom(10)).decode()
        elif k == "34":       # 29..32B: 02 05 + rand4 + 固定 10B + rand(12..15)B
            pad_len = 12 + (os.urandom(1)[0] & 3)
            raw = (b"\x02\x05" + os.urandom(4)
                   + bytes.fromhex("00040004000000000004") + os.urandom(pad_len))
            v = base64.b64encode(raw).decode()
        elif k == "14" and f14_parts:
            # part0[6] 同步 b 序号低字节；part0(偏移 10/50/69) 与 part1 内的 8B LE 毫秒戳整体平移
            new_parts = []
            for idx, p in enumerate(f14_parts):
                raw = bytearray(_b64d(p))
                if idx == 0:
                    raw[6] = (b_base + call_n) & 0xff
                for j in range(len(raw) - 7):
                    if raw[j+4:j+8] == b"\xa2\x01\x00\x00":
                        ts = int.from_bytes(raw[j:j+8], "little")
                        if 1700000000000 <= ts <= 1900000000000:
                            raw[j:j+8] = (ts + delta).to_bytes(8, "little")
                new_parts.append(base64.b64encode(bytes(raw)).decode())
            v = "&".join(new_parts)
        out.append((k, v))    # 29(11B 01+10B) / 13(02+20个0) 等会话常量原样保留
    return out

def encode_xsgext(head45: list[str], pid: int, L: int, session_ts: int,
                  anon: str, fields: list[tuple[str, str]], variant: int = 0x14) -> str:
    head = list(head45)
    head[1], head[2], head[4] = str(pid), str(L), str(session_ts)  # head[2]=L 与 x-sign 强绑定
    text = "#".join(head) + "_" + anon + "".join(f"_{k}_{v}" for k, v in fields) + "_"
    k_odd, k_even = os.urandom(2)
    plain = XSGEXT_MAGIC + text.encode("latin1")
    # 注意: 外头顺序为 [k_odd, k_even]，但加密时偶数位用 k_even、奇数位用 k_odd
    masked = bytes(b ^ (k_even if i % 2 == 0 else k_odd) for i, b in enumerate(plain))
    return base64.b64encode(bytes([0x24, variant, k_odd, k_even]) + masked).decode("ascii")
```

解析字段 `14` 时注意：它的值里带多个 `&` ，必须先按 `_` 切字段、再按 `&` 拆 `part` 并各自补齐 `=` ，整串直接 `b64decode` 会报错。 `x-sgext` 内部无独立 MAC，防篡改完全依赖作为整串进入 `x-sign` 的 MD5。

### x-sign：113B M 缓冲、截断 SHA-1 与两段 Base64 容器

`x-sign` 固定 102 字符。早期最大的弯路是把整串一次性 `b64decode` 成 76 字节：前缀 `"azYBCM007x"` 占 10 个 Base64 字符（ `10 × 6 = 60 bit = 7.5 字节` ），切点不在 3 字节边界上，导致后半段整体发生 **4-bit 半字节错位**，平白冒出 `v76` 、 `extra_nibble` 等伪字段。拆成两段独立 Base64（ `"azYBCM007x"` + `base64(partB 69B)` ）后，伪字段全部消失。

借助上面对 `op588` （ `+0x185f9c` ）的 uprobe + BPF 观测，在 `VM_SIGN+0x48f30` 与 `VM_HASH+0xecc60` 入口直接拍到完整 113B `M` 和 MD5 原文。完整编码与反向自检逻辑如下（全量历史三元组 `SHA1(M)[1:10]` 自校验 67/67 通过）：

```python
XS_PREFIX = "azYBCM007x"                                                # 10 chars (7.5B)
M_CONST41 = bytes.fromhex("bfe77da2a27fafab") + b"Kf2438a7500e0d6ac7535327b67b67b8e"
M_HDR8    = bytes.fromhex("dc3a2d6b79ecf295")
M_TAIL11  = bytes.fromhex("bba0444a352344451b4569")

def encode_xsign(inp: str, xmw: str, xsg: str, xumt: str, L: int,
                 wua: str = None, tail9: bytes = b"\x00" * 9) -> str:
    # M[0:16]: 普通模式为双 '&'，WUA 模式在中间插入 wua
    src = f"{inp}&{xmw}&{wua}&{xsg}" if wua else f"{inp}&{xmw}&&{xsg}"
    m_head = hashlib.md5(src.encode("latin1")).digest()                 # [0:16]   16B
    umt24  = base64.b64decode(xumt + "=" * ((4 - len(xumt) % 4) % 4))   # 32c → 24B

    # 拼装 113B M 缓冲:
    # [0:16] MD5 | [16:57] 41B 常量 | [57:61] u32le(L) | [61:104] 8B+24B+11B | [104:113] 9B 尾
    M = (m_head + M_CONST41 + struct.pack("<I", L & 0xffffffff)
         + M_HDR8 + umt24 + M_TAIL11 + tail9)

    # 仅携带 sha9 + M[57:113] 共 65B（M[0:57] 由服务端自己重算 + 补写死常量）
    sha9 = hashlib.sha1(M).digest()[1:10]                               # 跳过 digest[0] 取 9B
    t65  = sha9 + M[57:113]

    k0, k1 = os.urandom(2)                                              # 密钥明文置于 partB[2:4]
    xored = bytes(b ^ (k0 if i % 2 == 0 else k1) for i, b in enumerate(t65))
    partB = b"\x00\x0b" + bytes([k0, k1]) + xored                       # 69B → 92c 无 '='
    return XS_PREFIX + base64.b64encode(partB).decode("ascii")          # 10 + 92 = 102 chars

def verify_xsign(xs: str, inp: str, xmw: str, xsg: str, wua: str = None) -> bool:
    """等价于服务端验签逻辑：解出 M[57:113]，重算 M[0:16] 并补 41B 常量，核对 sha9。"""
    pB = base64.b64decode(xs[10:])
    k0, k1 = pB[2], pB[3]
    t65 = bytes(pB[4 + i] ^ (k0 if i % 2 == 0 else k1) for i in range(65))
    src = f"{inp}&{xmw}&{wua}&{xsg}" if wua else f"{inp}&{xmw}&&{xsg}"
    M = hashlib.md5(src.encode("latin1")).digest() + M_CONST41 + t65[9:]
    return hashlib.sha1(M).digest()[1:10] == t65[:9]
```

在严格接口上做分段变异对照，证实了上述四步服务端验签逻辑：

```css
变异项                     同步重算 x-sign   服务端结果
----------------------------------------------------------------------------
改 x-sgext head 字段       否               FAIL_SYS_ILEGEL_SIGN
改 x-sgext head 字段       是               SUCCESS
篡改 t65 任意分段 / k0     —                FAIL_SYS_ILEGEL_SIGN
改 M[104] / M[107] (9B尾)  是               SUCCESS（随 x-sign 传输）
改 M[16] (41B 常量区)      是               FAIL_SYS_ILEGEL_SIGN（服务端写死）
```

### 长 WUA（wua）与 WUA 模式 x-sign

70102 第三参 `useWua=true` 时才额外生成长 `wua` ，和 `x-mini-wua` 共用同一份 98B EEID。密钥派生的关键点在于： **AES-128-CBC 的 key 和 IV 不是 MD5 原始 16 字节二进制，而是 `md5(wua_uuid)` 32 位小写 hex 字符串的前 16 个 ASCII 字节** （早期 157c 形态 SG `6.4.224` 省略前 98B EEID 且 `magic` 首字节为 `0x00` ）：

```python
WUA_HEADER22 = bytes.fromhex("01208500804100002233000100000004000000000000")

def _wua_key(wua_uuid: str) -> bytes:
    return hashlib.md5(wua_uuid.encode("utf-8")).hexdigest()[:16].encode("ascii")

def encode_wua(eeid98: bytes, wua_uuid: str, pkg: str, ts_us: int, counter: int,
               aes_cbc_pkcs7_enc) -> str:
    # 明文 base (201..202B): 98B EEID + 22B 头 + "80\0" + "0\0" + "<ts_us>:<counter>\0"
    # + 8B 零 + "<pkg>\010.70.20\06.4.225\0" + 11B 零
    base = (
        eeid98 + WUA_HEADER22 + b"80\x000\x00"
        + f"{ts_us}:{counter}\x00".encode("ascii") + b"\x00" * 8
        + pkg.encode("ascii") + b"\x0010.70.20\x006.4.225\x00" + b"\x00" * 11
    )
    k0, k1 = os.urandom(2)
    masked = bytes(b ^ (k0 if i % 2 == 0 else k1) for i, b in enumerate(base))
    p = bytes([k0, k1]) + bytes.fromhex("627b1d") + masked              # 2B 掩码 + 3B 魔数 + 异或体
    seen = b"\x00\x00\x00\x02" + zlib.compress(p, 6)                    # 4B 版本头 + 标准 zlib
    key = _wua_key(wua_uuid)
    raw = aes_cbc_pkcs7_enc(key, key, seen)                             # key == iv，输出 208/224B
    return "FKr2_" + base64.b64encode(raw).decode("ascii")              # 285/305 chars

def decode_wua(token: str, wua_uuid: str, aes_cbc_pkcs7_dec) -> bytes:
    raw = base64.b64decode(token[5:] + "=" * ((4 - len(token[5:]) % 4) % 4))
    key = _wua_key(wua_uuid)
    seen = aes_cbc_pkcs7_dec(key, key, raw)
    assert seen[:4] == b"\x00\x00\x00\x02"
    p = zlib.decompress(seen[4:])
    k0, k1 = p[0], p[1]                                                 # p[2:5] 为 3B 魔数
    return bytes(b ^ (k0 if i % 2 == 0 else k1) for i, b in enumerate(p[5:]))
```

线上验证 WUA 不能继续用 `mtop.sys.newdeviceid` ：该接口只要带 `wua` ，连原生 70102 输出的 token 都会报 `FAIL_SYS_ILEGEL_SIGN` 。换成 `home.location` v1.0（ `data={"source":"coldStart"}` ）作对照后，三组结果立刻分明：

```
测试组（POST /gw/home.location/1.0/?wua=<urlencode>）   服务端结果
----------------------------------------------------------------------------
纯 Python wua + WUA 模式 x-sign (INPUT&xmw&wua&xsg)     2/2 SUCCESS（真数据）
篡改 wua 任意 1 字符                                     FAIL_SYS_ILEGEL_SIGN
带合法 wua 但用普通模式 x-sign (INPUT&xmw&&xsg)          FAIL_SYS_ILEGEL_SIGN
```

### x-gst：会话常量头尾与 40B PRNG 随机体

319 个样本解出固定 44B（Base64 60 字符）。头尾两字节分属 24 个会话组且跨组头 2B 的 XOR 差分全为同字节重复（ `xx xx` ），说明头尾是常量经单字节掩码生成，与载荷无关；冻结实验显示仅冻结时间时中间 40B 仍每次变化，同时冻结 RNG 与时间则多行完全一致（ `unique=1` ）并在偏移 8 与 24 出现 8B 重复，证实中间 40B 是连续 PRNG 随机载荷：

```python
def encode_xgst(head2: bytes = None, tail2: bytes = None) -> str:
    if not head2:
        h0 = os.urandom(1)[0]
        head2 = bytes([h0, h0 ^ 0x0c])   # 293/293 恒满足 h0 ^ h1 == 0x0c
    if not tail2:
        t0 = os.urandom(1)[0]
        tail2 = bytes([t0, t0 ^ 0x0d])   # 291/293 恒满足 t0 ^ t1 == 0x0d
    return base64.b64encode(head2 + os.urandom(40) + tail2).decode("ascii")
```

在含 `x-gst` 的原生样本上，普通 `x-sign` 公式 5/5 自洽，确认它不进入 `M[0:16]` ；89 条真机抓包中 0/89 携带，严格网关省略或传随机 44B 均 `SUCCESS` ，默认关闭按需启用即可。

本文仅展示研究逆向分析学习过程，如有侵权请邮件联系 [decrypthubsupport@gmail.com](mailto:decrypthubsupport@gmail.com) 删除
