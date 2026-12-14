// GMBiometrics for Windows 10 / 11:
//   - authentication: Windows Hello through UserConsentVerifier (IUserConsentVerifierInterop, so the dialog belongs to
//     the game's window). Windows Hello decides between face, fingerprint and the Hello PIN itself: there is no
//     "biometrics only" mode, and it doesn't say which one the user chose (method = Unknown).
//   - sensors: the Windows Biometric Framework (WinBioEnumBiometricUnits) for BiometricsInfo.types.
//   - storage: one file per value in %LOCALAPPDATA%\GMBiometrics\<service>\, encrypted with DPAPI for the current
//     user (CryptProtectData, with the service and key as extra entropy so a file can't be moved to another key).
//     Values with an access level are released only after a Windows Hello check made by this extension
//     (storage_hardware_gated = false: DPAPI itself doesn't ask Windows Hello).
#if defined(_WIN32)

#include "bm_platform.h"

#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <wincrypt.h>
#include <winbio.h>
#include <shlobj.h>
#include <knownfolders.h>
#include <UserConsentVerifierInterop.h>

#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Security.Credentials.UI.h>

#include <atomic>
#include <chrono>
#include <future>
#include <memory>
#include <mutex>
#include <thread>

using namespace winrt::Windows::Security::Credentials::UI;
namespace wf = winrt::Windows::Foundation;
using winrt::Windows::Foundation::IAsyncOperation;

namespace bm
{
namespace
{
// ---- text --------------------------------------------------------------------------------------------------------
std::wstring widen(const std::string& s)
{
    if (s.empty()) return std::wstring();
    int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), nullptr, 0);
    std::wstring w(n, L'\0');
    MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), w.data(), n);
    return w;
}

std::string narrow(const std::wstring& w)
{
    if (w.empty()) return std::string();
    int n = WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), nullptr, 0, nullptr, nullptr);
    std::string s(n, '\0');
    WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), s.data(), n, nullptr, nullptr);
    return s;
}

std::string win_message(DWORD code)
{
    wchar_t* buf = nullptr;
    DWORD n = FormatMessageW(FORMAT_MESSAGE_ALLOCATE_BUFFER | FORMAT_MESSAGE_FROM_SYSTEM | FORMAT_MESSAGE_IGNORE_INSERTS,
                             nullptr, code, 0, reinterpret_cast<wchar_t*>(&buf), 0, nullptr);
    std::wstring w = n && buf ? std::wstring(buf, n) : std::wstring();
    if (buf) LocalFree(buf);
    while (!w.empty() && (w.back() == L'\n' || w.back() == L'\r' || w.back() == L' ' || w.back() == L'.')) w.pop_back();
    return narrow(w) + " (0x" + [&] { char h[16]; snprintf(h, sizeof h, "%08lX", (unsigned long)code); return std::string(h); }() + ")";
}

// ---- Windows Hello availability (cached briefly: the call takes a few ms to a few hundred) ------------------------
std::mutex g_av_mutex;
int g_av = -1;            // UserConsentVerifierAvailability, -1 = never asked, -2 = WinRT failed
std::int32_t g_av_hr = 0;
ULONGLONG g_av_time = 0;

int availability(std::int32_t& hr_out)
{
    {
        std::lock_guard<std::mutex> lk(g_av_mutex);
        if (g_av != -1 && GetTickCount64() - g_av_time < 1500) { hr_out = g_av_hr; return g_av; }
    }
    // On a fresh MTA thread: blocking .get() is not allowed on the game's (STA) thread.
    struct State { std::promise<std::pair<int, std::int32_t>> p; };
    auto st = std::make_shared<State>();
    auto fut = st->p.get_future();
    std::thread([st] {
        int av = -2;
        std::int32_t hr = 0;
        try {
            winrt::init_apartment(winrt::apartment_type::multi_threaded);
        } catch (...) {
        }
        try {
            av = static_cast<int>(UserConsentVerifier::CheckAvailabilityAsync().get());
        } catch (winrt::hresult_error const& e) {
            hr = e.code();
        } catch (...) {
            hr = E_FAIL;
        }
        winrt::uninit_apartment();
        st->p.set_value({av, hr});
    }).detach();
    int av = -2;
    std::int32_t hr = HRESULT_FROM_WIN32(ERROR_TIMEOUT);
    if (fut.wait_for(std::chrono::seconds(5)) == std::future_status::ready) {
        auto r = fut.get();
        av = r.first;
        hr = r.second;
    }
    std::lock_guard<std::mutex> lk(g_av_mutex);
    g_av = av;
    g_av_hr = hr;
    g_av_time = GetTickCount64();
    hr_out = hr;
    return av;
}

