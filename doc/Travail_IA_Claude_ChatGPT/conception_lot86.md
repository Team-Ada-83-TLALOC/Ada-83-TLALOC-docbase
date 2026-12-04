# Lot 86 : symboles introuvables, accès nul, discriminants (note de conception et de réalisation)

*3 décembre 2026. Suite des étapes 1 et 2 du plan. Les lots 83, 84 et 85 sont validés. Consigne du 3 décembre : passer les tests d'abord ; contrôler là où la sûreté l'exige ; omettre un test quand on peut prouver qu'il est inutile.*

## 1. Point de départ

Après le lot 85, 18 tests finissaient en CODE_KO, la plupart sur un symbole introuvable à l'assemblage, et 17 en EXEC_PLANTE (signal 11). Trois causes se dégagent :

- **alias en avant** (§ 2) : un sous-type d'un type privé, déclaré avant la vue complète ;
- **paquetage utilisateur nommé `STANDARD`** (§ 3) ;
- **déréférence d'un accès nul** sans contrôle (§ 4).

Les tests débloqués par l'alias en avant échouaient ensuite sur un contrôle de discriminant absent (§ 5).

## 2. TARGET_CODE : alias en avant

`SUBTYPE PRIV3 IS PRIV (IDENT_INT (3));`, dans la partie visible, avant la vue complète de `PRIV`. Le patron `_PRIV3` contient des alias vers `_PRIV` : `use__info = …_PRIV.use__info`, `size = …_PRIV.size`. Or `_PRIV` n'est émis qu'à la vue complète, plus loin.

fasmg résout ces alias par ses passes. TARGET_CODE évalue les affectations dans l'ordre, en P2, et refusait le symbole.

**Réparation** (`PASSES.P2_LAYOUT`) :

- une affectation dont l'expression est un nom pointé nu, encore introuvable, est **différée** ;
- avant chaque élément de P2, les alias différés sont retentés. C'est nécessaire parce qu'un `VAR X__dat, _PRIV3.size` en lit la taille dès que la cible est définie ;
- en fin de P2, un point fixe résout les derniers. S'il en reste, le refus est bruyant, comme avant.

Effet : c32113a, c37209b, c37211c, c46053a et c47008a s'assemblent. Ils échouaient ensuite sur le contrôle du § 5.

## 3. Paquetage utilisateur nommé STANDARD

`PACKAGE STANDARD IS CHARACTER : BOOLEAN; … END STANDARD;`, dans un bloc (c86003a). L'expanseur le prenait pour le `STANDARD` prédéfini :

- son espace de noms n'était pas ouvert ;
- `REGIONS_PATH` l'écrivait comme la racine.

Dans TARGET_CODE, la recherche d'un nom en remontant trouvait ce `STANDARD` local avant la racine.

**Réparations :**

- **Expanseur.** La fonction nouvelle `CODI.EST_STANDARD_PREDEFINI` reconnaît le seul `STANDARD` prédéfini : c'est celui qui n'a pas de région, ou dont la région est `_STANDRD`, elle-même sans région. Elle remplace les tests sur le nom à sept endroits :
  - `REGIONS_PATH` ;
  - `CAS_NORMAL` des spécifications et des corps de paquetage ;
  - l'unité de bibliothèque générique ;
  - le paquetage de bibliothèque ;
  - le drapeau d'élaboration du lot 85 ;
  - `EST_STANDARD` des génériques.
- **TARGET_CODE.** `TRY_RESOLVE` cherche d'abord `STANDARD.x…` depuis la racine (les chemins complets de `REGIONS_PATH`). À défaut, il remonte comme avant : un nom relatif `STANDARD.CHARACTER_disp` désigne le paquetage local.

Restent hors du lot les **unités de bibliothèque** nommées `STANDARD` (c86002a, c86002b) : leur espace de noms se confond avec la racine.

## 4. Accès nul déréférencé (LRM 4.1, 4.1.3)

`A.I`, `B (1)`, `F.I`, `F (1)` et `X.ALL`, avec une valeur d'accès nulle, donnaient un signal 11. On ajoute un contrôle, `EXPRESSIONS.CONTROLE_ACCES_NUL` : `DUP`, `LI 0`, `CEQ`, `BT ce_raise_`, actif si `CHECKS_ENABLED`. Il est émis au point où la valeur d'accès est en sommet de pile, juste avant d'être déréférencée :

