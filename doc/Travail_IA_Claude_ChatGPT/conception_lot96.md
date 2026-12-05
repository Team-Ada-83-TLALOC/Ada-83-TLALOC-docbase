# Lot 96 : série B, suite (note de conception et réalisation)

*5 décembre 2026. Après le lot 95 (`camp_95q`) : 714 tests B justes, 442 B_MANQUE, 0 plantage. Les § 1 à 4 sont la note validée le 5 décembre ; les § 5 à 9 rendent compte de la réalisation.*

## 1. Ce qui reste, par famille de mécanisme

Lignes `ERROR` manquées. Les familles du même mécanisme sont regroupées, quelle que soit la section du LRM.

| Mécanisme | Tests | Lignes | Exemples |
|---|---|---|---|
| Déclarations d'opérateurs (6.7) | 8 | 220 | b67001a…g, b67004a |
| Variable exigée : cible d'affectation, actuel `out` / `in out`, actuel générique `in out` (5.2, 6.4.1, 12.3.1) | 8 | ~180 | b64101a, b62001a, bc3102a/b/c |
| Conformité spécification / corps (6.3.1) | 9 | 189 | b63009a/b/c, b38103a…e, b74104a |
| Types limités (7.4.4) | ~15 | ~150 | b74201a, b74205a/b, b74404b, b74409a, b74401*, b74101b, b74204a |
| Renommages (8.5) | 12 | 167 | b85002a, b85004a, b85007c |
| Agrégats (4.3.2) | 6 | 133 | b43201c |
| Types incomplets (3.8.1) | ~6 | ~40 | b38101*, b38105*, b38106* |
| Actuel non contraint selon l'usage du formel (12.3.2) | ~8 | ~100 | bc3204*, bc3205* |
| Tasking (chapitre 9) | 19 | 169 | b95* : avec le tasking |

## 2. Proposition pour le lot 96 (validée)

Trois contrôles. Chacun est posé à un seul endroit, avec un message par règle, et ne porte que sur des constructions que TLALOC accepte aujourd'hui à tort.

### 2.1 Déclarations d'opérateurs (LRM 6.7)

- Seuls les opérateurs du langage sont admis comme désignateurs, sans blanc en tête ni en queue ; `"/="` n'est jamais déclaré explicitement.
- Arité : `and or xor = < <= > >= & * / mod rem **` deux paramètres ; `not abs` un ; `+ -` un ou deux.
- Pas de valeur par défaut pour un paramètre d'opérateur.
- `"="` : deux paramètres du même type limité, résultat `BOOLEAN`.

### 2.2 Variable exigée (LRM 5.2, 6.4.1, 12.3.1)

Un prédicat `EST_VARIABLE (nom résolu)`, posé à la cible d'une affectation, à l'actuel d'un paramètre `out` ou `in out`, et à l'actuel d'un objet générique `in out`.

### 2.3 Types limités (LRM 7.4.4)

Pas d'affectation ni de valeur initiale pour un type limité, pas de `"="` prédéfini, paramètre `out` d'un type limité seulement pour un privé limité dans la partie visible de son paquetage, et un privé non limité n'est pas complété par un type limité.

### 2.4 Critère d'acceptation

Le critère habituel, avec la campagne B sur T1 contre la référence du lot 95.

## 3. Après le lot 96 (proposition initiale)

1. conformité spécification / corps (6.3.1) ;
2. renommages (8.5) ;
3. agrégats (4.3.2) ;
4. types incomplets (3.8.1) ;
5. 12.3.2 selon l'usage du formel ;
6. sous-programmes formels (12.3.6) ;
7. lecture d'un paramètre `out`.

## 4. Décision

Périmètre et ordre du § 2 validés par l'utilisateur le 5 décembre.

## 5. Réalisation : bilan

| Verdict B (T1) | Lot 95 | Lot 96 |
|---|---|---|
| B_PASSED + B_PASSED_PLUS | 704 + 10 | **774 + 10** |
| B_MANQUE | 442 | 372 |
| B_ARRET_SYNTAXE | 61 | 61 |
| B_REFUS_OK | 1 | 1 |
| COMPIL_PLANTE, COMPIL_DELAI | 0 | 0 |
| Lignes `ERROR` manquées | 2 866 | **2 077** (−789) |

