# Lot 87 : test d'élaboration omis, accès nuls implicites, 'VALUE, compatibilité des intervalles, discriminants

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `bin/_standrd.adb` (exécutif)

### STANDARD : déclaration d'INTEGER_WIDTH (en fin de liste, étiquette L11)

**Ancre**

```ada
  function		ENUM_IMAGE	( IMAGES :STRING; REP :INTEGER )	return STRING;
  function		INTEGER_VALUE	( S :STRING )				return LONG_INTEGER;
  function		INTEGER_POW	( X, N : LONG_INTEGER )			return LONG_INTEGER;
  function		CONCAT_STRING	( L, R :STRING )			return STRING;
  function		ENUM_VALUE	( IMAGES :STRING; S :STRING )		return LONG_INTEGER;
  function		ENUM_WIDTH	( IMAGES :STRING; LO, HI :INTEGER )	return INTEGER;
```

**Bloc à insérer après l'ancre**

```ada
  function		INTEGER_WIDTH	( LO, HI :LONG_INTEGER )		return INTEGER;	-- lot 87
```

### INTEGER_VALUE : syntaxe complète d'un littéral entier

**Ancre**

```ada
  function		INTEGER_VALUE	( S :STRING )	return LONG_INTEGER
  is			-------------
  -- Primitive Ada cachee de 'VALUE des ENTIERS, reciproque
  -- d'INTEGER_IMAGE.  Appelee par le code genere : CODE_VALUE empile
  -- le lieu resultat (qword), puis @doublet de la chaine (l'argument,
  -- deja empile par l'appelant de la forme appel).
```

**Bloc à remplacer**

```ada
  -- LRM 3.5.5, SOUS-ENSEMBLE : blancs de tete/queue, signe optionnel,
  -- chiffres decimaux, soulignes admis (position non verifiee) ;
  -- base et exposant NON instruits ; chaine illicite ->
  -- CONSTRAINT_ERROR ; depassement 64 bits non controle (les valeurs
  -- du bootstrap viennent de PRINT_NUM).
    I		: INTEGER		:= S'FIRST;
    N		: LONG_INTEGER	:= 0;
    NEGATIVE	: BOOLEAN		:= FALSE;
    SOME_DIGIT	: BOOLEAN		:= FALSE;
  begin
    while  I <= S'LAST  and then  S(I) = ' '  loop				-- blancs de tete
      I := I + 1;
    end loop;

    if  I <= S'LAST  and then  ( S(I) = '-'  or else  S(I) = '+' )  then
      NEGATIVE := S(I) = '-';
      I := I + 1;
    end if;

    -- Accumulation en NEGATIF pour couvrir LONG_INTEGER'FIRST
    -- (le motif d'INTEGER_IMAGE).
    while  I <= S'LAST
    and then  (    ( S(I) >= '0'  and then  S(I) <= '9' )
	   or else  ( S(I) = '_'  and then  SOME_DIGIT ) )  loop
      if  S(I) /= '_'  then
        N := N * 10 - LONG_INTEGER( CHARACTER'POS( S(I) ) - CHARACTER'POS('0') );
        SOME_DIGIT := TRUE;
      end if;
      I := I + 1;
    end loop;

    while  I <= S'LAST  and then  S(I) = ' '  loop				-- blancs de queue
      I := I + 1;
    end loop;

    if  not SOME_DIGIT  or else  I <= S'LAST  then				-- rien lu, ou reliquat illicite
      raise CONSTRAINT_ERROR;
    end if;

    if  NEGATIVE  then
      return  N;
```

**Bloc à insérer à la place**

```ada
  -- LRM 3.5.5 (lot 87) : blancs de tete/queue, un signe optionnel, puis
  -- la syntaxe d'un litteral entier (LRM 2.4) : numeral, litteral base
  -- 2..16 delimite par # ou : (2.10), exposant E/e sans signe moins,
  -- soulignes entre deux chiffres seulement.  Chaine illicite ou
  -- depassement de LONG_INTEGER -> CONSTRAINT_ERROR.  Le resultat est
  -- du type de base : pas de controle du sous-type (c35503c/e).
    I		: INTEGER		:= S'FIRST;
    N		: LONG_INTEGER	:= 0;				-- accumule en NEGATIF
    B		: LONG_INTEGER	:= 10;
    E		: LONG_INTEGER	:= 0;
    NEGATIVE	: BOOLEAN		:= FALSE;
    DELIM		: CHARACTER;

    function	CHIFFRE	( C :CHARACTER )	return LONG_INTEGER
    is		-------
    begin
      if     C >= '0'  and then  C <= '9'  then  return  CHARACTER'POS( C ) - CHARACTER'POS( '0' );
      elsif  C >= 'A'  and then  C <= 'F'  then  return  CHARACTER'POS( C ) - CHARACTER'POS( 'A' ) + 10;
      elsif  C >= 'a'  and then  C <= 'f'  then  return  CHARACTER'POS( C ) - CHARACTER'POS( 'a' ) + 10;
      end if;
      return  -1;
    end	CHIFFRE;

    procedure	LIRE	( BASE :LONG_INTEGER; R :out LONG_INTEGER )	-- chiffre {[_] chiffre}
    is		----									-- valeur en NEGATIF
      V		: LONG_INTEGER	:= 0;
      DV		: LONG_INTEGER;
    begin
      loop
        if  I > S'LAST  then  raise CONSTRAINT_ERROR;  end if;
        DV := CHIFFRE( S(I) );
        if  DV < 0  or else  DV >= BASE  then  raise CONSTRAINT_ERROR;  end if;
        if  V < ( LONG_INTEGER'FIRST + DV ) / BASE  then  raise CONSTRAINT_ERROR;  end if;
        V := V * BASE - DV;
        I := I + 1;
        exit when  I > S'LAST;
        if  S(I) = '_'  then
	I := I + 1;									-- un chiffre doit suivre
        else
	DV := CHIFFRE( S(I) );
	exit when  DV < 0  or else  DV >= BASE;
        end if;
      end loop;
      R := V;
    end	LIRE;

  begin
    while  I <= S'LAST  and then  S(I) = ' '  loop				-- blancs de tete
      I := I + 1;
    end loop;

    if  I <= S'LAST  and then  ( S(I) = '-'  or else  S(I) = '+' )  then
      NEGATIVE := S(I) = '-';
      I := I + 1;
    end if;

    LIRE( 10, N );
    if  I <= S'LAST  and then  ( S(I) = '#'  or else  S(I) = ':' )  then	-- litteral base
      if  N < -16  or else  N > -2  then  raise CONSTRAINT_ERROR;  end if;
      B := -N;
      DELIM := S(I);
      I := I + 1;
      LIRE( B, N );
      if  I > S'LAST  or else  S(I) /= DELIM  then  raise CONSTRAINT_ERROR;  end if;
      I := I + 1;
    end if;

    if  I <= S'LAST  and then  ( S(I) = 'E'  or else  S(I) = 'e' )  then	-- exposant
      I := I + 1;
      if  I <= S'LAST  and then  S(I) = '+'  then  I := I + 1;  end if;
      LIRE( 10, E );
      if  N /= 0  then
        while  E < 0  loop								-- E en NEGATIF
	if  N < LONG_INTEGER'FIRST / B  then  raise CONSTRAINT_ERROR;  end if;
	N := N * B;
	E := E + 1;
        end loop;
      end if;
    end if;

    while  I <= S'LAST  and then  S(I) = ' '  loop				-- blancs de queue
      I := I + 1;
    end loop;

    if  I <= S'LAST  then  raise CONSTRAINT_ERROR;  end if;			-- reliquat illicite

    if  NEGATIVE  then
      return  N;
    elsif  N = LONG_INTEGER'FIRST  then
      raise CONSTRAINT_ERROR;
```

