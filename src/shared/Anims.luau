--!strict
-- Animations de personnage. On reprend celles du personnage du joueur
-- (script « Animate » fourni par Roblox) et, à défaut, les animations R15 par défaut de Roblox.

local Players = game:GetService("Players")

local PAR_DEFAUT: { [string]: string } = {
	idle = "rbxassetid://507766388",
	walk = "rbxassetid://507777826",
	run = "rbxassetid://507767714",
	sit = "rbxassetid://2506281703",
	wave = "rbxassetid://507770239",
	point = "rbxassetid://507770453",
	cheer = "rbxassetid://507770677",
	laugh = "rbxassetid://507770818",
	dance = "rbxassetid://507771019",
}

local Anims = {}

function Anims.Id(nom: string): string
	for _, joueur in Players:GetPlayers() do
		local perso = joueur.Character
		local animate = perso and perso:FindFirstChild("Animate")
		local dossier = animate and animate:FindFirstChild(nom)
		if dossier then
			local anim = dossier:FindFirstChildOfClass("Animation")
			if anim and anim.AnimationId ~= "" then
				return anim.AnimationId
			end
		end
	end
	return PAR_DEFAUT[nom] or PAR_DEFAUT.idle
end

-- Joue une animation sur un humanoïde (PNJ ou joueur). Renvoie la piste, ou nil si impossible.
function Anims.Jouer(humanoide: Humanoid, nom: string, boucle: boolean?, vitesse: number?): AnimationTrack?
	local animator = humanoide:FindFirstChildOfClass("Animator")
	if not animator then
		local nouveau = Instance.new("Animator")
		nouveau.Parent = humanoide
		animator = nouveau
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = Anims.Id(nom)
	local ok, piste = pcall(function()
		return (animator :: Animator):LoadAnimation(anim)
	end)
	if not ok or not piste then
		return nil
	end
	piste.Looped = boucle == true
	piste:Play(0.2, 1, vitesse or 1)
	return piste
end

function Anims.ToutArreter(humanoide: Humanoid)
	local animator = humanoide:FindFirstChildOfClass("Animator")
	if animator then
		for _, piste in animator:GetPlayingAnimationTracks() do
			piste:Stop(0.2)
		end
	end
end

return Anims
