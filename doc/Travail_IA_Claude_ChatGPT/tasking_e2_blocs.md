# Tasking E2 : points d'accroche dans le compilateur (le module expander-taches.adb est livre entier)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `comp_TLALOC`

### fin de la liste des unités de l'expanseur

**Ancre**

```ada
./$AdaC ../src/expander/expander-represented_items.adb
./$AdaC ../src/expander/expander-instructions.adb
./$AdaC ../src/expander/expander-structures.adb
```

**Bloc à insérer après l'ancre**

```ada
./$AdaC ../src/expander/expander-taches.adb
```


## `make_TLALOC`

### liste des `LOAD` de l'expanseur

**Ancre**

```ada
LOAD ../src/expander/expander-instructions.adb
LOAD ../src/expander/expander-represented_items.adb
LOAD ../src/expander/expander-structures.adb
```

**Bloc à insérer après l'ancre**

```ada
LOAD ../src/expander/expander-taches.adb
```


## `idl-src_phase.adb`

### le relevé, après `RELEVER_LES_WITH`

**Ancre**

```ada

        if  UNITE.TY /= DN_VOID  then									--| PAS UNE COMPILATION DE PRAGMAS SEULS
	RELEVER_LES_WITH( COMP_UNIT );
```

**Bloc à insérer après l'ancre**

```ada
	if  TASKING_VU  then									--| TASKING E2 : LE WITH IMPLICITE DU NOYAU (LIB_PHASE)
	  CATALOGUE.SOURCES.NOTER_BESOIN( "TASKING" );						--| EST UN BESOIN POUR MAKE AUSSI
	end if;
```


## `expander-declarations.adb`

### `CODE_VC_NAME`, avant l'aiguillage sur le type

**Ancre**

```ada
        end;
      end if;											--| suit l'acces contraint vers sa base)

```

**Bloc à insérer après l'ancre**

```ada
      if  TYPE_SPEC.TY /= DN_TASK_SPEC  and then  TACHES.CONTIENT_DES_TACHES( TYPE_SPEC )  then		--| tasking E2 : pas encore
        CODI.TROU( "objet compose de taches (tasking : lot E4)", VC_NAME );
      end if;

```

### `CODE_VC_NAME`, aiguillage sur le type

**Ancre**

```ada
      when DN_FIXED			=> COMPILE_VC_NAME_FIXED(		VC_NAME );
      when DN_FLOAT			=> COMPILE_VC_NAME_FLOAT(		VC_NAME );
      when DN_ACCESS | DN_CONSTRAINED_ACCESS		=> COMPILE_ACCESS_VAR(		VC_NAME, TYPE_SPEC );
```

**Bloc à insérer après l'ancre**

```ada
      when DN_TASK_SPEC		=> TACHES.CODE_TASK_VAR(		VC_NAME, TYPE_SPEC );			--| tasking E2
```

### `CODE_TASK_DECL` : le `TROU` est remplacé

**Ancre**

```ada
  procedure		CODE_TASK_DECL	( TASK_DECL :TREE )
  is			--------------
  begin
```

**Bloc à remplacer**

```ada
    CODI.TROU( "CODE_TASK_DECL (tasking hors perimetre)", TASK_DECL );					--| vague 4 : corps vide, la declaration etait avalee
```

**Bloc à insérer à la place**

```ada
    TACHES.CODE_TASK_DECL( TASK_DECL );									--| tasking E2
```


## `expander-expressions-allocateurs.adb`

### `CODE_SUBTYPE_ALLOCATOR`

**Ancre**

```ada
    SAUVE	: constant TREE	:= COLLECTION;
  begin
    COLLECTION := D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR );
```

**Bloc à insérer après l'ancre**

```ada
    if  TACHES.CONTIENT_DES_TACHES( D( SM_DESIG_TYPE, SUBTYPE_ALLOCATOR ) )  then			--| tasking E2 : pas encore
      CODI.TROU( "allocateur de tache (tasking : lot E4)", SUBTYPE_ALLOCATOR );
    end if;
```


## `expander-expressions.adb`

### aiguillage des noms : attributs de tâches

**Ancre**

```ada
	CODE_SELECTED( NAME_VAL );

        elsif  NAME_VAL.TY = DN_ATTRIBUTE  then
```

**Bloc à remplacer**

```ada
	ATTRIBUTS.CODE_ATTRIBUTE( NAME_VAL );
```

**Bloc à insérer à la place**

