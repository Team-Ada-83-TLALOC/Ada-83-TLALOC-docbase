# KALINDA — Lot 6k, suite : l'alerte du Bureau, et les réponses aux points à valider

Base : lot 6k. Patch : `KALINDA_LOT_6K_SUITE.patch` (`git diff -M --binary lot6k lot6k_suite`), 4 fichiers (+34 / −4 lignes). Il s'applique après `KALINDA_LOT_6K.patch`, depuis la racine du dépôt (`git apply`). `finder_code.adb` et `finder_code-lists.adb` sont en CRLF. Seul le Bureau change : les applications ne sont pas à reconstruire pour cette suite.

Les numéros de ligne se rapportent à l'état après le lot 6k. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture.

## Les réponses de Vincent (8 décembre 2026) aux points 6k.9

| Point | Réponse | Suite |
|---|---|---|
| 1. `FILES.CLOSE_FILES_OF` visible des applications | on la laisse ainsi | rien à faire |
| 3. `LAUNCH` rend `LOAD_FAILED` pour un fichier absent | d'accord | rien à faire |
| 4. Le Bureau ne dit rien quand la taille mémoire d'une application qui tourne est refusée | **une alerte** | ce texte |

Les points 2 et 5 à 8 du lot 6k, et les neuf points du lot 6j (6j.14), restent à valider.

## L'alerte

Quand on ferme la fenêtre d'informations d'une application après y avoir tapé une autre taille mémoire, le Bureau appelle `SET_APP_MEMORY_SIZE`. Depuis le lot 6k elle lève `USE_ERROR` si l'application tourne, et le Bureau la rattrapait sans rien dire. Il dit maintenant : « La taille mémoire de "Bonjour" ne peut pas être changée tant que l'application est ouverte. »

Trois choix à connaître :
- **l'alerte vient après l'événement**, comme celle du document sans application (`SIGNALE_ORPHELIN`) : `ENREGISTRE_MEMOIRE` est appelée pendant la fermeture d'une fenêtre, ou pendant celle d'une liste ; elle note seulement le refus (`TAILLE_REFUSEE`, `NOM_REFUSE`), et la boucle des événements montre l'alerte une fois l'événement traité ;
- **`USE_ERROR` n'est une alerte que si l'application est au menu des programmes** (`GLOBALES.PROGRAMMES`). Elle peut aussi venir d'un volume plein : ce cas reste ignoré, comme avant ;
- le Bureau reconnaît l'application par son nom seul, sans le dossier : deux applications de même nom dans deux dossiers, dont une tourne, et un volume plein au moment de changer la taille de l'autre, donneraient cette alerte à tort.

### `src/finder/finder_code.adb`

Les deux variables, après celles du document sans application :

`src/finder/finder_code.adb`, ligne 497 après le lot 6k. **Ancre :** `NOM_ORPHELIN : FILNAM;`

Bloc à remplacer :
```ada
  NOM_ORPHELIN                          : FILNAM;            --| ALERTE APRES LE TRAITEMENT DE L'EVENEMENT
```
Bloc à insérer :
```ada
  NOM_ORPHELIN                          : FILNAM;            --| ALERTE APRES LE TRAITEMENT DE L'EVENEMENT
  TAILLE_REFUSEE              : BOOLEAN           := FALSE;  --| LOT 6K : LA TAILLE MEMOIRE D'UNE APPLICATION QUI TOURNE
  NOM_REFUSE                            : FILNAM;            --| N'A PAS ETE CHANGEE : ALERTE APRES L'EVENEMENT
```


La procédure, après `SIGNALE_ORPHELIN` :

