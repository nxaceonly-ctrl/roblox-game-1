--!strict
-- Mécaniques propres à certains lieux :
--   Lasers (musée)        : les traverser fait monter l'alarme ; le hacker les coupe au disjoncteur.
--   Jackpot (casino)      : une machine à sous qui sonne attire les gardes du coin.
--   Départ du train       : à l'heure prévue, le train blindé repart avec ce qui reste dedans.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Roles = require(ReplicatedStorage.Shared.Roles)
local Alarme = require(script.Parent.Alarme)
local Carte = require(script.Parent.Carte)
local Gardes = require(script.Parent.Gardes)
local Reseau = require(script.Parent.Reseau)
local Sons = require(script.Parent.Sons)

local Mecaniques = {}

type LaserActif = { Partie: BasePart, A: Vector3, B: Vector3, Mobile: boolean, Phase: number }

local plan: Carte.Plan? = nil
local participants: () -> { Player } = function()
	return {}
end
local lasers: { LaserActif } = {}
local lasersCoupesJusqua = 0
local dernierContact: { [Player]: number } = {}
local horloge = 0
local trainParti = false
local avertiTrain = false
local connexions: { RBXScriptConnection } = {}

local ROUGE = Color3.fromRGB(255, 30, 40)

local function racine(j: Player): BasePart?
	local perso = j.Character
	local r = perso and perso:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

-- Distance entre un point (à plat) et un segment (à plat).
local function distanceSegment(p: Vector3, a: Vector3, b: Vector3): number
	local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local ap = Vector3.new(p.X - a.X, 0, p.Z - a.Z)
	local longueur = ab:Dot(ab)
	local t = if longueur > 0 then math.clamp(ap:Dot(ab) / longueur, 0, 1) else 0
	return (ap - ab * t).Magnitude
end

local function hauteurLaser(l: LaserActif): number
	if l.Mobile then
		-- Monte et descend entre 1 et 6 studs au-dessus du sol
		return l.A.Y - 0.5 + 2.6 * (1 + math.sin(horloge * 1.4 + l.Phase))
	end
	return l.A.Y
end

local function placerLaser(l: LaserActif)
	local y = hauteurLaser(l)
	local a = Vector3.new(l.A.X, y, l.A.Z)
	local b = Vector3.new(l.B.X, y, l.B.Z)
	l.Partie.CFrame = CFrame.lookAt((a + b) / 2, b)
end

local function lasersActifs(): boolean
	return horloge >= lasersCoupesJusqua
end

local function majVisibiliteLasers()
	local actifs = lasersActifs()
	for _, l in lasers do
		l.Partie.Transparency = if actifs then 0.15 else 1
	end
	Reseau.definir("LasersCoupes", if actifs then -1 else math.ceil(lasersCoupesJusqua - horloge))
end

local function creerLasers(p: Carte.Plan)
	for i, def in p.Lasers do
		local partie = Instance.new("Part")
		partie.Name = "Laser"
		partie.Anchored = true
		partie.CanCollide = false
		partie.CanQuery = false
		partie.CanTouch = false
		partie.Material = Enum.Material.Neon
		partie.Color = ROUGE
		partie.Size = Vector3.new(0.12, 0.12, (def.B - def.A).Magnitude)
		partie.Parent = p.Modele
		local l: LaserActif = { Partie = partie, A = def.A, B = def.B, Mobile = def.Mobile, Phase = i * 1.3 }
		placerLaser(l)
		table.insert(lasers, l)
		-- Petits émetteurs aux deux bouts
		for _, bout in { def.A, def.B } do
			local emetteur = Instance.new("Part")
			emetteur.Name = "Emetteur"
			emetteur.Anchored = true
			emetteur.CanCollide = false
			emetteur.CanQuery = false
			emetteur.Size = Vector3.new(0.5, if def.Mobile then 6 else 0.5, 0.5)
			emetteur.Color = Color3.fromRGB(40, 40, 45)
			emetteur.Material = Enum.Material.Metal
			emetteur.Position = if def.Mobile then Vector3.new(bout.X, bout.Y + 2, bout.Z) else bout
			emetteur.Parent = p.Modele
		end
	end

	local disjoncteur = p.Disjoncteur
	if disjoncteur and #lasers > 0 then
		local invite = Instance.new("ProximityPrompt")
		invite.ActionText = "Couper les lasers"
		invite.ObjectText = "Disjoncteur"
		invite.HoldDuration = 4
		invite.MaxActivationDistance = 9
		invite.RequiresLineOfSight = false
		invite:SetAttribute("RoleRequis", "Hacker")
		invite:SetAttribute("Pose", "Pirater")
		invite.Parent = disjoncteur
		local prochainePossibilite = 0
		invite.Triggered:Connect(function(joueur)
			if plan ~= p or not Roles.aLeRole(joueur, "Hacker") then
				return
			end
			if horloge < prochainePossibilite then
				Reseau.notifier(joueur, "Le disjoncteur se réarme, patiente un peu.")
				return
			end
			lasersCoupesJusqua = horloge + Config.Lasers.Coupure
			prochainePossibilite = lasersCoupesJusqua + Config.Lasers.Recharge
			disjoncteur.Color = Color3.fromRGB(80, 255, 120)
			majVisibiliteLasers()
			Reseau.notifierTous(
				`{joueur.DisplayName} a coupé les lasers pour {Config.Lasers.Coupure} s !`,
				Color3.fromRGB(120, 255, 140)
			)
		end)
	end
	majVisibiliteLasers()
