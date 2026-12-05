# Lot 95 : série B — plantages du frontal, concordance des actuels génériques, types privés avant leur déclaration complète

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `idl-lib_phase.adb`

### PROCESS_WITH_CLAUSES

**Ancre**

```ada

					-------------------
					TRAITE_UN_NOM_WITHE:

        while not IS_EMPTY( WITH_NAME_LIST ) loop
	POP( WITH_NAME_LIST, WITH_NAME );								--| TIRER UN NOM WITHE
```

**Bloc à remplacer**

```ada
	UNIT := LOAD_UNIT( PRINT_NAME( D( LX_SYMREP, WITH_NAME ) ), ".DCL" );					--| CHARGER L UNITE WITHEE
	if UNIT = TREE_VOID then									--| ECHEC
```

**Bloc à insérer à la place**

```ada
	if not A_ATTRIBUT( LX_SYMREP, WITH_NAME ) then							--| LOT 95 : NOM DEVELOPPE INTERDIT
	  ERROR( D( LX_SRCPOS, WITH_NAME ), "SIMPLE NAME REQUIRED IN WITH CLAUSE" );			--| (LRM 10.1.1 ; ba1101c)
	  UNIT := TREE_VOID;
	else
	  UNIT := LOAD_UNIT( PRINT_NAME( D( LX_SYMREP, WITH_NAME ) ), ".DCL" );				--| CHARGER L UNITE WITHEE
	end if;
	if not A_ATTRIBUT( LX_SYMREP, WITH_NAME ) then
	  null;
	elsif UNIT = TREE_VOID then									--| ECHEC
```


## `idl.adb`

### A_ATTRIBUT (corps, après D)

**Ancre**

```ada
    PUT_LINE( "; !! FUNCTION D : PAS D ATTRIBUT " & ATTR_IMAGE( AN ) & " DANS " & NODE_REP( T ) );			--| L'ATTRIBUT N'A PAS ETE TROUVE POUR LE NOEUD
    raise  PROGRAM_ERROR;										--| ERREUR

  end	 D;
	---

```

**Bloc à insérer après l'ancre**

```ada

			----------
  function		 A_ATTRIBUT	( AN :ATTRIBUTE_NAME; T :TREE ) return BOOLEAN
  is			----------								--| LOT 95 : GARDES DU FRONTAL APRES ERREUR
  begin
    if  T.PT /= P  then
      return  FALSE;
    end if;
    if  not ATTR_RANK_READY  then BUILD_ATTR_RANK; end if;
    return  ATTR_RANK( T.TY )( AN ) /= 0;
  end	 A_ATTRIBUT;
	----------

```


## `idl.ads`

### A_ATTRIBUT (spécification)

**Ancre**

```ada
		--|   A C C E S   A	  L ' A R B R E

  function  MAKE			( NN :NODE_NAME )				return TREE;		--| AJOUTE UN NOEUD DE TYPE NODE_NAME

  procedure D			( AN :ATTRIBUTE_NAME; T :TREE; V :TREE );				--| ECRITURE D'UN ATTRIBUT CONTENANT UN ARBRE
  function  D			( AN :ATTRIBUTE_NAME; T :TREE )		return TREE;		--| LECTURE D'UN ATTRIBUT CONTENANT UN ARBRE
```

**Bloc à insérer après l'ancre**

```ada
  function  A_ATTRIBUT		( AN :ATTRIBUTE_NAME; T :TREE )		return BOOLEAN;		--| LOT 95 : LE NOEUD T PORTE-T-IL L'ATTRIBUT AN ?
```


## `expander-declarations-types_decls.adb`

### CODE_RECORD_DECL.INSERER_COMP_LIST

**Ancre**

```ada
	    while  not IS_EMPTY( COMP_ID_S )  loop
	      POP( COMP_ID_S, COMP_ID );

	      COMP_TYPE := D( SM_OBJ_TYPE, COMP_ID );

	      if  COMP_TYPE.TY = DN_PRIVATE  or else  COMP_TYPE.TY = DN_L_PRIVATE  then
```

**Bloc à remplacer**

```ada
	        COMP_TYPE := D( SM_TYPE_SPEC, COMP_TYPE );
```

**Bloc à insérer à la place**

```ada
	        if  D( SM_TYPE_SPEC, COMP_TYPE ) = TREE_VOID  then				--| LOT 95 : PRIVE DERIVE HORS DU PAQUETAGE,
	          COMP_TYPE := FULL_TYPE_VIEW( COMP_TYPE );				--| JAMAIS COMPLETE : VUE DU PARENT (legal95)
	        else
	          COMP_TYPE := D( SM_TYPE_SPEC, COMP_TYPE );
	        end if;
```

### CODE_RECORD_DECL.TRAITER_COMP_LIST

**Ancre**

```ada

	  begin
	    while  not IS_EMPTY( COMP_ID_S )  loop
	      POP( COMP_ID_S, COMP_ID );
	      COMP_TYPE := D( SM_OBJ_TYPE, COMP_ID );
	      if  COMP_TYPE.TY = DN_PRIVATE  or  COMP_TYPE.TY = DN_L_PRIVATE  then
```

**Bloc à remplacer**

```ada
	        COMP_TYPE := D( SM_TYPE_SPEC, COMP_TYPE );
```

**Bloc à insérer à la place**

```ada
	        if  D( SM_TYPE_SPEC, COMP_TYPE ) = TREE_VOID  then				--| LOT 95 : PRIVE DERIVE HORS DU PAQUETAGE
	          COMP_TYPE := FULL_TYPE_VIEW( COMP_TYPE );
	        else
	          COMP_TYPE := D( SM_TYPE_SPEC, COMP_TYPE );
	        end if;
```


## `idl-par_phase.adb`

### PARSE, action G_LIST

**Ancre**

```ada

    when G_VOID =>
      AUXA := ( KIND=> NODE_ELMT, SPOS=> SOURCEPOS, ELMT=> MAKE( DN_VOID ) );
      PUSH_AUXA_NODE;

    when G_LIST =>
```

**Bloc à remplacer**

```ada
      POP_NODE( TT );
      AUXA := ( KIND=> LIST_ELMT, SPOS=> TT.SPOS, SEQ=> INSERT( (TREE_NIL,TREE_NIL) , TT.ELMT ) );
      PUSH_AUXA_NODE;
```

**Bloc à insérer à la place**

```ada
      if  SEMSTAK( SSITOP ).KIND /= NODE_ELMT  then						--| LOT 95 : PAS D'ELEMENT (SELECT SANS
        ERROR( SOURCEPOS, "SYNTAX ERROR : LIST ELEMENT MISSING" );				--| ALTERNATIVE, b97102i) : ERREUR, PAS DE PLANTAGE
        AUXA := ( KIND=> LIST_ELMT, SPOS=> SOURCEPOS, SEQ=> (TREE_NIL,TREE_NIL) );			--| L'ALTERNATIVE VIDE N'A RIEN EMPILE :
        PUSH_AUXA_NODE;									--| LISTE VIDE EN PLUS
      else
        POP_NODE( TT );
        AUXA := ( KIND=> LIST_ELMT, SPOS=> TT.SPOS, SEQ=> INSERT( (TREE_NIL,TREE_NIL) , TT.ELMT ) );
        PUSH_AUXA_NODE;
      end if;
```

### PARSE, action G_CHECK_ACCEPT_NAME

**Ancre**

```ada
      end;
      SSITOP := SSITOP - 1;

    when G_CHECK_ACCEPT_NAME =>

      if  DEBUG_SEM  then  DISPLAY_SEMSTAK;  end if;
```

**Bloc à remplacer**

```ada
      CHECK_NAME_COHERENCE( D( LX_SYMREP, SEMSTAK( SSITOP-3 ).ELMT ) );
```

**Bloc à insérer à la place**

```ada
      declare
        NOM	: TREE	:= SEMSTAK( SSITOP-3 ).ELMT;
      begin
        if  NOM.TY = DN_INDEXED  then								--| LOT 95 : ACCEPT E (I) ... END E ; (b95006a)
	NOM := D( AS_NAME, NOM );
        end if;
        CHECK_NAME_COHERENCE( D( LX_SYMREP, NOM ) );
      end;
```


## `idl-sem_phase-att_walk.adb`

### WALK_ATTRIBUTE_PREFIX, préfixe type

**Ancre**

```ada
	  STASH_DEFSET (PREFIX, DEFSET);
	  PREFIX := RESOLVE_EXP (PREFIX, PREFIX_TYPE_OUT);
	else
	  PREFIX_ID   := ID;
	  PREFIX	    := RESOLVE_NAME (PREFIX, GET_THE_ID (DEFSET));
	  PREFIX_TYPE := D (SM_TYPE_SPEC, ID);
```

**Bloc à insérer après l'ancre**

```ada
	  if REQ_UTIL.EST_EN_ATTENTE (D (SM_TYPE_SPEC, ID)) then				--| LOT 95 (LRM 7.4.1 ; b74103c)
	    ERROR (D (LX_SRCPOS, PREFIX), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	  end if;
```

### WALK_ATTRIBUTE_PREFIX, autre préfixe

**Ancre**

```ada
	    PREFIX    := RESOLVE_NAME (PREFIX, GET_THE_ID (DEFSET));
	    return;
	end case;
        when DN_BLOCK_LOOP_ID =>
	ERROR (D (LX_SRCPOS, PREFIX), "CANNOT BE ATTRIBUTE PREFIX");
	return;
```

