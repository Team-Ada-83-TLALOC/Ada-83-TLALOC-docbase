# Lot 55 — composants dynamiques multidimensionnels (fin de la dette D6)

*29 novembre 2026. À appliquer après le lot 54. Fichiers (LF) : `expander.adb`, `expander-utils.adb`, `expander-declarations.adb`, `expander-declarations-types_decls.adb`, `expander-expressions.adb`, `expander-expressions-attributs.adb`, `expander-expressions-code_indexed.adb`, `expander-expressions-code_record_equality.adb`. Patch : `lot55.patch`. Note `claude/conception_composants_dynamiques_multidim.md`, validée le 29 novembre : (a) et (b).*

- **Descripteur à N dimensions** d'un composant dynamique (option B) : le patron d'un type tableau à N dimensions (dimension intérieure d'abord), suivi de `OFS` ; 8 + 12 N octets. Fonctions `DESC_DIMS`, `DESC_FST (K, N)`, `DESC_LST`, `DESC_SIZ_K`, `DESC_OFS_N`, `DESC_TAILLE_N` dans `UTILS` ; pour N = 1, les déplacements d'avant.
- **Bornes élaborées au type** (lot 34) pour chaque dimension : `__BF_C` / `__BL_C` pour la première, `__BF<K>_C` / `__BL<K>_C` au-delà (`NOM_BORNE_ELABOREE`).
- **`UN_COMPOSANT`** réécrit : bornes et contrôle LRM 3.6.1 par dimension, `SIZ_k` de chaque tranche, `SIZ` total, `OFS`. `MARQUER_LES_REGULIERS` marque aussi les composants réguliers à plusieurs dimensions ; `CHAMPS_REGULIERS` réserve la taille du descripteur.
- **Lecteurs** : `CODE_INDEXED` (`_FST_k`, `_LST_k`, `_SIZ_k` du descripteur), `'FIRST (K)`, `'LAST (K)`, `'LENGTH (K)`, `'RANGE (K)`, égalité de records, remplissage d'un agrégat (`COMPUTE_DYNAMIC_DIMS` : toutes les dimensions).
- **LRM 4.3.1** (c43103b, cas 3 à 5) : `CONTROLE_APPARTENANCE`. Un agrégat tableau valeur d'un composant dynamique dans un **agrégat de record** doit avoir, dimension par dimension, les bornes du descripteur, sans glissement. Les choix sont évalués une fois (`PRE_EVALUER` du lot 53). Les valeurs implicites et les affectations gardent le glissement.
- **c43204e** demandait aussi l'opérande composant inline d'**une** dimension à bornes non ré-émissibles (`ARR11`, `-3 .. 3`). Il prend la voie du lot 53 : info élaborée du sous-type nommé. Avant, PROGRAM_ERROR.

Résultats : T1m et T2 977 → 979 (c43103b, c43204e), 0 perdu, TROU 84 → 82. Point fixe 9 698 792 octets (+48 120). Les mêmes sources compilées par le compilateur du lot 54 et par celui-ci donnent le même T2. Témoins : 96 avec T1 et T2 (nouveau `recdyn2d1`, `temoins_lot55.md`).

Limite connue : pour un record mutable dont un composant 2-D a des bornes énormes, la taille maximale est calculée en bits sur 64 bits. Au-delà, on obtient NUMERIC_ERROR (débordement de `MUL`) au lieu de STORAGE_ERROR.

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### MARQUER_LES_REGULIERS — MARQUER_LISTE : N dimensions

**Ancre**

```ada
	      declare
	        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, T ) );
	        IDX	: TREE;
	        ELEM	: TREE		:= FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, T ) ) );
	      begin
	        POP( IDX_S, IDX );
```

**Bloc à remplacer**

```ada
	        if  IS_EMPTY( IDX_S )								-- 1 dimension (descripteur 1-dim)
		and then  ( CODI.EST_ACCES( ELEM )  or else  ELEM.TY = DN_FLOAT
```

**Bloc à insérer à la place**

```ada
	        if  ( CODI.EST_ACCES( ELEM )  or else  ELEM.TY = DN_FLOAT				-- lot 55 : N dimensions
```

### ELABORER_BORNES — UNE : chaque dimension

**Ancre**

```ada
	ID	: TREE;
	VP	: TREE;
	VAR_S	: SEQ_TYPE;
	VAR_E	: TREE;

		---
```

**Bloc à remplacer**

```ada
	procedure	UNE	( COMP_ID :TREE;  IS_LAST :BOOLEAN;  NOM :STRING )
	is		---
	  IDX_S	: SEQ_TYPE;
	  IDX	: TREE;
	begin
	  if  CODI.BORNE_ELABOREE( COMP_ID, IS_LAST )  then
	    IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, D( SM_OBJ_TYPE, COMP_ID ) ) );
	    POP( IDX_S, IDX );
	    PUT_LINE( "VAR " & NOM & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & ", D" );
	    EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST );
	    PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & NOM & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) );
	  end if;
```

**Bloc à insérer à la place**

```ada
	procedure	UNE	( COMP_ID :TREE;  IS_LAST :BOOLEAN )
	is		---
	  IDX_S	: SEQ_TYPE;
	  IDX	: TREE;
	  K	: NATURAL		:= 0;
	begin
	  if  not CODI.EST_COMPOSANT_DISCR( COMP_ID )  then
	    return;
	  end if;
	  IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, D( SM_OBJ_TYPE, COMP_ID ) ) );
	  while  not IS_EMPTY( IDX_S )  loop							--| lot 55 : chaque dimension
	    POP( IDX_S, IDX );
	    K := K + 1;
	    if  CODI.BORNE_ELABOREE( COMP_ID, IS_LAST, K )  then
	      PUT_LINE( "VAR " & CODI.NOM_BORNE_ELABOREE( COMP_ID, IS_LAST, K ) & ", D" );
	      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST );
	      PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & CODI.NOM_BORNE_ELABOREE( COMP_ID, IS_LAST, K ) );
	    end if;
	  end loop;
```

### ELABORER_BORNES — appels de UNE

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
	      UNE( ID, FALSE, "__BF_" );
	      UNE( ID, TRUE,  "__BL_" );
```

**Bloc à insérer à la place**

```ada
	      UNE( ID, FALSE );
	      UNE( ID, TRUE );
```

### CHAMPS_REGULIERS — descripteur à N dimensions

**Ancre**

```ada
	        COMP_TYPE_STR	:constant STRING	:= '_'  & PRINT_NAME( D( LX_SYMREP, COMP_TYPE_NAME ) );
	        COMP_ID_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
	        COMP_SIZE		: NATURAL;

	      begin
	        if  IS_STATIC  and then  CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
```

**Bloc à remplacer**

```ada
		--| Option B : DESCRIPTEUR dans la partie statique (aligne sur 4).
		declare
		  IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, COMP_TYPE ) );
		  IDX	: TREE;
		begin
		  POP( IDX_S, IDX );
		  if  not IS_EMPTY( IDX_S )  then
		    CODI.TROU( "CODE_RECORD_DECL composant dynamique multi-dimensions (descripteur 1-dim)", COMP_TYPE );
		  end if;
		end;
		PUT_LINE( "STATOFS " & COMP_ID_STR & ',' & INTEGER'IMAGE( CODI.DESC_TAILLE ) & ", 4" );
		STATIC_SIZE := ( ( STATIC_SIZE + 31 ) / 32 ) * 32
			   + CODI.DESC_TAILLE * CODI.STORAGE_UNIT;
```

**Bloc à insérer à la place**

```ada
		--| Option B : DESCRIPTEUR dans la partie statique (aligne sur 4) ; lot 55 :
		--| N dimensions, disposition d'un patron de type tableau suivie de OFS.
		PUT_LINE( "STATOFS " & COMP_ID_STR & ',' & INTEGER'IMAGE( CODI.DESC_TAILLE_N( CODI.DESC_DIMS( COMP_ID ) ) ) & ", 4" );
		STATIC_SIZE := ( ( STATIC_SIZE + 31 ) / 32 ) * 32
			   + CODI.DESC_TAILLE_N( CODI.DESC_DIMS( COMP_ID ) ) * CODI.STORAGE_UNIT;
```


## `expander-declarations.adb`

### CODE_INIT_DESCRIPTEURS — BORNE_DISCR_OU_TYPE (dimension K)

**Ancre**

```ada
      REGIONS_PATH( COMP_ID );
      PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '+' & IMAGE( CHAMP ) );
    end	DEPUIS_OBJET;
	------------

		-------------------
```

**Bloc à remplacer**

```ada
    procedure	BORNE_DISCR_OU_TYPE	( COMP_ID, IDX :TREE;  IS_LAST :BOOLEAN )
    is		-------------------
	-- Lot 34 : borne evaluee au type (cellule __BF_ / __BL_ du record qui porte la
	-- disposition : un derive lit celle de son parent), sinon dans l'objet courant.
      R		: TREE		:= RACINE_DISPOSITION( BASE_REC );
    begin
      if  CODI.BORNE_ELABOREE( COMP_ID, IS_LAST )  then
	PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, R ) ) & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, R ) );
	if  IS_LAST  then
	  PUT( TYPE_INFO_STR( R ) & ".__BL_" );
	else
	  PUT( TYPE_INFO_STR( R ) & ".__BF_" );
	end if;
	PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) );
      else
	EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST );
      end if;
    end	BORNE_DISCR_OU_TYPE;
	-------------------

		------------
    procedure	UN_COMPOSANT	( COMP_ID :TREE )
    is		------------
      COMP_TYPE		: TREE		:= D( SM_OBJ_TYPE, COMP_ID );
      IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, COMP_TYPE ) );
      IDX			: TREE;
