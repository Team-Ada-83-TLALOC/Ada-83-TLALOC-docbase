# Lot 108 : série A, C isolés, c4a*

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `_standrd.adb`

### ENUM_IMAGE

**Ancre**

```ada
  -- Appelee par le code genere : CODE_IMAGE empile le descripteur resultat,
  -- REP (l'argument de l'attribut, deja empile par l'appelant), puis le
  -- doublet IMAGES du type -- qui est le doublet contractuel pose par
  -- END_BLOC_DEF a use__info+16 (SIZ@0, FST@4, LST@8, pad, data_ptr@16,
  -- info_ptr@24 ; pieges n 29 et 87) : directement un doublet STRING,
  -- zero copie.  Format IMAGES : triplets ( REP, LEN, caracteres... ),
```

**Bloc à remplacer**

```ada
  -- le meme que celui parcouru par TEXT_IO.ENUMERATION_IO (PUT/GET).
    I		: POSITIVE	:= IMAGES'FIRST;
    ITEM_REP	: INTEGER;
    LEN		: INTEGER;
  begin
    while  I <= IMAGES'LAST  loop
      ITEM_REP := CHARACTER'POS( IMAGES( I ) );
```

**Bloc à insérer à la place**

```ada
  -- dans l'ordre des positions (lot 108 : REP = position mod 256, la
  -- position est le rang du triplet),
  -- le meme que celui parcouru par TEXT_IO.ENUMERATION_IO (PUT/GET).
    I		: POSITIVE	:= IMAGES'FIRST;
    ITEM_REP	: INTEGER	:= -1;								--| lot 108 : position = rang dans la table
    LEN		: INTEGER;
  begin
    while  I <= IMAGES'LAST  loop
      ITEM_REP := ITEM_REP + 1;								--| lot 108 : l'octet de tete (position mod 256)
										--| ne suffit plus au-dela de 255 (c35106a)
```

### ENUM_VALUE

**Ancre**

```ada
  -- identificateur se compare sans tenir compte de la casse (les images
  -- de la table sont en majuscules), un litteral caractere tel quel.
  -- Aucune correspondance -> CONSTRAINT_ERROR.  Rend la POSITION (lot 60).
    F		: INTEGER	:= S'FIRST;
    L		: INTEGER	:= S'LAST;
    I		: INTEGER	:= IMAGES'FIRST;
```

**Bloc à remplacer**

```ada
    ITEM_REP	: INTEGER;
```

**Bloc à insérer à la place**

```ada
    ITEM_REP	: INTEGER	:= -1;								--| lot 108 : position = rang dans la table
```

### ENUM_VALUE

**Ancre**

```ada
    end loop;
    if  F > L  then
      raise CONSTRAINT_ERROR;
    end if;

    while  I <= IMAGES'LAST  loop
```

**Bloc à remplacer**

```ada
      ITEM_REP := CHARACTER'POS( IMAGES( I ) );
```

**Bloc à insérer à la place**

```ada
      ITEM_REP := ITEM_REP + 1;								--| lot 108 : l'octet de tete (position mod 256)
										--| ne suffit plus au-dela de 255 (c35106a)
```

### ENUM_WIDTH

**Ancre**

```ada
  is			----------
  -- Lot 61 : 'WIDTH d'un sous-type ENUMERE a bornes dynamiques (LRM 3.5.5) :
  -- plus longue image des litteraux de positions LO .. HI (0 si l'intervalle
  -- est nul).  Les bornes statiques sont pliees par l'expanseur.  Appel :
  -- lieu resultat, puis HI, LO, IMAGES (ordre inverse, comme ENUM_IMAGE).
    I		: INTEGER	:= IMAGES'FIRST;
```

**Bloc à remplacer**

```ada
    ITEM_REP	: INTEGER;
    LEN		: INTEGER;
    W		: INTEGER	:= 0;
  begin
    while  I <= IMAGES'LAST  loop
      ITEM_REP := CHARACTER'POS( IMAGES( I ) );
```

**Bloc à insérer à la place**

```ada
    ITEM_REP	: INTEGER	:= -1;								--| lot 108 : position = rang dans la table
    LEN		: INTEGER;
    W		: INTEGER	:= 0;
  begin
    while  I <= IMAGES'LAST  loop
      ITEM_REP := ITEM_REP + 1;								--| lot 108 : l'octet de tete (position mod 256)
										--| ne suffit plus au-dela de 255 (c35106a)
```


## `text_io.adb`

### OPEN (AI-00048)

**Ancre**

```ada

    end	OPEN_SYSTEM_CALL;
	----------------

  begin
    if  ETATS( FILE.SLOT ).IS_OPENED  then raise STATUS_ERROR; end if;					-- LRM 14.2.1(4)
```

**Bloc à insérer après l'ancre**

