--!strict
-- Le butin : vitrines, coffre, sacs portés sur le dos, van de fuite.
-- Un sac ralentit (-30 %, -15 % pour le voleur) et empêche de sauter.
-- On peut lâcher son sac (touche G) pour le passer à un coéquipier.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Roles = require(ReplicatedStorage.Shared.Roles)
local Alarme = require(script.Parent.Alarme)
local Reseau = require(script.Parent.Reseau)
local Sons = require(script.Parent.Sons)
local Vitesse = require(script.Parent.Vitesse)

type Sac = { Valeur: number, Partie: BasePart, Mort: RBXScriptConnection?, Lourd: boolean }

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
	Perceuse: number?, -- banque : secondes de perçage après le bon code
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
	joueur:SetAttribute("SacLourd", nil)
	joueur:SetAttribute("Aide", nil)
	appliquerVitesse(joueur)
	return sac.Valeur
end

local poserAuSol: (position: Vector3, valeur: number, lourd: boolean?) -> ()

local function donnerSac(joueur: Player, valeur: number, lourd: boolean?): boolean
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
	if lourd then
		-- Un grand tableau emballé, porté sur le dos
		partie.Size = Vector3.new(6, 4.5, 0.5)
		partie.Color = Color3.fromRGB(190, 160, 110)
		partie.Material = Enum.Material.Cardboard
		partie.CFrame = torse.CFrame * CFrame.new(0, 0.5, 1)
	end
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

	local sac: Sac = { Valeur = valeur, Partie = partie, Lourd = lourd == true }
	-- Si le porteur tombe, le sac reste par terre
	sac.Mort = h.Died:Connect(function()
		local pos = partie.Position
		local estLourd = sac.Lourd
		local v = retirerSac(joueur)
		if v > 0 then
			poserAuSol(pos, v, estLourd)
		end
	end)
	sacs[joueur] = sac
	joueur:SetAttribute("Sac", valeur)
	if lourd then
		joueur:SetAttribute("SacLourd", true)
	end
	appliquerVitesse(joueur)
	return true
end

