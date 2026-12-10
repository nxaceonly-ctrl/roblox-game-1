--!strict
-- Outils de détection partagés par les gardes et les caméras.

local Workspace = game:GetService("Workspace")

export type Cible = {
	Joueur: Player,
	Personnage: Model,
	Racine: BasePart,
	Tete: BasePart,
	PorteUnSac: boolean,
	Infiltre: boolean,
}

local Vision = {}

local parametres = RaycastParams.new()
parametres.FilterType = Enum.RaycastFilterType.Exclude

local function voitLaPartie(origine: Vector3, partie: BasePart, personnage: Model, ignorer: { Instance }): boolean
	parametres.FilterDescendantsInstances = ignorer
	local resultat = Workspace:Raycast(origine, partie.Position - origine, parametres)
	return resultat == nil or resultat.Instance:IsDescendantOf(personnage)
end

-- Renvoie (vu, distance). « direction » doit être un vecteur unitaire.
function Vision.voit(
	origine: Vector3,
	direction: Vector3,
	angleVue: number,
	portee: number,
	cible: Cible,
	ignorer: { Instance }
): (boolean, number)
	local vers = cible.Racine.Position - origine
	local distance = vers.Magnitude
	if distance > portee or distance < 0.01 then
		return false, distance
	end
	local angle = math.deg(math.acos(math.clamp(direction:Dot(vers.Unit), -1, 1)))
	if angle > angleVue / 2 then
		return false, distance
	end
	-- On regarde la tête puis le corps : il suffit de voir l'un des deux.
	if voitLaPartie(origine, cible.Tete, cible.Personnage, ignorer) then
		return true, distance
	end
	return voitLaPartie(origine, cible.Racine, cible.Personnage, ignorer), distance
end

-- Voit-on une pièce (ex. un garde assommé) depuis ce point ?
function Vision.voitPartie(
	origine: Vector3,
	direction: Vector3,
	angleVue: number,
	portee: number,
	partie: BasePart,
	ignorer: { Instance }
): boolean
	local vers = partie.Position - origine
	local distance = vers.Magnitude
	if distance > portee or distance < 0.01 then
		return false
	end
	if math.deg(math.acos(math.clamp(direction:Dot(vers.Unit), -1, 1))) > angleVue / 2 then
		return false
	end
	local modele = partie:FindFirstAncestorOfClass("Model")
	local liste = table.clone(ignorer)
	if modele then
		table.insert(liste, modele)
	end
	parametres.FilterDescendantsInstances = liste
	return Workspace:Raycast(origine, vers, parametres) == nil
end

return Vision
