-- Builds each place with tests/ added, uploads it to that place's CI test place and runs the
-- tests there with Open Cloud Luau Execution. Run from the repo root:
--     lune run scripts/test                 -- build and test
--     lune run scripts/test --build-only    -- only build (no API key needed)
-- Needs ROBLOX_API_KEY and the "ci" ids in places.json. See the README.

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local opencloud = require("./lib/opencloud")

local TIMEOUT_SECONDS = 120

local buildOnly = table.find(process.args, "--build-only") ~= nil
local apiKey = process.env.ROBLOX_API_KEY

local function build(place: string): string
	local project = serde.decode("json", fs.readFile(`places/{place}/default.project.json`))
	project.tree.ServerStorage = project.tree.ServerStorage or { ["$className"] = "ServerStorage" }
	project.tree.ServerStorage.Tests = { ["$path"] = "../../tests" }

	local projectPath = `places/{place}/test.project.json`
	local output = `test-{place}.rbxl`
	fs.writeFile(projectPath, serde.encode("json", project, true))

	local result = process.exec("rojo", { "build", projectPath, "-o", output })
	assert(result.ok, `rojo build failed for {place}:\n{result.stderr}`)
	return output
end

local function runTests(file: string, universeId: number, placeId: number): boolean
	local placePath = `universes/{universeId}/places/{placeId}`
	local upload = opencloud.request(
		apiKey :: string,
		"POST",
		`/universes/v1/{universeId}/places/{placeId}/versions?versionType=Saved`,
		"application/octet-stream",
		fs.readFile(file)
	)

	local current = opencloud.runTask(
		apiKey :: string,
		`/cloud/v2/{placePath}/versions/{upload.versionNumber}/luau-execution-session-tasks`,
		{ script = "return require(game:GetService('ServerStorage').Tests.Runner)()" },
		TIMEOUT_SECONDS
	)

	if current.state ~= "COMPLETE" then
		print(`task {current.state}: {current.error and current.error.message or "no details"}`)
		return false
	end

	local summary = current.output.results[1]
	print(`{summary.passed} passed, {summary.failed} failed`)
	return summary.failed == 0 and summary.passed > 0
end

local config = serde.decode("json", fs.readFile("places.json"))

-- JSON null and missing keys both mean "not set up".
local function id(value: any): number?
	return if type(value) == "number" then value else nil
end

local failed = false
for _, place in fs.readDir("places") do
	print(`== {place}`)
	local file = build(place)
	if buildOnly then
		continue
	end

	local ids = config.places[place] or {}
	local universeId, placeId = id(config.universes.ci), id(ids.ci)
	if not apiKey or apiKey == "" or not universeId or not placeId then
		print(
			`::warning::Tests skipped for {place}: set ROBLOX_API_KEY and its "ci" ids in places.json`
		)
		continue
	end

	-- Uploading replaces the place's contents, so never allow a real place here.
	assert(
		placeId ~= id(ids.staging) and placeId ~= id(ids.production),
		`the "ci" place for {place} is also its staging or production place`
	)

	local ran, passed = pcall(runTests, file, universeId, placeId)
	if not ran then
		print(passed)
	end
	if not (ran and passed) then
		failed = true
	end
end

process.exit(if failed then 1 else 0)
