local H = require("./harness")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Vector3, Color3 = roblox.Vector3, roblox.Color3
local mode = process.args[1] or "plein"

local monde = roblox.Instance.new("Folder"); monde.Name = "Monde"; monde.Parent = H.workspace
local Appart = H.req(H.SSS.Server.Monde.Appart)
local ok, err = pcall(function() Appart.Construire(monde) end)
if not ok then print("ERREUR Appart", err) end
if mode == "maisons" then
	for _, nom in { "Ville", "Districts" } do
		local mod = H.req(H.SSS.Server.Monde[nom]); mod.Construire(monde)
	end
	local okm, errm = pcall(function()
		local Maisons = H.req(H.SSS.Server.Monde.Maisons)
		local zone = monde:FindFirstChild("ZoneLit", true) or roblox.Instance.new("Part")
		Maisons.Construire(monde, { Filmer = function() end, Dormir = function() end }, zone)
		Maisons.AfficherTrophees({ "diplome", "argent", "or", "diamant" })
		Maisons.AppliquerTheme("cyber", nil)
		Maisons.AfficherExclusifs({ "neon_nom", "tapis_rouge", "statue" }, "SevenTV", "PIXEL GANG", "rouge")
	end)
	if not okm then print("ERREUR Maisons", errm) end
end
if mode == "ville" or mode == "districts" or mode == "tout" or mode == "hall" then
	local noms = if mode == "districts" then { "Ville", "Districts" } elseif mode == "tout" then { "Ville", "Quartiers", "Magasin", "Districts" } elseif mode == "hall" then { "Ville", "Quartiers" } else { "Ville", "Quartiers", "Magasin" }
	for _, nom in noms do
		local okv, errv = pcall(function()
			local mod = H.req(H.SSS.Server.Monde[nom])
			if nom == "Magasin" then mod.Construire(monde, { Acheter = function() end, Travailler = function() end }) else mod.Construire(monde) end
		end)
		if not okv then print("ERREUR", nom, errv) end
	end
end
if mode == "tout" or mode == "hall" then
	local okh, errh = pcall(function()
		local Classement = H.req(H.SSS.Server.Classement)
		Classement.ConstruireHall(monde)
	end)
	if not okh then print("ERREUR Hall", errh) end
end
if mode == "saison" or mode == "halloween" then
	local okv, errv = pcall(function()
		for _, nom in { "Ville", "Quartiers", "Districts" } do
			H.req(H.SSS.Server.Monde[nom]).Construire(monde)
		end
		local Ev = H.req(H.SSS.Server.Evenements)
		local saison = if mode == "halloween" then "halloween" else "noel"
		Ev.Apercu(saison, "flashmob", Vector3.new(-462, 3, -12), monde)
	end)
	if not okv then print("ERREUR saison", errv) end
end
if mode == "fin" then
	local okv, errv = pcall(function()
		for _, nom in { "Ville", "Quartiers", "Districts" } do
			H.req(H.SSS.Server.Monde[nom]).Construire(monde)
		end
		H.req(H.SSS.Server.Monde.Magasin).Construire(monde, { Acheter = function() end, Travailler = function() end })
		H.req(H.SSS.Server.Classement).ConstruireHall(monde)
		local DecorFin = H.req(H.RS.Shared.DecorFin)
		local s = {}
		for i = 1, 6 do s[i] = { Emoji = "📦", Titre = "Jour 1", Sous = "x" } end
		DecorFin.Construire(monde, "Seven", s)
	end)
	if not okv then print("ERREUR fin", errv) end
end
-- installer les objets
local Catalogue = H.req(H.RS.Shared.Catalogue)
local Objets = H.req(H.RS.Shared.Objets)
local objs = roblox.Instance.new("Folder"); objs.Name = "Objets"; objs.Parent = monde
if mode == "plein" or mode == "ville" or mode == "maisons" or mode == "tout" or mode == "fin" then
	local vus = {}
	for _, o in Catalogue.Liste do
		local cle = o.Categorie
		if o.Categorie == "Meuble" then cle = o.Id end
		vus[cle] = o -- garde le dernier (meilleur) de chaque catégorie
	end
	for _, o in vus do
		local ok2, e2 = pcall(function()
			local m = Objets.Construire(o.Id); m:PivotTo(Catalogue.CF(o)); m.Parent = objs
		end)
		if not ok2 then print("ERREUR objet", o.Id, e2) end
	end
end

local out = {}
local lights = {}
for _, d in monde:GetDescendants() do
	if d:IsA("BasePart") then
		local okc, cf = pcall(function() return d.CFrame end); if not okc then cf = roblox.CFrame.new() end
		local c = { cf:GetComponents() }
		local shape = "Block"
		if d:IsA("Part") then local ok3, sv = pcall(function() return d.Shape end); if ok3 and sv then shape = sv.Name end end
		if d:IsA("WedgePart") then shape = "Wedge" end
		if d:IsA("CornerWedgePart") then shape = "CornerWedge" end
		local function g(k, def) local ok, v = pcall(function() return d[k] end); if ok and v ~= nil then return v end; return def end
		local sz = g("Size", Vector3.new(4,1,2)); local col = g("Color", Color3.new(0.64,0.64,0.64))
		local mat = g("Material", nil)
		table.insert(out, { n = d.Name, c = c, s = { sz.X, sz.Y, sz.Z }, col = { col.R, col.G, col.B }, m = mat and mat.Name or "Plastic", t = g("Transparency", 0), r = g("Reflectance", 0), sh = shape })
	elseif d:IsA("Light") and d.Parent:IsA("BasePart") then
		local p = d.Parent.CFrame.Position
		local kind = d.ClassName
		table.insert(lights, { k = kind, p = { p.X, p.Y, p.Z }, col = { d.Color.R, d.Color.G, d.Color.B }, b = (pcall(function() return d.Brightness end)) and d.Brightness or 1, r = (pcall(function() return d.Range end)) and d.Range or 8, e = true })
	end
end
fs.writeFile("/tmp/apercu/scene.json", serde.encode("json", { parts = out, lights = lights }))
print(#out, "parts", #lights, "lights")