```

**Bloc à insérer à la place**

```ada
    procedure	BORNE_DISCR_OU_TYPE	( COMP_ID, IDX :TREE;  IS_LAST :BOOLEAN;  K :NATURAL := 1 )
    is		-------------------
	-- Lot 34 : borne evaluee au type (cellule __BF_ / __BL_ du record qui porte la
	-- disposition : un derive lit celle de son parent), sinon dans l'objet courant.
	-- Lot 55 : dimension K (__BF<K>_ / __BL<K>_ au-dela de la premiere).
      R		: TREE		:= RACINE_DISPOSITION( BASE_REC );
    begin
      if  CODI.BORNE_ELABOREE( COMP_ID, IS_LAST, K )  then
	PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, R ) ) & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, R ) );
	PUT_LINE( TYPE_INFO_STR( R ) & "." & CODI.NOM_BORNE_ELABOREE( COMP_ID, IS_LAST, K ) );
      else
	EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST );
      end if;
    end	BORNE_DISCR_OU_TYPE;
	-------------------

		------------
    procedure	UN_COMPOSANT	( COMP_ID :TREE )
    is		------------
	-- Lot 55 : N dimensions -- descripteur a la disposition d'un patron de type
	-- tableau (CODI.DESC_FST, DESC_LST, DESC_SIZ_K), suivi de OFS.
      COMP_TYPE		: TREE		:= D( SM_OBJ_TYPE, COMP_ID );
      IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, COMP_TYPE ) );
      IDX			: TREE;
      IDX_B_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_S, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, COMP_TYPE ) ) ) );
      IDX_B		: TREE;
      N			: NATURAL		:= CODI.DESC_DIMS( COMP_ID );
```

### CODE_INIT_DESCRIPTEURS — UN_COMPOSANT (réécrit pour N dimensions)

**Ancre**

```ada
	else
	  PUT_LINE( tab & "LI" & tab & IMAGE( ELEM_BITS ) );
	end if;
      end	PAS_BITS;
		--------

