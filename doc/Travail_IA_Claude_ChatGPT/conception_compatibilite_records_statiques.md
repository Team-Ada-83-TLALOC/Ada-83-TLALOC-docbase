# Compatibilité des contraintes de discriminants : records statiques (LRM 3.7.2)

*27 novembre 2026. Premier « morceau » après le lot 48 : égalité avec un agrégat de record dynamique (c37213a/e, c37215a/e), puis c37214a et c37216a. Note à valider avant de coder.*

## 1. Ce que cachait le TROU

Le TROU « CODE_RECORD_EQUALITY opérande agrégat : taille non statique » ne vient pas d'un record dynamique. Il vient d'un **record dérivé contraint** :

```ada
TYPE CONS (D3 : INTEGER) IS RECORD C1 : REC (D3, F1); END RECORD;   -- REC (D1, D2 : SM) IS RECORD NULL; ...
TYPE NREC IS NEW CONS (1);
X : NREC;
... X /= (1, (1, 1)) ...
```

`CONS` est statique (`REC` est vide), donc `OPERAND_DATA_ADDRESS` prend la voie du temporaire de cadre à taille statique. Mais le record dérivé anonyme de `NREC` n'a pas de disposition propre (lot 31, `RACINE_DERIVEE`), donc pas de `CD_IMPL_SIZE`.

**Correction**, déjà dans le prototype : la taille du temporaire est cherchée en remontant `SM_DERIVED` jusqu'à l'ancêtre qui porte la disposition (LRM 3.4 : même représentation). `CODE_AGGREGATE` garde le type dérivé. Le témoin `eqder1` passe (dérivé, dérivé de dérivé, agrégat à gauche, conversion).

Les quatre tests passent alors du TROU à FAILED « DISCRIMINANT CHECK NOT PERFORMED - 2 ». C'est la couche suivante.

## 2. La couche suivante : contrôle à l'élaboration, records statiques

LRM 3.7.2 : une contrainte de discriminants est compatible si chaque valeur appartient au sous-type de son discriminant, **et** si chaque sous-type de composant qui dépend d'un discriminant est compatible une fois la valeur substituée. Le contrôle se fait à l'**élaboration** de l'indication de sous-type, pas seulement à la création d'un objet.

Avec `F1` = 0 (hors de `SM`), `CONS (1)` est incompatible : `C1` aurait le sous-type `REC (1, 0)`. Les tests l'exercent sur six sites :

| Cas | Site | Record dynamique (lot 34) | Record statique |
|---|---|---|---|
| 1 | `X : CONS (1)` | fait | fait (`CODE_INIT_IMPLICITE` → `INIT_RECORD_A`) |
| 2 | `SUBTYPE SCONS IS CONS (1)` | fait (objet d'essai) | **manque** |
| 3 | `ARRAY (1 .. 5) OF CONS (1)` | fait (gabarit, lot 27) | **manque** |
| 4 | `RECORD C1 : CONS (1); END RECORD` | fait (`CONTROLER_COMPOSANTS_RECORDS`) | **manque** |
| 5 | `TYPE NREC IS NEW CONS (1)` | fait (objet d'essai) | **manque** |
| 6 | `ACCESS CONS (1)` | fait (objet d'essai) | **manque** |
| 7 | `NEW CONS (1)` | fait | à vérifier |

Aujourd'hui, un record statique n'est contrôlé qu'à la création d'un objet (cas 1). D'où les FAILED.

## 3. Proposition

Reprendre aux sites 2 à 6 le principe du lot 34, l'**objet d'essai**, pour les records statiques :

1. Nouvelle procédure `CONTROLER_COMPATIBILITE ( T )` dans `DECLARATIONS`, pour `T` record contraint de base statique :
   - temporaire de cadre `VAR __ESSAI<n>, <base>.size` ;
   - discriminants posés depuis la contrainte (valeurs déjà élaborées et contrôlées par `ELABORER_DISCRIMINANTS`) ;
   - puis parcours des composants en mode **contrôles seuls**.
2. Mode contrôles seuls : nouveau paramètre `CONTROLES_SEULS : BOOLEAN := FALSE` de `CODE_INIT_IMPLICITE` (et d'`INIT_RECORD_A`, qui le transmet).
   - Les branches « valeur par défaut » (`FIELD_INIT /= TREE_VOID`) sont **sautées** : aucune expression par défaut n'est évaluée à l'élaboration d'un sous-type (effets de bord interdits).
   - Restent la branche « composant record » (discriminants de la contrainte écrits et contrôlés, récursion dans le même mode) et la cascade des variantes (variante active seule, comme décidé au lot 34).
   - Le parcours ne descend pas dans un composant tableau (ses bornes ne peuvent dépendre d'un discriminant que si le record est dynamique, donc hors de ce cas).
3. Garde de coût : `CONTROLER_COMPATIBILITE` n'émet rien si aucun composant de la base n'a de contrainte qui dépend d'un discriminant (fonction `A_CONTRAINTE_DEPENDANTE`, récursive dans les variantes). La plupart des sous-types de records de TLALOC n'émettront rien.
4. Sites : à côté de chaque objet d'essai du lot 34 (`CODE_CONSTRAINED_RECORD_DECL` pour les cas 2 et 5, désigné anonyme pour le cas 6, `CONTROLER_COMPOSANTS_RECORDS` pour le cas 4), plus l'élaboration du type tableau pour le cas 3 :
   - record dynamique : objet d'essai, comme aujourd'hui ;
   - record statique : `CONTROLER_COMPATIBILITE`.

Aucune retouche du frontal. Pas de changement de la LLIR.

## 4. Risques et mesure

- Le mode contrôles seuls ne doit jamais écrire hors du temporaire. Il n'écrit que des discriminants, aux déplacements de la base.
- Coût en taille : un temporaire et quelques contrôles par sous-type concerné, rien ailleurs (garde du point 3).
- Mesure prévue : c37213a/e, c37215a/e, c37214a, c37216a, plus les familles c37 et c38. Ensuite :
  - campagne complète sur T1m et T2 ;
  - témoins `eqder1` et `compat1` (nouveau : les cas 2 à 6, avec et sans exception, et un défaut à effet de bord **non** évalué) ;
  - point fixe.

## 5. Questions

- Variantes : on ne contrôle que la variante choisie par la contrainte, comme au lot 34 pour les objets. Le LRM 83 (3.7.2) parle des composants « qui dépendent d'un discriminant », sans distinguer les variantes ; ce choix est le même que celui des objets.
- Cas 7 (`NEW CONS (1)`) : à vérifier dans la mesure, rien de prévu a priori.
