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

- **La bijouterie** (construite par le code, rien à modéliser) : vitrines, salle de sécurité, coffre, camion de fuite.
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
- **Butin** : vitrines (bijoux) et coffre (or). Un sac ralentit et empêche de sauter. Il faut le déposer dans le camion.
- **Fuite** : tout le monde dans la zone bleue du camion, puis « Partir ! ». On n'abandonne personne.
- **Difficulté croissante** : plus de gardes, plus de caméras et moins de temps avant la police quand l'équipe grandit, mais un butin multiplié.

### Ce que fait chaque rôle

| Rôle            | Capacité                                                                                         |
| --------------- | ------------------------------------------------------------------------------------------------ |
| Hacker          | Voit les caméras à travers les murs. Pirate le terminal : caméras coupées 60 s + code du coffre. |
| Voleur          | Voit le butin à travers les murs. Casse et ramasse 2 fois plus vite. Seul à pouvoir taper le code. |
| Guetteur        | Voit les gardes à travers les murs. **F** : marque un garde pour toute l'équipe.                 |
| Chauffeur       | Seul à pouvoir démarrer le camion.                                                               |
| Artificier      | Peut faire sauter la porte du coffre (sans code, mais l'alarme passe en Alerte).                 |
| Infiltré        | Gardes et civils ne se méfient pas de lui (les caméras, si). Avec un sac, il redevient suspect.  |
| Médecin         | Relève les joueurs à terre 3 fois plus vite et les soigne entièrement.                           |
| Tireur d'élite  | Peut aussi marquer les gardes.                                                                   |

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
4. Casser une vitrine, porter le sac jusqu'au **camion** (zone bleue dans la rue) et le déposer.
5. Aller au fond, taper le code sur le **clavier rouge** à gauche de la porte du coffre (au fond à droite du bâtiment), prendre l'or.
6. Se faire voir exprès par un garde : il te fixe, vient voir quand la jauge passe en Suspicion, puis te poursuit et te frappe en Alerte.
7. Tout le monde dans la zone bleue, puis **R** sur le camion pour partir. Les résultats s'affichent, puis retour au QG.

## Réglages

Tous les chiffres sont dans `src/shared/Config.luau` (vitesse des gardes, montée de l'alarme, durée des caméras coupées, valeur du butin…) et `src/shared/Difficulte.luau` (gardes, caméras et délai de la police selon la taille de l'équipe).
Pour désactiver le test à 1 joueur dans Studio : `TestSoloDansStudio = false`.

## Structure du projet

Le projet utilise [Rojo](https://rojo.space) pour synchroniser le code du dossier `src/` avec Roblox Studio.

| Dossier      | Dans Roblox Studio                              | Contenu                                                           |
| ------------ | ----------------------------------------------- | ----------------------------------------------------------------- |
| `src/server` | `ServerScriptService > Server`                  | Boucle de jeu, carte, gardes, caméras, alarme, butin, capacités   |
| `src/client` | `StarterPlayer > StarterPlayerScripts > Client` | Interface, vision des rôles, touches et clavier du coffre         |
| `src/shared` | `ReplicatedStorage > Shared`                    | Réglages, rôles, difficulté                                       |

## Outils conseillés (VS Code)

Les extensions recommandées sont listées dans `.vscode/extensions.json` : Rojo, Luau LSP, StyLua et Selene.

```bash
selene src     # cherche les erreurs courantes
stylua src     # met le code en forme
```

## Pas encore fait (prochaines étapes)

Phase de repérage, véhicule qui roule, police en vagues,
progression (QG, niveaux de rôle, notoriété), autres lieux (banque, musée…), vrais modèles 3D et sons.
