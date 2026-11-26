# Scripts de travail (session Claude)

Petits scripts utilisés pour les lots de l'expanseur. Disposition supposée :

| Chemin | Contenu |
|---|---|
| `$R/tlaloc` | clone du dépôt |
| `$R/outils` | ces scripts |
| `$R/campagne/T1m.exe` | T1 construit par gnat |
| `$R/camp_mod` | campagne T1m (`tlaloc_bin/T1m.exe`, `base_tlaloc`) |
| `$R/camp_t2` | campagne T2 (`tlaloc_bin/T2.x86exe`, `base_tlaloc`) |
| `/tmp/autoroot` | copie `bin/`, `src/` pour l'autocompilation (`bin/T1.exe` = T1m) |

Dans les sessions, `R=/home/claude`. Le script de campagne est dans `claude/outils/campagne_acvc.py`, à copier dans `$R/tlaloc/acvc_campagne/` (ce dossier est ignoré par git). Si gnat manque : `sudo apt-get install -y gnat-13 gprbuild`.

Depuis le 23 novembre au soir, `campagne_acvc.py prepare` écrit le nom de l'exécutable de la campagne dans `tlaloc_bin/EXE` (et `t1_bin/EXE`), et `lance` n'utilise que celui-là. Auparavant, `lance` prenait le premier exécutable trouvé dans le répertoire : un exécutable de diagnostic déposé là faussait silencieusement la campagne. Ne déposer aucun autre exécutable dans une campagne en cours ; pour gdb, travailler dans une copie.

Les sources du dépôt mélangent des fichiers CRLF (sem_phase) et LF, en Latin-1 : toute édition scriptée doit les préserver (Python : `open(p, encoding='latin-1', newline='')`).

## rebuild_t1m.sh — reconstruit T1m et rafraîchit la campagne T1m

```bash
#!/bin/bash
R=${R:-/home/claude}
mkdir -p $R/tlaloc/build && cd $R/tlaloc/build || exit 1
ADA="-aI../src/ada_comp -aI../src/cli -aI../src/communs -aI../src/par_phase -aI../src/sem_phase -aI../src/expander -aI../src/target_code -aI../src/pretty -I../bin/idl_tools"
gnatmake -q $ADA -D ./ -o $R/campagne/T1m.exe -gnat83 -g -O1 -aO./ ../src/ada_comp/tlaloc.adb -bargs -E 2>&1 | grep -v "^x86_64" | head -20
for d in tlaloc_bin t1_bin; do [ -d $R/camp_mod/$d ] && cp $R/campagne/T1m.exe $R/camp_mod/$d/T1m.exe; done
```

## Autocompilation rapide (sans fasmg)

`comp_TLALOC T1` fait aussi l'assemblage fasmg (2 à 6 min). Pour un T2 seul, ou pour instrumenter une unité, TARGET_CODE suffit (quelques secondes) :

```bash
cd /tmp/autoroot/bin; ulimit -s 1048576
./T1.exe <<< "COMPILE ../src/sem_phase/idl-sem_phase-univ_ops.adb"     # unite modifiee (ou ./comp_TLALOC T1 la premiere fois)
./T1.exe <<< "CODE /TARGET_CPU=X86_64 TLALOC"                           # -> ADA__LIB/TLALOC.x86exe (= T2)
```

## temoin.sh — compile, lie, code et exécute un témoin

`T1=` choisit l'exécutable, `C=` la campagne (bibliothèque de base compatible avec cet exécutable). L'unité doit porter le nom du fichier.

```bash
#!/bin/bash
# temoin.sh fichier.ada [UNITE] [nb_lignes]
R=${R:-/home/claude}
f=$1; u=${2:-$(basename ${f%.*} | tr a-z A-Z)}; C=${C:-$R/camp_mod}; W=/tmp/tem_$u
rm -rf $W; cp -r $C/base_tlaloc $W; cp $f $W/
cd $C/tlaloc_bin; ulimit -s 1048576
${T1:-./T1m.exe} <<< "COMPILE /PROJECT=$W/ $(basename $f)" 2>&1 | grep -v "^ada83 compiling.*Ok" | head -${3:-15}
${T1:-./T1m.exe} <<< "BIND /PROJECT=$W/ $u" > /tmp/tem_bind.txt 2>&1 || cat /tmp/tem_bind.txt
${T1:-./T1m.exe} <<< "CODE /PROJECT=$W/ $u" > /tmp/tem_code.txt 2>&1 || tail -3 /tmp/tem_code.txt
x=$W/ADA__LIB/$u.x86exe; [ -f $x ] || { echo "PAS D'EXECUTABLE"; tail -3 /tmp/tem_code.txt; exit 1; }
python3 -I $R/outils/patch_memsz.py $x; chmod +x $x; (cd $W && timeout 10 $x; echo "rc=$?")
```

