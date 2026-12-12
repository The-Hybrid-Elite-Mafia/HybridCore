// =============================================================================
//  GlWindow — macOS: an NSView with an OpenGL 3.3+ core context (NSOpenGLContext, GL 4.1 core).
//  Used by the plug-in editors (createChild into the host's NSView) and for an off-screen context
//  (create with visible = false). Same contract as the Windows GlWindow.cpp:
//    * input is queued as InputEvent for the owner to take each frame, coordinates in drawable pixels
//    * setTimer runs the owner's frame function on the main thread
//    * makeCurrent / restoreContext keep the host's own GL context intact
//  OpenGL is deprecated by Apple but still shipped on every Mac (Intel and Apple silicon).
// =============================================================================
#define GL_SILENCE_DEPRECATION 1
#import <Cocoa/Cocoa.h>
#import <OpenGL/OpenGL.h>

#include "hybrid/ui/GlWindow.hpp"
#include "hybrid/ui/Gl.hpp"

#include <algorithm>
#include <cmath>

// Apple marks NSOpenGL* deprecated (since 10.14) but ships it on every Mac, Intel and Apple silicon.
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

using hc::ui::InputEvent;

@interface HCGlView : NSView {
@public
    hc::ui::GlWindow::Impl* owner;
}
@end

@interface HCGlTimerTarget : NSObject {
@public
    hc::ui::GlWindow::Impl* owner;
}
- (void)tick:(NSTimer*)timer;
@end

namespace hc::ui {

struct GlWindow::Impl {
    HCGlView*               view    = nil;
    NSWindow*               window  = nil;   // only for create()
    NSOpenGLContext*        context = nil;
    NSTimer*                timer   = nil;
    HCGlTimerTarget*        target  = nil;
    std::function<void()>   onTimer;
    std::vector<InputEvent> events;
    CGLContextObj           prev    = nullptr;
    bool                    closed = false, closeAsks = false, child = false;
    int                     pointsW = 1, pointsH = 1;

    float backing() const {
        if (view && view.window) return static_cast<float>(view.window.backingScaleFactor);
        if (NSScreen* s = NSScreen.mainScreen) return static_cast<float>(s.backingScaleFactor);
        return 1.0f;
    }
    void push(InputEvent e) { events.push_back(std::move(e)); }
    InputEvent pointer(NSEvent* ev, InputEvent::Type type) const {
        InputEvent e;
        e.type = type;
        const NSPoint p = [view convertPoint:ev.locationInWindow fromView:nil];   // flipped view: y down
        const float b = backing();
        e.x = static_cast<float>(p.x) * b;
        e.y = static_cast<float>(p.y) * b;
        const NSEventModifierFlags m = ev.modifierFlags;
        e.shift = (m & NSEventModifierFlagShift) != 0;
        e.ctrl  = (m & (NSEventModifierFlagCommand | NSEventModifierFlagControl)) != 0;
        e.fine  = e.shift || e.ctrl;
        return e;
    }
};

} // namespace hc::ui

@implementation HCGlView
- (BOOL)isFlipped { return YES; }
- (BOOL)isOpaque { return YES; }
- (BOOL)acceptsFirstResponder { return YES; }
- (BOOL)acceptsFirstMouse:(NSEvent*)event { (void)event; return YES; }
- (void)mouseDown:(NSEvent*)ev {
    if (!owner) return;
    [self.window makeFirstResponder:self];
    InputEvent e = owner->pointer(ev, InputEvent::Type::MouseDown);
    e.doubleClick = ev.clickCount == 2;
    owner->push(e);
}
- (void)mouseDragged:(NSEvent*)ev { if (owner) owner->push(owner->pointer(ev, InputEvent::Type::MouseMove)); }
- (void)mouseMoved:(NSEvent*)ev { if (owner) owner->push(owner->pointer(ev, InputEvent::Type::MouseMove)); }
- (void)mouseUp:(NSEvent*)ev { if (owner) owner->push(owner->pointer(ev, InputEvent::Type::MouseUp)); }
- (void)rightMouseDown:(NSEvent*)ev { if (owner) owner->push(owner->pointer(ev, InputEvent::Type::RightDown)); }
- (void)scrollWheel:(NSEvent*)ev {
    if (!owner) return;
    InputEvent e = owner->pointer(ev, InputEvent::Type::Wheel);
    // A mouse wheel notch is ~1 line; a trackpad sends fine pixel deltas (about 10 per notch).
    const double dy = ev.hasPreciseScrollingDeltas ? ev.scrollingDeltaY / 10.0 : ev.scrollingDeltaY;
    e.wheel = static_cast<float>(ev.isDirectionInvertedFromDevice ? -dy : dy);
    if (e.wheel != 0.0f) owner->push(e);
}
- (void)updateTrackingAreas {
    for (NSTrackingArea* a in self.trackingAreas) [self removeTrackingArea:a];
    NSTrackingArea* area = [[NSTrackingArea alloc]
        initWithRect:self.bounds
             options:NSTrackingMouseMoved | NSTrackingActiveAlways | NSTrackingInVisibleRect
               owner:self
            userInfo:nil];
    [self addTrackingArea:area];
    [area release];
    [super updateTrackingAreas];
}
- (void)viewDidChangeBackingProperties {
    [super viewDidChangeBackingProperties];
    if (owner) owner->push(InputEvent{InputEvent::Type::Resize});
}
- (void)setFrameSize:(NSSize)size {
    [super setFrameSize:size];
    if (owner && owner->context) [owner->context update];
}
@end

