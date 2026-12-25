--!strict
-- Tagged logging. Flip DebugLogging in Config/Constants to silence debug output.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.Shared.Modules.Config.Constants)

export type Logger = {
	debug: (...any) -> (),
	info: (...any) -> (),
	warn: (...any) -> (),
}

local Log = {}

function Log.new(tag: string): Logger
	local prefix = `[{tag}]`
	return {
		debug = function(...)
			if Constants.DebugLogging then
				print(prefix, ...)
			end
		end,
		info = function(...)
			print(prefix, ...)
		end,
		warn = function(...)
			warn(prefix, ...)
		end,
	}
end

return Log
