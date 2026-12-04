# Lot 54 — tableau de records dynamiques en composant dynamique (partie B, c52008b)

*29 novembre 2026. À appliquer après le lot 53. Fichiers : `src/expander/expander-declarations-types_decls.adb`, `src/expander/expander-declarations.adb`, `src/expander/expander-expressions.adb` (LF). Patch : `lot54.patch`. Partie B de `claude/conception_formels_contraints_tableaux_composants.md`.*

`TYPE AR_REC1 IS ARRAY (NATURAL RANGE <>) OF REC1 (IDENT_INT (3), IDENT_INT (5))` et `COMP5 : AR_REC1 (1 .. D4)` dans un record à discriminants. Les cinq étapes de la note :

1. **Élaboration du type tableau non contraint** (`CODE_UNCONSTRAINED_ARRAY_DECL`) : si ses composants sont des records dynamiques, gabarit et pas sont fabriqués une fois, avec le type, dans son patron (`_GABARIT`, `_PAS`). La fabrication du lot 27 est sortie de `COMPILE_ARRAY_TYPE_DIMENSION` dans `GABARIT_ET_PAS`, commune aux deux sites (le code du type contraint est inchangé).
2. **Descripteur du composant** (`CODE_INIT_DESCRIPTEURS`, `UN_COMPOSANT`) : `COMP_SIZ` = `_PAS` du type, taille = nombre × pas, déplacement suivant en conséquence (`PAS_BITS`). Avant, `COMP_SIZ` valait la seule partie statique du record.
3. **Pose après l'allocation** (`CODE_POSER_COMPOSANTS_RECORDS`, `UN_TABLEAU`) : chaque composant reçoit une copie du gabarit, par `CODE_INIT_IMPLICITE_TABLEAU` comme pour les objets du lot 27. `A_COMPOSANTS_RECORDS` reconnaît ce composant : objets, allocateurs et agrégats reposent leurs composants.
4. **Agrégat imbriqué** (`(1 .. 6 => R1A)`) : bornes et pas lus dans le **descripteur de la destination** (`DESC_LOC`) au lieu du patron du sous-type anonyme, qui n'existe pas (c'était « symbole introuvable : `_AR_REC1._FST_1` »).
5. **Affectation, égalité** : les voies des lots 28 et 34 suffisent, rien à changer.

Composants **non contraints** (records mutables) ou composant régulier de records dynamiques : TROU explicite.

Résultats : T1m et T2 976 → 977 (c52008b), 0 perdu, TROU 84 → 84. Point fixe 9 650 672 octets (+31 144) ; mêmes sources compilées par le compilateur du lot 53 et par celui du lot 54 : même T2 octet pour octet. Témoins : 95 avec T1 et avec T2 (nouveau `tabrec1`, `temoins_lot54.md`).

**Défaut préexistant vu en écrivant le témoin, non corrigé** : un agrégat de record affecté à une variable est construit **en place** ; si l'évaluation lève une exception en cours de route (contrôle d'un composant), la cible reste à moitié écrite, alors que LRM 5.2 la veut intacte (`X := (A => IDENT_INT (5), B => IDENT_INT (99))`, `B` de sous-type `1 .. 10` : `X.A` vaut 5 après CONSTRAINT_ERROR, au lot 53 comme avant). Pour les records dynamiques, l'étape « composants valides » écrit même les gabarits avant tout contrôle.

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### GABARIT_ET_PAS (nouvelle procédure, avant CODE_UNCONSTRAINED_ARRAY_DECL)

**Ancre**

```ada
    PUT_LINE( "end namespace" );

  end	CODE_FLOAT_DECL;
	---------------


```

**Bloc à remplacer**

```ada
			-----------------------------
```

**Bloc à insérer à la place**

