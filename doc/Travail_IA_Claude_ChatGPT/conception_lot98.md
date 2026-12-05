# Lot 98 : série B, suite (note de conception et réalisation)

*5 décembre 2026. Après le lot 97 (`camp_97n`) : 802 + 13 tests B justes, 341 B_MANQUE, 1 557 lignes `ERROR` manquées. Périmètre : la proposition de `conception_lot97.md` § 10 (« tu peux avancer sur la suite ») : `goto`, `exit` et `return` (5.7 à 5.9), lecture d'un paramètre `out` (6.2), expressions statiques exigées (4.9). La note rend compte directement de la réalisation.*

## 1. Bilan

| Verdict B (T1) | Lot 97 | Lot 98 |
|---|---|---|
| B_PASSED + B_PASSED_PLUS | 802 + 13 | **845 + 13** |
| B_MANQUE | 341 | 298 |
| B_ARRET_SYNTAXE | 61 | 61 |
| B_REFUS_OK | 1 | 1 |
| COMPIL_PLANTE, COMPIL_DELAI | 0 | 0 |
| Lignes `ERROR` manquées | 1 557 | **1 241** (−316) |

Transitions : 43 B_MANQUE deviennent B_PASSED, aucune autre. `compare_b.py` : critère tenu. Les 43 tests gagnés :
b32201a, b34007q, b37303a, b37312b, b49002a, b49003a, b49005a, b49006a, b49007a, b49007b, b49008c, b49009a, b49009b, b49009c, b49010a, b49011a, b53009c, b57001a…d, b58001a, b58002a, b58002b, b59001a, b59001c…i, b62006b, b62006c, b62006e, b62006f, b85007b, b85007c, b95074a, b95074b, b95074e, b95074f, bc1002a.

Le frontal porte l'essentiel. Deux sources hors frontal lisaient un paramètre `out` et sont corrigées (§ 6). L'expanseur n'est pas modifié dans son comportement.

## 2. `goto`, `exit`, `return` (LRM 5.7, 5.8, 5.9)

`NOD_WALK.CONTROLER_GOTO (BLOCK_BODY, SOURCE_NAME)`, appelé pour le corps (`DN_BLOCK_BODY`) d'un sous-programme, d'un paquetage ou d'une tâche, après son parcours. Deux passes sur les instructions : la première recense les étiquettes avec la suite (`STM_S`) qui les contient et le corps ou bloc qui les déclare ; la seconde juge. Chaque corps interne a son propre appel.

- **`goto`** : la suite qui contient l'instruction étiquetée doit englober le `goto`, dans le même corps. Sont donc refusés le saut dans une instruction composée (`if`, `case`, boucle, bloc), d'une alternative à une autre, d'un traitement d'exception vers la suite qu'il protège, hors d'un corps ou d'un `accept`. Message : `ILLEGAL TARGET FOR GOTO STATEMENT`.
- **Étiquettes** : deux étiquettes de même nom dans le même corps ou bloc : `DUPLICATE LABEL IN THE SAME BODY OR BLOCK`.
- **`exit`** : la boucle nommée (`SM_STM`) doit englober l'`exit` dans le même corps, sans `accept` entre les deux : `EXIT STATEMENT NOT WITHIN THE LOOP IN THIS BODY`.
- **`return`** : avec expression dans une fonction seulement, sans expression dans une procédure ou un `accept` ; hors d'un sous-programme ou d'un `accept` (corps de paquetage ou de tâche) : `RETURN WITH AN EXPRESSION OUTSIDE A FUNCTION`, `RETURN WITHOUT AN EXPRESSION IN A FUNCTION`, `RETURN STATEMENT OUTSIDE A SUBPROGRAM OR ACCEPT`. Un générique se reconnaît par sa spécification (`SM_SPEC`).

Instructions parcourues : étiquetées, `if`, `case`, boucles, blocs (suite et traitements d'exception), `accept`, `select` (alternatives, appels d'entrée conditionnels et temporisés).

## 3. Lecture d'un paramètre `out` (LRM 6.2)