end

local function creerMachines(p: Carte.Plan)
	for _, machine in p.MachinesASous do
		local invite = Instance.new("ProximityPrompt")
		invite.ActionText = "Faire sauter le jackpot"
		invite.ObjectText = "Machine à sous (diversion)"
		invite.HoldDuration = 1.5
		invite.MaxActivationDistance = 7
		invite.RequiresLineOfSight = false
		invite:SetAttribute("Pose", "Pirater")
		invite.Parent = machine
		invite.Triggered:Connect(function(joueur)
			if plan ~= p then
				return
			end
			invite:Destroy()
			local attires = Gardes.attirer(machine.Position, Config.Jackpot.Rayon)
			Sons.jouer("Jackpot", machine.Position, 1.5)
			Reseau.notifier(
				joueur,
				if attires > 0
					then `JACKPOT ! {attires} garde{if attires > 1 then "s" else ""} vien{if attires > 1
						then "nent"
						else "t"} voir ce qui se passe.`
					else "JACKPOT ! Aucun garde assez près pour l'entendre.",
				Color3.fromRGB(255, 220, 80)
			)
			-- La machine clignote et crache des pièces
			local origine = machine.Color
			machine.Material = Enum.Material.Neon
			local pieces = Instance.new("Sparkles")
			pieces.SparkleColor = Color3.fromRGB(255, 215, 60)
			pieces.Parent = machine
			local lumiere = Instance.new("PointLight")
			lumiere.Color = Color3.fromRGB(255, 200, 60)
			lumiere.Range = 18
			lumiere.Brightness = 3
			lumiere.Parent = machine
			task.spawn(function()
				local fin = os.clock() + Config.Jackpot.Duree
				local k = 0
				while os.clock() < fin and machine.Parent do
					k += 1
					machine.Color = if k % 2 == 0 then Color3.fromRGB(255, 220, 60) else Color3.fromRGB(255, 60, 160)
					task.wait(0.2)
				end
				if machine.Parent then
					machine.Color = origine
					machine.Material = Enum.Material.Metal
					pieces:Destroy()
					lumiere:Destroy()
				end
			end)
		end)
	end
end

