# KALINDA — Lot 3c : le Finder en ordre (Get Info, Clean Up, Pascal retiré)

Base : lot 3b appliqué. Patch : `KALINDA_LOT_3C.patch`, 8 fichiers (+502 / −1250 lignes), dont la suppression de `src/finder/finder_code-copy.adb`.

Les numéros de ligne se rapportent à l'état après le lot 3b. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Tous les fichiers touchés sont en CRLF ; `finder_code-cleanup_cmds.adb` est en ISO-8859-1.

## Objet

Avant d'écrire d'autres applications, on termine le Finder, qui est la première d'entre elles : le Pascal qui restait est traduit ou retiré, et les commandes encore vides sont faites. Le lancement d'applications (et son Pascal, `HOOK_BUREAU`, `INSTALL_EXE`, `TROUVE_CREATEUR`) reste en commentaire pour son propre lot. Les gestionnaires (dialogues, contrôles, alertes) viennent ensuite. `Initialize` en dépend et attend donc ce lot-là.

| Domaine | Avant | Après |
|---|---|---|
| **Informations** (Get Info, ⌘I) | `DO_LIRE_INFOS` entièrement en Pascal commenté : rien ne s'ouvrait. L'article restait grisé quand la sélection venait du montage | une fenêtre par élément sélectionné : icône, nom, type, taille, lieu, dates |
| Fermer une fenêtre Informations | `TE_DISPOSE` d'un éditeur nul pour une application | gardes ; l'élément peut recevoir une nouvelle fenêtre |
| **Clean window** (menu Cleanup) | `null` | les icônes de la fenêtre de premier plan sont rangées sur la grille, et leurs lieux sont enregistrés |
| Placement automatique dans une fenêtre | une seule colonne, qui s'allongeait vers le bas | rangées de gauche à droite, comme sur le Macintosh |
| `UPDATE_VOL_LIST` (fermeture d'une fenêtre) | bouchon | les lieux et les icônes modifiés sont reportés dans le catalogue |
| Liste détruite (`DISPOSE`) | jamais libérée (le Pascal des « sections » était en commentaire) | libérée, et plus aucune référence n'y renvoie |
| Paquetage `COPY`, `finder_code-copy.adb`, `DESOFFLINE_VOLUME`, 550 lignes de Pascal dans `moves` | morts | retirés : la copie est faite par `COPIE_FICHIERS` (lot 3a) |

![Informations sur le volume, un dossier et la Corbeille ; Clean window avant et après](KALINDA_LOT_3C_finder.png)

## Ce que montre la fenêtre Informations

| Élément | Type | Taille | Lieu |
|---|---|---|---|
| Volume | `Volume, N Ko libres` (lu dans `GET_VOL_INFO`) | contenu du volume, sans la Corbeille | `Bureau` |
| Corbeille du bureau | `Corbeille` | contenu des corbeilles de tous les volumes | `Bureau` |
| Dossier | `Dossier` | contenu, sous-dossiers compris (`TREEINFO`, maintenant récursif) | `VOLUME, DOSSIER` |
| Fichier | `Application`, ou `Document` suivi du créateur | parties données et ressources (`#NOM`) | idem |

La taille s'écrit `3 Ko, 2048 octets pour 2 elements`. Les kilo-octets sont la taille physique arrondie au-dessus, les octets sont la taille logique. Comme sur le Macintosh, on ne compte que les éléments que le Finder montre : ni les invisibles (le fichier `Desktop`) ni les parties ressources `#NOM`. Les tailles, elles, comprennent tout.

Le nom du créateur viendra de `TROUVE_CREATEUR`, avec le lancement. La taille mémoire d'une application (ressource `SIZE`, champ éditable) aussi. En attendant, `HEAP_SIZE_TEXT` est nul et toutes ses utilisations sont gardées.

Sans sélection dans une fenêtre, la commande porte sur l'élément dont la fenêtre est la vue, comme dans l'original. Si l'élément a déjà sa fenêtre Informations, on n'en ouvre pas une seconde (indicateur `INFO_OPEN`). La fermeture remet l'indicateur à zéro. Si la liste d'origine a été détruite entre-temps, `DISPOSE` a mis `ORIGIN_LIST` à `null`, et la fermeture n'y touche pas.

## Un défaut ancien trouvé en route

**`NEW_LOC_IN_LIST`** :
- au début de chaque rangée, il faisait `NH := H0` au lieu de `H := H0` ;
- le nombre de points de grille devenait donc une abscisse, et le test de direction échouait ;
- les fenêtres se remplissaient en une seule colonne, qui s'allongeait indéfiniment vers le bas.

Le bureau, qui se remplit par colonnes depuis la droite, n'était pas touché. Le banc d'essai avait des coordonnées relevées sur cette colonne : elles sont mises à jour.

---

## 3c.1 Déclarations (`finder_code.adb`)

**`LISTS`** : `INFO_FERMEE` remplace la déclaration commentée de `TREE_INFO` ; le lieu s'ajoute aux chaînes du `WIN_INFO`.

`src/finder/finder_code.adb`, ligne 356 après le lot 3b. **Ancre :** `procedure DRAW_INFO_CONTENT ( FOR_WINDOW :WINDOW );`

Bloc à remplacer :
```ada
 -- PROCEDURE TREE_INFO       (FORFOLDER: FOLDER; NBFOL, NBFIL, TOTALPHYSIZE, TOTALLOGSIZE:OUT NATURAL);
```
Bloc à insérer :
```ada
  procedure INFO_FERMEE                 ( FOR_WINDOW :WINDOW );  --| LA FENETRE INFORMATION SE FERME : REARMER SON ELEMENT
```

`src/finder/finder_code.adb`, ligne 385 après le lot 3b. **Ancre :** `WIN_INFO_REC … CHN_TYPE : STRING(1..64);`

Bloc à remplacer :
```ada
                                          CHN_TAILLES                 : STRING(1..64);  --| CHAINE DES TAILLES DE L'ELEMENT
```
Bloc à insérer :
```ada
                                          CHN_TAILLES                 : STRING(1..64);  --| CHAINE DES TAILLES DE L'ELEMENT
                                          CHN_LIEU                    : STRING(1..64);  --| CHAINE DU LIEU : VOLUME, DOSSIER
```

**`MOVES`** perd `DESOFFLINE_VOLUME` (un bouchon que personne n'appelait) et gagne `RANGE_FENETRE`. **`CLEANUP_CMDS`** gagne `TRAITE_CMD_RANGER`.

`src/finder/finder_code.adb`, ligne 581 après le lot 3b. **Ancre :** `procedure EJECT_THROW_VOLUME ( VOL :FILES.VOLUME; EJECT, UNMOUNT :BOOLEAN );`

Bloc à remplacer :
```ada
  procedure DESOFFLINE_VOLUME           ( S :FLIST );
```
Bloc à insérer :
```ada
-- (BLOC SUPPRIME : RIEN A INSERER)
```

`src/finder/finder_code.adb`, ligne 584 après le lot 3b. **Ancre :** `procedure DUPLIQUE_ELEMENTS;`

Bloc à remplacer :
```ada
  procedure UPDATE_VOL_LIST             ( DL :FLIST );
```
Bloc à insérer :
```ada
  procedure UPDATE_VOL_LIST             ( DL :FLIST );       --| ENREGISTRER LES LIEUX ET ICONES MODIFIES D'UNE LISTE
  procedure RANGE_FENETRE               ( F :WINDOW );       --| RANGER (CLEAN UP) UNE FENETRE DOSSIER
```

`src/finder/finder_code.adb`, ligne 599 après le lot 3b. **Ancre :** `package CLEANUP_CMDS is`

Bloc à remplacer :
```ada
  procedure TRAITE_CMD_VIDE_CORBEILLE;
```
Bloc à insérer :
```ada
  procedure TRAITE_CMD_RANGER;
  procedure TRAITE_CMD_VIDE_CORBEILLE;
```

**Le paquetage `COPY`** et son corps séparé disparaissent. Le fichier `src/finder/finder_code-copy.adb` est supprimé : `git rm`, ou le patch.

`src/finder/finder_code.adb`, lignes 607–627 après le lot 3b. **Ancre :** `end CLEANUP_CMDS; use CLEANUP_CMDS;`

Bloc à remplacer :
```ada






--======================================================================================================================

                    package                       COPY                          is

--======================================================================================================================

  procedure COPIE_LES_FICHIERS          ( HLHS, HLHD :FLIST; DSTDIRID :FILES.FOLDER );

--======================================================================================================================
end COPY;
```
Bloc à insérer :
```ada

```

`src/finder/finder_code.adb`, ligne 634 après le lot 3b. **Ancre :** `package body CLEANUP_CMDS is separate;`

Bloc à remplacer :
```ada
package body COPY             is separate;
```
Bloc à insérer :
```ada
-- (BLOC SUPPRIME : RIEN A INSERER)
```


## 3c.2 Menus et fenêtres Informations (`finder_code.adb`, `finder_code-edit_cmds.adb`)

**L'article Informations.** Il n'était autorisé que par `DO_SELECT`. Après un montage, le volume est déjà sélectionné : le clic sur son icône ne repasse pas par `DO_SELECT`, et l'article restait grisé. Il est autorisé aussi au montage et par Select All.

`src/finder/finder_code.adb`, ligne 554 après le lot 3b. **Ancre :** `POST_MOUNT … ENABLE_ITEM( M_RANGEMENT, ELT_MENU_RANGEMENT'POS( EJECTER ) );`

Bloc à remplacer :
```ada
    ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );  --| ON PEUT REOUVRIR L'ORIGINE
```
Bloc à insérer :
```ada
    ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );  --| ON PEUT REOUVRIR L'ORIGINE
    ENABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( INFO ) );  --| ET EN LIRE LES INFORMATIONS (IL EST DEJA SELECTIONNE : LE
                                                             --| CLIC SUR SON ICONE NE PASSE PAS PAR DO_SELECT)
```

`src/finder/finder_code-edit_cmds.adb`, ligne 347 après le lot 3b. **Ancre :** `TRAITE_CMD_TOUT_SELECTIONNER … SELECT_ALL ( LC ); end;`

Bloc à remplacer :
```ada
    ENABLE_ITEM ( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );  --| SELECTIONNER TOUS LES ELEMENTS DE LA LISTE COURANTE, ET AUTORISER L'OUVERTURE
```
Bloc à insérer :
```ada
    ENABLE_ITEM ( M_FICHIER, ELT_MENU_FICHIER'POS( OUVRIR ) );  --| SELECTIONNER TOUS LES ELEMENTS DE LA LISTE COURANTE, ET AUTORISER L'OUVERTURE
    ENABLE_ITEM ( M_FICHIER, ELT_MENU_FICHIER'POS( INFO ) );  --| ET D'EN LIRE LES INFORMATIONS
```

**`EXEC_FERMETURE`** : l'éditeur de taille mémoire n'est relâché que s'il existe, puis `INFO_FERMEE` réarme l'élément.

`src/finder/finder_code.adb`, lignes 788–798 après le lot 3b. **Ancre :** `EXEC_FERMETURE … elsif GENRE_FEN = INFO_WIN then`

Bloc à remplacer :
```ada
      if LISTS.FILE_OSTYPE( INFO( F ) ) = ('A','P','P','L') then  --| SI L'ON A UNE FENETRE INFORMATION POUR UNE APPLICATION
        declare
          EDIT_TAILLE_TAS     : TE_HDL            := EDIT_OF( F );
        begin
          if EDIT_TAILLE_TAS = ACTIVE_TE_HDL then            --| SI LE TEXTE COURANT EST CELUI DE LA TAILLE MEMOIRE
            TE_DEACTIVATE( ACTIVE_TE_HDL );                  --| DESACTIVER LE TEXTE COMMENTAIRE
            ACTIVE_TE_HDL := null;                           --| PLUS DE TEXTE EN EDITION
          end if;
          TE_DISPOSE( EDIT_TAILLE_TAS );                     --| RELACHER LE COMMENTAIRE ASSOCIE A LA FENETRE INFO
        end;
      end if;
```
Bloc à insérer :
```ada
      declare
        EDIT_TAILLE_TAS       : TE_HDL            := EDIT_OF( F );  --| CHAMP DE TAILLE MEMOIRE (APPLICATION) EVENTUEL
      begin
        if EDIT_TAILLE_TAS /= null then
          if EDIT_TAILLE_TAS = ACTIVE_TE_HDL then            --| SI LE TEXTE COURANT EST CELUI DE LA TAILLE MEMOIRE
            TE_DEACTIVATE( ACTIVE_TE_HDL );                  --| LE DESACTIVER
            ACTIVE_TE_HDL := null;                           --| PLUS DE TEXTE EN EDITION
          end if;
          TE_DISPOSE( EDIT_TAILLE_TAS );                     --| LE RELACHER
        end if;
      end;
      LISTS.INFO_FERMEE( F );                                --| L'ELEMENT POURRA RECEVOIR UNE AUTRE FENETRE INFORMATION
```

Mêmes gardes au clic, à la désactivation et à la mise à jour : la présence de l'éditeur remplace le test du type `APPL`.

`src/finder/finder_code.adb`, ligne 1210 après le lot 3b. **Ancre :** `TRAITE_CLIC … if GENRE_FEN = INFO_WIN then`

Bloc à remplacer :
```ada
          if LISTS.FILE_OSTYPE( INFO( F ) ) = ('A','P','P','L') then
```
Bloc à insérer :
```ada
          if EDIT_OF( F ) /= null then                       --| UNE APPLICATION : CHAMP DE TAILLE MEMOIRE
```

`src/finder/finder_code.adb`, ligne 1307 après le lot 3b. **Ancre :** `DESACTIVER … elsif GENRE_FEN = INFO_WIN then`

Bloc à remplacer :
```ada
    if LISTS.FILE_OSTYPE( INFO_FEN ) = "APPL" then
```
Bloc à insérer :
```ada
    if EDIT_OF( F ) /= null then                             --| UNE APPLICATION : CHAMP DE TAILLE MEMOIRE
```

`src/finder/finder_code.adb`, lignes 1390–1392 après le lot 3b. **Ancre :** `MAJ_WINDOW … DRAW_INFO_CONTENT( F );`

Bloc à remplacer :
```ada
        if LISTS.FILE_OSTYPE( INFO ( F ) ) = ('A','P','P','L') then
          declare HEAPSIZETEXT          : TE_HDL  := EDIT_OF( F );  --| EDITEUR TEXTE POUR LA TAILLE MEMOIRE
          begin TE_UPDATE( HEAPSIZETEXT.all.all.E.DEST_RECT, HEAPSIZETEXT ); end;  --| METTRE A JOUR L'EDITEUR
```
Bloc à insérer :
```ada
        if EDIT_OF( F ) /= null then                         --| UNE APPLICATION : CHAMP DE TAILLE MEMOIRE
          declare HEAPSIZETEXT          : TE_HDL  := EDIT_OF( F );  --| EDITEUR TEXTE POUR LA TAILLE MEMOIRE
          begin TE_UPDATE( HEAPSIZETEXT.all.all.E.DEST_RECT, HEAPSIZETEXT ); end;  --| METTRE A JOUR L'EDITEUR
```

**Clean window** dans le menu Cleanup :

`src/finder/finder_code.adb`, ligne 1545 après le lot 3b. **Ancre :** `when MENU_RANGEMENT => … case ELTLIGNE is`

Bloc à remplacer :
```ada
      when RANGE_WINDOW                 => null;
```
Bloc à insérer :
```ada
      when RANGE_WINDOW                 => TRAITE_CMD_RANGER;
```


## 3c.3 `LISTS` (`finder_code-lists.adb`)

**Étiquettes** des fenêtres Informations, et le rang de décalage de ces fenêtres :

`src/finder/finder_code-lists.adb`, ligne 12 après le lot 3b. **Ancre :** `use FONTS, TOOL_UTILS;`

Bloc à remplacer :
```ada
  DECALAGE_DEFAUT   : NATURAL           := 0;                --| RANG DE LA PROCHAINE FENETRE OUVERTE AU RECTANGLE PAR DEFAUT
```
Bloc à insérer :
```ada
  DECALAGE_DEFAUT   : NATURAL           := 0;                --| RANG DE LA PROCHAINE FENETRE OUVERTE AU RECTANGLE PAR DEFAUT
  DECALAGE_INFO     : NATURAL                     := 0;      --| RANG DE LA PROCHAINE FENETRE INFORMATION (DECALEE)
```

`src/finder/finder_code-lists.adb`, lignes 14–19 après le lot 3b. **Ancre :** `DECALAGE_DEFAUT : NATURAL := 0;`

Bloc à remplacer :
```ada
  TYPE_STR                    : STRING( 1 .. 7 )            := "TYPE : ";
  TAILLE_STR                  : STRING( 1 .. 9 )            := "TAILLE : ";
  ACCES_STR                   : STRING( 1 .. 8 )            := "ACCES : ";
  CREE_LE_STR                 : STRING( 1 .. 10 )           := "CREE LE : ";
  MODIFIE_LE_STR              : STRING( 1 .. 13 )           := "MODIFIE LE : ";
  MEMOIRE_STR                 : STRING( 1 .. 10 )           := "MEMOIRE : ";
```
Bloc à insérer :
```ada
  TYPE_STR          : constant STRING             := "Type :";  --| ETIQUETTES DES FENETRES INFORMATION
  TAILLE_STR        : constant STRING             := "Taille :";
  LIEU_STR          : constant STRING             := "Lieu :";
  CREE_LE_STR       : constant STRING             := "Cree le :";
  MODIFIE_LE_STR    : constant STRING             := "Modifie le :";
  MEMOIRE_STR       : constant STRING             := "Memoire :";
```

**`NEW_LOC_IN_LIST`**, dans `EXPLORE_GRID` :

`src/finder/finder_code-lists.adb`, ligne 95 après le lot 3b. **Ancre :** `for IDS in 1..NDIRSECOND loop`

Bloc à remplacer :
```ada
      if NDIRPRIO = NH then NH := H0; else V := V0; end if;  --| RETOUR SUR UN PREMIER POINT DE LA DIRECTION PRIORITAIRE
```
Bloc à insérer :
```ada
      if NDIRPRIO = NH then H := H0; else V := V0; end if;   --| RETOUR SUR UN PREMIER POINT DE LA DIRECTION PRIORITAIRE (ETAIT
                                                             --| NH := H0 : LE NOMBRE DE POINTS DEVENAIT UNE ABSCISSE ET LES
                                                             --| FENETRES SE REMPLISSAIENT EN UNE SEULE COLONNE)
```

**`DISPOSE`** fait enfin ce que faisait la partie Pascal en commentaire (`DETRUIRELESSECTIONS`) :
- les fenêtres Informations des éléments de la liste n'y renvoient plus ;
- les variables globales qui la désignaient (`CUR_LIST`, `CUR_ORIG_LIST`, `DROP_LIST`, `DROPELT`) sont remises à zéro ;
- la poignée est libérée.

`src/finder/finder_code-lists.adb`, lignes 862–875 après le lot 3b. **Ancre :** `DISPOSE … end UPDATEFORORIGIN;`

Bloc à remplacer :
```ada
  end if;

-- DETRUIRELESSECTIONS:                                                                   --| DETRUIRE LA SECTION (OU LES SECTIONS POUR LA CORBEILLE)
-- DECLARE
-- PROCEDURE FREE IS NEW UNCHECKED_DEALLOCATION(FLISTRECORD, FLIST);
-- PROCEDURE FREE IS NEW UNCHECKED_DEALLOCATION(SECTIONRECORD, SECTION);
-- SL     : SECTION := THELIST.SEC;                         --| PREMIERE SECTION
-- SLSUIV : SECTION;                                        --| CONSERVE POUR LA DESTRUCTION
-- BEGIN
-- WHILE SL /= NOSECTION LOOP                               --| POUR TOUT MORCEAU EXISTANT
-- SLSUIV:= SL.NEXT; FILES.DFCS.DISPOSHANDLE( SL.DFOLD ); FREE( SL ); SL:= SLSUIV;        --| CONSERVER UN POINTEUR SUR SON SUIVANT, DETRUIRE LE MORCEAU, PRENDRE LE SUIVANT
-- END LOOP;
-- FREE( THELIST );                               --| LIBERER LA LISTE
-- END DETRUIRELESSECTIONS;
```
Bloc à insérer :
```ada

                    DETACHE_INFOS:                           --| LES FENETRES INFORMATION DES ELEMENTS DE LA LISTE N'Y
    declare                                                  --| RENVOIENT PLUS (ELLES RESTENT OUVERTES)
      F_PARCOURS    : WINDOW                      := FRONT_WINDOW;
    begin
      while F_PARCOURS /= NO_WINDOW loop
        if TYPE_OF( F_PARCOURS ) = INFO_WIN then
          declare
            WIR     : WIN_INFO_REC                renames INFO( F_PARCOURS ).all.all.O;
          begin
            if WIR.ORIGIN_LIST = THE_LIST then
              WIR.ORIGIN_LIST := null;
            end if;
          end;
        end if;
        F_PARCOURS := NEXT_OF( F_PARCOURS );
      end loop;
    end             DETACHE_INFOS;

    if CUR_LIST = THE_LIST then CUR_LIST := null; end if;    --| PLUS AUCUNE REFERENCE A LA LISTE
    if CUR_ORIG_LIST = THE_LIST then CUR_ORIG_LIST := null; end if;
    if DROP_LIST = THE_LIST then DROP_LIST := null; end if;
    if DROPELT.LST = THE_LIST then DROPELT.LST := null; end if;
    FLISTS.DISPOS_HANDLE( THE_LIST );                        --| LIBERER LA LISTE (LES MORCEAUX DU PASCAL N'EXISTENT PLUS)
  end if;
```

**Fenêtres Informations.** Le bloc remplace :
- `DRAW_INFO_CONTENT`, qui traçait le texte à `(V,10)`, c'est-à-dire à l'abscisse V, et lisait `FILETYPE` sur un dossier ;
- `TREEINFO`, dont la lecture du catalogue était commentée et les paramètres `out` jamais lus ;
- `DO_LIRE_INFOS`, 190 lignes de Pascal en commentaire.

Les fonctions utilitaires :
- `CADRE` et `SANS_BLANCS` pour les chaînes de taille fixe du `WIN_INFO` ;
- `IMAGE_DE` pour un nombre sans le blanc de tête ;
- `DATE_TEXTE`, au format `JJ/MM/AAAA HH:MM`, qui écrit `?` pour une date jamais écrite.

`DRAW_INFO_CONTENT` travaille sur des copies, car le tracé peut déplacer le bloc du `WIN_INFO`. `OUVRE_INFO` copie l'élément de la même façon avant les allocations. Toutes les chaînes sont calculées avant la création de la fenêtre. Un élément disparu du disque n'ouvre rien.

`src/finder/finder_code-lists.adb`, lignes 1600–1869 (270 lignes, voir le patch). **Ancre :** `--| FENETRES INFORMATIONS`

Bloc à insérer à la place :
```ada
          function                      CADRE                         ( S :STRING; LONGUEUR :NATURAL )
                                                                                return STRING
is                                                           --| S COMPLETEE DE BLANCS (OU TRONQUEE) A LONGUEUR CARACTERES :
  R                 : STRING( 1 .. LONGUEUR )     := ( others => ' ' );  --| LES CHAINES DU WIN_INFO SONT DE TAILLE FIXE
begin
  if S'LENGTH >= LONGUEUR then
    R := S( S'FIRST .. S'FIRST + LONGUEUR - 1 );
  else
    R( 1 .. S'LENGTH ) := S;
  end if;
  return R;

end       CADRE;




          function                      SANS_BLANCS                   ( S :STRING )
                                                                                return STRING
is                                                           --| S SANS SES BLANCS DE FIN
  DERNIER           : NATURAL                     := S'LAST;
begin
  while DERNIER >= S'FIRST and then S( DERNIER ) = ' ' loop
    DERNIER := DERNIER - 1;
  end loop;
  return S( S'FIRST .. DERNIER );

end       SANS_BLANCS;




          function                      IMAGE_DE            ( N :LONG )
                                                                                return STRING
is                                                           --| LE NOMBRE EN CHIFFRES, SANS LE BLANC DE TETE DE 'IMAGE
  I                 : constant STRING             := LONG'IMAGE( N );
begin
  if I( I'FIRST ) = ' ' then
    return I( I'FIRST + 1 .. I'LAST );
  end if;
  return I;

end       IMAGE_DE;




          function                      DATE_TEXTE                    ( T :CALENDAR.TIME )
                                                                                return STRING
is                                                           --| "JJ/MM/AAAA HH:MM"
  AN                : CALENDAR.YEAR_NUMBER;
  MOIS              : CALENDAR.MONTH_NUMBER;
  JOUR              : CALENDAR.DAY_NUMBER;
  SECONDES          : CALENDAR.DAY_DURATION;
  MINUTES           : NATURAL;

  function D2 ( N :NATURAL ) return STRING is                --| DEUX CHIFFRES
    I               : constant STRING             := NATURAL'IMAGE( 100 + N );
  begin
    return I( I'LAST - 1 .. I'LAST );
  end D2;

begin
  CALENDAR.SPLIT( T, AN, MOIS, JOUR, SECONDES );
  MINUTES := NATURAL( SECONDES ) / 60;
  if MINUTES > 1439 then MINUTES := 1439; end if;            --| 86399,6 S S'ARRONDIT A 86400
  return D2( JOUR ) & '/' & D2( MOIS ) & '/' & IMAGE_DE( LONG( AN ) )
         & ' ' & D2( MINUTES / 60 ) & ':' & D2( MINUTES mod 60 );
exception
  when others => return "?";                                 --| DATE JAMAIS ECRITE

end       DATE_TEXTE;




          procedure                     DRAW_INFO_CONTENT             ( FOR_WINDOW :WINDOW )
is                                                           --| L'ICONE ET LE NOM, PUIS LES RUBRIQUES : ETIQUETTE CADREE A
  WI                : constant WIN_INFO           := INFO( FOR_WINDOW );  --| DROITE SUR UNE COLONNE, VALEUR EN GENEVA 9
  FI                : constant FINFO              := WI.all.all.O.FI;  --| COPIES : LE TRACE PEUT DEPLACER LE BLOC DU WIN_INFO
  NOM               : constant STRING             := SANS_BLANCS( WI.all.all.O.CHN_NOM );
  GENRE             : constant STRING             := SANS_BLANCS( WI.all.all.O.CHN_TYPE );
  TAILLES           : constant STRING             := SANS_BLANCS( WI.all.all.O.CHN_TAILLES );
  LIEU              : constant STRING             := SANS_BLANCS( WI.all.all.O.CHN_LIEU );
  CREE              : constant STRING             := DATE_TEXTE( WI.all.all.O.DATE_CREAT );
  MODIFIE           : constant STRING             := DATE_TEXTE( WI.all.all.O.DATEMODIF );
  EDITEUR           : constant TE_HDL             := WI.all.all.O.HEAP_SIZE_TEXT;  --| TAILLE MEMOIRE D'UNE APPLICATION (null SINON)
  IC                : ICON_HDL;
  INUTILE           : SHORT;
  COLONNE           : constant SHORT              := 80;     --| BORD DROIT DES ETIQUETTES
  V                 : SHORT                       := 64;     --| LIGNE DE BASE DE LA RUBRIQUE COURANTE

  procedure RUBRIQUE ( ETIQUETTE, VALEUR :STRING ) is
  begin
    MOVE_TO( ( H => COLONNE - STRING_WIDTH( ETIQUETTE ), V => V ) );
    DRAW_STRING( ETIQUETTE );
    MOVE_TO( ( H => COLONNE + 6, V => V ) );
    DRAW_STRING( VALEUR );
    V := V + 14;
  end RUBRIQUE;

begin
  ICONS.SET_ICON( FI, IC, INUTILE );
  PLOT_ICON( ( ( 10, 10 ), ( 10 + COTE_ICONE, 10 + COTE_ICONE ) ), IC );  --| L'ICONE EN HAUT A GAUCHE
  TEXT_FONT( STANDARD_FONT'POS( SYSTEM_FONT ) ); TEXT_SIZE( 12 );  --| LE NOM A SA DROITE, EN POLICE SYSTEME
  MOVE_TO( ( H => 52, V => 32 ) ); DRAW_STRING( NOM );

  POLICE_DES_NOMS;                                           --| LES RUBRIQUES EN GENEVA 9
  RUBRIQUE( TYPE_STR, GENRE );
  RUBRIQUE( TAILLE_STR, TAILLES );
  RUBRIQUE( LIEU_STR, LIEU );
  V := V + 6;
  RUBRIQUE( CREE_LE_STR, CREE );
  RUBRIQUE( MODIFIE_LE_STR, MODIFIE );

  if EDITEUR /= null then                                    --| SI L'ON A UN EXECUTABLE : SA TAILLE MEMOIRE ENCADREE
    V := V + 6;
    RUBRIQUE( MEMOIRE_STR, "" );
    declare RTAILLEMEM        : RECT    := EDITEUR.all.all.E.DEST_RECT;
    begin INSET_RECT( RTAILLEMEM, (-3, -3) ); FRAME_RECT( RTAILLEMEM ); end;
  end if;

end       DRAW_INFO_CONTENT;




          procedure                     INFO_FERMEE                   ( FOR_WINDOW :WINDOW )
is                                                           --| LA FENETRE INFORMATION SE FERME : SON ELEMENT POURRA EN
  WIR               : WIN_INFO_REC                renames INFO( FOR_WINDOW ).all.all.O;  --| RECEVOIR UNE AUTRE (DISPOSE MET ORIGIN_LIST A null QUAND
begin                                                        --| LA LISTE D'ORIGINE EST DETRUITE ENTRE TEMPS)
  if WIR.ORIGIN_LIST /= null
     and then WIR.INFO_ORIGIN_INDEX in WIR.ORIGIN_LIST.all.all.T'range then
    WIR.ORIGIN_LIST.all.all.T( WIR.INFO_ORIGIN_INDEX ).INFO.FLAGS( INFO_OPEN ) := FALSE;
  end if;

end       INFO_FERMEE;




          procedure                     TREEINFO                      ( FORFOLDER :FOLDER;
                                                                        NBFOL, NBFIL, TOTALPHYSIZE,
                                                                        TOTALLOGSIZE :in out LONG )
is                                                           --| CUMULE LE CONTENU D'UN DOSSIER, SOUS-DOSSIERS COMPRIS : SONT
  I                 : POSITIVE                    := 1;      --| COMPTES LES ELEMENTS QUE MONTRE LE FINDER (NI INVISIBLES NI
  CI                : CATINFO;                               --| PARTIES RESSOURCES "#NOM") ; LES TAILLES COMPRENNENT TOUT
begin
  loop
    begin
      CI := GET_CAT_INFO( ":", FORFOLDER, I );
    exception
      when IO_EXCEPTIONS.END_ERROR => exit;
    end;
    declare
      NOM           : constant STRING             := CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) );
    begin
      if CI.ELTTYPE = FOLDER_ELT then
        if CI.IFOL /= 2 then                                 --| LA CORBEILLE D'UN VOLUME A SA PROPRE FENETRE INFORMATION
          if not CI.FOL_ATTRIBS( INVISIBLE ) then
            NBFOL := NBFOL + 1;
          end if;
          TREEINFO( ACCESS_FOLDER( ":" & NOM, FORFOLDER ), NBFOL, NBFIL, TOTALPHYSIZE, TOTALLOGSIZE );
        end if;
      else
        if not CI.FIL_ATTRIBS( INVISIBLE ) and then ( NOM'LENGTH = 0 or else NOM( NOM'FIRST ) /= '#' ) then
          NBFIL := NBFIL + 1;
        end if;
        TOTALPHYSIZE := TOTALPHYSIZE + CI.DAT_PHYLEN + CI.RES_PHYLEN;
        TOTALLOGSIZE := TOTALLOGSIZE + CI.DAT_LOGLEN + CI.RES_LOGLEN;
      end if;
    end;
    I := I + 1;
  end loop;

end       TREEINFO;




          function                      LIEU_DE                       ( FOLD :FOLDER )
                                                                                return STRING
is                                                           --| LE VOLUME, PUIS LE DOSSIER S'IL N'EST PAS LA RACINE
  V                 : constant VOLUME             := PARVOL( FOLD );
  NV                : FILNAM;
begin
  NAME_OF_VOL( V, NV );
  declare
    VOL             : constant STRING             := NV.S( 1 .. NATURAL( NV.LEN ) );
  begin
    if FOLD = ROOT_FOLDER( V ) then
      return VOL;
    end if;
    declare
      CI            : constant CATINFO            := GET_CAT_INFO( ":", FOLD );  --| LE DOSSIER LUI-MEME
    begin
      return VOL & ", " & CI.NAME.S( 1 .. NATURAL( CI.NAME.LEN ) );
    end;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.END_ERROR => return VOL;
  end;

end       LIEU_DE;




          procedure                     DO_LIRE_INFOS
is                                                           --| LIRE LES INFORMATIONS (GET INFO) : UNE FENETRE INFORMATION
  L                 : constant FLIST              := CUR_LIST;  --| PAR ELEMENT SELECTIONNE DE LA LISTE COURANTE QUI N'EN A PAS
  TROUVE            : BOOLEAN                     := FALSE;  --| DEJA UNE ; SANS SELECTION, POUR L'ELEMENT ORIGINE DE LA
  OUVERTES          : NATURAL                     := 0;      --| FENETRE

  procedure OUVRE_INFO ( EL :FELT_REF ) is
    FLE             : constant FLIST_ELT          := EL.LST.all.all.T( EL.IDX );  --| COPIE : LES ALLOCATIONS PEUVENT DEPLACER LA LISTE
    NOM             : constant STRING             := FLE.NAME.S( 1 .. NATURAL( FLE.NAME.LEN ) );
    FOLD            : constant FOLDER             := EL.LST.all.all.E.FOLD;  --| NO_FOLDER POUR LE BUREAU
    NB_DOS, NB_FIC  : LONG                        := 0;
    PHY, LOG        : LONG                        := 0;      --| TAILLES PHYSIQUE ET LOGIQUE, EN OCTETS
    CONTENANT       : BOOLEAN                     := TRUE;   --| VOLUME, DOSSIER OU CORBEILLE : LA TAILLE EST CELLE DU CONTENU
    CHN_GENRE       : STRING( 1 .. 64 )           := ( others => ' ' );
    CHN_LIEU        : STRING( 1 .. 64 )           := CADRE( "Bureau", 64 );
  begin
    if EL.LST = DESKTOP_LIST and then FLE.INFO.ICON_ID = TRASH_ICON_ID then  --| LA CORBEILLE DU BUREAU : CELLES DE TOUS LES VOLUMES
      CHN_GENRE := CADRE( "Corbeille", 64 );
      declare
        V           : VOLUME                      := FIRST_VOLUME;
      begin
        while V /= NO_VOLUME loop
          begin
            TREEINFO( CORBEILLE_DE( V ), NB_DOS, NB_FIC, PHY, LOG );
          exception
            when IO_EXCEPTIONS.NAME_ERROR => null;           --| VOLUME SANS CORBEILLE
          end;
          V := NEXT_VOL( V );
        end loop;
      end;

    elsif FOLD = NO_FOLDER then                              --| UN VOLUME DU BUREAU, DESIGNE PAR SON NOM
      declare
        V           : constant VOLUME             := VOLNAMED( NOM );
        VI          : constant VOL_INFO           := GET_VOL_INFO( V );
        LIBRE       : constant LONG               := LONG( VI.NBOFFREEALB ) * LONG( VI.LOB_IN_ALB ) * LONG( STD_BLK_SIZE ) / 1024;
      begin
        CHN_GENRE := CADRE( "Volume, " & IMAGE_DE( LIBRE ) & " Ko libres", 64 );
        TREEINFO( ROOT_FOLDER( V ), NB_DOS, NB_FIC, PHY, LOG );
      end;

    else                                                     --| UN ELEMENT DU DOSSIER DE LA LISTE
      declare
        CI          : constant CATINFO            := GET_CAT_INFO( ":" & NOM, FOLD );
      begin
        if CI.ELTTYPE = FOLDER_ELT then
          if CI.IFOL = 2 then
            CHN_GENRE := CADRE( "Corbeille", 64 );
          else
            CHN_GENRE := CADRE( "Dossier", 64 );
          end if;
          TREEINFO( ACCESS_FOLDER( ":" & NOM, FOLD ), NB_DOS, NB_FIC, PHY, LOG );
        else
          CONTENANT := FALSE;
          PHY := CI.DAT_PHYLEN + CI.RES_PHYLEN;
          LOG := CI.DAT_LOGLEN + CI.RES_LOGLEN;
          begin                                              --| ET SA PARTIE RESSOURCES "#NOM" S'IL EN A UNE
            declare
              R     : constant CATINFO            := GET_CAT_INFO( ":#" & NOM, FOLD );
            begin
              if R.ELTTYPE = FILE_ELT then
                PHY := PHY + R.DAT_PHYLEN + R.RES_PHYLEN;
                LOG := LOG + R.DAT_LOGLEN + R.RES_LOGLEN;
              end if;
            end;
          exception
            when IO_EXCEPTIONS.NAME_ERROR => null;
          end;
          if FLE.INFO.ELTYP = FILE_ELT and then FLE.INFO.FILETYPE = "APPL" then
            CHN_GENRE := CADRE( "Application", 64 );
          elsif FLE.INFO.ELTYP = FILE_ELT and then FLE.INFO.CREATOR( 1 ) > ' ' then  --| LE CREATEUR EN ATTENDANT DE TROUVER SON NOM
            CHN_GENRE := CADRE( "Document " & STRING( FLE.INFO.CREATOR ), 64 );  --| (TROUVE_CREATEUR, AVEC LE LANCEMENT)
          else
            CHN_GENRE := CADRE( "Document", 64 );
          end if;
        end if;
      end;
      CHN_LIEU := CADRE( LIEU_DE( FOLD ), 64 );
    end if;

    declare
      KO            : constant STRING             := IMAGE_DE( ( PHY + 1023 ) / 1024 ) & " Ko, " & IMAGE_DE( LOG ) & " octets";  --| EXEMPLE : "3 Ko, 2048 octets pour 2 elements"
      NB            : constant LONG               := NB_DOS + NB_FIC;  --| (LES TAILLES DE L'ORIGINAL EN MULTIPLES VENAIENT DE STR# 129)
      D             : constant SHORT              := SHORT( 20 * ( DECALAGE_INFO mod 8 ) );
      NW            : WINDOW                      := NEW_WINDOW( ( ( H => 40 + D, V => 60 + D ), ( H => 330 + D, V => 200 + D ) ),
                                                                   NOM, PROC_ID => DOCUMENT_NO_GROW );

      function TAILLES return STRING is
      begin
        if not CONTENANT then
          return KO;
        elsif NB <= 1 then                                   --| 0 ET 1 AU SINGULIER
          return KO & " pour " & IMAGE_DE( NB ) & " element";
        end if;
        return KO & " pour " & IMAGE_DE( NB ) & " elements";
      end TAILLES;

    begin
      DECALAGE_INFO := DECALAGE_INFO + 1;
      NEW_WIN_INFO( INFO_WIN, NW );
      INFO( NW ).all.all.O := (
          WTYPE                                   => INFO_WIN,
          FI                                      => FLE.INFO,
          HEAP_SIZE_TEXT                          => null,   --| LA TAILLE MEMOIRE VIENDRA AVEC LE LANCEMENT (RESSOURCE SIZE)
          ORIGIN_LIST                             => EL.LST,
          INFO_ORIGIN_INDEX             => EL.IDX,
          CHN_NOM                                 => CADRE( NOM, 32 ),
          CHN_TYPE                      => CHN_GENRE,
          CHN_TAILLES                             => CADRE( TAILLES, 64 ),
          CHN_LIEU                      => CHN_LIEU,
          CHN_TAILLE_TAS_SOUHAITE                 => ( others => ' ' ),
          CHN_TAILLE_TAS_MIN            => ( others => ' ' ),
          DATE_CREAT                              => FLE.INFO.CREATION_DATE,
          DATEMODIF                     => FLE.INFO.MODIF_DATE
          );
    end;
    EL.LST.all.all.T( EL.IDX ).INFO.FLAGS( INFO_OPEN ) := TRUE;
    OUVERTES := OUVERTES + 1;
  exception
    when IO_EXCEPTIONS.NAME_ERROR | IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.END_ERROR => null;  --| ELEMENT DISPARU DU DISQUE : PAS DE FENETRE
  end OUVRE_INFO;

begin
  if L = null then
    return;
  end if;
  for NELT in L.all.all.T'range loop
    if L.all.all.T( NELT ).INFO.FLAGS( SELECTED ) and then not L.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) then
      TROUVE := TRUE;
      if not L.all.all.T( NELT ).INFO.FLAGS( INFO_OPEN ) then
        OUVRE_INFO( ( L, NELT ) );
      end if;
    end if;
  end loop;

  if not TROUVE and then L /= DESKTOP_LIST and then L.all.all.NEXT /= null then  --| RIEN DE SELECTIONNE DANS UNE FENETRE : L'ELEMENT DONT ELLE
    declare                                                  --| EST LA VUE
      O             : constant FELT_REF           := ( L.all.all.NEXT, L.all.all.E.ORIG_ELT_IDX );
    begin
      if not O.LST.all.all.T( O.IDX ).INFO.FLAGS( INFO_OPEN ) then
        OUVRE_INFO( O );
      end if;
    end;
  end if;

  if OUVERTES > 0 then
    MENUS.DISABLE_ITEM( M_FICHIER, ELT_MENU_FICHIER'POS( NOUVEAU_DOSSIER ) );  --| PAS DE NOUVEAU DOSSIER DANS UNE FENETRE INFORMATION
  end if;

end       DO_LIRE_INFOS;
```


## 3c.4 `MOVES` (`finder_code-moves.adb`)

`DESOFFLINE_VOLUME` est retiré.

`src/finder/finder_code-moves.adb`, lignes 68–72 après le lot 3b. **Ancre :** `end EJECT_THROW_VOLUME;`

Bloc à remplacer :
```ada
PROCEDURE DESOFFLINE_VOLUME ( S :FLIST ) IS
BEGIN
  NULL;
END;
```
Bloc à insérer :
```ada
-- (BLOC SUPPRIME : RIEN A INSERER)
```

**`UPDATE_VOL_LIST`** est appelé à la fermeture d'une fenêtre. Il reporte dans le catalogue le lieu et l'icône de chaque élément modifié, par exemple :
- une place choisie à l'ouverture pour un élément non placé ;
- un identificateur d'icône déterminé au tracé.

Il relit l'information du disque et n'y change que ces deux champs. Les indicateurs passagers (sélection, survol, `INFO_OPEN`) ne sont donc jamais écrits.

**`RANGE_FENETRE`** (Clean Up) :
- toutes les icônes visibles sont d'abord mises hors de la grille ;
- chacune, dans l'ordre de la liste, reçoit la première place libre de `NEW_LOC_IN_LIST`, à partir du coin du contenu (pas de la vue défilée) ;
- chaque lieu est enregistré ;
- la vue est invalidée, puis l'englobant et les barres sont recalculés.

Les 555 lignes de Pascal qui suivaient `END MOVES` (l'ancien dépôt et la copie) sont retirées : leur rôle est tenu par `DEPLACE_ELEMENTS` et `COPIE_FICHIERS`.

`src/finder/finder_code-moves.adb`, lignes 314–868 (555 lignes, voir le patch). **Ancre :** `end DUPLIQUE_ELEMENTS;`

Bloc à insérer à la place :
```ada
procedure           UPDATE_VOL_LIST               ( DL :FLIST )
is                                                           --| A LA FERMETURE D'UNE FENETRE : LES LIEUX ET LES ICONES DES
  FOLD              : FOLDER;                                --| ELEMENTS MODIFIES (PLACES A L'OUVERTURE, ICONE DETERMINEE AU
begin                                                        --| TRACE) SONT REPORTES DANS LE CATALOGUE ; LES INDICATEURS
  if DL = null or else DL = DESKTOP_LIST then                --| PASSAGERS (SELECTION, SURVOL, FENETRE INFORMATION) NE SONT
    return;                                                  --| PAS ECRITS
  end if;
  FOLD := DL.all.all.E.FOLD;
  if FOLD = NO_FOLDER then
    return;
  end if;
  for NELT in DL.all.all.T'range loop
    if not DL.all.all.T( NELT ).INFO.FLAGS( INVISIBLE )
       and then ( DL.all.all.E.MODIFIED or DL.all.all.T( NELT ).INFO.FLAGS( MODIFIED ) ) then
      declare
        NOM         : constant STRING             := DL.all.all.T( NELT ).NAME.S( 1 .. NATURAL( DL.all.all.T( NELT ).NAME.LEN ) );
        FI          : FINFO;
      begin
        GET_F_INFO( ":" & NOM, FOLD, FI );
        FI.ICON_LOCUS := DL.all.all.T( NELT ).INFO.ICON_LOCUS;
        FI.ICON_ID    := DL.all.all.T( NELT ).INFO.ICON_ID;
        SET_F_INFO( ":" & NOM, FOLD, FI );
      exception
        when IO_EXCEPTIONS.NAME_ERROR => null;               --| ELEMENT DISPARU DU DISQUE
      end;
      DL.all.all.T( NELT ).INFO.FLAGS( MODIFIED ) := FALSE;
    end if;
  end loop;
  DL.all.all.E.MODIFIED := FALSE;
end       UPDATE_VOL_LIST;


procedure           RANGE_FENETRE                 ( F :WINDOW )
is                                                           --| RANGER (CLEAN UP) : LES ICONES VISIBLES DE LA FENETRE, DANS
  L                 : constant FLIST              := LIST_OF( F );  --| L'ORDRE DE LA LISTE, SUR LA GRILLE DE NEW_LOC_IN_LIST, A
  PORT              : constant GRAF_PORT          := PORT_OF( F );  --| PARTIR DU COIN HAUT GAUCHE DU CONTENU (PAS DE LA VUE
  VUE               : constant RECT               := ZONE_ICONES( PORT.all.all.O.PORT_RECT );  --| DEFILEE) ; LES LIEUX SONT ENREGISTRES DANS LE CATALOGUE
  GRILLE            : RECT                        := VUE;
  SAVE_PORT         : constant GRAF_PORT          := GET_PORT;
begin
  OFFSET_RECT( GRILLE, - VUE.TOP_LEFT );
  SET_PORT( PORT );
  for NELT in L.all.all.T'range loop
    if not L.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) then
      L.all.all.T( NELT ).INFO.ICON_LOCUS := ( H => -10_000, V => -10_000 );  --| HORS DE LA GRILLE : LES PLACES SE PRENNENT DANS L'ORDRE
    end if;
  end loop;
  for NELT in L.all.all.T'range loop
    if not L.all.all.T( NELT ).INFO.FLAGS( INVISIBLE ) then
      declare
        LIEU        : constant POINT              := NEW_LOC_IN_LIST( L, NELT, GRILLE );
        NOM         : constant STRING             := L.all.all.T( NELT ).NAME.S( 1 .. NATURAL( L.all.all.T( NELT ).NAME.LEN ) );
        FI          : FINFO;
      begin
        L.all.all.T( NELT ).INFO.ICON_LOCUS := LIEU;
        GET_F_INFO( ":" & NOM, L.all.all.E.FOLD, FI );
        FI.ICON_LOCUS := LIEU;
        SET_F_INFO( ":" & NOM, L.all.all.E.FOLD, FI );
      exception
        when IO_EXCEPTIONS.NAME_ERROR => null;               --| ELEMENT DISPARU DU DISQUE : LE LIEU RESTE EN MEMOIRE
      end;
    end if;
  end loop;
  INVAL_RECT( VUE );                                         --| TOUT LE CONTENU VU SERA RETRACE
  CALC_BOX( L );
  ACTIVATE_SCROLLERS( F );
  SET_PORT( SAVE_PORT );
end       RANGE_FENETRE;

--|-------------------------------------------------------------------------------------------------
END MOVES;
```


## 3c.5 `CLEANUP_CMDS` (`finder_code-cleanup_cmds.adb`)

`src/finder/finder_code-cleanup_cmds.adb`, ligne 109 après le lot 3b. **Ancre :** `TRAITE_CMD_EJECTER … DISABLE_ITEM ( M_RANGEMENT, ELT_MENU_RANGEMENT'POS ( EJECTER ) );`

Bloc à remplacer :
```ada
end TRAITE_CMD_EJECTER;
```
Bloc à insérer :
```ada
end TRAITE_CMD_EJECTER;


procedure TRAITE_CMD_RANGER is
  F                 : constant WINDOW             := FRONT_WINDOW;  --| RANGER (CLEAN UP) LA FENETRE DOSSIER DE PREMIER PLAN
begin
  if F /= NO_WINDOW and then TYPE_OF( F ) = FOLDER_WIN then
    MOVES.RANGE_FENETRE( F );
  end if;
end TRAITE_CMD_RANGER;
```


## 3c.6 Banc d'essai (`scripts/essai_x11.sh`)

Deux scénarios s'ajoutent :
- **`infos`** : informations sur le volume, puis sur un dossier ; fermeture et réouverture ; puis sur la Corbeille ;
- **`ranger`** : trois dossiers dispersés, Clean window, fermeture et réouverture, qui montre que les lieux sont enregistrés.

Le placement en rangées déplace le second dossier créé : il est maintenant à droite du premier, et non plus dessous. Deux scénarios sont ajustés :
- `depots` tire le premier dossier sur le second, en (177, 102) ;
- `defilement` réduit la fenêtre avant de créer cinq dossiers. Ils forment des rangées de deux qui débordent vers le bas, et la barre verticale a de quoi défiler.

Les deux scénarios sont aussi ajoutés à la liste du `README.md`.

## Essais

| Essai | Résultat |
|---|---|
| les 20 scénarios du Finder (dont `infos` et `ranger`) | vivants, sans exception ; `arret` code 0 |
| `scripts/essai_catalogue.sh` | session 1 : 64 contrôles réussis ; session 2 : 11 |
| persistance des lots 2b, 2c, 2e, 2f | codes 0. Les deux derniers ont été mis aux rangées, comme `depots` et `defilement`. Le défilement et le contenu des dossiers sont relus à la session suivante |
| construction des deux cibles | sans erreur |
| clone neuf de `main`, lots 0 à 3c appliqués | sources, scripts et documents identiques à ma branche |

## Choix à valider

- **La grille de 64 points**, celle de l'original. Un nom comme « Sans titre 2 » est plus large qu'elle. La place suivante, que le nom touche, est donc sautée : on le voit sur l'image après Clean window. Une grille de 72 ou 80 points éviterait ce trou, au prix d'une icône de moins par rangée.
- **Le titre de la fenêtre Informations** est le nom de l'élément, comme dans le Pascal d'origine.
- **`DISPOSE` libère maintenant la liste.** Les fenêtres Informations, les listes filles (déjà) et les variables globales sont détachées avant. La fenêtre d'un dossier gardait la liste en vie, mais il n'y avait plus aucun moyen de l'atteindre.

## Ce qui reste dans le Finder

- **Pascal commenté** : le lancement (`HOOK_BUREAU`, `INSTALL_EXE`, `TROUVE_CREATEUR`, `GESTION DES APPLICATIONS`), gardé pour son lot.
- **Commandes encore vides** :
  - Find (`RECHERCHER`), Page Setup (`FORMAT_IMPRESSION`) et Print (`IMPRIMER`) ;
  - Initialize (`FORMATTAGE`), qui attend les dialogues.
- **Défauts signalés** :
  - l'icône du disque FB brouillée à l'insertion ;
  - l'exception de `kalinda-text_edit-impl.adb:580` ;
  - le point d'insertion qui ne clignote pas.
- **Défaut observé, à confirmer.** Un dossier s'ouvre dans une fenêtre placée exactement sur celle de son parent. Son icône grisée (« ouvert ») est alors tracée par-dessus la nouvelle fenêtre. On le voit dans l'essai de persistance du lot 2f.
