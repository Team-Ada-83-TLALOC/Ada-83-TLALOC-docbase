# Lot 109 — catalogue de bibliothèque (étape 1) : branchements

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `comp_PREDEFS`

### remise à zéro de la bibliothèque

**Ancre**

```ada
fi

rm -f ./ADA__LIB/*.DCL
rm -f ./ADA__LIB/*.BDY
rm -f ./ADA__LIB/*.SUB
rm -f ./ADA__LIB/*.FINC
```

**Bloc à insérer après l'ancre**

```ada
rm -f ./ADA__LIB/ADA__LIB.CAT
```


## `comp_TLALOC`

### ordre de compilation : CATALOGUE avant IDL

**Ancre**

```ada
  echo "          -----------------------------------------------------------"
  AdaC="T2 COMPILE "
fi

./comp_PREDEFS $1
#--------------------------------------------------
```

**Bloc à insérer après l'ancre**

```ada
#	CATALOGUE
#--------------------------------------------------
./$AdaC ../src/ada_comp/catalogue.ads
./$AdaC ../src/ada_comp/catalogue.adb
#--------------------------------------------------
```


## `idl-lib_phase.adb`

### LOAD_UNIT (ouverture du fichier DIANA)

**Ancre**

```ada
    declare
      package SEQ_IO	is new SEQUENTIAL_IO( SECTOR );
      LIB_FILE		: SEQ_IO.FILE_TYPE;
    begin

      begin
```

**Bloc à remplacer**

```ada
        SEQ_IO.OPEN( LIB_FILE, SEQ_IO.IN_FILE, GET_LIB_PREFIX & PRINT_NAME( FILESYM ) );
```

**Bloc à insérer à la place**

```ada
        SEQ_IO.OPEN( LIB_FILE, SEQ_IO.IN_FILE,								--| LOT 109 : LE CATALOGUE DIT OU LIRE
		CATALOGUE.CHEMIN_DE( PRINT_NAME( FILESYM ) ) & PRINT_NAME( FILESYM ) );
```

### INTEGRER_EN_FERMETURE_DES_WITH (en-tête, dépendance directe)

**Ancre**

```ada

  end	LOAD_UNIT;
	---------


				------------------------------
```

**Bloc à remplacer**

```ada
  procedure			INTEGRER_EN_FERMETURE_DES_WITH	( UNIT :TREE )
				------------------------------
  is
  begin
```

**Bloc à insérer à la place**

```ada
  procedure			INTEGRER_EN_FERMETURE_DES_WITH	( UNIT :TREE; DIRECTE :BOOLEAN := TRUE )
				------------------------------
  is
  begin
    if  DIRECTE  then											--| LOT 109 : DEPENDANCE DIRECTE AU CATALOGUE
      CATALOGUE.NOTER_DEPENDANCE( PRINT_NAME( D( XD_LIB_NAME, UNIT ) ),					--| (L'APPEL RECURSIF NE NOTE RIEN)
			    CATALOGUE.IMAGE( DI( XD_TIMESTAMP, UNIT ) ) );
    end if;

```

### INTEGRER_EN_FERMETURE_DES_WITH (appel récursif)

**Ancre**

```ada
    declare
      SUB_WITH_SEQ		: SEQ_TYPE	:= LIST( UNIT );						--| LISTE DE UNITES WITHEES PAR L UNITE A INTEGRER
      SUB_ELEMENT		: TREE;
    begin
      while not IS_EMPTY( SUB_WITH_SEQ ) loop
        POP( SUB_WITH_SEQ, SUB_ELEMENT );
```

**Bloc à remplacer**

```ada
        INTEGRER_EN_FERMETURE_DES_WITH( D( TW_COMP_UNIT, SUB_ELEMENT ) );					--| RECURSION POUR INTEGRER CES "SOUS" UNITES
```

**Bloc à insérer à la place**

```ada
        INTEGRER_EN_FERMETURE_DES_WITH( D( TW_COMP_UNIT, SUB_ELEMENT ), DIRECTE => FALSE );			--| RECURSION POUR INTEGRER CES "SOUS" UNITES
```

### LOAD_RELOC_LIB_BLOCKS (fin)

**Ancre**

