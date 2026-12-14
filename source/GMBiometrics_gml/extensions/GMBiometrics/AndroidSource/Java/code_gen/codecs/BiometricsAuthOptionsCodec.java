// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import java.util.Optional;
import ${YYAndroidPackageName}.records.*;

public final class BiometricsAuthOptionsCodec {
    private BiometricsAuthOptionsCodec()
    {
    }
    public static BiometricsAuthOptions read(ByteBuffer b)
    {
        java.util.Optional<String> reason = java.util.Optional.empty();
        if (GMExtWire.readBool(b))
        {
            String __opt_reason = GMExtWire.readString(b);
            reason = java.util.Optional.of(__opt_reason);
        }

        java.util.Optional<String> title = java.util.Optional.empty();
        if (GMExtWire.readBool(b))
        {
            String __opt_title = GMExtWire.readString(b);
            title = java.util.Optional.of(__opt_title);
        }

        java.util.Optional<String> subtitle = java.util.Optional.empty();
        if (GMExtWire.readBool(b))
        {
            String __opt_subtitle = GMExtWire.readString(b);
            subtitle = java.util.Optional.of(__opt_subtitle);
        }

        java.util.Optional<String> cancel_text = java.util.Optional.empty();
        if (GMExtWire.readBool(b))
        {
            String __opt_cancel_text = GMExtWire.readString(b);
            cancel_text = java.util.Optional.of(__opt_cancel_text);
        }

        java.util.Optional<String> fallback_text = java.util.Optional.empty();
        if (GMExtWire.readBool(b))
        {
            String __opt_fallback_text = GMExtWire.readString(b);
            fallback_text = java.util.Optional.of(__opt_fallback_text);
        }

        java.util.Optional<Boolean> allow_device_credential = java.util.Optional.empty();
        if (GMExtWire.readBool(b))
        {
            boolean __opt_allow_device_credential = GMExtWire.readBool(b);
            allow_device_credential = java.util.Optional.of(__opt_allow_device_credential);
        }

        java.util.Optional<Integer> strength = java.util.Optional.empty();
        if (GMExtWire.readBool(b))
        {
            int __opt_strength = GMExtWire.readI32(b);
            strength = java.util.Optional.of(__opt_strength);
        }

        java.util.Optional<Boolean> confirmation_required = java.util.Optional.empty();
        if (GMExtWire.readBool(b))
        {
            boolean __opt_confirmation_required = GMExtWire.readBool(b);
            confirmation_required = java.util.Optional.of(__opt_confirmation_required);
        }

        return new BiometricsAuthOptions(reason, title, subtitle, cancel_text, fallback_text, allow_device_credential, strength, confirmation_required);
    }

    public static void write(GMExtWire.IByteWriter b, BiometricsAuthOptions obj)
    {
        GMExtWire.writeBool(b, obj.reason() != null && obj.reason().isPresent());
        if (obj.reason() != null && obj.reason().isPresent())
        {
            GMExtWire.writeString(b, obj.reason().get());
        }

        GMExtWire.writeBool(b, obj.title() != null && obj.title().isPresent());
        if (obj.title() != null && obj.title().isPresent())
        {
            GMExtWire.writeString(b, obj.title().get());
        }

        GMExtWire.writeBool(b, obj.subtitle() != null && obj.subtitle().isPresent());
        if (obj.subtitle() != null && obj.subtitle().isPresent())
        {
            GMExtWire.writeString(b, obj.subtitle().get());
        }

        GMExtWire.writeBool(b, obj.cancel_text() != null && obj.cancel_text().isPresent());
        if (obj.cancel_text() != null && obj.cancel_text().isPresent())
        {
            GMExtWire.writeString(b, obj.cancel_text().get());
        }

        GMExtWire.writeBool(b, obj.fallback_text() != null && obj.fallback_text().isPresent());
        if (obj.fallback_text() != null && obj.fallback_text().isPresent())
        {
            GMExtWire.writeString(b, obj.fallback_text().get());
        }

        GMExtWire.writeBool(b, obj.allow_device_credential() != null && obj.allow_device_credential().isPresent());
        if (obj.allow_device_credential() != null && obj.allow_device_credential().isPresent())
        {
            GMExtWire.writeBool(b, obj.allow_device_credential().get());
        }

        GMExtWire.writeBool(b, obj.strength() != null && obj.strength().isPresent());
        if (obj.strength() != null && obj.strength().isPresent())
        {
            GMExtWire.writeI32(b, obj.strength().get());
        }

        GMExtWire.writeBool(b, obj.confirmation_required() != null && obj.confirmation_required().isPresent());
        if (obj.confirmation_required() != null && obj.confirmation_required().isPresent())
        {
            GMExtWire.writeBool(b, obj.confirmation_required().get());
        }

    }
}