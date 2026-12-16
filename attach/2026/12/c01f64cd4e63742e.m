// iOS 16.4 arm64e — App Attest generateAssertion 整条链路可读还原
//
// 目标调用：
//   -[DCAppAttestService generateAssertion:clientDataHash:completionHandler:]
//
// 主要镜像与静态地址（未加 ASLR slide）：
//   DeviceCheck.framework
//     0x2093C9C20 -[DCAppAttestService generateAssertion:clientDataHash:completionHandler:]
//     0x2093C9E04 generateAssertion XPC 代理错误 block
//     0x2093C9E70 generateAssertion XPC 回复 block
//     0x2093C9E04 block_invoke
//     0x2093C9E70 block_invoke_2
//     0x2093C9554 -[DCAppAttestService _rewrapAsDCError:]
//     0x2093C9450 -[DCAppAttestService _loadAppUUID]
//   devicecheckd
//     0x100002834 -[DCClientHandler appAttestationAssert:keyId:clientDataHash:completion:]
//   AppAttestInternal.framework
//     0x1F710EA9C AppAttest_AppAttestation_Assert
//     0x1F710992C createAppAttestationAuthenticatorDataShort
//     0x1F710D668 createGenericAuthenticatorDataShort
//     0x1F710A7A8 generateAssertionObject
//     0x1F710AC78 loadCredentialKeychain
//     0x1F710AF24 saveAssertionCounterKeychain
//     0x1F710B03C loadAssertionCounterKeychain
//     0x1F710AAC8 buildKeychainLabel
//     0x1F7106F? (CBORMap write / CBORData / CBORMap 类)
//
// 说明：
//   * 按 IDA 控制流/反编译结果还原的可读伪代码，不是 Apple 原始源码。
//   * 私有函数名、参数类型按用途推断；省略 ARC retain/release、日志、栈保护、
//     部分重复错误样板。
//   * 常量、错误码、keychain 标签、CBOR 字段按二进制实际数据还原。

#import <Foundation/Foundation.h>
#import <Security/Security.h>
#import <mach/message.h>

#pragma mark - 公共常量 / 错误

extern NSString *const AppAttestErrorDomain; // com.apple.appattest.error

static NSString *const kDeviceCheckMachService = @"com.apple.devicecheckd";
static NSString *const kAppUUIDDefaultsKey = @"com.apple.DC.AppAttestAppUUID";
static NSString *const kKeychainAccessGroup = @"com.apple.appattest.identities";
static NSString *const kAppAttestCounterClass = @"d"; // development / production 由 env 决定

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

extern NSError *createAppAttestError(const char *function,
                                     int sourceLine,
                                     int code,
                                     NSError *underlyingError,
                                     NSString *message);

#pragma mark - 1. DeviceCheck.framework 客户端

@protocol DCDeviceMetadataProtocol <NSObject>
- (void)appAttestationAssert:(nullable NSString *)appUUID
                       keyId:(NSString *)keyId
              clientDataHash:(NSData *)clientDataHash
                  completion:(void (^)(NSData * _Nullable assertion,
                                       NSError * _Nullable error))completion;
@end

@interface DCDeviceMetadataInterface : NSObject
+ (NSXPCInterface *)XPCInterface;
@end

@interface DCDeviceMetadataDaemonConnection : NSObject
@property (nonatomic, strong, nullable) NSXPCConnection *connection;
@property (nonatomic, strong, readonly) NSLock *lock;
- (instancetype)init;
- (NSXPCConnection *)connection;
- (id<DCDeviceMetadataProtocol>)remoteObjectProxy:(void (^)(NSError *error))errorHandler;
@end

@implementation DCDeviceMetadataDaemonConnection

- (instancetype)init {
    if ((self = [super init])) {
        _lock = [[NSLock alloc] init];
    }
    return self;
}

// 每次调用独立创建包装对象，底层 NSXPCConnection 懒创建到 com.apple.devicecheckd。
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

- (id<DCDeviceMetadataProtocol>)remoteObjectProxy:(void (^)(NSError *error))errorHandler {
    return [[self connection] remoteObjectProxyWithErrorHandler:errorHandler];
}

@end

@interface DCAppAttestService : NSObject
- (nullable NSString *)_loadAppUUID;
- (nullable NSError *)_rewrapAsDCError:(nullable NSError *)error;

