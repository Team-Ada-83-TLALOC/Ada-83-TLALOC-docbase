# Lot 90 : clauses de représentation (chapitre 13)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### Déclarations : DISPOSITION_ALIGNEE, ALIGNEE

**Ancre**

```ada
    EST_DYNAMIQUE		: BOOLEAN			:= FALSE;				--| composant(s) dependant d'un discriminant (option B)


    function  STATIC_TYPE_SIZE_BITS	( T :TREE )	return NATURAL;
    function  STATIC_TYPE_ALIGN_BYTES	( T :TREE )	return NATURAL;					--| alignement du composant elementaire : 1/2/4/8
    function  STATIC_RECORD_SIZE_BITS	( REC :TREE )	return NATURAL;
```

**Bloc à insérer après l'ancre**

```ada
    procedure DISPOSITION_ALIGNEE	( REC :TREE;  EMETTRE :BOOLEAN;  TAILLE :out NATURAL );		--| lot 90
    ALIGNEE		: BOOLEAN			:= FALSE;				--| lot 90 : clause de record alignee
```

### STATIC_RECORD_SIZE_BITS : taille d'une clause alignée

**Ancre**

```ada

    begin
      if  REC_SPEC.TY /= DN_RECORD  then
	return 0;
      end if;

```

**Bloc à insérer après l'ancre**

```ada
      if  REPRESENTED_ITEMS.EST_REP_ALIGNEE( REC_SPEC )  then					--| lot 90 : disposition de la clause
	DISPOSITION_ALIGNEE( REC_SPEC, FALSE, SIZE );
	return  SIZE;
      end if;

```

### DISPOSITION_ALIGNEE (nouveau)

**Ancre**

```ada

      return 8;								-- DN_FLOAT, DN_ACCESS, DN_RECORD, autres

    end	STATIC_TYPE_ALIGN_BYTES;
	-----------------------

```

**Bloc à insérer après l'ancre**

```ada

			-------------------
    procedure		DISPOSITION_ALIGNEE	( REC :TREE;  EMETTRE :BOOLEAN;  TAILLE :out NATURAL )
    is			-------------------
	--| Lot 90 (LRM 13.4) : disposition d'un record a clause ALIGNEE
	--| (REPRESENTED_ITEMS.EST_REP_ALIGNEE).  Composants de la clause par
	--| octets croissants, a l'octet de la clause, trous combles (__BOURRE<k>,
	--| alignement 1) ; composants hors clause ensuite, alignement ordinaire.
	--| Le stockage d'un composant est celui d'un record ordinaire (octets
	--| entiers) : deux composants dont les octets se chevauchent -> TROU
	--| (clause non prise en charge).  TAILLE en bits ; EMETTRE : STATOFS.
      MAXI	:constant		:= 64;
      type	T_IDS	is array( 1 .. MAXI ) of TREE;
      type	T_ENT	is array( 1 .. MAXI ) of INTEGER;
      IDS	: T_IDS;
      OCT	: T_ENT;									-- octet de la clause ; -1 hors clause ; -2 pose
      LG	: T_ENT;									-- octets occupes
      N	: NATURAL		:= 0;
      CUMUL	: NATURAL		:= 0;									-- bits
      NB_PAD	: NATURAL		:= 0;

		-------
      procedure	AJOUTER	( ID :TREE )
      is		-------
        B	: NATURAL		:= STATIC_TYPE_SIZE_BITS( D( SM_OBJ_TYPE, ID ) );
        TROUVE	: BOOLEAN;
        PREMIER, DERNIER	: INTEGER;
      begin
        if  N = MAXI  then
	if  EMETTRE  then  TROU( "DISPOSITION_ALIGNEE : plus de 64 composants", ID );  end if;
	return;
        end if;
        N := N + 1;
        IDS( N ) := ID;
        if  B < CODI.STORAGE_UNIT  then
	B := CODI.STORAGE_UNIT;
        end if;
        LG( N ) := ( B + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT;
        REPRESENTED_ITEMS.COMPOSANT_DANS_CLAUSE( REC, ID, TROUVE, OCT( N ), PREMIER, DERNIER );
        if  not TROUVE  then
	OCT( N ) := -1;
        end if;
      end	AJOUTER;
	-------

		-----
      procedure	POSER	( K :POSITIVE;  ALIGN :NATURAL )
      is		-----
      begin
        if  EMETTRE  then
	PUT_LINE( "STATOFS " & PRINT_NAME( D( LX_SYMREP, IDS( K ) ) ) & ','
		& INTEGER'IMAGE( LG( K ) ) & ',' & INTEGER'IMAGE( ALIGN ) );
        end if;
        CUMUL := CUMUL + LG( K ) * CODI.STORAGE_UNIT;
      end	POSER;
	-----

    begin
      declare
        L	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, REC ) );
        DECL	: TREE;
        IDL	: SEQ_TYPE;
        ID	: TREE;
      begin
        while  not IS_EMPTY( L )  loop
	POP( L, DECL );
	IDL := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	while  not IS_EMPTY( IDL )  loop
	  POP( IDL, ID );
	  AJOUTER( ID );
	end loop;
        end loop;
        L := LIST( D( AS_DECL_S, D( SM_COMP_LIST, REC ) ) );
        while  not IS_EMPTY( L )  loop
	POP( L, DECL );
	if  DECL.TY /= DN_NULL_COMP_DECL  then
	  IDL := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  while  not IS_EMPTY( IDL )  loop
	    POP( IDL, ID );
	    AJOUTER( ID );
	  end loop;
	end if;
        end loop;
      end;

      loop												-- clause : octets croissants
        declare
	K	: NATURAL		:= 0;
        begin
	for  J  in  1 .. N  loop
	  if  OCT( J ) >= 0  and then  ( K = 0  or else  OCT( J ) < OCT( K ) )  then
	    K := J;
	  end if;
	end loop;
	exit  when  K = 0;
	if  OCT( K ) * CODI.STORAGE_UNIT < CUMUL  then
	  if  EMETTRE  then
	    TROU( "DISPOSITION_ALIGNEE : octets de composants chevauches", IDS( K ) );
	  end if;
	elsif  OCT( K ) * CODI.STORAGE_UNIT > CUMUL  then
	  NB_PAD := NB_PAD + 1;
	  if  EMETTRE  then
	    PUT_LINE( "STATOFS __BOURRE" & IMAGE( NB_PAD ) & ','
		    & INTEGER'IMAGE( OCT( K ) - CUMUL / CODI.STORAGE_UNIT ) & ", 1" );
	  end if;
	  CUMUL := OCT( K ) * CODI.STORAGE_UNIT;
	end if;
	POSER( K, 1 );
	OCT( K ) := -2;
        end;
      end loop;

      for  K  in  1 .. N  loop										-- hors clause
        if  OCT( K ) = -1  then
	ALIGN_STATIC_BITS( CUMUL, D( SM_OBJ_TYPE, IDS( K ) ) );
	POSER( K, STATIC_TYPE_ALIGN_BYTES( D( SM_OBJ_TYPE, IDS( K ) ) ) );
        end if;
      end loop;

      TAILLE := CUMUL;

    end	DISPOSITION_ALIGNEE;
	-------------------

```

### CODE_RECORD_DECL : clause alignée ?

**Ancre**