```ada

    PROCESS_WITH_CLAUSES( COMP_UNIT );							--| TRAITER LES WITH EXPLICITES EN CLAUSE POUR L UNITE
    CHARGER_CORPS_GENERIQUES( COMP_UNIT );						--| LOT 68 : CORPS DES GENERIQUES DE BIBLIOTHEQUE

    LIST( COMP_UNIT, TRANS_WITH_SEQ );
    NEW_UNIT_LIST := APPEND( NEW_UNIT_LIST, COMP_UNIT );
```

**Bloc à insérer après l'ancre**

```ada
    CATALOGUE.CLORE_DEPENDANCES( PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ) );				--| LOT 109 : LES DEPENDANCES NOTEES SONT CELLES DE CETTE UNITE
```


## `idl-write_lib.adb`

### NOTER_AU_CATALOGUE (procédure neuve, après WRITE_UNIT)

**Ancre**

```ada
    SEQ_IO.CLOSE( LIB_FILE );
    NEW_UNIT_SEQ := APPEND( NEW_UNIT_SEQ, COMP_UNIT );							--| AJOUTER A LA LISTE DES UNITES

  end	WRITE_UNIT;
	----------

```

**Bloc à insérer après l'ancre**

```ada

				------------------
  procedure			NOTER_AU_CATALOGUE	( COMP_UNIT :TREE )					--| LOT 109 : L'ENTREE D'UNE UNITE A ECRIRE
				------------------
  is
    UNITE			: constant TREE	:= D( AS_ALL_DECL, COMP_UNIT );
    GENRE			: STRING( 1 .. 2 )	:= "??";

			-----------
    function		NOM_COMPLET	( NOM :TREE )		return STRING
    is			-----------
    begin
      if  NOM.TY = DN_SELECTED  then										--| SEPARATE( A.B.C )
        return NOM_COMPLET( D( AS_NAME, NOM ) ) & '.' & NOM_COMPLET( D( AS_DESIGNATOR, NOM ) );
      elsif  A_ATTRIBUT( LX_SYMREP, NOM )  then
        return PRINT_NAME( D( LX_SYMREP, NOM ) );
      end if;
      return "?";

    end	NOM_COMPLET;
	-----------

			-----
    function		SORTE		( DECL :TREE; USUELLE :CHARACTER )	return CHARACTER
    is			-----
    begin
      if  D( AS_UNIT_KIND, DECL ).TY = DN_INSTANTIATION  then
        return 'I';
      end if;
      return USUELLE;

    end	SORTE;
	-----

  begin
    case UNITE.TY is
      when DN_PACKAGE_DECL		=> GENRE := 'S' & SORTE( UNITE, 'P' );
      when DN_SUBPROG_ENTRY_DECL	=> GENRE := 'S' & SORTE( UNITE, 'R' );
      when DN_GENERIC_DECL		=> GENRE := "SG";
      when DN_PACKAGE_BODY		=> GENRE := "CP";
      when DN_SUBPROGRAM_BODY		=> GENRE := "CR";
      when DN_SUBUNIT		=>
        case D( AS_SUBUNIT_BODY, UNITE ).TY is
	  when DN_PACKAGE_BODY	=> GENRE := "UP";
	  when DN_SUBPROGRAM_BODY	=> GENRE := "UR";
	  when DN_TASK_BODY		=> GENRE := "UT";
	  when others		=> null;
        end case;
      when others			=> null;
    end case;

    if  UNITE.TY = DN_SUBUNIT  then
      CATALOGUE.NOTER_UNITE( FICHIER   => PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ),
			 NOM       => NOM_COMPLET( D( AS_NAME, UNITE ) ) & '.'
					& NOM_COMPLET( D( AS_SOURCE_NAME, D( AS_SUBUNIT_BODY, UNITE ) ) ),
			 GENRE     => GENRE,
			 EMPREINTE => CATALOGUE.IMAGE( DI( XD_TIMESTAMP, COMP_UNIT ) ) );
    else
      CATALOGUE.NOTER_UNITE( FICHIER   => PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ),
			 NOM       => NOM_COMPLET( D( AS_SOURCE_NAME, UNITE ) ),
			 GENRE     => GENRE,
			 EMPREINTE => CATALOGUE.IMAGE( DI( XD_TIMESTAMP, COMP_UNIT ) ) );
    end if;

  end	NOTER_AU_CATALOGUE;
	------------------

```

