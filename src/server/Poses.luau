--!strict
-- Poses des personnages (avatars R15), faites par le code en tournant les articulations :
--   - pendant une action (pirater, casser, ramasser, relever, crocheter, menacer...)
--   - en portant un sac lourd ou un garde assommé
--   - pour les emotes d'équipe (touches 1 à 4)
-- Visible par tout le monde, car c'est le serveur qui bouge les articulations.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local Reseau = require(script.Parent.Reseau)

-- Angles en degrés : bras (rotation avant), bras gauche, buste (négatif = penché en avant),
-- et amplitude / vitesse d'un mouvement de va-et-vient.
type Pose = {
	BrasD: number,
	BrasG: number,
	Buste: number,
	Amplitude: number,
	Rythme: number,
	Alterne: boolean,
}

local POSES: { [string]: Pose } = {
	Pirater = { BrasD = 70, BrasG = 70, Buste = -10, Amplitude = 8, Rythme = 14, Alterne = true },
	Casser = { BrasD = 100, BrasG = 30, Buste = -10, Amplitude = 25, Rythme = 9, Alterne = false },
	Crocheter = { BrasD = 75, BrasG = 60, Buste = -15, Amplitude = 6, Rythme = 10, Alterne = true },
	Ramasser = { BrasD = 45, BrasG = 45, Buste = -40, Amplitude = 0, Rythme = 0, Alterne = false },
	Relever = { BrasD = 60, BrasG = 60, Buste = -45, Amplitude = 6, Rythme = 6, Alterne = false },
	Menacer = { BrasD = 90, BrasG = 15, Buste = 0, Amplitude = 0, Rythme = 0, Alterne = false },
	Frapper = { BrasD = 150, BrasG = 20, Buste = -5, Amplitude = 30, Rythme = 6, Alterne = false },
	Poser = { BrasD = 50, BrasG = 50, Buste = -35, Amplitude = 5, Rythme = 8, Alterne = true },
	-- États portés
	SacLourd = { BrasD = -15, BrasG = -15, Buste = -15, Amplitude = 0, Rythme = 0, Alterne = false },
	PorteCorps = { BrasD = 160, BrasG = 160, Buste = -20, Amplitude = 0, Rythme = 0, Alterne = false },
	-- Emotes d'équipe
	ParIci = { BrasD = 90, BrasG = 0, Buste = 0, Amplitude = 0, Rythme = 0, Alterne = false },
	Stop = { BrasD = 175, BrasG = 0, Buste = 0, Amplitude = 0, Rythme = 0, Alterne = false },
	Bravo = { BrasD = 165, BrasG = 165, Buste = 5, Amplitude = 15, Rythme = 10, Alterne = true },
	Danger = { BrasD = 120, BrasG = 120, Buste = 0, Amplitude = 20, Rythme = 12, Alterne = true },
}

local EMOTES: { [string]: { Pose: string, Texte: string, Couleur: Color3 } } = {
	ParIci = { Pose = "ParIci", Texte = "Par ici !", Couleur = Color3.fromRGB(120, 220, 255) },
	Stop = { Pose = "Stop", Texte = "Attends !", Couleur = Color3.fromRGB(255, 220, 90) },
	Danger = { Pose = "Danger", Texte = "Garde !", Couleur = Color3.fromRGB(255, 90, 90) },
	Bravo = { Pose = "Bravo", Texte = "Bien joué !", Couleur = Color3.fromRGB(120, 255, 140) },
}

type Articulations = {
	EpauleD: Motor6D,
	EpauleG: Motor6D,
	Taille: Motor6D?,
	C0EpauleD: CFrame,
	C0EpauleG: CFrame,
	C0Taille: CFrame?,
}

type Etat = {
	Articulations: Articulations?,
	Action: string?,
	Emote: string?,
	FinEmote: number,
	Bulle: BillboardGui?,
	Poids: number, -- 0 à 1, pour adoucir les transitions
	PoseActuelle: string?,
	DerniereEmote: number,
}

local Poses = {}

local etats: { [Player]: Etat } = {}
local temps = 0

local function trouverArticulations(perso: Model): Articulations?
	local brasD = perso:FindFirstChild("RightUpperArm")
	local brasG = perso:FindFirstChild("LeftUpperArm")
	local buste = perso:FindFirstChild("UpperTorso")
	local epauleD = brasD and brasD:FindFirstChild("RightShoulder")
	local epauleG = brasG and brasG:FindFirstChild("LeftShoulder")
	local taille = buste and buste:FindFirstChild("Waist")
	if not (epauleD and epauleD:IsA("Motor6D") and epauleG and epauleG:IsA("Motor6D")) then
		return nil -- avatar R6 : pas de poses pour l'instant
	end
	local t = if taille and taille:IsA("Motor6D") then taille else nil
	return {
		EpauleD = epauleD,
		EpauleG = epauleG,
		Taille = t,
		C0EpauleD = epauleD.C0,
		C0EpauleG = epauleG.C0,
		C0Taille = if t then t.C0 else nil,
	}
end

local function etatDe(joueur: Player): Etat
	local e = etats[joueur]
	if not e then
		e = {
			Articulations = nil,
			Action = nil,
			Emote = nil,
			FinEmote = 0,
			Bulle = nil,
			Poids = 0,
			PoseActuelle = nil,
			DerniereEmote = -10,
		}
		etats[joueur] = e
	end
	return e
