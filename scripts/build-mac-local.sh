#!/bin/bash
# Builds Sahil's chiaki-ng (GTA keyboard & mouse controls, F1 keybind menu) for Apple Silicon Macs
# and installs it to /Applications. Mirrors chiaki-ng's own macOS build workflow.
set -euo pipefail

WORK="$HOME/chiaki-build"
SDL_PREFIX="$WORK/sdl"
REPO="https://github.com/sahikapo-coder/chiaki-ng.git"
BRANCH="gta-keyboard-mouse"

say() { printf '\n\033[1;32m==> %s\033[0m\n' "$1"; }

# 1. Homebrew
if ! command -v brew >/dev/null 2>&1; then
  if [ -x /opt/homebrew/bin/brew ]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  else
    say "Installing Homebrew (it will ask for your Mac password)"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    eval "$(/opt/homebrew/bin/brew shellenv)"
  fi
fi
BREW="$(brew --prefix)"

# 2. Build tools and libraries
say "Installing build tools and libraries (this is the slow part)"
brew update
brew install qt@6 ffmpeg pkgconf opus openssl@3 cmake ninja nasm protobuf@29 speexdsp libplacebo wget python-setuptools json-c miniupnpc libevent git
brew unlink openssl@4 >/dev/null 2>&1 || true
# Use Homebrew's Python (the macOS one is too old for some pip options)
brew install python >/dev/null 2>&1 || true
PY="$(brew --prefix python)/libexec/bin/python3"
[ -x "$PY" ] || PY="$(command -v python3)"
echo "Using Python: $PY"
"$PY" -m pip install --user 'protobuf>=5,<6' --break-system-packages 2>/dev/null \
  || "$PY" -m pip install --user 'protobuf>=5,<6'

# 3. Source code
say "Downloading your chiaki-ng fork"
mkdir -p "$WORK"
cd "$WORK"
if [ -d chiaki-ng/.git ]; then
  git -C chiaki-ng fetch origin "$BRANCH"
  git -C chiaki-ng checkout -f "$BRANCH"
  git -C chiaki-ng reset --hard "origin/$BRANCH"
  git -C chiaki-ng submodule update --init --recursive
else
  git clone --branch "$BRANCH" --recursive "$REPO" chiaki-ng
fi
cd chiaki-ng

# 4. SDL (installed inside the build folder, no admin needed)
if [ ! -f "$SDL_PREFIX/lib/libSDL2-2.0.0.dylib" ]; then
  say "Building SDL"
  INSTALL_PREFIX="$SDL_PREFIX" scripts/build-sdl2-compat.sh
  cp "$SDL_PREFIX/lib/pkgconfig/sdl2-compat.pc" "$SDL_PREFIX/lib/pkgconfig/sdl2.pc"
fi
export PKG_CONFIG_PATH="$SDL_PREFIX/lib/pkgconfig:${PKG_CONFIG_PATH:-}"

# 5. Build
say "Building chiaki-ng"
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DCHIAKI_ENABLE_CLI=OFF -DCHIAKI_ENABLE_STEAMDECK_NATIVE=OFF \
  -DPYTHON_EXECUTABLE="$PY" \
  -DOPENSSL_ROOT_DIR="$BREW/opt/openssl@3" \
  -DOPENSSL_INCLUDE_DIR="$BREW/opt/openssl@3/include" \
  -DOPENSSL_CRYPTO_LIBRARY="$BREW/opt/openssl@3/lib/libcrypto.dylib" \
  -DOPENSSL_SSL_LIBRARY="$BREW/opt/openssl@3/lib/libssl.dylib" \
  -DCMAKE_PREFIX_PATH="$SDL_PREFIX;$BREW/opt/openssl@3;$BREW/opt/qt@6;$BREW/opt/protobuf@29"
export CPATH="$BREW/opt/ffmpeg/include"
cmake --build build --config Release --target chiaki

# 6. Package into a standalone app
say "Packaging chiaki-ng.app"
rm -rf chiaki-ng.app
cp -a build/gui/chiaki.app chiaki-ng.app
cp scripts/qtwebengine_import.qml gui/src/qml/
"$BREW/opt/qt@6/bin/macdeployqt" chiaki-ng.app -qmldir="$PWD/gui/src/qml" -libpath="$BREW/lib"
mkdir -p chiaki-ng.app/Contents/Resources/vulkan/icd.d
if [ ! -d MoltenVK ]; then
  wget -q https://github.com/KhronosGroup/MoltenVK/releases/download/v1.4.2/MoltenVK-macos.tar
  tar xf MoltenVK-macos.tar