std::int32_t map_availability(int av, std::string& msg)
{
    switch (av) {
        case 0: msg.clear(); return kOk; // Available
        case 1: msg = "no Windows Hello device (camera / fingerprint reader / PIN support)"; return kNoHardware;
        case 2: msg = "Windows Hello is not set up for this user (Settings > Accounts > Sign-in options)"; return kNotEnrolled;
        case 3: msg = "Windows Hello is disabled by group policy"; return kHardwareUnavailable;
        case 4: msg = "the Windows Hello device is busy"; return kHardwareUnavailable;
        default: msg = "Windows Hello is not available (WinRT failed)"; return kUnsupported;
    }
}

// ---- sensors -----------------------------------------------------------------------------------------------------
#ifndef WINBIO_TYPE_IRIS
#define WINBIO_TYPE_IRIS 0x00000010
#endif
std::mutex g_types_mutex;
int g_types = -1;
ULONGLONG g_types_time = 0;

int sensor_types()
{
    std::lock_guard<std::mutex> lk(g_types_mutex);
    if (g_types >= 0 && GetTickCount64() - g_types_time < 10000) return g_types;
    struct Kind { WINBIO_BIOMETRIC_TYPE type; int flag; };
    const Kind kinds[] = {{WINBIO_TYPE_FINGERPRINT, kTypeFingerprint}, {WINBIO_TYPE_FACIAL_FEATURES, kTypeFace}, {WINBIO_TYPE_IRIS, kTypeIris}};
    int t = 0;
    for (const Kind& k : kinds) {
        WINBIO_UNIT_SCHEMA* units = nullptr;
        SIZE_T count = 0;
        if (SUCCEEDED(WinBioEnumBiometricUnits(k.type, &units, &count)) && count > 0) t |= k.flag;
        if (units) WinBioFree(units);
    }
    g_types = t;
    g_types_time = GetTickCount64();
    return t;
}

// ---- the game's window -------------------------------------------------------------------------------------------
HWND game_window()
{
    HWND fg = GetForegroundWindow();
    DWORD pid = 0;
    if (fg) GetWindowThreadProcessId(fg, &pid);
    if (fg && pid == GetCurrentProcessId()) return fg;
    struct Find { DWORD pid; HWND found; } f{GetCurrentProcessId(), nullptr};
    EnumWindows(
        [](HWND h, LPARAM lp) -> BOOL {
            auto* f = reinterpret_cast<Find*>(lp);
            DWORD p = 0;
            GetWindowThreadProcessId(h, &p);
            if (p == f->pid && IsWindowVisible(h) && GetWindow(h, GW_OWNER) == nullptr) {
                f->found = h;
                return FALSE;
            }
            return TRUE;
        },
        reinterpret_cast<LPARAM>(&f));
    return f.found;
}

// The Windows Hello dialog belongs to CredentialUIBroker.exe; close the one owned by our window
void close_hello_dialog(HWND owner)
{
    struct Ctx { HWND owner; } c{owner};
    EnumWindows(
        [](HWND h, LPARAM lp) -> BOOL {
            auto* c = reinterpret_cast<Ctx*>(lp);
            wchar_t cls[64] = {};
            GetClassNameW(h, cls, 64);
            if (wcscmp(cls, L"Credential Dialog Xaml Host") == 0 && (!c->owner || GetWindow(h, GW_OWNER) == c->owner))
                PostMessageW(h, WM_CLOSE, 0, 0);
            return TRUE;
        },
        reinterpret_cast<LPARAM>(&c));
}

