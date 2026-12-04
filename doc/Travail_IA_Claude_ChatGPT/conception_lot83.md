# Lot 83 : plantages isolés, sous-types composants scalaires (note de conception et de réalisation)

*3 décembre 2026. Suite de la grappe des plantages (`conception_lot82.md` § 8). La partie A répare des plantages isolés, sans zone nouvelle. La partie B étend le modèle du lot 82 aux sous-types composants **scalaires** : c'est un **prototype mesuré, à valider** avant d'être tenu pour acquis (§ 3).*

## 1. Point de départ

Après le lot 82, 18 plantages ou TROU hors chapitre 13. On les a rejoués un par un avec `localise.py` et `trace_t1.sh`. Sept sont des défauts isolés, de quelques lignes chacun. Trois relèvent d'un même manque : un sous-type composant scalaire à intervalle dynamique n'a pas de patron (c37007a, c46043a, c46044a).

## 2. Partie A : plantages isolés

| Test | Cause | Réparation |
|---|---|---|
| c43214a | sous-agrégat `""` d'un agrégat à deux dimensions : `IMAGE (NB_POS - 1)` avec `NB_POS = 0` lève | intervalle nul : `LAST = FIRST - 1` (`LI 1`, `SUB`) |
| c74302b | actuel `PRIV (CONS)`, `PRIV` dérivé d'un privé `SP` : la vue complète par `VUE_COMPLETE` est vide | `FULL_TYPE_VIEW`, qui suit aussi `SM_DERIVED` |
| c83031a | `RETURN LEFT - RIGHT`, opérateur prédéfini de la vue complète d'un privé : type laissé `DN_ANY_INTEGER` par le frontal | traité comme un universel : sous-type de retour |
| c32117a | `F (D)` dans la valeur par défaut d'un composant : discriminant en actuel, TROU | `CODE_EXP` (lecture dans l'objet record courant, option B) |
| c34004a, c34004c | `T'DELTA`, `T` à bornes dynamiques : non statique pour le frontal (LRM 4.9), ANOMALIE | `SM_ACCURACY` du sous-type (de la base si `T'BASE`) |
| (même famille) | `T'BASE'DELTA`, `'MANTISSA`, `'SIZE`… : le frontal lisait le sous-type `T`, pas sa base | `CHECK_PREFIX_AND_ATTRIBUTE` : `SPEC_DU_PREFIXE`, la base quand le préfixe est `T'BASE` |

c32117a et c34004c ne plantent plus mais échouent autrement :

- c32117a : contrôle de discriminant non fait, cas D (chantier des contrôles) ;
- c34004c : `T'BASE'FIRST` d'un fixe dérivé (traîne).

c34004a plante encore, plus loin : `T'FORE` d'un sous-type à bornes dynamiques demande un calcul à l'exécution.

## 3. Partie B : sous-types composants scalaires (prototype à valider)

### 3.1 Le problème

`TYPE UA IS ARRAY (NATURAL RANGE <>) OF INTEGER RANGE L .. R` : le sous-type composant est anonyme, et son `XD_SOURCE_NAME` est la base `INTEGER` (piège n 99). Deux conséquences :

- **contrôle absent** : `CODE_RANGE_CHECK` élide le contrôle d'un sous-type anonyme (piège n 80). `V (2) := 6` passe sans `CONSTRAINT_ERROR` ;
- **conversion impossible** : `UA (X)` doit comparer les contraintes des composants (LRM 4.6). Sans patron, les bornes dynamiques ne sont pas lisibles : TROU (c37007a, c46043a, c46044a).

### 3.2 Le modèle : celui du lot 82, étendu

Le lot 82 a validé la règle : *un sous-type anonyme a un patron, élaboré une fois au point où la LRM l'élabore, et nommé d'après son porteur*. On l'étend au composant scalaire d'un type tableau.

