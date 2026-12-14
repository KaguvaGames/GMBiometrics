bm_draw_header("Device", "biometrics_get_info() and biometrics_can_authenticate(). Press R (or Refresh) after changing the device's settings.");
if (bm_ui_button(display_get_gui_width() - 244, 12, 110, 36, "Refresh")) refresh();
var _y = bm_ui_rows(24, 80, [
    ["supported", info.supported],
    ["available (biometrics now)", info.available],
    ["status", bm_error_name(info.status)],
    ["sensors (types)", bm_types_name(info.types)],
    ["biometrics enrolled", info.enrolled],
    ["PIN / passcode set", info.device_credential],
    ["Strong class usable", info.strong_available],
    ["Weak class usable", info.weak_available],
    ["secure storage", info.storage_supported],
    ["locked by the OS key store", info.storage_hardware_gated],
    ["backend", info.backend],
    ["platform code", info.platform_code],
]);
bm_ui_text(24, _y + 16, "biometrics_can_authenticate(allow_device_credential, strength)", BM_COL_ACCENT);
_y += 44;
for (var _i = 0; _i < array_length(can); _i++)
{
    bm_ui_text(24, _y, can[_i][0], BM_COL_DIM);
    bm_ui_text(254, _y, bm_error_name(can[_i][1]), can[_i][1] == BiometricsError.Ok ? BM_COL_OK : BM_COL_BAD);
    _y += 22;
}
