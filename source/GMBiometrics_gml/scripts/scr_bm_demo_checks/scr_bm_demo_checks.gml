// GMBiometrics demo: the self-test. Every check is { name, run(ctx), check(ctx) }:
//   run starts it (and may already return { pass, detail } for a synchronous check),
//   check is called every frame until it returns { pass, detail } (undefined = still waiting).
// Callbacks store their result in ctx.results[$ name] through ctx.cb(name), which also counts the calls: a check
// waits 10 frames after the last callback, so a second call of the same callback is caught (exactly once).
//
// What it can check without a person at the device: the storage round trip, every argument error, the service
// namespaces, the "exactly once" rule, and, where no biometrics are set up, that every protected operation is
// refused with the same error biometrics_can_authenticate gives. Where a prompt can be shown (macOS login password,
// Windows Hello), it opens one, checks Busy and closes it with biometrics_cancel (AppCancel). Matching a real
// finger / face needs a person, or the iOS Simulator / Android emulator (see TESTING.md).

#macro BM_TEST_SERVICE "gmbm_autotest"
#macro BM_TEST_SERVICE2 "gmbm_autotest_other"

function BmCtx() constructor
{
    results = {};
    counts = {};
    frames = 0;
    last_arrival = 0;
    data = {};

    /// A callback that stores its argument in results[$ _name]
    static cb = function(_name)
    {
        var _me = self; // `self` inside a struct literal is not this struct
        return method({ c: _me, n: _name }, function(_r)
        {
            c.results[$ n] = _r;
            c.counts[$ n] = (c.counts[$ n] ?? 0) + 1;
            c.last_arrival = c.frames;
        });
    };

    /// true when every named callback came, and 10 frames passed after the last one
    static arrived = function(_names)
    {
        for (var _i = 0; _i < array_length(_names); _i++) if (!variable_struct_exists(results, _names[_i])) return false;
        return frames - last_arrival >= 10;
    };

    /// "" when each named callback came exactly once, else what is wrong
    static once = function(_names)
    {
        for (var _i = 0; _i < array_length(_names); _i++)
        {
            var _c = counts[$ _names[_i]] ?? 0;
            if (_c != 1) return $"callback '{_names[_i]}' called {_c} times";
        }
        return "";
    };
}

function bm_pass(_detail = "") { return { pass: true, detail: _detail }; }
function bm_fail(_detail) { return { pass: false, detail: _detail }; }
function bm_check(_cond, _detail) { return _cond ? bm_pass() : bm_fail(_detail); }

/// Storage result check: success / error / value as expected, callback exactly once
function bm_expect_storage(_ctx, _name, _error, _value = undefined, _access = undefined)
{
    var _r = _ctx.results[$ _name];
    var _o = _ctx.once([_name]);
    if (_o != "") return bm_fail(_o);
    if (!is_struct(_r)) return bm_fail("no result struct");
    if (_r.error != _error) return bm_fail($"{_name}: error {bm_error_name(_r.error)} ({_r.message}), expected {bm_error_name(_error)}");
    if (_r.success != (_error == BiometricsError.Ok)) return bm_fail($"{_name}: success={_r.success} with error {bm_error_name(_r.error)}");
    if (_value != undefined && _r.value != _value) return bm_fail($"{_name}: value '{string_copy(_r.value, 1, 40)}' ({string_length(_r.value)} chars), expected '{string_copy(_value, 1, 40)}' ({string_length(_value)} chars)");
    if (_access != undefined && _r.access != _access) return bm_fail($"{_name}: access {_r.access}, expected {_access}");
    return bm_pass();
}

/// A set or get that should succeed, as a check (run + check)
function bm_test_set(_name, _key, _value, _access = BiometricsAccess.None)
{
    return {
        name: _name, k: _key, v: _value, a: _access,
        run: function(_ctx) {
            var _ret = biometrics_storage_set(k, v, a, _ctx.cb("set"));
            if (_ret != BiometricsError.Ok) return bm_fail("sync return " + bm_error_name(_ret) + ": " + biometrics_get_last_error());
            return undefined;
        },
        check: function(_ctx) {
            if (!_ctx.arrived(["set"])) return undefined;
            var _r = bm_expect_storage(_ctx, "set", BiometricsError.Ok);
            if (!_r.pass) return _r;
            var _s = _ctx.results.set;
            return bm_check(_s.operation == "set" && _s.key == k && _s.access == a && _s.value == "",
                $"result fields: operation={_s.operation} key={_s.key} access={_s.access}");
        },
    };
}

