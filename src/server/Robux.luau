--!strict
-- La boutique Robux, côté serveur : achats de produits (ProcessReceipt), pass, VIP, boosts temporaires.
--
-- Règles suivies pour ne jamais perdre ni doubler un achat :
--  · chaque reçu (PurchaseId) n'est accordé qu'une fois : on garde les 100 derniers dans la sauvegarde ;
--  · on accorde, on note le reçu, on SAUVEGARDE, et seulement alors on répond PurchaseGranted ;
--  · si la sauvegarde échoue, on remet tout comme avant et on répond NotProcessedYet : Roblox réessaiera ;
--  · on ne donne jamais rien depuis PromptProductPurchaseFinished (ce n'est pas une preuve d'achat).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Produits = require(ReplicatedStorage.Shared.Produits)
local Catalogue = require(ReplicatedStorage.Shared.Catalogue)
local Niveaux = require(ReplicatedStorage.Shared.Niveaux)
local Grades = require(ReplicatedStorage.Shared.Grades)
local Securite = require(script.Parent.Securite)
local Evenements = require(script.Parent.Evenements)

type Contexte = {
	Partie: (Player) -> any,
	PeutSauver: (Player) -> boolean,
	Sauver: (Player) -> boolean,
	Notifier: (Player, string, string?) -> (),
	EnvoyerEtat: (Player) -> (),
	EnergieMax: (any) -> number,
	Livrer: (Player, any) -> number,
	AfficherCartons: (any) -> (),
	Banque: (any, string, number) -> (),
	Style: (Player) -> (), -- remet à jour titre, aura, traînée
}

local Robux = {}

local ctx: Contexte
local Merci: RemoteEvent

-- ---------------------------------------------------------------- avantages

function Robux.APass(p: any, cle: string): boolean
	return p.Achats.Passes[cle] == true
end

function Robux.NiveauVip(p: any): number
	local n = 0
	for _, pass in Produits.Pass do
		if pass.RangVip and Robux.APass(p, pass.Cle) then
			n = math.max(n, pass.RangVip)
		end
	end
	return n
end

function Robux.Vip(p: any)
	return Produits.Vip[Robux.NiveauVip(p)]
end

function Robux.Express(p: any): boolean
	return Robux.APass(p, "express") or Robux.Vip(p).Express
end

function Robux.EnergieBonus(p: any): number
	return Robux.Vip(p).Energie + (if Robux.APass(p, "endurance") then 30 else 0)
end

-- Boost temporaire actif cette nuit ?
function Robux.Temp(p: any, genre: string): boolean
	local fin = p.Achats.Temp[genre]
	return fin ~= nil and p.Jour < fin
end

-- Multiplicateurs appliqués pendant la nuit
function Robux.MultArgent(p: any): number
	return Robux.Vip(p).Argent
		* (if Robux.APass(p, "argent_x2") then 2 else 1)
		* (if Robux.Temp(p, "argent") then 2 else 1)
end

function Robux.MultAbonnes(p: any): number
	return (if Robux.APass(p, "charisme") then 1.2 else 1) * (if Robux.Temp(p, "abonnes") then 2 else 1)
end

function Robux.MultVues(p: any): number
	return if Robux.Temp(p, "vues") then 1.5 else 1
end

-- Cadeau VIP du matin (appelé une fois le jour passé). Renvoie le montant donné.
function Robux.CadeauDuMatin(p: any): number
	local montant = Robux.Vip(p).Cadeau
	if montant <= 0 or p.Achats.Cadeau >= p.Jour then
		return 0
	end
	p.Achats.Cadeau = p.Jour
	p.Argent += montant
	ctx.Banque(p, "Cadeau VIP du matin", montant)
	return montant
end

local function offreDebutDispo(p: any): boolean
	return not p.Achats.Packs.pack_debut and os.time() - p.Achats.Debut < Produits.DureeDebut
end

-- Le format que le joueur publie le plus, et les articles qui vont avec
local PACK_FORMAT: { [string]: string } = {
	gaming = "pack_gamer",
	reaction = "pack_gamer",
	asmr = "pack_gamer",
	tuto = "pack_gamer",
	vlog = "pack_vlog",
	cuisine = "pack_vlog",
	defi24h = "pack_vlog",
	roomtour = "pack_vlog",
	unboxing = "pack_vlog",
	short = "pack_vlog",
	live = "pack_streamer",
}

