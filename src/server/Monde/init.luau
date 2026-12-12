--!strict
-- Le monde : construit la ville, l'appart et le magasin, puis affiche ce que le joueur possède
-- (setup, lit, meubles) et les cartons livrés devant la porte.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalogue = require(ReplicatedStorage.Shared.Catalogue)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Objets = require(ReplicatedStorage.Shared.Objets)
local Outils = require(ReplicatedStorage.Shared.Outils)
local Lieux = require(ReplicatedStorage.Shared.Lieux)

local Ambiance = require(script.Ambiance)
local Ville = require(script.Ville)
local Appart = require(script.Appart)
local Magasin = require(script.Magasin)
local Pnj = require(script.Pnj)
local Quartiers = require(script.Quartiers)
local Districts = require(script.Districts)
local Maisons = require(script.Maisons)
local Createurs = require(ReplicatedStorage.Shared.Createurs)

local reperesMonde: Quartiers.Reperes? = nil

type Objet = Catalogue.Objet

export type Actions = {
	Acheter: (joueur: Player, id: string) -> (),
	Travailler: (joueur: Player) -> (),
	Dormir: (joueur: Player) -> (),
	Filmer: (joueur: Player, lieu: string) -> (),
	OuvrirCarton: (joueur: Player, index: number) -> (),
}

local RGB = Color3.fromRGB
local V = Vector3.new

local Monde = {}

local racine: Folder
local dossierObjets: Folder
local dossierCartons: Folder
local actions: Actions
local etiquettes: { [string]: Magasin.Etiquette } = {}

Monde.Points = nil :: Quartiers.Points?
Monde.Voisins = {} :: { [string]: Model }

-- ---------------------------------------------------------------- objets du joueur

local function clignoter(m: Model)
	local ampoule = m:FindFirstChild("AmpouleClignotante", true) :: BasePart?
	if not ampoule then
		return
	end
	local lumieres = {}
	for _, l in ampoule:GetChildren() do
		if l:IsA("Light") then
			table.insert(lumieres, l)
		end
	end
	task.spawn(function()
		while m.Parent do
			task.wait(math.random(25, 70) / 10)
			for _ = 1, math.random(1, 3) do
				for _, l in lumieres do
					l.Enabled = false
				end
				ampoule.Material = Enum.Material.SmoothPlastic
				task.wait(0.05 + math.random() * 0.08)
				for _, l in lumieres do
					l.Enabled = true
				end
				ampoule.Material = Enum.Material.Neon
				task.wait(0.04 + math.random() * 0.1)
			end
		end
	end)
end

-- état de la maison (lot 4) : logement où l'on vit, meubles déplacés, thème
export type EtatMaison = {
	Logement: string,
	Logements: { string },
	Pieces: { string },
	Deco: { [string]: { X: number, Z: number, R: number } },
	Theme: string,
	Trophees: { string },
}
local maison: EtatMaison =
	{ Logement = "loft", Logements = { "loft" }, Pieces = {}, Deco = {}, Theme = "neon", Trophees = {} }
local dernierPossedes: { string } = {}

local function placement(objet: Objet): CFrame
	local rot = CFrame.Angles(0, math.rad(objet.Rotation), 0)
	local rep = Maisons.Repere(maison.Logement)
	if objet.Repere == "Bureau" then
		return rep.Bureau * CFrame.new(objet.Position) * rot
	elseif objet.Categorie == "Lit" then
		return rep.Lit * CFrame.new(objet.Position - Lieux.Lit) * rot
	elseif objet.Categorie == "Meuble" then
		local d = maison.Deco[objet.Id]
		if d then
			return Lieux.Appart * CFrame.new(d.X, objet.Position.Y, d.Z) * CFrame.Angles(0, math.rad(d.R), 0)
		end
	end
	return Catalogue.CF(objet)
end
Monde.Placement = placement

local function installer(objet: Objet)
	local m = Objets.Construire(objet.Id)
	m:PivotTo(placement(objet))
	m:SetAttribute("IdObjet", objet.Id)
	m.Parent = dossierObjets
	if objet.Id == "lampe_bureau" then
		clignoter(m)
	end
end

