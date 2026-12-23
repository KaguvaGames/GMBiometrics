# Testing GMBiometrics

The demo project (`source/GMBiometrics_gml`) has five pages: menu, info, authenticate, storage and tests. The tests
page runs the self-test (39 checks on desktops, fewer where a platform refuses a feature): availability, argument
checks, the storage round trip (Unicode, empty, 120-byte keys, 200 KiB values, order of calls, services kept apart),
protected values, the prompt slot (Busy, `biometrics_cancel` -> `AppCancel`), and that every callback arrives once.
It uses its own service `gmbm_autotest` and clears it at the end.

## Unattended runs

The autotest starts by itself with the environment variable `GMBM_AUTOTEST=1`, the command-line argument `-autotest`,
or the `Autotest` configuration (`--config=Autotest`, used for HTML5). It visits every page, saves a screenshot of each,
writes `gmbm_autotest_log.txt` in the save folder (ending in `done RESULT=PASS` or `FAIL`) and quits.

| Platform | Command (from the laptop, Git Bash) | What it does |
|---|---|---|
| Windows | `bash tools/windows/sync_build.sh && ssh windowspc "powershell -NoProfile -ExecutionPolicy Bypass -File C:\gmx\gmbiometrics\GMBiometrics\tools\windows\bm_task.ps1"` | builds the DLL on the Windows PC, then Igor + Runner as a scheduled task in the desktop session |
| macOS | `bash tools/mac/sync.sh && ssh macmini 'bash ~/Github/GMBiometrics/tools/mac/bm_run_mac.sh'` | builds the dylib, Igor (VM), runs the YoYo Runner with `open -n -a` |
| Linux | `bash tools/linux/bm_build.sh` on the VM, copy the .so back, `gm_linux.sh` to compile the demo, then `bm_test_keyring.sh lxrun <name> GMBM_AUTOTEST=1` (with lxrun's D-Bus address removed) | Runner in the VM's desktop with a temporary keyring |
| HTML5 | `bash tools/web/run_web.sh` | Igor `HTML5 zip` (config Autotest), serves it, headless Edge; `plan_autotest.json` adds a virtual WebAuthn platform authenticator through DevTools |
| Android | `powershell -ExecutionPolicy Bypass -File tools\android\build_android.ps1` | builds a debug-key APK (install with `adb install -r`) |

The prompt checks open a real system prompt and close it with `biometrics_cancel()` one second later, so nobody has to
touch the sensor. On a machine with a sensor the prompt shows for that second.

## Results, 2026-12-12 (real phones 2026-12-22)

| Platform | Result | Machine |
|---|---|---|
| Windows 11 | 39 / 39 pass | Windows PC (Windows Hello with a fingerprint reader): Hello prompt opened and cancelled, DPAPI storage; the read of a gated value was cancelled, not confirmed |
| macOS | 39 / 39 pass | Mac mini (no Touch ID): biometrics report `HardwareUnavailable`; the password prompt opened and cancelled; storage in the login keychain (IDE runner, no entitlement) |
| HTML5 | 12 / 12 pass | headless Edge on the laptop: everything `Unsupported`, the WebAuthn platform authenticator seen (`platform_code` 1) |
| iPhone 13 (iOS 27) | 39 / 39 (2026-12-13, prompts cancelled by the app); 2026-12-22 with a person: 41 / 43, the 2 failures were the test's wrong expectation (see below) | no Face ID face set up: the person typed the passcode twice (an authentication and a read of a `BiometryOrDeviceCredential` value) and pressed Cancel; all three answers came back right |
| Pixel 9 | 46 / 46 with a person | the person used their fingerprint twice (an authentication and a read of a `Biometry` value), the PIN twice (an authentication and a read of a `BiometryOrDeviceCredential` value) and pressed Cancel once |
| Android 15 | 38 / 38 with no screen lock, 43 / 43 with a PIN, 58 / 58 with a PIN and a fingerprint | emulator on the Mac mini, with a PIN and simulated fingerprints |
| Linux | 38 / 38 pass, and 15 / 15 checks of locked / missing keyrings | Ubuntu 24.04 desktop (library built on 22.04) |

Real answers: on the Pixel 9 and the iPhone 13 by a person (config `AutotestPerson`: each prompt says what to do), and
on the Android emulator by `bm_emu.sh` (also wrong fingers, lockout, going back and `KeyInvalidated` after enrolling a
finger). The iPhone run expected `method` DeviceCredential after the passcode; iOS reports `Unknown` (Apple does not say
which way was used), so the test now expects `Unknown` on Apple; it was not run again. Not tested: real Face ID or Touch
ID, a successful match on Windows or macOS, Android 9-14, KWallet.

## By hand on a device

1. Build and install the demo. Open **Info**: check the types and status.
2. **Authenticate**: try biometrics only, then with "PIN / passcode" allowed. Cancel once, fail a few times (wrong
   finger) to see `Lockout`.
3. **Storage**: set a value with `Biometry`, read it back (prompt), restart the game and read it again.
4. Enrol a new fingerprint in the system settings, read the `Biometry` value again: `KeyInvalidated` (Android, iOS).
   A `BiometryOrDeviceCredential` value still reads.
5. **Tests**: run the self-test.

## Simulated matches

### iOS Simulator (Face ID / Touch ID): not run yet

Needs a simulator runtime that GameMaker's runner starts on (iOS 18 or older for runtime 2024.14).

1. Features > Face ID > **Enrolled** (or `xcrun simctl spawn <udid> notifyutil -s com.apple.BiometricKit.enrollmentChanged 1 && xcrun simctl spawn <udid> notifyutil -p com.apple.BiometricKit.enrollmentChanged`).
2. Start a prompt in the demo, then Features > Face ID > **Matching Face** (`notifyutil -p com.apple.BiometricKit_Sim.fingerTouch.match`
   / `.pearl.match`) or **Non-matching Face** (`...nomatch`).

### Android emulator (fingerprint and PIN)

Build with `tools\android\build_android.ps1 -Config AutotestMatch`: the self-test then also runs checks that need an answer
and logs `WAIT finger`, `WAIT pin`... On the Mac mini, `bash tools/android/bm_emu.sh <apk> none pin finger` runs it in three
states (no screen lock; a PIN; a PIN and a fingerprint), answers with `adb emu finger touch` and key presses, enrols a second
finger half way, and removes the fingerprints, the PIN and the app at the end. It holds the emulator's lock meanwhile.

### Linux keyrings

`tools/linux/bm_test_keyring.sh <command>` runs a command with its own unlocked keyring in a private D-Bus session (the
self-test needs it on a desktop without a keyring). `tools/linux/bm_keyring_states.sh` checks the storage code with a locked
keyring and with none; a keyring dialog shows for a few seconds.
