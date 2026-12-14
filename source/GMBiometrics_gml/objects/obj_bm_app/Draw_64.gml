// Footer: version, service, busy, the last error
var _w = display_get_gui_width(), _h = display_get_gui_height();
draw_set_colour(c_black);
draw_set_alpha(0.6);
draw_rectangle(0, _h - 30, _w, _h, false);
draw_set_alpha(1);
if (!global.bm_ok) { bm_ui_text(12, _h - 25, "GMBiometrics is not available on this platform", BM_COL_BAD); exit; }
bm_ui_text(12, _h - 25, "GMBiometrics " + biometrics_get_version() + "  |  service: " + biometrics_get_service() + (biometrics_is_busy() ? "  |  PROMPT OPEN" : ""), BM_COL_DIM);
var _e = biometrics_get_last_error_code();
if (_e != BiometricsError.Ok) bm_ui_text(_w - 12, _h - 25, bm_fit("last error: " + bm_error_name(_e) + ": " + biometrics_get_last_error(), _w / 2), BM_COL_BAD, fa_right);