```ada
	declare											--| tasking E2 : attributs de taches (LRM 9.9)
	  NOM_ATTR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_USED_NAME_ID, NAME_VAL ) ) );
	begin
	  if  NOM_ATTR = "CALLABLE"  or else  NOM_ATTR = "TERMINATED"  or else  NOM_ATTR = "COUNT"  then
	    TACHES.CODE_ATTRIBUT( NAME_VAL );
	  else
	    ATTRIBUTS.CODE_ATTRIBUTE( NAME_VAL );
	  end if;
	end;
```

### `CODE_VC_ID`

**Ancre**

```ada
    case VC_TYPE.TY is

    when DN_INTEGER | DN_ACCESS | DN_CONSTRAINED_ACCESS | DN_ENUMERATION | DN_FLOAT | DN_FIXED
```

**Bloc à insérer après l'ancre**

```ada
	| DN_TASK_SPEC											--| tasking E2 : objet tache
```


## `expander-instructions.adb`

### `CODE_LABELED`, raccord d'un goto en avant

**Ancre**

```ada
	  PUT_LINE( LABEL_STR( CODI.GOTO_PENDING( I ).LBL_G ) & ':' );
	  for  L in reverse CODI.CUR_LEVEL + 1 .. CODI.GOTO_PENDING( I ).LEVEL  loop
	    if  CODI.GOTO_PENDING( I ).CTX( L )  then  CODI.EXC_POP;  end if;
```

**Bloc à insérer après l'ancre**

```ada
	    if  CODI.GOTO_PENDING( I ).MTR( L )  then  TACHES.SORTIE_DE_MAITRE;  end if;		--| tasking E2
```

### `CODE_ACCEPT` : le `TROU` est remplacé

**Ancre**

```ada
  procedure		CODE_ACCEPT		( ADA_ACCEPT :TREE )
  is			-----------
  begin
```

**Bloc à remplacer**

```ada
    CODI.TROU( "CODE_ACCEPT (tasking hors perimetre)", ADA_ACCEPT );						--| vague 3 : corps vide, l'instruction etait avalee
```

**Bloc à insérer à la place**

```ada
    TACHES.CODE_ACCEPT( ADA_ACCEPT );									--| tasking E2
```

### `CODE_GOTO`, goto en arrière

**Ancre**

```ada
      if  CODI.GOTO_LABELS( E ).DEFINED  then						-- GOTO ARRIERE : deniveler ICI, forme de
        for  L in reverse CODI.GOTO_LABELS( E ).LEVEL + 1 .. CODI.CUR_LEVEL  loop			-- CODE_EXIT (pieges n 69 et 34)
	if  CODI.HANDLER_CTX_AT( L )  then  CODI.EXC_POP;  end if;				-- pop des blocs proteges traverses
```

**Bloc à insérer après l'ancre**

```ada
	if  CODI.MAITRE_AT( L )  then  TACHES.SORTIE_DE_MAITRE;  end if;				--| tasking E2
```

### `CODE_GOTO`, photo au site d'un goto en avant

**Ancre**

```ada
        CODI.GOTO_PENDING( CODI.GOTO_PEND_TOP ).LEVEL  := CODI.CUR_LEVEL;
        for  L in LEVEL_NUM  loop								-- PHOTO des contextes au site du goto
	CODI.GOTO_PENDING( CODI.GOTO_PEND_TOP ).CTX( L ) := CODI.HANDLER_CTX_AT( L );		-- (miroir du principe d'EXC_MACH : les
```

**Bloc à insérer après l'ancre**

```ada
	CODI.GOTO_PENDING( CODI.GOTO_PEND_TOP ).MTR( L ) := CODI.MAITRE_AT( L );			--| tasking E2
```

### `CODE_ENTRY_CALL` : le `TROU` est remplacé

**Ancre**

```ada
			---------------
  procedure		CODE_ENTRY_CALL	( ENTRY_CALL :TREE )
  is			---------------
```

**Bloc à remplacer**

```ada
  begin
    CODI.TROU( "CODE_ENTRY_CALL (tasking hors perimetre)", ENTRY_CALL );					--| vague 3 : corps vide, l'appel etait avale
```

**Bloc à insérer à la place**

```ada
    NAME_ID	: TREE	:= D( AS_NAME, ENTRY_CALL );
  begin
    while  NAME_ID.TY = DN_SELECTED  loop
      NAME_ID := D( AS_DESIGNATOR, NAME_ID );
    end loop;
    TACHES.EMPILER_TACHE_APPELEE( ENTRY_CALL );								--| tasking E2 : la tache, puis les parametres
    CODE_PROCEDURE_CALL( ENTRY_CALL, NAME_ID );								--| comme pour une procedure
```

