--!strict
-- La miniature d'une vidéo : le joueur la compose (fond, visage, texte, accessoire, couleur du texte)
-- et on en tire un taux de clic. Le même calcul sert à l'aperçu (client) et au résultat (serveur).

local Formats = require(script.Parent.Formats)

export type Choix = {
	Fond: string,
	Visage: string,
	Texte: number, -- index dans Format.Mots (0 = pas de texte)
	Accessoire: string,
	Couleur: string,
}

local Miniature = {}

Miniature.Fonds = {
	{ Id = "decor", Nom = "Le décor", Couleur = Color3.fromRGB(90, 110, 130), Flashy = false },
	{ Id = "jaune", Nom = "Jaune flash", Couleur = Color3.fromRGB(255, 214, 40), Flashy = true },
	{ Id = "rouge", Nom = "Rouge vif", Couleur = Color3.fromRGB(230, 45, 60), Flashy = true },
	{ Id = "nuit", Nom = "Bleu nuit", Couleur = Color3.fromRGB(25, 30, 70), Flashy = false },
	{ Id = "ciel", Nom = "Vue du ciel", Couleur = Color3.fromRGB(110, 170, 220), Flashy = false, Drone = true },
}

Miniature.Visages = {
	{ Id = "neutre", Nom = "Calme", Emoji = "😌" },
	{ Id = "choque", Nom = "Choqué", Emoji = "😱" },
	{ Id = "rire", Nom = "Mort de rire", Emoji = "😂" },
	{ Id = "cool", Nom = "Cool", Emoji = "😎" },
	{ Id = "serieux", Nom = "Sérieux", Emoji = "🤔" },
	{ Id = "aucun", Nom = "Pas de visage", Emoji = "🚫" },
}

Miniature.Accessoires = {
	{ Id = "aucun", Nom = "Rien", Emoji = "" },
	{ Id = "fleche", Nom = "Flèche rouge", Emoji = "➜" },
	{ Id = "cercle", Nom = "Cercle", Emoji = "◯" },
	{ Id = "feu", Nom = "Flamme", Emoji = "🔥" },
}

Miniature.Couleurs = {
	{ Id = "blanc", Nom = "Blanc", Couleur = Color3.fromRGB(255, 255, 255) },
	{ Id = "jaune", Nom = "Jaune", Couleur = Color3.fromRGB(255, 220, 50) },
	{ Id = "noir", Nom = "Noir", Couleur = Color3.fromRGB(15, 15, 20) },
}

local function trouver(liste: { any }, id: string): any
	for _, e in liste do
		if e.Id == id then
			return e
		end
	end
	return nil
end
Miniature.Trouver = trouver

function Miniature.ParDefaut(): Choix
	return { Fond = "decor", Visage = "neutre", Texte = 0, Accessoire = "aucun", Couleur = "blanc" }
end

-- Vérifie un choix venu du client (renvoie un choix propre)
function Miniature.Nettoyer(brut: any, formatId: string, avecDrone: boolean): Choix
	local c = Miniature.ParDefaut()
	if type(brut) ~= "table" then
		return c
	end
	local format = Formats.Obtenir(formatId)
	if type(brut.Fond) == "string" and trouver(Miniature.Fonds, brut.Fond) then
		if brut.Fond ~= "ciel" or avecDrone then
			c.Fond = brut.Fond
		end
	end
	if type(brut.Visage) == "string" and trouver(Miniature.Visages, brut.Visage) then
		c.Visage = brut.Visage
	end
	if type(brut.Texte) == "number" and format then
		c.Texte = math.clamp(math.floor(brut.Texte), 0, #format.Mots)
	end
	if type(brut.Accessoire) == "string" and trouver(Miniature.Accessoires, brut.Accessoire) then
		c.Accessoire = brut.Accessoire
	end
	if type(brut.Couleur) == "string" and trouver(Miniature.Couleurs, brut.Couleur) then
		c.Couleur = brut.Couleur
	end
	return c
end

-- La couleur de fond tendance du jour (idée 28) : un petit bonus si on la suit
function Miniature.FondDuJour(jour: number): string
	local fonds = { "decor", "jaune", "rouge", "nuit" }
	return fonds[(jour * 7 + 3) % #fonds + 1]
end

-- Taux de clic (en %) et conseils
function Miniature.Calculer(formatId: string, c: Choix, jour: number?): (number, { string })
	local format = Formats.Obtenir(formatId)
	local conseils = {}
	if not format then
		return 4, conseils
	end
	local ctr = 4
	local fond = trouver(Miniature.Fonds, c.Fond)

	-- le visage : ce qui colle au format
	if table.find(format.Visages, c.Visage) then
		ctr += 2.2
		table.insert(conseils, "✅ L'expression colle au format")
	elseif c.Visage == "aucun" then
		ctr -= 1
		table.insert(conseils, "⚠ Sans visage, les gens cliquent moins")
	else
		ctr += 0.4
		table.insert(conseils, "💡 Une autre expression irait mieux")
	end

	-- le fond
	if format.FondCalme then
		if fond and fond.Flashy then
			ctr -= 1.5
			table.insert(conseils, "⚠ Trop flashy pour de l'ASMR")
		else
			ctr += 1.2
			table.insert(conseils, "✅ Ambiance douce, parfait pour l'ASMR")
		end
	elseif c.Fond == "ciel" then
		ctr += if formatId == "vlog" or formatId == "defi24h" then 2 else 0.8
		table.insert(conseils, "✅ La vue du drone attire l'œil")
	elseif fond and fond.Flashy then
		ctr += 1
	elseif c.Fond == "decor" then
		ctr += if formatId == "vlog" or formatId == "cuisine" then 0.8 else 0.2
	end

	-- lisibilité du texte
	local mot = if c.Texte > 0 then format.Mots[c.Texte] else ""
	if mot ~= "" then
		local illisible = (c.Fond == "jaune" and c.Couleur == "jaune")
			or (c.Fond == "nuit" and c.Couleur == "noir")
			or (c.Fond == "rouge" and c.Couleur == "noir")
		if illisible then
			ctr -= 2
			table.insert(conseils, "⚠ On ne lit pas le texte : change sa couleur")
		else
			ctr += if format.FondCalme then 0 else 1.2
			if not format.FondCalme then
				table.insert(conseils, "✅ Texte court et lisible")
			end
		end
	elseif format.FondCalme then
		ctr += 0.8
	else
		table.insert(conseils, "💡 Un petit texte aiderait")
	end

	-- accessoire
	if c.Accessoire ~= "aucun" then
		if format.FondCalme then
			ctr -= 1
			table.insert(conseils, "⚠ Pas d'accessoire criard en ASMR")
		else
			ctr += 0.8
		end
	end
	-- tendance du jour
	if jour and c.Fond == Miniature.FondDuJour(jour) and not format.FondCalme then
		ctr += 0.8
		table.insert(conseils, "🎨 Fond à la mode aujourd'hui (+0,8 %)")
	end
	return math.clamp(ctr, 1, 13), conseils
end

-- Miniature « trop putaclic » : visage choqué + flèche ou cercle
function Miniature.Racoleuse(c: Choix): boolean
	return c.Visage == "choque" and (c.Accessoire == "fleche" or c.Accessoire == "cercle")
end

return Miniature
