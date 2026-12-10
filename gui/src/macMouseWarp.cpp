#include "macMouseWarp.h"
#include <ApplicationServices/ApplicationServices.h>

void chiakiMacWarpMouse(double x, double y)
{
	static bool suppression_disabled = false;
	if(!suppression_disabled)
	{
		CGEventSourceRef source = CGEventSourceCreate(kCGEventSourceStateCombinedSessionState);
		if(source)
		{
			CGEventSourceSetLocalEventsSuppressionInterval(source, 0.0);
			CFRelease(source);
		}
		suppression_disabled = true;
	}
	CGWarpMouseCursorPosition(CGPointMake(x, y));
	// Re-associate so the warp doesn't freeze the pointer for a moment
	CGAssociateMouseAndMouseCursorPosition(true);
}
