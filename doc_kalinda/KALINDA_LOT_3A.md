# KALINDA — Lot 3a : copie (Dupliquer), touche Suppr, curseur obscurci

Base : lot 2f appliqué. Patch : `KALINDA_LOT_3A.patch`, 13 fichiers (+374 / −18 lignes), dont un module nouveau en deux fichiers.

Les numéros de ligne se rapportent à l'état après le lot 2f. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Fins de ligne et codage :
- en LF : `kalinda-files-impl-sync.adb`, `kalinda-files-impl-caches.adb`, `essai_catalogue.adb` et le module nouveau ;
- en CRLF : les autres ;
- en ISO-8859-1 : `kalinda-text_edit-impl.adb` et `kalinda-draw-impl.adb`.

## Objet

Ce lot ouvre la traduction du Pascal restant (lot 3) par la **copie**. Le moteur est un module à part, utilisable sans Finder, que le banc du catalogue éprouve octet par octet. Le Finder s'en sert pour **Dupliquer**. La copie d'un volume à l'autre en dépend aussi, mais il lui faut un second lecteur pour être essayée : je propose de la traiter au lot 3b.

Ce lot traite aussi tes deux remarques sur l'édition des noms.

Enfin, en éprouvant la copie, deux défauts anciens de `FILES` sont apparus : une lecture ne faisait pas avancer la marque, et le cache des blocs levait `CONSTRAINT_ERROR` au bout de 126 pages neuves.

| Domaine | Avant | Après |
|---|---|---|
| File ▸ Duplicate (⌘D) | sans effet, toujours grisé | « Copie de NOM » (en profondeur pour un dossier), décalé de 16 points et sélectionné ; actif dès qu'un élément d'une fenêtre est sélectionné |
| Clic sur des icônes qui se recouvrent | l'élément de dessous était pris | celui du dessus, comme sur le Macintosh |
| Touche Suppr dans un nom | insérait un caractère (symbole manquant) | supprime le caractère après le point d'insertion, ou la sélection |
| Tabulation, Échappement dans un nom | insérés | ignorés |
| Curseur pendant l'édition | restait sur le texte et masquait le trait d'insertion | caché pendant la frappe et quand la souris est immobile ; il revient au premier mouvement |
| Lectures successives (`INPUT`) | relisaient toujours le même endroit | la marque avance |
| Plus de 126 blocs neufs dans une session | `CONSTRAINT_ERROR` dans le cache | rotation correcte des pages |

![Dupliquer : la copie sélectionnée, son contenu, puis renommée avec Suppr](KALINDA_LOT_3A_dupliquer.png)

## Ce qu'il faut savoir sur les parties ressources

Dans KALINDA, la partie ressources d'un fichier n'est pas une seconde branche du même enregistrement, comme sur HFS : c'est **un élément du catalogue à part, nommé `#NOM`**. C'est le cas, par exemple, de `#Desktop`, que le Finder crée et rend invisible. `SYNC_OPEN` cherche l'enregistrement bureau sous le nom exact ; ouvrir `"#F"` ne fonctionne donc que si `#F` a été créé.

La copie suit cette convention :
- `COPIE` d'un fichier `NOM` copie aussi `#NOM`, s'il existe ;
- la copie d'un dossier copie chaque élément tel qu'il est, `#NOM` compris.

Je n'ai pas changé ce modèle. On pourra en discuter : le rapprocher de HFS demanderait de toucher `SYNC_OPEN`, `RESOURCES` et le format.

---

## 3a.1 Module nouveau `COPIE_FICHIERS` (`src/finder/copie_fichiers.ads`, `.adb`)

C'est le module `COPIE_FICHIERS_` de la version Pascal, dont seul le nom subsistait en commentaire. Il ne dépend que de l'interface `KALINDA`.

**Copie d'un fichier.** Le contenu est copié par blocs de 512 octets, puis octet par octet pour la fin, après une réservation de la taille en une fois (`SET_SIZE`). Une copie interrompue (volume plein) est retirée.

**Informations bureau (FINFO).** Celles de la source sont reportées sur la copie : icône, lieu, indicateurs, dates, type et créateur, rectangle et défilement de la fenêtre. Sont conservés ceux de la copie : les identificateurs et la valence. `SET_F_INFO` écrit le FINFO entier ; reporter celui de la source tel quel aurait donc donné à la copie l'identificateur de l'original.

Je l'ai écrit en entier, plutôt qu'en ancres, puisqu'il est nouveau.

