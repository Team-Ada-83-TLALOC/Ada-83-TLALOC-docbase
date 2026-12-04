# KALINDA — Lot 0 : socle

Base : `main` au commit `43866b6` (« drvr X11 », 2 décembre 2026).
Patch : `KALINDA_LOT_0.patch`, 8 fichiers texte.

**Aucune ligne Ada n'est modifiée.** Une seule unité Ada est supprimée, et c'était du code mort.

Objet du lot : pouvoir construire depuis un clone neuf, ne garder qu'une source par unité, ne plus suivre les fichiers produits, et disposer d'un banc d'essai qui détecte les gels.

## Application

```sh
git apply --check KALINDA_LOT_0.patch && git apply KALINDA_LOT_0.patch
# ménage (§ 0.9) : les fichiers binaires ne passent pas par un patch texte
xz -9 -k FA
git rm --cached FA systeme_x86_64_X11 systeme_x86_64_linux systeme_x86_64_linux_fb go ide_x86_64_linux
git rm -r --cached build_rpi1Bplus_nu
git add -A
```

`git apply` signale trois « trailing whitespace » sur le tableau du README. Ces blancs de fin de ligne y étaient déjà ; ils sont sans conséquence.

---

## 0.1 `.gitignore` — remplacement complet

**Raison.** La ligne `FA` n'avait aucun effet : un fichier déjà suivi par git reste suivi même s'il est ignoré. C'est pourquoi GitHub voyait encore FA, qui fait exactement 100 Mio, sa limite dure.

**Bloc à insérer** (remplace tout le fichier) :

```gitignore
#         REPERTOIRES DE CONSTRUCTION (OBJETS .O ET .ALI DE GNATMAKE)
/build*

#         EXECUTABLES PRODUITS PAR LES SCRIPTS make_*.sh (ON LES RECONSTRUIT)
/systeme_x86_64_X11
/systeme_x86_64_linux
/systeme_x86_64_linux_fb
/ide_x86_64_linux
/go
/systeme_rpi1Bplus_nu
/test_kalinda

#         VOLUME DE TRAVAIL : ON NE SUIT QUE SA REFERENCE COMPRESSEE FA.xz
/FA

#         SORTIES DU BANC D'ESSAI scripts/essai_x11.sh
/essais/
```

## 0.2 `make_x86_64_linux_X11.sh`

**Raison.** `build_x86_64_X11/` est ignoré par git, donc absent d'un clone neuf, et le `cd` échouait.

**Ancre :**
```sh
cd $(dirname $0)/build_x86_64_X11
```
**Bloc à insérer juste avant l'ancre :**
```sh
mkdir -p $(dirname $0)/build_x86_64_X11
```

## 0.3 `make_x86_64_linux_fb.sh`

Même correction : on insère `mkdir -p $(dirname $0)/build_x86_64_linux_fb` juste avant `cd $(dirname $0)/build_x86_64_linux_fb`.
La cible est gelée, mais on la garde constructible.

## 0.4 `src/x86_64_X11/video_drvr.adb` — suppression

`gnatmake` prend la première unité trouvée sur le chemin `-aI`. Or `hide` y passe avant `x86_64_X11`, si bien que c'est `hide/video_drvr.adb` qui est compilé, pour les deux cibles.

La copie de `x86_64_X11/` ne différait que par l'appel `FRAME_BUFFER.PRESENT` à la place de `FRAME_BUFFER.OP_OK_REFRESH`. Or le séparé X11 `video_drvr-frame_buffer.adb` définit `OP_OK_REFRESH` et non `PRESENT` : cette copie ne compilerait même plus si elle était retenue. C'est du code mort qui diverge.

La règle est désormais écrite dans `doc/KALINDA_TREE.md` : *une unité ne doit exister qu'en un seul exemplaire sur le chemin de recherche.*

## 0.5 `README.md`

- **Liens.** Les liens `https://framagit.org/VMo/kalinda/-/blob/main/` deviennent relatifs (`src/...`). J'ai vérifié qu'ils pointent tous vers des fichiers existants.
- **Nouvelle section.** **Ancre :** `This is a Mac plus like operating system written in Ada 83 language.`
  **Bloc à insérer après l'ancre :**

````markdown
## Build and run (Linux, X11)

