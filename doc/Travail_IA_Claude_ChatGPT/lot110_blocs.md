# Lot 110 — bibliothèque, étape 2a : cohérence par empreintes (branchements)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `idl-lib_phase.adb`

### LIB_PHASE (déclarations : compteur et liste des LIB_INFO retirés)

**Ancre**

```ada
separate ( IDL )

					---------
procedure					LIB_PHASE
is					---------

```

**Bloc à remplacer**

```ada
  INITIAL_TIMESTAMP		: INTEGER;
  CUR_TIMESTAMP		: INTEGER;
  LIB_INFO_SEQ		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);					--| LISTE DES NOEUDS LIB_INFO

  GENERIC_LIST		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
  LOADED_UNIT_LIST		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);

  NEW_UNIT_LIST		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
  TRANS_WITH_SEQ		: SEQ_TYPE;								--| LISTE FERMETURE TRANSITIVE DES "WITH" D UNE UNITE DE LA COMPILATION
  CORPS_ANCETRE		: TREE		:= TREE_VOID;						--| LOT 68 : CORPS ANCETRE D'UNE SOUS-UNITE (NI COPIE NI REMIS A ZERO)

  CHTABLE			: constant STRING( 1..32 ) := "0123456789ABCDEFGHJKLMNPRSTVWXYZ";

  DEBUG_LIB		: BOOLEAN := FALSE;								--| POUR DEVERMINAGE

  procedure READ_LIB_CTL_FILE;
  procedure REGENERATE_LIB_CTL_FILE;
```

**Bloc à insérer à la place**

```ada
  GENERIC_LIST		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
  LOADED_UNIT_LIST		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);

  NEW_UNIT_LIST		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
  TRANS_WITH_SEQ		: SEQ_TYPE;								--| LISTE FERMETURE TRANSITIVE DES "WITH" D UNE UNITE DE LA COMPILATION
  CORPS_ANCETRE		: TREE		:= TREE_VOID;						--| LOT 68 : CORPS ANCETRE D'UNE SOUS-UNITE (NI COPIE NI REMIS A ZERO)

  DEBUG_LIB		: BOOLEAN := FALSE;								--| POUR DEVERMINAGE

```

### START_LIB_PHASE (lecture du fichier de contrôle retirée)

**Ancre**

```ada
      COMP_UNIT		: TREE;
      SRC_NAME		: constant STRING		:= PRINT_NAME( D( XD_SOURCENAME, USER_ROOT ) );
    begin

      if  SRC_NAME = "_standrd.ads"  then goto FINISH; end if;

```

**Bloc à remplacer**

```ada
      READ_LIB_CTL_FILE;
```

**Bloc à insérer à la place**

```ada
(rien)
```

### START_LIB_PHASE (réécriture du fichier de contrôle retirée)

**Ancre**

```ada
	LOAD_RELOC_LIB_BLOCKS( COMP_UNIT );
        end if;
      end loop	LOAD_RELOC_LIB_BLOCKS_ALL_COMP_UNITS;
		------------------------------------

      LIST( D( AS_COMPLTN_UNIT_S, COMPILATION ), NEW_UNIT_LIST );
```

**Bloc à remplacer**

```ada
      if  DI( XD_ERR_COUNT, TREE_ROOT ) = 0  then
        REGENERATE_LIB_CTL_FILE;
      end if;

```

**Bloc à insérer à la place**

```ada
(rien)
```

### READ_LIB_CTL_FILE et REGENERATE_LIB_CTL_FILE retirées ; MAKE_FILE_SYM réduite

**Ancre**

```ada

end	START_LIB_PHASE;
	---------------



```

**Bloc à remplacer**

