# Lot 95 : série B, examen, plan et réalisation

*5 décembre 2026. Examen de la série B après le lot 94 (`camp_94n`, `resultats_b.tsv`, `journaux_b/`) : les § 1 à 4 classent les défauts et proposent un ordre, validé. Les § 5 à 8 rendent compte de la réalisation.*

## 1. Ce que mesure la série B

Un test B est un programme illégal. Chaque ligne marquée `-- ERROR:` doit être rejetée, et aucune ligne `-- OK` ne doit l'être. Le harnais `b_campagne.py` (lot 94) compare les lignes que TLALOC signale aux marques. Une erreur signalée de L−3 à L+1 couvre la marque de la ligne L.

La série C dit si TLALOC compile juste un programme légal. La série B dit s'il refuse ce qui est interdit. Les deux sont nécessaires : un compilateur qui accepte un programme illégal produit du code dont le sens n'est défini nulle part.

**État au lot 94.**

| Verdict | Tests |
|---|---|
| Justes (B_PASSED, B_PASSED_PLUS) | 607 |
| Arrêt à la première erreur de syntaxe | 61 |
| Ligne légale rejetée | 1 |
| Construction illégale acceptée (B_MANQUE) | 445 |
| Plantage | 104 |

Les 445 B_MANQUE se répartissent ainsi :
- 79 tests où rien n'est signalé et où l'expanseur plante ensuite ;
- 82 tests où il ne manque qu'une ligne, 47 où il en manque deux ;
- 171 tests où il en manque cinq ou plus.

## 2. Où sont les manques

Lignes `ERROR` non signalées, par section du LRM. Le nom du test donne la section : `bc3…` correspond à 12.3.

| Section | Tests en manque / lancés | Lignes manquées | dont tasking (tests) |
|---|---|---|---|
| 7.4 types privés | 40 / 48 | 828 | 14 |
| 12.3 instanciation | 81 / 108 | 672 | 5 |
| 3.8 types d'accès | 16 / 25 | 221 | 1 |
| 6.7 surcharge des opérateurs | 8 / 12 | 220 | 0 |
| 9.5 entrées | 15 / 55 | 158 | 15 |
| 8.5 renommages | 11 / 31 | 157 | 3 |
| 4.3 agrégats | 8 / 49 | 138 | 4 |
| 3.4 types dérivés | 16 / 44 | 97 | 15 |
| 3.7 records | 15 / 38 | 93 | 2 |
| 5.9 `goto` | 8 / 8 | 90 | 4 |
| 12.1 déclarations génériques | 23 / 61 | 87 | 1 |
| 6.3, 6.4, 6.2 corps, appels, modes | 15 / 35 | 200 | 1 |
| 4.9 expressions statiques | 12 / 14 | 75 | 1 |
| toutes les autres sections (4.5, 4.8, 3.6, 10.1, 8.3, 7.3, 10.3…) | 177 / 690 | 561 | 59 |

Deux familles dominent, et chacune tient à un trou précis du frontal.

### 2.1 Concordance des actuels génériques (12.3.1 à 12.3.6)

`INSTANT.WALK_GENERIC_ACTUAL` résout l'actuel d'un type formel, mais ne le compare pas au formel. Le code le dit lui-même : `-- $$$$ NEED TO CHECK COMPATIBILITY` pour les types, `… FOR PRIVATE` pour les privés.

Exemple (bc3301a) : `PACKAGE Z1 IS NEW GP (FLOAT)` est accepté alors que le formel est `TYPE GFT IS (<>)`.

