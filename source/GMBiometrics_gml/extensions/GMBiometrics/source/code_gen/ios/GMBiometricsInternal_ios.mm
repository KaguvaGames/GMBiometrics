// ##### extgen :: Auto-generated file do not edit!! #####

#import <objc/runtime.h>
#import "core/GMExtUtils.h"
#import "GMBiometricsInternal_ios.h"


extern "C" const char* extOptGetString(char* _ext, char* _opt);

// Adapter: matches const signature expected by the C++ API
static const char* ExtOptGetString(const char* ext, const char* opt)
{
    return extOptGetString(const_cast<char*>(ext), const_cast<char*>(opt));
}

extern "C" const char* extGetVersion(char* _ext);

// Adapter: matches const signature expected by the C++ API
static const char* ExtGetVersion(const char* ext)
{
    return extGetVersion(const_cast<char*>(ext));
}

static BOOL GMIsSubclassOf(Class cls, Class base)
{
    for (Class c = cls; c != Nil; c = class_getSuperclass(c)) {
        if (c == base) return YES;
    }
    return NO;
}

static void GMInjectSelectorsIntoSubclass(Class subclass, Class base)
{
    // Build set of methods already defined on subclass
    unsigned subCount = 0;
    Method *subList = class_copyMethodList(subclass, &subCount);

    CFMutableSetRef owned = CFSetCreateMutable(kCFAllocatorDefault, 0, NULL);
    for (unsigned i = 0; i < subCount; ++i) {
        CFSetAddValue(owned, method_getName(subList[i]));
    }

    // Walk base class methods
    unsigned baseCount = 0;
    Method *baseList = class_copyMethodList(base, &baseCount);

    for (unsigned i = 0; i < baseCount; ++i) {
        SEL sel = method_getName(baseList[i]);
        const char *name = sel_getName(sel);

        // Only inject extension selectors (methods prefixed with __EXT_NATIVE__)
        if (!name || strncmp(name, "__EXT_NATIVE__", 13) != 0) continue;

        // Add only if subclass doesn't already have it
        if (!CFSetContainsValue(owned, sel)) {
            IMP imp = method_getImplementation(baseList[i]);
            const char *types = method_getTypeEncoding(baseList[i]);
            if (class_addMethod(subclass, sel, imp, types)) {
                CFSetAddValue(owned, sel);
            }
        }
    }

    if (subList) free(subList);
    if (baseList) free(baseList);
    if (owned) CFRelease(owned);
}

@interface GMBiometricsInternal ()
{
    gm::runtime::DispatchQueue __dispatch_queue;
    id<GMBiometricsInterface> __impl;
}@end


@implementation GMBiometricsInternal

+ (void)load
{
    // Find all loaded classes
    int num = objc_getClassList(NULL, 0);
    if (num <= 0) return;

    Class *classes = (Class *)malloc(sizeof(Class) * (unsigned)num);
    num = objc_getClassList(classes, num);

    Class base = [GMBiometricsInternal class];

    for (int i = 0; i < num; ++i) {
        Class cls = classes[i];
        if (cls == base) continue;

        // We only care about direct or indirect subclasses
        if (GMIsSubclassOf(cls, base)) {
            GMInjectSelectorsIntoSubclass(cls, base);
        }
    }

    free(classes);

    gm::details::GMRTRunnerInterface ri{};
    ri.ExtOptGetString = &ExtOptGetString;
    ri.ExtGetVersion = &ExtGetVersion;
    GMExtensionInitialise(&ri, sizeof(ri));
}

- (instancetype)init
{
    self = [super init];
    if (self)
    {
        __impl = (id<GMBiometricsInterface>)self;
    }
    return self;
}
- (double)__EXT_NATIVE__biometrics_get_info:(char*)__ret_buffer arg1:(double)__ret_buffer_length
{
    gm_structs::BiometricsInfo __result = [__impl biometrics_get_info];

    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct BiometricsInfo
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

- (double)__EXT_NATIVE__biometrics_can_authenticate:(double)allow_device_credential arg1:(double)strength
{
    std::int32_t __result = [__impl biometrics_can_authenticate:allow_device_credential strength:static_cast<std::int32_t>(strength)];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__biometrics_authenticate:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: options, type: optional<struct BiometricsAuthOptions>
    std::optional<gm_structs::BiometricsAuthOptions> options = gm::wire::codec::readOptional<gm_structs::BiometricsAuthOptions>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    std::int32_t __result = [__impl biometrics_authenticate:options callback:callback];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__biometrics_cancel
{
    std::int32_t __result = [__impl biometrics_cancel];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__biometrics_is_busy
{
    bool __result = [__impl biometrics_is_busy];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__biometrics_storage_set:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: key, type: String
    std::string_view key = gm::wire::codec::readValue<std::string_view>(__br);

    // field: value, type: String
    std::string_view value = gm::wire::codec::readValue<std::string_view>(__br);

    // field: access, type: Int32
    std::int32_t access = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    std::int32_t __result = [__impl biometrics_storage_set:key value:value access:access callback:callback];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__biometrics_storage_get:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: key, type: String
    std::string_view key = gm::wire::codec::readValue<std::string_view>(__br);

    // field: options, type: optional<struct BiometricsAuthOptions>
    std::optional<gm_structs::BiometricsAuthOptions> options = gm::wire::codec::readOptional<gm_structs::BiometricsAuthOptions>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    std::int32_t __result = [__impl biometrics_storage_get:key options:options callback:callback];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__biometrics_storage_exists:(char*)key
{
    bool __result = [__impl biometrics_storage_exists:key];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__biometrics_storage_delete:(char*)key
{
    std::int32_t __result = [__impl biometrics_storage_delete:key];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__biometrics_storage_clear
{
    std::int32_t __result = [__impl biometrics_storage_clear];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__biometrics_storage_keys:(char*)__ret_buffer arg1:(double)__ret_buffer_length
{
    std::vector<std::string> __result = [__impl biometrics_storage_keys];

    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: String[]
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

- (double)__EXT_NATIVE__biometrics_set_service:(char*)service
{
    std::int32_t __result = [__impl biometrics_set_service:service];

    return static_cast<double>(__result);
}

- (char*)__EXT_NATIVE__biometrics_get_service
{
    static std::string __result;
    __result = [__impl biometrics_get_service];

    return (char*)__result.c_str();
}

- (double)__EXT_NATIVE__biometrics_get_last_error_code
{
    std::int32_t __result = [__impl biometrics_get_last_error_code];

    return static_cast<double>(__result);
}

- (char*)__EXT_NATIVE__biometrics_get_last_error
{
    static std::string __result;
    __result = [__impl biometrics_get_last_error];

    return (char*)__result.c_str();
}

- (char*)__EXT_NATIVE__biometrics_get_version
{
    static std::string __result;
    __result = [__impl biometrics_get_version];

    return (char*)__result.c_str();
}

- (double)__EXT_NATIVE__biometrics_shutdown
{
    [__impl biometrics_shutdown];

    return 0;
}

// Internal function used for fetching dispatched function calls to GML
- (double)__EXT_NATIVE__GMBiometrics_invocation_handler:(char*)__ret_buffer arg1:(double)__ret_buffer_length
{
    gm::byteio::BufferWriter __bw{ __ret_buffer, static_cast<size_t>(__ret_buffer_length) };
    return __dispatch_queue.fetch(__bw);
}

@end