**`copie_fichiers.ads`**
```ada
--        1         2         3         4         5         6         7         8         9         10        11        12
--
--        COPIE_FICHIERS                COPIE D'UN FICHIER OU D'UN DOSSIER (EN PROFONDEUR) PAR L'INTERFACE FILES.
--
--        C'EST LE MODULE COPIE_FICHIERS_ DE LA VERSION PASCAL. IL NE DEPEND QUE DE L'INTERFACE KALINDA : LE FINDER
--        S'EN SERT (DUPLIQUER, PLUS TARD COPIER D'UN VOLUME A L'AUTRE) ET LE BANC essai_catalogue L'EPROUVE SANS FINDER.

with KALINDA;
use  KALINDA;

                    package                       COPIE_FICHIERS                          is

  procedure COPIE             ( NOM :STRING; DE :FILES.FOLDER;                                                --| COPIER L'ELEMENT NOM DU DOSSIER DE DANS LE DOSSIER VERS,
                                          NOUVEAU :STRING; VERS :FILES.FOLDER );                                        --| SOUS LE NOM NOUVEAU. UN FICHIER : SES DONNEES, SA PARTIE
                                                                                                                                  --| RESSOURCES "#NOM" S'IL Y EN A UNE, SON FINFO ; UN DOSSIER :
                                                                                                                                  --| SON FINFO ET TOUT SON CONTENU.
                                                                                                                                  --| USE_ERROR SI NOUVEAU EXISTE DEJA DANS VERS (RIEN N'EST
                                                                                                                                  --| ALORS CREE), OU POUR LA RACINE ET LA CORBEILLE ;
                                                                                                                                  --| NAME_ERROR SI NOM N'EXISTE PAS DANS DE.
end                           COPIE_FICHIERS;
```

**`copie_fichiers.adb`**
```ada
--        1         2         3         4         5         6         7         8         9         10        11        12
--
--        COPIE_FICHIERS                CORPS : COPIE PAR BLOCS DE 512 OCTETS, PUIS OCTET PAR OCTET POUR LA FIN DE CHAQUE PARTIE.

with IO_EXCEPTIONS;
with TYPES, KALINDA;
use  TYPES, KALINDA.FILES;

                    package body                  COPIE_FICHIERS                          is

  procedure LIT_BLOC                    is new FILES.INPUT ( TYPES.DISK_BLOC );
  procedure ECRIT_BLOC        is new FILES.OUTPUT( TYPES.DISK_BLOC );
  procedure LIT_OCTET                   is new FILES.INPUT ( TYPES.UBYTE );
  procedure ECRIT_OCTET       is new FILES.OUTPUT( TYPES.UBYTE );


          -------------
          procedure                     COPIE_PARTIE                  ( SOURCE :STRING; DE :FOLDER;                     --| RECOPIER UNE PARTIE (DONNEES "NOM", RESSOURCES "#NOM")
                                                                        CIBLE  :STRING; VERS :FOLDER )                  --| D'UN FICHIER DANS LA MEME PARTIE D'UN FICHIER EXISTANT
          -------------
is
  S, D              : FILE_TYPE;
  N                 : NATURAL;
  B                 : TYPES.DISK_BLOC;
  O                 : TYPES.UBYTE;
begin
  OPEN( S, IN_FILE, SOURCE, "", DE );
  N := SIZE( S );
  if N > 0 then
    OPEN( D, INOUT_FILE, CIBLE, "", VERS );
    SET_SIZE( D, N );                                                                                                   --| RESERVER LA PLACE EN UNE FOIS
    for I in 1 .. N / TYPES.STD_BLK_SIZE loop
      LIT_BLOC  ( S, B );
      ECRIT_BLOC( D, B );
    end loop;
    for I in 1 .. N mod TYPES.STD_BLK_SIZE loop                                                               --| LA FIN, OCTET PAR OCTET
      LIT_OCTET  ( S, O );
      ECRIT_OCTET( D, O );
    end loop;
    CLOSE( D );
  end if;
  CLOSE( S );
exception
  when others =>                                                                                              --| NE PAS LAISSER DE FICHIER OUVERT
    if IS_OPEN( D ) then CLOSE( D ); end if;
    if IS_OPEN( S ) then CLOSE( S ); end if;
    raise;
end       COPIE_PARTIE;
          -------------


          -------------
          procedure                     REPORTE_INFO                  ( NOM :STRING; DE :FOLDER;                        --| L'INFORMATION BUREAU DE LA SOURCE SUR LA COPIE : ICONE,
                                                                        NOUVEAU :STRING; VERS :FOLDER )                 --| LIEU, INDICATEURS, DATES, TYPE ET CREATEUR, FENETRE. LES
          -------------                                                                                                           --| IDENTIFICATEURS ET LA VALENCE DE LA COPIE SONT GARDES
is                                                                                                                                --| (SET_F_INFO ECRIT LE FINFO ENTIER)
  FS, FD            : FINFO;
begin
  GET_F_INFO( ":" & NOM, DE, FS );
  GET_F_INFO( ":" & NOUVEAU, VERS, FD );
  FD.ICON_LOCUS               := FS.ICON_LOCUS;
  FD.ICON_ID                  := FS.ICON_ID;
  FD.FLAGS                    := FS.FLAGS;
  FD.FLAGS( OPENED )          := FALSE;                                                                                 --| LA COPIE N'EST NI OUVERTE NI SELECTIONNEE
  FD.FLAGS( SELECTED )        := FALSE;
  FD.FLAGS( MOUSE_IS_OVER ) := FALSE;
  FD.CREATION_DATE  := FS.CREATION_DATE;                                                                                --| COMME LE FINDER : LES DATES SUIVENT LA COPIE
  FD.MODIF_DATE               := FS.MODIF_DATE;
  case FS.ELTYP is
    when FILE_ELT =>
      FD.FILETYPE   := FS.FILETYPE;
      FD.CREATOR    := FS.CREATOR;
    when FOLDER_ELT =>
      FD.WIN_PORT_RECT        := FS.WIN_PORT_RECT;
      FD.SCROLL_POS := FS.SCROLL_POS;
  end case;
  SET_F_INFO( ":" & NOUVEAU, VERS, FD );
end       REPORTE_INFO;
          -------------


          -------------
          procedure                     COPIE_ELEMENT                 ( NOM :STRING; DE :FOLDER;                        --| COPIER UN ELEMENT DU CATALOGUE : UN FICHIER (LA PARTIE
                                                                        NOUVEAU :STRING; VERS :FOLDER )                 --| QUE DESIGNE SON NOM : DONNEES "NOM", RESSOURCES "#NOM"),
          -------------                                                                                                           --| OU UN DOSSIER AVEC TOUT SON CONTENU, ELEMENT PAR ELEMENT
is
  CI                : CATINFO := GET_CAT_INFO( ":" & NOM, DE );                                                         --| NAME_ERROR SI LA SOURCE N'EXISTE PAS
begin
  if CI.ELTTYPE = FOLDER_ELT then
    if CI.IFOL <= 2 then                                                                                                --| NI LA RACINE NI LA CORBEILLE
      raise IO_EXCEPTIONS.USE_ERROR;
    end if;
    CREATE( ":" & NOUVEAU & ":", VERS );                                                                                --| USE_ERROR SI LE NOM EST PRIS
    declare
      SRC : constant FOLDER   := ACCESS_FOLDER( ":" & NOM, DE );
      DST : constant FOLDER   := ACCESS_FOLDER( ":" & NOUVEAU, VERS );
      I             : POSITIVE                    := 1;
    begin
      loop                                                                                                                        --| LE CONTENU, SOUS LES MEMES NOMS (LES PARTIES RESSOURCES
        declare                                                                                                         --| "#NOM" SONT DES ELEMENTS COMME LES AUTRES)
          C         : CATINFO;
        begin
          begin
            C := GET_CAT_INFO( ":", SRC, I );
          exception
            when IO_EXCEPTIONS.END_ERROR => exit;
          end;
          declare
            N       : constant STRING   := C.NAME.S( 1 .. NATURAL( C.NAME.LEN ) );
          begin
            COPIE_ELEMENT( N, SRC, N, DST );
          end;
        end;
        I := I + 1;
      end loop;
    end;
  else
    CREATE( ":" & NOUVEAU, VERS );                                                                                      --| USE_ERROR SI LE NOM EST PRIS
    begin
      COPIE_PARTIE( ":" & NOM, DE, ":" & NOUVEAU, VERS );
    exception
      when others =>                                                                                                    --| COPIE INCOMPLETE (VOLUME PLEIN ...) :
        declare                                                                                                         --| LA RETIRER
          V         : FOLDER  := VERS;
        begin
          CAT_DELETE( ":" & NOUVEAU, V );
        end;
        raise;
    end;
  end if;
  REPORTE_INFO( NOM, DE, NOUVEAU, VERS );
end       COPIE_ELEMENT;
          -------------


          -----
          procedure                     COPIE                         ( NOM :STRING; DE :FOLDER;                        --| L'ELEMENT, PUIS, POUR UN FICHIER, SA PARTIE RESSOURCES
                                                                        NOUVEAU :STRING; VERS :FOLDER )                 --| "#NOM" SI ELLE EXISTE (DANS KALINDA C'EST UN ELEMENT DU
          -----                                                                                                                   --| CATALOGUE A PART, COMME LE "#Desktop" DU BUREAU)
is
begin
  COPIE_ELEMENT( NOM, DE, NOUVEAU, VERS );
  if GET_CAT_INFO( ":" & NOM, DE ).ELTTYPE = FILE_ELT
     and then NOM( NOM'FIRST ) /= '#' then
    declare
      CI  : CATINFO;
    begin
      CI := GET_CAT_INFO( ":#" & NOM, DE );
      COPIE_ELEMENT( "#" & NOM, DE, "#" & NOUVEAU, VERS );
    exception
      when IO_EXCEPTIONS.NAME_ERROR => null;                                                                  --| PAS DE PARTIE RESSOURCES
    end;
  end if;
end       COPIE;
          -----

end                           COPIE_FICHIERS;
```

