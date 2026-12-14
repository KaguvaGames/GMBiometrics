// GMBiometrics shared core (Windows, macOS, Linux, iOS): argument checks, the one-prompt slot, the storage worker,
// the last error, and the "every callback exactly once" rule. The platform files only talk to the OS.
#include "bm_core.h"

#include <algorithm>
#include <atomic>
#include <condition_variable>
#include <deque>
#include <memory>
#include <mutex>
#include <thread>

using namespace gm_structs;

namespace bm
{
namespace
{
const char* kVersion = "1.0.0";

// ---- last error (game thread calls) ------------------------------------------------------------------------------
std::mutex g_err_mutex;
std::int32_t g_err_code = kOk;
std::string g_err_msg;

void set_error(std::int32_t code, const std::string& msg)
{
    std::lock_guard<std::mutex> lk(g_err_mutex);
    g_err_code = code;
    g_err_msg = code == kOk ? std::string() : (msg.empty() ? std::string(error_name(code)) : msg);
}

std::int32_t fail(std::int32_t code, const std::string& msg = std::string())
{
    set_error(code, msg);
    return code;
}

// ---- service -----------------------------------------------------------------------------------------------------
std::mutex g_service_mutex;
std::string g_service; // "" = default

std::string current_service()
{
    std::lock_guard<std::mutex> lk(g_service_mutex);
    if (!g_service.empty()) return g_service;
    std::string s = plat_default_service();
    return s.empty() ? std::string("GMBiometrics") : s;
}

// ---- prompt slot -------------------------------------------------------------------------------------------------
std::mutex g_prompt_mutex;
bool g_prompt_open = false;
bool g_prompt_cancel_requested = false;
std::function<void()> g_prompt_cancel;

// ---- storage worker ----------------------------------------------------------------------------------------------
struct Job
{
    std::function<void()> run;     // does the work and calls the callback
    std::function<void()> abandon; // calls the callback with AppCancel (shutdown before the job ran)
};

class Worker
{
public:
    void post(Job job)
    {
        {
            std::lock_guard<std::mutex> lk(m_);
            if (!thread_.joinable()) {
                stop_ = false;
                thread_ = std::thread([this] { loop(); });
            }
            jobs_.push_back(std::move(job));
        }
        cv_.notify_one();
    }

    void stop()
    {
        std::deque<Job> left;
        {
            std::lock_guard<std::mutex> lk(m_);
            stop_ = true;
            left.swap(jobs_);
        }
        cv_.notify_one();
        if (thread_.joinable()) thread_.join();
        for (auto& j : left)
            if (j.abandon) j.abandon();
    }

private:
    void loop()
    {
        plat_worker_thread_start();
        for (;;) {
            Job job;
            {
                std::unique_lock<std::mutex> lk(m_);
                cv_.wait(lk, [this] { return stop_ || !jobs_.empty(); });
                if (stop_) break;
                job = std::move(jobs_.front());
                jobs_.pop_front();
            }
            if (job.run) job.run();
        }
        plat_worker_thread_end();
    }

