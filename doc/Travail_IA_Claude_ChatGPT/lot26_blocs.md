# Lot 26 — valeurs implicites des composants de tableaux

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).

Trois fichiers : `src/expander/expander.adb` (spécification de `DECLARATIONS`), `expander-declarations.adb`,
`expander-expressions.adb`. Le patch `lot26.patch` s'applique sur l'état du lot 25 (`patch -p1`).

Contenu (note de conception : `conception_records_discriminants.md`, section « Lot 26 ») :
- `CODE_INIT_IMPLICITE_TABLEAU (type tableau, variable @données, variable longueur)` : boucle à l'exécution sur les
  composants, au pas de leur taille calculée comme dans `TYPES_DECLS` (donc le même que l'indexation), toutes
  dimensions confondues ; composant record : `INIT_RECORD_A` ; composant tableau de taille statique : récursion ;
- `INIT_RECORD_A` : discriminants d'un record (contrainte, valeur élaborée d'un sous-type nommé par
  `CODE_VALEUR_DISCRIMINANT` ; ou défauts), contrôlés, puis `CODE_INIT_IMPLICITE`. C'est le corps que le lot 25 avait
  dans `INIT_UN`, sorti pour servir aussi aux tableaux ; le composant record d'un record y passe désormais ;
- `A_INIT_IMPLICITE_TYPE` et `TAILLE_STATIQUE` ; `LISTE_A_INIT` (lot 25) prend le même critère qu'`INIT_UN` : un
  composant d'un record **représenté** (`TREE` de TLALOC, par exemple) ne déclenche plus de code vide ;
- sites : tableau déclaré sans valeur initiale, composant tableau de taille statique d'un record, `new A`.

Résultats : T1m 761 → 762 (gagné c48004e ; 0 perdu). T2 764 → 765 (même gagné, 0 perdu). Témoins tous verts, nouveau témoin `defarr1.ada`.
Point fixe T2 = T3. c37208a avance (« MODIFIED WRONG COMPONENTS », autre défaut). c45264a change de sous-test en échec
(A3 → A2) : ce test ne contient ni record ni valeur par défaut, et alterne déjà entre A2 et A3 d'un lot à l'autre
(lot 23 : A3 sur T1m, A2 sur T2) ; défaut préexistant, non déterministe, de l'égalité de tableaux multidimensionnels
vides (lecture de mémoire non initialisée), noté dans la passation.

Mesure de l'effet sur le code engendré seul (mêmes sources compilées par le T1 du lot 25 et par celui du lot 26) :
+7 Ko pour TLALOC (tables de symboles de TARGET_CODE à composants par défaut, désormais initialisées).

## `expander.adb`

### Spécification de DECLARATIONS, après CODE_INIT_IMPLICITE

**Ancre**

```ada
				  MUTABLE :BOOLEAN := FALSE );						--| option B : pile -> @objet neuf (discriminants de
												--| DSCRMT_EXP_S, descripteurs, bloc de __TAILLE
												--| octets ; MUTABLE : bloc de taille MAXIMALE)
    function  A_INIT_IMPLICITE	( REC_TYPE :TREE )		return BOOLEAN;				--| lot 25 : un composant recoit une valeur implicite
    procedure CODE_INIT_IMPLICITE	( REC_TYPE :TREE;  OBJ_VAR :STRING );				--| lot 25 : valeurs implicites des composants de l'objet
												--| dont l'adresse est dans OBJ_VAR (discriminants poses)
```

**Bloc à insérer après l'ancre**

```ada
    function  A_INIT_IMPLICITE_TYPE	( T :TREE )		return BOOLEAN;				--| lot 26 : record ou tableau contraint a valeurs implicites
    procedure CODE_INIT_IMPLICITE_TABLEAU ( ARR_TYPE :TREE;  DATA_VAR, LEN_VAR :STRING );		--| lot 26 : composants d'un tableau (donnees dans DATA_VAR,
												--| longueur en octets dans LEN_VAR)
```


## `expander-declarations.adb`

### CODE_VC_NAME / COMPILE_ARRAY_VAR : tableau déclaré sans valeur initiale

**Ancre**