```ada
    end if;

    if  REPRESENTED_ITEMS.HAS_RECORD_REP( TYPE_SPEC )  then
      REPRESENTED_ITEMS.CODE_REPRESENTED_RECORD_DECL( TYPE_ID, TYPE_SPEC );
      return;
    end if;
```

**Bloc à insérer après l'ancre**

```ada
    ALIGNEE := REPRESENTED_ITEMS.EST_REP_ALIGNEE( TYPE_SPEC );
```

### TRAITER_LES_DISCRIMINANTS : disposition alignée

**Ancre**

```ada
			-------------------------
			TRAITER_LES_DISCRIMINANTS:
    declare
      DSCRMT_DECL_S		: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, TYPE_SPEC ) );		--| lot 33 : discriminants HERITES compris (TYPE D IS NEW R)
      DSCRMT_DECL		: TREE;
    begin
```

**Bloc à remplacer**

```ada
      while  not IS_EMPTY( DSCRMT_DECL_S )  loop
```

**Bloc à insérer à la place**

```ada
      if  ALIGNEE  then										--| lot 90 : discriminants et champs
        DISPOSITION_ALIGNEE( TYPE_SPEC, TRUE, STATIC_SIZE );						--| aux octets de la clause
      end if;
      while  not ALIGNEE  and then  not IS_EMPTY( DSCRMT_DECL_S )  loop
```

### TRAITER_LES_CHAMPS : champs déjà posés

**Ancre**

```ada
			----------------

      end TRAITER_COMP_LIST;
	-----------------

    begin
```

**Bloc à remplacer**

```ada
      TRAITER_COMP_LIST( D( SM_COMP_LIST, TYPE_SPEC ) );
```

**Bloc à insérer à la place**

```ada
      if  not ALIGNEE  then										--| lot 90 : deja pose
        TRAITER_COMP_LIST( D( SM_COMP_LIST, TYPE_SPEC ) );
      end if;
```

### CODE_ACCESS_DECL : compteur de collection COLL__

**Ancre**

```ada
    PUT_LINE( "VAR SIZ__, D" );									-- VAR taille de patron
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );							-- Adresse debut de patron
    PUT_LINE( tab & "SA"  & tab & LVL_STR & ", use__info" );
    PUT_LINE( tab & "LI"  & tab & IMAGE( CODI.ADDR_SIZE * CODI.STORAGE_UNIT ) );
    PUT_LINE( tab & "SD"  & tab & LVL_STR & ", SIZ__" );							-- Taille de patron

```

**Bloc à insérer après l'ancre**

```ada
    if  D( SM_STORAGE_SIZE, TYPE_SPEC ) /= TREE_VOID  then						--| lot 90 : compteur de la collection
      PUT_LINE( "VAR COLL__, Q" );									--| a clause T'STORAGE_SIZE (octets
      PUT_LINE( tab & "LI" & tab & '0' );								--| alloues ; ALLOCATEURS.ALLOUER)
      PUT_LINE( tab & "SQ" & tab & LVL_STR & ", COLL__" );
    end if;

```


## `expander-declarations.adb`

### CODE_RECORD_REP : at mod absent

**Ancre**

```ada
			--| Les clauses de COMPOSANTS sont traitees par represented_items
			--| via les ATTRIBUTS du type (n 117) : le noeud REP en position
			--| de declaration n'a rien a emettre.  Seule la clause
			--| d'ALIGNEMENT (at mod) reste non couverte : TROU si presente.
    if  D( AS_ALIGNMENT_CLAUSE, RECORD_REP ) /= TREE_VOID
    and then  D( AS_ALIGNMENT_CLAUSE, RECORD_REP ) /= TREE_NIL
```

**Bloc à remplacer**

```ada
    then
```

**Bloc à insérer à la place**

```ada
    and then  D( AS_EXP, D( AS_ALIGNMENT_CLAUSE, RECORD_REP ) ) /= TREE_VOID				--| lot 90 : noeud d'alignement toujours
    then												--| present, expression vide sans at mod
```

### EXTRAIRE_TAILLE (nouveau)

**Ancre**

```ada
	else
	  PUT_LINE( tab & 'S' & OPER_SIZ_CHAR( T ) & tab & IMAGE( CODI.CUR_LEVEL ) & ", -" & CELLULE );
	end if;
        end	TRADUIRE;
	--------

```

**Bloc à insérer après l'ancre**

```ada
			--------------
        procedure	EXTRAIRE_TAILLE	( T :TREE )
        is		--------------
		--| Lot 90 (LRM 13.2, 13.10.2) : cible scalaire a clause T'SIZE (taille non
		--| multiple de l'octet) : sa valeur est portee par ses T'SIZE bits -- champ
		--| extrait, signe ou non selon le type (cd1009a/i : LENGTH_CHECK, 5 bits).
	BITS	: INTEGER;
        begin
	if  not ( T.TY = DN_INTEGER  or else  T.TY = DN_ENUMERATION )  then
	  return;
	end if;
	BITS := DI( CD_IMPL_SIZE, T );
	if  BITS > 0  and then  BITS mod CODI.STORAGE_UNIT /= 0  and then  BITS < 64  then
	  PUT_LINE( tab & "LI" & tab & '0' );
	  PUT_LINE( tab & "LI" & tab & IMAGE( BITS ) );
	  if  T.TY = DN_ENUMERATION
	    or else  ( D( SM_RANGE, T ) /= TREE_VOID  and then  D( SM_RANGE, T ).TY = DN_RANGE		--| signe : borne basse du
		     and then  CODI.VALEUR_OU_VIDE( D( AS_EXP1, D( SM_RANGE, T ) ) ) /= TREE_VOID	--| SOUS-TYPE (0 .. 7 sur
		     and then  DI( SM_VALUE, D( AS_EXP1, D( SM_RANGE, T ) ) ) >= 0 )		--| 3 bits : non signe)
	  then
	    PUT_LINE( tab & "UBFX" );
	  else
	    PUT_LINE( tab & "SBFX" );
	  end if;
	end if;
        end	EXTRAIRE_TAILLE;
		---------------

```

### Conversion non contrôlée composite vers scalaire

**Ancre**

```ada
        elsif  IS_COMPOSITE( SRC_TYPE )
	and then  ( DST_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( DST_TYPE ) )
        then
	PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -S_ofs" );				-- source composite : adresse du doublet
	PUT_LINE( tab & "LA" );
	PUT_LINE( tab & OPER_LOAD_STR( DST_TYPE ) );						-- octets bruts a la taille de la cible
```

**Bloc à remplacer**

```ada
	PUT_LINE( tab & "S" & OPER_SIZ_CHAR( DST_TYPE ) & tab & IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );
```

**Bloc à insérer à la place**

```ada
	EXTRAIRE_TAILLE( DST_TYPE );								--| lot 90
	PUT_LINE( tab & "SQ" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );			--| lot 90 : cellule entiere, valeur etendue (lue en Q)
```

### Conversion non contrôlée scalaire vers scalaire

**Ancre**

```ada

        elsif  ( SRC_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( SRC_TYPE ) )			--| lot 70 : scalaire vers scalaire
	and then  ( DST_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( DST_TYPE ) )
        then
	PUT_LINE( tab & "LVA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -S_ofs" );
	PUT_LINE( tab & OPER_LOAD_STR( DST_TYPE ) );
```

**Bloc à remplacer**