// ---- storage files -----------------------------------------------------------------------------------------------
const char kMagic[4] = {'G', 'M', 'B', 'M'};
const unsigned char kFormat = 1;

std::wstring hex(const std::string& s)
{
    static const wchar_t* d = L"0123456789abcdef";
    std::wstring w;
    w.reserve(s.size() * 2);
    for (unsigned char c : s) { w += d[c >> 4]; w += d[c & 15]; }
    return w;
}

bool unhex(const std::wstring& w, std::string& out)
{
    if (w.size() % 2) return false;
    out.clear();
    for (size_t i = 0; i < w.size(); i += 2) {
        auto v = [](wchar_t c) -> int {
            if (c >= L'0' && c <= L'9') return c - L'0';
            if (c >= L'a' && c <= L'f') return c - L'a' + 10;
            return -1;
        };
        int hi = v(w[i]), lo = v(w[i + 1]);
        if (hi < 0 || lo < 0) return false;
        out += static_cast<char>((hi << 4) | lo);
    }
    return true;
}

// A folder name from the service: readable, but different services never share a folder
std::wstring service_folder(const std::string& service)
{
    std::wstring w = widen(service), out;
    bool changed = false;
    for (wchar_t c : w) {
        if (c < 32 || wcschr(L"<>:\"/\\|?*", c)) { out += L'_'; changed = true; }
        else out += c;
    }
    while (!out.empty() && (out.back() == L'.' || out.back() == L' ')) { out.back() = L'_'; changed = true; }
    if (out.empty() || out.size() > 80) changed = true;
    if (out.size() > 80) out.resize(80);
    if (changed) {
        std::uint32_t h = 2166136261u;
        for (unsigned char c : service) { h ^= c; h *= 16777619u; }
        wchar_t buf[16];
        swprintf(buf, 16, L"_%08x", h);
        out += buf;
    }
    return out;
}

std::wstring base_dir()
{
    PWSTR p = nullptr;
    std::wstring dir;
    if (SUCCEEDED(SHGetKnownFolderPath(FOLDERID_LocalAppData, 0, nullptr, &p)) && p) dir = p;
    if (p) CoTaskMemFree(p);
    if (dir.empty()) return std::wstring();
    // The \\?\ prefix lifts MAX_PATH: a 120-byte key is a 240-character file name
    if (dir.compare(0, 4, L"\\\\?\\") != 0)
        dir = dir.compare(0, 2, L"\\\\") == 0 ? L"\\\\?\\UNC\\" + dir.substr(2) : L"\\\\?\\" + dir;
    return dir + L"\\GMBiometrics";
}

std::wstring service_dir(const std::string& service)
{
    std::wstring b = base_dir();
    return b.empty() ? b : b + L"\\" + service_folder(service);
}

std::wstring value_path(const std::string& service, const std::string& key)
{
    return service_dir(service) + L"\\" + hex(key) + L".gmbm";
}

std::string entropy_text(const std::string& service, const std::string& key)
{
    return "GMBiometrics\n" + service + "\n" + key;
}

bool read_file(const std::wstring& path, std::string& data, DWORD& err)
{
    HANDLE h = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_DELETE, nullptr, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
    if (h == INVALID_HANDLE_VALUE) { err = GetLastError(); return false; }
    LARGE_INTEGER size{};
    bool ok = GetFileSizeEx(h, &size) && size.QuadPart < 64ll * 1024 * 1024;
    if (ok) {
        data.resize(static_cast<size_t>(size.QuadPart));
        DWORD got = 0;
        ok = data.empty() || (ReadFile(h, data.data(), (DWORD)data.size(), &got, nullptr) && got == data.size());
    }
    if (!ok) err = GetLastError();
    CloseHandle(h);
    return ok;
}

