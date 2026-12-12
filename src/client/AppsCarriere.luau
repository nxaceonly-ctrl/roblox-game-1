--!strict
-- Les applis du téléphone du lot 5 : Sponsors, Merch, Histoire, Succès, Semaine, Profil (et mode photo).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formats = require(ReplicatedStorage.Shared.Formats)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Carriere = require(ReplicatedStorage.Shared.Carriere)
local Telephone = require(script.Parent.Telephone)
local CarriereClient = require(script.Parent.CarriereClient)
local Ui = require(script.Parent.Ui)

local C = Ui.C
local ActionTel = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ActionTel") :: RemoteEvent

local function action(nom: string, a: any?, b: any?): () -> ()
	return function()
		ActionTel:FireServer(nom, a, b)
	end
end

local function nombre(x: number): string
	local s = tostring(math.floor(x))
	local r = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (r:gsub("^ ", ""))
end

local function barre(valeur: number, but: number): string
	local n = math.clamp(math.floor(valeur / math.max(1, but) * 10), 0, 10)
	return string.rep("▰", n) .. string.rep("▱", 10 - n)
end

local function nomsFormats(ids: { string }): string
	local t = {}
	for _, id in ids do
		local f = Formats.Obtenir(id)
		table.insert(t, if f then `{f.Emoji} {f.Nom}` else id)
	end
	return table.concat(t, ", ")
end

-- ---------------------------------------------------------------- Sponsors

Telephone.App({
	Id = "sponsors",
	Nom = "Sponsors",
	Emoji = "🤝",
	Couleur = Color3.fromRGB(40, 150, 110),
	Construire = function(page, e)
		local c = e.Carriere
		if not c then
			return
		end
		local s = c.Sponsor
		Telephone.Carte(
			page,
			0,
			`⭐ Réputation auprès des marques : {string.rep("★", s.Reputation)}{string.rep("☆", 5 - s.Reputation)}`,
			{
				`{s.Remplis} contrat(s) rempli(s) · {nombre(s.Gains)} € gagnés`,
				"Les marques se parlent : un contrat raté fait fuir les autres.",
			}
		)
		if s.Contrat then
			local k = s.Contrat
			local carte = Telephone.Carte(page, 1, `{k.Emoji} Contrat en cours : {k.Nom}`, {
				`Présenter {k.Produit}`,
				`{barre(k.Faites, k.Videos)}  {k.Faites}/{k.Videos} vidéos`,
				`⏳ {if k.Reste <= 0 then "dernier jour !" else `{k.Reste} jour(s) restant(s)`}`,
				`{k.ParVideo} € par vidéo · prime {k.Prime} € à la fin`,
				`Formats qui collent : {nomsFormats(k.Formats)}`,
				"Coche « Placement » dans le menu de tournage.",
			}, Color3.fromRGB(20, 60, 45))
			Telephone.Rangee(carte, 20, {
				{ Texte = "Rompre le contrat", Couleur = C.Fond, Action = action("sponsor_rompre") },
			})
		end
		if s.Offre then
			local o = s.Offre
			local lignes = {
				`« On aimerait que tu présentes {o.Produit}. »`,
				`{o.Videos} vidéos en {o.Jours} jours`,
				`💶 {o.ParVideo} € par vidéo + {o.Prime} € de prime`,
				`Formats : {nomsFormats(o.Formats)}`,
				`L'offre expire {if o.Expire <= 0 then "ce soir" else `dans {o.Expire} jour(s)`}.`,
			}
			if o.Id == "cryptomax" then
				table.insert(lignes, "🤔 Ça paie beaucoup… un peu trop ?")
			end
			local carte =
				Telephone.Carte(page, 2, `{o.Emoji} Nouvelle offre : {o.Nom}`, lignes, Color3.fromRGB(30, 50, 70))
			local boutons = {
				{ Texte = "Accepter", Couleur = C.Turquoise, Action = action("sponsor_accepter") },
			}
			if not o.Negocie then
				table.insert(
					boutons,
					{ Texte = "Négocier +30 %", Couleur = C.Violet, Action = action("sponsor_negocier") }
				)
			end
			table.insert(boutons, { Texte = "Refuser", Couleur = C.Fond, Action = action("sponsor_refuser") })
			Telephone.Rangee(carte, 20, boutons)
		elseif not s.Contrat then
			Telephone.Carte(page, 3, "📭 Pas d'offre pour l'instant", {
				if e.Niveau < 2
					then "Les marques s'intéressent aux chaînes à partir du niveau 2."
					else "Les offres arrivent le matin, par message. Plus ta réputation est haute, plus elles viennent souvent.",
			})
		end
		local ordre = 10
		for _, sp in Carriere.Sponsors do
			ordre += 1
			Telephone.Carte(page, ordre, `{sp.Emoji} {sp.Nom}`, {
				`{sp.Produit} · dès {Niveaux.Nom(sp.Niveau)}`,
			})
		end
	end,
})

