#!/bin/bash
# Installs the project's Python dependencies (incl. dev tools: ruff, pytest)
# into .venv with uv, so linters and tests work in Claude Code cloud sessions.
set -euo pipefail

# Only run in Claude Code cloud sessions
if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  exit 0
fi

cd "${CLAUDE_PROJECT_DIR:-.}"

# uv is the project's package manager (see Makefile); install it only if missing
if ! command -v uv >/dev/null; then
  python3 -m pip install --quiet uv
fi

# Sync only if a file that decides what gets installed changed since the last success.
# The hash file lives inside .venv (gitignored), so it disappears with the packages.
hashes=.venv/.session-start.sha256
if ! sha256sum --check --status "$hashes" 2>/dev/null; then
  rm -f "$hashes"

  uv sync --all-extras

  sha256sum .claude/hooks/session-start.sh pyproject.toml uv.lock uv.toml > "$hashes" || rm -f "$hashes"
fi

# Put the project venv on PATH for the session, so `ruff` / `pytest` work directly
if [ -n "${CLAUDE_ENV_FILE:-}" ]; then
  echo "export VIRTUAL_ENV=\"$PWD/.venv\"" >> "$CLAUDE_ENV_FILE"
  echo "export PATH=\"$PWD/.venv/bin:\$PATH\"" >> "$CLAUDE_ENV_FILE"
fi
