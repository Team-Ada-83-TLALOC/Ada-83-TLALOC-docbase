# KALINDA — Lot 6t : revue de `NOYAU`

**Ce lot remplace la première livraison du lot 6t** (10 décembre 2026, midi), que tu n'as pas appliquée : mêmes noms de fichiers, contenu repris après tes remarques.

Base : ton arbre après le lot 6s (dans le dépôt de la session, la branche `lot6s`, `696eabf` ; `origin/main` était encore à `2a032e6` quand le lot a été fait). Patch : `KALINDA_LOT_6T.patch` (`git diff -M --binary lot6s lot6t`, à appliquer après `KALINDA_LOT_6S.patch`), 29 fichiers, en deux commits (le banc, puis le lot) ; le second seul : 26 fichiers (+267 / −2032 lignes).

Ce document : ce que la revue a trouvé (6t.1), les règles (6t.2), l'interface (6t.3), les blocs (6t.4). Les deux corps de `NOYAU`, entiers, sont dans `KALINDA_LOT_6T_MODULE.md` ; le banc, les mutations, l'avant et l'après, la régression et les points à valider dans `KALINDA_LOT_6T_BANC.md`. La lecture préalable est dans `KALINDA_LOT_6T_PREPARATION.md`.

## Tes décisions

D'abord, sur les propositions de la préparation : « on simplifie au maximum en gardant les fonctionnalités ». Puis, sur la première livraison :

1. **Une tâche sans globales ne doit pas tomber sur celles du système ; mieux vaut le signaler.** Un programme a donc ses globales dès sa déclaration : `GO( CODE, GLOBS )`, `DECLARE_TSK` refuse une adresse nulle, `SET_GADR` disparaît. Se servir d'une tâche rendue lève `NO_TSK_GIVEN`.
2. **Le concept de programme** (ses globales, partagées par ses sous-tâches ; son groupe de fenêtres) : c'est ce que `NOYAU` appelle `TSK`. Le nom reste pour ce lot ; le renommage en `PROG` se fera plus tard, dans un lot à part.
3. **L'exception est gardée** (`NO_TSK_GIVEN`).
4. **Pas d'archive** : le micro-noyau retiré ne reste pas dans le dépôt.
5. **L'IDE est retiré du dépôt** : ce sera un projet séparé.
6. La table des tâches garde 31 fiches ; à réduire plus tard.

Restent de la préparation : le type `PROG` retiré, la table de sauts renumérotée, `ASM_CODE` sans commutation (`SEMA` et `REMA` gardées), le champ `INFOAPPLITACHE` retiré.

## Méthode

Celle des lots précédents : un banc sans Bureau, `scripts/essai_noyau.sh`, qui déclare et rend des tâches et tient un modèle ; le même banc joué sur la base donne l'avant. Comme les profils changent, le banc passe par quatre routines d'un **adaptateur**, seule partie qui diffère entre le commit du banc et celui du lot. Joué sur le lot 6s, il échoue dans **les six scènes** (124 échecs pour une graine). Puis la correction, les mutations (37, dont 34 vues), les bancs voisins et la régression complète.

## 6t.1 Ce que la revue a trouvé

**Quinze routines sur vingt-quatre n'avaient plus d'appelant** : tout le parallélisme d'origine (`NEW_TSK`, `NEW_SUB_TSK`, `ACTIVATE`, `END_TSK`, `GET_TSK_INFO`, `NEW_NTRY`, `DISPOSE_NTRY`, `IT_CALL`, `CALL_RDV`, `CALL_RDV_WAIT`, `ACCEPT_RDV`, `ACCEPT_RDV_WAIT`, `END_RDV`), plus `SYSTEM_PROG` et `FIND_PROG` (qui ne pouvait rien trouver : la signature d'un programme n'était jamais posée). Avant d'écrire le lot, je les ai ôtées de la spécification dans une copie et j'ai compilé en analyse le système, le Bureau, les pilotes et tous les bancs : seuls les deux corps de `NOYAU` s'en plaignaient.

Dans le corps, le reste du micro-noyau n'était plus atteint non plus : les files de tâches prêtes, la commutation, la file des délais, les tables des entrées et des rendez-vous, les tâches VBL (absentes de la spécification, leur interruption jamais posée).

Dans ce qui sert encore, dix défauts à la lecture (`KALINDA_LOT_6T_PREPARATION.md`, § 4). Le banc montre les quatre premiers et le sixième sur le lot 6s :

