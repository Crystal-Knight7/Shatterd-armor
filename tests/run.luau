-- Usage: lune run tests/run -- tests/unit/foo.spec tests/acceptance/bar.spec
-- A spec file returns an array of { name, function }.
local process = require("@lune/process")

local failed, passed = 0, 0
for _, path in process.args do
	if path == "--" then
		continue
	end
	local relative = string.gsub(path, "^tests/", "./")
	relative = string.gsub(relative, "%.luau$", "")
	local ok, cases = pcall(require, relative)
	if not ok or type(cases) ~= "table" or #cases == 0 then
		failed += 1
		print(`FAIL {path}: could not load: {tostring(cases)}`)
		continue
	end
	for _, case in cases do
		local success, err = pcall(case[2])
		if success then
			passed += 1
		else
			failed += 1
			print(`FAIL {path} > {case[1]}: {tostring(err)}`)
		end
	end
end

print(`{passed} passed, {failed} failed`)
process.exit(if failed == 0 and passed > 0 then 0 else 1)
