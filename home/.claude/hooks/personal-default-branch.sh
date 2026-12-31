# フックから source して使う

# カレントディレクトリのリポジトリでデフォルトブランチにいるときだけ、ブランチ名を出力する
print_current_default_branch() {
  local branch default

  # コミットかリモートがない作りたてのリポジトリは対象にしない
  git rev-parse --verify --quiet HEAD >/dev/null || return 1
  [[ -n $(git remote) ]] || return 1

  branch=$(git symbolic-ref --quiet --short HEAD) || return 1
  if default=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD); then
    [[ $branch == "${default#origin/}" ]] || return 1
  else
    # git init で作ったリポジトリなどには origin/HEAD がないので、名前で判定する
    [[ $branch == main || $branch == master ]] || return 1
  fi
  echo "$branch"
}
