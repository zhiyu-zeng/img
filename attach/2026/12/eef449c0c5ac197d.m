// iOS 16.4 arm64e — App Attest attestKey 整条链路可读还原
//
// 目标调用：
//   -[DCAppAttestService attestKey:clientDataHash:completionHandler:]
//
// 主要镜像与地址（未加 ASLR slide 的静态 VA）：
//   DeviceCheck.framework
//     0x2093C9924 -[DCAppAttestService attestKey:clientDataHash:completionHandler:]
//     0x2093C9B08 attestKey XPC 代理错误 block
//     0x2093C9B74 attestKey XPC 回复 block
//     0x2093C9554 -[DCAppAttestService _rewrapAsDCError:]
//     0x2093C9450 -[DCAppAttestService _loadAppUUID]
//   devicecheckd
//     0x100002788 -[DCClientHandler appAttestationAttestKey:keyId:clientDataHash:completion:]
//   AppAttestInternal.framework
//     0x1F710E0B0 AppAttest_AppAttestation_AttestKey
//     0x1F710E72C ___AppAttest_AppAttestation_AttestKey_block_invoke
//     0x1F7109A48 createAppAttestationAuthenticatorDataFull
//     0x1F710D7F0 createGenericAuthenticatorDataFull
//     0x1F710D668 createGenericAuthenticatorDataShort
//     0x1F710944C generateBikPublicKeyDataCOSE
//     0x1F71043C8 AppAttest_Common_ValidateBikParameters
//     0x1F710AC78 loadCredentialKeychain
//     0x1F710AF24 saveAssertionCounterKeychain
//     0x1F710B03C loadAssertionCounterKeychain
//     0x1F7104604 AppAttest_Common_AttestKey
//     0x1F710477C createAnonymousAttestationRequest
//     0x1F7105518 getChipIDECID
//     0x1F7104F44 AppAttest_Common_AttestKeyRequest
//     0x1F7103C20 sendServerRequestWithError
//     0x1F71040A0 ___sendServerRequestWithError_block_invoke
//     0x1F71039F8 -[PinnedUrlDelegate URLSession:didReceiveChallenge:completionHandler:]
//     0x1F710A470 generateAttestationObject
//
// 说明：
//   * 按 IDA 控制流/反编译结果还原的可读伪代码，不是 Apple 原始源码。
//   * 私有函数名/参数类型按用途推断；省略 ARC retain/release、日志、栈保护、
//     重复错误样板。
//   * 常量、错误码、keychain 标签、HTTP 字段按二进制中实际数据还原。

#import <Foundation/Foundation.h>
#import <Security/Security.h>
#import <mach/message.h>

#pragma mark - 公共常量 / 错误

extern NSString *const AppAttestErrorDomain; // com.apple.appattest.error

static NSString *const kDeviceCheckMachService = @"com.apple.devicecheckd";
static NSString *const kAppUUIDDefaultsKey = @"com.apple.DC.AppAttestAppUUID";
static NSString *const kKeychainAccessGroup = @"com.apple.appattest.identities";

// DCError 数值：0=UnknownSystemFailure, 1=FeatureUnsupported, 2=InvalidInput,
//              3=InvalidKey, 4=ServerUnavailable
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
- (void)appAttestationAttestKey:(nullable NSString *)appUUID
                          keyId:(NSString *)keyId
                 clientDataHash:(NSData *)clientDataHash
                     completion:(void (^)(NSData * _Nullable attestationObject,
                                          NSError * _Nullable error))completion;
@end

@interface DCDeviceMetadataInterface : NSObject
+ (NSXPCInterface *)XPCInterface;
@end

@interface DCDeviceMetadataDaemonConnection : NSObject
@property (nonatomic, strong, nullable) NSXPCConnection *connection;
- (id<DCDeviceMetadataProtocol>)remoteObjectProxy:(void (^)(NSError *error))errorHandler;
@end

// connection 方法懒创建到 com.apple.devicecheckd 的 NSXPCConnection，
// 设置远端接口为 [DCDeviceMetadataInterface XPCInterface]，并注册 invalidation /
// interruption handler 清空连接。generateKey 与 attestKey 共用同一实现。

@interface DCAppAttestService : NSObject
- (nullable NSString *)_loadAppUUID;
- (nullable NSError *)_rewrapAsDCError:(nullable NSError *)error;

- (void)attestKey:(NSString *)keyId
   clientDataHash:(NSData *)clientDataHash
 completionHandler:(void (^)(NSData * _Nullable attestationObject,
                             NSError * _Nullable error))completionHandler;
@end

@implementation DCAppAttestService

// 0x2093C9450：读 NSUserDefaults["com.apple.DC.AppAttestAppUUID"]，
// 用 NSUUID 校验格式后返回原 NSString；缺失/非法返回 nil。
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

// 0x2093C9924
- (void)attestKey:(NSString *)keyId
   clientDataHash:(NSData *)clientDataHash
 completionHandler:(void (^)(NSData * _Nullable attestationObject,
                             NSError * _Nullable error))completionHandler {
    // __block 变量被回复 block 捕获，调用结束 invalidate 底层 XPC 连接
    __block DCDeviceMetadataDaemonConnection *connection =
        [[DCDeviceMetadataDaemonConnection alloc] init];

    // 0x2093C9B08：XPC 代理连接失败
    void (^xpcErrorHandler)(NSError *) = ^(NSError *error) {
        completionHandler(nil, [NSError dc_errorWithCode:0]); // DCErrorUnknownSystemFailure
    };

    id<DCDeviceMetadataProtocol> proxy = [connection remoteObjectProxy:xpcErrorHandler];

    // 可能为 nil；服务端会校验并解析
    NSString *appUUID = [self _loadAppUUID];

    // 0x2093C9B74：XPC 回复 (attestationObject, error)
    [proxy appAttestationAttestKey:appUUID
                             keyId:keyId
                    clientDataHash:clientDataHash
                        completion:^(NSData *attestationObject, NSError *internalError) {
        NSError *dcError = [self _rewrapAsDCError:internalError];
        completionHandler(attestationObject, dcError);
        [[connection connection] invalidate];
    }];
}

@end

#pragma mark - 2. devicecheckd