local function formatPrefere(p: any): (string?, number)
	local meilleur: string? = nil
	local n = 0
	for cle, v in p.Stats do
		if string.sub(cle, 1, 2) == "f_" and v > n then
			meilleur, n = string.sub(cle, 3), v
		end
	end
	local lives = p.Lives and p.Lives.Nombre or 0
	if lives > n then
		meilleur, n = "live", lives
	end
	return meilleur, n
end

local function recommandations(p: any): (string?, { string })
	local format = formatPrefere(p)
	local liste = {}
	local function ajouter(cle: string)
		local d = Produits.ParCle(cle)
		if d and not table.find(liste, cle) and not (d.Unique and p.Achats.Packs[Produits.CleUnique(d)]) then
			table.insert(liste, cle)
		end
	end
	if Niveaux.Pour(p.Abonnes).Numero >= 7 then
		ajouter("pack_pro")
	end
	if format and PACK_FORMAT[format] then
		ajouter(PACK_FORMAT[format])
	end
	-- beaucoup de vidéos : le boost de vues ; des lives : l'énergie ; sinon l'inspiration
	if format == "live" then
		ajouter("energie")
	elseif p.NombreVideos >= 10 then
		ajouter("temp_vues")
	else
		ajouter("idees")
	end
	ajouter("viral")
	while #liste > 3 do
		table.remove(liste)
	end
	return format, liste
end

-- la saison en cours (packs de saison) et le temps qu'il reste, en secondes
local function saisonId(): string
	local s = Evenements.SaisonActive()
	return if s then s.Id else ""
end

local function finSaison(): number
	local s = Evenements.SaisonActive()
	if not s then
		return 0
	end
	local d = os.date("!*t") :: any
	local annee = d.year
	if s.Fin[1] < d.month then
		annee += 1
	end
	local fin = os.time({ year = annee, month = s.Fin[1], day = s.Fin[2], hour = 23, min = 59, sec = 59 })
	-- os.time lit la date en heure locale du serveur : les serveurs Roblox sont en UTC
	return math.max(0, fin - os.time())
end

function Robux.EtatClient(p: any): any
	local temp = {}
	for genre in Produits.Temporaires do
		local fin = p.Achats.Temp[genre]
		temp[genre] = if fin and fin > p.Jour then fin - p.Jour else 0
	end
	local jourUtc = os.time() // 86400
	return {
		Passes = p.Achats.Passes,
		Packs = p.Achats.Packs,
		Viral = p.Achats.Viral,
		Idees = p.Achats.Idees,
		Temp = temp,
		Vip = Robux.NiveauVip(p),
		Debut = if offreDebutDispo(p) then Produits.DureeDebut - (os.time() - p.Achats.Debut) else 0,
		-- secondes restantes de la promo du starter (0 : finie ou déjà pris)
		Starter = if not p.Achats.Packs.starter and os.time() - p.Achats.Debut < Produits.DureeStarter
			then Produits.DureeStarter - (os.time() - p.Achats.Debut)
			else 0,
		Offres = Produits.OffresDuJour(jourUtc, Niveaux.Pour(p.Abonnes).Numero),
		Palier = Grades.Pour(p.Abonnes).Nom,
		FinOffres = 86400 - os.time() % 86400,
		Journal = p.Achats.Journal,
		Format = (recommandations(p)),
		Recommandes = select(2, recommandations(p)),
		Depense = p.Achats.Robux,
		Saison = saisonId(),
		FinSaison = finSaison(),
	}
end

-- ---------------------------------------------------------------- produits

-- Objets du magasin offerts : livrés tout de suite, ou remboursés si on a déjà aussi bien
local function donnerObjets(p: any, ids: { string }): (number, number)
	local livres, rembourse = 0, 0
	for _, id in ids do
		local o = Catalogue.Obtenir(id)
		if o then
			local deja = table.find(p.Possedes, id) or table.find(p.Cartons, id)
			local mieux = o.Categorie ~= "Meuble" and Catalogue.MeilleureGamme(p.Possedes, o.Categorie) >= o.Gamme
			if deja or mieux then
				rembourse += o.Prix
			else
				-- s'il était commandé, on l'enlève des commandes : il arrive tout de suite
				for i, c in p.Commandes do
					if c.Id == id then
						table.remove(p.Commandes, i)
						break
					end
				end
				table.insert(p.Cartons, id)
				livres += 1
			end
		end
	end
	if rembourse > 0 then
		p.Argent += rembourse
	end
	return livres, rembourse
end

local function ajouterTemp(p: any, temp: { [string]: number })
	for genre, nuits in temp do
		local fin = p.Achats.Temp[genre] or 0
		p.Achats.Temp[genre] = math.max(fin, p.Jour) + nuits
	end
