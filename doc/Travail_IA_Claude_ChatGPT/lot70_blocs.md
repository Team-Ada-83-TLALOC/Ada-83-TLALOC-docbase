# Lot 70 : retrait du modèle partagé des génériques (temps 2c)

*Après le lot 69 (commit `b7d58ef0`). Patch équivalent : `lot70.patch`. Note : `conception_generiques_temps2.md` § 9. Témoins : `temoins_lot70.md`.*

**Ce que fait le lot.** Toute instance d'un générique est désormais une copie de son corps, compilée comme du code ordinaire ; le modèle partagé (paramètre GFP, micro-procédures d'actuels, enveloppes, accès par le cadre générique) est retiré de l'expanseur, environ 1 600 lignes. Seules exceptions : `UNCHECKED_CONVERSION` et `UNCHECKED_DEALLOCATION`, dont l'expanseur fabrique le corps (`CODE_INSTANCE_INTRINSEQUE`). Une instanciation dont le corps n'est pas disponible est refusée par le frontal (LRM 10.3). ENUMERATION_IO passe à la copie (corps préparé au lot 69) ; FIXED_IO.GET contrôle le sous-type. La conversion non contrôlée d'un énuméré à clause de représentation rend son code (limite du lot 60).

**Hors sources.** `bin/comp_TLALOC` : fasmg passe de `-p20` à `-p50` (TLALOC demande maintenant 21 passes, il en demandait 20 au lot 69 ; `-p` n'est qu'un maximum). Pas d'unité nouvelle dans le runtime, rien à changer dans `comp_PREDEFS`, `TLALOC.X86_64LFAS` ni `campagne_acvc.py`.

**Amorçage.** Le T2 du lot 69 compile ces sources, runtime compris (vérifié : « mêmes sources, deux compilateurs », `T_b` = T2t).

**Lecture.** Les blocs de l'expanseur sont surtout des suppressions : le titre dit « (supprimé) » quand un sous-programme disparaît entier. Les réécritures sont `CODE_SUBPROG_ENTRY_DECL` (avec la nouvelle `CODE_INSTANCE_INTRINSEQUE`, `expander-declarations.adb`) et, dans le frontal, `EXIGE_UN_CORPS` / `SIGNALER_CORPS_ABSENTS` (`idl-sem_phase-gen_subs.adb`).

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `comp_TLALOC`

### Assemblage de T2 par fasmg (passes)

**Ancre**

```ada
  rm -f T2f.exe
  echo "          ----------------------"
  echo "          Assemble T2 with fasmg"
  echo "          ----------------------"
  cd ./ADA__LIB

```

**Bloc à remplacer**

```ada
  ./fasmg -p20 ./TLALOC.X86_64LFAS ./T2f.exe || exit 1
```

**Bloc à insérer à la place**

```ada
  # lot 70 : TLALOC demande 21 passes (20 au lot 69) ; -p ne fixe qu'un maximum
  ./fasmg -p50 ./TLALOC.X86_64LFAS ./T2f.exe || exit 1
```

### Assemblage de T3 par fasmg (passes)

**Ancre**

```ada

  echo "          ----------------------"
  echo "          Assemble T3 with fasmg"
  echo "          ----------------------"
  cd ./ADA__LIB

```

**Bloc à remplacer**

```ada
  ./fasmg -p20 ./TLALOC.X86_64LFAS ./T3f.exe || exit 1
```

**Bloc à insérer à la place**

```ada
  ./fasmg -p50 ./TLALOC.X86_64LFAS ./T3f.exe || exit 1
```


## `text_io.adb`

### FIXED_IO.GET (chaine) : controle de NUM'FIRST, NUM'LAST

**Ancre**

```ada
      VAL		: LONG_FLOAT;
      R			: LONG_FLOAT;

    begin
      ANALYSER( FROM, LEX_REEL, DEBUT, FIN );							-- END_ERROR, DATA_ERROR (syntaxe)
      VAL := VALEUR_REELLE( FROM( DEBUT .. FIN ) );							-- DATA_ERROR (base, chiffre, valeur)
```

**Bloc à remplacer**

```ada
      -- LRM 14.3.8 : DATA_ERROR si V est hors du sous-type NUM. NUM'FIRST et
      -- NUM'LAST d'un formel reel ne sont pas compiles dans le corps generique
      -- (ils rendent 0) : controle differe a la session des generiques.
```

**Bloc à insérer à la place**

```ada
      if  VAL < LONG_FLOAT( NUM'FIRST )  or else  VAL > LONG_FLOAT( NUM'LAST )  then			-- LRM 14.3.8 : DATA_ERROR si la valeur est
        raise DATA_ERROR;										-- hors du sous-type NUM (lot 70 : instance
      end if;											-- copiee, NUM est le sous-type actuel)
```

### corps d'ENUMERATION_IO (debut) : images par ENUM'IMAGE

**Ancre**

```ada
			-- Generic package for Input-Output of Enumeration types


			--------------
  package body		ENUMERATION_IO
  is			--------------
```

**Bloc à remplacer**

```ada

			---
    procedure		PUT		( FILE  :in FILE_TYPE;
					  ITEM  :in ENUM;
					  WIDTH :in FIELD		:= DEFAULT_WIDTH;
					  SET   :in TYPE_SET	:= DEFAULT_SETTING
					)
    is			---

		---------------
      function	GET_ENUM_IMAGES			return STRING
      is		---------------
      begin
        ASM_OP_2'( OPCODE => La,  LVL => 1, OFS => -40 );							-- empiler @GFP_disp
        ASM_OP_3'( OPCODE => LIVa,  DISP => -8, OFS=> 16 );							-- deref __u_ofs → IMAGES
        ASM_OP_2'( OPCODE => Sa,  LVL => 2, OFS => -8 );							-- stocker dans result_ofs

      end GET_ENUM_IMAGES;
	---------------

    begin
      DEBUT_ELEMENT( FILE );										-- LRM 14.3.5 : LAYOUT_ERROR, NEW_LINE
      if  ENUM'POS( ITEM ) < ENUM'POS( ENUM'FIRST )  or else  ENUM'POS( ITEM ) > ENUM'POS( ENUM'LAST )  then
        raise CONSTRAINT_ERROR;								-- LRM 6.4.1 : ITEM hors du sous-type ENUM (lot 29 ;
      end if;										-- controle que l'appel d'une instance omet)
      declare
        IMAGES_STR		:constant STRING		:= GET_ENUM_IMAGES;
        POS_VAL		: INTEGER			:= ENUM'POS( ITEM );
        I			: POSITIVE		:= IMAGES_STR'FIRST;
        REP		: INTEGER;
        LEN		: INTEGER;
        IMG_START		: POSITIVE;
        PAD		: INTEGER;
      begin
        -- Parcourir les triplets (REP, LEN, cars...) dans IMAGES_STR
        while  I <= IMAGES_STR'LAST  loop
	REP := CHARACTER'POS( IMAGES_STR( I ) );
	LEN := CHARACTER'POS( IMAGES_STR( I + 1 ) );
	if  REP = POS_VAL  then
	  IMG_START := I + 2;
	  -- Ecrire les caracteres de l'image
	  for  J in 0 .. LEN - 1  loop
	    if  SET = LOWER_CASE  and then  IMAGES_STR( IMG_START ) /= '''  then			-- LRM 14.3.9 : un litteral caractere
	      declare										-- s'ecrit tel quel
	        CH	: CHARACTER	:= IMAGES_STR( IMG_START + J );
	      begin
	        if  CH >= 'A'  and then  CH <= 'Z'  then
		CH := CHARACTER'VAL( CHARACTER'POS( CH ) + 32 );
	        end if;
	        PUT( FILE, CH );
	      end;
	    else
	      PUT( FILE, IMAGES_STR( IMG_START + J ) );
	    end if;
	  end loop;
	  -- LRM 14.3.9(10) : cadrage a GAUCHE, blancs de QUEUE si
	  -- WIDTH depasse l'image (deviation console corrigee).
	  PAD := WIDTH - LEN;
	  if  PAD > 0  then
	    for  J in 1 .. PAD  loop
	      PUT( FILE, ' ' );
	    end loop;
	  end if;
	  FIN_ELEMENT( FILE );
	  return;
	end if;
	I := I + 2 + LEN;
        end loop;
      end;


```

**Bloc à insérer à la place**

```ada
		-- Lot 69 (temps 2 des generiques) : les instances sont des copies du corps,
		-- compilees comme du code ordinaire ; les images viennent de ENUM'IMAGE (plus
		-- de table lue par le GFP de l'instance, en code machine).

		----------
    function	MINUSCULES	( IMG :STRING )		return STRING
    is		----------
      R		: STRING( 1 .. IMG'LENGTH )	:= IMG;
    begin
      if  R'LENGTH > 0  and then  R( 1 ) /= '''  then						-- LRM 14.3.9 : un litteral caractere
        for  K in R'RANGE  loop									-- s'ecrit tel quel
	if  R( K ) >= 'A'  and then  R( K ) <= 'Z'  then
	  R( K ) := CHARACTER'VAL( CHARACTER'POS( R( K ) ) + 32 );
	end if;
        end loop;
      end if;
      return R;

    end	MINUSCULES;
	----------

		-----
    function	UPPER		( CH : CHARACTER )		return CHARACTER
    is		-----
    begin
      if  CH >= 'a'  and then  CH <= 'z'  then
        return  CHARACTER'VAL( CHARACTER'POS( CH ) - 32 );
      else
        return  CH;
      end if;

    end	UPPER;
	-----

			---
    procedure		PUT		( FILE  :in FILE_TYPE;
					  ITEM  :in ENUM;
					  WIDTH :in FIELD		:= DEFAULT_WIDTH;
					  SET   :in TYPE_SET	:= DEFAULT_SETTING
					)
    is			---
    begin
      DEBUT_ELEMENT( FILE );										-- LRM 14.3.5 : LAYOUT_ERROR, NEW_LINE
      if  ENUM'POS( ITEM ) < ENUM'POS( ENUM'FIRST )  or else  ENUM'POS( ITEM ) > ENUM'POS( ENUM'LAST )  then
        raise CONSTRAINT_ERROR;								-- LRM 6.4.1 : ITEM hors du sous-type ENUM (lot 29 ;
      end if;										-- controle que l'appel d'une instance omet)
      declare
        IMG		:constant STRING	:= ENUM'IMAGE( ITEM );
      begin
        if  SET = LOWER_CASE  then
	PUT( FILE, MINUSCULES( IMG ) );
        else
	PUT( FILE, IMG );
        end if;
        for  J in 1 .. WIDTH - IMG'LENGTH  loop							-- LRM 14.3.9(10) : cadrage a GAUCHE,
	PUT( FILE, ' ' );									-- blancs de QUEUE
        end loop;
      end;
```

### corps d'ENUMERATION_IO (suite)

**Ancre**

```ada
					  ITEM :out ENUM;
					  LAST :out POSITIVE
					)
    is			---

      DEBUT, FIN		: INTEGER;
```

**Bloc à remplacer**

```ada
      P			: INTEGER;
      REP			: INTEGER;
      LEN			: INTEGER;
      IMG_START		: INTEGER;
      OK			: BOOLEAN;

		---------------
      function	GET_ENUM_IMAGES			return STRING
      is		---------------
      begin
        ASM_OP_2'( OPCODE => La,   LVL => 1, OFS => -32 );							-- empiler @GFP_disp
        ASM_OP_3'( OPCODE => LIVa, DISP => -8, OFS => 16 );							-- deref __u_ofs -> IMAGES
        ASM_OP_2'( OPCODE => Sa,   LVL => 2, OFS => -8 );							-- stocker dans result_ofs

      end GET_ENUM_IMAGES;
	---------------

		-----
      function	UPPER		( CH : CHARACTER )		return CHARACTER
      is		-----
      begin
        if  CH >= 'a'  and then  CH <= 'z'  then
	return  CHARACTER'VAL( CHARACTER'POS( CH ) - 32 );
        else
	return  CH;
        end if;

      end UPPER;
	-----

    begin
      ANALYSER( FROM, LEX_ENUM, DEBUT, FIN );							-- LRM 14.3.9 : END_ERROR, DATA_ERROR
      declare
        IMAGES_STR		: constant STRING	:= GET_ENUM_IMAGES;

      begin
        P := IMAGES_STR'FIRST;

      -- IMAGES_STR contient des triplets :
      --	 REP, LEN, caracteres_de_l_image
        while  P <= IMAGES_STR'LAST  loop

	REP := CHARACTER'POS( IMAGES_STR( P ) );
	LEN := CHARACTER'POS( IMAGES_STR( P + 1 ) );
	IMG_START := P + 2;

	if  LEN = FIN - DEBUT + 1  then							-- le lexeme entier, pas un prefixe
	  OK := TRUE;
	  for  J in 0 .. LEN - 1  loop
	    if  FROM( DEBUT ) = '''  then							-- litteral caractere : exact
	      if  FROM( DEBUT + J ) /= IMAGES_STR( IMG_START + J )  then OK := FALSE; end if;
	    elsif  UPPER( FROM( DEBUT + J ) ) /= UPPER( IMAGES_STR( IMG_START + J ) )  then	-- identificateur : sans casse
	      OK := FALSE;
	    end if;
	  end loop;

	  if  OK  then
	    if  REP < ENUM'POS( ENUM'FIRST )  or else  REP > ENUM'POS( ENUM'LAST )  then
	      raise DATA_ERROR;								-- LRM 14.3.9(12) : hors du sous-type ENUM (lot 29)
	    end if;
	    ITEM := ENUM'VAL( REP );
	    LAST := FIN;
	    return;
	  end if;
	end if;

	P := P + 2 + LEN;
        end loop;

        raise DATA_ERROR;								-- LRM 14.3.9(12) : image inconnue
      end;

    end	GET;
	---


			---
    procedure		PUT		( TO   :out STRING;
					  ITEM :in ENUM;
					  SET  :in TYPE_SET		:= DEFAULT_SETTING
					)
    is			---

		---------------
      function	GET_ENUM_IMAGES			return STRING
      is		---------------
      begin
        ASM_OP_2'( OPCODE => La,   LVL => 1, OFS => -32 );		-- empiler @GFP_disp
        ASM_OP_3'( OPCODE => LIVa, DISP => -8, OFS => 16 );		-- deref __u_ofs -> IMAGES
        ASM_OP_2'( OPCODE => Sa,   LVL => 2, OFS => -8 );		-- stocker dans result_ofs

      end GET_ENUM_IMAGES;
	---------------

    begin
      if  ENUM'POS( ITEM ) < ENUM'POS( ENUM'FIRST )  or else  ENUM'POS( ITEM ) > ENUM'POS( ENUM'LAST )  then
        raise CONSTRAINT_ERROR;								-- LRM 6.4.1 : ITEM hors du sous-type ENUM (lot 29)
      end if;
      declare
        IMAGES_STR		: constant STRING		:= GET_ENUM_IMAGES;
        POS_VAL		: INTEGER			:= ENUM'POS( ITEM );
        I			: POSITIVE		:= IMAGES_STR'FIRST;
        REP		: INTEGER;
        LEN		: INTEGER;
        IMG_START		: POSITIVE;
        PAD		: INTEGER;
        DST		: INTEGER;
        CH		: CHARACTER;
      begin

        -- Par defaut, remplir le champ avec des blancs.
        for  K in TO'FIRST .. TO'LAST  loop
	TO( K ) := ' ';
        end loop;

        -- Parcourir les triplets (REP, LEN, caracteres...) dans IMAGES_STR.
        while  I <= IMAGES_STR'LAST  loop

	REP := CHARACTER'POS( IMAGES_STR( I ) );
	LEN := CHARACTER'POS( IMAGES_STR( I + 1 ) );

	if  REP = POS_VAL  then

	  IMG_START := I + 2;

	  if  LEN > TO'LENGTH  then
	    raise LAYOUT_ERROR;							-- LRM 14.3.9(13)
	  end if;

--	    PAD := TO'LENGTH - LEN;
--	    DST := TO'FIRST + PAD;
	  DST := TO'FIRST;

	  for  J in 0 .. LEN - 1  loop
	    CH := IMAGES_STR( IMG_START + J );

	    if  SET = LOWER_CASE  then
	      if  CH >= 'A'  and then  CH <= 'Z'  then
	        CH := CHARACTER'VAL( CHARACTER'POS( CH ) + 32 );
	      end if;
	    end if;

	    TO( DST + J ) := CH;
	  end loop;

	  return;

	end if;

	I := I + 2 + LEN;
        end loop;

        -- Cas normalement impossible : ITEM doit toujours avoir une image.
        raise PROGRAM_ERROR;

```

**Bloc à insérer à la place**

```ada
      OK			: BOOLEAN;

    begin
      ANALYSER( FROM, LEX_ENUM, DEBUT, FIN );							-- LRM 14.3.9 : END_ERROR, DATA_ERROR
      for  V in ENUM'FIRST .. ENUM'LAST  loop							-- LRM 14.3.9(12) : hors du sous-type
        declare											-- ENUM, DATA_ERROR comme une image
	IMG	:constant STRING	:= ENUM'IMAGE( V );						-- inconnue
	LEN	:constant INTEGER	:= IMG'LENGTH;
        begin
	if  LEN = FIN - DEBUT + 1  then								-- le lexeme entier, pas un prefixe
	  OK := TRUE;
	  for  J in 0 .. LEN - 1  loop
	    if  FROM( DEBUT ) = '''  then								-- litteral caractere : exact
	      if  FROM( DEBUT + J ) /= IMG( IMG'FIRST + J )  then OK := FALSE; end if;
	    elsif  UPPER( FROM( DEBUT + J ) ) /= UPPER( IMG( IMG'FIRST + J ) )  then		-- identificateur : sans casse
	      OK := FALSE;
	    end if;
	  end loop;
	  if  OK  then
	    ITEM := V;
	    LAST := FIN;
	    return;
	  end if;
	end if;
        end;
      end loop;
      raise DATA_ERROR;										-- LRM 14.3.9(12) : image inconnue

    end	GET;
	---


			---
    procedure		PUT		( TO   :out STRING;
					  ITEM :in ENUM;
					  SET  :in TYPE_SET		:= DEFAULT_SETTING
					)
    is			---
    begin
      if  ENUM'POS( ITEM ) < ENUM'POS( ENUM'FIRST )  or else  ENUM'POS( ITEM ) > ENUM'POS( ENUM'LAST )  then
        raise CONSTRAINT_ERROR;								-- LRM 6.4.1 : ITEM hors du sous-type ENUM (lot 29)
      end if;
      declare
        IMG		:constant STRING	:= ENUM'IMAGE( ITEM );
      begin
        if  IMG'LENGTH > TO'LENGTH  then
	raise LAYOUT_ERROR;								-- LRM 14.3.9(13)
        end if;
        for  K in TO'RANGE  loop									-- cadrage a gauche, blancs de queue
	TO( K ) := ' ';
        end loop;
        if  SET = LOWER_CASE  then
	TO( TO'FIRST .. TO'FIRST + IMG'LENGTH - 1 ) := MINUSCULES( IMG );
        else
	TO( TO'FIRST .. TO'FIRST + IMG'LENGTH - 1 ) := IMG;
        end if;
```


## `expander-declarations-types_decls.adb`

### CODE_COMPATIBILITE_INTERVALLE

**Ancre**

```ada
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    FLOTTANT	:constant BOOLEAN	:= TYPE_SPEC.TY = DN_FLOAT;
    MARQUE_NOM	: TREE;
    MARQUE_LVL	: INTEGER;

  begin
```

**Bloc à remplacer**

```ada
    if  not CODI.CHECKS_ENABLED  or else  CODI.IN_GENERIC_BODY  then
```

**Bloc à insérer à la place**

```ada
    if  not CODI.CHECKS_ENABLED  then
```

### CODE_SUBTYPE_DECL

**Ancre**

```ada
	and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
        then
	MARQUE_SPEC := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) );
        end if;

        if  MARQUE_SPEC /= TREE_VOID  and then  MARQUE_SPEC.TY = TYPE_SPEC.TY
```

**Bloc à remplacer**

```ada
	and then  CODI.CHECKS_ENABLED  and then  not CODI.IN_GENERIC_BODY
```

**Bloc à insérer à la place**

```ada
	and then  CODI.CHECKS_ENABLED
```


## `expander-declarations.adb`

### CODE_PARAM_S

**Ancre**

```ada
  begin
    declare
      PARAM_SEQ		: SEQ_TYPE	:= LIST( PARAM_S );
      PARAM		: TREE;
    begin
      CODI.NO_SUBP_PARAMS := IS_EMPTY( PARAM_SEQ );
```

**Bloc à remplacer**

```ada
      if  CODI.NO_SUBP_PARAMS  and  not FOR_FUNCTION  and  not CODI.IN_GENERIC_BODY  then
```

**Bloc à insérer à la place**

```ada
      if  CODI.NO_SUBP_PARAMS  and  not FOR_FUNCTION  then
```

### CODE_PARAM_S

**Ancre**

```ada
      while  not IS_EMPTY( PARAM_SEQ )  loop
        POP( PARAM_SEQ, PARAM );
        CODE_PARAM( PARAM );
      end loop;

      if  CODI.OUTPUT_CODE  then
```

**Bloc à remplacer**

```ada
        if  CODI.IN_GENERIC_BODY  then
	PUT_LINE( tab & "PRM GFP_ofs" );
        end if;
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_OBJECT_DECL

**Ancre**

```ada
    SRC_NAME_SEQ	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, OBJECT_DECL ) );
    SRC_NAME	: TREE;

  begin
    while  not IS_EMPTY( SRC_NAME_SEQ )  loop
      POP( SRC_NAME_SEQ, SRC_NAME );
```

**Bloc à remplacer**

```ada
      if  not CODI.IN_GENERIC_BODY  or else  ( CODI.CUR_LEVEL /= CODI.GENERIC_BASE_LEVEL )  then
        CODE_VC_NAME( SRC_NAME, OBJECT_DECL );
      end if;
```

**Bloc à insérer à la place**

```ada
      CODE_VC_NAME( SRC_NAME, OBJECT_DECL );
```

### COMPILE_VC_NAME_FIXED

**Ancre**

```ada


		---------------------
      procedure	COMPILE_VC_NAME_FIXED	( VC_NAME :TREE )
      is		---------------------

```

**Bloc à remplacer**

```ada
        OPER_TYPE		: CHARACTER;
        INIT_EXP		: TREE		:= D( SM_INIT_EXP, VC_NAME );
        IS_GENERIC_FORMAL	: BOOLEAN		:= FALSE;
        VAR_NAME		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, VC_NAME ) );
      begin
        if  VC_ADDRESS /= TREE_VOID  then								-- Clause adressage presente
	PUT_LINE( "; COMPILE_VC_NAME_FIXED ADDRESS CLAUSE non geree" );
	raise  PROGRAM_ERROR;
        end if;

        if  not CODI.IN_GENERIC_BODY  then
	OPER_TYPE := OPER_SIZ_CHAR( TYPE_SPEC );

        elsif  EXPRESSIONS.IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, TYPE_SPEC ) ) then
	IS_GENERIC_FORMAL := TRUE;
	OPER_TYPE := 'Q';										-- Place maximale, on ne sait pas quelle taille actuelle sera prise

        else
	OPER_TYPE := OPER_SIZ_CHAR( TYPE_SPEC );
        end if;

<<NORMALE>>
       PUT( "VAR "  & VAR_NAME & "_disp, " & OPER_TYPE );
       if  CODI.DEBUG  then PUT( tab50  & "; variable fixed" ); end	if;
	NEW_LINE;
	DI( CD_LEVEL,     VC_NAME, INTEGER( CODI.CUR_LEVEL ) );

        if  INIT_EXP /= TREE_VOID  then
	if  IS_GENERIC_FORMAL  then
	  PUT_LINE( tab & "LVA " & IMAGE( CUR_LEVEL ) & ", " & VAR_NAME & "_disp" );
	end if;

	EXPRESSIONS.CODE_EXP( INIT_EXP );

	if  not IS_GENERIC_FORMAL  then
	  EXPRESSIONS.CODE_RANGE_CHECK( TYPE_SPEC );						-- E-D1 : gamme du sous-type de l'objet
	  CODI.STORE( VC_NAME );

	else											-- Acceder a variable de type instancie
	  PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
	  PUT_LINE( tab & "LA , -" & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, TYPE_SPEC ) ) )  & "__st_ofs" );
	  PUT_LINE( tab & "CALLI" );
	end if;
```

**Bloc à insérer à la place**

```ada
        OPER_TYPE		: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
        INIT_EXP		: TREE		:= D( SM_INIT_EXP, VC_NAME );
        VAR_NAME		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, VC_NAME ) );
      begin
        if  VC_ADDRESS /= TREE_VOID  then								-- Clause adressage presente
	PUT_LINE( "; COMPILE_VC_NAME_FIXED ADDRESS CLAUSE non geree" );
	raise  PROGRAM_ERROR;
        end if;

<<NORMALE>>
       PUT( "VAR "  & VAR_NAME & "_disp, " & OPER_TYPE );
       if  CODI.DEBUG  then PUT( tab50  & "; variable fixed" ); end	if;
	NEW_LINE;
	DI( CD_LEVEL,     VC_NAME, INTEGER( CODI.CUR_LEVEL ) );

        if  INIT_EXP /= TREE_VOID  then
	EXPRESSIONS.CODE_EXP( INIT_EXP );
	EXPRESSIONS.CODE_RANGE_CHECK( TYPE_SPEC );						-- E-D1 : gamme du sous-type de l'objet
	CODI.STORE( VC_NAME );
```

### ELABORER_SOUS_TYPE_ANONYME

**Ancre**

```ada
        SOURCE	: TREE;
        RNG	: TREE;
        NOM	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "__sta";
        LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        SIZE_CHAR	: CHARACTER;
      begin
