# Option B, étape 2 -- records à composants dépendant des discriminants

Conception : `claude/conception_records_discriminants.md` (projet). S'applique **après** l'étape 1
(`etape1_discriminants.md`).

Effet mesuré (campagne ACVC-C complète, même compilateur T1 gnat) : depuis le début de l'option B, **+6 PASSED
(c37003b, c37107a, c48012a, c64106b, c74208b, ce2401h), aucun PASSED perdu** ; l'étape 2 apporte c48012a et c64106b.
c52009a/b passent du segfault à un échec propre (affectation d'objets non contraints : étape 3).

Périmètre :
- `CODE_OBJET_DYNAMIQUE` (nouveau) : objet neuf -- partie statique temporaire, discriminants pris dans une liste
  d'expressions (contrainte, agrégat, ou défauts si la liste est vide), descripteurs, bloc de `__TAILLE` octets sur
  la co-pile ou le tas. Sert aux objets initialisés, aux opérandes agrégats et aux allocateurs.
- Agrégat record à composant dynamique : composant rempli à objet + OFS ; un agrégat tableau (`(others => 'Z')`)
  y prend ses bornes dans la destination (objet record courant) ; autre source : copie de SIZ octets.
- Objets initialisés : `X : R (3) := (3, 7, "ABC", 'K')`, `K : constant R := (2, ...)` (contraint par sa valeur),
  `Z : R (3) := X`.
- Affectation d'objets entiers (`Y := X`, `Y := agrégat`, `P.all := ...`), égalité (avec objet ou agrégat),
  allocateurs `new R (D)`, `new R'(agrégat)`, `new R'(X)`.
- Contrôle des discriminants (LRM 5.2) : copie et agrégat vers une destination dynamique lèvent CONSTRAINT_ERROR si
  les discriminants diffèrent, avant toute écriture.
- Deux correctifs préexistants : discriminants d'une vue contrainte à base privée jamais écrits ; `P.all := agrégat`
  sur un record (la longueur était prise pour l'adresse).

Refusés par TROU explicite (étape 3) : variable non contrainte d'un type à défauts, tableau de records dynamiques ;
et égalité de records dynamiques à variantes.

Témoins : `discr1.ada` à `discr6.ada` passent.

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander.adb`

### Spécification UTILS : A_DISCRIMINANTS_PAR_DEFAUT

**Ancre**

```ada
    function  EST_RECORD_DYNAMIQUE	( REC_TYPE :TREE )		return BOOLEAN;			--| record (vue quelconque) a composant(s) dynamique(s)
    procedure DESC_VERS_DONNEES	( COMP_ID :TREE );							--| pile : @descripteur -> @donnees du composant
    function  EST_SELECTION_DYNAMIQUE	( NAME :TREE )			return BOOLEAN;			--| NAME = R.A, A composant dynamique
```

**Bloc à insérer après l'ancre**

```ada
    function  A_DISCRIMINANTS_PAR_DEFAUT	( REC_TYPE :TREE )		return BOOLEAN;			--| discriminants avec valeur par defaut (LRM 3.7.1)
```

### Spécification EXPRESSIONS : CODE_COPIE_RECORD_DYNAMIQUE

**Ancre**

```ada
    procedure CODE_OBJECT_ADDRESS	( NAME : TREE );
    procedure CODE_COMPOSITE_DATA_ADDRESS( EXP : TREE );
    procedure CODE_DOUBLET_DYNAMIQUE	( SELECTED :TREE; ANON :STRING );					--| option B : R.A dynamique -> @doublet {donnees, descripteur}
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP :TREE; REC_TYPE :TREE );					--| option B : pile @DST -> (copie de __TAILLE(source) octets)
```

### Spécification DECLARATIONS : CODE_OBJET_DYNAMIQUE

**Ancre**

```ada
    procedure CODE_GENERIC_DECL	( GENERIC_DECL :TREE );
    procedure CODE_INIT_DESCRIPTEURS	( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING );		--| option B : descripteurs et __TAILLE de l'objet
												--| dont l'adresse est dans la variable OBJ_VAR
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_OBJET_DYNAMIQUE	( REC_TYPE :TREE; DSCRMT_EXP_S :SEQ_TYPE; SUR_LE_TAS :BOOLEAN );	--| option B : pile -> @objet neuf (discriminants de
												--| DSCRMT_EXP_S, descripteurs, bloc de __TAILLE octets)
```


## `expander-utils.adb`

### Corps UTILS : A_DISCRIMINANTS_PAR_DEFAUT (après EST_SELECTION_DYNAMIQUE)

**Ancre**

```ada
	-----------------------


```

**Bloc à insérer après l'ancre**

```ada
		--^^^^^^^^^^^^^^^^^^^^^^^^^--
  function	  A_DISCRIMINANTS_PAR_DEFAUT	( REC_TYPE :TREE )	return BOOLEAN
  is		-----------------------------
	-- RM83 3.7.1 : tous les discriminants ont un defaut, ou aucun ; on regarde
	-- le premier.
    R		: TREE		:= FULL_TYPE_VIEW( REC_TYPE );
    DECL_S	: SEQ_TYPE;
    DECL	: TREE;
    ID_S	: SEQ_TYPE;
    ID		: TREE;
  begin
    if  R.TY = DN_CONSTRAINED_RECORD  then
      R := FULL_TYPE_VIEW( D( SM_BASE_TYPE, R ) );
    end if;
    if  R.TY /= DN_RECORD  then
      return  FALSE;
    end if;
    DECL_S := LIST( D( SM_DISCRIMINANT_S, R ) );
    if  IS_EMPTY( DECL_S )  then
      return  FALSE;
    end if;
    POP( DECL_S, DECL );
    ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
    POP( ID_S, ID );
    return  D( SM_INIT_EXP, ID ) /= TREE_VOID  and then  D( SM_INIT_EXP, ID ) /= TREE_NIL;

  end	A_DISCRIMINANTS_PAR_DEFAUT;
	--------------------------


```


## `expander-expressions.adb`

### CODE_COPIE_RECORD_DYNAMIQUE (nouveau, avant CODE_ARRAY_OPERAND) : contrôle des discriminants puis copie de __TAILLE(source) octets

**Ancre**

```ada
		----------------------


```

**Bloc à insérer après l'ancre**

```ada
			---------------------------
	  procedure	CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP : TREE; REC_TYPE : TREE )
	  is		---------------------------
	    -- Option B : pile = @DST.  Copie integrale de la source (descripteurs a
	    -- OFS relatifs : la copie est coherente) ; LEN = __TAILLE de la SOURCE.
	    -- Destination CONTRAINTE : discriminants egaux, sinon CONSTRAINT_ERROR
	    -- (LRM 5.2) -- controle avant toute ecriture.
	    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    SRC		:constant STRING	:= "__SRC" & NEW_LABEL;
	    DST		:constant STRING	:= "__DST" & NEW_LABEL;
	    BASE_REC	: TREE		:= FULL_TYPE_VIEW( REC_TYPE );
	    DECL_S	: SEQ_TYPE;
	    DECL	: TREE;
	    ID_S	: SEQ_TYPE;
	    ID		: TREE;
	  begin
	    if  BASE_REC.TY = DN_CONSTRAINED_RECORD  then
	      BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
	    end if;
	    PUT_LINE( "VAR " & DST & ", Q" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & DST );
	    PUT_LINE( "VAR " & SRC & ", Q" );
	    CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );							-- @data source (regle n 112)
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC );

	    if  CODI.CHECKS_ENABLED  then
	      DECL_S := LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
	      while  not IS_EMPTY( DECL_S )  loop
	        POP( DECL_S, DECL );
	        ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	        while  not IS_EMPTY( ID_S )  loop
		POP( ID_S, ID );
		PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", " & DST & ", " );
		REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
		PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", " & SRC & ", " );
		REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
		PUT_LINE( tab & "CNE" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	        end loop;
	      end loop;
	    end if;

	    PUT_LINE( tab & "LA" & tab & LVL & ", " & DST );						-- @DST
	    PUT( tab & "LID" & tab & LVL & ", " & SRC & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );						-- LEN
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC );						-- @SRC
	    PUT_LINE( tab & "BLKMOV" );

	  end	CODE_COPIE_RECORD_DYNAMIQUE;
		---------------------------