```ada
	PUT_LINE( tab & "S" & OPER_SIZ_CHAR( DST_TYPE ) & tab & IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );
```

**Bloc à insérer à la place**

```ada
	EXTRAIRE_TAILLE( DST_TYPE );								--| lot 90
	PUT_LINE( tab & "SQ" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );			--| lot 90 : cellule entiere, valeur etendue (lue en Q)
```


## `expander-expressions-allocateurs.adb`

### ALLOUER (nouveau)

**Ancre**

```ada

	-- Allocateurs : NEW T'(...) et NEW T, en-tetes des tableaux non contraints (Q1b).

  package CODI	renames EXPANDER.UTILS;
  use CODI;

```

**Bloc à insérer après l'ancre**

```ada
  COLLECTION	: TREE	:= TREE_VOID;						--| lot 90 : type d'acces de l'allocateur en cours


			-------
  procedure		ALLOUER
  is			-------
	--| Lot 90 (LRM 13.2, 4.8) : la taille (octets) est au sommet de pile.  Collection a
	--| clause T'STORAGE_SIZE (type d'acces ou ancetre, collection partagee par derivation) :
	--| le compteur COLL__ de son espace cumule les tailles allouees ; au-dela de la valeur
	--| de la clause (evaluee a l'emploi, comme 'STORAGE_SIZE) : STORAGE_ERROR (cd7205c).
    TS		: TREE	:= TREE_VOID;
    PRECEDENT	: TREE	:= TREE_VOID;
  begin
    if  COLLECTION /= TREE_VOID  then
      TS := FULL_TYPE_VIEW( COLLECTION );
    end if;
    while  TS /= TREE_VOID  and then  TS /= PRECEDENT
      and then  not ( TS.TY = DN_ACCESS  and then  D( SM_STORAGE_SIZE, TS ) /= TREE_VOID )
    loop
      PRECEDENT := TS;
      if  D( SM_BASE_TYPE, TS ) /= TREE_VOID  and then  D( SM_BASE_TYPE, TS ) /= TS  then
        TS := FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
      elsif  TS.TY = DN_ACCESS  and then  D( SM_DERIVED, TS ) /= TREE_VOID  then
        TS := FULL_TYPE_VIEW( D( SM_DERIVED, TS ) );
      end if;
    end loop;

    if  TS /= TREE_VOID  and then  TS.TY = DN_ACCESS  and then  D( SM_STORAGE_SIZE, TS ) /= TREE_VOID
      and then  D( XD_SOURCE_NAME, TS ).TY = DN_TYPE_ID
    then
      declare
        OK	:constant STRING	:= LABEL_STR( NEW_LABEL );
        NOM	: TREE		:= D( XD_SOURCE_NAME, TS );
        LVL	:constant STRING	:= IMAGE( DI( CD_LEVEL, TS ) );
      begin
        PUT_LINE( tab & "DUP" );
        PUT( tab & "LQ" & tab & LVL & ", " );
        REGIONS_PATH( NOM );
        PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, NOM ) ) & ".COLL__" );
        PUT_LINE( tab & "ADD" );
        PUT_LINE( tab & "DUP" );
        PUT( tab & "SQ" & tab & LVL & ", " );
        REGIONS_PATH( NOM );
        PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, NOM ) ) & ".COLL__" );
        CODE_EXP( D( SM_STORAGE_SIZE, TS ) );
        PUT_LINE( tab & "CGT" );
        PUT_LINE( tab & "BF" & tab & OK );
        PUT_LINE( tab & "LCA" & tab & "STANDARD.STORAGE_ERROR__exc.data_ptr" );
        PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_CURRENT_disp" );
        PUT_LINE( tab & "BRA" & tab & "STANDARD.exc_raise_" );
        PUT_LINE( OK & ':' );
      end;
    end if;
    PUT_LINE( tab & "HEAP_ALLOC" );
  end	ALLOUER;
	-------


```

### ALLOUER_EN_TETE_CONTRAINT : ALLOUER

**Ancre**

```ada
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "SD" & tab & LVL & ", __ASIZ" & N );						-- SIZ (bits)
    PUT_LINE( tab & "LI" & tab & "3" );
    PUT_LINE( tab & "SAR" );
    PUT_LINE( tab & "LI" & tab & IMAGE( H ) );
    PUT_LINE( tab & "ADD" );
```

**Bloc à remplacer**

```ada
    PUT_LINE( tab & "HEAP_ALLOC" );
```

**Bloc à insérer à la place**

```ada
    ALLOUER;
```

### ALLOUER_EN_TETE_COPIE : ALLOUER

**Ancre**

```ada

    CHAMP_SOURCE( "SIZ" );
    PUT_LINE( tab & "LI" & tab & "3" );
    PUT_LINE( tab & "SAR" );
    PUT_LINE( tab & "LI" & tab & IMAGE( H ) );
    PUT_LINE( tab & "ADD" );
```

**Bloc à remplacer**

```ada
    PUT_LINE( tab & "HEAP_ALLOC" );
```

**Bloc à insérer à la place**

```ada
    ALLOUER;
```

### ALLOUER_CONTRAINT_COPIE : ALLOUER ; QUALIFIED_ALLOCATOR (nom interne)

**Ancre**

```ada
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      end loop;
    end if;
    CHAMP_SOURCE( "SIZ" );
    PUT_LINE( tab & "LI" & tab & "3" );
    PUT_LINE( tab & "SAR" );
```

**Bloc à remplacer**

```ada
    PUT_LINE( tab & "HEAP_ALLOC" );
    PUT_LINE( tab & "DUP" );									-- @DST (reste : valeur d'acces)
    CHAMP_SOURCE( "SIZ" );
    PUT_LINE( tab & "LI" & tab & "3" );
    PUT_LINE( tab & "SAR" );
    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_D );
    PUT_LINE( tab & "BLKMOV" );
  end	ALLOUER_CONTRAINT_COPIE;
	-----------------------


				------------------------
  procedure			CODE_QUALIFIED_ALLOCATOR	( QUALIFIED_ALLOCATOR :TREE )
```

**Bloc à insérer à la place**

```ada
    ALLOUER;
    PUT_LINE( tab & "DUP" );									-- @DST (reste : valeur d'acces)
    CHAMP_SOURCE( "SIZ" );
    PUT_LINE( tab & "LI" & tab & "3" );
    PUT_LINE( tab & "SAR" );
    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_D );
    PUT_LINE( tab & "BLKMOV" );
  end	ALLOUER_CONTRAINT_COPIE;
	-----------------------


				------------------------
  procedure			QUALIFIED_ALLOCATOR	( QUALIFIED_ALLOCATOR :TREE )
```

### QUALIFIED_ALLOCATOR : ALLOUER

**Ancre**

```ada
	PUT_LINE( "VAR " & SRC & ", Q" );
	CODE_COMPOSITE_DATA_ADDRESS( D( AS_EXP, QUALIFIED ) );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC );
	PUT( tab & "LID" & tab & LVL & ", " & SRC & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );
```

**Bloc à remplacer**

```ada
	PUT_LINE( tab & "HEAP_ALLOC" );
```

**Bloc à insérer à la place**

```ada
	ALLOUER;
```

### QUALIFIED_ALLOCATOR : ALLOUER

**Ancre**

