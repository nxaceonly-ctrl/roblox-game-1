--!strict
-- Lot 4 : la maison et la progression. Les données partagées entre le serveur et le téléphone :
-- logements et pièces, thèmes de setup, usure du matériel, compétences, accessoires,
-- trophées, employés et note de la maison.

local Maison = {}

-- ---------------------------------------------------------------- logements et pièces

export type Logement = { Id: string, Nom: string, Emoji: string, Prix: number, Niveau: number, Description: string }

Maison.Logements = {
	{
		Id = "loft",
		Nom = "Le loft hérité",
		Emoji = "🧱",
		Prix = 0,
		Niveau = 1,
		Description = "L'appart de tes parents. Briques, verrière, et ton premier setup.",
	},
	{
		Id = "toit",
		Nom = "Le toit-terrasse",
		Emoji = "🌇",
		Prix = 12000,
		Niveau = 4,
		Description = "Tout le toit de l'immeuble rien qu'à toi : terrasse, jacuzzi, guirlandes et vue sur la ville. On y construit des pièces en plus.",
	},
	{
		Id = "villa",
		Nom = "La villa avec piscine",
		Emoji = "🏰",
		Prix = 90000,
		Niveau = 6,
		Description = "Une vraie villa aux Villas : salon immense, piscine, salle de sport, dressing. Ton setup et ton lit déménagent avec toi.",
	},
} :: { Logement }

export type Piece = {
	Id: string,
	Nom: string,
	Emoji: string,
	Prix: number,
	Niveau: number,
	Logement: string, -- logement qui doit être acheté avant
	Description: string,
}

Maison.Pieces = {
	{
		Id = "studio",
		Nom = "Studio fond vert",
		Emoji = "🟩",
		Prix = 3000,
		Niveau = 4,
		Logement = "toit",
		Description = "Fond vert, projecteurs, prompteur. Nouveau lieu de tournage : +0,5 étoile pour les tutos, réactions, unboxings, ASMR et shorts.",
	},
	{
		Id = "montage",
		Nom = "Salle de montage",
		Emoji = "🎞",
		Prix = 2500,
		Niveau = 4,
		Logement = "toit",
		Description = "Trois écrans et un fauteuil. Le montage prend 1 h de moins et le mini-jeu de montage devient plus facile.",
	},
	{
		Id = "sport",
		Nom = "Salle de sport perso",
		Emoji = "🏋",
		Prix = 0,
		Niveau = 6,
		Logement = "villa",
		Description = "Incluse avec la villa : une séance par jour fait monter la forme (énergie max).",
	},
	{
		Id = "dressing",
		Nom = "Dressing",
		Emoji = "👔",
		Prix = 0,
		Niveau = 6,
		Logement = "villa",
		Description = "Inclus avec la villa : ta garde-robe en grand, +0,1 étoile de style.",
	},
} :: { Piece }

function Maison.Logement(id: string): Logement?
	for _, l in Maison.Logements do
		if l.Id == id then
			return l
		end
	end
	return nil
end

function Maison.Piece(id: string): Piece?
	for _, l in Maison.Pieces do
		if l.Id == id then
			return l
		end
	end
	return nil
end

-- ---------------------------------------------------------------- thèmes de setup

export type Theme = {
	Id: string,
	Nom: string,
	Emoji: string,
	Prix: number,
	Niveau: number,
	Formats: { string }, -- formats qui gagnent +0,25 étoile
	Couleurs: { Color3 }, -- couleurs des LED (plusieurs = ça défile)
	Mur: Color3, -- couleur du mur derrière le bureau
	Description: string,
	Exclusif: boolean?, -- gagné avec les défis de la semaine, pas en vente
	Boutique: boolean?, -- exclusif de la boutique Robux
}

local RGB = Color3.fromRGB

