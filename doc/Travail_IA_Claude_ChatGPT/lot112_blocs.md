# Lot 112 — bibliothèque, étape 4 : bibliothèques parentes (branchements ; CATALOGUE livré en module entier)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `idl-lib_phase.adb`

### LIB_PHASE : masquage d'une unité de parente refusé

**Ancre**

```ada

    DI( XD_TIMESTAMP, COMP_UNIT, 0 );							--| LOT 110 : CONSTANT, LE FICHIER DIANA EST REPRODUCTIBLE
    CATALOGUE.NOTER_EN_COURS( PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ) );				--| SES DEPENDANTS DE BIBLIOTHEQUE SONT OBSOLETES ICI
```

**Bloc à insérer après l'ancre**

```ada
    if  CATALOGUE.PARENTE_DE( PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ) ) /= ""  then			--| LOT 112 : UNE UNITE D'UNE BIBLIOTHEQUE PARENTE NE SE MASQUE PAS
      ERROR( D( LX_SRCPOS, COMP_UNIT ),
	     "UNIT " & PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ) & " IS ALREADY IN PARENT LIBRARY "
	     & CATALOGUE.PARENTE_DE( PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ) ) );
    end if;
```


## `tlaloc.adb`

### En-tête : verbe PARENT

**Ancre**

```ada
		-- TLALOC CODE    [/PROJECT=dir] [/TARGET_CPU=X86_64|ARM64|RISCV64] [/MAP] unit
		-- TLALOC LIST    [/PROJECT=dir] [/DEPEND] [unit]	-- library catalogue ADA__LIB.CAT
		-- TLALOC REMOVE  [/PROJECT=dir] unit			-- removes a unit, its body and subunits
```

**Bloc à insérer après l'ancre**

```ada
		-- TLALOC PARENT  [/PROJECT=dir] [/REMOVE] dir		-- declares the project dir as a parent library (read only)
```

### DEFINE_LANGUAGE : qualifieur /ALL de LIST, verbe PARENT

**Ancre**

```ada

    ADD_VERB( "LIST" );											--| lot 109 : library catalogue
    ADD_QUALIFIER( "DEPEND" );
```

**Bloc à remplacer**

```ada
    ADD_PARAMETER( "UNIT", REQUIRED=> FALSE );

    ADD_VERB( "REMOVE" );											--| lot 110
    ADD_PARAMETER( "UNIT" );

```

**Bloc à insérer à la place**

```ada
    ADD_QUALIFIER( "ALL" );											--| lot 112 : the units of the parent libraries too
    ADD_PARAMETER( "UNIT", REQUIRED=> FALSE );

    ADD_VERB( "REMOVE" );											--| lot 110
    ADD_PARAMETER( "UNIT" );

    ADD_VERB( "PARENT" );											--| lot 112 : parent libraries
    ADD_QUALIFIER( "REMOVE" );
    ADD_PARAMETER( "DIR" );

```

### DO_LIST : /ALL ; DO_PARENT (nouvelle procédure)

**Ancre**

```ada
  begin
    CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );
    if  STATUS_OF( "UNIT" ) = PRESENT  then
```

**Bloc à remplacer**

```ada
      CATALOGUE.LISTER( MOTIF=> GET_VALUE( "UNIT" ), DEPENDANCES=> IS_PRESENT( "DEPEND" ) );
    else
      CATALOGUE.LISTER( DEPENDANCES=> IS_PRESENT( "DEPEND" ) );
    end if;

  end	DO_LIST;
	-------


```

**Bloc à insérer à la place**

```ada
      CATALOGUE.LISTER( MOTIF=> GET_VALUE( "UNIT" ), DEPENDANCES=> IS_PRESENT( "DEPEND" ), TOUTES=> IS_PRESENT( "ALL" ) );
    else
      CATALOGUE.LISTER( DEPENDANCES=> IS_PRESENT( "DEPEND" ), TOUTES=> IS_PRESENT( "ALL" ) );
    end if;

  end	DO_LIST;
	-------


			---------
  procedure		DO_PARENT
  is			---------
    -- Declares, or with /REMOVE forgets, a parent library : the directory of another project, absolute
    -- or relative to this project. Its units are read, never written.
  begin
    CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );
    if  IS_PRESENT( "REMOVE" )  then
      CATALOGUE.RETIRER_PARENTE( GET_VALUE( "DIR" ) );
    else
      CATALOGUE.AJOUTER_PARENTE( GET_VALUE( "DIR" ) );
    end if;

  end	DO_PARENT;
	---------


```

