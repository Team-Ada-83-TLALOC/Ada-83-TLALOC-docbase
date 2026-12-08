# Tasking, étape 1 : la zone du processeur et le changement de point d'exécution (note de conception)

*7 décembre 2026. Suite de `claude/etude_tasking.md` (§ 9). Rien n'est codé. Lecture faite sur le dépôt à `89f70e8` : `expander.adb` (enveloppe du programme principal), `expander-structures.adb` (entrée d'un cadre porteur de traite-exceptions), `expander-instructions.adb` (`CODE_CODE`), `codi_x86_64L.finc` (`LINK`, `EXC_MACH`, `EXC_RAISE`), `bin/_standrd.adb`.*

## 1. Décisions acquises (7 décembre, 20 h 14)

- Niveau 31 du display réservé : on essaie, on verra les problèmes à l'usage.
- Modèle de Rosen, conçu pour N processeurs, mis au point avec un seul.
- Mémoire d'une tâche prise par `new`, 128 Kio par défaut, réglable. Il n'y a pas encore d'`UNCHECKED_DEALLOCATION` : en attendant, `TASKING` garde et réemploie lui-même les blocs des tâches terminées.
- Pas de protection contre le débordement de pile d'une tâche (ce sera l'affaire de registres limites matériels).

## 2. Ce que la lecture du code change à ma proposition

Je proposais de ranger et de reprendre cinq registres par des octets de code machine, avec un display par tâche. **Il y a mieux, et sans un octet de code machine** : le mécanisme d'exception fait déjà ce travail.

- `EXC_MACH lvl, ctx` photographie dans un contexte `RBP`, `RSP`, `R13`, `R14` et le display `FP(0 .. lvl)`.
- `EXC_RAISE` restaure tout cela depuis le contexte du sommet, dépile ce contexte, et saute à son adresse `DISPATCH`.

Quitter un point d'exécution, c'est le photographier ; en reprendre un, c'est « lever » vers sa photographie. Les deux instructions existent dans les huit fichiers `codi_*.finc` et dans les trois émetteurs de TARGET_CODE (x86-64, arm64, riscv64). Le changement de point est donc **portable d'emblée, TAHX compris**, et la LLIR n'est pas touchée.

Conséquence : il n'y a plus de display par tâche. Le display appartient au **processeur** ; l'état d'une tâche froide est une photographie.

## 3. Deux niveaux réservés

