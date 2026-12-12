-- Exercise the launcher callbacks with a small menu and recorded command calls.
local calls, results = 0, {}
local entries = {
  { id = "tools", title = "Tools", menu = true },
  { id = "tools.health", title = "System health", parent = "tools", sub = "Backup status" },
  { id = "tools.hidden", title = "Hidden", parent = "tools", when = true },
}
launcher = { setResults = function(_, rows) results = rows end }
noctalia = {
  expandPath = function(path) return path end,
  readFileAsync = function(_, done) done("") end,
  json = { decode = function() return entries end },
  fuzzyScore = function(needle, text)
    if string.find(text, needle, 1, true) then return 1 end
  end,
  runAsync = function(argv, done)
    assert(argv[1] == "sysmenu" and argv[2] == "hidden")
    calls = calls + 1
    done({ stdout = "tools.hidden\n", exitCode = 0 })
  end,
}
dofile(arg[1])
onQuery("tools ")
assert(#results == 1 and results[1].id == "tools.health")
local before = calls
for _, query in ipairs({ "tools B", "tools Ba", "tools Backup" }) do
  onQuery(query)
  assert(#results == 1 and results[1].id == "tools.health")
end
assert(calls == before, "typing triggered a command")
