# Lot 100 : accès et incomplets (3.8, 3.8.1), dérivés (3.4), vues privées des attributs ; défauts d'instance de l'expanseur

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-expressions-allocateurs.adb`

### QUALIFIED_ALLOCATOR : NEW T'(X), T sous-type record contraint

**Ancre**

```ada
      CODE_EXP( D( AS_EXP, QUALIFIED ) );
      CODE_RANGE_CHECK( D( SM_EXP_TYPE, QUALIFIED ) );
      CODE_RANGE_CHECK( D( SM_DESIG_TYPE, FULL_TYPE_VIEW( D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) ) ) );	-- LRM 4.8 : et le sous-type DESIGNE
      PUT_LINE( tab & "S" & OPER_SIZ_CHAR( DESIG_TYPE ) );

    elsif  D( AS_EXP, QUALIFIED ).TY /= DN_VOID
```

**Bloc à remplacer**

```ada
      and then  ( DESIG_TYPE.TY = DN_RECORD  or else  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY )
    then
			--| new T'( objet ), T composite statique : copie du bloc.  Record :
			--| .size octets ; tableau contraint : SIZ du sous-type.  Sous-type
			--| record contraint : discriminants de la source controles (4.7).
      PUT_LINE( tab & "DUP" );									-- @DST
      if  DESIG_TYPE.TY = DN_RECORD  then
        PUT( tab & "LI" & tab );
        REGIONS_PATH( DESIG_NAME );
        PUT_LINE( DESIG_STR & ".size" );
```

**Bloc à insérer à la place**

```ada
      and then  ( DESIG_TYPE.TY = DN_RECORD  or else  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY
	        or else  DESIG_TYPE.TY = DN_CONSTRAINED_RECORD )						--| lot 100 : sous-type record contraint
    then
			--| new T'( objet ), T composite statique : copie du bloc.  Record :
			--| .size octets ; tableau contraint : SIZ du sous-type.  Sous-type
			--| record contraint : discriminants de la source controles (4.7).
      PUT_LINE( tab & "DUP" );									-- @DST
      if  DESIG_TYPE.TY = DN_RECORD  then
        PUT( tab & "LI" & tab );
        REGIONS_PATH( DESIG_NAME );
        PUT_LINE( DESIG_STR & ".size" );
      elsif  DESIG_TYPE.TY = DN_CONSTRAINED_RECORD  then						--| lot 100 : statique (le dynamique
        declare											--| est traite plus haut) : taille
	BASE_REC	: constant TREE	:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, DESIG_TYPE ) );		--| du record de base
        begin
	PUT( tab & "LI" & tab );
	REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".size" );
        end;
```


## `expander-instructions.adb`

### CODE_RETURN : composant d'un sous-type tableau contraint (doublet anonyme)

**Ancre**

```ada
	    elsif  EXP.TY = DN_INDEXED  or else  EXP.TY = DN_SELECTED  or else  EXP.TY = DN_ALL  then
			--| Vague 2 (n 112, dette AUDITS) : la mecanique ci-dessous
			--| suppose @doublet_src ; une reference de composant (return
			--| TAB2D(I)) laisse @data nue -- trou jamais exerce, refus
			--| bruyant pose.  Remede le jour du temoin : doublet anonyme
			--| a la WRAP_COMPOSITE_ACTUAL_DOUBLET (use__info du type).
```

**Bloc à remplacer**

```ada
	      CODI.TROU( "CODE_RETURN tableau : source reference de composant (@data)", EXP );