```

**Bloc à remplacer**

```ada
        if  not CODI.CHECKS_ENABLED  or else  CODI.IN_GENERIC_BODY  then
```

**Bloc à insérer à la place**

```ada
        if  not CODI.CHECKS_ENABLED  then
```

### CODE_GENERIC_ACTUALS (supprime)

**Ancre**

```ada
    end if;

  end	CODE_NON_GENERIC_DECL;
	---------------------


```

**Bloc à remplacer**

```ada
			--------------------
  procedure		CODE_GENERIC_ACTUALS	( UNIT_KIND :TREE; ACTUALS_PREFIX :STRING := "";
						  ACTUALS_LEVEL :LEVEL_NUM := CODI.CUR_LEVEL )
  is			--------------------

    GNAME_SEQ	: SEQ_TYPE	:= LIST( D( AS_GENERAL_ASSOC_S, UNIT_KIND ) );
    FORMAL_SEQ	: SEQ_TYPE;
    ACTUAL	: TREE;
    FORMAL	: TREE;

		-----------
    function	GENERIC_DEF	return TREE
    is		-----------
      GEN_NAME	: TREE	:= D( AS_NAME, UNIT_KIND );
    begin
      while  GEN_NAME.TY = DN_SELECTED  loop
        GEN_NAME := D( AS_DESIGNATOR, GEN_NAME );
      end loop;
      return  D( SM_DEFN, GEN_NAME );

    end	GENERIC_DEF;
	-----------

		----------------
    function	ACTUAL_NAME_DEFN	( A :TREE )	return TREE
    is		----------------
      N	: TREE	:= A;
    begin
      while  N.TY = DN_SELECTED  loop
        N := D( AS_DESIGNATOR, N );
      end loop;

      return  D( SM_DEFN, N );

    end	ACTUAL_NAME_DEFN;
	----------------

  begin
    FORMAL_SEQ := LIST( D( SM_GENERIC_PARAM_S, GENERIC_DEF ) );

    while  not IS_EMPTY( GNAME_SEQ )  loop
      POP( GNAME_SEQ, ACTUAL );
      POP( FORMAL_SEQ, FORMAL );

      if  ACTUAL.TY = DN_ASSOC  then
        ACTUAL := D( AS_EXP, ACTUAL );
      end if;

      declare
        DEFN		: TREE;
        LVL_STR		:constant STRING	:= LEVEL_NUM'IMAGE( ACTUALS_LEVEL );

      begin
        if  FORMAL.TY = DN_IN  or else  FORMAL.TY = DN_IN_OUT  or else  FORMAL.TY = DN_OUT  then

				---------------------
				ACTUAL_GENERIC_OBJECT:
	declare
	  NAME_SEQ	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, FORMAL ) );
	  ACTUAL_TYPE	: TREE		:= D( SM_EXP_TYPE, ACTUAL );
	  FORMAL_NAME	: TREE;
		------------------------
	procedure CODE_ACTUAL_OBJECT_VALUE	( ACTUAL :TREE; FORMAL_TYPE :TREE )
	is	------------------------
	   ANON	:constant STRING	:= "STR_" & NEW_LABEL;
	begin
	  if  FORMAL_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( FORMAL_TYPE )  then
	      -- '&' caractère, entier, enum, variable scalaire, etc.
	    EXPRESSIONS.CODE_EXP( ACTUAL );

	  else
	      -- composite : il faut laisser @doublet sur pile
	    if ACTUAL.TY = DN_STRING_LITERAL then
	      EXPRESSIONS.CODE_STRING_LITERAL( ACTUAL, ANON );
	      PUT_LINE( tab & "LCA" & tab & ANON & ".data_ptr" );

	    elsif  ACTUAL.TY = DN_INDEXED  or else  ACTUAL.TY = DN_SELECTED
	    or else  ACTUAL.TY = DN_ALL   or else  ACTUAL.TY = DN_SLICE
	    then
			--| Vague 2 (n 112, dette AUDITS "contrat de
			--| CODE_ACTUAL_OBJECT_VALUE") : l'appelant enchaine DUP /
			--| La ,0 / La ,8 -- contrat @doublet strict.  Une reference
			--| de composant laisse @data nue (la tranche : @data, LEN),
			--| les deux La liraient des donnees comme des pointeurs.
			--| Refus bruyant ; remede le jour du temoin : doublet anonyme.
	      CODI.TROU( "actuel generique composite reference de composant (contrat @doublet)", ACTUAL );

	    else
	      EXPRESSIONS.CODE_EXP( ACTUAL );
	    end if;
	  end if;
	end	CODE_ACTUAL_OBJECT_VALUE;
		------------------------

	begin
	  while  ACTUAL_TYPE.TY = DN_PRIVATE  or else  ACTUAL_TYPE.TY = DN_L_PRIVATE  loop
	    ACTUAL_TYPE := D( SM_TYPE_SPEC, ACTUAL_TYPE );
	  end loop;

	  while  not IS_EMPTY( NAME_SEQ )  loop
	    POP( NAME_SEQ, FORMAL_NAME );

	    declare
	      FORMAL_STR	:constant STRING	:= ACTUALS_PREFIX & PRINT_NAME( D( LX_SYMREP, FORMAL_NAME ) );

	    begin
	      if  ACTUAL_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( ACTUAL_TYPE )  then
	        PUT_LINE( "VAR " & FORMAL_STR & "_disp, Q" );

	        CODE_ACTUAL_OBJECT_VALUE( ACTUAL, ACTUAL_TYPE );

	        PUT_LINE( tab & "S" & OPER_SIZ_CHAR( ACTUAL_TYPE ) & " " & LVL_STR & ", " & FORMAL_STR & "_disp" );

	      else
	        PUT_LINE( "VAR " & FORMAL_STR & "_disp, Q" );
	        PUT_LINE( "VAR " & FORMAL_STR & "__u, Q" );

	        CODE_ACTUAL_OBJECT_VALUE( ACTUAL, ACTUAL_TYPE );
	        PUT_LINE( tab & "DUP" );
	        PUT_LINE( tab & "LA  ,  0" );
	        PUT_LINE( tab & "SA " & LVL_STR & ", " & FORMAL_STR & "_disp" );
	        PUT_LINE( tab & "LA  ,  8" );
	        PUT_LINE( tab & "SA " & LVL_STR & ", " & FORMAL_STR & "__u" );
	      end if;
	    end;
	  end loop;
	end		ACTUAL_GENERIC_OBJECT;
			---------------------


        elsif  FORMAL.TY = DN_TYPE_DECL  or  FORMAL.TY = DN_SUBTYPE_DECL  then
	DEFN := D( SM_DEFN, ACTUAL );

				-------------------
				ACTUAL_GENERIC_TYPE:
	declare
	  DEFN_TYPE_SPEC	: TREE		:= D( SM_TYPE_SPEC, DEFN );
	  DEFN_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );
	  FORMAL_ID	: TREE		:= D( AS_SOURCE_NAME, FORMAL );
	  FORMAL_STR	:constant STRING	:= ACTUALS_PREFIX & PRINT_NAME( D( LX_SYMREP, FORMAL_ID ) );
	begin
	  CODI.SET_GENERIC_ACTUAL_TYPE( PRINT_NAME( D( LX_SYMREP, FORMAL_ID ) ), DEFN_TYPE_SPEC );		-- F-4a

	  if  DEFN_TYPE_SPEC.TY  in  CLASS_SCALAR  then
	        -- Micro-procedures LD et ST pour le type actuel (contournees par BRA)
	    declare
	      SIZ_CHAR	: CHARACTER	:= OPER_SIZ_CHAR( DEFN_TYPE_SPEC );
	    begin
		-- LD : pile = [adresse] → pile = [valeur]
	      PUT_LINE(	"BRA post_LD_" & FORMAL_STR );
	      PUT_LINE(	"LD_" & FORMAL_STR & ".elab:" );
	      PUT_LINE(	tab & OPER_LOAD_STR( DEFN_TYPE_SPEC ) & " -1, 0" );
	      PUT_LINE(	tab & "RTD 0" );
	      PUT_LINE(	"post_LD_" & FORMAL_STR & ":" );

		-- ST : pile = [@param_out, valeur] → pile = []
	      PUT_LINE(	"BRA post_ST_" & FORMAL_STR );
	      PUT_LINE(	"ST_" & FORMAL_STR & ".elab:" );
	      PUT_LINE(	tab & "S" & SIZ_CHAR & " -1, 0" );
	      PUT_LINE(	tab & "RTD 0" );
	      PUT_LINE(	"post_ST_" & FORMAL_STR & ":" );
		-- ADR : pile = [@param_out, valeur] → pile = []

	      PUT_LINE(	"BRA post_INADR_" & FORMAL_STR );
	      PUT_LINE(	"INADR_" & FORMAL_STR & ".elab:" );
	      PUT_LINE(	tab & "RTD 0" );								-- Rien a faire pour un scalaire
	      PUT_LINE(	"post_INADR_" & FORMAL_STR & ":" );

	      PUT_LINE(	"BRA post_OUTADR_" & FORMAL_STR );
	      PUT_LINE(	"OUTADR_" & FORMAL_STR & ".elab:" );
	      PUT_LINE(	tab & "LA" );								-- Pointer Data
	      PUT_LINE(	tab & "RTD 0" );								-- Rien a faire pour un scalaire
	      PUT_LINE(	"post_OUTADR_" & FORMAL_STR & ":" );
	    end;

	        -- VAR en ordre INVERSE des PRM du modele :
	        -- PRM: __u(8) __ld(16) __st(24)  → VAR: __st(-24) __ld(-16) __u(-8)

	    PUT_LINE( "VAR " & FORMAL_STR & "__outadr_ofs, Q" );
	    PUT_LINE( tab & "LCA OUTADR_" &	FORMAL_STR & ".elab" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & FORMAL_STR & "__outadr_ofs" );

	    PUT_LINE( "VAR " & FORMAL_STR & "__inadr_ofs, Q" );
	    PUT_LINE( tab & "LCA INADR_" & FORMAL_STR &	".elab" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & FORMAL_STR & "__inadr_ofs"	);

	    PUT_LINE( "VAR " & FORMAL_STR & "__st_ofs, Q" );
	    PUT_LINE( tab & "LCA ST_" & FORMAL_STR & ".elab" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & FORMAL_STR & "__st_ofs" );

	    PUT_LINE( "VAR " & FORMAL_STR & "__ld_ofs, Q" );
	    PUT_LINE( tab & "LCA LD_" & FORMAL_STR & ".elab" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & FORMAL_STR & "__ld_ofs" );

	  elsif  DEFN_TYPE_SPEC.TY  in  CLASS_UNCONSTRAINED						-- COMPOSITE ARRAY OU RECORD GENERIQUES
	     or  DEFN_TYPE_SPEC.TY  in  CLASS_CONSTRAINED  then
					-- A REVOIR

	    begin
		-- LD : pile = [adresse] → pile = [valeur]
	      PUT_LINE(	"BRA post_LD_" & FORMAL_STR );
	      PUT_LINE(	"LD_" & FORMAL_STR & ".elab:" );
	      PUT_LINE(	tab & "LI 0" );				-- A REVOIR
	      PUT_LINE(	tab & "RTD 0" );
	      PUT_LINE(	"post_LD_" & FORMAL_STR & ":" );

		-- ST : pile = [@param_out, valeur] → pile = []
	      PUT_LINE(	"BRA post_ST_" & FORMAL_STR );
	      PUT_LINE(	"ST_" & FORMAL_STR & ".elab:" );
	      PUT_LINE(	tab & "DROP" );				-- A REVOIR
	      PUT_LINE(	tab & "RTD 0" );
	      PUT_LINE(	"post_ST_" & FORMAL_STR & ":" );

	      PUT_LINE(	"BRA post_INADR_" & FORMAL_STR );
	      PUT_LINE(	"INADR_" & FORMAL_STR	& ".elab:" );
	      PUT_LINE(	tab & "LIA" );								-- Indirection
	      PUT_LINE(	tab & "RTD 0" );
	      PUT_LINE(	"post_INADR_" & FORMAL_STR & ":" );

	      PUT_LINE(	"BRA post_OUTADR_" & FORMAL_STR	);
	      PUT_LINE(	"OUTADR_" & FORMAL_STR & ".elab:" );
	      PUT_LINE(	tab & "LIA" );								-- Indirection
	      PUT_LINE(	tab & "RTD 0" );
	      PUT_LINE(	"post_OUTADR_" & FORMAL_STR & ":" );
	    end;

	    PUT_LINE( "VAR " & FORMAL_STR & "__outadr_ofs, Q" );
	    PUT_LINE( tab & "LCA OUTADR_" &	FORMAL_STR & ".elab" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & FORMAL_STR & "__outadr_ofs" );

	    PUT_LINE( "VAR " & FORMAL_STR & "__inadr_ofs, Q" );
	    PUT_LINE( tab & "LCA INADR_" & FORMAL_STR &	".elab" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & FORMAL_STR & "__inadr_ofs"	);

	    PUT_LINE( "VAR " & FORMAL_STR & "__st_ofs, Q" );
	    PUT_LINE( tab & "LCA ST_" & FORMAL_STR & ".elab" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & FORMAL_STR & "__st_ofs" );

	    PUT_LINE( "VAR " & FORMAL_STR & "__ld_ofs, Q" );
	    PUT_LINE( tab & "LCA LD_" & FORMAL_STR & ".elab" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & FORMAL_STR & "__ld_ofs" );

	  else
	    CODI.TROU( "ACTUAL_GENERIC_TYPE actuel generique de type : sorte non geree", DEFN_TYPE_SPEC );		--| vague 5 : __ld_ofs absent, appels indirects faux
	  end if;

	  PUT_LINE( "VAR " & FORMAL_STR & "__u_ofs, Q"	);
	  PUT( tab & "LA" & tab & INTEGER'IMAGE( DI( CD_LEVEL, D( SM_TYPE_SPEC, DEFN ) ) ) & ", " );
	  CODI.REGIONS_PATH( DEFN	);
	  PUT_LINE( '_' & DEFN_STR & ".use__info"	);
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & FORMAL_STR & "__u_ofs" );

	end	ACTUAL_GENERIC_TYPE;
		-------------------

        elsif  FORMAL.TY = DN_SUBPROG_ENTRY_DECL  then


				-----------------
				ACTUAL_SUBPROGRAM:
	declare
	  FORMAL_ID	: TREE		:= D( AS_SOURCE_NAME, FORMAL );
	  FORMAL_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, FORMAL_ID ) );
	  FORMAL_SPEC	: TREE		:= D( AS_HEADER, FORMAL );
	  BRIDGE_STR	:constant STRING	:= FORMAL_STR & "__bridge_" & NEW_LABEL;
	  ACTUAL_SUBP	: TREE		:= ACTUAL;
	  ACTUAL_DEFN	: TREE		:= ACTUAL_NAME_DEFN( ACTUAL );

	begin
	  if  ACTUAL_SUBP.TY = DN_ASSOC  then
	    ACTUAL_SUBP := D( AS_EXP, ACTUAL_SUBP );
	  end if;

	  if  ACTUAL_DEFN.TY = DN_ENTRY_ID  then
	    PUT_LINE( "VAR " & LETTERED_SUBNAME( FORMAL_STR )  & "__call_ofs, Q" );

	  elsif  ACTUAL_DEFN.TY = DN_BLTN_OPERATOR_ID  then
	    PUT_LINE( "VAR " & LETTERED_SUBNAME( FORMAL_STR )  & "__call_ofs, Q" );

	  elsif  ACTUAL_DEFN.TY = DN_ENUMERATION_ID  or  ACTUAL_DEFN.TY = DN_CHARACTER_ID  then
	    PUT_LINE( "VAR " & FORMAL_STR & "_disp, Q" );
	    PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, ACTUAL_DEFN ) ) );
	    PUT_LINE( tab & "SB " & LVL_STR & ", " & FORMAL_STR & "_disp" );

	  else

	    declare
	      ACTUAL_STR	:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, ACTUAL_DEFN ) ) )
					   & "_L" & IMAGE( DI( CD_LABEL, ACTUAL_DEFN ) );
	      SUBNAME_STR	:constant string	:= LETTERED_SUBNAME( FORMAL_STR );
	    begin
	      PUT_LINE( "VAR " & SUBNAME_STR & "__call_ofs, Q" );
	      PUT( tab & "LSPA" & tab );
	      CODI.REGIONS_PATH( ACTUAL_DEFN );
	      PUT_LINE( " ," & ACTUAL_STR );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SUBNAME_STR & "__call_ofs" );

	    end;
	  end if;
	end	ACTUAL_SUBPROGRAM;
		-----------------

        else
	CODI.TROU( "actuel generique : sorte de formel non couverte", FORMAL );				--| vague 4, HORS LISTE : dispatch muet
        end if;
      end;
    end loop;

    PUT( "VAR GFP_disp, Q" );
    if  CODI.DEBUG  then
      PUT( tab50 & "; Lieu du Generic Frame Pointer " );
    end if;
    NEW_LINE;

  end	CODE_GENERIC_ACTUALS;
	--------------------


```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_INSTANCE_INTRINSEQUE (nouveau) et CODE_SUBPROG_ENTRY_DECL (reecrit)

**Ancre**

```ada
    STRUCTURES.CODE_SUBPROGRAM_BODY( D( XD_BODY, SOURCE_NAME ) );

  end	CODE_INSTANCE_COPIEE;
	--------------------


