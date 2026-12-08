# Tasking, noyau — lot N3 : TERMINATE, ABORT, exception dans un corps d'accept

Note de réalisation. Fait suite à `conception_tasking_noyau.md`, `conception_tasking_n1.md` et `conception_tasking_n2.md`.
Avec ce lot le noyau couvre tout le chapitre 9 du LRM ; il reste à brancher l'expanseur (les dix `TROU`).

## 1. Ce que le lot ajoute

| Construction Ada | Service du noyau |
|---|---|
| `select ... or terminate; end select;` | `ATTENDRE_UN_APPEL_OU_TERMINER (CHOIX, TERMINAISON, CHOISIE, PARAMETRES)` |
| `abort T1, T2;` | `AVORTER ((T1, T2))`, type `LISTE_DE_TACHES` |
| exception dans `accept E do ... end;` | `FIN_DE_RENDEZ_VOUS_EN_EXCEPTION`, suivie de `raise;` |

Le paramètre s'appelle `TERMINAISON` et non `TERMINATE`, qui est un mot réservé.

## 2. Une extension de MACHINE_CODE (seul changement du compilateur)

L'exception du corps d'un accept doit être levée **chez l'appelant**, par une tâche qui ne la connaît que par son
identité (l'adresse rangée dans `EXCEPTIONS_CURRENT`). Le `raise;` nu ne convient pas : `CODE_RAISE` recharge
l'identité depuis le contexte du traite-exception, pas depuis la cellule globale. Il faut donc pouvoir écrire,
en code machine, ce que l'expanseur écrit pour `raise E;` :

```
LA   1, -8                               ; l'identite, premier parametre
SA   0, STANDARD.EXCEPTIONS_CURRENT_disp
BRA  STANDARD.exc_raise_
```

D'où, dans `machine_code.ads`, sur le modèle de `ASM_OP_S` :

```ada
type ASM_ETIQUETTE is (EXC_RAISE, CE_RAISE, NE_RAISE, PE_RAISE);
type ASM_OP_R is record OPCODE : ASM_OPCODE_B; ETIQUETTE : ASM_ETIQUETTE; end record;
```

et dans `CODE_CODE` (`expander-instructions.adb`) une branche `ASM_OP_R` qui émet `OP STANDARD.<etiquette>_`,
l'étiquette en minuscules. La LLIR n'est pas touchée : `BRA` existait, seul l'opérande est nouveau.

Deux procédures en code machine dans le noyau :

- `LIRE_EXCEPTION (DANS)` : `LA 0, EXCEPTIONS_CURRENT` puis `SIA 1,-8,0` ;
- `LEVER (IDENTITE)` : les trois lignes ci-dessus.

## 3. Exception dans un corps d'accept (LRM 11.5)

Forme expansée :

```ada
TASKING.ACCEPTER (E, A);
begin
  <corps de l'accept>
exception
  when others =>  TASKING.FIN_DE_RENDEZ_VOUS_EN_EXCEPTION;  raise;
end;
TASKING.FIN_DE_RENDEZ_VOUS;
```

`FIN_DE_RENDEZ_VOUS_EN_EXCEPTION` lit l'identité en cours (avant toute autre opération du noyau), termine le
rendez-vous le plus interne et range l'identité dans le bloc de l'appelante (`EXCEPTION_RECUE`). Le `raise;`
propage ensuite l'exception chez le serveur. L'appelante, reprise dans `APPELER` ou `APPELER_AVANT`, passe par
`SUITE_D_APPEL` : `TASKING_ERROR` si le serveur a fini ou a été avorté, sinon `LEVER` de l'identité reçue.
Des accept emboîtés se défont un par un, chaque traite-exception rendant son appelant.

## 4. TERMINATE (LRM 9.4, 9.7.1)

Nouveau statut `EN_SELECTION_TERMINATE`. `ATTENDRE_UN_APPEL` et la nouvelle procédure partagent `SELECTIONNER`.

- `TERMINABLE (T)` : T froide, sur un TERMINATE ouvert, et toutes ses dépendantes terminées ou terminables.
- `ATTENDRE_DEPENDANTES` (sortie de maître, achèvement) ne compte plus comme vivantes les dépendantes
  terminables ; quand il n'en reste aucune de vivante, `TERMINER_PAR_LE_MAITRE` les termine, des feuilles vers
  la racine : statut `TERMINEE`, `TASKING_ERROR` aux appelants, pile rendue. Ces tâches ne reprennent jamais la
  main : il n'y a pas de finalisation en Ada 83, rien n'est à exécuter chez elles.
- `PREVENIR_MAITRES (T)`, appelée quand T se met sur un TERMINATE et quand une tâche termine : remonte les
  maîtres eux-mêmes sur un TERMINATE et réchauffe le premier ancêtre qui attend ses dépendantes, pour qu'il
  refasse ses comptes.
- Tant qu'une sœur est active, le serveur reste appelable : le témoin le vérifie (l'ouvrière appelle le serveur
  alors que le maître attend déjà).

