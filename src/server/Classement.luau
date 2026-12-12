--!strict
-- Le classement mondial : tous les joueurs de Creator Life, sur tous les serveurs.
--  · 5 classements persistants (OrderedDataStore) : abonnés, vues, vues de la semaine,
--    meilleure vidéo, fortune. Le classement de la semaine repart à zéro chaque lundi.
--  · Le top 100 est relu toutes les 90 s ; on envoie le top 50 au joueur, avec son rang.
--  · Dans le parc, le « Hall of Fame » : un écran géant qui fait défiler les classements,
--    et un podium avec les avatars des 3 meilleurs créateurs.

local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserService = game:GetService("UserService")

local Grades = require(ReplicatedStorage.Shared.Grades)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Outils = require(ReplicatedStorage.Shared.Outils)
local Produits = require(ReplicatedStorage.Shared.Produits)

export type Ligne = {
	Id: number,
	Nom: string,
	Pseudo: string,
	Valeur: number,
	Vip: boolean,
	Moi: boolean?,
}

type Contexte = {
	Partie: (Player) -> any,
	Vip: (Player) -> boolean,
}

local V = Vector3.new
local RGB = Color3.fromRGB
local TOP_LU = 100 -- lus dans le DataStore
local TOP_ENVOYE = 50 -- envoyés au joueur
local RELECTURE = 90 -- secondes

local Classement = {}

local ctx: Contexte
local stores: { [string]: OrderedDataStore } = {}
local dispo = true
local cache: { [string]: { Ligne } } = {}
local derniereMaJ = 0
local infos: { [number]: { Nom: string, Pseudo: string } } = {}
local vips: { [number]: boolean } = {}
local ecrits: { [number]: { [string]: number } } = {}
local bannis: { [number]: string } = {} -- retirés du classement (userId → raison)
local ecrireProfil: (Player, any, boolean?) -> ()
local storeBannis: DataStore? = nil

-- ---------------------------------------------------------------- valeurs

function Classement.Semaine(): number
	-- semaines qui commencent le lundi à 0 h UTC (le 1er janvier 1970 était un jeudi)
	return (os.time() + 3 * 86400) // 604800
end

function Classement.Jour(): number
	return os.time() // 86400
end

local function store(cle: string): OrderedDataStore?
	if cle == "amis" then
		return nil -- calculé à partir des profils
	end
	local nom = if cle == "semaine" or cle == "videosem"
		then `CL_{cle}_v1_{Classement.Semaine()}`
		elseif cle == "jour" then `CL_jour_v1_{Classement.Jour()}`
		else `CL_{cle}_v1`
	local s = stores[nom]
	if s then
		return s
	end
	local ok, resultat = pcall(function()
		return DataStoreService:GetOrderedDataStore(nom)
	end)
	if ok then
		stores[nom] = resultat
		return resultat
	end
	dispo = false
	return nil
end

-- Le vrai jour change : on note les abonnés du début de journée
local function suivreJour(p: any)
	local jour = Classement.Jour()
	if p.ClassementJour.Num ~= jour then
		p.ClassementJour = { Num = jour, Depart = math.floor(p.Abonnes) }
	end
end

function Classement.Valeurs(p: any): { [string]: number }
	suivreJour(p)
	local cetteSemaine = p.ClassementSemaine.Num == Classement.Semaine()
	return {
		abonnes = math.floor(p.Abonnes),
		vues = math.floor(p.VuesTotales),
		semaine = if cetteSemaine then math.floor(p.ClassementSemaine.Vues) else 0,
		videosem = if cetteSemaine then math.floor(p.ClassementSemaine.Video or 0) else 0,
		jour = math.max(0, math.floor(p.Abonnes - p.ClassementJour.Depart)),
		video = math.floor(p.MeilleureVideo),
		fortune = math.floor(p.Argent + p.Livret),
	}
end

-- Une vidéo publiée cette semaine vient de faire des vues : record de la semaine ?
function Classement.NoterVideo(p: any, vues: number)
	local num = Classement.Semaine()
	if p.ClassementSemaine.Num ~= num then
		p.ClassementSemaine = { Num = num, Vues = 0, Video = 0 }
	end
	p.ClassementSemaine.Video = math.max(p.ClassementSemaine.Video or 0, math.floor(vues))
