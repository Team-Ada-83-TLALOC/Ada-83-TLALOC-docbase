# Composants dynamiques multidimensionnels (fin de la dette D6) — note de conception

*29 novembre 2026. Validée le jour même : (a) et (b) acceptés. Appliquée au lot 55.*

## Constat

Deux tests restent dans la dette D6. Ils bloquent au même endroit : le **descripteur** d'un composant dynamique de record (option B) n'a qu'une dimension.

- **c43103b** : `U : A2 (1 .. D, E .. 3)`, composant à deux dimensions dont les bornes dépendent des discriminants `D` et `E`. TROU « CODE_RECORD_DECL composant dynamique multi-dimensions (descripteur 1-dim) », dans `CHAMPS_REGULIERS`.
- **c43204e** : composants de types tableaux **nommés** à bornes dynamiques (`RA12 : ARR12`, `RA22 : ARR22`, …), avec des agrégats `others` comme valeurs implicites. `MARQUER_LES_REGULIERS` marque `RA12` et `RA13` comme composants réguliers (bornes élaborées au type), mais pas `RA22`, `RA23`, `RA24`, parce qu'il se limite à une dimension. Ces composants tombent alors dans le TROU « CHAMPS_REGULIERS : offset non statique ».

Le descripteur actuel est `SIZ | COMP_SIZ | FST_1 | LST_1 | OFS` (20 octets). Ses quatre premiers mots ont la disposition d'un **bloc info à une dimension**. C'est pourquoi `CODE_DOUBLET_DYNAMIQUE` peut fabriquer un doublet `{ @données, @descripteur }` que tous les consommateurs de doublets lisent sans rien savoir des records dynamiques (formel non contraint, `'FIRST`, indexation, égalité).

## Proposition

