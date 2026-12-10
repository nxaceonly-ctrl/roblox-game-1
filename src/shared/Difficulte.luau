--!strict
-- Difficulté selon la taille de l'équipe (tous les lieux ; banque et casino ajoutent un garde).
-- Plus on est nombreux, plus il y a de gardes et de caméras, moins on a de temps,
-- mais plus le butin rapporte. Chiffres de départ, à équilibrer après les premiers tests.

export type Niveau = {
	Gardes: number,
	Cameras: number,
	DelaiPolice: number, -- secondes entre l'Alerte et l'arrivée de la police
	Multiplicateur: number, -- multiplie la valeur du butin
}

local Difficulte = {}

local TABLE: { [number]: Niveau } = {
	[3] = { Gardes = 3, Cameras = 3, DelaiPolice = 5 * 60, Multiplicateur = 1.0 },
	[4] = { Gardes = 4, Cameras = 4, DelaiPolice = 4 * 60 + 30, Multiplicateur = 1.4 },
	[5] = { Gardes = 5, Cameras = 5, DelaiPolice = 4 * 60, Multiplicateur = 1.8 },
	[6] = { Gardes = 6, Cameras = 6, DelaiPolice = 3 * 60 + 30, Multiplicateur = 2.2 },
	[7] = { Gardes = 7, Cameras = 7, DelaiPolice = 3 * 60, Multiplicateur = 2.6 },
	[8] = { Gardes = 8, Cameras = 8, DelaiPolice = 2 * 60 + 30, Multiplicateur = 3.0 },
}

function Difficulte.pour(nbJoueurs: number): Niveau
	return TABLE[math.clamp(nbJoueurs, 3, 8)]
end

return Difficulte
