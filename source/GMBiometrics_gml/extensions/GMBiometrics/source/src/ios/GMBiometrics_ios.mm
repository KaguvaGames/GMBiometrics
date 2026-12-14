// GMBiometrics iOS entry points: each one forwards to the shared core (src/native/bm_core.cpp, compiled by
// bm_core_ios.mm), which talks to LocalAuthentication and the Keychain through bm_apple.mm (bm_apple_ios.mm).
#import "GMBiometrics_ios.h"

#define BM_TARGET_IOS 1
#include "../native/bm_core.h"

@implementation GMBiometrics

- (gm_structs::BiometricsInfo)biometrics_get_info { return bm::api_get_info(); }
- (std::int32_t)biometrics_can_authenticate:(bool)allow_device_credential strength:(std::int32_t)strength
{
    return bm::api_can_authenticate(allow_device_credential, strength);
}
- (std::int32_t)biometrics_authenticate:(std::optional<gm_structs::BiometricsAuthOptions>)options callback:(gm::wire::GMFunction)callback
{
    return bm::api_authenticate(options, callback);
}
- (std::int32_t)biometrics_cancel { return bm::api_cancel(); }
- (bool)biometrics_is_busy { return bm::api_is_busy(); }
- (std::int32_t)biometrics_storage_set:(std::string_view)key value:(std::string_view)value access:(std::int32_t)access callback:(gm::wire::GMFunction)callback
{
    return bm::api_storage_set(key, value, access, callback);
}
- (std::int32_t)biometrics_storage_get:(std::string_view)key options:(std::optional<gm_structs::BiometricsAuthOptions>)options callback:(gm::wire::GMFunction)callback
{
    return bm::api_storage_get(key, options, callback);
}
- (bool)biometrics_storage_exists:(std::string_view)key { return bm::api_storage_exists(key); }
- (std::int32_t)biometrics_storage_delete:(std::string_view)key { return bm::api_storage_delete(key); }
- (std::int32_t)biometrics_storage_clear { return bm::api_storage_clear(); }
- (std::vector<std::string>)biometrics_storage_keys { return bm::api_storage_keys(); }
- (std::int32_t)biometrics_set_service:(std::string_view)service { return bm::api_set_service(service); }
- (std::string)biometrics_get_service { return bm::api_get_service(); }
- (std::int32_t)biometrics_get_last_error_code { return bm::api_get_last_error_code(); }
- (std::string)biometrics_get_last_error { return bm::api_get_last_error(); }
- (std::string)biometrics_get_version { return bm::api_get_version(); }
- (void)biometrics_shutdown { bm::api_shutdown(); }

@end