```

**Bloc à remplacer**

```ada
			--=======================--
  procedure		  CODE_SUBPROG_ENTRY_DECL	( SUBPROG_ENTRY_DECL :TREE )
  is			---------------------------

    SOURCE_NAME			: TREE	:= D( AS_SOURCE_NAME, SUBPROG_ENTRY_DECL );

    SAVE_NO_SUB_PARAM		: BOOLEAN := CODI.NO_SUBP_PARAMS;
    SAVE_IN_GENERIC_INSTANTIATION	: BOOLEAN := CODI.IN_GENERIC_INSTANTIATION;
    SAVE_INSTANTIATION_MODEL_NAME	: TREE	:= CODI.INSTANTIATION_MODEL_NAME;
    SAVE_OUTPUT_CODE		: BOOLEAN := CODI.OUTPUT_CODE;
    IS_AN_INSTANTIATION		: BOOLEAN := D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ).TY = DN_INSTANTIATION;

  begin
    if  CODI.DEBUG  then PUT( tab50 & "; sub program entry decl (in instantiation "
	& BOOLEAN'IMAGE( CODI.IN_GENERIC_INSTANTIATION ) & " )" ); end if;
    NEW_LINE;

    if  not (SOURCE_NAME.TY in CLASS_SUBPROG_NAME)  then
      PUT_LINE( "ANOMALIE : EXPANDER.DECLARATIONS.CODE_SUBPROG_ENTRY_DECL ; SOURCE_NAME.TY pas dans CLASS_SUBPROG_NAME" );
      raise PROGRAM_ERROR;
    else
      if  CODI.IN_SPEC_UNIT
      then DB( CD_COMPILED, SOURCE_NAME, TRUE );
      else
        if  not IN_GENERIC_INSTANTIATION  and then  DB( CD_COMPILED, SOURCE_NAME )  then
	return;
        end if;
      end if;
    end if;

    if  IS_AN_INSTANTIATION
      and then  D( XD_BODY, SOURCE_NAME ).TY = DN_SUBPROGRAM_BODY						--| corps copie par le frontal (lot 63)
      and then  not CODI.IN_GENERIC_BODY									--| hors corps generique partage
    then
      CODE_INSTANCE_COPIEE( SUBPROG_ENTRY_DECL );
      return;
    end if;

    if  IS_AN_INSTANTIATION  then	         -- ce decl EST une instanciation (a8)
      CODI.IN_GENERIC_INSTANTIATION := TRUE;
      CODI.CLEAR_GENERIC_ACTUAL_TYPES;									-- F-4a : table de l'instanciation courante

      CODI.INSTANTIATION_MODEL_NAME := D( AS_NAME, D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ) );
      while  CODI.INSTANTIATION_MODEL_NAME.TY = DN_SELECTED  loop	-- cas TEXT_IO.xxx
        CODI.INSTANTIATION_MODEL_NAME := D( AS_DESIGNATOR, CODI.INSTANTIATION_MODEL_NAME );
      end loop;
    end if;
    -- sinon : sous-programme d'une instance de package →
    -- INSTANTIATION_MODEL_NAME reste celui posé par CODE_PACKAGE_DECL (le modèle du package)

    INC_LEVEL;
    declare
      HEADER	: TREE;
      LBL		: LABEL_TYPE	:= NEW_LABEL;
    begin

      if  CODI.IN_SPEC_UNIT  or else  not DB( CD_COMPILED, SOURCE_NAME )
      then  DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );
      end if;

      DI( CD_LEVEL, SOURCE_NAME, INTEGER( CODI.CUR_LEVEL ) );
      DB( CD_COMPILED, SOURCE_NAME, TRUE );

      if  not CODI.IN_GENERIC_INSTANTIATION  then CODI.OUTPUT_CODE := FALSE; end if;				-- ne pas coder les parametres (le body fera ca)

      if  CODI.IN_GENERIC_INSTANTIATION  then
        HEADER := D( SM_SPEC, SOURCE_NAME );
				-------------------------------
				INSTANTIATION_SUBPROG_GENERIQUE:
        declare
	SOURCE_NAME	: TREE		:= D( AS_SOURCE_NAME, SUBPROG_ENTRY_DECL );
	SUB_NAME		:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, SOURCE_NAME ) ) );
	LBL		: LABEL_TYPE	:= LABEL_TYPE( DI( CD_LABEL, SOURCE_NAME ) );
	LABELED_SUB_STR	:constant STRING	:= SUB_NAME & '_' & LABEL_STR( LBL );

        begin
	PUT_LINE( "if defined " & LABELED_SUB_STR & '_' );

	if  IS_AN_INSTANTIATION  then
	  CODE_GENERIC_ACTUALS( D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ), LABELED_SUB_STR, CODI.CUR_LEVEL-1 );
	end if;

	PUT( "PRO" & tab & LABELED_SUB_STR );
	if  CODI.DEBUG  then PUT( tab50 & ";---------- PRO " & SUB_NAME ); end if;
	NEW_LINE;
	if  CODI.GENERATE_BINARY_MAP  then
	  PUT_LINE( " hexa_show '" & SUB_NAME & '_' & LABEL_STR( LBL ) & " ', $" );
	end if;

	CODE_HEADER( HEADER );

	PUT_LINE( "ELB" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );
	PUT_LINE( "begin:" );

	declare
	  MODEL_DEFN		: TREE		:= D( SM_DEFN, CODI.INSTANTIATION_MODEL_NAME );
	  MODEL_SPEC		: TREE		:= D( SM_SPEC, MODEL_DEFN );
	  IS_UNCHECKED_CONVERSION	: constant BOOLEAN
					:= MODEL_DEFN.TY = DN_GENERIC_ID
			   and then  PRINT_NAME( D( LX_SYMREP, MODEL_DEFN ) ) = "UNCHECKED_CONVERSION";
	begin

	  if  not IS_UNCHECKED_CONVERSION  then								-- protocole d'appel du modele : slot resultat + GFP + arguments
	    if  SOURCE_NAME.TY = DN_FUNCTION_ID  or  SOURCE_NAME.TY = DN_OPERATOR_ID  then
	      declare
	        WRAP_RESULT_TYPE	: TREE		:= D( SM_TYPE_SPEC, D( SM_DEFN, D( AS_NAME, HEADER ) ) );
	      begin
	        if  WRAP_RESULT_TYPE.TY = DN_ARRAY  then							--| C7 (oracle INSTF1) : resultat NON CONTRAINT --
	          PUT( tab & "LA " & tab & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );		--| RELAYER le slot recu au modele : son CODE_RETURN
	          if  CODI.DEBUG  then PUT( tab50 & "; lieu result = relais du slot recu (doublet)" ); end if;	--| ecrit data_ptr+descripteur CHEZ l'appelant
	          NEW_LINE;
	        else
	          PUT( tab & "LI" & tab & '0' );							-- lieu result
	          if  CODI.DEBUG  then PUT( tab50 & "; lieu result" ); end if;
	          NEW_LINE;
	        end if;
	      end;
	    end if;

	    PUT_LINE(	tab & "LVA" & tab & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL - 1 ) & ", GFP_disp" );
	  end if;

	declare
	  PRM_SECTIONS_S	: SEQ_TYPE	:= LIST( D( AS_PARAM_S, D( SM_SPEC, SOURCE_NAME ) ) );

			----------------------------
	  procedure	INVERSE_RECURSE_PRM_SECTIONS  ( REMAIN_SECTIONS :in out SEQ_TYPE )
	  is		----------------------------

	    PRM_SECTION		: TREE;
	  begin
	    if  IS_EMPTY( REMAIN_SECTIONS )  then return; end if;
	    POP( REMAIN_SECTIONS, PRM_SECTION );
	    INVERSE_RECURSE_PRM_SECTIONS( REMAIN_SECTIONS );

	    declare
	      NAME_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, PRM_SECTION ) );

			---------------------
	      procedure	INVERSE_RECURSE_NAMES	( NAMES :in out SEQ_TYPE )
	      is		---------------------
	        NAME	: TREE;

	      begin
	        if  IS_EMPTY( NAMES )  then return; end if;
	        POP( NAMES, NAME );
	        INVERSE_RECURSE_NAMES( NAMES );

	        if  (NAME.TY = DN_IN_ID) and (D( SM_OBJ_TYPE, NAME ).TY in CLASS_SCALAR)  then
		-- in scalaire : passer par copie (valeur)
		PUT_LINE( tab & 'L' & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, NAME ) ) & tab & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL )
			& ", -" & PRINT_NAME( D( LX_SYMREP, NAME ) ) & "_ofs" );

	        else
		-- in composite (record, array) ou out / in_out : propager l'adresse
		PUT_LINE( tab & "LA " & tab & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL )
			& ", -" & PRINT_NAME( D( LX_SYMREP, NAME ) ) & "_ofs" );
	        end if;
	      end INVERSE_RECURSE_NAMES;
		---------------------

	    begin
	      INVERSE_RECURSE_NAMES( NAME_S );
	    end;

	  end	INVERSE_RECURSE_PRM_SECTIONS;
		----------------------------

	begin
	  if  not IS_UNCHECKED_CONVERSION  then
	    INVERSE_RECURSE_PRM_SECTIONS( PRM_SECTIONS_S );
	  end if;
	end;

	  if  MODEL_DEFN.TY = DN_GENERIC_ID
	      and then  PRINT_NAME( D( LX_SYMREP, MODEL_DEFN ) ) = "UNCHECKED_CONVERSION"
	  then

	    declare
			----------------------------------
	      procedure	CODE_UNCHECKED_CONVERSION_INSTANCE	( SUBPROG_ENTRY_DECL :TREE; SOURCE_NAME :TREE )
	      is
	  UNIT_KIND : TREE := D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL );

	  ACTUALS	  : SEQ_TYPE := LIST( D( AS_GENERAL_ASSOC_S, UNIT_KIND ) );
	  SRC_ACT	  : TREE;
	  DST_ACT	  : TREE;

	  SRC_DEFN  : TREE;
	  DST_DEFN  : TREE;

	  SRC_TYPE  : TREE;
	  DST_TYPE  : TREE;

	  function ACTUAL_EXP ( A : TREE ) return TREE is
	  begin
	    if A.TY = DN_ASSOC then
	      return D( AS_EXP, A );
	    else
	      return A;
	    end if;
	  end ACTUAL_EXP;

			--------------------
	  procedure	EMIT_TYPE_SIZE_BYTES	( T : TREE )
	  is		--------------------
	    TT : TREE := CODI.FULL_TYPE_VIEW( T );
	  begin
	    if TT.TY = DN_RECORD then
	      declare
	        TN : TREE := D( XD_SOURCE_NAME, TT );
	        TS : constant STRING := '_' & PRINT_NAME( D( LX_SYMREP, TN ) );
	      begin
	        PUT( tab & "LI" & tab );
	        REGIONS_PATH( TN );
	        PUT_LINE( TS & ".size" );
	      end;

	    elsif TT.TY = DN_CONSTRAINED_ARRAY or else TT.TY = DN_ARRAY then
	      declare
	        TN : TREE := D( XD_SOURCE_NAME, TT );
	        TS : constant STRING := '_' & PRINT_NAME( D( LX_SYMREP, TN ) );
	      begin
	        PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, TT ) ) & ", " );
	        REGIONS_PATH( TN );
	        PUT_LINE( TS & ".SIZ__" );

	        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	        PUT_LINE( tab & "DIV" );
	      end;

	    elsif TT.TY in CLASS_SCALAR or else CODI.EST_ACCES( TT ) then
	      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.TYPE_SIZE( TT ) ) );

	    else
	      PUT_LINE( "; UNCHECKED_CONVERSION : taille cible non geree "
		    & NODE_NAME'IMAGE( TT.TY ) );
	      raise PROGRAM_ERROR;
	    end if;

	  end	EMIT_TYPE_SIZE_BYTES;
		--------------------


	function IS_COMPOSITE ( T : TREE ) return BOOLEAN is
	  TT : TREE := CODI.FULL_TYPE_VIEW( T );
	begin
	  return TT.TY = DN_RECORD
	      or else TT.TY = DN_CONSTRAINED_RECORD
	      or else TT.TY = DN_ARRAY
	      or else TT.TY = DN_CONSTRAINED_ARRAY;
	end IS_COMPOSITE;

	begin
	  POP( ACTUALS, SRC_ACT );
	  POP( ACTUALS, DST_ACT );

	  SRC_ACT := ACTUAL_EXP( SRC_ACT );
	  DST_ACT := ACTUAL_EXP( DST_ACT );

	  SRC_DEFN := D( SM_DEFN, SRC_ACT );
	  DST_DEFN := D( SM_DEFN, DST_ACT );

	  SRC_TYPE := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, SRC_DEFN ) );
	  DST_TYPE := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, DST_DEFN ) );

  -- Version minimale robuste pour composite -> composite.
	  if  (SRC_TYPE.TY = DN_ARRAY or else SRC_TYPE.TY = DN_CONSTRAINED_ARRAY
	       or else SRC_TYPE.TY = DN_RECORD)
	  and (DST_TYPE.TY = DN_ARRAY or else DST_TYPE.TY = DN_CONSTRAINED_ARRAY
	       or else DST_TYPE.TY = DN_RECORD)
	  then
	    -- @DST = result__ofs.data_ptr
	    PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );
	    PUT_LINE( tab & "LA" );

    -- LEN = taille du type cible en octets
	    EMIT_TYPE_SIZE_BYTES( DST_TYPE );

    -- @SRC = S.data_ptr
	    PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -S_ofs" );
	    PUT_LINE( tab & "LA" );

	    PUT_LINE( tab & "BLKMOV" );

	elsif  IS_COMPOSITE( SRC_TYPE )
	and then (DST_TYPE.TY in CLASS_SCALAR or else CODI.EST_ACCES( DST_TYPE ))
	then
  -- Source composite passée par adresse de doublet.
  -- result__ofs est un résultat scalaire.
	  PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -S_ofs" );
	  PUT_LINE( tab & "LA" );
  -- Lire les octets bruts avec la taille du type cible.
	  PUT_LINE( tab & OPER_LOAD_STR( DST_TYPE ) );
  -- Stocker dans le slot résultat.
	  PUT_LINE( tab & "S" & OPER_SIZ_CHAR( DST_TYPE ) & tab & IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );

	  else
	    PUT_LINE( "; UNCHECKED_CONVERSION : cas non encore gere "
		  & NODE_NAME'IMAGE( SRC_TYPE.TY ) & " -> " & NODE_NAME'IMAGE( DST_TYPE.TY ) );
	    raise PROGRAM_ERROR;
	  end if;
	      end CODE_UNCHECKED_CONVERSION_INSTANCE;
		----------------------------------

	    begin
	      CODE_UNCHECKED_CONVERSION_INSTANCE( SUBPROG_ENTRY_DECL => SUBPROG_ENTRY_DECL,
					SOURCE_NAME        => SOURCE_NAME
				);
	    end;

	  elsif  MODEL_DEFN.TY = DN_GENERIC_ID  and then  MODEL_SPEC.TY in CLASS_SUBP_ENTRY_HEADER  then
				-----------------------
				DIRECT_SUBPROG_INSTANCE:						-- procedure NP is new P (...);
	    declare
	      MODEL_BDY	: TREE		:= D( XD_BODY, MODEL_DEFN );
	      MODEL_NAME	:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, MODEL_DEFN ) ) );
	      MODEL_LBL	: LABEL_TYPE	:= LABEL_TYPE( DI( CD_LABEL, D( AS_SOURCE_NAME, MODEL_BDY ) ) );

	    begin
	      PUT( tab & "CALL" & tab );
	      REGIONS_PATH( MODEL_DEFN );
	      PUT_LINE( " ," & MODEL_NAME & '_' & LABEL_STR( MODEL_LBL ) );

	    end	DIRECT_SUBPROG_INSTANCE;
		-----------------------
	  else
	    PUT( tab & "CALL" & tab );
	    REGIONS_PATH( D( SM_DEFN, CODI.INSTANTIATION_MODEL_NAME ) );
	    PUT( PRINT_NAME( D( LX_SYMREP, CODI.INSTANTIATION_MODEL_NAME ) ) & ". ," );
			----------------------------------------
			SUBPROG_IN_GENERIC_PACKAGE_INSTANTIATION:
	    declare
	      MODEL_DECL	: TREE;

	    begin
	      while  not( IS_EMPTY( CODI.GENERIC_MODEL_DECL_SEQ ) )  loop
	        POP( CODI.GENERIC_MODEL_DECL_SEQ, MODEL_DECL );
	        if  MODEL_DECL.TY = DN_SUBPROG_ENTRY_DECL  then
		declare
		  NAME	: TREE	:= D( AS_SOURCE_NAME, MODEL_DECL );
		  LBL	: INTEGER := DI( CD_LABEL, NAME );
		begin
		  PUT_LINE( PRINT_NAME( D( LX_SYMREP, NAME ) ) & "_L" & IMAGE( LBL ) );
		  exit;
		end;
	        end if;
	      end loop;
	    end	SUBPROG_IN_GENERIC_PACKAGE_INSTANTIATION;
		----------------------------------------
	  end if;
	end;

	if  SOURCE_NAME.TY = DN_FUNCTION_ID  or  SOURCE_NAME.TY = DN_OPERATOR_ID  then

	  if  D( SM_UNIT_DESC, SOURCE_NAME ).TY /= DN_INSTANTIATION  then
	    declare
	      USED_OBJECT_ID	: TREE		:= D( AS_NAME, HEADER );
	      RESULT_TYPE_ID	: TREE		:= D( SM_DEFN, USED_OBJECT_ID );
	      RESULT_TYPE_SPEC	: TREE		:= D( SM_TYPE_SPEC, RESULT_TYPE_ID );
	      RESULT_SIZE_CHAR	: CHARACTER;
	    begin
	      if  RESULT_TYPE_SPEC.TY = DN_ARRAY  then
			--| INTENTIONNEL (C7, oracle INSTF1, 01/08) : resultat NON CONTRAINT.
			--| Le prologue du wrapper RELAIE le slot recu ( La lvl,-result__ofs
			--| au lieu de LI 0 ) ; le CODE_RETURN du modele ecrit data_ptr et
			--| descripteur A TRAVERS ce slot, directement chez l'appelant, et
			--| RTD prm_siz-8 le lui laisse. Rien a rapatrier ici -- symetrique
			--| du rameau DN_INSTANTIATION ci-dessous (reclassement n 4).
	        null;

	      elsif  RESULT_TYPE_SPEC.TY  in  CLASS_UNCONSTRAINED  then
	        CODI.TROU( "INSTANTIATION_SUBPROG_GENERIQUE : resultat non contraint NON tableau", RESULT_TYPE_SPEC );	--| discrimine C7 : record/access jamais observes (doctrine n 122)

	      else
	        RESULT_SIZE_CHAR := OPER_SIZ_CHAR( RESULT_TYPE_SPEC );
	        if	RESULT_SIZE_CHAR /= 'v'  then
		PUT( tab & 'S' & RESULT_SIZE_CHAR
		& tab & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs"  );
		if  CODI.DEBUG  then PUT( tab50	& "; retour resultat" ); end if;
		NEW_LINE;

	        else
		CODI.TROU( "INSTANTIATION_SUBPROG_GENERIQUE : resultat par ref a faire", RESULT_TYPE_SPEC );	--| vague 5
	        end if;
	      end if;
	    end;
	  else
			--| INTENTIONNEL (reclassement n 4, recensement idl.adb 28/07,
			--| FINC TO_CHN_L187 a l'appui) : fonction d'INSTANCIATION.
			--| Son corps est SYNTHETISE par l'expander (unchecked_conversion:
			--| BLKMOV a travers le slot resultat -- La lvl,-result__ofs ; La ;
			--| BLKMOV) ou PARTAGE (modele generique) : le resultat est
			--| materialise PAR le corps via le protocole du slot, et
			--| RTD prm_siz-8 le laisse a l'appelant.  L'epilogue-magasin ne
			--| concerne que les corps compiles depuis l'Ada (CODE_RETURN).
			--| Rien a rapatrier ici -- l'ex-"A VOIR" est elucide.
			--| AMENDEMENT C7 (01/08, oracle INSTF1) : la moitie PARTAGE de ce
			--| fossile ne tenait que si le prologue RELAIE le slot -- le LI 0
			--| d'origine donnait un slot nul au modele (segfault a son
			--| CODE_RETURN). Relais pose au prologue pour DN_ARRAY.
			--| AMENDEMENT (lot 15, temoin GEN1) : pour un resultat SCALAIRE
			--| ou d'ACCES d'un modele PARTAGE, le prologue pose LI 0 : le
			--| modele ecrit dans CE slot, laisse au sommet par son RTD
			--| prm_siz-8 -- il faut le rapatrier dans le result__ofs du
			--| wrapper, sinon la fonction instanciee rend 0.  Modele SANS
			--| parametre declare : son RTD est nu (NO_SUBP_PARAMS) et laisse
			--| aussi GFP au sommet -- DROP d'abord.  On ne touche pas a cet
			--| epilogue : CODE_RETURN d'un resultat TABLEAU ecrit a -8, soit
			--| dans le slot GFP, et compte sur ce RTD nu (ENUMERATION_IO).
	    declare
	      MODELE		: TREE		:= D( SM_DEFN, CODI.INSTANTIATION_MODEL_NAME );
	      RES_TYPE		: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, D( AS_NAME, HEADER ) ) ) );
	    begin
	      if  not ( MODELE.TY = DN_GENERIC_ID
		    and then  PRINT_NAME( D( LX_SYMREP, MODELE ) ) = "UNCHECKED_CONVERSION" )
	        and then  ( RES_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( RES_TYPE ) )
	      then
	        if  IS_EMPTY( LIST( D( AS_PARAM_S, D( SM_SPEC, SOURCE_NAME ) ) ) )  then		--| modele SANS parametre declare : son
		PUT_LINE( tab & "DROP" );							--| RTD nu laisse GFP au-dessus du resultat
	        end if;
	        PUT( tab & 'S' & OPER_SIZ_CHAR( RES_TYPE ) & tab & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );
	        if  CODI.DEBUG  then PUT( tab50 & "; retour resultat du modele partage" ); end if;
	        NEW_LINE;
	      end if;
	    end;
	  end if;
	end if;

	PUT_LINE( tab & CODI.EXIT_UNLINK_MNEMONIC( HEADER ) & tab & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );		--| chantier co-pile (n 163) : meme regle que ret_lbl

	if  CODI.NO_SUBP_PARAMS  then
	  PUT_LINE( tab & "RTD" );
	else
	  if  SOURCE_NAME.TY = DN_FUNCTION_ID  or  SOURCE_NAME.TY = DN_OPERATOR_ID  then			--| symetrie avec l'epilogue des corps reels (un operateur est une fonction)
	    PUT_LINE( tab & "RTD" & tab & "prm_siz-8" );
	  else
	    PUT_LINE( tab & "RTD" & tab & "prm_siz" );
	  end if;
	end if;
	PUT( "endPRO" );
	if  CODI.DEBUG  then PUT( tab50 & ";---------- end PRO " & SUB_NAME); end if;
	NEW_LINE;
	PUT_LINE( "end if" );

        end		INSTANTIATION_SUBPROG_GENERIQUE;
			-------------------------------

      else
        HEADER := D( AS_HEADER, SUBPROG_ENTRY_DECL );

				---------------------
				SOUS_PROGRAMME_NORMAL:
        begin
        if  CODI.IN_GENERIC_INSTANTIATION  then
	if  CODI.DEBUG  then PUT( tab50 & "; subprog in generic");  end if;
	NEW_LINE;

        else
	declare
	  SAVE_NO_SUB_PARAM : BOOLEAN		:= CODI.NO_SUBP_PARAMS;
	begin
	  CODI.OUTPUT_CODE := FALSE;						-- ne pas coder les parametres (le body fera ca)
	  CODE_HEADER( HEADER );
	  CODI.OUTPUT_CODE := TRUE;
	  CODI.NO_SUBP_PARAMS := SAVE_NO_SUB_PARAM;
	end;
        end if;
        end		SOUS_PROGRAMME_NORMAL;
			---------------------
      end if;

    end;
    DEC_LEVEL;

    CODI.NO_SUBP_PARAMS := SAVE_NO_SUB_PARAM;
    CODI.IN_GENERIC_INSTANTIATION := SAVE_IN_GENERIC_INSTANTIATION;
    CODI.INSTANTIATION_MODEL_NAME := SAVE_INSTANTIATION_MODEL_NAME;
```

**Bloc à insérer à la place**

```ada
			-----------------------
  procedure		CODE_INSTANCE_INTRINSEQUE	( SUBPROG_ENTRY_DECL :TREE )
  is			-----------------------
		--| Lot 70 (temps 2c) : plus de modele partage, toute instance d'un generique est une copie
		--| de son corps (CODE_INSTANCE_COPIEE), sauf UNCHECKED_CONVERSION et UNCHECKED_DEALLOCATION
		--| (LRM 13.10), dont le corps est fabrique ici : un sous-programme ordinaire, de la
		--| specification de l'instance (SM_SPEC : formels remplaces par les actuels).
		--| UNCHECKED_CONVERSION : copie des octets de S dans le resultat (taille de la cible).
		--| UNCHECKED_DEALLOCATION : X := null (LRM 13.10.1 ; la place n'est pas rendue).
    SOURCE_NAME		: TREE		:= D( AS_SOURCE_NAME, SUBPROG_ENTRY_DECL );
    UNIT_KIND		: TREE		:= D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL );
    MODELE		: TREE		:= D( AS_NAME, UNIT_KIND );
    HEADER		: TREE		:= D( SM_SPEC, SOURCE_NAME );
  begin
    while  MODELE.TY = DN_SELECTED  loop
      MODELE := D( AS_DESIGNATOR, MODELE );
    end loop;
    MODELE := D( SM_DEFN, MODELE );
    if  MODELE.TY /= DN_GENERIC_ID
      or else  ( PRINT_NAME( D( LX_SYMREP, MODELE ) ) /= "UNCHECKED_CONVERSION"
	       and  PRINT_NAME( D( LX_SYMREP, MODELE ) ) /= "UNCHECKED_DEALLOCATION" )
    then
      CODI.TROU( "CODE_SUBPROG_ENTRY_DECL : instance sans corps copie", UNIT_KIND );			--| refusee par le frontal (LRM 10.3)
      return;
    end if;

    INC_LEVEL;
    declare
      LBL		: LABEL_TYPE	:= NEW_LABEL;
    begin
      if  CODI.IN_SPEC_UNIT  or else  not DB( CD_COMPILED, SOURCE_NAME )
      then  DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );
      end if;
      DI( CD_LEVEL, SOURCE_NAME, INTEGER( CODI.CUR_LEVEL ) );
      DB( CD_COMPILED, SOURCE_NAME, TRUE );
    end;

    declare
      SUB_NAME		:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, SOURCE_NAME ) ) );
      LBL		: LABEL_TYPE	:= LABEL_TYPE( DI( CD_LABEL, SOURCE_NAME ) );
      LABELED_SUB_STR	:constant STRING	:= SUB_NAME & '_' & LABEL_STR( LBL );

			----------------------------------
      procedure	CODE_UNCHECKED_CONVERSION_INSTANCE
      is		----------------------------------
        ACTUALS	: SEQ_TYPE	:= LIST( D( AS_GENERAL_ASSOC_S, UNIT_KIND ) );
        SRC_ACT	: TREE;
        DST_ACT	: TREE;
        SRC_TYPE	: TREE;
        DST_TYPE	: TREE;

        function	ACTUAL_EXP	( A :TREE )	return TREE
        is
        begin
	if  A.TY = DN_ASSOC  then
	  return D( AS_EXP, A );
	else
	  return A;
	end if;
        end	ACTUAL_EXP;

			--------------------
        procedure	EMIT_TYPE_SIZE_BYTES	( T :TREE )
        is		--------------------
	TT	: TREE	:= CODI.FULL_TYPE_VIEW( T );
        begin
	if  TT.TY = DN_RECORD  then
	  declare
	    TN	: TREE		:= D( XD_SOURCE_NAME, TT );
	    TS	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TN ) );
	  begin
	    PUT( tab & "LI" & tab );
	    REGIONS_PATH( TN );
	    PUT_LINE( TS & ".size" );
	  end;

	elsif  TT.TY = DN_CONSTRAINED_ARRAY  or else  TT.TY = DN_ARRAY  then
	  declare
	    TN	: TREE		:= D( XD_SOURCE_NAME, TT );
	    TS	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TN ) );
	  begin
	    PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, TT ) ) & ", " );
	    REGIONS_PATH( TN );
	    PUT_LINE( TS & ".SIZ__" );
	    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	    PUT_LINE( tab & "DIV" );
	  end;

	elsif  TT.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( TT )  then
	  PUT_LINE( tab & "LI" & tab & IMAGE( CODI.TYPE_SIZE( TT ) ) );

	else
	  PUT_LINE( "; UNCHECKED_CONVERSION : taille cible non geree " & NODE_NAME'IMAGE( TT.TY ) );
	  raise PROGRAM_ERROR;
	end if;

        end	EMIT_TYPE_SIZE_BYTES;
		--------------------

        function	IS_COMPOSITE	( T :TREE )	return BOOLEAN
        is
	TT	: TREE	:= CODI.FULL_TYPE_VIEW( T );
        begin
	return  TT.TY = DN_RECORD  or else  TT.TY = DN_CONSTRAINED_RECORD
	  or else  TT.TY = DN_ARRAY  or else  TT.TY = DN_CONSTRAINED_ARRAY;
        end	IS_COMPOSITE;

			-------------
        function	CODES_PROPRES	( T :TREE )	return BOOLEAN
        is		-------------
		--| Lot 70 : enumeration a clause de representation (un code differe de la position)
	LITS	: SEQ_TYPE;
	LIT	: TREE;
        begin
	if  T.TY /= DN_ENUMERATION  then
	  return FALSE;
	end if;
	LITS := LIST( D( SM_LITERAL_S, D( SM_BASE_TYPE, T ) ) );
	while  not IS_EMPTY( LITS )  loop
	  POP( LITS, LIT );
	  if  DI( SM_REP, LIT ) /= DI( SM_POS, LIT )  then
	    return TRUE;
	  end if;
	end loop;
	return FALSE;
        end	CODES_PROPRES;
	-------------

			--------
        procedure	TRADUIRE	( T :TREE; CELLULE :STRING; VERS_CODE :BOOLEAN )
        is		--------
		--| Lot 70 (limite connue du lot 60, note conception_representation_enumeration.md) :
		--| un enumere porte sa POSITION a l'execution ; la conversion non controlee est la
		--| frontiere ou le CODE de la clause (LRM 13.3) devient observable.  La cellule
		--| (parametre S, ou resultat) passe de la position au code, ou du code a la position.
	LITS	: SEQ_TYPE	:= LIST( D( SM_LITERAL_S, D( SM_BASE_TYPE, T ) ) );
	LIT	: TREE;
	FIN	:constant STRING	:= LABEL_STR( NEW_LABEL );
	DE, VERS	: INTEGER;
        begin
	PUT_LINE( tab & 'L' & OPER_SIZ_CHAR( T ) & tab & IMAGE( CODI.CUR_LEVEL ) & ", -" & CELLULE );
	while  not IS_EMPTY( LITS )  loop
	  POP( LITS, LIT );
	  if  VERS_CODE  then
	    DE := DI( SM_POS, LIT );  VERS := DI( SM_REP, LIT );
	  else
	    DE := DI( SM_REP, LIT );  VERS := DI( SM_POS, LIT );
	  end if;
	  if  DE /= VERS  then
	    declare
	      SUIVANT	:constant STRING	:= LABEL_STR( NEW_LABEL );
	    begin
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( DE ) );
	      PUT_LINE( tab & "CEQ" );
	      PUT_LINE( tab & "BF" & tab & SUIVANT );
	      PUT_LINE( tab & "DROP" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( VERS ) );
	      PUT_LINE( tab & "BRA" & tab & FIN );
	      PUT_LINE( SUIVANT & ':' );
	    end;
	  end if;
	end loop;
	PUT_LINE( FIN & ':' );
	if  VERS_CODE  then
	  PUT_LINE( tab & "SQ" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -" & CELLULE );		-- code : la cellule entiere (8 octets)
	else
	  PUT_LINE( tab & 'S' & OPER_SIZ_CHAR( T ) & tab & IMAGE( CODI.CUR_LEVEL ) & ", -" & CELLULE );
	end if;
        end	TRADUIRE;
	--------

      begin
        POP( ACTUALS, SRC_ACT );
        POP( ACTUALS, DST_ACT );
        SRC_TYPE := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, ACTUAL_EXP( SRC_ACT ) ) ) );
        DST_TYPE := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, ACTUAL_EXP( DST_ACT ) ) ) );
        if  CODES_PROPRES( SRC_TYPE )  then								--| lot 70 : position -> code
	TRADUIRE( SRC_TYPE, "S_ofs", VERS_CODE => TRUE );
        end if;

        if  IS_COMPOSITE( SRC_TYPE )  and then  IS_COMPOSITE( DST_TYPE )  then
	PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );			-- @DST = result__ofs.data_ptr
	PUT_LINE( tab & "LA" );
	EMIT_TYPE_SIZE_BYTES( DST_TYPE );								-- LEN = taille de la cible en octets
	PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -S_ofs" );				-- @SRC = S.data_ptr
	PUT_LINE( tab & "LA" );
	PUT_LINE( tab & "BLKMOV" );

        elsif  IS_COMPOSITE( SRC_TYPE )
	and then  ( DST_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( DST_TYPE ) )
        then
	PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -S_ofs" );				-- source composite : adresse du doublet
	PUT_LINE( tab & "LA" );
	PUT_LINE( tab & OPER_LOAD_STR( DST_TYPE ) );						-- octets bruts a la taille de la cible
	PUT_LINE( tab & "S" & OPER_SIZ_CHAR( DST_TYPE ) & tab & IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );

        elsif  ( SRC_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( SRC_TYPE ) )			--| lot 70 : source scalaire (copie d'un formel
	and then  IS_COMPOSITE( DST_TYPE )								--| prive : ENUM_CHECK, LENGTH_CHECK de l'ACVC)
        then
	PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );			-- @DST = result__ofs.data_ptr
	PUT_LINE( tab & "LA" );
	EMIT_TYPE_SIZE_BYTES( DST_TYPE );
	PUT_LINE( tab & "LVA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -S_ofs" );				-- @SRC = la cellule du parametre
	PUT_LINE( tab & "BLKMOV" );

        elsif  ( SRC_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( SRC_TYPE ) )			--| lot 70 : scalaire vers scalaire
	and then  ( DST_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( DST_TYPE ) )
        then
	PUT_LINE( tab & "LVA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -S_ofs" );
	PUT_LINE( tab & OPER_LOAD_STR( DST_TYPE ) );
	PUT_LINE( tab & "S" & OPER_SIZ_CHAR( DST_TYPE ) & tab & IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );

        else
	PUT_LINE( "; UNCHECKED_CONVERSION : cas non encore gere "
		& NODE_NAME'IMAGE( SRC_TYPE.TY ) & " -> " & NODE_NAME'IMAGE( DST_TYPE.TY ) );
	raise PROGRAM_ERROR;
        end if;
        if  CODES_PROPRES( DST_TYPE )  then								--| lot 70 : code -> position
	TRADUIRE( DST_TYPE, "result__ofs", VERS_CODE => FALSE );
        end if;

      end	CODE_UNCHECKED_CONVERSION_INSTANCE;
	----------------------------------

			--------------------------------------
      procedure	CODE_UNCHECKED_DEALLOCATION_INSTANCE
      is		--------------------------------------
        PARAMS	: SEQ_TYPE	:= LIST( D( AS_PARAM_S, HEADER ) );
        NOMS	: SEQ_TYPE;
        SECTION	: TREE;
        PARAM	: TREE;
      begin
        POP( PARAMS, SECTION );
        NOMS := LIST( D( AS_SOURCE_NAME_S, SECTION ) );
        POP( NOMS, PARAM );
        PUT_LINE( tab & "LI" & tab & '0' );								-- X := null
        PUT_LINE( tab & "SI" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, PARAM ) ) & tab & IMAGE( CODI.CUR_LEVEL )
		& ", -" & PRINT_NAME( D( LX_SYMREP, PARAM ) ) & "_ofs" );				-- in out : la cellule porte l'adresse
      end	CODE_UNCHECKED_DEALLOCATION_INSTANCE;
	--------------------------------------

    begin
      PUT_LINE( "if defined " & LABELED_SUB_STR & '_' );
      PUT( "PRO" & tab & LABELED_SUB_STR );
      if  CODI.DEBUG  then PUT( tab50 & ";---------- PRO " & SUB_NAME ); end if;
      NEW_LINE;
      if  CODI.GENERATE_BINARY_MAP  then
        PUT_LINE( " hexa_show '" & SUB_NAME & '_' & LABEL_STR( LBL ) & " ', $" );
      end if;

      CODE_HEADER( HEADER );

      PUT_LINE( "ELB" & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );
      PUT_LINE( "begin:" );

      if  PRINT_NAME( D( LX_SYMREP, MODELE ) ) = "UNCHECKED_CONVERSION"  then
        CODE_UNCHECKED_CONVERSION_INSTANCE;
      else
        CODE_UNCHECKED_DEALLOCATION_INSTANCE;
      end if;

      PUT_LINE( tab & CODI.EXIT_UNLINK_MNEMONIC( HEADER ) & tab & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) );		--| chantier co-pile (n 163) : meme regle que ret_lbl
      if  CODI.NO_SUBP_PARAMS  then
        PUT_LINE( tab & "RTD" );
      elsif  SOURCE_NAME.TY = DN_FUNCTION_ID  or  SOURCE_NAME.TY = DN_OPERATOR_ID  then			--| symetrie avec l'epilogue des corps reels
        PUT_LINE( tab & "RTD" & tab & "prm_siz-8" );
      else
        PUT_LINE( tab & "RTD" & tab & "prm_siz" );
      end if;
      PUT( "endPRO" );
      if  CODI.DEBUG  then PUT( tab50 & ";---------- end PRO " & SUB_NAME); end if;
      NEW_LINE;
      PUT_LINE( "end if" );
    end;
    DEC_LEVEL;

  end	CODE_INSTANCE_INTRINSEQUE;
	-----------------------


			--=======================--
  procedure		  CODE_SUBPROG_ENTRY_DECL	( SUBPROG_ENTRY_DECL :TREE )
  is			---------------------------

    SOURCE_NAME			: TREE	:= D( AS_SOURCE_NAME, SUBPROG_ENTRY_DECL );

    SAVE_NO_SUB_PARAM		: BOOLEAN := CODI.NO_SUBP_PARAMS;
    SAVE_OUTPUT_CODE		: BOOLEAN := CODI.OUTPUT_CODE;
    IS_AN_INSTANTIATION		: BOOLEAN := D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ).TY = DN_INSTANTIATION;

  begin
    if  CODI.DEBUG  then PUT( tab50 & "; sub program entry decl" ); end if;
    NEW_LINE;

    if  not (SOURCE_NAME.TY in CLASS_SUBPROG_NAME)  then
      PUT_LINE( "ANOMALIE : EXPANDER.DECLARATIONS.CODE_SUBPROG_ENTRY_DECL ; SOURCE_NAME.TY pas dans CLASS_SUBPROG_NAME" );
      raise PROGRAM_ERROR;
    else
      if  CODI.IN_SPEC_UNIT
      then DB( CD_COMPILED, SOURCE_NAME, TRUE );
      else
        if  DB( CD_COMPILED, SOURCE_NAME )  then
	return;
        end if;
      end if;
    end if;

    if  IS_AN_INSTANTIATION  then									--| lot 70 : plus de modele partage
      if  D( XD_BODY, SOURCE_NAME ).TY = DN_SUBPROGRAM_BODY  then					--| corps copie par le frontal (lot 63)
        CODE_INSTANCE_COPIEE( SUBPROG_ENTRY_DECL );
      else
        CODE_INSTANCE_INTRINSEQUE( SUBPROG_ENTRY_DECL );						--| UNCHECKED_CONVERSION, UNCHECKED_DEALLOCATION
        CODI.NO_SUBP_PARAMS := SAVE_NO_SUB_PARAM;							--| CODE_HEADER de l'instance l'a pose
        CODI.OUTPUT_CODE := SAVE_OUTPUT_CODE;
      end if;
      return;
    end if;

    INC_LEVEL;
    declare
      LBL		: LABEL_TYPE	:= NEW_LABEL;
    begin
      if  CODI.IN_SPEC_UNIT  or else  not DB( CD_COMPILED, SOURCE_NAME )
      then  DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );
      end if;
      DI( CD_LEVEL, SOURCE_NAME, INTEGER( CODI.CUR_LEVEL ) );
      DB( CD_COMPILED, SOURCE_NAME, TRUE );

      CODI.OUTPUT_CODE := FALSE;									-- ne pas coder les parametres (le corps le fera)
      CODE_HEADER( D( AS_HEADER, SUBPROG_ENTRY_DECL ) );
      CODI.OUTPUT_CODE := TRUE;
      CODI.NO_SUBP_PARAMS := SAVE_NO_SUB_PARAM;
    end;
    DEC_LEVEL;

    CODI.NO_SUBP_PARAMS := SAVE_NO_SUB_PARAM;
