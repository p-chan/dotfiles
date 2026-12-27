#!/usr/bin/env bash

# CI やデプロイの完了などを、gh のポーリングでフォアグラウンドで待つことを禁止し、バックグラウンドで待たせる
# 状態を 1 回確認するだけのコマンドや、gh を使わないポーリング（ローカルサーバーの起動待ちなど）は対象にしない
input=$(cat)
[[ $(jq -r '.tool_input.run_in_background // false' <<<"$input") == true ]] && exit 0

cmd=$(jq -r '.tool_input.command // ""' <<<"$input")
# 行末の \ で折り返したコマンドは 1 行として扱う
cmd=${cmd//\\$'\n'/ }

# ; や | などの区切りで改行し、1 行に 1 つのコマンドが並ぶ形にしてから、上から順に調べる
# 引用符やヒアドキュメントは解釈しないので、その中の文字列もコマンドとして扱う
polling=$(tr ';&|(){`' '\n' <<<"$cmd" | LC_ALL=C awk '
  # ループの始まりと終わりを追い、ループごとに sleep と gh を使ったかを記録する
  function open_loop() { depth++; has_sleep[depth] = has_gh[depth] = 0 }
  function close_loop() {
    if (depth == 0) return
    if (has_sleep[depth] && has_gh[depth]) found = 1
    depth--
    # 内側のループで使ったコマンドは、外側のループでも使ったことにする
    if (has_sleep[depth + 1]) has_sleep[depth] = 1
    if (has_gh[depth + 1]) has_gh[depth] = 1
  }

  {
    # 行頭の予約語、環境変数、timeout を取り除き、コマンド名を先頭にする
    sub(/^[ \t]+/, "")
    while (match($0, /^(do|then|else|elif|if|while|until|!)[ \t]+/)) {
      if ($1 == "while" || $1 == "until") open_loop()
      $0 = substr($0, RLENGTH + 1)
    }
    while (sub(/^[A-Za-z_][A-Za-z0-9_]*=[^ \t]*[ \t]+/, "")) {}
    sub(/^timeout[ \t]+(-[^ \t]+[ \t]+)*[^ \t]+[ \t]+/, "")
  }

  $1 == "for" { open_loop() }
  $1 == "done" { close_loop() }
  $1 == "sleep" { has_sleep[depth] = 1 }
  $1 == "gh" {
    has_gh[depth] = 1
    gsub(/[ \t](-R|--repo)[ \t=]+[^ \t]+/, "")
    if ($2 == "run" && $3 ~ /^watch(>|$)/) found = 1
    if ($2 == "pr" && $3 == "checks" && /[ \t]--watch(=true)?([ \t>]|$)/) found = 1
  }

  END { if (found) print "yes" }
')

if [[ $polling == yes ]]; then
  jq -n '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: "Do not poll GitHub in the foreground. Nothing in this command was executed. Run any steps before the wait first, then run only the wait with run_in_background: true. Shell variables are not kept between commands, so pass values such as run IDs literally. After you are notified that it has finished, check the result and do the remaining steps."
    }
  }'
fi
