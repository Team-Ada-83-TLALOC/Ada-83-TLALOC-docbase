# Lot 113 — bibliothèque, étape 3a : la boucle d'ordres

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `text_io.adb`

### LIRE_PHYSIQUE : entrée standard, un octet et la fin vue

**Ancre**

```ada

  begin
    if  ETATS( FILE.SLOT ).ID = -1  then										-- standard console input
```

**Bloc à remplacer**

```ada
      ASM_OP_2'( OPCODE => La, LVL => 1, OFS => -16 );							-- push @ITEM : charge l'adresse destination (out param GET level 1 offset -16)
      ASM_OP_0'( OPCODE => SYS_GET_CHAR );								-- get console char
```

**Bloc à insérer à la place**

```ada
      BYTES_READ := READ_SYSTEM_CALL( 0 );								-- lot 113 : un octet du descripteur 0, et sa fin
      if  BYTES_READ <= 0  then									-- se voit (tube, fichier redirige, ^D)
        ETATS( FILE.SLOT ).FIN_PHYSIQUE := TRUE;
        ITEM := ASCII.NUL;
      end if;
```

### GET_LINE : entrée standard, ligne par ligne, END_ERROR à la fin

**Ancre**

```ada
  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;
```

**Bloc à remplacer**

```ada
    if  ETATS( FILE.SLOT ).ID = -1  then										-- standard console input : utiliser SYS_GET_STR (mode canonique avec echo)
      ASM_OP_2'( OPCODE => La, LVL => 1, OFS => -24 );							-- push @LAST  (adresse du parametre out LAST)
      ASM_OP_2'( OPCODE => La, LVL => 1, OFS => -16 );							-- push @ITEM descripteur (adresse du parametre out ITEM = descripteur string)
      ASM_OP_0'( OPCODE => SYS_GET_STR );								-- lit une ligne stdin avec echo, stocke longueur dans LAST
```

**Bloc à insérer à la place**

```ada
    if  ETATS( FILE.SLOT ).ID = -1  then										-- entree standard. Lot 113 : octet par octet jusqu'a LF, sans
      DERNIER := ITEM'FIRST - 1;									-- regarder au-dela (au clavier ce serait attendre la ligne
      loop											-- suivante). SYS_GET_STR rendait d'un coup tout le bloc lu,
        exit when  POS > ITEM'LAST;								-- plusieurs lignes si l'entree est un tube ou un fichier.
        LIRE_PHYSIQUE( FILE, CH );
        if  ETATS( FILE.SLOT ).FIN_PHYSIQUE  then
	  if  DERNIER < ITEM'FIRST  then raise END_ERROR; end if;					-- fin de l'entree, rien lu (LRM 14.3.6)
	  exit;
        end if;
        exit when  CH = ASCII.LF;
        if  CH /= ASCII.CR  then
	  ITEM( POS ) := CH;
	  DERNIER := POS;
	  POS := POS + 1;
        end if;
      end loop;
      LAST := DERNIER;
```


## `tlaloc.adb`

### En-tête : ordres PROJECT, PROMPT, EXIT

**Ancre**

```ada
		-- TLALOC LIST    [/PROJECT=dir] [/DEPEND] [unit]	-- library catalogue ADA__LIB.CAT
		-- TLALOC REMOVE  [/PROJECT=dir] unit			-- removes a unit, its body and subunits
		-- TLALOC PARENT  [/PROJECT=dir] [/REMOVE] dir		-- declares the project dir as a parent library (read only)
```

**Bloc à insérer après l'ancre**

```ada
		-- TLALOC PROJECT dir					-- the project of the following orders
		-- TLALOC PROMPT  [/OFF]				-- writes a prompt before each order
		-- TLALOC EXIT
		--
		-- Lot 113 : orders are read on the standard input, one per line, until EXIT or the end
		-- of the input. An empty line or a line starting with -- is skipped. An order which
		-- fails ends the order, not the session.
```

