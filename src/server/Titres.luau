--!strict
-- Le titre du créateur au-dessus de sa tête, et la promotion quand il en change.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Grades = require(ReplicatedStorage.Shared.Grades)
local Robux = require(script.Parent.Robux)
local Anims = require(ReplicatedStorage.Shared.Anims)

local RGB = Color3.fromRGB

local Titres = {}

local Promotion: RemoteEvent

local function billboard(tete: BasePart): BillboardGui
	local bb = tete:FindFirstChild("TitreCreateur") :: BillboardGui?
	if bb then
		return bb
	end
	local b = Instance.new("BillboardGui")
	b.Name = "TitreCreateur"
	b.Size = UDim2.fromOffset(300, 74)
	b.StudsOffset = Vector3.new(0, 2.7, 0)
	b.MaxDistance = 90
	b.LightInfluence = 0
	b.ResetOnSpawn = false
	b.Parent = tete

	local function label(nom: string, taille: number, y: number, h: number): TextLabel
		local t = Instance.new("TextLabel")
		t.Name = nom
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, 0, 0, h)
		t.Position = UDim2.fromOffset(0, y)
		t.TextSize = taille
		t.Font = Enum.Font.GothamBlack
		t.TextColor3 = RGB(255, 255, 255)
		t.TextStrokeTransparency = 0.45
		t.RichText = true
		t.Parent = b
		return t
	end
	local titre = label("Titre", 24, 0, 30)
	local degrade = Instance.new("UIGradient")
	degrade.Name = "Degrade"
	degrade.Rotation = 90
	degrade.Parent = titre
	local nom = label("Nom", 17, 30, 22)
	nom.Font = Enum.Font.GothamBold
	local degradeNom = Instance.new("UIGradient")
	degradeNom.Name = "Degrade"
	degradeNom.Enabled = false
	degradeNom.Parent = nom
	local abo = label("Abonnes", 14, 52, 18)
	abo.Font = Enum.Font.GothamMedium
	abo.TextColor3 = RGB(220, 216, 240)
	return b
end

local ARC = ColorSequence.new({
	ColorSequenceKeypoint.new(0, RGB(255, 70, 90)),
	ColorSequenceKeypoint.new(0.2, RGB(255, 180, 60)),
	ColorSequenceKeypoint.new(0.4, RGB(255, 240, 90)),
	ColorSequenceKeypoint.new(0.6, RGB(80, 230, 140)),
	ColorSequenceKeypoint.new(0.8, RGB(80, 170, 255)),
	ColorSequenceKeypoint.new(1, RGB(190, 100, 255)),
})

-- Aura (étincelles) et traînée néon, achetées dans la boutique
local function effets(perso: Model, p: any, palier: Grades.Palier)
	local racine = perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not racine then
		return
	end
	local vip = Robux.NiveauVip(p)
	local veutAura = Robux.APass(p, "aura") or vip >= 3
	local aura = racine:FindFirstChild("AuraStar") :: ParticleEmitter?
	if veutAura and not aura then
		local e = Instance.new("ParticleEmitter")
		e.Name = "AuraStar"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Rate = 14
		e.Lifetime = NumberRange.new(1, 1.6)
		e.Speed = NumberRange.new(0.6, 1.4)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new(0.1, 1)
		e.LightEmission = 1
		e.Acceleration = Vector3.new(0, 1.5, 0)
		e.Parent = racine
		aura = e
	elseif not veutAura and aura then
		aura:Destroy()
		aura = nil
	end
	if aura then
		aura.Color = if vip >= 3
			then ColorSequence.new(RGB(255, 60, 80), RGB(255, 200, 80))
			else ColorSequence.new(RGB(255, 225, 130))
	end
	local trainee = racine:FindFirstChild("TraineeNeon") :: Trail?
	if Robux.APass(p, "trainee") and not trainee then
		local a0 = Instance.new("Attachment")
		a0.Name = "TraineeHaut"
		a0.Position = Vector3.new(0, 0.9, 0.3)
		a0.Parent = racine
		local a1 = Instance.new("Attachment")
		a1.Name = "TraineeBas"
		a1.Position = Vector3.new(0, -1.6, 0.3)
		a1.Parent = racine
		local t = Instance.new("Trail")
		t.Name = "TraineeNeon"
		t.Attachment0 = a0
		t.Attachment1 = a1
		t.Lifetime = 0.45
		t.LightEmission = 1
		t.Transparency = NumberSequence.new(0.2, 1)
		t.MinLength = 0.2
		t.Parent = racine
		trainee = t
	end
	if trainee then
		trainee.Color = ColorSequence.new(palier.Couleur, palier.Couleur2)
	end