function bm_test_get(_name, _key, _expected, _access = BiometricsAccess.None)
{
    return {
        name: _name, k: _key, v: _expected, a: _access,
        run: function(_ctx) {
            var _ret = biometrics_storage_get(k, undefined, _ctx.cb("get"));
            if (_ret != BiometricsError.Ok) return bm_fail("sync return " + bm_error_name(_ret) + ": " + biometrics_get_last_error());
            return undefined;
        },
        check: function(_ctx) {
            if (!_ctx.arrived(["get"])) return undefined;
            var _r = bm_expect_storage(_ctx, "get", BiometricsError.Ok, v, a);
            if (!_r.pass) return _r;
            var _g = _ctx.results.get;
            return bm_check(_g.operation == "get" && _g.key == k && _g.method == BiometricsMethod.None,
                $"result fields: operation={_g.operation} key={_g.key} method={_g.method}");
        },
    };
}

/// A refused call: sync return == callback error == _error
function bm_test_refused(_name, _start, _error)
{
    return {
        name: _name, start: _start, e: _error,
        run: function(_ctx) {
            _ctx.data.ret = start(_ctx);
            return undefined;
        },
        check: function(_ctx) {
            if (!_ctx.arrived(["r"])) return undefined;
            if (_ctx.data.ret != e) return bm_fail($"sync return {bm_error_name(_ctx.data.ret)}, expected {bm_error_name(e)}");
            var _o = _ctx.once(["r"]);
            if (_o != "") return bm_fail(_o);
            var _r = _ctx.results.r;
            if (_r.error != e || _r.success) return bm_fail($"callback error {bm_error_name(_r.error)} success={_r.success}, expected {bm_error_name(e)}");
            if (biometrics_get_last_error_code() != e) return bm_fail("last error code " + bm_error_name(biometrics_get_last_error_code()));
            if (_r.message == "") return bm_fail("empty message");
            return bm_pass(_r.message);
        },
    };
}

/// A prompt is opened by `_start`; after 1 s: is_busy, a second prompt is Busy, biometrics_cancel closes it (AppCancel)
function bm_test_prompt_cancel(_name, _start)
{
    return {
        name: _name, start: _start,
        run: function(_ctx) {
            var _ret = start(_ctx);
            if (_ret != BiometricsError.Ok) return bm_fail("sync return " + bm_error_name(_ret) + ": " + biometrics_get_last_error());
            return undefined;
        },
        check: function(_ctx) {
            if (_ctx.frames == 60)
            {
                _ctx.data.busy = biometrics_is_busy();
                _ctx.data.second = biometrics_authenticate(bm_options("second prompt"), _ctx.cb("second"));
                _ctx.data.cancel = biometrics_cancel();
            }
            if (_ctx.frames < 60 || !_ctx.arrived(["r", "second"])) return undefined;
            var _o = _ctx.once(["r", "second"]);
            if (_o != "") return bm_fail(_o);
            if (!_ctx.data.busy) return bm_fail("biometrics_is_busy() was false with the prompt open (it ended: " + bm_error_name(_ctx.results.r.error) + ", " + string(_ctx.results.r.message) + ", code " + string(_ctx.results.r.platform_code) + ")");
            if (_ctx.data.second != BiometricsError.Busy || _ctx.results.second.error != BiometricsError.Busy)
                return bm_fail($"second prompt: {bm_error_name(_ctx.data.second)} / {bm_error_name(_ctx.results.second.error)}, expected Busy");
            if (_ctx.data.cancel != BiometricsError.Ok) return bm_fail("biometrics_cancel() returned " + bm_error_name(_ctx.data.cancel));
            if (_ctx.results.r.error != BiometricsError.AppCancel) return bm_fail("prompt ended with " + bm_error_name(_ctx.results.r.error) + ": " + _ctx.results.r.message);
            if (biometrics_is_busy()) return bm_fail("still busy after the prompt closed");
            return bm_pass();
        },
    };
}