```

### CODE_PACKAGE_DECL : declarations, INSTANCE_COPIEE

**Ancre**

```ada
  is			---------------------

    PACK_ID		: TREE			:= D( AS_SOURCE_NAME, PACKAGE_DECL );
    PACK_NAME		:constant STRING		:= PRINT_NAME( D( LX_SYMREP, PACK_ID ) );
    UNIT_KIND		: TREE			:= D( AS_UNIT_KIND, PACKAGE_DECL );
    SAVE_NO_SUB_PARAM	: BOOLEAN			:= CODI.NO_SUBP_PARAMS;
```

**Bloc à remplacer**

```ada
    SAVE_MODEL_SEQ		: SEQ_TYPE		:= CODI.GENERIC_MODEL_DECL_SEQ;
    CAS_NORMAL		: BOOLEAN			:= PACK_NAME /= "STANDARD" and PACK_NAME /= "_STANDRD";
    SAVE_IN_GENERIC_INSTANTIATION	: BOOLEAN := CODI.IN_GENERIC_INSTANTIATION;
    SAVE_INSTANTIATION_MODEL_NAME	: TREE	:= CODI.INSTANTIATION_MODEL_NAME;
    SAVE_OUTPUT_CODE		: BOOLEAN := CODI.OUTPUT_CODE;

		---------------
    function	INSTANCE_COPIEE	return BOOLEAN
    is		---------------
		--| Lot 65 : instance d'un generique LOCAL (frontal : copie de la specification ou un type
		--| formel designe l'actuel, copie du corps), hors corps generique partage.  Lot 68 : aussi
		--| d'une unite generique de bibliotheque (hors runtime), ou d'un generique dont le frontal a
		--| copie le corps (analyse dans la compilation).
      MODELE	: TREE;
    begin
      if  UNIT_KIND.TY /= DN_INSTANTIATION  or else  CODI.IN_GENERIC_BODY  then
```

**Bloc à insérer à la place**

```ada
    CAS_NORMAL		: BOOLEAN			:= PACK_NAME /= "STANDARD" and PACK_NAME /= "_STANDRD";
    SAVE_OUTPUT_CODE		: BOOLEAN := CODI.OUTPUT_CODE;

		---------------
    function	INSTANCE_COPIEE	return BOOLEAN
    is		---------------
		--| Lot 65 : instance d'un generique LOCAL (frontal : copie de la specification ou un type
		--| formel designe l'actuel, copie du corps), hors corps generique partage.  Lot 68 : aussi
		--| d'une unite generique de bibliotheque (hors runtime), ou d'un generique dont le frontal a
		--| copie le corps (analyse dans la compilation).  Lot 70 : plus de modele partage.
      MODELE	: TREE;
    begin
      if  UNIT_KIND.TY /= DN_INSTANTIATION  then
```

### CODE_PACKAGE_DECL : instance non copiee

**Ancre**

```ada
    if  INSTANCE_COPIEE  then										--| lot 65 : paquetage ordinaire (LRM 12.3)
      if  CODI.DEBUG  then PUT( tab50 & ";---------- instance copiee de paquetage generique" ); end if;
      NEW_LINE;
      CODE_DECLARATIONS_D_INSTANCE( D( SM_DECL_S, UNIT_KIND ) );
      CODE_PACKAGE_SPEC( D( SM_SPEC, PACK_ID ) );

```

**Bloc à remplacer**

```ada
    elsif  UNIT_KIND.TY = DN_INSTANTIATION
    then
      if  CODI.DEBUG  then PUT( tab50 & ";---------- GENERIC PACKAGE INSTANTIATION" ); end if;
      NEW_LINE;

      CODI.IN_GENERIC_INSTANTIATION := TRUE;
      CODI.CLEAR_GENERIC_ACTUAL_TYPES;									-- F-4a : table de l'instanciation courante

      CODI.INSTANTIATION_MODEL_NAME := D( AS_NAME, UNIT_KIND );
      while  CODI.INSTANTIATION_MODEL_NAME.TY = DN_SELECTED  loop
        CODI.INSTANTIATION_MODEL_NAME := D( AS_DESIGNATOR, CODI.INSTANTIATION_MODEL_NAME );
      end loop;

      CODI.GENERIC_MODEL_DECL_SEQ := LIST( D( AS_DECL_S1, D( SM_SPEC, D( SM_DEFN, CODI.INSTANTIATION_MODEL_NAME ) ) ) );

      PUT( "elab_spec:" );
      if  CODI.DEBUG  then PUT_LINE( tab50 & ";    SPEC ELAB" ); end if;
      NEW_LINE;

      CODE_GENERIC_ACTUALS( UNIT_KIND );

      CODE_PACKAGE_SPEC( D( SM_SPEC, D( AS_SOURCE_NAME, PACKAGE_DECL ) ) );

      if  CODI.DEBUG  then
        PUT( tab50 & ";---------- end generic package instantiation " & PACK_NAME );
      end if;

      NEW_LINE;
      CODI.GENERIC_MODEL_DECL_SEQ := SAVE_MODEL_SEQ;
      CODI.IN_GENERIC_INSTANTIATION := FALSE;
```

**Bloc à insérer à la place**

```ada
    elsif  UNIT_KIND.TY = DN_INSTANTIATION  then
      CODI.TROU( "CODE_PACKAGE_DECL : instance sans copie de la specification", UNIT_KIND );		--| lot 70 : plus de modele partage
```

### CODE_PACKAGE_DECL : fin

**Ancre**

```ada

    if  INSTANCE_COPIEE  and then  D( XD_BODY, PACK_ID ).TY = DN_PACKAGE_BODY  then			--| lot 65 : corps de l'instance elabore
      STRUCTURES.CODE_PACKAGE_BODY( D( XD_BODY, PACK_ID ) );						--| aussitot apres sa specification (12.3)
    end if;

    CODI.NO_SUBP_PARAMS := SAVE_NO_SUB_PARAM;
```

**Bloc à remplacer**

```ada
    CODI.IN_GENERIC_INSTANTIATION := SAVE_IN_GENERIC_INSTANTIATION;
    CODI.INSTANTIATION_MODEL_NAME := SAVE_INSTANTIATION_MODEL_NAME;
```

**Bloc à insérer à la place**

```ada
(rien)
```


## `expander-expressions-appels.adb`

### CODE_FUNCTION_CALL : operandes prives

**Ancre**

```ada
	  PRM1_TYPE := D( SM_EXP_TYPE, PRM_2 );
	end if;
----
	if  PRM1_TYPE /= TREE_VOID
	  and then ( PRM1_TYPE.TY = DN_PRIVATE  or else  PRM1_TYPE.TY = DN_L_PRIVATE
			or else  PRM1_TYPE.TY = DN_INCOMPLETE )
```

**Bloc à remplacer**

```ada
	  and then ( not( CODI.IN_GENERIC_BODY )
		or else  not( IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, PRM1_TYPE ) ) ) )
```

**Bloc à insérer à la place**

```ada
(rien)
```


## `expander-expressions-attributs.adb`

### FLOAT_BITS

**Ancre**

```ada
    function	FLOAT_BITS	return INTEGER
    is		----------
      T : TREE := PREFIX_TYPE_SPEC;
    begin
      if T /= TREE_VOID and then T.TY = DN_FLOAT then

```

**Bloc à remplacer**

```ada
        if  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, T ) )  then
	-- Type formel digits <> d'un corps generique PARTAGE : tout
	-- actuel flottant est represente en double a l'execution
	-- (conventions TLALOC -- FLOAT et LONG_FLOAT tous deux en
	-- double ; CVTIF / FMUL 64 bits dans le corps).  Les
	-- attributs MACHINE_* decrivent la representation machine :
	-- famille 64 (53 / 1024 / -1021), meme regle "valeur
	-- machine" que la branche 'DIGITS pour un formel non resolu.
	-- Temoin : FLOAT_IO(LONG_FLOAT).GET -- P=24 arrondissait
	-- 1.0E38 a 24 bits et refusait 1.0E308 (EMAX 128).
	  return 64;
        end if;

```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_FOLDED_ATTRIBUTE

**Ancre**

```ada
	-- SM_EXP_TYPE le type du CONTEXTE. Emettre le litteral, rien d'autre.
	-- Regle post-'DIGITS : exactement UNE valeur emise, sinon ANOMALIE.
      VAL		: TREE	:= D( SM_VALUE,    ATTRIBUTE );
      EXP_TYPE	: TREE	:= D( SM_EXP_TYPE, ATTRIBUTE );
    begin
      if  VAL = TREE_VOID  then
```

**Bloc à remplacer**

```ada
	-- Noeud PARTAGE de spec generique : sem ne peut pas plier par
	-- instance. A l'instanciation, resoudre le formel vers l'ACTUEL
	-- (table F-4a) et calculer statiquement. Valeurs VRAIES (RM
	-- 14.3.8), a la difference du pliage sem-3 (3 en dur) -- deux
	-- chemins, deux verites : CONSIGNE, argument pour corriger sem-3.
        if  CODI.IN_GENERIC_INSTANTIATION  then

	PUT_LINE( "; F4A GET  cle=" & PRINT_NAME( D( LX_SYMREP, PREFIX_NAME ) )
		  & "  ty=" & NODE_NAME'IMAGE( D( LX_SYMREP, PREFIX_NAME ).TY ) );

	declare
	  ACTUAL  : TREE	:= CODI.GENERIC_ACTUAL_TYPE_OF( PRINT_NAME( D( LX_SYMREP, PREFIX_NAME ) ) );
	begin
	  if  ACTUAL /= TREE_VOID  and then  ACTUAL.TY = DN_FIXED  then
	    if	 CHN_ATTR( 1 ) = 'A'  and then  CHN_ATTR( 2 ) = 'F'  then	-- AFT
	      PUT_LINE( tab & "LI" & tab & IMAGE( FIXED_AFT( ACTUAL ) ) );
	      return;
	    elsif  CHN_ATTR( 1 ) = 'F'  and then  CHN_ATTR( 2 ) = 'O'  then	-- FORE
	      PUT_LINE( tab & "LI" & tab & IMAGE( FIXED_FORE( ACTUAL ) ) );
	      return;
	    end if;
	    -- DELTA/SMALL de formel en instanciation : pas encore vus en
	    -- contexte reel -- l'ANOMALIE ci-dessous les revelera.
	  end if;
	end;
        else
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_FOLDED_ATTRIBUTE

**Ancre**

```ada
	    elsif  CHN_ATTR( 1 ) = 'F'  and then  CHN_ATTR( 2 ) = 'O'  then			-- FORE
	      PUT_LINE( tab & "LI" & tab & IMAGE( FIXED_FORE( SPEC ) ) );
	      return;
	    end if;
	  end if;
	end;
```

**Bloc à remplacer**

```ada
        end if;
        PUT_LINE( "; ANOMALIE CODE_ATTRIBUTE : " & CHN_ATTR & " non plie par sem"
		& " ( instanciation = " & BOOLEAN'IMAGE( CODI.IN_GENERIC_INSTANTIATION )
		& ", actuel trouve = " & BOOLEAN'IMAGE(
		CODI.GENERIC_ACTUAL_TYPE_OF( PRINT_NAME( D( LX_SYMREP, PREFIX_NAME ) ) ) /= TREE_VOID ) & " )" );
```

**Bloc à insérer à la place**

```ada
        PUT_LINE( "; ANOMALIE CODE_ATTRIBUTE : " & CHN_ATTR & " non plie par sem" );
```

### FORMEL_FLOTTANT (supprime), EST_FLOTTANT_MODELE, FIXE_PLIE

**Ancre**

```ada
      else
        PUSH_FLOAT_LITERAL( "1.7976931348623157E308" );
      end if;
    end	CODE_FLOAT_LARGE;
	----------------

```

**Bloc à remplacer**

```ada
		---------------
    function	FORMEL_FLOTTANT	return TREE
    is		---------------						--| prefixe : formel DIGITS <> d'un corps generique
      PREFIX_DEFN	: TREE	:= D( SM_DEFN, PREFIX_NAME );			--| PARTAGE (T ou T'BASE) -> sa specification
      T		: TREE;
    begin
      if  not CODI.IN_GENERIC_BODY  or else  PREFIX_DEFN.TY not in CLASS_TYPE_NAME  then
        return  TREE_VOID;
      end if;
      T := D( SM_TYPE_SPEC, PREFIX_DEFN );
      if  T /= TREE_VOID  and then  T.TY = DN_FLOAT
        and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, T ) )
      then
        return  T;
      end if;
      return  TREE_VOID;
    end	FORMEL_FLOTTANT;
	---------------

		------------------
    function	EST_FLOTTANT_MODELE	return BOOLEAN
    is		------------------						--| attributs du modele traitables : prefixe flottant
      T		: TREE	:= PREFIX_TYPE_SPEC;					--| non formel a precision connue, ou formel DIGITS <>
    begin
      if  FORMEL_FLOTTANT /= TREE_VOID  then
        return  TRUE;
      end if;
      return  T /= TREE_VOID  and then  T.TY = DN_FLOAT
	and then  not IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, T ) )
	and then  D( SM_ACCURACY, T ) /= TREE_VOID;
    end	EST_FLOTTANT_MODELE;
	------------------

		---------
    function	FIXE_PLIE		return BOOLEAN
    is		---------							--| lot 47 : prefixe fixe non formel dont le frontal a plie
      T		: TREE	:= PREFIX_TYPE_SPEC;					--| l'attribut (LARGE, MANTISSA : LRM 3.5.10)
    begin
      return  T /= TREE_VOID  and then  T.TY = DN_FIXED
	and then  not ( CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, T ) ) )
```

**Bloc à insérer à la place**

```ada
		------------------
    function	EST_FLOTTANT_MODELE	return BOOLEAN
    is		------------------						--| attributs du modele traitables : prefixe flottant
      T		: TREE	:= PREFIX_TYPE_SPEC;					--| non formel a precision connue, ou formel DIGITS <>
    begin
      return  T /= TREE_VOID  and then  T.TY = DN_FLOAT
	and then  D( SM_ACCURACY, T ) /= TREE_VOID;
    end	EST_FLOTTANT_MODELE;
	------------------

		---------
    function	FIXE_PLIE		return BOOLEAN
    is		---------							--| lot 47 : prefixe fixe non formel dont le frontal a plie
      T		: TREE	:= PREFIX_TYPE_SPEC;					--| l'attribut (LARGE, MANTISSA : LRM 3.5.10)
    begin
      return  T /= TREE_VOID  and then  T.TY = DN_FIXED
```

### CODE_FLOAT_MODEL

**Ancre**

```ada
      --| Attributs du MODELE (LRM 3.5.7, 3.5.8) d'un type flottant de precision D :
      --|   B = MANTISSA ; EMAX = 4 * B ; EPSILON = 2**(1-B) ; SMALL = 2**(-EMAX-1) ;
      --|   LARGE = 2**EMAX * (1 - 2**(-B)) = 2**(4B) - 2**(3B) ;
      --|   SAFE_EMAX (base), SAFE_SMALL = 2**(-SAFE_EMAX-1), SAFE_LARGE = 2**SAFE_EMAX - 2**(SAFE_EMAX - B de la base).
      --| QUOI : 'D' DIGITS, 'M' MANTISSA, 'E' EMAX, 'P' EPSILON, 'S' SMALL, 'L' LARGE,
      --|        'e' SAFE_EMAX, 's' SAFE_SMALL, 'l' SAFE_LARGE.
```

**Bloc à remplacer**

```ada
      --| Type non formel : valeurs de la compilation (UTILS.MODELE_FLOTTANT) ; reels en litteraux de base 2,
      --| convertis exactement par FLOAT_IO.GET (lot 7).
      --| Formel DIGITS <> : entiers lus dans l'info de l'actuel (STANDARD._FLOAT_USE_INFO, par T__u),
      --| reels construits par FEXP (2.0 ** N, N >= 0, exact pour une puissance de 2).
      F		: TREE		:= FORMEL_FLOTTANT;
```

**Bloc à insérer à la place**

```ada
      --| Valeurs de la compilation (UTILS.MODELE_FLOTTANT) ; reels en litteraux de base 2, convertis
      --| exactement par FLOAT_IO.GET (lot 7).  Lot 70 : plus de formel DIGITS <> (corps partage), une
      --| instance copiee voit l'actuel.
```

### CODE_FLOAT_MODEL : CHAMP, OP, branche du formel (supprimes)

**Ancre**

```ada
        UNS	: STRING( 1 .. NB_UNS )	:= ( others => '1' );
      begin
        PUSH_FLOAT_LITERAL( "2#0." & UNS & "#E" & EXPO( E ) );
      end	PLUS_GRAND;
	----------

```

**Bloc à remplacer**

```ada
			-----
      procedure		CHAMP		( NOM : STRING )					--| formel : entier NOM de l'info de l'actuel
      is			-----
        TYPE_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, F ) ) );
      begin
        PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
        PUT_LINE( tab & "LID , -" & TYPE_STR & "__u_ofs, STANDARD._FLOAT_USE_INFO." & NOM );
      end	CHAMP;
	-----

			------
      procedure		OP		( MNEMO : STRING )
      is			------
      begin
        PUT_LINE( tab & MNEMO );
      end	OP;
	------

			---
      procedure		LI		( N : INTEGER )
      is			---
      begin
        PUT_LINE( tab & "LI" & tab & IMAGE( N ) );
      end	LI;
	---

    begin
      if  F /= TREE_VOID  then
			---------------
			FORMEL_GENERIQUE:
        declare
	M	: constant STRING	:= "MANTISSA";
	BM	: constant STRING	:= "BASE_MANTISSA";
	MB	: constant BOOLEAN	:= PREFIX_HAS_BASE;
        begin
	case  QUOI  is
	when 'D' =>
	  if  MB  then  CHAMP( "BASE_DIGITS" );  else  CHAMP( "NB_DIGITS" );  end if;
	when 'M' =>
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	when 'E' =>
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	  LI( 4 );  OP( "MUL" );
	when 'P' =>										-- 1.0 / 2.0 ** (B - 1)
	  PUSH_FLOAT_LITERAL( "1.0" );  PUSH_FLOAT_LITERAL( "2.0" );
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	  LI( 1 );  OP( "SUB" );  OP( "FEXP" );  OP( "FDIV" );
	when 'S' =>										-- 1.0 / 2.0 ** (4 B + 1)
	  PUSH_FLOAT_LITERAL( "1.0" );  PUSH_FLOAT_LITERAL( "2.0" );
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	  LI( 4 );  OP( "MUL" );  LI( 1 );  OP( "ADD" );  OP( "FEXP" );  OP( "FDIV" );
	when 'L' =>										-- 2.0 ** (4 B) - 2.0 ** (3 B)
	  PUSH_FLOAT_LITERAL( "2.0" );
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	  LI( 4 );  OP( "MUL" );  OP( "FEXP" );
	  PUSH_FLOAT_LITERAL( "2.0" );
	  if  MB  then  CHAMP( BM );  else  CHAMP( M );  end if;
	  LI( 3 );  OP( "MUL" );  OP( "FEXP" );  OP( "FSUB" );
	when 'e' =>
	  CHAMP( "SAFE_EMAX" );
	when 's' =>										-- 1.0 / 2.0 ** (SAFE_EMAX + 1)
	  PUSH_FLOAT_LITERAL( "1.0" );  PUSH_FLOAT_LITERAL( "2.0" );
	  CHAMP( "SAFE_EMAX" );  LI( 1 );  OP( "ADD" );  OP( "FEXP" );  OP( "FDIV" );
	when 'l' =>										-- 2.0 ** SE - 2.0 ** (SE - B de la base)
	  PUSH_FLOAT_LITERAL( "2.0" );  CHAMP( "SAFE_EMAX" );  OP( "FEXP" );
	  PUSH_FLOAT_LITERAL( "2.0" );  CHAMP( "SAFE_EMAX" );  CHAMP( BM );  OP( "SUB" );
	  OP( "FEXP" );  OP( "FSUB" );
	when others =>
	  PUT_LINE( "; ANOMALIE CODE_FLOAT_MODEL : " & QUOI );
	  raise PROGRAM_ERROR;
	end case;
        end	FORMEL_GENERIQUE;
		---------------
        return;
      end if;

```

**Bloc à insérer à la place**

```ada
			---
      procedure		LI		( N : INTEGER )
      is			---
      begin
        PUT_LINE( tab & "LI" & tab & IMAGE( N ) );
      end	LI;
	---

    begin
```

### CODE_ADDRESS

**Ancre**

```ada
	----------------

		------------
    procedure	CODE_ADDRESS
    is		------------
    begin
```

**Bloc à remplacer**

```ada
      if  CODI.IN_GENERIC_BODY  and then  RAW_PREFIX.TY = DN_USED_OBJECT_ID  then
				-----------------
				OBJECT_IN_GENERIC:
        declare
	PREFIX_DEFN : TREE := D( SM_DEFN, RAW_PREFIX );
        begin
	if  PREFIX_DEFN.TY in CLASS_PARAM_NAME  then
				----------------
				PARAM_IN_GENERIC:
	  declare
	    PREFIX_LVL : INTEGER := DI( CD_LEVEL, PREFIX_DEFN );
	    TYPE_SPEC  : TREE    := D( SM_OBJ_TYPE, PREFIX_DEFN );
	    TYPE_NAME  : TREE    := D( XD_SOURCE_NAME, TYPE_SPEC );
	    TYPE_STR   : constant STRING	:= PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	  begin

	    if  IS_GENERIC_FORMAL_TYPE( TYPE_NAME )  then

	      if  PREFIX_DEFN.TY = DN_IN_ID  then
	        PUT_LINE( tab & "LVA" & tab & IMAGE( PREFIX_LVL ) & ", -" & CHN_PREFIX & "_ofs" );
	        PUT_LINE( tab & "LA " & LEVEL_NUM'IMAGE( CODI.GFP_LEVEL ) & ',' & tab & "-GFP_ofs" );
	        PUT_LINE( tab & "LA" & tab & ", -" & TYPE_STR & "__inadr_ofs" );				-- Conversion pout IN

	      elsif  PREFIX_DEFN.TY  in  CLASS_PARAM_IO_O  then
	        PUT_LINE( tab & "LVA" & tab & IMAGE( PREFIX_LVL ) & ", -" & CHN_PREFIX & "_ofs" );
	        PUT_LINE( tab & "LA " & LEVEL_NUM'IMAGE( CODI.GFP_LEVEL ) & ',' & tab & "-GFP_ofs" );
	        PUT_LINE( tab & "LA" & tab & ", -" & TYPE_STR & "__outadr_ofs" );				-- Conversion pour OUT ou IN_OUT

	      else
	        CODE_OBJECT_ADDRESS( RAW_PREFIX );
	        return;

	      end if;

	      PUT_LINE( tab & "CALLI" );
	      return;
	    end if;
	  end		PARAM_IN_GENERIC;
			----------------
	end if;
        end	OBJECT_IN_GENERIC;
		-----------------
      end if;

```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_CONSTRAINED

**Ancre**

```ada
      else
        TROU( "CODE_CONSTRAINED prefixe non traite", PREFIX_DEFN );						--| vague 2 (cat. D) : LI 0 mentait, conserve
        PUT_LINE( tab & "LI" & tab & "0" );								--| apres TROU pour l'equilibre en RECENSEMENT
        return;
      end if;

```

**Bloc à remplacer**

```ada
      if  IS_GENERIC_FORMAL_TYPE( PREFIX_DEFN )  then
	declare
	  TYPE_NAME	: TREE := D( XD_SOURCE_NAME, TYPE_SPEC );
	  TYPE_STR	: constant STRING := PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	begin
	  -- Convention provisoire :
	  -- un type formel est considere contraint ssi sa taille n'est pas -1.
	  -- Cela couvre correctement le cas vise pour DIRECT_IO : type private contraint.
	  PUT_LINE( tab & "LA " & INTEGER'IMAGE( CODI.GFP_LEVEL ) & ',' & tab & "-GFP_ofs" );
	  PUT_LINE( tab & "LID , -" & TYPE_STR & "__u_ofs" );
	  PUT_LINE( tab & "LI" & tab & "-1" );
	  PUT_LINE( tab & "CNE" );
	end;

      else
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_CONSTRAINED

**Ancre**

```ada
	      REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
	      PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & ".__MUTABLE" );
	      PUT_LINE( tab & "LI" & tab & "1" );
	      PUT_LINE( tab & "OUX" );
	    elsif  PREFIX_DEFN.TY = DN_COMPONENT_ID  then
	      PUT_LINE( tab & "LI" & tab & "0" );						--| lot 32 : composant non contraint, defauts
