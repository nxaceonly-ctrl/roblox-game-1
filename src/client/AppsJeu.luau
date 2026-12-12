--!strict
-- Les applis du téléphone du lot 4 (gameplay) : Statistiques, Événements (scoops, saison, défis), Prod.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formats = require(ReplicatedStorage.Shared.Formats)
local Telephone = require(script.Parent.Telephone)
local Ui = require(script.Parent.Ui)

local C = Ui.C
local ActionTel = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ActionTel") :: RemoteEvent

local function action(nom: string, a: any?): () -> ()
	return function()
		ActionTel:FireServer(nom, a)
	end
end

local function nombre(x: number): string
	x = math.floor(x)
	if x >= 1000000 then
		return (string.format("%.1f M", x / 1000000):gsub("%.0 M", " M"):gsub("%.", ","))
	elseif x >= 10000 then
		return (string.format("%.0f k", x / 1000))
	end
	local s = tostring(x)
	local r = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (r:gsub("^ ", ""))
end

local function jauge(valeur: number, max: number): string
	local n = math.clamp(math.floor(valeur / math.max(1, max) * 10 + 0.5), 0, 10)
	return string.rep("▰", n) .. string.rep("▱", 10 - n)
end

local function pourcent(x: number): string
	return `{math.floor(x * 100 + 0.5)} %`
end

