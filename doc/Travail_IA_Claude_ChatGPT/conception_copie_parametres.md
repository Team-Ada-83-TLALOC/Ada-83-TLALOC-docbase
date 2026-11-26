# Note de conception — passage par copie des scalaires `out` / `in out` (LRM 6.2, 6.4.1)

*24 novembre 2026. Copie côté appelant **validée** par l'utilisateur et **appliquée au lot 17** (génériques exclus, à traiter dans un lot ultérieur). Effet de bord : l'égalité des records à trous d'alignement a dû être corrigée dans le même lot (voir `lot17_blocs.md`).*

## 1. Constat

Aujourd'hui, un formel scalaire ou d'accès de mode `out` ou `in out` reçoit l'**adresse** de l'actuel : l'appelé lit et écrit directement l'objet de l'appelant. Le commentaire de `CODE_PROCEDURE_CALL` le dit : « copy-back hors périmètre 1, consigne ».

Le LRM 83 impose la **copie** pour ces types (6.2) :
- à l'entrée, pour `in out`, la valeur de l'actuel est copiée dans le formel, après contrôle contre le **sous-type du formel** (6.4.1) ;
- au retour **normal**, la valeur du formel est recopiée dans l'actuel, après contrôle contre le **sous-type de l'actuel** (6.4.1), pour `out` et `in out` ;
- si l'appel se termine par une exception, l'actuel n'est pas modifié.

Tests concernés aujourd'hui (FAILED) :

| Test | Message | Règle manquante |
|---|---|---|
| c62003a | OUT AND IN OUT ACTUAL SCALAR PARAMETERS CHANGED GLOBAL | copie (aliasing visible quand l'appelé lève) |
| c62003b | idem, type privé à vue pleine scalaire | copie |
| c64104a | EXCEPTION NOT RAISED BEFORE CALL - P2 10 | contrôle `in out` à l'entrée |
| c64104c | EXCEPTION NOT RAISED ON CALL - (A) | contrôle à l'entrée (à confirmer) |
| c64105a | EXCEPTION RAISED ON CALL TO P1 - 1 | à analyser |

## 2. Proposition : copie côté appelant

Tout se fait dans `CODE_PROCEDURE_CALL` ; l'appelé ne change pas (il continue de recevoir une adresse, celle d'une cellule temporaire).

Pour chaque formel `out` / `in out` de type scalaire ou d'accès (vue pleine, `FULL_TYPE_VIEW`) :

1. **Avant l'appel** (dans `INVERSE_RECURSE_ON_PARAMETERS`) :
   - déclarer deux cellules de cadre, `__CP<n>` (la copie, taille du type) et `__CA<n>` (l'adresse de l'actuel, Q), comme le fait déjà le contrôle des discriminants (`VAR __PRM<n>, Q`) ;
   - calculer l'adresse de l'actuel **une seule fois** (`CODE_OBJECT_ADDRESS`, ou la voie actuelle pour les composants indexés, sélectés, `X.ALL`, conversions), la ranger dans `__CA<n>` ;
   - `in out` : charger la valeur, la contrôler contre le sous-type du formel (`CODE_RANGE_CHECK`), la ranger dans `__CP<n>` ;
   - empiler l'adresse de `__CP<n>` (`LVA niv, __CP<n>`) à la place de celle de l'actuel.
2. **Après le `CALL`** (au même endroit que le contrôle actuel des accès contraints au retour, qu'il remplace) :
   - charger `__CP<n>`, la contrôler contre le **sous-type de l'actuel** (pour une conversion `T (V)` en actuel : convertir vers le type de `V`, LRM 6.4.1) ;
   - la ranger à l'adresse lue dans `__CA<n>`.
3. Si l'appelé lève, le code d'après `CALL` n'est pas exécuté : l'actuel reste intact, comme le veut 6.2.

**Pourquoi côté appelant ?**
- Un seul site à modifier ; les corps compilés (et `TEXT_IO`) ne changent pas de convention.
- Les retours anticipés (`return`) et les exceptions de l'appelé n'ont rien à faire.
- Les contrôles d'entrée et de retour portent sur les sous-types de l'actuel, que seul l'appelant connaît.

**Coût.** Deux cellules par paramètre concerné et quelques instructions par appel. Les `out` d'entiers sont fréquents dans le compilateur lui-même : la taille de T2 augmentera un peu.

## 3. Points à trancher

1. **Appels de fonctions** : Ada 83 n'a pas de paramètres `out` de fonction, rien à faire.
2. **Instances génériques et formels génériques** (`IN_GENERIC_BODY`, voie `CALLI`) : **exclus** de ce lot (décision du 24 novembre) ; ils gardent le passage par adresse actuel, sans régression.
3. **Appels d'entrées** (tasking) : hors périmètre.
4. **Point fixe** : la convention change pour tous les appels avec `out` scalaire, y compris dans TLALOC. Le point fixe T2 = T3 reste le critère ; un écart de comportement de T2 serait un indice de défaut.

**Résultat (lot 17).** c62003a, c62003b, c64104a et ce3905c gagnés, 0 perdu après la correction de l'égalité des records. c64104c (bornes de tableau) et c64105a ne relevaient pas de ce sujet. Restent : les génériques, les actuels convertis (`T (V)` scalaires) et les objets renommés.