### INTEGER_WIDTH : corps

**Ancre**

```ada
    end loop;
    return  W;
  end	ENUM_WIDTH;
	----------


```

**Bloc à insérer après l'ancre**

```ada
			-------------
  function		INTEGER_WIDTH	( LO, HI :LONG_INTEGER )	return INTEGER
  is			-------------
  -- Lot 87 : 'WIDTH d'un sous-type ENTIER a bornes dynamiques (LRM 3.5.5) :
  -- plus longue image (signe ou blanc compris) des valeurs LO .. HI, atteinte
  -- a l'une des bornes ; 0 si l'intervalle est nul (c35503b).  Les bornes
  -- statiques sont pliees par l'expanseur.  Appel : lieu resultat, puis HI,
  -- LO (ordre inverse, comme ENUM_WIDTH).
    W1		: INTEGER;
    W2		: INTEGER;
  begin
    if  LO > HI  then
      return  0;
    end if;
    W1 := INTEGER_IMAGE( LO )'LENGTH;
    W2 := INTEGER_IMAGE( HI )'LENGTH;
    if  W1 > W2  then
      return  W1;
    end if;
    return  W2;
  end	INTEGER_WIDTH;
	-------------


```


## `expander-declarations-types_decls.adb`

### CODE_TYPE_DECL : accès contraint, patron du désigné avec sa contrainte source

**Ancre**

```ada
      declare
        TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
        DES	: TREE		:= D( SM_DESIG_TYPE, TYPE_SPEC );
      begin
        DI( CD_LEVEL,    TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
        DB( CD_COMPILED, TYPE_SPEC, TRUE );
```

**Bloc à remplacer**

```ada
        if  SUFFIXE_PORTEUR( DES ) = "__desig"  then							--| lot 82 : ACCESS T (c), designe tableau
```

**Bloc à insérer à la place**

```ada
        if  SUFFIXE_PORTEUR( DES ) = "__desig"
          and then  D( AS_TYPE_DEF, TYPE_DECL ).TY = DN_ACCESS_DEF					--| lot 87 : avec la contrainte SOURCE
        then											--| (compatibilite des intervalles, c36104a)
          DECLARATIONS.ELABORER_PATRON( TYPE_INFO_STR( DES ), DES,
			D( AS_CONSTRAINT, D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) ) ) );
        elsif  SUFFIXE_PORTEUR( DES ) = "__desig"  then						--| lot 82 : ACCESS T (c), designe tableau
```

### CODE_UNCONSTRAINED_ARRAY_DECL : composant record contraint contrôlé

**Ancre**

```ada
	---------------

  begin
    if  MARQUER  then										--| FALSE : sous-type sans contrainte, noeud
      DI( CD_LEVEL,	  TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );				--| PARTAGE avec le type de base
      DB( CD_COMPILED,  TYPE_SPEC, TRUE );
```

**Bloc à remplacer**

```ada
    end if;
```

**Bloc à insérer à la place**

```ada
      DECLARATIONS.CONTROLER_COMPATIBILITE( D( SM_COMP_TYPE, TYPE_SPEC ), ANONYME_SEUL => TRUE );	--| lot 87 : composant record contraint
    end if;											--| (LRM 3.6, 3.7.2 ; c37211a)
```

### COMPILE_ARRAY_TYPE_DIMENSION : MA_DIM, rang de la dimension

**Ancre**

```ada
						  HAS_RANGES :BOOLEAN )
    is		----------------------------

      IDX_TYPE		: TREE;
      SRC_RANGE		: TREE		:= TREE_VOID;
      DIM_NBR_STR		:constant STRING	:= IMAGE( DIM_NBR+1 );
```

**Bloc à insérer après l'ancre**

```ada
      MA_DIM		:constant NATURAL	:= DIM_NBR + 1;					--| lot 87 : DIM_NBR avance dans la recursion
```

### COMPILE_ARRAY_TYPE_DIMENSION : composant record contraint toujours contrôlé

**Ancre**

```ada
        begin
	ARRAY_STATIC_SIZE := ELEMENT_SIZ;
	PUT_LINE( "VAR _COMP_SIZ, D" );
	PUT_LINE( "VAR _FST_" & DIM_NBR_STR & ", D" );
	PUT_LINE( "VAR _LST_" & DIM_NBR_STR & ", D" );

```

**Bloc à remplacer**

```ada
	if  ELEMENT_SIZ > 0  and then  not CODI.EST_RECORD_DYNAMIQUE( COMP_TYPE )  then		--| lot 49 : composant record STATIQUE
	  DECLARATIONS.CONTROLER_COMPATIBILITE( COMP_TYPE, ANONYME_SEUL => TRUE );			--| contraint (LRM 3.6.1, 3.7.2)
	end if;
```

**Bloc à insérer à la place**

```ada
	DECLARATIONS.CONTROLER_COMPATIBILITE( COMP_TYPE, ANONYME_SEUL => TRUE );			--| lot 49 : composant record contraint
												--| (LRM 3.6.1, 3.7.2) ; lot 87 : aussi
												--| dynamique ou de taille inconnue
												--| (valeurs seules)
```

### COMPILE_ARRAY_TYPE_DIMENSION : compatibilité de l'intervalle d'indice

**Ancre**

```ada

        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( SRC_RANGE, IS_LAST => FALSE );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", _FST_" & DIM_NBR_STR );

        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( SRC_RANGE, IS_LAST => TRUE );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", _LST_" & DIM_NBR_STR );
```

**Bloc à insérer après l'ancre**

```ada
        declare											--| lot 87 (LRM 3.6.1) : bornes d'une
	BASE_IDX	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( BASE_TYPE ) ) );		--| contrainte d'indice non nulle dans le
	IDX_B	: TREE		:= TREE_VOID;							--| sous-type d'indice de la base, puis
	S_OK	: BOOLEAN;									--| dans la marque ecrite (c36104a/b) ;
	I_OK	: BOOLEAN;									--| intervalles statiques : decide ici
	S_LO, S_HI	: INTEGER;
	I_LO, I_HI	: INTEGER;
        begin
	for  K in 1 .. MA_DIM  loop
	  exit when  IS_EMPTY( BASE_IDX );
	  POP( BASE_IDX, IDX_B );
	end loop;
	if  IDX_B /= TREE_VOID  and then  IDX_B.TY = DN_INDEX
	  and then  DI( CD_IMPL_SIZE, FULL_TYPE_VIEW( D( SM_BASE_TYPE,					--| bornes rangees en D : indice de
			FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX_B ) ) ) ) ) <= 32			--| plus de 32 bits non controle (c36303a)
	then
	  IDX_B := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX_B ) );
	  STATIC_RANGE_BOUNDS( SRC_RANGE, S_OK, S_LO, S_HI );
	  STATIC_RANGE_BOUNDS( D( SM_RANGE, IDX_B ), I_OK, I_LO, I_HI );
	  if  S_OK  and then  I_OK  then
	    if  S_LO <= S_HI  and then  ( S_LO < I_LO  or else  S_HI > I_HI )  then
	      PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	    end if;
	  else
	    CODE_COMPATIBILITE_BORNES( IDX_B, IDX_B, "LD",
			LVL_STR & ", _FST_" & DIM_NBR_STR, LVL_STR & ", _LST_" & DIM_NBR_STR );
	  end if;
	else
	  IDX_B := TREE_VOID;
	end if;
	DECLARATIONS.CONTROLER_INTERVALLE_DISCRET( SRC_RANGE, "LD",
			LVL_STR & ", _FST_" & DIM_NBR_STR, LVL_STR & ", _LST_" & DIM_NBR_STR, SAUF => IDX_B );
        end;
```

