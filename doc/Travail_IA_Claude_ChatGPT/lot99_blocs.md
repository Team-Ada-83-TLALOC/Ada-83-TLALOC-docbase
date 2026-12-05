# Lot 99 : types formels (12.3.2, 12.3.4, 12.3.5) ; others hors contexte contraint (4.3.2) ; renommage d'un formel tableau

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations.adb`

### CODE_RENAMES_OBJ_DECL : renommage d'un formel tableau, info du doublet

**Ancre**

```ada
	      PUT_LINE( "VAR " & SRC_STR & "__u, Q" );
	      PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", " );
	      CODI.REGIONS_PATH( D( SM_DEFN, NAME ) );
	      PUT_LINE( PRINT_NAME( D( LX_SYMREP, D( SM_DEFN, NAME ) ) ) & "__u" );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "__u" );

```

**Bloc à insérer après l'ancre**

```ada
	    elsif  ( SRC_TYPE.TY = DN_ARRAY  or else  SRC_TYPE.TY = DN_CONSTRAINED_ARRAY )		--| lot 99 : renommage d'un formel
	      and then  NAME.TY = DN_USED_OBJECT_ID						--| tableau : l'info est la seconde
	      and then  D( SM_DEFN, NAME ).TY in CLASS_PARAM_NAME					--| moitie du doublet du formel
	    then											--| (ses bornes, pas celles du type)
	      PUT_LINE( "VAR " & SRC_STR & "__u, Q" );
	      PUT_LINE( tab & "LVA" & tab & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", -"
		      & PRINT_NAME( D( LX_SYMREP, D( SM_DEFN, NAME ) ) ) & "_ofs" );
	      PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "__u" );

```


## `idl-sem_phase-aggreso.adb`

### CONTROLER_CHOIX : choix intervalle nul parmi plusieurs (LRM 4.3.2)

**Ancre**

```ada
	  TABLE (NB).BAS  := VALEUR (D (AS_EXP1, PLAGE));
	  TABLE (NB).HAUT := VALEUR (D (AS_EXP2, PLAGE));
	  if TABLE (NB).BAS /= TREE_VOID and then TABLE (NB).HAUT /= TREE_VOID
	    and then not ( TABLE (NB).BAS <= TABLE (NB).HAUT )
	  then
	    NB := NB - 1;									--| INTERVALLE NUL
```

**Bloc à insérer après l'ancre**

```ada
	    if AGGREGATE_ARRAY'LENGTH > 1 then							--| LOT 99 : SEUL CHOIX
	      ERROR (D (LX_SRCPOS, CHOICE), "NULL RANGE CHOICE IN AN AGGREGATE WITH SEVERAL CHOICES");	--| (LRM 4.3.2)
	    end if;
