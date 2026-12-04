# Agrégats tableau multidimensionnels en opérande (dette D6) — note de conception

*26 novembre 2026, après le lot 34. À valider avant de coder (lot 35 proposé).*

## Constat

- **27 TROU** « CODE_ARRAY_AGGREGATE_OPERAND agrégat multi-dimensions (info 1-dim, dette D6) » au lot 34 : c34005m/o,
  c34007g/i, c41101d, c41201d, c42007i, c43103b, c43204f/i, c43205a/c/g/i, c43206a, c43207a/b, c43209a, c43211a,
  c43212a, c43213a, c43214a/b/d, c46054a, c47009a, c62004a, c64109b. C'est la plus grosse famille de TROU hors
  génériques (devant les rep-clauses d'énumération, 15, et `CODE_SLICE`, 16).
- Formes vues dans les tests : `IF A /= ((1, 2), (3, 4))`, `P (((1, 2), (IDENT_INT (3), 4)))` (actuel d'un formel
  non contraint), `PR ((2 .. 9 => (CALC (H, 1) .. CALC (I, 8) => 2)))`, `X := IDENT (((1, 2, 3), (4, 5, 6)))`,
  `T'(X) /= (…)`.
- **Sonde** (prototype instrumenté, `protoO`) : dans tous ces cas, le type de l'agrégat (`SM_EXP_TYPE`) est le type
  **non contraint** `DN_ARRAY`, et aucune contrainte ne s'applique (`CONTRAINTE_APPLICABLE` faux), même quand
  l'autre opérande est d'un sous-type contraint. Les bornes doivent donc venir de l'agrégat lui-même (LRM 4.3.2),
  dimension par dimension.
- Ce qui existe :
  - `CODE_ARRAY_AGGREGATE_OPERAND` construit un doublet anonyme `{ données, info }` pour **une** dimension. Bornes :
    contexte contraint, intervalle, choix individuels (min, max), ou positionnel (`'FIRST` du sous-type d'indice,
    plus N − 1). Le remplissage passe par `CODE_AGGREGATE`.
  - `CODE_ARRAY_AGGREGATE` (remplissage) sait déjà N dimensions (`DIM_TBL`, `_FST_k`, `_LST_k`, `_LEN_k`,
    `_STR_k`). Pour un type `DN_ARRAY`, il prend les bornes dans l'agrégat (`FIRST_RANGE_FROM_AGG` en descendant par
    `FIRST_NESTED_AGGREGATE`). **Mais** pour une dimension positionnelle il retombe sur l'intervalle **entier** du
    sous-type d'indice (`ADD_INDEX_DIMENSION`), ce qui est faux (`INTEGER'FIRST .. INTEGER'LAST`).
  - Disposition du bloc info d'un tableau à N dimensions (`COMPILE_ARRAY_TYPE_DIMENSION`, la plus intérieure
    d'abord) : `SIZ__ | COMP_SIZ | FST_n | LST_n | SIZ_(n−1) | FST_(n−1) | LST_(n−1) | … | SIZ_1 | FST_1 | LST_1`,
    soit 28 octets pour 2 dimensions et 40 pour 3. C'est la disposition que lisent les consommateurs d'un doublet
    (formel non contraint, `'FIRST (k)`, indexation, égalité).

## Proposition

1. **Bornes de chaque dimension** (LRM 4.3.2), calculées dans `CODE_ARRAY_AGGREGATE_OPERAND` sur la chaîne des
   **premiers sous-agrégats** (dimension k : le premier sous-agrégat de profondeur k). On garde les quatre règles de
   la voie à une dimension :
   - contexte contraint : bornes `_FST_k` / `_LST_k` du contexte ;
   - choix intervalle : ses bornes ;
   - choix individuels : min et max ;
   - positionnel : `'FIRST` du sous-type d'indice k, plus N_k − 1.

   Les bornes sont rangées dans un bloc info anonyme à la disposition des types (ci-dessus), avec `SIZ_k`
   (taille d'une tranche en bits) et `SIZ__`. Les données sont allouées sur la co-pile : produit des longueurs
   × taille du composant.
2. **Remplissage** : `CODE_ARRAY_AGGREGATE` reçoit l'adresse du bloc info anonyme (généralisation du `DESC_LOC`
   actuel, qui ne sert qu'à la dimension 1) et y lit les bornes de **toutes** les dimensions au lieu de
   `DIM_TBL`. Le repli sur l'intervalle entier du sous-type d'indice disparaît pour ce chemin.
3. **Contrôles** (LRM 4.3.2(11)) : chaque sous-agrégat d'une dimension doit avoir les **mêmes bornes** que le
   premier, sinon CONSTRAINT_ERROR. Pour un agrégat non nul, chaque borne doit appartenir au sous-type d'indice. Ce
   sont précisément les sujets de c43205x à c43214x. À vérifier dans le prototype : ce que `CODE_ARRAY_AGGREGATE`
   contrôle déjà (`_EMIS_k`, `_CNT_k`). Le reste est ajouté au remplissage, puisque c'est lui qui parcourt les
   sous-agrégats.
4. **Ordre d'évaluation** : les bornes des choix non statiques (`CALC (H, 1) .. CALC (I, 8)`) sont évaluées une fois
   par sous-agrégat. Le premier sous-agrégat sert aux bornes, et ses expressions ne doivent pas être réévaluées au
   remplissage. Les tests c43207a/b comptent ces évaluations : on range les bornes du premier sous-agrégat dans des
   cellules, réutilisées par le remplissage.
5. **Hors lot** :
   - tableaux de records dynamiques multidimensionnels (TROU « lot 28 » existant) ;
   - `CODE_INDEXED` et `CODE_ATTRIBUTE` d'un **appel de fonction** multidimensionnel (deux autres garde-fous D6,
     hors de cette famille de TROU) ;
   - agrégat qualifié vide multidimensionnel (c52103s, bornes non fiables) : à revoir avec ce mécanisme.

