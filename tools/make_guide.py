"""Fabrique le guide en ligne : python3 tools/make_guide.py [dossier] [--version 1.6.0]

Textes dans guide/fr.html et guide/en.html, mots des tableaux dans guide/words.json. Les chiffres et
les noms viennent de data/, lus dans le code de la version sortie (web/released.json) : le guide ne
décrit jamais ce que les joueurs n'ont pas. --version montre celui d'une autre version, pour relire.

  {{career.weeks_fight}}   une valeur de balance.json (ou d'un fichier nommé : {{rivals.after_fights}}) ;
                           après |, son écriture : % (0.15 en 15 %), n% (60 en 60 %), x (2.0 en 2 fois), €
  {{table stats}}          un tableau, voir la fonction t_stats
  {{img combat | légende}} une capture de guide/img/<langue>/
  [[depuis 1.6.0]] ... [[fin]]   seulement à partir de cette version ; [[avant 1.6.0]] pour l'inverse

  --images dossier fr      range les captures de tools/shots_guide.gd dans guide/img/fr/
  --numbers                les nombres recalculés ici, comparés au jeu par test_guide"""
import hashlib, html, json, math, re, shutil, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "guide"
SITE = "https://menather.github.io/boxe-idle/guide/"
ITCH = "https://menather.itch.io/one-round-at-a-time"
NBSP = "\u00a0"
# Ce qu'on garde de chaque capture, en parts de l'image : gauche, haut, droite, bas.
PANEL = (0.57, 0.1, 1, 1)
CROPS = {"combats": PANEL, "sponsors": PANEL, "classement": PANEL, "auto": (0.267, 0.045, 0.735, 0.975)}
SCOPES = ["nation", "continent", "world"]


def stop(why):
    sys.exit("GUIDE : " + why)


def order(version):
    return [int(part) for part in version.split(".")]


def git(*args):
    return subprocess.run(["git", "-C", str(ROOT), *args], capture_output=True, text=True)


def commit_of(version):
    """Le dernier état de main qui portait ce numéro ; vide si c'est celui d'ici."""
    here = re.search(r'config/version="(.+)"', (ROOT / "project.godot").read_text(encoding="utf-8"))[1]
    if version == here:
        return ""
    newer = ""
    for commit in git("log", "--first-parent", "--format=%H", "--", "project.godot").stdout.split():
        if newer and f'config/version="{version}"' in git("show", f"{commit}:project.godot").stdout:
            # Tout ce qui a suivi, jusqu'au numéro d'après, en fait partie.
            return git("rev-parse", f"{newer}~1").stdout.strip()
        newer = commit
    stop(f"version {version} introuvable dans l'historique ; essayer git fetch --unshallow origin main")


class Data:
    """data/ d'une version, le français puis l'anglais par-dessus, comme Data.read dans le jeu."""

    def __init__(self, commit):
        self.commit, self.kept = commit, {}

    def text(self, name):
        if not self.commit:
            path = ROOT / "data" / name
            return path.read_text(encoding="utf-8") if path.exists() else ""
        return git("show", f"{self.commit}:data/{name}").stdout

    def read(self, name, lang="fr"):
        if (name, lang) not in self.kept:
            raw = self.text(name + ".json")
            content = json.loads(raw) if raw else {}
            if lang != "fr" and raw:
                content = over(content, json.loads(self.text(f"{lang}/{name}.json") or "{}"))
            self.kept[name, lang] = content
        return self.kept[name, lang]


def over(base, top):
    if isinstance(base, dict) and isinstance(top, dict):
        return {**base, **{key: over(base[key], top[key]) if key in base else top[key] for key in top}}
    if isinstance(base, list) and isinstance(top, list) and len(base) == len(top):
        return [over(a, b) for a, b in zip(base, top)]
    return top


# --- Les calculs du jeu, recopiés de Career et de FightFormula : test_guide les compare ------------

def rounded(value):
    step = 10 ** max(0, math.floor(math.log10(value)) - 1)
    return math.floor(value / step + 0.5) * step


def odds(logit):
    return 1 / (1 + math.exp(-logit))


def risk_factor(c, chance):
    chance = min(max(chance, c["purse_chance_range"][0]), c["purse_chance_range"][1])
    return ((1 - chance) / chance) ** c["purse_gap_power"] * (1 + c["purse_risk_bonus"] * (1 - chance) ** c["purse_risk_power"])


def purse(c, fame, chance):
    base = c["purse_unknown"] * (c["purse_star"] / c["purse_unknown"]) ** ((fame / 100) ** c["purse_fame_power"])
    return rounded(base * risk_factor(c, chance))


