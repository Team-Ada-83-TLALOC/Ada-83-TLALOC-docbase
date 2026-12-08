# Lot 113 — bibliothèque, étape 3a : la boucle d'ordres

Base : lot 112 (commit local `aebcc7f`). Commit local du lot : `c04c35e` (non poussé).
Livraison : `lot113.patch`, `lot113_blocs.md`, `essai_session.sh`. Conception : `claude/conception_bibliotheque_etape3.md`
(les six points validés le 8 décembre ; `COMPILE` garde ses options `/STOP_PHASE`).

## Ce que fait le lot

TLALOC lit maintenant **une suite d'ordres** sur l'entrée standard, un par ligne, jusqu'à `EXIT` ou la fin de l'entrée.

- Les scripts actuels ne changent pas : `./T2.exe <<< "COMPILE x"` est une session d'un seul ordre.
- Ligne vide et ligne commençant par `--` : ignorées.
- Un ordre qui échoue (ordre inconnu, source faux ou absent, unité absente au BIND, catalogue illisible) termine
  l'ordre ; la session continue.
- `PROJECT dir` : projet des ordres suivants. `/PROJECT=dir` sur un ordre vaut pour cet ordre seul. Au départ : `./`.
- `PROMPT` allume l'invite `TLALOC> `, `PROMPT /OFF` l'éteint. Éteinte par défaut.
- `EXIT` termine la session.

Exemple :

```
PROJECT ../monprojet
PARENT ../rt
COMPILE p.ads
COMPILE p.adb
COMPILE main.ada
BIND MAIN
CODE MAIN
```

## Fichiers touchés

| Fichier | Changement |
|---|---|
| `src/ada_comp/tlaloc.adb` | boucle de session, `IS_SKIPPED`, `ORDER_PROJECT`, `DO_PROJECT`, verbes `PROJECT` / `PROMPT` / `EXIT` ; le qualifieur `/PROJECT` n'a plus de valeur par défaut dans CLI, la session la tient |
| `bin/text_io.adb` (runtime) | entrée standard : `LIRE_PHYSIQUE` lit un octet du descripteur 0 et voit la fin ; `GET_LINE` lit jusqu'à LF et lève `END_ERROR` à la fin |

Avant, `GET_LINE` sur l'entrée standard faisait une seule lecture système (`SYS_GET_STR`) : sur un tube ou un fichier
redirigé il rendait tout le bloc, plusieurs lignes d'un coup, et à la fin de l'entrée `LAST` valait -1.
`SYS_GET_STR` et `SYS_GET_CHAR` ne sont plus employés par le runtime ; ils restent dans les générateurs.

## Écart à la note de conception

La note prévoyait de rattraper toute exception imprévue dans la boucle. **Ce n'est pas fait** : une exception
imprévue termine la session comme avant. Raison : la trace (`raised … : fichier:ligne` avec T1,
`EXCEPTION NON RATTRAPEE` avec T2) est ce qui situe un plantage du compilateur, la campagne ACVC s'en sert,
et Ada 83 ne donne pas le nom d'une exception rattrapée par `others`.

## Recette

| Critère | Résultat |
|---|---|
| Point fixe T2 = T3 | OK, 12 396 272 octets |
| Mêmes sources, deux compilateurs (T2 du lot 112) | T_a = T_b = T2t |
| ACVC C, T1 et T2 | 1 884 PASSED, verdicts identiques au lot 112, test par test |
| ACVC A | 116 |
| ACVC B (T1) | 1 153 + 27, verdicts identiques au lot 112 |
| Témoins T1 et T2 | 196 / 206 |
| fasmg `-p50` assemble TLALOC | OK, 12 406 792 octets |
| `essai_bibliotheque.sh`, `essai_parentes.sh` | sorties identiques au lot 112, T1 = T2 |
| `essai_session.sh` | sortie identique T1 / T2 |
| **TLALOC construit en une seule session** (102 `COMPILE`, `BIND`, `CODE`) par T2 | exécutable identique à T2t ; 92 s |
| Invite au clavier (pseudo-terminal, T2) | l'invite paraît avant la lecture, les ordres se lisent ligne par ligne |

Note : la comparaison des verdicts C du lot 112 avait été faite sur les colonnes test et chapitre ; refaite ici sur
la colonne verdict pour les lots 111, 112 et 113 : aucune différence.

## Limites

- `END_OF_FILE` sur l'entrée standard n'est pas corrigé dans le runtime (il consomme un caractère) ; le pilote ne s'en sert pas.
- Une ligne d'ordre fait au plus 512 caractères.
- Un ordre inconnu affiche toute la syntaxe, comme avant.
- `COMPILE` écrit toujours ` ..... Ok` même après des erreurs ; à revoir au lot 114, `MAKE` doit savoir si un fichier a compilé.

## Suite

Lot 114 : `LOAD` et `MAKE`.
