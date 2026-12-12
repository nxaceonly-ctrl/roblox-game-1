--!strict
-- La vie en ville (lot 3) : besoins (faim, hygiène), météo et événements, boutiques du centre-ville,
-- petits boulots en mini-jeux (caissier, serveur, livreur), bus, véhicules, animal de compagnie,
-- banque, activités de la plage et de la fête foraine, PNJ du jour et du soir.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")

local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Securite = require(script.Parent.Securite)
local Meteo = require(ReplicatedStorage.Shared.Meteo)
local Vehicules = require(ReplicatedStorage.Shared.Vehicules)
local Animaux = require(ReplicatedStorage.Shared.Animaux)
local Anims = require(ReplicatedStorage.Shared.Anims)
local Voiture = require(ReplicatedStorage.Shared.Voiture)
local Outils = require(ReplicatedStorage.Shared.Outils)
local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Maison = require(ReplicatedStorage.Shared.Maison)
local Donnees = require(script.Parent.Donnees)
local Districts = require(script.Parent.Monde.Districts)
local Pnj = require(script.Parent.Monde.Pnj)
local Quartiers = require(script.Parent.Monde.Quartiers)

type Partie = Donnees.Partie

export type Contexte = {
	Partie: (joueur: Player) -> Partie?,
	Occupe: (joueur: Player) -> boolean,
	SetOccupe: (joueur: Player, occupe: boolean) -> (),
	Depenser: (joueur: Player, p: Partie, heures: number, energie: number) -> boolean,
	Avancer: (joueur: Player, p: Partie, heures: number, energie: number) -> (),
	EnergieMax: (p: Partie) -> number,
	Notifier: (joueur: Player, texte: string, genre: string?) -> (),
	EnvoyerEtat: (joueur: Player) -> (),
	Dialogue: (joueur: Player, nom: string, texte: string) -> (),
	Choix: (joueur: Player, titre: string, texte: string, options: { string }, bloques: { boolean }?) -> number,
	MiniJeu: (joueur: Player, titre: string, jeu: string, facilite: number) -> number,
	Scene: (joueur: Player, nom: string, donnees: any) -> (),
	Compter: (joueur: Player, p: Partie, cle: string, n: number?) -> (),
	RemoteBoutique: RemoteEvent,
}

local VieVille = {}
local ctx: Contexte

local function niveau(p: Partie): number
	return Niveaux.Pour(p.Abonnes).Numero
end

local function premiereFois(p: Partie, cle: string): boolean
	if p.Journee[cle] then
		return false
	end
	p.Journee[cle] = true
	return true
end

-- ---------------------------------------------------------------- banque

function VieVille.Banque(p: Partie, libelle: string, montant: number)
	if montant == 0 then
		return
	end
	table.insert(p.Banque, 1, { Jour = p.Jour, Libelle = libelle, Montant = math.floor(montant) })
	while #p.Banque > 30 do
		table.remove(p.Banque)
	end
end

local function payer(joueur: Player, p: Partie, prix: number, libelle: string): boolean
	if p.Argent < prix then
		ctx.Notifier(joueur, `Pas assez d'argent : il faut {prix} €.`, "erreur")
		return false
	end
	p.Argent -= prix
	VieVille.Banque(p, libelle, -prix)
	return true
end

local function gagner(p: Partie, montant: number, libelle: string)
	p.Argent += montant
	VieVille.Banque(p, libelle, montant)
end

-- ---------------------------------------------------------------- besoins

-- Fait baisser la faim et l'hygiène selon le temps passé depuis le dernier calcul
function VieVille.Besoins(joueur: Player, p: Partie)
	local maintenant = p.Jour * 24 + p.Heure
	local heures = maintenant - p.Horloge
	if heures <= 0 then
		p.Horloge = maintenant
		return
	end
	p.Horloge = maintenant
	local avantFaim = p.Faim
	p.Faim = math.max(0, p.Faim - heures * 5)
	p.Hygiene = math.max(0, p.Hygiene - heures * 3.5)
	if p.Faim < 25 then
		-- le ventre vide fatigue
		p.Energie = math.max(0, p.Energie - heures * 2)
	end
	if avantFaim >= 25 and p.Faim < 25 then
		ctx.Notifier(joueur, "🍔 Tu as faim ! Mange quelque chose (frigo, café, supérette…).", "erreur")
	end
	if p.Hygiene < 30 and p.Hygiene + heures * 3.5 >= 30 then
		ctx.Notifier(joueur, "🚿 Tu commences à sentir… Une douche s'impose (salle de bain).", "erreur")
	end
end

-- La nuit : on se réveille un peu affamé
function VieVille.Nuit(p: Partie)
	p.Faim = math.max(0, p.Faim - 25)
	p.Hygiene = math.max(0, p.Hygiene - 15)
	p.Horloge = p.Jour * 24 + p.Heure
	-- intérêts du livret (1 % par jour, sur 5 000 € au plus)
	if p.Livret > 0 then
		local interets = math.floor(math.min(p.Livret, 5000) * (if p.Competences.placement then 0.02 else 0.01))
		if interets > 0 then
			p.Livret += interets
			VieVille.Banque(p, "Intérêts du livret", interets)
		end
	end
	-- l'animal a faim et s'ennuie un peu
	local a = p.Animal
	if a.Espece ~= "" then
		a.Faim = math.max(0, a.Faim - 30)
		a.Bonheur = math.max(0, a.Bonheur - (if a.Faim < 30 then 30 else 15))
	end
	p.Frais = p.Frais -- les produits frais tiennent jusqu'à la prochaine vidéo cuisine
end

-- Peut-on agir ? (bloque si on meurt de faim, sauf pour manger)
function VieVille.PeutAgir(joueur: Player, p: Partie, energie: number): boolean
	if energie > 0 and p.Faim <= 0 then
		ctx.Notifier(joueur, "Tu as trop faim pour ça. Mange d'abord !", "erreur")
		return false
	end
	return true
end

function VieVille.Manger(p: Partie, faim: number)
	p.Faim = math.min(100, p.Faim + faim)
end

-- Bonus et malus de tournage venant de la vie en ville
function VieVille.EffetTournage(p: Partie, formatId: string, exterieur: boolean, lieu: string): (number, { string })
	local bonus = 0
	local lignes = {}
	local m, texte = Meteo.Effet(p.Jour, formatId, exterieur)
	if texte then
		bonus += m
		table.insert(lignes, texte)
	end
	if p.Hygiene < 30 then
		bonus -= 0.5
		table.insert(lignes, "🚿 Tu n'as pas l'air très frais à l'image : -0,5 étoile")
	end
	if p.Faim < 25 then
		bonus -= 0.25
		table.insert(lignes, "🍔 Ton ventre gargouille pendant la prise : -0,25 étoile")
	end
	local a = p.Animal
	local espece = Animaux.Obtenir(a.Espece)
	if espece and a.Bonheur >= 50 and lieu ~= "cuisine" then
		bonus += 0.25
		table.insert(lignes, `{espece.Emoji} {a.Nom} fait une apparition : +0,25 étoile`)
	end
	if formatId == "cuisine" and p.Frais then
		p.Frais = false
		bonus += 0.5
		table.insert(lignes, "🧺 Produits frais du marché : +0,5 étoile")
	end
	if p.Jour - p.Coupe.Jour <= 2 and p.Coupe.Genre ~= "" then
		bonus += 0.25
		table.insert(lignes, "💇 Nouvelle coupe, nouveau style : +0,25 étoile")
	end
	if p.Tenue ~= "" then
		bonus += 0.15
	end
	return bonus, lignes
