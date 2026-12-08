# Scripts de session — chantier bibliothèque (lots 109 à 114)

*8 décembre 2026. À recréer dans `$R/outils` (`R=/home/claude`), en plus de ceux de `scripts_session_lot98.md` et antérieurs. Le clone du dépôt est ici `$R/depot/Ada-83-TLALOC-compiler`. Les quatre `essai_*.sh` prennent `C=` une campagne préparée et s'emploient par paires : même sortie avec T1 et avec T2.*

## `build_essai.sh`

```bash
#!/bin/bash
D=/home/claude/depot/Ada-83-TLALOC-compiler
mkdir -p $D/build && cd $D/build || exit 1
ADA="-aI../src/ada_comp -aI../src/cli -aI../src/communs -aI../src/par_phase -aI../src/sem_phase -aI../src/expander -aI../src/target_code -aI../src/pretty -I../bin/idl_tools"
gnatmake -q $ADA -D ./ -o /home/claude/campagne/${1:-T1x}.exe -gnat83 -g -O1 -aO./ ../src/ada_comp/tlaloc.adb -bargs -E 2>&1 | grep -v "^x86_64" | head -30
```

## `compile_seul.sh`

```bash
#!/bin/bash
cd $1; ulimit -s 1048576; rm -f ./diana.bin; rm -f ./ADA__LIB/*.DCL ./ADA__LIB/*.BDY ./ADA__LIB/*.SUB ./ADA__LIB/*.FINC ./ADA__LIB/*.BFINC ./ADA__LIB/ADA__LIB.CAT
AdaC=${AdaC:-"T1 COMPILE "}
grep -h '^\./\$AdaC' comp_PREDEFS comp_TLALOC | while read l; do eval "$l" > /dev/null 2>&1; done
```

## `autocomp.sh`

```bash
#!/bin/bash
R=/home/claude; D=$R/depot/Ada-83-TLALOC-compiler; T1=$(readlink -f $1); A=${2:-/tmp/autoroot}
rm -rf $A; mkdir -p $A; cp -r $D/bin $D/src $A/
cp $T1 $A/bin/T1.exe; cd $A/bin; ulimit -s 1048576
printf 'P ./ADA__LIB/\nT 1\n' > ADA__LIB/ADA__LIB.CTL
bash $R/outils/compile_seul.sh $A/bin
rm -f ADA__LIB/TLALOC.X86_64LFAS ADA__LIB/TLALOC.x86exe
./T1.exe <<< "BIND TLALOC" > bind_T1.log 2>&1; ./T1.exe <<< "CODE /TARGET_CPU=X86_64 TLALOC" > code_T1.log 2>&1
[ -f ADA__LIB/TLALOC.x86exe ] || { echo "CODE T1 ECHOUE"; tail -3 code_T1.log; exit 1; }
mv ADA__LIB/TLALOC.x86exe T2t.exe; cp T2t.exe T2.exe; chmod +x T2.exe; python3 -I $R/outils/patch_memsz.py T2.exe 4294967296
mkdir -p T1lib; cp ADA__LIB/*.FINC T1lib/; cp ADA__LIB/ADA__LIB.CAT T1lib/ 2>/dev/null; cp ADA__LIB/ADA__LIB.CTL T1lib/
printf 'P ./ADA__LIB/\nT 1\n' > ADA__LIB/ADA__LIB.CTL
AdaC="T2 COMPILE " bash $R/outils/compile_seul.sh $A/bin
rm -f ADA__LIB/TLALOC.X86_64LFAS ADA__LIB/TLALOC.x86exe
./T2.exe <<< "BIND TLALOC" > bind_T2.log 2>&1; ./T2.exe <<< "CODE /TARGET_CPU=X86_64 TLALOC" > code_T2.log 2>&1
[ -f ADA__LIB/TLALOC.x86exe ] || { echo "CODE T2 ECHOUE"; tail -3 code_T2.log; exit 1; }
cp ADA__LIB/TLALOC.x86exe T3.exe
ls -l T2t.exe T3.exe | awk '{print $5, $9}'
cmp T2t.exe T3.exe && echo "POINT FIXE OK"
```

## `deux_compilateurs.sh`