Maison.Themes = {
	{
		Id = "neon",
		Nom = "Néon violet",
		Emoji = "💜",
		Prix = 0,
		Niveau = 1,
		Formats = {},
		Couleurs = { RGB(140, 90, 255) },
		Mur = RGB(34, 38, 50),
		Description = "Le thème de départ.",
	},
	{
		Id = "gamer",
		Nom = "Gamer RGB",
		Emoji = "🌈",
		Prix = 400,
		Niveau = 2,
		Formats = { "gaming", "reaction" },
		Couleurs = { RGB(255, 40, 80), RGB(255, 200, 40), RGB(40, 255, 120), RGB(40, 160, 255), RGB(200, 60, 255) },
		Mur = RGB(18, 18, 24),
		Description = "LED arc-en-ciel qui défilent. Le public gaming adore.",
	},
	{
		Id = "cosy",
		Nom = "Cosy bois",
		Emoji = "🪵",
		Prix = 350,
		Niveau = 2,
		Formats = { "vlog", "asmr", "cuisine" },
		Couleurs = { RGB(255, 170, 90) },
		Mur = RGB(120, 84, 60),
		Description = "Lumière chaude et bois clair. Parfait pour les vidéos calmes.",
	},
	{
		Id = "minimal",
		Nom = "Minimal blanc",
		Emoji = "🤍",
		Prix = 500,
		Niveau = 3,
		Formats = { "tuto", "unboxing" },
		Couleurs = { RGB(245, 245, 250) },
		Mur = RGB(225, 225, 228),
		Description = "Propre, net, sérieux. Ça fait pro pour les tutos.",
	},
	{
		Id = "pastel",
		Nom = "Pastel",
		Emoji = "🌸",
		Prix = 600,
		Niveau = 3,
		Formats = { "asmr", "short", "vlog" },
		Couleurs = { RGB(255, 160, 200), RGB(160, 210, 255) },
		Mur = RGB(240, 205, 215),
		Description = "Rose et bleu ciel, tout doux.",
	},
	{
		Id = "cyber",
		Nom = "Cyberpunk",
		Emoji = "🌃",
		Prix = 900,
		Niveau = 4,
		Formats = { "gaming", "defi24h", "short" },
		Couleurs = { RGB(0, 240, 255), RGB(255, 0, 170) },
		Mur = RGB(20, 16, 40),
		Description = "Cyan et magenta, ambiance ville du futur.",
	},
	{
		Id = "luxe",
		Nom = "Studio luxe",
		Emoji = "✨",
		Prix = 3000,
		Niveau = 6,
		Formats = { "*" },
		Couleurs = { RGB(255, 205, 120) },
		Mur = RGB(30, 26, 22),
		Description = "Noir et or. Un petit +0,25 étoile sur TOUS les formats.",
	},
	{
		Id = "aurore",
		Nom = "Aurore",
		Emoji = "🌌",
		Prix = 0,
		Niveau = 1,
		Formats = { "asmr", "vlog", "gaming", "short" },
		Couleurs = { RGB(60, 255, 170), RGB(40, 200, 255), RGB(170, 80, 255), RGB(60, 255, 170) },
		Mur = RGB(14, 22, 34),
		Description = "Exclusif : vert-violet qui ondule, comme une aurore boréale.",
		Exclusif = true,
	},
	{
		Id = "elyx",
		Nom = "ELYX rouge & noir",
		Emoji = "🎨",
		Prix = 0,
		Niveau = 1,
		Formats = { "gaming", "reaction", "short" },
		Couleurs = { RGB(255, 30, 50), RGB(150, 0, 20) },
		Mur = RGB(12, 10, 14),
		Description = "Exclusif boutique : la signature d'ELYX Studio.",
		Exclusif = true,
		Boutique = true,
	},
} :: { Theme }

function Maison.Theme(id: string): Theme
	for _, t in Maison.Themes do
		if t.Id == id then
			return t
		end
	end
	return Maison.Themes[1]
end

function Maison.ThemeAide(themeId: string, formatId: string): boolean
	local t = Maison.Theme(themeId)
	return table.find(t.Formats, formatId) ~= nil or table.find(t.Formats, "*") ~= nil
end

-- ---------------------------------------------------------------- usure du matériel

Maison.Usure = {
	Categories = { "Camera", "Micro", "Ordinateur", "Lumiere", "Ecran" },
	ParVideo = { Camera = 6, Micro = 5, Ordinateur = 6, Lumiere = 4, Ecran = 3 } :: { [string]: number },
	Fatigue = 70, -- au-dessus : risque de panne pendant un tournage
	Panne = 100, -- à 100 : l'objet compte une gamme en dessous
}

-- ---------------------------------------------------------------- compétences

