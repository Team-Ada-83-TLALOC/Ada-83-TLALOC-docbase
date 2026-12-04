# Témoins du lot 80 : plantages de l'expanseur, premières grappes

*Commit local `82eb9f0`, sur `294ad37` (lot 79, appliqué par l'utilisateur). Note `conception_lot80.md`, à valider.*

## Nouveau témoin (`tests_TLALOC/`)

| Témoin | Fichiers | Ce qu'il vérifie |
|---|---|---|
| `plant1` | `plant1.ada` | `SUBTYPE IDX IS INTEGER RANGE V'RANGE` ; tranches `W (V'RANGE)` et `W (TROIS)`, `V (IDX)` ; agrégat `(V'RANGE => 1)` ; `M (I)'FIRST`, `'LAST`, `'LENGTH` d'un tableau de chaînes ; `M (F (1))'SIZE`, préfixe évalué une fois ; `W (L .. H)'LENGTH` ; tableau statique nul `ARRAY (3 .. 1)` ; agrégat qualifié d'un type privé dans le corps du paquetage ; sous-agrégat entre parenthèses (composant record, `RETURN ((…))`, `W (1 .. 3) := ((…))`) ; composant `E RANGE E2 .. E3` ; agrégat actuel d'un formel de type tableau contraint |

Le témoin plante avec le compilateur du lot 79 (`idl.adb:406`) et passe avec T1 et T2.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 151 témoins (150 + 1), T1 (`camp_80i`) et T2 (`camp_80t2`) | tous passent (150/160 à verdict REPORT, `retpkg1` à son format, neuf fichiers sans verdict) |
| Campagne T1 (référence `camp_79d`) | 1 420 → **1 434** (+14), 0 perdu |
| Campagne T2 (référence `camp_79t2c`) | 1 420 → **1 434** (+14), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Plantages et TROU de l'expanseur | 85 → 58 (T1), 57 (T2) |
| Point fixe T2 = T3 | 10 100 256 octets |
| Mêmes sources, deux compilateurs (T2 du lot 79) | `T_a` = `T_b` = T2t |
| fasmg `-p50` | 10 109 616 octets, 22 passes |

Gagnés, sur T1 et T2 : c36205k, c36305a, c37008b, c41207a, c41403a, c42007g, c42007k, c43204f, c43205j, c43205k, c47002d, c64105e, c64105f, c74206a.

## Essais

- `d10a` (dans `/tmp`, non retenu) : `E1 (1)'FIRST` d'un tableau à sous-type composant dynamique `STRING (IDENT_INT (3) .. 5)` vaut 1. C'est le défaut du § 7 de la note.
- `strdef1` (lot 79) : toujours en échec.
