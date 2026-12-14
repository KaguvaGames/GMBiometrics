// ##### extgen :: Auto-generated file do not edit!! #####

// #####################################################################
// # Macros
// #####################################################################

// #####################################################################
// # Enums
// #####################################################################

enum BiometricsError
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
}

enum BiometricsType
{
    None = 0,
    Fingerprint = 1,
    Face = 2,
    Iris = 4,
    Other = 8
}

enum BiometricsStrength
{
    Strong = 0,
    Weak = 1
}

enum BiometricsMethod
{
    None = 0,
    Biometric = 1,
    DeviceCredential = 2,
    Unknown = 3
}

enum BiometricsAccess
{
    None = 0,
    Biometry = 1,
    BiometryOrDeviceCredential = 2
}

// #####################################################################
// # Constructors
// #####################################################################

/**
 * @returns {Struct.BiometricsInfo}
 */
function BiometricsInfo() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2811622650;

    self.supported = undefined;
    self.available = undefined;
    self.status = undefined;
    self.types = undefined;
    self.enrolled = undefined;
    self.device_credential = undefined;
    self.strong_available = undefined;
    self.weak_available = undefined;
    self.storage_supported = undefined;
    self.storage_hardware_gated = undefined;
    self.backend = undefined;
    self.platform_code = undefined;

}

/**
 * @returns {Struct.BiometricsAuthOptions}
 */
function BiometricsAuthOptions() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 1536900630;

    self.reason = undefined;
    self.title = undefined;
    self.subtitle = undefined;
    self.cancel_text = undefined;
    self.fallback_text = undefined;
    self.allow_device_credential = undefined;
    self.strength = undefined;
    self.confirmation_required = undefined;

}

/**
 * @returns {Struct.BiometricsAuthResult}
 */
function BiometricsAuthResult() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 911907633;

    self.success = undefined;
    self.error = undefined;
    self.message = undefined;
    self.method = undefined;
    self.platform_code = undefined;

}

/**
 * @returns {Struct.BiometricsStorageResult}
 */
function BiometricsStorageResult() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 1709018014;

    self.success = undefined;
    self.error = undefined;
    self.message = undefined;
    self.operation = undefined;
    self.key = undefined;
    self.value = undefined;
    self.access = undefined;
    self.method = undefined;
    self.platform_code = undefined;

}

// #####################################################################
// # Codecs
// #####################################################################

/**
 * @func __BiometricsInfo_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.BiometricsInfo} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __BiometricsInfo_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: supported, type: Bool
        if (!is_bool(self.supported)) show_error($"{_where} :: self.supported expected bool", true);
        buffer_write(_buffer, buffer_bool, self.supported);

        // field: available, type: Bool
        if (!is_bool(self.available)) show_error($"{_where} :: self.available expected bool", true);
        buffer_write(_buffer, buffer_bool, self.available);

        // field: status, type: Int32
        if (!is_numeric(self.status)) show_error($"{_where} :: self.status expected number", true);
        buffer_write(_buffer, buffer_s32, self.status);

        // field: types, type: Int32
        if (!is_numeric(self.types)) show_error($"{_where} :: self.types expected number", true);
        buffer_write(_buffer, buffer_s32, self.types);

        // field: enrolled, type: Bool
        if (!is_bool(self.enrolled)) show_error($"{_where} :: self.enrolled expected bool", true);
        buffer_write(_buffer, buffer_bool, self.enrolled);

        // field: device_credential, type: Bool
        if (!is_bool(self.device_credential)) show_error($"{_where} :: self.device_credential expected bool", true);
        buffer_write(_buffer, buffer_bool, self.device_credential);

        // field: strong_available, type: Bool
        if (!is_bool(self.strong_available)) show_error($"{_where} :: self.strong_available expected bool", true);
        buffer_write(_buffer, buffer_bool, self.strong_available);

        // field: weak_available, type: Bool
        if (!is_bool(self.weak_available)) show_error($"{_where} :: self.weak_available expected bool", true);
        buffer_write(_buffer, buffer_bool, self.weak_available);

        // field: storage_supported, type: Bool
        if (!is_bool(self.storage_supported)) show_error($"{_where} :: self.storage_supported expected bool", true);
        buffer_write(_buffer, buffer_bool, self.storage_supported);

        // field: storage_hardware_gated, type: Bool
        if (!is_bool(self.storage_hardware_gated)) show_error($"{_where} :: self.storage_hardware_gated expected bool", true);
        buffer_write(_buffer, buffer_bool, self.storage_hardware_gated);

        // field: backend, type: String
        if (!is_string(self.backend)) show_error($"{_where} :: self.backend expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.backend));
        buffer_write(_buffer, buffer_string, self.backend);

        // field: platform_code, type: Int32
        if (!is_numeric(self.platform_code)) show_error($"{_where} :: self.platform_code expected number", true);
        buffer_write(_buffer, buffer_s32, self.platform_code);

    }
}

/**
 * @func __BiometricsInfo_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.BiometricsInfo}
 * @ignore
 */
