--!strict
-- Tout ce qu'on peut posséder : le setup, le lit et les meubles.
-- Les noms sont génériques et inventés : aucune vraie marque.
--
-- Catégories « à gamme » : on ne garde que le meilleur objet installé
-- (Camera, Ordinateur, Micro, Lumiere, Ecran, Ambiance, Lit).
-- Catégorie « Meuble » : chaque meuble a sa place fixe dans l'appart et ajoute du style.

local Lieux = require(script.Parent.Lieux)

export type Categorie = "Camera" | "Ordinateur" | "Micro" | "Lumiere" | "Ecran" | "Ambiance" | "Lit" | "Drone" | "Meuble"

export type Objet = {
	Id: string,
	Nom: string,
	Categorie: Categorie,
	Gamme: number,
	Prix: number,
	Niveau: number, -- niveau de créateur requis pour l'acheter
	Depart: boolean?, -- possédé dès le début de la partie
	Style: number?, -- meubles : bonus de style (déco visible en vidéo)
	Repere: "Bureau" | "Appart", -- repère de la position (voir Lieux.luau)
	Position: Vector3, -- point de pose au sol (ou sur le bureau)
	Rotation: number, -- en degrés, autour de la verticale (0 = face vers +Z)
	Description: string,
	Effet: Effet?, -- meubles : effet concret (v1.6 : plus aucun objet « pour rien »)
}

export type Effet = { Texte: string, Vues: number?, Abonnes: number?, Energie: number?, Idee: number? }

-- Chaque meuble a un vrai effet, écrit dans sa description
local EFFETS: { [string]: Effet } = {
	canape = { Texte = "+5 d'énergie max", Energie = 5 },
	table_basse = { Texte = "+2 % de vues la nuit", Vues = 0.02 },
	plante = { Texte = "+2 % d'abonnés la nuit", Abonnes = 0.02 },
	tapis = { Texte = "+2 % de vues la nuit", Vues = 0.02 },
	poster = { Texte = "+3 % de vues la nuit", Vues = 0.03 },
	lampe_ambiance = { Texte = "+3 % d'abonnés la nuit", Abonnes = 0.03 },
	bibliotheque = { Texte = "+1 idée de vidéo chaque matin", Idee = 1 },
	aquarium = { Texte = "+5 % d'abonnés la nuit", Abonnes = 0.05 },
}

local HB = 3.3 -- hauteur du bureau

local function o(
	id: string,
	nom: string,
	categorie: Categorie,
	gamme: number,
	prix: number,
	niveau: number,
	repere: "Bureau" | "Appart",
	position: Vector3,
	rotation: number,
	description: string,
	extra: { Depart: boolean?, Style: number? }?
): Objet
	return {
		Id = id,
		Nom = nom,
		Categorie = categorie,
		Gamme = gamme,
		Prix = prix,
		Niveau = niveau,
		Repere = repere,
		Position = position,
		Rotation = rotation,
		Description = description,
		Depart = extra and extra.Depart,
		Style = extra and extra.Style,
	}
end

local V = Vector3.new
local DEPART = { Depart = true }