```ada
      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
      REGIONS_PATH( DESIG_NAME );
      PUT_LINE( DESIG_STR & ".SIZ__" );
      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
      PUT_LINE( tab & "DIV" );
    end if;
```

**Bloc à remplacer**

```ada
    PUT_LINE( tab & "HEAP_ALLOC" );
```

**Bloc à insérer à la place**

```ada
    ALLOUER;
```

### QUALIFIED_ALLOCATOR, SUBTYPE_ALLOCATOR (noms internes)

**Ancre**

```ada
      PUT_LINE( tab & "BLKMOV" );

    elsif  D( AS_EXP, QUALIFIED ).TY /= DN_VOID  then
      TROU( "CODE_QUALIFIED_ALLOCATOR init non faite (etait IGNOREE en silence)", D( AS_EXP, QUALIFIED ) );
    end if;

```

**Bloc à remplacer**

```ada
  end	CODE_QUALIFIED_ALLOCATOR;
	------------------------


				----------------------
  procedure			CODE_SUBTYPE_ALLOCATOR	( SUBTYPE_ALLOCATOR :TREE )
```

**Bloc à insérer à la place**

```ada
  end	QUALIFIED_ALLOCATOR;
	------------------------


				----------------------
  procedure			SUBTYPE_ALLOCATOR	( SUBTYPE_ALLOCATOR :TREE )
```

### SUBTYPE_ALLOCATOR : ALLOUER

**Ancre**

```ada
	EXP_S    := LIST( D( SM_NORMALIZED_DSCRMT_S, DESIG_TYPE ) );
	USE_NORM := TRUE;
        end if;
        PUT( tab & "LI" & tab );
        REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
        PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".size" );
```

**Bloc à remplacer**

```ada
        PUT_LINE( tab & "HEAP_ALLOC" );							-- @objet (valeur d'acces)
```

**Bloc à insérer à la place**

```ada
        ALLOUER;							-- @objet (valeur d'acces)
```

### SUBTYPE_ALLOCATOR : ALLOUER

**Ancre**

```ada
      begin
        DECLARATIONS.ELABORER_PATRON( NOM, DESIG_TYPE );
        CONTROLE_DESIGNE( DESIG_TYPE, NOM, D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR ) );			--| lot 84 : NEW T (c)
        PUT_LINE( tab & "LD" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & NOM & ".SIZ__" );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
```

**Bloc à remplacer**

```ada
        PUT_LINE( tab & "HEAP_ALLOC" );
        D( CD_LEVEL, DESIG_TYPE, TREE_VIRGIN );							--| a refaire a chaque codage du noeud
      end;

    else
      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
      REGIONS_PATH( DESIG_NAME );
      PUT_LINE( DESIG_STR & ".SIZ__" );
      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
      PUT_LINE( tab & "DIV" );
      PUT_LINE( tab & "HEAP_ALLOC" );
```

**Bloc à insérer à la place**

```ada
        ALLOUER;
        D( CD_LEVEL, DESIG_TYPE, TREE_VIRGIN );							--| a refaire a chaque codage du noeud
      end;

    else
      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
      REGIONS_PATH( DESIG_NAME );
      PUT_LINE( DESIG_STR & ".SIZ__" );
      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
      PUT_LINE( tab & "DIV" );
      ALLOUER;
```

### CODE_QUALIFIED_ALLOCATOR, CODE_SUBTYPE_ALLOCATOR : collection en cours (nouveaux)

**Ancre**

```ada
	PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & LEN );
	DECLARATIONS.CODE_INIT_IMPLICITE_TABLEAU( DESIG_TYPE, OBJ, LEN );
        end;
      end if;
    end if;

```

**Bloc à remplacer**

```ada
  end	CODE_SUBTYPE_ALLOCATOR;
	----------------------


	-----------
```

**Bloc à insérer à la place**

```ada
  end	SUBTYPE_ALLOCATOR;
	----------------------


	-----------
			------------------------
  procedure			CODE_QUALIFIED_ALLOCATOR	( QUALIFIED_ALLOCATOR :TREE )
  is				------------------------
    SAUVE	: constant TREE	:= COLLECTION;						--| lot 90 : allocateurs emboites
  begin
    COLLECTION := D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR );
    ALLOCATEURS.QUALIFIED_ALLOCATOR( QUALIFIED_ALLOCATOR );
    COLLECTION := SAUVE;
  end	CODE_QUALIFIED_ALLOCATOR;
	------------------------


			----------------------
  procedure			CODE_SUBTYPE_ALLOCATOR	( SUBTYPE_ALLOCATOR :TREE )
  is				----------------------
    SAUVE	: constant TREE	:= COLLECTION;
  begin
    COLLECTION := D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR );
    ALLOCATEURS.SUBTYPE_ALLOCATOR( SUBTYPE_ALLOCATOR );
    COLLECTION := SAUVE;
  end	CODE_SUBTYPE_ALLOCATOR;
	----------------------


```


## `expander-expressions-attributs.adb`

### CODE_IMAGE : vue complète, incomplet compris

**Ancre**

```ada
      -- Appel de la primitive Ada cachée de STANDARD.
      declare
        TS	: TREE	:= PREFIX_TYPE_SPEC;
      begin
      -- Depouiller les vues privees et remonter au type de BASE :
      -- 'IMAGE est un attribut du type de base (LRM 3.5.5).
```

**Bloc à remplacer**

```ada
        while  TS /= TREE_VOID
	and then  ( TS.TY = DN_PRIVATE  or else  TS.TY = DN_L_PRIVATE )  loop
	TS := D( SM_TYPE_SPEC, TS );
        end loop;
```

**Bloc à insérer à la place**

```ada
        if  TS /= TREE_VOID  then
	TS := CODI.VUE_COMPLETE( TS );							--| lot 90 : incomplet aussi (cd1009o)
        end if;
```

### CODE_BIT_ATTRIBUTE : clause du type du préfixe

**Ancre**

```ada
		--| clause de representation : valeurs de la clause (GET_COMPONENT_REP) ;
		--| sinon composant aligne sur l'octet : POSITION = deplacement STATOFS du
		--| composant (le symbole de CODE_SELECTED), FIRST_BIT = 0, LAST_BIT =
		--| C'SIZE - 1.  Composant dynamique (option B) : refus bruyant.
      CID		: TREE	:= D( SM_DEFN, D( AS_DESIGNATOR, RAW_PREFIX ) );
      OCTET, PREMIER, DERNIER, LARGEUR	: INTEGER;
```

**Bloc à remplacer**

```ada
    begin
      if  REPRESENTED_ITEMS.HAS_COMPONENT_REP( CID )  then
        REPRESENTED_ITEMS.GET_COMPONENT_REP( CID, OCTET, PREMIER, DERNIER, LARGEUR );
```

**Bloc à insérer à la place**

```ada
      TROUVE	: BOOLEAN;
    begin
      REPRESENTED_ITEMS.COMPOSANT_DANS_CLAUSE( D( SM_EXP_TYPE, D( AS_NAME, RAW_PREFIX ) ), CID,	--| lot 90 : clause du TYPE du prefixe
				    TROUVE, OCTET, PREMIER, DERNIER );		--| (derive a clause propre, cd4051b)
      if  not TROUVE  and then  REPRESENTED_ITEMS.HAS_COMPONENT_REP( CID )  then
        REPRESENTED_ITEMS.GET_COMPONENT_REP( CID, OCTET, PREMIER, DERNIER, LARGEUR );
        TROUVE := TRUE;
      end if;
      if  TROUVE  then
```


