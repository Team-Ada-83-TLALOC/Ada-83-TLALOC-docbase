# Témoins du lot 86 : symboles introuvables, accès nul, discriminants

*Commit local `920fe2f`, sur `b6f283d` (lot 85, appliqué par l'utilisateur). Note `conception_lot86.md`.*

## Nouveau témoin (`tests_TLALOC/`)

| Témoin | Fichiers | Ce qu'il vérifie |
|---|---|---|
| `nuldis1` | `nuldis1.ada` | `CONSTRAINT_ERROR` pour un accès nul déréférencé : `A.I`, `B (1)`, `F.I`, `G (1)`, `A.ALL` (cinq cas comptés). `CONSTRAINT_ERROR` pour des discriminants différents de la contrainte : conversion `REC3 (RR)`, qualification `REC3'(RR)`, constante et variable `REC3` initialisées par `RR` (quatre cas comptés) ; pas d'exception à discriminants égaux. Sous-type contraint `PRIV2` d'un privé, déclaré avant la vue complète : objet initialisé, et `CONSTRAINT_ERROR` à discriminant faux. Paquetage `STANDARD` déclaré dans un bloc : son objet `CHARACTER` est lu et écrit, et le `CONSTRAINT_ERROR` prédéfini reste celui de la racine |

Le témoin ne s'assemble pas avec le compilateur du lot 85 (alias en avant), et passe avec T1 et T2.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 157 témoins (156 + 1), T1 (`camp_86k`) et T2 (`camp_86kt2`) | tous passent (156/166 à verdict REPORT, `retpkg1` à son format, neuf fichiers sans verdict) |
| Campagne T1 (référence `camp_85g`) | 1 471 → **1 479** (+8), 0 perdu |
| Campagne T2 (référence `camp_85gt2`) | 1 471 → **1 479** (+8), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Point fixe T2 = T3 | 10 408 424 octets |
| Mêmes sources, deux compilateurs (T2 du lot 85) | `T_b` = T2t ; `T_a` (10 399 968) ≠ T2t : sans les 115 contrôles d'accès nul neufs |
| fasmg `-p50` | 10 417 536 octets, 22 passes |

Gagnés : c34007m, c41105a, c41304a, c46053a, c47008a, c86003a, cb7003a, cc3127a.