end

-- ---------------------------------------------------------------- tenues

local TENUES: { { Id: string, Nom: string, Prix: number, Niveau: number, Haut: Color3, Bas: Color3 } } = {
	{
		Id = "sweat",
		Nom = "Sweat créateur",
		Prix = 30,
		Niveau = 1,
		Haut = Color3.fromRGB(255, 59, 92),
		Bas = Color3.fromRGB(40, 40, 50),
	},
	{
		Id = "jean",
		Nom = "Veste en jean",
		Prix = 45,
		Niveau = 1,
		Haut = Color3.fromRGB(70, 110, 170),
		Bas = Color3.fromRGB(30, 30, 35),
	},
	{
		Id = "sport",
		Nom = "Look sport",
		Prix = 35,
		Niveau = 2,
		Haut = Color3.fromRGB(240, 240, 240),
		Bas = Color3.fromRGB(20, 20, 25),
	},
	{
		Id = "ete",
		Nom = "Tenue d'été",
		Prix = 25,
		Niveau = 2,
		Haut = Color3.fromRGB(250, 200, 60),
		Bas = Color3.fromRGB(230, 220, 200),
	},
	{
		Id = "neon",
		Nom = "Hoodie néon",
		Prix = 60,
		Niveau = 3,
		Haut = Color3.fromRGB(46, 211, 183),
		Bas = Color3.fromRGB(139, 108, 255),
	},
	{
		Id = "gala",
		Nom = "Costume de gala",
		Prix = 140,
		Niveau = 5,
		Haut = Color3.fromRGB(25, 25, 30),
		Bas = Color3.fromRGB(25, 25, 30),
	},
}
VieVille.Tenues = TENUES

-- les accessoires sont des pièces soudées à la tête ou au torse
local function accessoires(perso: Model, portes: { string })
	local ancien = perso:FindFirstChild("Accessoires")
	if ancien then
		ancien:Destroy()
	end
	local tete = perso:FindFirstChild("Head") :: BasePart?
	local torse = (perso:FindFirstChild("UpperTorso") or perso:FindFirstChild("Torso")) :: BasePart?
	if not tete or #portes == 0 then
		return
	end
	local dossier = Instance.new("Folder")
	dossier.Name = "Accessoires"
	dossier.Parent = perso
	local h = tete.Size.Y
	local function piece(
		support: BasePart,
		taille: Vector3,
		decalage: CFrame,
		couleur: Color3,
		mat: Enum.Material,
		forme: Enum.PartType?
	)
		local x = Instance.new("Part")
		x.Name = "Accessoire"
		x.Size = taille
		x.Color = couleur
		x.Material = mat
		x.CanCollide = false
		x.CanQuery = false
		x.CanTouch = false
		x.Massless = true
		x.TopSurface = Enum.SurfaceType.Smooth
		x.BottomSurface = Enum.SurfaceType.Smooth
		if forme then
			x.Shape = forme
		end
		x.CFrame = support.CFrame * decalage
		local w = Instance.new("WeldConstraint")
		w.Part0 = support
		w.Part1 = x
		w.Parent = x
		x.Parent = dossier
	end
	local cyl = CFrame.Angles(0, 0, math.rad(90))
	for _, id in portes do
		if id == "casquette" or id == "casquette_or" then
			local orr = id == "casquette_or"
			piece(
				tete,
				Vector3.new(0.5, 1.3, 1.3),
				CFrame.new(0, h * 0.42, 0.05) * cyl,
				if orr then Color3.fromRGB(245, 195, 60) else Color3.fromRGB(220, 40, 60),
				if orr then Enum.Material.Foil else Enum.Material.Fabric,
				Enum.PartType.Cylinder
			)
			piece(
				tete,
				Vector3.new(1.1, 0.08, 0.7),
				CFrame.new(0, h * 0.3, -0.75),
				if orr then Color3.fromRGB(230, 175, 40) else Color3.fromRGB(200, 30, 50),
				if orr then Enum.Material.Foil else Enum.Material.Fabric
			)
		elseif id == "bonnet" then
			piece(
				tete,
				Vector3.new(1.35, 0.85, 1.35),
				CFrame.new(0, h * 0.42, 0.05),
				Color3.fromRGB(240, 180, 60),
				Enum.Material.Fabric,
				Enum.PartType.Ball
			)
			piece(
				tete,
				Vector3.new(0.35, 0.35, 0.35),
				CFrame.new(0, h * 0.85, 0.05),
				Color3.fromRGB(250, 250, 245),
				Enum.Material.Fabric,
				Enum.PartType.Ball
			)
		elseif id == "lunettes" then
			piece(
				tete,
				Vector3.new(1.15, 0.28, 0.08),
				CFrame.new(0, h * 0.08, -0.62),
				Color3.fromRGB(15, 15, 18),
				Enum.Material.Glass
			)
		elseif id == "casque" then
			piece(
				tete,
				Vector3.new(1.4, 0.14, 0.25),
				CFrame.new(0, h * 0.55, 0),
				Color3.fromRGB(30, 30, 34),
				Enum.Material.SmoothPlastic
			)
			for _, cote in { -1, 1 } do
				piece(
					tete,
					Vector3.new(0.3, 0.7, 0.7),
					CFrame.new(cote * 0.68, 0, 0) * cyl * CFrame.Angles(0, 0, math.rad(-90)),
					Color3.fromRGB(139, 108, 255),
					Enum.Material.SmoothPlastic,
					Enum.PartType.Cylinder
				)
			end
		elseif id == "chaine" and torse then
			piece(
				torse,
				Vector3.new(0.9, 0.12, 0.6),
				CFrame.new(0, torse.Size.Y * 0.38, -torse.Size.Z * 0.45),
				Color3.fromRGB(240, 190, 60),
				Enum.Material.Foil
			)
			piece(
				torse,
				Vector3.new(0.3, 0.3, 0.08),
				CFrame.new(0, torse.Size.Y * 0.2, -torse.Size.Z * 0.52),
				Color3.fromRGB(240, 190, 60),
				Enum.Material.Foil
			)
		elseif id == "couronne" then
			piece(
				tete,
				Vector3.new(0.45, 1.15, 1.15),
				CFrame.new(0, h * 0.7, 0) * cyl,
				Color3.fromRGB(245, 195, 60),
				Enum.Material.Foil,
				Enum.PartType.Cylinder
			)
			for k = 0, 4 do
				local a = math.rad(k * 72)
				piece(
					tete,
					Vector3.new(0.18, 0.35, 0.18),
					CFrame.new(math.cos(a) * 0.5, h * 0.98, math.sin(a) * 0.5),
					Color3.fromRGB(245, 195, 60),
					Enum.Material.Foil
				)
			end
		end
	end