```

**Bloc à remplacer**

```ada
	    elsif  IS_FORMAL  and then  not CODI.IN_GENERIC_BODY
	      and then  DECLARATIONS.A_PATRON_CONTRAINTE( TYPE_SPEC )
```

**Bloc à insérer à la place**

```ada
	    elsif  IS_FORMAL  and then  DECLARATIONS.A_PATRON_CONTRAINTE( TYPE_SPEC )
```

### CODE_CONSTRAINED

**Ancre**

```ada
	  PUT_LINE( tab & "LI" & tab & "1" );

        when others =>
	  TROU( "'CONSTRAINED type non traite", TYPE_SPEC );			--| vague 2 (cat. D) : LI 0 mentait, conserve
	  PUT_LINE( tab & "LI" & tab & "0" );					--| apres TROU pour l'equilibre en RECENSEMENT
        end case;
```

**Bloc à remplacer**

```ada
      end if;
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_FIRST_LAST

**Ancre**

```ada

        end if;

      elsif  PREFIX_NAME.TY = DN_USED_NAME_ID  then							-- UN NOM DE TYPE
        if  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then

```

**Bloc à remplacer**

```ada
	if  CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( PREFIX_DEFN )  then

				------------------
				GENERIC_FIRST_LAST:
	  declare
	    CHN_LID	:constant STRING
			 := tab & "LID , -" & CHN_PREFIX & "__u_ofs, STANDARD._ENUM_USE_INFO";

	  begin
	    PUT_LINE( tab & "LA " & IMAGE( CODI.GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
	    if  IS_LAST  then
	      PUT_LINE( CHN_LID & ".LST" );
	    else
	      PUT_LINE( CHN_LID & ".FST" );
	    end if;

	  end	GENERIC_FIRST_LAST;
		------------------
	else
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_FIRST_LAST

**Ancre**

```ada
	        end;
	      end;
	    end if;

	  end		NORMAL_FIRST_LAST;
			-----------------
```

**Bloc à remplacer**

```ada
	end if;
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_IMAGE

**Ancre**

```ada
        -- empile IMAGES = use__info+16 du type de base, le doublet
        -- contractuel pose par END_BLOC_DEF (pieges n 29 et 87) --
        -- directement un doublet STRING, zero copie.
	declare
	  TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, TS );
	  TYPE_NAME_STR	:constant STRING	:= TYPE_INFO_STR( TS );			-- _T__base pour une derivee contrainte
```

**Bloc à remplacer**

```ada
	  NIVEAU		: TREE		:= D( CD_LEVEL, TS );
	begin
	  if  CODI.IN_GENERIC_BODY									--| lot 69 : formel (<>) dans un corps
	    and then  not ( NIVEAU.PT = HI  and then  NIVEAU.NOTY = DN_NUM_VAL )				--| generique partage, sans table d'images
	  then												--| (ENUMERATION_IO du lot 70, compile par
	    PUT_LINE( "; CODE_IMAGE : formel discret d'un corps generique partage -- image de position" );	--| le T2 du lot 69 : TLALOC ne s'en sert
	    PUT_LINE( tab & "CALL" & tab & "STANDARD. ,INTEGER_IMAGE_L4" );					--| pas)
	    return;
	  end if;
```

**Bloc à insérer à la place**

```ada
	begin
```

### CODE_SIZE

**Ancre**

```ada
        TYPE_SPEC := D( SM_OBJ_TYPE, PREFIX_DEFN );

      else
        TROU( "'SIZE prefixe non traite", PREFIX_DEFN );							--| vague 5 : TYPE_SPEC resterait indefini
      end if;

```

**Bloc à remplacer**

```ada
      if  not IS_GENERIC_FORMAL_TYPE( PREFIX_DEFN )  and then  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
```

**Bloc à insérer à la place**

```ada
      if  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
```

### CODE_SIZE : TYPE_SIZE

**Ancre**

```ada
			TYPE_SIZE:
      declare
        TYPE_NAME		: TREE	:= D( XD_SOURCE_NAME, TYPE_SPEC );
        TYPE_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );

      begin
```

**Bloc à remplacer**

```ada
        if  IS_GENERIC_FORMAL_TYPE( PREFIX_DEFN )  then							-- TYPE FORMEL GENERIQUE
	PUT_LINE( tab & "LA " & INTEGER'IMAGE( CODI.GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
	PUT_LINE( tab & "LID , -" & TYPE_STR & "__u_ofs" );

        else
	if  TYPE_SPEC.TY = DN_PRIVATE  or  TYPE_SPEC.TY = DN_L_PRIVATE  then
	  TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
	end if;

	PUT( tab & "LID" & tab );
	PUT( INTEGER'IMAGE( DI( CD_LEVEL, TYPE_SPEC ) ) & ", " );
	CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );				--| lot 62 : nom de la vue PLEINE --
	PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, TYPE_SPEC ) ) )		--| SUBTYPE C IS LP (prive) n'a pas de
		& ".use__info" );								--| patron _C (c34006g, c34005s)
        end if;
```

**Bloc à insérer à la place**

```ada
	if  TYPE_SPEC.TY = DN_PRIVATE  or  TYPE_SPEC.TY = DN_L_PRIVATE  then
	  TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
	end if;

	PUT( tab & "LID" & tab );
	PUT( INTEGER'IMAGE( DI( CD_LEVEL, TYPE_SPEC ) ) & ", " );
	CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );				--| lot 62 : nom de la vue PLEINE --
	PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, TYPE_SPEC ) ) )		--| SUBTYPE C IS LP (prive) n'a pas de
		& ".use__info" );								--| patron _C (c34006g, c34005s)
```

### CODE_SMALL

**Ancre**

```ada
    procedure	CODE_SMALL
    is		----------
      PREFIX_DEFN		: TREE		:= DEFN_OU_VIDE( PREFIX_NAME );
      TYPE_SPEC		: TREE		:= D( SM_TYPE_SPEC, PREFIX_DEFN );

    begin
```

**Bloc à remplacer**

```ada
      if  CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, TYPE_SPEC ) )  then		-- Passer par le use__info
        declare
	TYPE_NAME		: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
	TYPE_STR		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
        begin
	PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );			-- Adresse de frame generique
	PUT_LINE( tab & "LIQ , -" & TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.NUMER " );			-- Charge l'entier NUMER
	PUT_LINE( tab & "CVTIF" );

	PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );			-- Adresse de frame generique
	PUT_LINE( tab & "LIQ , -" & TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.DENOM" );			-- Charge l'entier DENOM
	PUT_LINE( tab & "CVTIF" );
	PUT_LINE( tab & "FDIV" );									-- / DENOM
        end;

      else
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_SMALL

**Ancre**

```ada
	  PUT_LINE( tab & "CVTIF" );
	  PUT_LINE( tab & "FDIV" );
	else
	  PUT( tab & "LIF" & tab ); LF_IO.PUT( REAL_SMALL ); NEW_LINE;
	end if;
        end;
```

**Bloc à remplacer**

```ada
      end if;
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_WIDTH

**Ancre**

```ada
      end if;

      if  TYPE_SPEC.TY = DN_PRIVATE  or  TYPE_SPEC.TY = DN_L_PRIVATE  then
        TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
      end if;

```

**Bloc à remplacer**

```ada
      if  PREFIX_HAS_BASE  and then  not IS_GENERIC_FORMAL_TYPE( PREFIX_DEFN )		--| lot 61 : T'BASE'WIDTH porte sur le
        and then  D( SM_BASE_TYPE, TYPE_SPEC ) /= TREE_VOID				--| type de base (c34001d)
      then
        TYPE_SPEC := D( SM_BASE_TYPE, TYPE_SPEC );
      end if;

      if  IS_GENERIC_FORMAL_TYPE( PREFIX_DEFN )  then
	declare
	  TYPE_NAME	: TREE := D( XD_SOURCE_NAME, TYPE_SPEC );
	  TYPE_STR	: constant STRING := PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	begin
	  if  CODI.DEBUG  then  PUT_LINE( "; WIDTH POUR FORMAL TYPE" );  end if;
	  PUT_LINE( tab & "LI" & tab & '0' );								-- lieu resultat sur pile
	  PUT_LINE( tab & "LA " & INTEGER'IMAGE( CODI.GFP_LEVEL ) & ',' & tab & "-GFP_ofs" );			-- Adresse de frame generique
	  PUT_LINE( tab & "LID , -" & TYPE_STR & "__u_ofs" );						-- Charge le SIZ en bits
	  PUT_LINE( tab & "CALL" & tab & "STANDARD. ,WIDTH_L3" );						-- Calculer le nombre de chiffres plus signe
	end;

      else
```

**Bloc à insérer à la place**

```ada
      if  PREFIX_HAS_BASE										--| lot 61 : T'BASE'WIDTH porte sur le
        and then  D( SM_BASE_TYPE, TYPE_SPEC ) /= TREE_VOID				--| type de base (c34001d)
      then
        TYPE_SPEC := D( SM_BASE_TYPE, TYPE_SPEC );
      end if;

```

### CODE_WIDTH

**Ancre**

```ada
	end;

        when others =>
	  TROU( "CODE_WIDTH type non traite", TYPE_SPEC );						--| vague 2 (cat. D) : LI 0 mentait, conserve
	  PUT_LINE( tab & "LI" & tab & "0" );								--| apres TROU pour l'equilibre en RECENSEMENT
        end case;
```

**Bloc à remplacer**

```ada
      end if;
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_ATTRIBUTE : DIGITS

**Ancre**

```ada
      elsif  CHN_ATTR( 2 .. 3 ) = "OU"  then TROU( "CODE_ATTRIBUTE 'COUNT (tasking)" );	-- COUNT
      else TROU( "CODE_ATTRIBUTE '" & CHN_ATTR );
      end if;

    when  'D' =>
      if  CHN_ATTR( 2 ) = 'E'  then CODE_FOLDED_ATTRIBUTE;				-- DELTA
```

**Bloc à remplacer**

```ada
      elsif  FORMEL_FLOTTANT /= TREE_VOID  then				-- DIGITS d'un formel DIGITS <> (et 'BASE)
        CODE_FLOAT_MODEL( 'D' );						-- : celui de l'actuel, par T__u
```

**Bloc à insérer à la place**

```ada
(rien)
```


## `expander-expressions-controles.adb`

### CODE_CONTROLE_TYPE_DE_BASE

**Ancre**

```ada
      end;
      return;
    end if;
    if  T = TREE_VOID  or else  T.TY /= DN_INTEGER  then
      return;
    end if;
```

**Bloc à remplacer**

```ada
    if  CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, T ) )  then
      return;
    end if;
```

**Bloc à insérer à la place**

```ada
(rien)
```


## `expander-expressions-conversions.adb`

### CODE_CONVERSION

**Ancre**

```ada
	end if;
        end;
      end if;

      CODE_EXP( SRC_EXP );

```

**Bloc à remplacer**

```ada
      if  not( CODI.IN_GENERIC_BODY )
        or else (
		SRC_TYPE.TY not in DN_UNIVERSAL_INTEGER .. DN_UNIVERSAL_REAL
		and then  not( IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, SRC_TYPE ) ) ) )
      then											-- Laisser les PRIVATE
        TARGET_TYPE := FULL_TYPE_VIEW( TARGET_TYPE );							--| C1-bis (temoin CONV_DER1 30/07) : regle unique de percage --
        SRC_TYPE    := FULL_TYPE_VIEW( SRC_TYPE );							--| suit SM_DERIVED ; couvre DN_L_PRIVATE (avant : DN_PRIVATE, un pas)
      end if;
```

**Bloc à insérer à la place**

```ada
      TARGET_TYPE := FULL_TYPE_VIEW( TARGET_TYPE );							--| C1-bis (temoin CONV_DER1 30/07) : regle unique de percage --
      SRC_TYPE    := FULL_TYPE_VIEW( SRC_TYPE );							--| suit SM_DERIVED ; couvre DN_L_PRIVATE (avant : DN_PRIVATE, un pas)
```

### CODE_CONVERSION

**Ancre**

```ada

	  elsif  SRC_TYPE.TY = DN_FIXED  then

				------------
				FIXED_TO_INT:
	    begin
```

**Bloc à remplacer**

```ada
	      if  CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, SRC_TYPE ) )  then	-- Passer par le use__info
	        declare
		TYPE_NAME		: TREE := D( XD_SOURCE_NAME, SRC_TYPE );
		TYPE_STR		:constant STRING := PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );

	        begin										-- L'entier MANTISSA est empilé
		PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );		-- Adresse de frame generique
		PUT_LINE( tab & "LIQ , -" & TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.NUMER" );		-- Charge l'entier NUMER
		PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );		-- Adresse de frame generique
		PUT_LINE( tab & "LIQ , -" & TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.DENOM" );		-- Charge l'entier DENOM
		PUT_LINE( tab & "CVTXI" );								-- / DENOM
	        end;

	      else
	        declare
		SMALL_VAL : TREE		:= D( CD_IMPL_SMALL, SRC_TYPE );
		NUMER	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SMALL_VAL ) ) );
		DENOM	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, SMALL_VAL ) ) );
	        begin
		PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( NUMER ) );
		PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( DENOM ) );
		PUT_LINE( tab & "CVTXI" );
	        end;
	      end if;
```

**Bloc à insérer à la place**

```ada
	        declare
		SMALL_VAL : TREE		:= D( CD_IMPL_SMALL, SRC_TYPE );
		NUMER	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SMALL_VAL ) ) );
		DENOM	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, SMALL_VAL ) ) );
	        begin
		PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( NUMER ) );
		PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( DENOM ) );
		PUT_LINE( tab & "CVTXI" );
	        end;
```

### CODE_CONVERSION

**Ancre**

```ada
	  if  SRC_TYPE.TY /= DN_FLOAT  and  SRC_TYPE.TY /= DN_UNIVERSAL_REAL  then				-- Si la source n'est pas deja flottante, convertir entier -> float

	    if  SRC_TYPE.TY = DN_FIXED  then								-- Source FIXED
				--------------
				FIXED_TO_FLOAT:
	      begin
