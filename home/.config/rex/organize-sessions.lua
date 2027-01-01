-- タブ（Rex のウィンドウ）を、作業ディレクトリに応じたセッションへ振り分ける
--
-- セッション名は次のように決める
--   - ghq のリポジトリ（~/src/<host>/<org>/<repo> 以下）: <org>/<repo>
--   - ホームディレクトリ: home
--   - それ以外: misc
--
-- セッションは home、自分のリポジトリ（p-chan/*）、ほかのリポジトリ、misc の順に並べ、それぞれの中は名前のアルファベット順にする
--
-- タブの作業ディレクトリは、タブでフォーカスしているペインのシェルが OSC 7 で知らせるものを使う
-- init.lua にはイベントが届かないので、`rex do organize-sessions.lua --all` で常駐させる
--
-- 引数
--   dry_run=true: 変更せず、するはずの操作をログに出す
--   only=<session_id>,...: 指定したセッション（とこのスクリプトが作るセッション）だけを扱う。動作確認用

local HOME = os.getenv("HOME")
local GHQ_ROOT = HOME .. "/src/"
local HOME_LABEL = "home"
local MISC_LABEL = "misc"
local OWN_PREFIX = "p-chan/"

local args = rex.args or {}
local dry_run = args.dry_run == true or args.dry_run == "true"

local only
if args.only then
  only = {}
  for id in tostring(args.only):gmatch("[^,]+") do
    only[id] = true
  end
end

local function managed(session_id)
  return only == nil or only[session_id] == true
end

local function log(level, message)
  rex.log(level, (dry_run and "[dry-run] " or "") .. message)
end

local function call(method, params)
  local result, err = rex.call(method, params)
  if err then
    log("warn", method .. " failed: " .. tostring(err))
  end
  return result, err
end

-- 変更を伴う呼び出し。dry_run のときはログだけ出す
local function mutate(method, params)
  if dry_run then
    log("info", method .. " " .. rex.json.encode(params))
    return {}, nil
  end
  return call(method, params)
end

local function starts_with(s, prefix)
  return s:sub(1, #prefix) == prefix
end

local function url_decode(s)
  return (s:gsub("%%(%x%x)", function(hex)
    return string.char(tonumber(hex, 16))
  end))
end

-- file://host/path 形式の URL からパスを取り出す
local function path_from_url(url)
  if type(url) ~= "string" then
    return nil
  end
  local path = url:match("^file://[^/]*(/.*)$")
  return path and url_decode(path) or nil
end

local function label_for_path(path)
  path = path:gsub("(.)/+$", "%1")
  if path == HOME then
    return HOME_LABEL
  end
  if starts_with(path, GHQ_ROOT) then
    local org, repo = path:sub(#GHQ_ROOT + 1):match("^[^/]+/([^/]+)/([^/]+)")
    if org then
      return org .. "/" .. repo
    end
  end
  return MISC_LABEL
end

-- ペインの作業ディレクトリ。シェルが OSC 7 で知らせたものを優先し、なければ前面のプロセスのものを使う
local function block_path(session_id, block_id)
  local result = rex.call("block.method", { session_id = session_id, block_id = block_id, method = "pwd" })
  local path = result and path_from_url(result.pwd)
  if path then
    return path
  end
  result = rex.call("block.method", { session_id = session_id, block_id = block_id, method = "process" })
  return result and result.foreground and result.foreground.cwd or nil
end

local function window_label(session_id, window)
  if not window.focused_block_id then
    return nil
  end
  local path = block_path(session_id, window.focused_block_id)
  return path and label_for_path(path) or nil
end

local function list_sessions()
  local result = call("session.list", {})
  return result and result.sessions or {}
end

-- 同じ名前のセッションが複数あるときは、一覧で先にあるものにまとめる
local function find_session(label)
  for _, session in ipairs(list_sessions()) do
    if session.label == label then
      return session.session_id
    end
  end
  return nil
end

-- 並び順のグループ。小さいほど上に置く
local function sort_rank(label)
  if label == HOME_LABEL then
    return 0
  end
  if starts_with(label, OWN_PREFIX) then
    return 1
  end
  if label == MISC_LABEL then
    return 3
  end
  return 2
end

-- セッションをグループごとに、名前のアルファベット順（大文字と小文字は区別しない）に並べる
local function sort_sessions()
  local current, sorted = {}, {}
  for _, session in ipairs(list_sessions()) do
    if managed(session.session_id) then
      local label = session.label or ""
      local entry = {
        id = session.session_id,
        rank = sort_rank(label),
        key = label:lower(),
        index = #current,
      }
      table.insert(current, entry)
      table.insert(sorted, entry)
    end
  end

  table.sort(sorted, function(a, b)
    if a.rank ~= b.rank then
      return a.rank < b.rank
    end
    if a.key ~= b.key then
      return a.key < b.key
    end
    return a.index < b.index
  end)

  -- 先頭から順に、位置が違うものだけを動かす
  for i, session in ipairs(sorted) do
    if current[i].id ~= session.id then
      local _, err = mutate("session.move", {
        session_id = session.id,
        before_session_id = current[i].id,
      })
      if err then
        return
      end
      for j = i + 1, #current do
        if current[j].id == session.id then
          table.insert(current, i, table.remove(current, j))
          break
        end
      end
    end
  end
end

local function app_clients()
  local result = call("client.list", {})
  local clients = {}
  for _, client in ipairs(result and result.clients or {}) do
    if client.info and client.info.kind == "app" then
      table.insert(clients, client.client_id)
    end
  end
  return clients
end

-- アプリが移動したタブを見失わないように、移動先のセッションとタブを表示させる
-- アプリが表示しているセッションは API で取れないので、移動元を表示していなくても切り替わる
local function follow(session_id, window_id)
  for _, client_id in ipairs(app_clients()) do
    mutate("client.perform", {
      client_id = client_id,
      action = "session.select",
      args = { session_id = session_id, window_id = window_id },
    })
  end
end

local function destroy_if_empty(session_id)
  local blocks = call("session.list_blocks", { session_id = session_id })
  if blocks and #(blocks.blocks or {}) == 0 then
    mutate("session.destroy", { session_id = session_id })
  end
end

-- タブを、作業ディレクトリに応じたセッションへ移す
-- following が true なら、元のセッションで表示していたタブを移したときに、アプリの表示も移動先に切り替える
-- block_id を渡すと、そのペインがタブでフォーカスしているペインのときだけ扱う
local function organize_window(session_id, window_id, following, block_id)
  if not managed(session_id) then
    return
  end
  local view = call("session.view", { session_id = session_id })
  if not view then
    return
  end

  local window, labels = nil, {}
  for _, w in ipairs(view.windows or {}) do
    labels[w.window_id] = window_label(session_id, w)
    if w.window_id == window_id then
      window = w
    end
  end
  if block_id and window and window.focused_block_id ~= block_id then
    return
  end
  local label = window and labels[window_id]
  if not label then
    return
  end

  local destination = find_session(label)
  if destination == session_id then
    return
  end

  if not destination then
    -- ほかのタブも同じ名前に振り分けられるなら、セッションの名前を変えるだけにする
    local all_same = true
    -- 作業ディレクトリが分からないタブがあるときは、名前は変えず、新しいセッションに移す
    for _, w in ipairs(view.windows or {}) do
      if labels[w.window_id] ~= label then
        all_same = false
      end
    end
    if all_same then
      log("info", string.format("rename %s: %s -> %s", session_id, view.label, label))
      mutate("session.set_label", { session_id = session_id, label = label })
      sort_sessions()
      return
    end
    local created = mutate("session.create", { label = label })
    destination = created and created.session_id
    if not destination then
      return
    end
    if only then
      only[destination] = true
    end
  end

  -- 表示を追従させないときは、移動先で表示中のタブを変えない。変えると、あとで移したタブで cd したときに表示が切り替わる
  local follows = following and view.active_window_id == window_id
  log("info", string.format("move %s: %s -> %s", window_id, view.label, label))
  local _, err = mutate("session.transfer_window", {
    session_id = session_id,
    window_id = window_id,
    to_session_id = destination,
    focus = follows,
  })
  if err then
    return
  end
  if follows then
    follow(destination, window_id)
  end
  destroy_if_empty(session_id)
  sort_sessions()
end

local function organize_session(session_id, following)
  if not managed(session_id) then
    return
  end
  local view = call("session.view", { session_id = session_id })
  for _, window in ipairs(view and view.windows or {}) do
    organize_window(session_id, window.window_id, following)
  end
end

local function organize_all()
  for _, session in ipairs(list_sessions()) do
    organize_session(session.session_id, false)
  end
  sort_sessions()
end

-- cd したとき。フォーカスしているペインでなければ、タブの作業ディレクトリは変わらないので何もしない
rex.on("terminal.pwd_changed", function(ctx, ev)
  local result = call("session.describe_block", { session_id = ctx.session_id, block_id = ev.block_id })
  local window_id = result and result.block and result.block.window_id
  if window_id then
    organize_window(ctx.session_id, window_id, true, ev.block_id)
  end
end)

-- 開いたタブやセッションが別のセッションへ移ったら、開いた人が見失わないように表示も追従させる
rex.on("window_created", function(ctx, ev)
  organize_window(ctx.session_id, ev.window_id, true)
end)

-- 作ったのがアプリかエージェントかはイベントから分からないので、エージェントが作ったセッションでも表示が切り替わる
rex.on("session_created", function(_, ev)
  organize_session(ev.session.session_id, true)
  sort_sessions()
end)

-- エージェントなどがセッションの名前を変えたら、作業ディレクトリに応じた名前に戻す
rex.on("session_label_changed", function(ctx)
  organize_session(ctx.session_id, false)
  sort_sessions()
end)

-- ほかのセッションを操作するには、接続をすべてのセッションに attach しておく必要がある
-- event_scope を session にすると、ターミナルのイベント（block_event）が届かなくなるおそれがあるので all にする
local _, attach_err = rex.call("session.attach_all", { event_scope = "all" })
if attach_err then
  error("session.attach_all failed: " .. tostring(attach_err), 0)
end

organize_all()
