# Lot 104 : harnais élargi, nouvelle référence ; domaine d'un case sur un type privé

*6 décembre 2026. Points 1 et 2 du plan accepté par l'utilisateur (« lot 104, points 1 et 2 ») : élargir le harnais aux tests jamais lancés et établir la nouvelle référence, puis corriger c54a04a, refusé à tort depuis le lot 102. Hors périmètre, convenu : le système de bibliothèque et la reprise d'erreur sophistiquée, repris à part, ainsi que le tasking.*

## 1. Harnais élargi (hors dépôt : `acvc_campagne/`, copie dans `claude/outils/`)

Les expressions des noms de fichiers exigeaient quatre chiffres après le chapitre (`[cb][0-9a-e]\d{4}[a-z]`). Les tests dont la section contient une lettre n'étaient pas inventoriés : `c35a02a`, `c4a010a`, `c54a42a`, `b2a003a`, `b54a01a`… Les trois formes de l'ACVC sont maintenant admises :

```python
r'^(c[0-9a-e](?:\d{4}|[0-9a-z]\d{3}|\d[a-z]\d{2})[a-z])(\d|[a-z])?(m)?\.(ada|dep|tst)$'
```

Elles le sont dans `RE_FICHIER` et `re_fichier (serie)` (séries C et A), dans `RE_B_FICHIER` (série B) et dans `RE_RETIRE` (liste des tests retirés, en majuscules).

**Contrôle.** L'inventaire élargi contient exactement l'ancien, avec les mêmes fichiers et les mêmes statuts, plus les nouveaux : 314 tests C, 27 tests A, 154 tests B.

## 2. Nouvelle référence (compilateurs du lot 103)

Les campagnes de référence du lot 103 ont été copiées puis complétées avec le harnais élargi. `lance` garde les verdicts déjà obtenus et ne lance que les tests neufs.

| Série | Ancienne référence (lot 103) | Référence élargie (lot 103) |
|---|---|---|
| C, T1 (`camp_103w`) | 1 614 PASSED | **1 824 PASSED** (2 521 tests inventoriés, dont 284 tasking, 74 retirés) |
| C, T2 (`camp_103wt2`) | 1 614 PASSED | **1 824 PASSED** |
| A (`camp_103w_a`) | 94 PASSED | **112 PASSED** (150 inventoriés) |
| B (`camp_103wb`) | 980 + 25 justes | **1 061 + 29 justes** (1 397 inventoriés), 234 manqués, 44 arrêts syntaxiques, 1 plantage du frontal (bd2a01c, présent aussi avec le compilateur du lot 103) |

C'est contre cette référence élargie que le lot 104 et les suivants sont jugés : `resultats_b_lot103w.tsv` et les `resultats.tsv` des campagnes `camp_103w*`.

## 3. Domaine d'un case sur un type privé (c54a04a)

Au lot 102, `DOMAINE_DU_CASE` prenait le sous-type de l'objet, et à défaut son type de base. Pour un objet d'un type privé (`VLT : P.LT`, avec `LT` complété par `NEW INTEGER RANGE 0 .. 1`), le sous-type est la vue privée. Ce n'est pas un scalaire, et le type de base retenu était donc `INTEGER` en entier : `WHEN 1 | WHEN 0` paraissait incomplet (`MISSING CHOICES`). Le programme est légal, car le corps du paquetage voit le type complet.

`REQ_UTIL.VUE_SCALAIRE` suit la vue complète (`SM_TYPE_SPEC` d'un privé, `XD_FULL_TYPE_SPEC` d'un incomplet) quand elle est connue. Elle est appliquée au sous-type de l'objet et au type de base dans `DOMAINE_DU_CASE`, ainsi qu'au discriminant d'une partie variante (`DEF_WALK.WALK_COMP_LIST`). c54a04a passe.

Ce défaut était invisible : le test n'était pas lancé. C'est la meilleure justification de l'élargissement.

## 4. Validation (contre la référence élargie)

| Contrôle | Résultat |
|---|---|
| Série C, T1 (`camp_104l`) | **1 825** PASSED, 0 perdu, 1 gagné (c54a04a) |
| Série C, T2 (`camp_104lt2`) | **1 825** PASSED, 0 perdu, 1 gagné |
| Série A (`camp_104l_a`) | 112, 0 perdu |
| Série B (`camp_104a`) | 1 061 + 29 justes, verdicts identiques ; `compare_b.py` : critère tenu |
| Témoins | 192 / 202 avec T1 et avec T2 |
| Point fixe T2 = T3 | 11 935 112 octets (+2 776) |
| Deux compilateurs | `T_a` = T2t, `T_b` = T2t |
| fasmg `-p50` | 11 944 848 octets, 23 passes |

**Divergences T1/T2 parmi les tests neufs.**
- Neuf tests c35a* (attributs des types à virgule fixe) échouent avec T1 (FAILED ou EXEC_EXCEPTION) et plantent à la compilation avec T2 (COMPIL_PLANTE) : un calcul du frontal déborde sans doute avec T2 alors qu'il passe avec gnat. Ils relèvent de la famille c35a*, à traiter.
- c36202c était déjà divergent (gnat : `'VALUE` hors `INTEGER`).

## 5. État par séries, hors périmètre exclu

**Série C : 97 tests non réussis, hors tasking, retirés et non applicables.**
- Écartés (bibliothèque) : ca1022a, ca1105b, ca3006c/d, ca3009a, ca5006a, c86002a/b (unité nommée `STANDARD`).
- Écartés (`DELAY`, lié au tasking) : c96001a, c96005d/e, c96007a, c96008a.
- Reste, **84 tests** :

| Tests | Nombre | Sujet |
|---|---|---|
| c35* | 33 | 32 c35a* (virgule fixe) et c35106a (énumération à plus de 256 littéraux) |
| cd2*, cd1* | 18 | représentation, `'SIZE` |
| c4a* | 6 | réel universel |
| c46*, c87*, cb1* | 3 chacun | conversions, surcharge, exceptions |
| c36*, c45*, c52*, c64* | 2 chacun | |
| c32, c37, c38, c41, c43, c55, c83, cc1, cda, ce3 | 1 chacun | |

**Série A : 112 / 150.** Restent a74106a (CODE_KO, symbole dupliqué), a74205e (TROU `CODE_SLICE`) et a39005g, ae2101c/h (`.dep` multi-unités, à examiner : peut-être la bibliothèque).

**Série B :** 234 manqués, dont les 64 tests neufs (représentation 33, visibilité 15, lexique 12, `case` 8).

## 6. Suite

Comme convenu, par familles, de la plus nombreuse à la plus petite :
1. c35a* (virgule fixe, T1 et T2) ;
2. représentation (cd1*, cd2*, bd1*, bd2*) ;
3. série B : visibilité (b83), lexique (b2a), `case` (b54) ;
4. les isolés de la série C, puis la série A ;
5. c4a* (précision du réel universel).

La liste de ce qui est écarté (bibliothèque, reprise sophistiquée, tasking) est tenue dans la passation.