end

-- Vues gagnées pendant la nuit : comptent pour le classement de la semaine
function Classement.AjouterVues(p: any, vues: number)
	local num = Classement.Semaine()
	if p.ClassementSemaine.Num ~= num then
		p.ClassementSemaine = { Num = num, Vues = 0, Video = 0 }
	end
	p.ClassementSemaine.Vues += math.floor(vues)
end

-- ---------------------------------------------------------------- profils publics
-- Un petit résumé de chaque joueur, lisible par les autres serveurs : sert au classement
-- « Entre amis », aux visites d'appart et aux cartes de profil.

local storeProfils: DataStore? = nil
local derniersProfils: { [number]: number } = {}
local PROFIL_INTERVALLE = 180

function Classement.Profil(joueur: Player, p: any): any
	local v = Classement.Valeurs(p)
	return {
		Nom = joueur.DisplayName,
		Pseudo = joueur.Name,
		Valeurs = v,
		Grade = Grades.Pour(p.Abonnes).Numero,
		Phrase = p.Phrase or "",
		Vip = ctx and ctx.Vip(joueur) or false,
		Maj = os.time(),
		-- de quoi reconstruire l'appart en lecture seule
		Appart = {
			Possedes = p.Possedes,
			Pieces = p.Pieces,
			Deco = p.Deco,
			Theme = p.Theme,
			Logement = p.Logement,
			Trophees = p.Trophees,
		},
		Likes = p.Social and p.Social.LikesRecus or 0,
	}
end

ecrireProfil = function(joueur: Player, p: any, force: boolean?)
	if not storeProfils or joueur.UserId <= 0 then
		return
	end
	if not force and os.clock() - (derniersProfils[joueur.UserId] or -1e9) < PROFIL_INTERVALLE then
		return
	end
	derniersProfils[joueur.UserId] = os.clock()
	local profil = Classement.Profil(joueur, p)
	pcall(function()
		(storeProfils :: DataStore):SetAsync(tostring(joueur.UserId), profil)
	end)
end

local cacheProfils: { [number]: { Lu: number, Profil: any } } = {}

-- Profil public d'un autre joueur (cache 5 min). nil s'il n'a jamais joué.
function Classement.LireProfil(userId: number): any
	local c = cacheProfils[userId]
	if c and os.clock() - c.Lu < 300 then
		return c.Profil
	end
	if not storeProfils then
		return nil
	end
	local ok, profil = pcall(function()
		return (storeProfils :: DataStore):GetAsync(tostring(userId))
	end)
	if not ok then
		return if c then c.Profil else nil
	end
	cacheProfils[userId] = { Lu = os.clock(), Profil = profil }
	return profil
end

-- Amis Roblox du joueur (cache 10 min), au plus 60
local amisCache: { [number]: { Lu: number, Ids: { number } } } = {}
local amisEnCours: { [number]: boolean } = {}

local function lireAmis(userId: number)
	if amisEnCours[userId] then
		return
	end
	amisEnCours[userId] = true
	local ids: { number } = {}
	local ok, pages = pcall(function()
		return Players:GetFriendsAsync(userId)
	end)
	if ok and pages then
		local pg = pages :: FriendPages
		while #ids < 60 do
			for _, ami in pg:GetCurrentPage() do
				table.insert(ids, (ami :: any).Id)
			end
			if pg.IsFinished then
				break
			end
			local okSuivante = pcall(function()
				pg:AdvanceToNextPageAsync()
			end)
			if not okSuivante then
				break
			end
		end
	end
	-- on lit leurs profils petit à petit (le DataStore a un budget de lectures)
	for _, id in ids do
		Classement.LireProfil(id)
		task.wait(0.3)
	end
	amisCache[userId] = { Lu = os.clock(), Ids = ids }
	amisEnCours[userId] = nil
end