function Monde.AfficherAppart(possedes: { string })
	dernierPossedes = possedes
	dossierObjets:ClearAllChildren()
	for _, categorie in Catalogue.CategoriesAGamme do
		local objet = Catalogue.Installe(possedes, categorie)
		if objet then
			installer(objet)
		end
	end
	for _, id in possedes do
		local objet = Catalogue.Obtenir(id)
		if objet and objet.Categorie == "Meuble" then
			installer(objet)
		end
	end
	Maisons.AppliquerTheme(maison.Theme, dossierObjets)
end

-- Applique l'état de la maison (logement, pièces, déco, thème, trophées) et réinstalle les objets
function Monde.ReglerMaison(etat: EtatMaison)
	maison = etat
	Maisons.Afficher(etat.Logements, etat.Pieces, etat.Logement)
	Maisons.AfficherTrophees(etat.Trophees)
	Monde.AfficherAppart(dernierPossedes)
end

function Monde.AfficherExclusifs(ids: { string }, pseudo: string, marque: string?, couleur: string?)
	Maisons.AfficherExclusifs(ids, pseudo, marque, couleur)
end

function Monde.Logement(): string
	return maison.Logement
end

-- ---------------------------------------------------------------- cartons

function Monde.PositionCarton(i: number): CFrame
	local rangee = (i - 1) // 4
	local colonne = (i - 1) % 4
	local x = Lieux.Cartons.X - 3 + colonne * 2.1
	local y = Lieux.Cartons.Y + rangee * 1.7
	return CFrame.new(x, y, Lieux.Cartons.Z) * CFrame.Angles(0, math.rad(((i * 37) % 13) - 6), 0)
end

local function carton(i: number, objet: Objet): Model
	local m = Outils.Modele("Carton", dossierCartons)
	local base = Monde.PositionCarton(i)
	local brun = RGB(190, 145, 95)
	local corps = Outils.L(base, m, "Corps", V(2.0, 1.6, 1.7), V(0, 0.8, 0), brun, Enum.Material.Cardboard)
	-- rabats (le client les ouvre pendant le déballage)
	Outils.L(base, m, "RabatG", V(1.0, 0.05, 1.7), V(-0.5, 1.62, 0), RGB(180, 135, 88), Enum.Material.Cardboard)
	Outils.L(base, m, "RabatD", V(1.0, 0.05, 1.7), V(0.5, 1.62, 0), RGB(180, 135, 88), Enum.Material.Cardboard)
	Outils.L(base, m, "Scotch", V(0.35, 0.06, 1.72), V(0, 1.64, 0), RGB(215, 185, 135), Enum.Material.SmoothPlastic)
	local etiquette = Outils.L(
		base,
		m,
		"Etiquette",
		V(1.2, 0.7, 0.02),
		V(0.2, 0.9, 0.86),
		RGB(250, 250, 250),
		Enum.Material.SmoothPlastic
	)
	Outils.Texte(etiquette, Enum.NormalId.Back, `ÉLECTRO COMPTOIR\n{objet.Nom}`, RGB(30, 30, 40), Enum.Font.GothamBold)
	Outils.L(base, m, "Logo", V(0.5, 0.5, 0.02), V(-0.6, 1.1, 0.86), RGB(70, 190, 255), Enum.Material.SmoothPlastic)
	m.PrimaryPart = corps
	m.WorldPivot = base
	m:SetAttribute("Objet", objet.Id)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Ouvrir le carton"
	pp.ObjectText = objet.Nom
	pp.HoldDuration = 0.4
	pp.RequiresLineOfSight = false
	pp.MaxActivationDistance = 8
	pp.Parent = corps
	pp.Triggered:Connect(function(joueur)
		actions.OuvrirCarton(joueur, i)
	end)
	return m
end

function Monde.AfficherCartons(cartons: { string })
	dossierCartons:ClearAllChildren()
	for i, id in cartons do
		local objet = Catalogue.Obtenir(id)
		if objet then
			carton(i, objet)
		end
	end
end

-- ---------------------------------------------------------------- magasin

