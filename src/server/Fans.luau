--!strict
-- Les fans dans la rue : quand on devient connu, des passants nous reconnaissent,
-- viennent vers nous et demandent un selfie (ou donnent une idée, ou un petit cadeau).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Donnees = require(script.Parent.Donnees)
local Pnj = require(script.Parent.Monde.Pnj)

type Partie = Donnees.Partie

export type Contexte = {
	Partie: (joueur: Player) -> Partie?,
	Occupe: (joueur: Player) -> boolean,
	SetOccupe: (joueur: Player, occupe: boolean) -> (),
	Notifier: (joueur: Player, texte: string, genre: string?) -> (),
	EnvoyerEtat: (joueur: Player) -> (),
	Dialogue: (joueur: Player, nom: string, texte: string) -> (),
	Scene: (joueur: Player, nom: string, donnees: any) -> (),
	Compter: (joueur: Player, p: Partie, cle: string, n: number?) -> (),
	Avancer: (joueur: Player, p: Partie, heures: number, energie: number) -> (),
}

local Fans = {}
local ctx: Contexte
local dossier: Folder
local fanActuel: { [Player]: Model } = {}
local ignores: { [Player]: number } = {}

local DEMANDES = {
	{ Genre = "selfie", Texte = "C'EST TOI ?! Je regarde toutes tes vidéos ! On peut faire un selfie ?" },
	{
		Genre = "selfie",
		Texte = "Pardon… tu es bien le créateur de l'appart des Tilleuls ? Une photo, s'il te plaît !",
	},
	{
		Genre = "idee",
		Texte = "J'ai une idée de vidéo pour toi ! Tu devrais filmer le parc la nuit. (+1 inspiration)",
	},
	{ Genre = "cadeau", Texte = "Tiens, c'est pour toi ! Je t'ai fait un dessin. Et 5 € pour un café ☕" },
	{ Genre = "selfie", Texte = "Ma petite sœur va jamais me croire ! Un selfie, vite !" },
}

-- le joueur est-il dehors (pas dans son appart) ?
local function dehors(racine: BasePart): boolean
	local p = racine.Position
	local dansImmeuble = math.abs(p.X) < 25 and p.Z < -22 and p.Z > -57
	return not dansImmeuble and p.Y < 30
end

local function partir(joueur: Player)
	local m = fanActuel[joueur]
	fanActuel[joueur] = nil
	if m then
		local h = m:FindFirstChildOfClass("Humanoid")
		local racine = m:FindFirstChild("HumanoidRootPart") :: BasePart?
		if h and racine then
			h:MoveTo(racine.Position + racine.CFrame.LookVector * -30)
		end
		task.delay(5, function()
			m:Destroy()
		end)
	end
end

