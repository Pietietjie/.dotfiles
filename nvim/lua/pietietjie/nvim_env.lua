local env = {}
local noop = function(...) end
local l = { trace = noop, debug = noop, info = noop, warn = noop, error = noop }
local sqlite = require("sqlite")

env.db = sqlite({
  uri = '~/.local/share/nvim/databases/nvim_env.sqlite3',
  env = {
    path = { "text", unique = true, primary = true, },
    value = "text"
  }
})
local env_tbl = env.db.env
local valueCache = {}
local cmdMap = function(key, fnc, nargs)
  vim.api.nvim_create_user_command(key, fnc, { nargs = nargs or "+" })
end

env.lsp = {
  PHP = {
    path = "lsp.PHP",
    values = { "true", "false" },
    defaultValue = "true"
  },
  GO = {
    path = "lsp.GO",
    values = { "true", "false" },
    defaultValue = "false"
  },
  SQL = {
    path = "lsp.SQL",
    values = { "true", "false" },
    defaultValue = "false"
  },
}

env.logOptions = {
  LOGGING_LEVEL = {
    path = "logs.level",
    values = {},
    defaultValue = "INFO"
  }
}

env.enums = {
  lsp = env.lsp,
  logs = env.logOptions,
}

env.enabled = function(name)
  l.debug('env.enabled name =>', name)
  return env.isEqualTo(name, "true")
end
env.isEqualTo = function(name, value)
  l.debug('env.isEqualTo name & value =>', name, value)
  local entry = env.getValue(name)
  return entry and entry.value == value
end
env.getValue = function(name)
  local enum = env.getEnum(name)
  if not enum then
    l.error('env.getValue name => ' .. name .. ' does not have an enum', env.enums)
    return nil
  end
  l.debug('env.getValue name =>', name)
  local cached = valueCache[enum.path]
  if cached then
    l.debug('env.getValue cache hit =>', enum.path, cached.value)
    return cached.value
  end
  local entry = env_tbl:where({ path = enum.path })
  l.debug('env.getValue entry =>', entry)
  local value = entry and entry.value or nil
  valueCache[enum.path] = { value = value }
  return value
end
env.clearCache = function()
  l.debug('env.clearCache cached paths =>', valueCache)
  valueCache = {}
end
env.getEnum = function(name)
  l.debug("geting enum from name", name)
  for _, enumGroup in pairs(env.enums) do
    l.debug("seeing enum group has the enum of " .. name, enumGroup)
    if enumGroup[name:upper()] then
      return enumGroup[name:upper()]
    end
  end
  return nil
end
env.lspUpdate = function(name, value)
  l.debug('env.lspUpdate (name, value) =>', name, value)
  if env_tbl:where({ path = name }) then
    l.debug('env.lspUpdate run update for ' .. name .. ' - ' .. value)
    env_tbl:update({
      where = { path = name },
      set = { value = value },
    })
  else
    l.debug('env.lspUpdate run insert for ' .. name .. ' - ' .. value)
    env_tbl:insert({
      path = name,
      value = value
    })
  end
  valueCache[name] = { value = value }
end
-- add bindings for enabling/disabling servers for this machine
local getEnvMutatorFunc = function(presetValue, presetEnum)
  local setIfValidEnumValue = function(matchedEnumEntry, value)
    for _, enumValue in pairs(matchedEnumEntry.values) do
      l.debug("Seeing if the value (" .. value .. ") matches the value of " .. enumValue)
      if value == enumValue then
        env.lspUpdate(matchedEnumEntry.path, value)
        return
      end
    end
    l.error("Invalid enum option (" .. value .. ") for path", matchedEnumEntry.values)
  end
  local setEnvWithEnumChecks = nil
  if presetEnum ~= nil then
    setEnvWithEnumChecks = function(name, value)
      l.debug("setEnvValue options w/ presetEnum", presetEnum)
      if presetEnum[name:upper()] then
        setIfValidEnumValue(presetEnum[name:upper()], value)
      else
        l.error(name .. " is an invalid enum entry see table for the available enums", presetEnum)
      end
    end
  else
    setEnvWithEnumChecks = function(name, value)
      l.debug("setEnvValue options w/ no presetEnum", env.enums)
      local enum = env.getEnum(name)
      if enum then
        setIfValidEnumValue(enum, value)
      else
        l.error(name .. " is an invalid enum entry see table for the available enums", env.enums)
      end
    end
  end
  if presetValue ~= nil then
    return function(opts)
      l.debug("setEnvValue options w/ presetValue", opts)
      if not opts.fargs[1] then
        l.error("Need an env option to enable see table for valid options", presetEnum or env.enums)
      end
      for _, name in ipairs(opts.fargs) do
        setEnvWithEnumChecks(name, presetValue)
      end
    end
  else
    return function(opts)
      l.debug("setEnvValue options", opts)
      if #opts.fargs ~= 2 then
        l.error("Need an env option followed by a value. See table for env options", presetEnum or env.enums)
      end
      setEnvWithEnumChecks(opts.fargs[1], opts.fargs[2])
    end
  end
end


env.setup = function(opts)
  l = opts.logger

  env.logOptions.LOGGING_LEVEL.values = l.levels

  local stored = env_tbl:where({ path = env.logOptions.LOGGING_LEVEL.path })
  l.set_log_level(stored and stored.value or env.logOptions.LOGGING_LEVEL.defaultValue, true)

  cmdMap('LspEnable', getEnvMutatorFunc("true", env.lsp))
  cmdMap('LspDisable', getEnvMutatorFunc("false", env.lsp))
  cmdMap('EnvLspEnable', getEnvMutatorFunc("true", env.lsp))
  cmdMap('EnvLspDisable', getEnvMutatorFunc("false", env.lsp))
  cmdMap('EnvSet', getEnvMutatorFunc(), "+")
  cmdMap('EnvShowCurrentValues', function()
    local mappedTblValues = {}
    for _, enumGroup in pairs(env.enums) do
      for _, enum in pairs(enumGroup) do
        mappedTblValues[enum.path] = enum.defaultValue
      end
    end

    local tblValues = env_tbl:get({ select = { "path", "value" } })
    for _, tblValue in ipairs(tblValues) do
      mappedTblValues[tblValue.path] = tblValue.value
    end
    l.info(mappedTblValues)
  end, 0)
  cmdMap('EnvClearCache', env.clearCache, 0)

  return env
end

return env
