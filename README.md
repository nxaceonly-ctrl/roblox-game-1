# roblox-game-1

Le premier « vrai » jeu Roblox de Seven. Le concept n'est pas encore choisi ; pistes en cours :

- survie en coop ;
- obby d'aventure narratif ;
- arène PvP.

## Structure du projet

Le projet utilise [Rojo](https://rojo.space) pour synchroniser le code du dossier `src/` avec Roblox Studio.

| Dossier       | Dans Roblox Studio                                   | Rôle                                   |
| ------------- | ---------------------------------------------------- | -------------------------------------- |
| `src/server`  | `ServerScriptService > Server`                       | Code serveur (règles, données, PNJ…)   |
| `src/client`  | `StarterPlayer > StarterPlayerScripts > Client`      | Code joueur (interface, caméra, input) |
| `src/shared`  | `ReplicatedStorage > Shared`                         | Modules partagés (config, utilitaires) |

Le fichier `default.project.json` décrit ce lien entre les dossiers et le jeu.

## Démarrer

1. Installer [Aftman](https://github.com/LPGhatguy/aftman), puis dans ce dossier :
   ```bash
   aftman install
   ```
   Ça installe Rojo, Selene (vérification du code) et StyLua (mise en forme) aux versions de `aftman.toml`.
2. Installer le plugin Rojo dans Roblox Studio (`rojo plugin install`, ou depuis la boutique de plugins).
3. Lancer le serveur Rojo :
   ```bash
   rojo serve
   ```
4. Dans Roblox Studio, ouvrir une place, cliquer sur **Rojo > Connect**.
5. Lancer le jeu (**Play**) : la sortie doit afficher `[Serveur] roblox-game-1 v0.1.0 démarré`.

Pour fabriquer un fichier de place sans Studio : `rojo build -o roblox-game-1.rbxlx`.

## Outils conseillés (VS Code)

Les extensions recommandées sont listées dans `.vscode/extensions.json` : Rojo, Luau LSP, StyLua et Selene.

```bash
selene src     # cherche les erreurs courantes
stylua src     # met le code en forme
```