```ada
			--------------
  procedure		GABARIT_ET_PAS		( COMP_TYPE :TREE )
  is			--------------
	-- Lot 27, sorti au lot 54 : composant record DYNAMIQUE (option B) d'un type tableau.
	-- Declare la cellule _GABARIT du patron (espace de nom courant) et laisse au sommet
	-- le PAS en bits, taille d'un objet composant auto-relatif :
	--   contraint : GABARIT fabrique ici, avec le type (contrainte elaboree et
	--     controlee maintenant, LRM 3.6.1, 3.7.2) ; chaque objet tableau en recopie un
	--     par composant ; pas = son __TAILLE ;
	--   non contraint (discriminants par defaut, composants mutables) : pas = taille
	--     MAXIMALE, sans controle ; le gabarit aux defauts est fabrique, et controle, a
	--     chaque creation d'objet (_GABARIT = 0).
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    E_TYPE	: TREE		:= CODI.FULL_TYPE_VIEW( COMP_TYPE );
    E_BASE	: TREE		:= E_TYPE;
  begin
    PUT_LINE( "VAR _GABARIT, Q" );
    if  E_BASE.TY = DN_CONSTRAINED_RECORD  then
      E_BASE := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, E_BASE ) );
    end if;
    if  E_TYPE.TY = DN_CONSTRAINED_RECORD  then
      DECLARATIONS.CODE_OBJET_DYNAMIQUE( E_TYPE, LIST( D( SM_NORMALIZED_DSCRMT_S, E_TYPE ) ),
				 SUR_LE_TAS => FALSE, INITIALISER => TRUE );
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", _GABARIT" );
      PUT( tab & "LID" & tab & LVL_STR & ", _GABARIT, " );
      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, E_BASE ) );
      PUT_LINE( CODI.TYPE_INFO_STR( E_BASE ) & ".__TAILLE" );
    else
      declare
        MAX	:constant STRING	:= "__PAS" & CODI.NEW_LABEL;
      begin
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", _GABARIT" );					--| pas de gabarit au type
        DECLARATIONS.CODE_TAILLE_MAX( E_BASE, MAX );
        PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & MAX );
      end;
    end if;
    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
    PUT_LINE( tab & "MUL" );									-- octets -> bits
  end	GABARIT_ET_PAS;
	--------------


		-----------------------------
```

### CODE_UNCONSTRAINED_ARRAY_DECL — gabarit et pas du type

**Ancre**

```ada
    PUT_LINE( "VAR SIZ__, D" );									-- VAR taille de patron
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );							-- Adresse debut de patron
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
    PUT_LINE( tab & "LI" & tab & '1' );
    PUT_LINE( tab & "NEG" );
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- SIZ=-1 UNCONSTRAINED
```

**Bloc à insérer après l'ancre**

```ada
    if  DECLARATIONS.EST_TABLEAU_DYNAMIQUE( TYPE_SPEC )  then						--| lot 54 (c52008b) : composants records
      GABARIT_ET_PAS( D( SM_COMP_TYPE, TYPE_SPEC ) );							--| dynamiques -- gabarit et pas fabriques
      PUT_LINE( "VAR _PAS, D" );									--| une fois, avec le type (lot 27), pour
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", _PAS" );							--| les sous-types contraints anonymes
    end if;												--| (composant dynamique d'un record)
```

### PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC — COMPILE_ARRAY_TYPE_DIMENSION : appel de GABARIT_ET_PAS

**Ancre**

```ada
		--     elaboree et controlee maintenant, LRM 3.6.1, 3.7.2) ; chaque
		--     objet tableau en recopie un par composant ;
		--   non contraint (discriminants par defaut, composants mutables) :
		--     pas = taille MAXIMALE, sans controle ; le gabarit aux defauts
		--     est fabrique, et controle, a chaque creation d'objet.
	  IS_STATIC := FALSE;
```

**Bloc à remplacer**

```ada
	  PUT_LINE( "VAR _GABARIT, Q" );
	  declare
	    E_TYPE	: TREE		:= CODI.FULL_TYPE_VIEW( COMP_TYPE );
	    E_BASE	: TREE		:= E_TYPE;
	  begin
	    if  E_BASE.TY = DN_CONSTRAINED_RECORD  then
	      E_BASE := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, E_BASE ) );
	    end if;
	    if  E_TYPE.TY = DN_CONSTRAINED_RECORD  then
	      DECLARATIONS.CODE_OBJET_DYNAMIQUE( E_TYPE, LIST( D( SM_NORMALIZED_DSCRMT_S, E_TYPE ) ),
					 SUR_LE_TAS => FALSE, INITIALISER => TRUE );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", _GABARIT" );
	      PUT( tab & "LID" & tab & LVL_STR & ", _GABARIT, " );
	      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, E_BASE ) );
	      PUT_LINE( CODI.TYPE_INFO_STR( E_BASE ) & ".__TAILLE" );
	    else
	      declare
	        MAX	:constant STRING	:= "__PAS" & CODI.NEW_LABEL;
	      begin
	        PUT_LINE( tab & "LI" & tab & "0" );
	        PUT_LINE( tab & "SA" & tab & LVL_STR & ", _GABARIT" );			--| pas de gabarit au type
	        DECLARATIONS.CODE_TAILLE_MAX( E_BASE, MAX );
	        PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & MAX );
	      end;
	    end if;
	    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	    PUT_LINE( tab & "MUL" );								-- octets -> bits
	  end;
```

