#!/usr/bin/env bash
set -eu

warn() {
  printf "\e[1;33m%s\e[m\n" "$1" >&2
}

printf "\e[1;36mSource zshenv configuration file\e[m\n"
set +u
. "$HOME/.config/zsh/.zshenv"
set -u

printf "\e[1;36mMake directories\e[m\n"
mkdir -p "$HOME/.local/state/zsh" "$HOME/.cache/zsh"
mkdir -p "$HOME/.ssh/control" "$HOME/.ssh/config.d"
chmod 700 "$HOME/.ssh/control" "$HOME/.ssh/config.d"

printf "\e[1;36mInstall mise\e[m\n"
command -v mise >/dev/null 2>&1 || curl -fsSL https://mise.run | sh
MISE="$(command -v mise || echo "$HOME/.local/bin/mise")"
"$MISE" self-update -y ||
  warn "mise self-update failed (not a standalone install?). Update it with your package manager."

printf "\e[1;36mSwitch dotfiles remote to SSH for push\e[m\n"
SOURCE_DIR="${CHEZMOI_SOURCE_DIR:-$HOME/.local/share/chezmoi}"
if [ -d "$SOURCE_DIR/.git" ]; then
  ORIGIN_URL="$(git -C "$SOURCE_DIR" remote get-url origin 2>/dev/null || true)"
  case "$ORIGIN_URL" in
    https://*github.com/*)
      git -C "$SOURCE_DIR" remote set-url origin \
        ssh://git@github.com/kuhaku-space/dotfiles.git
      ;;
  esac
fi
