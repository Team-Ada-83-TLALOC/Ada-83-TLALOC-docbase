# Témoins du lot 72 : clauses d'adresse générales

Témoin nouveau, versé dans `tests_TLALOC/` par le patch :

- **`adrgen1.ada`**, avec son unité préalable **`adrgen1_0.ada`**.
  - L'unité préalable est compilée d'abord ; `temoin.sh` le fait seul depuis le lot 68.
  - `adrgen1_0` déclare trois zones `Z1`, `Z2`, `Z3` (64 LONG_INTEGER chacune).
  - Elle déclare aussi une variable de paquetage à clause d'adresse, `COMPTEUR` à l'adresse de `Z3`, écrite par `INCR` dans son corps.

Ce que vérifie `adrgen1` :

| Partie | Vérification |
|---|---|
| Entier `I := 5` à l'adresse de `Z1` | valeur initiale écrite à travers la cellule ; `I'ADDRESS = Z1'ADDRESS` |
| Entier `J` à la même adresse | `J` voit 5, puis `J := 9` est vu par `I` |
| Paramètre `out` | `SET (I)` : `I` et `J` valent 42 (l'actuel passe l'adresse de la donnée, pas celle de la cellule) |
| Énuméré, booléen, caractère | valeurs initiales, écriture, `'ADDRESS` |
| Flottant, fixe | valeurs initiales ; `in out` flottant (`DOUBLE (F)`) ; `X := X * 3` |
| Accès `P` | `null` implicite ; `P := new …` ; `P.V := 2` ; `P.N := P` ; `P.N.V` ; `P.ALL` |
| Tableau `T` | agrégat initial, `T (3) :=`, tranche, égalité |
| Chaîne `S` | initialisée par littéral (copie contrôlée), tranche écrite |
| Record `R` | composants par défaut (11, 'B') écrits à travers, agrégat affecté |
| Accès à tableau `PA` | `PA (2) :=`, `PA.ALL (2)` |
| Variable de paquetage | `ADRGEN1_0.COMPTEUR := 0` (nom développé), `INCR` deux fois, lue par `COMPTEUR` et `ADRGEN1_0.COMPTEUR`, `'ADDRESS` |
| Recouvrement d'une variable locale | ancienne forme C8, `for NA use at N'ADDRESS` (scalaire) et `for W use at V'ADDRESS` (tableau) |
| Instance | `OBJ` d'un paquetage générique à l'adresse `Z1 (40)'ADDRESS`, relu par un entier `K` à la même adresse |

Les adresses `Z2 (k)'ADDRESS` emploient `'ADDRESS` d'un préfixe indexé, nouveau dans ce lot.

**Résultats.**
- `adrgen1` passe avec T1 et avec T2.
- Les 133 témoins de `tous_temoins.sh` passent avec T1 et T2 : liste du lot 71, plus `adrgen1`.
- L'oracle `bin/addr_ov1.adb` du recouvrement C8 donne toujours « 27 OK, 0 ECHECS ».

**`tous_temoins.sh`.** La liste se termine maintenant par `… fichflt1 fichtmp1 txtdef1 adrgen1 $EXTRA`. Il faut copier `adrgen1.ada` et `adrgen1_0.ada` dans `$R/temoins`.
