# Étude : reprise après erreur dans TLALOC

*6 décembre 2026. Étude seule, aucun changement de TLALOC. À reprendre quand les séries ACVC hors tasking seront terminées. Sources lues : dépôt TLALOC (état « lot 101 » sur GitHub), `conception_lot102.md` § 6, `conception_lot103.md`, `resultats_b_lot103.tsv`, dépôt Ada Minus (`src/veyacc/veyaccpar`, `y8.c`, `src/libvy`, `src/front`).*

## 1. Conclusion

1. **La reprise n'est pas exigée par l'ACVC.** Un test B est réussi si chaque construction illégale est détectée. Quand un compilateur ne retrouve pas toutes les erreurs « à cause de sa reprise », la procédure officielle prévoit de **scinder** le test en tests plus petits (rubrique *Split tests* des rapports de validation ; procédures de validation, version 5.0). Les compilateurs validés des années 1980 en ont usé : 6 tests scindés pour l'un, 14 pour un autre.
2. **TLALOC n'en est plus à « la première erreur ».** Le lot 103 (autre session, ce jour) a posé une reprise en mode panique, en vérification seule. Il reste 257 lignes `ERROR` masquées, dans 38 tests B_ARRET_SYNTAXE et une vingtaine de B_MANQUE.
3. **Ada Minus et gnat font le même choix de fond que le lot 103** : après une erreur de syntaxe, plus d'analyse sémantique. Ada Minus répare l'entrée (insertion, suppression) mais n'exécute plus ses actions sémantiques ; gnat ne tente la sémantique que sur demande (`-gnatq`), en prévenant qu'elle risque alors de planter.
4. **Le gain restant est surtout lexical.** Environ 129 des 257 lignes masquées sont au chapitre 2. Une réparation dans le lexeur (signaler, puis rendre un lexème valide) les débloquerait à peu de frais, l'arbre restant intact.
5. **Une réparation à la Röhrich est faisable**, avec ou sans changement de `parse.bin`. Elle améliore les messages et la tenue de la structure, mais ne vaut pour l'ACVC que quelques dizaines de lignes.
6. **L'analyse sémantique après une erreur de syntaxe** est le seul palier coûteux et risqué (refus à tort sur des lignes `-- OK`). L'ACVC ne la justifie pas : la scission des tests donne le même résultat sans toucher au compilateur.

## 2. État des lieux

### 2.1 L'analyseur (dépôt, lot 101)

- `IDL.PAR_PHASE` (`src/par_phase/idl-par_phase.adb`, 879 lignes) : boucle LALR(1) à tables dans `PARSE_COMPILATION`. À l'action 0, `ERROR` puis `exit`.
- Tables (`grmr_tbl.ads`) : `ST_TBL (état)` pointe dans `AC_SYM` / `AC_TBL`. Les décalages suivent, clos par un symbole nul dont l'action est le **défaut** de l'état (erreur ou réduction). Les « goto » des non-terminaux sont rangés avant ce point. Les terminaux acceptés explicitement par un état se lisent donc directement dans les tables.
- Les actions sémantiques (`BUILD_TREE`) sont codées dans `AC_TBL`, avant chaque réduction. Elles travaillent sur `SEMSTAK` (100 éléments), alimentée au décalage des lexèmes porteurs de sens (identificateurs, littéraux).
- Lexique : une erreur lexicale rend `LT_ERROR`, que la grammaire refuse ; elle devient une erreur de syntaxe.
- Enchaînement (`tlaloc.adb`) : `PAR_PHASE`, `LIB_PHASE`, `SEM_PHASE`, `EXPANDER`, puis `ERR_PHASE`. Sans arbre complet, rien après l'analyse syntaxique.
- Générateur (`src/lalr_tools`, environ 2 700 lignes) : lit la grammaire, construit les états LALR et écrit `parse.bin`.

### 2.2 Après le lot 103

D'après `conception_lot103.md` (le dépôt public n'a pas encore ce lot) : mode reprise sans arbre, synchronisation sur `;` ou mot clé de structure, pile d'états remise à une borne copiée, filtres anti-cascade. Les tables et la grammaire n'ont pas changé.

| Série B (T1) | Lot 102 | Lot 103 |
|---|---|---|
| B_PASSED + B_PASSED_PLUS | 945 + 23 | 980 + 25 |
| B_ARRET_SYNTAXE | 61 | 38 |
| Lignes jamais examinées | 678 | 257 |

### 2.3 Les 257 lignes masquées (colonne `masquees` de `resultats_b_lot103.tsv`)