```ada
				-----------------
	procedure			READ_LIB_CTL_FILE
				-----------------
  is
    FCTL			: TEXT_IO.FILE_TYPE;							--| FICHIER DE CONTOLE DE LA LIBRAIRIE
    LIB_CHAR		: CHARACTER;
    DUMMY_CHAR		: CHARACTER;
    LIB_NUM		: INTEGER;
    LIB_SHORT		: STRING( 1 .. 256 );							--| NOM COURT INTERNE DE LIBRAIRIE POUR L'UNITE
    LIB_TEXT_1		: STRING( 1 .. 256 );							--| POUR LE NOM D'UNITE (NON SEPAREE) OU D'UNITE PARENTE (POUR UNITE SEPAREE)
    LIB_TEXT_2		: STRING( 1 .. 256 );							--| $ POUR UNITE NON SEPAREE, NOM D'UNITE SEPAREE SINON
    LIB_SHORT_LENGTH	: INTEGER;
    LIB_TEXT_1_LENGTH	: INTEGER;
    LIB_TEXT_2_LENGTH	: INTEGER;
    LIB_INFO		: TREE;
    use IDL.INT_IO;
  begin

    declare
      ACCES_LIB_CTL		:constant STRING	:= IDL.LIB_PATH( 1..LIB_PATH_LENGTH ) & "ADA__LIB.CTL";
    begin
      OPEN( FCTL, IN_FILE, ACCES_LIB_CTL );
    exception
      when NAME_ERROR =>
        CREATE    ( FCTL, OUT_FILE, ACCES_LIB_CTL );
        PUT       ( FCTL, "T " );
        INT_IO.PUT( FCTL, 1, 0 );
        NEW_LINE  ( FCTL );
        PUT_LINE  ( "File " & ACCES_LIB_CTL & " created" );
        CLOSE     ( FCTL );
        OPEN      ( FCTL, IN_FILE, ACCES_LIB_CTL );
    end;

    loop
      GET( FCTL, LIB_CHAR );
      if  LIB_CHAR = 'T'  then
        GET( FCTL, LIB_NUM );
        INITIAL_TIMESTAMP := LIB_NUM;
        CUR_TIMESTAMP     := LIB_NUM;
        exit;									--| SORTIR DE LA BOUCLE, C'EST LA DERNIERE LIGNE DU FICHIER CONTROLE

      elsif  LIB_CHAR = 'P'  then							--| LIGNE CHEMIN DE LA LIBRAIRIE (PATH)
        SKIP_LINE( FCTL );								--| SAUTER (INUTILE ICI)

      elsif  LIB_CHAR = 'S'  or  LIB_CHAR = 'U'  then					--| LIGNE U OU S (UNITE OU UNITE SEPAREE
        GET      ( FCTL, DUMMY_CHAR );							--| PASSER LE BLANC
        GET_LINE ( FCTL, LIB_SHORT, LIB_SHORT_LENGTH );					--| LIRE LE NOM COURT
        GET_LINE ( FCTL, LIB_TEXT_1, LIB_TEXT_1_LENGTH );					--| LIRE LE NOM D'UNITE (SI PAS SEPAREE) OU LE NOM DE PARENTE (SI UNITE SEPAREE)
        if  LIB_CHAR = 'U'  then							--| LIGNE U (UNSEPARATED UNIT, LES UNITES NON "SEPARATE")
	LIB_TEXT_2( 1..1 ) := "$";							--| NOM SECONDAIRE EN $
	LIB_TEXT_2_LENGTH := 1;							--| LONGUEUR EGALE A UN
        elsif  LIB_CHAR = 'S'  then							--| LIGNE S (SEPARATED UNIT, LES UNITES "SEPARATE")
	GET_LINE( FCTL, LIB_TEXT_2, LIB_TEXT_2_LENGTH );					--| LIRE LE NOM D'UNITE SEPAREE (PAS CONFONDRE AVEC LE NOM DE SA PARENTE ! )
        else									--| AUTRE PREMIER CARACTERE
	PUT_LINE( "FICHIER DE CONTROLE LIBRAIRIE MAL FORME : LETTRE TYPE LIGNE INCONNUE" );	--| ERREUR SUR LE PREMIER CARACTERE
	raise PROGRAM_ERROR;
        end if;

        LIB_INFO := MAKE( DN_LIB_INFO );						--| FABRIQUER UN NOEUD LIB_INFO
        D( XD_SHORT, LIB_INFO, STORE_SYM( LIB_SHORT( 1 .. LIB_SHORT_LENGTH ) ) );		--| NOM COURT (INTERNE A LA LIBRAIRIE)
        D( XD_PRIMARY, LIB_INFO, STORE_SYM( LIB_TEXT_1( 1 .. LIB_TEXT_1_LENGTH ) ) );		--| NOM LONG (D'UNITE SI NON SEPAREE, D'UNITE PARENTE DE SEPAREE SINON)
        D( XD_SECONDARY, LIB_INFO, STORE_SYM( LIB_TEXT_2( 1.. LIB_TEXT_2_LENGTH ) ) );		--| $ SI UNITE NON SEPAREE, NOM D'UNITE SEPAREE SINON
        LIB_INFO_SEQ := APPEND( LIB_INFO_SEQ, LIB_INFO );					--| AJOUTER A LA LISTE DES NOEUDS LIB_INFO
      end if;
    end loop;

    CLOSE( FCTL );									--| FERMER LE FICHIER CONTROLE LIBRAIRIE

  end	READ_LIB_CTL_FILE;
	-----------------



				-----------------------
	procedure			REGENERATE_LIB_CTL_FILE
				-----------------------
is

    FCTL			: TEXT_IO.FILE_TYPE;							--| FICHIER CONTROLE
    LIB_PREFIX		: constant STRING		:= GET_LIB_PREFIX;
  begin
    CREATE( FCTL, OUT_FILE, IDL.LIB_PATH( 1..LIB_PATH_LENGTH ) & "ADA__LIB.CTL" );				--| RECREER LE FICHIER CONTROLE
    if  LIB_PREFIX'LENGTH /= 0  then									--| S'IL Y A UNE LIGNE DE PREFIXE LIBRAIRIE (CHEMIN DE CELLE-CI)
      PUT_LINE( FCTL, "P " & LIB_PREFIX );								--| METTRE LA LIGNE P (PREFIXE CHEMIN DU REPERTOIRE LIBRAIRIE)
    end if;

    declare
      LINFO_SEQ		: SEQ_TYPE	:= LIB_INFO_SEQ;						--| LISTE DES NOEUDS LIB_INFO
      LIB_INFO		: TREE;
    begin
      while  not IS_EMPTY( LINFO_SEQ )  loop								--| TANT QUE LA LISTE DES LIB_INFO EST NON VIDE
        POP( LINFO_SEQ, LIB_INFO );									--| EXTRAIRE UN LIB_INFO
        declare
	EXTEN		: TREE		:= D( XD_SECONDARY, LIB_INFO );				--| LIRE LE NOM SECONDAIRE (NOM D'UNITE SEPAREE OU SIMPLE $ POUR LES AUTRES NON SEPAREES)
	DOLLAR		: TREE		:= STORE_SYM( "$" );					--| STOCKER/RETROUVER LE SYMBOLE $
        begin
	if  EXTEN = DOLLAR  then									--| SI SECONDAIRE $ (UNITE NON SEPAREE)
	  PUT( FCTL, "U ");										--| LIGNE U (UNSEPARATED UNIT)
	  PUT_LINE( FCTL, PRINT_NAME ( D( XD_SHORT,   LIB_INFO ) ) );					--| NOM COURT INTERNE
	  PUT_LINE( FCTL, PRINT_NAME ( D( XD_PRIMARY, LIB_INFO ) ) );					--| ET NOM PRIMAIRE (NOM COMPLET DE L'UNITE)
	else
	  PUT( FCTL, "S ");										--| LIGNE S (SEPARATED UNIT)
	  PUT_LINE( FCTL, PRINT_NAME ( D( XD_SHORT,     LIB_INFO ) ) );					--| NOM COURT
	  PUT_LINE( FCTL, PRINT_NAME ( D( XD_PRIMARY,   LIB_INFO ) ) );					--| NOM PRIMAIRE D'UNITE PARENTE DE SEPAREE
	  PUT_LINE( FCTL, PRINT_NAME ( D( XD_SECONDARY, LIB_INFO ) ) );					--| NOM D'UNITE SEPAREE DANS CE CAS
	end if;
        end;
      end loop;
    end;

    PUT( FCTL, "T " );										--| LIGNE T (ESTAMPILLE "TEMPS" OU No DE MODIFICATION)
    INT_IO.PUT( FCTL, CUR_TIMESTAMP, 0 );								--| INDICE TEMPOREL
    NEW_LINE( FCTL );										--| PASSER A LA LIGNE
    CLOSE( FCTL );											--| FERMER LE FICHIER DE CONTROLE LIBRAIRIE


  end	REGENERATE_LIB_CTL_FILE;
	-----------------------



				-------------
	function			MAKE_FILE_SYM		( PRI, SEC :STRING ) return TREE
				-------------
is
    BASE_UNIT_SYM		: TREE;
    SECSYM		: TREE;
    TEMP_INFO_SEQ		: SEQ_TYPE;
    LIB_INFO		: TREE;
    EXTEN			: STRING( 1 .. 4 );
    FILESYM		: TREE;
  begin

if debug_lib then put_line( "make_file_sym avec pri=" & PRI
& " sec=" & SEC
); end if;

    if  SEC = ".DCL"  or else  SEC = ".BDY"  or else  SEC = ".SUB"  then					--| UNITES DE COMPILATION SPEC / CORPS
      return STORE_SYM( NOM_DE_FICHIER( PRI ) & SEC );							--| STOCKER LE NOM.EXT ET RETOURNER LE SYMBOLE (LOT 76 : NOM REDUIT)
    else												--| SOUS UNITE SEPAREE D'UNE UNITE DE LIBRAIRIE
      SECSYM := STORE_SYM( SEC );									--| STOCKER LE NOM DE CORPS SEPARE
      EXTEN := ".SUB";
    end if;
    BASE_UNIT_SYM := STORE_SYM( PRI );									--| STOCKER LE NOM PRIMAIRE

    TEMP_INFO_SEQ := LIB_INFO_SEQ;									--| LISTE DES LIB_INFO
    while  not IS_EMPTY( TEMP_INFO_SEQ )  loop								--| TANT QU'IL Y EN A
      POP( TEMP_INFO_SEQ, LIB_INFO );									--| EXTRAIRE UN LIB_INFO
      if  D( XD_PRIMARY, LIB_INFO ) = BASE_UNIT_SYM							--| CONTIENT UN MEME NOM LONG
	and then D( XD_SECONDARY, LIB_INFO ) = SECSYM							--| AVEC LA MEME EXTENSION
      then
        return STORE_SYM( PRINT_NAME( D( XD_SHORT, LIB_INFO ) ) & EXTEN );					--| RETOURNER LE NOM COURT AVEC EXTENSION CORRESPONDANT
      end if;
    end loop;

    declare
      FILETEXT		: STRING( 1 .. 8 )		:= "$$$$$$$$";					--| CHAINE DE 8 CARACTERES
      NUM_WORK		: INTEGER;
    begin
      NUM_WORK := PRI'LENGTH;										--| LONGUEUR DU NOM
      if NUM_WORK > 4 then										--| DEPASSE 4 CARACTERES
        NUM_WORK := 4;										--| LIMITER A 4
      end if;
      FILETEXT( 1..NUM_WORK ) := PRI( PRI'FIRST..PRI'FIRST+NUM_WORK-1 );					--| REPORTER LE NOM
      NUM_WORK := CUR_TIMESTAMP + 1;									--| ESTAMPILLE DE TEMPS INCREMENTEE
      for  I in reverse 6 .. 8  loop									--| DE 8 A 6 A REBOURS
        FILETEXT( I ) := CHTABLE( NUM_WORK mod 32 + 1 );							--| COMPLETER LES 4 (AU PLUS) CARACTERES DE NOM PAR DES CARACTERES CHOISIS DANS LA TABLE
        NUM_WORK := NUM_WORK / 32;
      end loop;

      FILESYM := STORE_SYM( FILETEXT & EXTEN );								--| STOCKER CE SYMBOLE ARTIFICIEL
      LIB_INFO := MAKE( DN_LIB_INFO );									--| FABRIQUER UN LIB_INFO
      D( XD_SHORT, LIB_INFO, STORE_SYM( FILETEXT ) );							--| Y PORTER LE SYMBOLE
    end;
    D( XD_PRIMARY, LIB_INFO, BASE_UNIT_SYM );								--| Y PORTER AUSSI LE SYMBOLE NOM PRIMAIRE (NOM D'UNITE OU D'UNITE PARENTE DE SEPAREE)
    D( XD_SECONDARY, LIB_INFO, SECSYM );								--| PORTER LE $ (UNITES NON SEPAREES) OU LE NOM D'UNITE SEPAREE
    LIB_INFO_SEQ := APPEND( LIB_INFO_SEQ, LIB_INFO );							--| CHAINER LE LIB_INFO
    return FILESYM;
```

