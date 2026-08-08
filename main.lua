--[[
See Copyright Notice at the end of this file
]]

local Lexer = require("lexer")
local Parser = require("parser")
local SemanticAnalyzer = require("semantic_analyzer")
local Walker = require("walker")

local code
do
  local file = io.open("main.flap", "rb")
  if not file then error("LuaFlap: File not found") end
  code = file:read("*a")
  file:close()
end

local lexer = Lexer.new()
lexer.code = code
lexer:tokenize()

print("LuaFlap: Tokens:")
for _, token in ipairs(lexer.tokens) do
  print("  " .. tostring(token))
end
print()

local parser = Parser.new()
parser.tokens = lexer.tokens
parser:parse()

print("LuaFlap: AST:")
print(parser.program:ast(2))

local semantic_analyzer = SemanticAnalyzer.new()
semantic_analyzer.program = parser.program
semantic_analyzer:analyze()

local walker = Walker.new()
walker.program = parser.program

print("LuaFlap: Output:")
walker:walk()
print()

print("LuaFlap: Environment:")
print(walker.global:stringify(2))

--[[
Copyright © 2026 Fabian-Dan Gregor Grella

Permission is hereby granted, free of charge, to any person obtaining a copy of this software
and associated documentation files (the “Software”), to deal in the Software without
restriction, including without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the
Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or
substantial portions of the Software.

THE SOFTWARE IS PROVIDED “AS IS”, WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING
BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM,
DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
]]