function Monde.MettreAJourMagasin(abonnes: number, possedes: { string }, commandes: { string })
	local niveau = Niveaux.Pour(abonnes).Numero
	for id, e in etiquettes do
		local objet = Catalogue.Obtenir(id)
		if not objet then
			continue
		end
		local dejaMieux = objet.Categorie ~= "Meuble"
			and Catalogue.MeilleureGamme(possedes, objet.Categorie) >= objet.Gamme
		local possede = table.find(possedes, id) ~= nil or table.find(commandes, id) ~= nil
		if possede or dejaMieux then
			e.Prompt.ActionText = "Déjà à toi"
			e.Prompt.Enabled = false
			e.Prix.Text = "✓ À toi"
			e.Prix.BackgroundColor3 = RGB(120, 220, 140)
		elseif niveau < objet.Niveau then
			e.Prompt.Enabled = true
			e.Prompt.ActionText = `Titre « {Niveaux.Liste[objet.Niveau].Titre} » requis`
			e.Prix.Text = `🔒 Niv. {objet.Niveau}`
			e.Prix.BackgroundColor3 = RGB(255, 140, 140)
		else
			e.Prompt.Enabled = true
			e.Prompt.ActionText = `Acheter ({objet.Prix} €)`
			e.Prix.Text = `{objet.Prix} €`
			e.Prix.BackgroundColor3 = RGB(255, 255, 255)
		end
	end
end

-- ---------------------------------------------------------------- divers

function Monde.ReglerHeure(heure: number, duree: number?)
	Ambiance.AllerA(heure, duree)
end

function Monde.Siege(): Seat?
	return Maisons.Repere(maison.Logement).Siege or Appart.Siege()
end

function Monde.Vendeur(animation: string)
	Pnj.Vendeur(animation)
end

