# Lot 84 : contrôles absents, premières grappes (note de conception et de réalisation)

*3 décembre 2026. Étape 2 du plan de fin de série : les contrôles absents (« NOT RAISED »). Le lot reprend aussi c74409b, dernier plantage isolé du lot 83, et applique l'extension validée au lot 83 (§ 6 : énumérations, désignés scalaires). Les parties C, D et E sont des zones nouvelles, codées et mesurées avant validation, comme au lot 83 : **à valider**.*

## 1. Point de départ

Au lot 83, 60 échecs « NOT RAISED » ou « NO EXCEPTION RAISED ». On les a triés par cause. Cinq causes, chacune réparable en un point, couvrent 13 tests. Le lot gagne aussi c74409b, et cc3128a qui ne levait pas l'exception attendue.

## 2. Partie A : objet formel d'un type formel privé ou accès

`GENERIC TYPE T IS PRIVATE; C : T;` instancié avec `ARR`, tableau contraint (c74409b) :

- l'objet formel `C` recevait la **base** de l'actuel. `INSTANT` associe la base du formel à la base de l'actuel (`INSERT_NODE_HASH` sur `GET_BASE_TYPE`) ;
- `C` devenait une constante de type tableau non contraint, sans patron ; l'expanseur plantait (`SM_INDEX_SUBTYPE_S` d'un `DN_ARRAY`).

LRM 12.3.2 : le type formel désigne le **sous-type** actuel, contraintes comprises. Le corps copié le sait déjà (`FORMELS_TYPES_A_L_ACTUEL`, lot 77). Pour l'objet formel `IN`, `CONSTRUCT_INSTANCE_DECL` prend maintenant le sous-type de l'ID formel du type. Celui-ci a déjà pour image `SUBTYPE T IS ACTUEL`, car les formels sont traités dans l'ordre.

Le changement est limité aux types formels **privés** et **accès** :

- accès formel : `LINK1 : IN LINK`, `LINK` accès formel dont l'actuel est un accès contraint. La valeur de l'actuel est désormais contrôlée (cc3128a) ;
- tableau formel : l'étendre fait planter cc1224a, qui échouait déjà autrement. C'est laissé pour plus tard.

## 3. Partie B : sous-types portés, extension validée au lot 83