```

### CODE_RECORD_EQUALITY.OPERAND_DATA_ADDRESS : opérande agrégat d'un record dynamique

**Ancre**

```ada
    procedure	OPERAND_DATA_ADDRESS	( E : TREE )
    is		--------------------
    begin
```

**Bloc à insérer après l'ancre**

```ada
      if  E.TY = DN_AGGREGATE  and then  CODI.EST_RECORD_DYNAMIQUE( CONTEXT_TYPE )  then
			--| Option B : objet neuf (discriminants de l'agregat) sur la co-pile,
			--| rempli par CODE_AGGREGATE, puis son @data.
        DECLARATIONS.CODE_OBJET_DYNAMIQUE( CONTEXT_TYPE, LIST( D( SM_NORMALIZED_COMP_S, E ) ), SUR_LE_TAS => FALSE );
        PUT_LINE( tab & "DUP" );
        CODE_AGGREGATE( E, CONTEXT_TYPE );
        return;
      end if;

```

### CODE_RECORD_EQUALITY : branche record dynamique (champ par champ, données des composants dynamiques)

**Ancre**

```ada
	raise PROGRAM_ERROR;
        end if;

```

**Bloc à insérer après l'ancre**

```ada
      elsif  CODI.EST_RECORD_DYNAMIQUE( BASE )  then

		-- Option B : record a composants DYNAMIQUES.  Pas de BLKCMP total
		-- (le remplissage avant descripteurs et __TAILLE n'est pas initialise,
		-- les donnees sont hors partie statique) : discriminants et champs
		-- un a un, puis les donnees de chaque composant dynamique sur SIZ
		-- octets (descripteur de A).  ET cumules, comme la cascade a variantes.
        if  VP_ROOT /= TREE_VOID  and then  VP_ROOT /= TREE_NIL  then
	TROU( "CODE_RECORD_EQUALITY record dynamique a variantes", BASE );
        end if;
        declare
	EQ_UID	:constant STRING	:= NEW_LABEL;
	A_VAR	:constant STRING	:= "EQA_" & EQ_UID;
	B_VAR	:constant STRING	:= "EQB_" & EQ_UID;
	DECL_S	: SEQ_TYPE;
	DECL	: TREE;
	ID_S	: SEQ_TYPE;
	ID		: TREE;

			---------
	procedure		CMP_CHAMP	( COMP_ID : TREE )
	is		---------
	  F_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
	  F_TYPE  : TREE		:= FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
	begin
	  if  CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
	    PUT_LINE( tab & "LA  " & LVL & ", " & A_VAR );					-- @A + OFS(A)
	    PUT( tab & "LID" & tab & LVL & ", " & A_VAR & ", " );  PATH_FIELD( F_STR );
	    PUT_LINE( '+' & IMAGE( CODI.DESC_OFS ) );
	    PUT_LINE( tab & "ADD" );
	    PUT( tab & "LID" & tab & LVL & ", " & A_VAR & ", " );  PATH_FIELD( F_STR );		-- LEN = SIZ(A) / 8
	    PUT_LINE( '+' & IMAGE( CODI.DESC_SIZ ) );
	    PUT_LINE( tab & "LI" & tab & "3" );
	    PUT_LINE( tab & "SAR" );
	    PUT_LINE( tab & "LA  " & LVL & ", " & B_VAR );					-- @B + OFS(B)
	    PUT( tab & "LID" & tab & LVL & ", " & B_VAR & ", " );  PATH_FIELD( F_STR );
	    PUT_LINE( '+' & IMAGE( CODI.DESC_OFS ) );
	    PUT_LINE( tab & "ADD" );
	    PUT_LINE( tab & "BLKCMP" );

	  elsif  F_TYPE.TY = DN_RECORD  or else  F_TYPE.TY = DN_CONSTRAINED_RECORD
	  or else  F_TYPE.TY = DN_ARRAY  or else  F_TYPE.TY = DN_CONSTRAINED_ARRAY
	  then
	    if  D( CD_IMPL_SIZE, F_TYPE ) = TREE_VOID  then
	      TROU( "CODE_RECORD_EQUALITY record dynamique : champ composite de taille non statique", COMP_ID );
	    end if;
	    PUT_LINE( tab & "LA  " & LVL & ", " & A_VAR );
	    PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );  NEW_LINE;
	    PUT_LINE( tab & "LI" & tab & IMAGE( ( DI( CD_IMPL_SIZE, F_TYPE ) + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) );
	    PUT_LINE( tab & "LA  " & LVL & ", " & B_VAR );
	    PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );  NEW_LINE;
	    PUT_LINE( tab & "BLKCMP" );

	  else										-- scalaire, enumere, access
	    PUT( tab & OPER_LOADI_STR( F_TYPE ) & tab & LVL & ", " & A_VAR & ", " );  PATH_FIELD( F_STR );  NEW_LINE;
	    PUT( tab & OPER_LOADI_STR( F_TYPE ) & tab & LVL & ", " & B_VAR & ", " );  PATH_FIELD( F_STR );  NEW_LINE;
	    PUT_LINE( tab & "CEQ" );
	  end if;
	  PUT_LINE( tab & "ET" );

	end	CMP_CHAMP;
		---------

        begin
	PUT_LINE( "VAR " & A_VAR & ", Q" );
	PUT_LINE( "VAR " & B_VAR & ", Q" );
	OPERAND_DATA_ADDRESS( PRM_1 );
	PUT_LINE( tab & "SA  " & LVL & ", " & A_VAR );
	OPERAND_DATA_ADDRESS( PRM_2 );
	PUT_LINE( tab & "SA  " & LVL & ", " & B_VAR );
	PUT_LINE( tab & "LI" & tab & "1" );								-- accumulateur

	DECL_S := LIST( D( SM_DISCRIMINANT_S, BASE ) );						-- discriminants
	while  not IS_EMPTY( DECL_S )  loop
	  POP( DECL_S, DECL );
	  ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  while  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
	    CMP_CHAMP( ID );
	  end loop;
	end loop;

	DECL_S := LIST( D( AS_DECL_S, D( SM_COMP_LIST, BASE ) ) );					-- composants
	while  not IS_EMPTY( DECL_S )  loop
	  POP( DECL_S, DECL );
	  if  DECL.TY /= DN_NULL_COMP_DECL  then
	    ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	    while  not IS_EMPTY( ID_S )  loop
	      POP( ID_S, ID );
	      CMP_CHAMP( ID );
	    end loop;
	  end if;
	end loop;
        end;

