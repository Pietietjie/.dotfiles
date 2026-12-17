local env = {}
local l = require('pietietjie.loggers')
local sqlite = require("sqlite")

env.db = sqlite({
  uri = '~/.local/share/nvim/databases/nvim_env.sqlite3',
  env = {
    name = { "text", unique = true, primary = true, },
    value = "text"
  }
})
local env_tbl = env.db.env

env.lsp = {
  PHP = "lsp.PHP",
  GO = "lsp.GO",
  SQL = "lsp.SQL",
}

env.lspEnabled = function(name)
  entry = env_tbl:where({ name = name })
  return entry and entry.value == "true"
end
env.lspUpdate = function(name, value)
  if env_tbl:where({ name = name }) then
    env_tbl:update({
      where = { name = name },
      set = { value = value },
    })
  else
    env_tbl:insert({
      name = name,
      value = value
    })
  end
end

return env
