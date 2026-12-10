# KALINDA — État des lieux : complément du lot 6t

Ce document tient lieu, au projet, de la mise à jour de `KALINDA_ETAT_DES_LIEUX.md` et de `KALINDA_ETAT_DES_LIEUX_BILANS_6J.md` après le lot 6t (seconde livraison) : ces deux documents y sont restés à l'état du lot 6s. Leur version à jour existe (dans `outils_claude_6u.tar.gz`, `tools/docs6t/arrivee`, et dans les fichiers remis à Vincent) ; elle est à récrire au projet au début de la session suivante, après quoi ce complément peut être supprimé.

Ce qui change dans `KALINDA_ETAT_DES_LIEUX.md` :

## § 1. Ce qui marche

- **Depuis le lot 6t** : `NOYAU` revu et réduit : le micro-noyau d'origine (tâches à priorités, entrées, rendez-vous, délais, tâches VBL, blocs programme, commutation de `ASM_CODE`) est retiré. Il reste six routines (`GO( CODE, GLOBS )`, `DECLARE_TSK( GLOBS )`, `DISPOSE_TSK`, `CUR_TSK`, `SET_CUR_TSK`, `GADR`), l'exception `NO_TSK_GIVEN`, une table de 31 tâches, la tâche courante et les globales du système. Une « tâche » (`TSK`) est un programme : ses globales, qu'il a dès sa déclaration (une déclaration sans globales est refusée, `SET_GADR` n'existe plus), et ses fenêtres, partagées par ses tâches Ada. Se servir d'une tâche rendue lève `NO_TSK_GIVEN` (`GADR`, `SET_CUR_TSK`, et `DISPOSE_TSK` de la tâche courante) ; les globales du système ne servent qu'à `NO_TSK`, avant `GO` ; `DISPOSE_TSK` deux fois ne rend plus la liste libre circulaire. Il n'y a plus de type `PROG` au-dessus de `TSK` : `SEGMENT_LOADER` tient seul ses fiches. Le champ `INFOAPPLITACHE` des globales est retiré. L'IDE est retiré du dépôt (projet séparé). **Tous les modules de `kalinda.ads` ont été revus.**

## § 3. Concurrence : le tasking Ada 83 (le micro-noyau est retiré depuis le lot 6t)