```ada
    if  FILE.SLOT >= PREMIER_SLOT  then								-- lot 108 (AI-00048, ce3208a) : FILE est encore
      if  ( MODE = IN_FILE  and then  FILE.SLOT = DEFAULT_OUTPUT.SLOT )				-- la sortie (l'entree) par defaut, fermee :
        or else  ( MODE /= IN_FILE  and then  FILE.SLOT = DEFAULT_INPUT.SLOT )			-- la rouvrir dans l'autre sens change le
      then											-- mode du fichier par defaut
        raise MODE_ERROR;
      end if;
    end if;
```

### CLOSE (AI-00048)

**Ancre**

```ada
    ETATS( FILE.SLOT ).ID := -1;
    ETATS( FILE.SLOT ).IS_OPENED := FALSE;
    if  ETATS( FILE.SLOT ).IS_TEMP  then
      ERR_CODE := DELETE_SYSTEM_CALL( ETATS( FILE.SLOT ).NAME( 1 .. ETATS( FILE.SLOT ).NAME_LEN ) );
      ETATS( FILE.SLOT ).IS_TEMP := FALSE;
    end if;
```

**Bloc à remplacer**

```ada
    FILE.SLOT := -1;										-- les copies (CURRENT_OUTPUT...) gardent l'ancien SLOT, ferme
```

**Bloc à insérer à la place**

```ada
    if  FILE.SLOT /= DEFAULT_OUTPUT.SLOT  and then  FILE.SLOT /= DEFAULT_INPUT.SLOT  then		-- lot 108 (AI-00048) : FILE fichier par
      FILE.SLOT := -1;										-- defaut garde son SLOT ferme, comme les
    end if;												-- copies (CURRENT_OUTPUT...) ; voir OPEN
```


## `expander-declarations-types_decls.adb`

### CODE_ENUM_LITERAL_S (db REP mod 256)

**Ancre**

```ada
        declare
	ENUM_ID_STR	:constant STRING	:= IMAGE_DE_TABLE( PRINT_NAME( D( LX_SYMREP, ENUM_LITERAL_ID ) ) );
	REP		: INTEGER		:= DI( SM_POS, ENUM_LITERAL_ID );
        begin
	if  MIN_REP > REP  then MIN_REP := REP; end if;
	if  MAX_REP < REP  then MAX_REP := REP; end if;
```

**Bloc à remplacer**

```ada
	if  ENUM_ID_STR /= "'""'"
	then  PUT_LINE( "db" & INTEGER'IMAGE( REP ) & "," & INTEGER'IMAGE( ENUM_ID_STR'LENGTH ) & ", """ & ENUM_ID_STR & """" );
	else  PUT_LINE( "db" & INTEGER'IMAGE( REP ) & "," & INTEGER'IMAGE( ENUM_ID_STR'LENGTH ) & ", ""'""""'""" );
	end if;
```

**Bloc à insérer à la place**

```ada
	if  ENUM_ID_STR /= "'""'"								--| lot 108 : REP mod 256 (octet) ; le
	then  PUT_LINE( "db" & INTEGER'IMAGE( REP mod 256 ) & "," & INTEGER'IMAGE( ENUM_ID_STR'LENGTH ) & ", """ & ENUM_ID_STR & """" );
	else  PUT_LINE( "db" & INTEGER'IMAGE( REP mod 256 ) & "," & INTEGER'IMAGE( ENUM_ID_STR'LENGTH ) & ", ""'""""'""" );
	end if;										--| runtime compte les positions (c35106a)
```


## `expander-expressions-appels.adb`

### CODE_DN_BLTN_OPERATOR_ID : comparaison statique de reels universels

**Ancre**

```ada
	  CODE_RECORD_EQUALITY( OP_STR, PRM_1, PRM_2, PRM1_TYPE );
	  return;
	end if;
        end		COMPOSITE_OPERATORS;
			-------------------

```

**Bloc à insérer après l'ancre**

```ada
        if  ( OP_STR = """="""  or else  OP_STR = """/="""  or else  OP_STR = """<"""			--| lot 108 (LRM 4.10 ; c4a010a) : comparaison
	    or else  OP_STR = """<="""  or else  OP_STR = """>"""  or else  OP_STR = """>=""" )		--| STATIQUE de reels universels, pliee
          and then  D( SM_EXP_TYPE, PRM_1 ).TY = DN_UNIVERSAL_REAL					--| exactement par le frontal (rationnels) :
          and then  D( SM_EXP_TYPE, PRM_2 ).TY = DN_UNIVERSAL_REAL					--| sa valeur, pas un calcul en double
          and then  VALEUR_OU_VIDE( FUNCTION_CALL ) /= TREE_VOID
          and then  VALEUR_OU_VIDE( FUNCTION_CALL ).PT = HI
        then
	PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_VALUE, FUNCTION_CALL ) ) );
	return;
        end if;

```

