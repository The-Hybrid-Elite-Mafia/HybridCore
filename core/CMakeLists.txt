# =============================================================================
#  hc::core — lock-free primitives, aligned memory, real-time thread policy
# =============================================================================
if(HC_MAC_PLUGINS_ONLY)
    # macOS plug-ins: the host owns the audio thread, so only the header-only parts are used
    # (RealtimeThread.cpp is the Windows MMCSS / P-core policy of The Hybrid Core app).
    add_library(hc_core INTERFACE)
    add_library(hc::core ALIAS hc_core)
    target_include_directories(hc_core INTERFACE "${CMAKE_CURRENT_SOURCE_DIR}/include")
    target_link_libraries(hc_core INTERFACE hc::build_flags)
    return()
endif()

add_library(hc_core STATIC
    src/RealtimeThread.cpp)
add_library(hc::core ALIAS hc_core)

target_include_directories(hc_core PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}/include")

target_link_libraries(hc_core
    PUBLIC  hc::build_flags
    PRIVATE avrt)
