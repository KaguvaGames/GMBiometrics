var _w = display_get_gui_width();
bm_ui_text(_w / 2, 60, "GMBiometrics", BM_COL_ACCENT, fa_center);
bm_ui_text(_w / 2, 88, global.bm_ok ? "version " + biometrics_get_version() : "GMBiometrics is not running on this platform", BM_COL_DIM, fa_center);
bm_ui_text(_w / 2, 112, "Face ID, Touch ID, fingerprint and Windows Hello prompts, and secure key-value storage.", BM_COL_TEXT, fa_center);

var _y = 170;
for (var _i = 0; _i < array_length(pages); _i++)
{
    var _p = pages[_i];
    if (bm_ui_button(_w / 2 - 330, _y, 280, 56, string(_i + 1) + ".  " + _p[0]) && global.bm_ok) room_goto(_p[1]);
    draw_set_colour(BM_COL_DIM);
    draw_text_ext(_w / 2 - 30, _y + 4, _p[2], 20, 600);
    _y += 84;
}
bm_ui_text(_w / 2, _y + 20, "ESC quits.  Values written by this demo use the service \"gmbm_demo\".", BM_COL_DIM, fa_center);
