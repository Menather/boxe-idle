class_name FightSummary
extends RefCounted
## Explique un résultat avec ce qui a réellement pesé : écarts de stats pondérés par
## la formule rapide, puis faits marquants du combat.

const WHY_WON: Array[String] = [
	"Tes frappes pesaient plus lourd que les siennes.",
	"Tu étais plus rapide : c'est toi qui as choisi le tempo.",
	"Tu avais encore du souffle quand il cherchait le sien.",
	"Ta garde a fermé la porte à double tour.",
	"Ta technique a trouvé les ouvertures.",
	"Tu as encaissé sans broncher ce qui l'aurait couché."]
const WHY_LOST: Array[String] = [
	"Il frappait nettement plus fort que toi.",
	"Il était plus rapide et partait toujours le premier.",
	"Tu as manqué de souffle avant lui.",
	"Ta garde a laissé passer trop de coups.",
	"Il était plus propre, plus précis, plus malin.",
	"Ses coups t'ont fait plus mal que les tiens ne l'ont gêné."]


static func explain(player: Boxer, foe: Boxer, r: FightEngine.Result, holder: int) -> Dictionary:
	var won: bool = r.winner == 0
	var sign_: float = 1.0 if won else -1.0
	var weights: Array = Data.balance.fight_formula.weights
	var parts: Array = []
	for i in Boxer.STAT_COUNT:
		parts.append([weights[i] * (player.stats[i] - foe.stats[i]) * sign_, i])
	parts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var reasons: Array[String] = []
	for part: Array in parts.slice(0, 2):
		if part[0] > 0.08:
			reasons.append(Lang.t((WHY_WON if won else WHY_LOST)[part[1]]))
	var edge: float = FightFormula.style_edge(player, foe) * sign_
	if edge > 0.0:
		var mine: String = Data.styles[player.style].name.to_lower()
		var his: String = Data.styles[foe.style].name.to_lower()
		reasons.append(Lang.t("Affaire de styles : un %s gêne un %s.") % ([mine, his] if won else [his, mine]))
	var form: float = (r.form[0] - r.form[1]) * sign_
	if form > 5.0:
		reasons.append(Lang.t("Tu étais dans un grand soir." if won else "Ce n'était pas ton soir, et c'était le sien."))
	if holder == (1 if not won else 0):
		reasons.append(Lang.t("L'aura du tenant du titre a compté."))
	if reasons.is_empty():
		reasons.append(Lang.t("Il était meilleur sur le papier, mais le papier ne monte pas sur le ring." if won
			else "Tu avais les moyens de gagner. Ça s'est joué à quelques coups."))
	var downs: int = r.knockdowns[1 if won else 0]
	if downs > 0:
		reasons.append(Lang.t("Tu l'as envoyé au tapis %s." if won else "Tu es allé au tapis %s.") % (Lang.t("une fois") if downs == 1 else Lang.t("%d fois") % downs))
	return {"reasons": reasons.slice(0, 4), "advice": "" if won else _advice(player, foe)}


static func _advice(player: Boxer, foe: Boxer) -> String:
	var worst: int = 0
	for i in Boxer.STAT_COUNT:
		if foe.stats[i] - player.stats[i] > foe.stats[worst] - player.stats[worst]:
			worst = i
	if foe.stats[worst] <= player.stats[worst]:
		return Lang.t("Rien à changer. Récupère, et retentes-en un autre.")
	return Lang.t("Le plus gros écart : %s, %d contre %d.") % [Data.stat_labels[worst].to_lower(),
		int(player.stats[worst]), int(foe.stats[worst])]
