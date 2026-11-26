# Accès à tableau non contraint -- note de conception (question Q1b)

*23 novembre 2026. Objet : `type A is access STRING; X : A := new STRING'("ABC"); X (2), X'LAST, X.all`.
À valider avant tout codage.*

## Constat

- Règle actuelle (n° 112) : une valeur d'accès est l'**@données nue** de l'objet au tas. C'est suffisant quand le
  désigné est un tableau **contraint** : les bornes viennent du type désigné, statiquement.
- Pour un désigné **non contraint** (`access STRING`), deux objets désignés par le même type d'accès peuvent avoir
  des bornes différentes. Les bornes doivent donc vivre **avec l'objet**. Aujourd'hui elles n'existent nulle part, d'où :
  - 20 `CD_LEVEL DU NOEUD [DN_CONSTRAINED_ARRAY]` et 3 `[DN_ARRAY]` (allocateurs, sous-types anonymes) ;
  - 17 `CODE_QUALIFIED_ALLOCATOR init non faite : DN_FUNCTION_CALL` (`new STRING'(F (X))`) ;
  - 9 `DN_ALL` sans `AS_DESIGNATOR`/`LX_SYMREP`, 2 `CODE_ASSIGN DN_ALL array`, le TROU `CODE_SLICE ... .all (Q1b)`.
  - Environ 50 tests ACVC touchés, pas tous gagnables (tasking, génériques).
- Le compilateur lui-même n'utilise que des accès à tableau contraint (`A_SECTOR`), donc la décision est libre.

## Proposition : en-tête de bornes devant les données (« thin pointer »)

```
 tas :  [ SIZ | COMP_SIZ | FST_n | LST_n | ... | SIZ_1 | FST_1 | LST_1 | bourrage ][ données ... ]
         ^ @info = @données - H                                                    ^ valeur d'accès
```

1. **L'en-tête est un bloc info ordinaire.** Il a exactement la disposition du patron d'un tableau à n dimensions
   (`SIZ` à 0, puis `COMP_SIZ, FST_n, LST_n`, puis `SIZ_k, FST_k, LST_k` pour k = n-1 .. 1), soit 4 + 12n octets,
   arrondis à 8 : **H = 16** pour 1 dimension, 32 pour 2, 40 pour 3.
   - Les symboles d'offset du type de base (`_STRING.FST_1`, ...) servent tels quels.
   - `@données - H` est directement un `info_ptr` : le doublet `(@données, @données - H)` est un doublet ordinaire,
     accepté par tous les sites existants (paramètres, opérandes, copies, égalité).
2. **La valeur d'accès reste l'@données** (règle 112 conservée) : `null`, comparaisons, `'SIZE` d'un accès,
   composants et tableaux d'accès ne changent pas.
3. **Périmètre statique** : l'en-tête existe pour tout type d'accès dont le désigné du **type de base** est un
   tableau non contraint (vue complète). C'est un prédicat sur l'arbre, sans attribut nouveau : `EST_ACCES_TABLEAU_NC`.
   - Les sous-types contraints d'un tel type (`subtype A5 is A (1 .. 5)`) gardent l'en-tête (disposition du type de
     base).
   - Les accès à tableau contraint (`access SECTOR`) ne changent pas.
4. **`null`** : avant de lire l'en-tête, contrôle explicite, et CONSTRAINT_ERROR sur un accès nul (LRM 4.1, 4.1.1,
   4.1.2). C'est aussi un gain : aujourd'hui `X.all` sur `null` donne un segfault.

## Opérations

| Forme | Effet |
|---|---|
| `new T (L .. H)` | en-tête écrit depuis la contrainte ; `SIZ = longueur × COMP_SIZ` ; `HEAP_ALLOC (H + SIZ/8)` |
| `new T'(X)`, `new T'(F (Y))`, `new T'(S (L .. H))`, `new T'("...")`, `new T'(agrégat)` | doublet de la source (`CODE_ARRAY_OPERAND`), copie de son bloc info (4 + 12n octets) puis des données |
| `X (I)`, `X.all (I)` | bornes lues dans l'en-tête, contrôle d'indice comme aujourd'hui |
| `X (L .. H)`, `X.all (L .. H)` | FST de l'en-tête |
| `X'FIRST`, `'LAST`, `'LENGTH`, `'RANGE` (préfixe accès ou `.all`) | en-tête |
| `X.all` opérande, paramètre, `=`, source de copie | doublet `(@données, @données - H)` |
| `X.all := V` | contrôle de longueur contre l'en-tête, glissement, `BLKMOV` |
| sous-type d'accès contraint `A (1 .. 5)` | `CODE_ACCESS_CONSTRAINT_CHECK` étendu : bornes de l'en-tête égales à la contrainte |

## Alternative écartée : pointeur épais (doublet de 16 octets)

C'est le défaut de GNAT : la valeur d'accès est elle-même le doublet `(@données, @info)`. Elle change la taille d'un
accès partout (records, tableaux d'accès, paramètres, comparaison à `null`, `'SIZE`) et casse la règle 112 : très
invasif. L'en-tête devant les données, en revanche, ne touche que les sites qui ont besoin des bornes. GNAT le propose
aussi, en option (accès « fins » obtenus par une clause de taille).

## Hors périmètre

- `UNCHECKED_DEALLOCATION` n'existe pas dans TLALOC. Le jour où elle viendra, elle libérera `@données - H`.
- Conversion de tableaux vers un type non contraint (`CODE_CONVERSION cible non faite : DN_ARRAY`, 9 tests) :
  autre sujet, mais il réutilisera le même doublet.

## Étapes

1. **Allocateurs et lectures** :
   - toutes les formes d'allocateur avec en-tête ;
   - indexation, tranche et attributs via l'en-tête ;
   - contrôle de `null`.
2. **`X.all` objet entier** :
   - opérande, paramètre, affectation, égalité ;
   - contrôle des sous-types d'accès contraints à désigné tableau.

Chaque étape : campagne ACVC complète (aucun PASSED perdu) et autocompilation à point fixe.
