package ${YYAndroidPackageName};

import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.records.*;

import android.app.Activity;
import android.app.KeyguardManager;
import android.content.Context;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.hardware.biometrics.BiometricManager;
import android.hardware.biometrics.BiometricPrompt;
import android.hardware.fingerprint.FingerprintManager;
import android.os.Build;
import android.os.CancellationSignal;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyPermanentlyInvalidatedException;
import android.security.keystore.KeyProperties;
import android.util.Base64;
import android.util.Log;

import java.nio.charset.StandardCharsets;
import java.security.KeyFactory;
import java.security.KeyPairGenerator;
import java.security.KeyStore;
import java.security.MessageDigest;
import java.security.PrivateKey;
import java.security.PublicKey;
import java.security.UnrecoverableKeyException;
import java.security.spec.MGF1ParameterSpec;
import java.security.spec.X509EncodedKeySpec;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Optional;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.OAEPParameterSpec;
import javax.crypto.spec.PSource;
import javax.crypto.spec.SecretKeySpec;

/**
 * GMBiometrics for Android.
 *
 * Authentication: android.hardware.biometrics.BiometricPrompt (Android 9+, API 28). Strong / weak classes and the
 * device credential (PIN, pattern, password) as an alternative need Android 11 (API 30); Android 10 offers the
 * device credential without a class choice; Android 9 biometrics only. Before Android 9 authentication is Unsupported.
 *
 * Storage (Android 6+): one SharedPreferences file per service. Every value is encrypted (AES-256-GCM, the service
 * and key as AAD):
 *  - access None: with an AES key kept in the Android Keystore (no user check);
 *  - access Biometry / BiometryOrDeviceCredential: with a fresh AES key per value, wrapped with the public half of an
 *    RSA key pair in the Android Keystore whose private half needs the user once per use
 *    (setUserAuthenticationRequired). Writing needs no prompt; reading unwraps the key through BiometricPrompt's
 *    CryptoObject, so only a match inside the secure hardware opens the value. Biometry keys are invalidated when a
 *    new biometric is enrolled: those values come back as KeyInvalidated and are deleted. On Android 9-10 a
 *    BiometryOrDeviceCredential value opens with biometrics only (CryptoObject + device credential needs Android 11).
 *
 * Mirrors the native core (src/native/bm_core.cpp): one prompt at a time, every callback exactly once (GMFunction.call
 * queues it for the game thread), the same errors and messages.
 */
public class GMBiometrics extends GMBiometricsInternal {
    private static final String TAG = "GMBiometrics";
    private static final String VERSION = "1.0.0";

    // BiometricsError
    private static final int OK = 0, UNSUPPORTED = -1, INVALID_ARGUMENT = -2, BUSY = -3, NO_HARDWARE = -4, HW_UNAVAILABLE = -5,
            NOT_ENROLLED = -6, NO_DEVICE_CREDENTIAL = -7, LOCKOUT = -8, LOCKOUT_PERMANENT = -9, USER_CANCEL = -10,
            SYSTEM_CANCEL = -11, APP_CANCEL = -12, USER_FALLBACK = -13, AUTH_FAILED = -14, TIMEOUT = -15, NOT_FOUND = -16,
            KEY_INVALIDATED = -17, STORAGE_ERROR = -18, SECURITY_UPDATE_REQUIRED = -19, NOT_INTERACTIVE = -20,
            VALUE_TOO_LARGE = -21, UNKNOWN = -99;
    // BiometricsType, BiometricsMethod, BiometricsAccess, BiometricsStrength
    private static final int TYPE_FINGERPRINT = 1, TYPE_FACE = 2, TYPE_IRIS = 4;
    private static final int METHOD_NONE = 0, METHOD_BIOMETRIC = 1, METHOD_CREDENTIAL = 2, METHOD_UNKNOWN = 3;
    private static final int ACCESS_NONE = 0, ACCESS_BIOMETRY = 1, ACCESS_ANY = 2;
    private static final int STRENGTH_STRONG = 0, STRENGTH_WEAK = 1;

    private static final int MAX_KEY_BYTES = 120, MAX_SERVICE_BYTES = 100, MAX_VALUE_BYTES = 1024 * 1024;

    private static final String KEYSTORE = "AndroidKeyStore";
    private static final String ALIAS_AES = "gmbiometrics.aes.v1";
    private static final String ALIAS_RSA_BIO = "gmbiometrics.rsa.biometry.v1";
    private static final String ALIAS_RSA_ANY = "gmbiometrics.rsa.any.v1";
    private static final String RSA_MODE = "RSA/ECB/OAEPWithSHA-256AndMGF1Padding";
    private static final OAEPParameterSpec OAEP = new OAEPParameterSpec("SHA-256", "MGF1", MGF1ParameterSpec.SHA1, PSource.PSpecified.DEFAULT);
    private static final String RECORD_V1 = "v1";

    private final Object lock = new Object();
    private int lastErrorCode = OK;
    private String lastError = "";
    private String service = "";