```

**Bloc à remplacer**

```ada
    begin
      POP( IDX_S, IDX );									-- 1-dim (multi : TROU a la declaration)

      if  ELEM_DYN  then
        if  not CODI.EST_COMPOSANT_DISCR( COMP_ID )  then
	CODI.TROU( "CODE_INIT_DESCRIPTEURS composant regulier de records dynamiques", COMP_ID );
        end if;
      elsif  CODI.EST_ACCES( ELEM )  or else  ELEM.TY = DN_FLOAT  then				-- convention octet (COMP_SIZE_BITS)
        ELEM_BITS := CODI.ADDR_SIZE * CODI.STORAGE_UNIT;
      elsif  D( CD_IMPL_SIZE, ELEM ) /= TREE_VOID  then
        ELEM_BITS := ( ( DI( CD_IMPL_SIZE, ELEM ) + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) * CODI.STORAGE_UNIT;
      else
        CODI.TROU( "CODE_INIT_DESCRIPTEURS element de taille non statique", ELEM );
      end if;

      if  CODI.EST_COMPOSANT_REGULIER( COMP_ID )  then
	-- Composant REGULIER : bornes elaborees UNE fois au type -- patron du
	-- sous-type nomme, ou bloc local _<comp>__type du type record.
        declare
	NOM	: TREE		:= D( XD_SOURCE_NAME, COMP_TYPE );
	NIVEAU	:constant STRING	:= IMAGE( DI( CD_LEVEL, COMP_TYPE ) );

	procedure	BORNE	( CHAMP :STRING )
	is
	begin
	  PUT( tab & "LD" & tab & NIVEAU & ", " );
	  if  NOM /= TREE_VOID  and then  ( NOM.TY = DN_SUBTYPE_ID  or else  NOM.TY = DN_TYPE_ID )
	    and then  D( SM_TYPE_SPEC, NOM ) = COMP_TYPE
	  then
	    REGIONS_PATH( NOM );
	    PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, NOM ) ) & "." & CHAMP );
	  else
	    declare
	      R	: TREE	:= BASE_REC;
	    begin
	      while  R.TY = DN_CONSTRAINED_RECORD  loop
	        R := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, R ) );
	      end loop;
	      REGIONS_PATH( D( XD_SOURCE_NAME, R ) );
	      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, R ) ) ) & "._"
		        & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & "__type." & CHAMP );
	    end;
	  end if;
	end	BORNE;

        begin
	BORNE( "_FST_1" );
	DANS_OBJET( COMP_ID, CODI.DESC_FST_1 );
	BORNE( "_LST_1" );
	DANS_OBJET( COMP_ID, CODI.DESC_LST_1 );
        end;
      else
      -- FST_1, LST_1 : bornes evaluees dans l'objet courant ; une borne sans
      -- discriminant est celle evaluee au type (lot 34)
      BORNE_DISCR_OU_TYPE( COMP_ID, IDX, IS_LAST => FALSE );
      DANS_OBJET( COMP_ID, CODI.DESC_FST_1 );
      BORNE_DISCR_OU_TYPE( COMP_ID, IDX, IS_LAST => TRUE );
      DANS_OBJET( COMP_ID, CODI.DESC_LST_1 );
      end if;

      -- LRM 3.6.1 : intervalle NON VIDE -> bornes dans le sous-type d'indice
      -- du type tableau de base, sinon CONSTRAINT_ERROR
      if  BORNER_COURANT  then
        declare
	VIDE	:constant STRING	:= LABEL_STR( NEW_LABEL );
	OK_F	:constant STRING	:= LABEL_STR( NEW_LABEL );
	OK_L	:constant STRING	:= LABEL_STR( NEW_LABEL );
	IDX_B_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, COMP_TYPE ) ) ) );
	IDX_B	: TREE;
        begin
	POP( IDX_B_S, IDX_B );
	DEPUIS_OBJET( COMP_ID, CODI.DESC_LST_1 );
	DEPUIS_OBJET( COMP_ID, CODI.DESC_FST_1 );
	PUT_LINE( tab & "CLT" );							-- LST < FST : vide
	PUT_LINE( tab & "BT" & tab & VIDE );
	DEPUIS_OBJET( COMP_ID, CODI.DESC_FST_1 );
	CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => FALSE );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BF" & tab & OK_F );
	CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => FALSE );				-- FST := INDEX'FIRST
	DANS_OBJET( COMP_ID, CODI.DESC_FST_1 );
	PUT_LINE( OK_F & ':' );
	DEPUIS_OBJET( COMP_ID, CODI.DESC_LST_1 );
	CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => TRUE );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BF" & tab & OK_L );
	CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => TRUE );				-- LST := INDEX'LAST
	DANS_OBJET( COMP_ID, CODI.DESC_LST_1 );
	PUT_LINE( OK_L & ':' );
	PUT_LINE( VIDE & ':' );
        end;

      elsif  CODI.CHECKS_ENABLED  then
        declare
	VIDE	:constant STRING	:= LABEL_STR( NEW_LABEL );
	IDX_B_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, COMP_TYPE ) ) ) );
	IDX_B	: TREE;
        begin
	POP( IDX_B_S, IDX_B );
	DEPUIS_OBJET( COMP_ID, CODI.DESC_LST_1 );
	DEPUIS_OBJET( COMP_ID, CODI.DESC_FST_1 );
	PUT_LINE( tab & "CLT" );							-- LST < FST : vide
	PUT_LINE( tab & "BT" & tab & VIDE );
	DEPUIS_OBJET( COMP_ID, CODI.DESC_FST_1 );
	CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => FALSE );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	DEPUIS_OBJET( COMP_ID, CODI.DESC_LST_1 );
	CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => TRUE );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( VIDE & ':' );
        end;
      end if;

      -- COMP_SIZ (bits)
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
      PUT_LINE( tab & "MUL" );
