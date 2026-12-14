// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#import <Foundation/Foundation.h>

#include <cstdint>
#include <string_view>
#include <vector>
#include <array>
#include <optional>
#include "core/GMExtWire.h"

namespace gm_consts
{
}


namespace gm_enums
{
    enum class BiometricsError : std::int32_t
    {
        Ok = 0,
        Unsupported = -1,
        InvalidArgument = -2,
        Busy = -3,
        NoHardware = -4,
        HardwareUnavailable = -5,
        NotEnrolled = -6,
        NoDeviceCredential = -7,
        Lockout = -8,
        LockoutPermanent = -9,
        UserCancel = -10,
        SystemCancel = -11,
        AppCancel = -12,
        UserFallback = -13,
        AuthFailed = -14,
        Timeout = -15,
        NotFound = -16,
        KeyInvalidated = -17,
        StorageError = -18,
        SecurityUpdateRequired = -19,
        NotInteractive = -20,
        ValueTooLarge = -21,
        Unknown = -99
    };

    enum class BiometricsType : std::int32_t
    {
        None = 0,
        Fingerprint = 1,
        Face = 2,
        Iris = 4,
        Other = 8
    };

    enum class BiometricsStrength : std::int32_t
    {
        Strong = 0,
        Weak = 1
    };

    enum class BiometricsMethod : std::int32_t
    {
        None = 0,
        Biometric = 1,
        DeviceCredential = 2,
        Unknown = 3
    };

    enum class BiometricsAccess : std::int32_t
    {
        None = 0,
        Biometry = 1,
        BiometryOrDeviceCredential = 2
    };

}


namespace gm_structs
{
    struct BiometricsInfo;
    struct BiometricsAuthOptions;
    struct BiometricsAuthResult;
    struct BiometricsStorageResult;

    struct BiometricsInfo
    {
        bool supported;
        bool available;
        std::int32_t status;
        std::int32_t types;
        bool enrolled;
        bool device_credential;
        bool strong_available;
        bool weak_available;
        bool storage_supported;
        bool storage_hardware_gated;
        std::string backend;
        std::int32_t platform_code;
    };

    struct BiometricsAuthOptions
    {
        std::optional<std::string> reason;
        std::optional<std::string> title;
        std::optional<std::string> subtitle;
        std::optional<std::string> cancel_text;
        std::optional<std::string> fallback_text;
        std::optional<bool> allow_device_credential;
        std::optional<std::int32_t> strength;
        std::optional<bool> confirmation_required;
    };

    struct BiometricsAuthResult
    {
        bool success;
        std::int32_t error;
        std::string message;
        std::int32_t method;
        std::int32_t platform_code;
    };

    struct BiometricsStorageResult
    {
        bool success;
        std::int32_t error;
        std::string message;
        std::string operation;
        std::string key;
        std::string value;
        std::int32_t access;
        std::int32_t method;
        std::int32_t platform_code;
    };

}

namespace gm::wire::codec
{
    template<>
    inline void writeValue<gm_structs::BiometricsInfo>(gm::byteio::IByteWriter& _buf, const gm_structs::BiometricsInfo& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.supported);
        gm::wire::codec::writeValue(_buf, obj.available);
        gm::wire::codec::writeValue(_buf, obj.status);
        gm::wire::codec::writeValue(_buf, obj.types);
        gm::wire::codec::writeValue(_buf, obj.enrolled);
        gm::wire::codec::writeValue(_buf, obj.device_credential);
        gm::wire::codec::writeValue(_buf, obj.strong_available);
        gm::wire::codec::writeValue(_buf, obj.weak_available);
        gm::wire::codec::writeValue(_buf, obj.storage_supported);
        gm::wire::codec::writeValue(_buf, obj.storage_hardware_gated);
        gm::wire::codec::writeValue(_buf, obj.backend);
        gm::wire::codec::writeValue(_buf, obj.platform_code);
    }

    template<>
    inline gm_structs::BiometricsInfo readValue<gm_structs::BiometricsInfo>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::BiometricsInfo obj;
        obj.supported = gm::wire::codec::readValue<bool>(_buf);
        obj.available = gm::wire::codec::readValue<bool>(_buf);
        obj.status = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.types = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.enrolled = gm::wire::codec::readValue<bool>(_buf);
        obj.device_credential = gm::wire::codec::readValue<bool>(_buf);
        obj.strong_available = gm::wire::codec::readValue<bool>(_buf);
        obj.weak_available = gm::wire::codec::readValue<bool>(_buf);
        obj.storage_supported = gm::wire::codec::readValue<bool>(_buf);
        obj.storage_hardware_gated = gm::wire::codec::readValue<bool>(_buf);
        obj.backend = gm::wire::codec::readValue<std::string>(_buf);
        obj.platform_code = gm::wire::codec::readValue<std::int32_t>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::BiometricsAuthOptions>(gm::byteio::IByteWriter& _buf, const gm_structs::BiometricsAuthOptions& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.reason);
        gm::wire::codec::writeValue(_buf, obj.title);
        gm::wire::codec::writeValue(_buf, obj.subtitle);
        gm::wire::codec::writeValue(_buf, obj.cancel_text);
        gm::wire::codec::writeValue(_buf, obj.fallback_text);
        gm::wire::codec::writeValue(_buf, obj.allow_device_credential);
        gm::wire::codec::writeValue(_buf, obj.strength);
        gm::wire::codec::writeValue(_buf, obj.confirmation_required);
    }

    template<>
    inline gm_structs::BiometricsAuthOptions readValue<gm_structs::BiometricsAuthOptions>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::BiometricsAuthOptions obj;
        obj.reason = gm::wire::codec::readOptional<std::string>(_buf);
        obj.title = gm::wire::codec::readOptional<std::string>(_buf);
        obj.subtitle = gm::wire::codec::readOptional<std::string>(_buf);
        obj.cancel_text = gm::wire::codec::readOptional<std::string>(_buf);
        obj.fallback_text = gm::wire::codec::readOptional<std::string>(_buf);
        obj.allow_device_credential = gm::wire::codec::readOptional<bool>(_buf);
        obj.strength = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.confirmation_required = gm::wire::codec::readOptional<bool>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::BiometricsAuthResult>(gm::byteio::IByteWriter& _buf, const gm_structs::BiometricsAuthResult& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.success);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.message);
        gm::wire::codec::writeValue(_buf, obj.method);
        gm::wire::codec::writeValue(_buf, obj.platform_code);
    }

    template<>
    inline gm_structs::BiometricsAuthResult readValue<gm_structs::BiometricsAuthResult>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::BiometricsAuthResult obj;
        obj.success = gm::wire::codec::readValue<bool>(_buf);
        obj.error = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.message = gm::wire::codec::readValue<std::string>(_buf);
        obj.method = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.platform_code = gm::wire::codec::readValue<std::int32_t>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::BiometricsStorageResult>(gm::byteio::IByteWriter& _buf, const gm_structs::BiometricsStorageResult& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.success);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.message);
        gm::wire::codec::writeValue(_buf, obj.operation);
        gm::wire::codec::writeValue(_buf, obj.key);
        gm::wire::codec::writeValue(_buf, obj.value);
        gm::wire::codec::writeValue(_buf, obj.access);
        gm::wire::codec::writeValue(_buf, obj.method);
        gm::wire::codec::writeValue(_buf, obj.platform_code);
    }

    template<>
    inline gm_structs::BiometricsStorageResult readValue<gm_structs::BiometricsStorageResult>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::BiometricsStorageResult obj;
        obj.success = gm::wire::codec::readValue<bool>(_buf);
        obj.error = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.message = gm::wire::codec::readValue<std::string>(_buf);
        obj.operation = gm::wire::codec::readValue<std::string>(_buf);
        obj.key = gm::wire::codec::readValue<std::string>(_buf);
        obj.value = gm::wire::codec::readValue<std::string>(_buf);
        obj.access = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.method = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.platform_code = gm::wire::codec::readValue<std::int32_t>(_buf);
        return obj;
    }

}

