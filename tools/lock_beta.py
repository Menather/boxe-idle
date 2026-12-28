#!/usr/bin/env python3
"""La porte à clé de la bêta sur github.io. Rien d'autre n'est fermé : ni les zips, ni le guide.

python3 tools/lock_beta.py page.html...   glisse web/gate.html dans des pages exportées (tools/release.sh)
python3 tools/lock_beta.py --cle          demande une nouvelle clé et écrit son empreinte dans web/beta.json

La clé elle-même ne s'écrit nulle part dans le dépôt, qui est public.
"""
import getpass
import hashlib
import json
import re
import sys
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LOCK = ROOT / "web/beta.json"
CALL = "start();\n}());"


def fingerprint(key):
    """La même empreinte que print() de web/gate.html."""
    plain = re.sub(r"[\u0300-\u036f\s]", "", unicodedata.normalize("NFD", key)).upper()
    return hashlib.pbkdf2_hmac("sha256", plain.encode(), b"one-round-at-a-time", 300000).hex()


def close(page, lock):
    text = page.read_text(encoding="utf-8")
    inks = json.loads((ROOT / "data/palette.json").read_text(encoding="utf-8"))
    gate = (ROOT / "web/gate.html").read_text(encoding="utf-8").replace("@@LOCK@@", lock)
    for name in ("ink", "paper", "main"):
        gate = gate.replace(f"@@{name.upper()}@@", "#" + inks[name])
    # Avant la fiche de la sauvegarde, qui s'ouvre par-dessus ; le script, lui, a besoin de tout le reste.
    markup, script = gate.split("<script>")
    for mark, new in (('<div id="namesheet"', markup + '<div id="namesheet"'),
                      ("<script>\nconst GODOT_CONFIG", "<script>" + script + "<script>\nconst GODOT_CONFIG"),
                      (CALL, "betaGate.guard(start);\n}());")):
        if text.count(mark) != 1:
            sys.exit(f"{page} : repère introuvable ou répété, la page n'est pas fermée : {mark!r}")
        text = text.replace(mark, new)
    if "@@" in gate:
        sys.exit("web/gate.html : une marque @@ n'a pas été remplie")
    page.write_text(text, encoding="utf-8")


if __name__ == "__main__":
    if sys.argv[1:] == ["--cle"]:
        LOCK.write_text(json.dumps({"lock": fingerprint(getpass.getpass("Nouvelle clé : "))}, indent="\t") + "\n")
    else:
        lock = json.loads(LOCK.read_text())["lock"]
        if not re.fullmatch(r"[0-9a-f]{64}", lock):
            sys.exit("web/beta.json : pas d'empreinte, lancer tools/lock_beta.py --cle")
        for page in sys.argv[1:]:
            close(Path(page), lock)