```

**Bloc à remplacer**

```ada
	        if  CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, SRC_TYPE ) )  then	-- Passer par le use__info
					-------------------------
					FIXED_TO_FLOAT_IN_GENERIC:
		declare
		  TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, SRC_TYPE );
		  SRC_TYPE_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
		begin
		  PUT_LINE( tab & "CVTIF" );								-- La mantisse fixed est deja au sommet de la pile.
		  PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );		-- Adresse de frame generique
		  PUT_LINE( tab & "LIQ , -" & SRC_TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.NUMER" );		-- Charge l'entier NUMER
		  PUT_LINE( tab & "CVTIF" );
		  PUT_LINE( tab & "FMUL" );
		  PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );		-- Adresse de frame generique
		  PUT_LINE( tab & "LIQ , -" & SRC_TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.DENOM" );		-- Charge l'entier DENOM
		  PUT_LINE( tab & "CVTIF" );
		  PUT_LINE( tab & "FDIV" );

		end	FIXED_TO_FLOAT_IN_GENERIC;
			-------------------------
	        else
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_CONVERSION

**Ancre**

```ada
		    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, SOURCE_SMALL ) ) );
		    PUT_LINE( tab & "CVTIF" );
		    PUT_LINE( tab & "FDIV" );
		  end if;
		end	FIXED_TO_FLOAT_USUAL;
			--------------------
```

**Bloc à remplacer**

```ada
	        end if;
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_CONVERSION

**Ancre**

```ada
				FIXED_TARGET:
	declare
	  SRC_TYPE	: TREE	:= D( SM_EXP_TYPE, SRC_EXP );
	  TARGET_SMALL	: TREE	:= D( CD_IMPL_SMALL, TARGET_TYPE );

	begin
```

**Bloc à remplacer**

```ada
	  if  CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, TARGET_TYPE ) )  then	-- Passer par le use__info

	      if  SRC_TYPE.TY = DN_FLOAT  or  SRC_TYPE.TY = DN_UNIVERSAL_REAL  then

					-------------------------
					FLOAT_TO_FIXED_IN_GENERIC:
	        declare
		TYPE_NAME		: TREE		:= D( XD_SOURCE_NAME, TARGET_TYPE );
		TARGET_TYPE_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	        begin
		PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );		-- Adresse de frame generique
		PUT_LINE( tab & "LIQ , -" & TARGET_TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.DENOM" );	-- Charge l'entier DENOM
		PUT_LINE( tab & "CVTIF" );
		PUT_LINE( tab & "FMUL" );								-- MANTISSA * DENOM
		PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );		-- Adresse de frame generique
		PUT_LINE( tab & "LIQ , -" & TARGET_TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.NUMER" );	-- Charge l'entier NUMER
		PUT_LINE( tab & "CVTIF" );
		PUT_LINE( tab & "FDIV" );								-- / NUMER
		PUT_LINE( tab & "CVTFIR" );

	        end	FLOAT_TO_FIXED_IN_GENERIC;
			-------------------------

	      elsif  SRC_TYPE.TY = DN_INTEGER  or  SRC_TYPE.TY = DN_UNIVERSAL_INTEGER  then
				---------------------------
				INTEGER_TO_FIXED_IN_GENERIC:
	        declare
		TYPE_NAME		: TREE		:= D( XD_SOURCE_NAME, TARGET_TYPE );
		TARGET_TYPE_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	        begin
		PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );		-- Adresse de frame generique
		PUT_LINE( tab & "LIQ , -" & TARGET_TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.DENOM" );	-- Charge l'entier DENOM
		PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );		-- Adresse de frame generique
		PUT_LINE( tab & "LIQ , -" & TARGET_TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.NUMER" );	-- Charge l'entier NUMER
		PUT_LINE( tab & "CVTIX" );

	        end	INTEGER_TO_FIXED_IN_GENERIC;
			---------------------------

	      elsif  SRC_TYPE.TY = DN_FIXED  then
				-------------------------
				FIXED_TO_FIXED_IN_GENERIC:
	        declare
		SOURCE_SMALL	: TREE	:= D( CD_IMPL_SMALL, SRC_TYPE );
	        begin
		if PRINT_NUM( D( XD_NUMER, SOURCE_SMALL ) ) = PRINT_NUM( D( XD_NUMER, TARGET_SMALL ) )		-- Comparaisons de chaînes à revoir
		   and then PRINT_NUM( D( XD_DENOM, SOURCE_SMALL ) ) = PRINT_NUM( D( XD_DENOM, TARGET_SMALL ) )
		then
		  null;										-- INTENTIONNEL : meme representation, conversion identite

		else
		  TROU( "fixed vers fixed a smalls differents (valeur laissee NON convertie)" );		--| vague 5 : pilier F-D
		end if;

	        end	FIXED_TO_FIXED_IN_GENERIC;
			-------------------------
	      end if;

	  else
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_CONVERSION

**Ancre**

```ada
	        SS	: TREE		:= D( CD_IMPL_SMALL, SRC_TYPE );
	      begin										--| lot 43 : termes exacts
	        FIXES.EMIT_FIXED_RESCALE( PRODUIT( FIXES.TERME_SMALL( SS, TRUE ), FIXES.TERME_SMALL( TARGET_SMALL, FALSE ) ),
			    PRODUIT( FIXES.TERME_SMALL( SS, FALSE ), FIXES.TERME_SMALL( TARGET_SMALL, TRUE ) ) );		-- identite si rationnels reduits egaux
	      end;
	    end if;
```

**Bloc à remplacer**

```ada
	  end if;
```

**Bloc à insérer à la place**

```ada
(rien)
```


## `expander-expressions-fixes.adb`

### VALEUR_FIXE_STATIQUE

**Ancre**

```ada

			--------------------
  function		VALEUR_FIXE_STATIQUE	( EXP, FIXED_TYPE :TREE )		return TREE
  is			--------------------
	--| Lot 42 : valeur statique reelle (rationnel exact du frontal, LRM 4.9) de EXP, a
	--| materialiser dans le fixe FIXED_TYPE par CODE_STATIC_FIXED_VALUE. TREE_VOID si
```

**Bloc à remplacer**

```ada
	--| FIXED_TYPE n'est pas un fixe, s'il est formel generique (small inconnu), si le
	--| noeud ne porte pas SM_VALUE (classes de GET_STATIC_VALUE du frontal) ou si la
	--| valeur n'est pas un reel.
    VAL		: TREE;
  begin
    if  FIXED_TYPE = TREE_VOID  or else  FULL_TYPE_VIEW( FIXED_TYPE ).TY /= DN_FIXED  then
      return TREE_VOID;
    end if;
    if  CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, FULL_TYPE_VIEW( FIXED_TYPE ) ) )  then
      return TREE_VOID;
    end if;
```

**Bloc à insérer à la place**

```ada
	--| FIXED_TYPE n'est pas un fixe, si le
	--| noeud ne porte pas SM_VALUE (classes de GET_STATIC_VALUE du frontal) ou si la
	--| valeur n'est pas un reel.
    VAL		: TREE;
  begin
    if  FIXED_TYPE = TREE_VOID  or else  FULL_TYPE_VIEW( FIXED_TYPE ).TY /= DN_FIXED  then
      return TREE_VOID;
    end if;
```

### EMIT_ZERO_CHECK

**Ancre**

```ada
        PUT_LINE( tab & "CEQ" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ne_raise_" );
      end if;
    end	EMIT_ZERO_CHECK;

  begin
```

**Bloc à remplacer**

```ada
    if  CODI.IN_GENERIC_BODY
    and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, TARGET_TYPE ) )
    then
      PUT_LINE( "; ANOMALIE F-D : T(X*Y) sur formel generique -- F-4/Q2" );
      raise PROGRAM_ERROR;						-- bruyant, jamais silencieux
    end if;

```

**Bloc à insérer à la place**

```ada
(rien)
```


## `expander-expressions.adb`

### CODE_USED_OBJECT_ID

**Ancre**

```ada
		& INTEGER'IMAGE( DI( CD_LEVEL, ITERATION_ID ) ) & ',' & tab & ITERATION_ID_VARSTR );
      end;

    when DN_ENUMERATION_ID | DN_CHARACTER_ID	=> PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, DEFN ) ) );

    when DN_IN_ID | DN_IN_OUT_ID		=>
```

**Bloc à remplacer**

```ada
      if  not CODI.IN_GENERIC_BODY  then
        LOAD_MEM( DEFN );

      elsif  EXPRESSIONS.IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, DEFN ) ) )  then
        PUT_LINE( tab & "LVA " & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ','
		    & tab & '-' & PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );

        PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );

        if  DEFN.TY = DN_IN_ID  then
	PUT_LINE( tab & "LA ," & tab & '-'
	  & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, DEFN ) ) ) ) & "__inadr_ofs" );
        else
	PUT_LINE( tab & "LA ," & tab & '-'
	  & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, DEFN ) ) ) ) & "__outadr_ofs" );
        end if;
        PUT_LINE( tab & "CALLI" );

        PUT_LINE( tab & "LA " & LEVEL_NUM'IMAGE( CODI.GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
        PUT_LINE( tab & "LA ," & tab & '-'
	& PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, DEFN ) ) ) ) & "__ld_ofs" );
        PUT_LINE( tab & "CALLI" );

      else
        LOAD_MEM( DEFN );
      end if;

    when DN_OUT_ID				=>
			--| Chantier C3 (recensement 28/07, 2 traversees types_decls ;
			--| temoin OUT_RD1) : RELECTURE d'un out apres ecriture, toleree
			--| par le front-end (illegale en Ada 83 strict, LRM 6.2 -- le
			--| corpus en vit).  Protocole n 91/94 : le slot d'un out scalaire
			--| contient l'ADRESSE de la valeur, exactement comme in out --
			--| MEME chemin, LOAD_MEM (qui traite deja CLASS_PARAM_NAME).
      if  not CODI.IN_GENERIC_BODY  then
        LOAD_MEM( DEFN );
      else
	TROU( "CODE_USED_OBJECT_ID lecture d'un OUT en corps generique", DEFN );				--| C3 : zero traversee observee en corps
												--| generique, on ne benit pas (n 122)
      end if;
```

**Bloc à insérer à la place**

```ada
      LOAD_MEM( DEFN );

    when DN_OUT_ID				=>
			--| Chantier C3 (recensement 28/07, 2 traversees types_decls ;
			--| temoin OUT_RD1) : RELECTURE d'un out apres ecriture, toleree
			--| par le front-end (illegale en Ada 83 strict, LRM 6.2 -- le
			--| corpus en vit).  Protocole n 91/94 : le slot d'un out scalaire
			--| contient l'ADRESSE de la valeur, exactement comme in out --
			--| MEME chemin, LOAD_MEM (qui traite deja CLASS_PARAM_NAME).
      LOAD_MEM( DEFN );
```

### IS_GENERIC_FORMAL_TYPE, _OBJECT, _SUBPROGRAM (supprimes)

**Ancre**

```ada
      end;

    end	CODE_COMPOSITE_DATA_ADDRESS;
	---------------------------


```

**Bloc à remplacer**

```ada
			----------------------
  function		IS_GENERIC_FORMAL_TYPE	( TYPE_DEFN : TREE )	return BOOLEAN
  is			----------------------

    REGION_ID	: TREE	:= D( XD_REGION, TYPE_DEFN );

  begin
    if  REGION_ID.TY /= DN_GENERIC_ID  then
      return FALSE;
    end if;
				------------------
				SEARCH_FORMAL_TYPE:
    declare
      G_PARAMS	: SEQ_TYPE	:= LIST( D( SM_GENERIC_PARAM_S, REGION_ID ) );
      G_PARAM	: TREE;
    begin
      while  not IS_EMPTY( G_PARAMS )  loop
        POP( G_PARAMS, G_PARAM );

        if  G_PARAM.TY = DN_TYPE_DECL
        and then  D( AS_SOURCE_NAME, G_PARAM ) = TYPE_DEFN
        then
	return TRUE;
        end if;
      end loop;
    end			SEARCH_FORMAL_TYPE;
			------------------
    return FALSE;

  end	IS_GENERIC_FORMAL_TYPE;
	----------------------


			------------------------
  function		IS_GENERIC_FORMAL_OBJECT	( DEFN : TREE )	return BOOLEAN
  is			------------------------

    REGION_ID	: TREE;

  begin
    if  not (DEFN.TY in CLASS_PARAM_NAME)  then
      return FALSE;
    end if;

    REGION_ID := D( XD_REGION, DEFN );

    if  REGION_ID.TY /= DN_GENERIC_ID  then
      return  FALSE;
    end if;

    declare
      G_PARAMS	: SEQ_TYPE	:= LIST( D( SM_GENERIC_PARAM_S, REGION_ID ) );
      G_PARAM	: TREE;
    begin
      while not IS_EMPTY( G_PARAMS ) loop
        POP( G_PARAMS, G_PARAM );

        if G_PARAM.TY = DN_IN  or else  G_PARAM.TY = DN_IN_OUT  or else  G_PARAM.TY = DN_OUT  then
	declare
	  ID_SEQ  : SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, G_PARAM ) );
	  ID	: TREE;
	begin
	  while  not IS_EMPTY( ID_SEQ )  loop
	    POP( ID_SEQ, ID );

	    if  ID = DEFN  then
	      return  TRUE;
	    end if;
	  end loop;
	end;
        end if;
      end loop;
    end;

    return  FALSE;

  end	IS_GENERIC_FORMAL_OBJECT;
	------------------------


		----------------------------
  function	IS_GENERIC_FORMAL_SUBPROGRAM		( ID : TREE )	return BOOLEAN
  is		----------------------------

     GSEQ		: SEQ_TYPE;
     FORMAL	: TREE;

  begin
    if  not CODI.IN_GENERIC_BODY  or else  CODI.ENCLOSING_GENERIC = TREE_VOID  then
      return  FALSE;
    end if;

    GSEQ := LIST( D( SM_GENERIC_PARAM_S, CODI.ENCLOSING_GENERIC ) );

    while  not IS_EMPTY( GSEQ )  loop
      POP( GSEQ, FORMAL );

      if  FORMAL.TY = DN_SUBPROG_ENTRY_DECL  and then  D( AS_SOURCE_NAME, FORMAL ) = ID  then
        return  TRUE;
      end if;
    end loop;

    return  FALSE;

  end	IS_GENERIC_FORMAL_SUBPROGRAM;
	----------------------------

```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_NUMERIC_LITERAL

**Ancre**

```ada
        LIT_STR		:constant STRING	:= PRINT_NAME( D( LX_NUMREP, NUMERIC_LITERAL ) );
        VALUE		: TREE		:= D( SM_VALUE, NUMERIC_LITERAL );

      begin
        if  NUM_LIT_TYPE.TY = DN_FIXED  then								-- Valeur FIXED limitation temporaire NUMER = 1

```

**Bloc à remplacer**

```ada
	if  CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, NUM_LIT_TYPE ) )  then	-- Passer par le use__info
	  declare
	    TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, NUM_LIT_TYPE );
	    TYPE_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );

	  begin		-- repr = Nv.Ds / (Dv.Ns), Ds et Ns via le use__info (formule unique)
	    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, VALUE ) ) );					-- Nv
	    PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
	    PUT_LINE( tab & "LIQ , -" & TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.DENOM" );			-- Ds
	    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, VALUE ) ) );					-- Dv
	    PUT_LINE( tab & "LA " & IMAGE( GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
	    PUT_LINE( tab & "LIQ , -" & TYPE_STR & "__u_ofs, STANDARD._FIXED_USE_INFO.NUMER" );			-- Ns
	    PUT_LINE( tab & "MUL" );									-- Dv.Ns
	    PUT_LINE( tab & "CVTIX" );
	  end;

	else
	  CODE_STATIC_FIXED_VALUE( VALUE, NUM_LIT_TYPE );							--| lot 42 : calcul exact, formule unique
	end if;
```

**Bloc à insérer à la place**

```ada
	  CODE_STATIC_FIXED_VALUE( VALUE, NUM_LIT_TYPE );							--| lot 42 : calcul exact, formule unique
```

### CODE_VC_ID

**Ancre**

```ada
    end if;

    case VC_TYPE.TY is

    when DN_INTEGER | DN_ACCESS | DN_CONSTRAINED_ACCESS | DN_ENUMERATION | DN_FLOAT | DN_FIXED
    =>
```

**Bloc à remplacer**

```ada
      if  not CODI.IN_GENERIC_BODY  then
        LOAD_MEM( VC_ID );

      elsif  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, VC_TYPE ) )  then

	PUT( tab & "LVA " & IMAGE( VC_LEVEL ) & ',' & tab );
	if  VC_LEVEL /= INTEGER( CUR_LEVEL )
	or else	D( XD_REGION, VC_ID ).TY = DN_PACKAGE_ID
	then
	  REGIONS_PATH( VC_ID );
	end if;
	PUT_LINE( PRINT_NAME( D( LX_SYMREP, VC_ID ) )  & "_disp" );

	-- Piege n 144 (jumeau CODE_VC_ID, temoin FLOAT_IO.GET/MAKE_FLOAT) :
	-- GFP est un PRM du PRO COURANT (propage a chaque appel) et le
	-- symbole GFP_ofs se resout au PRO englobant le plus proche --
	-- niveau GFP_LEVEL. Jamais GENERIC_BASE_LEVEL+1 (faux des
	-- l'imbrication 2 : pseudo-GFP lu dans le frame englobant -> CALLI
	-- dans la pile), jamais CUR_LEVEL (faux dans un bloc declare : le
	-- bloc a un frame mais pas de PRM ; segfault FLOAT_IO.PUT, ROUNDING).
	PUT_LINE( tab & "LA " & IMAGE( CODI.GFP_LEVEL ) & ',' & tab & "-GFP_ofs" );

-- VC = variable ou constante LOCALE du corps partage : son slot porte
	-- la VALEUR (meme situation qu'un parametre in). Adaptateur INADR
	-- (no-op), JAMAIS outadr, qui ajouterait une dereference et lirait la
	-- valeur comme une adresse (segfault FLOAT_IO.PUT, lecture de VAL).
	-- L'ancien test VC_ID.TY = DN_IN_ID, copie du site parametre de
	-- CODE_USED_OBJECT_ID, etait toujours faux ici.
	PUT_LINE( tab & "LA ," & tab & '-' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, VC_ID ) ) ) ) & "__inadr_ofs" );
	PUT_LINE( tab & "CALLI" );

	PUT_LINE( tab & "LA " & IMAGE( CODI.GFP_LEVEL ) & ',' & tab & "-GFP_ofs" );
	PUT_LINE( tab & "LA ," & tab & '-' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, VC_TYPE ) ) )  & "__ld_ofs" );
	PUT_LINE( tab & "CALLI" );

      else
        LOAD_MEM( VC_ID );
      end if;
```

**Bloc à insérer à la place**

```ada
      LOAD_MEM( VC_ID );
```


## `expander-instructions.adb`

### CODE_PROCEDURE_CALL

**Ancre**

```ada
		  LBL		: LABEL_TYPE;							--| cellule __CP<n> ; __CA<n> garde l'adresse de
		end record;									--| l'actuel pour la recopie au retour normal
    COPIES	: array( 1 .. MAX_COPIES ) of T_COPIE;
    NB_COPIES	: NATURAL	:= 0;


```

**Bloc à remplacer**

```ada
		---------------------
    function	IS_IN_CURRENT_GENERIC	( ID : TREE ) return BOOLEAN
    is		---------------------
      REGION : TREE := ID;
    begin
      if  not CODI.IN_GENERIC_BODY  then
        return FALSE;
      end if;

      while  REGION /= TREE_VOID  loop
        if  REGION = CODI.ENCLOSING_GENERIC  then
	return TRUE;
        end if;

        exit when REGION = TREE_VOID;

        REGION := D( XD_REGION, REGION );
      end loop;
      return FALSE;

    end	IS_IN_CURRENT_GENERIC;
	---------------------

		----------------
    function	COPIE_PAR_VALEUR	( FRM, ACT :TREE ) return BOOLEAN
    is		----------------
	-- Formel out / in out scalaire ou d'acces, actuel NOMME dont l'adresse est empilee
	-- par INVERSE_RECURSE_ON_PARAMETERS.  Hors corps generiques (lot ulterieur) ; hors
	-- conversion en actuel (sauf T (V) d'acces, deja ramene a V) ; hors renommage.
      F_TYPE	: TREE;
      DEFN	: TREE;
    begin
      if  CODI.IN_GENERIC_BODY
        or else  ( FRM.TY /= DN_OUT_ID  and then  FRM.TY /= DN_IN_OUT_ID )
      then
        return FALSE;
      end if;
      F_TYPE := CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM ) );
      if  not ( F_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( F_TYPE ) )
        or else  EXPRESSIONS.IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, FRM ) ) )
```

**Bloc à insérer à la place**

```ada
		----------------
    function	COPIE_PAR_VALEUR	( FRM, ACT :TREE ) return BOOLEAN
    is		----------------
	-- Formel out / in out scalaire ou d'acces, actuel NOMME dont l'adresse est empilee
	-- par INVERSE_RECURSE_ON_PARAMETERS.  Hors corps generiques (lot ulterieur) ; hors
	-- conversion en actuel (sauf T (V) d'acces, deja ramene a V) ; hors renommage.
      F_TYPE	: TREE;
      DEFN	: TREE;
    begin
      if  FRM.TY /= DN_OUT_ID  and then  FRM.TY /= DN_IN_OUT_ID  then
        return FALSE;
      end if;
      F_TYPE := CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM ) );
      if  not ( F_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( F_TYPE ) )
```

### CODE_PROCEDURE_CALL : parametre in

**Ancre**

```ada
	        PUT_LINE(  DEFN_STR & "_disp" );
	      end if;
	    end if;

	  elsif  DEFN.TY = DN_IN_ID  then								-- Appel avec un parametre entrant de la procedure englobante

```

**Bloc à remplacer**

```ada
	    if  not CODI.IN_GENERIC_BODY  then
	      LOAD_MEM( DEFN );									-- Parametre entree "normal" hors generique

	    else											-- On fait un appel au sein d'un generique
				-----------------------------
				PARAMETRE_ENTREE_EN_GENERIQUE:
	      declare
	        HAS_GENERIC_TYPE	: BOOLEAN
			:= EXPRESSIONS.IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, DEFN ) ) );

	      begin
	        if  D( XD_REGION, DEFN ).TY /= DN_GENERIC_ID  then						-- Un parametre entree "normal"
		if  HAS_GENERIC_TYPE  then								-- Mais a type generique
		  PUT_LINE( tab & "LVA " & IMAGE( DI( CD_LEVEL, DEFN ) ) & ','
		    & tab & '-' & PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );
		  PUT_LINE( tab & "LA" & LEVEL_NUM'IMAGE( CODI.GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
		  PUT_LINE( tab & "LA ," & tab & '-'
			& PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, DEFN ) ) ) )
			& "__ld_ofs" );
		  PUT_LINE( tab & "CALLI" );

		else										-- Mais a type non generique
		  LOAD_MEM( DEFN );
		end if;

	        else										-- Un objet formel generique en entree
		LOAD_MEM( DEFN );
	        end if;
	      end		PARAMETRE_ENTREE_EN_GENERIQUE;
			-----------------------------
	    end if;
```

**Bloc à insérer à la place**

```ada
	    LOAD_MEM( DEFN );
```

### CODE_PROCEDURE_CALL : appel

**Ancre**

```ada

      end loop;
    end	INVERSE_RECURSE_ON_PARAMETERS;
	-----------------------------

  begin
```

**Bloc à remplacer**

```ada
    if  IS_IN_CURRENT_GENERIC( PROC_ID )  and then  not EXPRESSIONS.IS_GENERIC_FORMAL_SUBPROGRAM( PROC_ID )
    then
      PUT( tab & "LA " & INTEGER'IMAGE( CODI.GFP_LEVEL ) & ',' & tab & "-GFP_ofs" );
      if  CODI.DEBUG  then PUT( tab50 & "; propagation GFP generique" ); end if;
      NEW_LINE;
    end if;

    if not IS_EMPTY( SPEC_PRM_GRP_S ) then
      POP( SPEC_PRM_GRP_S, FRM_PRM_GRP );
      SPEC_PRM_ID_S := LIST( D( AS_SOURCE_NAME_S, FRM_PRM_GRP ) );

      INVERSE_RECURSE_ON_PARAMETERS;

    end if;

    if  EXPRESSIONS.IS_GENERIC_FORMAL_SUBPROGRAM( PROC_ID )  then
      PUT_LINE( tab & "LA " & IMAGE( CODI.GFP_LEVEL ) & "," & tab & "-GFP_ofs" );
      PUT_LINE( tab & "LA ," & tab & "-" & SUB_NAME & "__call_ofs" );
      PUT_LINE( tab & "CALLI" );

    else
      PUT( tab & "CALL" & tab );
      CODI.REGIONS_PATH( PROC_ID );
      PUT_LINE( " ," & SUB_NAME & '_' & LABEL_STR( LBL ) );
    end if;
```

**Bloc à insérer à la place**

```ada
    if not IS_EMPTY( SPEC_PRM_GRP_S ) then
      POP( SPEC_PRM_GRP_S, FRM_PRM_GRP );
      SPEC_PRM_ID_S := LIST( D( AS_SOURCE_NAME_S, FRM_PRM_GRP ) );

      INVERSE_RECURSE_ON_PARAMETERS;

    end if;

    PUT( tab & "CALL" & tab );
    CODI.REGIONS_PATH( PROC_ID );
    PUT_LINE( " ," & SUB_NAME & '_' & LABEL_STR( LBL ) );
```

### CODE_ASSIGN : DESTINATION_USED_OBJECT_ID

**Ancre**

```ada
				--------------------------
				DESTINATION_USED_OBJECT_ID:
        declare
	NAME_TYPE : TREE		:= D( SM_EXP_TYPE, DST_NAME );
	DEFN	: TREE		:= D( SM_DEFN, DST_NAME );

```

**Bloc à remplacer**

```ada
			------------
	function		ST_VIA_CALLI	return BOOLEAN
	is		------------
	    -- Invariant (lot n° 84) : l'adresse destination n'est empilee AVANT
	    -- l'expression source que si STORE_OR_CALLI la consommera par le
	    -- thunk ST -- MEME PREDICAT des deux cotes, sinon adresse orpheline
	    -- sur la pile d'evaluation.
	begin
	  return  CODI.IN_GENERIC_BODY
	    and then  EXPRESSIONS.IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, NAME_TYPE ) )
	    and then  ( DEFN.TY = DN_OUT_ID  or  DEFN.TY = DN_IN_OUT_ID );

	end	ST_VIA_CALLI;
		------------

```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_ASSIGN : ST_VIA_CALLI, STORE_OR_CALLI (supprimes)

**Ancre**

```ada
	    O := D( SM_DEFN, E );
	  end loop;
	  return  T;
	end	SOUS_TYPE_CONTROLE;
		-----------------

```

**Bloc à remplacer**

```ada
			--------------
	procedure		STORE_OR_CALLI
	is		--------------
	    -- Si dans un body generique et parametre out/in_out, utiliser CALLI vers ST
	    -- pour respecter la taille du type actuel. Sinon, store classique.
	    -- Convention: pile = [..., @param_out, valeur]  (valeur en sommet, empilee par l'appelant)
	    -- ST fait SIb -1,0 : POP_RBX (valeur), INDIRECT_BASE_IN_RAX (deref @param → @dest), STORE
	begin
	  if  ST_VIA_CALLI  then
	    declare
	      FORMAL_TYPE_NAME :constant STRING := PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, NAME_TYPE ) ) );
	    begin
	        -- Charger l'adresse de ST via le GFP
	        -- Utiliser le niveau du parametre (= niveau de la procedure, pas du bloc declare)
	      PUT_LINE( tab & "LA " & INTEGER'IMAGE( CODI.GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
	      PUT_LINE( tab & "LA ," & tab & '-' & FORMAL_TYPE_NAME & "__st_ofs" );
	      PUT_LINE( tab & "CALLI" );
	    end;
	  else
	    CODI.STORE( DEFN );
	  end if;
	end	STORE_OR_CALLI;
		--------------

```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_ASSIGN : enumeration

**Ancre**

```ada
	      EXPRESSIONS.CODE_COPIE_TABLEAU( SRC_EXP, NAME_TYPE, DD, DIC );
	    end;
	  end if;


	elsif  NAME_TYPE.TY = DN_ENUMERATION  then							-- OBJET ASSIGNE ENUMERATION (DONT BOOLEAN, CHARACTER)
```

**Bloc à remplacer**

```ada
	  if  ST_VIA_CALLI  then
	    PUT_LINE( tab & "LVA " & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ','
		    & tab & '-' & PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );
	    PUT_LINE( tab & "LA" );
	  end if;
	  EXPRESSIONS.CODE_EXP( SRC_EXP );
	  EXPRESSIONS.CODE_RANGE_CHECK( SOUS_TYPE_CONTROLE );						-- PILIER CHECKS : gamme du sous-type de la vue
	  STORE_OR_CALLI;

	elsif  NAME_TYPE.TY = DN_INTEGER  or  NAME_TYPE.TY = DN_FIXED  or  NAME_TYPE.TY = DN_FLOAT  then		-- OBJET ASSIGNE SCALAIRE

	  if  ST_VIA_CALLI  then

	      PUT_LINE( tab & "LVA " & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ','
		    & tab & '-' & PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );
	      PUT_LINE( tab & "LA" );

	  end if;

	  EXPRESSIONS.CODE_EXP( SRC_EXP );
	  EXPRESSIONS.CODE_RANGE_CHECK( SOUS_TYPE_CONTROLE );						-- PILIER CHECKS : gamme du sous-type de la vue
	  STORE_OR_CALLI;
```

**Bloc à insérer à la place**

```ada
	  EXPRESSIONS.CODE_EXP( SRC_EXP );
	  EXPRESSIONS.CODE_RANGE_CHECK( SOUS_TYPE_CONTROLE );						-- PILIER CHECKS : gamme du sous-type de la vue
	  CODI.STORE( DEFN );

	elsif  NAME_TYPE.TY = DN_INTEGER  or  NAME_TYPE.TY = DN_FIXED  or  NAME_TYPE.TY = DN_FLOAT  then		-- OBJET ASSIGNE SCALAIRE


	  EXPRESSIONS.CODE_EXP( SRC_EXP );
	  EXPRESSIONS.CODE_RANGE_CHECK( SOUS_TYPE_CONTROLE );						-- PILIER CHECKS : gamme du sous-type de la vue
	  CODI.STORE( DEFN );
```

### CODE_ASSIGN : scalaire

**Ancre**

```ada
	    else
	      CODI.LOAD_MEM( DEFN );									-- @variable (adresse du doublet @data @use__info)
	    end if;
	    PUT_LINE( tab & "LA" );									-- @DST (adresse des data)

	    if  ( DEFN.TY = DN_OUT_ID  or else  DEFN.TY = DN_IN_OUT_ID )				--| lot 51 (LRM 5.2, 6.2) : formel d'un
```

**Bloc à remplacer**

```ada
	      and then  CODI.CHECKS_ENABLED  and then  not CODI.IN_GENERIC_BODY			--| record a defauts -- controle si le
```

**Bloc à insérer à la place**

```ada
	      and then  CODI.CHECKS_ENABLED									--| record a defauts -- controle si le
```

### CODE_ASSIGN : formel record, autre scalaire

**Ancre**

```ada
	      EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );
	      PUT_LINE( tab & "BLKMOV" );								-- COPY_BLOCK  @DST LEN @SRC
	    end if;
	  end;

	else											-- AUTRE TYPE SCALAIRE (type formel generique, etc.)
```

**Bloc à remplacer**

```ada
	  if  ST_VIA_CALLI  then
	    PUT_LINE( tab & "LVA " & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' & tab & '-' & PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );
	    PUT_LINE( tab & "LA" );
	  end if;
	  EXPRESSIONS.CODE_EXP( SRC_EXP );

	  -- E-D6 : gamme du FORMEL en corps partage -- bornes via le dictionnaire
	  -- d'instance (GFP), idiome GENERIC_FIRST_LAST verbatim (expressions ~1830).
	  -- Seul site hors CODE_RANGE_CHECK ; AUCUNE elision (note, Q6).
	  if  CODI.CHECKS_ENABLED
	  and then  CODI.IN_GENERIC_BODY
	  and then  EXPRESSIONS.IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, NAME_TYPE ) )
	  then
	    declare
	      LA_GFP	:constant STRING
			 := tab & "LVA" & INTEGER'IMAGE( INTEGER( CODI.GENERIC_BASE_LEVEL ) + 1 )
			  & ',' & tab & "-GFP_ofs";
	      CHN_LID	:constant STRING
			 := tab & "LID , -"
			  & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, NAME_TYPE ) ) )
			  & "__u_ofs, STANDARD._ENUM_USE_INFO";
	    begin
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( LA_GFP );
	      PUT_LINE( CHN_LID & ".FST" );
	      PUT_LINE( tab & "CLT" );
	      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( LA_GFP );
	      PUT_LINE( CHN_LID & ".LST" );
	      PUT_LINE( tab & "CGT" );
	      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	    end;
	  end if;
	  STORE_OR_CALLI;
```

**Bloc à insérer à la place**

```ada
	  EXPRESSIONS.CODE_EXP( SRC_EXP );

	  CODI.STORE( DEFN );
```


## `expander-structures.adb`

### CODE_GENERIC_FRAME_OFFSETS (supprime)

**Ancre**

```ada
    end loop;

  end	CODE_TRANS_WITH_INCLUDES;
	------------------------


```

**Bloc à remplacer**

```ada
		--------------------------
  procedure	CODE_GENERIC_FRAME_OFFSETS ( GENERIC_ID : TREE )
  is		--------------------------
    GPRM_SEQ : SEQ_TYPE := LIST( D( SM_GENERIC_PARAM_S, GENERIC_ID ) );
		---------------
    procedure	INVERSE_RECURSE
    is		---------------
      GPRM	: TREE;

    begin
      POP( GPRM_SEQ, GPRM );
      if  not IS_EMPTY( GPRM_SEQ )  then INVERSE_RECURSE; end if;

      if  GPRM.TY = DN_TYPE_DECL  then
        declare
	GTYPE_ID	 : TREE := D( AS_SOURCE_NAME, GPRM );
	GPRM_NAME  : constant STRING := PRINT_NAME( D( LX_SYMREP, GTYPE_ID ) );
        begin
	PUT_LINE( tab & GPRM_NAME & "__u_ofs = $" );
	PUT_LINE( tab & "rq 1" );

	PUT_LINE( tab & GPRM_NAME & "__ld_ofs = $" );
	PUT_LINE( tab & "rq 1" );

	PUT_LINE( tab & GPRM_NAME & "__st_ofs = $" );
	PUT_LINE( tab & "rq 1" );

	PUT_LINE( tab & GPRM_NAME & "__inadr_ofs = $" );
	PUT_LINE( tab & "rq 1" );

	PUT_LINE( tab & GPRM_NAME & "__outadr_ofs = $" );
	PUT_LINE( tab & "rq 1" );
        end;

      elsif  GPRM.TY = DN_SUBPROG_ENTRY_DECL  then
        declare
	SUBP_ID	: TREE		:= D( AS_SOURCE_NAME, GPRM );
	SUBP_STR  : constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, SUBP_ID ) ) );

        begin
	PUT_LINE( tab & SUBP_STR & "__call_ofs = $" );
	PUT_LINE( tab & "rq 1" );
        end;

      elsif  GPRM.TY = DN_IN  or else  GPRM.TY = DN_IN_OUT  or else  GPRM.TY = DN_OUT  then
        declare
	GOBJ_SEQ  : SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, GPRM ) );
	GOBJ_ID	: TREE;

        begin
	while  not IS_EMPTY( GOBJ_SEQ )  loop
	  POP( GOBJ_SEQ, GOBJ_ID );

	  declare
	    GOBJ_NAME	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, GOBJ_ID ) );
	    GOBJ_TYPE	: TREE		:= D( SM_OBJ_TYPE, GOBJ_ID );
	  begin
	    while  GOBJ_TYPE.TY = DN_PRIVATE  or else  GOBJ_TYPE.TY = DN_L_PRIVATE  loop
	      GOBJ_TYPE := D( SM_TYPE_SPEC, GOBJ_TYPE );
	    end loop;

	    if  GOBJ_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( GOBJ_TYPE )  then
	         -- Objet formel scalaire :
	         -- slot unique X_ofs, utilisé par LVA , -X_ofs
	         --
	         -- Physique attendu côté instance :
	         --     VAR X_disp, q
	         --
	         -- Donc :
	         --     X_ofs = 8  =>  GFP - 8 = X_disp

	      PUT_LINE( tab & GOBJ_NAME & "_ofs = $" );
	      PUT_LINE( tab & "rq 1" );

	    else
	         -- Objet formel composite :
	         -- doublet X_disp / X__u.
	         --
	         -- Physique attendu côté instance :
	         --     VAR X_disp, q
	         --     VAR X__u,   q
	         --     VAR GFP_disp, q
	         --
	         -- Donc :
	         --     X__u_ofs = 8	 => GFP - 8  = X__u
	         --     X_ofs    = 16  => GFP - 16 = X_disp
	         --
	         -- LVA , -X_ofs donne bien l'adresse du doublet.

	      PUT_LINE( tab & GOBJ_NAME & "__u_ofs = $" );
	      PUT_LINE( tab & "rq 1" );

	      PUT_LINE( tab & GOBJ_NAME & "_ofs = $" );
	      PUT_LINE( tab & "rq 1" );
	    end if;
	  end;
	end loop;
        end;

      else
        CODI.TROU( "CODE_GENERIC_FRAME_OFFSETS parametre generique", GPRM );					--| vague 4, HORS LISTE : un formel non couvert
      end if;

    end	INVERSE_RECURSE;
	---------------
  begin
    if  not IS_EMPTY( GPRM_SEQ )  then
      PUT_LINE( "virtual at 8" );
      INVERSE_RECURSE;
      PUT_LINE( "end virtual" );
    end if;

  end	CODE_GENERIC_FRAME_OFFSETS;
	--------------------------


```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_SUBPROGRAM_BODY

**Ancre**

```ada
    SUB_NAME		:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, SOURCE_NAME ) ) );
    DECL_ID		: TREE		:= D( SM_FIRST, SOURCE_NAME );
    SAVE_ENCLOSING		: TREE		:= ENCLOSING_BODY;
    SAVE_NO_SUB_PARAM	: BOOLEAN		:= CODI.NO_SUBP_PARAMS;
    SUB_BODY		: TREE		:= D( AS_BODY, SUBPROGRAM_BODY );

```

**Bloc à remplacer**

```ada
    SAVE_IN_GENERIC_BODY	: BOOLEAN		:= CODI.IN_GENERIC_BODY;
    SAVE_ENCLOSING_GENERIC	: TREE		:= CODI.ENCLOSING_GENERIC;
    SAVE_GENERIC_BASE_LEVEL	: LEVEL_NUM	:= CODI.GENERIC_BASE_LEVEL;
    SAVE_GFP_LEVEL		: LEVEL_NUM	:= CODI.GFP_LEVEL;
    SAVE_GOTO_BASE		: GOTO_LBL_IDX	:= CODI.GOTO_BODY_BASE;
    SAVE_GOTO_TOP		: GOTO_LBL_IDX	:= CODI.GOTO_LBL_TOP;
    SAVE_GOTO_PEND_BASE	: GOTO_LBL_IDX	:= CODI.GOTO_PEND_BASE;
    SAVE_GOTO_PEND_TOP	: GOTO_LBL_IDX	:= CODI.GOTO_PEND_TOP;

  begin
    if  DECL_ID.TY = DN_GENERIC_ID  then
      CODI.NOTER_CORPS_GENERIQUE( DECL_ID );								--| lot 65 : point d'elaboration du corps (LRM 3.9)
    end if;
    if  DECL_ID.TY = DN_GENERIC_ID  and then  not CODI.IN_GENERIC_BODY
      and then  ( CODI.EST_GENERIQUE_LOCAL( DECL_ID )  or else  CODI.EST_GENERIQUE_DE_BIBLIOTHEQUE( DECL_ID ) )	--| lot 68
    then
      if  CODI.EST_GENERIQUE_DE_BIBLIOTHEQUE( DECL_ID )  then
        DEFINIR_UNITE_SANS_CODE( DECL_ID );
      end if;
      return;											--| lot 64 : seules ses instances copiees sont codees
    end if;

    INC_LEVEL;
    CODI.GFP_LEVEL := CODI.CUR_LEVEL;									-- ce PRO porte le PRM GFP_ofs vu par ses blocs
    CODI.GOTO_BODY_BASE := CODI.GOTO_LBL_TOP;								-- ouvrir le perimetre goto de CE corps
    CODI.GOTO_PEND_BASE := CODI.GOTO_PEND_TOP;
    if  DECL_ID.TY /= DN_GENERIC_ID  then
      if  DECL_ID = SOURCE_NAME  then									-- PREMIERE DEFINITION PAS DE SPEC DEJA ETIQUETEE
        LBL := NEW_LABEL;
        DI( CD_LEVEL, SOURCE_NAME, INTEGER( CODI.CUR_LEVEL ) );
        DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );

      else
        LBL := LABEL_TYPE( DI( CD_LABEL, DECL_ID ) );
        DI( CD_LEVEL, SOURCE_NAME, DI( CD_LEVEL, DECL_ID ) );
        DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );

      end if;

    else
      LBL := NEW_LABEL;
      DI( CD_LEVEL, SOURCE_NAME, INTEGER( CODI.CUR_LEVEL ) );
      DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );
      DB( CD_COMPILED, SOURCE_NAME, TRUE );
      CODI.IN_GENERIC_BODY := TRUE;
      CODI.ENCLOSING_GENERIC := DECL_ID;
      CODI.GENERIC_BASE_LEVEL := CODI.CUR_LEVEL - 1;
```

**Bloc à insérer à la place**

```ada
    SAVE_GOTO_BASE		: GOTO_LBL_IDX	:= CODI.GOTO_BODY_BASE;
    SAVE_GOTO_TOP		: GOTO_LBL_IDX	:= CODI.GOTO_LBL_TOP;
    SAVE_GOTO_PEND_BASE	: GOTO_LBL_IDX	:= CODI.GOTO_PEND_BASE;
    SAVE_GOTO_PEND_TOP	: GOTO_LBL_IDX	:= CODI.GOTO_PEND_TOP;

  begin
    if  DECL_ID.TY = DN_GENERIC_ID  then
      CODI.NOTER_CORPS_GENERIQUE( DECL_ID );								--| lot 65 : point d'elaboration du corps (LRM 3.9)
      DEFINIR_UNITE_SANS_CODE( DECL_ID );								--| lot 70 : un corps generique n'est jamais
      return;											--| code, seules ses instances (copies)
    end if;

    INC_LEVEL;
    CODI.GOTO_BODY_BASE := CODI.GOTO_LBL_TOP;								-- ouvrir le perimetre goto de CE corps
    CODI.GOTO_PEND_BASE := CODI.GOTO_PEND_TOP;
    if  DECL_ID = SOURCE_NAME  then									-- PREMIERE DEFINITION PAS DE SPEC DEJA ETIQUETEE
      LBL := NEW_LABEL;
      DI( CD_LEVEL, SOURCE_NAME, INTEGER( CODI.CUR_LEVEL ) );
      DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );

    else
      LBL := LABEL_TYPE( DI( CD_LABEL, DECL_ID ) );
      DI( CD_LEVEL, SOURCE_NAME, DI( CD_LEVEL, DECL_ID ) );
      DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );
```

### CODE_SUBPROGRAM_BODY

**Ancre**

```ada
      NEW_LINE;
      if  CODI.GENERATE_BINARY_MAP  then
        PUT_LINE( " hexa_show '" & SUB_NAME & '_' & LABEL_STR( LBL ) & " ', $" );
      end if;


```

**Bloc à remplacer**

```ada
      if DECL_ID.TY = DN_GENERIC_ID then
        CODE_GENERIC_FRAME_OFFSETS( DECL_ID );
      end if;

```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_SUBPROGRAM_BODY

**Ancre**

```ada

    CODI.GOTO_CHECK_BODY_END;										-- ceinture : raccord jamais resolu
    CODI.GOTO_LBL_TOP    := SAVE_GOTO_TOP;								-- refermer le perimetre goto de ce corps
    CODI.GOTO_BODY_BASE  := SAVE_GOTO_BASE;
    CODI.GOTO_PEND_TOP   := SAVE_GOTO_PEND_TOP;
    CODI.GOTO_PEND_BASE  := SAVE_GOTO_PEND_BASE;
```

**Bloc à remplacer**

```ada
    CODI.IN_GENERIC_BODY    := SAVE_IN_GENERIC_BODY;
    CODI.ENCLOSING_GENERIC  := SAVE_ENCLOSING_GENERIC;
    CODI.GENERIC_BASE_LEVEL := SAVE_GENERIC_BASE_LEVEL;
    CODI.GFP_LEVEL          := SAVE_GFP_LEVEL;
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_PACKAGE_BODY

**Ancre**

```ada
    PACK_DEF	: TREE		:= D( SM_FIRST, PACK_ID );
    PACK_BODY	: TREE		:= D( AS_BODY, PACKAGE_BODY );
    CAS_NORMAL	: BOOLEAN		:= PACK_NAME /= "STANDARD" and PACK_NAME /= "_STANDRD";
  begin
    if  PACK_DEF.TY = DN_GENERIC_ID  then
      CODI.NOTER_CORPS_GENERIQUE( PACK_DEF );								--| lot 65 : point d'elaboration du corps (LRM 3.9)
```

**Bloc à remplacer**

```ada
    end if;
    if  PACK_DEF.TY = DN_GENERIC_ID  and then  not CODI.IN_GENERIC_BODY
      and then  ( CODI.EST_GENERIQUE_LOCAL( PACK_DEF )  or else  CODI.EST_GENERIQUE_DE_BIBLIOTHEQUE( PACK_DEF ) )	--| lot 68
    then
      if  CODI.EST_GENERIQUE_DE_BIBLIOTHEQUE( PACK_DEF )  then
        DEFINIR_UNITE_SANS_CODE( PACK_DEF );
      end if;
      return;											--| lot 65 : seules ses instances copiees sont codees
    end if;

    if  PACK_DEF.TY = DN_GENERIC_ID  then
      declare
        SAVE_GENERIC_LEVEL	:LEVEL_NUM	:= CODI.GENERIC_BASE_LEVEL;
        SAVE_GFP_LEVEL	:LEVEL_NUM	:= CODI.GFP_LEVEL;
      begin
      CODI.GENERIC_BASE_LEVEL := CUR_LEVEL;
      CODI.GFP_LEVEL := CUR_LEVEL;									-- code d'elaboration du corps : meme niveau qu'avant (CUR_LEVEL)

      CODI.IN_GENERIC_BODY := TRUE;
      CODI.ENCLOSING_GENERIC := PACK_DEF;
      PUT_LINE( PACK_NAME & " = " & "'" & PACK_NAME & "'" );
      PUT( "namespace " & PACK_NAME );
      if  CODI.DEBUG  then NEW_LINE; PUT( tab50 & ";---------- GENERIC PACKAGE ----------" ); NEW_LINE; end if;
      NEW_LINE;
      if  CODI.GENERATE_BINARY_MAP  then
        PUT_LINE( " hexa_show '" & PACK_NAME & " body ', $" );
      end if;

      PUT_LINE( "PRMS" );

      declare
        GPRM_SEQ	: SEQ_TYPE	:= LIST( D( SM_GENERIC_PARAM_S, PACK_DEF ) );
        GPRM	: TREE;
      begin
        while  not IS_EMPTY( GPRM_SEQ )  loop
	POP( GPRM_SEQ, GPRM );

	if  GPRM.TY = DN_TYPE_DECL  then
	  declare
	    GTYPE_ID	: TREE		:= D( AS_SOURCE_NAME, GPRM );
	    GPRM_NAME	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, GTYPE_ID ) );
	    GTYPE_DEF	: TREE		:= D( AS_TYPE_DEF, GPRM );
	  begin
	    PUT_LINE( tab & "PRM " & GPRM_NAME & "__u_ofs" );
	    PUT_LINE( tab & "PRM " & GPRM_NAME & "__ld_ofs" );
	    PUT_LINE( tab & "PRM " & GPRM_NAME & "__st_ofs" );
	    PUT_LINE( tab & "PRM " & GPRM_NAME & "__inadr_ofs" );
	    PUT_LINE( tab & "PRM " & GPRM_NAME & "__outadr_ofs" );
	  end;

	elsif  GPRM.TY = DN_SUBPROG_ENTRY_DECL  then
	declare
	  SUBP_ID		: TREE		:= D( AS_SOURCE_NAME, GPRM );
	  SUBP_STR	: constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, SUBP_ID ) ) );

	begin
	  PUT_LINE( tab & "PRM " & SUBP_STR & "__call_ofs" );
	end;

	end if;
        end loop;
      end;

      PUT_LINE( "endPRMS" );

      if  CODI.DEBUG  then NEW_LINE; PUT( tab50 & ";---------- GENERIC PACKAGE SPEC OF BODY ----------" );
        NEW_LINE; end if;
      NEW_LINE;
      DECLARATIONS.CODE_PACKAGE_SPEC( D( SM_SPEC, PACK_ID ) );						-- POUR LES EMPLACEMENTS DES VARS DE SPEC DE GENERIQUE

      ENCLOSING_BODY := PACKAGE_BODY;
      if  CODI.DEBUG  then NEW_LINE; PUT( tab50 & ";---------- GENERIC PACKAGE BODY ----------" ); NEW_LINE; end if;
      NEW_LINE;
      CODE_BLOCK_BODY( PACK_BODY, IS_PACK_BODY=> TRUE );							-- POUR LES VARS ET LES SUBS DU CORPS DE GENERIQUE

      PUT( "end namespace " );
      if  CODI.DEBUG  then
        PUT( tab50 & ";---------- end generic package BDY " & PACK_NAME );
      end if;
      NEW_LINE;
      CODI.IN_GENERIC_BODY := FALSE;
      CODI.GENERIC_BASE_LEVEL := SAVE_GENERIC_LEVEL;
      CODI.GFP_LEVEL := SAVE_GFP_LEVEL;
      end;
    else

      if  PACK_BODY.TY = DN_STUB  then
        declare
	UNIT_FILE_NAME	:constant STRING	:= PRINT_NAME( D( XD_LIB_NAME, THE_COMPILATION_UNIT ) );
	FULL_UNIT_NAME	:constant STRING	:= UNIT_FILE_NAME( UNIT_FILE_NAME'FIRST .. UNIT_FILE_NAME'LAST-4 )
						& '-' & PACK_NAME & ".FINC";
        begin
	PUT_LINE( "include '" & FULL_UNIT_NAME & ''' );
	if  CODI.GENERATE_BINARY_MAP  then
	  PUT_LINE( "display 'including sub unit " & FULL_UNIT_NAME & ''' & ", 10" );
	end if;
        end;

      else
        if  CAS_NORMAL  then
	PUT_LINE( PACK_NAME & " = " & "'" & PACK_NAME & "'" );
	PUT( "namespace " & PACK_NAME );
	if  CODI.DEBUG  then PUT( tab50 & ";---------- PACKAGE (BDY)" ); end if;
	NEW_LINE;
        end if;

