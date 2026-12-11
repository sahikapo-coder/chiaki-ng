#ifndef MAC_MOUSE_CAPTURE_H
#define MAC_MOUSE_CAPTURE_H

#include <functional>

// Freezes the pointer and reports raw mouse movement (in points) while active.
// The cursor no longer moves, so macOS "shake to locate" never triggers and fast
// moves can't leave the window.
void chiakiMacMouseCaptureStart(std::function<void(double dx, double dy)> on_move);
void chiakiMacMouseCaptureStop();

#endif
