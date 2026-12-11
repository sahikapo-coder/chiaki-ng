chiaki-ng (PS5 / PS4 Remote Play) with GTA 6-style keyboard & mouse controls. This release is replaced by every new build, so this page always has the newest version.

**Downloads**
- **Mac (Apple Silicon: M1/M2/M3/M4):** `chiaki-ng-GTA-macOS-AppleSilicon.dmg`. Open it, drag chiaki-ng to Applications. First launch: System Settings → Privacy & Security → Open Anyway.
- **Windows (installer):** `chiaki-ng-GTA-Windows-installer.exe`. If SmartScreen warns, click More info → Run anyway.
- **Windows (no install):** `chiaki-ng-GTA-Windows-portable.zip`. Unzip anywhere and run `chiaki.exe`.

**In a stream**
- F1: keybind menu (two keys per button, mouse look, sensitivity, auto vehicle mode)
- F: interact + switches to vehicle controls; E: interact without switching; X: manual switch
- V: back · Caps Lock: focus · Ctrl (vehicle): wheelie/stoppie · Esc: pause · M: map

**Mac: stop stutter from AirDrop (recommended)**
AirDrop's hidden radio interrupts Wi-Fi about once a second, which makes the stream stutter. chiaki-ng can switch it off while you stream and back on afterwards, but it needs permission first. Run this once in Terminal (it asks for your Mac password):

```
echo "$(id -un) ALL=(root) NOPASSWD: /sbin/ifconfig awdl0 down, /sbin/ifconfig awdl0 up" | sudo tee /etc/sudoers.d/chiaki-awdl >/dev/null && sudo chmod 440 /etc/sudoers.d/chiaki-awdl
```

This only allows those two commands. The on/off switch is in the F1 menu. To remove the permission: `sudo rm /etc/sudoers.d/chiaki-awdl`

Not signed by Apple or Microsoft, which is why the first launch needs the extra click.
