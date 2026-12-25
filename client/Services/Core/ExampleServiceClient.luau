--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Networker = require(ReplicatedStorage.Packages.Networker)

local ExampleServiceClient = {}

type ExampleServiceClient = typeof(ExampleServiceClient) & {
	networker: Networker.Client,
}

-- Optional: set up state and remotes. Runs before any service's :start.
function ExampleServiceClient.init(self: ExampleServiceClient)
	-- Waits for the server's "ExampleService" networker to exist.
	self.networker = Networker.client.new("ExampleService", self)
end

-- Optional: runs after every service's :init.
function ExampleServiceClient.start(self: ExampleServiceClient)
	self.networker:fire("greet", "hello from the client")
end

return ExampleServiceClient