- (void)generateAssertion:(NSString *)keyId
           clientDataHash:(NSData *)clientDataHash
        completionHandler:(void (^)(NSData * _Nullable assertion,
                                     NSError * _Nullable error))completionHandler;
@end

@implementation DCAppAttestService

// 0x2093C9450
// 读取 NSUserDefaults["com.apple.DC.AppAttestAppUUID"]，NSUUID 校验格式后返回原 NSString。
- (nullable NSString *)_loadAppUUID {
    NSString *stored = [[NSUserDefaults standardUserDefaults] stringForKey:kAppUUIDDefaultsKey];
    NSUUID *probe = [[NSUUID alloc] initWithUUIDString:stored];
    return probe ? stored : nil;
}

// 0x2093C9554
- (nullable NSError *)_rewrapAsDCError:(nullable NSError *)error {
    if (error == nil) {
        return nil;
    }
    NSInteger dcCode = 0;
    if ([error.domain isEqualToString:AppAttestErrorDomain]) {
        dcCode = DCErrorFromInternalCode((int)error.code);
    }
    // domain = com.apple.devicecheck.error
    NSError *wrapped = [NSError dc_errorWithCode:dcCode];
    os_log_debug(..., "rewrap %@ -> %@", wrapped, error);
    return wrapped;
}

// 0x2093C9C20
- (void)generateAssertion:(NSString *)keyId
           clientDataHash:(NSData *)clientDataHash
        completionHandler:(void (^)(NSData * _Nullable assertion,
                                     NSError * _Nullable error))completionHandler {
    // 每次调用创建独立的连接包装对象
    __block DCDeviceMetadataDaemonConnection *connection =
        [[DCDeviceMetadataDaemonConnection alloc] init];

    // 0x2093C9E04：XPC 代理错误 block
    void (^xpcErrorHandler)(NSError *) = ^(NSError *error) {
        completionHandler(nil, [NSError dc_errorWithCode:0]); // DCErrorUnknownSystemFailure
    };

    id<DCDeviceMetadataProtocol> proxy = [connection remoteObjectProxy:xpcErrorHandler];

    // 读取并校验本地 App UUID 字符串
    NSString *appUUID = [self _loadAppUUID];

    // 0x2093C9E70：XPC 回复 block
    [proxy appAttestationAssert:appUUID
                          keyId:keyId
                 clientDataHash:clientDataHash
                     completion:^(NSData *assertion, NSError *internalError) {
        NSError *dcError = [self _rewrapAsDCError:internalError];
        completionHandler(assertion, dcError);
        [[connection connection] invalidate];
    }];
}

@end

#pragma mark - 2. devicecheckd

@interface DCClientHandler : NSObject
@property (nonatomic, strong) NSXPCConnection *connection;
@end

@implementation DCClientHandler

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

    AppAttest_AppAttestation_Assert(&callerToken, appUUID, keyId, clientDataHash, completion);
}

@end

#pragma mark - 3. AppAttestInternal.framework — 主入口

