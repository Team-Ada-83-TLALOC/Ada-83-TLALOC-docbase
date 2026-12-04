# Lot 81 : plantages de l'expanseur, vues partielles (note de conception et de réalisation)

*3 décembre 2026. Suite du lot 80, même méthode : `localise.py`, puis une règle par grappe. Prototype mesuré, à valider.*

## 1. Le constat

Après le lot 80, la grappe la plus fournie des plantages de l'expanseur, chapitre 13 mis à part, est celle des **vues partielles** : un type privé, un type d'abord incomplet, ou un dérivé de privé déclaré hors du paquetage. Le nœud porte alors `DN_PRIVATE`, `DN_L_PRIVATE` ou `DN_INCOMPLETE`, là où l'expanseur attend la déclaration complète. Le lot 79 avait remplacé les boucles « tant que privé ». Il restait :

- des `if … PRIVATE` à un seul niveau ;
- des lectures sans aucune résolution de vue, en particulier sur les sous-types d'indice.

## 2. Règles

On reprend les deux fonctions du lot 79 :

- `CODI.VUE_COMPLETE` quand le site veut la **déclaration** : type d'indice, de composant, de discriminant, de préfixe ;
- `FULL_TYPE_VIEW` quand il veut la **représentation** : `'SIZE`, `'SMALL`, `'CONSTRAINED`. Elle suit aussi `SM_DERIVED`, le dérivé d'un privé hors du paquetage dont `SM_TYPE_SPEC` est vide.

| Site | Avant | Lot 81 | Tests |
|---|---|---|---|
| `D( SM_RANGE, IDX )`, sous-type d'indice, 31 sites | aucune résolution | `D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) )` | c38102a |
| `COMPILE_ARRAY_TYPE_DIMENSION`, indice popé | aucune | `VUE_COMPLETE` | c38102a |
| `PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC`, type composant | `if` privé | `VUE_COMPLETE` | c38005a |
| `ANTICIPATE_INCOMPLETE_LEVEL` (complétion incomplète par un dérivé) | `XD_FULL_TYPE_SPEC` | `VUE_COMPLETE` | c38102a |
| `INSERE_LES_DISCRIMINANTS`, niveau du type de discriminant | aucune | `VUE_COMPLETE` | c74306a |
| `CODE_INDEXED`, type du préfixe | aucune | `VUE_COMPLETE` (privé dont la vue complète est un tableau) | cd5011s |
| `CODE_FIRST_LAST`, préfixe type | aucune | `VUE_COMPLETE` | c83031c |
| `'SIZE` d'un type (`TYPE_SIZE`) | `if` privé | `FULL_TYPE_VIEW` | c34009a, cd1009v |
| `'CONSTRAINED` | `if` privé | `FULL_TYPE_VIEW` ; `DN_FIXED` rejoint les scalaires | c34009a/g, c74207b |
| `'SMALL` | aucune | `FULL_TYPE_VIEW` (type et base) | — |

Pour un nœud qui n'est pas une vue partielle, les deux fonctions rendent le nœud lui-même : l'émission ne change pas.

## 3. Autres corrections

- **`CODI.VALEUR_OU_VIDE( E )`.** `SM_VALUE` n'existe que sur certains nœuds d'expression. La liste vient de `diana_NODES.txt` : used_char, used_object_id, attribute, selected, function_call, short_circuit, numeric_literal, null_access, range_membership, type_membership, conversion, qualified, parenthesized. Pour un autre nœud, la fonction rend `TREE_VOID`, c'est-à-dire « pas statique », là où `D` levait PROGRAM_ERROR. Premier emploi : un discriminant d'agrégat écrit `A (I) - 1` ou `A (I)` (c32001c/d/e).
- **`X IN P.T`.** La marque est lue par `LAST_OF_SELECTED` (cd7202a).
- **Conversion d'un appel d'attribut** (`FLOAT (T'SUCC (X))`). Le test du multiplicatif fixe lisait `SM_DEFN` sur le `DN_ATTRIBUTE` (c34002a).
- **`F (X)'FIRST`, `F` rendant un accès à un tableau.** Il passe par le chemin général, qui traite déjà le préfixe d'accès (Q1b), et non plus par celui des appels rendant un tableau (c34007d/g).

## 4. Mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_81g`) | 1 434 → **1 443** (+9), 0 perdu |
| Campagne T2 (`camp_81t2`) | 1 434 → **1 443** (+9), 0 perdu ; divergence T1/T2 : c36202c seule |
| Plantages et TROU de l'expanseur | 58 → 42, dont 20 au chapitre 13 |
| Point fixe T2 = T3 | 10 105 496 octets |
| Mêmes sources, deux compilateurs (T2 du lot 80) | `T_a` = `T_b` = T2t |
| fasmg `-p50` | 10 114 856 octets, 22 passes |
| Témoins | 152 (+ `plant2`), tous passent avec T1 et T2 ; `plant2` plante avec le lot 80 |

Gagnés : c34009a, c34009g, c38102a, c74207b, c74306a, c83031c, cd1009v, cd5011s, cd7202a.

Sept tests ne plantent plus mais échouent autrement :

- **c32001c/d/e :** objets multiples `R1, R2 : REC (F (1), G (1))`. La contrainte n'est pas évaluée pour chaque objet (LRM 3.2).
- **c34002a :** `'WIDTH` faux.
- **c34007d/g :** SIGSEGV à l'exécution, sur un accès dérivé d'un tableau non contraint.
- **c38005a :** initialisation d'un accès.

## 5. Ce qui reste (22 plantages hors chapitre 13)

- **Sous-types anonymes sans patron (6).**
  - Cas : type désigné `ACCESS ARR1 (1 .. 10)` et allocateur `NEW ARR1 (1 .. 10)` (c38201a, c48009h, c41104a) ; sous-type composant dynamique `STRING (IDENT_INT (3) .. 5)` (c32001b, c43214f) ; `DN_CONSTRAINED_ACCESS` jamais compilé (c38002a/b).
  - Cause : le nom du patron se déduit de `XD_SOURCE_NAME` (`TYPE_INFO_STR`). Pour ces sous-types, ce nom désigne le type de base.
  - Il faut une règle de nommage, et une élaboration au point de déclaration du type qui les porte. **Note de conception à faire avant de coder.**
- **Conversion vers un tableau dont les sous-types composants diffèrent (3)** : c37007a, c46043a, c46044a. Il faut comparer les contraintes `DIGITS`, `DELTA` et les intervalles dynamiques sans patron.
- **Génériques : type dérivé d'un formel (2)** : cc1227a, c38102e, dont `'SMALL` d'un flottant.
- **`DELAY` (2)** : c96001a, c96008a. L'instruction n'est pas filtrée par le harnais comme tâche. Elle demanderait une attente du runtime.
- **Isolés :**
  - `'DELTA` non plié (c34004a/c) ;
  - constante différée en actuel (c74302b) ;
  - `RETURN` d'une expression `universal_integer` (c83031a) ;
  - discriminant en actuel (c32117a) ;
  - vue record contrainte en actuel sélectionné (c37405a) ;
  - indice d'un dérivé de tableau (c74409b) ;
  - `_FST_2` d'un agrégat 2-D (c43214a).
