# Lot 111 — bibliothèque, étape 2b : un fichier par corps, ordre d'élaboration écrit par BIND (branchements)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `idl-write_lib.adb`

### NOTER_AU_CATALOGUE (corps exigé)

**Ancre**

```ada
      NOTER_LES_SOUCHES( D( AS_SUBUNIT_BODY, UNITE ) );
    else
      CATALOGUE.NOTER_UNITE( FICHIER   => PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ),
			 NOM       => NOM_COMPLET( D( AS_SOURCE_NAME, UNITE ) ),
			 GENRE     => GENRE );
      NOTER_LES_SOUCHES( UNITE );
```

**Bloc à insérer après l'ancre**

```ada
      if  GENRE = "SR"											--| LOT 111 : CORPS EXIGE (LRM 7.1)
        or else  ( GENRE = "SP"  and then  D( AS_HEADER, UNITE ).TY = DN_PACKAGE_SPEC
		   and then  ( DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S1, D( AS_HEADER, UNITE ) ) )
			       or else  DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S2, D( AS_HEADER, UNITE ) ) ) ) )
      then
        CATALOGUE.NOTER_CORPS_EXIGE( PRINT_NAME( D( XD_LIB_NAME, COMP_UNIT ) ) );
      end if;
```


## `idl.adb`

### DECLS_EXIGENT_UN_CORPS (fonction neuve, avant NOM_DE_FICHIER)

**Ancre**

```ada
    return LIB_PATH( 1 .. LIB_PATH_LENGTH );

  end	GET_LIB_PREFIX;
	--------------


```

**Bloc à insérer après l'ancre**

```ada
		----------------------
  function	DECLS_EXIGENT_UN_CORPS	( DECL_S :TREE )		return BOOLEAN
  is		----------------------
		--| LOT 111 (DE GEN_SUBS.EXIGE_UN_CORPS, LOTS 70 ET 99) : UNE SUITE DE DECLARATIONS DEMANDE UN CORPS SI ELLE
		--| DECLARE UN SOUS-PROGRAMME (NI RENOMME NI INSTANCE), UNE TACHE, UN SOUS-PROGRAMME GENERIQUE, OU UN
		--| PAQUETAGE, GENERIQUE OU NON, QUI EN DEMANDE UN (LRM 7.1)
    RESTE	: SEQ_TYPE;
    DECL	: TREE;
  begin
    if  DECL_S.TY /= DN_DECL_S  then
      return FALSE;
    end if;
    RESTE := LIST( DECL_S );
    while  not IS_EMPTY( RESTE )  loop
      POP( RESTE, DECL );
      case DECL.TY is
      when DN_SUBPROG_ENTRY_DECL =>
        if  D( AS_UNIT_KIND, DECL ).TY not in CLASS_RENAME_INSTANT  then
	  return TRUE;
        end if;
      when DN_TASK_DECL =>
        return TRUE;
      when DN_GENERIC_DECL =>									--| LOT 99 : PAQUETAGE GENERIQUE
        if  D( AS_HEADER, DECL ).TY /= DN_PACKAGE_SPEC						--| SANS CORPS EXIGE (bc3205f)
	  or else  DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S1, D( AS_HEADER, DECL ) ) )
	  or else  DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S2, D( AS_HEADER, DECL ) ) )
        then
	  return TRUE;
        end if;
      when DN_PACKAGE_DECL =>
        if  D( AS_UNIT_KIND, DECL ).TY not in CLASS_RENAME_INSTANT
	  and then  D( AS_HEADER, DECL ).TY = DN_PACKAGE_SPEC
	  and then  ( DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S1, D( AS_HEADER, DECL ) ) )
		      or else  DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S2, D( AS_HEADER, DECL ) ) ) )
        then
	  return TRUE;
        end if;
      when others =>
        null;
      end case;
    end loop;
    return FALSE;

  end	DECLS_EXIGENT_UN_CORPS;
	----------------------


```


## `idl.ads`

### spécification de DECLS_EXIGENT_UN_CORPS