```bash
#!/bin/bash
R=/home/claude; D=$R/depot/Ada-83-TLALOC-compiler; T2O=$(readlink -f $1); REF=$(readlink -f $2); A=${3:-/tmp/deuxroot}
rm -rf $A; mkdir -p $A; cp -r $D/bin $D/src $A/; cd $A/bin; ulimit -s 1048576
cp $T2O T2.exe; chmod +x T2.exe; python3 -I $R/outils/patch_memsz.py T2.exe 4294967296
for etape in a b; do
  printf 'P ./ADA__LIB/\nT 1\n' > ADA__LIB/ADA__LIB.CTL
  AdaC="T2 COMPILE " bash $R/outils/compile_seul.sh $A/bin
  rm -f ADA__LIB/TLALOC.X86_64LFAS ADA__LIB/TLALOC.x86exe
  ./T2.exe <<< "BIND TLALOC" > bind_$etape.log 2>&1
  ./T2.exe <<< "CODE /TARGET_CPU=X86_64 TLALOC" > code_$etape.log 2>&1
  [ -f ADA__LIB/TLALOC.x86exe ] || { echo "CODE $etape ECHOUE"; tail -3 code_$etape.log; exit 1; }
  cp ADA__LIB/ADA__LIB.CAT CAT_$etape 2>/dev/null
  mv ADA__LIB/TLALOC.x86exe T_$etape.exe; cp T_$etape.exe T2.exe; chmod +x T2.exe; python3 -I $R/outils/patch_memsz.py T2.exe 4294967296
done
ls -l T_a.exe T_b.exe $REF | awk '{print $5, $9}'
cmp T_a.exe $REF && echo "T_a = T2t"
cmp T_b.exe $REF && echo "MEMES SOURCES, DEUX COMPILATEURS : OK (T_b = T2t)"
```

## `essai_bibliotheque.sh`

```bash
#!/bin/bash
# essai_bibliotheque.sh : scenarios de recompilation (lots 110 et 111 ; C= campagne preparee). Sortie a comparer entre T1 et T2.
R=/home/claude; C=${C:-$R/camp_111a}; W=/tmp/sc_$(basename $C); rm -rf $W; cp -r $C/base_tlaloc $W
cd $C/tlaloc_bin; ulimit -s 1048576; E=./$(cat EXE)
K(){ $E <<< "COMPILE /PROJECT=$W/ $1" 2>&1 | grep "col \|raised" | sed 's/^ *//'; }
B(){ $E <<< "BIND /PROJECT=$W/ ${1:-M}" 2>&1 | grep "^BIND" ; }
X(){ u=${1:-M}; rm -f $W/ADA__LIB/$u.x86exe; $E <<< "CODE /PROJECT=$W/ $u" > /dev/null 2>&1; [ -f $W/ADA__LIB/$u.x86exe ] || { echo "PAS D'EXECUTABLE"; return; }
     python3 -I $R/outils/patch_memsz.py $W/ADA__LIB/$u.x86exe; chmod +x $W/ADA__LIB/$u.x86exe; (cd $W; ./ADA__LIB/$u.x86exe | grep "^====\|^\*\*\*\*\|^ \* \|^ - "); }
L(){ $E <<< "LIST /PROJECT=$W/" | sed -n '/^P\.DCL/,$p' | sed 's/  */ /g'; }
printf 'package P is\n  X : INTEGER := 1;\n  procedure INC;\nend P;\n' > $W/p.ads
printf 'package body P is\n  procedure INC is\n  begin\n    X := X + 1;\n  end INC;\nend P;\n' > $W/p.adb
printf 'with P;\nprocedure Q is\n  procedure S is separate;\nbegin\n  P.INC;\n  S;\nend Q;\n' > $W/q.ada
printf 'with P;\nseparate (Q)\nprocedure S is\nbegin\n  P.X := P.X + 10;\nend S;\n' > $W/q-s.ada
printf 'with REPORT, P, Q; use REPORT;\nprocedure M is\nbegin\n  TEST ("M", "ESSAI DE BIBLIOTHEQUE");\n  Q;\n  if P.X /= 12 then FAILED ("X FAUX"); end if;\n  RESULT;\nend M;\n' > $W/m.ada
echo "== 1. tout compile";                      for f in p.ads p.adb q.ada q-s.ada m.ada; do K $f; done; L; B; X
echo "== 2. p.ads recompilee a l'identique : rien d'autre a recompiler"; K p.ads; L; B; X
echo "== 3. p.ads modifiee";                    sed -i 's/X : INTEGER := 1;/X : INTEGER := 1;\n  Y : INTEGER := 0;/' $W/p.ads; K p.ads; L; B
echo "== 4. sous-unite puis principal, parent obsolete"; K q-s.ada; K m.ada
echo "== 5. sans le corps de P, exige";         for f in q.ada q-s.ada m.ada; do K $f; done; B
echo "== 6. corps recompile";                   K p.adb; L; B; X
echo "== 7. q.ada modifie : sa sous-unite est obsolete"; sed -i 's/  P.INC;/  P.INC;\n  null;/' $W/q.ada; K q.ada; K m.ada; B
echo "== 8. sous-unite recompilee";             K q-s.ada; B; X
echo "== 9. REMOVE q";                           $E <<< "REMOVE /PROJECT=$W/ q"; ls $W/ADA__LIB | grep "^Q"; B
echo "== 10. corps facultatif obsolete : ecarte (LRM 10.3)"
printf 'package D0 is\n  F : BOOLEAN := TRUE;\nend D0;\n' > $W/d0.ada
printf 'package D1 is\n  J : INTEGER := 2;\nend D1;\nwith D0;\npackage body D1 is\nbegin\n  if D0.F then\n    J := 3;\n  end if;\nend D1;\n' > $W/d1.ada
printf 'with REPORT, D1; use REPORT;\nprocedure MD is\nbegin\n  TEST ("MD", "CORPS FACULTATIF");\n  COMMENT ("J =" & INTEGER'"'"'IMAGE (D1.J));\n  RESULT;\nend MD;\n' > $W/md.ada
for f in d0.ada d1.ada md.ada; do K $f; done; B MD; X MD
printf 'package D0 is\n  I : INTEGER := 4;\n  F : BOOLEAN := TRUE;\nend D0;\n' > $W/d0.ada; K d0.ada; $E <<< "LIST /PROJECT=$W/ d1" | sed -n '2,$p' | sed 's/  */ /g'; B MD; X MD
echo "== 11. deux corps qui se nomment l'un l'autre"
printf 'package A1 is\n  function F return INTEGER;\nend A1;\npackage A2 is\n  function G return INTEGER;\nend A2;\n' > $W/a.ada
printf 'with A2;\npackage body A1 is\n  function F return INTEGER is\n  begin\n    return 1;\n  end F;\nend A1;\nwith A1;\npackage body A2 is\n  function G return INTEGER is\n  begin\n    return A1.F + 1;\n  end G;\nend A2;\n' > $W/ab.ada
printf 'with REPORT, A1, A2; use REPORT;\nprocedure MA is\nbegin\n  TEST ("MA", "CORPS MUTUELS");\n  if A2.G /= 2 then FAILED ("G FAUX"); end if;\n  RESULT;\nend MA;\n' > $W/ma.ada
for f in a.ada ab.ada ma.ada; do K $f; done; B MA; grep "^include 'A" $W/ADA__LIB/MA.X86_64LFAS | tr '\n' ' '; echo; X MA
```