end

function VieVille.Habiller(joueur: Player, p: Partie)
	local perso = joueur.Character
	if not perso then
		return
	end
	accessoires(perso, p.Portes)
	local tenue = nil
	for _, t in TENUES do
		if t.Id == p.Tenue then
			tenue = t
		end
	end
	if not tenue then
		return
	end
	for _, e in perso:GetChildren() do
		if e:IsA("Shirt") or e:IsA("Pants") then
			e:Destroy()
		end
	end
	local couleurs = perso:FindFirstChildOfClass("BodyColors")
	if couleurs then
		couleurs.TorsoColor3 = tenue.Haut
		couleurs.LeftLegColor3 = tenue.Bas
		couleurs.RightLegColor3 = tenue.Bas
	end
	for _, nom in { "UpperTorso", "LowerTorso" } do
		local partie = perso:FindFirstChild(nom)
		if partie and partie:IsA("BasePart") then
			partie.Color = if nom == "LowerTorso" then tenue.Bas else tenue.Haut
		end
	end
	for _, nom in { "LeftUpperLeg", "LeftLowerLeg", "RightUpperLeg", "RightLowerLeg" } do
		local partie = perso:FindFirstChild(nom)
		if partie and partie:IsA("BasePart") then
			partie.Color = tenue.Bas
		end
	end
end

-- ---------------------------------------------------------------- véhicules

type Monture = { Modele: Model, Piste: AnimationTrack? }
local montures: { [Player]: Monture } = {}

function VieVille.Descendre(joueur: Player)
	local m = montures[joueur]
	montures[joueur] = nil
	if not m then
		return
	end
	m.Modele:Destroy()
	if m.Piste then
		m.Piste:Stop(0.2)
	end
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	if h then
		h.WalkSpeed = 16
		h.JumpPower = 50
	end
end

local function monter(joueur: Player, p: Partie, id: string)
	VieVille.Descendre(joueur)
	local v = Vehicules.Obtenir(id)
	if not v or not table.find(p.Vehicules, id) then
		return
	end
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not h or not racine or ctx.Occupe(joueur) then
		return
	end
	local modele = Vehicules.Construire(id)
	local hauteur = h.HipHeight + racine.Size.Y / 2
	modele:PivotTo(racine.CFrame * CFrame.new(0, -hauteur, 0))
	for _, part in modele:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = false
			part.Massless = true
			local w = Instance.new("WeldConstraint")
			w.Part0 = racine
			w.Part1 = part
			w.Parent = part
		end
	end
	modele.Parent = perso
	h.WalkSpeed = v.Vitesse
	h.JumpPower = 0
	local piste = if v.Assis then Anims.Jouer(h, "sit", true) else nil
	montures[joueur] = { Modele = modele, Piste = piste }
	ctx.Notifier(joueur, `{v.Emoji} En route ! (touche V ou le téléphone pour descendre)`, "info")
end

-- ---------------------------------------------------------------- boutiques

type Article = { Id: string, Nom: string, Emoji: string, Prix: number, Desc: string, Bloque: string? }

local function articles(joueur: Player, p: Partie, id: string): (string, string, { Article })
	local liste: { Article } = {}
	if id == "superette" then
		table.insert(
			liste,
			{ Id = "sandwich", Nom = "Sandwich", Emoji = "🥪", Prix = 5, Desc = "Faim +35 (dans ton sac)" }
		)
		table.insert(liste, { Id = "pomme", Nom = "Pomme", Emoji = "🍎", Prix = 1, Desc = "Faim +10 (dans ton sac)" })
		table.insert(liste, {
			Id = "boisson",
			Nom = "Boisson énergisante",
			Emoji = "🥤",
			Prix = 4,
			Desc = "Énergie +25 (dans ton sac)",
		})
		table.insert(
			liste,
			{ Id = "plat", Nom = "Plat préparé", Emoji = "🍲", Prix = 8, Desc = "Va dans le frigo : faim +45" }
		)
		table.insert(liste, {
			Id = "savon",
			Nom = "Gel douche parfumé",
			Emoji = "🧴",
			Prix = 6,
			Desc = "Ta prochaine douche rend aussi +10 énergie",
		})
		local bloque = if p.Animal.Espece == "" then "Il faut un animal" else nil
		table.insert(liste, {
			Id = "croquettes",
			Nom = "Croquettes",
			Emoji = "🦴",
			Prix = 6,
			Desc = "Pour nourrir ton animal",
			Bloque = bloque,
		})
		return "🛒 Le Petit Panier", "La supérette du centre-ville.", liste
	elseif id == "coiffeur" then
		table.insert(liste, {
			Id = "tendance",
			Nom = "Coupe tendance",
			Emoji = "💇",
			Prix = 25,
			Desc = "+0,25 ★ pendant 3 jours, +2 confiance",
		})
		table.insert(liste, {
			Id = "couleur",
			Nom = "Couleur flashy",
			Emoji = "🌈",
			Prix = 45,
			Desc = "+0,25 ★ pendant 3 jours, +4 confiance",
			Bloque = if niveau(p) < 3 then Niveaux.Nom(3) else nil,
		})
		table.insert(
			liste,
			{ Id = "brushing", Nom = "Shampoing et brushing", Emoji = "🫧", Prix = 10, Desc = "Hygiène +40" }
		)
		return "✂ Ciseaux d'Or", "Une nouvelle tête, ça se voit à l'image.", liste
	elseif id == "vetements" then
		for _, t in TENUES do
			local possede = table.find(p.Tenues, t.Id) ~= nil
			table.insert(liste, {
				Id = t.Id,
				Nom = t.Nom .. (if p.Tenue == t.Id then " (portée)" else ""),
				Emoji = "👕",
				Prix = if possede then 0 else t.Prix,
				Desc = if possede then "Déjà à toi : clique pour la porter" else "Un style à toi (+0,15 ★)",
				Bloque = if not possede and niveau(p) < t.Niveau then Niveaux.Nom(t.Niveau) else nil,
			})
		end
		for _, acc in Maison.Accessoires do
			if acc.Prix > 0 then
				local possede = table.find(p.Accessoires, acc.Id) ~= nil
				table.insert(liste, {
					Id = acc.Id,
					Nom = acc.Nom .. (if table.find(p.Portes, acc.Id) then " (porté)" else ""),
					Emoji = acc.Emoji,
					Prix = if possede then 0 else acc.Prix,
					Desc = if possede
						then "Déjà à toi : clique pour le porter / l'enlever"
						else "Accessoire (+0,1 ★ sur certains formats)",
					Bloque = if not possede and niveau(p) < acc.Niveau then Niveaux.Nom(acc.Niveau) else nil,
				})
			end
		end
		return "👕 Fil & Style", "Change de tenue ici ou dans ta garde-robe, à la maison.", liste
	elseif id == "refuge" then
		for _, e in Animaux.Liste do
			table.insert(liste, {
				Id = e.Id,
				Nom = `Adopter un {e.Nom:lower()}`,
				Emoji = e.Emoji,
				Prix = e.Prix,
				Desc = "Il te suivra partout et apparaîtra dans tes vidéos (+0,25 ★ s'il est heureux)",
				Bloque = if p.Animal.Espece ~= "" then "Tu as déjà un compagnon" else nil,
			})
		end
		return "🐾 Refuge Les Pattes Douces", "Ils attendent une famille.", liste
	elseif id == "sport" then
		local abonne = p.SportJusqua >= p.Jour
		table.insert(liste, {
			Id = "seance",
			Nom = "Séance coachée (1 h)",
			Emoji = "🏋",
			Prix = if abonne then 0 else 12,
			Desc = "Mini-jeu de rythme. Forme +1 (max 15), une fois par jour",
		})
		table.insert(liste, {
			Id = "abonnement",
			Nom = "Abonnement 7 jours",
			Emoji = "🎫",
			Prix = 40,
			Desc = if abonne then `Abonné jusqu'au jour {p.SportJusqua}` else "Séances et douches gratuites",
		})
		table.insert(liste, {
			Id = "douche",
			Nom = "Douche",
			Emoji = "🚿",
			Prix = if abonne then 0 else 2,
			Desc = "Hygiène au maximum",
		})
		return "💪 Salle de sport Tonus", "Forme = énergie max en plus.", liste
	elseif id == "garage" then
		for _, v in Vehicules.Liste do
			local possede = table.find(p.Vehicules, v.Id) ~= nil
			table.insert(liste, {
				Id = v.Id,
				Nom = v.Nom .. (if possede then " (à toi)" else ""),
				Emoji = v.Emoji,
				Prix = if possede then 0 else v.Prix,
				Desc = if possede then "Clique pour monter dessus" else `{v.Description} Vitesse {v.Vitesse}.`,
				Bloque = if not possede and niveau(p) < v.Niveau then Niveaux.Nom(v.Niveau) else nil,
			})
		end
		return "🏍 Cycles & Moteurs", "Plus vite d'un quartier à l'autre. Touche V pour monter et descendre.", liste
	elseif id == "banque" then
		table.insert(liste, {
			Id = "depot50",
			Nom = "Placer 50 € sur le livret",
			Emoji = "🏦",
			Prix = 50,
			Desc = `Livret : {p.Livret} € · 1 % d'intérêts par jour (jusqu'à 5 000 €)`,
		})
		table.insert(liste, {
			Id = "depot500",
			Nom = "Placer 500 € sur le livret",
			Emoji = "🏦",
			Prix = 500,
			Desc = "Ton argent travaille pendant que tu dors",
		})
		table.insert(liste, {
			Id = "retrait",
			Nom = "Tout retirer du livret",
			Emoji = "💶",
			Prix = 0,
			Desc = `Récupérer {p.Livret} €`,
			Bloque = if p.Livret <= 0 then "Livret vide" else nil,
		})
		return "🏦 Banque du Quartier", "Ton relevé de compte est dans l'appli Banque.", liste
	end
	return "", "", liste
