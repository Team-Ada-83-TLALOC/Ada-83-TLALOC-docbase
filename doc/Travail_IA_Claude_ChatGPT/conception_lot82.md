# Lot 82 : patrons des sous-types anonymes (note de conception et de réalisation)

*3 décembre 2026. Prochaine grappe de plantages, selon `conception_lot81.md` § 5. Les §§ 1 à 5 sont la proposition, validée par l'utilisateur le 3 décembre (« Faisons comme tu le proposes »). Les §§ 6 à 8 décrivent la réalisation et les mesures.*

## 1. Le problème

L'expanseur lit les bornes et la taille d'un sous-type tableau dans son **patron** : le namespace `_T` avec `SIZ__`, `_FST_k`, `_LST_k`, `_COMP_SIZ`, `use__info`. Le nom du patron se déduit du nœud par `TYPE_INFO_STR`, à partir de `XD_SOURCE_NAME` :

- un type ou sous-type nommé `T` donne `_T` ;
- un sous-type anonyme d'**objet** (`X : T (1 .. N)`) donne `_X__type`, car le frontal fait de `X` son `XD_SOURCE_NAME`.

Pour les autres sous-types anonymes, `XD_SOURCE_NAME` est le nom du **type de base** (piège n 99). Aucun patron n'est élaboré pour eux, et `CD_LEVEL` n'est jamais posé :

| Forme | Porteur | Effet avant le lot | Tests |
|---|---|---|---|
| `TYPE ACC1 IS ACCESS ARR1 (1 .. 10)` | type d'accès | `CODE_ACCESS_DECL` le traite comme « en avant » : `DESIG__u` pointe le patron **non contraint** `_ARR1` ; l'indexation par l'accès plante | c41104a, c38201a |
| `NEW ARR1 (1 .. 10)`, `NEW UA (IDENT_INT (3) .. 5)` | allocateur | `CODE_SUBTYPE_ALLOCATOR` lit `CD_LEVEL` du sous-type : plante | c38201a, c48009h |
| `ARRAY (1 .. 2) OF STRING (IDENT_INT (3) .. 5)` | type tableau | `_COMP_SIZ = 0`, l'objet n'a aucune place ; `E1 (1)'FIRST` vaut 1 ; TROU « composant de sous-type anonyme » | c43214f, c32001b |
| `ACCESS REC_NAME (C3)`, composant `ARR_NAME (1 .. DISC)` | type d'accès, record | sous-type d'accès contraint jamais compilé | c38002a/b |

Six plantages, un échec, et sans doute des résultats faux silencieux : toute indexation par un accès dont le désigné est un sous-type anonyme lit les bornes du type de base.

## 2. Le principe proposé

**Un sous-type anonyme a un patron, élaboré une fois au point où la LRM l'élabore, et nommé d'après son porteur.** C'est le modèle existant des objets (`_X__type`), étendu aux autres porteurs.

| Porteur | Élaboration (LRM) | Patron | `XD_SOURCE_NAME` du nœud anonyme |
|---|---|---|---|
| objet `X : T (c)` | déclaration de `X` (3.3.1) | `_X__type` (existe) | `X` (existe) |
| type d'accès `A IS ACCESS T (c)` | déclaration de `A` (3.8) | `_A__desig`, dans l'espace de `A` | `A` (nouveau) |
| type tableau `T IS ARRAY (…) OF S (c)` | déclaration de `T` (3.6) | `_T__comp` | `T` (nouveau) |
| allocateur `NEW T (c)` | évaluation de l'allocateur (4.8) | patron local à l'allocateur | inchangé ; nom calculé au seul site |

**Nommage.** Pour qu'un lecteur trouve le patron à partir du seul nœud, comme aujourd'hui, le **frontal** pose `XD_SOURCE_NAME` = porteur sur le nœud **neuf** de la contrainte. C'est la leçon du lot 70 : ne jamais renommer un nœud partagé. `TYPE_INFO_STR` distingue ensuite le rôle d'après le porteur :

- porteur objet : `__type` (existe) ;
- porteur type d'accès dont `SM_DESIG_TYPE` est ce nœud : `__desig` ;
- porteur type tableau dont `SM_COMP_TYPE` est ce nœud : `__comp`.

Les lecteurs n'ont rien à apprendre ; seule la règle de nommage, unique (piège n 99), s'étend.

**Élaboration.**

- La déclaration du type d'accès élabore `_A__desig`, pose `CD_LEVEL`, et fait pointer `DESIG__u` dessus. On le fait déjà pour `ACCESS R (e)` (`ELABORER_DISCRIMINANTS`).
- La déclaration d'un type tableau élabore `_T__comp` **avant** de calculer `_COMP_SIZ`, qui en lit `SIZ__`.
- `CODE_SUBTYPE_ALLOCATOR` élabore un patron local, nommé d'après la position de l'allocateur, s'il n'a pas de `CD_LEVEL`. Il en lit la taille et les bornes, une seule fois.