### Aiguillage des verbes

**Ancre**

```ada
    elsif VERB = "CODE"    then DO_CODE;
    elsif VERB = "LIST"    then DO_LIST;
    elsif VERB = "REMOVE"  then DO_REMOVE;
```

**Bloc à insérer après l'ancre**

```ada
    elsif VERB = "PARENT"  then DO_PARENT;
```


## `expander.adb`

### BIND : include de _STANDRD préfixé

**Ancre**

```ada

	PUT_LINE( tab & "LINK" & tab & "0, loc_siz" );

```

**Bloc à remplacer**

```ada
	PUT_LINE( "include '_STANDRD.FINC'" );
```

**Bloc à insérer à la place**

```ada
	PUT_LINE( "include '" & CATALOGUE.PREFIXE_DE( "_STANDRD.DCL" ) & "_STANDRD.FINC'" );			--| lot 112 : la ou est le runtime, bibliotheque parente comprise
```


## `target_code-lex.adb`

### Pile des répertoires (déclarations)

**Ancre**

```ada

  DEPTH_MAX		: constant	:= 64;
  FILES			: array ( 1 .. DEPTH_MAX ) of FILE_TYPE;
```

**Bloc à insérer après l'ancre**

```ada
  DIR_MAX			: constant	:= 1024;							--| lot 112 : repertoire de chaque fichier de la pile ; un
  type DIR_TYPE		is record									--| include relatif se lit depuis le repertoire du fichier
			  TXT	: STRING( 1 .. DIR_MAX );						--| qui inclut (regle de fasmg), un include absolu tel quel :
			  LEN	: NATURAL	:= 0;							--| les unites d'une bibliotheque parente
			end record;
  DIRS			: array ( 1 .. DEPTH_MAX ) of DIR_TYPE;
```

### Include : relatif au fichier qui inclut, absolu tel quel

**Ancre**

```ada

      FTOP := FTOP + 1;

```

**Bloc à remplacer**

```ada
      begin
        OPEN( FILES( FTOP ), IN_FILE, IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) & LINE( F2 .. L2 - 1 ) );		--| repertoire LIB_PATH
      exception
        when NAME_ERROR =>
	FTOP := FTOP - 1;
	FAULT( "include introuvable : " & IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) & LINE( F2 .. L2 - 1 ) );
```

**Bloc à insérer à la place**

```ada
      if  LINE( F2 ) = '/'  then									--| lot 112 : chemin absolu
        DIRS( FTOP ).LEN := 0;
      else											--| relatif au repertoire du fichier qui inclut
        DIRS( FTOP ) := DIRS( FTOP - 1 );
      end if;

      declare
        BASE	: constant NATURAL	:= DIRS( FTOP ).LEN;
        K	: NATURAL		:= L2 - 1;							--| dernier '/' du nom : fin de son repertoire
      begin
        while  K >= F2  and then  LINE( K ) /= '/'  loop
	  K := K - 1;
        end loop;
        if  BASE + ( L2 - F2 ) > DIR_MAX  then
	  FAULT( "chemin d'include trop long" );
        end if;
        if  K >= F2  then
	  DIRS( FTOP ).TXT( BASE + 1 .. BASE + K - F2 + 1 ) := LINE( F2 .. K );
	  DIRS( FTOP ).LEN := BASE + K - F2 + 1;
        end if;
        OPEN( FILES( FTOP ), IN_FILE, DIRS( FTOP ).TXT( 1 .. BASE ) & LINE( F2 .. L2 - 1 ) );
      exception
        when NAME_ERROR =>
	  FTOP := FTOP - 1;
	  FAULT( "include introuvable : " & DIRS( FTOP + 1 ).TXT( 1 .. BASE ) & LINE( F2 .. L2 - 1 ) );
```

### RUN_P0 : répertoire du fichier principal

**Ancre**

```ada
  is			------
  begin
    FTOP := 1;
```

**Bloc à insérer après l'ancre**

```ada
    DIRS( 1 ).LEN := IDL.LIB_PATH_LENGTH;								--| lot 112
    DIRS( 1 ).TXT( 1 .. IDL.LIB_PATH_LENGTH ) := IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH );
```