@interface DCClientHandler : NSObject
@property (nonatomic, strong) NSXPCConnection *connection;
@end

@implementation DCClientHandler

// 0x100002788
- (void)appAttestationAttestKey:(nullable NSString *)appUUID
                          keyId:(NSString *)keyId
                 clientDataHash:(NSData *)clientDataHash
                     completion:(void (^)(NSData * _Nullable,
                                          NSError * _Nullable))completion {
    audit_token_t callerToken = {};
    if (self.connection != nil) {
        // 私有 auditToken 访问器：取调用进程的 32 字节 audit token
        callerToken = self.connection.auditToken;
    }

    AppAttest_AppAttestation_AttestKey(&callerToken, appUUID, keyId, clientDataHash, completion);
}

@end

#pragma mark - 3. AppAttestInternal.framework — 主入口

// 0x1F710E0B0
// 参数：audit_token *, appUUID(NSString *), keyId(NSString *),
//       clientDataHash(NSData *), completion(^ (NSData *attestationObject, NSError *error))
void AppAttest_AppAttestation_AttestKey(const audit_token_t *callerToken,
                                        NSString *inputAppUUID,
                                        NSString *inputKeyId,
                                        NSData *clientDataHash,
                                        void (^completion)(NSData * _Nullable attestationObject,
                                                           NSError * _Nullable error)) {
    completion = [completion copy];
    if (completion == nil) {
        return;
    }

    NSError *error = nil;

    // 1) 基础能力
    if (!DeviceIdentityIsSupported()) {
        error = createAppAttestError("AppAttest_AppAttestation_AttestKey",
                                     257, -4, nil, @"Not supported");
        goto finishWithError;
    }

    // 2) SPI 客户端进程检查（白名单 devicecheckd / test runner）
    if (!isSupportedSPIClient(&error)) {
        error = createAppAttestError("AppAttest_AppAttestation_AttestKey",
                                     262, -4, error, @"Client is not supported.");
        goto finishWithError;
    }

    // 3) entitlement 校验（com.apple.appattest.spi / com.apple.security.attestation.access）
    if (!AppAttest_Common_ValidateEntitlements(&error)) {
        goto finishWithError;
    }

    // 4) 调用方应用资格
    if (!AppAttest_AppAttestation_IsEligibleApplication(callerToken)) {
        error = createAppAttestError("AppAttest_AppAttestation_AttestKey",
                                     272, -4, nil, @"Application not eligible");
        goto finishWithError;
    }

    // 5) 环境：1 = production，0 = development
    int environment = generateEnvironmentByAppSigning(callerToken);

    // 6) 解析标识：idA = 应用自身标识；idB = 有效应用标识（App Clip 为父应用）
    NSString *idA = nil;
    NSString *idB = nil;
    if (!extractApplicationIdentifiers(callerToken, &idA, &idB, &error)) {
        error = createAppAttestError("AppAttest_AppAttestation_AttestKey",
                                     281, -2, error,
                                     @"Unable to fetch application identifier");
        goto finishWithError;
    }

    // 7) 解析/校验 App UUID（keychain 中已保存的关联）
    NSString *resolvedUUID = resolveAppUUIDKeychain(inputAppUUID, idA, idB);
    if (resolvedUUID == nil) {
        error = createAppAttestError("AppAttest_AppAttestation_AttestKey",
                                     287, -2, nil, @"Invalid appUUID");
        goto finishWithError;
    }

    // 8) 输入参数校验
    if (![inputKeyId isKindOfClass:[NSString class]]) {
        error = createAppAttestError("AppAttest_AppAttestation_AttestKey",
                                     292, -2, nil, @"Invalid keyId");
        goto finishWithError;
    }

    if (![clientDataHash isKindOfClass:[NSData class]]) {
        error = createAppAttestError("AppAttest_AppAttestation_AttestKey",
                                     297, -2, nil, @"Invalid clientDataHash");
        goto finishWithError;
    }

    // 原二进制实际分支：要求 length < 0x21（即 <= 32 字节），不是强制 == 32
    if (clientDataHash.length >= 0x21) {
        error = createAppAttestError("AppAttest_AppAttestation_AttestKey",
                                     297, -2, nil, @"Invalid clientDataHash");
        goto finishWithError;
    }

    // 9) 读取 generateKey 阶段保存的 SecKeyRef
    SecKeyRef credentialKey = loadCredentialKeychain(environment, resolvedUUID, idB, inputKeyId);
    if (credentialKey == NULL) {
        error = createAppAttestError("AppAttest_AppAttestation_AttestKey",
                                     304, -3, nil, @"Failed to load keychain");
        goto finishWithError;
    }

    // 10) 计数 gate：>= 2 拒绝再次 attest
    NSNumber *storedCounter = loadAssertionCounterKeychain(environment, resolvedUUID, idB, inputKeyId);
    if (storedCounter != nil && storedCounter.intValue >= 2) {
        error = createAppAttestError("AppAttest_AppAttestation_AttestKey",
                                     310, -3, nil,
                                     @"Key already used, cannot be reattested.");
        CFRelease(credentialKey);
        goto finishWithError;
    }

    // 11) 构造 authData（注意：传入 authData 的 counter 恒为 0）
    NSNumber *zeroCounter = [[NSNumber alloc] initWithUnsignedInt:0];
    NSError *authError = nil;
    NSData *authData = createAppAttestationAuthenticatorDataFull(environment,
                                                                 idB,
                                                                 zeroCounter,
                                                                 credentialKey,
                                                                 &authError);
    if (authData == nil) {
        error = createAppAttestError("AppAttest_AppAttestation_AttestKey",
                                     320, -3, authError,
                                     @"Failed to generate authenticator data");
        CFRelease(credentialKey);
        goto finishWithError;
    }

    // 12) 构造最终完成 block（0x1F710E72C）
    // 捕获：environment、resolvedUUID、idB、inputKeyId、authData、completion
    void (^attestCompletion)(NSDictionary * _Nullable response, NSError * _Nullable error) =
        ^(NSDictionary *response, NSError *networkError) {
            // 见下方 block_invoke 实现
            __AppAttest_AppAttestation_AttestKey_block_invoke(environment,
                                                               resolvedUUID,
                                                               idB,
                                                               inputKeyId,
                                                               authData,
                                                               completion,
                                                               response,
                                                               networkError);
        };

    // 13) 发起证明请求（异步，最终由 attestCompletion 回调）
    AppAttest_Common_AttestKey(/*type*/ 0,
                               environment,
                               idB,
                               credentialKey,
                               authData,
                               clientDataHash,
                               attestCompletion);

    CFRelease(credentialKey);
    return;

finishWithError:
    os_log_debug(..., "AttestKey failed: %@", error);
    completion(nil, error);
}