bool write_file_atomic(const std::wstring& path, const BYTE* data, DWORD size, DWORD& err)
{
    std::wstring tmp = path + L".tmp";
    HANDLE h = CreateFileW(tmp.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
    if (h == INVALID_HANDLE_VALUE) { err = GetLastError(); return false; }
    DWORD put = 0;
    bool ok = WriteFile(h, data, size, &put, nullptr) && put == size && FlushFileBuffers(h);
    if (!ok) err = GetLastError();
    CloseHandle(h);
    if (ok && !MoveFileExW(tmp.c_str(), path.c_str(), MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH)) {
        err = GetLastError();
        ok = false;
    }
    if (!ok) DeleteFileW(tmp.c_str());
    return ok;
}

void wipe(std::string& s)
{
    if (!s.empty()) SecureZeroMemory(s.data(), s.size());
    s.clear();
}

// Windows Hello prompt for a protected value, on the storage worker (an MTA thread): waits for the answer
Outcome hello_gate(const AuthRequest& req)
{
    Outcome o;
    std::int32_t hr = 0;
    std::string msg;
    std::int32_t e = map_availability(availability(hr), msg);
    if (e != kOk) { o.error = e; o.message = msg; o.platform_code = hr; return o; }
    if (!prompt_begin()) { o.error = kBusy; o.message = "another prompt is open"; return o; }
    auto p = std::make_shared<std::promise<Outcome>>();
    auto f = p->get_future();
    e = plat_authenticate(req, [p](const Outcome& r) { p->set_value(r); });
    if (e != kOk) {
        prompt_end();
        o.error = e;
        o.message = error_name(e);
        return o;
    }
    o = f.get();
    prompt_end();
    return o;
}
} // namespace

// =====================================================================================================================
const char* plat_name() { return "windows"; }

void plat_info(gm_structs::BiometricsInfo& out)
{
    std::int32_t hr = 0;
    int av = availability(hr);
    std::string msg;
    out.supported = av != -2;
    out.status = map_availability(av, msg);
    out.available = out.status == kOk;
    out.types = sensor_types();
    out.enrolled = out.available && out.types != 0;
    out.device_credential = out.available; // Windows Hello always has a PIN
    out.strong_available = out.available;
    out.weak_available = out.available;
    out.backend = "Windows Hello (UserConsentVerifier) + DPAPI";
    out.platform_code = av >= 0 ? av : hr;
}

std::int32_t plat_can_authenticate(bool, std::int32_t, std::int32_t& platform_code, std::string& message)
{
    std::int32_t hr = 0;
    int av = availability(hr);
    platform_code = av >= 0 ? av : hr;
    return map_availability(av, message);
}

std::int32_t plat_authenticate(const AuthRequest& req, std::function<void(const Outcome&)> done)
{
    HWND hwnd = game_window();
    if (!hwnd) return kNotInteractive;
    try {
        auto interop = winrt::get_activation_factory<UserConsentVerifier, IUserConsentVerifierInterop>();
        winrt::hstring message{widen(req.reason)};
        IAsyncOperation<UserConsentVerificationResult> op{nullptr};
        winrt::check_hresult(interop->RequestVerificationForWindowAsync(
            hwnd, reinterpret_cast<HSTRING>(winrt::get_abi(message)), winrt::guid_of<IAsyncOperation<UserConsentVerificationResult>>(),
            winrt::put_abi(op)));
        // Windows Hello may ignore Cancel() and keep its dialog up: biometrics_cancel() answers at once with
        // AppCancel, asks the dialog to close, and whatever Windows reports later is dropped
        auto settled = std::make_shared<std::atomic<bool>>(false);
        prompt_set_cancel([op, done, settled, hwnd]() {
            try {
                op.Cancel();
            } catch (...) {
            }
            close_hello_dialog(hwnd);
            if (settled->exchange(true)) return;
            Outcome r;
            r.error = kAppCancel;
            r.message = "cancelled by biometrics_cancel()";
            done(r);
        });
        op.Completed([done, settled](IAsyncOperation<UserConsentVerificationResult> const& o, wf::AsyncStatus status) {
            if (settled->exchange(true)) return;
            Outcome r;
            if (status == wf::AsyncStatus::Completed) {
                UserConsentVerificationResult v = UserConsentVerificationResult::Canceled;
                try {
                    v = o.GetResults();
                } catch (...) {
                }
                r.platform_code = static_cast<std::int32_t>(v);
                switch (v) {
                    case UserConsentVerificationResult::Verified: r.error = kOk; r.method = kMethodUnknown; r.message = "verified"; break;
                    case UserConsentVerificationResult::DeviceNotPresent: r.error = kNoHardware; break;
                    case UserConsentVerificationResult::NotConfiguredForUser: r.error = kNotEnrolled; break;
                    case UserConsentVerificationResult::DisabledByPolicy: r.error = kHardwareUnavailable; r.message = "Windows Hello is disabled by group policy"; break;
                    case UserConsentVerificationResult::DeviceBusy: r.error = kHardwareUnavailable; r.message = "the Windows Hello device is busy"; break;
                    case UserConsentVerificationResult::RetriesExhausted: r.error = kAuthFailed; r.message = "too many failed attempts"; break;
                    case UserConsentVerificationResult::Canceled: r.error = kUserCancel; break;
                    default: r.error = kUnknown; break;
                }
            } else if (status == wf::AsyncStatus::Canceled) {
                r.error = kAppCancel;
                r.message = "cancelled by biometrics_cancel()";
            } else {
                HRESULT hr = E_FAIL;
                try {
                    hr = o.ErrorCode();
                } catch (...) {
                }
                r.error = kUnknown;
                r.platform_code = hr;
                r.message = "Windows Hello failed: " + win_message(static_cast<DWORD>(hr));
            }
            done(r);
        });
    } catch (winrt::hresult_error const&) {
        return kUnsupported;
    } catch (...) {
        return kUnknown;
    }
    return kOk;
}