// 0x1F710EA9C
void AppAttest_AppAttestation_Assert(const audit_token_t *callerToken,
                                     NSString *inputAppUUID,
                                     NSString *inputKeyId,
                                     NSData *clientDataHash,
                                     void (^completion)(NSData * _Nullable assertion,
                                                        NSError * _Nullable error)) {
    completion = [completion copy];
    if (completion == nil) {
        return;
    }

    // 内部调试命令（仅在内部安全策略允许且 keyId 等于特殊字符串时存在）：
    //   "__debug_aa_kc_cleanup__" -> removeAllKeychainItemsForMissingApps()
    //   "__debug_aa_kc_list__"    -> listOfInstalledAppHashes()
    // 普通 App 调用不会进入该分支。
    if (os_variant_allows_internal_security_policies() &&
        [inputKeyId isEqualToString:@"__debug_aa_kc_cleanup__"]) {
        removeAllKeychainItemsForMissingApps();
        completion(nil, nil);
    } else if (os_variant_allows_internal_security_policies() &&
               [inputKeyId isEqualToString:@"__debug_aa_kc_list__"]) {
        listOfInstalledAppHashes();
        completion(nil, nil);
    }

    NSError *error = nil;

    // 1) 基础能力
    if (!DeviceIdentityIsSupported()) {
        error = createAppAttestError("AppAttest_AppAttestation_Assert",
                                     424, -4, nil, @"Not supported");
        goto finishWithError;
    }

    // 2) SPI 客户端进程白名单
    if (!isSupportedSPIClient(&error)) {
        error = createAppAttestError("AppAttest_AppAttestation_Assert",
                                     429, -4, error, @"Client is not supported.");
        goto finishWithError;
    }

    // 3) entitlement 校验（com.apple.appattest.spi / com.apple.security.attestation.access）
    if (!AppAttest_Common_ValidateEntitlements(&error)) {
        goto finishWithError;
    }

    // 4) clientDataHash 类型和长度检查
    //    二进制实际分支：必须是 NSData 且 length < 0x21（<= 32 字节）
    if (![clientDataHash isKindOfClass:[NSData class]] || clientDataHash.length >= 0x21) {
        error = createAppAttestError("AppAttest_AppAttestation_Assert",
                                     439, -2, nil, @"Invalid clientDataHash");
        goto finishWithError;
    }

    // 5) 调用方应用资格
    if (!AppAttest_AppAttestation_IsEligibleApplication(callerToken)) {
        error = createAppAttestError("AppAttest_AppAttestation_Assert",
                                     444, -4, nil, @"Application not eligible");
        goto finishWithError;
    }

    // 6) environment：1 = production，0 = development
    int environment = generateEnvironmentByAppSigning(callerToken);

    // 7) 应用标识：idA = 当前应用标识；idB = 有效应用标识
    //    （普通应用 idA == idB；App Clip 的 idB 为父应用标识）
    NSString *idA = nil;
    NSString *idB = nil;
    if (!extractApplicationIdentifiers(callerToken, &idA, &idB, &error)) {
        error = createAppAttestError("AppAttest_AppAttestation_Assert",
                                     453, -2, error,
                                     @"Unable to fetch application identifier");
        goto finishWithError;
    }

    // 8) 解析并校验 App UUID
    NSString *resolvedUUID = resolveAppUUIDKeychain(inputAppUUID, idA, idB);
    if (resolvedUUID == nil) {
        error = createAppAttestError("AppAttest_AppAttestation_Assert",
                                     459, -2, nil, @"Invalid appUUID");
        goto finishWithError;
    }

    // 9) keyId 类型检查
    if (![inputKeyId isKindOfClass:[NSString class]]) {
        error = createAppAttestError("AppAttest_AppAttestation_Assert",
                                     464, -2, nil, @"Invalid keyId");
        goto finishWithError;
    }

    // 10) 读取已证明的 RK 凭据
    SecKeyRef credentialKey = loadCredentialKeychain(environment,
                                                    resolvedUUID,
                                                    idB,
                                                    inputKeyId);
    if (credentialKey == NULL) {
        error = createAppAttestError("AppAttest_AppAttestation_Assert",
                                     470, -3, nil, @"Failed to load keychain");
        goto finishWithError;
    }

    // 11) 读取旧 assertion counter n
    NSNumber *oldCounter = loadAssertionCounterKeychain(environment,
                                                       resolvedUUID,
                                                       idB,
                                                       inputKeyId);
    if (![oldCounter isKindOfClass:[NSNumber class]]) {
        error = createAppAttestError("AppAttest_AppAttestation_Assert",
                                     476, -3, nil, @"Key not yet attested");
        CFRelease(credentialKey);
        goto finishWithError;
    }

    // 12) 32 位计数上限检查（== UINT32_MAX）
    if (oldCounter.unsignedIntValue == UINT32_MAX) {
        error = createAppAttestError("AppAttest_AppAttestation_Assert",
                                     482, -3, nil,
                                     @"Unable to update counter for authenticator data");
        CFRelease(credentialKey);
        goto finishWithError;
    }

    // 13) 先保存下一次的计数 n+1，再构造 authData、签名
    NSNumber *newCounter = [[NSNumber alloc] initWithUnsignedInt:oldCounter.unsignedIntValue + 1];
    if (!saveAssertionCounterKeychain(newCounter, environment, resolvedUUID, idB, inputKeyId)) {
        error = createAppAttestError("AppAttest_AppAttestation_Assert",
                                     490, -3, nil,
                                     @"Unable to update counter for authenticator data");
        CFRelease(credentialKey);
        goto finishWithError;
    }

    // 14) 使用旧计数 n 构造 37 字节 authData
    NSError *authError = nil;
    NSData *authData = createAppAttestationAuthenticatorDataShort(idB,
                                                                 oldCounter,
                                                                 &authError);
    if (inputKeyId == nil || authData == nil) {
        error = createAppAttestError("AppAttest_AppAttestation_Assert",
                                     497, -3, authError,
                                     @"Failed to generate authenticator data");
        CFRelease(credentialKey);
        goto finishWithError;
    }

    // 15) 计算 nonce、ECDSA 签名并编码 CBOR
    NSError *signError = nil;
    NSData *assertion = generateAssertionObject(credentialKey,
                                                inputKeyId,
                                                authData,
                                                clientDataHash,
                                                &signError);
    error = signError;

    CFRelease(credentialKey);
    if (assertion == nil) {
        completion(nil, error);
    } else {
        completion(assertion, nil);
    }
    return;

finishWithError:
    os_log_debug(..., "Assert failed: %@", error);
    completion(nil, error);
}

