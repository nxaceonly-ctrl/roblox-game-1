--!strict
-- Pseudos et petites phrases du public (chat des lives, commentaires, fans).

local Pseudos = {}

local DEBUTS = {
	"Pixel",
	"Kiwi",
	"Nuage",
	"Turbo",
	"Mimi",
	"Zébu",
	"Crevette",
	"Lune",
	"Patate",
	"Ninja",
	"Banane",
	"Météo",
	"Croissant",
	"Panda",
	"Fusée",
	"Choco",
	"Loutre",
	"Biscotte",
	"Comète",
	"Tartine",
	"Hibou",
	"Glaçon",
	"Sushi",
	"Raton",
}
local FINS =
	{ "Gamer", "Fan", "77", "_off", "Doux", "Rapide", "TV", "2012", "Mystère", "Lol", "Pro", "Zen", "XD", "42" }

function Pseudos.Au(r: Random?): string
	local rnd = r or Random.new()
	return DEBUTS[rnd:NextInteger(1, #DEBUTS)] .. FINS[rnd:NextInteger(1, #FINS)]
end

-- messages de remplissage du chat pendant un live
Pseudos.Chat = {
	"salut !!",
	"première fois que je viens",
	"trop bien le live",
	"😂😂😂",
	"GG",
	"on t'aime",
	"c'est quoi ta config ?",
	"le son est nickel",
	"tu peux dire bonjour à ma sœur ?",
	"hype",
	"ahah",
	"j'adore ta chaîne",
	"❤❤❤",
	"tu fais un live demain ?",
	"mdr",
	"trop fort",
	"le setup est stylé",
	"bonsoir tout le monde",
	"👋",
	"ça commence quand ?",
	"tu as vu la dernière vidéo de Max ?",
	"j'ai partagé le live",
	"allez allez",
	"c'est l'heure du goûter",
	"W",
	"incroyable",
}

-- messages de trolls (à modérer)
Pseudos.Trolls = {
	"NUL NUL NUL NUL",
	"va te coucher",
	"clique ici abonnés gratuits >>> lien",
	"ta chaîne est morte",
	"SPAAAAM SPAAAM",
	"personne te regarde",
	"achète des vues sur mon site",
	"boring",
	"zzzzzzz",
	"t'es qu'une copie de Kévin Buzz",
}

return Pseudos
