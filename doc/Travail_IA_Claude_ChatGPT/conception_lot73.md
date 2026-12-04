# Lot 73 : petits défauts révélés par les macros (note de conception, validée)

## 1. Objet et mesure

Le lot traite les défauts du § 6 de `conception_macros_adresses.md`. Un défaut s'y ajoute, trouvé en route : BIND ne suit pas les `with` d'une sous-unité (cd5003c/d/h, ca1107a).

Un **prototype non livré** (≈ 360 lignes, tout dans l'expanseur, plus 3 lignes de `text_io.adb`) les traite tous, sauf les noms de 255 caractères (§ 7). Il a été mesuré sur T1, campagne `camp_73b` :

- **1 364 → 1 375 PASSED (+11), 0 perdu.**
  - Gagnés : c24201a, c45232a, ca1107a, ca5003b, cd5003d, cd5003h, cd7101b, cd7103d, cd7104b, ce3102b, ce3107a.
- **Reclassés non applicables** (légitime) : c96005b, ce2203a, ce2403a.
  - c96005b : DURATION'BASE n'a pas de valeur au-delà de DURATION.
  - ce2203a, ce2403a : FORM_STRING2 vaut `CANNOT_RESTRICT_FILE_CAPACITY`.
  - Avant, ce2203a et ce2403a échouaient parce que `"X" = "X"` valait FALSE (§ 4).
- **cd5003c** passe de CODE_KO à FAILED. Il bute désormais sur le défaut du § 7.2, comme cd5003f.

Vérifications du prototype :

- Les 133 témoins passent avec T1.
- Point fixe T2 = T3 : 10 004 016 octets.
- fasmg assemble TLALOC entier : 10 013 384 octets, 21 passes.
- `T_b` = T2t, mais `T_a` ≠ T2t (10 004 840). L'écart est expliqué au § 2.3 et au § 5 : le lot change le code produit de TLALOC.

## 2. Valeurs statiques universelles (c24201a, c45232a, cd7101b, cd7103d, cd7104b)

### 2.1 Les trois défauts

1. **Valeur statique réelle émise en rationnel.** `LI PRINT_NUM (SM_VALUE)` donne `LI 1/ 1` ou `LI 1/09223372036854775808` pour SYSTEM.TICK, SYSTEM.FINE_DELTA ou un nombre nommé réel : TARGET_CODE lève LEX_FAULT.
2. **Valeur entière hors du type de base**, émise telle quelle : `LI 18446744073709551614` (NEG_BASED_INT), `LI 9223372036854775808`. Le lexer de TARGET_CODE déborde. Dans un type de 32 bits, `2_147_483_648 in INTEGER` valait TRUE.
3. **Nombre nommé recodé par son expression.** `MIN_VAL : constant := -9223372036854775808` donnait `LI 9223372036854775808 ; NEG` au lieu de sa valeur (LRM 3.2.2 : un nombre nommé a une valeur statique).

### 2.2 Règle : un point d'émission unique

`FIXES.CODE_VALEUR_STATIQUE (VALEUR, CIBLE)` émet la valeur statique `SM_VALUE` du frontal dans le type CIBLE :

| Valeur | Cible | Code |
|---|---|---|
| réelle | fixe | représentation exacte (`CODE_STATIC_FIXED_VALUE`, lot 42) |
| réelle | autre (flottant, universel) | **double le plus proche, arrondi au pair**, calculé exactement par ENTIERS_EXACTS et émis en littéral de base 2 : `LIF 2#1.bbb#E±e`, puis `FNEG` si la valeur est négative. FLOAT_IO.GET le convertit sans perte (lot 7). |
| entière | entière | `LI v` si `v` tient dans 64 bits **et** dans l'intervalle statique du type de base ; sinon `BRA STANDARD.ce_raise_` suivi de `LI 0` (CONSTRAINT_ERROR, LRM 4.10 et 11.1 ; les tests admettent aussi NUMERIC_ERROR) |

Elle sert à cinq sites :

- littéral entier long (`DN_NUM_VAL`) ;
- nombre nommé par nom simple : `SM_VALUE` du nom, au lieu de recoder `SM_INIT_EXP` ;
- nombre nommé par nom développé (`SYSTEM.TICK`) ;
- constante statique scalaire par nom développé (`P.C`) ;
- borne d'un type sans patron (§ 3).

Le calcul du double cherche `s` tel que `q = N·2^s / D` tienne entre 2^52 et 2^53 − 1. Il arrondit `q` au pair d'après le reste, puis écrit `q / 2^52 · 2^(52−s)`. Hors des doubles normalisés, ou au-delà de 160 chiffres, il émet un TROU explicite.

### 2.3 Effet sur le code de TLALOC

Les nombres nommés de TLALOC sont désormais émis par leur valeur. Par exemple `2**5 - 1` devient `LI 31`, au lieu de `LI 2 ; LI 5 ; DEC ; SHL ; LI 1 ; SUB`. `'a' - 'A'` devient `LI 32`.

C'est la source de `T_a` ≠ T2t. On le voit en comparant les `.FINC` de TLALOC produits par le T2 du lot 72 et par le prototype, après normalisation du format des littéraux (`LI 0154` → `LI 154`) : il ne reste que ces repliements (EXPANDER, LEX, NOD_WALK, VIS_UTIL…) et les inclusions `.WFINC` du § 5.

## 3. `'BASE'FIRST` / `'BASE'LAST` d'un type sans patron (c96005b, FLOAT'BASE'LAST)

La base d'un prédéfini (`_duration`, FLOAT'BASE) n'est jamais compilée : elle n'a pas de `CD_LEVEL`, et `CODE_SCALAR_SUBTYPE_FIRST_LAST` plantait (`idl.adb:506`).