```

**Bloc à insérer à la place**

```ada
		-----------
      procedure	BORNES_DIM	( K :NATURAL )
      is	-----------
	-- bornes de la dimension K dans le descripteur, puis controle LRM 3.6.1
	FST	:constant NATURAL	:= CODI.DESC_FST( K, N );
	LST	:constant NATURAL	:= CODI.DESC_LST( K, N );
	KS	:constant STRING	:= IMAGE( K );
      begin
	if  CODI.EST_COMPOSANT_REGULIER( COMP_ID )  then
	-- Composant REGULIER : bornes elaborees UNE fois au type -- patron du
	-- sous-type nomme, ou bloc local _<comp>__type du type record.
	  declare
	    NOM	: TREE		:= D( XD_SOURCE_NAME, COMP_TYPE );
	    NIVEAU	:constant STRING	:= IMAGE( DI( CD_LEVEL, COMP_TYPE ) );

	    procedure	BORNE	( CHAMP :STRING )
	    is
	    begin
	      PUT( tab & "LD" & tab & NIVEAU & ", " );
	      if  NOM /= TREE_VOID  and then  ( NOM.TY = DN_SUBTYPE_ID  or else  NOM.TY = DN_TYPE_ID )
	        and then  D( SM_TYPE_SPEC, NOM ) = COMP_TYPE
	      then
	        REGIONS_PATH( NOM );
	        PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, NOM ) ) & "." & CHAMP );
	      else
	        declare
		R	: TREE	:= BASE_REC;
	        begin
		while  R.TY = DN_CONSTRAINED_RECORD  loop
		  R := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, R ) );
		end loop;
		REGIONS_PATH( D( XD_SOURCE_NAME, R ) );
		PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, R ) ) ) & "._"
		          & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & "__type." & CHAMP );
	        end;
	      end if;
	    end	BORNE;

	  begin
	    BORNE( "_FST_" & KS );
	    DANS_OBJET( COMP_ID, FST );
	    BORNE( "_LST_" & KS );
	    DANS_OBJET( COMP_ID, LST );
	  end;
	else
	-- bornes evaluees dans l'objet courant ; une borne sans discriminant est celle
	-- evaluee au type (lot 34)
	  BORNE_DISCR_OU_TYPE( COMP_ID, IDX, IS_LAST => FALSE, K => K );
	  DANS_OBJET( COMP_ID, FST );
	  BORNE_DISCR_OU_TYPE( COMP_ID, IDX, IS_LAST => TRUE, K => K );
	  DANS_OBJET( COMP_ID, LST );
	end if;

	-- LRM 3.6.1 : intervalle NON VIDE -> bornes dans le sous-type d'indice
	-- du type tableau de base, sinon CONSTRAINT_ERROR
	if  BORNER_COURANT  then
	  declare
	    VIDE	:constant STRING	:= LABEL_STR( NEW_LABEL );
	    OK_F	:constant STRING	:= LABEL_STR( NEW_LABEL );
	    OK_L	:constant STRING	:= LABEL_STR( NEW_LABEL );
	  begin
	    DEPUIS_OBJET( COMP_ID, LST );
	    DEPUIS_OBJET( COMP_ID, FST );
	    PUT_LINE( tab & "CLT" );							-- LST < FST : vide
	    PUT_LINE( tab & "BT" & tab & VIDE );
	    DEPUIS_OBJET( COMP_ID, FST );
	    CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => FALSE );
	    PUT_LINE( tab & "CLT" );
	    PUT_LINE( tab & "BF" & tab & OK_F );
	    CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => FALSE );				-- FST := INDEX'FIRST
	    DANS_OBJET( COMP_ID, FST );
	    PUT_LINE( OK_F & ':' );
	    DEPUIS_OBJET( COMP_ID, LST );
	    CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => TRUE );
	    PUT_LINE( tab & "CGT" );
	    PUT_LINE( tab & "BF" & tab & OK_L );
	    CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => TRUE );				-- LST := INDEX'LAST
	    DANS_OBJET( COMP_ID, LST );
	    PUT_LINE( OK_L & ':' );
	    PUT_LINE( VIDE & ':' );
	  end;

	elsif  CODI.CHECKS_ENABLED  then
	  declare
	    VIDE	:constant STRING	:= LABEL_STR( NEW_LABEL );
	  begin
	    DEPUIS_OBJET( COMP_ID, LST );
	    DEPUIS_OBJET( COMP_ID, FST );
	    PUT_LINE( tab & "CLT" );							-- LST < FST : vide
	    PUT_LINE( tab & "BT" & tab & VIDE );
	    DEPUIS_OBJET( COMP_ID, FST );
	    CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => FALSE );
	    PUT_LINE( tab & "CLT" );
	    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	    DEPUIS_OBJET( COMP_ID, LST );
	    CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => TRUE );
	    PUT_LINE( tab & "CGT" );
	    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	    PUT_LINE( VIDE & ':' );
	  end;
	end if;
      end	BORNES_DIM;
		----------

    begin
      if  ELEM_DYN  then
        if  not CODI.EST_COMPOSANT_DISCR( COMP_ID )  or else  N /= 1  then
	CODI.TROU( "CODE_INIT_DESCRIPTEURS composant regulier ou multidimensionnel de records dynamiques", COMP_ID );
        end if;
      elsif  CODI.EST_ACCES( ELEM )  or else  ELEM.TY = DN_FLOAT  then				-- convention octet (COMP_SIZE_BITS)
        ELEM_BITS := CODI.ADDR_SIZE * CODI.STORAGE_UNIT;
      elsif  D( CD_IMPL_SIZE, ELEM ) /= TREE_VOID  then
        ELEM_BITS := ( ( DI( CD_IMPL_SIZE, ELEM ) + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) * CODI.STORAGE_UNIT;
      else
        CODI.TROU( "CODE_INIT_DESCRIPTEURS element de taille non statique", ELEM );
      end if;

      for  K  in  1 .. N  loop								--| lot 55 : chaque dimension
        POP( IDX_S, IDX );
        POP( IDX_B_S, IDX_B );
        BORNES_DIM( K );
      end loop;

      -- COMP_SIZ (bits)
      PAS_BITS;
      DANS_OBJET( COMP_ID, CODI.DESC_COMP_SIZ );

      -- tailles (bits), de la dimension interieure vers l'exterieure : SIZ_K (K < N)
      -- = taille d'une tranche, pas de l'indice K ; SIZ = taille totale
      PAS_BITS;
      for  K  in reverse  1 .. N  loop
        if  K < N  then
	PUT_LINE( tab & "DUP" );
	DANS_OBJET( COMP_ID, CODI.DESC_SIZ_K( K, N ) );
        end if;
        DEPUIS_OBJET( COMP_ID, CODI.DESC_LST( K, N ) );
        DEPUIS_OBJET( COMP_ID, CODI.DESC_FST( K, N ) );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "INC" );
        PUT_LINE( tab & "CLAMP0" );
        PUT_LINE( tab & "MUL" );
      end loop;
      PUT_LINE( tab & "DUP" );
      DANS_OBJET( COMP_ID, CODI.DESC_SIZ );

      -- OFS = deplacement courant
      PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );
      DANS_OBJET( COMP_ID, CODI.DESC_OFS_N( N ) );

      -- deplacement courant += aligne8( COUNT * octets par element )
      -- (au-dela de LIMITE_COMPOSANT : STORAGE_ERROR, LRM 11.1 -- calcul en
      -- 64 bits, avant toute troncature des champs D)
      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );				--| lot 55 : taille totale (bits) -> octets
      PUT_LINE( tab & "DIV" );
```


## `expander-expressions-attributs.adb`

### CODE_FIRST_LAST — composant dynamique, dimension K

**Ancre**

```ada
	end if;
        end;
        return;
      end if;

      if  CODI.EST_SELECTION_DYNAMIQUE( RAW_PREFIX )  then					--| option B : borne lue dans le descripteur
```

**Bloc à remplacer**

```ada
        CODE_SELECTED( RAW_PREFIX, IS_SOURCE => FALSE );					--| de l'objet
        if  IS_LAST  then
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_LST_1 ) );
        else
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_FST_1 ) );
        end if;
```

**Bloc à insérer à la place**

```ada
        declare										--| de l'objet ; lot 55 : dimension K
	CID	: TREE		:= D( SM_DEFN, D( AS_DESIGNATOR, RAW_PREFIX ) );
	K	: INTEGER		:= 1;
        begin
	if  D( AS_EXP, ATTRIBUTE ) /= TREE_VOID  then
	  K := DI( SM_VALUE, D( AS_EXP, ATTRIBUTE ) );
	end if;
	CODE_SELECTED( RAW_PREFIX, IS_SOURCE => FALSE );
	if  IS_LAST  then
	  PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_LST( K, CODI.DESC_DIMS( CID ) ) ) );
	else
	  PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_FST( K, CODI.DESC_DIMS( CID ) ) ) );
	end if;
        end;
```

### CODE_LENGTH — composant dynamique, dimension K

**Ancre**

```ada
      end if;

      if  CODI.EST_SELECTION_DYNAMIQUE( RAW_PREFIX )  then					--| option B : LST - FST + 1 du descripteur
        declare
	DESC	:constant STRING	:= "__DESC" & NEW_LABEL;
	LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
```

**Bloc à remplacer**

```ada
        begin
	PUT_LINE( "VAR " & DESC & ", Q" );
	CODE_SELECTED( RAW_PREFIX, IS_SOURCE => FALSE );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & DESC );
	PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_LST_1 ) );
	PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_FST_1 ) );
```

**Bloc à insérer à la place**

```ada
	CID	: TREE		:= D( SM_DEFN, D( AS_DESIGNATOR, RAW_PREFIX ) );		--| lot 55 : dimension K
	K	: INTEGER		:= 1;
        begin
	if  D( AS_EXP, ATTRIBUTE ) /= TREE_VOID  then
	  K := DI( SM_VALUE, D( AS_EXP, ATTRIBUTE ) );
	end if;
	PUT_LINE( "VAR " & DESC & ", Q" );
	CODE_SELECTED( RAW_PREFIX, IS_SOURCE => FALSE );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & DESC );
	PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_LST( K, CODI.DESC_DIMS( CID ) ) ) );
	PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_FST( K, CODI.DESC_DIMS( CID ) ) ) );
