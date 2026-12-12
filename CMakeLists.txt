# =============================================================================
#  THE HYBRID CORE — Root build
#  Target: Windows x64, MSVC only, Intel Core i7-14700HX (Raptor Lake-HX, AVX2)
# =============================================================================
cmake_minimum_required(VERSION 3.28)

# Hard stop before any toolchain is probed. Windows builds everything; a Mac builds the plug-ins only
# (HEM Suite, HEM WAVE as VST3 + Audio Unit). No Linux, no cross builds.
if(CMAKE_HOST_APPLE)
    set(CMAKE_OSX_ARCHITECTURES "arm64;x86_64" CACHE STRING "Universal binary: Apple silicon + Intel")
    set(CMAKE_OSX_DEPLOYMENT_TARGET "11.0" CACHE STRING "Oldest macOS the plug-ins run on")
elseif(NOT CMAKE_HOST_WIN32)
    message(FATAL_ERROR "[HybridCore] Windows host required (a Mac builds the plug-ins only). ALSA/JACK are not supported by design.")
endif()

# Only the two configs this rig ever ships.
set(CMAKE_CONFIGURATION_TYPES "Debug;Release" CACHE STRING "HybridCore configurations" FORCE)

# Single version source: the VERSION file (also used by the installer and releases).
file(READ "${CMAKE_CURRENT_SOURCE_DIR}/VERSION" HC_VERSION)
string(STRIP "${HC_VERSION}" HC_VERSION)

if(APPLE)
    set(HC_LANGUAGES CXX OBJCXX)
else()
    set(HC_LANGUAGES CXX RC)
endif()
project(HybridCore
    VERSION ${HC_VERSION}
    DESCRIPTION "Hybrid Elite Mafia real-time audio framework (GPLv3)"
    LANGUAGES ${HC_LANGUAGES})

list(APPEND CMAKE_MODULE_PATH "${PROJECT_SOURCE_DIR}/cmake")

include(HybridCorePlatform)   # MSVC/x64 enforcement + rig compile flags (hc::build_flags)

if(HC_MAC_PLUGINS_ONLY)
    # macOS: the libraries the plug-ins use, then the plug-ins (VST3 + AU). No app, engine, devices or ASIO.
    add_subdirectory(core)
    add_subdirectory(dsp)
    add_subdirectory(analysis)
    add_subdirectory(fx)
    add_subdirectory(synth)
    add_subdirectory(params)
    add_subdirectory(forge)
    add_subdirectory(ui)
    option(HC_BUILD_APPS "Build the plug-ins (macOS: there is no app)" ON)
    option(HC_BUILD_VST3 "Build the VST3 + Audio Unit plug-ins (fetches the MIT-licensed Steinberg VST3 SDK)" OFF)
    if(HC_BUILD_APPS AND HC_BUILD_VST3)
        add_subdirectory(plugin)
    endif()
    return()
endif()

option(HC_REQUIRE_ASIO_SDK "Fail configuration if the Steinberg ASIO SDK is missing" OFF)
# ASIO: Steinberg's SDK is dual-licensed (GPLv3 or Steinberg proprietary). The Hybrid Core is GPLv3, so apps built
# on it may ship ASIO under the SDK's GPLv3 option. This repository's own installer stays the WASAPI-only rig-public.
option(HC_WITH_ASIO "Use the Steinberg ASIO SDK when it is present (OFF = public build, WASAPI only)" ON)
if(HC_WITH_ASIO)
    find_package(ASIOSDK)      # cmake/FindASIOSDK.cmake -> hc::asio_sdk when present
elseif(HC_REQUIRE_ASIO_SDK)
    message(FATAL_ERROR "[HybridCore] HC_WITH_ASIO=OFF and HC_REQUIRE_ASIO_SDK=ON contradict each other")
else()
    set(ASIOSDK_FOUND FALSE)
    message(STATUS "[HybridCore] public build: no ASIO code (WASAPI only)")
endif()
if(HC_WITH_ASIO AND NOT ASIOSDK_FOUND)
    if(HC_REQUIRE_ASIO_SDK)
        message(FATAL_ERROR "[HybridCore] ASIO SDK required but not found. See external/asiosdk/README.md")
    else()
        message(WARNING "[HybridCore] ASIO SDK not found in external/asiosdk. "
                        "WASAPI path builds; the ASIO host backend will be disabled until the SDK is placed.")
    endif()
endif()

# Runtime assets (faceplate PNG, Poppins fonts) are copied next to every executable that draws the UI.
function(hc_copy_assets target)
    add_custom_command(TARGET ${target} POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_directory "${PROJECT_SOURCE_DIR}/assets" "$<TARGET_FILE_DIR:${target}>/assets"
        VERBATIM)
endfunction()

add_subdirectory(core)
add_subdirectory(io)
add_subdirectory(dsp)
add_subdirectory(analysis)
add_subdirectory(fx)
add_subdirectory(synth)
add_subdirectory(params)
add_subdirectory(forge)
add_subdirectory(engine)
add_subdirectory(media)
add_subdirectory(ui)

# OFF = the framework libraries only (hc::core, hc::io, hc::dsp, hc::fx, hc::engine, hc::media, hc::ui ...),
# for other HEM apps that build on The Hybrid Core (HEM-Elite-Rack adds it as a subdirectory).
option(HC_BUILD_APPS "Build The Hybrid Core app, its tools, plug-ins and tests" ON)
option(HC_BUILD_VST3 "Also build the VST3 plug-in (fetches the MIT-licensed Steinberg VST3 SDK)" OFF)
if(HC_BUILD_APPS)
    add_subdirectory(app)
    add_subdirectory(tools/device_probe)
    add_subdirectory(tools/engine_smoke)
    add_subdirectory(tools/ui_snapshot)
    add_subdirectory(tools/fx_snapshot)
    if(HC_BUILD_VST3)
        add_subdirectory(plugin)
    endif()
    enable_testing()
    add_subdirectory(tests)
    set_property(DIRECTORY ${PROJECT_SOURCE_DIR} PROPERTY VS_STARTUP_PROJECT HybridCore)
endif()
