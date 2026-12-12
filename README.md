# Creator Life

Un jeu Roblox **solo** : un jeune hérite de l'appartement de ses parents, monte son setup et part de zéro abonné pour devenir le créateur le plus suivi de la ville.

La vision complète est dans la présentation `zero-abonne-concept.pptx` (dossier du projet).

## Ce que contient le jeu

- **L'intro** : les parents partent au soleil, l'appart est presque vide, la lettre sur la table (300 € et le vieux téléphone fêlé).
- **L'appart hérité**, construit par le code : salon, cuisine, chambre, coin setup, débarras fermé (futur studio au niveau 7).
- **Le coin setup** : filmer un Short (au bureau) ou une vidéo gaming (sur la chaise, niveau 2 et un ordinateur).
- **Le mini-jeu de tournage** : 15 secondes pour cliquer les bonnes idées et éviter les bafouillages. Un meilleur micro et une meilleure lumière le rendent plus facile.
- **Les vues, les abonnés et le buzz** : la vidéo fait ses vues pendant la nuit, puis encore quelques jours. Une très bonne vidéo a une petite chance de buzzer (vues ×10).
- **10 niveaux de créateur**, de 0 à 1 million d'abonnés. Chaque niveau débloque du matériel.
- **Le magasin d'en face** (Électro Comptoir) : 29 objets (caméras, ordinateurs, micros, lumières, écrans, ambiance, lits, meubles). Les objets trop chers pour ton niveau sont marqués « Niveau N ».
- **La livraison** : ce que tu achètes arrive en cartons devant ta porte le lendemain matin. Tu ouvres le carton et l'objet s'installe dans l'appart.
- **Le lit** : dormir fait passer au jour suivant, avec un rapport du matin (vues, abonnés, argent, colis, montée de niveau).
- **Le temps par actions** : la journée va de 8 h à minuit, chaque action coûte des heures et de l'énergie.
- **Un petit boulot** au comptoir du magasin (4 h, +60 €) pour les débuts.
- **Le tutoriel** par objectifs, et la **sauvegarde** automatique (DataStore).

## Nouveau dans la v0.2 : version réaliste

- **Rendu** : éclairage Future, ciel, nuages, brume, reflets, bloom, rayons du soleil, étalonnage des couleurs. Vrai cycle jour/nuit : les lampadaires, les fenêtres des voisins et les enseignes s'allument le soir.
- **Une vraie ville** : rue avec marquages, passage piéton, feux tricolores qui changent, voitures qui roulent et s'arrêtent au rouge, arrêt de bus, lampadaires, arbres, bancs, voitures garées, immeubles et commerces voisins, café des créateurs, passants qui marchent.
- **Un vrai appart façon loft** (Résidence des Tilleuls, refait en v0.3) : brique apparente, grandes fenêtres d'atelier à petits carreaux noirs, poutres en chêne, parquet en lames, mur vert sauge à moulures, verrière pour la chambre, cuisine noire et chêne avec crédence en zellige et étagères ouvertes, salle de bain en zellige vert avec douche à l'italienne, coin setup sombre avec tasseaux et rubans LED, plantes, suspensions et spots chauds.
- **Une vraie boutique** (Électro Comptoir) : vitrine avec setup de démo, portes coulissantes, mur de télés, comptoir avec caisse, rayons avec miniatures des objets, étiquettes de prix, et Marco le vendeur.
- **Des objets détaillés** pour tout le catalogue (PC avec ventilos RGB, écrans, micros, lumières, aquarium…).
- **Des vrais persos animés** (R15) : les parents, le livreur, le vendeur, les passants.
- **Des cinématiques** : départ des parents en voiture, vue webcam pendant le tournage, plan par-dessus l'épaule au montage, nuit en accéléré, aube, livraison du colis par le livreur, déballage du carton en gros plan, confettis à la montée de niveau.

**Remplacer par de vrais modèles 3D** : mets un modèle dans `ReplicatedStorage.ModelesPerso` nommé avec l'Id de l'objet (ex. `pc_gamer`), et il remplace le modèle construit par le code.

## Nouveau dans la v0.4 : une vraie ville et 15+ choses à faire

