#!/bin/sh
set -eu

if [ -z "${HF_MODEL_REPO:-}" ] || [ -z "${HF_MODEL_FILE:-}" ]; then
  echo "HF_MODEL_REPO and HF_MODEL_FILE must be set" >&2
  exit 1
fi

MODEL_PATH="${MODEL_DIR%/}/${HF_MODEL_FILE}"

if [ ! -f "$MODEL_PATH" ]; then
  if [ -z "${HF_TOKEN:-}" ]; then
    echo "No HF_TOKEN provided; downloading public model (set HF_TOKEN for gated repos)" >&2
  fi
  python3 - <<'PY'
import os
from huggingface_hub import snapshot_download

repo_id = os.environ["HF_MODEL_REPO"]
file = os.environ["HF_MODEL_FILE"]
local_dir = os.environ.get("MODEL_DIR", "/models")
token = os.environ.get("HF_TOKEN") or None

snapshot_download(
    repo_id=repo_id,
    local_dir=local_dir,
    local_dir_use_symlinks=False,
    allow_patterns=[file],
    token=token,
)
PY
fi

exec llama-server --model "$MODEL_PATH" "$@"