### `CODE_PROCEDURE_CALL`, déclarations

**Ancre**

```ada
    NORM_ACT_PRM_S  : SEQ_TYPE	:= LIST( D( SM_NORMALIZED_PARAM_S, PROCEDURE_CALL ) );

    ORIGINE	: TREE		:= SUBPROGRAM_ORIGIN( D( SM_DEFN, USED_NAME_ID ) );
```

**Bloc à remplacer**

```ada
    NEGATION	:constant BOOLEAN	:= D( SM_UNIT_DESC, ORIGINE ).TY = DN_IMPLICIT_NOT_EQ;		--| "/=" implicite : appel du "=", puis NOT
    PROC_ID	: TREE		:= ORIGINE_EGALITE( ORIGINE );
    SUB_NAME	:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, PROC_ID ) ) );
    LBL		: LABEL_TYPE	:= LABEL_TYPE( DI( CD_LABEL, PROC_ID ) );
```

**Bloc à insérer à la place**

```ada
    EST_ENTREE	:constant BOOLEAN	:= ORIGINE.TY = DN_ENTRY_ID;					--| tasking E2 : appel d'entree
    NEGATION	:constant BOOLEAN	:= not EST_ENTREE
				   and then  D( SM_UNIT_DESC, ORIGINE ).TY = DN_IMPLICIT_NOT_EQ;	--| "/=" implicite : appel du "=", puis NOT
    PROC_ID	: TREE		:= ORIGINE_EGALITE( ORIGINE );
    SUB_NAME	:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, PROC_ID ) ) );
    LBL		: LABEL_TYPE	:= 0;
```

### `CODE_PROCEDURE_CALL`, émission du `CALL`

**Ancre**

```ada

    end if;

```

**Bloc à remplacer**

```ada
    PUT( tab & "CALL" & tab );
    CODI.REGIONS_PATH( PROC_ID );
    PUT_LINE( " ," & SUB_NAME & '_' & LABEL_STR( LBL ) );
```

**Bloc à insérer à la place**

```ada
    if  EST_ENTREE  then										--| tasking E2 : TASKING.APPELER
      TACHES.APPELER_ENTREE( PROC_ID );
    else
      LBL := LABEL_TYPE( DI( CD_LABEL, PROC_ID ) );
      PUT( tab & "CALL" & tab );
      CODI.REGIONS_PATH( PROC_ID );
      PUT_LINE( " ," & SUB_NAME & '_' & LABEL_STR( LBL ) );
    end if;
```

### `CODE_RETURN`, début

**Ancre**

```ada
  procedure			CODE_RETURN		( ADA_RETURN :TREE )
  is				-----------
  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  TACHES.DANS_UN_ACCEPT  then									--| tasking E2 : RETURN termine l'accept
      TACHES.CODE_RETURN_D_ACCEPT;									--| (LRM 5.8)
      return;
    end if;
```

### `CODE_RETURN`, blocs traversés

**Ancre**

```ada
		-- (contexte deja depile) : rien n'est emis pour ce bloc-la.
      for  L in reverse LEVEL_NUM( ENCLOSING_LEVEL + 1 ) .. CODI.CUR_LEVEL  loop
        if  CODI.HANDLER_CTX_AT( L )  then  CODI.EXC_POP;  end if;
```

**Bloc à remplacer**

```ada
        PUT_LINE( tab & "UNLINK" & LEVEL_NUM'IMAGE( L ) );
      end loop;
      if  CODI.HANDLER_CTX_AT( LEVEL_NUM( ENCLOSING_LEVEL ) )  then						-- return depuis le corps protege de la
        CODI.EXC_POP;										-- procedure elle-meme (son UNLINK est a ret_lbl)
      end if;
```

**Bloc à insérer à la place**

```ada
        if  CODI.MAITRE_AT( L )  then  TACHES.SORTIE_DE_MAITRE;  end if;					--| tasking E2
        PUT_LINE( tab & "UNLINK" & LEVEL_NUM'IMAGE( L ) );
      end loop;
      if  CODI.HANDLER_CTX_AT( LEVEL_NUM( ENCLOSING_LEVEL ) )  then						-- return depuis le corps protege de la
        CODI.EXC_POP;										-- procedure elle-meme (son UNLINK est a ret_lbl)
      end if;
      if  CODI.MAITRE_AT( LEVEL_NUM( ENCLOSING_LEVEL ) )  then						--| tasking E2 : le sous-programme est un maitre
        TACHES.SORTIE_DE_MAITRE;
      end if;
```

