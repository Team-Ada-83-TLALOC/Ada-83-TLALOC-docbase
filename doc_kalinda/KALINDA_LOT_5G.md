# KALINDA — Lot 5g : les dossiers ouverts se déplacent, Bonjour retrace sa fenêtre pendant un dialogue, icônes, `FA.xz`

Base : lot 5f (commit « lot 5F » du dépôt). Patch : `KALINDA_LOT_5G.patch` (`git diff -M --binary lot5f lot5g`), 13 fichiers (+430 / −173 lignes). Il compte trois fichiers nouveaux : le paquetage `src/appli/bonjour_fenetre.ads` / `.adb`, donné en entier à la fin, et le volume de référence `FA.xz`, en binaire dans le patch.

Les numéros de ligne se rapportent à l'état après le lot 5f. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Sont seulement dans le patch :
- les trois icônes `src/appli/bonjour.pbm`, `bonjour_texte.pbm` et `horloge.pbm` ;
- `scripts/essai_x11.sh` : un nouveau scénario `ouverts` ; dans `refus`, la touche F ; dans `dossiers`, les commentaires ;
- `doc/KALINDA_APPLICATIONS.md` : un dossier ouvert se range, et le filtre d'un dialogue dans une application ;
- `FA.xz`.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_5G.patch`. Il a été vérifié sur une copie du commit « lot 5F ». S'il bute sur un fichier, vois d'abord ses fins de ligne : celles des sources du Bureau sont en CRLF (`sed -i 's/\r*$/\r/' fichier`). `bonjour.adb` et `kalinda-dialogs-impl.adb` sont en LF.

## Objet

Les trois points « ce qui reste » du lot 5f, et le volume de référence du banc, qui manquait au dépôt.

| | Lot 5f | Lot 5g |
|---|---|---|
| Dossier ouvert déplacé **par un programme** | sa fenêtre se fermait | elle reste ouverte si le Bureau montre le dossier d'arrivée : l'élément ouvert passe d'une liste à l'autre |
| Dossier ouvert tiré **dans le Bureau** | refusé (« un dossier ouvert ne se déplace pas ») | il se range, comme dans le Finder : dans un dossier montré ou sur le bureau, il garde sa fenêtre ; dans un dossier fermé ou à la Corbeille, ses fenêtres se ferment |
| Autres fenêtres d'une application pendant un dialogue | retracées à la fin seulement | de même par défaut ; un filtre du programme peut les retracer tout de suite, et `MODAL_DIALOG` ne les retrace plus une seconde fois |
| Bonjour, question d'arrêt | fenêtre blanche pendant la question | son filtre la retrace (touche F : hors service, pour comparer) |
| Icônes de Bonjour, de ses documents, de l'Horloge | provisoires | redessinées : une bulle ombrée et un visage qui sourit ; la page et sa bulle ; un réveil |
| `FA.xz` | absent du dépôt | un volume vierge de 1,44 Mo, `DISQUE_1`, initialisé par KALINDA |

![Partant reste ouvert en passant dans Renomme ; le Bureau range des dossiers ouverts ; la question d'arrêt avec et sans le filtre de Bonjour ; les nouvelles icônes](KALINDA_LOT_5G.png)

## 5g.1 Un dossier ouvert passe d'une liste à l'autre

**Les listes du Bureau.** Chaque fenêtre de dossier a sa liste. Le champ `NEXT` de cette liste désigne la liste **parente**, et `E.ORIG_ELT_IDX` désigne l'élément ouvert dans la parente : c'est son origine. Fermer la fenêtre, noter sa position au catalogue, retrouver la fenêtre d'un volume : tout passe par cette origine. Jusqu'ici, une fenêtre ne changeait jamais d'origine. C'est pourquoi le lot 5f fermait la fenêtre d'un dossier sorti de son dossier, et pourquoi le Bureau refusait de tirer un dossier ouvert.

**`REATTACHE`** (nouvelle, dans `LISTS`) déplace l'élément ouvert. Il entre dans la liste d'arrivée, encore ouvert, avec sa fenêtre, son rectangle et son défilement. Son lieu et sa pose sur le bureau sont ceux du catalogue ; sans lieu, il prend une place libre. L'élément de départ devient invisible, comme après un déplacement : les indices ne bougent pas. La liste de la fenêtre désigne sa nouvelle origine, et les deux fenêtres sont recadrées. Si un programme a aussi renommé le dossier, le titre suit.

**Par un programme.** Au changement du catalogue, `RELIT_FENETRES` rend d'abord la fenêtre perdue elle-même, et non plus la fenêtre fille la plus profonde (`FENETRE_PERDUE`). Elle cherche ensuite une fenêtre ouverte sur le nouveau dossier parent (`LISTE_DU_DOSSIER`, hors de la fenêtre perdue et de ses filles). Si elle en trouve une, la fenêtre s'y rattache (`RATTACHEE`). Sinon, quand le dossier a été détruit ou rangé dans un dossier fermé, ses filles se ferment d'abord, puis elle, comme au lot 5f (`FENETRE_FEUILLE`).

**Dans le Bureau.** `TRANSFERE_UN` ne refuse plus un dossier ouvert. Le déplacement se fait d'abord sur le disque. Ensuite :
- vers une fenêtre ouverte ou vers le bureau, l'élément passe dans la liste d'arrivée avec sa fenêtre ;
- vers un dossier fermé ou vers la Corbeille, ses fenêtres se ferment, les filles d'abord, puis l'élément quitte la liste comme un autre.

Si le disque refuse le déplacement, par exemple vers un de ses propres sous-dossiers, rien ne bouge et la fenêtre reste. Une copie vers un autre volume laisse l'original ouvert, comme avant.

### La déclaration

`src/finder/finder_code.adb`, ligne 348 après le lot 5f. **Ancre :** `procedure RELIT_FENETRES; (et la ligne de commentaire qui suit)`

Bloc à remplacer :
```ada
                                                             --| PAR UN PROGRAMME (GLOBALES.VERSION_CATALOGUE)