**Bloc à remplacer**

```ada
        when others =>
	Put_Line ("!! INVALID ID NODE FOR ATTRIBUTE PREFIX");
	raise Program_Error;
```

**Bloc à insérer à la place**

```ada
        when others =>									--| LOT 95 : ERREUR, PAS DE PLANTAGE (bd7201c)
	ERROR (D (LX_SRCPOS, PREFIX), "CANNOT BE ATTRIBUTE PREFIX");
	return;
```


## `idl-sem_phase-def_util.adb`

### HEADER_IS_HOMOGRAPH

**Ancre**

```ada
--|=================================================================================================

--|				HEADER_IS_HOMOGRAPH

--|_________________________________________________________________________________________________
  function HEADER_IS_HOMOGRAPH ( HEADER_1 :TREE; PARAM_S_2 :TREE; RESULT_TYPE_2 : TREE := TREE_VOID ) return BOOLEAN is
```

**Bloc à remplacer**

```ada
    KIND_1	: constant NODE_NAME	:= HEADER_1.TY;
  begin
```

**Bloc à insérer à la place**

```ada
    KIND_1	: NODE_NAME;
  begin
    if HEADER_1.PT /= P then								--| LOT 95 : DEFINITION EN ERREUR (TREE_FALSE,
      return TRUE;									--| b83004a) : HOMOGRAPHE, NON SURCHARGEABLE
    end if;
    KIND_1 := HEADER_1.TY;
```

### GET_PRIOR_HOMOGRAPH_DEF

**Ancre**

```ada
  end GET_PRIOR_DEF;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function GET_PRIOR_HOMOGRAPH_DEF (DEF : TREE) return TREE is
    HEADER : TREE := D (XD_HEADER, DEF);
  begin
```

**Bloc à remplacer**

```ada
    if HEADER.TY = DN_FUNCTION_SPEC then
```

**Bloc à insérer à la place**

```ada
    if HEADER.PT /= P or else HEADER.TY not in CLASS_SUBP_ENTRY_HEADER then		--| LOT 95 : EN-TETE D'UN AUTRE GENRE
      return TREE_VOID;								--| (bc3016a) : PAS D'HOMOGRAPHE SURCHARGEABLE
    elsif HEADER.TY = DN_FUNCTION_SPEC then
```

### GET_BASE_TYPE

**Ancre**

```ada
      when DN_DISCRETE_SUBTYPE =>
        TYPE_SPEC := GET_BASE_TYPE (D (AS_NAME, D (AS_SUBTYPE_INDICATION, TYPE_SPEC)));
      when DN_SUBTYPE_INDICATION =>
        TYPE_SPEC := D (SM_TYPE_SPEC, D (AS_NAME, TYPE_SPEC));
      when CLASS_UNSPECIFIED_TYPE =>
        null;
```

**Bloc à remplacer**

```ada
      when others =>
        Put_Line ("!! BAD PARAMETER FOR GET_BASE_TYPE");
        raise Program_Error;
```

**Bloc à insérer à la place**

```ada
      when others =>									--| LOT 95 : DEFINITION D'UN AUTRE GENRE
        return TREE_VOID;									--| (CORPS DE TACHE D'UN NON-TACHE, b83004b)
```


## `idl-sem_phase-def_walk.adb`

### EVAL_TYPE_DEF, DN_INTEGER_DEF

**Ancre**

```ada
				-- RETURN WITHOUT MODIFYING BASE TYPE, ETC.
	return TYPE_SPEC;
        end;

		    -- FOR AN INTEGER_TYPE_DEFINITION
    when DN_INTEGER_DEF =>
```

**Bloc à insérer après l'ancre**

```ada
        if D (AS_CONSTRAINT, TYPE_DEF).TY /= DN_RANGE then				--| LOT 95 : RANGE X'RANGE (b35401b)
	ERROR (D (LX_SRCPOS, TYPE_DEF), "RANGE L .. R REQUIRED");
	return TREE_VOID;
        end if;
```

### EVAL_TYPE_DEF, indice de tableau non contraint

**Ancre**

```ada
	  D (AS_NAME, INDEX, TYPE_MARK);

				        -- IF TYPE MARK WAS ACCEPTED
	  if TYPE_MARK /= TREE_VOID then

					      --STORE INDEX SUBTYPE IN INDEX NODE
```

**Bloc à remplacer**

```ada
	    D (SM_TYPE_SPEC, INDEX, D (SM_TYPE_SPEC, GET_NAME_DEFN (TYPE_MARK)));
```

**Bloc à insérer à la place**

```ada
	    if A_ATTRIBUT (SM_TYPE_SPEC, GET_NAME_DEFN (TYPE_MARK)) then			--| LOT 95 : MARQUE EN ERREUR (b33301a)
	      D (SM_TYPE_SPEC, INDEX, D (SM_TYPE_SPEC, GET_NAME_DEFN (TYPE_MARK)));
	    end if;
```

### EVAL_TYPE_DEF, DN_DERIVED_DEF

**Ancre**

```ada

	SUBTYPE_SPEC	: TREE;
        begin

				-- EVALUATE THE PARENT TYPE
	PARENT_TYPE := EVAL_SUBTYPE_INDICATION( SUBTYPE_INDICATION );
```

**Bloc à insérer après l'ancre**

```ada
	if REQ_UTIL.EST_EN_ATTENTE( PARENT_TYPE ) then						--| LOT 95 (LRM 7.4.1 ; b74103a)
	  ERROR( D( LX_SRCPOS, SUBTYPE_INDICATION ), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION" );
	end if;
```

### GET_SUBTYPE_OF_DISCRETE_RANGE

**Ancre**

```ada

  function GET_SUBTYPE_OF_DISCRETE_RANGE (DISCRETE_RANGE : TREE) return TREE is
    RESULT : TREE;
  begin
    case DISCRETE_RANGE.TY is
      when DN_RANGE =>
```

**Bloc à remplacer**

```ada
        RESULT := COPY_NODE (GET_BASE_STRUCT (D (SM_TYPE_SPEC, DISCRETE_RANGE)));
```

**Bloc à insérer à la place**

```ada
        RESULT := GET_BASE_STRUCT (D (SM_TYPE_SPEC, DISCRETE_RANGE));
        if RESULT.PT /= P or else RESULT.TY not in DN_ENUMERATION .. DN_INTEGER then		--| LOT 95 : INTERVALLE EN ERREUR, SANS
	  return TREE_VOID;								--| TYPE (b32202a)
        end if;
        RESULT := COPY_NODE (RESULT);
```


## `idl-sem_phase-exp_type.adb`

### EVAL_EXP_TYPES, DN_QUALIFIED

**Ancre**

```ada

      when DN_QUALIFIED =>
        declare
	NAME	: constant TREE	:= D( AS_NAME, EXP );
	TYPE_SPEC : TREE		:= EVAL_TYPE_MARK( NAME );
        begin
```

**Bloc à insérer après l'ancre**

```ada
	if REQ_UTIL.EST_EN_ATTENTE( TYPE_SPEC ) then						--| LOT 95 (LRM 7.4.1 ; b74103b)
	  ERROR( D( LX_SRCPOS, EXP ), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION" );
	end if;
```

### EVAL_EXP_TYPES, DN_SUBTYPE_ALLOCATOR

**Ancre**

```ada
      when DN_SUBTYPE_ALLOCATOR =>
        declare
	SUBTYPE_INDICATION  : constant TREE	:= D( AS_SUBTYPE_INDICATION, EXP );
	TYPE_SPEC		: TREE		:= EVAL_SUBTYPE_INDICATION( SUBTYPE_INDICATION );
	ANY_ACCESS_OF	: TREE		:= MAKE( DN_ANY_ACCESS_OF );
        begin
```

**Bloc à insérer après l'ancre**

```ada
	if REQ_UTIL.EST_EN_ATTENTE( TYPE_SPEC ) then						--| LOT 95 (LRM 7.4.1 ; b74103g)
	  ERROR( D( LX_SRCPOS, EXP ), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION" );
	end if;
```

### EVAL_SUBTYPE_INDICATION

**Ancre**

```ada
		    -- NOTE CONSTRAINT EVALUATED IN RESOLVE PASS
      return BASE_TYPE;

    elsif EXP.TY = DN_USED_OBJECT_ID or else EXP.TY = DN_SELECTED then
      return EVAL_TYPE_MARK (EXP);

```

**Bloc à remplacer**

```ada
    else
      PUT_LINE ("!! $$$$ NODE SHOULD BE SUBTYPE INDICATION");
      raise PROGRAM_ERROR;
```

**Bloc à insérer à la place**

```ada
    else										--| LOT 95 : PROGRAMME ILLEGAL (b33205a) :
      if A_ATTRIBUT (LX_SRCPOS, EXP) then							--| ERREUR, PAS DE PLANTAGE
        ERROR (D (LX_SRCPOS, EXP), "SUBTYPE INDICATION EXPECTED");
      end if;
      return TREE_VOID;
```


## `idl-sem_phase-expreso.adb`

### GET_NAME_DEFN

**Ancre**

```ada
      when DN_VOID =>
        return TREE_VOID;
      when DN_SELECTED =>
        return D (SM_DEFN, D (AS_DESIGNATOR, NAME));
      when CLASS_DESIGNATOR =>
        return D (SM_DEFN, NAME);
```

**Bloc à remplacer**

```ada
      when others =>
        Put_Line ("!! GET_NAME_DEFN: INVALID PARAMETER");
        raise Program_Error;
```