```

**Bloc à insérer à la place**

```ada
	      declare										--| lot 100 : composant d'un sous-type
	        COMP_TYPE	: constant TREE	:= CODI.FULL_TYPE_VIEW( EXPR_TYPE );			--| tableau contraint nomme : @data nue,
	      begin										--| doublet anonyme { @data, use__info
	        if  COMP_TYPE.TY = DN_CONSTRAINED_ARRAY  and then  EXP.TY /= DN_ALL			--| du sous-type } (meme motif que
		and then  D( XD_SOURCE_NAME, COMP_TYPE ).TY in CLASS_TYPE_NAME			--| WRAP_COMPOSITE_ACTUAL_DOUBLET)
	        then
		declare
		  ANON	:constant STRING	:= "RET_DBL_" & NEW_LABEL;
		begin
		  EXPRESSIONS.CODE_EXP( EXP );							-- @data
		  PUT_LINE( "VAR" & tab & ANON & "_disp, q" );
		  PUT_LINE( "VAR" & tab & ANON & "__u,   q" );
		  PUT_LINE( tab & "SA  " & SRC_LVL_STR & ", " & ANON & "_disp" );
		  PUT( tab & "LA  " & IMAGE( DI( CD_LEVEL, COMP_TYPE ) ) & ", " );
		  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, COMP_TYPE ) );
		  PUT_LINE( CODI.TYPE_INFO_STR( COMP_TYPE ) & ".use__info" );
		  PUT_LINE( tab & "SA  " & SRC_LVL_STR & ", " & ANON & "__u" );
		  PUT_LINE( tab & "LVA " & SRC_LVL_STR & ", " & ANON & "_disp" );		-- @doublet
		end;
	        else
		CODI.TROU( "CODE_RETURN tableau : source reference de composant (@data)", EXP );
	        end if;
	      end;
```


## `idl-sem_phase-aggreso.adb`

### GET_SUBTYPE_OF_ID : formel privé sans type complet

**Ancre**

```ada

        -- $$$$ SHOULDN'T BE HERE
  function GET_SUBTYPE_OF_ID (ID : TREE) return TREE is
	      -- GETS SUBTYPE CORRESPONDING TO COMPONENT ID
    RESULT : TREE := D (SM_OBJ_TYPE, ID);
  begin
```

**Bloc à remplacer**

```ada
    if RESULT.TY in DN_PRIVATE .. DN_L_PRIVATE then
      RESULT := D (SM_TYPE_SPEC, RESULT);
```

**Bloc à insérer à la place**

```ada
    if RESULT.TY in DN_PRIVATE .. DN_L_PRIVATE and then D (SM_TYPE_SPEC, RESULT) /= TREE_VOID then	--| LOT 100 : FORMEL PRIVE,
      RESULT := D (SM_TYPE_SPEC, RESULT);							--| SANS TYPE COMPLET (genrec)
```


## `idl-sem_phase-att_walk.adb`

### TYPE_PRIVE

**Ancre**

```ada
    else
      return TYPE_SPEC;
    end if;
  end GET_SUBSTRUCT;

        -- $$$$ SHOULD NOT BE HERE
```

**Bloc à insérer après l'ancre**

```ada
  function TYPE_PRIVE (T : TREE) return Boolean is					--| LOT 100 : TYPE DECLARE PRIVE (OU
    B	: TREE;										--| FORMEL PRIVE, OU QUI EN DERIVE)
  begin
    if T = TREE_VOID or else T.PT /= P or else T.TY not in CLASS_TYPE_SPEC then
      return True;
    end if;
    if GET_BASE_STRUCT (T).TY in CLASS_PRIVATE_SPEC then
      return True;
    end if;
    B := GET_BASE_TYPE (T);
    return B.PT = P and then A_ATTRIBUT (XD_SOURCE_NAME, B) and then D (XD_SOURCE_NAME, B).PT = P
      and then D (XD_SOURCE_NAME, B).TY in DN_PRIVATE_TYPE_ID .. DN_L_PRIVATE_TYPE_ID;
  end TYPE_PRIVE;

```

### CONSTRAINED : préfixe type, type privé seulement (LRM 7.4.2)

**Ancre**

```ada
        if PREFIX_ID = TREE_VOID and then PREFIX_TYPE.PT = P and then GET_BASE_STRUCT (PREFIX_TYPE).TY = DN_ACCESS then
	PREFIX_ERROR := True;						--| LOT 98 : PAS DE DEREFERENCEMENT IMPLICITE (LRM 3.7.4, 4.1)
        elsif (PREFIX_ID = TREE_VOID and then (GET_APPROPRIATE_BASE (PREFIX_TYPE).TY = DN_RECORD or else GET_APPROPRIATE_BASE (PREFIX_TYPE).TY in CLASS_PRIVATE_SPEC)
	     and then not IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, GET_APPROPRIATE_BASE (PREFIX_TYPE)))))
         or else (PREFIX_ID.TY in CLASS_TYPE_NAME
				        --AND THEN IS_NONLIMITED_TYPE(D ( SM_TYPE_SPEC,PREFIX_ID))
```

**Bloc à remplacer**

```ada
	and then IS_PRIVATE_TYPE (D (SM_TYPE_SPEC, PREFIX_ID)))
