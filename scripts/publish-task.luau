-- Runs on Roblox's servers, inside the place being published. scripts/publish.luau sends it.
--
-- The input is one Folder whose children are named after where they go:
--   "ServerScriptService" (a service): its children are merged into the service.
--   "ReplicatedStorage.Shared" (anything deeper): replaces the instance at that path.
-- Everything else in the place is left as it is.

local AssetService = game:GetService("AssetService")
local SerializationService = game:GetService("SerializationService")

-- Marks merged objects, so a later publish can remove ones whose files were deleted.
local MANAGED = "RojoManaged"
local SAVE_ONLY = true

local input = ({ ... })[1]
local payload = SerializationService:DeserializeInstancesAsync(input.BinaryInput)[1]

local function removeNamed(parent: Instance, name: string)
	for _, child in parent:GetChildren() do
		if child.Name == name then
			child:Destroy()
		end
	end
end

local function merge(source: Instance)
	local service = game:GetService(source.Name)
	for _, child in service:GetChildren() do
		if child:GetAttribute(MANAGED) then
			child:Destroy()
		end
	end
	local incoming = source:GetChildren()
	for _, child in incoming do
		removeNamed(service, child.Name)
	end
	for _, child in incoming do
		child:SetAttribute(MANAGED, true)
		child.Parent = service
	end
end

local function replace(source: Instance)
	local names = string.split(source.Name, ".")
	local parent: Instance = game:GetService(names[1])
	for index = 2, #names - 1 do
		local nextParent = parent:FindFirstChild(names[index])
		assert(nextParent, `{parent:GetFullName()} has no child named {names[index]}`)
		parent = nextParent
	end
	local name = names[#names]
	removeNamed(parent, name)
	source.Name = name
	source.Parent = parent
end

local merges, replacements = {}, {}
for _, source in payload:GetChildren() do
	table.insert(if string.find(source.Name, ".", 1, true) then replacements else merges, source)
end
assert(#replacements > 0, "the payload is empty")

-- Merges first: the deeper paths may sit inside a merged service.
for _, source in merges do
	merge(source)
end
for _, source in replacements do
	replace(source)
end

AssetService:SavePlaceAsync({ SaveWithoutPublish = SAVE_ONLY })
print(if SAVE_ONLY then "Saved without publishing" else "Saved and published")
