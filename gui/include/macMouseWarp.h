#ifndef MAC_MOUSE_WARP_H
#define MAC_MOUSE_WARP_H

// Moves the mouse cursor to a global position (in points) without the ~250 ms
// event suppression macOS normally applies after a warp, so mouse-look stays smooth.
void chiakiMacWarpMouse(double x, double y);

#endif
