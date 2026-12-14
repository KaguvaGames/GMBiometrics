// ##### extgen :: Auto-generated file do not edit!! #####

#include "GMBiometricsInternal_native.h"
#include "GMBiometricsInternal_exports.h"

using namespace gm_structs;
using namespace gm::wire::codec;

static gm::runtime::DispatchQueue __dispatch_queue;

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMBiometrics_invocation_handler(char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferWriter __bw{ __ret_buffer, static_cast<size_t>(__ret_buffer_length) };
    return __dispatch_queue.fetch(__bw);
}

GMEXPORT double __EXT_NATIVE__biometrics_get_info(char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = biometrics_get_info();
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct BiometricsInfo
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__biometrics_can_authenticate(double allow_device_credential, double strength)
{
    auto&& __result = biometrics_can_authenticate(static_cast<bool>(allow_device_credential), static_cast<std::int32_t>(strength));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__biometrics_authenticate(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: options, type: optional<struct BiometricsAuthOptions>
    std::optional<gm_structs::BiometricsAuthOptions> options = gm::wire::codec::readOptional<gm_structs::BiometricsAuthOptions>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = biometrics_authenticate(options, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__biometrics_cancel()
{
    auto&& __result = biometrics_cancel();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__biometrics_is_busy()
{
    auto&& __result = biometrics_is_busy();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__biometrics_storage_set(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: key, type: String
    std::string_view key = gm::wire::codec::readValue<std::string_view>(__br);

    // field: value, type: String
    std::string_view value = gm::wire::codec::readValue<std::string_view>(__br);

    // field: access, type: Int32
    std::int32_t access = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = biometrics_storage_set(key, value, access, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__biometrics_storage_get(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: key, type: String
    std::string_view key = gm::wire::codec::readValue<std::string_view>(__br);

    // field: options, type: optional<struct BiometricsAuthOptions>
    std::optional<gm_structs::BiometricsAuthOptions> options = gm::wire::codec::readOptional<gm_structs::BiometricsAuthOptions>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = biometrics_storage_get(key, options, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__biometrics_storage_exists(char* key)
{
    auto&& __result = biometrics_storage_exists(key);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__biometrics_storage_delete(char* key)
{
    auto&& __result = biometrics_storage_delete(key);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__biometrics_storage_clear()
{
    auto&& __result = biometrics_storage_clear();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__biometrics_storage_keys(char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = biometrics_storage_keys();
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: String[]
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__biometrics_set_service(char* service)
{
    auto&& __result = biometrics_set_service(service);
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__biometrics_get_service()
{
    static std::string __result;
    __result = biometrics_get_service();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__biometrics_get_last_error_code()
{
    auto&& __result = biometrics_get_last_error_code();
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__biometrics_get_last_error()
{
    static std::string __result;
    __result = biometrics_get_last_error();
    return (char*)__result.c_str();
}

GMEXPORT char* __EXT_NATIVE__biometrics_get_version()
{
    static std::string __result;
    __result = biometrics_get_version();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__biometrics_shutdown()
{
    biometrics_shutdown();
    return 0;
}

