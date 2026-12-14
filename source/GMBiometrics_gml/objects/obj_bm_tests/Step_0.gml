global.bm_runner.step();
if (mouse_wheel_down()) scroll = min(scroll + 3, max(0, array_length(global.bm_runner.results) - 26));
if (mouse_wheel_up()) scroll = max(scroll - 3, 0);
if (keyboard_check_pressed(ord("R")) && global.bm_runner.done) global.bm_runner = new BmRunner();
