# Aperçu 3D hors de Studio

Construit l'appart avec le vrai code du jeu (via [Lune](https://github.com/lune-org/lune)), puis le rend en 3D avec three.js dans Chromium (Playwright). Pratique pour voir le décor sans ouvrir Studio. Le rendu est approché : pas les textures ni l'éclairage Future de Roblox.

```sh
cd outils/apercu
npm i three playwright
REPO=../.. lune run run.luau            # écrit scene.json (mode "plein" : tous les objets installés)
node shot.js '{"salon":{"pos":[-6,7,-44],"at":[-16,4,-25]}}'   # écrit salon.png
```

## Test des sauvegardes

`lune run test_donnees.luau` simule deux serveurs avec un faux DataStore : verrou de session, reprise d'un verrou abandonné, copies de secours, restauration, reprise d'une ancienne sauvegarde.
