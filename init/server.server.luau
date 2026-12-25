--!strict
-- Server entry point, used by every place. Loads the ModuleScripts directly inside the shared
-- Services/Core, then shared Services/Game, then this place's Services, each in A-Z order.
-- Adding a service needs no change here.
-- More options (heartbeat, intervals, etc.): https://github.com/LDGerrits/Bootstrapper

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Bootstrapper = require(ReplicatedStorage.Packages.Bootstrapper)

local SharedServices = ServerScriptService:WaitForChild("SharedServer"):WaitForChild("Services")
local PlaceServices = ServerScriptService:WaitForChild("Services")
local services = Bootstrapper.load({
	SharedServices:WaitForChild("Core"),
	SharedServices:WaitForChild("Game"),
	PlaceServices,
})

-- :init runs one service at a time and waits for each, so keep it quick.
local initialized = Bootstrapper.run(services :: any, ":init")
-- :start runs each service in its own thread, so one that yields or loops cannot block the rest.
Bootstrapper.spawnConcurrent(initialized :: any, ":start")
