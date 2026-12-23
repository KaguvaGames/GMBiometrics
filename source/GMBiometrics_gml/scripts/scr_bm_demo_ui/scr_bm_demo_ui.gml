// GMBiometrics demo: small immediate-mode UI (Draw GUI only) and the demo's shared helpers.

// The Autotest configuration (Igor --config=Autotest) runs the self-test at start-up (used for HTML5, which has no
// environment variables or command line)
#macro GMBM_AUTOTEST false
#macro Autotest:GMBM_AUTOTEST true
// AutotestMatch also runs the checks where somebody (tools/android/bm_emu.sh) answers the prompts
#macro AutotestMatch:GMBM_AUTOTEST true
#macro GMBM_MATCH false
#macro AutotestMatch:GMBM_MATCH true
// AutotestPerson: on a real phone, a person answers a few prompts; each prompt says what to do
#macro AutotestPerson:GMBM_AUTOTEST true
#macro GMBM_PERSON false
#macro AutotestPerson:GMBM_PERSON true

#macro BM_COL_PANEL    make_colour_rgb(36, 40, 50)
#macro BM_COL_BTN      make_colour_rgb(52, 58, 72)
#macro BM_COL_BTN_HOT  make_colour_rgb(70, 80, 100)
#macro BM_COL_ACCENT   make_colour_rgb(120, 170, 255)
#macro BM_COL_TEXT     make_colour_rgb(230, 232, 238)
#macro BM_COL_DIM      make_colour_rgb(140, 146, 160)
#macro BM_COL_OK       make_colour_rgb(110, 220, 120)
#macro BM_COL_BAD      make_colour_rgb(255, 100, 90)

/// BiometricsError value -> its name
function bm_error_name(_code)
{
    switch (_code)
    {
        case BiometricsError.Ok: return "Ok";
        case BiometricsError.Unsupported: return "Unsupported";
        case BiometricsError.InvalidArgument: return "InvalidArgument";
        case BiometricsError.Busy: return "Busy";
        case BiometricsError.NoHardware: return "NoHardware";
        case BiometricsError.HardwareUnavailable: return "HardwareUnavailable";
        case BiometricsError.NotEnrolled: return "NotEnrolled";
        case BiometricsError.NoDeviceCredential: return "NoDeviceCredential";
        case BiometricsError.Lockout: return "Lockout";
        case BiometricsError.LockoutPermanent: return "LockoutPermanent";
        case BiometricsError.UserCancel: return "UserCancel";
        case BiometricsError.SystemCancel: return "SystemCancel";
        case BiometricsError.AppCancel: return "AppCancel";
        case BiometricsError.UserFallback: return "UserFallback";
        case BiometricsError.AuthFailed: return "AuthFailed";
        case BiometricsError.Timeout: return "Timeout";
        case BiometricsError.NotFound: return "NotFound";
        case BiometricsError.KeyInvalidated: return "KeyInvalidated";
        case BiometricsError.StorageError: return "StorageError";
        case BiometricsError.SecurityUpdateRequired: return "SecurityUpdateRequired";
        case BiometricsError.NotInteractive: return "NotInteractive";
        case BiometricsError.ValueTooLarge: return "ValueTooLarge";
        case BiometricsError.Unknown: return "Unknown";
    }
    return "error " + string(_code);
}

/// BiometricsType flags -> "Fingerprint + Face"
function bm_types_name(_t)
{
    var _s = [];
    if (_t & BiometricsType.Fingerprint) array_push(_s, "Fingerprint");
    if (_t & BiometricsType.Face) array_push(_s, "Face");
    if (_t & BiometricsType.Iris) array_push(_s, "Iris");
    if (_t & BiometricsType.Other) array_push(_s, "Other");
    if (array_length(_s) == 0) return "none known";
    var _r = _s[0];
    for (var _i = 1; _i < array_length(_s); _i++) _r += " + " + _s[_i];
    return _r;
}

function bm_method_name(_m)
{
    switch (_m)
    {
        case BiometricsMethod.None: return "None";
        case BiometricsMethod.Biometric: return "Biometric";
        case BiometricsMethod.DeviceCredential: return "DeviceCredential";
        case BiometricsMethod.Unknown: return "Unknown";
    }
    return string(_m);
}

function bm_access_name(_a)
{
    switch (_a)
    {
        case BiometricsAccess.None: return "None";
        case BiometricsAccess.Biometry: return "Biometry";
        case BiometricsAccess.BiometryOrDeviceCredential: return "BiometryOrDeviceCredential";
    }
    return string(_a);
}

/// A BiometricsAuthOptions with the fields the demo uses (undefined = the extension's default)
function bm_options(_reason, _allow_device_credential = undefined, _strength = undefined, _fallback_text = undefined)
{
    var _o = new BiometricsAuthOptions();
    _o.reason = _reason;
    _o.title = "GMBiometrics demo";
    _o.allow_device_credential = _allow_device_credential;
    _o.strength = _strength;
    _o.fallback_text = _fallback_text;
    return _o;
}

/// The demo's event log (newest first), shown on the pages
function bm_log(_line)
{
    show_debug_message("[GMBiometrics demo] " + _line);
    array_insert(global.bm_log, 0, _line);
    if (array_length(global.bm_log) > 18) array_resize(global.bm_log, 18);
}

