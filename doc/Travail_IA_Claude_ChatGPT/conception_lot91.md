# Lot 91 : discriminants et contraintes des composants (note de conception et de réalisation)

*4 décembre 2026. Famille la plus nombreuse après le lot 90 : les discriminants (c37, 11 tests). Les mêmes mécanismes règlent aussi c32113a, c35003a et c35003b. Prototype mesuré livré avec la note, à valider.*

## 1. Affectation à un objet contraint à discriminants (LRM 5.2, 3.7.2)

Le contrôle des discriminants à l'affectation (`COPIE_RECORD_CONTROLEE`, lot 34) manquait dans deux cas :

- **élément de tableau** `A (I) := V`, quand le sous-type composant est contraint (c37207a). `DESTINATION_INDEXED` garde maintenant l'information « contraint » avant de passer à la base ;
- **objet renommé dont l'objet d'origine est contraint**, en particulier un formel générique `in out` dont l'actuel est contraint (c37208b). Le sous-type de contrôle remonte la chaîne de renommages (`SOUS_TYPE_CONTROLE`, lot 67).

## 2. `'CONSTRAINED` d'un formel transmis (LRM 3.7.4, 6.2)

- **Composant sélectionné d'un sous-type contraint passé en paramètre**, `PROC1 (REC_COMP_C.COMP, …)`. C'était un TROU (« SELARG … vue record contrainte »). Ce cas suit désormais le même chemin que l'élément indexé (`WRAP_COMPOSITE_ACTUAL_DOUBLET`, patron contraint anonyme).
- **Formel `out` / `in out` d'un sous-type contraint, passé à son tour à un formel non contraint.** Il est contraint quel que soit son propre actuel. Un doublet neuf lui est donc construit, avec un patron contraint (c37405a). Avant, l'adresse reçue était propagée telle quelle, et un actuel non contraint restait non contraint.

## 3. Valeur initiale d'un objet contraint (LRM 3.2.1)

- **Agrégat initial d'un objet de sous-type record contraint** : les discriminants sont contrôlés après construction (`CODE_RECORD_CONSTRAINT_CHECK`), constante ou variable, record statique ou dynamique (c37209b). Le contrôle n'est émis que pour un sous-type contraint (`SOUS_TYPE_RECORD_CONTRAINT`). Une première version émettait un `LA`/`DROP` vide pour chaque record initialisé, y compris dans TLALOC.
- **Défaut révélé.** L'agrégat d'un objet de sous-type contraint d'un type **privé** n'était pas construit : `CODE_AGGREGATE_CTX` ne prenait pas la vue complète de la base du sous-type contraint. L'objet restait à zéro (constante différée `PRA1 : CONSTANT PRIVAS := (D => 1)`, c32113a).

## 4. Valeur par défaut d'un composant tableau (LRM 3.7)

- **Pas de glissement.** La valeur par défaut d'un composant doit appartenir à son sous-type : ses bornes doivent être celles du sous-type, et non seulement de même longueur (c37008c). Deux nouvelles options :
  - `CODE_COPIE_TABLEAU( …, SANS_GLISSEMENT => TRUE )` compare les bornes basses en plus des longueurs ;
  - `CODE_VALEUR_COMPOSANT_DYNAMIQUE( …, SANS_GLISSEMENT => TRUE )`, pour un composant dont les bornes dépendent d'un discriminant, compare les deux bornes de chaque dimension à celles du descripteur.
- **Défaut révélé.** Un composant de sous-type tableau anonyme (`S : STRING (2 .. 4) := C`) recevait sa valeur par défaut comme un scalaire : l'adresse de la valeur était rangée dans les huit premiers octets. Il est maintenant copié par son bloc local `_<comp>__type`.

## 5. Composant scalaire à intervalle dynamique (LRM 3.7, 3.3.2)