```

**Bloc à insérer à la place**

```ada
	and then IS_PRIVATE_TYPE (D (SM_TYPE_SPEC, PREFIX_ID))
	and then TYPE_PRIVE (D (SM_TYPE_SPEC, PREFIX_ID)))					--| LOT 100 : TYPE PRIVE SEULEMENT (LRM 7.4.2)
```

### FIRST, LAST, LENGTH, RANGE : vue privée, type accès en préfixe (LRM 7.4.2, 3.8)

**Ancre**

```ada
      when FIRST | LAST | RANGE_X | LENGTH =>
        declare
	INDEX	       : TREE := TREE_VOID;
	INDEX_LIST       : SEQ_TYPE;
	PREFIX_SUBSTRUCT : TREE := PREFIX_TYPE;
        begin
```

**Bloc à remplacer**

```ada
	if PREFIX_SUBSTRUCT.TY in DN_PRIVATE .. DN_L_PRIVATE then
	  PREFIX_SUBSTRUCT := D (SM_TYPE_SPEC, PREFIX_SUBSTRUCT);
	elsif PREFIX_SUBSTRUCT.TY = DN_INCOMPLETE then
	  PREFIX_SUBSTRUCT := D (XD_FULL_TYPE_SPEC, PREFIX_SUBSTRUCT);
	end if;
	if PREFIX_SUBSTRUCT.TY = DN_ACCESS or else PREFIX_SUBSTRUCT.TY = DN_CONSTRAINED_ACCESS then
```

**Bloc à insérer à la place**

```ada
	if PREFIX_TYPE.PT = P and then PREFIX_TYPE.TY in CLASS_TYPE_SPEC					--| LOT 100 : VUE PRIVEE DU PREFIXE
	  and then GET_BASE_STRUCT (PREFIX_TYPE).TY in CLASS_PRIVATE_SPEC					--| (LRM 7.4.2 ; b34009b)
	then
	  ERROR (D (LX_SRCPOS, ATTRIBUTE_NODE), "ATTRIBUTE NOT AVAILABLE FOR A PRIVATE TYPE");
	end if;
	if PREFIX_SUBSTRUCT.TY in DN_PRIVATE .. DN_L_PRIVATE then
	  PREFIX_SUBSTRUCT := D (SM_TYPE_SPEC, PREFIX_SUBSTRUCT);
	elsif PREFIX_SUBSTRUCT.TY = DN_INCOMPLETE then
	  PREFIX_SUBSTRUCT := D (XD_FULL_TYPE_SPEC, PREFIX_SUBSTRUCT);
	end if;
	if PREFIX_SUBSTRUCT.TY = DN_ACCESS or else PREFIX_SUBSTRUCT.TY = DN_CONSTRAINED_ACCESS then
	  if PREFIX_ID /= TREE_VOID and then PREFIX_ID.PT = P and then PREFIX_ID.TY in CLASS_TYPE_NAME then	--| LOT 100 : UN TYPE ACCES
	    ERROR (D (LX_SRCPOS, ATTRIBUTE_NODE), "PREFIX OF AN ARRAY ATTRIBUTE CANNOT BE AN ACCESS TYPE");	--| N'EST PAS UN PREFIXE (LRM 3.8, 3.6.2)
	  end if;
```


## `idl-sem_phase-expreso.adb`

### RESOLVE_SUBTYPE_INDICATION : marque déjà contrainte, accès (LRM 3.3.2, 3.8)

**Ancre**

```ada
        else
	ERROR (D (LX_SRCPOS, CONSTRAINT), "FLOAT CONSTRAINT NOT ALLOWED");
				--    D(SM_DERIVED, NEW_TYPE_SPEC, CONST_VOID);
        end if;

      when DN_GENERAL_ASSOC_S =>
