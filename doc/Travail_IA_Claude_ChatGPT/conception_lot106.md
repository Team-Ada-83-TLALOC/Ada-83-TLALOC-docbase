# Lot 106 : clauses de représentation (familles cd1*, cd2*, bd1* à bd5*)

*6 décembre 2026. Point 3 du plan accepté par l'utilisateur, deuxième famille : la représentation. Hors périmètre, convenu : système de bibliothèque, reprise d'erreur sophistiquée, tasking.*

## 1. Bilan

| Série | Avant (lot 105) | Après | Détail |
|---|---|---|---|
| C, T1 et T2 | 1 857 | **1 869** | cd1c03h/i, cd1c04a, cd2a32c/g, cd2a52e/f/j, cd2a54e/j, cd2a81a, cd2a83a gagnés ; cd2a84a/e/i/j/o deviennent `NA_REJET` (taille d'accès de 8 bits refusée sur la ligne `N/A => ERROR`) |
| B | 1 061 + 29 justes | **1 103 + 29** | +42 : bd1b01a, bd1b03c, bd1b04d, bd1b05e, bd1b06j, bd2a01c/h, bd2a03a/b, bd2a11a, bd2a12a, bd2a13a/b, bd2a25a, bd2a35a, bd2a45a, bd2a55a/b, bd2a67a, bd2a77a, bd2a85a/b, bd2b01c, bd2b02a, bd2c01d, bd2c02a, bd2c03a, bd2d01c, bd2d02a, bd3001b/c, bd3002a, bd3003a, bd4002a, bd4006a, bd4007a, bd4008b, bd4009a, bd5101a/b/c, et b91001g ; plus aucun plantage du frontal (bd2a01c) |

Restent dans la famille : cd1c04e (clause de record d'un dérivé, champs hors du mot unique : limite connue du modèle du lot 90) ; bd2b03a, bd2d03a, bd4003a (clause après un corps : arrêt syntaxique, domaine de la reprise d'erreur) ; bd5002a/f (`SYSTEM` non nommé par une clause `with` de l'unité : bibliothèque) ; bd7*, bd9* (paquetage `SYSTEM`, corps de sous-programme d'interface), hors famille.

## 2. Occurrences forçantes (LRM 13.1(6))

Une clause de représentation d'un type ne peut suivre une occurrence forçante du type, d'un de ses sous-types, ou d'un type qui a un sous-composant du type. Le frontal n'en tenait aucun compte.

`REQ_UTIL.FORCER (T)` note le type de base (vue complète) dans une table de hachage par page et ligne du nœud (1 021 listes, état du corps de `REQ_UTIL`, réélaboré à chaque `COMPILE`). Forcer un tableau force son composant et ses indices ; forcer un article, ses discriminants et ses composants, variantes comprises. `EST_FORCE (T)` interroge la table. Points de forçage :

- déclaration d'objet : variable (pas un composant), constante non différée (`NOD_WALK`) ;
- partie formelle générique : objet formel, type formel (tableau : composant et indices ; accès : désigné) ;
- actuel type d'une instanciation (`INSTANT`, `FORCER_MARQUE`, qui ne suppose pas que l'actuel soit un nom de type : bc3005a) ;
- nom de type dans une expression : `RESOLVE_EXP` est désormais une enveloppe de l'ancien corps (`RESOLVE_EXP_NU`) qui appelle `FORCER_PAR_EXPRESSION` sur le résultat : qualification, conversion, appartenance à une marque, préfixe d'attribut nom de type (`T'BASE'A` compris), allocateur de sous-type.

Les clauses de longueur, d'énumération et de record refusent un type déjà forcé ; une clause de longueur refuse aussi celle que sa propre expression force (`FOR T'SMALL USE SUB_T'DELTA`, bd1b06j). Un littéral d'énumération seul n'est pas un nom de type : `SUBTYPE S IS E RANGE A .. B` ne force pas `E`.

## 3. Préfixe d'une clause (LRM 13.1, 13.2, 13.3, 13.4)

`REP_CLAU.PREFIXE_DE_CLAUSE`, commun aux clauses de longueur, d'énumération et de record :

