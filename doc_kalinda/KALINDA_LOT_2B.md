# KALINDA — Lot 2b : renommage, valence, position des fenêtres

Base : lot 2 appliqué. Patch : `KALINDA_LOT_2B.patch`, 11 fichiers (+309 / −279 lignes, dont environ 230 pour l'ancien `BTDELETE`).

Les numéros de ligne se rapportent à l'état après le lot 2. Les fichiers du Finder, `kalinda-files-impl.adb`, `kalinda-draw-impl.adb` et `kalinda-controls-impl.adb` ont des fins de ligne CRLF, que le patch conserve. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture.

## Objet

| Action | Avant | Après |
|---|---|---|
| Taper un nom dans l'éditeur | `CONSTRAINT_ERROR` dans TextEdit | frappe correcte |
| Renommer un dossier | affiché seulement, perdu à la relance ; texte résiduel (« Archives**re** ») | écrit sur disque (`FILES.RENAME`) ; nom exact |
| Renommer en un nom déjà pris, vide, trop long ou contenant `:` | — | refusé, l'ancien nom est conservé |
| Renommer le volume (étiquette du bureau) | — | « Disque » : racine, lien remontant et nom du volume mis à jour |
| Cliquer sur le bureau pendant l'édition d'un nom dans une fenêtre | `CONSTRAINT_ERROR` | correct |
| Ouvrir des fenêtres sans rectangle mémorisé | toutes au même endroit | en escalier, avec un décalage de 20 points |
| Déplacer une fenêtre, la fermer, la rouvrir (même après relance) | position perdue | position retrouvée (rectangle et défilement mémorisés dans le `FINFO`) |
| Réduire une fenêtre par la case de retaille | `CONSTRAINT_ERROR` (Control Manager) | correct ; agrandissement correct |
| Valence d'un dossier | jamais mise à jour | +1 à chaque création |

## Un choix d'algorithme à valider : la suppression dans le B-arbre

Renommer, c'est changer la clé de l'enregistrement bureau : il faut supprimer puis réajouter. Or le `BTDELETE` d'origine n'était pas sûr :
- **Les tiges modifiées n'étaient jamais réécrites** (pas de `NODE_OUTPUT` dans la branche tige). Après une fusion de feuilles, la tige pointait encore la feuille libérée.
- **La feuille supprimait la plus grande clé inférieure ou égale**, sans vérifier qu'il s'agissait de la bonne.
- **`DEL_BT_NODE` désenchaînait par `PREC`**, qui n'est pas tenu à jour lors des scissions.
- **La situation se présente vite** : avec 5 enregistrements par feuille, une fusion survient dès la deuxième suppression dans une feuille.

Je l'ai remplacé par une **suppression sans rééquilibrage**. On retire la clé exacte de sa feuille, on tasse les suivantes et on réécrit la feuille ; les tiges ne sont pas touchées. Une feuille peut rester peu remplie, voire vide. C'est une variante correcte du B+-arbre pour une recherche **exacte**, celle du catalogue (`EXACTFIND`).

L'arbre des extensions, à recherche « plus grande clé inférieure ou égale », n'est l'objet d'aucune suppression aujourd'hui. Il faudra y revenir avant d'effacer des fichiers. Une suppression avec fusion, correcte, pourra revenir lors de la revue du B-arbre.

Cette suppression rend possibles trois cas qu'il faut savoir traiter :

| Cas nouveau | Correction |
|---|---|
| Une feuille dont la première clé a été supprimée | `NUMBERBEFOREEQUAL` peut rendre 0 |
| Insertion devant la première clé d'une feuille pleine | scission adaptée |
| Recherche d'une clé plus petite que toutes les tiges | `BTFIND` lève `LEAFNOTFOUND` au lieu de boucler sans fin |

Au passage, `BTMODIFY` écrivait dans un bloc indéterminé quand la racine est une feuille, ce qui est le cas sur un volume neuf.

---

## 2b.1 B-arbre (`kalinda-files-impl-btrees.adb`)

**`DESCENTE_INSERTION`.** `ELTBEFORE` peut valoir 0 :

`src/impl_sys/kalinda-files-impl-btrees.adb`, ligne 155 après le lot 2. **Ancre :** `procedure DESCENTE_INSERTION … ELTBEFORE`

Bloc à remplacer :
```ada
    ELTBEFORE       : LEAFELTNUM        := NUMBERBEFOREEQUAL( N, FEUIL.KEY );  --| NE PEUT JAMAIS ETRE NUL (IL Y A UNE CLE MINIMALE DANS L'ARBRE)
```
Bloc à insérer :
```ada
    ELTBEFORE       : ELTCOUNT          := NUMBERBEFOREEQUAL( N, FEUIL.KEY );  --| 0 POSSIBLE DANS UNE FEUILLE DONT LA PREMIERE CLE A ETE SUPPRIMEE
```

`src/impl_sys/kalinda-files-impl-btrees.adb`, ligne 163 après le lot 2. **Ancre :** `DESCENTE_INSERTION, cas STEM : DESCENTE_INSERTION( N.PTR( ELTBEFORE ).DAT …`

Bloc à remplacer :
```ada
        DESCENTE_INSERTION( N.PTR( ELTBEFORE ).DAT, TR, FEUIL, INDIC, INSERTTIGE );  --| DESCENDRE DANS LA TIGE DE CE NIVEAU AU NIVEAU INFERIEUR
```
Bloc à insérer :
```ada
        if ELTBEFORE = 0 then ELTBEFORE := 1; end if;        --| CLE INFERIEURE A TOUTES LES TIGES : PREMIER FILS
        DESCENTE_INSERTION( N.PTR( ELTBEFORE ).DAT, TR, FEUIL, INDIC, INSERTTIGE );  --| DESCENDRE DANS LA TIGE DE CE NIVEAU AU NIVEAU INFERIEUR
```

**Scission d'une feuille pleine** quand la clé précède la première :

`src/impl_sys/kalinda-files-impl-btrees.adb`, lignes 210–219 après le lot 2. **Ancre :** `DESCENTE_INSERTION, cas LEAF sans place : NEWN.REC( 1 ) := FEUIL;`

Bloc à remplacer :
```ada
          NEWN.REC( 1 ) := FEUIL;                            --| METTRE LA FEUILLE DANS LE NOUVEAU NOEUD
          NEWN.REC( 2 .. NCOPY+1 ) := N.REC( ELTBEFORE+1 .. N.NUMELT );  --| RECOPIER LES RECS POST INSERTION DANS LE NOEUD SUIVANT
          NEWN.NUMELT := NCOPY + 1;                          --| NOMBRE D'ELEMENTS DANS LE NOUVEAU NOEUD
          NEWN.PREC   := NN;                                 --| CHAINER
          NEWN.NEXT   := N.NEXT;
          NODE_OUTPUT( TR.FIL, FLOB( NNEWN ), NEWN );        --| ECRIRE LE NUVEAU NOEUD

          N.NUMELT := N.NUMELT - NCOPY;                      --| NOMBRE D'ELEMENTS DANS L'ANCIEN NOEUD
          N.NEXT   := NNEWN;                                 --| CHAINER
          INSERTUP := ( FEUIL.KEY, NNEWN );                  --| TIGE A INSERER EN REMONTANT
```
Bloc à insérer :
```ada
          if ELTBEFORE = 0 then                              --| LA CLE PRECEDE LA PREMIERE DE LA FEUILLE PLEINE (APRES SUPPRESSIONS) :
            NCOPY := N.NUMELT - 1;                           --| N GARDE FEUIL ET R1, LE NOUVEAU NOEUD RECOIT R2 .. RN
            NEWN.REC( 1 .. NCOPY ) := N.REC( 2 .. N.NUMELT );
            NEWN.NUMELT := NCOPY;
            N.REC( 2 ) := N.REC( 1 );
            N.REC( 1 ) := FEUIL;
            N.NUMELT := 2;
            INSERTUP := ( NEWN.REC( 1 ).KEY, NNEWN );        --| TIGE A INSERER EN REMONTANT
          else
            NEWN.REC( 1 ) := FEUIL;                          --| METTRE LA FEUILLE DANS LE NOUVEAU NOEUD
            NEWN.REC( 2 .. NCOPY+1 ) := N.REC( ELTBEFORE+1 .. N.NUMELT );  --| RECOPIER LES RECS POST INSERTION DANS LE NOEUD SUIVANT
            NEWN.NUMELT := NCOPY + 1;                        --| NOMBRE D'ELEMENTS DANS LE NOUVEAU NOEUD
            N.NUMELT := N.NUMELT - NCOPY;                    --| NOMBRE D'ELEMENTS DANS L'ANCIEN NOEUD
            INSERTUP := ( FEUIL.KEY, NNEWN );                --| TIGE A INSERER EN REMONTANT
          end if;
          NEWN.PREC   := NN;                                 --| CHAINER
          NEWN.NEXT   := N.NEXT;
          NODE_OUTPUT( TR.FIL, FLOB( NNEWN ), NEWN );        --| ECRIRE LE NOUVEAU NOEUD

          N.NEXT   := NNEWN;                                 --| CHAINER
```

**`BTFIND`.** Il ne boucle plus quand aucune tige ne convient :

`src/impl_sys/kalinda-files-impl-btrees.adb`, lignes 280–286 après le lot 2. **Ancre :** `procedure BTFIND … SEARCH_INFEQ:`

Bloc à remplacer :
```ada
SEARCH_INFEQ:
      for NT in reverse 1..N.NUMELT loop                     --| PARCOURIR LES ENREGISTREMENTS TIGES EN DESCENDANT LES CLES
        if N.PTR( NT ).KEY <= KEY then                       --| A LA PREMIERE CLE DE TIGE <= A LA CLE DE RECHERCHE, DESCENDRE
          N := NODE_INPUT( T.FIL, FLOB( N.PTR( NT ).DAT ) );  --| POURSUIVRE LA RECHERCHE DANS CE NOEUD
          exit SEARCH_INFEQ;
        end if;
      end loop SEARCH_INFEQ;
```
Bloc à insérer :
```ada
      declare
        TROUVEE_TIGE          : BOOLEAN := FALSE;
      begin
SEARCH_INFEQ:
        for NT in reverse 1..N.NUMELT loop                   --| PARCOURIR LES ENREGISTREMENTS TIGES EN DESCENDANT LES CLES
          if N.PTR( NT ).KEY <= KEY then                     --| A LA PREMIERE CLE DE TIGE <= A LA CLE DE RECHERCHE, DESCENDRE
            N := NODE_INPUT( T.FIL, FLOB( N.PTR( NT ).DAT ) );  --| POURSUIVRE LA RECHERCHE DANS CE NOEUD
            TROUVEE_TIGE := TRUE;
            exit SEARCH_INFEQ;
          end if;
        end loop SEARCH_INFEQ;
        if not TROUVEE_TIGE then                             --| CLE INFERIEURE A TOUTES : AUCUNE FEUILLE NE LA CONTIENT
          raise LEAFNOTFOUND;                                --| (LA DESCENTE BOUCLAIT SANS FIN)
        end if;
      end;
```

**`BTMODIFY`.** `NN` est initialisé à la racine :

`src/impl_sys/kalinda-files-impl-btrees.adb`, ligne 350 après le lot 2. **Ancre :** `procedure BTMODIFY … NN : NODENUM;`

Bloc à remplacer :
```ada
    NN    : NODENUM;
```
Bloc à insérer :
```ada
    NN    : NODENUM           := T.BTROOT;                   --| LA RACINE, SI ELLE EST ELLE-MEME LA FEUILLE (ETAIT NON INITIALISE)
```

**`NUMBERBEFOREEQUAL`** rend 0 si aucune clé n'est inférieure ou égale :

`src/impl_sys/kalinda-files-impl-btrees.adb`, lignes 389–402 après le lot 2. **Ancre :** `function NUMBERBEFOREEQUAL … is`

Bloc à remplacer :
```ada
    NE              : ELTCOUNT          := N.NUMELT;
  begin                                                      --| LES CLES SONT CROISSANTES EN MONTANT DANS LE TABLEAU ET ON CHERCHE LA PLUS GRANDE <= A CELLE DE RECHERCHE
    if N.KIND = STEM then
      loop                                                   --| COMPTER LE NOMBRE DE TIGES DE CLES <= A CELLE DE RECHERCHE
        exit when N.PTR( NE ).KEY <= KEY;
        NE:= NE - 1;
      end loop;
    else
      loop                                                   --| COMPTER LE NOMBRE DE TIGES DE CLES <= A CELLE DE RECHERCHE
        exit when N.REC( NE ).KEY <= KEY;
        NE:= NE - 1;
      end loop;
    end if;
    return NE;
```
Bloc à insérer :
```ada
    NE              : ELTCOUNT          := N.NUMELT;
  begin                                                      --| PLUS GRANDE CLE <= A CELLE DE RECHERCHE ; 0 SI AUCUNE
    if N.KIND = STEM then
      while NE > 0 and then not ( N.PTR( NE ).KEY <= KEY ) loop
        NE := NE - 1;
      end loop;
    else
      while NE > 0 and then not ( N.REC( NE ).KEY <= KEY ) loop  --| FEUILLE VIDE OU PREMIERE CLE SUPPRIMEE : 0
        NE := NE - 1;
      end loop;
    end if;
    return NE;
```

**`BTDELETE`** est remplacé entièrement, avec sa procédure interne `DESCENTE_DELETION`. `DEL_BT_NODE` n'a plus d'appelant.

`src/impl_sys/kalinda-files-impl-btrees.adb`, lignes 408–639 (232 lignes, voir le patch). **Ancre :** `procedure BTDELETE`

Bloc à insérer à la place :
```ada
          procedure                     BTDELETE                      ( T       :in out TREE;
                                                                        KEY     :KEY_TYPE )
  is                                                         --| SUPPRESSION SANS REEQUILIBRAGE : LA CLE EST RETIREE DE SA FEUILLE,
    NN              : NODENUM           := T.BTROOT;         --| QUI PEUT RESTER PEU REMPLIE, VOIRE VIDE (RECHERCHE EXACTE
    N               : NODE              := NODE_INPUT( T.FIL, FLOB( NN ) );  --| INCHANGEE ; LES TIGES NE SONT PAS MODIFIEES)
  begin
STEM_DESCENT:
    while N.KIND = STEM loop                                 --| DESCENTE COMME POUR BTMODIFY
      declare
        NT          : ELTCOUNT          := 1;
      begin
SEARCH_INFEQ:
        for I in reverse 1..N.NUMELT loop
          if N.PTR( I ).KEY <= KEY then
            NT := I;
            exit SEARCH_INFEQ;
          end if;
        end loop SEARCH_INFEQ;
        NN := N.PTR( NT ).DAT;
        N  := NODE_INPUT( T.FIL, FLOB( NN ) );
      end;
    end loop STEM_DESCENT;
SEARCH_DELETE_LEAF:
    for I in 1..N.NUMELT loop
      if N.REC( I ).KEY = KEY then                           --| LA CLE EXACTE
        N.REC( I .. N.NUMELT-1 ) := N.REC( I+1 .. N.NUMELT );  --| TASSER LES SUIVANTES
        N.NUMELT := N.NUMELT - 1;
        NODE_OUTPUT( T.FIL, FLOB( NN ), N );                 --| ECRIRE LA FEUILLE
        return;
      end if;
    end loop SEARCH_DELETE_LEAF;

    raise LEAFNOTFOUND;                                      --| CLE ABSENTE

  end     BTDELETE;
```


## 2b.2 `FILES.IMPL` — chemin `"Vol:"`, `RENAME`, rectangles de `FORMAT`

**Spécification** de `SYNC_RENAME`, dans le paquetage `SYNC`. Ada 83 exige la même forme de paramètres que dans le corps : pas de regroupement `NAM, NOUVEAU`.

`src/impl_sys/kalinda-files-impl.adb`, ligne 394 après le lot 2. **Ancre :** `procedure SYNC_DELETE ( FILE … ) (spécification de SYNC)`

Bloc à remplacer :
```ada
    procedure SYNC_DELETE               ( FILE :in out FILE_TYPE );
```
Bloc à insérer :
```ada
    procedure SYNC_DELETE               ( FILE :in out FILE_TYPE );
    procedure SYNC_RENAME     ( FOLD :FOLDER; NAM :FILNAM; NOUVEAU :FILNAM );  --| CHANGE LE NOM D'UN ELEMENT DU DOSSIER FOLD
```

**`FORMAT`.** Le rectangle de fenêtre de la racine et de la Corbeille est écrit en `(H, V)`. L'ancien, `((300,50),(350,400))`, donnait une fenêtre de 50 points de large. Seuls les volumes formatés à l'avenir sont concernés.

`src/impl_sys/kalinda-files-impl.adb`, ligne 813 après le lot 2. **Ancre :** `FORMAT … DESKREC ROOT … WIN_PORT_RECT`

Bloc à remplacer :
```ada
                                                            WIN_PORT_RECT       => ((300,50),(350,400)),
```
Bloc à insérer :
```ada
                                                            WIN_PORT_RECT       => ( TOP_LEFT=> (H=> 60, V=> 80), BOT_RIGHT=> (H=> 460, V=> 330) ),  --| POINT = (H, V)
```

`src/impl_sys/kalinda-files-impl.adb`, ligne 836 après le lot 2. **Ancre :** `FORMAT … DESKREC DU TRASH FOLDER … WIN_PORT_RECT`

Bloc à remplacer :
```ada
                                                            WIN_PORT_RECT       => ((300,50),(350,400)),
```
Bloc à insérer :
```ada
                                                            WIN_PORT_RECT       => ( TOP_LEFT=> (H=> 60, V=> 80), BOT_RIGHT=> (H=> 460, V=> 330) ),  --| POINT = (H, V)
```

**`TRANSLATE`.** Le chemin `"Vol:"` seul désigne désormais le dossier racine lui-même, exactement comme `":"` depuis la racine. Avant, `NAME` restait indéfini.

`src/impl_sys/kalinda-files-impl.adb`, ligne 1240 après le lot 2. **Ancre :** `TRANSLATE … when VOLPART => … FOLLOW.ID := 1;`

Bloc à remplacer :
```ada
        FOLLOW.ID := 1;                                      --| ET L'ON DONNE LE REPERTOIRE RACINE DU VOLUME AINSI NOMME
```
Bloc à insérer :
```ada
        FOLLOW.ID := 1;                                      --| ET L'ON DONNE LE REPERTOIRE RACINE DU VOLUME AINSI NOMME
        if REMAINSTART = 0 then                              --| CHEMIN "VOL:" SEUL : LE DOSSIER RACINE LUI-MEME,
          declare                                            --| DESIGNE COMME ":" DEPUIS LA RACINE (NAME ETAIT INDEFINI)
            KTL               : KTLEAF;
            CLETROUVEE        : KTKEY;
          begin
            CATTREES.BTFIND(  T                   => VCB( FOLLOW.VOL ).DSK_INFO.CATTREE,
                                        KEY                 => (KEY_TYPE=>UP_LNK, IOWNER=>1),  --| LIEN REMONTANT DE LA RACINE : SON NOM
                                        TROUVEE   => CLETROUVEE,
                                        DATA                => KTL
                                        );
            NAME     := KTL.NAM;
            FOLLOW   := ( FOLLOW.VOL, KTL.IUP_OWNER );       --| ET LE DOSSIER QUI LA CONTIENT
            ELT_TYPE := FOLDER_ELT;
          end;
        end if;
```

**`RENAME`.** C'était un bouchon. Il refuse les noms vides, de plus de 31 caractères ou contenant `:` (`NAME_ERROR`), puis appelle `SYNC_RENAME` sous le verrou du volume.

`src/impl_sys/kalinda-files-impl.adb`, lignes 1684–1687 après le lot 2. **Ancre :** `procedure RENAME … is`

Bloc à remplacer :
```ada
is
begin
  null;
end       RENAME;
```
Bloc à insérer :
```ada
is
  FOLD              : FOLDER;
  NAM                         : FILNAM;
  ELT_TYPE                    : CAT_ELTTYPE;
begin
  if NEW_NAME'LENGTH = 0 or NEW_NAME'LENGTH > 31 then        --| LONGUEUR D'UN FILNAM
    raise IO_EXCEPTIONS.NAME_ERROR;
  end if;
  for I in NEW_NAME'RANGE loop
    if NEW_NAME( I ) = ':' then                              --| UN NOM SIMPLE NE CONTIENT PAS LE SEPARATEUR DE CHEMIN
      raise IO_EXCEPTIONS.NAME_ERROR;
    end if;
  end loop;
  TRANSLATE( FROMFOLDER, OLD_NAME, FOLD, NAM, ELT_TYPE );    --| DOSSIER CONTENANT L'ELEMENT ET SON NOM ACTUEL
  declare
    VOL             : constant VOLUME   := FOLD.VOL;
  begin
    VCB( VOL ).VTSK.ATT;
    SYNC_RENAME( FOLD, NAM, TYPES.COPY( NEW_NAME ) );
    VCB( VOL ).VTSK.FIN;
  exception
    when others => VCB( VOL ).VTSK.FIN;                      --| NE JAMAIS GARDER LE VERROU DU VOLUME SUR EXCEPTION
      raise;
  end;

end       RENAME;
```


## 2b.3 `FILES.IMPL.SYNC` — valence et `SYNC_RENAME`

**`MAJ_VALENCE`.** C'est une procédure nouvelle, placée avant `SYNC_CREATE`. Elle retrouve le dossier par son lien remontant (parent et nom), puis ajuste la valence de son enregistrement bureau.

`src/impl_sys/kalinda-files-impl-sync.adb`, ligne 283 après le lot 2. **Ancre :** `(ligne vide avant procedure SYNC_CREATE)`

Bloc à remplacer :
```ada

```
Bloc à insérer :
```ada

                                        -----------
          procedure                     MAJ_VALENCE                             ( FOLD     :FOLDER;
                                                                        ECART    :INTEGER )
is                                                           --| AJUSTE LA VALENCE (NOMBRE D'ELEMENTS) DU DOSSIER FOLD
  DVI               : DSK_VOL_INFO                renames VCB( FOLD.VOL ).DSK_INFO;
  LIEN              : KTLEAF;
  CLETROUVEE        : KTKEY;
begin
  CATTREES.BTFIND( DVI.CATTREE, (KEY_TYPE=> UP_LNK, IOWNER=> FOLD.ID), CLETROUVEE, LIEN );  --| LIEN REMONTANT : PARENT ET NOM DE FOLD
  declare
    CLE             : constant KTKEY    := (KEY_TYPE=> DESK_REC, IOWNER=> LIEN.IUP_OWNER, NAM=> LIEN.NAM);
    BUREAU          : KTLEAF;
  begin
    CATTREES.BTFIND( DVI.CATTREE, CLE, CLETROUVEE, BUREAU );  --| ENREGISTREMENT BUREAU DE FOLD
    declare
      V             : INTEGER           := INTEGER( BUREAU.DINFO.VALENCE ) + ECART;
    begin
      if V < 0 then V := 0; elsif V > 255 then V := 255; end if;  --| LA VALENCE EST UN UBYTE
      BUREAU.DINFO.VALENCE := UBYTE( V );
    end;
    CATTREES.BTMODIFY( DVI.CATTREE, CLE, BUREAU );
  end;

end       MAJ_VALENCE;
          -----------
```

**`SYNC_CREATE`** appelle `MAJ_VALENCE` pour le dossier parent. Elle remplace le `UPDATEVALENCE` resté en commentaire.

`src/impl_sys/kalinda-files-impl-sync.adb`, ligne 390 après le lot 2. **Ancre :** `SYNC_CREATE … end case;`

Bloc à remplacer :
```ada
    end case;
```
Bloc à insérer :
```ada
    end case;
    MAJ_VALENCE( FOLD, +1 );                                 --| UN ELEMENT DE PLUS DANS LE DOSSIER (ETAIT "UPDATEVALENCE" EN COMMENTAIRE)
```

**`SYNC_RENAME`.** Elle opère dans cet ordre :
1. contrôle de l'ancien nom (`NAME_ERROR` s'il est absent) et du nouveau (`USE_ERROR` s'il est déjà pris, comme `dupFNErr`) ;
2. suppression puis ajout de l'enregistrement bureau ;
3. pour un dossier, mise à jour du nom porté par son lien remontant ;
4. pour la racine, mise à jour du nom du volume (`DSK_INFO.NOM`, que lit `VOLNAMED`) ;
5. écriture du volume.

`src/impl_sys/kalinda-files-impl-sync.adb`, ligne 397 après le lot 2. **Ancre :** `end SYNC_CREATE;`

Bloc à remplacer :
```ada
end       SYNC_CREATE;
```
Bloc à insérer :
```ada
end       SYNC_CREATE;
          -----------


                                        -----------
          procedure                     SYNC_RENAME                             ( FOLD     :FOLDER;
                                                                        NAM      :FILNAM;
                                                                        NOUVEAU :FILNAM )
is                                                           --| LA CLE DE L'ENREGISTREMENT BUREAU CHANGE : SUPPRESSION PUIS AJOUT
  DVI               : DSK_VOL_INFO                renames VCB( FOLD.VOL ).DSK_INFO;
  ANCIENNE          : constant KTKEY    := (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM);
  NOUVELLE          : constant KTKEY    := (KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NOUVEAU);
  BUREAU  : KTLEAF;
  CLETROUVEE        : KTKEY;
begin
  if NOUVELLE = ANCIENNE then                                --| NOM INCHANGE
    return;
  end if;
  begin
    CATTREES.BTFIND( DVI.CATTREE, ANCIENNE, CLETROUVEE, BUREAU );  --| L'ELEMENT A RENOMMER
  exception
    when CATTREES.LEAFNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
  end;
  declare
    AUTRE : KTLEAF;
  begin
    CATTREES.BTFIND( DVI.CATTREE, NOUVELLE, CLETROUVEE, AUTRE );  --| LE NOUVEAU NOM EST-IL DEJA PRIS ?
    raise IO_EXCEPTIONS.USE_ERROR;
  exception
    when CATTREES.LEAFNOTFOUND => null;
  end;
  CATTREES.BTDELETE( DVI.CATTREE, ANCIENNE );
  CATTREES.BTADD   ( DVI.CATTREE, NOUVELLE, BUREAU );        --| MEME ENREGISTREMENT BUREAU SOUS LA NOUVELLE CLE
  if BUREAU.DINFO.ELTYP = FOLDER_ELT then                    --| LE LIEN REMONTANT D'UN DOSSIER PORTE SON NOM
    CATTREES.BTMODIFY( DVI.CATTREE, (KEY_TYPE=> UP_LNK, IOWNER=> BUREAU.DINFO.IFOL),
                               (LTYPE=> UP_LNK, IUP_OWNER=> FOLD.ID, NAM=> NOUVEAU) );
    if BUREAU.DINFO.IFOL = 1 then                            --| RACINE : C'EST AUSSI LE NOM DU VOLUME
      DVI.NOM := NOUVEAU;
    end if;
  end if;
  DVI.INFO.MODIF_DATE := CALENDAR.CLOCK;                     --| MAJ DE LA DATE DE MODIFICATION DU VOLUME
  SYNC_FLUSH( FOLD.VOL );                                    --| MAJ DU VOLUME

end       SYNC_RENAME;
```


## 2b.4 TextEdit — recalcul mono-ligne

`RECALCUL_TEXTE_CONTRAINT` rendait `LINE_START := ICDL`, la position du *caractère* de début de ligne (0 pour la première), au lieu du *numéro* de ligne. C'était la cause du `CONSTRAINT_ERROR` à la première frappe dans l'éditeur de nom.

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 343 après le lot 2. **Ancre :** `RECALCUL_TEXTE_CONTRAINT … LINE_START := ICDL;`

Bloc à remplacer :
```ada
    LINE_START := ICDL;
```
Bloc à insérer :
```ada
    LINE_START := NUM_START_LINE;                            --| UN NUMERO DE LIGNE (ICDL EST LA POSITION DU PREMIER CARACTERE)
```


## 2b.5 Finder — fin d'édition du nom (`EDIT_CMDS`)

La liste à considérer est celle de l'élément édité (`ELT_EN_EDITION.LST`). `CUR_LIST` a pu changer : un clic sur le bureau la remet sur la liste du bureau *avant* l'appel.

`src/finder/finder_code-edit_cmds.adb`, ligne 171 après le lot 2. **Ancre :** `procedure FIN_EDITION_NOM … CUR_LIST.all.all.E.EDIT_NAME := null;`

Bloc à remplacer :
```ada
  CUR_LIST.all.all.E.EDIT_NAME := null;                      --| LA LISTE COURANTE SUR LAQUELLE ON MODIFIE UN NOM, N'A PLUS DE CHAMP EN EDITION
```
Bloc à insérer :
```ada
  ELT_EN_EDITION.LST.all.all.E.EDIT_NAME := null;            --| LA LISTE DE L'ELEMENT EDITE N'A PLUS DE CHAMP EN EDITION
```

**Le bloc principal est réécrit :**
- **Longueur du nom.** Le nom est lu sur sa longueur **logique**, l'en-tête du texte (`teLength`), et non sur la taille du bloc.
- **Validation.** On vérifie la longueur et l'absence de `:`.
- **Appel de `FILES.RENAME`**, avec `"NOM:"` pour un volume et `":NOM"` dans le dossier de la liste sinon.
- **Refus.** En cas de refus (`USE_ERROR`, `NAME_ERROR`), l'ancien nom est conservé et retracé.
- **Effacement.** La zone de l'ancien nom est effacée avant de dessiner le nouveau, qui peut être plus court.
- **Titre de fenêtre.** Il ne change que si le renommage a été accepté.

`src/finder/finder_code-edit_cmds.adb`, lignes 173–203 après le lot 2. **Ancre :** `procedure FIN_EDITION_NOM … declare`

Bloc à remplacer :
```ada
  declare
    use WINDOWS, FILES, TOOL_UTILS;
    FLE             : FLIST_ELT         renames ELT_EN_EDITION.LST.all.all.T ( ELT_EN_EDITION.IDX );
    FI              : FINFO             renames FLE.INFO;
    ANCIEN_NOM      : FILNAM            := FLE.NAME;         --| CONSERVER L'ANCIEN NOM POUR LES OPERATIONS FICHIER ULTERIEURES
    NEW_NAME_HDL    : STRING_HDL        := TE_GET_TEXT ( ACTIVE_TE_HDL );
    NEW_NAME_OBJ    : STRS.OBJET        renames NEW_NAME_HDL.all.all;
    NEW_NAME        : STRING( NEW_NAME_OBJ.PREMIER .. NEW_NAME_OBJ.DERNIER )    := STRING ( NEW_NAME_HDL.all.all.T );
  begin
    FLE.NAME   := TYPES.COPY( NEW_NAME );                    --| REPORTER LE NOM EDITE
    ERASE_RECT ( ACTIVE_TE_HDL.all.all.E.VIEW_RECT );        --| ERASE LE RECTANGLE D'EDITION
    DO_DRAW    ( ELT_EN_EDITION );                           --| ET RETRACER L'ELEMENT
    TE_DISPOSE ( ACTIVE_TE_HDL );                            --| SE DEBARASSER DE L'EDITEUR ET DE SON TEXTE
    if GET_PORT /= GET_W_MGR_PORT then                       --| SI L'ON EST DANS UN PORT FENETRE (QUI A DES BARRES DE DEFILEMENT)
      CALC_BOX ( CUR_LIST );                                 --| RECALCULER L'ENGLOBANT DE LA LISTE QUI A PU CHANGER A CAUSE DE LA LONGUEUR DU NOM
      declare
        ORIG        : constant FELT_REF := ( CUR_LIST.all.all.NEXT, CUR_LIST.all.all.E.ORIG_ELT_IDX );  --| ELEMENT ORIGINE DE LA LISTE, DANS LA LISTE PARENTE
      begin
        ACTIVATE_SCROLLERS ( ORIG.LST.all.all.T( ORIG.IDX ).INFO.WIN );  --| BARRES DE LA FENETRE QUI MONTRE LA LISTE (FI.WIN EST CELLE DE L'ELEMENT RENOMME)
      end;
    end if;
    SET_PORT ( SAVE_PORT );                                  --| RESTAURER LE PORT DANS LEQUEL ON ETAIT
    if FI.FLAGS ( OPENED ) and FI.ELTYP = FOLDER_ELT then    --| SI L'ELEMENT EST OUVERT ET QUE C'EST UN REPERTOIRE
      SET_W_TITLE ( FI.WIN, NEW_NAME );                      --| IL FAUT CHANGER LE NOM DE SA FENETRE
    end if;

    if FI.ICON_ID = TOOL_UTILS.DISK_ICON_ID then             --| POUR LES VOLUMES LE NOM EST UTILISE SANS PREFIXE POUR LE RENAME
      ANCIEN_NOM.LEN := ANCIEN_NOM.LEN + 1;                  --| AUGMENTER SA LONGUEUR
      ANCIEN_NOM.S ( INTEGER(ANCIEN_NOM.LEN) ) := ':';       --| POSTFIXER PAR ':' LE NOM DE VOLUME
    end if;
  end;
```
Bloc à insérer :
```ada
  declare
    use WINDOWS, FILES, TOOL_UTILS;
    FLE             : FLIST_ELT         renames ELT_EN_EDITION.LST.all.all.T ( ELT_EN_EDITION.IDX );
    FI              : FINFO             renames FLE.INFO;
    ANCIEN_NOM      : FILNAM            := FLE.NAME;         --| CONSERVER L'ANCIEN NOM POUR LE RENOMMAGE
    NEW_NAME_HDL    : STRING_HDL        := TE_GET_TEXT ( ACTIVE_TE_HDL );
    NEW_NAME_OBJ    : STRS.OBJET        renames NEW_NAME_HDL.all.all;
    NEW_NAME        : STRING( 1 .. NEW_NAME_OBJ.E )         := STRING ( NEW_NAME_OBJ.T( 1 .. NEW_NAME_OBJ.E ) );  --| LONGUEUR LOGIQUE (L'ENTETE), PAS LA TAILLE DU BLOC
    ACCEPTE         : BOOLEAN           := NEW_NAME'LENGTH in 1 .. 31;  --| LONGUEUR D'UN FILNAM
  begin
    for I in NEW_NAME'RANGE loop
      if NEW_NAME( I ) = ':' then ACCEPTE := FALSE; end if;  --| ':' SEPARE LES PARTIES D'UN CHEMIN
    end loop;
    if ACCEPTE and FI.ICON_ID /= TOOL_UTILS.TRASH_ICON_ID then  --| LA CORBEILLE DU BUREAU N'EST PAS UN ELEMENT DU DISQUE
      declare
        NOM         : constant STRING   := ANCIEN_NOM.S( 1 .. NATURAL( ANCIEN_NOM.LEN ) );
      begin
        if FI.ICON_ID = TOOL_UTILS.DISK_ICON_ID then
          FILES.RENAME( NOM & ':', NEW_NAME, NO_FOLDER );    --| UN VOLUME SE DESIGNE PAR "NOM:"
        else
          FILES.RENAME( ':' & NOM, NEW_NAME, ELT_EN_EDITION.LST.all.all.E.FOLD );  --| UN ELEMENT PAR ":NOM" DANS LE DOSSIER DE SA LISTE
        end if;
      exception
        when IO_EXCEPTIONS.USE_ERROR | IO_EXCEPTIONS.NAME_ERROR =>  --| NOM DEJA PRIS OU INCORRECT :
          ACCEPTE := FALSE;                                  --| L'ANCIEN NOM EST CONSERVE
      end;
    end if;
    if ACCEPTE then
      declare
        DEBUT       : POINT;
        R : RECT;
      begin
        NAME_RECT  ( ELT_EN_EDITION, DEBUT, R );             --| EFFACER LA ZONE DE L'ANCIEN NOM (ET DE SA SELECTION),
        INSET_RECT ( R, (V => 0, H => -3) );                 --| ELARGIE COMME DANS DO_DRAW : LE NOUVEAU PEUT ETRE PLUS COURT
        ERASE_RECT ( R );
      end;
      FLE.NAME := TYPES.COPY( NEW_NAME );                    --| REPORTER LE NOM EDITE
    end if;
    ERASE_RECT ( ACTIVE_TE_HDL.all.all.E.VIEW_RECT );        --| ERASE LE RECTANGLE D'EDITION
    DO_DRAW    ( ELT_EN_EDITION );                           --| ET RETRACER L'ELEMENT (NOUVEAU OU ANCIEN NOM)
    TE_DISPOSE ( ACTIVE_TE_HDL );                            --| SE DEBARASSER DE L'EDITEUR ET DE SON TEXTE
    if GET_PORT /= GET_W_MGR_PORT then                       --| SI L'ON EST DANS UN PORT FENETRE (QUI A DES BARRES DE DEFILEMENT)
      CALC_BOX ( ELT_EN_EDITION.LST );                       --| RECALCULER L'ENGLOBANT DE LA LISTE DE L'ELEMENT
      declare
        ORIG        : constant FELT_REF := ( ELT_EN_EDITION.LST.all.all.NEXT, ELT_EN_EDITION.LST.all.all.E.ORIG_ELT_IDX );  --| ELEMENT ORIGINE DE CETTE LISTE (CUR_LIST A PU CHANGER : CLIC SUR LE BUREAU)
      begin
        ACTIVATE_SCROLLERS ( ORIG.LST.all.all.T( ORIG.IDX ).INFO.WIN );  --| BARRES DE LA FENETRE QUI MONTRE LA LISTE
      end;
    end if;
    SET_PORT ( SAVE_PORT );                                  --| RESTAURER LE PORT DANS LEQUEL ON ETAIT
    if ACCEPTE and FI.FLAGS ( OPENED ) and FI.ELTYP = FOLDER_ELT then  --| SI L'ELEMENT RENOMME EST UN REPERTOIRE OUVERT
      SET_W_TITLE ( FI.WIN, NEW_NAME );                      --| IL FAUT CHANGER LE NOM DE SA FENETRE
    end if;
  end;
```


## 2b.6 Finder — position des fenêtres

**Décalage en escalier** des fenêtres ouvertes au rectangle par défaut :

`src/finder/finder_code-lists.adb`, ligne 11 après le lot 2. **Ancre :** `package body LISTS … use FONTS, TOOL_UTILS;`

Bloc à remplacer :
```ada
  use FONTS, TOOL_UTILS;
```
Bloc à insérer :
```ada
  use FONTS, TOOL_UTILS;
  DECALAGE_DEFAUT   : NATURAL           := 0;                --| RANG DE LA PROCHAINE FENETRE OUVERTE AU RECTANGLE PAR DEFAUT
```

`src/finder/finder_code-lists.adb`, ligne 1200 après le lot 2. **Ancre :** `TRAITE_FOLDER … WRECT := FENETRE_PAR_DEFAUT;`

Bloc à remplacer :
```ada
                    WRECT := FENETRE_PAR_DEFAUT;
```
Bloc à insérer :
```ada
                    WRECT := FENETRE_PAR_DEFAUT;
                    declare
                      D       : constant SHORT    := SHORT( 20 * ( DECALAGE_DEFAUT mod 8 ) );  --| EN ESCALIER, COMME LE FINDER
                    begin
                      OFFSET_RECT( WRECT, ( H=> D, V=> D ) );
                    end;
                    DECALAGE_DEFAUT := DECALAGE_DEFAUT + 1;
```

**Mémoire sur disque à la fermeture.** C'est le rôle des champs `frRect` et `frScroll` du `DInfo` dans Inside Macintosh. On relit le `FINFO` sur disque, on n'y change que le rectangle et le défilement, puis on le réécrit. On ne recopie donc pas les drapeaux propres au Finder, comme `SELECTED` ou `OPENED`. Le rectangle global se calcule comme dans `REPORTE_PORTRECT`.

`src/finder/finder_code.adb`, ligne 731 après le lot 2. **Ancre :** `EXEC_FERMETURE … LDF := LIST_OF( F ); begin`

Bloc à remplacer :
```ada
      begin
```
Bloc à insérer :
```ada
      begin
        if LDF /= TRASH_LIST then                            --| MEMORISER SUR DISQUE LE RECTANGLE ET LE DEFILEMENT DE LA FENETRE
          declare                                            --| (INSIDE MACINTOSH : FRRECT ET FRSCROLL DU DINFO)
            use FILES;
            PORT              : GRAF_PORT                   := PORT_OF( F );
            R                 : RECT              := PORT.all.all.O.PORT_RECT;
            DEFIL             : constant POINT    := R.TOP_LEFT;  --| ORIGINE LOCALE = POSITION DE DEFILEMENT
            ORIG_LST          : constant FLIST    := LDF.all.all.NEXT;
            ORIG_IDX          : constant FELT_IDX := LDF.all.all.E.ORIG_ELT_IDX;
            NOM               : constant STRING   := ORIG_LST.all.all.T( ORIG_IDX ).NAME.S(
                                                            1 .. NATURAL( ORIG_LST.all.all.T( ORIG_IDX ).NAME.LEN ) );
            FI                : FINFO;
          begin
            OFFSET_RECT( R, - PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );  --| EN COORDONNEES GLOBALES (COMME REPORTE_PORTRECT)
            if ORIG_LST.all.all.E.FOLD = NO_FOLDER then      --| VOLUME DU BUREAU : "NOM:"
              GET_F_INFO( NOM & ':', NO_FOLDER, FI );
              FI.WIN_PORT_RECT := R;
              FI.SCROLL_POS    := DEFIL;
              SET_F_INFO( NOM & ':', NO_FOLDER, FI );
            else                                             --| DOSSIER : ":NOM" DANS LE DOSSIER PARENT
              GET_F_INFO( ':' & NOM, ORIG_LST.all.all.E.FOLD, FI );
              FI.WIN_PORT_RECT := R;
              FI.SCROLL_POS    := DEFIL;
              SET_F_INFO( ':' & NOM, ORIG_LST.all.all.E.FOLD, FI );
            end if;
            ORIG_LST.all.all.T( ORIG_IDX ).INFO.WIN_PORT_RECT := R;  --| ET DANS LA LISTE PARENTE
            ORIG_LST.all.all.T( ORIG_IDX ).INFO.SCROLL_POS    := DEFIL;
          end;
        end if;
```


## 2b.7 Control Manager et QuickDraw — la retaille

**`STD_DRAW_PROC`.** La variable qui recevait la région de l'ascenseur (`CREC.DATA`) était déclarée dans un bloc interne refermé aussitôt. La suite du dessin travaillait sur une *autre* `CURSRGN`, celle du bloc englobant, nulle.

`src/impl_sys/kalinda-controls-impl.adb`, lignes 524–534 après le lot 2. **Ancre :** `STD_DRAW_PROC … declare CURSRGN …`

Bloc à remplacer :
```ada
      declare
        CURSRGN     : RGN_HDL := RGNS.TO_HDL( CREC.DATA );   --| POINTER LA REGION CURSEUR
        begin
          if DVDH.V > DVDH.H then                            --| BARRE VERTICALE
            RECT_RGN ( CURSRGN,( (V=> SCROLLER_WIDTH, H=> 1),
          (V=> 2*SCROLLER_WIDTH, H=> SCROLLER_WIDTH) ) );    --| REMETTRE LA REGION RECTANGULAIRE DU CURSEUR A SON ZERO
          else
            RECT_RGN( CURSRGN,( (V=> 1, H=> SCROLLER_WIDTH),
                              (V=> SCROLLER_WIDTH, H=> 2*SCROLLER_WIDTH) ) );  --| REMETTRE LA REGION RECTANGULAIRE DU CURSEUR A SON ZERO
          end if;
        end;
```
Bloc à insérer :
```ada
        CURSRGN := RGNS.TO_HDL( CREC.DATA );                 --| LA REGION DU CURSEUR DANS LA VARIABLE DU BLOC ENGLOBANT
          if DVDH.V > DVDH.H then                            --| (UN BLOC INTERNE LA MASQUAIT : LA SUITE TRAITAIT UNE REGION NULLE)
            RECT_RGN ( CURSRGN,( (V=> SCROLLER_WIDTH, H=> 1),
          (V=> 2*SCROLLER_WIDTH, H=> SCROLLER_WIDTH) ) );    --| REMETTRE LA REGION RECTANGULAIRE DU CURSEUR A SON ZERO
          else
            RECT_RGN( CURSRGN,( (V=> 1, H=> SCROLLER_WIDTH),
                              (V=> SCROLLER_WIDTH, H=> 2*SCROLLER_WIDTH) ) );  --| REMETTRE LA REGION RECTANGULAIRE DU CURSEUR A SON ZERO
          end if;
```

**`SET_C_REF_CON` et `GET_C_REF_CON`** écrivaient et lisaient `DATA`, la région de l'ascenseur propre au CDEF, au lieu de `REF_CON`. Elles n'ont aucun appelant aujourd'hui, mais un premier appel aurait écrasé la région.

`src/impl_sys/kalinda-controls-impl.adb`, ligne 1306 après le lot 2. **Ancre :** `procedure SET_C_REF_CON`

Bloc à remplacer :
```ada
  begin  THE_CONTROL.all.all.O.DATA := DATA;
```
Bloc à insérer :
```ada
  begin  THE_CONTROL.all.all.O.REF_CON := DATA;              --| LE REFCON (DATA EST LA REGION DU CURSEUR, PROPRE AU CDEF)
```

`src/impl_sys/kalinda-controls-impl.adb`, ligne 1316 après le lot 2. **Ancre :** `function GET_C_REF_CON`

Bloc à remplacer :
```ada
  begin  return THE_CONTROL.all.all.O.DATA;
```
Bloc à insérer :
```ada
  begin  return THE_CONTROL.all.all.O.REF_CON;               --| LE REFCON
```

**`OFFSET_RGN`.** `RGN.all.all` était renommé dans la partie déclarative, donc avant le test `RGN = null`. On applique le motif d'`INSET_RGN`.

`src/impl_sys/kalinda-draw-impl.adb`, lignes 1362–1368 après le lot 2. **Ancre :** `procedure OFFSET_RGN`

Bloc à remplacer :
```ada
  O       : RGNS.OBJET        renames RGN.all.all;
  use RGNS;
begin
  if RGN = null then                                         --| EN CAS DE POIGNEE NIL, ON NE FAIT RIEN
    return;
  end if;
  OFFSET_RECT ( O.E, DH_DV );                                --| TRANSLATER LE CADRE
```
Bloc à insérer :
```ada
  use RGNS;
begin
  if RGN = null then                                         --| EN CAS DE POIGNEE NIL, ON NE FAIT RIEN
    return;
  end if;
  declare
    O     : RGNS.OBJET        renames RGN.all.all;           --| RENOMME APRES LE TEST, COMME DANS INSET_RGN
  begin
  OFFSET_RECT ( O.E, DH_DV );                                --| TRANSLATER LE CADRE
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 1392 après le lot 2. **Ancre :** `fin de OFFSET_RGN`

Bloc à remplacer :
```ada
end;
```
Bloc à insérer :
```ada
  end;
end;
```


## 2b.8 Banc d'essai

`scripts/essai_x11.sh` gagne deux primitives :
- **`taper TEXTE`** : frappe au clavier ;
- **`tirer X1 Y1 X2 Y2`** : glisser bouton enfoncé.

Il gagne aussi quatre scénarios, mentionnés dans `README.md` :

| Scénario | Ce qu'il fait |
|---|---|
| `renommer` | « Archives », refus du doublon, relecture du catalogue |
| `volume` | renommer la disquette en « Disque » et ouvrir sa fenêtre |
| `position` | escalier, déplacement, fermeture, réouverture |
| `retaille` | réduire puis agrandir une fenêtre contenant trois dossiers |

---

## Validation

J'ai appliqué la chaîne complète sur un clone neuf de `main` : lot 0 avec son ménage, lots 1, 2 et 2b. Le résultat est identique à ma branche, et les deux cibles se construisent.

| Scénario | Résultat |
|---|---|
| les 11 scénarios interactifs (`bureau` à `corbeille`) | vivant ; CPU au repos de 0,5 à 1 % |
| `arret` | terminé, code 0 |
| **persistance**, en deux sessions sur le même `FA` | voir ci-dessous |

Le détail de l'essai de persistance :
- **Session 1.** Je crée un dossier, je le renomme « Archives », je déplace la fenêtre puis la ferme, et je fais Shutdown (code 0).
- **Session 2.** La fenêtre du volume se rouvre à la position déplacée, et le dossier « Archives » s'y trouve (code 0).

## Limites connues

- **Défilement.** Les messages `CALC`, `DRAG`, `POSITION`, `THUMB` et `TRACK` du CDEF standard sont des bouchons (`null`). Les barres ne deviennent donc pas actives quand le contenu déborde, et ni l'ascenseur ni le suivi des flèches ne fonctionnent. Compléter le Control Manager mérite un lot à part, avec `finder_code-scrollers.adb`.
- **Suppression dans le B-arbre.** Elle se fait sans rééquilibrage : des feuilles peu remplies, voire vides, peuvent subsister. L'arbre des extensions n'est pas couvert.
- **`SYNC_DELETE`** (non appelé aujourd'hui) a ses propres défauts :
  - il supprime le lien remontant du dossier *parent* (`IOWNER => FOLD.ID`) au lieu de celui du dossier supprimé ;
  - il ne met pas à jour la valence ;
  - la variante par fichier contient une boucle sans sortie.

  À reprendre avec la Corbeille.
- **Valence des volumes existants.** Le `FA` actuel garde l'écart d'origine : sa racine dit 1 alors qu'elle a 2 éléments, parce que `Desktop` a été créé avant cette correction. Les volumes formatés désormais sont justes. Le Finder continue de compter les éléments plutôt que de se fier à la valence.
- **Nom d'un volume.** Inside Macintosh le limite à 27 caractères ; `RENAME` accepte 31 caractères pour tout élément.