## pile_m.sh — test ACVC qui plante : message, site, pile symbolisée (T1m)

```bash
#!/bin/bash
# pile_m.sh test [n]
R=${R:-/home/claude}
t=$1; C=$R/camp_mod; W=/tmp/wm_$t; rm -rf $W; cp -r $C/base_tlaloc $W
fs=$(cd $R/tlaloc/acvc83_11/ctests && ls */$t*.ada */$t*.dep 2>/dev/null | sort)
for f in $fs; do cp $R/tlaloc/acvc83_11/ctests/$f $W/; done
cd $C/tlaloc_bin; ulimit -s 1048576
for f in $fs; do ./T1m.exe <<< "COMPILE /PROJECT=$W/ $(basename $f)" > /tmp/om_$t.txt 2>&1; grep -q "raised\|TROU\|col [0-9]" /tmp/om_$t.txt && break; done
grep -E "TROU|raised|col [0-9]|^!!" /tmp/om_$t.txt | head -3
L=$(grep -o "Load address: 0x[0-9a-f]*" /tmp/om_$t.txt | cut -d' ' -f3); [ -z "$L" ] && exit 0
A=$(grep -A1 "traceback" /tmp/om_$t.txt | tail -1)
for x in $A; do [ $((x)) -gt $((L)) ] && printf "0x%x " $((x-L)); done | xargs addr2line -f -i -e T1m.exe 2>/dev/null | paste - - | sed -n 1,${2:-8}p | awk '{print "   ", $1, $2}' | sed 's|.*src/||'
```

## pile_t2.sh et pile_t2.py — pile d'une levée dans T2 (exécutable sans symboles)

Pour un défaut qui ne se produit qu'avec T2 (TLALOC compilé par lui-même) :
- `CODE /MAP` (lot 8) fait écrire par TARGET_CODE la valeur, la classe et le chemin de chaque symbole, dont les labels de procédure ;
- gdb s'arrête sur `STANDARD.exc_raise_`, où passent tous les `raise` et tous les trampolines de contrôle ;
- les données vivent sur la pile montante (`rbp`), la pile matérielle (`rsp`) ne porte que des adresses de retour : ses mots qui tombent dans le code, traduits par le label le plus proche, donnent l'appelant de la routine qui lève, puis ses appelants.

La sortie liste toutes les levées, puis détaille la dernière qui ne soit pas une simple propagation au niveau principal. Une première levée dans `SEQ_IO.OPEN` est normale (fichier absent rattrapé). La carte doit être celle du **même** exécutable : le script le vérifie.

```bash
#!/bin/bash
# pile_t2.sh fichier.ada [T2.x86exe] -- chaine d'appels d'une levee dans un T2 (sans symboles), par gdb.
# Construit la carte du MEME executable (T1m : CODE /MAP sur l'autoracine qui l'a produit), puis lance
# pile_t2.py. Prerequis : AUTO=/tmp/autoroot (bin/T1.exe = T1m, ADA__LIB a jour), gdb.
R=${R:-/home/claude}; AUTO=${AUTO:-/tmp/autoroot}; C=${C:-$R/camp_t2n}
f=$(readlink -f $1); X=${2:-$AUTO/bin/T2t.exe}
(cd $AUTO/bin && ulimit -s 1048576 && cp ADA__LIB/TLALOC.x86exe /tmp/pile_t2_sauve 2>/dev/null; ./T1.exe <<< "CODE /TARGET_CPU=X86_64 /MAP TLALOC" > /tmp/carte_T2.txt 2>&1; \
 cmp -s ADA__LIB/TLALOC.x86exe $X || echo "ATTENTION : la carte ne correspond pas a $X"; cp /tmp/pile_t2_sauve ADA__LIB/TLALOC.x86exe 2>/dev/null)
W=/tmp/pile_t2_w; rm -rf $W; cp -r $C/base_tlaloc $W; cp $f $W/
cp $X $C/tlaloc_bin/T2_pile.x86exe; chmod +x $C/tlaloc_bin/T2_pile.x86exe; python3 -I $R/outils/patch_memsz.py $C/tlaloc_bin/T2_pile.x86exe 4294967296
echo "COMPILE /PROJECT=$W/ $(basename $f)" > /tmp/pile_t2_cmd.txt
cd $C/tlaloc_bin; ulimit -s 1048576
CARTE=/tmp/carte_T2.txt CMD=/tmp/pile_t2_cmd.txt gdb -q -batch -x $R/outils/pile_t2.py --args ./T2_pile.x86exe 2>&1 | sed -n '/^=== /,$p'
```

