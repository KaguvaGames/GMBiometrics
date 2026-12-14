// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include "core/GMExtUtils.h"

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMBiometrics_invocation_handler(char* __ret_buffer, double __ret_buffer_length);

GMEXPORT double __EXT_NATIVE__biometrics_get_info(char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__biometrics_can_authenticate(double allow_device_credential, double strength);
GMEXPORT double __EXT_NATIVE__biometrics_authenticate(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__biometrics_cancel();
GMEXPORT double __EXT_NATIVE__biometrics_is_busy();
GMEXPORT double __EXT_NATIVE__biometrics_storage_set(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__biometrics_storage_get(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__biometrics_storage_exists(char* key);
GMEXPORT double __EXT_NATIVE__biometrics_storage_delete(char* key);
GMEXPORT double __EXT_NATIVE__biometrics_storage_clear();
GMEXPORT double __EXT_NATIVE__biometrics_storage_keys(char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__biometrics_set_service(char* service);
GMEXPORT char* __EXT_NATIVE__biometrics_get_service();
GMEXPORT double __EXT_NATIVE__biometrics_get_last_error_code();
GMEXPORT char* __EXT_NATIVE__biometrics_get_last_error();
GMEXPORT char* __EXT_NATIVE__biometrics_get_version();
GMEXPORT double __EXT_NATIVE__biometrics_shutdown();

