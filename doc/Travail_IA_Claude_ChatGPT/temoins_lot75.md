# Témoins du lot 75 : `TLALOC.X86_64LFAS` produit par BIND

*Commit local `925d3aab`, sur `2ebca1f8` (lot 74). Aucun source Ada ne change, et aucun témoin n'est ajouté : la liste de `tous_temoins.sh` reste close par `… adrgen1 vstat1 agract1 $EXTRA`.*

## Ce que le lot change

Seule l'édition de liens de TLALOC lui-même change. Les cinq unités autrefois incluses à la main y arrivent maintenant par les `.WFINC` des sous-unités qui les withent. `IDL-PAGE_MAN.WFINC` apporte DIRECT_IO, et `IDL-PAR_PHASE.WFINC` apporte LEX, GRMR_OPS et GRMR_TBL. APPELS_SYSTEME est inclus par les `.FINC` des unités qui le withent (DIRECT_IO, SEQUENTIAL_IO, TARGET_CODE…).

Le T1 construit par gnat ne dépend pas de ce fichier. Il est identique à celui du lot 74.

## Vérifications

| Contrôle | Résultat |
|---|---|
| `BIND TLALOC` (T2 du lot 74) comparé au fichier manuel | seules différences : les 5 inclusions gardées (15 lignes) et 5 lignes vides |
| Autocompilation avec BIND par T1 puis par T2 (`autocomp_bind.sh`) | point fixe T2 = T3, 10 009 312 octets ; même fichier `.X86_64LFAS` produit par T1 et par T2 |
| `comp_TLALOC` modifié, lancé avec le T2 du lot 74 (ta situation) | BIND, fasmg (21 passes, 10 018 680 octets), TARGET_CODE ; le T3 obtenu est identique au T2t |
| Mêmes sources, deux compilateurs | `T_a` = `T_b` = T2t |
| Campagne T2 complète (`camp_75bt2`) | 1 377 PASSED, verdicts identiques à `camp_74t2`, 0 perdu |
| Les 135 témoins, T2 | tous passent |

Le T2t du lot 75 a la même taille que celui du lot 74, mais il n'est pas identique à l'octet : les cinq unités sont maintenant placées à l'endroit où les incluent les `.WFINC`, plus en tête du programme.

## Nouvel outil de session

`autocomp_bind.sh` est `autocomp.sh` dont les deux étapes `CODE` sont précédées d'un `BIND TLALOC` par le même compilateur, au lieu de la copie du fichier du dépôt. Il dépose `LFAS_T1` et `LFAS_T2` à côté des exécutables. Les deux lignes changées :

```bash
rm -f ADA__LIB/TLALOC.X86_64LFAS ADA__LIB/TLALOC.x86exe
./T1.exe <<< "BIND TLALOC" > bind_T1.log 2>&1; cp ADA__LIB/TLALOC.X86_64LFAS LFAS_T1; ./T1.exe <<< "CODE /TARGET_CPU=X86_64 TLALOC" > code_T1.log 2>&1
```

La seconde étape est identique, avec `T2.exe`, `bind_T2.log` et `LFAS_T2`.