```


## `idl-sem_phase-def_walk.adb`

### Tableau contraint : composant d'un type formel (LRM 12.3.2)

**Ancre**

```ada
        begin
	COMP_TYPE := EVAL_SUBTYPE_INDICATION( SUBTYPE_INDICATION );
	RESOLVE_SUBTYPE_INDICATION( SUBTYPE_INDICATION, COMP_TYPE );
	if REQ_UTIL.INCOMPLET_EN_ATTENTE( COMP_TYPE ) then							--| LOT 97 (LRM 3.8.1 ; b38105a)
	  ERROR( D( LX_SRCPOS, SUBTYPE_INDICATION ), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION" );
	end if;
```

**Bloc à insérer après l'ancre**

```ada
	REQ_UTIL.MARQUER_USAGE_FORMEL( COMP_TYPE );								--| LOT 99 (LRM 12.3.2)
```

### Tableau non contraint : composant d'un type formel (LRM 12.3.2)

**Ancre**

```ada
				-- EVALUATE COMPONENT TYPE
	COMP_TYPE := EVAL_SUBTYPE_INDICATION (SUBTYPE_INDICATION);
	RESOLVE_SUBTYPE_INDICATION( SUBTYPE_INDICATION, COMP_TYPE );
	if REQ_UTIL.INCOMPLET_EN_ATTENTE (COMP_TYPE) then							--| LOT 97 (LRM 3.8.1 ; b38105a)
	  ERROR (D (LX_SRCPOS, SUBTYPE_INDICATION), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
```

**Bloc à insérer après l'ancre**

```ada
	REQ_UTIL.MARQUER_USAGE_FORMEL (COMP_TYPE);								--| LOT 99 (LRM 12.3.2)
```


## `idl-sem_phase-expreso.adb`

### Tests d'appartenance : opérande sans contexte (LRM 4.3.2)

**Ancre**

```ada
	if RANGE_NODE.TY = DN_RANGE or RANGE_NODE.TY = DN_ATTRIBUTE or (RANGE_NODE.TY = DN_FUNCTION_CALL and then D (AS_NAME, RANGE_NODE).TY = DN_ATTRIBUTE) then
	  EVAL_RANGE (RANGE_NODE, RANGE_TYPESET);
	  REQUIRE_SAME_TYPES (EXP_NODE, EXP_TYPESET, RANGE_NODE, RANGE_TYPESET, TYPESET);
	  REQUIRE_UNIQUE_TYPE (RANGE_NODE, TYPESET);
	  EXP_NODE := RESOLVE_EXP (EXP_NODE, TYPESET);
	  D (AS_EXP, EXP, EXP_NODE);
```

**Bloc à remplacer**

```ada
	  RANGE_NODE := RESOLVE_RANGE (RANGE_NODE, GET_THE_TYPE (TYPESET));
	  D (AS_RANGE, EXP, RANGE_NODE);
	  D (SM_EXP_TYPE, EXP, PREDEFINED_BOOLEAN);
	else
	  TYPE_MARK_TYPE := EVAL_TYPE_MARK (RANGE_NODE);
	  if REQ_UTIL.EST_EN_ATTENTE (TYPE_MARK_TYPE) then					--| LOT 95 (LRM 7.4.1 ; b74103h)
	    ERROR (D (LX_SRCPOS, EXP), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	  end if;
	  RANGE_NODE     := RESOLVE_TYPE_MARK (RANGE_NODE);
	  REQUIRE_TYPE (TYPE_MARK_TYPE, EXP_NODE, EXP_TYPESET);
	  EXP_NODE := RESOLVE_EXP (EXP_NODE, EXP_TYPESET);
```

**Bloc à insérer à la place**

```ada
	  REQ_UTIL.CONTROLER_OTHERS (EXP_NODE, TREE_VOID, SANS_CONTEXTE => TRUE);			--| LOT 99 (LRM 4.3.2)
	  RANGE_NODE := RESOLVE_RANGE (RANGE_NODE, GET_THE_TYPE (TYPESET));
	  D (AS_RANGE, EXP, RANGE_NODE);
	  D (SM_EXP_TYPE, EXP, PREDEFINED_BOOLEAN);
	else
	  TYPE_MARK_TYPE := EVAL_TYPE_MARK (RANGE_NODE);
	  if REQ_UTIL.EST_EN_ATTENTE (TYPE_MARK_TYPE) then					--| LOT 95 (LRM 7.4.1 ; b74103h)
	    ERROR (D (LX_SRCPOS, EXP), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	  end if;
	  RANGE_NODE     := RESOLVE_TYPE_MARK (RANGE_NODE);
	  REQUIRE_TYPE (TYPE_MARK_TYPE, EXP_NODE, EXP_TYPESET);
	  EXP_NODE := RESOLVE_EXP (EXP_NODE, EXP_TYPESET);
	  REQ_UTIL.CONTROLER_OTHERS (EXP_NODE, TREE_VOID, SANS_CONTEXTE => TRUE);			--| LOT 99 (LRM 4.3.2)
```

### Expression qualifiée : others selon la marque (LRM 4.3.2)

**Ancre**

```ada
	end if;

	EVAL_EXP_TYPES (EXP_NODE, EXP_TYPESET);
	REQUIRE_TYPE (GET_BASE_TYPE (SUBTYPE_SPEC), EXP_NODE, EXP_TYPESET);
	if not IS_EMPTY (EXP_TYPESET) then
	  EXP_NODE := RESOLVE_EXP_OR_AGGREGATE (EXP_NODE, SUBTYPE_SPEC, NAMED_OTHERS_OK => True);
```

**Bloc à insérer après l'ancre**

```ada
	  REQ_UTIL.CONTROLER_OTHERS (EXP_NODE, SUBTYPE_SPEC);					--| LOT 99 (LRM 4.3.2)
```

### Allocateur sans valeur initiale d'un type formel (LRM 12.3.2)

**Ancre**

```ada
	SUBTYPE_INDICATION : TREE := D (AS_SUBTYPE_INDICATION, EXP);
	EXP_TYPE	         : TREE := D (SM_EXP_TYPE, EXP);
	DESIG_TYPE         : TREE := D (SM_DESIG_TYPE, EXP);
	SUBTYPE_SPEC       : TREE;
        begin
	RESOLVE_SUBTYPE_INDICATION (SUBTYPE_INDICATION, SUBTYPE_SPEC);
```

**Bloc à insérer après l'ancre**

```ada
	REQ_UTIL.MARQUER_USAGE_FORMEL (SUBTYPE_SPEC);						--| LOT 99 (LRM 12.3.2)
```


## `idl-sem_phase-fix_with.adb`

### MAKE_DEF_FOR_ID : RETURN_SUBTYPE

**Ancre**

```ada
  function			MAKE_DEF_FOR_ID ( ID :TREE; REGION_DEF :TREE; IN_SPEC :BOOLEAN ) return TREE
				---------------
  is
       
         H	: H_TYPE := (	REGION_DEF	=> REGION_DEF,
				RETURN_TYPE	=> TREE_VOID,
```

**Bloc à insérer après l'ancre**

```ada
				RETURN_SUBTYPE	=> TREE_VOID,
```

### FIX_WITH_ONE_DECL : RETURN_SUBTYPE

**Ancre**

```ada
							  SUBUNIT_IN	  :TREE := TREE_VOID )
				-----------------
    is
	  H	: H_TYPE := (
			REGION_DEF	=> REGION_DEF_IN,
			RETURN_TYPE	=> TREE_VOID,
```

**Bloc à insérer après l'ancre**

```ada
			RETURN_SUBTYPE	=> TREE_VOID,
```

### Opérateurs universels : RETURN_SUBTYPE

**Ancre**

```ada
    PREDEFINED_STANDARD_DEF := STANDARD_DEF;
      
	      -- MAKE DEFS FOR PREDEFINED FUNCTIONS ON UNVERSAL TYPES
    declare
	  H: H_TYPE := ( REGION_DEF => STANDARD_DEF
			  , RETURN_TYPE => TREE_VOID
```

**Bloc à insérer après l'ancre**

```ada
			  , RETURN_SUBTYPE => TREE_VOID
```


## `idl-sem_phase-gen_subs.adb`

### REPLACE_NODE : marque recopiée

**Ancre**

```ada
    OLD_NODE	: constant TREE	:= NODE;
  begin
    if NODE = TREE_VOID then									--| LOT 95 : TYPE EN ERREUR (b49007a)
      return;
    end if;
    NODE := COPY_NODE( NODE );
```

**Bloc à insérer après l'ancre**

```ada
    REQ_UTIL.RECOPIER_MARQUE( OLD_NODE, NODE );							--| LOT 99 (LRM 12.3.2)
```

### SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY : marque recopiée

**Ancre**

```ada

      SUBSTITUTE( ATTRIBUTE, NODE_HASH, H );

      if ATTRIBUTE /= OLD_ATTRIBUTE then
        ATTRIBUTE := BASE_SI_ATTRIBUT_BASE( NODE, INTEGER( I ), OLD_ATTRIBUTE, ATTRIBUTE );

```

**Bloc à remplacer**

```ada
        if NODE = OLD_NODE then NODE := COPY_NODE( NODE ); end if;
```

**Bloc à insérer à la place**

```ada
        if NODE = OLD_NODE then
	NODE := COPY_NODE( NODE );
	REQ_UTIL.RECOPIER_MARQUE( OLD_NODE, NODE );						--| LOT 99 (LRM 12.3.2)
        end if;
```

### EXIGE_UN_CORPS : paquetage générique sans corps exigé

**Ancre**

```ada
        POP( RESTE, DECL );
        case DECL.TY is
        when DN_SUBPROG_ENTRY_DECL =>
	if D( AS_UNIT_KIND, DECL ).TY not in CLASS_RENAME_INSTANT then
	  return TRUE;
	end if;
```

**Bloc à remplacer**

```ada
        when DN_TASK_DECL | DN_GENERIC_DECL =>
	return TRUE;
```

**Bloc à insérer à la place**

```ada
        when DN_TASK_DECL =>
	return TRUE;
        when DN_GENERIC_DECL =>								--| LOT 99 : PAQUETAGE GENERIQUE
	if D( AS_HEADER, DECL ).TY /= DN_PACKAGE_SPEC						--| SANS CORPS EXIGE (bc3205f)
	  or else DECLS_EXIGENT( D( AS_DECL_S1, D( AS_HEADER, DECL ) ) )
	  or else DECLS_EXIGENT( D( AS_DECL_S2, D( AS_HEADER, DECL ) ) )
	then
	  return TRUE;
	end if;
```


## `idl-sem_phase-instant.adb`

### SOUS_TYPES_ACTUELS

**Ancre**

```ada
  use HOM_UNIT;
  use EXP_TYPE, EXPRESO;
  use REQ_UTIL;
  use SET_UTIL;
  use NOD_WALK;

```

**Bloc à insérer après l'ancre**

```ada
  SOUS_TYPES_ACTUELS	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);					--| LOT 99 : COUPLES (SPEC DU FORMEL
												--| TYPE, SOUS-TYPE ACTUEL) (LRM 12.3.4)

```

### SOUS_TYPE_ACTUEL, MEME_SOUS_TYPE au sous-type actuel (LRM 12.3.4)

**Ancre**

```ada
      if not EST_TYPE (FI) or else not EST_TYPE (A) then
        return TRUE;									--| EN ERREUR AILLEURS
      end if;
      return GET_BASE_TYPE (FI) = GET_BASE_TYPE (A) or else GET_BASE_STRUCT (FI) = GET_BASE_STRUCT (A);
    end MEME_BASE;

```

**Bloc à remplacer**

```ada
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
```

**Bloc à insérer à la place**

```ada
    function SOUS_TYPE_ACTUEL (F : TREE) return TREE is				--| LOT 99 : LE DERNIER ACTUEL ASSOCIE
      SEQ	: SEQ_TYPE	:= SOUS_TYPES_ACTUELS;					--| A UN FORMEL TYPE, OU F
      X, Y	: TREE;
      R	: TREE	:= F;
    begin
      while not IS_EMPTY (SEQ) loop
        POP (SEQ, X);
        POP (SEQ, Y);
        if X = F then
	R := Y;
        end if;
      end loop;
      return R;
    end SOUS_TYPE_ACTUEL;

    function MEME_SOUS_TYPE (F, A : TREE) return BOOLEAN is				--| MEME BASE ; COMPOSITES TOUS DEUX
      FI	: TREE	:= F;								--| CONTRAINTS OU TOUS DEUX NON CONTRAINTS
    begin
      if not MEME_BASE (F, A) then
        return FALSE;
      end if;
      FI := SOUS_TYPE_ACTUEL (F);							--| LOT 99 : UN FORMEL DEJA ASSOCIE VAUT
											--| LE SOUS-TYPE ACTUEL (LRM 12.3.4 ;
											--| bc3405b)
      if FI = A or else not EST_TYPE (FI) or else not EST_TYPE (A) or else IMAGE (FI) /= FI
        or else FI.TY in CLASS_SCALAR or else A.TY in CLASS_SCALAR
      then
        return TRUE;
      end if;
      return (FI.TY in CLASS_CONSTRAINED) = (A.TY in CLASS_CONSTRAINED);
```

### VERIFIER_PRIVE : actuel non contraint d'un formel sans discriminants

**Ancre**

```ada
	  return;
	end if;
        end loop;
        if not IS_EMPTY (LF) or else not IS_EMPTY (LA) then
	SIGNALER ("ACTUAL AND FORMAL HAVE DIFFERENT NUMBERS OF DISCRIMINANTS");
        end if;
```

**Bloc à insérer après l'ancre**

```ada
      else
        REQ_UTIL.CONTROLER_ACTUEL_NON_CONTRAINT (FS, ACT, ACTUAL_EXP);			--| LOT 99 (LRM 12.3.2)
```

### VERIFIER_ACTUEL_TYPE : sous-type actuel retenu

**Ancre**

```ada
      return;
    end if;
    if EST_EN_ATTENTE (ACT) then								--| LRM 7.4.1 (b74103e)
      SIGNALER ("PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
      return;
    end if;
```

**Bloc à insérer après l'ancre**

```ada
    SOUS_TYPES_ACTUELS := APPEND (SOUS_TYPES_ACTUELS, FS);					--| LOT 99
    SOUS_TYPES_ACTUELS := APPEND (SOUS_TYPES_ACTUELS, ACT);
```

### Formel accès : désignés contraints ou non (LRM 12.3.5)

**Ancre**

```ada
	VERIFIER_TABLEAU;
        when DN_ACCESS =>								--| LRM 12.3.5
	if AB.TY /= DN_ACCESS then
	  SIGNALER ("ACCESS TYPE REQUIRED AS GENERIC ACTUAL");
	elsif not MEME_BASE (D (SM_DESIG_TYPE, FB), D (SM_DESIG_TYPE, AB)) then
	  SIGNALER ("DESIGNATED TYPES OF ACTUAL AND FORMAL DIFFER");
```

**Bloc à insérer après l'ancre**

```ada
	elsif ( ACT.TY = DN_ACCESS or else ACT.TY = DN_CONSTRAINED_ACCESS ) and then FS.TY = DN_ACCESS		--| LOT 99 (LRM 12.3.5)
	  and then not MEME_SOUS_TYPE (D (SM_DESIG_TYPE, FS), D (SM_DESIG_TYPE, ACT))
	then
	  SIGNALER ("DESIGNATED SUBTYPES MUST BE BOTH CONSTRAINED OR BOTH UNCONSTRAINED");
```

### Objet générique in : others selon le formel

**Ancre**

```ada
      when DN_IN_ID | DN_IN_OUT_ID =>
        BASE_TYPE := GET_BASE_TYPE (FORMAL_ID);
        SUBSTITUTE (BASE_TYPE, NODE_HASH, H);
        EVAL_EXP_TYPES (ACTUAL_EXP, TYPESET);
        REQUIRE_TYPE (GET_BASE_TYPE (BASE_TYPE), ACTUAL_EXP, TYPESET);
        ACTUAL_EXP := RESOLVE_EXP (ACTUAL_EXP, TYPESET);
```

**Bloc à insérer après l'ancre**

```ada
        REQ_UTIL.CONTROLER_OTHERS (ACTUAL_EXP, D (SM_OBJ_TYPE, FORMAL_ID));				--| LOT 99 (LRM 4.3.2)
```


## `idl-sem_phase-nod_walk.adb`

### Variable : others selon le sous-type

**Ancre**

```ada
      REQUIRE_TYPE (GET_BASE_TYPE (TYPE_SPEC), EXP, TYPESET);
      EXP := RESOLVE_EXP (EXP, TYPESET);
    end if;
	      -- GET SUBTYPE FOR OBJECT
    if TYPE_SPEC /= TREE_VOID then
      TYPE_SPEC := D (SM_TYPE_SPEC, GET_NAME_DEFN (NAME));
```

**Bloc à insérer après l'ancre**

```ada
      REQ_UTIL.CONTROLER_OTHERS (EXP, TYPE_SPEC);							--| LOT 99 (LRM 4.3.2)
```

### SOUS_TYPE_DE_MARQUE

**Ancre**

```ada
      --|	ETIQUETEE DOIT ENGLOBER LE GOTO, DANS LE MEME CORPS : PAS DE SAUT DANS UNE INSTRUCTION
      --|	COMPOSEE, D'UNE ALTERNATIVE A UNE AUTRE, D'UN TRAITEMENT D'EXCEPTION VERS SA SUITE, NI HORS
      --|	D'UN CORPS OU D'UN ACCEPT.  APPELE POUR LE CORPS (DN_BLOCK_BODY) D'UN SOUS-PROGRAMME, D'UN
      --|	PAQUETAGE OU D'UNE TACHE, APRES SON PARCOURS ; LES CORPS INTERNES ONT LEUR PROPRE APPEL.
      --|	AUSSI : EXIT DANS UNE BOUCLE DU MEME CORPS, HORS D'UN ACCEPT (LRM 5.7 ; b57001a/b/d) ; RETURN
      --|	DANS UN SOUS-PROGRAMME OU UN ACCEPT, AVEC EXPRESSION DANS UNE FONCTION SEULEMENT (5.8 ; b58*).
```

**Bloc à insérer après l'ancre**

```ada
  function SOUS_TYPE_DE_MARQUE (NAME : TREE) return TREE is				--| LOT 99 : SOUS-TYPE DESIGNE PAR UNE
    DEFN	: TREE;									--| MARQUE RESOLUE, OU VIDE
  begin
    if NAME = TREE_VOID or else NAME.PT /= P then
      return TREE_VOID;
    end if;
    DEFN := GET_NAME_DEFN (NAME);
    if DEFN /= TREE_VOID and then DEFN.PT = P and then DEFN.TY in CLASS_TYPE_NAME then
      return D (SM_TYPE_SPEC, DEFN);
    end if;
    return TREE_VOID;
  end SOUS_TYPE_DE_MARQUE;

```

### Constante : others selon le sous-type

**Ancre**

```ada

	EVAL_EXP_TYPES (EXP, TYPESET);		  --| EVALUER L'EXPRESSION QUI DOIT �TRE DONN�E
	REQUIRE_TYPE (GET_BASE_TYPE (TYPE_SPEC), EXP, TYPESET);
	REQUIRE_NONLIMITED_TYPE (EXP, TYPESET);
	EXP := RESOLVE_EXP (EXP, TYPESET);
	D (AS_EXP, NODE, EXP);
```

**Bloc à insérer après l'ancre**

```ada
	REQ_UTIL.CONTROLER_OTHERS (EXP, TYPE_SPEC);							--| LOT 99 (LRM 4.3.2)
```

### Variable ou composant d'un type formel (LRM 12.3.2)

**Ancre**

```ada
	if REQ_UTIL.EST_EN_ATTENTE (TYPE_SPEC) and then not EST_COMPOSANT (H) then		--| LOT 95 (LRM 7.4.1 ; b74103d)
	  ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
	if REQ_UTIL.INCOMPLET_EN_ATTENTE (TYPE_SPEC) then						--| LOT 97 (LRM 3.8.1 ; b38105a)
	  ERROR (D (LX_SRCPOS, NODE), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
```

**Bloc à remplacer**

```ada

	if EXP /= TREE_VOID then		      --| UNE EXPRESSION EST DONN�E
	  EVAL_EXP_TYPES (EXP, TYPESET);
	  REQUIRE_TYPE (GET_BASE_TYPE (TYPE_SPEC), EXP, TYPESET);
	  REQUIRE_NONLIMITED_TYPE (EXP, TYPESET);
	  EXP := RESOLVE_EXP (EXP, TYPESET);
	  D (AS_EXP, NODE, EXP);
```

**Bloc à insérer à la place**

```ada
	REQ_UTIL.MARQUER_USAGE_FORMEL (TYPE_SPEC);							--| LOT 99 (LRM 12.3.2)

	if EXP /= TREE_VOID then		      --| UNE EXPRESSION EST DONN�E
	  EVAL_EXP_TYPES (EXP, TYPESET);
	  REQUIRE_TYPE (GET_BASE_TYPE (TYPE_SPEC), EXP, TYPESET);
	  REQUIRE_NONLIMITED_TYPE (EXP, TYPESET);
	  EXP := RESOLVE_EXP (EXP, TYPESET);
	  D (AS_EXP, NODE, EXP);
	  REQ_UTIL.CONTROLER_OTHERS (EXP, TYPE_SPEC);						--| LOT 99 (LRM 4.3.2)
```

### Type privé complété par dérivation (AI-00037)

**Ancre**

```ada
	    if PRIOR_SPEC /= TREE_VOID then
	      if PRIOR_SPEC.TY = DN_INCOMPLETE then
	        D (XD_FULL_TYPE_SPEC, PRIOR_SPEC, TYPE_SPEC);
	      else
	        D (SM_TYPE_SPEC, PRIOR_SPEC, TYPE_SPEC);
	        VERIFIER_COMPLETION (NODE, PRIOR_SPEC, IS_LIMITED_TYPE (TYPE_SPEC), H);		--| LOT 96 (LRM 7.4.4)
```

**Bloc à insérer après l'ancre**

```ada
	        if TYPE_DEF.TY = DN_DERIVED_DEF and then TYPE_SPEC.PT = P and then A_ATTRIBUT (SM_DERIVED, TYPE_SPEC) then
		REQ_UTIL.MARQUER_USAGE_FORMEL (D (SM_DERIVED, TYPE_SPEC));			--| LOT 99 (AI-00037)
	        end if;
```

### Corps de fonction : RETURN_SUBTYPE

**Ancre**

```ada
	if FIRST_NAME.TY = DN_GENERIC_ID then
	  MAKE_DEF_VISIBLE (SOURCE_DEF, D (SM_SPEC, FIRST_NAME));
	end if;
	if D (XD_HEADER, SOURCE_DEF).PT /= P then						--| LOT 95 : DEFINITION EN ERREUR (NOM DEJA
	  if HEADER.TY = DN_FUNCTION_SPEC then						--| DECLARE, b33102a) : L'EN-TETE DU CORPS
	    H.RETURN_TYPE := GET_BASE_TYPE (D (AS_NAME, HEADER));
```

**Bloc à remplacer**

```ada
	  end if;
	elsif D (XD_HEADER, SOURCE_DEF).TY = DN_FUNCTION_SPEC then
	  H.RETURN_TYPE := GET_BASE_TYPE (D (AS_NAME, D (XD_HEADER, SOURCE_DEF)));
```

**Bloc à insérer à la place**

```ada
	    H.RETURN_SUBTYPE := SOUS_TYPE_DE_MARQUE (D (AS_NAME, HEADER));			--| LOT 99 (LRM 4.3.2)
	  end if;
	elsif D (XD_HEADER, SOURCE_DEF).TY = DN_FUNCTION_SPEC then
	  H.RETURN_TYPE := GET_BASE_TYPE (D (AS_NAME, D (XD_HEADER, SOURCE_DEF)));
	  H.RETURN_SUBTYPE := SOUS_TYPE_DE_MARQUE (D (AS_NAME, D (XD_HEADER, SOURCE_DEF)));	--| LOT 99 (LRM 4.3.2)
```

### ENTER_REGION : RETURN_SUBTYPE

**Ancre**

```ada
    H.REGION_DEF := DEF;
    H.LEX_LEVEL  := H.LEX_LEVEL + 1;
    DI (XD_LEX_LEVEL, DEF, H.LEX_LEVEL);
    H.IS_IN_SPEC	     := True;
    H.IS_IN_BODY	     := False;
    H.RETURN_TYPE	     := TREE_VOID;
```

**Bloc à insérer après l'ancre**

```ada
    H.RETURN_SUBTYPE	     := TREE_VOID;							--| LOT 99
```


## `idl-sem_phase-red_subp.adb`

### VERIFIER_MODE : others selon le formel

**Ancre**

```ada
        return TREE_VOID;
      end DESIGNE;

    begin											--| CONVERSION D'UNE VARIABLE (LRM 6.4.1)
      if FORMEL.PT = P and then FORMEL.TY in CLASS_PARAM_NAME then					--| LOT 98 : LECTURE D'UN PARAMETRE OUT
        REQ_UTIL.VERIFIER_LECTURES( ACTUEL, ECRITURE => FORMEL.TY = DN_OUT_ID );			--| (LRM 6.2)
```

**Bloc à insérer après l'ancre**

```ada
        REQ_UTIL.CONTROLER_OTHERS( ACTUEL, D( SM_OBJ_TYPE, FORMEL ) );				--| LOT 99 (LRM 4.3.2)
```


## `idl-sem_phase-req_util.adb`

### FORMELS_MARQUES, ACTUELS_EN_ATTENTE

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
  FORMELS_MARQUES	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| LOT 99 : SPECS DE FORMELS MARQUES (LRM 12.3.2)
  ACTUELS_EN_ATTENTE	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| TRIPLETS (SPEC DU FORMEL, ACTUEL, SON TYPE)

```

### Usage des formels (12.3.2), others (4.3.2)

**Ancre**

```ada
        null;
    end case;
  end VERIFIER_LECTURES;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	LOT 97 : TYPE INCOMPLET AVANT SA DECLARATION COMPLETE (LRM 3.8.1) : SON NOM NE SERT QU'A UNE
      --|	DEFINITION DE TYPE ACCES, SANS CONTRAINTE (b38105a).
```

**Bloc à insérer après l'ancre**

```ada
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	LOT 99 : USAGE D'UN TYPE PRIVE FORMEL SANS DISCRIMINANTS (LRM 12.3.2, AI-00037).  UN ACTUEL NON
      --|	CONTRAINT (TABLEAU NON CONTRAINT, DISCRIMINANTS SANS VALEUR PAR DEFAUT) EST ILLEGAL SI LE FORMEL,
      --|	OU UN TYPE QUI EN DERIVE (SOUS-TYPES ET DERIVATIONS SUIVIS), SERT DANS L'UNITE GENERIQUE A UNE
      --|	DECLARATION DE VARIABLE, A UN COMPOSANT D'ARTICLE OU DE TABLEAU, A UN ALLOCATEUR SANS VALEUR
      --|	INITIALE, OU DE PARENT A LA DECLARATION COMPLETE D'UN TYPE PRIVE.  LE CORPS PEUT VENIR APRES
      --|	L'INSTANCIATION : UNE INSTANCIATION A ACTUEL NON CONTRAINT D'UN FORMEL NON ENCORE MARQUE ATTEND, ET
      --|	L'ERREUR EST SIGNALEE A SA POSITION QUAND LE FORMEL EST MARQUE.  UN FORMEL ENGLOBANT PASSE EN ACTUEL
      --|	A UN FORMEL MARQUE EST MARQUE A SON TOUR ; LA COPIE D'INSTANCE D'UN FORMEL MARQUE L'EST AUSSI
      --|	(GENERIQUE DECLARE DANS UNE INSTANCE).  TABLES DE LA COMPILATION EN COURS SEULEMENT (UN CORPS
      --|	COMPILE A PART N'EST PAS VU).

  function EST_MARQUE (FS : TREE) return BOOLEAN is
    SEQ	: SEQ_TYPE	:= FORMELS_MARQUES;
    X	: TREE;
  begin
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X = FS then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end EST_MARQUE;

  procedure SIGNALER_ACTUEL (SITE : TREE) is
  begin
    ERROR (SITE, "UNCONSTRAINED ACTUAL FOR A FORMAL TYPE USED FOR A VARIABLE, COMPONENT OR ALLOCATOR");
  end SIGNALER_ACTUEL;

  function NON_CONTRAINT (ACT : TREE) return BOOLEAN is					--| TABLEAU NON CONTRAINT, OU
    DSC	: TREE;									--| DISCRIMINANTS SANS DEFAUT
  begin
    if ACT = TREE_VOID or else ACT.PT /= P then
      return FALSE;
    elsif ACT.TY = DN_ARRAY then
      return TRUE;
    elsif ( ACT.TY = DN_RECORD or else ACT.TY in CLASS_PRIVATE_SPEC )
      and then A_ATTRIBUT (SM_DISCRIMINANT_S, ACT) and then D (SM_DISCRIMINANT_S, ACT) /= TREE_VOID
      and then not IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, ACT)))
    then
      DSC := HEAD (LIST (D (SM_DISCRIMINANT_S, ACT)));
      return DSC.TY = DN_DSCRMT_DECL and then D (AS_EXP, DSC) = TREE_VOID;
    end if;
    return FALSE;
  end NON_CONTRAINT;

  procedure APPLIQUER (ACTUEL, ACT : TREE) is						--| FORMEL MARQUE : L'ACTUEL NON
  begin										--| CONTRAINT EST ILLEGAL, ET LE TYPE
    if NON_CONTRAINT (ACT) then							--| ACTUEL, S'IL VIENT D'UN FORMEL
      SIGNALER_ACTUEL (ACTUEL);							--| ENGLOBANT, EST MARQUE A SON TOUR
    end if;
    MARQUER_USAGE_FORMEL (ACT);
  end APPLIQUER;

  procedure MARQUER_USAGE_FORMEL (T : TREE) is
    X	: TREE	:= T;
    SEQ	: SEQ_TYPE;
    RESTE	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
    PRIS	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
    FS, ACTUEL, ACT	: TREE;
  begin
    for TOUR in 1 .. 50 loop								--| CHAINE DE DERIVATIONS
      if X = TREE_VOID or else X.PT /= P or else X.TY not in CLASS_TYPE_SPEC then
        return;
      end if;
      X := GET_BASE_TYPE (X);
      if X = TREE_VOID or else X.PT /= P then
        return;
      end if;
      if A_ATTRIBUT (SM_DERIVED, X) and then D (SM_DERIVED, X) /= TREE_VOID then
        X := D (SM_DERIVED, X);
      elsif X.TY = DN_PRIVATE or else X.TY = DN_L_PRIVATE then
        exit;
      else
        return;
      end if;
    end loop;
    if X.PT /= P or else ( X.TY /= DN_PRIVATE and then X.TY /= DN_L_PRIVATE )
      or else D (SM_TYPE_SPEC, X) /= TREE_VOID
      or else ( D (SM_DISCRIMINANT_S, X) /= TREE_VOID and then not IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, X))) )
      or else EST_MARQUE (X)
    then
      return;
    end if;
    FORMELS_MARQUES := APPEND (FORMELS_MARQUES, X);
    SEQ := ACTUELS_EN_ATTENTE;								--| INSTANCIATIONS ANTERIEURES
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, FS);
      POP (SEQ, ACTUEL);
      POP (SEQ, ACT);
      if FS = X then
        PRIS := APPEND (PRIS, ACTUEL);
        PRIS := APPEND (PRIS, ACT);
      else
        RESTE := APPEND (RESTE, FS);
        RESTE := APPEND (RESTE, ACTUEL);
        RESTE := APPEND (RESTE, ACT);
      end if;
    end loop;
    ACTUELS_EN_ATTENTE := RESTE;
    while not IS_EMPTY (PRIS) loop
      POP (PRIS, ACTUEL);
      POP (PRIS, ACT);
      APPLIQUER (ACTUEL, ACT);
    end loop;
  end MARQUER_USAGE_FORMEL;

  procedure RECOPIER_MARQUE (ORIGINAL, COPIE : TREE) is					--| COPIE D'INSTANCE D'UN FORMEL
  begin										--| MARQUE (GENERIQUE DECLARE DANS
    if ORIGINAL.PT = P and then ( ORIGINAL.TY = DN_PRIVATE or else ORIGINAL.TY = DN_L_PRIVATE )	--| UNE INSTANCE)
      and then EST_MARQUE (ORIGINAL) and then not EST_MARQUE (COPIE)
    then
      FORMELS_MARQUES := APPEND (FORMELS_MARQUES, COPIE);
    end if;
  end RECOPIER_MARQUE;

  procedure CONTROLER_ACTUEL_NON_CONTRAINT (FS, ACT, SITE : TREE) is
  begin
    if ACT = TREE_VOID or else ACT.PT /= P or else SITE = TREE_VOID or else SITE.PT /= P then
      return;
    elsif EST_MARQUE (FS) then
      APPLIQUER (SITE, ACT);
    else
      ACTUELS_EN_ATTENTE := APPEND (ACTUELS_EN_ATTENTE, FS);
      ACTUELS_EN_ATTENTE := APPEND (ACTUELS_EN_ATTENTE, SITE);
      ACTUELS_EN_ATTENTE := APPEND (ACTUELS_EN_ATTENTE, ACT);
    end if;
  end CONTROLER_ACTUEL_NON_CONTRAINT;

      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	LOT 99 : CHOIX OTHERS D'UN AGREGAT TABLEAU (LRM 4.3.2).  IL N'EST PERMIS QUE SI LE CONTEXTE DONNE
      --|	LES BORNES : ACTUEL D'UN FORMEL, RESULTAT D'UNE FONCTION, EXPRESSION APRES := (OBJET, AFFECTATION,
      --|	DEFAUT), OPERANDE D'UNE EXPRESSION QUALIFIEE, DONT LE SOUS-TYPE EST UN TABLEAU CONTRAINT ; OU
      --|	COMPOSANT D'UN AGREGAT ENGLOBANT, LUI-MEME DANS UN TEL CONTEXTE S'IL EST MULTIDIMENSIONNEL.
      --|	CONTEXTE : LE SOUS-TYPE CIBLE (VIDE : INCONNU, ADMIS) ; SANS_CONTEXTE : AGREGAT ENTRE PARENTHESES,
      --|	OPERANDE D'UN TEST D'APPARTENANCE.
  function A_CHOIX_OTHERS (AGG : TREE) return BOOLEAN is
    SEQ, CHOIX	: SEQ_TYPE;
    X, C	: TREE;
  begin
    if AGG.PT /= P or else AGG.TY /= DN_AGGREGATE or else D (AS_GENERAL_ASSOC_S, AGG).PT /= P then
      return FALSE;
    end if;
    SEQ := LIST (D (AS_GENERAL_ASSOC_S, AGG));
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X.PT = P and then X.TY = DN_NAMED and then D (AS_CHOICE_S, X).PT = P then
        CHOIX := LIST (D (AS_CHOICE_S, X));
        while not IS_EMPTY (CHOIX) loop
	POP (CHOIX, C);
	if C.PT = P and then C.TY = DN_CHOICE_OTHERS then
	  return TRUE;
	end if;
        end loop;
      end if;
    end loop;
    return FALSE;
  end A_CHOIX_OTHERS;

  procedure COMPOSANTS_PARENTHESES (AGG : TREE) is					--| COMPOSANT D'UN AGREGAT : AGREGAT
    SEQ	: SEQ_TYPE;									--| ENTRE PARENTHESES SANS CONTEXTE
    X	: TREE;
  begin
    if AGG.PT /= P or else AGG.TY /= DN_AGGREGATE or else D (AS_GENERAL_ASSOC_S, AGG).PT /= P then
      return;
    end if;
    SEQ := LIST (D (AS_GENERAL_ASSOC_S, AGG));
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X.PT = P and then ( X.TY = DN_NAMED or else X.TY = DN_ASSOC ) then
        X := D (AS_EXP, X);
      end if;
      if X.PT = P and then X.TY = DN_PARENTHESIZED then
        CONTROLER_OTHERS (X, TREE_VOID, SANS_CONTEXTE => TRUE);
      elsif X.PT = P and then X.TY = DN_AGGREGATE then
        COMPOSANTS_PARENTHESES (X);
      end if;
    end loop;
  end COMPOSANTS_PARENTHESES;

  function NB_CHOIX (AGG : TREE) return NATURAL is					--| CHOIX ET ASSOCIATIONS POSITIONNELLES
    SEQ	: SEQ_TYPE;
    X	: TREE;
    N	: NATURAL	:= 0;
  begin
    if AGG.PT /= P or else AGG.TY /= DN_AGGREGATE or else D (AS_GENERAL_ASSOC_S, AGG).PT /= P then
      return 0;
    end if;
    SEQ := LIST (D (AS_GENERAL_ASSOC_S, AGG));
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X.PT = P and then X.TY = DN_NAMED and then D (AS_CHOICE_S, X).PT = P then
        declare
	CHOIX	: SEQ_TYPE	:= LIST (D (AS_CHOICE_S, X));
	C	: TREE;
        begin
	while not IS_EMPTY (CHOIX) loop
	  POP (CHOIX, C);
	  N := N + 1;
	end loop;
        end;
      else
        N := N + 1;
      end if;
    end loop;
    return N;
  end NB_CHOIX;

      --|	OTHERS AVEC D'AUTRES CHOIX : LA CONTRAINTE D'INDICE DE LA DIMENSION EST STATIQUE (LRM 4.3.2)
  procedure INDICES_STATIQUES (AGG : TREE; INDICES : SEQ_TYPE) is
    RESTE	: SEQ_TYPE	:= INDICES;
    INDICE	: TREE;
    SEQ	: SEQ_TYPE;
    X	: TREE;
  begin
    if AGG.PT /= P or else AGG.TY /= DN_AGGREGATE or else IS_EMPTY (RESTE) then
      return;
    end if;
    POP (RESTE, INDICE);
    if A_CHOIX_OTHERS (AGG) and then NB_CHOIX (AGG) > 1
      and then INDICE.PT = P and then INDICE.TY in CLASS_SCALAR and then not CHK_STAT.IS_STATIC_SUBTYPE (INDICE)
    then
      ERROR (AGG, "INDEX CONSTRAINT MUST BE STATIC FOR OTHERS WITH OTHER CHOICES");
      return;
    end if;
    if IS_EMPTY (RESTE) or else D (AS_GENERAL_ASSOC_S, AGG).PT /= P then
      return;
    end if;
    SEQ := LIST (D (AS_GENERAL_ASSOC_S, AGG));
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X.PT = P and then ( X.TY = DN_NAMED or else X.TY = DN_ASSOC ) then
        X := D (AS_EXP, X);
      end if;
      INDICES_STATIQUES (X, RESTE);
    end loop;
  end INDICES_STATIQUES;

  procedure CONTROLER_OTHERS (EXP, CONTEXTE : TREE; SANS_CONTEXTE : BOOLEAN := FALSE) is
    T, B	: TREE;
    SEQ	: SEQ_TYPE;
    X	: TREE;
    DIMENSIONS	: NATURAL	:= 0;
  begin
    if EXP = TREE_VOID or else EXP.PT /= P then
      return;
    end if;
    if EXP.TY = DN_PARENTHESIZED then
      CONTROLER_OTHERS (D (AS_EXP, EXP), TREE_VOID, SANS_CONTEXTE => TRUE);
      return;
    elsif EXP.TY /= DN_AGGREGATE then
      return;
    end if;
    COMPOSANTS_PARENTHESES (EXP);
    T := D (SM_EXP_TYPE, EXP);
    if T = TREE_VOID or else T.PT /= P or else T.TY not in CLASS_TYPE_SPEC then
      return;
    end if;
    B := GET_BASE_STRUCT (T);
    if B.PT /= P or else B.TY /= DN_ARRAY then
      return;									--| ARTICLE : OTHERS TOUJOURS PERMIS
    end if;
    if not SANS_CONTEXTE and then CONTEXTE /= TREE_VOID and then CONTEXTE.PT = P and then CONTEXTE.TY = DN_CONSTRAINED_ARRAY
      and then D (SM_INDEX_SUBTYPE_S, CONTEXTE).PT = P
    then
      INDICES_STATIQUES (EXP, LIST (D (SM_INDEX_SUBTYPE_S, CONTEXTE)));
    end if;
    if not SANS_CONTEXTE and then ( CONTEXTE = TREE_VOID or else CONTEXTE.PT /= P or else CONTEXTE.TY /= DN_ARRAY ) then
      return;									--| CONTEXTE CONTRAINT OU INCONNU
    end if;
    if A_CHOIX_OTHERS (EXP) then
      ERROR (EXP, "OTHERS CHOICE REQUIRES A CONSTRAINED ARRAY CONTEXT");
      return;
    end if;
    SEQ := LIST (D (SM_INDEX_S, B));							--| SOUS-AGREGATS D'UN AGREGAT
    while not IS_EMPTY (SEQ) loop							--| MULTIDIMENSIONNEL HORS CONTEXTE
      POP (SEQ, X);
      DIMENSIONS := DIMENSIONS + 1;
    end loop;
    if DIMENSIONS > 1 then
      SEQ := LIST (D (AS_GENERAL_ASSOC_S, EXP));
      while not IS_EMPTY (SEQ) loop
        POP (SEQ, X);
        if X.PT = P and then ( X.TY = DN_NAMED or else X.TY = DN_ASSOC ) then
	X := D (AS_EXP, X);
        end if;
        if A_CHOIX_OTHERS (X) then
	ERROR (X, "OTHERS CHOICE REQUIRES A CONSTRAINED ARRAY CONTEXT");
	return;
        end if;
      end loop;
    end if;
  end CONTROLER_OTHERS;

```


## `idl-sem_phase-sem_glob.adb`

### INITIAL_H : RETURN_SUBTYPE

**Ancre**

```ada
    INITIAL_H := (  REGION_DEF	=> TREE_VOID,
		LEX_LEVEL		=> 1,
		IS_IN_SPEC	=> TRUE,
		IS_IN_BODY	=> FALSE,
		SUBP_SYMREP	=> TREE_VOID,
		RETURN_TYPE	=> TREE_VOID,
```

**Bloc à insérer après l'ancre**

```ada
		RETURN_SUBTYPE	=> TREE_VOID,							--| LOT 99
```


## `idl-sem_phase-stm_walk.adb`

### Return : agrégat résolu au sous-type du résultat (LRM 4.3.2)

**Ancre**

```ada

				        -- $$$$ CHECK THAT IT IS WITHIN A FUNCTION

				        -- RESOLVE THE EXPRESSION
	  EVAL_EXP_TYPES (EXP, TYPESET);
	  REQUIRE_TYPE (H.RETURN_TYPE, EXP, TYPESET);
```

**Bloc à remplacer**

```ada
	  EXP := RESOLVE_EXP (EXP, TYPESET);
	  D (AS_EXP, STM, EXP);
```

**Bloc à insérer à la place**

```ada
	  if EXP.TY = DN_AGGREGATE and then H.RETURN_SUBTYPE /= TREE_VOID and then not IS_EMPTY (TYPESET) then	--| LOT 99 : LE SOUS-TYPE
	    EXP := AGGRESO.RESOLVE_EXP_OR_AGGREGATE (EXP, H.RETURN_SUBTYPE, NAMED_OTHERS_OK => True);		--| DU RESULTAT DONNE LES
	  else											--| BORNES (LRM 4.3.2)
	    EXP := RESOLVE_EXP (EXP, TYPESET);
	  end if;
	  D (AS_EXP, STM, EXP);
	  REQ_UTIL.CONTROLER_OTHERS (EXP, H.RETURN_SUBTYPE);						--| LOT 99 (LRM 4.3.2)
```

### Affectation : others selon la cible

**Ancre**

```ada
	EXP := RESOLVE_EXP (EXP, TYPESET);
	D (AS_EXP, STM, EXP);

				-- RESOLVE NAME
	NAME := RESOLVE_EXP (NAME, TYPESET);
	D (AS_NAME, STM, NAME);
```

**Bloc à insérer après l'ancre**

```ada
	if NAME.PT = P and then NAME.TY = DN_USED_OBJECT_ID and then D (SM_DEFN, NAME).PT = P		--| LOT 99 (LRM 4.3.2)
	  and then D (SM_DEFN, NAME).TY in CLASS_OBJECT_NAME and then A_ATTRIBUT (SM_OBJ_TYPE, D (SM_DEFN, NAME))
	then
	  REQ_UTIL.CONTROLER_OTHERS (EXP, D (SM_OBJ_TYPE, D (SM_DEFN, NAME)));
	else
	  REQ_UTIL.CONTROLER_OTHERS (EXP, TREE_VOID);
	end if;
```

### Boucle : RETURN_SUBTYPE hérité

**Ancre**

```ada
        begin

				-- $$$$ CHECK THAT LABEL IS NOT DUPLICATE IN UNIT

	ENTER_BODY (SOURCE_DEF, H, S);
	H.RETURN_TYPE := WALK_STM.H.RETURN_TYPE;
```

**Bloc à insérer après l'ancre**

```ada
	H.RETURN_SUBTYPE := WALK_STM.H.RETURN_SUBTYPE;						--| LOT 99
```

### Bloc : RETURN_SUBTYPE hérité

**Ancre**

```ada
	S	 : S_TYPE;
        begin
				-- $$$$ CHECK THAT LABEL IS NOT DUPLICATE IN UNIT

	ENTER_BODY (SOURCE_DEF, H, S);
	H.RETURN_TYPE := WALK_STM.H.RETURN_TYPE;
```

**Bloc à insérer après l'ancre**

```ada
	H.RETURN_SUBTYPE := WALK_STM.H.RETURN_SUBTYPE;						--| LOT 99
```


## `idl-sem_phase.adb`

### H_TYPE : RETURN_SUBTYPE

**Ancre**

```ada
		  REGION_DEF	: TREE;
		  LEX_LEVEL	: NATURAL;
		  IS_IN_SPEC	: BOOLEAN;
		  IS_IN_BODY	: BOOLEAN;
		  SUBP_SYMREP	: TREE;
		  RETURN_TYPE	: TREE;
```

**Bloc à insérer après l'ancre**

```ada
		  RETURN_SUBTYPE	: TREE;							--| LOT 99 : SOUS-TYPE DU RESULTAT (LRM 4.3.2)
```

### Spécifications de REQ_UTIL

**Ancre**

```ada
    function  EST_EN_ATTENTE			( ITEM :TREE )			return BOOLEAN;		--| LOT 95 (LRM 7.4.1)
    function  EST_VARIABLE			( NOM :TREE; CONVERSION_PERMISE :BOOLEAN := FALSE;
					  SORTIE_PERMISE :BOOLEAN := TRUE;
					  CONSTANTE_PERMISE :BOOLEAN := FALSE )	return BOOLEAN;
    function  DEPEND_DE_DISCRIMINANT		( NOM :TREE )			return BOOLEAN;		--| LOT 97 (LRM 8.5, 12.3.1)
    function  INCOMPLET_EN_ATTENTE		( ITEM :TREE )			return BOOLEAN;		--| LOT 97 (LRM 3.8.1)
```

**Bloc à remplacer**

```ada
    procedure VERIFIER_LECTURES			( E :TREE; ECRITURE :BOOLEAN := FALSE; SITE :TREE := TREE_VOID );	--| LOT 98 (LRM 6.2)		--| LOT 96 (LRM 5.2, 6.4.1, 12.3.1)
```

**Bloc à insérer à la place**

```ada
    procedure VERIFIER_LECTURES			( E :TREE; ECRITURE :BOOLEAN := FALSE; SITE :TREE := TREE_VOID );	--| LOT 98 (LRM 6.2)
    procedure MARQUER_USAGE_FORMEL		( T :TREE );						--| LOT 99 (LRM 12.3.2)
    procedure CONTROLER_ACTUEL_NON_CONTRAINT	( FS, ACT, SITE :TREE );				--| LOT 99 (LRM 12.3.2)
    procedure RECOPIER_MARQUE			( ORIGINAL, COPIE :TREE );				--| LOT 99 (LRM 12.3.2)
    procedure CONTROLER_OTHERS			( EXP, CONTEXTE :TREE; SANS_CONTEXTE :BOOLEAN := FALSE );	--| LOT 99 (LRM 4.3.2)
```


## `tests_TLALOC/aggoth1.ada`

### Sous-type AD statique (LRM 4.3.2)

**Ancre**

```ada
     IF V /= (0, 6, 6, 0, 0) THEN FAILED ("V : INTERVALLE"); END IF;
     IF MM /= ((8, 5, 8), (0, 0, 1)) THEN FAILED ("MM : DEUX DIMENSIONS"); END IF;
     IF S /= "..X.." THEN FAILED ("S : CHAINE"); END IF;
     IF C /= (0, 1, 0, 3) THEN FAILED ("C : INDICE ENUMERE"); END IF;
     IF SOMME (A15'(3 => 3, OTHERS => 1)) /= 11311 THEN FAILED ("OPERANDE"); END IF;
     DECLARE
```

**Bloc à remplacer**

```ada
          SUBTYPE AD IS ARR (IDENT_INT (4) .. IDENT_INT (7));
          D : AD := AD'(5 => 5, 7 => 7, OTHERS => 0);
     BEGIN
          IF D /= (0, 5, 0, 7) THEN FAILED ("D : BORNES DYNAMIQUES"); END IF;
     END;
     BEGIN
          DECLARE
               SUBTYPE AD IS ARR (IDENT_INT (1) .. IDENT_INT (3));
```

**Bloc à insérer à la place**

```ada
          SUBTYPE AD IS ARR (4 .. 7);   -- LOT 99 : OTHERS AVEC D'AUTRES CHOIX,
          D : AD := AD'(5 => 5, 7 => 7, OTHERS => 0);   -- CONTRAINTE STATIQUE (LRM 4.3.2)
     BEGIN
          IF D /= (0, 5, 0, 7) THEN FAILED ("D : BORNES 4 .. 7"); END IF;
     END;
     BEGIN
          DECLARE
               SUBTYPE AD IS ARR (1 .. 3);
```


## `tests_TLALOC/legal99.ada` (nouveau)

### Nouveau témoin

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
-- LEGAL99 : lot 99.
--   Programme legal que les controles ajoutes au lot 99 doivent accepter :
--   types prives formels sans discriminants (LRM 12.3.2, AI-00037) servant
--   a une variable, a un composant, a un allocateur, au parent d'un type
--   prive, instancies avec des actuels contraints ou a discriminants par
--   defaut, y compris par un generique declare dans une instance ; actuel
--   non contraint pour un formel qui ne sert qu'a des constantes ; composant
--   d'un formel tableau et designe d'un formel acces (12.3.4, 12.3.5) ;
--   others d'un agregat tableau dans un contexte contraint (4.3.2) : objet,
--   affectation, qualification, parametre, resultat, avec des choix nommes
--   pour le resultat et le parametre seulement ; choix nul seul ; renommage d'un
--   formel tableau non contraint (expanseur).
WITH REPORT; USE REPORT;
PROCEDURE LEGAL99 IS

     SUBTYPE PETIT IS INTEGER RANGE 0 .. 10;
     TYPE DREC (D : PETIT := 2) IS
          RECORD
               C : STRING (1 .. D);
          END RECORD;
     TYPE REC (D : INTEGER) IS
          RECORD
               NULL;
          END RECORD;
     SUBTYPE CREC IS REC (3);
     TYPE TAB IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     SUBTYPE TAB3 IS TAB (1 .. 3);
     TYPE COULEUR IS (ROUGE, VERT, BLEU);
     TYPE PARCOUL IS ARRAY (COULEUR) OF INTEGER;
     TYPE ATAB IS ACCESS TAB;
     TYPE ATAB3 IS ACCESS TAB3;
     TYPE ACREC IS ARRAY (1 .. 2) OF CREC;
     C3  : CREC;
     T3  : TAB3 := (10, OTHERS => 0);
     PC  : PARCOUL := (OTHERS => 4);
     N   : INTEGER := 0;
     VIDE : CONSTANT TAB := (1 .. 0 => 0);

     GENERIC
          TYPE T IS PRIVATE;
          V0 : T;
     PACKAGE UTILISE IS
          TYPE ACC_T IS ACCESS T;
          TYPE ENR IS
               RECORD
                    C : T;
               END RECORD;
          TYPE ARR IS ARRAY (1 .. 2) OF T;
          X : T := V0;
          Q : ACC_T := NEW T;
          E : ENR;
          A : ARR := (V0, V0);
          PACKAGE PRIV IS
               TYPE PT IS PRIVATE;
          PRIVATE
               TYPE PT IS NEW T;
          END PRIV;
     END UTILISE;

     GENERIC
          TYPE T IS PRIVATE;
          V0 : T;
     FUNCTION CONSTANTE RETURN T;

     FUNCTION CONSTANTE RETURN T IS
          K : CONSTANT T := V0;
     BEGIN
          RETURN K;
     END CONSTANTE;

     GENERIC
          TYPE TO IS PRIVATE;
     PACKAGE EXTERNE IS
          GENERIC
               TYPE TI IS PRIVATE;
          PACKAGE INTERNE IS
               Y : TI;
          END INTERNE;
     END EXTERNE;

     GENERIC
          TYPE E IS PRIVATE;
          TYPE FT IS ARRAY (1 .. 2) OF E;
          TYPE FA IS ACCESS TAB3;
     PACKAGE CORRESPOND IS
          L : CONSTANT INTEGER := FT'LENGTH;
     END CORRESPOND;

     PACKAGE U1 IS NEW UTILISE (INTEGER, 5);
     PACKAGE U2 IS NEW UTILISE (CREC, C3);
     PACKAGE U3 IS NEW UTILISE (DREC, (2, "AB"));
     PACKAGE U4 IS NEW UTILISE (TAB3, (7, 8, 9));
     FUNCTION F1 IS NEW CONSTANTE (TAB, (1, 2, 3, 4));
     FUNCTION F2 IS NEW CONSTANTE (STRING, "ABC");
     PACKAGE EX IS NEW EXTERNE (INTEGER);
     PACKAGE IN1 IS NEW EX.INTERNE (DREC);
     PACKAGE P1 IS NEW CORRESPOND (CREC, ACREC, ATAB3);

     FUNCTION SOMME (X : TAB3) RETURN INTEGER IS
     BEGIN
          RETURN X (1) + X (2) + X (3);
     END SOMME;

     FUNCTION INIT RETURN PARCOUL IS
     BEGIN
          RETURN (VERT => 2, OTHERS => 1);
     END INIT;

     PROCEDURE MARQUE (T : IN OUT TAB) IS
          R : TAB RENAMES T;
     BEGIN
          R (R'LAST) := R'FIRST + R'LENGTH;
     END MARQUE;

BEGIN
     TEST ("LEGAL99", "CONTROLES DU LOT 99 SUR UN PROGRAMME LEGAL");

     IF U1.X /= 5 OR U4.A (2) /= (7, 8, 9)
        OR F1 /= (1, 2, 3, 4) OR P1.L /= 2 OR F2 /= "ABC" OR IN1.Y.D /= 2
     THEN
          FAILED ("GENERIQUES");
     END IF;

     T3 := (1, 20, OTHERS => 1);
     N := SOMME ((3 => 5, OTHERS => 2)) + SOMME (TAB3'(OTHERS => 1));
     PC := INIT;
     IF T3 /= (1, 20, 1) OR N /= 12 OR PC /= (1, 2, 1) THEN
          FAILED ("OTHERS");
     END IF;

     T3 := (4, 5, 6);
     MARQUE (T3);
     IF T3 /= (4, 5, 4) OR VIDE'LENGTH /= 0 THEN
          FAILED ("RENOMMAGE : " & INTEGER'IMAGE (T3 (3)));
     END IF;

     RESULT;
END LEGAL99;
```

