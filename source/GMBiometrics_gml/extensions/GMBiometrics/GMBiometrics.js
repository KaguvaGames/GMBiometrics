// GMBiometrics for HTML5 (hand written; extgen makes no web code).
//
// A web page can't show the device's biometric prompt for its own use, and can't keep a secret the page's own
// scripts (or the player) can't read: WebAuthn signs challenges for a server, and creating a passkey just to get a
// "confirm it's you" prompt would leave a stray passkey in the player's password manager. So on HTML5:
//   - biometrics_get_info() says whether the browser has a user-verifying platform authenticator (Windows Hello,
//     Touch ID, Android biometrics) through PublicKeyCredential.isUserVerifyingPlatformAuthenticatorAvailable(),
//     in BiometricsInfo.backend and platform_code (1 = yes, 0 = no, -1 = unknown / still asking); supported and
//     available stay false.
//   - biometrics_authenticate and biometrics_storage_set / _get answer Unsupported (callback included);
//     the other storage functions fail with Unsupported.
//
// The generated GML wrappers call the same __EXT_NATIVE__* functions as on native platforms, with the same buffer
// protocol (buffer_get_address() gives the buffer's ArrayBuffer on HTML5). Callbacks are queued as packets and handed
// over by __EXT_NATIVE__GMBiometrics_invocation_handler, which ExtensionCore polls every frame.
(function () {
    "use strict";

    var VERSION = "1.0.0";
    // codec ids: the order of the structs in spec.gmidl
    var CODEC_INFO = 0, CODEC_AUTH_RESULT = 2, CODEC_STORAGE_RESULT = 3;
    var GM_ARRAY = 254, GM_TYPED_STRUCT = 249;
    var OK = 0, UNSUPPORTED = -1, INVALID_ARGUMENT = -2, NOT_FOUND = -16;
    var MSG_AUTH = "HTML5: browsers have no biometric prompt for games (WebAuthn needs a server)";
    var MSG_STORAGE = "HTML5: a web page has no secure storage";

    var S = {
        uvpaa: -1,            // isUserVerifyingPlatformAuthenticatorAvailable: 1 / 0 / -1 unknown
        service: "",
        errCode: OK,
        errMsg: "",
        queue: []
    };

    // ---------------------------------------------------------------------------------------------------------------
    // Bytes (little endian, like every GameMaker buffer)
    // ---------------------------------------------------------------------------------------------------------------
    function Writer() { this.bytes = []; }
    Writer.prototype.u8 = function (v) { this.bytes.push(v & 255); return this; };
    Writer.prototype.u16 = function (v) { this.bytes.push(v & 255, (v >> 8) & 255); return this; };
    Writer.prototype.u32 = function (v) { this.bytes.push(v & 255, (v >>> 8) & 255, (v >>> 16) & 255, (v >>> 24) & 255); return this; };
    Writer.prototype.s32 = function (v) { return this.u32(v | 0); };
    Writer.prototype.bool = function (v) { return this.u8(v ? 1 : 0); };
    Writer.prototype.str = function (s) {
        var b = new TextEncoder().encode(String(s));
        this.u32(b.length);
        for (var i = 0; i < b.length; i++) this.bytes.push(b[i]);
        return this.u8(0);
    };
    Writer.prototype.raw = function (arr) { for (var i = 0; i < arr.length; i++) this.bytes.push(arr[i]); return this; };
    Writer.prototype.into = function (ab) {
        if (!(ab instanceof ArrayBuffer) || ab.byteLength < this.bytes.length) return false;
        new Uint8Array(ab).set(this.bytes, 0);
        return true;
    };

    // The callback handle is the last argument (u64) of every function that takes one
    function lastHandle(ab, len) {
        if (!(ab instanceof ArrayBuffer) || len < 8 || ab.byteLength < len) return null;
        return new Uint8Array(ab.slice(len - 8, len));
    }
    // A string argument at the start of the arguments (u32 length + bytes + NUL)
    function firstString(ab, len) {
        if (!(ab instanceof ArrayBuffer) || len < 4) return "";
        var n = new DataView(ab).getUint32(0, true);
        if (4 + n > len) return "";
        return new TextDecoder().decode(new Uint8Array(ab, 4, n));
    }

    function writeInfo(w, i) {
        w.bool(i.supported).bool(i.available).s32(i.status).s32(i.types).bool(i.enrolled).bool(i.device_credential)
            .bool(i.strong_available).bool(i.weak_available).bool(i.storage_supported).bool(i.storage_hardware_gated)
            .str(i.backend).s32(i.platform_code);
    }
    function writeAuthResult(w, r) { w.bool(r.success).s32(r.error).str(r.message).s32(r.method).s32(r.platform_code); }
    function writeStorageResult(w, r) {
        w.bool(r.success).s32(r.error).str(r.message).str(r.operation).str(r.key).str(r.value).s32(r.access).s32(r.method).s32(r.platform_code);
    }

    // One-shot callback: Execute with the struct, then Release the handle
    function callOnce(handle, codec, writeFn, value) {
        if (!handle) return;
        var w = new Writer();
        w.raw(handle).u8(1);                       // Execute
        w.u8(GM_ARRAY).u16(1);                     // one argument
        w.u8(GM_TYPED_STRUCT).u32(codec);
        writeFn(w, value);
        S.queue.push(w.bytes);
        var r = new Writer();
        r.raw(handle).u8(2);                       // Release
        S.queue.push(r.bytes);
    }

    function setError(code, msg) { S.errCode = code; S.errMsg = code === OK ? "" : msg; return code; }

    function info() {
        var backend = S.uvpaa === 1 ? "none (WebAuthn platform authenticator present)"
            : S.uvpaa === 0 ? "none (no WebAuthn platform authenticator)" : "none (WebAuthn: unknown)";
        return {
            supported: false, available: false, status: UNSUPPORTED, types: 0, enrolled: false, device_credential: false,
            strong_available: false, weak_available: false, storage_supported: false, storage_hardware_gated: false,
            backend: backend, platform_code: S.uvpaa
        };
    }

    function askPlatformAuthenticator() {
        try {
            var P = window.PublicKeyCredential;
            if (!P || typeof P.isUserVerifyingPlatformAuthenticatorAvailable !== "function") { S.uvpaa = 0; return; }
            P.isUserVerifyingPlatformAuthenticatorAvailable().then(function (yes) { S.uvpaa = yes ? 1 : 0; },
                function () { S.uvpaa = 0; });
        } catch (e) {
            S.uvpaa = 0;
        }
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Exports (the externalName of every function in GMBiometrics.yy)
    // ---------------------------------------------------------------------------------------------------------------
    var X = {};
    X.__EXT_NATIVE__biometrics_get_info = function (ab, len) {
        var w = new Writer();
        writeInfo(w, info());
        w.into(ab);
        setError(OK, "");
        return 0;
    };
    X.__EXT_NATIVE__biometrics_can_authenticate = function (allowDc, strength) {
        if (strength !== 0 && strength !== 1) return setError(INVALID_ARGUMENT, "strength must be BiometricsStrength.Strong or BiometricsStrength.Weak");
        return setError(UNSUPPORTED, MSG_AUTH);
    };
    X.__EXT_NATIVE__biometrics_authenticate = function (ab, len) {
        callOnce(lastHandle(ab, len), CODEC_AUTH_RESULT, writeAuthResult,
            { success: false, error: UNSUPPORTED, message: MSG_AUTH, method: 0, platform_code: 0 });
        return setError(UNSUPPORTED, MSG_AUTH);
    };
    X.__EXT_NATIVE__biometrics_cancel = function () { return setError(NOT_FOUND, "no prompt is open"); };
    X.__EXT_NATIVE__biometrics_is_busy = function () { return 0; };

    function storageRefused(op, ab, len) {
        callOnce(lastHandle(ab, len), CODEC_STORAGE_RESULT, writeStorageResult,
            { success: false, error: UNSUPPORTED, message: MSG_STORAGE, operation: op, key: firstString(ab, len), value: "",
              access: -1, method: 0, platform_code: 0 });
        return setError(UNSUPPORTED, MSG_STORAGE);
    }
    X.__EXT_NATIVE__biometrics_storage_set = function (ab, len) { return storageRefused("set", ab, len); };
    X.__EXT_NATIVE__biometrics_storage_get = function (ab, len) { return storageRefused("get", ab, len); };
    X.__EXT_NATIVE__biometrics_storage_exists = function () { setError(UNSUPPORTED, MSG_STORAGE); return 0; };
    X.__EXT_NATIVE__biometrics_storage_delete = function () { return setError(UNSUPPORTED, MSG_STORAGE); };
    X.__EXT_NATIVE__biometrics_storage_clear = function () { return setError(UNSUPPORTED, MSG_STORAGE); };
    X.__EXT_NATIVE__biometrics_storage_keys = function (ab, len) {
        new Writer().u32(0).into(ab);
        setError(UNSUPPORTED, MSG_STORAGE);
        return 0;
    };
    X.__EXT_NATIVE__biometrics_set_service = function (s) {
        s = String(s);
        if (new TextEncoder().encode(s).length > 100) return setError(INVALID_ARGUMENT, "the service name is longer than 100 bytes");
        S.service = s;
        return setError(OK, "");
    };
    X.__EXT_NATIVE__biometrics_get_service = function () {
        return S.service !== "" ? S.service : ((window.location && window.location.hostname) || "GMBiometrics");
    };
    X.__EXT_NATIVE__biometrics_get_last_error_code = function () { return S.errCode; };
    X.__EXT_NATIVE__biometrics_get_last_error = function () { return S.errMsg; };
    X.__EXT_NATIVE__biometrics_get_version = function () { return VERSION; };
    X.__EXT_NATIVE__biometrics_shutdown = function () { return 0; };

    // ExtensionCore polls this every frame while callbacks are registered: write the queued packets as one array
    X.__EXT_NATIVE__GMBiometrics_invocation_handler = function (ab, len) {
        if (!S.queue.length) return 0;
        var w = new Writer();
        w.u8(GM_ARRAY).u16(S.queue.length);
        for (var i = 0; i < S.queue.length; i++) w.raw(S.queue[i]);
        if (!(ab instanceof ArrayBuffer) || ab.byteLength < w.bytes.length) return -w.bytes.length;
        w.into(ab);
        S.queue = [];
        return w.bytes.length;
    };

    askPlatformAuthenticator();

    for (var k in X) if (Object.prototype.hasOwnProperty.call(X, k)) window[k] = X[k];
})();
