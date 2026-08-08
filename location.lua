--[[
See Copyright Notice in main.lua
]]

local Location = {}
Location.__index = Location

function Location.__tostring(self)
  return
      "at line " ..
      self.line_start .. "-" .. self.line_end ..
      ", column " .. self.column_start .. "-" .. self.column_end
end

function Location.new(line_start, line_end, column_start, column_end)
  return setmetatable({
    line_start = line_start or 1,
    line_end = line_end or 1,
    column_start = column_start or 1,
    column_end = column_end or 1,
  }, Location)
end

function Location:set_start(location)
  self.line_start = location.line_start
  self.column_start = location.column_start
end

function Location:set_end(location)
  self.line_end = location.line_end
  self.column_end = location.column_end
end

return Location
