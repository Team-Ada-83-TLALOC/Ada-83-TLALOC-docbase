# Passation — gestion de bibliothèque de TLALOC (lots 109 à 114)

*8 décembre 2026, après le lot 114. Complément de `claude/passation.md`, qui reste la passation de l'expanseur et des
campagnes ACVC jusqu'au lot 108 : règles de travail, remise en route de l'environnement, connaissances de l'expanseur
et du frontal. Ce document décrit ce que le chantier bibliothèque a ajouté, et ce qui est périmé dans la passation
principale (§ 8).*

**Archive.** Comme les autres notes : dépôt `Team-Ada-83-TLALOC/Ada-83-TLALOC-docbase`, répertoire
`doc/Travail_IA_Claude_ChatGPT`.

## 0. Pour reprendre

1. `claude/passation.md` (règles, environnement), puis ce document.
2. Scripts : `claude/outils/scripts_session_lot114.md` (versions courantes de `build_essai.sh`, `compile_seul.sh`,
   `autocomp.sh`, `deux_compilateurs.sh`, et les quatre `essai_*.sh` du chantier) ; les autres scripts restent ceux de
   `scripts_session_lot98.md` et antérieurs.
3. L'étude et les notes, dans l'ordre : `etude_bibliotheque.md`, `conception_bibliotheque_etape1.md`,
   `conception_lot109.md`, `conception_bibliotheque_etape2.md`, `conception_lot110.md`, `conception_lot111.md`,
   `conception_lot112.md`, `conception_bibliotheque_etape3.md`, `conception_lot113.md`, `conception_lot114.md`.

**État des lots.**

| Lot | Objet | Commit local de session | Chez l'utilisateur |
|---|---|---|---|
| 109 | catalogue `ADA__LIB.CAT`, `LIST` | `7908421` | appliqué |
| 110 | cohérence par empreintes, BIND vérifie, `REMOVE` | `359a1ba` | appliqué, poussé (`9754271`) |
| 111 | un fichier par corps, ordre d'élaboration écrit par BIND, corps exigés | `2c76d25` | appliqué, poussé (`4e0b71d`) |
| 112 | bibliothèques parentes, `PARENT`, `LIST /ALL` | `aebcc7f` | appliqué |
| 113 | boucle d'ordres, `PROJECT`, `PROMPT`, `EXIT` | `c04c35e` | appliqué, poussé (`e71f2df`, avec le tasking N2) |
| 114 | `LOAD`, `MAKE`, `LIST /SOURCE` | `b141385` sur `e71f2df` | livré le 8 décembre ; **fasmg à vérifier** (§ 6) |

Le dépôt de l'utilisateur avance en parallèle sur le **tasking** (autre session : `etude_tasking.md`,
`conception_tasking_*.md`). Avant un nouveau lot : `git fetch`, se recaler sur `origin/main`, et **refaire la référence**
(point fixe, campagnes C et B) sur cet état.

## 1. Les ordres de TLALOC

