#!/usr/bin/env bash
# One-command setup for MeraHaq AI.
#
# Usage:
#   bash scripts/setup.sh            # install deps + scaffold .env
#   bash scripts/setup.sh --with-db  # ...and rebuild the local corpus DB
#                                      # (needs DATABASE_URL, JWT_SECRET and
#                                      # LLM_API_KEY filled in .env first)
#
# The database step is the script CONTRIBUTING.md already documents:
#   bash scripts/restore-local-db.sh
set -euo pipefail
cd "$(dirname "$0")/.."

WITH_DB=false
if [[ "${1:-}" == "--with-db" ]]; then
  WITH_DB=true
elif [[ -n "${1:-}" ]]; then
  echo "[setup] unknown option: $1 (only --with-db is supported)" >&2
  exit 1
fi

# --- 1. Node.js -------------------------------------------------------------
if ! command -v node >/dev/null 2>&1; then
  echo "[setup] Node.js is not installed. Install it first: https://nodejs.org" >&2
  exit 1
fi
echo "[setup] node $(node --version)"

# --- 2. pnpm ----------------------------------------------------------------
# Same fallback the repo already uses in scripts/restore-local-db.sh:
# pnpm 10.4.1 via npm, so no global install is needed.
if command -v pnpm >/dev/null 2>&1; then
  PNPM="pnpm"
else
  echo "[setup] pnpm not found — using pnpm@10.4.1 via npm (no global install needed)"
  PNPM="npm exec --yes --package=pnpm@10.4.1 -- pnpm"
fi

# --- 3. .env scaffold -------------------------------------------------------
if [[ ! -f .env ]]; then
  cp .env.example .env
  echo "[setup] created .env from .env.example — fill in DATABASE_URL, JWT_SECRET and LLM_API_KEY"
else
  echo "[setup] .env already exists — leaving it untouched"
fi

# --- 4. Dependencies --------------------------------------------------------
echo "[setup] installing dependencies..."
$PNPM install

# --- 5. Local corpus DB (optional) ------------------------------------------
if [[ "$WITH_DB" == true ]]; then
  for var in DATABASE_URL JWT_SECRET LLM_API_KEY; do
    value="$(grep -E "^${var}=" .env | cut -d= -f2- || true)"
    if [[ -z "${value//[[:space:]]/}" ]]; then
      echo "[setup] --with-db needs $var set in .env first (it is empty)" >&2
      exit 1
    fi
  done
  bash scripts/restore-local-db.sh
fi

echo
echo "[setup] done."
echo "  Fill in .env (DATABASE_URL, JWT_SECRET, LLM_API_KEY), then:"
echo "    pnpm dev     # develop"
echo "    pnpm test    # run the test suite"
echo "  Full local corpus: bash scripts/setup.sh --with-db"
