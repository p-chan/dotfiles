# Migrations

`git pull` だけでは既存のマシンに反映されない変更と、その反映の手順を記録します。

エントリは次の形式で末尾に追加します。

```md
### YYYY-MM-DD 変更の内容

対象: `desktop`（すべてのマシンが対象なら省略）

実行するコマンド（`dots up` など）と、手動の設定の上書きや再起動などの副作用
```

手順は、別のマシンで PR の文脈なしに実行できる形で書きます。エントリは書いた時点の記録として残し、あとから古くなってもそのままにします。

## エントリ

### 2026-11-02 Dock に ChatGPT と Claude を追加

対象: `desktop`

`mise run -C "$HOME" bootstrap-desktop` を実行する。Dock の項目を入れ直すので、手動で変えた Dock の並びは上書きされ、Dock は再起動する。言語や既定のブラウザなど、このタスクのほかの設定も再度適用される。

### 2026-11-03 codex-review スキルを追加

`agent-skills install codex-review` を実行する。

### 2026-11-03 p-chan/skills のスキルを追加し、重複する personal スキルを削除

`agent-skills install setup-node-version setup-oxc setup-pnpm setup-typescript dependencies github-actions setup-repo setup-skills setup-p-chan-skills` を実行する。personal-setup-node、personal-setup-oxc、personal-setup-pnpm、personal-setup-typescript、personal-installing-npm-packages は git pull で削除される。

### 2026-11-04 Icon Composer を追加

対象: `desktop`

`dots up` を実行する。

### 2026-11-04 Icon Composer の cask を削除

対象: `desktop`

Xcode に同梱の Icon Composer を使う。cask でインストール済みなら `brew uninstall --cask icon-composer` を実行する。

### 2026-11-08 OCI CLI を追加

`dots up` を実行する。

### 2026-11-10 markdown スキルを追加

`agent-skills install markdown` を実行する。

### 2026-11-21 Rust を追加

`mise install rust` を実行する。rustup が `~/.rustup` と `~/.cargo` に Rust のツールチェーンをインストールする。

### 2026-11-21 ランチャーを Raycast から Tinycast に変更

対象: `desktop`

`mise bootstrap` を実行して Tinycast をインストールし、`~/.config/tinycast/settings.json` をリンクする。すでに同じパスにファイルがあると衝突するので、その場合は削除してから実行する。そのあと [docs/apps/tinycast.md](docs/apps/tinycast.md) に沿って設定する。Raycast は `brew uninstall --cask raycast` でアンインストールする。

### 2026-11-21 p-chan/skills のスキルを更新

`agent-skills install changeset codex-review dependencies github-actions markdown playwright-cli-screenshot setup-node-version setup-oxc setup-p-chan-skills setup-pnpm setup-repo setup-skills setup-typescript` を実行する。

### 2026-11-21 mxm を追加

対象: `desktop`

`~/.config/mxm` がすでにあると衝突するので、中身を退避して削除してから `mise bootstrap` を実行し、`~/.config/mxm` をリンクする。そのあと `mise install github:p-chan/mxm` を実行すると、`postinstall` の `mxm service install` が mxm を常駐させる。初回だけ、表示された実行ファイルをシステム設定 → プライバシーとセキュリティ → 入力監視 と アクセシビリティ（ソフトウェアスクロール用）で許可する。

### 2026-11-21 Logi Options+ を削除

対象: `desktop`

mxm でマウスを設定するので、Logi Options+ を使わない。`sudo` がパスワードを聞くので、Claude Code の `!` ではなくターミナルで `brew uninstall --zap --cask logi-options+` を実行する。この cask は LogiPluginService と RightSight の起動設定を消さず、`/Library/Application Support/Logi` も残ることがあるので、続けて次を実行する。

```sh
launchctl bootout gui/$(id -u)/com.logitech.LogiRightSight.Agent
pkill -f LogiPluginService
sudo rm /Library/LaunchAgents/com.logitech.LogiRightSight.Agent.plist
sudo rm -rf /Applications/Utilities/LogiPluginService.app "/Library/Application Support/Logi"
sudo pkgutil --forget com.logi.installer.pluginservice.package
sudo pkgutil --forget com.logi.installer.pluginservice.media.package
```

