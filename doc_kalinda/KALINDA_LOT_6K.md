# KALINDA — Lot 6k : revue de `SEGMENT_LOADER`

Base : lot 6j (le lot refait, appliqué). Patch : `KALINDA_LOT_6K.patch` (`git diff -M --binary lot6j lot6k`), 28 fichiers (+1633 / −145 lignes).

Le lot tient en trois documents :
- celui-ci : ce que la revue a trouvé, les règles qui en sortent, l'interface, et les blocs hors du module ;
- `KALINDA_LOT_6K_MODULE.md` : `src/impl_sys/kalinda-segment_loader-impl.adb` en entier (la moitié de ses lignes change) ;
- `KALINDA_LOT_6K_BANC.md` : le banc, les mutations, l'avant et l'après, la régression, les points à valider.

Les numéros de ligne se rapportent à l'état après le lot 6j. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6K.patch`. `kalinda-files.adb`, `kalinda-files-impl.adb`, `kalinda-resources-impl.adb`, `kalinda-noyau-impl.adb` et `finder_code-lists.adb` sont en CRLF ; les autres fichiers touchés en LF.

**Les applications sont à reconstruire** (`make_appli_x86_64_X11.sh`) : `kalinda.ads` change (une entrée de plus dans `FILES`, `MAX_PROGS`). Les entrées existantes gardent leur numéro ; `SEGMENT_LOADER`, `RESOURCES` et `NOYAU` n'en gagnent pas.

## Méthode