**Bloc à insérer à la place**

```ada
	  GABARIT_ET_PAS( COMP_TYPE );								--| lot 54 : sorti pour le type non contraint
```


## `expander-declarations.adb`

### CODE_INIT_DESCRIPTEURS — UN_COMPOSANT : déclarations, PAS_BITS

**Ancre**

```ada
    is		------------
      COMP_TYPE		: TREE		:= D( SM_OBJ_TYPE, COMP_ID );
      IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, COMP_TYPE ) );
      IDX			: TREE;
      ELEM		: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, COMP_TYPE ) ) );
      ELEM_BITS		: INTEGER		:= CODI.STORAGE_UNIT;
```

**Bloc à remplacer**

```ada
    begin
      POP( IDX_S, IDX );									-- 1-dim (multi : TROU a la declaration)

      if  CODI.EST_ACCES( ELEM )  or else  ELEM.TY = DN_FLOAT  then				-- convention octet (COMP_SIZE_BITS)
```

**Bloc à insérer à la place**

```ada
      ELEM_DYN		: BOOLEAN		:= EST_TABLEAU_DYNAMIQUE( COMP_TYPE );			--| lot 54 : records dynamiques, pas
												--| elabore avec le type tableau (_PAS)
		---------
      procedure	PAS_BITS
      is	---------
	-- Lot 54 : empile le pas des composants en bits -- statique, ou _PAS du patron
	-- du type tableau de base pour des composants records dynamiques (c52008b).
	BASE	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, COMP_TYPE ) );
      begin
	if  ELEM_DYN  then
	  PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, BASE ) ) & ", " );
	  REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
	  PUT_LINE( TYPE_INFO_STR( BASE ) & "._PAS" );
	else
	  PUT_LINE( tab & "LI" & tab & IMAGE( ELEM_BITS ) );
	end if;
      end	PAS_BITS;
		--------

    begin
      POP( IDX_S, IDX );									-- 1-dim (multi : TROU a la declaration)

      if  ELEM_DYN  then
        if  not CODI.EST_COMPOSANT_DISCR( COMP_ID )  then
	CODI.TROU( "CODE_INIT_DESCRIPTEURS composant regulier de records dynamiques", COMP_ID );
        end if;
      elsif  CODI.EST_ACCES( ELEM )  or else  ELEM.TY = DN_FLOAT  then				-- convention octet (COMP_SIZE_BITS)
```

### CODE_INIT_DESCRIPTEURS — UN_COMPOSANT : COMP_SIZ, SIZ, déplacement

**Ancre**

```ada
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( VIDE & ':' );
        end;
      end if;

      -- COMP_SIZ (bits)
```

**Bloc à remplacer**

```ada
      PUT_LINE( tab & "LI" & tab & IMAGE( ELEM_BITS ) );
      DANS_OBJET( COMP_ID, CODI.DESC_COMP_SIZ );

      -- COUNT = LST - FST + 1 (>= 0) ; SIZ = COUNT * COMP_SIZ (bits)
      DEPUIS_OBJET( COMP_ID, CODI.DESC_LST_1 );
      DEPUIS_OBJET( COMP_ID, CODI.DESC_FST_1 );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "CLAMP0" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & IMAGE( ELEM_BITS ) );
      PUT_LINE( tab & "MUL" );
      DANS_OBJET( COMP_ID, CODI.DESC_SIZ );

      -- OFS = deplacement courant
      PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );
      DANS_OBJET( COMP_ID, CODI.DESC_OFS );

      -- deplacement courant += aligne8( COUNT * octets par element )
      -- (au-dela de LIMITE_COMPOSANT : STORAGE_ERROR, LRM 11.1 -- calcul en
      -- 64 bits, avant toute troncature des champs D)
      PUT_LINE( tab & "LI" & tab & IMAGE( ELEM_BITS / CODI.STORAGE_UNIT ) );
```

**Bloc à insérer à la place**

