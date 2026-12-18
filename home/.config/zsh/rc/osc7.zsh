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
