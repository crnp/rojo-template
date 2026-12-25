--!strict
-- Player profile schema. RULES:
--   * Data only: strings, numbers, booleans, plain tables. No Instances, no Color3/Vector3.
--   * Arrays must not have gaps; keep records compact.
--   * Changing the shape of EXISTING data means: bump CURRENT_VERSION and add a step in Migrations.
--   * Adding a new field only needs a default in `template`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Table = require(ReplicatedStorage.Shared.Modules.Util.Table)
local Types = require(ReplicatedStorage.Shared.Types)

local Schema = {}

Schema.CURRENT_VERSION = 1

Schema.template = {
	version = Schema.CURRENT_VERSION,
	credits = 2500,
	inventory = { items = {} },
	settings = {
		graphics = {},
	},
	purchases = { receipts = {}, passes = {} },
} :: Types.ProfileData

function Schema.newProfile(): Types.ProfileData
	return Table.deepCopy(Schema.template)
end

return Schema