`src/finder/finder_code.adb`, ligne 2097 après le lot 6k. **Ancre :** `end SIGNALE_ORPHELIN;`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  procedure SIGNALE_TAILLE_REFUSEE is                        --| LOT 6K : SET_APP_MEMORY_SIZE REFUSE DE CHANGER LA TAILLE
    NOM                       : constant STRING             := NOM_REFUSE.S( 1 .. NATURAL( NOM_REFUSE.LEN ) );  --| D'UN PROGRAMME EN COURS ; LE BUREAU NE DISAIT RIEN
  begin
    TAILLE_REFUSEE := FALSE;
    DIALOGS.PARAM_TEXT( "La taille m" & E_AIGU & "moire de """ & NOM & """ ne peut pas " & E_CIRC & "tre chang" & E_AIGU
                        & "e tant que l'application est ouverte." );
    declare
      INUTILE       : DIALOGS.ITEM_ID             := DIALOGS.STOP_ALERT( -1 );
    begin
      null;
    end;
  end SIGNALE_TAILLE_REFUSEE;

```


Dans la boucle des événements, après le lancement ou l'alerte du document sans application :

`src/finder/finder_code.adb`, ligne 2340 après le lot 6k. **Ancre :** `end if; (celui qui suit l'appel de SIGNALE_ORPHELIN, dans la boucle des événements)`

Bloc à remplacer :
```ada
      end if;
```
Bloc à insérer :
```ada
      end if;
      if TAILLE_REFUSEE then                                 --| LOT 6K : UNE TAILLE MEMOIRE REFUSEE PENDANT CET EVENEMENT
        SIGNALE_TAILLE_REFUSEE;
      end if;
```


### `src/finder/finder_code-lists.adb`

Dans `ENREGISTRE_MEMOIRE`. Le commentaire que le lot 6k avait ajouté au traite-exceptions de la fin est retiré : `USE_ERROR` pour un programme en cours n'y arrive plus.

`src/finder/finder_code-lists.adb`, lignes 2170–2174 après le lot 6k. **Ancre :** `SEGMENT_LOADER.SET_APP_MEMORY_SIZE( NOM, D, KO * 1024 );`

Bloc à remplacer :
```ada
      SEGMENT_LOADER.SET_APP_MEMORY_SIZE( NOM, D, KO * 1024 );
    end if;
  end;
exception
  when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR => null;  --| APPLICATION DISPARUE OU ILLISIBLE ; LOT 6K : OU EN COURS (USE_ERROR)
```
Bloc à insérer :
```ada
      begin
        SEGMENT_LOADER.SET_APP_MEMORY_SIZE( NOM, D, KO * 1024 );
      exception
        when IO_EXCEPTIONS.USE_ERROR =>                      --| LOT 6K : REFUSEE. SI L'APPLICATION TOURNE (ELLE EST
          for I in GLOBALES.PROGRAMMES'RANGE loop            --| AU MENU DES PROGRAMMES), C'EST POUR CELA : LE BUREAU
            if NOYAU."/="( GLOBALES.PROGRAMMES( I ).T, NOYAU.NO_TSK )  --| LE DIRA APRES L'EVENEMENT (SIGNALE_TAILLE_REFUSEE).
               and then GLOBALES.PROGRAMMES( I ).NOM.S( 1 .. NATURAL( GLOBALES.PROGRAMMES( I ).NOM.LEN ) ) = NOM then  --| SINON (VOLUME PLEIN...) ELLE RESTE IGNOREE, COMME AVANT
              TAILLE_REFUSEE := TRUE;
              NOM_REFUSE     := EL.LST.all.all.T( EL.IDX ).NAME;
            end if;
          end loop;
      end;
    end if;
  end;
exception
  when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR => null;  --| APPLICATION DISPARUE OU ILLISIBLE
```


### Le scénario et le guide

- `scripts/essai_x11.sh`, scénario `lancements` : après la fermeture de la fenêtre d'informations, une capture de l'alerte (`alerte`), puis Retour pour la fermer ;
- `doc/KALINDA_APPLICATIONS.md`, « Limites actuelles » : le Bureau garde l'ancienne taille « et le dit par une alerte ».

## Essais

- le scénario `lancements` : l'alerte paraît à la fermeture de la fenêtre d'informations ; après Retour, la fenêtre du volume est retracée et les informations rouvertes montrent 256 (planche `KALINDA_LOT_6K_SUITE.png`). Pendant l'alerte, le contenu de la fenêtre du volume n'est pas retracé : c'est la règle de `MODAL_DIALOG` depuis le lot 5g (les mises à jour des autres fenêtres attendent la fin du dialogue) ;
- les scénarios qui passent par `ENREGISTRE_MEMOIRE` ou par des programmes (`liasse`, `application`, `infos`, `multiprogramme`, `arret`) : même fin qu'au lot 6k, aucune exception du Bureau ; 6, 2, 3 et 8 de leurs captures diffèrent de celles du lot 6k : les mêmes nombres qu'entre le lot 6j et le lot 6k, où c'étaient les dates et l'heure (la date a changé entre les deux séries ; je ne les ai pas regardées une à une) ;
- le banc `essai_chargeur.sh` : 17 scènes, aucun échec (le système n'est pas touché) ;
- le patch appliqué sur une copie du lot 6k donne l'arbre des essais, et le système s'y construit.

**La régression complète n'a pas été rejouée** pour cette suite : seul le Bureau change, sur un chemin que ces scénarios couvrent.
