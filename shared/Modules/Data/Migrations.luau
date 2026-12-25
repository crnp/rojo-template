--!strict
-- Profile migrations. Each key N is a function that upgrades data FROM version N TO version N + 1.
-- Never edit an old step after it has shipped; add a new one instead.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Schema = require(ReplicatedStorage.Shared.Modules.Data.Schema)

local steps: { [number]: (data: any) -> () } = {
	-- [1] = function(data) -- v1 -> v2
	-- 	data.someRenamedField = data.oldField
	-- 	data.oldField = nil
	-- end,
}

local Migrations = {}

function Migrations.run(data: any)
	local version = data.version
	if type(version) ~= "number" then
		version = 1
	end
	while version < Schema.CURRENT_VERSION do
		local step = steps[version]
		if not step then
			error(`missing migration from profile version {version}`)
		end
		step(data)
		version += 1
		data.version = version
	end
end

return Migrations
