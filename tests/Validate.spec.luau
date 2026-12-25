--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Validate = require(ReplicatedStorage.Shared.Modules.Util.Validate)

local tests = {}

tests["isNumber rejects NaN, infinity and out of range values"] = function()
	assert(Validate.isNumber(5, 0, 10))
	assert(not Validate.isNumber(0 / 0))
	assert(not Validate.isNumber(math.huge))
	assert(not Validate.isNumber(11, 0, 10))
	assert(not Validate.isNumber("5"))
end

tests["isInt rejects fractions"] = function()
	assert(Validate.isInt(3))
	assert(not Validate.isInt(3.5))
end

tests["isString enforces length limits"] = function()
	assert(Validate.isString("abc", 3, 1))
	assert(not Validate.isString("abcd", 3))
	assert(not Validate.isString("", 3, 1))
end

return tests
