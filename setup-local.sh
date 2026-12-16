#!/usr/bin/env bash
# Optional: run the speech model on your own NVIDIA GPU instead of the cloud.
# Builds llama.cpp with CUDA, downloads Voxtral Realtime (4.7 GB) and writes a user service.
#
#   LLAMA_SERVER=/path/to/llama-server ./setup-local.sh   # reuse a build you already have
#   JOBS=8 ./setup-local.sh                               # more parallel build jobs (default 4)
set -euo pipefail

LLAMA_COMMIT=f89a243d53c741cecc2b3630e491de61f459294c  # the build this was tested with
MODEL_URL=https://huggingface.co/ggml-org/Voxtral-Mini-4B-Realtime-2602-GGUF/resolve/main
MODEL=Voxtral-Mini-4B-Realtime-2602-Q8_0.gguf
MMPROJ=mmproj-Voxtral-Mini-4B-Realtime-2602-Q8_0.gguf
MIN_VRAM=5800  # MiB; the model holds about 4.7 GB

data="${XDG_DATA_HOME:-$HOME/.local/share}/dictation"
unit="$HOME/.config/systemd/user/dictation-model.service"
die() { echo "setup-local: $*" >&2; exit 1; }

command -v nvidia-smi >/dev/null || die "nvidia-smi not found: install the NVIDIA driver, or use the cloud backend"
vram=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | sort -n | tail -1)
[ "$vram" -ge "$MIN_VRAM" ] || die "this GPU has $vram MiB, the model needs a 6 GB card: use the cloud backend"

mkdir -p "$data/models" "$(dirname "$unit")"

server=${LLAMA_SERVER:-}
if [ -z "$server" ]; then
  server="$data/llama.cpp/build/bin/llama-server"
  if [ ! -x "$server" ]; then
    export PATH="$PATH:/opt/cuda/bin:/usr/local/cuda/bin"
    for c in git cmake c++ nvcc; do
      command -v "$c" >/dev/null || die "$c not found (nvcc comes with the CUDA toolkit)"
    done
    [ -d "$data/llama.cpp/.git" ] || git init -q "$data/llama.cpp"
    git -C "$data/llama.cpp" fetch --depth 1 https://github.com/ggml-org/llama.cpp "$LLAMA_COMMIT"
    git -C "$data/llama.cpp" checkout -q FETCH_HEAD
    cmake -S "$data/llama.cpp" -B "$data/llama.cpp/build" -DCMAKE_BUILD_TYPE=Release -DGGML_CUDA=ON
    cmake --build "$data/llama.cpp/build" --target llama-server -j "${JOBS:-4}"
  fi
fi
[ -x "$server" ] || die "no llama-server at $server"

fetch() { # fetch <file> <sha256>
  if [ ! -f "$data/models/$1" ]; then
    curl -fL -C - -o "$data/models/$1.part" "$MODEL_URL/$1"
    mv "$data/models/$1.part" "$data/models/$1"
  fi
  echo "$2  $data/models/$1" | sha256sum -c --quiet || die "$1 is damaged: delete it and run this again"
}
fetch "$MODEL" aa1df815ca5f95c0d964efef9661a138734f4419f68b86947feacdd19ea142d3
fetch "$MMPROJ" f28ae3e40f2b610c1c39b5c936ae854b73d0fc487518c6f69b76c22dbcea9ee3

cat > "$unit" <<EOF
[Unit]
Description=Voxtral Realtime speech model for dictate (:18090)

[Service]
# -c 2048: a larger context does not fit on a 6 GB card.
ExecStart="$server" --host 127.0.0.1 --port 18090 -m "$data/models/$MODEL" --mmproj "$data/models/$MMPROJ" -ngl 99 --parallel 1 -c 2048 --no-warmup
Restart=on-failure
RestartSec=10

[Install]
WantedBy=default.target
EOF
systemctl --user daemon-reload || echo "note: run 'systemctl --user daemon-reload' yourself"

cat <<EOF
Ready. The model keeps about 4.7 GB of GPU memory while it runs, so it is not started for you:
  systemctl --user start dictation-model
  dictate --local
Make local the default: echo local > ~/.config/dictation/backend
EOF
