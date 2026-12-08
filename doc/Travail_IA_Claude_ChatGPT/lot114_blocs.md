# Lot 114 — bibliothèque, étape 3b : LOAD et MAKE (branchements ; CATALOGUE, CATALOGUE.SOURCES et IDL.SRC_PHASE livrés en modules entiers)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `comp_TLALOC`

### Compiler catalogue-sources.adb après catalogue.adb

**Ancre**

```ada
#--------------------------------------------------
./$AdaC ../src/ada_comp/catalogue.ads
./$AdaC ../src/ada_comp/catalogue.adb
```

**Bloc à insérer après l'ancre**

```ada
./$AdaC ../src/ada_comp/catalogue-sources.adb
```

### Compiler idl-src_phase.adb avant idl-lib_phase.adb

**Ancre**

```ada
#--------------------------------------------------
#	LIB_PHASE
#--------------------------------------------------
```

**Bloc à insérer après l'ancre**

```ada
./$AdaC ../src/ada_comp/idl-src_phase.adb
```


## `idl-err_phase.adb`

### ERR_PHASE pose NB_ERREURS

**Ancre**

```ada
begin
  OPEN_IDL_TREE_FILE ( IDL.LIB_PATH( 1..LIB_PATH_LENGTH ) & "$$$.TMP" );
  ERR_COUNT := DI( XD_ERR_COUNT, TREE_ROOT );
```

**Bloc à insérer après l'ancre**

```ada
  NB_ERREURS := ERR_COUNT;										--| LOT 114 : LE PILOTE LE LIT
```


## `idl.adb`

### Souche de SRC_PHASE

**Ancre**

```ada
		---------
  procedure	PAR_PHASE		( PATH_TEXTE, NOM_TEXTE, LIB_PATH :STRING ) is separate;

```

**Bloc à insérer après l'ancre**

```ada
		---------
  procedure	SRC_PHASE		is separate;

```


## `idl.ads`

### Déclarations : SRC_PHASE et NB_ERREURS

**Ancre**

```ada
		--|   E T A P E S	F R O N T A L E S	D E   C O M P I L A T I O N

  procedure PAR_PHASE		( PATH_TEXTE, NOM_TEXTE, LIB_PATH :STRING );				--| ANALYSE SYNTAXIQUE DU FICHIER "NOM_TEXTE", PRODUIT UN FICHIER D'ARBRE PARTIELLEMENT ATTRIBUE
```

**Bloc à remplacer**

```ada
  procedure LIB_PHASE;										--| INSERTION DES ELEMENTS DE LIBRAIRIE UTILISES DANS L'ARBRE DIANA
  procedure SEM_PHASE;										--| ANALYSE SEMANTIQUE DU FICHIER ARBRE DIANA
  procedure ERR_PHASE		( ACCES_TEXTE :STRING );						--| ECRITURE DES ERREURS POUR LES ANALYSES SUR L'ARBRE
  procedure WRITE_LIB;										--| MODIFICATION DES INFORMATIONS DE LIBRAIRIE SUITE A LA COMILATION DE "NOM_TEXTE.DIA"
  procedure PRETTY_DIANA		( OPTION :CHARACTER := 'U' );

```

**Bloc à insérer à la place**

```ada
  procedure SRC_PHASE;										--| LOT 114 : RELEVE DES UNITES DU SOURCE (NOMS, WITH, SOUCHES) AU CATALOGUE
  procedure LIB_PHASE;										--| INSERTION DES ELEMENTS DE LIBRAIRIE UTILISES DANS L'ARBRE DIANA
  procedure SEM_PHASE;										--| ANALYSE SEMANTIQUE DU FICHIER ARBRE DIANA
  procedure ERR_PHASE		( ACCES_TEXTE :STRING );						--| ECRITURE DES ERREURS POUR LES ANALYSES SUR L'ARBRE
  procedure WRITE_LIB;										--| MODIFICATION DES INFORMATIONS DE LIBRAIRIE SUITE A LA COMILATION DE "NOM_TEXTE.DIA"
  procedure PRETTY_DIANA		( OPTION :CHARACTER := 'U' );

  NB_ERREURS		: NATURAL		:= 0;							--| LOT 114 : ERREURS DE LA DERNIERE COMPILATION, POSE PAR ERR_PHASE

```


