-- Menjalankan MapBuilder.build() + validate() di Lune (tanpa Studio) dari place hasil rojo build,
-- lalu (opsional) menyimpan place berisi kode + map.
-- Pakai: rojo build -o build.rbxl && lune run scripts/mapcheck build.rbxl [keluaran.rbxl]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local placePath, outPath = process.args[1], process.args[2]
local game = roblox.deserializePlace(fs.readFile(placePath))

local function allDescendants(root)
	return root:GetDescendants()
end
local CS = {}
function CS:AddTag(inst, tag) inst:AddTag(tag) end
function CS:HasTag(inst, tag) return inst:HasTag(tag) end
function CS:GetTags(inst) return inst:GetTags() end
function CS:GetTagged(tag)
	local out = {}
	for _, d in allDescendants(game) do
		if d:HasTag(tag) then table.insert(out, d) end
	end
	return out
end
local gameProxy = {}
function gameProxy:GetService(name)
	if name == "CollectionService" then return CS end
	return game:GetService(name)
end

local cache = {}
local env
local function req(mod)
	if cache[mod] ~= nil then return cache[mod] end
	assert(mod:IsA("ModuleScript"), "require bukan ModuleScript: " .. tostring(mod))
	local e = { script = mod }
	for k, v in env do e[k] = v end
	local fn = luau.load(mod.Source, { debugName = mod:GetFullName(), environment = e })
	local result = fn()
	cache[mod] = result
	return result
end
env = {
	game = gameProxy, workspace = game:GetService("Workspace"), require = req,
	Instance = roblox.Instance, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3,
	UDim2 = roblox.UDim2, UDim = roblox.UDim, Enum = roblox.Enum,
	warn = function(...) print("WARN", ...) end,
	print = print, typeof = typeof, table = table, string = string, math = math, pcall = pcall,
	tostring = tostring, tonumber = tonumber, setmetatable = setmetatable, error = error, assert = assert,
	pairs = pairs, ipairs = ipairs, type = type, select = select,
}

local mb = req(game:GetService("ServerScriptService").Server.MapBuilder)
local map = mb.build()
local problems = mb.validate(map)
print("parts:", #map:GetDescendants())
print("problems:", #problems)
for _, p in problems do print(" -", p) end

-- Validate harus menolak folder kosong.
local empty = roblox.Instance.new("Folder")
print("problems (folder kosong):", #mb.validate(empty))

if outPath then
	for _, d in game:GetDescendants() do
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			local ok, f = pcall(function() return d.Font end)
			local enumFont = if ok and typeof(f) == "EnumItem" then f else roblox.Enum.Font.GothamBold
			d.FontFace = roblox.Font.fromEnum(enumFont)
		end
	end
	fs.writeFile(outPath, roblox.serializePlace(game))
	print("tersimpan:", outPath)
end
process.exit(if #problems == 0 then 0 else 1)
