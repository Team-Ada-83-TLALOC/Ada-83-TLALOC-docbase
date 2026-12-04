# Témoins du lot 87 : test d'élaboration omis, accès nuls implicites, 'VALUE, compatibilité des intervalles, discriminants

*Commit local `2b0276c`, sur `920fe2f` (lot 86, appliqué par l'utilisateur). Note `conception_lot87.md`.*

## Nouveaux témoins (`tests_TLALOC/`)

| Témoin | Fichiers | Ce qu'il vérifie |
|---|---|---|
| `nulcomp1` | `nulcomp1.ada` | composants d'accès à `null` sans initialisation explicite (pile salie avant l'appel) : objet d'accès, tableau d'accès, composant record d'accès, composant record tableau d'accès |
| `valeur1` | `valeur1.ada` | `'VALUE` entier : signe, exposant (`E`, `e`, `+`), bases 2 et 16, délimiteur `:`, soulignés ; résultat du type de base (`PETIT'VALUE ("-500")`). 17 formes illicites comptées, qui lèvent `CONSTRAINT_ERROR` : `5/0`, `1.0`, soulignés mal placés, exposant négatif, point final, chiffre hors base, bases 1 et 17, délimiteurs manquants ou différents, tabulation, chaîne vide. `'WIDTH` de sous-types à bornes dynamiques (4, 5) et d'un intervalle nul (0) |
| `compatidx1` | `compatidx1.ada` | `CONSTRAINT_ERROR` pour un intervalle écrit hors de sa marque ou du sous-type d'indice : type tableau (bornes statiques et dynamiques), objet, type d'accès `ACCESS I_5_ARRAY (0 .. 6)`, boucle `FOR`, type dérivé, choix d'agrégat, tranche, objet `INTEGER RANGE F'RANGE` (neuf cas comptés). Pas d'exception pour des intervalles nuls |
| `discrval1` | `discrval1.ada` | `CONSTRAINT_ERROR` pour une valeur de discriminant hors de son sous-type, sans contrainte dépendante : sous-type, composant de tableau contraint (dynamique et statique), de record, de tableau non contraint, objet, record dynamique, type d'accès contraint (huit cas comptés). Une valeur licite passe |

Les quatre échouent avec le compilateur du lot 86 : `valeur1` lève `CONSTRAINT_ERROR` sur `" -001E2 "`, les trois autres sont FAILED. Ils passent avec T1 et T2.

## Résultats

| Contrôle | Résultat |
|---|---|
| Les 161 témoins (157 + 4), T1 (`camp_87c`) et T2 (`camp_87ct2`) | tous passent (160/170 à verdict REPORT, `retpkg1` à son format, neuf fichiers sans verdict) |
| Campagne T1 (référence `camp_86k`) | 1 479 → **1 496** (+17), 0 perdu |
| Campagne T2 (référence `camp_86kt2`) | 1 479 → **1 496** (+17), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Point fixe T2 = T3 | 10 484 504 octets |
| Mêmes sources, deux compilateurs (T2 du lot 86) | `T_b` = T2t ; `T_a` (10 480 472) ≠ T2t, expliqué dans la note § 7 |
| fasmg `-p50` | 10 493 672 octets, 22 passes |

Gagnés : c34002a, c35503b, c35503c, c35503e, c36104a, c36104b, c36172a, c36172b, c36204c, c36301a, c37211a, c37211b, c37211c, c38005a, c38005b, c38005c, cc1221b.
