# GMBiometrics

Biometric unlock (fingerprint, face, iris) and secure key-value storage for GameMaker, on Android, iOS, macOS,
Windows, Linux and HTML5. Functions `biometrics_*`. Version 1.0.0. Built with extgen (GMIDL spec + hand-written
platform code).

- Ask the system for a biometric (or PIN / passcode / password) confirmation with your own reason text.
- Keep small secrets (tokens, a save key, a PIN) in the platform's secure store: Keychain, Android Keystore, DPAPI,
  libsecret. A value can be locked behind biometrics, so it can only be read after a successful prompt.
- Every answer comes back through a callback (extgen `func` callbacks, called on the game thread at the start of a
  frame). Nothing to poll. Every callback is called exactly once, also when the call is refused at once.
- Errors are a `BiometricsError` code, the same on every platform: cancel, lockout, not enrolled, no hardware...

## When to use it

**A good choice for:**

- Keeping a login token or a save key in the system's own secure store, on phones, Windows, macOS and Linux.
- Unlocking a saved login or a parents' page with a fingerprint, a face or the device's PIN on phones, Windows and macOS.

**Better with something else:**

- Ordinary saves and settings: ini files or buffer_save are simpler. To make a save harder to edit, GameMaker has ds_map_secure_save.
- Web games: nothing works in a browser. On Linux only the secure storage works, with no fingerprint or face.
- Encrypting files or messages between players: that is a job for GMSodium. This one keeps small secrets on one device.

## API

The full reference is the spec: [spec.gmidl](source/GMBiometrics_gml/extensions/GMBiometrics/source/spec.gmidl)
(generated: [docs/extgen_docs.js](docs/extgen_docs.js)).