## 3. Variantes écartées

- **Réévaluer les bornes à chaque emploi**, par `CODE_DISCRETE_RANGE_BOUND` sur la contrainte. C'est contraire au lot 6 (« contraintes élaborées une fois ») : `IDENT_INT (3)` serait appelé à chaque indexation, et les tests c32001* comptent les évaluations.
- **Table de correspondance nœud → patron dans l'expanseur.** Elle serait perdue d'une unité à l'autre : un client d'un paquetage doit trouver `_A__desig` d'un type d'accès de la spécification. `XD_SOURCE_NAME`, lui, est écrit dans la bibliothèque.
- **Nommer dans l'expanseur seulement** : `D( XD_SOURCE_NAME, … )` au moment de l'élaboration. Possible, et sans toucher au frontal, mais la règle de nommage serait alors dispersée entre deux phases. Le frontal sait déjà nommer le sous-type anonyme d'un objet ; il a les porteurs sous la main.

## 4. Risques et mesure

- **Lectures de `XD_SOURCE_NAME`.** Il y en a 209 dans l'expanseur, dont certaines supposent le nom du type de base (`REGIONS_PATH`, messages). Pour les nœuds visés, ce nom ne servait qu'à trouver un patron faux ou absent. Les sites qui veulent la base passent par `SM_BASE_TYPE`.
- **Sous-type d'accès contraint** (c38002a/b). Même règle.
- **Génériques.** Une copie de corps duplique les nœuds, et donc le nommage : rien à faire.
- **Mesure.** Campagne complète T1 et T2, 0 perdu. Un témoin couvre les porteurs, avec des bornes dynamiques comptées.

## 5. Questions de la validation

1. Nommer le porteur dans le **frontal**, comme pour les objets : **oui**.
2. Suffixes `__desig` et `__comp`, à côté de `__type` : **oui**.
3. Patron **local** pour l'allocateur : **oui**.

## 6. Réalisation

### 6.1 Frontal (`idl-sem_phase-def_walk.adb`, `GET_SUBSTRUCT`)

Trois sites, après `RESOLVE_SUBTYPE_INDICATION` : composant d'un tableau contraint, composant d'un tableau non contraint, type désigné d'un accès. Le frontal pose `XD_SOURCE_NAME` = l'identificateur du type déclaré, à quatre conditions :

- le sous-type obtenu est un `DN_CONSTRAINED_ARRAY` ;
- le porteur est un `DN_TYPE_ID` ;
- l'indication est une `DN_SUBTYPE_INDICATION` ;
- elle a une contrainte écrite (`AS_CONSTRAINT` non vide) : le nœud est donc **neuf**, propre à cette indication.

Seuls les tableaux sont visés. Un record ou un accès contraint anonyme garde son nommage (§ 8).

### 6.2 Nommage (`expander-utils.adb`)

- **`CODI.SUFFIXE_PORTEUR( T )`**, fonction nouvelle. Elle rend `"__desig"`, `"__comp"` ou `""`. Le nœud doit être un `DN_CONSTRAINED_ARRAY` dont `XD_SOURCE_NAME` est un `DN_TYPE_ID` qui ne le déclare pas lui-même (`SM_TYPE_SPEC /= T`). Le rôle se lit sur la vue complète du porteur (`FULL_TYPE_VIEW`) :
  - accès, ou accès contraint, dont `SM_DESIG_TYPE` est `T` : `__desig` ;
  - tableau dont la base a `SM_COMP_TYPE` = `T` : `__comp`.
- **`TYPE_INFO_STR`** : une branche après celle des objets, `NAME_STR & PORTEUR`. C'est la règle unique : tous les lecteurs l'appellent.

### 6.3 Élaboration

- **`DECLARATIONS.ELABORER_PATRON( NOM, T )`**, procédure nouvelle : ouvre le namespace `NOM` et appelle `PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC`.
- **Type d'accès** (`type A is access ARR (c)`). Le frontal en fait un `DN_CONSTRAINED_ACCESS`, traité par `CODE_TYPE_DECL`, et non par `CODE_ACCESS_DECL` comme le disait la proposition. Avant le namespace `_A`, `ELABORER_PATRON( _A__desig )`. `DESIG__u` reçoit `LA use__info` de ce patron, au lieu de `LI 0`.
- **Type tableau** (`CODE_CONSTRAINED_ARRAY_DECL`, `CODE_UNCONSTRAINED_ARRAY_DECL`). Si le composant est `__comp`, son patron est élaboré avant celui du tableau.
- **`PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC`.** Un composant tableau contraint de taille dynamique (`ELEMENT_SIZ = 0`, `CD_LEVEL` posé) donne `_COMP_SIZ` par `LD` de son `SIZ__`. Le tableau devient dynamique.
- **Allocateur** (`CODE_SUBTYPE_ALLOCATOR`). Un `DN_CONSTRAINED_ARRAY` sans `CD_LEVEL` reçoit un patron local `__ALCn` (`NEW_LABEL`) ; la taille se lit dans son `SIZ__`. `CD_LEVEL` est remis à vierge ensuite : le patron ne vaut que pour cet allocateur.

