# Zéro Abonné (nom de travail)

Un jeu Roblox **solo** : un jeune hérite de l'appartement de ses parents, monte son setup et part de zéro abonné pour devenir le créateur le plus suivi de la ville.

La vision complète est dans la présentation `zero-abonne-concept.pptx` (dossier du projet).

## Ce que contient le prototype (v0.1)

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

## Réglages à faire dans Studio

1. **Jeu solo** : *Paramètres du jeu > Places > Max Players = 1*. (Par sécurité, le serveur renvoie aussi un 2e joueur.)
2. **Sauvegarde** : *Paramètres du jeu > Sécurité > Activer l'accès aux services API*. Sans ça, la partie marche mais n'est pas sauvegardée.

## Structure du code

| Fichier | Rôle |
| --- | --- |
| `src/shared/Config.luau` | Tous les chiffres d'équilibrage (argent de départ, vues, buzz, boulot…) |
| `src/shared/Catalogue.luau` | Tous les objets : setup, lits, meubles, prix, niveaux, position dans l'appart |
| `src/shared/Niveaux.luau` | Les 10 niveaux de créateur |
| `src/shared/Formats.luau` | Les formats de vidéo (Short, gaming) et leurs titres |
| `src/server/Monde.luau` | Construit la ville, l'appart, le magasin ; affiche les objets et les cartons |
| `src/server/Partie.luau` | Les règles : filmer, acheter, travailler, dormir, ouvrir les cartons |
| `src/server/Donnees.luau` | La sauvegarde |
| `src/client/Interface.luau` | Barre d'infos, objectif, notifications, rapport du matin, lettre |
| `src/client/Intro.luau` | La scène d'intro |
| `src/client/Tournage.luau` | Le mini-jeu de tournage |

## Démarrer

Le projet utilise [Rojo](https://rojo.space).

1. Installer [Aftman](https://github.com/LPGhatguy/aftman), puis dans ce dossier : `aftman install`.
2. Installer le plugin Rojo dans Roblox Studio.
3. Lancer `rojo serve`, puis dans Studio : **Rojo > Connect**.
4. Ou fabriquer directement une place : `rojo build -o zero-abonne.rbxlx`, puis l'ouvrir dans Studio.

Pour revoir l'intro avec une partie déjà sauvegardée, il faut supprimer la sauvegarde (ou changer `NomDataStore` dans `Config.luau`).

## Prochains lots (voir la présentation)

2. Mini-jeux de montage et de miniature, tendances du jour.
3. Mode déco libre, faim et inspiration, petits boulots en mini-jeux.
4. Live avec chat, dons, sponsors.
5. Ville complète, créateurs PNJ, classement, collabs, événements.