## `tlaloc.adb`

### En-tête : LIST /SOURCE, LOAD, MAKE

**Ancre**

```ada
		-- TLALOC DUMP    [/PROJECT=dir] [/FORMAT[=U|P|A]]	-- DIANA tree of $$$.TMP
		-- TLALOC CODE    [/PROJECT=dir] [/TARGET_CPU=X86_64|ARM64|RISCV64] [/MAP] unit
		-- TLALOC LIST    [/PROJECT=dir] [/DEPEND] [unit]	-- library catalogue ADA__LIB.CAT
```

**Bloc à insérer après l'ancre**

```ada
		-- TLALOC LIST    [/PROJECT=dir] /SOURCE		-- the known sources and what is to compile
		-- TLALOC LOAD    [/PROJECT=dir] [/REMOVE] source	-- makes a source known without compiling it
		-- TLALOC MAKE    [/PROJECT=dir] [/LIST] [/NOCODE] [/TARGET_CPU=...] [/MAP] [unit]
		--							-- compiles what the program needs, in order, binds, codes ;
		--							-- without unit : every known source, no bind
```

### DEFINE_LANGUAGE : qualifieur /SOURCE de LIST

**Ancre**

```ada
    ADD_VERB( "LIST" );											--| lot 109 : library catalogue
    ADD_QUALIFIER( "DEPEND" );
    ADD_QUALIFIER( "ALL" );											--| lot 112 : the units of the parent libraries too
```

**Bloc à insérer après l'ancre**

```ada
    ADD_QUALIFIER( "SOURCE" );										--| lot 114 : the known sources
```

### DEFINE_LANGUAGE : verbes LOAD et MAKE

**Ancre**

```ada

    ADD_VERB( "EXIT" );

```

**Bloc à insérer après l'ancre**

```ada
    ADD_VERB( "LOAD" );											--| lot 114 : the builder
    ADD_QUALIFIER( "REMOVE" );
    ADD_PARAMETER( "SOURCE" );

    ADD_VERB( "MAKE" );
    ADD_QUALIFIER( "LIST" );
    ADD_QUALIFIER( "CODE", NEGATABLE=> TRUE );
    ADD_QUALIFIER( "TARGET_CPU", "X86_64,ARM64,RISCV64", DEFAULT=> "X86_64" );
    ADD_QUALIFIER( "TARGET_OS", "LINUX,WINDOWS", DEFAULT=> "LINUX" );
    ADD_QUALIFIER( "MAP" );
    ADD_PARAMETER( "UNIT", REQUIRED=> FALSE );

```

### DO_COMPILE devient PROCESS_SOURCE (en-tête)

**Ancre**

```ada
	-------


```

**Bloc à remplacer**

```ada
			----------
  procedure		DO_COMPILE
  is			----------

    SOURCE	:constant STRING := GET_VALUE( "SOURCE" );
    PHASE		: STOP_PHASE_KIND := WRITELIB;
    SEPARATOR	: NATURAL := SOURCE'FIRST - 1;		-- last '/' of SOURCE, or before it

    START_TIME, END_TIME	: CALENDAR.TIME;

  begin
    if  STATUS_OF( "STOP_PHASE" ) = PRESENT  then

--      PHASE := STOP_PHASE_KIND'VALUE( GET_VALUE( "STOP_PHASE" ) );		-- A VOIR EXPANDER NE PREND PAS CECI
  if  GET_VALUE( "STOP_PHASE" ) = "SYNTAX"  then PHASE := SYNTAX;
  elsif GET_VALUE( "STOP_PHASE" ) = "LIB"  then PHASE := LIB;
  elsif GET_VALUE( "STOP_PHASE" ) = "SEMANTICS"  then PHASE := SEMANTICS;
  elsif GET_VALUE( "STOP_PHASE" ) = "EXPAND"  then PHASE := EXPAND;
  elsif GET_VALUE( "STOP_PHASE" ) = "WRITELIB"  then PHASE := WRITELIB;
  end if;


    end if;
```

