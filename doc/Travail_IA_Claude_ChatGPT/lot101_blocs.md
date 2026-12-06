# Lot 101 : sous-types non contraints (LRM 3.6.1, 3.7.2), formels génériques (12.1), masquage dans une spécification (8.3), partie formelle et familles d'entrées (6.1, 9.5), types privés (7.4) ; défauts d'instance

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-expressions-attributs.adb`

### CODE_CONSTRAINED

**Ancre**

```ada
		  HAS_DEFAULTS := TRUE;
		end if;
	        end loop;
	      end;
	    end loop;

```

**Bloc à remplacer**

```ada
	    if  not HAS_DEFAULTS  or else  PREFIX_DEFN.TY = DN_IN_ID  then		-- formel in = constante (3.7.4)
```

**Bloc à insérer à la place**

```ada
	    if  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then					--| lot 101 (LRM 7.4.2) : T'CONSTRAINED,
	      if  IS_EMPTY( LIST( D( SM_DISCRIMINANT_S, TYPE_SPEC ) ) )  then		--| T prive (formel : l'actuel) : FALSE
	        PUT_LINE( tab & "LI" & tab & "1" );					--| pour un type a discriminants non
	      else									--| contraint, avec ou sans defauts
	        PUT_LINE( tab & "LI" & tab & "0" );
	      end if;
	    elsif  not HAS_DEFAULTS  or else  PREFIX_DEFN.TY = DN_IN_ID  then		-- formel in = constante (3.7.4)
```


## `idl-sem_phase-aggreso.adb`

### WALK_RECORD_DECL_S (choix nommé masqué, LRM 8.3)

**Ancre**

```ada
				-- MARK NAMED PARAMETER SEEN
	AGGREGATE_ARRAY (NAMED_SUB).SEEN := True;
	AGGREGATE_ARRAY (NAMED_SUB).ID   := PARAM_CURSOR.ID;

				-- REPLACE CHOICE_EXP EXPRESSION WITH USED_NAME_ID
	if AGGREGATE_ARRAY (NAMED_SUB).CHOICE.TY = DN_CHOICE_EXP then
```

**Bloc à insérer après l'ancre**

```ada
	  if VIS_UTIL.EST_MASQUE (D (AS_EXP, AGGREGATE_ARRAY (NAMED_SUB).CHOICE)) then null; end if;	--| LOT 101 (LRM 8.3(16))
```


## `idl-sem_phase-def_walk.adb`

### EVAL_TYPE_DEF, DN_CONSTRAINED_ARRAY_DEF (composant non contraint, LRM 3.6.1)

**Ancre**

```ada
	COMP_TYPE := EVAL_SUBTYPE_INDICATION( SUBTYPE_INDICATION );
	RESOLVE_SUBTYPE_INDICATION( SUBTYPE_INDICATION, COMP_TYPE );
	if REQ_UTIL.INCOMPLET_EN_ATTENTE( COMP_TYPE ) then							--| LOT 97 (LRM 3.8.1 ; b38105a)
	  ERROR( D( LX_SRCPOS, SUBTYPE_INDICATION ), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION" );
	end if;
	REQ_UTIL.MARQUER_USAGE_FORMEL( COMP_TYPE );								--| LOT 99 (LRM 12.3.2)
```

**Bloc à insérer après l'ancre**

```ada
	REQ_UTIL.EXIGER_CONTRAINT( COMP_TYPE, SUBTYPE_INDICATION );						--| LOT 101 (LRM 3.6.1)
```

### EVAL_TYPE_DEF, DN_UNCONSTRAINED_ARRAY_DEF (composant non contraint, LRM 3.6.1)

**Ancre**

```ada
	COMP_TYPE := EVAL_SUBTYPE_INDICATION (SUBTYPE_INDICATION);
	RESOLVE_SUBTYPE_INDICATION( SUBTYPE_INDICATION, COMP_TYPE );
	if REQ_UTIL.INCOMPLET_EN_ATTENTE (COMP_TYPE) then							--| LOT 97 (LRM 3.8.1 ; b38105a)
	  ERROR (D (LX_SRCPOS, SUBTYPE_INDICATION), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
	REQ_UTIL.MARQUER_USAGE_FORMEL (COMP_TYPE);								--| LOT 99 (LRM 12.3.2)
```

**Bloc à insérer après l'ancre**

```ada
	REQ_UTIL.EXIGER_CONTRAINT (COMP_TYPE, SUBTYPE_INDICATION);						--| LOT 101 (LRM 3.6.1)
```


## `idl-sem_phase-expreso.adb`

### RESOLVE_EXP, DN_SUBTYPE_ALLOCATOR (sous-type non contraint, LRM 4.8)

**Ancre**

```ada
	EXP_TYPE	         : TREE := D (SM_EXP_TYPE, EXP);
	DESIG_TYPE         : TREE := D (SM_DESIG_TYPE, EXP);
	SUBTYPE_SPEC       : TREE;
        begin
	RESOLVE_SUBTYPE_INDICATION (SUBTYPE_INDICATION, SUBTYPE_SPEC);
	REQ_UTIL.MARQUER_USAGE_FORMEL (SUBTYPE_SPEC);						--| LOT 99 (LRM 12.3.2)
```

**Bloc à insérer après l'ancre**

```ada
	REQ_UTIL.EXIGER_CONTRAINT (SUBTYPE_SPEC, EXP);							--| LOT 101 (LRM 4.8)
```


## `idl-sem_phase-gen_subs.adb`

### FORMELS_TYPES_A_L_ACTUEL (sous-type contraint d'un formel tableau)

**Ancre**

```ada
	  MAILLON := NODE_HASH.A( I );
	  while MAILLON /= TREE_VOID loop
	    if D( XD_SECONDARY, MAILLON ) = NOUVEAU then
	      INSERT_NODE_HASH( NODE_HASH, ACTUEL, D( XD_PRIMARY, MAILLON ) );
	      INSERT_NODE_HASH( NODE_HASH, D( SM_TYPE_SPEC, NOUVEAU ),					--| LE TYPE DU FORMEL : LE SOUS-TYPE ACTUEL,
			    REQ_UTIL.GET_BASE_STRUCT( D( SM_TYPE_SPEC, D( XD_PRIMARY, MAILLON ) ) ) );	--| CONTRAINTES COMPRISES (LRM 12.3.2)
```

**Bloc à insérer après l'ancre**

```ada
	      if D( SM_TYPE_SPEC, D( XD_PRIMARY, MAILLON ) ).TY = DN_CONSTRAINED_ARRAY			--| LOT 101 : TABLEAU FORMEL CONTRAINT :
		and then D( SM_TYPE_SPEC, D( XD_PRIMARY, MAILLON ) )					--| SON SOUS-TYPE CONTRAINT DESIGNE
		     /= REQ_UTIL.GET_BASE_STRUCT( D( SM_TYPE_SPEC, D( XD_PRIMARY, MAILLON ) ) )		--| AUSSI LE SOUS-TYPE ACTUEL (LRM
	      then											--| 12.3.4 ; RETURN A (1), genq)
		INSERT_NODE_HASH( NODE_HASH, D( SM_TYPE_SPEC, NOUVEAU ), D( SM_TYPE_SPEC, D( XD_PRIMARY, MAILLON ) ) );
	      end if;
```


## `idl-sem_phase-instant.adb`

### RESOLVE_GENERIC_FORMALS (actuel nommé masqué, LRM 8.3)

**Ancre**

```ada

		    -- CHECK THAT IT IS NAMED AND GET SYMBOL
      if ACTUAL.TY /= DN_ASSOC then
        ERROR (D (LX_SRCPOS, ACTUAL), "POSITIONAL PARAMETER AFTER NAMED");
      else
        ACTUAL_SYM := D (LX_SYMREP, D (AS_USED_NAME, ACTUAL));
```

**Bloc à insérer après l'ancre**

```ada
        if VIS_UTIL.EST_MASQUE (D (AS_USED_NAME, ACTUAL)) then null; end if;			--| LOT 101 (LRM 8.3(16))
```


## `idl-sem_phase-nod_walk.adb`

### Variables du corps de NOD_WALK (DANS_FORMELS_GENERIQUES)

**Ancre**

```ada
  EQUAL_SYM     : TREE := TREE_VOID; -- STORESYM("=");
  NOT_EQUAL_SYM : TREE := TREE_VOID; -- STORESYM("/=");

  type TABLE_PAQUETAGES	is array (1 .. 100) of TREE;					--| LOT 100 : PAQUETAGES DONT ON PARCOURT
  PARTIES_VISIBLES	: TABLE_PAQUETAGES;							--| LA PARTIE VISIBLE (LRM 3.4)
  NB_PARTIES_VISIBLES	: NATURAL	:= 0;
```

**Bloc à insérer après l'ancre**

```ada
  DANS_FORMELS_GENERIQUES	: BOOLEAN	:= FALSE;						--| LOT 101 : PARTIE FORMELLE GENERIQUE
```

### FINISH_PARAM_S, VERIFIER_PRIVES, SOUS_TYPE_INDEFINI, HOMONYME_FAMILLE, WALK_HEADER_MASQUE

**Ancre**

```ada
  end FINISH_PARAM_DECL;
      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE FINISH_PARAM_S
  procedure FINISH_PARAM_S (DECL_S : TREE; H : H_TYPE) is
    DECL_LIST : SEQ_TYPE := LIST (DECL_S);
    DECL	    : TREE;
```

**Bloc à remplacer**

```ada
  begin
    while not IS_EMPTY (DECL_LIST) loop
      POP (DECL_LIST, DECL);
      WALK (DECL, H);
      FINISH_PARAM_DECL (DECL, H);
    end loop;
  end FINISH_PARAM_S;
      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE WALK_HEADER
```

**Bloc à insérer à la place**

```ada
    SAUVE	    : constant TREE := VIS_UTIL.PARTIE_FORMELLE;					--| LOT 101
  begin
    VIS_UTIL.PARTIE_FORMELLE := DECL_S;
    while not IS_EMPTY (DECL_LIST) loop
      POP (DECL_LIST, DECL);
      WALK (DECL, H);
      FINISH_PARAM_DECL (DECL, H);
    end loop;
    VIS_UTIL.PARTIE_FORMELLE := SAUVE;
  end FINISH_PARAM_S;
      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE WALK_HEADER
  procedure WALK_HEADER (NODE : TREE; H : H_TYPE);

      --|	LOT 101 : TOUT TYPE PRIVE DE LA PARTIE VISIBLE D'UN PAQUETAGE DOIT ETRE COMPLETE DANS SA PARTIE
      --|	PRIVEE (LRM 7.4.1 ; b74001a/b).  FAUTE DE POSITION POUR LE "END" DU PAQUETAGE, L'ERREUR EST
      --|	PLACEE SUR LA DERNIERE DECLARATION DE LA SPECIFICATION
  function HOMONYME_EN_ERREUR (ID : TREE) return BOOLEAN is				--| UNE DECLARATION HOMONYME DE LA
    DEF	: constant TREE	:= GET_DEF_FOR_ID (ID);						--| MEME REGION EST DEJA EN ERREUR
    DEFS	: SEQ_TYPE	:= LIST (D (LX_SYMREP, ID));					--| (b38101d) : PAS D'ERREUR EN CASCADE
    AUTRE	: TREE;
  begin
    while not IS_EMPTY (DEFS) loop
      POP (DEFS, AUTRE);
      if AUTRE /= DEF and then AUTRE.PT = P and then D (XD_REGION_DEF, AUTRE) = D (XD_REGION_DEF, DEF)
        and then D (XD_HEADER, AUTRE) = TREE_FALSE
      then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end HOMONYME_EN_ERREUR;

  procedure VERIFIER_PRIVES (SPEC : TREE) is
    DECL_S1	: constant TREE	:= D (AS_DECL_S1, SPEC);
    DECL_S2	: constant TREE	:= D (AS_DECL_S2, SPEC);
    SITE	: TREE	:= D (LX_SRCPOS, SPEC);
    SEQ	: SEQ_TYPE;
    DECL, ID, PRIV	: TREE;
  begin
    for K in 1 .. 2 loop
      if K = 1 then DECL := DECL_S1; else DECL := DECL_S2; end if;
      if DECL.PT = P and then DECL.TY in CLASS_SEQUENCES then
        SEQ := LIST (DECL);
        while not IS_EMPTY (SEQ) loop
	POP (SEQ, DECL);
	if DECL.PT = P and then A_ATTRIBUT (LX_SRCPOS, DECL) and then D (LX_SRCPOS, DECL) /= TREE_VOID then
	  SITE := D (LX_SRCPOS, DECL);
	end if;
        end loop;
      end if;
    end loop;
    if DECL_S1.PT /= P or else DECL_S1.TY not in CLASS_SEQUENCES then
      return;
    end if;
    SEQ := LIST (DECL_S1);
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, DECL);
      if DECL.PT = P and then DECL.TY = DN_TYPE_DECL and then D (AS_TYPE_DEF, DECL).PT = P
        and then ( D (AS_TYPE_DEF, DECL).TY = DN_PRIVATE_DEF or else D (AS_TYPE_DEF, DECL).TY = DN_L_PRIVATE_DEF )
      then
        ID := D (AS_SOURCE_NAME, DECL);
        if ID.PT = P and then A_ATTRIBUT (SM_TYPE_SPEC, ID) then
	PRIV := D (SM_TYPE_SPEC, ID);
	if PRIV.PT = P and then PRIV.TY in CLASS_PRIVATE_SPEC and then D (SM_TYPE_SPEC, PRIV) = TREE_VOID
	  and then not HOMONYME_EN_ERREUR (ID)
	then
	  ERROR (SITE, "PRIVATE TYPE " & PRINT_NAME (D (LX_SYMREP, ID)) & " NOT COMPLETED IN THE PRIVATE PART");
	end if;
        end if;
      end if;
    end loop;
  end VERIFIER_PRIVES;

      --|	LOT 101 : SOUS-TYPE INDEFINI : TABLEAU NON CONTRAINT, OU TYPE A DISCRIMINANTS NON CONTRAINT
      --|	(AVEC OU SANS VALEURS PAR DEFAUT) (LRM 7.4.1)
  function SOUS_TYPE_INDEFINI (T : TREE) return BOOLEAN is
  begin
    if T.PT /= P then
      return FALSE;
    elsif T.TY = DN_ARRAY then
      return TRUE;
    end if;
    return ( T.TY = DN_RECORD or else T.TY in CLASS_PRIVATE_SPEC )
      and then A_ATTRIBUT (SM_DISCRIMINANT_S, T) and then D (SM_DISCRIMINANT_S, T) /= TREE_VOID
      and then not IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, T)));
  end SOUS_TYPE_INDEFINI;

      --|	LOT 101 : UNE FAMILLE D'ENTREES NE PEUT PARTAGER SON NOM AVEC AUCUNE AUTRE ENTREE DE LA MEME
      --|	TACHE (LRM 9.5 ; b95094a).  VRAI SI ENTREE (FAMILLE OU NON) ET UNE AUTRE ENTREE HOMONYME DE LA
      --|	MEME REGION, L'UNE DES DEUX AU MOINS ETANT UNE FAMILLE
  function HOMONYME_FAMILLE (SOURCE_NAME, SOURCE_DEF : TREE) return BOOLEAN is
    DEFS	: SEQ_TYPE	:= LIST (D (LX_SYMREP, SOURCE_NAME));
    DEF	: TREE;
    AUTRE	: TREE;
    FAMILLE	: BOOLEAN;

    function EST_FAMILLE (ID : TREE) return BOOLEAN is
      SPEC	: TREE;
    begin
      if ID.PT /= P or else ID.TY /= DN_ENTRY_ID then return FALSE; end if;
      SPEC := D (SM_SPEC, ID);
      return SPEC.PT = P and then SPEC.TY = DN_ENTRY and then D (AS_DISCRETE_RANGE, SPEC) /= TREE_VOID;
    end EST_FAMILLE;
  begin
    FAMILLE := EST_FAMILLE (SOURCE_NAME);
    while not IS_EMPTY (DEFS) loop
      POP (DEFS, DEF);
      if DEF /= SOURCE_DEF and then DEF.PT = P and then D (XD_REGION_DEF, DEF) = D (XD_REGION_DEF, SOURCE_DEF) then
        AUTRE := D (XD_SOURCE_NAME, DEF);
        if AUTRE.PT = P and then AUTRE.TY = DN_ENTRY_ID and then AUTRE /= SOURCE_NAME and then ( FAMILLE or else EST_FAMILLE (AUTRE) ) then
	return TRUE;
        end if;
      end if;
    end loop;
    return FALSE;
  end HOMONYME_FAMILLE;

  procedure WALK_HEADER_MASQUE (NODE : TREE; H : H_TYPE; SOURCE_NAME : TREE) is		--| LOT 101 : SPECIFICATION D'UN SOUS-
    SAUVE	: constant TREE	:= VIS_UTIL.DESIGNATEUR_MASQUE;				--| PROGRAMME OU D'UNE ENTREE : LES
  begin										--| HOMONYMES SONT CACHES (LRM 8.3(16))
    if NODE.PT = P and then ( NODE.TY = DN_PROCEDURE_SPEC or else NODE.TY = DN_FUNCTION_SPEC or else NODE.TY = DN_ENTRY )
      and then SOURCE_NAME.PT = P and then A_ATTRIBUT (LX_SYMREP, SOURCE_NAME)
    then
      VIS_UTIL.DESIGNATEUR_MASQUE := D (LX_SYMREP, SOURCE_NAME);
    end if;
    WALK_HEADER (NODE, H);
    VIS_UTIL.DESIGNATEUR_MASQUE := SAUVE;
  end WALK_HEADER_MASQUE;

