# Opération Minuit (nom de travail)

Jeu Roblox de braquage **en équipe, de 3 à 8 joueurs**, où les rôles s'adaptent à la taille du groupe.
Pas de mode solo : personne ne peut réussir seul.

## Ce qui est jouable (v0.2, premier prototype)

- **QG** : les joueurs montent sur la zone verte. À 3 joueurs ou plus, un décompte de 10 s lance la mission.
- **Rôles selon le nombre de joueurs** :

  | Joueurs | Rôles                                                     |
  | ------- | --------------------------------------------------------- |
  | 3       | Hacker, Voleur, Guetteur / Tireur                         |
  | 4       | + Chauffeur                                               |
  | 5       | + Artificier                                              |
  | 6       | + Infiltré                                                |
  | 7       | + Médecin                                                 |
  | 8       | + Tireur d'élite (le guetteur et le tireur se séparent)   |

- **La bijouterie** (construite par le code, rien à modéliser) : vitrines, salle de sécurité, coffre, van de fuite.
- **Gardes** qui font leur ronde (leur lampe montre où ils regardent) et **caméras** qui balaient les pièces.
  Un garde qui te voit s'arrête et te fixe (`?`). En Suspicion, il vient voir et fouille l'endroit.
  En Alerte, il te court après (`!`) et te frappe à la matraque : 15 dégâts par coup. Sans sac tu peux le semer, avec un sac il te rattrape.
  En Alerte, ils ont aussi un **taser** : de loin, ils te paralysent 2 s.
- **Renforts radio** : un garde qui enquête appelle ses collègues proches, qui viennent fouiller avec lui.
- **À terre et menotté** : sans vie, tu ne meurs pas, tu tombes à terre (ton sac aussi). Un coéquipier peut te relever (le médecin, 3 fois plus vite).
  Après 30 s sans aide, tu es arrêté et enfermé dans la cage du **fourgon de police** garé dans la rue. L'équipe peut ouvrir la cage pour te libérer.
  Si toute l'équipe est à terre ou arrêtée, le casse est raté. Un joueur resté en cage à la fin n'a pas sa part.
- **Assommer un garde** : approche-toi **par derrière** et maintiens E. Raté de face, il te repère.
  Le corps peut être porté (E) puis posé (G) : cache-le, car un garde ou une caméra qui le trouve fait grimper l'alarme.
- **Civils** : des agents d'entretien travaillent de nuit. S'ils te voient, ils courent vers un téléphone d'urgence (rouge) pour appeler la police.
  Intimide-les (E) avant : ils lèvent les mains et ne bougent plus. L'infiltré passe pour un collègue.
- **Jauge d'alarme à 3 niveaux** : Calme, Suspicion (`?` au-dessus du garde), Alerte (`!`, lumières rouges, la police arrive).
- **Butin** : vitrines (bijoux) et coffre (or). Un sac ralentit et empêche de sauter. Il faut le déposer à l'arrière du van.
- **Fuite** : tout le monde dans la zone bleue du van, puis « Partir ! » et on conduit jusqu'à la sortie de la ville. On n'abandonne personne.
- **Difficulté croissante** : plus de gardes, plus de caméras et moins de temps avant la police quand l'équipe grandit, mais un butin multiplié.

### Ce que fait chaque rôle