## `expander-expressions-conversions.adb`

### CODE_CONVERSION : changement de représentation (LRM 13.6)

**Ancre**

```ada
        when DN_RECORD | DN_CONSTRAINED_RECORD =>
			--| INTENTIONNEL (chantier C1, recensement auto-compilation du
			--| 28/07 -- 59 traversees ; set_util, sets prives derives) :
			--| conversion entre type DERIVE et parent, LRM 4.6 -- MEME
			--| representation, identite sur l'@doublet deja empile par
			--| CODE_EXP.  CODE_RANGE_CHECK aval : no-op (garde scalaire).
```

**Bloc à insérer après l'ancre**

```ada
	declare											--| lot 90 (LRM 13.6) : changement de
	  function  REP_DE ( T :TREE )  return TREE  is						--| representation EFFECTIVE : la clause
	    B	: TREE	:= FULL_TYPE_VIEW( T );						--| du type, sinon celle heritee du parent
	  begin											--| (DEFINTERP_TYPE is new TREE)
	    loop
	      if  B.TY = DN_CONSTRAINED_RECORD  then
	        B := FULL_TYPE_VIEW( D( SM_BASE_TYPE, B ) );
	      end if;
	      if  B.TY /= DN_RECORD  then
	        return  TREE_VOID;
	      end if;
	      if  D( SM_REPRESENTATION, B ) /= TREE_VOID
	        and then  D( SM_REPRESENTATION, B ).TY = DN_RECORD_REP
	      then
	        return  D( SM_REPRESENTATION, B );
	      end if;
	      if  D( SM_DERIVED, B ) = TREE_VOID  or else  D( SM_DERIVED, B ) = B  then
	        return  TREE_VOID;
	      end if;
	      B := FULL_TYPE_VIEW( D( SM_DERIVED, B ) );
	    end loop;
	  end  REP_DE;
	  function  MEMES ( RA, RB :TREE )  return BOOLEAN  is					--| meme disposition : la derivation COPIE
	    LA	: SEQ_TYPE;									--| la clause du parent (noeuds distincts)
	    LB	: SEQ_TYPE;
	    EA, EB	: TREE;
	    function  V ( E :TREE )  return INTEGER  is
	    begin
	      return  DI( SM_VALUE, E );
	    end  V;
	  begin
	    if  RA = RB  then
	      return  TRUE;
	    end if;
	    if  RA = TREE_VOID  or else  RB = TREE_VOID  then
	      return  FALSE;
	    end if;
	    LA := LIST( D( AS_COMP_REP_S, RA ) );
	    LB := LIST( D( AS_COMP_REP_S, RB ) );
	    while  not IS_EMPTY( LA )  and then  not IS_EMPTY( LB )  loop
	      POP( LA, EA );
	      POP( LB, EB );
	      if  EA.TY /= EB.TY  then
	        return  FALSE;
	      end if;
	      if  EA.TY = DN_COMP_REP
	        and then  ( PRINT_NAME( D( LX_SYMREP, D( AS_NAME, EA ) ) ) /= PRINT_NAME( D( LX_SYMREP, D( AS_NAME, EB ) ) )
		    or else  V( D( AS_EXP, EA ) ) /= V( D( AS_EXP, EB ) )
		    or else  V( D( AS_EXP1, D( AS_RANGE, EA ) ) ) /= V( D( AS_EXP1, D( AS_RANGE, EB ) ) )
		    or else  V( D( AS_EXP2, D( AS_RANGE, EA ) ) ) /= V( D( AS_EXP2, D( AS_RANGE, EB ) ) ) )
	      then
	        return  FALSE;
	      end if;
	    end loop;
	    return  IS_EMPTY( LA )  and then  IS_EMPTY( LB );
	  end  MEMES;
	  function  BASE_REC ( T :TREE )  return TREE  is
	    B	: TREE	:= FULL_TYPE_VIEW( T );
	  begin
	    if  B.TY = DN_CONSTRAINED_RECORD  then
	      B := FULL_TYPE_VIEW( D( SM_BASE_TYPE, B ) );
	    end if;
	    return  B;
	  end  BASE_REC;

	  procedure  RECOPIER_COMPOSANTS ( SRC_REC, TGT_REC :TREE )  is				--| copie composant par composant, des
	    TGT_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, TGT_REC ) ) );	--| deplacements de la source a ceux
	    SRC_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, SRC_REC ) ) );	--| de la cible, dans un objet du cadre
	    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    TMP	:constant STRING	:= "CHG_" & LABEL_STR( NEW_LABEL );
	    L	: SEQ_TYPE;
	    DECL	: TREE;
	    IDL	: SEQ_TYPE;
	    ID	: TREE;
	    procedure  UN ( ID :TREE )  is
	      NOM	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, ID ) );
	      C	:constant CHARACTER	:= OPER_SIZ_CHAR( D( SM_OBJ_TYPE, ID ) );
	    begin
	      PUT_LINE( tab & "LVA" & tab & LVL & ", " & TMP & "_dat" );
	      PUT( tab & "LVA" & tab & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, TGT_REC ) );
	      PUT_LINE( TGT_STR & '.' & NOM );
	      PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP & "_src" );			-- @doublet source
	      PUT_LINE( tab & "LA" );								-- donnees
	      PUT( tab & "LVA" & tab & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, SRC_REC ) );
	      PUT_LINE( SRC_STR & '.' & NOM );
	      PUT_LINE( tab & 'L' & C );
	      PUT_LINE( tab & 'S' & C );
	    end  UN;
	  begin
	    PUT_LINE( "VAR " & TMP & "_src, Q" );
	    PUT_LINE( "VAR " & TMP & "_disp, Q" );						-- doublet du resultat :
	    PUT_LINE( "VAR " & TMP & "__u, Q" );							-- donnees, patron de la cible
	    PUT( "VAR " & TMP & "_dat, " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, TGT_REC ) );
	    PUT_LINE( TGT_STR & ".size" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP & "_src" );				-- @doublet source
	    PUT_LINE( tab & "LVA" & tab & LVL & ", " & TMP & "_dat" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP & "_disp" );
	    PUT( tab & "LVA" & tab & IMAGE( DI( CD_LEVEL, TGT_REC ) ) & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, TGT_REC ) );
	    PUT_LINE( TGT_STR & ".SIZ__" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP & "__u" );
	    L := LIST( D( SM_DISCRIMINANT_S, TGT_REC ) );
	    while  not IS_EMPTY( L )  loop
	      POP( L, DECL );
	      IDL := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	      while  not IS_EMPTY( IDL )  loop
	        POP( IDL, ID );
	        UN( ID );
	      end loop;
	    end loop;
	    L := LIST( D( AS_DECL_S, D( SM_COMP_LIST, TGT_REC ) ) );
	    while  not IS_EMPTY( L )  loop
	      POP( L, DECL );
	      if  DECL.TY /= DN_NULL_COMP_DECL  then
	        IDL := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	        while  not IS_EMPTY( IDL )  loop
		POP( IDL, ID );
		UN( ID );
	        end loop;
	      end if;
	    end loop;
	    PUT_LINE( tab & "LVA" & tab & LVL & ", " & TMP & "_disp" );				-- @doublet converti
	  end  RECOPIER_COMPOSANTS;

	begin
	  if  not MEMES( REP_DE( SRC_TYPE ), REP_DE( TARGET_TYPE ) )  then
	    if  REPRESENTED_ITEMS.HAS_RECORD_REP( BASE_REC( SRC_TYPE ) )				--| modele compact, ou record non
	      or else  REPRESENTED_ITEMS.HAS_RECORD_REP( BASE_REC( TARGET_TYPE ) )			--| elementaire : non pris en charge
	      or else  not ( REPRESENTED_ITEMS.EST_REP_ALIGNEE( BASE_REC( SRC_TYPE ) )
		         or else  REP_DE( SRC_TYPE ) = TREE_VOID )
	      or else  not ( REPRESENTED_ITEMS.EST_REP_ALIGNEE( BASE_REC( TARGET_TYPE ) )
		         or else  REP_DE( TARGET_TYPE ) = TREE_VOID )
	      or else  not REPRESENTED_ITEMS.EST_ELEMENTAIRE( BASE_REC( SRC_TYPE ) )
	    then
	      TROU( "conversion de record avec changement de representation (LRM 13.6)", CONVERSION );
	    else
	      RECOPIER_COMPOSANTS( BASE_REC( SRC_TYPE ), BASE_REC( TARGET_TYPE ) );
	    end if;
	  end if;
	end;
```


