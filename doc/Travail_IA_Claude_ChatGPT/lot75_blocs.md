# Lot 75 : `TLALOC.X86_64LFAS` produit par BIND

*Sur le lot 74 (`2ebca1f8`). Aucun source Ada ne change : seulement le script `bin/comp_TLALOC` et le fichier `bin/ADA__LIB/TLALOC.X86_64LFAS`.*

Depuis le lot 73, chaque sous-unité écrit son annexe `.WFINC` (ses `with`), et l'unité parente l'inclut en tête de son `.FINC`. Les cinq inclusions ajoutées à la main dans `TLALOC.X86_64LFAS` (APPELS_SYSTEME, DIRECT_IO, GRMR_TBL, GRMR_OPS, LEX) ne servent donc plus. `BIND TLALOC` produit le même fichier sans elles, aux lignes vides près. `comp_TLALOC` le refait désormais à chaque construction, avant fasmg et TARGET_CODE.

**Condition d'amorçage.** Le compilateur qui lance `comp_TLALOC` doit produire des `.WFINC`, c'est-à-dire être un T2 du lot 73 ou d'un lot ultérieur. C'est le cas chez toi. Un T1 construit par gnat à partir des sources actuelles convient aussi.

---

## `bin/comp_TLALOC`

### Rappel des ajouts manuels (fin de la compilation)

**Ancre :**

```bash
./$AdaC ../src/ada_comp/tlaloc.ads
./$AdaC ../src/ada_comp/tlaloc.adb

```

**Bloc à remplacer :**

```bash
#./$AdaC ../src/ada_comp/ada_comp.adb B	ne pas faire cela ADA_COMP.fas a des ajouts manuels
#	Rappel de ces ajouts :
#	Sa	0, EXCEPTIONS_TOP_CTX_disp
# if ~ definite DIRECT_IO
# include 'DIRECT_IO.FINC'
# end if
# if ~ definite GRMR_TBL
# include 'GRMR_TBL.FINC'
# end if
# if ~ definite GRMR_OPS
# include 'GRMR_OPS.FINC'
# end if
# if ~ definite LEX
# include 'LEX.FINC'
# end if
# include 'ADA_COMP.FINC'
```

**Bloc à insérer :**

```bash
# lot 75 : TLALOC.X86_64LFAS est produit par BIND, sans ajout manuel.
# Les with des sous-unites arrivent par leurs annexes .WFINC (lot 73).
```

### Branche T1 : BIND avant fasmg

**Ancre :**

```bash
if [ "${1:-}" = "T1" ]
then
```

**Bloc à insérer** (juste après l'ancre, avant `rm -f T2f.exe`) :

```bash
  # ceci pour la pile de gnat
  ulimit -s 1048576
  echo "          --------------------"
  echo "          Bind TLALOC with T1"
  echo "          --------------------"
  rm -f ./ADA__LIB/TLALOC.X86_64LFAS
  ./T1 BIND TLALOC
  [ -f ./ADA__LIB/TLALOC.X86_64LFAS ] || exit 1

```

### Branche T1 : avant `./T1 CODE`

L'`ulimit` remonte avant BIND (bloc précédent).

**Ancre :**

```bash
  echo "          Assemble T2 with TARGET_CODE"
  echo "          ----------------------------"
```

**Bloc à remplacer :**

```bash
# PROBLEME A VOIR :
#  ./TLALOC BIND TLALOC # Piege ici avec le fas modifié manuellement pour les withs non inclus recopie du .fas reference de bin/ADA__LIB
  # ceci pour la pile de gnat
  rm -f T2.exe
  ulimit -s 1048576
```

**Bloc à insérer :**

```bash
  rm -f T2.exe
```

### Branche T2 : BIND avant fasmg

**Ancre :**

```bash
else

  echo "          ----------------------"
  echo "          Assemble T3 with fasmg"
```

**Bloc à insérer** (entre `else` et le premier `echo`) :

```bash
  echo "          --------------------"
  echo "          Bind TLALOC with T2"
  echo "          --------------------"
  rm -f ./ADA__LIB/TLALOC.X86_64LFAS
  ./T2 BIND TLALOC
  [ -f ./ADA__LIB/TLALOC.X86_64LFAS ] || exit 1

```

### Branche T2 : avant `./T2 CODE`

**Ancre :**

```bash
  echo "          Assemble T3 with TARGET_CODE"
  echo "          ----------------------------"
```

**Bloc à remplacer** (le bloc inséré est vide) :

```bash
# PROBLEME A VOIR :
#  ./TLALOC BIND TLALOC # Piege ici avec le fas modifié manuellement pour les withs non inclus recopie du .fas reference de bin/ADA__LIB
```

---

## `bin/ADA__LIB/TLALOC.X86_64LFAS`

Le fichier est désormais la sortie de `BIND TLALOC`. `comp_TLALOC` le réécrit à chaque construction ; la version du dépôt sert à `CODE TLALOC` lancé à la main.

**Ancre :**

```
	SA	0, EXCEPTIONS_TOP_CTX_disp
```

**Bloc à remplacer** (le bloc inséré est vide) :

```

if ~ definite APPELS_SYSTEME
include 'APPELS_SYSTEME.FINC'
end if
if ~ definite DIRECT_IO
include 'DIRECT_IO.FINC'
end if
if ~ definite GRMR_TBL
include 'GRMR_TBL.FINC'
end if
if ~ definite GRMR_OPS
include 'GRMR_OPS.FINC'
end if
if ~ definite LEX
include 'LEX.FINC'
end if

```

Trois autres lignes vides disparaissent aussi : celles qui précèdent `exc_raise_:`, `ce_raise_:` et `ne_raise_:`. BIND ne les écrit pas.
