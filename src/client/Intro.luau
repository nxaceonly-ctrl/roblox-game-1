--!strict
-- L'intro de la première partie : les parents partent, l'appart est vide, la lettre sur la table.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Interface = require(script.Parent.Interface)

local joueur = Players.LocalPlayer

local Intro = {}

local function controles(actives: boolean)
	local ok, module = pcall(function()
		return require(joueur:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: ModuleScript) :: any
	end)
	if ok and module then
		local c = module:GetControls()
		if actives then
			c:Enable()
		else
			c:Disable()
		end
	end
end

local function filmer(camera: Camera, depuis: Vector3, vers: Vector3)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(depuis, vers)
end

function Intro.Jouer()
	local camera = workspace.CurrentCamera
	controles(false)
	Interface.Fondu(true, 0.01)
	Interface.TexteNoir("Ce matin-là, tes parents partent vivre au soleil.", 2.6)

	-- Plan 1 : la rue, la voiture chargée devant l'immeuble
	filmer(camera, Vector3.new(-28, 10, 6), Vector3.new(4, 4, -6))
	Interface.Fondu(false, 1)
	local voiture = workspace:FindFirstChild("VoitureParents", true) :: Model?
	Interface.SousTitre("Maman : « Prends soin de l'appart, mon grand ! »", 2.6)
	Interface.SousTitre("Papa : « Et lance enfin cette chaîne dont tu parles tout le temps ! »", 2.8)

	if voiture then
		local depart = voiture:GetPivot()
		local t0 = os.clock()
		local connexion = RunService.RenderStepped:Connect(function()
			local t = os.clock() - t0
			voiture:PivotTo(depart + Vector3.new(t * t * 6, 0, 0))
		end)
		Interface.SousTitre("Et la voiture disparaît au bout de la rue.", 3.2)
		connexion:Disconnect()
	end

	-- Plan 2 : l'appart vide
	Interface.Fondu(true, 0.8)
	filmer(camera, Vector3.new(4, 9, -10), Vector3.new(-12, 3, -32))
	Interface.Fondu(false, 1)
	Interface.SousTitre("L'appart est presque vide. Un matelas, une vieille télé, une lampe qui clignote…", 3.2)
	Interface.SousTitre("…et une lettre sur la table.", 2)

	Interface.Lettre():Wait()

	camera.CameraType = Enum.CameraType.Custom
	local personnage = joueur.Character
	if personnage then
		local humanoide = personnage:FindFirstChildOfClass("Humanoid")
		if humanoide then
			camera.CameraSubject = humanoide
		end
	end
	controles(true)
end

return Intro
