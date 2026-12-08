# Étude : le tasking dans TLALOC — état des lieux et manière de procéder

*7 décembre 2026, après le lot 108 (campagnes ACVC en pause). Étude préalable, rien n'est codé.*

*Lu pour cette étude :*
- *dépôt du compilateur à `89f70e8` : `expander-instructions.adb`, `expander-declarations.adb`, `expander.adb` (BIND), `codi_x86_64L.finc` (démarrage, `LINK`, `EXC_MACH`, `EXC_RAISE`), `bin/system.ads`, `machine_code.ads`, `appels_systeme.ad?`, rapports de campagne du 7 décembre ;*
- *thèse de J.-P. Rosen, chapitres IV et V en entier (63 pages). Le PDF du dépôt a une couche texte, mais d'une reconnaissance médiocre ; je l'ai refaite en français sur ces pages, elle est alors bien lisible ;*
- *thèse de P. Kruchten : plan, et repérage du chapitre 9 (4 pages, qui renvoient à Rosen) et du chapitre 8 § 4 (exceptions et tâches) ; non relus en détail ;*
- *`doc/ada_minus_katwijk/src/rt` du dépôt de documentation (superviseur de tâches d'Ada Minus).*

*Non lu : « A Review of Ada Tasking » (Burns, Lister, Wellings), présent dans le dépôt en `.djvu` — pas d'outil pour ce format dans la session. Les points marqués « à vérifier » n'ont pas été contrôlés.*

## 1. Ce qui existe dans TLALOC

**Frontal.** Les tâches sont analysées : la grammaire et le DIANA portent `task_decl`, `task_body`, `accept`, `select`, les appels d'entrée ; la série B du chapitre 9 donne 100 + 1 tests justes sur 130. Les règles statiques ne sont donc pas le sujet.

**Expanseur.** Dix sites sont des `TROU( "… (tasking hors perimetre)" )` : `CODE_TASK_DECL`, `CODE_ENTRY_CALL`, `CODE_ACCEPT`, `CODE_SELECTIVE_WAIT`, `CODE_SELECT_ALTERNATIVE`, `CODE_COND_ENTRY`, `CODE_TIMED_ENTRY`, `CODE_TERMINATE`, `CODE_ABORT`, `CODE_DELAY`. Le squelette de l'aiguillage est en place. Restent à recenser : le corps de tâche, les attributs (`'CALLABLE`, `'TERMINATED`, `'COUNT`, `'STORAGE_SIZE`), les objets dont un composant est une tâche.

**ACVC.** 284 tests C sont écartés par le filtre textuel « tasking » (2 521 inventoriés). Le chapitre 9 compte 209 fichiers `c9*` : c91 (4), c92 (5), c93 (20), c94 (29), c95 (75), c96 (12), c97 (43), c98 (3), c99 (2), c9a (15). Le reste des 284 est dans les autres chapitres (types tâche dans des composites, génériques, représentation).

**Modèle d'exécution** (x86-64 Linux ; arm64, riscv64 et les autres `codi_*.finc` à vérifier). C'est lui qui décide de la forme du runtime :

| Élément | Où | Par tâche ? |
|---|---|---|
| pile de travail, montante | `RBP` | oui |
| micro-pile des adresses de retour, descendante | `RSP` | oui |
| display, 32 niveaux, 256 octets | `R15` | oui (voir § 5.1) |
| co-pile | `R14` sommet, `R13` cadre | oui |
| tas | `R12`, `R11` | non, partagé |
| cadre de niveau 0 (variables de bibliothèque) | `FP(0)` | non, partagé |
| pile des contextes d'exception, exception courante | `EXCEPTIONS_TOP_CTX`, `EXCEPTIONS_CURRENT`, cellules du niveau 0 | oui |

Le contexte d'un fil d'exécution tient donc en **cinq registres et deux cellules**. C'est peu, et tout est déjà explicite : `EXC_MACH` photographie exactement cet état pour les exceptions.

**Cibles.** Huit fichiers de macros : `x86_64L`, `x86_64W` (PE64), `x86_64U` (UEFI), `arm64L`, `riscv64L`, `TX`, `HX`, `SX`. Un runtime qui s'appuierait sur les fils d'un système serait à refaire pour chacun, et n'existerait pas sous UEFI.

**Runtime.** Il est déjà en Ada 83, compilé par TLALOC (`_STANDRD`, `TEXT_IO`, `CALENDAR`, `APPELS_SYSTEME`), le code machine passant par `MACHINE_CODE`. `SYSTEM.PRIORITY` est `0 .. 10`. `SYS_CLOCK_GETTIME` existe ; il n'y a ni attente (`nanosleep`) ni allocation de zone mémoire.

## 2. Ce qui existe ailleurs

| Système | Écrit en | Base | Ce qu'on en tire |
|---|---|---|---|
| **Ada/Ed, modèle de Rosen** (thèse, ch. IV : modèle ; ch. V : réalisation) | SETL de bas niveau, environ 2 000 lignes, puis C | interprète de la Machine Ada | Modèle complet, pensé « pour machine nue », indépendant de l'interprète. 100 % du chapitre 9 de l'ACVC 1.7. **La référence proposée.** |
| **Ada/Ed-C** (NYU) | C | interprète | Le même modèle, en source lisible, pour trancher un détail (à récupérer). |
| **Ada Minus / DAS** (Delft, `dats.c` du dépôt de documentation) | C, 1 400 lignes + 77 d'assembleur 68000 | code compilé, une pile par tâche | Mêmes noms que Rosen (`TIMER_EVENT`, `ENDRDV_EVENT`, `TASKERR_EVENT`, `TERMINATABLE`, `lock`/`unlock`, chaîne d'horloge) : le modèle transposé à du code natif. Sous-ensemble du langage. |
| **Falis, 1982** | Ada | — | Le superviseur est un paquetage Ada ; le code compilé est de l'Ada séquentiel avec des appels au superviseur. C'est le principe retenu ici. |
| **FSU** : Riccardi et Baker 1984-85, puis Corset/Lace, puis GNARL | Ada, puis Ada 95 | GNARL : fils POSIX | Le modèle de 1985 est proche de celui de Rosen (qui le compare, ch. IV § 9). GNARL est bien celui qui repose sur POSIX. |
| **MaRTE OS** (Cantabrie) | Ada 95, un peu de C et d'assembleur | noyau POSIX.13 *sous* le runtime de GNAT | Ce n'est pas un runtime de tasking : c'est la couche POSIX que GNARL appelle. Écarté. |
| **ORK, runtimes Ravenscar** | Ada 95 | machine nue | Profil Ravenscar : pas de rendez-vous. Écarté. |