```


## `expander-expressions-code_indexed.adb`

### CODE_INDEXED — déclaration de DESC_N

**Ancre**

```ada
  procedure			CODE_INDEXED	( INDEXED :TREE )
  is				------------

    NAME		: TREE	:= D( AS_NAME, INDEXED );
    DESC_DYN	: LABEL_TYPE	:= 0;						--| option B : /= 0 -> R.A(N), A composant dynamique,
											--| @descripteur dans la variable __DESC<n>
```

**Bloc à insérer après l'ancre**

```ada
    DESC_N	: NATURAL		:= 1;						--| lot 55 : dimensions de ce composant
```

### CODE_INDEXED — DESC_N du composant sélecté

**Ancre**

```ada
	CODE_SELECTED( NAME, IS_SOURCE=> FALSE );
	if  CODI.EST_COMPOSANT_DYNAMIQUE( D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ) )  then
			--| Option B : CODE_SELECTED a empile l'@descripteur (place du
			--| composant dans la partie statique) ; on le garde pour les bornes
			--| (PUT_INFO_DIRECT) et on empile l'@donnees.
	  DESC_DYN := NEW_LABEL;
```

**Bloc à insérer après l'ancre**

```ada
	  DESC_N := CODI.DESC_DIMS( D( SM_DEFN, D( AS_DESIGNATOR, NAME ) ) );
```

### CODE_INDEXED — PUT_INFO_DIRECT : champs du descripteur à N dimensions

**Ancre**

```ada
      -- du record par CODE_RECORD_TYPE_DECL ; REGIONS_PATH d'un DN_COMPONENT_ID
      -- fournit le prefixe ..._<RECORD>. (meme idiome que le LIVA de
      -- CODE_SELECTED).  Type/sous-type NOMME : chemin historique inchange.
      begin
	if  DESC_DYN /= 0  then								--| option B : bornes dans le descripteur de l'objet
	  PUT( tab & "LID" & tab & IMAGE( CODI.CUR_LEVEL ) & ", __DESC" & LABEL_STR( DESC_DYN ) & "," );
```

**Bloc à remplacer**

```ada
	  if     FIELD = "._FST_1"     then  PUT( INTEGER'IMAGE( CODI.DESC_FST_1 ) );
	  elsif  FIELD = "._LST_1"     then  PUT( INTEGER'IMAGE( CODI.DESC_LST_1 ) );
	  elsif  FIELD = "._COMP_SIZ"  then  PUT( INTEGER'IMAGE( CODI.DESC_COMP_SIZ ) );
```

**Bloc à insérer à la place**

```ada
	  if  FIELD = "._COMP_SIZ"  then
	    PUT( INTEGER'IMAGE( CODI.DESC_COMP_SIZ ) );
	  elsif  FIELD'LENGTH = 7  and then  FIELD( FIELD'FIRST + 5 ) = '_'				--| lot 55 : ._FST_k, ._LST_k,
	    and then  FIELD( FIELD'LAST ) in '1' .. '8'							--| ._SIZ_k (N dimensions)
	  then
	    declare
	      K	:constant NATURAL	:= CHARACTER'POS( FIELD( FIELD'LAST ) ) - CHARACTER'POS( '0' );
	      CH	:constant STRING	:= FIELD( FIELD'FIRST .. FIELD'FIRST + 4 );
	    begin
	      if     CH = "._FST"  then  PUT( INTEGER'IMAGE( CODI.DESC_FST( K, DESC_N ) ) );
	      elsif  CH = "._LST"  then  PUT( INTEGER'IMAGE( CODI.DESC_LST( K, DESC_N ) ) );
	      elsif  CH = "._SIZ"  then  PUT( INTEGER'IMAGE( CODI.DESC_SIZ_K( K, DESC_N ) ) );
	      else   TROU( "CODE_INDEXED composant dynamique : champ " & FIELD );
	      end if;
	    end;
```


## `expander-expressions-code_record_equality.adb`

### CODE_RECORD_EQUALITY — CMP_CHAMP : OFS à N dimensions

**Ancre**

```ada
	  F_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
	  F_TYPE  : TREE		:= FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
	begin
	  if  CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
	    PUT_LINE( tab & "LA  " & LVL & ", " & A_VAR );					-- @A + OFS(A)
	    PUT( tab & "LID" & tab & LVL & ", " & A_VAR & ", " );  PATH_FIELD( F_STR );
```

**Bloc à remplacer**

```ada
	    PUT_LINE( '+' & IMAGE( CODI.DESC_OFS ) );
	    PUT_LINE( tab & "ADD" );
	    PUT( tab & "LID" & tab & LVL & ", " & A_VAR & ", " );  PATH_FIELD( F_STR );		-- LEN = SIZ(A) / 8
	    PUT_LINE( '+' & IMAGE( CODI.DESC_SIZ ) );
	    PUT_LINE( tab & "LI" & tab & "3" );
	    PUT_LINE( tab & "SAR" );
	    PUT_LINE( tab & "LA  " & LVL & ", " & B_VAR );					-- @B + OFS(B)
	    PUT( tab & "LID" & tab & LVL & ", " & B_VAR & ", " );  PATH_FIELD( F_STR );
	    PUT_LINE( '+' & IMAGE( CODI.DESC_OFS ) );
```

**Bloc à insérer à la place**

```ada
	    PUT_LINE( '+' & IMAGE( CODI.DESC_OFS_N( CODI.DESC_DIMS( COMP_ID ) ) ) );			--| lot 55 : N dimensions
	    PUT_LINE( tab & "ADD" );
	    PUT( tab & "LID" & tab & LVL & ", " & A_VAR & ", " );  PATH_FIELD( F_STR );		-- LEN = SIZ(A) / 8
	    PUT_LINE( '+' & IMAGE( CODI.DESC_SIZ ) );
	    PUT_LINE( tab & "LI" & tab & "3" );
	    PUT_LINE( tab & "SAR" );
	    PUT_LINE( tab & "LA  " & LVL & ", " & B_VAR );					-- @B + OFS(B)
	    PUT( tab & "LID" & tab & LVL & ", " & B_VAR & ", " );  PATH_FIELD( F_STR );
	    PUT_LINE( '+' & IMAGE( CODI.DESC_OFS_N( CODI.DESC_DIMS( COMP_ID ) ) ) );
```


## `expander-expressions.adb`

### Variables du corps d'EXPRESSIONS : AGG_APPARTENANCE

**Ancre**

```ada
	-- dimension 1 lues dans le DESCRIPTEUR de la destination (variable de
	-- cadre DESC_AGG_VAR, niveau courant) au lieu de reevaluer SM_RANGE --
	-- evaluation unique (LRM 3.7, 3.3.2).  Pose par EMIT_ONE_COMPONENT,
	-- consomme (et efface) a l'entree de CODE_ARRAY_AGGREGATE.
  DESC_AGG_VAR	: STRING( 1 .. 32 );
  DESC_AGG_LEN	: NATURAL		:= 0;
```

**Bloc à insérer après l'ancre**

```ada
  AGG_APPARTENANCE	: BOOLEAN		:= FALSE;										--| lot 55 : agregat composant d'un agregat de
															--| record (LRM 4.3.1) : bornes = celles du
															--| descripteur, sans glissement
```

### CODE_ARRAY_OPERAND — COMPOSANT_MULTIDIM : une dimension à bornes non ré-émissibles

**Ancre**

```ada
	      end if;
	      IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, T ) );
	      if  IS_EMPTY( IDX_S )  then
	        return  FALSE;
	      end if;
	      POP( IDX_S, IDX );
```

**Bloc à remplacer**

```ada
	      return  not IS_EMPTY( IDX_S );
```

**Bloc à insérer à la place**

```ada
	      if  not IS_EMPTY( IDX_S )  then
	        return  TRUE;
	      end if;
	      declare										--| lot 55 : une dimension, bornes non
	        RNG	: TREE	:= D( SM_RANGE, IDX );						--| re-emissibles (-3, variable : c43204e)
		function  RE_EMISSIBLE	( B :TREE )	return BOOLEAN	is
		begin
		  return  B /= TREE_VOID
		    and then  ( B.TY = DN_NUMERIC_LITERAL
			      or else  ( ( B.TY = DN_USED_OBJECT_ID  or else  B.TY = DN_USED_NAME_ID )
				       and then  ( D( SM_DEFN, B ).TY = DN_CONSTANT_ID
						 or else  D( SM_DEFN, B ).TY = DN_NUMBER_ID ) ) );
		end	RE_EMISSIBLE;
	      begin
	        return  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE
		and then  not ( RE_EMISSIBLE( D( AS_EXP1, RNG ) )  and then  RE_EMISSIBLE( D( AS_EXP2, RNG ) ) );
	      end;
```

### CODE_ARRAY_AGGREGATE — constante APPARTENANCE

**Ancre**

```ada
    COMP_BITS	: INTEGER := 0;
    COMP_BYTES	: INTEGER := 0;

    LVL_STR	: constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    ANON  	: constant STRING	:= ANONYMOUS_NAME_AT( AGGREGATE ) & "_aga";
    DESC_LOC	: constant STRING	:= DESC_AGG_VAR( 1 .. DESC_AGG_LEN );					--| contexte consomme ci-dessous
```

**Bloc à insérer après l'ancre**

```ada
    APPARTENANCE : constant BOOLEAN	:= AGG_APPARTENANCE  and then  DESC_AGG_LEN > 0;				--| lot 55 : idem
```

### CODE_ARRAY_AGGREGATE — COMPUTE_DYNAMIC_DIMS : toutes les dimensions du descripteur

**Ancre**

```ada
        if  INFO_LOC'LENGTH > 0  then								--| lot 35 : bornes du bloc info
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._FST_" & IMAGE( I ) );		--| anonyme (operande multidimensionnel)
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & FST_NAME( I ) );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._LST_" & IMAGE( I ) );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & LST_NAME( I ) );
        elsif  DIM_TBL( I ).FST_EXP.TY = DN_RANGE_ATTRIBUTE
```

**Bloc à remplacer**

```ada
	and then  not ( I = 1  and then  DESC_LOC'LENGTH > 0  and then  DST_SLICE_RANGE = TREE_VOID )
        then
	CODE_DISCRETE_RANGE_BOUND( DIM_TBL( I ).FST_EXP, IS_LAST => FALSE );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & FST_NAME( I ) );
	CODE_DISCRETE_RANGE_BOUND( DIM_TBL( I ).LST_EXP, IS_LAST => TRUE );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & LST_NAME( I ) );
        elsif  I = 1  and then  DESC_LOC'LENGTH > 0  and then  DST_SLICE_RANGE = TREE_VOID  then
	PUT_LINE( tab & "LID " & LVL_STR & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_FST_1 ) );	--| bornes du DESCRIPTEUR
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & FST_NAME( I ) );					--| de la destination
	PUT_LINE( tab & "LID " & LVL_STR & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_LST_1 ) );