1. **`DISPOSE_TSK` deux fois sur la même tâche rendait la liste libre circulaire** : au banc, les deux déclarations qui suivent rendent la même tâche. Deux programmes se seraient partagé un bloc et des globales.
2. **`DISPOSE_TSK` de la tâche courante la rendait** : au banc, la déclaration qui suit donne à un programme le bloc du Bureau.
3. **`GADR` d'une tâche rendue donnait l'ancienne adresse**, celle de globales que `SEGMENT_LOADER` a libérées.
4. **`GADR` de la tâche du Bureau était l'adresse nulle** entre `GO` et son `SET_GADR`, et une tâche pouvait être déclarée sans globales.
5. `SET_GADR( NO_TSK, A )` écrivait une variable que personne ne lisait.
6. `SET_CUR_TSK` acceptait une tâche rendue sans rien dire (il ne refusait que `NO_TSK`).
7. `DECLARE_TSK` prenait un bloc avant de regarder son programme.
8. `GO` ne se servait pas de trois de ses cinq paramètres ; le quatrième (le nom) n'allait que dans le bloc programme.
9. `NEW_PROG` : deux paramètres sans effet, une variable non lue.
10. **Le bloc programme n'avait pas de lecteur** : son nom, sa signature, sa zone et sa première tâche étaient écrits et jamais lus.

Et un détail de la spécification : une variable `PROG_SYSTEME` dans la partie privée, masquée par une autre du même nom dans le corps, restait à `NO_PROG` pour toujours.

Aucun de ces défauts n'avait de symptôme : `SEGMENT_LOADER` ne rend une tâche qu'une fois, depuis le Bureau, et le Bureau pose ses globales tout de suite.

## 6t.2 Les règles depuis le lot 6t