    std::mutex m_;
    std::condition_variable cv_;
    std::deque<Job> jobs_;
    std::thread thread_;
    bool stop_ = false;
};

Worker& worker()
{
    static Worker w;
    return w;
}

std::atomic<bool> g_shut_down{false};

// ---- helpers -----------------------------------------------------------------------------------------------------
bool valid_utf8_text(std::string_view s)
{
    for (char c : s)
        if (c == '\0') return false;
    return true;
}

std::int32_t check_key(std::string_view key, std::string& msg)
{
    if (key.empty()) { msg = "the key is empty"; return kInvalidArgument; }
    if (key.size() > kMaxKeyBytes) { msg = "the key is longer than 120 bytes (UTF-8)"; return kInvalidArgument; }
    if (!valid_utf8_text(key)) { msg = "the key contains a NUL character"; return kInvalidArgument; }
    return kOk;
}

AuthRequest resolve(const std::optional<BiometricsAuthOptions>& o, std::int32_t& err, std::string& msg)
{
    AuthRequest r;
    err = kOk;
    if (o) {
        if (o->reason && !o->reason->empty()) r.reason = *o->reason;
        if (o->title && !o->title->empty()) r.title = *o->title;
        if (o->subtitle) r.subtitle = *o->subtitle;
        if (o->cancel_text && !o->cancel_text->empty()) r.cancel_text = *o->cancel_text;
        if (o->fallback_text) { r.has_fallback_text = true; r.fallback_text = *o->fallback_text; }
        if (o->allow_device_credential) r.allow_device_credential = *o->allow_device_credential;
        if (o->confirmation_required) r.confirmation_required = *o->confirmation_required;
        if (o->strength) {
            r.strength = *o->strength;
            if (r.strength != kStrengthStrong && r.strength != kStrengthWeak) {
                err = kInvalidArgument;
                msg = "options.strength must be BiometricsStrength.Strong or BiometricsStrength.Weak";
            }
        }
    }
    if (r.reason.empty()) r.reason = "Confirm it's you";
    if (r.title.empty()) r.title = r.reason;
    if (r.cancel_text.empty()) r.cancel_text = "Cancel";
    return r;
}

BiometricsAuthResult auth_result(const Outcome& o)
{
    BiometricsAuthResult r{};
    r.success = o.error == kOk;
    r.error = o.error;
    r.message = o.message.empty() ? std::string(error_name(o.error)) : o.message;
    r.method = r.success ? o.method : kMethodNone;
    r.platform_code = o.platform_code;
    return r;
}

BiometricsStorageResult storage_result(const char* op, const std::string& key, const Outcome& o, const std::string& value,
                                       std::int32_t access)
{
    BiometricsStorageResult r{};
    r.success = o.error == kOk;
    r.error = o.error;
    r.message = o.message.empty() ? std::string(error_name(o.error)) : o.message;
    r.operation = op;
    r.key = key;
    r.value = r.success ? value : std::string();
    r.access = access;
    r.method = r.success ? o.method : kMethodNone;
    r.platform_code = o.platform_code;
    return r;
}

Outcome outcome(std::int32_t error, std::string msg = std::string())
{
    Outcome o;
    o.error = error;
    o.message = std::move(msg);
    return o;
}
} // namespace

// =====================================================================================================================
const char* error_name(std::int32_t e)
{
    switch (e) {
        case kOk: return "Ok";
        case kUnsupported: return "Unsupported";
        case kInvalidArgument: return "InvalidArgument";
        case kBusy: return "Busy: another prompt is open";
        case kNoHardware: return "NoHardware: no biometric sensor";
        case kHardwareUnavailable: return "HardwareUnavailable";
        case kNotEnrolled: return "NotEnrolled: no biometrics enrolled";
        case kNoDeviceCredential: return "NoDeviceCredential: no PIN / passcode / password is set";
        case kLockout: return "Lockout: too many attempts";
        case kLockoutPermanent: return "LockoutPermanent: unlock with the device PIN / passcode";
        case kUserCancel: return "UserCancel";
        case kSystemCancel: return "SystemCancel";
        case kAppCancel: return "AppCancel";
        case kUserFallback: return "UserFallback";
        case kAuthFailed: return "AuthFailed: not recognised";
        case kTimeout: return "Timeout";
        case kNotFound: return "NotFound";
        case kKeyInvalidated: return "KeyInvalidated: the biometrics changed; the value was deleted";
        case kStorageError: return "StorageError";
        case kSecurityUpdateRequired: return "SecurityUpdateRequired";
        case kNotInteractive: return "NotInteractive: no window to show the prompt in";
        case kValueTooLarge: return "ValueTooLarge: the value is over 1 MiB";
        default: return "Unknown";
    }
}

bool prompt_begin()
{
    std::lock_guard<std::mutex> lk(g_prompt_mutex);
    if (g_prompt_open) return false;
    g_prompt_open = true;
    g_prompt_cancel_requested = false;
    g_prompt_cancel = nullptr;
    return true;
}

void prompt_set_cancel(std::function<void()> cancel)
{
    bool cancel_now = false;
    {
        std::lock_guard<std::mutex> lk(g_prompt_mutex);
        if (!g_prompt_open) return;
        g_prompt_cancel = cancel;
        cancel_now = g_prompt_cancel_requested;
    }
    if (cancel_now && cancel) cancel(); // biometrics_cancel() came before the prompt was up
}

void prompt_end()
{
    std::lock_guard<std::mutex> lk(g_prompt_mutex);
    g_prompt_open = false;
    g_prompt_cancel = nullptr;
}

bool prompt_cancel_requested()
{
    std::lock_guard<std::mutex> lk(g_prompt_mutex);
    return g_prompt_cancel_requested;
}

// =====================================================================================================================
// API
// =====================================================================================================================

BiometricsInfo api_get_info()
{
    BiometricsInfo info{};
    info.status = kUnsupported;
    plat_info(info);
    info.storage_supported = plat_storage_supported();
    info.storage_hardware_gated = info.storage_supported && plat_storage_hardware_gated();
    set_error(kOk, {});
    return info;
}

std::int32_t api_can_authenticate(bool allow_device_credential, std::int32_t strength)
{
    if (strength != kStrengthStrong && strength != kStrengthWeak)
        return fail(kInvalidArgument, "strength must be BiometricsStrength.Strong or BiometricsStrength.Weak");
    std::int32_t code = 0;
    std::string msg;
    std::int32_t e = plat_can_authenticate(allow_device_credential, strength, code, msg);
    set_error(e, msg);
    return e;
}

std::int32_t api_authenticate(const std::optional<BiometricsAuthOptions>& options, const GMFunction& callback)
{
    if (!callback) return fail(kInvalidArgument, "callback is not a function");
    GMFunction cb = callback;
    auto refuse = [&](std::int32_t e, const std::string& msg) {
        Outcome o = outcome(e, msg);
        cb.call(auth_result(o));
        return fail(e, msg);
    };
    if (g_shut_down) return refuse(kAppCancel, "the extension was shut down");

    std::int32_t err = kOk;
    std::string msg;
    AuthRequest req = resolve(options, err, msg);
    if (err != kOk) return refuse(err, msg);

    // Busy first: an open prompt explains why the hardware may read as unavailable right now
    if (api_is_busy()) return refuse(kBusy, "another prompt is open");
    std::int32_t code = 0;
    err = plat_can_authenticate(req.allow_device_credential, req.strength, code, msg);
    if (err != kOk) {
        Outcome o = outcome(err, msg);
        o.platform_code = code;
        cb.call(auth_result(o));
        return fail(err, msg);
    }
    if (!prompt_begin()) return refuse(kBusy, "another prompt is open");

    auto once = std::make_shared<std::atomic<bool>>(false);
    err = plat_authenticate(req, [cb, once](const Outcome& o) {
        if (once->exchange(true)) return;
        Outcome fixed = o;
        if (fixed.error != kOk && prompt_cancel_requested() &&
            (fixed.error == kUserCancel || fixed.error == kSystemCancel || fixed.error == kUnknown)) {
            fixed.error = kAppCancel;
            fixed.message = "cancelled by biometrics_cancel()";
        }
        prompt_end();
        cb.call(auth_result(fixed));
    });
    if (err != kOk) {
        prompt_end();
        return refuse(err, std::string(error_name(err)));
    }
    set_error(kOk, {});
    return kOk;
}

std::int32_t api_cancel()
{
    std::function<void()> cancel;
    {
        std::lock_guard<std::mutex> lk(g_prompt_mutex);
        if (!g_prompt_open) return fail(kNotFound, "no prompt is open");
        g_prompt_cancel_requested = true;
        cancel = g_prompt_cancel;
    }
    if (cancel) cancel();
    set_error(kOk, {});
    return kOk;
}

bool api_is_busy()
{
    std::lock_guard<std::mutex> lk(g_prompt_mutex);
    return g_prompt_open;
}

std::int32_t api_storage_set(std::string_view key_in, std::string_view value_in, std::int32_t access, const GMFunction& callback)
{
    if (!callback) return fail(kInvalidArgument, "callback is not a function");
    GMFunction cb = callback;
    std::string key(key_in), value(value_in);
    auto refuse = [&](std::int32_t e, const std::string& msg) {
        cb.call(storage_result("set", key, outcome(e, msg), {}, access));
        return fail(e, msg);
    };
    if (g_shut_down) return refuse(kAppCancel, "the extension was shut down");
    if (!plat_storage_supported()) return refuse(kUnsupported, "secure storage is not available on this platform");

    std::string msg;
    std::int32_t e = check_key(key, msg);
    if (e != kOk) return refuse(e, msg);
    if (value.size() > kMaxValueBytes) return refuse(kValueTooLarge, "the value is over 1 MiB (UTF-8)");
    if (!valid_utf8_text(value)) return refuse(kInvalidArgument, "the value contains a NUL character");
    if (access != kAccessNone && access != kAccessBiometry && access != kAccessBiometryOrCredential)
        return refuse(kInvalidArgument, "access must be a BiometricsAccess value");
    if (access != kAccessNone) {
        std::int32_t code = 0;
        e = plat_can_authenticate(access == kAccessBiometryOrCredential, kStrengthStrong, code, msg);
        if (e != kOk) return refuse(e, msg.empty() ? std::string(error_name(e)) : msg);
    }

    std::string service = current_service();
    worker().post(Job{
        [cb, service, key, value, access] {
            Outcome o;
            o.error = plat_store_set(service, key, value, access, o);
            cb.call(storage_result("set", key, o, {}, access));
        },
        [cb, key, access] { cb.call(storage_result("set", key, outcome(kAppCancel, "the extension was shut down"), {}, access)); }});
    set_error(kOk, {});
    return kOk;
}

std::int32_t api_storage_get(std::string_view key_in, const std::optional<BiometricsAuthOptions>& options, const GMFunction& callback)
{
    if (!callback) return fail(kInvalidArgument, "callback is not a function");
    GMFunction cb = callback;
    std::string key(key_in);
    auto refuse = [&](std::int32_t e, const std::string& msg) {
        cb.call(storage_result("get", key, outcome(e, msg), {}, -1));
        return fail(e, msg);
    };
    if (g_shut_down) return refuse(kAppCancel, "the extension was shut down");
    if (!plat_storage_supported()) return refuse(kUnsupported, "secure storage is not available on this platform");

    std::string msg;
    std::int32_t e = check_key(key, msg);
    if (e != kOk) return refuse(e, msg);
    AuthRequest req = resolve(options, e, msg);
    if (e != kOk) return refuse(e, msg);

    std::string service = current_service();
    worker().post(Job{
        [cb, service, key, req] {
            Outcome o;
            std::string value;
            std::int32_t access = -1;
            o.error = plat_store_get(service, key, req, value, access, o);
            if (o.error != kOk && o.error != kBusy && prompt_cancel_requested() &&
                (o.error == kUserCancel || o.error == kSystemCancel)) {
                o.error = kAppCancel;
                o.message = "cancelled by biometrics_cancel()";
            }
            cb.call(storage_result("get", key, o, value, access));
        },
        [cb, key] { cb.call(storage_result("get", key, outcome(kAppCancel, "the extension was shut down"), {}, -1)); }});
    set_error(kOk, {});
    return kOk;
}

bool api_storage_exists(std::string_view key)
{
    if (!plat_storage_supported()) { fail(kUnsupported, "secure storage is not available on this platform"); return false; }
    std::string msg;
    std::int32_t e = check_key(key, msg);
    if (e != kOk) { fail(e, msg); return false; }
    e = plat_store_exists(current_service(), std::string(key), msg);
    if (e == kNotFound) { set_error(kOk, {}); return false; }
    if (e != kOk) { fail(e, msg); return false; }
    set_error(kOk, {});
    return true;
}

std::int32_t api_storage_delete(std::string_view key)
{
    if (!plat_storage_supported()) return fail(kUnsupported, "secure storage is not available on this platform");
    std::string msg;
    std::int32_t e = check_key(key, msg);
    if (e != kOk) return fail(e, msg);
    e = plat_store_delete(current_service(), std::string(key), msg);
    set_error(e, msg);
    return e;
}

std::int32_t api_storage_clear()
{
    if (!plat_storage_supported()) return fail(kUnsupported, "secure storage is not available on this platform");
    std::string msg;
    std::int32_t e = plat_store_clear(current_service(), msg);
    set_error(e, msg);
    return e;
}

std::vector<std::string> api_storage_keys()
{
    std::vector<std::string> keys;
    if (!plat_storage_supported()) { fail(kUnsupported, "secure storage is not available on this platform"); return keys; }
    std::string msg;
    std::int32_t e = plat_store_keys(current_service(), keys, msg);
    if (e != kOk) { keys.clear(); fail(e, msg); return keys; }
    std::sort(keys.begin(), keys.end());
    set_error(kOk, {});
    return keys;
}

std::int32_t api_set_service(std::string_view service)
{
    if (service.size() > kMaxServiceBytes) return fail(kInvalidArgument, "the service name is longer than 100 bytes");
    if (!valid_utf8_text(service)) return fail(kInvalidArgument, "the service name contains a NUL character");
    {
        std::lock_guard<std::mutex> lk(g_service_mutex);
        g_service = std::string(service);
    }
    set_error(kOk, {});
    return kOk;
}

std::string api_get_service()
{
    return current_service();
}

std::int32_t api_get_last_error_code()
{
    std::lock_guard<std::mutex> lk(g_err_mutex);
    return g_err_code;
}

std::string api_get_last_error()
{
    std::lock_guard<std::mutex> lk(g_err_mutex);
    return g_err_msg;
}

std::string api_get_version()
{
    return kVersion;
}

void api_shutdown()
{
    if (g_shut_down.exchange(true)) return;
    api_cancel();
    plat_interrupt();
    worker().stop();
    plat_shutdown();
}
} // namespace bm
