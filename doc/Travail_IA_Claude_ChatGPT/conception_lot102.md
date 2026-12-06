# Lot 102 : série B, corps exigés, constantes différées, choix d'un case et d'une partie variante ; privé complété par un dérivé contraint

*6 décembre 2026. Après le lot 101 (`camp_101m`) : 929 + 22 tests B justes, 206 B_MANQUE, 623 lignes `ERROR` manquées. Périmètre : la suite de `conception_lot101.md` § 10 (« on continue ») : le défaut de l'expanseur relevé au lot 101, puis les tests manqués des sections 7.3, 7.4.3 et 3.7.3, enfin l'étude de la reprise après erreur de syntaxe.*

## 1. Bilan

| Verdict B (T1) | Lot 101 | Lot 102 |
|---|---|---|
| B_PASSED + B_PASSED_PLUS | 929 + 22 | **945 + 23** |
| B_MANQUE | 206 | 189 |
| B_ARRET_SYNTAXE | 61 | 61 |
| B_REFUS_OK | 0 | 0 |
| COMPIL_PLANTE, COMPIL_DELAI | 0 | 0 |
| Lignes `ERROR` manquées | 623 | **538** (−85) |

Transitions : 17 B_MANQUE deviennent B_PASSED ; b63005c passe de B_PASSED à B_PASSED_PLUS (cascade : un corps refusé, `RENAMES` en guise de corps, laisse sa déclaration sans corps). `compare_b.py` : critère tenu. Les 17 tests gagnés :
b37302a, b37309b, b37310b, b37311a, b63005a, b63005b, b73001a, b73001b, b73001c, b73001e, b73001f, b73001g, b74303a, b74304a, b74304b, b74304c, b91003a.

**Série A : 94 / 99** (92 au lot 101) : a71004a et a74105b, qui plantaient, passent grâce au § 5.

## 2. Corps exigés (LRM 3.9, 7.1, 7.3, 9.1)

`REQ_UTIL.VERIFIER_CORPS (DECL_S, ITEM_S, SITE)` : toute déclaration de la liste `DECL_S` qui exige un corps doit l'avoir (ou sa souche) dans `ITEM_S`.
- **Ce qui exige un corps** (`DECL_EXIGE_CORPS`) : une déclaration de sous-programme (ni renommage, ni instance, ni `pragma INTERFACE`), une tâche (unique ou type), un sous-programme générique, un paquetage ou un paquetage générique dont la spécification déclare l'un de ceux-là, ou un type incomplet de la partie privée non complété dans celle-ci (`PAQUETAGE_EXIGE_CORPS`, b73001c/g).
- **Deux appels.**
  - Fin d'une partie déclarative : corps de sous-programme, de paquetage ou de tâche (`DN_BLOCK_BODY`), instruction bloc (`DECL_S` = `ITEM_S`). Ce sont les tests b73001.
  - Fin d'un corps de paquetage : les déclarations des parties visible et privée de la spécification contre la partie déclarative du corps. Ce sont les tests b63005a/b et b91003a.
- **Corps trouvé.** Pour un sous-programme, déclaration et corps sont appariés par homographie (`GET_PRIOR_HOMOGRAPH_DEF`) ; `NOD_WALK` note alors la déclaration (`REQ_UTIL.NOTER_CORPS`, liste du corps de `REQ_UTIL`), ce qui distingue les surcharges (b63005a, cas 3 : une fonction `PR1` ne tient pas lieu de la procédure `PR1`). Pour un paquetage, une tâche ou un générique, un corps de même nom dans `ITEM_S` suffit.
- **Pas de nouvel attribut dans l'arbre.** Un premier essai posait `XD_BODY` sur la déclaration : la copie d'un générique suivait l'attribut jusqu'au corps et plantait (`NOEUD INVALIDE EN COPIE GENERIQUE`, bc3011b). L'attribut `XD_BODY` existant n'était posé que sur le nom du corps lui-même : sans liste à part, tous les sous-programmes déclarés puis définis étaient signalés (67 tests passaient en B_PASSED_PLUS, et le corps de TEXT_IO était refusé).
- **Une déclaration déjà en erreur** (définition marquée) n'est pas signalée (b61003a, b63010a : spécification après le corps).