| Niveau | Appartient | Contenu du cadre |
|---|---|---|
| **31** | au processeur | `EXC_TOP` (sommet de la pile des contextes d'exception de la tâche en cours), `EXC_CURRENT` (exception en cours), `TACHE_COURANTE`, `PROCESSEUR` |
| **30** | au changement de point | le contexte photographié : 7 mots d'en-tête + 31 mots de display |

- Un programme utilisateur garde les niveaux 0 à 29.
- `EXC_MACH 30, ctx` photographie `FP(0 .. 30)` : tout ce qui est à la tâche, et rien du processeur. Le niveau 31 n'est jamais photographié ni restauré : il reste celui du processeur qui exécute.
- Avec un seul processeur, le cadre de niveau 31 est ouvert une fois par l'enveloppe du programme principal (`LINK 31, taille`, instruction existante). Avec N, chaque processeur ouvre le sien à son démarrage.

## 4. Les cellules d'exception passent au niveau 31

Aujourd'hui `EXCEPTIONS_TOP_CTX` et `EXCEPTIONS_CURRENT` sont deux variables du corps de `STANDARD`, au niveau 0.

**À changer :**

1. `bin/_standrd.adb` : les deux variables disparaissent.
2. Enveloppe du programme principal (`expander.adb`, vers la ligne 802) : `LINK 31, …` après `LINK 0, loc_siz` ; la sentinelle est rangée par `SA 31, …`.
3. Expanseur : une vingtaine de `PUT_LINE` écrivent `"0, STANDARD.EXCEPTIONS_TOP_CTX_disp"` ou `"0, STANDARD.EXCEPTIONS_CURRENT_disp"` (`expander.adb`, `-structures`, `-instructions`, `-declarations`, `-utils`, `-expressions-allocateurs`). Ils passent par deux constantes de `CODI` (`EXC_TOP_REF`, `EXC_CURRENT_REF`) qui valent `"31, 8"` et `"31, 16"` : un seul endroit dit où sont les cellules.
4. Corps de `EXC_RAISE` : `FP(0)` devient `FP(31)` (sur x86-64, `mov rbx, [r15]` devient `mov rbx, [r15 + 8*31]`). Dans les huit `codi_*.finc` et les trois émetteurs de TARGET_CODE. C'est la seule retouche qui approche la LLIR : la définition de l'opérande `top` passe de « déplacement au niveau 0 » à « déplacement au niveau 31 ».

**Ce point se livre seul, avant tout tasking** : un lot sans fonction nouvelle, vérifié par les campagnes A, B, C, les témoins et le point fixe. Si le niveau 31 pose un problème, on le voit là, sur un compilateur qui ne fait encore rien d'autre.

## 5. Le changement de point d'exécution

Une seule opération, `TASKING.MACHINE.BASCULER (VERS)`, appelée par le noyau sous son verrou. La tâche en cours l'appelle pour se refroidir ; elle en revient quand un processeur la reprend.

Séquence engendrée (LLIR existante seulement) :

```
	LINK	30, taille_ctx			; cadre du changement de point, sur la pile de la tache
	LA	31, EXC_TOP			; PREV_CTX du contexte := sommet d'exception de la tache
	SA	30, CTX
	LCA	reprise
	SA	30, CTX + DISPATCH
	EXC_MACH	30, CTX				; photographie : RBP RSP R13 R14 FP(0..30)
	( TCB sortant.CONTEXTE := adresse de CTX ; TCB sortant.EXC_CURRENT := cellule 31 )
	( cellule EXC_TOP du niveau 31 := contexte du point VERS ; TACHE_COURANTE := VERS )
	BRA	exc_raise_			; restaure le point VERS et saute a SA reprise
reprise:
	UNLINK	30
```

- `EXC_RAISE` dépile le contexte qu'il restaure : `EXC_TOP` reprend la valeur `PREV_CTX`, c'est-à-dire le sommet d'exception qu'avait la tâche reprise. Le chaînage des contextes fait donc de lui-même l'échange de la pile d'exception.
- `EXC_CURRENT` est rangée dans le TCB et rechargée : un traite-exception peut faire un rendez-vous, puis `raise;`.
- L'adresse de retour de l'appel est sur la micro-pile de la tâche, que `RSP` restauré retrouve.
- Coût : deux copies de 31 mots par changement de point.

**Naissance d'un point.** Le noyau fabrique un contexte dans le bloc neuf de la tâche : `RBP` au bas du bloc, `RSP` en haut (micro-pile descendante), `R13` et `R14` au début de la zone de co-pile, `DISPATCH` à l'entrée du corps de tâche, `PREV_CTX` sur une sentinelle propre à la tâche (exception non traitée = tâche achevée, LRM 11.4.1). Le display du contexte est recopié de la photographie que le créateur vient de prendre, pour les niveaux `0 .. N-1`, `N` étant le niveau du corps de tâche : le noyau n'a jamais à lire le display lui-même.

**Comment émettre cette séquence.** `CODE_CODE` ne sait écrire que des opérandes numériques ; il faut ici deux étiquettes (`reprise`, `exc_raise_`). Deux voies :

- **(a) `BASCULER` est une procédure intrinsèque**, reconnue par l'expanseur comme `UNCHECKED_CONVERSION` l'est depuis le lot 70. L'expanseur émet la séquence, avec le code qu'il a déjà pour l'entrée d'un cadre porteur de traite-exceptions. `MACHINE_CODE` n'est pas touché. **Proposé.**
- (b) ajouter à `MACHINE_CODE` les codes `EXC_MACH` et `BRA` et une forme d'opérande étiquette, et écrire `BASCULER` en Ada. Plus visible dans le source du runtime, mais c'est `CODE_CODE` et `MACHINE_CODE` qu'il faut étendre.

## 6. Ce qui reste dépendant de la machine

| | Un processeur | N processeurs (étape 7) |
|---|---|---|
| changement de point | LLIR existante | la même |
| verrou du noyau | un compteur | un échange atomique (octets, ou code `MACHINE_CODE`) |
| démarrage d'un processeur | — | fil du système ou cœur réel ; display, niveau 31 et arène de tas (`R12`) à lui |
| processeur sans travail | boucle sur l'horloge (`SYS_CLOCK_GETTIME`) | attente du système |

Avec un processeur, **rien ne dépend ni de la machine ni du système**. L'attente d'un `delay` quand aucune tâche n'est chaude est alors une boucle active sur l'horloge : correcte, mais elle occupe le processeur.

## 7. Témoin de l'étape 1

Un programme Ada 83 sans tâche, sans noyau, qui fait alterner deux points d'exécution écrits à la main :

- chaque point a son bloc pris par `new` ;
- chacun déclare un tableau à bornes dynamiques (co-pile), descend de trois niveaux d'emboîtement et bascule depuis le fond (display) ;
- chacun lève et traite une exception entre deux bascules, et une fois **à travers** une bascule (`raise;` après reprise) ;
- le résultat attendu est l'entrelacement exact des deux traces.

À vérifier pour l'écrire : l'adresse d'entrée d'une procédure (`P'ADDRESS`, LRM 13.7.2) est-elle disponible ? Sinon le témoin fait naître le second point par duplication de la photographie du premier, et le vrai noyau prendra l'adresse du corps dans le patron du type tâche, que l'expanseur écrit par `LCA`.

## 8. Lots proposés

| Lot | Contenu | Critère |
|---|---|---|
| **T1** | § 4 : cellules d'exception au niveau 31 | campagnes et point fixe inchangés ; taille de T2 à comparer |
| **T2** | § 5 : `BASCULER`, paquetage `TASKING` réduit à sa sous-unité `MACHINE` ; § 7 : le témoin | le témoin, avec T1 et T2, par les deux chaînes d'assemblage |
| ensuite | note de conception du noyau (structures, verrou, primitives de Rosen), puis le noyau | — |

## 9. Questions

1. Le changement de point par `EXC_MACH` / `EXC_RAISE`, à la place d'octets de code machine et d'un display par tâche : d'accord ?
2. Le niveau 30 réservé en plus du 31 (programmes limités à 30 niveaux d'emboîtement, 0 à 29) : acceptable ?
3. `BASCULER` en procédure intrinsèque de l'expanseur (a), ou par extension de `MACHINE_CODE` (b) ?
4. Le lot T1 seul d'abord, avant tout le reste ?
