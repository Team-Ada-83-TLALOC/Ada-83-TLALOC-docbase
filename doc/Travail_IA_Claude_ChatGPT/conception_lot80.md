# Lot 80 : plantages de l'expanseur, premières grappes (note de conception et de réalisation)

*3 décembre 2026. Premier chantier de la fin de série, choisi par l'utilisateur : les plantages du compilateur, groupés par site. Prototype mesuré, à valider.*

## 1. Méthode

Au lot 79, 85 tests C sont des plantages de l'expanseur (76 COMPIL_PLANTE, 9 TROU). Deux outils nouveaux les rejouent et les groupent :

- `localise.py <campagne> [tests]` donne, pour chaque test, le site gnat et la dernière ligne du `.FINC`, c'est-à-dire le message de l'expanseur ;
- `trace_t1.sh <test> [campagne]` décode la pile gnat du T1 (`addr2line`).

Le lot traite les grappes qui relèvent d'une même règle. Chaque correction applique une règle unique à toutes les formes d'une construction, et non au seul cas du test.

## 2. Intervalle nommé là où l'expanseur attendait `L .. H`

**Le défaut.** Un intervalle discret prend trois formes : `L .. H` (`DN_RANGE`), `X'RANGE (N)` (`DN_RANGE_ATTRIBUTE`) et une marque de sous-type (`DN_DISCRETE_SUBTYPE`). Une trentaine de sites lisaient ses bornes par `D( AS_EXP1, R )` et `D( AS_EXP2, R )`, qui n'existent que pour `DN_RANGE`. Le compilateur plantait sur les autres formes :

- `SUBTYPE S IS INTEGER RANGE V'RANGE` ;
- la tranche `W (V'RANGE)` ou `W (S)` ;
- l'agrégat `(V'RANGE => 0)` ;
- l'agrégat vers une tranche nommée.

Tests : c35003a/b, c36104a/b, c36204b/c, c36205k, c36305a, c41207a.

**Règle.** Toute borne d'intervalle discret est codée par `CODE_DISCRETE_RANGE_BOUND( R, IS_LAST )`, qui traite déjà les trois formes. Pour `DN_RANGE`, l'émission est identique à l'ancienne, octet pour octet.

- 29 sites `CODE_EXP( D( AS_EXP1|2, R ) )` sont remplacés mécaniquement : tranches (`CODE_SLICE`), opérandes, conversions, agrégats, déclarations.
- `CODE_SUBTYPE_DECL` (sous-types entier et énuméré) ne lit plus `AS_EXP1` à la déclaration.
- Dans `CODE_ARRAY_AGGREGATE`, une dimension ou une tranche cible nommée garde l'intervalle lui-même. On l'y gardait déjà pour `X'RANGE` ; c'est désormais le cas aussi pour la marque de sous-type.

## 3. Préfixe tableau ni objet ni appel (dette D10)

**Le défaut.** `A (I)'FIRST`, `A (I)'LAST`, `A (I)'LENGTH` (tableau de tableaux) et `S (L .. H)'LENGTH` étaient refusés : « préfixe indexé/tranche non géré (D10) ». `A (I)'SIZE` l'était aussi.

**Règle.** Le préfixe est **évalué comme un opérande** (RM83 4.1.4), par `CODE_ARRAY_OPERAND`, qui laisse le doublet `{ données, info }`. Les bornes sont lues dans l'info, à la disposition d'un descripteur (`DESC_FST`, `DESC_LST`). C'est le modèle déjà employé pour `F (X)'RANGE`. Le code est dans `CODE_PREFIXE_TABLEAU_EVALUE`, dans `ATTRIBUTS`.

`A (I)'SIZE` donne la taille du sous-type composant ; le préfixe est évalué puis jeté (`DROP`), comme l'exige c41403a. Si le sous-type composant est anonyme et n'a pas de patron (`STRING (3 .. 5)`), on prend sa taille statique de composant.

## 4. Agrégat entre parenthèses

