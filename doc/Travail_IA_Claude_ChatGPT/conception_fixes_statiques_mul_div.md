# Fixes : valeurs statiques, `*` et `/` (LRM 4.5.5, 4.6, 4.9, 4.10) — note de conception

*27 novembre 2026, après le lot 41. Point 2 de la liste du jour. Validée par l'utilisateur (« d'accord pour les points 1
à 3 », avec prudence dans les retouches au frontal). **Appliquée aux lots 42 et 43** ; état et mesures en section 5.*

## 1. Constat

Je partais de la multiplication et de la division des fixes. La cause principale est ailleurs : **la valeur
statique d'un opérande fixe est mal matérialisée**.

- **Conversion explicite d'une expression universelle statique** (`FX_1 (DEL1 * (FORTH + 1))`, idiome de toute la
  famille c4553x).
  - Le frontal plie la valeur exacte : `SM_VALUE` est un rationnel.
  - L'expanseur l'ignore et code l'expression en flottant.
  - Ce codage flottant est faux pour `universal_real` × `universal_integer`. L'entier est empilé sans `CVTIF` puis
    passé à `FDIV` ou `FMUL`, ou bien `MUL` entier est appliqué sur les bits d'un flottant.
  - Résultat : 0 ou n'importe quoi. Toutes les valeurs d'essai de c45532a valent 0.
- **Nombre nommé réel dans un contexte fixe implicite** (`X : FX := D2;`).
  - Le frontal laisse `SM_EXP_TYPE` = `universal_real` sur l'usage, alors qu'un littéral prend le type du contexte.
  - L'expanseur recode l'expression d'initialisation du nombre en flottant et range ces bits tels quels dans le fixe.
- **Opérateur typé fixe à valeur statique** (`X : FX := D2 * 128;`, résolu en `FX * INTEGER`).
  - La valeur pliée exacte n'est utilisée que pour le `-` unaire.
  - L'opérande `D2` est codé en flottant puis multiplié par `MUL` entier.
- **Valeurs hors de 64 bits.**
  - `CODE_STATIC_FIXED_VALUE` et une trentaine de sites lisent numérateurs et dénominateurs par
    `LONG_INTEGER'VALUE`.
  - Un small de 2⁻⁶³ (`SYSTEM.FINE_DELTA`) fait planter l'expanseur (c45534a, c45652a), et le produit `Dv·Ns` peut
    déborder.
  - `FIX1'SAFE_LARGE ** 2` (c46034a/b) donne un littéral `LI` que TARGET_CODE refuse.
- **`*` et `/` à l'exécution** (`CODE_FIXED_MUL_DIV_CONVERSION`).
  - Constantes de recadrage `NX·NY·DT / (DX·DY·NT)` calculées en `LONG_INTEGER` sans réduction croisée :
    débordement dans l'expanseur (c45532i/j/m/n, smalls de 2⁻³² à 2⁻⁴⁸).
  - `FIX * FIX` par `MUL` 64 bits avant recadrage : débordement silencieux dès que `rX·rY` dépasse 2⁶³.
  - `FIX / FIX` : la pré-mise à l'échelle de `rX` tronque avant la division.

**Prototype de mesure.** Le seul chemin statique dans `CODE_CONVERSION` (cible fixe, opérande à `SM_VALUE` réel,
emis par `CODE_STATIC_FIXED_VALUE`), sur T1, campagne complète :
- 18 gagnés : c45531b/f/j/n et c45532a à h, k, l, dont c45532b/f, qui plantaient (SIGFPE).
- 6 perdus, tous expliqués :
  - c45531c/d/g/h : opérande sans attribut `SM_VALUE`, garde de classe manquante dans le prototype ;
  - c46034a/b : valeur hors de 64 bits émise telle quelle. C'est le point 2.2 ; ces deux tests échouaient déjà avant.

## 2. Proposition, en deux lots

### Lot 42 — valeurs statiques exactes (LRM 4.9(12), 4.10, 4.6)

1. **Arithmétique exacte dans l'expanseur.**
   - L'arithmétique universelle du frontal (`UARITH`) est dans le corps de `SEM_PHASE` et n'est pas visible de
     l'expanseur.
   - Je propose un petit paquetage `ENTIERS_EXACTS` dans `UTILS` : naturels en chiffres de base 10 000, de taille
     bornée (80 chiffres décimaux) ; lecture et image décimales (format de `PRINT_NUM`) ; `*`, comparaison, `−`,
     division avec reste, PGCD.
   - Ada 83 simple, compilable par TLALOC. Environ 150 lignes.