--  Si la spec du package a déjà été émise par CODE_PACKAGE_DECL
--  dans la même unité / le même bloc, ne pas la réémettre dans le body.
--  Le body ne doit coder ici que ses déclarations propres.
        if  D( SM_UNIT_DESC, D( SM_FIRST, PACK_ID ) ).TY /= DN_INSTANTIATION				--| lot 69 : le corps copie du .BDY d'un
	and then  ( not DB( CD_COMPILED, D( SM_FIRST, PACK_ID ) )						--| generique de bibliotheque garde la region
	or else D( XD_REGION, PACK_ID ) = TREE_VOID							-- STANDARD
	or else  PRINT_NAME( D( LX_SYMREP, D( XD_REGION, PACK_ID ) ) ) = "STANDARD" )			-- Package librairie
        then
	PUT( "elab_spec:" );
	if  CODI.DEBUG  then PUT_LINE( tab50 & ";    SPEC ELAB" ); end if;
	NEW_LINE;

	DECLARATIONS.CODE_PACKAGE_SPEC( D( SM_SPEC, PACK_ID ) );
	DB( CD_COMPILED, PACK_ID, TRUE );
        end if;
        ENCLOSING_BODY := PACKAGE_BODY;
        CODE_BLOCK_BODY( PACK_BODY, IS_PACK_BODY=> TRUE );

        if  CAS_NORMAL  then
	PUT( "end namespace " );
	if  CODI.DEBUG
	then  PUT_LINE( tab50 & ";---------- end package BDY " & PACK_NAME );
	end if;
        end if;
        NEW_LINE;
      end if;

```

**Bloc à insérer à la place**

```ada
      DEFINIR_UNITE_SANS_CODE( PACK_DEF );								--| lot 70 : un corps generique n'est jamais
      return;											--| code, seules ses instances (copies)
    end if;

    if  PACK_BODY.TY = DN_STUB  then
      declare
	UNIT_FILE_NAME	:constant STRING	:= PRINT_NAME( D( XD_LIB_NAME, THE_COMPILATION_UNIT ) );
	FULL_UNIT_NAME	:constant STRING	:= UNIT_FILE_NAME( UNIT_FILE_NAME'FIRST .. UNIT_FILE_NAME'LAST-4 )
						& '-' & PACK_NAME & ".FINC";
      begin
	PUT_LINE( "include '" & FULL_UNIT_NAME & ''' );
	if  CODI.GENERATE_BINARY_MAP  then
	  PUT_LINE( "display 'including sub unit " & FULL_UNIT_NAME & ''' & ", 10" );
	end if;
      end;

    else
      if  CAS_NORMAL  then
	PUT_LINE( PACK_NAME & " = " & "'" & PACK_NAME & "'" );
	PUT( "namespace " & PACK_NAME );
	if  CODI.DEBUG  then PUT( tab50 & ";---------- PACKAGE (BDY)" ); end if;
	NEW_LINE;
      end if;

--  Si la spec du package a déjà été émise par CODE_PACKAGE_DECL
--  dans la même unité / le même bloc, ne pas la réémettre dans le body.
--  Le body ne doit coder ici que ses déclarations propres.
      if  D( SM_UNIT_DESC, D( SM_FIRST, PACK_ID ) ).TY /= DN_INSTANTIATION				--| lot 69 : le corps copie du .BDY d'un
	and then  ( not DB( CD_COMPILED, D( SM_FIRST, PACK_ID ) )						--| generique de bibliotheque garde la region
	or else D( XD_REGION, PACK_ID ) = TREE_VOID							-- STANDARD
	or else  PRINT_NAME( D( LX_SYMREP, D( XD_REGION, PACK_ID ) ) ) = "STANDARD" )			-- Package librairie
      then
	PUT( "elab_spec:" );
	if  CODI.DEBUG  then PUT_LINE( tab50 & ";    SPEC ELAB" ); end if;
	NEW_LINE;

	DECLARATIONS.CODE_PACKAGE_SPEC( D( SM_SPEC, PACK_ID ) );
	DB( CD_COMPILED, PACK_ID, TRUE );
      end if;
      ENCLOSING_BODY := PACKAGE_BODY;
      CODE_BLOCK_BODY( PACK_BODY, IS_PACK_BODY=> TRUE );

      if  CAS_NORMAL  then
	PUT( "end namespace " );
	if  CODI.DEBUG
	then  PUT_LINE( tab50 & ";---------- end package BDY " & PACK_NAME );
	end if;
      end if;
      NEW_LINE;
```


## `expander-utils.adb`

### table des actuels generiques (supprimee)

**Ancre**

```ada
  MAX_PARTAGES		: constant	:= 1024;									--| lot 66 : cf. NOTER_NIVEAU_SOUS_TYPE
  PARTAGES_ID		: array( 1 .. MAX_PARTAGES ) of TREE;
  PARTAGES_NIVEAU		: array( 1 .. MAX_PARTAGES ) of INTEGER;
  NB_PARTAGES		: NATURAL	:= 0;


```

**Bloc à remplacer**

```ada
			-- GENERIC ACTUALS MANAGEMENT

  MAX_FORMAL_NAME_LEN	: constant	:= 32;

  GA_NAME		: array( 1 .. MAX_GENERIC_FORMALS ) of STRING( 1 .. MAX_FORMAL_NAME_LEN );
  GA_LEN		: array( 1 .. MAX_GENERIC_FORMALS ) of NATURAL;
  GA_ACTUAL	: array( 1 .. MAX_GENERIC_FORMALS ) of TREE;
  GA_COUNT	: NATURAL := 0;


```

**Bloc à insérer à la place**

```ada
(rien)
```

### LOAD_MEM

**Ancre**

```ada

			--^^^^^^^^--
  procedure		  LOAD_MEM			( DEFN :TREE )
  is			------------

  begin
