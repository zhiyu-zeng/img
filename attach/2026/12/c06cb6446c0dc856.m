// iOS 16.4 arm64e — App Attest generateKey 整条链路可读还原
//
// 目标调用：
//   -[DCAppAttestService generateKeyWithCompletionHandler:]
//
// 涉及镜像与地址：
//   DeviceCheck.framework      DCAppAttestService / DCDeviceMetadataDaemonConnection
//                              0x2093C9450 _loadAppUUID
//                              0x2093C94E8 _saveAppUUID:
//                              0x2093C9554 _rewrapAsDCError:
//                              0x2093C963C generateKeyWithCompletionHandler:
//                              0x2093C97F0 block_invoke   (XPC 错误回调)
//                              0x2093C985C block_invoke_2 (XPC 回复回调)
//   devicecheckd               0x100001A48 DCXPCListener init
//                              0x100001AC4 DCXPCListener start
//                              0x100001BC8 listener:shouldAcceptNewConnection:
//                              0x10000270C appAttestationCreateKey:completion:
//   AppAttestInternal.framework
//                              0x1F710DB2C AppAttest_AppAttestation_CreateKey
//                              0x1F710DF80 isSupportedSPIClient
//                              0x1F71059C8 AppAttest_Common_ValidateEntitlements
//                              0x1F710DA60 AppAttest_AppAttestation_IsEligibleApplication
//                              0x1F7109BF0 generateEnvironmentByAppSigning
//                              0x1F710A194 extractApplicationIdentifiers
//                              0x1F7109F24 resolveAppAttestApplicationIdentifiersForApplicationRecord
//                              0x1F7109E7C buildAppAttestApplicationIdentifier
//                              0x1F7108B74 resolveAppUUIDKeychain
//                              0x1F7106A10 createReferenceKeyBlob
//                              0x1F7105C30 generateCredentialId
//                              0x1F7105D34 generateCredentialIdString
//                              0x1F710AA04 saveCredentialKeychain
//                              0x1F710AAC8 buildKeychainLabel
//                              0x1F7107738 store_keychain_item
//                              0x1F71091CC saveAppUUIDKeychain
//                              0x1F7108AC8 buildApplicationIdentifierKeychainLabel
//
// 说明：
//   * 这是按 IDA 控制流/反编译结果还原的可读代码，不是 Apple 原始源码。
//   * 私有函数名、参数类型是按用途推断的语义占位；实际 ABI 未完全恢复。
//   * 省略了 ARC retain/release、调试日志、栈保护和部分重复的错误样板。
//   * 关键常量、错误码、keychain 标签格式均按二进制中实际数据填写。

#import <Foundation/Foundation.h>
#import <Security/Security.h>
#import <mach/message.h>

#pragma mark - 公共常量与错误

extern NSString *const DCErrorDomain;                 // com.apple.devicecheck.error
extern NSString *const AppAttestErrorDomain;          // com.apple.appattest.error

static NSString *const kAppUUIDDefaultsKey = @"com.apple.DC.AppAttestAppUUID";
static NSString *const kDeviceCheckMachService = @"com.apple.devicecheckd";
static NSString *const kKeychainAccessGroup = @"com.apple.appattest.identities";
static NSString *const kKeychainPrefix = @"aa:";
static NSString *const kUUIDKeychainPrefix = @"au:";

// 内部错误构造（原函数 createAppAttestError，源码行号与消息保存在 userInfo 中）
extern NSError *createAppAttestError(const char *function,
                                     int sourceLine,
                                     int code,
                                     NSError *underlyingError,
                                    NSString *message);

// 公开 DCError 数值：
//   0 = UnknownSystemFailure, 1 = FeatureUnsupported, 2 = InvalidInput,
//   3 = InvalidKey, 4 = ServerUnavailable
static NSInteger DCErrorFromInternalCode(int code) {
    switch (code) {
        case -7: return 4; // ServerUnavailable
        case -6: return 3; // InvalidKey
        case -5: return 1; // FeatureUnsupported
        case -4: return 1; // FeatureUnsupported
        case -3: return 3; // InvalidKey
        case -2: return 2; // InvalidInput
        default: return 0; // UnknownSystemFailure
    }
}

#pragma mark - 1. DeviceCheck.framework

