#include "capslockstate.h"

#if defined(_WIN32)
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>

bool chiakiCapsLockOn(bool *known)
{
	if(known)
		*known = true;
	return (GetKeyState(VK_CAPITAL) & 0x0001) != 0;
}

#elif defined(__APPLE__)
#include <ApplicationServices/ApplicationServices.h>

bool chiakiCapsLockOn(bool *known)
{
	if(known)
		*known = true;
	return (CGEventSourceFlagsState(kCGEventSourceStateHIDSystemState) & kCGEventFlagMaskAlphaShift) != 0;
}

#else

bool chiakiCapsLockOn(bool *known)
{
	if(known)
		*known = false;
	return false;
}

#endif
