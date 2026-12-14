var _r = global.bm_runner;
bm_draw_header("Self-test", "Storage round trips, errors, services and prompt + cancel (failures first). R runs it again; the wheel scrolls.");
var _n = array_length(_r.results);
var _total = array_length(_r.checks);
var _txt = _r.done ? $"{_r.passed} / {_n} passed" : $"running {_r.index + 1} / {_total}: {_r.checks[min(_r.index, _total - 1)].name}";
bm_ui_text(24, 66, _txt, _r.done ? (_r.passed == _n ? BM_COL_OK : BM_COL_BAD) : BM_COL_TEXT);

var _list = [];
for (var _i = 0; _i < _n; _i++) if (!_r.results[_i].pass) array_push(_list, _r.results[_i]);
for (var _i = 0; _i < _n; _i++) if (_r.results[_i].pass) array_push(_list, _r.results[_i]);
var _col_w = 616, _per_col = 26;
for (var _i = scroll; _i < min(array_length(_list), scroll + _per_col * 2); _i++)
{
    var _k = _i - scroll;
    var _x = 24 + (_k div _per_col) * (_col_w + 16);
    var _y = 96 + (_k mod _per_col) * 22;
    var _c = _list[_i];
    bm_ui_text(_x, _y, _c.pass ? "PASS" : "FAIL", _c.pass ? BM_COL_OK : BM_COL_BAD);
    var _t = _c.name;
    if (!_c.pass) _t += "   " + _c.detail;
    bm_ui_text(_x + 56, _y, bm_fit(_t, _col_w - 60), _c.pass ? BM_COL_TEXT : BM_COL_BAD);
}
