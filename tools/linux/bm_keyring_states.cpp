// Calls the Linux storage code directly in states the demo's autotest cannot reach by itself. Built and run by
// bm_keyring_states.sh:  ./states locked   (keyring unlocked at the start, locked here)   |   ./states none (no default keyring)
#include "bm_platform.h"
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <future>
#include <thread>
using namespace bm;
namespace bm { const char* error_name(std::int32_t) { return "?"; } }
static int bad = 0;
static double now() { return std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
static void check(const char* name, bool ok, std::int32_t e, const std::string& m, double t0)
{
    printf("%s %s  (error %d '%s', %.2f s)\n", ok ? "PASS" : "FAIL", name, (int)e, m.c_str(), now() - t0);
    fflush(stdout);
    if (!ok) bad++;
}
int main(int argc, char** argv)
{
    bool locked = argc > 1 && !strcmp(argv[1], "locked");
    const std::string svc = "gmbm_states";
    std::string m; Outcome o; double t = now(); std::int32_t e;
    if (locked) {
        e = plat_store_set(svc, "k", "secret", 0, o); check("set while unlocked", e == kOk, e, o.message, t);
        int r = system("busctl --user call org.freedesktop.secrets /org/freedesktop/secrets org.freedesktop.Secret.Service Lock ao 1 "
                       "$(busctl --user call org.freedesktop.secrets /org/freedesktop/secrets org.freedesktop.Secret.Service ReadAlias s default | cut -d'\"' -f2) > /dev/null");
        (void)r;
        t = now(); e = plat_store_exists(svc, "k", m); check("exists while locked: Ok, no dialog", e == kOk && now() - t < 2, e, m, t);
        std::vector<std::string> ks; t = now(); e = plat_store_keys(svc, ks, m); check("keys while locked: 1 key, no dialog", e == kOk && ks.size() == 1 && now() - t < 2, e, m, t);
        t = now(); e = plat_store_delete(svc, "k", m); check("delete while locked: no dialog, the value stays or goes as reported", now() - t < 2 && (plat_store_exists(svc, "k", m) == kOk) == (e != kOk), e, m, t);
        t = now(); e = plat_store_clear("gmbm_other", m); check("clear another service while locked: Ok, no dialog", e == kOk && now() - t < 2, e, m, t);
    } else {
        std::vector<std::string> ks; e = plat_store_keys(svc, ks, m); check("keys without a keyring: empty", e == kOk && ks.empty(), e, m, t);
        t = now(); e = plat_store_get(svc, "k", AuthRequest{}, m, e, o); check("get without a keyring: NotFound", e == kNotFound && now() - t < 2, e, o.message, t);
        t = now(); e = plat_store_clear(svc, m); check("clear without a keyring: Ok", e == kOk, e, m, t);
    }
    // the call that has to ask the person, on another thread like the extension's storage worker
    Outcome w; t = now();
    auto f = std::async(std::launch::async, [&] {
        std::string v; std::int32_t a = -1;
        return locked ? plat_store_get(svc, "k", AuthRequest{}, v, a, w) : plat_store_set(svc, "k", "v", 0, w);
    });
    bool waits = f.wait_for(std::chrono::seconds(4)) == std::future_status::timeout;
    if (argc > 2) { int r = system(argv[2]); (void)r; }                        // e.g. a screenshot, or Escape
    if (argc > 3) { e = f.get(); check("the person closes the dialog: UserCancel", waits && e == kUserCancel, e, w.message + " code " + std::to_string(w.platform_code), t); }
    else {
        check(locked ? "get while locked waits for the person" : "first set waits for the person", waits, waits ? 0 : f.get(), w.message, t);
        double t2 = now(); e = plat_store_exists(svc, "none", m); check("exists answers while the dialog is open", e == kNotFound && now() - t2 < 2, e, m, t2);
        t2 = now(); plat_interrupt(); if (waits) { e = f.get(); check("shutdown ends the wait: AppCancel", e == kAppCancel && now() - t2 < 2, e, w.message, t2); }
    }
    printf("%s\n", bad ? "RESULT=FAIL" : "RESULT=PASS");
    fflush(stdout);
    _Exit(bad);
}
