--[[
See Copyright Notice in main.lua
]]

local Node = {}
Node.__index = Node

function Node:ast(indentation)
  local increase_amount = 2

  local str = string.rep(" ", indentation)

  if self.kind == "program" then
    str = str .. self.kind .. " " .. tostring(self.location) .. "\n"
    for _, statement in ipairs(self.statements) do
      str = str .. statement:ast(indentation + increase_amount)
    end
  elseif self.kind == "function_declaration" then
    str = str .. self.kind .. "(" .. self.name .. ") " .. tostring(self.location) .. "\n"
    for _, parameter in ipairs(self.parameters) do
      str = str .. parameter:ast(indentation + increase_amount)
    end
    str = str .. string.rep(" ", indentation + increase_amount) .. "returns ->\n"
    str = str .. self.return_type:ast(indentation + increase_amount)
    str = str .. self.scope:ast(indentation + increase_amount)
  elseif self.kind == "scope_statement" then
    str = str .. self.kind .. " " .. tostring(self.location) .. "\n"
    for _, statement in ipairs(self.statements) do
      str = str .. statement:ast(indentation + increase_amount)
    end
  elseif self.kind == "return_statement" then
    str = str .. self.kind .. " " .. tostring(self.location) .. "\n"
    if self.expression then
      str = str .. self.expression:ast(indentation + increase_amount)
    end
  elseif self.kind == "variable_declaration" then
    str = str .. self.kind .. "(" .. self.name .. ") " .. tostring(self.location) .. "\n"
    str = str .. self.type:ast(indentation + increase_amount)
    str = str .. self.expression:ast(indentation + increase_amount)
  elseif self.kind == "expression_statement" then
    str = str .. self.kind .. " " .. tostring(self.location) .. "\n"
    str = str .. self.expression:ast(indentation + increase_amount)
  elseif self.kind == "assignment_expression" then
    str = str .. self.kind .. " " .. tostring(self.location) .. "\n"
    if self.left then
      str = str .. self.left:ast(indentation + increase_amount)
    end
    if self.right then
      str = str .. self.right:ast(indentation + increase_amount)
    end
  elseif self.kind == "call_expression" then
    str = str .. self.kind .. " " .. tostring(self.location) .. "\n"
    str = str .. self.callee:ast(indentation + increase_amount)
    for _, argument in ipairs(self.arguments) do
      str = str .. argument:ast(indentation + increase_amount)
    end
  elseif self.kind == "member_expression" then
    str = str .. self.kind .. " " .. tostring(self.location) .. "\n"
    str = str .. self.object:ast(indentation + increase_amount)
    str = str .. self.expression:ast(indentation + increase_amount)
  elseif self.kind == "list_expression" then
    str = str .. self.kind .. " " .. tostring(self.location) .. "\n"
    for _, expression in ipairs(self.expressions) do
      str = str .. expression:ast(indentation + increase_amount)
    end
  elseif self.kind == "binary_expression" then
    str = str .. self.kind .. "(" .. self.operation .. ") " .. tostring(self.location) .. "\n"
    if self.left then
      str = str .. self.left:ast(indentation + increase_amount)
    end
    if self.right then
      str = str .. self.right:ast(indentation + increase_amount)
    end
  elseif self.kind == "identifier" then
    str = str .. self.kind .. "(" .. self.value .. ") " .. tostring(self.location) .. "\n"
    for _, expression in ipairs(self.expressions) do
      str = str .. expression:ast(indentation + increase_amount)
    end
  elseif self.kind == "literal" then
    str = str .. self.kind .. "(" .. self.value .. ": " .. self.type .. ") " .. tostring(self.location) .. "\n"
  elseif self.kind == "type_list" then
    str = str .. self.kind .. " " .. tostring(self.location) .. "\n"
    str = str .. self.type:ast(indentation + increase_amount)
  elseif self.kind == "type_primitive" then
    str = str .. self.kind .. "(" .. self.value .. ") " .. tostring(self.location) .. "\n"
  else
    error("LuaFlap: Node: Can NOT stringify the AST because of unexpected node of kind \"" .. self.kind .. "\"")
  end

  return str
end

function Node.program(location)
  return setmetatable({
    kind = "program",
    statements = {},
    location = location,
  }, Node)
end

function Node.function_declaration(name, parameters, return_type, scope_statement, location)
  return setmetatable({
    kind = "function_declaration",
    name = name,
    parameters = parameters,
    return_type = return_type,
    scope = scope_statement,
    location = location,
  }, Node)
end

function Node.scope_statement(statements, location)
  return setmetatable({
    kind = "scope_statement",
    statements = statements,
    location = location,
  }, Node)
end

function Node.return_statement(expression, location)
  return setmetatable({
    kind = "return_statement",
    expression = expression,
    location = location,
  }, Node)
end

function Node.variable_declaration(name, type, expression, location)
  return setmetatable({
    kind = "variable_declaration",
    name = name,
    type = type,
    expression = expression,
    location = location,
  }, Node)
end

function Node.expression_statement(expression, location)
  return setmetatable({
    kind = "expression_statement",
    expression = expression,
    location = location,
  }, Node)
end

function Node.assignment_expression(left, right, location)
  return setmetatable({
    kind = "assignment_expression",
    left = left,
    right = right,
    location = location,
  }, Node)
end

function Node.call_expression(callee, arguments, location)
  return setmetatable({
    kind = "call_expression",
    callee = callee,
    arguments = arguments,
    location = location,
  }, Node)
end

function Node.member_expression(object, expression, location)
  return setmetatable({
    kind = "member_expression",
    object = object,
    expression = expression,
    location = location,
  }, Node)
end

function Node.list_expression(expressions, location)
  return setmetatable({
    kind = "list_expression",
    expressions = expressions,
    location = location,
  }, Node)
end

function Node.binary_expression(operation, left, right, location)
  return setmetatable({
    kind = "binary_expression",
    operation = operation,
    left = left,
    right = right,
    location = location,
  }, Node)
end

function Node.identifier(value, expressions, location)
  return setmetatable({
    kind = "identifier",
    value = value,
    expressions = expressions,
    location = location,
  }, Node)
end

function Node.literal(value, type, location)
  return setmetatable({
    kind = "literal",
    value = value,
    type = type,
    location = location,
  }, Node)
end

function Node.type_list(type, location)
  return setmetatable({
    kind = "type_list",
    type = type,
    location = location,
  }, Node)
end

function Node.type_primitive(value, location)
  return setmetatable({
    kind = "type_primitive",
    value = value,
    location = location,
  }, Node)
end

return Node
