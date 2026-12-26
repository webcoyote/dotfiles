-- New Tab in Current Directory (cmd+t)
--
-- Opens a new tab in the directory of the focused terminal, and switches to it.
--
-- The directory comes from the first of these that Rex can read:
--
--   1. The foreground program's working directory (e.g. a shell, or `claude`).
--   2. Its parent processes' working directories, nearest first. This covers
--      programs that run as another account, such as `sv2 claude`: Rex can't
--      read the sandboxed process, but it can read the `sv2` that launched it.
--   3. The directory the shell last reported with OSC 7 (see below).
--   4. The working directory of the shell the terminal started.
--
-- Optional: OSC 7 lets the shell report its directory to Rex directly. It is
-- only a fallback here, but other Rex features use it too. For zsh, add this
-- to ~/.zshrc:
--
--   # emit OSC 7 directory updates so rex can discover PWD
--   __rex_osc7() {
--     emulate -L zsh
--     local LC_ALL=C url= ch hex i
--     for (( i = 1; i <= ${#PWD}; i++ )); do
--       ch=${PWD[i]}
--       if [[ $ch == [A-Za-z0-9/._~-] ]]; then
--         url+=$ch
--       else
--         printf -v hex '%%%02X' "'$ch"
--         url+=$hex
--       fi
--     done
--     printf '\e]7;file://%s%s\a' "${HOST:-$(hostname)}" "$url"
--   }
--   autoload -Uz add-zsh-hook
--   add-zsh-hook chpwd __rex_osc7
--   __rex_osc7
--
-- The chpwd hook reports each `cd`. The final call reports the starting
-- directory when the shell launches. The loop percent-encodes the path
-- (a space becomes %20), as OSC 7 file:// URLs require; the action below
-- decodes it again.

local TERMINAL = "com.superlogical.terminal"

local function nonempty(s)
  return type(s) == "string" and s ~= ""
end

-- The directory from OSC 7: a file:// URL or a plain path.
local function reported_dir()
  local res = rex.block.call(TERMINAL, "pwd", {})
  if not (res and nonempty(res.pwd)) then return nil end
  local dir = res.pwd
  if dir:match("^file://") then
    -- Strip the scheme and host, then decode %XX escapes (e.g. %20 for a space).
    dir = dir:gsub("^file://[^/]*", "")
    dir = dir:gsub("%%(%x%x)", function(hex)
      return string.char(tonumber(hex, 16))
    end)
  end
  return nonempty(dir) and dir or nil
end

-- Set to true to write each step to the server log (`rex server logs --follow`).
local DEBUG = false

local function debug(fmt, ...)
  if DEBUG then rex.log("info", "new_tab_inherit_cwd: " .. string.format(fmt, ...)) end
end

local function current_dir()
  local proc, perr = rex.block.call(TERMINAL, "process", {})
  debug("process err=%s json=%s", tostring(perr),
    proc and rex.json.encode(proc) or "nil")
  proc = proc or {}

  -- 1. The foreground program.
  if proc.foreground and nonempty(proc.foreground.cwd) then
    debug("using foreground cwd %s", proc.foreground.cwd)
    return proc.foreground.cwd
  end

  -- 2. Its parents, nearest first.
  for _, p in ipairs(proc.ancestors or {}) do
    if nonempty(p.cwd) then
      debug("using ancestor %s cwd %s", tostring(p.name), p.cwd)
      return p.cwd
    end
  end

  -- 3. OSC 7.
  local dir = reported_dir()
  debug("osc7 dir=%s", tostring(dir))
  if dir then return dir end

  -- 4. The terminal's own shell.
  if proc.child and nonempty(proc.child.cwd) then
    debug("using child cwd %s", proc.child.cwd)
    return proc.child.cwd
  end
  debug("no directory found")
  return nil
end

rex.action({
  name = "new_tab_inherit_cwd",
  title = "New Tab in Current Directory",
  run = function(ctx, args)
    debug("ctx session=%s block=%s client=%s origin=%s", tostring(ctx.session_id),
      tostring(ctx.block_id), tostring(ctx.client_id), tostring(ctx.origin))
    local options = {}
    local dir = current_dir()
    if dir then options.cwd = dir end

    local w, err = rex.session.new_window({
      layout = rex.layout.block({
        flavor = TERMINAL .. ".shell",
        options = options,
      }),
    })
    if err ~= nil then error(err, 0) end
    debug("created window %s", tostring(w.window_id))

    -- Make it the active window on the server explicitly.
    local _, ferr = rex.session.focus_window({ window_id = w.window_id })
    debug("focus_window err=%s", tostring(ferr))

    -- The app keeps its own selected tab, so ask it to show the new one.
    -- Queued app actions run as soon as this function returns, which can be
    -- before the app has heard about the new tab, so the switch finds nothing
    -- to show. Wait briefly first; Rex keeps handling events meanwhile.
    rex.exec({ "/bin/sleep", "0.2" })

    rex.client.queue("session.select", {
      session_id = ctx.session_id,
      window_id = w.window_id,
    })
  end,
})

rex.bind("cmd+t", "new_tab_inherit_cwd")
