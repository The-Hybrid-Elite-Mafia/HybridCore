// Small platform pieces the HEM plug-ins need, for Windows and macOS.
//   bundleResources()       the bundle's Contents/Resources folder (fonts, faceplates, parts)
//   kNativeViewType         the editor's parent window type the host must give (HWND / NSView)
//   logLine()               a diagnostic line (debugger output on Windows, the system log on macOS)
#pragma once

#include "pluginterfaces/gui/iplugview.h"

#include <filesystem>
#include <string>

#if defined(_WIN32)
#include <windows.h>
#else
#include <dlfcn.h>
#include <cstdio>
#endif

namespace hc::vst3view {

// <bundle>/Contents/<x86_64-win | MacOS>/<binary>  ->  <bundle>/Contents/Resources
inline std::filesystem::path bundleResources() {
#if defined(_WIN32)
    HMODULE m = nullptr;
    ::GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                         reinterpret_cast<LPCWSTR>(&bundleResources), &m);
    wchar_t buf[MAX_PATH * 4];
    const DWORD n = ::GetModuleFileNameW(m, buf, static_cast<DWORD>(std::size(buf)));
    return std::filesystem::path(std::wstring(buf, n)).parent_path().parent_path() / "Resources";
#else
    Dl_info info{};
    if (!::dladdr(reinterpret_cast<const void*>(&bundleResources), &info) || !info.dli_fname) return {};
    return std::filesystem::path(info.dli_fname).parent_path().parent_path() / "Resources";
#endif
}

#if defined(_WIN32)
inline const Steinberg::FIDString kNativeViewType = Steinberg::kPlatformTypeHWND;
#else
inline const Steinberg::FIDString kNativeViewType = Steinberg::kPlatformTypeNSView;
#endif

inline void logLine(const std::string& line) {
#if defined(_WIN32)
    ::OutputDebugStringA((line + "\n").c_str());
#else
    std::fprintf(stderr, "%s\n", line.c_str());
#endif
}

} // namespace hc::vst3view
