--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Migrations = require(ReplicatedStorage.Shared.Modules.Data.Migrations)
local Schema = require(ReplicatedStorage.Shared.Modules.Data.Schema)

local tests = {}

tests["a new profile is an independent copy of the template"] = function()
	local profile = Schema.newProfile()
	profile.inventory.items.example = true
	assert(Schema.template.inventory.items.example == nil, "template was changed")
end

tests["the template holds only saveable values"] = function()
	local function check(value: any, path: string)
		if type(value) == "table" then
			for key, child in value do
				check(child, `{path}.{key}`)
			end
		else
			local kind = typeof(value)
			assert(kind == "string" or kind == "number" or kind == "boolean", `{path} is a {kind}`)
		end
	end
	check(Schema.template, "template")
end

tests["every older version migrates to the current one"] = function()
	for version = 1, Schema.CURRENT_VERSION do
		local profile = Schema.newProfile()
		profile.version = version
		Migrations.run(profile)
		assert(profile.version == Schema.CURRENT_VERSION, `version {version} did not migrate`)
	end
end

return tests
