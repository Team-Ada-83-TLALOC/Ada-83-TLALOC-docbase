# Lot 87 : test d'élaboration omis, accès nuls implicites, 'VALUE, compatibilité des intervalles, discriminants (note de conception et de réalisation)

*4 décembre 2026. Étape 2 du plan (contrôles absents), après le lot 86 validé. Consignes : passer les tests d'abord ; contrôler là où la sûreté l'exige ; omettre un test quand on prouve qu'il est inutile.*

## 1. Point de départ

Après le lot 86 : 1 479 PASSED, 175 tests restants sur 1 654 applicables. Le lot commence par l'omission du test d'élaboration annoncée au lot 86 (§ 2). Il traite ensuite les grappes de FAILED du chapitre 3 :

- initialisation implicite des composants d'accès (§ 3) ;
- `'VALUE` et `'WIDTH` des entiers (§ 4) ;
- compatibilité des intervalles discrets (§ 5) ;
- valeurs de discriminant (§ 6).

## 2. Test d'élaboration omis quand il est inutile (LRM 3.9)

Le lot 85 pose un drapeau par sous-programme déclaré avant son corps, testé à l'entrée du corps. Le test ne sert que si un appel peut précéder l'élaboration du corps.

**Règle (cas A).** Dans une même liste d'éléments déclaratifs, une déclaration de sous-programme est suivie de son corps, et rien d'élaborable ne les sépare. Entre les deux, on admet seulement d'autres corps de sous-programme, d'autres déclarations de sous-programme, des pragmas, des clauses `use` et des déclarations génériques. Aucun de ces éléments n'exécute de code à l'élaboration. Aucun appel ne peut donc atteindre le corps avant qu'il soit élaboré.

**Réalisation.**

- `CODI.ELABORATION_SANS_TEST( ITEM_S )` parcourt la liste et range ces déclarations dans une table, `SANS_TEST`. Les instanciations et les renommages sont exclus.
- `CODE_ITEM_S` l'appelle avant son parcours.
- `DRAPEAU_ELABORATION` rend `""` pour une déclaration de la table : ni drapeau, ni test.

**Effet sur TLALOC.** Sur les sources du lot 86, les drapeaux passent de 1 165 à 1 087 (−78), et les tests d'entrée de 1 156 à 1 078. Sources du lot 87 : 1 090 drapeaux, 1 081 tests.

**Cas B, écarté.** Une spécification de paquetage imbriquée, dont le corps est une souche compilée à part. L'absence d'appel n'est pas prouvable dans une seule unité : le test reste.

## 3. Composants d'accès initialisés à `null` (LRM 3.2.1)

Un objet d'accès était mis à `null`. Un composant d'accès, de record ou de tableau, gardait le contenu de la pile (c38005a/b/c).

- `LISTE_A_INIT` et `INIT_UN` (`A_INIT_IMPLICITE`) : un composant d'accès non dynamique, sans clause de représentation, reçoit `LI 0` et un store.
- `A_INIT_IMPLICITE_TYPE` et `CODE_INIT_IMPLICITE_TABLEAU` : un tableau contraint de composants d'accès est rempli de zéros.
- `TAILLE_STATIQUE` rend `ADDR_SIZE` pour un type d'accès. Sans cela, le pas de la boucle de remplissage était inconnu et l'expanseur plantait.

## 4. `'VALUE` et `'WIDTH` des entiers (LRM 3.5.5)

**`'VALUE`.** La primitive cachée `STANDARD.INTEGER_VALUE` ne lisait que des chiffres décimaux. Elle suit maintenant la syntaxe d'un littéral entier (LRM 2.4) :

- blancs de tête et de queue, un signe optionnel ;
- littéral basé de base 2 à 16, délimité par `#` ou par `:` (LRM 2.10), avec le même délimiteur aux deux bouts ;
- exposant `E` ou `e`, sans signe moins, multiplicateur de la base ;
- soulignés seulement entre deux chiffres.

Toute autre forme, et tout débordement de `LONG_INTEGER`, lève `CONSTRAINT_ERROR`. Le résultat est du type de base : pas de contrôle du sous-type (c35503c/e).

**`'WIDTH`.** Pour un sous-type entier à bornes dynamiques, la largeur venait de la taille du type. Une primitive nouvelle, `STANDARD.INTEGER_WIDTH( LO, HI )`, déclarée en fin de liste (étiquette `L11`), rend la plus longue image des deux bornes, ou 0 pour un intervalle nul. `CODE_WIDTH` l'appelle pour un vrai sous-type. `INTEGER` et les types sans intervalle gardent l'ancien calcul (c35503b, cc1221b).

