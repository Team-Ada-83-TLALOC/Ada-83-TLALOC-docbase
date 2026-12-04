# Témoins du lot 76 : noms d'unité de 255 caractères

*Commit local `6c38bcc0`, sur `925d3aab` (lot 75). Note `conception_lot76.md`, validée avec le séparateur `~`.*

## Nouveaux témoins (`tests_TLALOC/`)

| Témoin | Fichiers | Ce qu'il vérifie |
|---|---|---|
| `nomlong1` | `nomlong1_0.ada`, `nomlong1.ada` | Trois unités de bibliothèque à noms de 255 caractères, compilées à part dans `nomlong1_0` : deux paquetages qui ne diffèrent que par leur dernier caractère (l'un avec un corps élaboré et une procédure), et une fonction de bibliothèque qui withe le premier. Le principal les relit de la bibliothèque. Le chemin de leurs fichiers dépasse 256 caractères, ce qui exerce les tampons du runtime (T2). |
| `sep1` | `sep1_0.ada` … `sep1_3.ada`, `sep1.ada` | Paquetage de 245 caractères à deux souches : une procédure séparée qui withe TEXT_IO, et un paquetage séparé. La base des fichiers est réduite de proche en proche (`…SKKTM`, puis `…-P` et `…-Q` réduits à leur tour). |

`temoin.sh` compile d'abord les unités `<témoin>_0.ada`, `_1.ada`… dans l'ordre. La liste de `tous_temoins.sh` se termine maintenant par `… adrgen1 vstat1 agract1 nomlong1 sep1 $EXTRA` (137 témoins).

Les lignes de ces fichiers font au plus 255 caractères : chaque nom long est seul sur sa ligne, comme dans les tests ACVC.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 137 témoins, T1 (`camp_76a`) et T2 (`camp_76t2`) | tous passent |
| `nomlong1` et `sep1` avec le compilateur du lot 75 | échouent (pas d'exécutable) |
| Campagne T1 | 1 377 → **1 383** (+6 : c23003b/c/g/h/i/j), 0 perdu |
| Campagne T2 | 1 377 → **1 383** (+6, les mêmes), 0 perdu |
| Point fixe T2 = T3 | 10 018 024 octets |
| Mêmes sources, deux compilateurs (T2 du lot 75) | `T_a` = `T_b` = T2t |
| fasmg `-p50` | 10 027 424 octets, 21 passes |

Fichiers produits par `nomlong1` dans `ADA__LIB` : `N…N~3OGU0.DCL` / `.FINC`, `N…N~3OGU1.DCL` / `.BDY` / `.FINC`, `F…F~0B4VQ.DCL` / `.FINC` (244 ou 245 caractères).

## Essai non retenu comme témoin

`sl1` montre qu'une tranche en cible d'affectation n'est pas contrôlée (`S (1 .. 6) := T`, `S : STRING (1 .. 4)`, sans CONSTRAINT_ERROR). Il échoue aujourd'hui ; il deviendra un témoin avec le lot qui corrigera ce contrôle (passation, § 7).