function __BiometricsInfo_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new BiometricsInfo();
    with (_inst)
    {
        // field: supported, type: Bool
        self.supported = bool(buffer_read(_buffer, buffer_bool));

        // field: available, type: Bool
        self.available = bool(buffer_read(_buffer, buffer_bool));

        // field: status, type: Int32
        self.status = buffer_read(_buffer, buffer_s32);

        // field: types, type: Int32
        self.types = buffer_read(_buffer, buffer_s32);

        // field: enrolled, type: Bool
        self.enrolled = bool(buffer_read(_buffer, buffer_bool));

        // field: device_credential, type: Bool
        self.device_credential = bool(buffer_read(_buffer, buffer_bool));

        // field: strong_available, type: Bool
        self.strong_available = bool(buffer_read(_buffer, buffer_bool));

        // field: weak_available, type: Bool
        self.weak_available = bool(buffer_read(_buffer, buffer_bool));

        // field: storage_supported, type: Bool
        self.storage_supported = bool(buffer_read(_buffer, buffer_bool));

        // field: storage_hardware_gated, type: Bool
        self.storage_hardware_gated = bool(buffer_read(_buffer, buffer_bool));

        // field: backend, type: String
        buffer_read(_buffer, buffer_u32);
        self.backend = buffer_read(_buffer, buffer_string);

        // field: platform_code, type: Int32
        self.platform_code = buffer_read(_buffer, buffer_s32);

    }

    return _inst;
}

/**
 * @func __BiometricsAuthOptions_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.BiometricsAuthOptions} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __BiometricsAuthOptions_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: reason, type: optional<String>
        if (is_undefined(self.reason))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.reason)) show_error($"{_where} :: self.reason expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.reason));
            buffer_write(_buffer, buffer_string, self.reason);
        }

        // field: title, type: optional<String>
        if (is_undefined(self.title))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.title)) show_error($"{_where} :: self.title expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.title));
            buffer_write(_buffer, buffer_string, self.title);
        }

        // field: subtitle, type: optional<String>
        if (is_undefined(self.subtitle))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.subtitle)) show_error($"{_where} :: self.subtitle expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.subtitle));
            buffer_write(_buffer, buffer_string, self.subtitle);
        }

        // field: cancel_text, type: optional<String>
        if (is_undefined(self.cancel_text))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.cancel_text)) show_error($"{_where} :: self.cancel_text expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.cancel_text));
            buffer_write(_buffer, buffer_string, self.cancel_text);
        }

        // field: fallback_text, type: optional<String>
        if (is_undefined(self.fallback_text))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.fallback_text)) show_error($"{_where} :: self.fallback_text expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.fallback_text));
            buffer_write(_buffer, buffer_string, self.fallback_text);
        }

        // field: allow_device_credential, type: optional<Bool>
        if (is_undefined(self.allow_device_credential))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.allow_device_credential)) show_error($"{_where} :: self.allow_device_credential expected bool", true);
            buffer_write(_buffer, buffer_bool, self.allow_device_credential);
        }

        // field: strength, type: optional<Int32>
        if (is_undefined(self.strength))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.strength)) show_error($"{_where} :: self.strength expected number", true);
            buffer_write(_buffer, buffer_s32, self.strength);
        }

        // field: confirmation_required, type: optional<Bool>
        if (is_undefined(self.confirmation_required))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.confirmation_required)) show_error($"{_where} :: self.confirmation_required expected bool", true);
            buffer_write(_buffer, buffer_bool, self.confirmation_required);
        }

    }
}

/**
 * @func __BiometricsAuthOptions_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.BiometricsAuthOptions}
 * @ignore
 */
function __BiometricsAuthOptions_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new BiometricsAuthOptions();
    with (_inst)
    {
        // field: reason, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.reason = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.reason = undefined;
        }

        // field: title, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.title = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.title = undefined;
        }

        // field: subtitle, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.subtitle = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.subtitle = undefined;
        }

        // field: cancel_text, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.cancel_text = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.cancel_text = undefined;
        }

        // field: fallback_text, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.fallback_text = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.fallback_text = undefined;
        }

        // field: allow_device_credential, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.allow_device_credential = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.allow_device_credential = undefined;
        }

        // field: strength, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.strength = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.strength = undefined;
        }

        // field: confirmation_required, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.confirmation_required = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.confirmation_required = undefined;
        }

    }

    return _inst;
}

