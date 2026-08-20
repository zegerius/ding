#!/usr/bin/env bash
#
# Symlinks bin/ding into ~/.local/bin. The sounds stay in this repo -- ding
# follows the symlink back here to find them, so `git pull` is all it takes
# to pick up new ones.

set -euo pipefail

REPO=$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)
BIN_DIR=${DING_BIN_DIR:-$HOME/.local/bin}
TARGET="$BIN_DIR/ding"

mkdir -p "$BIN_DIR"

if [ -e "$TARGET" ] && [ ! -L "$TARGET" ]; then
  echo "install: $TARGET exists and is not a symlink; not touching it." >&2
  exit 1
fi

ln -sfn "$REPO/bin/ding" "$TARGET"
echo "Linked $TARGET -> $REPO/bin/ding"

case ":$PATH:" in
  *":$BIN_DIR:"*) echo "Run 'ding --list' to see the sounds." ;;
  *) echo
     echo "$BIN_DIR is not on your PATH. Add this to your shell profile:"
     echo "  export PATH=\"\$PATH:$BIN_DIR\"" ;;
esac
