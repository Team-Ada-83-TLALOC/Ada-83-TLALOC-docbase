# Lot 105 : attributs des types à virgule fixe (famille c35a*) ; 2 ** 0 à l'exécution

*6 décembre 2026. Point 3 du plan accepté par l'utilisateur : finir par familles, en commençant par c35a* (attributs des types fixes, 39 tests, dont 30 en échec au lot 104 avec T1, et 9 qui plantaient à la compilation avec T2). Hors périmètre, convenu : système de bibliothèque, reprise d'erreur sophistiquée, tasking.*

## 1. Bilan

Les 39 tests c35a* passent avec T1 et avec T2 (32 gagnés dans la campagne complète : les 30 de la famille et c35a08b, plus c35a06d qui n'échouait qu'avec T2). Les défauts se répartissent en six causes, plus une erreur de génération de code découverte en chemin, qui touchait aussi TLALOC lui-même (§ 7).

## 2. Valeurs hors de 64 bits dans l'expanseur

Les attributs d'un type dont le small est très petit (delta 2.0 ** (-64), bornes ±0.5, c35a03b/c) font intervenir des termes au-delà de 2 ** 63.

- `ATTRIBUTS.CODE_FOLDED_ATTRIBUTE` (branche flottante) : le numérateur ou le dénominateur de la valeur pliée ne tient pas dans un `LONG_INTEGER` → `CONSTRAINT_ERROR` rattrapée, et la valeur est émise par `FIXES.CODE_VALEUR_STATIQUE` (double exact, arrondi au pair) au lieu de la division flottante de deux entiers.
- `ATTRIBUTS.CODE_SMALL` : dans un contexte fixe (`SM_EXP_TYPE` de l'attribut, vue complète `DN_FIXED`), `T'SMALL` est émis comme représentation fixe exacte (`FIXES.CODE_STATIC_FIXED_VALUE`) et non comme flottant ; hors contexte fixe, débordement → `CODE_VALEUR_STATIQUE`.
- `ATTRIBUTS.MODELE_RAPPORT` est réécrit avec `ENTIERS_EXACTS` : small du modèle `XN / XD` exact, rapport `R` au small d'implémentation exact s'il est entier et tient sur 64 bits ; `MSN = MSD = 0` quand le small du modèle ne tient pas sur 64 bits (au lieu de l'échec, qui donnait `R = 0` et un repli flottant faux : 'MANTISSA = 53).
- `TYPES_DECLS.EMIT_TERME_SMALL` : un terme du small au-delà de 2 ** 63 n'est plus un `TROU` ; il est émis `LI 0` avec un commentaire. Aucun générique ne le lit : les attributs de ces types sont pliés par le frontal (§ 4).

## 3. 'LARGE d'un sous-type à bornes dynamiques (c35a07a/b/c, c35a04a/b/c)

`MANTISSE_DYNAMIQUE` calcule à l'exécution la mantisse `B` d'un sous-type dont une borne n'est pas statique. Le résultat de `'LARGE` était toujours un flottant, même dans un contexte fixe (`ST'FIRST > -ST'LARGE`) : la comparaison portait sur des représentations d'échelles différentes.

- Contexte fixe : le résultat est `(2 ** B - 1) * R` smalls de la spécification, ramené aux smalls du contexte par `RAPPORT_SMALLS` (nouvelle procédure, rapport entier `K` ou inverse `1 / K`, exact par `ENTIERS_EXACTS`).
- Contexte flottant, small du modèle sur 64 bits : inchangé (`MSN / MSD`).
- Contexte flottant, small du modèle hors de 64 bits : `(2 ** B - 1) * R` converti en flottant, multiplié par le small d'implémentation émis exactement (`CODE_VALEUR_STATIQUE`).

## 4. Attributs d'un type formel dans une instance (c35a04n, c35a06n–s, c35a05q)

Les instances sont des copies (`GEN_SUBS.SUBSTITUTE`) que le frontal ne reparcourt pas. Un attribut `T'SMALL`, `T'LARGE`, `T'SAFE_LARGE`… dont le préfixe est le formel n'était donc jamais plié, même quand l'actuel est statique : l'expanseur le calculait en flottant, faux dans un contexte fixe et faux au-delà de 2 ** 53.

`ATT_WALK.REPLIER_ATTRIBUT` (nouvelle, appelée par `SUBSTITUTE` sur chaque `DN_ATTRIBUTE` copié) plie, comme hors générique, les attributs MANTISSA, LARGE, SMALL, SAFE_SMALL, SAFE_LARGE, FORE, AFT, DELTA d'un préfixe qui désigne maintenant un type fixe, y compris `T'BASE'A`. Elle appelle `CHECK_PREFIX_AND_ATTRIBUTE` (avec `IS_FUNCTION => False`), qui ne plie que ce qui est statique : un sous-type à bornes dynamiques garde ses attributs dépendant des bornes à l'exécution, mais SMALL et SAFE_* (qui ne dépendent que du delta et de la base) sont pliés.

## 5. Small d'implémentation sous 2 ** (-63) (c35a03b/c)

`DEF_WALK.COMPUTE_IMPL_SMALL` partait de `2 ** (-63)` et doublait tant que le small restait inférieur au delta. Pour un delta 2.0 ** (-64), le small restait `2 ** (-63)`, plus grand que le delta (LRM 3.5.9 : small ≤ delta), et la mantisse valait 62 au lieu de 63. Le small est maintenant d'abord divisé par 2 tant qu'il dépasse le delta.

## 6. 'FORE, et STANDARD."*" en notation préfixée

- **'FORE** (c35a05a/d/q) : la valeur pliée comptait les chiffres de la partie entière d'une borne avec la convention « aucun chiffre » sous 1, d'où 'FORE = 1 pour `RANGE -0.5 .. 0.5`. LRM 3.5.10 : signe plus les chiffres de la partie entière de la plus grande borne en valeur absolue, au moins un (« 0 »). Le calcul est refait dans `ATT_WALK` (branche FORE) : 2 pour ±0.5, 6 pour ±10_000.0. `DIGITS_IN_INTEGER_PART` n'est plus appelée.
- **STANDARD."*" (X, Y)** (c35a08b) : l'interception fixe × fixe de `CONVERSIONS` (F-D) n'examinait que le désignateur nu ; avec un nom sélectionné, l'appel passait à la garde de `APPELS` (`PROGRAM_ERROR`, appels.adb:376). `FIXES.NOM_OPERATEUR` (nouvelle) rend le désignateur d'un `DN_SELECTED` ; elle est employée dans l'interception et dans `CODE_FIXED_MUL_DIV_CONVERSION`.

## 7. 2 ** N à l'exécution, N = 0 (TLALOC lui-même)

c35a06d passait avec T1 et échouait avec T2 : le nombre nommé `((2.0 ** 62 - 1.0) + 2.0 ** 62) * 2.0 ** (-10)` était émis `2#1.0#E+50` par T2 au lieu de `2#1.0#E+53`. En isolant `ENTIERS_EXACTS` et la boucle de `CODE_VALEUR_FLOTTANTE` dans un programme compilé par gnat puis par TLALOC, la divergence apparaît pour `S = 0` : `PUISSANCE_2 (0)` rendait 0.

Cause : l'expanseur code `2 ** N` (base littérale 2) par `DEC ; SHL`, c'est-à-dire `2 SHL (N - 1)`. Pour `N = 0`, le décalage vaut -1, masqué à 63 sur x86-64 : `2 SHL 63 = 0`. Correction : `SHL ; LI 1 ; SHR`, soit `(2 SHL N) SHR 1` (décalage logique), juste pour `N` de 0 à 62. Le défaut touchait tout programme compilé par TLALOC, et TLALOC autocompilé (`ENTIERS_EXACTS`, donc les valeurs statiques réelles émises par T2). Les opérations SHL et SHR existent dans les trois émetteurs et dans les macros fasmg.

## 8. Validation (contre la référence du lot 104)

| Contrôle | Résultat |
|---|---|
| Série C, T1 (`camp_105l`) | **1 857** PASSED (1 825 → 1 857), 0 perdu, 32 gagnés, tous c35a* |
| Série C, T2 (`camp_105lt2`) | **1 857** PASSED, 0 perdu, 32 gagnés |
| Divergence T1/T2 | seule c36202c, déjà là (gnat : `'VALUE` hors `INTEGER`) ; les neuf c35a* divergents du lot 104 passent des deux côtés |
| Série A (`camp_105l_a`) | 112, 0 perdu |
| Série B (`camp_105lb`) | 1 061 + 29 justes, verdicts identiques au lot 104 ; `compare_b.py` : critère tenu |
| Témoins | **193 / 203** avec T1 et avec T2 (+ `fixe105`, qui plante avec le compilateur du lot 104) |
| Point fixe T2 = T3 | 11 974 360 octets |
| Deux compilateurs | `T_b` = T2t ; `T_a` ≠ T2t (11 973 752 octets), expliqué : les seules différences des `.FINC` sont 30 sites `2 ** N` (`DEC` contre `LI 1 ; SHR`), § 7 |
| fasmg `-p50` | 11 984 336 octets, 23 passes |
| Amorçage | les sources du lot 105 sont compilées par le T2 du lot 104 (étape `a` de `deux_compilateurs.sh`) |

## 9. Reste de la série C (hors tasking, retirés, non applicables, bibliothèque, DELAY)

Les c35* restants ne sont plus des attributs fixes : c35106a (type énuméré de plus de 256 littéraux, `EMIT_FAULT` à l'émission), c35404d et c35713b/d (`NA_REJET` légitimes, types absents de l'implémentation), c35705l… c35802z (`NA_REJET` : flottants trop grands pour l'implémentation). Prochaine famille selon le plan : représentation (cd1*, cd2*, bd1*, bd2*).
