--!strict
-- Les applis du téléphone pour la maison et la progression (lot 4) :
-- Maison (logements, pièces, thèmes, note, vitrine), Déco, Matériel, Compétences, Équipe.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maison = require(ReplicatedStorage.Shared.Maison)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Catalogue = require(ReplicatedStorage.Shared.Catalogue)
local Telephone = require(script.Parent.Telephone)
local MaisonClient = require(script.Parent.MaisonClient)
local Ui = require(script.Parent.Ui)

local C = Ui.C
local ActionTel = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ActionTel") :: RemoteEvent

local function action(nom: string, a: any?): () -> ()
	return function()
		ActionTel:FireServer(nom, a)
	end
end

-- ---------------------------------------------------------------- Maison

Telephone.App({
	Id = "maison",
	Nom = "Maison",
	Emoji = "🏠",
	Couleur = Color3.fromRGB(230, 150, 60),
	Construire = function(page, e)
		local m = e.Maison
		if not m then
			return
		end
		local carte =
			Telephone.Carte(page, 0, `🏠 Note de la maison : {m.Note}/100`, m.Details, Color3.fromRGB(70, 45, 20))
		Telephone.Rangee(carte, 20, {
			{
				Texte = "📸 Carte vitrine",
				Couleur = C.Violet,
				Action = function()
					Telephone.Ouvrir(false)
					ActionTel:FireServer("vitrine")
				end,
			},
			{
				Texte = "🎥 Visite guidée",
				Action = function()
					Telephone.Ouvrir(false)
					ActionTel:FireServer("visite")
				end,
			},
		})
		if m.Nouveautes > 0 then
			Telephone.Carte(page, 1, `✨ {m.Nouveautes} nouveauté(s) depuis ton dernier room tour`, {
				"Un room tour maintenant aura le bonus complet (format 🏠 au bureau).",
			})
		end
		-- logements
		local ordre = 10
		for _, l in Maison.Logements do
			ordre += 1
			local possede = table.find(m.Logements, l.Id) ~= nil
			local ici = m.Logement == l.Id or (l.Id == "toit" and possede)
			local c = Telephone.Carte(
				page,
				ordre,
				`{l.Emoji} {l.Nom}{if m.Logement == l.Id then "  (tu vis ici)" elseif possede then "  ✓" else ""}`,
				{ l.Description, if possede then "" else `{l.Prix} € · {Niveaux.Nom(l.Niveau)}` }
			)
			if not possede then
				Telephone.Rangee(c, 20, {
					{
						Texte = if e.Niveau >= l.Niveau
							then `Acheter ({l.Prix} €)`
							else `🔒 {Niveaux.Nom(l.Niveau)}`,
						Couleur = if e.Niveau >= l.Niveau then C.Violet else C.Fond,
						Action = action("logement", l.Id),
					},
				})
			elseif not ici and (l.Id == "loft" or l.Id == "villa") then
				Telephone.Rangee(c, 20, { { Texte = "Vivre ici", Action = action("demenager", l.Id) } })
			end
		end
		-- pièces
		for _, piece in Maison.Pieces do
			if piece.Prix > 0 then
				ordre += 1
				local faite = table.find(m.Pieces, piece.Id) ~= nil
				local c = Telephone.Carte(
					page,
					ordre,
					`{piece.Emoji} {piece.Nom}{if faite then "  ✓" else ""}`,
					{ piece.Description }
				)
				if not faite then
					local logementOk = table.find(m.Logements, piece.Logement) ~= nil
					local l = Maison.Logement(piece.Logement)
					Telephone.Rangee(c, 20, {
						{
							Texte = if not logementOk
								then `🔒 Il faut : {if l then l.Nom else piece.Logement}`
								elseif e.Niveau < piece.Niveau then `🔒 {Niveaux.Nom(piece.Niveau)}`
								else `Construire ({piece.Prix} €)`,
							Couleur = if logementOk and e.Niveau >= piece.Niveau then C.Violet else C.Fond,
							Action = action("piece", piece.Id),
						},
					})
				end
			end
		end
		-- thèmes du setup
		ordre += 1
		Telephone.Carte(
			page,
			ordre,
			"🎨 Thèmes du setup",
			{ "Ils changent les LED et le mur derrière toi en vidéo." }
		)
		for _, t in Maison.Themes do
			ordre += 1
			local possede = table.find(m.Themes, t.Id) ~= nil
			local formats = if table.find(t.Formats, "*") then "tous les formats" else table.concat(t.Formats, ", ")
			local c = Telephone.Carte(page, ordre, `{t.Emoji} {t.Nom}{if m.Theme == t.Id then "  (actif)" else ""}`, {
				t.Description,
				if #t.Formats > 0 then `+0,25 ★ : {formats}` else "",
			})
			if m.Theme ~= t.Id then
				Telephone.Rangee(c, 20, {
					{
						Texte = if possede
							then "Mettre ce thème"
							elseif t.Exclusif then "🎁 Défis de la semaine"
							elseif e.Niveau < t.Niveau then `🔒 {Niveaux.Nom(t.Niveau)}`
							else `Acheter ({t.Prix} €)`,
						Couleur = if possede or e.Niveau >= t.Niveau then C.Violet else C.Fond,
						Action = action("theme", t.Id),
					},
				})
			end
		end
	end,
})

-- ---------------------------------------------------------------- Déco

