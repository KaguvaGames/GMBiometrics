/// Device page: biometrics_get_info and every biometrics_can_authenticate combination
refresh = function()
{
    info = biometrics_get_info();
    can = [
        ["biometrics, Strong", biometrics_can_authenticate(false, BiometricsStrength.Strong)],
        ["biometrics, Weak", biometrics_can_authenticate(false, BiometricsStrength.Weak)],
        ["or PIN / passcode, Strong", biometrics_can_authenticate(true, BiometricsStrength.Strong)],
        ["or PIN / passcode, Weak", biometrics_can_authenticate(true, BiometricsStrength.Weak)],
    ];
    if (global.bm_autotest)
    {
        global.bm_autotest_log($"info: supported={info.supported} available={info.available} status={bm_error_name(info.status)} types={bm_types_name(info.types)} enrolled={info.enrolled} device_credential={info.device_credential} strong={info.strong_available} weak={info.weak_available} storage={info.storage_supported} hardware_gated={info.storage_hardware_gated} backend='{info.backend}' platform_code={info.platform_code}");
        var _s = "can_authenticate:";
        for (var _i = 0; _i < array_length(can); _i++) _s += " [" + can[_i][0] + "] " + bm_error_name(can[_i][1]);
        global.bm_autotest_log(_s);
    }
};
refresh();