## `expander-represented_items.adb`

### A_CLAUSE_RECORD, EST_ELEMENTAIRE, EST_REP_ALIGNEE (nouveaux)

**Ancre**

```ada

  end	REPRESENTED_RECORD_SIZE_BITS;
	----------------------------



```

**Bloc à remplacer**

```ada
			--------------
  function		HAS_RECORD_REP		( TYPE_SPEC :TREE )		return BOOLEAN
  is			--------------

```

**Bloc à insérer à la place**

```ada
			---------------
  function		A_CLAUSE_RECORD		( TYPE_SPEC :TREE )		return BOOLEAN
  is			---------------
	--| Lot 90 : presence BRUTE d'une clause de representation de record,
	--| quel que soit le modele (ancien corps de HAS_RECORD_REP).
```

### HAS_RECORD_REP, COMPOSANT_DANS_CLAUSE, HAS_COMPONENT_REP

**Ancre**

```ada
    if  TS.TY /= DN_RECORD  then
      return  FALSE;
    end if;

    return  D( SM_REPRESENTATION, TS ) /= TREE_VOID;

```

**Bloc à remplacer**

```ada
  end	HAS_RECORD_REP;
	--------------


			-----------------
  function		HAS_COMPONENT_REP		( COMP_ID :TREE )		return BOOLEAN
  is			-----------------
    REP	: TREE;

  begin
    if not ( COMP_ID.TY = DN_COMPONENT_ID  or else  COMP_ID.TY = DN_DISCRIMINANT_ID )  then
      return FALSE;
    end if;

```

**Bloc à insérer à la place**

```ada
  end	A_CLAUSE_RECORD;
	---------------


			---------------
  function		EST_ELEMENTAIRE		( TYPE_SPEC :TREE )		return BOOLEAN
  is			---------------
	--| Lot 90 : record sans partie variante dont composants et discriminants sont
	--| scalaires ou acces (disposition alignee, conversion avec changement de
	--| representation composant par composant).
    TS		: TREE	:= CODI.FULL_TYPE_VIEW( TYPE_SPEC );
    CL		: TREE;
    VP		: TREE;
    L		: SEQ_TYPE;
    DECL		: TREE;

		----------
    function	ELEMENTAIRE	( IDS :SEQ_TYPE )	return BOOLEAN
    is		----------
      L	: SEQ_TYPE	:= IDS;
      ID	: TREE;
      T	: TREE;
    begin
      while  not IS_EMPTY( L )  loop
        POP( L, ID );
        T := CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) );
        if  T = TREE_VOID  or else  not ( T.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( T ) )  then
	return  FALSE;
        end if;
      end loop;
      return  TRUE;
    end	ELEMENTAIRE;
	----------

  begin
    if  TS = TREE_VOID  or else  TS.TY /= DN_RECORD  then
      return  FALSE;
    end if;
    CL := D( SM_COMP_LIST, TS );
    if  CL = TREE_VOID  or else  CL = TREE_NIL  then
      return  FALSE;
    end if;
    VP := D( AS_VARIANT_PART, CL );
    if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
      return  FALSE;
    end if;
    L := LIST( D( AS_DECL_S, CL ) );
    while  not IS_EMPTY( L )  loop
      POP( L, DECL );
      if  DECL.TY /= DN_NULL_COMP_DECL
        and then  not ELEMENTAIRE( LIST( D( AS_SOURCE_NAME_S, DECL ) ) )
      then
        return  FALSE;
      end if;
    end loop;
    L := LIST( D( SM_DISCRIMINANT_S, TS ) );
    while  not IS_EMPTY( L )  loop
      POP( L, DECL );
      if  not ELEMENTAIRE( LIST( D( AS_SOURCE_NAME_S, DECL ) ) )  then
        return  FALSE;
      end if;
    end loop;
    return  TRUE;

  end	EST_ELEMENTAIRE;
	---------------


			---------------
  function		EST_REP_ALIGNEE		( TYPE_SPEC :TREE )		return BOOLEAN
  is			---------------
	--| Lot 90 (LRM 13.4) : clause de record ALIGNEE -- chaque composant de la
	--| clause commence au bit 0 de son octet, l'un au moins a un octet /= 0
	--| (le modele compact, mot unique a l'octet 0, garde les autres), record
	--| EST_ELEMENTAIRE.  Le record suit alors la disposition ORDINAIRE (STATOFS)
	--| aux octets de la clause (TYPES_DECLS.DISPOSITION_ALIGNEE) : agregats,
	--| affectation, egalite et passage de parametres sont ceux d'un record
	--| ordinaire.
    TS		: TREE	:= TYPE_SPEC;
    REP_S		: SEQ_TYPE;
    REP_ELEM	: TREE;
    UN_OCTET	: BOOLEAN	:= FALSE;

  begin
    if  not A_CLAUSE_RECORD( TS )  then
      return  FALSE;
    end if;
    TS := CODI.FULL_TYPE_VIEW( TS );
    if  not EST_ELEMENTAIRE( TS )  then
      return  FALSE;
    end if;

    REP_S := LIST( D( AS_COMP_REP_S, D( SM_REPRESENTATION, TS ) ) );
    while  not IS_EMPTY( REP_S )  loop
      POP( REP_S, REP_ELEM );
      if  REP_ELEM.TY = DN_COMP_REP  then
        if  STATIC_INTEGER_VALUE( D( AS_EXP1, D( AS_RANGE, REP_ELEM ) ) ) /= 0  then
	return  FALSE;
        end if;
        if  STATIC_INTEGER_VALUE( D( AS_EXP, REP_ELEM ) ) /= 0  then
	UN_OCTET := TRUE;
        end if;
      end if;
    end loop;

    return  UN_OCTET;

  end	EST_REP_ALIGNEE;
	---------------


			--------------
  function		HAS_RECORD_REP		( TYPE_SPEC :TREE )		return BOOLEAN
  is			--------------
	--| Lot 90 : record du modele COMPACT (mot unique) -- une clause alignee
	--| (EST_REP_ALIGNEE) suit les chemins ordinaires.
  begin
    return  A_CLAUSE_RECORD( TYPE_SPEC )  and then  not EST_REP_ALIGNEE( TYPE_SPEC );

  end	HAS_RECORD_REP;
	--------------


			--------------------
  procedure		COMPOSANT_DANS_CLAUSE	( REC_TYPE, COMP_ID :TREE;  TROUVE :out BOOLEAN;
						  BYTE_OFFSET, FIRST_BIT, LAST_BIT :out INTEGER )
  is			--------------------
	--| Lot 90 : position de COMP_ID (par son nom : composants copies par
	--| derivation) dans la clause du record REC_TYPE, quel que soit le modele.
    TS		: TREE	:= REC_TYPE;
    REP_S		: SEQ_TYPE;
    REP_ELEM	: TREE;
    ID		: TREE;
    WIDTH		: INTEGER;
  begin
    TROUVE := FALSE;
    BYTE_OFFSET := 0;  FIRST_BIT := 0;  LAST_BIT := 0;
    if  TS = TREE_VOID  then
      return;
    end if;
    TS := CODI.FULL_TYPE_VIEW( TS );
    while  TS.TY = DN_CONSTRAINED_RECORD  loop
      TS := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
    end loop;
    if  not A_CLAUSE_RECORD( TS )  then
      return;
    end if;
    REP_S := LIST( D( AS_COMP_REP_S, D( SM_REPRESENTATION, TS ) ) );
    while  not IS_EMPTY( REP_S )  loop
      POP( REP_S, REP_ELEM );
      if  REP_ELEM.TY = DN_COMP_REP
        and then  PRINT_NAME( D( LX_SYMREP, D( SM_DEFN, D( AS_NAME, REP_ELEM ) ) ) )
		= PRINT_NAME( D( LX_SYMREP, COMP_ID ) )
      then
        GET_COMP_REP_ELEM( REP_ELEM, ID, BYTE_OFFSET, FIRST_BIT, LAST_BIT, WIDTH );
        TROUVE := TRUE;
        return;
      end if;
    end loop;
  end	COMPOSANT_DANS_CLAUSE;
	--------------------


			-----------------
  function		HAS_COMPONENT_REP		( COMP_ID :TREE )		return BOOLEAN
  is			-----------------
    REP	: TREE;

  begin
    if not ( COMP_ID.TY = DN_COMPONENT_ID  or else  COMP_ID.TY = DN_DISCRIMINANT_ID )  then
      return FALSE;
    end if;

    declare										--| lot 90 : composant d'un record a
      OWNER	: TREE	:= D( XD_REGION, COMP_ID );					--| clause ALIGNEE = composant ordinaire
    begin
      if  OWNER /= TREE_VOID  and then  OWNER /= TREE_NIL
        and then  ( OWNER.TY = DN_TYPE_ID  or else  OWNER.TY = DN_PRIVATE_TYPE_ID  or else  OWNER.TY = DN_L_PRIVATE_TYPE_ID )
        and then  EST_REP_ALIGNEE( CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, OWNER ) ) )
      then
        return  FALSE;
      end if;
    end;

```


