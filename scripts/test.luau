-- Builds each place with tests/ added, uploads it to that place's CI test place and runs the
-- tests there with Open Cloud Luau Execution. Run from the repo root:
--     lune run scripts/test                 -- build and test
--     lune run scripts/test --build-only    -- only build (no API key needed)
-- Needs ROBLOX_API_KEY and the "ci" ids in places.json. See the README.

local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")
local serde = require("@lune/serde")
local task = require("@lune/task")

local BASE = "https://apis.roblox.com"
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

-- Sends a request and decodes the JSON reply. Retries when rate limited.
local function api(method: "GET" | "POST", url: string, contentType: string?, body: string?): any
	for attempt = 1, 5 do
		local headers: { [string]: string } = { ["x-api-key"] = apiKey :: string }
		if contentType then
			headers["content-type"] = contentType
		end
		local response = net.request({ url = url, method = method, headers = headers, body = body })
		if response.ok then
			return serde.decode("json", response.body)
		end
		if response.statusCode ~= 429 or attempt == 5 then
			error(`{method} {url} failed with {response.statusCode}: {response.body}`)
		end
		task.wait(15 * attempt)
	end
	return nil
end

local function runTests(file: string, universeId: number, placeId: number): boolean
	local upload = api(
		"POST",
		`{BASE}/universes/v1/{universeId}/places/{placeId}/versions?versionType=Saved`,
		"application/octet-stream",
		fs.readFile(file)
	)

	local created = api(
		"POST",
		`{BASE}/cloud/v2/universes/{universeId}/places/{placeId}/versions/{upload.versionNumber}/luau-execution-session-tasks`,
		"application/json",
		serde.encode("json", {
			script = "return require(game:GetService('ServerStorage').Tests.Runner)()",
			timeout = `{TIMEOUT_SECONDS}s`,
		})
	)

	local current = created
	-- Allow extra time for the task to wait in the queue.
	local deadline = os.clock() + TIMEOUT_SECONDS + 180
	while current.state == "QUEUED" or current.state == "PROCESSING" do
		assert(os.clock() < deadline, "timed out waiting for the test task")
		task.wait(3)
		current = api("GET", `{BASE}/cloud/v2/{created.path}`)
	end

	local logs = api("GET", `{BASE}/cloud/v2/{created.path}/logs`)
	for _, chunk in logs.luauExecutionSessionTaskLogs or {} do
		for _, message in chunk.messages or {} do
			print(message)
		end
	end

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