@implementation HCGlTimerTarget
- (void)tick:(NSTimer*)timer {
    (void)timer;
    if (owner && owner->onTimer) owner->onTimer();
}
@end

namespace hc::ui {
namespace {

NSOpenGLContext* makeContext(std::string* error) {
    const NSOpenGLPixelFormatAttribute attrs[] = {
        NSOpenGLPFAOpenGLProfile, NSOpenGLProfileVersion3_2Core,   // the newest core profile: GL 4.1
        NSOpenGLPFADoubleBuffer,
        NSOpenGLPFAColorSize, 24,
        NSOpenGLPFAAlphaSize, 8,
        NSOpenGLPFAAccelerated,
        NSOpenGLPFAAllowOfflineRenderers,
        0};
    NSOpenGLPixelFormat* pf = [[NSOpenGLPixelFormat alloc] initWithAttributes:attrs];
    if (!pf) {
        if (error) *error = "no OpenGL 3.3 core pixel format on this Mac";
        return nil;
    }
    NSOpenGLContext* ctx = [[NSOpenGLContext alloc] initWithFormat:pf shareContext:nil];
    [pf release];
    if (!ctx && error) *error = "could not create an OpenGL core context";
    if (ctx) {
        const GLint zero = 0;   // never wait for the display refresh: the host's run loop must not stall
        [ctx setValues:&zero forParameter:NSOpenGLContextParameterSwapInterval];
    }
    return ctx;
}

HCGlView* makeView(GlWindow::Impl* owner, int w, int h) {
    HCGlView* v = [[HCGlView alloc] initWithFrame:NSMakeRect(0, 0, std::max(1, w), std::max(1, h))];
    v->owner = owner;
    v.wantsBestResolutionOpenGLSurface = YES;   // draw at full Retina resolution
    return v;
}

} // namespace

GlWindow::GlWindow() : impl_(std::make_unique<Impl>()) {}
GlWindow::~GlWindow() { destroy(); }

bool GlWindow::create(const std::wstring& title, int clientW, int clientH, bool visible, std::string* error) {
    @autoreleasepool {
        destroy();
        impl_->context = makeContext(error);
        if (!impl_->context) return false;
        impl_->pointsW = std::max(1, clientW);
        impl_->pointsH = std::max(1, clientH);
        impl_->view = makeView(impl_.get(), impl_->pointsW, impl_->pointsH);
        if (visible) {
            impl_->window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, impl_->pointsW, impl_->pointsH)
                                                        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                                                                  NSWindowStyleMaskResizable | NSWindowStyleMaskMiniaturizable
                                                          backing:NSBackingStoreBuffered
                                                            defer:NO];
            impl_->window.releasedWhenClosed = NO;
            impl_->window.contentView = impl_->view;
            setTitle(title);
            [impl_->window center];
            [impl_->window makeKeyAndOrderFront:nil];
            [impl_->context setView:impl_->view];
        }
        // Hidden: the context has no drawable; rendering goes to the renderer's own framebuffers.
        impl_->prev = CGLGetCurrentContext();
        [impl_->context makeCurrentContext];
        return true;
    }
}

bool GlWindow::createChild(void* parentView, int clientW, int clientH, std::string* error) {
    @autoreleasepool {
        destroy();
        NSView* parent = static_cast<NSView*>(parentView);
        if (!parent) { if (error) *error = "no parent view"; return false; }
        impl_->context = makeContext(error);
        if (!impl_->context) return false;
        impl_->child = true;
        impl_->pointsW = std::max(1, clientW);
        impl_->pointsH = std::max(1, clientH);
        impl_->view = makeView(impl_.get(), impl_->pointsW, impl_->pointsH);
        [parent addSubview:impl_->view];
        [impl_->context setView:impl_->view];
        // Leave our context current for the caller's set-up (renderer, textures); it calls restoreContext().
        impl_->prev = CGLGetCurrentContext();
        [impl_->context makeCurrentContext];
        return true;
    }
}

void GlWindow::setTimer(unsigned int timerMs, std::function<void()> onTimer) {
    impl_->onTimer = std::move(onTimer);
    if (impl_->timer) { [impl_->timer invalidate]; impl_->timer = nil; }
    if (!impl_->target) {
        impl_->target = [[HCGlTimerTarget alloc] init];
        impl_->target->owner = impl_.get();
    }
    impl_->timer = [NSTimer timerWithTimeInterval:static_cast<double>(std::max(1u, timerMs)) / 1000.0
                                           target:impl_->target
                                         selector:@selector(tick:)
                                         userInfo:nil
                                          repeats:YES];
    // Common modes: keep drawing while the host is in a menu or a drag.
    [[NSRunLoop mainRunLoop] addTimer:impl_->timer forMode:NSRunLoopCommonModes];
}