```

**Bloc à remplacer**

```ada
    if  CODI.IN_GENERIC_BODY
        and then  DEFN.TY in CLASS_PARAM_NAME
        and then  EXPRESSIONS.IS_GENERIC_FORMAL_OBJECT( DEFN )  then
      declare
        DEFN_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );
        OBJ_TYPE		: TREE		:= D( SM_OBJ_TYPE, DEFN );
        HAS_GENERIC_TYPE	: BOOLEAN
			:= EXPRESSIONS.IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, OBJ_TYPE ) );
      begin

        if  HAS_GENERIC_TYPE  then
	PUT_LINE( tab & "LA " & IMAGE( CODI.GENERIC_BASE_LEVEL + 1 ) & "," & tab & "-GFP_ofs" );
	PUT_LINE( tab & "LVA ," & tab & "-" & DEFN_STR & "_ofs" );

	PUT_LINE( tab & "LA" & LEVEL_NUM'IMAGE( CODI.GENERIC_BASE_LEVEL+1 ) & ',' & tab & "-GFP_ofs" );
	PUT_LINE( tab & "LA ," & tab & '-'
			& PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, DEFN ) ) ) )
			& "__ld_ofs" );
	PUT_LINE( tab & "CALLI" );

        else
	OBJ_TYPE := FULL_TYPE_VIEW( OBJ_TYPE );								--| vue pleine (prive derive hors paquetage : SM_DERIVED)

	PUT_LINE( tab & "LA " & IMAGE( CODI.GENERIC_BASE_LEVEL + 1 ) & "," & tab & "-GFP_ofs" );

	if  OBJ_TYPE.TY in CLASS_SCALAR  or else  EST_ACCES( OBJ_TYPE )  then
	  PUT_LINE( tab & OPER_LOAD_STR( OBJ_TYPE ) & " ," & tab & "-" & DEFN_STR & "_ofs" );

	else
	  PUT_LINE( tab & "LVA ," & tab & "-" & DEFN_STR & "_ofs" );
	end if;
        end if;
        return;
      end;
    end if;

```

**Bloc à insérer à la place**

```ada
(rien)
```

### SET_GENERIC_ACTUAL_TYPE, GENERIC_ACTUAL_TYPE_OF, CLEAR_GENERIC_ACTUAL_TYPES (supprimes)

**Ancre**

```ada
    return  DEFN;

  end	ORIGINE_EGALITE;
	---------------


```

**Bloc à remplacer**

```ada
			--^^^^^^^^^^^^^^^^^^^^^^^--
  procedure		  SET_GENERIC_ACTUAL_TYPE	( FORMAL_NAME : STRING; ACTUAL_SPEC :TREE )
  is			---------------------------
  begin
    if  CODI.DEBUG  then
      PUT_LINE( "; F4A SET  cle=" & FORMAL_NAME & "  actuel=" & NODE_NAME'IMAGE( ACTUAL_SPEC.TY ) );
    end if;

    if  GA_COUNT = MAX_GENERIC_FORMALS  or else  FORMAL_NAME'LENGTH > MAX_FORMAL_NAME_LEN  then
      PUT_LINE( "; ANOMALIE SET_GENERIC_ACTUAL_TYPE : table pleine ou nom trop long" );
      raise PROGRAM_ERROR;
    end if;
    GA_COUNT := GA_COUNT + 1;
    GA_NAME( GA_COUNT )( 1 .. FORMAL_NAME'LENGTH ) := FORMAL_NAME;
    GA_LEN(  GA_COUNT ) := FORMAL_NAME'LENGTH;
    GA_ACTUAL( GA_COUNT ) := ACTUAL_SPEC;

  end	SET_GENERIC_ACTUAL_TYPE;
	-----------------------


			--^^^^^^^^^^^^^^^^^^^^^^--
  function		  GENERIC_ACTUAL_TYPE_OF	( FORMAL_NAME : STRING ) return TREE
  is			--------------------------
  begin

   for  I  in  1 .. GA_COUNT  loop
      if  GA_LEN( I ) = FORMAL_NAME'LENGTH
      and then  GA_NAME( I )( 1 .. GA_LEN( I ) ) = FORMAL_NAME
      then
        return GA_ACTUAL( I );
      end if;
    end loop;    return TREE_VOID;

  end	GENERIC_ACTUAL_TYPE_OF;
	----------------------


			--^^^^^^^^^^^^^^^^^^^^^^^^^^--
  procedure		  CLEAR_GENERIC_ACTUAL_TYPES
  is			------------------------------
  begin
    GA_COUNT := 0;

  end	CLEAR_GENERIC_ACTUAL_TYPES;
	--------------------------


```

**Bloc à insérer à la place**

```ada
(rien)
```

### EST_GENERIQUE_DE_BIBLIOTHEQUE

**Ancre**

```ada
      return  R.TY = DN_PACKAGE_ID  and then  PRINT_NAME( D( LX_SYMREP, R ) ) = "STANDARD";
    end	EST_STANDARD;

  begin
    return  ( EST_STANDARD( REGION )
	or else  ( REGION.TY = DN_PACKAGE_ID  and then  EST_STANDARD( D( XD_REGION, REGION ) ) ) )
```

**Bloc à remplacer**

```ada
      and then  NOM /= "ENUMERATION_IO"								--| lot 69 : modele partage (GFP)
```

**Bloc à insérer à la place**

```ada
(rien)
```


## `expander.adb`

### CODI : gestion des generiques

**Ancre**

```ada

    type LOOP_CODE			is (DEC, GT, INC, LT);

    OUTPUT_CODE			: BOOLEAN			:= TRUE;					-- Dans le traitement de spécif on désactive le codage


```

**Bloc à remplacer**

```ada
			-- GENERICS MANAGEMENT

    IN_GENERIC_INSTANTIATION		: BOOLEAN			:= FALSE;					-- Traitement special pour les spec d instantiation
    INSTANTIATION_MODEL_NAME		: TREE;
    GENERIC_MODEL_DECL_SEQ		: SEQ_TYPE;
    IN_GENERIC_BODY			: BOOLEAN			:= FALSE;					-- Traitement special pour les corps de generique
    ENCLOSING_GENERIC		: TREE;
    GENERIC_BASE_LEVEL		: LEVEL_NUM		:= 0;
    MAX_GENERIC_FORMALS		: constant		:= 8;

    IN_SPEC_UNIT			: BOOLEAN			:= FALSE;

    CUR_LEVEL			: LEVEL_NUM;							--| NIVEAU D'IMBRICATION COURANT
    GFP_LEVEL			: LEVEL_NUM		:= 0;					--| NIVEAU DU PRO (ou corps de package generique) ENGLOBANT :
												--| frame porteur du PRM GFP_ofs (piege n 144). Pose par
												--| CODE_SUBPROGRAM_BODY / CODE_PACKAGE_BODY, JAMAIS par
												--| CODE_BLOCK : un bloc declare a son frame mais pas de PRM.
```

**Bloc à insérer à la place**

```ada
			-- GENERICS MANAGEMENT : lot 70, plus de modele partage (instances copiees)

    IN_SPEC_UNIT			: BOOLEAN			:= FALSE;

    CUR_LEVEL			: LEVEL_NUM;							--| NIVEAU D'IMBRICATION COURANT
```

### CODI : table des actuels (supprimee)

**Ancre**

```ada
    procedure LOAD_MEM		( DEFN :TREE );
    procedure STORE			( DEST_DEFN :TREE );

    function  SUBPROGRAM_ORIGIN	( DEFN :TREE )			return TREE;
    function  ORIGINE_EGALITE		( DEFN :TREE )			return TREE;			-- "/=" implicite -> origine de son "="

```

**Bloc à remplacer**

```ada
    procedure SET_GENERIC_ACTUAL_TYPE	( FORMAL_NAME : STRING; ACTUAL_SPEC : TREE );
    function  GENERIC_ACTUAL_TYPE_OF	( FORMAL_NAME : STRING )		return TREE;			-- TREE_VOID si absent
    procedure CLEAR_GENERIC_ACTUAL_TYPES;

```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODI : IS_GENERIC_FORMAL_* (supprimes)

**Ancre**

```ada
    procedure CODE_INFO_COMPOSANT		( E :TREE;  ANON :STRING );					--| lot 58 : pile -> @info elaboree d'un composant tableau
    function  INFO_COMPOSANT_DISPONIBLE	( E :TREE )			return BOOLEAN;			--| lot 58 : CODE_INFO_COMPOSANT sans refus
    procedure CODE_ARRAY_OPERAND		( E :TREE; ANON :STRING; CONTEXT_TYPE :TREE;
					  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE );			--| LRM 4.3.2 : CONTEXT_TYPE contraint fournit les bornes
    procedure CONTROLE_CONVERSION_TABLEAU	( SRC_EXP, SRC_TYPE, TARGET_TYPE :TREE;
					  DOUBLET_GARANTI :BOOLEAN := FALSE );				--| LRM 4.6 ; lot 41 : return (LRM 5.8)
```

**Bloc à remplacer**

```ada
    function  IS_GENERIC_FORMAL_TYPE		( TYPE_DEFN	:TREE )		return BOOLEAN;
    function  IS_GENERIC_FORMAL_OBJECT		( DEFN		:TREE )		return BOOLEAN;
    function  IS_GENERIC_FORMAL_SUBPROGRAM	( ID		:TREE )		return BOOLEAN;
```

**Bloc à insérer à la place**

```ada
(rien)
```


## `idl-sem_phase-gen_subs.adb`

### GENERIQUE_DE_BIBLIOTHEQUE

**Ancre**

```ada
      return  R.TY = DN_PACKAGE_ID  and then  PRINT_NAME( D( LX_SYMREP, R ) ) = "STANDARD";
    end	EST_STANDARD;

  begin
    return  ( EST_STANDARD( REGION )
	or else  ( REGION.TY = DN_PACKAGE_ID  and then  EST_STANDARD( D( XD_REGION, REGION ) ) ) )
```

**Bloc à remplacer**

```ada
      and then  NOM /= "ENUMERATION_IO"								--| LOT 69 : modele partage (GFP)
```

**Bloc à insérer à la place**

```ada
(rien)
```

### EXIGE_UN_CORPS, SIGNALER_CORPS_ABSENTS (nouveaux)

**Ancre**

```ada
    end if;

  end	COPIER_CORPS_GENERIQUE;
	--==================--


```

**Bloc à insérer après l'ancre**

```ada

			--------------
	function		EXIGE_UN_CORPS		( GENERIC_ID :TREE ) return BOOLEAN
  is
--|	LOT 70 : UN SOUS-PROGRAMME GENERIQUE A TOUJOURS UN CORPS ; UN PAQUETAGE GENERIQUE EN DEMANDE UN S'IL DECLARE UN
--|	SOUS-PROGRAMME (NI RENOMME NI INSTANCE), UNE TACHE, UN GENERIQUE, OU UN PAQUETAGE QUI EN DEMANDE UN (LRM 7.1)
    SPEC		: constant TREE	:= D( SM_SPEC, GENERIC_ID );

    function	DECLS_EXIGENT	( DECL_S :TREE ) return BOOLEAN
    is
      RESTE	: SEQ_TYPE;
      DECL	: TREE;
    begin
      if DECL_S.TY /= DN_DECL_S then
        return FALSE;
      end if;
      RESTE := LIST( DECL_S );
      while not IS_EMPTY( RESTE ) loop
        POP( RESTE, DECL );
        case DECL.TY is
        when DN_SUBPROG_ENTRY_DECL =>
	if D( AS_UNIT_KIND, DECL ).TY not in CLASS_RENAME_INSTANT then
	  return TRUE;
	end if;
        when DN_TASK_DECL | DN_GENERIC_DECL =>
	return TRUE;
        when DN_PACKAGE_DECL =>
	if D( AS_UNIT_KIND, DECL ).TY not in CLASS_RENAME_INSTANT
	  and then D( AS_HEADER, DECL ).TY = DN_PACKAGE_SPEC
	  and then ( DECLS_EXIGENT( D( AS_DECL_S1, D( AS_HEADER, DECL ) ) )
		   or else DECLS_EXIGENT( D( AS_DECL_S2, D( AS_HEADER, DECL ) ) ) )
	then
	  return TRUE;
	end if;
        when others =>
	null;
        end case;
      end loop;
      return FALSE;
    end	DECLS_EXIGENT;

  begin
    if SPEC.TY /= DN_PACKAGE_SPEC then
      return TRUE;
    end if;
    return DECLS_EXIGENT( D( AS_DECL_S1, SPEC ) ) or else DECLS_EXIGENT( D( AS_DECL_S2, SPEC ) );

  end	EXIGE_UN_CORPS;
	--------------



			--==================--
	procedure		SIGNALER_CORPS_ABSENTS
  is
--|	LOT 70 (TEMPS 2C, PLUS DE MODELE PARTAGE) : TOUTE INSTANCE EST UNE COPIE DU CORPS GENERIQUE.  UNE INSTANCIATION
--|	ENCORE EN ATTENTE A LA FIN DE LA COMPILATION N'A PAS DE CORPS A COPIER : CORPS NON ENCORE COMPILE, OU HORS DE
--|	PORTEE DE LA COPIE (GENERIQUE IMBRIQUE DANS UNE INSTANCE, SOUS-UNITE) : REFUS, COMME LE PERMET LE LRM 10.3.
--|	RESTENT HORS DU REFUS : UNE INSTANCIATION MODELE D'UN CORPS GENERIQUE, UNCHECKED_CONVERSION ET
--|	UNCHECKED_DEALLOCATION (INTRINSEQUES DE L'EXPANSEUR), UN PAQUETAGE GENERIQUE QUI N'EXIGE PAS DE CORPS.
    COUR		: ACCES_ATTENTE	:= ATTENTES;
  begin
    while COUR /= null loop
      declare
        NOM	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, COUR.GENERIQUE ) );
      begin
        if not DANS_UN_CORPS_GENERIQUE( COUR.UNIT_ID )
	and then NOM /= "UNCHECKED_CONVERSION" and then NOM /= "UNCHECKED_DEALLOCATION"
	and then EXIGE_UN_CORPS( COUR.GENERIQUE )
        then
	ERROR( D( LX_SRCPOS, COUR.UNIT_ID ), "CORPS DU GENERIQUE " & NOM
					   & " NON DISPONIBLE POUR L'INSTANCIER (LRM 10.3)" );
        end if;
      end;
      COUR := COUR.SUIVANTE;
    end loop;
    ATTENTES := null;

  end	SIGNALER_CORPS_ABSENTS;
	--==================--


```


## `idl-sem_phase-instant.adb`

### WALK_INSTANTIATION

**Ancre**

```ada
      DI (XD_LEX_LEVEL, UNIT_DEF, 0);

		    -- RESOLVE FORMAL PARAMETERS
      RESOLVE_GENERIC_FORMALS (NODE_HASH, D (SM_GENERIC_PARAM_S, GENERIC_ID), GEN_ASSOC_S, NEW_DECL_S, H);
      D (SM_DECL_S, INSTANTIATION, NEW_DECL_S);

```

**Bloc à remplacer**

```ada
		    -- GENERIQUE LOCAL, UNITE GENERIQUE DE BIBLIOTHEQUE HORS RUNTIME, OU CORPS CONNU (ANALYSE PLUS HAUT,
		    -- OU CHARGE DE SON .BDY : LOT 68) : INSTANCE COMPILEE PAR COPIE, OU UN TYPE FORMEL DESIGNE L'ACTUEL
		    -- (LRM 12.3)
      if GENERIQUE_LOCAL (GENERIC_ID) or else GENERIQUE_DE_BIBLIOTHEQUE (GENERIC_ID)
        or else CORPS_CONNU (GENERIC_ID)
      then
        FORMELS_TYPES_A_L_ACTUEL (NEW_DECL_S, NODE_HASH);
      end if;
```

**Bloc à insérer à la place**

```ada
		    -- LOT 70 (TEMPS 2C) : PLUS DE MODELE PARTAGE, TOUTE INSTANCE EST COMPILEE PAR COPIE (OU, POUR
		    -- UNCHECKED_CONVERSION ET UNCHECKED_DEALLOCATION, FABRIQUEE PAR L'EXPANSEUR) : UN TYPE FORMEL
		    -- DESIGNE L'ACTUEL (LRM 12.3)
      FORMELS_TYPES_A_L_ACTUEL (NEW_DECL_S, NODE_HASH);
```


## `idl-sem_phase.adb`

### GEN_SUBS : SIGNALER_CORPS_ABSENTS

**Ancre**

```ada
				  NODE_HASH :in out NODE_HASH_TYPE; H_IN :H_TYPE );
    procedure FORMELS_TYPES_A_L_ACTUEL	( DECL_S :TREE; NODE_HASH :in out NODE_HASH_TYPE );
    function  GENERIQUE_LOCAL		( GENERIC_ID :TREE ) return BOOLEAN;
    procedure NOTER_CORPS_CHARGES;									--| LOT 68 : CORPS GENERIQUES CHARGES PAR LIB_PHASE
    function  CORPS_CONNU		( GENERIC_ID :TREE ) return BOOLEAN;
    function  GENERIQUE_DE_BIBLIOTHEQUE	( GENERIC_ID :TREE ) return BOOLEAN;
```

**Bloc à insérer après l'ancre**

```ada
    procedure SIGNALER_CORPS_ABSENTS;									--| LOT 70 : PLUS DE MODELE PARTAGE (LRM 10.3)
```

### SEM_PHASE : refus des instances sans corps

**Ancre**

```ada
	COMPILE_COMPILATION_UNIT( COMPILATION_UNIT, INITIAL_H );

	if  not IS_EMPTY( COMPLTN_UNIT_LIST )  then
	  CANCEL_TRANS_WITHS( COMPILATION_UNIT );
	end if;
        end loop;
```

**Bloc à insérer après l'ancre**

```ada
        GEN_SUBS.SIGNALER_CORPS_ABSENTS;									--| LOT 70 : INSTANCE SANS CORPS A COPIER
```


## `enumgen1.ada`

### temoin enumgen1.ada (nouveau)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
WITH TEXT_IO; USE TEXT_IO;
PROCEDURE ENUMGEN1 IS
     -- LOT 70 : TEXT_IO.ENUMERATION_IO PAR COPIE (IMAGES PAR ENUM'IMAGE).
     -- SOUS-TYPE CONTRAINT, MINUSCULES, LARGEUR, LITTERAL CARACTERE,
     -- INSTANCE DANS UN SOUS-PROGRAMME INTERNE, VALEUR HORS DU SOUS-TYPE ;
     -- PUT SUR CHAINE : CADRE A GAUCHE, BLANCS A DROITE (LRM 14.3.9).
     TYPE COULEUR IS (ROUGE, VERT, BLEU, JAUNE);
     SUBTYPE FROIDE IS COULEUR RANGE VERT .. BLEU;
     TYPE SIGNE IS ('+', '-', NEUTRE);
     S : STRING (1 .. 10);

     PROCEDURE INTERNE IS
          PACKAGE CIO IS NEW ENUMERATION_IO (COULEUR);
          PACKAGE FIO IS NEW ENUMERATION_IO (FROIDE);
          PACKAGE SIO IS NEW ENUMERATION_IO (SIGNE);
          PACKAGE BIO IS NEW ENUMERATION_IO (BOOLEAN);
          C : COULEUR := ROUGE;
          F : FROIDE := VERT;
          G : SIGNE := NEUTRE;
          B : BOOLEAN := FALSE;
          L : POSITIVE;
     BEGIN
          CIO.PUT (S, JAUNE);
          IF S /= "JAUNE     " THEN FAILED ("PUT JAUNE : " & S); END IF;
          CIO.PUT (S, BLEU, LOWER_CASE);
          IF S /= "bleu      " THEN FAILED ("PUT LOWER_CASE : " & S); END IF;
          CIO.GET ("  vert ", C, L);
          IF C /= VERT OR L /= 6 THEN FAILED ("GET vert"); END IF;
          FIO.GET ("BLEU", F, L);
          IF F /= BLEU THEN FAILED ("GET BLEU (FROIDE)"); END IF;
          BEGIN
               FIO.GET ("ROUGE", F, L);
               FAILED ("DATA_ERROR ATTENDU (FROIDE)");
          EXCEPTION
               WHEN DATA_ERROR =>
                    IF F /= BLEU THEN FAILED ("ITEM MODIFIE"); END IF;
          END;
          SIO.PUT (S, '-');
          IF S /= "'-'       " THEN FAILED ("PUT CARACTERE : " & S); END IF;
          SIO.GET ("'+'", G, L);
          IF G /= '+' OR L /= 3 THEN FAILED ("GET CARACTERE"); END IF;
          SIO.PUT (S, NEUTRE, LOWER_CASE);
          IF S /= "neutre    " THEN FAILED ("PUT neutre : " & S); END IF;
          BIO.GET ("True", B, L);
          IF NOT B THEN FAILED ("GET True"); END IF;
          BEGIN
               BIO.GET ("VRAI", B, L);
               FAILED ("DATA_ERROR ATTENDU (BOOLEAN)");
          EXCEPTION
               WHEN DATA_ERROR => NULL;
          END;
     END INTERNE;
BEGIN
     TEST ("ENUMGEN1", "ENUMERATION_IO PAR COPIE");
     INTERNE;
     RESULT;
END ENUMGEN1;
```


## `fixgen1.ada`

### temoin fixgen1.ada (nouveau)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
WITH TEXT_IO; USE TEXT_IO;
PROCEDURE FIXGEN1 IS
     -- LOT 70 : FIXED_IO.GET D'UNE VALEUR HORS DU SOUS-TYPE NUM : DATA_ERROR
     -- (LRM 14.3.8), ITEM INTACT ; BORNES ACCEPTEES.
     TYPE FX IS DELTA 0.001 RANGE 1.0 .. 3.0;
     PACKAGE FX_IO IS NEW FIXED_IO (FX);
     X : FX := 2.0;
     L : POSITIVE;
BEGIN
     TEST ("FIXGEN1", "FIXED_IO, VALEUR HORS DU SOUS-TYPE");
     FX_IO.GET ("1.25", X, L);
     IF X /= 1.25 THEN FAILED ("GET 1.25"); END IF;
     BEGIN
          FX_IO.GET ("-7.5", X, L);
          FAILED ("DATA_ERROR ATTENDU - 1");
     EXCEPTION
          WHEN DATA_ERROR =>
               IF X /= 1.25 THEN FAILED ("ITEM MODIFIE - 1"); END IF;
     END;
     BEGIN
          FX_IO.GET ("3.5", X, L);
          FAILED ("DATA_ERROR ATTENDU - 2");
     EXCEPTION
          WHEN DATA_ERROR => NULL;
     END;
     FX_IO.GET ("3.0", X, L);
     IF X /= 3.0 THEN FAILED ("GET 3.0"); END IF;
     FX_IO.GET ("1.0", X, L);
     IF X /= 1.0 THEN FAILED ("GET 1.0"); END IF;
     RESULT;
END FIXGEN1;
```


## `unchk1.ada`

### temoin unchk1.ada (nouveau)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
WITH UNCHECKED_CONVERSION;
WITH UNCHECKED_DEALLOCATION;
PROCEDURE UNCHK1 IS
     -- LOT 70 : UNCHECKED_CONVERSION ET UNCHECKED_DEALLOCATION, SEULES
     -- INSTANCES QUI NE SONT PAS DES COPIES (CORPS FABRIQUES PAR
     -- L'EXPANSEUR).  SCALAIRE VERS COMPOSITE ET VERS SCALAIRE ; ENUMERE
     -- A CLAUSE DE REPRESENTATION : LE CODE DE LA CLAUSE, PAS LA POSITION
     -- (LRM 13.3) ; DESALLOCATION : X := NULL (LRM 13.10.1).
     TYPE HUE IS (RED, BLUE, YELLOW);
     FOR HUE USE (RED => 8, BLUE => 16, YELLOW => 32);
     TYPE OCTET IS RANGE 0 .. 255;
     FOR OCTET'SIZE USE 8;
     FOR HUE'SIZE USE 8;
     TYPE BITS IS ARRAY (1 .. 1) OF OCTET;
     TYPE REC IS RECORD A, B : INTEGER; END RECORD;
     TYPE ACC IS ACCESS REC;
     TYPE TAB IS ARRAY (1 .. 2) OF INTEGER;

     FUNCTION VERS_OCTET IS NEW UNCHECKED_CONVERSION (HUE, OCTET);
     FUNCTION VERS_HUE IS NEW UNCHECKED_CONVERSION (OCTET, HUE);
     FUNCTION VERS_BITS IS NEW UNCHECKED_CONVERSION (HUE, BITS);
     FUNCTION VERS_TAB IS NEW UNCHECKED_CONVERSION (REC, TAB);
     PROCEDURE LIBERER IS NEW UNCHECKED_DEALLOCATION (REC, ACC);

     H : HUE := HUE'VAL (IDENT_INT (1));
     P : ACC := NEW REC'(3, 4);
     Q : ACC := P;
     T : TAB;
BEGIN
     TEST ("UNCHK1", "UNCHECKED_CONVERSION ET UNCHECKED_DEALLOCATION");
     IF VERS_OCTET (H) /= 16 THEN FAILED ("CODE DE BLUE"); END IF;
     IF VERS_OCTET (YELLOW) /= 32 THEN FAILED ("CODE DE YELLOW"); END IF;
     IF VERS_HUE (OCTET (IDENT_INT (8))) /= RED THEN FAILED ("HUE DU CODE 8"); END IF;
     IF VERS_BITS (YELLOW) (1) /= 32 THEN FAILED ("BITS DE YELLOW"); END IF;
     T := VERS_TAB (P.ALL);
     IF T /= (3, 4) THEN FAILED ("RECORD VERS TABLEAU"); END IF;
     LIBERER (P);
     IF P /= NULL THEN FAILED ("P NON NUL"); END IF;
     IF Q = NULL OR ELSE Q.A /= 3 THEN FAILED ("Q MODIFIE"); END IF;
     RESULT;
END UNCHK1;
```

