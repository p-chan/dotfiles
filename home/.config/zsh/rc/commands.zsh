# git switch と git sw を git-fallback-switch に振り向ける（git-wt のラッパーがあれば組み合わせる）
if typeset -f git > /dev/null 2>&1; then
  functions[_git_before_switch]=${functions[git]}
  unfunction git
  git() {
    case "${1-}" in
      switch|sw) shift; command git-fallback-switch "$@" ;;
      *) _git_before_switch "$@" ;;
    esac
  }
else
  git() {
    case "${1-}" in
      switch|sw) shift; command git-fallback-switch "$@" ;;
      *) command git "$@" ;;
    esac
  }
fi

# ghq get は常に SSH で clone する（ghq には SSH を既定にする設定がない）
ghq() {
  if [[ "${1-}" == get ]]; then
    shift
    command ghq get -p "$@"
  else
    command ghq "$@"
  fi
}
