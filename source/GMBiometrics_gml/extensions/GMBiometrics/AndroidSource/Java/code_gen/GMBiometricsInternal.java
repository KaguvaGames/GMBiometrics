// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName};

import java.nio.ByteBuffer;
import java.util.*;
import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.records.*;
import ${YYAndroidPackageName}.codecs.*;
import ${YYAndroidPackageName}.enums.*;

public abstract class GMBiometricsInternal extends RunnerSocial implements GMBiometricsInterface {

    private final GMExtWire.DispatchQueue __dispatch_queue = new GMExtWire.DispatchQueue();
    public double __EXT_NATIVE__GMBiometrics_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __dispatch_queue.fetch(__ret_buffer);
    }

    public double __EXT_NATIVE__biometrics_get_info(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        BiometricsInfo __result = biometrics_get_info();

        GMExtWire.order(__ret_buffer);
        GMExtWire.IByteWriter __ret_buffer_writer = new GMExtWire.GMBufferWriter(__ret_buffer);
        // return: __result, type: struct BiometricsInfo
        BiometricsInfoCodec.write(__ret_buffer_writer, __result);

        return 0;
    }

    public double __EXT_NATIVE__biometrics_can_authenticate(double allow_device_credential, double strength)
    {
        int __result = biometrics_can_authenticate(allow_device_credential != 0, (int)strength);
        return (double)__result;
    }

    public double __EXT_NATIVE__biometrics_authenticate(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: options, type: optional<struct BiometricsAuthOptions>
        java.util.Optional<BiometricsAuthOptions> options = java.util.Optional.empty();
        if (GMExtWire.readBool(__arg_buffer))
        {
            BiometricsAuthOptions __opt_options = BiometricsAuthOptionsCodec.read(__arg_buffer);
            options = java.util.Optional.of(__opt_options);
        }

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = biometrics_authenticate(options, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__biometrics_cancel()
    {
        int __result = biometrics_cancel();
        return (double)__result;
    }

    public double __EXT_NATIVE__biometrics_is_busy()
    {
        boolean __result = biometrics_is_busy();
        return __result ? 1.0 : 0.0;
    }

    public double __EXT_NATIVE__biometrics_storage_set(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: key, type: String
        String key = GMExtWire.readString(__arg_buffer);

        // field: value, type: String
        String value = GMExtWire.readString(__arg_buffer);

        // field: access, type: Int32
        int access = GMExtWire.readI32(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = biometrics_storage_set(key, value, access, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__biometrics_storage_get(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: key, type: String
        String key = GMExtWire.readString(__arg_buffer);

        // field: options, type: optional<struct BiometricsAuthOptions>
        java.util.Optional<BiometricsAuthOptions> options = java.util.Optional.empty();
        if (GMExtWire.readBool(__arg_buffer))
        {
            BiometricsAuthOptions __opt_options = BiometricsAuthOptionsCodec.read(__arg_buffer);
            options = java.util.Optional.of(__opt_options);
        }

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = biometrics_storage_get(key, options, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__biometrics_storage_exists(String key)
    {
        boolean __result = biometrics_storage_exists(key);
        return __result ? 1.0 : 0.0;
    }

    public double __EXT_NATIVE__biometrics_storage_delete(String key)
    {
        int __result = biometrics_storage_delete(key);
        return (double)__result;
    }

    public double __EXT_NATIVE__biometrics_storage_clear()
    {
        int __result = biometrics_storage_clear();
        return (double)__result;
    }

    public double __EXT_NATIVE__biometrics_storage_keys(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        java.util.List<String> __result = biometrics_storage_keys();

        GMExtWire.order(__ret_buffer);
        GMExtWire.IByteWriter __ret_buffer_writer = new GMExtWire.GMBufferWriter(__ret_buffer);
        // return: __result, type: String[]
        GMExtWire.writeList(__ret_buffer_writer, __result, (bb, x) -> GMExtWire.writeString(bb, x));

        return 0;
    }

    public double __EXT_NATIVE__biometrics_set_service(String service)
    {
        int __result = biometrics_set_service(service);
        return (double)__result;
    }

    public String __EXT_NATIVE__biometrics_get_service()
    {
        String __result = biometrics_get_service();
        return __result;
    }

    public double __EXT_NATIVE__biometrics_get_last_error_code()
    {
        int __result = biometrics_get_last_error_code();
        return (double)__result;
    }

    public String __EXT_NATIVE__biometrics_get_last_error()
    {
        String __result = biometrics_get_last_error();
        return __result;
    }

    public String __EXT_NATIVE__biometrics_get_version()
    {
        String __result = biometrics_get_version();
        return __result;
    }

    public double __EXT_NATIVE__biometrics_shutdown()
    {
        biometrics_shutdown();
        return 0;
    }

}