## 3a.2 Dupliquer (`finder_code.adb`, `finder_code-moves.adb`, `finder_code-lists.adb`)

`src/finder/finder_code.adb`, ligne 8 après le lot 2f. **Ancre :** `with FLOPPY_DRVR;`

Bloc à remplacer :
```ada
with      FLOPPY_DRVR;
```
Bloc à insérer :
```ada
with      FLOPPY_DRVR;
with      COPIE_FICHIERS;                                    --| COPIE D'UN FICHIER OU D'UN DOSSIER (DUPLIQUER)
```

`src/finder/finder_code.adb`, ligne 582 après le lot 2f. **Ancre :** `procedure DEPLACE_ELEMENTS ( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT );`

Bloc à remplacer :
```ada
  procedure DEPLACE_ELEMENTS            ( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT );
```
Bloc à insérer :
```ada
  procedure DEPLACE_ELEMENTS            ( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT );
  procedure DUPLIQUE_ELEMENTS;                               --| COPIER LES ELEMENTS SELECTIONNES DANS LEUR DOSSIER
```

`src/finder/finder_code.adb`, ligne 1515 après le lot 2f. **Ancre :** `when DUPLIQUER => null;`

Bloc à remplacer :
```ada
       when DUPLIQUER                   => null;
```
Bloc à insérer :
```ada
       when DUPLIQUER                   => MOVES.DUPLIQUE_ELEMENTS;
```