```ada
	    CODI.TROU( "COMPILE_ARRAY_VAR forme d'initialisation", INIT_EXP );				--| vague 5 : ni allocation ni init emises ;
												--| reste : DN_FUNCTION_CALL (chantier suspendu)
	  end if;

	else											-- PAS D'INITIALISATION, ALLOUER
	  COVAR_ALLOCATE;
```

**Bloc à insérer après l'ancre**

```ada
	  if  A_INIT_IMPLICITE_TYPE( TYPE_SPEC )  then							--| lot 26 : composants records (LRM 3.2.1)
	    declare
	      LEN	:constant STRING	:= VC_STR & "__ilg";
	    begin
	      PUT_LINE( "VAR " & LEN & ", Q" );								--| longueur en octets : SIZ / 8
	      PUT( tab & "LD" & tab & IMAGE( TYPE_LEVEL ) & ", " );
	      PUT_TYPE_INFO_PREFIX;
	      PUT_LINE( ".SIZ__" );
	      PUT_LINE( tab & "LI" & tab & '8' );
	      PUT_LINE( tab & "DIV" );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & LEN );
	      CODE_INIT_IMPLICITE_TABLEAU( TYPE_SPEC, VC_STR & "_disp", LEN );
	    end;
	  end if;
```

### Corps de DECLARATIONS, avant A_INIT_IMPLICITE : TAILLE_STATIQUE, A_INIT_IMPLICITE_TYPE, INIT_RECORD_A, CODE_INIT_IMPLICITE_TABLEAU

**Ancre**

```ada
    PUT_LINE( tab & "BLKMOV" );

  end	CODE_OBJET_DYNAMIQUE;
	--------------------


```

**Bloc à insérer après l'ancre**