```

**Bloc à insérer après l'ancre**

```ada
        declare									--| LOT 100 : MARQUE DEJA CONTRAINTE,
	MARQUE	: TREE	:= TREE_VOID;						--| OU ACCES A UN DESIGNE CONTRAINT
	DESIGNE	: TREE;								--| OU D'ACCES (LRM 3.3.2, 3.8)
        begin
	if NAME_DEFN /= TREE_VOID and then NAME_DEFN.PT = P and then NAME_DEFN.TY in CLASS_TYPE_NAME then
	  MARQUE := D (SM_TYPE_SPEC, NAME_DEFN);
	end if;
	if MARQUE /= TREE_VOID and then MARQUE.PT = P
	  and then ( MARQUE.TY = DN_CONSTRAINED_ARRAY or else MARQUE.TY = DN_CONSTRAINED_RECORD
		   or else MARQUE.TY = DN_CONSTRAINED_ACCESS )
	then
	  ERROR (D (LX_SRCPOS, EXP), "TYPE MARK IS ALREADY CONSTRAINED");
	elsif TYPE_STRUCT.PT = P and then TYPE_STRUCT.TY = DN_ACCESS then
	  DESIGNE := D (SM_DESIG_TYPE, TYPE_STRUCT);
	  if DESIGNE.PT = P and then ( DESIGNE.TY = DN_CONSTRAINED_ARRAY or else DESIGNE.TY = DN_CONSTRAINED_RECORD ) then
	    ERROR (D (LX_SRCPOS, EXP), "DESIGNATED SUBTYPE IS ALREADY CONSTRAINED");
	  elsif DESIGNE.PT = P and then DESIGNE.TY in CLASS_TYPE_SPEC and then GET_BASE_STRUCT (DESIGNE).TY = DN_ACCESS then
	    ERROR (D (LX_SRCPOS, EXP), "INDEX OR DISCRIMINANT CONSTRAINT NOT ALLOWED ON AN ACCESS TO ACCESS TYPE");
	  end if;
	end if;
        end;
```


## `idl-sem_phase-instant.adb`

### VERIFIER_ACTUEL_TYPE : actuel incomplet (LRM 3.8.1)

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
    if INCOMPLET_EN_ATTENTE (ACT) then							--| LOT 100 (LRM 3.8.1 ; b38105b)
      SIGNALER ("INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION");
      return;
    end if;
```


## `idl-sem_phase-nod_walk.adb`

### PARTIES_VISIBLES

**Ancre**

```ada
  use HOM_UNIT;
  use DERIVED; -- REMEMBER_DERIVED_DECL

  EQUAL_SYM     : TREE := TREE_VOID; -- STORESYM("=");
  NOT_EQUAL_SYM : TREE := TREE_VOID; -- STORESYM("/=");

```

**Bloc à insérer après l'ancre**

```ada
  type TABLE_PAQUETAGES	is array (1 .. 100) of TREE;					--| LOT 100 : PAQUETAGES DONT ON PARCOURT
  PARTIES_VISIBLES	: TABLE_PAQUETAGES;							--| LA PARTIE VISIBLE (LRM 3.4)
  NB_PARTIES_VISIBLES	: NATURAL	:= 0;

```

### WALK_HEADER : partie visible empilée, incomplets de la partie visible

**Ancre**

```ada
        declare
	DECL_S1 : constant TREE := D (AS_DECL_S1, NODE);
	DECL_S2 : constant TREE := D (AS_DECL_S2, NODE);
	H       : H_TYPE	    := WALK_HEADER.H;
        begin
	DB (XD_BODY_IS_REQUIRED, NODE, False);
```

**Bloc à remplacer**

```ada
	WALK_ITEM_S (DECL_S1, H);
```

**Bloc à insérer à la place**

```ada
	if NB_PARTIES_VISIBLES < PARTIES_VISIBLES'LAST and then H.REGION_DEF /= TREE_VOID and then H.REGION_DEF.PT = P then
	  NB_PARTIES_VISIBLES := NB_PARTIES_VISIBLES + 1;							--| LOT 100 (LRM 3.4)
	  PARTIES_VISIBLES (NB_PARTIES_VISIBLES) := D (XD_SOURCE_NAME, H.REGION_DEF);
	  WALK_ITEM_S (DECL_S1, H);
	  NB_PARTIES_VISIBLES := NB_PARTIES_VISIBLES - 1;
	else
	  WALK_ITEM_S (DECL_S1, H);
	end if;
	REQ_UTIL.VERIFIER_INCOMPLETS (DECL_S1);							--| LOT 100 (LRM 3.8.1)
```

