// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum BiometricsAccess
{
    None((int)0),
    Biometry((int)1),
    BiometryOrDeviceCredential((int)2);

    private final int value;
    private BiometricsAccess(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static BiometricsAccess from(int v)
    {
        switch (v)
        {
            case 0:
                return BiometricsAccess.None;
            case 1:
                return BiometricsAccess.Biometry;
            case 2:
                return BiometricsAccess.BiometryOrDeviceCredential;
            default:
                return null;
        }
    }
}