```ada
			--------------
  function		TAILLE_STATIQUE	( T :TREE )		return NATURAL
  is			--------------
	-- Lot 26 : taille statique en octets d'un tableau contraint ou d'un record
	-- (CD_IMPL_SIZE arrondi a l'octet, comme le pas des tableaux de
	-- DECLARATIONS.TYPES_DECLS), 0 si elle n'est pas connue.
    TS		: TREE		:= FULL_TYPE_VIEW( T );
  begin
    if  TS.TY = DN_CONSTRAINED_RECORD  then
      TS := FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
    end if;
    if  D( CD_IMPL_SIZE, TS ) = TREE_VOID  or else  D( CD_IMPL_SIZE, TS ) = TREE_NIL
      or else  DI( CD_IMPL_SIZE, TS ) <= 0
    then
      return 0;
    end if;
    return  NATURAL( ( DI( CD_IMPL_SIZE, TS ) + STORAGE_UNIT - 1 ) / STORAGE_UNIT );
  end	TAILLE_STATIQUE;
	--------------


			---------------------
  function		A_INIT_IMPLICITE_TYPE	( T :TREE )		return BOOLEAN
  is			---------------------
	-- Lot 26 : vrai si un objet du type T (record ou tableau contraint) recoit des
	-- valeurs implicites (LRM 3.2.1) : record contraint (discriminants a poser),
	-- record a discriminants par defaut ou a composants par defaut, tableau
	-- contraint dont les composants en recoivent.  Records dynamiques : seulement
	-- les discriminants d'un record contraint, et pas comme composants de tableau.
    TS		: TREE		:= FULL_TYPE_VIEW( T );
    BASE		: TREE;
    ELEM		: TREE;
  begin
    if  TS.TY = DN_RECORD  or else  TS.TY = DN_CONSTRAINED_RECORD  then
      BASE := TS;
      if  TS.TY = DN_CONSTRAINED_RECORD  then
        BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
      end if;
      if  BASE.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( BASE )  then
        return FALSE;
      end if;
      if  TS.TY = DN_CONSTRAINED_RECORD  then
        return TRUE;
      end if;
      return  not EST_RECORD_DYNAMIQUE( BASE )
	and then  ( not IS_EMPTY( LIST( D( SM_DISCRIMINANT_S, BASE ) ) )  or else  A_INIT_IMPLICITE( BASE ) );

    elsif  TS.TY = DN_CONSTRAINED_ARRAY  then
      BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
      ELEM := FULL_TYPE_VIEW( D( SM_COMP_TYPE, BASE ) );
      if  ELEM.TY = DN_RECORD  or else  ELEM.TY = DN_CONSTRAINED_RECORD  then
        if  ELEM.TY = DN_CONSTRAINED_RECORD
          and then  FULL_TYPE_VIEW( D( SM_BASE_TYPE, ELEM ) ).TY = DN_RECORD
        then
	if  EST_RECORD_DYNAMIQUE( FULL_TYPE_VIEW( D( SM_BASE_TYPE, ELEM ) ) )  then
	  return FALSE;
	end if;
        elsif  ELEM.TY = DN_RECORD  and then  EST_RECORD_DYNAMIQUE( ELEM )  then
	return FALSE;
        end if;
        return  A_INIT_IMPLICITE_TYPE( ELEM );
      elsif  ELEM.TY = DN_CONSTRAINED_ARRAY  then
        return  TAILLE_STATIQUE( ELEM ) > 0  and then  A_INIT_IMPLICITE_TYPE( ELEM );
      end if;
    end if;
    return FALSE;
  end	A_INIT_IMPLICITE_TYPE;
	---------------------


			-------------
  procedure		INIT_RECORD_A	( REC_TYPE :TREE;  OBJ_VAR :STRING )
  is			-------------
	-- Lot 26 : record (composant d'un record ou d'un tableau) dont l'adresse est dans
	-- OBJ_VAR : ses discriminants -- ceux de la contrainte (LRM 3.7.2), evalues avec
	-- l'objet courant de l'appelant, ou ses defauts (LRM 3.7.1) -- controles contre
	-- leur sous-type, puis ses propres valeurs implicites (CODE_INIT_IMPLICITE).
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    C_TYPE	: TREE		:= FULL_TYPE_VIEW( REC_TYPE );
    C_BASE	: TREE		:= C_TYPE;
    C_EXP_S	: SEQ_TYPE	:= ( TREE_NIL, TREE_NIL );
    CONTRAINT	: BOOLEAN		:= C_TYPE.TY = DN_CONSTRAINED_RECORD;
    C_EXP		: TREE;
    C_DECL_S	: SEQ_TYPE;
    C_DECL	: TREE;
  begin
    if  CONTRAINT  then
      C_BASE  := FULL_TYPE_VIEW( D( SM_BASE_TYPE, C_TYPE ) );
      C_EXP_S := LIST( D( SM_NORMALIZED_DSCRMT_S, C_TYPE ) );
    end if;
    if  C_BASE.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( C_BASE )
      or else  not ( CONTRAINT  or else  not EST_RECORD_DYNAMIQUE( C_BASE ) )
    then
      return;
    end if;
    C_DECL_S := LIST( D( SM_DISCRIMINANT_S, C_BASE ) );
    while  not IS_EMPTY( C_DECL_S )  loop
      POP( C_DECL_S, C_DECL );
      declare
        C_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, C_DECL ) );
        C_ID	: TREE;
      begin
        while  not IS_EMPTY( C_ID_S )  loop
	POP( C_ID_S, C_ID );
	C_EXP := TREE_VOID;
	if  CONTRAINT  then
	  if  not IS_EMPTY( C_EXP_S )  then  POP( C_EXP_S, C_EXP );  end if;
	else
	  C_EXP := D( SM_INIT_EXP, C_ID );							-- defaut (3.7.1)
	end if;
	if  C_EXP /= TREE_VOID  and then  C_EXP /= TREE_NIL  then
	  PUT_LINE( tab & "LA  " & LVL_STR & ", " & OBJ_VAR );					-- @record
	  PUT( tab & "LI" & tab );								-- + deplacement du discriminant
	  REGIONS_PATH( D( XD_SOURCE_NAME, C_BASE ) );
	  PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, C_BASE ) ) )
		& "." & PRINT_NAME( D( LX_SYMREP, C_ID ) ) );
	  PUT_LINE( tab & "ADD" );
	  EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( C_TYPE, TREE_VOID, C_ID, C_EXP );		-- valeur elaboree d'un sous-type nomme
	  EXPRESSIONS.CODE_RANGE_CHECK( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, C_ID ) ) );
	  PUT_LINE( tab & "S" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, C_ID ) ) );
	end if;
        end loop;
      end;
    end loop;

    if  not EST_RECORD_DYNAMIQUE( C_BASE )  and then  A_INIT_IMPLICITE( C_BASE )  then
      CODE_INIT_IMPLICITE( C_TYPE, OBJ_VAR );
    end if;
  end	INIT_RECORD_A;
	-------------


			---------------------------
  procedure		CODE_INIT_IMPLICITE_TABLEAU	( ARR_TYPE :TREE;  DATA_VAR, LEN_VAR :STRING )
  is			---------------------------
	-- Lot 26 (LRM 3.2.1) : valeurs implicites des composants d'un tableau contraint
	-- dont l'adresse des donnees est dans DATA_VAR et la longueur en octets dans
	-- LEN_VAR (variables de cadre du niveau courant).  Boucle a l'execution sur
	-- les composants, au pas de leur taille (celui de TYPES_DECLS : CD_IMPL_SIZE
	-- arrondi a l'octet, ou <record>.size) : record -> INIT_RECORD_A ; tableau
	-- contraint de taille statique -> recursion.
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    TS		: TREE		:= FULL_TYPE_VIEW( ARR_TYPE );
    ELEM		: TREE		:= FULL_TYPE_VIEW( D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) ) ) );
    CUR		:constant STRING	:= "__INT" & NEW_LABEL;
    FIN		:constant STRING	:= CUR & "_F";
    BOUCLE	:constant STRING	:= NEW_LABEL;
    SORTIE	:constant STRING	:= NEW_LABEL;
  begin
    if  not A_INIT_IMPLICITE_TYPE( TS )  then
      return;
    end if;
    PUT_LINE( "VAR " & CUR & ", Q" );								-- @composant courant
    PUT_LINE( "VAR " & FIN & ", Q" );								-- @fin des donnees
    PUT_LINE( tab & "LA  " & LVL_STR & ", " & DATA_VAR );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CUR );
    PUT_LINE( tab & "LA  " & LVL_STR & ", " & DATA_VAR );
    PUT_LINE( tab & "LA  " & LVL_STR & ", " & LEN_VAR );
    PUT_LINE( tab & "ADD" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & FIN );
    PUT_LINE( BOUCLE & ':' );
    PUT_LINE( tab & "LA  " & LVL_STR & ", " & CUR );
    PUT_LINE( tab & "LA  " & LVL_STR & ", " & FIN );
    PUT_LINE( tab & "CLT" );
    PUT_LINE( tab & "BF" & tab & SORTIE );

    if  ELEM.TY = DN_CONSTRAINED_ARRAY  then
      declare
        E_LEN	:constant STRING	:= CUR & "_L";
      begin
        PUT_LINE( "VAR " & E_LEN & ", Q" );
        PUT_LINE( tab & "LI" & tab & IMAGE( TAILLE_STATIQUE( ELEM ) ) );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & E_LEN );
        CODE_INIT_IMPLICITE_TABLEAU( ELEM, CUR, E_LEN );
      end;
    else
      INIT_RECORD_A( ELEM, CUR );
    end if;

    PUT_LINE( tab & "LA  " & LVL_STR & ", " & CUR );						-- composant suivant
    if  TAILLE_STATIQUE( ELEM ) > 0  then
      PUT_LINE( tab & "LI" & tab & IMAGE( TAILLE_STATIQUE( ELEM ) ) );
    else
      declare
        E_BASE	: TREE		:= ELEM;
      begin
        if  E_BASE.TY = DN_CONSTRAINED_RECORD  then
	E_BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, E_BASE ) );
        end if;
        PUT( tab & "LI" & tab );								-- taille symbolique (TYPES_DECLS)
        REGIONS_PATH( D( XD_SOURCE_NAME, E_BASE ) );
        PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, E_BASE ) ) ) & ".size" );
      end;
    end if;
    PUT_LINE( tab & "ADD" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CUR );
    PUT_LINE( tab & "BRA" & tab & BOUCLE );
    PUT_LINE( SORTIE & ':' );
  end	CODE_INIT_IMPLICITE_TABLEAU;
	---------------------------

```