```

### WALK_HEADER, DN_PACKAGE_SPEC (VERIFIER_PRIVES)

**Ancre**

```ada
	else
	  WALK_ITEM_S (DECL_S1, H);
	end if;
	REQ_UTIL.VERIFIER_INCOMPLETS (DECL_S1);							--| LOT 100 (LRM 3.8.1)
	H.IS_IN_SPEC := False;
	WALK_ITEM_S (DECL_S2, H);
```

**Bloc à insérer après l'ancre**

```ada
	VERIFIER_PRIVES (NODE);									--| LOT 101 (LRM 7.4.1)
```

### VERIFIER_FORMEL (formels génériques, LRM 12.1)

**Ancre**

```ada
        ERROR (D (LX_SRCPOS, DECL), "DERIVED TYPE DECLARED IN THIS VISIBLE PART CANNOT BE A PARENT TYPE HERE");
        return;
      end if;
    end loop;
  end VERIFIER_PARENT_DERIVE;

```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 101 : DECLARATIONS FORMELLES GENERIQUES (LRM 12.1, 12.1.1, 12.1.2).  PARTIE DISCRIMINANTE
      --|	SEULEMENT POUR UN TYPE PRIVE, SANS VALEUR PAR DEFAUT ; DANS UN TYPE TABLEAU FORMEL, INDICES ET
      --|	COMPOSANT DONNES PAR DES MARQUES SANS CONTRAINTE ; OBJET FORMEL IN D'UN TYPE NON LIMITE.
  procedure VERIFIER_FORMEL (ITEM : TREE) is
    TYPE_DEF	: TREE;
    SEQ	: SEQ_TYPE;
    X, Y	: TREE;
  begin
    if ITEM.PT /= P then
      return;
    end if;
    if ITEM.TY = DN_TYPE_DECL then
      TYPE_DEF := D (AS_TYPE_DEF, ITEM);
      if D (AS_DSCRMT_DECL_S, ITEM).PT = P and then not IS_EMPTY (LIST (D (AS_DSCRMT_DECL_S, ITEM))) then
        if TYPE_DEF.PT = P and then TYPE_DEF.TY /= DN_PRIVATE_DEF and then TYPE_DEF.TY /= DN_L_PRIVATE_DEF then
	ERROR (D (LX_SRCPOS, ITEM), "DISCRIMINANT PART ONLY ALLOWED FOR A FORMAL PRIVATE TYPE");
        end if;
        SEQ := LIST (D (AS_DSCRMT_DECL_S, ITEM));
        while not IS_EMPTY (SEQ) loop
	POP (SEQ, X);
	if X.PT = P and then X.TY = DN_DSCRMT_DECL and then D (AS_EXP, X) /= TREE_VOID then
	  ERROR (D (LX_SRCPOS, X), "DEFAULT EXPRESSION NOT ALLOWED FOR A FORMAL DISCRIMINANT");
	  exit;
	end if;
        end loop;
      end if;
      if TYPE_DEF.PT = P and then ( TYPE_DEF.TY = DN_CONSTRAINED_ARRAY_DEF or else TYPE_DEF.TY = DN_UNCONSTRAINED_ARRAY_DEF ) then
        X := D (AS_SUBTYPE_INDICATION, TYPE_DEF);
        if X.PT = P and then X.TY = DN_SUBTYPE_INDICATION and then D (AS_CONSTRAINT, X) /= TREE_VOID then
	ERROR (D (LX_SRCPOS, X), "CONSTRAINT NOT ALLOWED ON THE COMPONENT OF A FORMAL ARRAY TYPE");
        end if;
        if TYPE_DEF.TY = DN_CONSTRAINED_ARRAY_DEF and then D (AS_CONSTRAINT, TYPE_DEF).PT = P
	and then D (AS_CONSTRAINT, TYPE_DEF).TY = DN_INDEX_CONSTRAINT
        then
	SEQ := LIST (D (AS_DISCRETE_RANGE_S, D (AS_CONSTRAINT, TYPE_DEF)));
	while not IS_EMPTY (SEQ) loop
	  POP (SEQ, X);
	  Y := TREE_VOID;
	  if X.PT = P and then X.TY = DN_DISCRETE_SUBTYPE then
	    Y := D (AS_SUBTYPE_INDICATION, X);
	  end if;
	  if X.PT = P and then ( X.TY = DN_RANGE or else X.TY = DN_RANGE_ATTRIBUTE
			      or else ( Y.PT = P and then Y.TY = DN_SUBTYPE_INDICATION and then D (AS_CONSTRAINT, Y) /= TREE_VOID ) )
	  then
	    ERROR (D (LX_SRCPOS, X), "INDEX OF A FORMAL ARRAY TYPE MUST BE A TYPE MARK");
	    exit;
	  end if;
	end loop;
        end if;
      end if;
    elsif ITEM.TY = DN_IN and then D (AS_SOURCE_NAME_S, ITEM).PT = P then
      SEQ := LIST (D (AS_SOURCE_NAME_S, ITEM));
      if not IS_EMPTY (SEQ) then
        X := HEAD (SEQ);
        if X.PT = P and then A_ATTRIBUT (SM_OBJ_TYPE, X) and then D (SM_OBJ_TYPE, X).PT = P
	and then D (SM_OBJ_TYPE, X).TY in CLASS_TYPE_SPEC and then not IS_NONLIMITED_TYPE (D (SM_OBJ_TYPE, X))
        then
	ERROR (D (LX_SRCPOS, ITEM), "FORMAL OBJECT OF MODE IN CANNOT BE OF A LIMITED TYPE");
        end if;
      end if;
    end if;
  end VERIFIER_FORMEL;

```