namespace gm::wire::details
{
    template<>
    struct gm_struct_traits<gm_structs::BiometricsInfo>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 0;
    };

    template<>
    struct gm_struct_traits<gm_structs::BiometricsAuthOptions>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 1;
    };

    template<>
    struct gm_struct_traits<gm_structs::BiometricsAuthResult>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 2;
    };

    template<>
    struct gm_struct_traits<gm_structs::BiometricsStorageResult>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 3;
    };

}

@protocol GMBiometricsInterface <NSObject>
- (gm_structs::BiometricsInfo)biometrics_get_info;
- (std::int32_t)biometrics_can_authenticate:(bool)allow_device_credential strength:(std::int32_t)strength;
- (std::int32_t)biometrics_authenticate:(std::optional<gm_structs::BiometricsAuthOptions>)options callback:(gm::wire::GMFunction)callback;
- (std::int32_t)biometrics_cancel;
- (bool)biometrics_is_busy;
- (std::int32_t)biometrics_storage_set:(std::string_view)key value:(std::string_view)value access:(std::int32_t)access callback:(gm::wire::GMFunction)callback;
- (std::int32_t)biometrics_storage_get:(std::string_view)key options:(std::optional<gm_structs::BiometricsAuthOptions>)options callback:(gm::wire::GMFunction)callback;
- (bool)biometrics_storage_exists:(std::string_view)key;
- (std::int32_t)biometrics_storage_delete:(std::string_view)key;
- (std::int32_t)biometrics_storage_clear;
- (std::vector<std::string>)biometrics_storage_keys;
- (std::int32_t)biometrics_set_service:(std::string_view)service;
- (std::string)biometrics_get_service;
- (std::int32_t)biometrics_get_last_error_code;
- (std::string)biometrics_get_last_error;
- (std::string)biometrics_get_version;
- (void)biometrics_shutdown;
@end


@interface GMBiometricsInternal : NSObject
- (double)__EXT_NATIVE__biometrics_get_info:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__biometrics_can_authenticate:(double)allow_device_credential arg1:(double)strength;
- (double)__EXT_NATIVE__biometrics_authenticate:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__biometrics_cancel;
- (double)__EXT_NATIVE__biometrics_is_busy;
- (double)__EXT_NATIVE__biometrics_storage_set:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__biometrics_storage_get:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__biometrics_storage_exists:(char*)key;
- (double)__EXT_NATIVE__biometrics_storage_delete:(char*)key;
- (double)__EXT_NATIVE__biometrics_storage_clear;
- (double)__EXT_NATIVE__biometrics_storage_keys:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__biometrics_set_service:(char*)service;
- (char*)__EXT_NATIVE__biometrics_get_service;
- (double)__EXT_NATIVE__biometrics_get_last_error_code;
- (char*)__EXT_NATIVE__biometrics_get_last_error;
- (char*)__EXT_NATIVE__biometrics_get_version;
- (double)__EXT_NATIVE__biometrics_shutdown;
- (double)__EXT_NATIVE__GMBiometrics_invocation_handler:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
@end


