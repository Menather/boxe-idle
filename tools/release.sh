#!/bin/sh
# Fabrique tout ce qui se publie, dans build/ : sh tools/release.sh
#   build/itch.zip   version web pour itch.io, index.html à la racine, sans outils de test
#   build/web/       pour gh-pages : la même, plus atelier/, la page avec les outils de test,
#                    et guide/, le guide des joueurs. Le jeu et l'atelier y demandent la clé de la bêta
#   build/windows.zip          le .exe seul, pour les joueurs (l'application de Claude ne laisse pas télécharger un .exe nu)
#   build/atelier-windows.zip  le .exe et atelier.bat, qui l'ouvre avec les outils de test
set -e
cd "$(dirname "$0")/.."
rm -rf build/web build/windows build/itch.zip build/windows.zip build/atelier-windows.zip
mkdir -p build/web build/windows
godot --headless --path . --export-release Web build/web/index.html
python3 tools/patch_web.py build/web/index.js
godot --headless --path . --export-release Windows build/windows/one-round-at-a-time.exe
(cd build/web && python3 -m zipfile -c ../itch.zip ./*)
# L'atelier recharge les fichiers de la racine : même version, même adresse, donc mêmes parties.
mkdir build/web/atelier
sed 's|<head>|<head>\n<base href="../">\n<meta name="robots" content="noindex">|; s|"args":\[\]|"args":["--","--atelier"]|' \
	build/web/index.html > build/web/atelier/index.html
grep -q '"--atelier"' build/web/atelier/index.html
# Après itch.zip : seules les pages de github.io demandent la clé de la bêta.
python3 tools/lock_beta.py build/web/index.html build/web/atelier/index.html
printf 'start "" "%%~dp0one-round-at-a-time.exe" -- --atelier\r\n' > build/windows/atelier.bat
(cd build/windows && python3 -m zipfile -c ../windows.zip one-round-at-a-time.exe && python3 -m zipfile -c ../atelier-windows.zip ./*)
# Le guide des joueurs, à la version sortie sur itch.io : gh-pages est écrasée, il doit y être à chaque fois.
python3 tools/make_guide.py build/web/guide
touch build/web/.nojekyll