**Bloc à insérer à la place**

```ada
			--------------
  procedure		PROCESS_SOURCE	( SOURCE :STRING; PHASE :STOP_PHASE_KIND; LOAD_ONLY :BOOLEAN := FALSE )
  is			--------------
    -- One source through the phases, up to PHASE. LOAD_ONLY : the syntax analysis and the
    -- survey of its units, written to the catalogue ; nothing is compiled.

    SEPARATOR	: NATURAL := SOURCE'FIRST - 1;		-- last '/' of SOURCE, or before it

    START_TIME, END_TIME	: CALENDAR.TIME;

  begin
    IDL.NB_ERREURS := 0;
```

### PROCESS_SOURCE : SRC_PHASE après PAR_PHASE

**Ancre**

```ada
      CATALOGUE.NOTER_SOURCE( SOURCE );								--| source name as given, relative to the project

      IDL.PAR_PHASE( CHEMIN_TEXTE, NOM_TEXTE, IDL.LIB_PATH );
```

**Bloc à remplacer**

```ada
      if  PHASE /= SYNTAX  then
```

**Bloc à insérer à la place**

```ada
      IDL.SRC_PHASE;											--| lot 114 : what the source provides and names, for MAKE
      if  PHASE /= SYNTAX  and then  not LOAD_ONLY  then
```

### PROCESS_SOURCE : LOAD_ONLY, message d'erreurs

**Ancre**

```ada

      IDL.ERR_PHASE( CHEMIN_TEXTE & NOM_TEXTE );

```

**Bloc à remplacer**

```ada
      if  PHASE = WRITELIB  then									--| kills $$$.TMP
	IDL.WRITE_LIB;
      end if;

      END_TIME := CLOCK;
      PUT_LINE( " ..... Ok" & INTEGER'IMAGE( INTEGER( 1000 * (END_TIME - START_TIME) ) ) & " msec" );
```

**Bloc à insérer à la place**

```ada
      if  LOAD_ONLY  then										--| lot 114 : the catalogue keeps what the source says
	if  IDL.NB_ERREURS = 0  then
	  CATALOGUE.ECRIRE;
	end if;
      elsif  PHASE = WRITELIB  then									--| kills $$$.TMP
	IDL.WRITE_LIB;
      end if;

      END_TIME := CLOCK;
      if  IDL.NB_ERREURS /= 0  then									--| lot 114 : no more Ok after errors
	PUT_LINE( " ....." & INTEGER'IMAGE( IDL.NB_ERREURS ) & " error(s)" );
      elsif  LOAD_ONLY  then
	PUT_LINE( " ..... loaded" );
      else
	PUT_LINE( " ..... Ok" & INTEGER'IMAGE( INTEGER( 1000 * (END_TIME - START_TIME) ) ) & " msec" );
      end if;
```

### Fin de PROCESS_SOURCE ; DO_COMPILE et DO_LOAD (nouvelles)

**Ancre**

```ada
    end	SEPARE_PATH_NOM_EXECUTE;
	-----------------------

```

**Bloc à remplacer**

```ada
  end	DO_COMPILE;
	----------


```

**Bloc à insérer à la place**

```ada
  end	PROCESS_SOURCE;
	--------------


			----------
  procedure		DO_COMPILE
  is			----------
    PHASE		: STOP_PHASE_KIND := WRITELIB;
  begin
    if  STATUS_OF( "STOP_PHASE" ) = PRESENT  then

--      PHASE := STOP_PHASE_KIND'VALUE( GET_VALUE( "STOP_PHASE" ) );		-- A VOIR EXPANDER NE PREND PAS CECI
  if  GET_VALUE( "STOP_PHASE" ) = "SYNTAX"  then PHASE := SYNTAX;
  elsif GET_VALUE( "STOP_PHASE" ) = "LIB"  then PHASE := LIB;
  elsif GET_VALUE( "STOP_PHASE" ) = "SEMANTICS"  then PHASE := SEMANTICS;
  elsif GET_VALUE( "STOP_PHASE" ) = "EXPAND"  then PHASE := EXPAND;
  elsif GET_VALUE( "STOP_PHASE" ) = "WRITELIB"  then PHASE := WRITELIB;
  end if;


    end if;

    PROCESS_SOURCE( GET_VALUE( "SOURCE" ), PHASE );

  end	DO_COMPILE;
	----------


			-------
  procedure		DO_LOAD
  is			-------
    -- Makes a source known to the library : its units, the units its WITH clauses name, its
    -- stubs. /REMOVE forgets it. MAKE then finds the order of the compilations.
  begin
    if  IS_PRESENT( "REMOVE" )  then
      CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );
      CATALOGUE.SOURCES.OUBLIER( GET_VALUE( "SOURCE" ) );
    else
      PROCESS_SOURCE( GET_VALUE( "SOURCE" ), SYNTAX, LOAD_ONLY=> TRUE );
    end if;

  end	DO_LOAD;
	-------


```