### CODE_DN_BLTN_OPERATOR_ID : division flottante

**Ancre**

```ada
        elsif OP_STR = """-"""   then
	if IS_FLOAT then PUT_LINE( tab & "FSUB" ); else PUT_LINE( tab & "SUB" ); CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE ); end if;
        elsif OP_STR = """*"""   then
	if IS_FLOAT then PUT_LINE( tab & "FMUL" ); else PUT_LINE( tab & "MUL" ); CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE ); end if;
        elsif OP_STR = """/"""   then
	if IS_FLOAT then
```

**Bloc à insérer après l'ancre**

```ada
	  CONTROLES.CODE_FLOAT_ZERO_DIVIDE_CHECK;							--| lot 108 (c4a013a)
```

### A ** (-N) flottant : 0.0 ** (-N)

**Ancre**

```ada
	      PUT_LINE( tab & "LQ  " & LVL_STR & ", " & FN );					-- N < 0 : [A, -N]
	      PUT_LINE( tab & "NEG" );
	      PUT_LINE( tab & "FEXP" );								-- [A ** (-N)]
	      PUT_LINE( tab & "SQ  " & LVL_STR & ", " & FX );
	      PUT_LINE( tab & "LIF" & tab & "1.0" );
	      PUT_LINE( tab & "LQ  " & LVL_STR & ", " & FX );
```

**Bloc à insérer après l'ancre**

```ada
	      CONTROLES.CODE_FLOAT_ZERO_DIVIDE_CHECK;						--| lot 108 : 0.0 ** (-N) (c4a012b)
```


## `expander-expressions-attributs.adb`

### PREFIX_TYPE_SPEC : type incomplet

**Ancre**

```ada
        return  TREE_VOID;
      end if;

      if  TYPE_SPEC /= TREE_VOID  then
        if  TYPE_SPEC.TY = DN_PRIVATE  or else  TYPE_SPEC.TY = DN_L_PRIVATE  then
	TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
```

**Bloc à insérer après l'ancre**

```ada
        elsif  TYPE_SPEC.TY = DN_INCOMPLETE  then							--| lot 108 : T incomplet complete
	TYPE_SPEC := FULL_TYPE_VIEW( TYPE_SPEC );							--| (c38102e : INC3'MANTISSA)
```

### CODE_LENGTH : bornes 64 bits

**Ancre**

```ada
	  declare
	    DIM_EXP	: TREE		:= D( AS_EXP, ATTRIBUTE );
	    NUM_DIM	: INTEGER		:= 1;
	    IDX_S : SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, TS ) );
	    IDX_TYPE	: TREE;
	    RNG	: TREE;
```

**Bloc à remplacer**

```ada
	    LO, HI_B	: INTEGER;
	    LEN	: INTEGER;
```

**Bloc à insérer à la place**

```ada
	    LO, HI_B	: LONG_INTEGER;								--| lot 108 : bornes sur 64 bits (c36202c :
	    LEN	: LONG_INTEGER;								--| MAX_INT .. MIN_INT)

	    function	VALEUR_64	( E :TREE )	return LONG_INTEGER
	    is
	    begin
	      return  ENTIERS_EXACTS.VALEUR_64( ENTIERS_EXACTS.LIRE( PRINT_NUM( D( SM_VALUE, E ) ) ) );
	    end	VALEUR_64;
```

### CODE_LENGTH : bornes 64 bits (suite)

**Ancre**

```ada
	    then								--| lot 59 : sous-type d'indice DYNAMIQUE
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );		--| (SNI : -N .. N, c34005a, c36204a) :
	      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );		--| longueur calculee par la regle C2
	      PUT_LINE( tab & "SUB" );  PUT_LINE( tab & "INC" );  PUT_LINE( tab & "CLAMP0" );
	      return;
	    end if;
```

**Bloc à remplacer**

```ada
	    LO	:= DI( SM_VALUE, D( AS_EXP1, RNG ) );
	    HI_B  := DI( SM_VALUE, D( AS_EXP2, RNG ) );
	    LEN	:= HI_B - LO + 1;
	    if  LEN < 0  then  LEN := 0;  end if;			-- intervalle nul
	    PUT_LINE( tab & "LI" & tab & IMAGE( LEN ) );
```

**Bloc à insérer à la place**

```ada
	    LO	:= VALEUR_64( D( AS_EXP1, RNG ) );
	    HI_B  := VALEUR_64( D( AS_EXP2, RNG ) );
	    if  HI_B < LO  then
	      LEN := 0;							-- intervalle nul
	    elsif  LO < 0  and then  HI_B >= LO + LONG_INTEGER'LAST  then			--| longueur hors de 64 bits
	      PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	      PUT_LINE( tab & "LI" & tab & "0" );
	      return;
	    else
	      LEN := HI_B - LO + 1;
	    end if;
	    PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( LEN ) );
```


