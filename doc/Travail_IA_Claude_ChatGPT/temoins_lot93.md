# Témoins du lot 93 : traîne de la série C

*Commit local `70fda17`, sur `ea588fa` (lot 92). Note `conception_lot93.md`, à valider.*

## Nouveaux témoins (`tests_TLALOC/`)

| Témoin | Ce qu'il vérifie |
|---|---|
| `soustype2` | `SUBTYPE INT IS STANDARD.INTEGER` dans un générique dont le formel s'appelle `INTEGER`. Formel tableau `SUBTYPE SUB_T IS T` désignant son actuel. Sous-type contraint d'un privé dans la partie visible, type complet dynamique plus loin. `TX.A`, discriminant d'un formel privé dont l'actuel le nomme `L`. Marques en nom développé (`ARRAY (STANDARD.INTEGER RANGE <>)`, `D : STANDARD.INTEGER`). |
| `agrindice1` | Choix hors du sous-type d'indice (`TYPE A1 IS ARRAY (1 .. 3)`, `AR1_3 RANGE <>`, `WEEKDAY`), levée attendue ; agrégats justes acceptés. Constantes à intervalle nul (`10 .. 9`) et concaténation de chaînes nulles. Tableau 4-D de chaînes vides. `("WHO")` parenthésé en composant contraint, de tableau et de record. `A : ARRAY (1 .. H) := (1 .. H1 => 5)` : `H` appelé une fois. |
| `divers93` | `P.'C'` pour deux types. `FUNCTION "And"` appelé par `AND` et `AnD`. Appel par un renommage : l'agrégat prend la contrainte du formel appelé. Constante différée composite en défaut de paramètre. Bornes fixes d'un flottant. `FIX4'MANTISSA`, `FIX4'LARGE`. `R : REC (G * 100) := (GG * 100, …)` : contrainte évaluée d'abord. |

Les trois échouent avec le compilateur du lot 92 :

| Témoin | Échec au lot 92 |
|---|---|
| `soustype2` | PROGRAM_ERROR dans l'expanseur (`idl.adb:406`, marque en nom développé), pas d'exécutable |
| `agrindice1` | pas d'exécutable (assemblage) |
| `divers93` | « DESACCORD DE TYPE » (`"And"`), refusé à la compilation |

Les trois passent avec T1 et T2. `gcc -gnat83 -gnatc` les accepte.

Les sous-unités de c64005d (paramètres d'un englobant, § 3 de la note) n'ont pas de témoin : `temoin.sh` compile les unités préalables avant le fichier principal, alors qu'une sous-unité vient après son parent.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 184 témoins (181 + 3), T1 (`camp_93h`) et T2 (`camp_93ht2`) | tous passent : 183/193 à verdict REPORT, `retpkg1` à son format, neuf fichiers sans verdict |
| Campagne T1 (référence `camp_92f`) | 1 591 → **1 607** (+16), 0 perdu ; c24113w/x/y et c46012s passent à `NA_REJET` (harnais) |
| Campagne T2 (référence `camp_92ft2`) | 1 591 → **1 607** (+16), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Point fixe T2 = T3 | 11 269 904 octets |
| Mêmes sources, deux compilateurs (T2 du lot 92) | `T_b` = T2t ; `T_a` ≠ T2t (−432 octets, expliqué dans la note, § 7) |
| fasmg `-p50` | 11 279 608 octets, 23 passes |
| `ADA__LIB.CTL` | `T` 32 657 après une compilation de TLALOC |

Gagnés, sur T1 et T2 :

- c32001c, c35704a, c35704d, c35902b ;
- c36004a, c36174a, c41320a, c42007f ;
- c52101a, c64005d, c67002b, c74209a ;
- c85013a, cc1301a, cc3240a, cc3605a.

Harnais (`claude/outils/campagne_acvc.py`) : sous-unités à lettre compilées après l'unité principale (c64005d) ; rejets demandés par les critères d'applicabilité (c24113w/x/y, c46012s).