```ada
      PAS_BITS;
      DANS_OBJET( COMP_ID, CODI.DESC_COMP_SIZ );

      -- COUNT = LST - FST + 1 (>= 0) ; SIZ = COUNT * COMP_SIZ (bits)
      DEPUIS_OBJET( COMP_ID, CODI.DESC_LST_1 );
      DEPUIS_OBJET( COMP_ID, CODI.DESC_FST_1 );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "CLAMP0" );
      PUT_LINE( tab & "DUP" );
      PAS_BITS;
      PUT_LINE( tab & "MUL" );
      DANS_OBJET( COMP_ID, CODI.DESC_SIZ );

      -- OFS = deplacement courant
      PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );
      DANS_OBJET( COMP_ID, CODI.DESC_OFS );

      -- deplacement courant += aligne8( COUNT * octets par element )
      -- (au-dela de LIMITE_COMPOSANT : STORAGE_ERROR, LRM 11.1 -- calcul en
      -- 64 bits, avant toute troncature des champs D)
      if  ELEM_DYN  then
        PAS_BITS;
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
      else
        PUT_LINE( tab & "LI" & tab & IMAGE( ELEM_BITS / CODI.STORAGE_UNIT ) );
      end if;
```

### A_COMPOSANTS_RECORDS — DANS_LISTE

**Ancre**

```ada
      while  not IS_EMPTY( DECL_S )  loop
	POP( DECL_S, DECL );
	if  DECL.TY /= DN_NULL_COMP_DECL  then
	  ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  while  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
```

**Bloc à remplacer**

```ada
	    if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )  then
```

**Bloc à insérer à la place**

```ada
	    if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )
	      or else  ( CODI.EST_COMPOSANT_DYNAMIQUE( ID )  and then  EST_TABLEAU_DYNAMIQUE( D( SM_OBJ_TYPE, ID ) ) )	--| lot 54
	    then
```

### CODE_POSER_COMPOSANTS_RECORDS — UN_TABLEAU (nouvelle procédure)

**Ancre**

```ada
      if  A_COMPOSANTS_RECORDS( C_BASE )  then
	CODE_POSER_COMPOSANTS_RECORDS( C_BASE, CODI.CUR_LEVEL, CELL );
      end if;
    end	UN_RECORD;
	---------

```

**Bloc à insérer après l'ancre**

```ada
		----------
    procedure	UN_TABLEAU	( COMP_ID :TREE )
    is		----------
	-- Lot 54 (c52008b) : composant dynamique dont les composants sont des records
	-- DYNAMIQUES (TYPE AR IS ARRAY (NATURAL RANGE <>) OF REC1 (3, 5) ; C : AR (1 .. D)).
	-- Chaque composant devient un objet valide, copie du gabarit fabrique avec le type
	-- tableau (CODE_UNCONSTRAINED_ARRAY_DECL), comme pour les objets du lot 27 ;
	-- longueur et pas lus dans le descripteur.
      COMP_TYPE		: TREE		:= D( SM_OBJ_TYPE, COMP_ID );
      BASE		: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, COMP_TYPE ) );
      CELL		:constant STRING	:= "__CTP" & NEW_LABEL;

		------
      procedure	CHAMP	( DEPL :NATURAL;  DEST :STRING )
      is	------
      begin
	PUT( tab & "LID" & tab & OBJ_LVL_STR & ", " & OBJ_VAR & ", " );
	REGIONS_PATH( COMP_ID );
	PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '+' & IMAGE( DEPL ) );
	PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	PUT_LINE( tab & "DIV" );								-- bits -> octets
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & DEST );
      end	CHAMP;
	-----

    begin
      if  ELEMENT_TABLEAU( COMP_TYPE ).TY /= DN_CONSTRAINED_RECORD  then
	CODI.TROU( "CODE_POSER_COMPOSANTS_RECORDS tableau de records dynamiques non contraints en composant", COMP_ID );
      end if;
      PUT_LINE( "VAR " & CELL & "_d, Q" );
      PUT_LINE( "VAR " & CELL & "_l, Q" );
      PUT_LINE( "VAR " & CELL & "_p, Q" );
      PUT_LINE( "VAR " & CELL & "_g, Q" );
      PUT( tab & "LIVA" & tab & OBJ_LVL_STR & ", " & OBJ_VAR & ", " );				--| @descripteur
      REGIONS_PATH( COMP_ID );
      PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) );
      CODI.DESC_VERS_DONNEES( COMP_ID );							--| @donnees
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CELL & "_d" );
      CHAMP( CODI.DESC_SIZ, CELL & "_l" );							--| longueur (octets)
      CHAMP( CODI.DESC_COMP_SIZ, CELL & "_p" );						--| pas (octets)
      PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, BASE ) ) & ", " );				--| gabarit du type tableau
      REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
      PUT_LINE( TYPE_INFO_STR( BASE ) & "._GABARIT" );
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CELL & "_g" );
      CODE_INIT_IMPLICITE_TABLEAU( COMP_TYPE, CELL & "_d", CELL & "_l", CELL & "_p", CELL & "_g" );
    end	UN_TABLEAU;
	----------

```