### DO_LIST : /SOURCE

**Ancre**

```ada
    -- Units of the library, from its catalogue ; /DEPEND adds their direct dependences.
  begin
    CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );
```

**Bloc à remplacer**

```ada
    if  STATUS_OF( "UNIT" ) = PRESENT  then
```

**Bloc à insérer à la place**

```ada
    if  IS_PRESENT( "SOURCE" )  then										--| lot 114
      CATALOGUE.SOURCES.LISTER;
    elsif  STATUS_OF( "UNIT" ) = PRESENT  then
```

### MAIN_NAME et DO_MAKE (nouvelles)

**Ancre**

```ada
	-------


```

**Bloc à insérer après l'ancre**

```ada
			---------
  function		MAIN_NAME					return STRING
  is			---------
    -- The unit given to MAKE, in upper case as the library names it ; "" if none.
  begin
    if  STATUS_OF( "UNIT" ) /= PRESENT  then
      return "";
    end if;
    declare
      NAME	: STRING( 1 .. GET_VALUE( "UNIT" )'LENGTH )	:= GET_VALUE( "UNIT" );
    begin
      for  I in NAME'RANGE  loop
	if  NAME( I ) in 'a' .. 'z'  then
	  NAME( I ) := CHARACTER'VAL( CHARACTER'POS( NAME( I ) ) - 32 );
	end if;
      end loop;
      return NAME;
    end;

  end	MAIN_NAME;
	---------


			-------
  procedure		DO_MAKE
  is			-------
    -- Lot 114. Brings the program MAIN up to date : the sources it needs, from the surveys of
    -- the catalogue, in an order which respects their dependences ; each one is compiled if
    -- one of its units is missing, comes from another text, or is obsolete. Then BIND and CODE.
    -- The need is judged just before each compilation : a specification recompiled to the
    -- same unit leaves its dependents alone. Without MAIN : every known source, no BIND.

    MAIN		: constant STRING	:= MAIN_NAME;
    CPU		: constant STRING	:= GET_VALUE( "TARGET_CPU" );
    OS		: constant STRING	:= GET_VALUE( "TARGET_OS" );
    LIST_ONLY	: constant BOOLEAN	:= IS_PRESENT( "LIST" );
    WITH_CODE	: constant BOOLEAN	:= STATUS_OF( "CODE" ) /= NEGATED;
    WITH_MAP	: constant BOOLEAN	:= IS_PRESENT( "MAP" );
    CHANGED	: BOOLEAN;
    COUNT		: NATURAL		:= 0;

    procedure OPEN_CATALOGUE is
    begin
      CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );
    end OPEN_CATALOGUE;

  begin
    CATALOGUE.SOURCES.COMMENCER_CONSTRUCTION;

    loop												--| 1. the needed sources ; a text which has changed is
      OPEN_CATALOGUE;										--| surveyed again, and that may change what is needed
      if  not CATALOGUE.SOURCES.PREPARER( MAIN )  then
	PUT_LINE( "MAKE : " & MAIN & " NOT MADE" );
	return;
      end if;
      CHANGED := FALSE;
      for  I in 1 .. CATALOGUE.SOURCES.NOMBRE_A_CONSTRUIRE  loop
	declare
	  SOURCE	: constant STRING	:= CATALOGUE.SOURCES.A_CONSTRUIRE( I );
	begin
	  if  CATALOGUE.SOURCES.EST_MODIFIE( SOURCE )  then
	    PROCESS_SOURCE( SOURCE, SYNTAX, LOAD_ONLY=> TRUE );
	    OPEN_CATALOGUE;
	    if  CATALOGUE.SOURCES.EST_MODIFIE( SOURCE )  then						--| syntax errors, or no such file
	      PUT_LINE( "MAKE : " & SOURCE & " NOT LOADED - " & MAIN & " NOT MADE" );
	      return;
	    end if;
	    CHANGED := TRUE;
	  end if;
	end;
      end loop;
      exit when  not CHANGED;
    end loop;

    if  LIST_ONLY  then										--| what MAKE would compile, as far as one can tell
      for  I in 1 .. CATALOGUE.SOURCES.NOMBRE_A_CONSTRUIRE  loop						--| before compiling
	if  CATALOGUE.SOURCES.EST_A_COMPILER( CATALOGUE.SOURCES.A_CONSTRUIRE( I ) )  then
	  PUT_LINE( CATALOGUE.SOURCES.A_CONSTRUIRE( I ) & "  " & CATALOGUE.SOURCES.MOTIF );
	  COUNT := COUNT + 1;
	end if;
      end loop;
      PUT_LINE( "MAKE :" & INTEGER'IMAGE( COUNT ) & " SOURCE(S) TO COMPILE OUT OF"
		& INTEGER'IMAGE( CATALOGUE.SOURCES.NOMBRE_A_CONSTRUIRE ) & " ; THEIR DEPENDENTS MAY FOLLOW" );
      return;
    end if;

    for  I in 1 .. CATALOGUE.SOURCES.NOMBRE_A_CONSTRUIRE  loop						--| 2. the compilations, in order
      declare
	SOURCE	: constant STRING	:= CATALOGUE.SOURCES.A_CONSTRUIRE( I );
      begin
	OPEN_CATALOGUE;
	if  CATALOGUE.SOURCES.EST_A_COMPILER( SOURCE )  then
	  PROCESS_SOURCE( SOURCE, WRITELIB );
	  COUNT := COUNT + 1;
	  OPEN_CATALOGUE;
	  if  CATALOGUE.SOURCES.EST_A_COMPILER( SOURCE )  then						--| the catalogue is the witness
	    PUT_LINE( "MAKE : " & SOURCE & " NOT COMPILED - " & MAIN & " NOT MADE" );
	    return;
	  end if;
	end if;
      end;
    end loop;
    PUT_LINE( "MAKE :" & INTEGER'IMAGE( COUNT ) & " SOURCE(S) COMPILED OUT OF"
	      & INTEGER'IMAGE( CATALOGUE.SOURCES.NOMBRE_A_CONSTRUIRE ) );

    if  MAIN = ""  then										--| a library, no program
      return;
    end if;
    OPEN_CATALOGUE;											--| 3. BIND, then CODE
    if  not CATALOGUE.FERMETURE_A_JOUR( IDL.NOM_DE_FICHIER( MAIN ) & ".DCL" )  then
      PUT_LINE( "MAKE : " & MAIN & " NOT BOUND" );
      return;
    end if;
    EXPANDER( MAIN, CPU, OS );
    if  WITH_CODE  then
      TARGET_CODE( CPU_NAME=> CPU, OS_NAME=> OS, UNIT_NAME=> MAIN, MAP=> WITH_MAP );
    end if;

  end	DO_MAKE;
	-------


```

### Aiguillage des verbes

**Ancre**

```ada
	  elsif VERB = "PROJECT" then DO_PROJECT;
	  elsif VERB = "PROMPT"  then WITH_PROMPT := not IS_PRESENT( "OFF" );
	  elsif VERB = "EXIT"    then SESSION_ENDED := TRUE;
```

**Bloc à insérer après l'ancre**

```ada
	  elsif VERB = "LOAD"    then DO_LOAD;
	  elsif VERB = "MAKE"    then DO_MAKE;
```