### 2026-11-23 ios-simulator スキルを追加

`agent-skills install ios-simulator` を実行する。

### 2026-11-24 sheldon が依存する openssl@3 を追加

`dots up` を実行する。

### 2026-11-24 Helium を追加

対象: `desktop`

`dots up` を実行する。

### 2026-11-30 Dock に Helium を追加

対象: `desktop`

`mise run -C "$HOME" bootstrap-desktop` を実行する。Dock の項目を入れ直すので、手動で変えた Dock の並びは上書きされ、Dock は再起動する。言語や既定のブラウザなど、このタスクのほかの設定も再度適用される。

### 2026-12-01 メニューバーの時計に秒を表示

対象: `desktop`

`mise run -C "$HOME" bootstrap-desktop` を実行する。Dock の項目を入れ直すので、手動で変えた Dock の並びは上書きされ、Dock は再起動する。言語や既定のブラウザなど、このタスクのほかの設定も再度適用される。

### 2026-12-01 Zen Browser を追加

対象: `desktop`

`dots up` を実行する。

### 2026-12-01 Dock に Zen Browser を追加

対象: `desktop`

`mise run -C "$HOME" bootstrap-desktop` を実行する。Dock の項目を入れ直すので、手動で変えた Dock の並びは上書きされ、Dock は再起動する。言語や既定のブラウザなど、このタスクのほかの設定も再度適用される。

### 2026-12-01 既定のブラウザを Zen Browser に変更

対象: `desktop`

`defaultbrowser zen` を実行し、確認のダイアログで Zen を選ぶ。

### 2026-12-01 gitleaks を追加し、コミット前に秘密情報を確かめる

`mise install github:gitleaks/gitleaks` を実行する。Git のフックは git pull で有効になり、Git 2.54 以降ですべてのリポジトリの pre-commit で gitleaks が実行される。

### 2026-12-03 Rex の設定を管理

対象: `desktop`

`~/.config/rex` がすでにあると衝突するので、中身を退避して削除してから `mise bootstrap` を実行し、`~/.config/rex` をリンクする。`mise bootstrap macos defaults apply` を実行し、`mise run -C "$HOME" bootstrap-desktop` を実行する。Rex の設定画面で変えた外観やフォントなどの設定と、カスタムテーマは上書きされる。Rex を起動中なら、終了してから実行し、あとで起動し直す。bootstrap-desktop は Dock の項目を入れ直すので、手動で変えた Dock の並びは上書きされ、Dock は再起動する。言語や既定のブラウザなど、このタスクのほかの設定も再度適用される。

### 2026-12-04 setup-issue-templates スキルを追加し、personal-github の Issue のリファレンスを整理

`agent-skills install setup-issue-templates` を実行する。personal-github の `create-issue`、`clarify-issue`、fallback のテンプレートは git pull で削除される。

### 2026-12-04 Rex を Homebrew でインストール

対象: `desktop`

手動でインストールした `/Applications/Rex.app` を Homebrew の管理下に置くため、`brew install --cask --adopt rex-app` を実行する。アプリはそのまま使われ、設定は変わらない。

### 2026-12-05 グローバルホットキーを Ghostty から Rex に移す

対象: `desktop`

Rex は `init.lua` の変更を自動で読み込まないので、`rex config reload` を実行して Option + Space のホットキーを有効にする。`rex keymap` に `alt+space  client.visibility.toggle` が出れば反映されている。Ghostty を起動中なら、外したはずの Option + Space が古い設定のまま残るので、終了してから起動し直す。

### 2026-12-08 ClaudeMelt と CodexMelt を追加

対象: `desktop`

`~/.config/claudemelt` と `~/.config/codexmelt` がすでにあると衝突するので、中身を退避して削除してから `mise bootstrap` を実行し、2つのディレクトリをリンクする。そのあと `dots up` を実行して、2つのアプリをインストールする。手動でインストールしたアプリが `/Applications` にあるときは、先に削除しておく。アプリを起動中なら、設定の変更は自動で読み込まれる。