- **Une grande ville** : deux rues transversales (Avenue du Parc, Rue des Lilas) avec carrefours et passages piétons, un parc (fontaine, terrain de basket, barres de sport, aire de jeux, kiosque à glaces), un mur de graffitis avec rampe de skate, 8 maisons de voisins avec jardins, la Résidence des Glycines, des immeubles, le Café des Créateurs (intérieur complet, borne d'arcade) et le commissariat.
- **La vie de la ville** : une quinzaine de passants sur leurs trottoirs, une patrouille de police à pied et en voiture (gyrophares). Les passants ne se rentrent plus dedans et s'arrêtent si tu es sur leur chemin (fini les persos qui volent).
- **7 mini-jeux de tournage**, tirés au hasard selon le format (jamais deux fois le même d'affilée) : bulles d'idées, répondre au chat, cadrage, mémoire, esquive du lag, rythme (touches 1/2/3), timing.
- **Nouveau format : le vlog**, à filmer dehors (parc, café, graffitis) avec une caméra selfie.
- **7 voisins avec dialogues et quêtes** : le chat perdu de Mme Lefèvre, le colis de M. Diallo, le vlog au café d'Inès, le défi basket de Jules, le vélo volé (agente Moreau), le vlog graffiti de Sami, les conseils d'Albert sur son banc.
- **Défis du jour** (3 par jour, avec récompense), **ampoules d'idées** cachées en ville (+ inspiration = meilleures vidéos), **forme** (sport = plus d'énergie max), café, croque, glace, frigo, arcade.
- **L'appart arrangé** : les portes de la chambre et de la salle de bain s'ouvrent vers l'intérieur et ne bloquent plus le passage, meubles déplacés pour libérer les passages.

## Lot 1 (v0.5) : la création de A à Z

- **Menu de tournage** selon le lieu (bureau, cuisine, 10 lieux en ville) : format, série, sujet du jour, collab, drone.
- **9 formats** : Short, Vlog, Cuisine, Unboxing, Gaming, Réaction, Tuto (vues durables), ASMR (ça repose), Défi 24 h (2 manches, 6 h).
- **Montage** : couper les mauvaises prises, choisir l'accroche, la musique, garder ou non le bêtisier.
- **Miniature** à composer (fond, expression, texte, accessoire, couleur) avec taux de clic en direct.
- **Titre** honnête, accrocheur ou putaclic : vues, abonnés, pouces rouges et confiance du public.
- **Tendances du jour** (formats en hausse ou en baisse, sujet du jour) dans le téléphone.
- **6 créateurs PNJ** en ville : amitié, service à rendre, puis collab (leur public découvre ta chaîne).
- **Lieux de tournage** : nouveau décor, lieu idéal, heure dorée, décor trop vu.
- **Drone** (2 modèles au magasin) : plan aérien en cinématique, fond « vue du ciel », bonus d'étoiles.
- **Séries** : les fans reviennent à chaque épisode, s'impatientent après 3 jours, épisode final.
- **Vidéo ratée virale** : une vidéo ratée peut devenir un mème (vues ×7).
- **Téléphone** (touche P) : Tendances, Mes vidéos, Créateurs, Séries, Repérages.

## Lot 2 (v0.6) : live et communauté

- **Lives** (bouton 🔴 dans le menu du bureau, 1 à 3 h) : chat qui défile, questions du chat avec 3 réponses, dons à lire ou non (attention aux dons de trolls), sondage du chat à suivre, vagues de trolls à bannir 🔨, raid d'un créateur ami, jauge d'ambiance et viewers en direct.
- **Commentaires** sous chaque vidéo (appli 💬) : liker, répondre (3 réponses), épingler, supprimer. L'engagement fait monter les vues ; supprimer une critique juste fait baisser la confiance.
- **Fans dans la rue** : plus tu es connu, plus des passants te reconnaissent (selfie, idée, petit cadeau). Ignorer les fans finit par se savoir.
- **Meet-up au parc** (appli 👥, niveau 3) : annonce-le la veille, la foule t'attend à la fontaine de 14 h à 20 h : discours, séance de dédicaces, photo de groupe.
- **Classement des créateurs de la ville** (appli 🏆) avec primes de la mairie (top 10, top 5, podium, n°1).
- **Dramas avec Kévin Buzz**, le rival : 4 dramas différents, 4 façons de réagir (réponse calme, clash, ignorer, l'appeler), suites le lendemain. Le réconcilier ouvre une collab avec lui.
- **Messages** (appli ✉) et 4 nouveaux défis du jour (live, réponses, modération, selfies).

## Lot 3 (v0.7) : la ville

- **Météo et saisons** (appli ⛅) : une saison dure 7 jours, la météo du jour est visible avec 3 jours de prévisions. Pluie, orage (éclairs), neige, brouillard et nuages se voient en jeu, les arbres changent de couleur selon la saison. La météo change les vidéos : vlog sous la pluie raté, ASMR sous la pluie réussi, vlog sous la neige magique…
- **Événements** (agenda dans l'appli ⛅) : marché du samedi (produits frais = vidéo cuisine gratuite et meilleure), concerts sur la Grande Place (spots qui changent de couleur, +3 inspiration), fête foraine l'été (grande roue et carrousel qui tournent, stand de tir, barbe à papa). Chacun est aussi un lieu de tournage.
- **3 nouveaux quartiers** : centre-ville (niveau 2), plage (niveau 3 : baignade, bronzette, beach-volley, surf), villas (niveau 5). Des barrières tombent quand tu montes de niveau. **Bus** à 2 € entre les arrêts.
- **Boutiques du centre-ville** : supérette, coiffeur (coupe = +0,25 étoile 2 jours), vêtements (6 tenues qui changent ton perso), refuge, salle de sport (abonnement), garage, banque (livret à 1 % par nuit).
- **Véhicules** : vélo, trottinette, scooter, voiture. Touche V ou appli 🛵.
- **Faim et hygiène** : elles baissent avec le temps. Ventre vide = fatigue et malus en vidéo ; mauvaise hygiène = malus et les fans refusent le selfie. Douche dans la salle de bain, frigo, sac (appli 🎒).
- **Petits boulots en mini-jeux** : caissier chez Marco (rendre la monnaie), serveur au café (retenir les commandes), livreur (3 vraies livraisons à travers la ville avec flèche et chrono). Chaque boulot monte de niveau et paie mieux.
- **Animal de compagnie** (refuge) : il te suit partout, se caresse, se nourrit, et s'il est heureux il apparaît dans tes vidéos (+0,25 étoile).
- **Le soir, la ville change** : musicien de rue devant le café, camion à croques de minuit, ados au parc ; le jour, enfants à l'aire de jeux, jardinier, vendeur de ballons.
- **Téléphone** : appli Carte, Banque (relevé de compte et niveaux des boulots), Garage, Animal, Sac, Météo.

## Lot 4 (v0.8) : la maison et la progression

- **Déco libre** (appli 🛋) : déplace et tourne tes meubles dans le loft (vue de dessus, souris, R pour tourner).
- **Thèmes de setup** (appli 🏠) : 7 thèmes (Gamer RGB qui défile, Cosy bois, Minimal blanc, Pastel, Cyberpunk, Studio luxe…) qui changent les LED et le mur derrière toi en vidéo, avec un bonus sur certains formats.
- **Pièces à débloquer** : le studio fond vert dans l'ancien débarras du loft (nouveau lieu de tournage), la salle de montage sur le toit (montage plus rapide, remasteriser une vieille vidéo).
- **Logements** : le toit-terrasse (jacuzzi, barbecue, guirlandes, ascenseur depuis le loft) puis la villa avec piscine aux Villas : ton setup et ton lit déménagent, salle de sport, dressing, piscine. Tu peux revenir vivre au loft.
- **Matériel qui s'use** (appli 🔧) : chaque vidéo use la caméra, le micro, l'ordi… Fatigué = pannes en plein tournage, en panne = une gamme en moins. Entretien ou réparateur.
- **Arbre de compétences** (appli ✨) : 4 branches (tournage, montage, charisme, business), 12 compétences, points gagnés par niveau, vidéos et trophées.
- **Garde-robe** (armoire du loft ou dressing de la villa) : tenues et 6 accessoires visibles sur ton perso (casquette, bonnet, lunettes, casque, chaîne, couronne). Le bon look donne des étoiles ; toujours la même tenue finit par se remarquer.
- **Trophées** : diplôme des 1 000, boutons d'argent, d'or et de diamant, livrés le matin avec une cinématique et accrochés au mur derrière ton bureau (visibles en vidéo).
- **Équipe** (appli 👥) : Hugo l'assistant, Léa la monteuse (elle peut monter tes vidéos), Sam le manager (+15 % de pub, point du matin). Salaires payés chaque nuit.
- **Mode vitrine** (solo) : note de la maison sur 100, carte vitrine à partager en capture, visite guidée de la maison, et un nouveau format **Room tour** qui rapporte selon la note.

## Lot 5 (v0.9) : business et fun

- **Sponsors** (appli 🤝) : 7 marques inventées (boisson, chips, manette, stockage en ligne, crème, voiture… et une appli de « placement miracle » louche). Offres par message le matin, négociation (+30 % ou l'offre s'en va), contrat avec délai, case « Placement » dans le menu de tournage. Le placement forcé dans le mauvais format ou une vidéo ratée paient moins ; un contrat raté fâche la marque 14 jours et baisse ta réputation auprès des autres.
- **Merch** (appli 👕, niveau 3) : choisis le nom et la couleur de ta marque, commande du stock (remise sur les gros volumes), règle tes prix. Les ventes se font la nuit selon tes abonnés, la confiance et la **hype** (promo en vidéo, meet-ups). Trop cher = les fans râlent ; rupture de stock = la hype retombe. Présentoir avec tes t-shirts dans le loft.
- **Événements surprises** au réveil : une star te repartage, panne d'Internet, journaliste, ta vidéo copiée, fuite d'eau, invitation à la télé (avec sa cinématique), colis d'un abonné. Chaque fois un vrai choix.
- **Histoire en 7 chapitres** (appli 📖 + encart à l'écran) : des objectifs, des messages de tes parents et des récompenses, jusqu'à 10 millions.
- **33 succès** (appli 🏆) avec une petite carte animée. On peut les relier à de vrais badges Roblox dans `Config.Badges`.
- **Récompense du jour** : calendrier de 7 jours sur les vrais jours de connexion, cadeau exclusif le 7e jour.
- **Mode photo** (touche K ou appli 📸) : caméra libre, 6 filtres, flou, poses, carte de profil à afficher, vraie capture Roblox quand c'est possible.
- **Cérémonie des Pépites d'Or** tous les 28 jours sur la Grande Place : 3 catégories, nommés, enveloppe, tu montes sur scène si tu gagnes.
- **Défis de la semaine** (appli 🗓) : 3 défis, +300 € chacun, et les 3 donnent un objet exclusif (thème Aurore, casquette dorée, ton nom en néon derrière toi, tapis rouge, statue).
- **Fin cachée** à 10 millions d'abonnés : tes parents rentrent, retrouvailles sur la plage au coucher du soleil, générique. La partie continue ensuite.

## Aperçu 3D sans Studio

Le dossier `outils/apercu` construit l'appart avec le vrai code et en fait des images (voir son `LISEZMOI.md`).

## Réglages à faire dans Studio

1. **Jeu solo** : déjà réglé dans le projet (Max Players = 1), et le serveur renvoie aussi un 2e joueur.
2. **Sauvegarde** : *Paramètres du jeu > Sécurité > Activer l'accès aux services API*. Sans ça, la partie marche mais n'est pas sauvegardée.

## Structure du code

| Fichier | Rôle |
| --- | --- |
| `src/shared/Config.luau` | Tous les chiffres d'équilibrage |
| `src/shared/Catalogue.luau` | Les objets : prix, niveaux, place dans l'appart |
| `src/shared/Objets.luau` | Les modèles 3D détaillés de chaque objet |
| `src/shared/Voiture.luau` | Les voitures (citadine, berline, camionnette) |
| `src/shared/Lieux.luau` | Les coordonnées partagées et les plans de caméra |
| `src/shared/Anims.luau` | Les animations des persos |
| `src/shared/Outils.luau` | Les outils de construction (murs, lumières, textes) |
| `src/server/Monde/` | Ambiance, ville, appart, magasin, PNJ |
| `src/server/Partie.luau` | Les règles : filmer, acheter, travailler, dormir, ouvrir les cartons |
| `src/server/Donnees.luau` | La sauvegarde |
| `src/client/Cinematique.luau` | La caméra de cinéma (bandes noires, mouvements, flou) |
| `src/client/Scenes.luau` | Toutes les cinématiques |
| `src/client/Vie.luau` | La vie de la ville : feux, trafic, portes, ventilos |
| `src/client/Interface.luau` | Barre d'infos, objectifs, notifications, rapport, lettre |
| `src/client/Tournage.luau` | Le mini-jeu de tournage en vue caméra |

## Démarrer

Le projet utilise [Rojo](https://rojo.space).

1. Installer [Aftman](https://github.com/LPGhatguy/aftman), puis dans ce dossier : `aftman install`.
2. Installer le plugin Rojo dans Roblox Studio.
3. Lancer `rojo serve`, puis dans Studio : **Rojo > Connect**.
4. Ou fabriquer directement une place : `rojo build -o creator-life.rbxlx`, puis l'ouvrir dans Studio.

Pour revoir l'intro avec une partie déjà sauvegardée, il faut supprimer la sauvegarde (ou changer `NomDataStore` dans `Config.luau`).

## Intro ELYX Studio (v0.9.1)

Au lancement, l'intro « ELYX Studio » remplace l'écran de chargement de Roblox (`src/first/ElyxIntro.client.luau`, dans ReplicatedFirst) : halo rouge, trait de lumière, emblème en losange, lettres ELYX avec un glitch, reflet, « STUDIO », braises, puis fondu sur le jeu. Clic, toucher ou espace pour la passer. L'intro du jeu attend sa fin.

## Prochaine étape

Le vrai nom du jeu.

## v1.0 : titres, classement mondial, boutique Robux

- **Titres** (`src/shared/Grades.luau`) : 18 titres en 6 paliers (Bronze, Argent, Or, Platine, Diamant, Légende), de « Débutant » à « Créateur ultime ». Affichés au-dessus de la tête, dans le HUD, l'appli Classement et le classement. Cinématique de promotion à chaque nouveau titre (`ClassementClient`).
- **Classement mondial** (`src/server/Classement.luau`) : 5 OrderedDataStore (abonnés, vues, vues de la semaine, meilleure vidéo, fortune). Top 100 relu toutes les 90 s, top 50 envoyé au joueur avec son rang et l'écart avec celui devant. Fenêtre complète (bouton 🏆 ou touche L). Hall of Fame dans le parc : écran géant qui fait défiler les classements et podium avec les avatars du top 3.
- **Boutique Robux** (`src/shared/Produits.luau`, `src/server/Robux.luau`) : 5 packs d'argent, 3 boosts (produits de développeur) et 4 pass. Bouton 🛒 ou touche B. `ProcessReceipt` : un reçu n'est accordé qu'une fois, et seulement après une sauvegarde réussie.
- **À faire sur le Creator Hub** : créer les produits et les pass, puis copier leurs Id dans `src/shared/Produits.luau` (tant qu'un Id vaut 0, l'article affiche « Bientôt »).

## v1.1 : boutique enrichie

- 8 onglets : À la une (offre de bienvenue 72 h, 2 offres du jour qui tournent à minuit UTC, VIP), Argent, VIP, Packs youtubeur, Boosts, Coups de pouce, Style, Pass.
- 23 produits de développeur et 11 pass, tous décrits dans `src/shared/Produits.luau` (Id à 0 = « Bientôt »).
- VIP en 3 niveaux (VIP, VIP+, VIP Légende), cumulatifs : bonus d'argent, d'énergie, cadeau chaque matin, livraison express, nom animé, aura, thème ELYX.
- Packs youtubeur à achat unique : le matériel arrive en cartons tout de suite ; ce qu'on a déjà (ou mieux) est remboursé en argent du jeu.
- Boosts temporaires en nuits de jeu (argent ×2, abonnés ×2, vues +50 %), cumulables.
- Style : aura, traînée néon, nom arc-en-ciel, thème ELYX.

## v1.2 : Pack Starter

- Pack Starter (micro USB, anneau LED, 500 €, 1 vidéo boostée, 1 vidéo inspirée) : 100 Robux, mais 3 Robux pendant les 24 premières heures du joueur (prix barré, compte à rebours, en tête de « À la une »).
- Un produit de développeur a un prix fixe : il faut donc créer DEUX produits (`starter_promo` à 3 R$ et `starter` à 100 R$). Ils comptent comme un seul achat.

## v1.3 : fiabilité (lot 1 des 50 idées)
- **Panneau de test (F8)** : réservé au créateur du jeu, aux UserId de `Config.Admins`, et à tout le monde dans Studio. Argent, abonnés, titre suivant, nuit, buzz forcé, achats Robux simulés (gratuits, notés « test »), copies de secours, alertes anti-triche, retrait du classement, nouvelle partie (une copie est gardée avant).
- **Verrou de session** : la sauvegarde porte l'identifiant du serveur qui joue. Un autre serveur attend (jusqu'à 30 s) puis fait patienter le joueur. Un verrou de plus de 5 min est repris (serveur planté). La sauvegarde rend le verrou quand le joueur part.
- **Copies de secours** : DataStore `CL_Secours_v1`, 3 copies tournantes par joueur (une par jour au plus), restaurables depuis le panneau, même pour un joueur hors ligne.
- **Journal des achats** : les 50 derniers achats Robux, dans la boutique (« 🧾 Mes achats ») et dans le panneau.
- **Anti-triche** : limite d'appels par seconde sur chaque RemoteEvent (module `Securite`), plafonds de gains entre deux sauvegardes. À 3 alertes, le joueur est retiré du classement, sans toucher à sa partie.
- **Modération du classement** : DataStore `CL_Bannis_v1`, partagé entre serveurs ; les scores du joueur sont effacés des 5 classements.
- **Écran de chargement** Creator Life après l'intro ELYX (barre de progression, astuces).
- **Mode performance automatique** : sous 28 images/s, ombres et effets coupés, puis particules. Touche F7 pour choisir.

## v1.4 : modifier (lot 2 des 50 idées)
- **Titres et niveaux fusionnés** : le joueur ne voit plus que son titre. `Niveaux` devient la liste des 10 titres qui débloquent du contenu (mêmes seuils ; « Prometteur » passe à 250 abonnés). Tous les messages « niveau N » disent maintenant le titre à atteindre.
- **Classement** : 8 onglets. Nouveaux : 🏆 Top vidéo (meilleure vidéo publiée cette semaine), 🚀 Du jour (abonnés gagnés depuis minuit UTC), 👫 Amis (amis Roblox qui jouent, via les profils publics `CL_Profils_v1`). Le Hall of Fame fait défiler les 7 classements mondiaux.
- **Boutique sur téléphone** : onglets en haut, cartes en liste verticale (grille adaptée en paysage).
- **Offres du jour selon le titre** : chaque offre vise des paliers (`Pour`), 4 nouvelles offres (Premier vrai setup, Vue du ciel, Qualité cinéma, Coffre de la star).
- **Les passants reconnaissent les VIP** (et les stars) : signe de la main et bulle, plus souvent pour VIP+ et VIP Légende.
- **Rapport du matin en cartes** : 3 grands chiffres, la vidéo star de la nuit, merch, cadeau VIP, colis, salaires, déblocage.
- **Coût avant chaque action** : « ⚡ -15 · ⏱ 1 h » sur les boutons d'interaction (module `Couts` : valeurs de base + coûts appris, partagés via `CL_Couts_v1`).
- **Boutique : filtres de prix et « Recommandés pour toi »** selon le format le plus publié.
- **Téléphone personnalisable** : ✏ sur l'accueil pour déplacer ou cacher les applis et choisir un fond d'écran (sauvegardé).

## v1.5 : simplifier (lot 3 des 50 idées)
- **Appli « Moi »** : Profil, Classement (ville + monde), Succès et Histoire réunis en une appli à onglets (`Groupe = "moi"` dans `Telephone.App`).
- **Fin du petit boulot de départ** au titre « Prometteur » : le comptoir de Marco se ferme (les autres boulots de la ville restent).
- **Une seule file de notifications** : un message à la fois, doublons ignorés, plus rapide quand la file est longue.
- **Mémo des raccourcis** : F1 ou le bouton ⌨ (version tactile sur téléphone).
- **Chaque meuble a un vrai effet** (canapé +5 d'énergie max, plante/lampe/aquarium : abonnés, poster/tapis/table basse : vues, bibliothèque : +1 idée par matin), écrit dans sa description.
- PR #1 (braquage) fermée ; outils d'aperçu mis à jour (test des sauvegardes).

## v1.6 : gameplay (lot 4 des 50 idées)
- **Commentaires pendant le tournage** : une colonne « 💬 En coulisses » à droite du viseur. Les fans réagissent à chaque bonne idée ou raté (`Tournage.luau`).
- **Rythme et rétention** : au montage, on choisit le rythme (posé, dynamique, ultra-rapide). Chaque format a le sien. Un aperçu montre la courbe de rétention. La rétention change les vues (×0,85 à ×1,23) (`Formats.Retention`).
- **Heure de mise en ligne** : le prime time (17 h – 21 h) donne ×1,2, la nuit ×0,75, et chaque format a son heure favorite. On peut programmer la vidéo à une meilleure heure (`Formats.MultHeure`, `Publication.Programmer`).
- **Miniature** : test A/B (deux versions, le public choisit) et couleur de fond tendance du jour.
- **Appli Statistiques** : rétention, clics, vues des 12 dernières vidéos, formats qui marchent, meilleures heures, image de la chaîne et conseils (historique des 40 dernières vidéos dans `Partie.Historique`).
- **Scoops en ville** (`Evenements.luau`) : chaque jour, un événement imprévu (flash mob, star incognito, food truck…) marqué par une colonne de lumière. Le filmer rend la prochaine vidéo du jour « EXCLU » (vues ×1,3 à ×2,1, buzz ×2).
- **Saisons du vrai calendrier** : Halloween, Noël, été, printemps. Décor sur la Grande Place et au parc, formats à thème ×1,3, 10 objets à ramasser par jour, quête en 3 étapes, souvenir et récompense.
- **Défis de créateurs** : les créateurs de la ville envoient des défis par message (format + étoiles en 2 jours). Réussi = prime + partage de ta vidéo. Kévin Buzz a des défis plus durs.
- **Carrière de producteur** (`Production.luau`) : à 1 M d'abonnés, appli Prod. On signe jusqu'à 3 talents (4 avec la villa), on les coache, on leur fait de la promo, et on touche 25 % de leurs revenus chaque nuit, avec des primes à 10 k, 100 k et 1 M.
- **Trophées** : la livraison est une vraie cinématique : le colis tremble, s'ouvre dans des rayons de lumière et des étincelles, la plaque tourne, la caméra fait le tour, et une carte de titre compte les abonnés.
- **Saison 2 de l'histoire** : 6 nouveaux chapitres après 10 M (producteur, scoops, défis, saisons, Kévin, l'héritage).
- **Haters, rumeurs et réputation** : après un buzz, une vague de haters et 4 réponses possibles. De temps en temps, une rumeur et 4 façons d'y répondre. La réputation (0 à 100) change les vues (×0,9 à ×1,1) et les offres de sponsors.

## v1.7 : social et boutique (lot 5 des 50 idées)
- **Appli Amis** (`AppsSocial.luau`) : la liste de tes amis Roblox qui jouent à Creator Life, avec leur grade et leurs abonnés.
- **Visiter l'appart d'un ami** : on charge sa sauvegarde, on construit son loft le temps d'une visite filmée, puis on rentre chez soi (`Progression.VisiteAmi`). À la fin, on peut liker ou offrir 500 €.
- **Likes et cadeaux entre amis** : un like par ami et par jour (+10 × niveau abonnés pour lui), cadeaux de 100 à 5 000 € une fois par jour. Ça passe par une boîte aux lettres en DataStore (`CL_Social_v1`), même s'il est hors ligne.
- **Défi mondial de la semaine** : tous les joueurs ensemble (vues, vidéos, lives…), 5 défis en rotation. Paliers à 25, 50 et 100 % avec primes, et 1 Viral au bout. Les objectifs seront à régler après la sortie.
- **Parrainage** : chaque joueur a un code « CL-… ». Un nouveau joueur l'entre dans ses 10 premiers jours : 1 500 € et 3 idées pour lui, 2 500 € pour le parrain.
- **Phrase sur le Hall of Fame** : une phrase de 60 caractères (filtrée par Roblox) dans une bulle au-dessus de ta statue.
- **Carte de profil à partager** : plein écran, 4 styles (Classique, Néon, Or, ELYX), avatar, grade, stats, phrase et code ami, pour faire une capture.
- **Case VIP dans la récompense du jour** : bonus doré pour les VIP (jusqu'à +1 560 €/jour, un Viral le 7e jour). Les autres voient la case verrouillée avec un bouton vers le VIP.
- **Packs de saison** : Noël, Halloween, été, printemps (399 R$, une fois par saison, souvenir dans la collection), mis en avant avec un compte à rebours.
- **Bannière « Offres du jour » animée** : dégradé qui défile, reflet, horloge qui balance, cartes qui glissent.
- IDs Robux des packs de saison à créer sur le Creator Hub (à 0 pour l'instant).

## v1.8 : sortie (lot 6 des 50 idées)
- **Icône et vignettes** : icône 512 × 512 et 5 vignettes 1920 × 1080 en français et en anglais (`outils/sortie/gen.js` puis `shot.js`). Les images sont dans le dossier du projet `roblox-game-1/sortie/`.
- **Jeu en anglais** : `src/localisation/Traductions.csv` devient une LocalizationTable dans LocalizationService (333 textes traduits à la main). Le reste passe par la traduction automatique de Roblox : Creator Hub > Localization > source Français, ajouter Anglais, activer la traduction et la capture automatiques.
- **Page du jeu et plan de lancement** : titre, descriptions FR/EN, mots-clés, réglages à faire avant de publier et plan sur 4 semaines dans le doc « Creator Life · Kit de sortie ».

## v1.9 : nouvelle fin (retrouvailles, générique ELYX Studio, END)
- **Décor de fête sur la plage** (`DecorFin.luau`, partagé pour que l'aperçu puisse le vérifier) : allée de torches et de 6 photos souvenirs sur chevalets (tirées de ta partie : 1er sponsor, ta marque, la villa…), braseros, arche de ballons rouge/blanc/or avec la banderole « BRAVO … », ponton en bois, guirlandes lumineuses, longue table nappée, gâteau à 3 étages avec bougies et « 10M », cadeaux, poufs, écran géant « 10 000 000 », lanternes sur la mer, deux faisceaux de lumière.
- **Retrouvailles en 10 plans** (`FinClient.luau`) : drone au-dessus de la mer avec le titre « Chapitre final · Les retrouvailles », travelling dans l'allée, gros plans sur les photos, les parents se retournent, on se rejoint, l'étreinte avec la caméra qui tourne, 6 amis du quartier qui débarquent, le vœu (les bougies s'éteignent une à une), le feu d'artifice sur la mer, et la grue qui monte. Coucher de soleil réglé (couleurs chaudes, halo, rayons) puis la nuit tombe.
- **Générique ELYX Studio** : carton « ELYX STUDIO PRÉSENTE », puis 7 plans dans le vrai monde (loft, coin setup, rue des Lilas, Électro Comptoir, Hall of Fame, Grande Place, la plage) avec un rôle et le nom du créateur sur chacun (réglable dans `Config.Credits`), puis « Avec … dans le rôle principal » et le bilan de la partie.
- **Écran END** : les lettres E, N, D claquent une à une sur la fête de nuit et le feu d'artifice, trait de lumière, emblème ELYX, « Merci d'avoir joué ».
- **Et après** : « Retourner à l'appart et continuer » ou « Rester sur la plage » (la fête reste allumée 10 minutes). Le serveur attend ce choix (`fin_retour`) au lieu d'un minuteur.
- Aperçu : `lune run run.luau fin` (et `CFrame.lookAt` corrigé dans le harnais de l'aperçu : celui de Lune est transposé).