/// A result struct (BiometricsAuthResult / BiometricsStorageResult) as one log line
function bm_result_text(_r)
{
    var _s = (_r.success ? "OK " : "FAILED ") + bm_error_name(_r.error);
    if (variable_struct_exists(_r, "operation")) _s = _r.operation + " '" + _r.key + "': " + _s;
    if (_r.success && variable_struct_exists(_r, "value") && _r.operation == "get") _s += "  value='" + string_copy(_r.value, 1, 60) + "'";
    if (variable_struct_exists(_r, "access") && _r.access >= 0) _s += "  access=" + bm_access_name(_r.access);
    _s += "  method=" + bm_method_name(_r.method);
    if (_r.platform_code != 0) _s += "  code=" + string(_r.platform_code);
    if (!_r.success) _s += "  (" + _r.message + ")";
    return _s;
}

/// Cuts `_s` to fit `_w` pixels, with "..."
function bm_fit(_s, _w)
{
    if (string_width(_s) <= _w) return _s;
    var _n = string_length(_s);
    while (_n > 1 && string_width(string_copy(_s, 1, _n) + "...") > _w) _n--;
    return string_copy(_s, 1, _n) + "...";
}

function bm_ui_text(_x, _y, _text, _col = BM_COL_TEXT, _halign = fa_left)
{
    draw_set_halign(_halign);
    draw_set_valign(fa_top);
    draw_set_colour(_col);
    draw_text(_x, _y, _text);
    draw_set_halign(fa_left);
}

/// A button; returns true on the frame it is clicked / tapped
function bm_ui_button(_x, _y, _w, _h, _label, _on = false)
{
    var _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0);
    var _hot = point_in_rectangle(_mx, _my, _x, _y, _x + _w, _y + _h);
    draw_set_colour(_on ? BM_COL_ACCENT : (_hot ? BM_COL_BTN_HOT : BM_COL_BTN));
    draw_roundrect_ext(_x, _y, _x + _w, _y + _h, 8, 8, false);
    bm_ui_text(_x + _w / 2, _y + (_h - string_height("A")) / 2, _label, _on ? c_black : BM_COL_TEXT, fa_center);
    return _hot && mouse_check_button_pressed(mb_left);
}

/// A one-line text field fed by keyboard_string while it has the focus (click it). Returns the text.
function bm_ui_field(_x, _y, _w, _label, _text, _id)
{
    var _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0);
    var _hot = point_in_rectangle(_mx, _my, _x, _y + 22, _x + _w, _y + 54);
    if (mouse_check_button_pressed(mb_left))
    {
        if (_hot)
        {
            global.bm_focus = _id;
            keyboard_string = _text;
            if (os_type == os_android || os_type == os_ios) keyboard_virtual_show(kbv_type_default, kbv_returnkey_done, kbv_autocapitalize_none, false);
        }
        else if (global.bm_focus == _id) global.bm_focus = "";
    }
    var _focused = global.bm_focus == _id;
    if (_focused) _text = string_copy(keyboard_string, 1, 200);
    bm_ui_text(_x, _y, _label, BM_COL_DIM);
    draw_set_colour(_focused ? BM_COL_BTN_HOT : BM_COL_BTN);
    draw_rectangle(_x, _y + 22, _x + _w, _y + 54, false);
    if (_focused) { draw_set_colour(BM_COL_ACCENT); draw_rectangle(_x, _y + 22, _x + _w, _y + 54, true); }
    var _caret = (_focused && (current_time div 500) mod 2 == 0) ? "|" : "";
    bm_ui_text(_x + 8, _y + 28, _text + _caret, BM_COL_TEXT);
    return _text;
}

/// Label / value rows; returns the y after the last row. `_rows`: array of [label, value].
function bm_ui_rows(_x, _y, _rows, _label_w = 230, _row_h = 22)
{
    for (var _i = 0; _i < array_length(_rows); _i++)
    {
        var _v = _rows[_i][1];
        var _s = is_string(_v) ? _v : string(_v);
        bm_ui_text(_x, _y, _rows[_i][0], BM_COL_DIM);
        bm_ui_text(_x + _label_w, _y, (_s == "") ? "-" : _s, (_s == "") ? BM_COL_DIM : BM_COL_TEXT);
        _y += _row_h;
    }
    return _y;
}

/// Title and help line, common to every demo page
function bm_draw_header(_title, _help)
{
    bm_ui_text(24, 14, _title, BM_COL_ACCENT);
    bm_ui_text(24, 38, _help, BM_COL_DIM);
    if (bm_ui_button(display_get_gui_width() - 124, 12, 100, 36, "Back")) room_goto(rm_bm_menu);
}

/// The event log, from `_y` down
function bm_draw_log(_x, _y, _w)
{
    bm_ui_text(_x, _y, "Callbacks (newest first)", BM_COL_DIM);
    for (var _i = 0; _i < array_length(global.bm_log); _i++)
    {
        var _l = global.bm_log[_i];
        var _bad = string_pos("FAILED", _l) > 0;
        bm_ui_text(_x, _y + 24 + _i * 22, bm_fit(_l, _w), _bad ? BM_COL_BAD : BM_COL_TEXT);
    }
}

/// Callbacks of the demo pages. Script functions, not methods of the page's instance: a callback may come after
/// the player left the page (the instance is gone by then).
function bm_on_auth_result(_r)
{
    bm_log("authenticate: " + bm_result_text(_r));
}

function bm_on_storage_result(_r)
{
    bm_log(bm_result_text(_r));
    if (instance_exists(obj_bm_storage)) obj_bm_storage.keys = biometrics_storage_keys();
}