### CODE_CONSTRAINED_ARRAY_DECL : contrainte source de la définition, type dérivé

**Ancre**

```ada
    end;
    if  CODI.DEBUG  then NEW_LINE; PUT_LINE( tab50 & "; array decl constrained array type info" ); end if;

    PUT_LINE( TYPE_NAME_STR & " = '" & TYPE_NAME_STR & "'" );
    PUT_LINE( "namespace " & TYPE_NAME_STR );

```

**Bloc à remplacer**

```ada
    if  TYPE_DECL.TY = DN_CONSTRAINED_ARRAY_DEF  then
      PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( TYPE_SPEC, D( AS_CONSTRAINT, TYPE_DECL ) );
```

**Bloc à insérer à la place**

```ada
    if  D( AS_TYPE_DEF, TYPE_DECL ).TY = DN_CONSTRAINED_ARRAY_DEF  then					--| lot 87 : la DEFINITION (TYPE_DECL.TY
      PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( TYPE_SPEC, D( AS_CONSTRAINT, D( AS_TYPE_DEF, TYPE_DECL ) ) );	--| n'etait jamais ..._DEF) : intervalles
    elsif  D( AS_TYPE_DEF, TYPE_DECL ).TY = DN_DERIVED_DEF						--| sources, controles (c36104a) ; type
      and then  D( AS_CONSTRAINT, D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) ) ) /= TREE_VOID	--| derive contraint : NEW T (L .. R)
      and then  D( AS_CONSTRAINT, D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) ) ).TY = DN_INDEX_CONSTRAINT
    then
      PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( TYPE_SPEC,
			D( AS_CONSTRAINT, D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) ) ) );
```

### CODE_COMPATIBILITE_INTERVALLE sur CODE_COMPATIBILITE_BORNES

**Ancre**

```ada
	----------------


			-----------------------------
  procedure		CODE_COMPATIBILITE_INTERVALLE	( TYPE_SPEC, MARQUE :TREE;  NOM :STRING )
  is			-----------------------------
```

**Bloc à remplacer**

```ada
	-- Lot 66 (LRM 3.3.2, 3.5) : une contrainte d'intervalle NON NULLE est compatible
	-- avec le sous-type MARQUE de l'indication si ses deux bornes appartiennent a
	-- l'intervalle de MARQUE ; sinon CONSTRAINT_ERROR a l'elaboration.  Les bornes
	-- de la contrainte viennent d'etre rangees dans le patron NOM, au niveau courant.
	-- MARQUE egale a sa base (INTEGER, FLOAT, formel generique) : pas de controle.
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
```

**Bloc à insérer à la place**

```ada
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
  begin
    CODE_COMPATIBILITE_BORNES( TYPE_SPEC, MARQUE, "",						--| "" : OPER_LOAD_STR( TYPE_SPEC ), pris
			 LVL_STR & ", " & NOM & ".FST", LVL_STR & ", " & NOM & ".LST" );
  end	CODE_COMPATIBILITE_INTERVALLE;
	-----------------------------


			-------------------------
  procedure		CODE_COMPATIBILITE_BORNES	( TYPE_SPEC, MARQUE :TREE;  CHARGE, FST_ADR, LST_ADR :STRING )
  is			-------------------------
	-- Lot 66 (LRM 3.3.2, 3.5) : une contrainte d'intervalle NON NULLE est compatible
	-- avec le sous-type MARQUE de l'indication si ses deux bornes appartiennent a
	-- l'intervalle de MARQUE ; sinon CONSTRAINT_ERROR a l'elaboration.  Les bornes
	-- de la contrainte viennent d'etre rangees (lot 87 : en FST_ADR, LST_ADR,
	-- lues par CHARGE).  MARQUE egale a sa base (INTEGER, FLOAT, formel
	-- generique) : pas de controle.
```

### CODE_COMPATIBILITE_BORNES : formel discret, charge des bornes

**Ancre**

```ada
    if  MARQUE_NOM = D( XD_SOURCE_NAME, D( SM_BASE_TYPE, MARQUE ) )				--| marque sans patron propre (meme critere
      and then  ( MARQUE_NOM.TY not in CLASS_TYPE_NAME						--| que l'elision du controle de gamme)
	        or else  D( SM_TYPE_SPEC, MARQUE_NOM ) /= MARQUE )
    then
      return;
    end if;
```

**Bloc à remplacer**

```ada
    MARQUE_LVL := DI( CD_LEVEL, MARQUE );

    declare
      NULLE	:constant STRING	:= LABEL_STR( NEW_LABEL );					--| etiquette prise seulement si le controle est
      CHARGE	:constant STRING	:= OPER_LOAD_STR( TYPE_SPEC );					--| emis (numerotation des etiquettes stable)

		-----------
      procedure	BORNE_MARQUE	( CHAMP :STRING )
      is		-----------
      begin
        PUT( tab & CHARGE & tab & IMAGE( MARQUE_LVL ) & ", " );
        if  MARQUE_LVL /= INTEGER( CODI.CUR_LEVEL )
	or else  D( XD_REGION, MARQUE_NOM ).TY = DN_PACKAGE_ID
        then
	REGIONS_PATH( MARQUE_NOM );
        end if;
        PUT_LINE( TYPE_INFO_STR( MARQUE ) & '.' & CHAMP );
      end	BORNE_MARQUE;
	-----------

    begin
      PUT_LINE( tab & CHARGE & tab & LVL_STR & ", " & NOM & ".FST" );
      PUT_LINE( tab & CHARGE & tab & LVL_STR & ", " & NOM & ".LST" );
      if  FLOTTANT  then  PUT_LINE( tab & "FCGT" );  else  PUT_LINE( tab & "CGT" );  end if;
      PUT_LINE( tab & "BT" & tab & NULLE );								--| intervalle nul : toujours compatible
      PUT_LINE( tab & CHARGE & tab & LVL_STR & ", " & NOM & ".FST" );
      BORNE_MARQUE( "FST" );
      if  FLOTTANT  then  PUT_LINE( tab & "FCLT" );  else  PUT_LINE( tab & "CLT" );  end if;
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & CHARGE & tab & LVL_STR & ", " & NOM & ".LST" );
      BORNE_MARQUE( "LST" );
      if  FLOTTANT  then  PUT_LINE( tab & "FCGT" );  else  PUT_LINE( tab & "CGT" );  end if;
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( NULLE & ':' );
    end;

  end	CODE_COMPATIBILITE_INTERVALLE;
	-----------------------------
```

**Bloc à insérer à la place**

