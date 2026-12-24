#!/bin/sh
# Fabrique tout ce qui se publie, dans build/ : sh tools/release.sh
#   build/itch.zip   version web pour itch.io, index.html à la racine, sans outils de test
#   build/web/       pour gh-pages : la même, plus atelier/, la page avec les outils de test
#   build/windows/   le .exe, et atelier.bat qui l'ouvre avec les outils de test
set -e
cd "$(dirname "$0")/.."
rm -rf build/web build/windows build/itch.zip
mkdir -p build/web build/windows
godot --headless --path . --export-release Web build/web/index.html
godot --headless --path . --export-release Windows build/windows/one-round-at-a-time.exe
(cd build/web && python3 -m zipfile -c ../itch.zip ./*)
# L'atelier recharge les fichiers de la racine : même version, même adresse, donc mêmes parties.
mkdir build/web/atelier
sed 's|<head>|<head>\n<base href="../">\n<meta name="robots" content="noindex">|; s|"args":\[\]|"args":["--","--atelier"]|' \
	build/web/index.html > build/web/atelier/index.html
grep -q '"--atelier"' build/web/atelier/index.html
printf 'start "" "%%~dp0one-round-at-a-time.exe" -- --atelier\r\n' > build/windows/atelier.bat
touch build/web/.nojekyll