## 5. ABORT (LRM 9.10) — l'algorithme de Rosen (ch. IV, § 7.3)

`AVORTER (LISTE)` applique `TUER` à chaque tâche :

1. `TUER` de toutes les dépendantes, récursivement ;
2. la victime quitte toutes ses chaînes : file chaude (`RETIRER_CHAUDE`, nouvelle), horloge, file d'entrée ;
3. si elle était en activation, celle qui l'active est décomptée (sans `TASKING_ERROR`, voir § 7) ;
4. `REFUSER_LES_APPELANTS` : `TASKING_ERROR` aux appelants en file et à ceux qu'elle servait ;
5. elle devient `TERMINEE`, sauf si elle est cliente d'un rendez-vous en cours (`EN_SERVICE`) ou si une de ses
   dépendantes est anormale : alors `ANORMALE`, et le rendez-vous se poursuit normalement pour le serveur
   (LRM 9.10(6)).

À la fin du rendez-vous d'une cliente anormale (`RENDRE_L_APPELANT`, ou serveur lui-même refusant ses
appelants), `FIN_D_ANORMALE` avorte de nouveau l'ancêtre anormal le plus lointain : tout le sous-arbre termine.

Une tâche qui s'avorte elle-même (ou avorte un de ses maîtres) ne revient pas de `AVORTER` : sa pile est rendue
par la tâche qui reprend la main, comme à l'achèvement. `APPELABLE` est faux et `TERMINEE` est faux pour une
tâche anormale (LRM 9.9).

`REFUSER_LES_APPELANTS` est désormais commune à l'achèvement, à l'avortement, à la terminaison par le maître et
aux tâches jamais activées.

## 6. Témoins

- `taches6.ada` : exceptions d'accept (`sMtCcn`), terminate d'un serveur et de son sous-serveur (`poq`),
  avortements : tâche en délai, cliente en rendez-vous, mère et filles, suicide, serveur avec appelant en file
  (`karsbfe`).
- `taches7.ada` : abort pendant l'activation (`ka`), mère avortée dont la fille est en rendez-vous (`arsb`),
  serveur sur TERMINATE avec dépendante et serveur avec appelant temporisé (`afe`), accept emboîtés (`s21`).

## 7. Points laissés ouverts

- **Abort pendant l'activation** : le LRM 83 (9.3(3)) ne prévoit `TASKING_ERROR` chez l'activatrice que pour une
  exception ; l'avortement ne la lève donc pas ici. Ada 95 a tranché dans l'autre sens ; une ligne à changer
  dans `TUER` si un test ACVC du chapitre 9 le demande.
- **N processeurs** : avec un seul, la victime n'est jamais en cours d'exécution ailleurs. À N, il faudra le
  drapeau « à avorter » de Rosen, examiné aux points de synchronisation. Marqué `[N]` dans `TUER`.
- Les blocs de contrôle ne sont toujours pas libérés (pas de `UNCHECKED_DEALLOCATION`).
- Le programme principal appelle encore lui-même `ENTRER_MAITRE` / `QUITTER_MAITRE`.

## 8. Recette

Référence : commit `e71f2df` (bibliothèque lot 113, tasking N2).

| Contrôle | Résultat |
|---|---|
| Point fixe T2 = T3 | 12 425 624 octets (référence 12 417 808) |
| Mêmes sources, deux compilateurs | T_a = T_b = T2 |
| ACVC série C, T1 et T2 | 1 884 PASSED, identique test par test à la référence |
| ACVC série A | 116 PASSED, identique |
| ACVC série B | 1 153 + 27, identique test par test à la série B repassée sur `e71f2df` |
| Témoins, T1 et T2 | 204 / 214 (202 / 212 avant, plus `taches6` et `taches7`) ; les dix autres sont les mêmes qu'avant |
| LLIR de `TASKING` et `MACHINE_CODE` | identique par T1 et par T2 |
| fasmg | assemble TLALOC (`-p50`) ; `taches6` et `taches7` assemblés par fasmg passent |