```ada
    if  MARQUE.TY = DN_ENUMERATION  then							--| lot 87 : formel discret (<>) -- sans
      declare											--| litteraux, pas de charge connue
        B	: TREE	:= D( SM_BASE_TYPE, MARQUE );						--| (cc3408c)
      begin
        if  B = TREE_VOID  or else  B = TREE_NIL  then
	B := MARQUE;
        end if;
        if  B.TY /= DN_ENUMERATION
	or else  D( SM_LITERAL_S, B ) = TREE_VOID  or else  D( SM_LITERAL_S, B ) = TREE_NIL
	or else  IS_EMPTY( LIST( D( SM_LITERAL_S, B ) ) )
        then
	return;
        end if;
      end;
    end if;
    MARQUE_LVL := DI( CD_LEVEL, MARQUE );

    declare
      NULLE	:constant STRING	:= LABEL_STR( NEW_LABEL );					--| etiquette prise seulement si le controle est
      CHARGE_M	:constant STRING	:= OPER_LOAD_STR( MARQUE );					--| emis (numerotation des etiquettes stable)

		-----------
      function	CHARGE_B	return STRING								--| lot 87 : "" -- charge du type de la
      is		-----------								--| contrainte, apres les filtres (un
      begin											--| formel generique n'en a pas)
        if  CHARGE = ""  then
	return  OPER_LOAD_STR( TYPE_SPEC );
        end if;
        return  CHARGE;
      end	CHARGE_B;
	-----------

		-----------
      procedure	BORNE_MARQUE	( CHAMP :STRING )
      is		-----------
      begin
        PUT( tab & CHARGE_M & tab & IMAGE( MARQUE_LVL ) & ", " );
        if  MARQUE_LVL /= INTEGER( CODI.CUR_LEVEL )
	or else  D( XD_REGION, MARQUE_NOM ).TY = DN_PACKAGE_ID
        then
	REGIONS_PATH( MARQUE_NOM );
        end if;
        PUT_LINE( TYPE_INFO_STR( MARQUE ) & '.' & CHAMP );
      end	BORNE_MARQUE;
	-----------

    begin
      PUT_LINE( tab & CHARGE_B & tab & FST_ADR );
      PUT_LINE( tab & CHARGE_B & tab & LST_ADR );
      if  FLOTTANT  then  PUT_LINE( tab & "FCGT" );  else  PUT_LINE( tab & "CGT" );  end if;
      PUT_LINE( tab & "BT" & tab & NULLE );								--| intervalle nul : toujours compatible
      PUT_LINE( tab & CHARGE_B & tab & FST_ADR );
      BORNE_MARQUE( "FST" );
      if  FLOTTANT  then  PUT_LINE( tab & "FCLT" );  else  PUT_LINE( tab & "CLT" );  end if;
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & CHARGE_B & tab & LST_ADR );
      BORNE_MARQUE( "LST" );
      if  FLOTTANT  then  PUT_LINE( tab & "FCGT" );  else  PUT_LINE( tab & "CGT" );  end if;
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( NULLE & ':' );
    end;

  end	CODE_COMPATIBILITE_BORNES;
	-------------------------
```


## `expander-declarations.adb`

### TYPES_DECLS : spécification de CODE_COMPATIBILITE_BORNES

**Ancre**

```ada

    procedure CODE_TYPE_DECL			( TYPE_DECL :TREE );
    procedure CODE_SUBTYPE_DECL		( SUBTYPE_DECL :TREE );
    procedure PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC ( TYPE_SPEC :TREE; CONSTRAINT :TREE := TREE_VOID );
    procedure STATIC_BOUND_VALUE		( BOUND :TREE;  VAL :out INTEGER;  OK :out BOOLEAN );
    procedure CODE_COMPATIBILITE_INTERVALLE	( TYPE_SPEC, MARQUE :TREE;  NOM :STRING );			--| lot 66 (LRM 3.3.2)
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_COMPATIBILITE_BORNES	( TYPE_SPEC, MARQUE :TREE;  CHARGE, FST_ADR, LST_ADR :STRING );	--| lot 87 : le coeur, bornes a FST_ADR, LST_ADR
```

### ELABORER_SOUS_TYPE_ANONYME : contrainte T RANGE A'RANGE

**Ancre**

```ada
	or else  ( SOURCE.TY in CLASS_TYPE_NAME  and then  D( SM_TYPE_SPEC, SOURCE ) = TYPE_SPEC )
        then
	return;											--| sous-type nomme
        end if;
        if  OBJECT_DECL = TREE_VOID									--| contrainte ECRITE dans la declaration :
	or else  D( AS_TYPE_DEF, OBJECT_DECL ).TY /= DN_SUBTYPE_INDICATION				--| un noeud partage (premier sous-type d'un
```

**Bloc à remplacer**

```ada
	or else  D( AS_CONSTRAINT, D( AS_TYPE_DEF, OBJECT_DECL ) ).TY /= DN_RANGE			--| derive, TIME de CALENDAR) a le meme
        then											--| XD_SOURCE_NAME que sa base
	return;
        end if;
        if  RNG = TREE_VOID  or else  RNG = TREE_NIL  or else  RNG.TY /= DN_RANGE  then
```

**Bloc à insérer à la place**

```ada
	or else  ( D( AS_CONSTRAINT, D( AS_TYPE_DEF, OBJECT_DECL ) ).TY /= DN_RANGE			--| derive, TIME de CALENDAR) a le meme
	  and then  D( AS_CONSTRAINT, D( AS_TYPE_DEF, OBJECT_DECL ) ).TY /= DN_RANGE_ATTRIBUTE )	--| XD_SOURCE_NAME que sa base ; lot 87 :
        then											--| ou T RANGE A'RANGE (c36204c)
	return;
        end if;
        if  RNG = TREE_VOID  or else  RNG = TREE_NIL
	or else  ( RNG.TY /= DN_RANGE  and then  RNG.TY /= DN_RANGE_ATTRIBUTE )
        then
```

### CODE_VC_NAME : objet d'un sous-type d'accès contraint

**Ancre**

```ada

      if  CODI.GENERATE_BINARY_MAP  then
        PUT_LINE( " hexa_show 'var elab " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & " ', $" );
      end if;

      ELABORER_SOUS_TYPE_ANONYME;
```

**Bloc à insérer après l'ancre**

```ada
      if  TYPE_SPEC.TY = DN_CONSTRAINED_ACCESS							--| lot 87 (LRM 3.7.2, 3.8) : X : P (E),
        and then  OBJECT_DECL /= TREE_VOID								--| contrainte ECRITE du designe record
        and then  D( AS_TYPE_DEF, OBJECT_DECL ).TY = DN_SUBTYPE_INDICATION				--| -- valeurs controlees (c37211b)
        and then  D( AS_CONSTRAINT, D( AS_TYPE_DEF, OBJECT_DECL ) ) /= TREE_VOID
      then
        CONTROLER_COMPATIBILITE( TYPE_SPEC, ANONYME_SEUL => TRUE );
      end if;
```

### ELABORER_PATRON : paramètre CONTRAINTE

**Ancre**

```ada
    end loop;
  end	CODE_TAILLE_MAX;
	---------------


			---------------
```

**Bloc à remplacer**

```ada
  procedure		ELABORER_PATRON		( NOM :STRING;  T :TREE )
```

**Bloc à insérer à la place**

```ada
  procedure		ELABORER_PATRON		( NOM :STRING;  T :TREE;  CONTRAINTE :TREE := TREE_VOID )
```

### ELABORER_PATRON : contrainte source transmise

**Ancre**

```ada
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    SIZE_CHAR	: CHARACTER;
  begin
    PUT_LINE( NOM & " = '" & NOM & "'" );
    PUT_LINE( "namespace " & NOM );
    if  T.TY = DN_CONSTRAINED_ARRAY  then
```

**Bloc à remplacer**

```ada
      TYPES_DECLS.PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( T );
    else
```

**Bloc à insérer à la place**

```ada
      TYPES_DECLS.PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( T, CONTRAINTE );				--| lot 87 : contrainte SOURCE (controle de
    else												--| compatibilite des intervalles, c36104a)
```

### TAILLE_STATIQUE : composant d'accès

**Ancre**

```ada
  is			--------------
	-- Lot 26 : taille statique en octets d'un tableau contraint ou d'un record
	-- (CD_IMPL_SIZE arrondi a l'octet, comme le pas des tableaux de
	-- DECLARATIONS.TYPES_DECLS), 0 si elle n'est pas connue.
    TS		: TREE		:= FULL_TYPE_VIEW( T );
  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  CODI.EST_ACCES( TS )  then								--| lot 87 : pas d'un composant d'acces
      return  NATURAL( CODI.ADDR_SIZE );							--| (COMP_SIZE_BITS)
    end if;
```