```

**Bloc à insérer à la place**

```ada
	and then  not ( I <= NB_MULTI  and then  DESC_LOC'LENGTH > 0  and then  DST_SLICE_RANGE = TREE_VOID )
        then
	CODE_DISCRETE_RANGE_BOUND( DIM_TBL( I ).FST_EXP, IS_LAST => FALSE );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & FST_NAME( I ) );
	CODE_DISCRETE_RANGE_BOUND( DIM_TBL( I ).LST_EXP, IS_LAST => TRUE );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & LST_NAME( I ) );
        elsif  I <= NB_MULTI  and then  DESC_LOC'LENGTH > 0  and then  DST_SLICE_RANGE = TREE_VOID  then	--| lot 55 : toutes les dimensions
	PUT_LINE( tab & "LID " & LVL_STR & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_FST( I, NB_MULTI ) ) );	--| bornes du DESCRIPTEUR
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & FST_NAME( I ) );					--| de la destination
	PUT_LINE( tab & "LID " & LVL_STR & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_LST( I, NB_MULTI ) ) );
```

### CODE_ARRAY_AGGREGATE — CONTROLE_APPARTENANCE (nouvelle procédure)

**Ancre**

```ada
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      end if;

    end	EMIT_AGG_AT_DEPTH;
	-----------------

```

**Bloc à insérer après l'ancre**

```ada
			---------------------
    procedure		CONTROLE_APPARTENANCE
    is			---------------------
      -- Lot 55 (LRM 4.3.1, c43103b) : un agregat tableau, valeur d'un composant
      -- dynamique dans un agregat de RECORD, doit APPARTENIR au sous-type du composant :
      -- memes bornes que le descripteur, dimension par dimension, sans glissement
      -- (comme le lot 52 pour un tableau de tableaux).  Choix evalues une fois
      -- (PRE_EVALUER, relus par le remplissage) ; sur la chaine des premiers
      -- sous-agregats, un agregat nomme sans others a pour bornes son choix unique, ou
      -- le min .. max de ses choix statiques.  Positionnel et others : bornes du
      -- contexte, rien a controler ici.
      A		: TREE		:= AGGREGATE;
      SEQ	: SEQ_TYPE;
      ASSOC	: TREE;
      CS	: SEQ_TYPE;
      CH	: TREE;
      UNIQUE	: TREE;
      NB	: NATURAL;
      CONTROLABLE	: BOOLEAN;
      STATIQUE	: BOOLEAN;
      LO, HI	: INTEGER;
      CLO, CHI	: INTEGER;
      OK	: BOOLEAN;
    begin
      PRE_EVALUER( AGGREGATE, 1 );
      for  K  in  1 .. NB_MULTI  loop
        exit when  A = TREE_VOID  or else  A.TY /= DN_AGGREGATE;
        SEQ := LIST( D( SM_NORMALIZED_COMP_S, A ) );
        NB := 0;  CONTROLABLE := TRUE;  STATIQUE := TRUE;  LO := 0;  HI := 0;  UNIQUE := TREE_VOID;
        while  not IS_EMPTY( SEQ )  loop
	POP( SEQ, ASSOC );
	if  ASSOC.TY /= DN_NAMED  then
	  CONTROLABLE := FALSE;
	else
	  CS := LIST( D( AS_CHOICE_S, ASSOC ) );
	  while  not IS_EMPTY( CS )  loop
	    POP( CS, CH );
	    if  CH.TY = DN_CHOICE_OTHERS  then
	      CONTROLABLE := FALSE;
	    else
	      NB := NB + 1;
	      UNIQUE := CH;
	      BORNES_CHOIX( CH, CLO, CHI, OK );
	      if  not OK  then
	        STATIQUE := FALSE;
	      else
	        if  NB = 1  or else  CLO < LO  then  LO := CLO;  end if;
	        if  NB = 1  or else  CHI > HI  then  HI := CHI;  end if;
	      end if;
	    end if;
	  end loop;
	end if;
        end loop;
        if  CONTROLABLE  and then  NB = 1  then
	BORNE_CHOIX( UNIQUE, IS_LAST => FALSE );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( K ) );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	BORNE_CHOIX( UNIQUE, IS_LAST => TRUE );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( K ) );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        elsif  CONTROLABLE  and then  NB > 1  and then  STATIQUE  then
	PUT_LINE( tab & "LI" & tab & IMAGE( LO ) );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( K ) );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( tab & "LI" & tab & IMAGE( HI ) );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( K ) );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
        A := FIRST_NESTED_AGGREGATE( A );
      end loop;
    end	CONTROLE_APPARTENANCE;
	---------------------