poserAuSol = function(position: Vector3, valeur: number, lourd: boolean?)
	local r = reglages
	if not r then
		return
	end
	local sac = Instance.new("Part")
	sac.Name = "SacAuSol"
	sac.Anchored = true
	sac.CanCollide = false
	sac.Size = if lourd then Vector3.new(6, 0.6, 4.5) else Vector3.new(2, 1.6, 1.4)
	sac.Color = if lourd then Color3.fromRGB(190, 160, 110) else Color3.fromRGB(70, 60, 50)
	sac.Material = if lourd then Enum.Material.Cardboard else Enum.Material.Fabric
	local sol = Workspace:Raycast(position, Vector3.new(0, -20, 0))
	local y = if sol then sol.Position.Y + sac.Size.Y / 2 else position.Y
	sac.CFrame = CFrame.new(position.X, y, position.Z)
	sac:AddTag("Butin")
	sac.Parent = r.Modele
	local p = invite(sac, if lourd then "Ramasser le tableau" else "Ramasser le sac", format(valeur), 0.3)
	p:SetAttribute("Pose", "Ramasser")
	p.Triggered:Connect(function(joueur)
		if sac.Parent and donnerSac(joueur, valeur, lourd) then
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

-- Un coéquipier (debout) est-il assez près pour aider à porter un objet lourd ?
local function aUnAide(joueur: Player): boolean
	local r = reglages
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if not r or not racine or not racine:IsA("BasePart") then
		return false
	end
	for _, autre in r.Participants() do
		if autre ~= joueur and not autre:GetAttribute("ATerre") and not autre:GetAttribute("Arrete") then
			local p = autre.Character and autre.Character:FindFirstChild("HumanoidRootPart")
			if p and p:IsA("BasePart") and (p.Position - racine.Position).Magnitude <= Config.Lourd.DistanceAide then
				return true
			end
		end
	end
	return false
end

-- Banque : la perceuse traverse la porte de la salle forte. Elle se bloque de temps en temps.
local function demarrerPerceuse(r: Reglages, duree: number)
	local porte = r.PorteCoffre
	local installer = invite(porte, "Installer la perceuse", "Porte de la salle forte", 2)
	installer:SetAttribute("Pose", "Poser")
	installer.Triggered:Connect(function(joueur)
		if reglages ~= r or coffreOuvert or not installer.Parent then
			return
		end
		installer:Destroy()
		local perceuse = Instance.new("Part")
		perceuse.Name = "Perceuse"
		perceuse.Anchored = true
		perceuse.CanCollide = false
		perceuse.Size = Vector3.new(1.6, 1.6, 2.4)
		perceuse.Color = Color3.fromRGB(240, 170, 30)
		perceuse.Material = Enum.Material.Metal
		perceuse.CFrame = porte.CFrame * CFrame.new(1.5, 0, -1.8)
		perceuse.Parent = r.Modele
		local etincelles = Instance.new("Sparkles")
		etincelles.SparkleColor = Color3.fromRGB(255, 200, 80)
		etincelles.Parent = perceuse
		local panneau = Instance.new("BillboardGui")
		panneau.Size = UDim2.fromOffset(160, 40)
		panneau.StudsOffset = Vector3.new(0, 2.5, 0)
		panneau.AlwaysOnTop = true
		panneau.MaxDistance = 80
		panneau.Parent = perceuse
		local texte = Instance.new("TextLabel")
		texte.Size = UDim2.fromScale(1, 1)
		texte.BackgroundTransparency = 0.3
		texte.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
		texte.TextColor3 = Color3.fromRGB(255, 210, 90)
		texte.Font = Enum.Font.GothamBold
		texte.TextScaled = true
		texte.Parent = panneau
		Sons.jouer("Perceuse", perceuse.Position)
		Reseau.notifierTous(
			`{joueur.DisplayName} a installé la perceuse. Défendez-la et relancez-la si elle se bloque !`,
			Color3.fromRGB(255, 200, 80)
		)

		local progres = 0
		local avantBlocage = math.random(Config.Perceuse.BlocageMin, Config.Perceuse.BlocageMax)
		local bloquee = false
		local relancer = invite(perceuse, "Relancer la perceuse", "Perceuse bloquée", Config.Perceuse.Relance)
		relancer:SetAttribute("Pose", "Crocheter")
		relancer:SetAttribute("RapideRole", "Artificier")
		relancer:SetAttribute("Facteur", 0.5)
		relancer.Enabled = false
		relancer.Triggered:Connect(function(qui)
			if bloquee then
				bloquee = false
				relancer.Enabled = false
				etincelles.Enabled = true
				avantBlocage = math.random(Config.Perceuse.BlocageMin, Config.Perceuse.BlocageMax)
				Reseau.notifierTous(`{qui.DisplayName} a relancé la perceuse.`, Color3.fromRGB(255, 200, 80))
			end
		end)
		local connexion: RBXScriptConnection
		connexion = RunService.Heartbeat:Connect(function(dt)
			if reglages ~= r or not perceuse.Parent then
				connexion:Disconnect()
				return
			end
			if not bloquee then
				progres += dt
				avantBlocage -= dt
				Alarme.ajouter(Config.Perceuse.BruitParSeconde * dt, "le bruit de la perceuse")
				if avantBlocage <= 0 and progres < duree - 2 then
					bloquee = true
					relancer.Enabled = true
					etincelles.Enabled = false
					Reseau.notifierTous("La perceuse est bloquée ! Allez la relancer.", Color3.fromRGB(255, 120, 80))
				end
			end
			local pourcent = math.floor(math.min(1, progres / duree) * 100)
			texte.Text = if bloquee then `BLOQUÉE  {pourcent} %` else `PERÇAGE  {pourcent} %`
			texte.TextColor3 = if bloquee then Color3.fromRGB(255, 90, 90) else Color3.fromRGB(255, 210, 90)
			if progres >= duree then
				connexion:Disconnect()
				perceuse:Destroy()
				ouvrirCoffre("La perceuse a traversé la porte : la salle forte est ouverte !")
			end
		end)
		table.insert(connexions, connexion)
	end)
end

function Butin.demarrer(r: Reglages)
	Butin.arreter()
	reglages = r
	securise = 0
	coffreOuvert = false
	chargePosee = false
	possible = 0
	for _, v in r.Vitrines do
		possible += (v:GetAttribute("Valeur") :: number?) or Config.ValeurBijoux
	end
	for _, pile in r.PilesOr do
		possible += (pile:GetAttribute("Valeur") :: number?) or Config.ValeurOr
	end
	Reseau.definir("Butin", 0)

	-- Vitrines
	-- Objets à voler : vitrines, caisses, tableaux... (réglés par leurs attributs)
	for _, vitrine in r.Vitrines do
		local socle = vitrine.PrimaryPart :: BasePart
		local valeur = (vitrine:GetAttribute("Valeur") :: number?) or Config.ValeurBijoux
		local action = (vitrine:GetAttribute("Action") :: string?) or "Casser la vitrine"
		local objet = vitrine:GetAttribute("Objet") :: string?
		local bruit = (vitrine:GetAttribute("Bruit") :: number?) or Config.Alarme.BruitVitrine
		local lourd = vitrine:GetAttribute("Lourd") == true
		vitrine:AddTag("Butin")
		local p = invite(
			socle,
			action,
			if objet then `{objet} · {format(valeur)}` else format(valeur),
			(vitrine:GetAttribute("Duree") :: number?) or 2
		)
		p:SetAttribute("Pose", if lourd then "Ramasser" else "Casser")
		p:SetAttribute("RapideRole", "Voleur")
		p:SetAttribute("Facteur", 0.5)
		p.Triggered:Connect(function(joueur)
			if Butin.porteUnSac(joueur) then
				Reseau.notifier(joueur, "Tu portes déjà un sac. Dépose-le au van ou lâche-le (G).")
				return
			end
			if lourd and not aUnAide(joueur) then
				Reseau.notifier(
					joueur,
					"Trop lourd ! Il faut un coéquipier juste à côté pour le décrocher.",
					Color3.fromRGB(255, 180, 80)
				)
				return
			end
			if not donnerSac(joueur, valeur, lourd) then
				return
			end
			p:Destroy()
			vitrine:RemoveTag("Butin")
			local verreBrise = false
			for _, d in vitrine:GetChildren() do
				if d.Name == "Verre" and d:IsA("BasePart") then
					briserVerre(d)
					verreBrise = true
				end
				if d.Name == "Verre" or d.Name == "Bijou" or d:GetAttribute("Disparait") then
					d:Destroy()
				end
			end
			if lourd then
				-- Il ne reste que le cadre vide au mur
				socle.Transparency = 0.6
			end
			if bruit > 0 then
				Alarme.ajouter(bruit, if verreBrise then "bruit de verre brisé" else "un bruit suspect")
			end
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
		local valeurPile = (pile:GetAttribute("Valeur") :: number?) or Config.ValeurOr
		local p = invite(pile, "Prendre l'or", format(valeurPile), 1.5)
		p:SetAttribute("Pose", "Ramasser")
		p.Enabled = false
		p:SetAttribute("RapideRole", "Voleur")
		p:SetAttribute("Facteur", 0.5)
		p.Triggered:Connect(function(joueur)
			if coffreOuvert and donnerSac(joueur, valeurPile) then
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

	-- Objets lourds : on regarde qui a un coéquipier à côté pour l'aider à porter
	local prochainControle = 0
	table.insert(
		connexions,
		RunService.Heartbeat:Connect(function()
			if os.clock() < prochainControle then
				return
			end
			prochainControle = os.clock() + 0.3
			for joueur, sac in sacs do
				if sac.Lourd then
					local aide = aUnAide(joueur)
					if (joueur:GetAttribute("Aide") == true) ~= aide then
						joueur:SetAttribute("Aide", aide)
						appliquerVitesse(joueur)
					end
				end
			end
		end)
	)

	-- Code du coffre tapé par le voleur
	local serrureCoupee = false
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
				local duree = r.Perceuse
				if duree then
					if not serrureCoupee then
						serrureCoupee = true
						r.Clavier.Color = Color3.fromRGB(255, 200, 60)
						Reseau.notifierTous(
							"Serrure électronique coupée ! Il reste à percer la porte : installez la perceuse.",
							Color3.fromRGB(255, 210, 90)
						)
						demarrerPerceuse(r, duree)
					end
				else
					ouvrirCoffre(`{joueur.DisplayName} a ouvert le coffre en silence !`)
				end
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
	local lourd = sac.Lourd
	local valeur = retirerSac(joueur)
	poserAuSol(pos, valeur, lourd)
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