### WRITE_LIB (boucle neuve avant TRAITE_LES_UNITES_DE_COMPILATION)

**Ancre**

```ada
  declare
    USER_ROOT		: TREE		:= D( XD_USER_ROOT, TREE_ROOT );				--| RETIRER LA RACINE UTILISATEUR
    COMPILATION		: TREE		:= D( XD_STRUCTURE, USER_ROOT );				--| EN EXTRAIRE LA COMPILATION
    COMP_UNIT_SEQ		: SEQ_TYPE	:= LIST( D( AS_COMPLTN_UNIT_S, COMPILATION ) );			--| PUIS LA LISTE D UNITES DE COMPILATION
    COMP_UNIT		: TREE;
  begin
```

**Bloc à insérer après l'ancre**

```ada
				---------------------------
				NOTE_LES_UNITES_AU_CATALOGUE:								--| LOT 109 : AVANT TOUTE RECOPIE, QUI MARQUE LES NOEUDS D'ORIGINE
    declare													--| (SYMBOLES PARTAGES ENTRE LES UNITES D'UNE COMPILATION COMPRIS)
      A_NOTER		: SEQ_TYPE	:= COMP_UNIT_SEQ;
    begin
      while  not IS_EMPTY( A_NOTER )  loop
        POP( A_NOTER, COMP_UNIT );
        if  D( AS_ALL_DECL, COMP_UNIT ).TY /= DN_VOID  then
	  NOTER_AU_CATALOGUE( COMP_UNIT );
        end if;
      end loop;
    end	NOTE_LES_UNITES_AU_CATALOGUE;
	---------------------------

```

### WRITE_LIB (fin)

**Ancre**

```ada
    end loop	TRAITE_LES_UNITES_DE_COMPILATION;
		--------------------------------

    LIST( D( AS_COMPLTN_UNIT_S, COMPILATION ), NEW_UNIT_SEQ );						--| REMPLACER LA LISTE DES UNITES PAR CELLE DES COMPACTEES, SERA ECRIT A LA FERMETURE DU FICHIER ARBRE
  end;

```

**Bloc à insérer après l'ancre**

```ada
  CATALOGUE.ECRIRE;												--| LOT 109 : LES UNITES ECRITES SONT AU CATALOGUE
```


## `idl.adb`

### clause de contexte

**Ancre**

```ada
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

with SYSTEM, UNCHECKED_CONVERSION;
with TEXT_IO;
use  TEXT_IO;
```

**Bloc à insérer après l'ancre**

```ada
with CATALOGUE;										--| LOT 109 : CATALOGUE DE BIBLIOTHEQUE, VU DES SOUS-UNITES
```


## `tlaloc.adb`

### en-tête (commentaire) et clause de contexte

**Ancre**

```ada
		--
		-- TLALOC HELP [verb]
		-- TLALOC COMPILE [/PROJECT=dir] [/STOP_PHASE[=WRITELIB|SYNTAX|LIB|SEMANTICS|EXPAND]] source
		-- TLALOC BIND    [/PROJECT=dir] unit			-- writes the fasmg main .fas
		-- TLALOC DUMP    [/PROJECT=dir] [/FORMAT[=U|P|A]]	-- DIANA tree of $$$.TMP
		-- TLALOC CODE    [/PROJECT=dir] [/TARGET_CPU=X86_64|ARM64|RISCV64] [/MAP] unit
```

**Bloc à remplacer**

```ada
		--
		-- /PROJECT : directory holding ADA__LIB, relative to the executable or
		-- absolute, default "./". SOURCE is relative to the project or absolute.
		-- COMPILE without /STOP_PHASE is the full compilation (old option W) ;
		-- /STOP_PHASE alone stops after the library write without coding (old w).

with TEXT_IO, CALENDAR;
use  TEXT_IO, CALENDAR;
with IDL, EXPANDER, TARGET_CODE, CLI;
```

**Bloc à insérer à la place**