### A_INIT_IMPLICITE_TYPE : tableau de composants d'accès

**Ancre**

```ada
      return  not EST_RECORD_DYNAMIQUE( BASE )
	and then  ( not IS_EMPTY( LIST( D( SM_DISCRIMINANT_S, BASE ) ) )  or else  A_INIT_IMPLICITE( BASE ) );

    elsif  TS.TY = DN_CONSTRAINED_ARRAY  then
      BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
      ELEM := FULL_TYPE_VIEW( D( SM_COMP_TYPE, BASE ) );
```

**Bloc à remplacer**

```ada
      if  ELEM.TY = DN_RECORD  or else  ELEM.TY = DN_CONSTRAINED_RECORD  then
```

**Bloc à insérer à la place**

```ada
      if  CODI.EST_ACCES( ELEM )  then								--| lot 87 (LRM 3.2.1) : composants d'acces
        return  TRUE;										--| a null
      elsif  ELEM.TY = DN_RECORD  or else  ELEM.TY = DN_CONSTRAINED_RECORD  then
```

### CODE_INIT_IMPLICITE_TABLEAU : composant d'accès à null

**Ancre**

```ada
      PUT_LINE( tab & "LA  " & LVL_STR & ", " & PAS_VAR );					-- LEN
      PUT_LINE( tab & "LA  " & LVL_STR & ", " & GAB_VAR );					-- @SRC
      PUT_LINE( tab & "BLKMOV" );
      if  A_INIT_IMPLICITE( ELEM )  then
        CODE_INIT_IMPLICITE( ELEM, CUR );
      end if;
```

**Bloc à insérer après l'ancre**

```ada
    elsif  CODI.EST_ACCES( ELEM )  then								--| lot 87 : composant d'acces <- null
      PUT_LINE( tab & "LI" & tab & "0" );
      PUT_LINE( tab & "SIQ" & tab & LVL_STR & ", " & CUR & ", 0" );
```

### LISTE_A_INIT : composant d'accès

**Ancre**

```ada
	  while  not IS_EMPTY( I_S )  loop
	    POP( I_S, I );
	    if  D( SM_INIT_EXP, I ) /= TREE_VOID  then
	      return TRUE;
	    end if;
	    CT := FULL_TYPE_VIEW( D( SM_OBJ_TYPE, I ) );
```

**Bloc à insérer après l'ancre**

```ada
	    if  CODI.EST_ACCES( CT )  and then  not CODI.EST_COMPOSANT_DYNAMIQUE( I )		--| lot 87 (LRM 3.2.1) : composant d'acces,
	      and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( I )				--| valeur implicite null
	    then
	      return TRUE;
	    end if;
```

### INIT_UN : composant d'accès à null

**Ancre**

```ada
	  EXPRESSIONS.CODE_EXP( FIELD_INIT );
	  EXPRESSIONS.CODE_RANGE_CHECK( C_TYPE );						-- LRM 3.2.1 : defaut dans le sous-type du composant
	  PUT_LINE( tab & "S" & OPER_SIZ_CHAR( COMP_TYPE ) );
	end if;
        end if;

```

**Bloc à insérer après l'ancre**

```ada
      elsif  CODI.EST_ACCES( C_TYPE )								--| lot 87 (LRM 3.2.1) : composant d'acces
        and then  not EST_COMPOSANT_DYNAMIQUE( COMP_ID )						--| sans defaut : null
        and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )
      then
        ADR_COMPOSANT( COMP_STR );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "S" & OPER_SIZ_CHAR( COMP_TYPE ) );

```

### CONTROLER_INTERVALLE_DISCRET et CONTROLER_DISCRET_IMMEDIAT : corps

**Ancre**

```ada
      OTER_REC_COURANT;
    end if;
  end	CODE_INIT_IMPLICITE;
	------------------


```

**Bloc à insérer après l'ancre**

```ada
			----------------------------
  procedure		CONTROLER_INTERVALLE_DISCRET	( DISCRETE_RANGE :TREE;  CHARGE, FST_ADR, LST_ADR :STRING;  SAUF :TREE := TREE_VOID )
  is			----------------------------
	-- Lot 87 (LRM 3.3.2, 3.6.1, 5.5) : intervalle discret ecrit MARQUE range L .. R
	-- (indice d'un tableau contraint, boucle for) : ses bornes, deja evaluees une
	-- fois et rangees en FST_ADR, LST_ADR, doivent appartenir a la marque si
	-- l'intervalle n'est pas nul (c36104a).  Autres formes : rien a controler.
	-- SAUF : marque deja controlee par l'appelant (sous-type d'indice de la base).
    SUB_IND	: TREE;
    MARQUE	: TREE;
  begin
    if  DISCRETE_RANGE = TREE_VOID  or else  DISCRETE_RANGE.TY /= DN_DISCRETE_SUBTYPE  then
      return;
    end if;
    SUB_IND := D( AS_SUBTYPE_INDICATION, DISCRETE_RANGE );
    if  D( AS_CONSTRAINT, SUB_IND ) = TREE_VOID
      or else  ( D( AS_CONSTRAINT, SUB_IND ).TY /= DN_RANGE
	       and then  D( AS_CONSTRAINT, SUB_IND ).TY /= DN_RANGE_ATTRIBUTE )
    then
      return;
    end if;
    MARQUE := D( SM_DEFN, LAST_OF_SELECTED( D( AS_NAME, SUB_IND ) ) );
    if  MARQUE.TY not in CLASS_TYPE_NAME  then
      return;
    end if;
    MARQUE := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, MARQUE ) );
    if  MARQUE /= SAUF  then
      TYPES_DECLS.CODE_COMPATIBILITE_BORNES( MARQUE, MARQUE, CHARGE, FST_ADR, LST_ADR );
    end if;
  end	CONTROLER_INTERVALLE_DISCRET;
	----------------------------


			--------------------------
  procedure		CONTROLER_DISCRET_IMMEDIAT	( DISCRETE_RANGE :TREE )
  is			--------------------------
	-- Lot 87 (LRM 3.3.2, 4.1.2, 4.3.2) : MARQUE range L .. R en choix d'agregat
	-- ou en tranche (c36104a/b) : ces chemins relisent l'intervalle par
	-- CODE_DISCRETE_RANGE_BOUND ; le controle de compatibilite est fait a part,
	-- en tete.  Bornes et marque statiques : decide ici ; sinon bornes evaluees
	-- dans deux temporaires (expressions en principe sans effet de bord).
    SUB_IND	: TREE;
    RNG		: TREE;
    MARQUE	: TREE;
    V_L, V_R	: INTEGER;
    M_L, M_R	: INTEGER;
    OK_L, OK_R	: BOOLEAN;
    OK_ML, OK_MR	: BOOLEAN;
  begin
    if  not CODI.CHECKS_ENABLED
      or else  DISCRETE_RANGE = TREE_VOID  or else  DISCRETE_RANGE.TY /= DN_DISCRETE_SUBTYPE
    then
      return;
    end if;
    SUB_IND := D( AS_SUBTYPE_INDICATION, DISCRETE_RANGE );
    RNG     := D( AS_CONSTRAINT, SUB_IND );
    if  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE  then
      return;
    end if;
    MARQUE := D( SM_DEFN, LAST_OF_SELECTED( D( AS_NAME, SUB_IND ) ) );
    if  MARQUE.TY not in CLASS_TYPE_NAME  then
      return;
    end if;
    MARQUE := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, MARQUE ) );
    if  MARQUE = D( SM_BASE_TYPE, MARQUE )
      or else  ( MARQUE.TY /= DN_INTEGER  and then  MARQUE.TY /= DN_ENUMERATION )
    then
      return;
    end if;

    TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP1, RNG ), V_L, OK_L );
    TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP2, RNG ), V_R, OK_R );
    OK_ML := FALSE;
    OK_MR := FALSE;
    if  D( SM_RANGE, MARQUE ) /= TREE_VOID  and then  D( SM_RANGE, MARQUE ).TY = DN_RANGE  then
      TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP1, D( SM_RANGE, MARQUE ) ), M_L, OK_ML );
      TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP2, D( SM_RANGE, MARQUE ) ), M_R, OK_MR );
    end if;
    if  OK_L  and then  OK_R  and then  OK_ML  and then  OK_MR  then
      if  V_L <= V_R  and then  ( V_L < M_L  or else  V_R > M_R )  then
        PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
      end if;
      return;
    end if;

    declare
      LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      TMP	:constant STRING	:= "CDI" & LABEL_STR( NEW_LABEL );
    begin
      PUT_LINE( "VAR" & tab & TMP & "_F, Q" );
      PUT_LINE( "VAR" & tab & TMP & "_L, Q" );
      EXPRESSIONS.CODE_EXP( D( AS_EXP1, RNG ) );
      PUT_LINE( tab & "SQ" & tab & LVL_STR & ", " & TMP & "_F" );
      EXPRESSIONS.CODE_EXP( D( AS_EXP2, RNG ) );
      PUT_LINE( tab & "SQ" & tab & LVL_STR & ", " & TMP & "_L" );
      TYPES_DECLS.CODE_COMPATIBILITE_BORNES( MARQUE, MARQUE, "LQ",
				LVL_STR & ", " & TMP & "_F", LVL_STR & ", " & TMP & "_L" );
    end;
  end	CONTROLER_DISCRET_IMMEDIAT;
	--------------------------


```