Règles à poser, par genre de formel :
- **12.3.2 privé** : un formel privé non limité n'admet pas d'actuel limité. Un formel sans discriminants n'admet pas d'actuel non contraint à discriminants. Un formel à discriminants exige des discriminants de même nombre, de même type et dans le même ordre (bc3202*, bc3204*, bc3205*).
- **12.3.3 scalaires** : `(<>)` exige un discret, `RANGE <>` un entier, `DIGITS <>` un flottant, `DELTA <>` un fixe (bc3301* à bc3304*).
- **12.3.4 tableau** : même nombre d'indices ; mêmes types d'indice ; même type composant ; même sous-type composant contraint ou non ; même nature, contrainte ou non (bc3401* à bc3405*).
- **12.3.5 accès** : même type désigné et même contrainte (bc3501*, bc3502*, bc3503*).
- **12.3.6 sous-programmes** : déjà traité par `WALK_HOMOGRAPH_UNIT`. Restent les modes et les défauts (bc3604a, bc3607a).

Le tout est un seul contrôle, posé à un seul endroit, avec un message par règle. Il s'applique après `WALK_TYPE_MARK` de l'actuel, sur les vues du formel et de l'actuel. L'effet attendu porte sur environ 75 tests et 600 lignes.

### 2.2 Restrictions des types privés (7.4.1, 7.4.2, 7.4.4)

