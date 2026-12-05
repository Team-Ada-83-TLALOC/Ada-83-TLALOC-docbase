# KALINDA — Lot 5f : refuser l'arrêt, les dossiers et les listes suivent le catalogue, le volume d'une application protégé

Base : lot 5e. Patch : `KALINDA_LOT_5F.patch` (`git diff -M lot5e lot5f`), 20 fichiers (+661 / −81 lignes), dont un fichier nouveau : l'application d'essai `src/appli/dossiers.adb`, donnée en entier à la fin.

Les numéros de ligne se rapportent à l'état après le lot 5e. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Sont seulement dans le patch :
- `scripts/essai_x11.sh` : nouveaux scénarios `dossiers`, `liste`, `occupe` et `refus` ; dans `barres`, la touche I tapée dans Bonjour, qui ignore alors la demande de fin, comme avant ;
- `doc/KALINDA_APPLICATIONS.md` : `CANCEL_SHUTDOWN`, Éteindre un par un, les listes de Standard File relues, le volume d'une application protégé, les dialogues dans une application.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_5F.patch`. S'il bute sur un fichier, voyez d'abord ses fins de ligne : celles du dépôt sont CRLF pour la plupart des sources (`sed -i 's/\r*$/\r/' fichier` les rétablit).

## Objet

Les quatre points restés ouverts au lot 5e, et sept défauts trouvés en les traitant.

