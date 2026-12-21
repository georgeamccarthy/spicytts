# SpicyTTS

![SpicyTTS reading a highlighted paragraph aloud, with the window glowing and the spoken word lit in the caption](preview.gif)

[Watch with sound](https://github.com/georgeamccarthy/spicytts/releases/download/v1.2.1/spicytts-demo.mp4)

Highlight text anywhere on [Omarchy](https://omarchy.org), tap **Left Alt** (Option on a Mac), and hear it read aloud in a natural voice that runs on your own machine. The window you're reading glows while it speaks, so you can keep your eyes on the text and read along.

Use it for anything, but it's designed for people with ADHD who take text in best by reading along while it's read to them.

## Why

Adults with ADHD report that AI-powered text-to-speech narration supports focus and comprehension, particularly for complex texts [1]. They also reread words far more often than other readers, which makes reading slower and less meaningful [2]; a voice that keeps moving sets a steady pace to follow. Reading along while listening hasn't been tested directly in adults yet, so try it and see if it suits you.

1. Thach, H. (2025). Assistive Technology and AI-Driven Narration: ADHD Adults' Experiences in Digital Reading Environments. *The Journal of Applied Instructional Design*.
2. Stern, P., et al. (2024). Unique Patterns of Eye Movements Characterizing Inattentive Reading in ADHD. *Journal of Attention Disorders*.

## Keys

| Key | Does |
|---|---|
| Left Alt / Option (tap) | Read the highlighted text. Tap again to pause, again to resume. |
| Alt + Left / Right | Previous / next sentence while reading. |
| Alt + Up / Down | Faster / slower while reading. |

The chilli in the bar pulses while the voice loads and lights up while it reads. Click it to see the keys and settings, middle click to pause or resume, right click to stop.

## Settings

`~/.config/spicytts/config.json`:

```json
{
  "voice": "bm_daniel",
  "speed": 1.0,
  "caption": false,
  "glow": true,
  "keys": { "read": "ALT + Alt_L", "back": "ALT + Left", "next": "ALT + Right", "faster": "ALT + Up", "slower": "ALT + Down" }
}
```

- `voice`: any [Kokoro voice](https://huggingface.co/hexgrad/Kokoro-82M/blob/main/VOICES.md) (English ones start with `a` or `b`).
- `speed`: 0.5 to 2. Alt + Up / Down change it too.
- `caption`: `true` shows the sentence being read near the bottom of the screen, each word lit as it's spoken.
- `glow`: `false` turns off the glow round the window being read.
- `keys`: any [Hyprland key combo](https://wiki.hypr.land/Configuring/Binds/), or `""` to turn a key off. Changes apply as soon as you save.

## Install

Needs `uv`, `jq`, `wl-clipboard` and PipeWire.

```bash
omarchy plugin add https://github.com/georgeamccarthy/spicytts --enable
~/.config/omarchy/plugins/georgeamccarthy.spicytts/install.sh
```

The installer adds the keys to `~/.config/hypr/bindings.lua`, links its commands into `~/.local/bin`, and downloads the voice model (about 350 MB).

The voice is [Kokoro](https://huggingface.co/hexgrad/Kokoro-82M) via [kokoro-onnx](https://github.com/thewh1teagle/kokoro-onnx): offline, free, and fine on a laptop CPU. It also works from the terminal: `spicy-say "any text"`.

## Uninstall

```bash
omarchy plugin remove georgeamccarthy.spicytts
rm ~/.local/bin/spicy-* && rm -r ~/.local/share/kokoro ~/.config/spicytts
```

Then delete the lines between `-- SpicyTTS begin` and `-- SpicyTTS end` in `~/.config/hypr/bindings.lua`.

MIT licensed.