/// A prompt that somebody answers. "WAIT <_who>" in the log asks for the action (tools/android/bm_emu.sh does it on the
/// emulator). Expects _error, and on success the unlock method and (for storage) the value
function bm_test_match(_name, _who, _start, _error, _method = BiometricsMethod.None, _value = undefined)
{
    return {
        name: "match: " + _name, who: _who, start: _start, e: _error, m: _method, v: _value, timeout: 240000,
        run: function(_ctx) {
            var _ret = start(_ctx);
            if (_ret != BiometricsError.Ok) return bm_fail("sync return " + bm_error_name(_ret) + ": " + biometrics_get_last_error());
            global.bm_autotest_log("WAIT " + who);
            return undefined;
        },
        check: function(_ctx) {
            if (!_ctx.arrived(["r"])) return undefined;
            var _o = _ctx.once(["r"]);
            if (_o != "") return bm_fail(_o);
            var _r = _ctx.results.r;
            if (_r.error != e || _r.success != (e == BiometricsError.Ok)) return bm_fail($"{bm_error_name(_r.error)} ({_r.message}, code {_r.platform_code}), expected {bm_error_name(e)}");
            if (m != undefined && _r.method != m) return bm_fail($"method {bm_method_name(_r.method)}, expected {bm_method_name(m)}");
            if (v != undefined && _r.value != v) return bm_fail($"value '{_r.value}', expected '{v}'");
            if (biometrics_is_busy()) return bm_fail("still busy");
            return bm_pass(_r.message);
        },
    };
}

/// Checks with real answers (the AutotestMatch configuration). _bio / _any: biometrics / biometrics or PIN usable now
function bm_add_match_checks(_t, _bio, _any)
{
    var _auth     = function(_ctx) { return biometrics_authenticate(bm_options("match test"), _ctx.cb("r")); };
    var _auth_any = function(_ctx) { return biometrics_authenticate(bm_options("match test", true), _ctx.cb("r")); };
    var _get_any  = function(_ctx) { return biometrics_storage_get("m_any", bm_options("match test"), _ctx.cb("r")); };
    var _get_a    = function(_ctx) { return biometrics_storage_get("m_a", bm_options("match test"), _ctx.cb("r")); };
    var _get_b    = function(_ctx) { return biometrics_storage_get("m_b", bm_options("match test"), _ctx.cb("r")); };
    var _ok = BiometricsError.Ok, _finger = BiometricsMethod.Biometric, _pin = BiometricsMethod.DeviceCredential;
    if (_any)
    {
        array_push(_t, bm_test_match("authenticate (or credential) with the PIN", "pin", _auth_any, _ok, _pin));
        array_push(_t, bm_test_set("match: set a BiometryOrDeviceCredential value", "m_any", "either", BiometricsAccess.BiometryOrDeviceCredential));
        array_push(_t, bm_test_match("get it with the PIN", "pin", _get_any, _ok, _pin, "either"));
        array_push(_t, bm_test_match("get it, the person goes back -> UserCancel", "back", _get_any, BiometricsError.UserCancel));
    }
    if (!_bio) return;
    array_push(_t, bm_test_match("authenticate with a finger", "finger", _auth, _ok, _finger));
    array_push(_t, bm_test_match("wrong finger, then the right one", "wrong-right", _auth, _ok, _finger));
    array_push(_t, bm_test_match("get the BiometryOrDeviceCredential value with a finger", "finger", _get_any, _ok, _finger, "either"));
    array_push(_t, bm_test_set("match: set Biometry value a", "m_a", "value a", BiometricsAccess.Biometry));
    array_push(_t, bm_test_set("match: set Biometry value b", "m_b", "value b", BiometricsAccess.Biometry));
    array_push(_t, bm_test_match("get a with a finger", "finger", _get_a, _ok, _finger, "value a"));
    array_push(_t, bm_test_match("get b, cancel button -> UserCancel", "cancel", _get_b, BiometricsError.UserCancel));
    array_push(_t, { name: "match: a new fingerprint is enrolled", timeout: 240000, run: function(_ctx) {
        global.bm_autotest_log("WAIT enroll");
        _ctx.data.last = current_time;
        return undefined;
    }, check: function(_ctx) {
        // the game stands still while Settings is in front: a long frame means it is back
        var _gap = current_time - _ctx.data.last;
        _ctx.data.last = current_time;
        return _gap > 5000 ? bm_pass() : undefined;
    } });
    array_push(_t, bm_test_match("a after enrolling -> KeyInvalidated", "nobody", _get_a, BiometricsError.KeyInvalidated));
    array_push(_t, bm_test_set("match: set a again (a new key)", "m_a", "new a", BiometricsAccess.Biometry));
    array_push(_t, bm_test_match("b belongs to the old key -> KeyInvalidated", "nobody", _get_b, BiometricsError.KeyInvalidated));
    array_push(_t, bm_test_match("get the new a with a finger", "finger", _get_a, _ok, _finger, "new a"));
    array_push(_t, bm_test_match("the BiometryOrDeviceCredential value survives the enrolment", "finger", _get_any, _ok, _finger, "either"));
    array_push(_t, bm_test_match("five wrong fingers -> Lockout", "lockout", _auth, BiometricsError.Lockout));
    array_push(_t, bm_test_match("during the lockout the PIN still opens the value", "pin", _get_any, _ok, _pin, "either"));
}

