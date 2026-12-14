/// Authenticate page
cancel_at = 0;  // current_time at which to call biometrics_cancel (0 = never)

start = function(_label, _options)
{
    var _ret = biometrics_authenticate(_options, bm_on_auth_result);
    bm_log(_label + " -> " + bm_error_name(_ret));
};
