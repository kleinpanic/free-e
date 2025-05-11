#!/usr/bin/env bash
set -euo pipefail

# Source filenames
SRC_SCRIPT="free.sh"
INST_NAME="free"
MANPAGE_SRC="free.1"
MANPAGE_NAME="free.1"

# Determine installation prefix
if command -v brew >/dev/null 2>&1; then
  PREFIX="$(brew --prefix)"
else
  PREFIX="/usr/local"
fi

BIN_DIR="$PREFIX/bin"
MAN_DIR="$PREFIX/share/man/man1"

# Ensure target dirs exist (use sudo if needed)
install_dir() {
  local dir=$1
  if [[ ! -d "$dir" ]]; then
    if [[ -w "$(dirname "$dir")" ]]; then
      mkdir -p "$dir"
    else
      sudo mkdir -p "$dir"
    fi
  fi
}

install_dir "$BIN_DIR"
install_dir "$MAN_DIR"

# Determine if sudo is needed for file operations
copy_with_perm() {
  local src=$1 dst=$2
  if [[ -w "$(dirname "$dst")" ]]; then
    cp "$src" "$dst"
    chmod 755 "$dst"
  else
    sudo cp "$src" "$dst"
    sudo chmod 755 "$dst"
  fi
}

echo "Installing executable → $BIN_DIR/$INST_NAME"
copy_with_perm "$SRC_SCRIPT" "$BIN_DIR/$INST_NAME"

echo "Installing manpage    → $MAN_DIR/$MANPAGE_NAME"
copy_with_perm "$MANPAGE_SRC" "$MAN_DIR/$MANPAGE_NAME"

echo
echo "✅ Installation complete!"
echo "  • Executable: $BIN_DIR/$INST_NAME"
echo "  • Manpage:   $MAN_DIR/$MANPAGE_NAME"
echo
echo "You can now run:"
echo "  $INST_NAME [options]"
echo "and view the manual with:"
echo "  man $INST_NAME"