### WALK, DN_VARIABLE_DECL, objet ou composant (EXIGER_CONTRAINT)

**Ancre**

```ada
	  ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
	if REQ_UTIL.INCOMPLET_EN_ATTENTE (TYPE_SPEC) then						--| LOT 97 (LRM 3.8.1 ; b38105a)
	  ERROR (D (LX_SRCPOS, NODE), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
	REQ_UTIL.MARQUER_USAGE_FORMEL (TYPE_SPEC);							--| LOT 99 (LRM 12.3.2)
```

**Bloc à insérer après l'ancre**

```ada
	REQ_UTIL.EXIGER_CONTRAINT (TYPE_SPEC, NODE);							--| LOT 101 (LRM 3.6.1, 3.7.2)
```

### WALK, DN_TYPE_DECL (type privé hors de la partie visible)

**Ancre**

```ada
	PRIOR_NAME        : TREE;
	PRIOR_SPEC        : TREE   := TREE_VOID;
	NEW_DSCRMT_DECL_S : TREE   := DSCRMT_DECL_S;
	H	        : H_TYPE := WALK.H;
	S	        : S_TYPE;
        begin
```

**Bloc à insérer après l'ancre**

```ada
	if TYPE_DEF.PT = P and then ( TYPE_DEF.TY = DN_PRIVATE_DEF or else TYPE_DEF.TY = DN_L_PRIVATE_DEF )	--| LOT 101 : DECLARATION DE TYPE
	  and then not DANS_FORMELS_GENERIQUES							--| PRIVE : SEULEMENT DANS LA PARTIE
	  and then not ( H.IS_IN_SPEC and then NB_PARTIES_VISIBLES > 0 and then H.REGION_DEF.PT = P	--| VISIBLE D'UN PAQUETAGE (LRM 7.4 ;
		       and then PARTIES_VISIBLES (NB_PARTIES_VISIBLES) = D (XD_SOURCE_NAME, H.REGION_DEF) )	--| b74001a/b)
	then
	  ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE DECLARATION ALLOWED ONLY IN THE VISIBLE PART OF A PACKAGE");
	end if;
```

### WALK, DN_TYPE_DECL (type complet d'un privé sans discriminants)

**Ancre**

```ada
	      else
	        D (SM_TYPE_SPEC, PRIOR_SPEC, TYPE_SPEC);
	        VERIFIER_COMPLETION (NODE, PRIOR_SPEC, IS_LIMITED_TYPE (TYPE_SPEC), H);		--| LOT 96 (LRM 7.4.4)
	        if TYPE_DEF.TY = DN_DERIVED_DEF and then TYPE_SPEC.PT = P and then A_ATTRIBUT (SM_DERIVED, TYPE_SPEC) then
		REQ_UTIL.MARQUER_USAGE_FORMEL (D (SM_DERIVED, TYPE_SPEC));			--| LOT 99 (AI-00037)
	        end if;
```

**Bloc à insérer après l'ancre**

```ada
	        if PRIOR_SPEC.PT = P and then A_ATTRIBUT (SM_DISCRIMINANT_S, PRIOR_SPEC)			--| LOT 101 : PRIVE SANS
		and then ( D (SM_DISCRIMINANT_S, PRIOR_SPEC) = TREE_VOID				--| DISCRIMINANTS : TYPE COMPLET
			 or else IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, PRIOR_SPEC))) )		--| CONTRAINT (LRM 7.4.1 ;
	        then										--| bc1206a, b74105a)
		if TYPE_DEF.TY = DN_UNCONSTRAINED_ARRAY_DEF
		  or else ( TYPE_DEF.TY = DN_DERIVED_DEF and then TYPE_SPEC.PT = P and then A_ATTRIBUT (SM_DERIVED, TYPE_SPEC)
			  and then SOUS_TYPE_INDEFINI (D (SM_DERIVED, TYPE_SPEC)) )
		then
		  ERROR (D (LX_SRCPOS, NODE), "FULL TYPE OF A PRIVATE TYPE WITHOUT DISCRIMINANTS MUST BE CONSTRAINED");
		end if;
	        end if;
```

### WALK, DN_SUBTYPE_DECL (homographe)

**Ancre**

```ada
	SOURCE_NAME        : TREE	:= D (AS_SOURCE_NAME, NODE);
	SUBTYPE_INDICATION : TREE	:= D (AS_SUBTYPE_INDICATION, NODE);
	SOURCE_DEF         : TREE	:= MAKE_DEF_FOR_ID( SOURCE_NAME, H );
	TYPE_SPEC	         : TREE;
        begin
	TYPE_SPEC := EVAL_TYPE_DEF( SUBTYPE_INDICATION, SOURCE_NAME, H );
```

**Bloc à insérer après l'ancre**

```ada
	CHECK_UNIQUE_DEF( SOURCE_DEF );								--| LOT 101 : HOMOGRAPHE (LRM 8.3)
```

### WALK, DN_GENERIC_DECL (DANS_FORMELS_GENERIQUES, VERIFIER_FORMEL)

**Ancre**

```ada

	CHECK_UNIQUE_DEF (SOURCE_DEF);

	ENTER_REGION (SOURCE_DEF, H, S);
	while not IS_EMPTY (ITEM_LIST) loop
	  POP (ITEM_LIST, ITEM);
```

**Bloc à remplacer**

```ada
	  WALK (ITEM, H);
	  if ITEM.TY in CLASS_PARAM then
	    FINISH_PARAM_DECL (ITEM, H);
	  end if;
```

**Bloc à insérer à la place**