**`DUPLIQUE_ELEMENTS`**, après `DEPLACE_ELEMENTS`.
- **Nom :** « Copie de NOM », ou « Copie 2 de NOM » et ainsi de suite jusqu'à 9 si le nom est pris, coupé à 31 caractères.
- **Place :** décalée de 16 points.
- **Sélection :** l'original est désélectionné, la copie tracée et sélectionnée.
- **Exceptions :** les volumes et la Corbeille (liste du bureau) ne se dupliquent pas.

`src/finder/finder_code-moves.adb`, ligne 183 après le lot 2f. **Ancre :** `end DEPLACE_ELEMENTS;`

Bloc à remplacer :
```ada
end       DEPLACE_ELEMENTS;
```
Bloc à insérer :
```ada
end       DEPLACE_ELEMENTS;


procedure                     DUPLIQUE_ELEMENTS              --| DUPLIQUER (MENU FICHIER) : CHAQUE ELEMENT SELECTIONNE D'UNE
is                                                           --| FENETRE EST COPIE DANS SON DOSSIER SOUS LE NOM "Copie de
  LS                : FLIST             := CUR_LIST;         --| NOM" ("Copie 2 de NOM" ... SI LE NOM EST PRIS), DECALE DE
  SAVE_PORT         : GRAF_PORT         := GET_PORT;         --| 16 POINTS ; LES COPIES DEVIENNENT LA SELECTION, COMME DANS
  DECALAGE          : constant POINT    := (V=> 16, H=> 16);  --| LE FINDER

  function NOM_DE_COPIE ( NOM :STRING; RANG :POSITIVE ) return STRING is  --| "Copie de NOM", "Copie 2 de NOM" ..., COUPE A 31 CARACTERES
    function TETE return STRING is
    begin
      if RANG = 1 then return "Copie de "; end if;
      return "Copie" & POSITIVE'IMAGE( RANG ) & " de ";
    end TETE;
  begin
    declare
      C             : constant STRING   := TETE & NOM;
    begin
      if C'LENGTH > 31 then
        return C( C'FIRST .. C'FIRST + 30 );
      end if;
      return C;
    end;
  end NOM_DE_COPIE;

begin
  if LS = null or else LS = DESKTOP_LIST then                --| LES VOLUMES ET LA CORBEILLE NE SE DUPLIQUENT PAS
    return;
  end if;
  SET_PORT( LS.all.all.E.DRAW_PORT );
  for NELT in LS.all.all.T'RANGE loop                        --| BORNES PRISES AVANT LES AJOUTS : LES COPIES NE SONT PAS
    if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED )           --| ELLES-MEMES DUPLIQUEES
       and then not LS.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) then
      declare
        NOM                   : constant STRING   := LS.all.all.T( NELT ).NAME.S( 1 .. NATURAL( LS.all.all.T( NELT ).NAME.LEN ) );
        FOLD        : constant FOLDER   := LS.all.all.E.FOLD;
        FI                    : FINFO;
        NOUVEL      : FELT_REF;
      begin
        for RANG in 1 .. 9 loop                              --| PREMIER NOM LIBRE
          declare
            COPIE   : constant STRING   := NOM_DE_COPIE( NOM, RANG );
          begin
            COPIE_FICHIERS.COPIE( NOM, FOLD, COPIE, FOLD );
            GET_F_INFO( ":" & COPIE, FOLD, FI );
            FI.ICON_LOCUS := FI.ICON_LOCUS + DECALAGE;
            SET_F_INFO( ":" & COPIE, FOLD, FI );
            DESELECT( (LS, NELT) );                          --| L'ORIGINAL N'EST PLUS SELECTIONNE...
            ADD( FI, COPIE, LS, NOUVEL );
            DO_DRAW  ( NOUVEL );                             --| ...LA COPIE L'EST
            DO_SELECT( NOUVEL );
            exit;
          exception
            when IO_EXCEPTIONS.USE_ERROR => null;            --| NOM DEJA PRIS : RANG SUIVANT
          end;
        end loop;
      exception
        when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR => null;  --| COPIE IMPOSSIBLE (VOLUME PLEIN ...) : ELEMENT SUIVANT
      end;
    end if;
  end loop;
  CALC_BOX( LS );
  ACTIVATE_SCROLLERS( LS.all.all.NEXT.all.all.T( LS.all.all.E.ORIG_ELT_IDX ).INFO.WIN );
  SET_PORT( SAVE_PORT );
end       DUPLIQUE_ELEMENTS;
```

**`DO_SELECT`** : l'article Duplicate s'active pour un élément de fenêtre.

`src/finder/finder_code-lists.adb`, ligne 355 après le lot 2f. **Ancre :** `DO_SELECT … MENUS.ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( INFO ) );`