**Bloc à insérer à la place**

```ada
				-------------
	function			MAKE_FILE_SYM		( PRI, SEC :STRING ) return TREE
				-------------
is													--| LOT 110 : LES NOMS COURTS $$$ ET ADA__LIB.CTL SONT RETIRES
  begin
    return STORE_SYM( NOM_DE_FICHIER( PRI ) & SEC );							--| NOM.EXT (LOT 76 : NOM REDUIT)
```

### LOAD_UNIT (déclarations)

**Ancre**

```ada
	function			LOAD_UNIT			( FILESYM_ARG :TREE ) return TREE
				---------
  is
    FILESYM		: TREE		:= FILESYM_ARG;
    UNIT			: TREE		:= TREE_VOID;
    DELTA_PG_OLD_TO_NEW	: INTEGER;
```

**Bloc à remplacer**

```ada
    UNIT_TIMESTAMP		: INTEGER;
```

**Bloc à insérer à la place**

```ada
(rien)
```

### LOAD_UNIT (après la lecture des pages)

**Ancre**

```ada

  begin
    if  not IS_EMPTY( LIST( FILESYM ) )  then
      UNIT := HEAD( LIST( FILESYM ) );
      return UNIT;
    end if;
```

**Bloc à insérer après l'ancre**

```ada

    if  not CATALOGUE.EST_A_JOUR( PRINT_NAME( FILESYM ) )  then						--| LOT 110 : LE CATALOGUE FAIT FOI ; ABSENTE OU OBSOLETE,
      return TREE_VOID;										--| L'UNITE N'EST PAS CHARGEE (L'APPELANT DIT POURQUOI)
    end if;
```