    // the prompt slot
    private boolean promptOpen = false;
    private boolean cancelRequested = false;
    private CancellationSignal cancelSignal = null;
    private volatile boolean shutDown = false;

    private final ExecutorService storage = Executors.newSingleThreadExecutor(r -> {
        Thread t = new Thread(r, "GMBiometrics-storage");
        t.setDaemon(true);
        return t;
    });

    // ---------------------------------------------------------------------------------------------------------------
    // Small helpers
    // ---------------------------------------------------------------------------------------------------------------

    private static Activity activity() { return RunnerActivity.CurrentActivity; }

    private static Context context() {
        Activity a = activity();
        return a != null ? a.getApplicationContext() : null;
    }

    private static String errorName(int e) {
        switch (e) {
            case OK: return "Ok";
            case UNSUPPORTED: return "Unsupported";
            case INVALID_ARGUMENT: return "InvalidArgument";
            case BUSY: return "Busy: another prompt is open";
            case NO_HARDWARE: return "NoHardware: no biometric sensor";
            case HW_UNAVAILABLE: return "HardwareUnavailable";
            case NOT_ENROLLED: return "NotEnrolled: no biometrics enrolled";
            case NO_DEVICE_CREDENTIAL: return "NoDeviceCredential: no PIN / passcode / password is set";
            case LOCKOUT: return "Lockout: too many attempts";
            case LOCKOUT_PERMANENT: return "LockoutPermanent: unlock with the device PIN / passcode";
            case USER_CANCEL: return "UserCancel";
            case SYSTEM_CANCEL: return "SystemCancel";
            case APP_CANCEL: return "AppCancel";
            case USER_FALLBACK: return "UserFallback";
            case AUTH_FAILED: return "AuthFailed: not recognised";
            case TIMEOUT: return "Timeout";
            case NOT_FOUND: return "NotFound";
            case KEY_INVALIDATED: return "KeyInvalidated: the biometrics changed; the value was deleted";
            case STORAGE_ERROR: return "StorageError";
            case SECURITY_UPDATE_REQUIRED: return "SecurityUpdateRequired";
            case NOT_INTERACTIVE: return "NotInteractive: no window to show the prompt in";
            case VALUE_TOO_LARGE: return "ValueTooLarge: the value is over 1 MiB";
            default: return "Unknown";
        }
    }

    private void setError(int code, String msg) {
        synchronized (lock) {
            lastErrorCode = code;
            lastError = code == OK ? "" : (msg == null || msg.isEmpty() ? errorName(code) : msg);
        }
    }

    private int fail(int code, String msg) {
        setError(code, msg);
        return code;
    }

    private static BiometricsAuthResult authResult(int error, String message, int method, int platformCode) {
        boolean ok = error == OK;
        return new BiometricsAuthResult(ok, error, message == null || message.isEmpty() ? errorName(error) : message,
                ok ? method : METHOD_NONE, platformCode);
    }

    private static BiometricsStorageResult storageResult(String op, String key, int error, String message, String value, int access,
                                                         int method, int platformCode) {
        boolean ok = error == OK;
        return new BiometricsStorageResult(ok, error, message == null || message.isEmpty() ? errorName(error) : message, op,
                key == null ? "" : key, ok && value != null ? value : "", access, ok ? method : METHOD_NONE, platformCode);
    }

    private static int utf8Length(String s) { return s.getBytes(StandardCharsets.UTF_8).length; }

    private static String checkKey(String key) {
        if (key == null || key.isEmpty()) return "the key is empty";
        if (utf8Length(key) > MAX_KEY_BYTES) return "the key is longer than 120 bytes (UTF-8)";
        if (key.indexOf('\0') >= 0) return "the key contains a NUL character";
        return null;
    }

    private String currentService() {
        synchronized (lock) {
            if (!service.isEmpty()) return service;
        }
        Context ctx = context();
        return ctx != null ? ctx.getPackageName() : "GMBiometrics";
    }