### `CODE_EXIT`, sortie inconditionnelle

**Ancre**

```ada
      if  EXP = TREE_VOID  then
        for  L in reverse EXITED_LOOP_LEVEL + 1 .. CODI.CUR_LEVEL  loop					-- UNLINK par NIVEAU (bug compte-comme-niveau
	if  CODI.HANDLER_CTX_AT( L )  then  CODI.EXC_POP;  end if;						-- corrige) + pop des blocs proteges traverses
```

**Bloc à insérer après l'ancre**

```ada
	if  CODI.MAITRE_AT( L )  then  TACHES.SORTIE_DE_MAITRE;  end if;					--| tasking E2
```

### `CODE_EXIT`, sortie conditionnelle

**Ancre**

```ada

	  for  L in reverse EXITED_LOOP_LEVEL + 1 .. CODI.CUR_LEVEL  loop
	    if  CODI.HANDLER_CTX_AT( L )  then  CODI.EXC_POP;  end if;
```

**Bloc à insérer après l'ancre**

```ada
	    if  CODI.MAITRE_AT( L )  then  TACHES.SORTIE_DE_MAITRE;  end if;				--| tasking E2
```


## `expander-structures.adb`

### `CODE_BLOCK_BODY`, avant la partie déclarative

**Ancre**

```ada
      DECL_A_VERIFIER := TREE_VOID;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    TACHES.OUVRIR_REGION( BLOCK_BODY, IS_PACK_BODY );							--| tasking E2 : maitre (LRM 9.4)

```

### `CODE_BLOCK_BODY`, après la partie déclarative

**Ancre**

```ada
      ENCLOSING_BODY := SAVE_ENCLOSING;
    end;

```

**Bloc à insérer après l'ancre**

```ada
    TACHES.ACTIVER_REGION( BLOCK_BODY );								--| tasking E2 : activation (LRM 9.3)

```

### `CODE_BLOCK_BODY`, fin

**Ancre**

```ada
      end if;
    end;

```

**Bloc à insérer après l'ancre**

```ada
    TACHES.FERMER_REGION;										--| tasking E2 : sortie du maitre

```

### `CODE_TASK_BODY` : le `TROU` est remplacé

**Ancre**

```ada
  procedure		CODE_TASK_BODY ( TASK_BODY :TREE )
  is
  begin
```

**Bloc à remplacer**

```ada
    CODI.TROU( "CODE_TASK_BODY (tasking hors perimetre)", TASK_BODY );					--| vague 4 : corps vide, le corps de tache etait avale
```

**Bloc à insérer à la place**

```ada
    TACHES.CODE_TASK_BODY( TASK_BODY );									--| tasking E2
```


## `expander-utils.adb`

### `TYPE_SIZE`

**Ancre**

```ada

  begin
    case TYPE_SPEC.TY is
```

**Bloc à remplacer**

```ada
    when DN_ACCESS | DN_CONSTRAINED_ACCESS			=> return ADDR_SIZE;
```

**Bloc à insérer à la place**

```ada
    when DN_ACCESS | DN_CONSTRAINED_ACCESS | DN_TASK_SPEC	=> return ADDR_SIZE;				--| tasking E2
```

### `EST_ACCES`

**Ancre**

```ada
	-- une adresse).  Les attributs de representation (CD_LEVEL, CD_IMPL_SIZE)
	-- vivent sur la base : passer par FULL_TYPE_VIEW pour les lire.
  begin
```

**Bloc à remplacer**

```ada
    return  T.TY = DN_ACCESS  or else  T.TY = DN_CONSTRAINED_ACCESS;
```

**Bloc à insérer à la place**

```ada
    return  T.TY = DN_ACCESS  or else  T.TY = DN_CONSTRAINED_ACCESS
	    or else  T.TY = DN_TASK_SPEC;								--| tasking E2 : un objet tache est un mot,
```

### `CODE_DATA_TYPE_OF`

**Ancre**

```ada

      begin
        case TYPE_SPEC.TY is
```

**Bloc à remplacer**

```ada
        when DN_ACCESS | DN_CONSTRAINED_ACCESS =>
```

**Bloc à insérer à la place**