end

function Titres.Afficher(joueur: Player, p: any)
	local perso = joueur.Character
	local tete = perso and perso:FindFirstChild("Head") :: BasePart?
	if not perso or not tete then
		return
	end
	local h = perso:FindFirstChildOfClass("Humanoid")
	if h then
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local grade = Grades.Pour(p.Abonnes)
	local palier = Grades.Palier(grade)
	local vip = Robux.NiveauVip(p)
	local bb = billboard(tete)
	local titre = bb:FindFirstChild("Titre") :: TextLabel
	titre.Text = `{palier.Icone} {string.upper(grade.Nom)}`
	local degrade = titre:FindFirstChild("Degrade") :: UIGradient
	degrade.Color = ColorSequence.new(palier.Couleur, palier.Couleur2:Lerp(palier.Couleur, 0.35))
	local nom = bb:FindFirstChild("Nom") :: TextLabel
	local degradeNom = nom:FindFirstChild("Degrade") :: UIGradient
	local prefixe = if vip >= 3 then "🔥 " elseif vip == 2 then "💜 VIP+ " elseif vip == 1 then "👑 " else ""
	nom.Text = prefixe .. joueur.DisplayName
	nom.TextColor3 = Color3.new(1, 1, 1)
	degradeNom.Enabled = true
	if Robux.APass(p, "nom_arc") then
		degradeNom.Color = ARC
		bb:SetAttribute("Anime", "arc")
	elseif vip >= 3 then
		degradeNom.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, RGB(255, 40, 60)),
			ColorSequenceKeypoint.new(0.5, RGB(255, 170, 170)),
			ColorSequenceKeypoint.new(1, RGB(255, 40, 60)),
		})
		bb:SetAttribute("Anime", "elyx")
	elseif vip == 2 then
		degradeNom.Color = ColorSequence.new(RGB(210, 170, 255), RGB(150, 90, 255))
		bb:SetAttribute("Anime", nil)
	elseif vip == 1 then
		degradeNom.Color = ColorSequence.new(RGB(255, 230, 130), RGB(255, 190, 50))
		bb:SetAttribute("Anime", nil)
	else
		degradeNom.Enabled = false
		bb:SetAttribute("Anime", nil)
	end
	local abo = bb:FindFirstChild("Abonnes") :: TextLabel
	abo.Text = `{Grades.Court(p.Abonnes)} abonnés`
	effets(perso, p, palier)
end

local partieDe: (Player) -> any

function Titres.Style(joueur: Player)
	local p = partieDe and partieDe(joueur)
	if p then
		Titres.Afficher(joueur, p)
	end
end

-- À chaque envoi d'état : met le titre à jour et lance la promotion si on vient d'en changer.
-- Pendant une cinématique (occupe), on attend la prochaine fois.
function Titres.Verifier(joueur: Player, p: any, occupe: boolean)
	local grade = Grades.Pour(p.Abonnes)
	if p.Grade == 0 then
		p.Grade = grade.Numero -- ancienne sauvegarde ou nouvelle partie : pas de promotion
	end
	if grade.Numero > p.Grade and not occupe then
		local ancien = p.Grade
		p.Grade = grade.Numero
		Promotion:FireClient(joueur, grade.Numero, ancien)
	end
	Titres.Afficher(joueur, p)
end

-- ---------------------------------------------------------------- les passants reconnaissent les VIP
-- Toutes les 2 s, les passants proches d'un VIP (ou d'une vraie star) peuvent le saluer :
-- petit signe de la main et une bulle au-dessus de la tête. Plus le VIP est haut, plus ça arrive.