**Bloc à insérer à la place**

```ada
      when others =>									--| LOT 95 : PAS UN NOM (b33301a) : ERREUR
        if A_ATTRIBUT (LX_SRCPOS, NAME) then
          ERROR (D (LX_SRCPOS, NAME), "NAME EXPECTED");
        end if;
        return TREE_VOID;
```

### RESOLVE_EXP, DN_ATTRIBUTE

**Ancre**

```ada

      when DN_ATTRIBUTE =>
        declare
	NEW_EXP : TREE;
        begin
	NEW_EXP := RESOLVE_ATTRIBUTE (EXP);
```

**Bloc à remplacer**

```ada
	if D (SM_EXP_TYPE, NEW_EXP).TY in CLASS_UNSPECIFIED_TYPE then
```

**Bloc à insérer à la place**

```ada
	if A_ATTRIBUT (SM_EXP_TYPE, NEW_EXP) and then D (SM_EXP_TYPE, NEW_EXP).TY in CLASS_UNSPECIFIED_TYPE then	--| LOT 95 : 'RANGE ICI (b32201a)
```

### RESOLVE_EXP, DN_RANGE_MEMBERSHIP (marque de type)

**Ancre**

```ada
	  D (AS_EXP, EXP, EXP_NODE);
	  RANGE_NODE := RESOLVE_RANGE (RANGE_NODE, GET_THE_TYPE (TYPESET));
	  D (AS_RANGE, EXP, RANGE_NODE);
	  D (SM_EXP_TYPE, EXP, PREDEFINED_BOOLEAN);
	else
	  TYPE_MARK_TYPE := EVAL_TYPE_MARK (RANGE_NODE);
```

**Bloc à insérer après l'ancre**

```ada
	  if REQ_UTIL.EST_EN_ATTENTE (TYPE_MARK_TYPE) then					--| LOT 95 (LRM 7.4.1 ; b74103h)
	    ERROR (D (LX_SRCPOS, EXP), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	  end if;
```

### RESOLVE_SUBTYPE_INDICATION, DN_FIXED_CONSTRAINT

**Ancre**

```ada
	D (SM_RANGE, NEW_TYPE_SPEC, CONSTRAINT);
	D (SM_DERIVED, NEW_TYPE_SPEC, TREE_VOID);
        else
	ERROR (D (LX_SRCPOS, CONSTRAINT), "RANGE CONSTRAINT NOT ALLOWED");
        end if;
      when DN_FIXED_CONSTRAINT =>
```

**Bloc à remplacer**

```ada
        if TYPE_STRUCT.TY = DN_FIXED then
```

**Bloc à insérer à la place**

```ada
        if TYPE_STRUCT.TY = DN_FIXED and then NEW_TYPE_SPEC.TY = DN_FIXED then			--| LOT 95 : PAS UN INCOMPLET (b38105a)
```

### RESOLVE_SUBTYPE_INDICATION, DN_FLOAT_CONSTRAINT

**Ancre**

```ada
	end;
        else
	ERROR (D (LX_SRCPOS, CONSTRAINT), "FIXED CONSTRAINT NOT ALLOWED");
        end if;

      when DN_FLOAT_CONSTRAINT =>
```

**Bloc à remplacer**

```ada
        if TYPE_STRUCT.TY = DN_FLOAT then
```

**Bloc à insérer à la place**

```ada
        if TYPE_STRUCT.TY = DN_FLOAT and then NEW_TYPE_SPEC.TY = DN_FLOAT then			--| LOT 95 : PAS UN INCOMPLET (b38105a)
```


## `idl-sem_phase-gen_subs.adb`

### REPLACE_NODE

**Ancre**

```ada
			--========--
	procedure		REPLACE_NODE			( NODE	  :in out TREE;
							  NODE_HASH :in out NODE_HASH_TYPE )
  is
    OLD_NODE	: constant TREE	:= NODE;
  begin
```

**Bloc à insérer après l'ancre**

```ada
    if NODE = TREE_VOID then									--| LOT 95 : TYPE EN ERREUR (b49007a)
      return;
    end if;
```

### SUBSTITUTE, noeud invalide

**Ancre**

```ada
	| DN_TASK_BODY		| DN_SUBUNIT		| CLASS_STM_ELEM
	| CLASS_TEST_CLAUSE_ELEM	| CLASS_ITERATION		| CLASS_ALTERNATIVE_ELEM
	| CLASS_CONTEXT_ELEM	| DN_COMPILATION		| DN_COMPILATION_UNIT
	| DN_UNIVERSAL_INTEGER	| DN_UNIVERSAL_FIXED	| DN_UNIVERSAL_REAL
	| DN_USER_ROOT		| DN_TRANS_WITH .. DN_NULLARY_CALL
	=>
```

**Bloc à insérer après l'ancre**

```ada
	if DI( XD_ERR_COUNT, TREE_ROOT ) > 0 then						--| LOT 95 : PROGRAMME DEJA EN ERREUR
	  return;									--| (INSTANCIATION CIRCULAIRE, bc3009a) : PAS DE COPIE
	end if;
```

### FORMELS_TYPES_A_L_ACTUEL

**Ancre**

```ada
      if DECL.TY = DN_SUBTYPE_DECL then
        NOUVEAU := D( AS_SOURCE_NAME, DECL );
        ACTUEL  := D( AS_SUBTYPE_INDICATION, DECL );
        while ACTUEL.TY = DN_SELECTED loop
	ACTUEL := D( AS_DESIGNATOR, ACTUEL );
        end loop;
```

**Bloc à remplacer**

```ada
        if ACTUEL.TY = DN_USED_NAME_ID or else ACTUEL.TY = DN_USED_OBJECT_ID then
```

**Bloc à insérer à la place**

```ada
        if ( ACTUEL.TY = DN_USED_NAME_ID or else ACTUEL.TY = DN_USED_OBJECT_ID )
	  and then D( SM_DEFN, ACTUEL ).TY in CLASS_TYPE_NAME					--| LOT 95 : ACTUEL EN ERREUR (bc3001d)
        then
```


## `idl-sem_phase-instant.adb`

### Déclarations du corps (arcs d'instanciation)

**Ancre**

```ada
    SYM	 : TREE;
    ACTUAL : TREE;
  end record;

  type FORMAL_ARRAY_TYPE is array (Positive range <>) of FORMAL_ARRAY_DATA;

```

**Bloc à insérer après l'ancre**

```ada
  MAX_ARCS	: constant	:= 4000;							--| LOT 95 : ARCS "LE GENERIQUE E INSTANCIE
  type ARC_TYPE is record								--| LE GENERIQUE X" (SPECIFICATION OU CORPS),
    E, X	: TREE;									--| RELEVES AU PARCOURS : UNE INSTANCIATION
  end record;										--| CIRCULAIRE EST ILLEGALE (LRM 12.3)
  ARCS		: array (1 .. MAX_ARCS) of ARC_TYPE;
  NB_ARCS	: NATURAL	:= 0;

```

### ATTEINT ; WALK_INSTANTIATION (CIRCULAIRE)

**Ancre**

```ada
      COUNT := COUNT + 1;
      TEMP  := TAIL (TEMP);
    end loop;
    return COUNT;
  end LENGTH;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
```

**Bloc à remplacer**

```ada
      --|
  procedure WALK_INSTANTIATION (UNIT_ID : TREE; INSTANTIATION : TREE; H : H_TYPE) is
    GEN_ASSOC_S : constant TREE := D (AS_GENERAL_ASSOC_S, INSTANTIATION);
    NAME	      : TREE	  := D (AS_NAME, INSTANTIATION);

    UNIT_DEF   : constant TREE := GET_DEF_FOR_ID (UNIT_ID);
    GENERIC_ID : TREE;
    NODE_HASH  : NODE_HASH_TYPE;
    NEW_DECL_S : TREE;
    UNIT_SPEC  : TREE;
  begin

	      -- RESOLVE THE GENERIC UNIT NAME
    NAME := WALK_NAME (DN_GENERIC_ID, NAME);
    D (AS_NAME, INSTANTIATION, NAME);
    GENERIC_ID := GET_NAME_DEFN (NAME);

	      -- QUIT IF NO GENERIC UNIT WAS FOUND
    if GENERIC_ID = TREE_VOID then
      return;
    end if;
```

**Bloc à insérer à la place**

