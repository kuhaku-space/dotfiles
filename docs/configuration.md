# 設定ファイルの設計

設定値の意図、変更時の制約、関連する運用をまとめる。設定ファイル自身には値だけを置き、自動生成を示すマーカーなど機械的意味のあるコメントだけを残す。

## chezmoi

### `.chezmoi.toml.tmpl`

[`.chezmoi.toml.tmpl`](../.chezmoi.toml.tmpl) は、初期化時の実際のソース位置を `.chezmoi.sourceDir` から取得する。これにより既定の `~/.local/share/chezmoi` と ghq 配下のどちらで初期化しても、生成される `chezmoi.toml` が正しい場所を参照する。

Bitwarden の `unlock = true` により、秘密鍵テンプレートが Bitwarden を必要とするときだけ chezmoi が `bw unlock` を実行する。`command` は初回先行導入先の `~/.local/bin/bw` を絶対パスで指定する。導入スクリプトが子プロセスとして動いても親の chezmoi の PATH は更新されないため、初回の同じ `apply` 内でも確実に起動できるようにするためである。正しい鍵が既にある通常の `apply` では `.chezmoiignore` が秘密鍵を除外するため、アンロックも発生しない。

Git の autoCommit は、chezmoi がソースへ加えた変更を commit する。`main` は PR 必須なので autoPush は使わず、`add`、`chattr`、`edit`、`forget`、`re-add` の post hook で [dotfiles-pr](scripts.md#dotfiles-pr) を呼び、CI が通れば merge される PR を作る。変更は自動で公開されるため、秘密情報検査を pre-commit と CI の両方で実施する。

autoCommit のメッセージは [`.commit-message.tmpl`](../.commit-message.tmpl) で Conventional Commits 形式にする。chezmoi 既定の `Update .config/mise/mise.lock` 形式では、手で書く commit と履歴の書式が揃わないためである。type は変更の意図を判別できないので常に `chore` とし、scope は展開先のパスから決める（`.config/<name>/` と `.local/<name>/` は `<name>`、`.ssh/` は `ssh`、`.zshenv` は `zsh`）。1 ファイルなら `chore(mise): update mise.lock`、複数なら件数を subject に、各ファイルを本文に書く。scope が揃わない場合は省く。

テンプレートを設定ファイル内の `commitMessageTemplate` に直接書かず別ファイルにするのは、`.chezmoi.toml.tmpl` 自体が init 時に評価され、`{{` をすべてエスケープする必要があるためである。ソース直下の `.` で始まるファイルは chezmoi が展開しないので、`.chezmoiignore` への追加は不要である。CI の template 検査はこのファイルを通常の render から除外し、[check-commit-message.sh](scripts.md#scriptscheck-commit-messagesh) で検証する。`.chezmoi.toml.tmpl` を変更した後は、各マシンで `chezmoi init` を実行して `chezmoi.toml` を再生成する。

### `.chezmoiignore`

[`.chezmoiignore`](../.chezmoiignore) は README、`AGENTS.md`、文書、補助スクリプトを `$HOME` へ展開しない。インストーラがソース内の `bin/` に一時的な chezmoi を置いた場合も、mise 管理版と競合しないよう除外する。

CI は Bitwarden 認証を利用できないため秘密鍵と公開鍵を除外する。通常環境では [needs-bitwarden.sh](../scripts/needs-bitwarden.sh) を呼び、ローカル鍵が期待する公開鍵と一致するときだけ秘密鍵を除外する。判定をテンプレート内の `ssh-keygen` 呼び出しではなくスクリプトへ委譲する理由は、破損・空・別形式の鍵による非ゼロ終了でテンプレート評価全体が停止するのを防ぐためである。終了コードはシェルで `fetch` または `keep` の文字列へ変換して受け取る。

### `.gitignore`

[`.gitignore`](../.gitignore) は、chezmoiインストーラが`-b`なしでソース直下に作る`/bin/`だけを除外する。先頭のslashは必須であり、`bin/`にすると任意階層へ一致し、`dot_local/bin/`内の配布コマンドまでGitから漏れる。chezmoi側も同じ一時ディレクトリを除外する。

## Git と jj

### Git

[Git設定](../dot_config/git/config) は SSH 鍵で commit と tag を常時署名する。`allowedSignersFile` を指定することで `git log --show-signature` と `git verify-commit` が自分の署名を principal に結び付けて検証できる。許可署名者テンプレートはリポジトリの公開鍵を唯一の出典とするため、鍵のローテーションでは [公開鍵](../private_dot_ssh/id_ed25519.pub) だけを差し替える。

`core.editor` は設定せず、zsh 環境の `$VISUAL` と `$EDITOR` に委ねる。VS Code のない SSH 接続先でも commit できるようにするためである。

主な動作設定は次のとおり。

- `rerere` は過去の conflict 解決を記録して再利用する。
- push は現在の branch を既定にし、初回から upstream を自動設定する。
- fetch 時は消えた branch と tag を prune する。pull は fast-forward のみに限定する。
- マシン固有または非公開の名前・メールアドレスなどは、存在しなくてもエラーにならない `~/.config/git/config.local` に置く。

[グローバルignore](../dot_config/git/ignore) は Claude Code のローカル設定、`mise.local.toml`、プロジェクトで自動生成される未追跡の `mise.lock` を除外する。mise の lockfile 生成自体はバージョン固定と checksum 検証に必要なので止めない。既に追跡されている lockfile には影響しないので、この dotfiles のソース `dot_config/mise/mise.lock` も除外されない。

### jj

[jj設定](../dot_config/jj/config.toml) は Git 設定を継承しないため、ユーザー名とメールアドレスを別に持つ。引数なしの `jj` は `log` を実行する。自身の commit は Git と同じ公開鍵で SSH 署名し、検証にも同じ allowed signers を使う。

## mise

[mise設定](../dot_config/mise/config.toml) の `[tools]` は `latest` ではなく正確なバージョンで固定する。`latest` は `mise upgrade` を実行した時点の最新版を入れるので、公開直後に改ざんされたリリースもそのまま取り込みうる。固定しておけば、新しいバージョンは設定の差分として現れ、CI を通してから取り込める。この差分は [Renovate](#renovate) が PR として作る。`pin = true` により `mise use -g <tool>` も解決したバージョンを書き込み、`minimum_release_age = "7d"` により、その解決は公開から 7 日以上経ったリリースに限られる。

`lockfile = true` とし、各バージョンの URL、checksum、provenance を `mise.lock` に記録する。固定したバージョンだけでは同じバージョン名で差し替えられた配布物を検出できないためである。ソースでは chezmoi の `private_` 属性を付けず、`config.toml` の隣に `mise.lock` という通常の名前で置く。lockfile は秘密情報を含まず、外部ツールが mise の lockfile として認識できる名前である必要があるためである。mise は lockfile を新規作成するときだけ 0600 で書き、既存の lockfile は権限を保って更新する。apply 後の 0644 が保たれるので通常は問題ないが、0600 のまま `chezmoi re-add` するとソース名が `private_mise.lock` に戻る。その場合は CI の lockfile 検査が失敗する。lock の作成・更新には `mise lock --global` を使う。

`self_update.auto = true` により、mise は `self_update.check_duration`（既定 7d）ごとに自身の新しいバージョンを確認して自動で更新する。`update` 関数を実行しないマシンでも mise 本体が古いまま残らないようにするためである。

`postinstall` hook は、ツールの導入・更新直後に `refresh-zsh-completions` を呼ぶ。これがないと、補完の更新は chezmoi の onchange スクリプトが変化した場合に限られ、`mise upgrade` 後も古い補完が残る。補完はCarapaceへ集約し、未対応の `bw` と `mise` だけ各CLIの生成機能を使う。起動ごとの subprocess を避けるため、Carapaceのzsh登録コードもこの hook で生成する。

Claude Code は aqua backend ではなく GitHub Releases から取得する。mise 2026.8.4 では aqua registry の backend type override が反映されず、空 URL によってインストールと lockfile が壊れたためである。アーカイブ内の実行ファイル名は `claude-code` ではなく `claude` なので明示する。aqua 側の問題が解消した場合は `[tool_alias]` を外してレジストリの定義へ戻せる。

Bitwarden は公式ネイティブバイナリを使い、初回に先行導入するものと同じ成果物を mise で継続管理する。2026.11.0 で商用版 zip が `bw-<os>-*` から `bw-bit-<os>-*` に改名され、aqua registry の定義が旧名のままでインストールに失敗したため、GitHub Releases から取得する。`bitwarden/clients` は Web やデスクトップ版も同じ repository でリリースするので、`version_prefix = "cli-v"` で CLI のタグだけに絞る。`asset_pattern` を指定すると OS と arch の自動判定が無効になり全 platform が同じ zip を指すため、asset は自動判定に任せる。自動判定は `bw-bit-*` を選ぶ（lockfile の URL で確認できる）。ShellCheck と actionlint は CI と同じ検査をローカルでも実行するために含める。

Rust、Node.js、Typst は意図的にグローバル設定へ含めない。

- Rust は rustup とプロジェクトの `rust-toolchain.toml` に任せる。mise の core Rust は既存 rustup を検出すると symlink と `RUSTUP_TOOLCHAIN` でプロジェクト指定へ干渉し、lockfile に URL や checksum も残らない。
- Node.js は dotfiles 自体の依存ではなく、Bitwarden と Claude Code もネイティブバイナリなので不要である。
- Typst はプロジェクトごとにバージョンを決める。インストール済みならグローバル設定になくても補完生成が検出するため、補完だけを理由に追加しない。

OS パッケージとログインシェルも `[bootstrap.packages]` と `[bootstrap.user]` に宣言し、chezmoi の apply スクリプトから `mise bootstrap` で適用する。dotfiles の配置と Bitwarden 連携は chezmoi に残す。適用方法は [scripts.md](scripts.md#run_onchange_after_12-mise-bootstrapshtmpl) を参照する。

`mise.lock` の `@generated` 行は生成物を示すため残し、内容は手編集しない。

## zsh

### 起動ファイルと環境変数

[ホーム直下のstub](../dot_zshenv) は `ZDOTDIR=$HOME/.config/zsh` を設定し、本体の `.zshenv` を明示的に読む。zsh は起動時に読むファイルを先に決めるため、stub 内で `ZDOTDIR` を変えただけでは新しい場所の `.zshenv` を自動では読まない。`.zprofile`、`.zshrc`、`.zlogin` は `ZDOTDIR` 決定後に探索されるので転送不要である。全ユーザーへ影響し、sudo と conffile conflict を伴う `/etc/zsh/zshenv` は使わない。

[環境設定](../dot_config/zsh/dot_zshenv) は XDG path、履歴、Rust、zeno、fzf、Node.js、Claude Code、補完 path を設定する。

- `LANG` が未設定の最小環境だけ `C.UTF-8` にする。`ja_JP.UTF-8` は生成済みとは限らない。
- `openssl-sys` 用の環境変数は `libssl.so` と header が実在するときだけ設定する。固定した x86_64 path を渡すと pkg-config が使われず他アーキテクチャでリンクに失敗する。include path は `openssl/` の親を指す。
- zsh では `typeset -U` で PATH と fpath の重複を除き、静的補完を compinit より前に登録する。WSL が追加する Windows 側のディレクトリ（`/mnt/[a-z]/*`）は PATH から外す。理由は [zsh の起動時間](zsh-startup.md#windows-側の-path) を参照する。bootstrap から bash で source される場合は zsh 専用構文を避ける。
- editor は PATH 確定後に選び、nvim があれば `$EDITOR=nvim`、VS Code があれば `$VISUAL='code --wait'` とする（Windows 側の PATH を外すため、`code` は VS Code 統合ターミナルの remote-cli だけが該当する）。Git はこの一箇所へ委ねる。

### 対話設定

`update` は次の順で実行する。

1. 最初に `chezmoi update` で pull と apply を済ませ、リポジトリで固定されたバージョンを取り込む。失敗した場合は以降の手順を実行せずに中断する。mise がある場合は `DOTFILES_SKIP_MISE_INSTALL=1` を渡し、apply 時の [ツール導入](scripts.md#run_onchange_after_12-mise-bootstrapshtmpl) を省く。新しいバージョンのツールを、手順 3 で mise 自体を更新してから導入するためである。
2. aptを更新する。
3. `mise self-update` の後、`mise install -C "$HOME"` で lockfile のバージョンを導入して `mise prune` する。`mise upgrade` は使わない。バージョンは固定されているので何も上がらず、上げる場合は設定と lockfile の変更として commit する必要があるためである。手順 1 で install を省いているため、self-update が失敗しても install は実行する。実行ディレクトリのプロジェクト設定のツールまで導入しないため `-C` が必要である。
4. `sheldon lock --update` で固定されたpluginを更新する。
5. StarshipとAtuinのinit cacheだけを削除する。zcompdumpは補完関数の対応表であり、ツールのversion更新だけでは古くならない。補完ファイルの増減時は補完生成側が削除する。

`clip` はWaylandでは`wl-copy`、X11では`xclip`、表示サーバーがなければOSC 52を選ぶ。SSH越しでもOSC 52対応端末なら手元のclipboardへ送れる。

`precmd` hookは、ペーストした入力をプログラムが読み切らずに終了した場合に、ttyへ残った文字が次のコマンドとして実行されるのを防ぐ。ペーストの残りは遅れて届くため、入力が0.1秒途切れるまで読み捨てる。既に先行入力された文字も一緒に破棄されるが、入力がなければ即座に戻るため通常のpromptは遅延させない。

miseをactivateした親プロセスからVS CodeなどがPATH先頭にhelperを挿入する場合があるため、activate後にmise管理ツールを先頭へ戻し、miseのsnapshotも更新する。

SSH agent初期化はprompt後へ遅延する。`ssh-add -l` の終了コード0は鍵あり、1は既存agentに鍵なし、その他はagent接続不可として扱う。既存のdesktop agentがあればそこへ追加し、なければkeychainを使う。遅延処理中のpassphrase promptはZLEと競合するためstdinを閉じ、後のSSH接続時に`AddKeysToAgent`へ任せる。keychainがない環境では静かに終了する。

履歴は重複削除、先頭spaceの除外、空白圧縮、実行時刻・所要時間、逐次追記を有効にする。標準履歴はAtuinのロールバック元として維持し、`Ctrl-R`の検索だけをAtuinへ移譲する。上矢印は標準動作を維持し、Atuin AIのbindingも無効にする。pluginが提供するwidgetは遅延ロードされるため、対応する`bindkey`も同じく遅延する。

起動時間に関する全体設計は [zsh-startup.md](zsh-startup.md) を参照する。

## Sheldon

[plugins.toml](../dot_config/sheldon/plugins.toml) の順序には次の制約がある。

1. `zsh-defer` を最初に同期ロードする。
2. `zsh-completions` はfpathを広げるためcompinitより前に同期ロードする。
3. fpath確定後にcompinitを遅延実行し、直後に生成済みのCarapace登録コードを読む。
4. 補完を必要としない残りのpluginを遅延ロードする。

inline pluginには通常のdefer templateが適用されないため、自身で`zsh-defer`を呼ぶ。compinitのdumpは変更時だけzcompileする。各処理を遅延・cache・静的生成のどれにするかは [zsh-startup.md](zsh-startup.md) を参照する。

## Atuin

[Atuin設定](../dot_config/atuin/config.toml) はAtuin Cloud（`https://api.atuin.sh`）へ履歴を同期する。履歴は端末側で暗号化してから送るため、鍵を持たないサーバーは中身を読めない。update checkはmiseがバージョンを固定するので無効にする。検索はGit repository全体を対象にできるworkspace filterとfuzzy matchingを既定にし、組み込みのsecret filterを有効にする。

同期する以上、機密を含むコマンドは記録の時点で落とす。`history_filter`は組み込みのsecret filterが拾わない範囲を補う。

| パターン | 落とすもの |
| --- | --- |
| `^\s*bw\b` | Bitwarden CLI。session tokenやmaster passwordが引数に乗る |
| `^\s*atuin\s+(login\|register\|key)\b` | Atuin自身の認証情報と暗号鍵 |
| `(?i)(password\|passwd\|secret\|token\|api[-_]?key)\s*=` | 環境変数やオプションでの値の直接指定 |
| `(?i)authorization:\s*\S` | `curl -H "Authorization: Bearer ..."` 形式のtoken |

正規表現はunanchoredなので、`^`を付けないものはコマンド中のどこに現れても一致する。`grep password= .`のような無害なコマンドも巻き添えで落ちるが、cloudへ送る以上は記録しない側に倒す。機密を扱うworking directoryは現状ないため`cwd_filter`は設定しない。必要になった時点で追加する。

暗号鍵`~/.local/share/atuin/key`はBitwardenのLogin item 1件のnotes欄に、usernameとpasswordと一緒に保存する。鍵はサーバーに渡らないので、失うとサーバー側の履歴を復号できなくなる。新しい端末では [run_after_50-atuin-login.sh](../run_after_50-atuin-login.sh) がこのitemから取り出して`atuin login`し、既存の履歴に合流する。

SSH鍵と違いchezmoiのtemplateでは展開しない。鍵だけを置いてもログインにはpasswordが要り、ログインまで自動化するならtemplateを経由する必要がないためである。秘密は環境変数`ATUIN_PASSWORD`と`ATUIN_ENCRYPTION_KEY`で渡し、引数やレンダリング済みスクリプトには載せない。

## SSH

[SSH client設定](../private_dot_ssh/private_config) は公開できないhost定義を`~/.ssh/config.d/*.conf`から先に読む。OpenSSHは最初に見つけた値を採用するため、`Include`は先頭に置く。

GitHubでは管理対象の鍵だけを使い、不要な鍵を順に試すことによる`Too many authentication failures`を防ぐ。全hostでagentへの鍵登録、connection共有、keepaliveを有効にする。ControlPathはNFS上でsocketを作れないため、利用可能なら`/run/user/$UID`を優先し、それ以外は`~/.ssh/control`へ置く。known_hostsはローカルの書き込み先とリポジトリ配布分の両方を読む。

[秘密鍵template](../private_dot_ssh/private_id_ed25519.tmpl) は認証とGit署名を兼ねるSSH Key itemを一意なBitwarden item IDで取得する。[allowed signers template](../dot_config/git/allowed_signers.tmpl) は同じ公開鍵を埋め込む。

[known hosts](../private_dot_ssh/private_known_hosts.chezmoi) はGitHub APIの`ssh_keys`と一致する公開情報で、初回push時のTOFU確認を省く。更新時は次を使う。

```sh
curl -fsS https://api.github.com/meta | jq -r .ssh_keys[]
```

記録していたfingerprintは次のとおり。

| 種類 | SHA-256 |
| --- | --- |
| ECDSA | `SHA256:p2QAMXNIC1TJYWeIOttrVc98/R1BUFWu3/LiyKgUfQM` |
| ED25519 | `SHA256:+DiY3wvvV6TuJJhbpZisF/zLDA0zPMSvHdkr4UvCOqU` |
| RSA | `SHA256:uNiVztksCsDhcc0u9e8BujQXVUpKZIDTMczCvj3tD2s` |

SSH鍵の導入・更新手順は [ssh-keys-bitwarden.md](ssh-keys-bitwarden.md) を参照する。

## Zellij

[Zellij設定](../dot_config/zellij/config.kdl) は既定keybindを無効化し、modeごとのkeybindとbuilt-in plugin aliasを明示する。background pluginはなく、web clientのfontは`monospace`である。

以前のファイル末尾にはZellijが生成した無効な設定例が含まれていた。これらはこのリポジトリで選択した値ではなく、Zellijの既定値を使う候補であった。対象はUI簡略化、theme、初期mode／shell／cwd／layout、layout・theme directory、mouseとpane frame、session共有・終了・serialization、scrollback、clipboard、editor、自動layout、Kitty keyboard、web server／sharing／TLS、stack resize、startup tips、release notes、advanced mouse action、web server address／port、復元command hookである。変更するときは現在利用するZellij versionの設定仕様を確認し、必要な値だけを有効なKDLとして追加する。

## Renovate

[Renovate設定](../.github/renovate.json) は Mend が提供する GitHub App で動かし、mise の `[tools]` と GitHub Actions の更新 PR を作る。Dependabot は mise に対応しないため使わない。各マシンで `mise upgrade` した lockfile を push する方式は、更新が CI を通らず、マシン間で lockfile の commit が競合したため廃止した。

- `minimumReleaseAge` を 7 日とし、公開直後のリリースは取り込まない。改ざんされたリリースが発覚して取り下げられるまでの猶予を取るためである。`internalChecksFilter = "strict"` により、期間を満たすまでは PR 自体を作らない。
- mise のツールは 1 つの PR にまとめる。Renovate は PR の中で `mise lock` を実行し、`mise.lock` の URL と checksum も更新する。
- major 以外の更新は CI が通れば自動で merge する。major は設定の互換性を確認するため手で merge する。Renovate の PR は 1 commit なので squash で merge し、PR title をそのまま commit message にする。
- `claude` と `bitwarden` は `[tool_alias]` で GitHub Releases を指すので、取得元を同じ repository の Releases に上書きする。`bitwarden/clients` は Web やデスクトップ版のタグも持つため、`cli-v` で始まるタグだけからバージョンを取り出す。
- GitHub Actions は `helpers:pinGitHubActionDigests` で commit SHA に固定する。タグは付け替えられるためである。
- `[bootstrap.packages]` の apt パッケージと Sheldon のプラグインは対象外で、`update` 関数が更新する。

## main の保護

[ruleset](../.github/rulesets/main.json) で `main` への直接 push、force push、削除を禁止し、PR と CI の `Validate dotfiles`、`Bootstrap on clean Ubuntu` の成功を必須にする。新しいマシンの `chezmoi init --apply` も既存マシンの `chezmoi update` も `main` をそのまま展開するので、壊れた変更が全マシンへ広がる前に CI で止めるためである。

- 管理者も bypass しない。bypass を許すと自分の push が素通りし、保護の意味がなくなる。
- 承認は 0 件とする。1 人で管理しており、自分の PR は承認できないためである。
- `strict_required_status_checks_policy` は無効にし、PR の branch が最新の `main` を含むことは求めない。複数の PR が並ぶたびに作り直しが必要になるためである。
- merge は merge commit と squash に限る。使い分けは [dotfiles-pr](scripts.md#dotfiles-pr) を参照する。rebase merge は GitHub が commit を作り直して SSH 署名が外れるため無効にする。そのため直線的な履歴は求めない。merge commit の title は PR title にし、Conventional Commits の形式を保つ。リポジトリ設定でも同じ merge 方法に絞り、auto-merge と merge 後の branch 削除を有効にする。

ruleset とリポジトリ設定は GitHub 上にあり、push では反映されない。`.github/rulesets/main.json` を変更したら次で適用する。

```sh
id="$(gh api repos/{owner}/{repo}/rulesets --jq '.[] | select(.name == "main") | .id')"
gh api -X PUT "repos/{owner}/{repo}/rulesets/$id" --input .github/rulesets/main.json
gh api -X PATCH repos/{owner}/{repo} -F allow_auto_merge=true -F delete_branch_on_merge=true \
  -F allow_merge_commit=true -F allow_squash_merge=true -F allow_rebase_merge=false \
  -f merge_commit_title=PR_TITLE -f merge_commit_message=PR_BODY
```

## GitHub Actions

[CI/CD workflow](../.github/workflows/ci-cd.yml) は`validate`と`bootstrap`の2 jobを持つ。

`validate`は履歴全体のsecret scanに必要なためfull historyをcheckoutする。runnerから認証なしでGitHub APIを使うと403になる場合があるため、actionlintのrelease assetは`GH_TOKEN`を設定した`gh`で取得する。拡張子を持たない`dot_local/bin/`もShellCheck対象へ明示的に含め、chezmoiのshell templateはrender後にも`bash -n`を実行する。zsh設定とSheldonのinline codeはzsh構文として検査する。

chezmoi template検査では、Bitwarden認証を要求する秘密鍵templateと、commit時にしか評価できないcommit message templateを通常renderから除外する。後者は[check-commit-message.sh](scripts.md#scriptscheck-commit-messagesh)で実際のcommitを作って検証する。一方、CI分岐が秘密鍵を除外すること、破損・空・別の鍵でも`.chezmoiignore`評価が停止しないこと、Bitwardenのx86_64／arm64取得情報がlockfileに残っていることを個別に検証する。TOML検査は拡張子が`.toml`でないmise lockfileも含め、生成した`bitwarden.command`が各環境の`~/.local/bin/bw`の絶対パスであることも検査する。allowed signersは3 fieldが存在し公開鍵として解釈できることまで確認する。

`bootstrap`はREADMEのone-linerと同じ`chezmoi init --apply`経路を素のUbuntu containerで実行する。read-only mountを直接使うとremoteを書き換えられず、runner所有のcopyはGitのdubious ownership判定を受けるため、`/root/dotfiles`へcopyして所有者を揃える。展開ファイル、CIでの鍵除外、`bin/`除外、login shell、SSH remote、hook、対話zsh、補完、Starship cacheを検査し、CIで導入するsubsetについて実際のversionが配布lockfileと一致することも確認する。
