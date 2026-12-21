# dotfiles

[chezmoi](https://www.chezmoi.io/) で管理している、Linux 向けの dotfiles。主な検証環境は WSL2 (Ubuntu) と実機の Ubuntu。

chezmoi のソース命名規則（`dot_config/` → `~/.config/`、`dot_zshrc` → `.zshrc` など）でファイルを保存し、`chezmoi apply` で `$HOME` に展開する。

apt 以外のディストリビューションでも利用できるが、パッケージ導入は自動化していない。必要なパッケージは [mise設定](dot_config/mise/config.toml) の `[bootstrap.packages]` にある。実機 Linux 固有の注意点は [docs/bare-metal-linux.md](docs/bare-metal-linux.md) を参照する。

## セットアップ

新しいマシンでは、次のコマンドで chezmoi の導入、リポジトリの取得、設定の展開、セットアップを行う。

```sh
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply https://github.com/kuhaku-space/dotfiles.git
```

SSH 鍵が必要な場合は、途中で Bitwarden へのログインとアンロックを求められる。事前準備と鍵の扱いは [SSH 鍵（Bitwarden 連携）](docs/ssh-keys-bitwarden.md) を参照する。

すでに別の場所へ clone したリポジトリをソースにする場合:

```sh
chezmoi init --source <path> --apply
```

セットアップスクリプトの実行順や処理内容は [スクリプトの役割と設計](docs/scripts.md) にまとめている。

## 日常の操作

基本は `$HOME` 側のファイルを編集し、ソースへ取り込んでから反映する。

```sh
$EDITOR ~/.config/zsh/.zshrc
chezmoi re-add ~/.config/zsh/.zshrc
chezmoi diff
chezmoi apply
chezmoi update                       # pull + apply
```

`README.md` と `docs/` は `$HOME` へ展開されないため、リポジトリ上で直接編集する。

同期状態は `chezmoi status`（`$HOME` との差分）と `chezmoi git -- status -sb`（未 commit・未 merge）で確認する。

Git を直接操作する場合は、変更ごとに branch を切る:

```sh
chezmoi git -- fetch origin main
chezmoi git -- switch -c feat/example origin/main
chezmoi git -- add .
chezmoi git -- commit -m "..."
dotfiles-pr                          # branch を push して PR を作り、CI 通過後に自動 merge
chezmoi git -- switch main
```

`main` は保護しており、直接 push できない。chezmoi の autoCommit は `main` に commit し、post hook の `dotfiles-pr` がマシンごとの branch から PR を作る。この PR は merge commit で merge されるので、手元の commit がそのまま `main` に入り、次の `chezmoi update` で `origin/main` に揃う。手で切った branch は PR を作ったら `main` へ戻る。autoCommit と `chezmoi update` は checkout 中の branch を使うためである。秘密情報を検出すると pre-commit hook が commit を止めるため、誤検知でも `--no-verify` で回避せず検出パターンを修正する。検査方法は [Secrets and signing](docs/commands.md#secrets-and-signing) を参照する。

## ツールの更新

普段は `.zshrc` の `update` 関数で dotfiles、apt、mise、Sheldon をまとめて更新できる。mise で管理するツールのバージョンはリポジトリで固定しており、[Renovate](docs/configuration.md#renovate) の PR で上がる。`update` はそのバージョンを導入するだけである。

開発ツールは mise で管理している。導入しているツールの一覧と役割、apt パッケージと zsh プラグインの内訳、ツールを増減する手順は [使用しているツール](docs/tools.md) にまとめている。mise のバージョン固定と zsh 補完生成の仕組みは [設定ファイルの設計](docs/configuration.md#mise) と [スクリプトの役割と設計](docs/scripts.md#refresh-zsh-completions) を参照する。

## 構成

| パス | 内容 |
| --- | --- |
| [dot_config/zsh/](dot_config/zsh/) | zsh の環境・対話設定 |
| [dot_config/mise/](dot_config/mise/) | mise のツール設定と lockfile |
| [dot_config/sheldon/](dot_config/sheldon/) | zsh プラグイン設定 |
| [dot_config/git/](dot_config/git/) / [dot_config/jj/](dot_config/jj/) | Git と Jujutsu の設定 |
| [private_dot_ssh/](private_dot_ssh/) | SSH 鍵テンプレートとクライアント設定 |
| [dot_local/bin/](dot_local/bin/) | `~/.local/bin` へ展開するコマンド |
| `run_before_*` / `run_once_*` / `run_onchange_*` | `chezmoi apply` 時に実行するスクリプト |
| [scripts/](scripts/) | 手動実行・hook・CI 用の補助スクリプト |

## ドキュメント

設計や運用上の詳細は [ドキュメント索引](docs/INDEX.md) から選ぶ。変更後の検証コマンドは [docs/commands.md](docs/commands.md) にまとめている。

CI は GitHub Actions の [`ci-cd.yml`](.github/workflows/ci-cd.yml) で、構文・秘密情報・chezmoi テンプレートと、素の Ubuntu 上でのセットアップ経路を検証する。
