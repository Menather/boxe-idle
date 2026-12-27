#!/bin/sh
# Met en ligne le guide seul : sh tools/publish_guide.sh [--essai]
# Le jeu en ligne sur github.io ne bouge pas : seul le dossier guide/ de gh-pages est remplacé.
# --essai prépare tout et montre ce qui changerait, sans rien envoyer.
set -e
cd "$(dirname "$0")/.."
python3 tools/make_guide.py build/guide
git fetch -q --depth 1 origin gh-pages
before=$(git rev-parse FETCH_HEAD)
# Des index à part : ni la branche ni les fichiers en cours ne bougent.
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
store=$(git rev-parse --absolute-git-dir)
guide=$(cd build/guide && export GIT_INDEX_FILE="$work/guide" && git --git-dir="$store" --work-tree=. add -A -f . && git --git-dir="$store" write-tree)
export GIT_INDEX_FILE="$work/site"
git read-tree "$before"
git rm -rqf --cached --ignore-unmatch guide
git read-tree --prefix=guide/ "$guide"
tree=$(git write-tree)
if [ -n "$(git diff --name-only "$before" "$tree" -- . ':!guide')" ]; then
	echo "Autre chose que le guide changerait : rien n'est envoyé." >&2
	exit 1
fi
git diff --stat "$before" "$tree" | tail -40
[ "$1" = "--essai" ] && exit 0
# Un seul commit, comme à chaque publication ; refusé si quelqu'un a publié entre-temps.
new=$(git commit-tree "$tree" -m "$(git log -1 --format=%s "$before" | sed 's/, guide à jour$//'), guide à jour")
git push --force-with-lease="gh-pages:$before" origin "$new:refs/heads/gh-pages"
