--!strict
-- Le coût de chaque activité (énergie et heures), affiché AVANT de la faire, sur le bouton
-- d'interaction : « Fontaine du parc · ⚡ -10 · ⏱ 1 h ».
--  · Les coûts de base sont écrits ici (SEMIS).
--  · Les autres sont appris : la première fois qu'un joueur fait l'activité, on note ce
--    qu'elle a coûté, on l'enregistre pour tous les serveurs (DataStore), et le bouton l'affiche.

local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")

local Couts = {}

export type Cout = { H: number, E: number } -- E négatif : l'activité REDONNE de l'énergie

local SEMIS: { [string]: Cout } = {
	cafe = { H = 0.25, E = -25 },
	croque = { H = 0.5, E = -40 },
	glace = { H = 0.25, E = -15 },
	frigo = { H = 0.5, E = -20 },
	sport = { H = 1, E = 15 },
	basket = { H = 0.5, E = 8 },
	arcade = { H = 0.5, E = 5 },
}

local appris: { [string]: Cout } = {}
local store: DataStore? = nil
local aEcrire: { [string]: Cout } = {}
local ecritureEnCours = false

local function heures(h: number): string
	if h < 1 then
		return `{math.floor(h * 60 + 0.5)} min`
	end
	local entier = math.floor(h)
	local minutes = math.floor((h - entier) * 60 + 0.5)
	return if minutes > 0 then `{entier} h {minutes}` else `{entier} h`
end

function Couts.Texte(c: Cout): string
	local morceaux = {}
	if c.E > 0 then
		table.insert(morceaux, `⚡ -{math.floor(c.E)}`)
	elseif c.E < 0 then
		table.insert(morceaux, `⚡ +{math.floor(-c.E)}`)
	end
	if c.H > 0 then
		table.insert(morceaux, `⏱ {heures(c.H)}`)
	end
	return table.concat(morceaux, " · ")
end

function Couts.Pour(id: string): Cout?
	return SEMIS[id] or appris[id]
end

local function afficher(pp: ProximityPrompt)
	local id = pp:GetAttribute("Activite")
	if type(id) ~= "string" then
		return
	end
	local c = Couts.Pour(id)
	if not c then
		return
	end
	local base = pp:GetAttribute("ObjetBase")
	if type(base) ~= "string" then
		base = pp.ObjectText
		pp:SetAttribute("ObjetBase", base)
	end
	local texte = Couts.Texte(c)
	pp.ObjectText = if texte ~= "" then `{base}  ·  {texte}` else base :: string
end

local function afficherTout(id: string?)
	for _, pp in CollectionService:GetTagged("Activite") do
		if pp:IsA("ProximityPrompt") and (not id or pp:GetAttribute("Activite") == id) then
			afficher(pp)
		end
	end
end

local function ecrire()
	if ecritureEnCours or not store then
		return
	end
	ecritureEnCours = true
	task.wait(20) -- on regroupe les nouveautés
	local lot = aEcrire
	aEcrire = {}
	pcall(function()
		(store :: DataStore):UpdateAsync("table", function(ancienne: any)
			local t = if type(ancienne) == "table" then ancienne else {}
			for id, c in lot do
				t[id] = c
			end
			return t
		end)
	end)
	ecritureEnCours = false
end

-- Appelé quand une activité vient de coûter quelque chose
-- activités dont le coût dépend d'un choix (format de vidéo, discussion…) : pas affiché
local VARIABLES = { "vlog_", "createur_", "voisin_", "idee_" }
local VARIABLES_IDS = { cuisine = true, studio = true, meetup = true }

function Couts.Noter(id: string, h: number, e: number)
	if SEMIS[id] or VARIABLES_IDS[id] or (h <= 0 and e <= 0) then
		return
	end
	for _, prefixe in VARIABLES do
		if string.sub(id, 1, #prefixe) == prefixe then
			return
		end
	end
	local ancien = appris[id]
	if ancien and ancien.H == h and ancien.E == e then
		return
	end
	appris[id] = { H = h, E = e }
	aEcrire[id] = appris[id]
	afficherTout(id)
	task.spawn(ecrire)
end

function Couts.Initialiser()
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore("CL_Couts_v1")
	end)
	if ok then
		store = s
		local okLu, t = pcall(function()
			return (s :: DataStore):GetAsync("table")
		end)
		if okLu and type(t) == "table" then
			for id, c in t :: any do
				if type(id) == "string" and type(c) == "table" and type(c.H) == "number" and type(c.E) == "number" then
					appris[id] = { H = c.H, E = c.E }
				end
			end
		end
	end
	afficherTout()
	CollectionService:GetInstanceAddedSignal("Activite"):Connect(function(pp)
		if pp:IsA("ProximityPrompt") then
			task.defer(afficher, pp)
		end
	end)
end

return Couts