/// Checks a person answers on a real phone (the AutotestPerson configuration). Each prompt says what to do; only test
/// values made up here are stored, and storage_clear removes them at the end
function bm_add_person_checks(_t, _bio, _any)
{
    var _ok = BiometricsError.Ok, _b = BiometricsMethod.Biometric, _c = BiometricsMethod.DeviceCredential;
    if (os_type == os_ios || os_type == os_macosx) _c = BiometricsMethod.Unknown; // Apple does not say whether the passcode was used
    var _n = (_bio ? 2 : 0) + (_any ? 2 : 0) + ((_bio || _any) ? 1 : 0), _i = 0;
    var _pin = os_type == os_ios ? "your passcode" : "your PIN";
    if (_bio)
    {
        _i++; array_push(_t, bm_test_match("a person: biometrics", "person", method({ s: $"Step {_i} of {_n}: use your fingerprint or face" }, function(_ctx) {
            return biometrics_authenticate(bm_options(s), _ctx.cb("r")); }), _ok, _b));
        array_push(_t, bm_test_set("a person: set a Biometry test value", "p_bio", "made-up test value 1", BiometricsAccess.Biometry));
        _i++; array_push(_t, bm_test_match("a person: read it with biometrics", "person", method({ s: $"Step {_i} of {_n}: use your fingerprint or face again" }, function(_ctx) {
            return biometrics_storage_get("p_bio", bm_options(s), _ctx.cb("r")); }), _ok, _b, "made-up test value 1"));
    }
    if (_any)
    {
        _i++; array_push(_t, bm_test_match("a person: the PIN / passcode", "person", method({ s: $"Step {_i} of {_n}: {_bio ? "choose 'Use PIN' and " : ""}type {_pin}" }, function(_ctx) {
            return biometrics_authenticate(bm_options(s, true), _ctx.cb("r")); }), _ok, _c));
        array_push(_t, bm_test_set("a person: set a BiometryOrDeviceCredential test value", "p_any", "made-up test value 2", BiometricsAccess.BiometryOrDeviceCredential));
        _i++; array_push(_t, bm_test_match("a person: read it with the PIN / passcode", "person", method({ s: $"Step {_i} of {_n}: {_bio ? "choose 'Use PIN' and " : ""}type {_pin} again" }, function(_ctx) {
            return biometrics_storage_get("p_any", bm_options(s), _ctx.cb("r")); }), _ok, _c, "made-up test value 2"));
    }
    if (_bio || _any)
    {
        _i++; array_push(_t, bm_test_match("a person: Cancel -> UserCancel", "person", method({ s: $"Step {_i} of {_n} (last): press Cancel", k: _bio ? "p_bio" : "p_any" }, function(_ctx) {
            return biometrics_storage_get(k, bm_options(s), _ctx.cb("r")); }), BiometricsError.UserCancel));
    }
}