```

### CODE_QUALIFIED_ALLOCATOR : new R'(agrégat), new R'(X) sur le tas

**Ancre**

```ada
    DESIG_STR	:constant STRING	:= TYPE_INFO_STR( DESIG_TYPE );

  begin
```

**Bloc à remplacer**

```ada
    if  CODI.EST_RECORD_DYNAMIQUE( DESIG_TYPE )  then							--| option B : .size = partie statique seule
      TROU( "CODE_QUALIFIED_ALLOCATOR record dynamique (etape 2)", DESIG_TYPE );
```

**Bloc à insérer à la place**

```ada
    if  CODI.EST_RECORD_DYNAMIQUE( DESIG_TYPE )  then
			--| Option B : new R'( agregat ) -> objet neuf sur le TAS (discriminants
			--| de l'agregat), puis remplissage ; new R'( X ) -> copie integrale de
			--| __TAILLE(X) octets.  Laisse l'@objet = valeur d'acces.
      if  D( AS_EXP, QUALIFIED ).TY = DN_AGGREGATE  then
        DECLARATIONS.CODE_OBJET_DYNAMIQUE( DESIG_TYPE, LIST( D( SM_NORMALIZED_COMP_S, D( AS_EXP, QUALIFIED ) ) ),
				     SUR_LE_TAS => TRUE );
        PUT_LINE( tab & "DUP" );
        CODE_AGGREGATE( D( AS_EXP, QUALIFIED ), DESIG_TYPE );					-- consomme une copie
      else
        declare
	SRC	:constant STRING	:= "__SRC" & NEW_LABEL;
	LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	BASE_REC	: TREE		:= DESIG_TYPE;
        begin
	if  BASE_REC.TY = DN_CONSTRAINED_RECORD  then
	  BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
	end if;
	PUT_LINE( "VAR " & SRC & ", Q" );
	CODE_COMPOSITE_DATA_ADDRESS( D( AS_EXP, QUALIFIED ) );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC );
	PUT( tab & "LID" & tab & LVL & ", " & SRC & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );
	PUT_LINE( tab & "HEAP_ALLOC" );
	PUT_LINE( tab & "DUP" );								-- @DST (reste : @objet)
	PUT( tab & "LID" & tab & LVL & ", " & SRC & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );					-- LEN
	PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC );						-- @SRC (une seule evaluation)
	PUT_LINE( tab & "BLKMOV" );
        end;
      end if;
      return;