- un type (`DN_TYPE_ID`, ou privé), ni sous-type ni objet (le préfixe objet faisait planter le frontal : bd2a01c) ;
- pas un incomplet ni un privé avant sa déclaration complète (bd2a01h, bd3001b) ;
- déclaré dans la même partie déclarative, ou la même spécification de paquetage, que la clause : pas un type d'un paquetage ou d'une tâche interne, pas un type de la spécification dans le corps du paquetage (`MEME_PARTIE`, d'après le `DEF` du symbole : `XD_REGION_DEF` et `XD_IS_IN_SPEC`) ;
- ni formel générique ni dérivé, à travers ses parents, d'un formel (`TYPE_FORMEL`, LRM 13.1(10)).

Une clause par aspect et par type : `SIZE`, `STORAGE_SIZE`, `SMALL`, énumération, record (listes du corps de `REP_CLAU`). `STORAGE_SIZE` d'un type accès dérivé : refusé (bd2b01c). Clause d'énumération pour un type qui n'en est pas un : erreur (elle était ignorée en silence).

## 4. Clause `SIZE` (LRM 13.2)

- **Contraintes statiques** (`STATIQUE_POUR_TAILLE`) : le premier sous-type et tous les sous-composants ; indices statiques d'un tableau non contraint ; contrainte de discriminants statique (bd2a11a, bd2a12a, bd2a13a/b).
- **Taille minimale** (`TAILLE_MINIMALE`, une borne inférieure ; 0 si inconnue) : entier ou énumération, nombre de bits des bornes (non signé si la borne inférieure est positive ; valeurs de représentation pour une énumération) ; fixe, bornes en smalls, à un small près (borne non nombre modèle) ; flottant, 16, 32 ou 64 bits selon les chiffres (3, 6, au-delà ; cd1009c donne 16 bits à `DIGITS 1`) ; accès, 64 ; article, somme des composants ; tableau contraint statique, nombre de composants fois leur taille. `SIZE` plus petit : `SIZE TOO SMALL` (bd2a25a à bd2a85b). Les cd2a84* (taille d'accès de 8 bits, ligne `N/A => ERROR`) deviennent non applicables, comme l'ACVC le prévoit.

## 5. Clause de record (LRM 13.4)

Position statique (bd4006a) ; une clause par composant (bd4007a) ; composant à contraintes statiques (bd4008b) ; pas de recouvrement entre composants qui coexistent (`BITS_DE`, `VARIANTE_DE` : deux composants de variantes différentes peuvent partager leur place ; règle indulgente pour les variantes imbriquées : jamais d'erreur à tort) (bd4009a).

## 6. Clause d'adresse d'une entrée (LRM 13.5.1)

Une entrée d'interruption n'a que des paramètres `in` (bd5101a/b/c, qui faisaient planter l'expanseur).

## 7. Expanseur

- **`A (I)'FIRST`, `A (I)'LENGTH`, `A (I)` accès à un tableau non contraint** (cd2a81a, cd2a83a) : le préfixe indexé passait par `CODE_PREFIXE_TABLEAU_EVALUE` (refus : préfixe non tableau) ; il suit maintenant le chemin Q1b (bornes lues dans l'en-tête du désigné) quand `PREFIXE_ACCES_TABLEAU` le reconnaît.
- **`T'SIZE` d'un dérivé d'un privé à clause propre** (cd1c04a, cd2a32c/g) : la vue privée du dérivé n'a ni type complet ni `CD_IMPL_SIZE`, et l'expanseur lisait le patron du parent. Le frontal note la clause (`REQ_UTIL.NOTER_TAILLE`, l'expression : une `SEQ_TYPE` ne range que des nœuds), `ATT_WALK` plie `T'SIZE` d'après elle, et `CODE_SIZE` émet la valeur pliée pour un préfixe privé.
- **`'SIZE` d'un composant à sous-type anonyme** (`INTEGER RANGE 0 .. 127`, cd1c03h/i : signal 11) : le patron est celui du type nommé (`STANDARD._INTEGER`), mais le niveau lu était celui du sous-type anonyme (1 au lieu de 0). `CODE_SIZE` prend le niveau du type nommé quand les deux patrons portent le même nom.
- **Bornes d'un fixe dans un champ étroit** (cd2a52e/f/j, cd2a54e/j) : `DELTA 2.0 ** (-4) RANGE 0.0 .. 8.0`, `SIZE 7` : la borne supérieure vaut 128 smalls, rangée dans un octet signé (-128) ; tout contrôle de gamme échouait. `EMIT_FIXED_TYPE_INFO` ramène une borne à un small au-delà du champ au dernier nombre modèle (127), comme pour 2 ** 63 au lot 105.

## 8. Témoin

`legal106.ada` : clauses après des occurrences non forçantes, tailles minimales légales, clause d'énumération dans la partie privée, dérivé d'un privé à `SIZE` propre, `'SIZE` d'un composant à sous-type anonyme, `AP (I)'FIRST`, 2 ** N.

## 9. Validation (contre la référence du lot 105)

| Contrôle | Résultat |
|---|---|
| Série C, T1 (`camp_106l`) | **1 869** PASSED (1 857 → 1 869), 0 perdu, 12 gagnés |
| Série C, T2 (`camp_106lt2`) | **1 869** PASSED, 0 perdu, 12 gagnés |
| Divergence T1/T2 | seule c36202c, ancienne |
| Série A (`camp_106l_a`) | 112, 0 perdu |
| Série B (`camp_106lb`) | **1 103 + 29** justes (+42), 192 manques, 0 plantage (1 au lot 105) ; `compare_b.py` : critère tenu |
| Témoins | **194 / 204** avec T1 et avec T2 (+ `legal106`, qui plante à la compilation avec le compilateur du lot 105) |
| Point fixe T2 = T3 | 12 111 848 octets (+137 488 : le code neuf du frontal) |
| Deux compilateurs | `T_a` = T2t, `T_b` = T2t |
| fasmg `-p50` | 12 121 720 octets, 23 passes |

**Essais intermédiaires.** Un premier minimum de 32 bits pour tout flottant de 6 chiffres ou moins faisait perdre cd1009c (`DIGITS 1` sur 16 bits) : minimum ramené à 16 bits jusqu'à 3 chiffres. Le forçage d'un actuel générique par `GET_BASE_TYPE` faisait planter le frontal sur un actuel qui n'est pas un type (bc3005a, illégal) : `FORCER_MARQUE` ne suppose plus rien.

## 10. Suite

Selon le plan : série B visibilité (b83), lexique (b2a), `case` (b54) ; isolés de la série C (dont c35106a, énumération de plus de 256 littéraux, et cd1c04e, clause de record générale) ; série A (a74106a, a74205e) ; c4a* en dernier.
