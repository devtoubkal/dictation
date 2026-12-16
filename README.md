# dictation

Live dictation for Linux desktops: **press a key, speak, and the words are typed where your cursor
is**. A small floating pill shows the elapsed time and the word count, and keeps the whole transcript
so you can copy it.

![The pill, open on a transcript](docs/pill.png)

Two ways to transcribe:

| | Cloud (default) | Local |
| --- | --- | --- |
| Engine | [Deepgram](https://deepgram.com) Nova-3 | [Voxtral Mini 4B Realtime](https://huggingface.co/mistralai/Voxtral-Mini-4B-Realtime-2602), in llama.cpp |
| Needs | an API key | an NVIDIA card with 6 GB or more |
| Your voice goes to | Deepgram | nowhere, it stays on your machine |
| Cost | billed per minute by Deepgram | free, holds about 5.3 GB of GPU memory |

## Requirements

- A Wayland compositor with layer-shell and virtual-keyboard support. Built and used on
  [niri](https://github.com/YaLTeR/niri); Sway and Hyprland offer the same protocols but are untested.
  GNOME does not offer them.
- `uv`, PipeWire (`pw-record`), `wtype`, `wl-clipboard`, `quickshell`, `libnotify` (`notify-send`).

## Install

```bash
git clone https://github.com/devtoubkal/dictation && cd dictation
./install.sh
```

For the cloud, put your key in `~/.config/dictation/env`:

```bash
DEEPGRAM_API_KEY=...
```

Start the pill, then bind a key to `dictate`:

```bash
systemctl --user enable --now dictation-pill
```

```kdl
// niri
Mod+Shift+D { spawn "~/.local/bin/dictate"; }
```

If the pill does not start at login, your compositor does not reach `graphical-session.target`: run
`quickshell -c dictation-pill` from its startup file instead.

### Local model on an NVIDIA card

```bash
./setup-local.sh
systemctl --user start dictation-model
dictate --local
```

The script checks your card, builds llama.cpp with CUDA and downloads the model (4.7 GB, checksums
verified). It needs the NVIDIA driver, the CUDA toolkit (`nvcc`), `cmake`, `git` and a C++ compiler.
The build is long and runs the processor hot, above all on a laptop: `JOBS=2 ./setup-local.sh` is
slower and cooler. Already have a recent CUDA build? `LLAMA_SERVER=/path/to/llama-server ./setup-local.sh` reuses it.

AMD and Intel cards are not covered by the script; the cloud backend works without any GPU.

## Usage

| Command | What it does |
| --- | --- |
| `dictate` | start, or stop the running take |
| `dictate --local` / `--cloud` | choose the engine for this take |
| `dictate --resume` | continue the last transcript |
| `dictate --stop` | stop |
| `dictate --dry-run` | print in the terminal instead of typing |
| `dictate --selfcheck` | test the parsing code, without microphone or network |

In the pill: click to open the transcript, `■` stops, `▶` resumes, `✕` stops and hides. It stays two
minutes after a take so you can still copy the text. It speaks French on a French desktop, English
otherwise.

## Settings

All in `~/.config/dictation/`:

- `env`: the Deepgram key. Keep it private (`chmod 600`).
- `backend`: `local` or `cloud`, the default engine.
- `keyterms`: words the cloud engine should favour, one per line (names, jargon).

Environment variables: `DICTATE_BACKEND`; `DICTATE_MAX_SECS`, which stops a forgotten take (600 by
default); `VOXTRAL_SOURCE`, a PipeWire source name; `VOXTRAL_VOLUME`, to lower the gain if the
microphone clips.

## When it does not work

Read `$XDG_RUNTIME_DIR/dictate.log` first.

- **`CUDA error: the requested functionality is not supported`** means the GPU is out of memory, not
  that CUDA is broken. Close what else uses the card.
- **Nothing is typed, and the log stops after `start:`**: an old session holds the model. Run
  `systemctl --user restart dictation-model`.
- **The text appears in the pill but not in the app**: `wtype` cannot type into X11 apps. Copy it from
  the pill.

## Uninstall

```bash
systemctl --user disable --now dictation-pill dictation-model
rm -r ~/.local/bin/dictate ~/.config/quickshell/dictation-pill ~/.config/dictation ~/.local/share/dictation
rm ~/.config/systemd/user/dictation-{pill,model}.service
```

## License

[MIT](LICENSE)
