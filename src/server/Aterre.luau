--!strict
-- Joueurs à terre et arrestations.
-- Un joueur qui n'a plus de vie ne meurt pas : il tombe à terre, menotté.
-- Un coéquipier peut le relever (le médecin le fait 3 fois plus vite, et le soigne à fond).
-- Sans aide avant la fin du délai, il est arrêté et enfermé dans le fourgon de police :
-- l'équipe peut encore le libérer en ouvrant la cage.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Roles = require(ReplicatedStorage.Shared.Roles)
local Butin = require(script.Parent.Butin)
local Reseau = require(script.Parent.Reseau)
local Vitesse = require(script.Parent.Vitesse)

export type Reglages = {
	Cellule: CFrame,
	PorteCellule: BasePart,
	SortieCellule: CFrame,
	Participants: () -> { Player },
}

type Blesse = { Invite: ProximityPrompt, Panneau: BillboardGui, Fin: number, Jeton: number }

local Aterre = {}

local reglages: Reglages? = nil
local blesses: { [Player]: Blesse } = {}
local jeton = 0

function Aterre.horsCombat(joueur: Player): boolean
	return joueur:GetAttribute("ATerre") == true or joueur:GetAttribute("Arrete") == true
end

local function nettoyer(joueur: Player)
	local b = blesses[joueur]
	if b then
		b.Invite:Destroy()
		b.Panneau:Destroy()
		blesses[joueur] = nil
	end
end

local function humanoide(joueur: Player): Humanoid?
	local perso = joueur.Character
	return if perso then perso:FindFirstChildOfClass("Humanoid") else nil
end

local function enfermer(joueur: Player)
	local r = reglages
	if not r then
		return
	end
	local perso = joueur.Character
	if perso then
		perso:PivotTo(r.Cellule)
	end
end

local function arreter(joueur: Player)
	nettoyer(joueur)
	joueur:SetAttribute("ATerre", false)
	joueur:SetAttribute("Arrete", true)
	local h = humanoide(joueur)
	if h then
		h.PlatformStand = false
		h.Health = h.MaxHealth
	end
	Vitesse.appliquer(joueur)
	enfermer(joueur)
	Reseau.notifierTous(
		`{joueur.DisplayName} a été arrêté ! Libérez-le en ouvrant la cage du fourgon de police.`,
		Color3.fromRGB(255, 90, 90)
	)
end

local function relever(joueur: Player, sauveteur: Player)
	if not blesses[joueur] then
		return
	end
	nettoyer(joueur)
	joueur:SetAttribute("ATerre", false)
	local h = humanoide(joueur)
	if h then
		h.PlatformStand = false
		h.Health = if Roles.aLeRole(sauveteur, "Medecin") then h.MaxHealth else h.MaxHealth * 0.4
	end
	Vitesse.appliquer(joueur)
	Reseau.notifierTous(`{sauveteur.DisplayName} a relevé {joueur.DisplayName} !`, Color3.fromRGB(120, 255, 140))
end

local compteurATerre = 0

function Aterre.misesATerre(): number
	return compteurATerre
end

local function mettreATerre(joueur: Player)
	local perso = joueur.Character
	local h = humanoide(joueur)
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if not perso or not h or not racine or not racine:IsA("BasePart") or blesses[joueur] then
		return
	end
	Butin.lacherSac(joueur)
	compteurATerre += 1
	joueur:SetAttribute("ATerre", true)
	h.Health = 1
	h.PlatformStand = true -- le personnage tombe
	Vitesse.appliquer(joueur)

	local invite = Instance.new("ProximityPrompt")
	invite.ActionText = "Relever"
	invite.ObjectText = joueur.DisplayName
	invite.HoldDuration = 3
	invite.MaxActivationDistance = 8
	invite.RequiresLineOfSight = false
	invite:SetAttribute("RapideRole", "Medecin")
	invite:SetAttribute("Facteur", 1 / 3)
	invite:SetAttribute("Proprietaire", joueur.UserId)
	invite:SetAttribute("Pose", "Relever")
	invite.Parent = racine

	local panneau = Instance.new("BillboardGui")
	panneau.Name = "PanneauATerre"
	panneau.Size = UDim2.fromOffset(200, 40)
	panneau.StudsOffset = Vector3.new(0, 3, 0)
	panneau.AlwaysOnTop = true
	panneau.Parent = racine
	local texte = Instance.new("TextLabel")
	texte.Size = UDim2.fromScale(1, 1)
	texte.BackgroundTransparency = 1
	texte.Font = Enum.Font.GothamBlack
	texte.TextScaled = true
	texte.TextColor3 = Color3.fromRGB(255, 80, 80)
	texte.TextStrokeTransparency = 0
	texte.Parent = panneau

	jeton += 1
	local b: Blesse = { Invite = invite, Panneau = panneau, Fin = os.clock() + Config.DelaiArrestation, Jeton = jeton }
	blesses[joueur] = b

	invite.Triggered:Connect(function(sauveteur)
		if sauveteur ~= joueur and not Aterre.horsCombat(sauveteur) then
			relever(joueur, sauveteur)
		end
	end)

	Reseau.notifierTous(
		`{joueur.DisplayName} est à terre ! Relevez-le avant {Config.DelaiArrestation} s.`,
		Color3.fromRGB(255, 120, 80)
	)

	-- Compte à rebours avant l'arrestation
	task.spawn(function()
		while blesses[joueur] == b do
			local reste = math.ceil(b.Fin - os.clock())
			texte.Text = `À TERRE - {reste} s`
			if reste <= 0 then
				arreter(joueur)
				return
			end
			task.wait(0.25)
		end
	end)
