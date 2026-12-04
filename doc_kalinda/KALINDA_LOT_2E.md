# KALINDA — Lot 2e : tirage des icônes, édition des noms, mise à jour globale, activation

Base : lot 2d appliqué. Patch : `KALINDA_LOT_2E.patch`, 9 fichiers (+257 / −109 lignes).

Les numéros de ligne se rapportent à l'état après le lot 2d. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Fins de ligne :
- `finder_code*.adb`, `kalinda-draw-impl-std_procs.adb` : CRLF ;
- `kalinda-text_edit-impl.adb` : CRLF, sauf la ligne de `WAIT_MOUSE_UP` ; ce fichier est en ISO-8859-1 ;
- `kalinda-windows-impl.adb` : LF, en ISO-8859-1.

Le patch conserve ces fins de ligne.

## Objet

Tu avais signalé deux `CONSTRAINT_ERROR` : au déplacement d'une icône, et dans certains cas d'édition de nom. Les deux sont corrigés. En remontant leurs causes, j'ai aussi traité les trois points prévus pour ce lot :
- le dessin de la sélection des noms (S8) ;
- la région de mise à jour en coordonnées globales ;
- les barres des fenêtres passées à l'arrière.

| Domaine | Avant | Après |
|---|---|---|
| Tirer une icône | `CONSTRAINT_ERROR` dès le premier mouvement (`lists.adb:1467`) | l'icône se déplace dans sa fenêtre ou sur le bureau ; son lieu est enregistré et retrouvé à la relance |
| Poser une icône sur le bureau | `PORT_OF(NO_WINDOW)` : `CONSTRAINT_ERROR` | le bureau est traité dans le port du gestionnaire de fenêtres |
| Taper dans un nom | `CONSTRAINT_ERROR` (`text_edit-impl:1408`, `std_procs:50`) selon les cas | saisie, effacement, clic dans le nom, flèches, nom long refusé : sans erreur |
| Sélection d'un nom | cadre noir en U autour du nom, barre noire résiduelle sous un nom refusé | le rectangle inversé est exactement celui du nom |
| Fenêtre passée à l'arrière | ses barres restaient tracées | barres cachées, comme dans Inside Macintosh |
| Région de mise à jour d'une fenêtre | en coordonnées locales, compensée dans le Finder | en coordonnées globales (`updateRgn`) |

![Sélection avant et après](KALINDA_LOT_2E_selection.png)

*En haut, lot 2d : nom sélectionné après Retour, puis nom long refusé. En bas, lot 2e.*

![Fenêtre arrière et icône déplacée](KALINDA_LOT_2E_fenetres.png)

*À gauche : la fenêtre du volume, passée derrière, n'a plus de barres. À droite : un dossier tiré au milieu de sa fenêtre.*

## Diagnostic

### Le tirage des icônes

1. **`TRACK_LIST_OVER_ELT`**, appelée par `DRAG_GRAY_RGN` à chaque mouvement, est une traduction Pascal encore en commentaires. Seules deux lignes étaient actives, dont `SET_PORT( DROP_LIST.all.all.E.DRAW_PORT )`. Or `DROP_LIST` est nul tant qu'aucune cible de dépôt n'existe : c'est l'exception que tu as vue.
2. **`DRAG` ne rendait jamais `DRAGOK` vrai**, si bien qu'aucun déplacement n'aurait été pris en compte.
3. **Le point de départ était converti deux fois.** `DRAG` faisait `GLOBAL_TO_LOCAL(START)` sur un point déjà local, alors que la région tirée est en global.
4. **`INVAL_RGN` de la sélection avant le tirage** : il redessinait inutilement les éléments.
5. **La région de tirage fuyait.** L'appelant l'allouait, `DRAG` en allouait une seconde, et aucune n'était libérée si le tirage était abandonné.
6. **Au dépôt sur le bureau**, `FIND_WINDOW` rend `NO_WINDOW`, et `PORT_OF(NO_WINDOW)` levait `CONSTRAINT_ERROR`. C'était la seconde exception, masquée par la première.
7. **`MOVES.DEPLACE_ELEMENTS`** était un corps vide.

### L'édition des noms

8. **Le `TE_REC` se déplaçait pendant la frappe.** `TE_KEY` agrandit le texte par `SET_HANDLE_SIZE`, ce qui peut déplacer le bloc du `TE_REC`. Les `renames` sur `TEH.all.all.E` lisaient alors l'ancien emplacement : un `SEL_END` à 36 pour un nom de 3 caractères. Le même défaut existait dans `TE_CUT`, `TE_PASTE`, `TE_DELETE` et `TE_INSERT`.
9. **`TE_LENGTH` n'était jamais tenu** après une modification.
10. **Tranches décalées d'un caractère.**
    - `TE_CUT` et `TE_DELETE` recopiaient la suite depuis `SEL_END` au lieu de `SEL_END+1`.
    - `TE_PASTE` calculait un écart de longueur `NATURAL`, qui devenait négatif quand le collage était plus court que la sélection.
    - `TE_PASTE` écrivait aussi le collage avant de décaler la suite, si bien qu'il l'écrasait.
11. **Codes des flèches.** Les flèches étaient attendues en DC1 à DC4, alors que le clavier Macintosh et le pilote X11 donnent 28 à 31. Elles étaient donc insérées comme des caractères, et `STD_TEXT` sortait de la table pour un glyphe absent : c'était `std_procs:50`.
12. **Ligne touchée par un clic.** `INSERTPOS_TOUCHEE` calculait la ligne 0 pour un clic sur le bord haut.
13. **Recherche du début de mot.** La boucle de `TE_CLICK` appelait la coupure de mot à la position −1 avant de tester la borne.
14. **Variable non initialisée.** `EXTINCTION_VOLONTAIRE` ne l'était pas.
15. **Sélection de tout le nom.** `SELECT_ALL` et la sélection initiale partaient de 1 au lieu de 0.
16. **Rectangles du Finder.**
    - La vue et la destination avaient la largeur du nom : la saisie passait à la ligne.
    - `TERMINE_SUIVI_NAME_EDIT` recentrait la destination élargie, et le nom dérivait vers la droite (H = 2587).
    - La largeur du nom était mesurée sur la taille du bloc au lieu de la longueur logique.

### La sélection en U (S8)

17. **Les noms étaient mesurés dans la police du port.** `NAME_RECT`, `BOX` et `BOUNDARY` mesurent avec `GET_FONT_INFO` et `STRING_WIDTH`, dans la police courante du port, alors que `DO_DRAW` trace les noms en Geneva 9. Or `CREE_NOUVEAU_DOSSIER` appelle `DO_SELECT` avant `DO_DRAW`, quand le port est encore en Chicago 12. L'inversion prenait donc le rectangle de « Sans titre » en Chicago 12 (70 × 16), et le tracé celui en Geneva 9 (54 × 12) : il restait un U noir. Le nom long refusé laissait la base du U.

### Les barres des fenêtres arrière

18. **Aucun événement d'activation n'était émis.** `INDIQUE_ACTIVATE` et `INDIQUE_DEACTIVE` mentionnaient la fenêtre, pas la tâche (la ligne était en commentaire). Or le gestionnaire d'événements n'émet un `ACTIVATE_EVENT` que pour la tâche interactive. `ACTIVER` et `DESACTIVER` du Finder n'étaient donc jamais appelés : une trace l'a confirmé.

### La région de mise à jour

19. **Elle était tenue en coordonnées locales.** Chaque changement d'origine (`SET_ORIGIN` au défilement ou à l'ouverture d'une fenêtre défilée) la décalait, d'où la compensation posée au lot 2c dans `CREE_FENETRE`. Inside Macintosh la tient en global : c'est ce qui est fait.

---

## 2e.1 TextEdit (`kalinda-text_edit-impl.adb`)

**`INSERTPOS_TOUCHEE`** : ligne touchée.

`src/impl_sys/kalinda-text_edit-impl.adb`, lignes 544–545 après le lot 2d. **Ancre :** `INSERTPOS_TOUCHEE … I_TOUCH_LINE`

Bloc à remplacer :
```ada
    I_TOUCH_LINE    : POSITIVE          := POSITIVE( DV + TER.LINE_HEIGHT - 1 )
                                           / POSITIVE( TER.LINE_HEIGHT );  --| INDICE DE LA LIGNE TOUCHEE PAR LE POINTE
```
Bloc à insérer :
```ada
    I_TOUCH_LINE    : POSITIVE          := POSITIVE( DV / TER.LINE_HEIGHT + 1 );  --| INDICE DE LA LIGNE TOUCHEE PAR LE POINTE (UN POINT SUR LE
                                                             --| BORD HAUT DONNAIT LA LIGNE 0 : CONSTRAINT_ERROR)
```

**`TE_CLICK`** : initialisation, et recherche du début de mot bornée avant l'appel de la coupure (deux boucles).

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 989 après le lot 2d. **Ancre :** `TE_CLICK … EXTINCTION_VOLONTAIRE, APRES_DEPART : BOOLEAN;`

Bloc à remplacer :
```ada
    EXTINCTION_VOLONTAIRE, APRES_DEPART : BOOLEAN;
```
Bloc à insérer :
```ada
    EXTINCTION_VOLONTAIRE     : BOOLEAN := FALSE;            --| (NON INITIALISE)
    APRES_DEPART              : BOOLEAN;
```

`src/impl_sys/kalinda-text_edit-impl.adb`, lignes 1035–1036 après le lot 2d. **Ancre :** `TE_CLICK … while  (not CALL_WORD_BREAK( TER.H_TEXT, TER.SEL_START-1 ) )`

