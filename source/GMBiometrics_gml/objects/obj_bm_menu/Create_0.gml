pages = [
    ["Device",       rm_bm_info,    "What the device has: sensors, enrolled biometrics, PIN / passcode, what can be used now (biometrics_get_info, biometrics_can_authenticate)."],
    ["Authenticate", rm_bm_auth,    "Show the system prompt: biometrics only, weak class, with the PIN / passcode, with a fallback button; cancel it from code."],
    ["Secure storage", rm_bm_storage, "Keep values in the Keychain / Keystore / DPAPI / Secret Service, optionally locked behind a biometric check."],
    ["Self-test",    rm_bm_tests,   "Runs every check that needs no finger or face: storage round trips, errors, services, prompt + cancel."],
];
