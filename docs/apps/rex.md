# Rex

Rex はベータ版で Homebrew では配布されていないので、手動でインストールする。
更新はアプリの自動アップデートに任せる。

外観やフォントなどの設定とカスタムテーマは `mise bootstrap` と `bootstrap-desktop` タスクが書き込み、設定ファイルはこのリポジトリが `~/.config/rex` にリンクする。

## インストール

- 「You're invited to try out Rex from Superlogical」というメールのリンクから macOS 版をダウンロードする
- `Rex.app` を `/Applications` に移動する
- `mise run -C "$HOME" bootstrap-desktop` を実行して、カスタムテーマと Dock の項目を設定する