#pragma mark - 4. authData 构造

// 0x1F7109A48
NSData *createAppAttestationAuthenticatorDataFull(int environment,
                                                  NSString *appIdentifier,
                                                  NSNumber *counter,
                                                  SecKeyRef credentialKey,
                                                  NSError **error) {
    if (![appIdentifier isKindOfClass:[NSString class]]) {
        if (error) {
            *error = createAppAttestError("createAppAttestationAuthenticatorDataFull",
                                          401, -2, nil, @"Invalid counter");
        }
        return nil;
    }

    // rpIdHash = SHA256(UTF8(appIdentifier / idB))
    NSData *rpIdHash = getSHA256([appIdentifier dataUsingEncoding:NSUTF8StringEncoding]);

    const char *envString = (environment == 1) ? "appattest" : "appattestdevelop";
    NSData *envData = [NSData dataWithBytes:envString length:16];
    if (envData.length != 16) {
        if (error) {
            *error = createAppAttestError("createAppAttestationAuthenticatorDataFull",
                                          413, -1, nil, @"Invalid aaguid length!");
        }
        return nil;
    }

    // flags = 0x40 (AT), counter 由调用方传入 0
    return createGenericAuthenticatorDataFull(envData, rpIdHash, 0x40, counter,
                                              credentialKey, error);
}

// 0x1F710D7F0
NSData *createGenericAuthenticatorDataFull(NSData *envData,
                                           NSData *rpIdHash,
                                           uint8_t flags,
                                           NSNumber *counter,
                                           SecKeyRef credentialKey,
                                           NSError **error) {
    NSError *tmpError = nil;

    // COSE_Key 公钥
    NSData *cosePublicKey = generateBikPublicKeyDataCOSE(credentialKey, &tmpError);
    if (cosePublicKey == nil) {
        if (error) {
            *error = createAppAttestError("createGenericAuthenticatorDataFull",
                                          80, -3, tmpError,
                                          @"Unable to generate credentialId.");
        }
        return nil;
    }

    // rpIdHash(32) || flags(1) || counter(4, big-endian)
    NSData *prefix = createGenericAuthenticatorDataShort(rpIdHash, flags, counter, &tmpError);
    if (prefix == nil) {
        if (error) {
            *error = createAppAttestError("createGenericAuthenticatorDataFull",
                                          86, -1, tmpError,
                                          @"Unable to generate authenticator data");
        }
        return nil;
    }

    NSMutableData *authData = [prefix mutableCopy];
    [authData appendData:envData]; // 16 字节 AAGUID / environment
    if (envData.length != 16) {
        if (error) {
            *error = createAppAttestError("createGenericAuthenticatorDataFull",
                                          92, -1, nil, @"Invalid aaguid length!");
        }
        return nil;
    }

    // credentialId = SHA256(公钥 X9.62 非压缩点)
    NSData *credentialId = generateCredentialId(credentialKey, &tmpError);
    if (credentialId == nil || credentialId.length != 32) {
        if (error) {
            *error = createAppAttestError("createGenericAuthenticatorDataFull",
                                          99, -1, tmpError,
                                          @"Invalid credentialId length!");
        }
        return nil;
    }

    // 两字节大端 credentialId 长度 0x0020
    uint16_t credentialIdLength = 0x0020;
    [authData appendBytes:&credentialIdLength length:2];
    [authData appendData:credentialId];
    [authData appendData:cosePublicKey];

    return [authData copy];
}

// 0x1F710D668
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

// ---------------------------------------------------------------------------
// COSE_Key 公钥
// ---------------------------------------------------------------------------

// 0x1F710944C
NSData *generateBikPublicKeyDataCOSE(SecKeyRef key, NSError **error) {
    if (!AppAttest_Common_ValidateBikParameters(key)) {
        if (error) {
            *error = createAppAttestError("generateBikPublicKeyDataCOSE",
                                          288, -3, nil, @"Invalid bik.");
        }
        return nil;
    }

    SecKeyRef publicKey = SecKeyCopyPublicKey(key);
    if (publicKey == NULL) {
        if (error) {
            *error = createAppAttestError("generateBikPublicKeyDataCOSE",
                                          294, -3, nil,
                                          @"Failed to copy RK public key.");
        }
        return nil;
    }

    CFErrorRef cfError = NULL;
    NSData *external = CFBridgingRelease(SecKeyCopyExternalRepresentation(publicKey, &cfError));
    CFRelease(publicKey);
    if (external == nil) {
        if (error) {
            *error = createAppAttestError("generateBikPublicKeyDataCOSE",
                                          299, -3, (__bridge NSError *)cfError,
                                          @"Failed to encode RK public key as data.");
        }
        return nil;
    }

    // corecrypto：P-256 公钥分解为 x(32) / y(32)
    uint8_t x[32] = {}, y[32] = {};
    size_t xLen = 32, yLen = 32;
    ccec_ctx_t ctx;
    ccec_cp_t cp = ccec_cp_256();
    ccec_import_pub(cp, external.length, external.bytes, &ctx);
    if (ccec_get_pubkey_components(&ctx, &yLen, y, &xLen, x) != 0) {
        if (error) {
            *error = createAppAttestError("generateBikPublicKeyDataCOSE",
                                          308, -1, nil,
                                          @"Unable to extract fields from public key");
        }
        return nil;
    }

    if (xLen > 32 || yLen >= 33) {
        if (error) {
            *error = createAppAttestError("generateBikPublicKeyDataCOSE",
                                          313, -1, nil,
                                          @"The EC2 fields are not the expect length!");
        }
        return nil;
    }

    // COSE_Key:
    //   1  (kty) = 2      EC2
    //   3  (alg) = -7     ES256
    //  -1  (crv) = 1      P-256
    //  -2  (x)   = x bytes
    //  -3  (y)   = y bytes
    CBORMap *map = [[CBORMap alloc] init];
    [map setKey:[[CBORUnsigned alloc] initWith:1] value:[[CBORUnsigned alloc] initWith:2]];
    [map setKey:[[CBORUnsigned alloc] initWith:3] value:[[CBORNegative alloc] initWith:-7]];
    [map setKey:[[CBORNegative alloc] initWith:-1] value:[[CBORUnsigned alloc] initWith:1]];
    [map setKey:[[CBORNegative alloc] initWith:-2]
           value:[[CBORData alloc] initWith:[NSMutableData dataWithBytes:x length:xLen]]];
    [map setKey:[[CBORNegative alloc] initWith:-3]
           value:[[CBORData alloc] initWith:[NSMutableData dataWithBytes:y length:yLen]]];

    NSMutableData *encoded = [[NSMutableData alloc] init];
    [map write:encoded];
    if (encoded.length >= 0x4E) {
        if (error) {
            *error = createAppAttestError(
                "generateBikPublicKeyDataCOSE", 341, -1, nil,
                @"The final COSE_Key public key is not the expected length!");
        }
        return nil;
    }

    return [encoded copy];
}

