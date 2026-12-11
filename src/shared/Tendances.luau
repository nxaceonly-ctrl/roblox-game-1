--!strict
-- Les tendances du jour : deux formats en hausse, un en baisse, et un sujet dont tout le monde parle.
-- Elles changent chaque jour (même tirage côté serveur et côté téléphone).

local Formats = require(script.Parent.Formats)

export type Sujet = { Id: string, Nom: string, Mot: string, Formats: { string } }
export type DuJour = { Hausse: { string }, Baisse: string, Sujet: Sujet }

local SUJETS: { Sujet } = {
	{
		Id = "pluie",
		Nom = "La tempête de la semaine",
		Mot = "Tempête",
		Formats = { "vlog", "short", "asmr", "reaction" },
	},
	{ Id = "rentree", Nom = "La rentrée", Mot = "Rentrée", Formats = { "tuto", "short", "vlog", "unboxing" } },
	{ Id = "chat", Nom = "Les chats qui font peur aux concombres", Mot = "Chats", Formats = { "reaction", "short" } },
	{ Id = "pates", Nom = "Les pâtes à la poêle", Mot = "Pâtes", Formats = { "cuisine", "short", "reaction" } },
	{
		Id = "jeu",
		Nom = "Le nouveau jeu Royaume Cube",
		Mot = "RoyaumeCube",
		Formats = { "gaming", "reaction", "tuto" },
	},
	{ Id = "defi", Nom = "Le défi du silence", Mot = "DéfiSilence", Formats = { "defi24h", "short", "asmr" } },
	{ Id = "marche", Nom = "Le grand marché du samedi", Mot = "Marché", Formats = { "vlog", "cuisine" } },
	{ Id = "setup", Nom = "Les setups tout blancs", Mot = "SetupBlanc", Formats = { "unboxing", "tuto", "short" } },
	{ Id = "basket", Nom = "Le tournoi de basket de rue", Mot = "Basket", Formats = { "vlog", "defi24h", "short" } },
	{ Id = "dodo", Nom = "Dormir 12 heures par nuit", Mot = "Sommeil", Formats = { "asmr", "tuto", "short" } },
	{ Id = "glace", Nom = "La glace au pesto", Mot = "GlacePesto", Formats = { "cuisine", "reaction", "vlog" } },
	{ Id = "speedrun", Nom = "Le speedrun en 4 minutes", Mot = "Speedrun", Formats = { "gaming", "reaction" } },
}

local Tendances = {}
Tendances.Sujets = SUJETS

function Tendances.DuJour(jour: number): DuJour
	local r = Random.new(jour * 7919 + 13)
	local ids = {}
	for _, f in Formats.Liste do
		table.insert(ids, f.Id)
	end
	local function tirer(): string
		local i = r:NextInteger(1, #ids)
		local id = ids[i]
		table.remove(ids, i)
		return id
	end
	local hausse = { tirer(), tirer() }
	local baisse = tirer()
	return { Hausse = hausse, Baisse = baisse, Sujet = SUJETS[r:NextInteger(1, #SUJETS)] }
end

-- Multiplicateur de vues d'un format ce jour-là
function Tendances.Mult(jour: number, formatId: string): number
	local t = Tendances.DuJour(jour)
	if table.find(t.Hausse, formatId) then
		return 1.5
	elseif t.Baisse == formatId then
		return 0.7
	end
	return 1
end

return Tendances
