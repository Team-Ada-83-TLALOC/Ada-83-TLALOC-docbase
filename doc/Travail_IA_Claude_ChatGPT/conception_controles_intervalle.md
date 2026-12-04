# Contrôles d'intervalle manquants (lot 66) — note de conception

## 1. Constat

Le pilier CHECKS (contrôle de gamme `CONTROLES.CODE_RANGE_CHECK`) avait quatre trous, tous de la forme « CONSTRAINT_ERROR NOT RAISED » dans la campagne :

1. **Réels.** `CODE_RANGE_CHECK` s'arrête net pour tout type ni entier ni énumération : aucune conversion, affectation, passage de paramètre ni retour vers un sous-type flottant ou fixe contraint n'est contrôlé (LRM 3.5.7, 3.5.9, 4.6, 5.2, 6.4.1). Les déclarations d'objets flottants et fixes initialisés n'appellent même pas le contrôle.
2. **Sous-types anonymes des objets.** `X : T RANGE A .. B` : le nœud de sous-type n'a pas de patron (piège n° 80), le contrôle est élidé (c52005a à f, cb1003a, cb4001a…).
3. **Destinations composées.** L'affectation d'un scalaire à un composant (`R.C := V`), un élément (`T (I) := V`), un objet désigné (`A.all := V`) ou un nom développé (`P.Q := V`) passe par `STORE_VAL`, sans contrôle.
4. **Compatibilité des contraintes** (LRM 3.3.2, 3.5.7, 3.5.9) : `SUBTYPE S IS INT RANGE 0 .. 5` avec `INT` dans `1 .. 10`, `FL DIGITS 5` pour un `FL` de 4 chiffres, `FIX DELTA 0.25` pour un `FIX` de delta 0,5 : aucun CONSTRAINT_ERROR à l'élaboration.

Un défaut voisin se révèle dès que les flottants sont contrôlés : **`SUBTYPE S IS T` sans contrainte** (scalaire). Le nœud de sous-type est celui de `T` ; `CODE_SUBTYPE_DECL` écrasait son `CD_LEVEL` par le niveau de `S`. Dans une instance copiée (lot 64), `SUBTYPE SUB_T IS T` devient un sous-type de l'actuel, déclaré plus profond : les bornes de l'actuel étaient ensuite lues au mauvais niveau (cc3222a : faux CONSTRAINT_ERROR). C'est le défaut « SUBTYPE S IS T sans contrainte » de la passation.

## 2. Ce qui existe déjà

Les patrons des sous-types réels portent leurs bornes, élaborées par TYPES_DECLS par le même chemin statique / dynamique que les entiers : `FST`, `LST` (doubles IEEE pour un flottant, cellules `Q` ; représentants entiers pour un fixe, à la taille de l'objet). Les comparaisons existent dans le LLIR et les trois cibles : `FCLT`, `FCGT` (pile commune de 64 bits) ; `CLT`, `CGT` signés pour les représentants fixes.

## 3. Décisions

**3.1 Réels.** `CODE_RANGE_CHECK` accepte `DN_FLOAT` et `DN_FIXED`. Les bornes sont lues par `OPER_LOAD_STR` comme pour les entiers (`LQ` pour un flottant, la taille de l'objet pour un fixe) ; comparaison `FCLT` / `FCGT` pour un flottant, `CLT` / `CGT` pour un fixe. Les règles d'élision restent celles des entiers (sous-type = base, dont `FLOAT`, `LONG_FLOAT` et les formels `DIGITS <>` / `DELTA <>` des corps partagés). Les déclarations d'objets flottants et fixes initialisés appellent le contrôle (E-D1), comme les entiers.

**3.2 Sous-types anonymes des objets.** Pour `X : T RANGE A .. B` (contrainte d'intervalle **écrite** dans la déclaration, scalaire, hors corps générique partagé), `CODE_VC_NAME` élabore les bornes dans un patron minimal `_X__sta` (`FST`, `LST`, à la taille de l'objet), avant l'objet (LRM 3.3.1). Le nœud est noté dans une table de l'UTILS (`NOTER_SOUS_TYPE_ANONYME`) ; `CODE_RANGE_CHECK` y retrouve l'objet et lit `_X__sta` au niveau de `X`. On ne touche pas à `XD_SOURCE_NAME` du nœud (trop de lecteurs).
- Le critère « contrainte écrite » est indispensable : le premier sous-type d'un type dérivé (`TIME` de CALENDAR) a le même `XD_SOURCE_NAME` que sa base et serait pris pour anonyme, partagé par tous les objets de ce type.
- `A, B : T RANGE 1 .. F` : le nœud est partagé, la contrainte est évaluée pour chaque objet (LRM 3.2, c32001a) ; la note désigne le dernier objet élaboré.
- Hors unité (objet d'une spécification de paquetage affecté depuis une autre unité) : pas de note, contrôle élidé comme avant.

**3.3 Destinations composées.** `STORE_VAL` appelle `CODE_RANGE_CHECK` sur le sous-type de la destination (composant, élément, objet désigné, nom développé) avant le rangement. Composant de sous-type anonyme : élidé (pas de note).

**3.4 Compatibilité.** Après l'élaboration du patron d'un sous-type scalaire à contrainte d'intervalle écrite (déclaration de sous-type ou objet anonyme), `TYPES_DECLS.CODE_COMPATIBILITE_INTERVALLE` vérifie que l'intervalle, s'il n'est pas nul, est dans celui de la marque ; marque égale à sa base : pas de contrôle. `DIGITS` plus grand que celui de la marque, `DELTA` plus fin (comparaison exacte des rationnels) : statiques, `BRA STANDARD.ce_raise_` à l'élaboration. L'étiquette de l'intervalle nul n'est prise que si le contrôle est émis (la numérotation des étiquettes du corps de STANDARD est figée : `CONCAT_STRING_L8`).

**3.5 `SUBTYPE S IS T` scalaire sans contrainte.** `CODE_SUBTYPE_DECL` rend au nœud partagé son `CD_LEVEL` après l'élaboration du patron `_S`. `S'FIRST` lit `_S` : son niveau est noté dans une table (`NOTER_NIVEAU_SOUS_TYPE`, `subtype_id` n'a pas d'attribut `CD_LEVEL`) et `CODE_SCALAR_SUBTYPE_FIRST_LAST` le prend quand le nœud n'est pas celui de `S`.

## 4. Hors du lot

- Composants de record ou de tableau à contrainte anonyme (le patron devrait vivre dans celui du type composite).
- Contraintes d'indice et de discriminant (compatibilité, 3.6.1, 3.7.2) : chantiers distincts.
- Débordement des opérations flottantes (NUMERIC_ERROR sur infini).
- Opérateurs d'un type fixe appelés par nom développé (`P."="`, c41324a) : défaut préexistant, que le contrôle révèle (FAILED devient EXEC_EXCEPTION).

## 5. Mesures (T1, campagne complète)

La note a été écrite après un prototype de mesure (règle des lots : prototype non livré permis avant validation) ; elle est soumise avec le lot.

| étape | PASSED | perdus |
|---|---|---|
| lot 65 | 1177 | — |
| 3.1 réels + 3.5 | 1184 | 0 |
| + 3.2, 3.3 | 1209 | 0 |
| + 3.4 (lot livré) | 1214 | 0 |