Telephone.App({
	Id = "deco",
	Nom = "Déco",
	Emoji = "🛋",
	Couleur = Color3.fromRGB(190, 120, 90),
	Construire = function(page, e)
		local m = e.Maison
		if not m then
			return
		end
		Telephone.Carte(page, 0, "Mode déco", {
			"Déplace et tourne tes meubles dans le loft comme tu veux.",
			"Chaque meuble déplacé ajoute de la note à ta maison.",
		})
		if #m.Meubles == 0 then
			Telephone.Carte(page, 1, "Aucun meuble", { "Achète des meubles chez Électro Comptoir." })
			return
		end
		for i, meuble in m.Meubles do
			local c = Telephone.Carte(page, i, `{meuble.Nom}{if meuble.Deplace then "  ✨" else ""}`, {})
			local boutons = {
				{
					Texte = "Déplacer",
					Couleur = C.Violet,
					Action = function()
						Telephone.Ouvrir(false)
						task.spawn(MaisonClient.Deplacer, meuble.Id)
					end,
				},
			}
			if meuble.Deplace then
				table.insert(
					boutons,
					{ Texte = "Remettre", Couleur = C.Fond, Action = action("deco_reset", meuble.Id) }
				)
			end
			Telephone.Rangee(c, 10, boutons)
		end
	end,
})

-- ---------------------------------------------------------------- Matériel

Telephone.App({
	Id = "materiel",
	Nom = "Matériel",
	Emoji = "🔧",
	Couleur = Color3.fromRGB(110, 120, 140),
	Construire = function(page, e)
		local m = e.Maison
		if not m then
			return
		end
		local c = Telephone.Carte(page, 0, "État du matériel", {
			"Chaque vidéo use un peu ton matériel.",
			"⚠ Au-dessus de 70 % : risque de panne en plein tournage. À 100 % : il compte une gamme en dessous.",
		})
		Telephone.Rangee(
			c,
			10,
			{ { Texte = "🧽 Entretien (1 h, 20 €, -40 %)", Couleur = C.Violet, Action = action("entretien") } }
		)
		local ordre = 1
		for _, cat in Maison.Usure.Categories do
			local u = m.Usure[cat]
			if u then
				ordre += 1
				local etat = if u.Usure >= 100
					then "💥 EN PANNE"
					elseif u.Usure >= 70 then "⚠ fatigué"
					else "✅ OK"
				local carte = Telephone.Carte(
					page,
					ordre,
					`{Catalogue.NomsCategories[cat] or cat} : {u.Usure} %  {etat}`,
					{},
					if u.Usure >= 100
						then Color3.fromRGB(90, 30, 30)
						elseif u.Usure >= 70 then Color3.fromRGB(80, 60, 20)
						else nil
				)
				if u.Usure > 0 then
					Telephone.Rangee(
						carte,
						10,
						{ { Texte = `Faire venir le réparateur ({u.Prix} €)`, Action = action("reparer", cat) } }
					)
				end
			end
		end
	end,
})

-- ---------------------------------------------------------------- Compétences

Telephone.App({
	Id = "competences",
	Nom = "Compétences",
	Emoji = "✨",
	Couleur = Color3.fromRGB(150, 90, 230),
	Construire = function(page, e)
		local m = e.Maison
		if not m then
			return
		end
		Telephone.Carte(page, 0, `✨ Points à dépenser : {m.Points}`, {
			"+1 point par niveau, +1 toutes les 10 vidéos, +1 par trophée.",
		}, Color3.fromRGB(60, 30, 100))
		local ordre = 0
		for _, br in Maison.Branches do
			ordre += 10
			Telephone.Carte(page, ordre, `{br.Emoji} {br.Nom}`, {})
			for _, comp in Maison.Competences do
				if comp.Branche == br.Id then
					ordre += 1
					local acquise = m.Competences[comp.Id] == true
					local pre = Maison.Prerequis(comp)
					local dispo = not acquise and (pre == nil or m.Competences[pre.Id] == true)
					local c = Telephone.Carte(
						page,
						ordre,
						`{if acquise then "✅" elseif dispo then "⬜" else "🔒"} {comp.Nom}  ({comp.Cout} pt)`,
						{ comp.Description },
						if acquise then Color3.fromRGB(40, 70, 50) else nil
					)
					if dispo then
						Telephone.Rangee(c, 10, {
							{
								Texte = "Apprendre",
								Couleur = if m.Points >= comp.Cout then C.Violet else C.Fond,
								Action = action("competence", comp.Id),
							},
						})
					end
				end
			end
		end
	end,
})

-- ---------------------------------------------------------------- Équipe

Telephone.App({
	Id = "equipe",
	Nom = "Équipe",
	Emoji = "👥",
	Couleur = Color3.fromRGB(60, 160, 200),
	Construire = function(page, e)
		local m = e.Maison
		if not m then
			return
		end
		Telephone.Carte(page, 0, "Ton équipe", {
			"Ils sont payés chaque nuit. Si tu ne peux pas payer, ils démissionnent.",
		})
		for i, emp in Maison.Employes do
			local embauche = table.find(m.Employes, emp.Id) ~= nil
			local c = Telephone.Carte(
				page,
				i,
				`{emp.Emoji} {emp.Nom}, {emp.Role}{if embauche then "  ✓" else ""}`,
				{ emp.Description, `Salaire : {emp.Salaire} € par jour · {Niveaux.Nom(emp.Niveau)}` },
				if embauche then Color3.fromRGB(30, 70, 80) else nil
			)
			Telephone.Rangee(c, 10, {
				if embauche
					then { Texte = "Fin de contrat", Action = action("renvoyer", emp.Id) }
					else {
						Texte = if e.Niveau >= emp.Niveau then "Embaucher" else `🔒 {Niveaux.Nom(emp.Niveau)}`,
						Couleur = if e.Niveau >= emp.Niveau then C.Violet else C.Fond,
						Action = action("embaucher", emp.Id),
					},
			})
		end
	end,
})

return {}