**Modèle A : le micro-noyau maison — retiré au lot 6t.**
- Il gérait des PCB, TCB, RVB et NTB, des files READY par priorité, une liste DELAY, des tâches VBL et la commutation de pile en assembleur (`ASM_CODE.SWITCH`). Depuis les lots 4a et 5a plus rien ne commutait par lui : quinze de ses vingt-quatre routines n'avaient plus d'appelant.
- **Ses sources ne sont plus dans le dépôt** (Vincent : inutile d'archiver) ; elles sont dans son historique jusqu'au lot 6s. L'analyse du 4 décembre 2026 (lot 5e), ce noyau comme base d'un exécutif de tâches pour TLALOC, est dans `KALINDA_NOYAU_TLALOC.md` ; elle note que `SWITCH` ne sauve pas r12–r15 et dépend du cadre de pile (RBP).
- **`NOYAU` aujourd'hui** : la table des tâches (une « tâche » est un programme : ses globales, reçues à sa déclaration, et ses fenêtres ; le renommage de `TSK` en `PROG` est prévu dans un lot à part), la tâche courante (`CUR_TSK`, le détenteur du **jeton Toolbox** de `src/hide/jeton` : `JETON.PRENDRE` la positionne par `SET_CUR_TSK` et rétablit la zone de la tâche) et les globales du système. `NOYAU.GO( CODE, GLOBS )` déclare la tâche du Bureau avec ses globales et appelle son code directement, sur la pile courante.

Le modèle B (le tasking Ada 83) ne change pas.

## § 7. Organisation (la ligne du lot)

| 6t ✔ | **Revue de `NOYAU`** (livré : `KALINDA_LOT_6T.md`, `_MODULE`, `_BANC` et `.patch`) : le micro-noyau retiré, six routines, `GO( CODE, GLOBS )`, plus de type `PROG` ni de `SET_GADR`, `NO_TSK_GIVEN` pour une tâche rendue ; `ASM_CODE` sans commutation ; l'IDE retiré du dépôt ; banc `scripts/essai_noyau.sh` | 6s |

## § 8. Piste pour le tasking

**Lot 6t.** Le dernier point est fait : le micro-noyau est retiré, `NOYAU` est réduit à la tenue des fiches de tâche (`DECLARE_TSK`, `DISPOSE_TSK`, `CUR_TSK`, `SET_CUR_TSK`, `GADR`) ; les blocs programme disparaissent aussi.

## Bilan du lot 6t (5 quadragies sexies, pour `KALINDA_ETAT_DES_LIEUX_BILANS_6J.md`)

Revue de `NOYAU` (10 décembre 2026), sur le lot 6s. Vincent : « à l'origine `NOYAU` gérait les tâches parallèles de Kalinda, maintenant ce sont des tâches Ada 83 et il ne devrait plus y avoir de routines de gestion du parallélisme » ; puis, sur les propositions de `KALINDA_LOT_6T_PREPARATION.md` : « on simplifie au maximum en gardant les fonctionnalités ». **Le lot a été livré deux fois le même jour** : Vincent n'a pas appliqué la première livraison et a demandé qu'une tâche sans globales ne tombe pas sur celles du système (« mieux vaut encore le signaler »), en rappelant son concept de programme (des globales partagées par les sous-tâches, un groupe de fenêtres) ; pas d'archive ; l'IDE hors du dépôt. La seconde livraison remplace la première.

- `NOYAU` revu et réduit : le micro-noyau d'origine (tâches à priorités, entrées, rendez-vous, délais, tâches VBL, blocs programme, commutation de `ASM_CODE`) est retiré. Il reste six routines (`GO( CODE, GLOBS )`, `DECLARE_TSK( GLOBS )`, `DISPOSE_TSK`, `CUR_TSK`, `SET_CUR_TSK`, `GADR`), l'exception `NO_TSK_GIVEN`, une table de 31 tâches, la tâche courante et les globales du système. Une « tâche » (`TSK`) est un programme : ses globales, qu'il a dès sa déclaration (une déclaration sans globales est refusée, `SET_GADR` n'existe plus), et ses fenêtres, partagées par ses tâches Ada. Se servir d'une tâche rendue lève `NO_TSK_GIVEN` (`GADR`, `SET_CUR_TSK`, et `DISPOSE_TSK` de la tâche courante) ; les globales du système ne servent qu'à `NO_TSK`, avant `GO` ; `DISPOSE_TSK` deux fois ne rend plus la liste libre circulaire. Il n'y a plus de type `PROG` au-dessus de `TSK` : `SEGMENT_LOADER` tient seul ses fiches. Le champ `INFOAPPLITACHE` des globales est retiré. L'IDE est retiré du dépôt (projet séparé).
- **Quinze routines sur vingt-quatre n'avaient plus d'appelant** (vérifié par le compilateur avant d'écrire le lot). Le corps passe de 1075 à 165 lignes, le corps de saut de 321 à 103 ; les deux sont donnés entiers dans `KALINDA_LOT_6T_MODULE.md`.
- **Dix défauts** dans ce qui servait encore (6t.1), dont : `DISPOSE_TSK` deux fois rendait la liste libre circulaire (deux programmes auraient partagé un bloc) ; `DISPOSE_TSK` de la tâche courante la rendait ; `GADR` d'une tâche rendue donnait l'adresse de globales libérées ; `GADR` du Bureau était nulle avant son `SET_GADR` ; le bloc programme n'avait aucun lecteur. Aucun n'avait de symptôme.
- **Interface** : la table de sauts de `NOYAU` a 6 entrées renumérotées, `GO` et `DECLARE_TSK` changent de profil : les applications sont à reconstruire (celles du dépôt n'appellent pas `NOYAU`). `SEGMENT_LOADER` perd le champ `P` de ses fiches ; le Bureau et huit bancs appellent `GO( CODE, GLOBS )` et ne font plus `SET_GADR`. `ASM_CODE` perd `INIT_TSK_STATE`, `SWITCH`, `PROC_STATE` ; `SEMA` et `REMA` restent ; le `pragma ADA_95` passe dans `SEMA`.
- **Banc** `scripts/essai_noyau.sh` (six scènes) : un modèle des tâches en service, de leurs globales, de la tâche courante et des numéros rendus, comparé à `NOYAU` après chaque opération ; un adaptateur de quatre routines pour se construire sur le lot 6s comme sur le lot 6t. Sur le lot 6s les six scènes échouent. 34 mutations sur 37 sont vues ; régression : 46 scénarios, six persistances et catalogue bien, sans aucun `NO_TSK_GIVEN` ; 386 captures comparées à celles du lot 6s, 43 différentes, aucune par le lot (29 par le cadran de l'Horloge, 14 par les dates et la taille de Bonjour).
- **Points à valider** : les quatorze de 6t.8.
- **Tous les modules de `kalinda.ads` ont été revus.** À venir, à convenir avec Vincent : le renommage de `TSK` en `PROG` (un lot à part), la table des tâches à réduire, les pilotes de l'hôte, les avertissements à risque du § 6, la préparation TLALOC du lot 7.