```ada
      --| LOT 95 : CIBLE EST-ELLE ATTEINTE DEPUIS DEPART PAR LES ARCS D'INSTANCIATION ?
  function ATTEINT ( DEPART, CIBLE :TREE; PROFONDEUR :NATURAL ) return BOOLEAN is
  begin
    if DEPART = CIBLE then
      return TRUE;
    end if;
    if PROFONDEUR = 0 then
      return FALSE;
    end if;
    for I in 1 .. NB_ARCS loop
      if ARCS( I ).E = DEPART and then ATTEINT( ARCS( I ).X, CIBLE, PROFONDEUR - 1 ) then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end ATTEINT;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  procedure WALK_INSTANTIATION (UNIT_ID : TREE; INSTANTIATION : TREE; H : H_TYPE) is
    GEN_ASSOC_S : constant TREE := D (AS_GENERAL_ASSOC_S, INSTANTIATION);
    NAME	      : TREE	  := D (AS_NAME, INSTANTIATION);

    UNIT_DEF   : constant TREE := GET_DEF_FOR_ID (UNIT_ID);
    GENERIC_ID : TREE;
    NODE_HASH  : NODE_HASH_TYPE;
    NEW_DECL_S : TREE;
    UNIT_SPEC  : TREE;

    function  CIRCULAIRE ( GEN :TREE ) return BOOLEAN is					--| LOT 95 : INSTANCE D'UN GENERIQUE QUI
      REGION	: TREE	:= H.REGION_DEF;							--| CONDUIT A UN GENERIQUE ENGLOBANT
      ENGLOBANT	: TREE;									--| (LRM 12.3 ; bc3009a) ; SINON L'ARC
      PROCHE	: TREE	:= TREE_VOID;							--| ENGLOBANT LE PLUS PROCHE -> GEN EST NOTE
    begin
      while REGION /= TREE_VOID and then A_ATTRIBUT (XD_SOURCE_NAME, REGION) loop
        ENGLOBANT := D (XD_SOURCE_NAME, REGION);
        if ENGLOBANT.TY = DN_GENERIC_ID then
	  if ATTEINT (GEN, ENGLOBANT, 20) then
	    return TRUE;
	  end if;
	  if PROCHE = TREE_VOID then
	    PROCHE := ENGLOBANT;
	  end if;
        end if;
        exit when not A_ATTRIBUT (XD_REGION_DEF, REGION);
        REGION := D (XD_REGION_DEF, REGION);
      end loop;
      if PROCHE /= TREE_VOID and then NB_ARCS < MAX_ARCS then
        NB_ARCS := NB_ARCS + 1;
        ARCS (NB_ARCS) := (E => PROCHE, X => GEN);
      end if;
      return FALSE;
    end CIRCULAIRE;

  begin

	      -- RESOLVE THE GENERIC UNIT NAME
    NAME := WALK_NAME (DN_GENERIC_ID, NAME);
    D (AS_NAME, INSTANTIATION, NAME);
    GENERIC_ID := GET_NAME_DEFN (NAME);

	      -- QUIT IF NO GENERIC UNIT WAS FOUND
    if GENERIC_ID = TREE_VOID then
      return;
    end if;
    if CIRCULAIRE (GENERIC_ID) then								--| LOT 95
      ERROR (D (LX_SRCPOS, NAME), "GENERIC UNIT INSTANTIATED WITHIN ITSELF");
      return;
    end if;
```

### VERIFIER_ACTUEL_TYPE (avant WALK_GENERIC_ACTUAL)

**Ancre**

```ada
        FORMAL (ITEM_COUNT).ACTUAL := TREE_VOID;
      end if;
    end loop;
  end SPREAD_GENERIC_FORMALS;
      --|-------------------------------------------------------------------------------------------
      --|
```

**Bloc à insérer après l'ancre**

```ada
      --|-------------------------------------------------------------------------------------------
      --| LOT 95 : CONCORDANCE DE L'ACTUEL D'UN TYPE FORMEL ET DU FORMEL (LRM 12.3.2 A 12.3.5).  UN TYPE
      --| FORMEL DEJA ASSOCIE (INDICE, COMPOSANT, DESIGNE, DISCRIMINANT D'UN FORMEL SUIVANT) VAUT SON ACTUEL,
      --| PAR NODE_HASH.  SEULS LES TYPES DE BASE ET LE CARACTERE CONTRAINT OU NON SONT CONTROLES ICI : L'EGALITE
      --| DES CONTRAINTES SE VERIFIE A L'INSTANCIATION (CONSTRAINT_ERROR, cc3407a).  LA REGLE DE 12.3.2 SUR
      --| L'ACTUEL NON CONTRAINT D'UN FORMEL SANS DISCRIMINANTS DEPEND DE L'USAGE DU FORMEL (VARIABLE,
      --| COMPOSANT, ALLOCATEUR) : ELLE N'EST PAS CONTROLEE (cc1111a, bc3205a).
  procedure VERIFIER_ACTUEL_TYPE (NODE_HASH : in out NODE_HASH_TYPE; FORMAL_ID : TREE; ACTUAL_EXP : TREE) is
    FS	: constant TREE	:= D (SM_TYPE_SPEC, FORMAL_ID);				--| SOUS-TYPE FORMEL
    DEFN	: TREE;
    ACT	: TREE;									--| SOUS-TYPE ACTUEL
    FB	: TREE;									--| STRUCTURES DE BASE
    AB	: TREE;

    procedure SIGNALER (MSG : STRING) is
    begin
      ERROR (D (LX_SRCPOS, ACTUAL_EXP), MSG);
    end SIGNALER;

    function EST_TYPE (T : TREE) return BOOLEAN is
    begin
      return T /= TREE_VOID and then T.PT = P and then T.TY in CLASS_TYPE_SPEC;
    end EST_TYPE;

    function IMAGE (F : TREE) return TREE is					--| UN FORMEL ASSOCIE : LA BASE DE L'ACTUEL
      X	: TREE;
    begin
      if not EST_TYPE (F) then
        return F;
      end if;
      X := GET_BASE_STRUCT (F);
      SEARCH_NODE_HASH (NODE_HASH, X);
      if X /= GET_BASE_STRUCT (F) then
        return X;
      end if;
      X := GET_BASE_TYPE (F);
      SEARCH_NODE_HASH (NODE_HASH, X);
      if X /= GET_BASE_TYPE (F) then
        return X;
      end if;
      return F;
    end IMAGE;

    function MEME_BASE (F, A : TREE) return BOOLEAN is
      FI	: constant TREE	:= IMAGE (F);
    begin
      if not EST_TYPE (FI) or else not EST_TYPE (A) then
        return TRUE;									--| EN ERREUR AILLEURS
      end if;
      return GET_BASE_TYPE (FI) = GET_BASE_TYPE (A) or else GET_BASE_STRUCT (FI) = GET_BASE_STRUCT (A);
    end MEME_BASE;

    function MEME_SOUS_TYPE (F, A : TREE) return BOOLEAN is				--| MEME BASE ; COMPOSITES TOUS DEUX
    begin										--| CONTRAINTS OU TOUS DEUX NON CONTRAINTS
      if not MEME_BASE (F, A) then
        return FALSE;
      end if;
      if F = A or else not EST_TYPE (F) or else not EST_TYPE (A) or else IMAGE (F) /= F
        or else F.TY in CLASS_SCALAR or else A.TY in CLASS_SCALAR
      then
        return TRUE;
      end if;
      return (F.TY in CLASS_CONSTRAINED) = (A.TY in CLASS_CONSTRAINED);
    end MEME_SOUS_TYPE;

    function DISCRIMINANTS (T : TREE) return SEQ_TYPE is				--| LES IDS DE DISCRIMINANT, A PLAT
      RESULT	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
      LD, LI	: SEQ_TYPE;
      DD, XI	: TREE;
    begin
      if not EST_TYPE (T) or else not A_ATTRIBUT (SM_DISCRIMINANT_S, T) or else D (SM_DISCRIMINANT_S, T) = TREE_VOID then
        return RESULT;
      end if;
      LD := LIST (D (SM_DISCRIMINANT_S, T));
      while not IS_EMPTY (LD) loop
        POP (LD, DD);
        if DD.TY = DN_DSCRMT_DECL then
	LI := LIST (D (AS_SOURCE_NAME_S, DD));
	while not IS_EMPTY (LI) loop
	  POP (LI, XI);
	  RESULT := APPEND (RESULT, XI);
	end loop;
        end if;
      end loop;
      return RESULT;
    end DISCRIMINANTS;

    procedure VERIFIER_PRIVE is							--| LRM 12.3.2
      LF, LA	: SEQ_TYPE;
      XF, XA	: TREE;
    begin
      if FS.TY = DN_PRIVATE and then not IS_NONLIMITED_TYPE (ACT) then
        SIGNALER ("NONLIMITED TYPE REQUIRED AS ACTUAL FOR NONLIMITED PRIVATE FORMAL");
        return;
      end if;
      LF := DISCRIMINANTS (FS);
      if not IS_EMPTY (LF) then
        if ACT.TY in CLASS_CONSTRAINED then
	SIGNALER ("UNCONSTRAINED ACTUAL REQUIRED FOR FORMAL WITH DISCRIMINANTS");
	return;
        end if;
        if ACT.TY = DN_RECORD or else ACT.TY in CLASS_PRIVATE_SPEC then
	LA := DISCRIMINANTS (ACT);
        else
	LA := (TREE_NIL, TREE_NIL);
        end if;
        while not IS_EMPTY (LF) and then not IS_EMPTY (LA) loop
	POP (LF, XF);
	POP (LA, XA);
	if not MEME_BASE (D (SM_OBJ_TYPE, XF), D (SM_OBJ_TYPE, XA)) then
	  SIGNALER ("DISCRIMINANT TYPES OF ACTUAL AND FORMAL DIFFER");
	  return;
	end if;
        end loop;
        if not IS_EMPTY (LF) or else not IS_EMPTY (LA) then
	SIGNALER ("ACTUAL AND FORMAL HAVE DIFFERENT NUMBERS OF DISCRIMINANTS");
        end if;
      end if;
    end VERIFIER_PRIVE;

    procedure VERIFIER_TABLEAU is							--| LRM 12.3.4
      LF, LA	: SEQ_TYPE;
      XF, XA	: TREE;
      CONTRAINT	: constant BOOLEAN	:= FS.TY = DN_CONSTRAINED_ARRAY;
    begin
      if AB.TY /= DN_ARRAY then
        SIGNALER ("ARRAY TYPE REQUIRED AS GENERIC ACTUAL");
        return;
      end if;
      if CONTRAINT /= (ACT.TY = DN_CONSTRAINED_ARRAY) and then ACT.TY not in CLASS_PRIVATE_SPEC then	--| VUE PRIVEE D'UN TABLEAU (c74302b)
        SIGNALER ("ACTUAL AND FORMAL ARRAYS MUST BE BOTH CONSTRAINED OR BOTH UNCONSTRAINED");
        return;
      end if;
      LF := LIST (D (SM_INDEX_S, FB));
      LA := LIST (D (SM_INDEX_S, AB));
      while not IS_EMPTY (LF) and then not IS_EMPTY (LA) loop
        POP (LF, XF);
        POP (LA, XA);
        if not MEME_BASE (D (SM_TYPE_SPEC, XF), D (SM_TYPE_SPEC, XA)) then
	SIGNALER ("INDEX SUBTYPES OF ACTUAL AND FORMAL DIFFER");
	return;
        end if;
      end loop;
      if not IS_EMPTY (LF) or else not IS_EMPTY (LA) then
        SIGNALER ("ACTUAL AND FORMAL ARRAYS HAVE DIFFERENT DIMENSIONS");
        return;
      end if;
      if not MEME_SOUS_TYPE (D (SM_COMP_TYPE, FB), D (SM_COMP_TYPE, AB)) then
        SIGNALER ("COMPONENT SUBTYPES OF ACTUAL AND FORMAL DIFFER");
      end if;
    end VERIFIER_TABLEAU;

  begin
    if not EST_TYPE (FS) or else ACTUAL_EXP = TREE_VOID then
      return;
    end if;
    DEFN := GET_NAME_DEFN (ACTUAL_EXP);
    if DEFN = TREE_VOID or else DEFN.PT /= P or else DEFN.TY not in CLASS_TYPE_NAME then
      return;
    end if;
    ACT := D (SM_TYPE_SPEC, DEFN);
    if not EST_TYPE (ACT) then
      return;
    end if;
    if EST_EN_ATTENTE (ACT) then								--| LRM 7.4.1 (b74103e)
      SIGNALER ("PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
      return;
    end if;
    FB := GET_BASE_STRUCT (FS);
    AB := GET_BASE_STRUCT (ACT);
    if not EST_TYPE (FB) or else not EST_TYPE (AB) then
      return;
    end if;

    if FORMAL_ID.TY = DN_PRIVATE_TYPE_ID or else FORMAL_ID.TY = DN_L_PRIVATE_TYPE_ID then
      VERIFIER_PRIVE;
    else
      case FB.TY is
        when DN_ENUMERATION =>							--| LRM 12.3.3
	if AB.TY /= DN_ENUMERATION and then AB.TY /= DN_INTEGER then
	  SIGNALER ("DISCRETE TYPE REQUIRED AS GENERIC ACTUAL");
	end if;
        when DN_INTEGER =>
	if AB.TY /= DN_INTEGER then
	  SIGNALER ("INTEGER TYPE REQUIRED AS GENERIC ACTUAL");
	end if;
        when DN_FLOAT =>
	if AB.TY /= DN_FLOAT then
	  SIGNALER ("FLOATING POINT TYPE REQUIRED AS GENERIC ACTUAL");
	end if;
        when DN_FIXED =>
	if AB.TY /= DN_FIXED then
	  SIGNALER ("FIXED POINT TYPE REQUIRED AS GENERIC ACTUAL");
	end if;
        when DN_ARRAY =>
	VERIFIER_TABLEAU;
        when DN_ACCESS =>								--| LRM 12.3.5
	if AB.TY /= DN_ACCESS then
	  SIGNALER ("ACCESS TYPE REQUIRED AS GENERIC ACTUAL");
	elsif not MEME_BASE (D (SM_DESIG_TYPE, FB), D (SM_DESIG_TYPE, AB)) then
	  SIGNALER ("DESIGNATED TYPES OF ACTUAL AND FORMAL DIFFER");
	end if;
        when others =>
	null;
      end case;
    end if;
  end VERIFIER_ACTUEL_TYPE;
      --|-------------------------------------------------------------------------------------------
      --|
```

