# Tasking E1 : with implicite du noyau, DELAY, fin de programme (partie compilateur)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `idl-lib_phase.adb`

### procédure `LOAD_RELOC_LIB_BLOCKS`, après l'appel de `PROCESS_WITH_CLAUSES`

**Ancre**

```ada
    LIST( FILE_SYM, SINGLETON( COMP_UNIT ) );

    PROCESS_WITH_CLAUSES( COMP_UNIT );							--| TRAITER LES WITH EXPLICITES EN CLAUSE POUR L UNITE
```

**Bloc à insérer après l'ancre**

```ada

				---------------------------
				WITH_IMPLICITE_DU_NOYAU:						--| TASKING E1 : UN SOURCE QUI EMPLOIE TASK, DELAY, SELECT,
    declare											--| ACCEPT OU ABORT DEPEND DU NOYAU TASKING, COMME TOUTE
      NOYAU		: TREE;								--| UNITE DEPEND DE _STANDRD. LE NOM TASKING N'EST PAS RENDU
    begin											--| VISIBLE : SEUL L'EXPANSEUR S'EN SERT
      if  TASKING_VU  then
        NOYAU := LOAD_UNIT( "TASKING", ".DCL" );
        if  NOYAU = TREE_VOID  then
	ERROR( D( LX_SRCPOS, COMP_UNIT ),
	       ABSENCE( "TASKING", ".DCL", "TASKING RUN-TIME NOT FOUND - TASKING" ) );
        elsif  NOYAU /= COMP_UNIT  then
	INTEGRER_EN_FERMETURE_DES_WITH( NOYAU );
        end if;
      end if;

    end		WITH_IMPLICITE_DU_NOYAU;
		---------------------------

```


## `idl.ads`

### après `DEFAULT_LIB_PATH`

**Ancre**

```ada
  LIB_PATH_LENGTH			: NATURAL := 0;
  DEFAULT_LIB_PATH			: STRING( 1..9 )		:= "ADA__LIB/";				--| CHEMIN D ACCES AU REPERTOIRE LIBRAIRIE

```

**Bloc à insérer après l'ancre**

```ada
  TASKING_VU			: BOOLEAN			:= FALSE;					--| TASKING E1 : LE SOURCE EN COURS EMPLOIE UN MOT RESERVE DES TACHES ;
												--| SES UNITES DEPENDENT ALORS DU NOYAU TASKING (WITH IMPLICITE)

```


## `expander-instructions.adb`

### procédure `CODE_DELAY` : le `TROU` est remplacé

**Ancre**

```ada
  procedure		CODE_DELAY		( ADA_DELAY :TREE )
  is			----------
  begin
```

**Bloc à remplacer**

```ada
    CODI.TROU( "CODE_DELAY", ADA_DELAY );								--| vague 3 : corps vide, l'instruction etait avalee
```

**Bloc à insérer à la place**

```ada
    EXPRESSIONS.CODE_EXP( D( AS_EXP, ADA_DELAY ) );							--| tasking E1 : TASKING.ATTENDRE( D ), LRM 9.6
    CODI.APPEL_NOYAU( "ATTENDRE" );
```


## `expander-structures.adb`

### procédure `CODE_COMPILATION_UNIT`

**Ancre**

```ada
    CODI.CUR_LEVEL	    := 0;
    CODI.ENCLOSING_BODY := TREE_VOID;
    THE_COMPILATION_UNIT := COMPILATION_UNIT;
```

**Bloc à insérer après l'ancre**

```ada
    CODI.UNITE_COURANTE  := COMPILATION_UNIT;								--| tasking E1
```


## `expander-utils.adb`

### avant la procédure `TROU`

**Ancre**

```ada
  NB_SANS_TEST		: NATURAL	:= 0;								--| d'elaboration (ELABORATION_SANS_TEST)


```

**Bloc à insérer après l'ancre**