// 0x1F71043C8
// 校验 key 属性：
//   kSecAttrTokenID == kSecAttrTokenIDSecureEnclave
//   kSecAttrKeySizeInBits == 256 或 384
//   kSecAttrKeyType == ECSECPrimeRandom 或 ECSECPrimeRandomPKA
BOOL AppAttest_Common_ValidateBikParameters(SecKeyRef key) {
    if (key == NULL) {
        return NO;
    }

    CFDictionaryRef attrs = SecKeyCopyAttributes(key);
    if (attrs == NULL) {
        return NO;
    }

    NSString *tokenID = (__bridge NSString *)CFDictionaryGetValue(attrs, kSecAttrTokenID);
    if (![tokenID isKindOfClass:[NSString class]] ||
        [tokenID compare:(__bridge NSString *)kSecAttrTokenIDSecureEnclave] != NSOrderedSame) {
        CFRelease(attrs);
        return NO;
    }

    NSNumber *bits = (__bridge NSNumber *)CFDictionaryGetValue(attrs, kSecAttrKeySizeInBits);
    if (![bits isKindOfClass:[NSNumber class]] ||
        (bits.unsignedLongValue != 256 && bits.unsignedLongValue != 384)) {
        CFRelease(attrs);
        return NO;
    }

    NSString *keyType = (__bridge NSString *)CFDictionaryGetValue(attrs, kSecAttrKeyType);
    BOOL typeOK = [keyType isKindOfClass:[NSString class]] &&
        ([keyType compare:(__bridge NSString *)kSecAttrKeyTypeECSECPrimeRandom] == NSOrderedSame ||
         [keyType compare:(__bridge NSString *)kSecAttrKeyTypeECSECPrimeRandomPKA] == NSOrderedSame);

    CFRelease(attrs);
    return typeOK;
}

#pragma mark - 5. 凭据与计数器 keychain

// 0x1F710AC78
// label = buildKeychainLabel(env, uuid, idB, keyId) = "aa:...:rk"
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
    // copy_keychain_item 返回 +1 对象；转为 retained SecKeyRef
    return (SecKeyRef)item;
}

// 0x1F710AF24
// 参数顺序与调用点一致：counter, environment, appUUID, idB, keyId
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
    // 以 data 形式存放在同一 group/label 下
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

#pragma mark - 6. 公共证明请求

// 0x1F7104604
// type 0 = App Attest；type 1 无效；type 2 走 WebAuthn 路径
void AppAttest_Common_AttestKey(int type,
                                int environment,
                                NSString *appIdentifier,
                                SecKeyRef credentialKey,
                                NSData *authData,
                                NSData *clientDataHash,
                                void (^completion)(NSDictionary * _Nullable response,
                                                   NSError * _Nullable error)) {
    if (type == 1) {
        NSError *error = createAppAttestError("AppAttest_Common_AttestKey",
                                              316, -1, nil, @"Invalid request type.");
        if (completion) {
            completion(nil, error);
        }
        return;
    }

    NSError *error = nil;
    NSDictionary *requestDict = createAnonymousAttestationRequest(type,
                                                                  environment,
                                                                  appIdentifier,
                                                                  credentialKey,
                                                                  authData,
                                                                  clientDataHash,
                                                                  &error);
    if (requestDict == nil) {
        NSError *wrapped = createAppAttestError("AppAttest_Common_AttestKey",
                                                313, -1, error,
                                                @"Failed to copy certificate info.");
        if (completion) {
            completion(nil, wrapped);
        }
        return;
    }

    AppAttest_Common_AttestKeyRequest(type,
                                      environment,
                                      requestDict,
                                      credentialKey,
                                      completion,
                                      60.0);
}

// 0x1F7105518
// ChipID / UniqueChipID → UTF8 字符串 "%08llX-%016llX"
NSData *getChipIDECID(NSError **error) {
    NSNumber *uniqueChipID = MGCopyAnswer(CFSTR("UniqueChipID"), NULL);
    if (![uniqueChipID isKindOfClass:[NSNumber class]]) {
        if (error) {
            *error = createAppAttestError("getChipIDECID",
                                          273, -1, nil, @"Failed to retrieve %@.");
        }
        return nil;
    }

    NSNumber *chipID = MGCopyAnswer(CFSTR("ChipID"), NULL);
    if (![chipID isKindOfClass:[NSNumber class]]) {
        if (error) {
            *error = createAppAttestError("getChipIDECID",
                                          283, -1, nil, @"Failed to retrieve %@.");
        }
        return nil;
    }

    NSString *text = [NSString stringWithFormat:@"%08llX-%016llX",
                      chipID.longLongValue,
                      uniqueChipID.longLongValue];
    return [text dataUsingEncoding:NSUTF8StringEncoding];
}

