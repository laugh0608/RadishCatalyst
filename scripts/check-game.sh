#!/usr/bin/env bash
set -euo pipefail

script_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
repo_root="$(CDPATH= cd -- "${script_dir}/.." && pwd)"

if command -v python3 >/dev/null 2>&1; then
  exec python3 "${repo_root}/scripts/check-game.py" "${repo_root}" "$@"
fi

if command -v python >/dev/null 2>&1; then
  exec python "${repo_root}/scripts/check-game.py" "${repo_root}" "$@"
fi

echo "Python 3 is required to run formal game static checks." >&2
exit 1