### LOAD_WITHED_UNIT (contrôle des estampilles retiré)

**Ancre**

```ada

    declare
      OLD_EXAMPLE_PTR	: TREE	:= D( XD_LIB_NAME, UNIT );
    begin
      DELTA_PG_OLD_TO_NEW := INTEGER( UNIT.PG ) - INTEGER( OLD_EXAMPLE_PTR.PG );
    end;
```

**Bloc à remplacer**

```ada
    UNIT_TIMESTAMP := DI( XD_TIMESTAMP, UNIT );
```

**Bloc à insérer à la place**

```ada
(rien)
```

### LOAD_UNIT (le catalogue fait foi)

**Ancre**

```ada
        RELOCATED_WUNIT	: constant TREE	:= OFFSET	  ( WUNIT_OLD_PLACE );
        OLD_TW_FILENAME	: constant TREE	:= D( TW_FILENAME, RELOCATED_WUNIT );
        NEW_TW_FILENAME	: constant TREE	:= OFFSET	  ( OLD_TW_FILENAME );
        TW_FILENAME_SYM	: constant TREE	:= STORE_SYM( PRINT_NAME( NEW_TW_FILENAME ) );
        TW_UNIT		: constant TREE	:= LOAD_UNIT( TW_FILENAME_SYM );
      begin
```

**Bloc à remplacer**

```ada
        if TW_UNIT = TREE_VOID then raise NAME_ERROR; end if;

        if DI( XD_TIMESTAMP, TW_UNIT ) >= UNIT_TIMESTAMP then
	PUT_LINE( "ANOMALIE : "
		& PRINT_NAME( D( XD_LIB_NAME, TW_UNIT ) )
		& " (time stamp=" & INTEGER'IMAGE( DI( XD_TIMESTAMP, TW_UNIT ) ) & ')'
		& " PAS ANTERIEURE A "
		& PRINT_NAME( FILESYM )
		& " (time stamp=" & INTEGER'IMAGE( UNIT_TIMESTAMP ) & ')' );
	raise NAME_ERROR;
        end if;
```

**Bloc à insérer à la place**

```ada
        if TW_UNIT = TREE_VOID then raise NAME_ERROR; end if;						--| LOT 110 : PLUS D'ESTAMPILLES A COMPARER, L'UNITE DEMANDEE
												--| EST A JOUR, DONC TOUTE SA FERMETURE AUSSI
```

### ABSENCE (fonction neuve, après LOAD_UNIT)

**Ancre**

```ada
    return LOAD_UNIT( MAKE_FILE_SYM( PRI, SEC ) );

  end	LOAD_UNIT;
	---------


```