## `expander-expressions-controles.adb`

### CODE_FLOAT_ZERO_DIVIDE_CHECK (nouveau)

**Ancre**

```ada
    end if;

  end	CODE_ZERO_DIVIDE_CHECK;
	----------------------


```

**Bloc à insérer après l'ancre**

```ada
			----------------------------
  procedure		CODE_FLOAT_ZERO_DIVIDE_CHECK
  is			----------------------------
	-- Lot 108 (LRM 4.5.5, 11.1 ; c4a012b, c4a013a) : 'MACHINE_OVERFLOWS est
	-- vrai, une division flottante par zero leve NUMERIC_ERROR.  Diviseur
	-- au SOMMET, PRESERVE (meme idiome DUP que CODE_ZERO_DIVIDE_CHECK).
  begin
    if  CODI.CHECKS_ENABLED  then
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LIF" & tab & "0.0" );
      PUT_LINE( tab & "FCEQ" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ne_raise_" );
    end if;

  end	CODE_FLOAT_ZERO_DIVIDE_CHECK;
	----------------------------


```


## `expander-expressions.adb`

### CONTROLES (specification)

**Ancre**

```ada
			---------
  is

    procedure CODE_DISCRETE_RANGE_BOUND	( DISCRETE_RANGE :TREE; IS_LAST :BOOLEAN );
    procedure CODE_RANGE_CHECK		( TYPE_SPEC :TREE );
    procedure CODE_ZERO_DIVIDE_CHECK;
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_FLOAT_ZERO_DIVIDE_CHECK;								--| lot 108 : flottants (4.5.5)
```

### CODE_SLICE : vue complete (a74205e)

**Ancre**

```ada
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;

    elsif  ( NAME.TY = DN_INDEXED  or else  NAME.TY = DN_ALL )
```

**Bloc à remplacer**

```ada
	and then  D( SM_EXP_TYPE, NAME ).TY = DN_CONSTRAINED_ARRAY  then
```

**Bloc à insérer à la place**

```ada
	and then  FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ).TY = DN_CONSTRAINED_ARRAY  then		--| lot 108 : vue complete d'un
												--| prive (X2 (1) (1 .. 2), a74205e)
```

### CODE_SLICE (suite)

**Ancre**

```ada
			--|     2400) ; emission par la regle CODE_DISCRETE_RANGE_BOUND (C2).
			--|     Bornes STATIQUES au corpus : la re-evaluation est sure ; si
			--|     dynamiques un jour, passer au descripteur, pas a l'expression.
			--| Le prefixe .all NON contraint (bornes objet au tas, Q1b) tombe au
			--| TROU ci-dessous par la garde du elsif : bruyant, pas silencieux.
      declare
```

**Bloc à remplacer**

```ada
        PREFIX_ARRAY_TYPE	: TREE		:= D( SM_EXP_TYPE, NAME );
```

**Bloc à insérer à la place**

```ada
        PREFIX_ARRAY_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) );
```

### CODE_SELECTED : P.F renommant un litteral

**Ancre**

```ada
	end if;
	FIXES.CODE_VALEUR_STATIQUE( D( SM_VALUE, DESIGNATOR ), D( SM_EXP_TYPE, DESIGNATOR ) );		--| lot 73 : SYSTEM.TICK, SYSTEM.MIN_INT

        elsif  DESIGNATOR_DEFN.TY = DN_CHARACTER_ID  then							--| lot 93 : P.'C' (c41320a) -- sa
	PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, DESIGNATOR_DEFN ) ) );				--| position, comme 'C' direct

```

**Bloc à insérer après l'ancre**

```ada
        elsif  ( DESIGNATOR_DEFN.TY = DN_FUNCTION_ID  or else  DESIGNATOR_DEFN.TY = DN_OPERATOR_ID )	--| lot 108 : P.F renommant un litteral
	  and then  ( SUBPROGRAM_ORIGIN( DESIGNATOR_DEFN ).TY = DN_ENUMERATION_ID				--| (c87b50a) : sa position, comme
		    or else  SUBPROGRAM_ORIGIN( DESIGNATOR_DEFN ).TY = DN_CHARACTER_ID )			--| l'appel direct (APPELS)
	then
	  PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, SUBPROGRAM_ORIGIN( DESIGNATOR_DEFN ) ) ) );

```


## `expander-instructions.adb`

### HORS_32_BITS (nouveau)

**Ancre**

```ada
      CODI.TROU( "CODE_BLOCK_LOOP", BLOCK_LOOP );								--| vague 3, HORS LISTE triage : dispatch muet
    end if;
  end	CODE_BLOCK_LOOP;
	---------------


```

