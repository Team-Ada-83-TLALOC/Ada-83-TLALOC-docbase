# Scripts de session — compléments du 29 novembre (lots 53 à 55)

Suite de `claude/outils/scripts_session.md`. Ces versions remplacent celles de ce document quand elles portent le même nom.

## temoin.sh

```bash
#!/bin/bash
# temoin.sh fichier.ada [UNITE] [nb_lignes]
R=${R:-/home/claude}
f=$(readlink -f $1); u=${2:-$(basename ${f%.*} | tr a-z A-Z)}; C=${C:-$R/camp_mod}; W=/tmp/tem_$u
rm -rf $W; cp -r $C/base_tlaloc $W; cp $f $W/
cd $C/tlaloc_bin; ulimit -s 1048576
EXE=${T1:-./$(cat EXE)}
$EXE <<< "COMPILE /PROJECT=$W/ $(basename $f)" 2>&1 | grep -v "^ada83 compiling.*Ok" | head -${3:-15}
$EXE <<< "BIND /PROJECT=$W/ $u" > /tmp/tem_bind.txt 2>&1 || cat /tmp/tem_bind.txt
$EXE <<< "CODE /PROJECT=$W/ $u" > /tmp/tem_code.txt 2>&1 || tail -3 /tmp/tem_code.txt
x=$W/ADA__LIB/$u.x86exe; [ -f $x ] || { echo "PAS D'EXECUTABLE"; tail -3 /tmp/tem_code.txt; exit 1; }
python3 -I $R/outils/patch_memsz.py $x; chmod +x $x; (cd $W && timeout 10 $x; echo "rc=$?")
```

## pile_m.sh

```bash
#!/bin/bash
# pile_m.sh test [n]
R=${R:-/home/claude}
t=$1; C=${C:-$R/camp_mod}; W=/tmp/wm_$t; rm -rf $W; cp -r $C/base_tlaloc $W
fs=$(cd $R/tlaloc/acvc83_11/ctests && ls */$t*.ada */$t*.dep 2>/dev/null | sort)
for f in $fs; do cp $R/tlaloc/acvc83_11/ctests/$f $W/; done
cd $C/tlaloc_bin; ulimit -s 1048576; EXE=${T1:-T1m.exe}
for f in $fs; do ./$EXE <<< "COMPILE /PROJECT=$W/ $(basename $f)" > /tmp/om_$t.txt 2>&1; grep -q "raised\|TROU\|col [0-9]" /tmp/om_$t.txt && break; done
grep -E "TROU|raised|col [0-9]|^!!" /tmp/om_$t.txt | head -3
L=$(grep -o "Load address: 0x[0-9a-f]*" /tmp/om_$t.txt | cut -d' ' -f3); [ -z "$L" ] && exit 0
A=$(grep -A1 "traceback" /tmp/om_$t.txt | tail -1)
for x in $A; do [ $((x)) -gt $((L)) ] && printf "0x%x " $((x-L)); done | xargs addr2line -f -i -e $EXE 2>/dev/null | paste - - | sed -n 1,${2:-8}p | awk '{print "   ", $1, $2}' | sed 's|.*src/||'
```

## compile_seul.sh

```bash
#!/bin/bash
# compile_seul.sh <bin> : la partie COMPILE de comp_PREDEFS + comp_TLALOC (AdaC="T2 COMPILE " pour T2) ; journal compile.log
cd $1; ulimit -s 1048576; rm -f ./diana.bin; rm -f ./ADA__LIB/*.DCL ./ADA__LIB/*.BDY ./ADA__LIB/*.SUB ./ADA__LIB/*.FINC
AdaC=${AdaC:-"T1 COMPILE "}; : > compile.log
grep -h '^\./\$AdaC' comp_PREDEFS comp_TLALOC | while read l; do eval "$l" >> compile.log 2>&1; done
grep -E "col [0-9]|raised|TROU|NON RATTRAPEE" compile.log | head -5
```

## build_essai.sh