local function appeler(joueur: Player, p: Partie, racineJoueur: BasePart)
	local demande = DEMANDES[math.random(1, #DEMANDES)]
	-- le fan arrive de plus loin sur le trottoir
	local angle = math.random() * math.pi * 2
	local depart = racineJoueur.Position + Vector3.new(math.cos(angle) * 28, 0, math.sin(angle) * 28)
	local m = Pnj.Figurant(dossier, "Fan", nil, CFrame.new(depart), true)
	if not m then
		return
	end
	fanActuel[joueur] = m
	local h = m:FindFirstChildOfClass("Humanoid")
	local racine = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	local tete = m:FindFirstChild("Head") :: BasePart?
	if tete then
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(60, 60)
		bb.StudsOffset = Vector3.new(0, 2.6, 0)
		bb.AlwaysOnTop = true
		bb.Parent = tete
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Text = if demande.Genre == "selfie" then "📸" elseif demande.Genre == "idee" then "💡" else "🎁"
		t.TextScaled = true
		t.Parent = bb
	end
	-- il marche vers le joueur
	local debut = os.clock()
	while h and racine and m.Parent and os.clock() - debut < 20 do
		local cible = racineJoueur.Position
		if (racine.Position - cible).Magnitude < 5 then
			break
		end
		h:MoveTo(cible)
		task.wait(0.4)
	end
	if not m.Parent or not racine then
		return
	end
	if h then
		h:MoveTo(racine.Position)
	end
	ctx.Dialogue(joueur, "Un fan", demande.Texte)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = if demande.Genre == "selfie" then "Faire un selfie" else "Remercier"
	pp.ObjectText = "Fan"
	pp.HoldDuration = 0.2
	pp.RequiresLineOfSight = false
	pp.MaxActivationDistance = 10
	pp.Parent = racine
	local fait = false
	pp.Triggered:Connect(function(qui)
		if qui ~= joueur or fait or ctx.Occupe(joueur) then
			return
		end
		fait = true
		pp:Destroy()
		ignores[joueur] = 0
		if demande.Genre == "selfie" and p.Hygiene < 30 then
			p.Confiance = math.max(0, p.Confiance - 1)
			ctx.Dialogue(joueur, "Fan", "Euh… en fait non, ça ira. Tu sens un peu fort là. 😬")
			ctx.Notifier(
				joueur,
				"🚿 Le fan a reculé : prends une douche avant de croiser ton public (-1 confiance).",
				"erreur"
			)
			ctx.EnvoyerEtat(joueur)
		elseif demande.Genre == "selfie" then
			ctx.SetOccupe(joueur, true)
			ctx.Scene(joueur, "Selfie", { Fan = m })
			task.wait(3.2)
			ctx.SetOccupe(joueur, false)
			local niveau = Niveaux.Pour(p.Abonnes).Numero
			local gain = (2 + niveau * 2) * (if p.Competences.proche then 2 else 1)
			p.Abonnes += gain
			p.Selfies += 1
			p.Confiance = math.min(100, p.Confiance + 1)
			ctx.Avancer(joueur, p, 0.25, 0)
			ctx.Notifier(joueur, `📸 Selfie posté par ton fan : +{gain} abonnés, +1 confiance.`, "quete")
			ctx.Compter(joueur, p, "selfies")
		elseif demande.Genre == "idee" then
			p.Inspiration = math.min(6, p.Inspiration + 1)
			ctx.Notifier(joueur, "Merci pour l'idée ! +1 inspiration.", "idee")
		else
			p.Argent += 5
			ctx.Notifier(joueur, "Un fan t'offre un dessin et 5 €. Trop mignon.", "argent")
		end
		ctx.EnvoyerEtat(joueur)
		partir(joueur)
	end)
	-- s'il est ignoré, il repart déçu
	task.delay(25, function()
		if not fait and fanActuel[joueur] == m then
			ignores[joueur] = (ignores[joueur] or 0) + 1
			if (ignores[joueur] or 0) >= 3 then
				ignores[joueur] = 0
				p.Confiance = math.max(0, p.Confiance - 2)
				ctx.Notifier(joueur, "Tu as ignoré plusieurs fans. Ça se sait… (-2 confiance)", "erreur")
			end
			partir(joueur)
		end
	end)
end

function Fans.Demarrer(contexte: Contexte, parent: Instance)
	ctx = contexte
	dossier = Instance.new("Folder")
	dossier.Name = "Fans"
	dossier.Parent = parent
	task.spawn(function()
		while true do
			task.wait(20)
			for _, joueur in Players:GetPlayers() do
				local p = ctx.Partie(joueur)
				local perso = joueur.Character
				local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
				if p and racine and not fanActuel[joueur] and not ctx.Occupe(joueur) and p.Abonnes >= 50 then
					local niveau = Niveaux.Pour(p.Abonnes).Numero
					-- plus on est connu, plus on est reconnu
					local chance = math.clamp(0.08 + niveau * 0.05, 0, 0.6)
					if dehors(racine) and math.random() < chance then
						task.spawn(appeler, joueur, p, racine)
					end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(joueur)
		partir(joueur)
		ignores[joueur] = nil
	end)
end

return Fans