## `essai_parentes.sh`

```bash
#!/bin/bash
# essai_parentes.sh : bibliotheques parentes sur trois niveaux (lot 112 ; C= campagne preparee). Sortie a comparer entre T1 et T2.
R=/home/claude; C=${C:-$R/camp_112a}; W=/tmp/pl_$(basename $C); rm -rf $W; mkdir -p $W/rt $W/outils/ADA__LIB $W/app/ADA__LIB
cp -r $C/base_tlaloc/. $W/rt/
cd $C/tlaloc_bin; ulimit -s 1048576; E=./$(cat EXE)
K(){ $E <<< "COMPILE /PROJECT=$W/$1/ $2" 2>&1 | grep "col \|raised" | sed 's/^ *//'; }
B(){ $E <<< "BIND /PROJECT=$W/$1/ $2" 2>&1 | grep "^BIND" ; }
X(){ rm -f $W/$1/ADA__LIB/$2.x86exe; $E <<< "CODE /PROJECT=$W/$1/ $2" > $W/code.log 2>&1; [ -f $W/$1/ADA__LIB/$2.x86exe ] || { echo "PAS D'EXECUTABLE"; grep -v "^$" $W/code.log | tail -2; return; }
     python3 -I $R/outils/patch_memsz.py $W/$1/ADA__LIB/$2.x86exe; chmod +x $W/$1/ADA__LIB/$2.x86exe; (cd $W/$1; ./ADA__LIB/$2.x86exe | grep "^====\|^\*\*\*\*"); }
L(){ $E <<< "LIST /PROJECT=$W/$1/ $2" | sed "s|$W|.|g" | sed 's/  */ /g'; }
printf 'package U is\n  function DOUBLE (X : INTEGER) return INTEGER;\n  generic\n    type T is private;\n  procedure ECHANGER (A, B : in out T);\nend U;\n' > $W/outils/u.ads
printf 'with REPORT;\npackage body U is\n  function MOITIE (Y : INTEGER) return INTEGER is separate;\n  function DOUBLE (X : INTEGER) return INTEGER is\n  begin\n    return MOITIE (4 * REPORT.IDENT_INT (X));\n  end DOUBLE;\n  procedure ECHANGER (A, B : in out T) is\n    C : constant T := A;\n  begin\n    A := B;\n    B := C;\n  end ECHANGER;\nend U;\n' > $W/outils/u.adb
printf 'separate (U)\nfunction MOITIE (Y : INTEGER) return INTEGER is\nbegin\n  return Y / 2;\nend MOITIE;\n' > $W/outils/u-m.ada
printf 'with REPORT, U; use REPORT;\nprocedure M is\n  procedure ECH is new U.ECHANGER (INTEGER);\n  A : INTEGER := 1;\n  B : INTEGER := 2;\nbegin\n  TEST ("M", "BIBLIOTHEQUES PARENTES");\n  ECH (A, B);\n  if U.DOUBLE (A) /= 4 or B /= 1 then FAILED ("FAUX"); end if;\n  RESULT;\nend M;\n' > $W/app/m.ada
echo "== 1. declarer les parentes";        $E <<< "PARENT /PROJECT=$W/outils/ ../rt" | sed "s|$W|.|g"; $E <<< "PARENT /PROJECT=$W/app/ $W/outils" | sed "s|$W|.|g"; $E <<< "PARENT /PROJECT=$W/app/ ../nulle_part" | sed "s|$W|.|g"
echo "== 2. compiler outils puis app";     for f in u.ads u.adb u-m.ada; do K outils $f; done; K app m.ada; L app; L app "/ALL u"; ls $W/app/ADA__LIB | tr '\n' ' '; echo
echo "== 3. lier et executer";             B app M; grep "^include" $W/app/ADA__LIB/M.X86_64LFAS | sed "s|$W|.|g" | tr '\n' ' '; echo; X app M
echo "== 4. masquage refuse";              cp $W/outils/u.ads $W/app/u.ads; K app u.ads | sed "s|$W|.|g"; printf 'package REPORT is\nend REPORT;\n' > $W/app/r.ada; K app r.ada | sed "s|$W|.|g"
echo "== 5. parente recompilee a l'identique"; K outils u.ads; L app M; B app M; X app M
echo "== 6. parente modifiee";             sed -i 's/function DOUBLE (X : INTEGER) return INTEGER;/function DOUBLE (X : INTEGER) return INTEGER;\n  N : INTEGER := 0;/' $W/outils/u.ads; K outils u.ads; L app M; B app M
echo "== 7. tout recompile";               for f in u.adb u-m.ada; do K outils $f; done; K app m.ada; B app M; X app M
echo "== 8. retirer la parente";           $E <<< "PARENT /PROJECT=$W/app/ /REMOVE $W/outils" | sed "s|$W|.|g"; L app M; B app M
```

