--!strict
-- Le butin : vitrines, coffre, sacs portés sur le dos, van de fuite.
-- Un sac ralentit (-30 %, -15 % pour le voleur) et empêche de sauter.
-- On peut lâcher son sac (touche G) pour le passer à un coéquipier.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Roles = require(ReplicatedStorage.Shared.Roles)
local Alarme = require(script.Parent.Alarme)
local Reseau = require(script.Parent.Reseau)
local Sons = require(script.Parent.Sons)
local Vitesse = require(script.Parent.Vitesse)

type Sac = { Valeur: number, Partie: BasePart, Mort: RBXScriptConnection? }

export type Reglages = {
	Modele: Model,
	Vitrines: { Model },
	PorteCoffre: BasePart,
	Clavier: BasePart,
	PilesOr: { BasePart },
	Van: BasePart,
	QuandDepot: () -> (),
	ZoneFuite: BasePart,
	Code: string,
	Participants: () -> { Player },
	AUnChauffeur: boolean,
	QuandFuite: (declencheur: Player) -> (),
}

local Butin = {}

local reglages: Reglages? = nil
local sacs: { [Player]: Sac } = {}
local securise = 0
local coffreOuvert = false
local chargePosee = false
local connexions: { RBXScriptConnection } = {}
local possible = 0

local function format(n: number): string
	local s = tostring(math.floor(n))
	local res = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (res:gsub("^ ", "")) .. " $"
end
Butin.format = format

local function invite(parent: Instance, action: string, objet: string, duree: number): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = objet
	p.HoldDuration = duree
	p.MaxActivationDistance = 9
	p.RequiresLineOfSight = false
	p.Parent = parent
	return p
end

local function humanoide(joueur: Player): Humanoid?
	local perso = joueur.Character
	return if perso then perso:FindFirstChildOfClass("Humanoid") else nil
end

local function appliquerVitesse(joueur: Player)
	Vitesse.appliquer(joueur)
end

function Butin.porteUnSac(joueur: Player): boolean
	return sacs[joueur] ~= nil
end

local function retirerSac(joueur: Player): number
	local sac = sacs[joueur]
	if not sac then
		return 0
	end
	sacs[joueur] = nil
	if sac.Mort then
		sac.Mort:Disconnect()
	end
	sac.Partie:Destroy()
	joueur:SetAttribute("Sac", 0)
	appliquerVitesse(joueur)
	return sac.Valeur
end

local poserAuSol: (position: Vector3, valeur: number) -> ()

local function donnerSac(joueur: Player, valeur: number): boolean
	if sacs[joueur] then
		Reseau.notifier(joueur, "Tu portes déjà un sac. Dépose-le au van ou lâche-le (G).")
		return false
	end
	if joueur:GetAttribute("PorteCorps") or joueur:GetAttribute("ATerre") or joueur:GetAttribute("Arrete") then
		return false
	end
	local perso = joueur.Character
	local torse = perso and (perso:FindFirstChild("UpperTorso") or perso:FindFirstChild("Torso"))
	local h = humanoide(joueur)
	if not perso or not torse or not torse:IsA("BasePart") or not h then
		return false
	end

	local partie = Instance.new("Part")
	partie.Name = "SacDeButin"
	partie.Size = Vector3.new(2, 2.2, 1.2)
	partie.Color = Color3.fromRGB(70, 60, 50)
	partie.Material = Enum.Material.Fabric
	partie.CanCollide = false
	partie.CanQuery = false
	partie.Massless = true
	partie.CFrame = torse.CFrame * CFrame.new(0, 0, 1.2)
	local dollar = Instance.new("SurfaceGui")
	dollar.Face = Enum.NormalId.Back
	dollar.Parent = partie
	local signe = Instance.new("TextLabel")
	signe.Size = UDim2.fromScale(1, 1)
	signe.BackgroundTransparency = 1
	signe.Text = "$"
	signe.TextScaled = true
	signe.Font = Enum.Font.GothamBlack
	signe.TextColor3 = Color3.fromRGB(255, 220, 90)
	signe.Parent = dollar
	local soudure = Instance.new("WeldConstraint")
	soudure.Part0 = torse
	soudure.Part1 = partie
	soudure.Parent = partie
	partie.Parent = perso

	local sac: Sac = { Valeur = valeur, Partie = partie }
	-- Si le porteur tombe, le sac reste par terre
	sac.Mort = h.Died:Connect(function()
		local pos = partie.Position
		local v = retirerSac(joueur)
		if v > 0 then
			poserAuSol(pos, v)
		end
	end)
	sacs[joueur] = sac
	joueur:SetAttribute("Sac", valeur)
	appliquerVitesse(joueur)
	return true
