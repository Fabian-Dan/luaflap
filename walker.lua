--[[
See Copyright Notice in main.lua
]]

local Location = require("location")
local Node = require("node")
local Scope = require("scope")

local Walker = {}
Walker.__index = Walker

function Walker.new()
  local self = setmetatable({ program = Node.program(Location.new()) }, Walker)
  self:prepare()
  return self
end

function Walker:prepare()
  self.global = Scope.new()

  self.global:create("display", function(...)
    for _, x in ipairs({ ... }) do
      print(x)
    end
  end)

  self.global:create("get_length", function(x)
    if type(x) == "table" then
      local count = 0
      for _ in pairs(x) do count = count + 1 end
      return count
    elseif type(x) == "string" then
      return string.len(x)
    else
      return string.len(tostring(x))
    end
  end)

  self.global:create("for", function(start, increment, _end, func)
    for i = start, _end, increment do
      func(i)
    end
  end)
end

function Walker:walk()
  self:prepare()

  for _, statement in ipairs(self.program.statements) do
    self:walk_statement(statement, self.global)
  end
end

function Walker:walk_statement(statement, scope)
  if statement.kind == "function_declaration" then
    scope:create(statement.name, function(...)
      local new_scope = Scope.new(scope)
      for i, value in ipairs({ ... }) do
        new_scope:create(statement.parameters[i].value, value)
      end

      for _, statement in ipairs(statement.scope.statements) do
        local result = self:walk_statement(statement, new_scope)
        if statement.kind == "return_statement" then
          return result
        end
      end
    end)
  elseif statement.kind == "return_statement" then
    if statement.expression == nil then return nil end
    return self:walk_expression(statement.expression, scope)
  elseif statement.kind == "variable_declaration" then
    scope:create(statement.name, self:walk_expression(statement.expression, scope))
  elseif statement.kind == "expression_statement" then
    self:walk_expression(statement.expression, scope)
  else
    error("LuaFlap: Walker: Unexpected statement:\n" .. statement:ast(2))
  end
end

function Walker:walk_expression(node, scope)
  if node.kind == "assignment_expression" then
    local left = self:walk_expression(node.left, scope)
    local right = self:walk_expression(node.right, scope)

    if type(left) == "table" then
      local pointer = left
      while pointer and (pointer.kind == "member_expression" or pointer.kind == "call_expression") do
        pointer = pointer.kind == "member_expression" and pointer.object or pointer.callee
      end
      pointer = right
    else
      scope:set(left, right)
    end
  elseif node.kind == "call_expression" then
    local arguments = {}

    for _, argument in ipairs(node.arguments) do
      local result = self:walk_expression(argument, scope)
      table.insert(arguments, result)
    end

    local name = self:walk_expression(node.callee, scope)
    return name(table.unpack(arguments))
  elseif node.kind == "member_expression" then
    local object = self:walk_expression(node.object, scope)
    local count = 0
    for _ in pairs(object) do count = count + 1 end
    if #object == count then
      return object[tonumber(self:walk_expression(node.expression, scope))]
    end
    return object[tostring(self:walk_expression(node.expression, scope))]
  elseif node.kind == "list_expression" then
    local values = {}

    for i, expression in ipairs(node.expressions) do
      values[i] = self:walk_expression(expression)
    end

    return values
  elseif node.kind == "binary_expression" then
    local left = self:walk_expression(node.left, scope)
    local right = self:walk_expression(node.right, scope)

    if node.operation == "addition" then
      return left + right
    elseif node.operation == "subtraction" then
      return left - right
    elseif node.operation == "multiplication" then
      return left * right
    elseif node.operation == "division" then
      return left / right
    else
      error("LuaFlap: Walker: Unexpected operation:\n" .. node:ast(2))
    end
  elseif node.kind == "identifier" or node.kind == "literal" then
    return (node.kind == "identifier") and scope:get(node.value) or
        (node.kind == "numeric" and tonumber(node.value) or tostring(node.value))
  else
    error("LuaFlap: Walker: Unexpected expression:\n" .. node:ast(2))
  end
end

return Walker