end

local boutiqueOuverte: { [Player]: string } = {}

function VieVille.OuvrirBoutique(joueur: Player, id: string)
	local p = ctx.Partie(joueur)
	if not p then
		return
	end
	local titre, desc, liste = articles(joueur, p, id)
	if titre == "" then
		return
	end
	boutiqueOuverte[joueur] = id
	ctx.RemoteBoutique:FireClient(
		joueur,
		{ Id = id, Titre = titre, Description = desc, Articles = liste, Argent = p.Argent }
	)
end

local function acheter(joueur: Player, articleId: unknown)
	local p = ctx.Partie(joueur)
	local id = boutiqueOuverte[joueur]
	if not p or not id or type(articleId) ~= "string" or ctx.Occupe(joueur) then
		return
	end
	local _, _, liste = articles(joueur, p, id)
	local article: Article? = nil
	for _, a in liste do
		if a.Id == articleId then
			article = a
		end
	end
	if not article or article.Bloque then
		return
	end
	if id == "banque" and articleId == "retrait" then
		gagner(p, p.Livret, "Retrait du livret")
		p.Livret = 0
		ctx.Notifier(joueur, "Livret vidé : l'argent est sur ton compte.", "argent")
	elseif not payer(joueur, p, article.Prix, article.Nom) then
		return
	elseif id == "superette" then
		if articleId == "plat" then
			p.Frigo += 1
			ctx.Notifier(joueur, `Plat préparé rangé dans le frigo ({p.Frigo} en stock).`, "achat")
		else
			p.Sac[articleId] = (p.Sac[articleId] or 0) + 1
			ctx.Notifier(joueur, `{article.Emoji} {article.Nom} dans ton sac (appli Sac du téléphone).`, "achat")
		end
	elseif id == "coiffeur" then
		if articleId == "brushing" then
			p.Hygiene = math.min(100, p.Hygiene + 40)
			ctx.Notifier(joueur, "Cheveux tout doux, hygiène +40.", "achat")
		else
			p.Coupe = { Jour = p.Jour, Genre = articleId }
			p.Confiance = math.min(100, p.Confiance + (if articleId == "couleur" then 4 else 2))
			ctx.Avancer(joueur, p, 0.5, 0)
			ctx.Notifier(joueur, "💇 Nouvelle coupe ! Tes prochaines vidéos ont plus de style (3 jours).", "achat")
			ctx.Compter(joueur, p, "coiffeur")
		end
	elseif id == "vetements" and Maison.Accessoire(articleId) then
		if not table.find(p.Accessoires, articleId) then
			table.insert(p.Accessoires, articleId)
		end
		local k = table.find(p.Portes, articleId)
		if k then
			table.remove(p.Portes, k)
		else
			local acc = Maison.Accessoire(articleId) :: Maison.Accessoire
			for i = #p.Portes, 1, -1 do
				local autre = Maison.Accessoire(p.Portes[i])
				if autre and autre.Place == acc.Place then
					table.remove(p.Portes, i)
				end
			end
			table.insert(p.Portes, articleId)
		end
		VieVille.Habiller(joueur, p)
		ctx.Notifier(joueur, `{article.Emoji} {article.Nom}`, "achat")
	elseif id == "vetements" then
		if not table.find(p.Tenues, articleId) then
			table.insert(p.Tenues, articleId)
		end
		p.Tenue = articleId
		VieVille.Habiller(joueur, p)
		ctx.Notifier(joueur, `👕 Tu portes : {article.Nom}.`, "achat")
	elseif id == "refuge" then
		local e = Animaux.Obtenir(articleId)
		if e then
			local options = table.clone(e.Noms)
			local i =
				ctx.Choix(joueur, `{e.Emoji} Comment s'appelle ton {e.Nom:lower()} ?`, "Choisis son nom.", options, nil)
			local nom = options[i] or options[1]
			p.Animal = { Espece = e.Id, Nom = nom, Faim = 80, Bonheur = 80 }
			p.Sac.croquettes = (p.Sac.croquettes or 0) + 2
			ctx.Notifier(
				joueur,
				`{e.Emoji} Bienvenue à {nom} ! Il te suit partout. 2 paquets de croquettes offerts.`,
				"quete"
			)
			ctx.Compter(joueur, p, "animal")
		end
	elseif id == "sport" then
		if articleId == "abonnement" then
			p.SportJusqua = p.Jour + 6
			ctx.Notifier(joueur, "🎫 Abonné pour 7 jours !", "achat")
		elseif articleId == "douche" then
			p.Hygiene = 100
			ctx.Avancer(joueur, p, 0.25, 0)
			ctx.Notifier(joueur, "🚿 Tout propre !", "info")
		else
			boutiqueOuverte[joueur] = nil
			if not ctx.Depenser(joueur, p, 1, 20) then
				return
			end
			ctx.SetOccupe(joueur, true)
			local score = ctx.MiniJeu(joueur, "Séance coachée", "rythme", 0.4)
			ctx.SetOccupe(joueur, false)
			ctx.Avancer(joueur, p, 1, 20)
			if premiereFois(p, "salle") and p.Forme < 15 then
				p.Forme += 1
			end
			if score >= 0.7 and premiereFois(p, "salle_bonus") then
				p.Inspiration = math.min(6, p.Inspiration + 1)
			end
			ctx.Notifier(joueur, `💪 Séance terminée ({math.floor(score * 100)} %). Forme {p.Forme}.`, "argent")
			ctx.Compter(joueur, p, "sport")
		end
	elseif id == "garage" then
		if not table.find(p.Vehicules, articleId) then
			table.insert(p.Vehicules, articleId)
			ctx.Notifier(joueur, `{article.Emoji} {article.Nom} acheté ! Touche V pour monter dessus.`, "achat")
		end
		monter(joueur, p, articleId)
	elseif id == "banque" then
		p.Livret += article.Prix
		VieVille.Banque(p, "Placement sur le livret", 0)
		ctx.Notifier(joueur, `🏦 Livret : {p.Livret} €.`, "argent")
	end
	ctx.EnvoyerEtat(joueur)
	if boutiqueOuverte[joueur] == id then
		VieVille.OuvrirBoutique(joueur, id)
	end
