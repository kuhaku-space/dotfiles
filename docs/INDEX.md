# Documentation index

読むべき文書が分からないときの入口。以下の対応表から必要な文書だけを選ぶ。

## Documents

| 文書 | 読むとき |
| --- | --- |
| [bare-metal-linux.md](bare-metal-linux.md) | WSL2 以外の Linux、別アーキテクチャ、管理端末、デスクトップ環境での制約や手作業を確認するとき |
| [configuration.md](configuration.md) | chezmoi、Git、jj、mise、zsh、Sheldon、SSH、Zellij の設定値と設計理由を変更するとき |
| [ssh-keys-bitwarden.md](ssh-keys-bitwarden.md) | SSH 鍵の Bitwarden 連携、初回取得、既存鍵の保護、SSH クライアント設定を変更するとき |
| [tools.md](tools.md) | 導入しているツール、apt パッケージ、zsh プラグインの一覧と役割、追加・削除の手順を確認するとき |
| [scripts.md](scripts.md) | chezmoi の実行スクリプト、補完生成、検証スクリプトの役割や実装理由を変更するとき |
| [zsh-startup.md](zsh-startup.md) | zsh の起動時間、遅延読み込み、キャッシュ、補完生成を変更するとき |
| [commands.md](commands.md) | 変更後に実行する検証コマンドを選ぶとき |

プロジェクト全体の概要、セットアップ、日常運用、ファイル構成は [README.md](../README.md) を参照する。

設計理由は独立した decision record にせず、対応する文書に置く。
