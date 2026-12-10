# Scripts de la documentation utilisateur — quickstart

*9 décembre 2026. Génération de « TLALOC Quickstart Linux.pdf » : `capture.sh` rejoue toutes les sessions du guide sur le compilateur et range les sorties dans `cap/` ; `build.py` met en page (`quickstart.html`) à partir de ces sorties, rien de ce qui figure dans un bloc terminal n'est tapé à la main ; `render.sh` imprime le PDF avec Chrome et fabrique des planches de contrôle. À recréer dans `/home/claude/doc`.*

**Préparation.** Clone du dépôt copié dans `/home/ada/Ada-83-TLALOC-compiler` (`bin`, `src`), l'utilisateur du guide s'appelant `ada`. Sources des exemples : `hello.ada`, `stacks.ads`, `stacks.adb`, `stacks-clear.ada`, `rpn.ada` (ils sont imprimés dans le guide ; `capture.sh` les prend dans `/home/claude/qs` et `/tmp/rpn.ok`, à adapter). Polices : `npm i @fontsource-variable/archivo @fontsource-variable/source-serif-4 @fontsource/ibm-plex-mono` dans `/home/claude/doc`. Dans une machine de moins de 16 Go : `TLALOC.x86exe` passé par `patch_memsz.py` (4 Gio), et `run()` de `capture.sh` exécute une copie retouchée de chaque programme produit.

**Après une correction de TARGET_CODE (`FAS_EXT`, cibles ARM64 et RISCV64)** : ajouter une session de compilation croisée à `capture.sh` et une étape au guide.

## `capture.sh`

```bash
#!/bin/bash
# Plays every session of the quickstart for real and records the outputs in cap/.
ulimit -s 1048576
B=/home/ada/Ada-83-TLALOC-compiler/bin; CAP=/home/claude/doc/cap; Q=/home/claude/qs
rm -rf /home/ada/hello /home/ada/rpn /home/ada/stacklib /home/ada/calc $CAP/*
run(){ cp $1 /tmp/x.exe; python3 -I /home/claude/outils/patch_memsz.py /tmp/x.exe; /tmp/x.exe; }   # sandbox has 8 GB: private copy with a smaller reservation
ses(){ (echo PROMPT; cat $CAP/$1.in) | (cd $B && ./TLALOC.x86exe) > $CAP/$1.out 2>&1; }
cd $B; ./TLALOC HELP > $CAP/help.out 2>&1; ./TLALOC HELP MAKE > $CAP/helpmake.out 2>&1
# 1 hello
mkdir -p /home/ada/hello/ADA__LIB; cp $Q/hello/hello.ada /home/ada/hello/
printf 'PROJECT /home/ada/hello\nPARENT /home/ada/Ada-83-TLALOC-compiler/bin\nLOAD hello.ada\nMAKE HELLO\nLIST\nEXIT\n' > $CAP/s1.in; ses s1
(cd /home/ada/hello; run ADA__LIB/HELLO.x86exe > $CAP/s1.run 2>&1; ls ADA__LIB > $CAP/s1.ls)
# 2 rpn
mkdir -p /home/ada/rpn/ADA__LIB; cp $Q/lib/stacks.adb $Q/lib/stacks-clear.ada /tmp/rpn.ok /home/ada/rpn/; mv /home/ada/rpn/rpn.ok /home/ada/rpn/rpn.ada
cp $Q/lib/stacks.ads /home/ada/rpn/; sed -i 's/:= 32;/:= 16;/; /IS_EMPTY/d; /a comment/d' /home/ada/rpn/stacks.ads
sed -i '/function IS_EMPTY/,/end IS_EMPTY;/d' /home/ada/rpn/stacks.adb; cat -s /home/ada/rpn/stacks.adb > /tmp/s.adb; cp /tmp/s.adb /home/ada/rpn/stacks.adb
printf 'PROJECT /home/ada/rpn\nPARENT /home/ada/Ada-83-TLALOC-compiler/bin\nLOAD rpn.ada\nLOAD stacks-clear.ada\nLOAD stacks.adb\nLOAD stacks.ads\nMAKE /LIST RPN\nMAKE RPN\nLIST\nEXIT\n' > $CAP/s2.in; ses s2
(cd /home/ada/rpn; run ADA__LIB/RPN.x86exe > $CAP/s2.run 2>&1; mkdir -p $CAP/src; cp *.ad? $CAP/src/)
# 3 change the spec, forget the body
sed -i 's/   procedure CLEAR;/   procedure CLEAR;\n   function  IS_EMPTY return BOOLEAN;/' /home/ada/rpn/stacks.ads
printf 'PROJECT /home/ada/rpn\nMAKE RPN\nLIST\nEXIT\n' > $CAP/s3.in; ses s3
sed -i 's/   procedure CLEAR is separate;/   function IS_EMPTY return BOOLEAN is\n   begin\n      return TOP = 0;\n   end IS_EMPTY;\n\n   procedure CLEAR is separate;/' /home/ada/rpn/stacks.adb
printf 'PROJECT /home/ada/rpn\nMAKE RPN\nMAKE RPN\nLIST /DEPEND RPN\nEXIT\n' > $CAP/s3b.in; ses s3b
(cd /home/ada/rpn; run ADA__LIB/RPN.x86exe > $CAP/s3b.run 2>&1)
# 4 one order, order file
(cd $B; ./TLALOC LIST /PROJECT=/home/ada/rpn /SOURCE > $CAP/s4a.out 2>&1)
printf -- '-- build_rpn.txt : rebuild RPN\nPROJECT /home/ada/rpn\nMAKE RPN\n' > /home/ada/rpn/build_rpn.txt
(cd $B; ./TLALOC.x86exe < /home/ada/rpn/build_rpn.txt > $CAP/s4b.out 2>&1)
# 5 shared library
mkdir -p /home/ada/stacklib/ADA__LIB /home/ada/calc/ADA__LIB; cp /home/ada/rpn/stacks* /home/ada/stacklib/; cp /home/ada/rpn/rpn.ada /home/ada/calc/
printf 'PROJECT /home/ada/stacklib\nPARENT /home/ada/Ada-83-TLALOC-compiler/bin\nLOAD stacks.ads\nLOAD stacks.adb\nLOAD stacks-clear.ada\nMAKE\nPROJECT /home/ada/calc\nPARENT ../stacklib\nLOAD rpn.ada\nMAKE RPN\nLIST\nLIST /ALL STACKS\nEXIT\n' > $CAP/s5.in; ses s5
(cd /home/ada/calc; run ADA__LIB/RPN.x86exe > $CAP/s5.run 2>&1; cp /home/ada/stacklib/stacks.ads .)
(cd $B; ./TLALOC COMPILE /PROJECT=/home/ada/calc stacks.ads > $CAP/s5mask.out 2>&1); rm /home/ada/calc/stacks.ads
# 6 by hand
(cd $B; for o in "COMPILE /PROJECT=/home/ada/hello hello.ada" "BIND /PROJECT=/home/ada/hello HELLO" "CODE /PROJECT=/home/ada/hello HELLO"; do echo "@@ $o"; ./TLALOC $o; done > $CAP/s6.out 2>&1)
(cd /home/ada/hello; run ADA__LIB/HELLO.x86exe > $CAP/s6.run 2>&1)
# 7 REMOVE and errors
printf 'PROJECT /home/ada/rpn\nREMOVE STACKS\nLIST\nMAKE /NOCODE RPN\nEXIT\n' > $CAP/s7.in; ses s7
# 8 failures a newcomer meets
mkdir -p /tmp/nolib; (cd $B; ./TLALOC LIST /PROJECT=/tmp/nolib > $CAP/e_nolib.out 2>&1); (cd /home/ada/hello; $B/TLALOC.x86exe <<< "LOAD hello.ada" > $CAP/e_cwd.out 2>&1)
# 9 other processors
printf 'PROJECT /home/ada/hello\nMAKE /TARGET_CPU=ARM64 HELLO\nMAKE /TARGET_CPU=RISCV64 HELLO\nEXIT\n' > $CAP/s9.in; ses s9
(cd /home/ada/hello; file ADA__LIB/HELLO.arm64exe ADA__LIB/HELLO.riscv64exe > $CAP/s9.file 2>&1)

```

