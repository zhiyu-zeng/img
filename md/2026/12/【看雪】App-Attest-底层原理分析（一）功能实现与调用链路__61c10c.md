---
title: 【看雪】App Attest 底层原理分析（一）功能实现与调用链路
source: https://bbs.kanxue.com/thread-293911.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-16T16:44:19+08:00
trace_id: 8f8f7de8-fc72-42f1-bf59-caa1ea04a2d2
content_hash: 8cff0a808029d95b99c36543f1def6bf8be5485b9c614d8b6fb80e2019fe0feb
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·iOS安全
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43875244-d011-816c-b950-c27f6c70e9dc
ioc: null
---

## AppAttest 的应用

AppAttest 主要涉及 3 个 API。

```objectivec
@interface DCAppAttestService : NSObject
- (void) generateKeyWithCompletionHandler:(void (^)(NSString *keyId, NSError *error)) completionHandler;
- (void) attestKey:(NSString *) keyId 
    clientDataHash:(NSData *) clientDataHash 
 completionHandler:(void (^)(NSData *attestationObject, NSError *error)) completionHandler;
- (void) generateAssertion:(NSString *) keyId 
            clientDataHash:(NSData *) clientDataHash 
         completionHandler:(void (^)(NSData *assertionObject, NSError *error)) completionHandler;
@end
```

## 生成 KeyId 分析

实线箭头表示调用或发送数据，虚线箭头表示返回值或回调。图中 `env` 表示运行环境， `reply` 是 XPC 回复， `handler` 是 App 传入的 completionHandler。Keychain 一栏标注的是读写记录的内部辅助函数。

```

  The "iframe" tag is not supported by your browser.
```

*图 1-1　创建密钥时的 XPC 请求与回调*

```objective-c
- (void)generateKeyWithCompletionHandler:(void (^)(NSString * _Nullable keyId,
                                                   NSError * _Nullable error))completionHandler {
    // 每次调用创建独立的 daemon connection（__block 变量，被回复 block 捕获）
    __block DCDeviceMetadataDaemonConnection *connection =
        [[DCDeviceMetadataDaemonConnection alloc] init];

    // 0x2093C97F0：NSXPCConnection 错误处理器
    void (^xpcErrorHandler)(NSError *) = ^(NSError *error) {
        // 代理连接失败：直接返回 DCErrorUnknownSystemFailure (0)
        completionHandler(nil, [NSError dc_errorWithCode:0]);
    };

    id<DCDeviceMetadataProtocol> proxy = [connection remoteObjectProxy:xpcErrorHandler];

    // 读取并校验 app 侧缓存的 UUID 字符串；可能为 nil
    NSString *appUUID = [self _loadAppUUID];

    // 0x2093C985C：XPC 回复 block
    [proxy appAttestationCreateKey:appUUID
                       completion:^(NSString *returnedUUID,
                                    NSString *keyId,
                                    NSError *internalError) {
        // 无论成功/失败，都先把服务端返回的 UUID 写回 NSUserDefaults
        [self _saveAppUUID:returnedUUID];

        NSError *dcError = [self _rewrapAsDCError:internalError];
        // 业务回调：返回 keyId（错误时为 nil）与 DCError
        completionHandler(keyId, dcError);

        // 每次调用结束关闭底层 XPC 连接
        [[connection connection] invalidate];
    }];
}


static NSString *const kAppUUIDDefaultsKey = @"com.apple.DC.AppAttestAppUUID";
// 0x2093C9450
// 注意：NSUUID 仅用于格式校验；返回值是 NSUserDefaults 中保存的原 NSString。
- (nullable NSString *)_loadAppUUID {
    NSString *stored = [[NSUserDefaults standardUserDefaults] stringForKey:kAppUUIDDefaultsKey];
    NSUUID *probe = [[NSUUID alloc] initWithUUIDString:stored];
    return probe ? stored : nil;
}

// 0x2093C94E8
- (void)_saveAppUUID:(nullable NSString *)uuidString {
    [[NSUserDefaults standardUserDefaults] setObject:uuidString forKey:kAppUUIDDefaultsKey];
}
```

`generateKeyWithCompletionHandler:` 先调用 `_loadAppUUID` ，从 NSUserDefaults 读取本地保存的 AppUUID。首次调用时，这个值可以为 `nil` 。发起 XPC 调用的是下面这段代码。

```objectivec
// 0x2093C985C：XPC 回复 block
[proxy appAttestationCreateKey:appUUID
                   completion:^(NSString *returnedUUID,
                                NSString *keyId,
                                NSError *internalError) {
    // 无论成功/失败，都先把服务端返回的 UUID 写回 NSUserDefaults
    [self _saveAppUUID:returnedUUID];

    NSError *dcError = [self _rewrapAsDCError:internalError];
    // 业务回调：返回 keyId（错误时为 nil）与 DCError
    completionHandler(keyId, dcError);

    // 每次调用结束关闭底层 XPC 连接
    [[connection connection] invalidate];
}];
```

`appAttestationCreateKey:completion:` 的回调有三个参数。 `returnedUUID` 由 `_saveAppUUID:` 写回 NSUserDefaults，App 的 completionHandler 只收到 KeyId 和转换后的错误。

### devicecheckd 接收创建请求

```objectivec
// - [DCClientHandler appAttestationCreateKey:completion:]
- (void)appAttestationCreateKey:(nullable NSString *)appUUID
                     completion:(void (^)(NSString * _Nullable,
                                          NSString * _Nullable,
                                          NSError * _Nullable))completion {
    audit_token_t callerToken = {};
    if (self.connection != nil) {
        callerToken = self.connection.auditToken;
    }

    // 交给 AppAttestInternal 实际执行
    AppAttest_AppAttestation_CreateKey(&callerToken, appUUID, completion);
}
```

`DCClientHandler` 从 XPC 连接取出调用 App 的 `auditToken` ，和 AppUUID、completion 一起传给 `AppAttest_AppAttestation_CreateKey` 。

### CreateKey 主流程

`AppAttestInternal.framework` ， `0x1F710DB2C` 。

```objective-c
// AppAttest_AppAttestation_CreateKey


// 0x1F710DB2C
// 真实参数：X0 = &audit_token_t, X1 = inputUUID (NSString *), X2 = reply block
void AppAttest_AppAttestation_CreateKey(const audit_token_t *callerToken,
                                        NSString *inputUUID,
                                        void (^reply)(NSString * _Nullable appUUID,
                                                      NSString * _Nullable keyId,
                                                      NSError * _Nullable error)) {
    reply = [reply copy];
    if (reply == nil) {
        return;
    }

    NSString *resolvedUUID = inputUUID; // 早期错误回传调用方传入的 UUID
    NSString *generatedKeyId = nil;
    NSError *error = nil;

    // 1) 设备基础能力：DeviceIdentityIsSupported
    if (!DeviceIdentityIsSupported()) {
        error = createAppAttestError("AppAttest_AppAttestation_CreateKey",
                                     167, -4, nil, @"Not supported");
        goto finish;
    }

    // 2) 仅允许受支持的 SPI 客户端进程
    if (!isSupportedSPIClient(&error)) {
        error = createAppAttestError("AppAttest_AppAttestation_CreateKey",
                                     172, -4, error, @"Client is not supported.");
        goto finish;
    }

    // 3) 检查 devicecheckd 自身 entitlement
    if (!AppAttest_Common_ValidateEntitlements(&error)) {
        goto finish;
    }

    // 4) 调用方应用资格
    if (!AppAttest_AppAttestation_IsEligibleApplication(callerToken)) {
        error = createAppAttestError("AppAttest_AppAttestation_CreateKey",
                                     182, -4, nil, @"Application not eligible");
        goto finish;
    }

    // 5) 生产/开发环境 (1 = production, 0 = development)
    int environment = generateEnvironmentByAppSigning(callerToken);

    // 6) 应用标识：idA = 应用自身 application-identifier，
    //    idB = 有效应用标识（App Clip 时为父应用标识）
    NSString *idA = nil;
    NSString *idB = nil;
    if (!extractApplicationIdentifiers(callerToken, &idA, &idB, &error)) {
        error = createAppAttestError("AppAttest_AppAttestation_CreateKey",
                                     191, -2, error,
                                     @"Unable to fetch application identifier");
        goto finish;
    }

    // 7) 从 keychain 解析该应用的 App UUID；没有则生成新的 UUID 字符串
    resolvedUUID = resolveAppUUIDKeychain(inputUUID, idA, idB);
    if (resolvedUUID == nil) {
        resolvedUUID = [[NSUUID UUID] UUIDString];
    }

    // 8) 在 Secure Enclave 生成 P-256 密钥对象 | 请求 Secure Enclave 生成一个新的 ECC 非对称密钥对，最终返回私钥对象引用
    NSError *keyError = nil;
    SecKeyRef key = createReferenceKeyBlob(/*providedAC*/ NULL,
                                           /*forceNonPKA*/ 0,
                                           &keyError);
    if (key == NULL) {
        error = createAppAttestError("AppAttest_AppAttestation_CreateKey",
                                     204, -3, keyError, @"Failed to create bik");
        goto finishWithResolvedUUID;
    }

    // 9) keyId = Base64(SHA256(公钥 X9.62 非压缩点))
    NSError *credError = nil;
    generatedKeyId = generateCredentialIdString(key, &credError); // keyId = Base64(SHA256(PublicKeyBytes))
    if (generatedKeyId == nil) {
        error = createAppAttestError("AppAttest_AppAttestation_CreateKey",
                                     210, -3, credError,
                                     @"Failed to generate credentialId");
        CFRelease(key);
        generatedKeyId = nil;
        goto finishWithResolvedUUID;
    }

    // 10) 把 SecKeyRef 以 kSecValueRef 存入 keychain（标签包含环境/UUID/应用标识/keyId）
    if (!saveCredentialKeychain(key, environment, resolvedUUID, idB, generatedKeyId)) {
        error = createAppAttestError("AppAttest_AppAttestation_CreateKey",
                                     215, -3, nil, @"Failed to store keychain");
        CFRelease(key);
        generatedKeyId = nil;
        goto finishWithResolvedUUID;
    }

    // 11) 如果解析出的 UUID 与传入的不是同一个对象，刷新 keychain 中的 App UUID 记录
    if (resolvedUUID != inputUUID) {
        if (!saveAppUUIDKeychain(resolvedUUID, idA, idB)) {
            error = createAppAttestError("AppAttest_AppAttestation_CreateKey",
                                         222, -3, nil,
                                         @"Failed to refresh appUUID keychain");
            // 注意：此时凭据已写入 keychain，但回包把 UUID 和 keyId 清空
            resolvedUUID = nil;
            generatedKeyId = nil;
            CFRelease(key);
            goto finish;
        }
    }

    CFRelease(key);

finishWithResolvedUUID:
    // key 已释放；保持 resolvedUUID / generatedKeyId 当前值
    ;
finish:
    // 失败时通常回传调用方传入的 UUID（若早期错误）；
    // 已经解析出新 UUID 的路径回传 resolvedUUID（除非 UUID 刷新失败被置 nil）
    if (error != nil) {
        os_log_debug(..., "CreateKey failed: %@", error);
    }
    reply(resolvedUUID, generatedKeyId, error);
}
```

