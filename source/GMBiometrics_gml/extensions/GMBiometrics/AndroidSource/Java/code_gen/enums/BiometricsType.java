// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum BiometricsType
{
    None((int)0),
    Fingerprint((int)1),
    Face((int)2),
    Iris((int)4),
    Other((int)8);

    private final int value;
    private BiometricsType(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static BiometricsType from(int v)
    {
        switch (v)
        {
            case 0:
                return BiometricsType.None;
            case 1:
                return BiometricsType.Fingerprint;
            case 2:
                return BiometricsType.Face;
            case 4:
                return BiometricsType.Iris;
            case 8:
                return BiometricsType.Other;
            default:
                return null;
        }
    }
}