### 2026-12-08 CodexBar を削除

対象: `desktop`

CodexBar を終了してから `brew uninstall --cask codexbar` を実行する。ほかに `steipete/tap` を使っていなければ、`brew untap steipete/tap` も実行する。

### 2026-12-10 copilot-review スキルを追加

`agent-skills install copilot-review` を実行する。

### 2026-12-10 server プロファイルで Screen Sharing を有効にする

対象: `server`

`mise run -C "$HOME" bootstrap-server` を実行する。Screen Sharing が無効なら System Settings の Sharing が開くので、Screen Sharing を有効にする。電源の設定もあわせて再度確認され、ずれていれば管理者パスワードを求められる。

### 2026-12-11 tailscaled を LaunchDaemon として常時起動する

`brew services` で tailscale を起動しているマシンでは、二重起動を防ぐため先に `sudo brew services stop tailscale` を実行する。停止した時点で Tailscale 経由の接続は切れるので、LAN 内の SSH や画面共有など Tailscale を通さない経路か、マシンの前で操作する。そのうえで `mise bootstrap macos launchd-daemons apply` を実行する。`/Library/LaunchDaemons/dev.mise.tailscaled.plist` を書き込むため、管理者パスワードを求められる。初めて使うマシンでは、続けて `tailscale up` を実行してログインする。

### 2026-12-15 Cra を追加し、Dock に入れる

対象: `desktop`

`dots up` を実行してから、`mise run -C "$HOME" bootstrap-desktop` を実行する。Dock の項目を入れ直すので、手動で変えた Dock の並びは上書きされ、Dock は再起動する。言語や既定のブラウザなど、このタスクのほかの設定も再度適用される。

### 2026-12-15 既定のブラウザを Cra に変更

対象: `desktop`

`defaultbrowser cra` を実行し、確認のダイアログで Cra を選ぶ。

### 2026-12-15 Zen Browser と Helium を削除

対象: `desktop`

Zen Browser と Helium を終了してから `brew uninstall --cask zen helium-browser` を実行する。そのあと `mise run -C "$HOME" bootstrap-desktop` を実行する。Dock の項目を入れ直すので、手動で変えた Dock の並びは上書きされ、Dock は再起動する。言語や既定のブラウザなど、このタスクのほかの設定も再度適用される。

### 2026-12-15 codex-review と copilot-review スキルを更新

`agent-skills install codex-review copilot-review` を実行する。

### 2026-12-15 Dock から Ghostty を外す

対象: `desktop`

`mise run -C "$HOME" bootstrap-desktop` を実行する。Dock の項目を入れ直すので、手動で変えた Dock の並びは上書きされ、Dock は再起動する。言語や既定のブラウザなど、このタスクのほかの設定も再度適用される。

### 2026-12-16 Cra のアプリアイコンを管理

対象: `desktop`

`mise bootstrap macos defaults apply` を実行してから、Cra を起動し直す。Cra の設定画面で選んだアプリアイコンは Original（Auto）で上書きされる。ほかの defaults もあわせて再度適用される。

### 2026-12-16 Arc を削除

対象: `desktop`

Arc を終了してから `brew uninstall --cask arc` を実行する。そのあと `mise run -C "$HOME" bootstrap-desktop` を実行する。Dock の項目を入れ直すので、手動で変えた Dock の並びは上書きされ、Dock は再起動する。言語や既定のブラウザなど、このタスクのほかの設定も再度適用される。

### 2026-12-16 Rex のプラグインを Amber で管理し、rex-ghq を追加

対象: `desktop`

`dots up` を実行して Amber（`amber-rex`）をインストールしてから、`rex config reload` を実行して Amber を読み込ませる。続けて `amber install` を実行すると、rex-ghq が `amber-lock.json` に記録されたコミットでインストールされ、Rex の設定が再読み込みされる。

### 2026-12-16 Rex のタブを作業ディレクトリごとのセッションに振り分ける