/// All the checks for this device
function bm_build_checks()
{
    var _info = biometrics_get_info();
    var _st = _info.storage_supported;
    var _bio = biometrics_can_authenticate(false, BiometricsStrength.Strong);
    var _any = biometrics_can_authenticate(true, BiometricsStrength.Strong);
    global.bm_autotest_note = $"info: supported={_info.supported} available={_info.available} status={bm_error_name(_info.status)} types={bm_types_name(_info.types)} enrolled={_info.enrolled} device_credential={_info.device_credential} storage={_st} hardware_gated={_info.storage_hardware_gated} backend='{_info.backend}' code={_info.platform_code} | can_authenticate biometrics={bm_error_name(_bio)} biometrics-or-credential={bm_error_name(_any)}";

    var _long = string_repeat("0123456789abcdef", 12800); // 200 KiB
    var _key120 = string_repeat("k", 120);
    var _ukey = "kl" + chr(0xFC) + "ssel-" + chr(0x1F511);
    var _uval = "h" + chr(0xE9) + "llo w" + chr(0xF6) + "rld " + chr(0x2713) + " " + chr(0x65E5) + chr(0x672C);
    var _t = [];

    // ---- synchronous ----------------------------------------------------------------------------------------------
    array_push(_t, { name: "version is 1.0.0", run: function() { return bm_check(biometrics_get_version() == "1.0.0", "got " + string(biometrics_get_version())); } });
    array_push(_t, { name: "get_info: a BiometricsInfo with consistent fields", info: _info, run: function() {
        var _i = info;
        if (!is_struct(_i) || !is_string(_i.backend) || _i.backend == "") return bm_fail("bad struct");
        if (_i.available != (_i.status == BiometricsError.Ok)) return bm_fail("available != (status == Ok)");
        if (_i.available && !_i.supported) return bm_fail("available without supported");
        if (_i.storage_hardware_gated && !_i.storage_supported) return bm_fail("hardware_gated without storage");
        return bm_pass(_i.backend);
    } });
    array_push(_t, { name: "can_authenticate(biometrics) == info.status", info: _info, bio: _bio, run: function() {
        return bm_check(bio == info.status, $"{bm_error_name(bio)} vs {bm_error_name(info.status)}");
    } });
    array_push(_t, { name: "can_authenticate: bad strength -> InvalidArgument + last error", run: function() {
        var _r = biometrics_can_authenticate(false, 7);
        return bm_check(_r == BiometricsError.InvalidArgument && biometrics_get_last_error_code() == BiometricsError.InvalidArgument && biometrics_get_last_error() != "",
            $"{bm_error_name(_r)} / {biometrics_get_last_error_code()} / '{biometrics_get_last_error()}'");
    } });
    array_push(_t, { name: "service: default, set, too long, back", run: function() {
        if (biometrics_set_service("") != BiometricsError.Ok) return bm_fail("set_service('')");
        var _def = biometrics_get_service();
        if (_def == "") return bm_fail("empty default service");
        if (biometrics_set_service(BM_TEST_SERVICE) != BiometricsError.Ok || biometrics_get_service() != BM_TEST_SERVICE) return bm_fail("set_service(test)");
        if (biometrics_set_service(string_repeat("s", 101)) != BiometricsError.InvalidArgument) return bm_fail("101-byte service accepted");
        if (biometrics_get_service() != BM_TEST_SERVICE) return bm_fail("a refused service changed the service");
        return bm_pass("default '" + _def + "'");
    } });
    array_push(_t, { name: "no prompt: is_busy false, cancel -> NotFound", run: function() {
        return bm_check(!biometrics_is_busy() && biometrics_cancel() == BiometricsError.NotFound, "busy or cancel wrong");
    } });

    if (!_st)
    {
        array_push(_t, { name: "storage unsupported: every call says Unsupported", run: function() {
            return bm_check(biometrics_storage_clear() == BiometricsError.Unsupported && biometrics_storage_delete("x") == BiometricsError.Unsupported
                && !biometrics_storage_exists("x") && biometrics_get_last_error_code() == BiometricsError.Unsupported
                && array_length(biometrics_storage_keys()) == 0, "not Unsupported");
        } });
        array_push(_t, bm_test_refused("storage_set unsupported", function(_ctx) { return biometrics_storage_set("x", "y", 0, _ctx.cb("r")); }, BiometricsError.Unsupported));
        array_push(_t, bm_test_refused("storage_get unsupported", function(_ctx) { return biometrics_storage_get("x", undefined, _ctx.cb("r")); }, BiometricsError.Unsupported));
    }
    else
    {
        array_push(_t, { name: "storage_clear, then no keys", run: function() {
            var _r = biometrics_storage_clear();
            var _k = biometrics_storage_keys();
            return bm_check(_r == BiometricsError.Ok && array_length(_k) == 0, $"clear {bm_error_name(_r)}, {array_length(_k)} keys left");
        } });
        array_push(_t, { name: "exists / delete: bad and missing keys", k: _key120, run: function() {
            if (biometrics_storage_exists("") || biometrics_get_last_error_code() != BiometricsError.InvalidArgument) return bm_fail("exists('')");
            if (biometrics_storage_exists("missing") || biometrics_get_last_error_code() != BiometricsError.Ok) return bm_fail("exists(missing): " + biometrics_get_last_error());
            if (biometrics_storage_delete("missing") != BiometricsError.NotFound) return bm_fail("delete(missing)");
            if (biometrics_storage_delete(k + "x") != BiometricsError.InvalidArgument) return bm_fail("delete(121-byte key)");
            return bm_pass();
        } });

        // ---- round trips -------------------------------------------------------------------------------------------
        array_push(_t, bm_test_set("set 'alpha'", "alpha", "hello"));
        array_push(_t, bm_test_get("get 'alpha'", "alpha", "hello"));
        array_push(_t, { name: "exists('alpha'), keys == ['alpha']", run: function() {
            var _k = biometrics_storage_keys();
            return bm_check(biometrics_storage_exists("alpha") && array_length(_k) == 1 && _k[0] == "alpha", "keys " + string(_k));
        } });
        array_push(_t, bm_test_set("overwrite 'alpha'", "alpha", "second"));
        array_push(_t, bm_test_get("get the new 'alpha'", "alpha", "second"));
        array_push(_t, bm_test_set("Unicode key and value", _ukey, _uval));
        array_push(_t, bm_test_get("get the Unicode value", _ukey, _uval));
        array_push(_t, bm_test_set("empty value", "empty", ""));
        array_push(_t, bm_test_get("get the empty value", "empty", ""));
        array_push(_t, bm_test_set("120-byte key", _key120, "max"));
        array_push(_t, bm_test_get("get the 120-byte key", _key120, "max"));
        array_push(_t, bm_test_set("200 KiB value", "long", _long));
        array_push(_t, bm_test_get("get the 200 KiB value", "long", _long));
        array_push(_t, { name: "set, set, get in one frame: calls run in order", run: function(_ctx) {
            biometrics_storage_set("order", "1", 0, _ctx.cb("s1"));
            biometrics_storage_set("order", "2", 0, _ctx.cb("s2"));
            biometrics_storage_get("order", undefined, _ctx.cb("get"));
            return undefined;
        }, check: function(_ctx) {
            if (!_ctx.arrived(["s1", "s2", "get"])) return undefined;
            var _o = _ctx.once(["s1", "s2", "get"]);
            if (_o != "") return bm_fail(_o);
            return bm_expect_storage(_ctx, "get", BiometricsError.Ok, "2");
        } });
        array_push(_t, { name: "keys are sorted", run: function() {
            var _k = biometrics_storage_keys();
            for (var _i = 1; _i < array_length(_k); _i++) if (_k[_i - 1] > _k[_i]) return bm_fail(string(_k));
            return bm_check(array_length(_k) == 6, $"{array_length(_k)} keys: {_k}");
        } });

        // ---- errors through callbacks ----------------------------------------------------------------------------
        array_push(_t, { name: "get a missing key -> NotFound", run: function(_ctx) { biometrics_storage_get("nothing-here", undefined, _ctx.cb("get")); return undefined; },
            check: function(_ctx) { if (!_ctx.arrived(["get"])) return undefined; return bm_expect_storage(_ctx, "get", BiometricsError.NotFound, ""); } });
        array_push(_t, bm_test_refused("set: empty key", function(_ctx) { return biometrics_storage_set("", "v", 0, _ctx.cb("r")); }, BiometricsError.InvalidArgument));
        array_push(_t, bm_test_refused("set: 121-byte key", function(_ctx) { return biometrics_storage_set(string_repeat("k", 121), "v", 0, _ctx.cb("r")); }, BiometricsError.InvalidArgument));
        array_push(_t, bm_test_refused("set: bad access", function(_ctx) { return biometrics_storage_set("k", "v", 5, _ctx.cb("r")); }, BiometricsError.InvalidArgument));
        array_push(_t, bm_test_refused("set: value over 1 MiB", function(_ctx) { return biometrics_storage_set("k", string_repeat("x", 1024 * 1024 + 1), 0, _ctx.cb("r")); }, BiometricsError.ValueTooLarge));
        array_push(_t, bm_test_refused("get: empty key", function(_ctx) { return biometrics_storage_get("", undefined, _ctx.cb("r")); }, BiometricsError.InvalidArgument));
        array_push(_t, bm_test_refused("get: bad options.strength", function(_ctx) { return biometrics_storage_get("alpha", bm_options("x", false, 9), _ctx.cb("r")); }, BiometricsError.InvalidArgument));

        // ---- services ----------------------------------------------------------------------------------------------
        array_push(_t, { name: "another service has its own keys", run: function(_ctx) {
            biometrics_set_service(BM_TEST_SERVICE2);
            biometrics_storage_clear();
            if (array_length(biometrics_storage_keys()) != 0 || biometrics_storage_exists("alpha")) { biometrics_set_service(BM_TEST_SERVICE); return bm_fail("sees the first service's keys"); }
            biometrics_storage_set("alpha", "other", 0, _ctx.cb("set"));
            biometrics_storage_get("alpha", undefined, _ctx.cb("get"));
            biometrics_set_service(BM_TEST_SERVICE); // the calls above keep the service they were made with
            biometrics_storage_get("alpha", undefined, _ctx.cb("get1"));
            return undefined;
        }, check: function(_ctx) {
            if (!_ctx.arrived(["set", "get", "get1"])) return undefined;
            var _r = bm_expect_storage(_ctx, "get", BiometricsError.Ok, "other");
            if (!_r.pass) return _r;
            _r = bm_expect_storage(_ctx, "get1", BiometricsError.Ok, "second");
            if (!_r.pass) return _r;
            biometrics_set_service(BM_TEST_SERVICE2);
            var _c = biometrics_storage_clear();
            biometrics_set_service(BM_TEST_SERVICE);
            return bm_check(_c == BiometricsError.Ok, "clear other: " + bm_error_name(_c));
        } });
        array_push(_t, { name: "delete 'alpha'", run: function() {
            var _d = biometrics_storage_delete("alpha");
            return bm_check(_d == BiometricsError.Ok && !biometrics_storage_exists("alpha") && biometrics_storage_delete("alpha") == BiometricsError.NotFound, "delete " + bm_error_name(_d));
        } });

        // ---- protected values ------------------------------------------------------------------------------------
        if (_bio != BiometricsError.Ok)
            array_push(_t, bm_test_refused("set Biometry without biometrics -> " + bm_error_name(_bio), function(_ctx) { return biometrics_storage_set("bio", "v", BiometricsAccess.Biometry, _ctx.cb("r")); }, _bio));
        else
        {
            array_push(_t, bm_test_set("set a Biometry value (no prompt)", "bio", "protected", BiometricsAccess.Biometry));
            array_push(_t, { name: "Biometry value exists, delete it (no prompt)", run: function() {
                return bm_check(biometrics_storage_exists("bio") && biometrics_storage_delete("bio") == BiometricsError.Ok, biometrics_get_last_error());
            } });
        }
        if (_any != BiometricsError.Ok)
            array_push(_t, bm_test_refused("set BiometryOrDeviceCredential without a credential -> " + bm_error_name(_any), function(_ctx) { return biometrics_storage_set("any", "v", BiometricsAccess.BiometryOrDeviceCredential, _ctx.cb("r")); }, _any));
        else
        {
            array_push(_t, bm_test_set("set a BiometryOrDeviceCredential value (no prompt)", "any", "protected", BiometricsAccess.BiometryOrDeviceCredential));
            array_push(_t, bm_test_prompt_cancel("get it: prompt opens, Busy, cancel -> AppCancel", function(_ctx) {
                return biometrics_storage_get("any", bm_options("GMBiometrics autotest: this prompt closes by itself"), _ctx.cb("r"));
            }));
        }
    }

    // ---- authentication -----------------------------------------------------------------------------------------------
    // HTML5 has no prompt at all and answers Unsupported before it looks at the options
    array_push(_t, bm_test_refused("authenticate: bad options.strength", function(_ctx) { return biometrics_authenticate(bm_options("x", false, 9), _ctx.cb("r")); }, os_browser == browser_not_a_browser ? BiometricsError.InvalidArgument : BiometricsError.Unsupported));
    if (_bio != BiometricsError.Ok)
        array_push(_t, bm_test_refused("authenticate (biometrics) -> " + bm_error_name(_bio), function(_ctx) { return biometrics_authenticate(bm_options("autotest"), _ctx.cb("r")); }, _bio));
    if (_any != BiometricsError.Ok)
        array_push(_t, bm_test_refused("authenticate (or credential) -> " + bm_error_name(_any), function(_ctx) { return biometrics_authenticate(bm_options("autotest", true), _ctx.cb("r")); }, _any));
    else
        array_push(_t, bm_test_prompt_cancel("authenticate (or credential): Busy, cancel -> AppCancel", function(_ctx) {
            return biometrics_authenticate(bm_options("GMBiometrics autotest: this prompt closes by itself", true), _ctx.cb("r"));
        }));

    if (GMBM_MATCH) bm_add_match_checks(_t, _bio == BiometricsError.Ok, _any == BiometricsError.Ok);
    if (GMBM_PERSON) bm_add_person_checks(_t, _bio == BiometricsError.Ok, _any == BiometricsError.Ok);

    if (_st) array_push(_t, { name: "storage_clear at the end", run: function() {
        var _r = biometrics_storage_clear();
        return bm_check(_r == BiometricsError.Ok && array_length(biometrics_storage_keys()) == 0, bm_error_name(_r));
    } });
    return _t;
}

