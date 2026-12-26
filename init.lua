-- rex-desk: "Open a Desk…" in Rex's command palette (⇧⌘P).
-- A tab with a watcher on top and, under it, what it found: y, n, s or u.
--
-- In ~/.config/rex/init.lua, with this folder in ~/.config/rex/plugins/desk:
--   require("plugins.desk").setup()
-- A key for one desk: rex.bind("shift+cmd+r", "desk", { name = "replies" })

local M = {}

local shell = "com.superlogical.terminal.shell"

function M.setup(opts)
  opts = opts or {}
  local config = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
  local bin = opts.bin or (config .. "/rex/plugins/desk/bin/desk")   -- a plugin can't ask Rex where it is

  rex.action{
    name = "desk",
    title = "Open a Desk…",
    description = "A watcher on top, and what it found under it, one key each",
    category = "Desks",
    keywords = "desk watch approve queue inbox replies",
    args = { name = "string?" },
    run = function(ctx, args)
      local r, err = rex.exec({ bin, "ls" }, { timeout = 10 })
      if not (r and r.ok) then error("desk: " .. ((r and r.stderr) or err or "?"), 0) end
      local items, desks = {}, {}
      for name, title, session, window in r.stdout:gmatch("([^\t\n]+)\t([^\t\n]*)\t([^\t\n]*)\t([^\t\n]*)") do
        items[#items + 1] = { id = name, title = title, icon = "terminal", detail = window ~= "" and "open" or nil }
        desks[name] = { title = title, session = session, window = window }
      end
      local name = args.name
      if not name then
        name = rex.ui.pick{ title = "Open a desk", placeholder = "Desk", items = items }
        if not name then return end
      end
      local desk = desks[name]
      if not desk then error('no desk called "' .. name .. '"', 0) end

      -- Show a tab on the app this was run from. From the command line there is none.
      local function show(session, window)
        if not ctx.client_id then return end
        rex.client.queue("session.select", { session_id = session, window_id = window })
        rex.client.queue("pane.focus", { direction = "down", wrap = false })   -- the keys are down there
      end
      if desk.window ~= "" then
        show(desk.session, desk.window)
        return { window_id = desk.window }
      end
      local w, failed = rex.session.new_window{
        window_label = desk.title,
        layout = rex.layout.vertical(opts.ratio or 0.62,
          rex.layout.block{ flavor = shell, options = { command = { bin, "watch", name }, exit = { on_completion = false } } },
          rex.layout.block{ flavor = shell, options = { command = { bin, "show", name } } }),
      }
      if failed then error(failed, 0) end
      rex.exec({ "/bin/sleep", "0.4" })   -- the app can't show a tab it hasn't heard of yet
      show(ctx.session_id, w.window_id)
      return { window_id = w.window_id, block_ids = w.block_ids }
    end,
  }
end

return M
