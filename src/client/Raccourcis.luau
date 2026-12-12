--!strict
-- Aide-mémoire des raccourcis clavier (touche F1, ou bouton « ⌨ » en haut à droite).
-- Sur téléphone et tablette, il montre plutôt à quoi servent les boutons de l'écran.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Interface = require(script.Parent.Interface)
local Ui = require(script.Parent.Ui)

local C = Ui.C

local Raccourcis = {}

local CLAVIER: { { Touche: string, Texte: string } } = {
	{ Touche = "E", Texte = "Interagir (filmer, acheter, parler, dormir…)" },
	{ Touche = "P", Texte = "Téléphone : tes applis" },
	{ Touche = "L", Texte = "Classement mondial" },
	{ Touche = "B", Texte = "Boutique ELYX" },
	{ Touche = "K", Texte = "Mode photo (H cache l'interface, Échap pour sortir)" },
	{ Touche = "V", Texte = "Monter dans ton véhicule / en descendre" },
	{ Touche = "R", Texte = "Tourner un meuble (mode déco)" },
	{ Touche = "1 2 3", Texte = "Répondre pendant un live" },
	{ Touche = "Espace", Texte = "Action des mini-jeux" },
	{ Touche = "F7", Texte = "Graphismes : auto, max, léger, minimal" },
	{ Touche = "F1", Texte = "Ce mémo" },
}

local TACTILE: { { Touche: string, Texte: string } } = {
	{ Touche = "📱", Texte = "Téléphone : tes applis" },
	{ Touche = "🏆", Texte = "Classement mondial" },
	{ Touche = "🛒", Texte = "Boutique ELYX" },
	{ Touche = "👆", Texte = "Touche les bulles près des objets pour filmer, acheter, parler, dormir" },
	{ Touche = "⌨", Texte = "Ce mémo" },
}

local fenetre: Frame? = nil

function Raccourcis.Ouvrir()
	if fenetre then
		fenetre:Destroy()
		fenetre = nil
		return
	end
	local tactile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local liste = if tactile then TACTILE else CLAVIER
	local admin = Players.LocalPlayer:GetAttribute("Admin") == true
	local lignes = table.clone(liste)
	if admin and not tactile then
		local dernier = table.remove(lignes) :: { Touche: string, Texte: string }
		table.insert(lignes, { Touche = "F8", Texte = "Panneau de test (toi seul)" })
		table.insert(lignes, dernier)
	end
	local hauteur = 90 + #lignes * 44
	local f, contenu = Ui.Fenetre(if tactile then "👆  LES BOUTONS" else "⌨  RACCOURCIS", 520, hauteur, 90)
	fenetre = f
	local fermer = Ui.Bouton(f, "✕", UDim2.fromOffset(38, 38), UDim2.new(1, -52, 0, 12), C.Carte, 18)
	fermer.Activated:Connect(function()
		f:Destroy()
		if fenetre == f then
			fenetre = nil
		end
	end)
	for i, l in lignes do
		local y = (i - 1) * 44
		local touche = Ui.Boite(contenu, UDim2.fromOffset(86, 34), UDim2.fromOffset(0, y), C.Carte, 8)
		Ui.Contour(touche, C.Violet, 2)
		local t = Ui.Texte(touche, l.Touche, UDim2.fromScale(1, 1), UDim2.new(), 16, C.Texte, true)
		t.TextXAlignment = Enum.TextXAlignment.Center
		Ui.Texte(contenu, l.Texte, UDim2.new(1, -100, 0, 34), UDim2.fromOffset(100, y), 15, C.Texte)
	end
end

function Raccourcis.Demarrer()
	local b = Ui.Bouton(Interface.Ecran(), "⌨", UDim2.fromOffset(40, 40), UDim2.new(1, -56, 0, 16), C.Carte, 20)
	b.Name = "BoutonRaccourcis"
	Ui.Contour(b, C.Violet, 2)
	b.Activated:Connect(Raccourcis.Ouvrir)
	UserInputService.InputBegan:Connect(function(input, traite)
		if not traite and input.KeyCode == Enum.KeyCode.F1 then
			Raccourcis.Ouvrir()
		end
	end)
	-- un petit rappel au début
	task.delay(30, function()
		Interface.Notifier("⌨ Toutes les touches : F1 (ou le bouton ⌨ en haut à droite)", "info")
	end)
end

return Raccourcis