```ada
			-----------
  procedure		  APPEL_NOYAU		( NOM :STRING )
  is			-----------

	-- Tasking E1. Emet "CALL STANDARD.TASKING. ,<NOM>_<Ln>". Le paquetage TASKING est dans
	-- la fermeture des with de l'unite (with implicite pose par LIB_PHASE) ; l'etiquette
	-- est lue sur le sous-programme, dans l'arbre de sa specification : rien n'est cable
	-- ici. Les sous-programmes visibles de TASKING ne sont pas surcharges.

    TW_SEQ	: SEQ_TYPE	:= LIST( UNITE_COURANTE );
    TW		: TREE;
    DECL_SEQ	: SEQ_TYPE;
    DECL		: TREE;
    ID		: TREE;
  begin
    while  not IS_EMPTY( TW_SEQ )  loop
      POP( TW_SEQ, TW );
      DECL := D( AS_ALL_DECL, D( TW_COMP_UNIT, TW ) );
      if  DECL.TY = DN_PACKAGE_DECL
	and then  PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, DECL ) ) ) = "TASKING"
      then
        DECL_SEQ := LIST( D( AS_DECL_S1, D( AS_HEADER, DECL ) ) );
        while  not IS_EMPTY( DECL_SEQ )  loop
	POP( DECL_SEQ, DECL );
	if  DECL.TY = DN_SUBPROG_ENTRY_DECL  then
	  ID := D( AS_SOURCE_NAME, DECL );
	  if  PRINT_NAME( D( LX_SYMREP, ID ) ) = NOM  then
	    PUT( tab & "CALL" & tab );
	    REGIONS_PATH( ID );
	    PUT_LINE( " ," & NOM & '_' & LABEL_STR( LABEL_TYPE( DI( CD_LABEL, ID ) ) ) );
	    return;
	  end if;
	end if;
        end loop;
      end if;
    end loop;
    TROU( "APPEL_NOYAU : TASKING." & NOM & " introuvable" );

  end	  APPEL_NOYAU;
	-----------


```


## `expander.adb`

### spécification de `CODI`, après la déclaration de `TROU`

**Ancre**

```ada

    procedure TROU ( SITE :STRING; NOEUD :TREE := TREE_VOID );

```

**Bloc à insérer après l'ancre**

```ada
    UNITE_COURANTE			: TREE		:= TREE_VOID;					--| tasking E1 : l'unite de compilation en cours d'expansion
    procedure APPEL_NOYAU ( NOM :STRING );								--| tasking E1 : CALL d'un sous-programme du paquetage TASKING,
												--| ses parametres deja empiles (premier parametre en dernier)

```

### BIND, après le `CALL` du programme principal

**Ancre**

```ada
	  PUT_LINE( "include '" & CATALOGUE.A_INCLURE( I ) & "'" );
	end loop;
	PUT_LINE( tab & "CALL" & tab & "STANDARD., " & NOM_FAS & "_L1" );
```

**Bloc à insérer après l'ancre**

```ada
	for  I in 1 .. CATALOGUE.NOMBRE_A_INCLURE  loop							--| tasking E1 : le noyau est dans la fermeture :
	  declare											--| les taches des paquetages de bibliotheque sont
	    NOM	:constant STRING	:= CATALOGUE.A_INCLURE( I );					--| attendues (LRM 9.4). FIN_DU_PROGRAMME est le
	  begin											--| premier sous-programme de TASKING, d'ou L1
	    if  NOM'LENGTH >= 12  and then  NOM( NOM'LAST - 11 .. NOM'LAST ) = "TASKING.FINC"
	        and then  ( NOM'LENGTH = 12  or else  NOM( NOM'LAST - 12 ) = '/' )
	    then
	      PUT_LINE( tab & "CALL" & tab & "STANDARD.TASKING. ,FIN_DU_PROGRAMME_L1" );
	    end if;
	  end;
	end loop;
```


## `idl-par_phase.adb`

### fin de `GET_TOKEN`

**Ancre**

```ada
        ERROR( SOURCEPOS, "LITTERAL NUMERIQUE MAL FORME - " & SLINE.BDY( F_COL .. E_COL ) );
      end if;
    end if;
```

**Bloc à insérer après l'ancre**

```ada
    if  LTYPE = LT_TASK  or else  LTYPE = LT_DELAY  or else  LTYPE = LT_SELECT				--| TASKING E1 : CE SOURCE A BESOIN DU NOYAU
        or else  LTYPE = LT_ACCEPT  or else  LTYPE = LT_ABORT
    then
      TASKING_VU := TRUE;
    end if;
```

### début du corps de `PAR_PHASE`

**Ancre**

```ada

  begin
    LTYPE	    := LT_END_MARK;										--| INITIALISER A LIGNE VIDE
```

**Bloc à insérer après l'ancre**

```ada
    TASKING_VU := FALSE;										--| TASKING E1 : PAS ENCORE DE MOT RESERVE DES TACHES
```

