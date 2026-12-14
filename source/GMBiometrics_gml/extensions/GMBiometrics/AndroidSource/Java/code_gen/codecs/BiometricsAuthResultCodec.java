// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.records.*;

public final class BiometricsAuthResultCodec {
    private BiometricsAuthResultCodec()
    {
    }
    public static BiometricsAuthResult read(ByteBuffer b)
    {
        boolean success = GMExtWire.readBool(b);

        int error = GMExtWire.readI32(b);

        String message = GMExtWire.readString(b);

        int method = GMExtWire.readI32(b);

        int platform_code = GMExtWire.readI32(b);

        return new BiometricsAuthResult(success, error, message, method, platform_code);
    }

    public static void write(GMExtWire.IByteWriter b, BiometricsAuthResult obj)
    {
        GMExtWire.writeBool(b, obj.success());

        GMExtWire.writeI32(b, obj.error());

        GMExtWire.writeString(b, obj.message());

        GMExtWire.writeI32(b, obj.method());

        GMExtWire.writeI32(b, obj.platform_code());

    }
}