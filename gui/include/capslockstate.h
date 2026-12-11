#ifndef CHIAKI_CAPSLOCKSTATE_H
#define CHIAKI_CAPSLOCKSTATE_H

// Whether Caps Lock is currently on. Sets *known to false where the state can't be read.
bool chiakiCapsLockOn(bool *known);

#endif
