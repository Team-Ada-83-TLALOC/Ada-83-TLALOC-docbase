# Agrégats tableaux : choix nommés avec `others` (LRM 4.3.2) — note de conception

*27 novembre 2026, après le lot 39. Point 2 de la passation (section 6, point 5). À valider. Le prototype (`protoT`)
est fait et mesuré : c'est le lot 40.*

## Constat

`CODE_ARRAY_AGGREGATE` remplit chaque dimension **séquentiellement** (`EMIT_AGG_AT_DEPTH`) :
- un pointeur `_PTR_` avance d'un composant à chaque écriture ;
- chaque association nommée écrit ses composants à la suite des précédentes ;
- `others` écrit le reste (`_LEN_ - _EMIS_`) à la fin.

Le frontal range les associations nommées dans l'ordre des indices (`SM_NORMALIZED_COMP_S`). C'est juste dans deux
cas :
- sans `others`, car les choix couvrent alors tout l'intervalle, sans trou ;
- en positionnel avec `others`.

C'est faux dès qu'un `others` couvre des indices situés avant les choix nommés ou entre eux :

| Agrégat | Attendu | Obtenu (lot 39) |
|---|---|---|
| `A23'(3 => 5, others => 0)` | `(0, 5)` | `(5, 0)` |
| `A15'(4 => 4, 2 => 2, others => 9)` | `(9, 2, 9, 4, 9)` | `(2, 4, 9, 9, 9)` |
| `A15'(2 \| 4 => 1, others => 0)` | `(0, 1, 0, 1, 0)` | `(1, 1, 0, 0, 0)` |

Le défaut vaut pour toutes les dimensions. Il touche les agrégats en opérande et les agrégats affectés.

## Proposition

Les choix nommés d'un agrégat avec `others` sont tous **statiques** (LRM 4.3.2(3)), et les bornes de l'agrégat sont
celles du contexte (`_FST_` .. `_LST_`). Dans ce cas seulement (aucune association positionnelle, et un `others`) :

1. **Choix nommé placé à son indice** (`PLACER_CHOIX`) : `_PTR_ := _BAS_ + (bas − _FST_) × _STR_`, où `_BAS_` est
   le début du sous-tableau courant. Le remplissage existant écrit ensuite l'intervalle du choix à partir de là.
   Pour un intervalle non nul, une borne hors de `_FST_ .. _LST_` lève CONSTRAINT_ERROR : l'écriture sortirait de
   l'objet.
2. **`others` sur les indices non couverts** (`PLACER_OTHERS`) :
   - une boucle parcourt `_IX_` de `_FST_` à `_LST_` ;
   - un indice qui tombe dans l'intervalle d'un choix nommé est sauté : le pointeur avance sans écriture ;
   - sinon le composant `others` est écrit.

   L'expression d'`others` est donc évaluée **une fois par composant qu'elle couvre** (LRM 4.3), et non une fois par
   indice puis écrasée.
3. Le contrôle du lot 36 (nombre de composants égal à la longueur de la dimension) ne change pas : choix nommés plus
   `others` donnent `_LEN_`.
4. **Hors champ** :
   - l'agrégat de **record** avec `others`. Annoncé ici comme un plantage (« others non encore traité »), il est en
     fait juste : le frontal normalise l'agrégat et le chemin canonique le traite. Le message n'est que dans le
     chemin de repli, jamais atteint. C'est vérifié par le témoin `recoth1` (27 novembre) ;
   - l'agrégat de tableau de records dynamiques (lot 28). Il remplit `others` sur tout l'intervalle puis écrase par
     les choix nommés : l'ordre est juste, mais l'expression d'`others` est trop souvent évaluée.

   À voir ensuite si vous le souhaitez.

## Mesure (prototype)

- Programme d'essai :
  - les trois cas du tableau donnent le résultat attendu ;
  - l'expression d'`others` (un appel de fonction compteur) est évaluée 3 fois pour 3 composants ;
  - deux dimensions : `M'(2 => (3 => 1, others => 0), others => (2 => 5, others => 8))` est juste ;
  - `S5'(3 => 'X', others => '.')` est juste.
- Campagne complète : T1m 900 → 902, T2 903 → 905, aucune perte (c45114b, et c47002c qui était un TROU).
- Les 73 témoins passent ; point fixe à 8 930 320 octets.
- En chemin, un actuel agrégat qualifié par un sous-type contraint (`P (A15'(3 => 3, others => 1))`, formel non
  contraint) tombait sur un TROU de `CODE_ARRAY_AGGREGATE_OPERAND`. Le sous-type qualifiant est désormais transmis
  comme contrainte applicable (`expander-instructions.adb`).

**Questions de validation.**
- (a) Le placement à l'indice et la boucle `others`, limités au cas « tous nommés avec `others` », conviennent-ils ?
- (b) L'agrégat de record avec `others`, dans un lot suivant ? Validé (a) et (b) ; (b) s'est révélé sans défaut.
