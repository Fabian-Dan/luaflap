--[[
See Copyright Notice in main.lua
]]

local Token = {}
Token.__index = Token

function Token.__tostring(self)
  return self.kind .. "(" .. self.value .. ") " .. tostring(self.location)
end

function Token.new(kind, value, location)
  return setmetatable({
    kind = kind,
    value = value,
    location = location,
  }, Token)
end

return Token