**Ancre**

```ada
  function  PRINT_NUM		( T :TREE )				return STRING;		--| DN_NUM_VAL
  function  NODE_IMAGE		( NN :NODE_NAME )				return STRING;		--| CHAINE REPRESENTANT UN NOEUD
  function  ATTR_IMAGE		( AN :ATTRIBUTE_NAME )			return STRING;		--| CHAINE REPRESENTANT UN NOM D'ATTRIBUT

  function  GET_LIB_PREFIX							return STRING;		--| UTILISEE PAR LIB_PHASE ET WRITE_LIB
  function  NOM_DE_FICHIER		( NOM :STRING )				return STRING;		--| LOT 76 : BASE D'UN NOM DE FICHIER DE BIBLIOTHEQUE (240 CAR. AU PLUS)
```

**Bloc à insérer après l'ancre**

```ada
  function  DECLS_EXIGENT_UN_CORPS	( DECL_S :TREE )				return BOOLEAN;		--| LOT 111 : LRM 7.1, POUR LE FRONTAL ET POUR LE CATALOGUE
```


## `expander-structures.adb`

### CODE_WITH_CONTEXT (NOM_ANCETRE ; une sous-unité n'inclut pas son ancêtre)

**Ancre**

```ada
			-----------------
  procedure		CODE_WITH_CONTEXT		( CONTEXT_ELEM_S :TREE; EMIT_INCLUDES :BOOLEAN := TRUE )
  is			-----------------

    CONTEXT_ELEM_SEQ	: SEQ_TYPE	:= LIST( CONTEXT_ELEM_S );
    CONTEXT_ELEM		: TREE;
```

**Bloc à remplacer**

```ada
		------------------
    procedure	INSERT_WITHED_UNIT  ( DEFN :TREE )
    is
    begin
```

**Bloc à insérer à la place**

```ada

    function	NOM_ANCETRE					return STRING				--| lot 111 : unite de bibliotheque d'ou descend la sous-unite
    is
      NOM	: TREE;
    begin
      if  D( AS_ALL_DECL, THE_COMPILATION_UNIT ).TY /= DN_SUBUNIT  then
        return "";
      end if;
      NOM := D( AS_NAME, D( AS_ALL_DECL, THE_COMPILATION_UNIT ) );
      while  NOM.TY = DN_SELECTED  loop
        NOM := D( AS_NAME, NOM );
      end loop;
      if  not A_ATTRIBUT( LX_SYMREP, NOM )  then
        return "";
      end if;
      return PRINT_NAME( D( LX_SYMREP, NOM ) );
    end	NOM_ANCETRE;

		------------------
    procedure	INSERT_WITHED_UNIT  ( DEFN :TREE )
    is
    begin
      if  D( AS_ALL_DECL, THE_COMPILATION_UNIT ).TY = DN_SUBUNIT						--| lot 111 : une sous-unite qui nomme son ancetre par with
        and then  PRINT_NAME( D( LX_SYMREP, DEFN ) ) = NOM_ANCETRE					--| (ca1105b) : l'annexe n'inclut pas l'unite qui l'inclut
      then
        return;
      end if;
```

### CODE_PACKAGE_BODY (le nom du paquetage)

**Ancre**

```ada
	  PUT_LINE( "display 'including sub unit " & FULL_UNIT_NAME & ''' & ", 10" );
	end if;
      end;

    else
      if  CAS_NORMAL  then
```

**Bloc à remplacer**

```ada
	PUT_LINE( PACK_NAME & " = " & "'" & PACK_NAME & "'" );
```

**Bloc à insérer à la place**

```ada
	if  not ( CODI.CORPS_SEPARE  and then  CODI.CUR_LEVEL = 0 )  then					--| lot 111 : le nom est defini par le .FINC de la specification
	  PUT_LINE( PACK_NAME & " = " & "'" & PACK_NAME & "'" );
	end if;
```

### CODE_PACKAGE_BODY (la spécification recodée sans être écrite)

**Ancre**

