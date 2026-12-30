# Compteur d'étapes

Combien de parties atteignent chaque étape, sans savoir qui joue. Le jeu (`scripts/ui/step_counter.gd`) envoie `POST /version/étape` ; `worker.js`, chez Cloudflare, ajoute 1 au total du jour dans une base D1. L'adresse est dans `data/counter.json` : vide, le jeu n'envoie rien et ne montre pas le bouton.

## Installer

1. Base D1 `etapes` : dans sa Console, coller les deux lignes de `schema.sql`, l'une après l'autre.
2. Worker `etapes` : coller `worker.js`, puis lier la base sous le nom `DB`.
3. Dans les réglages du Worker, couper les journaux (Observability, Workers Logs).
4. Écrire l'adresse du Worker, sans barre à la fin, dans `data/counter.json`.

## Lire

Dans la Console de la base :

- `SELECT * FROM bilan` : une ligne par version où les parties ont commencé.
- `SELECT * FROM totals ORDER BY day DESC` : le détail par jour, en temps universel.

Ce sont des parties, pas des personnes : hors-ligne et bloqueurs en font manquer.