Bloc à remplacer :
```ada
    MENUS.ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( INFO ) );  --| AU MOINS UN ELEMENT SELECTIONNE PERMET DE DEMANDER DES INFORMATIONS
```
Bloc à insérer :
```ada
    MENUS.ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( INFO ) );  --| AU MOINS UN ELEMENT SELECTIONNE PERMET DE DEMANDER DES INFORMATIONS
    if THE_ELEMENT.LST /= DESKTOP_LIST then                  --| UN ELEMENT D'UNE FENETRE PEUT ETRE DUPLIQUE (PAS UN VOLUME
      MENUS.ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( DUPLIQUER ) );  --| NI LA CORBEILLE)
    end if;
```

**`FIND_ELEMENT`** parcourt la liste du dernier au premier. Le dernier tracé est au-dessus ; sans cela, un clic sur une copie décalée prenait le nom de l'original qu'elle recouvre.

`src/finder/finder_code-lists.adb`, ligne 217 après le lot 2f. **Ancre :** `FIND_ELEMENT … for NELT in IN_LIST.all.all.T'range loop`

Bloc à remplacer :
```ada
  for NELT in IN_LIST.all.all.T'range loop
```
Bloc à insérer :
```ada
  for NELT in reverse IN_LIST.all.all.T'range loop           --| DU DERNIER AU PREMIER : LE DERNIER TRACE EST AU-DESSUS (UNE COPIE DECALEE COUVRE LE NOM DE L'ORIGINAL)
```


## 3a.3 Édition des noms : Suppr, curseur

**`TE_KEY`** : l'effacement (8) et la suppression vers l'avant (127) partagent la même branche. Sans sélection, c'est le caractère avant ou après le point d'insertion qui part. La touche Suppr arrive en 127 du pilote X11 (`XK_Delete`).

`src/impl_sys/kalinda-text_edit-impl.adb`, lignes 1386–1392 après le lot 2f. **Ancre :** `TE_KEY … if KEY = ASCII.BS then`

Bloc à remplacer :
```ada
    if KEY = ASCII.BS then                                   --| LA TOUCHE BACKSPACE ENTRAINE UNE DESTRUCTION
      LONGINSEREE := 0;                                      --| DESTRUCTION PAS DE REMPLACEMENT
      if SS = SE then                                        --| DESTRUCTION AU POINT D'INSERTION
        if SS /= 0 then                                      --| PAS AU DEBUT
          SS := SS - 1;                                      --| RECULER
        end if;
      end if;
```
Bloc à insérer :
```ada
    if KEY = ASCII.BS or KEY = ASCII.DEL then                --| EFFACEMENT (8) OU SUPPRESSION VERS L'AVANT (127, TOUCHE
      LONGINSEREE := 0;                                      --| SUPPR : ELLE ETAIT INSEREE COMME UN CARACTERE) : PAS DE
      if SS = SE then                                        --| REMPLACEMENT ; SANS SELECTION, LE CARACTERE AVANT OU APRES
        if KEY = ASCII.BS then                               --| LE POINT D'INSERTION EST DETRUIT
          if SS /= 0 then
            SS := SS - 1;
          end if;
        elsif SE < TER.H_TEXT.all.all.E then
          SE := SE + 1;
        end if;
      end if;
```

**Curseur** : `TE_KEY` l'obscurcit à chaque frappe, comme les applications Macintosh appellent `ObscureCursor`. `TE_IDLE` l'obscurcit au clignotement si la souris n'a pas bougé depuis le précédent. C'est ce que tu proposais : le curseur caché tant qu'il est immobile.

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 100 après le lot 2f. **Ancre :** `CARET_DERN_MAJ : CALENDAR.TIME;`

Bloc à remplacer :
```ada
  CARET_DERN_MAJ              : CALENDAR.TIME;
```
Bloc à insérer :
```ada
  CARET_DERN_MAJ              : CALENDAR.TIME;
  SOURIS_IMMOBILE   : POINT             := (0, 0);           --| LIEU DE LA SOURIS AU DERNIER CLIGNOTEMENT DU TRAIT
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 962 après le lot 2f. **Ancre :** `TE_IDLE … if INTERVALLE > CARET_INTERVAL then`

Bloc à remplacer :
```ada
      if  INTERVALLE > CARET_INTERVAL  then                  --| TEMPS DE CLIGNOTER
```
Bloc à insérer :
```ada
      if  INTERVALLE > CARET_INTERVAL  then                  --| TEMPS DE CLIGNOTER
        if DRAW."="( EVENTS.GET_MOUSE, SOURIS_IMMOBILE ) then  --| SOURIS IMMOBILE DEPUIS LE CLIGNOTEMENT PRECEDENT : CACHER
          DRAW.OBSCURE_CURSOR;                               --| LE CURSEUR JUSQU'AU PROCHAIN MOUVEMENT (IL MASQUAIT LE TRAIT,
        end if;                                              --| ET LE TRAIT TRACE SOUS LUI ABIMAIT SA SAUVEGARDE)
        SOURIS_IMMOBILE := EVENTS.GET_MOUSE;
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1366 après le lot 2f. **Ancre :** `TE_KEY … if KEY = ASCII.NUL then return; end if;`

Bloc à remplacer :
```ada
  end if;
```
Bloc à insérer :
```ada
  end if;
  DRAW.OBSCURE_CURSOR;                                       --| COMME ObscureCursor : PAS DE CURSEUR SUR LE TEXTE PENDANT LA
                                                             --| FRAPPE ; IL REVIENT DES QUE LA SOURIS BOUGE
```