**Conclusion.** Je n'ai pas trouvé de runtime de tasking Ada 83 autonome, écrit en Ada 83 et réutilisable tel quel. En revanche le modèle de Rosen est complet, validé, court, et sa thèse dit elle-même qu'il peut servir de noyau sur machine nue. Le chemin réaliste est de **le récrire en Ada 83** dans le runtime de TLALOC.

## 3. Le modèle de Rosen, en bref

- **TCB.** La valeur d'un objet tâche est un pointeur sur son bloc de contrôle. Champs : statut, événement, priorité dynamique, compteur `multiwait`, liens (père, tâche maîtresse et construction maîtresse, frères), table des entrées (`first`, `last` par indice absolu d'entrée ; une valeur conventionnelle marque une entrée ouverte), pile des appelants en cours de service, chaîne d'horloge.
- **Statut et événement.** Le statut est posé par la tâche elle-même (pourquoi elle attend) ; l'événement est posé par celle qui la réveille (pourquoi elle repart). Dix statuts : `ACTIVE`, `ACTIVATING`, `CALLING_RDV`, `TIMED_RDV`, `SELECTING_NOTERM`, `SELECTING_TERM`, `TERMINATABLE`, `COMPLETED`, `TERMINATED`, `ABNORMAL`.
- **Trois primitives.** `WAIT (délai)`, seul lieu d'un changement de contexte ; `SIGNAL (tâche, événement)` ; `MULTI_SIGNAL`, qui ne réveille qu'au dernier des N événements attendus (activation des filles, terminaison des dépendantes).
- **Équivalences.** `accept` simple = `select` à une branche ; `else` = `delay 0` ; pas de `delay` = `delay ENDLESS`. Il ne reste que **deux opérations de rendez-vous** : l'attente sélective avec délai et l'appel d'entrée temporisé.
- **Activation.** Une pile d'« environnements de tâches » (familles créées dans le même contexte, activées ensemble) ; le corps de tâche est enveloppé pour signaler la fin d'activation, ou `TASKING_ERROR`.
- **Terminaison.** Compteur `dependent_not_term` par tâche ; propagation de `TERMINATABLE` vers les maîtres ; la sortie d'une construction maîtresse revérifie en boucle.
- **Avortement.** La tâche avortée est retirée de toutes ses chaînes ; cliente d'un rendez-vous en cours, elle reste `ABNORMAL` jusqu'à sa fin, puis le maître anormal le plus lointain est ré-avorté.
- **Horloge.** Chaîne triée des tâches en attente de délai ; heures absolues dans la réalisation.
- **Ordonnancement.** Une file par priorité, premier arrivé, premier servi. Une tâche oisive de priorité 0 détecte l'étreinte fatale (plus rien de prêt, chaîne d'horloge vide).
- **Verrouillage.** `LOCK`/`UNLOCK` emboîtés marquent les séquences critiques ; un changement de contexte demandé par un `SIGNAL` est différé au dernier `UNLOCK`.

