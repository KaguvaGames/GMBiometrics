bm_draw_header("Authenticate", "biometrics_authenticate(options, callback): one prompt at a time; the callback always comes, once.");
var _x = 24, _y = 80, _bw = 380, _bh = 46;
if (bm_ui_button(_x, _y, _bw, _bh, "Biometrics only (Strong)")) start("biometrics", bm_options("Unlock the demo"));
_y += 56;
if (bm_ui_button(_x, _y, _bw, _bh, "Biometrics, Weak class allowed")) start("weak", bm_options("Unlock the demo", false, BiometricsStrength.Weak));
_y += 56;
if (bm_ui_button(_x, _y, _bw, _bh, "Biometrics or PIN / passcode")) start("or credential", bm_options("Unlock the demo", true));
_y += 56;
if (bm_ui_button(_x, _y, _bw, _bh, "With a fallback button \"Use password\"")) start("fallback", bm_options("Unlock the demo", false, undefined, "Use password"));
_y += 56;
if (bm_ui_button(_x, _y, _bw, _bh, "Open, then cancel from code after 3 s"))
{
    start("cancel test", bm_options("This prompt closes by itself in 3 seconds", true));
    cancel_at = current_time + 3000;
}
_y += 56;
if (bm_ui_button(_x, _y, _bw, _bh, "Two at once (the second is Busy)"))
{
    start("first", bm_options("Unlock the demo", true));
    start("second", bm_options("Unlock the demo", true));
}
bm_ui_text(_x, _y + 70, "iOS: Face ID needs NSFaceIDUsageDescription (extension option).", BM_COL_DIM);
bm_ui_text(_x, _y + 92, "Windows Hello chooses face / finger / PIN itself.", BM_COL_DIM);
bm_draw_log(440, 80, display_get_gui_width() - 470);