## `essai_session.sh`

```bash
#!/bin/bash
# essai_session.sh (C= campagne preparee) : la boucle d'ordres (lot 113). Sortie a comparer entre T1 et T2.
R=/home/claude; C=${C:-$R/camp_113a}; W=/tmp/ses_$(basename $C); rm -rf $W; mkdir -p $W/p1 $W/p2/ADA__LIB; cp -r $C/base_tlaloc/. $W/p1/
cd $C/tlaloc_bin; ulimit -s 1048576; E=./$(cat EXE)
printf 'with TEXT_IO;\nprocedure GOOD is\nbegin\n  TEXT_IO.PUT_LINE ("GOOD");\nend GOOD;\n' > $W/p1/good.ada
printf 'procedure BAD is\nbegin\n  X := 1;\nend BAD;\n' > $W/p1/bad.ada
printf 'with TEXT_IO;\nprocedure DEUX is\nbegin\n  TEXT_IO.PUT_LINE ("DEUX");\nend DEUX;\n' > $W/p2/deux.ada
F(){ sed "s|$W|.|g" | grep -v "^ *[a-z]* *[0-9]* / [0-9]*\|^$\|^CARTO\|^Assembling" | sed 's/Ok *[0-9]* msec/Ok/; s/  */ /g'; }
X(){ python3 -I $R/outils/patch_memsz.py $1; chmod +x $1; $1; }
echo "== 1. une session : erreurs puis ordres justes"
$E <<EOF2 2>&1 | F
PROJECT $W/p1
-- un commentaire, puis une ligne vide

COMPILE bad.ada
COMPILE absent.ada
FOO
COMPILE /STOP_PHASE=SYNTAX good.ada
LIST GOOD
COMPILE good.ada
BIND GOOD
CODE GOOD
LIST GOOD
BIND ABSENT
EOF2
X $W/p1/ADA__LIB/GOOD.x86exe
echo "== 2. deux projets, parente, /PROJECT sur un ordre, EXIT"
$E <<EOF2 2>&1 | F
PROJECT $W/p2
PARENT ../p1
COMPILE deux.ada
BIND DEUX
CODE DEUX
LIST /PROJECT=$W/p1 GOOD
LIST
EXIT
LIST /ALL
EOF2
X $W/p2/ADA__LIB/DEUX.x86exe
echo "== 3. invite"
printf "PROJECT $W/p2\nPROMPT\nLIST DEUX\nPROMPT /OFF\nLIST DEUX\n" | $E 2>&1 | F
echo "== 4. un ordre, comme avant ; entree vide"
$E <<< "LIST /PROJECT=$W/p2 DEUX" | F; $E < /dev/null; echo "rc=$?"
```

