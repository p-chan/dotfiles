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
