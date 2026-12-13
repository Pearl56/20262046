--!strict

local RunService = game:GetService("RunService")

-- รันอัตโนมัติเฉพาะเมื่ออยู่ใน Roblox Studio เท่านั้น
if not RunService:IsStudio() then
	return
end

export type TestFn = (name: string, fn: () -> ()) -> ()
type TestSuite = (test: TestFn) -> ()

local function runAllTests()
	local testsFolder = script.Parent
	if not testsFolder then
		return
	end

	local passed = 0
	local failed = 0

	local function test(name: string, fn: () -> ())
		local ok, err = pcall(fn)
		if ok then
			passed += 1
			print(string.format("PASS: %s", name))
		else
			failed += 1
			print(string.format("FAIL: %s (%s)", name, tostring(err)))
		end
	end

	local modules: { ModuleScript } = {}
	for _, child in ipairs(testsFolder:GetChildren()) do
		if child:IsA("ModuleScript") then
			table.insert(modules, child)
		end
	end

	table.sort(modules, function(a: ModuleScript, b: ModuleScript): boolean
		return a.Name < b.Name
	end)

	for _, testModule in ipairs(modules) do
		local okReq, suiteOrErr = pcall(function(): any
			return (require :: any)(testModule)
		end)

		if not okReq then
			failed += 1
			print(string.format("FAIL: require %s (%s)", testModule.Name, tostring(suiteOrErr)))
		elseif type(suiteOrErr) == "function" then
			local suite = suiteOrErr :: TestSuite
			local okRun, runErr = pcall(suite, test)
			if not okRun then
				failed += 1
				print(string.format("FAIL: suite %s (%s)", testModule.Name, tostring(runErr)))
			end
		else
			failed += 1
			print(string.format("FAIL: %s (ModuleScript ต้อง return function(test))", testModule.Name))
		end
	end

	print(string.format("TESTS: %d passed, %d failed", passed, failed))
end

task.defer(runAllTests)