### A_INIT_IMPLICITE / LISTE_A_INIT : même critère qu'INIT_UN

**Ancre**

```ada
	  while  not IS_EMPTY( I_S )  loop
	    POP( I_S, I );
	    if  D( SM_INIT_EXP, I ) /= TREE_VOID  then
	      return TRUE;
	    end if;
	    CT := FULL_TYPE_VIEW( D( SM_OBJ_TYPE, I ) );
```

**Bloc à remplacer**

```ada
	    if  CT.TY = DN_CONSTRAINED_RECORD  then						-- discriminants a poser
	      return TRUE;
	    elsif  CT.TY = DN_RECORD  then
	      if  not IS_EMPTY( LIST( D( SM_DISCRIMINANT_S, CT ) ) )			-- discriminants par defaut
	        or else  A_INIT_IMPLICITE( CT )
	      then
	        return TRUE;
	      end if;
```

**Bloc à insérer à la place**

```ada
	    if  ( CT.TY = DN_CONSTRAINED_RECORD  or else  CT.TY = DN_RECORD			-- lot 26 : meme critere qu'INIT_UN
	          or else  CT.TY = DN_CONSTRAINED_ARRAY )						-- (record represente ou dynamique :
	      and then  A_INIT_IMPLICITE_TYPE( CT )							-- rien a produire)
	    then
	      return TRUE;
```