end

local function articulations(joueur: Player): Articulations?
	local e = etatDe(joueur)
	local a = e.Articulations
	if a and a.EpauleD.Parent and a.EpauleD:IsDescendantOf(game) then
		return a
	end
	local perso = joueur.Character
	e.Articulations = if perso then trouverArticulations(perso) else nil
	return e.Articulations
end

local function poseVoulue(joueur: Player, e: Etat): string?
	if e.Action then
		return e.Action
	end
	if e.Emote and temps < e.FinEmote then
		return e.Emote
	end
	if joueur:GetAttribute("PorteCorps") then
		return "PorteCorps"
	end
	local sac = joueur:GetAttribute("Sac")
	if typeof(sac) == "number" and sac > 0 then
		return "SacLourd"
	end
	return nil
end

local function appliquer(a: Articulations, pose: Pose?, poids: number)
	if not pose or poids <= 0 then
		a.EpauleD.C0 = a.C0EpauleD
		a.EpauleG.C0 = a.C0EpauleG
		if a.Taille and a.C0Taille then
			a.Taille.C0 = a.C0Taille
		end
		return
	end
	local oscillation = math.sin(temps * pose.Rythme) * pose.Amplitude
	local d = math.rad((pose.BrasD + oscillation) * poids)
	local g = math.rad((pose.BrasG + (if pose.Alterne then -oscillation else oscillation)) * poids)
	a.EpauleD.C0 = a.C0EpauleD * CFrame.Angles(d, 0, 0)
	a.EpauleG.C0 = a.C0EpauleG * CFrame.Angles(g, 0, 0)
	if a.Taille and a.C0Taille then
		a.Taille.C0 = a.C0Taille * CFrame.Angles(math.rad(pose.Buste * poids), 0, 0)
	end
end

local function bulle(joueur: Player, texte: string, couleur: Color3)
	local e = etatDe(joueur)
	if e.Bulle then
		e.Bulle:Destroy()
	end
	local perso = joueur.Character
	local tete = perso and perso:FindFirstChild("Head")
	if not tete then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "BulleEmote"
	gui.Size = UDim2.fromOffset(160, 44)
	gui.StudsOffset = Vector3.new(0, 3.2, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 150
	local fond = Instance.new("TextLabel")
	fond.Size = UDim2.fromScale(1, 1)
	fond.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	fond.BackgroundTransparency = 0.2
	fond.TextColor3 = couleur
	fond.Font = Enum.Font.GothamBlack
	fond.TextScaled = true
	fond.Text = texte
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0, 12)
	coin.Parent = fond
	fond.Parent = gui
	gui.Parent = tete
	e.Bulle = gui
	task.delay(2.5, function()
		if e.Bulle == gui then
			gui:Destroy()
			e.Bulle = nil
		end
	end)
end

function Poses.demarrer()
	-- Poses pendant les actions (on maintient E)
	ProximityPromptService.PromptButtonHoldBegan:Connect(function(invite, joueur)
		local pose = invite:GetAttribute("Pose")
		if typeof(pose) == "string" and POSES[pose] then
			etatDe(joueur).Action = pose
		end
	end)
	local function fin(_invite: ProximityPrompt, joueur: Player)
		etatDe(joueur).Action = nil
	end
	ProximityPromptService.PromptButtonHoldEnded:Connect(fin)
	ProximityPromptService.PromptTriggered:Connect(fin)

	-- Emotes d'équipe
	Reseau.Emote.OnServerEvent:Connect(function(joueur, nom)
		if typeof(nom) ~= "string" then
			return
		end
		local emote = EMOTES[nom]
		local e = etatDe(joueur)
		if not emote or temps - e.DerniereEmote < 1 then
			return
		end
		e.DerniereEmote = temps
		e.Emote = emote.Pose
		e.FinEmote = temps + 2
		bulle(joueur, emote.Texte, emote.Couleur)
	end)

	RunService.Heartbeat:Connect(function(dt)
		temps += dt
		for _, joueur in Players:GetPlayers() do
			local e = etatDe(joueur)
			local voulue = poseVoulue(joueur, e)
			if voulue == nil and e.Poids <= 0 and e.PoseActuelle == nil then
				continue -- rien à faire : on laisse l'animation normale
			end
			local a = articulations(joueur)
			if not a then
				continue
			end
			-- Transition douce entre les poses
			if voulue ~= e.PoseActuelle then
				e.Poids = math.max(0, e.Poids - dt * 6)
				if e.Poids <= 0 then
					e.PoseActuelle = voulue
				end
			else
				e.Poids = math.min(1, e.Poids + dt * 6)
			end
			local nomPose = e.PoseActuelle
			appliquer(a, if nomPose then POSES[nomPose] else nil, e.Poids)
		end
	end)

	Players.PlayerRemoving:Connect(function(joueur)
		etats[joueur] = nil
	end)
end

-- Nouveau personnage : on oublie les anciennes articulations.
function Poses.reinitialiser(joueur: Player)
	local e = etatDe(joueur)
	e.Articulations = nil
	e.Action = nil
	e.PoseActuelle = nil
	e.Poids = 0
end

return Poses