| Rôle            | Capacité                                                                                         |
| --------------- | ------------------------------------------------------------------------------------------------ |
| Hacker          | Voit les caméras à travers les murs. Pirate le terminal : caméras coupées 60 s + code du coffre. |
| Voleur          | Voit le butin à travers les murs. Casse et ramasse 2 fois plus vite. Seul à pouvoir taper le code. |
| Guetteur        | Voit les gardes à travers les murs. **F** : marque un garde pour toute l'équipe.                 |
| Chauffeur       | Seul à pouvoir démarrer le van, et c'est lui qui conduit pendant la fuite.                       |
| Artificier      | Peut faire sauter la porte du coffre (sans code, mais l'alarme passe en Alerte).                 |
| Infiltré        | Gardes et civils ne se méfient pas de lui (les caméras, si). Avec un sac, il redevient suspect.  |
| Médecin         | Relève les joueurs à terre 3 fois plus vite et les soigne entièrement.                           |
| Tireur d'élite  | Peut aussi marquer les gardes.                                                                   |

### Van, fuite et police

- **Cinématique d'arrivée** : l'équipe arrive dans un van de « Nettoyage Éclair » (sa couverture), la caméra tourne autour, puis les portes arrière s'ouvrent.
- **Le van** : portes arrière, phares, sièges. Chaque sac déposé à l'arrière s'y empile.
- **Fuite au volant** : « Partir ! » (R) installe tout le monde dans le van. Le chauffeur (ou celui qui a donné le départ) conduit
  avec Z/Q/S/D ou W/A/S/D (manette et tactile aussi) jusqu'au portique de **sortie de la ville**, au bout de l'avenue. Les chocs abîment le van.
- **Police** : si l'alarme a sonné pendant le casse, des voitures de police (gyrophares rouge et bleu) vous prennent en chasse
  et deux **barrages** bloquent l'avenue, avec un seul passage étroit. Si le van est détruit, le casse est raté. Un casse silencieux se termine par une fuite tranquille.

### Bâtiment et ambiance

- **Bijouterie détaillée** : tapis rouge, colonnes en marbre, lustres en cristal, présentoirs muraux, miroir, plantes, caisse enregistreuse,
  baies de serveurs qui clignotent, cartons, mur de coffres individuels, auvent et fausses vitrines sur la façade.
- **Verre qui vole en éclats** quand on casse une vitrine, **fumée et étincelles** quand l'artificier fait sauter le coffre.
- **Rue de nuit sous la pluie** : pluie (coupée sous un toit), flaques qui reflètent, lampadaires, café et pharmacie aux enseignes néon,
  voitures garées, feu orange clignotant, brume et nuages bas.
- **Éclairage** : moteur d'éclairage « Future » (ombres et reflets), halo autour des néons, teinte bleutée la nuit qui pulse en rouge en Alerte.
- **Alarme** : gyrophares rouges qui tournent dans la bijouterie et lumières qui clignotent en Alerte.
- **Accès par le toit** : une échelle de secours sur le côté gauche du bâtiment mène au toit. La trappe d'aération descend dans
  le couloir arrière, et une grille dans ce couloir permet de remonter. Ni gardes ni caméras sur le toit !
- **Musique dynamique** : calme, tension en Suspicion, alerte pendant l'Alerte et la course-poursuite, avec alarme, sirène et pluie.

### Ajouter les sons et la musique

Roblox n'autorise que les sons publiés sur sa boutique, alors les identifiants sont à choisir soi-même :

1. Dans Studio, ouvrir la **Boîte à outils** (Toolbox), onglet **Audio**, et chercher par exemple « rain », « police siren », « alarm », « glass break », « explosion », ou une musique calme/tendue.
2. Clic droit sur un son > **Copier l'ID de l'élément**.
3. Coller le nombre dans `src/shared/Config.luau`, partie `Sons` (ex. `Sirene = "1234567890"`).

Tant qu'un identifiant est vide, le son correspondant ne joue simplement pas.

### Les cinq casses (tableau des cibles au fond du QG)

Avant de partir, n'importe qui choisit la cible sur le **tableau du fond du QG** (touche **E** devant un panneau).

| Casse | Ce qui change |
| ----- | ------------- |
| **Bijouterie Éclat** ★ | Le casse d'origine : vitrines, petit coffre à code. |
| **Banque du Port** ★★★ | Six caisses derrière les guichets, salle forte avec lingots et coffrets privés. Le bon code coupe seulement la serrure : il faut **installer la perceuse** (45 s) et la **relancer** à chaque blocage (l'artificier va deux fois plus vite). Un garde de plus. |
| **Musée des Beaux-Arts** ★★★ | **Lasers** dans les galeries (certains montent et descendent) : les traverser fait bondir l'alarme. Le hacker les coupe 75 s au **disjoncteur** du local technique. Les **grands tableaux** (8 000 $) se décrochent et se portent **à deux** : seul, on avance à peine. |
| **Casino Lune d'Or** ★★★★ | Beaucoup de clients qui paniquent et courent aux téléphones. Caisses de jetons, salle de comptage pleine de liasses. **Jackpot** : faire sonner une machine à sous attire les gardes du coin (diversion). Un garde de plus. |
| **Train blindé** ★★★★ | Gare de fret de nuit. Le hacker pirate le poste d'aiguillage, wagon postal (accès par le toit), wagon blindé plein de lingots. **Le train repart au bout de 6 minutes** avec tout ce qui est encore à bord. |

### Progression, boutique et interface

- **Argent gardé** : ta part de chaque casse réussi s'ajoute à ton argent (affiché en haut à droite au QG et dans le classement). Il est sauvegardé avec un DataStore.
  Dans Studio, la sauvegarde ne marche que sur une place **publiée** avec *Game Settings > Security > Enable Studio Access to API Services* ; sinon la partie marche quand même mais rien n'est gardé.
- **Boutique** : comptoir doré à droite dans le QG (touche **E**). Trois onglets :
  - **Masques** (purement esthétiques) : Nuit noire, Renard, Crâne, Néon cyan, Clown triste. Le **masque en or** demande 5 casses réussis, le **Fantôme** 3 casses dont un sans aucune alerte.
  - **Équipement** : chaussures silencieuses (gardes -20 %), brouilleur de poche (caméras -30 %), gilet rembourré (coups -30 %), kit de pro (actions 25 % plus rapides).
  - **Améliorations du van** sur 3 niveaux : blindage (+25 de résistance), moteur (+6 de vitesse max), pneus sport (+15 % de braquage). En mission, le van prend le meilleur niveau de l'équipe.
- **Écran de fin** : chaque critère est noté de **S** à **D** (discrétion, butin, rapidité, esprit d'équipe, fuite) et donne une note finale. S rapporte +30 %, A +15 %, B +5 %.
- **Minimap** en bas à gauche : toi (flèche), tes coéquipiers (couleur du rôle), le van, la police, la sortie pendant la fuite. Les gardes y apparaissent pour le guetteur et le tireur d'élite, ou quand ils sont marqués.

### Personnages

- **Tenue de casse** : pendant la mission, chacun porte une combinaison sombre, une bande de la couleur de son rôle et un masque.
  Chaque rôle a son accessoire : casque audio et ordinateur (hacker), bonnet et gants (voleur), jumelles et béret (guetteur),
  casquette (chauffeur), casque et gilet orange (artificier), brassard à croix rouge (médecin). L'infiltré porte l'uniforme vert des agents d'entretien, sans masque.
  Tes vêtements te sont rendus au retour au QG.
- **Poses** (avatars R15) : on voit les joueurs pirater, casser, ramasser, relever un coéquipier, menacer, porter un sac lourd ou un corps.
- **Gardes détaillés** : uniforme, casquette à visière, radio à la ceinture, lampe torche à la main, matraque, jambes qui marchent.
- **Emotes d'équipe** : touches **1** « Par ici ! », **2** « Attends ! », **3** « Garde ! », **4** « Bien joué ! » (bulle au-dessus de la tête et geste).

Touche **G** : lâcher son sac (pour le passer à un coéquipier) ou poser le garde assommé que tu portes.

Le code du coffre n'est connu **que du hacker** : il doit le dire au voleur. Un mauvais code fait monter l'alarme.

Dehors, l'équipe passe pour de simples passants. Ce sont les joueurs **dans la bijouterie** ou **avec un sac** que les gardes et les caméras repèrent.

## Tester dans Roblox Studio

### Méthode rapide (sans rien installer)

1. Récupérer le fichier `operation-minuit.rbxlx` (ou le fabriquer avec `rojo build -o operation-minuit.rbxlx`).
2. L'ouvrir dans Roblox Studio (**Fichier > Ouvrir depuis un fichier**).
3. Cliquer sur **Play** (F5). Dans Studio, un casse peut se lancer **à 1 joueur pour tester** : tu as alors les 3 rôles de base en même temps.

### Méthode Rojo (pour modifier le code en direct)

1. Installer [Aftman](https://github.com/LPGhatguy/aftman), puis dans ce dossier :
   ```bash
   aftman install
   ```
2. Installer le plugin Rojo dans Studio : `rojo plugin install`.
3. Lancer `rojo serve` dans ce dossier.
4. Dans Studio, créer une place **Baseplate**, ouvrir l'onglet **Plugins > Rojo** et cliquer sur **Connect**.
5. Cliquer sur **Play**. Chaque fichier modifié dans `src/` est envoyé à Studio tout seul.

### Tester à plusieurs dans Studio

Onglet **Test** > partie **Clients et serveurs** : choisir **Serveur local**, **3 joueurs**, puis **Démarrer**.
Studio ouvre une fenêtre par joueur : faire monter les 3 personnages sur la zone verte pour voir la vraie répartition des rôles.

### Petit parcours de test

1. Monter sur la zone verte et attendre le décompte.
2. Arrivé dans la rue : lire sa carte de rôle (en haut à gauche) et les objectifs (en haut à droite).
3. Entrer, aller dans la **salle de sécurité** (porte sur le côté gauche de la boutique) et maintenir **E** sur le terminal bleu : les caméras s'éteignent et le code s'affiche sur la carte de rôle.
4. Casser une vitrine, porter le sac jusqu'à l'arrière du **van** (zone bleue dans la rue) et le déposer.
5. Aller au fond, taper le code sur le **clavier rouge** à gauche de la porte du coffre (au fond à droite du bâtiment), prendre l'or.
6. Se faire voir exprès par un garde : il te fixe, vient voir quand la jauge passe en Suspicion, puis te poursuit et te frappe en Alerte.
7. Tout le monde dans la zone bleue, puis **R** à l'arrière du van pour partir. Conduis jusqu'au portique « Sortie de la ville ». Les résultats s'affichent, puis retour au QG.

## Réglages

Tous les chiffres sont dans `src/shared/Config.luau` (vitesse des gardes, montée de l'alarme, durée des caméras coupées, valeur du butin…) et `src/shared/Difficulte.luau` (gardes, caméras et délai de la police selon la taille de l'équipe).
Pour désactiver le test à 1 joueur dans Studio : `TestSoloDansStudio = false`.

## Structure du projet

Le projet utilise [Rojo](https://rojo.space) pour synchroniser le code du dossier `src/` avec Roblox Studio.

| Dossier      | Dans Roblox Studio                              | Contenu                                                           |
| ------------ | ----------------------------------------------- | ----------------------------------------------------------------- |
| `src/server` | `ServerScriptService > Server`                  | Boucle de jeu, carte, gardes, caméras, alarme, butin, capacités ; `Batiments/` = un fichier par casse |
| `src/client` | `StarterPlayer > StarterPlayerScripts > Client` | Interface, vision des rôles, touches et clavier du coffre         |
| `src/shared` | `ReplicatedStorage > Shared`                    | Réglages, rôles, difficulté                                       |

## Outils conseillés (VS Code)

Les extensions recommandées sont listées dans `.vscode/extensions.json` : Rojo, Luau LSP, StyLua et Selene.

```bash
selene src     # cherche les erreurs courantes
stylua src     # met le code en forme
```

## Pas encore fait (prochaines étapes)

Phase de repérage, niveaux de rôle, vrais modèles 3D et sons. Les nouveaux casses sont à équilibrer après les premiers tests.