Deux pièges relevés par Rosen, à reprendre tels quels : une fonction peut rendre une tâche locale déjà terminée (`F'TERMINATED` est légal : le TCB doit survivre à son maître) ; `abort A, B` ne se découpe pas en deux instructions.

## 4. Ce qui est envisageable

| | Principe | Pour | Contre |
|---|---|---|---|
| **A. Coroutines** | Un seul fil du système. Chaque tâche a ses piles ; on change de tâche aux points de synchronisation seulement (appel d'entrée, `accept`, `select`, `delay`, activation, sortie de maître). | Compact ; aucune dépendance au système, donc valable sur les huit cibles ; exécution reproductible (campagnes) ; pas de verrous ; le tas, la co-pile et `TEXT_IO` n'ont pas à devenir réentrants. | Un seul cœur. Une lecture bloquante arrête toutes les tâches. Une tâche qui calcule sans se synchroniser n'est pas interrompue, même à l'échéance du `delay` d'une tâche plus prioritaire (lecture stricte de LRM 9.8). |
| **B. A + préemption par minuterie** | Un signal périodique (`setitimer`) force un changement de contexte. | Respecte LRM 9.8 à la lettre ; partage du temps. | Contexte complet à sauver ; `LOCK`/`UNLOCK` deviennent réels ; propre à chaque système. |
| **C. Fils du système** (`clone`, `futex`) | Une tâche = un fil. | Plusieurs cœurs. | Tout le runtime à rendre réentrant (`R12`/`R11` du tas, `TEXT_IO`) ; une réalisation par système ; c'est la dépendance qu'on veut éviter. |

**Proposé : A**, en gardant les `LOCK`/`UNLOCK` du modèle (de simples compteurs) pour que **B** reste possible plus tard sans récrire le noyau. Le langage n'impose pas le partage du temps entre tâches de même priorité (LRM 9.8) et `delay` ne promet qu'une durée minimale (LRM 9.6). L'ACVC est écrite pour ne pas en dépendre ; à confirmer sur c96 et c98.

## 5. Adaptation à TLALOC

### 5.1 Le contexte d'une tâche

- **Mémoire d'une tâche**, un bloc : display (256 octets), pile de travail montante, micro-pile descendante à l'autre bout, puis une zone de co-pile.
- **Display.** Chaque tâche a le sien, et `R15` le désigne : rien à recopier à chaque commutation. À la création, on y recopie le préfixe `0 .. N-1` du display du créateur, `N` étant le niveau du corps de tâche. C'est correct parce que le type tâche est visible du créateur, donc ses cadres englobants sont dans la chaîne statique courante, et qu'un maître ne peut pas être quitté avant ses dépendantes. Les instances génériques étant des copies à la profondeur de l'instanciation, elles ne devraient pas faire exception (à vérifier par un témoin).
- **Exceptions.** `EXCEPTIONS_TOP_CTX` et `EXCEPTIONS_CURRENT` sont échangées à la commutation. Le code engendré ne change pas. Le fond de pile d'une tâche est le contexte de son enveloppe : une exception non traitée achève la tâche (LRM 11.4.1).
- **Commutation.** Une instruction nouvelle, `TSK_SWITCH` (nom à convenir) : range `RBP`, `RSP`, `R13`, `R14`, `R15` et les deux cellules dans le contexte sortant, charge le contexte entrant. Une quinzaine d'instructions machine par cible. Comme la commutation est toujours un appel volontaire, les registres de travail ne sont pas à sauver.
- **Deux services système de plus** : obtenir et rendre une zone mémoire (`mmap`, `VirtualAlloc`, `AllocatePages`) ; attendre une durée (`nanosleep`, `Sleep`, `Stall`).

**C'est tout ce qui n'est pas de l'Ada** : trois primitives par cible, dans `codi_*.finc` et dans les émetteurs de TARGET_CODE.

### 5.2 Le noyau, en Ada 83

Un paquetage du runtime (`TACHES` ? nom à convenir), à côté de `CALENDAR` et d'`APPELS_SYSTEME`, compilé par TLALOC. De l'ordre de 1 500 à 2 500 lignes : c'est du code neuf, à écrire en module entier. Sa partie visible est la liste des instructions de la Machine Ada de Rosen (ch. V, annexe). Esquisse, pour fixer les idées :

```ada
  type TACHE		is private;								-- valeur d'un objet tache : acces au TCB

  function  CREER		( PATRON :SYSTEM.ADDRESS )					return TACHE;
  procedure ACTIVER;											-- la famille au sommet de la pile d'environnements
  procedure FIN_ACTIVATION	( REUSSIE :BOOLEAN );

  procedure APPELER		( T :TACHE; ENTREE :NATURAL; PARAMS :SYSTEM.ADDRESS;
				  DELAI :DURATION; ACCEPTE :out BOOLEAN );			-- simple, conditionnel, temporise
  procedure ATTENDRE_APPEL	( ALTERNATIVES :SYSTEM.ADDRESS; NOMBRE :NATURAL;
				  CHOISIE :out NATURAL; PARAMS :out SYSTEM.ADDRESS );		-- accept et select
  procedure FIN_RENDEZ_VOUS;
  procedure LEVER_CHEZ_L_APPELANT;

  procedure QUITTER_MAITRE;
  procedure TERMINER;
  procedure AVORTER		( LISTE :SYSTEM.ADDRESS; NOMBRE :NATURAL );
  procedure ATTENDRE		( DELAI :DURATION );						-- delay
```

Deux propriétés à tenir :
- **Un programme sans tâche ne change pas.** Le noyau n'est lié que si une unité emploie le tasking (un `with` implicite posé par l'expanseur) ; le TCB du programme principal est créé à l'élaboration du noyau, en adoptant le contexte courant. TLALOC n'ayant pas de tâche, son point fixe n'est pas touché.
- **Règle d'amorçage.** Le noyau n'emploie que des constructions que le T2 précédent compile bien (articles, accès, tableaux) et aucune tâche.