```
Bloc à insérer :
```ada
                                                             --| PAR UN PROGRAMME (GLOBALES.VERSION_CATALOGUE)
  function  FENETRE_FEUILLE   ( W :WINDOW )                                     return WINDOW;  --| LOT 5G : LA FENETRE FILLE OUVERTE LA PLUS PROFONDE DE W
  procedure REATTACHE                   ( EL :FELT_REF; VERS :FLIST; NOM :STRING; FI :FINFO;  --| LOT 5G : UN DOSSIER OUVERT DEPLACE PASSE DANS LA LISTE
                                          NOUVEL :out FELT_REF );  --| VERS ; SA FENETRE RESTE OUVERTE
```


### `FENETRE_FEUILLE` et `REATTACHE`

`src/finder/finder_code-lists.adb`, ligne 637 après le lot 5f. **Ancre :** `end FENETRE_DU_VOLUME; (puis la ligne vide qui suit)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

          function                      FENETRE_FEUILLE               ( W :WINDOW )
          return WINDOW                                      --| LOT 5G : LA FENETRE FILLE OUVERTE LA PLUS PROFONDE DE W,
is                                                           --| W ELLE-MEME SI ELLE N'EN A PAS (ON NE FERME JAMAIS UN
  LF      : constant FLIST    := LIST_OF( W );               --| DOSSIER DONT UNE FENETRE FILLE RESTE OUVERTE)
begin
  for N in LF.all.all.T'RANGE loop
    if not LF.all.all.T( N ).INFO.FLAGS( INVISIBLE ) and then LISTE_OUVERTE( (LF, N) ) /= null then
      return FENETRE_FEUILLE( LF.all.all.T( N ).INFO.WIN );
    end if;
  end loop;
  return W;
end       FENETRE_FEUILLE;




          procedure                     REATTACHE           ( EL :FELT_REF; VERS :FLIST; NOM :STRING; FI :FINFO;
                                                                        NOUVEL :out FELT_REF )
is                                                           --| LOT 5G : LE DOSSIER OUVERT EL A ETE DEPLACE (PAR LE BUREAU
  SAVE_PORT         : constant GRAF_PORT          := GET_PORT;  --| OU PAR UN PROGRAMME) DANS LE DOSSIER QUE MONTRE LA LISTE
  W                 : constant WINDOW   := EL.LST.all.all.T( EL.IDX ).INFO.WIN;  --| VERS. COMME LE FINDER, SA FENETRE RESTE OUVERTE : SON
  LF                : constant FLIST    := LIST_OF( W );     --| ELEMENT PASSE DANS VERS (OUVERT, AVEC SA FENETRE), CELUI
  ANCIEN  : constant STRING   := EL.LST.all.all.T( EL.IDX ).NAME.S( 1 .. NATURAL( EL.LST.all.all.T( EL.IDX ).NAME.LEN ) );
  INFO              : FINFO                       := EL.LST.all.all.T( EL.IDX ).INFO;  --| DE DEPART DEVIENT INVISIBLE (LES INDICES NE BOUGENT PAS)
  R                 : FELT_REF;                              --| ET LA LISTE DE LA FENETRE DESIGNE SA NOUVELLE ORIGINE.
                                                             --| FI : L'INFORMATION DU CATALOGUE A L'ARRIVEE ; SON LIEU
  function PORT_DE ( L :FLIST ) return GRAF_PORT is          --| (0,0) OU NON PLACE : UNE PLACE LIBRE DANS VERS
  begin
    if L = DESKTOP_LIST then return GET_W_MGR_PORT; end if;
    return L.all.all.E.DRAW_PORT;
  end PORT_DE;

  procedure INVALIDE ( ELT :FELT_REF ) is
    RGN   : RGN_HDL;
  begin
    SET_PORT( PORT_DE( ELT.LST ) );
    RGN := BOUNDARY( ELT );
    OFFSET_RGN( RGN, ELT.LST.all.all.T( ELT.IDX ).INFO.ICON_LOCUS );
    INVAL_RGN( RGN );
    DISPOSE_RGN( RGN );
  end INVALIDE;

  procedure RECADRE ( L :FLIST ) is                          --| L'ENGLOBANT ET LES BARRES D'UNE FENETRE
  begin
    if L /= DESKTOP_LIST then
      CALC_BOX( L );
      ACTIVATE_SCROLLERS( L.all.all.NEXT.all.all.T( L.all.all.E.ORIG_ELT_IDX ).INFO.WIN );
    end if;
  end RECADRE;

