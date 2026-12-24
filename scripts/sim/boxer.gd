class_name Boxer
extends RefCounted
## Un boxeur, joueur compris. Les stats suivent l'ordre de balance.json > stats > ids.

const STAT_COUNT: int = 6

var id: int = 0
var first_name: String = ""
var last_name: String = ""
var nickname: String = ""
var country: int = 0
var style: int = 0
var birth_week: int = 0
var stats: PackedFloat32Array = [0, 0, 0, 0, 0, 0]
## Haut de la fourchette de chaque stat, fixé pour toute la carrière. À zéro pour le
## joueur : son plafond vient du matériel.
var caps: PackedFloat32Array = [0, 0, 0, 0, 0, 0]
var retire_age: float = 0.0
var points: float = 0.0
## Popularité de 0 à 100, montrée par niveaux nommés : elle remplit les salles et fixe les
## bourses du joueur. Négative quand une ancienne sauvegarde ne la contient pas.
var reputation: float = 0.0
var wins: int = 0
var losses: int = 0
var kos: int = 0
## Positif : victoires d'affilée. Négatif : défaites d'affilée.
var streak: int = 0
var next_fight: int = 0
var last_opponent: int = -1
## Index de la ceinture détenue dans World.belts, ou -1.
var belt: int = -1
var is_player: bool = false
## Place au classement mondial, à partir de 1, tenue par World. 0 hors classement.
var rank: int = 0


func full_name() -> String:
	return ("%s %s" % [first_name, last_name]).strip_edges()


func level() -> float:
	return (stats[0] + stats[1] + stats[2] + stats[3] + stats[4] + stats[5]) / 6.0


## Bas de la fourchette d'une stat.
func low(stat: int) -> float:
	return caps[stat] - Data.balance.world.stat_range


func age(week: int) -> float:
	return (week - birth_week) / float(Data.balance.time.weeks_per_year)


func fights() -> int:
	return wins + losses


func record() -> String:
	return tally_text(wins, losses, kos)


static func tally_text(won: int, lost: int, by_ko: int) -> String:
	return Lang.t("%d V - %d D (%d KO)") % [won, lost, by_ko]


## Le surnom dans la langue du jeu, quelle que soit celle où il a été donné.
func called() -> String:
	return Data.twin(nickname)


## Les 0.0 tiennent la place de données disparues, pour relire les anciennes sauvegardes.
func to_array() -> Array:
	return [id, first_name, last_name, nickname, country, style, birth_week, stats, caps, 0.0,
		0.0, retire_age, points, wins, losses, kos, streak, next_fight, last_opponent, belt, is_player, reputation]


static func from_array(a: Array) -> Boxer:
	var b: Boxer = Boxer.new()
	b.id = a[0]
	b.first_name = a[1]
	b.last_name = a[2]
	b.nickname = a[3]
	b.country = a[4]
	b.style = a[5]
	b.birth_week = a[6]
	b.stats = a[7]
	b.caps = a[8]
	b.retire_age = a[11]
	b.points = a[12]
	b.wins = a[13]
	b.losses = a[14]
	b.kos = a[15]
	b.streak = a[16]
	b.next_fight = a[17]
	b.last_opponent = a[18]
	b.belt = a[19]
	b.is_player = a[20]
	b.reputation = a[21] if a.size() > 21 else -1.0
	return b