local LISTE: { Objet } = {
	-- Caméra
	o(
		"telephone",
		"Téléphone fêlé",
		"Camera",
		1,
		0,
		1,
		"Bureau",
		V(1.9, HB, 0.3),
		0,
		"Le vieux téléphone des parents, sur un petit trépied. L'écran est fêlé.",
		DEPART
	),
	o("webcam_hd", "Webcam HD", "Camera", 2, 250, 2, "Bureau", V(1.9, HB, 0.3), 0, "Image nette, enfin."),
	o(
		"camera_4k",
		"Caméra 4K",
		"Camera",
		3,
		1500,
		5,
		"Bureau",
		V(2.7, 0, 2.4),
		-57,
		"Sur trépied, chaque détail se voit."
	),
	o(
		"camera_cinema",
		"Caméra cinéma",
		"Camera",
		4,
		9000,
		7,
		"Bureau",
		V(2.9, 0, 2.6),
		-57,
		"La qualité d'un film."
	),

	-- Ordinateur
	o(
		"vieux_portable",
		"Vieux portable",
		"Ordinateur",
		1,
		150,
		1,
		"Bureau",
		V(2.8, HB, 0.6),
		-15,
		"Lent, mais il permet de monter des vidéos et de jouer."
	),
	o(
		"pc_bureau",
		"PC de bureau",
		"Ordinateur",
		2,
		450,
		2,
		"Bureau",
		V(-5.3, 0, -0.6),
		0,
		"Un vrai PC. Montage plus rapide."
	),
	o(
		"pc_gamer",
		"PC gamer",
		"Ordinateur",
		3,
		1800,
		4,
		"Bureau",
		V(-5.3, 0, -0.6),
		0,
		"Vitre, ventilateurs lumineux. Très rapide."
	),
	o(
		"station_montage",
		"Station de montage",
		"Ordinateur",
		4,
		9000,
		8,
		"Bureau",
		V(-5.3, 0, -0.6),
		0,
		"Le montage le plus rapide de la ville."
	),

	-- Micro
	o(
		"ecouteurs",
		"Écouteurs",
		"Micro",
		1,
		0,
		1,
		"Bureau",
		V(-1.6, HB, 0.8),
		0,
		"Le micro des écouteurs. Ça grésille.",
		DEPART
	),
	o("micro_usb", "Micro USB", "Micro", 2, 120, 2, "Bureau", V(-1.8, HB, 0.4), 15, "La voix est claire."),
	o("micro_bras", "Micro à bras", "Micro", 3, 900, 5, "Bureau", V(-2.4, HB, -1.5), 0, "Comme à la radio."),
	o("micro_studio", "Micro studio", "Micro", 4, 5000, 7, "Bureau", V(-2.4, HB, -1.5), 0, "Le son parfait."),

	-- Lumière
	o(
		"lampe_bureau",
		"Lampe de bureau",
		"Lumiere",
		1,
		0,
		1,
		"Bureau",
		V(3.5, HB, -1.1),
		-20,
		"Elle clignote un peu.",
		DEPART
	),
	o("anneau_led", "Anneau LED", "Lumiere", 2, 90, 2, "Bureau", V(-3.4, 0, 2.3), 60, "Plus d'ombres sur le visage."),
	o(
		"panneaux_led",
		"Panneaux LED",
		"Lumiere",
		3,
		700,
		4,
		"Bureau",
		V(0, 0, 3.7),
		0,
		"Deux panneaux de lumière douce."
	),
	o(
		"eclairage_studio",
		"Éclairage studio",
		"Lumiere",
		4,
		4500,
		7,
		"Bureau",
		V(0, 0, 3.7),
		0,
		"Comme sur un plateau télé."
	),

	-- Écrans
	o(
		"vieille_tele",
		"Vieille télé",
		"Ecran",
		1,
		0,
		1,
		"Bureau",
		V(0, HB, -0.8),
		0,
		"Une télé à tube, lourde et floue.",
		DEPART
	),
	o("un_ecran", "Écran plat", "Ecran", 2, 200, 2, "Bureau", V(0, HB, -1.0), 0, "Un écran fin et net."),
	o(
		"deux_ecrans",
		"Deux écrans",
		"Ecran",
		3,
		1200,
		4,
		"Bureau",
		V(0, HB, -1.0),
		0,
		"Un pour jouer, un pour le chat."
	),
	o(
		"trois_ecrans",
		"Trois écrans courbés",
		"Ecran",
		4,
		6000,
		7,
		"Bureau",
		V(0, HB, -0.9),
		0,
		"Le cockpit du créateur."
	),

	-- Ambiance : sur le mur du débarras, derrière le joueur assis (le fond des vidéos)
	o(
		"guirlande_led",
		"Guirlande LED",
		"Ambiance",
		1,
		40,
		1,
		"Appart",
		V(-6.45, 0, -12),
		-90,
		"Un peu de couleur derrière toi."
	),
	o(
		"fond_lumineux",
		"Fond lumineux",
		"Ambiance",
		2,
		400,
		3,
		"Appart",
		V(-6.45, 0, -12),
		-90,
		"Des panneaux lumineux qui font pro."
	),
	o(
		"panneaux_acoustiques",
		"Panneaux acoustiques",
		"Ambiance",
		3,
		2500,
		9,
		"Appart",
		V(-6.45, 0, -12),
		-90,
		"Un vrai studio : le son et le look."
	),

	-- Lit (tête du lit vers le mur du fond)
	-- Drone : plans vus du ciel en vlog et en défi, fond « vue du ciel » pour les miniatures
	o(
		"drone_mini",
		"Mini drone",
		"Drone",
		1,
		420,
		3,
		"Appart",
		V(-9, 0, -5),
		0,
		"Des plans aériens pour tes vlogs. +0,35 étoile dehors."
	),
	o(
		"drone_pro",
		"Drone pro 4K",
		"Drone",
		2,
		1400,
		5,
		"Appart",
		V(-9, 0, -5),
		0,
		"Stabilisé, 4K, suit son pilote. +0,6 étoile dehors."
	),
	o("matelas", "Vieux matelas", "Lit", 1, 0, 1, "Appart", V(15, 0, -12), 0, "Posé par terre.", DEPART),
	o("lit_simple", "Lit simple", "Lit", 2, 120, 1, "Appart", V(15, 0, -12), 0, "Énergie max +15."),
	o("grand_lit", "Grand lit", "Lit", 3, 600, 4, "Appart", V(15, 0, -12), 0, "Énergie max +30."),

	-- Meubles (style)
	o(
		"canape",
		"Canapé",
		"Meuble",
		1,
		150,
		1,
		"Appart",
		V(-12, 0, 13.4),
		180,
		"Pour souffler entre deux vidéos.",
		{ Style = 2 }
	),
	o(
		"table_basse",
		"Table basse",
		"Meuble",
		1,
		40,
		1,
		"Appart",
		V(-12, 0, 8.6),
		0,
		"Petite, mais elle fait son effet.",
		{ Style = 1 }
	),
	o(
		"plante",
		"Plante verte",
		"Meuble",
		1,
		25,
		1,
		"Appart",
		V(-3.8, 0, 14.3),
		0,
		"Une grande plante près de l'entrée.",
		{ Style = 1 }
	),
	o("tapis", "Tapis", "Meuble", 1, 35, 1, "Appart", V(-12, 0, 9), 0, "Un grand tapis pour le salon.", { Style = 1 }),
	o(
		"poster",
		"Poster encadré",
		"Meuble",
		1,
		30,
		2,
		"Appart",
		V(-22.85, 5.2, 7.5),
		90,
		"Un poster de jeu (inventé).",
		{ Style = 1 }
	),
	o(
		"lampe_ambiance",
		"Lampe d'ambiance",
		"Meuble",
		1,
		80,
		3,
		"Appart",
		V(-21.4, 0, 14.4),
		0,
		"Lumière chaude dans le salon.",
		{ Style = 1 }
	),
	o(
		"bibliotheque",
		"Bibliothèque",
		"Meuble",
		1,
		200,
		3,
		"Appart",
		V(-22.1, 0, 3.4),
		90,
		"Des livres et des figurines.",
		{ Style = 2 }
	),
	o(
		"aquarium",
		"Aquarium",
		"Meuble",
		1,
		900,
		6,
		"Appart",
		V(3.8, 0, -7.1),
		0,
		"Les fans adorent le poisson.",
		{ Style = 3 }
	),
}