## Mesure et découpage

Prototype sur `protoO` d'abord, mesuré sur les 27 tests (`lance --motif`), puis campagne complète T1m et T2,
témoin `agg2d1` (égalité, actuel non contraint, positionnel, nommé, intervalle dynamique, `others` en contexte
contraint, sous-agrégats de bornes différentes : CONSTRAINT_ERROR, compte d'évaluations).

**Questions de validation.**
- (a) Les bornes sont prises sur le premier sous-agrégat de chaque dimension, puis les autres sont contrôlés contre
  elles. Cette lecture de LRM 4.3.2 convient-elle ?
- (b) Le bloc info anonyme reprend la disposition des types (dimension intérieure d'abord), pour que tout
  consommateur de doublet le lise sans changement. D'accord ?
- (c) Un seul lot (opérandes multidimensionnels, contrôles compris), ou deux (construction puis contrôles) ?

**Validé (26 novembre)** : (a) et (b) acceptés ; deux lots, par prudence.

## Fait

**Lot 35 (construction)** : comme proposé, plus trois défauts préexistants de même nature, trouvés en route :
- égalité de tableaux multidimensionnels : longueur calculée sur la seule dimension 1, donc `BLKCMP` de la première
  ligne (`A = B` faux pour deux objets). Désormais produit des longueurs, longueurs égales dans chaque dimension, et
  deux tableaux nuls toujours égaux (Ada 83, c45264a) ;
- résultat de fonction multidimensionnel : le lieu-résultat déclarait un bloc info à une dimension et `return` en
  copiait 16 octets (dimension 1 perdue). Lieu-résultat à N dimensions, `return` copie `16 + 12 × (N − 1)` octets ;
  `F (X)'FIRST (K)` et `F (X) (I, J)` lisent bornes et pas par l'info du doublet, aux offsets du type du résultat
  (vaut aussi pour un résultat de sous-type contraint) ;
- agrégat qualifié multidimensionnel d'un type non contraint (`M'((1, 2), (3, 4))`) : routé vers la même procédure.

Sous-agrégats chaînes (`("AB", "CD")`) : positionnels de la longueur du littéral. Résultats : T1m 795 → 807, T2
798 → 810, 0 perdu, TROU 114 → 88 ; témoins `agg2d1`, `fonc2d1`.

**Lot 36 (contrôles)**, dans le remplissage (`CODE_ARRAY_AGGREGATE`), pour les seuls agrégats multidimensionnels :
- mêmes bornes pour tous les sous-agrégats d'une dimension : borne basse prise là où le remplissage l'évalue déjà,
  comparée à celle du premier sous-agrégat ; pas de contrôle avec `others` (bornes du contexte) ; un positionnel
  sans contrainte applicable a `S'FIRST` pour borne basse ;
- nombre de composants de chaque sous-agrégat, quand les longueurs sont sûres (bloc info anonyme ou type contraint) ;
- bornes d'un intervalle ou d'une valeur non nuls dans le sous-type d'indice ; positionnel trop long ;
- bornes du premier sous-agrégat d'un opérande évaluées une seule fois (`CHOIX_EVALUE`) ; bornes intérieures
  évaluées une fois quand l'intervalle extérieur est nul.

Résultats : T1m 807 → 812, T2 810 → 815 (c43207a/b, c43211a, c43212a/c), 0 perdu ; témoin `agg2d2`.

## Restes

- `(F .. G => (H .. I => J))` en affectation non nulle : `H .. I` évalués à chaque composant, une seule fois attendue
  (c43207c, cas C2) ;
- remplissage séquentiel : avec `others`, un choix nommé est écrit à la première place libre et non à son indice ;
- tableau de tableaux : pas de glissement d'un composant (c43213a) ; borne basse d'un sous-agrégat chaîne (c43214b) ;
- `return` vers un sous-type résultat contraint : les bornes du sous-type sont écrasées par celles de la valeur
  (c42007i ; LRM 5.8) ;
- composant dynamique multidimensionnel d'un record (c43103b), composant tableau multidimensionnel en ligne
  (c64109b).