```ada
--  Le body ne doit coder ici que ses déclarations propres.
      if  D( SM_UNIT_DESC, D( SM_FIRST, PACK_ID ) ).TY /= DN_INSTANTIATION				--| lot 69 : le corps copie du .BDY d'un
	and then  ( not DB( CD_COMPILED, D( SM_FIRST, PACK_ID ) )						--| generique de bibliotheque garde la region
	or else D( XD_REGION, PACK_ID ) = TREE_VOID							-- STANDARD
	or else  EST_STANDARD_PREDEFINI( D( XD_REGION, PACK_ID ) ) )					-- Package librairie (lot 86)
      then
```

**Bloc à remplacer**

```ada
	PUT( "elab_spec:" );
	if  CODI.DEBUG  then PUT_LINE( tab50 & ";    SPEC ELAB" ); end if;
	NEW_LINE;

	DECLARATIONS.CODE_PACKAGE_SPEC( D( SM_SPEC, PACK_ID ) );
```

**Bloc à insérer à la place**

```ada
	if  CODI.CORPS_SEPARE  and then  CODI.CUR_LEVEL = 0  then						--| lot 111 : la specification est recodee (etiquettes, CD_*),
	  CODI.COUPER_SORTIE;										--| pas reecrite : elle est dans <unite>.FINC
	end if;
	PUT( "elab_spec:" );
	if  CODI.DEBUG  then PUT_LINE( tab50 & ";    SPEC ELAB" ); end if;
	NEW_LINE;

	DECLARATIONS.CODE_PACKAGE_SPEC( D( SM_SPEC, PACK_ID ) );
	if  CODI.CORPS_SEPARE  and then  CODI.CUR_LEVEL = 0  then
	  CODI.RETABLIR_SORTIE;
	end if;
```


## `expander-utils.adb`

### UTILS (déclarations)

**Ancre**

```ada
	package body			UTILS
is					-----

  INT_LABEL	: LABEL_TYPE	:= 1;
  FS		: FILE_TYPE;
  FA		: FILE_TYPE;										--| lot 73 : fichier annexe (OUVRIR_ANNEXE)
```

**Bloc à insérer après l'ancre**

```ada
  FN		: FILE_TYPE;										--| lot 111 : fichier perdu (COUPER_SORTIE)
```

### OPEN_OUTPUT_FILE

**Ancre**

```ada

			--^^^^^^^^^^^^^^^^--
  procedure		  OPEN_OUTPUT_FILE		( FILE_NAME :STRING )
  is			--------------------

  begin
```

**Bloc à remplacer**

```ada
    CREATE ( FS, OUT_FILE, FILE_NAME( FILE_NAME'FIRST .. FILE_NAME'LAST-4 ) & ".FINC" );				-- FASM INCLUDE
```

**Bloc à insérer à la place**

```ada
    CORPS_SEPARE := FILE_NAME( FILE_NAME'LAST-3 .. FILE_NAME'LAST ) = ".BDY"					--| lot 111 : un corps a son fichier, <unite>.BDY.FINC ;
		    and then  ( FILE_NAME'LENGTH < 12							--| STANDARD garde un seul fichier (le fichier principal
			        or else  FILE_NAME( FILE_NAME'LAST-11 .. FILE_NAME'LAST ) /= "_STANDRD.BDY" );	--| l'inclut par son nom)
    if  CORPS_SEPARE  then
      CREATE ( FS, OUT_FILE, FILE_NAME & ".FINC" );
    else
      CREATE ( FS, OUT_FILE, FILE_NAME( FILE_NAME'FIRST .. FILE_NAME'LAST-4 ) & ".FINC" );				-- FASM INCLUDE
    end if;
```

### COUPER_SORTIE et RETABLIR_SORTIE (procédures neuves, avant OUVRIR_ANNEXE)

**Ancre**

```ada

  end	CLOSE_OUTPUT_FILE;
	-----------------


			--^^^^^^^^^^^^^--
```

**Bloc à insérer après l'ancre**