```

### CODE_SUBTYPE_ALLOCATOR : new R (D), new R (défauts) sur le tas

**Ancre**

```ada
    DESIG_STR	:constant STRING := TYPE_INFO_STR( DESIG_TYPE );

  begin
```

**Bloc à remplacer**

```ada
    if  CODI.EST_RECORD_DYNAMIQUE( DESIG_TYPE )  then							--| option B : .size = partie statique seule
      TROU( "CODE_SUBTYPE_ALLOCATOR record dynamique (etape 2)", DESIG_TYPE );
```

**Bloc à insérer à la place**

```ada
    if  CODI.EST_RECORD_DYNAMIQUE( DESIG_TYPE )  then
			--| Option B : new R ( D ) -> objet neuf sur le TAS ; new R (type a
			--| defauts) -> discriminants par defaut (liste vide).  Les composants
			--| ne sont pas initialises (comme le chemin statique).
      if  DESIG_TYPE.TY = DN_CONSTRAINED_RECORD  then
        DECLARATIONS.CODE_OBJET_DYNAMIQUE( DESIG_TYPE, LIST( D( SM_NORMALIZED_DSCRMT_S, DESIG_TYPE ) ),
				     SUR_LE_TAS => TRUE );
      else
        DECLARATIONS.CODE_OBJET_DYNAMIQUE( DESIG_TYPE, ( TREE_NIL, TREE_NIL ), SUR_LE_TAS => TRUE );
      end if;
      return;
