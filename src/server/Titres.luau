--!strict
-- Le titre du créateur au-dessus de sa tête, et la promotion quand il en change.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Grades = require(ReplicatedStorage.Shared.Grades)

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
	label("Nom", 17, 30, 22).Font = Enum.Font.GothamBold
	local abo = label("Abonnes", 14, 52, 18)
	abo.Font = Enum.Font.GothamMedium
	abo.TextColor3 = RGB(220, 216, 240)
	return b
end

function Titres.Afficher(joueur: Player, p: any, vip: boolean)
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
	local bb = billboard(tete)
	local titre = bb:FindFirstChild("Titre") :: TextLabel
	titre.Text = `{palier.Icone} {string.upper(grade.Nom)}`
	local degrade = titre:FindFirstChild("Degrade") :: UIGradient
	degrade.Color = ColorSequence.new(palier.Couleur, palier.Couleur2:Lerp(palier.Couleur, 0.35))
	local nom = bb:FindFirstChild("Nom") :: TextLabel
	nom.Text = (if vip then "👑 " else "") .. joueur.DisplayName
	nom.TextColor3 = if vip then RGB(255, 210, 80) else RGB(255, 255, 255)
	local abo = bb:FindFirstChild("Abonnes") :: TextLabel
	abo.Text = `{Grades.Court(p.Abonnes)} abonnés`
end

-- À chaque envoi d'état : met le titre à jour et lance la promotion si on vient d'en changer.
-- Pendant une cinématique (occupe), on attend la prochaine fois.
function Titres.Verifier(joueur: Player, p: any, occupe: boolean, vip: boolean)
	local grade = Grades.Pour(p.Abonnes)
	if p.Grade == 0 then
		p.Grade = grade.Numero -- ancienne sauvegarde ou nouvelle partie : pas de promotion
	end
	if grade.Numero > p.Grade and not occupe then
		local ancien = p.Grade
		p.Grade = grade.Numero
		Promotion:FireClient(joueur, grade.Numero, ancien)
	end
	Titres.Afficher(joueur, p, vip)
end

function Titres.Initialiser(partie: (Player) -> any, vip: (Player) -> boolean)
	Promotion = Instance.new("RemoteEvent")
	Promotion.Name = "Promotion"
	Promotion.Parent = ReplicatedStorage:WaitForChild("Remotes")
	local function suivre(joueur: Player)
		joueur.CharacterAdded:Connect(function(perso)
			perso:WaitForChild("Head", 10)
			local p = partie(joueur)
			if p then
				Titres.Afficher(joueur, p, vip(joueur))
			end
		end)
	end
	Players.PlayerAdded:Connect(suivre)
	for _, j in Players:GetPlayers() do
		suivre(j)
	end
end

return Titres
