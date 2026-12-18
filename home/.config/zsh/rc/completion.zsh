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