void GlWindow::resizeChild(int w, int h) noexcept {
    impl_->pointsW = std::max(1, w);
    impl_->pointsH = std::max(1, h);
    if (impl_->view) [impl_->view setFrame:NSMakeRect(0, 0, impl_->pointsW, impl_->pointsH)];
    if (impl_->context) [impl_->context update];
}

void GlWindow::makeCurrent() noexcept {
    impl_->prev = CGLGetCurrentContext();
    if (impl_->context) [impl_->context makeCurrentContext];
}

void GlWindow::restoreContext() noexcept {
    CGLSetCurrentContext(impl_->prev);
    impl_->prev = nullptr;
}

void GlWindow::destroy() noexcept {
    @autoreleasepool {
        if (impl_->timer) { [impl_->timer invalidate]; impl_->timer = nil; }
        if (impl_->target) { impl_->target->owner = nullptr; [impl_->target release]; impl_->target = nil; }
        impl_->onTimer = nullptr;
        if (impl_->context) {
            if (CGLGetCurrentContext() == impl_->context.CGLContextObj) [NSOpenGLContext clearCurrentContext];
            [impl_->context clearDrawable];
            [impl_->context release];
            impl_->context = nil;
        }
        if (impl_->view) {
            impl_->view->owner = nullptr;
            [impl_->view removeFromSuperview];
            [impl_->view release];
            impl_->view = nil;
        }
        if (impl_->window) {
            [impl_->window close];
            [impl_->window release];
            impl_->window = nil;
        }
        impl_->events.clear();
        impl_->child = false;
    }
}

bool GlWindow::pump() {
    @autoreleasepool {
        while (NSEvent* ev = [NSApp nextEventMatchingMask:NSEventMaskAny untilDate:nil inMode:NSDefaultRunLoopMode dequeue:YES])
            [NSApp sendEvent:ev];
    }
    if (impl_->window && !impl_->window.visible && !impl_->closeAsks) impl_->closed = true;
    return !impl_->closed;
}

std::vector<InputEvent> GlWindow::takeEvents() {
    std::vector<InputEvent> out;
    out.swap(impl_->events);
    return out;
}

void GlWindow::swap() noexcept { if (impl_->context) [impl_->context flushBuffer]; }
void GlWindow::setVsync(bool on) noexcept {
    if (!impl_->context) return;
    const GLint v = on ? 1 : 0;
    [impl_->context setValues:&v forParameter:NSOpenGLContextParameterSwapInterval];
}
void GlWindow::setTitle(const std::wstring& t) noexcept {
    if (!impl_->window) return;
    std::string utf8;
    for (wchar_t c : t) {
        const auto u = static_cast<unsigned>(c);
        if (u < 0x80) utf8 += static_cast<char>(u);
        else if (u < 0x800) { utf8 += static_cast<char>(0xC0 | (u >> 6)); utf8 += static_cast<char>(0x80 | (u & 0x3F)); }
        else { utf8 += static_cast<char>(0xE0 | (u >> 12)); utf8 += static_cast<char>(0x80 | ((u >> 6) & 0x3F)); utf8 += static_cast<char>(0x80 | (u & 0x3F)); }
    }
    impl_->window.title = [NSString stringWithUTF8String:utf8.c_str()];
}
void GlWindow::setCloseAsks(bool on) noexcept { impl_->closeAsks = on; }
void GlWindow::requestClose() noexcept { impl_->closed = true; }
const wchar_t* GlWindow::className() noexcept { return L"HCGlView"; }

int GlWindow::pixelWidth() const noexcept {
    return std::max(1, static_cast<int>(std::lround(impl_->pointsW * impl_->backing())));
}
int GlWindow::pixelHeight() const noexcept {
    return std::max(1, static_cast<int>(std::lround(impl_->pointsH * impl_->backing())));
}
float GlWindow::dpiScale() const noexcept { return impl_->backing(); }
float GlWindow::backingScale() const noexcept { return impl_->backing(); }
bool  GlWindow::minimized() const noexcept { return impl_->window && impl_->window.miniaturized; }
void* GlWindow::nativeHandle() const noexcept { return impl_->view; }

bool GlWindow::workArea(int& width, int& height, float& displayScale) noexcept {
    NSScreen* s = NSScreen.mainScreen;
    if (!s) return false;
    const NSRect r = s.visibleFrame;
    width = static_cast<int>(r.size.width);
    height = static_cast<int>(r.size.height);
    displayScale = 1.0f;   // sizes on a Mac are points: Retina is handled by backingScale()
    return width > 0 && height > 0;
}

} // namespace hc::ui