### CODE_INIT_IMPLICITE / INIT_UN : composant record par INIT_RECORD_A, composant tableau

**Ancre**

```ada
	  PUT_LINE( tab & "S" & OPER_SIZ_CHAR( COMP_TYPE ) );
	end if;
        end if;

      elsif  ( C_TYPE.TY = DN_CONSTRAINED_RECORD  or else  C_TYPE.TY = DN_RECORD )
        and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )
```

**Bloc à remplacer**

```ada
      then
			-- Composant record sans defaut : ses discriminants sont ceux de la
			-- contrainte (LRM 3.7.2), evalues avec l'objet englobant comme objet
			-- courant, ou ses defauts (type a defauts, LRM 3.7.1) ; controles
			-- contre leur sous-type.  Puis ses propres valeurs implicites.
        declare
	C_BASE	: TREE		:= C_TYPE;
	C_EXP_S	: SEQ_TYPE	:= ( TREE_NIL, TREE_NIL );
	CONTRAINT	: BOOLEAN		:= C_TYPE.TY = DN_CONSTRAINED_RECORD;
	C_EXP	: TREE;
	C_DECL_S	: SEQ_TYPE;
	C_DECL	: TREE;
        begin
	if  CONTRAINT  then
	  C_BASE  := FULL_TYPE_VIEW( D( SM_BASE_TYPE, C_TYPE ) );
	  C_EXP_S := LIST( D( SM_NORMALIZED_DSCRMT_S, C_TYPE ) );
	end if;
	if  C_BASE.TY = DN_RECORD  and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( C_BASE )
	  and then  ( CONTRAINT  or else  not EST_RECORD_DYNAMIQUE( C_BASE ) )
	then
	  C_DECL_S := LIST( D( SM_DISCRIMINANT_S, C_BASE ) );
	  while  not IS_EMPTY( C_DECL_S )  loop
	    POP( C_DECL_S, C_DECL );
	    declare
	      C_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, C_DECL ) );
	      C_ID	: TREE;
	    begin
	      while  not IS_EMPTY( C_ID_S )  loop
	        POP( C_ID_S, C_ID );
	        C_EXP := TREE_VOID;
	        if  CONTRAINT  then
		if  not IS_EMPTY( C_EXP_S )  then  POP( C_EXP_S, C_EXP );  end if;
	        else
		C_EXP := D( SM_INIT_EXP, C_ID );					-- defaut (3.7.1)
	        end if;
	        if  C_EXP /= TREE_VOID  and then  C_EXP /= TREE_NIL  then
		ADR_COMPOSANT( COMP_STR );						-- @composant
		PUT( tab & "LI" & tab );						-- + deplacement du discriminant
		REGIONS_PATH( D( XD_SOURCE_NAME, C_BASE ) );
		PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, C_BASE ) ) )
			& "." & PRINT_NAME( D( LX_SYMREP, C_ID ) ) );
		PUT_LINE( tab & "ADD" );
		if  CONTRAINT  then
		  EXPRESSIONS.CODE_EXP( C_EXP );
		else
		  EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( C_TYPE, TREE_VOID, C_ID, C_EXP );
		end if;
		EXPRESSIONS.CODE_RANGE_CHECK( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, C_ID ) ) );
		PUT_LINE( tab & "S" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, C_ID ) ) );
	        end if;
	      end loop;
	    end;
	  end loop;

	  if  not EST_RECORD_DYNAMIQUE( C_BASE )  and then  A_INIT_IMPLICITE( C_BASE )  then
	    declare
	      C_OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	    begin
	      PUT_LINE( "VAR " & C_OBJ & ", Q" );						-- @donnees du composant
	      ADR_COMPOSANT( COMP_STR );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_OBJ );
	      CODE_INIT_IMPLICITE( C_TYPE, C_OBJ );
	    end;
	  end if;
	end if;
```