bool plat_storage_supported() { return !base_dir().empty(); }
bool plat_storage_hardware_gated() { return false; }

std::string plat_default_service()
{
    wchar_t path[MAX_PATH * 2] = {};
    DWORD n = GetModuleFileNameW(nullptr, path, MAX_PATH * 2);
    std::wstring p(path, n);
    size_t slash = p.find_last_of(L"\\/");
    if (slash != std::wstring::npos) p = p.substr(slash + 1);
    size_t dot = p.find_last_of(L'.');
    if (dot != std::wstring::npos) p = p.substr(0, dot);
    return narrow(p);
}

std::int32_t plat_store_set(const std::string& service, const std::string& key, const std::string& value, std::int32_t access, Outcome& out)
{
    std::wstring dir = service_dir(service);
    CreateDirectoryW(base_dir().c_str(), nullptr); // SHCreateDirectoryExW refuses \\?\ paths
    CreateDirectoryW(dir.c_str(), nullptr);
    std::string plain(kMagic, 4);
    plain += static_cast<char>(kFormat);
    plain += static_cast<char>(access);
    plain += value;
    std::string ent = entropy_text(service, key);
    DATA_BLOB in{(DWORD)plain.size(), reinterpret_cast<BYTE*>(plain.data())};
    DATA_BLOB entropy{(DWORD)ent.size(), reinterpret_cast<BYTE*>(ent.data())};
    DATA_BLOB enc{};
    if (!CryptProtectData(&in, L"GMBiometrics", &entropy, nullptr, nullptr, CRYPTPROTECT_UI_FORBIDDEN, &enc)) {
        DWORD e = GetLastError();
        wipe(plain);
        out.platform_code = (std::int32_t)e;
        out.message = "CryptProtectData failed: " + win_message(e);
        return kStorageError;
    }
    wipe(plain);
    DWORD err = 0;
    bool ok = write_file_atomic(value_path(service, key), enc.pbData, enc.cbData, err);
    LocalFree(enc.pbData);
    if (!ok) {
        out.platform_code = (std::int32_t)err;
        out.message = "cannot write the value file: " + win_message(err);
        return kStorageError;
    }
    out.message = "stored";
    return kOk;
}