**Bloc à remplacer**

```ada
				------------------------------
  procedure			INTEGRER_EN_FERMETURE_DES_WITH	( UNIT :TREE; DIRECTE :BOOLEAN := TRUE )
				------------------------------
  is
  begin
    if  DIRECTE  then											--| LOT 109 : DEPENDANCE DIRECTE AU CATALOGUE
      CATALOGUE.NOTER_DEPENDANCE( PRINT_NAME( D( XD_LIB_NAME, UNIT ) ),					--| (L'APPEL RECURSIF NE NOTE RIEN)
			    CATALOGUE.IMAGE( DI( XD_TIMESTAMP, UNIT ) ) );
```

**Bloc à insérer à la place**

```ada
				-------
	function		ABSENCE			( PRI, SEC :STRING; INTROUVABLE :STRING ) return STRING
				-------
  is													--| LOT 110 : MESSAGE POUR UNE UNITE NON CHARGEE
    FICHIER		:constant STRING	:= PRINT_NAME( MAKE_FILE_SYM( PRI, SEC ) );
  begin
    if  CATALOGUE.EST_OBSOLETE( FICHIER )  then								--| OBSOLETE (LRM 10.3) : DIRE QUELLE UNITE A CHANGE
      return "UNIT " & FICHIER & " IS OBSOLETE - " & CATALOGUE.CAUSE( FICHIER );
    end if;
    return INTROUVABLE;

  end	ABSENCE;
	-------


				------------------------------
  procedure			INTEGRER_EN_FERMETURE_DES_WITH	( UNIT :TREE; DIRECTE :BOOLEAN := TRUE )
				------------------------------
  is
  begin
    if  DIRECTE  then											--| LOT 109 : DEPENDANCE DIRECTE AU CATALOGUE
      CATALOGUE.NOTER_DEPENDANCE( PRINT_NAME( D( XD_LIB_NAME, UNIT ) ) );					--| (L'APPEL RECURSIF NE NOTE RIEN)
```

### INTEGRER_EN_FERMETURE_DES_WITH

**Ancre**

```ada
	  ANC_UNIT := LOAD_UNIT( ANCESTOR_NAME, ".BDY" );							--| SEPARE D UN PAQUET, CHARGER AUSSI LE CORPS
	  CORPS_ANCETRE := ANC_UNIT;
	end if;
        end if;

        if ANC_UNIT = TREE_VOID then
```

**Bloc à remplacer**

```ada
	ERROR( PARENT_NAME_OUT_USED, "ANCETRE INTROUVABLE - "& ANCESTOR_NAME);				--| LE DCL OU LE BDY N A PAS ETE TROUVE/CHARGE
```

**Bloc à insérer à la place**

```ada
	ERROR( PARENT_NAME_OUT_USED,									--| LE DCL OU LE BDY N A PAS ETE TROUVE/CHARGE
	       ABSENCE( ANCESTOR_NAME, ".DCL",								--| LOT 110 : OU IL EST OBSOLETE
			ABSENCE( ANCESTOR_NAME, ".BDY", "ANCETRE INTROUVABLE - " & ANCESTOR_NAME ) ) );
```

### INCLUDE_PARENT (ancêtre, puis parent)

**Ancre**

```ada
	declare
	  TEST_UNIT	: TREE	:= LOAD_UNIT( FILE_CHN( 1.. FILE_CHN_L ), ".SUB" );
	begin


	  if TEST_UNIT = TREE_VOID then
```

**Bloc à remplacer**

```ada
	    ERROR( PARENT_NAME_OUT_USED, "SOUS-UNITE ANCETRE INTROUVABLE - "
		& PRINT_NAME( D( LX_SYMREP, PARENT_SYM ) ) );
```

**Bloc à insérer à la place**

```ada
	    ERROR( PARENT_NAME_OUT_USED,									--| LOT 110 : INTROUVABLE OU OBSOLETE
		   ABSENCE( FILE_CHN( 1.. FILE_CHN_L ), ".SUB",
			    "SOUS-UNITE ANCETRE INTROUVABLE - " & PRINT_NAME( D( LX_SYMREP, PARENT_SYM ) ) ) );
```

### PROCESS_WITH_CLAUSES

**Ancre**

```ada
	else
	  UNIT := LOAD_UNIT( PRINT_NAME( D( LX_SYMREP, WITH_NAME ) ), ".DCL" );				--| CHARGER L UNITE WITHEE
	end if;
	if not A_ATTRIBUT( LX_SYMREP, WITH_NAME ) then
	  null;
	elsif UNIT = TREE_VOID then									--| ECHEC
```

**Bloc à remplacer**

```ada
	  ERROR( D( LX_SRCPOS, WITH_NAME ),
		"WITHED UNIT NOT FOUND - " & PRINT_NAME( D( LX_SYMREP, WITH_NAME ) )
		);
	  D( SM_DEFN, WITH_NAME, TREE_VOID );								--| RIEN DANS LE WITH_NAME.SM_DEFN

	elsif DI( XD_TIMESTAMP, UNIT) = CUR_TIMESTAMP then
```

**Bloc à insérer à la place**