-- ---------------------------------------------------------------- Merch

local choixNom = 1
local choixCouleur = 1

Telephone.App({
	Id = "merch",
	Nom = "Merch",
	Emoji = "👕",
	Couleur = Color3.fromRGB(200, 60, 90),
	Construire = function(page, e)
		local c = e.Carriere
		if not c then
			return
		end
		local m = c.Merch
		if not m.Cree then
			local carte = Telephone.Carte(page, 0, "👕 Lance ta marque", {
				"Choisis un nom et une couleur. Tes fans achètent la nuit, selon tes abonnés, leur confiance et la hype.",
				`Nom : <b>{m.Noms[choixNom]}</b>`,
				`Couleur : <b>{Carriere.CouleursMerch[choixCouleur].Nom}</b>`,
				"Création : 300 € · niveau 3",
			})
			local function rafraichir()
				Telephone.MettreAJour(e)
			end
			Telephone.Rangee(carte, 20, {
				{
					Texte = "Nom ⟳",
					Couleur = C.Fond,
					Action = function()
						choixNom = choixNom % #m.Noms + 1
						rafraichir()
					end,
				},
				{
					Texte = "Couleur ⟳",
					Couleur = C.Fond,
					Action = function()
						choixCouleur = choixCouleur % #Carriere.CouleursMerch + 1
						rafraichir()
					end,
				},
			})
			Telephone.Rangee(carte, 21, {
				{
					Texte = if e.Niveau >= 3 then "Créer la marque (300 €)" else "🔒 Niveau 3",
					Couleur = if e.Niveau >= 3 then C.Rouge else C.Fond,
					Action = action("merch_creer", choixNom, Carriere.CouleursMerch[choixCouleur].Id),
				},
			})
			return
		end
		Telephone.Carte(page, 0, `👕 {m.Nom}`, {
			`🔥 Hype : ×{string.format("%.1f", m.Hype)}  (monte avec la promo en vidéo et les meet-ups)`,
			`Cette nuit : {m.Hier} vente(s) · +{nombre(m.HierArgent)} €`,
			`Total : {nombre(m.Ventes)} ventes · {nombre(m.Gains)} €`,
			"Ton présentoir est dans le loft, près de l'entrée, à gauche.",
		}, Color3.fromRGB(70, 20, 35))
		for i, x in m.Produits do
			local marge = x.Prix - x.Cout
			local avis = if x.Prix > x.Conseille * 1.45
				then "😬 trop cher : la confiance baisse"
				elseif x.Prix < x.Conseille * 0.8 then "🔥 bon plan : ça part vite"
				else "👍 prix correct"
			local carte = Telephone.Carte(page, i, `{x.Emoji} {x.Nom}  ·  stock {x.Stock}`, {
				`Prix : {x.Prix} € (conseillé {x.Conseille} €) · marge {marge} €`,
				avis,
			})
			if e.Niveau < x.Niveau then
				Telephone.Rangee(
					carte,
					20,
					{ { Texte = `🔒 {Niveaux.Nom(x.Niveau)}`, Couleur = C.Fond, Action = function() end } }
				)
			else
				Telephone.Rangee(carte, 20, {
					{ Texte = "Prix −", Couleur = C.Fond, Action = action("merch_prix", x.Id, -1) },
					{ Texte = "Prix +", Couleur = C.Fond, Action = action("merch_prix", x.Id, 1) },
				})
				Telephone.Rangee(carte, 21, {
					{
						Texte = `+25 ({x.Cout * 25} €)`,
						Couleur = C.Violet,
						Action = action("merch_commander", x.Id, 25),
					},
					{
						Texte = `+100 ({math.floor(x.Cout * 100 * 0.9)} €)`,
						Couleur = C.Violet,
						Action = action("merch_commander", x.Id, 100),
					},
					{
						Texte = `+500`,
						Couleur = C.Violet,
						Action = action("merch_commander", x.Id, 500),
					},
				})
			end
		end
	end,
})

