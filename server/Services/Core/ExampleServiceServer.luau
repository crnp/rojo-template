--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Networker = require(ReplicatedStorage.Packages.Networker)
local Validate = require(ReplicatedStorage.Shared.Modules.Util.Validate)

local ExampleServiceServer = {}

type ExampleServiceServer = typeof(ExampleServiceServer) & {
	networker: Networker.Server,
}

-- Optional: set up state and remotes. Runs before any service's :start.
function ExampleServiceServer.init(self: ExampleServiceServer)
	-- The last argument lists the methods clients are allowed to call.
	self.networker = Networker.server.new("ExampleService", self, { self.greet :: any })
end

-- Optional: runs after every service's :init.
function ExampleServiceServer.start(_self: ExampleServiceServer)
	print("[server] ExampleService started")
end

-- Client-callable. The calling player comes first. Never trust the other arguments.
function ExampleServiceServer.greet(_self: ExampleServiceServer, player: Player, message: unknown)
	if not Validate.isString(message, 100) then
		return
	end
	print(`[server] {player.Name} says: {message :: string}`)
end

return ExampleServiceServer