### CONTROLER_COMPATIBILITE : accès contraint, VALEURS_SEULES

**Ancre**

```ada
    C_BASE		: TREE;
    NOM			: TREE;
    EXP_S		: SEQ_TYPE;
    EXP			: TREE;
    DECL_S		: SEQ_TYPE;
    DECL		: TREE;
```

**Bloc à remplacer**

```ada
  begin
    if  C_TYPE.TY /= DN_CONSTRAINED_RECORD  then
      return;
    end if;
    C_BASE := BASE_RECORD( C_TYPE );
    if  C_BASE.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( C_BASE )
      or else  EST_RECORD_DYNAMIQUE( C_BASE )  or else  not A_CONTRAINTE_DEPENDANTE( C_BASE )
    then
      return;
    end if;
    NOM := RACINE_DISPOSITION( C_BASE );							--| taille encore inconnue (composant de
    if  D( CD_IMPL_SIZE, NOM ) = TREE_VOID  or else  DI( CD_IMPL_SIZE, NOM ) <= 0  then		--| type prive non complete) : controle
      return;											--| non fait (c37214a, c37216a)
    end if;
    if  ANONYME_SEUL  then
      NOM := D( XD_SOURCE_NAME, C_TYPE );
      if  NOM /= TREE_VOID  and then  ( NOM.TY = DN_SUBTYPE_ID  or else  NOM.TY = DN_TYPE_ID )
        and then  D( SM_TYPE_SPEC, NOM ) = C_TYPE
      then
        return;
      end if;
    end if;
```

**Bloc à insérer à la place**

```ada

		--------------
    procedure	VALEURS_SEULES
    is		--------------
	--| Lot 87 (LRM 3.7.2) : sans objet d'essai (pas de contrainte dependante,
	--| record dynamique ou represente, taille encore inconnue), chaque valeur
	--| est au moins controlee contre le sous-type de son discriminant
	--| (c37211a, c37214a).  Valeur et sous-type statiques : decide ici.
      ID_S	: SEQ_TYPE;
      ID	: TREE;
      D_TYPE	: TREE;
      V, LO, HI	: INTEGER;
      OK, OK_LO, OK_HI	: BOOLEAN;
    begin
      EXP_S  := LIST( D( SM_NORMALIZED_DSCRMT_S, C_TYPE ) );
      DECL_S := LIST( D( SM_DISCRIMINANT_S, C_BASE ) );
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
        while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
	POP( ID_S, ID );
	POP( EXP_S, EXP );
	D_TYPE := FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) );
	TYPES_DECLS.STATIC_BOUND_VALUE( EXP, V, OK );
	OK_LO := FALSE;
	OK_HI := FALSE;
	if  D( SM_RANGE, D_TYPE ) /= TREE_VOID  and then  D( SM_RANGE, D_TYPE ).TY = DN_RANGE  then
	  TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP1, D( SM_RANGE, D_TYPE ) ), LO, OK_LO );
	  TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP2, D( SM_RANGE, D_TYPE ) ), HI, OK_HI );
	end if;
	if  OK  and then  OK_LO  and then  OK_HI  then
	  if  V < LO  or else  V > HI  then
	    PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	  end if;
	else
	  if  COMP_ID /= TREE_VOID  and then  CODI.DISCR_ELABORE( COMP_ID, EXP )  then
	    PUT( tab & CODI.OPER_LOAD_STR( D_TYPE ) & tab & IMAGE( DI( CD_LEVEL, OWNER ) ) & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, OWNER ) );
	    PUT_LINE( TYPE_INFO_STR( OWNER ) & ".__DC_" & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '_'
		      & PRINT_NAME( D( LX_SYMREP, ID ) ) );
	  else
	    EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( C_TYPE, ACCES, ID, EXP );
	  end if;
	  EXPRESSIONS.CODE_RANGE_CHECK( D_TYPE );
	  PUT_LINE( tab & "DROP" );
	end if;
        end loop;
      end loop;
    end	VALEURS_SEULES;
	--------------

  begin
    if  C_TYPE.TY = DN_CONSTRAINED_ACCESS  and then  ACCES = TREE_VOID  then			--| lot 87 : ACC (E) anonyme (composant
      NOM := D( XD_SOURCE_NAME, C_TYPE );								--| de tableau, c37211e) : sa contrainte
      if  ANONYME_SEUL  and then  NOM /= TREE_VOID						--| de designe
        and then  ( NOM.TY = DN_SUBTYPE_ID  or else  NOM.TY = DN_TYPE_ID )
        and then  D( SM_TYPE_SPEC, NOM ) = C_TYPE
      then
        return;
      end if;
      CONTROLER_COMPATIBILITE( D( SM_DESIG_TYPE, C_TYPE ), ACCES => C_TYPE, COMP_ID => COMP_ID,
			   OWNER => OWNER, ANONYME_SEUL => TRUE );
      return;
    end if;
    if  C_TYPE.TY /= DN_CONSTRAINED_RECORD  then
      return;
    end if;
    C_BASE := BASE_RECORD( C_TYPE );
    if  C_BASE.TY /= DN_RECORD  then
      return;
    end if;
    if  ANONYME_SEUL  then
      NOM := D( XD_SOURCE_NAME, C_TYPE );
      if  NOM /= TREE_VOID  and then  ( NOM.TY = DN_SUBTYPE_ID  or else  NOM.TY = DN_TYPE_ID )
        and then  D( SM_TYPE_SPEC, NOM ) = C_TYPE
      then
        return;
      end if;
    end if;
    if  REPRESENTED_ITEMS.HAS_RECORD_REP( C_BASE )
      or else  EST_RECORD_DYNAMIQUE( C_BASE )  or else  not A_CONTRAINTE_DEPENDANTE( C_BASE )
    then
      VALEURS_SEULES;										--| lot 87
      return;
    end if;
    NOM := RACINE_DISPOSITION( C_BASE );							--| taille encore inconnue (composant de
    if  D( CD_IMPL_SIZE, NOM ) = TREE_VOID  or else  DI( CD_IMPL_SIZE, NOM ) <= 0  then		--| type prive non complete) : valeurs
      VALEURS_SEULES;										--| seules (lot 87 ; c37214a, c37216a)
      return;
    end if;
```


