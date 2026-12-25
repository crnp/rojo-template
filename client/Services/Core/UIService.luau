--!strict
-- Mounts the root UI with Vide. The credits label is an example of showing live player data.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Vide = require(ReplicatedStorage.Packages.Vide)

local UIService = {}

function UIService.start(_self: any)
	-- Yields until the server sends this player's data, so require it here and not in :init.
	local Data = require(ReplicatedStorage.Shared.Modules.Data.Data).client

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	Vide.mount(function()
		local credits = Vide.source(Data.credits())
		Vide.cleanup(Data.credits.Changed(function(new: number)
			credits(new)
		end))

		return Vide.create("ScreenGui")({
			Name = "Root",
			ResetOnSpawn = false,

			Vide.create("TextLabel")({
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -12, 0, 12),
				Size = UDim2.fromOffset(160, 32),
				Text = function()
					return `Credits: {credits()}`
				end,
			}),
		})
	end, playerGui)
end

return UIService