### WALK_GENERIC_ACTUAL

**Ancre**

```ada
        EVAL_EXP_TYPES (ACTUAL_EXP, TYPESET);
        REQUIRE_TYPE (GET_BASE_TYPE (BASE_TYPE), ACTUAL_EXP, TYPESET);
        ACTUAL_EXP := RESOLVE_EXP (ACTUAL_EXP, TYPESET);

      when DN_TYPE_ID =>
        ACTUAL_EXP := WALK_TYPE_MARK (ACTUAL_EXP);
```

**Bloc à remplacer**

```ada
		    -- $$$$ NEED TO CHECK COMPATIBILITY

      when DN_PRIVATE_TYPE_ID | DN_L_PRIVATE_TYPE_ID =>
        ACTUAL_EXP := WALK_TYPE_MARK (ACTUAL_EXP);
		    -- $$$$ NEED TO CHECK COMPATIBILITY FOR PRIVATE
```

**Bloc à insérer à la place**

```ada
        VERIFIER_ACTUEL_TYPE (NODE_HASH, FORMAL_ID, ACTUAL_EXP);				--| LOT 95 (LRM 12.3.3 A 12.3.5)

      when DN_PRIVATE_TYPE_ID | DN_L_PRIVATE_TYPE_ID =>
        ACTUAL_EXP := WALK_TYPE_MARK (ACTUAL_EXP);
        VERIFIER_ACTUEL_TYPE (NODE_HASH, FORMAL_ID, ACTUAL_EXP);				--| LOT 95 (LRM 12.3.2)
```

### CONSTRUCT_INSTANCE_DECL

**Ancre**

```ada
        end if;
        NEW_ID   := MAKE_VARIABLE_ID (SM_OBJ_TYPE => SUBTYPE_NODE, SM_INIT_EXP => ACTUAL_EXP, SM_RENAMES_OBJ => True);
        NEW_DECL := MAKE_RENAMES_OBJ_DECL (LX_SRCPOS => SRCPOS, AS_SOURCE_NAME => NEW_ID, AS_TYPE_MARK_NAME => TREE_VOID, AS_NAME => ACTUAL_EXP);

      when CLASS_TYPE_NAME =>
        DEFN := GET_NAME_DEFN (ACTUAL_EXP);
```

**Bloc à insérer après l'ancre**

```ada
        if DEFN /= TREE_VOID and then ( DEFN.PT /= P or else DEFN.TY not in CLASS_TYPE_NAME ) then	--| LOT 95 : L'ACTUEL D'UN TYPE FORMEL
	  ERROR (SRCPOS, "TYPE MARK REQUIRED AS GENERIC ACTUAL");			--| N'EST PAS UN TYPE (b83030b, bc3005a)
	  DEFN := TREE_VOID;
        end if;
```


## `idl-sem_phase-nod_walk.adb`

### EST_COMPOSANT (avant IS_CONSTANT_EXP)

**Ancre**

```ada
        D (SM_SPEC, NEW_ID, SPEC);
      end;
    end if;
  end CHECK_EQUALITY_OPERATOR;
      --|-------------------------------------------------------------------------------------------
      --|	      FUNCTION IS_CONSTANT_EXP
```

**Bloc à insérer après l'ancre**

```ada
  function EST_COMPOSANT (H : H_TYPE) return BOOLEAN is					--| LOT 95 : DECLARATION DE COMPOSANT : LA
    SOURCE	: TREE;									--| REGION EST CELLE D'UN TYPE ARTICLE (LRM
  begin										--| 7.4.1 : UN TYPE PRIVE EN ATTENTE Y EST
    if H.REGION_DEF = TREE_VOID or else not A_ATTRIBUT (XD_SOURCE_NAME, H.REGION_DEF) then	--| ADMIS, c74305a)
      return FALSE;
    end if;
    SOURCE := D (XD_SOURCE_NAME, H.REGION_DEF);
    return SOURCE.PT = P and then SOURCE.TY in CLASS_TYPE_NAME;
  end EST_COMPOSANT;

```

### WALK, DN_CONSTANT_DECL

**Ancre**

```ada

	else											--| LA D�CLARATION CONTIENT UNE SUBTYPE INDICATION
	  TYPE_SPEC := EVAL_SUBTYPE_INDICATION (TYPE_DEF);
	  RESOLVE_SUBTYPE_INDICATION (TYPE_DEF, TYPE_SPEC);
	  D (AS_TYPE_DEF, NODE, TYPE_DEF);
	end if;
```

**Bloc à insérer après l'ancre**

```ada
	if REQ_UTIL.EST_EN_ATTENTE (TYPE_SPEC) and then not EST_COMPOSANT (H) then		--| LOT 95 (LRM 7.4.1 ; b74103d)
	  ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
```

### WALK, DN_VARIABLE_DECL

**Ancre**

```ada
	else											--| INDICATION DE SOUS TYPE
	  TYPE_SPEC := EVAL_SUBTYPE_INDICATION( TYPE_DEF );						--| EVALUER LA SUBTYPE INDICATION
	  RESOLVE_SUBTYPE_INDICATION( TYPE_DEF, TYPE_SPEC );						--| LA R�SOUDRE
	  D (AS_TYPE_DEF, NODE, TYPE_DEF);

	end if;
```

**Bloc à insérer après l'ancre**

```ada
	if REQ_UTIL.EST_EN_ATTENTE (TYPE_SPEC) and then not EST_COMPOSANT (H) then		--| LOT 95 (LRM 7.4.1 ; b74103d)
	  ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
```