### CODE_POSER_COMPOSANTS_RECORDS — PARCOURIR

**Ancre**

```ada
	if  DECL.TY /= DN_NULL_COMP_DECL  then
	  ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  while  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
	    if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )  then
	      UN_RECORD( ID );
```

**Bloc à insérer après l'ancre**

```ada
	    elsif  CODI.EST_COMPOSANT_DYNAMIQUE( ID )  and then  EST_TABLEAU_DYNAMIQUE( D( SM_OBJ_TYPE, ID ) )  then
	      UN_TABLEAU( ID );								--| lot 54
```


## `expander-expressions.adb`

### CODE_ARRAY_AGGREGATE — tableau de records dynamiques : bornes et pas lus dans le descripteur

**Ancre**

```ada
        or else  NB_DIMENSIONS_DE( TYPE_SPEC ) /= 1
      then
        TROU( "CODE_ARRAY_AGGREGATE tableau de records dynamiques : tranche, non contraint ou multi-dimensions", TYPE_SPEC );
      end if;
      declare
        LVL_S	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
```

**Bloc à remplacer**

```ada
        TLVL	:constant STRING	:= IMAGE( DI( CD_LEVEL, TYPE_SPEC ) );
        DST	:constant STRING	:= "__AGD" & NEW_LABEL;
      begin
        PUT_LINE( "VAR " & DST & ", Q" );
        PUT_LINE( "VAR " & DST & "_F, D" );
        PUT_LINE( "VAR " & DST & "_L, D" );
        PUT_LINE( "VAR " & DST & "_P, Q" );
        PUT_LINE( tab & "SA  " & LVL_S & ", " & DST );						-- @donnees (consommee)
        PUT( tab & "LD" & tab & TLVL & ", " );							-- bornes du TYPE (elaborees)
        REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
        PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & "._FST_1" );
        PUT_LINE( tab & "SD  " & LVL_S & ", " & DST & "_F" );
        PUT( tab & "LD" & tab & TLVL & ", " );
        REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
        PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & "._LST_1" );
        PUT_LINE( tab & "SD  " & LVL_S & ", " & DST & "_L" );
        PUT( tab & "LD" & tab & TLVL & ", " );							-- pas en octets
        REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
        PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & "._COMP_SIZ" );
```

**Bloc à insérer à la place**

```ada
        DST	:constant STRING	:= "__AGD" & NEW_LABEL;
        function	TLVL	return STRING	is						--| lot 54 : un sous-type anonyme de
        begin										--| composant n'a pas de niveau ; lu
	return  IMAGE( DI( CD_LEVEL, TYPE_SPEC ) );						--| seulement sans descripteur
        end	TLVL;
      begin
        PUT_LINE( "VAR " & DST & ", Q" );
        PUT_LINE( "VAR " & DST & "_F, D" );
        PUT_LINE( "VAR " & DST & "_L, D" );
        PUT_LINE( "VAR " & DST & "_P, Q" );
        PUT_LINE( tab & "SA  " & LVL_S & ", " & DST );						-- @donnees (consommee)
        if  DESC_LOC'LENGTH > 0  then								--| lot 54 (c52008b) : composant dynamique
	PUT_LINE( tab & "LID " & LVL_S & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_FST_1 ) );	--| d'un record -- bornes et pas dans le
	PUT_LINE( tab & "SD  " & LVL_S & ", " & DST & "_F" );					--| DESCRIPTEUR de la destination
	PUT_LINE( tab & "LID " & LVL_S & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_LST_1 ) );
	PUT_LINE( tab & "SD  " & LVL_S & ", " & DST & "_L" );
	PUT_LINE( tab & "LID " & LVL_S & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_COMP_SIZ ) );
	DESC_AGG_LEN := 0;									--| un agregat imbrique ne le reprend pas
        else
	PUT( tab & "LD" & tab & TLVL & ", " );							-- bornes du TYPE (elaborees)
	REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
	PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & "._FST_1" );
	PUT_LINE( tab & "SD  " & LVL_S & ", " & DST & "_F" );
	PUT( tab & "LD" & tab & TLVL & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
	PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & "._LST_1" );
	PUT_LINE( tab & "SD  " & LVL_S & ", " & DST & "_L" );
	PUT( tab & "LD" & tab & TLVL & ", " );							-- pas en octets
	REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
	PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & "._COMP_SIZ" );
        end if;
```

