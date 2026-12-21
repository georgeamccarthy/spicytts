#!/bin/bash
# SpicyTTS installer: links the commands, downloads the Kokoro voice model, and adds the Hyprland keys.
# Run from the plugin folder after `omarchy plugin add https://github.com/georgeamccarthy/spicytts --enable`.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
bin="$HOME/.local/bin"; model="$HOME/.local/share/kokoro"; binds="$HOME/.config/hypr/bindings.lua"

missing=()
for c in uv jq wl-copy wl-paste pw-cat hyprctl; do command -v "$c" >/dev/null || missing+=("$c"); done
if ((${#missing[@]})); then
  echo "Missing: ${missing[*]}. Install them first (uv, jq, wl-clipboard, pipewire)." >&2; exit 1
fi

echo "Linking commands into $bin"
mkdir -p "$bin"
for f in "$here"/bin/*; do chmod +x "$f"; ln -sf "$f" "$bin/$(basename "$f")"; done

mkdir -p "$model"
base=https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0
for f in kokoro-v1.0.onnx voices-v1.0.bin; do
  if [[ ! -s $model/$f ]]; then
    echo "Downloading $f (Kokoro voice model)"
    # IPv4: some networks stall on GitHub's release downloads over IPv6.
    curl -4 -fL --retry 3 -o "$model/$f.part" "$base/$f" && mv "$model/$f.part" "$model/$f"
  fi
done

echo "Preparing the Python environment (first run only)"
echo | "$bin/spicy-say" 2>/dev/null || true

if ! grep -q 'SpicyTTS' "$binds" 2>/dev/null; then
  echo "Adding keys to $binds"
  cat >>"$binds" <<'LUA'

-- SpicyTTS: Left Option tapped alone reads the highlighted text aloud (again to pause, again to resume).
-- A release bind, so Alt shortcuts (another key pressed during the hold) don't trigger it.
o.bind("ALT + Alt_L", "SpicyTTS: read highlighted text aloud", "spicy-read", { release = true, non_consuming = true })
-- While reading: Alt+Left / Alt+Right go back / forward a sentence (passed on to the app otherwise).
o.bind("ALT + Left", "SpicyTTS: previous sentence", "spicy-skip back")
o.bind("ALT + Right", "SpicyTTS: next sentence", "spicy-skip next")
LUA
  hyprctl reload >/dev/null || true
fi

echo "Done. Highlight some text and tap Left Option."
