--!strict
-- Les positions clés de la ville, partagées entre le serveur (qui construit)
-- et le client (qui place les caméras des cinématiques).
--
-- La rue suit l'axe X. La route est centrée sur z = 0.
-- Côté nord (z négatif) : l'immeuble de l'appart. Côté sud (z positif) : le magasin d'en face.
--
-- Repère de l'appart : origine au sol de l'appart, +Z vers la rue.
-- Intérieur de x = -23 à 23 et de z = -16 (mur du fond) à 16 (mur côté rue).

local Lieux = {}

Lieux.HauteurRoute = 0
Lieux.HauteurTrottoir = 0.6
Lieux.SolAppart = 1.2
Lieux.SolMagasin = 0.8

-- Bords de la rue
Lieux.TrottoirNord = { Debut = -22, Fin = -12 } -- z
Lieux.TrottoirSud = { Debut = 12, Fin = 22 }
Lieux.VoieEst = -5 -- voie des voitures qui vont vers +X
Lieux.VoieOuest = 5 -- voie des voitures qui vont vers -X
Lieux.Passage = 0 -- x du passage piéton
Lieux.FeuVoitures = { Est = -8, Ouest = 8 } -- x où les voitures s'arrêtent au feu

-- Appart
Lieux.Appart = CFrame.new(0, Lieux.SolAppart, -39)
Lieux.HauteurPlafond = 12

function Lieux.A(x: number, y: number, z: number): Vector3
	return Lieux.Appart * Vector3.new(x, y, z)
end

-- Façade de l'immeuble et porte d'entrée de l'appart
Lieux.FacadeZ = -22
Lieux.Porte = Vector3.new(0, Lieux.SolAppart, -22)
Lieux.Cartons = Vector3.new(0, Lieux.HauteurTrottoir, -19.2) -- centre de la pile de cartons

-- Repère du coin setup : bureau contre le mur de gauche, +Z vers la chaise.
-- Le joueur assis regarde le bureau ; derrière lui, le mur du débarras sert de fond aux vidéos.
Lieux.RepereBureau = Lieux.Appart * CFrame.new(-21.2, 0, -11) * CFrame.Angles(0, math.rad(90), 0)
function Lieux.B(x: number, y: number, z: number): Vector3
	return Lieux.RepereBureau * Vector3.new(x, y, z)
end
Lieux.HauteurBureau = 3.3
Lieux.Chaise = Vector3.new(0, 0, 3.7) -- repère du bureau

-- Points importants dans l'appart (repère de l'appart)
Lieux.Lit = Vector3.new(15, 0, -12)
Lieux.Table = Vector3.new(7, 0, 9)

-- Magasin d'en face
Lieux.MagasinFacadeZ = 22
Lieux.Comptoir = Vector3.new(12, Lieux.SolMagasin, 29)
Lieux.Vendeur = Vector3.new(12, Lieux.SolMagasin, 31.5)

-- Hall of Fame du parc : écran du classement mondial et podium (l'écran regarde vers -Z, vers l'allée)
Lieux.HallOfFame = CFrame.new(-113, Lieux.HauteurTrottoir, -103.5)

-- Caméras des cinématiques (position, cible)
Lieux.Cameras = {
	IntroRue = { Vector3.new(-34, 9, 6), Vector3.new(0, 5, -24) },
	IntroRueProche = { Vector3.new(-11, 5.2, -10), Vector3.new(2, 4.5, -20) },
	IntroVoiture = { Vector3.new(18, 4, 14), Vector3.new(30, 3, -5) },
	IntroAppart = { Lieux.A(4, 9.5, 14.5), Lieux.A(-16, 3, -10) },
	IntroAppartFin = { Lieux.A(10, 6, 12), Lieux.A(7, 3, 9) },
	Webcam = { Lieux.B(1.2, 5.3, 0.4), Lieux.B(0, 5.6, 3.7) },
	Montage = { Lieux.B(1.6, 7.4, 6.8), Lieux.B(0, 5, -1.2) },
	Setup = { Lieux.B(-3.5, 8, 9.5), Lieux.B(0.5, 3.5, 0) },
	LitDessus = { Lieux.A(19, 6.3, -6), Lieux.A(15, 1, -12.5) },
	Aube = { Vector3.new(-30, 6, 8), Vector3.new(10, 18, -40) },
	Livraison = { Vector3.new(10, 5.5, -2), Vector3.new(-4, 3, -12) },
	Comptoir = { Vector3.new(8, 6.5, 25), Vector3.new(12, 5, 31.5) },
	Magasin = { Vector3.new(-8, 8, 26), Vector3.new(8, 3, 40) },
}

return Lieux