Bloc à remplacer :
```ada
            while  (not CALL_WORD_BREAK( TER.H_TEXT, TER.SEL_START-1 ) )
                    and (TER.SEL_START > 0) loop
```
Bloc à insérer :
```ada
            while  TER.SEL_START > 0                         --| LA BORNE D'ABORD : LE MOT AVANT LA POSITION 0
                    and then not CALL_WORD_BREAK( TER.H_TEXT, TER.SEL_START-1 ) loop  --| ETAIT DEMANDE (POSITION -1)
```

`src/impl_sys/kalinda-text_edit-impl.adb`, lignes 1073–1074 après le lot 2d. **Ancre :** `TE_CLICK … while not(CALL_WORD_BREAK ( TER.H_TEXT, TER.SEL_START-1 ))`

Bloc à remplacer :
```ada
              while not(CALL_WORD_BREAK ( TER.H_TEXT, TER.SEL_START-1 ))
                  and (TER.SEL_START > 0) loop
```
Bloc à insérer :
```ada
              while  TER.SEL_START > 0
                    and then not CALL_WORD_BREAK( TER.H_TEXT, TER.SEL_START-1 ) loop
```

**`TE_KEY`** : codes des flèches, état de la poignée.

`src/impl_sys/kalinda-text_edit-impl.adb`, lignes 1323–1326 après le lot 2d. **Ancre :** `TE_KEY … FLECHEGAUCHE : CHAR renames ASCII.DC1;`

Bloc à remplacer :
```ada
    FLECHEGAUCHE              : CHAR              renames ASCII.DC1;
    FLECHEDROITE              : CHAR              renames ASCII.DC2;
    FLECHEHAUT                : CHAR              renames ASCII.DC3;
    FLECHEBAS                 : CHAR              renames ASCII.DC4;
```
Bloc à insérer :
```ada
    FLECHEGAUCHE    : CHAR              renames ASCII.FS;    --| CODES DES FLECHES DU CLAVIER MACINTOSH : 28 A 31, COMME LES
    FLECHEDROITE    : CHAR              renames ASCII.GS;    --| DONNE LE PILOTE X11 (C'ETAIT DC1 A DC4 : LES FLECHES ETAIENT
    FLECHEHAUT                : CHAR              renames ASCII.RS;  --| INSEREES COMME DES CARACTERES)
    FLECHEBAS                 : CHAR              renames ASCII.US;
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1331 après le lot 2d. **Ancre :** `TE_KEY … EXTINCTION_VOLONTAIRE : BOOLEAN;`

Bloc à remplacer :
```ada
    EXTINCTION_VOLONTAIRE     : BOOLEAN;
```
Bloc à insérer :
```ada
    EXTINCTION_VOLONTAIRE     : BOOLEAN := FALSE;            --| (NON INITIALISE : LE TRAIT POUVAIT ETRE INVERSE A TORT)
    ETAT_TE                   : MEMORY.HDL_ATTRS;            --| ETAT DE LA POIGNEE DU TE_REC A L'ENTREE
```

**`COMMANDE_FLECHE`** est réécrite sur des copies locales de la sélection.
- Sans Majuscule, une sélection se réduit à son bord ; sinon le trait d'insertion avance ou recule d'un caractère.
- Avec Majuscule, la fin de la sélection se déplace.
- Les flèches verticales ne font rien : un nom tient sur une ligne.

`src/impl_sys/kalinda-text_edit-impl.adb`, lignes 1335–1356 après le lot 2d. **Ancre :** `procedure COMMANDE_FLECHE ( VERTIC, DIMINUE : BOOLEAN ) is`

Bloc à remplacer :
```ada
  procedure COMMANDE_FLECHE ( VERTIC, DIMINUE : BOOLEAN ) is
  begin
    if not GLOBALES.CUR_MODIFIERS( MAJUSCULE ) then
      SS := SE;
    end if;

    if  not VERTIC  then
      if  DIMINUE  then
        if  SE > SS  then                                    --| LA FIN DE SELECTION EST A DROITE
          SE := SE - 1;                                      --| LA DEPLACER A GAUCHE
        else                                                 --| LA FIN DE SELECTION A RETROUVE LE DEBUT
          if  SS > 0  then                                   --| SI LE DEBUT DE SELECTION EST APRES LE DEBUT DE TEXTE
            SS := SS - 1;                                    --| DEPLACER LE DEBUT DE SELECTION A GAUCHE
          end if;
        end if;

      else                                                   --| FLECHE GAUCHE, DECALER L'INSERTION ET LIMITER
        if  SS < TER.H_TEXT.all.all.E  then  SS := SS + 1;  end if;  --| FLECHE DROITE, DECALER L'INSERTION ET LIMITER
      end if;
    end if;
    TE_SET_SELECT( SS, SE, TEH );                            --| DESELECTIONNE UNE EVENTUELLE SELECTION ET MET LE POINT D'INSERTION
  end COMMANDE_FLECHE;
```
Bloc à insérer :
```ada
  procedure COMMANDE_FLECHE ( VERTIC, DIMINUE : BOOLEAN ) is  --| FLECHES GAUCHE ET DROITE : SANS MAJUSCULE, REDUIRE UNE
    NS                        : INSERT_POS        := SS;     --| SELECTION A SON BORD OU DEPLACER LE POINT D'INSERTION ;
    NE                        : INSERT_POS        := SE;     --| AVEC MAJUSCULE, DEPLACER LA FIN DE SELECTION. LA NOUVELLE
    LONGUEUR                  : INSERT_POS        := TER.H_TEXT.all.all.E;  --| SELECTION EST CALCULEE A PART : TE_SET_SELECT DOIT EFFACER
  begin                                                      --| L'ANCIENNE (LA DROITE POUVAIT METTRE SS APRES SE)
    if VERTIC then
      return;                                                --| UNE SEULE LIGNE DANS LES USAGES ACTUELS
    end if;
    if not GLOBALES.CUR_MODIFIERS( MAJUSCULE ) then
      if NS /= NE then
        if DIMINUE then NE := NS; else NS := NE; end if;
      elsif DIMINUE then
        if NS > 0 then NS := NS - 1; NE := NS; end if;
      else
        if NE < LONGUEUR then NE := NE + 1; NS := NE; end if;
      end if;
    else
      if DIMINUE then
        if NE > NS then NE := NE - 1; elsif NS > 0 then NS := NS - 1; end if;
      else
        if NE < LONGUEUR then NE := NE + 1; end if;
      end if;
    end if;
    TE_SET_SELECT( NS, NE, TEH );
  end COMMANDE_FLECHE;
```

**Verrou du `TE_REC`.** Il est pris pendant la modification du texte, puis l'état antérieur de la poignée est rendu (`H_GET_STATE` / `H_SET_STATE`, comme `HGetState` / `HSetState`). `TE_LENGTH` suit la nouvelle longueur.

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1361 après le lot 2d. **Ancre :** `TE_KEY … end if; (avant la modification du texte)`

Bloc à remplacer :
```ada
  end if;
```
Bloc à insérer :
```ada
  end if;
  ETAT_TE := MEMORY.H_GET_STATE( TE_RECS.TO_HDL( TEH ) );    --| VERROUILLER LE TE_REC LE TEMPS DE LA FRAPPE : RETAILLER LE
  MEMORY.HLOCK( TE_RECS.TO_HDL( TEH ) );                     --| TEXTE LE DEPLACAIT, ET SS, SE, TER VISAIENT L'ANCIEN EMPLACEMENT
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1412 après le lot 2d. **Ancre :** `TE_KEY … TER.H_TEXT.all.all.E := NEW_L;`

Bloc à remplacer :
```ada
          TER.H_TEXT.all.all.E := NEW_L;                     --| NOUVELLE TAILLE LOGIQUE DU TEXTE
```
Bloc à insérer :
```ada
          TER.H_TEXT.all.all.E := NEW_L;                     --| NOUVELLE TAILLE LOGIQUE DU TEXTE
          TER.TE_LENGTH        := NEW_L;                     --| teLength SUIT LE TEXTE (IL GARDAIT LA LONGUEUR INITIALE)
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1436 après le lot 2d. **Ancre :** `TE_KEY … HUNLOCK ( TE_RECS.TO_HDL( TEH ) );`

Bloc à remplacer :
```ada
  HUNLOCK ( TE_RECS.TO_HDL( TEH ) );                         --| DEVERROUILLER LE TE_REC POUR LE RECALCUL
```
Bloc à insérer :
```ada
  MEMORY.H_SET_STATE( TE_RECS.TO_HDL( TEH ), ETAT_TE );      --| RENDRE A LA POIGNEE SON ETAT D'ENTREE
```

**`TE_CUT`** : verrou, tranche, longueur.

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1450 après le lot 2d. **Ancre :** `TE_CUT … begin`

Bloc à remplacer :
```ada
  begin
```
Bloc à insérer :
```ada
  ETAT_TE           : MEMORY.HDL_ATTRS  := MEMORY.H_GET_STATE( TE_RECS.TO_HDL( TEH ) );  --| VERROUILLER LE TE_REC LE TEMPS DE L'OPERATION : RETAILLER LE
  begin
    MEMORY.HLOCK( TE_RECS.TO_HDL( TEH ) );                   --| TEXTE POUVAIT LE DEPLACER, ET LES RENAMES TER VISAIENT ALORS
                                                             --| L'ANCIEN EMPLACEMENT (SELECTION LUE A 36 POUR 0 : CONSTRAINT_ERROR)
```

`src/impl_sys/kalinda-text_edit-impl.adb`, lignes 1465–1466 après le lot 2d. **Ancre :** `TE_CUT … TT( TER.SEL_START+1 .. LT-LONG_COUPEE ) := TT( TER.SEL_END .. LT );`

Bloc à remplacer :
```ada
        TT( TER.SEL_START+1 .. LT-LONG_COUPEE ) := TT( TER.SEL_END .. LT );  --| ENLEVER LA COUPURE DU TEXTE
        LT :=  LT - LONG_COUPEE;                             --| NOUVELLE TAILLE DU TEXTE