## `expander.adb`

### REPRESENTED_ITEMS : spécification

**Ancre**

```ada
  is

    function  REP_RECORD_USED_BITS		( TYPE_SPEC :TREE )		return INTEGER;

    function  REPRESENTED_RECORD_SIZE_BITS	( TYPE_SPEC :TREE )		return INTEGER;
    function  HAS_RECORD_REP			( TYPE_SPEC :TREE )		return BOOLEAN;
```

**Bloc à insérer après l'ancre**

```ada
    function  EST_REP_ALIGNEE			( TYPE_SPEC :TREE )		return BOOLEAN;	--| lot 90
    function  EST_ELEMENTAIRE			( TYPE_SPEC :TREE )		return BOOLEAN;	--| lot 90
    procedure COMPOSANT_DANS_CLAUSE		( REC_TYPE, COMP_ID :TREE;  TROUVE :out BOOLEAN;	--| lot 90
					  BYTE_OFFSET, FIRST_BIT, LAST_BIT :out INTEGER );
```


## `idl-sem_phase-gen_subs.adb`

### INSTANCE_A_RECOPIER, RECOPIER_INSTANCE (nouveaux)

**Ancre**

```ada

  end	COPIER_CORPS_GENERIQUE;
	--==================--



```

**Bloc à insérer après l'ancre**

```ada
			--==================--
	function		INSTANCE_A_RECOPIER	( ANCIEN :TREE; NODE_HASH :NODE_HASH_TYPE ) return BOOLEAN
  is
--|	LOT 90 : INSTANCE DECLAREE DANS LA SPECIFICATION D'UN PAQUETAGE GENERIQUE (cd3014f, cd3015e) : SON CORPS
--|	D'INSTANCE (XD_BODY) N'EST PAS UN NOEUD PROPRE AU CORPS EN COPIE ; LA COPIE DE LA SPECIFICATION LE REFAIT
--|	(RECOPIER_INSTANCE).  CELUI D'UNE INSTANCE DU CORPS GENERIQUE ENGLOBANT EST COPIE AVEC LUI (NOEUDS PROPRES)
    CORPS		: constant TREE	:= D( XD_BODY, ANCIEN );
  begin
    return  ( CORPS.TY = DN_SUBPROGRAM_BODY  or else  CORPS.TY = DN_PACKAGE_BODY )
      and then  not ( NODE_HASH.COPIE_CORPS  and then  EST_PROPRE( NODE_HASH, CORPS ) );

  end	INSTANCE_A_RECOPIER;
	--==================--



			--==================--
	procedure		RECOPIER_INSTANCE	( ANCIEN, NOUVEAU :TREE;
						  NODE_HASH	  :in out NODE_HASH_TYPE;
						  H	  :H_TYPE )
  is
--|	LOT 90 : COPIE DU CORPS DE L'INSTANCE NOUVEAU, IMAGE DE L'INSTANCE ANCIEN PAR LA COPIE EN COURS.  SA TABLE EST
--|	CELLE DE L'INSTANCE ANCIEN (INSTANCES), SANS LES NOEUDS PROPRES AU CORPS DU GENERIQUE (ILS SERONT RECOPIES),
--|	CHAQUE IMAGE REPRISE PAR LA TABLE DE LA COPIE EN COURS : L'ACTUEL D'UN FORMEL DEVIENT SA COPIE (P.HUE), LES
--|	NOEUDS DE LA SPECIFICATION D'INSTANCE LEURS COPIES, LE GENERIQUE A POUR IMAGE NOUVEAU
    INST		: ACCES_INSTANCE	:= INSTANCES;
    TABLE		: ACCES_HASH;
    GENERIQUE	: TREE		:= TREE_VOID;
    FICHE		: ACCES_FICHE;
    PARENT		: ACCES_HASH;
    NH		: NODE_HASH_TYPE;
    MAILLON		: TREE;

    function	IMAGE	( X :TREE ) return TREE
    is
      Y		: TREE		:= X;
    begin
      SEARCH_NODE_HASH( NODE_HASH, Y );
      if Y = X and then NODE_HASH.PARENT /= null then
	Y := TRADUIRE( NODE_HASH.PARENT, X );
	if Y /= X then
	  SEARCH_NODE_HASH( NODE_HASH, Y );
	end if;
      end if;
      return Y;
    end	IMAGE;

    procedure	REPRENDRE	( M :TREE )							--| LA PLUS ANCIENNE ENTREE D'ABORD
    is
    begin
      if M /= TREE_VOID then
	REPRENDRE( D( XD_SHORT, M ) );
	if not EST_PROPRE( NH, D( XD_PRIMARY, M ) ) then
	  INSERT_NODE_HASH( NH, IMAGE( D( XD_SECONDARY, M ) ), D( XD_PRIMARY, M ) );
	end if;
      end if;
    end	REPRENDRE;

  begin
    while INST /= null and then INST.UNIT_ID /= ANCIEN loop
      INST := INST.SUIVANTE;
    end loop;
    if INST = null then
      return;
    end if;
    TABLE := INST.HASH;
    for I in NODE_ARRAY_TYPE'RANGE loop
      MAILLON := TABLE.T.A( I );
      while MAILLON /= TREE_VOID loop
	if D( XD_SECONDARY, MAILLON ) = ANCIEN  and then  D( XD_PRIMARY, MAILLON ).TY = DN_GENERIC_ID  then
	  GENERIQUE := D( XD_PRIMARY, MAILLON );
	end if;
	MAILLON := D( XD_SHORT, MAILLON );
      end loop;
    end loop;
    if GENERIQUE = TREE_VOID then
      return;
    end if;
    CHERCHER_FICHE( GENERIQUE, FICHE, PARENT );
    if FICHE = null then
      return;
    end if;
    NH.AST_DEB := FICHE.AST_DEB;
    NH.AST_FIN := FICHE.AST_FIN;
    NH.SEM_DEB := FICHE.SEM_DEB;
    NH.SEM_FIN := FICHE.SEM_FIN;
    NH.AUTRES  := FICHE.AUTRES;
    NH.PARENT  := PARENT;
    for I in NODE_ARRAY_TYPE'RANGE loop
      REPRENDRE( TABLE.T.A( I ) );
    end loop;
    FAIRE_COPIE( NOUVEAU, FICHE, NH, H );

  end	RECOPIER_INSTANCE;
	--==================--



```