### VERIFIER_PARENT_DERIVE (LRM 3.4)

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
      --|	LOT 100 : UN TYPE DERIVE (OU NUMERIQUE, DERIVE D'UN TYPE PREDEFINI) DECLARE DANS LA PARTIE
      --|	VISIBLE D'UN PAQUETAGE NE PEUT ETRE LE PARENT D'UN AUTRE TYPE DERIVE DANS CETTE PARTIE VISIBLE,
      --|	PAQUETAGES INTERNES COMPRIS (LRM 3.4(15) ; b34017a/b).
  procedure VERIFIER_PARENT_DERIVE (DECL : TREE; TYPE_SPEC : TREE) is
    BASE, PARENT, ID, REGION	: TREE;
  begin
    if NB_PARTIES_VISIBLES = 0 or else TYPE_SPEC = TREE_VOID or else TYPE_SPEC.PT /= P or else TYPE_SPEC.TY not in CLASS_TYPE_SPEC then
      return;
    end if;
    BASE := GET_BASE_TYPE (TYPE_SPEC);
    if BASE = TREE_VOID or else BASE.PT /= P or else not A_ATTRIBUT (SM_DERIVED, BASE) or else D (SM_DERIVED, BASE) = TREE_VOID then
      return;
    end if;
    PARENT := GET_BASE_TYPE (D (SM_DERIVED, BASE));
    if PARENT = TREE_VOID or else PARENT.PT /= P or else not A_ATTRIBUT (XD_SOURCE_NAME, PARENT) then
      return;
    end if;
    if not ( ( A_ATTRIBUT (SM_DERIVED, PARENT) and then D (SM_DERIVED, PARENT) /= TREE_VOID )
	   or else PARENT.TY = DN_INTEGER or else PARENT.TY = DN_FLOAT or else PARENT.TY = DN_FIXED )
    then
      return;
    end if;
    ID := D (XD_SOURCE_NAME, PARENT);
    if ID.PT /= P or else ID.TY not in CLASS_TYPE_NAME or else not A_ATTRIBUT (XD_REGION, ID) then
      return;
    end if;
    REGION := D (XD_REGION, ID);
    if REGION.PT = P and then REGION.TY = DN_GENERIC_ID and then D (SM_GENERIC_PARAM_S, REGION).PT = P then	--| UN TYPE FORMEL N'EST PAS
      declare											--| DE LA PARTIE VISIBLE
	SEQ	: SEQ_TYPE	:= LIST (D (SM_GENERIC_PARAM_S, REGION));			--| (bc3302b)
	ITEM	: TREE;
      begin
	while not IS_EMPTY (SEQ) loop
	  POP (SEQ, ITEM);
	  if ITEM.PT = P and then ITEM.TY = DN_TYPE_DECL and then D (AS_SOURCE_NAME, ITEM) = ID then
	    return;
	  end if;
	end loop;
      end;
    end if;
    for I in 1 .. NB_PARTIES_VISIBLES loop
      if PARTIES_VISIBLES (I) = REGION then
        ERROR (D (LX_SRCPOS, DECL), "DERIVED TYPE DECLARED IN THIS VISIBLE PART CANNOT BE A PARENT TYPE HERE");
        return;
      end if;
    end loop;
  end VERIFIER_PARENT_DERIVE;

```

### DN_BLOCK_BODY : incomplets de la partie déclarative

**Ancre**

```ada
	STM_S	       : TREE := D (AS_STM_S, NODE);
	ALTERNATIVE_S    : TREE := D (AS_ALTERNATIVE_S, NODE);
	ALTERNATIVE_LIST : SEQ_TYPE;
	ALTERNATIVE      : TREE;
        begin
	WALK_ITEM_S (ITEM_S, H);
```

**Bloc à insérer après l'ancre**

```ada
	REQ_UTIL.VERIFIER_INCOMPLETS (ITEM_S);							--| LOT 100 (LRM 3.8.1)
```

### Déclaration de type dérivé : VERIFIER_PARENT_DERIVE

**Ancre**

```ada
	  TYPE_SPEC := MAKE_INCOMPLETE (SM_DISCRIMINANT_S => NEW_DSCRMT_DECL_S, XD_SOURCE_NAME => SOURCE_NAME);
	  LEAVE_REGION (PRIOR_DEF, S);
	else
	  TYPE_SPEC := EVAL_TYPE_DEF (TYPE_DEF, PRIOR_NAME, H, NEW_DSCRMT_DECL_S);
	  if TYPE_DEF.TY = DN_DERIVED_DEF then
	    REMEMBER_DERIVED_DECL (NODE);
```

**Bloc à insérer après l'ancre**

```ada
	    VERIFIER_PARENT_DERIVE (NODE, TYPE_SPEC);						--| LOT 100 (LRM 3.4)
```

### Corps de paquetage : incomplets de la partie privée

**Ancre**

```ada
	    if SPEC /= TREE_VOID and then A_ATTRIBUT (AS_DECL_S1, SPEC) then		--| LOT 95 : CORPS D'UN AUTRE GENRE (ba1020c)
	      REPROCESS_USE_CLAUSES (D (AS_DECL_S1, SPEC), H);
	      REPROCESS_USE_CLAUSES (D (AS_DECL_S2, SPEC), H);
	    end if;
	  end;
	  WALK_UNIT_DESC (SOURCE_NAME, BODY_NODE, H);
```

**Bloc à insérer après l'ancre**

```ada
	  if D (SM_SPEC, SOURCE_NAME).PT = P and then A_ATTRIBUT (AS_DECL_S2, D (SM_SPEC, SOURCE_NAME)) then	--| LOT 100 : INCOMPLETS DE LA
	    REQ_UTIL.VERIFIER_INCOMPLETS (D (AS_DECL_S2, D (SM_SPEC, SOURCE_NAME)), NODE);		--| PARTIE PRIVEE (LRM 3.8.1)
	  end if;
```


## `idl-sem_phase-req_util.adb`

### VERIFIER_INCOMPLETS (LRM 3.8.1)

**Ancre**

```ada
	return;
        end if;
      end loop;
    end if;
  end CONTROLER_OTHERS;

```

**Bloc à insérer après l'ancre**

```ada
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	LOT 100 : UNE DECLARATION DE TYPE INCOMPLET EST COMPLETEE DANS LA MEME PARTIE DECLARATIVE
      --|	(LRM 3.8.1) : PARTIE VISIBLE, CORPS, BLOC ; CELLE DE LA PARTIE PRIVEE, DANS LA PARTIE PRIVEE OU LE
      --|	CORPS DU PAQUETAGE.  APPELE A LA FIN DE LA PARTIE ; SITE : POSITION DE L'ERREUR (CORPS DU PAQUETAGE
      --|	POUR UN INCOMPLET DE LA PARTIE PRIVEE), SINON LA DECLARATION.
  procedure VERIFIER_INCOMPLETS (DECL_S : TREE; SITE : TREE := TREE_VOID) is
    SEQ	: SEQ_TYPE;
    DECL, ID, SPEC	: TREE;
  begin
    if DECL_S = TREE_VOID or else DECL_S.PT /= P or else DECL_S.TY not in CLASS_SEQUENCES then
      return;
    end if;
    SEQ := LIST (DECL_S);
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, DECL);
      if DECL.PT = P and then DECL.TY = DN_TYPE_DECL and then D (AS_TYPE_DEF, DECL) = TREE_VOID then
        ID := D (AS_SOURCE_NAME, DECL);
        if ID.PT = P and then ID.TY = DN_TYPE_ID then
	SPEC := D (SM_TYPE_SPEC, ID);
	if SPEC.PT = P and then SPEC.TY = DN_INCOMPLETE and then D (XD_FULL_TYPE_SPEC, SPEC) = TREE_VOID then
	  if SITE /= TREE_VOID then
	    ERROR (SITE, "INCOMPLETE TYPE " & PRINT_NAME (D (LX_SYMREP, ID)) & " NOT COMPLETED");
	  else
	    ERROR (D (LX_SRCPOS, DECL), "INCOMPLETE TYPE NOT COMPLETED IN THE SAME DECLARATIVE PART");
	  end if;
	end if;
        end if;
      end if;
    end loop;
  end VERIFIER_INCOMPLETS;