function Monde.Construire(actionsDuJeu: Actions)
	actions = actionsDuJeu
	racine = Outils.Dossier("Monde", workspace)

	Ambiance.Installer()
	Ville.Construire(racine)
	local zoneLit = Appart.Construire(racine)
	etiquettes = Magasin.Construire(racine, { Acheter = actions.Acheter, Travailler = actions.Travailler })

	-- action « Dormir » sur le lit
	local ppLit = Instance.new("ProximityPrompt")
	ppLit.ActionText = "Dormir"
	ppLit.ObjectText = "Passer au jour suivant"
	ppLit.HoldDuration = 0.6
	ppLit.RequiresLineOfSight = false
	ppLit.MaxActivationDistance = 9
	ppLit.Parent = zoneLit
	ppLit.Triggered:Connect(actions.Dormir)

	-- actions du coin setup : deux zones invisibles devant le bureau
	local function zoneSetup(nom: string, pos: Vector3, texte: string, lieu: string)
		local z = Outils.P({
			Nom = nom,
			Taille = V(2, 2, 2),
			Pos = pos,
			Parent = racine,
			Collision = false,
			Transparence = 1,
		})
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText = texte
		pp.ObjectText = "Coin setup"
		pp.HoldDuration = 0.3
		pp.RequiresLineOfSight = false
		pp.MaxActivationDistance = 7
		pp.Parent = z
		pp.Triggered:Connect(function(joueur)
			actions.Filmer(joueur, lieu)
		end)
	end
	zoneSetup("ZoneTournage", Lieux.B(0, 4.5, 2.2), "Tourner une vidéo", "bureau")

	dossierObjets = Outils.Dossier("ObjetsDuJoueur", racine)
	dossierCartons = Outils.Dossier("Cartons", racine)

	-- le reste de la ville, les points d'activité et les voisins
	local points, reperes = Quartiers.Construire(racine)
	Monde.Points = points
	reperesMonde = reperes
	Quartiers.Point(racine, Lieux.A(9.6, 4, 2.85), "frigo", "Manger un morceau", "Frigo", 0.4, 7)
	Quartiers.Point(racine, Lieux.A(10.6, 4, 11.4), "cuisine", "Tourner une vidéo cuisine", "Ta cuisine", 0.4, 7)
	Quartiers.Point(racine, Lieux.A(20.6, 4, 7.2), "douche", "Prendre une douche", "Salle de bain", 0.5, 6)

	-- les nouveaux quartiers (centre-ville, plage et fête foraine, villas)
	Districts.Construire(racine)
	-- les logements du lot 4 (studio fond vert, toit-terrasse, villa) et le mur des trophées
	Maisons.Construire(racine, { Filmer = actions.Filmer, Dormir = actions.Dormir }, zoneLit)
	-- petits boulots du café : serveur (derrière le comptoir) et livreur (devant la vitrine)
	local TT = Lieux.HauteurTrottoir
	Quartiers.Point(
		racine,
		Vector3.new(47, TT + 3.5, -38),
		"boulot_serveur",
		"Servir au café (2 h)",
		"Boulot : serveur",
		0.5,
		7
	)
	Quartiers.Point(
		racine,
		Vector3.new(44, TT + 2.5, -15),
		"boulot_livreur",
		"Faire des livraisons",
		"Boulot : livreur",
		0.5,
		8
	)

	-- point du meet-up de fans, devant la fontaine
	Quartiers.Point(
		racine,
		((reperes.Parc.Fontaine or CFrame.identity) * CFrame.new(0, 2.5, 16)).Position,
		"meetup",
		"Commencer le meet-up",
		"Meet-up de fans",
		0.4,
		10
	)

	-- d'autres lieux de tournage en ville
	local T = Lieux.HauteurTrottoir
	local basket = reperes.Parc.Basket or CFrame.identity
	local glacier = reperes.Parc.Glacier or CFrame.identity
	local spots: { { any } } = {
		{ "vlog_basket", (basket * CFrame.new(6, 2.5, 13)).Position, "Terrain de basket" },
		{ "vlog_glacier", (glacier * CFrame.new(6, 2.5, 7)).Position, "Glacier du parc" },
		{ "vlog_police", Vector3.new(96, T + 2.5, 17), "Devant le commissariat" },
		{ "vlog_lilas", Vector3.new(84, T + 2.5, -132), "Rue des Lilas" },
		{ "vlog_magasin", Vector3.new(-8, T + 2.5, 17), "Vitrine d'Électro Comptoir" },
	}
	for _, s in spots do
		Quartiers.Point(racine, s[2], s[1], "Tourner une vidéo", s[3], 0.5, 9)
	end

	Pnj.Installer(racine)
	local dossierVoisins = Outils.Dossier("Voisins", racine)
	local voisins: { Pnj.Voisin } = {
		{
			Id = "lefevre",
			Nom = "Mme Lefèvre",
			Look = {
				Peau = RGB(240, 205, 180),
				Haut = RGB(150, 90, 160),
				Bas = RGB(60, 60, 80),
				Cheveux = RGB(200, 200, 205),
				CheveuxLongs = true,
				Lunettes = true,
			},
			Lieu = reperes.Maisons[1],
		},
		{
			Id = "diallo",
			Nom = "M. Diallo",
			Look = {
				Peau = RGB(100, 70, 50),
				Haut = RGB(230, 150, 50),
				Bas = RGB(60, 70, 90),
				Cheveux = RGB(20, 15, 10),
			},
			Lieu = reperes.Maisons[2],
		},
		{
			Id = "jules",
			Nom = "Jules",
			Look = {
				Peau = RGB(245, 210, 180),
				Haut = RGB(220, 60, 60),
				Bas = RGB(50, 80, 150),
				Casquette = RGB(40, 120, 200),
			},
			Lieu = (reperes.Parc.Basket or CFrame.identity)
				* CFrame.new(-4, 3, 13)
				* CFrame.Angles(0, math.rad(180), 0),
			Taille = 0.75,
		},
		{
			Id = "albert",
			Nom = "Albert",
			Look = {
				Peau = RGB(235, 200, 175),
				Haut = RGB(110, 90, 70),
				Bas = RGB(80, 75, 70),
				Cheveux = RGB(235, 235, 235),
				Lunettes = true,
			},
			Lieu = (reperes.Parc.BancAlbert or CFrame.identity) * CFrame.new(0, 2.4, 0.2),
			Assis = true,
		},
		{
			Id = "ines",
			Nom = "Inès",
			Look = {
				Peau = RGB(200, 150, 115),
				Haut = RGB(40, 90, 70),
				Bas = RGB(40, 40, 45),
				Cheveux = RGB(40, 25, 15),
				CheveuxLongs = true,
				Badge = "INÈS",
			},
			Lieu = reperes.Barista,
		},
		{
			Id = "moreau",
			Nom = "Agente Moreau",
			Look = {
				Peau = RGB(225, 185, 150),
				Haut = RGB(30, 45, 90),
				Bas = RGB(25, 30, 50),
				Cheveux = RGB(150, 90, 40),
				CheveuxLongs = true,
				Casquette = RGB(25, 35, 70),
				Badge = "POLICE",
			},
			Lieu = reperes.Agente,
		},
		{
			Id = "sami",
			Nom = "Sami",
			Look = {
				Peau = RGB(190, 140, 100),
				Haut = RGB(60, 60, 70),
				Bas = RGB(90, 110, 150),
				Cheveux = RGB(25, 20, 15),
			},
			Lieu = reperes.Glycines,
		},
	}
	-- les créateurs de la ville (on peut sympathiser et tourner des collabs)
	local fontaine = reperes.Parc.Fontaine or CFrame.identity
	local lieuxCreateurs: { [string]: CFrame } = {
		nina = fontaine * CFrame.new(-15, 3, 6) * CFrame.Angles(0, math.rad(-60), 0),
		momo = glacier * CFrame.new(-6, 3, 8) * CFrame.Angles(0, math.rad(150), 0),
		lina = reperes.Arcade * CFrame.new(2.8, 3, 3.6) * CFrame.Angles(0, math.rad(200), 0),
		zoe = (reperes.Parc.AireDeJeux or CFrame.identity) * CFrame.new(16, 3, 16) * CFrame.Angles(0, math.rad(45), 0),
		prof = CFrame.new(-16, T + 3, 17.5),
		kevin = CFrame.new(84, T + 3, 64) * CFrame.Angles(0, math.rad(90), 0),
		max = CFrame.new(-44, T, -86) * CFrame.Angles(0, math.rad(-90), 0) * CFrame.new(9, 3, 7),
	}
	for _, c in Createurs.Liste do
		table.insert(voisins, {
			Id = c.Id,
			Nom = c.Nom,
			Etiquette = `{c.Nom} · 🎥 {c.Chaine}`,
			Activite = "createur_" .. c.Id,
			Look = {
				Peau = c.Peau,
				Haut = c.Haut,
				Bas = c.Bas,
				Cheveux = c.Cheveux,
				CheveuxLongs = c.CheveuxLongs,
				Casquette = c.Casquette,
				Lunettes = c.Lunettes,
			},
			Lieu = lieuxCreateurs[c.Id] or CFrame.new(0, -50, 0),
		})
	end
	Monde.Voisins = {} :: { [string]: Model }
	for _, v in voisins do
		task.spawn(function()
			local m = Pnj.Voisin(dossierVoisins, v)
			if m then
				Monde.Voisins[v.Id] = m
			end
		end)
	end
	Ambiance.AllerA(8, 0)
