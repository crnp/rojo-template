-- Small Open Cloud client shared by the test and publish scripts.

local net = require("@lune/net")
local serde = require("@lune/serde")
local task = require("@lune/task")

local opencloud = {}
opencloud.BASE = "https://apis.roblox.com"

-- Sends a request and decodes the JSON reply. Retries when rate limited.
function opencloud.request(
	apiKey: string,
	method: "GET" | "POST",
	path: string,
	contentType: string?,
	body: string?
): any
	for attempt = 1, 5 do
		local headers: { [string]: string } = { ["x-api-key"] = apiKey }
		if contentType then
			headers["content-type"] = contentType
		end
		local url = opencloud.BASE .. path
		local response = net.request({ url = url, method = method, headers = headers, body = body })
		if response.ok then
			return serde.decode("json", response.body)
		end
		if response.statusCode ~= 429 or attempt == 5 then
			error(`{method} {path} failed with {response.statusCode}: {response.body}`)
		end
		task.wait(15 * attempt)
	end
	return nil
end

-- Creates a Luau Execution task, waits for it, prints its logs and returns the finished task.
-- taskPath is where to create it, `options` is the request body.
function opencloud.runTask(apiKey: string, taskPath: string, options: any, timeout: number): any
	options.timeout = `{timeout}s`
	local created = opencloud.request(
		apiKey,
		"POST",
		taskPath,
		"application/json",
		serde.encode("json", options)
	)

	local current = created
	-- Allow extra time for the task to wait in the queue.
	local deadline = os.clock() + timeout + 180
	while current.state == "QUEUED" or current.state == "PROCESSING" do
		assert(os.clock() < deadline, `timed out waiting for task {created.path}`)
		task.wait(3)
		current = opencloud.request(apiKey, "GET", `/cloud/v2/{created.path}`)
	end

	local logs = opencloud.request(apiKey, "GET", `/cloud/v2/{created.path}/logs`)
	for _, chunk in logs.luauExecutionSessionTaskLogs or {} do
		for _, message in chunk.messages or {} do
			print(message)
		end
	end

	return current
end

return opencloud
