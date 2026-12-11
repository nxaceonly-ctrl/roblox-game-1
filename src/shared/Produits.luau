--!strict
-- La boutique Robux : packs d'argent, pass permanents et boosts.
--
-- COMMENT LA BRANCHER (une seule fois, sur le Creator Hub) :
--   1. Publie le jeu, puis va sur create.roblox.com > ton expérience > Monétisation.
--   2. « Produits de développeur » : crée un produit par entrée de Produits.Developpeur,
--      avec le prix indiqué (Robux), puis copie son Id dans le champ Id ci-dessous.
--   3. « Passes » : crée un pass par entrée de Produits.Pass, mets-le en vente au prix
--      indiqué, puis copie son Id dans le champ Id ci-dessous.
-- Tant qu'un Id vaut 0, l'article s'affiche « Bientôt » et ne peut pas être acheté.
--
-- Prix de référence (site Roblox, 2026) : 500 Robux ≈ 5,99 €, 1 000 ≈ 11,99 €, 2 000 ≈ 23,99 €.
-- Les prix en Robux ci-dessous visent donc à peu près 5 €, 10 €, 25 €, 50 € et 100 €.

export type Developpeur = {
	Cle: string,
	Id: number,
	Robux: number,
	Nom: string,
	Description: string,
	Icone: string,
	Onglet: string, -- "argent" ou "boost"
	Argent: number?,
	Bonus: number?, -- % offert en plus (affiché sur la carte)
	Etiquette: string?, -- « POPULAIRE », « MEILLEURE OFFRE »…
	Euros: string?,
}

export type Pass = {
	Cle: string,
	Id: number,
	Robux: number,
	Nom: string,
	Description: string,
	Avantages: { string },
	Icone: string,
	Couleur: Color3,
}

local RGB = Color3.fromRGB

local Produits = {}

Produits.Developpeur = {
	-- ---- packs d'argent du jeu
	{
		Cle = "argent_1",
		Id = 0,
		Robux = 400,
		Nom = "Petit coup de pouce",
		Description = "De quoi t'offrir un vrai PC de bureau et un micro.",
		Icone = "💵",
		Onglet = "argent",
		Argent = 2500,
		Euros = "≈ 5 €",
	},
	{
		Cle = "argent_2",
		Id = 0,
		Robux = 800,
		Nom = "Liasse de billets",
		Description = "Un setup gamme 3 complet, sans attendre.",
		Icone = "💰",
		Onglet = "argent",
		Argent = 5500,
		Bonus = 10,
		Euros = "≈ 10 €",
	},
	{
		Cle = "argent_3",
		Id = 0,
		Robux = 2000,
		Nom = "Mallette du créateur",
		Description = "La caméra cinéma ou la station de montage tout de suite.",
		Icone = "💼",
		Onglet = "argent",
		Argent = 15000,
		Bonus = 20,
		Etiquette = "POPULAIRE",
		Euros = "≈ 25 €",
	},
	{
		Cle = "argent_4",
		Id = 0,
		Robux = 4000,
		Nom = "Coffre-fort",
		Description = "Le toit-terrasse, le studio insonorisé et tout le matériel.",
		Icone = "🔐",
		Onglet = "argent",
		Argent = 32000,
		Bonus = 28,
		Euros = "≈ 50 €",
	},
	{
		Cle = "argent_5",
		Id = 0,
		Robux = 8000,
		Nom = "Fortune de star",
		Description = "Assez pour la villa. Vis comme une légende dès maintenant.",
		Icone = "🏦",
		Onglet = "argent",
		Argent = 70000,
		Bonus = 40,
		Etiquette = "MEILLEURE OFFRE",
		Euros = "≈ 100 €",
	},
	-- ---- boosts (à usage unique)
	{
		Cle = "energie",
		Id = 0,
		Robux = 25,
		Nom = "Café serré",
		Description = "Ton énergie remonte au maximum, tout de suite.",
		Icone = "☕",
		Onglet = "boost",
	},
	{
		Cle = "livraison",
		Id = 0,
		Robux = 35,
		Nom = "Livraison immédiate",
		Description = "Toutes tes commandes arrivent devant ta porte maintenant.",
		Icone = "🚚",
		Onglet = "boost",
	},
	{
		Cle = "viral",
		Id = 0,
		Robux = 99,
		Nom = "Coup de pouce de l'algorithme",
		Description = "Tes 3 prochaines vidéos : +50 % de vues et 3× plus de chances de buzz.",
		Icone = "🚀",
		Onglet = "boost",
	},
} :: { Developpeur }

Produits.Pass = {
	{
		Cle = "vip",
		Id = 0,
		Robux = 399,
		Nom = "VIP ELYX",
		Description = "Le statut ultime du créateur.",
		Avantages = {
			"Couronne et nom doré au-dessus de la tête",
			"Nom doré au classement",
			"+10 % d'argent sur chaque vidéo",
			"+10 d'énergie max",
		},
		Icone = "👑",
		Couleur = RGB(255, 200, 69),
	},
	{
		Cle = "argent_x2",
		Id = 0,
		Robux = 699,
		Nom = "Revenus ×2",
		Description = "Les pubs paient le double, pour toujours.",
		Avantages = { "×2 sur l'argent des vidéos chaque nuit" },
		Icone = "💸",
		Couleur = RGB(46, 211, 183),
	},
	{
		Cle = "express",
		Id = 0,
		Robux = 249,
		Nom = "Livraison express",
		Description = "Plus besoin d'attendre le lendemain.",
		Avantages = { "Chaque achat arrive tout de suite devant ta porte" },
		Icone = "📦",
		Couleur = RGB(255, 138, 61),
	},
	{
		Cle = "endurance",
		Id = 0,
		Robux = 199,
		Nom = "Endurance",
		Description = "Tu tiens plus longtemps chaque jour.",
		Avantages = { "+30 d'énergie max", "Tu récupères toute ton énergie au réveil" },
		Icone = "⚡",
		Couleur = RGB(139, 108, 255),
	},
} :: { Pass }

function Produits.ParId(id: number): Developpeur?
	if id == 0 then
		return nil
	end
	for _, d in Produits.Developpeur do
		if d.Id == id then
			return d
		end
	end
	return nil
end

function Produits.PassParCle(cle: string): Pass?
	for _, p in Produits.Pass do
		if p.Cle == cle then
			return p
		end
	end
	return nil
end

function Produits.PassParId(id: number): Pass?
	if id == 0 then
		return nil
	end
	for _, p in Produits.Pass do
		if p.Id == id then
			return p
		end
	end
	return nil
end

return Produits
