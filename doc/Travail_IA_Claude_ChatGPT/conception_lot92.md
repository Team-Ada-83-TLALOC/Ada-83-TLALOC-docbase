# Lot 92 : types dérivés (c34) et agrégats (c43) (note de conception et de réalisation)

*4 décembre 2026. Familles les plus nombreuses après le lot 91 : les types dérivés (c34, 11 tests) et les agrégats (c43, 8 tests). Les mêmes mécanismes règlent aussi c45332a, c45523a et c45622a. Prototype mesuré livré avec la note, à valider.*

## 1. Attributs d'un type dérivé (LRM 3.4, 3.5.7, 3.5.9, 13.7.2)

- **`'SIZE` d'un type d'accès** : la constante 64. Le patron d'un accès dérivé contraint (`NEW PARENT (5 .. 7)`) n'a pas de niveau propre, et `LID 0, _T.use__info` lisait n'importe quoi (c34007d, c34007g, c34007p, c34007s).
- **`T'BASE'FIRST`, `T'BASE'LAST` d'un flottant** : les bornes du flottant prédéfini qui porte la base (`STANDARD._FLOAT` ou `_LONG_FLOAT`). Elles étaient lues au niveau 0 dans le patron du sous-type (c34003a, c34003c, c45523a).
- **Intervalle de la base d'un fixe** : en smalls, `-2**63 * small .. (2**63 - 1) * small`, et non plus en deltas (`DEF_WALK`). En deltas, le produit débordait et le frontal pliait un `BRA ce_raise_` statique (c34004c), ou refusait le type (« FIXED TYPE TOO LARGE », c45332a).

## 2. Fixe à bornes dynamiques (LRM 3.5.9, 3.5.10, c34004a)

`TYPE T IS NEW SUBPARENT DELTA 2.0 ** (-4) RANGE F (..) .. G (..)` : le frontal ne plie pas les attributs d'un sous-type non statique.

- **`'SMALL`, `'SAFE_SMALL`, `'SAFE_LARGE`** ne dépendent que du delta et de la base. Le frontal les plie maintenant même quand les bornes sont dynamiques (`ATT_WALK`), si la base est statique (pas un formel générique). L'expanseur pliait déjà `'SMALL` ; `'SAFE_SMALL` et `'SAFE_LARGE` d'un fixe passaient par la valeur machine flottante, ils prennent la valeur pliée.
- **`'FORE`, `'MANTISSA`, `'LARGE`** sont calculés à l'exécution, avec `M = max (|FST|, |LST|)` en smalls d'implémentation (`MAX_ABS_BORNES`) :
  - `FORE_DYNAMIQUE` : partie entière `M * num / den`, puis 1 + nombre de chiffres, au moins 2 ;
  - `MANTISSE_DYNAMIQUE` : la même règle que le frontal (`GET_FIXED_MANTISSA`), soit le plus petit `B` tel que `M <= r * (2**B + 1)`, où `r` = small modèle / small d'implémentation (`MODELE_RAPPORT`). `'LARGE` vaut `(2**B - 1) * small modèle`, en flottant. Si `r` n'est pas entier, ou si les nombres sortent de `LONG_INTEGER`, l'ancien code reste en place.
- **Attribut réel plié en contexte flottant** (`CODE_FOLDED_ATTRIBUTE`). Le quotient est calculé par la machine (`LI num ; CVTIF ; LI den ; CVTIF ; FDIV`) au lieu d'un `LIF` à 15 chiffres. `T'BASE'LARGE`, `(2**63 - 1) * 2**(-7)`, perdait ses derniers chiffres et différait du même calcul fait à l'exécution.
  - **Écarté en route.** Un essai imprimait 17 chiffres (`AFT => 16`). Il passait avec T1, mais T2 imprime la 17ᵉ décimale autrement (`1.0237500000000001E+03`). Le témoin `smallsub1` divergeait. Le quotient machine donne le même double dans T1 et T2, et il est correctement arrondi.
- **Nombre nommé réel passé à un formel fixe** (`R : CONSTANT := 1.0 ; IDENT (R)`). Il était passé comme un flottant, et le contrôle de gamme du formel levait CONSTRAINT_ERROR. Il prend maintenant le représentant exact dans le type du formel (`INVERSE_RECURSE_ON_PARAMETERS`, comme les conversions du lot 42).

## 3. Contrainte d'un type dérivé (LRM 3.3.2, 3.4, c34011b)

- **`NEW S RANGE L .. R` compatible avec `S`** : le contrôle du lot 91, limité aux entiers, est sorti en `CONTROLE_DERIVE_INTERVALLE` et s'applique aussi aux énumérations, aux flottants et aux fixes.
- **`NEW ACC (L .. R)`, accès à un tableau** : la contrainte d'indice du désigné anonyme est contrôlée contre les sous-types d'indice (`CONTROLE_ACCES_TABLEAU`). Le cas `SUBTYPE S IS ACC (L .. R)` est contrôlé de la même façon.
  - Quand le désigné a déjà son patron élaboré (`_T__desig`, lot 82), ses bornes sont relues au lieu d'être réévaluées.
  - **Défaut révélé.** Une première version réévaluait les bornes : le témoin `anon1` comptait six appels de `F` au lieu de quatre.

## 4. Actuel tableau d'un formel contraint (LRM 6.4.1, c34005u)

Le contrôle des bornes d'un actuel tableau contre un formel de sous-type contraint (lot 89) ne valait que pour un objet. Il est sorti en procédure `CONTROLE_BORNES_FORMEL`, et s'applique aussi à un **appel de fonction** dont le résultat est un tableau : `ASSIGN (X, CREATE (4, 6, 6, 8, C1, X))`.

## 5. Agrégats (LRM 4.3.1, 4.3.2)

- **Sous-agrégat entre parenthèses** `((5, 10, 15))` : ce n'est plus un agrégat en position de composant (contexte c du LRM 4.3.2). La contrainte du composant ne s'applique plus, et ses bornes sont `S'FIRST .. S'FIRST + N - 1`, `S` sous-type d'indice. `AGREGAT_NU` (lot 80) ôtait les parenthèses sans le noter. Le drapeau `PARENTH` est passé :
  - au composant d'un tableau de tableaux (`CONTROLE_SOUS_AGREGAT`), avec `S'FIRST` statique ou dynamique ;
  - au composant dynamique d'un record (`CONTEXTE_AGREGAT.PARENTHESE`, lu par `CONTROLE_APPARTENANCE`) ;
  - au composant statique d'un record (c43205f, F2).