- **Frontal** (`GET_SUBSTRUCT`, deux sites des composants). `XD_SOURCE_NAME` = le type tableau sur le nœud neuf, pour un `DN_INTEGER`, `DN_FLOAT` ou `DN_FIXED` à **intervalle écrit** (`AS_CONSTRAINT` = `DN_RANGE`). Les énumérations sont laissées de côté pour l'instant (images et tables nommées d'après `XD_SOURCE_NAME`).
- **Nommage.** `SUFFIXE_PORTEUR` rend `"__comp"` aussi pour ces nœuds ; `TYPE_INFO_STR` donne `_T__comp`.
- **Élaboration.** `ELABORER_PATRON` élabore un patron scalaire (`use__info`, `SIZ__`, `FST`, `LST`), comme `_X__sta` d'un objet (lot 66). Il est placé à la déclaration du type tableau, avant le patron du tableau, et pose `CD_LEVEL`.
- **Lecteurs.**
  - `CODE_RANGE_CHECK` ne voit plus ce sous-type comme anonyme : il contrôle contre `_T__comp.FST` / `.LST`. Si le patron n'est pas élaboré (porteur formel générique), il élide comme avant.
  - Conversion vers un tableau (`CONTROLE_COMPOSANTS`) : les bornes dynamiques se comparent par les patrons. Pour les réels, `DIGITS` ou `DELTA` doivent être égaux (comparaison statique exacte), puis les intervalles.

### 3.3 Réparations découvertes en chemin (c37007a)

- **Composant tableau d'un record, valeur par défaut qui n'est pas un agrégat** (`C : A1 := X1`, `C : A2 := X (L .. R)`). Elle passait par la branche scalaire : `OPER_SIZ_CHAR` d'un tableau, PROGRAM_ERROR. On fait maintenant une copie contrôlée par `CODE_COPIE_TABLEAU` (longueurs, LRM 3.2.1), à travers deux cellules de cadre. Seulement si le sous-type a un patron propre (nommé ou porté).
- **Conversion d'un composant sélecté ou indexé** (`UA (R.C)`, `A3 (R.C)`) : `CODE_EXP` ne laisse que l'adresse des données. Le doublet { données, info du composant } est fabriqué par `CODE_INFO_COMPOSANT`, comme pour un actuel sélecté. Cible contrainte ou non.

### 3.4 Coût

Les contrôles neufs s'appliquent aussi aux sources de TLALOC : T2 passe de 10 149 864 octets (partie A seule) à 10 196 784 (+0,5 %).

## 4. Mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_83h`, référence `camp_82i`) | 1 448 → **1 452** (+4), 0 perdu |
| Campagne T2 (`camp_83t2`, référence `camp_82it2`) | 1 448 → **1 452** (+4), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Partie A seule (`camp_83d`) | 1 451 (+3), 0 perdu |
| Plantages et TROU de l'expanseur | 37 → 31 ; hors chapitre 13 : 18 → 12 |
| Point fixe T2 = T3 | 10 196 784 octets |
| Mêmes sources, deux compilateurs (T2 du lot 82) | `T_a` = `T_b` = T2t |
| fasmg `-p50` | 10 206 144 octets, 22 passes |
| Témoins | 154 (+ `plant3`), tous passent avec T1 et T2 ; `plant3` plante avec le lot 82 |

Gagnés : c37007a, c43214a, c74302b, c83031a.

## 5. Ce qui reste (12 plantages hors chapitre 13)

| Grappe | Tests | Piste |
|---|---|---|
| Conversion vers un tableau dont les composants sont des records ou des accès contraints dynamiquement (`REC (IDENT_INT (0))`), ou des tableaux | c46043a, c46044a | comparer discriminants et bornes par les patrons ; record à contrainte dynamique en composant : sans patron |
| Formel privé, actuel tableau contraint : l'objet formel `C : T` reçoit la **base** de l'actuel (`INSERT_NODE_HASH` sur `GET_BASE_TYPE`) | c74409b | le formel désigne le **sous-type** actuel (LRM 12.3.2) ; changement du frontal (`INSTANT`), note à faire |
| `DELAY` | c96001a, c96008a | appel système `nanosleep` dans le runtime (comme `CLOCK` de CALENDAR) |
| Génériques : type dérivé d'un formel | cc1227a, c38102e | re-dériver dans la copie (frontal) |
| `T'FORE` dynamique | c34004a | calcul à l'exécution |
| Objets multiples, contrainte par objet | c32001b | famille c32001c/d/e |
| Actuel sélecté de vue record contrainte | c37405a | option B, `'CONSTRAINED` |
| Représentation | c46051c | chapitre 13 |
| `'VALUE` hors INTEGER (T1 seul, gnat) | c36202c | — |

## 6. Question pour la validation

La partie B fait d'un sous-type composant scalaire à intervalle écrit un sous-type **porté** (`_T__comp`), avec un patron et des contrôles. Faut-il la garder ainsi, et l'étendre ensuite aux énumérations et aux désignés scalaires (`ACCESS INTEGER RANGE 1 .. 10`) ?
