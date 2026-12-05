# Témoins du lot 92 : types dérivés et agrégats

*Commit local `ea588fa`, sur `87cc446` (lot 91). Note `conception_lot92.md`, à valider.*

## Nouveaux témoins (`tests_TLALOC/`)

| Témoin | Ce qu'il vérifie |
|---|---|
| `fixeattr1` | Fixe dérivé à bornes dynamiques : `'FORE`, `'MANTISSA` et `'LARGE` à l'exécution, `'BASE'FORE` et `'BASE'MANTISSA`. `'SMALL`, `'SAFE_SMALL` et `'SAFE_LARGE` pliés. `T'BASE'LARGE` comparé au même calcul fait à l'exécution. Nombre nommé réel passé à un formel fixe. |
| `compat3` | Contrainte d'un type dérivé incompatible avec le parent : énumération, flottant, fixe. Contrainte d'indice d'un accès à tableau, en sous-type et en type dérivé. Les cas justes passent. |
| `paramtab2` | Appel de fonction (résultat tableau, une et deux dimensions) passé à un formel de sous-type contraint : bornes différentes, levée attendue. Bornes égales : l'appel a lieu. |
| `agrparen1` | Sous-agrégat composant entre parenthèses : tableau de tableaux, sous-type composant à bornes dynamiques, `S'FIRST` dynamique. Composant record, statique ou dépendant d'un discriminant. Composant de sous-type contraint d'un privé. Littéral chaîne pour deux composants (`P \| R => "ABC"`). Valeurs justes acceptées. |
| `agrnul1` | Première dimension nulle et seconde hors du sous-type d'indice (levée attendue) ou dedans (acceptée). Positionnel `(1, 2, 3, 4)` rendu pour un indice `A .. C`. Choix internes d'un composant agrégat 2-D évalués une fois par composant. |

Les cinq échouent avec le compilateur du lot 91 :

| Témoin | Échec au lot 91 |
|---|---|
| `fixeattr1` | PROGRAM_ERROR dans l'expanseur (`idl.adb:406`), pas d'exécutable |
| `compat3` | pas d'exception pour 1, 2, 3… |
| `paramtab2` | pas d'exception pour les trois appels faux |
| `agrparen1` | pas d'exécutable (symbole dupliqué `P \| R => "ABC"`) |
| `agrnul1` | pas d'exception (dimension nulle, positionnel) |

Les cinq passent avec T1 et T2. `gcc -gnat83 -gnatc` les accepte.

**Témoin réécrit.** `plant1` (lot 80) affectait `T => ((1, 2, 3))` à un composant `VEC (1 .. 3)`, où `VEC` est indexé par `INTEGER`. Les bornes de l'agrégat sont `INTEGER'FIRST ..`, et le LRM (4.3.1, 4.3.2) exige CONSTRAINT_ERROR, comme c43205f F2. Le composant est désormais d'un type indexé par `POSITIVE`.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 181 témoins (176 + 5), T1 (`camp_92f`) et T2 (`camp_92ft2`) | tous passent : 180/190 à verdict REPORT, `retpkg1` à son format, neuf fichiers sans verdict |
| Campagne T1 (référence `camp_91d`) | 1 571 → **1 591** (+20), 0 perdu |
| Campagne T2 (référence `camp_91dt2`) | 1 571 → **1 591** (+20), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Point fixe T2 = T3 | 11 186 712 octets |
| Mêmes sources, deux compilateurs (T2 du lot 91) | `T_a` = `T_b` = T2t |
| fasmg `-p50` | 11 196 384 octets, 22 passes |
| `ADA__LIB.CTL` | `T` 32 657 après une compilation de TLALOC |

Gagnés, sur T1 et T2 :

- c34003a, c34003c, c34004a, c34004c, c34005u ;
- c34007d, c34007g, c34007p, c34007s, c34011b ;
- c43004b, c43004c, c43106a, c43205f, c43206a, c43208b, c43215b ;
- c45332a, c45523a, c45622a.