-- petit graphique en barres (vues des dernières vidéos)
local function graphe(page: Instance, ordre: number, titre: string, valeurs: { number }, couleurs: { Color3 })
	local f = Ui.Boite(page, UDim2.new(1, -8, 0, 150), UDim2.new(), C.Carte, 10)
	f.LayoutOrder = ordre
	Ui.Texte(f, titre, UDim2.new(1, -20, 0, 20), UDim2.fromOffset(10, 6), 15, C.Texte, true)
	local max = 1
	for _, v in valeurs do
		max = math.max(max, v)
	end
	local n = math.max(1, #valeurs)
	for i, v in valeurs do
		local b = Instance.new("Frame")
		b.BorderSizePixel = 0
		b.AnchorPoint = Vector2.new(0, 1)
		b.BackgroundColor3 = couleurs[i] or C.Violet
		b.Size = UDim2.new(1 / n, -4, 0, math.max(3, v / max * 100))
		b.Position = UDim2.new((i - 1) / n, 12, 1, -12)
		b.Parent = f
		local coin = Instance.new("UICorner")
		coin.CornerRadius = UDim.new(0, 3)
		coin.Parent = b
	end
	return f
end

-- ---------------------------------------------------------------- Statistiques (idée 26)

type Resume = {
	N: number,
	T: string,
	F: string,
	E: number,
	V: number,
	H: number,
	R: number,
	C: number,
	J: number,
	B: boolean,
}

Telephone.App({
	Id = "stats",
	Nom = "Statistiques",
	Emoji = "📊",
	Couleur = Color3.fromRGB(60, 120, 230),
	Construire = function(page, e)
		local h: { Resume } = e.Historique or {}
		local com = e.Communaute or {}
		if #h == 0 then
			Telephone.Carte(page, 0, "📊 Pas encore de données", {
				"Publie ta première vidéo : ici tu verras la rétention, les clics, les meilleures heures et le meilleur format.",
			})
			return
		end
		-- moyennes
		local sR, sC, sE, sV = 0, 0, 0, 0
		for _, v in h do
			sR += v.R
			sC += v.C
			sE += v.E
			sV += v.V
		end
		local n = #h
		Telephone.Carte(page, 0, `📊 Tes {n} dernières vidéos`, {
			`⏱ Rétention moyenne : {pourcent(sR / n)}  {jauge(sR / n, 1)}`,
			`🖼 Clics sur la miniature : {string.format("%.1f", sC / n):gsub("%.", ",")} %`,
			`⭐ Étoiles moyennes : {string.format("%.1f", sE / n):gsub("%.", ",")}`,
			`👁 Vues moyennes : {nombre(sV / n)}`,
		}, Color3.fromRGB(25, 40, 80))

		-- graphique des 12 dernières
		local valeurs, couleurs = {}, {}
		for i = math.max(1, n - 11), n do
			table.insert(valeurs, h[i].V)
			table.insert(couleurs, if h[i].B then C.Or elseif h[i].E >= 4 then C.Turquoise else C.Violet)
		end
		graphe(page, 1, "👁 Vues des dernières vidéos  (or = buzz)", valeurs, couleurs)

		-- meilleur format (au moins 2 vidéos)
		local parFormat: { [string]: { S: number, N: number, R: number } } = {}
		local parCreneau: { [string]: { S: number, N: number } } = {}
		for _, v in h do
			if v.V > 0 then
				local pf = parFormat[v.F] or { S = 0, N = 0, R = 0 }
				pf.S += v.V
				pf.N += 1
				pf.R += v.R
				parFormat[v.F] = pf
				local nom = Formats.Creneau(v.H).Nom
				local pc = parCreneau[nom] or { S = 0, N = 0 }
				pc.S += v.V
				pc.N += 1
				parCreneau[nom] = pc
			end
		end
		local formats: { { Id: string, Moy: number, N: number, R: number } } = {}
		for id, x in parFormat do
			table.insert(formats, { Id = id, Moy = x.S / x.N, N = x.N, R = x.R / x.N })
		end
		table.sort(formats, function(a, b)
			return a.Moy > b.Moy
		end)
		local lignesF = {}
		for i, x in formats do
			if i > 5 then
				break
			end
			local f = Formats.Obtenir(x.Id)
			table.insert(
				lignesF,
				`{if i == 1 then "🥇" elseif i == 2 then "🥈" elseif i == 3 then "🥉" else "·"} {if f
					then f.Emoji .. " " .. f.Nom
					else x.Id} : {nombre(x.Moy)} vues en moyenne ({x.N} vidéo{if x.N > 1 then "s" else ""}) · rétention {pourcent(
					x.R
				)}`
			)
		end
		Telephone.Carte(page, 2, "🏆 Tes formats qui marchent", lignesF)

		-- meilleures heures
		local creneaux: { { Nom: string, Moy: number, N: number } } = {}
		for nom, x in parCreneau do
			table.insert(creneaux, { Nom = nom, Moy = x.S / x.N, N = x.N })
		end
		table.sort(creneaux, function(a, b)
			return a.Moy > b.Moy
		end)
		local lignesH = {}
		for _, x in creneaux do
			table.insert(lignesH, `🕒 {x.Nom} : {nombre(x.Moy)} vues en moyenne ({x.N})`)
		end
		table.insert(
			lignesH,
			"Astuce : le prime time (17 h – 21 h) donne ×1,2. Tu peux programmer la mise en ligne."
		)
		Telephone.Carte(page, 3, "🕒 Tes meilleures heures", lignesH)

		-- rétention : la dernière vidéo, avec sa courbe
		local derniere = h[n]
		local pts = Formats.Courbe(derniere.R)
		local valeursR, couleursR = {}, {}
		for _, v in pts do
			table.insert(valeursR, v)
			table.insert(couleursR, if v >= 0.5 then C.Turquoise elseif v >= 0.25 then C.Or else C.Rouge)
		end
		graphe(page, 4, `⏱ Rétention de « {derniere.T} » : {pourcent(derniere.R)}`, valeursR, couleursR)

		-- image de la chaîne
		if com.Reputation then
			local r = com.Reputation :: number
			Telephone.Carte(page, 5, "🗞 Image de ta chaîne", {
				`Réputation : {r} / 100  {jauge(r, 100)}{if com.Haters then "   😤 vague de haters !" else ""}`,
				`Confiance du public : {com.Confiance or 0} / 100  {jauge(com.Confiance or 0, 100)}`,
				"Réputation = ton image en ville (rumeurs, haters) : elle change tes vues (×0,9 à ×1,1) et les sponsors.",
				"Confiance = ce que ton public pense de tes titres : elle change tes nouveaux abonnés.",
			}, Color3.fromRGB(45, 30, 60))
		end

		-- conseils
		local conseils = {}
		if sR / n < 0.5 then
			table.insert(conseils, "✂ Ta rétention est faible : soigne l'accroche et le rythme au montage.")
		end
		if sC / n < 5 then
			table.insert(
				conseils,
				"🖼 Peu de clics : essaie un fond qui claque et une expression qui va avec le format."
			)
		end
		if formats[1] then
			local f = Formats.Obtenir(formats[1].Id)
			table.insert(
				conseils,
				`📈 Ton public adore tes {if f then f.Nom else formats[1].Id} : fais-en une série !`
			)
		end
		if #conseils > 0 then
			Telephone.Carte(page, 6, "💡 Conseils", conseils)
		end
	end,
})

-- ---------------------------------------------------------------- Événements (idées 29, 30, 34)

Telephone.App({
	Id = "agenda",
	Nom = "En ville",
	Emoji = "📣",
	Couleur = Color3.fromRGB(230, 120, 40),
	Construire = function(page, e)
		local j = e.Jeu
		if not j then
			return
		end
		local heure = e.Heure or 8
		-- scoop
		if j.Scoop then
			local s = j.Scoop
			local etat = if s.Utilise
				then "✓ Filmé et publié en EXCLU"
				elseif s.Filme then "🎥 Filmé ! Publie vite ta vidéo EXCLU aujourd'hui."
				elseif heure < s.Debut then `⏳ Ça commence à {s.Debut} h`
				elseif heure < s.Fin then `🔴 EN CE MOMENT, jusqu'à {s.Fin} h · suis la colonne de lumière`
				else "C'est fini pour aujourd'hui."
			Telephone.Carte(page, 0, `{s.Emoji} Scoop du jour : {s.Nom}`, {
				`📍 {s.Lieu} · {s.Debut} h – {s.Fin} h`,
				etat,
				"Filmer un scoop rend ta prochaine vidéo du jour « EXCLU » : vues ×1,3 à ×2,1 et buzz ×2.",
				`Scoops différents filmés : {j.ScoopsFilmes} / {j.ScoopsTotal}`,
			}, Color3.fromRGB(70, 40, 20))
		else
			Telephone.Carte(page, 0, "📣 Pas de scoop aujourd'hui", {
				"Il ne se passe rien de spécial en ville. Reviens demain !",
			})
		end
		-- saison
		if j.Saison then
			local s = j.Saison
			local lignes = {}
			for i, t in s.Etapes do
				local etat = if s.Finie or i < s.Etape then "✓" elseif i == s.Etape then "▶" else "○"
				local suffixe = ""
				if not s.Finie and i == s.Etape and i == 1 then
					suffixe = `  ({s.Compte}/3)`
				elseif not s.Finie and i == s.Etape and i == 2 then
					suffixe = `  ({s.Compte}/10 {s.Objet})`
				end
				table.insert(lignes, `{etat} {t}{suffixe}`)
			end
			local noms = {}
			for _, id in s.Formats do
				local f = Formats.Obtenir(id)
				table.insert(noms, if f then f.Emoji .. " " .. f.Nom else id)
			end
			table.insert(lignes, `Formats à thème (vues ×1,3) : {table.concat(noms, ", ")}`)
			table.insert(
				lignes,
				if s.Finie
					then `🏅 Terminé ! Souvenir : {s.Souvenir}`
					else `Récompense : {nombre(s.Recompense)} € + souvenir « {s.Souvenir} »`
			)
			local carte =
				Telephone.Carte(page, 1, `{s.Emoji} Événement : {s.Nom}`, lignes, Color3.fromRGB(60, 25, 40))
			local _ = carte
		end
		-- défi d'un créateur
		if j.Defi then
			local d = j.Defi
			Telephone.Carte(page, 2, `{if d.Rival then "😏" else "💬"} Défi de {d.Createur}`, {
				`Fais un(e) {d.Format} d'au moins {d.Etoiles} ★`,
				`⏳ {if d.Reste <= 0 then "dernier jour !" else `{d.Reste} jour(s) restant(s)`}`,
				`Prime : {nombre(d.Prime)} € · il/elle partage ta vidéo (vues ×1,25)`,
			}, Color3.fromRGB(30, 50, 70))
		end
		Telephone.Carte(page, 3, "📈 Tes exploits en ville", {
			`Défis de créateurs relevés : {j.DefisFaits}  ·  ratés : {j.DefisRates}`,
			`Souvenirs de saison : {if #j.Souvenirs > 0 then #j.Souvenirs else "aucun pour l'instant"}`,
		})
	end,
})

-- ---------------------------------------------------------------- Prod (idée 31)

Telephone.App({
	Id = "prod",
	Nom = "Prod",
	Emoji = "🎬",
	Couleur = Color3.fromRGB(150, 40, 60),
	Construire = function(page, e)
		local pr = e.Prod
		if not pr then
			return
		end
		if not pr.Ouverte then
			Telephone.Carte(page, 0, "🔒 Ta boîte de production", {
				`Elle ouvre à {nombre(pr.Seuil)} abonnés.`,
				"Tu y signeras de jeunes créateurs, tu les coacheras, et tu toucheras 25 % de leurs revenus chaque nuit.",
			})
			return
		end
		Telephone.Carte(page, 0, "🎬 Ta boîte de production", {
			`Talents : {#pr.Talents} / {pr.Max}{if pr.Max < 4 then "  (la villa donne une place de plus)" else ""}`,
			`Cette nuit : +{nombre(pr.Hier)} € · au total : {nombre(pr.Gains)} €`,
			"Ta part : 25 % de ce que gagnent tes talents.",
		}, Color3.fromRGB(70, 20, 35))
		if pr.Offre then
			local o = pr.Offre
			local carte = Telephone.Carte(page, 1, `✍ Un talent veut signer : {o.Nom}`, {
				`{o.Format} · {nombre(o.Abonnes)} abonnés`,
				`Signature : {nombre(pr.Prix)} € (contrat, matériel)`,
			}, Color3.fromRGB(30, 60, 45))
			Telephone.Rangee(carte, 10, {
				{ Texte = "Signer", Couleur = C.Turquoise, Action = action("prod_signer") },
				{ Texte = "Refuser", Couleur = C.Fond, Action = action("prod_refuser") },
			})
		end
		for i, t in pr.Talents do
			local carte = Telephone.Carte(page, 10 + i, `⭐ {t.Nom}`, {
				`{t.Format} · {nombre(t.Abonnes)} abonnés · niveau {t.Niveau} / 5`,
				"Coacher : 1 h, une fois par jour · Promo : tous les 3 jours",
				`T'a rapporté {nombre(t.Gains)} €`,
			})
			Telephone.Rangee(carte, 10, {
				{
					Texte = if t.Coache then "Coaché ✓" else "🎓 Coacher",
					Couleur = if t.Coache then C.Fond else C.Violet,
					Action = action("prod_coacher", t.Index),
				},
				{
					Texte = if t.Promo then "Promo ✓" else "📣 Promo",
					Couleur = if t.Promo then C.Fond else C.Rouge,
					Action = action("prod_promo", t.Index),
				},
				{ Texte = "Libérer", Couleur = C.Fond, Action = action("prod_liberer", t.Index) },
			})
		end
	end,
})

return {}