```
Bloc à insérer :
```ada
        TT( TER.SEL_START+1 .. LT-LONG_COUPEE ) := TT( TER.SEL_END+1 .. LT );  --| ENLEVER LA COUPURE DU TEXTE (LA SOURCE COMMENCAIT UN
        LT :=  LT - LONG_COUPEE;                             --| CARACTERE TROP TOT : LONGUEURS DIFFERENTES)
        TER.TE_LENGTH := LT;
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1481 après le lot 2d. **Ancre :** `end TE_CUT;`

Bloc à remplacer :
```ada
  end     TE_CUT;
```
Bloc à insérer :
```ada
    MEMORY.H_SET_STATE( TE_RECS.TO_HDL( TEH ), ETAT_TE );
  end     TE_CUT;
```

**`TE_PASTE`** : écart signé, suite décalée avant d'écrire le collage, verrou.

`src/impl_sys/kalinda-text_edit-impl.adb`, lignes 1516–1518 après le lot 2d. **Ancre :** `TE_PASTE … DELTAL : NATURAL := LSCRAP - LREMPLACEE;`

Bloc à remplacer :
```ada
    DELTAL                    : NATURAL           := LSCRAP - LREMPLACEE;  --| DIFFERENCE DE TAILLE POUR LE TEXTE APRES OPERATION
    LT_ACTUELLE               : NATURAL           := TER.H_TEXT.all.all.E;  --| TAILLE ACTUELLE DU TEXTE
    LT_FUTURE                 : NATURAL           := LT_ACTUELLE + DELTAL;  --| TAILLE FUTURE DU TEXTE
```
Bloc à insérer :
```ada
    DELTAL                    : INTEGER := LSCRAP - LREMPLACEE;  --| DIFFERENCE DE TAILLE, NEGATIVE SI LE PRESSE-PAPIER EST PLUS COURT
    LT_ACTUELLE               : NATURAL := TER.H_TEXT.all.all.E;
    LT_FUTURE                 : NATURAL := LT_ACTUELLE + DELTAL;
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1520 après le lot 2d. **Ancre :** `TE_PASTE … begin`

Bloc à remplacer :
```ada
  begin
```
Bloc à insérer :
```ada
  ETAT_TE           : MEMORY.HDL_ATTRS  := MEMORY.H_GET_STATE( TE_RECS.TO_HDL( TEH ) );  --| VERROUILLER LE TE_REC LE TEMPS DE L'OPERATION : RETAILLER LE
  begin
    MEMORY.HLOCK( TE_RECS.TO_HDL( TEH ) );                   --| TEXTE POUVAIT LE DEPLACER, ET LES RENAMES TER VISAIENT ALORS
                                                             --| L'ANCIEN EMPLACEMENT (SELECTION LUE A 36 POUR 0 : CONSTRAINT_ERROR)
```

`src/impl_sys/kalinda-text_edit-impl.adb`, lignes 1531–1537 après le lot 2d. **Ancre :** `TE_PASTE … -- TT( TER.SEL_START+1 .. TER.SEL_START+LT_FUTURE )`

Bloc à remplacer :
```ada
--    TT( TER.SEL_START+1 .. TER.SEL_START+LT_FUTURE )                                                                  --| FAIRE LE COLLAGE
--        := TS( 1 .. LSCRAP ) & TT( TER.SEL_END+1 .. LT_ACTUELLE );
      TT( TER.SEL_START+1 .. TER.SEL_START+LSCRAP )          --| FAIRE LE COLLAGE
          := TS( 1 .. LSCRAP );
      TT( TER.SEL_START+LSCRAP+1 .. TER.SEL_START+LT_FUTURE )  --| FAIRE LE COLLAGE
          := TT( TER.SEL_END+1 .. LT_ACTUELLE );
      LTXT := LTXT + DELTAL;                                 --| CHANGER LA LONGUEUR DU TEXTE
```
Bloc à insérer :
```ada
      TT( TER.SEL_START+LSCRAP+1 .. LT_FUTURE )              --| LA SUITE DU TEXTE D'ABORD, A SA NOUVELLE PLACE (ELLE ETAIT
          := TT( TER.SEL_END+1 .. LT_ACTUELLE );             --| ECRASEE PAR LE COLLAGE, ET SA PLAGE ETAIT FAUSSE)
      TT( TER.SEL_START+1 .. TER.SEL_START+LSCRAP )          --| PUIS LE COLLAGE
          := TS( 1 .. LSCRAP );
      LTXT          := LT_FUTURE;
      TER.TE_LENGTH := LT_FUTURE;
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1557 après le lot 2d. **Ancre :** `end TE_PASTE;`

Bloc à remplacer :
```ada
  end     TE_PASTE;
```
Bloc à insérer :
```ada
    MEMORY.H_SET_STATE( TE_RECS.TO_HDL( TEH ), ETAT_TE );
  end     TE_PASTE;
```

**`TE_DELETE`** : longueur détruite éventuellement nulle, verrou, tranche, longueur.

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1566 après le lot 2d. **Ancre :** `TE_DELETE … LDETRUITE : POSITIVE`

Bloc à remplacer :
```ada
  LDETRUITE                   : POSITIVE          := TER.SEL_END - TER.SEL_START;  --| LONGUEUR DETRUITE PAR L'OPERATION
```
Bloc à insérer :
```ada
  LDETRUITE                   : NATURAL := TER.SEL_END - TER.SEL_START;  --| LONGUEUR DETRUITE (POSITIVE : SELECTION VIDE IMPOSSIBLE)
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1571 après le lot 2d. **Ancre :** `TE_DELETE … begin`

Bloc à remplacer :
```ada
begin
```
Bloc à insérer :
```ada
  ETAT_TE           : MEMORY.HDL_ATTRS  := MEMORY.H_GET_STATE( TE_RECS.TO_HDL( TEH ) );  --| VERROUILLER LE TE_REC LE TEMPS DE L'OPERATION : RETAILLER LE
begin
    MEMORY.HLOCK( TE_RECS.TO_HDL( TEH ) );                   --| TEXTE POUVAIT LE DEPLACER, ET LES RENAMES TER VISAIENT ALORS
                                                             --| L'ANCIEN EMPLACEMENT (SELECTION LUE A 36 POUR 0 : CONSTRAINT_ERROR)
```

`src/impl_sys/kalinda-text_edit-impl.adb`, lignes 1580–1582 après le lot 2d. **Ancre :** `TE_DELETE … TT( TER.SEL_START+1 .. LT_FINALE ) := TT( TER.SEL_END .. LT_INITIALE );`

Bloc à remplacer :
```ada
      TT( TER.SEL_START+1 .. LT_FINALE ) := TT( TER.SEL_END .. LT_INITIALE );  --| RECOPIER EN ECRASANT LA PARTIE DETRUITE
      TER.SEL_END := TER.SEL_START;                          --| TRAIT D'INSERTION AU DEBUT DE SELECTION SUPPRIMEE
      LTXT := LT_FINALE;                                     --| METTRE A JOUR LA LONGUEUR
```
Bloc à insérer :
```ada
      TT( TER.SEL_START+1 .. LT_FINALE ) := TT( TER.SEL_END+1 .. LT_INITIALE );  --| RECOPIER EN ECRASANT LA PARTIE DETRUITE
      TER.SEL_END := TER.SEL_START;                          --| TRAIT D'INSERTION AU DEBUT DE L'ENDROIT DETRUIT
      LTXT := LT_FINALE;                                     --| METTRE A JOUR LA LONGUEUR
      TER.TE_LENGTH := LT_FINALE;
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1601 après le lot 2d. **Ancre :** `end TE_DELETE;`

Bloc à remplacer :
```ada
end       TE_DELETE;
```
Bloc à insérer :
```ada
    MEMORY.H_SET_STATE( TE_RECS.TO_HDL( TEH ), ETAT_TE );
end       TE_DELETE;
```

**`TE_INSERT`** : verrou, longueur.

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1615 après le lot 2d. **Ancre :** `TE_INSERT … begin`

Bloc à remplacer :
```ada
  begin
```
Bloc à insérer :
```ada
  ETAT_TE           : MEMORY.HDL_ATTRS  := MEMORY.H_GET_STATE( TE_RECS.TO_HDL( TEH ) );  --| VERROUILLER LE TE_REC LE TEMPS DE L'OPERATION : RETAILLER LE
  begin
    MEMORY.HLOCK( TE_RECS.TO_HDL( TEH ) );                   --| TEXTE POUVAIT LE DEPLACER, ET LES RENAMES TER VISAIENT ALORS
                                                             --| L'ANCIEN EMPLACEMENT (SELECTION LUE A 36 POUR 0 : CONSTRAINT_ERROR)
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1629 après le lot 2d. **Ancre :** `TE_INSERT … LTXT := LT_FINALE;`

Bloc à remplacer :
```ada
      LTXT := LT_FINALE;                                     --| METTRE A JOUR LA LONGUEUR
```
Bloc à insérer :
```ada
      LTXT := LT_FINALE;                                     --| METTRE A JOUR LA LONGUEUR
      TER.TE_LENGTH := LT_FINALE;
```

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 1646 après le lot 2d. **Ancre :** `end TE_INSERT;`

Bloc à remplacer :
```ada
  end     TE_INSERT;
```
Bloc à insérer :
```ada
    MEMORY.H_SET_STATE( TE_RECS.TO_HDL( TEH ), ETAT_TE );
  end     TE_INSERT;
