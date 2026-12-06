# Lot 101 : série B, sous-types non contraints, formels génériques, masquage, entrées, types privés ; défauts d'instance

*6 décembre 2026. Après le lot 100 (`camp_100i`) : 893 + 13 tests B justes, 251 B_MANQUE, 857 lignes `ERROR` manquées. Périmètre : le plan de `conception_lot100.md` § 8 (« on continue sur la suite ») : visibilité (8.3), formels génériques (12.1), entrées (9.5), 7.4, puis les deux défauts de l'expanseur laissés au lot 100.*

## 1. Bilan

| Verdict B (T1) | Lot 100 | Lot 101 |
|---|---|---|
| B_PASSED + B_PASSED_PLUS | 893 + 13 | **929 + 22** |
| B_MANQUE | 251 | 206 |
| B_ARRET_SYNTAXE | 61 | 61 |
| B_REFUS_OK | 0 | 0 |
| COMPIL_PLANTE, COMPIL_DELAI | 0 | 0 |
| Lignes `ERROR` manquées | 857 | **623** (−234) |

Transitions : 36 B_MANQUE deviennent B_PASSED, 9 deviennent B_PASSED_PLUS, aucune autre. `compare_b.py` : critère tenu. Les 45 tests gagnés :
b33102a–e, b36171a/b, b37203a, b48001a/b, b48002g, b61011a, b61012a, b74001a/b, b74105a, b83001a, b83003a, b83004b/c/d, b83008a, b83012a/b/c, b95068a, b95069a–e, b95094a, bc1104a/b, bc1201e–l, bc1206a, bc1207a, bc3001d.

Les 9 B_PASSED_PLUS gagnés signalent en plus une ligne non marquée, en cascade d'une erreur attendue : `DUPLICATE DEF` sur le corps d'un sous-programme dont la déclaration est déjà refusée (b33102a–e), `DEFINITION IS NOT UNIQUE` (b83003a), `NO TASK [TYPE] DECLARATION` sur un corps de tâche dont la déclaration est refusée (b83004b/c/d).

## 2. Sous-types non contraints (LRM 3.2.1, 3.6.1, 3.7.2, 4.8)

`REQ_UTIL.EXIGER_CONTRAINT (T, SITE)` : un tableau non contraint, ou un type à discriminants **sans** valeurs par défaut, sans contrainte, est refusé (`UNCONSTRAINED SUBTYPE NOT ALLOWED HERE`) pour :
- une variable (`NOD_WALK`, `DN_VARIABLE_DECL`), **même initialisée** : l'Ada 83 n'admet un sous-type non contraint que pour une constante, la permission avec valeur initiale vient de l'Ada 95 ;
- un composant de tableau (`DEF_WALK.EVAL_TYPE_DEF`, définitions de tableau contraint et non contraint) ou d'article (`DN_VARIABLE_DECL`, qui sert aussi aux composants) ;
- un allocateur sans valeur initiale (`EXPRESO`).

Un type à discriminants par défaut reste permis (objet non contraint, mutable). Le test s'appuie sur `NON_CONTRAINT` du lot 99, qui couvre aussi les formels privés à discriminants (bc1207a).

## 3. Formels génériques (LRM 12.1)

`NOD_WALK.VERIFIER_FORMEL`, appelé après `FINISH_PARAM_DECL` pour chaque déclaration de la partie formelle (avant, `SM_OBJ_TYPE` n'était pas posé, d'où bc1104a/b manqués au premier essai) :
- une partie discriminante n'est permise que pour un type formel privé, et sans valeurs par défaut ;
- un formel tableau a un sous-type composant sans contrainte, et un formel tableau contraint a des index qui sont des marques de type (`(1 .. 2)`, `(I RANGE 1 .. 2)`, `T'RANGE` refusés : `INDEX OF A FORMAL ARRAY TYPE MUST BE A TYPE MARK`) ;
- un objet formel `IN` n'est pas d'un type limité.

bc1201e–l, bc1104a/b, bc1206a, bc1207a passent. bc1201a reste manqué : son erreur de syntaxe (ligne 13) arrête l'analyse.

## 4. Visibilité (LRM 8.3)

**Masquage dans une spécification (8.3(16)).** Dans la spécification d'un sous-programme, d'une entrée, d'une instanciation de sous-programme et dans la partie formelle d'un `ACCEPT`, toute déclaration de même désignateur est cachée, directement et par sélection. `VIS_UTIL.DESIGNATEUR_MASQUE` porte le symbole pendant `WALK_HEADER` (`WALK_HEADER_MASQUE`), `WALK_UNIT_DESC` d'une instanciation et `FINISH_PARAM_S` d'un `ACCEPT`. `VIS_UTIL.EST_MASQUE (ID)` signale l'identificateur employé (`DECLARATION HIDDEN WITHIN THE SPECIFICATION OF ITS HOMONYM`) :
- dans `FIND_DIRECT_VISIBILITY` et `FIND_SELECTED_VISIBILITY` (ensemble vide rendu) ;
- pour le nom d'une association nommée : paramètre d'appel (`RED_SUBP`, deux endroits), actuel générique (`INSTANT`), choix d'agrégat d'article (`AGGRESO`).

