--!strict
-- Les rôles et leur répartition selon le nombre de joueurs.
-- 3 joueurs = Hacker, Voleur, Guetteur ; chaque joueur en plus ajoute un rôle, jusqu'à 8.

export type RoleId = string

export type InfoRole = {
	Nom: string,
	Couleur: Color3,
	Mission: string,
	Capacite: string,
	Limite: string,
	Touche: string?,
}

local Roles = {}

Roles.Infos = {
	Hacker = {
		Nom = "Hacker",
		Couleur = Color3.fromRGB(80, 200, 255),
		Mission = "Pirate le système depuis la salle de sécurité pour couper les caméras.",
		Capacite = "Voit toutes les caméras à travers les murs. Le piratage lui donne le code du coffre.",
		Limite = "Seul lui connaît le code : il doit le dire au voleur.",
	},
	Voleur = {
		Nom = "Voleur",
		Couleur = Color3.fromRGB(255, 200, 60),
		Mission = "Casse les vitrines, ouvre le coffre et sort le butin.",
		Capacite = "Voit le butin à travers les murs, casse plus vite et porte mieux les sacs.",
		Limite = "Il lui faut le code du hacker pour ouvrir le coffre.",
	},
	Guetteur = {
		Nom = "Guetteur",
		Couleur = Color3.fromRGB(255, 110, 90),
		Mission = "Surveille les gardes et préviens l'équipe.",
		Capacite = "Voit les gardes à travers les murs et peut les marquer pour toute l'équipe.",
		Limite = "Son info ne sert que s'il la partage.",
		Touche = "F : marquer le garde visé",
	},
	Chauffeur = {
		Nom = "Chauffeur",
		Couleur = Color3.fromRGB(140, 230, 120),
		Mission = "Garde le camion prêt et donne le signal du départ.",
		Capacite = "Lui seul peut démarrer le camion de fuite.",
		Limite = "Sans lui au camion, personne ne part.",
	},
	Artificier = {
		Nom = "Artificier",
		Couleur = Color3.fromRGB(255, 140, 40),
		Mission = "Fait sauter le coffre si le code manque.",
		Capacite = "Peut poser une charge sur la porte du coffre.",
		Limite = "L'explosion déclenche l'alarme tout de suite.",
	},
	Infiltre = {
		Nom = "Infiltré",
		Couleur = Color3.fromRGB(200, 160, 255),
		Mission = "Passe devant les gardes pour ouvrir la voie.",
		Capacite = "Les gardes et les civils ne se méfient pas de lui (les caméras, si).",
		Limite = "Avec un sac de butin, il redevient suspect.",
	},
	Medecin = {
		Nom = "Médecin",
		Couleur = Color3.fromRGB(255, 255, 255),
		Mission = "Garde l'équipe debout.",
		Capacite = "Relève les joueurs à terre 3 fois plus vite et les soigne entièrement.",
		Limite = "Il ne peut pas se relever lui-même.",
	},
	TireurElite = {
		Nom = "Tireur d'élite",
		Couleur = Color3.fromRGB(255, 80, 160),
		Mission = "Couvre l'équipe de loin.",
		Capacite = "Peut marquer les gardes, comme le guetteur.",
		Limite = "Il voit moins bien les gardes à travers les murs que le guetteur.",
		Touche = "F : marquer le garde visé",
	},
} :: { [RoleId]: InfoRole }

-- Rôles présents pour chaque taille d'équipe (dans l'ordre d'attribution).
Roles.ParNombre = {
	[3] = { "Hacker", "Voleur", "Guetteur" },
	[4] = { "Hacker", "Voleur", "Guetteur", "Chauffeur" },
	[5] = { "Hacker", "Voleur", "Guetteur", "Chauffeur", "Artificier" },
	[6] = { "Hacker", "Voleur", "Guetteur", "Chauffeur", "Artificier", "Infiltre" },
	[7] = { "Hacker", "Voleur", "Guetteur", "Chauffeur", "Artificier", "Infiltre", "Medecin" },
	[8] = { "Hacker", "Voleur", "Guetteur", "Chauffeur", "Artificier", "Infiltre", "Medecin", "TireurElite" },
} :: { [number]: { RoleId } }

-- Nom affiché : de 3 à 7 joueurs le guetteur est aussi le tireur ; à 8 les deux sont séparés.
function Roles.nomAffiche(role: RoleId, nbJoueurs: number): string
	if role == "Guetteur" and nbJoueurs < 8 then
		return "Guetteur / Tireur"
	end
	local info = Roles.Infos[role]
	return if info then info.Nom else role
end

-- Renvoie, pour chaque joueur (dans l'ordre donné), la liste de ses rôles.
-- À 3 joueurs ou plus : un rôle chacun. En dessous (test dans Studio seulement), on cumule les rôles de base.
function Roles.repartir(nbJoueurs: number): { { RoleId } }
	if nbJoueurs <= 0 then
		return {}
	elseif nbJoueurs == 1 then
		return { { "Hacker", "Voleur", "Guetteur" } }
	elseif nbJoueurs == 2 then
		return { { "Hacker", "Guetteur" }, { "Voleur" } }
	end

	local liste = Roles.ParNombre[math.min(nbJoueurs, 8)]
	local resultat = {}
	for i = 1, nbJoueurs do
		resultat[i] = { liste[i] }
	end
	return resultat
end

-- Rôles d'un joueur, lus depuis son attribut « Roles » (ex. "Hacker,Guetteur").
function Roles.duJoueur(joueur: Player): { RoleId }
	local texte = joueur:GetAttribute("Roles")
	if typeof(texte) ~= "string" or texte == "" then
		return {}
	end
	return string.split(texte, ",")
end

function Roles.aLeRole(joueur: Player, role: RoleId): boolean
	return table.find(Roles.duJoueur(joueur), role) ~= nil
end

return Roles
