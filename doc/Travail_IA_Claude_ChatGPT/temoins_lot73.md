# Témoins du lot 73 : valeurs statiques, 'BASE, littéraux chaîne, with des sous-unités

Le patch verse un témoin nouveau dans `tests_TLALOC/` : **`vstat1.ada`**, avec son unité préalable **`vstat1_0.ada`**.

- **`vstat1_0`** est un paquetage qui n'est withé que par une sous-unité du témoin.
  - Son élaboration met `COMPTEUR` à 20 ; `SUIVANT` l'incrémente.
  - Le corps séparé lit 21 seulement si `vstat1_0` est inclus **et élaboré avant lui**.
- **`vstat1`**, ce qu'il vérifie :

| Partie | Vérification |
|---|---|
| `LONG_FLOAT (SYSTEM.TICK)` | vaut `2.0 ** (-29)` (nombre nommé réel de SYSTEM, émis avant en `LI 1/ 1`) |
| `LONG_FLOAT (SYSTEM.FINE_DELTA)`, `PETIT : constant := 2.0 ** (-63)` | égaux, et `L * 2.0 ** 63 = 1.0` (double exact) |
| `TIERS : constant := 1.0 / 3.0`, `-TIERS` | double le plus proche ; signe (`FNEG`) |
| `P.C` (constante FLOAT statique par nom développé) | vaut `0.1` |
| `MIN_VAL : constant := -9_223_372_036_854_775_808` | `= LONG_INTEGER'FIRST`, `= SYSTEM.MIN_INT` (avant : `LI 9223372036854775808 ; NEG`) |
| `MASQUE : constant := 2 ** 5 - 1` | vaut 31 (émis par sa valeur) |
| `2_147_483_648 IN INTEGER` | lève CONSTRAINT_ERROR (ou NUMERIC_ERROR) |
| `DURATION'BASE'FIRST`, `FLOAT'BASE'LAST` | ne plantent plus ; bornes cohérentes avec `DURATION'FIRST`, `FLOAT'LAST` |
| `"ABC" = "ABC"`, `/=`, `<`, `<=`, `"A""B" = "A""B"` | comparés à la compilation |
| corps séparé `CORPS_SEPARE` withant `VSTAT1_0` | `VU = 21` (annexe `.WFINC`) |
| `TEXT_IO.CREATE (F, OUT_FILE, "/REPERTOIRE_ABSENT/F")` | NAME_ERROR |

**Résultats.**
- `vstat1` passe avec T1 et T2.
- Les 134 témoins de `tous_temoins.sh` passent avec T1 et T2 : la liste du lot 72, plus `vstat1`.

**`tous_temoins.sh`.** La liste se termine par `… txtdef1 adrgen1 vstat1 $EXTRA`. Il faut copier `vstat1.ada` et `vstat1_0.ada` dans `$R/temoins`.
