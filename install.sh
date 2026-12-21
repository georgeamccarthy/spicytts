#!/bin/bash
# SpicyTTS installer: links the commands, downloads the Kokoro voice model, and adds the Hyprland keys.
# Run from the plugin folder after `omarchy plugin add https://github.com/georgeamccarthy/spicytts --enable`.
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
bin="$HOME/.local/bin"; model="$HOME/.local/share/kokoro"; binds="$HOME/.config/hypr/bindings.lua"

missing=()
for c in uv jq wl-copy wl-paste pw-cat hyprctl; do command -v "$c" >/dev/null || missing+=("$c"); done
if ((${#missing[@]})); then
  echo "Missing commands: ${missing[*]}. Install uv, jq, wl-clipboard and pipewire, then run this again." >&2; exit 1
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

cfg="${XDG_CONFIG_HOME:-$HOME/.config}/spicytts/config.json"
if [[ ! -s $cfg ]]; then
  mkdir -p "$(dirname "$cfg")"
  echo '{
  "voice": "bm_daniel",
  "speed": 1.0,
  "caption": false,
  "glow": true,
  "keys": { "read": "ALT + Alt_L", "back": "ALT + Left", "next": "ALT + Right", "faster": "ALT + Up", "slower": "ALT + Down" }
}' >"$cfg"
fi

# Keys live between markers, so re-running the installer after an update replaces them.
echo "Setting up keys in $binds"
touch "$binds"
sed -i '/^-- SpicyTTS begin/,/^-- SpicyTTS end/d' "$binds"
cat >>"$binds" <<'LUA'
-- SpicyTTS begin (managed by SpicyTTS's install.sh). Keys are set in ~/.config/spicytts/config.json.
pcall(dofile, os.getenv("HOME") .. "/.config/hypr/spicytts.lua")
-- SpicyTTS end
LUA
"$bin/spicy-control" keys
hyprctl reload >/dev/null 2>&1 || true
rm -f "$bin/spicy-skip"   # replaced by spicy-key

echo "Done. Highlight some text and tap Left Alt (Option on a Mac)."
