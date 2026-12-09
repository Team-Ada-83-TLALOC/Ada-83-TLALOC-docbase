# Tasking, lot E5 — ouverture du chapitre 9 dans le harnais ACVC

*8 décembre 2026. Suite de `conception_tasking_e4.md` ; plan des lots dans `conception_tasking_expanseur.md`.*

## 1. Objet et résultat

Le harnais donnait le verdict `TASKING` aux 284 tests C et aux 23 tests A du chapitre 9, sans les lancer. Le lot
les ouvre, puis corrige les défauts « au fil des verdicts ».

| | Avant (E4, tests lancés à la main) | Après |
|---|---|---|
| Tests C du tasking | 194 / 284 | 281 / 284 |
| Tests A du tasking | — | 23 / 23 |

Restent en échec, tous trois pour une cause étrangère au tasking :

| Test | Cause | Famille déjà connue |
|---|---|---|
| `c95084a` | conversion de type en paramètre effectif `in out` | `c64103a`, `c64103b` |
| `cb1010a` | `STORAGE_ERROR` sur débordement de la pile d'une tâche : non détecté | `cb1010b`, `c`, `d` |
| `cc1207b` | `type NEW_R is new R`, `R` formel privé à discriminants : `_NEW_R.size` manque | génériques |

## 2. Le harnais (`acvc_campagne/campagne_acvc.py`)

- `inventaire (…, tasking = 'oui')` : un test reconnu par `RE_TASKING` porte `t['tasking'] = True` ; il ne reçoit
  le statut `TASKING` (non lancé) que sous `--tasking non`.
- `--tasking {oui, non, seuls}`, défaut `oui`. `seuls` ne lance que le chapitre 9 ; `non` redonne le
  comportement d'avant E5.
- `--delai-exec-tasking`, défaut 400 s, appliqué par `lance_un` aux tests du tasking. Seize tests demandent de
  60 à 240 s de temps réel (longs `delay`) ; les autres finissent en quelques secondes. Le noyau attend une
  échéance en boucle active : un test lent occupe un cœur entier.

Les 284 tests du tasking cumulent environ 41 minutes d'exécution (2 438 s), dont l'essentiel pour les seize lents.

## 3. Le noyau (`bin/tasking.adb`)

- `REVEILLER_ECHEANCES` : `RETIRER_HORLOGE (T)` après `RECHAUFFER`. Une tâche en tête de la chaîne de l'horloge
  qui n'était pas « froide » y restait, et la boucle ne finissait pas.
- `ACTIVER` : deux passes. La première cherche dans la liste un patron dont `CORPS = 0` (corps non encore
  élaboré). S'il y en a un, **aucune** tâche de la liste n'est activée, toutes sont terminées, et
  `PROGRAM_ERROR` est levée (test `c39008c`). Avant, les tâches précédant la fautive dans
  la liste étaient déjà parties.

## 4. L'expanseur

### 4.1 Le moment de l'activation (LRM 9.3)

- `CODE_BLOCK_BODY` appelle `TACHES.ACTIVER_REGION` **après** l'empilement du contexte de traite-exceptions du
  bloc, juste avant `CODE_STM_S` : `TASKING_ERROR` levée par l'activation est traitée par le bloc lui-même
  (9.3(3)). Le témoin `vtaches1` attendait l'inverse ; il est récrit.
- `ACTIVER_REGION` émet d'abord `FIN_D_ACTIVATION`, puis les paquetages sans corps différés, puis `ACTIVER`.
- `FIN_DE_SPEC` : un paquetage dont la spécification déclare des tâches et qui n'a pas de corps est activé à la
  fin de la partie déclarative englobante quand les corps de ses tâches y sont (`CORPS_DANS_LA_REGION`,
  `DIFFERE_REGION`, `DIFFERE_PAQUET`), et non plus à la fin de sa spécification, où les corps ne sont pas
  encore élaborés (9.3(2)).
- `ASSURER_LA_LISTE`, détachée de `CELLULE_DE_LISTE`, est appelée par `DECLARER_UN_OBJET` quand le type de
  l'objet contient des tâches : la liste existe avant la boucle d'initialisation d'un tableau.