```ada
	  ERROR( D( LX_SRCPOS, WITH_NAME ),								--| LOT 110 : INTROUVABLE OU OBSOLETE
		 ABSENCE( PRINT_NAME( D( LX_SYMREP, WITH_NAME ) ), ".DCL",
			  "WITHED UNIT NOT FOUND - " & PRINT_NAME( D( LX_SYMREP, WITH_NAME ) ) ) );
	  D( SM_DEFN, WITH_NAME, TREE_VOID );								--| RIEN DANS LE WITH_NAME.SM_DEFN

	elsif  UNIT = COMP_UNIT  then									--| LOT 110 : RECONNUE PAR SON NOEUD
```

### LOAD_RELOC_LIB_BLOCKS (TREAT_BODY_SPEC : charger la spécification)

**Ancre**

```ada

				TREAT_BODY_SPEC:

      declare
        UNIT_PRI		: constant STRING		:= PRINT_NAME( D( LX_SYMREP, SON_1( UNIT_BODY ) ) );	--| LE AS_NAME POUR CHERCHER LA SPEC
      begin
```

**Bloc à remplacer**

```ada
        SPC_UNIT := LOAD_UNIT( UNIT_PRI, ".DCL" );
```

**Bloc à insérer à la place**

```ada
        if  IS_EMPTY( LIST( MAKE_FILE_SYM( UNIT_PRI, ".DCL" ) ) )						--| LOT 110 : UN .DCL DE BIBLIOTHEQUE QUI EST UN CORPS DE
	  and then  CATALOGUE.GENRE( PRINT_NAME( MAKE_FILE_SYM( UNIT_PRI, ".DCL" ) ) ) = "CR"		--| SOUS-PROGRAMME TENANT LIEU DE SPECIFICATION N'EST PAS UNE
        then											--| SPECIFICATION : IL VA ETRE REMPLACE, ON NE LE CHARGE PAS
	  SPC_UNIT := TREE_VOID;
        else
	  SPC_UNIT := LOAD_UNIT( UNIT_PRI, ".DCL" );
        end if;
```

### LOAD_RELOC_LIB_BLOCKS (TREAT_BODY_SPEC : spécification absente ou obsolète)

**Ancre**

```ada
	D( SM_FIRST, SON_1( UNIT_BODY ), SON_1( D( AS_ALL_DECL, SPC_UNIT ) ) );
	D( XD_PARENT, COMP_UNIT, SPC_UNIT );						--| LA SPEC EST PARENT DU BDY

        else

	if  UNIT_KIND = DN_PACKAGE_BODY  then						--| POUR UN CORPS DE PAQUET
```

**Bloc à remplacer**

```ada
	  ERROR( D( LX_SRCPOS, COMP_UNIT ),
		"CANNOT WITH SPEC FOR " & PRINT_NAME( D( LX_SYMREP, SON_1( UNIT_BODY ) ) ) );
```

**Bloc à insérer à la place**

```ada
	  ERROR( D( LX_SRCPOS, COMP_UNIT ),								--| LOT 110 : INTROUVABLE OU OBSOLETE
		 ABSENCE( UNIT_PRI, ".DCL",
			  "CANNOT WITH SPEC FOR " & PRINT_NAME( D( LX_SYMREP, SON_1( UNIT_BODY ) ) ) ) );

	elsif  CATALOGUE.EST_OBSOLETE( PRINT_NAME( MAKE_FILE_SYM( UNIT_PRI, ".DCL" ) ) )			--| LOT 110 : DECLARATION DE SOUS-PROGRAMME OBSOLETE :
	  and then  CATALOGUE.GENRE( PRINT_NAME( MAKE_FILE_SYM( UNIT_PRI, ".DCL" ) ) ) /= "CR"		--| ELLE EST A RECOMPILER AVANT SON CORPS
	then
	  ERROR( D( LX_SRCPOS, COMP_UNIT ), ABSENCE( UNIT_PRI, ".DCL", "" ) );
```

### LOAD_RELOC_LIB_BLOCKS (l'unité en cours)

**Ancre**

```ada

if debug_lib then put_line( "with_for_one_comp_unit INCLUDES_PARENTS : unit_body = " ); PRINT_NOD.PRINT_NODE(UNIT_BODY); end if;

       TREAT_SUBUNIT_PARENTS( UNIT_BODY );						--| CHARGER TOUT CE QUI EST ENTRE LA SOUS UNITE ET SON ANCETRE Y COMPRIS
    end if;

```

**Bloc à remplacer**

```ada
    CUR_TIMESTAMP := CUR_TIMESTAMP + 1;							--| MARQUEUR TEMPOREL
    DI( XD_TIMESTAMP, COMP_UNIT, CUR_TIMESTAMP );						--| REPORTE
```

**Bloc à insérer à la place**

```ada
    DI( XD_TIMESTAMP, COMP_UNIT, 0 );							--| LOT 110 : CONSTANT, LE FICHIER DIANA EST REPRODUCTIBLE
    CATALOGUE.NOTER_EN_COURS( PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ) );				--| SES DEPENDANTS DE BIBLIOTHEQUE SONT OBSOLETES ICI
```


## `idl-write_lib.adb`

### WRITE_UNIT (empreinte de l'unité)

**Ancre**

