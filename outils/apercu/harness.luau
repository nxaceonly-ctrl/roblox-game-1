local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local process = require("@lune/process")

local REPO = "/home/user/roblox-game-1/"
local Instance = roblox.Instance
local CFrame, Vector3, Color3, Enum = roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum

-- pivots
local pivots = {}
local function partsOf(m)
	local t = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then table.insert(t, d) end
	end
	return t
end
local function getPivot(m)
	local pv = m:GetAttribute("__pivot")
	if pv then return pv end
	local pp = m.PrimaryPart
	if pp then return pp.CFrame end
	local ps = partsOf(m)
	if #ps == 0 then return CFrame.new() end
	local s = Vector3.new(0,0,0)
	for _, p in ps do s += p.CFrame.Position end
	return CFrame.new(s / #ps)
end
roblox.implementProperty("Model", "WorldPivot", function(m) return getPivot(m) end, function(m, v) m:SetAttribute("__pivot", v) end)
roblox.implementMethod("Model", "GetPivot", function(m) return getPivot(m) end)
roblox.implementMethod("Model", "PivotTo", function(m, cf)
	local old = getPivot(m)
	local delta = cf * old:Inverse()
	for _, p in partsOf(m) do p.CFrame = delta * p.CFrame end
	m:SetAttribute("__pivot", cf)
end)
roblox.implementMethod("BasePart", "PivotTo", function(p, cf) p.CFrame = cf end)
roblox.implementMethod("BasePart", "GetPivot", function(p) return p.CFrame end)
roblox.implementMethod("Model", "GetBoundingBox", function(m)
	local mn, mx = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, p in partsOf(m) do
		local cf, s = p.CFrame, p.Size / 2
		for _, sx in {-1,1} do for _, sy in {-1,1} do for _, sz in {-1,1} do
			local w = cf * Vector3.new(s.X*sx, s.Y*sy, s.Z*sz)
			mn = Vector3.new(math.min(mn.X,w.X), math.min(mn.Y,w.Y), math.min(mn.Z,w.Z))
			mx = Vector3.new(math.max(mx.X,w.X), math.max(mx.Y,w.Y), math.max(mx.Z,w.Z))
		end end end
	end
	return CFrame.new((mn + mx) / 2), mx - mn
end)
roblox.implementMethod("Model", "GetExtentsSize", function(m) local _, s = m:GetBoundingBox(); return s end)
roblox.implementMethod("Model", "ScaleTo", function(m, f)
	local piv = getPivot(m)
	for _, p in partsOf(m) do
		local rel = piv:ToObjectSpace(p.CFrame)
		p.Size *= f
		p.CFrame = piv * (CFrame.new(rel.Position * f) * (rel - rel.Position))
	end
end)

roblox.implementProperty("BasePart", "Position", function(p) return p.CFrame.Position end, function(p, v) p.CFrame = CFrame.new(v) * (p.CFrame - p.CFrame.Position) end)
roblox.implementProperty("BasePart", "Orientation", function(p) local x,y,z = p.CFrame:ToOrientation(); return Vector3.new(math.deg(x),math.deg(y),math.deg(z)) end, function(p, v) p.CFrame = CFrame.new(p.CFrame.Position) * CFrame.fromOrientation(math.rad(v.X),math.rad(v.Y),math.rad(v.Z)) end)
local game = Instance.new("DataModel")
local workspace = game:GetService("Workspace")

local fichiers = {}
local function monter(dossier, parent, nom)
	local inst
	if fs.isFile(dossier .. "/init.luau") then
		inst = Instance.new("ModuleScript")
	else
		inst = Instance.new("Folder")
	end
	inst.Name = nom
	inst.Parent = parent
	if inst:IsA("ModuleScript") then fichiers[inst:GetFullName()] = dossier .. "/init.luau" end
	for _, e in fs.readDir(dossier) do
		local chemin = dossier .. "/" .. e
		if fs.isDir(chemin) then
			monter(chemin, inst, e)
		elseif e ~= "init.luau" and e:match("%.luau$") and not e:match("%.server%.") and not e:match("%.client%.") then
			local m = Instance.new("ModuleScript"); m.Name = (e:gsub("%.luau$", "")); m.Parent = inst
			fichiers[m:GetFullName()] = chemin
		end
	end
	return inst
end
monter(REPO .. "src/shared", game:GetService("ReplicatedStorage"), "Shared")
monter(REPO .. "src/server", game:GetService("ServerScriptService"), "Server")

local tags = {}
local CS = {
	AddTag = function(_, i, t) tags[t] = tags[t] or {}; table.insert(tags[t], i); pcall(function() i:AddTag(t) end) end,
	GetTagged = function(_, t) return tags[t] or {} end,
	GetInstanceAddedSignal = function() return { Connect = function() end } end,
}
local fauxServices = {
	CollectionService = CS,
	TweenService = { Create = function() return { Play = function() end, Completed = { Connect = function() end, Wait = function() end } } end },
	RunService = { Heartbeat = { Connect = function() end }, IsServer = function() return true end, IsStudio = function() return true end },
	DataStoreService = {}, MarketplaceService = {}, UserService = {},
	Players = { PlayerAdded = { Connect = function() end }, GetPlayers = function() return {} end },
}
local proxyGame = setmetatable({}, {
	__index = function(_, k)
		if k == "JobId" then return _G.JOBID or "" end
		if k == "GetService" then
			return function(_, n) return fauxServices[n] or game:GetService(n) end
		end
		local v = game[k]
		if type(v) == "function" then return function(_, ...) return v(game, ...) end end
		return v
	end,
})

local RandomMT = {}
RandomMT.__index = RandomMT
function RandomMT:NextNumber(a, b) a = a or 0; b = b or 1; return a + math.random() * (b - a) end
function RandomMT:NextInteger(a, b) return math.random(a, b) end
local Random = { new = function(s) if s then math.randomseed(s) end; return setmetatable({}, RandomMT) end }

local task = {
	spawn = function(f, ...) end, defer = function() end, delay = function() end, wait = function() return 0 end,
}

local cache = {}
local env
local function req(m)
	if type(m) == "string" then return require(m) end
	local cle = m:GetFullName(); if cache[cle] ~= nil then return cache[cle] end
	local chemin = fichiers[m:GetFullName()]
	assert(chemin, "module inconnu " .. m:GetFullName())
	local e = table.clone(env)
	e.script = m
	local src = fs.readFile(chemin)
	src = src:gsub("p%.Position = o%.Pos", "p.CFrame = CFrame.new(o.Pos)")
	src = src:gsub("r%.Position %+", "r.CFrame.Position +")
	src = src:gsub("racine%.Position%.X", "racine.CFrame.Position.X")
	src = src:gsub("([%w_%.]+)%.Triggered:Connect%(", "FAUX(%1, ")
	local f = luau.load(src, { debugName = chemin, environment = e })
	local r = f()
	cache[cle] = r
	return r
end
env = {
	game = proxyGame, workspace = workspace, require = req, Random = Random, task = task,
	tick = os.clock, time = os.clock, wait = function() end,
	FAUX = function() end,
}
for k, v in roblox do if env[k] == nil then env[k] = v end end
-- CFrame.lookAt de Lune est transposé : on le remplace par une version juste
local function lookAtJuste(p, t, up)
	up = up or Vector3.new(0, 1, 0)
	local look = (t - p)
	if look.Magnitude < 1e-6 then return CFrame.new(p) end
	look = look.Unit
	local right = look:Cross(up)
	if right.Magnitude < 1e-5 then right = Vector3.new(1, 0, 0) end
	right = right.Unit
	local u = right:Cross(look).Unit
	local b = -look
	return CFrame.new(p.X, p.Y, p.Z, right.X, u.X, b.X, right.Y, u.Y, b.Y, right.Z, u.Z, b.Z)
end
env.CFrame = setmetatable({ lookAt = lookAtJuste }, { __index = function(_, k) return (roblox.CFrame :: any)[k] end })

local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local Monde = req(SSS.Server.Monde)

return {
	game = game, workspace = workspace, req = req, Monde = Monde, faux = fauxServices, cache = cache, SSS = SSS, RS = RS, tags = tags,
}