Seuls les identificateurs sont visés : un symbole d'opérateur (`"+"`, littéral chaîne) n'est pas concerné. Le premier essai, placé dans `FIND_VISIBILITY`, laissait passer un littéral chaîne jusqu'à `STASH_DEFSET` (plantage b83012e) ; `CHECK_UNIQUE_DEF` placé avant `EVAL_TYPE_DEF` dans un `SUBTYPE` faisait planter b83011a. Les deux sont corrigés.

**Homographes.** Une déclaration de sous-type est soumise à `CHECK_UNIQUE_DEF` (b83001a, b83003a, b83008a).

**Résultat de fonction en erreur.** Si la marque du résultat est refusée (`RETURN_TYPE` vide), `H.RETURN_TYPE` prend `TREE_FALSE` et `RETURN e` ne demande plus que l'unicité du type de `e` : plus de `EXP NOT OF REQUIRED TYPE` en cascade.

b83012a/b/c, b83004b/c/d, b95069a–e passent.

## 5. Parties formelles et entrées (LRM 6.1, 3.7.1, 9.5)

**Formel dans une valeur par défaut.** Le nom d'un formel ne peut apparaître dans une expression par défaut de sa propre partie formelle (paramètres d'un sous-programme ou d'une entrée, discriminants) : `FORMAL NAME NOT ALLOWED IN A DEFAULT EXPRESSION OF ITS OWN FORMAL PART`. `FINISH_PARAM_S` pose `VIS_UTIL.PARTIE_FORMELLE` ; `VIS_UTIL.CONTROLER_FORMEL` est appelé quand `FIND_DIRECT_VISIBILITY` retient une définition unique non surchargeable. La sélection (`T_VAR.T`), le choix d'agrégat (`(T => 3)`) et l'association nommée (`FUN (T => 3)`) ne passent pas par là et restent permis (b95068a, ligne E6).

**Familles d'entrées.** Une famille ne partage son nom avec aucune autre entrée de la même tâche (`ENTRY FAMILY CANNOT BE OVERLOADED`, `NOD_WALK.HOMONYME_FAMILLE`). Avant, seule la première redéclaration était vue : les suivantes trouvaient une définition déjà marquée en erreur (b95094a).

b95032a reste manqué : son erreur de syntaxe (`T1'ET1`, ligne 51) arrête l'analyse, alors que les quatre `NO PREFIX` sont bien signalés sur une copie tronquée.

## 6. Types privés (LRM 7.4, 7.4.1)

- Une déclaration de type privé n'est permise que dans la partie visible d'un paquetage (`PRIVATE TYPE DECLARATION ALLOWED ONLY IN THE VISIBLE PART OF A PACKAGE`) : la pile `PARTIES_VISIBLES` du lot 100 désigne le paquetage dont on parcourt la partie visible ; un type formel privé (indicateur `DANS_FORMELS_GENERIQUES` posé par la boucle de la partie formelle) est exclu.
- Tout type privé de la partie visible doit être complété dans la partie privée (`NOD_WALK.VERIFIER_PRIVES`, appelé à la fin de `DN_PACKAGE_SPEC`) : `PRIVATE TYPE … NOT COMPLETED IN THE PRIVATE PART`. Faute de position pour le `END` du paquetage, l'erreur est placée sur la dernière déclaration de la spécification, ce que le harnais accepte (fenêtre de trois lignes). Pas d'erreur en cascade si une déclaration homonyme de la région est déjà en erreur (b38101d, B_PASSED_PLUS au premier essai).
- Le type complet d'un type privé sans discriminants est contraint (`FULL TYPE OF A PRIVATE TYPE WITHOUT DISCRIMINANTS MUST BE CONSTRAINED`) : ni tableau non contraint, ni dérivé d'un sous-type indéfini (tableau non contraint, ou type à discriminants non contraint, **avec ou sans** valeurs par défaut : `SOUS_TYPE_INDEFINI`).

b74001a/b, b74105a passent. Pour b74001a/b, le harnais est retouché (§ 8).

## 7. Défauts de l'expanseur (relevés au lot 100)