end

-- ---------------------------------------------------------------- petits boulots

local BOULOTS = {
	caissier = {
		Nom = "Caissier chez Électro Comptoir",
		Jeu = "caisse",
		Heures = 3,
		Energie = 30,
		Base = 35,
		Bonus = 45,
	},
	serveur = {
		Nom = "Serveur au Café des Créateurs",
		Jeu = "commandes",
		Heures = 3,
		Energie = 30,
		Base = 30,
		Bonus = 55,
	},
}

local function experience(p: Partie, id: string): { Niveau: number, Xp: number }
	local b = p.Boulots[id]
	if not b then
		b = { Niveau = 1, Xp = 0 }
		p.Boulots[id] = b
	end
	return b
end

local function monterXp(joueur: Player, p: Partie, id: string, nom: string)
	local b = experience(p, id)
	b.Xp += 1
	if b.Xp >= b.Niveau * 3 and b.Niveau < 5 then
		b.Xp = 0
		b.Niveau += 1
		ctx.Notifier(joueur, `⬆ Promotion ! {nom} échelon {b.Niveau} : salaire +10 %.`, "defi")
	end
end

function VieVille.Boulot(joueur: Player, id: string)
	local p = ctx.Partie(joueur)
	local b = BOULOTS[id]
	if not p or not b or ctx.Occupe(joueur) then
		return
	end
	if not ctx.Depenser(joueur, p, b.Heures, b.Energie) then
		return
	end
	VieVille.Descendre(joueur)
	ctx.SetOccupe(joueur, true)
	local score = ctx.MiniJeu(joueur, b.Nom, b.Jeu, 0.3)
	ctx.Avancer(joueur, p, b.Heures, b.Energie)
	ctx.SetOccupe(joueur, false)
	local xp = experience(p, id)
	local paye = math.floor(
		(b.Base + score * b.Bonus) * (1 + (xp.Niveau - 1) * 0.1) * (if p.Competences.bosseur then 1.25 else 1)
	)
	gagner(p, paye, b.Nom)
	monterXp(joueur, p, id, b.Nom)
	ctx.Notifier(joueur, `💼 {b.Nom} : {math.floor(score * 100)} % de réussite, +{paye} €.`, "argent")
	ctx.Compter(joueur, p, "travail")
	ctx.EnvoyerEtat(joueur)
end

-- Livreur : 3 vraies livraisons à travers la ville, chronométrées
local DESTINATIONS = {
	{ Nom = "Mme Lefèvre, rue des Lilas", Pos = Vector3.new(84, 3, -112) },
	{ Nom = "Résidence des Glycines", Pos = Vector3.new(-62, 3, -160) },
	{ Nom = "Le commissariat", Pos = Vector3.new(104, 3, 18) },
	{ Nom = "La fontaine du parc", Pos = Vector3.new(-144, 3, -112) },
	{ Nom = "Électro Comptoir", Pos = Vector3.new(-6, 3, 18) },
	{ Nom = "Une maison de la rue des Lilas", Pos = Vector3.new(84, 3, -214) },
	{ Nom = "Le mur de graffitis", Pos = Vector3.new(-50, 3, -86) },
}
local livraisons: { [Player]: boolean } = {}