begin
  INVALIDE( EL );                                            --| LA PLACE QUITTEE
  EL.LST.all.all.T( EL.IDX ).INFO.FLAGS( SELECTED )  := FALSE;
  EL.LST.all.all.T( EL.IDX ).INFO.FLAGS( OPENED )    := FALSE;
  EL.LST.all.all.T( EL.IDX ).INFO.FLAGS( INVISIBLE ) := TRUE;
  EL.LST.all.all.T( EL.IDX ).INFO.WIN                := NO_WINDOW;
  if EL.LST = DESKTOP_LIST then
    VOLUMES_DU_BUREAU( EL.IDX ) := NO_VOLUME;
  end if;

  INFO.ICON_LOCUS             := FI.ICON_LOCUS;              --| OUVERT, AVEC SA FENETRE, SON RECTANGLE ET SON
  INFO.AWAY_FROM              := FI.AWAY_FROM;               --| DEFILEMENT ; LE LIEU ET LA POSE SUR LE BUREAU SONT
  INFO.FLAGS( ON_DESK )                 := FI.FLAGS( ON_DESK );  --| CEUX DU CATALOGUE
  INFO.FLAGS( SELECTED )      := FALSE;
  INFO.FLAGS( MOUSE_IS_OVER ) := FALSE;
  ADD( INFO, NOM, VERS, R );
  if VERS = DESKTOP_LIST then
    VOLUMES_DU_BUREAU( R.IDX ) := PARVOL( LF.all.all.E.FOLD );
  end if;
  if FI.ICON_LOCUS = (0, 0) or FI.ICON_LOCUS = (-32768, -32768) then
    VERS.all.all.T( R.IDX ).INFO.ICON_LOCUS :=
      NEW_LOC_IN_LIST( VERS, R.IDX, ZONE_ICONES( PORT_DE( VERS ).all.all.O.PORT_RECT ) );
    VERS.all.all.E.MODIFIED := TRUE;                         --| LIEU NOTE AU CATALOGUE A LA FERMETURE
  end if;
  INVALIDE( R );                                             --| LA PLACE OCCUPEE

  LF.all.all.NEXT             := VERS;                       --| LA FENETRE A UNE NOUVELLE ORIGINE
  LF.all.all.E.ORIG_ELT_IDX   := R.IDX;
  if NOM /= ANCIEN then                                      --| RENOMME AUSSI (PAR UN PROGRAMME) : LE TITRE
    SET_W_TITLE( W, NOM );
  end if;

  RECADRE( EL.LST );
  RECADRE( VERS );
  SET_PORT( SAVE_PORT );
  NOUVEL := R;
end       REATTACHE;




```


### `RELIT_FENETRES`

`src/finder/finder_code-lists.adb`, lignes 780–791 après le lot 5f. **Ancre :** `function FENETRE_PERDUE return WINDOW is`

Bloc à remplacer :
```ada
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

```
Bloc à insérer :
```ada
                                                             --| PROGRAMME, OU DEPLACE HORS DU DOSSIER OU LE BUREAU
                                                             --| LE MONTRE (LOT 5G : ELLE-MEME, ET NON PLUS SA
                                                             --| FENETRE FILLE LA PLUS PROFONDE ; VOIR FERMETURES)
```

`src/finder/finder_code-lists.adb`, ligne 817 après le lot 5f. **Ancre :** `DANS de FENETRE_PERDUE : if PERDU( L, LIST_OF( W ) ) then`

Bloc à remplacer :
```ada
            return FEUILLE( W );
```
Bloc à insérer :
```ada
            return W;
```

`src/finder/finder_code-lists.adb`, lignes 830–838 après le lot 5f (9 lignes, voir le patch). **Ancre :** de la ligne vide qui suit `end FENETRE_PERDUE;` jusqu'à `EXEC_FERMETURE( F, TRUE );` inclus, dans la boucle `FERMETURES` (les lignes suivantes, `end;` … `end RELIT_FENETRES;`, ne changent pas)

Bloc à insérer à la place :
```ada

  function LISTE_DU_DOSSIER ( FOLD :FOLDER; SAUF :WINDOW ) return FLIST is  --| LOT 5G : LA LISTE DE LA FENETRE OUVERTE SUR FOLD,
    function DANS ( L :FLIST ) return FLIST is               --| HORS DE LA FENETRE SAUF ET DE SES FILLES ; null SI
      R             : FLIST;                                 --| LE BUREAU NE MONTRE PAS CE DOSSIER
    begin
      for N in L.all.all.T'RANGE loop
        if not L.all.all.T( N ).INFO.FLAGS( INVISIBLE ) and then LISTE_OUVERTE( (L, N) ) /= null
           and then L.all.all.T( N ).INFO.WIN /= SAUF then
          if LIST_OF( L.all.all.T( N ).INFO.WIN ).all.all.E.FOLD = FOLD then
            return LIST_OF( L.all.all.T( N ).INFO.WIN );
          end if;
          R := DANS( LIST_OF( L.all.all.T( N ).INFO.WIN ) );
          if R /= null then
            return R;
          end if;
        end if;
      end loop;
      return null;
    end DANS;
  begin
    return DANS( DESKTOP_LIST );
  end LISTE_DU_DOSSIER;

  function RATTACHEE ( W :WINDOW ) return BOOLEAN is         --| LOT 5G : LA FENETRE PERDUE W EST CELLE D'UN DOSSIER
    LF              : constant FLIST    := LIST_OF( W );     --| DEPLACE PAR UN PROGRAMME DANS UN DOSSIER QUE LE
    EL              : constant FELT_REF := ( LF.all.all.NEXT, LF.all.all.E.ORIG_ELT_IDX );  --| BUREAU MONTRE : COMME LE FINDER, ELLE RESTE OUVERTE
    PARENT          : FOLDER;                                --| ET SON ELEMENT PASSE DANS LA LISTE DE CE DOSSIER.
    VERS  : FLIST;                                           --| FAUX : DOSSIER DETRUIT, OU RANGE DANS UN DOSSIER
    CI              : CATINFO;                               --| QUI N'EST PAS MONTRE (LA FENETRE SE FERME ALORS)
    FI              : FINFO;
    NOUVEL          : FELT_REF;
  begin
    PARENT := ACCESS_FOLDER( "::", LF.all.all.E.FOLD );
    VERS   := LISTE_DU_DOSSIER( PARENT, W );
    if VERS = null then
      return FALSE;
    end if;
    CI := GET_CAT_INFO( ":", LF.all.all.E.FOLD );
    declare
      NOM : constant STRING   := CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) );
    begin
      GET_F_INFO( ":" & NOM, PARENT, FI );
      if FI.FLAGS( INVISIBLE ) or FI.FLAGS( ON_DESK ) then   --| PAS MONTRE DANS CETTE FENETRE
        return FALSE;
      end if;
      REATTACHE( EL, VERS, NOM, FI, NOUVEL );
    end;
    return TRUE;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR => return FALSE;
  end RATTACHEE;

