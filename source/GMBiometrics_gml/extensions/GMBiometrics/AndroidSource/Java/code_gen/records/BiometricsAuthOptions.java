// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.records;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.codecs.*;

import java.nio.ByteBuffer;
import java.util.Optional;

public record BiometricsAuthOptions(java.util.Optional<String> reason, java.util.Optional<String> title, java.util.Optional<String> subtitle, java.util.Optional<String> cancel_text, java.util.Optional<String> fallback_text, java.util.Optional<Boolean> allow_device_credential, java.util.Optional<Integer> strength, java.util.Optional<Boolean> confirmation_required) implements GMExtWire.ITypedStruct
{
    public static final int CODEC_ID = 1;
    @Override
    public void encode(GMExtWire.IByteWriter b)
    {
        BiometricsAuthOptionsCodec.write(b, this);
    }
}