| | Lot 5e | Lot 5f |
|---|---|---|
| Dossier ouvert détruit par un programme | gardait sa fenêtre | la fenêtre se ferme ; déplacé ailleurs, de même ; **renommé**, l'icône et le titre suivent |
| Standard File, fichier créé par un autre programme | non vu pendant le dialogue | les listes sont **relues** à chaque changement du catalogue, Bureau compris ; défilement et choix gardés |
| Volume d'une application qui tourne | le Bureau l'éjectait | **refusé** avec une alerte : Éjecter, Corbeille, Initialiser ; Standard File n'éjecte le volume d'aucun programme |
| Refuser l'arrêt | impossible | `SEGMENT_LOADER.CANCEL_SHUTDOWN` ; Éteindre interroge les programmes **un par un**, chacun devant ; pas d'alerte « forcer » pendant un dialogue |
| `GET_F_INFO`, `SET_F_INFO` | élément absent : l'exception interne du B-arbre s'échappait | `NAME_ERROR`, comme `GET_CAT_INFO` |
| `TRANSLATE` | dossier de départ détruit : de même | `NAME_ERROR` |
| `MODAL_DIALOG` dans une application | sans filtre : saut à l'adresse 0 | le filtre standard |
| Mise à jour d'une autre fenêtre pendant un dialogue | le dialogue était retracé sans fin, jusqu'à épuiser la zone | différée à la fin du dialogue |
| `MEMORY`, trou à la taille exacte | `CONSTRAINT_ERROR` | pas de bloc libre de taille nulle |
| TextEdit | ligne coupée après une apostrophe (« l' » / « application ») | non |
| Menu Éjecter après un refus | restait grisé | reste actif |

![Dossiers : trois fenêtres, puis Vide et Partant fermés, Ancien devenu Renomme ; Standard File relu derrière ; le volume de Bonjour refusé ; Bonjour refuse l'arrêt](KALINDA_LOT_5F.png)

## 5f.1 Refuser l'arrêt

**Le principe.** Sous MultiFinder, puis System 7, le Finder demandait leur fin aux applications **une à une**, et chacune pouvait d'abord parler à l'utilisateur : « Enregistrer les modifications ? ». Annuler arrêtait l'extinction. Le Bureau fait de même :
- il passe le programme au premier plan, puis lui donne `STOP_EVENT` ;
- quand le programme a fini, il passe au suivant ; quand il n'y en a plus, il éteint ;
- un programme qui appelle `CANCEL_SHUTDOWN` fait renoncer à éteindre ;
- au bout de cinq secondes, le Bureau propose de forcer la fin, mais pas tant que le programme est dans un dialogue modal : il interroge l'utilisateur.

Un programme est dans un dialogue tant qu'il est dans `MODAL_DIALOG`, alertes comprises (`EN_DIALOGUE`, un compteur, dans ses globales). La demande de fin ne lui est pas rendue pendant ce temps : la boucle du dialogue l'aurait prise et perdue. Elle attend qu'il en sorte.

### Les globales

`src/hide/globales.ads`, ligne 54 après le lot 5e. **Ancre :** `--| ALORS SES FENETRES OUVERTES`

Bloc à remplacer :
```ada
                                                             --| ALORS SES FENETRES OUVERTES
```
Bloc à insérer :
```ada
                                                             --| ALORS SES FENETRES OUVERTES
  VERSION_CATALOGUE_TOUS      : NATURAL           := 0;      --| LOT 5F : CHANGE A CHAQUE CHANGEMENT DU CATALOGUE,
                                                             --| BUREAU COMPRIS : STANDARD FILE RELIT ALORS SES
                                                             --| LISTES
  ARRET_REFUSE                : BOOLEAN           := FALSE;  --| LOT 5F : LE PROGRAMME A QUI LE BUREAU DEMANDE SA FIN
                                                             --| (ETEINDRE) LA REFUSE (CANCEL_SHUTDOWN) : LE BUREAU
                                                             --| RENONCE A ETEINDRE
```

`src/hide/globales.ads`, lignes 93–94 après le lot 5e. **Ancre :** `VOL_PROGRAMME : FILES.VOLUME := FILES.NO_VOLUME;`

Bloc à remplacer :
```ada
    VOL_PROGRAMME             : FILES.VOLUME      := FILES.NO_VOLUME;  --| LOT 5E : LE VOLUME DU FICHIER DU PROGRAMME (SA PARTIE
                                                             --| RESSOURCES Y EST OUVERTE : STANDARD FILE NE L'EJECTE PAS)
```
Bloc à insérer :
```ada
                                VOL_PROGRAMME     : FILES.VOLUME      := FILES.NO_VOLUME;  --| LOT 5E : LE VOLUME DU FICHIER DU PROGRAMME (SA PARTIE
                                                             --| RESSOURCES Y EST OUVERTE : ON NE L'EJECTE PAS)
                                EN_DIALOGUE       : NATURAL := 0;  --| LOT 5F : DANS MODAL_DIALOG (IMBRICATIONS) : LA DEMANDE
                                                             --| DE FIN ATTEND LA FIN DU DIALOGUE, ET LE BUREAU NE
                                                             --| COMPTE PAS CE TEMPS DANS SON ATTENTE (IL PARLE A
                                                             --| L'UTILISATEUR)
```


Les quatre agrégats des globales de programme reçoivent le champ.

`src/impl_sys/kalinda-noyau-impl.adb`, ligne 43 après le lot 5e. **Ancre :** `SYSTEM_GLOBS : VOL_PROGRAMME => FILES.NO_VOLUME`

Bloc à remplacer :
```ada
                                        VOL_PROGRAMME       => FILES.NO_VOLUME
```
Bloc à insérer :
```ada
                                        VOL_PROGRAMME       => FILES.NO_VOLUME,
                                        EN_DIALOGUE         => 0  --| LOT 5F
```

`src/finder/finder_code.adb`, ligne 48 après le lot 5e. **Ancre :** `FINDER_GLOBS : VOL_PROGRAMME => FILES.NO_VOLUME`

Bloc à remplacer :
```ada
                              VOL_PROGRAMME       => FILES.NO_VOLUME
```
Bloc à insérer :
```ada
                              VOL_PROGRAMME       => FILES.NO_VOLUME,
                              EN_DIALOGUE         => 0       --| LOT 5F
```

`src/ide/ide_code.adb`, ligne 54 après le lot 5e. **Ancre :** `les globales de l'IDE : VOL_PROGRAMME => FILES.NO_VOLUME`

Bloc à remplacer :
```ada
                              VOL_PROGRAMME       => FILES.NO_VOLUME
```
Bloc à insérer :
```ada
                              VOL_PROGRAMME       => FILES.NO_VOLUME,
                              EN_DIALOGUE         => 0       --| LOT 5F
```

`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 405 après le lot 5e. **Ancre :** `les globales du programme lance : VOL_PROGRAMME => FILES.PARVOL( FROM_FOLDER )`

Bloc à remplacer :
```ada
          VOL_PROGRAMME       => FILES.PARVOL( FROM_FOLDER )
```
Bloc à insérer :
```ada
          VOL_PROGRAMME       => FILES.PARVOL( FROM_FOLDER ),
          EN_DIALOGUE         => 0
```


### `CANCEL_SHUTDOWN`, entrée 10 du Segment Loader

`src/api/kalinda.ads`, ligne 1987 après le lot 5e. **Ancre :** `--| (ZONE, BLOCS, BIBLIOTHEQUE) ; RESULT DIT COMMENT IL A FINI`

Bloc à remplacer :
```ada
                                                             --| (ZONE, BLOCS, BIBLIOTHEQUE) ; RESULT DIT COMMENT IL A FINI
```
Bloc à insérer :
```ada
                                                             --| (ZONE, BLOCS, BIBLIOTHEQUE) ; RESULT DIT COMMENT IL A FINI
  procedure CANCEL_SHUTDOWN;                                 --| LOT 5F : APPELEE SUR STOP_EVENT PAR UN PROGRAMME QUI
                                                             --| NE SE TERMINE PAS (L'UTILISATEUR A ANNULE) : LE
                                                             --| BUREAU RENONCE A ETEINDRE ; SANS EFFET HORS D'UN
                                                             --| ETEINDRE
```

`src/api_bdy/kalinda-segment_loader.adb`, ligne 9 après le lot 5e. **Ancre :** `subtype SEGMENT_LOADER_TOC is DISPATCH.TOC ( 0..9 );`

Bloc à remplacer :
```ada
  subtype SEGMENT_LOADER_TOC  is DISPATCH.TOC ( 0..9 );      --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE SEGMENT_LOADER
```
Bloc à insérer :
```ada
  subtype SEGMENT_LOADER_TOC  is DISPATCH.TOC ( 0..10 );     --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE SEGMENT_LOADER
```

`src/api_bdy/kalinda-segment_loader.adb`, ligne 147 après le lot 5e. **Ancre :** `pragma INLINE( GET_EXITED ); (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

--______________________________________________________________________________________________________________________

procedure CANCEL_SHUTDOWN is

  JMP_TBL : SEGMENT_LOADER_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_SEG_LOAD );

  procedure JMP_CANCEL_SHUTDOWN;
  pragma INTERFACE ( ADA, JMP_CANCEL_SHUTDOWN ); for JMP_CANCEL_SHUTDOWN use at JMP_TBL( 10 );

begin JMP_CANCEL_SHUTDOWN; end CANCEL_SHUTDOWN;
pragma INLINE( CANCEL_SHUTDOWN );


```

`src/impl_sys/kalinda-segment_loader-impl.adb`, lignes 43–45 après le lot 5e. **Ancre :** `procedure GET_EXITED ( NAME :out FILNAM; RESULT :out LAUNCH_RESULT; FOUND :out BOOLEAN );`

Bloc à remplacer :
```ada
  procedure GET_EXITED                  ( NAME :out FILNAM; RESULT :out LAUNCH_RESULT; FOUND :out BOOLEAN );  --| (9)

  SEGMENT_LOADER_TOC                    : constant DISPATCH.TOC ( 0..9 ) := (  --| TABLE DE SAUT
```
Bloc à insérer :
```ada
  procedure GET_EXITED                  ( NAME :out FILNAM; RESULT :out LAUNCH_RESULT; FOUND :out BOOLEAN );  --| (9)
  procedure CANCEL_SHUTDOWN;                                 --| (10) LOT 5F

  SEGMENT_LOADER_TOC                    : constant DISPATCH.TOC ( 0..10 ) := (  --| TABLE DE SAUT
```

`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 50 après le lot 5e. **Ancre :** `SET_FRONT_PROGRAM'ADDRESS, GET_EXITED'ADDRESS`

Bloc à remplacer :
```ada
                                          SET_FRONT_PROGRAM'ADDRESS,  GET_EXITED'ADDRESS
```
Bloc à insérer :
```ada
                                          SET_FRONT_PROGRAM'ADDRESS,  GET_EXITED'ADDRESS,
                                          CANCEL_SHUTDOWN'ADDRESS
```

`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 634 après le lot 5e. **Ancre :** `end GET_EXITED; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

--______________________________________________________________________________________________________________________
                                                             --| (10)
          procedure           CANCEL_SHUTDOWN               is  --| LOT 5F. LE PROGRAMME A RECU STOP_EVENT (ETEINDRE) ET
                                                             --| REFUSE DE SE TERMINER : L'UTILISATEUR A ANNULE SA
begin                                                        --| QUESTION ("ENREGISTRER ?"...). LE BUREAU RENONCE A
  GLOBALES.ARRET_REFUSE := TRUE;                             --| ETEINDRE ; HORS D'UN ETEINDRE, L'APPEL EST SANS EFFET
end       CANCEL_SHUTDOWN;


```


### Le dialogue et la demande de fin

`MODAL_DIALOG` compte les dialogues imbriqués. Une exception qui le traverse, comme la fin imposée par `EXIT_TO_SHELL`, décompte aussi. Les blocs de 5f.5 complètent cette procédure.

`src/impl_sys/kalinda-dialogs-impl.adb`, ligne 3 après le lot 5e. **Ancre :** `with KALINDA, ASM_CODE;`

Bloc à remplacer :
```ada
with KALINDA, ASM_CODE;
```
Bloc à insérer :
```ada
with KALINDA, ASM_CODE;
with GLOBALES;
```

`src/impl_sys/kalinda-dialogs-impl.adb`, lignes 437–438 après le lot 5e. **Ancre :** `FILTER : ADDRESS := FILTER_PROC;`

Bloc à remplacer :
```ada
  FILTER            : ADDRESS           := FILTER_PROC;      --| ADRESSE DE LA PROCEDURE DE FILTRAGE
begin
```
Bloc à insérer :
```ada
  FILTER            : ADDRESS           := FILTER_PROC;      --| ADRESSE DE LA PROCEDURE DE FILTRAGE
  G                 : constant GLOBALES.APROG_TASK_GLOBS    := GLOBALES.GLOBS( NOYAU.GADR( NOYAU.CUR_TSK ) );  --| LOT 5F : LE PROGRAMME EST DANS UN DIALOGUE (EN_DIALOGUE) :
                                                             --| LA DEMANDE DE FIN DU BUREAU ATTEND QU'IL EN SORTE, ET
                                                             --| LE TEMPS PASSE A REPONDRE NE COMPTE PAS DANS L'ATTENTE
  AUTRES  : array ( 1 .. 8 ) of WINDOW;                      --| LOT 5F : LES AUTRES FENETRES DU PROGRAMME A METTRE A
  NB_AUTRES         : NATURAL           := 0;                --| JOUR PENDANT LE DIALOGUE, QUE LE FILTRE N'A PAS TRACEES :
  function TO_WINDOW          is new UNCHECKED_CONVERSION ( MEMORY.HDL, WINDOW );  --| LEUR MISE A JOUR EST ACQUITTEE (SANS QUOI L'EVENEMENT
                                                             --| REVENAIT SANS FIN), PUIS DEMANDEE DE NOUVEAU A LA FIN,
                                                             --| COMME LE FAIT STANDARD FILE (AUTRE_FENETRE)
  procedure NOTE_AUTRE ( W :WINDOW ) is
  begin
    if W = NO_WINDOW then                                    --| LE FOND DU BUREAU (MISE A JOUR SANS FENETRE) : RIEN
      return;                                                --| A DIFFERER
    end if;
    BEGIN_UPDATE( W );
    END_UPDATE( W );
    for I in 1 .. NB_AUTRES loop
      if AUTRES( I ) = W then
        return;
      end if;
    end loop;
    if NB_AUTRES < AUTRES'LAST then
      NB_AUTRES := NB_AUTRES + 1;
      AUTRES( NB_AUTRES ) := W;
    end if;
  end NOTE_AUTRE;

  procedure RETRACE_AUTRES is
    SAUVE : constant GRAF_PORT          := GET_PORT;
  begin
    for I in 1 .. NB_AUTRES loop
      SET_PORT( PORT_OF( AUTRES( I ) ) );
      INVAL_RECT( GET_PORT.all.all.O.PORT_RECT );
    end loop;
    SET_PORT( SAUVE );
  end RETRACE_AUTRES;

begin
  if FILTER = NULL_ADDRESS then                              --| LOT 5F : SANS FILTRE, LE FILTRE STANDARD (INSIDE
    FILTER := STD_FILTER_PROC;                               --| MACINTOSH : filterProc NIL). DANS UNE APPLICATION, LA
  end if;                                                    --| VALEUR PAR DEFAUT EST SA PROPRE COPIE DE STD_FILTER_PROC,
                                                             --| JAMAIS INITIALISEE : NULLE, ELLE FAISAIT SAUTER A 0
  G.all.EN_DIALOGUE := G.all.EN_DIALOGUE + 1;
```

`src/impl_sys/kalinda-dialogs-impl.adb`, lignes 459–460 après le lot 5e. **Ancre :** `fin de MODAL_DIALOG : end loop; return I_HIT;`

Bloc à remplacer :
```ada
  end loop;
  return I_HIT;
```
Bloc à insérer :
```ada
  end loop;
  G.all.EN_DIALOGUE := G.all.EN_DIALOGUE - 1;
  RETRACE_AUTRES;
  return I_HIT;
exception
  when others =>                                             --| FIN IMPOSEE (EXIT_TO_SHELL), EXCEPTION DU FILTRE
    G.all.EN_DIALOGUE := G.all.EN_DIALOGUE - 1;
    RETRACE_AUTRES;
    raise;
```


`src/impl_sys/kalinda-events-impl.adb`, ligne 413 après le lot 5e. **Ancre :** `elsif G.all.ARRET_DEMANDE and then STOP_EVENT / M then`

Bloc à remplacer :
```ada
    elsif G.all.ARRET_DEMANDE and then STOP_EVENT / M then   --| LOT 5B : LA DEMANDE DE FIN (LE "QUIT" QUE
```
Bloc à insérer :
```ada
                                                             --| LOT 5F : PAS DANS UN DIALOGUE MODAL, OU ELLE SERAIT PERDUE :
                                                             --| ELLE ATTEND QU'IL SE TERMINE
    elsif G.all.ARRET_DEMANDE and then G.all.EN_DIALOGUE = 0 and then STOP_EVENT / M then  --| LOT 5B : LA DEMANDE DE FIN (LE "QUIT" QUE
```


### Le Bureau

`ARRET_DE` est le programme interrogé. `TRAITE_CMD_ETEINDRE` ne fait plus que lancer la suite ; `VERIFIE_ARRET` la conduit, après chaque événement du Bureau.

`src/finder/finder_code.adb`, ligne 479 après le lot 5e. **Ancre :** `ATTENTE_ARRET : constant DURATION := 5.0;`

Bloc à remplacer :
```ada
  ATTENTE_ARRET                         : constant DURATION := 5.0;
```
Bloc à insérer :
```ada
  ATTENTE_ARRET                         : constant DURATION := 5.0;
  ARRET_DE                              : NOYAU.TSK                   := NOYAU.NO_TSK;  --| LOT 5F : LE PROGRAMME A QUI LA FIN EST DEMANDEE
```

`src/finder/finder_code-cleanup_cmds.adb`, lignes 227–234 après le lot 5e. **Ancre :** `TRAITE_CMD_ETEINDRE : for I in GLOBALES.PROGRAMMES'RANGE loop`

Bloc à remplacer :
```ada
  for I in GLOBALES.PROGRAMMES'RANGE loop                    --| LOT 5B : DES PROGRAMMES TOURNENT ENCORE : LEUR
    if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK then       --| FIN LEUR EST DEMANDEE (STOP_EVENT) ; LE BUREAU
      GLOBALES.GLOBS( GADR( GLOBALES.PROGRAMMES( I ).T ) ).all.ARRET_DEMANDE := TRUE;  --| ATTEND QU'ILS AIENT FINI (VERIFIE_ARRET) ET
      ARRET_EN_ATTENTE := TRUE;                              --| ETEINDRA ALORS
    end if;
  end loop;
  if ARRET_EN_ATTENTE then
    DEBUT_ATTENTE := CALENDAR.CLOCK;
```
Bloc à insérer :
```ada
  if ARRET_EN_ATTENTE then                                   --| LOT 5F : DEJA EN COURS (LE MENU CHOISI DE NOUVEAU)
    return;
  end if;
  for I in GLOBALES.PROGRAMMES'RANGE loop                    --| LOT 5B, 5F : DES PROGRAMMES TOURNENT ENCORE : LE
    if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK then       --| BUREAU LEUR DEMANDE LEUR FIN UN PAR UN, CHACUN
      ARRET_EN_ATTENTE := TRUE;                              --| PASSANT DEVANT (VERIFIE_ARRET), ET ETEINDRA QUAND
    end if;                                                  --| IL N'Y EN AURA PLUS
  end loop;
  if ARRET_EN_ATTENTE then
    ARRET_DE              := NOYAU.NO_TSK;
    GLOBALES.ARRET_REFUSE := FALSE;
    DEBUT_ATTENTE         := CALENDAR.CLOCK;
```

`src/finder/finder_code.adb`, lignes 1956–1989 après le lot 5e (34 lignes, voir le patch). **Ancre :** `procedure VERIFIE_ARRET is`

Bloc à insérer à la place :
```ada
  procedure VERIFIE_ARRET is                                 --| LOT 5B, 5F : ETEINDRE DEMANDE LEUR FIN AUX PROGRAMMES
    use CALENDAR;                                            --| UN PAR UN (STOP_EVENT), CHACUN PASSANT D'ABORD DEVANT,
    SUIVANT         : NATURAL := 0;                          --| COMME LE QUIT DE MULTIFINDER : IL PEUT POSER SA
    ITEM  : DIALOGS.ITEM_NUM;                                --| QUESTION ("ENREGISTRER ?"). QUAND IL N'Y EN A PLUS,
    DLG             : DIALOGS.DIALOG;                        --| L'ARRET SE FAIT. UN REFUS (CANCEL_SHUTDOWN) FAIT
                                                             --| RENONCER A ETEINDRE. UN PROGRAMME QUI NE FINIT PAS
    procedure RENONCE is                                     --| APRES ATTENTE_ARRET, HORS D'UN DIALOGUE, EST NOMME :
    begin                                                    --| OK IMPOSE SA FIN, ANNULER RENONCE A ETEINDRE
      for I in GLOBALES.PROGRAMMES'RANGE loop
        if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK then
          GLOBALES.GLOBS( GADR( GLOBALES.PROGRAMMES( I ).T ) ).all.ARRET_DEMANDE := FALSE;
        end if;
      end loop;
      ARRET_EN_ATTENTE      := FALSE;
      ARRET_DE              := NOYAU.NO_TSK;
      GLOBALES.ARRET_REFUSE := FALSE;
    end RENONCE;

    function FICHE_DE ( T :NOYAU.TSK ) return NATURAL is     --| LE PROGRAMME DE LA TACHE T S'IL TOURNE ENCORE, SINON 0
    begin
      for I in GLOBALES.PROGRAMMES'RANGE loop
        if GLOBALES.PROGRAMMES( I ).T = T then
          return I;
        end if;
      end loop;
      return 0;
    end FICHE_DE;

  begin
    if GLOBALES.ARRET_REFUSE then                            --| LE PROGRAMME INTERROGE REFUSE : IL RESTE DEVANT
      RENONCE;
      return;
    end if;
    if ARRET_DE = NOYAU.NO_TSK or else FICHE_DE( ARRET_DE ) = 0 then  --| LE PREMIER, OU LE PROGRAMME INTERROGE A FINI : AU
      for I in GLOBALES.PROGRAMMES'RANGE loop                --| SUIVANT
        if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK then
          SUIVANT := I;
          exit;
        end if;
      end loop;
      if SUIVANT = 0 then
        ARRET_EN_ATTENTE := FALSE;
        ARRET_DE         := NOYAU.NO_TSK;
        CLEANUP_CMDS.TRAITE_CMD_ETEINDRE;
      else
        ARRET_DE := GLOBALES.PROGRAMMES( SUIVANT ).T;
        SEGMENT_LOADER.SET_FRONT_PROGRAM( ARRET_DE );        --| DEVANT, POUR POUVOIR S'ADRESSER A L'UTILISATEUR
        GLOBALES.GLOBS( GADR( ARRET_DE ) ).all.ARRET_DEMANDE := TRUE;
        DEBUT_ATTENTE := CALENDAR.CLOCK;
      end if;
    elsif GLOBALES.GLOBS( GADR( ARRET_DE ) ).all.EN_DIALOGUE > 0 then  --| IL INTERROGE L'UTILISATEUR (OU UN DIALOGUE ETAIT DEJA
      DEBUT_ATTENTE := CALENDAR.CLOCK;                       --| OUVERT : LA DEMANDE ATTEND) : CE TEMPS NE COMPTE PAS
    elsif CALENDAR.CLOCK - DEBUT_ATTENTE > ATTENTE_ARRET then
      declare
        P           : constant NATURAL  := FICHE_DE( ARRET_DE );
      begin
        SEGMENT_LOADER.SET_FRONT_PROGRAM( GLOBALES.FINDER_TSK );  --| LE BUREAU DEVANT POUR SA QUESTION
        DIALOGS.PARAM_TEXT( GLOBALES.PROGRAMMES( P ).NOM.S( 1 .. NATURAL( GLOBALES.PROGRAMMES( P ).NOM.LEN ) )
                            & " ne s'est pas termin" & E_AIGU & ". OK : forcer sa fin. Annuler : ne pas " & E_AIGU & "teindre." );
        SET_PORT( GET_W_MGR_PORT );
        DLG := DIALOGS.GET_NEW_DIALOG( -2 );
        DIALOGS.DRAW_DIALOG( DLG );
        PLOT_ICON( ( (H=> 20, V=> 10), (H=> 52, V=> 42) ), GET_ICON( TOOL_UTILS.CAUTION_ICON_ID ) );
        ITEM := DIALOGS.MODAL_DIALOG( DLG );
        DIALOGS.DISPOSE_DIALOG( DLG );
      end;
      if DIALOGS."="( ITEM, DIALOGS.OK ) and then FICHE_DE( ARRET_DE ) /= 0 then
        GLOBALES.GLOBS( GADR( ARRET_DE ) ).all.FIN_FORCEE := TRUE;  --| A SON PROCHAIN GET_NEXT_EVENT
        DEBUT_ATTENTE := CALENDAR.CLOCK;
      elsif not DIALOGS."="( ITEM, DIALOGS.OK ) then
        RENONCE;
      end if;
```

`src/finder/finder_code.adb`, ligne 2248 après le lot 5e. **Ancre :** `dans la boucle : if ARRET_EN_ATTENTE then VERIFIE_ARRET;`

Bloc à remplacer :
```ada
        VERIFIE_ARRET;
```
Bloc à insérer :
```ada
        VERIFIE_ARRET;
      else
        GLOBALES.ARRET_REFUSE := FALSE;                      --| LOT 5F : UN REFUS HORS D'UN ETEINDRE EST SANS EFFET
```


### Bonjour

Bonjour pose la question avec l'alerte −2 (OK, Annuler), comme le ferait une application qui a un document à enregistrer. La touche I lui fait ignorer la demande, ce qui garde l'essai de la fin imposée (scénario `barres`).

`src/appli/bonjour.adb`, lignes 14–17 après le lot 5e. **Ancre :** `-- DU BUREAU (STOP_EVENT, ETEINDRE) EST VOLONTAIREMENT IGNOREE : LE BUREAU DOIT ALORS IMPO`

Bloc à remplacer :
```ada
--        DU BUREAU (STOP_EVENT, ETEINDRE) EST VOLONTAIREMENT IGNOREE : LE BUREAU DOIT ALORS IMPOSER SA FIN, COMME POUR
--        UNE APPLICATION ECRITE AVANT LE LOT 5B. UNE APPLICATION ORDINAIRE SE TERMINE SUR STOP_EVENT (VOIR HORLOGE).
--        LOT 5D : FICHIER, OUVRIR... (SF_GET_FILE, DOCUMENTS TEXT) ET ENREGISTRER SOUS... (SF_PUT_FILE) : LA LIGNE
--        DU DOCUMENT (OU UNE LIGNE DE SALUTATION) EST ECRITE DANS UN DOCUMENT TEXT DE BONJOUR (CREATEUR BJOR).
```
Bloc à insérer :
```ada
--        DU BUREAU (STOP_EVENT, ETEINDRE) ETAIT VOLONTAIREMENT IGNOREE : LE BUREAU DEVAIT ALORS IMPOSER SA FIN, COMME POUR
--        UNE APPLICATION ECRITE AVANT LE LOT 5B. UNE APPLICATION ORDINAIRE SE TERMINE SUR STOP_EVENT (VOIR HORLOGE).
--        LOT 5D : FICHIER, OUVRIR... (SF_GET_FILE, DOCUMENTS TEXT) ET ENREGISTRER SOUS... (SF_PUT_FILE) : LA LIGNE
--        DU DOCUMENT (OU UNE LIGNE DE SALUTATION) EST ECRITE DANS UN DOCUMENT TEXT DE BONJOUR (CREATEUR BJOR).
--        LOT 5F : A LA DEMANDE DE FIN DU BUREAU, BONJOUR DEMANDE CONFIRMATION, COMME UNE APPLICATION QUI AURAIT UN
--        DOCUMENT A ENREGISTRER : OK, IL SE TERMINE ; ANNULER, IL RESTE ET LE BUREAU RENONCE A ETEINDRE (CANCEL_SHUTDOWN).
--        LA TOUCHE I LUI FAIT IGNORER LA DEMANDE (LE COMPORTEMENT DU LOT 5B) : LE BUREAU DOIT ALORS IMPOSER SA FIN.
```

`src/appli/bonjour.adb`, ligne 37 après le lot 5e. **Ancre :** `DOC_LONGUEUR : NATURAL := 0;`

Bloc à remplacer :
```ada
  DOC_LONGUEUR                          : NATURAL           := 0;
```
Bloc à insérer :
```ada
  DOC_LONGUEUR                          : NATURAL           := 0;
  IGNORE_ARRET                          : BOOLEAN           := FALSE;  --| LOT 5F : TOUCHE I
```

`src/appli/bonjour.adb`, ligne 67 après le lot 5e. **Ancre :** `LIGNE( 144, "Demande de fin du Bureau : ignor" & E_AIGU & "e." );`

Bloc à remplacer :
```ada
    LIGNE( 144, "Demande de fin du Bureau : ignor" & E_AIGU & "e." );
```
Bloc à insérer :
```ada
    if IGNORE_ARRET then
      LIGNE( 144, "Demande de fin du Bureau : ignor" & E_AIGU & "e (touche I)." );
    else
      LIGNE( 144, "Demande de fin du Bureau : question (touche I)." );
    end if;
```

`src/appli/bonjour.adb`, ligne 194 après le lot 5e. **Ancre :** `end EXCEPTION_VOLONTAIRE; (les deux lignes vides qui suivent)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  procedure QUESTION_ARRET is                                --| LOT 5F : LE BUREAU DEMANDE LA FIN (ETEINDRE) ; IL
    use DIALOGS;                                             --| A MIS BONJOUR DEVANT. OK : FIN NORMALE ;
    DLG                       : DIALOG;                      --| ANNULER : BONJOUR RESTE, ET LE BUREAU RENONCE
    ITEM            : ITEM_NUM;                              --| A ETEINDRE
  begin
    PARAM_TEXT( "Bonjour va se terminer : KALINDA s'" & E_AIGU & "teint. OK : quitter. Annuler : ne pas " & E_AIGU & "teindre." );
    DLG := GET_NEW_DIALOG( -2 );
    DRAW_DIALOG( DLG );
    TOOL_UTILS.PLOT_ICON( ( ( H=> 20, V=> 10 ), ( H=> 52, V=> 42 ) ), TOOL_UTILS.GET_ICON( TOOL_UTILS.CAUTION_ICON_ID ) );
    ITEM := MODAL_DIALOG( DLG );
    DISPOSE_DIALOG( DLG );
    if ITEM = OK then
      FINI := TRUE;
    else
      CANCEL_SHUTDOWN;
      SET_PORT( PORT_OF( W ) );
    end if;
  end QUESTION_ARRET;


```

`src/appli/bonjour.adb`, ligne 265 après le lot 5e. **Ancre :** `EXCEPTION_VOLONTAIRE( E.VALUE );`

Bloc à remplacer :
```ada
        EXCEPTION_VOLONTAIRE( E.VALUE );
```
Bloc à insérer :
```ada
        EXCEPTION_VOLONTAIRE( E.VALUE );
      elsif E.VALUE mod 256 = CHARACTER'POS( 'i' ) or E.VALUE mod 256 = CHARACTER'POS( 'I' ) then
        IGNORE_ARRET := not IGNORE_ARRET;                    --| LOT 5F : REPONDRE OU NON A LA DEMANDE DE FIN
        INVAL_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
```

`src/appli/bonjour.adb`, ligne 274 après le lot 5e. **Ancre :** `when others => --| STOP_EVENT COMPRIS (VOIR L'EN-TETE)`

Bloc à remplacer :
```ada
    when others =>                                           --| STOP_EVENT COMPRIS (VOIR L'EN-TETE)
```
Bloc à insérer :
```ada
    when STOP_EVENT =>                                       --| LOT 5F : LA DEMANDE DE FIN DU BUREAU
      if not IGNORE_ARRET then
        QUESTION_ARRET;
      end if;
    when others =>
```


## 5f.2 Le Bureau suit les dossiers changés par un programme

`RELIT_FENETRES` (lot 5e) commence maintenant par fermer les **fenêtres perdues**, une par tour, puisque fermer change les listes. Une fenêtre est perdue quand son dossier n'existe plus, ou n'est plus dans le dossier où le Bureau le montre. Si elle a des fenêtres filles ouvertes, la plus profonde part la première. La relecture qui suit rend ensuite l'élément invisible dans sa liste. Un dossier ouvert resté à sa place mais **renommé** prend son nouveau nom, dans sa liste et dans le titre de sa fenêtre (`SUIT_NOM`).

`src/finder/finder_code-lists.adb`, ligne 664 après le lot 5e. **Ancre :** `end INVALIDE; (dans RELIT_FENETRES, puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

    procedure SUIT_NOM ( N :FELT_IDX ) is                    --| LOT 5F : UN DOSSIER OUVERT RENOMME PAR UN PROGRAMME
      LF  : constant FLIST    := LISTE_OUVERTE( (L, N) );    --| (FENETRE_PERDUE A DEJA FERME CEUX QUI ONT QUITTE CE
      INFO          : CATINFO;                               --| DOSSIER) : SON NOM, LE TITRE DE SA FENETRE
    begin
      if LF = null or else LF.all.all.E.FOLD = NO_FOLDER then
        return;
      end if;
      INFO := GET_CAT_INFO( ":", LF.all.all.E.FOLD );
      if INFO.NAME.S( 1 .. NATURAL( INFO.NAME.LEN ) )
         /= L.all.all.T( N ).NAME.S( 1 .. NATURAL( L.all.all.T( N ).NAME.LEN ) ) then
        INVALIDE( N );                                       --| L'ANCIEN NOM, PUIS LE NOUVEAU
        L.all.all.T( N ).NAME := INFO.NAME;
        INVALIDE( N );
        SET_W_TITLE( L.all.all.T( N ).INFO.WIN, INFO.NAME.S( 1 .. NATURAL( INFO.NAME.LEN ) ) );
        CHANGE := TRUE;
      end if;
    exception
      when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR => null;
    end SUIT_NOM;

```

`src/finder/finder_code-lists.adb`, ligne 687 après le lot 5e. **Ancre :** `passe 1 de RELIT : end; end if; end loop;`

Bloc à remplacer :
```ada
        end;
```
Bloc à insérer :
```ada
        end;
      elsif not L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) then  --| LOT 5F : UN DOSSIER OUVERT : SON NOM
        SUIT_NOM( N );
```

`src/finder/finder_code-lists.adb`, lignes 756–757 après le lot 5e. **Ancre :** `end PARCOURS; begin PARCOURS( DESKTOP_LIST );`

Bloc à remplacer :
```ada

begin
```
Bloc à insérer :
```ada

  function FENETRE_PERDUE return WINDOW is                   --| LOT 5F : LA FENETRE D'UN DOSSIER DETRUIT PAR UN
                                                             --| PROGRAMME, OU DEPLACE HORS DU DOSSIER OU LE BUREAU
    function FEUILLE ( W :WINDOW ) return WINDOW is          --| LE MONTRE ; S'IL A DES FENETRES FILLES OUVERTES, LA
      LF  : constant FLIST    := LIST_OF( W );               --| PLUS PROFONDE (ON NE FERME JAMAIS UN DOSSIER DONT
    begin                                                    --| UNE FENETRE FILLE RESTE OUVERTE)
      for N in LF.all.all.T'RANGE loop
        if not LF.all.all.T( N ).INFO.FLAGS( INVISIBLE ) and then LISTE_OUVERTE( (LF, N) ) /= null then
          return FEUILLE( LF.all.all.T( N ).INFO.WIN );
        end if;
      end loop;
      return W;
    end FEUILLE;

    function PERDU ( L, LF :FLIST ) return BOOLEAN is        --| LE DOSSIER DE LF N'EXISTE PLUS, OU N'EST PLUS DANS
      F   : constant FOLDER   := LF.all.all.E.FOLD;          --| CELUI DE L (SAUF AU NIVEAU DU BUREAU : VOLUMES ET
    begin                                                    --| ELEMENTS POSES)
      if F = NO_FOLDER or else GET_VOL_INFO( PARVOL( F ) ).FLAGS( IS_OFFLINE ) then
        return FALSE;
      end if;
      declare
        CI          : constant CATINFO  := GET_CAT_INFO( ":", F );
      begin
        null;
      end;
      return L /= DESKTOP_LIST and then L.all.all.E.FOLD /= NO_FOLDER
             and then ACCESS_FOLDER( "::", F ) /= L.all.all.E.FOLD;
    exception
      when IO_EXCEPTIONS.NAME_ERROR => return TRUE;
      when IO_EXCEPTIONS.USE_ERROR  => return FALSE;
    end PERDU;

    function DANS ( L :FLIST ) return WINDOW is
      W, R          : WINDOW;
    begin
      for N in L.all.all.T'RANGE loop
        if not L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) and then LISTE_OUVERTE( (L, N) ) /= null then
          W := L.all.all.T( N ).INFO.WIN;
          if PERDU( L, LIST_OF( W ) ) then
            return FEUILLE( W );
          end if;
          R := DANS( LIST_OF( W ) );
          if R /= NO_WINDOW then
            return R;
          end if;
        end if;
      end loop;
      return NO_WINDOW;
    end DANS;
  begin
    return DANS( DESKTOP_LIST );
  end FENETRE_PERDUE;

begin
  FERMETURES:                                                --| LOT 5F : D'ABORD FERMER LES FENETRES PERDUES, UNE
    loop                                                     --| PAR TOUR (FERMER CHANGE LES LISTES) ; LEUR ELEMENT
      declare                                                --| DEVIENT ENSUITE INVISIBLE DANS SA LISTE (RELIT)
        F : WINDOW  := FENETRE_PERDUE;
      begin
        exit FERMETURES when F = NO_WINDOW;
        EXEC_FERMETURE( F, TRUE );
      end;
    end loop FERMETURES;
```


**Deux défauts de `FILES`**, que la destruction d'un dossier a montrés. `GET_F_INFO` et `SET_F_INFO` d'un élément absent laissaient échapper `LEAFNOTFOUND`, l'exception interne du B-arbre, au lieu de `NAME_ERROR`. Le Bureau, qui ne traite que `NAME_ERROR`, s'arrêtait alors sur l'alerte « erreur système ». `TRANSLATE` faisait de même quand le dossier de départ n'existait plus, son lien remontant étant absent.

`src/impl_sys/kalinda-files-impl.adb`, ligne 1375 après le lot 5e. **Ancre :** `fin de TRANSLATE : FOLD := FOLLOW;`

Bloc à remplacer :
```ada
  FOLD := FOLLOW;
```
Bloc à insérer :
```ada
  FOLD := FOLLOW;
exception
  when CATTREES.LEAFNOTFOUND =>                              --| LOT 5F : LE DOSSIER DE DEPART (OU UN DOSSIER DU
    raise IO_EXCEPTIONS.NAME_ERROR;                          --| CHEMIN) N'EXISTE PLUS : SON LIEN REMONTANT EST ABSENT
```

`src/impl_sys/kalinda-files-impl.adb`, ligne 1893 après le lot 5e. **Ancre :** `fin de GET_F_INFO : FI := CL_1.DINFO;`

Bloc à remplacer :
```ada
 FI := CL_1.DINFO;
```
Bloc à insérer :
```ada
 FI := CL_1.DINFO;
exception
  when CATTREES.LEAFNOTFOUND =>                              --| LOT 5F : ELEMENT ABSENT : NAME_ERROR (fnfErr), COMME
    raise IO_EXCEPTIONS.NAME_ERROR;                          --| GET_CAT_INFO (L'EXCEPTION DU B-ARBRE S'ECHAPPAIT)
```

`src/impl_sys/kalinda-files-impl.adb`, ligne 1913 après le lot 5e. **Ancre :** `fin de SET_F_INFO : CATALOGUE_CHANGE;`

Bloc à remplacer :
```ada
  CATALOGUE_CHANGE;                                          --| LOT 5E : TYPE, CREATEUR, LIEU : LE BUREAU RELIRA
```
Bloc à insérer :
```ada
  CATALOGUE_CHANGE;                                          --| LOT 5E : TYPE, CREATEUR, LIEU : LE BUREAU RELIRA
exception
  when CATTREES.LEAFNOTFOUND =>                              --| LOT 5F : ELEMENT ABSENT : NAME_ERROR (fnfErr), COMME
    raise IO_EXCEPTIONS.NAME_ERROR;                          --| GET_CAT_INFO (L'EXCEPTION DU B-ARBRE S'ECHAPPAIT)
```


## 5f.3 Standard File relit ses listes

`FILES` tient un second compteur, `VERSION_CATALOGUE_TOUS`, qui change à **tout** changement du catalogue, Bureau compris. Un dossier créé au Bureau pendant que le dialogue est ouvert doit en effet y paraître. Sur un événement nul, le dialogue compare ce compteur à la version de ses listes, et relit le dossier montré s'il a changé (`RELIS`). Le défilement et l'élément choisi, retrouvé par son nom, sont gardés. Si le dossier montré a disparu, le dialogue revient au Bureau.

`src/impl_sys/kalinda-files-impl.adb`, ligne 1392 après le lot 5e. **Ancre :** `fin de CATALOGUE_CHANGE : end if; end if; end CATALOGUE_CHANGE;`

Bloc à remplacer :
```ada
  end if;
```
Bloc à insérer :
```ada
  end if;
  if GLOBALES.VERSION_CATALOGUE_TOUS = NATURAL'LAST then     --| LOT 5F : ET TOUT CHANGEMENT, BUREAU COMPRIS : POUR
    GLOBALES.VERSION_CATALOGUE_TOUS := 0;                    --| STANDARD FILE, QUI RELIT ALORS SES LISTES
  else
    GLOBALES.VERSION_CATALOGUE_TOUS := GLOBALES.VERSION_CATALOGUE_TOUS + 1;
  end if;
```


Dans Standard File, le contexte garde la version de ses listes. Le volume d'un programme se vérifie maintenant pour **tous** les programmes qui tournent (`PROGRAMME_SUR`, 5f.4), si bien que le champ `VOL_PROGRAMME` du contexte (lot 5e) disparaît.

`src/impl_sys/kalinda-standard_file-impl.adb`, ligne 10 après le lot 5e. **Ancre :** `-- SUIVIS SUR LES EVENEMENTS NULS (EJECTION, DISQUE INSERE) ; LES MODELES SONT INVISIBLES,`

Bloc à remplacer :
```ada
--        SUIVIS SUR LES EVENEMENTS NULS (EJECTION, DISQUE INSERE) ; LES MODELES SONT INVISIBLES, MONTRES UNE FOIS PLACES.
```
Bloc à insérer :
```ada
--        SUIVIS SUR LES EVENEMENTS NULS (EJECTION, DISQUE INSERE) ; LES MODELES SONT INVISIBLES, MONTRES UNE FOIS PLACES.
--        LOT 5F : LES LISTES SONT RELUES QUAND LE CATALOGUE CHANGE (UN AUTRE PROGRAMME, LE BUREAU) ; LE VOLUME D'UN
--        PROGRAMME QUI TOURNE, QUEL QU'IL SOIT, NE S'EJECTE PAS.
```

`src/impl_sys/kalinda-standard_file-impl.adb`, lignes 130–132 après le lot 5e. **Ancre :** `NB_EN_LIGNE : NATURAL;`

Bloc à remplacer :
```ada
                                NB_EN_LIGNE       : NATURAL;  --| DEMANDEE AU BUREAU ; CELUI DU PROGRAMME (JAMAIS
                                EJECTION          : VOLUME;  --| EJECTE : SA PARTIE RESSOURCES EST OUVERTE)
                                VOL_PROGRAMME     : VOLUME;
```
Bloc à insérer :
```ada
                                NB_EN_LIGNE       : NATURAL;  --| DEMANDEE AU BUREAU
                                EJECTION          : VOLUME;
                                VERSION_VUE       : NATURAL;  --| LOT 5F : LA VERSION DU CATALOGUE DES LISTES MONTREES
```

`src/impl_sys/kalinda-standard_file-impl.adb`, ligne 695 après le lot 5e. **Ancre :** `end RELEVE_VOLUMES; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

  procedure RELIS ( C :A_CONTEXTE ) is                       --| LOT 5F : LE CATALOGUE A CHANGE PENDANT LE DIALOGUE :
    HAUTS           : array ( NUM_LISTE ) of NATURAL;        --| LE DOSSIER MONTRE EST RELU, LE DEFILEMENT ET LE
    CHOISIS         : array ( NUM_LISTE ) of FILNAM;         --| CHOIX (PAR SON NOM) SONT GARDES. LE DOSSIER MONTRE
    AVEC_CHOIX      : array ( NUM_LISTE ) of BOOLEAN;        --| A DISPARU (DETRUIT, DEPLACE...) : LE BUREAU
  begin
    if C.COURANT /= NO_FOLDER then
      declare
        CI          : constant CATINFO  := GET_CAT_INFO( ":", C.COURANT );
      begin
        null;
      end;
    end if;
    for K in NUM_LISTE loop
      HAUTS( K )      := C.L( K ).HAUT;
      AVEC_CHOIX( K ) := C.L( K ).CHOIX /= 0;
      if AVEC_CHOIX( K ) then
        CHOISIS( K ) := C.L( K ).T( C.L( K ).CHOIX ).NOM;
      end if;
    end loop;
    RELEVE( C );
    for K in NUM_LISTE loop
      C.L( K ).HAUT := HAUTS( K );
      if AVEC_CHOIX( K ) then
        for I in 1 .. C.L( K ).NB loop
          if NOM_DE( C.L( K ).T( I ).NOM ) = NOM_DE( CHOISIS( K ) ) then
            C.L( K ).CHOIX := I;
            exit;
          end if;
        end loop;
      end if;
    end loop;
    PRENDS_PORT( C );
    for K in NUM_LISTE loop                                  --| REGLE_BARRE BORNE LE DEFILEMENT A LA NOUVELLE LISTE
      REGLE_BARRE( C.L( K ) );
      INVAL_RECT( C.L( K ).BOITE );
    end loop;
    INVAL_RECT( C.BOITE_CHEMIN );
  exception
    when others => ALLER( C, NO_FOLDER );
  end RELIS;

```

`src/impl_sys/kalinda-standard_file-impl.adb`, lignes 700–716 après le lot 5e. **Ancre :** `SUIT_VOLUMES : GOT := FALSE; jusqu'a end SUIT_VOLUMES; (PROGRAMME_SUR est insere apres)`

Bloc à remplacer :
```ada
    GOT := FALSE;                                            --| VOLUME : REVENIR AU BUREAU
    RELEVE_VOLUMES( C, VUS, NB );
    if NB = C.NB_EN_LIGNE and then VUS = C.EN_LIGNE then
      return;
    end if;
    C.EN_LIGNE    := VUS;
    C.NB_EN_LIGNE := NB;
    C.EJECTION    := NO_VOLUME;
    if C.COURANT = NO_FOLDER or else GET_VOL_INFO( PARVOL( C.COURANT ) ).FLAGS( IS_OFFLINE ) then
      ALLER( C, NO_FOLDER );
    end if;
    GOT := TRUE;                                             --| LA BOUCLE DU DIALOGUE MET LES BOUTONS A JOUR
  end SUIT_VOLUMES;

  function VOLUME_A_EJECTER ( C :A_CONTEXTE ) return VOLUME is  --| LOT 5E : AU BUREAU, LE VOLUME CHOISI DANS LA LISTE
    V               : VOLUME            := NO_VOLUME;        --| DES DOSSIERS ; AILLEURS, CELUI DU DOSSIER MONTRE.
  begin                                                      --| JAMAIS LE VOLUME DE DEMARRAGE NI CELUI DU PROGRAMME,
```
Bloc à insérer :
```ada
    GOT := FALSE;                                            --| VOLUME : REVENIR AU BUREAU. LOT 5F : LE CATALOGUE
    RELEVE_VOLUMES( C, VUS, NB );                            --| A CHANGE (VERSION_CATALOGUE_TOUS) : RELIRE (RELIS)
    if NB /= C.NB_EN_LIGNE or else VUS /= C.EN_LIGNE then
      C.EN_LIGNE    := VUS;
      C.NB_EN_LIGNE := NB;
      C.EJECTION    := NO_VOLUME;
      if C.COURANT = NO_FOLDER or else GET_VOL_INFO( PARVOL( C.COURANT ) ).FLAGS( IS_OFFLINE ) then
        ALLER( C, NO_FOLDER );
      end if;
      GOT := TRUE;                                           --| LA BOUCLE DU DIALOGUE MET LES BOUTONS A JOUR
    end if;
    if GLOBALES.VERSION_CATALOGUE_TOUS /= C.VERSION_VUE then
      C.VERSION_VUE := GLOBALES.VERSION_CATALOGUE_TOUS;
      RELIS( C );
      GOT := TRUE;
    end if;
  end SUIT_VOLUMES;

  function PROGRAMME_SUR ( V :VOLUME ) return BOOLEAN is     --| LOT 5F : UN PROGRAMME QUI TOURNE (CELUI DU DIALOGUE
  begin                                                      --| OU UN AUTRE) A SON FICHIER SUR V : SA PARTIE
    for I in GLOBALES.PROGRAMMES'RANGE loop                  --| RESSOURCES Y EST OUVERTE, LE VOLUME NE S'EJECTE PAS
      if NOYAU."/="( GLOBALES.PROGRAMMES( I ).T, NOYAU.NO_TSK )
         and then GLOBALES.GLOBS( NOYAU.GADR( GLOBALES.PROGRAMMES( I ).T ) ).all.VOL_PROGRAMME = V then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end PROGRAMME_SUR;

  function VOLUME_A_EJECTER ( C :A_CONTEXTE ) return VOLUME is  --| LOT 5E : AU BUREAU, LE VOLUME CHOISI DANS LA LISTE
    V               : VOLUME            := NO_VOLUME;        --| DES DOSSIERS ; AILLEURS, CELUI DU DOSSIER MONTRE.
  begin                                                      --| JAMAIS LE VOLUME DE DEMARRAGE NI CELUI D'UN PROGRAMME
```

`src/impl_sys/kalinda-standard_file-impl.adb`, lignes 724–725 après le lot 5e. **Ancre :** `VOLUME_A_EJECTER : if ( V = GLOBALES.VOLUME_DE_DEMARRAGE ...`

Bloc à remplacer :
```ada
    if ( V = GLOBALES.VOLUME_DE_DEMARRAGE or V = C.VOL_PROGRAMME or V = C.EJECTION )
       or else GET_VOL_INFO( V ).FLAGS( IS_OFFLINE ) then
```
Bloc à insérer :
```ada
    if ( V = GLOBALES.VOLUME_DE_DEMARRAGE or V = C.EJECTION )
       or else PROGRAMME_SUR( V ) or else GET_VOL_INFO( V ).FLAGS( IS_OFFLINE ) then
```

`src/impl_sys/kalinda-standard_file-impl.adb`, ligne 924 après le lot 5e. **Ancre :** `C.VOL_PROGRAMME := G.all.VOL_PROGRAMME;`

Bloc à remplacer :
```ada
    C.VOL_PROGRAMME   := G.all.VOL_PROGRAMME;
```
Bloc à insérer :
```ada
    C.VERSION_VUE     := GLOBALES.VERSION_CATALOGUE_TOUS;    --| LOT 5F
```


## 5f.4 Le volume d'une application qui tourne

Sa partie ressources y est ouverte, et `FILES.EJECT` ne vérifie pas les fichiers ouverts. `EJECTION_PERMISE` cherche un programme qui tourne avec `VOL_PROGRAMME` sur le volume. Si elle en trouve un, elle le nomme dans une alerte et rend faux. `EJECT_THROW_VOLUME` la consulte en premier : cela couvre Éjecter, le volume jeté à la Corbeille et la demande de Standard File. `FORMATTAGE` (Initialiser) la consulte avant toute question. Après un refus, l'article Éjecter du menu reste actif.

`src/finder/finder_code.adb`, ligne 472 après le lot 5e. **Ancre :** `INIT_LOC :POINT := (0,0) );`

Bloc à remplacer :
```ada
                                          INIT_LOC :POINT := (0,0) );  --| DU VOLUME)
```
Bloc à insérer :
```ada
                                          INIT_LOC :POINT := (0,0) );  --| DU VOLUME)
  function  EJECTION_PERMISE  ( VOL :VOLUME )                         return BOOLEAN;  --| LOT 5F : FAUX, APRES UNE ALERTE, SI UNE APPLICATION
                                                             --| QUI TOURNE A SON FICHIER SUR VOL (POUR MOVES ET CLEANUP_CMDS)
```

`src/finder/finder_code.adb`, ligne 1070 après le lot 5e. **Ancre :** `end EXEC_FERMETURE; (puis les lignes vides qui suivent)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

--______________________________________________________________________________________________________________________

          function                      EJECTION_PERMISE              ( VOL :VOLUME )  --| LOT 5F : ON N'EJECTE, NE JETTE NI N'INITIALISE LE
return BOOLEAN is                                            --| VOLUME D'UNE APPLICATION QUI TOURNE : SA PARTIE
  NOM_VOL           : FILNAM;                                --| RESSOURCES Y EST OUVERTE, ET FILES.EJECT NE VERIFIE
begin                                                        --| PAS LES FICHIERS OUVERTS. UNE ALERTE LA NOMME
  for I in GLOBALES.PROGRAMMES'RANGE loop
    if GLOBALES.PROGRAMMES( I ).T /= NOYAU.NO_TSK
       and then GLOBALES.GLOBS( GADR( GLOBALES.PROGRAMMES( I ).T ) ).all.VOL_PROGRAMME = VOL then
      NAME_OF_VOL( VOL, NOM_VOL );
      DIALOGS.PARAM_TEXT( "Le volume """ & NOM_VOL.S( 1 .. NATURAL( NOM_VOL.LEN ) ) & """ est utilis" & E_AIGU
                          & " par l'application " & GLOBALES.PROGRAMMES( I ).NOM.S( 1 .. NATURAL( GLOBALES.PROGRAMMES( I ).NOM.LEN ) )
                          & ", qui tourne. Quittez-la d'abord." );
      declare
        INUTILE     : DIALOGS.ITEM_ID             := DIALOGS.STOP_ALERT( -1 );
      begin
        null;
      end;
      return FALSE;
    end if;
  end loop;
  return TRUE;
end EJECTION_PERMISE;


```

`src/finder/finder_code-moves.adb`, ligne 16 après le lot 5e. **Ancre :** `EJECT_THROW_VOLUME : begin`

Bloc à remplacer :
```ada
begin
```
Bloc à insérer :
```ada
begin
  if not EJECTION_PERMISE( VOL ) then                        --| LOT 5F : UNE APPLICATION QUI TOURNE EST SUR LE VOLUME
    return;
  end if;
```

`src/finder/finder_code-cleanup_cmds.adb`, ligne 129 après le lot 5e. **Ancre :** `FORMATTAGE : begin, avant if P = NO_PERIPHERAL then`

Bloc à remplacer :
```ada
begin
```
Bloc à insérer :
```ada
begin
  if not EJECTION_PERMISE( VOL ) then                        --| LOT 5F : AVANT TOUTE QUESTION
    return;
  end if;
```

`src/finder/finder_code-cleanup_cmds.adb`, lignes 89–93 après le lot 5e. **Ancre :** `TRAITE_CMD_EJECTER : FW : WINDOW := FRONT_WINDOW;`

Bloc à remplacer :
```ada
  FW                : WINDOW  := FRONT_WINDOW;               --| Y EN A UNE ACTIVE, SINON LES VOLUMES SELECTIONNES SUR LE
begin                                                        --| BUREAU ; ILS RESTENT SUR LE BUREAU, GRISES (VERSION PASCAL,
  if FW /= NO_WINDOW and then HILITED( FW ) and then TYPE_OF( FW ) = FOLDER_WIN  --| QUI ETAIT EN COMMENTAIRE)
     and then LIST_OF( FW ).all.all.E.FOLD /= NO_FOLDER then
    MOVES.EJECT_THROW_VOLUME( PARVOL( LIST_OF( FW ).all.all.E.FOLD ), EJECT => TRUE, UNMOUNT => FALSE );
```
Bloc à insérer :
```ada
  FW                : WINDOW  := FRONT_WINDOW;               --| Y EN A UNE ACTIVE, SINON LES VOLUMES SELECTIONNES SUR LE
  RESTE             : BOOLEAN := FALSE;
begin                                                        --| BUREAU ; ILS RESTENT SUR LE BUREAU, GRISES (VERSION PASCAL,
  if FW /= NO_WINDOW and then HILITED( FW ) and then TYPE_OF( FW ) = FOLDER_WIN  --| QUI ETAIT EN COMMENTAIRE)
     and then LIST_OF( FW ).all.all.E.FOLD /= NO_FOLDER then
    declare
      V   : constant VOLUME   := PARVOL( LIST_OF( FW ).all.all.E.FOLD );
    begin
      MOVES.EJECT_THROW_VOLUME( V, EJECT => TRUE, UNMOUNT => FALSE );
      RESTE := not GET_VOL_INFO( V ).FLAGS( IS_OFFLINE );    --| LOT 5F : REFUSE (UNE APPLICATION QUI TOURNE)
    end;
```

`src/finder/finder_code-cleanup_cmds.adb`, ligne 101 après le lot 5e. **Ancre :** `MOVES.EJECT_THROW_VOLUME( VOLUMES_DU_BUREAU( NELT ), EJECT => TRUE, UNMOUNT => FALSE );`

Bloc à remplacer :
```ada
          MOVES.EJECT_THROW_VOLUME( VOLUMES_DU_BUREAU( NELT ), EJECT => TRUE, UNMOUNT => FALSE );
```
Bloc à insérer :
```ada
          MOVES.EJECT_THROW_VOLUME( VOLUMES_DU_BUREAU( NELT ), EJECT => TRUE, UNMOUNT => FALSE );
          RESTE := RESTE or not GET_VOL_INFO( VOLUMES_DU_BUREAU( NELT ) ).FLAGS( IS_OFFLINE );  --| LOT 5F : IDEM
```

`src/finder/finder_code-cleanup_cmds.adb`, ligne 106 après le lot 5e. **Ancre :** `DISABLE_ITEM ( M_RANGEMENT, ELT_MENU_RANGEMENT'POS ( EJECTER ) );`

Bloc à remplacer :
```ada
  DISABLE_ITEM ( M_RANGEMENT, ELT_MENU_RANGEMENT'POS ( EJECTER ) );  --| PLUS RIEN A EJECTER DANS LA SELECTION
```
Bloc à insérer :
```ada
  if not RESTE then                                          --| LOT 5F : UN VOLUME REFUSE RESTE A EJECTER
    DISABLE_ITEM ( M_RANGEMENT, ELT_MENU_RANGEMENT'POS ( EJECTER ) );  --| PLUS RIEN A EJECTER DANS LA SELECTION
  end if;
```


## 5f.5 Trouvés en chemin

**`MODAL_DIALOG` sans filtre, dans une application.** La valeur par défaut du paramètre est la variable `STD_FILTER_PROC` de l'interface. Dans une application, c'est sa propre copie, que rien n'initialise : elle vaut zéro. La première alerte de Bonjour sautait donc à l'adresse 0. Sur le Macintosh, un `filterProc` nul veut dire le filtre standard ; c'est maintenant le cas ici.

**Les mises à jour des autres fenêtres.** Pendant un dialogue, la mise à jour d'une autre fenêtre du programme, comme celle de Bonjour passé devant, arrivait à `DIALOG_SELECT`. Celui-ci retraçait le dialogue et laissait l'autre fenêtre en attente. L'événement revenait donc sans fin, et chaque tracé allouait des régions, jusqu'à épuiser la zone de Bonjour. `DIALOG_SELECT` ne traite plus que la mise à jour du dialogue. `MODAL_DIALOG` acquitte celle d'une autre fenêtre, et la redemande à la fin du dialogue, comme le fait déjà Standard File (`AUTRE_FENETRE`).

`src/impl_sys/kalinda-dialogs-impl.adb`, ligne 453 après le lot 5e. **Ancre :** `MODAL_DIALOG : if GOT then HIT := TRUE; elsif EVT.WHAT /= NULL_EVENT then`

Bloc à remplacer :
```ada
        HIT := TRUE;                                         --| LES VOLUMES) ; LE FILTRE A TRAITE L'EVENEMENT : C'EST
```
Bloc à insérer :
```ada
        HIT := TRUE;                                         --| LES VOLUMES) ; LE FILTRE A TRAITE L'EVENEMENT : C'EST
      elsif EVT.WHAT = UPDATE_EVENT and then TO_WINDOW( EVT.MESSAGE ) /= D.all.all.E.WIN then  --| LOT 5F : UNE AUTRE FENETRE
        NOTE_AUTRE( TO_WINDOW( EVT.MESSAGE ) );
```

`src/impl_sys/kalinda-dialogs-impl.adb`, ligne 516 après le lot 5e. **Ancre :** `T : DIALOGS_HDLS.TABLE_ELEMENTS renames THE_DIALOG.all.all.T;`

Bloc à remplacer :
```ada
  T       : DIALOGS_HDLS.TABLE_ELEMENTS renames THE_DIALOG.all.all.T;
```
Bloc à insérer :
```ada
  T       : DIALOGS_HDLS.TABLE_ELEMENTS renames THE_DIALOG.all.all.T;
  function TO_WINDOW          is new UNCHECKED_CONVERSION ( MEMORY.HDL, WINDOW );
```

`src/impl_sys/kalinda-dialogs-impl.adb`, lignes 598–600 après le lot 5e. **Ancre :** `DIALOG_SELECT : when UPDATE_EVENT =>`

Bloc à remplacer :
```ada
    WINDOWS.BEGIN_UPDATE( D.WIN );
    DRAW_DIALOG( THE_DIALOG );
    WINDOWS.END_UPDATE( D.WIN );
```
Bloc à insérer :
```ada
    if TO_WINDOW( THE_EVENT.MESSAGE ) = D.WIN then           --| LOT 5F : SEULEMENT LA MISE A JOUR DU DIALOGUE : CELLE
      WINDOWS.BEGIN_UPDATE( D.WIN );                         --| D'UNE AUTRE FENETRE TRACAIT LE DIALOGUE ET RESTAIT
      DRAW_DIALOG( THE_DIALOG );                             --| DUE, ET L'EVENEMENT REVENAIT SANS FIN
      WINDOWS.END_UPDATE( D.WIN );
    end if;
```


**`MEMORY` : un trou à la taille exacte.** Quand le trou trouvé avait exactement la taille demandée, `DECOUPEBLK` écrivait quand même un bloc libre du reste, de taille nulle : `CONSTRAINT_ERROR`. Avec le bloc vide en haut, il l'aurait écrit sur l'en-tête du bloc suivant. Le cas ne s'était pas encore présenté.

`src/impl_sys/memory-impl.adb`, ligne 415 après le lot 5e. **Ancre :** `DECOUPEBLK : BLK(BVIDE):= (`

Bloc à remplacer :
```ada
    BLK(BVIDE):= (                                           --| MARQUER LE BLOC LIBRE RESTANT
```
Bloc à insérer :
```ada
    if T_RESTE > 0 then                                      --| LOT 5F : UN TROU EXACTEMENT A LA TAILLE N'A PAS DE RESTE :
      BLK(BVIDE):= (                                         --| MARQUER LE BLOC LIBRE RESTANT
```

`src/impl_sys/memory-impl.adb`, ligne 423 après le lot 5e. **Ancre :** `DECOUPEBLK : la fin de l'agregat );`

Bloc à remplacer :
```ada
                    );
```
Bloc à insérer :
```ada
                    );
    end if;                                                  --| UN BLOC LIBRE DE TAILLE NULLE ETAIT ECRIT (CONSTRAINT_ERROR ;
                                                             --| BLOC VIDE EN HAUT, SUR L'ENTETE DU BLOC SUIVANT)
```


**TextEdit** coupait une ligne juste après une apostrophe : « par l' », puis « application » à la ligne suivante, dans l'alerte du volume occupé. L'apostrophe ne coupe plus.

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 125 après le lot 5e. **Ancre :** `or else (C = '.')`

Bloc à remplacer :
```ada
          or else (C = '.')                                  --| LE POINT
```
Bloc à insérer :
```ada
          or else (C = '.')                                  --| LE POINT
          or else (C = ''')                                  --| LOT 5F : L'APOSTROPHE ("par l'" PUIS "application" A LA LIGNE)
```


## L'application d'essai Dossiers

Elle sert au banc : un clic dans sa fenêtre change le catalogue du premier volume, pendant que le Bureau et Standard File le montrent. Elle détruit `Vide` (après sa note), renomme `Ancien` en `Renomme`, puis y range `Partant`. Un second clic la termine. Le banc la pose avec trois dossiers, chacun contenant une note.

```ada
--        DOSSIERS            APPLICATION D'ESSAI DU LOT 5F (BANC scripts/essai_x11.sh, SCENARIOS dossiers ET liste)
--
--        UN PROGRAMME CHANGE LE CATALOGUE PENDANT QUE LE BUREAU ET STANDARD FILE LE MONTRENT. DANS LA RACINE DU PREMIER
--        VOLUME MONTE, UN CLIC DANS SA FENETRE DETRUIT LE DOSSIER Vide (APRES SA NOTE), RENOMME Ancien EN Renomme, PUIS
--        RANGE Partant DANS Renomme ; UN SECOND CLIC LE TERMINE, COMME LA DEMANDE DE FIN DU BUREAU.

with UNCHECKED_CONVERSION;
with TYPES, MEMORY, KALINDA;
use  TYPES, KALINDA;

          procedure           DOSSIERS            is

  use DRAW, WINDOWS, EVENTS, FILES;

  function TO_WINDOW                    is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );

  CADRE                                 : constant RECT               := ( TOP_LEFT=> ( H=> 640, V=> 540 ), BOT_RIGHT=> ( H=> 1000, V=> 640 ) );
  W                                     : WINDOW;
  E                                     : EVENT_RECORD;
  FINI                                  : BOOLEAN           := FALSE;
  FAIT                                  : BOOLEAN           := FALSE;
  RAPPORT                     : STRING( 1 .. 80 ) := ( others => ' ' );  --| CE QUI A ETE FAIT, OU A ECHOUE
  LONGUEUR                              : NATURAL           := 0;


  procedure NOTE ( S :STRING ) is
  begin
    if LONGUEUR + S'LENGTH <= RAPPORT'LAST then
      RAPPORT( LONGUEUR + 1 .. LONGUEUR + S'LENGTH ) := S;
      LONGUEUR := LONGUEUR + S'LENGTH;
    end if;
  end NOTE;


  procedure LIGNE ( V :SHORT; S :STRING ) is
  begin
    MOVE_TO( ( H=> 12, V=> V ) );
    DRAW_STRING( S );
  end LIGNE;


  procedure DESSINE is
  begin
    if not FAIT then
      LIGNE( 24, "Clic : d" & E_AIGU & "truire Vide, renommer Ancien" );
      LIGNE( 42, "en Renomme et y ranger Partant." );
    else
      LIGNE( 24, RAPPORT( 1 .. LONGUEUR ) );
      LIGNE( 60, "Clic : fin." );
    end if;
  end DESSINE;


  procedure CHANGE_LE_CATALOGUE is                           --| CHAQUE OPERATION A SON TRAITE-EXCEPTION : UN
    RACINE                              : FOLDER            := ROOT_FOLDER( FIRST_VOLUME );  --| ECHEC EST NOTE, LES SUIVANTES SONT TENTEES
    VIDE                      : FOLDER;
  begin
    begin
      VIDE := ACCESS_FOLDER( ":Vide", RACINE );
      CAT_DELETE( ":Note", VIDE );                           --| UN DOSSIER SE DETRUIT VIDE
      CAT_DELETE( ":Vide", RACINE );
      NOTE( "Vide d" & E_AIGU & "truit. " );
    exception
      when others => NOTE( "Vide : " & E_AIGU & "chec. " );
    end;
    begin
      RENAME( ":Ancien", "Renomme", RACINE );
      NOTE( "Ancien renomm" & E_AIGU & ". " );
    exception
      when others => NOTE( "Ancien : " & E_AIGU & "chec. " );
    end;
    begin
      CAT_MOVE( ":Partant", RACINE, ACCESS_FOLDER( ":Renomme", RACINE ) );
      NOTE( "Partant rang" & E_AIGU & "." );
    exception
      when others => NOTE( "Partant : " & E_AIGU & "chec." );
    end;
    FLUSH_VOL( FIRST_VOLUME );
  end CHANGE_LE_CATALOGUE;


begin
  W := NEW_WINDOW( CADRE, "Dossiers", PROC_ID => DOCUMENT_NO_GROW );
  SET_PORT( PORT_OF( W ) );

  while not FINI loop
    GET_NEXT_EVENT( EVERY_EVENT, E );
    case E.WHAT is
    when UPDATE_EVENT =>
      if TO_WINDOW( E.MESSAGE ) = W then
        BEGIN_UPDATE( W );
        ERASE_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
        DESSINE;
        END_UPDATE( W );
      end if;
    when MOUSE_DOWN =>
      declare
        F                     : WINDOW;
        LIEU                            : WIN_ZONE;
      begin
        FIND_WINDOW( E.WHERE, F, LIEU );
        if F = W and LIEU = IN_CONTENT then
          if FAIT then
            FINI := TRUE;
          else
            CHANGE_LE_CATALOGUE;
            FAIT := TRUE;
            INVAL_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
          end if;
        end if;
      end;
    when STOP_EVENT =>
      FINI := TRUE;
    when others =>
      null;
    end case;
  end loop;

  DISPOSE_WINDOW( W );
end DOSSIERS;
```

## Essais

| Essai | Résultat |
|---|---|
| `dossiers` (nouveau) | Vide, Ancien et Partant ouverts. Après le clic de Dossiers, en arrière-plan : les fenêtres de Vide et de Partant se ferment, leurs icônes disparaissent de la racine ; la fenêtre d'Ancien s'appelle Renomme et montre Partant |
| `liste` (nouveau) | Bonjour, dialogue Ouvrir : Ancien, Partant, Vide. Dossiers change le catalogue : le dialogue, derrière, ne montre plus que Renomme ; dedans, Partant et Note |
| `occupe` (nouveau) | Bonjour lancé depuis Archives (FB). Éjecter Archives : alerte « utilisé par l'application Bonjour, qui tourne » ; de même vers la Corbeille. Dans Standard File, Archives choisi : Éjecter inactif. Bonjour fini : Archives s'éjecte |
| `refus` (nouveau) | Éteindre : Bonjour passe devant et pose sa question ; six secondes plus tard, pas d'alerte du Bureau. Annuler : KALINDA tourne toujours. Éteindre, OK : arrêt, code 0 |
| `barres` | Bonjour (touche I) ignore la demande ; l'Horloge finit d'abord ; le Bureau propose de forcer ; arrêt, code 0 |
| les 37 scénarios | vivants ; `arret`, `barres` et `refus` : code 0. À la première passe, `initialiser`, `illisible`, `application` et `multiprogramme` ont montré une `CONSTRAINT_ERROR` du Bureau : la mise à jour du fond du bureau, qui n'a pas de fenêtre, arrivait à `NOTE_AUTRE` (5f.5). Après correction, ces quatre scénarios et les quatorze qui passent par des dialogues ou des applications ont été rejoués : aucune exception du système, seulement les arrêts voulus de Bonjour sur la touche E |
| persistance des lots 2b à 4c | codes 0 |
| `scripts/essai_catalogue.sh` | 0 échec |
| cibles | X11, framebuffer, IDE, Bonjour, Horloge et Dossiers construits |

## Ce qui reste

- La fenêtre d'un dossier qu'un programme déplace ailleurs se ferme. Le Finder la gardait ouverte, et son élément passait dans la fenêtre du nouveau dossier ; il faudrait pour cela déplacer un élément ouvert d'une liste à l'autre.
- Pendant un dialogue modal, les autres fenêtres d'une application ne sont retracées qu'à la fin, sauf si son filtre s'en charge, comme sur le Macintosh.
- `FILES` compare les noms en tenant compte de la casse : `accessoires` n'est pas `Accessoires`. HFS ne la distinguait pas. C'est à voir à la revue de `FILES`.
- Les icônes de Bonjour et de l'Horloge sont à redessiner.
