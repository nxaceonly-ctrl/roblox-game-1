--!strict
-- Anti-triche côté serveur.
--  · Limites de débit : chaque RemoteEvent a un nombre d'appels autorisés par seconde, par joueur.
--    Au-delà, l'appel est ignoré (et noté si le joueur insiste : un client normal n'en fait jamais autant).
--  · Contrôle de vraisemblance : entre deux sauvegardes, les gains (argent, abonnés, vues) ne peuvent pas
--    dépasser ce que le jeu peut donner. Sinon : alerte. À 3 alertes, le joueur est retiré du classement
--    (sa partie n'est pas touchée). Le panneau de test (F8) permet de lever l'exclusion.

local Players = game:GetService("Players")

local Securite = {}

type Seau = { Jetons: number, Dernier: number, Rejets: number }

local seaux: { [Player]: { [string]: Seau } } = {}
local reperes: { [Player]: { Jour: number, Argent: number, Abonnes: number, Vues: number, Temps: number } } = {}
local journal: { string } = {} -- alertes de ce serveur (pour le panneau de test)

local ALERTES_EXCLUSION = 3

local function noter(texte: string)
	table.insert(journal, 1, os.date("!%H:%M:%S", os.time()) .. "  " .. texte)
	while #journal > 40 do
		table.remove(journal)
	end
	warn("[Sécurité] " .. texte)
end

-- Renvoie true si l'appel est autorisé. max = appels par seconde (rafale autorisée : 2 × max).
function Securite.Limite(joueur: Player, canal: string, max: number): boolean
	local parJoueur = seaux[joueur]
	if not parJoueur then
		parJoueur = {}
		seaux[joueur] = parJoueur
	end
	local s = parJoueur[canal]
	local maintenant = os.clock()
	if not s then
		s = { Jetons = max * 2, Dernier = maintenant, Rejets = 0 }
		parJoueur[canal] = s
	end
	s.Jetons = math.min(max * 2, s.Jetons + (maintenant - s.Dernier) * max)
	s.Dernier = maintenant
	if s.Jetons < 1 then
		s.Rejets += 1
		if s.Rejets == 50 then
			noter(`{joueur.Name} spamme « {canal} » (50 appels refusés)`)
		end
		return false
	end
	s.Jetons -= 1
	return true
end

-- Enveloppe une fonction OnServerEvent avec une limite de débit et un pcall
function Securite.Garde<A...>(canal: string, max: number, fn: (Player, A...) -> ()): (Player, A...) -> ()
	return function(joueur: Player, ...: A...)
		if not Securite.Limite(joueur, canal, max) then
			return
		end
		local ok, erreur = pcall(fn :: any, joueur, ...)
		if not ok then
			warn(`[Sécurité] erreur dans « {canal} » ({joueur.Name}) :`, erreur)
		end
	end
end

-- Oublie les gains en cours (après une action de test, un achat Robux…)
function Securite.Recaler(joueur: Player, p: any)
	reperes[joueur] = {
		Jour = p.Jour,
		Argent = p.Argent + p.Livret,
		Abonnes = p.Abonnes,
		Vues = p.VuesTotales,
		Temps = os.clock(),
	}
end

function Securite.Alerter(joueur: Player, p: any, raison: string)
	local s = p.Securite
	s.Alertes += 1
	table.insert(s.Notes, 1, `{os.date("!%d/%m %H:%M", os.time())} {raison}`)
	while #s.Notes > 10 do
		table.remove(s.Notes)
	end
	if s.Alertes >= ALERTES_EXCLUSION and not s.Exclu then
		s.Exclu = true
		noter(`{joueur.Name} ({joueur.UserId}) retiré du classement après {s.Alertes} alertes`)
	end
	noter(`{joueur.Name} : {raison}`)
end

-- Plafonds absolus : au-delà, c'est forcément de la triche
local PLAFONDS: { [string]: number } = { Argent = 5e10, Abonnes = 2e9, VuesTotales = 1e12, MeilleureVideo = 5e10 }

-- Vérifie les gains depuis le dernier contrôle. Appelé avant chaque sauvegarde.
function Securite.Verifier(joueur: Player, p: any)
	for champ, max in PLAFONDS do
		local v = p[champ]
		if type(v) ~= "number" or v ~= v or v > max then
			Securite.Alerter(joueur, p, `{champ} impossible ({v})`)
			p[champ] = if type(v) == "number" and v == v then math.min(v, max) else 0
		end
	end
	local r = reperes[joueur]
	if r then
		local nuits = math.max(0, p.Jour - r.Jour)
		local minutes = math.max(1, (os.clock() - r.Temps) / 60)
		-- ce que le jeu peut donner, très large : une nuit peut faire exploser une vidéo (buzz ×10)
		local maxAbonnes = 20000 * minutes + nuits * math.max(100000, r.Abonnes * 4)
		local maxArgent = 25000 * minutes + nuits * math.max(200000, r.Vues * 0.5)
		local gainAbonnes = p.Abonnes - r.Abonnes
		local gainArgent = (p.Argent + p.Livret) - r.Argent
		if gainAbonnes > maxAbonnes then
			Securite.Alerter(joueur, p, `+{math.floor(gainAbonnes)} abonnés en {math.floor(minutes)} min`)
		end
		if gainArgent > maxArgent then
			Securite.Alerter(joueur, p, `+{math.floor(gainArgent)} € en {math.floor(minutes)} min`)
		end
	end
	Securite.Recaler(joueur, p)
end

function Securite.Exclu(p: any): boolean
	return p.Securite.Exclu == true
end

function Securite.Pardonner(p: any)
	p.Securite.Alertes = 0
	p.Securite.Exclu = false
	table.insert(p.Securite.Notes, 1, `{os.date("!%d/%m %H:%M", os.time())} alertes effacées (panneau de test)`)
end

function Securite.Journal(): { string }
	return journal
end

Players.PlayerRemoving:Connect(function(joueur)
	seaux[joueur] = nil
	reperes[joueur] = nil
end)

return Securite