```ada
	  declare										--| LOT 101 : TYPES PRIVES FORMELS
	    SAUVE : constant BOOLEAN := DANS_FORMELS_GENERIQUES;
	  begin
	    DANS_FORMELS_GENERIQUES := TRUE;
	    WALK (ITEM, H);
	    DANS_FORMELS_GENERIQUES := SAUVE;
	  end;
	  if ITEM.TY in CLASS_PARAM then
	    FINISH_PARAM_DECL (ITEM, H);
	  end if;
	  VERIFIER_FORMEL (ITEM);								--| LOT 101 (LRM 12.1)
```

### WALK, DN_SUBPROG_ENTRY_DECL (masquage, famille d'entrées)

**Ancre**

```ada
	end if;

	if HEADER /= TREE_VOID then
	  ENTER_REGION (SOURCE_DEF, H, S);
	  H.SUBP_SYMREP := D (LX_SYMREP, SOURCE_NAME);
				        --WALK_ITEM_S(D ( AS_PARAM_S,HEADER), H);
```

**Bloc à remplacer**

```ada
	  WALK_HEADER (HEADER, H);
	  LEAVE_REGION (SOURCE_DEF, S);
	  H := WALK.H;
	  if UNIT_KIND.TY not in CLASS_UNIT_KIND then						--| LOT 96 (LRM 7.4.4) : NI RENOMMAGE, NI
	    VERIFIER_PARAMETRES_OUT (HEADER, SOURCE_DEF);					--| INSTANCE, NI FORMEL
	  end if;
	end if;
	WALK_UNIT_DESC (SOURCE_NAME, UNIT_KIND, H, HEADER);
	HEADER := D (SM_SPEC, SOURCE_NAME);
				-- IN CASE INSTANTIATION
	if HEADER.TY = DN_ENTRY and then D (AS_DISCRETE_RANGE, HEADER) /= TREE_VOID then
				        -- IT IS AN ENTRY FAMILY
	  MAKE_DEF_VISIBLE (SOURCE_DEF);
	  PRIOR_DEF := GET_PRIOR_DEF (SOURCE_DEF);
	else
	  MAKE_DEF_VISIBLE (SOURCE_DEF, HEADER);
	  PRIOR_DEF := GET_PRIOR_HOMOGRAPH_DEF (SOURCE_DEF);
	end if;
	if PRIOR_DEF /= TREE_VOID then
```

**Bloc à insérer à la place**

```ada
	  WALK_HEADER_MASQUE (HEADER, H, SOURCE_NAME);						--| LOT 101 (LRM 8.3(16))
	  LEAVE_REGION (SOURCE_DEF, S);
	  H := WALK.H;
	  if UNIT_KIND.TY not in CLASS_UNIT_KIND then						--| LOT 96 (LRM 7.4.4) : NI RENOMMAGE, NI
	    VERIFIER_PARAMETRES_OUT (HEADER, SOURCE_DEF);					--| INSTANCE, NI FORMEL
	  end if;
	end if;
	if UNIT_KIND.PT = P and then UNIT_KIND.TY = DN_INSTANTIATION then				--| LOT 101 : INSTANCIATION DE
	  declare										--| SOUS-PROGRAMME (LRM 8.3(16))
	    SAUVE	: constant TREE	:= VIS_UTIL.DESIGNATEUR_MASQUE;
	  begin
	    VIS_UTIL.DESIGNATEUR_MASQUE := D (LX_SYMREP, SOURCE_NAME);
	    WALK_UNIT_DESC (SOURCE_NAME, UNIT_KIND, H, HEADER);
	    VIS_UTIL.DESIGNATEUR_MASQUE := SAUVE;
	  end;
	else
	  WALK_UNIT_DESC (SOURCE_NAME, UNIT_KIND, H, HEADER);
	end if;
	HEADER := D (SM_SPEC, SOURCE_NAME);
				-- IN CASE INSTANTIATION
	if HEADER.TY = DN_ENTRY and then D (AS_DISCRETE_RANGE, HEADER) /= TREE_VOID then
				        -- IT IS AN ENTRY FAMILY
	  MAKE_DEF_VISIBLE (SOURCE_DEF);
	  PRIOR_DEF := GET_PRIOR_DEF (SOURCE_DEF);
	else
	  MAKE_DEF_VISIBLE (SOURCE_DEF, HEADER);
	  PRIOR_DEF := GET_PRIOR_HOMOGRAPH_DEF (SOURCE_DEF);
	end if;
	if SOURCE_NAME.TY = DN_ENTRY_ID
	  and then ( PRIOR_DEF = TREE_VOID or else D (XD_HEADER, PRIOR_DEF) = TREE_FALSE )
	  and then HOMONYME_FAMILLE (SOURCE_NAME, SOURCE_DEF)
	then
	  ERROR (D (LX_SRCPOS, SOURCE_NAME), "ENTRY FAMILY CANNOT BE OVERLOADED - " & PRINT_NAME (D (LX_SYMREP, SOURCE_NAME)));
	  MAKE_DEF_IN_ERROR (SOURCE_DEF);
	elsif PRIOR_DEF /= TREE_VOID then
```

### WALK, DN_SUBPROGRAM_BODY (masquage)

**Ancre**

```ada
	  ENTER_REGION (SOURCE_DEF, H, S);
				        --WALK_ITEM_S(D ( AS_PARAM_S,HEADER), H);
	  H.SUBP_SYMREP := D (LX_SYMREP, SOURCE_NAME);
	  if SOURCE_DEF /= PRIOR_DEF and then FIRST_NAME.TY = DN_GENERIC_ID then
					      -- (SPEC IS GENERIC) - $$$$
	    SWITCH_REGION (FIRST_NAME, SOURCE_DEF);
```

**Bloc à remplacer**

```ada
	    WALK_HEADER (HEADER, H);
	    SWITCH_REGION (FIRST_NAME, PRIOR_DEF);
	  else
	    WALK_HEADER (HEADER, H);
```

**Bloc à insérer à la place**

```ada
	    WALK_HEADER_MASQUE (HEADER, H, SOURCE_NAME);						--| LOT 101 (LRM 8.3(16))
	    SWITCH_REGION (FIRST_NAME, PRIOR_DEF);
	  else
	    WALK_HEADER_MASQUE (HEADER, H, SOURCE_NAME);						--| LOT 101 (LRM 8.3(16))
```

### WALK, DN_SUBPROGRAM_BODY (résultat en erreur : TREE_FALSE)

**Ancre**

```ada
	    H.RETURN_SUBTYPE := SOUS_TYPE_DE_MARQUE (D (AS_NAME, HEADER));			--| LOT 99 (LRM 4.3.2)
	  end if;
	elsif D (XD_HEADER, SOURCE_DEF).TY = DN_FUNCTION_SPEC then
	  H.RETURN_TYPE := GET_BASE_TYPE (D (AS_NAME, D (XD_HEADER, SOURCE_DEF)));
	  H.RETURN_SUBTYPE := SOUS_TYPE_DE_MARQUE (D (AS_NAME, D (XD_HEADER, SOURCE_DEF)));	--| LOT 99 (LRM 4.3.2)
	end if;
```

**Bloc à insérer après l'ancre**

```ada
	if H.RETURN_TYPE = TREE_VOID and then HEADER.PT = P and then HEADER.TY = DN_FUNCTION_SPEC then	--| LOT 101 : TYPE DU RESULTAT EN
	  H.RETURN_TYPE := TREE_FALSE;								--| ERREUR (DEJA SIGNALE) : PAS
	end if;										--| D'ERREUR EN CASCADE SUR RETURN
```


## `idl-sem_phase-red_subp.adb`

### REDUCE_APPLY_NAMES (paramètre nommé masqué)

**Ancre**

```ada

    for I in ACTUAL'RANGE loop
      POP( ASSOC_LIST, ACTUAL( I ).EXP );
      if ACTUAL( I ).EXP.TY = DN_ASSOC then
        NAMED_SEEN	    := TRUE;							--| UN PARAMETRE NOMME PAR LE FORMEL
        ACTUAL( I ).SYM := D( LX_SYMREP, D( AS_USED_NAME, ACTUAL( I ).EXP ) );			--| SYMBOLE DU PARAMETRE ACTUEL
```

**Bloc à insérer après l'ancre**

```ada
        if VIS_UTIL.EST_MASQUE( D( AS_USED_NAME, ACTUAL( I ).EXP ) ) then null; end if;		--| LOT 101 (LRM 8.3(16))
```

### RESOLVE_SUBP_PARAMETERS (paramètre nommé masqué)

**Ancre**

```ada

	-- UNPACK THE ACTUALS
    for I in ACTUAL'RANGE loop
      POP( ACTUAL_LIST, ACTUAL( I ).ASSOC );
      if ACTUAL( I ).ASSOC.TY = DN_ASSOC then
        ACTUAL( I ).SYM := D( LX_SYMREP, D( AS_USED_NAME, ACTUAL( I ).ASSOC ) );
```

**Bloc à insérer après l'ancre**

```ada
        if VIS_UTIL.EST_MASQUE( D( AS_USED_NAME, ACTUAL( I ).ASSOC ) ) then null; end if;		--| LOT 101 (LRM 8.3(16))
```


## `idl-sem_phase-req_util.adb`

### EXIGER_CONTRAINT

**Ancre**

