--!strict
-- Le live en direct : chat qui défile, compteur de viewers, ambiance, et les événements préparés
-- par le serveur (questions, dons, sondage, vagues de trolls à modérer, raid).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Lieux = require(ReplicatedStorage.Shared.Lieux)
local Pseudos = require(ReplicatedStorage.Shared.Pseudos)
local Ui = require(script.Parent.Ui)
local Interface = require(script.Parent.Interface)
local Cinematique = require(script.Parent.Cinematique)

local C = Ui.C
local Direct = {}

local COULEURS_PSEUDO = {
	Color3.fromRGB(255, 120, 120),
	Color3.fromRGB(120, 200, 255),
	Color3.fromRGB(150, 255, 150),
	Color3.fromRGB(255, 210, 100),
	Color3.fromRGB(220, 150, 255),
}

local function hex(c: Color3): string
	return string.format("#%02X%02X%02X", c.R * 255, c.G * 255, c.B * 255)
end

function Direct.Jouer(d: any): any
	local evenements = d.Evenements :: { any }
	Cinematique.Debut(false)
	Cinematique.Placer(d.Plan or Lieux.Cameras.Webcam, 48)
	Cinematique.Mise(3.4, 2)

	local ecran = Interface.Ecran()
	local racine = Instance.new("Frame")
	racine.Name = "Live"
	racine.BackgroundTransparency = 1
	racine.Size = UDim2.fromScale(1, 1)
	racine.ZIndex = 50
	racine.Parent = ecran

	-- barre du haut
	local haut = Ui.Boite(racine, UDim2.fromOffset(520, 64), UDim2.fromOffset(24, 20), C.Fond, 12)
	haut.BackgroundTransparency = 0.2
	local enDirect = Ui.Boite(haut, UDim2.fromOffset(120, 34), UDim2.fromOffset(12, 15), C.Rouge, 8)
	Ui.Texte(enDirect, "● EN DIRECT", UDim2.fromScale(1, 1), UDim2.new(), 16, C.Texte, true).TextXAlignment =
		Enum.TextXAlignment.Center
	local viewersTexte =
		Ui.Texte(haut, "👁 0", UDim2.fromOffset(120, 34), UDim2.fromOffset(142, 15), 20, C.Texte, true)
	local chrono = Ui.Texte(haut, "0:00", UDim2.fromOffset(70, 34), UDim2.fromOffset(262, 15), 18, C.Doux, true)
	Ui.Texte(haut, "Ambiance", UDim2.fromOffset(150, 16), UDim2.fromOffset(340, 8), 12, C.Doux)
	local fondHype = Ui.Boite(haut, UDim2.fromOffset(160, 14), UDim2.fromOffset(340, 30), C.Carte, 7)
	local barreHype = Ui.Boite(fondHype, UDim2.fromScale(0.5, 1), UDim2.new(), C.Or, 7)

	-- le chat
	local chat = Ui.Boite(racine, UDim2.new(0, 360, 1, -120), UDim2.new(1, -384, 0, 20), C.Fond, 12)
	chat.BackgroundTransparency = 0.15
	Ui.Texte(chat, "💬 Chat du live", UDim2.new(1, -20, 0, 30), UDim2.fromOffset(12, 4), 15, C.Texte, true)
	local fil = Ui.Liste(chat, UDim2.new(1, -16, 1, -44), UDim2.fromOffset(8, 38), 3)
	local ordre = 0
	local function ecrire(auteur: string, texte: string, couleur: Color3?): Frame
		ordre += 1
		local ligne = Instance.new("Frame")
		ligne.BackgroundTransparency = 1
		ligne.Size = UDim2.new(1, -8, 0, 0)
		ligne.AutomaticSize = Enum.AutomaticSize.Y
		ligne.LayoutOrder = ordre
		ligne.Parent = fil
		local c = couleur or COULEURS_PSEUDO[(#auteur % #COULEURS_PSEUDO) + 1]
		local t = Ui.Texte(
			ligne,
			`<b><font color="{hex(c)}">{auteur}</font></b> {texte}`,
			UDim2.new(1, -40, 0, 0),
			UDim2.new(),
			14
		)
		t.AutomaticSize = Enum.AutomaticSize.Y
		-- on garde les 40 derniers messages
		local enfants = fil:GetChildren()
		if #enfants > 42 then
			local plusVieux: Instance? = nil
			local min = math.huge
			for _, e in enfants do
				if e:IsA("Frame") and e.LayoutOrder < min then
					min = e.LayoutOrder
					plusVieux = e
				end
			end
			if plusVieux then
				plusVieux:Destroy()
			end
		end
		task.defer(function()
			fil.CanvasPosition = Vector2.new(0, math.max(0, fil.AbsoluteCanvasSize.Y - fil.AbsoluteSize.Y))
		end)
		return ligne
	end

	-- la carte d'événement
	local carte = Ui.Boite(racine, UDim2.fromOffset(600, 190), UDim2.new(0.5, -480, 1, -230), C.Fond, 14)
	carte.BackgroundTransparency = 0.08
	carte.Visible = false
	Ui.Contour(carte, C.Violet, 2)

	local hype = 50
	local raid = 0
	local debut = os.clock()
	local fini = false
	local function viewers(): number
		return math.floor(
			d.Base * (0.7 + hype / 100 * 0.8) + raid + math.sin(os.clock() * 1.3) * math.max(1, d.Base * 0.05)
		)
	end
	local connexion = RunService.RenderStepped:Connect(function()
		viewersTexte.Text = `👁 {Interface.FormatNombre(math.max(1, viewers()))}`
		local t = os.clock() - debut
		chrono.Text = string.format("%d:%02d", math.floor(t / 60), math.floor(t % 60))
		barreHype.Size = UDim2.fromScale(math.clamp(hype / 100, 0.02, 1), 1)
		barreHype.BackgroundColor3 = if hype >= 65 then C.Turquoise elseif hype >= 35 then C.Or else C.Rouge
	end)
	-- messages de remplissage
	task.spawn(function()
		while not fini do
			ecrire(Pseudos.Au(), Pseudos.Chat[math.random(1, #Pseudos.Chat)])
			task.wait(math.clamp(2.2 - viewers() / 200, 0.25, 2.2) * (0.6 + math.random() * 0.8))
		end
	end)
	ecrire("Système", "Le live commence ! Dis bonjour 👋", C.Or)

	local choix: { [number]: number } = {}
	local moderes: { [number]: number } = {}

	local function viderCarte()
		for _, e in carte:GetChildren() do
			if not e:IsA("UICorner") and not e:IsA("UIStroke") then
				e:Destroy()
			end
		end
	end

	-- attend un choix parmi les options (ou la fin du temps)
	local function demander(i: number, e: any, duree: number)
		local fin, attendre = Ui.Attendre()
		local n = #e.Options
		local largeur = math.floor((560 - (n - 1) * 10) / n)
		for k, o in e.Options do
			Ui.Bouton(
				carte,
				o.Texte,
				UDim2.fromOffset(largeur, 58),
				UDim2.fromOffset(20 + (k - 1) * (largeur + 10), 100),
				C.Carte,
				14
			).Activated
				:Connect(function()
					fin(k)
				end)
		end
		local fond = Ui.Boite(carte, UDim2.new(1, -40, 0, 6), UDim2.new(0, 20, 1, -18), C.Carte, 3)
		local barre = Ui.Boite(fond, UDim2.fromScale(1, 1), UDim2.new(), C.Or, 3)
		local t0 = os.clock()
		task.spawn(function()
			while os.clock() - t0 < duree do
				barre.Size = UDim2.fromScale(1 - (os.clock() - t0) / duree, 1)
				task.wait()
			end
			fin(0)
		end)
		local k: number = attendre()
		choix[i] = k
		local o = e.Options[k]
		if not o then
			-- pas de réponse : la pire option
			o = e.Options[1]
			for _, x in e.Options do
				if x.Hype < o.Hype then
					o = x
				end
			end
			ecrire("Système", "Tu n'as pas répondu à temps…", C.Doux)
		end
		hype = math.clamp(hype + o.Hype, 0, 100)
		if o.Hype >= 5 then
			ecrire(Pseudos.Au(), "😂😂 trop bien", nil)
			ecrire(Pseudos.Au(), "❤❤❤", nil)
		elseif o.Hype < 0 then
			ecrire(Pseudos.Au(), "bof…", nil)
		end
	end

	for i, e in evenements do
		task.wait(1.6 + math.random() * 1.2)
		viderCarte()
		carte.Visible = true
		if e.Type == "question" then
			ecrire(e.Auteur, e.Texte)
			Ui.Texte(
				carte,
				`❓ <b>{e.Auteur}</b> demande :`,
				UDim2.new(1, -40, 0, 22),
				UDim2.fromOffset(20, 12),
				15,
				C.Doux
			)
			Ui.Texte(carte, `« {e.Texte} »`, UDim2.new(1, -40, 0, 50), UDim2.fromOffset(20, 36), 20, C.Texte, true)
			demander(i, e, 7)
		elseif e.Type == "don" then
			ecrire(e.Auteur, e.Texte, C.Turquoise)
			Ui.Texte(
				carte,
				`💸 Don de <b>{e.Auteur}</b>`,
				UDim2.new(1, -40, 0, 22),
				UDim2.fromOffset(20, 12),
				15,
				C.Turquoise
			)
			Ui.Texte(carte, e.Texte, UDim2.new(1, -40, 0, 50), UDim2.fromOffset(20, 36), 17, C.Texte, true)
			demander(i, e, 7)
		elseif e.Type == "sondage" then
			Ui.Texte(
				carte,
				`📊 Sondage : {e.Texte}`,
				UDim2.new(1, -40, 0, 24),
				UDim2.fromOffset(20, 12),
				18,
				C.Texte,
				true
			)
			local total = 0
			for _, v in e.Votes do
				total += v
			end
			local barres = {}
			for k, nom in e.Propositions do
				local y = 40 + (k - 1) * 22
				Ui.Texte(carte, nom, UDim2.fromOffset(170, 20), UDim2.fromOffset(20, y), 14, C.Texte)
				local fond = Ui.Boite(carte, UDim2.fromOffset(330, 14), UDim2.fromOffset(200, y + 3), C.Carte, 7)
				barres[k] = Ui.Boite(fond, UDim2.fromScale(0, 1), UDim2.new(), C.Violet, 7)
			end
			ecrire("Système", "Le chat vote…", C.Or)
			local t0 = os.clock()
			while os.clock() - t0 < 3 do
				local k = (os.clock() - t0) / 3
				for j, b in barres do
					b.Size = UDim2.fromScale(e.Votes[j] / total * k, 1)
				end
				task.wait()
			end
			for j, b in barres do
				Ui.Texte(
					b.Parent :: Instance,
					`{math.floor(e.Votes[j] / total * 100)} %`,
					UDim2.fromOffset(60, 14),
					UDim2.new(1, 6, 0, 0),
					12,
					C.Doux
				)
			end
			for _, enfant in carte:GetChildren() do
				if enfant:IsA("TextLabel") and enfant.Position.Y.Offset >= 40 then
					enfant.Visible = false
				end
				if enfant:IsA("Frame") and enfant.Position.Y.Offset >= 40 then
					enfant.Visible = false
				end
			end
			demander(i, e, 7)
		elseif e.Type == "raid" then
			raid = e.Viewers or 0
			Interface.Confettis()
			ecrire("RAID", e.Texte, C.Or)
			for _ = 1, 5 do
				ecrire(Pseudos.Au(), "⚡ RAID ⚡")
			end
			Ui.Texte(carte, e.Texte, UDim2.new(1, -40, 0, 70), UDim2.fromOffset(20, 16), 22, C.Or, true)
			demander(i, e, 7)
			if choix[i] ~= 1 then
				-- les raiders repartent peu à peu
				task.spawn(function()
					while raid > 0 and not fini do
						raid = math.floor(raid * 0.8)
						task.wait(0.5)
					end
				end)
			end
		elseif e.Type == "troll" then
			Ui.Texte(
				carte,
				"🚨 Des trolls envahissent le chat !",
				UDim2.new(1, -40, 0, 30),
				UDim2.fromOffset(20, 16),
				20,
				C.Rouge,
				true
			)
			Ui.Texte(
				carte,
				"Clique sur 🔨 à côté de leurs messages pour les bannir avant qu'ils cassent l'ambiance.",
				UDim2.new(1, -40, 0, 50),
				UDim2.fromOffset(20, 52),
				15,
				C.Doux
			)
			local bannis = 0
			for _, msg in e.Trolls do
				local ligne = ecrire(Pseudos.Au(), `<font color="#FF8080">{msg}</font>`, C.Rouge)
				local b = Ui.Bouton(ligne, "🔨", UDim2.fromOffset(32, 24), UDim2.new(1, -34, 0, 0), C.Rouge, 14)
				b.Activated:Connect(function()
					bannis += 1
					hype = math.clamp(hype + 2, 0, 100)
					ligne:Destroy()
				end)
				task.wait(0.6)
			end
			task.wait(5)
			moderes[i] = bannis
			local rates = #e.Trolls - bannis
			hype = math.clamp(hype - rates * 6, 0, 100)
			if rates > 0 then
				ecrire("Système", `{rates} troll(s) ont plombé l'ambiance…`, C.Doux)
			else
				ecrire("Système", "Chat nettoyé ! Merci les modos 🛡", C.Turquoise)
			end
		end
		carte.Visible = false
	end
	task.wait(1)
	fini = true
	connexion:Disconnect()
	viderCarte()
	carte.Visible = true
	Ui.Texte(
		carte,
		"🔴 Fin du live ! Merci à tous ❤",
		UDim2.new(1, -40, 0, 60),
		UDim2.fromOffset(20, 60),
		24,
		C.Texte,
		true
	)
	task.wait(2)
	racine:Destroy()
	Cinematique.Fin()
	return { Choix = choix, Moderes = moderes }
end

return Direct
