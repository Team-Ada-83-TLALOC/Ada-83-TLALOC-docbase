# Lot 90 : clauses de représentation, chapitre 13 (note de conception et de réalisation)

*4 décembre 2026. Famille la plus nombreuse restant après le lot 89 : les clauses de représentation du chapitre 13 (21 tests, dont 18 plantages). Prototype mesuré livré avec la note, à valider.*

## 1. Clause de record « alignée » (LRM 13.4)

Jusqu'ici, un record à clause de représentation suivait le seul **modèle compact** de `REPRESENTED_ITEMS` : tout le record tient dans un mot de 64 bits au plus, lu et écrit par champs de bits (`UBFX`, `BFI`). C'est le modèle de `TREE` dans TLALOC. Il refuse un octet non nul (`byte_offset non nul non gere`) et un record de plus de 64 bits (`representation trop generale`). Or les tests posent presque tous les composants à des octets entiers : `I1 AT 0`, `B1 AT 1 * UNITS_PER_INTEGER`, etc.

**Modèle neuf : la clause alignée.** `REPRESENTED_ITEMS.EST_REP_ALIGNEE( T )` est vrai si :

- chaque composant de la clause commence au bit 0 de son octet ;
- l'un au moins a un octet non nul (le modèle compact garde les autres, donc TLALOC) ;
- le record est `EST_ELEMENTAIRE` : pas de partie variante, composants et discriminants scalaires ou accès.

Un tel record suit la **disposition ordinaire** (`STATOFS`), aux octets de la clause. `TYPES_DECLS.DISPOSITION_ALIGNEE` pose les composants de la clause par octets croissants, et bouche les trous par des `__BOURRE<k>` d'alignement 1. Les composants hors clause viennent ensuite, à leur alignement ordinaire. Deux composants dont les octets se chevauchent donnent un TROU : la clause n'est pas prise en charge.

- `HAS_RECORD_REP` désigne désormais le seul modèle compact. Un record aligné passe donc partout par les chemins ordinaires, sans code neuf : agrégats, affectation, égalité, paramètres. `HAS_COMPONENT_REP` est faux pour ses composants.
- La présence brute d'une clause s'écrit `A_CLAUSE_RECORD`.
- `STATIC_RECORD_SIZE_BITS` rend la taille de la disposition alignée.
- `'POSITION`, `'FIRST_BIT` et `'LAST_BIT` lisent la clause du **type du préfixe** (`COMPOSANT_DANS_CLAUSE`, recherche par nom). Un type dérivé à clause propre a ainsi ses valeurs à lui (cd4051b).
- Le nœud d'alignement d'une clause de record existe toujours. Sans `at mod`, son expression est vide : `CODE_RECORD_REP` ne la prend plus pour un `at mod` non statique, ce qui faisait 9 TROU.

## 2. Changement de représentation (LRM 13.6)

Une conversion entre un dérivé et son parent était l'identité sur le doublet, faux si leurs dispositions diffèrent. La représentation effective d'un type est sa clause, sinon celle de son parent (la dérivation recopie la clause : on compare donc composant par composant, et pas par nœud).

Si deux représentations diffèrent :

- les deux records ne sont pas compacts, et sont alignés ou sans clause, élémentaires : copie composant par composant, des déplacements de la source vers ceux de la cible, dans un objet du cadre (`CHG_<n>_dat`) avec son doublet. Le contrôle de contrainte se fait ensuite, sur la copie (c46051c) ;
- autrement : TROU, plutôt qu'une identité fausse.

La première version comparait les nœuds de clause : elle refusait `DEFINTERP_TYPE (T)` dans `set_util`, `DEFINTERP_TYPE` étant dérivé de `TREE`. L'autocompilation l'a montré.

## 3. Clause `'SIZE` (LRM 13.2)

- **Vue partielle.** Le frontal posait `CD_IMPL_SIZE` sur la vue privée ou incomplète, qui n'a pas cet attribut (plantage de `RESOLVE_LENGTH_REP`, 5 tests). Il le pose maintenant sur la **vue complète**, même quand le type du préfixe n'est pas scalaire. cd1009h passait par hasard (16 = `INTEGER'SIZE / 2`, la taille naturelle).
- **Conversion non contrôlée vers un scalaire à `'SIZE` réduit.** La valeur est portée par ses `T'SIZE` bits. Après le chargement, on extrait le champ `0 .. T'SIZE - 1` (`EXTRAIRE_TAILLE`) :
  - avec signe si la borne basse du **sous-type** est négative ;
  - sans signe sinon, ou pour une énumération.

  Cela ne s'applique qu'à une taille non multiple de l'octet, c'est-à-dire une taille venue d'une clause : les tailles naturelles sont 8, 16, 32 ou 64. Il s'agit de `LENGTH_CHECK` de l'ACVC (cd1009a, cd1009i).
- **Résultat scalaire d'une conversion non contrôlée.** Il est rangé en **cellule entière** (`SQ`), puisque l'appelant lit la cellule en 64 bits : `-7` rangé sur un octet se relisait 249. C'est le seul changement de génération que voit TLALOC (§ 7).

