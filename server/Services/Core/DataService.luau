--!strict
-- Starts player data loading and runs profile migrations.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Migrations = require(ReplicatedStorage.Shared.Modules.Data.Migrations)
local Data = require(ReplicatedStorage.Shared.Modules.Data.Data).server

local DataServiceServer = {}

function DataServiceServer.init(_self: any)
	-- Runs after a profile loads, before the rest of the game or the client can see it.
	Data.Service.onPlayerInit = function(_service, _player: Player, profile: any)
		Migrations.run(profile)
	end
	Data.Service:init()
end

return DataServiceServer
