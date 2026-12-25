-- Publishes the code of every place to staging or production, keeping whatever was built in
-- Studio. Run from the repo root:
--     lune run scripts/publish staging
--     lune run scripts/publish production --save-only    -- save a version, don't make it live
--     lune run scripts/publish staging --build-only      -- only build (no API key needed)
-- Needs ROBLOX_PUBLISH_API_KEY and the ids in places.json. See the README.

local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")
local serde = require("@lune/serde")
local opencloud = require("./lib/opencloud")

local TIMEOUT_SECONDS = 280

local target = process.args[1]
assert(target == "staging" or target == "production", "usage: publish <staging|production>")
local buildOnly = table.find(process.args, "--build-only") ~= nil
local saveOnly = table.find(process.args, "--save-only") ~= nil

-- Turns a place project into one with a Folder per "$path", named after its place in the tree.
local function build(place: string): string
	local project = serde.decode("json", fs.readFile(`places/{place}/default.project.json`))
	local tree: { [string]: any } = { ["$className"] = "Folder" }

	local function walk(node: any, path: string?)
		if path and node["$path"] then
			tree[path] = { ["$path"] = node["$path"] }
		end
		for key, child in node do
			if string.sub(key, 1, 1) ~= "$" then
				walk(child, if path then `{path}.{key}` else key)
			end
		end
	end
	walk(project.tree, nil)

	local projectPath = `places/{place}/publish.project.json`
	local output = `build/{place}.rbxm`
	fs.writeDir("build")
	fs.writeFile(projectPath, serde.encode("json", { name = "payload", tree = tree }, true))

	local result = process.exec("rojo", { "build", projectPath, "-o", output })
	assert(result.ok, `rojo build failed for {place}:\n{result.stderr}`)
	return output
end

local function publish(apiKey: string, file: string, universeId: number, placeId: number)
	local contents = fs.readFile(file)
	local input = opencloud.request(
		apiKey,
		"POST",
		`/cloud/v2/universes/{universeId}/luau-execution-session-task-binary-inputs`,
		"application/json",
		serde.encode("json", { size = #contents })
	)
	local uploaded = net.request({
		url = input.uploadUri,
		method = "PUT",
		headers = { ["content-type"] = "application/octet-stream" },
		body = contents,
	})
	assert(uploaded.ok, `upload failed with {uploaded.statusCode}: {uploaded.body}`)

	local source, replaced = string.gsub(
		fs.readFile("scripts/publish-task.luau"),
		"local SAVE_ONLY = true",
		`local SAVE_ONLY = {saveOnly}`
	)
	assert(replaced == 1, "publish-task.luau has no single SAVE_ONLY line")

	-- No version in the path: the task starts from the latest saved version of the place.
	local result = opencloud.runTask(
		apiKey,
		`/cloud/v2/universes/{universeId}/places/{placeId}/luau-execution-session-tasks`,
		{
			script = source,
			binaryInput = input.path,
		},
		TIMEOUT_SECONDS
	)
	assert(
		result.state == "COMPLETE",
		`task {result.state}: {result.error and result.error.message or "no details"}`
	)
end

local config = serde.decode("json", fs.readFile("places.json"))

-- JSON null and missing keys both mean "not set up".
local function id(value: any): number?
	return if type(value) == "number" then value else nil
end

-- Check every place before publishing any of them.
local jobs = {}
for _, place in fs.readDir("places") do
	print(`== {place}`)
	local file = build(place)
	if buildOnly then
		continue
	end

	local ids = config.places[place] or {}
	local universeId, placeId = id(config.universes[target]), id(ids[target])
	if not universeId or not placeId then
		print(`::warning::Not publishing {place}: it has no {target} ids in places.json`)
		continue
	end

	local other = if target == "staging" then "production" else "staging"
	assert(
		placeId ~= id(ids[other]) and placeId ~= id(ids.ci),
		`the {target} place for {place} is also used for {other} or ci`
	)
	table.insert(jobs, { place = place, file = file, universeId = universeId, placeId = placeId })
end

if #jobs == 0 then
	process.exit(0)
end

local apiKey = process.env.ROBLOX_PUBLISH_API_KEY
assert(apiKey and apiKey ~= "", "ROBLOX_PUBLISH_API_KEY is not set")

-- An error stops the run, so later places are not published after a failure.
for _, job in jobs do
	print(`== publishing {job.place} to {target}`)
	publish(apiKey, job.file, job.universeId, job.placeId)
end
