// GMBiometrics desktop entry points (Windows, macOS, Linux): each one forwards to the shared core (bm_core.cpp),
// which talks to the OS through bm_windows.cpp / bm_apple.mm / bm_linux.cpp.
#include "native/GMBiometricsInternal_native.h"

#include "GMBiometrics_native.h"
#include "bm_core.h"

using namespace gm::wire;
using namespace gm_structs;

BiometricsInfo biometrics_get_info() { return bm::api_get_info(); }
std::int32_t biometrics_can_authenticate(bool allow_device_credential, std::int32_t strength)
{
    return bm::api_can_authenticate(allow_device_credential, strength);
}
std::int32_t biometrics_authenticate(const std::optional<BiometricsAuthOptions>& options, const GMFunction& callback)
{
    return bm::api_authenticate(options, callback);
}
std::int32_t biometrics_cancel() { return bm::api_cancel(); }
bool biometrics_is_busy() { return bm::api_is_busy(); }
std::int32_t biometrics_storage_set(std::string_view key, std::string_view value, std::int32_t access, const GMFunction& callback)
{
    return bm::api_storage_set(key, value, access, callback);
}
std::int32_t biometrics_storage_get(std::string_view key, const std::optional<BiometricsAuthOptions>& options, const GMFunction& callback)
{
    return bm::api_storage_get(key, options, callback);
}
bool biometrics_storage_exists(std::string_view key) { return bm::api_storage_exists(key); }
std::int32_t biometrics_storage_delete(std::string_view key) { return bm::api_storage_delete(key); }
std::int32_t biometrics_storage_clear() { return bm::api_storage_clear(); }
std::vector<std::string> biometrics_storage_keys() { return bm::api_storage_keys(); }
std::int32_t biometrics_set_service(std::string_view service) { return bm::api_set_service(service); }
std::string biometrics_get_service() { return bm::api_get_service(); }
std::int32_t biometrics_get_last_error_code() { return bm::api_get_last_error_code(); }
std::string biometrics_get_last_error() { return bm::api_get_last_error(); }
std::string biometrics_get_version() { return bm::api_get_version(); }
void biometrics_shutdown() { bm::api_shutdown(); }
