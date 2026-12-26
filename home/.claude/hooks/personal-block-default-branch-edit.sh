#!/usr/bin/env bash

# main working tree のデフォルトブランチでのファイルの編集を禁止し、linked worktree で編集させる
file=$(jq -r '.tool_input.file_path // .tool_input.notebook_path // ""')
[[ $file == /* ]] || exit 0

# ~/.claude/settings.json のように、リポジトリの外からシンボリックリンクされたファイルは、実体で判定する
if [[ -e $file ]]; then
  file=$(realpath "$file") || exit 0
fi

# 新しいディレクトリにファイルを作るときは、存在する一番近い親ディレクトリで判定する
dir=$(dirname "$file")
while [[ ! -d $dir ]]; do
  dir=$(dirname "$dir")
done
cd -P "$dir" 2>/dev/null || exit 0
file=$PWD${file#"$dir"}

# リポジトリの外と .git の中は対象にしない
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0

git_dir=$(git rev-parse --path-format=absolute --git-dir)
common_dir=$(git rev-parse --path-format=absolute --git-common-dir)
[[ $git_dir == "$common_dir" ]] || exit 0

# コミットかリモートがない作りたてのリポジトリは対象にしない
git rev-parse --verify --quiet HEAD >/dev/null || exit 0
[[ -n $(git remote) ]] || exit 0

branch=$(git symbolic-ref --quiet --short HEAD) || exit 0
if default=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD); then
  [[ $branch == "${default#origin/}" ]] || exit 0
else
  # git init で作ったリポジトリなどには origin/HEAD がないので、名前で判定する
  [[ $branch == main || $branch == master ]] || exit 0
fi

# マシン固有の設定など、gitignore されたファイルは worktree で編集しても意味がない
! git check-ignore --quiet -- "$file" || exit 0

jq -n --arg branch "$branch" --arg root "$root" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: "Do not edit files on the default branch (\($branch)) in the main working tree (\($root)). Create a linked worktree and edit the file there. Do not work around this by editing through Bash."
  }
}'
