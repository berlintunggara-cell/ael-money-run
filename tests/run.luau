-- Runner tes Lune: menjalankan semua tests/*.spec.luau
local fs = require("@lune/fs")
local process = require("@lune/process")

local passed, failed = 0, 0
local names = {}
for _, file in fs.readDir("tests") do
	if string.sub(file, -10) == ".spec.luau" then
		table.insert(names, file)
	end
end
table.sort(names)

for _, file in names do
	local ok, specOrErr = pcall(require, "./" .. string.sub(file, 1, -6))
	if not ok then
		failed += 1
		print(`FAIL {file}: gagal dimuat: {specOrErr}`)
		continue
	end
	local caseNames = {}
	for name in specOrErr do
		table.insert(caseNames, name)
	end
	table.sort(caseNames)
	for _, name in caseNames do
		local okCase, err = pcall(specOrErr[name])
		if okCase then
			passed += 1
			print(`PASS {file} :: {name}`)
		else
			failed += 1
			print(`FAIL {file} :: {name}: {err}`)
		end
	end
end

print(`\n{passed} lulus, {failed} gagal`)
process.exit(if failed > 0 then 1 else 0)
