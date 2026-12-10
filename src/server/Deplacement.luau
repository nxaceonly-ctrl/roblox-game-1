--!strict
-- Déplacement des personnages non joueurs (gardes, civils) : ligne droite ou chemin
-- calculé par PathfindingService pour contourner les murs.

local PathfindingService = game:GetService("PathfindingService")

export type Agent = {
	Position: Vector3,
	Regard: Vector3,
	Chemin: { Vector3 },
	IndexChemin: number,
	DestinationChemin: Vector3?,
	CalculEnCours: boolean,
	ProchainCalcul: number,
}

local Deplacement = {}

local horloge = 0

function Deplacement.avancerHorloge(dt: number)
	horloge += dt
end

function Deplacement.horloge(): number
	return horloge
end

function Deplacement.nouvelAgent(position: Vector3, regard: Vector3): Agent
	return {
		Position = position,
		Regard = regard,
		Chemin = {},
		IndexChemin = 1,
		DestinationChemin = nil,
		CalculEnCours = false,
		ProchainCalcul = 0,
	}
end

function Deplacement.aplatir(v: Vector3): Vector3
	local plat = Vector3.new(v.X, 0, v.Z)
	return if plat.Magnitude > 0.001 then plat.Unit else Vector3.new(0, 0, -1)
end

function Deplacement.distancePlate(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

function Deplacement.oublierChemin(a: Agent)
	a.Chemin = {}
	a.IndexChemin = 1
	a.DestinationChemin = nil
	a.ProchainCalcul = 0
end

function Deplacement.tourner(a: Agent, direction: Vector3, dt: number, vitesse: number)
	local voulu = Deplacement.aplatir(direction)
	local regard = a.Regard:Lerp(voulu, math.min(1, dt * vitesse))
	a.Regard = if regard.Magnitude < 0.01 then voulu else Deplacement.aplatir(regard)
end

-- Avance en ligne droite vers un point. Renvoie true une fois arrivé.
function Deplacement.avancerVers(a: Agent, point: Vector3, vitesse: number, dt: number): boolean
	local vers = Vector3.new(point.X - a.Position.X, 0, point.Z - a.Position.Z)
	local distance = vers.Magnitude
	if distance < 0.3 then
		return true
	end
	a.Position += vers.Unit * math.min(vitesse * dt, distance)
	Deplacement.tourner(a, vers, dt, 8)
	return false
end

local function calculerChemin(a: Agent, destination: Vector3)
	if a.CalculEnCours or horloge < a.ProchainCalcul then
		return
	end
	a.CalculEnCours = true
	a.ProchainCalcul = horloge + 0.6
	local depart = a.Position
	task.spawn(function()
		local chemin = PathfindingService:CreatePath({
			AgentRadius = 1.5,
			AgentHeight = 6,
			AgentCanJump = false,
			WaypointSpacing = 4,
		})
		local ok = pcall(function()
			chemin:ComputeAsync(depart + Vector3.new(0, 2, 0), destination + Vector3.new(0, 2, 0))
		end)
		a.CalculEnCours = false
		if ok and chemin.Status == Enum.PathStatus.Success then
			local points = {}
			for _, w in chemin:GetWaypoints() do
				table.insert(points, Vector3.new(w.Position.X, a.Position.Y, w.Position.Z))
			end
			a.Chemin = points
			a.IndexChemin = math.min(2, #points)
			a.DestinationChemin = destination
		end
	end)
end

-- Se déplace vers une destination en contournant les murs. Renvoie true une fois arrivé.
function Deplacement.allerVers(a: Agent, destination: Vector3, vitesse: number, dt: number): boolean
	if Deplacement.distancePlate(a.Position, destination) < 1.5 then
		return true
	end
	local dest = a.DestinationChemin
	if not dest or Deplacement.distancePlate(dest, destination) > 3 or a.IndexChemin > #a.Chemin then
		calculerChemin(a, destination)
	end
	local point = a.Chemin[a.IndexChemin]
	if point and a.DestinationChemin then
		if Deplacement.avancerVers(a, point, vitesse, dt) then
			a.IndexChemin += 1
		end
	end
	return false
end

return Deplacement