```

### CODE_AGGREGATE.CANONICAL_RECORD_AGGREGATE : variables EST_DYN, REC_VAR

**Ancre**

```ada
	DISCR_VALS	: array ( 1 .. MAX_DISCR ) of INTEGER;
	DISCR_CNT		: NATURAL		:= 0;
	COMP_EXP		: TREE;
```

**Bloc à insérer après l'ancre**

```ada
	EST_DYN		: BOOLEAN		:= CODI.EST_RECORD_DYNAMIQUE( EFFECTIVE_TYPE );	--| option B : destination a descripteurs
	REC_VAR		:constant STRING	:= "__RECAGG" & NEW_LABEL;				--| @record de destination (si EST_DYN)
```

### CODE_AGGREGATE.CANONICAL_RECORD_AGGREGATE.EMIT_ONE_COMPONENT : composant dynamique (à objet + OFS ; agrégat tableau borné par la destination)

**Ancre**

```ada
	  COMP_TYPE	: TREE		:= D( SM_OBJ_TYPE, COMP_ID );
	  COMP_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
	begin
```

**Bloc à insérer après l'ancre**

```ada
	  if  CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
			--| Option B : la destination a deja ses descripteurs (objet neuf ou
			--| existant).  Donnees a objet + OFS.  Agregat tableau : bornes lues
			--| dans la destination (objet record courant) ; autre source : copie
			--| de SIZ octets du descripteur.
	    PUT_LINE( tab & "DUP" );
	    PUT( tab & "LVA" & tab & ", " );
	    CODI.REGIONS_PATH( TYPE_NAME );
	    PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );						-- @descripteur
	    CODI.DESC_VERS_DONNEES( COMP_ID );							-- @donnees
	    if  COMP_EXP.TY = DN_AGGREGATE  then
	      CODI.POSER_REC_COURANT( CODI.CUR_LEVEL, REC_VAR );
	      CODE_AGGREGATE( COMP_EXP, COMP_TYPE );
	      CODI.OTER_REC_COURANT;
	    else
	      PUT( tab & "LID" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & REC_VAR & ", " );
	      CODI.REGIONS_PATH( TYPE_NAME );
	      PUT_LINE( TYPE_NAME_STR & "." & COMP_STR & '+' & IMAGE( CODI.DESC_SIZ ) );
	      PUT_LINE( tab & "LI" & tab & "3" );
	      PUT_LINE( tab & "SAR" );								-- LEN (octets)
	      CODE_COMPOSITE_DATA_ADDRESS( COMP_EXP );
	      PUT_LINE( tab & "BLKMOV" );
	    end if;
	    return;
	  end if;