// 0x1F710477C
NSDictionary *createAnonymousAttestationRequest(int type,
                                                int environment,
                                                NSString *appIdentifier,
                                                SecKeyRef credentialKey,
                                                NSData *authData,
                                                NSData *clientDataHash,
                                                NSError **error) {
    if (![authData isKindOfClass:[NSData class]]) {
        if (error) {
            *error = createAppAttestError("createAnonymousAttestationRequest",
                                          480, -2, nil,
                                          @"AuthenticatorData cannot be empty.");
        }
        return nil;
    }

    if (![clientDataHash isKindOfClass:[NSData class]]) {
        if (error) {
            *error = createAppAttestError("createAnonymousAttestationRequest",
                                          485, -2, nil,
                                          @"Nonce cannot be empty.");
        }
        return nil;
    }

    // nonce = SHA256(authData || clientDataHash)
    NSMutableData *nonceInput = [[NSMutableData alloc] initWithData:authData];
    [nonceInput appendData:clientDataHash];
    NSData *nonce = getSHA256(nonceInput);
    if (nonce == nil) {
        if (error) {
            *error = createAppAttestError("createAnonymousAttestationRequest",
                                          494, -1, nil,
                                          @"Failed to generate nonce.");
        }
        return nil;
    }

    // chipIDECID
    NSError *tmpError = nil;
    NSData *chipIDECID = getChipIDECID(&tmpError);
    if (chipIDECID == nil) {
        if (error) {
            *error = createAppAttestError("createAnonymousAttestationRequest",
                                          500, -1, tmpError,
                                          @"Failed to generate chip/ecid");
        }
        return nil;
    }

    NSMutableDictionary *request = [[NSMutableDictionary alloc] init];
    if (request == nil) {
        if (error) {
            *error = createAppAttestError("createAnonymousAttestationRequest",
                                          507, -1, nil,
                                          @"Failed to allocate dictionary.");
        }
        return nil;
    }

    NSDictionary *options = nil;

    if (type == 2) {
        // WebAuthn 路径（与本链路无关，保留示意）
        options = @{
            (__bridge id)kMAOptionsBAAValidity: @1440, // 0x1F7104B18 → 0x21CCC6E10
            (__bridge id)kMAOptionsBAAOIDSToInclude: @[
                (__bridge id)kMAOptionsBAAOIDNonce
            ],
            (__bridge id)kMAOptionsBAANonce: nonce,
        };
        request[@"requestOrigin"] = @"webauthn";
    } else if (type == 0) {
        if (![appIdentifier isKindOfClass:[NSString class]]) {
            if (error) {
                *error = createAppAttestError("createAnonymousAttestationRequest",
                                              513, -1, tmpError,
                                              @"Incorrect parameters for App Attestation");
            }
            return nil;
        }

        options = @{
            (__bridge id)kMAOptionsBAAValidity: @1440, // 0x1F71048AC → 0x21CCC6E10
            (__bridge id)kMAOptionsBAAOIDSToInclude: @[
                (__bridge id)kMAOptionsBAAOIDKeyUsageProperties,
                (__bridge id)kMAOptionsBAAOIDDeviceOSInformation,
                (__bridge id)kMAOptionsBAAOIDNonce,
            ],
            (__bridge id)kMAOptionsBAANonce: nonce,
            (__bridge id)kMAOptionsBAAAppIDKey: appIdentifier,
        };

        request[@"requestOrigin"] = @"appattestation";
        request[@"appID"] = appIdentifier;
    }

    NSMutableDictionary *mutableOptions = [options mutableCopy];
    if (!DeviceIdentityUCRTAttestationSupported()) {
        mutableOptions[(__bridge id)kMAOptionsBAASCRTAttestation] = @YES;
    }

    request[@"environment"] = (environment == 1) ? @"production" : @"development";

    // 0x1F7104C2C → 0x1CCFF3B20。下游分支见 DeviceIdentityCopyAttestationDictionary.m。
    // 本调用未设置 UseXPC，DeviceIdentity 在进程内调用 create_baa_info。
    CFErrorRef cfError = NULL;
    CFDictionaryRef attestationDict =
        DeviceIdentityCopyAttestationDictionary(credentialKey,
                                                (__bridge CFDictionaryRef)mutableOptions,
                                                &cfError);
    if (attestationDict == NULL) {
        if (error) {
            *error = createAppAttestError("createAnonymousAttestationRequest",
                                          557, -1, (__bridge NSError *)cfError,
                                          @"Failed to copy attestation dictionary.");
        }
        return nil;
    }

    // XML plist (format 100) → Base64
    NSError *plistError = nil;
    NSData *plistData = [NSPropertyListSerialization
        dataWithPropertyList:(__bridge id)attestationDict
                      format:NSPropertyListXMLFormat_v1_0
                     options:0
                       error:&plistError];
    CFRelease(attestationDict);

    if (plistData == nil) {
        if (error) {
            *error = createAppAttestError("createAnonymousAttestationRequest",
                                          564, -1, plistError,
                                          @"Could not convert dictionary to xml data.");
        }
        return nil;
    }

    request[@"attUIKtoBIK"] = [plistData base64EncodedStringWithOptions:0];
    request[@"chipIDECID"] = [chipIDECID base64EncodedStringWithOptions:0];
    request[@"authenticatorData"] = [authData base64EncodedStringWithOptions:0];
    request[@"clientDataHash"] = [clientDataHash base64EncodedStringWithOptions:0];

    // 内部安全策略 / 调试开关
    if (os_variant_allows_internal_security_policies()) {
        SecTaskRef selfTask = SecTaskCreateFromSelf(kCFAllocatorDefault);
        BOOL enableDebug = NO;
        if (selfTask != NULL) {
            NSNumber *daemonCheck = (__bridge NSNumber *)SecTaskCopyValueForEntitlement(
                selfTask, CFSTR("com.apple.appattest.daemoncheck"), NULL);
            if ([daemonCheck isKindOfClass:[NSNumber class]]) {
                enableDebug = !daemonCheck.boolValue;
            }
            CFRelease(selfTask);
        }

        NSUserDefaults *dcDefaults = [[NSUserDefaults alloc] initWithSuiteName:@"com.apple.DeviceCheck"];
        if ([dcDefaults boolForKey:@"AAADisableTracking"] || enableDebug) {
            request[@"DEBUG_notracking"] = @YES;
        }
    }

    return [request copy];
}