end

-- Inflige des dégâts. Si la vie tombe à zéro, le joueur est mis à terre au lieu de mourir.
function Aterre.blesser(joueur: Player, degats: number)
	if Aterre.horsCombat(joueur) then
		return
	end
	local h = humanoide(joueur)
	if not h or h.Health <= 0 then
		return
	end
	if joueur:GetAttribute("Equip_Gilet") then
		degats *= 0.7
	end
	if h.Health - degats <= 1 then
		mettreATerre(joueur)
	else
		h:TakeDamage(degats)
	end
end

-- Un joueur hors de combat qui réapparaît (ex. réinitialisation) retourne dans la cage.
function Aterre.reapparition(joueur: Player): boolean
	if not reglages or not Aterre.horsCombat(joueur) then
		return false
	end
	nettoyer(joueur)
	joueur:SetAttribute("ATerre", false)
	joueur:SetAttribute("Arrete", true)
	enfermer(joueur)
	Vitesse.appliquer(joueur)
	return true
end

function Aterre.demarrer(r: Reglages)
	Aterre.arreter()
	reglages = r
	compteurATerre = 0
	local invite = Instance.new("ProximityPrompt")
	invite.ActionText = "Libérer les prisonniers"
	invite:SetAttribute("Pose", "Crocheter")
	invite.ObjectText = "Cage du fourgon"
	invite.HoldDuration = 2.5
	invite.MaxActivationDistance = 9
	invite.RequiresLineOfSight = false
	invite.Parent = r.PorteCellule
	invite.Triggered:Connect(function(sauveteur)
		if reglages ~= r or Aterre.horsCombat(sauveteur) then
			return
		end
		local liberes = {}
		for _, j in r.Participants() do
			if j:GetAttribute("Arrete") then
				j:SetAttribute("Arrete", false)
				local perso = j.Character
				if perso then
					perso:PivotTo(r.SortieCellule)
				end
				Vitesse.appliquer(j)
				table.insert(liberes, j.DisplayName)
			end
		end
		if #liberes > 0 then
			Reseau.notifierTous(
				`{sauveteur.DisplayName} a libéré {table.concat(liberes, ", ")} !`,
				Color3.fromRGB(120, 255, 140)
			)
		else
			Reseau.notifier(sauveteur, "La cage est vide.")
		end
	end)
end

-- Les joueurs à terre sont relevés (ex. leurs coéquipiers les ont portés dans le van).
function Aterre.toutRelever()
	for joueur in blesses do
		nettoyer(joueur)
		joueur:SetAttribute("ATerre", false)
		local h = humanoide(joueur)
		if h then
			h.PlatformStand = false
			h.Health = math.max(h.Health, h.MaxHealth * 0.3)
		end
		Vitesse.appliquer(joueur)
	end
end

function Aterre.arreter()
	for joueur in blesses do
		nettoyer(joueur)
	end
	reglages = nil
	for _, j in Players:GetPlayers() do
		if j:GetAttribute("ATerre") or j:GetAttribute("Arrete") then
			j:SetAttribute("ATerre", false)
			j:SetAttribute("Arrete", false)
			local h = humanoide(j)
			if h then
				h.PlatformStand = false
				h.Health = h.MaxHealth
			end
		end
		j:SetAttribute("ParalyseJusqua", nil)
		Vitesse.appliquer(j)
	end
end

Players.PlayerRemoving:Connect(function(joueur)
	blesses[joueur] = nil
end)

return Aterre
