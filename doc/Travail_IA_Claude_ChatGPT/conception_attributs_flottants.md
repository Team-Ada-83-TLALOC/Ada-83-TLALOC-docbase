# Note de conception — attributs des types flottants (LRM 3.5.7, 3.5.8)

*25 novembre 2026. État : **à valider** (étape A prototypée, voir section 5). Familles visées : c35705a..k (11 FAILED), c35802a..k (11 FAILED).*

## 1. Constat

- **c35705a..k** comparent des littéraux exacts à `DN'LARGE`, `DN'SMALL`, `DN'EPSILON` (type non formel). **c35802a..k** vérifient `'DIGITS`, `'MANTISSA`, `'SMALL`, `'LARGE`, `'EPSILON`, `'EMAX`, `'SAFE_EMAX`, `'SAFE_SMALL`, `'SAFE_LARGE`, une fois sur un type ordinaire et une fois sur un formel `DIGITS <>` dans un corps générique.
- Pour `TYPE DN IS DIGITS 5`, TLALOC émet `DN'MANTISSA` = 24 et `DN'BASE'MANTISSA` = 24 (code de c35802a : `LI 24 ; LI 18 ; CNE`). Le modèle de l'Ada 83 demande 18.
- **Cause, côté expanseur** : `CODE_FLOAT_MANTISSA`, `CODE_FLOAT_EPSILON`, `CODE_FLOAT_EMAX`, `CODE_FLOAT_SMALL` et `CODE_FLOAT_LARGE` (`expander-expressions.adb`, vers la ligne 2700) empilent les **valeurs machine** IEEE (24 ou 53, 2^-23 ou 2^-52, 128 ou 1024, plus petit normal, plus grand fini), selon `FLOAT_BITS`. Ces mêmes routines servent aux attributs du modèle (`'MANTISSA`, `'EMAX`, `'EPSILON`, `'SMALL`, `'LARGE`, `'SAFE_*`) et aux attributs `MACHINE_*`. `'DIGITS` est juste pour un type ordinaire (lecture de `SM_ACCURACY`), mais rend 15 pour un formel (« valeur machine, comportement historique »).
- **Côté frontal** (`idl-sem_phase-att_walk.adb`, pliage statique), les formules sont partiellement fausses : `EPSILON` = 2^-B (au lieu de 2^(1-B)), `EMAX` = 4·D (au lieu de 4·B), `SAFE_*` choisis selon `GET_BASE_TYPE (…) = PREDEFINED_INTEGER` (comparaison toujours fausse pour un flottant), `MACHINE_MANTISSA` = 23 ou 51 (alors que l'expanseur rend 24 ou 53). `GET_FLOAT_MANTISSA` est juste : B = bits(10^D) + 1. Ces valeurs pliées ne servent que dans les expressions statiques (nombre nommé, par exemple) ; l'expanseur ne les lit pas. Deux chemins, deux vérités, comme le signalait déjà le commentaire de `CODE_FOLDED_ATTRIBUTE`.

## 2. Règles (LRM 3.5.7, 3.5.8) et valeurs retenues

Pour un type de précision D :

| Attribut | Valeur |
|---|---|
| `'DIGITS` | D |
| `'MANTISSA` | B = ⌈D·log₂10⌉ + 1 ; calcul exact en entiers : B = k + 1, k plus petit entier tel que 2^k ≥ 10^D (D·log₂10 n'est jamais entier pour D ≥ 1) |
| `'EMAX` | 4·B |
| `'EPSILON` | 2^(1−B) |
| `'SMALL` | 2^(−EMAX−1) |
| `'LARGE` | 2^EMAX · (1 − 2^(−B)) |
| `'SAFE_EMAX` | celui du type de base (choix d'implémentation) |
| `'SAFE_SMALL` | 2^(−SAFE_EMAX−1) |
| `'SAFE_LARGE` | 2^SAFE_EMAX · (1 − 2^(−B de la base)) |

Exemple, D = 5 : B = 18, EMAX = 72, EPSILON = 2^-17, SMALL = 2^-73, LARGE = 2^72·(1 − 2^-18) ; ce sont exactement les littéraux de c35705a et c35802a.

**Type de base** : `FLOAT` (D = 6, B = 21, EMAX = 84) si D ≤ 6, `LONG_FLOAT` (D = 15, B = 51, EMAX = 204) sinon. `T'BASE'…` applique les formules à la précision de la base.

**`SAFE_EMAX` proposé** : 125 pour `FLOAT`, 1021 pour `LONG_FLOAT`.
- Contrainte du LRM : SAFE_EMAX ≥ EMAX de la base (84, 204) : tenue.
- `SAFE_SMALL` = 0,5·2^(−SAFE_EMAX) doit rester un **normal** IEEE : 2^-126 en simple, 2^-1022 en double. Le frontal actuel (126, 1022) donnerait des sous-normaux, et TARGET_CODE refuse un littéral sous-normal (`DOUBLE_BITS`).
- 125 pour `FLOAT` reste compatible avec un futur stockage simple précision (`FLOAT'SIZE` = 32), bien qu'un `FLOAT` soit aujourd'hui porté en double à l'exécution (vérifié : `LONG_FLOAT (1.0/3.0 : FLOAT)` = `1.0/3.0 : LONG_FLOAT`).

**Hors champ** : les attributs `MACHINE_*` gardent leurs valeurs actuelles côté expanseur (TEXT_IO en dépend : `FLOAT_IO.GET` lit `NUM'MACHINE_MANTISSA`, `'MACHINE_EMIN`, `'MACHINE_EMAX`, `'MACHINE_RADIX` ; ce sont ses seuls usages d'attributs flottants). Seule l'incohérence du frontal (23/51 contre 24/53) serait alignée sur l'expanseur. Les sources de TLALOC n'utilisent aucun attribut flottant : aucun effet sur T2 attendu.

## 3. Étape A — types non formels (gain attendu : c35705a..k)

**Expanseur.**
1. Une fonction `EST_FLOTTANT_MODELE` : préfixe `DN_FLOAT`, non formel, `SM_ACCURACY` présent.
2. Une procédure `CODE_FLOAT_MODEL (QUOI)` contenant `MANTISSE_MODELE (D)` (calcul entier ci-dessus, en `LONG_INTEGER`, D ≤ 18). Elle est appelée depuis les branches `MANTISSA`, `EMAX`, `EPSILON`, `SMALL`, `LARGE`, `SAFE_EMAX`, `SAFE_SMALL` et `SAFE_LARGE` de `CODE_ATTRIBUTE`, distinctes des `MACHINE_*`, et chacune garde l'ancienne routine en repli pour un formel. D est lu sur `SM_ACCURACY` du type du préfixe (`PREFIX_TYPE_SPEC`, qui suit déjà `SM_BASE_TYPE` pour `'BASE`).
3. Émission **exacte** des réels par littéraux de base 2, convertis exactement par `FLOAT_IO.GET` (lot 7) :
   - `2#1.0#E-73` pour `SMALL` et `SAFE_SMALL` ;
   - `2#1.0#E-17` pour `EPSILON` ;
   - `2#0.111…1#E+72` (B chiffres 1) pour `LARGE` et `SAFE_LARGE`.

   Ni conversion intermédiaire en `LONG_FLOAT` ni `LONG_INTEGER'VALUE` (2^204 ne tient pas dans 64 bits).
4. Les entiers par `LI`.

**Frontal** (pliage statique, pour que les deux chemins disent la même chose) : corriger `EPSILON`, `EMAX` et `SAFE_*`. Choix de la base par `GET_BASE_TYPE (PREFIX_TYPE) = PREDEFINED_FLOAT` ou par D ≤ 6, et `SAFE_EMAX` 125 ou 1021. `MACHINE_MANTISSA` passe à 24 ou 53.

**Témoin `fltatt1`** : D = 5 et D = 15, chaque attribut contre son littéral exact, en dynamique et en statique (nombre nommé `M : CONSTANT := DN'MANTISSA;`), plus `'BASE`.

## 4. Étape B — formels `DIGITS <>` (gain attendu : c35802a..k)

Dans un corps générique partagé, tout se déduit du `DIGITS` de l'actuel. Il manque seulement ce nombre à l'exécution.

1. **Info de type flottant** : ajouter `DIGITS` après `LST` (offset 24) dans tous les blocs d'info flottants : déclaration de type, sous-type à contrainte `DIGITS`, dérivé, et les `_FLOAT` / `_LONG_FLOAT` de STANDARD. Déclarer `FLOAT_USE_INFO` (SIZ, FST, LST, DIGITS) dans `_standrd.adb`, sur le modèle de `FIXED_USE_INFO`, pour les offsets symboliques.
2. **Corps générique** : `T'DIGITS` = `LA <niveau>, -GFP_ofs ; LID , -T__u_ofs, STANDARD._FLOAT_USE_INFO.DIGITS`. Les autres attributs passent par des fonctions du runtime dans `_standrd.adb` : `FLOAT_MODEL_MANTISSA (D)`, et les réels construits avec `2.0 ** N`, exacts puisque le `**` flottant à exposant négatif est fait (lot 19). `T'BASE'…` se déduit de D (6 ou 15).
3. STANDARD change : régénérer `bin/ADA__LIB`, comme au lot 19.

**Témoin `fltatt2`** : les mêmes vérifications dans une procédure générique instanciée avec D = 5 et D = 15.

## 5. Mesure du prototype de l'étape A (25 novembre, non livré)

Prototype de l'expanseur seul (sans le frontal), sur une copie des sources du lot 20, campagne ciblée de 315 tests (c357, c358, c359, c46, c455, cc32) :
- **gagnés : c35705a..k (11), perdus : 0**, TROU inchangés ;
- c35802a et c35802g : toute la partie « type ordinaire » passe, y compris `'SAFE_*` et `'BASE'…`. Il ne reste que les 7 vérifications sur le formel générique, c'est-à-dire l'étape B.

Questions à trancher :
1. `SAFE_EMAX` 125 / 1021 ?
2. Corriger aussi le frontal dans l'étape A, ou laisser le pliage statique pour plus tard ?
3. Livrer A seule (lot 21) puis B, ou A et B ensemble ?

## Annexe — défaut voisin relevé le 25 novembre (cause 2, génériques)

Une conversion `INTEGER (X)`, avec `X : NUM` formel, dans une **fonction locale** d'une procédure de **paquetage** générique fait planter l'exécutable (SIGSEGV ; préexistant, T1m d'origine). Même conversion dans une fonction de fonction générique : correct. Même fonction locale, paramètre `FLOAT` : correct. Réduit dans `gennest2.ada` :

```ada
GENERIC TYPE NUM IS DIGITS <>; PACKAGE G IS PROCEDURE P (V : NUM; R : OUT INTEGER); END G;
PACKAGE BODY G IS
     PROCEDURE P (V : NUM; R : OUT INTEGER) IS
          W : NUM := V;
          FUNCTION F (X : NUM) RETURN INTEGER IS BEGIN RETURN INTEGER (X); END F;
     BEGIN R := F (W); END P;
END G;
```

Probablement un accès au cadre générique (`GFP`, `NUM__ld_ofs`) calculé au mauvais niveau dans un sous-programme imbriqué de deux crans. À verser à la note sur le modèle d'exécution des génériques.