end

-- Photo de ce que l'achat peut changer, pour tout remettre si la sauvegarde échoue
local function photo(p: any): () -> ()
	local a = p.Achats
	local avant = {
		Argent = p.Argent,
		Energie = p.Energie,
		Faim = p.Faim,
		Hygiene = p.Hygiene,
		Cartons = table.clone(p.Cartons),
		Commandes = table.clone(p.Commandes),
		Themes = table.clone(p.Themes),
		Banque = table.clone(p.Banque),
		Viral = a.Viral,
		Idees = a.Idees,
		Temp = table.clone(a.Temp),
		Packs = table.clone(a.Packs),
		Robux = a.Robux,
	}
	return function()
		p.Argent = avant.Argent
		p.Energie = avant.Energie
		p.Faim = avant.Faim
		p.Hygiene = avant.Hygiene
		p.Cartons = avant.Cartons
		p.Commandes = avant.Commandes
		p.Themes = avant.Themes
		p.Banque = avant.Banque
		a.Viral = avant.Viral
		a.Idees = avant.Idees
		a.Temp = avant.Temp
		a.Packs = avant.Packs
		a.Robux = avant.Robux
	end
end

-- Donne le produit et renvoie le texte de remerciement
local function accorder(joueur: Player, p: any, d: Produits.Developpeur): string
	local details = {}
	if d.Cle == "energie" then
		p.Energie = ctx.EnergieMax(p)
	elseif d.Cle == "repas" then
		p.Faim = 100
		p.Hygiene = 100
		p.Energie = math.min(ctx.EnergieMax(p), p.Energie + 20)
	elseif d.Cle == "livraison" then
		local n = ctx.Livrer(joueur, p)
		table.insert(details, if n > 0 then `{n} colis devant ta porte` else "rien n'était en route")
	end
	if d.Objets then
		local livres, rembourse = donnerObjets(p, d.Objets)
		if livres > 0 then
			table.insert(details, `{livres} carton(s) devant ta porte`)
			ctx.AfficherCartons(p)
		end
		if rembourse > 0 then
			table.insert(details, `{rembourse} € pour ce que tu avais déjà`)
		end
	end
	if d.Theme and not table.find(p.Themes, d.Theme) then
		table.insert(p.Themes, d.Theme)
		table.insert(details, "nouveau thème dans l'appli Maison")
	end
	if d.Argent then
		p.Argent += d.Argent
		ctx.Banque(p, `Boutique : {d.Nom}`, d.Argent)
	end
	if d.Viral then
		p.Achats.Viral += d.Viral
	end
	if d.Idees then
		p.Achats.Idees += d.Idees
	end
	if d.Temp then
		ajouterTemp(p, d.Temp)
	end
	if d.Unique then
		p.Achats.Packs[Produits.CleUnique(d)] = true
	end
	if d.Souvenir and not table.find(p.Saisons, d.Souvenir) then
		table.insert(p.Saisons, d.Souvenir)
		table.insert(details, `souvenir « {d.Souvenir} »`)
	end
	local texte = `{d.Icone} {d.Nom} : c'est à toi !`
	if #details > 0 then
		texte ..= ` ({table.concat(details, ", ")})`
	end
	return texte
end

-- Journal des achats : les 50 derniers, du plus récent au plus ancien
local function noterAchat(p: any, cle: string, nom: string, robux: number, details: string)
	table.insert(p.Achats.Journal, 1, { Cle = cle, Nom = nom, Date = os.time(), Robux = robux, Details = details })
	while #p.Achats.Journal > 50 do
		table.remove(p.Achats.Journal)
	end
end