```

### CODE_ARRAY_AGGREGATE — entrée : AGG_APPARTENANCE consommé

**Ancre**

```ada
        CODE_AGREGAT_TABLEAU_DYNAMIQUE( AGGREGATE, TYPE_SPEC, DST, DST & "_F", DST & "_L", DST & "_P" );
      end;
      return;
    end if;
    DESC_AGG_LEN := 0;										--| un agregat imbrique ne le reprend pas
    INFO_AGG_LEN := 0;
```

**Bloc à insérer après l'ancre**

```ada
    AGG_APPARTENANCE := FALSE;
```

### CODE_ARRAY_AGGREGATE — appel de CONTROLE_APPARTENANCE

**Ancre**

```ada
    if  COMP_BYTES = 0  then
      COMP_BYTES := 1;
    end if;

    DECLARE_TEMPORARIES;
    COMPUTE_DYNAMIC_DIMS;
```

**Bloc à insérer après l'ancre**

```ada
    if  APPARTENANCE  and then  CODI.CHECKS_ENABLED  then
      CONTROLE_APPARTENANCE;
    end if;
```

### CODE_AGGREGATE — EMIT_ONE_COMPONENT : composant dynamique, AGG_APPARTENANCE

**Ancre**

```ada
	        PUT_LINE( "VAR " & DAG & ", Q" );
	        PUT_LINE( tab & "DUP" );
	        PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & DAG );				-- @descripteur
	        CODI.DESC_VERS_DONNEES( COMP_ID );							-- @donnees
	        DESC_AGG_VAR( 1 .. DAG'LENGTH ) := DAG;
	        DESC_AGG_LEN := DAG'LENGTH;
```

**Bloc à remplacer**

```ada
	        CODI.POSER_REC_COURANT( CODI.CUR_LEVEL, REC_VAR );
	        CODE_AGGREGATE( COMP_EXP, COMP_TYPE );
	        CODI.OTER_REC_COURANT;
	        DESC_AGG_LEN := 0;
```

**Bloc à insérer à la place**

```ada
	        AGG_APPARTENANCE := TRUE;								--| lot 55 (LRM 4.3.1)
	        CODI.POSER_REC_COURANT( CODI.CUR_LEVEL, REC_VAR );
	        CODE_AGGREGATE( COMP_EXP, COMP_TYPE );
	        CODI.OTER_REC_COURANT;
	        DESC_AGG_LEN := 0;
	        AGG_APPARTENANCE := FALSE;
```

### CODE_EXP d'un intervalle — R.A'RANGE (K) d'un composant dynamique

**Ancre**

```ada
	end if;
        end;
        return;
      end if;

      if  CODI.EST_SELECTION_DYNAMIQUE( RAW_PREFIX )  then							--| option B : borne lue dans le descripteur
```

**Bloc à remplacer**

```ada
        CODE_SELECTED( RAW_PREFIX, IS_SOURCE => FALSE );							--| de l'objet (R.A'RANGE)
        if  IS_LAST  then
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_LST_1 ) );
        else
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_FST_1 ) );
```

**Bloc à insérer à la place**

```ada
        CODE_SELECTED( RAW_PREFIX, IS_SOURCE => FALSE );							--| de l'objet (R.A'RANGE (K), lot 55)
        if  IS_LAST  then
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_LST( NUM_DIM, CODI.DESC_DIMS( D( SM_DEFN, D( AS_DESIGNATOR, RAW_PREFIX ) ) ) ) ) );
        else
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_FST( NUM_DIM, CODI.DESC_DIMS( D( SM_DEFN, D( AS_DESIGNATOR, RAW_PREFIX ) ) ) ) ) );
```


## `expander-utils.adb`

### BORNE_ELABOREE — dimension K (signature)

**Ancre**

```ada
    return  EST_COMPOSANT_DISCR( COMP_ID )  or else  EST_COMPOSANT_REGULIER( COMP_ID );
  end	EST_COMPOSANT_DYNAMIQUE;
	-----------------------


		--^^^^^^^^^^^^^^--
```

**Bloc à remplacer**

```ada
  function	  BORNE_ELABOREE	( COMP_ID :TREE;  IS_LAST :BOOLEAN )	return BOOLEAN
```

**Bloc à insérer à la place**

```ada
  function	  BORNE_ELABOREE	( COMP_ID :TREE;  IS_LAST :BOOLEAN;  K :NATURAL := 1 )	return BOOLEAN
```

### BORNE_ELABOREE — dimension K ; nouvelles fonctions NOM_BORNE_ELABOREE, DESC_DIMS, DESC_FST, DESC_LST, DESC_SIZ_K, DESC_OFS_N, DESC_TAILLE_N

**Ancre**

```ada
  begin
    if  not EST_COMPOSANT_DISCR( COMP_ID )  then
      return  FALSE;
    end if;
    T := D( SM_OBJ_TYPE, COMP_ID );
    IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, T ) );
```

**Bloc à remplacer**

```ada
    POP( IDX_S, IDX );
    RNG := D( SM_RANGE, IDX );
    if  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE  then
      return  FALSE;
    end if;
    if  IS_LAST  then  EXP := D( AS_EXP2, RNG );  else  EXP := D( AS_EXP1, RNG );  end if;
    return  EXP.TY /= DN_NUMERIC_LITERAL  and then  not CONTIENT_DISCRIMINANT( EXP );

  end	BORNE_ELABOREE;
	--------------