```

### CODE_AGGREGATE.CANONICAL_RECORD_AGGREGATE : @record gardé dans REC_VAR

**Ancre**

```ada
        begin
	if  not IS_EMPTY( NORM_SEQ )  then

```

**Bloc à insérer après l'ancre**

```ada
	  if  EST_DYN  then									--| option B : @record garde pour les
	    PUT_LINE( "VAR " & REC_VAR & ", Q" );						--| composants dynamiques
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & REC_VAR );
	  end if;

```

### CODE_AGGREGATE.CANONICAL_RECORD_AGGREGATE : contrôle des discriminants de l'agrégat contre la destination

**Ancre**

```ada
		  end if;
		end;

```

**Bloc à insérer après l'ancre**

```ada
		if  EST_DYN  and then  CODI.CHECKS_ENABLED  then				--| option B : la destination a deja ses
		  PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, DISCR_ID ) ) & tab		--| discriminants (objet existant ou neuf) :
		       & IMAGE( CODI.CUR_LEVEL ) & ", " & REC_VAR & ", " );		--| egalite exigee (LRM 5.2), avant d'ecrire
		  CODI.REGIONS_PATH( DISCR_ID );
		  PUT_LINE( PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
		  CODE_EXP( COMP_EXP );
		  PUT_LINE( tab & "CNE" );
		  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
		end if;

```


## `expander-declarations.adb`

### COMPILE_RECORD_VAR : refus de l'étape 3 restreint aux variables non contraintes d'un type à défauts

**Ancre**

```ada
        TYPE_NAME_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );

      begin
```

**Bloc à remplacer**

```ada
        if  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then							--| option B, etape 1 : objet CONTRAINT sans
	if  TYPE_SPEC.TY /= DN_CONSTRAINED_RECORD  then							--| initialisation ; le reste est refuse
	  CODI.TROU( "COMPILE_RECORD_VAR record dynamique non contraint (taille max : etape 3)", VC_NAME );	--| bruyamment
	elsif  INIT_EXP /= TREE_VOID  then
	  CODI.TROU( "COMPILE_RECORD_VAR record dynamique initialise (etape 2)", VC_NAME );
	end if;
```

**Bloc à insérer à la place**

```ada
        if  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )						--| option B : objet NON CONTRAINT = variable d'un
        and then  TYPE_SPEC.TY /= DN_CONSTRAINED_RECORD						--| type a defauts : sa taille est le MAXIMUM
        and then  ( INIT_EXP = TREE_VOID							--| (etape 3).  Une constante, ou une variable
		  or else  ( VC_NAME.TY /= DN_CONSTANT_ID						--| initialisee d'un type sans defauts, est
			   and then  CODI.A_DISCRIMINANTS_PAR_DEFAUT( TYPE_SPEC ) ) )			--| contrainte par sa valeur (LRM 3.7.2).
        then
	CODI.TROU( "COMPILE_RECORD_VAR record dynamique non contraint (taille max : etape 3)", VC_NAME );
```

### COMPILE_RECORD_VAR : objet dynamique initialisé (agrégat : objet neuf puis remplissage ; expression : copie)

**Ancre**

```ada
        end if;
        DB( CD_COMPILED,  VC_NAME, TRUE );

```

**Bloc à remplacer**

```ada
        if  INIT_EXP.TY = DN_AGGREGATE  then
```

**Bloc à insérer à la place**

```ada
        if  INIT_EXP /= TREE_VOID  and then  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then
			--| Option B : objet dynamique INITIALISE.
			--| Agregat : objet neuf dont les discriminants sont ceux de l'agregat
			--| (tete de SM_NORMALIZED_COMP_S), puis remplissage complet.
			--| Expression : copie integrale (__TAILLE de la SOURCE) -- les OFS
			--| des descripteurs sont relatifs, la copie est donc coherente.
			--| (Controle de discriminants, LRM 4.6/5.2 : a faire.)
	if  INIT_EXP.TY = DN_AGGREGATE  then
	  CODE_OBJET_DYNAMIQUE( TYPE_SPEC, LIST( D( SM_NORMALIZED_COMP_S, INIT_EXP ) ), SUR_LE_TAS => FALSE );
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	  EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );						-- consomme @objet
	else
	  declare
	    SRC		:constant STRING	:= "__SRC" & NEW_LABEL;
	    BASE_REC	: TREE		:= CODI.FULL_TYPE_VIEW( TYPE_SPEC );
	  begin
	    if  BASE_REC.TY = DN_CONSTRAINED_RECORD  then
	      BASE_REC := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
	    end if;
	    PUT_LINE( "VAR " & SRC & ", Q" );
	    EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( INIT_EXP );					-- @data source (regle n 112)
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC );
	    PUT( tab & "LID" & tab & LVL_STR & ", " & SRC & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );
	    PUT_LINE( tab & "CO_VAR" );
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );			-- @DST
	    PUT( tab & "LID" & tab & LVL_STR & ", " & SRC & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );					-- LEN
	    PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & SRC );					-- @SRC
	    PUT_LINE( tab & "BLKMOV" );
	  end;
	end if;

        elsif  INIT_EXP.TY = DN_AGGREGATE  then