export type Competence = {
	Id: string,
	Branche: string,
	Rang: number,
	Nom: string,
	Cout: number,
	Description: string,
}

Maison.Branches = {
	{ Id = "tournage", Nom = "Tournage", Emoji = "🎥" },
	{ Id = "montage", Nom = "Montage", Emoji = "🎞" },
	{ Id = "charisme", Nom = "Charisme", Emoji = "⭐" },
	{ Id = "business", Nom = "Business", Emoji = "💼" },
}

Maison.Competences = {
	{
		Id = "aisance",
		Branche = "tournage",
		Rang = 1,
		Nom = "Aisance",
		Cout = 1,
		Description = "Mini-jeux de tournage plus faciles.",
	},
	{
		Id = "endurance",
		Branche = "tournage",
		Rang = 2,
		Nom = "Endurance",
		Cout = 1,
		Description = "Les vidéos coûtent 20 % d'énergie en moins.",
	},
	{
		Id = "impro",
		Branche = "tournage",
		Rang = 3,
		Nom = "Roi de l'impro",
		Cout = 2,
		Description = "+0,5 étoile quand le tournage dépasse 80 %.",
	},
	{
		Id = "raccourcis",
		Branche = "montage",
		Rang = 1,
		Nom = "Raccourcis clavier",
		Cout = 1,
		Description = "Le montage prend 1 h de moins.",
	},
	{
		Id = "oeil",
		Branche = "montage",
		Rang = 2,
		Nom = "L'œil du graphiste",
		Cout = 1,
		Description = "+1 point de taux de clic sur les miniatures.",
	},
	{
		Id = "rythme",
		Branche = "montage",
		Rang = 3,
		Nom = "Sens du rythme",
		Cout = 2,
		Description = "+0,25 étoile sur toutes les vidéos.",
	},
	{
		Id = "presence",
		Branche = "charisme",
		Rang = 1,
		Nom = "Présence",
		Cout = 1,
		Description = "+10 % d'abonnés gagnés.",
	},
	{
		Id = "proche",
		Branche = "charisme",
		Rang = 2,
		Nom = "Proche des fans",
		Cout = 1,
		Description = "Les selfies rapportent deux fois plus d'abonnés.",
	},
	{
		Id = "showman",
		Branche = "charisme",
		Rang = 3,
		Nom = "Showman",
		Cout = 2,
		Description = "+30 % de dons pendant les lives, +10 % d'abonnés en plus.",
	},
	{
		Id = "negociation",
		Branche = "business",
		Rang = 1,
		Nom = "Négociation",
		Cout = 1,
		Description = "-10 % sur tout le matériel d'Électro Comptoir.",
	},
	{
		Id = "bosseur",
		Branche = "business",
		Rang = 2,
		Nom = "Gros bosseur",
		Cout = 1,
		Description = "Petits boulots payés 25 % de plus.",
	},
	{
		Id = "placement",
		Branche = "business",
		Rang = 3,
		Nom = "Placements malins",
		Cout = 2,
		Description = "Le livret rapporte 2 % par nuit au lieu de 1 %.",
	},
} :: { Competence }

function Maison.Competence(id: string): Competence?
	for _, c in Maison.Competences do
		if c.Id == id then
			return c
		end
	end
	return nil
end

-- la compétence d'avant dans la même branche (nil pour le rang 1)
function Maison.Prerequis(c: Competence): Competence?
	for _, autre in Maison.Competences do
		if autre.Branche == c.Branche and autre.Rang == c.Rang - 1 then
			return autre
		end
	end
	return nil
end

-- ---------------------------------------------------------------- accessoires (garde-robe)

export type Accessoire = {
	Id: string,
	Nom: string,
	Emoji: string,
	Prix: number,
	Niveau: number,
	Formats: { string },
	Place: string, -- "tete", "yeux", "cou", "oreilles"
}