#pragma mark - 7. HTTP 请求与 TLS Pinning

// 0x1F7104F44
void AppAttest_Common_AttestKeyRequest(int type,
                                       int environment,
                                       NSDictionary *requestDict,
                                       SecKeyRef credentialKey,
                                       void (^completion)(NSDictionary * _Nullable response,
                                                          NSError * _Nullable error),
                                       NSTimeInterval timeout) {
    if (requestDict == nil) {
        NSError *error = createAppAttestError("AppAttest_Common_AttestKeyRequest",
                                              361, -1, nil,
                                              @"Failed to copy certificate info.");
        if (completion) completion(nil, error);
        return;
    }

    NSError *error = nil;
    NSData *jsonBody = [NSJSONSerialization dataWithJSONObject:requestDict
                                                       options:1
                                                         error:&error];
    if (jsonBody == nil) {
        NSError *wrap = createAppAttestError("AppAttest_Common_AttestKeyRequest",
                                             372, -1, error,
                                             @"Failed to convert dictionary to data");
        if (completion) completion(nil, wrap);
        return;
    }

    NSData *signature = nil;
    if (type != 1) {
        CFErrorRef cfError = NULL;
        signature = CFBridgingRelease(SecKeyCreateSignature(
            credentialKey,
            CFSTR("algid:sign:ECDSA:message-X962:SHA256"),
            (__bridge CFDataRef)jsonBody,
            &cfError));
        if (signature == nil) {
            NSError *wrap = createAppAttestError("AppAttest_Common_AttestKeyRequest",
                                                 385, -3, (__bridge NSError *)cfError,
                                                 @"Failed to generate signature");
            if (completion) completion(nil, wrap);
            return;
        }
    }

    NSMutableURLRequest *request = [[NSMutableURLRequest alloc] init];
    request.cachePolicy = NSURLRequestUseProtocolCachePolicy;
    request.timeoutInterval = timeout; // 60.0
    request.HTTPMethod = @"POST";
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    [request setValue:[NSString stringWithFormat:@"%lu", (unsigned long)jsonBody.length]
   forHTTPHeaderField:@"Content-Length"];
    request.HTTPBody = jsonBody;

    // off_215E0E188 = { "AppAttest", "Enterprise", "WebAuthn" }
    NSString *product = (type == 0) ? @"AppAttest" :
                        (type == 1) ? @"Enterprise" :
                        (type == 2) ? @"WebAuthn" : @"???";
    NSString *userAgent = [[NSString alloc] initWithFormat:@"AppAttest (%@-69.1) - %@",
                           product,
                           copy_current_process_name()];
    if (userAgent == nil) {
        NSError *wrap = createAppAttestError("AppAttest_Common_AttestKeyRequest",
                                             402, -1, nil,
                                             @"Failed to create user agent string.");
        if (completion) completion(nil, wrap);
        return;
    }

    if (signature != nil) {
        [request setValue:[signature base64EncodedStringWithOptions:0]
       forHTTPHeaderField:@"signature"];
    }
    [request setValue:userAgent forHTTPHeaderField:@"User-Agent"];

    NSURL *url = (environment == 1)
        ? [NSURL URLWithString:@"https://register.appattest.apple.com/v1/attest"]
        : [NSURL URLWithString:@"https://register-development.appattest.apple.com/v1/attest"];

    // 内部调试 URL 覆盖
    if (os_variant_allows_internal_security_policies()) {
        NSUserDefaults *dcDefaults = [[NSUserDefaults alloc] initWithSuiteName:@"com.apple.DeviceCheck"];
        NSDictionary *domain = [dcDefaults persistentDomainForName:@"com.apple.DeviceCheck"];
        id override = [domain objectForKeyedSubscript:@"AAAOverrideURL"];
        if ([override isKindOfClass:[NSString class]]) {
            url = [NSURL URLWithString:override];
        }
    }
    request.URL = url;

    NSError *sendError = nil;
    NSData *responseData = sendServerRequestWithError(request, &sendError);
    if (responseData == nil) {
        if (completion) completion(nil, sendError);
        return;
    }

    NSError *parseError = nil;
    id json = [NSJSONSerialization JSONObjectWithData:responseData
                                              options:1
                                                error:&parseError];
    if ([json isKindOfClass:[NSDictionary class]]) {
        if (completion) completion(json, nil);
    } else {
        NSError *wrap = createAppAttestError("AppAttest_Common_AttestKeyRequest",
                                             442, -6, parseError,
                                             @"Unable to parse response");
        if (completion) completion(nil, wrap);
    }
}

// 0x1F71039F8
@interface PinnedUrlDelegate : NSObject <NSURLSessionDelegate>
@property (nonatomic, copy) NSString *host;
- (instancetype)initWithHost:(NSString *)host;
@end

@implementation PinnedUrlDelegate

- (instancetype)initWithHost:(NSString *)host {
    if ((self = [super init])) {
        _host = [host copy];
    }
    return self;
}

- (void)URLSession:(NSURLSession *)session
    didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge
    completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition,
                                NSURLCredential * _Nullable))completionHandler {
    // 内部策略 + com.apple.DeviceCheck defaults 中 AAADisablePinning == YES
    if (os_variant_allows_internal_security_policies()) {
        NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:@"com.apple.DeviceCheck"];
        if ([defaults boolForKey:@"AAADisablePinning"]) {
            completionHandler(NSURLSessionAuthChallengePerformDefaultHandling, nil);
            return;
        }
    }

    if (![[challenge.protectionSpace.authenticationMethod
            isEqualToString:NSURLAuthenticationMethodServerTrust]]) {
        completionHandler(NSURLSessionAuthChallengePerformDefaultHandling, nil);
        return;
    }

    SecTrustRef serverTrust = challenge.protectionSpace.serverTrust;

    // Apple 自定义 SSL Pinned 策略，OID 1.2.840.113635.100.6.27.53
    SecPolicyRef policy = SecPolicyCreateAppleSSLPinned(
        CFSTR("App Attestation Server Auth"),
        (__bridge CFStringRef)self.host,
        0,
        CFSTR("1.2.840.113635.100.6.27.53"));

    if (policy != NULL) {
        OSStatus status = SecTrustSetPolicies(serverTrust, policy);
        CFRelease(policy);
        if (status == 0) {
            CFErrorRef trustError = NULL;
            if (SecTrustEvaluateWithError(serverTrust, &trustError)) {
                completionHandler(NSURLSessionAuthChallengeUseCredential,
                                  [NSURLCredential credentialForTrust:serverTrust]);
                return;
            }
            os_log_debug(..., "pinning trust evaluation failed: %@", trustError);
        }
    }

    completionHandler(NSURLSessionAuthChallengeCancelAuthenticationChallenge, nil);
}