2. **`CODE_STATIC_FIXED_VALUE` calcule la représentation à la compilation.**
   - `rep = Nv·Ds / (Dv·Ns)`, tronquée vers zéro comme aujourd'hui, puis `LI rep`, au lieu de `LI Nv`, `LI Ds`,
     `LI Dv·Ns`, `CVTIX`.
   - Si `rep` ne tient pas dans le type de base, qui fait 64 bits : `BRA STANDARD.ce_raise_` (LRM 4.6, et
     AI83-00387 pour CONSTRAINT_ERROR plutôt que NUMERIC_ERROR ; les tests acceptent l'un ou l'autre).
   - Le chemin des littéraux (`CODE_NUMERIC_LITERAL`) l'appelle au lieu de dupliquer la formule.
3. **Sites qui l'emploient :**
   - `CODE_CONVERSION` vers un fixe non formel, quand l'opérande a une valeur réelle statique (prototype, plus la
     garde de classe : `CLASS_USED_OBJECT`, `CLASS_NAME_VAL`, `CLASS_EXP_VAL`, comme `GET_STATIC_VALUE` du frontal) ;
   - opérateur prédéfini typé fixe à valeur statique : généralisation du cas du `-` unaire de `CODE_FUNCTION_CALL` ;
   - nombre nommé dans un contexte fixe.
     - **Frontal** (`RESOLVE_EXP`, `idl-sem_phase-expreso.adb`, fichier en CRLF) : pour un usage de `DN_NUMBER_ID`
       résolu vers un type fixe, ranger le type du contexte dans `SM_EXP_TYPE`, comme pour un littéral (« type
       résultat de la conversion implicite »).
     - Je limite ce changement aux contextes fixes. Ailleurs, rien ne change, puisque l'expanseur recode
       l'initialisation, ce qui est juste pour les entiers et les flottants.
     - **Expanseur** : branche `DN_NUMBER_ID` de `CODE_USED_OBJECT_ID`, contexte fixe → valeur statique.
4. **Smalls à 2⁶³.**
   - Les sites qui lisent le small par `LONG_INTEGER'VALUE` passent par `ENTIERS_EXACTS`.
   - Le bloc info d'un type fixe émet `NUMER` et `DENOM` en `LI`. Pour 2⁶³, ce qui tient dans 64 bits non signés, je
     vérifierai ce que TARGET_CODE en fait. Ces champs ne servent qu'aux génériques et à TEXT_IO.

### Lot 43 — `*` et `/` exacts à l'exécution (LRM 4.5.5)

Notations : `M / D` est le facteur de recadrage réduit, calculé exactement avec réduction croisée. On s'appuie sur
`CVTIX(I, A, B)` = `trunc(I·A / B)` sur 128 bits, à opérandes de pile, et sur l'identité
`trunc(trunc(x / a) / b) = trunc(x / (a·b))` pour des entiers `a, b > 0`.

- `FIX * FIX` = `CVTIX(rX, rY, D)`, puis `× M` si `M ≠ 1`. Le produit intermédiaire passe sur 128 bits, comme le
  veut c45532m (smalls de 2⁻⁴⁸).
  - Si `M ≠ 1` et `D ≠ 1` (smalls non binaires mêlés), je propose `CVTIX(rX·M, rY, D)` : exact tant que `rX·M`
    tient en 64 bits.
- `FIX / FIX` = `CVTIX(rX, M, rY)`, puis `DIV D` si `D ≠ 1`. C'est exact par l'identité, sans pré-troncature.
- `FIX / INT` (déjà exact) et `FIX * INT` : inchangés.
- `D` ≥ 2⁶³ : on le découpe en facteurs (`CVTIX(…, D₁)` puis `DIV D₂`), exact par l'identité. `M` ≥ 2⁶³ : TROU
  explicite.

## 3. Hors de ces lots

**Débordement à l'exécution → exception.**
- `MUL` 64 bits enroule en silence. Le quotient trop grand de `CVTIX` déclenche `#DE` (SIGFPE), donc un arrêt et non
  une exception Ada.
- c45534a (`0.5 * 75` avec small 2⁻⁶³) l'exige : c'est la question ouverte [Q4].
- Une variante contrôlée de `CVTIX`, sur les trois cibles et en macro fasmg, serait la voie propre. Je la propose
  pour plus tard, sauf avis contraire.

**Défauts vus en chemin, à noter.**
- Le frontal refuse `F : FLOAT := DEL1 * 128` (« EXP NOT OF REQUIRED TYPE »). Les opérateurs universels mixtes de
  LRM 4.10(4) manquent hors du contexte fixe.
- Il refuse aussi `X : FX := D2 * 128.0` en contexte fixe.
- L'expanseur code `universal_real / universal_integer` sans `CVTIF`. Ce défaut devient invisible pour les
  expressions statiques après le lot 42, mais il reste pour d'éventuelles formes non statiques.