Celle des lots 6a à 6j, adaptée à un module qui ne se joue pas au hasard : lecture, puis un banc hors système qui **tient la place du Bureau** (`scripts/essai_chargeur.sh`) et lance de vraies applications d'essai, les « éprouvettes », dont le comportement est dicté par leurs documents ; dix-sept scènes, chacune sur un volume neuf, contrôlées de l'intérieur (l'état du Bureau après la scène) et du dehors (`verifie_volume.py`, `verifie_ressources.py`). Le même banc, joué sur le lot 6j, montre l'état d'avant : **15 scènes sur 17 y échouent**. Puis les mutations (28, toutes vues), un scénario de plus dans la régression à l'écran (`lancements`), et la régression complète.

Les quatre décisions de Vincent sont appliquées : les fichiers laissés ouverts par un programme sont fermés à sa fin, et ses fichiers de ressources modifiés sont écrits ; la taille mémoire d'un programme en cours ne change pas ; `EXIT_TO_SHELL` pose `FIN_FORCEE` ; le banc et ses programmes d'essai sont dans `src/essais`.

## 6k.1 Ce que la revue a trouvé

La colonne « avant » est ce que fait le lot 6j. S : la scène du banc qui le montre (`KALINDA_LOT_6K_BANC.md`). Les deux premiers défauts ne sont pas dans `SEGMENT_LOADER` mais sur son chemin : le banc les a trouvés.

| | Défaut | Avant | Depuis le lot 6k |
|---|---|---|---|
| 1 | **Cinq lancements par session, pas un de plus.** `NOYAU.NEW_PROG` ne mettait pas le bloc programme dans la liste où `DISPOSE_PROG` le cherche pour le rendre | les blocs n'étaient jamais rendus : le sixième lancement d'une session, même après la fin des cinq premiers, levait `CONSTRAINT_ERROR` dans le Bureau (alerte « Une erreur système s'est produite ») ; la zone du programme, ses globales et sa bibliothèque restaient prises (S16, scénario `lancements`) | `NEW_PROG` chaîne le bloc ; quarante lancements de suite, la zone origine et la zone du système retrouvent leur place libre |
| 2 | Huit programmes annoncés (`GLOBALES.NB_PROGRAMMES_MAX`), sept blocs programme (`NOYAU.MAX_PROGS`), dont le système et le Bureau | cinq programmes à la fois ; le sixième : `CONSTRAINT_ERROR` (`DECLARE_TSK( NO_PROG )` lisait un bloc qui n'existe pas, avant le contrôle de `LAUNCH`) (S17) | `MAX_PROGS` vaut 10 ; huit programmes tournent, le neuvième est refusé par `NOT_ENOUGH_MEMORY` ; `DECLARE_TSK( NO_PROG )` rend `NO_TSK` |
| 3 | **Un fichier laissé ouvert par un programme le restait jusqu'à l'arrêt** | ni supprimé ni renommé (« occupé »), et ce qu'il avait reçu n'était reporté au catalogue qu'à l'arrêt (S2, S4 à S6, S13 à S15) | fermé à la fin du programme : `FILES.CLOSE_FILES_OF` ; chaque chemin d'accès connaît la tâche qui l'a ouvert |
| 4 | **Seule la partie ressources du programme était fermée à sa fin** | un autre fichier de ressources qu'il avait ouvert restait ouvert, et **ce qu'il y avait ajouté était perdu** : sa carte disparaissait avec sa zone, sans avoir été écrite (S3 à S5, S12, S15) | tous sont mis à jour et fermés : `RESOURCES.RSRC_ZONE_INIT`, qui était vide |
| 5 | `EXIT_TO_SHELL` déroule le programme par une exception | un `when others` du programme l'arrêtait : il continuait (S6) | la fin est notée (`FIN_FORCEE`) avant l'exception ; elle est relevée à son prochain `GET_NEXT_EVENT` |
| 6 | `LAUNCH` d'un fichier qui n'existe pas | `NAME_ERROR` sortait, et **les documents de `SET_APP_FILES` restaient en attente : le programme lancé ensuite les recevait** (S7) | `LOAD_FAILED` ; tout lancement abandonné oublie les documents |
| 7 | `LAUNCH` d'un programme dont la zone est trop petite pour sa barre des menus | `STORAGE_ERROR` sortait de `LAUNCH` **en laissant au Bureau la zone du programme comme zone courante** ; la zone et la bibliothèque restaient prises (S9) | `NOT_ENOUGH_MEMORY` ; `LAUNCH` ne lève plus d'exception et rend tout ce qu'il a pris (`RENONCE`) |
| 8 | `APP_MEMORY_SIZE` et `SET_APP_MEMORY_SIZE` ouvraient la partie ressources et la refermaient | depuis le lot 6j, `OPEN_RES_FILE` rend le fichier que l'appelant a déjà ouvert : **elles le lui fermaient** (`RES_F_NOT_FOUND` à son prochain usage) ; elles lisaient depuis son fichier courant, et pouvaient le changer (S11) | une partie déjà ouverte par l'appelant est lue ou mise à jour, pas fermée ; son fichier courant lui est rendu ; aucune exception ne sort de `APP_MEMORY_SIZE` |
| 9 | `SET_APP_MEMORY_SIZE` d'un programme en cours | acceptée : deux cartes du même fichier, celle du Bureau et celle du programme (S12) | `USE_ERROR` : la taille ne change pas tant qu'il tourne (décision 2) |
| 10 | `SET_APP_MEMORY_SIZE` d'un fichier qui n'existe pas | une partie ressources `#Nom` était créée, sans fichier (vu à la lecture ; la scène 11 le contrôle) | `NAME_ERROR` |
| 11 | La ressource de taille était lue sans contrôle de sa longueur | une ressource `SIZE` plus courte que prévu était lue jusque dans le chaînage de sa poignée (S10) | ignorée à la lecture (`DEFAULT_APP_MEMORY`), remplacée à l'écriture |
| 12 | Le retrait des fenêtres et la fermeture de la partie ressources étaient dans le même bloc protégé | une exception dans le premier privait du second | une étape, un bloc (`FERME_TOUT`) |
| 13 | `CHEMIN_HOTE` lisait la partie données du fichier `APPL` dans une chaîne de la taille du fichier, sur la pile, et ne refermait pas le fichier si la lecture échouait | | chaîne bornée (1024), fichier refermé |
| 14 | `NOYAU.FIND_PROG` lisait `PCB( NO_PROG )` avant de regarder s'il était au bout de la liste | `CONSTRAINT_ERROR` pour une signature inconnue (la routine ne sert pas encore) | la fin de liste d'abord |

Ce qui n'était **pas** un défaut :
- une partie ressources abîmée ne tue pas la tâche du programme avec le jeton : depuis le lot 6j, `OPEN_RES_FILE` ne lève que `NAME_ERROR`, `USE_ERROR` ou `END_ERROR` pour un fichier mal formé, et la tâche les attendait (S10, quatre manières de l'abîmer). La tâche est tout de même protégée en entier : quoi qu'il arrive, elle finit son programme et rend le jeton ;
- un programme terminé que le Bureau n'a pas encore relevé se relance sans dommage (S14) ;
- `APP_MEMORY_SIZE` d'une partie que l'appelant n'avait pas ouverte lui rendait bien son fichier courant, tant que ce fichier était le plus récent.

## 6k.2 Les règles depuis le lot 6k

**La fin d'un programme.** Qu'il finisse par retour, par `EXIT_TO_SHELL`, sur une exception ou par la fin imposée (Éteindre), sa tâche, qui détient le jeton, rend ce qu'il a laissé, dans cet ordre (`FERME_TOUT`) :
1. ses fenêtres sont retirées ;
2. ses fichiers de ressources sont mis à jour et fermés, du plus récent au plus ancien (`RSRC_ZONE_INIT`) : ce qu'il y a ajouté ou changé (`CHANGED_RESOURCE`) est écrit, comme par `CLOSE_RES_FILE`. Un fichier dont la mise à jour échoue (volume plein) est fermé quand même, lisible dans son état d'avant ;
3. les chemins d'accès qu'il a ouverts et qui le sont encore sont fermés, sur tous les volumes (`CLOSE_FILES_OF`) : le fichier est reporté au catalogue.

Chaque étape a son bloc protégé. Puis le premier plan passe au programme suivant (`QUITTE`), et le jeton est rendu. La zone, les blocs, les globales et la bibliothèque sont rendus plus tard par le Bureau (`GET_EXITED`), comme avant.

**Le propriétaire d'un chemin d'accès.** Le bloc de contrôle d'un fichier ouvert (`FCB`) note la tâche qui l'a ouvert : `NOYAU.CUR_TSK` au moment de `OPEN` (`OUVREUR`), `NO_TSK` pour les arbres du volume. Les fichiers du Bureau, ou d'un autre programme, ne sont donc pas touchés par la fin d'un programme, même s'ils sont ouverts sur le même fichier (S15). Un chemin que `CLOSE_FILES_OF` ne peut pas fermer (son volume est éjecté) perd son propriétaire et reste comme avant ce lot.

**`EXIT_TO_SHELL`** pose `FIN_FORCEE` dans les globales du programme, puis lève l'exception interne qui le déroule. Si le programme l'arrête, `GET_NEXT_EVENT` et `WAIT_NEXT_EVENT` la relèvent (`FIN_IMPOSEE`, qui existait pour Éteindre). Hors d'un programme lancé (le Bureau), elle ne fait toujours rien.

**`LAUNCH`** ne lève pas d'exception. Il rend `NORMAL_EXIT` si le programme est lancé (ou déjà lancé : il passe devant et reçoit les documents), `LOAD_FAILED` si le fichier `APPL` ou sa bibliothèque manquent ou ne se lisent pas, `NOT_ENOUGH_MEMORY` dans les autres cas (plus de fiche, pas de zone, zone trop petite pour la barre des menus, plus de bloc de programme ou de tâche). S'il ne lance pas, `RENONCE` rend ce qui a été pris, à quelque étape que ce soit : la zone du Bureau redevient courante, la zone du programme, ses globales, ses blocs et sa bibliothèque sont rendus, la fiche est libre, **les documents de `SET_APP_FILES` sont oubliés**.

**La taille mémoire.** `APP_MEMORY_SIZE` et `SET_APP_MEMORY_SIZE` laissent à l'appelant son fichier de ressources courant et ses fichiers ouverts. Si l'appelant a lui-même ouvert la partie ressources du programme, elle lui reste ouverte : la taille y est lue, ou changée et écrite aussitôt (`UPDATE_RES_FILE`). `APP_MEMORY_SIZE` rend `DEFAULT_APP_MEMORY` quand il n'y a pas de partie ressources, pas de ressource de taille, ou qu'elle ne se lit pas. `SET_APP_MEMORY_SIZE` lève `USE_ERROR` si le programme est en cours (le fichier du même nom, à la casse près, dans le même dossier), `NAME_ERROR` si le fichier n'existe pas ; les autres échecs (volume plein) sont propagés, l'appelant ayant retrouvé son fichier courant. Le Bureau rattrapait déjà ces exceptions en silence : après un refus, la fenêtre d'informations montre l'ancienne taille (scénario `lancements`).

**Les blocs programme.** `NOYAU.MAX_PROGS` (10) vaut `GLOBALES.NB_PROGRAMMES_MAX` (8) plus deux, le système et le Bureau. Un commentaire le dit des deux côtés.

## 6k.3 L'interface

| Routine | Entrée | |
|---|---|---|
| `FILES.CLOSE_FILES_OF( OWNER :NOYAU.TSK )` | 45 (nouvelle) | ferme les chemins d'accès ouverts par la tâche `OWNER` ; `NO_TSK` ne ferme rien |
| `RESOURCES.RSRC_ZONE_INIT` | 1 | ne faisait rien ; met à jour et ferme tous les fichiers de ressources du programme appelant ; il lui reste la « ROM », fichier courant (`RsrcZoneInit`, Inside Macintosh I-114) |
| `SEGMENT_LOADER.LAUNCH` | 0 | ne lève plus d'exception |
| `SEGMENT_LOADER.EXIT_TO_SHELL` | 1 | la fin est acquise |
| `SEGMENT_LOADER.SET_APP_MEMORY_SIZE` | 7 | `USE_ERROR` pour un programme en cours, `NAME_ERROR` pour un fichier absent |
| `NOYAU.DECLARE_TSK` | 22 | `NO_TSK` pour `NO_PROG` |

`CLOSE_FILES_OF` est dans la spécification commune, donc visible des applications ; c'est un des points à valider (`KALINDA_LOT_6K_BANC.md`).

## 6k.4 Les blocs

### `src/api/kalinda.ads`

Le nombre de blocs programme :

`src/api/kalinda.ads`, ligne 99 après le lot 6j. **Ancre :** `MAX_PROGS : constant NATURAL := 7;`

Bloc à remplacer :
```ada
  MAX_PROGS                   : constant NATURAL                      := 7;  --| NOMBRE MAXIMAL DE PROGRAMMES SIMULTANES
```
Bloc à insérer :
```ada
  MAX_PROGS                   : constant NATURAL                      := 10;  --| NOMBRE MAXIMAL DE PROGRAMMES SIMULTANES (LOT 6K : ETAIT 7) :
                                                             --| LE SYSTEME, LE BUREAU ET LES 8 DE GLOBALES.NB_PROGRAMMES_MAX
```


`CLOSE_FILES_OF` dans `FILES`, après `SAME_FILE` :

`src/api/kalinda.ads`, ligne 1516 après le lot 6j. **Ancre :** `function SAME_FILE ( F1, F2 :FILE_TYPE ) return BOOLEAN;`

Bloc à remplacer :
```ada
  function  SAME_FILE                   ( F1, F2 :FILE_TYPE )                                       return BOOLEAN;  --| LOT 6J : VRAI SI LES DEUX CHEMINS D'ACCES, OUVERTS, SONT SUR LA MEME PARTIE DU MEME FICHIER
```
Bloc à insérer :
```ada
  function  SAME_FILE                   ( F1, F2 :FILE_TYPE )                                       return BOOLEAN;  --| LOT 6J : VRAI SI LES DEUX CHEMINS D'ACCES, OUVERTS, SONT SUR LA MEME PARTIE DU MEME FICHIER
  procedure CLOSE_FILES_OF          ( OWNER :NOYAU.TSK );    --| LOT 6K : FERME LES CHEMINS D'ACCES QUE LA TACHE OWNER A OUVERTS, SUR TOUS LES VOLUMES
                                                             --| (LE SEGMENT LOADER, A LA FIN D'UN PROGRAMME)
```


`RSRC_ZONE_INIT` dans `RESOURCES` :

`src/api/kalinda.ads`, ligne 1732 après le lot 6j. **Ancre :** `procedure RSRC_ZONE_INIT;`

Bloc à remplacer :
```ada
  procedure RSRC_ZONE_INIT;
```
Bloc à insérer :
```ada
  procedure RSRC_ZONE_INIT;                                  --| LOT 6K (RsrcZoneInit, I-114) : MET A JOUR ET FERME TOUS LES
                                                             --| FICHIERS DE RESSOURCES DU PROGRAMME ; LA "ROM" RESTE
```


Dans `SEGMENT_LOADER`, les commentaires de `LAUNCH`, `EXIT_TO_SHELL` et `SET_APP_MEMORY_SIZE` (les profils ne changent pas) :

`src/api/kalinda.ads`, lignes 1989–1990 après le lot 6j. **Ancre :** `procedure EXIT_TO_SHELL;`

Bloc à remplacer :
```ada
                                                             --| VEUT DIRE LANCE ; UN PROGRAMME DEJA LANCE PASSE AU PREMIER PLAN
  procedure EXIT_TO_SHELL;                                   --| TERMINE LE PROGRAMME QUI L'APPELLE ; RETOUR AU BUREAU
```
Bloc à insérer :
```ada
                                                             --| VEUT DIRE LANCE ; UN PROGRAMME DEJA LANCE PASSE AU PREMIER PLAN.
                                                             --| LOT 6K : NE LEVE PAS D'EXCEPTION (UN FICHIER ABSENT : LOAD_FAILED)
                                                             --| ET, S'IL NE LANCE PAS, REND TOUT CE QU'IL A PRIS ET OUBLIE LES
                                                             --| DOCUMENTS DE SET_APP_FILES
  procedure EXIT_TO_SHELL;                                   --| TERMINE LE PROGRAMME QUI L'APPELLE ; RETOUR AU BUREAU. LOT 6K :
                                                             --| LA FIN EST ACQUISE MEME SI LE PROGRAMME ARRETE L'EXCEPTION QUI LE
                                                             --| DEROULE (WHEN OTHERS) : SON PROCHAIN GET_NEXT_EVENT LA RELEVE.
                                                             --| A SA FIN, QUELLE QU'ELLE SOIT, SES FENETRES SONT RETIREES, SES
                                                             --| FICHIERS DE RESSOURCES MIS A JOUR ET FERMES, SES AUTRES FICHIERS
                                                             --| FERMES
```


`src/api/kalinda.ads`, ligne 1998 après le lot 6j. **Ancre :** `procedure SET_APP_MEMORY_SIZE ( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG );`

Bloc à remplacer :
```ada
  procedure SET_APP_MEMORY_SIZE         ( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG );  --| L'ECRIT DANS SA RESSOURCE DE TAILLE (LOT 4C)
```
Bloc à insérer :
```ada
  procedure SET_APP_MEMORY_SIZE         ( NAME :STRING; FROM_FOLDER :FOLDER; SIZE :LONG );  --| L'ECRIT DANS SA RESSOURCE DE TAILLE (LOT 4C). LOT 6K : USE_ERROR
                                                             --| SI LE PROGRAMME EST EN COURS (SA TAILLE NE CHANGE PAS TANT QU'IL
                                                             --| TOURNE), NAME_ERROR SI LE FICHIER N'EXISTE PAS ; LES DEUX ROUTINES
                                                             --| LAISSENT A L'APPELANT SON FICHIER DE RESSOURCES COURANT ET SES
                                                             --| FICHIERS OUVERTS
```


### `src/hide/globales.ads`

`src/hide/globales.ads`, ligne 31 après le lot 6j. **Ancre :** `NB_PROGRAMMES_MAX : constant := 8;`

Bloc à remplacer :
```ada
  NB_PROGRAMMES_MAX           : constant                    := 8;  --| LES PROGRAMMES LANCES (LOT 5A), TENUS PAR LE SEGMENT
```
Bloc à insérer :
```ada
  NB_PROGRAMMES_MAX           : constant                    := 8;  --| LES PROGRAMMES LANCES (LOT 5A), TENUS PAR LE SEGMENT
                                                             --| (LOT 6K : NOYAU.MAX_PROGS EN COMPTE DEUX DE PLUS, LE SYSTEME ET LE BUREAU)
```


### `src/api_bdy/kalinda-files.adb`

`src/api_bdy/kalinda-files.adb`, ligne 8 après le lot 6j. **Ancre :** `subtype FILES_TOC is DISPATCH.TOC ( 0..44 );`

Bloc à remplacer :
```ada
  subtype FILES_TOC is DISPATCH.TOC ( 0..44 );               --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE FILES
```
Bloc à insérer :
```ada
  subtype FILES_TOC is DISPATCH.TOC ( 0..45 );               --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE FILES
```


`src/api_bdy/kalinda-files.adb`, ligne 551 après le lot 6j. **Ancre :** `pragma INLINE( SAME_FILE );`

Bloc à remplacer :
```ada
pragma INLINE( SAME_FILE );
```
Bloc à insérer :
```ada
pragma INLINE( SAME_FILE );
--|#################################################################################################
--|                 PROCEDURE CLOSE_FILES_OF                (45)
procedure CLOSE_FILES_OF ( OWNER :NOYAU.TSK ) is

  JMP_TBL : FILES_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_FILES );

  procedure JMP_CLOSE_FILES_OF ( OWNER :NOYAU.TSK );
  pragma INTERFACE ( ADA, JMP_CLOSE_FILES_OF ); for JMP_CLOSE_FILES_OF use at JMP_TBL( 45 );

begin JMP_CLOSE_FILES_OF ( OWNER ); end CLOSE_FILES_OF;
pragma INLINE( CLOSE_FILES_OF );
```


### `src/impl_sys/kalinda-files-impl.adb`

La déclaration, la table de saut :

`src/impl_sys/kalinda-files-impl.adb`, lignes 79–82 après le lot 6j. **Ancre :** `function SAME_FILE ( F1, F2 :FILE_TYPE ) return BOOLEAN;`

Bloc à remplacer :
```ada
  function  SAME_FILE                   ( F1, F2 :FILE_TYPE )                                       return BOOLEAN;  --| (44) LOT 6J


  FILES_TOC                   :constant DISPATCH.TOC ( 0..44 ) := (  --| TABLE DE SAUT
```
Bloc à insérer :
```ada
  function  SAME_FILE                   ( F1, F2 :FILE_TYPE )                                       return BOOLEAN;  --| (44) LOT 6J
  procedure CLOSE_FILES_OF              ( OWNER :NOYAU.TSK );  --| (45) LOT 6K


  FILES_TOC                   :constant DISPATCH.TOC ( 0..45 ) := (  --| TABLE DE SAUT
```


`src/impl_sys/kalinda-files-impl.adb`, ligne 113 après le lot 6j. **Ancre :** `SAME_FILE'ADDRESS`

Bloc à remplacer :
```ada
                              SAME_FILE'ADDRESS
```
Bloc à insérer :
```ada
                              SAME_FILE'ADDRESS,                      CLOSE_FILES_OF'ADDRESS  --| 45 (LOT 6K)
```


Le propriétaire, dans le bloc de contrôle d'un fichier ouvert :

`src/impl_sys/kalinda-files-impl.adb`, ligne 328 après le lot 6j. **Ancre :** `FORM : TOOL_UTILS.STRING_HDL;`

Bloc à remplacer :
```ada
                                FORM              : TOOL_UTILS.STRING_HDL;  --| OPTIONS EVENTUELLES
```
Bloc à insérer :
```ada
                                FORM              : TOOL_UTILS.STRING_HDL;  --| OPTIONS EVENTUELLES
                                OUVREUR           : NOYAU.TSK;  --| LOT 6K : LA TACHE QUI A OUVERT LE CHEMIN D'ACCES (NO_TSK POUR LES ARBRES DU VOLUME)
```


`CLOSE_FILES_OF`, après `SAME_FILE`. La liste des fichiers ouverts d'un volume est relue depuis son début après chaque fermeture (`CLOSE` en retire le bloc) ; le propriétaire est effacé avant l'essai, pour qu'un chemin qui ne se ferme pas ne soit essayé qu'une fois :

`src/impl_sys/kalinda-files-impl.adb`, ligne 1942 après le lot 6j. **Ancre :** `end SAME_FILE; (puis la ligne de tirets ; le bloc remplace la ligne vide qui la suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

                                                  --------------
          procedure                               CLOSE_FILES_OF                          ( OWNER :NOYAU.TSK )
is                                                           --| LOT 6K : FERME, SUR TOUS LES VOLUMES, LES CHEMINS D'ACCES
  V                 : VOLUME                      := FIRST_VOLUME;  --| OUVERTS PAR LA TACHE OWNER (FCB.OUVREUR). LE SEGMENT LOADER
  I                 : OFILE_NUMBER;                          --| L'APPELLE A LA FIN D'UN PROGRAMME : UN FICHIER LAISSE OUVERT
  F                 : FILE_TYPE;                             --| RESTAIT OCCUPE (NI SUPPRIME NI RENOMME) JUSQU'A L'ARRET, ET
begin                                                        --| CE QU'IL AVAIT RECU N'ETAIT REPORTE AU CATALOGUE QU'ALORS.
  if NOYAU."="( OWNER, NOYAU.NO_TSK ) then                   --| CHAQUE CHEMIN EST ESSAYE UNE FOIS : S'IL NE SE FERME PAS
    return;                                                  --| (VOLUME EJECTE), IL N'A PLUS DE PROPRIETAIRE ET RESTE
  end if;                                                    --| COMME AVANT CE LOT
  while V /= NO_VOLUME loop
    if not VOLS."="( VCB( V ).HVOL, null ) then
      loop
        I := VCB( V ).HVOL.all.all.E.OPENFILES;
        while I /= 0 and then NOYAU."/="( VCB( V ).HVOL.all.all.T( I ).OUVREUR, OWNER ) loop
          I := VCB( V ).HVOL.all.all.T( I ).NEXT;
        end loop;
        exit when I = 0;
        VCB( V ).HVOL.all.all.T( I ).OUVREUR := NOYAU.NO_TSK;
        F := ( V, I );
        begin
          CLOSE( F );
        exception
          when others => null;
        end;
      end loop;
    end if;
    V := NEXT_VOL( V );
  end loop;

end       CLOSE_FILES_OF;
          --------------------------------------------------------------------------------------------------------------


```


### `src/impl_sys/kalinda-files-impl-sync.adb` et `kalinda-files-impl-btrees.adb`

Les deux agrégats qui remplissent un bloc de contrôle : l'ouverture d'un fichier (`SYNC_OPEN`), celle d'un arbre du volume (`BTOPEN`).

`src/impl_sys/kalinda-files-impl-sync.adb`, ligne 699 après le lot 6j. **Ancre :** `FORM => HF (dernière ligne de l'agrégat de SYNC_OPEN)`

Bloc à remplacer :
```ada
                        FORM            => HF
```
Bloc à insérer :
```ada
                        FORM            => HF,
                        OUVREUR         => NOYAU.CUR_TSK     --| LOT 6K
```


`src/impl_sys/kalinda-files-impl-btrees.adb`, ligne 70 après le lot 6j. **Ancre :** `FORM => null (dernière ligne de l'agrégat de BTOPEN)`

Bloc à remplacer :
```ada
          FORM                => null                        --| OPTIONS EVENTUELLES
```
Bloc à insérer :
```ada
          FORM                => null,                       --| OPTIONS EVENTUELLES
          OUVREUR             => NOYAU.NO_TSK                --| LOT 6K : LES ARBRES N'APPARTIENNENT A AUCUN PROGRAMME
```


### `src/impl_sys/kalinda-resources-impl.adb`

La routine vide est retirée de sa place (avant les outils internes, qu'elle doit maintenant connaître) :

`src/impl_sys/kalinda-resources-impl.adb`, lignes 2057–2060 après le lot 6j. **Ancre :** `procedure RSRC_ZONE_INIT is`

Bloc à supprimer :
```ada
--______________________________________________________________________________________________________________________
          procedure           RSRC_ZONE_INIT                is
begin null;
end;
```


et récrite après `CLOSE_RES_FILE` :

`src/impl_sys/kalinda-resources-impl.adb`, ligne 2832 après le lot 6j. **Ancre :** `end CLOSE_RES_FILE;`

Bloc à remplacer :
```ada
end       CLOSE_RES_FILE;
```
Bloc à insérer :
```ada
end       CLOSE_RES_FILE;
--______________________________________________________________________________________________________________________
          procedure           RSRC_ZONE_INIT      is         --| LOT 6K (RsrcZoneInit, INSIDE MACINTOSH I-114 ; ELLE NE
                                                             --| FAISAIT RIEN) : MET A JOUR ET FERME TOUS LES FICHIERS DE
  AGLOBS                        : constant APROG_TASK_GLOBS   := GLOBS( GADR( CUR_TSK ) );  --| RESSOURCES DU PROGRAMME, DU PLUS RECENT AU PLUS ANCIEN ;
  HMAP                          : MAPS.HDL;                  --| IL NE LUI RESTE QUE LA "ROM", FICHIER COURANT. LE SEGMENT
  F                             : FILE_TYPE;                 --| LOADER L'APPELLE A LA FIN D'UN PROGRAMME. UN FICHIER DONT
begin                                                        --| LA MISE A JOUR ECHOUE EST FERME QUAND MEME (CLOSE_RES_FILE)
  loop                                                       --| ET RESTE LISIBLE, DANS SON ETAT D'AVANT ; LES AUTRES SONT
    HMAP := AGLOBS.all.RES_GLOBS.TOP_MAP;                    --| TRAITES. AUCUNE EXCEPTION N'EN SORT
    exit when HMAP = null or else EST_ROM( HMAP );
    F := HMAP.all.all.E.R_FILE;
    begin
      CLOSE_RES_FILE( F );
    exception
      when others => null;
    end;
    if AGLOBS.all.RES_GLOBS.TOP_MAP = HMAP then              --| LA CARTE EST RESTEE (SON FICHIER N'EST PLUS UN FICHIER
      begin                                                  --| OUVERT) : ELLE EST RETIREE SANS RIEN ECRIRE
        FERME_CARTE( HMAP );
      exception
        when others =>
          AGLOBS.all.RES_GLOBS.TOP_MAP := HMAP.all.all.NEXT;
      end;
    end if;
  end loop;
  AGLOBS.all.RES_GLOBS.CUR_MAP  := AGLOBS.all.RES_GLOBS.TOP_MAP;
  AGLOBS.all.RES_GLOBS.RES_LOAD := TRUE;
end       RSRC_ZONE_INIT;
```


### `src/impl_sys/kalinda-noyau-impl.adb`

`NEW_PROG` : le bloc entre dans la liste des programmes.

`src/impl_sys/kalinda-noyau-impl.adb`, ligne 348 après le lot 6j. **Ancre :** `end if; (celui qui précède return P; à la fin de NEW_PROG)`

Bloc à remplacer :
```ada
  end if;
```
Bloc à insérer :
```ada
    PROG_LST := P;                                           --| LOT 6K : LE BLOC ENTRE VRAIMENT DANS LA LISTE. IL N'Y ENTRAIT PAS :
  end if;                                                    --| DISPOSE_PROG, QUI L'Y CHERCHE, NE LE RENDAIT JAMAIS, ET LE SIXIEME
                                                             --| LANCEMENT D'UNE SESSION N'AVAIT PLUS DE BLOC PROGRAMME
```


`FIND_PROG` :

`src/impl_sys/kalinda-noyau-impl.adb`, ligne 360 après le lot 6j. **Ancre :** `while (SIGNATURE /= PCB( P ).SIGNATURE) and (P /= NO_PROG) loop`

Bloc à remplacer :
```ada
  while (SIGNATURE /= PCB( P ).SIGNATURE) and (P /= NO_PROG) loop  --| TANT QUE L'ON A PAS LA BONNE SIGNATURE NI LA FIN DE LISTE
```
Bloc à insérer :
```ada
  while P /= NO_PROG and then SIGNATURE /= PCB( P ).SIGNATURE loop  --| TANT QUE L'ON A PAS LA FIN DE LISTE NI LA BONNE SIGNATURE (LOT 6K : LA FIN D'ABORD, PCB( NO_PROG ) N'EXISTE PAS)
```


`DECLARE_TSK` :

`src/impl_sys/kalinda-noyau-impl.adb`, ligne 533 après le lot 6j. **Ancre :** `begin (celui de DECLARE_TSK)`

Bloc à remplacer :
```ada
begin                                                        --| MICRO-NOYAU NE LA COMMUTE PAS
```
Bloc à insérer :
```ada
begin                                                        --| MICRO-NOYAU NE LA COMMUTE PAS
  if P = NO_PROG then                                        --| LOT 6K : SANS PROGRAMME, PAS DE TACHE (PCB( NO_PROG )
    DISPOSE_TSK( T );                                        --| LEVAIT CONSTRAINT_ERROR, LE BLOC DE TACHE PRIS)
    return NO_TSK;
  end if;
```


### `src/finder/finder_code-lists.adb`

Un commentaire seulement : le traite-exceptions de `ENREGISTRE_MEMOIRE` rattrapait déjà `USE_ERROR`.

`src/finder/finder_code-lists.adb`, ligne 2174 après le lot 6j. **Ancre :** `when IO_EXCEPTIONS.NAME_ERROR ... => null; (avant end ENREGISTRE_MEMOIRE;)`

Bloc à remplacer :
```ada
  when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR => null;  --| APPLICATION DISPARUE OU ILLISIBLE
```
Bloc à insérer :
```ada
  when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR => null;  --| APPLICATION DISPARUE OU ILLISIBLE ; LOT 6K : OU EN COURS (USE_ERROR)
```


`LANCE_APPLICATION` (`finder_code.adb`) n'est pas touchée : son traite-exceptions autour de `LAUNCH` (`NAME_ERROR`, `USE_ERROR`, `END_ERROR`) ne sert plus, il ne gêne pas.

### `src/impl_sys/kalinda-segment_loader-impl.adb`

En entier dans `KALINDA_LOT_6K_MODULE.md`. Ce qui change, dans l'ordre du texte :
- l'en-tête : un paragraphe « LOT 6K » ;
- `FERME_TOUT` (nouvelle), avant la tâche ;
- `task body PROGRAMME` : toute exception à l'ouverture de la partie ressources est rattrapée ; `FERME_TOUT` à la place du bloc qui retirait les fenêtres et fermait la partie ressources ; un traite-exceptions pour toute la tâche ;
- `CHEMIN_HOTE` : chaîne bornée, fichier refermé ;
- `MEME_NOM` (nouvelle) et `LIS_TAILLE` ;
- `LAUNCH` : `RENONCE` remplace `LIBERE_DEMANDE` ; les étapes sont les mêmes, les abandons passent tous par `RENONCE` ; un traite-exceptions pour toute la fonction ;
- `EXIT_TO_SHELL` ;
- `SET_APP_MEMORY_SIZE`.

`QUITTE`, `SET_APP_FILES`, `COUNT_APP_FILES`, `GET_APP_FILES`, `CLR_APP_FILES`, `APP_MEMORY_SIZE`, `SET_FRONT_PROGRAM`, `GET_EXITED` et `CANCEL_SHUTDOWN` ne changent pas.

### Le banc et les scripts

- `src/essais/banc_chargeur.ads`, `banc_chargeur.adb`, `essai_chargeur.adb` : le banc (nouveaux) ;
- `src/essais/eprouvette_corps.ads`, `eprouvette_corps.adb`, `eprouvette_a.adb` à `eprouvette_i.adb` : les applications d'essai (nouveaux) ;
- `scripts/essai_chargeur.sh` : construit le banc et les éprouvettes, les pose, joue les scènes (nouveau) ;
- `scripts/essai_x11.sh` : le scénario `lancements` (le quarante et unième) ;
- `.gitignore` : `essai_chargeur_x86_64_X11`.

### `doc/KALINDA_APPLICATIONS.md`

Dans le patch : la fin d'une application (ce que le Segment Loader rend, `EXIT_TO_SHELL` et `when others`), et deux limites (huit programmes, la taille mémoire d'une application qui tourne).

La suite : `KALINDA_LOT_6K_MODULE.md` (le module), `KALINDA_LOT_6K_BANC.md` (les essais et les points à valider).