```


## `idl-sem_phase-stm_walk.adb`

### Bloc : incomplets de la partie déclarative

**Ancre**

```ada
				-- $$$$ CHECK THAT LABEL IS NOT DUPLICATE IN UNIT

	ENTER_BODY (SOURCE_DEF, H, S);
	H.RETURN_TYPE := WALK_STM.H.RETURN_TYPE;
	H.RETURN_SUBTYPE := WALK_STM.H.RETURN_SUBTYPE;						--| LOT 99
	WALK_ITEM_S (ITEM_S, H);
```

**Bloc à insérer après l'ancre**

```ada
	REQ_UTIL.VERIFIER_INCOMPLETS (ITEM_S);							--| LOT 100 (LRM 3.8.1)
```


## `idl-sem_phase.adb`

### Spécification de VERIFIER_INCOMPLETS

**Ancre**

```ada
    function  INCOMPLET_EN_ATTENTE		( ITEM :TREE )			return BOOLEAN;		--| LOT 97 (LRM 3.8.1)
    procedure VERIFIER_LECTURES			( E :TREE; ECRITURE :BOOLEAN := FALSE; SITE :TREE := TREE_VOID );	--| LOT 98 (LRM 6.2)
    procedure MARQUER_USAGE_FORMEL		( T :TREE );						--| LOT 99 (LRM 12.3.2)
    procedure CONTROLER_ACTUEL_NON_CONTRAINT	( FS, ACT, SITE :TREE );				--| LOT 99 (LRM 12.3.2)
    procedure RECOPIER_MARQUE			( ORIGINAL, COPIE :TREE );				--| LOT 99 (LRM 12.3.2)
    procedure CONTROLER_OTHERS			( EXP, CONTEXTE :TREE; SANS_CONTEXTE :BOOLEAN := FALSE );	--| LOT 99 (LRM 4.3.2)