**`OBSCURE_CURSOR`** ne tenait pas : le premier `HIDE_CURSOR` / `SHOW_CURSOR` d'un tracé ramenait le curseur. Il est désormais obscurci jusqu'à ce que la souris quitte le lieu noté, comme `ObscureCursor`. L'indicateur `CURSOR_OBSCURED` existait déjà, mais n'était jamais mis.

`src/impl_sys/kalinda-draw-impl.adb`, ligne 312 après le lot 2f. **Ancre :** `CURSOR_OBSCURED : BOOLEAN := FALSE;`

Bloc à remplacer :
```ada
  CURSOR_OBSCURED                       : BOOLEAN                     := FALSE;  --| INDIQUE SI LE CURSEUR EST EFFACE DE L'ECRAN
```
Bloc à insérer :
```ada
  CURSOR_OBSCURED                       : BOOLEAN                     := FALSE;  --| CURSEUR OBSCURCI (ObscureCursor) : CACHE JUSQU'A CE QUE LA
  LIEU_OBSCURCI                         : POINT                       := (0, 0);  --| SOURIS QUITTE CE LIEU, MALGRE LES HIDE/SHOW DES TRACES
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 693 après le lot 2f. **Ancre :** `SHOW_CURSOR … CURSOR_LEVEL := CURSOR_LEVEL+1;`

Bloc à remplacer :
```ada
  CURSOR_LEVEL := CURSOR_LEVEL+1;                            --| NIVEAU DE VISIBILITE INCREMENTE
```
Bloc à insérer :
```ada
  CURSOR_LEVEL := CURSOR_LEVEL+1;                            --| NIVEAU DE VISIBILITE INCREMENTE
  if CURSOR_OBSCURED and then EVENTS.GET_MOUSE /= LIEU_OBSCURCI then  --| LA SOURIS A BOUGE : LE CURSEUR OBSCURCI REAPPARAIT
    CURSOR_OBSCURED := FALSE;
  end if;
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 698 après le lot 2f. **Ancre :** `SHOW_CURSOR … if not CURSOR_VISIBLE then`

Bloc à remplacer :
```ada
    if not CURSOR_VISIBLE then                               --| LE CURSEUR N'EST PAS VISIBLE, ON VA LE MONTRER
```
Bloc à insérer :
```ada
    if not CURSOR_VISIBLE and not CURSOR_OBSCURED then       --| LE CURSEUR N'EST PAS VISIBLE (NI OBSCURCI), ON VA LE MONTRER
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 743 après le lot 2f. **Ancre :** `OBSCURE_CURSOR … OBSCURCIR_OU_HIDE_CURSOR( FALSE );`

Bloc à remplacer :
```ada
  OBSCURCIR_OU_HIDE_CURSOR( FALSE );