**Bloc à insérer à la place**

```ada
        and then  A_INIT_IMPLICITE_TYPE( C_TYPE )
      then
			-- Composant record sans defaut : discriminants (contrainte, evaluee avec
			-- l'objet englobant comme objet courant, ou defauts) et valeurs implicites,
			-- par INIT_RECORD_A sur une variable qui recoit l'adresse du composant.
        declare
	C_OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
        begin
	PUT_LINE( "VAR " & C_OBJ & ", Q" );							-- @donnees du composant
	ADR_COMPOSANT( COMP_STR );
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_OBJ );
	INIT_RECORD_A( C_TYPE, C_OBJ );
        end;

      elsif  C_TYPE.TY = DN_CONSTRAINED_ARRAY
        and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )
        and then  not EST_COMPOSANT_DYNAMIQUE( COMP_ID )
        and then  TAILLE_STATIQUE( C_TYPE ) > 0
        and then  A_INIT_IMPLICITE_TYPE( C_TYPE )
      then
			-- Lot 26 : composant tableau (de taille statique) de records.
        declare
	C_OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	C_LEN	:constant STRING	:= C_OBJ & "_L";
        begin
	PUT_LINE( "VAR " & C_OBJ & ", Q" );
	PUT_LINE( "VAR " & C_LEN & ", Q" );
	ADR_COMPOSANT( COMP_STR );
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_OBJ );
	PUT_LINE( tab & "LI" & tab & IMAGE( TAILLE_STATIQUE( C_TYPE ) ) );
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_LEN );
	CODE_INIT_IMPLICITE_TABLEAU( C_TYPE, C_OBJ, C_LEN );
```


## `expander-expressions.adb`

### CODE_SUBTYPE_ALLOCATOR : allocateur d'un tableau contraint

**Ancre**

```ada
      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
      REGIONS_PATH( DESIG_NAME );
      PUT_LINE( DESIG_STR & ".SIZ__" );
      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
      PUT_LINE( tab & "DIV" );
      PUT_LINE( tab & "HEAP_ALLOC" );
```

**Bloc à insérer après l'ancre**

```ada
      if  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY  and then  DECLARATIONS.A_INIT_IMPLICITE_TYPE( DESIG_TYPE )  then
        declare										--| lot 26 : composants records (LRM 4.8)
	OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	LEN	:constant STRING	:= OBJ & "_L";
        begin
	PUT_LINE( "VAR " & OBJ & ", Q" );
	PUT_LINE( "VAR " & LEN & ", Q" );
	PUT_LINE( tab & "DUP" );								-- @donnees (reste : valeur d'acces)
	PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & OBJ );
	PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
	REGIONS_PATH( DESIG_NAME );
	PUT_LINE( DESIG_STR & ".SIZ__" );
	PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	PUT_LINE( tab & "DIV" );
	PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & LEN );
	DECLARATIONS.CODE_INIT_IMPLICITE_TABLEAU( DESIG_TYPE, OBJ, LEN );
        end;
      end if;
```