@end

// 0x1F7103C20
NSData * _Nullable sendServerRequestWithError(NSURLRequest *request, NSError **error) {
    if (request == nil) {
        if (error) {
            *error = createAppAttestError("sendServerRequestWithError",
                                          119, -2, nil, @"Invalid input.");
        }
        return nil;
    }

    dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
    if (semaphore == nil) {
        if (error) {
            *error = createAppAttestError("sendServerRequestWithError",
                                          125, -1, nil,
                                          @"Failed to create semaphore.");
        }
        return nil;
    }

    PinnedUrlDelegate *delegate = [[PinnedUrlDelegate alloc] initWithHost:request.URL.host];
    NSURLSessionConfiguration *config = [NSURLSessionConfiguration defaultSessionConfiguration];
    NSURLSession *session = [NSURLSession sessionWithConfiguration:config
                                                           delegate:delegate
                                                      delegateQueue:nil];
    if (session == nil) {
        if (error) {
            *error = createAppAttestError("sendServerRequestWithError",
                                          143, -1, nil,
                                          @"Failed to create session.");
        }
        return nil;
    }

    __block NSData *resultData = nil;
    __block NSError *resultError = nil;
    __block NSInteger statusCode = 0;

    NSURLSessionDataTask *task =
        [session dataTaskWithRequest:request
                   completionHandler:^(NSData *data, NSURLResponse *response, NSError *taskError) {
            // 0x1F71040A0
            NSHTTPURLResponse *http = (NSHTTPURLResponse *)response;
            statusCode = http.statusCode;
            NSString *dateHeader = [http valueForHTTPHeaderField:@"Date"];
            NSString *traceID = [http valueForHTTPHeaderField:@"X-B3-TraceId"];

            if (data == nil || taskError != nil) {
                if (statusCode == 0) {
                    // 传输失败，无 HTTP 响应
                    resultError = createAppAttestError(
                        "sendServerRequestWithError_block_invoke",
                        157, -7, taskError, @"Network communication error");
                } else {
                    resultError = createAppAttestError(
                        "sendServerRequestWithError_block_invoke",
                        159, -1, taskError,
                        @"Failed to send HTTP request to %@ (proxy settings: %@ // session: %@): %ld");
                }
            } else if (statusCode == 200) {
                resultData = [NSData dataWithData:data];
            } else {
                if ([dateHeader isKindOfClass:[NSString class]] &&
                    [traceID isKindOfClass:[NSString class]]) {
                    os_log_default("Invalid server response - (%ld) (%{public}s) (%{public}s)",
                                   (long)statusCode,
                                   dateHeader.UTF8String,
                                   traceID.UTF8String);
                }

                // 500..599 → -7 (ServerUnavailable)，其他 → -6 (InvalidKey)
                int code = (statusCode >= 500 && statusCode < 600) ? -7 : -6;
                resultError = createAppAttestError(
                    "sendServerRequestWithError_block_invoke",
                    177, code, nil,
                    [NSString stringWithFormat:@"Server error: %ld (%@)",
                        (long)statusCode,
                        [NSHTTPURLResponse localizedStringForStatusCode:statusCode]]);
            }

            dispatch_semaphore_signal(semaphore);
        }];

    [task resume];
    dispatch_semaphore_wait(semaphore, DISPATCH_TIME_FOREVER);
    [session invalidateAndCancel];

    if (resultError != nil && error != NULL) {
        *error = resultError;
    }
    return resultData;
}

#pragma mark - 8. 响应处理 block_invoke 与 CBOR 输出

// 0x1F710E72C
// response 是服务端 JSON 解析后的字典，期望包含：
//   "attestationDataReceipt": NSString (Base64)
//   "certs": NSString (Base64 PEM)
void __AppAttest_AppAttestation_AttestKey_block_invoke(
    int environment,
    NSString *resolvedUUID,
    NSString *idB,
    NSString *keyId,
    NSData *authData,
    void (^completion)(NSData * _Nullable, NSError * _Nullable),
    id response,
    NSError *responseError) {

    NSError *finalError = nil;
    NSData *finalObject = nil;

    if (![response isKindOfClass:[NSDictionary class]]) {
        if (responseError != nil &&
            [responseError.domain isEqualToString:AppAttestErrorDomain]) {
            finalError = responseError;
        } else {
            finalError = createAppAttestError(
                "AppAttest_AppAttestation_AttestKey_block_invoke",
                341, -6, responseError, @"Invalid server response");
        }
        goto done;
    }

    NSDictionary *dict = (NSDictionary *)response;
    NSString *receiptBase64 = dict[@"attestationDataReceipt"];
    NSString *certsBase64 = dict[@"certs"];

    if (![receiptBase64 isKindOfClass:[NSString class]] ||
        ![certsBase64 isKindOfClass:[NSString class]]) {
        finalError = createAppAttestError(
            "AppAttest_AppAttestation_AttestKey_block_invoke",
            345, -6, nil, @"Invalid response");
        goto done;
    }

    // Base64 解码（忽略未知字符，options:1）
    NSData *receiptData = [[NSData alloc] initWithBase64EncodedData:[receiptBase64 dataUsingEncoding:NSUTF8StringEncoding]
                                                           options:1];
    NSData *certsPEMData = [[NSData alloc] initWithBase64EncodedData:[certsBase64 dataUsingEncoding:NSUTF8StringEncoding]
                                                             options:1];

    // PEM "CERTIFICATE" 解析
    NSError *pemError = nil;
    NSArray *certs = lockcrypto_decode_pems(certsPEMData, @"CERTIFICATE", &pemError);
    if (pemError != nil) {
        finalError = pemError;
        goto done;
    }

    if (certs.count != 2) {
        finalError = createAppAttestError(
            "AppAttest_AppAttestation_AttestKey_block_invoke",
            362, -3, nil, @"The received cert chain length must be 2!");
        goto done;
    }

    // 先把 assertion counter 写入 keychain = 1
    NSNumber *counterOne = [[NSNumber alloc] initWithUnsignedInt:1];
    if (!saveAssertionCounterKeychain(counterOne, environment, resolvedUUID, idB, keyId)) {
        finalError = createAppAttestError(
            "AppAttest_AppAttestation_AttestKey_block_invoke",
            367, -3, nil, @"Unable to set counter for authenticator data");
        goto done;
    }

    // 构造最终 CBOR 证明对象
    NSError *cborError = nil;
    finalObject = generateAttestationObject(authData, certs, receiptData, &cborError);
    if (finalObject == nil) {
        finalError = cborError;
        goto done;
    }

done:
    if (finalError != nil) {
        os_log_debug(..., "AttestKey completion failed: %@", finalError);
    }
    completion(finalObject, finalError);
}

