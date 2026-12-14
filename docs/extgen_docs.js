/**
 * @function_partial biometrics_get_info
 * @returns {Struct.BiometricsInfo}
 * @function_end
 */

/**
 * @function_partial biometrics_can_authenticate
 * @param {Bool} allow_device_credential
 * @param {Real} strength
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial biometrics_authenticate
 * @param {Struct.BiometricsAuthOptions} [options]
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial biometrics_cancel
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial biometrics_is_busy
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial biometrics_storage_set
 * @param {String} key
 * @param {String} value
 * @param {Real} access
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial biometrics_storage_get
 * @param {String} key
 * @param {Struct.BiometricsAuthOptions} [options]
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial biometrics_storage_exists
 * @param {String} key
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial biometrics_storage_delete
 * @param {String} key
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial biometrics_storage_clear
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial biometrics_storage_keys
 * @returns {Array[String]}
 * @function_end
 */

/**
 * @function_partial biometrics_set_service
 * @param {String} service
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial biometrics_get_service
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial biometrics_get_last_error_code
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial biometrics_get_last_error
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial biometrics_get_version
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial biometrics_shutdown
 * @function_end
 */

/**
 * @struct_partial BiometricsInfo
 * @member {Bool} supported
 * @member {Bool} available
 * @member {Real} status
 * @member {Real} types
 * @member {Bool} enrolled
 * @member {Bool} device_credential
 * @member {Bool} strong_available
 * @member {Bool} weak_available
 * @member {Bool} storage_supported
 * @member {Bool} storage_hardware_gated
 * @member {String} backend
 * @member {Real} platform_code
 * @struct_end
 */

/**
 * @struct_partial BiometricsAuthOptions
 * @member {String} [reason]
 * @member {String} [title]
 * @member {String} [subtitle]
 * @member {String} [cancel_text]
 * @member {String} [fallback_text]
 * @member {Bool} [allow_device_credential]
 * @member {Real} [strength]
 * @member {Bool} [confirmation_required]
 * @struct_end
 */

/**
 * @struct_partial BiometricsAuthResult
 * @member {Bool} success
 * @member {Real} error
 * @member {String} message
 * @member {Real} method
 * @member {Real} platform_code
 * @struct_end
 */

/**
 * @struct_partial BiometricsStorageResult
 * @member {Bool} success
 * @member {Real} error
 * @member {String} message
 * @member {String} operation
 * @member {String} key
 * @member {String} value
 * @member {Real} access
 * @member {Real} method
 * @member {Real} platform_code
 * @struct_end
 */

/**
 * @enum_partial BiometricsError
 * @member Ok
 * @member Unsupported
 * @member InvalidArgument
 * @member Busy
 * @member NoHardware
 * @member HardwareUnavailable
 * @member NotEnrolled
 * @member NoDeviceCredential
 * @member Lockout
 * @member LockoutPermanent
 * @member UserCancel
 * @member SystemCancel
 * @member AppCancel
 * @member UserFallback
 * @member AuthFailed
 * @member Timeout
 * @member NotFound
 * @member KeyInvalidated
 * @member StorageError
 * @member SecurityUpdateRequired
 * @member NotInteractive
 * @member ValueTooLarge
 * @member Unknown
 * @enum_end
 */

/**
 * @enum_partial BiometricsType
 * @member None
 * @member Fingerprint
 * @member Face
 * @member Iris
 * @member Other
 * @enum_end
 */

/**
 * @enum_partial BiometricsStrength
 * @member Strong
 * @member Weak
 * @enum_end
 */

/**
 * @enum_partial BiometricsMethod
 * @member None
 * @member Biometric
 * @member DeviceCredential
 * @member Unknown
 * @enum_end
 */

/**
 * @enum_partial BiometricsAccess
 * @member None
 * @member Biometry
 * @member BiometryOrDeviceCredential
 * @enum_end
 */