## `essai_make.sh`

```bash
#!/bin/bash
# essai_make.sh : LOAD et MAKE (lot 114 ; C= campagne preparee). Sortie a comparer entre T1 et T2.
R=/home/claude; C=${C:-$R/camp_114a}; W=/tmp/mk_$(basename $C); rm -rf $W; mkdir -p $W/rt $W/app/ADA__LIB
cp -r $C/base_tlaloc/. $W/rt/
cd $C/tlaloc_bin; ulimit -s 1048576; E=./$(cat EXE)
F(){ sed "s|$W|.|g" | grep -v "^ *[a-z]* *[0-9]* / [0-9]*\|^$\|^CARTO\|^Assembling\|^TLALOC/Ada" | sed 's/Ok *[0-9]* msec/Ok/; s/  */ /g'; }
S(){ (echo "PROJECT $W/app"; cat) | $E 2>&1 | F; }
X(){ python3 -I $R/outils/patch_memsz.py $W/app/ADA__LIB/$1.x86exe; chmod +x $W/app/ADA__LIB/$1.x86exe; (cd $W/app; ./ADA__LIB/$1.x86exe | grep "^====\|^\*\*\*\*\|^ *[-!] "); }
cd $W/app
printf 'generic\n  type T is private;\npackage PILE is\n  procedure POUSSER (X : T);\n  function SOMMET return T;\n  function HAUTEUR return INTEGER;\n  procedure VIDER;\nend PILE;\n' > pile.ads
printf 'package body PILE is\n  TAB : array (1 .. 10) of T;\n  N : INTEGER := 0;\n  procedure POUSSER (X : T) is\n  begin\n    N := N + 1;\n    TAB (N) := X;\n  end POUSSER;\n  function SOMMET return T is\n  begin\n    return TAB (N);\n  end SOMMET;\n  function HAUTEUR return INTEGER is\n  begin\n    return N;\n  end HAUTEUR;\n  procedure VIDER is separate;\nend PILE;\n' > pile.adb
printf 'separate (PILE)\nprocedure VIDER is\nbegin\n  N := 0;\nend VIDER;\n' > pile-vider.ada
printf 'package OUTILS is\n  function DOUBLE (X : INTEGER) return INTEGER;\nend OUTILS;\nwith REPORT;\npackage body OUTILS is\n  function DOUBLE (X : INTEGER) return INTEGER is\n  begin\n    return 2 * REPORT.IDENT_INT (X);\n  end DOUBLE;\nend OUTILS;\n' > outils.ada
printf 'with REPORT, OUTILS, PILE; use REPORT;\nprocedure M is\n  package P is new PILE (INTEGER);\nbegin\n  TEST ("M", "LOAD ET MAKE");\n  P.POUSSER (OUTILS.DOUBLE (21));\n  if P.SOMMET /= 42 then FAILED ("SOMMET"); end if;\n  P.VIDER;\n  COMMENT ("HAUTEUR APRES VIDER :" & INTEGER'"'"'IMAGE (P.HAUTEUR));\n  RESULT;\nend M;\n' > m.ada
cd $C/tlaloc_bin
echo "== 1. sources charges dans le desordre, MAKE"
S <<< "PARENT ../rt
LOAD m.ada
LOAD pile-vider.ada
LOAD outils.ada
LOAD pile.adb
LOAD pile.ads
LIST /SOURCE
MAKE /LIST M
MAKE M"; X M
echo "== 2. rien a faire"
S <<< "MAKE M" ; X M
echo "== 3. commentaire dans une specification : elle seule"
echo "-- un commentaire" >> $W/app/pile.ads; S <<< "MAKE M"; X M
echo "== 4. specification changee (fichier a deux unites) : elle et qui la nomme"
sed -i '0,/^end OUTILS;$/s//  ZERO : constant INTEGER := 0;\nend OUTILS;/' $W/app/outils.ada; S <<< "MAKE M"; X M
echo "== 5. sous-unite d'un generique changee : l'instanciation suit"
sed -i 's/N := 0;/N := 7;/' $W/app/pile-vider.ada; S <<< "MAKE M"; X M
echo "== 6. erreur de syntaxe, erreur de semantique, correction"
sed -i 's/N := 7;/N := 7/' $W/app/pile-vider.ada; S <<< "MAKE M"
sed -i 's/N := 7/N := INCONNU;/' $W/app/pile-vider.ada; S <<< "MAKE M"
sed -i 's/N := INCONNU;/N := 3;/' $W/app/pile-vider.ada; S <<< "MAKE M"; X M
echo "== 7. unite absente, source en double, cycle, principal inconnu"
printf 'with ABSENTE;\nprocedure M2 is\nbegin\n  null;\nend M2;\n' > $W/app/m2.ada; cp $W/app/outils.ada $W/app/outils2.ada
printf 'with B;\npackage A is\nend A;\n' > $W/app/a.ads; printf 'with A;\npackage B is\nend B;\n' > $W/app/b.ads
S <<< "LOAD m2.ada
MAKE M2
LOAD outils2.ada
MAKE M
LOAD /REMOVE outils2.ada
LOAD outils.ada
LOAD /REMOVE inconnu.ada
LOAD a.ads
LOAD b.ads
MAKE A
MAKE RIEN
MAKE /LIST M"
echo "== 8. un source compile a la main est connu de MAKE ; REMOVE puis MAKE"
printf 'with OUTILS, TEXT_IO;\nprocedure M3 is\nbegin\n  TEXT_IO.PUT_LINE (" - M3" & INTEGER'"'"'IMAGE (OUTILS.DOUBLE (4)));\nend M3;\n' > $W/app/m3.ada
S <<< "COMPILE m3.ada
REMOVE OUTILS
MAKE /LIST M3
MAKE M3"; X M3
echo "== 9. corps de sous-programme nomme par WITH, principal en minuscules, unite deplacee dans un autre source"
printf 'procedure AIDE is\nbegin\n  null;\nend AIDE;\n' > $W/app/aide.ada
printf 'with AIDE, TEXT_IO;\nprocedure M5 is\nbegin\n  AIDE;\n  TEXT_IO.PUT_LINE (" - M5");\nend M5;\n' > $W/app/m5.ada
cp $W/app/aide.ada $W/app/aide2.ada
S <<< "LOAD m5.ada
LOAD aide.ada
MAKE m5
LOAD aide2.ada
LIST /SOURCE
MAKE /NOCODE m5"; X M5
echo "== 10. unite obsolete dans une parente"
mkdir -p $W/lib/ADA__LIB; printf 'package R is\n  N : INTEGER := 1;\nend R;\n' > $W/lib/r.ads; printf 'with R;\npackage Q is\n  M : INTEGER := R.N;\nend Q;\n' > $W/lib/q.ads
printf 'with Q, TEXT_IO;\nprocedure M6 is\nbegin\n  TEXT_IO.PUT_LINE (" - M6" & INTEGER'"'"'IMAGE (Q.M));\nend M6;\n' > $W/app/m6.ada
(echo "PROJECT $W/lib"; echo "PARENT ../rt"; echo "LOAD q.ads"; echo "LOAD r.ads"; echo "MAKE") | $E 2>&1 | F
S <<< "PARENT ../lib
LOAD m6.ada
MAKE M6"; X M6
sed -i 's/:= 1;/:= 2;/' $W/lib/r.ads; $E <<< "COMPILE /PROJECT=$W/lib r.ads" 2>&1 | F
sed -i 's/M6"/M6 bis"/' $W/app/m6.ada
S <<< "MAKE M6"
(echo "PROJECT $W/lib"; echo "MAKE /LIST"; echo "MAKE") | $E 2>&1 | F
S <<< "MAKE M6"; X M6
```