-- Les amis Roblox qui jouent à Creator Life, avec leur profil public (pour l'appli Amis)
function Classement.Amis(joueur: Player): { { Id: number, Profil: any } }
	local c = amisCache[joueur.UserId]
	if not c or os.clock() - c.Lu > 600 then
		task.spawn(lireAmis, joueur.UserId)
	end
	local res = {}
	local ids: { number } = if c then c.Ids else {}
	for _, id in ids do
		local pr = cacheProfils[id]
		if pr and type(pr.Profil) == "table" and not bannis[id] then
			table.insert(res, { Id = id, Profil = pr.Profil })
		end
	end
	return res
end

function Classement.EstAmi(joueur: Player, id: number): boolean
	local c = amisCache[joueur.UserId]
	return c ~= nil and table.find(c.Ids, id) ~= nil
end

local function tableauAmis(joueur: Player, p: any, vip: boolean): ({ Ligne }, number?, boolean)
	local c = amisCache[joueur.UserId]
	if not c or os.clock() - c.Lu > 600 then
		task.spawn(lireAmis, joueur.UserId)
	end
	local liste: { Ligne } = {}
	local pret = c ~= nil
	local ids: { number } = if c then c.Ids else {}
	for _, id in ids do
		local pr = cacheProfils[id]
		local profil = pr and pr.Profil
		if type(profil) == "table" and type(profil.Valeurs) == "table" and not bannis[id] then
			table.insert(liste, {
				Id = id,
				Nom = tostring(profil.Nom or "Ami"),
				Pseudo = tostring(profil.Pseudo or ""),
				Valeur = tonumber(profil.Valeurs.abonnes) or 0,
				Vip = profil.Vip == true,
			})
		end
	end
	table.insert(liste, {
		Id = joueur.UserId,
		Nom = joueur.DisplayName,
		Pseudo = joueur.Name,
		Valeur = math.floor(p.Abonnes),
		Vip = vip,
		Moi = true,
	})
	table.sort(liste, function(a, b)
		return a.Valeur > b.Valeur
	end)
	local rang: number? = nil
	for i, l in liste do
		if l.Moi then
			rang = i
		end
	end
	return liste, rang, pret
end

-- Écrit les scores du joueur (seulement ceux qui ont changé)
function Classement.Publier(joueur: Player, p: any)
	if joueur.UserId <= 0 then
		return -- joueur de test dans Studio
	end
	if bannis[joueur.UserId] or (p.Securite and p.Securite.Exclu) then
		return -- retiré du classement : sa partie continue, mais il n'apparaît plus
	end
	task.spawn(ecrireProfil, joueur, p)
	local deja = ecrits[joueur.UserId] or {}
	ecrits[joueur.UserId] = deja
	for cle, valeur in Classement.Valeurs(p) do
		if valeur > 0 and deja[cle] ~= valeur then
			local s = store(cle)
			if s then
				local ok, erreur = pcall(function()
					(s :: OrderedDataStore):SetAsync(tostring(joueur.UserId), valeur)
				end)
				if ok then
					deja[cle] = valeur
				else
					warn("[Classement] écriture impossible :", erreur)
					dispo = false
				end
			end
		end
	end
end

-- ---------------------------------------------------------------- lecture

local function chargerNoms(ids: { number })
	local manquants = {}
	for _, id in ids do
		if not infos[id] then
			table.insert(manquants, id)
		end
	end
	for i = 1, #manquants, 100 do
		local lot = table.move(manquants, i, math.min(i + 99, #manquants), 1, {})
		local ok, resultat = pcall(function()
			return UserService:GetUserInfosByUserIdsAsync(lot)
		end)
		if ok and type(resultat) == "table" then
			for _, info in resultat :: any do
				infos[info.Id] = { Nom = info.DisplayName, Pseudo = info.Username }
			end
		end
	end
	for _, id in manquants do
		if not infos[id] then
			local ok, nom = pcall(function()
				return Players:GetNameFromUserIdAsync(id)
			end)
			infos[id] = if ok then { Nom = nom, Pseudo = nom } else { Nom = `Créateur {id}`, Pseudo = "" }
		end
	end
end

local function chargerVips(ids: { number })
	local passes = {}
	for _, pass in Produits.Pass do
		if pass.RangVip and pass.Id ~= 0 then
			table.insert(passes, pass.Id)
		end
	end
	if #passes == 0 then
		return
	end
	for _, id in ids do
		if vips[id] == nil then
			local vip = false
			for _, passId in passes do
				local ok, possede = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(id, passId)
				end)
				if ok and possede then
					vip = true
					break
				end
			end
			vips[id] = vip
		end
	end
end

local mettreAJourPanneau: () -> () = function() end
local mettreAJourPodium: () -> () = function() end

local function relire()
	local nouveau: { [string]: { Ligne } } = {}
	local ids: { number } = {}
	local vus: { [number]: boolean } = {}
	local reussi = false
	for _, t in Grades.Classements do
		local s = store(t.Cle)
		local liste: { Ligne } = {}
		if s then
			local ok, pages = pcall(function()
				return (s :: OrderedDataStore):GetSortedAsync(false, TOP_LU)
			end)
			if ok then
				reussi = true
				for _, e in (pages :: DataStorePages):GetCurrentPage() do
					local id = tonumber(e.key)
					if id and type(e.value) == "number" and not bannis[id] then
						table.insert(liste, { Id = id, Nom = "", Pseudo = "", Valeur = e.value, Vip = false })
						if not vus[id] then
							vus[id] = true
							table.insert(ids, id)
						end
					end
				end
			else
				liste = cache[t.Cle] or {}
			end
		end
		nouveau[t.Cle] = liste
	end
	dispo = reussi
	chargerNoms(ids)
	chargerVips(ids)
	for _, liste in nouveau do
		for _, l in liste do
			local info = infos[l.Id]
			if info then
				l.Nom = info.Nom
				l.Pseudo = info.Pseudo
			end
			l.Vip = vips[l.Id] == true
		end
	end
	cache = nouveau
	derniereMaJ = os.clock()
	task.spawn(mettreAJourPodium)
	mettreAJourPanneau()
end

-- Le classement vu par un joueur : on y place ses scores du moment (même pas encore écrits)
local function vuPar(joueur: Player, cle: string, valeur: number, vip: boolean, taille: number): ({ Ligne }, number?)
	local liste: { Ligne } = {}
	local source: { Ligne } = cache[cle] or {}
	for _, l in source do
		if l.Id ~= joueur.UserId then
			table.insert(liste, l)
		end
	end
	local complet = #liste >= TOP_LU
	local moi: Ligne =
		{ Id = joueur.UserId, Nom = joueur.DisplayName, Pseudo = joueur.Name, Valeur = valeur, Vip = vip, Moi = true }
	local rang: number? = nil
	local place = #liste + 1
	for i, l in liste do
		if valeur > l.Valeur then
			place = i
			break
		end
	end
	if not (complet and place > #liste) and valeur > 0 then
		table.insert(liste, place, moi)
		rang = place
	end
	local coupe: { Ligne } = {}
	for i = 1, math.min(taille, #liste) do
		coupe[i] = liste[i]
	end
	return coupe, rang
end

function Classement.Etat(joueur: Player): any
	local p = ctx.Partie(joueur)
	if not p then
		return nil
	end
	local vip = ctx.Vip(joueur)
	local valeurs = Classement.Valeurs(p)
	local res = {
		Dispo = dispo and joueur.UserId > 0,
		Age = math.floor(os.clock() - derniereMaJ),
		Prochaine = math.max(0, math.floor(RELECTURE - (os.clock() - derniereMaJ))),
		Tableaux = {},
		Moi = {},
		JoursSemaine = 7 - ((os.time() + 3 * 86400) % 604800) / 86400,
	}
	for _, t in Grades.Classements do
		if t.Cle == "amis" then
			local liste, rang, pret = tableauAmis(joueur, p, vip)
			res.Tableaux.amis = liste
			res.Moi.amis = { Rang = rang, Valeur = math.floor(p.Abonnes) }
			res.AmisPrets = pret
			continue
		end
		local liste, rang = vuPar(joueur, t.Cle, valeurs[t.Cle], vip, TOP_ENVOYE)
		res.Tableaux[t.Cle] = liste
		res.Moi[t.Cle] = { Rang = rang, Valeur = valeurs[t.Cle] }
	end
	return res
end

-- ---------------------------------------------------------------- modération

local function lireBannis()
	if not storeBannis then
		return
	end
	local ok, liste = pcall(function()
		return (storeBannis :: DataStore):GetAsync("liste")
	end)
	if ok and type(liste) == "table" then
		local nouveaux: { [number]: string } = {}
		for id, raison in liste :: any do
			local n = tonumber(id)
			if n then
				nouveaux[n] = tostring(raison)
			end
		end
		bannis = nouveaux
	end
end

-- Retire (ou remet) un joueur du classement mondial, sur tous les serveurs.
-- Sa partie n'est pas touchée : il continue de jouer, mais n'apparaît plus.
function Classement.Bannir(userId: number, raison: string?, retirer: boolean?): (boolean, string)
	if not storeBannis then
		return false, "DataStore indisponible (jeu pas publié ?)"
	end
	local ok, erreur = pcall(function()
		(storeBannis :: DataStore):UpdateAsync("liste", function(ancienne: any)
			local liste = if type(ancienne) == "table" then ancienne else {}
			liste[tostring(userId)] = if retirer then nil else (raison or "triche")
			return liste
		end)
	end)
	if not ok then
		return false, tostring(erreur)
	end
	if retirer then
		bannis[userId] = nil
		ecrits[userId] = nil -- ses scores seront réécrits à sa prochaine sauvegarde
		return true, `{userId} remis dans le classement`
	end
	bannis[userId] = raison or "triche"
	-- efface ses scores de tous les classements
	for _, t in Grades.Classements do
		local s = store(t.Cle)
		if s then
			pcall(function()
				(s :: OrderedDataStore):RemoveAsync(tostring(userId))
			end)
		end
	end
	ecrits[userId] = nil
	task.spawn(relire)
	return true, `{userId} retiré du classement`
end

function Classement.EcrireProfil(joueur: Player, p: any)
	ecrireProfil(joueur, p, true)
end

function Classement.Bannis(): { [number]: string }
	return bannis
end

function Classement.Relire()
	task.spawn(relire)
end

-- ---------------------------------------------------------------- Hall of Fame (parc)

local function construireHall(parent: Instance)
	local d = Outils.Modele("HallOfFame", parent)
	local base = Lieux.HallOfFame
	local noir = RGB(18, 16, 22)
	local rouge = RGB(225, 30, 50)
	-- dalle et marches
	Outils.L(base, d, "Dalle", V(34, 0.3, 20), V(0, 0.15, -7), RGB(70, 68, 74), Enum.Material.Slate)
	Outils.L(base, d, "Liseré", V(34.4, 0.32, 0.4), V(0, 0.16, -17), rouge, Enum.Material.Neon)
	-- piliers et cadre de l'écran
	for _, x in { -13.4, 13.4 } do
		Outils.L(base, d, "Pilier", V(1.6, 19, 1.6), V(x, 9.5, 0.6), noir, Enum.Material.Metal)
		Outils.L(base, d, "PilierNeon", V(0.25, 17, 0.25), V(x, 9.8, -0.25), rouge, Enum.Material.Neon)
	end
	Outils.L(base, d, "Cadre", V(26.6, 15.2, 1.2), V(0, 11.2, 0.6), noir, Enum.Material.Metal)
	Outils.L(base, d, "Toit", V(29, 0.8, 3), V(0, 19.2, 0.6), noir, Enum.Material.Metal)
	Outils.L(base, d, "ToitNeon", V(29, 0.2, 0.2), V(0, 18.75, -0.95), rouge, Enum.Material.Neon)
	local ecran =
		Outils.L(base, d, "Ecran", V(25, 13.6, 0.2), V(0, 11.2, -0.05), RGB(8, 8, 12), Enum.Material.SmoothPlastic)
	local lumiere = Instance.new("SurfaceLight")
	lumiere.Face = Enum.NormalId.Front
	lumiere.Range = 18
	lumiere.Brightness = 0.6
	lumiere.Angle = 120
	lumiere.Color = RGB(255, 120, 130)
	lumiere.Parent = ecran
	-- enseigne
	local enseigne = Outils.L(base, d, "Enseigne", V(16, 2.4, 0.4), V(0, 20.8, 0.6), noir, Enum.Material.Metal)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.LightInfluence = 0
	sg.Brightness = 2
	sg.PixelsPerStud = 40
	sg.Parent = enseigne
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = "HALL OF FAME"
	t.TextColor3 = RGB(255, 225, 120)
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.Parent = sg
	return d, ecran
end

-- L'écran : en-tête, 10 lignes en deux colonnes, pied de page
local function construireEcran(ecran: BasePart): (TextLabel, { Frame }, TextLabel, TextLabel)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.LightInfluence = 0
	sg.Brightness = 1.6
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.Parent = ecran
	local fond = Instance.new("Frame")
	fond.Size = UDim2.fromScale(1, 1)
	fond.BackgroundColor3 = RGB(12, 10, 18)
	fond.BorderSizePixel = 0
	fond.Parent = sg
	local degrade = Instance.new("UIGradient")
	degrade.Color = ColorSequence.new(RGB(40, 8, 16), RGB(10, 8, 16))
	degrade.Rotation = 90
	degrade.Parent = fond

	local function texte(parent: Instance, s: string, taille: UDim2, pos: UDim2, couleur: Color3, police: Enum.Font?)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = taille
		l.Position = pos
		l.Text = s
		l.TextColor3 = couleur
		l.TextScaled = true
		l.Font = police or Enum.Font.GothamBold
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Parent = parent
		return l
	end
	texte(
		fond,
		"🏆 CLASSEMENT MONDIAL",
		UDim2.new(0.6, 0, 0, 56),
		UDim2.fromOffset(36, 22),
		RGB(255, 255, 255),
		Enum.Font.GothamBlack
	)
	local onglet =
		texte(fond, "", UDim2.new(0.4, -60, 0, 44), UDim2.new(0.6, 20, 0, 28), RGB(255, 80, 100), Enum.Font.GothamBlack)
	onglet.TextXAlignment = Enum.TextXAlignment.Right
	local barre = Instance.new("Frame")
	barre.BackgroundColor3 = RGB(225, 30, 50)
	barre.BorderSizePixel = 0
	barre.Size = UDim2.new(1, -72, 0, 4)
	barre.Position = UDim2.fromOffset(36, 90)
	barre.Parent = fond

	local lignes: { Frame } = {}
	for i = 1, 10 do
		local col = (i - 1) // 5
		local rang = (i - 1) % 5
		local f = Instance.new("Frame")
		f.Name = "Ligne" .. i
		f.Size = UDim2.new(0.5, -48, 0, 66)
		f.Position = UDim2.new(col * 0.5, 36 - col * 12, 0, 110 + rang * 74)
		f.BackgroundColor3 = if i <= 3 then RGB(50, 20, 30) else RGB(26, 22, 36)
		f.BorderSizePixel = 0
		f.Parent = fond
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 10)
		c.Parent = f
		local couleurRang = if i == 1
			then RGB(255, 205, 70)
			elseif i == 2 then RGB(214, 224, 240)
			elseif i == 3 then RGB(214, 140, 84)
			else RGB(169, 163, 201)
		local r =
			texte(f, `#{i}`, UDim2.new(0, 70, 0, 44), UDim2.fromOffset(12, 11), couleurRang, Enum.Font.GothamBlack)
		r.Name = "Rang"
		local tete = Instance.new("ImageLabel")
		tete.Name = "Tete"
		tete.BackgroundColor3 = RGB(40, 36, 56)
		tete.Size = UDim2.fromOffset(52, 52)
		tete.Position = UDim2.fromOffset(88, 7)
		tete.Image = ""
		tete.Parent = f
		local c2 = Instance.new("UICorner")
		c2.CornerRadius = UDim.new(1, 0)
		c2.Parent = tete
		local n = texte(f, "", UDim2.new(1, -330, 0, 36), UDim2.fromOffset(152, 15), RGB(255, 255, 255))
		n.Name = "Nom"
		n.TextTruncate = Enum.TextTruncate.AtEnd
		local v =
			texte(f, "", UDim2.new(0, 160, 0, 36), UDim2.new(1, -172, 0, 15), RGB(46, 211, 183), Enum.Font.GothamBlack)
		v.Name = "Valeur"
		v.TextXAlignment = Enum.TextXAlignment.Right
	end
	local pied =
		texte(fond, "", UDim2.new(0.7, 0, 0, 36), UDim2.new(0, 36, 1, -52), RGB(255, 200, 69), Enum.Font.GothamBlack)
	local aide = texte(
		fond,
		"Classement complet : bouton 🏆",
		UDim2.new(0.3, -72, 0, 28),
		UDim2.new(0.7, 36, 1, -48),
		RGB(169, 163, 201)
	)
	aide.TextXAlignment = Enum.TextXAlignment.Right
	return onglet, lignes, pied, aide
end

local function podium(parent: Instance): { BasePart }
	local base = Lieux.HallOfFame
	local marches: { BasePart } = {}
	-- 1er au centre, 2e à gauche (vu de l'allée), 3e à droite
	local defs = {
		{ X = 0, H = 3, Couleur = RGB(255, 200, 69), Texte = "1" },
		{ X = 5.2, H = 2, Couleur = RGB(200, 208, 222), Texte = "2" },
		{ X = -5.2, H = 1.3, Couleur = RGB(205, 127, 70), Texte = "3" },
	}
	for i, def in defs do
		local m = Outils.L(
			base,
			parent,
			"Marche" .. i,
			V(4.8, def.H, 4.8),
			V(def.X, def.H / 2 + 0.3, -8),
			def.Couleur,
			Enum.Material.Marble
		)
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.PixelsPerStud = 50
		sg.LightInfluence = 0.4
		sg.Parent = m
		local t = Instance.new("TextLabel")
		t.Name = "Nom"
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Text = def.Texte
		t.TextColor3 = RGB(20, 18, 26)
		t.TextScaled = true
		t.Font = Enum.Font.GothamBlack
		t.Parent = sg
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0.12, 0)
		pad.PaddingBottom = UDim.new(0.12, 0)
		pad.PaddingLeft = UDim.new(0.06, 0)
		pad.PaddingRight = UDim.new(0.06, 0)
		pad.Parent = t
		marches[i] = m
	end
	return marches
end

local function formater(cle: string, valeur: number): string
	if cle == "fortune" then
		return Grades.Court(valeur) .. " €"
	end
	return Grades.Court(valeur)
end

-- Construit le décor du Hall of Fame (sans l'écran animé)
function Classement.ConstruireHall(parent: Instance): (Model, BasePart, { BasePart })
	local hall, ecran = construireHall(parent)
	return hall, ecran, podium(hall)
end

function Classement.Initialiser(contexte: Contexte)
	ctx = contexte
	local remote = Instance.new("RemoteFunction")
	remote.Name = "Classement"
	remote.Parent = ReplicatedStorage:WaitForChild("Remotes")
	local derniereDemande: { [Player]: number } = {}
	remote.OnServerInvoke = function(joueur)
		-- au plus une demande par seconde
		local t = os.clock()
		if t - (derniereDemande[joueur] or 0) < 1 then
			return nil
		end
		derniereDemande[joueur] = t
		return Classement.Etat(joueur)
	end
	Players.PlayerRemoving:Connect(function(joueur)
		derniereDemande[joueur] = nil
	end)
	pcall(function()
		storeBannis = DataStoreService:GetDataStore("CL_Bannis_v1")
		storeProfils = DataStoreService:GetDataStore("CL_Profils_v1")
	end)

	-- Hall of Fame
	local monde = workspace:FindFirstChild("Monde") or workspace
	local hall, ecran, marches = Classement.ConstruireHall(monde)
	local onglet, lignes, pied, aide = construireEcran(ecran)
	local statues: { Model? } = {}
	local top3: { number } = {}
	local indexOnglet = 1

	mettreAJourPanneau = function()
		local t = Grades.Ecran[indexOnglet]
		onglet.Text = `{t.Icone} {string.upper(t.Nom)}`
		local joueur = Players:GetPlayers()[1]
		local liste: { Ligne } = cache[t.Cle] or {}
		local rang: number? = nil
		local valeur = 0
		if joueur and ctx.Partie(joueur) then
			valeur = Classement.Valeurs(ctx.Partie(joueur))[t.Cle]
			liste, rang = vuPar(joueur, t.Cle, valeur, ctx.Vip(joueur), 10)
		end
		for i, f in lignes do
			local l = liste[i]
			local nom = f:FindFirstChild("Nom") :: TextLabel
			local val = f:FindFirstChild("Valeur") :: TextLabel
			local tete = f:FindFirstChild("Tete") :: ImageLabel
			if l then
				nom.Text = (if l.Vip then "👑 " else "") .. l.Nom
				nom.TextColor3 = if l.Moi
					then RGB(255, 80, 100)
					elseif l.Vip then RGB(255, 205, 70)
					else RGB(255, 255, 255)
				val.Text = formater(t.Cle, l.Valeur)
				tete.Image = if l.Id > 0 then `rbxthumb://type=AvatarHeadShot&id={l.Id}&w=150&h=150` else ""
			else
				nom.Text = "—"
				nom.TextColor3 = RGB(90, 86, 110)
				val.Text = ""
				tete.Image = ""
			end
		end
		if joueur then
			pied.Text = if rang
				then `TOI : #{rang} · {formater(t.Cle, valeur)} {if t.Cle == "fortune" then "" else t.Unite}`
				else `TOI : hors du top 100 · {formater(t.Cle, valeur)}`
		else
			pied.Text = ""
		end
		aide.Text = if dispo
			then "Classement complet : bouton 🏆"
			else "Classement mondial actif une fois le jeu publié"
	end

	mettreAJourPodium = function()
		local liste = cache.abonnes or {}
		local ids = {}
		for i = 1, 3 do
			ids[i] = if liste[i] then liste[i].Id else 0
		end
		if ids[1] == top3[1] and ids[2] == top3[2] and ids[3] == top3[3] then
			return
		end
		top3 = ids
		for i = 1, 3 do
			local ancienne = statues[i]
			if ancienne then
				ancienne:Destroy()
				statues[i] = nil
			end
			local marche = marches[i]
			local nomLabel = (marche:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui):FindFirstChild(
					"Nom"
				) :: TextLabel
			local l = liste[i]
			nomLabel.Text = if l then `{i}  {l.Nom}` else tostring(i)
			if l and l.Id > 0 then
				local ok, modele = pcall(function()
					return Players:CreateHumanoidModelFromUserId(l.Id)
				end)
				if ok and modele then
					local m = modele :: Model
					m.Name = "Statue" .. i
					for _, part in m:GetDescendants() do
						if part:IsA("BasePart") then
							part.Anchored = true
							part.CanCollide = false
							part.CanQuery = false
						end
					end
					local h = m:FindFirstChildOfClass("Humanoid")
					if h then
						h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
					end
					local _, taille = m:GetBoundingBox()
					local dessus = marche.CFrame * CFrame.new(0, marche.Size.Y / 2 + taille.Y / 2, 0)
					-- la statue regarde l'allée (vers -Z)
					m:PivotTo(CFrame.new(dessus.Position) * CFrame.Angles(0, 0, 0))
					m.Parent = hall
					statues[i] = m
					-- la phrase de profil du créateur, au-dessus de sa statue (idée 39)
					task.spawn(function()
						local profil = Classement.LireProfil(l.Id)
						local phrase = if type(profil) == "table" and type(profil.Phrase) == "string"
							then profil.Phrase
							else ""
						local tete = m:FindFirstChild("Head") :: BasePart?
						if phrase ~= "" and tete and m.Parent then
							local bb = Instance.new("BillboardGui")
							bb.Name = "Phrase"
							bb.Size = UDim2.fromOffset(260, 56)
							bb.StudsOffset = Vector3.new(0, 3.2, 0)
							bb.MaxDistance = 60
							bb.Parent = tete
							local bulle = Instance.new("TextLabel")
							bulle.Size = UDim2.fromScale(1, 1)
							bulle.BackgroundColor3 = RGB(255, 255, 255)
							bulle.BackgroundTransparency = 0.1
							bulle.TextColor3 = RGB(20, 18, 26)
							bulle.Font = Enum.Font.GothamBold
							bulle.TextScaled = true
							bulle.TextWrapped = true
							bulle.Text = `« {phrase} »`
							bulle.Parent = bb
							local coin = Instance.new("UICorner")
							coin.CornerRadius = UDim.new(0, 12)
							coin.Parent = bulle
							local pad = Instance.new("UIPadding")
							pad.PaddingLeft = UDim.new(0, 8)
							pad.PaddingRight = UDim.new(0, 8)
							pad.PaddingTop = UDim.new(0, 4)
							pad.PaddingBottom = UDim.new(0, 4)
							pad.Parent = bulle
						end
					end)
				end
			end
		end
	end

	-- l'écran change de classement toutes les 8 s
	task.spawn(function()
		while true do
			mettreAJourPanneau()
			task.wait(8)
			indexOnglet = indexOnglet % #Grades.Ecran + 1
		end
	end)
	-- relecture du top 100
	task.spawn(function()
		while true do
			lireBannis()
			relire()
			task.wait(RELECTURE)
		end
	end)
end

return Classement
