# Témoins du lot 91 : discriminants et contraintes des composants

*Commit local `87cc446`, sur `7661546` (lot 90). Note `conception_lot91.md`, à valider.*

## Nouveaux témoins (`tests_TLALOC/`)

| Témoin | Ce qu'il vérifie |
|---|---|
| `discaff1` | Affectation `A (I) := V`, sous-type composant contraint. Formel générique `in out` dont l'actuel est contraint ou non. `P'CONSTRAINED` d'un formel d'un sous-type contraint, transmis à un formel non contraint. Composant `EN.E` d'un sous-type contraint passé en paramètre. |
| `discinit1` | Agrégat initial aux discriminants faux, levée attendue : constante ou variable, contrainte dynamique, sous-type contraint d'un privé avec constante différée. Valeurs justes acceptées. Défaut d'un composant tableau sans glissement (`STRING (1 .. 3) := C`, `C` en 2 .. 4), statique ou dépendant d'un discriminant. Défaut d'un composant `STRING (2 .. 4)` recopié. |
| `gammecomp1` | Composants scalaires à intervalle dynamique : bornes évaluées une fois par composant (`I, J : … RANGE L .. F`), contrôlées par l'agrégat et par l'affectation. Intervalle incompatible avec la marque. Contrainte de discriminant indépendante, contrôlée à l'élaboration de l'objet. |
| `compat2` | Compatibilité avec la marque : `NEW INT RANGE 1 .. INT'SUCC (10)`, `ACCESS SUBI RANGE -11 .. 0`, `SUBI RANGE A1'RANGE`, et `ACCESS CONS (11)` avec `CONS` encore incomplet (levée à sa déclaration complète). Les cas justes passent. |

Les quatre échouent avec le compilateur du lot 90 :

| Témoin | Échec au lot 90 |
|---|---|
| `discaff1` | TROU SELARG |
| `discinit1` | pas d'exception pour 1, 2… |
| `gammecomp1` | `F` jamais appelé (`N = 0`), pas de contrôle |
| `compat2` | pas d'exception pour 1, 3… |

Les quatre passent avec T1 et T2. `gcc -gnat83 -gnatc` les accepte.

Deux témoins ont été corrigés en route :

- `discaff1` passait un objet non contraint de discriminant 9 à un formel `in out` de sous-type `REC (6)`, ce qui lève une exception à bon droit (LRM 6.4.1) ;
- `gammecomp1` attendait le contrôle d'une contrainte de discriminant indépendante dès l'élaboration du type. c37213a exige qu'il se fasse à l'élaboration de l'objet.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 176 témoins (172 + 4), T1 (`camp_91d`) et T2 (`camp_91dt2`) | tous passent : 175/185 à verdict REPORT, `retpkg1` à son format, neuf fichiers sans verdict |
| Campagne T1 (référence `camp_90c`) | 1 559 → **1 571** (+12), 0 perdu |
| Campagne T2 (référence `camp_90ct2`) | 1 559 → **1 571** (+12), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Point fixe T2 = T3 | 11 029 328 octets |
| Mêmes sources, deux compilateurs (T2 du lot 90) | `T_b` = T2t ; `T_a` ≠ T2t (+208 octets : compatibilité de `LABEL_TYPE`) |
| fasmg `-p50` | 11 039 000 octets, 22 passes |
| `ADA__LIB.CTL` | `T` 32 657 après une compilation de TLALOC |

Gagnés, sur T1 et T2 :

- c32113a, c35003a, c35003b ;
- c37003a, c37005a, c37008c ;
- c37207a, c37208b, c37209b ;
- c37214a, c37216a, c37405a.
