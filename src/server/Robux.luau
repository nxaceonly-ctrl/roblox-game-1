--!strict
-- La boutique Robux, côté serveur : achats de produits (ProcessReceipt) et pass.
--
-- Règles suivies pour ne jamais perdre ni doubler un achat :
--  · chaque reçu (PurchaseId) n'est accordé qu'une fois : on garde les 100 derniers dans la sauvegarde ;
--  · on accorde, on note le reçu, on SAUVEGARDE, et seulement alors on répond PurchaseGranted ;
--  · si la sauvegarde échoue, on annule et on répond NotProcessedYet : Roblox réessaiera plus tard ;
--  · on ne donne jamais rien depuis PromptProductPurchaseFinished (ce n'est pas une preuve d'achat).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Produits = require(ReplicatedStorage.Shared.Produits)

type Contexte = {
	Partie: (Player) -> any,
	PeutSauver: (Player) -> boolean,
	Sauver: (Player) -> boolean,
	Notifier: (Player, string, string?) -> (),
	EnvoyerEtat: (Player) -> (),
	EnergieMax: (any) -> number,
	Livrer: (Player, any) -> number,
	Banque: (any, string, number) -> (),
}

local Robux = {}

local ctx: Contexte
local Merci: RemoteEvent

function Robux.APass(p: any, cle: string): boolean
	return p.Achats.Passes[cle] == true
end

-- Donne le produit. Renvoie de quoi l'annuler, ou nil si c'est impossible maintenant.
local function accorder(joueur: Player, p: any, produit: Produits.Developpeur): (() -> ())?
	if produit.Argent then
		local montant = produit.Argent
		p.Argent += montant
		ctx.Banque(p, `Boutique : {produit.Nom}`, montant)
		return function()
			p.Argent -= montant
		end
	elseif produit.Cle == "energie" then
		local avant = p.Energie
		p.Energie = ctx.EnergieMax(p)
		return function()
			p.Energie = avant
		end
	elseif produit.Cle == "livraison" then
		local commandes = table.clone(p.Commandes)
		local cartons = table.clone(p.Cartons)
		ctx.Livrer(joueur, p)
		return function()
			p.Commandes = commandes
			p.Cartons = cartons
		end
	elseif produit.Cle == "viral" then
		p.Achats.Viral += 3
		return function()
			p.Achats.Viral -= 3
		end
	end
	return nil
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
	local produit = Produits.ParId(recu.ProductId)
	if not produit then
		warn("[Boutique] produit inconnu :", recu.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local annuler = accorder(joueur, p, produit)
	if not annuler then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	table.insert(p.Achats.Recus, id)
	while #p.Achats.Recus > 100 do
		table.remove(p.Achats.Recus, 1)
	end
	local robuxAvant = p.Achats.Robux
	p.Achats.Robux += tonumber(recu.CurrencySpent) or 0

	local sauve = ctx.PeutSauver(joueur) and ctx.Sauver(joueur)
	-- dans Studio sans sauvegarde, on accepte quand même (les achats de test sont gratuits)
	if not sauve and not (RunService:IsStudio() and not ctx.PeutSauver(joueur)) then
		annuler()
		table.remove(p.Achats.Recus, table.find(p.Achats.Recus, id) :: number)
		p.Achats.Robux = robuxAvant
		ctx.Notifier(joueur, "Achat reçu, mais la sauvegarde ne répond pas : il sera crédité très vite.", "erreur")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Merci:FireClient(joueur, "produit", produit.Cle)
	ctx.Notifier(joueur, `{produit.Icone} {produit.Nom} : c'est à toi ! Merci pour ton soutien ❤`, "achat")
	ctx.EnvoyerEtat(joueur)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- Vérifie les pass du joueur (à l'arrivée). Si Roblox ne répond pas, on garde ce qui était sauvegardé.
function Robux.VerifierPass(joueur: Player, p: any)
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
		p.Achats.Passes[pass.Cle] = true
		if pass.Cle == "endurance" or pass.Cle == "vip" then
			p.Energie = math.min(ctx.EnergieMax(p), p.Energie + (if pass.Cle == "vip" then 10 else 30))
		end
		Merci:FireClient(joueur, "pass", pass.Cle)
		ctx.Notifier(joueur, `{pass.Icone} {pass.Nom} activé pour toujours. Merci ❤`, "achat")
		ctx.EnvoyerEtat(joueur)
		if ctx.PeutSauver(joueur) then
			task.spawn(ctx.Sauver, joueur)
		end
	end)
end

return Robux