#pragma mark - 4. authData 构造（37 字节短格式）

// 0x1F710992C
NSData *createAppAttestationAuthenticatorDataShort(NSString *appIdentifier,
                                                   NSNumber *counter,
                                                   NSError **error) {
    if (![appIdentifier isKindOfClass:[NSString class]]) {
        // 二进制实际错误消息是 "Invalid counter"（即使这里检查的是 appIdentifier 类型）
        if (error) {
            *error = createAppAttestError("createAppAttestationAuthenticatorDataShort",
                                          370, -2, nil, @"Invalid counter");
        }
        return nil;
    }

    // rpIdHash = SHA256(UTF8(idB))
    NSData *rpIdHash = getSHA256([appIdentifier dataUsingEncoding:NSUTF8StringEncoding]);

    // flags = 0x40，counter 用旧值 n
    return createGenericAuthenticatorDataShort(rpIdHash, 0x40, counter, error);
}

// 0x1F710D668
// 输出：rpIdHash(32) || flags(1) || bigEndianCounter(4) = 37 字节
NSData *createGenericAuthenticatorDataShort(NSData *rpIdHash,
                                            uint8_t flags,
                                            NSNumber *counter,
                                            NSError **error) {
    if (![rpIdHash isKindOfClass:[NSData class]] || rpIdHash.length != 32) {
        if (error) {
            *error = createAppAttestError("createGenericAuthenticatorDataShort",
                                          36, -2, nil, @"Invalid rpID");
        }
        return nil;
    }

    if (![counter isKindOfClass:[NSNumber class]]) {
        if (error) {
            *error = createAppAttestError("createGenericAuthenticatorDataShort",
                                          41, -2, nil, @"Invalid counter");
        }
        return nil;
    }

    NSMutableData *out = [[NSMutableData alloc] initWithData:rpIdHash];
    [out appendBytes:&flags length:1];

    uint32_t bigEndianCounter = __builtin_bswap32(counter.unsignedIntValue);
    [out appendBytes:&bigEndianCounter length:4];

    return [out copy];
}

#pragma mark - 5. Keychain 相关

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

// 0x1F710AC78
SecKeyRef loadCredentialKeychain(int environment,
                                 NSString *appUUID,
                                 NSString *appIdentifier,
                                 NSString *keyId) {
    NSString *label = buildKeychainLabel(environment, appUUID, appIdentifier, keyId);

    OSStatus status = -1;
    NSError *error = nil;
    CFTypeRef item = copy_keychain_item((__bridge CFStringRef)kKeychainAccessGroup,
                                        (__bridge CFStringRef)label,
                                        &status, &error);
    if (status != 0 || item == NULL) {
        return NULL;
    }
    return (SecKeyRef)item;
}

// 0x1F710AF24
BOOL saveAssertionCounterKeychain(NSNumber *counter,
                                  int environment,
                                  NSString *appUUID,
                                  NSString *appIdentifier,
                                  NSString *keyId) {
    NSString *label = buildKeychainLabel(environment, appUUID, appIdentifier, keyId);

    NSError *error = nil;
    NSData *archived = [NSKeyedArchiver archivedDataWithRootObject:counter
                                             requiringSecureCoding:YES
                                                             error:&error];
    OSStatus status = store_keychain_data(archived,
                                          kKeychainAccessGroup,
                                          label,
                                          &error);
    os_log_debug(..., "saveAssertionCounterKeychain status=%d label=%@", status, label);
    return status == 0;
}