```python
# pile_t2.py -- chaine d'appels d'un T2 (TLALOC compile par lui-meme) a chaque levee d'exception.
# Usage : gdb -q -batch -x pile_t2.py --args <exe> ; variables d'environnement :
#   CARTE=<sortie de "CODE /MAP" du meme executable>   CMD=<fichier de commande sur stdin>   (liste toutes les levees, detaille la derniere hors propagation au niveau principal)
# Principe : les donnees vivent sur la pile montante (rbp) ; la pile materielle (rsp) ne porte que des
# adresses de retour. A l'entree de STANDARD.exc_raise_ (atteint par BRA depuis tout raise et tout
# trampoline de check), les mots de rsp qui tombent dans le code, traduits par le label CODE_LABEL le plus
# proche, donnent l'appelant de la routine qui leve, puis ses appelants.
import gdb, bisect, os
labs = []
for l in open( os.environ[ 'CARTE' ] ):
    f = l.split()
    if len( f ) == 3 and f[ 1 ] == 'CODE_LABEL':  labs.append( ( int( f[ 0 ] ), f[ 2 ] ) )
labs.sort(); adrs = [ a for a, _ in labs ]
def nom( a ):
    i = bisect.bisect_right( adrs, a ) - 1
    return labs[ i ][ 1 ] if i >= 0 else '?'
lo, hi = adrs[ 0 ], adrs[ -1 ] + 4096
evts = []
class Levee( gdb.Breakpoint ):
    def stop( self ):
        rsp = int( gdb.parse_and_eval( "$rsp" ) )
        mem = gdb.selected_inferior().read_memory( rsp, 8 * 800 ).tobytes()
        ras = [ int.from_bytes( mem[ i:i + 8 ], 'little' ) for i in range( 0, len( mem ), 8 ) ]
        evts.append( [ nom( a ) for a in ras if lo <= a < hi ][ :20 ] )
        return False
Levee( "*%d" % [ a for a, n in labs if n == 'STANDARD.exc_raise_' ][ 0 ] )
gdb.execute( "run < " + os.environ[ 'CMD' ] )
print( "=== %d levees ; premier cadre de chacune :" % len( evts ) )
for k, ch in enumerate( evts ):  print( "  %3d  %s" % ( k + 1, ch[ 0 ] if ch else '?' ) )
orig = [ ch for ch in evts if ch and not ch[ 0 ].startswith( "STANDARD.TLALOC_L1." ) ]
if orig:
    print( "=== derniere levee hors propagation finale : appelant de la routine qui leve, puis ses appelants" )
    for n in orig[ -1 ]:  print( "     ", n )
```

## compile_seul.sh — partie COMPILE de l'autocompilation, sans assemblage

Pour comparer unité par unité les FINC produits par deux compilateurs (par exemple T1 et le `T2.exe` assemblé par fasmg, quand le point fixe échoue). Usage : `bash compile_seul.sh <autoracine>/bin`, avec `bin/T1.exe` présent. Pour compiler avec T2, remplacer `T1 COMPILE` par `T2 COMPILE` dans le script. Le wrapper `./T2` lance `./T2.exe`.

```bash
#!/bin/bash
# compile_seul.sh : la partie COMPILE de comp_PREDEFS + comp_TLALOC, avec T1 (pas d'assemblage)
cd $1; ulimit -s 1048576; rm -f ./diana.bin; rm -f ./ADA__LIB/*.DCL ./ADA__LIB/*.BDY ./ADA__LIB/*.SUB ./ADA__LIB/*.FINC
AdaC="T1 COMPILE "
grep -h '^\./\$AdaC' comp_PREDEFS comp_TLALOC | while read l; do eval "$l" > /dev/null 2>&1; done
```

## compare_cartes.py — taille de chaque procédure dans le binaire fasmg et dans le binaire TARGET_CODE

