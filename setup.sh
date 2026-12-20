#!/usr/bin/env bash
# setup.sh - install the `zotes` CLI and prepare the Next.js app.
# Idempotent: safe to re-run from anywhere.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
log() { printf '\033[1;34m[setup]\033[0m %s\n' "$1"; }

# Make ~/.local/bin and the current nvm node/npm visible even from a bare shell.
if [ -f "$HOME/.local/bin/env" ]; then
  # shellcheck disable=SC1091
  . "$HOME/.local/bin/env"
fi
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac
# Prefer the Node major requested by .nvmrc when it is installed via nvm.
if [ -f "$ROOT/.nvmrc" ] && [ -d "$HOME/.nvm/versions/node" ]; then
  want_major="$(sed 's/^v//' "$ROOT/.nvmrc" | cut -d. -f1)"
  for d in "$HOME"/.nvm/versions/node/v${want_major}.*; do
    if [ -d "$d/bin" ]; then
      export PATH="$d/bin:$PATH"
      break
    fi
  done
fi
if ! command -v node >/dev/null 2>&1 && [ -d "$HOME/.nvm/versions/node" ]; then
  node_bin="$(ls -1d "$HOME"/.nvm/versions/node/*/bin 2>/dev/null | sort -V | tail -1 || true)"
  if [ -n "${node_bin:-}" ] && [ -d "$node_bin" ]; then
    export PATH="$node_bin:$PATH"
  fi
fi

if ! command -v node >/dev/null 2>&1; then
  echo "!! Node.js >= 20 is required (https://nodejs.org/)" >&2
  exit 1
fi
if ! command -v npm >/dev/null 2>&1; then
  echo "!! npm is required (it ships with Node.js)" >&2
  exit 1
fi

# Install the CLI: a symlink from ~/.local/bin, which is on PATH in most shells.
[ -x "$ROOT/bin/zotes" ] || chmod +x "$ROOT/bin/zotes"
mkdir -p "$HOME/.local/bin"
ln -sfn "$ROOT/bin/zotes" "$HOME/.local/bin/zotes"

# Make future shells see ~/.local/bin (only if no rc file already does).
rc_done=0
for rc in "$HOME/.zshrc" "$HOME/.zprofile" "$HOME/.profile" "$HOME/.bashrc"; do
  if [ -f "$rc" ] && grep -qs '\.local/bin' "$rc"; then rc_done=1; break; fi
done
if [ "$rc_done" -eq 0 ]; then
  rc="$HOME/.zshrc"; [ -f "$rc" ] || rc="$HOME/.profile"
  printf '\n# zotes CLI (added by zotes/setup.sh)\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$rc"
  log "added ~/.local/bin to PATH via $rc (new shells)"
fi

mkdir -p "$ROOT/logs"

log "installing web dependencies (npm ci)..."
(cd "$ROOT" && npm ci && npm run db:generate)

log "zotes installed at ~/.local/bin/zotes -> $ROOT/bin/zotes"
log "commands: zotes start | zotes dev | zotes prod | zotes mode | zotes status | zotes stop | zotes restart | zotes logs"
log "boot service: zotes enable | zotes disable  (off by default)"
log "the site is built automatically on first start (or on zotes prod) if needed"