TLALOC lit une suite d'ordres sur l'entrée standard, un par ligne, jusqu'à `EXIT` ou la fin de l'entrée
(`./T2.exe <<< "COMPILE x"` est une session d'un ordre). Ligne vide et ligne `--` ignorées. Un ordre qui échoue
termine l'ordre, pas la session ; une exception imprévue termine la session (sa trace situe le plantage).

```
COMPILE [/STOP_PHASE=SYNTAX|LIB|SEMANTICS|EXPAND|WRITELIB] source
BIND unit                        CODE [/TARGET_CPU=...] [/MAP] unit          DUMP [/FORMAT=...]
LIST [/DEPEND] [/ALL] [unit]     LIST /SOURCE                                REMOVE unit
PARENT [/REMOVE] dir             LOAD [/REMOVE] source
MAKE [/LIST] [/NOCODE] [/TARGET_CPU=...] [/MAP] [unit]
PROJECT dir                      PROMPT [/OFF]                               EXIT        HELP [verb]
```

`/PROJECT=dir` sur un ordre vaut pour cet ordre ; `PROJECT dir` fixe le projet des suivants (départ : `./`).

## 2. La bibliothèque

Un répertoire `ADA__LIB/` sous le répertoire du projet.

| Fichier | Contenu |
|---|---|
| `<U>.DCL`, `<U>.BDY`, `<P>-<S>.SUB` | DIANA de la spécification, du corps, de la sous-unité. Un corps de sous-programme sans spécification est un `.DCL` de genre `CR` |
| `<U>.FINC` | LLIR de la spécification |
| `<U>.BDY.FINC` | LLIR du corps (lot 111) ; un corps générique n'a pas de code |
| `<P>-<S>.FINC`, `.WFINC` | LLIR d'une sous-unité, et ses `with` |
| `<MAIN>.X86_64LFAS` | fichier principal, **toujours réécrit par BIND**, avec les `include` dans l'ordre d'élaboration |
| `ADA__LIB.CAT` | le catalogue. **Il fait foi** : un fichier DIANA sans entrée n'est pas dans la bibliothèque |
| `$$$.TMP`, `$$$.NUL` | arbre de la compilation en cours ; sortie coupée quand un corps recode sa spécification |

`ADA__LIB.CTL`, le compteur `T`, les noms courts `$$$` et `XD_TIMESTAMP` (toujours 0) n'existent plus.

### 2.1 Le catalogue (`V 4` ; `V 3` se lit encore)

Texte, une information par ligne, une lettre en première colonne.

```
V 4
L ../rt/                    bibliothèque parente : répertoire de son PROJET, absolu ou relatif au projet courant
U P.DCL                     une unité ; clé : nom du fichier DIANA
N P                         nom complet (PARENT.S1.S2 pour une sous-unité)
G SP                        nature S / C / U, sorte P paquetage, R sous-programme, G générique, I instanciation, T tâche
F p.ads                     source, tel que donné à COMPILE
H ULI09J9D44                empreinte du texte source
E S2K49L1U7E                empreinte de l'unité : hachage du fichier DIANA écrit
T 12                        numéro d'ordre de compilation (information seulement)
A J                         compilée (N réservé, inemployé)
D Q.DCL P7FFC63CIR          dépendance directe, et l'empreinte qu'elle avait
S P-S.SUB                   souche : sous-unité attendue par ce corps
X C                         la spécification exige un corps
P outils.ada                (lot 114) un source connu, après les unités
H 5N2KQ0A1BC                empreinte de son texte au moment du relevé
O S OUTILS                  unité qu'il fournit : S, C ou U, et son nom
W REPORT                    unité nommée par un with
B PILE.VIDER                sous-unité annoncée par une souche
```

**Empreintes.** Deux hachages de 25 bits (`H1 = (H1*33 + c) mod 33_554_393`, `H2 = (H2*61 + c + 1) mod 33_554_383`,
départs 5381 et 1), dix chiffres de base 32 ; même calcul par gnat et par TLALOC. Source : par ligne, indépendant de
CR/LF et des lignes vides de fin. Unité : les mots de 16 bits de chaque page écrite.

### 2.2 Validité (calculée à la demande, jamais rangée)

Une unité est **à jour** si chaque dépendance directe est au catalogue, porte encore l'empreinte notée, n'est pas en
cours de compilation, et est elle-même à jour. Sinon **OBSOLETE**, avec sa cause (`Q.DCL WAS RECOMPILED`,
`IS NOT IN THE LIBRARY`, `IS BEING RECOMPILED`). Conséquence : une unité recompilée à l'identique n'invalide personne.

- `COMPILE` refuse un `with` d'une unité absente ou obsolète (erreur située).
- `BIND` parcourt la fermeture du principal : unité absente ou obsolète, corps exigé absent ou obsolète,
  sous-unité absente → messages, rien n'est écrit. Un corps facultatif obsolète est écarté (LRM 10.3).
- Règle « corps exigé » : `IDL.DECLS_EXIGENT_UN_CORPS`, commune à `GEN_SUBS` et à `WRITE_LIB`.

### 2.3 Parentes (lot 112)

Recherche : bibliothèque courante, puis les parentes dans l'ordre des lignes `L`, en profondeur. On n'écrit que dans la
courante ; **masquer une unité de parente est refusé**. Les `include` des unités de parente portent leur chemin ;
`TARGET_CODE.LEX` résout un include relatif depuis le répertoire du fichier qui inclut (règle de fasmg).
TLALOC compilé avec le runtime en parente est identique, octet pour octet, à T2t.

### 2.4 `LOAD` et `MAKE` (lot 114)

- Le **relevé** d'un source (`IDL.SRC_PHASE`, après `PAR_PHASE`, dans `LOAD` et dans `COMPILE`) : unités fournies,
  unités nommées par `with`, souches. Tout se raisonne sur les **noms d'unités**.
- `MAKE unit` : sources utiles (fermeture par `with`, corps, spécifications, parents, sous-unités) ; arcs **durs**
  (LRM 10.3 : spécification nommée, propre spécification, parent, `_STANDRD`) et **mous** (corps d'une unité nommée et
  ses sous-unités : TLALOC instancie un générique par copie du corps, « le corps au plus tôt ») ; ordre respectant les
  durs, et les mous sauf cycle ; textes changés relevés de nouveau ; chaque source compilé s'il le faut, la question
  étant posée **juste avant** sa compilation ; puis `BIND` et `CODE`.
- `MAKE` sans unité : tous les sources connus, sans BIND.
- Le témoin d'une compilation réussie est le catalogue, pas un code de retour.
- Une unité n'a qu'un source : le dernier relevé l'emporte, et c'est dit.
- `bin/make_TLALOC` : fichier d'ordres (106 `LOAD` puis `MAKE TLALOC`) ; `./T2.exe < make_TLALOC` donne T2t.

## 3. Où est le code

| Fichier | Rôle |
|---|---|
| `src/ada_comp/catalogue.ads`, `.adb` | le catalogue ; ne dépend que de `TEXT_IO`. Livré en module entier à chaque lot |
| `src/ada_comp/catalogue-sources.adb` | sous-unité `CATALOGUE.SOURCES` : sources connus, arcs, ordre (`PREPARER`), « à compiler » |
| `src/ada_comp/idl-src_phase.adb` | le relevé |
| `src/ada_comp/idl-lib_phase.adb` | note les dépendances directes ; `LOAD_UNIT` rend `TREE_VOID` pour une unité absente ou obsolète ; `ABSENCE` pour les messages ; refus du masquage |
| `src/ada_comp/idl-write_lib.adb` | `NOTER_AU_CATALOGUE` pour **toutes** les unités avant toute recopie (la recopie marque les nœuds), hachage des pages, `CATALOGUE.ECRIRE` |
| `src/par_phase/idl-par_phase.adb` | `CATALOGUE.HACHER_LIGNE` dans `GET_SOURCE_LINE` |
| `src/expander/expander.adb` | BIND : `include` d'après `CATALOGUE.ORDONNER` |
| `src/expander/expander-utils.adb`, `-structures.adb` | `.BDY.FINC`, `COUPER_SORTIE` / `RETABLIR_SORTIE`, `NOM_ANCETRE` |
| `src/target_code/target_code-lex.adb` | pile `DIRS` des répertoires d'include |
| `src/ada_comp/tlaloc.adb` | la session et les ordres ; `PROCESS_SOURCE` est le cœur de `COMPILE` et de `LOAD` |
| `bin/text_io.adb` | entrée standard : `GET_LINE` jusqu'à LF, `END_ERROR` à la fin (lot 113) |
| `bin/comp_PREDEFS`, `bin/comp_TLALOC` | toujours valables (amorçage par l'ancien chemin) ; `catalogue*.ad?` compilés avant IDL |

## 4. Chiffres

| Lot | Point fixe (octets) | C (T1 et T2) | A | B (T1) | Témoins |
|---|---|---|---|---|---|
| 108 | 12 176 600 | 1 879 | 116 | 1 146 + 27 | 196 / 206 |
| 109 | 12 277 432 | 1 879 | 116 | 1 146 + 27 | 196 / 206 |
| 110 | 12 303 760 | 1 881 | 116 | 1 153 + 27 | 196 / 206 |
| 111 | 12 332 368 | 1 884 | 116 | 1 153 + 27 | 196 / 206 |
| 112 | 12 379 048 | 1 884 | 116 | 1 153 + 27 | 196 / 206 |
| 113 | 12 396 272 | 1 884 | 116 | 1 153 + 27 | 196 / 206 |
| dépôt `e71f2df` (113 + tasking N2) | 12 417 808 | 1 884 | — | 1 153 + 27 | — |
| 114 (sur `e71f2df`) | 12 556 104 | 1 884 | 116 | 1 153 + 27 | 196 / 206 |

Gagnés : ca1022a, ca3006c (lot 110) ; ba3006a/b, ba3007a/b, ba3008a/b, ba3013a (lot 110, série B) ; ca3006d, ca5006a,
ca1105b (lot 111).

## 5. Critère d'acceptation, ajouts

Au critère de `passation.md` § 2 s'ajoutent, pour tout lot qui touche la bibliothèque, les quatre essais, chacun joué
avec T1 et avec T2 (`C=` une campagne préparée), **sorties identiques** :

- `essai_bibliotheque.sh` : recompilations, obsolescence, corps exigés et facultatifs, `REMOVE`, corps mutuels ;
- `essai_parentes.sh` : trois niveaux, chemins relatif et absolu, masquage, parente modifiée ou retirée ;
- `essai_session.sh` : erreurs puis ordres justes, deux projets, invite ;
- `essai_make.sh` : dix scénarios de `LOAD` et `MAKE`.

Et : `./T2.exe < make_TLALOC` doit donner un exécutable identique à T2t.

**Comparer les verdicts sur la colonne verdict** de `resultats.tsv` (colonne 4) : `cut -f1,4`. Une comparaison faite
sur les colonnes 1 et 2 (test, chapitre) ne dit rien ; l'erreur a été commise au lot 112, puis rattrapée.

## 6. À vérifier, limites, suites possibles

- **fasmg au lot 114 : non vérifié.** fasmg occupe 3,0 Go pour assembler TLALOC à `e71f2df` ; au lot 114 il s'arrête
  sur « not enough memory to complete the assembly » dans un environnement de 8 Go. Mémoire de la machine ou plafond
  de fasmg : inconnu. TARGET_CODE n'est pas touché. À vérifier chez l'utilisateur (T2f / T3f).
- **Dépendances sans `with`.** `MAKE` ne connaît que les `with`, les corps, les parents et les souches. Une unité dont
  le compilateur a besoin sans que le source la nomme (runtime du tasking) doit être déjà compilée, dans la
  bibliothèque ou dans une parente. C'est le point de contact avec le chantier tasking.
- `MAKE` refait toujours `BIND` et `CODE` (pas de date de fichier) ; `/NOCODE` l'évite.
- `PRAGMA ELABORATE` n'est pas lu par BIND.
- `END_OF_FILE` sur l'entrée standard consomme un caractère (runtime) ; le pilote ne s'en sert pas.
- Tests de bibliothèque restants : ca3009a, c86002a/b ; série B, chapitre 10 : ba1020*, ba1101b/e/f, ba2001a/c/e.
- Suites possibles : runtime en bibliothèque parente pour les campagnes (fin de la recopie de `base_tlaloc`) ;
  `comp_TLALOC` remplacé par `make_TLALOC` ; `MAKE` qui saute BIND et CODE quand rien n'a changé.
- Trois choix du lot 111 jamais explicitement validés, mais en service depuis : nom `.BDY.FINC`, fichier principal
  toujours réécrit par BIND, règle « corps exigé » dans `IDL`.

## 7. Pièges rencontrés

- **Noter avant de recopier.** `WRITE_LIB` recopie les unités une à une et marque les nœuds ; les symboles partagés
  d'un fichier à plusieurs unités sont marqués par la première recopie. Tout ce qui lit des noms (`PRINT_NAME`) se
  fait dans une boucle préalable.
- **`CATALOGUE.OUVRIR` relit tout.** Ce qui doit survivre d'un ordre à l'autre (résultat de `PREPARER`, sources déjà
  comparés) est rangé à part, dans le corps de `SOURCES`.
- **Formes que T2 code mal** (TROU de l'expanseur), à éviter dans les sources : `return P.all;` et
  `X : constant STRING := P.all;` pour `P` accès à `STRING`. Écrire `P( 1 .. P'LAST )`.
- **Ada 83** : pas de déclaration après un corps (une fonction locale avant une constante qui l'appelle : sortir la
  fonction) ; opérateurs d'un type énuméré d'un autre paquetage non visibles sans `use` (d'où `EST_A_JOUR`,
  `EST_OBSOLETE`) ; `for I in S'LENGTH + 1 .. N` refusé par gnat `-gnat83`.
- **Deux fonctions de même nom** dans `CATALOGUE` et sa sous-unité : `= null` devient ambigu (d'où `TROUVER`).
- **Bibliothèques T1 et T2 incompatibles** (DIANA) : un essai prend la base de la campagne préparée avec le même
  compilateur.
- **Entrée standard d'un T2 antérieur au lot 113** : plusieurs ordres dans un tube sont lus comme une seule ligne.
- `git stash` échoue sur des fichiers ajoutés par `git add -N` ; pour vérifier un patch, `git worktree add` sur `HEAD`.
- Le nom d'un exécutable donné à `prepare` : `.x86exe` pour un T2 (copie de `T2.exe`, déjà passée par `patch_memsz.py`).

## 8. Ce qui est périmé dans `claude/passation.md`

- § 3.4, le compteur `T` d'`ADA__LIB.CTL` et sa limite de 32 767 : sans objet depuis le lot 110. Les lignes
  `printf … > ADA__LIB.CTL` d'`autocomp.sh` et de `deux_compilateurs.sh` sont inoffensives.
- § 5, « Chaîne » : `BIND` lit maintenant le catalogue, vérifie la fermeture et écrit l'ordre d'élaboration.
- § 0.3, « Écartés, convenu : bibliothèque » et § 6, point 1 : ca1022a, ca3006c/d, ca1105b, ca5006a passent.
- § 3, disposition : le clone est en `$R/depot/Ada-83-TLALOC-compiler` dans les sessions du chantier bibliothèque.
- Le pilote ne lit plus un seul ordre par processus.
- `COMPILE` écrit ` ..... n error(s)` au lieu de ` ..... Ok` après des erreurs (lot 114).