@protocol DCDeviceMetadataProtocol <NSObject>
- (void)appAttestationCreateKey:(nullable NSString *)appUUID
                     completion:(void (^)(NSString * _Nullable appUUID,
                                          NSString * _Nullable keyId,
                                          NSError * _Nullable error))completion;
- (void)appAttestationAttestKey:(NSString *)appUUID
                          keyId:(NSString *)keyId
                 clientDataHash:(NSData *)clientDataHash
                     completion:(void (^)(NSData * _Nullable attestationObject,
                                          NSError * _Nullable error))completion;
- (void)appAttestationAssert:(NSString *)appUUID
                       keyId:(NSString *)keyId
              clientDataHash:(NSData *)clientDataHash
                  completion:(void (^)(NSData * _Nullable assertion,
                                       NSError * _Nullable error))completion;
- (void)appAttestationIsSupportedWithCompletion:(void (^)(BOOL supported))completion;
@end

@interface DCDeviceMetadataInterface : NSObject
+ (NSXPCInterface *)XPCInterface; // [NSXPCInterface interfaceWithProtocol:@protocol(DCDeviceMetadataProtocol)]
@end

// DCDeviceMetadataDaemonConnection：
//   _connection 位于 +0x08，_lock 位于 +0x10（NSLock）
//   connection 方法懒创建 NSXPCConnection 并设置 invalidation/interruption handler
//   handler 中加锁把 _connection 置 nil，下次调用会重新创建连接
@interface DCDeviceMetadataDaemonConnection : NSObject
@property (nonatomic, strong, nullable) NSXPCConnection *connection;
@property (nonatomic, strong, readonly) NSLock *lock;
@end

@implementation DCDeviceMetadataDaemonConnection

- (instancetype)init {
    if ((self = [super init])) {
        _lock = [[NSLock alloc] init];
    }
    return self;
}

// 0x2093C8C04
- (NSXPCConnection *)connection {
    [self.lock lock];
    if (_connection == nil) {
        _connection = [[NSXPCConnection alloc] initWithMachServiceName:kDeviceCheckMachService
                                                              options:0];
        __weak typeof(self) weakSelf = self;
        _connection.invalidationHandler = ^{
            __strong typeof(weakSelf) self_ = weakSelf;
            [self_.lock lock];
            self_.connection = nil;
            [self_.lock unlock];
        };
        _connection.interruptionHandler = ^{
            __strong typeof(weakSelf) self_ = weakSelf;
            [self_.lock lock];
            self_.connection = nil;
            [self_.lock unlock];
        };
        _connection.remoteObjectInterface = [DCDeviceMetadataInterface XPCInterface];
        [_connection resume];
    }
    NSXPCConnection *result = _connection;
    [self.lock unlock];
    return result;
}

// 0x2093C90B0
- (id<DCDeviceMetadataProtocol>)remoteObjectProxy:(void (^)(NSError *error))errorHandler {
    return [[self connection] remoteObjectProxyWithErrorHandler:errorHandler];
}

// 0x2093C8B98（isSupported 路径使用同步代理）
- (id<DCDeviceMetadataProtocol>)synchronousRemoteObjectProxy:(void (^)(NSError *error))errorHandler {
    return [[self connection] synchronousRemoteObjectProxyWithErrorHandler:errorHandler];
}

@end

@interface DCAppAttestService : NSObject
@property (class, nonatomic, readonly) DCAppAttestService *sharedService;
- (BOOL)isSupported;
- (void)generateKeyWithCompletionHandler:(void (^)(NSString * _Nullable keyId,
                                                   NSError * _Nullable error))completionHandler;
- (void)attestKey:(NSString *)keyId
   clientDataHash:(NSData *)clientDataHash
 completionHandler:(void (^)(NSData * _Nullable attestationObject,
                             NSError * _Nullable error))completionHandler;
- (void)generateAssertion:(NSString *)keyId
           clientDataHash:(NSData *)clientDataHash
        completionHandler:(void (^)(NSData * _Nullable assertion,
                                    NSError * _Nullable error))completionHandler;
@end

@implementation DCAppAttestService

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