Le runtime reste compilable par le T2 du lot 86 (règle d'amorçage). `T_a` le compile et se recompile en `T_b` = T2t.

## 5. Compatibilité des intervalles discrets (LRM 3.3.2, 3.6.1)

Un intervalle écrit `MARQUE RANGE L .. R`, non nul, doit avoir ses bornes dans `MARQUE`. Une contrainte d'indice non nulle doit avoir ses bornes dans le sous-type d'indice. Le contrôle existait pour un sous-type et un objet scalaire (lot 66), pas ailleurs (c36104a/b, c36172a/b, c36301a).

**Le cœur.** `TYPES_DECLS.CODE_COMPATIBILITE_BORNES( TYPE_SPEC, MARQUE, CHARGE, FST_ADR, LST_ADR )` reprend le corps de `CODE_COMPATIBILITE_INTERVALLE` avec des bornes à des adresses données. Il garde les filtres du lot 66 (marque égale à sa base, marque sans patron propre), et en ajoute un : un formel discret `(<>)`, sans littéraux connus, n'est pas contrôlé (cc3408c). `CODE_COMPATIBILITE_INTERVALLE` l'appelle avec le patron `NOM`.

**Les sites.**

- **Dimension de tableau** (`COMPILE_ARRAY_TYPE_DIMENSION`), une fois les bornes rangées dans `_FST_k` et `_LST_k` :
  - contre le sous-type d'indice de la base (`SM_INDEX_S`). Bornes et sous-type statiques : décidé à la compilation (`BRA ce_raise_` ou rien) ;
  - puis contre la marque écrite, si elle diffère (`DECLARATIONS.CONTROLER_INTERVALLE_DISCRET`) ;
  - un indice de plus de 32 bits n'est pas contrôlé : les bornes sont rangées sur 32 bits (c36303a) ;
  - le rang de la dimension est pris à l'entrée (`MA_DIM`) : `DIM_NBR` avance dans la récursion (c41107a, tableau à deux dimensions).
- **Boucle `FOR`** (`CODE_LOOP`) : bornes du compteur et de la limite.
- **Choix d'agrégat et tranche** : ces chemins relisent l'intervalle. Le contrôle est fait en tête, bornes évaluées dans deux temporaires (`CONTROLER_DISCRET_IMMEDIAT`), ou décidé à la compilation si tout est statique. Pour les agrégats, `AGREGATS.CONTROLER_CHOIX_DISCRETS` lit la liste **source** (`AS_GENERAL_ASSOC_S`) : AGGRESO remplace un choix statique par son intervalle dans la liste normalisée, et la marque n'y est plus.

**Contrainte source perdue.** Trois chemins ne transmettaient pas la contrainte écrite à `PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC`. Les bornes étaient prises au sous-type d'indice anonyme, sans marque :

- `CODE_CONSTRAINED_ARRAY_DECL` testait `TYPE_DECL.TY = DN_CONSTRAINED_ARRAY_DEF`, jamais vrai : c'est la définition qui a cette espèce. Corrigé, et le type dérivé `NEW T (MARQUE RANGE L .. R)` est ajouté ;
- le désigné d'un type d'accès contraint (`TYPE P IS ACCESS T (…)`) : `ELABORER_PATRON` reçoit un paramètre `CONTRAINTE`.

**Objet `X : T RANGE A'RANGE`.** Le patron `_X__sta` n'était élaboré que pour une contrainte `DN_RANGE`. Il l'est aussi pour `DN_RANGE_ATTRIBUTE` (c36204c).

## 6. Valeurs de discriminant (LRM 3.7.2)

`CONTROLER_COMPATIBILITE` (lot 49) ne contrôlait rien sans objet d'essai : base sans contrainte dépendante, record dynamique ou représenté, taille encore inconnue. Dans ces cas, une procédure locale `VALEURS_SEULES` contrôle chaque valeur contre le sous-type de son discriminant. Valeur et sous-type statiques : décidé à la compilation.

Sites ajoutés :

- composant d'un type tableau non contraint (`CODE_UNCONSTRAINED_ARRAY_DECL`) ;
- composant de tableau contraint, aussi dynamique ou de taille inconnue ;
- composant d'accès contraint anonyme : `CONTROLER_COMPATIBILITE` descend au désigné ;
- objet d'un sous-type d'accès contraint écrit (`X : P (E)`).

Gagnés : c37211a/b/c.

**Non couvert.** Le frontal perd la contrainte d'un sous-type d'accès anonyme en composant (`ARRAY (…) OF ACC (E)`, c37211e) et en objet : le type devient `ACC`. Le contrôle des deux derniers sites ne voit donc rien. Il faudra garder la contrainte dans le frontal.

## 7. Mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_87c`, référence `camp_86k`) | 1 479 → **1 496** (+17), 0 perdu |
| Campagne T2 (`camp_87ct2`, référence `camp_86kt2`) | 1 479 → **1 496** (+17), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| EXEC_EXCEPTION | 6 (inchangé) |
| Point fixe T2 = T3 | 10 484 504 octets |
| Mêmes sources, deux compilateurs (T2 du lot 86) | `T_b` = T2t ; `T_a` (10 480 472) ≠ T2t : sans les contrôles et les initialisations neufs, avec les 75 drapeaux omis |
| fasmg `-p50` | 10 493 672 octets, 22 passes |
| Témoins | 161 (+ 4), tous passent avec T1 et T2 |

Gagnés : c34002a, c35503b, c35503c, c35503e, c36104a, c36104b, c36172a, c36172b, c36204c, c36301a, c37211a, c37211b, c37211c, c38005a, c38005b, c38005c, cc1221b.

Une première campagne a perdu 12 tests, tous corrigés avant livraison :

- rang de dimension faux (c41107a et 9 autres) ;
- `SINTEGER'WIDTH` d'un sous-type sans contrainte (c35503a) ;
- indice de 64 bits (c36303a) ;
- formel discret (cc3408c).

## 8. Suite

- **Contrainte d'accès anonyme** gardée par le frontal (c37211e).
- **Composants scalaires de record à intervalle dynamique** (`C : INTEGER RANGE L .. R`) : ni l'affectation ni l'agrégat ne contrôlent (c37005a). Il faut un patron porté, comme `_T__comp` pour les tableaux (lot 83).
- **Discriminants restants** : c37008a/c, c37209b, c32113a, c37210a ; contrainte dépendante d'un type incomplet (c37214a, c37216a) ; objets multiples (c32001c/d/e, c37003a).
- **Grappe du chapitre 4** (44 FAILED au lot 86), à lister.