```bash
#!/bin/bash
# build_essai.sh : construit $R/campagne/T1x.exe (essai) sans toucher aux campagnes en cours
R=${R:-/home/claude}
mkdir -p $R/tlaloc/build_x && cd $R/tlaloc/build_x || exit 1
ADA="-aI../src/ada_comp -aI../src/cli -aI../src/communs -aI../src/par_phase -aI../src/sem_phase -aI../src/expander -aI../src/target_code -aI../src/pretty -I../bin/idl_tools"
gnatmake -q $ADA -D ./ -o $R/campagne/T1x.exe -gnat83 -g -O1 -aO./ ../src/ada_comp/tlaloc.adb -bargs -E 2>&1 | grep -v "^x86_64" | head -20
```

## autocomp.sh

```bash
#!/bin/bash
# autocomp.sh <T1.exe> [racine] : T1 -> T2t (TARGET_CODE), T2t -> T3 ; point fixe cmp T2t T3
R=/home/claude; T1=$(readlink -f $1); A=${2:-/tmp/autoroot}
rm -rf $A; mkdir -p $A; cp -r $R/tlaloc/bin $R/tlaloc/src $A/
cp $T1 $A/bin/T1.exe; cd $A/bin; ulimit -s 1048576
cp $R/tlaloc/bin/ADA__LIB/ADA__LIB.CTL ADA__LIB/
bash $R/outils/compile_seul.sh $A/bin
cp $R/tlaloc/bin/ADA__LIB/TLALOC.X86_64LFAS ADA__LIB/; rm -f ADA__LIB/TLALOC.x86exe
./T1.exe <<< "CODE /TARGET_CPU=X86_64 TLALOC" > code_T1.log 2>&1
[ -f ADA__LIB/TLALOC.x86exe ] || { echo "CODE T1 ECHOUE"; tail -3 code_T1.log; exit 1; }
mv ADA__LIB/TLALOC.x86exe T2t.exe; cp T2t.exe T2.exe; chmod +x T2.exe; python3 -I $R/outils/patch_memsz.py T2.exe 4294967296
mkdir -p T1lib; cp ADA__LIB/*.FINC T1lib/
cp $R/tlaloc/bin/ADA__LIB/ADA__LIB.CTL ADA__LIB/
AdaC="T2 COMPILE " bash $R/outils/compile_seul.sh $A/bin
cp $R/tlaloc/bin/ADA__LIB/TLALOC.X86_64LFAS ADA__LIB/; rm -f ADA__LIB/TLALOC.x86exe
./T2.exe <<< "CODE /TARGET_CPU=X86_64 TLALOC" > code_T2.log 2>&1
[ -f ADA__LIB/TLALOC.x86exe ] || { echo "CODE T2 ECHOUE"; tail -3 code_T2.log; exit 1; }
cp ADA__LIB/TLALOC.x86exe T3.exe
ls -l T2t.exe T3.exe | awk '{print $5, $9}'
cmp T2t.exe T3.exe && echo "POINT FIXE OK"
```

## faire_lot.sh

```bash
#!/bin/bash
# faire_lot.sh N "Titre" : patch (git, relatif a HEAD) + document ancre/blocs dans /home/claude/livraison
N=$1; T=$2; R=/home/claude; O=$R/livraison; mkdir -p $O; W=/tmp/lot$N; rm -rf $W; mkdir -p $W/a $W/b
cd $R/tlaloc; F=$(git diff --name-only)
for f in $F; do mkdir -p $W/a/$(dirname $f) $W/b/$(dirname $f); git show HEAD:$f > $W/a/$f; cp $f $W/b/$f; done
git diff > $O/lot$N.patch
cd $W && diff -U6 -r a b > x.patch; python3 $R/outils/diff_vers_blocs.py x.patch "$T" $O/lot${N}_blocs.md
wc -l $O/lot$N.patch $O/lot${N}_blocs.md
```

## titres.py

```python
#!/usr/bin/env python3
# titres.py fichier.md "n:titre" ... : remplace les titres ### aux lignes n
import sys
p=sys.argv[1]; L=open(p).read().split('\n')
for a in sys.argv[2:]:
    n,t=a.split(':',1); n=int(n)
    assert L[n-1].startswith('### '),(n,L[n-1]); L[n-1]='### '+t
open(p,'w').write('\n'.join(L))
```