`REQ_UTIL.VERIFIER_LECTURES (E, ECRITURE, SITE)` parcourt une expression ou un nom. La valeur d'un formel `out`, ou d'un de ses sous-composants, ne peut être lue. Restent permis :
- ses discriminants (`E.D`, `REC1.CMP.DSC`) ;
- les attributs qui ne lisent pas la valeur (`FIRST`, `LAST`, `LENGTH`, `RANGE`, `SIZE`, `ADDRESS`, `CONSTRAINED`, `POSITION`, `FIRST_BIT`, `LAST_BIT`), si le préfixe n'est pas d'un type accès ; pour un formel `out` d'accès, `A'FIRST` lit le pointeur (b62006c) ;
- l'écriture : cible d'une affectation, actuel d'un formel `out`. Les indices, les bornes de tranche et les préfixes d'accès d'une cible restent lus (`C2 (1)`, `C1.C.ALL (5)`).

Les entrées d'une tâche sont traitées comme les sous-programmes (b95074a/b/e/f, discriminants d'un formel `out` lus dans un `accept`). Un renommage est suivi jusqu'à l'objet renommé, l'erreur étant signalée à l'emploi (`REC3` renomme `REC1` qui renomme `OUT_REC` ; b85007b/c). Un appel de fonction n'est pas parcouru : ses actuels sont vus à leur résolution.

Points d'appel : affectation (nom en écriture, expression en lecture), condition d'`if` et de `select`, expression de `case`, `exit`, `return`, itérations `while` et `for` (dans la seconde passe de `CONTROLER_GOTO`) ; actuels de paramètres (`RED_SUBP.VERIFIER_MODE` : écriture pour un formel `out`, lecture sinon). Message : `VALUE OF AN OUT PARAMETER CANNOT BE READ`.

**Attribut `CONSTRAINED`.** Il ne déréférence pas implicitement un accès (LRM 3.7.4, 4.1) : `ACC_REC'CONSTRAINED` est refusé quel que soit le mode, `ACC_REC.ALL'CONSTRAINED` admis (b62006c, b34007q).

## 4. Expressions statiques (LRM 4.9)

`SM_VALUE` porte la valeur calculée à la compilation ; il sert aussi au repli des constantes par l'expanseur et ne change pas. `CHK_STAT.EST_STATIQUE (EXP)` ajoute la définition de l'Ada 83 : une expression statique a une valeur, et de plus
- conversion, forme de contrôle (`and then`, `or else`) et test d'appartenance ne sont pas statiques ;
- une expression qualifiée l'est si sa marque désigne un sous-type statique (`T'(1)` avec `T` formel générique, ou dérivé d'un formel, ne l'est pas ; b49002a, b49011a) ;
- une constante l'est si elle est déclarée (et non renommée) avec un sous-type statique et une valeur initiale statique (b49007b) ;
- un attribut l'est si son préfixe désigne un sous-type statique et son paramètre éventuel est statique : `ARR'FIRST`, `TSK'CALLABLE`, `OBJ'CONSTRAINED`, `PTR'STORAGE_SIZE`, `OBJ.C'POSITION` ne le sont pas (b49009a) ;
- un appel d'opérateur prédéfini l'est si ses actuels le sont (b49008c).

`VALEUR_STATIQUE (EXP)` rend `SM_VALUE` si l'expression est statique, vide sinon. `INTERVALLE_STATIQUE (R)` juge un choix intervalle : bornes statiques, sous-type statique, `'RANGE` jamais ; un nœud non prévu est admis.

Contextes contrôlés :
- **Choix de `case` et de partie variante** (`NOD_WALK.WALK_DISCRETE_CHOICE_S`) : `CHOICE MUST BE STATIC`. Ils n'étaient pas contrôlés du tout : `WHEN V =>` avec `V` variable passait (b49005a).
- **Nombre nommé** : `NAMED NUMBER EXPRESSION MUST BE STATIC` (3.2.2 ; `5 MOD 0`, `2 ** INTEGER (1.5)`, `SI'POS (V)`).
- **Bornes, précision, `delta` et `digits`** d'une définition de type entier, réel ou fixe et des contraintes de précision : `VALEUR_STATIQUE` remplace `GET_STATIC_VALUE` ; les messages existants (`BOUNDS MUST BE STATIC`…) s'appliquent. Le message de la borne supérieure d'un type fixe désigne désormais cette borne.
- **Choix d'un agrégat tableau** : la valeur d'un choix, ou la borne inférieure d'un choix intervalle, est `VALEUR_STATIQUE` ; un choix non statique parmi plusieurs reçoit `CHOICE MUST BE STATIC` (b49002a, b49009c).

Gain : 12 tests de 4.9 (b49002a…b49011a sauf b49004a), et b32201a (attributs non statiques dans un nombre nommé), b37303a, b37312b (choix de partie variante), bc1002a (formels génériques là où une valeur statique est exigée).

## 5. Témoin : programme légal

`legal98.ada` (§ `temoins_lot98.md`) exerce les formes légales voisines : `goto` vers une suite englobante depuis une boucle et un bloc, même étiquette dans deux corps, `exit` d'une boucle nommée depuis un bloc, `return` sans expression, discriminants et bornes d'un formel `out`, attributs d'un formel `in out` d'accès, nombres nommés, choix statiques (constantes, `COULEUR'SUCC (ROUGE)`, `PETIT'(8)`, intervalles, sous-types). Il passe avec le T1 du lot 97 comme avec celui du lot 98.

