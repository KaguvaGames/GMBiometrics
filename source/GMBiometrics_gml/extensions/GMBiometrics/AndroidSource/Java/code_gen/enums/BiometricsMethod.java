// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum BiometricsMethod
{
    None((int)0),
    Biometric((int)1),
    DeviceCredential((int)2),
    Unknown((int)3);

    private final int value;
    private BiometricsMethod(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static BiometricsMethod from(int v)
    {
        switch (v)
        {
            case 0:
                return BiometricsMethod.None;
            case 1:
                return BiometricsMethod.Biometric;
            case 2:
                return BiometricsMethod.DeviceCredential;
            case 3:
                return BiometricsMethod.Unknown;
            default:
                return null;
        }
    }
}