## tous_temoins.sh

```bash
#!/bin/bash
# tous_temoins.sh : passe les temoins (T1= et C= comme temoin.sh ; EXTRA="..." pour en ajouter)
cd /home/claude/temoins
for t in acc1 acc3 acct1 acct2 acct3 dflt1 discr1 discr2 discr3 discr4 discr5 discr6 discr7 discr8 discr9 elab1 elab2 morc1 sub1 reel1 reel2 vsub1 cdif1 priv1 privpar1 der1 der4 neq1 neq2 prmin1 hom1 hom2 hom3 hom4 gen1 aggfrm1 strsub1 accsub1 allarr1 derfst2 copie1 copie2 eqtrou1 derenum1 expo1 long1 arrfi1 fltatt1 fltatt2 convnc1 convc1 eqvar1 defvar1 defvar2 defarr1 tabdyn1 tabdyn2 tabdyn3 concat1 bornes1 recdyn1 recdyn2 recdyn3 recdyn4 sub2 elabd1 agg2d1 fonc2d1 agg2d2 tmpfic1 term1 numio1 aggoth1 recoth1 retc1 fxstat1 entex1 fxmd1 cmpbool1 smallp1 ovf1 smallsub1 ovfi1 eqder1 compat1 tabvar1 privsc1 aggchk1 aggnom1 aggself1 cstr1 strfrm1 aggtt1 d6fin1 tabrec1 recdyn2d1 $EXTRA; do
  r=$(/home/claude/outils/temoin.sh $t.ada 2>&1 | grep -E "^==== |^\*\*\*\* |PAS D'EXEC|raised|^!! TROU" | head -1)
  case "$r" in "==== "*PASSED*) echo -n "$t ok  ";; *) echo; echo "$t : $r";; esac
done; echo
```


## compare_finc.py (lots 56, 57)

Deux campagnes lancées avec `--garder`, l'une avec l'ancien compilateur, l'autre avec le nouveau (même liste de tests) ; compare tous les `.FINC` des répertoires de travail et des bases.

```python
#!/usr/bin/env python3
# compare_finc.py campA campB : compare les .FINC (hors base) de chaque test garde (--garder)
import os,sys,filecmp
A,B=sys.argv[1],sys.argv[2]
base=set(os.listdir(os.path.join(A,'base_tlaloc','ADA__LIB')))
ta=os.path.join(A,'travail'); tb=os.path.join(B,'travail')
n=diff=manq=0; ex=[]
for t in sorted(os.listdir(ta)):
    la=os.path.join(ta,t,'ADA__LIB'); lb=os.path.join(tb,t,'ADA__LIB')
    if not os.path.isdir(la): continue
    for f in os.listdir(la):
        if not f.endswith('.FINC'): continue
        n+=1
        pb=os.path.join(lb,f)
        if not os.path.exists(pb): manq+=1; ex.append((t,f,'absent')); continue
        if not filecmp.cmp(os.path.join(la,f),pb,shallow=False): diff+=1; ex.append((t,f,'different'))
# bases
bd=[f for f in base if f.endswith('.FINC') and not filecmp.cmp(os.path.join(A,'base_tlaloc','ADA__LIB',f),os.path.join(B,'base_tlaloc','ADA__LIB',f),shallow=False)]
print("FINC compares",n,"differents",diff,"absents",manq,"; base : differents",len(bd))
for e in ex[:15]: print("  ",*e)
```

## verifier_decoupage.py (lot 56)