Entrées :
- la carte fasmg, c'est-à-dire la sortie standard de `./fasmg -p20 TLALOC.X86_64LFAS T2f.exe` (les `hexa_show` passent par `display`, affiché à la fin d'un assemblage réussi ; **ne pas** utiliser `-v`, qui épuise la mémoire) ;
- la carte TARGET_CODE (`CODE /MAP`).

Le début d'une procédure côté TARGET_CODE est le plus petit label de son espace de noms. L'appariement se fait par nom court, dans l'ordre des adresses. Pour comparer ensuite le code d'une procédure : `objdump -D -b binary -m i386:x86-64 -M intel --start-address=<adr-0x400000> --stop-address=…` sur chaque binaire, puis `diff` après avoir neutralisé les cibles de saut.

```python
# compare_cartes.py carte_fasmg carte_target_code : taille de chaque procedure dans les deux binaires
import re,sys,collections
fa=[]
for l in open(sys.argv[1],errors='replace'):
    m=re.match(r'^([A-Za-z][A-Za-z0-9_]*_L\d+) 0x([0-9A-F]+)',l)
    if m: fa.append((int(m.group(2),16),m.group(1)))
fa.sort()
deb={}
for l in open(sys.argv[2],errors='replace'):
    f=l.split()
    if len(f)==3 and f[1]=='CODE_LABEL':
        m=re.match(r'^(.*\.([A-Za-z][A-Za-z0-9_]*_L\d+))\.[^.]+$',f[2])
        if m:
            k=m.group(1); a=int(f[0])
            if k not in deb or a<deb[k]: deb[k]=a
tc=sorted((a,k) for k,a in deb.items())
# appariement sequentiel par nom court
res=[]; j=0
for a,n in fa:
    while j<len(tc) and tc[j][1].split('.')[-1]!=n: j+=1
    if j==len(tc): break
    res.append((n,tc[j][1],a,tc[j][0])); j+=1
print("procedures fasmg",len(fa),"target_code",len(tc),"appariees",len(res))
lig=[]
for i in range(len(res)-1):
    n,chemin,af,at=res[i]
    tf=res[i+1][2]-af; tt=res[i+1][3]-at
    lig.append((tf-tt,tf,tt,chemin))
tot_f=sum(x[1] for x in lig); tot_t=sum(x[2] for x in lig)
print("total fasmg %d  target_code %d  ecart %d (%.1f %%)"%(tot_f,tot_t,tot_f-tot_t,100.0*(tot_f-tot_t)/tot_t))
neg=[x for x in lig if x[0]<0]
print("procedures ou fasmg est PLUS PETIT :",len(neg))
for x in sorted(neg)[:8]: print("   %7d  fasmg %7d  tc %7d  %s"%x)
print("plus gros ecarts :")
for x in sorted(lig,reverse=True)[:15]: print("   %7d  fasmg %7d  tc %7d  ratio %.2f  %s"%(x[0],x[1],x[2],x[1]/max(x[2],1),x[3]))
r=sorted(x[1]/max(x[2],1) for x in lig if x[2]>200)
print("ratio fasmg/tc (procedures > 200 o) : min %.2f mediane %.2f max %.2f"%(r[0],r[len(r)//2],r[-1]))
```

## compare.py — gagnés / perdus entre deux resultats.tsv

```python
import sys
from collections import Counter
def lire(p):
    d={}
    for l in open(p):
        c=l.rstrip('\n').split('\t')
        if c[0]=='test' or len(c)<4: continue
        d[c[0]]=(c[3],c[4] if len(c)>4 else '')
    return d
ref=lire(sys.argv[1]); new=lire(sys.argv[2])
print("ref",Counter(v[0] for v in ref.values())['PASSED'],"new",Counter(v[0] for v in new.values())['PASSED'])
g=sorted(t for t in new if new[t][0]=='PASSED' and ref.get(t,('?',))[0]!='PASSED')
p=sorted(t for t in ref if ref[t][0]=='PASSED' and new.get(t,('?',))[0]!='PASSED')
print("gagnes",len(g),' '.join(g)); print("perdus",len(p))
for t in p: print("  ",t,new.get(t)[0],new.get(t)[1][:150])
print("TROU",Counter(v[0] for v in ref.values())['TROU'],"->",Counter(v[0] for v in new.values())['TROU'])
```

## patch_memsz.py — ramène la co-pile ELF à une taille acceptable