**Le défaut.** Un agrégat entre parenthèses (`X := ((1, 2, 3))`, `RETURN ((E3, V))`, le composant `((5, 10, 15))` d'un agrégat) passait par `CODE_EXP`, sans type de contexte ni destination : « type contexte absent pour l'agrégat ».

**Règle.** `CODI.AGREGAT_NU( E )` rend l'agrégat lui-même s'il est entre parenthèses (LRM 4.4), et toute autre expression inchangée. Elle est appliquée aux entrées qui traitent un agrégat :

- `CODE_ARRAY_OPERAND` ;
- la source de `CODE_ASSIGN` ;
- `CODE_RETURN` ;
- les composants d'agrégat tableau (`EMIT_ONE_COMP`) et record (`EMIT_ONE_COMPONENT`), par une enveloppe autour du corps existant, renommé en `…_NU`.

## 5. Corrections ponctuelles

- **Tableau statique nul** (`ARRAY (3 .. 1)`, c41104a, c64105e/f). La taille statique prenait une longueur négative, d'où CONSTRAINT_ERROR dans l'expanseur. Elle passe désormais par `MULTIPLY_STATIC_DIMENSION`, qui ramène la longueur à 0.
- **Agrégat qualifié d'un type privé** (`P'(X, X + 1)` dans le corps du paquetage, c47002d). Le type est pris par `VUE_COMPLETE` (lot 79).
- **Composant de sous-type scalaire anonyme** (`C : E RANGE E2 .. E3`, c37008a/b). Le `USEINFO` lisait le `CD_LEVEL` du sous-type anonyme, jamais compilé. Il prend celui du type nommé, dont il désigne déjà le patron.
- **Agrégat actuel d'un formel de type tableau contraint** (c43204f, c43205j, c61008a, c85013a). L'agrégat était typé par la base anonyme du type, jamais compilée. Il est codé comme opérande dans le sous-type du formel, contrainte applicable (LRM 4.3.2).

## 6. Mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_80i`) | 1 420 → **1 434** (+14), 0 perdu |
| Campagne T2 (`camp_80t2`) | 1 420 → **1 434** (+14), 0 perdu ; divergence T1/T2 : c36202c seule |
| Plantages et TROU de l'expanseur | 85 → 58 |
| Point fixe T2 = T3 | 10 100 256 octets |
| Mêmes sources, deux compilateurs (T2 du lot 79) | `T_a` = `T_b` = T2t |
| fasmg `-p50` | 10 109 616 octets, 22 passes |
| Témoins | 151 (+ `plant1`), tous passent avec T1 et T2 ; `plant1` plante avec le lot 79 |

Gagnés : c36205k, c36305a, c37008b, c41207a, c41403a, c42007g, c42007k, c43204f, c43205j, c43205k, c47002d, c64105e, c64105f, c74206a.

Quinze tests ne plantent plus et donnent un autre verdict d'échec :

- **contrôles absents (« NOT RAISED »), relevant du chantier suivant :** c35003a/b, c36104a/b, c36204c, c37008a, c43004b, c43205f, c48009f ;
- **bornes fausses d'un sous-type composant dynamique, au § 7 :** c43214f, c36204b ;
- **autres :**
  - c61008a et c85013a : défauts de paramètres ;
  - c32001b : TROU « composant de sous-type anonyme » ;
  - c47008a : symbole `PKG._PERSON` introuvable pour un type privé limité.

## 7. Défauts révélés, hors lot

- **Sous-type composant à bornes dynamiques** (`ARRAY (1 .. 2) OF STRING (IDENT_INT (3) .. 5)`). Le patron du type tableau a `_COMP_SIZ = 0` et le sous-type composant n'est pas élaboré. L'objet n'a aucune place, et `E1 (1)'FIRST` vaut 1 (c43214f ; avec lui le TROU c32001b).
- **Restent dans la grappe « jamais compilé »** : type désigné anonyme `ACCESS ARR1 (1 .. 10)` (c38201a, c48009h) ; résidus du type incomplet (c38005a, c38102a/e, cd1009v) ; `DN_CONSTRAINED_ACCESS` jamais compilé (c38002a/b).
- **Divers :** `SM_VALUE` cherché sur un `DN_INDEXED` (c32001c/d/e), `'DELTA` non plié (c34004a/c), constante différée en actuel (c74302b), `RETURN` d'un `universal_integer` (c83031a).

La commande fasmg de la passation est `cd /tmp/autorootNN/bin/ADA__LIB`, et non `bin` (corrigé).