1. **Descripteur à N dimensions = bloc info du type tableau, suivi de `OFS`.** On reprend la disposition des types (`COMPILE_ARRAY_TYPE_DIMENSION`, la dimension intérieure d'abord) :

   `SIZ | COMP_SIZ | FST_N | LST_N | SIZ_(N−1) | FST_(N−1) | LST_(N−1) | … | SIZ_1 | FST_1 | LST_1 | OFS`

   Taille : 8 + 12 N octets, soit 20 pour N = 1 (inchangé), 32 pour N = 2, 44 pour N = 3. Le doublet `{ @données, @descripteur }` reste donc lisible par tout consommateur, à N dimensions, comme au lot 35 pour les agrégats.

2. **Déplacements calculés.** Dans `CODI`, à côté des constantes actuelles, des fonctions de N : `DESC_FST (K, N)`, `DESC_LST (K, N)`, `DESC_SIZ_DIM (K, N)`, `DESC_OFS_N (N)`, `DESC_TAILLE_N (N)`. Pour N = 1, elles rendent exactement les constantes actuelles. TLALOC n'a aucun tableau multidimensionnel : son code généré ne change pas, et le point fixe le vérifiera (« mêmes sources, deux compilateurs », comme au lot 53).

3. **Sites à étendre** (environ 25 lectures et écritures des constantes `DESC_*`) :
   - `CHAMPS_REGULIERS` : `STATOFS` de `DESC_TAILLE_N (N)`, TROU retiré. `MARQUER_LES_REGULIERS` : restriction à une dimension levée ;
   - `CODE_INIT_DESCRIPTEURS` : bornes de chaque dimension (discriminant ou borne élaborée au type, lot 34 ; patron du sous-type nommé pour un composant régulier), contrôle LRM 3.6.1 par dimension, `SIZ_k` de chaque tranche, `SIZ` total, puis `OFS` ;
   - `CODE_TAILLE_MAX` (record mutable : taille maximale), par produit des longueurs maximales ;
   - lectures de bornes : `CODE_INDEXED` (`PUT_INFO_DIRECT`, voie `DESC_DYN` : `_FST_k`, `_LST_k`, `_SIZ_k`), attributs `R.U'FIRST (K)`, `'LAST (K)`, `'LENGTH (K)` ;
   - agrégat écrit dans le composant (valeur implicite, agrégat de record) : `COMPUTE_DYNAMIC_DIMS` lit **toutes** les dimensions dans le descripteur (`DESC_LOC`), au lieu de la seule première ;
   - égalité de records (`CODE_RECORD_EQUALITY`, comparaison composant par composant) et copie : longueur en octets = `SIZ` du descripteur, déjà le produit des longueurs.

4. **Contrôle d'un agrégat de record** (LRM 4.3.1, c43103b cas 3 à 5). La valeur d'un composant tableau doit **appartenir** au sous-type du composant, donc avoir les mêmes bornes, sans glissement. Le cas 2 passe parce qu'un sous-agrégat positionnel prend les bornes de la contrainte applicable (LRM 4.3.2). Les cas 3 à 5 lèvent CONSTRAINT_ERROR : bornes nommées différentes, y compris pour une dimension intérieure sous une dimension extérieure nulle. C'est la même règle que celle du lot 52 pour les tableaux de tableaux (`CONTROLE_SOUS_AGREGAT`). Il faut vérifier sur le prototype ce que fait déjà la voie des composants dynamiques à une dimension.

5. **Hors lot** : tableau de records dynamiques multidimensionnel (TROU du lot 28) ; composant d'accès à tableau multidimensionnel.

## Principe des deux mondes

Le descripteur est de l'information de patron placée dans les données, ce que l'on tolère depuis l'option B. On ne déplace rien : on lui donne seulement la disposition à N dimensions du patron d'un type tableau, pour que les lecteurs de patrons n'aient pas à le distinguer.

## Mesure

Prototype, puis les deux tests visés, puis campagnes complètes T1m et T2, point fixe et « mêmes sources, deux compilateurs ». Nouveau témoin `recdyn2d1` :
- composant à deux dimensions dépendant de discriminants : bornes, valeurs implicites, agrégat de record, égalité, affectation de record, indexation `R.U (I, J)`, formel non contraint ;
- composant régulier à deux dimensions (type nommé à bornes dynamiques), avec un composant qui le suit (déplacement non statique) ;
- CONSTRAINT_ERROR : bornes d'agrégat différentes, intervalle hors du sous-type d'indice.

## Questions de validation

- (a) Le descripteur reprend la disposition des patrons à N dimensions, suivie de `OFS`. D'accord ?
- (b) Un seul lot pour c43103b et c43204e, puisqu'ils partagent le même cœur ?
- (c) On fait ce lot avant la partie B (c52008b), ou après ?

## Réalisation (lot 55)

Livré comme **lot 55** (`lot55.patch`, `lot55_blocs.md`), après les lots 53 et 54 :
- descripteur à N dimensions comme proposé (fonctions `DESC_DIMS`, `DESC_FST`, `DESC_LST`, `DESC_SIZ_K`, `DESC_OFS_N`, `DESC_TAILLE_N` dans `UTILS`) ; pour N = 1, les déplacements sont ceux d'avant ;
- bornes élaborées au type (lot 34) par dimension : `__BF_C` / `__BL_C` pour la première, `__BF<K>_C` / `__BL<K>_C` au-delà (`NOM_BORNE_ELABOREE`) ;
- `UN_COMPOSANT` réécrit : bornes et contrôle LRM 3.6.1 par dimension, `SIZ_k` de chaque tranche, `SIZ` total, `OFS` ;
- lecteurs : `CODE_INDEXED` (champs `_FST_k`, `_LST_k`, `_SIZ_k` du descripteur), `'FIRST (K)`, `'LAST (K)`, `'LENGTH (K)`, `'RANGE (K)`, égalité de records, remplissage d'un agrégat (`COMPUTE_DYNAMIC_DIMS`, toutes les dimensions) ;
- point 4 de la proposition : `CONTROLE_APPARTENANCE`, pour un agrégat tableau qui est la valeur d'un composant dynamique **dans un agrégat de record**. Les choix sont évalués une fois (`PRE_EVALUER` du lot 53, relus par le remplissage), puis chaque dimension nommée sans `others` doit avoir les bornes du descripteur. Les valeurs implicites et les affectations gardent le glissement ;
- c43204e demandait en plus l'opérande composant inline d'**une** dimension à bornes non ré-émissibles (`ARR11`, bornes `-3 .. 3`) : il prend la voie du lot 53 (info élaborée du sous-type nommé), qui levait PROGRAM_ERROR.

Résultats : T1m et T2 977 → 979 (c43103b, c43204e), 0 perdu, TROU 84 → 82. Point fixe 9 698 792 octets (+48 120) ; mêmes sources compilées par le compilateur du lot 54 et par celui-ci : même T2 octet pour octet. Témoins : 96 avec T1 et T2 (nouveau `recdyn2d1`).

Limite connue : la taille maximale d'un record mutable à composant 2-D de très grandes bornes est calculée en bits sur 64 bits ; au-delà, on obtient NUMERIC_ERROR (débordement de `MUL`, lot 46) au lieu de STORAGE_ERROR.

Ordre : la question (c) est arrivée après coup. La partie B (c52008b) était déjà livrée comme lot 54, et le lot 55 s'applique après elle.
