# Note de conception — famille « CD_LEVEL n'est pas un entier » (direction 2)

*23 novembre 2026. État : après le lot 7 (T1m : 598 PASSED). À valider avant tout code.*

## 1. Constat

Avec T1m, 121 tests plantent sur « L'ATTRIBUT CD_LEVEL DU NOEUD … N'EST PAS UN ENTIER » : l'expanseur lit le niveau d'un identificateur qu'il n'a jamais compilé. Trié par nœud et par site de lecture :

| Tests | Nœud | Site de lecture | Cause |
|---:|---|---|---|
| 21 + 2 | `DN_IN_ID`, `DN_IN_OUT_ID` | `CODE_USED_OBJECT_ID` (expressions:423) | objet formel générique lu dans le corps |
| 20 | `DN_CONSTANT_ID` | `CODE_VC_ID` (expressions:8628) | constante différée (8 tests), génériques (12) |
| 17 | `DN_ENUMERATION` | `CODE_SUBTYPE_DECL` (types_decls:2404) | sous-type d'un type formel `(<>)` dans un corps générique |
| 13 | `DN_CONSTANT_ID` | `LOAD_MEM` (utils:749) | constante différée |
| 7 | `DN_IN_ID` | `CODE_FIRST_LAST` (expressions:3013) | objet formel générique |
| 5 | `DN_VARIABLE_ID` | `STORE` (utils:801) | à trier |
| 4 + 3 | `DN_FLOAT`, `DN_INTEGER` | `CODE_SUBTYPE_DECL` (2474, 2358) | sous-type d'un type formel numérique |
| 29 | divers | divers | queue (1 à 3 tests par site) |

On distingue donc deux causes principales.

## 2. Cause 1 : constantes différées (LRM 7.4.3) — proposée pour le lot 8

**Mécanisme.**
- Un usage de `C` désigne, par `SM_DEFN`, l'identificateur de la déclaration **différée** (partie visible).
- L'expanseur compile la déclaration **complète** (partie privée) et pose `CD_LEVEL` sur son propre identificateur.
- Dans DIANA, `SM_FIRST` de l'identificateur complet désigne l'identificateur différé.
- `COMPILE_RECORD_VAR` recopie déjà `CD_LEVEL` vers `SM_FIRST` (« Cas de differe »), mais les autres sortes (scalaires, accès, tableaux) ne le font pas.

**Témoin.** `cdif1.ada` : `C : CONSTANT T;` avec `T` privé de type entier, puis `V : T := C;`. Il plante avec T1m.

**Proposition.**
- Une seule recopie, à la fin de `CODE_VC_NAME`, après le `case` sur la sorte du type : `CD_LEVEL` et `CD_COMPILED` de l'identificateur complet vers `SM_FIRST`, pour toute `DN_CONSTANT_ID` dont `SM_FIRST` est un autre nœud.
- La recopie particulière de `COMPILE_RECORD_VAR` devient redondante : la supprimer ou la laisser, à décider.

**Prototype mesuré** (copie séparée, hors lot 7, sur les 121 tests de la famille) :
- 22 tests sortent de la famille, dont 3 PASSED (c74210a, c74302a, c74402b) ;
- le témoin `cdif1` passe ;
- les autres tombent sur la couche suivante :
  - `CD_IMPL_SIZE` absent sur un `DN_PRIVATE` (c34014u/w, c34016b, c74305a) ;
  - conversion vers un tableau (c34005p/s, TROU connu) ;
  - `'LAST_BIT` (c34006g/j) ;
  - `SYMBOL_FAULT` au CODE (c34006l, c34015b, c74211a) ;
  - 2 FAILED à analyser (c62003b, c74209a).
- La non-régression sur la campagne complète reste à faire.

**Questions de validation.**
1. La recopie centrale vous convient-elle, ou préférez-vous qu'un usage remonte de l'identificateur différé vers la déclaration complète au moment de la lecture ? Cette remontée demanderait un lien inverse, que DIANA n'a pas.
2. Faut-il traiter dans le même lot la couche suivante, `CD_IMPL_SIZE` des types privés (5 tests), ou la garder pour un lot séparé ?

## 3. Cause 2 : génériques (au moins 60 tests)

**Constat.**
- Les objets formels (`DN_IN_ID`, `DN_IN_OUT_ID`) et les types formels (`(<>)`, `RANGE <>`, `DIGITS <>`) sont lus dans les corps génériques sans avoir de niveau.
- Exemples :
  - c35502b : `SUBTYPE NOENUM IS E RANGE …` avec `TYPE E IS (<>)` ;
  - c83022a, c35503p : objets formels.
- La voie `IN_GENERIC_BODY` de `CODE_USED_OBJECT_ID` (adressage `-X_ofs` relatif au bloc des paramètres génériques `GFP`) suppose un `CD_LEVEL` sur l'objet formel, que personne ne pose.

**Proposition.** Ne pas coder tout de suite. Il faut d'abord une note dédiée sur le modèle d'exécution des génériques dans TLALOC :
- bloc GFP ;
- `GENERIC_BASE_LEVEL` ;
- `_ofs` et `__inadr_ofs` ;
- `ACTUAL_GENERIC_TYPE`.

Cette note rejoindrait les défauts déjà listés en section 7 de la passation (`X_ofs`, `gen_subs.adb:300`). Avec la queue de la famille, le champ couvert est le plus large de toute la campagne.
