#!/usr/bin/env bash
# Cloud Agent bootstrap for the secondbrain repo.
#
# Prepares the two code components that make up the day-to-day development
# experience (and that CI exercises):
#   - ingest/  : Python CLI `brain` (managed with uv)
#   - gateway/ : OAuth 2.1 gateway (Node/TypeScript)
#
# The Docker `infra/` stack (FalkorDB + per-tenant Graphiti MCP) is the
# deployment layer and needs external LLM/embeddings API keys to do real work,
# so it is intentionally out of scope here.
#
# Must stay idempotent: it runs to create the environment snapshot and may run
# again against cached state.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "==> secondbrain install (repo: ${REPO_ROOT})"

# --- system packages: tesseract OCR (spa+eng) for the ingest extract stage ---
# Enables OCR of scanned PDFs and images; without it that path is unavailable.
if ! command -v tesseract >/dev/null 2>&1; then
  echo "==> installing tesseract-ocr (spa+eng)"
  sudo apt-get update -qq
  sudo apt-get install -y -qq tesseract-ocr tesseract-ocr-spa tesseract-ocr-eng
else
  echo "==> tesseract already present: $(tesseract --version 2>&1 | head -1)"
fi

# --- uv (Python package/venv manager) ---
if ! command -v uv >/dev/null 2>&1; then
  echo "==> installing uv"
  curl -LsSf https://astral.sh/uv/install.sh | sh
fi
export PATH="${HOME}/.local/bin:${PATH}"
uv --version

# --- ingest: Python deps (pinned via uv.lock) ---
echo "==> ingest: uv python install 3.12 + uv sync --frozen"
uv python install 3.12
uv sync --frozen --project "${REPO_ROOT}/ingest"

# --- gateway: Node deps + TypeScript build ---
echo "==> gateway: npm ci + npm run build"
npm ci --prefix "${REPO_ROOT}/gateway"
npm run build --prefix "${REPO_ROOT}/gateway"

echo "==> secondbrain install complete"