### 5.3 Ce que l'expanseur engendre

De l'Ada séquentiel et des appels au noyau :

- **Type tâche** : un patron (priorité, nombre d'entrées, table des familles calculée à l'élaboration, adresse et niveau du corps, taille de pile). Une tâche simple est un type anonyme et un objet (LRM 9.1).
- **Objet tâche** : une cellule de 8 octets, l'accès au TCB. Les tâches composants d'un tableau ou d'un article, ou désignées par un accès, demandent un parcours à l'élaboration de l'objet et à l'allocateur : c'est la partie la plus diffuse dans l'expanseur.
- **Corps de tâche** : une procédure, enveloppée comme chez Rosen (`FIN_ACTIVATION` après les déclarations, traite-exception `others`).
- **Activation** au `begin` d'une partie déclarative et après un allocateur ; les tâches d'une spécification de paquetage rejoignent celles de son corps.
- **Maîtres** (bloc, sous-programme, corps de tâche) : `QUITTER_MAITRE` à la sortie, émis seulement si la construction peut avoir des dépendantes. Coût nul ailleurs.
- **Appel d'entrée** : l'appelant construit son bloc de paramètres comme pour un appel de procédure, sur sa propre pile, et en donne l'adresse. Il est suspendu : le bloc ne bouge pas.
- **`accept`** : un bloc en ligne dont les formels sont adressés par l'adresse reçue. L'adressage indirect existe déjà (niveau −1 de la LLIR, cellule-adresse du lot 72). La recopie des scalaires `out` se fait chez l'appelant à son réveil, comme pour une procédure (lot 17).
- **Exceptions.** Aucune exception n'est injectée dans une autre tâche : le noyau note l'exception dans le TCB de l'appelant, et c'est le code qui suit son réveil qui la lève, dans son propre contexte (`TASKING_ERROR`, ou l'exception du corps d'`accept`, LRM 11.5).
- **`abort`.** Avec des coroutines, la victime est toujours suspendue (sauf l'auto-avortement) : il suffit de ne plus jamais lui rendre la main et de libérer son bloc. L'Ada 83 n'a rien à finaliser dans ses cadres.
- **`select`, appels conditionnels et temporisés, `delay`** : par les équivalences du § 3.
- **`pragma SHARED`** (LRM 9.11) : rien à faire tant qu'on ne commute qu'aux points de synchronisation.
- **Hors périmètre d'abord** : entrées d'interruption (LRM 13.5.1).

## 6. Manière de procéder

| Étape | Contenu | Vérification |
|---|---|---|
| 0 | Note de conception validée, questions du § 8 tranchées | — |
| 1 | `TSK_SWITCH`, zone mémoire, attente : x86-64 Linux seulement, dans les deux chaînes d'assemblage | Témoin en Ada 83 **sans toucher à l'expanseur** : deux coroutines à la main, avec exception et tableau dynamique dans chacune. C'est le risque technique principal ; on le lève en premier. |
| 2 | Le noyau `TACHES`, en entier | Témoins écrits « déjà expansés » : procédures et appels explicites au noyau (producteur et consommateur, philosophes, terminaison, avortement) |
| 3 | Expanseur : type, objet simple, corps, activation, maîtres, appel d'entrée et `accept` simples | c91, c92, c93, début de c95 |
| 4 | `select` sous toutes ses formes, appels conditionnels et temporisés, `delay`, familles, attributs | c95, c96, c97 |
| 5 | `terminate`, `abort`, exceptions en rendez-vous | c94, c9a, c99 |
| 6 | Tâches dans les composites, allocateurs, génériques ; `'STORAGE_SIZE` ; priorités | c98 et les tests hors chapitre 9 |
| 7 | Les trois primitives sur arm64, riscv64, puis les autres cibles | témoins de l'étape 1 |
| 8 | Préemption par minuterie (option B) | à décider plus tard |

Le critère d'acceptation des lots reste le même. Le harnais lève le filtre « tasking » famille par famille, et ses délais d'exécution servent de garde contre les étreintes fatales.

## 7. Points durs et risques

- **Le modèle de contexte sur les autres cibles** : je n'ai lu que x86-64 Linux. `TX`, `HX`, `SX` me sont inconnus.
- **Mémoire.** La co-pile principale est la réserve de 16 Gio de l'en-tête ELF ; celle des tâches doit venir d'ailleurs. Un débordement de pile de tâche n'est pas détecté aujourd'hui (une page de garde le permettrait sous Linux).
- **Objets contenant des tâches** : beaucoup de sites de l'expanseur (déclarations, agrégats exclus puisque le type est limité, allocateurs, paramètres).
- **Entrées et sorties bloquantes** : `TEXT_IO.GET` arrête tout le programme. Courant dans les compilateurs Ada 83 sans préemption ; à documenter en appendice F.
- **Horloge.** `SYS_CLOCK_GETTIME` lit l'heure civile ; pour `delay`, une horloge monotone serait plus sûre.
- **Tâches des paquetages de bibliothèque** : le langage ne dit pas si la fin du programme principal les attend (LRM 9.4). À choisir.

## 8. Questions à trancher

1. **Architecture A** (coroutines, un seul fil, préemption remise à plus tard) : d'accord ?
2. **Le noyau** : le modèle de Rosen récrit en Ada 83, livré en module entier. Quel nom de paquetage ?
3. **Mémoire des tâches** : une zone du système par tâche (proposé : réservation paresseuse, taille par défaut de 1 Mio, `'STORAGE_SIZE` pour la changer), ou des blocs pris dans le tas de 64 Mio (aucun service système nouveau, mais peu de tâches) ?
4. **Les trois primitives** : instructions LLIR nouvelles dans les deux chaînes (proposé), ou seulement des codes de `MACHINE_CODE` ?
5. **Ordre des cibles** : x86-64 Linux jusqu'au bout du chapitre 9, puis les autres (proposé) ?
6. **Tâches de bibliothèque** à la fin du programme principal : les attendre, sauf étreinte fatale (proposé) ?

## Sources

- J.-P. Rosen, *Une machine virtuelle pour Ada : le système d'exploitation*, thèse ENST, 1986 — `doc/thèse-JP-Rosen-ENST-1986.pdf` du dépôt de documentation ; aussi https://www.softwarepreservation.org/projects/SETL/ada_ed/Rosen-thesis-ENST_1986.pdf
- P. Kruchten, *Une machine Ada virtuelle : architecture*, thèse ENST, 1986 — `doc/thèse-P-Kruchten-ENST-1986.pdf`
- Ada Minus (Delft), `doc/ada_minus_katwijk/src/rt/dats.c`, `rt_dats.h`, `dastaskrt0.s`
- E. Falis, « Design and implementation in Ada of a runtime task supervisor », AdaTEC 1982 — https://doi.org/10.1145/3304133.3304135
- T. P. Baker, G. A. Riccardi, « Ada Tasking: From Semantics to Efficient Implementation », IEEE Software 2(2), 1985 — https://doi.org/10.1109/MS.1985.230349
- GNARL — https://www.cs.fsu.edu/~baker/gnarl.html
- MaRTE OS — https://marte.unican.es
- ORK — https://link.springer.com/doi/10.1007/10722060_4