### WALK, DN_GENERIC_DECL (partie formelle)

**Ancre**

```ada
	while not IS_EMPTY (ITEM_LIST) loop
	  POP (ITEM_LIST, ITEM);
	  WALK (ITEM, H);
	  if ITEM.TY in CLASS_PARAM then
	    FINISH_PARAM_DECL (ITEM, H);
	  end if;
```

**Bloc à insérer après l'ancre**

```ada
	  declare									--| LOT 95 (LRM 7.4.1 ; b74103f) : PAS DE
	    TS : TREE := TREE_VOID;							--| TYPE PRIVE EN ATTENTE DANS LA PARTIE
	  begin									--| FORMELLE (OBJET, TABLEAU, ACCES)
	    if ITEM.TY in CLASS_PARAM and then D (AS_SOURCE_NAME_S, ITEM) /= TREE_VOID
	      and then not IS_EMPTY (LIST (D (AS_SOURCE_NAME_S, ITEM)))
	    then
	      TS := D (SM_OBJ_TYPE, HEAD (LIST (D (AS_SOURCE_NAME_S, ITEM))));
	    elsif ITEM.TY = DN_TYPE_DECL then
	      TS := D (SM_TYPE_SPEC, D (AS_SOURCE_NAME, ITEM));
	      if TS.PT = P and then TS.TY = DN_ACCESS then
	        TS := D (SM_DESIG_TYPE, TS);
	      end if;
	    end if;
	    if REQ_UTIL.EST_EN_ATTENTE (TS) then
	      ERROR (D (LX_SRCPOS, ITEM), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	    end if;
	  end;
```

### WALK, DN_RENAMES_OBJ_DECL

**Ancre**

```ada
	SOURCE_DEF : TREE := MAKE_DEF_FOR_ID (SOURCE_NAME, H);
	BASE_TYPE  : TREE;
	TYPESET	 : TYPESET_TYPE;
        begin
				-- EVALUATE AND RESOLVE THE TYPE MARK
	BASE_TYPE	     := GET_BASE_TYPE (EVAL_TYPE_MARK (TYPE_MARK_NAME));
```

**Bloc à insérer après l'ancre**

```ada
	if REQ_UTIL.EST_EN_ATTENTE (EVAL_TYPE_MARK (TYPE_MARK_NAME)) then			--| LOT 95 (LRM 7.4.1 ; b74103i)
	  ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
```

### WALK, DN_RENAMES_EXC_DECL

**Ancre**

```ada
				-- $$$$ WHAT ABOUT WHEN NAME IS A RENAMED EXCEPTION ?

				-- INSERT REDEFINED NAME IN SOURCE NAME
	if NAME.TY = DN_SELECTED then
	  NAME := D (AS_DESIGNATOR, NAME);
	end if;
```

**Bloc à remplacer**

```ada
	D (SM_RENAMES_EXC, SOURCE_NAME, D (SM_DEFN, NAME));
```

**Bloc à insérer à la place**

```ada
	if A_ATTRIBUT (SM_DEFN, NAME) then						--| LOT 95 : RENOMMAGE D'AUTRE CHOSE
	  D (SM_RENAMES_EXC, SOURCE_NAME, D (SM_DEFN, NAME));				--| QU'UNE EXCEPTION (b85008c)
	else
	  ERROR (D (LX_SRCPOS, NODE), "EXCEPTION NAME REQUIRED");
	end if;
```

### WALK, DN_SUBPROGRAM_BODY

**Ancre**

```ada
	end if;

	ENTER_BODY (SOURCE_DEF, H, S);
	if FIRST_NAME.TY = DN_GENERIC_ID then
	  MAKE_DEF_VISIBLE (SOURCE_DEF, D (SM_SPEC, FIRST_NAME));
	end if;
```

**Bloc à remplacer**

```ada
	if D (XD_HEADER, SOURCE_DEF).TY = DN_FUNCTION_SPEC then
```

**Bloc à insérer à la place**

```ada
	if D (XD_HEADER, SOURCE_DEF).PT /= P then						--| LOT 95 : DEFINITION EN ERREUR (NOM DEJA
	  if HEADER.TY = DN_FUNCTION_SPEC then						--| DECLARE, b33102a) : L'EN-TETE DU CORPS
	    H.RETURN_TYPE := GET_BASE_TYPE (D (AS_NAME, HEADER));
	  end if;
	elsif D (XD_HEADER, SOURCE_DEF).TY = DN_FUNCTION_SPEC then
```

### WALK, DN_PACKAGE_BODY

**Ancre**

```ada
				        -- D ( XD_STUB, SOURCE_NAME, D ( XD_STUB, FIRST_NAME));
	  ENTER_BODY (SOURCE_DEF, H, S);
				        -- SCAN SPEC FOR USE CLAUSES
	  declare
	    SPEC : TREE := D (SM_SPEC, SOURCE_NAME);
	  begin
```

**Bloc à remplacer**

```ada
	    if SPEC /= TREE_VOID then
```

**Bloc à insérer à la place**

```ada
	    if SPEC /= TREE_VOID and then A_ATTRIBUT (AS_DECL_S1, SPEC) then		--| LOT 95 : CORPS D'UN AUTRE GENRE (ba1020c)
```


## `idl-sem_phase-red_subp.adb`

### RESOLVE_CONVERSION

**Ancre**

```ada
      else
        REQUIRE_UNIQUE_TYPE( PARAM, NEW_TYPESET );
      end if;
    end if;

    PARAM := RESOLVE_EXP( PARAM, NEW_TYPESET );
```

**Bloc à insérer après l'ancre**

```ada
    if REQ_UTIL.EST_EN_ATTENTE( D( SM_TYPE_SPEC, SUBTYPE_ID ) ) then				--| LOT 95 (LRM 7.4.1 ; b74103h)
      ERROR( D( LX_SRCPOS, EXP ), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION" );
    end if;
```


## `idl-sem_phase-req_util.adb`

### Déclarations du corps

**Ancre**

```ada
					--------
package body				REQ_UTIL
is					--------
  use SET_UTIL;
  use DEF_UTIL;

```

**Bloc à insérer après l'ancre**

```ada
  PROFONDEUR_NONLIMITED	: NATURAL	:= 0;						--| LOT 95 : TYPES CIRCULAIRES (b33001a)
  PROFONDEUR_ATTENTE	: NATURAL	:= 0;						--| LOT 95 : EST_EN_ATTENTE

```

### EST_EN_ATTENTE ; IS_NONLIMITED_TYPE (garde de profondeur)

**Ancre**

```ada
    if IS_EMPTY (TYPESET) then
      ERROR (D (LX_SRCPOS, EXP), "EXP NOT OF REQUIRED TYPE");
    end if;
  end REQUIRE_TYPE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
```

**Bloc à remplacer**

```ada
  function IS_NONLIMITED_TYPE (ITEM : TREE) return Boolean is
```

**Bloc à insérer à la place**

