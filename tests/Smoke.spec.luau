--!strict
-- Requires every module of ours, which catches broken require paths and errors at load time.
-- Modules run on a server here, so client modules must not use LocalPlayer at the top level.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local roots: { Instance } = {}
for _, child in ReplicatedStorage:GetChildren() do
	if child.Name ~= "Packages" then
		table.insert(roots, child)
	end
end
for _, child in ServerScriptService:GetChildren() do
	if child.Name ~= "Packages" then
		table.insert(roots, child)
	end
end

local tests: { [string]: () -> () } = {}

local function add(instance: Instance)
	if instance:IsA("ModuleScript") then
		tests[`{instance:GetFullName()} loads`] = function()
			(require :: any)(instance)
		end
	end
end

for _, root in roots do
	add(root)
	for _, descendant in root:GetDescendants() do
		add(descendant)
	end
end

return tests
