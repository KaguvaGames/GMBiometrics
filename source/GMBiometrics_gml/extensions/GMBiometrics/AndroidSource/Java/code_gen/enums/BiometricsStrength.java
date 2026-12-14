// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum BiometricsStrength
{
    Strong((int)0),
    Weak((int)1);

    private final int value;
    private BiometricsStrength(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static BiometricsStrength from(int v)
    {
        switch (v)
        {
            case 0:
                return BiometricsStrength.Strong;
            case 1:
                return BiometricsStrength.Weak;
            default:
                return null;
        }
    }
}