- `CODE_OBJECT_ADDRESS`, cas `DN_ALL` (`X.ALL`) ;
- `CODE_SELECTED` :
  - préfixe objet d'accès (`P.C`) : l'ancienne lecture fusionnée `LIVA P_disp, C` est scindée en lecture de `P`, contrôle, puis `LVA` / `LD , C` ;
  - préfixe `A (I).C` ou `Z.ALL.C` ;
  - préfixe `X.H.C` (lot 79) ;
  - préfixe `F (…).C`, quand `F` rend un accès ;
- `CODE_INDEXED`, préfixe objet d'accès à un tableau contraint (`B (1)`).

Les chemins des tableaux non contraints (en-tête, Q1b) contrôlaient déjà.

**Non couverts** : un paramètre formel `in` d'accès (`P.C`), et les accès dérivés de c34007d, c34007g, c34007p, c34007s, qui plantent ailleurs.

## 5. Contraintes de discriminants (LRM 3.2.1, 3.7.2, 4.6, 4.7)

Seule l'affectation contrôlait les discriminants d'une valeur record contre un sous-type contraint. La procédure nouvelle `CONTROLES.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES )` prend la valeur en sommet de pile, sous forme d'`@doublet` ou d'`@donnees`, et l'y laisse. Elle compare chaque discriminant à la valeur élaborée de la contrainte (`CODE_VALEUR_DISCRIMINANT`), comme `CODE_ACCESS_CONSTRAINT_CHECK`. Elle est appelée par :

- la **conversion** vers un sous-type record contraint, `REC3 (R)` (`CODE_CONVERSION`) ;
- la **qualification** `REC3'(R)`, quand l'opérande est un record et non un agrégat (`CODE_QUALIFIED`) ;
- l'**initialisation** d'un objet record contraint par une expression qui n'est pas un agrégat, `C : CONSTANT REC3 := R` (`COMPILE_RECORD_VAR`, objets statique et dynamique).

c32001e passe de FAILED à EXEC_EXCEPTION. C'est le défaut connu des objets multiples (`R1, R2 : REC (F (1), …)`) : la contrainte n'est pas évaluée pour chaque objet, et le contrôle neuf le révèle.

## 6. Mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_86k`, référence `camp_85g`) | 1 471 → **1 479** (+8), 0 perdu |
| Campagne T2 (`camp_86kt2`, référence `camp_85gt2`) | 1 471 → **1 479** (+8), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| CODE_KO | 18 → 12 |
| EXEC_PLANTE | 17 → 13 |
| Point fixe T2 = T3 | 10 408 424 octets |
| Mêmes sources, deux compilateurs (T2 du lot 85) | `T_b` = T2t ; `T_a` (10 399 968) ≠ T2t : sans les 115 contrôles d'accès nul neufs du code de TLALOC |
| fasmg `-p50` | 10 417 536 octets, 22 passes |
| Témoins | 157 (+ `nuldis1`), tous passent avec T1 et T2 ; `nuldis1` ne s'assemble pas avec le lot 85 |

Gagnés : c34007m, c41105a, c41304a, c46053a, c47008a, c86003a, cb7003a, cc3127a.

## 7. Suite

- **Omettre le test d'élaboration (lot 85) quand il est inutile.** La règle sûre la plus simple : aucune déclaration élaborée entre la spécification et le corps, dans la même région, ne peut appeler. Cela veut dire aucun objet initialisé, aucun corps de paquetage ni instanciation, aucun composant à valeur par défaut. Il faut aussi que la spécification ne soit pas visible d'une autre unité. À faire avec une mesure du gain.
- **Contrôles absents, 44 environ** : agrégats (bornes, choix), indices et tranches, discriminants restants (c37005a, c37008a/c, c37209b, c37211c, c32113a).
- **Plantages restants** : accès dérivés (c34007d/g/p/s), concaténation de records (c45347a/b/c/d), `STORAGE_ERROR` sur débordement de pile (cb1010b/c/d), c37213l, c64103a/b.
