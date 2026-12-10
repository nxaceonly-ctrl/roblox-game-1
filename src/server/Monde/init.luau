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

type Objet = Catalogue.Objet

export type Actions = {
	Acheter: (joueur: Player, id: string) -> (),
	Travailler: (joueur: Player) -> (),
	Dormir: (joueur: Player) -> (),
	Filmer: (joueur: Player, formatId: string) -> (),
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

local function installer(objet: Objet)
	local m = Objets.Construire(objet.Id)
	m:PivotTo(Catalogue.CF(objet))
	m.Parent = dossierObjets
	if objet.Id == "lampe_bureau" then
		clignoter(m)
	end
end

function Monde.AfficherAppart(possedes: { string })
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
			e.Prompt.ActionText = `Niveau {objet.Niveau} requis`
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
	return Appart.Siege()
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
	local function zoneSetup(nom: string, pos: Vector3, texte: string, format: string)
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
			actions.Filmer(joueur, format)
		end)
	end
	zoneSetup("ZoneShort", Lieux.B(-2.5, 4.5, 2.2), "Filmer un Short", "short")
	zoneSetup("ZoneGaming", Lieux.B(2.5, 4.5, 2.2), "Filmer une vidéo gaming", "gaming")

	dossierObjets = Outils.Dossier("ObjetsDuJoueur", racine)
	dossierCartons = Outils.Dossier("Cartons", racine)

	Pnj.Installer(racine)
	Ambiance.AllerA(8, 0)
end

return Monde