Règle : si le type n'a pas de niveau et que son `SM_RANGE` a des bornes statiques, on émet la borne par `CODE_VALEUR_STATIQUE`.

## 4. Comparaison de deux littéraux chaîne (ce2203a, ce2403a)

Dans `"ABC" = "ABC"`, le frontal ne donne de type à aucun des deux littéraux. `COMPOSITE_OPERATORS` retombait alors sur la comparaison scalaire et comparait **deux adresses** (`LCA … LCA … CNE`) : `"ABC" = "ABC"` valait FALSE, et `"ABC" < "ABD"` valait FALSE.

Règle : deux littéraux chaîne sans type sont comparés **à la compilation**. Leurs valeurs sont connues ; l'ordre est celui des positions des caractères (LRM 4.5.2), et les guillemets doublés sont rendus simples. On émet `LI 1` ou `LI 0`.

Corriger le frontal serait plus juste : donner STRING aux deux littéraux lors de la résolution d'un opérateur prédéfini, dans `red_subp`. Mais les paramètres d'un opérateur prédéfini n'y portent pas de type, et la correction toucherait la résolution des surcharges. Je ne la propose pas ici.

## 5. Les `with` d'une sous-unité (cd5003c/d/h, ca1107a)

Le `.FINC` d'une sous-unité est inclus **dans** le corps de son parent, à l'endroit de la souche, donc dans un namespace imbriqué. Ses `with` n'y étaient pas inclus (`EMIT_INCLUDES => FALSE`), et rien d'autre ne les incluait : `STANDARD.SPPRT13.VARIABLE_ADDRESS_disp` était introuvable.

### 5.1 Règle

À la compilation d'une sous-unité, l'expanseur écrit un **fichier annexe `<unité>.WFINC`**, à côté de son `.FINC` (`CODI.OUVRIR_ANNEXE` / `FERMER_ANNEXE`). Il contient :

- les inclusions gardées de ses `with` (`if ~ definite X include 'X.FINC'`) ;
- les inclusions des `.WFINC` de ses propres souches.

Toute unité qui contient des souches inclut **en tête de son `.FINC`, au niveau bibliothèque**, le `.WFINC` de chacune : `INCLURE_ANNEXES_DES_SOUCHES` parcourt la partie déclarative du corps, LRM 10.2. Les unités withées par une sous-unité sont donc incluses et élaborées **avant** l'unité. Un corps de paquetage séparé, qui s'élabore avec son parent (cd5003h), les trouve prêtes.

### 5.2 Conséquences

- Une souche dont la sous-unité n'a pas été compilée par le nouveau compilateur fait échouer l'assemblage (`.WFINC` absent). C'était déjà le cas du `.FINC`.
- **Amorçage.** Le T2 du lot 72 compile les sources du lot 73 sans `.WFINC` : rien ne change pour lui. Le nouveau compilateur, qui recompile tout, les produit (68 pour TLALOC). `comp_TLALOC` n'a rien à changer, les `.WFINC` vivant dans `ADA__LIB` avec les `.FINC`.

