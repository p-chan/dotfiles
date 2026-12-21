# Cra

- [Chromium 系のブラウザの共通の設定](../chromium.md)をする

## Claude Code との接続

Claude Code から [Cra の MCP サーバー](https://github.com/VictorKildahl/cra/blob/main/docs/mcp.md)を使えるようにする。登録先の `~/.claude.json` はこのリポジトリで管理していないので、マシンごとに設定する。

- **Settings > AI > Agents** を開き、**Connect an agent** の **Claude Code** をクリックする
- Claude Code を起動し直し、Cra のタブの一覧を取得するように頼む
- Cra に **Let "Claude Code" use Cra?** と聞かれたら許可する
