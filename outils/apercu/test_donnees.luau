local H = require("./harness")
-- faux DataStore en mémoire
local donnees = {}
local serde = require("@lune/serde")
local function copie(v) if v == nil then return nil end return serde.decode("json", serde.encode("json", v)) end
local function store(nom)
	donnees[nom] = donnees[nom] or {}
	local t = donnees[nom]
	return {
		GetAsync = function(_, k) return t[k] end,
		SetAsync = function(_, k, v) t[k] = copie(v) end,
		UpdateAsync = function(_, k, f) local r = f(copie(t[k])); if r ~= nil then t[k] = copie(r) end; return r end,
	}
end
H.faux.DataStoreService.GetDataStore = function(_, nom) return store(nom) end
local D = H.req(H.SSS.Server.Donnees)
local function check(c, msg) print((c and "OK  " or "FAIL") .. "  " .. msg) end

_G.JOBID = "serveurA"
local p, peut, etat = D.Charger(42)
check(peut and etat == "ok" and p.Jour == 1, "nouvelle partie chargée + verrou A")
check(donnees.ZeroAbonne_v1.joueur_42._Verrou.Job == "serveurA", "verrou posé par A")
p.Abonnes = 500; p.NombreVideos = 3
check(D.Sauvegarder(42, p) == true, "A sauvegarde")
_G.JOBID = "serveurB"
local p2, peut2, etat2 = D.Charger(42)
check(not peut2 and etat2 == "verrouille", "B refusé tant que A tient la partie")
_G.JOBID = "serveurA"
check(D.Sauvegarder(42, p, true) == true, "A libère en partant")
check(donnees.ZeroAbonne_v1.joueur_42._Verrou == nil, "verrou retiré")
_G.JOBID = "serveurB"
local p3, peut3, etat3 = D.Charger(42)
check(peut3 and etat3 == "ok" and p3.Abonnes == 500, "B charge la partie (500 abonnés)")
_G.JOBID = "serveurA"
local ok, raison = D.Sauvegarder(42, p)
check(not ok and raison == "verrou", "A ne peut plus écraser la partie de B")
-- verrou abandonné (serveur planté)
donnees.ZeroAbonne_v1.joueur_42._Verrou.Temps = os.time() - 600
local p4, peut4 = D.Charger(42)
check(peut4 and p4.Abonnes == 500, "verrou vieux de 10 min repris")
-- secours
_G.JOBID = "serveurA"
check(D.Copier(42, p4) == true, "copie de secours 1")
check(D.Copier(42, p4) == false, "pas 2 copies dans la même journée")
p4.Abonnes = 9999
check(D.Copier(42, p4, true) == true, "copie forcée 2")
local copies = D.Copies(42)
check(#copies == 2 and copies[1].Abonnes == 9999, "liste des copies (" .. #copies .. ")")
local c = D.LireCopie(42, 1)
check(c and c.Abonnes == 500, "relire la copie 1")
D.Sauvegarder(42, p4, true)
local ok2 = D.RestaurerHorsLigne(42, 1)
local p5 = D.Charger(42)
check(ok2 and p5.Abonnes == 500, "restauration hors ligne")
-- ancienne sauvegarde sans verrou (v1.2)
donnees.ZeroAbonne_v1.joueur_7 = { Abonnes = 77, Argent = 5, Achats = { Robux = 10 } }
local p6, peut6 = D.Charger(7)
check(peut6 and p6.Abonnes == 77 and p6.Achats.Robux == 10 and #p6.Achats.Journal == 0 and p6.Secours.Slot == 0, "ancienne sauvegarde v1.2 reprise")