```ada
			PREPARER_ECRITURE_PAGES_UNITE:
    declare
      FIRST_PAGE	: VPG_IDX		:= COMP_UNIT.PG;							--| PREMI�RE PAGE DE LA RECOPIE COMPACTEE
      NBR_PAGES	: NATURAL		:= NATURAL( LAST_BLOCK - FIRST_PAGE + 1 );				--| NOMBRE DE PAGES DE LA RECOPIE COMPACTEE
      POINTER	: TREE		:= (P, TY=> DN_VOID, PG=> FIRST_PAGE, LN=> 0);				--| FABRIQUER UN POINTEUR NON TYPE POUR TOUCHER LES PAGES
      INUTILE	: TREE;
```

**Bloc à remplacer**

```ada
    begin
      DI( XD_NBR_PAGES, COMP_UNIT, NBR_PAGES );								--| PORTER LE NOMBRE DE PAGES DANS LE NOEUD RACINE (DN_COMPILATION_UNIT) DE LA RECOPIE

		------------------------
		ECRIRE_LES_PAGES_D_UNITE:								--| DES OPERATIONS D'ECRITURE A CONFINER DANS LE PAGE_MANAGER
      for  I in 1 .. NBR_PAGES  loop									--| STOCKER LES PAGES
        INUTILE := DABS( 0, POINTER );									--| TOUCHER LA PAGE POUR LA FORCER DANS UNE PAGE PHYSIQUE
        SEQ_IO.WRITE( LIB_FILE, PAG( ASSOC_PAGE( POINTER.PG ) ).DATA.all );					--| ECRIRE LA PAGE
        POINTER.PG := POINTER.PG + 1;									--| PAGE SUIVANTE
      end loop	ECRIRE_LES_PAGES_D_UNITE;
		------------------------

    end	PREPARER_ECRITURE_PAGES_UNITE;
	-----------------------------

    SEQ_IO.CLOSE( LIB_FILE );
```

**Bloc à insérer à la place**

```ada
      PAGE	: A_SECTOR;									--| LOT 110 : EMPREINTE DE L'UNITE, SUR CE QUI EST ECRIT
      type DOUBLET	is array( 1 .. 2 ) of SHORT;
      DEUX	: DOUBLET;
      function TO_DOUBLET	is new UNCHECKED_CONVERSION( TREE, DOUBLET );
    begin
      CATALOGUE.COMMENCER_EMPREINTE;
      DI( XD_NBR_PAGES, COMP_UNIT, NBR_PAGES );								--| PORTER LE NOMBRE DE PAGES DANS LE NOEUD RACINE (DN_COMPILATION_UNIT) DE LA RECOPIE

		------------------------
		ECRIRE_LES_PAGES_D_UNITE:								--| DES OPERATIONS D'ECRITURE A CONFINER DANS LE PAGE_MANAGER
      for  I in 1 .. NBR_PAGES  loop									--| STOCKER LES PAGES
        INUTILE := DABS( 0, POINTER );									--| TOUCHER LA PAGE POUR LA FORCER DANS UNE PAGE PHYSIQUE
        SEQ_IO.WRITE( LIB_FILE, PAG( ASSOC_PAGE( POINTER.PG ) ).DATA.all );					--| ECRIRE LA PAGE
        PAGE := PAG( ASSOC_PAGE( POINTER.PG ) ).DATA;							--| LOT 110 : ET LA HACHER, DEUX MOTS DE 16 BITS PAR TREE
        for  L in LINE_IDX  loop
	  DEUX := TO_DOUBLET( PAGE( L ) );
	  CATALOGUE.HACHER_MOT( ( INTEGER( DEUX( 1 ) ) + 65536 ) mod 65536 );
	  CATALOGUE.HACHER_MOT( ( INTEGER( DEUX( 2 ) ) + 65536 ) mod 65536 );
        end loop;
        POINTER.PG := POINTER.PG + 1;									--| PAGE SUIVANTE
      end loop	ECRIRE_LES_PAGES_D_UNITE;
		------------------------

    end	PREPARER_ECRITURE_PAGES_UNITE;
	-----------------------------

    SEQ_IO.CLOSE( LIB_FILE );
    CATALOGUE.FIXER_EMPREINTE( PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ), CATALOGUE.EMPREINTE_CALCULEE );	--| LOT 110
```

### NOTER_AU_CATALOGUE (NOTER_LES_SOUCHES, procédure neuve)

**Ancre**

```ada
      end if;
      return USUELLE;

    end	SORTE;
	-----

```

**Bloc à insérer après l'ancre**

```ada
			-----------------
    procedure		NOTER_LES_SOUCHES	( CORPS :TREE )						--| LOT 110 : LES SOUS-UNITES QUE CE CORPS ATTEND (LRM 10.2)
    is			-----------------
      FICHIER		:constant STRING	:= PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) );
      PREFIXE		:constant STRING	:= FICHIER( FICHIER'FIRST .. FICHIER'LAST - 4 );
      ITEM_SEQ		: SEQ_TYPE;
      ITEM		: TREE;
    begin
      if  CORPS.TY /= DN_SUBPROGRAM_BODY  and then  CORPS.TY /= DN_PACKAGE_BODY  and then  CORPS.TY /= DN_TASK_BODY  then
        return;
      elsif  D( AS_BODY, CORPS ).TY /= DN_BLOCK_BODY  then
        return;
      end if;
      ITEM_SEQ := LIST( D( AS_ITEM_S, D( AS_BODY, CORPS ) ) );
      while  not IS_EMPTY( ITEM_SEQ )  loop
        POP( ITEM_SEQ, ITEM );
        if  ( ITEM.TY = DN_SUBPROGRAM_BODY  or else  ITEM.TY = DN_PACKAGE_BODY  or else  ITEM.TY = DN_TASK_BODY )
	  and then  D( AS_BODY, ITEM ).TY = DN_STUB
        then
	  CATALOGUE.NOTER_SOUCHE( FICHIER,
				  NOM_DE_FICHIER( PREFIXE & '-' & PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, ITEM ) ) ) )
				  & ".SUB" );
        end if;
      end loop;

    end	NOTER_LES_SOUCHES;
	-----------------

```

