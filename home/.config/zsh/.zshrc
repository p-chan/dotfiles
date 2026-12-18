# 設定は関心ごとに rc/ に分け、ここから順番に読み込む。ファイルを足すときは、ここにも 1 行足す
# 行の順序には意味があるので、並べ替えるときは各行のコメントの制約を守る

# 補完（fpath と compinit）。fzf-tab は compinit の後に読み込む必要があるので、integrations より前に置く
source "${ZDOTDIR:-$HOME}/rc/completion.zsh"
# キーバインドの基本設定。bindkey -v はキーマップを切り替えるので、キーを割り当てる integrations と widgets より前に置く
source "${ZDOTDIR:-$HOME}/rc/keybindings.zsh"
# 外部ツールとプラグインの初期化（mise、starship、fzf、sheldon、zoxide、git-wt）
source "${ZDOTDIR:-$HOME}/rc/integrations.zsh"
# コマンドのラッパー（git、ghq）。git-wt が定義する git 関数を包むので、integrations より後に置く
source "${ZDOTDIR:-$HOME}/rc/commands.zsh"
# fzf と fzf-tab の見た目
source "${ZDOTDIR:-$HOME}/rc/fzf.zsh"
# 作業ディレクトリの通知
source "${ZDOTDIR:-$HOME}/rc/osc7.zsh"
# 履歴
source "${ZDOTDIR:-$HOME}/rc/history.zsh"
# zsh-syntax-highlighting の色
source "${ZDOTDIR:-$HOME}/rc/highlight.zsh"
# 自作のウィジェットとキーの割り当て（^P、^W、^G）。プラグインの割り当てに上書きされないように、integrations より後に置く
source "${ZDOTDIR:-$HOME}/rc/widgets.zsh"

function reload() {
  source "${ZDOTDIR:-$HOME}/.zshenv"
  source "${ZDOTDIR:-$HOME}/.zprofile"
  source "${ZDOTDIR:-$HOME}/.zshrc"
}

# マシン固有の設定。ここまでの設定を上書きできるように、最後に読み込む
if [[ -f "${ZDOTDIR:-$HOME}/.zshrc.local" ]]; then
  source "${ZDOTDIR:-$HOME}/.zshrc.local"
fi

path=("${path[@]}")