## 6. Sources rendues conformes

Le contrôle de 6.2 a trouvé trois lectures illégales dans des sources que gnat acceptait (Ada 95 permet de lire un `out`) :
- `bin/text_io.adb`, `DIV_MOD` (conversion des réels) lisait son formel `R : out BIG` : mode `in out`. Sans cela, le corps de TEXT_IO était compilé avec erreurs et les génériques `FLOAT_IO`, `FIXED_IO` devenaient indisponibles (be3802a, be3902a en B_REFUS_OK lors d'un premier essai) ;
- `expander-declarations-types_decls.adb`, `STATIC_BOUND_VALUE` relisait son formel `OK` : variable locale `TROUVE` ;
- deux témoins, `d6fin1.ada` et `recdyn2d1.ada`, accumulaient dans un formel `S : out INTEGER` : mode `in out`, `S` initialisé.

## 7. Validation

Critère d'acceptation, avec T1 `T1_98h` (gnat) et T2 `T2_98h`, contre le lot 97 (`camp_97n`, `camp_97n_a`, point fixe 11 619 200).

| Contrôle | Résultat |
|---|---|
| Série C, T1 (`camp_98g`) | 1 614 / 1 614, 0 perdu |
| Série C, T2 (`camp_98ht2`) | 1 614 / 1 614, 0 perdu |
| Série A (`camp_98h_a`) | 92 / 99, 0 perdu |
| Série B (`camp_98f`, `--jobs 2`) | 845 + 13 justes, 0 plantage, 1 refus à tort (inchangé) ; `compare_b.py` : critère tenu |
| Témoins | 188 / 198 avec T1 et avec T2 (+ `legal98`) |
| Point fixe T2 = T3 | 11 690 240 octets |
| Deux compilateurs | `T_a` = T2t, `T_b` = T2t |
| fasmg `-p50` | 11 700 112 octets, 23 passes |

La campagne C de T1 a été faite avec un T1 antérieur aux deux retouches finales (§ 6, expanseur ; découpe d'une ligne de plus de 255 colonnes dans `ATT_WALK`), sans effet sur le code produit ; le point fixe, les deux compilateurs, la série A et la campagne T2 sont faits sur l'état livré.

**Mise au point.**
- Renommage d'un renommage d'un formel `out` d'abord limité à un niveau : b85007b/c restaient manqués → suivi complet.
- `ACC_REC2'CONSTRAINED` (formel `in` d'accès) admis : l'attribut déréférençait implicitement (§ 3).
- TEXT_IO compilé avec erreurs (§ 6).

## 8. Défaut révélé hors périmètre : renommage d'un formel tableau non contraint

```ada
PROCEDURE Q (T : IN OUT TAB) IS        -- TAB : ARRAY (INTEGER RANGE <>) OF INTEGER
     R : TAB RENAMES T;
BEGIN
     R (7) := 9;                        -- R'FIRST, R'LAST : valeurs quelconques
```

`EXPANDER.DECLARATIONS.CODE_RENAMES_OBJ_DECL` ne reprend l'information de bornes (`__u`) que pour une variable ou une constante ; pour un formel, il prend celle du type non contraint. Les bornes de `R` sont lues au hasard, et une écriture peut corrompre la pile : le premier témoin du lot levait `CONSTRAINT_ERROR` selon la disposition du code (y compris avec le T1 du lot 97). Le témoin a été simplifié ; la correction (lire le doublet du formel, comme `CODE_INDEXED` le fait pour un paramètre) relève de l'expanseur et est proposée pour le lot 99.

## 9. Restes

- b49004a : choix statique hors du sous-type de l'expression (`WHEN INT'LAST + 5`), valeur statique hors de son intervalle (`ENUM'PRED (OFF)`, `INT RANGE 3 .. 6`).
- `others` dans un agrégat hors d'un contexte contraint (b43202a/c, b43203a/b) : la résolution d'un objet reçoit le type de base, pas le sous-type déclaré ; demande de faire passer le sous-type contexte.
- b53009b.

## 10. Suite

Lignes `ERROR` encore manquées par section (298 B_MANQUE, 1 241 lignes) : 12.3.2 (types formels, 109 lignes, 12 tests), 3.4 (dérivés, 87), 3.8 (accès, 68), 8.3 (visibilité, 51), 4.3.2 (`others`, 44), 4.8 (allocateurs, 41), 12.1, 9.5. Proposition pour le lot 99 : correspondance des types formels (12.3.2), `others` hors contexte contraint (4.3.2), et la correction de l'expanseur du § 8.
