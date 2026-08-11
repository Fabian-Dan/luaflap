--[[
See Copyright Notice in main.lua
]]

local Location = require("location")
local Node = require("node")

local Parser = {}
Parser.__index = Parser

function Parser.new()
  local self = setmetatable({ tokens = {} }, Parser)
  self:prepare()
  return self
end

function Parser:prepare()
  self.i = 1
  local location = Location.new()
  if self.tokens and #self.tokens > 0 then
    location:set_start(self.tokens[1].location)
    location:set_end(self.tokens[#self.tokens].location)
  end
  self.program = Node.program(location)
end

function Parser:parse()
  self:prepare()

  while self:peek() do
    table.insert(self.program.statements, self:parse_statement())
  end
end

function Parser:parse_statement()
  local return_statement = self:parse_return_statement()
  if return_statement then return return_statement end

  local function_declaration = self:parse_function_declaration()
  if function_declaration then return function_declaration end

  local variable_declaration = self:parse_variable_declaration()
  if variable_declaration then return variable_declaration end

  local call_and_member_statement = self:parse_call_and_member_statement()
  if call_and_member_statement then return call_and_member_statement end

  local expression_statement = self:parse_expression_statement()
  if expression_statement then return expression_statement end

  local token = self:peek()
  if token then
    error("LuaFlap: Parser: Expected statement at \"" .. tostring(token) .. "\"")
  else
    error("LuaFlap: Parser: Expected statement at the end")
  end
end

function Parser:parse_return_statement()
  local keyword = self:expect("return")
  if not keyword then
    return nil
  end

  local primary = self:try_parse_primary()
  while self:peek() ~= keyword do
    self.i = self.i - 1
  end
  self:next()

  if not primary then
    return Node.return_statement(
      nil,
      keyword.location
    )
  end
  local expression = self:parse_expression()
  local location = Location.new()
  location:set_start(keyword.location)
  location:set_end(expression.location)
  return Node.return_statement(
    expression,
    location
  )
end

function Parser:parse_function_declaration()
  local name = self:expect("identifier")
  if not name then
    return nil
  end

  local first = self:peek()
  if first.kind ~= "identifier" and first.kind ~= "brace_open" and first.kind ~= "colon" then
    self.i = self.i - 1
    return nil
  end

  local parameters = {}
  while self:peek() and (self:peek().kind ~= "brace_open" and self:peek().kind ~= "colon") do
    local name = self:expect("identifier")
    if not name then
      error("LuaFlap: Parser: Expected parameter name " .. tostring(self:peek().location))
    end

    local type = self:parse_type()
    if not type then
      error("LuaFlap: Parser: Expected type for parameter " .. tostring(name))
    end

    local location = Location.new()
    location:set_start(name.location)
    location:set_end(type.location)
    table.insert(parameters, Node.identifier(
      name.value,
      { type },
      location
    ))
  end
  local open = self:next()
  local return_type = Node.type_primitive("nil", open.location)
  if open.kind == "colon" then
    return_type = self:parse_type()

    open = self:expect("brace_open")
    if not open then
      error("LuaFlap: Parser expected opening brace at \"" .. tostring(self:peek().location) .. "\"")
    end
  end

  local statements = {}
  while self:peek() and self:peek().kind ~= "brace_close" do
    table.insert(statements, self:parse_statement())
  end
  local close = self:next()

  local location = Location.new()
  location:set_start(name.location)
  location:set_end(close.location)
  return Node.function_declaration(
    name.value,
    parameters,
    return_type,
    Node.scope_statement(statements, Location.new(
      open.line_start, close.line_end,
      open.column_start, close.column_end
    )),
    location
  )
end

function Parser:parse_variable_declaration()
  local name = self:expect("identifier")
  if not name then
    return nil
  end

  local type = self:parse_type()
  if not type then
    while self:peek() ~= name do
      self.i = self.i - 1
    end
    return nil
  end

  local primary = self:try_parse_primary()
  if not primary then
    while self:peek() ~= name do
      self.i = self.i - 1
    end
    return nil
  end

  while (not self:peek()) or ((self:peek().location.line_end ~= type.location.line_end) or (self:peek().location.column_end ~= type.location.column_end)) do
    self.i = self.i - 1
  end
  self.i = self.i + 1

  local expression = self:parse_expression()
  local location = Location.new()
  location:set_start(name.location)
  location:set_end(expression.location)
  return Node.variable_declaration(
    name.value,
    type,
    expression,
    location
  )
end

function Parser:parse_call_and_member_statement()
  local name = self:expect("identifier")
  if not name then
    return nil
  end

  local open = self:peek()
  if not open or (open.kind ~= "angle_bracket_open" and open.kind ~= "bracket_open") then
    self.i = self.i - 1
    return nil
  end

  self.i = self.i - 1

  local expression = self:parse_call_and_member_expressions()
  if not expression then
    error("LuaFlap: Parser: Expected a call and/or member expression or more at \"" .. tostring(self:peek()) .. "\"")
  end
  if expression.kind == "call_expression" then
    return Node.expression_statement(
      expression,
      expression.location
    )
  end

  local value = self:parse_expression()
  local location = Location.new()
  location:set_start(name.location)
  location:set_end(value.location)
  return Node.expression_statement(
    Node.assignment_expression(
      expression,
      value,
      location
    ),
    location
  )
end

function Parser:parse_call_and_member_expressions()
  local name = self:expect("identifier")
  if not name then return nil end

  local open = self:peek()
  if not open or (open.kind ~= "angle_bracket_open" and open.kind ~= "bracket_open") then
    self.i = self.i - 1
    return nil
  end

  local top = Node.identifier(
    name.value,
    {},
    name.location
  )
  while self:peek() and (self:peek().kind == "angle_bracket_open" or self:peek().kind == "bracket_open") do
    if self:peek().kind == "angle_bracket_open" then
      self:next()

      local arguments = {}
      while self:peek() and self:peek().kind ~= "angle_bracket_close" do
        table.insert(arguments, self:parse_expression())
        local comma = self:expect("comma")
        if not comma and (self:peek() and self:peek().kind ~= "angle_bracket_close") then
          error("LuaFlap: Parser: Expected comma at \"" .. tostring(self:peek()) .. "\"")
        end
      end
      local close = self:next()

      local location = Location.new()
      location:set_start(top.location)
      location:set_end(close.location)
      top = Node.call_expression(
        top,
        arguments,
        location
      )
    else
      self:next()

      local expression = self:parse_expression()
      local close = self:expect("bracket_close")
      if not close then
        error("LuaFlap: Parser: Expected closing bracket at \"" .. tostring(self:peek()) .. "\"")
      end
      local location = Location.new()
      location:set_start(top.location)
      location:set_end(close.location)
      top = Node.member_expression(
        top,
        expression,
        location
      )
    end
  end

  return top
end

function Parser:parse_expression_statement()
  local name = self:expect("identifier")
  if not name then
    return nil
  end

  local expression = self:parse_expression()
  local location = Location.new()
  location:set_start(name.location)
  location:set_end(expression.location)
  return Node.expression_statement(
    Node.assignment_expression(
      Node.identifier(
        name.value,
        {},
        name.location
      ),
      expression,
      location
    ),
    location
  )
end

function Parser:parse_type()
  local function expect_primitive()
    return self:expect({ "f64", "string", "any", "identifier" })
  end

  local type = expect_primitive()
  if type then
    return Node.type_primitive(
      type.value,
      type.location
    )
  end

  local open = self:expect("bracket_open")
  if not open then
    return nil
  end

  type = expect_primitive()
  if not type then
    return nil
  end

  local close = self:expect("bracket_close")
  if not close then
    return nil
  end

  local location = Location.new()
  location:set_start(open.location)
  location:set_end(close.location)
  return Node.type_list(
    Node.type_primitive(
      type.value,
      type.location
    ),
    location
  )
end

function Parser:parse_expression()
  return self:parse_additive()
end

function Parser:parse_additive()
  local left = self:parse_multiplicative()

  while self:peek() do
    local operation = self:expect({ "plus", "minus" })
    if not operation then break end

    local right = self:parse_multiplicative()
    local location = Location.new()
    location:set_start(left.location)
    location:set_end(right.location)
    left = Node.binary_expression(
      operation.kind == "plus" and "addition" or "subtraction",
      left,
      right,
      location
    )
  end

  return left
end

function Parser:parse_multiplicative()
  local left = self:parse_primary()

  while self:peek() do
    local operation = self:expect({ "star", "slash" })
    if not operation then break end

    local right = self:parse_primary()
    local location = Location.new()
    location:set_start(left.location)
    location:set_end(right.location)
    left = Node.binary_expression(
      operation.kind == "star" and "multiplication" or "division",
      left,
      right,
      location
    )
  end

  return left
end

function Parser:parse_primary()
  local result = self:try_parse_primary()
  if result then return result end

  local token = self:peek()
  if token then
    error("LuaFlap: Parser: Expected primary at \"" .. tostring(token) .. "\"")
  else
    error("LuaFlap: Parser: Expected primary at the end")
  end
end

function Parser:try_parse_primary()
  local token = self:expect({ "numeric_literal", "string" })
  if token then
    return Node.literal(
      token.value,
      token.kind == "numeric_literal" and "numeric" or "string",
      token.location
    )
  end

  token = self:expect("parenthesis_open")
  if token then
    local expression = self:parse_expression()
    local close = self:expect("parenthesis_close")
    if not close then
      error("LuaFlap: Expected closing parenthesis at \"" .. tostring(self:peek()) .. "\"")
    end

    return expression
  end

  token = self:peek()
  if token and token.kind == "identifier" then
    local expression = self:parse_call_and_member_expressions()
    if expression then
      return expression
    end
  end

  token = self:expect("identifier")
  if token then
    return Node.identifier(
      token.value,
      {},
      token.location
    )
  end

  token = self:expect("bracket_open")
  if token then
    local expressions = {}
    while self:peek() and self:peek().kind ~= "bracket_close" do
      table.insert(expressions, self:parse_expression())
      local comma = self:expect("comma")
      if not comma and (self:peek() and self:peek().kind ~= "bracket_close") then
        error("LuaFlap: Parser: Expected comma at \"" .. tostring(self:peek().location) .. "\"")
      end
    end
    local close = self:next()

    local location = Location.new()
    location:set_start(token.location)
    location:set_end(close.location)
    return Node.list_expression(
      expressions,
      location
    )
  end

  return nil
end

function Parser:expect(kinds, values)
  local token = self:peek()
  if not token then return nil end

  if type(kinds) == "string" then
    if kinds == token.kind then
      self:next()
      return token
    end
  elseif type(kinds) == "table" then
    for _, kind in ipairs(kinds) do
      if kind == token.kind then
        self:next()
        return token
      end
    end
  end

  if type(values) == "string" then
    if values == token.value then
      self:next()
      return token
    end
  elseif type(values) == "table" then
    for _, value in ipairs(values) do
      if value == token.value then
        self:next()
        return token
      end
    end
  end

  return nil
end

function Parser:next()
  local token = self:peek()
  self.i = token and (self.i + 1) or self.i
  return token
end

function Parser:peek_by(amount)
  local new_index = self.i + amount
  if new_index > #self.tokens then return nil end
  return self.tokens[new_index]
end

function Parser:peek()
  return self:peek_by(0)
end

return Parser