- **7.4.1** : avant sa déclaration complète, un type privé, ou tout type qui en contient un, ne peut servir que dans une constante différée, une déclaration de type ou de sous-type, ou une spécification de sous-programme ou d'entrée. Il ne peut jamais figurer dans une définition de type dérivé ni dans une expression simple (b74103a…i : `TYPE N01 IS NEW P1`).
- **7.4.4** : un type privé non limité ne peut pas être complété par un type limité, ni par un type qui contient un composant limité (b74101b). Pour un type limité, il n'y a ni affectation, ni égalité prédéfinie, ni valeur initiale (b74201a, b74204a).
- **7.4.2** : hors du paquetage, seules les opérations déclarées du type privé sont disponibles : pas de sélection de composant, pas d'agrégat, pas de `'FIRST` (b74202c/d, b74203b, b74205a).

L'effet attendu porte sur environ 30 tests, dont 14 de tasking, et plusieurs centaines de lignes.

### 2.3 Autres familles, pour plus tard

| Famille | Exemples |
|---|---|
| 3.8 | accès : désignation incomplète, contraintes d'accès |
| 6.7 | `"="` redéfini hors d'un type limité, arité des opérateurs |
| 8.5 | renommages : genre de l'entité renommée, modes |
| 4.3 | agrégats : choix dupliqués ou manquants, `others` mal placé |
| 5.9 | `goto` vers une étiquette inexistante, ou entrant dans une structure. Rien n'est signalé, les 8 tests sont en manque |
| 4.9 | statique exigé : choix, bornes d'un type entier, `DIGITS` |
| 6.2 à 6.4 | modes, `return` dans une procédure, défauts |
| 9.x | tasking, environ 200 lignes ; à traiter avec le tasking |

## 3. Les plantages

104 tests plantent. Les sites ont été relevés par la pile gnat de T1 (`trace_b.sh`, nouveau script de session).

| Site | Tests | Cause probable |
|---|---|---|
| `NOD_WALK` ligne 1155 (corps de sous-programme) | 28 | identificateur déjà déclaré comme non-sous-programme : la définition en erreur n'a pas d'en-tête, et `D (XD_HEADER, …)` plante (b33102*) |
| analyse syntaxique (`idl.adb:406` dans `PAR_PHASE`) | 11 | construction rejetée par la grammaire, nœud incomplet (b85001f, b95006*, bd7203a…) |
| `DEF_UTIL.HEADER_IS_HOMOGRAPH` ligne 24 | 7 | homographe dont la définition antérieure n'est pas un sous-programme (b83004*, b95007a, b95094a) |
| `VIS_UTIL.COPY_NODE` (`idl_man.adb:293`) | 6 | sous-type d'un intervalle en erreur (b32202a, b34011a, b36101a…) |
| `EXP_TYPE.EVAL_SUBTYPE_INDICATION` | 3 | intervalle discret illégal |
| `SET_UTIL.STASH_TYPESET` | 3 | nom sans ensemble de types après erreur |
| `INSTANT`, `GEN_SUBS`, `REQ_UTIL`, `EXPRESO`, `UARITH`… | 25 | cas isolés, la plupart après une première erreur |
| expanseur (après des erreurs signalées dans un fichier précédent) | 21 | le programme illégal est passé à l'expanseur |

Principe : après une erreur, le frontal ne doit jamais planter. Chaque site reçoit une garde, qui teste une définition en erreur, un nœud vide ou un en-tête absent, et qui laisse passer en silence (l'erreur est déjà signalée). Il faut aussi vérifier qu'aucune unité contenant une erreur n'atteint l'expanseur.

## 4. Proposition pour le lot 95

1. **Plantages du frontal**, en commençant par les sites les plus fréquents (NOD_WALK, analyse syntaxique, homographes, `COPY_NODE`). C'est un travail de robustesse, sans règle nouvelle. Une partie de ces 104 tests passera ; les autres révéleront leurs vrais manques.
2. **Concordance des actuels génériques** (§ 2.1), le plus gros gain, en un seul contrôle.
3. **Restrictions des types privés** (§ 2.2), si le lot le permet ; sinon au lot 96.

**Garde-fou.** Une règle nouvelle ne doit pas rejeter un programme légal. Le critère d'acceptation s'étend :
- séries C et A : 0 PASSED perdu, sur T1 et T2 ;
- série B : aucun test ne quitte B_PASSED, et B_REFUS_OK ne croît pas ;
- témoins inchangés ;
- **autocompilation** : TLALOC est lui-même un grand programme légal, et un refus à tort le ferait tomber.

Le reste (§ 2.3) viendra en lots suivants, famille par famille, par nombre de lignes. La reprise après une erreur de syntaxe (61 tests) n'est pas proposée : elle demande de refondre l'analyseur, pour un gain limité à ces tests.

## 5. Décisions

- Ordre validé : plantages, puis génériques, puis privés.
- La campagne B entre dans le critère d'acceptation de **chaque** lot, sur T1 seulement. Le nouveau script `compare_b.py` compare deux `resultats_b.tsv` : aucun test ne quitte B_PASSED ou B_PASSED_PLUS, B_REFUS_OK ne croît pas, les plantages (et dépassements de délai) ne croissent pas. Avec `--jobs 2`, la campagne dure 2 à 3 minutes.

## 6. Réalisation

### 6.1 Bilan

| Verdict B | Lot 94 | Lot 95 |
|---|---|---|
| B_PASSED + B_PASSED_PLUS | 599 + 8 | **704 + 10** |
| B_MANQUE | 445 | 442 |
| B_REFUS_OK | 1 | 1 |
| COMPIL_PLANTE | 104 | **0** |

Transitions : 62 B_MANQUE et 45 plantages deviennent justes ; 59 plantages deviennent B_MANQUE (le compilateur ne plante plus, mais une erreur n'est pas encore détectée). Aucun test ne régresse.

Séries C et A, témoins, autocompilation : voir § 7.

### 6.2 Plantages du frontal (§ 3)

Toutes les gardes portent sur des chemins qui plantaient : un programme légal ne les atteint pas.

- **`IDL.A_ATTRIBUT (AN, T)`**, nouvelle fonction : le nœud `T` porte-t-il l'attribut `AN` ? Même table que `D` (`ATTR_RANK`). Elle sert de garde devant les `D()` qui plantaient.
- **Définitions en erreur** (`XD_HEADER` = `TREE_FALSE`) : corps de sous-programme (`NOD_WALK`, b33102*), homographes (`HEADER_IS_HOMOGRAPH`, `GET_PRIOR_HOMOGRAPH_DEF`), `GET_BASE_TYPE` d'une définition d'un autre genre (rend `TREE_VOID`).
- **Noms illégaux** : `STASH_TYPESET`, `FETCH_TYPESET`, `EVAL_SUBTYPE_INDICATION`, `GET_NAME_DEFN` signalent « … EXPECTED » au lieu de lever.
- **UARITH** : un entier mêlé à un réel vaut N/1 (`NUMER`, `DENOM`) ; une valeur qui n'est pas un nombre donne `TREE_VOID` (b35501a, bd3012a).
- **Erreurs signalées au lieu d'un plantage** :
  - `RANGE X'RANGE` comme définition de type entier (b35401b) ;
  - nom développé dans un `with` (LRM 10.1.1, ba1101c) ;
  - actuel d'un type formel qui n'est pas un type (b83030b, bc3005a) ;
  - préfixe d'attribut invalide (bd7201c) ;
  - `select` sans alternative (b97102i : l'action `G_LIST` empile une liste vide) ;
  - renommage d'exception d'autre chose qu'une exception (b85008c) ;
  - contrainte `DIGITS`/`DELTA` sur un incomplet (b38105a).
- **Instanciation circulaire** (LRM 12.3, bc3009a/c). `INSTANT` relève les arcs « le générique englobant E instancie X ». Une instanciation de X dans E est refusée si E est atteint depuis X (profondeur 20) : soi-même, 2 ou 3 niveaux, spécification ou corps. Si une erreur est déjà comptée, `SUBSTITUTE` ne copie plus un corps rencontré.
- **Type circulaire** (b33001a) : `IS_NONLIMITED_TYPE` borne sa récursion (profondeur 1000).
- **Harnais** : `b_campagne.py` reconnaît un plantage de l'expanseur à l'écriture d'un `.FINC` pendant la compilation. Le programme illégal a alors passé le frontal sans erreur : B_MANQUE, et non COMPIL_PLANTE.

### 6.3 Concordance des actuels génériques (§ 2.1)

`INSTANT.VERIFIER_ACTUEL_TYPE`, appelé par `WALK_GENERIC_ACTUAL` après `WALK_TYPE_MARK` (types et privés formels). Un formel déjà associé (indice, composant, désigné, discriminant d'un formel suivant) vaut son actuel, lu dans `NODE_HASH` par `SEARCH_NODE_HASH`, désormais exporté.

- **12.3.2** : formel privé non limité, actuel limité refusé. Formel à discriminants : actuel non contraint, même nombre de discriminants, mêmes types de base, dans l'ordre.
- **12.3.3** : `(<>)` discret, `RANGE <>` entier, `DIGITS <>` flottant, `DELTA <>` fixe.
- **12.3.4** : actuel tableau ; tous deux contraints ou tous deux non contraints (sauf vue privée de l'actuel, c74302b) ; même nombre d'indices ; mêmes types de base d'indice ; même type de base de composant, et composants composites tous deux contraints ou tous deux non contraints.
- **12.3.5** : actuel accès, même type de base désigné.

**Écarts mesurés pendant la mise au point.** Ces règles sont restées hors du contrôle :

- **Égalité des contraintes** (bornes d'indice, contraintes de composant ou du type désigné). C'est un contrôle à l'instanciation, qui lève CONSTRAINT_ERROR (cc3407a, cc3224a, cd5014x, cc3128a). La règle de compilation ne porte que sur les types de base.
- **Actuel non contraint d'un formel privé sans discriminants.** La règle de 12.3.2 ne joue que si le générique emploie le formel dans une variable, un composant ou un allocateur (cc1111a passe `STRING`, bc3205a « POTENTIALLY ILLEGAL »). Ce n'est pas contrôlé ; il faudrait parcourir le générique.

Gain : 54 tests (bc32*, bc33*, bc34*, bc35*, be3802a, be3902a).

### 6.4 Types privés avant leur déclaration complète (§ 2.2, LRM 7.4.1)

`REQ_UTIL.EST_EN_ATTENTE (T)` est vrai dans trois cas :
- un type privé dont la déclaration complète n'est pas encore faite ;
- un sous-type d'un tel type ;
- un tableau ou un article qui en a un sous-composant.

Un type est « en attente » si son nœud privé est la vue privée de son identificateur (`SM_TYPE_SPEC` de l'id) et que son `SM_TYPE_SPEC` est vide. Trois cas sont exclus :
- un dérivé d'un privé (source `TYPE_ID`, c34009a) ;
- un complet qui est lui-même un dérivé d'un privé (c74407b) ;
- un privé formel, qui n'est jamais complété (recherche dans `SM_GENERIC_PARAM_S`).

L’erreur « PRIVATE TYPE USED BEFORE ITS FULL DECLARATION » est posée en dix lieux :
- objet, constante ou variable, sauf un composant d'article (`EST_COMPOSANT` : la région est celle d'un type, c74305a) ;
- définition de type dérivé ;
- actuel générique ;
- renommage d'objet ;
- objet ou type formel générique ;
- qualification ;
- allocateur ;
- conversion ;
- préfixe d'attribut ;
- appartenance à une marque de type.

Gain : b74103a à i (9 tests, 616 lignes).

Non traité, pour un lot suivant :
- **7.4.4** : paramètre `out` d'un type limité (b74401*, l'expanseur plante ensuite) ; complétion d'un privé non limité par un limité (b74101b) ; `"="` sur un type non limité (b74204a) ;
- **7.4.2** : opérations du type complet hors du paquetage (b74202c/d, b74203b, b74205a).

### 6.5 Correction de l'expanseur trouvée par le témoin

`CODE_RECORD_DECL` (`INSERER_COMP_LIST`, `TRAITER_COMP_LIST`) lisait `SM_TYPE_SPEC` du composant privé. Pour un type dérivé d'un privé hors du paquetage, ce champ est vide : une instance de générique dont l'article a un composant de ce type plantait. C'était déjà le cas au lot 94. Le composant prend désormais la vue du parent (`FULL_TYPE_VIEW`), comme ailleurs dans l'expanseur.

## 7. Validation

Critère d'acceptation, avec T1 `T1_95q` (gnat) et T2 `T2_95q` :

| Contrôle | Résultat |
|---|---|
| Série C, T1 (`camp_95q`) | 1 614 / 1 614, 0 perdu |
| Série C, T2 (`camp_95qt2`) | 1 614 / 1 614, 0 perdu |
| Série A (`camp_95q_a`) | 92 / 99, 0 perdu |
| Série B (`camp_95q`, `--jobs 2`) | 704 + 10 justes, 0 plantage, 1 refus à tort (inchangé) ; `compare_b.py` : critère tenu |
| Témoins | 186 / 196 avec T1 et avec T2 (+ `legal95`) |
| Point fixe T2 = T3 | 11 447 984 octets |
| Deux compilateurs | `T_a` = T2t, `T_b` = T2t |
| fasmg `-p50` | 11 457 744 octets, 23 passes |

`T_a` = T2t : le T2 du lot 94 compile les sources du lot 95 comme T1. Aucune règle neuve ne porte sur le code produit.

**Mise au point.** Trois essais intermédiaires ont rejeté des programmes légaux ; chacun a été corrigé avant la livraison :
- égalité des contraintes dans la concordance des actuels : 17 tests C perdus (§ 6.3) ;
- traversée des composants d'article (`LIST` sur `DN_COMP_LIST`) : toute la campagne en erreur ;
- dérivés de privés et composants d'article dans `EST_EN_ATTENTE` : 23 tests C perdus, puis 2 (c74302b, c74407b).

## 8. Suite

Par lignes `ERROR` encore manquées :
- **7.4.4 et 7.4.2** (§ 6.4) ;
- **12.3.6** : modes et défauts des sous-programmes formels (bc3604a, bc3607a) ;
- **12.3.2, usage du formel** : actuel non contraint d'un formel privé employé dans une variable, un composant ou un allocateur (bc3205*) ;
- puis, dans l'ordre du § 2 : 3.8, 6.7, 8.5, 4.3, 5.9, 4.9.

Les 59 tests qui ne plantent plus mais manquent une erreur sont dans le décompte B_MANQUE (442).