Packages: `gnat` (compiled with `-gnat83`), `libx11-dev`, `xz-utils`.

```sh
./make_x86_64_linux_X11.sh           # builds ./systeme_x86_64_X11 (objects in build_x86_64_X11/)
xz -dk FA.xz                         # once: working floppy volume FA from its compressed reference
./systeme_x86_64_X11                 # then type   I FA   at the "DISK (I(nsert) nom >" prompt
```

The X11 window shows the Kalinda screen; the shell window keeps the prompt, traces and `gdb`.

Headless test bench (packages `xvfb xdotool imagemagick`): `scripts/essai_x11.sh [bureau|menus|ouvrir|double_clic]`,
screenshots and traces go to `essais/`.

See also [doc/KALINDA_STRUCTURE.md](doc/KALINDA_STRUCTURE.md) (dispatch mechanism) and
[doc/KALINDA_TREE.md](doc/KALINDA_TREE.md) (source tree).
````

## 0.6 `doc/KALINDA_TREE.md` — réécriture

C'est un remplacement complet, que l'on lit dans le patch. Le fichier contient :
- l'arborescence réelle, avec l'état de chaque répertoire (actif ou gelé) ;
- l'ordre de recherche `-aI` et la règle de l'unité unique ;
- le relevé des particularismes GNAT : `pragma IMPORT` (3, dans `x86_64_X11/`), `MACHINE_CODE` et l'assembleur (`x86_64_linux/asm_code.adb`), `pragma INTERFACE(ADA,…)` avec `use at` (environ 520, cœur de la relance, à faire accepter par TLALOC), et les traces `TEXT_IO` dans du code universel.

## 0.7 `scripts/essai_x11.sh` — nouveau fichier

**Ce qu'il fait.**
- Il lance Kalinda sur un Xvfb, sur une copie de `FA.xz` : le `FA` de travail n'est jamais touché.
- Il joue un scénario à la souris, avec des coordonnées relatives à la fenêtre « KALINDA - ecran ».
- Il enregistre les captures, la console et un résumé dans `essais/`.

**Relevé des piles.** Si gdb peut s'attacher, il relève les piles de tous les fils, et signale le cas « exception non traitée, le runtime attend la fin des tâches ».
- Sous Ubuntu, `kernel.yama.ptrace_scope=1` interdit cet attachement. Dans ce cas, le script l'indique simplement.
- Pour l'autoriser le temps d'une séance : `echo 0 | sudo tee /proc/sys/kernel/yama/ptrace_scope`.

**Scénarios :** `bureau` (avec mesure du CPU au repos), `menus`, `ouvrir`, `double_clic`.