## 4. Collection à `'STORAGE_SIZE` (LRM 13.2, 4.8)

Un type d'accès à clause `T'STORAGE_SIZE` a un compteur `COLL__` dans l'espace de son patron, mis à 0 par `CODE_ACCESS_DECL`. Tout allocateur passe par `ALLOCATEURS.ALLOUER`, qui précède `HEAP_ALLOC` :

1. la taille demandée (au sommet de pile) s'ajoute au compteur ;
2. au-delà de la valeur de la clause, évaluée à l'emploi comme `'STORAGE_SIZE`, l'allocateur lève `STORAGE_ERROR`.

La collection est celle du type à clause ou de son ancêtre : un dérivé la partage. Le type d'accès de l'allocateur en cours est noté par `CODE_QUALIFIED_ALLOCATOR` et `CODE_SUBTYPE_ALLOCATOR`, qui le sauvent et le rétablissent autour du corps (allocateurs emboîtés). Sans clause, rien ne change (cd7205c).

## 5. Instance déclarée dans une spécification générique

`PROCEDURE CHECK_1 IS NEW ENUM_CHECK (HUE, INT1)` dans la spécification d'un paquetage générique (cd3014f, cd3015e/f/k). Le corps de cette instance (`XD_BODY`) a été copié quand la spécification était analysée. Il n'appartient à aucun corps générique. La copie de la spécification par `PACKAGE P IS NEW GENPACK` le rencontrait donc comme nœud interdit (`NOEUD INVALIDE EN COPIE GENERIQUE DN_SUBPROGRAM_BODY`). Une instance du *corps* générique, elle, est copiée avec lui : ses nœuds font partie de l'intervalle sémantique du corps (lot 77).

- `GEN_SUBS.INSTANCE_A_RECOPIER` reconnaît le cas : corps d'instance qui n'est pas un nœud propre à la copie en cours. `REPLACE_SOURCE_NAME` vide alors le `XD_BODY` de la copie avant d'en substituer les attributs.
- `GEN_SUBS.RECOPIER_INSTANCE` refait ensuite le corps, par `FAIRE_COPIE` sur la fiche du générique. Sa table vient de celle de l'instance d'origine (`INSTANCES`), dont on retire les nœuds propres au corps du générique (ils seront recopiés). Chaque image y est reprise par la table de la copie en cours, comme le fait `SUIVRE_MODELES_EN_ATTENTE` : l'actuel `HUE` devient `P.HUE`, les nœuds de la spécification d'instance deviennent leurs copies, et le générique a pour image la nouvelle instance.

## 6. Ce qui reste du chapitre 13

Tous les tests `cd` à verdict passent, sauf ceux de tasking, les retirés et cd7101g (rejet légitime). Limites connues du modèle :

- clause à champs de bits hors du mot unique (composant à un bit non nul d'un octet, record de plus de 64 bits) : TROU ;
- changement de représentation d'un record compact, à variantes ou à composants composites : TROU ;
- `PRAGMA PACK` sans effet (les tableaux de booléens restent à un octet par élément).

## 7. Mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_90c`, référence `camp_89e`) | 1 537 → **1 559** (+22), 0 perdu |
| Campagne T2 (`camp_90ct2`, référence `camp_89et2`) | 1 537 → **1 559** (+22), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Témoins | 172 (+ 4), tous passent avec T1 et T2 |
| Point fixe T2 = T3 | 10 945 232 octets (+1,1 %, code ajouté) |
| Mêmes sources, deux compilateurs (T2 du lot 89) | `T_b` = T2t ; `T_a` ≠ T2t, même taille : une seule différence de `.FINC`, `SD` → `SQ` du résultat d'une conversion non contrôlée dans `IDL-IDL_MAN` (§ 3) |
| fasmg `-p50` | 10 954 808 octets, 22 passes |
| `ADA__LIB.CTL` | `T` 32 558 → 32 657 après une compilation de TLALOC (≤ 32 767) |

Gagnés :

- cd1009a, cd1009h, cd1009i, cd1009o, cd1009p, cd1009q : `'SIZE` ;
- cd1009n, cd1009x, cd1009y, cd1009z, cd4041a, cd4051a, cd4051b, cd4051c, cd4061a, cd7204c : clauses de record ;
- cd3014f, cd3015e, cd3015f, cd3015k : instance dans une spécification générique ;
- cd7205c : collection ;
- c46051c : changement de représentation.

## 8. Suite

95 tests à verdict restent hors tasking. Par familles :

- c37 : discriminants, 11 ;
- c34 : types dérivés, 10 ;
- c43 : agrégats, 8 ;
- c35, c32 : 6 chacune ;
- c96, c45 : 5 chacune.

La plus nombreuse est celle des discriminants (c37), avec les restes du § 6 de la passation : c37005a, c37008c, c37209b, c37213l, c37214a, c37216a, c37003a.
