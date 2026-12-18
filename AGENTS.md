# dotfiles

## プロジェクト概要

P-Chan のポータブルな開発環境をコードで管理します。

## ディレクトリ構成

- `home/`: 設定ファイルの実体。`mise bootstrap` でホームディレクトリにシンボリックリンクされます。リンク対象は `home/.config/mise/config.toml` の `[dotfiles]` で定義します
  - `.agents/`: コーディングエージェント向けの共通 AGENTS.md と Agent Skills
- `.agents/skills/`: このリポジトリで作業するときに使う Agent Skills。外部のスキルは `gh skill install <repo> <path> --agent universal --scope project` で取り込み、`gh skill update` で更新します。`.claude/skills` はここへのシンボリックリンクです
- `scripts/`: dotfiles の操作に使うスクリプト
- `bin/`: システム全体で使う自作コマンド
- `docs/apps/`: コードで管理できないアプリの手動設定の手順。README のアプリ一覧からリンクします

## 言語

- ドキュメントとコードのコメントは日本語で書きます
- コミットメッセージと PR のタイトル・本文は日本語で書きます。Conventional Commits の型とスコープは英語のままにします（例: `feat(zsh): 補完の設定を追加`）
- 外部から取り込んだスキル（`home/.agents/skills/.system/` など）は翻訳しません

## Git

- ホームディレクトリのシンボリックリンクは main working tree を指しているので、linked worktree での変更はマージするまで手元の環境に反映されません。変更を手元の環境に反映させて確かめる必要があるときは、linked worktree ではなく `ALLOW_MAIN_WORKING_TREE=1 git switch -c <branch-name>` で main working tree にブランチを作ります。それ以外は linked worktree に作ります
- `git clean -x` など、Git の管理対象外のファイルを削除するコマンドを実行しません。`~/.config/zsh` や `~/.ssh` などはディレクトリごとリンクしているので、シェルの履歴、`known_hosts`、マシン固有の mise の設定（`home/.config/mise/conf.d/`）など、復元できないマシン固有のファイルの実体がこのリポジトリ内にあります
- `home/.claude/settings.json` は Git のフィルタ（`.gitattributes` と `home/.config/git/filters/claude-settings.sh`）を通してコミットされます。コミット時にキーと配列がソートされるので、作業ツリーとインデックスの内容は一致しません。キーの順序は気にせず編集し、差分は `git diff` で確認します

## ドキュメントの整合

変更後は、`README.md` と `AGENTS.md` の記述が変更内容と合っているかを確認し、食い違っていれば同じ PR で直します。たとえば、アプリの追加・削除は README のアプリ一覧、ディレクトリの追加・移動は `AGENTS.md` のディレクトリ構成に影響します。

## マイグレーション

git pull だけでは既存のマシンに反映されない変更には、同じ PR で `MIGRATIONS.md` の形式に沿ってエントリを追加します。たとえば、`dots up` が必要なパッケージの追加、`mise bootstrap` の設定や `[dotfiles]` のエントリの変更、不要になったファイルの削除です。リンク済みのファイルの編集は git pull で反映されるので、対象外です。

## 機密情報

このリポジトリは公開されていますが、変更のきっかけは他のリポジトリ（非公開のものを含む）で見つけた問題や得られた知見であることが多いです。それらのリポジトリの情報をこのリポジトリに含めないでください。問題は一般的な言葉で説明します。

## 検証

変更後は、CI と同じく次のコマンドが通ることを確認します。

- `pnpm check`: Prettier による整形の確認
- `pnpm test`: テスト
- `editorconfig-checker`: `.editorconfig` に沿っているかの確認。mise でグローバルにインストールされています

インストール手順（`scripts/install.sh` や `mise bootstrap`）を変更したときは、`zsh scripts/doctor.sh` で必要なコマンドがインストールされているかも確認します。