std::int32_t plat_store_get(const std::string& service, const std::string& key, const AuthRequest& req, std::string& value,
                            std::int32_t& access_out, Outcome& out)
{
    std::string data;
    DWORD err = 0;
    if (!read_file(value_path(service, key), data, err)) {
        if (err == ERROR_FILE_NOT_FOUND || err == ERROR_PATH_NOT_FOUND) { out.message = "no value under this key"; return kNotFound; }
        out.platform_code = (std::int32_t)err;
        out.message = "cannot read the value file: " + win_message(err);
        return kStorageError;
    }
    std::string ent = entropy_text(service, key);
    DATA_BLOB in{(DWORD)data.size(), reinterpret_cast<BYTE*>(data.data())};
    DATA_BLOB entropy{(DWORD)ent.size(), reinterpret_cast<BYTE*>(ent.data())};
    DATA_BLOB dec{};
    if (!CryptUnprotectData(&in, nullptr, &entropy, nullptr, nullptr, CRYPTPROTECT_UI_FORBIDDEN, &dec)) {
        DWORD e = GetLastError();
        out.platform_code = (std::int32_t)e;
        out.message = "CryptUnprotectData failed (another user's or another key's file?): " + win_message(e);
        return kStorageError;
    }
    std::string plain(reinterpret_cast<char*>(dec.pbData), dec.cbData);
    SecureZeroMemory(dec.pbData, dec.cbData);
    LocalFree(dec.pbData);
    if (plain.size() < 6 || memcmp(plain.data(), kMagic, 4) != 0 || static_cast<unsigned char>(plain[4]) != kFormat) {
        wipe(plain);
        out.message = "the value file is not a GMBiometrics value";
        return kStorageError;
    }
    std::int32_t access = static_cast<unsigned char>(plain[5]);
    access_out = access;
    if (access != kAccessNone) {
        Outcome g = hello_gate(req);
        if (g.error != kOk) {
            wipe(plain);
            out = g;
            return g.error;
        }
        out.method = g.method;
    }
    value.assign(plain.data() + 6, plain.size() - 6);
    wipe(plain);
    out.message = "read";
    return kOk;
}

std::int32_t plat_store_exists(const std::string& service, const std::string& key, std::string&)
{
    DWORD a = GetFileAttributesW(value_path(service, key).c_str());
    return (a != INVALID_FILE_ATTRIBUTES && !(a & FILE_ATTRIBUTE_DIRECTORY)) ? kOk : kNotFound;
}

std::int32_t plat_store_delete(const std::string& service, const std::string& key, std::string& message)
{
    if (DeleteFileW(value_path(service, key).c_str())) return kOk;
    DWORD e = GetLastError();
    if (e == ERROR_FILE_NOT_FOUND || e == ERROR_PATH_NOT_FOUND) { message = "no value under this key"; return kNotFound; }
    message = "cannot delete the value file: " + win_message(e);
    return kStorageError;
}

std::int32_t plat_store_keys(const std::string& service, std::vector<std::string>& keys, std::string& message)
{
    std::wstring dir = service_dir(service);
    WIN32_FIND_DATAW fd{};
    HANDLE h = FindFirstFileW((dir + L"\\*.gmbm").c_str(), &fd);
    if (h == INVALID_HANDLE_VALUE) {
        DWORD e = GetLastError();
        if (e == ERROR_FILE_NOT_FOUND || e == ERROR_PATH_NOT_FOUND) return kOk;
        message = "cannot list the values: " + win_message(e);
        return kStorageError;
    }
    int guard = 0;
    do {
        std::wstring name = fd.cFileName;
        std::string key;
        if (name.size() > 5 && unhex(name.substr(0, name.size() - 5), key) && !key.empty()) keys.push_back(key);
    } while (FindNextFileW(h, &fd) && ++guard < 1000000);
    FindClose(h);
    return kOk;
}

std::int32_t plat_store_clear(const std::string& service, std::string& message)
{
    std::vector<std::string> keys;
    std::int32_t e = plat_store_keys(service, keys, message);
    if (e != kOk) return e;
    for (const std::string& k : keys) {
        e = plat_store_delete(service, k, message);
        if (e != kOk && e != kNotFound) return e;
    }
    RemoveDirectoryW(service_dir(service).c_str()); // only when empty
    message.clear();
    return kOk;
}

void plat_worker_thread_start()
{
    try {
        winrt::init_apartment(winrt::apartment_type::multi_threaded);
    } catch (...) {
    }
}

void plat_worker_thread_end() { winrt::uninit_apartment(); }

void plat_interrupt() {}
void plat_shutdown() {}
} // namespace bm

#endif // _WIN32
