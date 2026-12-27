#!/usr/bin/env bash

# CI やデプロイの完了などを、gh のポーリングでフォアグラウンドで待つことを禁止し、バックグラウンドで待たせる
# 状態を 1 回確認するだけのコマンドはすぐに終わるので、対象にしない
input=$(cat)
[[ $(jq -r '.tool_input.run_in_background // false' <<<"$input") == true ]] && exit 0

cmd=$(jq -r '.tool_input.command // ""' <<<"$input")
# 行末の \ で折り返したコマンドは 1 行として扱う
cmd=${cmd//\\$'\n'/ }

# 検索パターンやコミットメッセージに含まれる文字列を拾わないように、コマンドとして実行される位置だけを対象にする
start='(^|[;&|({]|(^|[[:space:]])(do|then|else|if|until|while|!)[[:space:]])[[:space:]]*([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*(timeout[[:space:]]+([^[:space:]]+[[:space:]]+)+)?'

is_watch() {
  echo "$cmd" | grep -qE "${start}gh[[:space:]]+((-R|--repo)[[:space:]=]*[^[:space:]]+[[:space:]]+)?(run[[:space:]]+watch([[:space:];&|)>]|\$)|pr[[:space:]]+checks[[:space:]]([^;&|]*[[:space:]])?--watch(=true)?([[:space:];&|)>]|\$))"
}

# sleep を挟んで gh での確認を繰り返す場合。ローカルサーバーの起動待ちなど、gh を使わない短いポーリングは対象にしない
is_loop() {
  echo "$cmd" | grep -qE '(^|[;&|({])[[:space:]]*(until|while|for)[[:space:]]' &&
    echo "$cmd" | grep -qE '(^|[;&|({]|(^|[[:space:]])(do|then|else|while|until)[[:space:]])[[:space:]]*sleep[[:space:]]' &&
    echo "$cmd" | grep -qE "${start}gh[[:space:]]"
}

if is_watch || is_loop; then
  jq -n '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: "Do not poll GitHub in the foreground. Nothing in this command was executed. Run any steps before the wait first, then run only the wait with run_in_background: true. Shell variables are not kept between commands, so pass values such as run IDs literally. After you are notified that it has finished, check the result and do the remaining steps."
    }
  }'
fi
