#!/usr/bin/env bash
# chezmoi autoCommit のメッセージテンプレートを一時リポジトリで検証する。
# targetRelPath と .chezmoi.status は commit 時にしか定義されないため、
# execute-template ではなく実際に add / forget して commit message を比較する。
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

src="$tmp/src"
home="$tmp/home"
mkdir -p "$tmp/cfg" "$src" "$home/.config/mise" "$home/.config/zsh" "$home/.local/bin"
cp "$root/.commit-message.tmpl" "$src/"
cat >"$tmp/cfg/chezmoi.toml" <<EOF
sourceDir = "$src"
destDir = "$home"

[git]
    autoCommit = true
    commitMessageTemplateFile = ".commit-message.tmpl"
EOF

# 利用者の global 設定（署名、hooksPath、global ignore）に影響されないようにする。
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=check GIT_AUTHOR_EMAIL=check@example.invalid
export GIT_COMMITTER_NAME=check GIT_COMMITTER_EMAIL=check@example.invalid
git -c init.defaultBranch=main init -q "$src"
git -C "$src" add .commit-message.tmpl
git -C "$src" commit -qm init

cz() {
  chezmoi --config "$tmp/cfg/chezmoi.toml" \
    --persistent-state "$tmp/cfg/state.boltdb" "$@" >/dev/null
}

expect() {
  local actual
  actual="$(git -C "$src" log -1 --format=%B)"
  if [[ "$actual" != "$1" ]]; then
    printf 'unexpected commit message\n--- expected\n%s\n--- actual\n%s\n' \
      "$1" "$actual" >&2
    exit 1
  fi
}

echo a >"$home/.config/mise/config.toml"
cz add "$home/.config/mise/config.toml"
expect 'chore(mise): add config.toml'

echo b >>"$home/.config/mise/config.toml"
cz re-add "$home/.config/mise/config.toml"
expect 'chore(mise): update config.toml'

echo a >"$home/.config/zsh/.zshrc"
echo a >"$home/.config/zsh/.zshenv"
cz add "$home/.config/zsh/.zshrc" "$home/.config/zsh/.zshenv"
expect $'chore(zsh): update 2 files\n\n- add .config/zsh/.zshenv\n- add .config/zsh/.zshrc'

echo a >"$home/.local/bin/foo"
echo a >"$home/.zshenv"
cz add "$home/.local/bin/foo" "$home/.zshenv"
expect $'chore: update 2 files\n\n- add .local/bin/foo\n- add .zshenv'

chmod 600 "$home/.zshenv"
cz add --force "$home/.zshenv"
expect 'chore(zsh): change attributes of .zshenv'

cz forget --force "$home/.local/bin/foo"
expect 'chore(bin): remove foo'

echo 'commit message template: ok'