```ada
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --| LOT 95 (LRM 7.4.1) : TYPE PRIVE DONT LA DECLARATION COMPLETE N'EST PAS ENCORE FAITE, SOUS-TYPE
      --| D'UN TEL TYPE, OU COMPOSITE QUI EN A UN SOUS-COMPOSANT.  UN TYPE PRIVE FORMEL N'EST JAMAIS
      --| COMPLETE : IL N'EST PAS EN ATTENTE.  APRES LA DECLARATION COMPLETE, SM_TYPE_SPEC DU NOEUD
      --| PRIVE DESIGNE LE TYPE COMPLET (NOD_WALK, DN_TYPE_DECL).
  function EST_EN_ATTENTE_1 (ITEM : TREE) return BOOLEAN;

  function EST_EN_ATTENTE (ITEM : TREE) return BOOLEAN is
    RESULTAT	: BOOLEAN;
  begin
    if PROFONDEUR_ATTENTE > 100 then
      return FALSE;
    end if;
    PROFONDEUR_ATTENTE := PROFONDEUR_ATTENTE + 1;
    RESULTAT := EST_EN_ATTENTE_1 (ITEM);
    PROFONDEUR_ATTENTE := PROFONDEUR_ATTENTE - 1;
    return RESULTAT;
  end EST_EN_ATTENTE;

  function EST_EN_ATTENTE_1 (ITEM : TREE) return BOOLEAN is
    T	: TREE	:= ITEM;

    function EST_FORMEL (ID : TREE) return BOOLEAN is
      REGION	: TREE;
      ITEMS	: SEQ_TYPE;
      X	: TREE;
    begin
      if ID.PT /= P or else not A_ATTRIBUT (XD_REGION, ID) then
        return FALSE;
      end if;
      REGION := D (XD_REGION, ID);
      if REGION.PT /= P or else REGION.TY /= DN_GENERIC_ID or else D (SM_GENERIC_PARAM_S, REGION) = TREE_VOID then
        return FALSE;
      end if;
      ITEMS := LIST (D (SM_GENERIC_PARAM_S, REGION));
      while not IS_EMPTY (ITEMS) loop
        POP (ITEMS, X);
        if X.TY = DN_TYPE_DECL and then D (AS_SOURCE_NAME, X) = ID then
	return TRUE;
        end if;
      end loop;
      return FALSE;
    end EST_FORMEL;

    function COMP_LIST_EN_ATTENTE (COMP_LIST : TREE) return BOOLEAN is		--| DN_COMP_LIST : AS_DECL_S, AS_VARIANT_PART
      DECL_LIST	: SEQ_TYPE;
      DECL	: TREE;
      VARIANT_PART	: TREE;
      VARIANT_LIST	: SEQ_TYPE;
      VARIANT	: TREE;
    begin
      if COMP_LIST = TREE_VOID or else COMP_LIST.PT /= P or else COMP_LIST.TY /= DN_COMP_LIST then
        return FALSE;
      end if;
      if D (AS_DECL_S, COMP_LIST) /= TREE_VOID then
        DECL_LIST := LIST (D (AS_DECL_S, COMP_LIST));
        while not IS_EMPTY (DECL_LIST) loop
	POP (DECL_LIST, DECL);
	if DECL.TY = DN_VARIABLE_DECL
	  and then EST_EN_ATTENTE (D (SM_OBJ_TYPE, HEAD (LIST (D (AS_SOURCE_NAME_S, DECL)))))
	then
	  return TRUE;
	end if;
        end loop;
      end if;
      VARIANT_PART := D (AS_VARIANT_PART, COMP_LIST);
      if VARIANT_PART.TY = DN_VARIANT_PART then
        VARIANT_LIST := LIST (D (AS_VARIANT_S, VARIANT_PART));
        while not IS_EMPTY (VARIANT_LIST) loop
	POP (VARIANT_LIST, VARIANT);
	if VARIANT.TY = DN_VARIANT and then COMP_LIST_EN_ATTENTE (D (AS_COMP_LIST, VARIANT)) then
	  return TRUE;
	end if;
        end loop;
      end if;
      return FALSE;
    end COMP_LIST_EN_ATTENTE;

  begin
    if T = TREE_VOID or else T.PT /= P or else T.TY not in CLASS_TYPE_SPEC then
      return FALSE;
    end if;
    if T.TY in CLASS_CONSTRAINED and then A_ATTRIBUT (SM_BASE_TYPE, T) then
      T := D (SM_BASE_TYPE, T);
      if T = TREE_VOID or else T.PT /= P then
        return FALSE;
      end if;
    end if;
    case T.TY is
      when DN_PRIVATE | DN_L_PRIVATE =>
        return D (SM_TYPE_SPEC, T) = TREE_VOID						--| UN DERIVE D'UN PRIVE N'EST PAS
	  and then D (XD_SOURCE_NAME, T).PT = P						--| COMPLETE : SA SOURCE EST UN TYPE_ID
	  and then D (XD_SOURCE_NAME, T).TY in DN_PRIVATE_TYPE_ID .. DN_L_PRIVATE_TYPE_ID	--| (c34009a)
	  and then D (SM_TYPE_SPEC, D (XD_SOURCE_NAME, T)) = T				--| VUE PRIVEE, PAS UN COMPLET DERIVE (c74407b)
	  and then not EST_FORMEL (D (XD_SOURCE_NAME, T));
      when DN_ARRAY =>
        return EST_EN_ATTENTE (D (SM_COMP_TYPE, T));
      when DN_RECORD =>
        return COMP_LIST_EN_ATTENTE (D (SM_COMP_LIST, T));
      when others =>
        return FALSE;
    end case;
  end EST_EN_ATTENTE_1;

  function IS_NONLIMITED_TYPE_1 (ITEM : TREE) return Boolean;

  function IS_NONLIMITED_TYPE (ITEM : TREE) return Boolean is				--| LOT 95 : UN TYPE CIRCULAIRE (ILLEGAL)
    RESULTAT : BOOLEAN;									--| NE FAIT PLUS BOUCLER LA RECURSION
  begin
    if PROFONDEUR_NONLIMITED > 1000 then
      return True;
    end if;
    PROFONDEUR_NONLIMITED := PROFONDEUR_NONLIMITED + 1;
    RESULTAT := IS_NONLIMITED_TYPE_1 (ITEM);
    PROFONDEUR_NONLIMITED := PROFONDEUR_NONLIMITED - 1;
    return RESULTAT;
  end IS_NONLIMITED_TYPE;

  function IS_NONLIMITED_TYPE_1 (ITEM : TREE) return Boolean is
```

### IS_NONLIMITED_TYPE_1

**Ancre**

```ada
      end loop;
      return True;
    end IS_NONLIMITED_COMP_LIST;

  begin -- IS_NONLIMITED_TYPE

```

**Bloc à remplacer**

```ada
    if TYPE_SPEC = TREE_VOID then
      return True;
```

**Bloc à insérer à la place**

```ada
    if TYPE_SPEC = TREE_VOID or else TYPE_SPEC.PT /= P or else TYPE_SPEC.TY not in CLASS_TYPE_SPEC then	--| LOT 95 : NOM
      return True;									--| QUI N'EST PAS UN TYPE (b52002a)
```

### IS_NONLIMITED_TYPE_1 (fin)

**Ancre**

```ada
        else
	return IS_NONLIMITED_TYPE (D (SM_COMP_TYPE, TYPE_SPEC));
        end if;
      when others =>
        return True;
    end case;
```

**Bloc à remplacer**

```ada
  end IS_NONLIMITED_TYPE;
```

**Bloc à insérer à la place**

```ada
  end IS_NONLIMITED_TYPE_1;
```


## `idl-sem_phase-set_util.adb`

### STASH_TYPESET

**Ancre**

```ada
      return DEFSET_TYPE( CAST_SEQ_TYPE( D( SM_DEFN, EXP ) ) );
    end if;
  end FETCH_DEFSET;

  procedure STASH_TYPESET (EXP : TREE; TYPESET : TYPESET_TYPE) is
  begin
```

**Bloc à remplacer**

```ada
    D (SM_EXP_TYPE, EXP, CAST_TREE (SEQ_TYPE (TYPESET)));
  end STASH_TYPESET;

  function FETCH_TYPESET (EXP : TREE) return TYPESET_TYPE is
  begin
```

**Bloc à insérer à la place**

```ada
    if not A_ATTRIBUT (SM_EXP_TYPE, EXP) then						--| LOT 95 : NOM ILLEGAL (INTERVALLE, OPERATEUR
      return;										--| EN PREFIXE...) : PAS D'ENSEMBLE (b41201a)
    end if;
    D (SM_EXP_TYPE, EXP, CAST_TREE (SEQ_TYPE (TYPESET)));
  end STASH_TYPESET;

  function FETCH_TYPESET (EXP : TREE) return TYPESET_TYPE is
  begin
    if not A_ATTRIBUT (SM_EXP_TYPE, EXP) then
      return EMPTY_TYPESET;
    end if;
```


## `idl-sem_phase-uarith.adb`

### EST_ENTIER, NOMBRE, NUMER, DENOM (début du corps)

**Ancre**

```ada

					------
package body				UARITH
is					------
    
  use UNIV_OPS, EXPRESO;
```

**Bloc à insérer après l'ancre**

```ada

			--| LOT 95 : VALEURS UNIVERSELLES MELEES OU ILLEGALES (PROGRAMME EN ERREUR, b35501a) :
			--| ENTIER ET REEL SE COMBINENT (L'ENTIER VAUT N/1) ; UNE AUTRE VALEUR DONNE TREE_VOID.
  function  EST_ENTIER ( X :TREE ) return BOOLEAN is
  begin
    if X.PT = HI then return X.NOTY = DN_NUM_VAL; elsif X.PT = P then return X.TY = DN_NUM_VAL; else return FALSE; end if;
  end EST_ENTIER;

  function  NOMBRE ( X :TREE ) return BOOLEAN is
  begin
    return EST_ENTIER( X ) or else ( X.PT = P and then X.TY = DN_REAL_VAL );
  end NOMBRE;

  function  NUMER ( X :TREE ) return TREE is
  begin
    if EST_ENTIER( X ) then return X; else return D( XD_NUMER, X ); end if;
  end NUMER;

  function  DENOM ( X :TREE ) return TREE is
  begin
    if EST_ENTIER( X ) then return U_VAL( 1 ); else return D( XD_DENOM, X ); end if;
  end DENOM;
```

### U_EQUAL

**Ancre**

```ada
			-------
  function		U_EQUAL		( LEFT, RIGHT :TREE )	return TREE
  is			-------
  begin
    if  LEFT = TREE_VOID  or  RIGHT = TREE_VOID  then
      return TREE_VOID;
```

**Bloc à remplacer**

```ada
    elsif  (LEFT.PT = HI  and then  LEFT.NOTY = DN_NUM_VAL)  or else  LEFT.TY = DN_NUM_VAL  then
      declare
        L_SPREAD, R_SPREAD	: VECTOR;
      begin
        SPREAD( LEFT, L_SPREAD );
        SPREAD( RIGHT, R_SPREAD );
        if  L_SPREAD.S = R_SPREAD.S  and then  V_EQUAL( L_SPREAD, R_SPREAD )  then
	return  U_VAL( 1 );
        else
	return  U_VAL( 0 );
        end if;
      end;
    else												--| VALEUR REELLE
      return  U_EQUAL( D( XD_NUMER, LEFT) * D( XD_DENOM, RIGHT ), D( XD_NUMER, RIGHT ) * D( XD_DENOM, LEFT ) );
```

**Bloc à insérer à la place**

