# Témoins du lot 79 : `X.H.C` en contexte adresse ; vues incomplètes

*Commit local `294ad37`, sur `3aa62c4` (lot 78, appliqué par l'utilisateur). Note `conception_lot79.md`, à valider.*

## Nouveaux témoins (`tests_TLALOC/`)

| Témoin | Fichiers | Ce qu'il vérifie |
|---|---|---|
| `accsel3` | `accsel3.ada` | `X.H.C` en contexte adresse, `H` d'accès : composant record (`B.H.A (I)`, sur deux niveaux `B.H.SUIV.A`), variable et constante de paquetage (`PK.G.A (5)`, `PK.C.A (6)`) ; indexation, tranche, affectation de composant, `'FIRST`/`'LAST`/`'LENGTH`/`'RANGE`, actuel `in out` scalaire et tableau |
| `incpar2` | `incpar2.ada` | objet désigné d'un type d'abord incomplet : `P.N.ALL` et `Q.ALL` en actuel `in out`, `Q.ALL := P.ALL`, `Q.ALL := (agrégat)`, égalité, `Q.ALL := F (P.N.ALL)` (lieu-résultat) |

Les deux échouent avec le compilateur du lot 78 : `accsel3` par SIGSEGV, `incpar2` par PROGRAM_ERROR dans l'expanseur. Ils passent avec T1 et T2.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 150 témoins (148 + 2), T1 (`camp_79d`) et T2 (`camp_79t2c`) | tous passent (149/159 à verdict REPORT, `retpkg1` à son format, neuf fichiers sans verdict comme avant) |
| Campagne T1 (référence `camp_78f`) | 1 416 → **1 420** (+4), 0 perdu |
| Campagne T2 (référence `camp_78ft2`) | 1 416 → **1 420** (+4), 0 perdu |
| Divergence T1/T2 | c36202c seule, comme aux lots précédents |
| Point fixe T2 = T3 | 10 079 400 octets |
| Mêmes sources, deux compilateurs (T2 du lot 78) | `T_a` = `T_b` = T2t |
| fasmg `-p50` | 10 088 720 octets, 21 passes |

Gagnés, sur T1 et T2 : c37006a, c38102b, c38102c, c38104a. La version ciblée (trois sites) ne gagnait que c37006a et c38104a (`camp_79a`).

## Essais non retenus comme témoins

- `accsel1`, `accsel2`, `ad6`, `ad7` : passent désormais ; couverts par `accsel3`.
- `incpar1` : couvert par `incpar2`.
- `strdef1` : défaut chaîne d'un composant, élaboré deux fois dans une région ; symbole dupliqué au CODE (note, § 5). Il échoue aujourd'hui.