```python
#!/usr/bin/env python3
# verifier_decoupage.py ANCIEN NOUVEAU_REPERTOIRE
#   ANCIEN : expander-expressions.adb du lot 55 (avant le decoupage)
#   NOUVEAU_REPERTOIRE : src/expander apres le lot 56
# Verifie que chaque corps de premier niveau de l'ancien fichier se retrouve TEL QUEL,
# d'un seul tenant, dans un des nouveaux fichiers expander-expressions*.adb, aux seules
# qualifications pres (AGREGATS., APPELS., ...), qui sont listees.  Verifie aussi que
# rien d'autre n'a disparu : les lignes de l'ancien fichier hors corps sont la tete
# (etat des agregats, constante des fixes, declarations, souches), traitee a part.
import re, sys, os, glob
ancien = open( sys.argv[ 1 ], encoding = 'latin-1' ).read().split( '\n' )
rep = sys.argv[ 2 ]
PKG = r'(?:AGREGATS|APPELS|ALLOCATEURS|COMPOSITES|CONVERSIONS|FIXES|CONTROLES)\.'
def norm( l ):  return re.sub( PKG, '', l.rstrip( '\r' ) )
nouveaux = {}
for f in sorted( glob.glob( os.path.join( rep, 'expander-expressions*.adb' ) ) ):
  nouveaux[ os.path.basename( f ) ] = open( f, encoding = 'latin-1' ).read().split( '\n' )
idx = {}
for f, lignes in nouveaux.items():
  for i, l in enumerate( lignes ):  idx.setdefault( norm( l ), [] ).append( ( f, i ) )
# corps de premier niveau : "  procedure|function NOM" au debut d'une ligne de l'ancien fichier
# jusqu'a "  end<tab>NOM;" ; les sous-programmes imbriques sont inclus dans leur englobant.
tete = []
i = 0; corps = []
while i < len( ancien ):
  m = re.match( r'^(\t  |  )(procedure|function)\s+(\w+)', ancien[ i ] )
  if m and 'separate' in ' '.join( ancien[ i : i + 2 ] ):  i += 1; continue	# souches
  if m and i > 60:
    nom = m.group( 3 ); j = i
    while not re.match( r'^\s*end\s+' + nom + r'\s*;', ancien[ j ] ):  j += 1
    corps.append( ( nom, i, j ) ); i = j + 1; continue
  i += 1
ok = 0; ko = []
qualif = set()
for nom, a, b in corps:
  bloc = [ norm( l ) for l in ancien[ a : b + 1 ] ]
  trouve = None
  for ( f, k ) in idx.get( bloc[ 0 ], [] ):
    L = nouveaux[ f ]
    if k + len( bloc ) <= len( L ) and all( norm( L[ k + t ] ) == bloc[ t ] for t in range( len( bloc ) ) ):
      trouve = f
      for t in range( len( bloc ) ):
        if L[ k + t ].rstrip( '\r' ) != ancien[ a + t ].rstrip( '\r' ):
          for q in re.findall( PKG + r'\w+', L[ k + t ] ):  qualif.add( ( nom, q ) )
      break
  if trouve:  ok += 1
  else:  ko.append( nom )
print( "corps de premier niveau : %d retrouves tels quels sur %d" % ( ok, len( corps ) ) )
for n in ko:  print( "   NON RETROUVE :", n )
print( "qualifications ajoutees :" )
for n, q in sorted( qualif ):  print( "   dans %-30s %s" % ( n, q ) )

# Controle exhaustif : chaque ligne de l'ancien fichier, apres la tete (lignes 1 a 66 :
# declarations et souches, reecrites a la main) et sauf "end EXPRESSIONS;", doit se
# retrouver dans les nouveaux fichiers, au moins autant de fois.
from collections import Counter
fin = max( i for i, l in enumerate( ancien ) if re.match( r'^end\s+EXPRESSIONS\s*;', l ) )
vieux = Counter( norm( l ) for l in ancien[ 66 : fin ] if l.strip() )
neuf = Counter( norm( l ) for L in nouveaux.values() for l in L if l.strip() )
manque = [ ( l, n - neuf[ l ] ) for l, n in vieux.items() if neuf[ l ] < n ]
print( "lignes non blanches de l'ancien corps (hors tete) : %d ; manquantes : %d" % ( sum( vieux.values() ), sum( n for _, n in manque ) ) )
for l, n in manque[ :20 ]:  print( "   MANQUE x%d : %s" % ( n, l[ :100 ] ) )
```
