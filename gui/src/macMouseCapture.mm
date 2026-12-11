#include "macMouseCapture.h"

#import <AppKit/AppKit.h>
#include <ApplicationServices/ApplicationServices.h>

static id g_monitor = nil;
static std::function<void(double, double)> g_on_move;

void chiakiMacMouseCaptureStart(std::function<void(double dx, double dy)> on_move)
{
	g_on_move = std::move(on_move);
	if(!g_monitor)
	{
		NSEventMask mask = NSEventMaskMouseMoved | NSEventMaskLeftMouseDragged |
			NSEventMaskRightMouseDragged | NSEventMaskOtherMouseDragged;
		g_monitor = [NSEvent addLocalMonitorForEventsMatchingMask:mask handler:^NSEvent *(NSEvent *event) {
			if(g_on_move)
			{
				double dx = [event deltaX];
				double dy = [event deltaY];
				if(dx != 0.0 || dy != 0.0)
					g_on_move(dx, dy);
			}
			return event;
		}];
	}
	// Detach the pointer from the mouse: the cursor stays put while movement keeps arriving as deltas
	CGAssociateMouseAndMouseCursorPosition(false);
}

void chiakiMacMouseCaptureStop()
{
	CGAssociateMouseAndMouseCursorPosition(true);
	if(g_monitor)
	{
		[NSEvent removeMonitor:g_monitor];
		g_monitor = nil;
	}
	g_on_move = nullptr;
}