### Variables de la session

**Ancre**

```ada
  CMD			: STRING( 1..512 );
  CMD_LENGTH		: NATURAL;

```

**Bloc à insérer après l'ancre**

```ada
  SESSION_PROJECT		: STRING( 1..512 );							--| lot 113 : project of the orders without /PROJECT
  SESSION_PROJECT_LENGTH	: NATURAL		:= 0;
  WITH_PROMPT		: BOOLEAN		:= FALSE;
  SESSION_ENDED		: BOOLEAN		:= FALSE;

```

### DEFINE_LANGUAGE : /PROJECT sans défaut

**Ancre**

```ada
    use COMMAND_DEFINE;
  begin
    COMMAND_DEFINE.START( TOOL_NAME=> "TLALOC" );
```

**Bloc à remplacer**

```ada
    ADD_FREE_VALUE_QUALIFIER( "PROJECT", DEFAULT=> "./" );
```

**Bloc à insérer à la place**

```ada
    ADD_FREE_VALUE_QUALIFIER( "PROJECT" );									--| lot 113 : no default here, the session holds it
```

### DEFINE_LANGUAGE : verbes de session ; ORDER_PROJECT ; SET_PROJECT

**Ancre**

```ada
    ADD_QUALIFIER( "REMOVE" );
    ADD_PARAMETER( "DIR" );

```

**Bloc à remplacer**

```ada
    COMMAND_DEFINE.STOP;

  end	DEFINE_LANGUAGE;
	---------------


			-----------
  procedure		SET_PROJECT
  is			-----------
    -- /PROJECT (or its default) into IDL.PROJECT_PATH, with a trailing '/',
    -- then IDL.LIB_PATH.
    P	: constant STRING := GET_VALUE( "PROJECT" );
```

**Bloc à insérer à la place**

```ada
    ADD_VERB( "PROJECT" );											--| lot 113 : orders of the session
    ADD_PARAMETER( "DIR" );

    ADD_VERB( "PROMPT" );
    ADD_QUALIFIER( "OFF" );

    ADD_VERB( "EXIT" );

    COMMAND_DEFINE.STOP;

  end	DEFINE_LANGUAGE;
	---------------


			-------------
  function		ORDER_PROJECT				return STRING
  is			-------------
    -- Lot 113 : /PROJECT of the order, otherwise the project of the session.
  begin
    if  IS_PRESENT( "PROJECT" )  then
      return GET_VALUE( "PROJECT" );
    else
      return SESSION_PROJECT( 1 .. SESSION_PROJECT_LENGTH );
    end if;

  end	ORDER_PROJECT;
	-------------


			-----------
  procedure		SET_PROJECT
  is			-----------
    -- The project of the order into IDL.PROJECT_PATH, with a trailing '/',
    -- then IDL.LIB_PATH.
    P	: constant STRING := ORDER_PROJECT;
```

### DO_PROJECT (nouvelle procédure)

**Ancre**

```ada
	---------


```

**Bloc à insérer après l'ancre**

```ada
			----------
  procedure		DO_PROJECT
  is			----------
    -- The project of the following orders ; /PROJECT on an order still holds for that order.
    DIR	: constant STRING := GET_VALUE( "DIR" );
  begin
    if  DIR'LENGTH >= SESSION_PROJECT'LENGTH  then
      PUT_LINE( "TLALOC: project name too long" );
      return;
    end if;
    SESSION_PROJECT_LENGTH := DIR'LENGTH;
    SESSION_PROJECT( 1 .. DIR'LENGTH ) := DIR;

  end	DO_PROJECT;
	----------


```

### IS_SKIPPED et la boucle de session

**Ancre**

```ada
	-------


```

**Bloc à remplacer**

