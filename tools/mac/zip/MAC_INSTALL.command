#!/bin/bash
# HYBRID ELITE MAFIA - HEM plug-ins for Mac: one-click installer.
# Installs into YOUR user plug-in folders, so no admin password is needed:
#   ~/Library/Audio/Plug-Ins/VST3        (.vst3)
#   ~/Library/Audio/Plug-Ins/Components  (.component, Audio Units)

cd "$(dirname "$0")" || exit 1
HERE="$(pwd)"
VST3_DIR="$HOME/Library/Audio/Plug-Ins/VST3"
AU_DIR="$HOME/Library/Audio/Plug-Ins/Components"

pause() {
  if [ -t 0 ]; then
    echo
    read -n 1 -s -r -p "Press any key to close this window..."
    echo
  fi
}

echo "=================================================="
echo "  HYBRID ELITE MAFIA - HEM PLUG-INS FOR MAC"
echo "=================================================="
echo

mkdir -p "$VST3_DIR" "$AU_DIR" || { echo "Could not create the plug-in folders."; pause; exit 1; }

vst=0; au=0; bad=0
install_one() {   # $1 = bundle, $2 = destination folder
  local src="$1" dest="$2/$(basename "$1")"
  rm -rf "$dest"
  if cp -R "$src" "$dest" \
     && xattr -cr "$dest" \
     && codesign --force --deep --sign - "$dest" >/dev/null 2>&1; then
    echo "  OK   $(basename "$dest")"
    return 0
  fi
  echo "  FAIL $(basename "$dest")"
  return 1
}

echo "Installing VST3 plug-ins..."
while IFS= read -r -d '' b; do
  if install_one "$b" "$VST3_DIR"; then vst=$((vst+1)); else bad=$((bad+1)); fi
done < <(find "$HERE" -name '*.vst3' -type d -prune -print0)

echo
echo "Installing Audio Units..."
while IFS= read -r -d '' b; do
  if install_one "$b" "$AU_DIR"; then au=$((au+1)); else bad=$((bad+1)); fi
done < <(find "$HERE" -name '*.component' -type d -prune -print0)

# make macOS look at the new Audio Units again
killall -9 AudioComponentRegistrar >/dev/null 2>&1

echo
echo "Installed: $vst VST3 and $au Audio Units."
if [ "$vst" -eq 0 ] && [ "$au" -eq 0 ]; then
  echo "No plug-ins were found next to this file. Unzip the whole download first,"
  echo "then double-click MAC_INSTALL.command inside the unzipped folder."
  pause
  exit 1
fi
if [ "$bad" -ne 0 ]; then
  echo "$bad plug-in(s) could not be installed (see FAIL above)."
  pause
  exit 1
fi
echo
echo "DONE! Restart your DAW to use your plugins."
pause
exit 0