local PAR_ID: { [string]: Objet } = {}
for _, objet in LISTE do
	assert(PAR_ID[objet.Id] == nil, "Id en double dans le catalogue : " .. objet.Id)
	PAR_ID[objet.Id] = objet
	local effet = EFFETS[objet.Id]
	if effet then
		objet.Effet = effet
		objet.Description ..= ` Effet : {effet.Texte}.`
	end
end

local CATEGORIES_A_GAMME: { Categorie } =
	{ "Camera", "Ordinateur", "Micro", "Lumiere", "Ecran", "Ambiance", "Lit", "Drone" }

local Catalogue = {}

Catalogue.Liste = LISTE
Catalogue.CategoriesAGamme = CATEGORIES_A_GAMME

Catalogue.NomsCategories = {
	Camera = "Caméra",
	Ordinateur = "Ordinateur",
	Micro = "Micro",
	Lumiere = "Lumière",
	Ecran = "Écran",
	Ambiance = "Ambiance",
	Lit = "Lit",
	Drone = "Drone",
	Meuble = "Meuble",
} :: { [string]: string }

-- Bonus d'énergie max selon la gamme du lit
Catalogue.ConfortLit = { 0, 15, 30 } :: { number }

-- Total des effets des meubles possédés
function Catalogue.Bonus(possedes: { string }): { Vues: number, Abonnes: number, Energie: number, Idee: number }
	local b = { Vues = 0, Abonnes = 0, Energie = 0, Idee = 0 }
	for _, id in possedes do
		local e = EFFETS[id]
		if e then
			b.Vues += e.Vues or 0
			b.Abonnes += e.Abonnes or 0
			b.Energie += e.Energie or 0
			b.Idee += e.Idee or 0
		end
	end
	return b
end

function Catalogue.Obtenir(id: string): Objet?
	return PAR_ID[id]
end

-- Position monde d'un objet installé
function Catalogue.CF(objet: Objet): CFrame
	local repere = if objet.Repere == "Bureau" then Lieux.RepereBureau else Lieux.Appart
	return repere * CFrame.new(objet.Position) * CFrame.Angles(0, math.rad(objet.Rotation), 0)
end

function Catalogue.ObjetsDeDepart(): { string }
	local ids = {}
	for _, objet in LISTE do
		if objet.Depart then
			table.insert(ids, objet.Id)
		end
	end
	return ids
end

-- Meilleure gamme possédée dans une catégorie (0 si rien)
function Catalogue.MeilleureGamme(possedes: { string }, categorie: string): number
	local meilleure = 0
	for _, id in possedes do
		local objet = PAR_ID[id]
		if objet and objet.Categorie == categorie and objet.Gamme > meilleure then
			meilleure = objet.Gamme
		end
	end
	return meilleure
end

-- Objet installé dans une catégorie à gamme (le meilleur possédé)
function Catalogue.Installe(possedes: { string }, categorie: string): Objet?
	local meilleur: Objet? = nil
	for _, id in possedes do
		local objet = PAR_ID[id]
		if objet and objet.Categorie == categorie and (meilleur == nil or objet.Gamme > meilleur.Gamme) then
			meilleur = objet
		end
	end
	return meilleur
end

function Catalogue.Style(possedes: { string }): number
	local total = 0
	for _, id in possedes do
		local objet = PAR_ID[id]
		if objet and objet.Style then
			total += objet.Style
		end
	end
	return total
end

return Catalogue