### 6.4 Lecteurs

- **Composants** (`expander-expressions-composites.adb`). `SORTE_INFO_COMPOSANT` range les sous-types à porteur parmi les patrons nommés ; `CODE_INFO_COMPOSANT` émet `TYPE_INFO_STR(T).use__info`. `E1 (1)'FIRST` lit enfin le patron `__comp`.
- **Attributs** (`expander-expressions-attributs.adb`). `'FIRST` / `'LAST` d'un préfixe d'accès, et `'SIZE` d'un type : `TYPE_INFO_STR` au lieu d'un nom fabriqué à la main. `F'FIRST`, `F'LAST`, `F'LENGTH`, `F` fonction rendant un accès à un tableau contraint : appel, `DROP`, puis lecture des bornes dans le patron du désigné.
- **`F'RANGE`** (`CODE_RANGE_ATTRIBUTE_BOUND`, `expander-expressions-controles.adb`) : même traitement.

### 6.5 Corrections annexes, trouvées en cours de lot

- **`TYPE_INFO_STR`, branche `__base`** : `SM_BASE_TYPE` était lu sur un `DN_INCOMPLETE`. On passe par `VUE_COMPLETE`. Révélé par cd1009v, perdu un temps après le passage de `'SIZE` à `TYPE_INFO_STR`.
- **`ANTICIPATE_PRIVATE_LEVEL`** (`CODE_TYPE_DECL`). La vue complète d'un privé peut être un sous-type d'accès contraint dont `CD_COMPILED` n'a jamais été posé : on le tient pour non compilé, au lieu de lire un booléen absent (c38002a).

## 7. Mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_82i`, référence `camp_81g`) | 1 443 → **1 448** (+5), 0 perdu |
| Campagne T2 (`camp_82it2`, référence `camp_81t2`) | 1 443 → **1 448** (+5), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Plantages et TROU de l'expanseur | 42 → 37 (T1) ; 18 hors chapitre 13 |
| Point fixe T2 = T3 | 10 145 608 octets |
| Mêmes sources, deux compilateurs (T2 du lot 81) | `T_a` = `T_b` = T2t |
| fasmg `-p50` | 10 154 968 octets, 22 passes |
| Témoins | 153 (+ `anon1`), tous passent avec T1 et T2 ; `anon1` échoue avec le lot 81 |

Gagnés : c38002a, c38002b, c38201a, c41104a, c43214f.

Ne plantent plus, mais échouent autrement :

- **c48009h :** `NO EXCEPTION RAISED`. La contrainte de l'allocateur n'est pas contrôlée contre le sous-type désigné. Relève du chantier des contrôles.

Restent hors du lot :

- **c32001b :** TROU `CODE_INDEXED`. Objets multiples d'un type tableau anonyme (`A, B : ARRAY (…) OF STRING (F (3) .. 5)`) : la contrainte du composant est à évaluer pour chaque objet. C'est la famille c32001c/d/e (lot 81).
- **`F'RANGE`** évalue toujours le préfixe deux fois (défaut connu).

## 8. Ce qui reste (18 plantages hors chapitre 13)

| Grappe | Tests |
|---|---|
| Conversion vers un tableau dont les sous-types composants diffèrent | c37007a, c46043a, c46044a |
| `DELAY` | c96001a, c96008a |
| Génériques : type dérivé d'un formel | cc1227a, c38102e |
| Objets multiples, contrainte par objet | c32001b |
| Divers TROU | c32117a (`INVERSE_RECURSE_ON_PARAMETERS`, discriminant), c37405a (actuel sélecté de vue record contrainte) |
| Plantages isolés, à localiser | c34004a, c34004c, c43214a, c46051c, c74302b, c74409b, c83031a |
| `'VALUE` hors INTEGER (T1 seul, gnat) | c36202c |

Les sous-types anonymes non tableaux (record ou accès contraint désigné, composant record contraint) ne reçoivent pas de porteur. Aucun test de la campagne ne les demande aujourd'hui ; la règle s'étendrait de la même façon (`SUFFIXE_PORTEUR`, `ELABORER_PATRON`).