// 0x2093C9554
// 把 AppAttestInternal 的 com.apple.appattest.error 错误重新包装为 DCError。
- (nullable NSError *)_rewrapAsDCError:(nullable NSError *)error {
    if (error == nil) {
        return nil;
    }

    NSInteger dcCode = 0;
    if ([error.domain isEqualToString:AppAttestErrorDomain]) {
        dcCode = DCErrorFromInternalCode((int)error.code);
    }

    // +[NSError(DeviceCheck) dc_errorWithCode:] 等价于
    // [NSError errorWithDomain:@"com.apple.devicecheck.error" code:code userInfo:nil]
    NSError *wrapped = [NSError dc_errorWithCode:dcCode];
    os_log_debug(..., "rewrap %@ -> %@", wrapped, error);
    return wrapped;
}

// 0x2093C963C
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

// 其余 API（attestKey / generateAssertion / isSupported）结构类似：
//   remoteObjectProxy: + 读 appUUID + XPC 调用 + 回复/错误 block，
//   这里只保留与 generateKey 相同的公共模式，略。

@end

#pragma mark - 2. devicecheckd

// 0x100001A48 / 0x100001AC4 / 0x100001BC8
@interface DCXPCListener : NSObject <NSXPCListenerDelegate>
@property (nonatomic, strong) NSXPCListener *listener;
@end

@implementation DCXPCListener

- (instancetype)init {
    if ((self = [super init])) {
        _listener = [[NSXPCListener alloc] initWithMachServiceName:kDeviceCheckMachService];
        _listener.delegate = self;
    }
    return self;
}

- (void)start {
    os_log(..., "DC starting...");
    [self.listener resume];
}

- (BOOL)listener:(NSXPCListener *)listener
    shouldAcceptNewConnection:(NSXPCConnection *)connection {
    os_log(..., "Incoming connections.. %@", connection);
    // 原实现此处仅打日志，没有显式 entitlement 拒绝分支
    os_log(..., "Client has entitlement");

    DCClientHandler *handler = [[DCClientHandler alloc] initWithConnection:connection];
    connection.exportedInterface = [DCDeviceMetadataInterface XPCInterface];
    connection.exportedObject = handler;

    __weak NSXPCConnection *weakConnection = connection;
    connection.invalidationHandler = ^{
        NSXPCConnection *strongConnection = weakConnection;
        (void)strongConnection;
    };

    [connection resume];
    return YES;
}

@end

// 0x10000270C
@implementation DCClientHandler
// DCClientHandler 持有发起连接的 NSXPCConnection

- (void)appAttestationCreateKey:(nullable NSString *)appUUID
                     completion:(void (^)(NSString * _Nullable,
                                          NSString * _Nullable,
                                          NSError * _Nullable))completion {
    audit_token_t callerToken = {};
    // 通过私有 auditToken 访问器取得调用进程的 32 字节 audit token
    if (self.connection != nil) {
        callerToken = self.connection.auditToken;
    }

    // 交给 AppAttestInternal 实际执行
    AppAttest_AppAttestation_CreateKey(&callerToken, appUUID, completion);
}

@end

#pragma mark - 3. AppAttestInternal.framework

// ---------------------------------------------------------------------------
// 3.1 主入口
// ---------------------------------------------------------------------------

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

// ---------------------------------------------------------------------------
// 3.2 前置校验
// ---------------------------------------------------------------------------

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

// ---------------------------------------------------------------------------
// 3.3 应用标识解析
// ---------------------------------------------------------------------------

