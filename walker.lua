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
      print(x.value)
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
        local val = nil
        if value.kind == "identifier" then
          val = scope:get(value.value)
        elseif value.kind == "literal" then
          val = value
        end
        new_scope:create(statement.parameters[i].value, val)
      end

      for _, statement in ipairs(statement.scope.statements) do
        local result = self:walk_statement(statement, new_scope)
        if statement.kind == "return_statement" then
          if result and result.kind == "identifier" then
            return Node.call_expression(new_scope:get(result.value), { ... }, result.location)
          end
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

    if left.is_table then
      local table = self:resolve_member_object(left.object, scope)
      local key = self:walk_expression(left.expression, scope)
      if key.kind == "identifier" then
        key = tonumber(scope:get(key.value).value)
      elseif key.kind == "literal" and key.type == "numeric" then
        key = tonumber(key.value)
      else
        error("LuaFlap: Walker: Indexing can only happen on numeric literals or identifiers:\n" .. key:ast(2))
      end
      table[key] = right
    else
      scope:set(left.value, right)
    end
  elseif node.kind == "call_expression" then
    local arguments = {}

    for _, argument in ipairs(node.arguments) do
      local result = self:walk_expression(argument, scope)
      table.insert(arguments, result)
    end

    local name = self:walk_expression(node.callee, scope)
    if type(name.callee) == "function" then
      return name.callee(table.unpack(arguments))
    end
    return scope:get(name.value)(table.unpack(arguments))
  elseif node.kind == "member_expression" then
    local object = self:walk_expression(node.object, scope)
    local key = self:walk_expression(node.expression, scope)
    local expr = key

    if key.kind == "identifier" then
      key = tonumber(scope:get(key.value).value)
    elseif key.kind == "literal" and key.type == "numeric" then
      key = tonumber(key.value)
    else
      error("LuaFlap: Walker: Indexing can only happen on numeric literals or identifiers:\n" .. key:ast(2))
    end

    local table = self:resolve_member_object(object, scope)
    local result = table[key]

    result.object = object
    result.expression = expr
    result.is_table = true
    return result
  elseif node.kind == "list_expression" then
    local values = {}

    for i, expression in ipairs(node.expressions) do
      values[i - 1] = self:walk_expression(expression, scope)
    end

    return values
  elseif node.kind == "binary_expression" then
    local left = self:walk_expression(node.left, scope)
    if left.kind == "identifier" then
      left = tonumber(scope:get(left.value).value)
    elseif left.kind == "literal" and left.type == "numeric" then
      left = tonumber(left.value)
    else
      error("LuaFlap: Walker: Binary expressions can only happen on numeric literals or identifiers:\n" .. left:ast(2))
    end
    local right = self:walk_expression(node.right, scope)
    if right.kind == "identifier" then
      right = tonumber(scope:get(right.value).value)
    elseif right.kind == "literal" and right.type == "numeric" then
      right = tonumber(right.value)
    else
      error("LuaFlap: Walker: Binary expressions can only happen on numeric literals or identifiers:\n" .. right:ast(2))
    end

    local result = nil
    if node.operation == "addition" then
      result = left + right
    elseif node.operation == "subtraction" then
      result = left - right
    elseif node.operation == "multiplication" then
      result = left * right
    elseif node.operation == "division" then
      result = left / right
    else
      error("LuaFlap: Walker: Unexpected operation:\n" .. node:ast(2))
    end

    return Node.literal(
      tostring(result),
      "numeric",
      node.location
    )
  elseif node.kind == "identifier" or node.kind == "literal" then
    return node
  else
    error("LuaFlap: Walker: Unexpected expression:\n" .. node:ast(2))
  end
end

function Walker:resolve_member_object(object, scope)
  if object.is_table then
    local table = self:resolve_member_object(object.object, scope)
    local key = object.expression

    if key.kind == "identifier" then
      key = tonumber(scope:get(key.value).value)
    elseif key.kind == "literal" and key.type == "numeric" then
      key = tonumber(key.value)
    else
      error("LuaFlap: Walker: Indexing can only happen on numeric literals or identifiers:\n" .. key:ast(2))
    end

    return table[key]
  end

  return scope:get(object.value)
end

return Walker
