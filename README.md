# dotfiles

> The dotfiles for fuckin' awesome development environment

## 対応環境

- macOS 26 以降（Apple Silicon のみ）

## インストール

最初に **System Settings > General > Software Update** を開き、macOS を最新バージョンにアップデートします。
新品の Mac や再インストールした直後の Mac では、アップデートのカタログが古く、最新バージョンに直接アップデートできないことがあります。
その場合は、[フルインストーラ](https://support.apple.com/en-us/HT201475)を使うか、提示される中間のバージョンを順にインストールします。

```sh
bash -c "$(curl -fsSL https://raw.githubusercontent.com/p-chan/dotfiles/main/scripts/install.sh)"
```

リポジトリは、デフォルトで `~/src/github.com/p-chan/dotfiles` にクローンされます。
別の場所（CI、一時的な macOS 環境、既存のチェックアウトなど）を使うときは、`DOTFILES_DIR` を指定します。

```sh
DOTFILES_DIR="$PWD" bash scripts/install.sh
```

`install.sh` は、この場所を mise の `dotfiles.root` 設定として `home/.config/mise/conf.d/dotfiles-root.toml`（マシン固有で、Git の管理対象外）に記録します。
そのため、以降は環境変数を設定しなくても `mise bootstrap` を実行できます。
あとでチェックアウトの場所を変えるときは、ディレクトリを移動してから、新しいパスを `DOTFILES_DIR` に指定して `install.sh` を再実行します。

## Herdr の Claude 連携

`mise bootstrap` は、Claude Code 向けの Herdr 連携をインストールします。
Herdr はフックに絶対パスを要求するので、Git のインデックスには移植可能な `$HOME` 形式で保持し、作業ツリーではローカルのパスに復元します。
生成されたフックはローカルに残ります。

## プロファイル

共通の設定は常に有効です。
マシン固有の動作は、以下のプロファイルの一方または両方で追加します。

| プロファイル | 用途                                               |
| :----------- | :------------------------------------------------- |
| `desktop`    | GUI アプリ、Dock と Finder の設定、エディタの設定  |
| `server`     | 無人でリモート操作するための常時稼働向けの電源設定 |

初回のインストールでは `desktop` が選ばれます。
ヘッドレスのサーバーにしたり、両方の役割を組み合わせたりするときは、`DOTFILES_PROFILES` を指定します。

```sh
DOTFILES_PROFILES=server \
  bash -c "$(curl -fsSL https://raw.githubusercontent.com/p-chan/dotfiles/main/scripts/install.sh)"
DOTFILES_PROFILES=desktop,server \
  bash -c "$(curl -fsSL https://raw.githubusercontent.com/p-chan/dotfiles/main/scripts/install.sh)"
```

選んだプロファイルは `home/.config/mise/conf.d/` 以下にマシン固有のシンボリックリンクとして保存されるので、以降の `mise bootstrap` や `install.sh` の実行でも維持されます。
あとで変更するときは、以下を実行します。

```sh
DOTFILES_PROFILES=desktop,server \
  bash "$DOTFILES_DIR/scripts/configure-profiles.sh" "$DOTFILES_DIR"
mise bootstrap
```

`server` プロファイルは、AC 電源接続時のアイドルによるシステムスリープを無効にし、停電後の自動再起動を有効にしたうえで、System Settings で Remote Login（SSH）と Screen Sharing（画面共有）が有効になるまで待機します。
初回の適用には管理者パスワードが必要です。
これらの設定だけを適用するときは、`mise run bootstrap-server` を実行します。
プロファイルを外すと、その設定は管理対象から外れますが、パッケージのアンインストールや macOS の設定の復元は自動では行いません。

### マシン固有のパッケージ

特定のマシンにだけ入れる Homebrew のパッケージは、`home/.config/homebrew/Brewfile.local` に書きます。
このファイルは Git の管理対象外で、存在するときだけ `mise bootstrap` が共通の `Brewfile` に続けて適用します。

## セットアップ

GUI アプリの一覧です。
**インストール**はインストールの方法で、Homebrew のアプリは `mise bootstrap` がインストールし、手動のアプリはドキュメントの手順でインストールします。
**設定ファイル**はこのリポジトリがシンボリックリンクする設定のパスで、**ドキュメント**は手作業で行うインストールや設定の手順へのリンクです。

| アプリ              | インストール | ログイン時に起動 | 設定ファイル                       | ドキュメント                                                         |
| :------------------ | :----------- | :--------------- | :--------------------------------- | :------------------------------------------------------------------- |
| 1Password           | Homebrew     | ✅               | —                                  | [docs/apps/1password.md](docs/apps/1password.md)                     |
| Arc                 | Homebrew     | ☐                | —                                  | [docs/apps/arc.md](docs/apps/arc.md)                                 |
| ChatGPT             | Homebrew     | ☐                | —                                  | —                                                                    |
| Claude              | Homebrew     | ☐                | —                                  | —                                                                    |
| ClaudeMelt          | Homebrew     | ✅               | `~/.config/claudemelt`             | —                                                                    |
| CleanShot X         | Homebrew     | ✅               | —                                  | —                                                                    |
| CodexMelt           | Homebrew     | ✅               | `~/.config/codexmelt`              | —                                                                    |
| Cra                 | Homebrew     | ☐                | —                                  | —                                                                    |
| Cyberduck           | Homebrew     | ☐                | —                                  | —                                                                    |
| Docker Desktop      | Homebrew     | ✅               | —                                  | —                                                                    |
| Fantastical         | Homebrew     | ✅               | —                                  | [docs/apps/fantastical.md](docs/apps/fantastical.md)                 |
| Figma               | Homebrew     | ☐                | —                                  | [docs/apps/figma.md](docs/apps/figma.md)                             |
| Ghostty             | Homebrew     | ☐                | `~/.config/ghostty`                | —                                                                    |
| Google Chrome       | Homebrew     | ☐                | —                                  | [docs/apps/chrome.md](docs/apps/chrome.md)                           |
| Google Japanese IME | Homebrew     | ☐                | —                                  | [docs/apps/google-japanese-ime.md](docs/apps/google-japanese-ime.md) |
| Handy               | Homebrew     | ✅               | —                                  | [docs/apps/handy.md](docs/apps/handy.md)                             |
| Helium              | Homebrew     | ☐                | —                                  | —                                                                    |
| iStat Menus         | Homebrew     | ✅               | —                                  | [docs/apps/istat-menus.md](docs/apps/istat-menus.md)                 |
| Karabiner-Elements  | Homebrew     | ✅               | `~/.config/karabiner`              | —                                                                    |
| Mimestream          | Homebrew     | ☐                | —                                  | —                                                                    |
| Rex                 | Homebrew     | ☐                | `~/.config/rex`                    | —                                                                    |
| Slack               | Homebrew     | ✅               | —                                  | [docs/apps/slack.md](docs/apps/slack.md)                             |
| Tinycast            | Homebrew     | ✅               | `~/.config/tinycast/settings.json` | [docs/apps/tinycast.md](docs/apps/tinycast.md)                       |
| Xcode               | 手動         | ☐                | —                                  | [docs/apps/xcode.md](docs/apps/xcode.md)                             |
| Zed                 | Homebrew     | ☐                | `~/.config/zed/settings.json`      | —                                                                    |
| Zen Browser         | Homebrew     | ☐                | —                                  | —                                                                    |

新しいマシンを使える状態にするまでに必要なアプリは、ごく一部です。
他のドキュメントからリンクしている認証情報とライセンスキーのための 1Password、他のサービスにサインインするためのメインのブラウザである Arc、キーボードの入力のための Karabiner-Elements と Google Japanese IME、ランチャーの Tinycast があれば十分です。
残りのアプリは、実際に必要になってからで構いません。

## メンテナンス

### アップグレード

Homebrew のパッケージと mise のツールをアップグレードします。

```sh
dots up
```

### マイグレーション

Dock の設定など、`git pull` だけでは反映されない変更の手順は `MIGRATIONS.md` に追記されます。別のマシンで `git pull` したあとに、このリポジトリでコーディングエージェントの `migrate` スキルを使うと、増えた分を確認して適用できます。

## 作者

[@p-chan](https://github.com/p-chan)

## ライセンス

[MIT License](LICENSE)