| Function | What it does |
|---|---|
| `biometrics_get_info()` | `BiometricsInfo`: supported, available, status (a `BiometricsError`), types (`BiometricsType` flags), enrolled, device_credential, strong / weak available, storage_supported, storage_hardware_gated, backend, platform_code |
| `biometrics_can_authenticate(allow_device_credential, strength)` | `Ok` when a prompt of that kind can open now, else why not (`NoHardware`, `NotEnrolled`, `Lockout`...) |
| `biometrics_authenticate(options, callback)` | opens the prompt; callback(`BiometricsAuthResult`: success, error, message, method, platform_code) |
| `biometrics_cancel()` | closes the open prompt; its callback gets `AppCancel` |
| `biometrics_is_busy()` | whether a prompt is open (one at a time: a second one is refused with `Busy`) |
| `biometrics_storage_set(key, value, access, callback)` | stores a string; `access` is a `BiometricsAccess` (None, Biometry, BiometryOrDeviceCredential) |
| `biometrics_storage_get(key, options, callback)` | reads it; a protected value opens a prompt first (options: reason, title...) |
| `biometrics_storage_exists(key)`, `_delete(key)`, `_clear()`, `_keys()` | immediate; `_keys()` returns the sorted keys of the current service |
| `biometrics_set_service(name)`, `biometrics_get_service()` | the namespace for stored values (default: the app's bundle id / package / exe name) |
| `biometrics_get_last_error_code()`, `biometrics_get_last_error()` | the last call's error |
| `biometrics_get_version()` | `"1.0.0"` |
| `biometrics_shutdown()` | closes a prompt, stops the storage worker (also runs at game end) |

`BiometricsAuthOptions` (every field optional): `reason`, `title`, `subtitle`, `cancel_text`, `fallback_text`,
`allow_device_credential`, `strength` (`BiometricsStrength.Strong` / `Weak`), `confirmation_required`.

Storage results are `BiometricsStorageResult`: success, error, message, operation ("set" / "get"), key, value, access,
method (how the user unlocked it), platform_code. Keys are 1..120 bytes (UTF-8), values up to 1 MiB, the service name
up to 100 bytes. `set` and `get` run in the background in the order called;
`exists`, `delete`, `clear` and `keys` answer at once, so a `set` whose callback has not come yet may be missing from them.

```gml
// unlock a saved login with a fingerprint / Face ID
var _o = new BiometricsAuthOptions();
_o.reason = "Unlock your saved login";
_o.allow_device_credential = true;
biometrics_storage_get("login_token", _o, function(_r) {
    if (_r.success) login_with(_r.value);
    else if (_r.error == BiometricsError.UserCancel) show_message_async("Cancelled");
    else if (_r.error == BiometricsError.KeyInvalidated) ask_password_again(); // a new fingerprint was added
});

// save it, locked behind biometrics
biometrics_storage_set("login_token", token, BiometricsAccess.Biometry, function(_r) {
    if (!_r.success) show_debug_message(_r.message);
});
```

Set your own service early (`biometrics_set_service("com.mycompany.mygame")`): runs from the IDE all use the same
runner (on macOS `com.yoyogames.macyoyorunner`), so without it every project you test shares one store.

## What each platform does

| | Prompt | Storage | Values locked to biometrics |
|---|---|---|---|
| Android 9+ (API 28) | BiometricPrompt (BiometricManager on 29+, FingerprintManager check on 28) | SharedPreferences `gmbiometrics_<service>`, AES-GCM with Android Keystore keys | yes, in hardware: the value key is wrapped with a Keystore RSA key that needs a biometric per use (CryptoObject). `Biometry` keys are invalidated when a new biometric is enrolled (`KeyInvalidated`) |
| Android 6-8 (API 23-27) | `Unsupported` | as above | `Unsupported` |
| iOS | LocalAuthentication (Face ID, Touch ID, passcode) | Keychain (generic password, this device only) | yes, Keychain access control (`BiometryCurrentSet` or `UserPresence`) |
| macOS | LocalAuthentication (Touch ID, password) | data-protection Keychain when the app is signed with a keychain entitlement, else the login keychain | with the entitlement: Keychain access control. Without it (IDE runs, unsigned builds): a LocalAuthentication prompt before the read, in software (`storage_hardware_gated` false) |
| Windows 10/11 | Windows Hello (UserConsentVerifier) | DPAPI files in `%LOCALAPPDATA%\GMBiometrics\<service>\` (current user) | a Windows Hello prompt before the read, in software (`storage_hardware_gated` false) |
| Linux | `Unsupported` | libsecret (GNOME Keyring / KWallet through the Secret Service), loaded at run time; needs libsecret 0.19+ | `Unsupported` |
| HTML5 | `Unsupported`; `get_info().platform_code` says whether the browser has a WebAuthn platform authenticator (1 yes, 0 no, -1 unknown) | `Unsupported` (a browser has no secret store a page can trust) | `Unsupported` |

Notes:

- Windows Hello always has a PIN, so `allow_device_credential` makes no difference there, and `method` is `Unknown`
  (Windows does not say whether the face, finger or PIN was used).
- On iOS and macOS `method` is `Unknown` when `allow_device_credential` is true: Apple does not say whether Face ID,
  Touch ID or the passcode unlocked it.
- Windows may ignore a cancel request; `biometrics_cancel()` still ends the request at once with `AppCancel` and asks
  the Windows Security dialog to close.
- Android 9-10 cannot unlock a `BiometryOrDeviceCredential` value with the PIN (the Keystore needs a biometric there);
  Android 11+ can.
- Android 11+ needs only a screen lock for `BiometryOrDeviceCredential` values: a phone with a PIN and no fingerprint can
  store and read them.
- On HTML5, `biometrics_authenticate` answers `Unsupported` before it checks the options.
- `BiometricsError.Lockout` is temporary (too many tries, wait ~30 s); `LockoutPermanent` needs the PIN / passcode.

## Setting up a game

### Android

The extension adds `android.permission.USE_BIOMETRIC` and `android.permission.USE_FINGERPRINT` (API 28) to the
manifest. Nothing to add by hand. Minimum SDK 23 builds; prompts need API 28.

### iOS: Face ID text (Info.plist)

Face ID needs `NSFaceIDUsageDescription` in Info.plist. The extension adds it from its option **Face ID usage
description** (Extension options, iOS), default "Use Face ID to unlock your saved data.". It is injected as:

```xml
<key>NSFaceIDUsageDescription</key>
<string>${YYEXTOPT_GMBiometrics_FaceIDUsageDescription}</string>
```

The iOS library is `extensions/GMBiometrics/iOSSourceFromMac/GMBiometrics.xcframework` (frameworks LocalAuthentication
and Security).

### macOS

Touch ID needs no Info.plist key. For hardware-locked values, sign the app with a keychain access group entitlement
(`keychain-access-groups`); without it the extension uses the login keychain and a software prompt, and says so in
`biometrics_get_info().backend` ("LocalAuthentication + login keychain").

### Windows, Linux, HTML5

Nothing to set up. Linux needs `libsecret-1.so.0` and a running Secret Service for storage.

On Linux the keyring may be locked, or not exist at all on a desktop that signs in by itself. The first `set` or `get`
then opens the desktop's own dialog (unlock the keyring, or choose a password for a new one) and its callback waits for
the person; closing that dialog gives `UserCancel`. The game keeps running meanwhile, and the other storage calls never
open a dialog: `delete` and `clear` answer `StorageError` for values in a locked keyring.

## Building the extension

Edit only `spec.gmidl` and `src/`; regenerate the glue with extgen (on the Mac:
`~/tools/extgen/extgen --config config.json`), then run `python tools/patch_after_extgen.py`, which fixes extgen's
HTML5 glue (the dispatcher wrapper, ExtensionCore callback handles and buffer sizes) and restores the .yy options.

| Platform | How | Where |
|---|---|---|
| Windows | `tools/windows/sync_build.sh` (copies to the Windows PC and runs `bm_build.ps1`: CMake preset `win-x64-release`) | `GMBiometrics.dll` |
| macOS | `cmake --preset macos-release && cmake --build --preset macos-release` (universal) | `libGMBiometrics.dylib` |
| iOS | preset `ios-xcframework-release`, target `package_ios_xcframework`, then copy to `iOSSourceFromMac/` | `GMBiometrics.xcframework` |
| Linux | `cmake --preset linux-clang-x64-release && cmake --build --preset linux-clang-x64-release` (on Ubuntu 22.04: `tools/linux/bm_build.sh`) | `libGMBiometrics.so` |
| Android | Java source compiled by GameMaker's Gradle build | `AndroidSource/Java/GMBiometrics.java` |
| HTML5 | hand-written | `GMBiometrics.js` |

Testing: see [TESTING.md](TESTING.md).

## Support

GMBiometrics is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva Games
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

GMBiometrics: free to use, also in games you sell. Your game's credits must say "Uses GMBiometrics by Kaguva Games". See [LICENSE](LICENSE).