-- Le train repart : on fait descendre ceux qui sont encore à bord, puis il s'éloigne.
local function fairePartirTrain(p: Carte.Plan)
	local train = p.Train
	if not train or trainParti then
		return
	end
	trainParti = true
	local cf, taille = train:GetBoundingBox()
	for _, j in participants() do
		local r = racine(j)
		if r then
			local local_ = cf:PointToObjectSpace(r.Position)
			if
				math.abs(local_.X) < taille.X / 2
				and math.abs(local_.Z) < taille.Z / 2
				and local_.Y < taille.Y / 2 + 4
			then
				local quai = p.Quai or CFrame.new(cf.Position + Vector3.new(0, 0, -14))
				r.CFrame = quai + Vector3.new(math.random(-8, 8), 0, 0)
				Reseau.notifier(j, "Tu as sauté du train juste à temps !", Color3.fromRGB(255, 180, 80))
			end
		end
	end
	for _, d in train:GetDescendants() do
		if d:IsA("ProximityPrompt") then
			d:Destroy()
		end
	end
	Reseau.notifierTous("Le train repart ! Ce qui est resté à bord est perdu.", Color3.fromRGB(255, 140, 60))
	Reseau.definir("TempsTrain", 0)
	-- Il accélère doucement sur 22 s puis disparaît
	local depart = train:GetPivot()
	local valeur = Instance.new("NumberValue")
	valeur.Value = 0
	local connexion = valeur.Changed:Connect(function(x)
		if train.Parent then
			train:PivotTo(depart + Vector3.new(x, 0, 0))
		end
	end)
	local tween = TweenService:Create(valeur, TweenInfo.new(22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Value = 260,
	})
	tween.Completed:Connect(function()
		connexion:Disconnect()
		valeur:Destroy()
		if train.Parent then
			train:Destroy()
		end
	end)
	tween:Play()
end

function Mecaniques.demarrer(p: Carte.Plan, quiParticipe: () -> { Player })
	Mecaniques.arreter()
	plan = p
	participants = quiParticipe
	horloge = 0
	lasersCoupesJusqua = 0
	trainParti = false
	avertiTrain = false
	table.clear(dernierContact)
	creerLasers(p)
	creerMachines(p)
	Reseau.definir("TempsTrain", if p.DepartTrain then p.DepartTrain else -1)
end

-- Appelé à chaque frame pendant le casse (pas pendant la fuite).
function Mecaniques.mettreAJour(dt: number, tempsCasse: number)
	local p = plan
	if not p then
		return
	end
	horloge += dt

	-- Lasers
	if #lasers > 0 then
		local avant = Reseau.lire("LasersCoupes")
		local actifs = lasersActifs()
		local restant = if actifs then -1 else math.ceil(lasersCoupesJusqua - horloge)
		if restant ~= avant then
			majVisibiliteLasers()
			if restant == -1 and avant ~= -1 then
				Reseau.notifierTous("Les lasers se rallument !", Color3.fromRGB(255, 90, 90))
			end
		end
		for _, l in lasers do
			if l.Mobile then
				placerLaser(l)
			end
		end
		if actifs then
			for _, j in participants() do
				local r = racine(j)
				if r and not j:GetAttribute("Arrete") then
					local y = r.Position.Y
					for _, l in lasers do
						local hl = hauteurLaser(l)
						-- Le corps va de ~3 studs sous la racine (pieds) à ~2,5 au-dessus (tête)
						if hl > y - 3 and hl < y + 2.5 and distanceSegment(r.Position, l.A, l.B) < 1.1 then
							if horloge - (dernierContact[j] or -10) > 2 then
								dernierContact[j] = horloge
								Alarme.ajouter(Config.Lasers.Alarme, `{j.DisplayName} a traversé un laser`)
								l.Partie.Color = Color3.fromRGB(255, 255, 255)
								task.delay(0.3, function()
									l.Partie.Color = ROUGE
								end)
							end
							break
						end
					end
				end
			end
		end
	end

	-- Train
	local depart = p.DepartTrain
	if depart and not trainParti then
		local restant = math.max(0, depart - tempsCasse)
		local arrondi = math.ceil(restant)
		if arrondi ~= Reseau.lire("TempsTrain") then
			Reseau.definir("TempsTrain", arrondi)
		end
		if not avertiTrain and restant <= Config.Train.Avertissement then
			avertiTrain = true
			Reseau.notifierTous(
				`Le train repart dans {Config.Train.Avertissement} s ! Sortez le butin des wagons.`,
				Color3.fromRGB(255, 160, 60)
			)
		end
		if restant <= 0 then
			fairePartirTrain(p)
		end
	end
end

function Mecaniques.arreter()
	for _, c in connexions do
		c:Disconnect()
	end
	table.clear(connexions)
	table.clear(lasers)
	plan = nil
	Reseau.definir("LasersCoupes", -1)
	Reseau.definir("TempsTrain", -1)
end

return Mecaniques