Maison.Accessoires = {
	{
		Id = "casquette",
		Nom = "Casquette",
		Emoji = "🧢",
		Prix = 20,
		Niveau = 1,
		Formats = { "vlog", "short" },
		Place = "tete",
	},
	{
		Id = "bonnet",
		Nom = "Bonnet",
		Emoji = "🧶",
		Prix = 15,
		Niveau = 1,
		Formats = { "asmr", "cuisine" },
		Place = "tete",
	},
	{
		Id = "lunettes",
		Nom = "Lunettes de soleil",
		Emoji = "🕶",
		Prix = 35,
		Niveau = 2,
		Formats = { "vlog", "defi24h" },
		Place = "yeux",
	},
	{
		Id = "casque",
		Nom = "Casque audio",
		Emoji = "🎧",
		Prix = 60,
		Niveau = 2,
		Formats = { "gaming", "asmr", "reaction" },
		Place = "oreilles",
	},
	{
		Id = "chaine",
		Nom = "Chaîne dorée",
		Emoji = "📿",
		Prix = 250,
		Niveau = 4,
		Formats = { "unboxing", "defi24h" },
		Place = "cou",
	},
	{
		Id = "couronne",
		Nom = "Couronne de légende",
		Emoji = "👑",
		Prix = 0,
		Niveau = 10,
		Formats = { "*" },
		Place = "tete",
	},
	{
		Id = "casquette_or",
		Nom = "Casquette dorée",
		Emoji = "🧢",
		Prix = 0,
		Niveau = 1,
		Formats = { "vlog", "short", "gaming", "defi24h" },
		Place = "tete",
	},
} :: { Accessoire }

function Maison.Accessoire(id: string): Accessoire?
	for _, a in Maison.Accessoires do
		if a.Id == id then
			return a
		end
	end
	return nil
end

-- tenue (ou accessoire) qui va bien avec un format (les tenues sont dans VieVille)
Maison.TenuesFormats = {
	sweat = { "vlog", "gaming" },
	jean = { "vlog", "reaction" },
	sport = { "defi24h", "short" },
	ete = { "vlog", "cuisine" },
	neon = { "gaming", "short", "reaction" },
	gala = { "unboxing", "roomtour" },
} :: { [string]: { string } }

-- ---------------------------------------------------------------- trophées

export type Trophee = { Id: string, Nom: string, Seuil: number, Couleur: Color3, Recompense: string }

Maison.Trophees = {
	{
		Id = "diplome",
		Nom = "Diplôme des 1 000 abonnés",
		Seuil = 1000,
		Couleur = RGB(230, 225, 210),
		Recompense = "Un joli cadre pour ton mur.",
	},
	{
		Id = "argent",
		Nom = "Bouton d'argent (100 000)",
		Seuil = 100000,
		Couleur = RGB(205, 210, 220),
		Recompense = "+5 confiance, +0,1 étoile au bureau",
	},
	{
		Id = "or",
		Nom = "Bouton d'or (1 000 000)",
		Seuil = 1000000,
		Couleur = RGB(240, 190, 60),
		Recompense = "+10 confiance, la couronne de légende",
	},
	{
		Id = "diamant",
		Nom = "Bouton de diamant (10 000 000)",
		Seuil = 10000000,
		Couleur = RGB(170, 230, 255),
		Recompense = "Le sommet. Et peut-être une surprise…",
	},
} :: { Trophee }

-- ---------------------------------------------------------------- employés

export type Employe = {
	Id: string,
	Nom: string,
	Role: string,
	Emoji: string,
	Salaire: number,
	Niveau: number,
	Description: string,
}

Maison.Employes = {
	{
		Id = "hugo",
		Nom = "Hugo",
		Role = "Assistant de tournage",
		Emoji = "🎒",
		Salaire = 60,
		Niveau = 4,
		Description = "Porte le matériel et règle les lumières : mini-jeux plus faciles, matériel qui s'use 40 % moins vite.",
	},
	{
		Id = "lea",
		Nom = "Léa",
		Role = "Monteuse",
		Emoji = "🎞",
		Salaire = 120,
		Niveau = 5,
		Description = "Tu peux lui confier le montage : 0 h de montage pour toi, et un montage propre à 85 %.",
	},
	{
		Id = "sam",
		Nom = "Sam",
		Role = "Manager",
		Emoji = "📈",
		Salaire = 200,
		Niveau = 6,
		Description = "Négocie tes revenus (+15 % de pub), supprime les trolls la nuit et te fait un point chaque matin.",
	},
} :: { Employe }

function Maison.Employe(id: string): Employe?
	for _, e in Maison.Employes do
		if e.Id == id then
			return e
		end
	end
	return nil
end

return Maison