begin
  FERMETURES:                                                --| LOT 5F : D'ABORD FERMER LES FENETRES PERDUES, UNE
    loop                                                     --| PAR TOUR (FERMER CHANGE LES LISTES) ; LEUR ELEMENT
      declare                                                --| DEVIENT ENSUITE INVISIBLE DANS SA LISTE (RELIT).
        F : WINDOW  := FENETRE_PERDUE;                       --| LOT 5G : UNE FENETRE QUI SE RATTACHE AU DOSSIER QUI
      begin                                                  --| CONTIENT MAINTENANT LE SIEN RESTE OUVERTE ; SINON SES
        exit FERMETURES when F = NO_WINDOW;                  --| FILLES SE FERMENT D'ABORD, PUIS ELLE
        if not RATTACHEE( F ) then
          F := FENETRE_FEUILLE( F );
          EXEC_FERMETURE( F, TRUE );
        end if;
```


### Le Bureau tire un dossier ouvert

`src/finder/finder_code-moves.adb`, lignes 230–234 après le lot 5f. **Ancre :** `TRANSFERE_UN : RESSOURCES_PARTIES : BOOLEAN := FALSE;`

Bloc à remplacer :
```ada
    RESSOURCES_PARTIES                  : BOOLEAN                     := FALSE;  --| "#NOM" DEJA DEPLACEE (LOT 5C)
  begin
    if ANNULE
       or else ( SUR_PLACE and then LS /= DESKTOP_LIST and then not AU_BUREAU )  --| DEJA DANS CE DOSSIER : RIEN A FAIRE
       or else ( LS.all.all.T( NELT ).INFO.FLAGS( OPENED ) and then not COPIER ) then  --| UN DOSSIER OUVERT NE SE DEPLACE PAS (IL PEUT ETRE COPIE)
```
Bloc à insérer :
```ada
    RESSOURCES_PARTIES                  : BOOLEAN                     := FALSE;  --| "#NOM" DEJA DEPLACEE (LOT 5C)
    OUVERT                              : BOOLEAN                     := FALSE;  --| LOT 5G : UN DOSSIER OUVERT QUI GARDE SA FENETRE
  begin
    if ANNULE
       or else ( SUR_PLACE and then LS /= DESKTOP_LIST and then not AU_BUREAU ) then  --| DEJA DANS CE DOSSIER : RIEN A FAIRE
```

`src/finder/finder_code-moves.adb`, lignes 283–287 après le lot 5f. **Ancre :** `TRANSFERE_UN, après le CAT_MOVE : INVALIDE( (LS, NELT) );`

Bloc à remplacer :
```ada
      INVALIDE( (LS, NELT) );                                --| PLACE QUITTEE ; L'ELEMENT RESTE DANS LA LISTE DE DEPART,
      LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )  := FALSE;  --| INVISIBLE : LES INDICES DES ELEMENTS (ET LES ORIGINES DES
      LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) := TRUE;  --| FENETRES FILLES) NE BOUGENT PAS
      if LS = DESKTOP_LIST then
        VOLUMES_DU_BUREAU( NELT ) := NO_VOLUME;
```
Bloc à insérer :
```ada
      if LS.all.all.T( NELT ).INFO.FLAGS( OPENED ) then      --| LOT 5G : UN DOSSIER OUVERT SE DEPLACE, COMME DANS LE
        OUVERT := LV /= null and then LV /= TRASH_LIST;      --| FINDER (IL ETAIT REFUSE). RANGE DANS UN DOSSIER QUE LE
        while not OUVERT and then LISTE_OUVERTE( (LS, NELT) ) /= null loop  --| BUREAU MONTRE, IL GARDE SA FENETRE (REATTACHE, PLUS
          declare                                            --| BAS) ; DANS UN DOSSIER FERME OU DANS LA CORBEILLE,
            F                 : WINDOW            := FENETRE_FEUILLE( LS.all.all.T( NELT ).INFO.WIN );  --| SES FENETRES SE FERMENT, LES FILLES D'ABORD
          begin
            EXEC_FERMETURE( F, TRUE );
          end;
        end loop;
      end if;
      if not OUVERT then
        INVALIDE( (LS, NELT) );                              --| PLACE QUITTEE ; L'ELEMENT RESTE DANS LA LISTE DE DEPART,
        LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )  := FALSE;  --| INVISIBLE : LES INDICES DES ELEMENTS (ET LES ORIGINES DES
        LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) := TRUE;  --| FENETRES FILLES) NE BOUGENT PAS
        if LS = DESKTOP_LIST then
          VOLUMES_DU_BUREAU( NELT ) := NO_VOLUME;
        end if;
