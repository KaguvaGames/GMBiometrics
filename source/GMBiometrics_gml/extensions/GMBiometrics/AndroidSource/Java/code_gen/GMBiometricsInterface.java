// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName};
import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

import java.util.Optional;
import java.util.List;

public interface GMBiometricsInterface {
    public BiometricsInfo biometrics_get_info();
    public int biometrics_can_authenticate(boolean allow_device_credential, int strength);
    public int biometrics_authenticate(java.util.Optional<BiometricsAuthOptions> options, GMFunction callback);
    public int biometrics_cancel();
    public boolean biometrics_is_busy();
    public int biometrics_storage_set(String key, String value, int access, GMFunction callback);
    public int biometrics_storage_get(String key, java.util.Optional<BiometricsAuthOptions> options, GMFunction callback);
    public boolean biometrics_storage_exists(String key);
    public int biometrics_storage_delete(String key);
    public int biometrics_storage_clear();
    public java.util.List<String> biometrics_storage_keys();
    public int biometrics_set_service(String service);
    public String biometrics_get_service();
    public int biometrics_get_last_error_code();
    public String biometrics_get_last_error();
    public String biometrics_get_version();
    public void biometrics_shutdown();
}