```ada
      DSC := HEAD (LIST (D (SM_DISCRIMINANT_S, ACT)));
      return DSC.TY = DN_DSCRMT_DECL and then D (AS_EXP, DSC) = TREE_VOID;
    end if;
    return FALSE;
  end NON_CONTRAINT;

```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 101 : SOUS-TYPE NON CONTRAINT (TABLEAU NON CONTRAINT, DISCRIMINANTS SANS VALEUR PAR DEFAUT)
      --|	INTERDIT POUR UNE VARIABLE, UN COMPOSANT D'ARTICLE OU DE TABLEAU, UN ALLOCATEUR SANS VALEUR
      --|	INITIALE (LRM 3.2.1, 3.6.1, 3.7.2, 4.8) ; LES FORMELS PRIVES A DISCRIMINANTS COMPRIS (bc1207a).
  procedure EXIGER_CONTRAINT (T, SITE : TREE) is
  begin
    if NON_CONTRAINT (T) then
      ERROR (SITE, "UNCONSTRAINED SUBTYPE NOT ALLOWED HERE (VARIABLE, COMPONENT OR ALLOCATOR)");
    end if;
  end EXIGER_CONTRAINT;

```


## `idl-sem_phase-set_util.adb`

### GET_DEF, IS_NULLARY, GET_EXTRAINFO (DEFINTERP_TYPE article)

**Ancre**

```ada
  procedure REDUCE_UNIQUE (ITEM_LIST : in out SEQ_TYPE; IS_CONFLICT : out Boolean);
  function COMBINE_EXTRAINFO (EXTRAINFO_1, EXTRAINFO_2 : EXTRAINFO_TYPE) return EXTRAINFO_TYPE;

        --======================================================================

  function GET_DEF (DEFINTERP : DEFINTERP_TYPE) return TREE is
```

**Bloc à remplacer**

```ada
    DEF : TREE := TREE (DEFINTERP);
  begin
    if DEF.TY = DN_IMPLICIT_CONV or else DEF.TY = DN_NULLARY_CALL then
      DEF := D (XD_ITEM, DEF);
    end if;
    return DEF;
  end GET_DEF;

        ------------------------------------------------------------------------

  function IS_NULLARY (DEFINTERP : DEFINTERP_TYPE) return Boolean is
  begin
    return TREE (DEFINTERP).TY = DN_NULLARY_CALL;

  end IS_NULLARY;

        ------------------------------------------------------------------------

  function GET_EXTRAINFO (DEFINTERP : DEFINTERP_TYPE) return EXTRAINFO_TYPE is
  begin
    if TREE (DEFINTERP).TY = DN_IMPLICIT_CONV then
      declare
        S1 : SEQ_TYPE := LIST (TREE (DEFINTERP));
```

**Bloc à insérer à la place**

```ada
    DEF : TREE := DEFINTERP.T;
  begin
    if DEF.TY = DN_IMPLICIT_CONV or else DEF.TY = DN_NULLARY_CALL then
      DEF := D (XD_ITEM, DEF);
    end if;
    return DEF;
  end GET_DEF;

        ------------------------------------------------------------------------

  function IS_NULLARY (DEFINTERP : DEFINTERP_TYPE) return Boolean is
  begin
    return DEFINTERP.T.TY = DN_NULLARY_CALL;

  end IS_NULLARY;

        ------------------------------------------------------------------------

  function GET_EXTRAINFO (DEFINTERP : DEFINTERP_TYPE) return EXTRAINFO_TYPE is
  begin
    if DEFINTERP.T.TY = DN_IMPLICIT_CONV then
      declare
        S1 : SEQ_TYPE := LIST (DEFINTERP.T);
```

### HEAD, POP (DEFSET)

**Ancre**

```ada
  end IS_EMPTY;

        ------------------------------------------------------------------------

  function HEAD (DEFSET : DEFSET_TYPE) return DEFINTERP_TYPE is
  begin
```

**Bloc à remplacer**

```ada
    return DEFINTERP_TYPE (HEAD (SEQ_TYPE (DEFSET)));
  end HEAD;

        ------------------------------------------------------------------------

  procedure POP (DEFSET : in out DEFSET_TYPE; DEFINTERP : out DEFINTERP_TYPE) is
    TREE_DEFINTERP : TREE;
  begin
	      -- (NOTE.  VERDIX DOES NOT ACCEPT CONVERSION ON OUT PARAMETER)
	      --POP(SEQ_TYPE(DEFSET), TREE(DEFINTERP));
    POP (SEQ_TYPE (DEFSET), TREE_DEFINTERP);
    DEFINTERP := DEFINTERP_TYPE (TREE_DEFINTERP);
  end POP;

        ------------------------------------------------------------------------

  function GET_TYPE (TYPEINTERP : TYPEINTERP_TYPE) return TREE is
    TYPE_SPEC : TREE := TREE (TYPEINTERP);
  begin
    if TYPE_SPEC.TY = DN_IMPLICIT_CONV then
      TYPE_SPEC := D (XD_ITEM, TYPE_SPEC);
    end if;
    return TYPE_SPEC;
  end GET_TYPE;

        ------------------------------------------------------------------------

  function GET_EXTRAINFO (TYPEINTERP : TYPEINTERP_TYPE) return EXTRAINFO_TYPE is
  begin
    if TREE (TYPEINTERP).TY = DN_IMPLICIT_CONV then
      declare
        S1 : SEQ_TYPE := LIST (TREE (TYPEINTERP));
```

**Bloc à insérer à la place**

```ada
    return DEFINTERP_TYPE'(T => HEAD (SEQ_TYPE (DEFSET)));
  end HEAD;

        ------------------------------------------------------------------------

  procedure POP (DEFSET : in out DEFSET_TYPE; DEFINTERP : out DEFINTERP_TYPE) is
    TREE_DEFINTERP : TREE;
  begin
	      -- (NOTE.  VERDIX DOES NOT ACCEPT CONVERSION ON OUT PARAMETER)
	      --POP(SEQ_TYPE(DEFSET), TREE(DEFINTERP));
    POP (SEQ_TYPE (DEFSET), TREE_DEFINTERP);
    DEFINTERP := DEFINTERP_TYPE'(T => TREE_DEFINTERP);
  end POP;

        ------------------------------------------------------------------------

  function GET_TYPE (TYPEINTERP : TYPEINTERP_TYPE) return TREE is
    TYPE_SPEC : TREE := TYPEINTERP.T;
  begin
    if TYPE_SPEC.TY = DN_IMPLICIT_CONV then
      TYPE_SPEC := D (XD_ITEM, TYPE_SPEC);
    end if;
    return TYPE_SPEC;
  end GET_TYPE;

        ------------------------------------------------------------------------

  function GET_EXTRAINFO (TYPEINTERP : TYPEINTERP_TYPE) return EXTRAINFO_TYPE is
  begin
    if TYPEINTERP.T.TY = DN_IMPLICIT_CONV then
      declare
        S1 : SEQ_TYPE := LIST (TYPEINTERP.T);
```

### HEAD, POP (TYPESET)

**Ancre**

```ada
  end IS_EMPTY;

        ------------------------------------------------------------------------

  function HEAD (TYPESET : TYPESET_TYPE) return TYPEINTERP_TYPE is
  begin
```

**Bloc à remplacer**

```ada
    return TYPEINTERP_TYPE (HEAD (SEQ_TYPE (TYPESET)));
  end HEAD;

        ------------------------------------------------------------------------

  procedure POP (TYPESET : in out TYPESET_TYPE; TYPEINTERP : out TYPEINTERP_TYPE) is
    TREE_TYPEINTERP : TREE;
  begin
	      -- (NOTE.  VERDIX DOES NOT ACCEPT CONVERSION ON OUT PARAMETER)
	      --POP(SEQ_TYPE(TYPESET), TREE(TYPEINTERP));
    POP (SEQ_TYPE (TYPESET), TREE_TYPEINTERP);
    TYPEINTERP := TYPEINTERP_TYPE (TREE_TYPEINTERP);
  end POP;

        ------------------------------------------------------------------------

  procedure ADD_TO_DEFSET (DEFSET : in out DEFSET_TYPE; DEFINTERP : DEFINTERP_TYPE) is
    DEFLIST : SEQ_TYPE := SEQ_TYPE (DEFSET);
  begin
    DEFLIST := APPEND (DEFLIST, TREE (DEFINTERP));
```

**Bloc à insérer à la place**

```ada
    return TYPEINTERP_TYPE'(T => HEAD (SEQ_TYPE (TYPESET)));
  end HEAD;

        ------------------------------------------------------------------------

  procedure POP (TYPESET : in out TYPESET_TYPE; TYPEINTERP : out TYPEINTERP_TYPE) is
    TREE_TYPEINTERP : TREE;
  begin
	      -- (NOTE.  VERDIX DOES NOT ACCEPT CONVERSION ON OUT PARAMETER)
	      --POP(SEQ_TYPE(TYPESET), TREE(TYPEINTERP));
    POP (SEQ_TYPE (TYPESET), TREE_TYPEINTERP);
    TYPEINTERP := TYPEINTERP_TYPE'(T => TREE_TYPEINTERP);
  end POP;

        ------------------------------------------------------------------------

  procedure ADD_TO_DEFSET (DEFSET : in out DEFSET_TYPE; DEFINTERP : DEFINTERP_TYPE) is
    DEFLIST : SEQ_TYPE := SEQ_TYPE (DEFSET);
  begin
    DEFLIST := APPEND (DEFLIST, DEFINTERP.T);
```

### ADD_INFO (DEFINTERP)

**Ancre**

```ada
    end MAKE_TYPEINTERP;

    function ADD_INFO (TYPETREE : TREE; EXTRALIST : SEQ_TYPE) return TREE is
		    -- THERE ARE TWO INTERPRETATIONS WITH SAME RESULT TYPE
		    -- CHECK FOR COMPATIBILITY OF IMPLICIT CONVERSIONS

```

**Bloc à remplacer**

```ada
      TYPE_SPEC	: constant TREE := GET_TYPE (TYPEINTERP_TYPE (TYPETREE));
