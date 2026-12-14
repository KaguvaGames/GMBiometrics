// GMBiometrics shared core: the API functions of every native platform (desktop and iOS). The entry points
// (GMBiometrics_native.cpp, ios/GMBiometrics_ios.mm) forward here.
#pragma once

#include "bm_platform.h"

#include <optional>
#include <string_view>

namespace bm
{
using gm::wire::GMFunction;
using gm_structs::BiometricsAuthOptions;

gm_structs::BiometricsInfo api_get_info();
std::int32_t api_can_authenticate(bool allow_device_credential, std::int32_t strength);
std::int32_t api_authenticate(const std::optional<BiometricsAuthOptions>& options, const GMFunction& callback);
std::int32_t api_cancel();
bool api_is_busy();
std::int32_t api_storage_set(std::string_view key, std::string_view value, std::int32_t access, const GMFunction& callback);
std::int32_t api_storage_get(std::string_view key, const std::optional<BiometricsAuthOptions>& options, const GMFunction& callback);
bool api_storage_exists(std::string_view key);
std::int32_t api_storage_delete(std::string_view key);
std::int32_t api_storage_clear();
std::vector<std::string> api_storage_keys();
std::int32_t api_set_service(std::string_view service);
std::string api_get_service();
std::int32_t api_get_last_error_code();
std::string api_get_last_error();
std::string api_get_version();
void api_shutdown();
} // namespace bm
