--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Validate = require(ReplicatedStorage.Shared.Modules.Util.Validate)

local tests = {}

tests["isNumber rejects NaN, infinity and out of range values"] = function()
	assert(Validate.isNumber(5, 0, 10), "a number in range was rejected")
	assert(not Validate.isNumber(0 / 0), "NaN was accepted")
	assert(not Validate.isNumber(math.huge), "infinity was accepted")
	assert(not Validate.isNumber(11, 0, 10), "a number above max was accepted")
	assert(not Validate.isNumber("5"), "a string was accepted as a number")
end

tests["isInt rejects fractions"] = function()
	assert(Validate.isInt(3), "an integer was rejected")
	assert(not Validate.isInt(3.5), "a fraction was accepted")
end

tests["isString enforces length limits"] = function()
	assert(Validate.isString("abc", 3, 1), "a valid string was rejected")
	assert(not Validate.isString("abcd", 3), "a long string was accepted")
	assert(not Validate.isString("", 3, 1), "a short string was accepted")
end

return tests
