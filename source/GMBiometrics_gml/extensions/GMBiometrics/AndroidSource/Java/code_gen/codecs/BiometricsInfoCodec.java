// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.records.*;

public final class BiometricsInfoCodec {
    private BiometricsInfoCodec()
    {
    }
    public static BiometricsInfo read(ByteBuffer b)
    {
        boolean supported = GMExtWire.readBool(b);

        boolean available = GMExtWire.readBool(b);

        int status = GMExtWire.readI32(b);

        int types = GMExtWire.readI32(b);

        boolean enrolled = GMExtWire.readBool(b);

        boolean device_credential = GMExtWire.readBool(b);

        boolean strong_available = GMExtWire.readBool(b);

        boolean weak_available = GMExtWire.readBool(b);

        boolean storage_supported = GMExtWire.readBool(b);

        boolean storage_hardware_gated = GMExtWire.readBool(b);

        String backend = GMExtWire.readString(b);

        int platform_code = GMExtWire.readI32(b);

        return new BiometricsInfo(supported, available, status, types, enrolled, device_credential, strong_available, weak_available, storage_supported, storage_hardware_gated, backend, platform_code);
    }

    public static void write(GMExtWire.IByteWriter b, BiometricsInfo obj)
    {
        GMExtWire.writeBool(b, obj.supported());

        GMExtWire.writeBool(b, obj.available());

        GMExtWire.writeI32(b, obj.status());

        GMExtWire.writeI32(b, obj.types());

        GMExtWire.writeBool(b, obj.enrolled());

        GMExtWire.writeBool(b, obj.device_credential());

        GMExtWire.writeBool(b, obj.strong_available());

        GMExtWire.writeBool(b, obj.weak_available());

        GMExtWire.writeBool(b, obj.storage_supported());

        GMExtWire.writeBool(b, obj.storage_hardware_gated());

        GMExtWire.writeString(b, obj.backend());

        GMExtWire.writeI32(b, obj.platform_code());

    }
}