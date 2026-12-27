---
title: Reverse engineering the iPhone Mirroring EU lock
source: https://noh.am/en/posts/dma-bypass/
source_host: noh.am
clip_date: 2026-12-28T06:21:18+08:00
trace_id: 1b5ac5fd-3e23-4867-ae8d-99a9c5fd3d89
content_hash: ce11f896d648b672319650e52a864c8a84b262409dd0128f8cc08dfd6faf72bf
status: synced
tags: []
series: null
feed_source: Noham·iOS逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 44375244-d011-8161-b578-c5ecbbb14d6b
ioc: null
---

> Note: most of this writeup is backed by [The Apple Wiki’s Eligibility page](https://theapplewiki.com/wiki/Eligibility), the definitive documentation of `eligibilityd`, `countryd` and the `OSEligibility` asset system.

I wanted to use iPhone Mirroring on my MacBook so I could reach into my iPhone and automate a few tasks. I had been using [ioscpy](https://github.com/lautarovculic/ioscpy) for a while with my jailbroken iPhone, but I wanted the same trick on my non-jailbroken daily driver.

iPhone Mirroring has existed since iOS 18, but I had never been able to try it, because I live in the EU and the app is simply not offered here. Apple blames the [DMA](https://en.wikipedia.org/wiki/Digital_Markets_Act), and the most-cited explanation out there is this one from an [Apple Community thread](https://discussions.apple.com/thread/255913756):

> The EU DMA rules would require Apple to make iPhone Mirroring available on any computer. That would appear to be a huge security risk that Apple is not prepared to take. Apple controls the security on the Mac and can restrict actions that would not be possible on another computer.

Apple’s “official” workaround is to switch to a non-EU Apple ID. You either create a new account and lose your purchases, or you change the region of your current one and [empty your balance and cancel your subscriptions](https://support.apple.com/en-us/118283) first. That sucks, so I wanted to understand how the gate actually works and whether there was a way around it.

## First look

Opening the iPhone Mirroring app I get this:

![not-available.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/7f878f57507dec2f.png)

![not-available.png](https://noh.am/en/posts/dma-bypass/not-available_hu_d49d974205a5fb85.webp)

and the app just exits when I click on “OK”.

Using the Console app I can see the following logs when I open the app:

```log
default	18:51:34.871563+0200	iPhone Mirroring	TCC available 1, req 0 complete 0
debug	18:51:34.871619+0200	iPhone Mirroring	Sending XPC message <private>: <private>
default	18:51:34.887531+0200	iPhone Mirroring	1.1 Checking if Mac is supported
default	18:51:34.887542+0200	iPhone Mirroring	1.2 Checking if Mac is eligible
error	18:51:34.887892+0200	iPhone Mirroring	Device is ineligible for iPhone Mirroring due to error 0, answer 2
debug	18:51:34.887916+0200	iPhone Mirroring	Lazy cache miss for bundle: <private> key: <private> table: Localizable
debug	18:51:34.887949+0200	iPhone Mirroring	Bundle: <private>, key: <private>, value: <private>, table: Localizable, localizationNames: (null), result: Unable to Connect to iPhone
debug	18:51:34.887965+0200	iPhone Mirroring	Lazy cache miss for bundle: <private> key: <private> table: Localizable
debug	18:51:34.887993+0200	iPhone Mirroring	Bundle: <private>, key: <private>, value: <private>, table: Localizable, localizationNames: (null), result: iPhone Mirroring is not available in your country or region.
default	18:51:34.888212+0200	iPhone Mirroring	Entering exit handler.
```

Two checks, numbered `1.1` and `1.2`: “is the Mac supported” and “is the Mac eligible”. The supported check passes; the eligible check is the one that fails with `answer 2`. Good, that gives me something to chase.

## Digging in

First I wanted to know what binaries I was dealing with:

```bash
% tree /System/Applications/iPhone\ Mirroring.app/Contents/
/System/Applications/iPhone Mirroring.app/Contents/
├── _CodeSignature
│   └── CodeResources
├── Frameworks
│   └── ScreenContinuityUI.framework
│       ├── Resources -> Versions/Current/Resources
│       ├── ScreenContinuityUI -> Versions/Current/ScreenContinuityUI
│       └── Versions
│           ├── A
│           │   ├── _CodeSignature
│           │   │   └── CodeResources
│           │   ├── Resources
│           │   │   └── ** // resources files
│           │   └── ScreenContinuityUI
│           └── Current -> A
├── Info.plist
├── MacOS
│   └── iPhone Mirroring
├── PlugIns
│   └── ** // plugins files
├── Resources
│   ├── AppIcon.icns
│   ├── **.lproj // localizations files
│   ├── Assets.car
└── version.plist

105 directories, 80 files
```

So the app is two binaries: the main `iPhone Mirroring` executable and the `ScreenContinuityUI` framework. I opened both in [IDA Pro](https://hex-rays.com/ida-pro) and searched for strings related to “eligible” and “supported”. The main binary had nothing useful, but the framework gave me hits:

![eligible-strings.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/66d76c3cf84b3738.png)

![eligible-strings.png](https://noh.am/en/posts/dma-bypass/eligible-strings_hu_36d517d1fc9b9cc0.webp)

Here is the function that actually displays the “not available” alert:

```c
void __swiftcall sub_A211C()
{
  Swift::MetadataResponse v0; // kr00_16
  unsigned __int64 v1; // x8
  _BYTE *v2; // x19
  unsigned __int64 v3; // x8
  _QWORD *v4; // x20
  void *v5; // x2
  __int64 v6; // x21
  __int64 v7; // x22
  __int64 v8; // x1
  __int64 v9; // x21
  __int64 v10; // x23
  __int64 v11; // x19
  __int64 v12; // x1
  __int64 v13; // x20
  Swift::Metadata *v14; // x0
  _OWORD *inited; // x23
  void *v16; // x19
  NSDictionary v17; // x20
  const __CFAllocator *v18; // x19
  _BYTE v19[4]; // [xsp+0h] [xbp-90h] BYREF
  SInt32 error; // [xsp+4h] [xbp-8Ch] BYREF
  _BYTE object[80]; // [xsp+8h] [xbp-88h] BYREF

  v0 = type metadata accessor for Locale(request: 0);
  v1 = *(_QWORD *)(v0.value[-1].kind + 64);
  __chkstk_darwin(size: v1);
  v2 = &v19[-((v1 + 15) & 0xFFFFFFFFFFFFFFF0LL)];
  v3 = *(_QWORD *)(*(_QWORD *)(type metadata accessor for String.LocalizationValue(a1: 0, a2: v0.state) - 8) + 64LL);
  __chkstk_darwin(size: v3);
  v4 = &v19[-((v3 + 15) & 0xFFFFFFFFFFFFFFF0LL)];
  String.LocalizationValue.init(stringLiteral:)(a1: v4, a2: 0xD00000000000001BLL, a3: 0x80000000000E3940LL);
  if ( qword_1198A8 != -1 )
    swift_once(predicate: &qword_1198A8, fn: sub_C4490, context: v5);
  v6 = qword_124628;
  static Locale.current.getter(a1: objc_retain((id)qword_124628));
  v7 = String.init(localized:table:bundle:locale:comment:)(
         a1: v4,
         a2: 0,
         a3: 0,
         a4: v6,
         a5: v2,
         a6: "Device ineligible alert header",
         a7: 30,
         a8: 2);
  v9 = v8;
  String.LocalizationValue.init(stringLiteral:)(a1: v4, a2: 0xD00000000000003CLL, a3: 0x80000000000E6AC0LL);
  v10 = qword_124628;
  static Locale.current.getter(a1: objc_retain((id)qword_124628));
  v11 = String.init(localized:table:bundle:locale:comment:)(
          a1: v4,
          a2: 0,
          a3: 0,
          a4: v10,
          a5: v2,
          a6: "Device ineligible alert message",
          a7: 31,
          a8: 2);
  v13 = v12;
  v14 = __swift_instantiateConcreteTypeFromMangledName(cache: &qword_11E1B8);
  inited = swift_initStackObject(metadata: v14, object);
  inited[1] = xmmword_DD1E0;
  *((_QWORD *)inited + 4) = kCFUserNotificationAlertHeaderKey;
  *((_QWORD *)inited + 5) = v7;
  *((_QWORD *)inited + 6) = v9;
  *((_QWORD *)inited + 7) = kCFUserNotificationAlertMessageKey;
  *((_QWORD *)inited + 8) = v11;
  *((_QWORD *)inited + 9) = v13;
  objc_retain((id)kCFUserNotificationAlertMessageKey);
  objc_retain((id)kCFUserNotificationAlertHeaderKey);
  v16 = (void *)sub_67A7C(a1: inited);
  __swift_instantiateConcreteTypeFromMangledName(cache: &qword_11E1C0);
  sub_A6C78();
  v17.super.isa = Dictionary._bridgeToObjectiveC()().super.isa;
  swift_bridgeObjectRelease(value: v16);
  error = 0;
  v18 = objc_retain(kCFAllocatorDefault);
  objc_release(CFUserNotificationCreate(allocator: v18, timeout: 0.0, flags: 2u, &error, dictionary: v17.super.isa));
  objc_release(v18);
  objc_release(v17.super.isa);
}
```

The app is written in Swift, which makes the decompilation messy, but I can see the function builds a `CFUserNotification` with the localized title and message strings. The strings themselves are fetched from `Localizable.strings`, so they don’t show up literally. This function has two xrefs and the second one is the actual bring-up routine:

Click to expand the decompiled function

```c
__int64 __swiftcall sub_78D7C(__int64 a1, const void *a2)
{
  __int64 v2; // x22
  __int64 v3; // x21
  __int64 v4; // x19
  __int64 v5; // x26
  void *KeyPath; // x23
  _QWORD *v7; // x24
  const void *v8; // x1
  void *v9; // x23
  __int64 v10; // x0
  const void *v11; // x1
  __int64 v12; // x19
  __int64 v13; // x27
  void *v14; // x23
  _QWORD *v15; // x24
  __int64 v16; // x20
  __int64 v17; // x24
  __int64 v18; // x19
  __int64 v19; // x23
  void (__fastcall *v20)(__int64, __int64); // x26
  void *v21; // x0
  const Swift::Metadata *v22; // x19
  __int64 v23; // x23
  __int64 v24; // x0
  __int64 v25; // x20
  __int64 v26; // x19
  __int64 v27; // x23
  void *v28; // x0
  const Swift::Metadata *v29; // x19
  __int64 v30; // x23
  __int64 v31; // x0
  __int64 v32; // x20
  __int64 v33; // x19
  __int64 v34; // x23
  void *v35; // x0
  const Swift::Metadata *v36; // x19
  __int64 v37; // x23
  __int64 v38; // x0
  __int64 v39; // x20
  __int64 v40; // x19
  __int64 v41; // x23
  void *v42; // x0
  const Swift::Metadata *v43; // x19
  __int64 v44; // x23
  __int64 v45; // x0
  __int64 v46; // x19
  __int64 v47; // x20
  __int64 v48; // x23
  __int64 v49; // x28
  const void *v50; // x1
  void *v51; // x23
  const void *v52; // x1
  void *v53; // x20
  __int64 v54; // x19
  __int64 v55; // x26
  void *v56; // x23
  _QWORD *v57; // x24
  const Swift::Metadata *v58; // x19
  __int64 v59; // x21
  const Swift::Metadata *v60; // x19
  __int64 v61; // x23
  void *v62; // x20
  unsigned __int64 kind; // x25
  void *v64; // x21
  double v65; // d8
  _QWORD *v66; // x0
  __int64 v67; // x0
  _QWORD *v68; // x8
  char v70; // w24
  __int64 v71; // x20
  __int64 v72; // x19
  void *v73; // x0
  __int64 v74; // x19
  const Swift::Metadata *v75; // x20
  _QWORD *v76; // x8
  __int64 v77; // [xsp+68h] [xbp-8h]

  v3 = *(_QWORD *)(v2 + 936);
  v4 = *(_QWORD *)(v2 + 928);
  v5 = *(_QWORD *)(v2 + 712);
  KeyPath = (void *)swift_getKeyPath(pattern: &unk_DDF58, arguments: a2);
  v7 = swift_task_alloc(size: 0x20u);
  v7[2] = v5;
  *((_BYTE *)v7 + 24) = 0;
  *(_QWORD *)(v2 + 640) = v5;
  ObservationRegistrar.withMutation<A, B, C>(of:keyPath:_:)(
    a1: v2 + 640,
    a2: KeyPath,
    a3: sub_A788C,
    a4: v7,
    a5: (char *)&type metadata for () + 8,
    a6: v4);
  swift_release(object: KeyPath);
  swift_task_dealloc(ptr: v7);
  v9 = (void *)swift_getKeyPath(pattern: &unk_DD2F0, arguments: v8);
  *(_QWORD *)(v2 + 600) = v5;
  ObservationRegistrar.access<A, B>(_:keyPath:)(a1: v2 + 600, a2: v9, a3: v4);
  swift_release(object: v9);
  if ( *(_BYTE *)(v5 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel__windowState + 33) == 0 )
  {
    *(_OWORD *)(v2 + 176) = 0u;
    v12 = *(_QWORD *)(v2 + 928);
    v13 = *(_QWORD *)(v2 + 712);
    *(_OWORD *)(v2 + 192) = 0u;
    *(_WORD *)(v2 + 208) = 768;
    v14 = (void *)swift_getKeyPath(pattern: &unk_DD2F0, arguments: v11);
    v15 = swift_task_alloc(size: 0x20u);
    v15[2] = v13;
    v15[3] = v2 + 176;
    *(_QWORD *)(v2 + 704) = v13;
    ObservationRegistrar.withMutation<A, B, C>(of:keyPath:_:)(
      a1: v2 + 704,
      a2: v14,
      a3: sub_A76E0,
      a4: v15,
      a5: (char *)&type metadata for () + 8,
      a6: v12);
    swift_release(object: v14);
    swift_task_dealloc(ptr: v15);
  }
  v16 = *(_QWORD *)(v2 + 888);
  v17 = *(_QWORD *)(v2 + 864);
  v18 = *(_QWORD *)(v2 + 856);
  v19 = *(_QWORD *)(v2 + 712);
  static Logger.app.getter(a1: v10);
  sub_508B0(a1: 1, a2: 1, a3: 0, a4: 0);
  v20 = *(void (__fastcall **)(__int64, __int64))(v17 + 8);
  *(_QWORD *)(v2 + 952) = v20;
  *(_QWORD *)(v2 + 960) = (v17 + 8) & 0xFFFFFFFFFFFFLL | 0x4F8000000000000LL;
  v20(a1: v16, a2: v18);
  v21 = (void *)(v19 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_localDeviceInformationPrimitives);
  v22 = *(const Swift::Metadata **)(v19
                                  + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_localDeviceInformationPrimitives
                                  + 24);
  v23 = *(_QWORD *)(v19 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_localDeviceInformationPrimitives + 32);
  __swift_project_boxed_opaque_existential_1(buffer: v21, metadata: v22);
  v24 = dispatch thunk of LocalDeviceInformationPrimitives.isDeviceSupported.getter(a1: v22, a2: v23);
  if ( (v24 & 1) == 0 )
  {
    sub_A1E5C();
    exit(a1: 0);
  }
  v25 = *(_QWORD *)(v2 + 888);
  v26 = *(_QWORD *)(v2 + 856);
  v27 = *(_QWORD *)(v2 + 712);
  static Logger.app.getter(a1: v24);
  sub_508B0(a1: 1, a2: 2, a3: 0, a4: 1);
  v20(a1: v25, a2: v26);
  v28 = (void *)(v27 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_deviceEligibilityPrimitives);
  v29 = *(const Swift::Metadata **)(v27
                                  + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_deviceEligibilityPrimitives
                                  + 24);
  v30 = *(_QWORD *)(v27 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_deviceEligibilityPrimitives + 32);
  __swift_project_boxed_opaque_existential_1(buffer: v28, metadata: v29);
  v31 = dispatch thunk of OnenessDeviceEligibilityPrimitives.isDeviceEligible.getter(a1: v29, a2: v30);
  if ( (v31 & 1) == 0 )
  {
    sub_A211C();
    exit(a1: 0);
  }
  v32 = *(_QWORD *)(v2 + 888);
  v33 = *(_QWORD *)(v2 + 856);
  v34 = *(_QWORD *)(v2 + 712);
  static Logger.app.getter(a1: v31);
  sub_508B0(a1: 1, a2: 3, a3: 0, a4: 2);
  v20(a1: v32, a2: v33);
  v35 = (void *)(v34 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_deviceRestrictionPrimitives);
  v36 = *(const Swift::Metadata **)(v34
                                  + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_deviceRestrictionPrimitives
                                  + 24);
  v37 = *(_QWORD *)(v34 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_deviceRestrictionPrimitives + 32);
  __swift_project_boxed_opaque_existential_1(buffer: v35, metadata: v36);
  v38 = dispatch thunk of ScreenContinuityDeviceRestrictionPrimitives.isDeviceRestricted.getter(a1: v36, a2: v37);
  if ( (v38 & 1) != 0 )
  {
    sub_A23DC();
    exit(a1: 0);
  }
  v39 = *(_QWORD *)(v2 + 888);
  v40 = *(_QWORD *)(v2 + 856);
  v41 = *(_QWORD *)(v2 + 712);
  static Logger.app.getter(a1: v38);
  sub_508B0(a1: 2, a2: 0, a3: 1, a4: 3);
  v20(a1: v39, a2: v40);
  v42 = (void *)(v41 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_accountStorePrimitive);
  v43 = *(const Swift::Metadata **)(v41 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_accountStorePrimitive + 24);
  v44 = *(_QWORD *)(v41 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_accountStorePrimitive + 32);
  __swift_project_boxed_opaque_existential_1(buffer: v42, metadata: v43);
  v45 = dispatch thunk of AccountStorePrimitives.isiCloudSignedIn.getter(a1: v43, a2: v44);
  if ( (v45 & 1) != 0 )
  {
    v46 = *(_QWORD *)(v2 + 928);
    v47 = *(_QWORD *)(v2 + 888);
    v48 = *(_QWORD *)(v2 + 856);
    v49 = *(_QWORD *)(v2 + 712);
    static Logger.app.getter(a1: v45);
    sub_508B0(a1: 3, a2: 0, a3: 1, a4: 4);
    v20(a1: v47, a2: v48);
    v51 = (void *)swift_getKeyPath(pattern: &unk_DDCF0, arguments: v50);
    *(_QWORD *)(v2 + 616) = v49;
    ObservationRegistrar.access<A, B>(_:keyPath:)(a1: v2 + 616, a2: v51, a3: v46);
    swift_release(object: v51);
    v53 = *(void **)(v49 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel__wifiStateChangesCancellable);
    if ( v53 != 0 )
    {
      swift_retain(object: *(void **)(v49
                                    + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel__wifiStateChangesCancellable));
      AnyCancellable.cancel()();
      swift_release(object: v53);
    }
    v54 = *(_QWORD *)(v2 + 928);
    v55 = *(_QWORD *)(v2 + 712);
    v56 = (void *)swift_getKeyPath(pattern: &unk_DDCF0, arguments: v52);
    v57 = swift_task_alloc(size: 0x20u);
    v57[2] = v55;
    v57[3] = 0;
    *(_QWORD *)(v2 + 608) = v55;
    ObservationRegistrar.withMutation<A, B, C>(of:keyPath:_:)(
      a1: v2 + 608,
      a2: v56,
      a3: sub_A796C,
      a4: v57,
      a5: (char *)&type metadata for () + 8,
      a6: v54);
    *(_QWORD *)(v2 + 968) = v3;
    swift_release(object: v56);
    swift_task_dealloc(ptr: v57);
    v58 = *(const Swift::Metadata **)(v55 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_localWiFiPrimitives + 24);
    v59 = *(_QWORD *)(v55 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_localWiFiPrimitives + 32);
    __swift_project_boxed_opaque_existential_1(
      buffer: (void *)(v55 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_localWiFiPrimitives),
      metadata: v58);
    if ( (dispatch thunk of LocalWiFiPrimitives.isWiFiPoweredOn.getter(a1: v58, a2: v59) & 1) != 0 )
    {
      TimeoutPrimitives.shortDurationInSeconds.getter();
      v60 = *(const Swift::Metadata **)(v2 + 40);
      v61 = *(_QWORD *)(v2 + 48);
      v62 = __swift_project_boxed_opaque_existential_1(buffer: (void *)(v2 + 16), metadata: v60);
      kind = v60[-1].kind;
      v64 = swift_task_alloc(size: (*(_QWORD *)(kind + 64) + 15LL) & 0xFFFFFFFFFFFFFFF0LL);
      (*(void (__fastcall **)(void *, void *, const Swift::Metadata *))(kind + 16))(a1: v64, a2: v62, a3: v60);
      if ( dispatch thunk of BinaryInteger.bitWidth.getter(a1: v60, a2: v61) < 65 )
      {
        v70 = dispatch thunk of static BinaryInteger.isSigned.getter(a1: v60, a2: v61);
        v71 = dispatch thunk of BinaryInteger._lowWord.getter(a1: v60, a2: v61);
        (*(void (__fastcall **)(void *, const Swift::Metadata *))(kind + 8))(a1: v64, a2: v60);
        if ( (v70 & 1) != 0 )
          v65 = (double)v71;
        else
          v65 = (double)(unsigned __int64)v71;
      }
      else
      {
        sub_A739C();
        sub_A73F0();
        static BinaryFloatingPoint<>._convert<A>(from:)(a1: v2 + 696, a2: v64);
        (*(void (__fastcall **)(void *, const Swift::Metadata *))(kind + 8))(a1: v64, a2: v60);
        v65 = *(double *)(v2 + 696);
      }
      v72 = *(_QWORD *)(v2 + 712);
      swift_task_dealloc(ptr: v64);
      __swift_destroy_boxed_opaque_existential_0(container: (void *)(v2 + 16));
      static OS_dispatch_queue.SchedulerTimeType.Stride.seconds(_:)(a1: v65);
      v73 = (void *)(v72 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_continuityDevicePrimitives);
      v75 = *(const Swift::Metadata **)(v72
                                      + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_continuityDevicePrimitives
                                      + 24);
      v74 = *(_QWORD *)(v72 + OBJC_IVAR____TtC18ScreenContinuityUI14MainSceneModel_continuityDevicePrimitives + 32);
      __swift_project_boxed_opaque_existential_1(buffer: v73, metadata: v75);
      v76 = swift_task_alloc(size: async function pointer to ContinuityDevicePrimitives.currentContinuityDeviceInfo(timeout:)[1]);
      *(_QWORD *)(v2 + 976) = v76;
      *v76 = v2;
      v76[1] = sub_79550;
      if ( ((v77 ^ (2 * v77)) & 0x4000000000000000LL) != 0 )
        __break(0xC471u);
      return ContinuityDevicePrimitives.currentContinuityDeviceInfo(timeout:)(
               a1: *(_QWORD *)(v2 + 824),
               a2: *(_QWORD *)(v2 + 848),
               a3: v75,
               a4: v74);
    }
    *(_QWORD *)(v2 + 256) = 7;
    *(_QWORD *)(v2 + 264) = 0;
    *(_QWORD *)(v2 + 272) = 0;
    *(_QWORD *)(v2 + 280) = 0;
    *(_BYTE *)(v2 + 288) = 10;
    v68 = swift_task_alloc(size: 0x200u);
    *(_QWORD *)(v2 + 1072) = v68;
    *v68 = v2;
    v68[1] = sub_7B6C0;
    v67 = v2 + 256;
  }
  else
  {
    *(_QWORD *)(v2 + 216) = 6;
    *(_QWORD *)(v2 + 232) = 0;
    *(_QWORD *)(v2 + 240) = 0;
    *(_QWORD *)(v2 + 224) = 0;
    *(_BYTE *)(v2 + 248) = 10;
    v66 = swift_task_alloc(size: 0x200u);
    *(_QWORD *)(v2 + 1080) = v66;
    *v66 = v2;
    v66[1] = sub_7B8F8;
    v67 = v2 + 216;
  }
  if ( ((v77 ^ (2 * v77)) & 0x4000000000000000LL) != 0 )
    __break(0xC471u);
  return sub_88EEC(a1: v67, a2: 0);
}
```

```c
void __swiftcall sub_508B0(__int64 a1, __int64 a2, char a3, __int64 a4)
{
  os_log_s *v8; // x19
  os_log_type_t v9; // w20
  _BOOL4 v10; // w0
  char *v11; // x23
  void *v12; // x24
  __int64 v13; // x0
  void *v14; // x1
  void *v15; // x21
  void *v16; // x0
  void *v17; // x25
  __int64 v18; // x0
  void *v19; // x1
  void *v20; // x21
  void *v21; // [xsp+8h] [xbp-48h] BYREF
  __int64 vars8; // [xsp+58h] [xbp+8h]

  v8 = (os_log_s *)Logger.logObject.getter(a1);
  v9 = (unsigned __int8)static os_log_type_t.default.getter();
  v10 = os_log_type_enabled(oslog: v8, type: v9);
  if ( (a3 & 1) != 0 )
  {
    if ( v10 )
    {
      v11 = (char *)swift_slowAlloc(bytes: 0x16u, alignMask: 0xFFFFFFFFFFFFFFFFLL);
      v12 = swift_slowAlloc(bytes: 0x20u, alignMask: 0xFFFFFFFFFFFFFFFFLL);
      v21 = v12;
      *(_DWORD *)v11 = 134349314;
      *(_QWORD *)(v11 + 4) = a1;
      *((_WORD *)v11 + 6) = 2082;
      v13 = BringupStep.rawValue.getter(a1: a4);
      v15 = v14;
      *(_QWORD *)(v11 + 14) = sub_5600C(a1: v13, a2: v14, a3: &v21);
      swift_bridgeObjectRelease(value: v15);
      _os_log_impl(
        dso: &dword_0,
        log: v8,
        type: v9,
        format: "%{public}lu. %{public}s",
        buf: (uint8_t *)v11,
        size: 0x16u);
      __swift_destroy_boxed_opaque_existential_0(container: v12);
      v16 = v12;
LABEL_6:
      swift_slowDealloc(ptr: v16, bytes: 0xFFFFFFFFFFFFFFFFLL, alignMask: 0xFFFFFFFFFFFFFFFFLL);
      swift_slowDealloc(ptr: v11, bytes: 0xFFFFFFFFFFFFFFFFLL, alignMask: 0xFFFFFFFFFFFFFFFFLL);
      objc_release(v8);
      return;
    }
  }
  else if ( v10 )
  {
    v11 = (char *)swift_slowAlloc(bytes: 0x20u, alignMask: 0xFFFFFFFFFFFFFFFFLL);
    v17 = swift_slowAlloc(bytes: 0x20u, alignMask: 0xFFFFFFFFFFFFFFFFLL);
    v21 = v17;
    *(_DWORD *)v11 = 134349570;
    *(_QWORD *)(v11 + 4) = a1;
    *((_WORD *)v11 + 6) = 2050;
    *(_QWORD *)(v11 + 14) = a2;
    *((_WORD *)v11 + 11) = 2082;
    v18 = BringupStep.rawValue.getter(a1: a4);
    v20 = v19;
    *((_QWORD *)v11 + 3) = sub_5600C(a1: v18, a2: v19, a3: &v21);
    swift_bridgeObjectRelease(value: v20);
    _os_log_impl(
      dso: &dword_0,
      log: v8,
      type: v9,
      format: "%{public}lu.%{public}lu %{public}s",
      buf: (uint8_t *)v11,
      size: 0x20u);
    __swift_destroy_boxed_opaque_existential_0(container: v17);
    v16 = v17;
    goto LABEL_6;
  }
  if ( ((vars8 ^ (2 * vars8)) & 0x4000000000000000LL) != 0 )
    __break(0xC471u);
  objc_release(v8);
}
```

## The bring-up routine

Strip away the Swift “noise” and that function is doing this:

```c
sub_508B0(1, 1, 0, 0); // logs "1.1 Checking if Mac is supported"
if (!LocalDeviceInformationPrimitives.isDeviceSupported){ 
    sub_A1E5C(); exit(0);
}

sub_508B0(1, 2, 0, 1); // logs "1.2 Checking if Mac is eligible"
if (!OnenessDeviceEligibilityPrimitives.isDeviceEligible){
    sub_A211C(); // shows the alert
    exit(0);
}
```

`sub_508B0` is the function that logs with format `"%{public}lu.%{public}lu %{public}s"` (the `1.1` and `1.2` lines from the Console output). The eligibility verdict itself comes from `OnenessDeviceEligibilityPrimitives.isDeviceEligible`, and if that returns false the app shows the alert and exits. So that one property is the whole gate on the Mac side.

## Into ScreenSharingKit

Searching for `OnenessDeviceEligibilityPrimitives` shows that it is not defined inside `ScreenContinuityUI` at all, it is imported from the `ScreenSharingKit` private framework:

![screensharingkit.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/47ab042f2e929350.png)

![screensharingkit.png](https://noh.am/en/posts/dma-bypass/screensharingkit_hu_1eb8a57165fc20f6.webp)

The linked path is `/System/Library/PrivateFrameworks/ScreenSharingKit.framework/Versions/A/ScreenSharingKit`, but modern macOS ships system libraries inside the dyld shared cache, so the framework is not present on disk as a file. The cache itself lives at `/System/Volumes/Preboot/Cryptexes/OS/System/Library/dyld/`. You can extract a single image from it with `dyld_shared_cache_util` ([part of the open-source dyld](https://github.com/apple-oss-distributions/dyld)), but I prefer [`ipsw`](https://github.com/blacktop/ipsw):

```bash
% ipsw dyld extract /System/Volumes/Preboot/Cryptexes/OS/System/Library/dyld/dyld_shared_cache_arm64e /System/Library/PrivateFrameworks/ScreenSharingKit.framework/Versions/A/ScreenSharingKit -o ./extracted
   • Created extracted/ScreenSharingKit
```

Open the extracted binary in IDA Pro and search for `OnenessDeviceEligibilityPrimitives`. The interesting method is `OSEligibilityBackedOnenessDeviceEligibilityPrimitives.isDeviceEligible.getter()`:

```c
__int64 __swiftcall OSEligibilityBackedOnenessDeviceEligibilityPrimitives.isDeviceEligible.getter()
{
  _QWORD *v0; // x19
  __int64 v1; // x27
  __int64 v2; // x0
  __int64 v3; // x8
  char *v4; // x20
  __int64 v5; // x12
  char *v6; // x24
  int domain_answer; // w25
  __int64 v8; // x22
  void *v9; // x2
  char v10; // w21
  __int64 v11; // x0
  __int64 v12; // x0
  os_log_s *v13; // x23
  os_log_type_t v14; // w20
  char *v15; // x26
  __int64 v16; // x0
  __int64 v17; // x0
  os_log_type_t v18; // w24
  __int64 v20; // [xsp+0h] [xbp-70h] BYREF
  __int64 v21; // [xsp+8h] [xbp-68h] BYREF
  _QWORD v22[2]; // [xsp+10h] [xbp-60h] BYREF

  v22[1] = *MEMORY[0x279DD7FB8];
  v0 = (_QWORD *)sub_24FA5817C(a1: 0);
  v1 = *(v0 - 1);
  v2 = ((__int64 (*)(void))MEMORY[0x28262B6D0])();
  v4 = (char *)&v20 - ((v3 + 15) & 0xFFFFFFFFFFFFFFF0LL);
  MEMORY[0x28262B6D0](a1: v2);
  v6 = (char *)&v20 - v5;
  v21 = 0;
  v22[0] = 0;
  domain_answer = os_eligibility_get_domain_answer(a1: 27, a2: v22, a3: &v21, a4: 0, a5: 0);
  v8 = v22[0];
  v10 = sub_24F986F08(a1: v22[0], a2: &unk_2848586E0);
  if ( (v10 & 1) != 0 )
  {
    if ( qword_27FE341C0 != -1 )
      swift_once(predicate: &qword_27FE341C0, fn: sub_24F9BE6E8, context: v9);
    v11 = __swift_project_value_buffer(typeInfo: v0, object: &unk_27FE508C8);
    v12 = (*(__int64 (__fastcall **)(char *, __int64, _QWORD *))(v1 + 16))(a1: v6, a2: v11, a3: v0);
    v13 = (os_log_s *)sub_24FA5815C(a1: v12);
    v14 = (unsigned __int8)sub_24FA58AFC();
    if ( !os_log_type_enabled(oslog: v13, type: v14) )
    {
      v4 = v6;
      goto LABEL_12;
    }
    v15 = (char *)swift_slowAlloc(bytes: 0xCu, alignMask: 0xFFFFFFFFFFFFFFFFLL);
    *(_DWORD *)v15 = 134217984;
    *(_QWORD *)(v15 + 4) = v8;
    _os_log_impl(
      dso: &dword_24F91B000,
      log: v13,
      type: v14,
      format: "Device is eligible for iPhone Mirroring, answer %llu",
      buf: (uint8_t *)v15,
      size: 0xCu);
    v4 = v6;
    goto LABEL_10;
  }
  if ( qword_27FE341C0 != -1 )
    swift_once(predicate: &qword_27FE341C0, fn: sub_24F9BE6E8, context: v9);
  v16 = __swift_project_value_buffer(typeInfo: v0, object: &unk_27FE508C8);
  v17 = (*(__int64 (__fastcall **)(char *, __int64, _QWORD *))(v1 + 16))(a1: v4, a2: v16, a3: v0);
  v13 = (os_log_s *)sub_24FA5815C(a1: v17);
  v18 = (unsigned __int8)sub_24FA58B0C();
  if ( os_log_type_enabled(oslog: v13, type: v18) )
  {
    v15 = (char *)swift_slowAlloc(bytes: 0x12u, alignMask: 0xFFFFFFFFFFFFFFFFLL);
    *(_DWORD *)v15 = 67240448;
    *((_DWORD *)v15 + 1) = domain_answer;
    *((_WORD *)v15 + 4) = 2048;
    *(_QWORD *)(v15 + 10) = v8;
    _os_log_impl(
      dso: &dword_24F91B000,
      log: v13,
      type: v18,
      format: "Device is ineligible for iPhone Mirroring due to error %{public}d, answer %llu",
      buf: (uint8_t *)v15,
      size: 0x12u);
LABEL_10:
    swift_slowDealloc(ptr: v15, bytes: 0xFFFFFFFFFFFFFFFFLL, alignMask: 0xFFFFFFFFFFFFFFFFLL);
  }
LABEL_12:
  objc_release(v13);
  (*(void (__fastcall **)(char *, _QWORD *))(v1 + 8))(a1: v4, a2: v0);
  return v10 & 1;
}
```

Reduce that to pseudo-pseudo-code and you get:

```c
ret = os_eligibility_get_domain_answer(27, &answer, &error, 0, 0);
if (answer in {4, 1})
    os_log("Device is eligible for iPhone Mirroring, answer %llu", answer);
else
    os_log("Device is ineligible for iPhone Mirroring due to error %d, answer %llu", ret, answer);
return answer in {4, 1};
```

So the app asks domain `27` whether the Mac is eligible, and treats anything other than `ELIGIBLE` or `NOT_YET_AVAILABLE` as a no. Two questions left: what is domain `27`, and where does its answer actually come from?

## What is domain 27?

`os_eligibility_get_domain_answer` is a private Apple API exported by the `OSEligibility` framework and served by the [`eligibilityd` daemon](https://theapplewiki.com/wiki/Filesystem:/usr/libexec/eligibilityd). It is a generic “is this device allowed to do X here?” service shared by a lot of features, organised into numbered domains (most of them named after chemical elements for some reason). The entry point is:

```c
int os_eligibility_get_domain_answer(uint32_t domain,
                                     uint64_t *answer,
                                     uint64_t *error,
                                     uint64_t options,
                                     void *handler);
```

The `answer` is an `os_eligibility_answer_t`:

| value | name |
| --- | --- |
| 0   | `OS_ELIGIBILITY_ANSWER_INVALID` |
| 1   | `OS_ELIGIBILITY_ANSWER_NOT_YET_AVAILABLE` |
| 2   | `OS_ELIGIBILITY_ANSWER_NOT_ELIGIBLE` |
| 3   | `OS_ELIGIBILITY_ANSWER_MAYBE` |
| 4   | `OS_ELIGIBILITY_ANSWER_ELIGIBLE` |

Which explains the Console line. The `error 0` is the return value of the call (0 means the call itself succeeded), and the actual verdict is `answer 2`, i.e. `NOT_ELIGIBLE`.

The number `27` is not documented anywhere, but the library also exposes `os_eligibility_domain_for_name`, which returns the domain number for a name. So using `dlsym` we can check what domain `27` actually is:

```c
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>

int main(void) {
    dlopen("/System/Library/PrivateFrameworks/OSEligibility.framework/Versions/A/OSEligibility", RTLD_NOW);

    int (*domain_for_name)(const char *, uint32_t *) =
        dlsym(RTLD_DEFAULT, "os_eligibility_domain_for_name");

    uint32_t unused = 0;
    printf("%d\n", domain_for_name("OS_ELIGIBILITY_DOMAIN_IRON", &unused));
}
```

And it prints `27`. Domain `27` is `OS_ELIGIBILITY_DOMAIN_IRON`.

Iterating over all the names gives the full mapping:

```text
  0  OS_ELIGIBILITY_DOMAIN_INVALID
 24  OS_ELIGIBILITY_DOMAIN_VANADIUM
 25  OS_ELIGIBILITY_DOMAIN_CHROMIUM
 26  OS_ELIGIBILITY_DOMAIN_MANGANESE
 27  OS_ELIGIBILITY_DOMAIN_IRON
 28  OS_ELIGIBILITY_DOMAIN_COBALT
 29  OS_ELIGIBILITY_DOMAIN_NICKEL
 30  OS_ELIGIBILITY_DOMAIN_COPPER
 31  OS_ELIGIBILITY_DOMAIN_ZINC
...
122  OS_ELIGIBILITY_DOMAIN_GREYMATTER
```

So the gate behind iPhone Mirroring is the `IRON` domain. I confirmed that by calling `os_eligibility_get_domain_answer` directly:

```c
uint64_t answer = 0, error = 0;
int rc = os_eligibility_get_domain_answer(27, &answer, &error, 0, 0);
printf("rc=%d answer=%llu\n", rc, answer);
```

Same verdict as in the Console log:

```text
rc=0 answer=2
```

## Where the answer comes from

`os_eligibility_get_domain_answer` does not compute anything on the client side. It sends an XPC request to `eligibilityd`, which evaluates a policy from a set of **inputs**. The ones that matter here are:

| id  | input | filled by |
| --- | --- | --- |
| 1   | `OS_ELIGIBILITY_INPUT_COUNTRY_LOCATION` | `countryd` |
| 2   | `OS_ELIGIBILITY_INPUT_COUNTRY_BILLING` | `amsaccountsd` (iCloud / App Store / Music country) |
| 3   | `OS_ELIGIBILITY_INPUT_DEVICE_CLASS` | `eligibilityd` (`iPhone`, `iPad`, `Mac`, …) |

Each input has a status:

| value | name |
| --- | --- |
| 0   | `OS_ELIGIBILITY_INPUT_STATUS_NONE` |
| 1   | `OS_ELIGIBILITY_INPUT_STATUS_NOT_SET` |
| 2   | `OS_ELIGIBILITY_INPUT_STATUS_NOT_ELIGIBLE` |
| 3   | `OS_ELIGIBILITY_INPUT_STATUS_ELIGIBLE` |

The policies come from a MobileAsset (`com.apple.MobileAsset.OSEligibility.Parameters`), but when no asset is installed `eligibilityd` falls back to a configuration compiled into the binary (version 100 on my build). That fallback is a tree of constant Foundation objects stored in the `__objc_dictobj`, `__objc_arrayobj`, `__cfstring` and `__objc_intobj` sections.

The constant objects are plain C structures: a dictionary is `{isa, _, count, keys, values}`, an array is `{isa, count, elements}`, a string is `{isa, 0x7c8, char *, length}` and a number is `{isa, type, value}`. A short IDAPython script made by the clunker can walk them and rebuild the config as JSON:

```python
import ida_bytes, json

# isa values for this build
DICT, ARRAY = 0x100054f58, 0x100054f50
STR,  NUM   = 0x100054f30, 0x100054a38
q = ida_bytes.get_qword

def parse(ea):
    isa = q(ea)
    if isa == STR:
        return ida_bytes.get_bytes(q(ea + 0x10), q(ea + 0x18)).decode()
    if isa == NUM:
        return q(ea + 0x10)
    if isa == ARRAY:
        n, data = q(ea + 8), q(ea + 0x10)
        return [parse(q(data + 8 * i)) for i in range(n)]
    if isa == DICT:
        n, keys, values = q(ea + 0x10), q(ea + 0x18), q(ea + 0x20)
        return {parse(q(keys + 8 * i)): parse(q(values + 8 * i)) for i in range(n)}

cfg = parse(0x10004c1e8)  # root dictionary
print(json.dumps(cfg["Domains"]["27"], indent=2))
```

The result for domain `27` is:

```json
{
  "Default Answer": 2,
  "Policy": {
    "Class": "AndPolicy",
    "Parameters": {
      "Conditions": [
        {
          "Class": "InputPolicy",
          "Parameters": {
            "Args": [["iPhone", "Mac"]],
            "Input": 3,
            "Selector": "inArray:"
          }
        },
        "EUIneligibleBillingFallbackToLocation"
      ]
    }
  }
}
```

`EUIneligibleBillingFallbackToLocation` is defined in the `Policies` section:

```json
{
  "Class": "NotPolicy",
  "Parameters": {
    "Condition": {
      "Class": "AndPolicy",
      "Parameters": {
        "Conditions": [
          {
            "Class": "InputPolicy",
            "Parameters": {
              "Args": ["$EU"],
              "Input": 2,
              "NotSetAnswer": 4,
              "Selector": "inArray:"
            }
          },
          {
            "Class": "InputPolicy",
            "Parameters": {
              "Args": ["$EU"],
              "Input": 1,
              "Selector": "anyInArray:"
            }
          }
        ]
      }
    }
  }
}
```

Which reduces to:

```text
eligible = device_class in {iPhone, Mac}
        AND NOT (billing_country in $EU AND location_country in $EU)
```

`$EU` is a named list from the `Data` section of the config. On this version it contains the `27` member states plus the overseas territories that are part of the EU:

```text
AT AX BE BG CY CZ DE DK EE ES FI FR GF GP GR HR HU IE IT
LT LU LV MF MQ MT NL PL PT RE RO SE SI SK YT
```

Two details are worth noting:

-   `Default Answer: 2` means that if the policy cannot be evaluated, the domain returns not eligible.
-   `NotSetAnswer: 4` on the billing check means that if the billing country is unknown, the check is treated as satisfied.

## The state on my Mac

Now that I knew what to look for, the next step was to compare the policy against the actual state of my machine. The daemon stores its answers in `/private/var/db/os_eligibility/eligibility.plist`, and the raw inputs in `/private/var/db/eligibilityd/eligibility_inputs.plist`. On my machine, in France:

```bash
% plutil -p /private/var/db/os_eligibility/eligibility.plist | grep -A 8 IRON
  "OS_ELIGIBILITY_DOMAIN_IRON" => {
    "os_eligibility_answer_source_t" => 1
    "os_eligibility_answer_t" => 2
    "status" => {
      "OS_ELIGIBILITY_INPUT_COUNTRY_BILLING" => 2
      "OS_ELIGIBILITY_INPUT_COUNTRY_LOCATION" => 2
      "OS_ELIGIBILITY_INPUT_DEVICE_CLASS" => 3
    }
  }
```

The inputs decode to:

```json
{
  "OS_ELIGIBILITY_INPUT_COUNTRY_BILLING": {
    "countryCode": "FR",
    "iCloudCountryCode": "FR",
    "appStoreCountryCode": "FR",
    "musicCountryCode": "FR"
  },
  "OS_ELIGIBILITY_INPUT_COUNTRY_LOCATION": {
    "countryCodes": ["FR"]
  }
}
```

So: a Mac (`DEVICE_CLASS` is satisfied), France for both country inputs, and the two country inputs end up at 2 (`NOT_ELIGIBLE`) because of the `NotPolicy` inversion. `answer_t` is 2. Everything matches the policy.

## What actually blocks iPhone Mirroring

It is not the Mac model, not the iPhone model, and not the network. The check is:

```text
device_class in {iPhone, Mac}  AND  NOT (billing in EU AND location in EU)
```

The Mac is supported (the `1.1` check passed). The `1.2` check fails because both the billing country and the physical location are in the EU.

A few consequences:

-   A VPN will do nothing, since `COUNTRY_LOCATION` comes from `countryd`, which uses Wi-Fi, cell and GPS data, not the public IP of the VPN server.
-   Changing only the Apple Account country is enough. The two country conditions are `ANDed` inside a `NOT`, so you do not need both to be outside the EU.
-   Conversely, being physically outside the EU is enough even with an EU account.

## Can it be bypassed?

Since the answer is cached in a plist, the Mac-side check is remarkably easy to bypass. The file is root-owned and was protected by the `uchg` immutable flag on my system, so the patch has to clear that flag first. `/private/var/db/os_eligibility` is also TCC-protected, so you need a terminal with Full Disk Access. The core of the patch is:

```bash
plist=/private/var/db/os_eligibility/eligibility.plist
domain=OS_ELIGIBILITY_DOMAIN_IRON

chflags nouchg "$plist"
plutil -replace "$domain.os_eligibility_answer_t" -integer 4 "$plist"
plutil -replace "$domain.status.OS_ELIGIBILITY_INPUT_COUNTRY_BILLING" -integer 3 "$plist"
plutil -replace "$domain.status.OS_ELIGIBILITY_INPUT_COUNTRY_LOCATION" -integer 3 "$plist"
chflags uchg "$plist"
```

The next time the app asks for domain 27, it gets back `4`:

```text
rc=0 answer=4
```

and the app skips the alert and goes straight to the onboarding screen:

![working.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/83c2e28baf30eacc.png)

![working.png](https://noh.am/en/posts/dma-bypass/working_hu_8f2703f31807e1d8.webp)

That is the Mac side solved. The problem is that the Mac is only half of the pair.

## The iPhone still says no

Once the onboarding starts, the Mac asks the iPhone to pair. The iPhone has its own eligibility check, and on iOS 18+ the pairing is rejected as region-locked:

```log
default	22:35:45.300510+0200	iPhone Mirroring	TCC available 1, req 0 complete 0
debug	22:35:45.300679+0200	iPhone Mirroring	Sending XPC message <private>: <private>
info	22:35:45.300837+0200	iPhone Mirroring	Acquiring assertion: <RBSAssertionDescriptor| "AppNap adapter assertion" ID:(null) target:57683>
debug	22:35:45.422827+0200	iPhone Mirroring	Adding assertion 395-57683-148611 to dictionary
default	22:35:45.423542+0200	iPhone Mirroring	1.1 Checking if Mac is supported
default	22:35:45.423561+0200	iPhone Mirroring	1.2 Checking if Mac is eligible
debug	22:35:45.423943+0200	iPhone Mirroring	Device is eligible for iPhone Mirroring, answer 4
default	22:35:45.423959+0200	iPhone Mirroring	1.3 Checking if Mac is restricted by profile
...
default	22:35:45.424602+0200	iPhone Mirroring	2. Checking if iCloud is signed in
debug	22:35:45.425101+0200	iPhone Mirroring	BEGIN [2]: AccountsWithTypesWithPropertiesSync <private>: (null)
default	22:35:45.425436+0200	iPhone Mirroring	[0x15822ebc0] activating connection: mach=true listener=false peer=false name=com.apple.accountsd.accountmanager
debug	22:35:45.427922+0200	iPhone Mirroring	END [2] 0.002846s: AccountsWithTypesWithProperties <private>
default	22:35:45.427948+0200	iPhone Mirroring	3. Checking if WiFi is powered on
...
debug	22:35:45.458187+0200	iPhone Mirroring	Authorization state is 0
default	22:35:45.458542+0200	iPhone Mirroring	4. Checking if continuity feature is enabled
default	22:35:45.458585+0200	iPhone Mirroring	5. Checking if Replicator has a device paired
debug	22:35:45.458693+0200	iPhone Mirroring	Replicator paired device name: iBidule
default	22:35:45.458889+0200	iPhone Mirroring	6. Checking if device is on a supported software version
default	22:35:45.458987+0200	iPhone Mirroring	7. Checking that screen size metrics are available
debug	22:35:45.459104+0200	iPhone Mirroring	Unscaled size fetched is: (390.0, 844.0)
debug	22:35:45.459161+0200	iPhone Mirroring	Scaled size computed is: (300.0, 650.0)
debug	22:35:45.459300+0200	iPhone Mirroring	MainSceneModel.swift:1651 rotate(_:animate:) portrait
default	22:35:45.459434+0200	iPhone Mirroring	8. Checking that remote unlock pairing is supported
default	22:35:45.459443+0200	iPhone Mirroring	9. Checking for passcode/biometrics on Mac
default	22:35:48.304167+0200	iPhone Mirroring	Notifying client enablement for authentication failed for <private> error: Error Domain=com.apple.sharing.authentication Code=35 UserInfo={SFAutoUnlockManagerErrorBody=<private>, NSLocalizedDescription=<private>, SFAutoUnlockManagerErrorTitle=<private>}
debug	22:35:48.304330+0200	iPhone Mirroring	Failed to trust paired iPhone with error: Error Domain=com.apple.sharing.authentication Code=35 "Remote device threw an error: SFAuthenticationErrorCodeRegionLocked" UserInfo={SFAutoUnlockManagerErrorBody=Make sure your iPhone is turned on, unlocked at least once and nearby., NSLocalizedDescription=Remote device threw an error: SFAuthenticationErrorCodeRegionLocked, SFAutoUnlockManagerErrorTitle=Unable to Communicate with iPhone}
debug	22:35:48.304429+0200	iPhone Mirroring	Timeout of 60.0 seconds cancelled
...
default	22:35:48.308195+0200	iPhone Mirroring	Building payload for Error Domain=ScreenSharingKit.RemoteAuthenticationError Code=13
```

There it is, `SFAuthenticationErrorCodeRegionLocked`. The iPhone refuses to pair with the Mac because it is in the EU. The Mac-side patch made it through steps 1 to 9, but the iPhone’s own region check at the trust handshake rejects the pairing, and the app shows the alert:

![unable-to-connect.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/efc510df45431066.png)

![unable-to-connect.png](https://noh.am/en/posts/dma-bypass/unable-to-connect_hu_25b8af2f324d43b9.webp)

With the recent news in the jailbreak community, maybe it will be possible to patch the iPhone side as well. But for now, the Mac side is the only thing that can be fixed..

## Side note

Fun fact: according to [this diff](https://github.com/blacktop/ipsw-diffs/blob/8af66bf3a924930979237d896ee447f0f2684ac8/iOS/18_3_1_22D72__vs_18_4_22E5200s/DYLIBS/Sharing.md?plain=1#L242) in the `ipsw-diffs` repo, `SFAuthenticationErrorCodeRegionLocked` was only added in iOS 18.4. So on iOS 18.3 and below the iPhone might not check the region and might pair with any Mac. I haven’t tested that though.