### NOTER_AU_CATALOGUE (appels)

**Ancre**

```ada
    end case;

    if  UNITE.TY = DN_SUBUNIT  then
      CATALOGUE.NOTER_UNITE( FICHIER   => PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ),
			 NOM       => NOM_COMPLET( D( AS_NAME, UNITE ) ) & '.'
					& NOM_COMPLET( D( AS_SOURCE_NAME, D( AS_SUBUNIT_BODY, UNITE ) ) ),
```

**Bloc à remplacer**

```ada
			 GENRE     => GENRE,
			 EMPREINTE => CATALOGUE.IMAGE( DI( XD_TIMESTAMP, COMP_UNIT ) ) );
    else
      CATALOGUE.NOTER_UNITE( FICHIER   => PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ),
			 NOM       => NOM_COMPLET( D( AS_SOURCE_NAME, UNITE ) ),
			 GENRE     => GENRE,
			 EMPREINTE => CATALOGUE.IMAGE( DI( XD_TIMESTAMP, COMP_UNIT ) ) );
```

**Bloc à insérer à la place**

```ada
			 GENRE     => GENRE );
      NOTER_LES_SOUCHES( D( AS_SUBUNIT_BODY, UNITE ) );
    else
      CATALOGUE.NOTER_UNITE( FICHIER   => PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ),
			 NOM       => NOM_COMPLET( D( AS_SOURCE_NAME, UNITE ) ),
			 GENRE     => GENRE );
      NOTER_LES_SOUCHES( UNITE );
```


## `tlaloc.adb`

### en-tête (commentaire)

**Ancre**

```ada
		-- TLALOC HELP [verb]
		-- TLALOC COMPILE [/PROJECT=dir] [/STOP_PHASE[=WRITELIB|SYNTAX|LIB|SEMANTICS|EXPAND]] source
		-- TLALOC BIND    [/PROJECT=dir] unit			-- writes the fasmg main .fas
		-- TLALOC DUMP    [/PROJECT=dir] [/FORMAT[=U|P|A]]	-- DIANA tree of $$$.TMP
		-- TLALOC CODE    [/PROJECT=dir] [/TARGET_CPU=X86_64|ARM64|RISCV64] [/MAP] unit
		-- TLALOC LIST    [/PROJECT=dir] [/DEPEND] [unit]	-- library catalogue ADA__LIB.CAT
```

**Bloc à insérer après l'ancre**

```ada
		-- TLALOC REMOVE  [/PROJECT=dir] unit			-- removes a unit, its body and subunits
```

### DEFINE_LANGUAGE

**Ancre**

```ada
    ADD_PARAMETER( "UNIT" );

    ADD_VERB( "LIST" );											--| lot 109 : library catalogue
    ADD_QUALIFIER( "DEPEND" );
    ADD_PARAMETER( "UNIT", REQUIRED=> FALSE );

```

**Bloc à insérer après l'ancre**

```ada
    ADD_VERB( "REMOVE" );											--| lot 110
    ADD_PARAMETER( "UNIT" );

```

### DO_BIND

**Ancre**

```ada


			-------
  procedure		DO_BIND
  is			-------
  begin
```

**Bloc à insérer après l'ancre**

```ada
    CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );						--| lot 110 : every unit the program needs must be in the
    if  not CATALOGUE.FERMETURE_A_JOUR( IDL.NOM_DE_FICHIER( GET_VALUE( "UNIT" ) ) & ".DCL" )  then			--| library and up to date, otherwise nothing is written
      PUT_LINE( "BIND : " & GET_VALUE( "UNIT" ) & " NOT BOUND" );
      return;
    end if;
```

### DO_REMOVE (procédure neuve, avant DO_DUMP)

**Ancre**

```ada
    end if;

  end	DO_LIST;
	-------


```

**Bloc à insérer après l'ancre**

```ada
			---------
  procedure		DO_REMOVE
  is			---------
    -- Removes a unit from the library : declaration, body, subunits, and their files.
  begin
    CATALOGUE.OUVRIR( IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) );
    CATALOGUE.RETIRER( GET_VALUE( "UNIT" ) );

  end	DO_REMOVE;
	---------


```

### TLALOC (aiguillage)

**Ancre**

```ada
    if    VERB = "HELP"    then DO_HELP;
    elsif VERB = "COMPILE" then DO_COMPILE;
    elsif VERB = "BIND"    then DO_BIND;
    elsif VERB = "DUMP"    then DO_DUMP;
    elsif VERB = "CODE"    then DO_CODE;
    elsif VERB = "LIST"    then DO_LIST;
```

**Bloc à insérer après l'ancre**

```ada
    elsif VERB = "REMOVE"  then DO_REMOVE;
```

