--[[
See Copyright Notice in main.lua
]]

local Location = require("location")
local Token = require("token")

local Lexer = {}
Lexer.__index = Lexer

function Lexer.new()
  local self = setmetatable({ code = "" }, Lexer)
  self:prepare()
  return self
end

function Lexer:prepare()
  self.i = 1
  self.line = 1
  self.column = 1
  self.tokens = {}
end

local single_char = {
  ["["] = "bracket_open",
  ["]"] = "bracket_close",
  ["("] = "parenthesis_open",
  [")"] = "parenthesis_close",
  ["<"] = "angle_bracket_open",
  [">"] = "angle_bracket_close",
  [","] = "comma",
  [":"] = "colon",
  ["{"] = "brace_open",
  ["}"] = "brace_close",
  ["+"] = "plus",
  ["-"] = "minus",
  ["*"] = "star",
  ["/"] = "slash",
}

local keywords = {
  ["f64"] = "f64",
  ["str"] = "string",
  ["any"] = "any",
  ["ret"] = "return",
}

function Lexer:tokenize()
  self:prepare()

  while self:peek() do
    local c = self:peek()
    if not c then
      break
    end

    if c == ";" then
      local line = self.line
      local new_line = line
      while self:peek() and new_line == line do
        self:next()
        new_line = self.line
      end

      goto continue
    end

    if single_char[c] then
      table.insert(self.tokens, Token.new(
        single_char[c],
        c,
        Location.new(
          self.line, self.line,
          self.column, self.column
        )
      ))

      self:next()
      goto continue
    end

    if c == "\"" then
      local line_start = self.line
      local column_start = self.column

      local line_end = line_start
      local column_end = column_start

      self:next()

      local value = ""
      while self:peek() and self:peek() ~= "\"" do
        value = value .. self:peek()
        line_end = self.line + 1
        column_end = self.column + 1
        self:next()
      end

      self:next()

      table.insert(self.tokens, Token.new(
        "string",
        value,
        Location.new(
          line_start, line_end,
          column_start, column_end
        )
      ))

      goto continue
    end

    if c:match("%d") then
      local value = c
      local line_start = self.line
      local column_start = self.column

      local line_end = line_start
      local column_end = column_start
      self:next()

      while self:peek() and self:peek():match("%d") do
        value = value .. self:peek()
        line_end = self.line
        column_end = self.column
        self:next()
      end

      if self:peek() and self:peek() == "." then
        value = value .. self:peek()
        line_end = self.line
        column_end = self.column
        self:next()

        if not self:peek() or not self:peek():match("%d") then
          error("LuaFlap: Lexer: A digit or more must go after the dot \"" ..
            c .. "\" at line " .. line_start .. "-" .. line_end .. ", column " .. column_start .. "-" .. column_end)
        end

        while self:peek() and self:peek():match("%d") do
          value = value .. self:peek()
          line_end = self.line
          column_end = self.column
          self:next()
        end
      end

      table.insert(self.tokens, Token.new(
        "numeric_literal",
        value,
        Location.new(
          line_start, line_end,
          column_start, column_end
        )
      ))

      goto continue
    end

    if c:match("[%l%u_]") then
      local value = c
      local line_start = self.line
      local column_start = self.column

      local line_end = line_start
      local column_end = column_start
      self:next()

      while self:peek() and self:peek():match("[%l%u%d_]") do
        value = value .. self:peek()
        line_end = self.line
        column_end = self.column
        self:next()
      end

      table.insert(self.tokens, Token.new(
        keywords[value] or "identifier",
        value,
        Location.new(
          line_start, line_end,
          column_start, column_end
        )
      ))

      goto continue
    end

    if c:match("%s") then
      self:next()
      goto continue
    end

    error("LuaFlap: Lexer: Unexpected character \"" .. c .. "\" at line " .. self.line .. ", column " .. self.column)
    ::continue::
  end
end

function Lexer:peek()
  if self.i > #self.code then return nil end
  return self.code:sub(self.i, self.i)
end

function Lexer:next()
  local c = self:peek()
  if not c then return nil end

  if c == "\n" then
    self.line = self.line + 1
    self.column = 1
  else
    self.column = self.column + 1
  end

  self.i = self.i + 1
  return c
end

return Lexer