function VieVille.Livreur(joueur: Player)
	local p = ctx.Partie(joueur)
	if not p or ctx.Occupe(joueur) or livraisons[joueur] then
		return
	end
	if not ctx.Depenser(joueur, p, 2, 25) then
		return
	end
	livraisons[joueur] = true
	local pioche = table.clone(DESTINATIONS)
	local total = 0
	ctx.Notifier(
		joueur,
		"📦 3 livraisons à faire ! Suis la colonne de lumière. Avec un véhicule, c'est plus rapide.",
		"quete"
	)
	for n = 1, 3 do
		local d = table.remove(pioche, math.random(1, #pioche)) :: any
		local balise = Outils.P({
			Nom = "BaliseLivraison",
			Taille = Vector3.new(4, 80, 4),
			Pos = d.Pos + Vector3.new(0, 38, 0),
			Couleur = Color3.fromRGB(255, 200, 40),
			Mat = Enum.Material.Neon,
			Parent = workspace,
			Collision = false,
			Transparence = 0.55,
		})
		local socle = Outils.P({
			Nom = "Colis",
			Taille = Vector3.new(2, 2, 2),
			Pos = d.Pos,
			Couleur = Color3.fromRGB(190, 140, 90),
			Mat = Enum.Material.Cardboard,
			Parent = workspace,
			Collision = false,
			Transparence = 1,
		})
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText = "Livrer le colis"
		pp.ObjectText = d.Nom
		pp.HoldDuration = 0.3
		pp.MaxActivationDistance = 12
		pp.RequiresLineOfSight = false
		pp.Parent = socle
		local fini = Instance.new("BindableEvent")
		local livre = false
		pp.Triggered:Connect(function(qui)
			if qui == joueur and not livre then
				livre = true
				fini:Fire()
			end
		end)
		local debut = os.clock()
		ctx.Notifier(joueur, `📦 Livraison {n}/3 : {d.Nom} (75 s pour le pourboire max).`, "info")
		ctx.Scene(joueur, "Balise", { Pos = d.Pos, Nom = d.Nom, Duree = 75 })
		task.delay(150, function()
			fini:Fire()
		end)
		fini.Event:Wait()
		local duree = os.clock() - debut
		balise:Destroy()
		socle:Destroy()
		fini:Destroy()
		if livre then
			local pourboire = math.max(0, math.floor(10 * (1 - duree / 75)))
			local paye = 10 + pourboire
			total += paye
			ctx.Notifier(
				joueur,
				`✅ Livré en {math.floor(duree)} s : +10 € et {pourboire} € de pourboire.`,
				"argent"
			)
		else
			ctx.Notifier(joueur, "⏰ Trop tard, le client a annulé…", "erreur")
		end
	end
	ctx.Scene(joueur, "Balise", { Fin = true })
	livraisons[joueur] = nil
	ctx.Avancer(joueur, p, 2, 25)
	local xp = experience(p, "livreur")
	total = math.floor(total * (1 + (xp.Niveau - 1) * 0.1))
	gagner(p, total, "Livraisons")
	monterXp(joueur, p, "livreur", "Livreur")
	ctx.Notifier(joueur, `🚲 Tournée finie : +{total} €.`, "argent")
	ctx.Compter(joueur, p, "travail")
	ctx.EnvoyerEtat(joueur)
end

-- ---------------------------------------------------------------- bus

local function bus(joueur: Player, p: Partie)
	local ids = { "rue", "centre", "plage", "villas" }
	local options, bloques = {}, {}
	for _, id in ids do
		local a = Districts.Arrets[id]
		table.insert(options, `🚌 {a.Nom}`)
		table.insert(bloques, niveau(p) < a.Niveau)
	end
	local i = ctx.Choix(
		joueur,
		"🚌 Où veux-tu aller ?",
		"Le ticket coûte 2 €. Le trajet prend un quart d'heure.",
		options,
		bloques
	)
	local id = ids[i]
	if not id or not payer(joueur, p, 2, "Ticket de bus") then
		return
	end
	VieVille.Descendre(joueur)
	ctx.SetOccupe(joueur, true)
	ctx.Scene(joueur, "Bus", {})
	task.wait(1.2)
	local perso = joueur.Character
	if perso then
		perso:PivotTo(CFrame.new(Districts.Arrets[id].Pos))
	end
	ctx.Avancer(joueur, p, 0.25, 0)
	task.wait(1)
	ctx.SetOccupe(joueur, false)
	ctx.EnvoyerEtat(joueur)
end

-- ---------------------------------------------------------------- activités (plage, fête, marché, concert…)

function VieVille.Declencher(joueur: Player, id: string): boolean
	local p = ctx.Partie(joueur)
	if not p then
		return true
	end
	if ctx.Occupe(joueur) then
		return true
	end
	local ev = Meteo.EvenementsDuJour(p.Jour)
	if id:sub(1, 9) == "boutique_" then
		VieVille.OuvrirBoutique(joueur, id:sub(10))
	elseif id == "boulot_serveur" then
		VieVille.Boulot(joueur, "serveur")
	elseif id == "boulot_livreur" then
		task.spawn(VieVille.Livreur, joueur)
	elseif id == "bus" then
		bus(joueur, p)
	elseif id == "douche" then
		if not ctx.Depenser(joueur, p, 0.25, 0) then
			return true
		end
		ctx.Avancer(joueur, p, 0.25, 0)
		p.Hygiene = 100
		local savon = (p.Sac.savon or 0) > 0
		if savon then
			p.Sac.savon -= 1
			p.Energie = math.min(ctx.EnergieMax(p), p.Energie + 10)
		end
		ctx.Notifier(
			joueur,
			`🚿 Douche prise, tout propre !{if savon then " (+10 énergie, ça sent bon)" else ""}`,
			"info"
		)
	elseif id == "frigo" then
		if p.Frigo > 0 then
			p.Frigo -= 1
			VieVille.Manger(p, 45)
			ctx.Avancer(joueur, p, 0.5, 0)
			p.Energie = math.min(ctx.EnergieMax(p), p.Energie + 15)
			ctx.Notifier(joueur, `🍲 Plat réchauffé (faim +45). Il en reste {p.Frigo}.`, "argent")
		elseif premiereFois(p, "frigo") then
			VieVille.Manger(p, 25)
			ctx.Avancer(joueur, p, 0.5, 0)
			ctx.Notifier(
				joueur,
				"Le frigo est vide… Tu te fais des pâtes (faim +25). Achète des plats à la supérette !",
				"info"
			)
		else
			ctx.Notifier(
				joueur,
				"Le frigo est vide. La supérette du centre-ville vend des plats préparés.",
				"erreur"
			)
		end
	elseif id == "marche_produits" or id == "marche_degustation" or id == "vlog_marche" then
		if not table.find(ev, "marche") then
			ctx.Notifier(joueur, "Le marché, c'est le samedi (voir l'agenda du téléphone).", "info")
			return true
		end
		if id == "vlog_marche" then
			return false
		end
		if id == "marche_produits" then
			if payer(joueur, p, 6, "Marché : produits frais") then
				p.Frais = true
				ctx.Notifier(
					joueur,
					"🧺 Produits frais ! Ta prochaine vidéo cuisine aura +0,5 ★ (et pas d'ingrédients à payer).",
					"achat"
				)
			end
		elseif payer(joueur, p, 3, "Marché : dégustation") then
			VieVille.Manger(p, 20)
			p.Energie = math.min(ctx.EnergieMax(p), p.Energie + 5)
			ctx.Notifier(joueur, "🧀 Délicieux ! Faim +20.", "argent")
		end
	elseif id == "concert" or id == "vlog_concert" then
		if not table.find(ev, "concert") or p.Heure < 19 then
			ctx.Notifier(joueur, "Pas de concert maintenant. Regarde l'agenda (concerts à partir de 19 h).", "info")
			return true
		end
		if id == "vlog_concert" then
			return false
		end
		if not premiereFois(p, "concert") or not ctx.Depenser(joueur, p, 2, 10) then
			return true
		end
		ctx.SetOccupe(joueur, true)
		ctx.Scene(joueur, "Concert", {})
		task.wait(6)
		ctx.Avancer(joueur, p, 2, 10)
		ctx.SetOccupe(joueur, false)
		p.Inspiration = math.min(6, p.Inspiration + 3)
		ctx.Notifier(joueur, "🎸 Quel concert ! +3 inspiration.", "idee")
		ctx.Compter(joueur, p, "concert")
	elseif id:sub(1, 6) == "foire_" or id == "vlog_foire" then
		if not table.find(ev, "foire") then
			ctx.Notifier(joueur, "La fête foraine n'ouvre que l'été.", "info")
			return true
		end
		if id == "vlog_foire" then
			return false
		end
		if id == "foire_barbe" then
			if payer(joueur, p, 2, "Barbe à papa") then
				VieVille.Manger(p, 10)
				p.Energie = math.min(ctx.EnergieMax(p), p.Energie + 10)
				ctx.Notifier(joueur, "🍭 Barbe à papa ! Faim +10, énergie +10.", "argent")
			end
		elseif id == "foire_roue" then
			if payer(joueur, p, 4, "Grande roue") then
				ctx.SetOccupe(joueur, true)
				ctx.Scene(joueur, "GrandeRoue", {})
				task.wait(8)
				ctx.Avancer(joueur, p, 0.5, 0)
				ctx.SetOccupe(joueur, false)
				if premiereFois(p, "roue") then
					p.Inspiration = math.min(6, p.Inspiration + 1)
				end
				ctx.Notifier(joueur, "🎡 Toute la ville vue d'en haut ! (+1 inspiration)", "idee")
			end
		elseif id == "foire_tir" then
			if payer(joueur, p, 3, "Stand de tir") then
				ctx.SetOccupe(joueur, true)
				local score = ctx.MiniJeu(joueur, "Stand de tir", "timing", 0.2)
				ctx.SetOccupe(joueur, false)
				ctx.Avancer(joueur, p, 0.25, 3)
				if score >= 0.7 then
					p.Exploits.peluche = true
					ctx.Notifier(joueur, "🧸 Tu gagnes la PELUCHE GÉANTE ! Elle ira bien dans ton appart.", "defi")
				else
					ctx.Notifier(
						joueur,
						`{math.floor(score * 5)} cibles sur 5. Il en faut 4 pour la peluche géante.`,
						"info"
					)
				end
			end
		end
	elseif id == "plage_baignade" then
		if not ctx.Depenser(joueur, p, 0.5, 0) then
			return true
		end
		ctx.Avancer(joueur, p, 0.5, 0)
		local t = Meteo.DuJour(p.Jour)
		if t == "neige" or Meteo.Saison(p.Jour) == "Hiver" then
			p.Energie = math.max(0, p.Energie - 10)
			ctx.Notifier(joueur, "🥶 L'eau est GELÉE ! -10 énergie… mais quel souvenir.", "info")
		else
			p.Energie = math.min(ctx.EnergieMax(p), p.Energie + 10)
			if premiereFois(p, "baignade") then
				p.Inspiration = math.min(6, p.Inspiration + 1)
			end
			ctx.Notifier(joueur, "🌊 Baignade rafraîchissante ! +10 énergie.", "argent")
		end
		ctx.Compter(joueur, p, "plage")
	elseif id == "plage_bronzer" then
		if not ctx.Depenser(joueur, p, 1, 0) then
			return true
		end
		ctx.Avancer(joueur, p, 1, 0)
		local soleil = Meteo.DuJour(p.Jour) == "soleil"
		p.Energie = math.min(ctx.EnergieMax(p), p.Energie + (if soleil then 20 else 8))
		ctx.Notifier(
			joueur,
			if soleil then "😎 Une heure au soleil : +20 énergie." else "Pas beaucoup de soleil… +8 énergie.",
			"argent"
		)
		ctx.Compter(joueur, p, "plage")
	elseif id == "plage_volley" or id == "plage_surf" then
		local surf = id == "plage_surf"
		if surf and not payer(joueur, p, 5, "Location de planche") then
			return true
		end
		if not ctx.Depenser(joueur, p, 1, 15) then
			return true
		end
		ctx.SetOccupe(joueur, true)
		local score =
			ctx.MiniJeu(joueur, if surf then "Surf" else "Beach-volley", if surf then "esquive" else "timing", 0.3)
		ctx.SetOccupe(joueur, false)
		ctx.Avancer(joueur, p, 1, 15)
		if score >= 0.6 and premiereFois(p, id) then
			p.Inspiration = math.min(6, p.Inspiration + 1)
		end
		ctx.Notifier(
			joueur,
			`{if surf then "🏄 Session de surf" else "🏐 Match de beach-volley"} : {math.floor(score * 100)} %.`,
			"info"
		)
		ctx.Compter(joueur, p, "plage")
	elseif id == "musicien" then
		if not ctx.Depenser(joueur, p, 0.5, 0) then
			return true
		end
		ctx.Avancer(joueur, p, 0.5, 0)
		if premiereFois(p, "musicien") then
			p.Inspiration = math.min(6, p.Inspiration + 1)
			ctx.Notifier(joueur, "🎶 Le musicien joue ta chanson préférée. +1 inspiration.", "idee")
		else
			ctx.Notifier(joueur, "🎶 Une belle mélodie sous les lampadaires.", "info")
		end
	elseif id == "foodtruck" then
		if payer(joueur, p, 4, "Camion à croques") then
			VieVille.Manger(p, 35)
			ctx.Avancer(joueur, p, 0.25, 0)
			ctx.Notifier(joueur, "🌯 Le croque de minuit ! Faim +35.", "argent")
		end
	else
		return false
	end
	ctx.EnvoyerEtat(joueur)
	return true
end

-- ---------------------------------------------------------------- actions du téléphone

function VieVille.Action(joueur: Player, action: string, a: unknown)
	local p = ctx.Partie(joueur)
	if not p then
		return
	end
	if action == "vehicule" then
		if montures[joueur] or a == "" then
			VieVille.Descendre(joueur)
		elseif type(a) == "string" then
			monter(joueur, p, a)
		elseif #p.Vehicules > 0 then
			-- le meilleur véhicule possédé
			local meilleur = p.Vehicules[1]
			for _, id in p.Vehicules do
				local v, m = Vehicules.Obtenir(id), Vehicules.Obtenir(meilleur)
				if v and m and v.Vitesse > m.Vitesse then
					meilleur = id
				end
			end
			monter(joueur, p, meilleur)
		end
		return
	end
	if ctx.Occupe(joueur) then
		return
	end
	if action == "manger" and type(a) == "string" and (p.Sac[a] or 0) > 0 then
		p.Sac[a] -= 1
		if a == "sandwich" then
			VieVille.Manger(p, 35)
		elseif a == "pomme" then
			VieVille.Manger(p, 10)
		elseif a == "boisson" then
			p.Energie = math.min(ctx.EnergieMax(p), p.Energie + 25)
		else
			p.Sac[a] += 1
			return
		end
		ctx.Notifier(joueur, "Miam !", "argent")
	elseif action == "nourrir" then
		local an = p.Animal
		if an.Espece == "" then
			return
		end
		if (p.Sac.croquettes or 0) <= 0 then
			ctx.Notifier(joueur, "Plus de croquettes ! La supérette en vend.", "erreur")
			return
		end
		p.Sac.croquettes -= 1
		an.Faim = 100
		an.Bonheur = math.min(100, an.Bonheur + 10)
		ctx.Notifier(joueur, `{an.Nom} se régale !`, "info")
	elseif action == "jouer" or action == "caresser" then
		local an = p.Animal
		if an.Espece == "" then
			return
		end
		if action == "jouer" then
			if not ctx.Depenser(joueur, p, 0.25, 5) then
				return
			end
			ctx.Avancer(joueur, p, 0.25, 5)
			an.Bonheur = math.min(100, an.Bonheur + 25)
			ctx.Notifier(joueur, `Tu joues avec {an.Nom} : bonheur {an.Bonheur} %.`, "info")
		elseif premiereFois(p, "caresse") then
			an.Bonheur = math.min(100, an.Bonheur + 10)
			ctx.Notifier(joueur, `{an.Nom} ronronne de bonheur.`, "info")
		end
	end
	ctx.EnvoyerEtat(joueur)
end

-- ---------------------------------------------------------------- monde : météo, événements, jour et nuit

local stockage: Folder
local evenements: { [Instance]: Instance } = {} -- modèle d'événement -> parent d'origine
local acteursJour: Folder
local acteursNuit: Folder
local derniereCle = ""

function VieVille.MettreAJourMonde(p: Partie)
	local nuit = p.Heure >= 20 or p.Heure < 6
	local cle = `{p.Jour}-{nuit}-{niveau(p)}-{p.Heure >= 19}`
	if cle == derniereCle then
		return
	end
	derniereCle = cle
	workspace:SetAttribute("Meteo", Meteo.DuJour(p.Jour))
	workspace:SetAttribute("Saison", Meteo.Saison(p.Jour))
	local actifs = Meteo.EvenementsDuJour(p.Jour)
	workspace:SetAttribute("ConcertEnCours", table.find(actifs, "concert") ~= nil and p.Heure >= 19)
	for modele, parent in evenements do
		local id = modele:GetAttribute("Evenement")
		local actif = type(id) == "string" and table.find(actifs, id) ~= nil
		modele.Parent = if actif then parent else stockage
	end
	acteursJour.Parent = if nuit then stockage else workspace
	acteursNuit.Parent = if nuit then workspace else stockage
	Districts.Ouvrir(niveau(p))
end

local function figurant(dossier: Instance, cf: CFrame, etiquette: string?, anim: string?)
	task.spawn(function()
		local m = Pnj.Figurant(dossier, "Passant", nil, cf, false)
		if m then
			local tete = m:FindFirstChild("Head") :: BasePart?
			if tete and etiquette then
				Outils.Etiquette(tete, etiquette, Vector3.new(0, 2, 0), 40)
			end
			local h = m:FindFirstChildOfClass("Humanoid")
			if h and anim then
				task.wait(1)
				Anims.Jouer(h, anim, true)
			end
		end
	end)
end

local function installerActeurs()
	local T = Lieux.HauteurTrottoir
	-- le jour : enfants à l'aire de jeux, jardinier, vendeurs de ballons
	acteursJour = Instance.new("Folder")
	acteursJour.Name = "ActeursJour"
	acteursJour.Parent = workspace
	figurant(acteursJour, CFrame.new(-166, T + 3, -166) * CFrame.Angles(0, math.rad(40), 0), nil, "cheer")
	figurant(acteursJour, CFrame.new(-176, T + 3, -160) * CFrame.Angles(0, math.rad(-120), 0), nil, "dance")
	figurant(acteursJour, CFrame.new(-120, T + 3, -150) * CFrame.Angles(0, math.rad(90), 0), "Jardinier", nil)
	figurant(acteursJour, CFrame.new(-530, T + 3, 22), "Vendeur de ballons 🎈", nil)

	-- le soir : musicien de rue, camion à croques, joggeurs, ados au skatepark
	acteursNuit = Instance.new("Folder")
	acteursNuit.Name = "ActeursNuit"
	acteursNuit.Parent = stockage
	figurant(
		acteursNuit,
		CFrame.new(22, T + 3, -17) * CFrame.Angles(0, math.rad(180), 0),
		"Musicien de rue 🎸",
		"dance"
	)
	Quartiers.Point(
		acteursNuit,
		Vector3.new(22, T + 2.5, -14),
		"musicien",
		"Écouter le musicien",
		"Musicien de rue",
		0.3,
		9
	)
	local camion = Voiture.Construire("Camionnette", Color3.fromRGB(250, 190, 50), "CROQUES DE MINUIT")
	camion:PivotTo(CFrame.new(-150, 0.05, 7) * CFrame.Angles(0, math.rad(90), 0))
	camion.Parent = acteursNuit
	for _, part in camion:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
		end
	end
	local guirlande = Outils.P({
		Nom = "Guirlande",
		Taille = Vector3.new(12, 0.3, 0.3),
		Pos = Vector3.new(-150, 8.5, 10.5),
		Couleur = Color3.fromRGB(255, 220, 120),
		Mat = Enum.Material.Neon,
		Parent = acteursNuit,
		Collision = false,
	})
	Outils.Lumiere(guirlande, "Point", Color3.fromRGB(255, 200, 120), 18, 1.5)
	figurant(acteursNuit, CFrame.new(-150, T + 3, 14), "Le Camion à Croques", nil)
	Quartiers.Point(
		acteursNuit,
		Vector3.new(-150, T + 2.5, 16),
		"foodtruck",
		"Acheter un croque de minuit (4 €)",
		"Camion à croques",
		0.3,
		9
	)
	for i = 0, 2 do
		figurant(
			acteursNuit,
			CFrame.new(-40 + i * 3, T + 3, -78) * CFrame.Angles(0, math.rad(-90 + i * 40), 0),
			if i == 1 then "Ados du quartier" else nil,
			if i == 0 then "laugh" else nil
		)
	end
end

function VieVille.Initialiser(contexte: Contexte)
	ctx = contexte
	stockage = Instance.new("Folder")
	stockage.Name = "MondeRange"
	stockage.Parent = ServerStorage
	for _, m in CollectionService:GetTagged("Evenement") do
		evenements[m] = m.Parent :: Instance
	end
	installerActeurs()
	ctx.RemoteBoutique.OnServerEvent:Connect(Securite.Garde("Boutique", 5, acheter))
	Players.PlayerAdded:Connect(function(joueur)
		joueur.CharacterAdded:Connect(function()
			task.wait(1)
			local p = ctx.Partie(joueur)
			if p then
				VieVille.Habiller(joueur, p)
			end
		end)
	end)
	-- on descend du véhicule en entrant dans l'immeuble ou quand on est occupé
	task.spawn(function()
		while true do
			task.wait(0.5)
			for joueur in montures do
				local perso = joueur.Character
				local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
				local dedans = racine ~= nil
					and math.abs(racine.Position.X) < 25
					and racine.Position.Z < -22
					and racine.Position.Z > -57
				if not racine or dedans or ctx.Occupe(joueur) then
					VieVille.Descendre(joueur)
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(joueur)
		VieVille.Descendre(joueur)
		boutiqueOuverte[joueur] = nil
	end)
end

-- état pour le téléphone et l'interface
function VieVille.EtatClient(p: Partie): any
	local espece = Animaux.Obtenir(p.Animal.Espece)
	return {
		Faim = math.floor(p.Faim),
		Hygiene = math.floor(p.Hygiene),
		Meteo = Meteo.DuJour(p.Jour),
		Saison = Meteo.Saison(p.Jour),
		Sac = p.Sac,
		Frigo = p.Frigo,
		Animal = if espece
			then {
				Espece = espece.Id,
				Nom = p.Animal.Nom,
				Faim = p.Animal.Faim,
				Bonheur = p.Animal.Bonheur,
				Emoji = espece.Emoji,
			}
			else nil,
		Vehicules = p.Vehicules,
		Livret = p.Livret,
		Banque = p.Banque,
		Boulots = p.Boulots,
		Niveau = niveau(p),
	}
end

return VieVille
