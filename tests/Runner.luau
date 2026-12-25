--!strict
-- Runs every "*.spec" ModuleScript next to this one. A spec returns { [test name]: function }.
-- A test fails if it errors, so use assert.

return function(): { passed: number, failed: number }
	local passed, failed = 0, 0

	for _, module in script.Parent:GetChildren() do
		if not module:IsA("ModuleScript") or not string.match(module.Name, "%.spec$") then
			continue
		end

		local loaded, tests = pcall(require, module)
		if not loaded then
			failed += 1
			print(`FAIL {module.Name}: {tests}`)
			continue
		end

		for name, test in tests :: { [string]: () -> () } do
			local ok, message = pcall(test)
			if ok then
				passed += 1
			else
				failed += 1
				print(`FAIL {module.Name} > {name}: {message}`)
			end
		end
	end

	return { passed = passed, failed = failed }
end
