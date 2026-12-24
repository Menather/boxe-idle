class_name ReignList
extends RankingList
## Palmarès d'une ceinture : un règne par ligne, le plus récent en haut.


func _draw_row(i: int, y: float) -> void:
	var font: Font = ThemeDB.fallback_font
	var r: Dictionary = entries[i]
	var color: Color = _stripe(i, y, r.player)
	var now: bool = r.to < 0
	if now:
		draw_string(Poster.FONT, Vector2(12, y + 25), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, colors.main if not r.player else colors.paper)
	if Phone.on:
		_draw_phone_row(y, color, r.name, "%s · %s · %s" % [Data.countries[r.country].id, Poster.span((world.week if now else r.to) - r.from, true), Lang.t("%d déf.") % r.defenses],
			Lang.t("en cours") if now else Lang.t("il y a %s") % Poster.span(world.week - r.to, true))
		return
	draw_string(font, Vector2(42, y + 23), r.name, HORIZONTAL_ALIGNMENT_LEFT, size.x - 348, 17, color)
	draw_string(Poster.FONT, Vector2(size.x - 298, y + 25), Data.countries[r.country].id, HORIZONTAL_ALIGNMENT_LEFT, 50, 18, color)
	draw_string(font, Vector2(size.x - 252, y + 23), Poster.span((world.week if now else r.to) - r.from, true), HORIZONTAL_ALIGNMENT_RIGHT, 60, 15, color)
	draw_string(font, Vector2(size.x - 190, y + 23), Lang.t("%d déf.") % r.defenses, HORIZONTAL_ALIGNMENT_RIGHT, 62, 15, color)
	draw_string(font, Vector2(size.x - 128, y + 23), Lang.t("en cours") if now else Lang.t("il y a %s") % Poster.span(world.week - r.to, true),
		HORIZONTAL_ALIGNMENT_RIGHT, 116, 15, color)