```

`src/finder/finder_code-moves.adb`, ligne 306 après le lot 5f. **Ancre :** `TRANSFERE_UN : if LV /= null then`

Bloc à remplacer :
```ada
    if LV /= null then                                       --| LE DOSSIER EST OUVERT (OU LE BUREAU) : L'Y AJOUTER
```
Bloc à insérer :
```ada
    if OUVERT then                                           --| LOT 5G : L'ELEMENT PASSE DANS LV AVEC SA FENETRE (UNE
      REATTACHE( (LS, NELT), LV, NOM, FI, NOUVEL );          --| PLACE LIBRE SI LE LIEU EST (0,0))
      FI.ICON_LOCUS := LV.all.all.T( NOUVEL.IDX ).INFO.ICON_LOCUS;
    elsif LV /= null then                                    --| LE DOSSIER EST OUVERT (OU LE BUREAU) : L'Y AJOUTER
```


## 5g.2 Un filtre qui retrace pendant le dialogue

**Le principe** (Inside Macintosh I-415). `ModalDialog` ne retrace que le dialogue. Une application qui veut voir ses autres fenêtres à jour pendant ce temps passe un `filterProc`. Sur la mise à jour d'une de ses fenêtres, celui-ci la trace et rend faux. Depuis le lot 5f, `MODAL_DIALOG` acquitte les mises à jour que le filtre n'a pas traitées et les redemande à la fin.

**Dans `MODAL_DIALOG`.** La fenêtre n'est plus notée pour la fin si sa mise à jour n'a plus rien de visible à tracer, c'est-à-dire si la région de visibilité est vide entre `BEGIN_UPDATE` et `END_UPDATE`. C'est le cas quand le filtre l'a déjà tracée. C'est aussi le cas quand tout ce qui était à tracer est sous le dialogue : sa disparition le découvrira. Sans ce test, la fenêtre aurait été tracée deux fois.

`src/impl_sys/kalinda-dialogs-impl.adb`, ligne 447 après le lot 5f. **Ancre :** `procedure NOTE_AUTRE ( W :WINDOW ) is`

Bloc à remplacer :
```ada
  procedure NOTE_AUTRE ( W :WINDOW ) is
```
Bloc à insérer :
```ada
  procedure NOTE_AUTRE ( W :WINDOW ) is
    VIDE  : BOOLEAN;
```

`src/impl_sys/kalinda-dialogs-impl.adb`, ligne 453 après le lot 5f. **Ancre :** `NOTE_AUTRE : END_UPDATE( W );`

Bloc à remplacer :
```ada
    END_UPDATE( W );
```
Bloc à insérer :
```ada
    VIDE := EMPTY_RGN( PORT_OF( W ).all.all.O.VIS_RGN );     --| LOT 5G : RIEN DE VISIBLE A TRACER : LE FILTRE DU
    END_UPDATE( W );                                         --| PROGRAMME L'A FAIT (BONJOUR), OU TOUT EST SOUS LE
    if VIDE then                                             --| DIALOGUE (SA DISPARITION LE DECOUVRIRA) : PAS DE
      return;                                                --| SECOND TRACE A LA FIN
    end if;