end

poserAuSol = function(position: Vector3, valeur: number)
	local r = reglages
	if not r then
		return
	end
	local sac = Instance.new("Part")
	sac.Name = "SacAuSol"
	sac.Anchored = true
	sac.CanCollide = false
	sac.Size = Vector3.new(2, 1.6, 1.4)
	sac.Color = Color3.fromRGB(70, 60, 50)
	sac.Material = Enum.Material.Fabric
	local sol = Workspace:Raycast(position, Vector3.new(0, -20, 0))
	local y = if sol then sol.Position.Y + 0.8 else position.Y
	sac.CFrame = CFrame.new(position.X, y, position.Z)
	sac:AddTag("Butin")
	sac.Parent = r.Modele
	local p = invite(sac, "Ramasser le sac", format(valeur), 0.3)
	p:SetAttribute("Pose", "Ramasser")
	p.Triggered:Connect(function(joueur)
		if sac.Parent and donnerSac(joueur, valeur) then
			sac:Destroy()
		end
	end)
end

-- Le verre vole en éclats
local function briserVerre(verre: BasePart)
	local r = reglages
	Sons.jouer("Verre", verre.Position)
	for _ = 1, 14 do
		local eclat = Instance.new("Part")
		eclat.Name = "Eclat"
		eclat.Size = Vector3.new(math.random(2, 6) / 10, 0.05, math.random(2, 6) / 10)
		eclat.Color = verre.Color
		eclat.Material = Enum.Material.Glass
		eclat.Transparency = 0.3
		eclat.CanQuery = false
		eclat.CanTouch = false
		eclat.CFrame = verre.CFrame
			* CFrame.new(
				(math.random() - 0.5) * verre.Size.X,
				(math.random() - 0.5) * verre.Size.Y,
				(math.random() - 0.5) * verre.Size.Z
			)
			* CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		eclat.AssemblyLinearVelocity =
			Vector3.new((math.random() - 0.5) * 18, math.random() * 10 + 4, (math.random() - 0.5) * 18)
		eclat.Parent = if r then r.Modele else Workspace
		Debris:AddItem(eclat, 6)
	end
end

local function ouvrirCoffre(message: string)
	local r = reglages
	if not r or coffreOuvert then
		return
	end
	coffreOuvert = true
	Reseau.notifierTous(message, Color3.fromRGB(120, 255, 140))
	for _, d in r.PorteCoffre:GetChildren() do
		if d:IsA("ProximityPrompt") then
			d:Destroy()
		end
	end
	for _, d in r.Clavier:GetChildren() do
		if d:IsA("ProximityPrompt") then
			d:Destroy()
		end
	end
	r.Clavier.Color = Color3.fromRGB(80, 255, 120)
	if r.PorteCoffre.Parent then
		-- La porte glisse dans le mur
		TweenService:Create(
			r.PorteCoffre,
			TweenInfo.new(2, Enum.EasingStyle.Quad),
			{ CFrame = r.PorteCoffre.CFrame * CFrame.new(-6.5, 0, 0) }
		):Play()
	end
	for _, pile in r.PilesOr do
		local p = pile:FindFirstChildOfClass("ProximityPrompt")
		if p then
			p.Enabled = true
		end
	end
end

