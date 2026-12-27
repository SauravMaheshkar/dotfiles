#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(dirname "$SCRIPT_DIR")"

run_stow() {
  # Claude and Zed write their own state next to these configs. Stow only links
  # files into directories that already exist, so that state stays out of this repo.
  mkdir -p ~/.config/zed ~/.claude

  stow -d "$DOTFILES_DIR/.config" -t ~/.config .
  stow -d "$DOTFILES_DIR/zsh" -t ~ .
  stow -d "$DOTFILES_DIR/claude" -t ~/.claude .

  echo "Dotfiles synced successfully!"
}

main() {
  run_stow
}

main "$@"
