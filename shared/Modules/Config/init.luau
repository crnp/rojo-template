--!strict
-- Convenience index: `local Config = require(ReplicatedStorage.Shared.Modules.Config)`,
-- then `Config.Constants`, `Config.Places`.
-- Add new config modules here so there is exactly one place to look them up.

return {
	Constants = require(script.Constants),
	Places = require(script.Places),
}