/**
 * @func __BiometricsAuthResult_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.BiometricsAuthResult} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __BiometricsAuthResult_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: success, type: Bool
        if (!is_bool(self.success)) show_error($"{_where} :: self.success expected bool", true);
        buffer_write(_buffer, buffer_bool, self.success);

        // field: error, type: Int32
        if (!is_numeric(self.error)) show_error($"{_where} :: self.error expected number", true);
        buffer_write(_buffer, buffer_s32, self.error);

        // field: message, type: String
        if (!is_string(self.message)) show_error($"{_where} :: self.message expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.message));
        buffer_write(_buffer, buffer_string, self.message);

        // field: method, type: Int32
        if (!is_numeric(self.method)) show_error($"{_where} :: self.method expected number", true);
        buffer_write(_buffer, buffer_s32, self.method);

        // field: platform_code, type: Int32
        if (!is_numeric(self.platform_code)) show_error($"{_where} :: self.platform_code expected number", true);
        buffer_write(_buffer, buffer_s32, self.platform_code);

    }
}

/**
 * @func __BiometricsAuthResult_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.BiometricsAuthResult}
 * @ignore
 */
function __BiometricsAuthResult_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new BiometricsAuthResult();
    with (_inst)
    {
        // field: success, type: Bool
        self.success = bool(buffer_read(_buffer, buffer_bool));

        // field: error, type: Int32
        self.error = buffer_read(_buffer, buffer_s32);

        // field: message, type: String
        buffer_read(_buffer, buffer_u32);
        self.message = buffer_read(_buffer, buffer_string);

        // field: method, type: Int32
        self.method = buffer_read(_buffer, buffer_s32);

        // field: platform_code, type: Int32
        self.platform_code = buffer_read(_buffer, buffer_s32);

    }

    return _inst;
}

/**
 * @func __BiometricsStorageResult_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.BiometricsStorageResult} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __BiometricsStorageResult_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: success, type: Bool
        if (!is_bool(self.success)) show_error($"{_where} :: self.success expected bool", true);
        buffer_write(_buffer, buffer_bool, self.success);

        // field: error, type: Int32
        if (!is_numeric(self.error)) show_error($"{_where} :: self.error expected number", true);
        buffer_write(_buffer, buffer_s32, self.error);

        // field: message, type: String
        if (!is_string(self.message)) show_error($"{_where} :: self.message expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.message));
        buffer_write(_buffer, buffer_string, self.message);

        // field: operation, type: String
        if (!is_string(self.operation)) show_error($"{_where} :: self.operation expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.operation));
        buffer_write(_buffer, buffer_string, self.operation);

        // field: key, type: String
        if (!is_string(self.key)) show_error($"{_where} :: self.key expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.key));
        buffer_write(_buffer, buffer_string, self.key);

        // field: value, type: String
        if (!is_string(self.value)) show_error($"{_where} :: self.value expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.value));
        buffer_write(_buffer, buffer_string, self.value);

        // field: access, type: Int32
        if (!is_numeric(self.access)) show_error($"{_where} :: self.access expected number", true);
        buffer_write(_buffer, buffer_s32, self.access);

        // field: method, type: Int32
        if (!is_numeric(self.method)) show_error($"{_where} :: self.method expected number", true);
        buffer_write(_buffer, buffer_s32, self.method);

        // field: platform_code, type: Int32
        if (!is_numeric(self.platform_code)) show_error($"{_where} :: self.platform_code expected number", true);
        buffer_write(_buffer, buffer_s32, self.platform_code);

    }
}

/**
 * @func __BiometricsStorageResult_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.BiometricsStorageResult}
 * @ignore
 */
function __BiometricsStorageResult_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new BiometricsStorageResult();
    with (_inst)
    {
        // field: success, type: Bool
        self.success = bool(buffer_read(_buffer, buffer_bool));

        // field: error, type: Int32
        self.error = buffer_read(_buffer, buffer_s32);

        // field: message, type: String
        buffer_read(_buffer, buffer_u32);
        self.message = buffer_read(_buffer, buffer_string);

        // field: operation, type: String
        buffer_read(_buffer, buffer_u32);
        self.operation = buffer_read(_buffer, buffer_string);

        // field: key, type: String
        buffer_read(_buffer, buffer_u32);
        self.key = buffer_read(_buffer, buffer_string);

        // field: value, type: String
        buffer_read(_buffer, buffer_u32);
        self.value = buffer_read(_buffer, buffer_string);

        // field: access, type: Int32
        self.access = buffer_read(_buffer, buffer_s32);

        // field: method, type: Int32
        self.method = buffer_read(_buffer, buffer_s32);

        // field: platform_code, type: Int32
        self.platform_code = buffer_read(_buffer, buffer_s32);

    }

    return _inst;
}

// #####################################################################
// # Functions
// #####################################################################

/**
 * @returns {Struct.BiometricsInfo}
 */