```


**Le filtre est de niveau bibliothèque.** `MODAL_DIALOG` appelle le filtre par son adresse (`for MY_FILTER use at FILTER`), sans lien statique. Une procédure imbriquée dans `BONJOUR` qui lirait ses variables (la fenêtre, le document) lirait n'importe quoi. Tout ce que trace la fenêtre de Bonjour passe donc dans un paquetage, **`BONJOUR_FENETRE`** : la fenêtre, le document, les indicateurs, `DESSINE`, `METS_A_JOUR`, et `FILTRE`. Le filtre remplace le filtre standard : il traite aussi la touche Retour (OK, le bouton clignote).

La fenêtre de Bonjour gagne une ligne : « Pendant la question : retracée (touche F) ». Les lignes du document descendent de 12 points.

### `bonjour.adb`

`src/appli/bonjour.adb`, lignes 20–24 après le lot 5f. **Ancre :** `LA TOUCHE I LUI FAIT IGNORER LA DEMANDE ... (fin de l'en-tête), puis les with`

Bloc à remplacer :
```ada
--        LA TOUCHE I LUI FAIT IGNORER LA DEMANDE (LE COMPORTEMENT DU LOT 5B) : LE BUREAU DOIT ALORS IMPOSER SA FIN.

with UNCHECKED_CONVERSION, SYSTEM;
with CALENDAR, TYPES, MEMORY, KALINDA, COMPTEUR;
use  TYPES, KALINDA;
```
Bloc à insérer :
```ada
--        LA TOUCHE I LUI FAIT IGNORER LA DEMANDE (LE COMPORTEMENT DU LOT 5B) : LE BUREAU DOIT ALORS IMPOSER SA FIN.
--        LOT 5G : LA FENETRE ET CE QU'ELLE MONTRE PASSENT DANS LE PAQUETAGE BONJOUR_FENETRE, POUR QUE LA QUESTION D'ARRET
--        AIT UN FILTRE (FILTRE) QUI RETRACE LA FENETRE PENDANT LE DIALOGUE, AU LIEU D'ATTENDRE SA FIN ; LA TOUCHE F
--        LE MET EN SERVICE OU HORS SERVICE.

with UNCHECKED_CONVERSION, SYSTEM;
with CALENDAR, TYPES, MEMORY, KALINDA, COMPTEUR, BONJOUR_FENETRE;
use  TYPES, KALINDA, BONJOUR_FENETRE;
```

`src/appli/bonjour.adb`, lignes 33–41 après le lot 5f. **Ancre :** `les variables, après CADRE : W : WINDOW; ... IGNORE_ARRET` (`W`, `NB_DOCS`, `DOC_NOM`, `DOC_TEXTE`, `DOC_LONGUEUR` et `IGNORE_ARRET` passent dans `BONJOUR_FENETRE`)

Bloc à remplacer :
```ada
  W                                     : WINDOW;
  E                                     : EVENT_RECORD;
  FINI                                  : BOOLEAN           := FALSE;
  NB_DOCS                     : NATURAL           := 0;
  MESSAGE_RECU                : APP_MESSAGE                 := APP_OPEN;
  DOC_NOM                     : FILNAM;
  DOC_TEXTE                             : STRING( 1 .. 50 ) := ( others => ' ' );
  DOC_LONGUEUR                          : NATURAL           := 0;
  IGNORE_ARRET                          : BOOLEAN           := FALSE;  --| LOT 5F : TOUCHE I
```
Bloc à insérer :
```ada
  E                                     : EVENT_RECORD;
  FINI                                  : BOOLEAN           := FALSE;
  MESSAGE_RECU                : APP_MESSAGE                 := APP_OPEN;
```

`src/appli/bonjour.adb`, lignes 49–86 après le lot 5f. **Ancre :** `function IMAGE ( N :NATURAL ) return STRING is ... end DESSINE;`

Bloc à supprimer :
```ada
  function IMAGE ( N :NATURAL ) return STRING is
    I                                   : constant STRING   := NATURAL'IMAGE( N );
  begin
    return I( 2 .. I'LAST );
  end IMAGE;


  procedure LIGNE ( V :SHORT; S :STRING ) is
  begin
    MOVE_TO( ( H=> 16, V=> V ) );
    DRAW_STRING( S );
  end LIGNE;


  procedure DESSINE is
  begin
    LIGNE(  24, "Bonjour ! Je suis une application charg" & E_AIGU & "e" );
    LIGNE(  42, "depuis l'h" & O_CIRC & "te, lancement num" & E_AIGU & "ro " & IMAGE( COMPTEUR.LANCEMENTS ) & "." );
    LIGNE(  60, "Ma zone : " & IMAGE( NATURAL( MEMORY."/"( MEMORY.FREE_MEM, 1024 ) ) ) & " Ko libres." );
    LIGNE(  90, "Clic dans la fen" & E_CIRC & "tre ou Commande-Q : fin normale." );
    LIGNE( 108, "Case de fermeture : EXIT_TO_SHELL." );
    LIGNE( 126, "Touche E : exception non trait" & E_AIGU & "e." );
    if IGNORE_ARRET then
      LIGNE( 144, "Demande de fin du Bureau : ignor" & E_AIGU & "e (touche I)." );
    else
      LIGNE( 144, "Demande de fin du Bureau : question (touche I)." );
    end if;
    LIGNE( 162, "Commande-O : ouvrir, Commande-S : enregistrer." );
    if NB_DOCS = 0 then
      LIGNE( 192, "Aucun document." );
    else
      LIGNE( 192, "Document : " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) )
                  & " (" & IMAGE( NB_DOCS ) & " en tout)" );
      LIGNE( 210, '"' & DOC_TEXTE( 1 .. DOC_LONGUEUR ) & '"' );
    end if;
  end DESSINE;


```

`src/appli/bonjour.adb`, ligne 212 après le lot 5f. **Ancre :** `QUESTION_ARRET : ITEM := MODAL_DIALOG( DLG );`

Bloc à remplacer :
```ada
    ITEM := MODAL_DIALOG( DLG );
```
Bloc à insérer :
```ada
    ITEM := MODAL_DIALOG( DLG, FILTRE'ADDRESS );             --| LOT 5G : LE FILTRE DE BONJOUR_FENETRE
```

`src/appli/bonjour.adb`, lignes 266–269 après le lot 5f. **Ancre :** `la boucle, UPDATE_EVENT : if TO_WINDOW( E.MESSAGE ) = W then`

Bloc à remplacer :
```ada
        BEGIN_UPDATE( W );                                   --| ATTENDRONT LE RETOUR AU BUREAU
        ERASE_RECT( PORT_OF( W ).all.all.O.PORT_RECT );      --| LOT 5E : EFFACER AVANT DE TRACER (LIMITE A LA
        DESSINE;                                             --| REGION A METTRE A JOUR) : LE TEXTE CHANGE
        END_UPDATE( W );
```
Bloc à insérer :
```ada
        METS_A_JOUR;                                         --| ATTENDRONT LE RETOUR AU BUREAU
```

`src/appli/bonjour.adb`, ligne 296 après le lot 5f. **Ancre :** `la boucle, KEY_DOWN, touche I : INVAL_RECT( PORT_OF( W ).all.all.O.PORT_RECT );`

Bloc à remplacer :
```ada
        INVAL_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
```
Bloc à insérer :
```ada
        INVAL_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
      elsif E.VALUE mod 256 = CHARACTER'POS( 'f' ) or E.VALUE mod 256 = CHARACTER'POS( 'F' ) then
        RETRACE := not RETRACE;                              --| LOT 5G : LE FILTRE DE LA QUESTION D'ARRET
        INVAL_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
```


## 5g.3 Les icônes

Elles sont dessinées pixel à pixel en 32 × 32. Leur masque est calculé à la pose (`scripts/icone_pbm.py` : la silhouette pleine).
- **Bonjour** : une bulle aux coins arrondis, ombrée à droite et en bas, avec sa queue ; dedans, un visage qui sourit.
- **Document de Bonjour** (`TEXT`) : la page cornée, des lignes de texte, et la même bulle en petit.
- **Horloge** : un réveil, avec deux cloches détachées du boîtier par un liseré blanc, le bouton de sonnerie, douze repères (quatre traits, huit points), les aiguilles à dix heures dix et deux pieds.

![Les trois icônes, à la taille réelle dans une fenêtre du Bureau](KALINDA_LOT_5G_icones.png)

## 5g.4 Le volume de référence `FA.xz`

Le banc (`scripts/essai_x11.sh`) décompresse `FA.xz` pour chaque scénario, puis y pose les applications, les documents et les dossiers dont le scénario a besoin. Le fichier n'était pas dans le dépôt. Un FA d'essais ne convient pas : il porte déjà des applications, avec des chemins de l'hôte, et les positions des icônes seraient décalées.

Le nouveau `FA.xz` est fait par KALINDA lui-même. On insère un fichier vierge de 1 474 560 octets, on l'initialise sous le nom `DISQUE_1` (Initialiser), puis on éteint. Il fait 964 octets compressé et n'a pas le défaut du bloc 45 (`repare_volume_lot0.py` : « sans défaut, 2824 blocs libres »). Les positions des scénarios s'y retrouvent, par exemple, dans `dossiers` : Vide 93, Ancien 176, Dossiers 260, Partant 338.

Ajoute-le au dépôt avec `git add -f FA.xz` si `*.xz` est ignoré chez toi. `git apply` le crée à partir du patch, qui le porte en binaire.

## 5g.5 Essais

Nouveau scénario **`ouverts`** (38 au total) :
1. Partant et Ancien sont ouverts ; Partant est tiré dans la fenêtre d'Ancien, puis Ancien sur le bureau : les deux fenêtres restent.
2. Vide, ouvert, est jeté à la Corbeille : sa fenêtre se ferme.
3. Le volume est jeté, puis réinséré : Ancien est toujours sur le bureau, avec Partant dedans.

**`dossiers`** : Partant, rangé par le programme dans Renomme, garde sa fenêtre, et Renomme le montre ouvert.

**`refus`** : la question d'arrêt est posée avec la fenêtre de Bonjour tracée. Après Annuler, la touche F retire le filtre, et la seconde question est posée avec la fenêtre blanche.

**Régression** sur le nouveau `FA.xz` :
- les 38 scénarios : `arret`, `barres` et `refus` finissent sur le code 0, les autres restent vivants ;
- dans les consoles, aucune exception, sauf celles que Bonjour déclenche exprès (touche E, `application` et `multiprogramme`) ;
- `persistance2` à `persistance7` : les douze sessions finissent sur le code 0 ;
- `essai_catalogue.sh` : « BILAN 0 ECHEC(S) », 64 puis 11 contrôles réussis.

## Le paquetage `BONJOUR_FENETRE` (en entier)

```ada
--        BONJOUR_FENETRE               LA FENETRE DE BONJOUR ET CE QU'ELLE MONTRE (LOT 5G)
--
--        TOUT CE QUE TRACE LA FENETRE EST ICI, AU NIVEAU BIBLIOTHEQUE, ET NON DANS LA PROCEDURE PRINCIPALE : LE FILTRE DE
--        DIALOGUE (FILTRE) EST APPELE PAR SON ADRESSE, SANS LIEN STATIQUE, ET NE PEUT DONC PAS ETRE UNE PROCEDURE IMBRIQUEE
--        QUI LIRAIT LES VARIABLES DE BONJOUR. C'EST LE "filterProc" D'INSIDE MACINTOSH (I-415), UNE PROCEDURE GLOBALE.

with TYPES, KALINDA;
use  TYPES, KALINDA;

          package             BONJOUR_FENETRE               is

  W                           : WINDOWS.WINDOW;
  NB_DOCS           : NATURAL           := 0;
  DOC_NOM           : FILNAM;
  DOC_TEXTE                   : STRING( 1 .. 50 ) := ( others => ' ' );
  DOC_LONGUEUR                : NATURAL           := 0;
  IGNORE_ARRET                : BOOLEAN           := FALSE;  --| LOT 5F : TOUCHE I
  RETRACE           : BOOLEAN           := TRUE;             --| LOT 5G : TOUCHE F ; LE FILTRE RETRACE LA FENETRE

  function  IMAGE   ( N :NATURAL )                return STRING;  --| N EN CHIFFRES, SANS LE BLANC DE TETE
  procedure LIGNE   ( V :SHORT; S :STRING );                 --| UNE LIGNE DE TEXTE A LA HAUTEUR V
  procedure DESSINE;                                         --| LE TEXTE DE LA FENETRE (PORT COURANT)
  procedure METS_A_JOUR;                                     --| SA MISE A JOUR : BEGIN_UPDATE, EFFACER, DESSINE
  procedure FILTRE  ( D :DIALOGS.DIALOG; EVT :EVENTS.EVENT_RECORD;  --| LE FILTRE DE LA QUESTION D'ARRET : LA MISE A JOUR DE
                                ITEM_HIT :out DIALOGS.ITEM_ID; GOT :out BOOLEAN );  --| LA FENETRE (SI RETRACE), ET LE RETOUR COMME OK

end       BONJOUR_FENETRE;
```

```ada
--        BONJOUR_FENETRE               LA FENETRE DE BONJOUR ET CE QU'ELLE MONTRE (LOT 5G)

with UNCHECKED_CONVERSION;
with MEMORY, COMPTEUR;

          package body        BONJOUR_FENETRE               is

  use DRAW, WINDOWS, EVENTS;

  function TO_WINDOW                    is new UNCHECKED_CONVERSION( MEMORY.HDL, WINDOW );
  function TO_CONTROL                   is new UNCHECKED_CONVERSION( MEMORY.HDL, CONTROLS.CONTROL );


  function IMAGE ( N :NATURAL ) return STRING is
    I                                   : constant STRING   := NATURAL'IMAGE( N );
  begin
    return I( 2 .. I'LAST );
  end IMAGE;


  procedure LIGNE ( V :SHORT; S :STRING ) is
  begin
    MOVE_TO( ( H=> 16, V=> V ) );
    DRAW_STRING( S );
  end LIGNE;


  procedure DESSINE is
  begin
    LIGNE(  24, "Bonjour ! Je suis une application charg" & E_AIGU & "e" );
    LIGNE(  42, "depuis l'h" & O_CIRC & "te, lancement num" & E_AIGU & "ro " & IMAGE( COMPTEUR.LANCEMENTS ) & "." );
    LIGNE(  60, "Ma zone : " & IMAGE( NATURAL( MEMORY."/"( MEMORY.FREE_MEM, 1024 ) ) ) & " Ko libres." );
    LIGNE(  90, "Clic dans la fen" & E_CIRC & "tre ou Commande-Q : fin normale." );
    LIGNE( 108, "Case de fermeture : EXIT_TO_SHELL." );
    LIGNE( 126, "Touche E : exception non trait" & E_AIGU & "e." );
    if IGNORE_ARRET then
      LIGNE( 144, "Demande de fin du Bureau : ignor" & E_AIGU & "e (touche I)." );
    else
      LIGNE( 144, "Demande de fin du Bureau : question (touche I)." );
    end if;
    if RETRACE then                                          --| LOT 5G
      LIGNE( 162, "Pendant la question : retrac" & E_AIGU & "e (touche F)." );
    else
      LIGNE( 162, "Pendant la question : en attente (touche F)." );
    end if;
    LIGNE( 180, "Commande-O : ouvrir, Commande-S : enregistrer." );
    if NB_DOCS = 0 then
      LIGNE( 204, "Aucun document." );
    else
      LIGNE( 204, "Document : " & DOC_NOM.S( 1 .. NATURAL( DOC_NOM.LEN ) )
                      & " (" & IMAGE( NB_DOCS ) & " en tout)" );
      LIGNE( 222, '"' & DOC_TEXTE( 1 .. DOC_LONGUEUR ) & '"' );
    end if;
  end DESSINE;


  procedure METS_A_JOUR is                                   --| LOT 5E : EFFACER AVANT DE TRACER (LIMITE A LA
  begin                                                      --| REGION A METTRE A JOUR) : LE TEXTE CHANGE
    BEGIN_UPDATE( W );
    ERASE_RECT( PORT_OF( W ).all.all.O.PORT_RECT );
    DESSINE;
    END_UPDATE( W );
  end METS_A_JOUR;


  procedure FILTRE ( D :DIALOGS.DIALOG; EVT :EVENTS.EVENT_RECORD;  --| LOT 5G : COMME LE filterProc D'UNE APPLICATION DU
                         ITEM_HIT :out DIALOGS.ITEM_ID; GOT :out BOOLEAN ) is  --| MACINTOSH. MODAL_DIALOG DIFFERE LES MISES A JOUR
    use DIALOGS, CONTROLS;                                   --| DES AUTRES FENETRES DU PROGRAMME JUSQU'A LA FIN DU
    TYP                                 : ITEM_TYPE;         --| DIALOGUE ; LE FILTRE TRACE LA SIENNE TOUT DE SUITE
    ACTIF                     : BOOLEAN;                     --| ET REND FAUX (MODAL_DIALOG CONTINUE). UN FILTRE
    H                                   : MEMORY.HDL;        --| REMPLACE LE FILTRE STANDARD : LE RETOUR EST AUSSI
    BOITE                     : RECT;                        --| TRAITE ICI (OK, LE BOUTON CLIGNOTE)
  begin
    ITEM_HIT := NO_ITEM_ID;
    GOT      := FALSE;
    if EVT.WHAT = UPDATE_EVENT and then TO_WINDOW( EVT.MESSAGE ) = W and then RETRACE then
      METS_A_JOUR;
    elsif EVT.WHAT = KEY_DOWN and then CHAR'VAL( EVT.VALUE mod 256 ) = ASCII.CR then
      GET_D_ITEM( D, OK, TYP, ACTIF, H, BOITE );
      if TYP = DIALOGS.BUTTON then
          HILITE_CONTROL( TO_CONTROL( H ), BUTTON_OR_BOX );
          delay 0.13;
          HILITE_CONTROL( TO_CONTROL( H ), NOTHING );
      end if;
      ITEM_HIT := OK;
      GOT      := TRUE;
    end if;
  end FILTRE;

end       BONJOUR_FENETRE;
```
