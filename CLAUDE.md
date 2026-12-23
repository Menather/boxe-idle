# Conventions

Godot 4.8, GDScript typé, rendu Compatibility. Textes et commentaires en français, code en anglais.

- `scenes/` scènes, `scripts/` code, `tests/` tests headless, `tools/` outils hors jeu.
- `build/` et les `.exe` ne vont jamais dans Git.
- L'export web reste sans threads : GitHub Pages n'envoie pas les en-têtes COOP/COEP.
- Commiter les fichiers `.uid` générés par Godot.

## Commandes

```sh
godot --headless --path . --import                                   # une fois après un clone
godot --headless --path . --script res://tests/run_tests.gd          # tests
mkdir -p build/web build/windows
godot --headless --path . --export-release Web build/web/index.html
godot --headless --path . --export-release Windows build/windows/boxe-idle.exe
node tools/check_web.js build/web build/web.png                      # essai de l'export dans Chromium
```

Capture native : `xvfb-run -a godot --path . --write-movie build/shot.png --fixed-fps 10 --quit-after 5`