**Position de l'erreur.** L'arbre ne garde la position ni du `BEGIN` ni du `END` :
- fin d'une partie déclarative : la première instruction, qui est d'ordinaire la ligne suivant le `BEGIN` ;
- fin d'un corps de paquetage : la fin de son dernier élément (le `END` d'un corps), à défaut la ligne `PACKAGE BODY`.

b73001d et b73001h gardent une ligne manquée : une ligne blanche sépare le `BEGIN` de la première instruction.

## 3. Constantes différées (LRM 7.4.3)

- **Lieu.** Le type privé d'une constante différée est déclaré dans la partie visible du même paquetage (`DEFERRED CONSTANT OF A PRIVATE TYPE DECLARED IN ANOTHER PACKAGE`, b74301a ; région du nom du type comparée à celle de la déclaration).
- **Conformité.** La déclaration complète reprend la même marque de type ; une contrainte y est permise (c74307a, perdu par un premier essai qui l'interdisait). `REQ_UTIL.NOTER_DIFFEREE` garde le couple (constante, définition de la marque) ; `NOD_WALK.CONFORMER_DIFFEREE` compare (`FULL DECLARATION DOES NOT CONFORM TO THE DEFERRED CONSTANT`, b74303a).
- **Emploi avant la déclaration complète.** Il n'est permis que dans la valeur par défaut d'un composant d'article ou d'un paramètre de sous-programme. `VIS_UTIL.DEFAUT_PERMIS` est posé par `FINISH_PARAM_S` (paramètres, discriminants) et `DEF_WALK.WALK_COMP_LIST` ; `VIS_UTIL.CONTROLER_DIFFEREE` signale les autres emplois (`DEFERRED CONSTANT USED BEFORE ITS FULL DECLARATION`) : actuel générique, valeur par défaut d'un objet générique, test d'appartenance (b74304a/b/c).
- **Constante jamais complétée.** `VERIFIER_PRIVES` (lot 101), à la fin de la spécification : `DEFERRED CONSTANT … NOT COMPLETED IN THE PRIVATE PART`. Ne sont comptées que les constantes différées acceptées : une déclaration déjà refusée ne fait pas d'erreur en cascade (le premier essai en mettait une sur une ligne `-- OK` de b74301a).

b74301a reste manqué : deux lignes attendent l'erreur sur le `END` d'un paquetage, qui suit une ligne déjà marquée.

## 4. Choix d'un case et d'une partie variante (LRM 3.7.3, 5.4)

`REQ_UTIL.CONTROLER_CHOIX_DISCRETS (ELEMS, DOMAINE)`, appelé pour une instruction `case` (`STM_WALK`) et pour une partie variante (`DEF_WALK.WALK_COMP_LIST`) :
- `OTHERS` seul dans son alternative, et dans la dernière ;
- aucune valeur donnée deux fois (`CHOICE VALUE GIVEN MORE THAN ONCE`, sur le choix fautif, tous signalés) ;
- si le domaine est connu, aucune valeur hors de lui et, sans `OTHERS`, toutes ses valeurs (`MISSING CHOICES (NO OTHERS)`, sur la dernière alternative).

**Domaine** (`DOMAINE_DU_CASE`, LRM 5.4) :
- le sous-type de l'objet nommé, ou la marque d'une expression qualifiée ou d'une conversion, s'il est statique ;
- sinon le type de base, s'il est statique ;
- pour une variante, le sous-type du discriminant, sinon son type de base ;
- un type formel générique (non statique) n'a pas de domaine : seuls `OTHERS` et les chevauchements sont jugés.

Bornes statiques : `BORNES_STATIQUES` (intervalle, sous-type nommé ou contraint, valeurs pliées comparées par `UARITH`). Un choix non statique, déjà signalé au lot 98, arrête le contrôle. Un choix d'un autre type (déjà refusé) est ignoré : b37302a avait une ligne `-- OK` prise pour un doublon de `NEW_INT'(5)`.

Les sources de TLALOC passent ces contrôles sans retouche (point fixe atteint du premier coup). Les tests `case` de la série B (b54a*) ne sont pas lancés par le harnais : voir le § 7.

b37301i reste manqué : `OTHERS` non dernier est une erreur de syntaxe pour TLALOC, signalée à l'alternative suivante.

## 5. Expanseur : privé complété par un dérivé d'article contraint (relevé au lot 101)

`TYPE P1 IS PRIVATE` complété par `TYPE P1 IS NEW CREC`, `CREC IS DREC (2)` : le record dérivé anonyme (nom source : `P1`, le nom privé) n'a pas de disposition propre et n'était jamais élaboré (`CD_LEVEL` absent). Trois retouches :
- `RACINE_DERIVEE` reconnaît aussi le nom privé (`SM_FIRST` du nom complet) pour remonter au record qui porte la disposition ;
- `CODE_CONSTRAINED_RECORD_DECL` pose `CD_LEVEL` sur les records dérivés intermédiaires : le namespace qu'il émet (`use__info`, `SIZ__`, `size`, composants) leur sert de disposition (résultat de fonction, patron d'objet) ;
- `CODE_VC_NAME` traite un objet d'un type privé complété par un sous-type contraint comme un objet d'un sous-type nommé (son patron), et non comme un sous-type anonyme.

Essai `pcr` ; a71004a et a74105b (série A) passent.

## 6. Reprise après erreur de syntaxe : étude

**Gisement.** 91 tests B ont des lignes `ERROR` jamais examinées parce que l'analyse s'arrête à la première erreur de syntaxe : 678 lignes en tout.
- 61 sont B_ARRET_SYNTAXE (tout est juste jusqu'à l'erreur), 30 sont B_MANQUE.
- Le chapitre 2 (lexique) en compte 32, dont b24 : 15 (littéraux numériques).
- Le reste est réparti (b37, b38, b44, b95, bc1, bc3…).

**État.** `IDL.PAR_PHASE` (analyseur LALR à tables, `parse.bin`) appelle `ERROR` et quitte la boucle d'analyse à la première action 0. Sans arbre complet, le frontal ne fait pas d'analyse sémantique.

**Proposition, pour un lot à valider.** Une reprise en mode « détection seule » :
1. Après la première erreur, l'arbre n'est plus construit (actions sémantiques sautées) et l'analyse sémantique reste interdite, comme aujourd'hui.
2. On saute les lexèmes jusqu'à un point de synchronisation (`;`, ou un mot clé qui ouvre une déclaration ou une instruction : `BEGIN`, `END`, `IS`, `WHEN`…).
3. On dépile les états jusqu'à l'un d'eux qui accepte le lexème suivant, puis l'analyse reprend.
4. Les erreurs suivantes sont signalées de même.

Le risque, ce sont des erreurs en cascade sur des lignes `-- OK` (B_REFUS_OK). Contre-mesures : une seule erreur par instruction resynchronisée, aucune erreur pendant les N lexèmes qui suivent une reprise. Aucun changement de grammaire ni de `parse.bin` : tout se passe dans la boucle de `PAR_PHASE`, ce qui préserve l'amorçage. Gain attendu : la plupart des 61 B_ARRET_SYNTAXE et une partie des 30 autres. Les tests où une erreur de syntaxe est suivie d'erreurs sémantiques (b38003a/b, b95032a…) resteraient manqués pour leurs lignes sémantiques.

## 7. Harnais : tests jamais lancés

L'expression des noms de fichiers (`RE_FICHIER`, `RE_B_FICHIER` : `[cb][0-9a-e]\d{4}[a-z]`) exige quatre chiffres après le chapitre. Les tests dont la section contient une lettre ne sont pas inventoriés : `c35a02a`, `c45a01a`, `c54a42a`, `c4a010a`, `b54a01a`, `b2a003a`…
- **Série C : 314 tests jamais lancés.** Rejoués avec un harnais élargi (copie dans `/tmp/harn`, `camp_102x`) :

  | Verdict | Tests |
  |---|---|
  | PASSED | 210 |
  | FAILED | 31 |
  | COMPIL_PLANTE | 16 |
  | EXEC_EXCEPTION | 11 |
  | EXEC_PLANTE | 2 |
  | TROU | 1 |
  | COMPIL_ERREUR | 1 |
  | TASKING | 33 |
  | RETIRE | 9 |

  Environ 62 échecs de la série C hors tasking sont donc restés invisibles.
- **Série B : 154 tests jamais lancés.** 77 + 4 justes, 64 manqués (223 lignes), 5 arrêts syntaxiques, 1 plantage du frontal.

Le harnais officiel n'est pas modifié dans ce lot : l'élargir change la base de comparaison des campagnes (1 891 tests C inventoriés). C'est à décider (§ 9).

## 8. Validation

Critère d'acceptation, avec T1 `T1_102k` (gnat) et T2 `T2_102k`, contre le lot 101 (`camp_101l`, `camp_101lt2`, `camp_101l_a`, `resultats_b_lot101.tsv`, point fixe 11 835 672).

| Contrôle | Résultat |
|---|---|
| Série C, T1 (`camp_102l`) | 1 614 / 1 614, 0 perdu |
| Série C, T2 (`camp_102lt2`) | 1 614 / 1 614, 0 perdu |
| Série A (`camp_102l_a`) | **94 / 99**, 0 perdu, 2 gagnés |
| Série B (`camp_102m`, `--jobs 2`) | 945 + 23 justes, 0 plantage, 0 refus à tort ; `compare_b.py` : critère tenu |
| Témoins | 192 / 202 avec T1, 192 / 202 avec T2 (+ `legal102`) |
| Point fixe T2 = T3 | 11 918 696 octets (+83 024, code ajouté) |
| Deux compilateurs | `T_a` = T2t, `T_b` = T2t |
| fasmg `-p50` | 11 928 368 octets, 23 passes |

**Mise au point.**
- `XD_BODY` posé sur les déclarations : plantage de copie générique (bc3011b), corrigé par une liste à part (§ 2).
- Corps de sous-programme non appariés (le premier `XD_BODY` désignait le corps lui-même) : TEXT_IO refusé, 67 B_PASSED_PLUS. Corrigé avant toute campagne C.
- Conformité des constantes différées trop stricte : c74307a perdu, corrigé (§ 3).
- Erreur de position de déclaration (une variable après les corps) dans le témoin : corrigée.

## 9. Suite

Lignes `ERROR` encore manquées : 189 B_MANQUE, 538 lignes. Par section :
- 3.8 : 55 lignes, 4 tests, bloqués par l'arrêt syntaxique ;
- 3.7.1 : 29 lignes, 2 tests ;
- chapitre 10 (10.1, 10.2, 10.3) : 67 lignes, 18 tests ;
- 14.2 : 23 lignes, 2 tests ;
- chapitre 13 : 33 lignes ;
- 9.7.1 : 16 lignes, 13 tests ;
- 7.4.2 : 15 lignes, 6 tests.

Deux décisions sont à prendre :
1. **Élargir le harnais** (§ 7) : 314 tests C et 154 tests B de plus, dont une soixantaine d'échecs C hors tasking. Cela relancerait la série C.
2. **Reprise après erreur de syntaxe** (§ 6) : environ 600 lignes B en jeu. C'est une modification de `PAR_PHASE` seul, sans changer la grammaire.
