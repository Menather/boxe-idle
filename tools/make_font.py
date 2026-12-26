"""Génère assets/fonts/affiche.ttf, la police d'affiche du jeu, dessinée ici.

Lettres de bois condensées à coins coupés, capitales seulement (les minuscules
reprennent les capitales). Dépendances : pip install fonttools shapely
Usage : python3 tools/make_font.py
"""
from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from shapely.affinity import translate
from shapely.geometry import LineString, Polygon, box
from shapely.geometry.polygon import orient
from shapely.ops import unary_union

H, W, S, C = 700, 340, 104, 74  # hauteur, largeur, graisse, coupe des coins
h = S / 2
L, R, B, T, M = h, W - h, h, H - h, H / 2


def line(*pts, s=S, closed=False):
    if closed:
        pts = pts + (pts[0], pts[1])
    return LineString(pts).buffer(s / 2, cap_style="flat", join_style="mitre")


def ring(l, r, b, t, c=C):
    return line((l + c, b), (r - c, b), (r, b + c), (r, t - c), (r - c, t), (l + c, t), (l, t - c), (l, b + c), closed=True)


def block(l, b, r, t):
    return box(l, b, r, t)


stem = block(0, 0, S, H)
O = ring(L, R, B, T)
upper = line((h, T), (R - C, T), (R, T - C), (R, M + C - 10), (R - C, M - 10), (h, M - 10))
lower = line((h, M - 10), (R - C, M - 10), (R, M - 10 - C), (R, B + C), (R - C, B), (h, B))
hook = line((R, T - 150), (R, T - C), (R - C, T), (L + C, T), (L, T - C), (L, B + C), (L + C, B), (R - C, B), (R, B + C), (R, B + 150))

