// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum BiometricsError
{
    Ok((int)0),
    Unsupported((int)-1),
    InvalidArgument((int)-2),
    Busy((int)-3),
    NoHardware((int)-4),
    HardwareUnavailable((int)-5),
    NotEnrolled((int)-6),
    NoDeviceCredential((int)-7),
    Lockout((int)-8),
    LockoutPermanent((int)-9),
    UserCancel((int)-10),
    SystemCancel((int)-11),
    AppCancel((int)-12),
    UserFallback((int)-13),
    AuthFailed((int)-14),
    Timeout((int)-15),
    NotFound((int)-16),
    KeyInvalidated((int)-17),
    StorageError((int)-18),
    SecurityUpdateRequired((int)-19),
    NotInteractive((int)-20),
    ValueTooLarge((int)-21),
    Unknown((int)-99);

    private final int value;
    private BiometricsError(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static BiometricsError from(int v)
    {
        switch (v)
        {
            case 0:
                return BiometricsError.Ok;
            case -1:
                return BiometricsError.Unsupported;
            case -2:
                return BiometricsError.InvalidArgument;
            case -3:
                return BiometricsError.Busy;
            case -4:
                return BiometricsError.NoHardware;
            case -5:
                return BiometricsError.HardwareUnavailable;
            case -6:
                return BiometricsError.NotEnrolled;
            case -7:
                return BiometricsError.NoDeviceCredential;
            case -8:
                return BiometricsError.Lockout;
            case -9:
                return BiometricsError.LockoutPermanent;
            case -10:
                return BiometricsError.UserCancel;
            case -11:
                return BiometricsError.SystemCancel;
            case -12:
                return BiometricsError.AppCancel;
            case -13:
                return BiometricsError.UserFallback;
            case -14:
                return BiometricsError.AuthFailed;
            case -15:
                return BiometricsError.Timeout;
            case -16:
                return BiometricsError.NotFound;
            case -17:
                return BiometricsError.KeyInvalidated;
            case -18:
                return BiometricsError.StorageError;
            case -19:
                return BiometricsError.SecurityUpdateRequired;
            case -20:
                return BiometricsError.NotInteractive;
            case -21:
                return BiometricsError.ValueTooLarge;
            case -99:
                return BiometricsError.Unknown;
            default:
                return null;
        }
    }
}