-- THE player data module. Require the side you are on, and always name the local `Data`:
--     local DataModule = require(ReplicatedStorage.Shared.Modules.Data.Data)
--     server:  local Data = DataModule.server
--     client:  local Data = DataModule.client   -- yields until the player's data arrives
--
-- Reads/writes (see https://leifstout.github.io/dataServiceTyped):
--     Data[player].credits()                 -- get          (client: Data.credits())
--     Data[player].credits(50)               -- set          server only; saves and replicates
--     Data[player].credits(50, false)        -- set          without replicating to the client
--     Data[player].credits(function(c) return c + 10 end)   -- update
--     Data[player].credits.Changed(function(new, old) end)  -- listen
--
-- Data[player] is nil until loaded. On the server, use Data.Service:waitForData(player),
-- which yields and returns nil if the player leaves first.
--
-- The data SHAPE comes from Schema.template (typed as Types.ProfileData).
-- To change it, edit Types.luau and Schema.luau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Schema = require(script.Parent.Schema)
local DataServiceTyped = require(ReplicatedStorage.Packages.DataServiceTyped)
local Config = require(ReplicatedStorage.Shared.Modules.Config)

return DataServiceTyped({
	template = Schema.template,
	profileStoreIndex = Config.Constants.DataStoreName,
	useMock = RunService:IsStudio() and Config.Constants.UseMockStoreInStudio,
})
