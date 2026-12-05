# Le micro-noyau de KALINDA comme base d'un exécutif de tâches pour TLALOC

Analyse du 4 décembre 2026, après le lot 5e. Sources : `src/api/kalinda.ads` (paquetage `NOYAU`), `src/impl_sys/kalinda-noyau-impl.adb`, `src/hide/asm_code.ads`, `src/x86_64_linux/asm_code.adb`.

## Ce que fait le noyau aujourd'hui

Depuis le lot 5a, les programmes tournent dans des **tâches Ada** : le type `PROGRAMME` du Segment Loader, et `GARDIEN` pour le jeton du Toolbox. Le micro-noyau ne sert plus que de **registre** :

- `DECLARE_TSK` crée un TCB sans pile ;
- `GADR` et `SET_GADR` donnent les globales de la tâche ;
- `CUR_TSK` désigne le détenteur du jeton, posé par `JETON.PRENDRE`.

Il comble ainsi l'absence d'identification de la tâche courante en Ada 83 (`Task_Identification` n'existe qu'à partir d'Ada 95). La commutation (`ASM_CODE.SWITCH`), les files prêtes, les rendez-vous (`CALL_RDV`, `ACCEPT_RDV`, `END_RDV`), `IT_CALL` et `DELAY_TSK` n'ont aucun appelant.

## Ce qui est bon, et conforme à Ada 83

| Élément | Intérêt pour un exécutif Ada 83 |
|---|---|
| Tables statiques PCB, TCB, RVB, NTB | pas de tas : ce qu'il faut à un exécutif, y compris sur machine nue |
| Files prêtes par priorité (0..31), FIFO par niveau | ordonnancement par priorités du RM 9.8 |
| Files d'entrées FIFO | ordre de service des appels exigé par le RM 9.5 |
| `ACCEPT_RDV` et `END_RDV` : l'appelé prend la plus haute des deux priorités pendant le rendez-vous | règle du RM 9.8, déjà en place |
| Liste des délais en écarts relatifs (`DELAY_TSK`) | structure classique pour `delay` |
| `IT_CALL` : un appel d'entrée sans attente | support naturel des entrées d'interruption (RM 13.5.1) |
| Machine confinée dans `ASM_CODE` (`SWITCH`, `SEMA`/`REMA`, `SLIT`/`ALIT`) | le même exécutif sur Linux et sur machine nue, où `SLIT` et `ALIT` redeviennent CLI et STI |

Ce dernier point est l'argument fort face à des tâches posées sur des pthreads, la solution de GNAT : KALINDA vise aussi des cibles nues.

## Ce qui manque ou est faux

**Commutation.**
- `SWITCH` ne sauve ni r12–r15, que l'ABI System V demande de préserver, ni MXCSR, ni le mot de contrôle x87.
- Il lit l'état par des décalages fixes sur RBP (`8(%rbp)`, `-8(%rbp)`, `-16(%rbp)`) : il suppose un cadre de pile précis. Or il est marqué `pragma INLINE` ; inliné, il casse.
- Il faut une vraie routine assembleur autonome, appelée selon l'ABI.
- `INIT_TSK_STATE` n'aligne pas la pile sur 16 octets. Il ne pose pas non plus de **tremplin** : une tâche dont le corps se termine « revient » dans le vide, alors qu'elle devrait appeler la terminaison.

**Rendez-vous.**
- Le message est un simple `LONG`. Pour des entrées à paramètres `in`, `out` et `in out`, le compilateur passerait l'adresse d'un bloc de paramètres, que l'appelé lit et écrit avant `END_RDV`.
- Un seul bloc par appel (appelant et paramètres) vaudrait mieux que les deux RVB enfilés aujourd'hui par `CALL_RDV`.
- Rien pour `select` : attente sélective sur plusieurs entrées, avec gardes et alternatives `delay`, `else` et `terminate`.
- Les appels conditionnels et temporisés sont des ébauches : `CALL_RDV_WAIT` « devrait endormir », `ACCEPT_RDV_WAIT` boucle sans fin.
- Les familles d'entrées manquent.

**Temps.** `DELAY_TSK` n'a ni appelant ni réveil : personne ne dépile la liste, `TRAITE_VBL_IT` n'est pas branché.

**Cycle de vie Ada.** Il est absent :
- activation à la fin de la partie déclarative, le parent attendant que ses tâches soient activées ;
- maîtres et dépendantes (un bloc attend la fin de ses tâches), terminaison collective par `terminate` ;
- `abort` ;
- `TASKING_ERROR` : échec d'activation, appel d'une tâche achevée ;
- exception levée dans un rendez-vous, à propager aux deux côtés (RM 11.5) ;
- les attributs `'CALLABLE`, `'TERMINATED` et `'COUNT` (ce dernier est facile, avec les files).

**Préemption.** Sous Linux il n'y a pas d'interruption, et `PROC_WAIT` est vide. Commuter aux seuls points de blocage (rendez-vous, `delay`, activation) est défendable pour un premier exécutif hébergé, comme bien des runtimes Ada 83 de l'époque. Une boucle de calcul bloque alors les autres tâches.

**Limites.** 31 tâches et 255 entrées, fixées dans la partie privée : à rendre paramétrables.

## Proposition

1. **Définir d'abord l'interface entre le compilateur et l'exécutif**, à la manière du GNARL de GNAT : `CREATE_TASK`, `ACTIVATE_TASKS`, `COMPLETE_ACTIVATION`, `CALL_SIMPLE`, `TIMED_CALL`, `CONDITIONAL_CALL`, `SELECTIVE_WAIT`, `ACCEPT_CALL`, `COMPLETE_RENDEZVOUS`, `COMPLETE_MASTER`, `ABORT_TASKS`, `CALLABLE`, `TERMINATED`, `ENTRY_COUNT`… TLALOC y traduit les constructions de tâches (déclaration, activation, appel, `accept`, `select`, `delay`, `abort`, fin de maître).
2. **L'implanter sur ce noyau, réécrit en conséquence** :
   - une commutation propre, avec son tremplin ;
   - un bloc de paramètres par appel ;
   - l'attente sur un ensemble d'entrées ouvertes, pour `select` ;
   - le réveil des délais, à chaque point d'ordonnancement en hébergé et sur l'horloge en machine nue.
3. **Séparer** ce qui relève de KALINDA (programmes et PCB, globales `GADR`, tâches VBL, jeton du Toolbox) de ce qui relève de l'exécutif Ada.

À terme la boucle se fermerait : KALINDA compilé par TLALOC verrait ses propres tâches (`LISTEN`, `PROGRAMME`, `GARDIEN`, `EXCLUSIVITE`…) tourner sur ce noyau, sur Linux comme sur machine nue.