```


## 2e.2 Glyphe absent (`kalinda-draw-impl-std_procs.adb`)

**`STD_TEXT`.**
- La table des décalages n'est lue que pour un caractère de la police (`FIRST_CHAR .. LAST_CHAR`). Un glyphe absent prend celui de `LAST_CHAR`, le symbole manquant.
- La largeur de l'image va jusqu'au caractère suivant qui en a une, ou jusqu'au bout de l'image pour le dernier.
- La recherche sortait de la table.

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, lignes 35–53 après le lot 2d. **Ancre :** `STD_TEXT … C : CHAR := THE_CHARS(IC);`

Bloc à remplacer :
```ada
      C             : CHAR              := THE_CHARS(IC);
      OFS           : SHORT             := SHORT( FR.OW_TABLE(C).OFFSET );
      STEP          : SHORT             := SHORT( FR.OW_TABLE(C).WIDTH );
      PS            : PEN_STATE         renames PORT.PN_STATE;
      CHAR_WID      : SHORT;
    begin
      if (OFS = -1) and (STEP = -1) then                     --| SYMBOLE MANQUANT
        C := FR.LAST_CHAR;
        OFS := SHORT( FR.OW_TABLE(C).OFFSET );
        STEP := SHORT( FR.OW_TABLE(C).WIDTH );
      end if;

      declare
        CS          :CHAR     := CHAR'SUCC(C);
      begin
        while FR.LOC_TABLE( CS ) = -1 loop                   --| PASSER LES CARACTERES SANS IMAGE
          CS := CHAR'SUCC( CS );
        end loop;
        CHAR_WID := SHORT( FR.LOC_TABLE( CS ) - FR.LOC_TABLE( C ) );  --| LARGEUR DU GRAPHISME DE CARACTERE C