## `expander-expressions-agregats-code_array_aggregate.adb`

### CODE_ARRAY_AGGREGATE : choix contrôlés en tête

**Ancre**

```ada
        A := FIRST_NESTED_AGGREGATE( A );
      end loop;
    end	CONTROLE_APPARTENANCE;
	---------------------

  begin
```

**Bloc à insérer après l'ancre**

```ada
    CONTROLER_CHOIX_DISCRETS( AGGREGATE );							--| lot 87 : choix MARQUE range L .. R
```


## `expander-expressions-agregats-code_array_aggregate_operand.adb`

### CODE_ARRAY_AGGREGATE_OPERAND : choix contrôlés en tête

**Ancre**

```ada
	      PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );

	    end	OPERANDE_MULTIDIM;
		-----------------

	  begin
```

**Bloc à insérer après l'ancre**

```ada
	    CONTROLER_CHOIX_DISCRETS( AGG );							--| lot 87 : choix MARQUE range L .. R
```


## `expander-expressions-agregats.adb`

### CONTROLER_CHOIX_DISCRETS : corps

**Ancre**

```ada
	-------------

	-- CODE_AGGREGATE avec un contexte (CODE_AGGREGATE : sans contexte).
  procedure CODE_AGGREGATE_CTX	( AGGREGATE, TYPE_SPEC :TREE; DST_SLICE_RANGE :TREE;
				  CONTEXTE :CONTEXTE_AGREGAT );

```

**Bloc à insérer après l'ancre**

```ada
			------------------------
  procedure		CONTROLER_CHOIX_DISCRETS	( AGG :TREE )
  is			------------------------
	-- Lot 87 (LRM 4.3.2, 3.3.2) : choix MARQUE range L .. R d'un agregat de
	-- tableau -- compatibilite avec la marque controlee en tete (c36104a).
	-- Liste SOURCE : la liste normalisee remplace un choix statique par
	-- son intervalle (AGGRESO), la marque n'y est plus.
    SEQ		: SEQ_TYPE	:= LIST( D( AS_GENERAL_ASSOC_S, AGG ) );
    ASSOC	: TREE;
    CHOICES	: SEQ_TYPE;
    CH		: TREE;
  begin
    while  not IS_EMPTY( SEQ )  loop
      POP( SEQ, ASSOC );
      if  ASSOC.TY = DN_NAMED  then
        CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
        while  not IS_EMPTY( CHOICES )  loop
	POP( CHOICES, CH );
	if  CH.TY = DN_CHOICE_RANGE  then
	  DECLARATIONS.CONTROLER_DISCRET_IMMEDIAT( D( AS_DISCRETE_RANGE, CH ) );
	end if;
        end loop;
      end if;
    end loop;
  end	CONTROLER_CHOIX_DISCRETS;
	------------------------

```


## `expander-expressions-attributs.adb`

### CODE_WIDTH : sous-type entier à bornes dynamiques

**Ancre**

```ada
	begin
	  if  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE
	    and then  BORNE_STATIQUE( D( AS_EXP1, RNG ) )  and then  BORNE_STATIQUE( D( AS_EXP2, RNG ) )
	  then									--| lot 61 (LRM 3.5.5) : plus longue image des
	    PUT_LINE( tab & "LI" & tab						--| valeurs du SOUS-TYPE (1 .. 10 -> 3),
		    & INTEGER'IMAGE( LARGEUR_ENTIERE( RNG ) ) );			--| 0 pour un intervalle nul
```

**Bloc à remplacer**

```ada
	  else
	    BITS := DI( CD_IMPL_SIZE, TYPE_SPEC );				-- bornes dynamiques : approximation par
```

**Bloc à insérer à la place**

```ada
	  elsif  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE				--| lot 87 : bornes DYNAMIQUES d'un vrai
	    and then  TYPE_SPEC /= D( SM_BASE_TYPE, TYPE_SPEC )				--| sous-type (pas INTEGER) -- primitive
	  then
	    PUT_LINE( tab & "LI" & tab & '0' );						--| INTEGER_WIDTH sur les bornes elaborees
	    CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID => PREFIX_DEFN, TYPE_SPEC => TYPE_SPEC, IS_LAST => TRUE );	--| du patron (c35503b) ; ordre inverse
	    CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID => PREFIX_DEFN, TYPE_SPEC => TYPE_SPEC, IS_LAST => FALSE );
	    PUT_LINE( tab & "CALL" & tab & "STANDARD. ,INTEGER_WIDTH_L11" );			-- ATTENTION : synchro avec STANDARD
	  else
	    BITS := DI( CD_IMPL_SIZE, TYPE_SPEC );				-- sans intervalle : approximation par
```


## `expander-expressions.adb`

### CODE_SLICE : tranche X (MARQUE RANGE L .. R)

**Ancre**

```ada
    begin
      return  NAME.TY = DN_SELECTED  and then  OBJET_DU_PREFIXE /= TREE_VOID;
    end	NOM_ETENDU_D_OBJET;
	------------------

  begin
```

**Bloc à insérer après l'ancre**

```ada
    DECLARATIONS.CONTROLER_DISCRET_IMMEDIAT( DISCRETE_RANGE );						--| lot 87 : X (MARQUE range L .. R)
```


## `expander-instructions.adb`

### CODE_LOOP : boucle FOR I IN MARQUE RANGE L .. R

**Ancre**

```ada
        PUT( "VAR" & tab & "LMT_" & ITERATION_ID_VARSTR & ", " & TYPE_CHAR );
        if  CODI.DEBUG  then PUT( tab50 & "; limite boucle " & LOOP_LBL_STR); end if;
        NEW_LINE;

        EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( ITERATION_RANGE, IS_LAST => TRUE );
        PUT_LINE( tab & "S" & TYPE_CHAR & ' ' & LVL_STR & ',' & tab & "LMT_" & ITERATION_ID_VARSTR );
```

**Bloc à insérer après l'ancre**

```ada
        DECLARATIONS.CONTROLER_INTERVALLE_DISCRET( ITERATION_RANGE, OPER_LOAD_STR( ITERATION_TYPE ),	--| lot 87 : for I in MARQUE range L .. R
			LVL_STR & ", " & ITERATION_ID_VARSTR, LVL_STR & ", LMT_" & ITERATION_ID_VARSTR );	--| (LRM 3.3.2, c36104a)
```


## `expander-structures.adb`

### CODE_ITEM_S : sous-programmes sans test d'élaboration

**Ancre**

```ada
			-----------
  procedure		CODE_ITEM_S		( ITEM_S :TREE )
  is
    ITEM_SEQ	: SEQ_TYPE	:= LIST ( ITEM_S );
    ITEM		: TREE;
  begin
```

**Bloc à insérer après l'ancre**

```ada
    ELABORATION_SANS_TEST( ITEM_S );									--| lot 87
```


## `expander-utils.adb`

### UTILS : table SANS_TEST

**Ancre**

```ada
  ANONYMES_OBJET		: array( 1 .. MAX_ANONYMES ) of TREE;
  NB_ANONYMES		: NATURAL	:= 0;
  MAX_PARTAGES		: constant	:= 1024;									--| lot 66 : cf. NOTER_NIVEAU_SOUS_TYPE
  PARTAGES_ID		: array( 1 .. MAX_PARTAGES ) of TREE;
  PARTAGES_NIVEAU		: array( 1 .. MAX_PARTAGES ) of INTEGER;
  NB_PARTAGES		: NATURAL	:= 0;
```