G = {
    "A": [line((L, 0), (L, T - C), (L + C, T), (R - C, T), (R, T - C), (R, 0)), block(L, 230, R, 230 + S)],
    "B": [stem, upper, lower],
    "C": [hook],
    "D": [stem, line((h, T), (R - C, T), (R, T - C), (R, B + C), (R - C, B), (h, B))],
    "E": [stem, block(0, 0, W - 30, S), block(0, H - S, W - 30, H), block(0, M - h, W - 70, M + h)],
    "F": [stem, block(0, H - S, W - 30, H), block(0, M - h, W - 70, M + h)],
    "G": [line((R, T - 150), (R, T - C), (R - C, T), (L + C, T), (L, T - C), (L, B + C), (L + C, B), (R - C, B), (R, B + C), (R, M + h)), block(W / 2, M - h, R, M + h)],
    "H": [stem, block(W - S, 0, W, H), block(0, M - h, W, M + h)],
    "I": [stem],
    "J": [line((R, H), (R, B + C), (R - C, B), (L + C, B), (L, B + C), (L, B + 170))],
    "K": [stem, Polygon([(S, M - 70), (W - 118, H), (W, H), (S, M + 0 - 160)]).union(Polygon([(130, M + 20), (232, M + 110), (W + 6, 0), (W - 112, 0)]))],
    "L": [stem, block(0, 0, W - 40, S)],
    "M": [stem, block(W + 100 - S, 0, W + 100, H), Polygon([(S - 1, H), (0, H), (0, H - 10), (170, 190), (270, 190), (W + 100, H - 10), (W + 100, H), (W + 100 - S, H), (220, 390)])],
    "N": [stem, block(W + 20 - S, 0, W + 20, H), Polygon([(0, H), (S, H), (W + 20, 0), (W + 20 - S, 0)])],
    "O": [O],
    "P": [stem, upper],
    "Q": [O, Polygon([(170, 200), (250, 200), (W + 26, -60), (W - 80, -60)])],
    "R": [stem, upper, Polygon([(120, M - 30), (230, M - 30), (W + 4, 0), (W - 108, 0)])],
    "S": [line((R, T - 140), (R, T - C), (R - C, T), (L + C, T), (L, T - C), (L, M + C), (L + C, M), (R - C, M), (R, M - C), (R, B + C), (R - C, B), (L + C, B), (L, B + C), (L, B + 140))],
    "T": [block(W / 2 - h, 0, W / 2 + h, H), block(0, H - S, W, H)],
    "U": [line((L, H), (L, B + C), (L + C, B), (R - C, B), (R, B + C), (R, H))],
    "V": [Polygon([(0, H), (108, H), (175, 230), (242, H), (350, H), (228, 0), (122, 0)])],
    "W": [Polygon([(0, H), (104, H), (146, 260), (200, H), (300, H), (354, 260), (396, H), (500, H), (412, 0), (302, 0), (250, 330), (198, 0), (88, 0)])],
    "X": [Polygon([(0, H), (112, H), (352, 0), (240, 0)]), Polygon([(240, H), (352, H), (112, 0), (0, 0)])],
    "Y": [Polygon([(0, H), (112, H), (176, 430), (240, H), (352, H), (228, 290), (228, 0), (124, 0), (124, 290)])],
    "Z": [block(0, 0, W - 10, S), block(0, H - S, W - 10, H), Polygon([(0, S - 1), (112, S - 1), (W - 10, H - S + 1), (W - 122, H - S + 1)])],
    "0": [O],
    "1": [block(90, 0, 90 + S, H), Polygon([(0, 540), (90, H), (100, H), (100, 540)])],
    "2": [line((L, T - 150), (L, T - C), (L + C, T), (R - C, T), (R, T - C), (R, M + 40), (L, B + 90), (L, B)), block(0, 0, W, S)],
    "3": [line((L, T - 130), (L, T - C), (L + C, T), (R - C, T), (R, T - C), (R, M + C - 10), (R - C, M - 10), (120, M - 10)), line((120, M - 10), (R - C, M - 10), (R, M - 10 - C), (R, B + C), (R - C, B), (L + C, B), (L, B + C), (L, B + 130))],
    "4": [block(W - S - 40, 0, W - 40, H), Polygon([(0, 150), (0, 260), (150, H), (262, H), (112, 255), (W, 255), (W, 150)])],
    "5": [block(0, H - S, W - 20, H), block(0, M - 30, S, H), line((h, M + 20), (R - C, M + 20), (R, M + 20 - C), (R, B + C), (R - C, B), (L + C, B), (L, B + C), (L, B + 130))],
    "6": [line((R, T - 130), (R, T - C), (R - C, T), (L + C, T), (L, T - C), (L, B + C), (L + C, B), (R - C, B), (R, B + C), (R, M - C + 20), (R - C, M + 20), (L, M + 20))],
    "7": [block(0, H - S, W - 10, H), Polygon([(W - 122, H - S + 1), (W - 10, H - S + 1), (170, 0), (56, 0)])],
    "8": [ring(L, R, M - 6, T, C - 10), ring(L, R, B, M - 6, C - 10)],
    "9": [line((L, B + 130), (L, B + C), (L + C, B), (R - C, B), (R, B + C), (R, T - C), (R - C, T), (L + C, T), (L, T - C), (L, M + C - 20), (L + C, M - 20), (R, M - 20))],
    ".": [block(0, 0, 110, 110)],
    ",": [Polygon([(0, 110), (110, 110), (110, 20), (50, -100), (0, -100)])],
    ":": [block(0, 60, 110, 170), block(0, 390, 110, 500)],
    ";": [Polygon([(0, 170), (110, 170), (110, 80), (50, -40), (0, -40)]), block(0, 390, 110, 500)],
    "!": [block(0, 0, 110, 110), Polygon([(0, H), (110, H), (90, 180), (20, 180)])],
    "?": [line((L, T - 130), (L, T - C), (L + C, T), (R - C, T), (R, T - C), (R, M + 60), (W / 2, M - 30), (W / 2, 180)), block(W / 2 - 55, 0, W / 2 + 55, 110)],
    "'": [Polygon([(0, H), (110, H), (80, 450), (20, 450)])],
    '"': [Polygon([(0, H), (100, H), (75, 480), (20, 480)]), Polygon([(140, H), (240, H), (215, 480), (160, 480)])],
    "-": [block(0, M - 48, 200, M + 48)],
    "+": [block(0, M - 48, 300, M + 48), block(102, M - 150, 198, M + 150)],
    "=": [block(0, M + 30, 280, M + 120), block(0, M - 120, 280, M - 30)],
    "/": [Polygon([(0, -40), (100, -40), (300, H + 40), (200, H + 40)])],
    "(": [line((190, H + 20), (130, H + 20), (h, H - 110), (h, 110), (130, -20), (190, -20))],
    ")": [line((0, H + 20), (60, H + 20), (190 - h, H - 110), (190 - h, 110), (60, -20), (0, -20))],
    "%": [ring(38, 152, 442, 662, 34).intersection(block(0, 390, 200, 710)), ring(308, 422, 38, 258, 34), Polygon([(60, 0), (150, 0), (400, H), (310, H)])],
    "&": [O.intersection(block(0, 0, 0, 0)), line((R, B), (L + 20, T - 150), (L + 20, T - C), (L + C, T), (R - C - 20, T), (R - 20, T - C), (R - 20, T - 170), (L, M - 90), (L, B + C), (L + C, B), (R - C, B), (R, B + 180))],
    "€": [hook, block(-50, M + 25, 240, M + 95), block(-50, M - 95, 240, M - 25)],
    "$": [line((R, T - 140), (R, T - C), (R - C, T), (L + C, T), (L, T - C), (L, M + C), (L + C, M), (R - C, M), (R, M - C), (R, B + C), (R - C, B), (L + C, B), (L, B + C), (L, B + 140)), block(W / 2 - 34, H - 60, W / 2 + 34, H + 70), block(W / 2 - 34, -70, W / 2 + 34, 60)],
    "£": [line((R, T - 150), (R, T - C), (R - C, T), (L + C + 20, T), (L + 20, T - C), (L + 20, B)), block(-30, M - 48, 230, M + 48), block(0, 0, W, S)],
    "¥": [Polygon([(0, H), (112, H), (176, 430), (240, H), (352, H), (228, 290), (228, 0), (124, 0), (124, 290)]), block(10, 215, 342, 285), block(10, 95, 342, 165)],
    "°": [ring(38, 172, 492, 662, 40)],
    "·": [block(0, M - 55, 110, M + 55)],
    "×": [Polygon([(0, 190), (70, 120), (300, 440), (230, 510)]), Polygon([(230, 120), (300, 190), (70, 510), (0, 440)])],
    "★": [],
}
import math
G["★"] = [Polygon([(230 + (240 if i % 2 == 0 else 100) * math.sin(math.pi * i / 5), 340 + (240 if i % 2 == 0 else 100) * math.cos(math.pi * i / 5)) for i in range(10)])]
for thin in ("%", "°"):
    parts = {"%": [((0, 390, 190, 700)), ((290, 0, 480, 310))], "°": [((0, 430, 220, 700))]}[thin]
    rings = [Polygon([(l + 45, b), (r - 45, b), (r, b + 45), (r, t - 45), (r - 45, t), (l + 45, t), (l, t - 45), (l, b + 45)]).difference(block(l + 62, b + 72, r - 62, t - 72)) for l, b, r, t in parts]
    G[thin] = rings + ([Polygon([(90, 0), (170, 0), (390, H), (310, H)])] if thin == "%" else [])

