set(SRC_DIR ${CMAKE_CURRENT_LIST_DIR})

# =============================================================================
# GameMaker iOS integration (optional)
# =============================================================================
set(EXT_GM_XCODEPROJ_OVERRIDE "" CACHE STRING "" FORCE)
set(EXT_GM_APP_TARGET_OVERRIDE "" CACHE STRING "" FORCE)

# =============================================================================
# Public headers for Apple XCFramework packaging
# =============================================================================
set(EXT_PUBLIC_HEADERS_IOS
    "${CMAKE_SOURCE_DIR}/src/ios/${PROJECT_NAME}_ios.h;${CMAKE_SOURCE_DIR}/code_gen/ios/${PROJECT_NAME}Internal_ios.h"
    CACHE STRING "Semicolon-separated list of public headers to embed in the iOS xcframework")

set(EXT_PUBLIC_HEADERS_TVOS
    "${CMAKE_SOURCE_DIR}/src/tvos/${PROJECT_NAME}_tvos.h;${CMAKE_SOURCE_DIR}/code_gen/tvos/${PROJECT_NAME}Internal_tvos.h"
    CACHE STRING "Semicolon-separated list of public headers to embed in the tvOS xcframework")

# =============================================================================
# Sources
#  - desktop: src/native = the entry points + the shared core (bm_core.cpp) + one platform file
#    (bm_windows.cpp / bm_apple.mm / bm_linux.cpp, each guarded by #if)
#  - iOS: src/ios = the Objective-C++ entry points; bm_core_ios.mm and bm_apple_ios.mm compile the shared core and
#    the Apple platform file against the iOS generated header
#  - Android: Java only (AndroidSource/Java/GMBiometrics.java), nothing built here
# =============================================================================
if(APPLE AND CMAKE_OSX_SYSROOT MATCHES "iphone")
  file(GLOB TARGET_SRCS CONFIGURE_DEPENDS "${SRC_DIR}/ios/*.mm")
  set_source_files_properties(${TARGET_SRCS} PROPERTIES COMPILE_FLAGS "-fobjc-arc")
elseif(APPLE)
  file(GLOB TARGET_SRCS CONFIGURE_DEPENDS "${SRC_DIR}/native/*.cpp" "${SRC_DIR}/native/*.mm")
  set_source_files_properties("${SRC_DIR}/native/bm_apple.mm" PROPERTIES COMPILE_FLAGS "-fobjc-arc")
else()
  file(GLOB TARGET_SRCS CONFIGURE_DEPENDS "${SRC_DIR}/native/*.cpp")
endif()

target_sources(${PROJECT_NAME} PRIVATE ${TARGET_SRCS})
target_include_directories(${PROJECT_NAME} PRIVATE "${SRC_DIR}" "${SRC_DIR}/native")

if(WIN32)
  # C++/WinRT (Windows Hello) comes with the Windows SDK; DPAPI = crypt32; WinBio lists the sensors
  target_compile_options(${PROJECT_NAME} PRIVATE /bigobj /EHsc)
  target_link_libraries(${PROJECT_NAME} PRIVATE windowsapp crypt32 winbio user32 shell32 ole32)
elseif(APPLE AND CMAKE_OSX_SYSROOT MATCHES "iphone")
  # static library: the game's Xcode project links LocalAuthentication / Security (iosSystemFrameworkEntries)
elseif(APPLE)
  target_link_libraries(${PROJECT_NAME} PRIVATE "-framework Foundation" "-framework LocalAuthentication" "-framework Security")
elseif(UNIX AND NOT ANDROID)
  # libsecret is loaded at run time (dlopen): no build dependency, and the game still starts without it
  find_package(Threads REQUIRED)
  target_link_libraries(${PROJECT_NAME} PRIVATE Threads::Threads ${CMAKE_DL_LIBS})
endif()