### 4.2 Le nom d'une unité tâche dans son propre corps

Dans le corps de `T`, le nom `T` désigne la tâche qui exécute (LRM 9.1).

- Frontal, `GET_DEF_EXP_TYPE` : `CLASS_TYPE_NAME` au lieu de `CLASS_TYPE_SPEC`, pour qu'un nom de type vu comme
  une expression ait un type.
- `OUVRIR_REGION` déclare `VAR moi__` dans le corps de tâche et y range `MOI`.
- `CODE_NOM_D_UNITE (DEFN)` : `LQ <niveau>, <chemin><région>.moi__`. Appelée par `CODE_USED_NAME_ID`,
  `CODE_USED_OBJECT_ID` (`when CLASS_TYPE_NAME`), et pour un paramètre effectif.
- `EMPILER_TACHE_DU_NOM` : préfixe d'un appel `T.E` ou d'un attribut `T'CALLABLE` écrit dans le corps.

### 4.3 Types tâches dérivés

`type D is new T;` : `SPEC_PROPRE`, `RACINE` (qui suit `SM_DERIVED`), `SPEC_DE = RACINE (SPEC_PROPRE)`.
`CODE_TYPE_DERIVE` (appelée par `CODE_TYPE_DECL` quand `TYPE_SPEC.TY = DN_TASK_SPEC`) émet un descripteur de type
qui renvoie au patron de la racine. Conversion vers un type tâche : identité. Appartenance (`in`) : l'opérande
est évalué, puis la constante est rendue.

### 4.4 Renommage d'une entrée en procédure

`procedure P renames T.E;` ou `… renames T.F (I);` : la tâche et le numéro de l'entrée sont évalués **une fois**,
à l'élaboration du renommage (LRM 8.5), dans deux cellules `ren__<label>_tsk` et `ren__<label>_num`.
`CODE_CALL_STM` reconnaît l'appel d'une procédure dont l'origine est une entrée et appelle
`EMPILER_TACHE_RENOMMEE` ; `APPELER_ENTREE` lit le numéro dans la cellule. `SUBPROGRAM_ORIGIN` ôte le `DN_INDEXED`.

### 4.5 Familles

- L'indice d'une famille est calculé **avant** les paramètres de l'appel, dans une cellule `nmr__<n>`
  (`EMPILER_TACHE_APPELEE`, `NUMERO_D_APPEL`).
- Bornes de la famille contrôlées par `DECLARATIONS.CONTROLER_INTERVALLE_DISCRET`.

### 4.6 Accept emboîtés, blocs dans un accept

- `BASE_ACCEPTS` remplace la remise à zéro de `NB_ACCEPTS` : un corps de tâche emboîté dans un autre ne
  renumérote plus les `ACCEPT__<n>` du corps englobant.