- **Énumérations.** `ARRAY (…) OF COULEUR RANGE ROUGE .. VERT` : composant porté `_T__comp`, comme les autres scalaires. Le contrôle de gamme à l'affectation devient possible.
- **Désignés scalaires.** `TYPE A IS ACCESS INTEGER RANGE L .. R` : désigné porté `_A__desig`.
  - Le frontal le nomme (`GET_SUBSTRUCT`, site de l'accès).
  - `CODE_ACCESS_DECL` l'élabore avant l'espace du type, et `DESIG__u` pointe son patron.
  - Le contrôle de l'allocateur contre le sous-type désigné, déjà écrit (`CODE_QUALIFIED_ALLOCATOR`), n'est plus élidé (c48009a, c48009h).

## 4. Partie C : allocateur et désigné tableau contraint (LRM 4.8)

`TYPE A IS ACCESS UA (2 .. 4); V := NEW CA13;`, avec `CA13 = UA (1 .. 3)` : l'objet alloué doit satisfaire le sous-type désigné, donc avoir les **mêmes bornes** dimension par dimension (LRM 3.6.1).

La procédure nouvelle `ALLOCATEURS.CONTROLE_DESIGNE` compare `_FST_k` et `_LST_k` dans les patrons du sous-type alloué et du sous-type désigné. Le sous-type alloué peut être :

- nommé ;
- porté ;
- local : `NEW T (c)`, patron `__ALCn` du lot 82.

Le contrôle est appelé par `NEW T`, `NEW T (c)` et `NEW T'(X)`. Sans patron d'un côté ou de l'autre, rien n'est émis, comme avant (c48007c).

## 5. Partie D : fin de fonction sans RETURN (LRM 6.5)

Une fonction qui atteint la fin de son corps lève `PROGRAM_ERROR`. `CODE_BLOCK_BODY`, pour le corps propre d'une fonction, émet la levée à deux endroits :

- **après les instructions**, à l'intérieur de la région protégée : les handlers de la fonction peuvent la rattraper ;
- **après le label de fin des handlers** : un handler qui finit sans `RETURN` propage `PROGRAM_ERROR` à l'appelant.

Les corps en **code machine** (LRM 13.8, `ASM_OP_n'(…)`) sont exclus : leur résultat est posé par le code. Les fonctions du runtime `APPELS_SYSTEME` sont de cette sorte. Sans cette exclusion, T2 levait dès sa première compilation (c65003a, c65003b).

## 6. Partie E : longueur d'un agrégat au premier niveau (LRM 4.3.2)

`Y : U (IDENT_INT (5) .. IDENT_INT (7)); Y := (1, 2);` doit lever `CONSTRAINT_ERROR`. Depuis le lot 36, le nombre de composants émis (`_EMIS_k`) est comparé à la longueur (`_LEN_k`), mais pour les sous-agrégats seulement (`DEPTH > 1`). Le contrôle vaut maintenant aussi au premier niveau, quand les longueurs sont sûres (contexte contraint ou descripteur). Gains : c34005c, c34005f, c34005l, c34005o, c52013a, c32112a, c32112b.

## 7. Mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_84h`, référence `camp_83h`) | 1 452 → **1 466** (+14), 0 perdu |
| Campagne T2 (`camp_84ht2`, référence `camp_83t2`) | 1 452 → **1 466** (+14), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| « NOT RAISED » | 60 → 49 |
| Plantages et TROU de l'expanseur | 31 → 30 ; hors chapitre 13 : 12 → 11 |
| Point fixe T2 = T3 | 10 255 712 octets |
| Mêmes sources, deux compilateurs (T2 du lot 83) | `T_b` = T2t ; `T_a` ≠ T2t, expliqué ci-dessous |
| fasmg `-p50` | 10 265 072 octets, 22 passes |
| Témoins | 155 (+ `ctrl1`), tous passent avec T1 et T2 ; `ctrl1` plante avec le lot 83 |

Gagnés : c32112a, c32112b, c34005c, c34005f, c34005l, c34005o, c48007c, c48009a, c48009h, c52013a, c65003a, c65003b, c74409b, cc3128a.

**`T_a` ≠ T2t.** `T_a` est TLALOC compilé par le T2 du lot 83. Il n'a pas les contrôles neufs dans son propre code, et fait 32 968 octets de moins (10 222 744 contre 10 255 712). L'essentiel vient de la partie D : TLALOC compte 1 161 fins de fonction, soit 1 161 levées `LCA` / `SA` / `BRA` d'environ 28 octets chacune. `T_b`, compilé par `T_a`, est identique à T2t.

**Correctif à la note du lot 83, § 3.4.** Les 47 Ko de croissance de T2 venaient du **code ajouté** à l'expanseur, pas de contrôles neufs dans TLALOC : au lot 83, `T_a` était égal à T2t.

## 8. Ce qui reste

**49 « NOT RAISED »**, par grappes :

| Grappe | Tests | Piste |
|---|---|---|
| Accès avant élaboration (LRM 3.9) | c39006a/b/c/d/g | drapeau d'élaboration par corps de sous-programme, testé à l'appel ; **note à faire** (coût à chaque appel) |
| Agrégats : bornes, choix, glissement | c43004b/c, c43205f, c43206a, c48009e/f, c47007a | contrôles des agrégats qualifiés et nommés |
| Contraintes de discriminant | c32117a, c37005a, c37008a/c, c37207a, c41304b, c62009a | compatibilité à l'élaboration, `'CONSTRAINED` |
| Indices et tranches | c36104a/b, c36172b, c36204c, c36301a, c41204a, c42005a, c42006a, c42007f, c52101a | intervalles nuls, compatibilité d'indice |
| Allocateurs, autres formes | c48008b, c48008d | contrainte d'une indication d'accès dans l'allocateur |
| Numériques | c45345a/c/d, c45523a, c45622a, c46014a | débordements, concaténation |
| Divers | c34005u, c34011b, c35003a/b, c37211e, c46054a, c64104c, cc3127a, cd7205c, ce3208a, c96005e, c96007a | — |

**11 plantages hors chapitre 13**, inchangés depuis `conception_lot83.md` § 5, sauf c74409b qui passe.

## 9. Question pour la validation

Les parties C, D et E ajoutent des contrôles à l'exécution. Leur coût dans TLALOC est d'environ 33 Ko (0,3 %), presque tout pour la partie D. Les garde-t-on tels quels ?

La grappe suivante serait l'accès avant élaboration (c39006*). Elle demande un drapeau par sous-programme et un test à certains appels. Une note préalable suit si tu es d'accord.
