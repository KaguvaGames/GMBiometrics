// GMBiometrics for Linux:
//   - authentication: none. Linux desktops have no common biometric API a game can call (fprintd works through PAM
//     and polkit, not as a "confirm it's you" prompt), so biometrics_authenticate answers Unsupported.
//   - storage: the desktop's Secret Service (GNOME Keyring, KWallet 5.97+, KeePassXC) through libsecret, which is
//     loaded at run time with dlopen: the game builds without its headers and still starts on a system without it
//     (then storage_supported is false). Values can only use BiometricsAccess.None.
#if defined(__linux__) && !defined(__ANDROID__)

#include "bm_platform.h"

#include <dlfcn.h>
#include <unistd.h>

#include <algorithm>
#include <atomic>
#include <chrono>
#include <climits>
#include <cstring>
#include <mutex>

namespace bm
{
namespace
{
// ---- the parts of libsecret / GLib we use (stable public ABI) ----------------------------------------------------
typedef int gboolean;
typedef unsigned int GQuark;
struct GError { GQuark domain; int code; char* message; };
struct GList { void* data; GList* next; GList* prev; };
struct GHashTable;

enum { SECRET_SCHEMA_NONE = 0, SECRET_SCHEMA_DONT_MATCH_NAME = 1 << 1 };
enum { SECRET_SCHEMA_ATTRIBUTE_STRING = 0, SECRET_SCHEMA_ATTRIBUTE_INTEGER = 1 };
enum { SECRET_SEARCH_ALL = 1 << 1, SECRET_SEARCH_UNLOCK = 1 << 2 };
struct SecretSchemaAttribute { const char* name; int type; };
struct SecretSchema
{
    const char* name;
    int flags;
    SecretSchemaAttribute attributes[32];
    int reserved;
    void* reserved1; void* reserved2; void* reserved3; void* reserved4; void* reserved5; void* reserved6; void* reserved7;
};

typedef void (*ready_fn)(void* source, void* result, void* user_data);
typedef void (*store_fn)(const SecretSchema*, const char* collection, const char* label, const char* password, void* cancellable,
                         ready_fn, void* user_data, ...);
typedef gboolean (*store_finish_fn)(void* result, GError** error);
typedef void (*lookup_fn)(const SecretSchema*, void* cancellable, ready_fn, void* user_data, ...);
typedef char* (*lookup_finish_fn)(void* result, GError** error);
typedef gboolean (*clear_fn)(const SecretSchema*, void* cancellable, GError** error, ...);
typedef void (*free_fn)(char*);
typedef GList* (*search_fn)(const SecretSchema*, int flags, void* cancellable, GError** error, ...);
typedef GHashTable* (*get_attrs_fn)(void* retrievable);
typedef void* (*hash_lookup_fn)(GHashTable*, const void* key);
typedef void (*hash_unref_fn)(GHashTable*);
typedef void (*list_free_full_fn)(GList*, void (*)(void*));
typedef void (*object_unref_fn)(void*);
typedef void (*error_free_fn)(GError*);
typedef const char* (*quark_to_string_fn)(GQuark);
typedef void* (*cancellable_new_fn)();
typedef void (*pointer_fn)(void*);
typedef gboolean (*iteration_fn)(void* context, gboolean may_block);
typedef void* (*timeout_source_new_fn)(unsigned ms);
typedef gboolean (*source_fn)(void*);
typedef void (*source_set_callback_fn)(void* source, source_fn, void* data, void* destroy);
typedef unsigned (*source_attach_fn)(void* source, void* context);

struct Lib
{
    void* handle = nullptr;
    store_fn store = nullptr;
    store_finish_fn store_finish = nullptr;
    lookup_fn lookup = nullptr;
    lookup_finish_fn lookup_finish = nullptr;
    clear_fn clear = nullptr;
    free_fn password_free = nullptr;
    search_fn search = nullptr;                  // libsecret 0.19+
    get_attrs_fn get_attributes = nullptr;       // secret_retrievable_get_attributes, 0.19+
    hash_lookup_fn hash_lookup = nullptr;
    hash_unref_fn hash_unref = nullptr;
    list_free_full_fn list_free_full = nullptr;
    object_unref_fn object_unref = nullptr;
    error_free_fn error_free = nullptr;
    quark_to_string_fn quark_to_string = nullptr;
    cancellable_new_fn cancellable_new = nullptr;
    pointer_fn cancel = nullptr;
    cancellable_new_fn context_new = nullptr;
    pointer_fn context_push = nullptr, context_pop = nullptr, context_unref = nullptr;
    iteration_fn iteration = nullptr;
    timeout_source_new_fn timeout_source_new = nullptr;
    source_set_callback_fn source_set_callback = nullptr;
    source_attach_fn source_attach = nullptr;
    pointer_fn source_destroy = nullptr, source_unref = nullptr;
    bool can_search() const { return search && list_free_full && object_unref; }
    bool ok() const { 
        return store && store_finish && lookup && lookup_finish && clear && password_free && error_free && object_unref && cancellable_new &&
               cancel && context_new && context_push && context_pop && context_unref && iteration && timeout_source_new &&
               source_set_callback && source_attach && source_destroy && source_unref;
    }
};

Lib& lib()
{
    static Lib l;
    static std::once_flag once;
    std::call_once(once, [] {
        l.handle = dlopen("libsecret-1.so.0", RTLD_NOW | RTLD_LOCAL);
        if (!l.handle) return;
        auto sym = [](const char* n) { return dlsym(l.handle, n); };
        l.store = (store_fn)sym("secret_password_store");
        l.store_finish = (store_finish_fn)sym("secret_password_store_finish");
        l.lookup = (lookup_fn)sym("secret_password_lookup");
        l.lookup_finish = (lookup_finish_fn)sym("secret_password_lookup_finish");
        l.clear = (clear_fn)sym("secret_password_clear_sync");
        l.password_free = (free_fn)sym("secret_password_free");
        l.search = (search_fn)sym("secret_password_search_sync");
        l.get_attributes = (get_attrs_fn)sym("secret_retrievable_get_attributes");
        l.hash_lookup = (hash_lookup_fn)sym("g_hash_table_lookup");
        l.hash_unref = (hash_unref_fn)sym("g_hash_table_unref");
        l.list_free_full = (list_free_full_fn)sym("g_list_free_full");
        l.object_unref = (object_unref_fn)sym("g_object_unref");
        l.error_free = (error_free_fn)sym("g_error_free");
        l.quark_to_string = (quark_to_string_fn)sym("g_quark_to_string");
        l.cancellable_new = (cancellable_new_fn)sym("g_cancellable_new");
        l.cancel = (pointer_fn)sym("g_cancellable_cancel");
        l.context_new = (cancellable_new_fn)sym("g_main_context_new");
        l.context_push = (pointer_fn)sym("g_main_context_push_thread_default");
        l.context_pop = (pointer_fn)sym("g_main_context_pop_thread_default");
        l.context_unref = (pointer_fn)sym("g_main_context_unref");
        l.iteration = (iteration_fn)sym("g_main_context_iteration");
        l.timeout_source_new = (timeout_source_new_fn)sym("g_timeout_source_new");
        l.source_set_callback = (source_set_callback_fn)sym("g_source_set_callback");
        l.source_attach = (source_attach_fn)sym("g_source_attach");
        l.source_destroy = (pointer_fn)sym("g_source_destroy");
        l.source_unref = (pointer_fn)sym("g_source_unref");
    });
    return l;
}

const SecretSchema* schema()
{
    static SecretSchema s = [] {
        SecretSchema x{};
        x.name = "com.gmbiometrics.Value";
        x.flags = SECRET_SCHEMA_NONE;
        x.attributes[0] = {"service", SECRET_SCHEMA_ATTRIBUTE_STRING};
        x.attributes[1] = {"key", SECRET_SCHEMA_ATTRIBUTE_STRING};
        x.attributes[2] = {nullptr, 0};
        return x;
    }();
    return &s;
}

void* object_ref(void* o)
{
    static auto ref = (void* (*)(void*))dlsym(lib().handle, "g_object_ref");
    return ref(o);
}

std::string take_error(GError* e, int& code)
{
    std::string m = e && e->message ? e->message : "unknown error";
    code = e ? e->code : 0;
    if (e) lib().error_free(e);
    return m;
}

std::int32_t failed(GError* e, std::string& message, std::int32_t* platform_code = nullptr)
{
    int code = 0;
    message = "Secret Service: " + take_error(e, code);
    if (platform_code) *platform_code = code;
    return kStorageError;
}

std::atomic<bool> g_interrupted{false}; // shutdown has begun

// Set and get may open a keyring dialog and wait for the person, so the storage worker runs libsecret's asynchronous
// calls in its own main context. (Cancelling the blocking versions from another thread sometimes never wakes them.)
// Start gets the cancellable, the ready function and its user data; the result is a GAsyncResult to finish and unref,
// or null when the shutdown came first.
template <typename Start> void* run_call(Start start)
{
    struct Call { void* result = nullptr; };
    Lib& l = lib();
    if (g_interrupted) return nullptr;
    Call* call = new Call;
    void* context = l.context_new();
    void* cancellable = l.cancellable_new();
    l.context_push(context);
    start(cancellable, +[](void*, void* result, void* user) { static_cast<Call*>(user)->result = object_ref(result); }, call);
    void* tick = l.timeout_source_new(100); // wakes the loop to look at g_interrupted
    l.source_set_callback(tick, +[](void*) -> gboolean { return 1; }, nullptr, nullptr);
    l.source_attach(tick, context);
    bool cancelled = false;
    auto deadline = std::chrono::steady_clock::time_point::max();
    while (!call->result && std::chrono::steady_clock::now() < deadline) {
        l.iteration(context, 1);
        if (g_interrupted && !cancelled) { // closes the dialog; do not count on an answer
            cancelled = true;
            l.cancel(cancellable);
            deadline = std::chrono::steady_clock::now() + std::chrono::milliseconds(500);
        }
    }
    l.source_destroy(tick);
    l.source_unref(tick);
    l.context_pop(context);
    void* result = call->result;
    if (result) { // else the call is still out there: it keeps `call` and the rest (the game is ending)
        delete call;
        l.object_unref(cancellable);
        l.context_unref(context);
    }
    return result;
}
std::int32_t interrupted(std::string& message) { message = "the extension was shut down"; return kAppCancel; }

// Looks for a stored value without unlocking the keyring (so it never opens a dialog). Needs can_search()
std::int32_t find(const std::string& service, const std::string& key, std::string& message)
{
    Lib& l = lib();
    GError* err = nullptr;
    GList* items = l.search(schema(), SECRET_SEARCH_ALL, nullptr, &err, "service", service.c_str(), "key", key.c_str(), (char*)nullptr);
    bool found = items != nullptr;
    if (items) l.list_free_full(items, l.object_unref);
    if (err) return failed(err, message);
    if (!found) { message = "no value under this key"; return kNotFound; }
    return kOk;
}
const char* const kLocked = "the keyring is locked and was not unlocked";
// libsecret may be called from several threads: there is no lock here, because the storage worker can be waiting for
// the person to unlock the keyring while the game asks for something else.
} // namespace

const char* plat_name() { return "linux"; }

void plat_info(gm_structs::BiometricsInfo& out)
{
    out.supported = false;
    out.available = false;
    out.status = kUnsupported;
    out.backend = lib().ok() ? "libsecret (Secret Service)" : "none (libsecret-1.so.0 not found)";
}

std::int32_t plat_can_authenticate(bool, std::int32_t, std::int32_t&, std::string& message)
{
    message = "Linux has no biometric prompt for applications";
    return kUnsupported;
}

std::int32_t plat_authenticate(const AuthRequest&, std::function<void(const Outcome&)>) { return kUnsupported; }

bool plat_storage_supported() { return lib().ok(); }
bool plat_storage_hardware_gated() { return false; }

std::string plat_default_service()
{
    char buf[PATH_MAX] = {};
    ssize_t n = readlink("/proc/self/exe", buf, sizeof(buf) - 1);
    if (n <= 0) return std::string();
    std::string p(buf, (size_t)n);
    size_t slash = p.rfind('/');
    return slash == std::string::npos ? p : p.substr(slash + 1);
}

std::int32_t plat_store_set(const std::string& service, const std::string& key, const std::string& value, std::int32_t access, Outcome& out)
{
    if (access != kAccessNone) { out.message = "Linux has no biometric prompt: use BiometricsAccess.None"; return kUnsupported; }
    GError* err = nullptr;
    std::string label = service + " / " + key + " (GMBiometrics)";
    void* result = run_call([&](void* cancellable, ready_fn ready, void* user) {
        lib().store(schema(), nullptr /* default collection */, label.c_str(), value.c_str(), cancellable, ready, user, "service",
                    service.c_str(), "key", key.c_str(), (char*)nullptr);
    });
    if (!result) return interrupted(out.message);
    gboolean ok = lib().store_finish(result, &err);
    lib().object_unref(result);
    if (g_interrupted && (err || !ok)) { if (err) lib().error_free(err); return interrupted(out.message); }
    if (err) {
        // No default keyring (a desktop that signs in by itself): the keyring asks for a password for a new one. Closing
        // that dialog leaves libsecret storing into a keyring that does not exist
        const char* d = lib().quark_to_string ? lib().quark_to_string(err->domain) : nullptr;
        bool no_keyring = d && ((!strcmp(d, "secret-error") && err->code == 3 /* SECRET_ERROR_NO_SUCH_OBJECT */) ||
                                (!strcmp(d, "g-dbus-error-quark") && (err->code == 19 || err->code == 41) /* G_DBUS_ERROR_UNKNOWN_METHOD (what GLib services answer), _UNKNOWN_OBJECT */));
        std::int32_t e = failed(err, out.message, &out.platform_code);
        if (e == kStorageError && no_keyring) { e = kUserCancel; out.message = "there is no keyring, and none was created"; }
        return e;
    }
    if (!ok) { out.message = kLocked; return kUserCancel; } // the person closed the keyring's dialog
    out.message = "stored";
    return kOk;
}

std::int32_t plat_store_get(const std::string& service, const std::string& key, const AuthRequest&, std::string& value,
                            std::int32_t& access_out, Outcome& out)
{
    GError* err = nullptr;
    void* result = run_call([&](void* cancellable, ready_fn ready, void* user) {
        lib().lookup(schema(), cancellable, ready, user, "service", service.c_str(), "key", key.c_str(), (char*)nullptr);
    });
    if (!result) return interrupted(out.message);
    char* pw = lib().lookup_finish(result, &err);
    lib().object_unref(result);
    if (g_interrupted && !pw) { if (err) lib().error_free(err); return interrupted(out.message); }
    if (err) {
        if (pw) lib().password_free(pw);
        return failed(err, out.message, &out.platform_code);
    }
    if (!pw) {
        // a locked value that was not unlocked also reads as nothing: do not call it missing
        if (lib().can_search() && find(service, key, out.message) == kOk) { out.message = kLocked; return kUserCancel; }
        out.message = "no value under this key";
        return kNotFound;
    }
    value = pw;
    lib().password_free(pw); // secret_password_free wipes the memory
    access_out = kAccessNone;
    out.message = "read";
    return kOk;
}

std::int32_t plat_store_exists(const std::string& service, const std::string& key, std::string& message)
{
    if (lib().can_search()) return find(service, key, message);
    Outcome o;
    std::string v;
    std::int32_t access = -1;
    std::int32_t e = plat_store_get(service, key, AuthRequest{}, v, access, o);
    std::fill(v.begin(), v.end(), '\0');
    if (e != kOk && e != kNotFound) message = o.message;
    return e;
}

std::int32_t plat_store_delete(const std::string& service, const std::string& key, std::string& message)
{
    GError* err = nullptr;
    gboolean removed = lib().clear(schema(), nullptr, &err, "service", service.c_str(), "key", key.c_str(), (char*)nullptr);
    if (err) return failed(err, message);
    if (removed) return kOk;
    if (lib().can_search() && find(service, key, message) == kOk) { message = kLocked; return kStorageError; }
    message = "no value under this key";
    return kNotFound;
}

std::int32_t plat_store_clear(const std::string& service, std::string& message)
{
    GError* err = nullptr;
    lib().clear(schema(), nullptr, &err, "service", service.c_str(), (char*)nullptr);
    if (err) return failed(err, message);
    std::vector<std::string> left;
    std::string ignored;
    if (plat_store_keys(service, left, ignored) == kOk && !left.empty()) { message = kLocked; return kStorageError; }
    return kOk;
}

std::int32_t plat_store_keys(const std::string& service, std::vector<std::string>& keys, std::string& message)
{
    Lib& l = lib();
    if (!l.search || !l.get_attributes || !l.hash_lookup || !l.hash_unref || !l.list_free_full || !l.object_unref) {
        message = "listing keys needs libsecret 0.19 or newer";
        return kUnsupported;
    }
    GError* err = nullptr;
    GList* items = l.search(schema(), SECRET_SEARCH_ALL, nullptr, &err, "service", service.c_str(), (char*)nullptr);
    if (err) {
        if (items) l.list_free_full(items, l.object_unref);
        return failed(err, message);
    }
    int guard = 0;
    for (GList* it = items; it && guard < 1000000; it = it->next, ++guard) {
        GHashTable* attrs = l.get_attributes(it->data);
        if (!attrs) continue;
        const char* k = static_cast<const char*>(l.hash_lookup(attrs, "key"));
        if (k && *k) keys.emplace_back(k);
        l.hash_unref(attrs);
    }
    if (items) l.list_free_full(items, l.object_unref);
    return kOk;
}

void plat_worker_thread_start() {}
void plat_worker_thread_end() {}
void plat_interrupt() { g_interrupted = true; }
void plat_shutdown() {}
} // namespace bm

#endif // __linux__