Transitions : 70 B_MANQUE deviennent B_PASSED ; aucune autre. `compare_b.py` : critère tenu. Les 70 tests gagnés :
b34006h b34006k b37004b b43001m b45207b b45207c b45207d b45207h b45207i b45207j b45207n b45207o b45207p b45207t b45207u b45207v b51004c b52002a b52002b b52002c b52002g b62001a b64101a b64201a b67001a…g b67004a b74101a b74101b b74201a b74204a b74401a b74401b b74401c b74401f b74401g b74401h b74401i b74401l b74401m b74401n b74401o b74401r b74404b b85004a b92001b b95070a b95083a bc1012a bc1103a bc1106a bc1303b…e bc3102a bc3102b bc3102c bc3201a bc3201b bc3201c be2101e be2101j be3002e be3205a.

Le gain dépasse les ~30 tests prévus : la variable exigée et les composites limités servent aussi aux sections 3.4, 4.5 (b45207*), 5.1, 9 (sans tâche exécutée), 10.1 et 12.1.

Tout le lot est dans le frontal (`src/sem_phase`). L'expanseur n'est pas touché.

## 6. Déclarations d'opérateurs (LRM 6.7)

`NOD_WALK.VERIFIER_OPERATEUR (SOURCE_NAME, HEADER, UNIT_KIND)`, appelé :
- pour une déclaration de sous-programme (`DN_SUBPROG_ENTRY_DECL`) : déclaration, renommage, instance (l'en-tête est celui de l'instance), sous-programme formel ;
- pour un corps sans déclaration (`DN_SUBPROGRAM_BODY`, `PRIOR_DEF` vide). Un corps qui complète une déclaration n'est pas revu : l'erreur est sur la déclaration.

Règles et messages :
- symbole hors des opérateurs du langage : `NOT AN OPERATOR SYMBOL` (`"IN"`, `"AND THEN"`, `" +"`…) ; `"/="` reste signalé par `CHECK_EQUALITY_OPERATOR` ;
- arité : `WRONG NUMBER OF PARAMETERS FOR OPERATOR` ;
- valeur par défaut : `DEFAULT EXPRESSION FOR A PARAMETER OF OPERATOR` ;
- `"="` par renommage : l'entité renommée doit être un `"="` (`"=" MAY ONLY RENAME AN EQUALITY OPERATOR`, b67004a : `RENAMES EQUAL`, `PACK.F`, `PACK."/="` refusés) ;
- `"="` autrement : deux paramètres du même type de base, limité dans la vue courante (`PARAMETERS OF "=" MUST BE OF THE SAME LIMITED TYPE`), résultat `BOOLEAN`.

Le caractère limité est celui du § 8.1 : c74409b (un `"="` explicite dans le corps de `P` pour un tableau déclaré dans le paquetage interne `Q`) reste légal.

## 7. Variable exigée (LRM 5.2, 6.4.1, 12.3.1)

`REQ_UTIL.EST_VARIABLE (NOM, CONVERSION_PERMISE, SORTIE_PERMISE)`, sur le nom résolu. Le prédicat ne rend faux que pour les formes qui ne sont sûrement pas des variables ; tout ce qu'il ne reconnaît pas est admis.