```

**Bloc à insérer à la place**

```ada
      TYPE_SPEC	: constant TREE := GET_TYPE (TYPEINTERP_TYPE'(T => TYPETREE));
```

### ADD_INFO (TYPEINTERP)

**Ancre**

```ada

			  -- RETURN INTERPRETATION WITH NO CONVERSIONS
        return TYPE_SPEC;
      end if;

		    -- IF NO IMPLICIT CONVERSIONS FOR OLD INTERPRETATION
```

**Bloc à remplacer**

```ada
      OLD_EXTRALIST := SEQ_TYPE (GET_EXTRAINFO (TYPEINTERP_TYPE (TYPETREE)));
```

**Bloc à insérer à la place**

```ada
      OLD_EXTRALIST := SEQ_TYPE (GET_EXTRAINFO (TYPEINTERP_TYPE'(T => TYPETREE)));
```

### INSERT_TYPE

**Ancre**

```ada
      NEW_TAIL : SEQ_TYPE;
    begin
      if IS_EMPTY (TYPELIST) then
        return SINGLETON (MAKE_TYPEINTERP (TYPE_SPEC, EXTRALIST));
      else
        OLD_HEAD := HEAD (TYPELIST);
```

**Bloc à remplacer**

```ada
        OLD_TYPE := GET_TYPE (TYPEINTERP_TYPE (OLD_HEAD));
```

**Bloc à insérer à la place**

```ada
        OLD_TYPE := GET_TYPE (TYPEINTERP_TYPE'(T => OLD_HEAD));
```

### IS_UNIVERSAL_FIRST_PARAM

**Ancre**

```ada
	return;

				-- ELSE IF THIS INTERPRETATION HAS UNIVERSAL PARAMETERS
        elsif IS_UNIVERSAL_FIRST_PARAM (DEF) then

				-- REMEMBER IF CONVERSIONS REQUIRED FOR PARAMETERS
```

**Bloc à remplacer**

```ada
	IS_CONVERSION_REQUIRED := TREE (DEFINTERP).TY = DN_IMPLICIT_CONV;
```

**Bloc à insérer à la place**

```ada
	IS_CONVERSION_REQUIRED := DEFINTERP.T.TY = DN_IMPLICIT_CONV;
```

### ADD_EXTRAINFO (DEFINTERP)

**Ancre**

```ada
    if IS_EMPTY (SEQ_TYPE (NEW_EXTRAINFO)) then
      null;
    else
      NEW_DEFINTERP := MAKE (DN_IMPLICIT_CONV);
      D (XD_ITEM, NEW_DEFINTERP, GET_DEF (DEFINTERP));
      LIST (NEW_DEFINTERP, SEQ_TYPE (NEW_EXTRAINFO));
```

**Bloc à remplacer**

```ada
      DEFINTERP := DEFINTERP_TYPE (NEW_DEFINTERP);
```

**Bloc à insérer à la place**

```ada
      DEFINTERP := DEFINTERP_TYPE'(T => NEW_DEFINTERP);
```

### ADD_EXTRAINFO (TYPEINTERP)

**Ancre**

```ada
    if IS_EMPTY (SEQ_TYPE (NEW_EXTRAINFO)) then
      null;
    else
      NEW_TYPEINTERP := MAKE (DN_IMPLICIT_CONV);
      D (XD_ITEM, NEW_TYPEINTERP, GET_TYPE (TYPEINTERP));
      LIST (NEW_TYPEINTERP, SEQ_TYPE (NEW_EXTRAINFO));
```

**Bloc à remplacer**

```ada
      TYPEINTERP := TYPEINTERP_TYPE (NEW_TYPEINTERP);
```

**Bloc à insérer à la place**

```ada
      TYPEINTERP := TYPEINTERP_TYPE'(T => NEW_TYPEINTERP);
```

### INSERT (DEFSET, TYPESET)

**Ancre**

```ada
    end loop;
    return False;
  end IS_MEMBER;

  function INSERT (DEFSET : DEFSET_TYPE; DEFINTERP : DEFINTERP_TYPE) return DEFSET_TYPE is
  begin
```

**Bloc à remplacer**

```ada
    return DEFSET_TYPE (INSERT (SEQ_TYPE (DEFSET), TREE (DEFINTERP)));
  end INSERT;

  function INSERT (TYPESET : TYPESET_TYPE; TYPEINTERP : TYPEINTERP_TYPE) return TYPESET_TYPE is
  begin
    return TYPESET_TYPE (INSERT (SEQ_TYPE (TYPESET), TREE (TYPEINTERP)));
```

**Bloc à insérer à la place**

```ada
    return DEFSET_TYPE (INSERT (SEQ_TYPE (DEFSET), DEFINTERP.T));
  end INSERT;

  function INSERT (TYPESET : TYPESET_TYPE; TYPEINTERP : TYPEINTERP_TYPE) return TYPESET_TYPE is
  begin
    return TYPESET_TYPE (INSERT (SEQ_TYPE (TYPESET), TYPEINTERP.T));
```


## `idl-sem_phase-stm_walk.adb`

### WALK_STM, DN_RETURN (résultat en erreur)

**Ancre**

```ada
	if EXP /= TREE_VOID then

				        -- $$$$ CHECK THAT IT IS WITHIN A FUNCTION

				        -- RESOLVE THE EXPRESSION
	  EVAL_EXP_TYPES (EXP, TYPESET);
```

**Bloc à remplacer**

```ada
	  REQUIRE_TYPE (H.RETURN_TYPE, EXP, TYPESET);
```

**Bloc à insérer à la place**

```ada
	  if H.RETURN_TYPE = TREE_FALSE then							--| LOT 101 : TYPE DU RESULTAT EN ERREUR
	    REQUIRE_UNIQUE_TYPE (EXP, TYPESET);
	  else
	    REQUIRE_TYPE (H.RETURN_TYPE, EXP, TYPESET);
	  end if;
```

### WALK_STM, DN_ACCEPT (masquage dans la partie formelle)

**Ancre**

```ada
	end loop;

	H.REGION_DEF   := UNIT_DEF;
	TEMP_ENTRY_DEF := MAKE_DEF_FOR_ID (MAKE_ENTRY_ID (LX_SYMREP => D (LX_SYMREP, DESIGNATOR)), H);
	ENTER_REGION (TEMP_ENTRY_DEF, H, S);
				--WALK_ITEM_S(PARAM_S, H);
```

**Bloc à remplacer**

```ada
	FINISH_PARAM_S (PARAM_S, H);
```

**Bloc à insérer à la place**

```ada
	declare										--| LOT 101 : DANS LA PARTIE FORMELLE D'UN
	  SAUVE : constant TREE := VIS_UTIL.DESIGNATEUR_MASQUE;					--| ACCEPT, LES HOMONYMES DE L'ENTREE SONT
	begin										--| CACHES (LRM 8.3(16) ; b95069c/d)
	  if DESIGNATOR.PT = P and then A_ATTRIBUT (LX_SYMREP, DESIGNATOR) then
	    VIS_UTIL.DESIGNATEUR_MASQUE := D (LX_SYMREP, DESIGNATOR);
	  end if;
	  FINISH_PARAM_S (PARAM_S, H);
	  VIS_UTIL.DESIGNATEUR_MASQUE := SAUVE;
	end;
```


## `idl-sem_phase-vis_util.adb`

### EST_MASQUE, CONTROLER_FORMEL

**Ancre**

```ada


  procedure REDUCE_NAME_TYPES (DEFSET : in out DEFSET_TYPE; TYPESET : out TYPESET_TYPE);

  procedure FIND_SELECTED_DEFS (NAME_TYPESET : in out TYPESET_TYPE; DESIGNATOR : TREE; DEFSET : out DEFSET_TYPE);

```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 101 : DANS LA SPECIFICATION D'UN SOUS-PROGRAMME, D'UNE ENTREE, OU DANS UNE INSTANCIATION DE
      --|	SOUS-PROGRAMME, TOUTE DECLARATION DE MEME DESIGNATEUR EST CACHEE, DIRECTEMENT ET PAR SELECTION
      --|	(LRM 8.3(16) ; b83012a/b/c).  ID : IDENTIFICATEUR EMPLOYE (LES SYMBOLES D'OPERATEUR NE SONT PAS
      --|	CONCERNES ICI).  VRAI APRES AVOIR SIGNALE L'ERREUR.
  function EST_MASQUE (ID : TREE) return BOOLEAN is
    SYMBOLE	: TREE;
  begin
    if DESIGNATEUR_MASQUE = TREE_VOID or else DESIGNATEUR_MASQUE.PT /= P or else ID.PT /= P
      or else ( ID.TY /= DN_USED_OBJECT_ID and then ID.TY /= DN_USED_NAME_ID )
    then
      return FALSE;
    end if;
    SYMBOLE := D (LX_SYMREP, ID);
    if SYMBOLE.PT = P and then ( SYMBOLE = DESIGNATEUR_MASQUE or else PRINT_NAME (SYMBOLE) = PRINT_NAME (DESIGNATEUR_MASQUE) ) then
      ERROR (D (LX_SRCPOS, ID), "DECLARATION HIDDEN WITHIN THE SPECIFICATION OF ITS HOMONYM - " & PRINT_NAME (SYMBOLE));
      return TRUE;
    end if;
    return FALSE;
  end EST_MASQUE;

```

### FIND_DIRECT_VISIBILITY (masquage)

**Ancre**

```ada
        raise Program_Error;
    end case;
  end FIND_VISIBILITY;


		----------------------
```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 101 : DANS UNE PARTIE FORMELLE (PARAMETRES D'UN SOUS-PROGRAMME OU D'UNE ENTREE, DISCRIMINANTS),
      --|	LE NOM D'UN FORMEL DE CETTE MEME PARTIE EST INTERDIT DANS LES EXPRESSIONS PAR DEFAUT
      --|	(LRM 6.1(5), 3.7.1(4) ; b95068a).  DEF : DEFINITION UNIQUE TROUVEE POUR ID.
  procedure CONTROLER_FORMEL (ID, DEF : TREE) is
    CIBLE	: TREE;
    DECLS	: SEQ_TYPE;
    DECL	: TREE;
    NOMS	: SEQ_TYPE;
    NOM	: TREE;
  begin
    if PARTIE_FORMELLE = TREE_VOID or else DEF.PT /= P then
      return;
    end if;
    CIBLE := D (XD_SOURCE_NAME, DEF);
    if CIBLE.PT /= P or else not ( CIBLE.TY in CLASS_PARAM_NAME or else CIBLE.TY = DN_DISCRIMINANT_ID ) then
      return;
    end if;
    DECLS := LIST (PARTIE_FORMELLE);
    while not IS_EMPTY (DECLS) loop
      POP (DECLS, DECL);
      if DECL.PT = P and then A_ATTRIBUT (AS_SOURCE_NAME_S, DECL) then
        NOMS := LIST (D (AS_SOURCE_NAME_S, DECL));
        while not IS_EMPTY (NOMS) loop
	POP (NOMS, NOM);
	if NOM = CIBLE then
	  ERROR (D (LX_SRCPOS, ID), "FORMAL NAME NOT ALLOWED IN A DEFAULT EXPRESSION OF ITS OWN FORMAL PART - " & PRINT_NAME (D (LX_SYMREP, ID)));
	  return;
	end if;
        end loop;
      end if;
    end loop;
  end CONTROLER_FORMEL;

```

### FIND_DIRECT_VISIBILITY (formel dans une valeur par défaut)

**Ancre**

```ada

    DEFLIST_1, DEFLIST_2 : SEQ_TYPE;
    DEF_1, DEF_2	     : TREE;

    NEW_DEFSET : DEFSET_TYPE := EMPTY_DEFSET;
  begin
```

**Bloc à insérer après l'ancre**

```ada
    if EST_MASQUE (ID) then								--| LOT 101 (LRM 8.3(16))
      DEFSET := EMPTY_DEFSET;
      return;
    end if;
```

### FIND_DIRECT_VISIBILITY (fin)

**Ancre**

```ada

				-- ELSE -- SINCE IT IS FULLY DECLARED AND NOT IN ERROR
        else

				-- THIS IS THE CORRECT DEF
	ADD_TO_DEFSET( NEW_DEFSET, NEST_UNIQUE );
```

**Bloc à insérer après l'ancre**

```ada
	CONTROLER_FORMEL( ID, NEST_UNIQUE );							--| LOT 101 (LRM 6.1(5))
```

### FIND_SELECTED_VISIBILITY (masquage)

**Ancre**

```ada
    NAME_DEFINTERP : DEFINTERP_TYPE;
    NAME_DEF       : TREE	    := TREE_VOID;
    NAME_TYPESET   : TYPESET_TYPE := EMPTY_TYPESET;

    TEMP_LIST : SEQ_TYPE;
    TEMP	    : TREE;
```

**Bloc à remplacer**

```ada
  begin
	      -- IF DESIGNATOR IS A STRING, MAKE IT A USED_OP
    if DESIGNATOR.TY = DN_STRING_LITERAL then
      DESIGNATOR := MAKE_USED_OP_FROM_STRING (DESIGNATOR);
      D (AS_DESIGNATOR, SELECTED, DESIGNATOR);
    end if;
```

**Bloc à insérer à la place**

```ada
    MASQUE    : BOOLEAN;									--| LOT 101 (LRM 8.3(16))
  begin
	      -- IF DESIGNATOR IS A STRING, MAKE IT A USED_OP
    if DESIGNATOR.TY = DN_STRING_LITERAL then
      DESIGNATOR := MAKE_USED_OP_FROM_STRING (DESIGNATOR);
      D (AS_DESIGNATOR, SELECTED, DESIGNATOR);
    end if;
    MASQUE := EST_MASQUE (DESIGNATOR);
```

### FIND_SELECTED_VISIBILITY (résultat)

**Ancre**

```ada
	end;
        end loop;
      end;
    end if;

	      -- COPY RESULTS TO OUT ARGUMENT AND RETURN
```

**Bloc à remplacer**

```ada
    DEFSET := NEW_DEFSET;
```

**Bloc à insérer à la place**

```ada
    if MASQUE then
      DEFSET := EMPTY_DEFSET;
    else
      DEFSET := NEW_DEFSET;
    end if;
```


## `idl-sem_phase.adb`

### Partie privée : DEFINTERP_TYPE, TYPEINTERP_TYPE

**Ancre**

```ada


  private

    type DEFSET_TYPE	is new SEQ_TYPE;
    type TYPESET_TYPE	is new SEQ_TYPE;
```

**Bloc à remplacer**

```ada
    type DEFINTERP_TYPE	is new TREE;
    type TYPEINTERP_TYPE	is new TREE;
```

**Bloc à insérer à la place**

```ada
    type DEFINTERP_TYPE	is record T : TREE; end record;			--| LOT 101 : PLUS DE DERIVE DE TREE, TYPE
    type TYPEINTERP_TYPE	is record T : TREE; end record;			--| A DISCRIMINANT PAR DEFAUT (LRM 7.4.1)
```

### REQ_UTIL : EXIGER_CONTRAINT

**Ancre**

```ada
    procedure VERIFIER_LECTURES			( E :TREE; ECRITURE :BOOLEAN := FALSE; SITE :TREE := TREE_VOID );	--| LOT 98 (LRM 6.2)
    procedure MARQUER_USAGE_FORMEL		( T :TREE );						--| LOT 99 (LRM 12.3.2)
    procedure CONTROLER_ACTUEL_NON_CONTRAINT	( FS, ACT, SITE :TREE );				--| LOT 99 (LRM 12.3.2)
    procedure RECOPIER_MARQUE			( ORIGINAL, COPIE :TREE );				--| LOT 99 (LRM 12.3.2)
    procedure CONTROLER_OTHERS			( EXP, CONTEXTE :TREE; SANS_CONTEXTE :BOOLEAN := FALSE );	--| LOT 99 (LRM 4.3.2)
    procedure VERIFIER_INCOMPLETS		( DECL_S :TREE; SITE :TREE := TREE_VOID );		--| LOT 100 (LRM 3.8.1)
```

**Bloc à insérer après l'ancre**

```ada
    procedure EXIGER_CONTRAINT			( T, SITE :TREE );					--| LOT 101 (LRM 3.6.1, 3.7.2)
```

### VIS_UTIL : DESIGNATEUR_MASQUE, PARTIE_FORMELLE

**Ancre**

```ada
  --		VIS_UTIL

  --|------------------------------------------------------------------------------------------------
  package VIS_UTIL is
    use SET_UTIL;

```

**Bloc à insérer après l'ancre**

```ada
    DESIGNATEUR_MASQUE	: TREE	:= TREE_VOID;		--| LOT 101 : SYMBOLE DU SOUS-PROGRAMME OU DE L'ENTREE
							--| DONT ON PARCOURT LA SPECIFICATION (LRM 8.3(16))

```

### VIS_UTIL : EST_MASQUE

**Ancre**

```ada
    procedure ADVANCE_PARAM_CURSOR		( CURSOR	   :in out PARAM_CURSOR_TYPE );

        --- $$$$ TEMPORARY $$$$$$$$$$$$$$
    function IS_OVERLOADABLE_HEADER		( HEADER :TREE )			return BOOLEAN;
        -- $$$$$

```

**Bloc à insérer après l'ancre**

```ada
    function  EST_MASQUE			( ID :TREE )		return BOOLEAN;	--| LOT 101 (LRM 8.3(16))
    PARTIE_FORMELLE	: TREE	:= TREE_VOID;		--| LOT 101 : PARTIE FORMELLE (PARAM_S OU DSCRMT_DECL_S) EN
						--| COURS D'ANALYSE : SES NOMS SONT INTERDITS DANS SES
						--| EXPRESSIONS PAR DEFAUT (LRM 6.1(5), 3.7.1(4), 9.5)
```


## `aggchk1.ada`

### AGGCHK1 (constante)

**Ancre**

```ada
     VR : ATR;
     COMPTE : INTEGER := 0;
BEGIN
     TEST ("AGGCHK1", "AGREGATS DE RECORDS : SOUS-TYPES DES COMPOSANTS ET CONTRAINTES (LRM 4.3, 4.3.1)");
     BEGIN VB := NEW TB'(A => IDENT_INT (0), R => 1); FAILED ("DISCRIMINANT 0"); EXCEPTION WHEN CONSTRAINT_ERROR => COMPTE := COMPTE + 1; END;
     BEGIN VB := NEW TB'(A => 8, R => 1); FAILED ("DISCRIMINANT 8"); EXCEPTION WHEN CONSTRAINT_ERROR => COMPTE := COMPTE + 1; END;
```

**Bloc à remplacer**

```ada
     BEGIN DECLARE X : TB := (A => IDENT_INT (0), R => 1); BEGIN FAILED ("OBJET"); END; EXCEPTION WHEN CONSTRAINT_ERROR => COMPTE := COMPTE + 1; END;
```

**Bloc à insérer à la place**

```ada
     BEGIN DECLARE X : CONSTANT TB := (A => IDENT_INT (0), R => 1); BEGIN FAILED ("OBJET"); END; EXCEPTION WHEN CONSTRAINT_ERROR => COMPTE := COMPTE + 1; END;
```


## `attr62.ada`

### ATTR62 (constantes)

**Ancre**

```ada
     USE P;
     SUBTYPE COMPOSANT IS LP;
     TYPE M IS ARRAY (INTEGER RANGE <>, INTEGER RANGE <>) OF INTEGER;
     TYPE NM IS NEW M;
     X  : R;
     M1 : M (2 .. 3, 5 .. 6) := ((1, 2), (3, 4));
```

**Bloc à remplacer**

```ada
     M2 : M := M1;
     M3 : NM := NM (M1);
```

**Bloc à insérer à la place**

```ada
     M2 : CONSTANT M := M1;
     M3 : CONSTANT NM := NM (M1);
```


## `bornes1.ada`

### BORNES1, P (STRING (1 .. 3))

**Ancre**

```ada
     S11 : STRING (4 .. 6) := T5 (IDENT_INT (2) .. 4);
     A1 : ARR (5 .. 7) := (1, 2, 3);
     B1 : ARR (IDENT_INT (11) .. 13) := A1;
     N : INTEGER := 0;
     FUNCTION F (L : INTEGER) RETURN STRING IS BEGIN RETURN T5 (1 .. L); END F;
     PROCEDURE P IS
```

**Bloc à remplacer**

```ada
          S : STRING := "ABC";
```

**Bloc à insérer à la place**

```ada
          S : STRING (1 .. 3) := "ABC";
```


## `legal101.ada`

### LEGAL101 (nouveau)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
-- LEGAL101 : lot 101.
--   Programme legal que les controles ajoutes au lot 101 doivent accepter,
--   et qui exerce les corrections du lot :
--   sous-types non contraints (LRM 3.6.1, 3.7.2) : variable d'un type a
--   discriminants par defaut, constante d'un tableau non contraint ;
--   formels generiques (12.1) : prive a discriminants, tableau contraint
--   indexe par une marque de type, objet IN d'un type non limite ;
--   visibilite (8.3) : homonymes visibles hors de la specification d'un
--   sous-programme, d'une entree, d'une instanciation ; formels d'une partie
--   formelle nommes ailleurs (selection, choix d'agregat, association) ;
--   types prives (7.4.1) : completes dans la partie privee, par un type
--   contraint ; expanseur : P'CONSTRAINED d'un formel prive instancie par un
--   article a discriminant par defaut (FALSE), RETURN A (1) d'un formel
--   tableau contraint a composant formel.
WITH REPORT; USE REPORT;
PROCEDURE LEGAL101 IS

     TYPE TAB IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     SUBTYPE TAB3 IS TAB (1 .. 3);
     SUBTYPE I2 IS INTEGER RANGE 1 .. 2;
     TYPE ATAB IS ARRAY (I2) OF TAB3;
     TYPE DREC (D : INTEGER := 1) IS
          RECORD
               C : INTEGER := 0;
          END RECORD;
     SUBTYPE CREC IS DREC (2);

     V : DREC;                                    -- DISCRIMINANT PAR DEFAUT
     K : CONSTANT TAB := (4, 5, 6);               -- CONSTANTE NON CONTRAINTE
     W : DREC (3);

     TYPE T IS
          RECORD
               T : INTEGER;
          END RECORD;
     T_VAR : T := (T => 1);

     FUNCTION FUN (T : INTEGER) RETURN INTEGER IS
     BEGIN
          RETURN T + 1;
     END FUN;

     PROCEDURE E6 (T : INTEGER;
                   X : LEGAL101.T := (T => 3);
                   Y : INTEGER := T_VAR.T;
                   Z : INTEGER := FUN (T => 3)) IS
     BEGIN
          IF X.T /= 3 OR Y /= 1 OR Z /= 4 OR T /= 9 THEN
               FAILED ("PARTIE FORMELLE");
          END IF;
     END E6;

     PACKAGE PRIV IS
          TYPE P1 IS PRIVATE;
          TYPE P2 IS LIMITED PRIVATE;
          TYPE P3 (D : INTEGER := 2) IS PRIVATE;
          FUNCTION VAL (X : P1) RETURN INTEGER;
          FUNCTION MK RETURN P1;
     PRIVATE
          TYPE P1 IS NEW TAB3;                    -- DERIVE CONTRAINT
          TYPE P2 IS ARRAY (I2) OF INTEGER;
          TYPE P3 (D : INTEGER := 2) IS
               RECORD
                    C : INTEGER := 7;
               END RECORD;
     END PRIV;

     PACKAGE BODY PRIV IS
          FUNCTION VAL (X : P1) RETURN INTEGER IS
          BEGIN
               RETURN X'LAST;
          END VAL;
          FUNCTION MK RETURN P1 IS
               R : P1 := (OTHERS => 0);
          BEGIN
               RETURN R;
          END MK;
     END PRIV;

     GENERIC
          TYPE PD (D : INTEGER) IS PRIVATE;
          TYPE E IS PRIVATE;
          TYPE FT IS ARRAY (I2) OF E;
          V0 : E;
     PACKAGE GFORM IS
          FUNCTION PREMIER (A : FT) RETURN E;
          X : E := V0;
     END GFORM;

     PACKAGE BODY GFORM IS
          FUNCTION PREMIER (A : FT) RETURN E IS
          BEGIN
               RETURN A (1);
          END PREMIER;
     END GFORM;

     GENERIC
          TYPE PT IS PRIVATE;
     FUNCTION CST RETURN BOOLEAN;

     FUNCTION CST RETURN BOOLEAN IS
     BEGIN
          RETURN PT'CONSTRAINED;
     END CST;

     PACKAGE G1 IS NEW GFORM (DREC, TAB3, ATAB, (7, 8, 9));
     FUNCTION C1 IS NEW CST (CREC);
     FUNCTION C2 IS NEW CST (DREC);
     FUNCTION C3 IS NEW CST (INTEGER);

     PACKAGE HOM IS
          TYPE R IS
               RECORD
                    HP : INTEGER;
               END RECORD;
          HF : INTEGER := 5;
          RV : CONSTANT R := (HP => 2);
     END HOM;

     PROCEDURE HP (I : INTEGER) IS                -- HOM.HP N'EST PAS EN CAUSE
     BEGIN
          NULL;
     END HP;

     FUNCTION HF (I : INTEGER := HOM.RV.HP) RETURN INTEGER IS
     BEGIN
          RETURN I + HOM.HF;                      -- HORS DE LA SPECIFICATION
     END HF;

BEGIN
     TEST ("LEGAL101", "SOUS-TYPES NON CONTRAINTS, FORMELS GENERIQUES, " &
                       "VISIBILITE, TYPES PRIVES (LOT 101)");

     V := (D => 4, C => 1);
     IF V.D /= 4 OR K'LAST - K'FIRST /= 2 OR W.D /= 3 THEN
          FAILED ("OBJETS");
     END IF;

     E6 (9);

     IF PRIV.VAL (PRIV.MK) /= 3 THEN
          FAILED ("PRIVE COMPLETE PAR UN DERIVE CONTRAINT");
     END IF;

     IF G1.PREMIER (((1, 2, 3), (4, 5, 6))) /= (1, 2, 3) OR G1.X (2) /= 8 THEN
          FAILED ("FORMEL TABLEAU CONTRAINT");
     END IF;

     IF NOT C1 THEN FAILED ("CREC'CONSTRAINED"); END IF;
     IF C2 THEN FAILED ("DREC'CONSTRAINED"); END IF;
     IF NOT C3 THEN FAILED ("INTEGER'CONSTRAINED"); END IF;

     HP (1);
     IF HF /= 7 THEN
          FAILED ("HOMONYMES");
     END IF;

     RESULT;
END LEGAL101;
```


## `legal99.ada`

### LEGAL99 (SUBTYPE I2)

**Ancre**

```ada
     TYPE TAB IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     SUBTYPE TAB3 IS TAB (1 .. 3);
     TYPE COULEUR IS (ROUGE, VERT, BLEU);
     TYPE PARCOUL IS ARRAY (COULEUR) OF INTEGER;
     TYPE ATAB IS ACCESS TAB;
     TYPE ATAB3 IS ACCESS TAB3;
```

**Bloc à remplacer**

```ada
     TYPE ACREC IS ARRAY (1 .. 2) OF CREC;
```

**Bloc à insérer à la place**

```ada
     SUBTYPE I2 IS INTEGER RANGE 1 .. 2;
     TYPE ACREC IS ARRAY (I2) OF CREC;
```

### CORRESPOND (FT IS ARRAY (I2))

**Ancre**

```ada
               Y : TI;
          END INTERNE;
     END EXTERNE;

     GENERIC
          TYPE E IS PRIVATE;
```

**Bloc à remplacer**

```ada
          TYPE FT IS ARRAY (1 .. 2) OF E;
```

**Bloc à insérer à la place**

```ada
          TYPE FT IS ARRAY (I2) OF E;
```


## `recdyn2.ada`

### RECDYN2 (constante)

**Ancre**

```ada
     IF Y.P.S /= "YZ" THEN FAILED ("Y.P.S"); END IF;
     IF Z.Q /= 0 THEN FAILED ("Z : AUTRE VARIANTE"); END IF;
     IF U.D /= 3 OR U.V /= 4 THEN FAILED ("U : DERIVE STATIQUE"); END IF;
     W.S := "ABCD";
     IF W.D /= 4 OR W.S /= "ABCD" THEN FAILED ("W : DERIVE DYNAMIQUE"); END IF;
     DECLARE
```

**Bloc à remplacer**

```ada
          M : DEF := MK (IDENT_INT (4));
```

**Bloc à insérer à la place**

```ada
          M : CONSTANT DEF := MK (IDENT_INT (4));
```