```bash
#!/bin/bash
#         ESSAI_X11.SH      BANC D'ESSAI SANS ECRAN POUR systeme_x86_64_X11
#
#         LANCE KALINDA SUR UN ECRAN VIRTUEL XVFB, INSERE UNE COPIE DU VOLUME FA.xz,
#         JOUE UN SCENARIO A LA SOURIS (XDOTOOL) ET ENREGISTRE CAPTURES ET TRACES.
#         LE FICHIER FA DE TRAVAIL N'EST JAMAIS TOUCHE.
#
#         USAGE       scripts/essai_x11.sh [ bureau | menus | ouvrir | double_clic ]          (DEFAUT : bureau)
#         SORTIE      essais/AAAAMMJJ_HHMMSS_SCENARIO/  (*.png, console.txt, resume.txt, piles.txt)
#         PAQUETS     xvfb xdotool imagemagick xz-utils (gdb facultatif, pour piles.txt)
#
#         LES COORDONNEES DES SCENARIOS SONT CELLES DE L'ECRAN KALINDA (1024 x 768),
#         RELATIVES A LA FENETRE "KALINDA - ecran" ET NON A L'ECRAN XVFB.

set -u

RACINE=$(cd "$(dirname "$0")/.." && pwd)
EXE=$RACINE/systeme_x86_64_X11
SCENARIO=${1:-bureau}
ECRAN=${KALINDA_ECRAN:-:77}
SORTIE=$RACINE/essais/$(date +%Y%m%d_%H%M%S)_$SCENARIO
TRAVAIL=$(mktemp -d)
NCAPT=0

for OUTIL in Xvfb xdotool import xz; do
	command -v $OUTIL >/dev/null || { echo "OUTIL ABSENT : $OUTIL"; exit 2; }
done
[ -x "$EXE" ]               || { echo "EXECUTABLE ABSENT : $EXE (LANCER make_x86_64_linux_X11.sh)"; exit 2; }
[ -f "$RACINE/FA.xz" ]      || { echo "VOLUME DE REFERENCE ABSENT : $RACINE/FA.xz"; exit 2; }

mkdir -p "$SORTIE"
xz -dc "$RACINE/FA.xz" > "$TRAVAIL/FA"

#         ARRET PROPRE QUOI QU'IL ARRIVE
arreter() {
	[ -n "${KPID:-}" ] && kill $KPID 2>/dev/null
	[ -n "${XPID:-}" ] && kill $XPID 2>/dev/null
	exec 3>&- 2>/dev/null
	rm -rf "$TRAVAIL"
}
trap arreter EXIT

#         ECRAN VIRTUEL
Xvfb $ECRAN -screen 0 1100x820x24 >/dev/null 2>&1 &
XPID=$!
sleep 1
export DISPLAY=$ECRAN

#         KALINDA, AVEC SON ENTREE CLAVIER SUR UN TUBE NOMME (POUR L'INVITE DISK)
mkfifo "$TRAVAIL/entree"
( cd "$TRAVAIL" && exec "$EXE" ) < "$TRAVAIL/entree" > "$SORTIE/console.txt" 2>&1 &
KPID=$!
exec 3> "$TRAVAIL/entree"

WIN=""
for N in $(seq 1 50); do
	WIN=$(xdotool search --name 'KALINDA - ecran' 2>/dev/null | head -1)
	[ -n "$WIN" ] && break
	sleep 0.2
done
[ -n "$WIN" ] || { echo "FENETRE KALINDA INTROUVABLE"; exit 1; }

#         PRIMITIVES DE SCENARIO (COORDONNEES KALINDA)
vivant()  { kill -0 $KPID 2>/dev/null; }
attendre(){ sleep ${1:-1}; }
capture() { NCAPT=$((NCAPT+1)); import -window "$WIN" "$SORTIE/$(printf %02d $NCAPT)_$1.png"; }
aller()   { xdotool mousemove --window "$WIN" $1 $2; }
clic()    { aller $1 $2; xdotool click 1; }
dbl_clic(){ aller $1 $2; xdotool click --repeat 2 --delay 120 1; }
menu()    {                                                             #| menu XTITRE YARTICLE NOM : TIRER DU TITRE A L'ARTICLE
	aller $1 10; xdotool mousedown 1; attendre 0.4
	aller $1 $2; attendre 0.4; capture "$3"; xdotool mouseup 1; attendre 1
}
inserer() { echo "I FA" >&3; attendre 4; }
cpu()     { top -b -n 2 -d 2 -p $KPID | awk -v P=$KPID '$1==P {c=$9} END {print c}'; }

#         POSITIONS CONNUES DU BUREAU (RELEVEES LE 02/12/2026)
X_FILE=125;   X_EDITION=175;   X_CLEANUP=240;   X_POMME=92
X_DISQUE=980; Y_DISQUE=72

#         SCENARIOS
attendre 2
case $SCENARIO in
	bureau)
		inserer
		capture bureau
		CPU_REPOS=$(cpu)
		;;
	menus)
		inserer
		menu $X_POMME     30  pomme
		menu $X_FILE      30  file
		menu $X_EDITION   30  edition
		menu $X_CLEANUP   30  cleanup
		;;
	ouvrir)
		inserer
		capture avant
		clic 500 400;                   attendre 1; capture deselection
		clic $X_DISQUE $Y_DISQUE;       attendre 1; capture selection
		menu $X_FILE 48 file_open;      attendre 3; capture apres_open
		clic 500 400;                   attendre 1; capture reponse_bureau
		;;
	double_clic)
		inserer
		dbl_clic $X_DISQUE $Y_DISQUE;   attendre 3; capture apres_double_clic
		clic 500 400;                   attendre 1; capture reponse_bureau
		;;
	*)
		echo "SCENARIO INCONNU : $SCENARIO"; exit 2;;
esac

#         PILES DE TOUS LES FILS (SI GDB PEUT S'ATTACHER : VOIR /proc/sys/kernel/yama/ptrace_scope)
ETAT=""
if vivant && command -v gdb >/dev/null; then
	gdb -batch -p $KPID -ex 'set pagination off' -ex 'thread apply all bt 30' > "$SORTIE/piles.txt" 2>&1
	if grep -q 'finalize_global_tasks' "$SORTIE/piles.txt"; then
		ETAT="EXCEPTION NON TRAITEE, LE RUNTIME ATTEND LA FIN DES TACHES (VOIR piles.txt)"
	elif ! grep -q '^Thread' "$SORTIE/piles.txt"; then
		ETAT="PILES NON RELEVEES (GDB N'A PAS PU S'ATTACHER)"
	fi
fi

#         RESUME
{
	echo "SCENARIO     $SCENARIO"
	echo "DATE         $(date '+%d/%m/%Y %H:%M:%S')"
	echo "EXECUTABLE   $(stat -c '%y' "$EXE")"
	if vivant; then echo "KALINDA      VIVANT EN FIN DE SCENARIO"; else echo "KALINDA      TERMINE (VOIR console.txt)"; fi
	[ -n "$ETAT" ]          && echo "ETAT         $ETAT"
	[ -n "${CPU_REPOS:-}" ] && echo "CPU AU REPOS ${CPU_REPOS} %"
	echo "CAPTURES     $NCAPT"
	echo "--- FIN DE console.txt"
	tail -5 "$SORTIE/console.txt"
} > "$SORTIE/resume.txt"
cat "$SORTIE/resume.txt"
echo "SORTIE       $SORTIE"
```

