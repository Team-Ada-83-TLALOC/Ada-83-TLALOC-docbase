# Lot 97 : série B, suite (note de conception et réalisation)

*5 décembre 2026. Après le lot 96 (`camp_96m`) : 784 tests B justes, 372 B_MANQUE, 0 plantage. Périmètre convenu le 5 décembre à 17 h 43 (« on poursuit sur le lot 97 », ordre de `conception_lot96.md` § 11) : conformité spécification / corps, renommages, agrégats, types incomplets. La note rend compte directement de la réalisation.*

## 1. Bilan

| Verdict B (T1) | Lot 96 | Lot 97 |
|---|---|---|
| B_PASSED + B_PASSED_PLUS | 774 + 10 | **802 + 13** |
| B_MANQUE | 372 | 341 |
| B_ARRET_SYNTAXE | 61 | 61 |
| B_REFUS_OK | 1 | 1 |
| COMPIL_PLANTE, COMPIL_DELAI | 0 | 0 |
| Lignes `ERROR` manquées | 2 077 | **1 557** (−520) |

Transitions : 30 B_MANQUE deviennent B_PASSED et 1 B_PASSED_PLUS ; 2 B_PASSED deviennent B_PASSED_PLUS (erreur supplémentaire après une première erreur : bc1014a, b74103h). `compare_b.py` : critère tenu. Les 31 tests gagnés :
b38103a…e, b38105a, b43201c, b48003e, b63009a, b63009b, b63009c, b63102a, b63103a, b64110a, b74104a, b85001c, b85001f, b85001g, b85002a, b85003a, b85003b, b85012a, b95020a, b95091a, bc1009a, bc3103a, bc3103b, bc3104a, bc3105a, bc3604a, bc3607a.

Tout est dans le frontal, plus une borne dans `ERR_PHASE` (§ 8). L'expanseur n'est pas touché.

## 2. Conformité spécification / corps (LRM 6.3.1)

`DEF_UTIL.IS_COMPATIBLE_EXPRESSION` était un stub (`return True`). Il compare maintenant deux arbres résolus : même suite d'éléments lexicaux, chaque nom désignant la même déclaration (`SM_DEFN`). Sont admis :
- un littéral numérique d'une autre forme et de même valeur (`UARITH.U_EQUAL` : `100`, `00100`, `8#144#`, `1E2` ; mais `3#0.1#` ≠ `0.333…`, b63103a) ;
- un nom simple contre un nom développé dont il est le sélecteur, pour un identificateur seulement : `T` et `NP3.T` (même `T`), `P3.T` et `B63009A.P3.T` ; mais `"+"` et `STANDARD."+"`, `'A'` et `STANDARD.'A'` ne conforment pas (b63009a, cas O) ;
- la casse d'un symbole d'opérateur (déjà mise en majuscules).

Ne conforment pas : un autre sous-type (`I1` pour `I`), une entité renommée (`VV1` pour `V1`), un paquetage renommé dans un préfixe (`NP3.T` pour `P3.T`), des parenthèses ou une qualification en plus, la forme préfixe d'un opérateur pour la forme infixe (`LX_PREFIX`), la commutativité (`0 + 2` pour `2 + 0`), un opérateur ou une fonction redéclarés entre les deux, un défaut présent d'un seul côté. Un genre de nœud non prévu est admis.

Les symboles se comparent par leur texte (`MEME_SYMBOLE`) : une spécification lue dans la bibliothèque porte des `DN_TXTREP` (b63009c ; un premier essai rendait indisponibles les génériques de TEXT_IO, be3802a).