- **`NOYAU` n'ordonnance plus rien.** Un programme est une tâche Ada lancée par `SEGMENT_LOADER` ; le partage du Toolbox se fait par le jeton (`JETON`). `NOYAU` tient trois choses : la table des tâches, la tâche courante, les globales du système.
- **Une « tâche » (`TSK`) est un programme** : le Bureau, ou un programme lancé. C'est à elle que sont ses globales et ses fenêtres. Les tâches Ada qu'un programme déclare n'ont pas de `TSK` : quand elles appellent le Toolbox pendant que leur programme a le jeton, c'est au nom du programme, avec ses globales et ses fenêtres (rien n'empêche deux d'entre elles de le faire en même temps : c'est à l'application d'y veiller).
- **Une tâche en service a toujours ses globales.** Elle les reçoit à sa déclaration (`GO` pour le Bureau, `DECLARE_TSK` pour les autres) et les garde ; une déclaration sans globales est refusée (`NO_TSK`).
- **Les globales du système ne servent qu'à `NO_TSK`** : les appels du Toolbox faits avant `GO` (la zone du Bureau, par exemple). `GADR( NO_TSK )` les rend, comme avant le lot.
- **Se servir d'une tâche rendue est une erreur du système, signalée par `NO_TSK_GIVEN`** : `GADR` d'une tâche rendue, `SET_CUR_TSK` d'une tâche nulle ou rendue, `DISPOSE_TSK` de la tâche courante, `GO` sans globales. Rien n'est changé quand elle est levée. Seuls le système, le Bureau et les bancs appellent ces routines.
- **Rendre une tâche nulle ou déjà rendue ne fait rien** (`DISPOSE_TSK` remet son paramètre à `NO_TSK`) : c'est le seul refus silencieux, il est sans danger.
- **`GO` ne sert qu'une fois** : il déclare la tâche du Bureau avec ses globales, la rend courante et appelle le code. Un second appel ne fait rien.
- **Les numéros donnés ne changent pas** : la liste libre est dans le même ordre qu'avant le lot (la tâche du Bureau reste la 1), et une fiche rendue est redonnée la première.
- **Il n'y a plus de bloc programme à côté du bloc de tâche.** Le nom, la zone, la tâche et les globales d'un programme sont dans la fiche de `SEGMENT_LOADER`, qui en limite le nombre (`GLOBALES.NB_PROGRAMMES_MAX`, 8).

## 6t.3 L'interface

Le paquetage `NOYAU` entier :

```ada
type TSK is private;
NO_TSK : constant TSK;

procedure GO           ( CODE, GLOBS :ADDRESS );             -- (0)
function  DECLARE_TSK  ( GLOBS :ADDRESS )   return TSK;      -- (1)
procedure DISPOSE_TSK  ( T :in out TSK );                    -- (2)
function  CUR_TSK                           return TSK;      -- (3)
procedure SET_CUR_TSK  ( T :TSK );                           -- (4)
function  GADR         ( T :TSK )           return ADDRESS;  -- (5)

NO_TSK_GIVEN : exception;
```

- **Changent de profil** : `GO` (il perd `NOM`, `HEAP_SIZE`, `STK_SIZE` et `STK_LIMIT`, et reçoit les globales du Bureau) et `DECLARE_TSK` (il perd le programme).
- **Changent de numéro** dans la table de sauts : toutes sauf `GO`. **Les applications sont à reconstruire** ; celles du dépôt n'appellent pas `NOYAU`.
- **Disparaissent** : les quinze routines de 6t.1, `NEW_PROG`, `DISPOSE_PROG`, `SET_GADR`, les types `PROG`, `NTRY`, `MESSAGE`, `TSK_STATE`, `PRIO`, les constantes `NO_PROG`, `NO_NTRY`, `APPL_PRIORITY`.
- **`NO_TSK_GIVEN`** existait ; elle sert à plus de cas (6t.2).
- **Le Bureau et les bancs ne font plus `SET_GADR`** après `GO` : ils donnent leurs globales à `GO`.
- **`GLOBALES.PROG_TASK_GLOBS`** perd le champ `INFOAPPLITACHE` : un agrégat qui le nomme est à corriger (trois l'ont été : le chargeur, le Bureau, le banc du chargeur). Ce champ n'était ni lu ni écrit ; dans l'ancien noyau le paramètre de démarrage d'une tâche passait par `NEW_TSK` et `GET_TSK_INFO`, et avec des tâches Ada il passe par une entrée.
- **`ASM_CODE`** perd `INIT_TSK_STATE`, `SWITCH`, `PROC_STATE` et `NO_PROC_STATE`, et n'a plus de partie privée. Le `pragma ADA_95` que GNAT demande pour l'assembleur était dans `SWITCH` et valait pour la suite du fichier : il est maintenant dans `SEMA`.
- **L'IDE n'est plus dans le dépôt** : `src/ide`, `src/ide.adb`, `make_ide_x86_64_linux_fb.sh`.


## 6t.4 Les blocs

### `src/impl_sys/kalinda-noyau-impl.adb` et `src/api_bdy/kalinda-noyau.adb`

Les deux fichiers entiers sont dans `KALINDA_LOT_6T_MODULE.md`. Le corps passe de 1075 lignes à 165, le corps de saut de 321 à 103.

### `src/api/kalinda.ads`

La partie visible du paquetage `NOYAU`, de la clause `use` à l'exception (qui reste) :

`src/api/kalinda.ads`, lignes 25–87 du lot 6s (63 lignes, voir le patch). **Ancre :** `use SYSTEM, CALENDAR, TYPES, MEMORY;`

Bloc à insérer à la place :
```ada
  use SYSTEM;

                    --  LOT 6T. LE MICRO-NOYAU D'ORIGINE (TACHES A PRIORITES, ENTREES, RENDEZ-VOUS) EST RETIRE : UN PROGRAMME EST
                    --  UNE TACHE ADA, LANCEE PAR SEGMENT_LOADER, ET UN SEUL PROGRAMME A LA FOIS APPELLE LE TOOLBOX. NOYAU DIT
                    --  LEQUEL ET OU SONT SES VARIABLES GLOBALES.
                    --  UNE "TACHE" (TSK) EST ICI UN PROGRAMME : LE BUREAU, OU UN PROGRAMME LANCE. ELLE A SES GLOBALES DES SA
                    --  DECLARATION ; SES FENETRES SONT A ELLE ; LES TACHES ADA QU'UN PROGRAMME DECLARE N'ONT PAS DE TSK : QUAND
                    --  ELLES APPELLENT LE TOOLBOX, C'EST AU NOM DE LEUR PROGRAMME, AVEC SES GLOBALES ET SES FENETRES.
                    --  SE SERVIR D'UNE TACHE QUI A ETE RENDUE EST UNE ERREUR DU SYSTEME, SIGNALEE PAR NO_TSK_GIVEN.

  type TSK                              is private;          --| UN PROGRAMME VU DU TOOLBOX : LE BUREAU OU UN
  NO_TSK                                : constant TSK;      --| PROGRAMME LANCE ; NO_TSK : AUCUN

                    --  DEMARRAGE

  procedure GO                          ( CODE, GLOBS :ADDRESS );  --| DECLARE LA TACHE DU BUREAU AVEC SES GLOBALES, LA
                                                             --| REND COURANTE ET APPELLE CODE (UNE PROCEDURE SANS
                                                             --| PARAMETRE) ; REVIENT QUAND CODE REVIENT. UN SECOND
                                                             --| GO NE FAIT RIEN. GLOBS NULLE : NO_TSK_GIVEN

                    --  LES TACHES

  function  DECLARE_TSK                 ( GLOBS :ADDRESS )                                          return TSK;  --| UNE TACHE POUR UN PROGRAMME, AVEC L'ADRESSE DE
                                                             --| SES GLOBALES ; NO_TSK SI LA TABLE EST PLEINE (31
                                                             --| TACHES, LE BUREAU COMPRIS) OU SI GLOBS EST NULLE
  procedure DISPOSE_TSK                 ( T :in out TSK );   --| REND LA TACHE, T REVIENT A NO_TSK (UNE TACHE
                                                             --| NULLE OU DEJA RENDUE : RIEN N'EST RENDU). LA
                                                             --| TACHE COURANTE : NO_TSK_GIVEN, ET T RESTE
  function  CUR_TSK                                                                                 return TSK;  --| LA TACHE COURANTE : CELLE QUI APPELLE LE TOOLBOX ;
                                                             --| NO_TSK AVANT GO
  procedure SET_CUR_TSK                 ( T :TSK );          --| T DEVIENT LA TACHE COURANTE (SYSTEME : RESERVEE
                                                             --| AU JETON DU TOOLBOX). UNE TACHE NULLE OU RENDUE :
                                                             --| NO_TSK_GIVEN

                    --  LES VARIABLES GLOBALES D'UNE TACHE

  function  GADR                        ( T :TSK )                                                  return ADDRESS;  --| L'ADRESSE DES GLOBALES D'UNE TACHE ; POUR NO_TSK,
                                                             --| CELLES DU SYSTEME (LES APPELS FAITS AVANT GO).
                                                             --| UNE TACHE RENDUE : NO_TSK_GIVEN

  NO_TSK_GIVEN                          : exception;         --| UNE TACHE NULLE OU RENDUE LA OU IL EN FAUT UNE EN
                                                             --| SERVICE ; LA TACHE COURANTE DONNEE A DISPOSE_TSK
```


Sa partie privée :

`src/api/kalinda.ads`, lignes 99–120 du lot 6s. **Ancre :** `MAX_PROGS : constant NATURAL := 10;`

Bloc à remplacer :
```ada
  MAX_PROGS                   : constant NATURAL                      := 10;  --| NOMBRE MAXIMAL DE PROGRAMMES SIMULTANES (LOT 6K : ETAIT 7) :
                                                             --| LE SYSTEME, LE BUREAU ET LES 8 DE GLOBALES.NB_PROGRAMMES_MAX
  type PROG                   is new NATURAL range 0..MAX_PROGS;  --| REFERENCE POUR UN BLOC DE CONTRÔLE PROGRAMME
  subtype PROG_IDX            is PROG range PROG'FIRST+1..PROG'LAST;  --| N° DE PROGRAMME EXISTANT
  NO_PROG                     : constant PROG                         := PROG'FIRST;  --| INDIQUE "PAS DE PROGRAME"

  PROG_SYSTEME                : PROG                                  := NO_PROG;  --| LE PROGRAMME SYSTEME INITIAL (TACHES PILOTES ET SERVICES SYSTEMES),INITIALISE A NO_PROG, DEVIENT N° 1 A L'ELABORATION DU CORPS DE PACKAGE

  MAX_TSK                     : constant NATURAL                      := 31;  --| NOMBRE MAXIMAL DE TACHES SIMULTANEES
  type TSK                    is new NATURAL range 0..MAX_TSK;  --| REFERENCE POUR UNE TACHE
  subtype TSK_IDX             is TSK range TSK'FIRST+1..TSK'LAST;
  NO_TSK                      : constant TSK                          := 0;

  MAX_RDV                     : constant NATURAL                      := 256;  --| NOMBRE MAXIMAL D'INTERACTIONS EN EFFET (MESSAGES EN ATTENTE ET TACHES ACCEPTANTES)
  type RDV                    is new NATURAL range 0..MAX_RDV;
  subtype RDV_IDX             is RDV range RDV'FIRST+1..RDV'LAST;
  NO_RDV                      : constant RDV                          := 0;

  MAX_NTRY                    : constant NATURAL                      := 255;  --| NOMBRE MAXIMAL D'ENTREES
  type NTRY                   is new NATURAL range 0..MAX_NTRY;
  subtype NTRY_IDX            is NTRY range NTRY'FIRST+1..NTRY'LAST;
  NO_NTRY                     : constant NTRY                         := 0;
```
Bloc à insérer :
```ada
  MAX_TSK                               : constant NATURAL            := 31;  --| NOMBRE MAXIMAL DE TACHES (LE BUREAU ET LES
                                                             --| PROGRAMMES LANCES)
  type TSK                              is new NATURAL range 0..MAX_TSK;  --| REFERENCE POUR UNE TACHE
  subtype TSK_IDX                       is TSK range TSK'FIRST+1..TSK'LAST;
  NO_TSK                                : constant TSK                := 0;
```


### `src/impl_sys/kalinda-segment_loader-impl.adb`

Le champ `P` de la fiche d'un programme :

`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 85 du lot 6s. **Ancre :** `P : PROG;`

Bloc à supprimer :
```ada
                                          P                 : PROG;
```


Dans `LAUNCH`, la variable, puis `RENONCE` :

`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 408 du lot 6s. **Ancre :** `P : PROG := NO_PROG;`

Bloc à supprimer :
```ada
  P                                     : PROG              := NO_PROG;
```


`src/impl_sys/kalinda-segment_loader-impl.adb`, lignes 420–421 du lot 6s. **Ancre :** `SET_ZONE( ZONE_APPELANTE );`

Bloc à remplacer :
```ada
    SET_ZONE( ZONE_APPELANTE );                              --| COURANTE, LA FICHE EST LIBRE, LES BLOCS DE TACHE ET DE
    if FICHE_PRISE then                                      --| PROGRAMME, LA ZONE, LES GLOBALES ET LA BIBLIOTHEQUE SONT
```
Bloc à insérer :
```ada
    SET_ZONE( ZONE_APPELANTE );                              --| COURANTE, LA FICHE EST LIBRE, LE BLOC DE TACHE (LOT 6T :
    if FICHE_PRISE then                                      --| PLUS DE BLOC PROGRAMME), LA ZONE, LES GLOBALES ET LA BIBLIOTHEQUE SONT
```


`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 432 du lot 6s. **Ancre :** `DISPOSE_PROG( P ); P := NO_PROG;`

Bloc à supprimer :
```ada
    DISPOSE_PROG( P ); P := NO_PROG;
```


L'agrégat des globales du programme :

`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 528 du lot 6s. **Ancre :** `INFOAPPLITACHE => 0,`

Bloc à supprimer :
```ada
          INFOAPPLITACHE                => 0,
```


La déclaration de la tâche :

`src/impl_sys/kalinda-segment_loader-impl.adb`, lignes 541–546 du lot 6s. **Ancre :** `P := NEW_PROG( NAME, Z, G.all'ADDRESS, SBYTES( TAILLE ) );`

Bloc à remplacer :
```ada
  P := NEW_PROG( NAME, Z, G.all'ADDRESS, SBYTES( TAILLE ) );  --| SON BLOC PROGRAMME, SA ZONE DONNEE
  if P /= NO_PROG then                                       --| LOT 6K : SANS BLOC PROGRAMME, PAS DE BLOC DE TACHE
    T := DECLARE_TSK( P, G.all'ADDRESS );                    --| (DECLARE_TSK( NO_PROG ) LEVAIT CONSTRAINT_ERROR)
  end if;
  if P = NO_PROG or T = NO_TSK then
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " REFUSE, PLUS DE BLOC DE PROGRAMME OU DE TACHE" );
```
Bloc à insérer :
```ada
  T := DECLARE_TSK( G.all'ADDRESS );                         --| SON BLOC DE TACHE (LOT 6T : NOYAU NE TIENT PLUS DE BLOC
  if T = NO_TSK then                                         --| PROGRAMME ; LA FICHE PORTE LE NOM, LA ZONE ET LA TACHE)
    TEXT_IO.PUT_LINE( "SEGMENT_LOADER : " & NAME & " REFUSE, PLUS DE BLOC DE TACHE" );
```


La fiche :

`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 555 du lot 6s. **Ancre :** `P => P,`

Bloc à supprimer :
```ada
                       P                => P,
```


Dans `GET_EXITED` :

`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 807 du lot 6s. **Ancre :** `DISPOSE_PROG( F.P );`

Bloc à supprimer :
```ada
        DISPOSE_PROG( F.P );
```


### `src/hide/globales.ads`

`src/hide/globales.ads`, ligne 32 du lot 6s. **Ancre :** `--| (LOT 6K : NOYAU.MAX_PROGS EN COMPTE DEUX DE PLUS, LE SYSTEME ET LE BUREAU)`

Bloc à remplacer :
```ada
                                                             --| (LOT 6K : NOYAU.MAX_PROGS EN COMPTE DEUX DE PLUS, LE SYSTEME ET LE BUREAU)
```
Bloc à insérer :
```ada
                                                             --| (LOT 6T : NOYAU NE COMPTE PLUS LES PROGRAMMES ; SA TABLE DE TACHES EN TIENT 31)
```


`src/hide/globales.ads`, ligne 94 du lot 6s. **Ancre :** `INFOAPPLITACHE : LONG := 0;`

Bloc à supprimer :
```ada
                                INFOAPPLITACHE    : LONG              := 0;  --| INFORMATION ASSOCIEE A LA TACHE (UTILE POUR LE PASSAGE DE PARAMETRES AU DEMARRAGE)
```


### `src/hide/asm_code.ads`

`src/hide/asm_code.ads`, lignes 10–21 du lot 6s. **Ancre :** `type PROC_STATE is private;`

Bloc à remplacer :
```ada
--        POUR LE NOYAU
  type PROC_STATE                       is private;          --| ETAT DU PROCESSEUR, SPECIFIQUE DE LA MACHINE (REGISTRES)
  NO_PROC_STATE                         : constant PROC_STATE;

  subtype PROCESSOR_STATE               is LONG_LONG;        --| TYPE DU RFLAGS RENOMME POUR EVITER DES CHANGEMENTS SUIVANT PROCESSEUR

  INTERRUPTIONS_ON                      : BOOLEAN           := FALSE;  --| INDICATEUR
  HALTED                                : BOOLEAN           := FALSE;  --| INDICATEUR

  procedure INIT_TSK_STATE              ( STK_SIZE :SBYTES; STK_LIMIT, CODE :ADDRESS;  --| ETAT PROCESSEUR INITIAL D'UNE NOUVELLE TÂCHE
                                          STATE :in out PROC_STATE );
  procedure SWITCH                      ( SAVE, STATE :ADDRESS );  --| COMMUTATION D'ETAT PROCESSEUR (POUR COMMUTATION DE TÂCHE)
```
Bloc à insérer :
```ada
--        POUR LE SYSTEME (LOT 6T : LA COMMUTATION DE TACHES, INIT_TSK_STATE, SWITCH ET PROC_STATE, EST RETIREE AVEC LE MICRO-NOYAU)
  subtype PROCESSOR_STATE               is LONG_LONG;        --| TYPE DU RFLAGS RENOMME POUR EVITER DES CHANGEMENTS SUIVANT PROCESSEUR
  INTERRUPTIONS_ON                      : BOOLEAN           := FALSE;  --| INDICATEUR
  HALTED                                : BOOLEAN           := FALSE;  --| INDICATEUR

```


La partie privée entière :

`src/hide/asm_code.ads`, lignes 40–68 du lot 6s. **Ancre :** `private pragma PAGE;`

Bloc à supprimer :
```ada
--|-----------------------------------------------------------------------------------------------------------
private                                                     pragma PAGE;


--|-----------------------------------------------------------------------------------------------------------
--|       ASM_CODE.ADS        PRIVATE
--|-----------------------------------------------------------------------------------------------------------

  type PROC_STATE             is record                      --| ETAT PROCESSEUR, ICI POUR LINUX
                                RSP     : ADDRESS;
                                RIP     : ADDRESS;
                                RFLAGS  : PROCESSOR_STATE;
                                RBP     : ADDRESS;
                                RAX     : ADDRESS;
                                RBX     : ADDRESS;
                                RCX     : ADDRESS;
                                RDX     : ADDRESS;
                                RSI     : ADDRESS;
                                RDI     : ADDRESS;
                              end record;

  INUTILE           : PROCESSOR_STATE;
  NO_PROC_STATE     : constant PROC_STATE         := (INUTILE'ADDRESS, INUTILE'ADDRESS,
                                                      INUTILE         , INUTILE'ADDRESS,
                                                      INUTILE'ADDRESS, INUTILE'ADDRESS,
                                                      INUTILE'ADDRESS, INUTILE'ADDRESS,
                                                      INUTILE'ADDRESS, INUTILE'ADDRESS
                                                     );

```


### `src/x86_64_linux/asm_code.adb`

`INIT_TSK_STATE` et `SWITCH` sont retirées (le bloc à remplacer va de l'en-tête de `INIT_TSK_STATE` à `pragma INLINE( switch );`, 68 lignes ; il n'est pas recopié ici, le patch le porte). Puis, dans `SEMA`, entre son `is` et son `begin` :

`src/x86_64_linux/asm_code.adb`, ligne 93 du lot 6s. **Ancre :** `is`

Bloc à remplacer :
```ada
is
```
Bloc à insérer :
```ada
is
  pragma ADA_95;                                             --| NECESSAIRE POUR QUE GNAT PRENNE L ASM CORRECTEMENT (LOT 6T : ETAIT DANS SWITCH,
                                                             --| RETIREE ; IL VAUT POUR LA SUITE DU FICHIER)

```


### `src/finder/finder_code.adb`

L'agrégat des globales du Bureau :

`src/finder/finder_code.adb`, ligne 41 du lot 6s. **Ancre :** `INFOAPPLITACHE => 0,`

Bloc à supprimer :
```ada
                              INFOAPPLITACHE      => 0,      --| INFORMATION ASSOCIEE A LA TACHE (UTILE POUR LE PASSAGE DE PARAMETRES AU DEMARRAGE)
```


Dans `FINDER`, le `SET_GADR` (les globales sont données à `GO`) :

`src/finder/finder_code.adb`, ligne 2126 du lot 6s. **Ancre :** `NOYAU.SET_GADR( T, FINDER_GLOBS'ADDRESS );`

Bloc à supprimer :
```ada
    NOYAU.SET_GADR( T, FINDER_GLOBS'ADDRESS );               --| NE PAS OUBLIER LES GLOBALES AVANT TOUT APPEL LES UTILISANT (POTENTIELLEMENT TOUT APPEL SYSTEME)
```


`GO` :

`src/finder/finder_code.adb`, lignes 2380–2388 du lot 6s. **Ancre :** `DESK_STR : constant STRING := ('F','i','n','d','e','r');`

Bloc à remplacer :
```ada
  DESK_STR                    : constant STRING   := ('F','i','n','d','e','r');
  STK_SIZE                    : SBYTES            := FINDER_GLOBS.STK_SIZE;
  HEAP_SIZE                   : SBYTES            := FINDER_GLOBS.MEM_SIZE - STK_SIZE;
  STK_BASE                    : SYSTEM.ADDRESS;
  function TO_ADDRESS         is new UNCHECKED_CONVERSION( ZONE, ADDRESS );  --| PAS TRES JOLI
begin
  NEW_ZONE( HEAP_SIZE, FINDER_GLOBS.STK_SIZE );              --| ALLOUER LA ZONE POUR LE BUREAU
  STK_BASE := OFFSET_ADDRESS( TO_ADDRESS( GET_ZONE ), INT( FINDER_GLOBS.MEM_SIZE ) );  --| ON POURRAIT EVITER LES CONVERSIONS ?
  NOYAU.GO( DESK_STR, HEAP_SIZE, STK_SIZE, STK_BASE, FINDER'ADDRESS );  --| LANCER LE FINDER
```
Bloc à insérer :
```ada
  STK_SIZE                    : SBYTES            := FINDER_GLOBS.STK_SIZE;
  HEAP_SIZE                   : SBYTES            := FINDER_GLOBS.MEM_SIZE - STK_SIZE;
begin
  NEW_ZONE( HEAP_SIZE, FINDER_GLOBS.STK_SIZE );              --| ALLOUER LA ZONE POUR LE BUREAU
  NOYAU.GO( FINDER'ADDRESS, FINDER_GLOBS'ADDRESS );          --| LANCER LE FINDER (LOT 6T : GO PREND LE CODE ET LES GLOBALES DU BUREAU)
```


### Les bancs

Huit bancs appellent `NOYAU.GO` (`banc_outils`, `banc_pilotes`, `banc_chargeur`, `banc_evenements`, `banc_fenetres`, `banc_menus`, `banc_dialogues`, `banc_controles`), tous de la même façon : le `SET_GADR` retiré, la conversion qui ne sert plus, `GO`. Celui des outils :

`src/essais/banc_outils.adb`, ligne 1702 du lot 6s. **Ancre :** `SET_GADR( MOI, MES_GLOBALES'ADDRESS );`

Bloc à supprimer :
```ada
    SET_GADR( MOI, MES_GLOBALES'ADDRESS );
```


`src/essais/banc_outils.adb`, ligne 1782 du lot 6s. **Ancre :** `function TO_ADDRESS is new UNCHECKED_CONVERSION( ZONE, ADDRESS );`

Bloc à supprimer :
```ada
    function TO_ADDRESS  is new UNCHECKED_CONVERSION( ZONE, ADDRESS );
```


`src/essais/banc_outils.adb`, lignes 1787–1788 du lot 6s. **Ancre :** `NOYAU.GO( "Finder", HEAP_SIZE, STK_SIZE, OFFSET_ADDRESS( TO_ADDRESS( GET_ZONE ), INT( MES_`

Bloc à remplacer :
```ada
    NOYAU.GO( "Finder", HEAP_SIZE, STK_SIZE, OFFSET_ADDRESS( TO_ADDRESS( GET_ZONE ), INT( MES_GLOBALES.MEM_SIZE ) ),
      BUREAU'ADDRESS );
```
Bloc à insérer :
```ada
    NOYAU.GO( BUREAU'ADDRESS, MES_GLOBALES'ADDRESS );
```


Le banc du chargeur a de plus l'agrégat de ses globales :

`src/essais/banc_chargeur.adb`, ligne 42 du lot 6s. **Ancre :** `INFOAPPLITACHE => 0,`

Bloc à supprimer :
```ada
                                  INFOAPPLITACHE      => 0,
```


### L'IDE

Retirés du dépôt : `src/ide/ide_code.ads`, `src/ide/ide_code.adb`, `src/ide/ide_code-ide_menus.adb`, `src/ide.adb`, `make_ide_x86_64_linux_fb.sh`, et la ligne `/ide_x86_64_linux` du `.gitignore`. Rien d'autre ne les nommait que `doc/KALINDA_TREE.md`. La cible `x86_64_linux_fb` du système reste.

### `doc/KALINDA_STRUCTURE.md` et `doc/KALINDA_APPLICATIONS.md`

Dans le patch. Le premier citait l'élaboration de `NOYAU` (`PROG_SYSTEME := NEW_PROG( … )`) : l'extrait est remplacé par l'élaboration d'aujourd'hui, avec la règle qu'elle illustre (une IMPL prépare ses tables puis pose sa table de sauts). Le second reçoit un paragraphe « Le noyau (lot 6t) » avant « Limites actuelles ».

### `doc/KALINDA_TREE.md`

Dans le patch : les trois lignes de l'IDE retirées, et `ASM_CODE` décrit sans la commutation.

### Le banc de `NOYAU`

Dans le patch : `src/essais/banc_noyau.adb`, `banc_noyau.ads`, `essai_noyau.adb`, `scripts/essai_noyau.sh`, la ligne `/essai_noyau_x86_64_X11` du `.gitignore`. Ils sont décrits dans `KALINDA_LOT_6T_BANC.md`.

## Ce qui n'est pas fait

- **Le renommage de `TSK` en `PROG`** (`CUR_PROG`, `NEW_PROG`, `DISPOSE_PROG`…) : plus tard, dans un lot à part ; il touche environ 150 appels dans tous les modules.
- **La table des tâches** garde 31 fiches (neuf suffiraient).
- **`MENUS`** garde un contrôle devenu inutile (`GADR( T ) /= NULL_ADDRESS`, `kalinda-menus-impl.adb`, ligne 521) : il est toujours vrai et ne gêne pas.
- **`SEMA` et `REMA`** restent dans `ASM_CODE` sans appelant.
- **Les bancs** gardent leur boucle d'ouverture des pilotes là où ils en ont une (lot 6s).
- **Les pilotes de l'hôte** ne sont toujours pas revus (point 14 du lot 6s).
- **`essai_memory.adb`** ne compile pas en Ada 83 (un ancien essai en Ada 2005) ; je n'y ai pas touché.
- **Les sources du micro-noyau** ne sont plus que dans l'historique de ton dépôt (jusqu'au lot 6s) ; `KALINDA_NOYAU_TLALOC.md`, au projet, les décrit.
