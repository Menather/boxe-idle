#!/bin/bash
# Fabrique les GIF de promotion : tools/make_gifs.sh dossier [gala|couverture] [adversaire : ours, facteur, robot]
# Godot filme (Movie Maker), ffmpeg convertit avec une palette optimisée, gifsicle (facultatif) tasse. Rien ne va dans le jeu.
set -e
mkdir -p "${1:-build/promo}"
out=$(cd "${1:-build/promo}" && pwd)
only=${2:-tout}
foe=${3:-ours}
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# film script largeur hauteur images/s argument : filme dans $tmp ; $first et $count disent quoi garder.
# Movie Maker prend la taille dans project.godot : on lui prête une copie du projet, en liens, à la bonne taille.
film() {
	mkdir "$tmp/projet"
	ln -s "$root"/* "$root/.godot" "$tmp/projet/"
	rm "$tmp/projet/project.godot"
	sed "s/^window\/size\/viewport_width=.*/window\/size\/viewport_width=$2/; s/^window\/size\/viewport_height=.*/window\/size\/viewport_height=$3/" \
		"$root/project.godot" > "$tmp/projet/project.godot"
	xvfb-run -a -s "-screen 0 $2x$3x24" godot --path "$tmp/projet" --fixed-fps "$4" --quit-after 400 \
		--write-movie "$tmp/f.png" --script "res://tools/$1.gd" -- "$5" --lang=en > "$tmp/log" 2>&1 || true
	read -r _ first last < <(grep '^FILM' "$tmp/log") || { cat "$tmp/log" >&2; exit 1; }
	count=$((last - first + 1))
	rm -r "$tmp/projet"
}

# gif nom taille images/s couleurs perte : une palette pour tout le film, sans tramage, qui scintillerait.
gif() {
	ffmpeg -v error -y -framerate "$3" -start_number "$first" -i "$tmp/f%08d.png" -frames:v "$count" -filter_complex \
		"scale=$2:flags=lanczos,split[a][b];[a]palettegen=max_colors=$4:stats_mode=full[p];[b][p]paletteuse=dither=none:diff_mode=rectangle" "$out/$1.gif"
	if command -v gifsicle > /dev/null; then
		gifsicle -b -O3 --lossy="$5" "$out/$1.gif"
	fi
	rm -f "$tmp"/f*
	ls -l "$out/$1.gif"
}

if [ "$only" != couverture ]; then
	film film_gala 1280 720 15 "$foe"
	gif gala 640:360 15 20 30
fi
if [ "$only" != gala ]; then
	film film_cover 1260 1000 25 ""
	gif couverture-animee 630:500 25 200 0
fi