- Un bloc déclaré dans un accept voit ses objets rangés sous `ACCEPT__<n>.` : `DEBUT_DE_BLOC` / `FIN_DE_BLOC`
  (appelées par `CODE_BLOCK`) notent le préfixe par `CODI.NOTER_BLOC_D_ACCEPT`, et `REGIONS_PATH` l'insère pour
  un `DN_BLOCK_LOOP_ID`. La table est dans `UTILS` (`TACHES` n'y est pas visible).
- Frontal, `CONTROLER_GOTO` : `BASE` au lieu de la remise à zéro de `PROFONDEUR` ; un `goto` placé après un
  accept était refusé à tort.

### 4.7 Divers tasking

- `pragma PRIORITY` : `PRIORITE_STATIQUE` ; un argument non statique ou hors de 0 .. 10 fait ignorer le pragma.
- `T'SIZE` (64) et `T'ADDRESS` (adresse du patron) pour un type ou un objet tâche ; `T'BASE`.
- Allocateurs : tâches créées pour `new T (1 .. N)` et dans la branche du sous-type anonyme (lot 82), sous la
  garde `TACHES.CONTIENT_DES_TACHES`.
- Corps de tâche séparé dans un générique : `GEN_SUBS` greffe aussi les `DN_TASK_BODY` ; `LIB_PHASE`
  (`CHARGER_SOUS_UNITES`) charge aussi les souches de corps de tâche.

## 5. Défauts étrangers au tasking, découverts par les tests du chapitre 9

Témoin `divers_e5.ada`.

| Défaut | Correction |
|---|---|
| `X := (others => …)`, `X` paramètre ou composant de type tableau non contraint : bornes de l'agrégat inconnues | `CODE_ASSIGN` : `A_OTHERS`, `PREPARER_BORNES` (namespace `__BOA<n>`, bornes copiées de l'objet), `CODE_AGGREGATE_INFO (…, PATRON => FALSE)` ; frontal `STM_WALK` |
| tranche lue par l'agrégat qu'on lui affecte | temporaire sur la co-pile, puis `BLKMOV` |
| renommage d'un tableau désigné par un nom composé (`A.B`, `P.all`) | `CODE_RENAMES_OBJ_DECL` : doublet par `CODE_ARRAY_OPERAND` |
| marque de type d'un renommage évaluée deux fois | `NOD_WALK` : `MARQUE` |
| `A'FIRST`, `'LAST`, `'LENGTH`, préfixe accès nul | `CONTROLE_ACCES_NUL` ; `'SIZE` de préfixe `.all` |
| `new <énumération>` | taille statique |
| `goto L` avec `L` nom composé ; paramètre de boucle nommé `L.I` | `CODE_GOTO`, `RECURSE_SELECTED`, `CODE_OBJECT_ADDRESS` |
| `T'BASE` dans un générique | `GEN_SUBS` : garde `A_ATTRIBUT (SM_BASE_TYPE, …)` |

`PREPARER_BORNES` n'est appliquée qu'à un agrégat qui contient `others` (à tout niveau) : appliquée à tous, elle
faisait perdre `c64105e`, `f` et `c95086e`, `f` (première recette).

## 6. Témoins

- `vtaches1.ada` récrit (§ 4.1) : trace attendue « T ».
- `vtaches5.ada`, nouveau, huit sections : nom de l'unité dans son corps ; types dérivés et privés, conversion,
  appartenance, `'SIZE`, `'ADDRESS` ; entrée d'une tâche englobante appelée sans préfixe ; tableau de tâches,
  tâche qui s'avorte dans un rendez-vous ; activation (`TASKING_ERROR` traitée par le bloc, paquetage sans
  corps) ; bloc dans un accept ; familles et `PRIORITY` non statique ; entrées renommées, tableau de tâches
  alloué.
- `divers_e5.ada`, nouveau : § 5.

## 7. Recette

Recette complète sur les sources finales (`recette.sh`, rendue reprenable : les environnements de session
redémarrent).

| Contrôle | Résultat |
|---|---|
| Point fixe T2 = T3 | 13 124 224 octets (E4 : 12 959 320) |
| Mêmes sources, deux compilateurs | T_b = T2t ; T_a ≠ T2t, 456 octets de moins (ci-dessous) |
| C, T1 | 2 167 PASSED = 1 886 + 281 ; 0 perdu ; aucun autre verdict ne change |
| C, T2 | identique à T1, test par test |
| A | 139 PASSED = 116 + 23 |
| B | 1 155 + 28, critère de `compare_b.py` tenu, aucune transition |
| Témoins, T1 et T2 | 212 / 222 (les dix mêmes échecs, antérieurs au tasking) |
| `./T2.exe < make_TLALOC` | redonne T2t |

**T_a ≠ T2t.** T_a est TLALOC E5 compilé par le T2 de E4. L'écart vient d'une correction qui change le code
émis pour une construction présente dans TLALOC : deux renommages de tableaux désignés par des noms
sélectionnés, dans `IDL.BDY` (`N_SPEC`, `A_SPEC`), sont maintenant codés par un doublet (§ 5). Le compilateur E4
les code à l'ancienne manière, celui de E5 à la nouvelle ; les deux exécutables se comportent de même, et
T_b = T2t l'atteste.

## 8. Reste à faire

- Les trois échecs du § 1, avec leurs familles.
- Refus inchangés : allocateurs de tâches emboîtés dans une même expression ; entrées d'interruption.
- L'attente active du noyau sur une échéance (§ 2).