```
Bloc à insérer :
```ada
  OBSCURCIR_OU_HIDE_CURSOR( FALSE );
  LIEU_OBSCURCI   := EVENTS.GET_MOUSE;                       --| LE CURSEUR RESTE CACHE TANT QUE LA SOURIS NE BOUGE PAS (IL
  CURSOR_OBSCURED := TRUE;                                   --| REAPPARAISSAIT AU PREMIER HIDE/SHOW D'UN TRACE)
```

**Finder** : un nom ne prend ni tabulation, ni échappement, ni autre caractère de commande. Seuls l'effacement et les flèches passent ; Suppr (127) est hors de cette plage.

`src/finder/finder_code-edit_cmds.adb`, ligne 358 après le lot 2f. **Ancre :** `SUIVI_ELEMENT_NAME_EDIT … end if; (après FIN_EDITION_NOM)`

Bloc à remplacer :
```ada
  end if;
```
Bloc à insérer :
```ada
  end if;
  if CAR < ' ' and CAR /= ASCII.BS and not ( CAR in ASCII.FS .. ASCII.US ) then  --| UN NOM NE PREND NI TABULATION NI ECHAPPEMENT NI AUTRE
    return;                                                  --| CARACTERE DE COMMANDE : SEULS L'EFFACEMENT ET LES FLECHES
  end if;                                                    --| SONT TRAITES (SUPPR, 127, N'EST PAS DANS CETTE PLAGE)
```


## 3a.4 `FILES` : marque, FCB, cache

**`SYNC_INPUT`** montait la marque de `NB_BYTES`, qui vaut 0 en fin de boucle. Deux `INPUT` successifs relisaient donc le même endroit. `RESOURCES` n'en souffrait pas, car il repositionne la marque avant chaque lecture.

`src/impl_sys/kalinda-files-impl-sync.adb`, ligne 867 après le lot 2f. **Ancre :** `SYNC_INPUT … FC.MARK := FC.MARK + LONG( NB_BYTES );`

Bloc à remplacer :
```ada
  FC.MARK    := FC.MARK + LONG( NB_BYTES );                  --| MONTER LA MARQUE
```
Bloc à insérer :
```ada
  FC.MARK    := LONG( NEW_MARK );                            --| MONTER LA MARQUE (NB_BYTES, ARRIVE A ZERO, LA LAISSAIT EN PLACE :
                                                             --| DEUX LECTURES SUCCESSIVES RELISAIENT LA MEME CHOSE)
```

**`SYNC_OPEN`** : sur un élément absent, le FCB pris au début restait occupé.

`src/impl_sys/kalinda-files-impl-sync.adb`, ligne 524 après le lot 2f. **Ancre :** `SYNC_OPEN … when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;`

Bloc à remplacer :
```ada
      when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
```
Bloc à insérer :
```ada
      when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND =>   --| ELEMENT ABSENT : RENDRE LE FCB PRIS PLUS HAUT (IL RESTAIT
        DEQUEUE_FREE_FCB( FILE );                            --| OCCUPE A CHAQUE OUVERTURE MANQUEE)
        raise IO_EXCEPTIONS.NAME_ERROR;
```

**`GETNEWPAGE`** prend la page la plus ancienne et la passe en tête, mais le double chaînage n'était tenu que d'un côté. Au bout de 126 pages neuves, la queue atteignait la page 1, de précédent 0, et `CACHE_PAGE( 0 )` levait `CONSTRAINT_ERROR`. Aucune session du Finder n'allait jusque-là ; la copie y arrive tout de suite.

`src/impl_sys/kalinda-files-impl-caches.adb`, lignes 193–195 après le lot 2f. **Ancre :** `GETNEWPAGE … CD.OLD := CACHE_PAGE( CD.PAG( N ).IPREC);`

Bloc à remplacer :
```ada
    CD.OLD          := CACHE_PAGE( CD.PAG( N ).IPREC);       --| REMONTER LA QUEUE AU PRECEDENT
    CD.PAG(N).INEXT := PAGE_INDEX( CD.RECENT );
    CD.RECENT       := N;                                    --| RECHAINER ET REMPLACER LA TETE
```
Bloc à insérer :
```ada
    if N /= CD.RECENT then                                   --| LA QUEUE PASSE EN TETE (PREMIER ENTRE, PREMIER SORTI). LE
      CD.OLD                  := CACHE_PAGE( CD.PAG( N ).IPREC );  --| CHAINAGE N'ETAIT TENU QUE D'UN COTE : APRES 126 PAGES
      CD.PAG( CD.OLD ).INEXT  := 0;                          --| NEUVES, LA QUEUE ATTEIGNAIT LA PAGE 1, DE PRECEDENT 0, ET
      CD.PAG( N ).IPREC       := 0;                          --| CACHE_PAGE( 0 ) LEVAIT CONSTRAINT_ERROR
      CD.PAG( N ).INEXT       := PAGE_INDEX( CD.RECENT );
      CD.PAG( CD.RECENT ).IPREC := PAGE_INDEX( N );
      CD.RECENT               := N;
    end if;
```


## 3a.5 Bancs d'essai

**Catalogue, phase 6C** : un dossier C contient :
- un fichier F de 1 300 octets (deux blocs et une fin) ;
- sa partie ressources `#F`, de 100 octets ;
- un sous-dossier D.

F reçoit un type et un créateur. Le banc vérifie ensuite que :
- les octets de F se relisent un par un ;
- C se copie en « Copie de C », où tout est relu octet par octet, type et créateur compris ;
- l'original est intact ;
- F se duplique dans C, avec ses ressources ;
- une copie sur un nom pris est refusée ;
- après destruction des deux arbres, tous les blocs sont rendus.

`src/essais/essai_catalogue.adb`, ligne 10 après le lot 2f. **Ancre :** `with ASM_CODE, TYPES, MEMORY, KALINDA, FLOPPY_DRVR;`

Bloc à remplacer :
```ada
with ASM_CODE, TYPES, MEMORY, KALINDA, FLOPPY_DRVR;
```
Bloc à insérer :
```ada
with ASM_CODE, TYPES, MEMORY, KALINDA, FLOPPY_DRVR, COPIE_FICHIERS;
```

`src/essais/essai_catalogue.adb`, ligne 332 après le lot 2f. **Ancre :** `(ligne vide avant PHASE 7)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

    TEXT_IO.PUT_LINE( "PHASE 6C : COPIE (COPIE_FICHIERS)" );
    declare
      procedure ECRIT is new FILES.OUTPUT( UBYTE );
      procedure LIT   is new FILES.INPUT ( UBYTE );
      F             : FILE_TYPE;
      O             : UBYTE;
      BON           : BOOLEAN;
      FI            : FINFO;
      C, K          : FOLDER;
      L6            : constant LONG     := LIBRES;

      procedure RELIT ( NOM :STRING; DANS :FOLDER; TAILLE, PAS, DEPART :NATURAL; LIBELLE :STRING ) is  --| RELIRE UNE PARTIE OCTET PAR OCTET (LA MARQUE DOIT AVANCER)
      begin
        OPEN( F, IN_FILE, NOM, "", DANS );
        CONTROLE( SIZE( F ) = TAILLE, LIBELLE & " : taille" );
        BON := TRUE;
        for I in 0 .. TAILLE - 1 loop
          LIT( F, O );
          if O /= UBYTE( ( I * PAS + DEPART ) mod 256 ) then BON := FALSE; end if;
        end loop;
        CLOSE( F );
        CONTROLE( BON, LIBELLE & " : contenu" );
      end RELIT;

    begin
      CREATE( ":C:", RACINE );
      CREATE( ":C:F", RACINE );
      CREATE( ":C:#F", RACINE );
      CREATE( ":C:D:", RACINE );
      C := ACCESS_FOLDER( ":C", RACINE );
      OPEN( F, INOUT_FILE, ":F", "", C );                    --| 1300 OCTETS DE DONNEES : DEUX BLOCS ET UNE FIN
      for I in 0 .. 1299 loop ECRIT( F, UBYTE( ( I * 7 ) mod 256 ) ); end loop;
      CLOSE( F );
      OPEN( F, INOUT_FILE, ":#F", "", C );                   --| 100 OCTETS DE RESSOURCES (ELEMENT "#F")
      for I in 0 .. 99 loop ECRIT( F, UBYTE( ( I * 3 + 1 ) mod 256 ) ); end loop;
      CLOSE( F );
      GET_F_INFO( ":F", C, FI );
      FI.FILETYPE := ('T','E','X','T');
      FI.CREATOR  := ('K','A','L','I');
      SET_F_INFO( ":F", C, FI );
      RELIT( ":F", C, 1300, 7, 0, "donnees de F relues" );

      COPIE_FICHIERS.COPIE( "C", RACINE, "Copie de C", RACINE );
      K := ACCESS_FOLDER( ":Copie de C", RACINE );
      CONTROLE( VALENCE( ":Copie de C" ) = 3, "copie de C : trois elements (F, #F, D)" );
      CONTROLE( VALENCE( ":Copie de C:D" ) = 0, "sous-dossier D copie" );
      RELIT( ":F", K, 1300, 7, 0, "donnees de F copiees" );
      RELIT( ":#F", K, 100, 3, 1, "ressources de F copiees" );
      GET_F_INFO( ":F", K, FI );
      CONTROLE( FI.FILETYPE = ('T','E','X','T') and FI.CREATOR = ('K','A','L','I'), "type et createur copies" );
      CONTROLE( VALENCE( ":C" ) = 3, "original intact" );
      COPIE_FICHIERS.COPIE( "F", C, "Copie de F", C );
      RELIT( ":Copie de F", C, 1300, 7, 0, "fichier F duplique dans C : donnees" );
      RELIT( ":#Copie de F", C, 100, 3, 1, "fichier F duplique dans C : ressources" );
      begin
        COPIE_FICHIERS.COPIE( "C", RACINE, "Copie de C", RACINE );
        CONTROLE( FALSE, "copie sur un nom pris : acceptee" );
      exception
        when IO_EXCEPTIONS.USE_ERROR => CONTROLE( TRUE, "copie sur un nom pris : USE_ERROR" );
      end;
      VIDE( C );
      DETRUIT( ":C" );
      VIDE( K );
      DETRUIT( ":Copie de C" );
      CONTROLE( LIBRES = L6, "blocs de l'original et de la copie rendus" );
    end;
```

**`essai_x11.sh`.**
- Nouveau scénario `dupliquer` :
  1. deux dossiers, le premier rangé dans le second ;
  2. Duplicate du second ;
  3. la copie ouverte, qui contient bien le premier ;
  4. la copie renommée : clic sur le nom, flèche gauche, six Suppr, Retour.
- Le scénario `edition` reçoit Suppr Suppr Tab Échap : « Nyoxm » devient « Nym », sans caractère parasite.
- La constante `Y_DUPLIQUER` est ajoutée, et la liste d'usage est mise à jour avec le README.

---

## Validation

| Essai | Résultat |
|---|---|
| les 17 scénarios du Finder (dont `dupliquer`) | vivants, sans exception ; `arret` code 0 |
| `scripts/essai_catalogue.sh` | session 1 : 64 contrôles réussis, dont 16 pour la phase 6C ; session 2 : 11 ; aucun échec |
| persistance des lots 2b, 2c, 2e, 2f | codes 0 |
| construction des deux cibles | sans erreur |
| clone neuf de `main`, lots 0 à 3a appliqués | sources, scripts et documents identiques à ma branche |

## Choix à valider

- **Le moteur de copie est un paquetage de bibliothèque**, et non le sous-paquetage `FINDER_CODE.COPY`, qui reste un bouchon. Le banc du catalogue peut ainsi l'éprouver sans Finder.
- **Nom des copies : « Copie de NOM »**, d'après le Finder 6 (« Copy of NOM »), et non « NOM copie » du Système 7.
- **La partie ressources reste un élément `#NOM` à part** (voir plus haut).

## Limites connues

- **Copie d'un volume à l'autre** : le moteur est prêt, mais le banc n'a qu'un lecteur (`FLOPPY_A`). Je propose pour le lot 3b un second lecteur dans le pilote (« I FB » dans le terminal), puis la copie par tirage entre volumes.
- **Copie interrompue d'un dossier** : elle laisse la copie partielle. Une copie interrompue de fichier, elle, est retirée.
- **Hors Finder** : `DUPLIQUE_ELEMENTS` est la seule commande à se servir du moteur.
- **Clic dans un nom** : la place du point d'insertion dépend du pixel cliqué. Le banc tombe tantôt avant, tantôt après le « o » de « Nom », d'un essai à l'autre ; c'est à regarder avec la mesure des caractères.