fi
cp MoltenVK/MoltenVK/dynamic/dylib/macOS/* chiaki-ng.app/Contents/Resources/vulkan/icd.d
"$BREW/opt/qt@6/bin/macdeployqt" chiaki-ng.app -qmldir="$PWD/gui/src/qml" -libpath="$BREW/lib"
if [ -d chiaki-ng.app/Contents/Frameworks/QtWebEngineCore.framework/Helpers/QtWebEngineProcess.app ]; then
  ln -sf ../../../../../../../Frameworks chiaki-ng.app/Contents/Frameworks/QtWebEngineCore.framework/Helpers/QtWebEngineProcess.app/Contents
fi
MACOS=chiaki-ng.app/Contents/MacOS
cp -f "$SDL_PREFIX/lib/libSDL3.dylib" "$MACOS/libSDL3.dylib"
cp -f "$SDL_PREFIX/lib/libSDL2-2.0.0.dylib" "$MACOS/libSDL2-2.0.0.dylib"
chmod u+w "$MACOS"/libSDL*.dylib
install_name_tool -id @executable_path/libSDL3.dylib "$MACOS/libSDL3.dylib"
install_name_tool -id @executable_path/libSDL2-2.0.0.dylib "$MACOS/libSDL2-2.0.0.dylib"
for old in "$SDL_PREFIX/lib/libSDL3.dylib" "$SDL_PREFIX/lib/libSDL3.0.dylib" @rpath/libSDL3.dylib @rpath/libSDL3.0.dylib; do
  install_name_tool -change "$old" @executable_path/libSDL3.dylib "$MACOS/libSDL2-2.0.0.dylib" 2>/dev/null || true
done
for old in "$SDL_PREFIX/lib/libSDL2-2.0.0.dylib" @rpath/libSDL2-2.0.0.dylib; do
  install_name_tool -change "$old" @executable_path/libSDL2-2.0.0.dylib "$MACOS/chiaki" 2>/dev/null || true
done
ln -sf libvulkan.1.dylib chiaki-ng.app/Contents/Frameworks/vulkan
codesign --force --entitlements gui/entitlements.xml --deep --sign - chiaki-ng.app

# 7. Let chiaki-ng switch the AirDrop radio off/on around streams without a password
#    (only these two exact commands; remove with: sudo rm /etc/sudoers.d/chiaki-awdl)
SUDOERS_FILE=/etc/sudoers.d/chiaki-awdl
if [ ! -f "$SUDOERS_FILE" ]; then
  say "Allowing chiaki-ng to turn AirDrop off while streaming (asks for your Mac password once)"
  TMP_RULE="$(mktemp)"
  printf '%s ALL=(root) NOPASSWD: /sbin/ifconfig awdl0 down, /sbin/ifconfig awdl0 up\n' "$(id -un)" > "$TMP_RULE"
  if /usr/sbin/visudo -cf "$TMP_RULE" >/dev/null; then
    sudo install -m 0440 -o root -g wheel "$TMP_RULE" "$SUDOERS_FILE"
  else
    echo "Skipping AirDrop permission (rule didn't validate)"
  fi
  rm -f "$TMP_RULE"
fi

# 8. Install (your current app is kept as a backup in Downloads, so pairing and settings stay)
say "Installing to /Applications"
osascript -e 'quit app "chiaki-ng"' >/dev/null 2>&1 || true
sleep 2
if [ -d /Applications/chiaki-ng.app ]; then
  BACKUP="$HOME/Downloads/chiaki-ng-original-$(date +%Y%m%d-%H%M%S).app"
  mv /Applications/chiaki-ng.app "$BACKUP"
  echo "Old app moved to $BACKUP"
fi
cp -a chiaki-ng.app /Applications/chiaki-ng.app
xattr -dr com.apple.quarantine /Applications/chiaki-ng.app 2>/dev/null || true

say "Done! Open chiaki-ng from Applications. In a stream, press F1 for the keybind menu."
open /Applications/chiaki-ng.app