`CONFORM_PARAMETER_LISTS` :
- une non-conformité des expressions ou du mode `in` (écrit d'un côté seulement, `LX_DEFAULT` ; b63009a, cas R) ne rompt plus l'appariement des identificateurs : elle est notée, et l'erreur `PARAM LISTS NOT COMPATIBLE` est émise en fin de liste ;
- le paramètre `VERIFIER_EXPRESSIONS` permet d'apparier sans juger. Le corps d'une sous-unité se conforme à sa souche, pas à la déclaration (LRM 10.2 ; ca2011b : souche `(X : T)`, sous-unité `(X : CA2011BX.T)`, `CA2011BX` renommant le paquetage de `T`). Le corps de la sous-unité compilée est noté dans `NOD_WALK.CORPS_DE_SOUS_UNITE`, posé par le pilote ; la souche, elle, a été jugée contre la déclaration.

Même règle pour les discriminants d'un privé ou d'un incomplet (b38103a…e, b74104a) et pour `accept` (déjà branché sur `CONFORM_PARAMETER_LISTS`). Une déclaration complète doit répéter la partie discriminante de la première (`MISSING DISCRIMINANT PART IN FULL DECLARATION`, cas R et S de b38103a).

**Conversion en actuel `out` / `in out` (LRM 6.4.1).** La marque de la conversion doit conformer à celle du formel : même sous-type (`SM_EXP_TYPE` de la conversion contre `SM_OBJ_TYPE` du formel), et, quand la marque du formel désigne bien ce sous-type, même déclaration (`SUBTYPE SUBINT3 IS SUBINT1` partage le nœud de `SUBINT1`, b64110a). Message : `TYPE MARK OF CONVERSION DOES NOT CONFORM TO THE FORMAL`.

## 3. Renommages (LRM 8.5) et sous-programmes formels (12.3.6)

- **Objet exigé.** `REQ_UTIL.EST_VARIABLE` reçoit `CONSTANTE_PERMISE` : un objet, variable ou constante (paramètre `in`, paramètre de boucle, discriminant compris). Un nom de type, de paquetage, d'étiquette, de bloc, d'exception, d'entrée, de sous-programme n'est jamais un objet ; un littéral d'énumération, un attribut, un appel de fonction ou l'un de ses composants non plus. Message : `RENAMED ENTITY IS NOT AN OBJECT` (b85001f, b85001g). Un nom sans interprétation et sans erreur déjà signalée reçoit le même message (`PROGRAM_ERROR`, `PACK`, `TSK.E`).
- **Modes.** `HOM_UNIT.MEMES_MODES` : un renommage de sous-programme ou d'entrée, un défaut de sous-programme formel (`IS NOM`) et un actuel de sous-programme formel ont les modes du sous-programme désigné, paramètre par paramètre (`PARAMETER MODES DO NOT MATCH` ; b85012a, bc3604a, bc3607a).

## 4. Sous-composant dépendant d'un discriminant (LRM 8.5, 12.3.1)

`REQ_UTIL.DEPEND_DE_DISCRIMINANT (NOM)` : le nom désigne-t-il un sous-composant qui dépend d'un discriminant d'une variable non contrainte ? Il sert au renommage d'objet et à l'actuel d'un objet générique `in out`.
- Un composant en dépend s'il est dans une partie variante, ou si sa contrainte nomme un discriminant (article contraint : `SM_NORMALIZED_DSCRMT_S` ; tableau contraint : bornes de `SM_INDEX_SUBTYPE_S` ; accès contraint : contrainte du désigné). `SM_DEPENDS_ON_DSCRMT` n'est jamais posé.
- La variable est non contrainte si son sous-type nominal est un article non contraint dont les discriminants ont des valeurs par défaut : objet déclaré sans contrainte, composant d'un article ou d'un tableau de ce type, paramètre `in out` ou `out`. Un objet générique `in out` prend les contraintes de son actuel (LRM 12.1.1) : il est non contraint dès que son type a des discriminants, même si sa marque est contrainte (b85003a). Un objet désigné par un accès est toujours contraint.
- Le prédicat suit les préfixes : `R2.F2.F`, `R2.F3 (1)`, `RR1.F.F4`, `A (1).F5`, et un renommage d'un tel sous-composant.

Messages : `RENAMED SUBCOMPONENT DEPENDS ON A DISCRIMINANT OF AN UNCONSTRAINED VARIABLE`, `GENERIC ACTUAL DEPENDS ON A DISCRIMINANT OF AN UNCONSTRAINED VARIABLE` (b85002a, b85003a/b, bc3103a/b, bc3104a, bc3105a).

## 5. Choix statiques d'un agrégat tableau (LRM 4.3.2)

`AGGRESO.CONTROLER_CHOIX`, après la résolution des choix nommés de chaque (sous-)agrégat tableau. Quand tous les choix sont statiques (valeurs `SM_VALUE` ; un intervalle nul est ignoré) :
- une valeur d'indice donnée deux fois : `INDEX VALUE GIVEN MORE THAN ONCE IN AGGREGATE`, même avec `others` ;
- sans `others`, un trou entre la plus petite et la plus grande valeur : `INDEX VALUES MISSING IN AGGREGATE`.

Rien n'est jugé si un choix n'est pas statique. Gain : b43201c (88 lignes), b48003e.

## 6. Types incomplets (LRM 3.8.1)

`REQ_UTIL.INCOMPLET_EN_ATTENTE` : un type incomplet dont la déclaration complète n'est pas faite (`XD_FULL_TYPE_SPEC` vide). Son nom ne sert qu'à une définition de type accès. Erreur `INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION` pour une constante, une variable ou un composant, un paramètre, un sous-type, un composant de tableau, et une contrainte d'intervalle, de précision ou d'indice dans un type accès. Une contrainte de discriminant est permise (`ACCESS REC (IDENT (SUN))`, c37211d) : un premier essai perdait c37211d, c37214a, c37216a, c38104a, c38107a.

Gain : b38105a. Restent b38101a/c (place de la déclaration complète), b38105b, b38106a/b.

## 7. Validation

Critère d'acceptation, avec T1 `T1_97n` (gnat) et T2 `T2_97n`, contre le lot 96 (`camp_96m`, `camp_96m_a`, point fixe 11 516 216).

| Contrôle | Résultat |
|---|---|
| Série C, T1 (`camp_97n`) | 1 614 / 1 614, 0 perdu |
| Série C, T2 (`camp_97nt2`) | 1 614 / 1 614, 0 perdu |
| Série A (`camp_97n_a`) | 92 / 99, 0 perdu |
| Série B (`camp_97n`, `--jobs 2`) | 802 + 13 justes, 0 plantage, 1 refus à tort (inchangé) ; `compare_b.py` : critère tenu |
| Témoins | 187 / 197 avec T1 et avec T2 (+ `legal97`) |
| Point fixe T2 = T3 | 11 619 200 octets |
| Deux compilateurs | `T_a` = T2t, `T_b` = T2t |
| fasmg `-p50` | 11 628 976 octets, 23 passes |

`T_a` = T2t : TLALOC et son runtime conforment à leurs spécifications ; aucune règle neuve ne porte sur le code produit.

**Mise au point.** Quatre essais intermédiaires ont refusé des programmes légaux ou perdu des tests ; chacun a été corrigé avant la livraison :
- symboles comparés par nœud : les corps de TEXT_IO, relus dans la bibliothèque, ne conformaient plus à leur spécification ; les génériques `FLOAT_IO`… devenaient indisponibles (be3802a, be3902a en B_REFUS_OK) → comparaison par le texte ;
- sous-unité jugée contre la déclaration : ca2011b perdu → la souche fait foi ;
- contrainte de discriminant sur un incomplet refusée : cinq tests C perdus → permise ;
- `b22001a` dépassait le délai de 60 s (§ 8).

## 8. `ERR_PHASE` : colonne bornée

b22001a prenait 57 à 63 s, à la limite du délai de 60 s du harnais (déjà au lot 96). Pour une ligne source de plus de 256 caractères, `ERR_PHASE` écrivait des dizaines de millions de blancs avant le `^ col` (90 Mo en 15 s). La marge est désormais bornée à 300 colonnes ; la compilation prend 70 ms. Le verdict de b22001a ne change pas (B_MANQUE : une seule erreur de syntaxe est vue).

## 9. Défauts révélés

- **Lecture d'un paramètre `out`** (b62006*, b85007b/c : 79 lignes) : pas encore contrôlée ; demande de distinguer, à chaque emploi d'un nom, la lecture de l'écriture.
- **Choix non statiques** d'un agrégat avec plusieurs choix ou `others` (b43201b), `others` dans un contexte non contraint (b43202a/c, b85013d).
- **Place de la déclaration complète d'un incomplet** (b38101a/c) et opérations d'un accès à un incomplet avant sa complétion (b38106a/b, l'expanseur plante ensuite).
- Après une première erreur, un corps peut être apparié au mauvais homographe (bc1014a) : erreur de conformité en plus, sans effet sur le verdict.

## 10. Suite

Lignes `ERROR` encore manquées par section (341 B_MANQUE) : 12.3 (instanciation), 3.8 (accès), 7.4, 3.7, 9.5 (tasking), 5.9 (`goto`), 3.4, 4.9 (statique), 6.2 (lecture d'un `out`). Proposition pour le lot 98, par lignes et par mécanisme : lecture d'un paramètre `out` (6.2), `goto` (5.9 : 8 tests, 90 lignes, rien de signalé), expressions statiques exigées (4.9 et choix d'agrégats non statiques), puis 12.3.2 selon l'usage du formel.