```ada
		-- TLALOC LIST    [/PROJECT=dir] [/DEPEND] [unit]	-- library catalogue ADA__LIB.CAT
		--
		-- /PROJECT : directory holding ADA__LIB, relative to the executable or
		-- absolute, default "./". SOURCE is relative to the project or absolute.
		-- COMPILE without /STOP_PHASE is the full compilation (old option W) ;
		-- /STOP_PHASE alone stops after the library write without coding (old w).

with TEXT_IO, CALENDAR;
use  TEXT_IO, CALENDAR;
with IDL, EXPANDER, TARGET_CODE, CLI, CATALOGUE;
```

### DEFINE_LANGUAGE

**Ancre**

```ada
    ADD_VERB( "CODE" );
    ADD_QUALIFIER( "TARGET_CPU", "X86_64,ARM64,RISCV64", DEFAULT=> "X86_64" );
    ADD_QUALIFIER( "TARGET_OS", "LINUX,WINDOWS", DEFAULT=> "LINUX" );
    ADD_QUALIFIER( "MAP" );
    ADD_PARAMETER( "UNIT" );

```

**Bloc à insérer après l'ancre**

```ada
    ADD_VERB( "LIST" );											--| lot 109 : library catalogue
    ADD_QUALIFIER( "DEPEND" );
    ADD_PARAMETER( "UNIT", REQUIRED=> FALSE );

```

### DO_COMPILE

**Ancre**

```ada
	end if;
      end CHEMIN_TEXTE;

    begin
      START_TIME := CLOCK;

```

**Bloc à insérer après l'ancre**

```ada
      CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );					--| lot 109 : the catalogue is read before, written by WRITE_LIB
      CATALOGUE.NOTER_SOURCE( SOURCE );								--| source name as given, relative to the project

```

### DO_LIST (procédure neuve, avant DO_DUMP)

**Ancre**

```ada

  end	DO_BIND;
	-------


			-------
```

**Bloc à insérer après l'ancre**

```ada
  procedure		DO_LIST
  is			-------
    -- Units of the library, from its catalogue ; /DEPEND adds their direct dependences.
  begin
    CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );
    if  STATUS_OF( "UNIT" ) = PRESENT  then
      CATALOGUE.LISTER( MOTIF=> GET_VALUE( "UNIT" ), DEPENDANCES=> IS_PRESENT( "DEPEND" ) );
    else
      CATALOGUE.LISTER( DEPENDANCES=> IS_PRESENT( "DEPEND" ) );
    end if;

  end	DO_LIST;
	-------


			-------
```

### TLALOC (aiguillage et traite-exceptions)

**Ancre**

```ada
  begin
    if    VERB = "HELP"    then DO_HELP;
    elsif VERB = "COMPILE" then DO_COMPILE;
    elsif VERB = "BIND"    then DO_BIND;
    elsif VERB = "DUMP"    then DO_DUMP;
    elsif VERB = "CODE"    then DO_CODE;
```

**Bloc à remplacer**

```ada
    end if;
  end;

exception
  when CLI.COMMAND_ERROR =>
    PUT_LINE( "TLALOC: " & CLI.ERROR_MESSAGE );
    CLI.COMMAND_DEFINE.SHOW_SYNTAX;
```

**Bloc à insérer à la place**

```ada
    elsif VERB = "LIST"    then DO_LIST;
    end if;
  end;

exception
  when CLI.COMMAND_ERROR =>
    PUT_LINE( "TLALOC: " & CLI.ERROR_MESSAGE );
    CLI.COMMAND_DEFINE.SHOW_SYNTAX;
  when CATALOGUE.FORMAT_INCONNU =>										--| lot 109 : message already printed by CATALOGUE.OUVRIR
    null;
```


## `idl-par_phase.adb`

### GET_TOKEN.GET_SOURCE_LINE

**Ancre**

```ada
    procedure			GET_SOURCE_LINE
				---------------
    is
    begin
      LINE_COUNT := LINE_COUNT + 1;									--| ON VA PRENDRE UNE LIGNE DE PLUS
      GET_LINE( IFILE, SLINE.BDY, SLINE.LEN );
```

**Bloc à insérer après l'ancre**

```ada
      CATALOGUE.HACHER_LIGNE( SLINE.BDY( 1 .. SLINE.LEN ) );					--| LOT 109 : EMPREINTE DU TEXTE SOURCE
```