```ada
    elsif  not NOMBRE( LEFT )  or else  not NOMBRE( RIGHT )  then				--| LOT 95
      return TREE_VOID;
    elsif  EST_ENTIER( LEFT )  and then  EST_ENTIER( RIGHT )  then
      declare
        L_SPREAD, R_SPREAD	: VECTOR;
      begin
        SPREAD( LEFT, L_SPREAD );
        SPREAD( RIGHT, R_SPREAD );
        if  L_SPREAD.S = R_SPREAD.S  and then  V_EQUAL( L_SPREAD, R_SPREAD )  then
	return  U_VAL( 1 );
        else
	return  U_VAL( 0 );
        end if;
      end;
    else												--| VALEUR REELLE
      return  U_EQUAL( NUMER( LEFT ) * DENOM( RIGHT ), NUMER( RIGHT ) * DENOM( LEFT ) );
```

### "<"

**Ancre**

```ada
  function		"<"		( LEFT, RIGHT : TREE )	return TREE
  is			---
  begin
    if  LEFT = TREE_VOID  or  RIGHT = TREE_VOID  then
      return  TREE_VOID;
	  
```

**Bloc à remplacer**

```ada
    elsif  ( (LEFT.PT = HI  and then  LEFT.NOTY = DN_NUM_VAL)  or else  LEFT.TY = DN_NUM_VAL )
       and then ( (RIGHT.PT = HI  and then  RIGHT.NOTY = DN_NUM_VAL)  or else  RIGHT.TY = DN_NUM_VAL )
    then
```

**Bloc à insérer à la place**

```ada
    elsif  not NOMBRE( LEFT )  or else  not NOMBRE( RIGHT )  then				--| LOT 95
      return  TREE_VOID;
    elsif  EST_ENTIER( LEFT )  and then  EST_ENTIER( RIGHT )  then
```

### "<" (branche réelle)

**Ancre**

```ada
	end if;
        end if;
        return  U_VAL( 0 );
      end;

    else												--| VALEUR REELLE
```

**Bloc à remplacer**

```ada
      return  "<" ( D( XD_NUMER, LEFT ) * D( XD_DENOM, RIGHT ),
		D( XD_NUMER, RIGHT ) * D( XD_DENOM, LEFT )
```

**Bloc à insérer à la place**

```ada
      return  "<" ( NUMER( LEFT ) * DENOM( RIGHT ),
		NUMER( RIGHT ) * DENOM( LEFT )
```

### "+" et "-"

**Ancre**

```ada
--|		FUNCTION "+"
function "+" ( LEFT, RIGHT :TREE ) return TREE is
begin
  if LEFT = TREE_VOID or RIGHT = TREE_VOID then
    return TREE_VOID;
	
```

**Bloc à remplacer**

```ada
  elsif (LEFT.PT = HI and then LEFT.NOTY = DN_NUM_VAL) or else LEFT.TY = DN_NUM_VAL then
```

**Bloc à insérer à la place**

```ada
  elsif not NOMBRE( LEFT ) or else not NOMBRE( RIGHT ) then					--| LOT 95
    return TREE_VOID;
  elsif EST_ENTIER( LEFT ) and then EST_ENTIER( RIGHT ) then
```

### "+" (branche réelle)

**Ancre**

```ada
        V_SUB ( R_SPREAD, L_SPREAD );
        return U_INT ( L_SPREAD);
      end if;
    end;
  else					--| REEL
    return U_REAL(
```

**Bloc à remplacer**

```ada
	     D ( XD_NUMER, LEFT ) * D ( XD_DENOM, RIGHT ) + D ( XD_NUMER, RIGHT ) * D ( XD_DENOM, LEFT ),
	     D ( XD_DENOM, LEFT ) * D ( XD_DENOM, RIGHT )
	     );
  end if;
end "+";
--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
--|		FUNCTION "-"
function "-" ( LEFT, RIGHT :TREE ) return TREE is
begin
  if LEFT = TREE_VOID or RIGHT = TREE_VOID then
    return TREE_VOID;
	  
  elsif (LEFT.PT = HI and then LEFT.NOTY = DN_NUM_VAL) or else LEFT.TY = DN_NUM_VAL then
```

**Bloc à insérer à la place**

```ada
	     NUMER( LEFT ) * DENOM( RIGHT ) + NUMER( RIGHT ) * DENOM( LEFT ),
	     DENOM( LEFT ) * DENOM( RIGHT )
	     );
  end if;
end "+";
--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
--|		FUNCTION "-"
function "-" ( LEFT, RIGHT :TREE ) return TREE is
begin
  if LEFT = TREE_VOID or RIGHT = TREE_VOID then
    return TREE_VOID;
	  
  elsif not NOMBRE( LEFT ) or else not NOMBRE( RIGHT ) then					--| LOT 95
    return TREE_VOID;
  elsif EST_ENTIER( LEFT ) and then EST_ENTIER( RIGHT ) then
```

### "-" (branche réelle)

**Ancre**

```ada
        V_SUB ( R_SPREAD, L_SPREAD );
        return U_INT ( L_SPREAD );
      end if;
    end;
  else -- MUST BE REAL_VAL
    return U_REAL(
```

**Bloc à remplacer**

```ada
	     D ( XD_NUMER, LEFT ) * D ( XD_DENOM, RIGHT ) - D ( XD_NUMER, RIGHT ) * D ( XD_DENOM, LEFT ),
	     D ( XD_DENOM, LEFT ) * D ( XD_DENOM, RIGHT )
	     );
  end if;
end "-";
--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
--|		FUNCTION "*"
--|
function "*" ( LEFT, RIGHT :TREE ) return TREE is
  LEFT_IS_INT	: BOOLEAN := (LEFT.PT = HI and then LEFT.NOTY = DN_NUM_VAL) or else LEFT.TY = DN_NUM_VAL;
  RIGHT_IS_INT	: BOOLEAN := (RIGHT.PT = HI and then RIGHT.NOTY = DN_NUM_VAL) or else RIGHT.TY = DN_NUM_VAL;
begin
  if LEFT = TREE_VOID or RIGHT = TREE_VOID then
```

**Bloc à insérer à la place**

```ada
	     NUMER( LEFT ) * DENOM( RIGHT ) - NUMER( RIGHT ) * DENOM( LEFT ),
	     DENOM( LEFT ) * DENOM( RIGHT )
	     );
  end if;
end "-";
--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
--|		FUNCTION "*"
--|
function "*" ( LEFT, RIGHT :TREE ) return TREE is
  LEFT_IS_INT	: BOOLEAN := EST_ENTIER( LEFT );						--| LOT 95
  RIGHT_IS_INT	: BOOLEAN := EST_ENTIER( RIGHT );
begin
  if LEFT = TREE_VOID or else RIGHT = TREE_VOID or else not NOMBRE( LEFT ) or else not NOMBRE( RIGHT ) then	--| LOT 95
```

### "*" et "/"

**Ancre**

```ada
  end if;
end "*";
--||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
--|	FUNCTION "/"
--|
function "/" ( LEFT, RIGHT :TREE ) return TREE is
```

**Bloc à remplacer**

```ada
  LEFT_IS_INT	: BOOLEAN := (LEFT.PT = HI and then LEFT.NOTY = DN_NUM_VAL) or else LEFT.TY = DN_NUM_VAL;
  RIGHT_IS_INT	: BOOLEAN := (RIGHT.PT = HI and then RIGHT.NOTY = DN_NUM_VAL) or else RIGHT.TY = DN_NUM_VAL;
begin
  if LEFT = TREE_VOID or RIGHT = TREE_VOID then
```

**Bloc à insérer à la place**

```ada
  LEFT_IS_INT	: BOOLEAN := EST_ENTIER( LEFT );						--| LOT 95
  RIGHT_IS_INT	: BOOLEAN := EST_ENTIER( RIGHT );
begin
  if LEFT = TREE_VOID or else RIGHT = TREE_VOID or else not NOMBRE( LEFT ) or else not NOMBRE( RIGHT ) then	--| LOT 95
```


## `idl-sem_phase.adb`

### REQ_UTIL (spécification) : EST_EN_ATTENTE

**Ancre**

```ada
					  EXP_2 :TREE; TYPESET_2 :TYPESET_TYPE;
					  TYPESET_OUT :out TYPESET_TYPE );
    procedure REQUIRE_TYPE			( TYPE_SPEC :TREE; EXP :TREE;
					  TYPESET :in out TYPESET_TYPE );
    function  IS_NONLIMITED_TYPE		( ITEM :TREE )			return BOOLEAN;
    function  IS_LIMITED_TYPE			( ITEM :TREE )			return BOOLEAN;
```

**Bloc à insérer après l'ancre**

```ada
    function  EST_EN_ATTENTE			( ITEM :TREE )			return BOOLEAN;		--| LOT 95 (LRM 7.4.1)
```

### GEN_SUBS (spécification) : SEARCH_NODE_HASH

**Ancre**

```ada
    PAGE_LIB_FIN		: INTEGER		:= 0;						--| DERNIERE PAGE AU DEBUT DE SEM_PHASE (PAGES SYNTAXIQUES, PUIS WITHEES)
    PAGE_SEM_ZERO		: INTEGER		:= 0;						--| PREMIERE PAGE DU LIEU D'INSERTION 1 EN SEM_PHASE

    procedure INSERT_NODE_HASH	( NODE_HASH :in out NODE_HASH_TYPE; NEW_NODE :TREE;
				  OLD_NODE :TREE );
    procedure REPLACE_NODE		( NODE :in out TREE; NODE_HASH :in out NODE_HASH_TYPE );
```

**Bloc à insérer après l'ancre**

```ada
    procedure SEARCH_NODE_HASH	( NODE_HASH :in out NODE_HASH_TYPE; NODE :in out TREE );	--| LOT 95
```

