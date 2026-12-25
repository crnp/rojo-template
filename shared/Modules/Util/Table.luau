--!strict
local Table = {}

function Table.deepCopy<T>(value: T): T
	local source: any = value
	if type(source) ~= "table" then
		return value
	end
	local copy: any = {}
	for k, v in source do
		copy[k] = Table.deepCopy(v)
	end
	return copy
end

function Table.count(t: { [any]: any }): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

function Table.toSet(list: { string }): { [string]: boolean }
	local set = {}
	for _, v in list do
		set[v] = true
	end
	return set
end

return Table