```

### COMPILE_RECORD_VAR : discriminants d'une vue contrainte à base PRIVÉE (correctif : ils n'étaient pas écrits)

**Ancre**

```ada
	  USE_NORM	: BOOLEAN := FALSE;
	begin
	  if  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  then
```

**Bloc à remplacer**

```ada
	    BASE_REC     := D( SM_BASE_TYPE, TYPE_SPEC );
	    DSCRMT_EXP_S := LIST( D( SM_NORMALIZED_DSCRMT_S, TYPE_SPEC ) );
```

**Bloc à insérer à la place**

```ada
	    BASE_REC     := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) );			-- base PRIVEE possible : sans percage,
	    DSCRMT_EXP_S := LIST( D( SM_NORMALIZED_DSCRMT_S, TYPE_SPEC ) );			-- les discriminants n'etaient pas ecrits
```

### CODE_OBJET_DYNAMIQUE (nouveau, après CODE_INIT_DESCRIPTEURS)

**Ancre**

```ada
	----------------------


```

**Bloc à insérer après l'ancre**

```ada
			--------------------
  procedure		CODE_OBJET_DYNAMIQUE	( REC_TYPE :TREE; DSCRMT_EXP_S :SEQ_TYPE; SUR_LE_TAS :BOOLEAN )
  is			--------------------
	-- Option B.  Fabrique un objet record dynamique NEUF et laisse son adresse :
	--   1. partie statique temporaire dans le cadre ;
	--   2. discriminants : les premieres expressions de DSCRMT_EXP_S, dans
	--      l'ordre des discriminants (SM_NORMALIZED_DSCRMT_S d'une vue
	--      contrainte, ou SM_NORMALIZED_COMP_S d'un agregat : discriminants en tete) ;
	--      liste VIDE : valeurs par defaut des discriminants ;
	--   3. CODE_INIT_DESCRIPTEURS ;
	--   4. bloc de __TAILLE octets (co-pile, ou tas pour un allocateur) et copie
	--      de la partie statique.
	-- Les autres composants restent a remplir (agregat, valeurs par defaut).

    BASE_REC		: TREE		:= CODI.FULL_TYPE_VIEW( REC_TYPE );
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    TMP			:constant STRING	:= "__DYN" & NEW_LABEL;
    BASE_NAME		: TREE;
    EXPS		: SEQ_TYPE	:= DSCRMT_EXP_S;
    DSCRMT_DECL_S		: SEQ_TYPE;
    DSCRMT_DECL		: TREE;
    ID_S		: SEQ_TYPE;
    DISCR_ID		: TREE;
    EXP			: TREE;
  begin
    if  BASE_REC.TY = DN_CONSTRAINED_RECORD  then
      BASE_REC := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
    end if;
    BASE_NAME := D( XD_SOURCE_NAME, BASE_REC );

    -- 1. partie statique temporaire
    PUT( "VAR " & TMP & "__dat, " );
    REGIONS_PATH( BASE_NAME );
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".size" );
    PUT_LINE( "VAR " & TMP & "_disp, Q" );
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & TMP & "__dat" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & TMP & "_disp" );

    -- 2. discriminants
    DSCRMT_DECL_S := LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
    while  not IS_EMPTY( DSCRMT_DECL_S )  loop
      POP( DSCRMT_DECL_S, DSCRMT_DECL );
      ID_S := LIST( D( AS_SOURCE_NAME_S, DSCRMT_DECL ) );
      while  not IS_EMPTY( ID_S )  loop
        POP( ID_S, DISCR_ID );
        if  IS_EMPTY( EXPS )  then									-- liste vide : valeurs par DEFAUT
	EXP := D( SM_INIT_EXP, DISCR_ID );								-- (new R : objet alloue contraint
	if  EXP = TREE_VOID  or else  EXP = TREE_NIL  then						--  par ses defauts, LRM 4.8)
	  CODI.TROU( "CODE_OBJET_DYNAMIQUE discriminant sans valeur", DISCR_ID );
	end if;
        else
	POP( EXPS, EXP );
        end if;
        EXPRESSIONS.CODE_EXP( EXP );
        PUT( tab & "SI" & CODI.OPER_SIZ_CHAR( D( SM_OBJ_TYPE, DISCR_ID ) ) & tab & LVL_STR & ", " & TMP & "_disp, " );
        REGIONS_PATH( DISCR_ID );
        PUT_LINE( PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
      end loop;
    end loop;

    -- 3. descripteurs et __TAILLE
    CODE_INIT_DESCRIPTEURS( BASE_REC, CODI.CUR_LEVEL, TMP & "_disp" );

    -- 4. bloc et copie de la partie statique
    PUT( tab & "LID" & tab & LVL_STR & ", " & TMP & "_disp, " );
    REGIONS_PATH( BASE_NAME );
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );
    if  SUR_LE_TAS  then
      PUT_LINE( tab & "HEAP_ALLOC" );
    else
      PUT_LINE( tab & "CO_VAR" );
    end if;
    PUT_LINE( tab & "DUP" );									-- @DST (reste : @objet)
    PUT( tab & "LI" & tab );
    REGIONS_PATH( BASE_NAME );
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".size" );						-- LEN
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & TMP & "__dat" );				-- @SRC
    PUT_LINE( tab & "BLKMOV" );

  end	CODE_OBJET_DYNAMIQUE;
	--------------------