function biometrics_get_info()
{
    var __available__ = __GMBiometrics_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __biometrics_get_info(buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    __result__ = __BiometricsInfo_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    return __result__;
}

// Skipping function biometrics_can_authenticate (no wrapper is required)


/**
 * @param {Struct.BiometricsAuthOptions} _options
 * @param {Function} _callback
 * @returns {Real}
 */
function biometrics_authenticate(_options, _callback)
{
    var __available__ = __GMBiometrics_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMBiometrics_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _options, type: optional<struct BiometricsAuthOptions>
    if (is_undefined(_options))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (_options.__uid != 1536900630) show_error($"{_GMFUNCTION_} :: _options expected BiometricsAuthOptions", true);
        __BiometricsAuthOptions_encode(_options, __args_buffer__, buffer_tell(__args_buffer__), _GMFUNCTION_);
    }

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __biometrics_authenticate(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function biometrics_cancel (no wrapper is required)


// Skipping function biometrics_is_busy (no wrapper is required)


/**
 * @param {String} _key
 * @param {String} _value
 * @param {Real} _access
 * @param {Function} _callback
 * @returns {Real}
 */
function biometrics_storage_set(_key, _value, _access, _callback)
{
    var __available__ = __GMBiometrics_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMBiometrics_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _key, type: String
    if (!is_string(_key)) show_error($"{_GMFUNCTION_} :: _key expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_key));
    buffer_write(__args_buffer__, buffer_string, _key);

    // param: _value, type: String
    if (!is_string(_value)) show_error($"{_GMFUNCTION_} :: _value expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_value));
    buffer_write(__args_buffer__, buffer_string, _value);

    // param: _access, type: Int32
    if (!is_numeric(_access)) show_error($"{_GMFUNCTION_} :: _access expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _access);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __biometrics_storage_set(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {String} _key
 * @param {Struct.BiometricsAuthOptions} _options
 * @param {Function} _callback
 * @returns {Real}
 */
function biometrics_storage_get(_key, _options, _callback)
{
    var __available__ = __GMBiometrics_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMBiometrics_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _key, type: String
    if (!is_string(_key)) show_error($"{_GMFUNCTION_} :: _key expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_key));
    buffer_write(__args_buffer__, buffer_string, _key);

    // param: _options, type: optional<struct BiometricsAuthOptions>
    if (is_undefined(_options))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (_options.__uid != 1536900630) show_error($"{_GMFUNCTION_} :: _options expected BiometricsAuthOptions", true);
        __BiometricsAuthOptions_encode(_options, __args_buffer__, buffer_tell(__args_buffer__), _GMFUNCTION_);
    }

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __biometrics_storage_get(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function biometrics_storage_exists (no wrapper is required)


// Skipping function biometrics_storage_delete (no wrapper is required)


// Skipping function biometrics_storage_clear (no wrapper is required)


/**
 * @returns {Array[String]}
 */
function biometrics_storage_keys()
{
    var __available__ = __GMBiometrics_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __biometrics_storage_keys(buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    var __length__ = buffer_read(__ret_buffer__, buffer_u32);
    __result__ = array_create(__length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        buffer_read(__ret_buffer__, buffer_u32);
        __result__[_i] = buffer_read(__ret_buffer__, buffer_string);
    }
    return __result__;
}

// Skipping function biometrics_set_service (no wrapper is required)


// Skipping function biometrics_get_service (no wrapper is required)


// Skipping function biometrics_get_last_error_code (no wrapper is required)


// Skipping function biometrics_get_last_error (no wrapper is required)


// Skipping function biometrics_get_version (no wrapper is required)


// Skipping function biometrics_shutdown (no wrapper is required)


/// @ignore
function __GMBiometrics_get_decoders()
{
    static __decoders__ = [
        __BiometricsInfo_decode,
        __BiometricsAuthOptions_decode,
        __BiometricsAuthResult_decode,
        __BiometricsStorageResult_decode
    ];
    return __decoders__;
}
/// @ignore
function __GMBiometrics_get_dispatcher()
{
    static __dispatcher__ = new __GMNativeFunctionDispatcher(function(_buf, _size) { return __GMBiometrics_invocation_handler(_buf, _size); }, __GMBiometrics_get_decoders());
    return __dispatcher__;
}
/// @ignore
function __GMBiometrics_is_available()
{
    static __available__ = extension_exists("GMBiometrics");
    return __available__;
}
// #####################################################################
// # Exports
// #####################################################################

#export BiometricsError, BiometricsType, BiometricsStrength, BiometricsMethod, BiometricsAccess, BiometricsInfo, BiometricsAuthOptions, BiometricsAuthResult, BiometricsStorageResult, biometrics_get_info, biometrics_authenticate, biometrics_storage_set, biometrics_storage_get, biometrics_storage_keys
