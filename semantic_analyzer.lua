--[[
See Copyright Notice in main.lua
]]

local Location = require("location")
local Node = require("node")

local SemanticAnalyzer = {}
SemanticAnalyzer.__index = SemanticAnalyzer

local TypeMap = {}
TypeMap.__index = TypeMap

function TypeMap.new(parent)
  return setmetatable({ _parent = parent, _types = {} }, TypeMap)
end

function TypeMap:register(name, type)
  self._types[name] = type
end

function TypeMap:get(name)
  if not self._types[name] and self._parent == nil then
    return nil
  end
  return self._types[name] or self._parent:get(name)
end

function SemanticAnalyzer.new()
  local self = setmetatable({ program = Node.program(Location.new()) }, SemanticAnalyzer)
  self:prepare()
  return self
end

function SemanticAnalyzer:prepare()
  self.types = TypeMap.new()
end

function SemanticAnalyzer:register(name, type)
  if self.types[name] then
    error("LuaFlap: Semantic Analyzer: Can NOT assign \"" .. name .. "\" more than once:\n" .. type:ast(2))
  end

  self.types[name] = type
end

function SemanticAnalyzer:analyze()
  for _, statement in ipairs(self.program.statements) do
    self:analyze_statement(statement, self.types)
  end
end

function SemanticAnalyzer:analyze_statement(statement, types)
  if statement.kind == "function_declaration" then
    local new_types = TypeMap.new(types)
    for _, parameter in ipairs(statement.parameters) do
      new_types:register(parameter.value, parameter.expressions[1])
    end

    for _, other in ipairs(statement.scope.statements) do
      if other.kind == "return_statement" then
        if not other.expression then
          if statement.return_type.value ~= "nil" then
            error("LuaFlap: Semantic Analyzer: Expected type:\n" ..
              statement.return_type:ast(2) .. "but got \"nil\":\n" ..
              other:ast(2))
          end
        else
          self:check_expression(other.expression, statement.return_type, new_types)
        end
      end
    end
  elseif statement.kind == "expression_statement" then
    self:check_expression(statement.expression, types)
  elseif statement.kind == "variable_declaration" then
    types:register(statement.name, statement.type)
    self:check_expression(statement.expression, statement.type, types)
  end
end

function SemanticAnalyzer:check_expression(node, wanted_type, types)
  if node.kind == "binary_expression" then
    if wanted_type.value ~= "f64" then
      error("LuaFlap: Semantic Analyzer: Binary expressions can only operate on numbers:\n" .. node:ast(2))
    end
    self:check_expression(node.left, wanted_type, types)
    self:check_expression(node.right, wanted_type, types)
  elseif node.kind == "identifier" then
    local type = types:get(node.value)
    if (not type or type.value ~= wanted_type.value) and (wanted_type.value ~= "any" and type.value ~= "any") then
      error("LuaFlap: Semantic Analyzer: Required type:\n" ..
        wanted_type:ast(2) .. "for\n" .. node:ast(2))
    end
  elseif node.kind == "literal" then
    if (not (node.type == "string" and wanted_type.value == "str")) and (not (node.type == "numeric" and wanted_type.value == "f64")) then
      error("LuaFlap: Semantic Analyzer: Required type:\n" ..
        wanted_type:ast(2) .. "for\n" .. node:ast(2))
    end
  end
end

return SemanticAnalyzer