```ada
        when DN_ACCESS | DN_CONSTRAINED_ACCESS | DN_TASK_SPEC =>						--| tasking E2
```

### `ORIGINE_EGALITE`

**Ancre**

```ada
		-- pas de corps ; il vaut NOT ( "=" ).  Rend l'origine de ce
		-- "=" (SM_EQUAL) ; DEFN inchange dans tout autre cas.  A
		-- l'appelant d'emettre la negation.
```

**Bloc à remplacer**

```ada
    UD	: TREE	:= D( SM_UNIT_DESC, DEFN );

  begin
```

**Bloc à insérer à la place**

```ada
    UD	: TREE;

  begin
    if  DEFN.TY not in CLASS_SUBPROG_NAME  then								--| tasking E2 : une entree n'a pas de
      return  DEFN;											--| SM_UNIT_DESC
    end if;
    UD := D( SM_UNIT_DESC, DEFN );
```


## `expander.adb`

### `CODI`, après `HANDLER_CTX_AT`

**Ancre**

```ada

--| PILIER 11 : contexte de reprise empile au niveau L.  VRAI pendant la generation des stms proteges SEULEMENT (jamais pendant les handlers : deja depile, LRM 11.4.1).
    HANDLER_CTX_AT			: array( LEVEL_NUM ) of BOOLEAN	:= ( others => FALSE );
```

**Bloc à insérer après l'ancre**

```ada
    MAITRE_AT			: array( LEVEL_NUM ) of BOOLEAN	:= ( others => FALSE );			--| tasking E2 : le bloc de niveau L est un maitre (LRM 9.4) ;
												--| son contexte de reprise est empile SOUS celui de ses handlers
```

### `CODI`, type `GOTO_PEND_REC`

**Ancre**

```ada
			  LBL_G		: LABEL_TYPE;						--| etiquette du raccord propre a ce goto
			  LEVEL		: LEVEL_NUM;						--| niveau du SITE du goto
			  CTX		: LVL_SET;						--| photo de HANDLER_CTX_AT au site du goto
```

**Bloc à insérer après l'ancre**

```ada
			  MTR		: LVL_SET;						--| tasking E2 : photo de MAITRE_AT
```

### spécification du paquetage `TACHES`, avant le corps de `EXPRESSIONS`

**Ancre**

```ada
  end	INSTRUCTIONS;
	------------

```

**Bloc à insérer après l'ancre**

```ada
				------
	package			TACHES								--| tasking E2 : expansion des taches (LRM 9)
				------
  is

    procedure CODE_TASK_DECL		( TASK_DECL :TREE );						--| type tache, tache simple
    procedure CODE_TASK_VAR		( VC_NAME, TASK_SPEC :TREE );					--| objet d'un type tache
    procedure CODE_TASK_BODY		( TASK_BODY :TREE );

    procedure OUVRIR_REGION		( BLOCK_BODY :TREE; IS_PACK_BODY :BOOLEAN );			--| CODE_BLOCK_BODY : avant les declarations,
    procedure ACTIVER_REGION		( BLOCK_BODY :TREE );						--| apres elles, a la fin du bloc
    procedure FERMER_REGION;
    procedure SORTIE_DE_MAITRE;									--| RETURN, EXIT, GOTO a travers un maitre

    procedure EMPILER_TACHE_APPELEE	( ENTRY_CALL :TREE );						--| CODE_PROCEDURE_CALL : avant les parametres,
    procedure APPELER_ENTREE		( ENTRY_ID :TREE );						--| a la place du CALL
    procedure CODE_ACCEPT		( ADA_ACCEPT :TREE );
    function  DANS_UN_ACCEPT						return BOOLEAN;
    procedure CODE_RETURN_D_ACCEPT;

    procedure CODE_ATTRIBUT		( ATTRIBUTE :TREE );						--| 'CALLABLE, 'TERMINATED, 'COUNT
    function  CONTIENT_DES_TACHES	( T :TREE )			return BOOLEAN;			--| type tache, ou composite qui en contient

	------
  end	TACHES;
	------

```

### corps de `TACHES`, après celui de `INSTRUCTIONS`

**Ancre**

```ada
  package body DECLARATIONS  is separate;								--| lot 64 : apres STRUCTURES (instances copiees)
  package body STRUCTURES    is separate;
  package body INSTRUCTIONS  is separate;
```

**Bloc à insérer après l'ancre**

```ada
  package body TACHES        is separate;								--| tasking E2
```