```ada
  procedure		  COUPER_SORTIE
  is			-----------------
		--| Lot 111 : la sortie va dans un fichier perdu jusqu'a RETABLIR_SORTIE. Le codage se
		--| fait tout de meme : etiquettes, niveaux et attributs CD_* restent ceux du .FINC.
  begin
    CREATE( FN, OUT_FILE, GET_LIB_PREFIX & "$$$.NUL" );
    SET_OUTPUT( FN );
  end	COUPER_SORTIE;
	-------------


			--^^^^^^^^^^^^^^^--
  procedure		  RETABLIR_SORTIE
  is			-------------------
  begin
    SET_OUTPUT( FS );
    DELETE( FN );
  end	RETABLIR_SORTIE;
	---------------


			--^^^^^^^^^^^^^--
```


## `expander.adb`

### clause de contexte

**Ancre**

```ada
-- SPDX-License-Identifier: GPL-3.0-or-later
------------------------------------------------------------------------------------------------------------------------
--	1	2	3	4	5	6	7	8	9	0	1	2

with DIANA_NODE_ATTR_CLASS_NAMES, IDL, TEXT_IO;
use  DIANA_NODE_ATTR_CLASS_NAMES, IDL, TEXT_IO;
```

**Bloc à insérer après l'ancre**

```ada
with CATALOGUE;										--| lot 111 : BIND ecrit l'ordre des inclusions
```

### CODI (spécification)

**Ancre**

```ada
    TYPE_SYMREP			: TREE;								--| UTILISE POUR LES OBJECT_DECL VAR CONST

    procedure OPEN_OUTPUT_FILE	( FILE_NAME :STRING );
    procedure CLOSE_OUTPUT_FILE;
    procedure OUVRIR_ANNEXE		( SUFFIXE :STRING );							--| lot 73 : <unite>.WFINC (with des sous-unites)
    procedure FERMER_ANNEXE;
```

**Bloc à insérer après l'ancre**

```ada
    CORPS_SEPARE			: BOOLEAN		:= FALSE;					--| lot 111 : l'unite est un corps, ecrit dans <unite>.BDY.FINC
    procedure COUPER_SORTIE;									--| lot 111 : ce qui est code n'est plus ecrit (la specification,
    procedure RETABLIR_SORTIE;									--| recodee par son corps, est deja dans <unite>.FINC)
```

### EXPANDER, CREATE_FAS_MAIN_FILE (le fichier principal est toujours récrit)

**Ancre**

```ada
      declare
        F		: FILE_TYPE;
        NOM_FAS	: STRING renames UPPER_NAME( UPPER_NAME'FIRST .. LAST_NAME_CHAR );
        PATH_NAME	:constant STRING	:= IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH )
					& NOM_DE_FICHIER( NOM_FAS ) & '.' & CPU_NAME & OS_NAME( OS_NAME'FIRST ) & "FAS";	-- lot 76
      begin
```

**Bloc à remplacer**

```ada
        OPEN( F, IN_FILE, PATH_NAME );
        CLOSE( F );
        PUT_LINE( "TLALOC/Ada 83 - " & PATH_NAME & " already exists" );

      exception
        when NAME_ERROR =>										-- Le FAS n'existe pas
```

**Bloc à insérer à la place**

```ada
        begin													--| lot 111 : le fichier principal est toujours recrit
```

### EXPANDER, CREATE_FAS_MAIN_FILE (la liste ordonnée des inclusions)

**Ancre**

```ada
	PUT_LINE( tab & "EXC_MACH" & tab & "0, EXC_CTX0__dat" );						-- photo niveau 0 (NXT_LVL=1 : FP(0))
	PUT_LINE( tab & "LCA" & tab & "exc_uncaught_" );
	PUT_LINE( tab & "SA" & tab & "0, EXC_CTX0__dat + _EXCEPTION_CONTEXT.DISPATCH" );
	PUT_LINE( tab & "LVA" & tab & "0, EXC_CTX0__dat" );
	PUT_LINE( tab & "SA" & tab & "0, EXCEPTIONS_TOP_CTX_disp" );					-- (PREV_CTX de la sentinelle : jamais lu)

```

