--!strict
-- La jauge d'alarme : 0 à 100, trois niveaux.
--   Calme      : personne ne se doute de rien.
--   Suspicion  : un garde ou une caméra a vu quelque chose. La jauge redescend si on se cache.
--   Alerte     : l'alarme sonne, la police est en route. On ne revient plus en arrière.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Reseau = require(script.Parent.Reseau)

export type Niveau = "Calme" | "Suspicion" | "Alerte"

local Alarme = {}

local valeur = 0
local niveau: Niveau = "Calme"
local vuCetteFrame = false
local auDeclenchement: { (raison: string) -> () } = {}

local function publier()
	Reseau.definir("Alarme", math.floor(valeur + 0.5))
	Reseau.definir("NiveauAlarme", niveau)
end

local function calculerNiveau(raison: string)
	if niveau == "Alerte" then
		return
	end
	local ancien: string = niveau
	local nouveau: string = if valeur >= Config.Alarme.SeuilAlerte
		then "Alerte"
		elseif valeur >= Config.Alarme.SeuilSuspicion then "Suspicion"
		else "Calme"
	if nouveau == ancien then
		return
	end
	niveau = nouveau :: Niveau
	if nouveau == "Alerte" then
		valeur = 100
		Reseau.notifierTous(`ALERTE ! {raison}`, Color3.fromRGB(255, 70, 70))
		for _, f in auDeclenchement do
			task.spawn(f, raison)
		end
	elseif nouveau == "Suspicion" then
		Reseau.notifierTous(`Suspicion : {raison}`, Color3.fromRGB(255, 180, 60))
	end
end

function Alarme.reinitialiser()
	valeur = 0
	niveau = "Calme"
	vuCetteFrame = false
	publier()
end

function Alarme.niveau(): Niveau
	return niveau
end

function Alarme.enAlerte(): boolean
	return niveau == "Alerte"
end

-- Ajoute de la suspicion (ex. bruit, mauvais code).
function Alarme.ajouter(montant: number, raison: string)
	if niveau == "Alerte" then
		return
	end
	valeur = math.clamp(valeur + montant, 0, 100)
	calculerNiveau(raison)
	publier()
end

-- Appelé chaque frame par un garde ou une caméra qui voit un joueur suspect.
function Alarme.vu(montantParSeconde: number, dt: number, raison: string)
	vuCetteFrame = true
	Alarme.ajouter(montantParSeconde * dt, raison)
end

-- Déclenche l'alerte immédiatement (ex. explosion).
function Alarme.declencher(raison: string)
	if niveau == "Alerte" then
		return
	end
	valeur = 100
	calculerNiveau(raison)
	publier()
end

-- À appeler une fois par frame, après les gardes et les caméras.
function Alarme.mettreAJour(dt: number)
	if not vuCetteFrame and niveau ~= "Alerte" and valeur > 0 then
		valeur = math.max(0, valeur - Config.Alarme.BaisseParSeconde * dt)
		calculerNiveau("")
		publier()
	end
	vuCetteFrame = false
end

function Alarme.quandAlerte(f: (raison: string) -> ())
	table.insert(auDeclenchement, f)
end

return Alarme
