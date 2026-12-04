local M = {}

function M.load(name)
  local mod = require("nightfox.palette." .. name:gsub("-", "_"))
  return mod.palette
end

return M
