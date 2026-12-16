#!/usr/bin/env bash
# Copy dictate and its pill into your home. Nothing needs root, nothing is started.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)

missing=()
for c in uv pw-record wtype wl-copy quickshell notify-send; do
  command -v "$c" >/dev/null || missing+=("$c")
done
if [ "${#missing[@]}" -gt 0 ]; then
  echo "missing: ${missing[*]} (see Requirements in README.md)" >&2
  exit 1
fi

pill="$HOME/.config/quickshell/dictation-pill"
units="$HOME/.config/systemd/user"
conf="$HOME/.config/dictation"
install -d "$HOME/.local/bin" "$pill" "$units"
install -d -m 700 "$conf"
install -m 755 "$here/bin/dictate" "$HOME/.local/bin/"
install -m 644 "$here"/pill/*.qml "$pill/"
install -m 644 "$here/systemd/dictation-pill.service" "$units/"
if [ ! -e "$conf/env" ]; then
  install -m 600 /dev/null "$conf/env"
  echo "DEEPGRAM_API_KEY=" > "$conf/env"
fi
systemctl --user daemon-reload || echo "note: run 'systemctl --user daemon-reload' yourself"

cat <<EOF
Installed. Next:
  1. cloud: put your key in $conf/env      local (NVIDIA): run ./setup-local.sh
  2. systemctl --user enable --now dictation-pill
  3. bind a key to: $HOME/.local/bin/dictate
EOF
