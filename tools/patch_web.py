"""Corrige index.js après l'export web : python3 tools/patch_web.py build/web/index.js

Emscripten numérote chaque objet graphique sans jamais reprendre un numéro libéré, et garde une case
par numéro dans ses tables (emscripten-core/emscripten, issue 21921). Le jeu en crée des milliers par
seconde : au bout d'une heure environ, les tables dépassent la taille permise et l'image se fige.
Ici, un numéro libéré ressert. Le curseur avance dans la table ; au bout, il repart du début si
la moitié des cases au moins est libre, sinon la table double."""
import sys

OLD = "getNewId:table=>{var ret=GL.counter++;for(var i=table.length;i<ret;i++){table[i]=null}return ret}"
NEW = ("getNewId:table=>{for(;;){var id=table.next||1,top=table.top||1024;while(id<top&&table[id])id++;"
       "if(id<top){for(var i=table.length;i<id;i++){table[i]=null}table.next=id+1;"
       "if(id>=GL.counter)GL.counter=id+1;return id}"
       "var used=0;for(var k=1;k<top;k++){if(table[k])used++}"
       "if(used*2>top){table.next=top;table.top=top*2}else{table.next=1}}}")

path = sys.argv[1]
with open(path, encoding="utf-8") as file:
    code = file.read()
if code.count(OLD) != 1:
    sys.exit("patch_web : code d'Emscripten inattendu, à revoir pour cette version de Godot")
with open(path, "w", encoding="utf-8") as file:
    file.write(code.replace(OLD, NEW))
