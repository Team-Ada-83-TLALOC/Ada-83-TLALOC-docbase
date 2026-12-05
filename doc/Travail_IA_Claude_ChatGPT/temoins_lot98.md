# Témoins du lot 98

*5 décembre 2026. Lot 98 : `goto`, `exit`, `return` (LRM 5.7 à 5.9), lecture d'un paramètre `out` (6.2), expressions statiques exigées (4.9). Tout est dans le frontal, plus deux sources rendues conformes à 6.2.*

## Résultats

`tous_temoins.sh` : **188 / 198** avec T1 (`C=camp_98g`) et avec T2 (`C=camp_98ht2`). Les dix sans verdict REPORT sont ceux des lots précédents (`array_test1…3`, `mini_sc`, `mini_u4u5`, `multiunit_test`, `retpkg1`, `sublvl_test`, `test_ren0`, `visel_test`).

## Témoins modifiés : `d6fin1.ada`, `recdyn2d1.ada`

Leur procédure `SOMME` accumulait dans un formel `S : OUT INTEGER` (`S := S + …`), lecture interdite en Ada 83 (LRM 6.2) et désormais refusée. Le formel passe en `IN OUT`, et l'objet `S` de l'appelant est initialisé à 0. Les deux témoins passent avec le T1 du lot 97 comme avec celui du lot 98.

## Nouveau témoin : `legal98.ada`

Programme légal que les contrôles du lot 98 doivent accepter. Il passe avec le T1 du lot 97 comme avec celui du lot 98.

- **`goto` (5.9).** `SAUTS` : retour à `<<DEBUT>>` depuis une boucle, saut vers `<<FIN>>` depuis un bloc dans une boucle ; `AUTRES_SAUTS` : `goto` en avant dans la même suite ; même étiquette `DEBUT` dans les deux corps.
- **`exit` (5.7).** `EXIT EXTERNE WHEN …` depuis une boucle interne, `EXIT WHEN …` depuis un bloc dans la boucle.
- **`return` (5.8).** Avec expression dans une fonction (y compris dans une alternative de `case`), sans expression dans une procédure.
- **Paramètres `out` (6.2).** `SORTIE (E : OUT ENR; T : OUT TAB; C : OUT COMPOSE; B : OUT BOOLEAN)` lit `E.D`, `E.D IN CHAUDE`, `T'RANGE`, `T'FIRST`, `T'LAST`, `T'LENGTH`, `C.T'LENGTH`, `C.L`, `C.T'RANGE`, `E'CONSTRAINED`, et écrit des composants ; `RELAIS (X : OUT INTEGER)` passe `X` en actuel `out` ; `ACCES (A : IN OUT ACC; …)` lit `A'LENGTH`, `A'FIRST`.
- **Statique (4.9).** Nombres nommés (`4 * 25`, `COULEUR'POS (NOIR) + MINI'POS (MINI'LAST)`, `2.0 ** 3 * 0.5`, `PETIT'POS (PETIT'(7)) - 1`) ; bornes de types entier et fixe ; choix de partie variante (`CHAUDE`, constante `C_BLEU`, `COULEUR'LAST`) ; choix de `case` (constante, `COULEUR'SUCC (ROUGE)`, sous-type `MINI`, intervalle `4 .. C_SEPT`, `PETIT'(8)`, `PETIT'LAST`).

Le premier état du témoin renommait le formel `T : OUT TAB` (`R : TAB RENAMES T`) : il levait `CONSTRAINT_ERROR` selon la disposition du code, avec le T1 du lot 97 aussi. C'est un défaut de l'expanseur, sans lien avec le lot (bornes d'un formel tableau non contraint renommé lues au hasard ; `conception_lot98.md` § 8). Le témoin ne renomme plus le formel.
