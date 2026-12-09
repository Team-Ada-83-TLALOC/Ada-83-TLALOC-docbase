# Tasking, expanseur — lot E3 : select, abort, familles d'entrées, priorités

Note de réalisation. Fait suite à `conception_tasking_e2.md`. Référence : commit `500ccb5` (tasking E2).

## 1. Ce que fait le lot

- attente sélective : gardes, plusieurs `delay`, `else`, `terminate`, `PROGRAM_ERROR` si tout est fermé ;
- appel d'entrée conditionnel et temporisé ;
- `abort` ;
- familles d'entrées, bornes non statiques comprises ; indice hors bornes ; `E (I)'COUNT` ;
- `pragma PRIORITY` d'un type tâche, d'une tâche simple, du programme principal ;
- clause `for T'STORAGE_SIZE use E;` et attribut `'STORAGE_SIZE` d'un type ou d'un objet tâche.

Les cinq derniers `TROU` du tasking sont tombés. Il reste, annoncés par un `TROU` qui nomme le lot E4 : tâche
déclarée dans un paquetage, objet composé de tâches, allocateur de tâche, corps de tâche séparé ; et, hors
périmètre, les entrées d'interruption.

Tout le code nouveau est dans `expander-taches.adb` ; l'expanseur reçoit 14 points d'accroche.

## 2. Attente sélective

```
	LI 0 ; CALL TASKING.SANS_DELAI ; SQ sld      pas de delay ouvert pour l'instant
	LI 0 ; SQ slr ; LI 0 ; SQ slt
    pour chaque alternative, de rang i :
	<garde> ; BF sls_i                           when G =>
	accept :    <numéro d'entrée> ; LI i ; CALL TASKING.OUVRIR
	delay D :   <D> ; s'il est plus court que sld : sld := D ; slr := i
	terminate : slt := 1
      sls_i:
	LVA sla ; LVA slc ; LQ slt ; <LI 0 s'il y a un else, sinon LQ sld>
	CALL TASKING.SELECTIONNER
	slc = i  → sla_i          pour chaque accept
	slr = i  → sla_i          pour chaque delay (sans else)
	<partie else> ; BRA fin
      sla_i:  <instructions de l'alternative> ; BRA fin
      fin:
```

- L'`accept` qui ouvre une alternative ne rappelle pas `ACCEPTER` : l'appel est déjà pris par `SELECTIONNER`,
  l'adresse des paramètres est dans `sla`. Le reste de l'accept est celui du lot E2.
- Le `delay` qui ouvre une alternative n'est pas une instruction : `CODE_DELAY` le reconnaît et n'émet rien.
- Une alternative `terminate` n'a pas de code : `SELECTIONNER` n'en revient pas.
- `SANS_DELAI` est une fonction du noyau qui rend `SANS_FIN` (`DURATION'LAST`) : l'expanseur n'a pas à
  connaître la représentation de `DURATION`.
- Les gardes sont évaluées dans l'ordre du texte, chacune suivie de l'indice d'entrée ou du délai de son
  alternative (LRM 9.7.1(5) laisse l'ordre libre).

## 3. Appels conditionnel et temporisé

L'appel passe, comme au lot E2, par `CODE_PROCEDURE_CALL` ; dans le cadre vide, `TASKING.APPELER_AVANT` remplace
`APPELER`, avec un délai nul (conditionnel) ou l'expression du `delay` (temporisé), évaluée après les
paramètres. Le résultat booléen est rangé dans une cellule du cadre de l'instruction :

```
	<appel> ; LB rdv ; BF sinon            pas de rendez-vous : on saute
	<recopies au retour des out / in out>  (code de CODE_PROCEDURE_CALL, neutre pour la pile)
	<suite de l'appel> ; BRA fin
      sinon:  <partie else, ou suite du delay>
      fin:
```

Sans rendez-vous, les recopies au retour sont sautées : un `out` scalaire garde sa valeur.

## 4. Familles d'entrées

Numérotation des entrées d'une tâche : les entrées simples d'abord, de 1 à S, numéros statiques ; puis les
familles. À la déclaration de la tâche, dans son cadre, pour la famille de rang K :

```
VAR N__fK_first, D     VAR N__fK_last, D     VAR N__fK_base, D
```

bornes évaluées là (LRM 9.5(5)), base = nombre d'entrées qui la précèdent, total rangé dans le patron ; une
famille vide compte pour zéro. Numéro d'un membre : `base + (indice - first) + 1`, après contrôle de l'indice
(`CONSTRAINT_ERROR`, LRM 9.5(13)). Le même calcul sert à l'appel, à l'accept, à `OUVRIR` et à `'COUNT`.

## 5. Abort

`TASKING.DESIGNER (T)` pour chaque nom, puis `TASKING.AVORTER`.

## 6. Priorité et taille

- `pragma PRIORITY (E)` dans une spécification de tâche : `E` est évaluée à la déclaration et rangée dans le
  patron ; sans pragma, 5.
- Dans la partie déclarative du programme principal : `TASKING.FIXER_PRIORITE (E)`, seulement si le noyau est
  dans la fermeture de l'unité (`CODI.NOYAU_PRESENT`) ; sans tâches, le pragma reste sans effet.
- `for T'STORAGE_SIZE use E;` : `E` évaluée au site de la clause, rangée dans le patron. Le noyau arrondit au
  multiple de 64 supérieur, avec un plancher de 32 Kio (`TAILLE_MINIMALE`) pour les réserves des trois piles.
- `T'STORAGE_SIZE`, `X'STORAGE_SIZE` : la taille du patron, ou 131 072 si aucune clause.

## 7. Noyau

Deux ajouts à `tasking.ads` : `function SANS_DELAI return DURATION` et `procedure FIXER_PRIORITE`. La constante
`TAILLE_MINIMALE`. `FIN_DU_PROGRAMME` reste le premier sous-programme déclaré.

## 8. Témoin

`vtaches2.ada`, en vrai Ada 83 : tampon borné à gardes et `terminate` ; `select` avec deux `delay` dont un
gardé, `else`, tout fermé ; appels conditionnel et temporisé, refusés puis acceptés ; familles à borne non
statique et à indice énuméré, deux membres d'une même famille dans un `select`, indice hors bornes, `'COUNT` ;
`abort` d'une tâche en délai, d'une cliente en rendez-vous (anormale jusqu'à sa fin), d'une mère et de ses
filles, d'une tâche par elle-même, d'un serveur ; priorités 8, 4 (programme principal) et 2 ; taille.

## 9. Recette

| Contrôle | Résultat |
|---|---|
| Point fixe T2 = T3 | 12 894 128 octets (lot E2 : 12 750 904) |
| Mêmes sources, deux compilateurs | T_a = T_b = T2 |
| `./T2.exe < make_TLALOC` | identique à T2 |
| ACVC C, T1 et T2 | 1 886 PASSED, identique test par test au lot E2 ; T2 = T1 |
| ACVC A | 116, identique |
| ACVC B | 1 153 + 27, identique test par test |
| Témoins, T1 et T2 | 208 / 218 (207 / 217, plus `vtaches2`) |

## 10. Suite : lot E4

Tâches dans les paquetages (activation au `begin` du corps, tâches de bibliothèque attendues en fin de
programme), composants de records et de tableaux, types accès et allocateurs (maître = l'unité du type accès),
corps de tâche séparé, génériques.
