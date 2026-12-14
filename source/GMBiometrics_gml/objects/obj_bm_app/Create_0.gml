/// GMBiometrics demo app: shared state, footer, autotest. Persistent: lives across every demo room.

global.bm_log = [];
global.bm_focus = "";        // which text field has the keyboard
global.bm_ok = extension_exists("GMBiometrics") && biometrics_get_version() != undefined;
global.bm_runner = undefined;
global.bm_autotest_note = "";
window_set_caption("GMBiometrics demo");
if (global.bm_ok) show_debug_message("[GMBiometrics demo] GMBiometrics " + biometrics_get_version());

// Unattended run (test machines): GMBM_AUTOTEST=1 (or the command-line argument -autotest) visits every page, runs
// the self-test, saves a screenshot of each page and writes gmbm_autotest_log.txt to the save folder, then quits.
autotest = GMBM_AUTOTEST || environment_get_variable("GMBM_AUTOTEST") != "";
for (var _i = 0; _i < parameter_count(); _i++) if (parameter_string(_i) == "-autotest") autotest = true;
autotest_rooms = [rm_bm_info, rm_bm_auth, rm_bm_storage, rm_bm_tests];
autotest_index = -1;
autotest_timer = 30;
autotest_start = current_time;

/// Appends a line to <save folder>/gmbm_autotest_log.txt (show_debug_message does not reach -debugoutput)
global.bm_autotest_log = function(_line)
{
    show_debug_message("[GMBiometrics autotest] " + _line);
    var _f = file_text_open_append(game_save_id + "gmbm_autotest_log.txt");
    file_text_write_string(_f, _line);
    file_text_writeln(_f);
    file_text_close(_f);
};
global.bm_autotest = autotest;
if (autotest)
{
    if (file_exists(game_save_id + "gmbm_autotest_log.txt")) file_delete(game_save_id + "gmbm_autotest_log.txt");
    global.bm_autotest_log("start os=" + string(os_type) + " browser=" + string(os_browser) + " ok=" + string(global.bm_ok)
        + (global.bm_ok ? " version=" + biometrics_get_version() + " service=" + biometrics_get_service() : ""));
    // a GML error must not hang the run on a dialog
    exception_unhandled_handler(function(_e)
    {
        global.bm_autotest_log("GML ERROR " + string(_e.message) + " | " + string(_e.longMessage));
        global.bm_autotest_log("done RESULT=FAIL (GML error)");
        return 0;
    });
}