**Bloc à insérer après l'ancre**

```ada
			------------
  function		HORS_32_BITS		( EXP :TREE )	return BOOLEAN
  is			------------
	-- Lot 108 : EXP a une valeur statique entiere non representable sur 32 bits.
	-- Une petite valeur est un HI ; une grande, un noeud dont PRINT_NUM donne
	-- l'ecriture decimale (blancs, '-', zeros de tete), comparee a 2147483647
	-- (ou 2147483648 si negative).
    V	: TREE;
  begin
    case  EXP.TY  is
    when DN_NUMERIC_LITERAL | DN_USED_OBJECT_ID | DN_PARENTHESIZED | DN_FUNCTION_CALL =>
      V := D( SM_VALUE, EXP );
    when others =>
      return  FALSE;
    end case;
    if  V = TREE_VOID  or else  V.PT = HI  or else  V.TY /= DN_NUM_VAL  then
      return  FALSE;
    end if;
    declare
      S		:constant STRING	:= PRINT_NUM( V );
      DEB		: POSITIVE	:= S'FIRST;
      LIMITE		: STRING( 1 .. 10 )	:= "2147483647";
    begin
      while  DEB < S'LAST  and then  ( S( DEB ) = '-'  or else  S( DEB ) = ' '  or else  S( DEB ) = '+'
				   or else  S( DEB ) = '0' )  loop
        if  S( DEB ) = '-'  then  LIMITE( 10 ) := '8';  end if;
        DEB := DEB + 1;
      end loop;
      if  S'LAST - DEB + 1 /= 10  then
        return  S'LAST - DEB + 1 > 10;
      end if;
      return  S( DEB .. S'LAST ) > LIMITE;
    end;
  end	HORS_32_BITS;
	------------


```

### CODE_LOOP : bornes hors d'INTEGER

**Ancre**

```ada
        NEW_LINE;

        if  ITERATION_RANGE = TREE_VOID  then
	ITERATION_RANGE := D( SM_RANGE, D( SM_OBJ_TYPE, ITERATION_ID ) );
        end if;

```

**Bloc à insérer après l'ancre**

```ada
        if  TYPE_CHAR = 'D'  and then  ITERATION_RANGE.TY = DN_RANGE					--| lot 108 (LRM 3.6.1, 5.5 ; c55b08a) :
	and then  ( HORS_32_BITS( D( AS_EXP1, ITERATION_RANGE ) )					--| borne statique universelle hors
		  or else  HORS_32_BITS( D( AS_EXP2, ITERATION_RANGE ) ) )				--| d'INTEGER, intervalle nul ou non
        then
	PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
        end if;

```

### INVERSE_RECURSE_ON_PARAMETERS : nombre nomme actuel

**Ancre**

```ada
	    CODI.TROU( "INVERSE_RECURSE_ON_PARAMETERS actuel DN_COMPONENT_ID (LI sans operande)", DEFN );

	  elsif  DEFN.TY = DN_DISCRIMINANT_ID  and then  FRM_PRM_ID.TY = DN_IN_ID  then			--| lot 83 : F (D) dans la valeur par defaut
	    EXPRESSIONS.CODE_EXP( ACT_PRM );								--| d'un composant (c32117a) : lu dans l'objet
												--| record courant (option B, CODE_USED_OBJECT_ID)
	  elsif  DEFN.TY = DN_NUMBER_ID  then								-- Appel avec un nombre nomme
```

**Bloc à remplacer**

```ada
	    EXPRESSIONS.CODE_EXP( D( SM_INIT_EXP, DEFN ) );						--| plie A L'USAGE — idiome expressions:450
```

**Bloc à insérer à la place**

```ada
	    EXPRESSIONS.CODE_EXP( ACT_PRM );								--| lot 108 : par CODE_USED_OBJECT_ID, valeur
												--| statique controlee dans le type du formel
												--| (MAX_INT vers INTEGER, c46014a) ; avant :						--| plie A L'USAGE — idiome expressions:450
```


## `expander-represented_items.adb`

### REPRESENTED_RECORD_SIZE_BITS : SM_SIZE et CD_IMPL_SIZE testes avant lecture

**Ancre**

```ada
    if  TS.TY = DN_PRIVATE  or else  TS.TY = DN_L_PRIVATE  then
      TS := D( SM_TYPE_SPEC, TS );
    elsif  TS.TY = DN_INCOMPLETE  then
      TS := D( XD_FULL_TYPE_SPEC, TS );
    end if;

```

**Bloc à remplacer**