対象: `desktop`

`mise bootstrap macos defaults apply` を実行して Rex の Remote Control をオンにし、Rex.app を起動していれば再起動してから、`mise bootstrap services apply` を実行する。ほかの defaults もあわせて再度適用される。サービスは起動した時点で、すべてのタブを作業ディレクトリに応じたセッション（`<org>/<repo>`、`home`、`misc`）に移し、セッションの名前を変える。作業ディレクトリを OSC 7 で知らせる前に起動したシェルのタブは、前面のプロセスの作業ディレクトリで振り分ける。

### 2026-12-18 mosh を削除

`brew uninstall mosh` を実行する。

### 2026-12-18 killport を削除

`mise prune github:jkfran/killport` を実行する。

### 2026-12-18 Ghostty と Herdr を削除

Herdr のセッションをすべて終了してから、次の手順を順に実行する。git pull で Herdr は mise の設定から消えているので、`herdr` は `mise exec` を介して呼ぶ。

1. `desktop` のマシンでは、`mise bootstrap services remove herdr-sync-pane-labels` を実行する。Herdr を先に消すと、サービスが失敗と再起動を繰り返す
2. `mise exec github:ogulcancelik/herdr -- herdr integration status` を実行し、`not installed` 以外のエージェントごとに `mise exec github:ogulcancelik/herdr -- herdr integration uninstall <エージェント>`（`claude`、`codex`、`copilot`、`opencode` など）を実行する。git pull で `~/.claude/settings.json` のフックは消えているので、`claude` では `~/.claude/hooks/herdr-agent-state.sh` だけが消える
3. `mise uninstall --all github:ogulcancelik/herdr` を実行する
4. `rm -rf ~/.config/herdr` を実行する。設定のリンクとログが消える

`desktop` のマシンでは、続けて次の手順を実行する。

1. Ghostty を終了してから `brew uninstall --cask ghostty` を実行し、`rm ~/.config/ghostty` で残ったリンクを消す
2. 1Password の設定で **Developer > Open SSH URLs with** が Ghostty になっていれば、Terminal に変える

### 2026-12-22 Claude Code から Cra を操作できるようにする

対象: `desktop`

`docs/apps/cra.md` の「Claude Code との接続」の手順を実行する。`~/.claude.json` に Cra の MCP サーバーが登録される。

### 2026-12-26 dependabot と setup-dependabot スキルを追加

`agent-skills install dependabot setup-dependabot` を実行する。

### 2026-12-26 dependabot と setup-dependabot スキルを更新

`agent-skills install dependabot setup-dependabot` を実行する。

### 2026-12-27 codex-review スキルを更新

`agent-skills install codex-review` を実行する。

### 2026-12-29 npmrc を削除

`mise prune npm:npmrc` を実行する。`~/.npmrc` は変わらない。

### 2026-12-29 ntn と notion-cli スキルを削除

`mise prune npm:ntn` と `rm -rf ~/.agents/skills/notion-cli` を実行する。

### 2026-12-30 dependabot スキルを更新

`agent-skills install dependabot` を実行する。

### 2026-12-30 Hunk を削除

`mise uninstall --all npm:hunkdiff` と `rm -rf ~/.config/hunk ~/.hunk` を実行する。`git diff` などのページャーは Git 標準の `less` に戻る。

### 2027-01-01 T3 Code を追加

対象: `desktop`

`dots up` を実行する。

### 2027-01-01 Rex のセッションを自動で並べ替える

対象: `desktop`

`launchctl kickstart -k "gui/$(id -u)/dev.mise.rex-organize-sessions"` を実行し、常駐しているスクリプトを再起動する。再起動した時点で、手動で変えたセッションの並びは上書きされる。

### 2027-01-02 GitHub Copilot CLI と copilot-review スキルを削除

`mise uninstall --all github:github/copilot-cli` と `rm -rf ~/.agents/skills/copilot-review` を実行する。Copilot CLI の設定とセッション履歴は `~/.copilot` に残るので、不要なら削除する。