ACCENTS = {
    "acute": Polygon([(40, 750), (110, 750), (210, 880), (90, 880)]),
    "grave": Polygon([(60, 750), (130, 750), (80, 880), (-40, 880)]),
    "circ": Polygon([(-30, 750), (60, 750), (85, 805), (110, 750), (200, 750), (135, 880), (35, 880)]),
    "caron": Polygon([(-30, 880), (60, 880), (85, 825), (110, 880), (200, 880), (135, 750), (35, 750)]),
    "diaer": unary_union([block(-30, 760, 65, 860), block(110, 760, 205, 860)]),
    "tilde": Polygon([(-50, 755), (20, 755), (50, 800), (130, 755), (190, 755), (225, 875), (155, 875), (125, 830), (45, 875), (-15, 875)]),
    "ring": Polygon([(10, 740), (160, 740), (160, 890), (10, 890)]).difference(block(58, 788, 112, 842)),
    "dot": block(35, 760, 135, 860),
    "macron": block(-20, 770, 190, 840),
    "double": unary_union([Polygon([(-20, 750), (45, 750), (105, 880), (5, 880)]), Polygon([(95, 750), (160, 750), (220, 880), (120, 880)])]),
    "breve": Polygon([(-20, 880), (50, 880), (65, 825), (105, 825), (120, 880), (190, 880), (155, 750), (15, 750)]),
}
COMBOS = {"acute": "ÁÉÍÓÚÝŚŹŃĆ AEIOUYSZNC", "grave": "ÀÈÌÒÙ AEIOU", "circ": "ÂÊÎÔÛ AEIOU", "diaer": "ÄËÏÖÜŸ AEIOUY",
          "caron": "ŠŽČŘĚĎŤ SZCREDT", "tilde": "ÃÕÑ AON", "ring": "ÅŮ AU", "dot": "ŻĖİ ZEI",
          "macron": "ĀĒĪŪ AEIU", "double": "ŐŰ OU", "breve": "ĂĞ AG"}
for accent, pair in COMBOS.items():
    composed, bases = pair.split(" ")
    for char, base in zip(composed, bases):
        shape = unary_union(G[base])
        middle = (shape.bounds[0] + shape.bounds[2]) / 2
        G[char] = [shape, translate(ACCENTS[accent], middle - 85, 0)]