```ada
    begin
      SIZE_BITS := DI( SM_SIZE, TS );									-- 1. Source prioritaire : clause "for T'SIZE use N".
    exception
      when others =>
        SIZE_BITS := 0;
    end;

    if  SIZE_BITS > 0  then
      return  SIZE_BITS;
    end if;

    USED_BITS := REP_RECORD_USED_BITS( TS );								-- 2. Calcul minimal à partir des comp_rep.
    if  USED_BITS > 0  then
      return  USED_BITS;
    end if;

    -- 3. Dernier recours : CD_IMPL_SIZE si déjà posé.
    begin
      SIZE_BITS := DI( CD_IMPL_SIZE, TS );
    exception
      when others =>  SIZE_BITS := 0;
    end;
```

**Bloc à insérer à la place**

```ada
    if  D( SM_SIZE, TS ).PT = HI  then								-- 1. Source prioritaire : clause "for T'SIZE use N".
      SIZE_BITS := DI( SM_SIZE, TS );									--| lot 108 : tester avant de lire (DI ecrit
    end if;												--| un diagnostic dans le .FINC, a39005g)

    if  SIZE_BITS > 0  then
      return  SIZE_BITS;
    end if;

    USED_BITS := REP_RECORD_USED_BITS( TS );								-- 2. Calcul minimal à partir des comp_rep.
    if  USED_BITS > 0  then
      return  USED_BITS;
    end if;

    -- 3. Dernier recours : CD_IMPL_SIZE si déjà posé.
    if  D( CD_IMPL_SIZE, TS ).PT = HI  then
      SIZE_BITS := DI( CD_IMPL_SIZE, TS );
    end if;
```

### CODE_REPRESENTED_RECORD_DECL

**Ancre**

```ada
    if  not IS_SMALL_REP_RECORD( TYPE_SPEC )  then
      PUT_LINE( "; REPRESENTED_ITEMS.CODE_REPRESENTED_RECORD_DECL : representation trop generale "
	      & TYPE_ID_STR );
      raise  PROGRAM_ERROR;
    end if;

```

**Bloc à remplacer**

```ada
    SIZE_BITS := REPRESENTATION_SIZE_BITS( TYPE_SPEC );
    DI( CD_LEVEL, TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
```

**Bloc à insérer à la place**

```ada
    SIZE_BITS := REPRESENTED_RECORD_SIZE_BITS( TYPE_SPEC );						--| lot 108 : sans clause SIZE, la taille
    DI( CD_LEVEL, TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );							--| couverte par les composants (a39005g)
```


## `expander-utils.adb`

### TYPE_INFO_STR

**Ancre**

```ada
  begin
    if  SRC.TY in CLASS_VC_NAME  then
      return  NAME_STR & "__type";
    elsif  PORTEUR'LENGTH > 0  then								--| lot 82 : sous-type anonyme nomme
      return  NAME_STR & PORTEUR;								--| d'apres son porteur (_A__desig, _T__comp)
    elsif  TYPE_SPEC.TY = DN_ENUMERATION							--| base ANONYME d'une enumeration derivee
```

**Bloc à remplacer**

```ada
      and then  SRC.TY = DN_TYPE_ID								--| contrainte (TYPE T IS NEW P RANGE A .. B) :
```

**Bloc à insérer à la place**

```ada
      and then  ( SRC.TY = DN_TYPE_ID  or else  SRC.TY = DN_PRIVATE_TYPE_ID				--| contrainte (TYPE T IS NEW P RANGE A .. B) :
	        or else  SRC.TY = DN_L_PRIVATE_TYPE_ID )						--| lot 108 : aussi un prive complete (a74106a)
```


## `idl-sem_phase-expreso.adb`

### RESOLVE_EXP_NU

**Ancre**

```ada
	elsif DEFN.TY in CLASS_TYPE_NAME then
				        -- (FOR NAME OF TASK TYPE INSIDE THE TASK BODY)
	  D (SM_EXP_TYPE, EXP, D (SM_TYPE_SPEC, DEFN));
	elsif DEFN /= TREE_VOID then
	  D (SM_EXP_TYPE, EXP, D (SM_OBJ_TYPE, DEFN));
	  D (SM_VALUE, EXP, GET_STATIC_VALUE (DEFN));
```

**Bloc à remplacer**

```ada
	  if DEFN.TY = DN_NUMBER_ID and then TYPE_SPEC /= TREE_VOID and then TYPE_SPEC.TY = DN_FIXED then
```

**Bloc à insérer à la place**

```ada
	  if DEFN.TY = DN_NUMBER_ID and then TYPE_SPEC /= TREE_VOID
	    and then ( TYPE_SPEC.TY = DN_FIXED or else TYPE_SPEC.TY = DN_INTEGER )		-- LOT 108 : AUSSI EN CONTEXTE ENTIER
	  then								-- (MAX_INT HORS D'INTEGER, c46014a)
```


## `idl-sem_phase-instant.adb`

### RESTRICTION_ES (nouveau)