## 0.8 `scripts/inventaire_commentaires.py` — nouveau fichier

Il recense le code mis en commentaire (lignes `--` hors `--|` qui ressemblent à de l'Ada) et le regroupe en blocs.
Usage : `scripts/inventaire_commentaires.py [répertoire]`, avec `src` par défaut. Total actuel : 1 906 lignes.

```python
#!/usr/bin/env python3
"""INVENTAIRE_COMMENTAIRES.PY  usage : scripts/inventaire_commentaires.py [repertoire]   (defaut : src)

Inventaire du code Ada mis en commentaire dans KALINDA.

Une ligne est consideree comme du code commente si elle commence par `--`
(mais pas `--|`, qui est le commentaire descriptif de l'auteur) et que le
reste ressemble a de l'Ada : point-virgule final, affectation, mot-cle.
Les lignes consecutives sont regroupees en blocs.
"""
import re, sys, os, json

CODE = re.compile(r"(;\s*(--.*)?$)|(:=)|^\s*(begin|end|if|elsif|else|loop|declare|exception|when|for|while|case|return|procedure|function|package|with|use|pragma|null|exit|raise|select|accept|delay)\b", re.I)

def scan(path):
	blocs, cur = [], None
	with open(path, encoding="latin-1") as f:
		for n, line in enumerate(f, 1):
			s = line.expandtabs(10).strip()
			ok = False
			if s.startswith("--") and not s.startswith("--|"):
				body = s[2:].strip()
				if body and not set(body) <= set("-=_#.* ") and CODE.search(body):
					ok = True
			if ok:
				if cur and cur[1] == n - 1:
					cur[1] = n; cur[2] += 1
				else:
					cur = [n, n, 1]; blocs.append(cur)
	return blocs

root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src")
res = {}
for d, _, fs in os.walk(root):
	for fn in fs:
		if fn.endswith((".adb", ".ads")):
			p = os.path.join(d, fn)
			b = scan(p)
			if b:
				res[os.path.relpath(p, root)] = b
tot = sorted(res.items(), key=lambda kv: -sum(x[2] for x in kv[1]))
for p, b in tot:
	n = sum(x[2] for x in b)
	gros = [f"{x[0]}-{x[1]}" for x in b if x[2] >= 5]
	print(f"{n:5d} lignes  {len(b):3d} blocs  {p:50s} gros blocs: {' '.join(gros)}")
print("TOTAL", sum(sum(x[2] for x in b) for b in res.values()))
```

## 0.9 Ménage git, raisonné

| Élément | Décision |
|---|---|
| `FA` (100 Mio) | on ne le suit plus ; on suit `FA.xz` (16 Ko), et on refait le volume de travail par `xz -dk FA.xz` |
| `systeme_x86_64_X11`, `_linux`, `_linux_fb`, `go`, `ide_x86_64_linux` | on ne les suit plus ; ce sont des produits des scripts |
| `build_rpi1Bplus_nu/` (`.o`, `.ali`) | on ne le suit plus |
| `src_pdf/` | gardé (impressions, à votre convenance) |

**Pas de réécriture de l'historique.** Le pack ne fait que 12,7 Mio : les blobs de 100 Mio (quatre `FA`, `nfo`, `build_x86_64_linux/FA`) se compressent à environ 100 Ko chacun. GitHub ne proteste qu'au moment où l'on pousse un tel blob ; une fois FA hors suivi, il n'y en aura plus.

Si vous voulez tout de même un historique propre, ce qui change tous les identifiants de commit et oblige à recloner partout :
`git filter-repo --invert-paths --path FA --path nfo --path build_x86_64_linux --path go --path ide_x86_64_linux --path-glob 'systeme_x86_64_*'`, puis `git push --force`.

## Validation (clone neuf de `main`, patch et ménage appliqués)

- **Construction.** Les deux scripts aboutissent : X11 et fb.
- **`bureau` :** Kalinda est vivant, et le CPU au repos est à 88 %.
- **`menus` :** les quatre menus se déroulent.
- **`ouvrir` et `double_clic` :** le banc signale « EXCEPTION NON TRAITEE, LE RUNTIME ATTEND LA FIN DES TACHES ».
- **`git status --ignored` :** n'apparaissent comme ignorés que `FA`, les `build_*`, `essais/` et les exécutables.

---

## Constats faits pendant le lot (pour les lots suivants)

**S2 était une fausse alerte.** C'est `POST_MOUNT` (`finder_code.adb`, vers la ligne 543) qui sélectionne exprès le volume qu'il vient de monter. Un clic sur le bureau le désélectionne bien, et l'icône redevient blanche.

**Diagnostic de S1, le volume qui ne s'ouvre pas.** Ce n'est pas un interblocage. La pile relevée par gdb est la suivante :

```
finder_code.traite_clic_contenu            finder_code.adb:1139
 clic_in_icon_of_element                   finder_code.adb:1012
  open_elements                            finder_code-lists.adb:1172
   traite_un_morceau                       finder_code-lists.adb:1142
    build_dir_list (dir_idx=2)             finder_code-lists.adb:917
     KALINDA.FILES.GET_CAT_INFO(":", PARENT_HDR.FOLD, 2)
      IMPL.TRANSLATE                       kalinda-files-impl.adb:1242   raise IO_EXCEPTIONS.NAME_ERROR
```

1. La liste du bureau a `FOLD => NO_FOLDER` (`finder_code-lists.adb`, vers la ligne 1761).
2. Pour l'élément volume, `BUILD_DIR_LIST` demande `":"` relativement à ce dossier sans volume, et `TRANSLATE` lève `NAME_ERROR`. Pour un volume posé sur le bureau, le dossier à lister est la racine du volume.
3. L'exception n'est traitée nulle part. Le runtime GNAT attend alors, dans `finalize_global_tasks`, la fin des tâches de bibliothèque. Mais `EXCLUSIVITE`, `CURSOR_ACCESS`, `SERVICE`, `LISTEN` et `DETECTE_INSERTION_EJECTION` ne se terminent jamais.
4. Le programme gèle donc sans afficher le nom de l'exception, et le CPU tombe à 1 %.

**Suite proposée.**
- **Lot 1** (concurrence, petit) : rendre les tâches système terminables. On ajoute `or terminate` aux sémaphores-tâches, et un traite-exception de dernier niveau qui arrête les pilotes puis relève l'exception. Toute exception non traitée devient alors un message lisible dans le shell, au lieu d'un gel. On y ajoute l'attente au repos (CPU) et le passage de `pragma IMPORT` à `pragma INTERFACE (C, …)`.
- **Lot 2** : `BUILD_DIR_LIST` et l'ouverture d'un volume depuis le bureau.
