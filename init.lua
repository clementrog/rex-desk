-- rex-desk: "Open a Desk…" in Rex's command palette (⇧⌘P).
-- A tab with a watcher on top and, under it, what it found: y, n, s or u.
--
-- In ~/.config/rex/init.lua, with this folder in ~/.config/rex/plugins/desk:
--   require("plugins.desk").setup()
-- A key for one desk: rex.bind("shift+cmd+r", "desk", { name = "replies" })

local M = {}

local shell = "com.superlogical.terminal.shell"

-- Its first line is where the plugin is, then the desks, then "end".
local list = [[
bin="${1:-${XDG_CONFIG_HOME:-$HOME/.config}/rex/plugins/desk/bin/desk}"
echo "$bin"
"$bin" ls 2>&1 | tr '\t' '|'
echo end
]]

-- The desks are on the machine that has the session. When it isn't this one, `list` runs there in a terminal
-- that no window shows: rex.exec only runs here, and Rex 1.0 has no other way to read what a command printed there.
local function desks(ctx, bin)
  local command = { "/bin/sh", "-c", list, "desk", bin or "" }
  if not ctx.server then
    local r, err = rex.exec(command, { timeout = 10 })
    return r and r.stdout, err
  end
  local b, err = rex.session.new_block{ flavor = shell, options = {
    command = command, exit = { on_completion = false }, size = { columns = 400, rows = 100 } } }
  if not b then return nil, err end
  local text
  for _ = 1, 50 do
    rex.exec({ "/bin/sleep", "0.1" })
    local r = rex.block.call("com.superlogical.terminal", "format", { block_id = b.block_id, trim = true, unwrap = true })
    text = r and r.content or ""
    if text:find("\nend%s*$") then break end
  end
  rex.call("block.close", { session_id = ctx.session_id, block_id = b.block_id })
  return text
end

-- Rex runs this without its own command in PATH on some machines.
local whoami = [[
PATH="$PATH:$HOME/bin:/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS"
PATH="$PATH:$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS"
exec rex client inspect "$1" --json
]]

-- This app, as the server that has the session knows it: it has another ID there, but the same name.
local function app(ctx)
  local r = rex.exec({ "/bin/sh", "-c", whoami, "desk", ctx.client_id },
    { timeout = 5, env = { REX_CLIENT = false, REX_SESSION = false, REX_BLOCK = false } })
  local ok, me = pcall(rex.json.decode, r and r.stdout or "")
  me = ok and type(me) == "table" and (me.client or me) or {}
  local label, all, mine = me.info and me.info.label, {}, {}
  for _, c in ipairs((rex.call("client.list") or {}).clients or {}) do
    if c.info and c.info.kind == "app" and c.connection_state == "connected" then
      all[#all + 1] = c.client_id
      if label and c.info.label == label then mine[#mine + 1] = c.client_id end
    end
  end
  return #mine == 1 and mine[1] or #all == 1 and all[1] or nil   -- never someone else's window
end

function M.setup(opts)
  opts = opts or {}
  rex.action{
    name = "desk",
    title = "Open a Desk…",
    description = "A watcher on top, and what it found under it, one key each",
    category = "Desks",
    keywords = "desk watch approve queue inbox replies",
    args = { name = "string?" },
    run = function(ctx, args)
      local text, err = desks(ctx, opts.bin)
      local bin, items, found = (text or ""):match("^%s*([^\n]+)"), {}, {}
      for name, title, session, window, block in ((text or "") .. "\n"):gmatch("([^|\n]+)|([^\n]*)|([^|\n]*)|([^|\n]*)|([^|\n]*)\n") do
        items[#items + 1] = { id = name, title = title, icon = "terminal", detail = window ~= "" and "open" or nil }
        found[name] = { title = title, session = session, window = window, block = block:gsub("%s+$", "") }
      end
      if #items == 0 then
        error(ctx.server and "install the plugin on the machine that has this session too" or "desk: " .. (err or text or "?"), 0)
      end
      local name = args.name
      if not name then
        name = rex.ui.pick{ title = "Open a desk", placeholder = "Desk", items = items }
        if not name then return end
      end
      local desk = found[name]
      if not desk then error('no desk called "' .. name .. '"', 0) end

      -- Show a tab on the app this was run from, with the keys in its bottom pane. From the command line there is none.
      local function show(session, window, block)
        if not ctx.client_id then return end
        rex.session.focus_block{ session_id = session, block_id = block }
        rex.exec({ "/bin/sleep", "0.4" })   -- until the app has heard of both, it shows no tab or its older focus
        local tab = { session_id = session, window_id = window }
        if not ctx.server then return rex.client.queue("session.select", tab) end
        local id = app(ctx)   -- what is queued here only knows this machine's tabs
        if id then rex.call("client.perform", { client_id = id, action = "session.select", args = tab, timeout_ms = 3000 }) end
      end
      if desk.window ~= "" then
        show(desk.session, desk.window, desk.block)
        return { window_id = desk.window }
      end
      local w, failed = rex.session.new_window{
        window_label = desk.title,
        layout = rex.layout.vertical(opts.ratio or 0.62,
          rex.layout.block{ flavor = shell, options = { command = { bin, "watch", name }, exit = { on_completion = false } } },
          rex.layout.block{ flavor = shell, options = { command = { bin, "show", name } } }),
      }
      if failed then error(failed, 0) end
      show(ctx.session_id, w.window_id, w.block_ids[2])
      return { window_id = w.window_id, block_ids = w.block_ids }
    end,
  }
end

return M
