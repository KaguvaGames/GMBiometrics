if (cancel_at > 0 && current_time >= cancel_at)
{
    cancel_at = 0;
    bm_log("biometrics_cancel() -> " + bm_error_name(biometrics_cancel()));
}