**Chiffres et littéraux de c45531o/p et c45532o** (CODE_KO sur T1m) : le lot 42 devrait les traiter, à mesurer.

## 4. Questions

1. D'accord pour ce découpage (lot 42 statique, puis lot 43 exécution) ?
2. Frontal : changer `SM_EXP_TYPE` de l'usage d'un nombre nommé seulement en contexte fixe (ma proposition, risque
   minimal) ou dans tout contexte typé, comme pour un littéral ?
3. Débordement à l'exécution (CVTIX contrôlé) : plus tard, avec [Q4] ?

## 5. État après les lots 42 et 43

**Décisions.**
- Découpage en deux lots accepté.
- La retouche du frontal est limitée aux contextes fixes.
- Le débordement à l'exécution est reporté avec [Q4].

**Lot 42.** Il suit la section 2 avec deux ajouts :
- `BORNE_DE_TYPE` : une borne de type égale à 2⁶³·small, comme `RANGE -1.0 .. 1.0` avec `DELTA SYSTEM.FINE_DELTA`,
  devient le dernier nombre modèle (LRM 3.5.9), au lieu de lever CONSTRAINT_ERROR à l'élaboration ;
- le souligné dans l'exposant d'un littéral (`E0_1`, LRM 2.4.1), corrigé dans `idl-sem_phase-eval_num.adb`, une
  ligne. C'était la vraie cause de c24202a/c, que le premier état du lot faisait passer de CODE_KO à TROU.

Mesures du lot 42 :
- T1m 903 → 922, T2 906 → 922 ;
- c45532o est perdu sur T2 seul : c'était l'artefact du lot 19, et le lot 43 le regagne pour de bon ;
- 77 témoins passés ;
- point fixe 8 969 392 octets.

**Lot 43.** Il suit la section 2 :
- T1m 922 → 928 ;
- 78 témoins passés ;
- point fixe 8 991 512 octets.

**Défauts trouvés en chemin, hors de ces lots.**
1. **Small d'un delta puissance de 2** (frontal, `COMPUTE_IMPL_SMALL` de `idl-sem_phase-def_walk.adb`) — **corrigé au lot 45**.
   - La boucle s'arrête sur `ACCURACY <= 2·SMALL` : le small est la plus grande puissance de 2 **strictement**
     inférieure au delta. Pour `DELTA 2.0`, small = 1.0 au lieu de 2.0.
   - LRM 3.5.9(5) : « la plus grande puissance de deux **non supérieure** au delta ».
   - Effet : c35902d, dont le type `DELTA 2.0 RANGE ±2**64` sort de 64 bits ; `'SMALL` faux pour ces types.
   - La correction est une ligne, mais elle change la représentation de tous les fixes à delta puissance de 2, dans
     l'ACVC, TEXT_IO et TLALOC. À faire en lot séparé, campagne complète à l'appui.
2. **Comparaisons x86-64 de TARGET_CODE** (`CEQ` … `CLE`, et les `FCxx`) — **corrigé au lot 44** : `cmp [rbp], rbx` puis `setcc byte [rbp]`.
   - Seul l'octet bas de la cellule est écrit ; les octets hauts gardent ceux de l'opérande gauche.
   - `BT` et `BF` ne lisent que l'octet bas et n'en voient rien. Mais un booléen issu d'une comparaison à opérande
     gauche négatif, employé comme valeur entière, est faux : `BOOLEAN'IMAGE (F (X) <= 0)` lève PROGRAM_ERROR,
     ce qu'on voit au lot 41.
   - AArch64 (`cset`) et RISC-V (`sd`) écrivent la cellule entière.
   - Correction proposée : `setcc al ; movzx eax, al ; mov [rbp], rax`, ce qui change la taille déclarée de ces
     instructions.
3. ~~Frontal, opérateurs universels mixtes~~ : **pas un défaut** (vérifié le 27 novembre après-midi).
   - LRM 83 4.6(15) : une conversion implicite ne s'applique qu'à un *opérande universel convertible*, c'est-à-dire
     un littéral numérique, un nombre nommé ou un attribut, et non au résultat d'un opérateur universel.
   - `F : FLOAT := DEL1 * 128`, `X : FX := D2 * 128.0` et `R - 2.0 / 3.0` (`R` fixe) sont donc illégaux en Ada 83,
     et le frontal a raison de les refuser. Ada 95 a élargi cette règle.
   - `X : FX := D2 * 128` reste légal : il se résout en `FX * INTEGER`, et `D2` est convertible.
   - La remarque de la section 3 qui portait sur ces formes est caduque.
