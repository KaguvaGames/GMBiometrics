// GMBiometrics: the shared core (bm_core.cpp) and what each platform implements (bm_windows.cpp, bm_linux.cpp,
// bm_apple.mm for macOS and iOS). Android has its own Java implementation (AndroidSource/Java/GMBiometrics.java) and
// HTML5 its own JavaScript (GMBiometrics.js); both follow the behaviour described here.
#pragma once

#if defined(BM_TARGET_IOS)
#include "ios/GMBiometricsInternal_ios.h"
#else
#include "native/GMBiometricsInternal_native.h"
#endif

#include <cstdint>
#include <functional>
#include <string>
#include <vector>

namespace bm
{
// BiometricsError values (spec.gmidl)
enum : std::int32_t
{
    kOk = 0,
    kUnsupported = -1,
    kInvalidArgument = -2,
    kBusy = -3,
    kNoHardware = -4,
    kHardwareUnavailable = -5,
    kNotEnrolled = -6,
    kNoDeviceCredential = -7,
    kLockout = -8,
    kLockoutPermanent = -9,
    kUserCancel = -10,
    kSystemCancel = -11,
    kAppCancel = -12,
    kUserFallback = -13,
    kAuthFailed = -14,
    kTimeout = -15,
    kNotFound = -16,
    kKeyInvalidated = -17,
    kStorageError = -18,
    kSecurityUpdateRequired = -19,
    kNotInteractive = -20,
    kValueTooLarge = -21,
    kUnknown = -99
};

// BiometricsType flags, BiometricsMethod, BiometricsAccess, BiometricsStrength
enum : std::int32_t { kTypeNone = 0, kTypeFingerprint = 1, kTypeFace = 2, kTypeIris = 4, kTypeOther = 8 };
enum : std::int32_t { kMethodNone = 0, kMethodBiometric = 1, kMethodDeviceCredential = 2, kMethodUnknown = 3 };
enum : std::int32_t { kAccessNone = 0, kAccessBiometry = 1, kAccessBiometryOrCredential = 2 };
enum : std::int32_t { kStrengthStrong = 0, kStrengthWeak = 1 };

constexpr std::size_t kMaxKeyBytes = 120;
constexpr std::size_t kMaxServiceBytes = 100;
constexpr std::size_t kMaxValueBytes = 1024 * 1024;

const char* error_name(std::int32_t error);   // "NotEnrolled"...

// A resolved BiometricsAuthOptions (defaults filled in)
struct AuthRequest
{
    std::string reason;          // never empty
    std::string title;           // never empty
    std::string subtitle;
    std::string cancel_text;     // never empty
    bool has_fallback_text = false;
    std::string fallback_text;   // "" hides the button (when has_fallback_text)
    bool allow_device_credential = false;
    std::int32_t strength = kStrengthStrong;
    bool confirmation_required = true;
};

// How a prompt ended
struct Outcome
{
    std::int32_t error = kUnknown;
    std::string message;
    std::int32_t method = kMethodNone;
    std::int32_t platform_code = 0;
};

// ---- the prompt slot (bm_core.cpp) --------------------------------------------------------------------------------
// One prompt at a time, for biometrics_authenticate and for reading a protected value. Any thread.
// prompt_begin: false when a prompt is already open. cancel: closes this prompt (called by biometrics_cancel /
// shutdown, from the game thread; may be empty until prompt_set_cancel gives one).
bool prompt_begin();
void prompt_set_cancel(std::function<void()> cancel);
void prompt_end();
bool prompt_cancel_requested();   // biometrics_cancel() was called for the open prompt

// ---- each platform -----------------------------------------------------------------------------------------------
const char* plat_name();                         // "windows", "macos", "linux", "ios"
void plat_info(gm_structs::BiometricsInfo& out); // called with every field reset
// Ok when a prompt with these settings can succeed now, else why not. platform_code / message may be filled.
std::int32_t plat_can_authenticate(bool allow_device_credential, std::int32_t strength, std::int32_t& platform_code, std::string& message);
// Shows the prompt (the slot is already taken). Returns Ok and calls done exactly once later (any thread), or
// returns an error and never calls done.
std::int32_t plat_authenticate(const AuthRequest& req, std::function<void(const Outcome&)> done);

// Storage. Every function runs on the storage worker thread (one at a time, in call order), except plat_store_*
// marked "game thread", which may run on the game thread while the worker works: they must be thread-safe.
bool plat_storage_supported();
bool plat_storage_hardware_gated();
std::string plat_default_service();
// access is checked against plat_can_authenticate by the core first
std::int32_t plat_store_set(const std::string& service, const std::string& key, const std::string& value, std::int32_t access, Outcome& out);
// Reads a value, showing the prompt first when it is protected (take the slot with prompt_begin; Busy if taken).
// access_out: the BiometricsAccess it was stored with, or -1 when unknown.
std::int32_t plat_store_get(const std::string& service, const std::string& key, const AuthRequest& req, std::string& value,
                            std::int32_t& access_out, Outcome& out);
std::int32_t plat_store_exists(const std::string& service, const std::string& key, std::string& message);   // game thread: Ok / NotFound / error
std::int32_t plat_store_delete(const std::string& service, const std::string& key, std::string& message);   // game thread
std::int32_t plat_store_clear(const std::string& service, std::string& message);                            // game thread
std::int32_t plat_store_keys(const std::string& service, std::vector<std::string>& keys, std::string& message); // game thread

void plat_worker_thread_start();   // on the storage worker thread before its first job (COM on Windows)
void plat_worker_thread_end();
void plat_interrupt(); // shutdown begins: end any storage call that waits for a person (the prompt is cancelled separately)
void plat_shutdown();              // game end, after the prompt was cancelled and the worker stopped
} // namespace bm
