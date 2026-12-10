--!strict
-- Joue un son 3D à un endroit, si son identifiant est rempli dans Config.Sons.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local Sons = {}

function Sons.jouer(nom: string, position: Vector3, volume: number?)
	local id = (Config.Sons :: { [string]: string })[nom]
	if not id or id == "" then
		return
	end
	local support = Instance.new("Part")
	support.Anchored = true
	support.CanCollide = false
	support.CanQuery = false
	support.Transparency = 1
	support.Size = Vector3.one
	support.Position = position
	support.Parent = Workspace
	local son = Instance.new("Sound")
	son.SoundId = if string.find(id, "://") then id else `rbxassetid://{id}`
	son.Volume = volume or 1
	son.RollOffMaxDistance = 200
	son.Parent = support
	son:Play()
	Debris:AddItem(support, 10)
end

return Sons
