--!strict
-- Mode performance automatique (côté joueur, n'affecte que son écran).
-- On mesure les images par seconde. Si elles restent sous 28 pendant ~6 s, on allège :
--   niveau 1 « léger »   : plus d'ombres globales, plus de flou / rayons de soleil / bloom ;
--   niveau 2 « minimal » : en plus, particules et rayons lumineux coupés, brouillard réduit.
-- Touche F7 : Auto → Normal → Léger → Minimal → Auto.

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Interface = require(script.Parent.Interface)

local Performance = {}

local MODES = { "auto", "normal", "leger", "minimal" }
local NOMS: { [string]: string } =
	{ auto = "automatique", normal = "qualité maximale", leger = "léger", minimal = "minimal" }

local mode = "auto"
local niveau = 0 -- 0 normal, 1 léger, 2 minimal

local ombresAvant = Lighting.GlobalShadows

local function couper(objet: Instance, couper: boolean)
	if
		objet:IsA("ParticleEmitter")
		or objet:IsA("Beam")
		or objet:IsA("Trail")
		or objet:IsA("Smoke")
		or objet:IsA("Sparkles")
	then
		local o = objet :: any
		if couper then
			if o:GetAttribute("PerfEtait") == nil then
				o:SetAttribute("PerfEtait", o.Enabled)
			end
			o.Enabled = false
		elseif o:GetAttribute("PerfEtait") ~= nil then
			o.Enabled = o:GetAttribute("PerfEtait")
			o:SetAttribute("PerfEtait", nil)
		end
	end
end

local function effets(actifs: boolean)
	for _, e in Lighting:GetChildren() do
		if e:IsA("BloomEffect") or e:IsA("SunRaysEffect") or e:IsA("DepthOfFieldEffect") then
			if actifs then
				if e:GetAttribute("PerfEtait") ~= nil then
					e.Enabled = e:GetAttribute("PerfEtait") :: boolean
					e:SetAttribute("PerfEtait", nil)
				end
			else
				if e:GetAttribute("PerfEtait") == nil then
					e:SetAttribute("PerfEtait", e.Enabled)
				end
				e.Enabled = false
			end
		end
	end
end

local function appliquer(n: number)
	if n == niveau then
		return
	end
	niveau = n
	Lighting.GlobalShadows = if n >= 1 then false else ombresAvant
	effets(n == 0)
	for _, d in workspace:GetDescendants() do
		couper(d, n >= 2)
	end
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo then
		if n >= 2 then
			if atmo:GetAttribute("PerfDensite") == nil then
				atmo:SetAttribute("PerfDensite", atmo.Density)
			end
			atmo.Density = math.min(atmo.Density, 0.25)
		elseif atmo:GetAttribute("PerfDensite") ~= nil then
			atmo.Density = atmo:GetAttribute("PerfDensite") :: number
			atmo:SetAttribute("PerfDensite", nil)
		end
	end
end

local function surveiller()
	local images, temps, lents = 0, 0, 0
	local debut = os.clock()
	RunService.RenderStepped:Connect(function(dt)
		if mode ~= "auto" or os.clock() - debut < 25 then
			return -- on laisse le jeu finir de charger
		end
		images += 1
		temps += dt
		if temps >= 3 then
			local fps = images / temps
			images, temps = 0, 0
			if fps < 28 then
				lents += 1
				if lents >= 2 and niveau < 2 then
					lents = 0
					appliquer(niveau + 1)
					Interface.Notifier(
						`⚙ Mode performance {if niveau == 1 then "léger" else "minimal"} activé pour garder le jeu fluide (F7 pour changer)`,
						"info"
					)
				end
			else
				lents = 0
			end
		end
	end)
end

function Performance.Changer()
	local i = table.find(MODES, mode) or 1
	mode = MODES[i % #MODES + 1]
	if mode == "normal" or mode == "auto" then
		appliquer(0)
	elseif mode == "leger" then
		appliquer(1)
	else
		appliquer(2)
	end
	Interface.Notifier(`⚙ Graphismes : {NOMS[mode]} (F7)`, "info")
end

function Performance.Demarrer()
	surveiller()
	workspace.DescendantAdded:Connect(function(d)
		if niveau >= 2 then
			couper(d, true)
		end
	end)
	UserInputService.InputBegan:Connect(function(input, traite)
		if not traite and input.KeyCode == Enum.KeyCode.F7 then
			Performance.Changer()
		end
	end)
end

function Performance.Niveau(): number
	return niveau
end

return Performance
