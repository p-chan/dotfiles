# GitHub App として操作する

GitHub App として API を操作するときは、installation access token を発行し、`GH_TOKEN` に渡して `gh` を使います。

## 認証方法を選ぶ

| App の所有者 | 実行環境       | 認証方法                           |
| :----------- | :------------- | :--------------------------------- |
| Organization | GitHub Actions | OIDC（workload federation）        |
| Organization | それ以外       | 秘密鍵（OIDC は Actions のみ対応） |
| 個人         | すべて         | 秘密鍵（OIDC は非対応）            |

Organization の App を GitHub Actions で使うときは、秘密鍵を secrets に登録せず OIDC を使います。長期間有効な鍵の保管とローテーションが不要になり、App として認証できるワークフローも限定できます。

OIDC を使えるのは、App が private（Only on this account）で、ワークフローのリポジトリと同じ Organization が所有しているときだけです。満たさないときは、秘密鍵で代用する前に、App を分けるなどして条件を満たせないかをユーザーに相談します。

> [!NOTE]
> workload federation は public preview です（2026 年 12 月時点）。使うときは [Configuring workload federation for GitHub Apps](https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/workload-federation-in-github-apps) で最新の仕様を確認してください。

## GitHub Actions で OIDC を使う

### 1. ポリシーを作成する

Organization のオーナーか App の管理者が、App の設定の Credentials > Workload federation で作成します。ユーザーに次の値を伝えて依頼します。

- リポジトリ、ワークフローファイル、ブランチ: 1 つのポリシーで信頼できるのは 1 組だけです。reusable workflow は、呼び出し元のワークフローごとにポリシーが必要です
- イベント: Selected events を選び、ワークフローが使うものだけを許可します。ブランチの指定だけでは、write 権限のないユーザーが起動できる `pull_request_target` や `issue_comment` などを除外できません

信頼したワークフローを編集できる人は App の権限を使えるので、対象のブランチは ruleset でレビューを必須にします。

### 2. ワークフローでトークンを発行する

`actions/create-github-app-token` の v3.5.0 以降を使います。`private-key` を省略すると OIDC で認証します。`app-id` は OIDC に対応していないので、`client-id` を使います。

```yaml
permissions:
  contents: read
  id-token: write
steps:
  - id: app-token
    uses: actions/create-github-app-token@<SHA> # <最新タグ>
    with:
      client-id: ${{ vars.APP_CLIENT_ID }}
      permission-pull-requests: write
  - run: gh pr list -R "$GITHUB_REPOSITORY"
    env:
      GH_TOKEN: ${{ steps.app-token.outputs.token }}
```

- `permission-*` で必要な権限だけに絞ります。省略すると App の全権限を持つトークンになり、`permissions` では制限できません
- 別のリポジトリを操作するときは、`owner` と `repositories` で対象を指定します

`401 Federated credential authentication failed` になるときは、OIDC トークンのクレームがポリシーと一致しているかを確認します。

秘密鍵から移行したときは、OIDC で動くことを確認してから、秘密鍵の secret を削除するようユーザーに提案します。

## 秘密鍵を使う

GitHub Actions では、上のワークフローに `private-key: ${{ secrets.APP_PRIVATE_KEY }}` を足し、`id-token: write` を外します。

それ以外の環境では、秘密鍵で署名した JWT を installation access token に交換します。秘密鍵、JWT、トークンは出力せず、変数で受け渡します。シェルの変数は次のコマンドに引き継がれないことがあるので、発行から操作、失効までを 1 つのスクリプトで実行します。

```bash
set -euo pipefail

client_id=<client-id>
private_key_path=<private-key-path>
owner=<owner>
repo=<repo>

b64url() { openssl base64 -A | tr '+/' '-_' | tr -d '='; }

now=$(date +%s)
header=$(printf '{"typ":"JWT","alg":"RS256"}' | b64url)
payload=$(printf '{"iat":%d,"exp":%d,"iss":"%s"}' "$((now - 60))" "$((now + 540))" "$client_id" | b64url)
signature=$(printf '%s.%s' "$header" "$payload" | openssl dgst -sha256 -sign "$private_key_path" -binary | b64url)
jwt="$header.$payload.$signature"

installation_id=$(gh api "repos/$owner/$repo/installation" -H "Authorization: Bearer $jwt" --jq .id)

# 対象のリポジトリと権限を、操作に必要なものだけに絞る
GH_TOKEN=$(gh api -X POST "app/installations/$installation_id/access_tokens" \
  -H "Authorization: Bearer $jwt" \
  -f "repositories[]=$repo" \
  -f "permissions[issues]=write" \
  --jq .token)
export GH_TOKEN
trap 'gh api -X DELETE installation/token' EXIT

gh issue list -R "$owner/$repo"
```

## 注意点

- 使い分け: `/app` や `/app/installations` など App 自身を操作するエンドポイントには JWT を、リポジトリや Organization を操作するエンドポイントには installation access token を使います。JWT は `GH_TOKEN` ではなく、`Authorization: Bearer` ヘッダーで渡します
- 有効期限: JWT は最長 10 分、installation access token は 1 時間です
- 操作の主体: Issue やコメントなどは `<app-slug>[bot]` の名義になります。ユーザー本人として操作するときは、App のトークンではなく通常の `gh` の認証を使います
- 権限不足: `403 Resource not accessible by integration` になるときは、App の権限、インストール先のリポジトリ、トークン発行時に絞った範囲を確認します。App の権限を増やしたときは、インストール先での承認も必要です