```ada
begin
  DEFINE_LANGUAGE;

  GET_LINE( CMD, CMD_LENGTH );
  CLI.PARSE_COMMAND_FROM_VERB( CMD( 1 .. CMD_LENGTH ) );
  SET_PROJECT;

  declare
    VERB	: constant STRING := GET_VERB;
  begin
    if    VERB = "HELP"    then DO_HELP;
    elsif VERB = "COMPILE" then DO_COMPILE;
    elsif VERB = "BIND"    then DO_BIND;
    elsif VERB = "DUMP"    then DO_DUMP;
    elsif VERB = "CODE"    then DO_CODE;
    elsif VERB = "LIST"    then DO_LIST;
    elsif VERB = "REMOVE"  then DO_REMOVE;
    elsif VERB = "PARENT"  then DO_PARENT;
    end if;
  end;

exception
  when CLI.COMMAND_ERROR =>
    PUT_LINE( "TLALOC: " & CLI.ERROR_MESSAGE );
    CLI.COMMAND_DEFINE.SHOW_SYNTAX;
  when CATALOGUE.FORMAT_INCONNU =>										--| lot 109 : message already printed by CATALOGUE.OUVRIR
    null;
```

**Bloc à insérer à la place**

```ada
			----------
  function		IS_SKIPPED	( LINE :STRING )		return BOOLEAN
  is			----------
    -- An empty line, or a comment line.
  begin
    for  I in LINE'RANGE  loop
      if  LINE( I ) /= ' '  and then  LINE( I ) /= ASCII.HT  and then  LINE( I ) /= ASCII.CR  then
	return  I < LINE'LAST  and then  LINE( I ) = '-'  and then  LINE( I + 1 ) = '-';
      end if;
    end loop;
    return TRUE;

  end	IS_SKIPPED;
	----------


begin
  DEFINE_LANGUAGE;
  SESSION_PROJECT_LENGTH := 2;
  SESSION_PROJECT( 1 .. 2 ) := "./";

  while  not SESSION_ENDED  loop										--| lot 113 : the session, one order per line

    if  WITH_PROMPT  then
      PUT( "TLALOC> " );
    end if;

    begin
      GET_LINE( CMD, CMD_LENGTH );
    exception
      when END_ERROR =>											--| end of the input : end of the session
	SESSION_ENDED := TRUE;
	CMD_LENGTH := 0;
    end;

    if  not IS_SKIPPED( CMD( 1 .. CMD_LENGTH ) )  then
      begin
	CLI.PARSE_COMMAND_FROM_VERB( CMD( 1 .. CMD_LENGTH ) );
	SET_PROJECT;

	declare
	  VERB	: constant STRING := GET_VERB;
	begin
	  if    VERB = "HELP"    then DO_HELP;
	  elsif VERB = "COMPILE" then DO_COMPILE;
	  elsif VERB = "BIND"    then DO_BIND;
	  elsif VERB = "DUMP"    then DO_DUMP;
	  elsif VERB = "CODE"    then DO_CODE;
	  elsif VERB = "LIST"    then DO_LIST;
	  elsif VERB = "REMOVE"  then DO_REMOVE;
	  elsif VERB = "PARENT"  then DO_PARENT;
	  elsif VERB = "PROJECT" then DO_PROJECT;
	  elsif VERB = "PROMPT"  then WITH_PROMPT := not IS_PRESENT( "OFF" );
	  elsif VERB = "EXIT"    then SESSION_ENDED := TRUE;
	  end if;
	end;

      exception												--| the order fails, the session goes on. Any other
	when CLI.COMMAND_ERROR =>									--| exception ends the session as before : its site
	  PUT_LINE( "TLALOC: " & CLI.ERROR_MESSAGE );							--| must stay visible
	  CLI.COMMAND_DEFINE.SHOW_SYNTAX;
	when CATALOGUE.FORMAT_INCONNU =>								--| lot 109 : message already printed by CATALOGUE.OUVRIR
	  null;
      end;
    end if;

  end loop;

exception
```

