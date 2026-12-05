# Scripts de session du lot 96

Suite de `claude/outils/scripts_session_lot95.md`. Deux changements.

## `autocomp.sh` et `deux_compilateurs.sh` : sources au choix (`SRC=`)

La ligne de copie et les deux copies de `ADA__LIB.CTL` lisent les sources dans `SRC` (par défaut le clone). Cela permet de reconstruire le T2 du lot précédent sans changer de branche :

```bash
mkdir -p /tmp/src95 && git -C $R/tlaloc archive HEAD bin src | tar -x -C /tmp/src95   # avant de modifier les sources
SRC=/tmp/src95 bash $R/outils/autocomp.sh $R/campagne/T1_95.exe /tmp/autoroot95
```

Dans les deux scripts, remplacer :

```bash
rm -rf $A; mkdir -p $A; cp -r $R/tlaloc/bin $R/tlaloc/src $A/
...
cp $R/tlaloc/bin/ADA__LIB/ADA__LIB.CTL ADA__LIB/
```

par :

```bash
rm -rf $A; mkdir -p $A; S=${SRC:-$R/tlaloc}; cp -r $S/bin $S/src $A/
...
cp $S/bin/ADA__LIB/ADA__LIB.CTL ADA__LIB/
```

Le `T2t.exe` produit n'est pas exécutable : `chmod +x` avant de le passer à `campagne_acvc.py prepare` (sinon `PermissionError`).

## `iter_b.sh` : liste ou motif

```bash
#!/bin/bash
# iter_b.sh nom liste|motif : T1x -> campagne camp_<nom>, rejoue les tests B (fichier liste ou motif RE), compte les verdicts
N=$1; L=$2; R=/home/claude
cp $R/campagne/T1x.exe $R/campagne/T1_$N.exe && python3 -I $R/outils/patch_memsz.py $R/campagne/T1_$N.exe >/dev/null
python3 $R/tlaloc/acvc_campagne/campagne_acvc.py --campagne $R/camp_$N prepare --tlaloc $R/campagne/T1_$N.exe > /tmp/prep_$N.txt 2>&1 || { tail -5 /tmp/prep_$N.txt; exit 1; }
if [ -f "$L" ]; then M="^($(paste -sd'|' $L))$"; else M="$L"; fi
python3 $R/tlaloc/acvc_campagne/b_campagne.py --campagne $R/camp_$N lance --motif "$M" --jobs 2 > /dev/null 2>&1
awk -F'\t' 'NR>1{print $4}' $R/camp_$N/resultats_b.tsv | sort | uniq -c
```

Usage : `outils/iter_b.sh 96k '.'` (toute la série B, une minute), puis `python3 outils/compare_b.py camp_95r/resultats_b.tsv camp_96k/resultats_b.tsv`. La préparation de la campagne prend quelques secondes.

## Remise en route (rappel, mesurée le 5 décembre)

- `apt-get install gnat-13 gprbuild gdb` : environ 1 minute.
- Le harnais (`campagne_acvc.py`, `b_campagne.py`, `macros_tlaloc.dfs`, `fcndecl_tlaloc.ada`) va dans `tlaloc/acvc_campagne/`, `compare_b.py` dans `outils/`.
- Campagnes sur 2 cœurs : B 1 minute ; C T1 environ 15 minutes ; C T2 environ 20 minutes ; série A 2 minutes ; autocompilation 1 min 45 ; deux compilateurs 3 minutes ; fasmg 2 min 15.