`AppAttest_AppAttestation_CreateKey` 的处理过程可以分成三部分。

1.  检查当前进程和发起调用的 App 是否具备相应权限。
2.  取得应用标识和 AppUUID，创建密钥对，生成 KeyId。
3.  保存密钥引用与 KeyId 的对应关系，返回 AppUUID、KeyId 和错误信息。

### 权限检验

| 检查函数 | 核对的对象 |
| --- | --- |
| `DeviceIdentityIsSupported` | 设备身份能力 |
| `isSupportedSPIClient` | 当前执行内部接口的进程 |
| `AppAttest_Common_ValidateEntitlements` | 当前进程的签名权限 |
| `AppAttest_AppAttestation_IsEligibleApplication` | XPC 连接另一端的 App 是否具备应用记录 |

`SecTaskCreateFromSelf` 取得当前执行代码的进程，也就是 `devicecheckd` 。 `SecTaskCreateWithAuditToken` 使用 XPC 连接另一端的令牌，取得发起请求的 App。两次权限检查针对的对象不同。

#### 设备支持检查

App 在调用前可以读取 `DCAppAttestService.sharedService.isSupported` ，适用范围见 [Apple 的兼容性说明](https://developer.apple.com/documentation/devicecheck/dcappattestservice/issupported) 。在系统内部，AppAttestInternal 还会调用 DeviceIdentity 框架的 `DeviceIdentityIsSupported()` 。

```
0x1CCFEEBA0    MOV     W0, #1
0x1CCFEEBA4    RET

__int64 DeviceIdentityIsSupported()
{
    return 1;
}
```

在这份样本中，第一条指令把 1 写入返回值寄存器，第二条指令返回。通过这项检查后，系统还会分别检查进程权限、应用资格和密钥状态。

#### 当前进程检查

`isSupportedSPIClient()` 检查当前进程名是否在 App Attest 内部 API 的允许名单中。

| 进程名称 | 用途  |
| --- | --- |
| `devicecheckd` | Apple DeviceCheck 系统守护进程 |
| `AppAttestInternalSPITests-Runner` | App Attest 内部测试进程 |

```objectivec
// 0x1F710DF80
// 支持的进程白名单：["devicecheckd", "AppAttestInternalSPITests-Runner"]
BOOL isSupportedSPIClient(NSError **error) {
    static NSArray<NSString *> *supportedList;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        supportedList = @[ @"devicecheckd", @"AppAttestInternalSPITests-Runner" ];
    });

    NSString *processName = copy_current_process_name();
    if (processName == nil) {
        if (error) {
            *error = createAppAttestError("isSupportedSPIClient", 128, -1, nil,
                                          @"Failed to query process name.");
        }
        return NO;
    }

    if (![supportedList containsObject:processName]) {
        NSError *e = createAppAttestError(
            "isSupportedSPIClient", 133, -1, nil,
            @"%@ is not allowed to use this API.  Please refer to the header file for onboarding information.");
        os_log_error(..., "%@", e);
        if (error) {
            *error = e;
        }
        return NO;
    }
    return YES;
}
```

#### 进程权限检查

| Entitlement | 要求  | 用途  |
| --- | --- | --- |
| `com.apple.appattest.spi` | `@YES` | App Attest 内部接口权限 |
| `com.apple.security.attestation.access` | `@YES` | 安全证明相关访问权限 |

两个权限都要符合以下条件。

-   返回对象属于 `NSNumber` 类型。
-   `boolValue` 为 `YES` 。

任意一项检查失败，函数立即返回 `NO` 。

```objectivec
// 0x1F71059C8
BOOL AppAttest_Common_ValidateEntitlements(NSError **error) {
    SecTaskRef task = SecTaskCreateFromSelf(kCFAllocatorDefault);
    if (task == NULL) {
        if (error) {
            *error = createAppAttestError("AppAttest_Common_ValidateEntitlements",
                                          697, -1, nil,
                                          @"Failed to create self task.");
        }
        return NO;
    }

    CFErrorRef cfError = NULL;
    NSNumber *spi = (__bridge NSNumber *)SecTaskCopyValueForEntitlement(
        task, CFSTR("com.apple.appattest.spi"), &cfError);
    if (![spi isKindOfClass:[NSNumber class]] || !spi.boolValue) {
        if (error) {
            NSDictionary *info = @{ @"com.apple.appattest.spi": @YES };
            *error = createAppAttestError("AppAttest_Common_ValidateEntitlements",
                                          703, -5, (__bridge NSError *)cfError,
                                          @"Missing required entitlement");
            (void)info;
        }
        CFRelease(task);
        return NO;
    }

    NSNumber *access = (__bridge NSNumber *)SecTaskCopyValueForEntitlement(
        task, CFSTR("com.apple.security.attestation.access"), &cfError);
    if (![access isKindOfClass:[NSNumber class]] || !access.boolValue) {
        if (error) {
            *error = createAppAttestError("AppAttest_Common_ValidateEntitlements",
                                          709, -5, (__bridge NSError *)cfError,
                                          @"Missing required entitlement");
        }
        CFRelease(task);
        return NO;
    }

    CFRelease(task);
    return YES;
}
```

#### App 资格检查

`AppAttest_AppAttestation_IsEligibleApplication` 的四种返回情况如下。

| 条件  | 返回值 |
| --- | --- |
| 创建 SecTask 失败 | `NO` |
| 获取 Bundle 记录失败 | `NO` |
| 记录不属于 LSApplicationRecord | `NO` |
| 记录属于 LSApplicationRecord | `YES` |

```objective-c

// 0x1F710DA60
BOOL AppAttest_AppAttestation_IsEligibleApplication(const audit_token_t *callerToken) {
    SecTaskRef task = SecTaskCreateWithAuditToken(kCFAllocatorDefault, *callerToken);
    if (task == NULL) {
        return NO;
    }

    NSError *error = nil;
    LSBundleRecord *record = [LSBundleRecord bundleRecordForAuditToken:*callerToken
                                                                  error:&error];
    BOOL eligible = NO;
    if (record != nil) {
        // off_2191EFF50 对应的记录类型检查（应用记录）
        eligible = [record isKindOfClass:[LSApplicationRecord class]];
    }

    CFRelease(task);
    return eligible;
}
```

### 生成密钥与 KeyId

```

  The "iframe" tag is not supported by your browser.
```

*图 1-2　应用身份和密钥标识的用途*

1.  `generateEnvironmentByAppSigning(callerToken)` 根据 App 签名确定运行环境， `1` 为 production， `0` 为 development。
2.  `extractApplicationIdentifiers(callerToken, &idA, &idB, &error)` 取得 App 自身的标识和有效应用标识。
3.  `resolveAppUUIDKeychain(inputUUID, idA, idB)` 读取并校验 Keychain 中保存的 AppUUID。
4.  `createReferenceKeyBlob(NULL, 0, &keyError)` 创建密钥对，返回私钥引用。
5.  `generateCredentialIdString(key, &credError)` 根据公钥计算 KeyId。

#### 确定 App 运行环境

```objectivec
// 0x1F7109BF0
// 返回值：1 = production，0 = development
int generateEnvironmentByAppSigning(const audit_token_t *callerToken) {
    int environment = 0;

    NSError *error = nil;
    LSBundleRecord *record = [LSBundleRecord bundleRecordForAuditToken:*callerToken
                                                                  error:&error];

    if (record != nil && [record isKindOfClass:[LSApplicationRecord class]]) {
        if (!record.isProfileValidated) {
            environment = 1; // production
        } else if (record.isUPPValidated) {
            environment = 1; // production
        } else if (record.isBeta) {
            environment = 1; // production
        } else {
            environment = 0; // development / 开发签名
        }
    }

    // 再用调用方 entitlement 覆盖
    SecTaskRef task = SecTaskCreateWithAuditToken(kCFAllocatorDefault, *callerToken);
    if (task != NULL) {
        CFErrorRef cfError = NULL;
        NSString *envValue = (__bridge NSString *)SecTaskCopyValueForEntitlement(
            task,
            CFSTR("com.apple.developer.devicecheck.appattest-environment"),
            &cfError);
        if ([envValue isKindOfClass:[NSString class]]) {
            if ([envValue caseInsensitiveCompare:@"production"] == NSOrderedSame) {
                environment = 1;
            } else if ([envValue caseInsensitiveCompare:@"development"] == NSOrderedSame) {
                environment = 0;
            } else {
                os_log_debug(..., "unknown environment entitlement: %@", envValue);
            }
        }
        CFRelease(task);
    }

    return environment;
}
```

**执行流程**

1.  默认设置为开发环境 `0` 。
2.  通过 `callerToken` 获取调用 App 的 `LSApplicationRecord` 。
3.  根据签名相关属性初步判断环境。
4.  读取 App 的环境 Entitlement，覆盖初步判断结果。
5.  返回最终环境值。

**签名判断条件**

| 判断条件 | 环境  |
| --- | --- |
| `!isProfileValidated` | Production |
| `isUPPValidated` | Production |
| `isBeta` | Production |
| 以上均不满足 | Development |

**Entitlement 覆盖规则**

```
com.apple.developer.devicecheck.appattest-environment
```

| 字段值 | 最终环境 |
| --- | --- |
| `production` | 1   |
| `development` | 0   |
| 不存在或未知值 | 保留之前的判断结果 |

字符串比较不区分大小写。

**返回值**

| 返回值 | 含义  |
| --- | --- |
| `0` | Development（开发环境） |
| `1` | Production（生产环境） |

有效的环境权限值优先，其次看签名属性，默认使用开发环境。

`generateEnvironmentByAppSigning` 中的条件分成两组。第一组根据签名属性设置环境，第二组读取 `com.apple.developer.devicecheck.appattest-environment` 。以开发环境为例，签名判断得到 production，权限值为 development 时，最终返回 0。

```objectivec
// 0x1F7109BF0
// 返回值：1 = production，0 = development
int generateEnvironmentByAppSigning(const audit_token_t *callerToken) {
    int environment = 0;

    NSError *error = nil;
    LSBundleRecord *record = [LSBundleRecord bundleRecordForAuditToken:*callerToken
                                                                  error:&error];

    if (record != nil && [record isKindOfClass:[LSApplicationRecord class]]) {
        if (!record.isProfileValidated) {
            environment = 1; // production
        } else if (record.isUPPValidated) {
            environment = 1; // production
        } else if (record.isBeta) {
            environment = 1; // production
        } else {
            environment = 0; // development / 开发签名
        }
    }

    // 再用调用方 entitlement 覆盖
    SecTaskRef task = SecTaskCreateWithAuditToken(kCFAllocatorDefault, *callerToken);
    if (task != NULL) {
        CFErrorRef cfError = NULL;
        NSString *envValue = (__bridge NSString *)SecTaskCopyValueForEntitlement(
            task,
            CFSTR("com.apple.developer.devicecheck.appattest-environment"),
            &cfError);
        if ([envValue isKindOfClass:[NSString class]]) {
            if ([envValue caseInsensitiveCompare:@"production"] == NSOrderedSame) {
                environment = 1;
            } else if ([envValue caseInsensitiveCompare:@"development"] == NSOrderedSame) {
                environment = 0;
            } else {
                os_log_debug(..., "unknown environment entitlement: %@", envValue);
            }
        }
        CFRelease(task);
    }

    return environment;
}
```

#### 获取 App 标识

`extractApplicationIdentifiers()` 先校验当前进程的身份，再根据调用 App 的 Audit Token 提取 `idA` 和 `idB` 。

**执行流程**

1.  通过 `SecTaskCreateFromSelf()` 获取当前进程的安全任务对象。
2.  读取 `application-identifier` 和 `com.apple.appattest.daemoncheck` ，执行守护进程身份检查。
3.  通过 `callerToken` 获取原始调用 App 的 Bundle 记录。
4.  检查记录是否属于 `LSApplicationRecord` 。
5.  提取 Team ID、Bundle ID，构建 `idA` 和 `idB` 。
6.  成功返回 `YES` ，失败返回 `NO` 。

**返回的应用标识**

| 标识符 | 含义  |
| --- | --- |
| `idA` | 当前 App 自身的应用标识 |
| `idB` | 有效应用标识，App Clip 优先使用可解析的父应用标识 |

普通 App 的 `idA` 和 `idB` 通常相同。App Clip 能解析出父应用时， `idB` 取父应用的标识。查询 AppUUID 和保存凭据都要用到 `idB` 。

在普通的 Team ID 下，应用标识按 `TeamID.BundleID` 组合。下方辅助函数还保留了 Team ID 为空或为占位值时的分支。

```objective-c

// 0x1F710A194
BOOL extractApplicationIdentifiers(const audit_token_t *callerToken,
                                   NSString **outID1,
                                   NSString **outID2,
                                   NSError **error) {
    SecTaskRef selfTask = SecTaskCreateFromSelf(kCFAllocatorDefault);
    if (selfTask == NULL) {
        if (error) {
            *error = createAppAttestError("extractApplicationIdentifiers",
                                          606, -1, nil,
                                          @"Failed to create self task.");
        }
        return NO;
    }

    CFErrorRef cfError = NULL;
    NSString *selfAppID = (__bridge NSString *)SecTaskCopyValueForEntitlement(
        selfTask, CFSTR("application-identifier"), &cfError);
    if (selfAppID == nil) {
        if (error) {
            *error = createAppAttestError("extractApplicationIdentifiers",
                                          612, -1, (__bridge NSError *)cfError,
                                          @"Failed to query code signing identifier.");
        }
        CFRelease(selfTask);
        return NO;
    }

    NSNumber *daemonCheck = (__bridge NSNumber *)SecTaskCopyValueForEntitlement(
        selfTask, CFSTR("com.apple.appattest.daemoncheck"), &cfError);

    if ([daemonCheck isKindOfClass:[NSNumber class]] && !daemonCheck.boolValue) {
        // 显式允许（仅打日志）
    } else if (![@"com.apple.devicecheckd" isEqualToString:selfAppID]) {
        if (error) {
            *error = createAppAttestError("extractApplicationIdentifiers",
                                          622, -1, (__bridge NSError *)cfError,
                                          @"Failed to query code signing identifier..");
        }
        CFRelease(selfTask);
        return NO;
    }

    NSError *err = nil;
    LSBundleRecord *record = [LSBundleRecord bundleRecordForAuditToken:*callerToken
                                                                  error:&err];
    if (record == nil) {
        if (error) {
            *error = createAppAttestError("extractApplicationIdentifiers",
                                          650, -1, err,
                                          @"Failed to get bundle record");
        }
        CFRelease(selfTask);
        return NO;
    }

    // 原实现分别检查 off_2191EFF50 / off_2191EFF58 两类 bundle record：
    // 只有应用类型记录通过，扩展类型走 646 行 "not a watchOS Extension" 错误。
    if (![record isKindOfClass:[LSApplicationRecord class]]) {
        if (error) {
            *error = createAppAttestError("extractApplicationIdentifiers",
                                          646, -1, nil,
                                          @"Failed to get bundle record, not a watchOS Extension");
        }
        CFRelease(selfTask);
        return NO;
    }

    resolveAppAttestApplicationIdentifiersForApplicationRecord(record, outID1, outID2);
    CFRelease(selfTask);
    return YES;
}



// 0x1F7109F24
void resolveAppAttestApplicationIdentifiersForApplicationRecord(LSBundleRecord *record,
                                                                NSString **outID1,
                                                                NSString **outID2) {
    NSString *team = record.teamIdentifier;
    NSString *bundle = record.bundleIdentifier;

    // idA：当前应用自身标识
    *outID1 = buildAppAttestApplicationIdentifier(team, bundle);

    // App Clip：尝试用父应用标识替换 bundle
    LSApplicationRecord *appRecord = (LSApplicationRecord *)record;
    NSString *effectiveBundle = bundle;
    if (appRecord.appClipMetadata != nil) {
        for (NSString *parentAppIdentifier in appRecord.appClipMetadata.parentApplicationIdentifiers) {
            NSString *parentBundle = nil;
            // CPCopyBundleIdentifierAndTeamFromApplicationIdentifier(...)
            BOOL ok = CPCopyBundleIdentifierAndTeamFromApplicationIdentifier(
                (__bridge CFStringRef)parentAppIdentifier,
                (__bridge CFStringRef *)(void *)&parentBundle, // 参数类型按用途推断
                NULL);
            if (ok && parentBundle != nil) {
                NSError *error = nil;
                LSBundleRecord *parentRecord =
                    [LSBundleRecord bundleRecordWithBundleIdentifier:parentBundle
                                                   allowPlaceholder:NO
                                                              error:&error];
                if (parentRecord != nil) {
                    effectiveBundle = parentBundle;
                    break;
                }
            }
        }
    }

    // idB：有效应用标识（普通应用与 idA 相同；App Clip 为父应用标识）
    *outID2 = buildAppAttestApplicationIdentifier(team, effectiveBundle);
}

// 0x1F7109E7C
NSString *buildAppAttestApplicationIdentifier(NSString *teamIdentifier,
                                             NSString *bundleIdentifier) {
    if (teamIdentifier.length > 0 &&
        ![teamIdentifier isEqualToString:@"0000000000"]) {
        return [NSString stringWithFormat:@"%@.%@", teamIdentifier, bundleIdentifier];
    }
    return bundleIdentifier;
}
```

#### 读取和校验 AppUUID

`resolveAppUUIDKeychain()` 从 Keychain 中读取已有的 AppUUID，校验后决定能否复用。

**执行流程**

1.  根据 `idB` 构建 Keychain 查询标签。
2.  读取并解析已保存的 UUID 记录。
3.  校验应用标识、UUID 格式及兼容性。
4.  满足复用条件则返回已有 UUID，否则返回 `nil` 。

**存储格式**

| 格式  | 含义  |
| --- | --- |
| `UUID` | 旧版本格式 |
| `m:AppID:UUID` | 主应用 |
| `c:AppID:UUID` | App Clip |

**返回值**

| 返回值 | 后续处理 |
| --- | --- |
| `NSString *` | 复用已有 AppUUID |
| `nil` | 由调用方生成新的 AppUUID |

兼容性检查失败时会删除旧记录，随后由创建密钥的调用方决定是否生成新 UUID。

```objective-c

// 0x1F7108B74
// 读取并校验该应用已保存的 App UUID；不匹配/损坏时删除旧项并返回 nil。
static NSString *resolveAppUUIDKeychain(NSString *inputUUID,
                                        NSString *idA,
                                        NSString *idB) {
    // 关键点：
    //   label = "au:" + Base64(SHA256(UTF8(idB)))
    //   访问组 = com.apple.appattest.identities
    //   值格式 = "<m|c>:<idA 或父应用标识>:<UUID>"（兼容旧格式纯 UUID）
    //   其中 m = 主应用，c = App Clip
    //   校验存储中的应用标识与当前 idB、UUID 格式、以及是否与 inputUUID 一致；
    //   失败时调用 delete_keychain_data 删除旧记录并返回 nil，让调用方生成新 UUID。
    //
    // 可读流程：
    NSString *label = buildApplicationIdentifierKeychainLabel(idB);

    OSStatus status = -1;
    NSError *keychainError = nil;
    NSData *data = copy_keychain_data(kKeychainAccessGroup, label, &status, &keychainError);
    if (status != 0 || data == nil) {
        return nil;
    }

    NSString *stored = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (stored == nil) {
        return nil;
    }

    NSArray<NSString *> *parts = [stored componentsSeparatedByString:@":"];
    NSString *storedAppID = nil;
    NSString *storedUUID = nil;
    NSInteger appClass = 0;

    if (parts.count == 1) {
        // 旧格式：只有 UUID
        storedUUID = parts[0];
        appClass = 1;
    } else if (parts.count == 3) {
        if ([parts[0] isEqualToString:@"m"]) {
            appClass = 1;
        } else if ([parts[0] isEqualToString:@"c"]) {
            appClass = 2;
        } else {
            return nil;
        }

        NSUUID *uuid = [[NSUUID alloc] initWithUUIDString:parts[2]];
        if (![parts[1] hasPrefix:idB] || uuid == nil) {
            return nil;
        }
        storedAppID = parts[1];
        storedUUID = parts[2];
    } else {
        return nil;
    }

    if (appClass == 0 || storedUUID == nil) {
        return nil;
    }

    // 原函数还包含若干兼容性分支：
    //   - inputUUID != nil 且等于 storedUUID
    //   - idA 与 storedAppID 相等
    //   - appClass == 2 (App Clip) 的父应用标识处理
    //   - 不满足时删除 keychain item
    // 成功时返回可复用的 UUID 字符串，失败返回 nil。
    BOOL compatible = inputUUID == nil ||
                      [storedUUID isEqualToString:inputUUID] ||
                      (storedAppID != nil && [storedAppID isEqualToString:idA]) ||
                      appClass == 2;
    if (!compatible) {
        NSString *ignoredError = nil;
        delete_keychain_data(kKeychainAccessGroup, label, &ignoredError);
        return nil;
    }

    return storedUUID ?: inputUUID;
}

NSString *buildApplicationIdentifierKeychainLabel(NSString *appIdentifier) {
    // "au:" + Base64(SHA256(UTF8(appIdentifier)))
    NSData *data = [appIdentifier dataUsingEncoding:NSUTF8StringEncoding];
    NSData *digest = getSHA256(data);
    return [NSString stringWithFormat:@"%@%@",
            @"au:",
            [digest base64EncodedStringWithOptions:0]];
}
```

本次调用在 `resolveAppUUIDKeychain` 返回 `nil` 时生成一个新的 UUID。无论 UUID 是否复用，都会继续创建密钥对。

```
resolvedUUID = resolveAppUUIDKeychain(inputUUID, idA, idB);
if (resolvedUUID == nil) {
    resolvedUUID = [[NSUUID UUID] UUIDString];
}
```

#### 创建密钥对

```
NSError *keyError = nil;
SecKeyRef key = createReferenceKeyBlob(/*providedAC*/ NULL,
                                       /*forceNonPKA*/ 0,
                                       &keyError);
```

`createReferenceKeyBlob()` 在 Secure Enclave 中创建 ECC 密钥对，返回私钥引用。密钥类型和访问控制策略在调用 `SecKeyCreateRandomKey()` 前确定。

**执行流程**

1.  通过 `MGCopyAnswer("HasPKA")` 查询设备 PKA 能力。
2.  根据 `forceNonPKA` 决定密钥类型。
3.  根据运行环境创建或使用已有的访问控制策略。
4.  构建密钥属性字典。
5.  调用 `SecKeyCreateRandomKey()` 生成密钥。

**密钥属性**

| 属性  | 设置值 |
| --- | --- |
| `kSecAttrIsPermanent` | `NO` ，创建时不自动持久化 |
| `kSecAttrTokenID` | `SecureEnclave` |
| `kSecAttrKeyType` | `ECSECPrimeRandomPKA` 或 `ECSECPrimeRandom` |
| `kSecAttrAccessControl` | 访问控制策略 |

**返回值**

| 返回值 | 含义  |
| --- | --- |
| `SecKeyRef` | 新生成的私钥引用 |
| `NULL` | 创建失败 |

```objective-c

// 0x1F7106A10
// 返回 retained SecKeyRef；失败返回 NULL 并设置 *error。
SecKeyRef createReferenceKeyBlob(SecAccessControlRef providedAccessControl,
                                 BOOL forceNonPKA,
                                 NSError **error) {
    BOOL usePKA = NO;

    // 1) 查询 MGCopyAnswer("HasPKA")
    id pkaState = MGCopyAnswer(CFSTR("HasPKA"), NULL);
    if (![pkaState isKindOfClass:[NSNumber class]]) {
        if (error) {
            *error = createAppAttestError("createReferenceKeyBlob",
                                          43, -1, nil,
                                          @"Failed to retrieve PKA state.");
        }
        return NULL;
    }

    usePKA = [pkaState boolValue] && !forceNonPKA;

    // 2) access control：优先使用调用方提供的；否则按运行环境创建
    SecAccessControlRef accessControl = providedAccessControl
        ? CFRetain(providedAccessControl)
        : NULL;
    CFErrorRef cfError = NULL;

    if (accessControl == NULL) {
        if (isRunningInRootLaunchdContext() ||
            isRunningInRecovery() ||
            isRunningInDiagnosticsMode()) {
            accessControl = SecAccessControlCreate(kCFAllocatorDefault, &cfError);
            if (accessControl == NULL) {
                if (error) {
                    *error = createAppAttestError("createReferenceKeyBlob",
                                                  62, -1, (__bridge NSError *)cfError,
                                                  @"Failed to create access control.");
                }
                return NULL;
            }
            if (!SecAccessControlSetProtection(
                    accessControl,
                    kSecAttrAccessibleUntilReboot,
                    &cfError)) {
                if (error) {
                    *error = createAppAttestError("createReferenceKeyBlob",
                                                  66, -1, (__bridge NSError *)cfError,
                                                  @"Failed to set ACL protection to %@.");
                }
                CFRelease(accessControl);
                return NULL;
            }
        } else {
            // 0x40000000 = kSecAccessControlPrivateKeyUsage
            accessControl = SecAccessControlCreateWithFlags(
                kCFAllocatorDefault,
                kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
                0x40000000,
                &cfError);
            if (accessControl == NULL) {
                if (error) {
                    *error = createAppAttestError("createReferenceKeyBlob",
                                                  72, -1, (__bridge NSError *)cfError,
                                                  @"Failed to create access control (%@).");
                }
                return NULL;
            }
        }
    }

    // 3) SecKeyCreateRandomKey 属性
    //    kSecAttrIsPermanent = @NO：生成临时 SecKeyRef，随后由 keychain kSecValueRef 持久化
    id keyType = usePKA ? (__bridge id)kSecAttrKeyTypeECSECPrimeRandomPKA
                        : (__bridge id)kSecAttrKeyTypeECSECPrimeRandom;
    NSDictionary *attributes = @{
        (__bridge id)kSecAttrIsPermanent: @NO,
        (__bridge id)kSecAttrTokenID: (__bridge id)kSecAttrTokenIDSecureEnclave,
        (__bridge id)kSecAttrKeyType: keyType,
        (__bridge id)kSecAttrAccessControl: (__bridge id)accessControl,
    };

    SecKeyRef key = SecKeyCreateRandomKey((__bridge CFDictionaryRef)attributes,
                                          &cfError);
    if (key == NULL) {
        if (error) {
            *error = createAppAttestError("createReferenceKeyBlob",
                                          86, -1, (__bridge NSError *)cfError,
                                          @"Failed to create ref key.");
        }
    }

    CFRelease(accessControl);
    return key;
}
```

创建时 `kSecAttrIsPermanent` 为 `NO` 。AppAttestInternal 取得密钥引用后，再调用 `saveCredentialKeychain` 将它保存到 Keychain。

#### 从公钥计算 KeyId

```
NSError *credError = nil;
generatedKeyId = generateCredentialIdString(key, &credError); // keyId = Base64(SHA256(PublicKeyBytes))
```

`generateCredentialIdString()` 从私钥引用取得对应的公钥，按以下顺序计算 KeyId。

**执行流程**

1.  调用 `SecKeyCopyPublicKey()` 获取公钥。
2.  调用 `SecKeyCopyExternalRepresentation()` 获取公钥二进制数据。
3.  调用 `getSHA256()` 计算公钥摘要。
4.  对摘要进行 Base64 编码，返回 KeyId。

**计算公式**

```
KeyId = Base64(SHA256(PublicKeyBytes))
```

**数据长度**

| 数据  | 长度  |
| --- | --- |
| 公钥数据（标准 P-256 未压缩格式） | 65 字节 |
| SHA-256 摘要 | 32 字节 |
| Base64 编码后的 KeyId | 44 字符 |

```objective-c

// 0x1F7105D34
NSString *generateCredentialIdString(SecKeyRef key, NSError **error) {
    NSData *credentialId = generateCredentialId(key, error);
    if (credentialId == nil) {
        if (error) {
            *error = createAppAttestError("generateCredentialIdString",
                                          769, -1, nil,
                                          @"Failed to copy RK public key.");
        }
        return nil;
    }

    // 44 字符、末尾一个 '=' 的标准 Base64
    return [credentialId base64EncodedStringWithOptions:0];
}


// 0x1F7105C30
static NSData *generateCredentialId(SecKeyRef key, NSError **error) {
    SecKeyRef publicKey = SecKeyCopyPublicKey(key);
    if (publicKey == NULL) {
        if (error) {
            *error = createAppAttestError("generateCredentialId",
                                          739, -1, nil,
                                          @"Failed to copy RK public key.");
        }
        return nil;
    }

    CFErrorRef cfError = NULL;
    NSData *external = CFBridgingRelease(
        SecKeyCopyExternalRepresentation(publicKey, &cfError));
    CFRelease(publicKey);

    if (external == nil) {
        if (error) {
            *error = createAppAttestError("generateCredentialId",
                                          744, -1, (__bridge NSError *)cfError,
                                          @"Failed to encode RK public key as data.");
        }
        return nil;
    }

    return getSHA256(external);
}
```

`generateCredentialIdString` 成功后， `generatedKeyId` 保存公钥对应的标识， `key` 保存私钥引用。

| 函数  | 返回结果或写入内容 |
| --- | --- |
| `createReferenceKeyBlob` | 取得受 Secure Enclave 保护的密钥引用 |
| `generateCredentialIdString` | 从对应公钥计算出 KeyId |
| `saveCredentialKeychain` | 按环境、UUID、有效应用标识和 KeyId 保存密钥引用 |
| `saveAppUUIDKeychain` | 需要刷新 UUID 记录时，将 UUID 与应用标识关联起来 |

### 保存密钥引用与返回结果

1.  `saveCredentialKeychain(key, environment, resolvedUUID, idB, generatedKeyId)` 保存私钥引用。
2.  如果 AppUUID 需要更新，调用 `saveAppUUIDKeychain(resolvedUUID, idA, idB)` 保存应用标识和 UUID。
3.  `reply(resolvedUUID, generatedKeyId, error)` 将结果返回 XPC 客户端。

#### 保存私钥引用

**函数参数**

| 参数  | 含义  |
| --- | --- |
| `key` | Secure Enclave 私钥引用 |
| `environment` | 开发环境或生产环境 |
| `appUUID` | 应用 UUID |
| `appIdentifier` | 有效应用标识 `idB` |
| `keyId` | 公钥指纹标识符 |

**执行流程**

1.  调用 `buildKeychainLabel()` 构建密钥存储标签。
2.  调用 `store_keychain_item()` 保存密钥引用。
3.  删除相同标签的旧记录。
4.  通过 `SecItemAdd()` 将新的密钥引用写入 Keychain。
5.  根据返回状态判断是否保存成功。

**返回值**

| 返回值 | 含义  |
| --- | --- |
| `YES` | 保存成功， `status == 0` |
| `NO` | 保存失败 |

```objective-c

// 0x1F710AA04
BOOL saveCredentialKeychain(SecKeyRef key,
                            int environment,
                            NSString *appUUID,
                            NSString *appIdentifier,
                            NSString *keyId) {
    NSString *label = buildKeychainLabel(environment, appUUID, appIdentifier, keyId);

    NSError *error = nil;
    OSStatus status = store_keychain_item(key,
                                          kKeychainAccessGroup,
                                          label,
                                          &error);
    os_log_debug(..., "saveCredentialKeychain keyFailed? %d label=%@", status, label);
    return status == 0;
}


// 0x1F710AAC8
// label = "aa:" + Base64(SHA256(uuid)) + ("p"|"d")
//         + ":" + Base64(SHA256(idB))
//         + ":" + Base64(SHA256(keyId))
//         + ":rk"
NSString *buildKeychainLabel(int environment,
                             NSString *appUUID,
                             NSString *appIdentifier,
                             NSString *keyId) {
    NSString *envTag = (environment == 1) ? @"p" : @"d";

    NSData *uuidHash = getSHA256([appUUID dataUsingEncoding:NSUTF8StringEncoding]);
    NSData *appHash = getSHA256([appIdentifier dataUsingEncoding:NSUTF8StringEncoding]);
    NSData *keyHash = getSHA256([keyId dataUsingEncoding:NSUTF8StringEncoding]);

    return [NSString stringWithFormat:@"%@%@%@:%@:%@:%@",
            @"aa:",
            [uuidHash base64EncodedStringWithOptions:0],
            envTag,
            [appHash base64EncodedStringWithOptions:0],
            [keyHash base64EncodedStringWithOptions:0],
            @"rk"];
}
```

#### 保存 AppUUID

`saveAppUUIDKeychain()` 把 AppUUID 与应用标识一并写入 Keychain，供后续调用查询。

**函数参数**

| 参数  | 含义  |
| --- | --- |
| `uuidString` | 需要保存的 AppUUID |
| `idA` | 当前应用自身标识 |
| `idB` | 有效应用标识或父应用标识 |

**执行流程**

1.  检查参数类型及应用标识前缀关系，异常时记录日志。
2.  根据 `idB` 构建 Keychain 存储标签。
3.  根据 `idA` 和 `idB` 的长度判断应用类型。
4.  拼接存储内容并转换为 UTF-8 二进制数据。
5.  调用 `store_keychain_data()` 写入 Keychain。

**存储格式**

| 应用类型 | 存储内容 |
| --- | --- |
| 普通 App | `m:idA:UUID` |
| App Clip（ `idA` 比 `idB` 长） | `c:idA:UUID` |

```objective-c

// 0x1F71091CC
BOOL saveAppUUIDKeychain(NSString *uuidString, NSString *idA, NSString *idB) {
    if (![uuidString isKindOfClass:[NSString class]] ||
        ![idA isKindOfClass:[NSString class]] ||
        ![idB isKindOfClass:[NSString class]]) {
        os_log_debug(..., "saveAppUUIDKeychain: invalid input");
    }

    // 普通应用 idA == idB；App Clip 时 idA 比 idB 长且以 idB 为前缀
    if (![idA hasPrefix:idB]) {
        os_log_debug(..., "app identifier prefix mismatch");
    }

    NSString *label = buildApplicationIdentifierKeychainLabel(idB);
    NSString *appClass = @"m";
    if (idA.length > idB.length) {
        appClass = @"c";
    }

    NSString *value = [NSString stringWithFormat:@"%@:%@:%@", appClass, idA, uuidString];
    NSData *data = [value dataUsingEncoding:NSUTF8StringEncoding];

    NSError *error = nil;
    OSStatus status = store_keychain_data(kKeychainAccessGroup, label, data, &error);
    os_log_debug(..., "saveAppUUIDKeychain - (%s) - %@ - (%@)",
                 status == 0 ? "SUCCESS" : "FAILED", label, value);
    return status == 0;
}

NSString *buildApplicationIdentifierKeychainLabel(NSString *appIdentifier) {
    // "au:" + Base64(SHA256(UTF8(appIdentifier)))
    NSData *data = [appIdentifier dataUsingEncoding:NSUTF8StringEncoding];
    NSData *digest = getSHA256(data);
    return [NSString stringWithFormat:@"%@%@",
            @"au:",
            [digest base64EncodedStringWithOptions:0]];
}
```

#### 返回 KeyId

```objectivec
// 11) 如果解析出的 UUID 与传入的不是同一个对象，刷新 keychain 中的 App UUID 记录
if (resolvedUUID != inputUUID) {
    if (!saveAppUUIDKeychain(resolvedUUID, idA, idB)) {
        error = createAppAttestError("AppAttest_AppAttestation_CreateKey",
                                     222, -3, nil,
                                     @"Failed to refresh appUUID keychain");
        // 注意：此时凭据已写入 keychain，但回包把 UUID 和 keyId 清空
        resolvedUUID = nil;
        generatedKeyId = nil;
        CFRelease(key);
        goto finish;
    }
}

CFRelease(key);
```

凭据和 AppUUID 分两次写入。 `saveCredentialKeychain` 成功后，如果还需刷新 AppUUID 而刷新失败，函数会清空准备返回的 UUID 和 KeyId。此时 App 收到错误，Keychain 中已经写入了凭据。

```
reply(resolvedUUID, generatedKeyId, error);
```

App 端的 reply block 先更新本地 AppUUID，再把 KeyId 返回给调用方。

## 密钥证明 attestKey 分析

图中 `key` 是私钥引用， `idB` 是有效应用标识。 `algorithm` 表示 `kSecKeyAlgorithmECDSASignatureMessageX962SHA256` 。函数调用列出主要数据参数，省略部分错误输出参数。

```

  The "iframe" tag is not supported by your browser.
```

*图 1-3　attestKey 密钥证明调用时序*

### App 调用 attestKey

创建密钥后，App 持有 44 个字符的 KeyId， `devicecheckd` 能凭它在 Keychain 中找到私钥引用。业务服务器此时还没有可用于验签的公钥。

注册时，业务服务器先下发一次性 challenge。App 计算它的 SHA-256 摘要，连同 KeyId 一起传给 `-[DCAppAttestService attestKey:clientDataHash:completionHandler:]` 。系统向 Apple 申请密钥证明，App 再把回调中的证明对象交给业务服务器验证。

[Apple 的示例](https://developer.apple.com/documentation/DeviceCheck/establishing-your-app-s-integrity) 直接对 challenge 的原始字节求摘要，代码中的 `challengeData` 就是这段数据。

```
NSData *clientDataHash = getSHA256(challengeData);

[[DCAppAttestService sharedService] attestKey:keyId
                              clientDataHash:clientDataHash
                           completionHandler:^(NSData *attestationObject, NSError *error) {
    // 成功后，App 将 keyId 和 attestationObject 交给业务服务器
}];
```

**参数和返回值**

| 参数  | 来源  | 用途  |
| --- | --- | --- |
| `keyId` | 上一步 generateKey 的回调 | 找到已经生成的密钥 |
| `clientDataHash` | App 根据业务服务器下发的一次性 challenge 计算 | 将证明和这一次请求关联起来 |
| `attestationObject` | attestKey 成功回调 | App 将这份二进制数据交给业务服务器验证 |

### attestKey 的 XPC 调用

```objectivec
// 0x2093C9924
- (void)attestKey:(NSString *)keyId
   clientDataHash:(NSData *)clientDataHash
 completionHandler:(void (^)(NSData * _Nullable attestationObject,
                             NSError * _Nullable error))completionHandler {
    // __block 变量被回复 block 捕获，调用结束 invalidate 底层 XPC 连接
    __block DCDeviceMetadataDaemonConnection *connection =
        [[DCDeviceMetadataDaemonConnection alloc] init];

    // 0x2093C9B08  XPC 代理连接失败
    void (^xpcErrorHandler)(NSError *) = ^(NSError *error) {
        completionHandler(nil, [NSError dc_errorWithCode:0]); // DCErrorUnknownSystemFailure
    };

    id<DCDeviceMetadataProtocol> proxy = [connection remoteObjectProxy:xpcErrorHandler];

    // 本地读不到时传 nil，由服务端校验并解析
    NSString *appUUID = [self _loadAppUUID];

    // 0x2093C9B74  XPC 回复 (attestationObject, error)
    [proxy appAttestationAttestKey:appUUID
                             keyId:keyId
                    clientDataHash:clientDataHash
                        completion:^(NSData *attestationObject, NSError *internalError) {
        NSError *dcError = [self _rewrapAsDCError:internalError];
        completionHandler(attestationObject, dcError);
        [[connection connection] invalidate];
    }];
}
```

公开接口只接收 KeyId 和 `clientDataHash` 两项业务参数。框架调用 `_loadAppUUID` ，从 NSUserDefaults 读出创建密钥时保存的 AppUUID，作为第三项数据发往 `devicecheckd` 。

```objectivec
NSString *appUUID = [self _loadAppUUID];

// 0x2093C9B74  XPC 回复 (attestationObject, error)
[proxy appAttestationAttestKey:appUUID
                         keyId:keyId
                clientDataHash:clientDataHash
                    completion:^(NSData *attestationObject, NSError *internalError) {
    NSError *dcError = [self _rewrapAsDCError:internalError];
    completionHandler(attestationObject, dcError);
    [[connection connection] invalidate];
}];
```

回复 block 只返回 `attestationObject` 和 `internalError` ，这次无需调用 `_saveAppUUID:`。

### devicecheckd 接收证明请求

```objectivec
// 0x100002788
- (void)appAttestationAttestKey:(nullable NSString *)appUUID
                          keyId:(NSString *)keyId
                 clientDataHash:(NSData *)clientDataHash
                     completion:(void (^)(NSData * _Nullable,
                                          NSError * _Nullable))completion {
    audit_token_t callerToken = {};
    if (self.connection != nil) {
        // 私有 auditToken 访问器  取调用进程的 32 字节 audit token
        callerToken = self.connection.auditToken;
    }

    AppAttest_AppAttestation_AttestKey(&callerToken, appUUID, keyId,
                                       clientDataHash, completion);
}
```

`DCClientHandler` 再次从 XPC 连接取得 App 的 `auditToken` ，连同三个参数和回调一起传给 AppAttestInternal。应用标识和运行环境仍根据调用方身份确定。

### AttestKey 主流程

`AppAttestInternal.framework` ， `0x1F710E0B0` 。还原代码中 `fail` 表示构造内部错误并调用 `completion(nil, error)` 。

```objectivec
// 0x1F710E0B0
void AppAttest_AppAttestation_AttestKey(const audit_token_t *callerToken,
                                        NSString *inputAppUUID,
                                        NSString *keyId,
                                        NSData *clientDataHash,
                                        void (^completion)(NSData *, NSError *)) {
    if (!completion) return;
    NSError *error = nil;

    if (!DeviceIdentityIsSupported()) return fail(-4, @"Not supported");
    if (!isSupportedSPIClient(&error)) return fail(-4, @"Client is not supported.");
    if (!AppAttest_Common_ValidateEntitlements(&error)) return completion(nil, error);
    if (!AppAttest_AppAttestation_IsEligibleApplication(callerToken))
        return fail(-4, @"Application not eligible");

    int environment = generateEnvironmentByAppSigning(callerToken);
    NSString *idA = nil, *idB = nil;
    if (!extractApplicationIdentifiers(callerToken, &idA, &idB, &error))
        return fail(-2, @"Unable to fetch application identifier");

    NSString *uuid = resolveAppUUIDKeychain(inputAppUUID, idA, idB);
    if (!uuid) return fail(-2, @"Invalid appUUID");
    if (![keyId isKindOfClass:NSString.class]) return fail(-2, @"Invalid keyId");
    if (![clientDataHash isKindOfClass:NSData.class] || clientDataHash.length >= 0x21)
        return fail(-2, @"Invalid clientDataHash");

    SecKeyRef key = loadCredentialKeychain(environment, uuid, idB, keyId);
    if (!key) return fail(-3, @"Failed to load keychain");

    NSNumber *counter = loadAssertionCounterKeychain(environment, uuid, idB, keyId);
    if (counter && counter.intValue >= 2) {
        CFRelease(key);
        return fail(-3, @"Key already used, cannot be reattested.");
    }

    // 注意这里传给 authData 的是 @0
    NSData *authData = createAppAttestationAuthenticatorDataFull(
        environment, idB, @0, key, &error);
    if (!authData) {
        CFRelease(key);
        return fail(-3, @"Failed to generate authenticator data");
    }

    // type = 0，进入 App Attestation 分支
    AppAttest_Common_AttestKey(0, environment, idB, key, authData, clientDataHash,
        ^(NSDictionary *response, NSError *requestError) {
            // 0x1F710E72C，下面展开这段回调
            __AppAttest_AppAttestation_AttestKey_block_invoke(
                environment, uuid, idB, keyId, authData, completion, response, requestError);
        });
    CFRelease(key);
}
```

从读取密钥到返回证明，主函数依次完成四步。

1.  检验权限，根据 KeyId 找到前面保存的私钥引用和计数器。
2.  根据 App ID、公钥和运行环境构造完整的 `authData` 。
3.  将 `authData` 和 `clientDataHash` 关联起来，生成设备证明材料，向 Apple 发起请求。
4.  解析返回的证书和收据，初始化计数器，生成 `attestationObject` 返回给 App。

#### 证明请求的权限和参数校验

```kotlin
if (!DeviceIdentityIsSupported()) return fail(-4, @"Not supported");
if (!isSupportedSPIClient(&error)) return fail(-4, @"Client is not supported.");
if (!AppAttest_Common_ValidateEntitlements(&error)) return completion(nil, error);
if (!AppAttest_AppAttestation_IsEligibleApplication(callerToken))
    return fail(-4, @"Application not eligible");

int environment = generateEnvironmentByAppSigning(callerToken);
NSString *idA = nil, *idB = nil;
if (!extractApplicationIdentifiers(callerToken, &idA, &idB, &error))
    return fail(-2, @"Unable to fetch application identifier");

NSString *uuid = resolveAppUUIDKeychain(inputAppUUID, idA, idB);
if (!uuid) return fail(-2, @"Invalid appUUID");
if (![keyId isKindOfClass:NSString.class]) return fail(-2, @"Invalid keyId");
if (![clientDataHash isKindOfClass:NSData.class] || clientDataHash.length >= 0x21)
    return fail(-2, @"Invalid clientDataHash");
```

§extractApplicationIdentifiers§ 分别返回 §idA§ 和 §idB§。§resolveAppUUIDKeychain§ 需要这两个标识，读取密钥和计数记录时使用 §idB§。

| 标识符 | 含义  |
| --- | --- |
| `idA` | 当前 App 自身的应用标识 |
| `idB` | 有效应用标识，App Clip 优先使用可解析的父应用标识 |

证明阶段要求 UUID 已经存在。 `resolveAppUUIDKeychain` 返回 `nil` 时，调用以 `Invalid appUUID` 结束。

`clientDataHash` 在这个版本中的判断是 `NSData` 且长度小于 `0x21` 。这是本地代码的上限检查，App 按接口约定传入 SHA-256 计算出的 32 字节摘要。

#### 根据 KeyId 读取私钥引用和计数器

密钥引用和断言计数在 Keychain 中分开保存。

```
SecKeyRef key = loadCredentialKeychain(environment, resolvedUUID, idB, keyId);
NSNumber *counter = loadAssertionCounterKeychain(environment, resolvedUUID, idB, keyId);
```

两次查询使用相同的环境、UUID、应用标识和 KeyId。第一项返回 `SecKeyRef` ，第二项返回 `NSNumber` 。区别在于生成 Keychain 标签时追加的后缀。

| 函数  | 地址  | 标签后缀 | 读取或保存的数据 |
| --- | --- | --- | --- |
| `loadCredentialKeychain` | `0x1F710AC78` | `rk` | 密钥引用 |
| `loadAssertionCounterKeychain` | `0x1F710B03C` | `ct` | 解档得到的计数值 |
| `saveAssertionCounterKeychain` | `0x1F710AF24` | `ct` | 归档后的计数值 |

计数记录则可以为空。首次申请证明时，设备还没有保存过断言计数。

```
NSNumber *counter = loadAssertionCounterKeychain(environment, uuid, idB, keyId);
if (counter && counter.intValue >= 2) {
    CFRelease(key);
    return fail(-3, @"Key already used, cannot be reattested.");
}
```

| 读取结果 | 本地处理 |
| --- | --- |
| 没有读到计数 | 继续构造证明，首次证明时可以出现这种情况 |
| `intValue` 为 0 或 1 | 通过这项检查 |
| `intValue >= 2` | 直接返回内部错误 -3，不再发起证明请求 |

读取旧计数是为了判断密钥的使用状态。本次证明使用的 `authData` 中，计数固定为 0。通过本地检查也不能保证 Apple 会再次签发证明。

#### 生成 authData

```
// 注意这里传给 authData 的是 @0
NSData *authData = createAppAttestationAuthenticatorDataFull(
    environment, idB, @0, key, &error);
if (!authData) {
    CFRelease(key);
    return fail(-3, @"Failed to generate authenticator data");
}
```

`createAppAttestationAuthenticatorDataFull` 使用运行环境、有效应用标识和凭据密钥生成认证数据。这里传入的计数为 `@0` 。

#### 发起密钥证明请求

```
// type = 0，进入 App Attestation 分支
AppAttest_Common_AttestKey(0, environment, idB, key, authData, clientDataHash,
    ^(NSDictionary *response, NSError *requestError) {
        // 0x1F710E72C，下面展开这段回调
        __AppAttest_AppAttestation_AttestKey_block_invoke(
            environment, uuid, idB, keyId, authData, completion, response, requestError);
    });
```

`AppAttest_Common_AttestKey()` 位于 `0x1F7104604` 。App Attest 使用 `type = 0` 分支，先组装证明请求，成功后再发送。

```
// 生成证明请求需要的字典
NSDictionary *requestDict = createAnonymousAttestationRequest(
    0, environment, idB, credentialKey, authData, clientDataHash, &error);

// 成功后向 Apple 发起请求
if (requestDict) {
    AppAttest_Common_AttestKeyRequest(0, environment, requestDict,
                                      credentialKey, completion, 60.0);
}
```

`createAnonymousAttestationRequest` 根据 `authData` 和 `clientDataHash` 计算摘要，向 DeviceIdentity 请求设备证明字典。如果这一步失败，系统不会发送 HTTP 请求。收到 Apple 的响应后， `0x1F710E72C` 处的 block 负责解析返回值。

#### 保存计数器并返回证明对象

```

  The "iframe" tag is not supported by your browser.
```

*图 1-4　证明计数与首次断言计数*

```objectivec
// 0x1F710E72C，省略响应字典和字段类型检查
NSData *receipt = [[NSData alloc] initWithBase64EncodedString:
    response[@"attestationDataReceipt"] options:NSDataBase64DecodingIgnoreUnknownCharacters];
NSData *pem = [[NSData alloc] initWithBase64EncodedString:
    response[@"certs"] options:NSDataBase64DecodingIgnoreUnknownCharacters];

NSArray *certs = lockcrypto_decode_pems(pem, @"CERTIFICATE", &error);
if (error) return completion(nil, error);
if (certs.count != 2) return fail(-3, @"The received cert chain length must be 2!");

// 0x1F710E8C0，先保存第一次断言要用的计数
if (!saveAssertionCounterKeychain(@1, environment, uuid, idB, keyId))
    return fail(-3, @"Unable to set counter for authenticator data");

// 0x1F710E8DC，使用前面生成的同一份 authData
NSData *object = generateAttestationObject(authData, certs, receipt, &error);
completion(object, error);
```

证明对象里的计数仍为 0。写入 Keychain 的 1 留给第一次 `generateAssertion` 使用。这次写入早于最终的 CBOR 编码，因此即使 Keychain 已经有了计数，App 也可能还没收到证明对象。

`generateAttestationObject` 将本地生成的 `authData` 和 Apple 返回的证书、收据编码到一起。

`completion(object, error)` 将结果交给 `devicecheckd` 。App 侧的 XPC 回复 block 把 `attestationObject` 和转换后的错误传给 App。

## 生成断言 generateAssertion 分析

```

  The "iframe" tag is not supported by your browser.
```

*图 1-5　generateAssertion 生成断言调用时序*

### App 调用 generateAssertion

业务服务器验证证明并保存公钥后，用户开始查询订单 `10001` 。这次 App 把操作类型 `orderDetail` 、订单号和新下发的 challenge 编码成一份 JSON。

App 对这份 JSON 的原始字节计算 SHA-256，然后调用 `-[DCAppAttestService generateAssertion:clientDataHash:completionHandler:]` 。

```objectivec
// 业务示例，challenge 是服务器为本次请求下发的一次性随机字符串
NSError *error = nil;
NSDictionary *data = @{
    @"action":    @"orderDetail",
    @"orderId":   @"10001",
    @"challenge": challenge
};
NSData *clientData = [NSJSONSerialization dataWithJSONObject:data options:0 error:&error];
if (!clientData) return;

NSData *clientDataHash = getSHA256(clientData);
[[DCAppAttestService sharedService] generateAssertion:keyId
                                      clientDataHash:clientDataHash
                                   completionHandler:^(NSData *assertionObject, NSError *error) {
    // 成功后将 keyId、原始 clientData 及 assertionObject 交给业务服务器
}];
```

把订单号和 challenge 放进同一份 `clientData` ，签名就能同时关联这笔订单和这次请求。如果仅对 challenge 求摘要，订单号就不在签名覆盖的内容里。 `clientData` 的具体格式由 App 和业务服务器约定。

服务器需要对 App 计算摘要时使用的那份字节验签。把 JSON 解析后再序列化，空格和字段顺序都可能改变，所以 App 保留传给 `getSHA256` 的原始 NSData。

### generateAssertion 的 XPC 调用

```objectivec
// 0x2093C9C20
- (void)generateAssertion:(NSString *)keyId
           clientDataHash:(NSData *)clientDataHash
        completionHandler:(void (^)(NSData * _Nullable assertion,
                                     NSError * _Nullable error))completionHandler {
    // 每次调用创建独立的连接包装对象
    __block DCDeviceMetadataDaemonConnection *connection =
        [[DCDeviceMetadataDaemonConnection alloc] init];

    // 0x2093C9E04  XPC 代理错误 block
    void (^xpcErrorHandler)(NSError *) = ^(NSError *error) {
        completionHandler(nil, [NSError dc_errorWithCode:0]); // DCErrorUnknownSystemFailure
    };

    id<DCDeviceMetadataProtocol> proxy = [connection remoteObjectProxy:xpcErrorHandler];

    // 读取并校验本地 App UUID 字符串
    NSString *appUUID = [self _loadAppUUID];

    // 0x2093C9E70  XPC 回复 block
    [proxy appAttestationAssert:appUUID
                          keyId:keyId
                 clientDataHash:clientDataHash
                     completion:^(NSData *assertion, NSError *internalError) {
        NSError *dcError = [self _rewrapAsDCError:internalError];
        completionHandler(assertion, dcError);
        [[connection connection] invalidate];
    }];
}
```

`devicecheckd` 收到的仍是 AppUUID、KeyId 和 `clientDataHash` 。XPC 消息从 `appAttestationAttestKey:` 换成了 `appAttestationAssert:`。订单号和 challenge 只参与 App 内的摘要计算，XPC 没有单独传递这两个字段。

```objectivec
// 读取并校验本地 App UUID 字符串
NSString *appUUID = [self _loadAppUUID];

// 0x2093C9E70  XPC 回复 block
[proxy appAttestationAssert:appUUID
                      keyId:keyId
             clientDataHash:clientDataHash
                 completion:^(NSData *assertion, NSError *internalError) {
    NSError *dcError = [self _rewrapAsDCError:internalError];
    completionHandler(assertion, dcError);
    [[connection connection] invalidate];
}];
```

### devicecheckd 接收断言请求

```objectivec
// 0x100002834
- (void)appAttestationAssert:(nullable NSString *)appUUID
                       keyId:(NSString *)keyId
              clientDataHash:(NSData *)clientDataHash
                  completion:(void (^)(NSData * _Nullable,
                                       NSError * _Nullable))completion {
    audit_token_t callerToken = {};
    if (self.connection != nil) {
        callerToken = self.connection.auditToken;
    }

    AppAttest_AppAttestation_Assert(&callerToken, appUUID, keyId,
                                    clientDataHash, completion);
}
```

`DCClientHandler` 取得 `auditToken` 后，调用 `AppAttest_AppAttestation_Assert` 。

### Assert 主流程

`AppAttestInternal.framework` ， `0x1F710EA9C` 。

```objectivec
// 0x1F710EA9C，普通 App 路径
void AppAttest_AppAttestation_Assert(const audit_token_t *callerToken,
                                     NSString *inputAppUUID,
                                     NSString *keyId,
                                     NSData *clientDataHash,
                                     void (^completion)(NSData *, NSError *)) {
    if (!completion) return;
    NSError *error = nil;

    if (!DeviceIdentityIsSupported()) return fail(-4, @"Not supported");
    if (!isSupportedSPIClient(&error)) return fail(-4, @"Client is not supported.");
    if (!AppAttest_Common_ValidateEntitlements(&error)) return completion(nil, error);

    if (![clientDataHash isKindOfClass:NSData.class] || clientDataHash.length >= 0x21)
        return fail(-2, @"Invalid clientDataHash");
    if (!AppAttest_AppAttestation_IsEligibleApplication(callerToken))
        return fail(-4, @"Application not eligible");

    int environment = generateEnvironmentByAppSigning(callerToken);
    NSString *idA = nil, *idB = nil;
    if (!extractApplicationIdentifiers(callerToken, &idA, &idB, &error))
        return fail(-2, @"Unable to fetch application identifier");

    NSString *uuid = resolveAppUUIDKeychain(inputAppUUID, idA, idB);
    if (!uuid) return fail(-2, @"Invalid appUUID");
    if (![keyId isKindOfClass:NSString.class]) return fail(-2, @"Invalid keyId");

    // 0x1F710EDF4 和 0x1F710EE10
    SecKeyRef key = loadCredentialKeychain(environment, uuid, idB, keyId);
    if (!key) return fail(-3, @"Failed to load keychain");
    NSNumber *oldCounter = loadAssertionCounterKeychain(environment, uuid, idB, keyId);
    if (![oldCounter isKindOfClass:NSNumber.class]) {
        CFRelease(key);
        return fail(-3, @"Key not yet attested");
    }

    uint32_t n = oldCounter.unsignedIntValue;
    if (n == UINT32_MAX) {
        CFRelease(key);
        return fail(-3, @"Unable to update counter for authenticator data");
    }

    // 先保存下一次要使用的值
    if (!saveAssertionCounterKeychain(@(n + 1), environment, uuid, idB, keyId)) {
        CFRelease(key);
        return fail(-3, @"Unable to update counter for authenticator data");
    }

    // 再用本次读出的旧值构造认证数据
    NSData *authData = createAppAttestationAuthenticatorDataShort(idB, oldCounter, &error);
    if (!authData) {
        CFRelease(key);
        return fail(-3, @"Failed to generate authenticator data");
    }

    NSData *assertion = generateAssertionObject(key, keyId, authData, clientDataHash, &error);
    CFRelease(key);
    completion(assertion, error);
}
```

`AppAttest_AppAttestation_Assert` 在检查应用资格、解析 AppUUID 和校验输入参数后，依次执行以下操作。

1.  读取已经保存的计数器，确认可以生成断言。
2.  将计数器加 1 后保存，用旧值生成 37 字节的认证数据。
3.  计算 nonce，用原来的私钥引用签名，将签名和认证数据编码成 CBOR 返回。

#### 断言请求的权限和参数校验

```kotlin
if (!DeviceIdentityIsSupported()) return fail(-4, @"Not supported");
if (!isSupportedSPIClient(&error)) return fail(-4, @"Client is not supported.");
if (!AppAttest_Common_ValidateEntitlements(&error)) return completion(nil, error);

if (![clientDataHash isKindOfClass:NSData.class] || clientDataHash.length >= 0x21)
    return fail(-2, @"Invalid clientDataHash");
if (!AppAttest_AppAttestation_IsEligibleApplication(callerToken))
    return fail(-4, @"Application not eligible");

int environment = generateEnvironmentByAppSigning(callerToken);
NSString *idA = nil, *idB = nil;
if (!extractApplicationIdentifiers(callerToken, &idA, &idB, &error))
    return fail(-2, @"Unable to fetch application identifier");

NSString *uuid = resolveAppUUIDKeychain(inputAppUUID, idA, idB);
if (!uuid) return fail(-2, @"Invalid appUUID");
if (![keyId isKindOfClass:NSString.class]) return fail(-2, @"Invalid keyId");
```

`AppAttest_AppAttestation_Assert` 同样需要取得有效应用标识、运行环境和 AppUUID。校验通过以后，使用这三个值和 KeyId 查询 Keychain。

#### 读取密钥引用和计数器

```objectivec
// 0x1F710EDF4 和 0x1F710EE10
SecKeyRef key = loadCredentialKeychain(environment, uuid, idB, keyId);
if (!key) return fail(-3, @"Failed to load keychain");
NSNumber *oldCounter = loadAssertionCounterKeychain(environment, uuid, idB, keyId);
if (![oldCounter isKindOfClass:NSNumber.class]) {
    CFRelease(key);
    return fail(-3, @"Key not yet attested");
}
```

`attestKey` 的成功回调把首次断言的计数设为 1。

```
saveAssertionCounterKeychain(@1, environment, uuid, idB, keyId);
```

在 `saveAssertionCounterKeychain()` 里，先把 NSNumber 做安全归档，再把得到的 NSData 保存到 Keychain。 `loadAssertionCounterKeychain()` 按相同的应用信息和 KeyId 读取记录，按 NSNumber 解档。

```objectivec
// 保存时，0x1F710AF24
NSData *archived = [NSKeyedArchiver archivedDataWithRootObject:counter
                                        requiringSecureCoding:YES
                                                        error:&error];

// 读取时，0x1F710B03C，data 表示从 Keychain 读出的归档数据
NSNumber *oldCounter = [NSKeyedUnarchiver unarchivedObjectOfClass:NSNumber.class
                                                          fromData:data
                                                             error:&error];
```

刚完成 `generateKey` 就调用 `generateAssertion` ，系统能找到私钥引用，但还没有计数记录，会报 `Key not yet attested` 。计数记录丢失或读取失败也会触发这个错误。

#### 更新计数器

```

  The "iframe" tag is not supported by your browser.
```

*图 1-6　本次签名使用 n，下一次读取 n + 1*

```objectivec
uint32_t n = oldCounter.unsignedIntValue;
if (n == UINT32_MAX) {
    CFRelease(key);
    return fail(-3, @"Unable to update counter for authenticator data");
}

// 先保存下一次要使用的值
if (!saveAssertionCounterKeychain(@(n + 1), environment, uuid, idB, keyId)) {
    CFRelease(key);
    return fail(-3, @"Unable to update counter for authenticator data");
}
```

第一次生成断言时， `oldCounter` 为 1。系统先把 2 存入 Keychain，再用 1 构造本次的认证数据。

| 调用位置 | 操作  | 假设是第一次生成断言 |
| --- | --- | --- |
| `0x1F710EE10` | 读取 oldCounter | 1   |
| `0x1F710EE38` | 检查是否达到 UINT32_MAX | 未达到上限 |
| `0x1F710EE78` | 保存 oldCounter + 1 | Keychain 保存 2 |
| `0x1F710EE94` | 使用 oldCounter 构造 authData | 本次写入 1 |
| `0x1F710EED8` | 生成 assertionObject | 签名覆盖本次计数 1 |

更新计数失败会立即结束调用。若计数已写入，随后构造认证数据或签名失败，这条路径没有恢复旧计数的操作。

以连续三次调用为例，第二次在写入新计数后签名失败。

| 操作  | 对象内的计数 | 操作后 Keychain 中的计数 | 业务服务器已接受的计数 |
| --- | --- | --- | --- |
| attestKey 成功并通过验证 | 0   | 1   | 0   |
| 第一次 generateAssertion 成功并通过验证 | 1   | 2   | 1   |
| 第二次写入成功，签名失败 | 无断言 | 3   | 1   |
| 第三次 generateAssertion 成功并通过验证 | 3   | 4   | 3   |

设备保存下次要用的计数，服务器保存上次已接受的计数。第二次没有生成断言，服务器依次收到 1 和 3。因此，验签时对计数的要求是新值严格大于旧值，允许中间有间隔。

#### 生成认证数据并返回断言

```objectivec
// 再用本次读出的旧值构造认证数据
NSData *authData = createAppAttestationAuthenticatorDataShort(idB, oldCounter, &error);
if (!authData) {
    CFRelease(key);
    return fail(-3, @"Failed to generate authenticator data");
}

NSData *assertion = generateAssertionObject(key, keyId, authData, clientDataHash, &error);
CFRelease(key);
completion(assertion, error);
```

`createAppAttestationAuthenticatorDataShort` 传入的是刚从 Keychain 读取的 `oldCounter` 。 `generateAssertionObject` 把本次认证数据与请求摘要拼接，计算 nonce，再调用签名接口。

签名成功后，系统把签名和本次认证数据编码进一个 CBOR 对象。

```
assertionObject
├── signature           <ECDSA 签名，DER 编码>
└── authenticatorData   <本次使用的 37 字节认证数据>
```

`AppAttest_AppAttestation_Assert` 释放密钥引用后调用 completion。最开始 App 侧的 XPC 回复 block 在 `0x2093C9E70` 收到结果，将内部错误转换成 DCError，调用 App 的 completionHandler，最后关闭连接。

这次调用没有进入 `DeviceIdentityCopyAttestationDictionary` ，也没有向 Apple 发起注册请求。App 获取一次性 challenge、将订单请求和断言发给业务服务器，仍然需要业务端的网络通信。

## DCError 错误转换

证明和断言的 XPC 回复 block 都调用了 `-[DCAppAttestService _rewrapAsDCError:]` ，地址是 `0x2093C9554` 。这个函数根据内部错误域和错误码查表，把结果转换成 App 收到的 DCError。

| 内部错误码 | App 收到的 DCError | 可能发生的位置 |
| --- | --- | --- |
| \-4、-5 | 1 · featureUnsupported | 进程、权限或应用资格检查失败 |
| \-2 | 2 · invalidInput | AppUUID 无效、KeyId 类型错误、clientDataHash 类型或长度错误 |
| \-3 | 3 · invalidKey | 找不到凭据、证明时发现密钥已使用、断言计数缺失或更新失败 |
| \-6 | 3 · invalidKey | 响应 JSON 或字段类型错误，或正常收到非 200 且非 5xx 的 HTTP 响应 |
| \-7 | 4 · serverUnavailable | 证明请求通信失败且未取得 HTTP 状态码，或收到 HTTP 5xx 响应 |
| \-1 | 0 · unknownSystemFailure | 生成断言时私钥签名失败，或证明请求已取得 HTTP 状态码但传输失败 |

表中内部码对应 `com.apple.appattest.error` 。XPC 代理连接失败走单独的错误 block，直接返回 `unknownSystemFailure` 。

例如， `generateAssertion` 读不到计数记录， `attestKey` 解析 Apple 返回的 JSON 失败，App 都可能收到 `invalidKey` 。要区分两种情况，需要结合发起调用的接口和出错阶段。

## 三个 API 的调用关系

```
App
 └── DCAppAttestService                  公开 API、AppUUID 缓存、错误转换
      │ XPC
      ▼
devicecheckd
 └── DCClientHandler                     取得调用方的 auditToken
      └── AppAttestInternal              识别应用、选择环境、调度密钥操作
           ├── generateKey               创建并保存密钥引用
           ├── attestKey                 请求设备证明，向 Apple 注册
           └── generateAssertion         更新计数，生成本次断言
```

`DCAppAttestService` 通过本机 XPC 把请求交给 `devicecheckd` 。三个方法中，只有 `attestKey` 会触发向 Apple 注册密钥的网络请求。获取 challenge 和提交订单则由 App 与业务服务器完成。

| 对比项 | generateKey | attestKey | generateAssertion |
| --- | --- | --- | --- |
| 主要作用 | 创建密钥对 | 证明密钥来源 | 对本次业务请求生成断言 |
| 使用的密钥 | 新生成 | 根据 KeyId 读取 | 根据同一 KeyId 读取 |
| App 传入的 clientDataHash | 无   | 通常是一次性 challenge 的摘要 | 包含本次 challenge 和请求内容的摘要 |
| Apple 注册请求 | 无   | 有   | 无   |
| 返回给 App | KeyId 字符串 | CBOR 证明对象 | CBOR 断言对象 |
| 计数器 | 尚未初始化断言计数 | 对象内为 0，保存 1 | 对象内为 n，先保存 n + 1 |

| 时点  | App 收到的值 | 设备上与这把密钥有关的状态 | 业务服务器验证后持有的状态 |
| --- | --- | --- | --- |
| 创建回调成功 | KeyId | 已保存密钥引用，尚未初始化计数 | 等待注册 |
| 证明回调成功 | `attestationObject` | 计数写入 1 | 公钥、初始计数 0 |
| 首次断言成功 | `assertionObject` | 计数写入 2 | 同一公钥、已接受计数 1 |

登记公钥时，业务服务器把它与 KeyId 关联。后续查询订单，设备用同一个 KeyId 查找私钥引用，服务器据此找到已经验证过的公钥。每次断言都会更新计数，密钥对可以继续使用。

> 文中的静态地址取自 iOS 16.4 arm64e 共享缓存和单独提取的 `devicecheckd` 。两份样本的系统构建版本尚未完全核对。Objective-C 还原代码省略了部分日志、错误构造和内存管理。

## 附件

- [AppAttest-generateKey-chain.m](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/c06cb6446c0dc856.m) （44.33kb，2次下载）
- [AppAttest-attestKey-chain.m](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/eef449c0c5ac197d.m) （55.35kb，2次下载）
- [AppAttest-generateAssertion-chain.m](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/c01f64cd4e63742e.m) （24.36kb，2次下载）