cedilla = Polygon([(130, 10), (210, 10), (230, -150), (110, -150), (110, -90), (160, -90), (150, -50), (130, -50)])
G["Ç"] = G["C"] + [cedilla]
G["Ş"] = G["S"] + [cedilla]
# Virgule dessous, roumaine et lettone.
for char, base in zip("ȘȚŅĻĢĶ", "STNLGK"):
    shape = unary_union(G[base])
    G[char] = [shape, translate(Polygon([(0, -40), (90, -40), (90, -90), (40, -170), (0, -170)]), (shape.bounds[0] + shape.bounds[2]) / 2 - 45, 0)]
G["Ą"] = G["A"] + [translate(cedilla, 90, 0)]
G["Ę"] = G["E"] + [translate(cedilla, 60, 0)]
G["Ł"] = [translate(unary_union(G["L"]), 40, 0), Polygon([(0, 230), (0, 330), (240, 480), (240, 380)])]
G["Ľ"] = G["L"] + [translate(G["'"][0], 160, 0)]
G["Ø"] = [O, Polygon([(20, -40), (90, -40), (W - 20, H + 40), (W - 90, H + 40)])]
G["Đ"] = G["Ð"] = [translate(unary_union(G["D"]), 50, 0), block(0, M - 40, 230, M + 40)]
G["Þ"] = [stem, translate(unary_union([line((h, T), (R - C, T), (R, T - C), (R, M + C - 10), (R - C, M - 10), (h, M - 10))]), 0, -120)]
G["Œ"] = [O.intersection(block(0, 0, 250, H)), translate(unary_union(G["E"]), 210, 0)]
G["Æ"] = [unary_union(G["A"]), translate(unary_union(G["E"]), W - S, 0)]
for alias, base in {"’": "'", "–": "-", "—": "-", "«": '"', "»": '"', "\u00a0": " "}.items():
    G[alias] = G.get(base, [])
double = [Polygon([(0, 350), (120, 540), (210, 540), (90, 350), (210, 160), (120, 160)])]
G["«"] = double + [translate(double[0], 150, 0)]
G["»"] = [Polygon([(210 - x, y) for x, y in double[0].exterior.coords]), translate(Polygon([(210 - x, y) for x, y in double[0].exterior.coords]), 150, 0)]

GAP = 34
order, cmap, glyphs, metrics = [".notdef", "space"], {32: "space", 160: "space", 0x202F: "space"}, {}, {}
glyphs[".notdef"] = glyphs["space"] = TTGlyphPen(None).glyph()
metrics[".notdef"] = metrics["space"] = (190, 0)
for char, parts in G.items():
    if not parts or ord(char) in cmap:
        continue
    shape = unary_union(parts)
    if shape.bounds[0] < 0:
        shape = translate(shape, -min(shape.bounds[0], 0), 0) if char in "€£" else shape
    shape = translate(shape, GAP, 0).simplify(0.5)
    pen = TTGlyphPen(None)
    for poly in getattr(shape, "geoms", [shape]):
        poly = orient(poly, -1)
        for contour in [poly.exterior, *poly.interiors]:
            pts = [(round(x), round(y)) for x, y in contour.coords[:-1]]
            pen.moveTo(pts[0])
            for p in pts[1:]:
                pen.lineTo(p)
            pen.closePath()
    name = "uni%04X" % ord(char)
    order.append(name)
    cmap[ord(char)] = name
    if len(char.lower()) == 1:
        cmap[ord(char.lower())] = name
    glyphs[name] = pen.glyph()
    base_right = shape.bounds[2]
    metrics[name] = (round(base_right + GAP), round(shape.bounds[0]))
cmap[ord("ı")] = "uni0049"
fb = FontBuilder(1000, isTTF=True)
fb.setupGlyphOrder(order)
fb.setupCharacterMap(cmap)
fb.setupGlyf(glyphs)
fb.setupHorizontalMetrics({n: (metrics[n][0], getattr(glyphs[n], "xMin", 0) if hasattr(glyphs[n], "xMin") else metrics[n][1]) for n in order})
fb.setupHorizontalHeader(ascent=900, descent=-160)
fb.setupNameTable({"familyName": "Affiche", "styleName": "Regular"})
fb.setupOS2(sTypoAscender=900, sTypoDescender=-160, usWinAscent=900, usWinDescent=160)
fb.setupPost()
out = Path(__file__).parent.parent / "assets/fonts/affiche.ttf"
fb.save(out)
print(out, len(order), "glyphes")