function Butin.demarrer(r: Reglages)
	Butin.arreter()
	reglages = r
	securise = 0
	coffreOuvert = false
	chargePosee = false
	possible = #r.Vitrines * Config.ValeurBijoux + #r.PilesOr * Config.ValeurOr
	Reseau.definir("Butin", 0)

	-- Vitrines
	for _, vitrine in r.Vitrines do
		local socle = vitrine.PrimaryPart :: BasePart
		vitrine:AddTag("Butin")
		local p = invite(socle, "Casser la vitrine", format(Config.ValeurBijoux), 2)
		p:SetAttribute("Pose", "Casser")
		p:SetAttribute("RapideRole", "Voleur")
		p:SetAttribute("Facteur", 0.5)
		p.Triggered:Connect(function(joueur)
			if Butin.porteUnSac(joueur) then
				Reseau.notifier(joueur, "Tu portes déjà un sac. Dépose-le au van ou lâche-le (G).")
				return
			end
			if not donnerSac(joueur, Config.ValeurBijoux) then
				return
			end
			p:Destroy()
			vitrine:RemoveTag("Butin")
			for _, d in vitrine:GetChildren() do
				if d.Name == "Verre" and d:IsA("BasePart") then
					briserVerre(d)
				end
				if d.Name == "Verre" or d.Name == "Bijou" then
					d:Destroy()
				end
			end
			Alarme.ajouter(Config.Alarme.BruitVitrine, "bruit de verre brisé")
		end)
	end

	-- Clavier du coffre : réservé au voleur
	local pClavier = invite(r.Clavier, "Entrer le code", "Coffre", 0)
	pClavier:SetAttribute("RoleRequis", "Voleur")
	pClavier.Triggered:Connect(function(joueur)
		if Roles.aLeRole(joueur, "Voleur") then
			Reseau.OuvrirClavier:FireClient(joueur)
		end
	end)

	-- Charge explosive : réservée à l'artificier
	local pCharge = invite(r.PorteCoffre, "Poser une charge", "Porte du coffre", 3)
	pCharge:SetAttribute("RoleRequis", "Artificier")
	pCharge:SetAttribute("Pose", "Poser")
	pCharge.Triggered:Connect(function(joueur)
		if not Roles.aLeRole(joueur, "Artificier") or chargePosee or coffreOuvert then
			return
		end
		chargePosee = true
		pCharge:Destroy()
		local charge = Instance.new("Part")
		charge.Name = "Charge"
		charge.Anchored = true
		charge.CanCollide = false
		charge.Size = Vector3.new(1.2, 1.2, 0.6)
		charge.Color = Color3.fromRGB(255, 50, 50)
		charge.Material = Enum.Material.Neon
		charge.CFrame = r.PorteCoffre.CFrame * CFrame.new(0, 0, -1.1)
		charge.Parent = r.Modele
		Reseau.notifierTous(
			`Charge posée sur le coffre ! Explosion dans {Config.DelaiCharge} s. Éloignez-vous !`,
			Color3.fromRGB(255, 140, 40)
		)
		task.delay(Config.DelaiCharge, function()
			if reglages ~= r or not charge.Parent then
				return
			end
			local explosion = Instance.new("Explosion")
			explosion.Position = charge.Position
			explosion.BlastRadius = 8
			explosion.BlastPressure = 0
			explosion.DestroyJointRadiusPercent = 0
			explosion.Parent = Workspace
			Sons.jouer("Explosion", charge.Position, 2)
			-- Fumée et étincelles qui restent devant le coffre
			local fumee = Instance.new("Part")
			fumee.Name = "FumeeCoffre"
			fumee.Anchored = true
			fumee.CanCollide = false
			fumee.CanQuery = false
			fumee.Transparency = 1
			fumee.Size = Vector3.new(6, 1, 2)
			fumee.CFrame = r.PorteCoffre.CFrame * CFrame.new(0, -3, -2)
			fumee.Parent = r.Modele
			local s = Instance.new("Smoke")
			s.Color = Color3.fromRGB(70, 70, 70)
			s.Opacity = 0.35
			s.RiseVelocity = 3
			s.Size = 6
			s.Parent = fumee
			local etincelles = Instance.new("Sparkles")
			etincelles.SparkleColor = Color3.fromRGB(255, 170, 60)
			etincelles.Parent = fumee
			task.delay(4, function()
				etincelles.Enabled = false
			end)
			task.delay(20, function()
				s.Enabled = false
			end)
			charge:Destroy()
			r.PorteCoffre:Destroy()
			ouvrirCoffre("BOUM ! Le coffre est ouvert.")
			Alarme.declencher("explosion au coffre")
		end)
	end)

	-- Or du coffre (actif une fois le coffre ouvert)
	for _, pile in r.PilesOr do
		pile:AddTag("Butin")
		local p = invite(pile, "Prendre l'or", format(Config.ValeurOr), 1.5)
		p:SetAttribute("Pose", "Ramasser")
		p.Enabled = false
		p:SetAttribute("RapideRole", "Voleur")
		p:SetAttribute("Facteur", 0.5)
		p.Triggered:Connect(function(joueur)
			if coffreOuvert and donnerSac(joueur, Config.ValeurOr) then
				pile:Destroy()
			end
		end)
	end

	-- Van : déposer les sacs, puis partir
	local pDepot = invite(r.Van, "Déposer le sac", "Van", 0.5)
	pDepot:SetAttribute("Pose", "Ramasser")
	pDepot.Triggered:Connect(function(joueur)
		local valeur = retirerSac(joueur)
		if valeur > 0 then
			securise += valeur
			Reseau.definir("Butin", securise)
			r.QuandDepot()
			Reseau.notifierTous(
				`{joueur.DisplayName} a mis {format(valeur)} dans le van (total : {format(securise)})`,
				Color3.fromRGB(120, 255, 140)
			)
		else
			Reseau.notifier(joueur, "Tu n'as pas de sac à déposer.")
		end
	end)

	local pDepart = invite(r.Van, "Partir !", "Van de fuite", 1)
	pDepart.KeyboardKeyCode = Enum.KeyCode.R
	pDepart.GamepadKeyCode = Enum.KeyCode.ButtonY
	pDepart.UIOffset = Vector2.new(0, 80)
	if r.AUnChauffeur then
		pDepart:SetAttribute("RoleRequis", "Chauffeur")
	end
	pDepart.Triggered:Connect(function(joueur)
		if r.AUnChauffeur and not Roles.aLeRole(joueur, "Chauffeur") then
			return
		end
		if securise <= 0 then
			Reseau.notifier(joueur, "Le van est vide : déposez au moins un sac avant de partir.")
			return
		end
		local centre = r.ZoneFuite.Position
		local rayon = r.ZoneFuite.Size.Y / 2 + 2
		local absents = {}
		for _, j in r.Participants() do
			if j:GetAttribute("Arrete") then
				continue -- on ne peut plus rien pour lui
			end
			local perso = j.Character
			local racine = perso and perso:FindFirstChild("HumanoidRootPart")
			local ok = racine
				and racine:IsA("BasePart")
				and Vector3.new(racine.Position.X - centre.X, 0, racine.Position.Z - centre.Z).Magnitude <= rayon
			if not ok then
				table.insert(absents, j.DisplayName)
			end
		end
		if #absents > 0 then
			Reseau.notifierTous(`On n'abandonne personne ! Il manque : {table.concat(absents, ", ")}`)
			return
		end
		r.QuandFuite(joueur)
	end)

	-- Lâcher son sac (touche G côté joueur)
	table.insert(connexions, Reseau.LacherSac.OnServerEvent:Connect(Butin.lacherSac))

	-- Code du coffre tapé par le voleur
	local derniereTentative: { [Player]: number } = {}
	table.insert(
		connexions,
		Reseau.EntrerCode.OnServerEvent:Connect(function(joueur, code)
			if reglages ~= r or coffreOuvert or typeof(code) ~= "string" then
				return
			end
			if not Roles.aLeRole(joueur, "Voleur") then
				return
			end
			if os.clock() - (derniereTentative[joueur] or 0) < 1 then
				return
			end
			derniereTentative[joueur] = os.clock()
			local perso = joueur.Character
			local racine = perso and perso:FindFirstChild("HumanoidRootPart")
			if not racine or not racine:IsA("BasePart") or (racine.Position - r.Clavier.Position).Magnitude > 14 then
				return
			end
			if code == r.Code then
				ouvrirCoffre(`{joueur.DisplayName} a ouvert le coffre en silence !`)
			else
				Reseau.notifier(joueur, "Mauvais code ! Le clavier a bipé...", Color3.fromRGB(255, 120, 80))
				Alarme.ajouter(Config.Alarme.MauvaisCode, "mauvais code au coffre")
			end
		end)
	)
end

-- Pose le sac du joueur par terre devant lui (touche G, ou joueur mis à terre).
function Butin.lacherSac(joueur: Player)
	local sac = sacs[joueur]
	if not sac then
		return
	end
	local pos = sac.Partie.Position
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if racine and racine:IsA("BasePart") then
		pos = (racine.CFrame * CFrame.new(0, 0, -3)).Position
	end
	local valeur = retirerSac(joueur)
	poserAuSol(pos, valeur)
end

-- Valeur totale du butin disponible dans la bijouterie
function Butin.totalPossible(): number
	return possible
end

function Butin.securise(): number
	return securise
end

function Butin.arreter()
	for _, c in connexions do
		c:Disconnect()
	end
	table.clear(connexions)
	for joueur in sacs do
		retirerSac(joueur)
	end
	reglages = nil
end

Players.PlayerRemoving:Connect(function(joueur)
	sacs[joueur] = nil
end)

return Butin
