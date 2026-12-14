// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.records;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.codecs.*;

import java.nio.ByteBuffer;

public record BiometricsInfo(boolean supported, boolean available, int status, int types, boolean enrolled, boolean device_credential, boolean strong_available, boolean weak_available, boolean storage_supported, boolean storage_hardware_gated, String backend, int platform_code) implements GMExtWire.ITypedStruct
{
    public static final int CODEC_ID = 0;
    @Override
    public void encode(GMExtWire.IByteWriter b)
    {
        BiometricsInfoCodec.write(b, this);
    }
}
