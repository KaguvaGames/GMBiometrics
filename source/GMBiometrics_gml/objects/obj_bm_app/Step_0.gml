if (keyboard_check_pressed(vk_escape))
{
    global.bm_focus = "";
    if (room != rm_bm_menu) room_goto(rm_bm_menu);
    else game_end();
}

if (!autotest) exit;
if (room == rm_bm_tests)
{
    // the self-test page runs the checks; wait for them (or 4 minutes; 20 with a person answering)
    var _r = global.bm_runner;
    var _done = is_struct(_r) && _r.done;
    if (!_done && current_time - autotest_start < (GMBM_MATCH || GMBM_PERSON ? 3000000 : 240000)) exit;
    screen_save(game_save_id + "gmbm_autotest_" + room_get_name(room) + ".png");
    if (is_struct(_r))
    {
        var _n = array_length(_r.results);
        global.bm_autotest_log($"checks: {_r.passed} passed, {_n - _r.passed} failed, {_n} total");
        global.bm_autotest_log(_done && _r.passed == _n ? "done RESULT=PASS" : "done RESULT=FAIL");
    }
    else global.bm_autotest_log("done RESULT=FAIL (no runner)");
    autotest = false; // game_end takes some frames on Android
    game_end();
    exit;
}
if (--autotest_timer <= 0)
{
    if (autotest_index >= 0)
    {
        var _name = room_get_name(room);
        screen_save(game_save_id + "gmbm_autotest_" + _name + ".png");
        global.bm_autotest_log($"page {_name} shown");
    }
    autotest_index++;
    if (autotest_index < array_length(autotest_rooms))
    {
        room_goto(autotest_rooms[autotest_index]);
        autotest_timer = 45;
    }
}