// 0x1F7109E7C
NSString *buildAppAttestApplicationIdentifier(NSString *teamIdentifier,
                                             NSString *bundleIdentifier) {
    if (teamIdentifier.length > 0 &&
        ![teamIdentifier isEqualToString:@"0000000000"]) {
        return [NSString stringWithFormat:@"%@.%@", teamIdentifier, bundleIdentifier];
    }
    return bundleIdentifier;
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

// ---------------------------------------------------------------------------
// 3.4 App UUID keychain 读写
// ---------------------------------------------------------------------------

NSString *buildApplicationIdentifierKeychainLabel(NSString *appIdentifier) {
    // "au:" + Base64(SHA256(UTF8(appIdentifier)))
    NSData *data = [appIdentifier dataUsingEncoding:NSUTF8StringEncoding];
    NSData *digest = getSHA256(data);
    return [NSString stringWithFormat:@"%@%@",
            @"au:",
            [digest base64EncodedStringWithOptions:0]];
}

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

// ---------------------------------------------------------------------------
// 3.5 生成 Secure Enclave 密钥
// ---------------------------------------------------------------------------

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

// ---------------------------------------------------------------------------
// 3.6 keyId 计算
// ---------------------------------------------------------------------------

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

// ---------------------------------------------------------------------------
// 3.7 凭据与 UUID 的 keychain 持久化
// ---------------------------------------------------------------------------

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

// 0x1F7107738
OSStatus store_keychain_item(SecKeyRef key,
                             NSString *accessGroup,
                             NSString *label,
                             NSError **error) {
    if (key == NULL || accessGroup == nil) {
        if (error) {
            *error = createAppAttestError("store_keychain_item",
                                          173, -2, nil,
                                          @"Invalid input(s).");
        }
        return -1;
    }

    NSError *deleteError = nil;
    if (!delete_keychain_item(accessGroup, label, &deleteError)) {
        if (error) {
            *error = createAppAttestError("store_keychain_item",
                                          178, -1, deleteError,
                                          @"Failed to delete existing keychain item.");
        }
        return -1;
    }

    NSDictionary *attributes = @{
        (__bridge id)kSecAttrLabel: label,
        (__bridge id)kSecClass: (__bridge id)kSecClassKey,
        (__bridge id)kSecValueRef: (__bridge id)key,
        (__bridge id)kSecUseDataProtectionKeychain: @YES,
        (__bridge id)kSecUseSystemKeychain: @YES,
        (__bridge id)kSecAttrAccessible: (__bridge id)kSecAttrAccessibleAlwaysThisDeviceOnlyPrivate,
        (__bridge id)kSecAttrAccessGroup: accessGroup,
    };

    OSStatus status = SecItemAdd((__bridge CFDictionaryRef)attributes, NULL);
    if (status != 0) {
        if (error) {
            *error = createAppAttestError("store_keychain_item",
                                          198, -1, nil,
                                          @"Failed to add %@ to keychain: %d");
        }
        return status;
    }
    return 0;
}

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

// store_keychain_data / copy_keychain_data / delete_keychain_data / delete_keychain_item
// 是通用 keychain 封装：分别使用 SecItemAdd / SecItemCopyMatching / SecItemDelete，
// 访问组均为 com.apple.appattest.identities，标签形如 "au:..." 或 "aa:...:rk"。
// 这里按语义声明，具体 CFDictionary 构造略。

#pragma mark - 4. 用文字串起来的简化版（实际执行路径）

/*
  App 调用 generateKeyWithCompletionHandler:
     │
     ├─ 创建 DCDeviceMetadataDaemonConnection
     ├─ XPC 连接 com.apple.devicecheckd
     ├─ _loadAppUUID：读 NSUserDefaults["com.apple.DC.AppAttestAppUUID"]，NSUUID 校验格式
     ├─ XPC appAttestationCreateKey:completion:
     │    └─ devicecheckd 取 audit token → AppAttest_AppAttestation_CreateKey
     │         ├─ DeviceIdentityIsSupported
     │         ├─ isSupportedSPIClient（白名单 devicecheckd / test runner）
     │         ├─ ValidateEntitlements（appattest.spi / attestation.access）
     │         ├─ IsEligibleApplication（按 audit token 查 LSApplicationRecord）
     │         ├─ generateEnvironmentByAppSigning → development(0) / production(1)
     │         ├─ extractApplicationIdentifiers → idA（自身）/ idB（App Clip 为父应用）
     │         ├─ resolveAppUUIDKeychain(inputUUID, idA, idB) 或 [NSUUID UUID]
     │         ├─ createReferenceKeyBlob → SecKeyCreateRandomKey（SEP, P-256 或 PKA）
     │         ├─ generateCredentialIdString → Base64(SHA256(公钥点))
     │         ├─ saveCredentialKeychain(key, env, uuid, idB, keyId)
     │         │    └─ label = "aa:"+b64(sha256(uuid))+(p|d)+":"+b64(sha256(idB))+":"+b64(sha256(keyId))+":rk"
     │         └─ 若 uuid != inputUUID → saveAppUUIDKeychain(uuid, idA, idB)
     │              └─ label = "au:"+b64(sha256(idB)), value = "m|c:idA:uuid"
     │
     └─ XPC 回复 (uuid, keyId, error)
          ├─ _saveAppUUID(uuid) → NSUserDefaults
          ├─ _rewrapAsDCError(error) → DCError（0..4）
          ├─ completionHandler(keyId, dcError)
          └─ [[connection connection] invalidate]
*/