- **Sous-type composant à bornes dynamiques** (`OTHER_ARRAY (TWO .. FOUR)`) : `CONTROLE_SOUS_AGREGAT` ne décidait qu'en tout statique. Il compare maintenant à l'exécution, avec les bornes `_FST_k`/`_LST_k` de l'agrégat aplati (c43004b).
- **Composant d'un sous-type contraint de privé** (`H : P.PRIV1 (0)`) : la base est maintenant prise en vue complète. Le composant était copié comme un scalaire (`SD` de l'adresse du résultat). Les discriminants n'étaient pas contrôlés (c43004c).
- **Première dimension nulle** (`(5 .. 3 => (L .. R => …))`) : les sous-agrégats ne sont jamais parcourus, et leurs choix ne sont donc pas contrôlés. `CONTROLE_DIMS_NULLES` contrôle les bornes non nulles des dimensions suivantes contre leur sous-type d'indice, sauf si la première dimension est statiquement non nulle (c43206a).
- **Positionnel hors contexte** : la borne `S'FIRST + N - 1 <= S'LAST` n'était contrôlée qu'en multidimensionnel (lot 36). Elle l'est aussi pour une dimension (c43215b).
- **Choix d'un composant agrégat multidimensionnel** : ils sont évalués une fois par composant (`PRE_EVALUER` au composant, sans traverser la frontière `NB_MULTI`, c43208b).
- **Littéral chaîne pour plusieurs composants** (`P | R => "ABC"`) : le même arbre était codé deux fois sous le même nom anonyme, et l'assembleur rejetait le symbole dupliqué. Un nom unique est maintenant pris (`STRCMP_<n>`, c43106a).

## 6. Témoin réécrit

`plant1` (lot 80) attendait `RR := (C => E2, T => ((1, 2, 3)))` avec `T : VEC (1 .. 3)` et `VEC` indexé par `INTEGER`. Or l'agrégat parenthésé a pour bornes `INTEGER'FIRST .. INTEGER'FIRST + 2`, et le composant n'est pas glissé (LRM 4.3.1, comme c43205f F2). Le composant est maintenant d'un type indexé par `POSITIVE` : la forme parenthésée reste exercée, et elle est légale.

## 7. Mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_92f`, référence `camp_91d`) | 1 571 → **1 591** (+20), 0 perdu |
| Campagne T2 (`camp_92ft2`, référence `camp_91dt2`) | 1 571 → **1 591** (+20), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Témoins | 181 (+ 5), tous passent avec T1 et T2 |
| Point fixe T2 = T3 | 11 186 712 octets (+1,4 %, code ajouté) |
| Mêmes sources, deux compilateurs (T2 du lot 91) | `T_a` = `T_b` = T2t |
| fasmg `-p50` | 11 196 384 octets, 22 passes |

`T_a` = T2t : aucun des contrôles ajoutés ne s'applique aux sources de TLALOC. La croissance du point fixe vient du code ajouté à l'expanseur.

## 8. Suite

- **c43215a.** Index de 64 bits (`RANGE MAX_INT - 3 .. MAX_INT - 1`) : les bornes d'un bloc info sont rangées en mots de 32 bits. Le contrôle ajouté ne voit que la troncature.
- **c37010a**, ordre d'élaboration des contraintes des composants (lot 91, § 9) : constaté de nouveau. Le patron `_B1__type` d'un composant tableau est élaboré au passage `USEINFO`, avant les `__DC_`. La contrainte d'indice d'un composant accès (`D1 : ACCA (1 .. F)`) n'est jamais évaluée. Il faudrait sortir l'élaboration des patrons locaux de `INSERER_COMP_LIST` vers `ELABORER_BORNES`.
- **c41304b**, existence du composant d'une variante à la sélection (`VR.Y`). `CODE_TEST_VARIANTE` existe (lot 34), mais le site est `CODE_SELECTED`, et il faut l'adresse de l'objet dans une cellule.
- **c37213l**, type dérivé d'un formel générique (lot 78).
