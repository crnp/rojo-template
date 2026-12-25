--!strict
-- Type guards for everything that arrives from a client. Never trust a remote argument.

local Validate = {}

function Validate.isNumber(v: any, min: number?, max: number?): boolean
	if type(v) ~= "number" then
		return false
	end
	if v ~= v or v == math.huge or v == -math.huge then
		return false
	end
	if min ~= nil and v < min then
		return false
	end
	if max ~= nil and v > max then
		return false
	end
	return true
end

function Validate.isInt(v: any, min: number?, max: number?): boolean
	return Validate.isNumber(v, min, max) and v % 1 == 0
end

function Validate.isString(v: any, maxLen: number?, minLen: number?): boolean
	if type(v) ~= "string" then
		return false
	end
	if maxLen ~= nil and #v > maxLen then
		return false
	end
	if minLen ~= nil and #v < minLen then
		return false
	end
	return true
end

-- Identifiers used in config tables and remotes: letters, digits, underscore.
function Validate.isId(v: any): boolean
	return Validate.isString(v, 48, 1) and string.match(v, "^[%w_]+$") ~= nil
end

function Validate.isHexColor(v: any): boolean
	return type(v) == "string" and string.match(v, "^#%x%x%x%x%x%x$") ~= nil
end

function Validate.isTable(v: any): boolean
	return type(v) == "table"
end

return Validate