def price(c, level, favored=False):
    return rounded(c["gear_cost"]["base"] * c["gear_cost"]["growth"] ** level * (1 - c["style_gear_discount"] if favored else 1))


def limit(c, top, generation):
    """Plafond du dernier matériel au n-ième boxeur, si chaque ancien a légué le bonus entier."""
    h = c["heritage"]
    return (top + (h["cap_max"] if generation > 1 else 0)) * (1 + h["merit"]["record"] * (generation - 1))


def numbers(data):
    b = data.read("balance")
    c, f = b["career"], b["fight_formula"]
    tiers = data.read("equipment")["tiers"]
    levels = len(tiers) * int(data.read("equipment")["levels_per_tier"])
    return {
        "purses": [[purse(c, level["from"], chance) for chance in (0.75, 0.5, 0.25)] for level in b["reputation"]["levels"]],
        "prices": [price(c, i) for i in range(1, levels)],
        "favored": [price(c, i, True) for i in range(1, levels)],
        "limits": [limit(c, tiers[-1]["cap"], n) for n in range(1, 7)],
        "ten": [odds(10 * w) for w in f["weights"]],
        "style": odds(f["style_bonus"]), "holder": odds(f["holder_bonus"])}


# --- Une page --------------------------------------------------------------------------------------

class Page:
    def __init__(self, data, lang, version):
        self.lang, self.version, self.data = lang, version, data
        self.words = json.loads((SOURCE / "words.json").read_text(encoding="utf-8"))[lang]
        self.b = data.read("balance", lang)
        self.c = self.b["career"]
        self.gear = data.read("equipment", lang)
        self.n = numbers(data)
        self.stats = dict(zip(self.b["stats"]["ids"], self.b["stats"]["labels"]))
        self.fame = [level["name"] for level in self.b["reputation"]["levels"]]
        self.nav = []

    # Écriture des nombres

    def number(self, value, digits=0):
        value = round(value, digits)
        text = f"{value:,.{digits}f}" if digits else f"{value:,.0f}"
        if digits:
            text = text.rstrip("0").rstrip(".")
        return text if self.lang == "en" else text.replace(",", NBSP).replace(".", ",")

    def percent(self, part, digits=0):
        return self.number(part * 100, digits) + ("%" if self.lang == "en" else NBSP + "%")

    def euros(self, value):
        return "€" + self.number(value) if self.lang == "en" else self.number(value) + NBSP + "€"

    def times(self, value):
        return ("twice" if value == 2 else self.number(value, 2) + " times") if self.lang == "en" else self.number(value, 2) + " fois"

    def write(self, value, how):
        return {"": self.number if not isinstance(value, str) else str, "%": self.percent, "%1": lambda v: self.percent(v, 1), "n%": lambda v: self.percent(v / 100),
                "x": self.times, "€": self.euros}[how](value)

    # Valeurs nommées

    def value(self, name):
        f = self.b["fight_formula"]
        first = self.c["gear_cost"]
        rounds = self.b["fight_engine"]["rounds_by_level"]
        special = {
            "itch": lambda: ITCH, "levels_per_tier": lambda: self.gear["levels_per_tier"], "gear_growth": lambda: first["growth"] - 1,
            "gear_total": lambda: rounded(sum(self.n["prices"])), "gear_total_favored": lambda: rounded(sum(self.n["favored"])),
            "style_odds": lambda: self.n["style"], "style_odds_against": lambda: 1 - self.n["style"], "holder_odds": lambda: self.n["holder"],
            "rounds_min": lambda: rounds[0][1], "rounds_max": lambda: rounds[-1][1],
            "legend_odds": lambda: self.data.read("specials")["legend"]["foes"][0]["chance"],
            "gala_names": lambda: self.join([f"{x['name']} ({x['title']})" for x in self.data.read("specials", self.lang)["gala"]["foes"]]),
            "count_trophies": lambda: len(self.data.read("life")["trophies"]), "count_nicknames": lambda: len(self.data.read("life")["nicknames"]),
            "count_secrets": lambda: len(self.data.read("hidden")["trophies"])}
        if name in special:
            return special[name]()
        path = name.split(".")
        at = self.b if path[0] in self.b else self.data.read(path.pop(0), self.lang)
        for key in path:
            try:
                at = at[int(key)] if isinstance(at, list) else at[key]
            except (KeyError, IndexError):
                stop(f"{self.lang} : {name} n'existe plus dans data/")
        return at

    def join(self, names):
        return ", ".join(names[:-1]) + f" {self.words['and']} " + names[-1]

    # Tableaux

    def table(self, head, rows, numeric=(), stack=True):
        """stack : sur téléphone, une ligne devient une fiche. Sinon, le tableau reste entier."""
        cell = lambda i: ' class="num"' if i in numeric else ""
        out = ["<table class=\"stack\">" if stack else "<table>", "<thead><tr>"]
        out += [f"<th{cell(i)}>{html.escape(h)}</th>" for i, h in enumerate(head)] + ["</tr></thead><tbody>"]
        for row in rows:
            out.append("<tr>" + "".join(f"<td{cell(i)}{f' data-l={chr(34)}{html.escape(head[i])}{chr(34)}' if stack and i else ''}>{html.escape(str(v))}</td>"
                                        for i, v in enumerate(row)) + "</tr>")
        return "".join(out) + "</tbody></table>"

    def t_stats(self):
        w = self.words["stats"]
        return self.table(w["head"], [[label, w["roles"][id_], self.percent(self.n["ten"][i])] for i, (id_, label) in enumerate(self.stats.items())], (2,))

    def t_tiers(self):
        per = int(self.gear["levels_per_tier"])
        rows = []
        for i, tier in enumerate(self.gear["tiers"]):
            # Le tout premier niveau est offert.
            prices = self.n["prices"][max(0, i * per - 1):(i + 1) * per - 1]
            rows.append([f"{i + 1}. {tier['label']}", self.number(tier["cap"]), self.words["range"].format(a=self.euros(prices[0]), b=self.euros(prices[-1])), self.number(tier["gain_per_minute"], 2)])
        return self.table(self.words["tiers"], rows, (1, 2, 3))

    def t_gear(self):
        items = self.gear["items"]
        head = [self.words["gear"]] + [f"{i + 1}. {t['label']}" for i, t in enumerate(self.gear["tiers"])]
        return self.table(head, [[label] + [item["name"] for item in items[id_]] for id_, label in self.stats.items()])

    def t_decline(self):
        rows = sorted(zip(self.stats.values(), self.c["decline_per_year"]), key=lambda r: r[1])
        return self.table(self.words["decline"], [[label, self.words["points"].format(n=self.number(v, 1))] for label, v in rows], (1,), False)

    def t_styles(self):
        styles = self.data.read("styles", self.lang)
        names = {s["id"]: s["name"] for s in styles}
        return self.table(self.words["styles"], [[s["name"], self.join([self.stats[x] for x in s["stats"]]), names[s["beats"]],
                                                  next(names[o["id"]] for o in styles if o["beats"] == s["id"])] for s in styles])

    def t_purses(self):
        w = self.words["purses"]
        head = [w["head"]] + [w["chance"].format(n=self.percent(x)) for x in (0.75, 0.5, 0.25)]
        return self.table(head, [[name] + [self.euros(v) for v in row] for name, row in zip(self.fame, self.n["purses"])], (1, 2, 3), False)

    def t_jobs(self):
        w = self.words["jobs"]
        clock = lambda s: w["time"].format(m=int(s) // 60, s=f"{int(s) % 60:02d}")
        return self.table(w["head"], [[j["name"], self.number(j["shifts"]), self.euros(j["max"]), clock(j["seconds"])] for j in self.data.read("work", self.lang)["jobs"]], (1, 2, 3))

    def t_titles(self):
        w, t = self.words["titles"], self.b["titles"]
        even = risk_factor(self.c, 0.5)
        floors = self.b["reputation"]["title_floor"]
        famous = lambda points: [l["name"] for l in self.b["reputation"]["levels"] if points >= l["from"]][-1]
        return self.table(w["head"], [[w["scopes"][s], w["rank"].format(n=int(t["contender_rank"][s])),
                                       w["level"].format(a=int(t["top_band"][s]), b=int(t["top_band"][s] + self.b["world"]["stat_range"])),
                                       w["purse"].format(n=self.number(self.c["purse_title_factor"][s] / even, 1)), famous(floors[s])] for s in SCOPES])

    def t_generations(self):
        w = self.words["generations"]
        pace = lambda i: "×" + self.number(1 + i * self.c["heritage"]["tempo_per_prestige"], 2)
        return self.table(w["head"], [[w["ordinal"][i], self.number(self.n["limits"][i]), pace(i), w["goals"][i]] for i in range(6)], (1, 2), False)

    def t_sponsors(self):
        w = self.words["sponsors"]

        def say(kind, rule):
            key, v = next(iter(rule.items()))
            stat = ""
            if isinstance(v, list):
                stat, v = self.stats[v[0]], v[1]
            shown = self.fame[int(v)] if key == "fame" and kind == "when" else (self.percent(v) if v < 1 else self.number(v))
            if key not in w[kind]:
                stop(f"{self.lang} : règle de sponsor « {kind} {key} » absente de words.json")
            return w[kind][key].format(n=shown, stat=stat)
        rows = []
        for s in self.data.read("sponsors", self.lang)["list"]:
            strings = [say(k, s[k]) for k in ("need", "cost") if k in s]
            rows.append([s["name"], say("when", s["when"]), say("gain", s["gain"]), ". ".join(strings)])
        return self.table(w["head"], rows)

    def t_trophies(self):
        rich = lambda t: t["text"].replace("{sum}", self.euros(t["when"].get("money", 0)))
        return self.table(self.words["trophies"], [[t["name"], rich(t)] for t in self.data.read("life", self.lang)["trophies"]], (), False)

    def t_nicknames(self):
        w = self.words["nicknames"]
        rows = []
        for n in self.data.read("life", self.lang)["nicknames"]:
            (key, count), = n["when"].items()
            if key not in w["when"]:
                stop(f"{self.lang} : surnom « {key} » absent de words.json")
            rows.append([n["name"], w["when"][key].format(n=int(count), upset=self.percent(self.c["upset_chance"]))])
        return self.table(w["head"], rows, (), False)

    def t_dares(self):
        w = self.words["dares"]

        def reward(r):
            if "money" in r and r["money"] != 1:
                return w["reward"]["more"].format(n=self.number(r["money"], 1))
            return w["reward"][next(iter(r))]
        return self.table(w["head"], [[d["name"], d["goal"].replace(" {place}", ""), reward(d["reward"])] for d in self.data.read("dares", self.lang)["list"]])

    def legends(self):
        w = self.words["legends"]
        out = []
        for foe in self.data.read("specials", self.lang)["legend"]["foes"]:
            fame = [l["name"] for l in self.b["reputation"]["levels"] if foe["from"] >= l["from"]][-1]
            out.append(self.fold(foe["name"], w["from"].format(n=fame), w[foe["weak"]["order"]].format(n=int(foe["weak"].get("seconds", 0)))))
        return "\n".join(out)

    def secrets(self):
        out = []
        for t in self.data.read("hidden", self.lang)["trophies"]:
            if t["id"] not in self.words["secrets"]:
                stop(f"{self.lang} : trophée secret « {t['id']} » absent de words.json")
            known = {k: self.percent(v) if v < 1 else int(v) for k, v in {**t["when"], **t.get("below", {})}.items()}
            known["engagement"] = int(self.data.read("sponsors")["engagement"])
            out.append(self.fold(t["name"], t["hint"], self.words["secrets"][t["id"]].format(**known)))
        return "\n".join(out)

    def fold(self, title, under, answer):
        return f"<details><summary>{html.escape(title)}<small>{html.escape(under)}</small></summary><p>{html.escape(answer)}</p></details>"

    def picture(self, name, caption):
        path = SOURCE / "img" / self.lang / f"{name}.webp"
        if not path.exists():
            stop(f"image absente : {path}")
        from PIL import Image
        with Image.open(path) as image:
            w, h = image.size
        return (f'<figure{" class=" + chr(34) + "panel" + chr(34) if name in CROPS else ""}><img src="{self.root}img/{self.lang}/{name}.webp" alt="" width="{w}" height="{h}" loading="lazy">'
                f"<figcaption>{caption}</figcaption></figure>")

    # Assemblage

    def fill(self, match):
        inside = match[1].strip()
        if inside.startswith("table "):
            return getattr(self, "t_" + inside[6:].strip())()
        if inside.startswith("img "):
            name, caption = inside[4:].split("|", 1)
            return self.picture(name.strip(), caption.strip())
        if inside in ("legends", "secrets"):
            return getattr(self, inside)()
        name, _, how = inside.partition("|")
        return html.escape(self.write(self.value(name.strip()), how.strip()))

    def sections(self):
        text = (SOURCE / f"{self.lang}.html").read_text(encoding="utf-8")

        def keep(match):
            reached = order(self.version) >= order(match[2])
            return match[3] if reached == (match[1] == "depuis") else ""
        text = re.sub(r"\[\[(depuis|avant) ([\d.]+)\]\]\n?(.*?)\[\[fin\]\]\n?", keep, text, flags=re.S)
        if "[[" in text:
            stop(f"{self.lang} : [[depuis]] sans [[fin]]")
        out = []
        for block in re.split(r"^## ", text, flags=re.M)[1:]:
            head, body = block.split("\n", 1)
            id_, title, short = [part.strip() for part in head.split("|")]
            self.nav.append(f'<li><a href="#{id_}">{html.escape(short)}</a></li>')
            out.append(f'<section id="{id_}">\n<h2>{html.escape(title)}</h2>\n{body.strip()}\n</section>')
        return re.sub(r"\{\{(.+?)\}\}", self.fill, "\n\n".join(out))

    def build(self, stamp):
        fr = self.lang == "fr"
        self.root = "../" if fr else ""
        w = self.words
        body = self.sections()
        page = (SOURCE / "page.html").read_text(encoding="utf-8")
        slots = {"LANG": self.lang, "OTHERLANG": "en" if fr else "fr", "OTHERHREF": "../" if fr else "fr/", "OTHER": w["other"], "ROOT": self.root,
                 "HERE": "fr/" if fr else "", "SITE": SITE, "ITCH": ITCH, "STAMP": stamp, "INK": "#" + self.data.read("palette")["ink"],
                 "VERSION": w["version"].format(n=self.version), "NAV": "\n".join(self.nav), "BODY": body}
        for key in ("tab", "description", "title", "intro", "play", "contents", "top", "foot", "footlink", "hero"):
            slots[key.upper()] = html.escape(w[key])
        page = re.sub(r"@@([A-Z]+)@@", lambda m: slots[m[1]], page)
        if fr:
            # Jamais de « : » ni de « ? » seul au début d'une ligne. Les balises ne bougent pas.
            page = re.sub(r"(<[^>]+>)|(?<=«) | (?=[:;?!»])", lambda m: m[1] or NBSP, page)
        return page


def images(folder, lang):
    from PIL import Image
    target = SOURCE / "img" / lang
    target.mkdir(parents=True, exist_ok=True)
    for shot in sorted(Path(folder).glob("*.png")):
        with Image.open(shot) as image:
            box = CROPS.get(shot.stem, (0, 0, 1, 1))
            cut = image.convert("RGB").crop([round(side * image.size[i % 2]) for i, side in enumerate(box)])
            if cut.width > 1280:
                cut = cut.resize((1280, round(cut.height * 1280 / cut.width)), Image.LANCZOS)
            cut.save(target / f"{shot.stem}.webp", quality=80, method=6)
        print(target / f"{shot.stem}.webp")


def poster(target):
    """L'affiche de l'écran de chargement, sans sa barre, tirée de web/shell.html ; et l'icône du jeu."""
    import base64, io
    from PIL import Image
    raw = re.search(r"data:image/webp;base64,([^)]+)\)", (ROOT / "web/shell.html").read_text(encoding="utf-8"))[1]
    with Image.open(io.BytesIO(base64.b64decode(raw))) as image:
        w, h = image.size
        image.crop((round(w * 0.012), round(h * 0.018), round(w * 0.988), round(h * 0.722))).save(target / "hero.webp", quality=80, method=6)
    shutil.copy(ROOT / "assets/splash/icon.png", target / "icon.png")


def main(args):
    if "--images" in args:
        return images(*args[args.index("--images") + 1:][:2])
    if "--numbers" in args:
        return print(json.dumps(numbers(Data(""))))
    version = json.loads((ROOT / "web/released.json").read_text(encoding="utf-8"))["windows"]
    if "--version" in args:
        at = args.index("--version")
        version = args[at + 1]
        del args[at:at + 2]
    out = Path(args[0]) if args else ROOT / "build/guide"
    commit = commit_of(version)
    data = Data(commit)
    if out.exists():
        # Seul un guide déjà fabriqué se remplace.
        if any(out.iterdir()) and not (out / "style.css").exists():
            stop(f"{out} contient autre chose qu'un guide")
        shutil.rmtree(out)
    shutil.copytree(SOURCE / "img", out / "img")
    poster(out / "img")
    shutil.copy(ROOT / "assets/fonts/affiche.ttf", out / "img/affiche.ttf")
    css = re.sub(r"@@([A-Z]+)@@", lambda m: "#" + data.read("palette")[m[1].lower()], (SOURCE / "style.css").read_text(encoding="utf-8"))
    (out / "style.css").write_text(css, encoding="utf-8")
    stamp = hashlib.sha1(css.encode()).hexdigest()[:8]
    (out / "fr").mkdir()
    pages = {"fr": Page(data, "fr", version), "en": Page(data, "en", version)}
    (out / "fr/index.html").write_text(pages["fr"].build(stamp), encoding="utf-8")
    (out / "index.html").write_text(pages["en"].build(stamp), encoding="utf-8")
    if len(pages["fr"].nav) != len(pages["en"].nav):
        stop("les deux langues n'ont pas les mêmes parties")
    print(f"GUIDE {version}, chiffres de {commit[:7] or 'ce dossier'} : {out}")


main(sys.argv[1:])