```

**Bloc à insérer à la place**

```ada
    for  J  in  1 .. K  loop									--| lot 55 : dimension K
      POP( IDX_S, IDX );
    end loop;
    RNG := D( SM_RANGE, IDX );
    if  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE  then
      return  FALSE;
    end if;
    if  IS_LAST  then  EXP := D( AS_EXP2, RNG );  else  EXP := D( AS_EXP1, RNG );  end if;
    return  EXP.TY /= DN_NUMERIC_LITERAL  and then  not CONTIENT_DISCRIMINANT( EXP );

  end	BORNE_ELABOREE;
	--------------


		--^^^^^^^^^^^^^^^^^^--
  function	  NOM_BORNE_ELABOREE	( COMP_ID :TREE;  IS_LAST :BOOLEAN;  K :NATURAL := 1 )	return STRING
  is		------------------
	-- Lot 55 : cellule de la borne elaboree au type -- __BF_C / __BL_C pour la
	-- dimension 1 (noms du lot 34), __BF<K>_C / __BL<K>_C au-dela.
    C		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
    KS		:constant STRING	:= INTEGER'IMAGE( K );
  begin
    if  K = 1  and then  IS_LAST  then
      return  "__BL_" & C;
    elsif  K = 1  then
      return  "__BF_" & C;
    elsif  IS_LAST  then
      return  "__BL" & KS( 2 .. KS'LAST ) & '_' & C;
    end if;
    return  "__BF" & KS( 2 .. KS'LAST ) & '_' & C;
  end	NOM_BORNE_ELABOREE;
	------------------


		--^^^^^^^^^--
  function	  DESC_DIMS	( COMP_ID :TREE )	return NATURAL
  is		---------
	-- Lot 55 : nombre de dimensions du sous-type tableau d'un composant dynamique.
    IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, D( SM_OBJ_TYPE, COMP_ID ) ) );
    IDX		: TREE;
    N		: NATURAL		:= 0;
  begin
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      N := N + 1;
    end loop;
    return  N;
  end	DESC_DIMS;
	---------

		--^^^^^^^^--
  function	  DESC_FST	( K, N :NATURAL )	return NATURAL
  is		--------
	-- Lot 55 : descripteur a N dimensions = patron d'un type tableau a N dimensions
	-- (SIZ | COMP_SIZ | FST_N | LST_N | SIZ_(N-1) | FST_(N-1) | LST_(N-1) | ... |
	-- SIZ_1 | FST_1 | LST_1) suivi de OFS ; 8 + 12 N octets (20 pour N = 1).
  begin
    if  K = N  then
      return  DESC_FST_1;
    end if;
    return  16 + 12 * ( N - 1 - K ) + 4;
  end	DESC_FST;
	--------

		--^^^^^^^^--
  function	  DESC_LST	( K, N :NATURAL )	return NATURAL
  is		--------
  begin
    return  DESC_FST( K, N ) + 4;
  end	DESC_LST;
	--------

		--^^^^^^^^^^--
  function	  DESC_SIZ_K	( K, N :NATURAL )	return NATURAL
  is		----------
	-- Lot 55 : taille (bits) d'une tranche de la dimension K < N.
  begin
    return  16 + 12 * ( N - 1 - K );
  end	DESC_SIZ_K;
	----------

		--^^^^^^^^^^--
  function	  DESC_OFS_N	( N :NATURAL )	return NATURAL
  is		----------
  begin
    return  DESC_OFS + 12 * ( N - 1 );
  end	DESC_OFS_N;
	----------

		--^^^^^^^^^^^^^--
  function	  DESC_TAILLE_N	( N :NATURAL )	return NATURAL
  is		-------------
  begin
    return  DESC_TAILLE + 12 * ( N - 1 );
  end	DESC_TAILLE_N;
	-------------


```

### DESC_VERS_DONNEES — OFS à N dimensions

**Ancre**

```ada
  procedure	  DESC_VERS_DONNEES	( COMP_ID :TREE )
  is		---------------------
	-- @desc = objet + COMP ; donnees = objet + [@desc + OFS]
	--	  = @desc + [@desc + OFS] - COMP		(aucune reevaluation du prefixe)
  begin
    PUT_LINE( tab & "DUP" );
```

**Bloc à remplacer**

```ada
    PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( DESC_OFS ) );
```

**Bloc à insérer à la place**

```ada
    PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( DESC_OFS_N( DESC_DIMS( COMP_ID ) ) ) );	--| lot 55
```


## `expander.adb`

### Spécification d'UTILS — nouvelles fonctions

**Ancre**

```ada
    function  CONTIENT_DISCRIMINANT	( EXP :TREE )			return BOOLEAN;			--| EXP reference un discriminant (bornes, LRM 3.7.1)
    function  MARQUE_ALIGNEMENT	( T :TREE )			return INTEGER;			--| CD_ALIGNMENT si pose (entier), sinon -1
    function  EST_COMPOSANT_DISCR	( COMP_ID :TREE )			return BOOLEAN;			--| bornes dependant d'un discriminant
    function  EST_COMPOSANT_REGULIER	( COMP_ID :TREE )			return BOOLEAN;			--| bornes non statiques elaborees au TYPE (marque)
    function  EST_COMPOSANT_DYNAMIQUE	( COMP_ID :TREE )			return BOOLEAN;			--| composant tableau contraint par un discriminant
    function  EST_RECORD_DYNAMIQUE	( REC_TYPE :TREE )			return BOOLEAN;			--| record (vue quelconque) a composant(s) dynamique(s)
```

**Bloc à remplacer**

```ada
    function  BORNE_ELABOREE		( COMP_ID :TREE;  IS_LAST :BOOLEAN )	return BOOLEAN;			--| lot 34 : borne d'un composant dependant d'un
```

**Bloc à insérer à la place**

```ada
    function  BORNE_ELABOREE		( COMP_ID :TREE;  IS_LAST :BOOLEAN;  K :NATURAL := 1 )	return BOOLEAN;	--| lot 34 : borne d'un composant dependant d'un
    function  NOM_BORNE_ELABOREE	( COMP_ID :TREE;  IS_LAST :BOOLEAN;  K :NATURAL := 1 )	return STRING;	--| lot 55 : __BF_C, __BL_C (dimension 1), __BF2_C...
    function  DESC_DIMS		( COMP_ID :TREE )			return NATURAL;			--| lot 55 : dimensions d'un composant dynamique
    function  DESC_FST		( K, N :NATURAL )			return NATURAL;			--| lot 55 : deplacements dans un descripteur a N
    function  DESC_LST		( K, N :NATURAL )			return NATURAL;			--| dimensions (disposition d'un patron de type
    function  DESC_SIZ_K		( K, N :NATURAL )			return NATURAL;			--| tableau, dimension interieure d'abord, puis
    function  DESC_OFS_N		( N :NATURAL )				return NATURAL;			--| OFS) ; N = 1 : constantes DESC_* ci-dessous
    function  DESC_TAILLE_N		( N :NATURAL )				return NATURAL;
```