    /** SharedPreferences file name of a service: readable, but two services never share one */
    private static String prefsName(String service) {
        StringBuilder sb = new StringBuilder("gmbiometrics_");
        boolean changed = false;
        for (int i = 0; i < service.length(); i++) {
            char c = service.charAt(i);
            if ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '.' || c == '-' || c == '_') sb.append(c);
            else { sb.append('_'); changed = true; }
        }
        if (changed || sb.length() > 100) {
            if (sb.length() > 100) sb.setLength(100);
            int h = 0x811c9dc5;
            for (byte b : service.getBytes(StandardCharsets.UTF_8)) { h ^= (b & 0xff); h *= 16777619; }
            sb.append(String.format("_%08x", h));
        }
        return sb.toString();
    }

    private SharedPreferences prefs(String service) {
        Context ctx = context();
        return ctx == null ? null : ctx.getSharedPreferences(prefsName(service), Context.MODE_PRIVATE);
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Availability
    // ---------------------------------------------------------------------------------------------------------------

    private static class Avail {
        int error = UNKNOWN;
        int code = 0;
        String message = "";
    }

    private static boolean deviceSecure(Context ctx) {
        KeyguardManager km = (KeyguardManager) ctx.getSystemService(Context.KEYGUARD_SERVICE);
        return km != null && km.isDeviceSecure();
    }

    private static int sensorTypes(Context ctx) {
        PackageManager pm = ctx.getPackageManager();
        int t = 0;
        if (pm.hasSystemFeature(PackageManager.FEATURE_FINGERPRINT)) t |= TYPE_FINGERPRINT;
        if (Build.VERSION.SDK_INT >= 29) {
            if (pm.hasSystemFeature(PackageManager.FEATURE_FACE)) t |= TYPE_FACE;
            if (pm.hasSystemFeature(PackageManager.FEATURE_IRIS)) t |= TYPE_IRIS;
        }
        return t;
    }

    @SuppressWarnings("deprecation")
    private static Avail check(Context ctx, boolean allowDc, int strength) {
        Avail a = new Avail();
        if (Build.VERSION.SDK_INT < 28) { a.error = UNSUPPORTED; a.message = "biometric prompts need Android 9 (API 28)"; return a; }
        if (ctx == null) { a.error = NOT_INTERACTIVE; a.message = "no activity"; return a; }
        if (Build.VERSION.SDK_INT >= 30) {
            BiometricManager bm = ctx.getSystemService(BiometricManager.class);
            int auth = (strength == STRENGTH_WEAK ? BiometricManager.Authenticators.BIOMETRIC_WEAK : BiometricManager.Authenticators.BIOMETRIC_STRONG)
                    | (allowDc ? BiometricManager.Authenticators.DEVICE_CREDENTIAL : 0);
            a.code = bm == null ? -1 : bm.canAuthenticate(auth);
        } else if (Build.VERSION.SDK_INT == 29) {
            BiometricManager bm = ctx.getSystemService(BiometricManager.class);
            a.code = bm == null ? -1 : bm.canAuthenticate();
            if (allowDc && a.code != BiometricManager.BIOMETRIC_SUCCESS && deviceSecure(ctx)) a.code = BiometricManager.BIOMETRIC_SUCCESS;
        } else {
            // Android 9: only fingerprints can be checked
            FingerprintManager fm = ctx.getSystemService(FingerprintManager.class);
            if (fm == null || !fm.isHardwareDetected()) a.code = 12;
            else if (!fm.hasEnrolledFingerprints()) a.code = 11;
            else a.code = 0;
        }
        switch (a.code) {
            case 0: a.error = OK; break;
            case 1: a.error = HW_UNAVAILABLE; a.message = "the biometric sensor is unavailable"; break;
            case 11:
                if (allowDc && !deviceSecure(ctx)) { a.error = NO_DEVICE_CREDENTIAL; a.message = errorName(NO_DEVICE_CREDENTIAL); }
                else { a.error = NOT_ENROLLED; a.message = errorName(NOT_ENROLLED); }
                break;
            case 12: a.error = NO_HARDWARE; a.message = errorName(NO_HARDWARE); break;
            case 15: a.error = SECURITY_UPDATE_REQUIRED; a.message = "a security update is required for the biometric sensor"; break;
            case -2: a.error = UNSUPPORTED; a.message = "this combination is not supported on this device"; break;
            default: a.error = UNKNOWN; a.message = "BiometricManager status " + a.code; break;
        }
        return a;
    }

    @Override
    public BiometricsInfo biometrics_get_info() {
        Context ctx = context();
        boolean supported = Build.VERSION.SDK_INT >= 28;
        Avail strong = check(ctx, false, STRENGTH_STRONG);
        Avail weak = Build.VERSION.SDK_INT >= 30 ? check(ctx, false, STRENGTH_WEAK) : strong;
        int types = ctx != null ? sensorTypes(ctx) : 0;
        boolean secure = ctx != null && deviceSecure(ctx);
        boolean enrolled = strong.error == OK || weak.error == OK || strong.error == LOCKOUT || strong.error == LOCKOUT_PERMANENT;
        String backend = supported ? "BiometricPrompt + Android Keystore" : "Android Keystore (no biometric prompt before Android 9)";
        setError(OK, "");
        return new BiometricsInfo(supported, strong.error == OK, strong.error, types, enrolled, secure, strong.error == OK,
                weak.error == OK, Build.VERSION.SDK_INT >= 23 && ctx != null, Build.VERSION.SDK_INT >= 28, backend, strong.code);
    }

    @Override
    public int biometrics_can_authenticate(boolean allow_device_credential, int strength) {
        if (strength != STRENGTH_STRONG && strength != STRENGTH_WEAK)
            return fail(INVALID_ARGUMENT, "strength must be BiometricsStrength.Strong or BiometricsStrength.Weak");
        Avail a = check(context(), allow_device_credential, strength);
        setError(a.error, a.message);
        return a.error;
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Prompt
    // ---------------------------------------------------------------------------------------------------------------

    private static class Req {
        String reason = "Confirm it's you", title = "", subtitle = "", cancelText = "Cancel", fallbackText = null;
        boolean allowDc = false, confirm = true;
        int strength = STRENGTH_STRONG;
        String error = null;
    }

    private static Req resolve(Optional<BiometricsAuthOptions> options) {
        Req r = new Req();
        if (options != null && options.isPresent()) {
            BiometricsAuthOptions o = options.get();
            if (o.reason().isPresent() && !o.reason().get().isEmpty()) r.reason = o.reason().get();
            if (o.title().isPresent() && !o.title().get().isEmpty()) r.title = o.title().get();
            if (o.subtitle().isPresent()) r.subtitle = o.subtitle().get();
            if (o.cancel_text().isPresent() && !o.cancel_text().get().isEmpty()) r.cancelText = o.cancel_text().get();
            if (o.fallback_text().isPresent()) r.fallbackText = o.fallback_text().get();
            if (o.allow_device_credential().isPresent()) r.allowDc = o.allow_device_credential().get();
            if (o.confirmation_required().isPresent()) r.confirm = o.confirmation_required().get();
            if (o.strength().isPresent()) {
                r.strength = o.strength().get();
                if (r.strength != STRENGTH_STRONG && r.strength != STRENGTH_WEAK)
                    r.error = "options.strength must be BiometricsStrength.Strong or BiometricsStrength.Weak";
            }
        }
        if (r.title.isEmpty()) r.title = r.reason;
        return r;
    }

    private interface Done {
        void done(int error, String message, int method, int platformCode, BiometricPrompt.CryptoObject crypto);
    }

    private boolean promptBegin() {
        synchronized (lock) {
            if (promptOpen) return false;
            promptOpen = true;
            cancelRequested = false;
            cancelSignal = null;
            return true;
        }
    }

    private void promptEnd() {
        synchronized (lock) {
            promptOpen = false;
            cancelSignal = null;
        }
    }

    private static int mapPromptError(int code) {
        switch (code) {
            case 1: return HW_UNAVAILABLE;            // BIOMETRIC_ERROR_HW_UNAVAILABLE
            case 2: return AUTH_FAILED;               // UNABLE_TO_PROCESS
            case 3: return TIMEOUT;
            case 4: return UNKNOWN;                   // NO_SPACE
            case 5: return SYSTEM_CANCEL;             // CANCELED
            case 7: return LOCKOUT;
            case 8: return UNKNOWN;                   // VENDOR
            case 9: return LOCKOUT_PERMANENT;
            case 10: return USER_CANCEL;
            case 11: return NOT_ENROLLED;             // NO_BIOMETRICS
            case 12: return NO_HARDWARE;              // HW_NOT_PRESENT
            case 13: return USER_CANCEL;              // NEGATIVE_BUTTON
            case 14: return NO_DEVICE_CREDENTIAL;
            case 15: return SECURITY_UPDATE_REQUIRED;
            default: return UNKNOWN;
        }
    }

    /**
     * Shows BiometricPrompt on the UI thread (the prompt slot is already taken). done is called exactly once, on the
     * UI thread, after the slot was released. crypto: null, or a CryptoObject to unlock (storage).
     */
    @SuppressWarnings("deprecation")
    private void showPrompt(final Req req, final BiometricPrompt.CryptoObject crypto, final Done done) {
        final Activity act = activity();
        if (act == null) {
            promptEnd();
            done.done(NOT_INTERACTIVE, "no activity to show the prompt in", METHOD_NONE, 0, null);
            return;
        }
        final boolean[] finished = {false};
        final Done once = (e, m, method, pc, co) -> {
            synchronized (finished) {
                if (finished[0]) return;
                finished[0] = true;
            }
            boolean byApp;
            synchronized (lock) { byApp = cancelRequested; }
            if (e != OK && byApp && (e == USER_CANCEL || e == SYSTEM_CANCEL || e == UNKNOWN)) {
                e = APP_CANCEL;
                m = "cancelled by biometrics_cancel()";
            }
            promptEnd();
            done.done(e, m, method, pc, co);
        };
        act.runOnUiThread(() -> {
            try {
                boolean allowDc = req.allowDc && (crypto == null || Build.VERSION.SDK_INT >= 30);
                BiometricPrompt.Builder b = new BiometricPrompt.Builder(act).setTitle(req.title).setDescription(req.reason);
                if (!req.subtitle.isEmpty()) b.setSubtitle(req.subtitle);
                if (Build.VERSION.SDK_INT >= 29) b.setConfirmationRequired(req.confirm);
                if (Build.VERSION.SDK_INT >= 30) {
                    int auth = (req.strength == STRENGTH_WEAK && crypto == null ? BiometricManager.Authenticators.BIOMETRIC_WEAK
                            : BiometricManager.Authenticators.BIOMETRIC_STRONG) | (allowDc ? BiometricManager.Authenticators.DEVICE_CREDENTIAL : 0);
                    b.setAllowedAuthenticators(auth);
                } else if (Build.VERSION.SDK_INT == 29 && allowDc) {
                    b.setDeviceCredentialAllowed(true);
                }
                if (!allowDc) {
                    final boolean fallback = req.fallbackText != null && !req.fallbackText.isEmpty();
                    b.setNegativeButton(fallback ? req.fallbackText : req.cancelText, act.getMainExecutor(), (dialog, which) ->
                            once.done(fallback ? USER_FALLBACK : USER_CANCEL, fallback ? "the user chose the fallback" : "the user cancelled",
                                    METHOD_NONE, 13, null));
                }
                BiometricPrompt prompt = b.build();
                CancellationSignal signal = new CancellationSignal();
                boolean cancelNow;
                synchronized (lock) {
                    cancelSignal = signal;
                    cancelNow = cancelRequested;
                }
                BiometricPrompt.AuthenticationCallback cb = new BiometricPrompt.AuthenticationCallback() {
                    @Override
                    public void onAuthenticationError(int errorCode, CharSequence errString) {
                        once.done(mapPromptError(errorCode), errString != null ? errString.toString() : "", METHOD_NONE, errorCode, null);
                    }

                    @Override
                    public void onAuthenticationSucceeded(BiometricPrompt.AuthenticationResult result) {
                        int method = req.allowDc ? METHOD_UNKNOWN : METHOD_BIOMETRIC;
                        if (Build.VERSION.SDK_INT >= 30) {
                            int t = result.getAuthenticationType();
                            method = t == BiometricPrompt.AUTHENTICATION_RESULT_TYPE_DEVICE_CREDENTIAL ? METHOD_CREDENTIAL
                                    : t == BiometricPrompt.AUTHENTICATION_RESULT_TYPE_BIOMETRIC ? METHOD_BIOMETRIC : METHOD_UNKNOWN;
                        }
                        once.done(OK, "authenticated", method, 0, result.getCryptoObject());
                    }
                    // onAuthenticationFailed: one attempt was not recognised; the prompt stays open
                };
                if (crypto != null) prompt.authenticate(crypto, signal, act.getMainExecutor(), cb);
                else prompt.authenticate(signal, act.getMainExecutor(), cb);
                if (cancelNow) signal.cancel();
            } catch (Exception ex) {
                Log.w(TAG, "BiometricPrompt failed", ex);
                once.done(UNKNOWN, "BiometricPrompt failed: " + ex, METHOD_NONE, 0, null);
            }
        });
    }

    @Override
    public int biometrics_authenticate(Optional<BiometricsAuthOptions> options, GMFunction callback) {
        if (callback == null) return fail(INVALID_ARGUMENT, "callback is not a function");
        if (shutDown) {
            callback.call(authResult(APP_CANCEL, "the extension was shut down", METHOD_NONE, 0));
            return fail(APP_CANCEL, "the extension was shut down");
        }
        Req req = resolve(options);
        if (req.error != null) {
            callback.call(authResult(INVALID_ARGUMENT, req.error, METHOD_NONE, 0));
            return fail(INVALID_ARGUMENT, req.error);
        }
        if (biometrics_is_busy()) { // before the hardware: the open prompt is the reason, whatever kind this one is
            callback.call(authResult(BUSY, "another prompt is open", METHOD_NONE, 0));
            return fail(BUSY, "another prompt is open");
        }
        Avail a = check(context(), req.allowDc, req.strength);
        if (a.error != OK) {
            callback.call(authResult(a.error, a.message, METHOD_NONE, a.code));
            return fail(a.error, a.message);
        }
        if (!promptBegin()) {
            callback.call(authResult(BUSY, "another prompt is open", METHOD_NONE, 0));
            return fail(BUSY, "another prompt is open");
        }
        showPrompt(req, null, (e, m, method, pc, co) -> callback.call(authResult(e, m, method, pc)));
        setError(OK, "");
        return OK;
    }

    @Override
    public int biometrics_cancel() {
        CancellationSignal s;
        synchronized (lock) {
            if (!promptOpen) {
                lastErrorCode = NOT_FOUND;
                lastError = "no prompt is open";
                return NOT_FOUND;
            }
            cancelRequested = true;
            s = cancelSignal;
        }
        if (s != null) {
            try { s.cancel(); } catch (Exception ignored) { }
        }
        setError(OK, "");
        return OK;
    }

    @Override
    public boolean biometrics_is_busy() {
        synchronized (lock) { return promptOpen; }
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Keystore
    // ---------------------------------------------------------------------------------------------------------------

    private static KeyStore keyStore() throws Exception {
        KeyStore ks = KeyStore.getInstance(KEYSTORE);
        ks.load(null);
        return ks;
    }

    private static SecretKey aesKey() throws Exception {
        KeyStore ks = keyStore();
        if (ks.containsAlias(ALIAS_AES)) return (SecretKey) ks.getKey(ALIAS_AES, null);
        KeyGenerator kg = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, KEYSTORE);
        kg.init(new KeyGenParameterSpec.Builder(ALIAS_AES, KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256).build());
        return kg.generateKey();
    }

    /** Whether the PIN / pattern / password opens a value with this access (a keystore key accepts it from Android 11) */
    private static boolean credentialOpens(int access) { return access == ACCESS_ANY && Build.VERSION.SDK_INT >= 30; }

    /** Names a key pair: a value records the one that wrapped it, so a value of a replaced key is recognised */
    private static String keyId(PublicKey pk) throws Exception {
        return b64(Arrays.copyOf(MessageDigest.getInstance("SHA-256").digest(pk.getEncoded()), 9));
    }

    private static PublicKey rsaPublicKey(int access) throws Exception {
        String alias = access == ACCESS_BIOMETRY ? ALIAS_RSA_BIO : ALIAS_RSA_ANY;
        KeyStore ks = keyStore();
        if (ks.containsAlias(alias)) {
            // a key invalidated by a new enrolment still encrypts, but nothing could ever read the value
            try {
                Cipher.getInstance(RSA_MODE).init(Cipher.DECRYPT_MODE, rsaPrivateKey(access), OAEP);
            } catch (KeyPermanentlyInvalidatedException | UnrecoverableKeyException ex) {
                ks.deleteEntry(alias);
            }
        }
        if (!ks.containsAlias(alias)) {
            KeyGenParameterSpec.Builder b = new KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT)
                    .setKeySize(2048).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_RSA_OAEP)
                    .setDigests(KeyProperties.DIGEST_SHA256, KeyProperties.DIGEST_SHA1).setUserAuthenticationRequired(true);
            if (Build.VERSION.SDK_INT >= 24) b.setInvalidatedByBiometricEnrollment(access == ACCESS_BIOMETRY);
            if (Build.VERSION.SDK_INT >= 30)
                b.setUserAuthenticationParameters(0, KeyProperties.AUTH_BIOMETRIC_STRONG | (access == ACCESS_ANY ? KeyProperties.AUTH_DEVICE_CREDENTIAL : 0));
            KeyPairGenerator g = KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_RSA, KEYSTORE);
            g.initialize(b.build());
            g.generateKeyPair();
        }
        PublicKey pk = ks.getCertificate(alias).getPublicKey();
        // A copy outside the keystore: encrypting with the public key must not ask for the user
        return KeyFactory.getInstance(pk.getAlgorithm()).generatePublic(new X509EncodedKeySpec(pk.getEncoded()));
    }

    private static PrivateKey rsaPrivateKey(int access) throws Exception {
        return (PrivateKey) keyStore().getKey(access == ACCESS_BIOMETRY ? ALIAS_RSA_BIO : ALIAS_RSA_ANY, null);
    }

    private static void deleteRsaKey(int access) {
        try { keyStore().deleteEntry(access == ACCESS_BIOMETRY ? ALIAS_RSA_BIO : ALIAS_RSA_ANY); } catch (Exception ignored) { }
    }

    private static byte[] aad(String service, String key) {
        return ("GMBiometrics\n" + service + "\n" + key).getBytes(StandardCharsets.UTF_8);
    }

    private static String b64(byte[] b) { return Base64.encodeToString(b, Base64.NO_WRAP); }
    private static byte[] unb64(String s) { return Base64.decode(s, Base64.NO_WRAP); }

    /** Encrypts a value: "v1:<access>:<iv>:<ciphertext>[:<wrapped AES key>:<key id>]" */
    private static String seal(String service, String key, String value, int access) throws Exception {
        byte[] plain = value.getBytes(StandardCharsets.UTF_8);
        Cipher c = Cipher.getInstance("AES/GCM/NoPadding");
        String wrapped = null;
        if (access == ACCESS_NONE) {
            c.init(Cipher.ENCRYPT_MODE, aesKey());
        } else {
            KeyGenerator kg = KeyGenerator.getInstance("AES");
            kg.init(256);
            SecretKey k = kg.generateKey();
            c.init(Cipher.ENCRYPT_MODE, k);
            Cipher rsa = Cipher.getInstance(RSA_MODE);
            PublicKey pk = rsaPublicKey(access);
            rsa.init(Cipher.ENCRYPT_MODE, pk, OAEP);
            wrapped = b64(rsa.doFinal(k.getEncoded())) + ":" + keyId(pk);
        }
        c.updateAAD(aad(service, key));
        byte[] ct = c.doFinal(plain);
        Arrays.fill(plain, (byte) 0);
        return RECORD_V1 + ":" + access + ":" + b64(c.getIV()) + ":" + b64(ct) + (wrapped != null ? ":" + wrapped : "");
    }

    private static String open(String service, String key, String[] rec, SecretKey k) throws Exception {
        Cipher c = Cipher.getInstance("AES/GCM/NoPadding");
        c.init(Cipher.DECRYPT_MODE, k, new GCMParameterSpec(128, unb64(rec[2])));
        c.updateAAD(aad(service, key));
        byte[] plain = c.doFinal(unb64(rec[3]));
        String v = new String(plain, StandardCharsets.UTF_8);
        Arrays.fill(plain, (byte) 0);
        return v;
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Storage
    // ---------------------------------------------------------------------------------------------------------------

    @Override
    public int biometrics_storage_set(String key, String value, int access, GMFunction callback) {
        if (callback == null) return fail(INVALID_ARGUMENT, "callback is not a function");
        String err = null;
        int code = OK;
        if (shutDown) { code = APP_CANCEL; err = "the extension was shut down"; }
        else if (Build.VERSION.SDK_INT < 23 || context() == null) { code = UNSUPPORTED; err = "secure storage is not available on this platform"; }
        else if ((err = checkKey(key)) != null) code = INVALID_ARGUMENT;
        else if (value == null) { code = INVALID_ARGUMENT; err = "the value is not a string"; }
        else if (utf8Length(value) > MAX_VALUE_BYTES) { code = VALUE_TOO_LARGE; err = "the value is over 1 MiB (UTF-8)"; }
        else if (value.indexOf('\0') >= 0) { code = INVALID_ARGUMENT; err = "the value contains a NUL character"; }
        else if (access != ACCESS_NONE && access != ACCESS_BIOMETRY && access != ACCESS_ANY) { code = INVALID_ARGUMENT; err = "access must be a BiometricsAccess value"; }
        else if (access != ACCESS_NONE) {
            Avail a = check(context(), credentialOpens(access), STRENGTH_STRONG);
            if (a.error != OK) { code = a.error; err = a.message; }
        }
        if (code != OK) {
            callback.call(storageResult("set", key, code, err, null, access, METHOD_NONE, 0));
            return fail(code, err);
        }
        final String svc = currentService();
        storage.execute(() -> {
            int e = OK;
            String msg = "stored";
            try {
                SharedPreferences p = prefs(svc);
                if (p == null) { e = NOT_INTERACTIVE; msg = "no activity"; }
                else if (!p.edit().putString(key, seal(svc, key, value, access)).commit()) { e = STORAGE_ERROR; msg = "SharedPreferences commit failed"; }
            } catch (Exception ex) {
                Log.w(TAG, "storage_set failed", ex);
                e = STORAGE_ERROR;
                msg = "Keystore: " + ex;
            }
            callback.call(storageResult("set", key, e, msg, null, access, METHOD_NONE, 0));
        });
        setError(OK, "");
        return OK;
    }

    @Override
    public int biometrics_storage_get(String key, Optional<BiometricsAuthOptions> options, GMFunction callback) {
        if (callback == null) return fail(INVALID_ARGUMENT, "callback is not a function");
        String err = null;
        int code = OK;
        final Req req = resolve(options);
        if (shutDown) { code = APP_CANCEL; err = "the extension was shut down"; }
        else if (Build.VERSION.SDK_INT < 23 || context() == null) { code = UNSUPPORTED; err = "secure storage is not available on this platform"; }
        else if ((err = checkKey(key)) != null) code = INVALID_ARGUMENT;
        else if (req.error != null) { code = INVALID_ARGUMENT; err = req.error; }
        if (code != OK) {
            callback.call(storageResult("get", key, code, err, null, -1, METHOD_NONE, 0));
            return fail(code, err);
        }
        final String svc = currentService();
        storage.execute(() -> readValue(svc, key, req, callback));
        setError(OK, "");
        return OK;
    }

    /** On the storage thread */
    private void readValue(final String svc, final String key, final Req req, final GMFunction callback) {
        final SharedPreferences p = prefs(svc);
        String rec = p != null ? p.getString(key, null) : null;
        if (rec == null) {
            callback.call(storageResult("get", key, NOT_FOUND, "no value under this key", null, -1, METHOD_NONE, 0));
            return;
        }
        final String[] parts = rec.split(":");
        int access = -1;
        try { if (parts.length > 1) access = Integer.parseInt(parts[1]); } catch (Exception ignored) { }
        if (parts.length < 4 || !RECORD_V1.equals(parts[0]) || access < 0 || access > ACCESS_ANY || (access != ACCESS_NONE && parts.length < 6)) {
            callback.call(storageResult("get", key, STORAGE_ERROR, "the stored record is damaged", null, -1, METHOD_NONE, 0));
            return;
        }
        final int acc = access;
        if (acc == ACCESS_NONE) {
            try {
                callback.call(storageResult("get", key, OK, "read", open(svc, key, parts, aesKey()), acc, METHOD_NONE, 0));
            } catch (Exception ex) {
                callback.call(storageResult("get", key, STORAGE_ERROR, "Keystore: " + ex, null, acc, METHOD_NONE, 0));
            }
            return;
        }
        // protected: unwrap the value's AES key with the RSA private key, through BiometricPrompt
        Cipher rsa;
        try {
            rsa = Cipher.getInstance(RSA_MODE);
            PrivateKey pk = rsaPrivateKey(acc);
            if (pk == null) throw new KeyPermanentlyInvalidatedException("the key is gone");
            if (!keyId(keyStore().getCertificate(acc == ACCESS_BIOMETRY ? ALIAS_RSA_BIO : ALIAS_RSA_ANY).getPublicKey()).equals(parts[5])) {
                // the key was replaced after this value was stored: only this value is lost
                p.edit().remove(key).commit();
                callback.call(storageResult("get", key, KEY_INVALIDATED, errorName(KEY_INVALIDATED), null, acc, METHOD_NONE, 0));
                return;
            }
            rsa.init(Cipher.DECRYPT_MODE, pk, OAEP);
        } catch (KeyPermanentlyInvalidatedException | UnrecoverableKeyException ex) {
            p.edit().remove(key).commit();
            deleteRsaKey(acc);
            callback.call(storageResult("get", key, KEY_INVALIDATED, errorName(KEY_INVALIDATED), null, acc, METHOD_NONE, 0));
            return;
        } catch (Exception ex) {
            callback.call(storageResult("get", key, STORAGE_ERROR, "Keystore: " + ex, null, acc, METHOD_NONE, 0));
            return;
        }
        Avail a = check(context(), credentialOpens(acc), STRENGTH_STRONG);
        if (a.error != OK && a.error != LOCKOUT) {
            callback.call(storageResult("get", key, a.error, a.message, null, acc, METHOD_NONE, a.code));
            return;
        }
        if (!promptBegin()) {
            callback.call(storageResult("get", key, BUSY, "another prompt is open", null, acc, METHOD_NONE, 0));
            return;
        }
        req.allowDc = credentialOpens(acc);
        req.strength = STRENGTH_STRONG;
        showPrompt(req, new BiometricPrompt.CryptoObject(rsa), (e, m, method, pc, co) -> {
            if (e != OK) {
                callback.call(storageResult("get", key, e, m, null, acc, METHOD_NONE, pc));
                return;
            }
            storage.execute(() -> {
                try {
                    Cipher unlocked = co != null ? co.getCipher() : null;
                    if (unlocked == null) throw new IllegalStateException("no cipher after authentication");
                    byte[] k = unlocked.doFinal(unb64(parts[4]));
                    String v = open(svc, key, parts, new SecretKeySpec(k, "AES"));
                    Arrays.fill(k, (byte) 0);
                    callback.call(storageResult("get", key, OK, "read", v, acc, method, 0));
                } catch (Exception ex) {
                    callback.call(storageResult("get", key, STORAGE_ERROR, "cannot open the value: " + ex, null, acc, METHOD_NONE, 0));
                }
            });
        });
    }

    private SharedPreferences storagePrefsOrFail() {
        if (Build.VERSION.SDK_INT < 23) { fail(UNSUPPORTED, "secure storage is not available on this platform"); return null; }
        SharedPreferences p = prefs(currentService());
        if (p == null) fail(NOT_INTERACTIVE, "no activity");
        return p;
    }

    @Override
    public boolean biometrics_storage_exists(String key) {
        SharedPreferences p = storagePrefsOrFail();
        if (p == null) return false;
        String e = checkKey(key);
        if (e != null) { fail(INVALID_ARGUMENT, e); return false; }
        setError(OK, "");
        return p.contains(key);
    }

    @Override
    public int biometrics_storage_delete(String key) {
        SharedPreferences p = storagePrefsOrFail();
        if (p == null) return biometrics_get_last_error_code();
        String e = checkKey(key);
        if (e != null) return fail(INVALID_ARGUMENT, e);
        if (!p.contains(key)) return fail(NOT_FOUND, "no value under this key");
        if (!p.edit().remove(key).commit()) return fail(STORAGE_ERROR, "SharedPreferences commit failed");
        setError(OK, "");
        return OK;
    }

    @Override
    public int biometrics_storage_clear() {
        SharedPreferences p = storagePrefsOrFail();
        if (p == null) return biometrics_get_last_error_code();
        if (!p.edit().clear().commit()) return fail(STORAGE_ERROR, "SharedPreferences commit failed");
        setError(OK, "");
        return OK;
    }

    @Override
    public List<String> biometrics_storage_keys() {
        SharedPreferences p = storagePrefsOrFail();
        if (p == null) return new ArrayList<>();
        List<String> keys = new ArrayList<>(p.getAll().keySet());
        Collections.sort(keys);
        setError(OK, "");
        return keys;
    }

    @Override
    public int biometrics_set_service(String s) {
        if (s == null) s = "";
        if (utf8Length(s) > MAX_SERVICE_BYTES) return fail(INVALID_ARGUMENT, "the service name is longer than 100 bytes");
        if (s.indexOf('\0') >= 0) return fail(INVALID_ARGUMENT, "the service name contains a NUL character");
        synchronized (lock) { service = s; }
        setError(OK, "");
        return OK;
    }

    @Override
    public String biometrics_get_service() { return currentService(); }

    @Override
    public int biometrics_get_last_error_code() {
        synchronized (lock) { return lastErrorCode; }
    }

    @Override
    public String biometrics_get_last_error() {
        synchronized (lock) { return lastError; }
    }

    @Override
    public String biometrics_get_version() { return VERSION; }

    @Override
    public void biometrics_shutdown() {
        if (shutDown) return;
        shutDown = true;
        biometrics_cancel();
        storage.shutdown();
    }
}