## `idl-sem_phase-newsnam.adb`

### REPLACE_SOURCE_NAME : corps d'instance refait

**Ancre**

```ada
        PUT_LINE( "NEWNAM.REPLACE_SOURCE_NAME : INVALID ID FOR GENERIC SUBSTITUTION" );
        raise Program_Error;

    end case;

	      -- SUBSTITUTE FOR THE ATTRIBUTES OF THE ID
```

**Bloc à remplacer**

```ada
    SUBSTITUTE_ATTRIBUTES( SOURCE_NAME, NODE_HASH, H );
```

**Bloc à insérer à la place**

```ada
    declare											--| LOT 90 : INSTANCE DECLAREE DANS
      RECOPIER	: constant BOOLEAN	:= DECL /= TREE_VOID					--| UNE SPECIFICATION GENERIQUE : SON
		and then  SOURCE_NAME.TY in CLASS_SUBPROG_PACK_NAME				--| CORPS D'INSTANCE EST REFAIT
		and then  D( SM_UNIT_DESC, OLD_NAME ).TY = DN_INSTANTIATION
		and then  INSTANCE_A_RECOPIER( OLD_NAME, NODE_HASH );
    begin
      if RECOPIER then
        D( XD_BODY, SOURCE_NAME, TREE_VOID );
      end if;
      SUBSTITUTE_ATTRIBUTES( SOURCE_NAME, NODE_HASH, H );
      if RECOPIER then
        RECOPIER_INSTANCE( OLD_NAME, SOURCE_NAME, NODE_HASH, H );
      end if;
    end;
```


## `idl-sem_phase-rep_clau.adb`

### RESOLVE_LENGTH_REP : 'SIZE sur la vue complète

**Ancre**

```ada
	  ERROR( D( LX_SRCPOS, EXP ), "STATIC EXPRESSION REQUIRED" );
	end if;
        end if;

        if  PREFIX_TYPE.TY in CLASS_SCALAR  then
	D( CD_IMPL_SIZE, PREFIX_TYPE, STATIC_VALUE );
```

**Bloc à remplacer**

```ada
---- 19/7/2026 VMO
	D( CD_IMPL_SIZE, D( SM_TYPE_SPEC, D( SM_DEFN, D( AS_NAME, ATTRIBUTE ) ) ), STATIC_VALUE );		-- A VERIFIER
----
        elsif  PREFIX_TYPE.TY = DN_TASK_SPEC  or  PREFIX_TYPE.TY in CLASS_UNCONSTRAINED  then
	D( SM_SIZE, PREFIX_TYPE, STATIC_VALUE );
        end if;
```

**Bloc à insérer à la place**

```ada
        elsif  PREFIX_TYPE.TY = DN_TASK_SPEC  or  PREFIX_TYPE.TY in CLASS_UNCONSTRAINED  then
	D( SM_SIZE, PREFIX_TYPE, STATIC_VALUE );
        end if;
---- 19/7/2026 VMO
	declare											-- LOT 90 : SOUS-TYPE NOMME, VUE
	  VUE	: TREE	:= D( SM_TYPE_SPEC, D( SM_DEFN, D( AS_NAME, ATTRIBUTE ) ) );		-- COMPLETE D'UN PRIVE OU D'UN
	begin											-- INCOMPLET (CD1009H/I/O/P/Q)
	  if  VUE.TY = DN_PRIVATE  or else  VUE.TY = DN_L_PRIVATE  then
	    VUE := D( SM_TYPE_SPEC, VUE );
	  elsif  VUE.TY = DN_INCOMPLETE  then
	    VUE := D( XD_FULL_TYPE_SPEC, VUE );
	  end if;
	  if  VUE /= TREE_VOID  and then  VUE.TY in CLASS_SCALAR  then
	    D( CD_IMPL_SIZE, VUE, STATIC_VALUE );
	  end if;
	end;
----
```


## `idl-sem_phase.adb`

### GEN_SUBS : spécification

**Ancre**

```ada
    procedure SUBSTITUTE		( NODE :in out TREE; NODE_HASH :in out NODE_HASH_TYPE;
				  H_IN :H_TYPE );
    procedure NOTER_CORPS_GENERIQUE	( GENERIC_ID :TREE; CORPS :TREE; SEM_DEB :INTEGER );
    procedure COPIER_CORPS_GENERIQUE	( UNIT_ID :TREE; GENERIC_ID :TREE;
				  NODE_HASH :in out NODE_HASH_TYPE; H_IN :H_TYPE );
    procedure FORMELS_TYPES_A_L_ACTUEL	( DECL_S :TREE; NODE_HASH :in out NODE_HASH_TYPE );
```

**Bloc à insérer après l'ancre**

```ada
    function  INSTANCE_A_RECOPIER	( ANCIEN :TREE; NODE_HASH :NODE_HASH_TYPE ) return BOOLEAN;		--| LOT 90 : INSTANCE DANS UNE
    procedure RECOPIER_INSTANCE	( ANCIEN, NOUVEAU :TREE; NODE_HASH :in out NODE_HASH_TYPE;		--| SPECIFICATION GENERIQUE
				  H :H_TYPE );
```

