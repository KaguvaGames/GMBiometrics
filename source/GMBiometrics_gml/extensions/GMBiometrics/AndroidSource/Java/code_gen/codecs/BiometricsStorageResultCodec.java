// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.records.*;

public final class BiometricsStorageResultCodec {
    private BiometricsStorageResultCodec()
    {
    }
    public static BiometricsStorageResult read(ByteBuffer b)
    {
        boolean success = GMExtWire.readBool(b);

        int error = GMExtWire.readI32(b);

        String message = GMExtWire.readString(b);

        String operation = GMExtWire.readString(b);

        String key = GMExtWire.readString(b);

        String value = GMExtWire.readString(b);

        int access = GMExtWire.readI32(b);

        int method = GMExtWire.readI32(b);

        int platform_code = GMExtWire.readI32(b);

        return new BiometricsStorageResult(success, error, message, operation, key, value, access, method, platform_code);
    }

    public static void write(GMExtWire.IByteWriter b, BiometricsStorageResult obj)
    {
        GMExtWire.writeBool(b, obj.success());

        GMExtWire.writeI32(b, obj.error());

        GMExtWire.writeString(b, obj.message());

        GMExtWire.writeString(b, obj.operation());

        GMExtWire.writeString(b, obj.key());

        GMExtWire.writeString(b, obj.value());

        GMExtWire.writeI32(b, obj.access());

        GMExtWire.writeI32(b, obj.method());

        GMExtWire.writeI32(b, obj.platform_code());

    }
}