## `build.py`

```python
#!/usr/bin/env python3
# Builds quickstart.html from the recorded sessions in cap/ (see capture.sh). Nothing shown in a terminal block is typed by hand.
import html, re, pathlib
D = pathlib.Path('/home/claude/doc'); CAP = D / 'cap'
esc = html.escape
def rd(n): return (CAP / n).read_text().rstrip('\n')

def no_carto(t):
    out = []
    for l in t.split('\n'):
        if l.startswith('CARTO') or re.match(r'^  (elements|texte|symboles|pool|octets)', l): continue
        out.append(l)
    return '\n'.join(out)

def term(body, cls=''): return '<pre class="term %s">%s</pre>' % (cls, body.rstrip('\n'))
def sh(cmd): return '<span class="p">$ </span><b>%s</b>\n' % esc(cmd)
def out(t): return (esc(t) + '\n') if t else ''

def session(name, carto=False, start=True, a=0, b=None):
    orders = (CAP / (name + '.in')).read_text().split('\n')[:-1][a:b]
    chunks = (CAP / (name + '.out')).read_text().split('TLALOC> ')[1:][a:b]
    s = ''
    if start: s += sh('./TLALOC.x86exe') + '<b>PROMPT</b>\n'
    for o, c in zip(orders, chunks):
        c = c.rstrip('\n')
        if not carto: c = no_carto(c)
        s += '<span class="p">TLALOC&gt; </span><b>%s</b>\n' % esc(o) + out(c)
    return s

def src(fname, text): return '<div class="src"><div class="fn">%s</div><pre>%s</pre></div>' % (fname, esc(text.rstrip('\n')))
def srcf(fname): return src(fname, (CAP / 'src' / fname).read_text())

n = [0]
def step(title):
    n[0] += 1
    return '<h2><span class="eye"><span>%d</span></span>%s</h2>' % (n[0], title)

MASK = '''<svg class="mask" viewBox="0 0 400 400" xmlns="http://www.w3.org/2000/svg" aria-label="TLALOC mask">
<g fill="VAR_B">
 <rect x="62" y="58" width="276" height="20"/>
 <path d="M62 58v-18h20v-18h36v18h20v18z M162 58v-18h20v-18h36v18h20v18z M262 58v-18h20v-18h36v18h20v18z"/>
 <rect x="18" y="118" width="34" height="96"/><rect x="348" y="118" width="34" height="96"/>
</g>
<g fill="none" stroke="VAR_B" stroke-width="20"><circle cx="132" cy="166" r="56"/><circle cx="268" cy="166" r="56"/></g>
<g fill="none" stroke="VAR_J" stroke-width="10"><circle cx="132" cy="166" r="27"/><circle cx="268" cy="166" r="27"/></g>
<g fill="VAR_M"><circle cx="132" cy="166" r="9"/><circle cx="268" cy="166" r="9"/></g>
<g fill="VAR_J"><rect x="189" y="104" width="22" height="34" rx="4"/><rect x="189" y="146" width="22" height="34" rx="4"/><rect x="189" y="188" width="22" height="34" rx="4"/>
 <rect x="26" y="226" width="18" height="34" rx="9"/><rect x="356" y="226" width="18" height="34" rx="9"/></g>
<path d="M96 246a22 22 0 1 0 22 22h164a22 22 0 1 0 22-22" fill="none" stroke="VAR_B" stroke-width="20" stroke-linecap="butt"/>
<g fill="VAR_W"><path d="M128 284h26l-4 62q-14-22-22-62z"/><path d="M168 284h24l-6 44q-12-16-18-44z"/><path d="M208 284h24q-6 28-18 44z"/><path d="M246 284h26q-8 40-22 62z"/></g>
</svg>'''
def mask(b, j, m, w): return MASK.replace('VAR_B', b).replace('VAR_J', j).replace('VAR_M', m).replace('VAR_W', w)

CSS = '''
@font-face{font-family:Archivo;src:url(node_modules/@fontsource-variable/archivo/files/archivo-latin-wdth-normal.woff2);font-weight:100 900;font-stretch:62% 125%}
@font-face{font-family:Serif4;src:url(node_modules/@fontsource-variable/source-serif-4/files/source-serif-4-latin-wght-normal.woff2);font-weight:200 900}
@font-face{font-family:Serif4;font-style:italic;src:url(node_modules/@fontsource-variable/source-serif-4/files/source-serif-4-latin-wght-italic.woff2);font-weight:200 900}
@font-face{font-family:Plex;src:url(node_modules/@fontsource/ibm-plex-mono/files/ibm-plex-mono-latin-400-normal.woff2);font-weight:400}
@font-face{font-family:Plex;src:url(node_modules/@fontsource/ibm-plex-mono/files/ibm-plex-mono-latin-600-normal.woff2);font-weight:600}
:root{--water:#0C3B4E;--maya:#1C86A8;--sky:#3DB4D8;--jade:#2A8C68;--jadel:#6FD3AC;--maize:#E9B833;--ink:#13222B;--mist:#EDF5F7;--rule:#C5DCE3}
@page{size:A4;margin:19mm 19mm 21mm 19mm;
  @bottom-left{content:"Quickstart with TLALOC under Linux";font:500 7.5pt Archivo;font-stretch:112%;color:#5A7480}
  @bottom-right{content:counter(page);font:800 9pt Archivo;font-stretch:125%;color:#1C86A8}}
@page cover{margin:0;@bottom-left{content:none}@bottom-right{content:none}}
*{box-sizing:border-box}
html{font:10.2pt/1.5 Serif4,serif;color:var(--ink)}
body{margin:0}
p{margin:0 0 2.6mm;orphans:3;widows:3}
code,pre{font-family:Plex,monospace}
code{font-size:.88em;background:var(--mist);padding:.05em .3em;border-radius:2px;white-space:nowrap}
b code{font-weight:600}
h1,h2,h3{font-family:Archivo;font-stretch:125%;margin:0;break-after:avoid}
h2{font-weight:800;font-size:17pt;line-height:1.15;display:flex;align-items:center;gap:4.5mm;margin:9mm 0 4mm;color:var(--water)}
h2.plain{margin-top:0;padding-top:1mm}
h3{font-weight:700;font-size:10.5pt;font-stretch:112%;margin:5mm 0 1.6mm;color:var(--water)}
.eye{flex:none;width:15mm;height:15mm;border-radius:50%;border:1.9mm solid var(--maya);display:grid;place-items:center}
.eye span{width:8.4mm;height:8.4mm;border-radius:50%;border:.75mm solid var(--jade);display:grid;place-items:center;font-size:11pt;font-weight:800;color:var(--water)}
pre{margin:0;font-size:7.9pt;line-height:1.42;white-space:pre-wrap;overflow-wrap:anywhere}
.term{background:var(--water);color:#B9D6E0;padding:3.2mm 4mm;margin:2.4mm 0 3.6mm;border-radius:1.2mm;break-inside:avoid}
.term.long{break-inside:auto}
.term b{color:#fff;font-weight:600}.term .p{color:var(--jadel)}
.src{margin:2.4mm 0 3.6mm;break-inside:avoid;border-left:1.1mm solid var(--jade);background:var(--mist)}
.src .fn{font:700 7.6pt Archivo;font-stretch:112%;color:var(--jade);padding:1.6mm 3.5mm 0}
.src pre{padding:1mm 3.5mm 2.6mm;color:var(--ink)}
.two{display:grid;grid-template-columns:1fr 1fr;gap:0 5mm;align-items:start}
.note{border-left:1.1mm solid var(--maize);padding:.4mm 0 .4mm 4mm;margin:3mm 0 4mm;break-inside:avoid}
.note p:last-child{margin-bottom:0}
.note b.t{font-family:Archivo;font-stretch:112%;font-weight:700;color:var(--water)}
table{break-inside:avoid;border-collapse:collapse;width:100%;margin:2.4mm 0 4mm;font-size:9.2pt;line-height:1.38}
th{font:700 8pt Archivo;font-stretch:112%;text-align:left;color:var(--maya);border-bottom:.5mm solid var(--maya);padding:1mm 3mm 1mm 0}
td{vertical-align:top;border-bottom:.2mm solid var(--rule);padding:1.3mm 3mm 1.3mm 0}
tr{break-inside:avoid}
td:first-child{white-space:nowrap}
td.w{white-space:normal}
ul{margin:0 0 2.6mm;padding-left:5mm}li{margin-bottom:1mm}
.fret{height:3.2mm;margin:0 0 6mm;background:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='24' height='12'%3E%3Cpath fill='%231C86A8' d='M0 12V8h4V4h4V0h8v4h-4v4h-4v4z'/%3E%3Cpath fill='%232A8C68' d='M18 12V6h4v6z'/%3E%3C/svg%3E") repeat-x left center/auto 100%}
.pb{break-before:page}
/* cover */
.cover{page:cover;width:210mm;height:297mm;background:var(--water);color:#fff;position:relative;overflow:hidden;break-after:page}
.rain{position:absolute;inset:0 0 139mm 0;background:
  repeating-linear-gradient(180deg,transparent 0 9mm,var(--water) 9mm 14mm),
  repeating-linear-gradient(90deg,rgba(61,180,216,.34) 0 .35mm,transparent .35mm 10.5mm)}
.cover .mask{position:absolute;left:24mm;top:27mm;width:118mm;height:118mm}
.cover .band{position:absolute;left:0;right:0;top:158mm;height:6mm;background:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='24' height='12'%3E%3Cpath fill='%233DB4D8' d='M0 12V8h4V4h4V0h8v4h-4v4h-4v4z'/%3E%3Cpath fill='%236FD3AC' d='M18 12V6h4v6z'/%3E%3C/svg%3E") repeat-x left center/auto 100%}
.cover .txt{position:absolute;left:24mm;right:22mm;top:176mm;background:var(--water)}
.cover h1{font-weight:800;font-size:35pt;line-height:1.04;letter-spacing:-.01em}
.cover .sub{font:500 13.5pt/1.4 Archivo;font-stretch:112%;color:var(--jadel);margin-top:7mm;max-width:130mm}
.cover .meta{position:absolute;left:24mm;right:22mm;bottom:20mm;font:400 8.6pt/1.5 Archivo;font-stretch:108%;color:#A9CBD6;background:var(--water)}
.cover .word{position:absolute;right:22mm;top:30mm;writing-mode:vertical-rl;font:800 30pt Archivo;font-stretch:125%;letter-spacing:.22em;color:var(--sky);background:var(--water);padding:3mm 0}
'''

P = []
A = P.append
A('<section class="cover"><div class="rain"></div>' + mask('#3DB4D8', '#6FD3AC', '#E9B833', '#F3FAFC') +
  '<div class="word">TLALOC</div><div class="band"></div>'
  '<div class="txt"><h1>Quickstart with TLALOC under Linux</h1>'
  '<div class="sub">Create a project, fill its library, build an Ada 83 program and run it.</div></div>'
  '<div class="meta">TLALOC, the Lonesome Ada Loving Ol\'timer Compiler: an Ada 83 compiler written in Ada 83.<br>'
  'Every session in this guide was played on the compiler of 9 December 2026 (commit 9e194ac) and is printed as recorded.</div></section>')

A('<div class="fret"></div><h2 class="plain">Before you start</h2>')
A('<p>TLALOC compiles Ada 83, the language of the 1983 standard (ANSI/MIL-STD-1815A). It is written in Ada 83 and compiles itself. '
  'This guide takes you from nothing to a running program built from several units. Allow about twenty minutes.</p>')
A('<h3>What you need</h3><ul><li>A PC with 64-bit x86 Linux, and <code>git</code>.</li>'
  '<li>A text editor.</li><li>Nothing else. The repository contains TLALOC already compiled by itself, and TLALOC writes the executable file itself: no other compiler, assembler or linker is used.</li></ul>')
A('<h3>How to read the examples</h3>')
A('<p>A line that starts with <code>$</code> is typed in the Linux shell. A line that starts with <code>TLALOC&gt;</code> is an order typed to the compiler. '
  'What you type is in bright letters; the rest is the answer. In this guide the user is called <code>ada</code>, so the home directory is <code>/home/ada</code>: put your own in its place.</p>')
A('<div class="note"><p><b class="t">Some messages are in French.</b> TLALOC was born in France and its messages are being moved to English. '
  'You will meet <i>a jour</i> (up to date), <i>Bibliotheque</i> (library) and a few others. The table on the last page translates them all.</p></div>')
A('<h3>Three words</h3>')
A('<table><tr><td><b>Unit</b></td><td class="w">A piece of Ada that is compiled on its own: a package specification, a package body, a subprogram, a subunit.</td></tr>'
  '<tr><td><b>Library</b></td><td class="w">Where TLALOC keeps the compiled units: a directory named <code>ADA__LIB</code> (two underscores).</td></tr>'
  '<tr><td><b>Project</b></td><td class="w">A directory of yours that contains your sources and one <code>ADA__LIB</code>.</td></tr></table>')

A(step('Get TLALOC'))
A(term(sh('cd ~') + sh('git clone https://github.com/Team-Ada-83-TLALOC/Ada-83-TLALOC-compiler.git') + sh('cd Ada-83-TLALOC-compiler/bin') + sh('./TLALOC HELP MAKE') + out(rd('helpmake.out'))))
A('<p>If you see this text, TLALOC works. The <code>bin</code> directory holds three things you will use:</p>')
A('<table><tr><td><code>TLALOC.x86exe</code></td><td class="w">The compiler.</td></tr>'
  '<tr><td><code>TLALOC</code></td><td class="w">A two-line script that passes one order to the compiler.</td></tr>'
  '<tr><td><code>ADA__LIB</code></td><td class="w">A library that already contains the predefined units: <code>TEXT_IO</code>, <code>CALENDAR</code>, <code>DIRECT_IO</code>, <code>SEQUENTIAL_IO</code>, <code>SYSTEM</code> and the others.</td></tr></table>')
A('<div class="note"><p><b class="t">Always start TLALOC from this <code>bin</code> directory.</b> The compiler reads its tables (<code>parse.bin</code>, <code>diana.tbl</code>) from the directory where it is started. '
  'Your own files can be anywhere: you tell TLALOC where with the <code>PROJECT</code> order.</p></div>')
A('<div class="note"><p><b class="t">If you get <code>Segmentation fault</code> at once.</b> TLALOC, and every program it builds for x86-64, reserves 16 GiB of address space when it starts. '
  'Only the memory really used is taken, but on a machine with less than 16 GB of RAM and swap Linux may refuse the reservation. Allow it with '
  '<code>sudo sysctl vm.overcommit_memory=1</code> and start again.</p></div>')

A(step('Create a project'))
A('<p>A project is a directory with an <code>ADA__LIB</code> directory inside. You create both yourself.</p>')
A(term(sh('mkdir -p ~/hello/ADA__LIB')))
A('<p>With your editor, write the program in <code>~/hello/hello.ada</code>. TLALOC accepts any file name; <code>.ada</code>, <code>.ads</code> and <code>.adb</code> are the usual endings.</p>')
A(src('hello.ada', (pathlib.Path('/home/ada/hello/hello.ada')).read_text()))

A(step('Build it and run it'))
A('<p>Start the compiler without anything after its name. It then reads orders, one per line, until <code>EXIT</code>. '
  'The first order, <code>PROMPT</code>, asks it to show <code>TLALOC&gt;</code> when it is ready for the next one.</p>')
A(term(sh('cd ~/Ada-83-TLALOC-compiler/bin') + session('s1', carto=True)))
A('<table><tr><th>Order</th><th>What it did</th></tr>'
  '<tr><td><code>PROJECT</code> <i>dir</i></td><td class="w">Chose the project for the orders that follow.</td></tr>'
  '<tr><td><code>PARENT</code> <i>dir</i></td><td class="w">Gave the project a parent library: the one in <code>bin</code>, where <code>TEXT_IO</code> is. You do this once; the project remembers it.</td></tr>'
  '<tr><td><code>LOAD</code> <i>source</i></td><td class="w">Read the source and noted which units it contains and which units it needs. Nothing is compiled yet. A source name is relative to the project.</td></tr>'
  '<tr><td><code>MAKE</code> <i>unit</i></td><td class="w">Compiled what was needed, then built the program whose main procedure is <code>HELLO</code>.</td></tr>'
  '<tr><td><code>LIST</code></td><td class="w">Showed the library: one unit, up to date (<i>a jour</i>).</td></tr></table>')
A('<p>The lines from <code>CARTO capacites</code> to <code>octets</code> are statistics about the executable file. The next listings leave them out.</p>')
A('<p>The program is in the library of the project. Its name is the unit name in capitals, followed by <code>.x86exe</code>:</p>')
A(term(sh('cd ~/hello') + sh('./ADA__LIB/HELLO.x86exe') + out(rd('s1.run'))))
A('<h3>What is in the library now</h3>')
A('<table><tr><td><code>ADA__LIB.CAT</code></td><td class="w">The catalogue, a text file: the units, their sources, what they depend on, the parent libraries. It is the reference: TLALOC trusts the catalogue, not the list of files.</td></tr>'
  '<tr><td><code>HELLO.DCL</code></td><td class="w">The compiled unit (its DIANA tree). A body is a <code>.BDY</code> file, a subunit a <code>.SUB</code> file.</td></tr>'
  '<tr><td><code>HELLO.FINC</code></td><td class="w">The code generated for the unit, as text.</td></tr>'
  '<tr><td><code>HELLO.X86_64LFAS</code></td><td class="w">The main file written at each build: the units of the program, in elaboration order.</td></tr>'
  '<tr><td><code>HELLO.x86exe</code></td><td class="w">The program, a Linux ELF 64 executable.</td></tr></table>')

A(step('A program made of several units'))
A('<p>Real programs are made of packages. Here is a generic stack package, its body, one procedure of the body kept in a separate file (a subunit), and a main procedure that uses them. '
  'Create a second project and write the four files in it.</p>')
A(term(sh('mkdir -p ~/rpn/ADA__LIB')))
A('<div class="two"><div>' + srcf('stacks.ads') + srcf('stacks-clear.ada') + '</div><div>' + srcf('stacks.adb') + '</div></div>')
A(srcf('rpn.ada'))
A('<p>Load the four sources in any order. <code>MAKE /LIST</code> shows what a build would compile and why, without doing it. <code>MAKE</code> then finds the right order by itself: specification, body, subunit, main procedure.</p>')
A(term(sh('cd ~/Ada-83-TLALOC-compiler/bin') + session('s2', b=7)))
A('<p>Four sources to compile, listed in the order <code>MAKE</code> will take them. Now build:</p>')
A(term(session('s2', start=False, a=7)))
A(term(sh('cd ~/rpn') + sh('./ADA__LIB/RPN.x86exe') + out(rd('s2.run'))))

A(step('Change something and build again'))
A('<p>After the first time, <code>MAKE RPN</code> is the only order you need. TLALOC keeps a fingerprint of each source: it sees which ones changed, compiles them, and compiles the units that depend on them.</p>')
A('<p>Try it with a mistake. Add a function to the specification, in <code>stacks.ads</code>, and do not write its body yet:</p>')
A(src('stacks.ads, after CLEAR', '   function  IS_EMPTY return BOOLEAN;'))
A(term(sh('./TLALOC.x86exe') + '<b>PROMPT</b>\n' + session('s3', start=False)))
A('<p>An error message gives the line number, the line, a mark under the place, and the column. <code>MAKE</code> stopped at the first source that failed, and no program was built. '
  '<code>LIST</code> tells the state of the library: the specification is new, and the three units compiled against the old one are <b>obsolete</b>. TLALOC refuses to build a program from obsolete units.</p>')
A('<p>Now write the missing body in <code>stacks.adb</code>, before the line <code>procedure CLEAR is separate;</code>, and build twice:</p>')
A(src('stacks.adb', '   function IS_EMPTY return BOOLEAN is\n   begin\n      return TOP = 0;\n   end IS_EMPTY;'))
A(term(sh('./TLALOC.x86exe') + '<b>PROMPT</b>\n' + session('s3b', start=False)))
A('<p>The first <code>MAKE</code> compiled three sources out of four: the specification was already done. The second compiled nothing and only built the program again. '
  '<code>LIST /DEPEND</code> shows what a unit depends on, here the six units that make up <code>RPN</code> with it.</p>')
A('<div class="note"><p><b class="t">A comment does not cost a rebuild.</b> If you change a source without changing what the unit means (a comment, the layout), TLALOC compiles that source again, finds the same unit, and leaves the units that depend on it alone.</p></div>')

A(step('Share a library between projects'))
A('<p>A library can have parents. TLALOC looks for a unit in the library of the project first, then in its parents, then in the parents of the parents. '
  'It writes only in the library of the project. This is how every project gets <code>TEXT_IO</code>, and it is how you share your own packages.</p>')
A('<p>Put the three stack sources in a project <code>~/stacklib</code> and the main procedure alone in a project <code>~/calc</code>, each with its <code>ADA__LIB</code>. '
  '<code>MAKE</code> without a unit name compiles all the loaded sources and builds no program: it is the order for a library.</p>')
A(term(sh('./TLALOC.x86exe') + '<b>PROMPT</b>\n' + session('s5', start=False, b=6)))
A('<p>The library is ready. In the same session, turn to the second project and give it <code>stacklib</code> as parent:</p>')
A(term(session('s5', start=False, a=6)))
A('<p>A parent is given as an absolute path or as a path relative to the project, as <code>../stacklib</code> here. <code>LIST /ALL</code> also shows the units found in the parents, with the library they come from. '
  '<code>calc</code> reaches <code>TEXT_IO</code> through <code>stacklib</code>.</p>')
A('<div class="note"><p><b class="t">One name, one unit.</b> A project cannot compile a unit that has the name of a unit in one of its parents: TLALOC answers <code>UNIT STACKS.DCL IS ALREADY IN PARENT LIBRARY</code>. '
  'The library in <code>bin</code> also contains the units of the compiler itself, so these names are taken as well: <code>CATALOGUE</code>, <code>CLI</code>, <code>EXPANDER</code>, <code>GRMR_OPS</code>, <code>GRMR_TBL</code>, <code>IDL</code>, <code>LEX</code>, <code>TARGET_CODE</code>, <code>TLALOC</code>.</p></div>')
A('<p>When a unit of a parent library is compiled again and has changed, the units of your project that depend on it become obsolete; <code>MAKE</code> compiles them again.</p>')

A(step('Other ways to give orders'))
A('<h3>One order from the shell</h3><p>The <code>TLALOC</code> script passes one order to the compiler. Add <code>/PROJECT=</code><i>dir</i> to say which project; it works on every order.</p>')
A(term(sh('./TLALOC LIST /PROJECT=/home/ada/rpn /SOURCE') + out(rd('s4a.out'))))
A('<p><code>LIST /SOURCE</code> shows the sources that <code>LOAD</code> made known, and the units each one provides.</p>')
A('<h3>A file of orders</h3><p>Write the orders in a text file, one per line. A line that starts with <code>--</code> is a comment. Give the file to the compiler:</p>')
A(src('build_rpn.txt', (pathlib.Path('/home/ada/rpn/build_rpn.txt')).read_text()))
A(term(sh('./TLALOC.x86exe < ~/rpn/build_rpn.txt') + out(no_carto(rd('s4b.out')))))
A('<h3>Step by step, without MAKE</h3><p><code>MAKE</code> does three things that you can also order one at a time: <code>COMPILE</code> a source, <code>BIND</code> a main unit (check that all its units are present and up to date, and write the main file), '
  'and <code>CODE</code> it (write the executable). With <code>COMPILE</code> you choose the order yourself: a unit is compiled after the units it names in its <code>with</code> clauses.</p>')
s6 = ''
for blk in rd('s6.out').split('@@ ')[1:]:
    o, _, rest = blk.partition('\n'); s6 += sh('./TLALOC ' + o) + out(no_carto(rest.rstrip('\n')))
A(term(s6))

A(step('Build for another processor'))
A('<p>TLALOC on your PC can also write programs for 64-bit ARM (AArch64) and 64-bit RISC-V machines running Linux. Add <code>/TARGET_CPU=ARM64</code> or <code>/TARGET_CPU=RISCV64</code> to <code>MAKE</code>. '
  'Nothing is compiled again: the compiled units are the same for all processors, only the last step changes.</p>')
A(term(sh('./TLALOC.x86exe') + '<b>PROMPT</b>\n' + session('s9', start=False)))
A('<p>The programs are next to the x86-64 one, as <code>HELLO.arm64exe</code> and <code>HELLO.riscv64exe</code>. Copy the file to the ARM or RISC-V machine and run it there.</p>')
A(term(sh('cd ~/hello') + sh('file ADA__LIB/HELLO.arm64exe ADA__LIB/HELLO.riscv64exe') + out(rd('s9.file'))))

A('<div class="pb fret"></div><h2 class="plain">The orders on one page</h2>')
A('<p>Orders and unit names can be typed in capitals or in small letters. A qualifier starts with <code>/</code> and can be placed anywhere after the verb.</p>')
A('<table><tr><th>Order</th><th>What it does</th></tr>'
  '<tr><td><code>PROJECT</code> <i>dir</i></td><td class="w">Chooses the project for the orders that follow. At the start the project is the directory where TLALOC was started.</td></tr>'
  '<tr><td><code>PARENT</code> <i>dir</i></td><td class="w">Adds the library of project <i>dir</i> as a parent. <code>PARENT /REMOVE</code> <i>dir</i> takes it away.</td></tr>'
  '<tr><td><code>LOAD</code> <i>source</i></td><td class="w">Makes a source known to <code>MAKE</code>. <code>LOAD /REMOVE</code> <i>source</i> forgets it; the compiled units stay.</td></tr>'
  '<tr><td><code>MAKE</code> <i>unit</i></td><td class="w">Compiles what the main unit needs, then builds the program. <code>/LIST</code> only shows what would be compiled. <code>/NOCODE</code> stops before writing the executable.<code>/TARGET_CPU=ARM64</code> or <code>RISCV64</code> builds for another processor.</td></tr>'
  '<tr><td><code>MAKE</code></td><td class="w">Compiles all the loaded sources that need it. Builds no program.</td></tr>'
  '<tr><td><code>LIST</code> [<i>unit</i>]</td><td class="w">Shows the units of the library and their state. <code>/DEPEND</code> adds what each depends on, <code>/ALL</code> adds the units of the parents, <code>/SOURCE</code> shows the loaded sources instead.</td></tr>'
  '<tr><td><code>REMOVE</code> <i>unit</i></td><td class="w">Removes a unit from the library, with its body and subunits.</td></tr>'
  '<tr><td><code>COMPILE</code> <i>source</i></td><td class="w">Compiles one source into the library.</td></tr>'
  '<tr><td><code>BIND</code> <i>unit</i></td><td class="w">Checks the units of a program and writes its main file.</td></tr>'
  '<tr><td><code>CODE</code> <i>unit</i></td><td class="w">Writes the executable of a bound program.</td></tr>'
  '<tr><td><code>HELP</code> <i>verb</i></td><td class="w">Shows the qualifiers of an order.</td></tr>'
  '<tr><td><code>PROMPT</code></td><td class="w">Shows <code>TLALOC&gt;</code> before each order. <code>PROMPT /OFF</code> stops.</td></tr>'
  '<tr><td><code>EXIT</code></td><td class="w">Ends the session. The end of a file of orders does the same.</td></tr></table>')

A('<h2 class="plain" style="margin-top:8mm">If something goes wrong</h2>')
A('<table><tr><th>You see</th><th>Why, and what to do</th></tr>'
  '<tr><td class="w"><code>Segmentation fault</code> as soon as TLALOC or your program starts</td><td class="w">Linux refused the 16 GiB reservation. See step 1.</td></tr>'
  '<tr><td class="w"><code>parse.bin FILE MISSING</code></td><td class="w">TLALOC was not started from its <code>bin</code> directory. Go there, and use <code>PROJECT</code> to name your directory.</td></tr>'
  '<tr><td class="w"><code>EXCEPTION NON RATTRAPEE : NAME_ERROR</code> after <code>PARENT</code></td><td class="w">The project has no <code>ADA__LIB</code> directory. Create it with <code>mkdir</code>.</td></tr>'
  '<tr><td class="w"><code>FILE NOT FOUND</code></td><td class="w">The source name is read from the project directory. Check <code>PROJECT</code> and the spelling.</td></tr>'
  '<tr><td class="w"><code>OBSOLETE</code> in <code>LIST</code></td><td class="w">A unit it depends on was compiled again, or removed. <code>MAKE</code> compiles it again; so does <code>COMPILE</code>.</td></tr>'
  '<tr><td class="w"><code>IS ALREADY IN PARENT LIBRARY</code></td><td class="w">A parent library has a unit of that name. Choose another name.</td></tr>'
  '<tr><td class="w"><code>EXCEPTION NON RATTRAPEE :</code> <i>name</i> from your program</td><td class="w">Your program raised an exception and no handler caught it.</td></tr></table>')
A('<h3>The French words of TLALOC</h3>')
fr = [('a jour', 'up to date'), ('Bibliotheque', 'library'), ('Parente', 'parent library'), ('Parente ajoutee / retiree', 'parent added / removed'),
      ('unite(s)', 'unit(s)'), ('specification, corps, sous-unite', 'specification, body, subunit'), ('paquetage, sous-programme', 'package, subprogram'),
      ('generique', 'generic'), ('depend de', 'depends on'), ('Retiree', 'removed'), ('Source oublie', 'source forgotten'),
      ('A COMPILER', 'to be compiled'), ('ERREUR DE SYNTAXE', 'syntax error'), ('DESACCORD DE TYPE', 'type mismatch'),
      ('EXCEPTION NON RATTRAPEE', 'unhandled exception'), ('source introuvable', 'source not found')]
half = (len(fr) + 1) // 2
def frt(rows): return '<table>' + ''.join('<tr><td class="w"><i>%s</i></td><td class="w">%s</td></tr>' % r for r in rows) + '</table>'
A('<div class="two"><div>' + frt(fr[:half]) + '</div><div>' + frt(fr[half:]) + '</div></div>')
A('<h3>Where to go next</h3><p>The Ada 83 reference manual and tutorials are at <code>ada83.org</code>. The sources of the compiler, and the <code>README</code> that explains how to rebuild it, are in the repository you cloned. '
  'A reference guide to TLALOC, with the library in full detail and the other target processors, follows this quickstart.</p>')

(D / 'quickstart.html').write_text('<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Quickstart with TLALOC under Linux</title><style>'
                                   + CSS + '</style></head><body>' + '\n'.join(P) + '</body></html>')
print('ok')
```

## `render.sh`

```bash
#!/bin/bash
# render.sh N : build, print to PDF, contact sheets in png<N>/
cd /home/claude/doc && python3 build.py && google-chrome --headless --no-sandbox --disable-gpu --no-pdf-header-footer --print-to-pdf=quickstart.pdf file:///home/claude/doc/quickstart.html 2>&1 | tail -1
pdfinfo quickstart.pdf | grep Pages; mkdir -p png$1; pdftoppm -r 50 -png quickstart.pdf png$1/p
python3 -c "
from PIL import Image; import glob,sys
fs=sorted(glob.glob('png$1/p-*.png')); ims=[Image.open(f) for f in fs]; w,h=ims[0].size
for k in range(0,len(ims),6):
    s=Image.new('RGB',(w*6,h),'white')
    for i,im in enumerate(ims[k:k+6]): s.paste(im,(i*w,0))
    s.save('png$1/sheet%d.png'%(k//6))"
```
