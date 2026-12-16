rex.bind("alt+space", "client.visibility.toggle")

-- プラグインは Amber で管理する。追加・更新したら `amber install` や `amber update` を実行する
local amber = dofile("/opt/homebrew/opt/amber-rex/libexec/amber.lua")

amber.setup({
  plugins = {
    { "p-chan/rex-ghq" },
  },
})