**Bloc à remplacer**

```ada
	PUT_LINE( "include '" & NOM_DE_FICHIER( NOM_FAS ) & ".FINC'" );					-- lot 76 : nom de fichier reduit
```

**Bloc à insérer à la place**

```ada
	CATALOGUE.ORDONNER( NOM_DE_FICHIER( NOM_FAS ) & ".DCL" );					--| lot 111 : toute la fermeture, dans l'ordre d'elaboration
	for  I in 1 .. CATALOGUE.NOMBRE_A_INCLURE  loop
	  PUT_LINE( "include '" & CATALOGUE.A_INCLURE( I ) & "'" );
	end loop;
```

### EXPANDER, CREATE_FAS_MAIN_FILE (fin)

**Ancre**

```ada
	PUT_LINE( "   loc_siz = $" );
	PUT_LINE( "  end virtual" );
	PUT_LINE( "end namespace" );
	CLOSE( F );
	SET_OUTPUT( STANDARD_OUTPUT );
	PUT_LINE( "TLALOC/Ada 83 - " & PATH_NAME & " created" );
```

**Bloc à insérer après l'ancre**

```ada
        end;
```


## `idl-sem_phase-gen_subs.adb`

### EXIGE_UN_CORPS (la fonction imbriquée DECLS_EXIGENT est retirée)

**Ancre**

```ada
  is
--|	LOT 70 : UN SOUS-PROGRAMME GENERIQUE A TOUJOURS UN CORPS ; UN PAQUETAGE GENERIQUE EN DEMANDE UN S'IL DECLARE UN
--|	SOUS-PROGRAMME (NI RENOMME NI INSTANCE), UNE TACHE, UN GENERIQUE, OU UN PAQUETAGE QUI EN DEMANDE UN (LRM 7.1)
    SPEC		: constant TREE	:= D( SM_SPEC, GENERIC_ID );
    SOUCHE		: ACCES_SOUCHE	:= SOUCHES;

```

**Bloc à remplacer**

```ada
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
        when DN_TASK_DECL =>
	return TRUE;
        when DN_GENERIC_DECL =>								--| LOT 99 : PAQUETAGE GENERIQUE
	if D( AS_HEADER, DECL ).TY /= DN_PACKAGE_SPEC						--| SANS CORPS EXIGE (bc3205f)
	  or else DECLS_EXIGENT( D( AS_DECL_S1, D( AS_HEADER, DECL ) ) )
	  or else DECLS_EXIGENT( D( AS_DECL_S2, D( AS_HEADER, DECL ) ) )
	then
	  return TRUE;
	end if;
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
    while SOUCHE /= null loop									--| LOT 78 : CORPS FACULTATIF MAIS DECLARE
      if SOUCHE.GENERIQUE = GENERIC_ID then							--| (IS SEPARATE) : IL FAUT L'ATTENDRE
	return TRUE;										--| (ca2009c)
      end if;
      SOUCHE := SOUCHE.SUIVANTE;
    end loop;
    return DECLS_EXIGENT( D( AS_DECL_S1, SPEC ) ) or else DECLS_EXIGENT( D( AS_DECL_S2, SPEC ) );
```

**Bloc à insérer à la place**

```ada
  begin
    if SPEC.TY /= DN_PACKAGE_SPEC then
      return TRUE;
    end if;
    while SOUCHE /= null loop									--| LOT 78 : CORPS FACULTATIF MAIS DECLARE
      if SOUCHE.GENERIQUE = GENERIC_ID then							--| (IS SEPARATE) : IL FAUT L'ATTENDRE
	return TRUE;										--| (ca2009c)
      end if;
      SOUCHE := SOUCHE.SUIVANTE;
    end loop;
    return DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S1, SPEC ) )						--| LOT 111 : LA REGLE EST DANS IDL, PARTAGEE AVEC WRITE_LIB
	   or else DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S2, SPEC ) );
```

