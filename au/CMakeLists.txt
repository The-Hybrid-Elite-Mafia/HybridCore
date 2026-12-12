# =============================================================================
#  Audio Unit (AUv2) wrapper for the HEM plug-ins on macOS.
#
#  Logic Pro and GarageBand load only Audio Units. Every HEM plug-in gets its own small .component
#  that loads the installed VST3 bundle and wraps one class of it (see au/auwrapper/auwrapper.mm,
#  Steinberg's wrapper with the HEM class-picking change).
#
#  Built here (universal, static):
#    hem_ausdk      Apple's AudioUnitSDK (Apache 2.0), fetched at a pinned tag
#    hem_auwrapper  the wrapper core (auwrapper.mm + NSDataIBStream.mm)
#  The per-plug-in .component bundles are made after the VST3 build by tools/mac/make-au-components.py:
#  each compiles aucocoaview.mm with its own Cocoa class name and links it with au_link.txt below.
# =============================================================================
include(FetchContent)
FetchContent_Declare(hem_audiounitsdk
    GIT_REPOSITORY https://github.com/apple/AudioUnitSDK.git
    GIT_TAG        AudioUnitSDK-1.4.0
    GIT_SHALLOW    TRUE
    SOURCE_SUBDIR  hem-no-cmake)
FetchContent_MakeAvailable(hem_audiounitsdk)
set(HEM_AUSDK_DIR "${hem_audiounitsdk_SOURCE_DIR}")

file(GLOB HEM_AUSDK_SOURCES "${HEM_AUSDK_DIR}/src/AudioUnitSDK/*.cpp")
add_library(hem_ausdk STATIC ${HEM_AUSDK_SOURCES})
target_include_directories(hem_ausdk PUBLIC "${HEM_AUSDK_DIR}/include")
target_compile_features(hem_ausdk PUBLIC cxx_std_23)
target_compile_options(hem_ausdk PRIVATE -w)

add_library(hem_auwrapper STATIC
    "${CMAKE_CURRENT_SOURCE_DIR}/auwrapper/auwrapper.mm"
    "${CMAKE_CURRENT_SOURCE_DIR}/auwrapper/NSDataIBStream.mm")
target_include_directories(hem_auwrapper PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/auwrapper"
    "${vst3sdk_SOURCE_DIR}")
target_compile_definitions(hem_auwrapper PRIVATE
    SMTG_AUWRAPPER_USES_AUSDK
    SMTG_AUCocoaUIBase_CLASS_NAME=HEMAUViewDefault
    CA_USE_AUDIO_PLUGIN_ONLY=0
    $<$<CONFIG:Release>:RELEASE=1>
    $<$<CONFIG:Debug>:DEVELOPMENT=1>)
target_compile_features(hem_auwrapper PRIVATE cxx_std_23)
target_compile_options(hem_auwrapper PRIVATE -w)
target_link_libraries(hem_auwrapper PUBLIC hem_ausdk sdk_hosting)

# Everything a component binary links with, for the component maker (one path or flag per line).
file(GENERATE OUTPUT "${CMAKE_BINARY_DIR}/au_link.txt" CONTENT
"$<TARGET_FILE:hem_auwrapper>
$<TARGET_FILE:hem_ausdk>
$<TARGET_FILE:sdk_hosting>
$<TARGET_FILE:sdk>
$<TARGET_FILE:sdk_common>
$<TARGET_FILE:base>
$<TARGET_FILE:pluginterfaces>
")
file(GENERATE OUTPUT "${CMAKE_BINARY_DIR}/au_include.txt" CONTENT
"${CMAKE_CURRENT_SOURCE_DIR}/auwrapper
${vst3sdk_SOURCE_DIR}
${HEM_AUSDK_DIR}/include
")
add_custom_target(hem_au_parts ALL DEPENDS hem_auwrapper hem_ausdk sdk_hosting sdk sdk_common base pluginterfaces)