```
Bloc à insérer :
```ada
      C             : CHAR              := THE_CHARS(IC);
      OFS           : SHORT             := -1;
      STEP          : SHORT             := -1;
      PS            : PEN_STATE         renames PORT.PN_STATE;
      CHAR_WID      : SHORT;
    begin
      if C >= FR.FIRST_CHAR and C <= FR.LAST_CHAR then       --| CARACTERE COUVERT PAR LA POLICE (UN CARACTERE HORS
        OFS  := SHORT( FR.OW_TABLE(C).OFFSET );              --| DES TABLES, COMME UNE FLECHE CHR(28), LEVAIT
        STEP := SHORT( FR.OW_TABLE(C).WIDTH );               --| CONSTRAINT_ERROR)
      end if;
      if (OFS = -1) and (STEP = -1) then                     --| SYMBOLE MANQUANT : LE DERNIER DE LA POLICE
        C := FR.LAST_CHAR;
        OFS := SHORT( FR.OW_TABLE(C).OFFSET );
        STEP := SHORT( FR.OW_TABLE(C).WIDTH );
      end if;

      declare                                                --| LARGEUR DU GRAPHISME : JUSQU'AU SUIVANT QUI A UNE IMAGE,
        CS          :CHAR     := C;                          --| OU JUSQU'AU BOUT DE L'IMAGE POUR LE DERNIER (LA RECHERCHE
      begin                                                  --| SORTAIT DE LA TABLE POUR LE SYMBOLE MANQUANT)
        loop
          if CS = FR.LAST_CHAR then
            CHAR_WID := SHORT( FR.BIT_IMAGE'LAST(2) ) - FR.LOC_TABLE( C );
            exit;
          end if;
          CS := CHAR'SUCC( CS );
          if FR.LOC_TABLE( CS ) /= -1 then
            CHAR_WID := SHORT( FR.LOC_TABLE( CS ) - FR.LOC_TABLE( C ) );
            exit;
          end if;
        end loop;
```


## 2e.3 Édition des noms dans le Finder (`finder_code-edit_cmds.adb`)

La **vue** est le nom, élargie d'un pixel pour le trait d'insertion. La **destination** part du même coin et fait 1 024 pixels de large, pour que le nom ne passe jamais à la ligne.

`src/finder/finder_code-edit_cmds.adb`, ligne 17 après le lot 2d. **Ancre :** `LONG_TEXTE : SHORT;`

Bloc à remplacer :
```ada
  LONG_TEXTE        : SHORT;
```
Bloc à insérer :
```ada
  LONG_TEXTE        : SHORT;
  LARGEUR_EDITION   : constant SHORT    := 1024;             --| LARGEUR DU RECTANGLE DESTINATION D'UN NOM EN EDITION
```

`src/finder/finder_code-edit_cmds.adb`, ligne 42 après le lot 2d. **Ancre :** `POSITIONNE_LE_MENU_EDITION … ( TER.SEL_START = POSITIVE'FIRST )`

Bloc à remplacer :
```ada
                    := ( TER.SEL_START = POSITIVE'FIRST )    --| SI LE SEL_START EST AU DEBUT
```
Bloc à insérer :
```ada
                    := ( TER.SEL_START = 0 )                 --| SI LE SEL_START EST AU DEBUT (POSITION 0, NON 1)
```

`src/finder/finder_code-edit_cmds.adb`, lignes 85–87 après le lot 2d. **Ancre :** `ACTIVER_EDITION_NOM_ELEMENT … RNOM.BOT_RIGHT.H := RNOM.BOT_RIGHT.H + 1;`

Bloc à remplacer :
```ada
  RNOM.BOT_RIGHT.H := RNOM.BOT_RIGHT.H + 1;                  --| UN PIXEL DE PLUS POUR LE TIRET D'INSERTION
  RCADRE           := RNOM;
  ACTIVE_TE_HDL    := TE_NEW ( RNOM, RCADRE );               --| CREER UN EDITEUR POUR LA CHAINE DU NOM D'ELEMENT
```
Bloc à insérer :
```ada
  RNOM.BOT_RIGHT.H := RNOM.BOT_RIGHT.H + 1;                  --| UN PIXEL DE PLUS POUR LE TIRET D'INSERTION
  RCADRE           := RNOM;                                  --| VUE : LE NOM ; DESTINATION : LA MEME, ELARGIE A DROITE POUR
  RNOM.BOT_RIGHT.H := RNOM.TOP_LEFT.H + LARGEUR_EDITION;     --| QUE LE NOM NE SE COUPE JAMAIS EN LIGNES (LA LARGEUR DU NOM
  ACTIVE_TE_HDL    := TE_NEW ( RNOM, RCADRE );               --| COUPAIT LE TEXTE SAISI, QUI PASSAIT HORS DE LA VUE)
```

**`TERMINE_SUIVI_NAME_EDIT`** recentre la vue, et non la destination. La largeur est mesurée sur la longueur logique.

`src/finder/finder_code-edit_cmds.adb`, ligne 127 après le lot 2d. **Ancre :** `TERMINE_SUIVI_NAME_EDIT … RNOM : RECT := ACTIVE_TE_HDL.all.all.E.DEST_RECT;`

Bloc à remplacer :
```ada
  RNOM    : RECT    := ACTIVE_TE_HDL.all.all.E.DEST_RECT;
```
Bloc à insérer :
```ada
  RNOM    : RECT    := ACTIVE_TE_HDL.all.all.E.VIEW_RECT;    --| LE NOM VISIBLE : C'EST LUI QU'ON RECENTRE (LA DESTINATION,
                                                             --| ELARGIE, FERAIT DERIVER LE NOM VERS LA DROITE)
```

`src/finder/finder_code-edit_cmds.adb`, ligne 129 après le lot 2d. **Ancre :** `TERMINE_SUIVI_NAME_EDIT … NEW_LONG_TEXTE := STRING_WIDTH`

Bloc à remplacer :
```ada
  NEW_LONG_TEXTE := STRING_WIDTH ( STRING( TE_GET_TEXT ( ACTIVE_TE_HDL ).all.all.T ) );  --| EN FIN D'EDITION MESURER LA LARGEUR DU TEXTE FINAL
```
Bloc à insérer :
```ada
  declare
    TXT   : STRS.OBJET        renames TE_GET_TEXT ( ACTIVE_TE_HDL ).all.all;  --| LA LONGUEUR LOGIQUE DU TEXTE (LA TAILLE DU BLOC COMPTAIT
  begin                                                      --| LES CARACTERES AU DELA, D'OU UNE LARGEUR FAUSSE)
    NEW_LONG_TEXTE := STRING_WIDTH ( STRING( TXT.T( 1 .. TXT.E ) ) );
  end;
```

`src/finder/finder_code-edit_cmds.adb`, lignes 150–152 après le lot 2d. **Ancre :** `TERMINE_SUIVI_NAME_EDIT … RNOM.BOT_RIGHT.H := RNOM.BOT_RIGHT.H + 1;`

Bloc à remplacer :
```ada
      RNOM.BOT_RIGHT.H := RNOM.BOT_RIGHT.H + 1;              --| UN PEU D'ESPACE POUR LE TIRET D'INSERTION
      ACTIVE_TE_HDL.all.all.E.DEST_RECT := RNOM;
      ACTIVE_TE_HDL.all.all.E.VIEW_RECT := RCADRE;           --| CHANGER LES RECTANGLES DESTINATION ET VUE
```
Bloc à insérer :
```ada
      RNOM.BOT_RIGHT.H := RNOM.BOT_RIGHT.H + 1;              --| UN PEU D'ESPACE POUR LE TIRET D'INSERTION
      RCADRE := RNOM;                                        --| VUE : LE NOM RECENTRE
      RNOM.BOT_RIGHT.H := RNOM.TOP_LEFT.H + LARGEUR_EDITION;  --| DESTINATION : ELARGIE, SANS COUPURE EN LIGNES
      ACTIVE_TE_HDL.all.all.E.DEST_RECT := RNOM;
      ACTIVE_TE_HDL.all.all.E.VIEW_RECT := RCADRE;           --| CHANGER LES RECTANGLES DESTINATION ET VUE
```

`src/finder/finder_code-edit_cmds.adb`, ligne 332 après le lot 2d. **Ancre :** `TRAITE_CMD_TOUT_SELECTIONNER … TE_SET_SELECT( 1, TAILLE_TEXTE, ACTIVE_TE_HDL );`

Bloc à remplacer :
```ada
      TE_SET_SELECT( 1, TAILLE_TEXTE, ACTIVE_TE_HDL );       --| SELECTIONNER TOUT LE TEXTE
```
Bloc à insérer :
```ada
      TE_SET_SELECT( 0, TAILLE_TEXTE, ACTIVE_TE_HDL );       --| SELECTIONNER TOUT LE TEXTE (DEPUIS LA POSITION 0)
```


## 2e.4 Éléments : police des noms et tirage (`finder_code-lists.adb`, `finder_code.adb`, `finder_code-moves.adb`)

**`POLICE_DES_NOMS`** est une procédure nouvelle, locale au corps de `LISTS`, placée avant `NAME_RECT`. `NAME_RECT`, `BOX`, `BOUNDARY` et `DO_DRAW` s'y placent avant toute mesure ou tout tracé. Comme `DO_DRAW` le faisait déjà, le port reste ensuite en Geneva 9.

`src/finder/finder_code-lists.adb`, ligne 174 après le lot 2d. **Ancre :** `procedure NAME_RECT ( OF_ELEMENT :FELT_REF;`

Bloc à remplacer :
```ada
          procedure                     NAME_RECT                     ( OF_ELEMENT :FELT_REF;
```
Bloc à insérer :
```ada
          procedure                     POLICE_DES_NOMS
is                                                           --| LES NOMS SONT EN GENEVA 9 : TOUTE MESURE DE NOM (RECTANGLE,
  use FONTS;                                                 --| ENGLOBANT, FRONTIERE) DOIT SE FAIRE DANS CETTE POLICE, SINON
begin                                                        --| ELLE PRENAIT CELLE DU PORT (CHICAGO 12 PAR EXEMPLE) ET LA
  TEXT_FONT( FONTS.STANDARD_FONT'POS( FONTS.GENEVA ) );      --| SELECTION INVERSEE DEBORDAIT DU NOM TRACE EN GENEVA 9
  TEXT_SIZE( 9 );
end       POLICE_DES_NOMS;




          procedure                     NAME_RECT                     ( OF_ELEMENT :FELT_REF;
```

`src/finder/finder_code-lists.adb`, ligne 178 après le lot 2d. **Ancre :** `NAME_RECT … FI : FONT_INFO := GET_FONT_INFO;`

Bloc à remplacer :
```ada
  FI                : FONT_INFO         := GET_FONT_INFO;    --| INFORMATIONS SUR LA POLICE POUR LE NOM
```
Bloc à insérer :
```ada
  FI                : FONT_INFO;                             --| INFORMATIONS SUR LA POLICE POUR LE NOM
```

`src/finder/finder_code-lists.adb`, ligne 179 après le lot 2d. **Ancre :** `NAME_RECT … begin`

Bloc à remplacer :
```ada
begin
```
Bloc à insérer :
```ada
begin
  POLICE_DES_NOMS;                                           --| SE PLACER DANS LA POLICE DES NOMS AVANT DE LES MESURER
  FI := GET_FONT_INFO;
```

`src/finder/finder_code-lists.adb`, ligne 237 après le lot 2d. **Ancre :** `BOX … FI : FONT_INFO := GET_FONT_INFO;`

Bloc à remplacer :
```ada
  FI                : FONT_INFO         := GET_FONT_INFO;    --| PRENDRE LES CARACTERISTIQUES DE LA POLICE
```
Bloc à insérer :
```ada
  FI                : FONT_INFO;                             --| CARACTERISTIQUES DE LA POLICE
```

`src/finder/finder_code-lists.adb`, ligne 238 après le lot 2d. **Ancre :** `BOX … begin`

Bloc à remplacer :
```ada
begin
```
Bloc à insérer :
```ada
begin
  POLICE_DES_NOMS;                                           --| LA POLICE DES NOMS, PUIS SES CARACTERISTIQUES
  FI := GET_FONT_INFO;
```

`src/finder/finder_code-lists.adb`, ligne 262 après le lot 2d. **Ancre :** `BOUNDARY … FI : FONT_INFO := GET_FONT_INFO;`

Bloc à remplacer :
```ada
  FI                : FONT_INFO         := GET_FONT_INFO;    --| INFORMATIONS SUR LA POLICE POUR LE NOM
```
Bloc à insérer :
```ada
  FI                : FONT_INFO;                             --| INFORMATIONS SUR LA POLICE POUR LE NOM
```

`src/finder/finder_code-lists.adb`, ligne 263 après le lot 2d. **Ancre :** `BOUNDARY … begin`

Bloc à remplacer :
```ada
begin
```
Bloc à insérer :
```ada
begin
  POLICE_DES_NOMS;                                           --| LA POLICE DES NOMS, PUIS SES CARACTERISTIQUES
  FI := GET_FONT_INFO;
```

`src/finder/finder_code-lists.adb`, lignes 353–354 après le lot 2d. **Ancre :** `DO_DRAW … TEXT_FONT( FONTS.STANDARD_FONT'POS( FONTS.GENEVA ) );`

Bloc à remplacer :
```ada
  TEXT_FONT( FONTS.STANDARD_FONT'POS( FONTS.GENEVA ) );      --| PASSER A LA POLICE GENEVA
  TEXT_SIZE( 9 );                                            --| TAILLE 9 PTS
```
Bloc à insérer :
```ada
  POLICE_DES_NOMS;                                           --| PASSER A LA POLICE DES NOMS (GENEVA 9)
```

**`CREE_FENETRE`** : la compensation du lot 2c disparaît. La mise à jour étant globale, `SET_ORIGIN` ne la déplace plus (voir 2e.5).

`src/finder/finder_code-lists.adb`, lignes 1090–1091 après le lot 2d. **Ancre :** `CREE_FENETRE … INVAL_RECT( PORT_OF( NW ).all.all.O.PORT_RECT );`

Bloc à remplacer :
```ada
      INVAL_RECT( PORT_OF( NW ).all.all.O.PORT_RECT );       --| LA REGION DE MISE A JOUR, EN COORDONNEES LOCALES, A ETE POSEE
                                                             --| A L'ORIGINE (0,0) : LA REPOSER SUR LE PORT_RECT DEFILE
```
Bloc à insérer :
```ada
                                                             --| (LA MISE A JOUR, GLOBALE, N'EST PLUS A REPOSER APRES SET_ORIGIN)
```

**`DRAG`** apporte quatre corrections :
- la région de l'appelant est vidée au lieu d'être réallouée ;
- l'`INVAL_RGN` avant le tirage est supprimé ;
- le point de départ est converti en global ;
- `DRAGOK` est vrai sauf si le bouton est relâché hors du cadre (`DragGrayRgn` rend alors `$80008000`) ou au point de départ.

Le décalage passe par une variable locale : un paramètre `out` ne se relit pas en Ada 83.

`src/finder/finder_code-lists.adb`, ligne 1365 après le lot 2d. **Ancre :** `DRAG … LISTRGN := NEW_RGN;`

Bloc à remplacer :
```ada
  LISTRGN := NEW_RGN;                                        --| PRENDRE UNE NOUVELLE REGION POUR L'ENTOURAGE DE LA LISTE DES ELEMENTS TIRES
```
Bloc à insérer :
```ada
  SET_EMPTY_RGN( LISTRGN );                                  --| VIDER LA REGION FOURNIE PAR L'APPELANT (EN PRENDRE UNE SECONDE LA PERDAIT)
```

`src/finder/finder_code-lists.adb`, lignes 1384–1385 après le lot 2d. **Ancre :** `DRAG … INVAL_RGN( LISTRGN );`

Bloc à remplacer :
```ada

  INVAL_RGN( LISTRGN );                                      --| METTRE LA REGION DES SELECTIONS EN REGION DE MISE A JOUR SUR LE PORT COURANT
```
Bloc à insérer :
```ada

```

`src/finder/finder_code-lists.adb`, ligne 1388 après le lot 2d. **Ancre :** `DRAG … START_PT : POINT := GLOBAL_TO_LOCAL( START );`

Bloc à remplacer :
```ada
    START_PT        : POINT             := GLOBAL_TO_LOCAL(  START );  --| POINT CLIC DEPART
```
Bloc à insérer :
```ada
    START_PT        : POINT             := LOCAL_TO_GLOBAL( START );  --| POINT DE DEPART EN GLOBAL COMME LA REGION (START EST LOCAL)
```

`src/finder/finder_code-lists.adb`, ligne 1392 après le lot 2d. **Ancre :** `DRAG … LIMITRECT : RECT := WP_PR;`

Bloc à remplacer :
```ada
    LIMITRECT       : RECT              := WP_PR;
```
Bloc à insérer :
```ada
    LIMITRECT       : RECT              := WP_PR;
    OV              : POINT;                                 --| DECALAGE OBTENU (UN PARAMETRE out NE SE RELIT PAS EN ADA 83)
```

`src/finder/finder_code-lists.adb`, ligne 1400 après le lot 2d. **Ancre :** `DRAG … OFFSETVECT := DRAG_GRAY_RGN(`

Bloc à remplacer :
```ada
    OFFSETVECT := DRAG_GRAY_RGN( LISTRGN, START_PT, LIMITRECT, WP_PR, NO_CONSTRAINT, TRACK_LIST_OVER_ELT'ADDRESS );
```
Bloc à insérer :
```ada
    OV := DRAG_GRAY_RGN( LISTRGN, START_PT, LIMITRECT, WP_PR, NO_CONSTRAINT, TRACK_LIST_OVER_ELT'ADDRESS );
    OFFSETVECT := OV;
    DRAGOK := ( OV /= (V => -32768, H => -32768) )           --| RELACHE HORS DU CADRE : ABANDON (DragGrayRgn REND $80008000),
              and ( OV /= (V => 0, H => 0) );                --| OU RELACHE AU POINT DE DEPART : RIEN A DEPLACER
```

**`TRACK_LIST_OVER_ELT`** : les deux lignes actives sur `DROP_LIST` rejoignent la traduction Pascal en commentaires, jusqu'à l'arrivée des cibles de dépôt. La procédure ne fait plus que repérer la souris.

`src/finder/finder_code-lists.adb`, ligne 1437 après le lot 2d. **Ancre :** `TRACK_LIST_OVER_ELT … begin null;`

Bloc à remplacer :
```ada
begin null;
```
Bloc à insérer :
```ada
begin                                                        --| LOT 2E : PAS ENCORE DE CIBLE DE DEPOT (DOSSIER, CORBEILLE) ; SEULE LA SOURIS EST REPEREE
```

`src/finder/finder_code-lists.adb`, ligne 1467 après le lot 2d. **Ancre :** `TRACK_LIST_OVER_ELT … SAVE_PORT_FOR_INVERT := GET_PORT; SET_PORT( DROP_LIST…`

Bloc à remplacer :
```ada
            SAVE_PORT_FOR_INVERT := GET_PORT; SET_PORT( DROP_LIST.all.all.E.DRAW_PORT );  --| SE PLACER SUR LE PORT DE L'ELEMENT SURVOLE
```
Bloc à insérer :
```ada
--          SAVE_PORT_FOR_INVERT := GET_PORT; SET_PORT( DROP_LIST.all.all.E.DRAW_PORT );  --| (DROP_LIST NUL : CONSTRAINT_ERROR AU PREMIER TIRAGE)
```

`src/finder/finder_code-lists.adb`, ligne 1469 après le lot 2d. **Ancre :** `TRACK_LIST_OVER_ELT … SET_PORT( SAVE_PORT_FOR_INVERT );`

Bloc à remplacer :
```ada
            SET_PORT( SAVE_PORT_FOR_INVERT );                --| RESTAURER L'ANCIEN PORT
```
Bloc à insérer :
```ada
--          SET_PORT( SAVE_PORT_FOR_INVERT );
```

**`CLIC_IN_ICON_OF_ELEMENT`** (`finder_code.adb`).
- La région de tirage est libérée dès le retour de `DRAG`.
- Le déplacement n'est fait que pour un dépôt sur le bureau ou dans le contenu d'une fenêtre. Le bureau se trace dans le port du gestionnaire de fenêtres.
- L'`INVAL_RGN` de la région d'origine est remplacé par les invalidations de `DEPLACE_ELEMENTS`.

`src/finder/finder_code.adb`, ligne 1009 après le lot 2d. **Ancre :** `CLIC_IN_ICON_OF_ELEMENT … LISTS.DRAG( CUR_LIST, PT_INITIAL, WPR, WPR, NO_CONSTRAINT, LISTRGN, OFS, DRAGOK );`

Bloc à remplacer :
```ada
      LISTS.DRAG( CUR_LIST, PT_INITIAL, WPR, WPR, NO_CONSTRAINT, LISTRGN, OFS, DRAGOK );  --| SUIVRE LE GLISSEMENT ET RENDRE LE DECALAGE DANS LE PORT AWMANAGER
```
Bloc à insérer :
```ada
      LISTS.DRAG( CUR_LIST, PT_INITIAL, WPR, WPR, NO_CONSTRAINT, LISTRGN, OFS, DRAGOK );  --| SUIVRE LE GLISSEMENT ET RENDRE LE DECALAGE DANS LE PORT AWMANAGER
      DISPOSE_RGN( LISTRGN );                                --| LA REGION DE TIRAGE NE SERT PLUS (ELLE RESTAIT ALLOUEE EN CAS D'ABANDON)
```

`src/finder/finder_code.adb`, lignes 1017–1031 après le lot 2d. **Ancre :** `CLIC_IN_ICON_OF_ELEMENT … if OUFINAL /= IN_SYS_WIN then`

Bloc à remplacer :
```ada
          if OUFINAL /= IN_SYS_WIN then                      --| POUR UNE FENETRE NON SYSTEME
            declare
              P               : GRAF_PORT         := PORT_OF ( WF );
            begin
              PT_INITIAL := GLOBAL_TO_LOCAL( PT_INITIAL );   --| REPLACER LE POINT INITIAL EN COORDONNEES LOCALES DANS SON PORT INITIAL
              SET_PORT( P );
              PT_FINAL := GLOBAL_TO_LOCAL( PT_FINAL );
              MOVES.DEPLACE_ELEMENTS( WI, WF, PT_INITIAL, PT_FINAL );  --| DEPLACER LES ELEMENTS SELECTIONNES DU PORT INITIAL AU PORT FINAL
              if P /= GET_W_MGR_PORT then
                OFFSET_RGN( LISTRGN, - P.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT );  --| PLACER LA REGION DE LA LISTE (QUI A ETE MISE EN GLOBAL PAR DRAG) SUR LE PORT LOCAL DESTINATION
              end if;
            end;
            INVAL_RGN( LISTRGN );                            --| METTRE LA REGION DE LA LISTE APRES DEPLACEMENT EN REGION DE MISE A JOUR
            DISPOSE_RGN( LISTRGN );                          --| LIBERER LA REGION DE LISTE
          end if;
```
Bloc à insérer :
```ada
          if (OUFINAL = IN_DESK) or (OUFINAL = IN_CONTENT) then  --| POSE SUR LE BUREAU OU DANS LE CONTENU D'UNE FENETRE
            declare
              P               : GRAF_PORT         := GET_W_MGR_PORT;  --| LE BUREAU (WF = NO_WINDOW : PORT_OF LEVAIT CONSTRAINT_ERROR)
            begin                                            --| EST TRACE DANS LE PORT DU GESTIONNAIRE DE FENETRES
              if OUFINAL = IN_CONTENT then P := PORT_OF( WF ); end if;
              PT_INITIAL := GLOBAL_TO_LOCAL( PT_INITIAL );   --| REPLACER LE POINT INITIAL EN COORDONNEES LOCALES DANS SON PORT INITIAL
              SET_PORT( P );
              PT_FINAL := GLOBAL_TO_LOCAL( PT_FINAL );
              MOVES.DEPLACE_ELEMENTS( WI, WF, PT_INITIAL, PT_FINAL );  --| DEPLACER LES ELEMENTS SELECTIONNES (DEPLACE_ELEMENTS INVALIDE
            end;                                             --| LES PLACES QUITTEES ET OCCUPEES)
          end if;
```

**`DEPLACE_ELEMENTS`** reprend le principe de `MOVEINTRA` de la version Pascal : nouveau lieu = point final + (lieu − point initial). Pour chaque élément sélectionné de la liste :
- il invalide la place quittée ;
- il décale `ICON_LOCUS` ;
- il invalide la place occupée ;
- il enregistre le lieu dans le catalogue (`fdLocation`), selon la même convention que la fermeture de fenêtre : `"NOM:"` pour un volume du bureau, `":NOM"` dans le dossier de la liste sinon.

La Corbeille du bureau, qui n'est pas sur le disque, garde son lieu en mémoire. Dans une fenêtre, l'englobant et les barres sont recalculés. Un dépôt dans une **autre** liste ne fait encore rien (voir les limites).

`src/finder/finder_code-moves.adb`, lignes 21–23 après le lot 2d. **Ancre :** `PROCEDURE DEPLACE_ELEMENTS ( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT ) IS`

Bloc à remplacer :
```ada
PROCEDURE DEPLACE_ELEMENTS ( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT ) IS
BEGIN NULL;
END;
```
Bloc à insérer :
```ada
procedure                     DEPLACE_ELEMENTS    ( WP, WFINALE :WINDOW; HITPOINT, OFFSETPT :POINT )  --| HITPOINT : CLIC DANS LE PORT DE DEPART ; OFFSETPT : RELACHE
is                                                           --| DANS LE PORT D'ARRIVEE (LE PORT COURANT)
  LS                : FLIST             := CUR_LIST;         --| LISTE DE DEPART : CELLE QUE DRAG A PARCOURUE
  LD                : FLIST             := null;             --| LISTE D'ARRIVEE : BUREAU OU FENETRE DOSSIER
  D                 : constant POINT    := OFFSETPT - HITPOINT;  --| DECALAGE (MEME PORT POUR UN DEPLACEMENT DANS LA LISTE)

  procedure INVALIDE ( EL :FELT_REF ) is                     --| LA PLACE DE L'ELEMENT SERA RETRACEE A LA MISE A JOUR
    RGN             : RGN_HDL := BOUNDARY( EL );
  begin
    OFFSET_RGN( RGN, EL.LST.all.all.T( EL.IDX ).INFO.ICON_LOCUS );
    INVAL_RGN( RGN );
    DISPOSE_RGN( RGN );
  end INVALIDE;

  procedure ENREGISTRE_LIEU ( EL :FELT_REF ) is              --| REPORTER LE NOUVEAU LIEU DANS LE CATALOGUE (FDLOCATION),
    FOLD  : constant FOLDER   := EL.LST.all.all.E.FOLD;      --| COMME LA FERMETURE DE FENETRE : "NOM:" POUR UN VOLUME DU
    LIEU  : constant POINT    := EL.LST.all.all.T( EL.IDX ).INFO.ICON_LOCUS;  --| BUREAU, ":NOM" DANS LE DOSSIER DE LA LISTE SINON
    NOM             : constant STRING   := EL.LST.all.all.T( EL.IDX ).NAME.S( 1 .. NATURAL( EL.LST.all.all.T( EL.IDX ).NAME.LEN ) );
    FI              : FINFO;
  begin
    if EL.LST.all.all.T( EL.IDX ).INFO.ICON_ID = TOOL_UTILS.TRASH_ICON_ID then  --| LA CORBEILLE DU BUREAU N'EST PAS UN ELEMENT DU DISQUE
      return;
    end if;
    if FOLD = NO_FOLDER then
      GET_F_INFO( NOM & ':', NO_FOLDER, FI );
      FI.ICON_LOCUS := LIEU;
      SET_F_INFO( NOM & ':', NO_FOLDER, FI );
    else
      GET_F_INFO( ':' & NOM, FOLD, FI );
      FI.ICON_LOCUS := LIEU;
      SET_F_INFO( ':' & NOM, FOLD, FI );
    end if;
  exception
    when IO_EXCEPTIONS.NAME_ERROR => null;                   --| ELEMENT DISPARU DU DISQUE : LE LIEU RESTE EN MEMOIRE
  end ENREGISTRE_LIEU;

begin
  if WFINALE = NO_WINDOW then
    LD := DESKTOP_LIST;
  elsif TYPE_OF( WFINALE ) = FOLDER_WIN then
    LD := LIST_OF( WFINALE );
  end if;
  if LS = null or else LD /= LS then                         --| LOT 2E : SEUL LE DEPLACEMENT DANS LA MEME LISTE ; LE DEPOT
    return;                                                  --| DANS UNE AUTRE LISTE (COPIE, TRANSFERT, CORBEILLE) VIENDRA
  end if;                                                    --| AVEC LES CIBLES DE DEPOT

  for NELT in LS.all.all.T'RANGE loop                        --| PAS DE renames SUR L'ELEMENT : LES ALLOCATIONS DE REGIONS ET
    if LS.all.all.T( NELT ).INFO.FLAGS( SELECTED ) then      --| LES ACCES AU CATALOGUE PEUVENT DEPLACER LE BLOC DE LA LISTE
      INVALIDE( (LS, NELT) );                                --| PLACE QUITTEE
      LS.all.all.T( NELT ).INFO.ICON_LOCUS := LS.all.all.T( NELT ).INFO.ICON_LOCUS + D;
      INVALIDE( (LS, NELT) );                                --| PLACE OCCUPEE
      ENREGISTRE_LIEU( (LS, NELT) );
    end if;
  end loop;

  if LS /= DESKTOP_LIST then                                 --| DANS UNE FENETRE, L'ENGLOBANT ET LES BARRES SUIVENT
    CALC_BOX( LS );
    ACTIVATE_SCROLLERS( WFINALE );
  end if;
end       DEPLACE_ELEMENTS;
```


## 2e.5 Région de mise à jour en coordonnées globales (`kalinda-windows-impl.adb`)

`UPDATE_RGN` est désormais globale, comme `updateRgn` dans Inside Macintosh. Elle passe en local en trois endroits :
- `INVAL_RGN` et `VALID_RGN`, où l'on restreint au contenu ;
- `BEGIN_UPDATE`, pour l'intersection avec la région visible ;
- `MOVE_WINDOW`, où elle suit la fenêtre.

Les allers-retours devenus inutiles sont retirés de `SIZE_WINDOW`, `DRAW_NEW`, `PAINT_ONE` et `PAINT_BEHIND`.

**`NEW_WINDOW`** : la région visible initiale, locale, est passée en global. `GLOBALIZE` est déclarée plus loin, d'où le décalage écrit en clair.

`src/impl_sys/kalinda-windows-impl.adb`, ligne 689 après le lot 2d. **Ancre :** `NEW_WINDOW … COPY_RGN ( WPORT.VIS_RGN, WREC.UPDATE_RGN );`

Bloc à remplacer :
```ada
          COPY_RGN ( WPORT.VIS_RGN, WREC.UPDATE_RGN );       --| LA REGION VISIBLE EST A METTRE A JOUR
```
Bloc à insérer :
```ada
          COPY_RGN ( WPORT.VIS_RGN, WREC.UPDATE_RGN );       --| LA REGION VISIBLE EST A METTRE A JOUR
          OFFSET_RGN ( WREC.UPDATE_RGN, - WPORT.PORT_BITS.BOUNDS.TOP_LEFT );  --| EN COORDONNEES GLOBALES (INSIDE MACINTOSH : updateRgn)
```

**`MOVE_WINDOW`** (`MoveWindow`) : la région passe en local avant le déplacement et revient en global après.

`src/impl_sys/kalinda-windows-impl.adb`, ligne 1205 après le lot 2d. **Ancre :** `MOVE_WINDOW … MOVE_PORT_TO ( PT_GLOBAL );`

Bloc à remplacer :
```ada
    MOVE_PORT_TO ( PT_GLOBAL );                              --| POUR DEPLACER CE PORT A SON NOUVEAU GLOBAL
```
Bloc à insérer :
```ada
    if WREC.UPDATE_RGN /= null then OFFSET_RGN( WREC.UPDATE_RGN, WREC.PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT ); end if;  --| LA MISE A JOUR, GLOBALE, SUIT LA FENETRE (MoveWindow) :
    MOVE_PORT_TO ( PT_GLOBAL );                              --| POUR DEPLACER CE PORT A SON NOUVEAU GLOBAL
```

`src/impl_sys/kalinda-windows-impl.adb`, ligne 1207 après le lot 2d. **Ancre :** `MOVE_WINDOW … end; --| DEFILEE PERDAIT SA POSITION EN ETANT DEPLACEE)`

Bloc à remplacer :
```ada
  end;                                                       --| DEFILEE PERDAIT SA POSITION EN ETANT DEPLACEE)
```
Bloc à insérer :
```ada
  end;                                                       --| DEFILEE PERDAIT SA POSITION EN ETANT DEPLACEE)
    if WREC.UPDATE_RGN /= null then OFFSET_RGN( WREC.UPDATE_RGN, - WREC.PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT ); end if;  --| EN LOCAL AVANT LE DEPLACEMENT, EN GLOBAL APRES
```

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1390–1393 après le lot 2d. **Ancre :** `SIZE_WINDOW … GLOBALIZE ( WREC.UPDATE_RGN, WREC.PORT );`

Bloc à remplacer :
```ada
  GLOBALIZE       ( WREC.UPDATE_RGN, WREC.PORT );            --| PASSER LA REGION DE MISE A JOUR EN COORDONNEES GLOBALES
  DIFF_RGN        ( RGNINTACTE, WREC.UPDATE_RGN, RGNINTACTE );  --| RETIRER DE LA REGION INTACTE LES EVENTUELLES PARTIES DEJA EN MISE A JOUR
  UNION_RGN       ( WREC.UPDATE_RGN, COMPLEMENTUPDATERGN, WREC.UPDATE_RGN );  --| RGN_HDL DE MISE A JOUR AUGMENTEE DE SON COMPLEMENT DE MISE A JOUR
  LOCALIZE        ( WREC.UPDATE_RGN, WREC.PORT );            --| REMETTRE LA REGION DE MISE A JOUR EN COORDONNEES LOCALES
```
Bloc à insérer :
```ada
  DIFF_RGN        ( RGNINTACTE, WREC.UPDATE_RGN, RGNINTACTE );  --| RETIRER DE LA REGION INTACTE LES EVENTUELLES PARTIES DEJA EN MISE A JOUR
  UNION_RGN       ( WREC.UPDATE_RGN, COMPLEMENTUPDATERGN, WREC.UPDATE_RGN );  --| MISE A JOUR (GLOBALE, COMME LE COMPLEMENT) AUGMENTEE DU COMPLEMENT
```

**`INVAL_RGN`** et **`VALID_RGN`** : la partie restreinte au contenu, calculée en local, passe en global avant d'être ajoutée ou retirée.

`src/impl_sys/kalinda-windows-impl.adb`, ligne 1444 après le lot 2d. **Ancre :** `INVAL_RGN … UNION_RGN ( TEMPRGN, WP.all.all.O.UPDATE_RGN, WP.all.all.O.UPDATE_RGN );`

Bloc à remplacer :
```ada
        UNION_RGN ( TEMPRGN, WP.all.all.O.UPDATE_RGN, WP.all.all.O.UPDATE_RGN );  --| ACCUMULER LA REGION INVALIDEE DANS LA REGION LOCALE DE MISE A JOUR
```
Bloc à insérer :
```ada
        GLOBALIZE ( TEMPRGN, WP.all.all.O.PORT );            --| LA PARTIE INVALIDE EN COORDONNEES GLOBALES
        UNION_RGN ( TEMPRGN, WP.all.all.O.UPDATE_RGN, WP.all.all.O.UPDATE_RGN );  --| ACCUMULER DANS LA REGION DE MISE A JOUR, GLOBALE
```

`src/impl_sys/kalinda-windows-impl.adb`, ligne 1479 après le lot 2d. **Ancre :** `VALID_RGN … DIFF_RGN ( W.all.all.O.UPDATE_RGN, TEMPRGN, W.all.all.O.UPDATE_RGN );`

Bloc à remplacer :
```ada
        DIFF_RGN ( W.all.all.O.UPDATE_RGN, TEMPRGN, W.all.all.O.UPDATE_RGN );  --| RETIRER LA REGION VALIDE DE LA REGION DE MISE A JOUR
```
Bloc à insérer :
```ada
        GLOBALIZE ( TEMPRGN, W.all.all.O.PORT );             --| LA PARTIE VALIDE EN COORDONNEES GLOBALES
        DIFF_RGN ( W.all.all.O.UPDATE_RGN, TEMPRGN, W.all.all.O.UPDATE_RGN );  --| LA RETIRER DE LA REGION DE MISE A JOUR, GLOBALE
```

`src/impl_sys/kalinda-windows-impl.adb`, ligne 1496 après le lot 2d. **Ancre :** `BEGIN_UPDATE … HUPD := THE_WINDOW.all.all.O.UPDATE_RGN;`

Bloc à remplacer :
```ada
    HUPD := THE_WINDOW.all.all.O.UPDATE_RGN;
```
Bloc à insérer :
```ada
    HUPD := THE_WINDOW.all.all.O.UPDATE_RGN;
    if HUPD /= null then LOCALIZE( HUPD, THE_WINDOW.all.all.O.PORT ); end if;  --| GLOBALE : EN LOCAL POUR LA DECOUPE (ELLE EST VIDEE ENSUITE)
```

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1707–1708 après le lot 2d. **Ancre :** `DRAW_NEW … UNION_RGN ( OLDSTRUCTURE, WREC.STRUC_RGN, TEMPRGN_1 );`

Bloc à remplacer :
```ada
      UNION_RGN   ( OLDSTRUCTURE, WREC.STRUC_RGN, TEMPRGN_1 );
      LOCALIZE    ( TEMPRGN_1, WREC.PORT );                  --| METTRE TEMPRGN_1 GLOBALE EN COORDONNEES LOCALES
```
Bloc à insérer :
```ada
      UNION_RGN   ( OLDSTRUCTURE, WREC.STRUC_RGN, TEMPRGN_1 );  --| STRUCTURES ANCIENNE ET NOUVELLE, GLOBALES COMME LA MISE A JOUR
```

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1744–1746 après le lot 2d. **Ancre :** `PAINT_ONE … LOCALIZE ( CLIPPGF, WREC.PORT );`

Bloc à remplacer :
```ada
    LOCALIZE  ( CLIPPGF, WREC.PORT );                        --| PASSER LA RGN_HDLDEDECOUPE GLOBALE DU WINDOWMANAGER EN LOCAL DE FE
    UNION_RGN ( CLIPPGF, WREC.UPDATE_RGN, WREC.UPDATE_RGN );  --| AJOUTER LA REGION EXPOSEE DU CONTENU
    GLOBALIZE ( CLIPPGF, WREC.PORT );                        --| REMETTRE LA RGN_HDLDEDECOUPE DU WINDOWMANAGER EN GLOBAL
```
Bloc à insérer :
```ada
    UNION_RGN ( CLIPPGF, WREC.UPDATE_RGN, WREC.UPDATE_RGN );  --| AJOUTER LA REGION EXPOSEE DU CONTENU (TOUT EST GLOBAL)
```

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1779–1780 après le lot 2d. **Ancre :** `PAINT_BEHIND … GLOBALIZE( WP.all.all.O.UPDATE_RGN, WP.all.all.O.PORT );`

Bloc à remplacer :
```ada
          GLOBALIZE( WP.all.all.O.UPDATE_RGN, WP.all.all.O.PORT );  --| METTRE LA REGION DE MISE A JOUR EN COORDONNEES GLOBALES
          declare TEMPRGN     : RGN_HDL := NEW_RGN;
```
Bloc à insérer :
```ada
          declare TEMPRGN     : RGN_HDL := NEW_RGN;
```

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1785–1786 après le lot 2d. **Ancre :** `PAINT_BEHIND … LOCALIZE(  WP.all.all.O.UPDATE_RGN, WP.all.all.O.PORT);`

Bloc à remplacer :
```ada
          end;
          LOCALIZE(  WP.all.all.O.UPDATE_RGN, WP.all.all.O.PORT);  --| REMETTRE LA REGION DE MISE A JOUR EN COORDONEES LOCALES
```
Bloc à insérer :
```ada
          end;                                               --| LA MISE A JOUR RESTE GLOBALE
```


## 2e.6 Événements d'activation (`kalinda-windows-impl.adb`)

`INDIQUE_DEACTIVE` et `INDIQUE_ACTIVATE` mentionnent la tâche propriétaire de la fenêtre (`OWNER`). Le gestionnaire d'événements émet alors les événements d'activation, et le Finder exécute `DESACTIVER` : les barres sont cachées et la case de retaille est invalidée. Dans le sens inverse, `ACTIVER` invalide les barres, que la mise à jour de la fenêtre frontale retrace.

`src/impl_sys/kalinda-windows-impl.adb`, ligne 573 après le lot 2d. **Ancre :** `INDIQUE_DEACTIVE … GLOBALES.WIN_DEACTIVE := FE;`

Bloc à remplacer :
```ada
  GLOBALES.WIN_DEACTIVE := FE;                               --| MENTIONNER LA FENETRE EN DESACTIVATION
```
Bloc à insérer :
```ada
  GLOBALES.WIN_DEACTIVE := FE;                               --| MENTIONNER LA FENETRE EN DESACTIVATION
  if FE /= NO_WINDOW then GLOBALES.CUR_TSK_DEACTIVE := FE.all.all.O.OWNER; end if;  --| ET SA TACHE : SANS ELLE, AUCUN EVENEMENT DE DESACTIVATION
                                                             --| N'ETAIT EMIS (LES BARRES RESTAIENT SUR LES FENETRES ARRIERE)
```

`src/impl_sys/kalinda-windows-impl.adb`, lignes 582–583 après le lot 2d. **Ancre :** `INDIQUE_ACTIVATE … GLOBALES.WIN_ACTIVATE := FE;`

Bloc à remplacer :
```ada
  GLOBALES.WIN_ACTIVATE := FE;
--  GLOBALES.CUR_TSK_ACTIVATE := TO_TSK( FE.all.all.O.OWNER );                                                --| INDIQUER L'ACTIVATION DE LA NOUVELLE FENETRE COMME FRONTALE ET MENTIONNER LA TACHE CONCERNEE PAR L'ACTIVATION
```
Bloc à insérer :
```ada
  GLOBALES.WIN_ACTIVATE := FE;                               --| LA FENETRE A ACTIVER COMME FRONTALE
  if FE /= NO_WINDOW then GLOBALES.CUR_TSK_ACTIVATE := FE.all.all.O.OWNER; end if;  --| ET LA TACHE QUI RECEVRA L'EVENEMENT D'ACTIVATION
```


## 2e.7 Banc d'essai (`scripts/essai_x11.sh`, `README.md`)

Deux scénarios s'ajoutent à la liste d'usage du script et du README :
- **`icones`** tire le volume sur le bureau, l'ouvre, crée un dossier, le tire dans la fenêtre, puis vers le bureau. Ce dernier dépôt est inter-listes : il est sans effet pour l'instant.
- **`edition`** enchaîne :
  - le dossier nouveau, « Abc » puis Retour ;
  - un clic sur le nom, la frappe d'un Z, huit effacements et « Nom » ;
  - un clic dans le nom, x, deux flèches gauches et y ;
  - un nom de 40 « a », qui est refusé ;
  - l'édition du nom du volume, interrompue par un clic dans la fenêtre puis sur le bureau.

---

## Validation

| Essai | Résultat |
|---|---|
| les 15 scénarios du Finder (dont `icones` et `edition`) | vivants, sans exception ; `arret` code 0 |
| `scripts/essai_catalogue.sh` | session 1 : 35 contrôles réussis ; session 2 : 8 |
| persistance des lots 2b et 2c | codes 0 ; fenêtre et défilement retrouvés |
| persistance d'un dossier tiré (nouvel essai, deux sessions) | le dossier est retrouvé à sa nouvelle place |
| construction des deux cibles (X11, framebuffer) | sans erreur |
| clone neuf de `main`, lots 0 à 2e appliqués | sources, scripts et documents identiques à ma branche |

## Deux choix à valider

- **La police des noms est fixée à Geneva 9** par `POLICE_DES_NOMS`, comme le Finder du Mac Plus. Les mesures changent la police du port, ce que `DO_DRAW` faisait déjà. Une variante sauverait et rendrait la police à chaque mesure ; je ne l'ai pas jugée utile tant que les ports du Finder ne tracent que des noms.
- **Le lieu d'une icône est écrit dans le catalogue à chaque déplacement**, par `SET_F_INFO`. Le Finder d'origine marque l'élément modifié et écrit à la fermeture (`UPDATE_VOL_LIST`), mais cette procédure est encore vide. Le cache des blocs du lot 2d rend cette écriture peu coûteuse.

## Limites connues

- **Déposer dans une autre liste** ne fait rien pour l'instant : copier vers une autre fenêtre ou un autre volume, ranger dans un dossier, jeter à la Corbeille. Ces dépôts viendront avec les cibles de dépôt (`TRACK_LIST_OVER_ELT`, mise en évidence du dossier survolé) et l'usage de la destruction du lot 2d par la Corbeille.
- **Le lieu d'un volume sur le bureau** est enregistré, mais pas encore relu. Au montage, `NEW_LOC_IN_LIST` lui choisit toujours une place.
- **Une icône peut être posée en partie hors de la zone visible.** Les barres permettent alors de la retrouver.
- **Clic sur un nom pour l'éditer.** L'icône reste affichée non inversée pendant l'édition, alors que le Finder 6 la garde sélectionnée. C'est à revoir avec la sélection.
- **Événements d'activation.** Ils sont maintenant émis aussi pour les autres programmes ; les dialogues et l'IDE n'ont pas été éprouvés avec eux.
