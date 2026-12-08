# Lot 107 : série B, lexique (b2a), `case` (b54), visibilité (b83)

*7 décembre 2026. Point 3 du plan accepté par l'utilisateur, troisième famille : série B, visibilité (b83), lexique (b2a), `case` (b54). Hors périmètre, convenu : système de bibliothèque, reprise d'erreur sophistiquée, tasking.*

## 1. Bilan

| Série | Avant (lot 106) | Après |
|---|---|---|
| B (harnais du lot 107, § 6) | 1 105 + 27 justes | **1 146 + 27** (+41) |
| C, T1 et T2 | 1 869 | 1 869, verdicts identiques |
| A | 112 | 112 |

Gagnés (41) : b24001b/c, b24005a/b, b24104a, b24204a à f, b24205a, b24206a/b, b2a003a à f, b2a004a, b2a005a/b, b2a007a, b2a010a (lexique) ; b53009b, b54a08a, b54b01b, b54b02d, b54b06b (`case`) ; b83004a, b83a01a/b/c, b83a05a, b83a06b, b83a07a/b/c, b83e01f, b83f02b (visibilité) ; et b54a60a perd sa ligne en plus. Les lignes manquées de b83e01c/d/e passent de 8, 13 et 5 à 2, 4 et 2. b24001a passe d'un arrêt syntaxique à une ligne manquée (b24001a:28, `_12` : le lexeur accepte exprès un identificateur commençant par `_`, pour le runtime).

## 2. Littéraux numériques mal formés (LRM 2.4, 2.10)

Un littéral mal formé (`3:3:` en base 3, `3.0A1`, `2_:11:`, `4:123:_E2`) produisait une unité lexicale `LT_ERROR` : erreur de syntaxe, puis reprise du lot 103 qui tait les erreurs des trois lexèmes suivants et masque la suite pour le harnais. Désormais :

- `LEX.LEX_SCAN` : une unité `ERROR` qui commence par un chiffre est lue jusqu'au bout (chiffres, lettres, `_`, `#`, `:`, `.` non suivi d'un `.`), notée `NOMBRE_FAUTIF` et rendue comme le littéral `0` (ou `0.0` si le texte contient un point) ;
- `PAR_PHASE.GET_TOKEN` signale `LITTERAL NUMERIQUE MAL FORME` à sa position, hors de la reprise syntaxique ; l'analyse continue normalement (arbre, sémantique) ;
- un littéral directement suivi de `_` est mal formé (`ACCEPT_NUMBER`, b2a007a).

Les littéraux corrects ne passent jamais par ce chemin.

## 3. Instruction `case` (LRM 5.4)

- Expression d'un **type formel générique** : refusée (`REQ_UTIL.TYPE_FORMEL`, déplacée de `REP_CLAU` dans `REQ_UTIL` avec un paramètre `DERIVES`) (b54a08a).
- Expression de type **universal_integer** (nombre nommé) : `OTHERS` exigé (`CONTROLER_CHOIX_DISCRETS (..., UNIVERSEL)`) (b54b01b, b54b06b).
- **Objet formel générique `in out`** : son sous-type est celui de l'actuel, pas statique ; le domaine est le type de base (`DOMAINE_DU_CASE`) (b54b02d).
- Expression **ambiguë** (déjà signalée) : les choix ne sont plus résolus contre un type vide, d'où plus d'erreur en cascade (b54a60a).

Un essai signalait les choix manquants sur la ligne du `case` (b54b06a) : quatre tests qui marquent la ligne du `END CASE` étaient perdus. Le signalement reste sur la dernière alternative ; b54b06a reste manqué.

## 4. Étiquettes, noms de boucle et de bloc (LRM 5.1, 8.3)

- Étiquette, nom de boucle ou de bloc **homographe d'une déclaration de la même région** (paramètre, variable, exception, type, paquetage…) : `DECLARE_ONE_LABEL_BLOCK_LOOP_ID` appelle `CHECK_UNIQUE_DEF` (b83a06b, b83a07a/b/c, b83e01*).
- **Distincts dans tout le corps** : `CONTROLER_GOTO` note les étiquettes, noms de boucle et de bloc de tout le corps, blocs, gestionnaires et `accept` compris (`NOTER_NOM`), et non plus seulement du même bloc (b83a01a/b/c). Les étiquettes d'un bloc restent déclarées dans le bloc : une étiquette de bloc homonyme d'une exception du corps englobant est légale (b83a06b, ligne 50) ; un essai qui les déclarait dans le corps englobant la refusait.
- Étiquette **cachée par le paramètre d'une boucle englobante** de même nom : refusée (b83a05a).

## 5. Homographe d'un littéral d'énumération (LRM 8.3)

Une fonction sans paramètre de même nom et de même type de résultat qu'un littéral d'énumération déclaré dans la même région est un homographe illégal (`NOD_WALK.LITTERAL_HOMOGRAPHE`, b83004a). Un littéral dérivé (déclaration implicite) reste caché par la fonction.

## 6. Harnais B

`b_campagne.py` : une ligne de code portant `-- OPTIONAL ERR MESSAGE` admet une erreur sans l'exiger ; elle n'est plus comptée « en plus ». Effet seul, compilateur du lot 106 rejoué (`camp_106h`) : b33002a et b83e11a passent de `B_PASSED_PLUS` à `B_PASSED`, rien d'autre. **La référence B du lot 107 est donc `camp_106h`** (1 105 + 27).

## 7. Restent dans la famille

b54a01j/k (`ENDCASE;` lu comme un appel : l'erreur tombe sur la ligne suivante, domaine de la reprise) ; b54b06a (choix manquants signalés sur la dernière alternative, le test marque le `case`) ; b83003a/b, b83004b/c/d, b83006a, b83011a/b, b83012e, b83027d, b83033b, b83a09a, b83e01b/c/d/e, b83f02a, b83f04a (masquage dans les spécifications génériques, corps d'une déclaration en erreur, homographes de tâches, noms partagés).

## 8. Validation (contre la référence du lot 106)

| Contrôle | Résultat |
|---|---|
| Série C, T1 (`camp_107l`) | 1 869 PASSED, verdicts identiques au lot 106 |
| Série C, T2 (`camp_107lt2`) | 1 869 PASSED, verdicts identiques |
| Divergence T1/T2 | seule c36202c, ancienne |
| Série A (`camp_107l_a`) | 112, 0 perdu |
| Série B (`camp_107bb`, harnais du lot 107) | **1 146 + 27** justes contre 1 105 + 27 (`camp_106h`) ; `compare_b.py` : critère tenu ; 0 plantage |
| Témoins | **195 / 205** avec T1 et avec T2 (+ `legal107`) |
| Point fixe T2 = T3 | 12 140 200 octets |
| Deux compilateurs | `T_a` = T2t, `T_b` = T2t |
| fasmg `-p50` | 12 150 208 octets, 23 passes |

**Essais intermédiaires.** Choix manquants signalés sur la ligne du `case` : quatre tests B perdus (b54b02b, b54b05a, b55b12b/c), retiré (§ 3). Étiquettes des blocs déclarées dans le corps englobant : b83a06b et b83a06h refusés à tort, retiré (§ 4).

## 9. Suite

Selon le plan : isolés de la série C (c35106a, énumération de plus de 256 littéraux ; cd1c04e, clause de record générale…), série A (a74106a, a74205e), c4a* en dernier. Les restes b83 du § 7 peuvent venir avec la reprise d'erreur (b54a01j/k) ou un lot de visibilité dédié.
