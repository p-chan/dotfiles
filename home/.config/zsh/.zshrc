_sheldon_data_dir="${SHELDON_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/sheldon}"
# Sheldon がプラグインを読み込むのは後なので、補完のパスは compinit の前に設定する
fpath=(
  "$_sheldon_data_dir/repos/github.com/olets/zsh-abbr/completions"
  "$_sheldon_data_dir/repos/github.com/zsh-users/zsh-completions/src"
  $fpath
)
unset _sheldon_data_dir

autoload -Uz compinit
_zcompdump="${ZDOTDIR:-$HOME}/.zcompdump"
# 補完ファイルとパーミッションは 1 日 1 回確認し、確認の間はダンプを信頼する
if [[ -s "$_zcompdump" && -n "$_zcompdump"(#qN.mh-24) ]]; then
  compinit -C -d "$_zcompdump"
else
  compinit -d "$_zcompdump" && command touch "$_zcompdump"
fi
unset _zcompdump

bindkey -v

# 1 単語戻る（Shift + ←）
bindkey '^[[1;2D' backward-word
# 1 単語進む（Shift + →）
bindkey '^[[1;2C' forward-word

if type mise &>/dev/null; then
  eval "$(mise activate zsh)"
fi

if type starship &>/dev/null; then
  eval "$(starship init zsh)"
fi

if type fzf &>/dev/null; then
  source <(fzf --zsh)
fi

if type sheldon &>/dev/null; then
  eval "$(sheldon source)"
fi

if type zoxide &>/dev/null; then
  eval "$(zoxide init zsh)"
fi

if type git-wt &>/dev/null; then
  eval "$(git wt --init zsh)"
fi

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

_fzf_colors=(
  --color=fg:#abb2bf,fg+:#ffffff,bg:#282c34,bg+:#3e4452
  --color=hl:#61afef,hl+:#61afef,info:#abb2bf,marker:#61afef
  --color=prompt:#61afef,spinner:#61afef,pointer:#528bff,header:#abb2bf
  --color=border:#5c6370,label:#abb2bf,query:#ffffff
)

export FZF_DEFAULT_OPTS="--layout=reverse ${_fzf_colors[*]}"

# fzf-tab はデフォルトで FZF_DEFAULT_OPTS を無視するので、色を明示的に渡す
zstyle ':fzf-tab:*' fzf-flags $_fzf_colors

# 作業ディレクトリを OSC 7 でターミナルに知らせる
# ターミナルは、新しいタブを同じディレクトリで開くときなどにこれを使う
function _osc7_pwd() {
  emulate -L zsh
  # $(cd x && pwd) などのサブシェルや、出力をリダイレクトした cd では、出力に混ざるので送らない
  [[ -t 1 ]] && (( ZSH_SUBSHELL == 0 )) || return 0
  # URL に使えない文字や制御文字をパーセントエンコードする。バイト単位で扱うため LC_ALL=C にする
  local LC_ALL=C url= ch hex i
  for (( i = 1; i <= ${#PWD}; i++ )); do
    ch=${PWD[i]}
    if [[ $ch == [[:alnum:]/._~-] ]]; then
      url+=$ch
    else
      # $(...) を使うとバイトごとに fork するので、printf -v で変数に書く
      printf -v hex '%%%02X' "'$ch"
      url+=$hex
    fi
  done
  printf '\e]7;file://%s%s\e\\' "$HOST" "$url"
}

autoload -Uz add-zsh-hook
# cd した直後に知らせる（cd x && command のように、プロンプトを待たずに移る場合のため）
add-zsh-hook chpwd _osc7_pwd
# 実行したプログラム（ssh 先のシェルなど）が別のディレクトリを知らせることがあるので、プロンプトのたびにも知らせ直す
add-zsh-hook precmd _osc7_pwd

HISTSIZE=100000
SAVEHIST=100000
setopt share_history
setopt hist_ignore_dups
setopt hist_ignore_space
setopt hist_reduce_blanks

# zsh-syntax-highlighting
# https://github.com/zsh-users/zsh-syntax-highlighting/tree/master/highlighters/main

typeset -A ZSH_HIGHLIGHT_STYLES

ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=red'
ZSH_HIGHLIGHT_STYLES[alias]='fg=blue'
ZSH_HIGHLIGHT_STYLES[builtin]='fg=blue'
ZSH_HIGHLIGHT_STYLES[function]='fg=blue'
ZSH_HIGHLIGHT_STYLES[command]='fg=blue'
ZSH_HIGHLIGHT_STYLES[precommand]='fg=blue'
ZSH_HIGHLIGHT_STYLES[commandseparator]='fg=green'
ZSH_HIGHLIGHT_STYLES[path]='fg=cyan,underline'
ZSH_HIGHLIGHT_STYLES[single-hyphen-option]='fg=cyan'
ZSH_HIGHLIGHT_STYLES[double-hyphen-option]='fg=cyan'
ZSH_HIGHLIGHT_STYLES[arg0]='fg=blue'
ZSH_HIGHLIGHT_STYLES[default]='fg=cyan'

function reload() {
  source "${ZDOTDIR:-$HOME}/.zshenv"
  source "${ZDOTDIR:-$HOME}/.zprofile"
  source "${ZDOTDIR:-$HOME}/.zshrc"
}

# PR ごとに worktree を作成して移動する（fork からの PR は非対応）
# dotfiles は worktree を使わないため、gh pr checkout にフォールバックする
function _gh_pr_fuzzy_worktree() {
  local selected number branch
  selected=$(
    GH_FORCE_TTY=100% \
    gh pr list --limit 100 \
    --json number,title,headRefName,isDraft \
    --template '{{range .}}{{ $color := "green" }}{{if .isDraft}}{{ $color = "black+h" }}{{end}}{{tablerow (color $color (printf "#%.0f" .number)) .title (color "cyan" .headRefName)}}{{end}}{{tablerender}}' \
    | fzf --ansi
  )

  if [[ -n "$selected" ]]; then
    number=$(echo "$selected" | awk '{print $1}' | sed 's/^#//')
    # mise の dotfiles.root は dotfiles リポジトリの home/ を指す
    if [[ "$(git rev-parse --show-toplevel 2>/dev/null)" == "${$(mise settings get dotfiles.root 2>/dev/null):h}" ]]; then
      BUFFER="gh pr checkout $number"
    else
      # 表示上の headRefName は truncate されうるので、API から正確な値を取得する
      branch=$(gh pr view "$number" --json headRefName -q .headRefName)
      BUFFER="git fetch origin && git wt ${(q)branch}"
    fi
    zle accept-line
  fi
}

zle -N _gh_pr_fuzzy_worktree
bindkey "^P" _gh_pr_fuzzy_worktree

# 現在のリポジトリの worktree 一覧から選んで移動する
function _git_worktree_fuzzy_cd() {
  local worktrees=$(command git worktree list --porcelain 2>/dev/null)
  if [[ -z "$worktrees" ]]; then
    zle -M "Not a git repository"
    return
  fi

  local cwd=$(command git rev-parse --show-toplevel)

  local selected=$(
    print -r -- "$worktrees" | awk -v cwd="$cwd" '
      function flush() {
        if (path == "") return
        n++
        paths[n] = path
        # detached HEAD の worktree には branch 行がない
        refs[n] = (ref == "" ? "(detached)" : ref)
        marks[n] = (path == cwd ? "*" : " ")
        if (length(refs[n]) > width) width = length(refs[n])
        path = ""; ref = ""
      }
      /^worktree / { flush(); path = substr($0, 10) }
      /^branch /   { ref = substr($0, 8); sub(/^refs\/heads\//, "", ref) }
      END {
        flush()
        for (i = 1; i <= n; i++)
          printf "%s \033[32m%-*s\033[0m\t%s\n", marks[i], width, refs[i], paths[i]
      }
    ' | fzf --ansi --delimiter=$'\t' --with-nth=1 --preview '
      echo {2}
      echo
      git -C {2} -c color.ui=always status --short --branch
      echo
      git -C {2} log --oneline --decorate --color=always -20
    '
  )

  if [[ -n "$selected" ]]; then
    BUFFER="cd ${(q)${selected##*$'\t'}}"
    zle accept-line
  fi
}

zle -N _git_worktree_fuzzy_cd
bindkey "^W" _git_worktree_fuzzy_cd

function _ghq_fuzzy_cd() {
  local root=$(ghq root)
  local selected=$(ghq list | fzf --preview "
    dir=$root/{}
    readme=\$(find \"\$dir\" -maxdepth 1 -iname 'readme*' -type f 2>/dev/null | head -1)
    if [[ -z \"\$readme\" ]]; then
      echo 'No README'
    elif [[ \"\$readme\" == *.[Mm][Dd] || \"\$readme\" == *.[Mm]arkdown ]]; then
      mdroll --width \"\$FZF_PREVIEW_COLUMNS\" \"\$readme\"
    else
      # README.rst や拡張子なしの README は Markdown ではないので bat に任せる
      bat --style=plain --color=always \"\$readme\"
    fi
  ")
  if [[ -n "$selected" ]]; then
    BUFFER="cd ${(q):-$root/$selected}"
    zle accept-line
  fi
}

zle -N _ghq_fuzzy_cd
bindkey "^G" _ghq_fuzzy_cd

if [[ -f "${ZDOTDIR:-$HOME}/.zshrc.local" ]]; then
  source "${ZDOTDIR:-$HOME}/.zshrc.local"
fi

path=("${path[@]}")
