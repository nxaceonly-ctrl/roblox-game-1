--!strict
-- Tout ce qu'on peut posséder : le setup, le lit et les meubles.
-- Les noms sont génériques et inventés : aucune vraie marque.
--
-- Catégories « à gamme » : on ne garde que le meilleur objet installé
-- (Camera, Ordinateur, Micro, Lumiere, Ecran, Ambiance, Lit).
-- Catégorie « Meuble » : chaque meuble a sa place fixe dans l'appart et ajoute du style.

export type Categorie = "Camera" | "Ordinateur" | "Micro" | "Lumiere" | "Ecran" | "Ambiance" | "Lit" | "Meuble"

export type Objet = {
	Id: string,
	Nom: string,
	Categorie: Categorie,
	Gamme: number,
	Prix: number,
	Niveau: number, -- niveau de créateur requis pour l'acheter
	Depart: boolean?, -- possédé dès le début de la partie
	Style: number?, -- meubles : bonus de style (déco visible en vidéo)
	Taille: Vector3,
	Couleur: Color3,
	Position: Vector3, -- position dans l'appart (repère de l'appart, posé au sol)
	Lumiere: Color3?, -- ajoute une lumière à l'objet
	Description: string,
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Emplacements du coin setup (repère de l'appart, voir Monde.luau)
local BUREAU_Y = 3.4
local P = {
	Camera = Vector3.new(-10.6, BUREAU_Y, -11.3),
	Ordinateur = Vector3.new(-17.4, BUREAU_Y, -11.2),
	Micro = Vector3.new(-12, BUREAU_Y, -11),
	Lumiere = Vector3.new(-7.5, 0, -10.5),
	Ecran = Vector3.new(-13.5, BUREAU_Y, -12.9),
	Ambiance = Vector3.new(-13, 6.5, -13.6),
	Lit = Vector3.new(14, 0, -9),
}

local LISTE: { Objet } = {
	-- Caméra
	{
		Id = "telephone",
		Nom = "Téléphone fêlé",
		Categorie = "Camera",
		Gamme = 1,
		Prix = 0,
		Niveau = 1,
		Depart = true,
		Taille = Vector3.new(0.4, 0.8, 0.1),
		Couleur = rgb(40, 40, 45),
		Position = P.Camera,
		Description = "Le vieux téléphone laissé par les parents. L'écran est fêlé.",
	},
	{
		Id = "webcam_hd",
		Nom = "Webcam HD",
		Categorie = "Camera",
		Gamme = 2,
		Prix = 250,
		Niveau = 2,
		Taille = Vector3.new(0.8, 0.5, 0.5),
		Couleur = rgb(30, 30, 30),
		Position = P.Camera,
		Description = "Image nette, enfin.",
	},
	{
		Id = "camera_4k",
		Nom = "Caméra 4K",
		Categorie = "Camera",
		Gamme = 3,
		Prix = 1500,
		Niveau = 5,
		Taille = Vector3.new(1, 1, 1.4),
		Couleur = rgb(20, 20, 25),
		Position = P.Camera,
		Description = "Sur trépied, chaque détail se voit.",
	},
	{
		Id = "camera_cinema",
		Nom = "Caméra cinéma",
		Categorie = "Camera",
		Gamme = 4,
		Prix = 9000,
		Niveau = 7,
		Taille = Vector3.new(1.4, 1.4, 2),
		Couleur = rgb(180, 30, 40),
		Position = P.Camera,
		Description = "La qualité d'un film.",
	},

	-- Ordinateur
	{
		Id = "vieux_portable",
		Nom = "Vieux portable",
		Categorie = "Ordinateur",
		Gamme = 1,
		Prix = 150,
		Niveau = 1,
		Taille = Vector3.new(2, 0.2, 1.4),
		Couleur = rgb(120, 120, 125),
		Position = P.Ordinateur,
		Description = "Lent, mais il permet de monter des vidéos et de jouer.",
	},
	{
		Id = "pc_bureau",
		Nom = "PC de bureau",
		Categorie = "Ordinateur",
		Gamme = 2,
		Prix = 450,
		Niveau = 2,
		Taille = Vector3.new(1, 2.4, 2),
		Couleur = rgb(60, 60, 70),
		Position = P.Ordinateur,
		Description = "Un vrai PC. Montage plus rapide.",
	},
	{
		Id = "pc_gamer",
		Nom = "PC gamer",
		Categorie = "Ordinateur",
		Gamme = 3,
		Prix = 1800,
		Niveau = 4,
		Taille = Vector3.new(1.2, 2.8, 2.4),
		Couleur = rgb(30, 30, 40),
		Position = P.Ordinateur,
		Lumiere = rgb(160, 90, 255),
		Description = "Avec des lumières partout. Très rapide.",
	},
	{
		Id = "station_montage",
		Nom = "Station de montage",
		Categorie = "Ordinateur",
		Gamme = 4,
		Prix = 9000,
		Niveau = 8,
		Taille = Vector3.new(1.4, 3, 2.6),
		Couleur = rgb(220, 220, 230),
		Position = P.Ordinateur,
		Lumiere = rgb(80, 200, 255),
		Description = "Le montage le plus rapide de la ville.",
	},

	-- Micro
	{
		Id = "ecouteurs",
		Nom = "Écouteurs",
		Categorie = "Micro",
		Gamme = 1,
		Prix = 0,
		Niveau = 1,
		Depart = true,
		Taille = Vector3.new(0.4, 0.2, 0.4),
		Couleur = rgb(240, 240, 240),
		Position = P.Micro,
		Description = "Le micro des écouteurs. Ça grésille.",
	},
	{
		Id = "micro_usb",
		Nom = "Micro USB",
		Categorie = "Micro",
		Gamme = 2,
		Prix = 120,
		Niveau = 2,
		Taille = Vector3.new(0.5, 1.2, 0.5),
		Couleur = rgb(50, 50, 55),
		Position = P.Micro,
		Description = "La voix est claire.",
	},
	{
		Id = "micro_bras",
		Nom = "Micro à bras",
		Categorie = "Micro",
		Gamme = 3,
		Prix = 900,
		Niveau = 5,
		Taille = Vector3.new(0.6, 2.2, 0.6),
		Couleur = rgb(25, 25, 25),
		Position = P.Micro,
		Description = "Comme à la radio.",
	},
	{
		Id = "micro_studio",
		Nom = "Micro studio",
		Categorie = "Micro",
		Gamme = 4,
		Prix = 5000,
		Niveau = 7,
		Taille = Vector3.new(0.8, 2.6, 0.8),
		Couleur = rgb(200, 170, 80),
		Position = P.Micro,
		Description = "Le son parfait.",
	},

	-- Lumière
	{
		Id = "lampe_bureau",
		Nom = "Lampe de bureau",
		Categorie = "Lumiere",
		Gamme = 1,
		Prix = 0,
		Niveau = 1,
		Depart = true,
		Taille = Vector3.new(0.6, 1.6, 0.6),
		Couleur = rgb(230, 200, 120),
		Position = P.Lumiere + Vector3.new(-1.5, BUREAU_Y, -1.5),
		Lumiere = rgb(255, 210, 150),
		Description = "Elle clignote un peu.",
	},
	{
		Id = "anneau_led",
		Nom = "Anneau LED",
		Categorie = "Lumiere",
		Gamme = 2,
		Prix = 90,
		Niveau = 2,
		Taille = Vector3.new(0.3, 5, 2),
		Couleur = rgb(250, 250, 255),
		Position = P.Lumiere,
		Lumiere = rgb(255, 255, 255),
		Description = "Plus d'ombres sur le visage.",
	},
	{
		Id = "panneaux_led",
		Nom = "Panneaux LED",
		Categorie = "Lumiere",
		Gamme = 3,
		Prix = 700,
		Niveau = 4,
		Taille = Vector3.new(0.4, 6, 2.6),
		Couleur = rgb(240, 240, 250),
		Position = P.Lumiere,
		Lumiere = rgb(220, 235, 255),
		Description = "Lumière douce et réglable.",
	},
	{
		Id = "eclairage_studio",
		Nom = "Éclairage studio",
		Categorie = "Lumiere",
		Gamme = 4,
		Prix = 4500,
		Niveau = 7,
		Taille = Vector3.new(0.6, 7, 3.2),
		Couleur = rgb(30, 30, 30),
		Position = P.Lumiere,
		Lumiere = rgb(255, 245, 230),
		Description = "Comme sur un plateau télé.",
	},

	-- Écrans
	{
		Id = "vieille_tele",
		Nom = "Vieille télé",
		Categorie = "Ecran",
		Gamme = 1,
		Prix = 0,
		Niveau = 1,
		Depart = true,
		Taille = Vector3.new(2.4, 2, 2),
		Couleur = rgb(90, 70, 55),
		Position = P.Ecran,
		Description = "Une télé à tube, lourde et floue.",
	},
	{
		Id = "un_ecran",
		Nom = "Écran plat",
		Categorie = "Ecran",
		Gamme = 2,
		Prix = 200,
		Niveau = 2,
		Taille = Vector3.new(3.2, 2, 0.2),
		Couleur = rgb(20, 20, 25),
		Position = P.Ecran,
		Description = "Un écran fin et net.",
	},
	{
		Id = "deux_ecrans",
		Nom = "Deux écrans",
		Categorie = "Ecran",
		Gamme = 3,
		Prix = 1200,
		Niveau = 4,
		Taille = Vector3.new(6.4, 2, 0.2),
		Couleur = rgb(20, 20, 25),
		Position = P.Ecran,
		Description = "Un pour jouer, un pour le chat.",
	},
	{
		Id = "trois_ecrans",
		Nom = "Trois écrans courbés",
		Categorie = "Ecran",
		Gamme = 4,
		Prix = 6000,
		Niveau = 7,
		Taille = Vector3.new(8.4, 2.4, 0.2),
		Couleur = rgb(15, 15, 20),
		Position = P.Ecran,
		Lumiere = rgb(120, 160, 255),
		Description = "Le cockpit du créateur.",
	},

	-- Ambiance (mur derrière le setup)
	{
		Id = "guirlande_led",
		Nom = "Guirlande LED",
		Categorie = "Ambiance",
		Gamme = 1,
		Prix = 40,
		Niveau = 1,
		Taille = Vector3.new(10, 0.2, 0.2),
		Couleur = rgb(255, 80, 160),
		Position = P.Ambiance + Vector3.new(0, 2, 0),
		Lumiere = rgb(255, 80, 160),
		Description = "Un peu de couleur derrière toi.",
	},
	{
		Id = "fond_lumineux",
		Nom = "Fond lumineux",
		Categorie = "Ambiance",
		Gamme = 2,
		Prix = 400,
		Niveau = 3,
		Taille = Vector3.new(10, 5, 0.2),
		Couleur = rgb(110, 70, 255),
		Position = P.Ambiance,
		Lumiere = rgb(140, 100, 255),
		Description = "Le fond qui fait pro.",
	},
	{
		Id = "panneaux_acoustiques",
		Nom = "Panneaux acoustiques",
		Categorie = "Ambiance",
		Gamme = 3,
		Prix = 2500,
		Niveau = 9,
		Taille = Vector3.new(11, 6, 0.4),
		Couleur = rgb(40, 40, 60),
		Position = P.Ambiance,
		Lumiere = rgb(255, 60, 90),
		Description = "Un vrai studio, le son et le look.",
	},

	-- Lit
	{
		Id = "matelas",
		Nom = "Vieux matelas",
		Categorie = "Lit",
		Gamme = 1,
		Prix = 0,
		Niveau = 1,
		Depart = true,
		Taille = Vector3.new(4, 0.8, 7),
		Couleur = rgb(200, 195, 180),
		Position = P.Lit,
		Description = "Posé par terre.",
	},
	{
		Id = "lit_simple",
		Nom = "Lit simple",
		Categorie = "Lit",
		Gamme = 2,
		Prix = 120,
		Niveau = 1,
		Taille = Vector3.new(4.4, 2, 7.4),
		Couleur = rgb(70, 110, 170),
		Position = P.Lit,
		Description = "Énergie max +15.",
	},
	{
		Id = "grand_lit",
		Nom = "Grand lit",
		Categorie = "Lit",
		Gamme = 3,
		Prix = 600,
		Niveau = 4,
		Taille = Vector3.new(6.5, 2.4, 7.6),
		Couleur = rgb(150, 60, 70),
		Position = P.Lit,
		Description = "Énergie max +30.",
	},

	-- Meubles (style)
	{
		Id = "canape",
		Nom = "Canapé",
		Categorie = "Meuble",
		Gamme = 1,
		Prix = 150,
		Niveau = 1,
		Style = 2,
		Taille = Vector3.new(7, 2.6, 3),
		Couleur = rgb(80, 90, 110),
		Position = Vector3.new(-9, 0, 8),
		Description = "Pour souffler entre deux vidéos.",
	},
	{
		Id = "table_basse",
		Nom = "Table basse",
		Categorie = "Meuble",
		Gamme = 1,
		Prix = 40,
		Niveau = 1,
		Style = 1,
		Taille = Vector3.new(4, 1.4, 2.2),
		Couleur = rgb(150, 110, 70),
		Position = Vector3.new(-9, 0, 4),
		Description = "Petite, mais elle fait son effet.",
	},
	{
		Id = "plante",
		Nom = "Plante verte",
		Categorie = "Meuble",
		Gamme = 1,
		Prix = 25,
		Niveau = 1,
		Style = 1,
		Taille = Vector3.new(1.4, 3.5, 1.4),
		Couleur = rgb(60, 150, 70),
		Position = Vector3.new(-18.5, 0, -6),
		Description = "Visible derrière toi en vidéo.",
	},
	{
		Id = "tapis",
		Nom = "Tapis",
		Categorie = "Meuble",
		Gamme = 1,
		Prix = 35,
		Niveau = 1,
		Style = 1,
		Taille = Vector3.new(8, 0.1, 5),
		Couleur = rgb(200, 80, 90),
		Position = Vector3.new(-12, 0, -8),
		Description = "Sous le coin setup.",
	},
	{
		Id = "poster",
		Nom = "Poster encadré",
		Categorie = "Meuble",
		Gamme = 1,
		Prix = 30,
		Niveau = 2,
		Style = 1,
		Taille = Vector3.new(0.2, 3, 2.2),
		Couleur = rgb(255, 190, 60),
		Position = Vector3.new(-19.8, 4.5, -9),
		Description = "Un poster de jeu (inventé).",
	},
	{
		Id = "lampe_ambiance",
		Nom = "Lampe d'ambiance",
		Categorie = "Meuble",
		Gamme = 1,
		Prix = 80,
		Niveau = 3,
		Style = 1,
		Taille = Vector3.new(1, 5, 1),
		Couleur = rgb(250, 140, 60),
		Position = Vector3.new(-18.5, 0, 12),
		Lumiere = rgb(255, 150, 70),
		Description = "Lumière chaude dans le salon.",
	},
	{
		Id = "bibliotheque",
		Nom = "Bibliothèque",
		Categorie = "Meuble",
		Gamme = 1,
		Prix = 200,
		Niveau = 3,
		Style = 2,
		Taille = Vector3.new(5, 7, 1.4),
		Couleur = rgb(120, 85, 55),
		Position = Vector3.new(-3, 0, -13),
		Description = "Des livres et des figurines.",
	},
	{
		Id = "aquarium",
		Nom = "Aquarium",
		Categorie = "Meuble",
		Gamme = 1,
		Prix = 900,
		Niveau = 6,
		Style = 3,
		Taille = Vector3.new(5, 3, 1.8),
		Couleur = rgb(80, 170, 230),
		Position = Vector3.new(3, 0, -13),
		Lumiere = rgb(80, 170, 255),
		Description = "Les fans adorent le poisson.",
	},
}

local PAR_ID: { [string]: Objet } = {}
for _, objet in LISTE do
	assert(PAR_ID[objet.Id] == nil, "Id en double dans le catalogue : " .. objet.Id)
	PAR_ID[objet.Id] = objet
end

local CATEGORIES_A_GAMME: { Categorie } = { "Camera", "Ordinateur", "Micro", "Lumiere", "Ecran", "Ambiance", "Lit" }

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
	Meuble = "Meuble",
} :: { [string]: string }

-- Bonus d'énergie max selon la gamme du lit
Catalogue.ConfortLit = { 0, 15, 30 } :: { number }

function Catalogue.Obtenir(id: string): Objet?
	return PAR_ID[id]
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
