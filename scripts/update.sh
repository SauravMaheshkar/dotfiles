#!/usr/bin/env bash

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(dirname "$SCRIPT_DIR")"

failed=()

# Skips tools that aren't installed, and keeps going when one fails.
run() {
  if ! command -v "$1" &>/dev/null; then
    echo "==> $1 not installed, skipping"
    return
  fi

  echo "==> $*"
  "$@" || failed+=("$*")
}

# Skips other apps' containers, where macOS denies access or prompts for it.
clean_ds_store() {
  echo "==> removing .DS_Store files"
  find "$HOME" \
    \( -path "$HOME/Library/Containers" -o -path "$HOME/Library/Group Containers" \) -prune \
    -o -type f -name .DS_Store -exec rm -f {} + ||
    failed+=("remove .DS_Store files")
}

# hf only leaves ~/.agents alone when its skill isn't installed, so take the
# skill out for the update and put it back in Claude's directory afterwards.
update_hf() {
  rm -rf ~/.claude/skills/hf-cli
  run hf update
  run hf skills add --dest ~/.claude/skills
}

# ~/.claude/CLAUDE.md and settings.json are symlinks into claude/, so changes
# made on this machine show up here as git changes.
review_claude_config() {
  local dotfiles=(git -C "$DOTFILES_DIR" --no-pager)
  [[ -n "$("${dotfiles[@]}" status --porcelain -- claude)" ]] || return 0

  echo "==> Claude config changed"
  "${dotfiles[@]}" status --short -- claude
  "${dotfiles[@]}" diff HEAD -- claude

  local answer=""
  read -rp "Commit these changes to dotfiles? [y/N] " answer
  [[ "$answer" == [yY]* ]] || return 0

  "${dotfiles[@]}" add -- claude &&
    "${dotfiles[@]}" commit -m "chore: update claude config" -- claude ||
    failed+=("commit claude config")
}

main() {
  clean_ds_store

  run brew upgrade --yes
  run brew cleanup

  # installed with their own scripts, so brew doesn't know about them
  run uv self update
  run uv tool upgrade --all
  run rustup update
  run bun upgrade
  run claude update
  update_hf

  run uv cache prune
  run bun pm cache rm
  run npm cache clean --force
  run npm cache npx rm --force

  review_claude_config

  if [[ ${#failed[@]} -gt 0 ]]; then
    echo "Failed:"
    printf '  %s\n' "${failed[@]}"
    exit 1
  fi
  echo "Everything updated successfully!"
}

main "$@"
