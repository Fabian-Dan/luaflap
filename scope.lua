--[[
See Copyright Notice in main.lua
]]

local Scope = {}
Scope.__index = Scope

function Scope:stringify(indentation)
  local string = ""

  for key, value in pairs(self._environment) do
    string = string .. string.rep(" ", indentation) .. tostring(key) .. " = " .. tostring(value) .. "\n"
  end

  return string
end

function Scope.new(parent)
  return setmetatable({
    _environment = {},
    _parent = parent,
  }, Scope)
end

function Scope:create(name, value)
  self._environment[name] = value
end

function Scope:set(name, value)
  local success = pcall(function()
    self:get(name)
  end)
  if not success then
    error("LuaFlap: Scope: Failed to set \"" ..
      tostring(name) .. "\" to \"" .. tostring(value) .. "\", because \"" .. tostring(name) .. "\" could NOT be found")
  end

  local top = self
  while not top._environment[name] do
    top = top._parent
  end
  top._environment[name] = value
end

function Scope:get(name)
  return self._environment[name] or self._parent:get(name)
end

return Scope