-- ---------------------------------------------------------------- Histoire

Telephone.App({
	Id = "histoire",
	Nom = "Histoire",
	Emoji = "📖",
	Couleur = Color3.fromRGB(110, 80, 200),
	Groupe = "moi",
	Onglet = "Histoire",
	Construire = function(page, e)
		local c = e.Carriere
		if not c then
			return
		end
		if c.Fin.Etape == 1 and not c.Fin.Vue then
			local carte = Telephone.Carte(page, 0, "❤ Tes parents t'attendent", {
				"Sur la plage, au coucher du soleil.",
			}, Color3.fromRGB(90, 30, 50))
			Telephone.Rangee(carte, 20, {
				{
					Texte = "Les rejoindre",
					Couleur = C.Rouge,
					Action = function()
						Telephone.Ouvrir(false)
						ActionTel:FireServer("fin_plage")
					end,
				},
			})
		end
		local ch = c.Chapitre
		if ch then
			local lignes = { ch.Intro }
			for _, o in ch.Objectifs do
				local fait = o.Valeur >= o.But
				table.insert(
					lignes,
					`{if fait then "✓" else "○"} {o.Texte}{if fait or o.But <= 1
						then ""
						else `  {barre(o.Valeur, o.But)}`}`
				)
			end
			Telephone.Carte(page, 1, `📖 Chapitre {ch.Numero} · {ch.Titre}`, lignes, Color3.fromRGB(40, 30, 80))
		elseif c.Fin.Vue then
			Telephone.Carte(page, 1, "📖 Histoire terminée", {
				"Tu as retrouvé tes parents. Ta chaîne continue : vise le record !",
			}, Color3.fromRGB(40, 30, 80))
		end
		for i, chap in Carriere.Chapitres do
			if i <= c.ChapitresFinis then
				Telephone.Carte(page, 10 + i, `✓ Chapitre {i} · {chap.Titre}`, {
					if chap.Fin ~= "" then chap.Fin else "",
				})
			elseif i > c.ChapitresFinis + 1 then
				Telephone.Carte(page, 10 + i, `🔒 Chapitre {i}`, { "???" })
			end
		end
		Telephone.Carte(page, 30, "🏅 Pépites d'Or", {
			if #c.Pepites > 0 then table.concat(c.Pepites, "\n") else "Aucune pour l'instant.",
			`Prochaine cérémonie : dans {c.ProchaineCeremonie} jour(s), sur la Grande Place.`,
		})
	end,
})

-- ---------------------------------------------------------------- Succès

