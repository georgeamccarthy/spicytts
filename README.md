# SpicyTTS

Highlight text anywhere on [Omarchy](https://omarchy.org), tap **Left Option**, and hear it read aloud in a natural voice that runs on your own machine. A caption lights up each word as it's spoken and the window you're reading glows, so your eyes have something to follow.

Use it for anything, but it's designed for people with ADHD who take text in best by reading along while it's read to them.

## Why

Adults with ADHD report that AI-powered text-to-speech narration supports focus and comprehension, particularly for complex texts [1]. They also reread words far more often than other readers, which makes reading slower and less meaningful [2]; a voice that keeps moving sets a steady pace to follow. Reading along while listening hasn't been tested directly in adults yet, so try it and see if it suits you.

1. Thach, H. (2025). Assistive Technology and AI-Driven Narration: ADHD Adults' Experiences in Digital Reading Environments. *The Journal of Applied Instructional Design*.
2. Stern, P., et al. (2024). Unique Patterns of Eye Movements Characterizing Inattentive Reading in ADHD. *Journal of Attention Disorders*.

## Keys

| Key | Does |
|---|---|
| Left Option (tap) | Read the highlighted text. Tap again to pause, again to resume. |
| Alt + Left / Right | Previous / next sentence while reading. |

The bar icon pulses while the voice loads and lights up while it reads. Click it to pause or resume, right click to stop.

## Install

Needs `uv`, `jq`, `wl-clipboard` and PipeWire.

```bash
omarchy plugin add https://github.com/georgeamccarthy/spicytts --enable
~/.config/omarchy/plugins/georgeamccarthy.spicytts/install.sh
```

The installer adds the keys to `~/.config/hypr/bindings.lua`, links its commands into `~/.local/bin`, and downloads the voice model (about 350 MB).

The voice is [Kokoro](https://huggingface.co/hexgrad/Kokoro-82M) via [kokoro-onnx](https://github.com/thewh1teagle/kokoro-onnx): offline, free, and fine on a laptop CPU. It also works from the terminal: `spicy-say "any text"`, or `spicy-say -v af_heart` for another voice.

## Uninstall

```bash
omarchy plugin remove georgeamccarthy.spicytts
rm ~/.local/bin/spicy-* && rm -r ~/.local/share/kokoro
```

Then delete the SpicyTTS lines from `~/.config/hypr/bindings.lua`.

MIT licensed.
