# Bibliothèque, étape 3 : boucle d'ordres et `MAKE` — note de conception

*8 décembre 2026, après le lot 112 (commit local `aebcc7f`). Rien n'est livré ; les mesures viennent d'un prototype jeté.*

## 1. Ce que le prototype a mesuré

Prototype : la lecture de l'ordre du pilote mise dans une boucle, rien d'autre.

| Essai | Résultat |
|---|---|
| T1 (gnat), les 102 `COMPILE` de `comp_PREDEFS` + `comp_TLALOC` en **un seul processus** | 101 `.FINC` et le catalogue identiques à la construction ordre par ordre |
| T2, les 102 `COMPILE` + `BIND` + `CODE` en un seul processus | bibliothèque, catalogue et exécutable identiques : **point fixe en un seul processus** |
| Temps T2 | 85 s en boucle, 87 s avec un processus par ordre |
| Mémoire T2 | 586 Mo au plus en boucle ; `CODE TLALOC` seul en prend 565 |
| Source faux, source absent, unité absente au BIND, puis ordres corrects | la session continue, les ordres suivants sont justes |

Donc : **les phases se rejouent telles quelles**, sans remise à zéro à écrire, et la mémoire ne s'accumule pas.

Deux défauts trouvés, tous deux dans le runtime `text_io.adb` (T2 seulement, gnat n'est pas touché) :

1. `GET_LINE` sur l'entrée standard fait une seule lecture système : sur un tube ou un fichier redirigé, il rend
   **tout le bloc**, plusieurs lignes d'un coup. Au clavier on ne le voit pas.
2. À la fin de l'entrée, `LAST` vaut -1 (`CONSTRAINT_ERROR`) au lieu de lever `END_ERROR` ; `END_OF_FILE` sur
   l'entrée standard consomme un caractère.

Correction prototypée : sur l'entrée standard, `GET_LINE` lit octet par octet jusqu'à LF, et lève `END_ERROR` à la fin.
`END_OF_FILE` n'est pas corrigé ; le pilote ne s'en sert pas.

## 2. Deux lots

### Lot 113 — la boucle d'ordres

- Le pilote lit des ordres jusqu'à la fin de l'entrée ou jusqu'à `EXIT`. Un ordre par ligne ; ligne vide et ligne `--` ignorées.
- **Les scripts actuels ne changent pas** : `./T2.exe <<< "COMPILE x"` est une session d'un seul ordre.
- Une erreur (ordre inconnu, source faux, unité absente) termine l'ordre, pas la session.
  Une exception imprévue est rattrapée dans la boucle : message, et la session continue.
- Projet courant : `/PROJECT=dir` sur un ordre vaut pour cet ordre, comme aujourd'hui ; un ordre nouveau
  `PROJECT dir` fixe le projet des ordres suivants.
- Invite : voir la question 1.
- Runtime : la correction de `GET_LINE` ci-dessus.

Touche : `tlaloc.adb` (boucle, `EXIT`, `PROJECT`), `text_io.adb` (deux blocs). Petit lot.

### Lot 114 — `LOAD` et `MAKE`

**`LOAD source`** — fait connaître un source sans le compiler. Analyse syntaxique seule (`PAR_PHASE`), puis relevé,
pour chaque unité du fichier : nom, genre, clauses `with`, parent d'une sous-unité, souches. L'unité entre au
catalogue dans l'état **à compiler** (`A N`, réservé depuis le lot 109), avec son source et l'empreinte du source.
Une unité déjà compilée depuis ce même source n'est pas touchée. L'ordre des `LOAD` est indifférent.

Il n'y a pas de `MAKE /SOURCE=répertoire` : lister un répertoire demande un appel système que ni Ada 83 ni le
runtime n'offrent. Un fichier d'ordres `LOAD` se fabrique en une ligne (`ls *.ad? | sed 's/^/LOAD /'`), et il n'est
utile que la première fois : ensuite le catalogue connaît le source de chaque unité.

**`MAKE unit`** :

1. Fermeture du programme principal dans le catalogue : dépendances, corps, sous-unités.
2. Est **à compiler** une unité : jamais compilée ; dont le source a changé (l'empreinte du fichier est recalculée) ;
   obsolète ; ou qui dépend d'une unité à compiler.
3. On compile des **fichiers** : un fichier à plusieurs unités est compilé une fois, les arcs sont remontés au fichier.
   Un cycle entre fichiers est une erreur dite.
4. Ordre : spécification avant corps ; unité nommée dans un `with` avant celle qui la nomme ; corps parent avant
   sous-unité ; et **corps au plus tôt** — le corps d'une unité nommée dans un `with` passe avant, sauf si cela fait
   un cycle. Cette règle couvre le besoin propre à TLALOC (corps du générique avant l'instanciation) sans drapeau
   « déclare un générique ».
5. Compilation des fichiers dans le processus, arrêt au premier fichier en erreur ; puis `BIND`, puis `CODE`.
6. Une unité à compiler qui est dans une **parente** : message, arrêt. `MAKE` n'écrit que dans la bibliothèque courante.

Qualifieurs : `/LIST` (dit ce qui serait compilé, ne fait rien), `/NOCODE` (s'arrête après `BIND`), `/TARGET_CPU`.

Catalogue : une ligne nouvelle `W fichier` (dépendance annoncée par le source, sans empreinte) pour les unités
à compiler ; la version passe à `V 4`.

Touche : `catalogue` (état N, lignes `W`, ordre des fichiers), un module neuf pour le relevé après `PAR_PHASE`,
`tlaloc.adb` (verbes, et `DO_COMPILE` qui doit rendre « erreurs ou non »).

**Recette propre au lot 114**, en plus du critère habituel : un fichier `bin/make_TLALOC` (les `LOAD` dans le
désordre, puis `MAKE TLALOC`) doit donner un exécutable identique à T2t. `comp_PREDEFS` et `comp_TLALOC`
restent, pour vérifier l'amorçage par l'ancien chemin.

## 3. Questions

1. **Invite.** Sans appel système, le pilote ne sait pas s'il parle à un clavier. (a) Pas d'invite par défaut, un
   ordre `PROMPT` l'allume — les scripts et les campagnes ne voient aucun changement (proposé) ; (b) invite toujours.
2. **`PROJECT dir`** comme ordre qui fixe le projet courant : d'accord, ou autre nom ?
3. **Découverte par `LOAD`** explicite, sans lecture de répertoire : d'accord ?
4. **`MAKE` va jusqu'à l'exécutable** (`/NOCODE` pour s'arrêter au BIND) : d'accord ?
5. **Noms** : `LOAD`, `MAKE`, `EXIT`, `/LIST`, `/NOCODE`.
6. **Deux lots** (113 boucle, 114 `MAKE`) plutôt qu'un seul.