Telephone.App({
	Id = "succes",
	Nom = "Succès",
	Emoji = "🏆",
	Couleur = Color3.fromRGB(220, 160, 40),
	Groupe = "moi",
	Onglet = "Succès",
	Construire = function(page, e)
		local c = e.Carriere
		if not c then
			return
		end
		Telephone.Carte(page, 0, `🏆 {c.NbSucces} / {#c.Succes} succès`, {
			barre(c.NbSucces, #c.Succes),
			"Chaque succès rapporte 100 €.",
		}, Color3.fromRGB(70, 50, 10))
		local ordre = 0
		for _, s in c.Succes do
			ordre += 1
			Telephone.Carte(
				page,
				if s.Fait then ordre else 100 + ordre,
				`{if s.Fait then s.Emoji else "🔒"} {s.Nom}`,
				{ s.Texte .. (if s.Fait or s.But <= 1 then "" else `  ({nombre(s.Valeur)}/{nombre(s.But)})`) },
				if s.Fait then Color3.fromRGB(45, 40, 20) else nil
			)
		end
	end,
})

-- ---------------------------------------------------------------- Défis de la semaine

Telephone.App({
	Id = "semaine",
	Nom = "Semaine",
	Emoji = "🗓",
	Couleur = Color3.fromRGB(60, 120, 220),
	Construire = function(page, e)
		local c = e.Carriere
		if not c then
			return
		end
		local h = c.Hebdo
		Telephone.Carte(page, 0, "🗓 Défis de la semaine", {
			`Encore {h.JoursRestants + 1} jour(s) de jeu cette semaine.`,
			"Chaque défi : +300 €. Les trois : un objet EXCLUSIF.",
			if h.Bonus then "✅ Semaine parfaite : exclusif gagné !" else "",
		}, Color3.fromRGB(20, 40, 80))
		for i, d in h.Defis do
			Telephone.Carte(page, i, `{if d.Fait then "✓" else "○"} {d.Texte}`, {
				`{barre(d.Valeur, d.But)}  {d.Valeur}/{d.But}`,
			})
		end
		Telephone.Carte(page, 10, "🎁 Objets exclusifs", {})
		for i, x in Carriere.Exclusifs do
			local a = table.find(c.Exclusifs, x.Id) ~= nil
			Telephone.Carte(page, 10 + i, `{if a then x.Emoji else "🔒"} {x.Nom}`, { x.Texte })
		end
		local cx = c.Connexion
		Telephone.Carte(page, 30, "🎁 Récompense du jour", {
			`Série en cours : {cx.Serie} jour(s) · {cx.Total} jour(s) au total`,
			"Connecte-toi chaque jour (vrai jour) : le 7e jour donne un exclusif.",
		})
	end,
})

-- ---------------------------------------------------------------- Profil et photo

Telephone.App({
	Id = "profil",
	Nom = "Profil",
	Emoji = "📸",
	Couleur = Color3.fromRGB(230, 70, 70),
	Groupe = "moi",
	Onglet = "Profil",
	Construire = function(page, e)
		local c = e.Carriere
		if not c then
			return
		end
		local p = c.Profil
		local carte = Telephone.Carte(page, 0, `🪪 {if e.Grade then e.Grade.Nom else e.TitreNiveau or ""}`, {
			`{nombre(e.Abonnes)} abonnés · {nombre(e.VuesTotales)} vues`,
			`{nombre(p.Videos)} vidéos en {p.Jours} jours`,
			`Meilleure vidéo : {nombre(p.Meilleure)} vues`,
			`Format préféré : {p.Format}`,
			`Confiance du public : {math.floor(p.Confiance)} / 100`,
			`Meilleur rang en ville : {if p.Rang < 99 then `n° {p.Rang}` else "—"}`,
			`🏆 {c.NbSucces} succès · 🏅 {#c.Pepites} Pépite(s)`,
			if c.Merch.Cree then `👕 Marque : {c.Merch.Nom}` else "",
		}, Color3.fromRGB(70, 25, 25))
		Telephone.Rangee(carte, 30, {
			{
				Texte = "📸 Mode photo (touche K)",
				Couleur = C.Rouge,
				Action = function()
					Telephone.Ouvrir(false)
					task.spawn(CarriereClient.ModePhoto)
				end,
			},
		})
		Telephone.Carte(page, 1, "Astuce", {
			"En mode photo : filtres, flou, poses, et ta carte de profil à afficher sur la photo.",
		})
	end,
})

return nil
