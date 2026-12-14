// GMBiometrics for macOS and iOS (compiled for iOS by src/ios/bm_apple_ios.mm):
//   - authentication: LocalAuthentication (LAContext evaluatePolicy). Face ID / Touch ID / Optic ID, and the device
//     passcode (iOS) or login password (macOS) when allow_device_credential is true.
//   - storage: generic-password items in the Keychain (service = the service, account = the key). A value with an
//     access level gets a SecAccessControl (BiometryCurrentSet or UserPresence): the Keychain itself asks for the
//     user before it gives the data, and enrolling new biometrics makes a Biometry value unreadable for good.
//     macOS: access control needs the data protection keychain, which needs a signed app with a keychain
//     entitlement. Without one (an unsigned game, the IDE's runner) the value goes to the login keychain and the
//     extension checks the user with LAContext before it reads it (storage_hardware_gated = false).
#if defined(__APPLE__)

#include "bm_platform.h"

#import <Foundation/Foundation.h>
#import <LocalAuthentication/LocalAuthentication.h>
#import <Security/Security.h>
#include <TargetConditionals.h>

#include <algorithm>
#include <atomic>
#include <memory>
#include <mutex>

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

namespace bm
{
namespace
{
NSString* ns(const std::string& s)
{
    NSString* r = [[NSString alloc] initWithBytes:s.data() length:s.size() encoding:NSUTF8StringEncoding];
    return r ? r : @"";
}

std::string str(NSString* s)
{
    if (!s) return std::string();
    const char* c = [s UTF8String];
    return c ? std::string(c) : std::string();
}

std::string sec_message(OSStatus st)
{
    std::string m;
    CFStringRef cf = SecCopyErrorMessageString(st, nullptr);
    if (cf) {
        m = str((__bridge NSString*)cf);
        CFRelease(cf);
    }
    if (m.empty()) m = "OSStatus";
    return m + " (" + std::to_string((int)st) + ")";
}

// ---- LocalAuthentication -----------------------------------------------------------------------------------------
// LAError -> BiometricsError. biometry_type tells NoHardware from HardwareUnavailable.
std::int32_t map_la_error(NSInteger code, LABiometryType biometry_type)
{
    switch (code) {
        case LAErrorAuthenticationFailed: return kAuthFailed;
        case LAErrorUserCancel: return kUserCancel;
        case LAErrorUserFallback: return kUserFallback;
        case LAErrorSystemCancel: return kSystemCancel;
        case LAErrorPasscodeNotSet: return kNoDeviceCredential;
        case LAErrorAppCancel: return kAppCancel;
        case LAErrorInvalidContext: return kAppCancel;
        case LAErrorNotInteractive: return kNotInteractive;
        case LAErrorBiometryNotAvailable: return biometry_type == LABiometryTypeNone ? kNoHardware : kHardwareUnavailable;
        case LAErrorBiometryNotEnrolled: return kNotEnrolled;
        case LAErrorBiometryLockout: return kLockout;
#if !TARGET_OS_IPHONE
        case -12: // LAErrorBiometryNotPaired (macOS 11.2+): a Magic Keyboard with Touch ID is not paired
        case -13: // LAErrorBiometryDisconnected
            return kHardwareUnavailable;
#endif
        case -11: // LAErrorWatchNotAvailable
            return kHardwareUnavailable;
        default: return kUnknown;
    }
}

int types_of(LABiometryType t)
{
    if (t == LABiometryTypeTouchID) return kTypeFingerprint;
    if (t == LABiometryTypeFaceID) return kTypeFace;
    if (t != LABiometryTypeNone) return kTypeOther; // Optic ID (visionOS), anything newer
    return kTypeNone;
}

#if TARGET_OS_IPHONE
bool has_face_id_usage()
{
    id v = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"NSFaceIDUsageDescription"];
    return [v isKindOfClass:[NSString class]] && [(NSString*)v length] > 0;
}
#endif

struct Availability
{
    std::int32_t error = kUnknown;
    std::int32_t code = 0;
    std::string message;
    LABiometryType type = LABiometryTypeNone;
};

Availability check_policy(LAPolicy policy)
{
    Availability a;
    LAContext* ctx = [[LAContext alloc] init];
    NSError* err = nil;
    BOOL ok = [ctx canEvaluatePolicy:policy error:&err];
    a.type = ctx.biometryType;
    if (ok) {
        a.error = kOk;
    } else {
        a.code = err ? (std::int32_t)err.code : 0;
        a.error = map_la_error(a.code, a.type);
        a.message = err ? str(err.localizedDescription) : std::string();
    }
    return a;
}

LAPolicy policy_for(bool allow_device_credential)
{
    return allow_device_credential ? LAPolicyDeviceOwnerAuthentication : LAPolicyDeviceOwnerAuthenticationWithBiometrics;
}

LAContext* make_context(const AuthRequest& req)
{
    LAContext* ctx = [[LAContext alloc] init];
    ctx.localizedCancelTitle = ns(req.cancel_text);
    if (req.has_fallback_text) ctx.localizedFallbackTitle = ns(req.fallback_text);
    return ctx;
}

Outcome outcome_of(BOOL success, NSError* error, bool allow_device_credential, LABiometryType type)
{
    Outcome o;
    if (success) {
        o.error = kOk;
        o.method = allow_device_credential ? kMethodUnknown : kMethodBiometric;
        o.message = "authenticated";
    } else {
        o.platform_code = error ? (std::int32_t)error.code : 0;
        o.error = map_la_error(o.platform_code, type);
        o.message = error ? str(error.localizedDescription) : std::string();
    }
    return o;
}

// ---- Keychain ----------------------------------------------------------------------------------------------------
// kSecAttrGeneric of our items: "GMBM" + format + access
NSData* generic_attr(std::int32_t access)
{
    const unsigned char b[6] = {'G', 'M', 'B', 'M', 1, (unsigned char)access};
    return [NSData dataWithBytes:b length:6];
}

std::int32_t access_of(NSDictionary* attrs)
{
    id g = attrs[(__bridge id)kSecAttrGeneric];
    if (![g isKindOfClass:[NSData class]] || [(NSData*)g length] < 6) return -1;
    const unsigned char* b = (const unsigned char*)[(NSData*)g bytes];
    if (memcmp(b, "GMBM", 4) != 0) return -1;
    return b[5];
}

// The keychains to look in: iOS has one; macOS has the data protection keychain (only with an entitlement) and the
// file-based login keychain.
enum class Chain { Default, DataProtection, Login };

std::vector<Chain> chains()
{
#if TARGET_OS_IPHONE
    return {Chain::Default};
#else
    return {Chain::DataProtection, Chain::Login};
#endif
}

NSMutableDictionary* base_query(const std::string& service, Chain chain)
{
    NSMutableDictionary* q = [NSMutableDictionary dictionary];
    q[(__bridge id)kSecClass] = (__bridge id)kSecClassGenericPassword;
    q[(__bridge id)kSecAttrService] = ns(service);
#if !TARGET_OS_IPHONE
    if (@available(macOS 10.15, *)) {
        if (chain == Chain::DataProtection) q[(__bridge id)kSecUseDataProtectionKeychain] = @YES;
        else if (chain == Chain::Login) q[(__bridge id)kSecUseDataProtectionKeychain] = @NO;
    }
#else
    (void)chain;
#endif
    return q;
}

// A context that never shows UI: reading attributes of a protected item then works, reading its data fails
LAContext* silent_context()
{
    LAContext* ctx = [[LAContext alloc] init];
    ctx.interactionNotAllowed = YES;
    return ctx;
}

bool missing_entitlement(OSStatus st)
{
    return st == errSecMissingEntitlement || st == errSecNotAvailable || st == errSecNoSuchKeychain;
}

// Finds the item: which keychain, its attributes. errSecItemNotFound when in none.
OSStatus find_item(const std::string& service, const std::string& key, Chain& found_chain, NSDictionary* __strong& attrs)
{
    OSStatus last = errSecItemNotFound;
    for (Chain c : chains()) {
        NSMutableDictionary* q = base_query(service, c);
        q[(__bridge id)kSecAttrAccount] = ns(key);
        q[(__bridge id)kSecReturnAttributes] = @YES;
        q[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;
        q[(__bridge id)kSecUseAuthenticationContext] = silent_context();
        CFTypeRef result = nullptr;
        OSStatus st = SecItemCopyMatching((__bridge CFDictionaryRef)q, &result);
        if (st == errSecSuccess) {
            attrs = CFBridgingRelease(result);
            found_chain = c;
            return st;
        }
        if (result) CFRelease(result);
        if (st == errSecInteractionNotAllowed) { // protected, attributes not given: still found
            attrs = nil;
            found_chain = c;
            return errSecSuccess;
        }
        if (st != errSecItemNotFound && !missing_entitlement(st)) last = st;
    }
    return last;
}

// The access of an item whose attributes the keychain doesn't give (a protected one): a search that names it tells
std::int32_t access_of_hidden(const std::string& service, const std::string& key, Chain chain)
{
    for (std::int32_t access : {(std::int32_t)kAccessBiometryOrCredential, (std::int32_t)kAccessBiometry}) {
        NSMutableDictionary* q = base_query(service, chain);
        q[(__bridge id)kSecAttrAccount] = ns(key);
        q[(__bridge id)kSecAttrGeneric] = generic_attr(access);
        q[(__bridge id)kSecReturnAttributes] = @YES;
        q[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;
        q[(__bridge id)kSecUseAuthenticationContext] = silent_context();
        CFTypeRef result = nullptr;
        OSStatus st = SecItemCopyMatching((__bridge CFDictionaryRef)q, &result);
        if (result) CFRelease(result);
        if (st == errSecSuccess || st == errSecInteractionNotAllowed) return access;
    }
    return kAccessBiometry;
}

OSStatus delete_item(const std::string& service, const std::string& key, bool& deleted)
{
    deleted = false;
    OSStatus last = errSecSuccess;
    for (Chain c : chains()) {
        NSMutableDictionary* q = base_query(service, c);
        q[(__bridge id)kSecAttrAccount] = ns(key);
        for (int i = 0; i < 16; ++i) { // the login keychain deletes one match per call
            OSStatus st = SecItemDelete((__bridge CFDictionaryRef)q);
            if (st == errSecSuccess) { deleted = true; continue; }
            if (st != errSecItemNotFound && !missing_entitlement(st)) last = st;
            break;
        }
    }
    return last;
}

// macOS: whether the data protection keychain works for this app (signed with a keychain entitlement). Cached.
bool data_protection_usable()
{
#if TARGET_OS_IPHONE
    return true;
#else
    static std::once_flag once;
    static bool usable = false;
    std::call_once(once, [] {
        if (@available(macOS 10.15, *)) {
            // a lookup succeeds (item not found) even without the entitlement: only a write shows it
            NSMutableDictionary* q = base_query("GMBiometrics.probe", Chain::DataProtection);
            q[(__bridge id)kSecAttrAccount] = @"probe";
            NSMutableDictionary* add = [q mutableCopy];
            add[(__bridge id)kSecValueData] = [NSData dataWithBytes:"1" length:1];
            add[(__bridge id)kSecAttrAccessible] = (__bridge id)kSecAttrAccessibleWhenUnlockedThisDeviceOnly;
            OSStatus st = SecItemAdd((__bridge CFDictionaryRef)add, nullptr);
            usable = !missing_entitlement(st) && (st == errSecSuccess || st == errSecDuplicateItem);
            if (st == errSecSuccess || st == errSecDuplicateItem) SecItemDelete((__bridge CFDictionaryRef)q);
        }
    });
    return usable;
#endif
}

// Waits for LAContext evaluatePolicy (storage worker thread); cancellable through the prompt slot
// On iOS the storage calls it with the context that then reads the keychain item. SecItemCopyMatching can ask by itself, but
// invalidating the context doesn't close its passcode screen (iOS 27, a phone without Face ID set up): biometrics_cancel would
// do nothing. (evaluateAccessControl failed there with -1000.)
Outcome evaluate_blocking(LAContext* ctx, const AuthRequest& req, LAPolicy policy, bool allow_dc)
{
    __block Outcome result;
    dispatch_semaphore_t sem = dispatch_semaphore_create(0);
    LABiometryType type = ctx.biometryType;
    prompt_set_cancel([ctx] { [ctx invalidate]; });
    [ctx evaluatePolicy:policy
        localizedReason:ns(req.reason)
                  reply:^(BOOL success, NSError* error) {
                    result = outcome_of(success, error, allow_dc, type);
                    dispatch_semaphore_signal(sem);
                  }];
    dispatch_semaphore_wait(sem, DISPATCH_TIME_FOREVER);
    return result;
}
} // namespace

// =====================================================================================================================
const char* plat_name()
{
#if TARGET_OS_IPHONE
    return "ios";
#else
    return "macos";
#endif
}

void plat_info(gm_structs::BiometricsInfo& out)
{
    @autoreleasepool {
        Availability bio = check_policy(LAPolicyDeviceOwnerAuthenticationWithBiometrics);
        Availability any = check_policy(LAPolicyDeviceOwnerAuthentication);
        out.supported = true;
        out.status = bio.error;
        out.available = bio.error == kOk;
        out.types = types_of(bio.type != LABiometryTypeNone ? bio.type : any.type);
        // NotEnrolled and NoHardware say "no"; Lockout and the rest mean something is enrolled
        out.enrolled = out.available || (bio.error != kNotEnrolled && bio.error != kNoHardware && bio.error != kNoDeviceCredential &&
                                         bio.error != kUnknown && bio.error != kHardwareUnavailable);
        out.device_credential = any.error == kOk || (any.error != kNoDeviceCredential && any.error != kUnknown && any.error != kNotInteractive &&
                                                     any.code != LAErrorPasscodeNotSet);
        out.strong_available = out.available;
        out.weak_available = out.available;
        out.platform_code = bio.code;
        out.backend = data_protection_usable() ? "LocalAuthentication + Keychain" : "LocalAuthentication + login keychain";
#if TARGET_OS_IPHONE
        if (bio.type == LABiometryTypeFaceID && !has_face_id_usage()) {
            out.available = false;
            out.status = kUnsupported;
            out.strong_available = out.weak_available = false;
        }
#endif
    }
}

std::int32_t plat_can_authenticate(bool allow_device_credential, std::int32_t, std::int32_t& platform_code, std::string& message)
{
    @autoreleasepool {
        Availability a = check_policy(policy_for(allow_device_credential));
        platform_code = a.code;
        message = a.message;
#if TARGET_OS_IPHONE
        if (a.error == kOk && a.type == LABiometryTypeFaceID && !has_face_id_usage()) {
            message = "NSFaceIDUsageDescription is missing from Info.plist (GMBiometrics extension option FaceIDUsageDescription)";
            return kUnsupported;
        }
#endif
        return a.error;
    }
}

std::int32_t plat_authenticate(const AuthRequest& req, std::function<void(const Outcome&)> done)
{
    @autoreleasepool {
        LAContext* ctx = make_context(req);
        bool allow_dc = req.allow_device_credential;
        LAPolicy policy = policy_for(allow_dc);
        NSError* err = nil;
        if (![ctx canEvaluatePolicy:policy error:&err]) return map_la_error(err ? err.code : 0, ctx.biometryType);
        LABiometryType type = ctx.biometryType;
        auto cb = std::make_shared<std::function<void(const Outcome&)>>(std::move(done));
        prompt_set_cancel([ctx] { [ctx invalidate]; });
        [ctx evaluatePolicy:policy
            localizedReason:ns(req.reason)
                      reply:^(BOOL success, NSError* error) {
                        (*cb)(outcome_of(success, error, allow_dc, type));
                      }];
        return kOk;
    }
}

bool plat_storage_supported() { return true; }
bool plat_storage_hardware_gated() { return data_protection_usable(); }

std::string plat_default_service()
{
    @autoreleasepool {
        NSString* bid = [[NSBundle mainBundle] bundleIdentifier];
        if (bid.length) return str(bid);
        return str([[NSProcessInfo processInfo] processName]);
    }
}

std::int32_t plat_store_set(const std::string& service, const std::string& key, const std::string& value, std::int32_t access, Outcome& out)
{
    @autoreleasepool {
        bool deleted = false;
        OSStatus st = delete_item(service, key, deleted);
        if (st != errSecSuccess) {
            out.platform_code = (std::int32_t)st;
            out.message = "cannot replace the old value: " + sec_message(st);
            return kStorageError;
        }
        NSData* data = [NSData dataWithBytes:value.data() length:value.size()];
        Chain chain = data_protection_usable() ? Chain::DataProtection : Chain::Login;
#if TARGET_OS_IPHONE
        chain = Chain::Default;
#endif
        NSMutableDictionary* q = base_query(service, chain);
        q[(__bridge id)kSecAttrAccount] = ns(key);
        q[(__bridge id)kSecValueData] = data;
        q[(__bridge id)kSecAttrGeneric] = generic_attr(access);
        q[(__bridge id)kSecAttrLabel] = ns(service + " (GMBiometrics)");
        bool hardware = chain != Chain::Login;
        if (access == kAccessNone || !hardware) {
            if (hardware) q[(__bridge id)kSecAttrAccessible] = (__bridge id)kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly;
        } else {
            CFErrorRef cfErr = nullptr;
            SecAccessControlCreateFlags flags = access == kAccessBiometry ? kSecAccessControlBiometryCurrentSet : kSecAccessControlUserPresence;
            SecAccessControlRef ac = SecAccessControlCreateWithFlags(kCFAllocatorDefault, kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly, flags, &cfErr);
            if (!ac) {
                NSError* e = CFBridgingRelease(cfErr);
                out.platform_code = e ? (std::int32_t)e.code : 0;
                out.message = "SecAccessControlCreateWithFlags failed: " + (e ? str(e.localizedDescription) : std::string());
                return kStorageError;
            }
            q[(__bridge id)kSecAttrAccessControl] = (__bridge_transfer id)ac;
        }
        st = SecItemAdd((__bridge CFDictionaryRef)q, nullptr);
        if (st != errSecSuccess) {
            out.platform_code = (std::int32_t)st;
            out.message = "SecItemAdd failed: " + sec_message(st);
            return st == errSecInteractionNotAllowed ? kNotInteractive : kStorageError;
        }
        out.message = "stored";
        return kOk;
    }
}

std::int32_t plat_store_get(const std::string& service, const std::string& key, const AuthRequest& req, std::string& value,
                            std::int32_t& access_out, Outcome& out)
{
    @autoreleasepool {
        Chain chain = Chain::Default;
        NSDictionary* attrs = nil;
        OSStatus st = find_item(service, key, chain, attrs);
        if (st == errSecItemNotFound) { out.message = "no value under this key"; return kNotFound; }
        if (st != errSecSuccess) {
            out.platform_code = (std::int32_t)st;
            out.message = "keychain search failed: " + sec_message(st);
            return kStorageError;
        }
        std::int32_t access = attrs ? access_of(attrs) : access_of_hidden(service, key, chain);
        access_out = access;
        bool protected_item = access != kAccessNone;
        bool hardware = chain != Chain::Login;

        NSMutableDictionary* q = base_query(service, chain);
        q[(__bridge id)kSecAttrAccount] = ns(key);
        q[(__bridge id)kSecReturnData] = @YES;
        q[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;

        bool slot = false;
        if (protected_item) {
            if (!prompt_begin()) { out.message = "another prompt is open"; return kBusy; }
            slot = true;
            if (!hardware) {
                // login keychain (unsigned macOS app): the extension checks the user itself
                bool allow_dc = access == kAccessBiometryOrCredential;
                Outcome g = evaluate_blocking(make_context(req), req, policy_for(allow_dc), allow_dc);
                if (g.error != kOk) { prompt_end(); out = g; return g.error; }
                out.method = g.method;
            } else {
                LAContext* ctx = make_context(req);
                ctx.localizedReason = ns(req.reason);
#if TARGET_OS_IPHONE
                bool allow_dc = access == kAccessBiometryOrCredential;
                Outcome g = evaluate_blocking(ctx, req, policy_for(allow_dc), allow_dc);
                if (g.error != kOk) { prompt_end(); out = g; return g.error; }
#else
                prompt_set_cancel([ctx] { [ctx invalidate]; });
#endif
                q[(__bridge id)kSecUseAuthenticationContext] = ctx;
                out.method = access == kAccessBiometry ? kMethodBiometric : kMethodUnknown;
            }
        }
        CFTypeRef result = nullptr;
        st = SecItemCopyMatching((__bridge CFDictionaryRef)q, &result);
        if (slot) prompt_end();
        if (st == errSecSuccess && result) {
            NSData* d = CFBridgingRelease(result);
            value.assign((const char*)d.bytes, d.length);
            out.message = "read";
            return kOk;
        }
        if (result) CFRelease(result);
        out.platform_code = (std::int32_t)st;
        out.method = kMethodNone;
        switch (st) {
            case errSecUserCanceled: out.message = "the user cancelled"; return kUserCancel;
            case errSecAuthFailed: out.message = "authentication failed"; return kAuthFailed;
            case errSecInteractionNotAllowed: out.message = "the prompt can't be shown now"; return kNotInteractive;
            case errSecItemNotFound: {
                // it was there a moment ago: a Biometry item whose biometrics changed is invalidated for good
                bool deleted = false;
                delete_item(service, key, deleted);
                out.message = "the biometrics changed since the value was stored; it was deleted";
                return kKeyInvalidated;
            }
            default: out.message = "SecItemCopyMatching failed: " + sec_message(st); return kStorageError;
        }
    }
}

std::int32_t plat_store_exists(const std::string& service, const std::string& key, std::string& message)
{
    @autoreleasepool {
        Chain c = Chain::Default;
        NSDictionary* attrs = nil;
        OSStatus st = find_item(service, key, c, attrs);
        if (st == errSecSuccess) return kOk;
        if (st == errSecItemNotFound) return kNotFound;
        message = "keychain search failed: " + sec_message(st);
        return kStorageError;
    }
}

std::int32_t plat_store_delete(const std::string& service, const std::string& key, std::string& message)
{
    @autoreleasepool {
        bool deleted = false;
        OSStatus st = delete_item(service, key, deleted);
        if (st != errSecSuccess) { message = "SecItemDelete failed: " + sec_message(st); return kStorageError; }
        if (!deleted) { message = "no value under this key"; return kNotFound; }
        return kOk;
    }
}

std::int32_t plat_store_keys(const std::string& service, std::vector<std::string>& keys, std::string& message)
{
    @autoreleasepool {
        for (Chain c : chains()) {
            NSMutableDictionary* q = base_query(service, c);
            q[(__bridge id)kSecReturnAttributes] = @YES;
            q[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitAll;
            q[(__bridge id)kSecUseAuthenticationContext] = silent_context();
            CFTypeRef result = nullptr;
            OSStatus st = SecItemCopyMatching((__bridge CFDictionaryRef)q, &result);
            if (st == errSecSuccess && result) {
                NSArray* items = CFBridgingRelease(result);
                for (id item in items) {
                    if (![item isKindOfClass:[NSDictionary class]]) continue;
                    id acct = ((NSDictionary*)item)[(__bridge id)kSecAttrAccount];
                    if ([acct isKindOfClass:[NSString class]]) {
                        std::string k = str(acct);
                        if (std::find(keys.begin(), keys.end(), k) == keys.end()) keys.push_back(k);
                    }
                }
                continue;
            }
            if (result) CFRelease(result);
            if (st != errSecItemNotFound && !missing_entitlement(st) && st != errSecInteractionNotAllowed) {
                message = "keychain search failed: " + sec_message(st);
                return kStorageError;
            }
        }
        return kOk;
    }
}

std::int32_t plat_store_clear(const std::string& service, std::string& message)
{
    @autoreleasepool {
        for (Chain c : chains()) {
            NSMutableDictionary* q = base_query(service, c);
            for (int i = 0; i < 100000; ++i) { // the login keychain deletes one match per call
                OSStatus st = SecItemDelete((__bridge CFDictionaryRef)q);
                if (st == errSecSuccess) continue;
                if (st != errSecItemNotFound && !missing_entitlement(st)) {
                    message = "SecItemDelete failed: " + sec_message(st);
                    return kStorageError;
                }
                break;
            }
        }
        return kOk;
    }
}

void plat_worker_thread_start() {}
void plat_worker_thread_end() {}
void plat_interrupt() {}
void plat_shutdown() {}
} // namespace bm

#endif // __APPLE__
