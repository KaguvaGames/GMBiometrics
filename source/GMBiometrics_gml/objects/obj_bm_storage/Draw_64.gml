bm_draw_header("Secure storage", "biometrics_storage_*: string values per key, kept by the OS. Protected values ask for the user when read.");
var _x = 24, _bw = 380, _bh = 40;
key_text = bm_ui_field(_x, 74, _bw, "key", key_text, "key");
value_text = bm_ui_field(_x, 134, _bw, "value", value_text, "value");
var _y = 200;
if (bm_ui_button(_x, _y, _bw, _bh, "Set (no lock)")) bm_log("set -> " + bm_error_name(biometrics_storage_set(key_text, value_text, BiometricsAccess.None, bm_on_storage_result)));
_y += 48;
if (bm_ui_button(_x, _y, _bw, _bh, "Set, locked by biometrics")) bm_log("set Biometry -> " + bm_error_name(biometrics_storage_set(key_text, value_text, BiometricsAccess.Biometry, bm_on_storage_result)));
_y += 48;
if (bm_ui_button(_x, _y, _bw, _bh, "Set, locked by biometrics or PIN")) bm_log("set BiometryOrDeviceCredential -> " + bm_error_name(biometrics_storage_set(key_text, value_text, BiometricsAccess.BiometryOrDeviceCredential, bm_on_storage_result)));
_y += 48;
if (bm_ui_button(_x, _y, _bw, _bh, "Get")) bm_log("get -> " + bm_error_name(biometrics_storage_get(key_text, bm_options("Read '" + key_text + "'"), bm_on_storage_result)));
_y += 48;
if (bm_ui_button(_x, _y, 186, _bh, "Exists?")) bm_log("exists('" + key_text + "') = " + string(biometrics_storage_exists(key_text)));
if (bm_ui_button(_x + 194, _y, 186, _bh, "Delete"))
{
    bm_log("delete('" + key_text + "') -> " + bm_error_name(biometrics_storage_delete(key_text)));
    keys = biometrics_storage_keys();
}
_y += 48;
if (bm_ui_button(_x, _y, _bw, _bh, "Clear every value of \"gmbm_demo\""))
{
    bm_log("clear -> " + bm_error_name(biometrics_storage_clear()));
    keys = biometrics_storage_keys();
}
_y += 60;
var _ks = "";
for (var _i = 0; _i < array_length(keys); _i++) _ks += (_i > 0 ? ", " : "") + keys[_i];
bm_ui_text(_x, _y, "keys: " + (_ks == "" ? "(none)" : bm_fit(_ks, _bw)), BM_COL_DIM);
bm_draw_log(440, 80, display_get_gui_width() - 470);
