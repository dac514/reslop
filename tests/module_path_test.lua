--[[
  Module path. Run with `just test tests/module_path_test.lua`.
  main.lua adds `bundle_path .. "<pattern>;"` entries to package.path, and
  `just test` (scripts/renoise.py) puts its own bundle patterns in LUA_PATH.
  The two lists must match, or a `require` can pass the tests and fail inside
  Renoise. `?/init.lua` must be one of them, so that a folder can be a module.
]]

local t = require "tests.helper"

local bundle = os.getenv "XRNX_BUNDLE"
local lua_path = os.getenv "LUA_PATH"
if
  not t.check(bundle and lua_path, "XRNX_BUNDLE and LUA_PATH are set (run it with `just test`)")
then
  t.done()
end
---@cast bundle string
---@cast lua_path string

---The patterns main.lua adds, in order, from its `package.path = ...` line.
---@return string[]
local function main_patterns()
  local f = assert(io.open(bundle .. "/main.lua", "rb"))
  local source = f:read "*a"
  f:close()
  local line = source:match "\npackage%.path = ([^\n]*)"
  assert(line, "main.lua has no `package.path = ...` line")
  local found = {}
  for pattern in line:gmatch 'bundle_path %.%. "([^"]*);"' do
    found[#found + 1] = pattern
  end
  return found
end

---The bundle patterns the test runner put in LUA_PATH, in order, with `/` separators.
---@return string[]
local function runner_patterns()
  local found = {}
  for entry in lua_path:gmatch "[^;]+" do
    if entry:sub(1, #bundle) == bundle then
      -- Drop the bundle folder and the separator after it (`/` or `\`).
      found[#found + 1] = (entry:sub(#bundle + 2):gsub("\\", "/"))
    end
  end
  return found
end

local main, runner = main_patterns(), runner_patterns()
t.check(#main > 0, "main.lua adds bundle patterns to package.path")
t.eq(
  table.concat(main, ";"),
  table.concat(runner, ";"),
  "main.lua and the test runner use the same patterns"
)
t.check(table.concat(main, ";"):find("?/init.lua", 1, true), "main.lua lets a folder be a module")

t.done()