| Famille | Lignes | Tests principaux |
|---|---|---|
| Chapitre 2 (lexique) | 129 | b25002a (26), b26005a (22), b24204a (13), b24007a (9), b24009a (8), b24104a, b24205a, b24206a (7 chacun) |
| b48002a (allocateurs) | 48 | un seul test |
| ba1001a (symbole d'opérateur comme unité) | 20 | un seul test, plusieurs fichiers |
| Autres | 60 | b44004a/b/c (15), b95032a (7), b32103a (4), bc1013a (4), b33301b, b56001a, bc3005b, be2210a, be2413a (3 chacun)… |

La **nature** de chaque ligne (lexicale, syntaxique manquée par la reprise, ou sémantique) n'est pas relevée. C'est le premier travail à faire (§ 5, étape 0) : il décide de tout le reste.

## 3. Ce que font les autres

### 3.1 Ada Minus (VEYACC, Delft)

Méthode de Röhrich, en trois pièces :

- **Fonction de terminaison** (`y8.c`, 139 lignes, dans le générateur). Pour chaque état, un terminal qui fait avancer l'analyse vers sa fin : le terminal du premier item si c'est un décalage ; sinon un terminal qui force la réduction voulue (0 pour la réduction par défaut) ; pour un item `A -> alpha . B beta`, le premier terminal d'une règle de `B`. En itérant, on obtient depuis n'importe quelle pile une **suite** de lexèmes qui termine le programme.
- **Réparation** (`veyaccpar`, environ 650 lignes de C). À l'erreur : une fenêtre de 8 lexèmes est lue. On déroule la suite, lexème par lexème, sur une copie de la pile. À chaque pas, et pour chaque position `i` de la fenêtre dont le lexème est accepté, on calcule : coût = suppressions (2 par lexème sauté) + insertions (10 par lexème inséré) − prime (lexèmes de la fenêtre analysés ensuite sans erreur). On retient le minimum. Message : « inserted… », « deleted… », « replaced… with… ».
- **Seule l'entrée change.** La pile d'analyse n'est pas touchée : les lexèmes insérés et le reste de la fenêtre sont remis dans une file que l'analyseur relit.

Deux constats :

- `if (rr_errors == 0) YYreduce (yym);` : dès la première erreur, **les actions sémantiques ne sont plus exécutées**. Le frontal d'Ada Minus (`src/front/1A00.c`) est donc lui aussi en vérification seule après une erreur de syntaxe.
- Les fonctions de coût par défaut (`libvy`) sont des constantes ; le frontal fournit les siennes (`rec_funcs.c`) et `creat_val` pour donner une valeur aux lexèmes insérés.

### 3.2 gnat

Analyseur écrit à la main, par descente récursive. La reprise est locale quand c'est possible ; sinon une exception `Error_Resync` remonte jusqu'à des points de resynchronisation. Par défaut, pas d'analyse sémantique après une erreur de syntaxe ; `-gnatq` la force, la documentation prévenant que l'analyseur sémantique risque alors une erreur interne. Rien n'est transposable à un analyseur à tables, sauf le principe.

## 4. Paliers possibles

Unité : le lot, tel que pratiqué dans le projet. Les gains sont des bornes hautes tant que l'étape 0 n'est pas faite.

| Palier | Contenu | Fichiers | Travail | Gain ACVC | Risque |
|---|---|---|---|---|---|
| A | Panique, sans arbre | `idl-par_phase.adb` | fait (lot 103) | 421 lignes | — |
| B | Réparation lexicale | `lex.adb`, peu de `idl-par_phase.adb` | 1 lot | jusqu'à ~129 lignes | faible |
| C1 | Insertion / suppression par essais, sans arbre | `idl-par_phase.adb` | 1 à 2 lots | une part des ~60 « autres » | moyen (cascades) |
| C2 | Röhrich complet, sans arbre | `lalr_tools`, `grmr_tbl.ads`, `parse.bin`, `idl-par_phase.adb` | 2 à 3 lots | comme C1 | moyen, plus l'amorçage |
| D | Arbre et sémantique après réparation | C1 ou C2, plus `SEM_PHASE` | 3 à 5 lots, puis entretien | les lignes sémantiques masquées | fort (B_REFUS_OK, plantages) |
| E | Scission des tests dans le harnais | outils du harnais | moins d'un lot | toutes les lignes masquées | nul pour TLALOC |

### B. Réparation lexicale

Le lexeur signale lui-même l'erreur, puis rend un lexème **valide de la classe visée** : littéral numérique pour `3#3#` ou `1__0`, chaîne pour une chaîne à caractère de contrôle, etc. L'analyseur ne voit rien, l'arbre est complet. Il faut seulement un drapeau « erreur lexicale vue » pour interdire l'expanseur, et décider si `SEM_PHASE` tourne (la valeur du littéral réparé est arbitraire : la mettre à 0 ou 1 et taire les messages qui en dépendent). Les tests du chapitre 2 sont presque tous purement lexicaux : le gain est le plus sûr du tableau.

### C1. Insertion et suppression par essais

Sans fonction de terminaison. À l'erreur :
1. lire une fenêtre de quelques lexèmes (file d'attente devant `GET_TOKEN`) ;
2. essayer, sur une copie de la pile d'états : supprimer le lexème fautif ; insérer un terminal accepté par l'état (liste lue dans `AC_SYM`, après simulation des réductions par défaut) ; remplacer ;
3. valider chaque essai en analysant la fenêtre « à blanc » (le mode sans arbre du lot 103 sert de moteur) ;
4. garder l'essai qui va le plus loin ; à défaut, retomber sur la panique du lot 103.

Tout tient dans `PAR_PHASE`. La pile n'étant pas dépilée, la structure (`IF`… `ELSIF`…, b44004a) survit à l'erreur, ce que la panique ne garantit pas. Messages du type « `;` inséré ».

### C2. Röhrich complet

Ajouter la fonction de terminaison au générateur (une table d'un octet par état, 1 000 états au plus), et porter `rr_repair`. Coût propre :
- `GRMR_TBL_RECORD` change, donc `parse.bin` aussi : il faut régénérer les tables et les livrer avec le compilateur qui les lit, dans le même pas d'amorçage ;
- van Katwijk signale que dans un automate LALR certains états, fusion d'états LR(1), n'ont pas de symbole de terminaison unique, et qu'il a fallu en scinder ;
- les réductions par défaut des tables TLALOC jouent le rôle du « 0 » de `y8.c`.

Par rapport à C1 : réparations à plusieurs lexèmes insérés (fermer un `IF`, un bloc), et garantie de toujours trouver une réparation. Pour l'ACVC, pas de gain mesurable de plus.

### D. Arbre et sémantique après réparation

Côté analyseur, c'est abordable **à condition de réparer l'entrée et non la pile** (C1 ou C2) : `SEMSTAK` reste cohérente, un lexème supprimé n'a jamais été empilé, un lexème inséré reçoit une valeur fabriquée (l'équivalent de `creat_val`). La panique du lot 103, elle, remet la pile à une borne et n'est pas compatible avec la construction de l'arbre.

Le coût est dans `SEM_PHASE` :
- un identificateur fabriqué ou une construction réparée « au mieux » provoque des erreurs sémantiques induites. Sur une ligne `-- OK`, c'est un B_REFUS_OK, donc un test perdu ;
- il faut marquer les nœuds issus d'une réparation et taire tout message qui en dépend ;
- chaque arbre inattendu peut faire planter le frontal : le lot 95 a déjà demandé des gardes pour 104 plantages après de simples erreurs sémantiques.

C'est le seul palier qui débloque les tests mêlant syntaxe et sémantique (b38003b, b95032a, sans doute b48002a). C'est aussi celui que ni Ada Minus ni gnat (par défaut) ne pratiquent.

### E. Scission des tests

Le harnais produit, pour un test à lignes masquées, des variantes où les lignes fautives déjà détectées sont retirées (ou une variante par erreur), et les rejoue. C'est la procédure ACVC elle-même. Pas de changement du compilateur, pas de risque pour l'amorçage. Limite : cela ne donne rien à l'utilisateur ordinaire de TLALOC.

## 5. Ordre proposé

0. **Classer les 257 lignes** (script sur `resultats_b_lot103.tsv` et les sources des tests) : lexicale, syntaxique, sémantique. Une demi-séance, sans toucher au compilateur.
1. **Palier B** (lexeur). Le meilleur rapport, et le seul qui améliore aussi la sémantique des programmes à faute lexicale.
2. **Palier E** pour le reliquat, si le but est le score ACVC ; **palier C1** si le but est aussi la qualité des messages pour l'utilisateur.
3. **C2** et **D** : à décider pour eux-mêmes, hors ACVC. C2 est un beau chantier autonome sur `lalr_tools` ; D engage `SEM_PHASE` durablement.

Critère d'acceptation inchangé pour chaque palier : séries C et A sans perte, B_REFUS_OK à 0, témoins, point fixe.

## 6. Réserves

- Le code du lot 103 n'a pas été lu (dépôt public au lot 101) ; sa description vient de `conception_lot103.md`.
- La répartition du § 2.3 compte des lignes, pas leur nature. Les gains des paliers B, C et D en dépendent.
- Les efforts en lots sont des estimations.

## Sources

- Ada Minus : https://github.com/kant2002/Ada-Minus-Compiler (`README.md`, `src/veyacc/veyaccpar`, `src/veyacc/y8.c`, `src/libvy/src/rr_*.c`, `src/front/1A00.c`)
- TLALOC : https://github.com/Team-Ada-83-TLALOC/Ada-83-TLALOC-compiler (`src/par_phase`, `src/lalr_tools`, `src/ada_comp/tlaloc.adb`)
- Procédures de validation Ada, version 5.0 : http://archive.adaic.com/compilers/val-proc/1222val.html
- Rapports de validation (rubrique *Split tests*) : https://apps.dtic.mil/sti/tr/pdf/ADA183667.pdf , https://apps.dtic.mil/sti/tr/pdf/ADA197294.pdf , https://apps.dtic.mil/sti/tr/pdf/ADA195535.pdf
- gnat, `-gnatq` : https://gcc.gnu.org/onlinedocs/gnat_ugn/Output-and-Error-Message-Control.html ; `par.adb` (`Error_Resync`)
