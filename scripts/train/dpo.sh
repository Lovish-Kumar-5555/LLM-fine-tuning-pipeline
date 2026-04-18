#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT}"
PYTHON_BIN="${ROOT}/.venv/Scripts/python.exe"

if [[ $# -ge 1 ]]; then
  CFG="$1"
  shift
else
  CFG="${ROOT}/configs/train/llamafactory_qwen25_15b_lora_dpo.yaml"
fi

if [[ ! -x "${PYTHON_BIN}" ]]; then
  echo "Missing ${PYTHON_BIN}. Create venv and install deps first."
  exit 1
fi

if ! "${PYTHON_BIN}" -c "import llamafactory" >/dev/null 2>&1; then
  echo "LlamaFactory not installed in ${PYTHON_BIN} environment."
  echo "Run: ${PYTHON_BIN} -m pip install -e '.[train]'"
  exit 1
fi

if [[ ! -f "${ROOT}/artifacts/data/dataset_info.json" ]]; then
  echo "Missing ${ROOT}/artifacts/data/dataset_info.json - run scripts/data/prepare.sh first."
  exit 1
fi

if [[ ! -s "${ROOT}/artifacts/data/dpo.jsonl" ]]; then
  echo "Missing or empty ${ROOT}/artifacts/data/dpo.jsonl - run scripts/data/prepare.sh first."
  exit 1
fi

if ! "${PYTHON_BIN}" -c "import importlib.metadata as m; m.version('bitsandbytes')" >/dev/null 2>&1; then
  echo "bitsandbytes metadata missing in ${PYTHON_BIN} environment."
  echo "Run: ${PYTHON_BIN} -m pip install --force-reinstall bitsandbytes>=0.39.0"
  exit 1
fi

exec "${PYTHON_BIN}" -m llamafactory.cli train "${CFG}" "$@"