// 0x1F710B03C
NSNumber *loadAssertionCounterKeychain(int environment,
                                       NSString *appUUID,
                                       NSString *appIdentifier,
                                       NSString *keyId) {
    NSString *label = buildKeychainLabel(environment, appUUID, appIdentifier, keyId);

    OSStatus status = -1;
    NSError *error = nil;
    NSData *data = copy_keychain_data(kKeychainAccessGroup, label, &status, &error);
    if (status != 0 || data == nil) {
        return nil;
    }

    return [NSKeyedUnarchiver unarchivedObjectOfClass:[NSNumber class]
                                             fromData:data
                                                error:&error];
}

#pragma mark - 6. 计算 nonce、签名并编码 CBOR

// 0x1F710A7A8
// 参数：
//   key            = loadCredentialKeychain 读出的 RK SecKeyRef（SEP 内私钥）
//   keyId          = 上层 keyId；此函数中只做 ARC 保留，不参与消息或 CBOR 字段
//   authData       = 37 字节 rpIdHash || 0x40 || be32(counter)
//   clientDataHash = App 传入的摘要
NSData *generateAssertionObject(SecKeyRef key,
                                NSString *keyId, // ARC 使用，不参与密码学计算
                                NSData *authData,
                                NSData *clientDataHash,
                                NSError **error) {
    // nonce = SHA256(authData || clientDataHash)
    NSMutableData *nonceInput = [[NSMutableData alloc] initWithData:authData];
    [nonceInput appendData:clientDataHash];
    NSData *nonce = getSHA256(nonceInput);
    if (nonce == nil) {
        if (error) {
            *error = createAppAttestError("generateAssertionObject",
                                          749, -1, nil,
                                          @"Failed to sign data with ref key.");
        }
        return nil;
    }

    // SecKeyCreateSignature(key, kSecKeyAlgorithmECDSASignatureMessageX962SHA256, nonce, &err)
    // 算法内部对 message（此处是 32 字节 nonce）做 SHA-256 再 ECDSA 签名。
    CFErrorRef cfError = NULL;
    NSData *signature = CFBridgingRelease(SecKeyCreateSignature(
        key,
        kSecKeyAlgorithmECDSASignatureMessageX962SHA256,
        (__bridge CFDataRef)nonce,
        &cfError));
    if (signature == nil) {
        if (error) {
            *error = createAppAttestError("generateAssertionObject",
                                          749, -1, (__bridge NSError *)cfError,
                                          @"Failed to sign data with ref key.");
        }
        return nil;
    }

    // CBORMap：
    //   "authenticatorData" -> CBORData(authData)
    //   "signature"         -> CBORData(signature)
    // 注意：CBORMap 写出的顺序由 getSortedKeys 决定：
    //   先按 key 长度排序，再按内容比较；
    //   "signature"（9 字符）排在 "authenticatorData"（17 字符）之前。
    CBORMap *map = [[CBORMap alloc] init];
    [map setKey:[[CBORText alloc] initWith:@"authenticatorData"]
           value:[[CBORData alloc] initWith:authData]];
    [map setKey:[[CBORText alloc] initWith:@"signature"]
           value:[[CBORData alloc] initWith:signature]];

    NSMutableData *encoded = [[NSMutableData alloc] init];
    [map write:encoded];

    os_log_debug_binary(..., "generateAssertionObject", encoded);
    return [encoded copy];
}

#pragma mark - 7. 错误映射与行为备注

/*
一、返回的 assertion 对象：
   CBOR {
      "signature":         <DER ECDSA 签名>,
      "authenticatorData": <37 字节 authData>
   }

二、计数器更新时序：
   读取旧计数 n
     → 保存 n+1（先写 keychain）
     → 用旧计数 n 构造 authData
     → 计算 nonce / SecKeyCreateSignature
   如果保存成功但签名失败，keychain 计数已经递增，下一次会跳号；
   代码中没有看到恢复旧值的分支。

三、关键差异：
   - 所有运算本地完成，不发 Apple 注册请求；
   - 不调用 DeviceIdentityCopyAttestationDictionary；
   - authData 只有 37 字节（rpIdHash + 0x40 + counter）；
   - keyId 用于定位 keychain 中的 RK，不进入 nonce/签名消息；
   - 签名消息 = nonce = SHA256(authData || clientDataHash)。

四、错误对照（经 DeviceCheck _rewrapAsDCError: 转换）：
   -4 / -5  -> DCError 1 (FeatureUnsupported)
   -2       -> DCError 2 (InvalidInput)
   -3       -> DCError 3 (InvalidKey)
   -1 / 其他 -> DCError 0 (UnknownSystemFailure)
*/