```python
#!/usr/bin/env python3
import struct,sys
f=sys.argv[1]; reserve=int(sys.argv[2]) if len(sys.argv)>2 else 1<<30
with open(f,'r+b') as h:
    b=bytearray(h.read(120))
    phoff=struct.unpack_from('<Q',b,32)[0]
    filesz=struct.unpack_from('<Q',b,phoff+32)[0]
    struct.pack_into('<Q',b,phoff+40,filesz+reserve)
    h.seek(0); h.write(b[:120])
```

## diff_vers_blocs.py — document ancre / bloc à remplacer / bloc à insérer

Usage : `diff -U6 ancien nouveau > x.patch` (chemins `a/…`, `b/…`, exécuté depuis le répertoire qui contient `a` et `b` ; au moins 6 lignes de contexte pour des ancres uniques), puis `python3 diff_vers_blocs.py x.patch "Titre" sortie.md`. Les titres (sous-programme englobant, cherché dans l'ancien fichier) sont approximatifs : les relire.

```python
#!/usr/bin/env python3
import re,sys,os
src,titre,out=sys.argv[1:4]
L=open(src,errors='replace').read().split('\n')
res=[f"# {titre}","","Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.",
     "Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).",""]
anc_file=None; anc_lines=[]
def englobant(n):
    for k in range(min(n,len(anc_lines))-1,-1,-1):
        m=re.match(r'^\s*(procedure|function)\s+([A-Z_0-9.]+)',anc_lines[k],re.I)
        if m and not anc_lines[k].rstrip().endswith(';'): return m.group(2)
    return "?"
def bloc(t,lines):
    res.append(f"**{t}**\n"); res.append("```ada"); res.extend(lines if lines else ["(rien)"]); res.append("```\n")
i=0
while i<len(L):
    l=L[i]
    if l.startswith('--- '):
        anc_file=l[4:].split('\t')[0].strip(); anc_lines=open(anc_file,errors='replace').read().split('\n'); i+=1; continue
    if l.startswith('+++ '):
        f=os.path.basename(l[4:].split('\t')[0].strip()); res.append(f"\n## `{f}`\n"); i+=1; continue
    m=re.match(r'^@@ -(\d+)',l)
    if m:
        old0=int(m.group(1)); i+=1; h=[]
        while i<len(L) and not L[i].startswith(('@@','--- ','+++ ')): h.append(L[i]); i+=1
        while h and h[-1]=='': h.pop()
        k=0; pre=[]
        while k<len(h) and h[k].startswith(' '): pre.append(h[k][1:]); k+=1
        mid=h[k:]; j=len(mid)
        while j>0 and mid[j-1].startswith(' '): j-=1
        mid=mid[:j]
        moins=[x[1:] for x in mid if x[:1] in ('-',' ')]; plus=[x[1:] for x in mid if x[:1] in ('+',' ')]
        res.append(f"### {englobant(old0+len(pre))}\n")
        bloc("Ancre",pre)
        if moins: bloc("Bloc à remplacer",moins)
        bloc("Bloc à insérer"+(" à la place" if moins else " après l'ancre"),plus)
        continue
    i+=1
open(out,'w').write('\n'.join(res)+'\n')
```

## marquer.py — bissection d'un test ACVC par marqueurs COMMENT

Insère `COMMENT ("Pk")` après chaque instruction de niveau 5 du corps principal, et renomme l'unité : le dernier marqueur affiché localise l'instruction fautive.

```python
import sys,re
src,dst,nom=sys.argv[1:4]
L=open(src).read().split('\n'); out=[]; k=0; corps=False
old=re.search(r'PROCEDURE\s+(\w+)',open(src).read()).group(1)
for l in L:
    out.append(l)
    st=l.strip()
    if st.startswith('TEST ('): corps=True; continue
    if corps and l.startswith('     ') and not l.startswith('      ') and st.endswith(';') and not st.startswith(('RESULT','END ')):
        k+=1; out.append(f'     COMMENT ("P{k}");')
open(dst,'w').write('\n'.join(out).replace(old,nom))
```

## Réduction d'un test qui ne plante qu'avec T2

Critère (`t.sh`) : T1m compile proprement (« ..... Ok », sans `col`, `raised` ni `TROU`) **et** T2 lève. Puis suppression de blocs de lignes tant que le critère tient (`red.py`, ddmin simple). Sans la condition sur T1m, la réduction dérive vers des programmes illégaux.
