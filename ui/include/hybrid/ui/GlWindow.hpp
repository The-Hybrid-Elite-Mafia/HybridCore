#pragma once
// =============================================================================
//  GlWindow — a window with an OpenGL 3.3 core context.
//    Windows: Win32 window + WGL, per-monitor DPI aware (GlWindow.cpp).
//    macOS:   NSView / NSWindow + NSOpenGLContext (GL 4.1 core), Retina aware (GlWindowMac.mm);
//             used by the plug-in editors only.
//  Input is queued as plain events for the UI thread to consume each frame.
//  A hidden window is used for off-screen rendering (tests, snapshots).
// =============================================================================
#include <cstdint>
#include <filesystem>
#include <functional>
#include <memory>
#include <string>
#include <vector>

namespace hc::ui {

struct InputEvent {
    enum class Type : std::uint8_t { MouseDown, MouseUp, MouseMove, Wheel, Resize, Close, RightDown, Drop, Key, OpenFile };
    Type  type        = Type::MouseMove;
    float x           = 0.0f;   // client pixels (macOS: backing pixels, i.e. points x backingScale())
    float y           = 0.0f;
    float wheel       = 0.0f;   // notches (+ = away from user)
    bool  doubleClick = false;
    bool  fine        = false;  // Shift or Ctrl held
    bool  ctrl        = false;  // Ctrl held
    bool  shift       = false;  // Shift held
    std::uint32_t key = 0;      // Key: Windows virtual-key code
    std::vector<std::filesystem::path> files;   // Drop: files dragged in from Explorer; OpenFile: path sent by a second instance
};

class GlWindow {
public:
    GlWindow();
    ~GlWindow();
    GlWindow(const GlWindow&)            = delete;
    GlWindow& operator=(const GlWindow&) = delete;

    // Creates the window and a GL 3.3 core context and makes it current on this thread.
    // clientW/H are in DESIGN-sized logical pixels; they are scaled by the monitor DPI.
    bool create(const std::wstring& title, int clientW, int clientH, bool visible, std::string* error);
    // A child window filling `parentHwnd` (plug-in editors). Windows: parent is an HWND and clientW/H are
    // physical pixels. macOS: parent is an NSView* and clientW/H are points (the host's units).
    // The host pumps the messages; input arrives through takeEvents() and onTimer runs on the
    // window's thread every `timerMs` (draw there). Uses its own window class, registered with
    // this module and unregistered when the last child closes (safe when a DLL is unloaded).
    bool createChild(void* parentHwnd, int clientW, int clientH, std::string* error);
    void setTimer(unsigned int timerMs, std::function<void()> onTimer);
    void resizeChild(int clientW, int clientH) noexcept;
    // Makes this window's GL context current; restoreContext() puts back whatever was current
    // before (hosts may have their own GL contexts on the same thread).
    void makeCurrent() noexcept;
    void restoreContext() noexcept;
    void destroy() noexcept;

    // Pumps Win32 messages; returns false once the window was closed.
    bool pump();
    [[nodiscard]] std::vector<InputEvent> takeEvents();

    void swap() noexcept;
    void setVsync(bool on) noexcept;
    void setTitle(const std::wstring& title) noexcept;
    // On: the close box (and Alt+F4) only queue a Close event and pump() keeps returning true, so the
    // app can ask about unsaved work first; requestClose() then ends the window's life (pump() -> false).
    void setCloseAsks(bool on) noexcept;
    void requestClose() noexcept;
    // Window class of every GlWindow (used to find a running instance).
    [[nodiscard]] static const wchar_t* className() noexcept;
    // WM_COPYDATA tag: the payload is a UTF-16 file path to open (InputEvent::Type::OpenFile).
    static constexpr unsigned long kOpenFileTag = 0x48435331;   // 'HCS1'

    [[nodiscard]] int   pixelWidth() const noexcept;
    [[nodiscard]] int   pixelHeight() const noexcept;
    [[nodiscard]] float dpiScale() const noexcept;    // 1.0 = 96 DPI (macOS: the backing scale)
    // Pixels per createChild/resizeChild unit: 1 on Windows, 2 on a Retina Mac screen.
    [[nodiscard]] float backingScale() const noexcept;
    // The main screen's usable area in the units createChild takes (Windows: physical pixels minus the
    // taskbar; macOS: points minus the menu bar and Dock) and its display scale (Windows: DPI / 96; macOS: 1).
    static bool workArea(int& width, int& height, float& displayScale) noexcept;
    [[nodiscard]] bool  minimized() const noexcept;
    [[nodiscard]] void* nativeHandle() const noexcept;   // HWND (macOS: the NSView*)

    struct Impl;

private:
    std::unique_ptr<Impl> impl_;
};

} // namespace hc::ui