// 0x1F710A470
// 输出 CBOR:
//   {
//     "fmt":      "apple-appattest",
//     "authData": <authData bytes>,
//     "attStmt":  {
//       "x5c":     [ <cert #0>, <cert #1> ],
//       "receipt": <attestationDataReceipt bytes>
//     }
//   }
NSData *generateAttestationObject(NSData *authData,
                                  NSArray *certs,
                                  NSData *receipt,
                                  NSError **error) {
    // x5c：按原顺序把每张证书包装成 CBOR 数据项
    NSMutableArray *x5c = [[NSMutableArray alloc] init];
    if (certs != nil && certs.count == 2) {
        for (NSUInteger i = 0; i < certs.count; i++) {
            id cert = certs[i];
            os_log_debug_binary(..., "generateAttestationObject:cert", cert);
            [x5c addObject:[[CBORData alloc] initWith:cert]];
        }
    }

    CBORMap *attStmt = [[CBORMap alloc] init];
    [attStmt setKey:[[CBORText alloc] initWith:@"x5c"]
              value:x5c];
    [attStmt setKey:[[CBORText alloc] initWith:@"receipt"]
              value:[[CBORData alloc] initWith:receipt]];

    CBORMap *top = [[CBORMap alloc] init];
    [top setKey:[[CBORText alloc] initWith:@"authData"]
           value:[[CBORData alloc] initWith:authData]];
    [top setKey:[[CBORText alloc] initWith:@"fmt"]
           value:[[CBORText alloc] initWith:@"apple-appattest"]];
    [top setKey:[[CBORText alloc] initWith:@"attStmt"]
           value:attStmt];

    NSMutableData *out = [[NSMutableData alloc] init];
    [top write:out];
    os_log_debug_binary(..., "generateAttestationObject:finalObject", out);

    if (error && out == nil) {
        *error = nil;
    }
    return [out copy];
}

#pragma mark - 9. 文字版全链路

/*
  App
   └─ -[DCAppAttestService attestKey:clientDataHash:completionHandler:]
       ├─ DCDeviceMetadataDaemonConnection remoteObjectProxy:
       ├─ _loadAppUUID → NSUserDefaults["com.apple.DC.AppAttestAppUUID"] 校验
       └─ XPC appAttestationAttestKey:appUUID keyId:keyId
              clientDataHash:clientDataHash completion:
           └─ devicecheckd DCClientHandler
               ├─ 取 NSXPCConnection.auditToken
               └─ AppAttest_AppAttestation_AttestKey
                   ├─ DeviceIdentityIsSupported / isSupportedSPIClient
                   ├─ ValidateEntitlements / IsEligibleApplication
                   ├─ environment / idA / idB
                   ├─ resolveAppUUIDKeychain(appUUID, idA, idB)
                   ├─ keyId 是 NSString；clientDataHash 是 NSData 且 length < 0x21
                   ├─ loadCredentialKeychain → SecKeyRef
                   ├─ loadAssertionCounterKeychain → >=2 则拒绝
                   ├─ createAppAttestationAuthenticatorDataFull(env, idB, @0, key)
                   │    authData = SHA256(idB) || 0x40 || be32(0)
                   │               || aaguid16 || 0x0020 || SHA256(pubkey)
                   │               || COSE_Key(x,y)
                   └─ AppAttest_Common_AttestKey(type=0, env, idB, key,
                                                 authData, clientDataHash, block)
                       ├─ createAnonymousAttestationRequest
                       │    nonce = SHA256(authData || clientDataHash)
                       │    chipIDECID = "%08llX-%016llX"(ChipID, UniqueChipID)
                       │    DeviceIdentityCopyAttestationDictionary(key, options)
                       │    request JSON:
                       │      requestOrigin = "appattestation"
                       │      appID = idB
                       │      environment = "production"|"development"
                       │      attUIKtoBIK = b64(XML plist(dictionary))
                       │      chipIDECID = b64(chipIDECID string)
                       │      authenticatorData = b64(authData)
                       │      clientDataHash = b64(clientDataHash)
                       │      [DEBUG_notracking = @YES]
                       └─ AppAttest_Common_AttestKeyRequest
                            body = JSON(request)
                            signature = SecKeyCreateSignature(key,
                              "algid:sign:ECDSA:message-X962:SHA256", body)
                            POST register(-development).appattest.apple.com/v1/attest
                            headers: Content-Type/Content-Length/signature/User-Agent
                            SSL pinning OID 1.2.840.113635.100.6.27.53
                            └─ 响应 JSON
                                ├─ 非字典：invalid server response (-6)
                                ├─ 缺 attestationDataReceipt / certs：invalid response (-6)
                                ├─ Base64/PEM 解码证书，count 必须 == 2
                                ├─ saveAssertionCounterKeychain(@1, env, uuid, idB, keyId)
                                ├─ generateAttestationObject(authData, certs, receipt)
                                │    CBOR { fmt, authData, attStmt{x5c, receipt} }
                                └─ completion(attestationObject, error)
           ← XPC reply (attestationObject, NSError *)
       ├─ _rewrapAsDCError: → DCError 0..4
       └─ completionHandler(attestationObject, dcError)
*/