```

**Bloc à insérer après l'ancre**

```ada
    procedure VERIFIER_INCOMPLETS		( DECL_S :TREE; SITE :TREE := TREE_VOID );		--| LOT 100 (LRM 3.8.1)
```


## `tests_TLALOC/legal100.ada` (nouveau)

### Nouveau témoin

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
-- LEGAL100 : lot 100.
--   Programme legal que les controles ajoutes au lot 100 doivent accepter,
--   et qui exerce les corrections de l'expanseur du lot :
--   contrainte d'indice ou de discriminant sur un acces non contraint a un
--   designe non contraint (LRM 3.3.2, 3.8) ; types incomplets completes dans
--   la meme partie, ou dans le corps pour la partie privee (3.8.1) ;
--   attributs de tableau d'un objet acces (3.8) ; 'CONSTRAINED d'un type
--   prive (7.4.2) ; type derive d'un derive dans la partie privee (3.4) ;
--   instances : agregat d'article a composant d'un type formel, allocateur
--   qualifie d'un actuel composite ; resultat composant d'un tableau.
WITH REPORT; USE REPORT;
PROCEDURE LEGAL100 IS

     TYPE TAB IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     SUBTYPE TAB3 IS TAB (1 .. 3);
     TYPE ATAB IS ACCESS TAB;
     SUBTYPE ATAB3 IS ATAB (1 .. 3);
     TYPE REC (D : INTEGER) IS
          RECORD
               N : INTEGER;
          END RECORD;
     SUBTYPE CREC IS REC (3);
     TYPE AREC IS ACCESS REC;
     SUBTYPE PETIT IS INTEGER RANGE 0 .. 10;
     TYPE DREC (D : PETIT := 2) IS
          RECORD
               C : STRING (1 .. D);
          END RECORD;
     TYPE TT IS ARRAY (1 .. 2) OF TAB3;
     TYPE NUM IS RANGE 1 .. 10;
     TYPE ENR IS
          RECORD
               C : TAB3;
          END RECORD;

     PACKAGE LISTES IS
          TYPE CELLULE;
          TYPE LIEN IS ACCESS CELLULE;
          TYPE CELLULE IS
               RECORD
                    V : INTEGER;
                    S : LIEN;
               END RECORD;
          TYPE DNUM IS NEW NUM;
          TYPE PRIVE IS PRIVATE;
          FUNCTION CREER (N : INTEGER) RETURN PRIVE;
          FUNCTION VALEUR (P : PRIVE) RETURN INTEGER;
     PRIVATE
          TYPE CACHE;
          TYPE PRIVE IS ACCESS CACHE;
          TYPE DDNUM IS NEW DNUM;
     END LISTES;

     PA  : ATAB3 := NEW TAB'(1 => 4, 2 => 5, 3 => 6);
     PR  : AREC (3) := NEW REC'(3, 7);
     L   : LISTES.LIEN := NEW LISTES.CELLULE'(1, NULL);
     N   : INTEGER := 0;

     PACKAGE BODY LISTES IS
          TYPE CACHE IS
               RECORD
                    N : INTEGER;
               END RECORD;
          FUNCTION CREER (N : INTEGER) RETURN PRIVE IS
               X : DDNUM := 4;
          BEGIN
               RETURN NEW CACHE'(N => N + INTEGER (X) - 4);
          END CREER;
          FUNCTION VALEUR (P : PRIVE) RETURN INTEGER IS
          BEGIN
               RETURN P.N;
          END VALEUR;
     END LISTES;

     GENERIC
          TYPE T IS PRIVATE;
          V0 : T;
     PACKAGE UTILISE IS
          TYPE ACC_T IS ACCESS T;
          TYPE BOITE IS
               RECORD
                    C : T;
               END RECORD;
          X : T := V0;
          B : BOITE := (C => X);
          P : ACC_T := NEW T'(X);
     END UTILISE;

     GENERIC
          TYPE PT IS PRIVATE;
     FUNCTION CONTRAINT RETURN BOOLEAN;

     FUNCTION CONTRAINT RETURN BOOLEAN IS
     BEGIN
          RETURN PT'CONSTRAINED;
     END CONTRAINT;

     FUNCTION PREMIER (A : TT) RETURN TAB3 IS
     BEGIN
          RETURN A (1);
     END PREMIER;

     FUNCTION CHAMP (E : ENR) RETURN TAB3 IS
     BEGIN
          RETURN E.C;
     END CHAMP;

     PACKAGE U1 IS NEW UTILISE (INTEGER, 5);
     PACKAGE U2 IS NEW UTILISE (CREC, (3, 11));
     PACKAGE U3 IS NEW UTILISE (DREC, (2, "AB"));
     PACKAGE U4 IS NEW UTILISE (TAB3, (7, 8, 9));
     FUNCTION C1 IS NEW CONTRAINT (DREC);
     FUNCTION C2 IS NEW CONTRAINT (CREC);

BEGIN
     TEST ("LEGAL100", "CONTROLES DU LOT 100 SUR UN PROGRAMME LEGAL");

     N := PA'FIRST + PA'LAST + PA'LENGTH + PR.N;
     FOR I IN PA'RANGE LOOP
          N := N + PA (I);
     END LOOP;
     L.S := NEW LISTES.CELLULE'(2, NULL);
     IF N /= 29 OR L.S.V /= 2 OR LISTES.VALEUR (LISTES.CREER (6)) /= 6 THEN
          FAILED ("ACCES, INCOMPLETS, DERIVES");
     END IF;

     IF U1.B.C /= 5 OR U1.P.ALL /= 5 OR U2.B.C.N /= 11 OR U2.P.D /= 3
        OR U3.P.C /= "AB" OR U4.B.C /= (7, 8, 9) OR U4.P.ALL (3) /= 9
     THEN
          FAILED ("INSTANCES");
     END IF;

     IF NOT C2 THEN                     -- C1 (DREC) : voir temoins_lot100.md
          FAILED ("CONSTRAINED");
     END IF;

     IF PREMIER (((1, 2, 3), (4, 5, 6))) /= (1, 2, 3) OR CHAMP ((C => (7, 8, 9))) /= (7, 8, 9) THEN
          FAILED ("RESULTAT COMPOSANT");
     END IF;

     RESULT;
END LEGAL100;
```