**Bloc à insérer après l'ancre**

```ada
  SANS_TEST		: array( 1 .. 8192 ) of TREE;							--| lot 87 : declarations sans drapeau
  NB_SANS_TEST		: NATURAL	:= 0;								--| d'elaboration (ELABORATION_SANS_TEST)
```

### ELABORATION_SANS_TEST : corps

**Ancre**

```ada
    return  D( XD_REGION, R ) = TREE_VOID
      or else  ( NOM_STANDARD( D( XD_REGION, R ) )  and then  D( XD_REGION, D( XD_REGION, R ) ) = TREE_VOID );
  end	  EST_STANDARD_PREDEFINI;
	----------------------


```

**Bloc à insérer après l'ancre**

```ada
			---------------------
  procedure		  ELABORATION_SANS_TEST	( ITEM_S : TREE )
  is			---------------------
	--| Lot 87 (LRM 3.9, conception_lot87.md) : dans une liste d'elements declaratifs, une
	--| declaration de sous-programme suivie de son corps, sans rien d'elaborable entre les
	--| deux qui puisse appeler (seulement d'autres declarations ou corps de sous-programmes,
	--| des generiques, des pragmas, des clauses use), n'a pas besoin de drapeau : aucun appel
	--| ne peut preceder l'elaboration du corps.  DRAPEAU_ELABORATION rend alors "".
    SEQ		: SEQ_TYPE	:= LIST( ITEM_S );
    ITEM		: TREE;

    function	INERTE	( X :TREE )	return BOOLEAN
    is
    begin
      return  X.TY = DN_SUBPROGRAM_BODY  or else  X.TY = DN_SUBPROG_ENTRY_DECL
        or else  X.TY = DN_PRAGMA  or else  X.TY = DN_USE  or else  X.TY = DN_GENERIC_DECL;
    end	INERTE;

  begin
    while  not IS_EMPTY( SEQ )  loop
      POP( SEQ, ITEM );
      if  ITEM.TY = DN_SUBPROG_ENTRY_DECL
        and then  D( AS_UNIT_KIND, ITEM ).TY /= DN_INSTANTIATION
        and then  D( AS_UNIT_KIND, ITEM ).TY /= DN_RENAMES_UNIT
        and then  NB_SANS_TEST < SANS_TEST'LAST
      then
        declare
	DECL	: TREE		:= D( AS_SOURCE_NAME, ITEM );
	SUITE	: SEQ_TYPE	:= SEQ;
	X	: TREE;
        begin
	while  not IS_EMPTY( SUITE )  loop
	  POP( SUITE, X );
	  if  X.TY = DN_SUBPROGRAM_BODY
	    and then  D( SM_FIRST, D( AS_SOURCE_NAME, X ) ) = DECL
	  then
	    NB_SANS_TEST := NB_SANS_TEST + 1;
	    SANS_TEST( NB_SANS_TEST ) := DECL;
	    exit;
	  end if;
	  exit when  not INERTE( X );
	end loop;
        end;
      end if;
    end loop;
  end	  ELABORATION_SANS_TEST;
	---------------------


```

### DRAPEAU_ELABORATION : pas de drapeau pour SANS_TEST

**Ancre**

```ada
  begin
    if  DECL = TREE_VOID  or else  DECL.TY not in CLASS_SUBPROG_NAME
      or else  ( D( CD_LABEL, DECL ).PT = P  and then  D( CD_LABEL, DECL ).TY = DN_VIRGIN )
    then
      return  "";
    end if;
```

**Bloc à insérer après l'ancre**

```ada
    for  I in 1 .. NB_SANS_TEST  loop								--| lot 87 : aucun appel ne peut preceder
      if  SANS_TEST( I ) = DECL  then								--| le corps (ELABORATION_SANS_TEST)
        return  "";
      end if;
    end loop;
```


## `expander.adb`

### CODI : spécification d'ELABORATION_SANS_TEST

**Ancre**

```ada
    function  FULL_TYPE_VIEW		( T : TREE )			return TREE;
    function  VUE_COMPLETE		( T : TREE )			return TREE;			--| lot 79 : prive (SM_TYPE_SPEC) et incomplet (XD_FULL_TYPE_SPEC)
    function  AGREGAT_NU		( E : TREE )			return TREE;			--| lot 80 : ((agregat)) -> agregat ; toute autre expression inchangee
    function  VALEUR_OU_VIDE		( E : TREE )			return TREE;			--| lot 81 : SM_VALUE si le noeud le porte, sinon TREE_VOID
    function  SUFFIXE_PORTEUR		( T : TREE )			return STRING;			--| lot 82 : "__desig", "__comp" ou ""
    function  DRAPEAU_ELABORATION	( DECL : TREE )			return STRING;			--| lot 85 : "<SOUS-PROG>_Ln__elab" ou "" (LRM 3.9)
```

**Bloc à insérer après l'ancre**

```ada
    procedure ELABORATION_SANS_TEST	( ITEM_S : TREE );						--| lot 87 : marque les sous-programmes dont
															--| aucun appel ne peut preceder le corps
```

### DECLARATIONS : spécification d'ELABORER_PATRON (CONTRAINTE)

**Ancre**

```ada
    procedure CODE_PACKAGE_SPEC	( PACKAGE_SPEC :TREE );
    procedure CODE_GENERIC_DECL	( GENERIC_DECL :TREE );
    procedure CODE_BORNE_SOUS_TYPE	( T :TREE; IS_LAST :BOOLEAN );						--| empile FIRST / LAST d'un sous-type discret
    procedure CODE_INIT_DESCRIPTEURS	( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING;
				  BORNER :BOOLEAN := FALSE );		--| option B : descripteurs et __TAILLE de l'objet
												--| dont l'adresse est dans la variable OBJ_VAR
```

**Bloc à remplacer**

```ada
    procedure ELABORER_PATRON		( NOM :STRING;  T :TREE );						--| lot 82 : patron NOM du sous-type tableau
```

**Bloc à insérer à la place**

```ada
    procedure ELABORER_PATRON		( NOM :STRING;  T :TREE;  CONTRAINTE :TREE := TREE_VOID );						--| lot 82 : patron NOM du sous-type tableau
```

### DECLARATIONS : spécifications des contrôles d'intervalle discret

**Ancre**

```ada
    function  A_PATRON_CONTRAINTE	( T :TREE )		return BOOLEAN;				--| lot 51 : record statique a discriminants par
												--| defaut -- son patron porte _CONTR (LRM 3.7.4)
    procedure CODE_PATRON_CONTRAINT	( NOM :STRING;  T :TREE );					--| lot 51 : patron de cadre d'un sous-type contraint
												--| anonyme de T (SIZ__, _CONTR = 1)
    procedure CONTROLER_COMPATIBILITE	( T :TREE;  ACCES, COMP_ID, OWNER :TREE := TREE_VOID;
				  ANONYME_SEUL :BOOLEAN := FALSE );				--| lot 49 : compatibilite d'une contrainte de record
```

**Bloc à insérer après l'ancre**

```ada
    procedure CONTROLER_INTERVALLE_DISCRET	( DISCRETE_RANGE :TREE;  CHARGE, FST_ADR, LST_ADR :STRING;  SAUF :TREE := TREE_VOID );
    procedure CONTROLER_DISCRET_IMMEDIAT	( DISCRETE_RANGE :TREE );						--| lot 87 : idem, bornes evaluees a part
												--| (choix d'agregat, tranche)	--| lot 87 : intervalle discret MARQUE range L .. R
												--| (LRM 3.3.2, 3.6.1) : bornes deja rangees en FST_ADR,
												--| LST_ADR, compatibles avec la marque
```