**Ancre**

```ada
	null;
      end case;
    end if;
  end VERIFIER_ACTUEL_TYPE;
      --|-------------------------------------------------------------------------------------------
      --|
```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 108 : RESTRICTION D'IMPLEMENTATION (LRM 14.2, ACVC ae2101c/h � N/A => ERROR �) : SEQUENTIAL_IO
      --|	ET DIRECT_IO NE S'INSTANCIENT PAS AVEC UN TYPE NON CONTRAINT (TABLEAU NON CONTRAINT, ARTICLE A
      --|	DISCRIMINANTS SANS VALEUR PAR DEFAUT) : LE RUNTIME RANGE DES ELEMENTS DE TAILLE FIXE.
  procedure RESTRICTION_ES (FORMAL_ID, ACTUAL_EXP : TREE) is
    GENERIQUE	: TREE	:= TREE_VOID;
    DEFN	: TREE	:= TREE_VOID;
    T	: TREE;
    DSCRMTS	: SEQ_TYPE;
    DSCRMT	: TREE;
    INDEFINI	: BOOLEAN	:= FALSE;
  begin
    if A_ATTRIBUT (XD_REGION, FORMAL_ID) then
      GENERIQUE := D (XD_REGION, FORMAL_ID);
    end if;
    if GENERIQUE.PT /= P or else GENERIQUE.TY /= DN_GENERIC_ID
      or else ( PRINT_NAME (D (LX_SYMREP, GENERIQUE)) /= "SEQUENTIAL_IO"
	      and then PRINT_NAME (D (LX_SYMREP, GENERIQUE)) /= "DIRECT_IO" )
    then
      return;
    end if;
    if ACTUAL_EXP.PT = P and then ACTUAL_EXP.TY = DN_USED_NAME_ID then
      DEFN := D (SM_DEFN, ACTUAL_EXP);
    elsif ACTUAL_EXP.PT = P and then ACTUAL_EXP.TY = DN_SELECTED then
      DEFN := D (SM_DEFN, D (AS_DESIGNATOR, ACTUAL_EXP));
    end if;
    if DEFN.PT /= P or else DEFN.TY not in CLASS_TYPE_NAME then
      return;
    end if;
    T := REQ_UTIL.VUE_SCALAIRE (D (SM_TYPE_SPEC, DEFN));
    if T.PT /= P then
      return;
    elsif T.TY = DN_ARRAY then
      INDEFINI := TRUE;
    elsif T.TY = DN_RECORD and then A_ATTRIBUT (SM_DISCRIMINANT_S, T) and then D (SM_DISCRIMINANT_S, T) /= TREE_VOID then
      DSCRMTS := LIST (D (SM_DISCRIMINANT_S, T));
      if not IS_EMPTY (DSCRMTS) then
        DSCRMT := HEAD (DSCRMTS);
        INDEFINI := DSCRMT.TY = DN_DSCRMT_DECL and then D (AS_EXP, DSCRMT) = TREE_VOID;
      end if;
    end if;
    if INDEFINI then
      ERROR (D (LX_SRCPOS, ACTUAL_EXP), "IMPLEMENTATION RESTRICTION : " & PRINT_NAME (D (LX_SYMREP, GENERIQUE))
				   & " WITH AN UNCONSTRAINED ELEMENT TYPE");
    end if;
  end RESTRICTION_ES;

```

### WALK_GENERIC_ACTUAL : appel de RESTRICTION_ES

**Ancre**

```ada
        REQ_UTIL.FORCER_MARQUE (ACTUAL_EXP);						--| LOT 106 (LRM 13.1)

      when DN_PRIVATE_TYPE_ID | DN_L_PRIVATE_TYPE_ID =>
        ACTUAL_EXP := WALK_TYPE_MARK (ACTUAL_EXP);
        VERIFIER_ACTUEL_TYPE (NODE_HASH, FORMAL_ID, ACTUAL_EXP);				--| LOT 95 (LRM 12.3.2)
        REQ_UTIL.FORCER_MARQUE (ACTUAL_EXP);						--| LOT 106 (LRM 13.1)
```

**Bloc à insérer après l'ancre**

```ada
        RESTRICTION_ES (FORMAL_ID, ACTUAL_EXP);						--| LOT 108 (ae2101c/h)