end

-- La foule du meet-up autour de la fontaine (0 : elle repart)
local dossierFoule: Folder? = nil
function Monde.Foule(combien: number)
	if dossierFoule then
		dossierFoule:Destroy()
		dossierFoule = nil
	end
	if combien <= 0 or not reperesMonde then
		return
	end
	local fontaine = reperesMonde.Parc.Fontaine or CFrame.identity
	local d = Instance.new("Folder")
	d.Name = "FouleMeetUp"
	d.Parent = workspace:FindFirstChild("Monde") or workspace
	dossierFoule = d
	local centre = fontaine.Position
	for i = 1, combien do
		task.spawn(function()
			local angle = math.rad(-40 + (i - 1) * (80 / math.max(1, combien - 1))) + math.pi / 2
			local rayon = 15 + (i % 3) * 3
			local pos = centre + Vector3.new(math.cos(angle) * rayon, 3, math.sin(angle) * rayon)
			local cf = CFrame.lookAt(pos, Vector3.new(centre.X, pos.Y, centre.Z))
			local m = Pnj.Figurant(d, "Fan", nil, cf, false)
			local tete = m and m:FindFirstChild("Head") :: BasePart?
			if tete and i % 3 == 0 then
				Outils.Etiquette(
					tete,
					if i % 2 == 0 then "❤ ON T'AIME ❤" else "📸 SELFIE ?",
					Vector3.new(0, 2.2, 0),
					30
				)
			end
		end)
	end
end

function Monde.Geste(idVoisin: string, animation: string)
	Pnj.Geste(Monde.Voisins and Monde.Voisins[idVoisin], animation)
end

return Monde