local function traiterRecu(recu: any): Enum.ProductPurchaseDecision
	local joueur = Players:GetPlayerByUserId(recu.PlayerId)
	local p = joueur and ctx.Partie(joueur)
	if not joueur or not p then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local id = tostring(recu.PurchaseId)
	if table.find(p.Achats.Recus, id) then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- déjà accordé
	end
	local d = Produits.ParId(recu.ProductId)
	if not d then
		warn("[Boutique] produit inconnu :", recu.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local annuler = photo(p)
	local recusAvant = table.clone(p.Achats.Recus)
	local journalAvant = table.clone(p.Achats.Journal)
	local ok, texte = pcall(accorder, joueur, p, d)
	if not ok then
		warn("[Boutique] erreur en accordant", d.Cle, texte)
		annuler()
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	table.insert(p.Achats.Recus, id)
	while #p.Achats.Recus > 100 do
		table.remove(p.Achats.Recus, 1)
	end
	p.Achats.Robux += tonumber(recu.CurrencySpent) or 0
	noterAchat(p, d.Cle, d.Nom, tonumber(recu.CurrencySpent) or d.Robux, texte)

	local sauve = ctx.PeutSauver(joueur) and ctx.Sauver(joueur)
	-- dans Studio sans sauvegarde, on accepte quand même (les achats de test sont gratuits)
	if not sauve and not (RunService:IsStudio() and not ctx.PeutSauver(joueur)) then
		annuler()
		p.Achats.Recus = recusAvant
		p.Achats.Journal = journalAvant
		ctx.Notifier(joueur, "Achat reçu, mais la sauvegarde ne répond pas : il sera crédité très vite.", "erreur")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Securite.Recaler(joueur, p)
	Merci:FireClient(joueur, "produit", d.Cle)
	ctx.Notifier(joueur, `{texte} Merci pour ton soutien ❤`, "achat")
	ctx.EnvoyerEtat(joueur)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- ---------------------------------------------------------------- pass

-- Ce que donne un pass dès qu'on l'a (thème offert…)
local function appliquerPass(p: any)
	if (Robux.APass(p, "theme_elyx") or Robux.NiveauVip(p) >= 3) and not table.find(p.Themes, "elyx") then
		table.insert(p.Themes, "elyx")
	end
end

-- Vérifie les pass du joueur (à l'arrivée). Si Roblox ne répond pas, on garde ce qui était sauvegardé.
function Robux.VerifierPass(joueur: Player, p: any)
	if p.Achats.Debut == 0 then
		p.Achats.Debut = os.time()
	end
	for _, pass in Produits.Pass do
		if pass.Id ~= 0 then
			local ok, possede = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(joueur.UserId, pass.Id)
			end)
			if ok then
				p.Achats.Passes[pass.Cle] = possede == true or nil
			end
		end
	end
	appliquerPass(p)
end

-- Panneau de test : donne un produit ou un pass sans payer (noté « test » dans le journal)
function Robux.Simuler(joueur: Player, cle: string): (boolean, string)
	local p = ctx.Partie(joueur)
	if not p then
		return false, "pas de partie"
	end
	local d = Produits.ParCle(cle)
	if d then
		local ok, texte = pcall(accorder, joueur, p, d)
		if not ok then
			return false, tostring(texte)
		end
		noterAchat(p, d.Cle, d.Nom, 0, "TEST · " .. texte)
		Securite.Recaler(joueur, p)
		Merci:FireClient(joueur, "produit", d.Cle)
		ctx.EnvoyerEtat(joueur)
		return true, texte
	end
	local pass = Produits.PassParCle(cle)
	if pass then
		p.Achats.Passes[pass.Cle] = not p.Achats.Passes[pass.Cle] or nil
		appliquerPass(p)
		noterAchat(
			p,
			pass.Cle,
			pass.Nom,
			0,
			if p.Achats.Passes[pass.Cle] then "TEST · pass activé" else "TEST · pass retiré"
		)
		ctx.Style(joueur)
		ctx.EnvoyerEtat(joueur)
		return true, `{pass.Nom} {if p.Achats.Passes[pass.Cle] then "activé" else "retiré"}`
	end
	return false, "clé inconnue"
end

function Robux.Initialiser(contexte: Contexte)
	ctx = contexte
	Merci = Instance.new("RemoteEvent")
	Merci.Name = "Merci"
	Merci.Parent = ReplicatedStorage:WaitForChild("Remotes")

	MarketplaceService.ProcessReceipt = traiterRecu

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(joueur, passId, achete)
		if not achete then
			return
		end
		local pass = Produits.PassParId(passId)
		local p = ctx.Partie(joueur)
		if not pass or not p then
			return
		end
		if not p.Achats.Passes[pass.Cle] then
			noterAchat(p, pass.Cle, pass.Nom, pass.Robux, "pass à vie")
		end
		p.Achats.Passes[pass.Cle] = true
		appliquerPass(p)
		p.Energie = math.min(ctx.EnergieMax(p), p.Energie + Robux.EnergieBonus(p))
		Merci:FireClient(joueur, "pass", pass.Cle)
		ctx.Notifier(joueur, `{pass.Icone} {pass.Nom} activé pour toujours. Merci ❤`, "achat")
		ctx.Style(joueur)
		ctx.EnvoyerEtat(joueur)
		if ctx.PeutSauver(joueur) then
			task.spawn(ctx.Sauver, joueur)
		end
	end)
end

return Robux
