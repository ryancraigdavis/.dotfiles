#!/usr/bin/env bash
# Symlink everything under home/ into $HOME, and copy seed/ files that don't exist yet.
# Anything already in the way is moved to ~/.dotfiles-backup/<timestamp>/.
#
#   ./link.sh            apply
#   ./link.sh --dry-run  show what would change
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$REPO/home"
SEED="$REPO/seed"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

# Directories linked as a whole, so new files created inside them land in the repo.
WHOLE_DIRS=(.config/nvim)

declare -A MODES=([apply]="" [--dry-run]=:)
MODE="${1:-apply}"
[ -v "MODES[$MODE]" ] || { echo "usage: ./link.sh [--dry-run]" >&2; exit 2; }
DRY="${MODES[$MODE]}"

whole_dirs() { printf '%s\n' "${WHOLE_DIRS[@]}"; }

files_in() { (cd "$1" && find . -type f | sed 's|^\./||' | sort); }

loose_files() { files_in "$SRC" | grep -v -F -f <(whole_dirs | sed 's|$|/|'); }

exists() { [ -e "$1" ] || [ -L "$1" ]; }

is_linked() { [ -L "$2" ] && [ "$(readlink "$2")" = "$1" ]; }

backup() {
  exists "$HOME/$1" || return 0
  echo "backup  ~/$1 -> $BACKUP/$1"
  $DRY mkdir -p "$(dirname "$BACKUP/$1")"
  $DRY mv "$HOME/$1" "$BACKUP/$1"
}

link() {
  is_linked "$SRC/$1" "$HOME/$1" && return 0
  backup "$1"
  echo "link    ~/$1"
  $DRY mkdir -p "$(dirname "$HOME/$1")"
  $DRY ln -s "$SRC/$1" "$HOME/$1"
}

seed() {
  exists "$HOME/$1" && return 0
  echo "seed    ~/$1"
  $DRY mkdir -p "$(dirname "$HOME/$1")"
  $DRY cp "$SEED/$1" "$HOME/$1"
}

each() { while IFS= read -r rel; do "$1" "$rel"; done; }

{ whole_dirs; loose_files; } | each link
files_in "$SEED" | each seed
echo "done"