`C : INTEGER RANGE L .. R` dans un record : la contrainte n'était pas contrôlée quand ses bornes sont dynamiques (lot 89, § 5). `CODE_RECORD_DECL` élabore maintenant, avec le type, un patron `_<REC>__<C>__sta` (FST, LST), noté comme le `_X__sta` d'un objet (lot 66). `CODE_RANGE_CHECK` le lit pour l'affectation, l'agrégat et la valeur par défaut (c37005a).

- Il y a une évaluation par composant : `A, B : T RANGE L .. F ()` appelle `F` deux fois (c37003a).
- Le nœud de sous-type est partagé entre `A` et `B`, donc la note désigne le dernier composant. Le contrôle de `A` lit les bornes de `B`. C'est sans effet quand les bornes ne dépendent pas d'un appel à effet de bord.
- L'intervalle est contrôlé contre la marque à l'élaboration du type (`A : SUBINT RANGE -11 .. 0` lève une exception, c35003a).

## 6. Compatibilité avec la marque (LRM 3.3.2, 3.4)

- `TYPE T IS NEW INT RANGE 1 .. INT'SUCC (10)` : intervalle contrôlé contre `INT` (`CODE_INTEGER_DECL`).
- `TYPE A IS ACCESS S RANGE L .. R` : désigné scalaire porté, contrôlé contre `S`.
- `SUBTYPE S IS T RANGE A'RANGE` : l'attribut d'intervalle, contrôlé comme `L .. R`.

Ces trois cas règlent c35003a et c35003b.

## 7. Désigné encore incomplet (LRM 3.7.2, 3.8.1)

`TYPE ACC IS ACCESS CONS (11)` avant la déclaration complète de `CONS` : la compatibilité avec les composants dépendants (`C1 : REC (D)`, `REC (D1 : SM)`) ne peut pas être contrôlée tout de suite, car la disposition est inconnue. Seules les valeurs sont contrôlées à ce moment (lot 87). Le contrôle complet est noté et refait à la fin de `CODE_RECORD_DECL` de `CONS` (`COMPATIBILITES_DIFFEREES`, c37216a, c37214a).

**Écarté en route.** Un essai contrôlait l'expression indépendante d'une contrainte de composant (`C1 : REC (D3, F1)`) dès l'élaboration du type. c37213a/b/e/f/j/k exigent le contraire : le contrôle se fait à l'élaboration de l'objet. L'essai a été retiré, et la campagne l'a confirmé.

## 8. Mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_91d`, référence `camp_90c`) | 1 559 → **1 571** (+12), 0 perdu |
| Campagne T2 (`camp_91dt2`, référence `camp_90ct2`) | 1 559 → **1 571** (+12), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Témoins | 176 (+ 4), tous passent avec T1 et T2 |
| Point fixe T2 = T3 | 11 029 328 octets (+0,8 %, code ajouté) |
| Mêmes sources, deux compilateurs (T2 du lot 90) | `T_b` = T2t ; `T_a` (11 029 120) ≠ T2t |
| fasmg `-p50` | 11 039 000 octets, 22 passes |

`T_a` diffère de T2t de 208 octets. Une seule différence de code subsiste une fois les étiquettes normalisées : le contrôle de compatibilité de `TYPE LABEL_TYPE IS NEW NATURAL RANGE …` dans `EXPANDER` (§ 6).

## 9. Suite (c37)

- **c37010a.** Ordre d'évaluation des contraintes des composants. Les bornes des composants tableau sont élaborées au passage `USEINFO`, les contraintes de discriminants (`__DC_`) après la disposition. La contrainte d'un composant d'accès `ACCR (F)` est réévaluée par `VALEURS_SEULES` au lieu d'être rangée. Il faudrait une passe unique, dans l'ordre des déclarations.
- **c37213l.** Type dérivé d'un formel générique (`TYPE DREC IS NEW CONS`), connu depuis le lot 78 : re-dériver dans la copie, au frontal.