## 6. TEXT_IO.CREATE sur un répertoire inexistant (ce3102b, ce3107a)

L'appel système rend `-errno`. Les codes −2 (ENOENT), −20 (ENOTDIR) et −36 (ENAMETOOLONG) lèvent NAME_ERROR : le nom n'identifie pas de fichier externe (LRM 14.2.1). Les autres échecs lèvent toujours USE_ERROR.

## 7. Hors du lot, pour la suite

### 7.1 Noms d'unité de 255 caractères (c23003b/c/g/h/i/j, 6 tests)

Le nom de fichier `<nom>.DCL` dépasse les 255 octets de Linux et la limite de `STORE_SYM`. Les noms de fichiers sont construits en plusieurs endroits :

- `LIB_PHASE.MAKE_FILE_SYM` et ses appelants ;
- les inclusions de l'expanseur, faites par le nom d'unité ;
- le `.X86_64LFAS` de BIND.

Il faudrait une fonction unique NOM_DE_FICHIER (préfixe + hachage au-delà de 240 caractères), puis mesurer la tenue des identificateurs de 255 caractères en aval (lexer de TARGET_CODE, fasmg). C'est plus large, pour 6 tests : je propose un lot à part, plus tard.

### 7.2 Retour d'un tableau contraint depuis une fonction d'un corps de paquetage imbriqué (cd5003c, cd5003f)

`X := IDENT (ATYPE'(others => 3))`, avec `IDENT` déclarée dans un corps de paquetage local, laisse un dernier composant faux (32767). Le défaut est préexistant, sans rapport avec les clauses d'adresse : il se reproduit par un essai de 15 lignes (`retarr1`). C'est une piste pour le lot suivant ; elle touche la zone du lot 41 (retour contraint).

## 8. À valider

1. `CODE_VALEUR_STATIQUE` comme point d'émission unique : double le plus proche en base 2 ; CONSTRAINT_ERROR hors du type de base ; nombres nommés émis par leur valeur, ce qui change le code de TLALOC.
2. Les bornes statiques d'un type sans patron.
3. Le pliage à la compilation des comparaisons de deux littéraux chaîne, plutôt qu'une correction du frontal.
4. L'annexe `.WFINC` des sous-unités.
5. NAME_ERROR de TEXT_IO.CREATE selon errno.
6. Le report des noms longs et du retour de tableau (§ 7).

Après validation : campagne T2, témoin `lot73a` (valeurs statiques, `'BASE`, littéraux chaîne, sous-unité withant une unité, CREATE), livraison.

**Validé par l'utilisateur** le 2 décembre 2026. Il connaissait le défaut de BIND : c'est pour lui qu'il avait ajouté à la main des inclusions dans `TLALOC.X86_64LFAS`.

## 9. Réalisation (lot 73)

Commit local `05770761`, sur `d1d27eb8`. Le code est celui du prototype mesuré, sans changement ; s'y ajoute le témoin `vstat1` (et `vstat1_0`).

### 9.1 Mesures

- **T1 et T2 : 1 364 → 1 375 PASSED (+11), 0 perdu.** Campagnes `camp_73b` (T1) et `camp_73t2` (T2).
- Les 134 témoins passent avec T1 et T2.
- Point fixe T2 = T3 : 10 004 016 octets.
- `T_a` (10 004 840) ≠ T2t, expliqué au § 2.3 ; `T_b` = T2t.
- fasmg : 10 013 384 octets, 21 passes.
- Divergences T1/T2 : les mêmes qu'avant (c23003*, c36202c).

### 9.2 `TLALOC.X86_64LFAS`

Avec les `.WFINC`, les cinq inclusions ajoutées à la main (APPELS_SYSTEME, DIRECT_IO, GRMR_TBL, GRMR_OPS, LEX) ne servent plus.

- Sans elles, le TLALOC du lot 73 se relie, et le compilateur obtenu se reproduit à l'identique.
- `BIND TLALOC` produit alors le même fichier, aux lignes vides près.

Le fichier reste pourtant **inchangé dans ce lot**, à cause de l'amorçage. Le T2 du lot 72 compile les sources du lot 73 sans produire de `.WFINC`, et ces inclusions restent nécessaires pour relier ce premier compilateur. On pourra les retirer, ou reprendre `BIND TLALOC`, quand un T2 du lot 73 sera en place.