/// Runs the checks over several frames. Call step() every frame until done.
function BmRunner() constructor
{
    biometrics_set_service(BM_TEST_SERVICE);
    checks = bm_build_checks();
    index = 0;
    ctx = undefined;
    started = 0;
    results = [];   // { name, pass, detail }
    done = false;
    passed = 0;

    static finish = function(_r)
    {
        var _c = checks[index];
        array_push(results, { name: _c.name, pass: _r.pass, detail: _r.detail });
        if (_r.pass) passed++;
        if (global.bm_autotest) global.bm_autotest_log((_r.pass ? "PASS " : "FAIL ") + _c.name + (_r.detail != "" ? "  (" + _r.detail + ")" : ""));
        ctx = undefined;
        index++;
    };

    static step = function()
    {
        if (done) return;
        if (ctx == undefined)
        {
            if (index >= array_length(checks))
            {
                done = true;
                biometrics_set_service("");
                return;
            }
            ctx = new BmCtx();
            started = current_time;
            var _r = checks[index].run(ctx);
            if (_r != undefined) { finish(_r); return; }
            if (!variable_struct_exists(checks[index], "check")) { finish(bm_fail("no check")); return; }
            return;
        }
        ctx.frames++;
        var _r = checks[index].check(ctx);
        if (_r != undefined) finish(_r);
        else if (current_time - started > (checks[index][$ "timeout"] ?? 20000))
        {
            if (biometrics_is_busy()) biometrics_cancel();
            finish(bm_fail("timed out"));
        }
    };
}