```


## `expander-declarations-types_decls.adb`

### PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC : refus d'un tableau de records dynamiques (étape 3)

**Ancre**

```ada
      COMP_TYPE := D( SM_TYPE_SPEC, COMP_TYPE );
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  CODI.EST_RECORD_DYNAMIQUE( COMP_TYPE )  then						--| option B : pas de taille d'ELEMENT statique
      CODI.TROU( "PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC tableau de records dynamiques (taille max : etape 3)", COMP_TYPE );
    end if;

```


## `expander-instructions.adb`

### CODE_ASSIGN, destination .all : LEN empilé au bon moment (correctif) ; record dynamique

**Ancre**

```ada
	EXPRESSIONS.CODE_OBJECT_ADDRESS( DST_NAME );							-- @objet designe

	if  DST_TYPE.TY = DN_RECORD  then
```

**Bloc à remplacer**

```ada
	  PUT( tab & "LI" & tab );
	  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, DST_TYPE ) );

	  PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, DST_TYPE ) ) ) & ".size" );
	  if  SRC_EXP.TY = DN_AGGREGATE  then
	    EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, DST_TYPE );

	  else
```

**Bloc à insérer à la place**

```ada
	  if  SRC_EXP.TY = DN_AGGREGATE  then								--| LEN n'est empile que pour BLKMOV : avant,
	    EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, DST_TYPE );						--| CODE_AGGREGATE le prenait pour @DST

	  elsif  CODI.EST_RECORD_DYNAMIQUE( DST_TYPE )  then						--| option B : LEN = __TAILLE de la source
	    EXPRESSIONS.CODE_COPIE_RECORD_DYNAMIQUE( SRC_EXP, DST_TYPE );

	  else
	    PUT( tab & "LI" & tab );
	    CODI.REGIONS_PATH( D( XD_SOURCE_NAME, DST_TYPE ) );
	    PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, DST_TYPE ) ) ) & ".size" );
```

### CODE_ASSIGN, destination objet : record dynamique

**Ancre**

```ada
	    if  SRC_EXP.TY = DN_AGGREGATE  then
	      EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, REC_TYPE );

```

**Bloc à insérer après l'ancre**

```ada
	    elsif  CODI.EST_RECORD_DYNAMIQUE( REC_TYPE )  then						--| option B : LEN = __TAILLE de la source
	      EXPRESSIONS.CODE_COPIE_RECORD_DYNAMIQUE( SRC_EXP, REC_TYPE );

```