- **`PT'CONSTRAINED`, `PT` formel privé instancié par un article à discriminant par défaut** : TRUE au lieu de FALSE (LRM 7.4.2). `CODE_CONSTRAINED` traitait le préfixe type comme une constante. Un préfixe qui désigne un type rend maintenant FALSE dès que le type (l'actuel, pour un formel) a des discriminants et n'est pas contraint. Essai `gcst`.
- **`RETURN A (1)`, `A` d'un formel tableau contraint à composant formel, dans une instance** : `CD_LEVEL` absent dans `CODE_INDEXED`. `GEN_SUBS.FORMELS_TYPES_A_L_ACTUEL` associait le type de base du formel à l'actuel, mais pas son sous-type contraint (`DN_CONSTRAINED_ARRAY`), resté celui du générique, jamais élaboré. Le sous-type contraint du formel désigne maintenant aussi le sous-type actuel. Essai `genq`, corrigé : le `genq` du lot 100 était lui-même illégal (`TYPE FT IS ARRAY (1 .. 2) OF E`, § 3), il emploie `ARRAY (I2)`.

**Défaut révélé, non corrigé.** Un type privé complété dans la partie privée par un dérivé d'un sous-type article contraint (`TYPE P1 IS NEW CREC`, `CREC IS DREC (2)`) fait planter l'expanseur (`CODE_CONSTRAINED_RECORD_DECL`, `CD_LEVEL` du `DN_RECORD` de base). Hors partie privée, la même déclaration passe (essai `dcr`). Le témoin emploie `NEW TAB3`.

## 8. Sources de TLALOC, témoins et harnais

**Sources de TLALOC.** La règle 7.4.1 refuse `type DEFINTERP_TYPE is new TREE;` (partie privée de `IDL.SEM_PHASE`) : `TREE` a un discriminant par défaut, le type complet n'est donc pas contraint. GNAT en mode `-gnat83` l'acceptait (l'Ada 95 l'a permis). `DEFINTERP_TYPE` et `TYPEINTERP_TYPE` deviennent des articles `record T : TREE; end record;` ; les conversions de `SET_UTIL` (seules concernées, GNAT l'a vérifié) s'écrivent `X.T` et `DEFINTERP_TYPE'(T => …)`. Le T2 du lot 100 compile ces sources (`T_a` = T2t).

**Témoins.** Cinq témoins existants étaient illégaux en Ada 83 et sont corrigés (`temoins_lot101.md`) : `aggchk1`, `attr62`, `recdyn2` (variable d'un sous-type non contraint initialisée : constante), `bornes1` (`S : STRING := "ABC"` variable : `STRING (1 .. 3)`), `legal99` (formel tableau `ARRAY (1 .. 2)` : `ARRAY (I2)`).

**Harnais B** (`b_campagne.py`, hors dépôt, copie dans le projet). Une ligne de pur commentaire contenant `OPTIONAL` (« `--   ERROR MESSAGE OPTIONAL` », suite du commentaire de la ligne précédente) n'est plus une marque `ERROR` exigée. Trois fichiers ACVC en ont : b74001a/b, qui passent ainsi.

## 9. Validation

Critère d'acceptation, avec T1 `T1_101l` (gnat) et T2 `T2_101l`, contre le lot 100 (`camp_100i`, `camp_100it2`, `camp_100i_a`, `resultats_b_lot100.tsv`, point fixe 11 786 776).

| Contrôle | Résultat |
|---|---|
| Série C, T1 (`camp_101l`) | 1 614 / 1 614, 0 perdu |
| Série C, T2 (`camp_101lt2`) | 1 614 / 1 614, 0 perdu |
| Série A (`camp_101l_a`) | 92 / 99, 0 perdu |
| Série B (`camp_101m`, `--jobs 2`) | 929 + 22 justes, 0 plantage, 0 refus à tort ; `compare_b.py` : critère tenu |
| Témoins | 191 / 201 avec T1, 191 / 201 avec T2 (+ `legal101`) |
| Point fixe T2 = T3 | 11 835 672 octets (+48 896, code ajouté) |
| Deux compilateurs | `T_a` = T2t, `T_b` = T2t |
| fasmg `-p50` | 11 845 368 octets, 23 passes |

## 10. Suite

Lignes `ERROR` encore manquées : 206 B_MANQUE, 623 lignes. Par section :
- 3.8 (55 lignes, 4 tests : b38003a/b, b38009a/b) et d'autres, bloqués par l'arrêt à la première erreur de syntaxe : la reprise après erreur de syntaxe est maintenant le plus gros gisement (b95032a, bc1201a aussi) ;
- 7.3 (29 lignes, 8 tests), 7.4.2 / 7.4.3 (34, 11) ;
- 3.7.1 (29, 2), 3.7.3 (20, 5) ;
- chapitre 10 (10.1, 10.2, 10.3 : 67 lignes, 18 tests) ;
- 9.1, 9.7 (tâches) ; chapitre 13 (représentation).

Défaut de l'expanseur à reprendre : privé complété par un dérivé d'article contraint (§ 7).