```


## `legal108.ada`

### Temoin legal108 (nouveau fichier)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
-- LEGAL108 : lot 108.
--   Programme legal dont l'execution couvre les corrections du lot 108 :
--   attribut d'un type incomplet complete par un derive flottant ;
--   nombre nomme hors d'INTEGER passe en parametre (CONSTRAINT_ERROR) ;
--   boucle FOR sur des bornes universelles hors d'INTEGER ; P.F renommant
--   un litteral d'enumeration ; division flottante par zero et 0.0 ** (-1)
--   (NUMERIC_ERROR, 'MACHINE_OVERFLOWS vrai) ; comparaison statique de
--   reels universels (exacte) ; 'LENGTH d'un tableau a bornes 64 bits nul ;
--   'IMAGE et 'VALUE d'une enumeration a clause de representation ;
--   article a clause de representation sans clause 'SIZE.
WITH REPORT; USE REPORT;
WITH SYSTEM;
PROCEDURE LEGAL108 IS

     TYPE T_FLOAT IS DIGITS 5 RANGE -4.0 .. 4.0;
     TYPE INC;
     TYPE INC IS NEW T_FLOAT;

     TYPE GRAND IS RANGE SYSTEM.MIN_INT .. SYSTEM.MAX_INT;
     TYPE VIDE IS ARRAY (GRAND RANGE SYSTEM.MAX_INT .. SYSTEM.MIN_INT) OF INTEGER;

     TYPE ETAT IS (BAS, MOYEN, HAUT);
     FOR ETAT USE (BAS => 2, MOYEN => 4, HAUT => 300);

     TYPE MOT IS
          RECORD
               V : INTEGER;
          END RECORD;
     FOR MOT USE
          RECORD
               V AT 0 RANGE 0 .. INTEGER'SIZE - 1;
          END RECORD;

     PACKAGE P IS
          TYPE COULEUR IS (ROUGE, VERT);
     END P;
     PACKAGE Q IS
          FUNCTION ROUGE RETURN P.COULEUR RENAMES P.ROUGE;
          FUNCTION VERT RETURN P.COULEUR RENAMES P.VERT;
     END Q;

     ENORME  : CONSTANT := SYSTEM.MAX_INT - 10;
     ENORME2 : CONSTANT := ENORME - 15;
     X       : FLOAT := 0.0;
     B       : BOOLEAN;
     I       : INTEGER;
     M       : MOT;
     COMPTE  : INTEGER := 0;

     FUNCTION IDENT_F (F : FLOAT) RETURN FLOAT IS
     BEGIN
          IF EQUAL (3, 3) THEN
               RETURN F;
          ELSE
               RETURN 1.0;
          END IF;
     END IDENT_F;

BEGIN
     TEST ("LEGAL108", "CORRECTIONS DU LOT 108");

     IF INC'MANTISSA /= T_FLOAT'MANTISSA OR INC'MANTISSA /= 18 THEN
          FAILED ("INC'MANTISSA");
     END IF;

     BEGIN
          I := IDENT_INT (SYSTEM.MAX_INT);
          FAILED ("MAX_INT VERS INTEGER SANS EXCEPTION");
     EXCEPTION
          WHEN CONSTRAINT_ERROR | NUMERIC_ERROR => NULL;
     END;

     BEGIN
          FOR K IN ENORME .. ENORME2 LOOP
               COMPTE := COMPTE + 1;
          END LOOP;
          FAILED ("BORNES DE BOUCLE HORS D'INTEGER SANS EXCEPTION");
     EXCEPTION
          WHEN CONSTRAINT_ERROR | NUMERIC_ERROR => NULL;
     END;

     IF P."/=" (Q.ROUGE, P.ROUGE) OR P."/=" (Q.VERT, P.VERT) THEN
          FAILED ("LITTERAL RENOMME");
     END IF;

     BEGIN
          X := 1.0 / IDENT_F (X);
          FAILED ("DIVISION FLOTTANTE PAR ZERO SANS EXCEPTION");
     EXCEPTION
          WHEN CONSTRAINT_ERROR | NUMERIC_ERROR => NULL;
     END;

     BEGIN
          X := IDENT_F (0.0) ** (-1);
          FAILED ("0.0 ** (-1) SANS EXCEPTION");
     EXCEPTION
          WHEN CONSTRAINT_ERROR | NUMERIC_ERROR => NULL;
     END;

     B := 0.1 * 0.1 /= 0.01;
     IF B THEN
          FAILED ("COMPARAISON STATIQUE DE REELS UNIVERSELS");
     END IF;

     IF VIDE'LENGTH /= 0 THEN
          FAILED ("'LENGTH D'UN TABLEAU NUL A BORNES 64 BITS");
     END IF;

     IF ETAT'IMAGE (HAUT) /= "HAUT" OR ETAT'VALUE ("MOYEN") /= MOYEN
        OR ETAT'POS (HAUT) /= 2 OR ETAT'WIDTH /= 5 THEN
          FAILED ("ENUMERATION A CLAUSE DE REPRESENTATION");
     END IF;

     M.V := IDENT_INT (7);
     IF M.V /= 7 THEN
          FAILED ("ARTICLE A CLAUSE DE REPRESENTATION");
     END IF;

     RESULT;
END LEGAL108;
```