| Forme | Variable ? |
|---|---|
| objet variable ; paramètre `out` (sauf actuel générique) ou `in out` ; objet générique `in out` | oui |
| renommage d'objet (`SM_RENAMES_OBJ`) | comme l'objet renommé (`SM_INIT_EXP`) |
| constante, paramètre ou objet générique `in`, paramètre de boucle, discriminant, nombre, littéral, sous-programme | non |
| composant sélectionné, indexé, tranche | déréférence implicite (préfixe d'un type accès) : oui ; sinon comme le préfixe ; un discriminant : non |
| `.ALL` | oui |
| conversion | seulement pour un actuel `out` / `in out` (6.4.1), comme son opérande |
| appel de fonction, attribut, agrégat, expression qualifiée ou parenthésée, allocateur, littéral | non |

Trois lieux :
- `STM_WALK`, `DN_ASSIGN` : `TARGET OF ASSIGNMENT IS NOT A VARIABLE`. Un nom de cible sans interprétation et sans erreur déjà signalée (sous-programme, paquetage, étiquette, bloc, boucle : b52002b) reçoit le même message ;
- `RED_SUBP.RESOLVE_SUBP_PARAMETERS`, actuels positionnels et nommés (`VERIFIER_MODE`) : `ACTUAL FOR OUT OR IN OUT PARAMETER IS NOT A VARIABLE`. C'est le chemin commun des appels de procédure, de fonction et d'entrée ;
- `INSTANT.WALK_GENERIC_ACTUAL`, objet `in out` : `GENERIC ACTUAL FOR IN OUT OBJECT IS NOT A VARIABLE`, avec `SORTIE_PERMISE => FALSE` (un paramètre `out` n'est pas admis, bc3102a).

Hors lot, comme prévu : lecture d'un paramètre `out` (b62006*), sous-composant dépendant d'un discriminant (bc3103a, bc3105a).

## 8. Types limités (LRM 7.4.2, 7.4.4)

### 8.1 Un article est limité par ses composants

`IS_NONLIMITED_TYPE` jugeait un article par `SM_IS_LIMITED`, que rien ne pose jamais : un article n'était jamais limité. Il est désormais limité si l'un de ses composants l'est (`IS_NONLIMITED_COMP_LIST`, récrit : le parcours appelait `LIST` sur un `DN_COMP_LIST`, défaut relevé au lot 95).

Le caractère limité dépend de la vue (LRM 7.4.2). Un composite dont un composant est d'un privé limité `L` cesse d'être limité après la déclaration complète de `L`, mais seulement dans la portée du composite. `COMPOSANT_LIMITE_ICI` traite le cas où le type complet de `L` est visible ici : le composite reste limité si l'on n'est pas dans sa région de déclaration, ouverte (`XD_LEX_LEVEL` > 0), ou si cette région n'est pas dans le paquetage de `L`. Ainsi :
- un tableau ou un article de la partie visible de `P`, comparé dans la partie privée ou le corps de `P` : non limité (b74201a, lignes OK) ;
- un composite déclaré hors de `P`, même employé dans le corps de `P` : limité (b45207i) ;
- un tableau du paquetage interne `Q` de `P` : limité dans le corps de `P` (c74409b), non limité dans le corps de `Q` (b74409a).

### 8.2 `"="` et `"/="` prédéfinis

`PRE_FCNS.GEN_PREDEFINED_OPERATORS` ne déclare rien pour un type limité. Pour un composite limité par un privé encore en attente de sa déclaration complète (`EST_EN_ATTENTE`, lot 95), `"="` est désormais déclaré, puisqu'il pourra devenir disponible. `RED_SUBP.VERIFIER_EGALITE_LIMITEE` juge alors à l'emploi, dans la vue courante : `EQUALITY NOT AVAILABLE FOR A LIMITED TYPE`. Un composite limité pour toujours (tâche, privé déjà complet ailleurs) n'a pas de `"="` : la résolution échoue comme avant (b45207i).

Ce modèle corrige aussi deux refus à tort du lot 95 (b74201a, lignes 106-107 et 155-156 : `WA1 = WA1` dans la partie privée).

### 8.3 Affectation et valeur initiale

Inchangées : `REQUIRE_NONLIMITED_TYPE` les refusait déjà. Elles portent maintenant sur les articles grâce au § 8.1 (b74201a, b74404b).

### 8.4 Paramètres `out` (LRM 7.4.4)

`NOD_WALK.VERIFIER_PARAMETRES_OUT (HEADER, SOURCE_DEF)`, pour une déclaration de sous-programme ou d'entrée (ni renommage, ni instance, ni formel), un corps sans déclaration, et un sous-programme générique. Un paramètre `out` d'un type limité dans la vue courante n'est permis que si ce type est un privé limité et que la déclaration est dans la partie visible de son paquetage. On remonte les régions de tâche et de paquetage interne jusqu'au paquetage du type, et on lit `XD_IS_IN_SPEC` du dernier pas. Ainsi, un paquetage interne à la partie visible, même dans sa partie privée, est admis (c74401e, c74401q). Message : `OUT PARAMETER OF A LIMITED TYPE`.

### 8.5 Déclaration complète d'un privé (LRM 7.4.4)

`NOD_WALK.VERIFIER_COMPLETION`, appelé à la complétion d'un privé par une déclaration de type ou par une tâche :
- un privé non limité complété par un type limité : `PRIVATE TYPE COMPLETED BY A LIMITED TYPE` (b74101b, b74204a) ;
- un privé limité dont la partie visible emploie le type en paramètre `out` (sous-programme, entrée d'une tâche, sous-programme générique) ne peut être complété par un type limité : `LIMITED FULL TYPE, BUT OUT PARAMETER IN VISIBLE PART` (b74401c, f, i, l, r).

## 9. Validation

Critère d'acceptation, avec T1 `T1_96m` (gnat) et T2 `T2_96m` ; références du lot 95 rejouées dans cette session (`camp_95r` : 1 614 C, B 704 + 10, A 92 / 99).

| Contrôle | Résultat |
|---|---|
| Série C, T1 (`camp_96m`) | 1 614 / 1 614, 0 perdu |
| Série C, T2 (`camp_96mt2b`) | 1 614 / 1 614, 0 perdu |
| Série A (`camp_96m_a`) | 92 / 99, 0 perdu |
| Série B (`camp_96m`, `--jobs 2`) | 774 + 10 justes, 0 plantage, 1 refus à tort (inchangé) ; `compare_b.py` : critère tenu |
| Témoins | 186 / 196 avec T1 et avec T2 (+ `legal96` ; `der4`, `neq1`, `neq2`, `geninst5` récrits) |
| Point fixe T2 = T3 | 11 516 216 octets |
| Deux compilateurs | `T_a` = T2t, `T_b` = T2t |
| fasmg `-p50` | 11 525 976 octets, 23 passes |

`T_a` = T2t : aucune règle neuve ne porte sur le code produit. TLALOC et son runtime passent tous les nouveaux contrôles.

**Mise au point.** Trois essais intermédiaires ont refusé des programmes légaux ; chacun a été corrigé avant la livraison :
- `"="` explicite jugé dans la vue courante : c74210a et c74409b perdus (un tableau d'un paquetage interne reste limité hors de celui-ci) → § 8.1 ;
- paramètre `out` exigé dans la partie visible même : c74401e et c74401q perdus (paquetage interne) → § 8.4 ;
- `"="` d'un tableau limité jamais déclaré : b74201a passait en B_REFUS_OK (lignes OK refusées, défaut du lot 95 jusque-là masqué) → § 8.2.

**Témoins récrits.** `der4`, `neq1`, `neq2` déclaraient un `"="` explicite pour un article non limité, et `geninst5` un `"="` formel sur un privé non limité : programmes illégaux (LRM 6.7, b67001e/f). Le type devient privé limité, avec un constructeur `METTRE (X : OUT T; …)` ; le formel devient `LIMITED PRIVATE`. Ce qu'ils vérifient est inchangé.

## 10. Défauts révélés

- **Conversion d'une variable en actuel `out` / `in out`** (`SORTIE (INTEGER (N))`, `N` d'un type dérivé d'`INTEGER`) : le code produit plante (signal 11), déjà au lot 95. Le frontal l'accepte, à juste titre (LRM 6.4.1). Essai `convout1` dans `temoins_lot96.md`. C'est probablement la famille de c64103a/b.
- **Type dérivé d'un composite limité** (`TYPE NP IS NEW Q.LP_ARRAY` dans la partie privée de `P`, b74409a ligne 26) : le dérivé est jugé dans sa propre région, où le composant est visible complet. Il devrait hériter du caractère limité du parent au point de la dérivation.
- **`"="` d'un composite par un formel `IS <>`** ou par renommage de `"="` prédéfini : la règle du § 8.2 n'est appliquée qu'à l'appel de l'opérateur.

## 11. Suite

Lignes `ERROR` encore manquées, par section (372 tests B_MANQUE, dont 70 où l'expanseur plante faute d'erreur signalée) :

| Section | Tests | Lignes | dont tasking |
|---|---|---|---|
| 12.3 instanciation | 32 | 247 | 1 |
| 3.8 accès et incomplets | 19 | 237 | 1 |
| 4.3 agrégats | 7 | 135 | 3 |
| 8.5 renommages | 11 | 133 | 3 |
| 7.4 privés | 18 | 109 | 3 |
| 9.5 entrées | 17 | 97 | 17 |
| 3.7 articles | 15 | 91 | 1 |
| 5.9 `goto` | 8 | 90 | 4 |
| 3.4 dérivés | 14 | 89 | 13 |
| 6.3 conformité | 7 | 81 | 0 |
| 4.9 statique | 13 | 79 | 2 |

Ordre proposé pour le lot 97, comme au § 3 : conformité spécification / corps (6.3.1, avec b74104a), renommages (8.5), agrégats (4.3.2), incomplets (3.8.1), puis 12.3.2 selon l'usage du formel et 12.3.6.