local PHRASES = {
	[1] = {
		"😍 C'est {nom} !",
		"👑 Le VIP !",
		"Je regarde toutes tes vidéos !",
		"Une photo stp ?",
		"Wesh {nom} 👋",
	},
	[2] = {
		"OMG {nom} !!",
		"💜 Je t'adore !",
		"Tu peux signer mon tel ?",
		"C'est vraiment toi ?!",
		"Ma sœur est fan !",
	},
	[3] = {
		"🔥 LA LÉGENDE {nom} !",
		"JE TREMBLE 😭",
		"Le roi de Creator Life 👑",
		"Respect total 🙌",
		"Je savais que je te croiserais !",
	},
	star = { "Hé, c'est {nom} ?", "Je te connais, toi !", "Tes vidéos sont trop bien 👍" },
}

local reconnus: { [Model]: number } = {}

local function bulle(m: Model, texte: string, couleur: Color3)
	local tete = m:FindFirstChild("Head") :: BasePart?
	if not tete or tete:FindFirstChild("BulleFan") then
		return
	end
	local b = Instance.new("BillboardGui")
	b.Name = "BulleFan"
	b.Size = UDim2.fromOffset(220, 44)
	b.StudsOffset = Vector3.new(0, 2.6, 0)
	b.MaxDistance = 60
	b.LightInfluence = 0
	local f = Instance.new("TextLabel")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	f.TextColor3 = couleur
	f.Font = Enum.Font.GothamBold
	f.TextScaled = true
	f.Text = texte
	f.Parent = b
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0, 14)
	coin.Parent = f
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = f
	b.Parent = tete
	task.delay(3.5, function()
		b:Destroy()
	end)
end

local function reactions()
	while true do
		task.wait(2)
		local dossier = workspace:FindFirstChild("Personnages", true)
		if not dossier then
			continue
		end
		for _, joueur in Players:GetPlayers() do
			local p = partieDe and partieDe(joueur)
			local perso = joueur.Character
			local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not p or not racine then
				continue
			end
			local vip = Robux.NiveauVip(p)
			local star = Grades.Pour(p.Abonnes).Numero >= 9
			if vip == 0 and not star then
				continue
			end
			local chance = if vip == 3 then 0.6 elseif vip == 2 then 0.45 elseif vip == 1 then 0.32 else 0.15
			local phrases = if vip > 0 then PHRASES[vip] else PHRASES.star
			local couleur = if vip == 3
				then RGB(220, 30, 50)
				elseif vip == 2 then RGB(140, 60, 230)
				elseif vip == 1 then RGB(200, 140, 10)
				else RGB(40, 40, 60)
			local reagi = 0
			for _, m in dossier:GetChildren() do
				if reagi >= 2 or not m:IsA("Model") then
					continue
				end
				local r = m:FindFirstChild("HumanoidRootPart") :: BasePart?
				if not r or (r.Position - racine.Position).Magnitude > 16 then
					continue
				end
				if os.clock() - (reconnus[m] or -1e9) < 45 or math.random() > chance then
					continue
				end
				reconnus[m] = os.clock()
				reagi += 1
				local h = m:FindFirstChildOfClass("Humanoid")
				if h then
					local piste = Anims.Jouer(h, if math.random() < 0.7 then "wave" else "cheer", false)
					if piste then
						piste.Priority = Enum.AnimationPriority.Action
					end
				end
				local texte = string.gsub(phrases[math.random(1, #phrases)], "{nom}", joueur.DisplayName)
				bulle(m, texte, couleur)
			end
		end
		-- oublie les passants disparus
		for m in reconnus do
			if not m.Parent then
				reconnus[m] = nil
			end
		end
	end
end

function Titres.Initialiser(partie: (Player) -> any)
	partieDe = partie
	Promotion = Instance.new("RemoteEvent")
	Promotion.Name = "Promotion"
	Promotion.Parent = ReplicatedStorage:WaitForChild("Remotes")
	local function suivre(joueur: Player)
		joueur.CharacterAdded:Connect(function(perso)
			perso:WaitForChild("Head", 10)
			local p = partie(joueur)
			if p then
				Titres.Afficher(joueur, p)
			end
		end)
	end
	Players.PlayerAdded:Connect(suivre)
	for _, j in Players:GetPlayers() do
		suivre(j)
	end
	task.spawn(reactions)
end

return Titres
