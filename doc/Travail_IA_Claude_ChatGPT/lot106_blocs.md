# Lot 106 : clauses de représentation (cd1*, cd2*, bd1* à bd5*)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### EMIT_FIXED_TYPE_INFO, BORNE (borne a un small au-dela d'un champ etroit)

**Ancre**

```ada
	--| (SUBTYPE SFX IS FIX RANGE FIX (I) .. 3.0, cc3407b) : evaluee, sa
	--| valeur est deja le representant dans le type.
      VALEUR	: TREE	:= EXPRESSIONS.VALEUR_FIXE_STATIQUE( EXP, TYPE_SPEC );
    begin
      if  VALEUR = TREE_VOID  then
        EXPRESSIONS.CODE_EXP( EXP );
```

**Bloc à insérer après l'ancre**

```ada
      elsif  SIZE_CHAR = 'B'  or else  SIZE_CHAR = 'W'  or else  SIZE_CHAR = 'D'  then			--| lot 106 : champ etroit (clause SIZE,
        declare											--| cd2a52e : 0.0 .. 8.0, small 1/16,
	use ENTIERS_EXACTS;									--| 7 bits) : une borne a un small
	SMALL	: constant TREE	:= D( CD_IMPL_SMALL, TYPE_SPEC );				--| au-dela du champ (128 en octet)
	REP	: ENTIER_EXACT;								--| est le dernier nombre modele
	BITS	: INTEGER		:= 32;							--| (LRM 3.5.9)
	MAXI	: LONG_INTEGER;
        begin
	if  SIZE_CHAR = 'B'  then  BITS := 8;  elsif  SIZE_CHAR = 'W'  then  BITS := 16;  end if;
	MAXI := 2 ** ( BITS - 1 ) - 1;
	REP := QUOTIENT( PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, VALEUR ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, SMALL ) ) ) ),
		     PRODUIT( LIRE( PRINT_NUM( D( XD_DENOM, VALEUR ) ) ), LIRE( PRINT_NUM( D( XD_NUMER, SMALL ) ) ) ) );
	if  TIENT_64( REP )  and then  VALEUR_64( REP ) = MAXI + 1  then
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( MAXI ) );
	elsif  TIENT_64( REP )  and then  VALEUR_64( REP ) = - MAXI - 2  then
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( - MAXI - 1 ) );
	else
	  EXPRESSIONS.CODE_STATIC_FIXED_VALUE( VALEUR, TYPE_SPEC, BORNE_DE_TYPE => TRUE );
	end if;
        exception
	when TROP_GRAND =>
	  EXPRESSIONS.CODE_STATIC_FIXED_VALUE( VALEUR, TYPE_SPEC, BORNE_DE_TYPE => TRUE );
        end;
```


## `expander-expressions-attributs.adb`

### CODE_SIZE (derive d'un prive : valeur pliee)

**Ancre**

```ada
          PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE_BITS( TYPE_SPEC ) ) );
          return;
        end if;

      elsif  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
        TYPE_SPEC := D( SM_TYPE_SPEC, PREFIX_DEFN );
```

**Bloc à insérer après l'ancre**

```ada
        if  ( TYPE_SPEC.TY = DN_PRIVATE  or else  TYPE_SPEC.TY = DN_L_PRIVATE )				--| lot 106 : derive d'un prive a clause
	and then  not PREFIX_HAS_BASE									--| SIZE propre, plie par le frontal
	and then  D( SM_VALUE, ATTRIBUTE ) /= TREE_VOID							--| (le patron est celui du parent ;
	and then  D( SM_VALUE, ATTRIBUTE ).PT = HI							--| cd1c04a, cd2a32c)
        then
	PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_VALUE, ATTRIBUTE ) ) );
	return;
        end if;
```

### CODE_SIZE, TYPE_SIZE (niveau du patron d'un sous-type anonyme)

**Ancre**

```ada
	TYPE_SPEC := FULL_TYPE_VIEW( TYPE_SPEC );							--| lot 81 : prive, incomplet, derive d'un prive
												--| hors paquetage (c34009a, cd1009v)
	if  TYPE_SPEC.TY = DN_ACCESS  or else  TYPE_SPEC.TY = DN_CONSTRAINED_ACCESS  then		--| lot 92 : acces -- 64 bits ; le
	  PUT_LINE( tab & "LI" & tab & "64" );								--| patron d'un derive contraint
	  return;											--| (NEW PARENT (5 .. 7)) n'a pas
	end if;												--| de niveau propre (c34007d)
```

**Bloc à remplacer**

```ada
	PUT( tab & "LID" & tab );
	PUT( INTEGER'IMAGE( DI( CD_LEVEL, TYPE_SPEC ) ) & ", " );
```

**Bloc à insérer à la place**

```ada
	declare											--| lot 106 : sous-type anonyme sans
	  NOMME	: TREE	:= TREE_VOID;							--| patron propre (composant INTEGER
	  NIVEAU	: INTEGER	:= DI( CD_LEVEL, TYPE_SPEC );					--| RANGE 0 .. 127, cd1c03h) : le
	begin											--| patron est celui du type nomme,
	  if  D( XD_SOURCE_NAME, TYPE_SPEC ).PT = P							--| a son niveau
	    and then  D( XD_SOURCE_NAME, TYPE_SPEC ).TY in CLASS_TYPE_NAME
	  then
	    NOMME := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, TYPE_SPEC ) ) );
	  end if;
	  if  NOMME /= TREE_VOID  and then  NOMME /= TYPE_SPEC  and then  NOMME.PT = P
	    and then  D( CD_LEVEL, NOMME ).PT = HI
	    and then  TYPE_INFO_STR( NOMME ) = TYPE_INFO_STR( TYPE_SPEC )
	  then
	    NIVEAU := DI( CD_LEVEL, NOMME );
	  end if;
	  PUT( tab & "LID" & tab );
	  PUT( INTEGER'IMAGE( NIVEAU ) & ", " );
	end;
```

### CODE_ATTRIBUTE (A (I)'FIRST, A (I) acces a un tableau : chemin Q1b)

**Ancre**

```ada
      CODE_EXP( PREFIX_NAME );									--| est evalue (RM83 4.1.4 : index,
      PUT_LINE( tab & "DROP" );									--| controle ; c41403a)
      CODE_SIZE;
      return;
    end if;

```

**Bloc à remplacer**

```ada
    if  PREFIX_NAME.TY = DN_INDEXED  or else  PREFIX_NAME.TY = DN_SLICE  then			--| lot 80 : A (I)'FIRST, S (L .. H)'LENGTH...
```

**Bloc à insérer à la place**

```ada
    if  ( PREFIX_NAME.TY = DN_INDEXED  or else  PREFIX_NAME.TY = DN_SLICE )			--| lot 80 : A (I)'FIRST, S (L .. H)'LENGTH...
      and then  PREFIXE_ACCES_TABLEAU( PREFIX_NAME ) = TREE_VOID					--| lot 106 : pas A (I)'FIRST, A (I) acces a
    then												--| un tableau (Q1b, en-tete ; cd2a81a)
```


## `idl-sem_phase-att_walk.adb`

### CHECK_PREFIX_AND_ATTRIBUTE, SIZE (taille notee d'un derive d'un prive)

**Ancre**

```ada
        then
	null;
        else
	PREFIX_ERROR := True;
        end if;
      when SIZE =>
```

**Bloc à remplacer**

```ada
        if PREFIX_ID.TY in CLASS_TYPE_NAME then
```

**Bloc à insérer à la place**

```ada
        if PREFIX_ID.TY in CLASS_TYPE_NAME and then REQ_UTIL.TAILLE_NOTEE (PREFIX_ID) /= TREE_VOID then	--| LOT 106 : DERIVE D'UN PRIVE
	ATTRIBUTE_VALUE := GET_STATIC_VALUE (REQ_UTIL.TAILLE_NOTEE (PREFIX_ID));
        elsif PREFIX_ID.TY in CLASS_TYPE_NAME then
```


## `idl-sem_phase-expreso.adb`

### RESOLVE_EXP_NU (ancien corps de RESOLVE_EXP)

**Ancre**

```ada
        return TREE_VOID;
    end case;
  end GET_STATIC_VALUE;

        --========================================================================

```

**Bloc à remplacer**

```ada
  function RESOLVE_EXP (EXP : TREE; TYPE_SPEC : TREE) return TREE is
```

**Bloc à insérer à la place**

```ada
  function RESOLVE_EXP_NU (EXP : TREE; TYPE_SPEC : TREE) return TREE is				--| LOT 106 : CORPS DE RESOLVE_EXP
```

### RESOLVE_EXP (enveloppe : FORCER_PAR_EXPRESSION)

**Ancre**

```ada
        end;

    end case;

	      --$$$$$ NEED TO HAVE A TEMPORARY FOR EXP
    return EXP;
```

**Bloc à insérer après l'ancre**

```ada
  end RESOLVE_EXP_NU;

      --|	LOT 106 (LRM 13.1) : UN NOM DE TYPE DANS UNE EXPRESSION RESOLUE (QUALIFICATION, CONVERSION,
      --|	APPARTENANCE, PREFIXE D'ATTRIBUT, ALLOCATEUR) EST UNE OCCURRENCE FORCANTE DU TYPE
  function RESOLVE_EXP (EXP : TREE; TYPE_SPEC : TREE) return TREE is
    RESULTAT	: constant TREE	:= RESOLVE_EXP_NU (EXP, TYPE_SPEC);
  begin
    REQ_UTIL.FORCER_PAR_EXPRESSION (RESULTAT);
    return RESULTAT;
```


## `idl-sem_phase-instant.adb`

### WALK_GENERIC_ACTUAL (actuels types : FORCER_MARQUE)

**Ancre**

```ada
	ERROR (D (LX_SRCPOS, ACTUAL_EXP), "GENERIC ACTUAL DEPENDS ON A DISCRIMINANT OF AN UNCONSTRAINED VARIABLE");
        end if;

      when DN_TYPE_ID =>
        ACTUAL_EXP := WALK_TYPE_MARK (ACTUAL_EXP);
        VERIFIER_ACTUEL_TYPE (NODE_HASH, FORMAL_ID, ACTUAL_EXP);				--| LOT 95 (LRM 12.3.3 A 12.3.5)
```

**Bloc à remplacer**

```ada

      when DN_PRIVATE_TYPE_ID | DN_L_PRIVATE_TYPE_ID =>
        ACTUAL_EXP := WALK_TYPE_MARK (ACTUAL_EXP);
        VERIFIER_ACTUEL_TYPE (NODE_HASH, FORMAL_ID, ACTUAL_EXP);				--| LOT 95 (LRM 12.3.2)
```

**Bloc à insérer à la place**

```ada
        REQ_UTIL.FORCER_MARQUE (ACTUAL_EXP);						--| LOT 106 (LRM 13.1)

      when DN_PRIVATE_TYPE_ID | DN_L_PRIVATE_TYPE_ID =>
        ACTUAL_EXP := WALK_TYPE_MARK (ACTUAL_EXP);
        VERIFIER_ACTUEL_TYPE (NODE_HASH, FORMAL_ID, ACTUAL_EXP);				--| LOT 95 (LRM 12.3.2)
        REQ_UTIL.FORCER_MARQUE (ACTUAL_EXP);						--| LOT 106 (LRM 13.1)
```


## `idl-sem_phase-nod_walk.adb`

### WALK, DN_CONSTANT_DECL (FORCER)

**Ancre**

```ada
	EVAL_EXP_TYPES (EXP, TYPESET);		  --| EVALUER L'EXPRESSION QUI DOIT �TRE DONN�E
	REQUIRE_TYPE (GET_BASE_TYPE (TYPE_SPEC), EXP, TYPESET);
	REQUIRE_NONLIMITED_TYPE (EXP, TYPESET);
	EXP := RESOLVE_EXP (EXP, TYPESET);
	D (AS_EXP, NODE, EXP);
	REQ_UTIL.CONTROLER_OTHERS (EXP, TYPE_SPEC);							--| LOT 99 (LRM 4.3.2)
```

**Bloc à insérer après l'ancre**

```ada
	if EXP /= TREE_VOID then									--| LOT 106 (LRM 13.1) : CONSTANTE NON
	  REQ_UTIL.FORCER (TYPE_SPEC);								--| DIFFEREE, OCCURRENCE FORCANTE
	end if;
```

### WALK, DN_VARIABLE_DECL (FORCER)

**Ancre**

```ada
	end if;
	if REQ_UTIL.INCOMPLET_EN_ATTENTE (TYPE_SPEC) then						--| LOT 97 (LRM 3.8.1 ; b38105a)
	  ERROR (D (LX_SRCPOS, NODE), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
	REQ_UTIL.MARQUER_USAGE_FORMEL (TYPE_SPEC);							--| LOT 99 (LRM 12.3.2)
	REQ_UTIL.EXIGER_CONTRAINT (TYPE_SPEC, NODE);							--| LOT 101 (LRM 3.6.1, 3.7.2)
```

**Bloc à insérer après l'ancre**

```ada
	if not EST_COMPOSANT (H) then									--| LOT 106 (LRM 13.1) : OBJET,
	  REQ_UTIL.FORCER (TYPE_SPEC);								--| OCCURRENCE FORCANTE
	end if;
```

### WALK_GENERIC (partie formelle : FORCER)

**Ancre**

```ada
	    DANS_FORMELS_GENERIQUES := SAUVE;
	  end;
	  if ITEM.TY in CLASS_PARAM then
	    FINISH_PARAM_DECL (ITEM, H);
	  end if;
	  VERIFIER_FORMEL (ITEM);								--| LOT 101 (LRM 12.1)
```

**Bloc à insérer après l'ancre**

```ada
	  if ITEM.TY in CLASS_PARAM and then not IS_EMPTY (LIST (D (AS_SOURCE_NAME_S, ITEM))) then	--| LOT 106 (LRM 13.1) : LA PARTIE
	    REQ_UTIL.FORCER (D (SM_OBJ_TYPE, HEAD (LIST (D (AS_SOURCE_NAME_S, ITEM)))));		--| FORMELLE GENERIQUE FORCE LES
	  elsif ITEM.TY = DN_TYPE_DECL and then D (AS_SOURCE_NAME, ITEM).PT = P then		--| TYPES QU'ELLE NOMME (OBJETS,
	    declare										--| COMPOSANTS ET INDICES D'UN
	      SPEC	: constant TREE	:= D (SM_TYPE_SPEC, D (AS_SOURCE_NAME, ITEM));		--| TABLEAU, DESIGNE D'UN ACCES)
	    begin
	      if SPEC.PT = P and then SPEC.TY = DN_ACCESS then
	        REQ_UTIL.FORCER (D (SM_DESIG_TYPE, SPEC));
	      else
	        REQ_UTIL.FORCER (SPEC);
	      end if;
	    end;
	  end if;
```


## `idl-sem_phase-rep_clau.adb`

### REP_CLAU : etat (clauses vues)

**Ancre**

```ada
  use EXP_TYPE, EXPRESO;
  use REQ_UTIL;
  use SET_UTIL;
  use ATT_WALK;
  use NOD_WALK;

```

**Bloc à insérer après l'ancre**

```ada
  SIZES_VUS		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| LOT 106 : TYPES AYANT DEJA UNE CLAUSE
  STOCKAGES_VUS		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| DE LONGUEUR SIZE, STORAGE_SIZE, SMALL
  SMALLS_VUS		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| (LRM 13.1 : UNE SEULE PAR ASPECT)
  PROFONDEUR_TAILLE	: NATURAL	:= 0;						--| RECURSION DES COMPOSITES
  ENUMS_VUS		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| TYPES AYANT DEJA UNE CLAUSE
  RECORDS_VUS		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| D'ENUMERATION, DE RECORD

```

### Controles communs (DEJA_VU, MEME_PARTIE, TYPE_FORMEL, PREFIXE_DE_CLAUSE, STATIQUE_POUR_TAILLE, TAILLE_MINIMALE)

**Ancre**

```ada
    if IS_EMPTY (DEFSET) then
      ERROR (D (LX_SRCPOS, NAME), "MUST BE IN CURRENT REGION");
    end if;
  end REQUIRE_CURRENT_REGION;


```

**Bloc à remplacer**

```ada
			------------------
  procedure		RESOLVE_LENGTH_REP		(ATTRIBUTE :TREE; EXP :in out TREE; H :H_TYPE)
  is			------------------
    use PRENAME;
    ATTRIBUTE_ID	: TREE;
    PREFIX	: TREE		:= D( AS_NAME, ATTRIBUTE );
    PREFIX_TYPE	: TREE		:= EVAL_TYPE_MARK( PREFIX );
    TYPESET	: TYPESET_TYPE;
    STATIC_VALUE	: TREE		:= TREE_VOID;

  begin
    ATTRIBUTE_ID := EVAL_ATTRIBUTE_IDENTIFIER( ATTRIBUTE );
    PREFIX       := RESOLVE_TYPE_MARK( PREFIX );
    D( AS_NAME, ATTRIBUTE, PREFIX );
    D( SM_EXP_TYPE, ATTRIBUTE, TREE_VOID );
```

**Bloc à insérer à la place**

```ada
      --|	LOT 106 : CONTROLES DES CLAUSES DE LONGUEUR (LRM 13.1, 13.2)

  function DEJA_VU (VUS : SEQ_TYPE; ID : TREE) return BOOLEAN is
    SEQ	: SEQ_TYPE	:= VUS;
    X	: TREE;
  begin
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X = ID then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end DEJA_VU;

      --|	LE TYPE EST DECLARE DANS LA MEME PARTIE DECLARATIVE, OU LA MEME SPECIFICATION DE PAQUETAGE, QUE
      --|	LA CLAUSE (LRM 13.1(5)) : PAS DANS UN PAQUETAGE OU UNE TACHE INTERNE, PAS DANS LE CORPS DU
      --|	PAQUETAGE QUI LE DECLARE DANS SA SPECIFICATION.
  function MEME_PARTIE (NOM : TREE; ID : TREE; H : H_TYPE) return BOOLEAN is
    DESIGNATEUR	: TREE	:= NOM;
    DEFS	: SEQ_TYPE;
    DEF	: TREE;
  begin
    if DESIGNATEUR.PT = P and then DESIGNATEUR.TY = DN_SELECTED then
      DESIGNATEUR := D (AS_DESIGNATOR, DESIGNATEUR);
    end if;
    if DESIGNATEUR.PT /= P or else not A_ATTRIBUT (LX_SYMREP, DESIGNATEUR) or else D (LX_SYMREP, DESIGNATEUR).PT /= P then
      return TRUE;
    end if;
    DEFS := LIST (D (LX_SYMREP, DESIGNATEUR));
    while not IS_EMPTY (DEFS) loop
      POP (DEFS, DEF);
      if DEF.PT = P and then DEF.TY = DN_DEF and then D (XD_SOURCE_NAME, DEF) = ID then
        return D (XD_REGION_DEF, DEF) = H.REGION_DEF and then not (H.IS_IN_BODY and then DB (XD_IS_IN_SPEC, DEF));
      end if;
    end loop;
    return TRUE;
  end MEME_PARTIE;

      --|	TYPE FORMEL GENERIQUE, OU DERIVE (A TRAVERS SES PARENTS) D'UN TYPE FORMEL (LRM 13.1(10)).
  function TYPE_FORMEL (ID : TREE) return BOOLEAN is
    X	: TREE	:= ID;
    T	: TREE;
    REGION	: TREE;
    ITEMS	: SEQ_TYPE;
    ITEM	: TREE;
  begin
    for TOUR in 1 .. 20 loop
      if X = TREE_VOID or else X.PT /= P or else X.TY not in CLASS_TYPE_NAME then
        return FALSE;
      end if;
      if A_ATTRIBUT (XD_REGION, X) then
        REGION := D (XD_REGION, X);
        if REGION.PT = P and then REGION.TY = DN_GENERIC_ID and then D (SM_GENERIC_PARAM_S, REGION) /= TREE_VOID then
	ITEMS := LIST (D (SM_GENERIC_PARAM_S, REGION));
	while not IS_EMPTY (ITEMS) loop
	  POP (ITEMS, ITEM);
	  if ITEM.TY = DN_TYPE_DECL and then D (AS_SOURCE_NAME, ITEM) = X then
	    return TRUE;
	  end if;
	end loop;
        end if;
      end if;
      T := GET_BASE_TYPE (D (SM_TYPE_SPEC, X));
      if T = TREE_VOID or else T.PT /= P or else not A_ATTRIBUT (SM_DERIVED, T) or else D (SM_DERIVED, T) = TREE_VOID then
        return FALSE;
      end if;
      T := D (SM_DERIVED, T);
      if T.PT /= P or else not A_ATTRIBUT (XD_SOURCE_NAME, T) then
        return FALSE;
      end if;
      X := D (XD_SOURCE_NAME, T);
    end loop;
    return FALSE;
  end TYPE_FORMEL;

      --|	PREFIXE D'UNE CLAUSE DE REPRESENTATION : UN TYPE (NI SOUS-TYPE NI OBJET), DEJA DECLARE EN ENTIER,
      --|	DANS LA MEME PARTIE DECLARATIVE, NI FORMEL GENERIQUE NI DERIVE D'UN FORMEL.  FAUX SI LA CLAUSE
      --|	EST ILLEGALE (ERREUR DONNEE).
  function PREFIXE_DE_CLAUSE (ATTRIBUTE : TREE; PREFIX : TREE; ID : TREE; TYPE_SPEC : TREE; H : H_TYPE) return BOOLEAN is
  begin
    if ID = TREE_VOID or else ID.PT /= P or else TYPE_SPEC = TREE_VOID then
      return FALSE;
    end if;
    if ID.TY /= DN_TYPE_ID and then ID.TY /= DN_PRIVATE_TYPE_ID and then ID.TY /= DN_L_PRIVATE_TYPE_ID then
      ERROR (D (LX_SRCPOS, ATTRIBUTE), "REPRESENTATION CLAUSE MUST NAME A TYPE, NOT A SUBTYPE (LRM 13.1, 13.2)");
      return FALSE;
    end if;
    if REQ_UTIL.INCOMPLET_EN_ATTENTE (D (SM_TYPE_SPEC, ID)) or else REQ_UTIL.EST_EN_ATTENTE (D (SM_TYPE_SPEC, ID)) then
      ERROR (D (LX_SRCPOS, ATTRIBUTE), "REPRESENTATION CLAUSE BEFORE THE FULL DECLARATION OF THE TYPE (LRM 13.1)");
      return FALSE;
    end if;
    if not MEME_PARTIE (PREFIX, ID, H) then
      ERROR (D (LX_SRCPOS, ATTRIBUTE), "REPRESENTATION CLAUSE NOT IN THE DECLARATIVE PART OF THE TYPE (LRM 13.1)");
      return FALSE;
    end if;
    if TYPE_FORMEL (ID) then
      ERROR (D (LX_SRCPOS, ATTRIBUTE), "REPRESENTATION CLAUSE FOR A GENERIC FORMAL TYPE OR A TYPE DERIVED FROM ONE (LRM 13.1)");
      return FALSE;
    end if;
    return TRUE;
  end PREFIXE_DE_CLAUSE;

      --|	LRM 13.2 : T'SIZE EXIGE DES CONTRAINTES STATIQUES POUR T ET SES SOUS-COMPOSANTS, ET DES SOUS-TYPES
      --|	D'INDICE STATIQUES POUR UN TABLEAU NON CONTRAINT.
  function STATIQUE_POUR_TAILLE (T : TREE) return BOOLEAN;

  function DECLS_STATIQUES (DECLS : TREE) return BOOLEAN is
    L	: SEQ_TYPE;
    DECL	: TREE;
  begin
    if DECLS = TREE_VOID or else DECLS.PT /= P then
      return TRUE;
    end if;
    L := LIST (DECLS);
    while not IS_EMPTY (L) loop
      POP (L, DECL);
      if (DECL.TY = DN_VARIABLE_DECL or else DECL.TY = DN_DSCRMT_DECL)
        and then not IS_EMPTY (LIST (D (AS_SOURCE_NAME_S, DECL)))
        and then not STATIQUE_POUR_TAILLE (D (SM_OBJ_TYPE, HEAD (LIST (D (AS_SOURCE_NAME_S, DECL)))))
      then
        return FALSE;
      end if;
    end loop;
    return TRUE;
  end DECLS_STATIQUES;

  function COMP_LIST_STATIQUE (COMP_LIST : TREE) return BOOLEAN is
    VARIANT_PART	: TREE;
    VARIANTS	: SEQ_TYPE;
    VARIANT	: TREE;
  begin
    if COMP_LIST = TREE_VOID or else COMP_LIST.PT /= P or else COMP_LIST.TY /= DN_COMP_LIST then
      return TRUE;
    end if;
    if not DECLS_STATIQUES (D (AS_DECL_S, COMP_LIST)) then
      return FALSE;
    end if;
    VARIANT_PART := D (AS_VARIANT_PART, COMP_LIST);
    if VARIANT_PART.PT = P and then VARIANT_PART.TY = DN_VARIANT_PART then
      VARIANTS := LIST (D (AS_VARIANT_S, VARIANT_PART));
      while not IS_EMPTY (VARIANTS) loop
        POP (VARIANTS, VARIANT);
        if VARIANT.TY = DN_VARIANT and then not COMP_LIST_STATIQUE (D (AS_COMP_LIST, VARIANT)) then
	return FALSE;
        end if;
      end loop;
    end if;
    return TRUE;
  end COMP_LIST_STATIQUE;

  function STATIQUE_POUR_TAILLE_1 (T : TREE) return BOOLEAN is
    ST	: constant TREE	:= REQ_UTIL.VUE_SCALAIRE (T);
    L	: SEQ_TYPE;
    X	: TREE;
  begin
    if ST = TREE_VOID or else ST.PT /= P then
      return TRUE;
    end if;
    if ST.TY in CLASS_SCALAR then
      return CHK_STAT.IS_STATIC_SUBTYPE (ST);
    end if;
    case ST.TY is
      when DN_ARRAY =>
        if D (SM_INDEX_S, ST) /= TREE_VOID then
	L := LIST (D (SM_INDEX_S, ST));
	while not IS_EMPTY (L) loop
	  POP (L, X);
	  if X.PT = P and then A_ATTRIBUT (SM_TYPE_SPEC, X) and then not STATIQUE_POUR_TAILLE (D (SM_TYPE_SPEC, X)) then
	    return FALSE;
	  end if;
	end loop;
        end if;
        return STATIQUE_POUR_TAILLE (D (SM_COMP_TYPE, ST));
      when DN_CONSTRAINED_ARRAY =>
        if D (SM_INDEX_SUBTYPE_S, ST) /= TREE_VOID then
	L := LIST (D (SM_INDEX_SUBTYPE_S, ST));
	while not IS_EMPTY (L) loop
	  POP (L, X);
	  if not STATIQUE_POUR_TAILLE (X) then
	    return FALSE;
	  end if;
	end loop;
        end if;
        return STATIQUE_POUR_TAILLE (D (SM_COMP_TYPE, GET_BASE_STRUCT (ST)));
      when DN_RECORD =>
        if A_ATTRIBUT (SM_DISCRIMINANT_S, ST) and then not DECLS_STATIQUES (D (SM_DISCRIMINANT_S, ST)) then
	return FALSE;
        end if;
        return COMP_LIST_STATIQUE (D (SM_COMP_LIST, ST));
      when DN_CONSTRAINED_RECORD =>								--| CONTRAINTE DE DISCRIMINANTS
        if A_ATTRIBUT (SM_NORMALIZED_DSCRMT_S, ST) and then D (SM_NORMALIZED_DSCRMT_S, ST) /= TREE_VOID then	--| STATIQUE (bd4008b)
	L := LIST (D (SM_NORMALIZED_DSCRMT_S, ST));
	while not IS_EMPTY (L) loop
	  POP (L, X);
	  if X.PT = P and then X.TY in CLASS_EXP and then GET_STATIC_VALUE (X) = TREE_VOID then
	    return FALSE;
	  end if;
	end loop;
        end if;
        return STATIQUE_POUR_TAILLE (GET_BASE_STRUCT (ST));
      when others =>
        return TRUE;
    end case;
  end STATIQUE_POUR_TAILLE_1;

  function STATIQUE_POUR_TAILLE (T : TREE) return BOOLEAN is
    RESULTAT	: BOOLEAN;
  begin
    if PROFONDEUR_TAILLE > 50 then
      return TRUE;
    end if;
    PROFONDEUR_TAILLE := PROFONDEUR_TAILLE + 1;
    RESULTAT := STATIQUE_POUR_TAILLE_1 (T);
    PROFONDEUR_TAILLE := PROFONDEUR_TAILLE - 1;
    return RESULTAT;
  end STATIQUE_POUR_TAILLE;

      --|	TAILLE MINIMALE, EN BITS, D'UN SOUS-TYPE (VALEUR UNIVERSELLE ; 0 SI INCONNUE) : BORNES D'UN
      --|	SCALAIRE (NON SIGNE SI LA BORNE INFERIEURE EST POSITIVE, VALEURS DE REPRESENTATION POUR UNE
      --|	ENUMERATION, SMALLS POUR UN FIXE), 32 OU 64 BITS POUR UN FLOTTANT, 64 POUR UN ACCES, SOMME DES
      --|	COMPOSANTS D'UN COMPOSITE.  UNE BORNE INFERIEURE : 'SIZE PLUS PETIT EST ILLEGAL (bd2a25a).
  function TAILLE_MINIMALE (T : TREE) return TREE;

  function BITS (L, H : TREE; ECHELLE : TREE := TREE_VOID) return TREE is
    use UARITH;
    N	: INTEGER	:= 1;
    PUISS	: TREE	:= U_VAL (2);							--| 2 ** N
    BORNE	: TREE;
  begin
    if L = TREE_VOID or else H = TREE_VOID then
      return U_VAL (0);
    end if;
    if L >= U_VAL (0) then								--| NON SIGNE : H <= 2**N - 1
      loop
        if ECHELLE = TREE_VOID then
	BORNE := PUISS - U_VAL (1);
        else
	BORNE := PUISS * ECHELLE;
        end if;
        exit when H <= BORNE or else N >= 128;
        N := N + 1;
        PUISS := PUISS * U_VAL (2);
      end loop;
    else										--| SIGNE : -2**(N-1) <= L, H <= 2**(N-1) - 1
      PUISS := U_VAL (1);
      loop
        if ECHELLE = TREE_VOID then
	BORNE := PUISS - U_VAL (1);
	exit when ((-PUISS) <= L and then H <= BORNE) or else N >= 128;
        else
	BORNE := PUISS * ECHELLE;
	exit when ((-BORNE) <= L and then H <= BORNE) or else N >= 128;
        end if;
        N := N + 1;
        PUISS := PUISS * U_VAL (2);
      end loop;
    end if;
    return U_VAL (N);
  end BITS;

  function TAILLE_DECLS (DECLS : TREE) return TREE is
    use UARITH;
    L	: SEQ_TYPE;
    DECL	: TREE;
    SOMME	: TREE	:= U_VAL (0);
    NOMS	: SEQ_TYPE;
    NOM	: TREE;
  begin
    if DECLS = TREE_VOID or else DECLS.PT /= P then
      return SOMME;
    end if;
    L := LIST (DECLS);
    while not IS_EMPTY (L) loop
      POP (L, DECL);
      if DECL.TY = DN_VARIABLE_DECL or else DECL.TY = DN_DSCRMT_DECL then
        NOMS := LIST (D (AS_SOURCE_NAME_S, DECL));
        while not IS_EMPTY (NOMS) loop
	POP (NOMS, NOM);
	SOMME := SOMME + TAILLE_MINIMALE (D (SM_OBJ_TYPE, NOM));
        end loop;
      end if;
    end loop;
    return SOMME;
  end TAILLE_DECLS;

  function TAILLE_MINIMALE_1 (T : TREE) return TREE is
    use UARITH;
    ST	: constant TREE	:= REQ_UTIL.VUE_SCALAIRE (T);
    BASE	: TREE;
    PLAGE	: TREE;
    L	: SEQ_TYPE;
    X	: TREE;
    NOMBRE	: TREE;
  begin
    if ST = TREE_VOID or else ST.PT /= P or else ST.TY not in CLASS_TYPE_SPEC then
      return U_VAL (0);
    end if;
    BASE := GET_BASE_STRUCT (ST);
    if BASE = TREE_VOID or else BASE.PT /= P then
      return U_VAL (0);
    end if;
    case BASE.TY is
      when DN_ENUMERATION =>
        declare
	LITS	: SEQ_TYPE	:= LIST (D (SM_LITERAL_S, BASE));
	PREMIER	: TREE		:= TREE_VOID;
	DERNIER	: TREE		:= TREE_VOID;
	V	: TREE;
        begin
	while not IS_EMPTY (LITS) loop
	  POP (LITS, X);
	  V := D (SM_REP, X);
	  if V = TREE_VOID then
	    V := D (SM_POS, X);
	  end if;
	  if PREMIER = TREE_VOID then
	    PREMIER := V;
	  end if;
	  DERNIER := V;
	end loop;
	return BITS (PREMIER, DERNIER);
        end;
      when DN_INTEGER | DN_FIXED =>
        if not CHK_STAT.IS_STATIC_SUBTYPE (ST) or else ST.TY not in CLASS_SCALAR then
	return U_VAL (0);
        end if;
        PLAGE := D (SM_RANGE, ST);
        if PLAGE = TREE_VOID or else PLAGE.TY /= DN_RANGE then
	return U_VAL (0);
        end if;
        if BASE.TY = DN_INTEGER then
	return BITS (GET_STATIC_VALUE (D (AS_EXP1, PLAGE)), GET_STATIC_VALUE (D (AS_EXP2, PLAGE)));
        elsif D (CD_IMPL_SMALL, ST) /= TREE_VOID and then D (CD_IMPL_SMALL, ST).PT = P then
	return BITS (GET_STATIC_VALUE (D (AS_EXP1, PLAGE)), GET_STATIC_VALUE (D (AS_EXP2, PLAGE)), D (CD_IMPL_SMALL, ST));
        else
	return U_VAL (0);
        end if;
      when DN_FLOAT =>										--| DEMI, SIMPLE, DOUBLE PRECISION
        if D (SM_ACCURACY, ST) /= TREE_VOID and then D (SM_ACCURACY, ST) <= U_VAL (3) then		--| (cd1009c : DIGITS 1 SUR 16 BITS)
	return U_VAL (16);
        elsif D (SM_ACCURACY, ST) /= TREE_VOID and then D (SM_ACCURACY, ST) <= U_VAL (6) then
	return U_VAL (32);
        end if;
        return U_VAL (64);
      when DN_ACCESS =>
        return U_VAL (64);
      when DN_RECORD =>
        if ST.TY /= DN_RECORD then
	return U_VAL (0);
        end if;
        NOMBRE := U_VAL (0);
        if A_ATTRIBUT (SM_DISCRIMINANT_S, ST) then
	NOMBRE := TAILLE_DECLS (D (SM_DISCRIMINANT_S, ST));
        end if;
        if D (SM_COMP_LIST, ST).PT = P and then D (SM_COMP_LIST, ST).TY = DN_COMP_LIST then
	NOMBRE := NOMBRE + TAILLE_DECLS (D (AS_DECL_S, D (SM_COMP_LIST, ST)));
        end if;
        return NOMBRE;
      when DN_ARRAY =>
        if ST.TY /= DN_CONSTRAINED_ARRAY or else D (SM_INDEX_SUBTYPE_S, ST) = TREE_VOID then
	return U_VAL (0);
        end if;
        NOMBRE := TAILLE_MINIMALE (D (SM_COMP_TYPE, BASE));
        L := LIST (D (SM_INDEX_SUBTYPE_S, ST));
        while not IS_EMPTY (L) loop
	POP (L, X);
	if X.PT /= P or else X.TY not in CLASS_SCALAR or else not CHK_STAT.IS_STATIC_SUBTYPE (X)
	  or else D (SM_RANGE, X).PT /= P or else D (SM_RANGE, X).TY /= DN_RANGE
	then
	  return U_VAL (0);
	end if;
	declare
	  BAS	: constant TREE	:= GET_STATIC_VALUE (D (AS_EXP1, D (SM_RANGE, X)));
	  HAUT	: constant TREE	:= GET_STATIC_VALUE (D (AS_EXP2, D (SM_RANGE, X)));
	begin
	  if BAS = TREE_VOID or else HAUT = TREE_VOID then
	    return U_VAL (0);
	  elsif HAUT >= BAS then
	    NOMBRE := NOMBRE * (HAUT - BAS + U_VAL (1));
	  else
	    return U_VAL (0);
	  end if;
	end;
        end loop;
        return NOMBRE;
      when others =>
        return U_VAL (0);
    end case;
  end TAILLE_MINIMALE_1;

  function TAILLE_MINIMALE (T : TREE) return TREE is
    RESULTAT	: TREE;
  begin
    if PROFONDEUR_TAILLE > 50 then
      return UARITH.U_VAL (0);
    end if;
    PROFONDEUR_TAILLE := PROFONDEUR_TAILLE + 1;
    RESULTAT := TAILLE_MINIMALE_1 (T);
    PROFONDEUR_TAILLE := PROFONDEUR_TAILLE - 1;
    return RESULTAT;
  end TAILLE_MINIMALE;

			------------------
  procedure		RESOLVE_LENGTH_REP		(ATTRIBUTE :TREE; EXP :in out TREE; H :H_TYPE)
  is			------------------
    use PRENAME;
    ATTRIBUTE_ID	: TREE;
    PREFIX	: TREE		:= D( AS_NAME, ATTRIBUTE );
    PREFIX_TYPE	: TREE		:= EVAL_TYPE_MARK( PREFIX );
    TYPESET	: TYPESET_TYPE;
    STATIC_VALUE	: TREE		:= TREE_VOID;
    TYPE_ID	: TREE		:= TREE_VOID;					--| LOT 106
    LEGALE	: BOOLEAN		:= FALSE;					--| PREFIXE LEGAL (TYPE, MEME PARTIE)
    DEJA_FORCE	: BOOLEAN		:= FALSE;					--| OCCURRENCE FORCANTE AVANT LA CLAUSE

  begin
    ATTRIBUTE_ID := EVAL_ATTRIBUTE_IDENTIFIER( ATTRIBUTE );
    PREFIX       := RESOLVE_TYPE_MARK( PREFIX );
    D( AS_NAME, ATTRIBUTE, PREFIX );
    D( SM_EXP_TYPE, ATTRIBUTE, TREE_VOID );
    if  PREFIX.PT = P  and then  PREFIX.TY = DN_SELECTED  then						--| LOT 106 (LRM 13.1, 13.2)
      TYPE_ID := D( SM_DEFN, D( AS_DESIGNATOR, PREFIX ) );
    elsif  PREFIX.PT = P  and then  ( PREFIX.TY = DN_USED_NAME_ID  or else  PREFIX.TY = DN_USED_OBJECT_ID )  then
      TYPE_ID := D( SM_DEFN, PREFIX );
    end if;
    if  ATTRIBUTE_ID /= TREE_VOID  then
      LEGALE := PREFIXE_DE_CLAUSE( ATTRIBUTE, PREFIX, TYPE_ID, PREFIX_TYPE, H );
      DEJA_FORCE := LEGALE  and then  REQ_UTIL.EST_FORCE( PREFIX_TYPE );
    end if;
```

### RESOLVE_LENGTH_REP, SIZE (doublon, statique, taille minimale ; derive d'un prive)

**Ancre**

```ada
	STATIC_VALUE := GET_STATIC_VALUE( EXP );
	if STATIC_VALUE = TREE_VOID  then
	  ERROR( D( LX_SRCPOS, EXP ), "STATIC EXPRESSION REQUIRED" );
	end if;
        end if;

```

**Bloc à remplacer**

```ada
        if  PREFIX_TYPE.TY in CLASS_SCALAR  then
	D( CD_IMPL_SIZE, PREFIX_TYPE, STATIC_VALUE );
        elsif  PREFIX_TYPE.TY = DN_TASK_SPEC  or  PREFIX_TYPE.TY in CLASS_UNCONSTRAINED  then
	D( SM_SIZE, PREFIX_TYPE, STATIC_VALUE );
        end if;
---- 19/7/2026 VMO
	declare											-- LOT 90 : SOUS-TYPE NOMME, VUE
	  VUE	: TREE	:= D( SM_TYPE_SPEC, D( SM_DEFN, D( AS_NAME, ATTRIBUTE ) ) );		-- COMPLETE D'UN PRIVE OU D'UN
	begin											-- INCOMPLET (CD1009H/I/O/P/Q)
```

**Bloc à insérer à la place**

```ada
        if  LEGALE  then										--| LOT 106 (LRM 13.1, 13.2)
	if  DEJA_VU( SIZES_VUS, TYPE_ID )  then
	  ERROR( D( LX_SRCPOS, EXP ), "DUPLICATE LENGTH CLAUSE FOR SIZE (LRM 13.1)" );
	else
	  SIZES_VUS := APPEND( SIZES_VUS, TYPE_ID );
	end if;
	if  not STATIQUE_POUR_TAILLE( D( SM_TYPE_SPEC, TYPE_ID ) )  then
	  ERROR( D( LX_SRCPOS, ATTRIBUTE ), "SIZE CLAUSE FOR A TYPE WITH NONSTATIC CONSTRAINTS (LRM 13.2)" );
	elsif  STATIC_VALUE /= TREE_VOID  then
	  declare
	    use UARITH;
	    MINIMUM	: constant TREE	:= TAILLE_MINIMALE( D( SM_TYPE_SPEC, TYPE_ID ) );
	  begin
	    if  not ( STATIC_VALUE >= MINIMUM )  then
	      ERROR( D( LX_SRCPOS, EXP ), "SIZE TOO SMALL FOR THE TYPE (LRM 13.2)" );
	    end if;
	  end;
	end if;
        end if;

        if  PREFIX_TYPE.TY in CLASS_SCALAR  then
	D( CD_IMPL_SIZE, PREFIX_TYPE, STATIC_VALUE );
        elsif  PREFIX_TYPE.TY = DN_TASK_SPEC  or  PREFIX_TYPE.TY in CLASS_UNCONSTRAINED  then
	D( SM_SIZE, PREFIX_TYPE, STATIC_VALUE );
        end if;
---- 19/7/2026 VMO
	declare											-- LOT 90 : SOUS-TYPE NOMME, VUE
	  VUE	: TREE	:= TREE_VOID;							-- COMPLETE D'UN PRIVE OU D'UN
	begin											-- INCOMPLET (CD1009H/I/O/P/Q)
	  if  TYPE_ID.PT = P  and then  TYPE_ID.TY in CLASS_TYPE_NAME  then				-- LOT 106 : PREFIXE OBJET (bd2a01c)
	    VUE := D( SM_TYPE_SPEC, TYPE_ID );
	  end if;
	  if  ( VUE.TY = DN_PRIVATE  or else  VUE.TY = DN_L_PRIVATE )					-- LOT 106 : DERIVE D'UN PRIVE,
	    and then  D( SM_TYPE_SPEC, VUE ) = TREE_VOID  and then  LEGALE					-- SANS TYPE COMPLET : TAILLE
	  then												-- NOTEE (cd1c04a, cd2a32c)
	    REQ_UTIL.NOTER_TAILLE( TYPE_ID, EXP );							-- (L'EXPRESSION : UNE SEQ_TYPE
												-- NE RANGE QUE DES NOEUDS)
	  end if;
```

### RESOLVE_LENGTH_REP, STORAGE_SIZE (doublon, acces derive)

**Ancre**

```ada
      when STORAGE_SIZE =>
	REQUIRE_INTEGER_TYPE (EXP, TYPESET);
	REQUIRE_UNIQUE_TYPE (EXP, TYPESET);
	EXP := RESOLVE_EXP (EXP, TYPESET);
	if PREFIX_TYPE.TY /= DN_TASK_SPEC and PREFIX_TYPE.TY /= DN_ACCESS then
	  ERROR (D (LX_SRCPOS, ATTRIBUTE), "MUST BE ACCESS OR TASK TYPE");
```

**Bloc à remplacer**

```ada
	else
```

**Bloc à insérer à la place**

```ada
	elsif LEGALE and then DEJA_VU (STOCKAGES_VUS, TYPE_ID) then					--| LOT 106 (LRM 13.1)
	  ERROR (D (LX_SRCPOS, EXP), "DUPLICATE LENGTH CLAUSE FOR STORAGE_SIZE (LRM 13.1)");
	elsif LEGALE and then PREFIX_TYPE.TY = DN_ACCESS and then D (SM_DERIVED, PREFIX_TYPE) /= TREE_VOID then
	  ERROR (D (LX_SRCPOS, ATTRIBUTE), "STORAGE_SIZE CLAUSE FOR A DERIVED ACCESS TYPE (LRM 13.2)");
	else
	  if LEGALE then
	    STOCKAGES_VUS := APPEND (STOCKAGES_VUS, TYPE_ID);
	  end if;
```

### RESOLVE_LENGTH_REP, SMALL (doublon)

**Ancre**

```ada
	  if STATIC_VALUE = TREE_VOID then
	    ERROR (D (LX_SRCPOS, EXP), "STATIC EXPRESSION REQUIRED");
	  end if;
	end if;
	if PREFIX_TYPE.TY /= DN_FIXED then
	  ERROR (D (LX_SRCPOS, ATTRIBUTE), "MUST BE FIXED POINT TYPE");
```

**Bloc à remplacer**

```ada
	else
```

**Bloc à insérer à la place**

```ada
	elsif LEGALE and then DEJA_VU (SMALLS_VUS, TYPE_ID) then					--| LOT 106 (LRM 13.1)
	  ERROR (D (LX_SRCPOS, EXP), "DUPLICATE LENGTH CLAUSE FOR SMALL (LRM 13.1)");
	else
	  if LEGALE then
	    SMALLS_VUS := APPEND (SMALLS_VUS, TYPE_ID);
	  end if;
```

### RESOLVE_LENGTH_REP (occurrence forcante)

**Ancre**

```ada
        when others =>
	ERROR( D( LX_SRCPOS, D( AS_USED_NAME_ID, ATTRIBUTE ) ), "THIS ATTRIBUTE NOT ALLOWED IN LENGTH CLAUSE" );
	EXP := RESOLVE_EXP( EXP, TREE_VOID );
      end case;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  LEGALE  and then  ( DEJA_FORCE  or else  REQ_UTIL.EST_FORCE( PREFIX_TYPE ) )  then			--| LOT 106 (LRM 13.1) : APRES UNE
      ERROR( D( LX_SRCPOS, ATTRIBUTE ), "REPRESENTATION CLAUSE AFTER A FORCING OCCURRENCE OF THE TYPE (LRM 13.1)" );	--| OCCURRENCE FORCANTE, OU EN
    end if;											--| CONTENANT UNE (bd1b06j)

```

### RESOLVE_ENUM_REP (non-enumeration, prefixe, doublon, occurrence forcante)

**Ancre**

```ada
    CHOICE_VALUE	 : TREE;
    CURRENT_VALUE	 : TREE;
    PRIOR_VALUE	 : TREE := TREE_VOID;
    DUMMY_ARRAY_TYPE : TREE;
  begin
    SIMPLE_NAME := RESOLVE_TYPE_MARK (SIMPLE_NAME);
```

**Bloc à remplacer**

```ada
    if ENUM_TYPE.TY /= DN_ENUMERATION then
      DUMMY := RESOLVE_EXP (EXP, TREE_VOID);
      return;
    end if;
```

**Bloc à insérer à la place**

```ada
    if ENUM_TYPE /= TREE_VOID and then ENUM_TYPE.TY /= DN_ENUMERATION then				--| LOT 106 (LRM 13.3)
      ERROR (D (LX_SRCPOS, SIMPLE_NAME), "ENUMERATION REPRESENTATION CLAUSE FOR A TYPE THAT IS NOT AN ENUMERATION TYPE");
    end if;
    if ENUM_TYPE.TY /= DN_ENUMERATION then
      DUMMY := RESOLVE_EXP (EXP, TREE_VOID);
      return;
    end if;
    if SIMPLE_NAME.PT = P and then SIMPLE_NAME.TY = DN_USED_NAME_ID then				--| LOT 106 (LRM 13.1) : PREFIXE, DOUBLON
      declare
        TYPE_ID	: constant TREE	:= D (SM_DEFN, SIMPLE_NAME);
      begin
        if not PREFIXE_DE_CLAUSE (SIMPLE_NAME, SIMPLE_NAME, TYPE_ID, ENUM_TYPE, H) then
	DUMMY := RESOLVE_EXP (EXP, TREE_VOID);
	return;
        elsif DEJA_VU (ENUMS_VUS, TYPE_ID) then
	ERROR (D (LX_SRCPOS, EXP), "DUPLICATE ENUMERATION REPRESENTATION CLAUSE (LRM 13.1)");
        else
	ENUMS_VUS := APPEND (ENUMS_VUS, TYPE_ID);
        end if;
      end;
    end if;
    if REQ_UTIL.EST_FORCE (ENUM_TYPE) then								--| LOT 106 (LRM 13.1)
      ERROR (D (LX_SRCPOS, SIMPLE_NAME), "REPRESENTATION CLAUSE AFTER A FORCING OCCURRENCE OF THE TYPE (LRM 13.1)");
    end if;
```

### RESOLVE_ADDRESS_REP (entree d'interruption : parametres in)

**Ancre**

```ada
        end if;
      when DN_ENTRY_ID =>
        SIMPLE_NAME := RESOLVE_NAME (SIMPLE_NAME, NAME_ID);
        if D (SM_SPEC, NAME_ID).TY = DN_ENTRY and then D (AS_DISCRETE_RANGE, D (SM_SPEC, NAME_ID)) /= TREE_VOID then
	ERROR (D (LX_SRCPOS, SIMPLE_NAME), "ADDRESS FOR ENTRY FAMILY");
	NAME_ID := TREE_VOID;
```

**Bloc à insérer après l'ancre**

```ada
        elsif D (SM_SPEC, NAME_ID).TY = DN_ENTRY and then D (AS_PARAM_S, D (SM_SPEC, NAME_ID)) /= TREE_VOID then
	declare										--| LOT 106 (LRM 13.5.1) : ENTREE
	  PARAMS	: SEQ_TYPE	:= LIST (D (AS_PARAM_S, D (SM_SPEC, NAME_ID)));	--| D'INTERRUPTION : PARAMETRES IN
	  PARAM	: TREE;								--| SEULEMENT (bd5101a)
	begin
	  while not IS_EMPTY (PARAMS) loop
	    POP (PARAMS, PARAM);
	    if PARAM.TY = DN_OUT or else PARAM.TY = DN_IN_OUT then
	      ERROR (D (LX_SRCPOS, SIMPLE_NAME), "ADDRESS CLAUSE FOR AN ENTRY WITH OUT OR IN OUT PARAMETERS (LRM 13.5.1)");
	      NAME_ID := TREE_VOID;
	      exit;
	    end if;
	  end loop;
	end;
```

### VARIANTE_DE, ENTIER, BITS_DE (nouvelles)

**Ancre**

```ada
      when CLASS_TYPE_NAME =>
        D (SM_ADDRESS, D (SM_TYPE_SPEC, NAME_ID), EXP);
      when others =>
        null;
    end case;
  end RESOLVE_ADDRESS_REP;
```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 106 (LRM 13.4) : VARIANTE LA PLUS INTERNE QUI CONTIENT LE COMPOSANT ID (TREE_VOID : PARTIE
      --|	FIXE).  DEUX COMPOSANTS DE VARIANTES DIFFERENTES PEUVENT PARTAGER LEUR PLACE ; SINON, NON.
  function VARIANTE_DE (COMP_LIST : TREE; ID : TREE; DANS : TREE) return TREE is
    DECLS	: SEQ_TYPE;
    DECL	: TREE;
    NOMS	: SEQ_TYPE;
    NOM	: TREE;
    VARIANT_PART	: TREE;
    VARIANTS	: SEQ_TYPE;
    VARIANT	: TREE;
    R	: TREE;
  begin
    if COMP_LIST = TREE_VOID or else COMP_LIST.PT /= P or else COMP_LIST.TY /= DN_COMP_LIST then
      return TREE_NIL;
    end if;
    if D (AS_DECL_S, COMP_LIST) /= TREE_VOID then
      DECLS := LIST (D (AS_DECL_S, COMP_LIST));
      while not IS_EMPTY (DECLS) loop
        POP (DECLS, DECL);
        if DECL.TY = DN_VARIABLE_DECL then
	NOMS := LIST (D (AS_SOURCE_NAME_S, DECL));
	while not IS_EMPTY (NOMS) loop
	  POP (NOMS, NOM);
	  if NOM = ID then
	    return DANS;
	  end if;
	end loop;
        end if;
      end loop;
    end if;
    VARIANT_PART := D (AS_VARIANT_PART, COMP_LIST);
    if VARIANT_PART.PT = P and then VARIANT_PART.TY = DN_VARIANT_PART then
      VARIANTS := LIST (D (AS_VARIANT_S, VARIANT_PART));
      while not IS_EMPTY (VARIANTS) loop
        POP (VARIANTS, VARIANT);
        if VARIANT.TY = DN_VARIANT then
	R := VARIANTE_DE (D (AS_COMP_LIST, VARIANT), ID, VARIANT);
	if R /= TREE_NIL then
	  return R;
	end if;
        end if;
      end loop;
    end if;
    return TREE_NIL;									--| PAS ICI
  end VARIANTE_DE;

  function ENTIER (V : TREE) return BOOLEAN is						--| VALEUR ENTIERE (PAS UN REEL)
  begin
    return V.PT = HI or else (V.PT = P and then V.TY = DN_NUM_VAL);
  end ENTIER;

      --|	PREMIER ET DERNIER BITS D'UNE CLAUSE DE COMPOSANT RESOLUE, SI STATIQUES.
  procedure BITS_DE (COMP_REP : TREE; PREMIER, DERNIER : out INTEGER; STATIQUE : out BOOLEAN) is
    use UARITH;
    POS	: constant TREE	:= GET_STATIC_VALUE (D (AS_EXP, COMP_REP));
    PLAGE	: constant TREE	:= D (AS_RANGE, COMP_REP);
  begin
    PREMIER := 0;
    DERNIER := 0;
    STATIQUE := FALSE;
    if POS = TREE_VOID or else PLAGE.PT /= P or else PLAGE.TY /= DN_RANGE
      or else GET_STATIC_VALUE (D (AS_EXP1, PLAGE)) = TREE_VOID or else GET_STATIC_VALUE (D (AS_EXP2, PLAGE)) = TREE_VOID
      or else not ENTIER (POS) or else not ENTIER (GET_STATIC_VALUE (D (AS_EXP1, PLAGE)))
      or else not ENTIER (GET_STATIC_VALUE (D (AS_EXP2, PLAGE)))
    then
      return;
    end if;
    if not (POS <= U_VAL (100_000)) or else not (POS >= U_VAL (0))
      or else not (GET_STATIC_VALUE (D (AS_EXP1, PLAGE)) <= U_VAL (100_000))
      or else not (GET_STATIC_VALUE (D (AS_EXP2, PLAGE)) <= U_VAL (100_000))
    then
      return;
    end if;
    PREMIER := U_POS (POS) * 8 + U_POS (GET_STATIC_VALUE (D (AS_EXP1, PLAGE)));
    DERNIER := U_POS (POS) * 8 + U_POS (GET_STATIC_VALUE (D (AS_EXP2, PLAGE)));
    STATIQUE := U_POS (GET_STATIC_VALUE (D (AS_EXP2, PLAGE))) >= U_POS (GET_STATIC_VALUE (D (AS_EXP1, PLAGE)));
  end BITS_DE;

```

### RESOLVE_RECORD_REP (declarations)

**Ancre**

```ada
    REP_NAME   : TREE;
    REP_EXP    : TREE;
    REP_RANGE  : TREE;
    IS_SUBTYPE : Boolean;
    DEFLIST    : SEQ_TYPE;
    DEF	     : TREE;
```

**Bloc à remplacer**

```ada
  begin
    FIND_DIRECT_VISIBILITY (SIMPLE_NAME, DEFSET);
    REQUIRE_UNIQUE_DEF (SIMPLE_NAME, DEFSET);
    NAME_ID := GET_THE_ID (DEFSET);
    if NAME_ID.TY not in CLASS_TYPE_NAME or else GET_BASE_TYPE (NAME_ID).TY /= DN_RECORD then
      NAME_ID := TREE_VOID;
      ERROR (D (LX_SRCPOS, SIMPLE_NAME), "MUST BE RECORD TYPE");
      RECORD_DEF := TREE_VOID;
    else
      NAME_TYPE  := GET_BASE_TYPE (NAME_ID);
      RECORD_DEF := GET_DEF (HEAD (DEFSET));
```

**Bloc à insérer à la place**

```ada
    COMPOSANTS_VUS : SEQ_TYPE := (TREE_NIL, TREE_NIL);				--| LOT 106 : UNE CLAUSE PAR COMPOSANT
    CLAUSES_VUES   : SEQ_TYPE := (TREE_NIL, TREE_NIL);				--| CLAUSES DE COMPOSANT RESOLUES
  begin
    FIND_DIRECT_VISIBILITY (SIMPLE_NAME, DEFSET);
    REQUIRE_UNIQUE_DEF (SIMPLE_NAME, DEFSET);
    NAME_ID := GET_THE_ID (DEFSET);
    if NAME_ID.TY not in CLASS_TYPE_NAME or else GET_BASE_TYPE (NAME_ID).TY /= DN_RECORD then
      NAME_ID := TREE_VOID;
      ERROR (D (LX_SRCPOS, SIMPLE_NAME), "MUST BE RECORD TYPE");
      RECORD_DEF := TREE_VOID;
    else
      NAME_TYPE  := GET_BASE_TYPE (NAME_ID);
      RECORD_DEF := GET_DEF (HEAD (DEFSET));
      if not PREFIXE_DE_CLAUSE (SIMPLE_NAME, SIMPLE_NAME, NAME_ID, NAME_TYPE, H) then			--| LOT 106 (LRM 13.1)
        null;
      elsif DEJA_VU (RECORDS_VUS, NAME_ID) then
        ERROR (D (LX_SRCPOS, SIMPLE_NAME), "DUPLICATE RECORD REPRESENTATION CLAUSE (LRM 13.1)");
      else
        RECORDS_VUS := APPEND (RECORDS_VUS, NAME_ID);
        if REQ_UTIL.EST_FORCE (NAME_TYPE) then
	ERROR (D (LX_SRCPOS, SIMPLE_NAME), "REPRESENTATION CLAUSE AFTER A FORCING OCCURRENCE OF THE TYPE (LRM 13.1)");
        end if;
      end if;
```

### RESOLVE_RECORD_REP (prefixe, doublon, forcage ; composant : doublon, statique)

**Ancre**

```ada
	    D (SM_DEFN, REP_NAME, D (XD_SOURCE_NAME, DEF));
	    exit;
	  end if;
	end loop;
	if D (SM_DEFN, REP_NAME) = TREE_VOID then
	  ERROR (D (LX_SRCPOS, REP_NAME), "NOT A COMPONENT OF RECORD");
```

**Bloc à remplacer**

```ada
	end if;
        end if;

        EVAL_EXP_TYPES (REP_EXP, TYPESET);
        REQUIRE_INTEGER_TYPE (REP_EXP, TYPESET);
        REQUIRE_UNIQUE_TYPE (REP_EXP, TYPESET);
        REP_EXP := RESOLVE_EXP (REP_EXP, TYPESET);
```

**Bloc à insérer à la place**

```ada
	elsif DEJA_VU (COMPOSANTS_VUS, D (SM_DEFN, REP_NAME)) then					--| LOT 106 (LRM 13.4)
	  ERROR (D (LX_SRCPOS, REP_NAME), "SECOND COMPONENT CLAUSE FOR THE SAME COMPONENT (LRM 13.4)");
	else
	  COMPOSANTS_VUS := APPEND (COMPOSANTS_VUS, D (SM_DEFN, REP_NAME));
	  if not STATIQUE_POUR_TAILLE (D (SM_OBJ_TYPE, D (SM_DEFN, REP_NAME))) then
	    ERROR (D (LX_SRCPOS, REP_NAME), "COMPONENT CLAUSE FOR A COMPONENT WITH NONSTATIC CONSTRAINTS (LRM 13.4)");
	  end if;
	end if;
        end if;

        EVAL_EXP_TYPES (REP_EXP, TYPESET);
        REQUIRE_INTEGER_TYPE (REP_EXP, TYPESET);
        REQUIRE_UNIQUE_TYPE (REP_EXP, TYPESET);
        REP_EXP := RESOLVE_EXP (REP_EXP, TYPESET);
        if not IS_EMPTY (TYPESET) and then GET_STATIC_VALUE (REP_EXP) = TREE_VOID then			--| LOT 106 (LRM 13.4)
	ERROR (D (LX_SRCPOS, REP_EXP), "STATIC EXPRESSION REQUIRED FOR THE POSITION");
        end if;
```

### RESOLVE_RECORD_REP (position statique ; recouvrement)

**Ancre**

```ada
	ERROR (D (LX_SRCPOS, REP_RANGE), "STATIC RANGE REQUIRED");
        end if;

        D (AS_NAME, COMP_REP, REP_NAME);
        D (AS_EXP, COMP_REP, REP_EXP);
        D (AS_RANGE, COMP_REP, REP_RANGE);
```

**Bloc à insérer après l'ancre**

```ada

        if NAME_ID /= TREE_VOID and then D (SM_DEFN, REP_NAME) /= TREE_VOID then			--| LOT 106 (LRM 13.4) : PAS DE
	declare										--| RECOUVREMENT ENTRE COMPOSANTS
	  P1, D1, P2, D2	: INTEGER;							--| QUI COEXISTENT (bd4009a)
	  S1, S2		: BOOLEAN;
	  AUTRES		: SEQ_TYPE	:= CLAUSES_VUES;
	  AUTRE		: TREE;
	  V1, V2		: TREE;
	  COMPS		: constant TREE	:= D (SM_COMP_LIST, GET_BASE_STRUCT (NAME_TYPE));
	begin
	  BITS_DE (COMP_REP, P1, D1, S1);
	  if S1 then
	    V1 := VARIANTE_DE (COMPS, D (SM_DEFN, REP_NAME), TREE_VOID);
	    if V1 = TREE_NIL then  V1 := TREE_VOID;  end if;				--| DISCRIMINANT : PARTIE FIXE
	    while not IS_EMPTY (AUTRES) loop
	      POP (AUTRES, AUTRE);
	      BITS_DE (AUTRE, P2, D2, S2);
	      if S2 and then P1 <= D2 and then P2 <= D1 then
	        V2 := VARIANTE_DE (COMPS, D (SM_DEFN, D (AS_NAME, AUTRE)), TREE_VOID);
	        if V2 = TREE_NIL then  V2 := TREE_VOID;  end if;
	        if V1 = V2 or else V1 = TREE_VOID or else V2 = TREE_VOID then
		ERROR (D (LX_SRCPOS, REP_NAME), "OVERLAPPING STORAGE FOR COMPONENTS (LRM 13.4)");
		exit;
	        end if;
	      end if;
	    end loop;
	    CLAUSES_VUES := APPEND (CLAUSES_VUES, COMP_REP);
	  end if;
	end;
        end if;
```


## `idl-sem_phase-req_util.adb`

### REQ_UTIL : etat (types forces, tailles notees)

**Ancre**

```ada
  ACTUELS_EN_ATTENTE	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| TRIPLETS (SPEC DU FORMEL, ACTUEL, SON TYPE)

  PROFONDEUR_NONLIMITED	: NATURAL	:= 0;						--| LOT 95 : TYPES CIRCULAIRES (b33001a)
  PROFONDEUR_ATTENTE	: NATURAL	:= 0;						--| LOT 95 : EST_EN_ATTENTE
  DIFFEREES		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| LOT 102 : COUPLES (CONSTANTE DIFFEREE,
											--| DEFINITION DE SA MARQUE)
```

**Bloc à insérer après l'ancre**

```ada
  type TABLE_FORCES	is array (0 .. 1020) of SEQ_TYPE;					--| LOT 106 : TYPES (DE BASE, VUE COMPLETE)
  FORCES		: TABLE_FORCES	:= (others => (TREE_NIL, TREE_NIL));			--| DEJA FORCES (LRM 13.1), RANGES PAR
  PROFONDEUR_FORCAGE	: NATURAL	:= 0;						--| PAGE ET LIGNE DU NOEUD
  TAILLES_NOTEES	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| LOT 106 : COUPLES (TYPE, SIZE) DES
											--| DERIVES D'UN PRIVE (PAS DE CD_IMPL_SIZE)
```

### CLE_FORCAGE, EST_FORCE, FORCER, NOTER_TAILLE, TAILLE_NOTEE, FORCER_MARQUE, FORCER_PAR_EXPRESSION (nouvelles)

**Ancre**

```ada
        exit;
      end if;
    end loop;
    return ST;
  end VUE_SCALAIRE;

```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 106 (LRM 13.1) : UNE CLAUSE DE REPRESENTATION D'UN TYPE NE SUIT PAS UNE OCCURRENCE FORCANTE
      --|	DU TYPE, D'UN DE SES SOUS-TYPES OU D'UN TYPE QUI A UN SOUS-COMPOSANT DU TYPE : DECLARATION D'OBJET
      --|	(VARIABLE, CONSTANTE NON DIFFEREE, OBJET FORMEL GENERIQUE), NOM DE TYPE DANS UNE EXPRESSION
      --|	(QUALIFICATION, CONVERSION, APPARTENANCE, PREFIXE D'ATTRIBUT, ALLOCATEUR), PARTIE FORMELLE
      --|	GENERIQUE, ACTUEL D'INSTANCIATION.  FORCER UN COMPOSITE FORCE SES COMPOSANTS, SES DISCRIMINANTS
      --|	ET SES INDICES.  LES TYPES SONT NOTES PAR LEUR TYPE DE BASE, VUE COMPLETE.
  function CLE_FORCAGE (T : TREE) return TREE is
    B	: TREE;
  begin
    if T = TREE_VOID or else T.PT /= P or else T.TY not in CLASS_TYPE_SPEC then
      return TREE_VOID;
    end if;
    B := VUE_SCALAIRE (GET_BASE_TYPE (T));
    if B = TREE_VOID or else B.PT /= P or else B.TY not in CLASS_TYPE_SPEC then
      return TREE_VOID;
    end if;
    B := GET_BASE_TYPE (B);
    if B = TREE_VOID or else B.PT /= P or else B.TY not in CLASS_TYPE_SPEC then
      return TREE_VOID;
    end if;
    return B;
  end CLE_FORCAGE;

  function INDICE_FORCAGE (K : TREE) return INTEGER is
  begin
    return (INTEGER (K.PG) * 128 + INTEGER (K.LN)) mod 1021;
  end INDICE_FORCAGE;

  function EST_FORCE (T : TREE) return BOOLEAN is
    K	: constant TREE	:= CLE_FORCAGE (T);
    SEQ	: SEQ_TYPE;
    X	: TREE;
  begin
    if K = TREE_VOID then
      return FALSE;
    end if;
    SEQ := FORCES (INDICE_FORCAGE (K));
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X = K then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end EST_FORCE;

  procedure FORCER (T : TREE) is
    K	: constant TREE	:= CLE_FORCAGE (T);
    SEQ	: SEQ_TYPE;
    X	: TREE;

    procedure FORCER_DECLS (DECLS : TREE) is						--| COMPOSANTS OU DISCRIMINANTS
      L	: SEQ_TYPE;
      DECL	: TREE;
    begin
      if DECLS = TREE_VOID or else DECLS.PT /= P then
        return;
      end if;
      L := LIST (DECLS);
      while not IS_EMPTY (L) loop
        POP (L, DECL);
        if (DECL.TY = DN_VARIABLE_DECL or else DECL.TY = DN_DSCRMT_DECL)
          and then not IS_EMPTY (LIST (D (AS_SOURCE_NAME_S, DECL)))
        then
	FORCER (D (SM_OBJ_TYPE, HEAD (LIST (D (AS_SOURCE_NAME_S, DECL)))));
        end if;
      end loop;
    end FORCER_DECLS;

    procedure FORCER_COMP_LIST (COMP_LIST : TREE) is
      VARIANT_PART	: TREE;
      VARIANTS	: SEQ_TYPE;
      VARIANT	: TREE;
    begin
      if COMP_LIST = TREE_VOID or else COMP_LIST.PT /= P or else COMP_LIST.TY /= DN_COMP_LIST then
        return;
      end if;
      FORCER_DECLS (D (AS_DECL_S, COMP_LIST));
      VARIANT_PART := D (AS_VARIANT_PART, COMP_LIST);
      if VARIANT_PART.PT = P and then VARIANT_PART.TY = DN_VARIANT_PART then
        VARIANTS := LIST (D (AS_VARIANT_S, VARIANT_PART));
        while not IS_EMPTY (VARIANTS) loop
	POP (VARIANTS, VARIANT);
	if VARIANT.TY = DN_VARIANT then
	  FORCER_COMP_LIST (D (AS_COMP_LIST, VARIANT));
	end if;
        end loop;
      end if;
    end FORCER_COMP_LIST;

  begin
    if K = TREE_VOID or else PROFONDEUR_FORCAGE > 100 or else EST_FORCE (K) then
      return;
    end if;
    FORCES (INDICE_FORCAGE (K)) := APPEND (FORCES (INDICE_FORCAGE (K)), K);
    PROFONDEUR_FORCAGE := PROFONDEUR_FORCAGE + 1;
    case K.TY is
      when DN_ARRAY =>
        FORCER (D (SM_COMP_TYPE, K));
        if D (SM_INDEX_S, K) /= TREE_VOID then
	SEQ := LIST (D (SM_INDEX_S, K));
	while not IS_EMPTY (SEQ) loop
	  POP (SEQ, X);
	  if X.PT = P and then A_ATTRIBUT (SM_TYPE_SPEC, X) then
	    FORCER (D (SM_TYPE_SPEC, X));
	  end if;
	end loop;
        end if;
      when DN_RECORD =>
        if A_ATTRIBUT (SM_DISCRIMINANT_S, K) then
	FORCER_DECLS (D (SM_DISCRIMINANT_S, K));
        end if;
        FORCER_COMP_LIST (D (SM_COMP_LIST, K));
      when others =>
        null;
    end case;
    PROFONDEUR_FORCAGE := PROFONDEUR_FORCAGE - 1;
  end FORCER;

      --|	LOT 106 : LA CLAUSE T'SIZE D'UN TYPE DERIVE D'UN PRIVE (VUE PRIVEE SANS TYPE COMPLET, SANS
      --|	CD_IMPL_SIZE) EST NOTEE ICI ; T'SIZE EST PLIE D'APRES ELLE (ATT_WALK), SINON L'EXPANSEUR LIRAIT
      --|	LA TAILLE DU PARENT (cd1c04a, cd2a32c/g).
  procedure NOTER_TAILLE (ID, VALEUR : TREE) is
  begin
    if ID /= TREE_VOID and then ID.PT = P and then VALEUR /= TREE_VOID and then VALEUR.PT = P then
      TAILLES_NOTEES := APPEND (TAILLES_NOTEES, ID);
      TAILLES_NOTEES := APPEND (TAILLES_NOTEES, VALEUR);
    end if;
  end NOTER_TAILLE;

  function TAILLE_NOTEE (ID : TREE) return TREE is
    SEQ	: SEQ_TYPE	:= TAILLES_NOTEES;
    X, V	: TREE;
  begin
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      POP (SEQ, V);
      if X = ID then
        return V;
      end if;
    end loop;
    return TREE_VOID;
  end TAILLE_NOTEE;

  procedure FORCER_MARQUE (NOM : TREE) is							--| NOM DE TYPE (ACTUEL GENERIQUE),
    DEFN	: TREE	:= TREE_VOID;							--| SANS SUPPOSER QU'IL EN SOIT UN
  begin
    if NOM.PT = P and then NOM.TY = DN_USED_NAME_ID then
      DEFN := D (SM_DEFN, NOM);
    elsif NOM.PT = P and then NOM.TY = DN_SELECTED and then D (AS_DESIGNATOR, NOM).PT = P
      and then D (AS_DESIGNATOR, NOM).TY = DN_USED_NAME_ID
    then
      DEFN := D (SM_DEFN, D (AS_DESIGNATOR, NOM));
    end if;
    if DEFN.PT = P and then DEFN.TY in CLASS_TYPE_NAME then
      FORCER (D (SM_TYPE_SPEC, DEFN));
    end if;
  end FORCER_MARQUE;

  procedure FORCER_PAR_EXPRESSION (E : TREE) is
    PREFIXE	: TREE;
    DEFN	: TREE	:= TREE_VOID;
  begin
    if E = TREE_VOID or else E.PT /= P then
      return;
    end if;
    case E.TY is
      when DN_QUALIFIED | DN_CONVERSION =>
        FORCER (D (SM_EXP_TYPE, E));
      when DN_TYPE_MEMBERSHIP =>
        FORCER_MARQUE (D (AS_NAME, E));
      when DN_SUBTYPE_ALLOCATOR =>
        FORCER (D (SM_DESIG_TYPE, E));
      when DN_ATTRIBUTE =>
        PREFIXE := D (AS_NAME, E);
        if PREFIXE.PT = P and then PREFIXE.TY = DN_ATTRIBUTE then				--| T'BASE'FIRST
	PREFIXE := D (AS_NAME, PREFIXE);
        end if;
        if PREFIXE.PT = P and then PREFIXE.TY = DN_SELECTED then
	PREFIXE := D (AS_DESIGNATOR, PREFIXE);
        end if;
        if PREFIXE.PT = P and then (PREFIXE.TY = DN_USED_NAME_ID or else PREFIXE.TY = DN_USED_OBJECT_ID) then
	DEFN := D (SM_DEFN, PREFIXE);
        end if;
        if DEFN.PT = P and then DEFN.TY in CLASS_TYPE_NAME then
	FORCER (D (SM_TYPE_SPEC, DEFN));
        end if;
      when others =>
        null;
    end case;
  end FORCER_PAR_EXPRESSION;

```


## `idl-sem_phase.adb`

### REQ_UTIL : specifications

**Ancre**

```ada
    procedure CONTROLER_OTHERS			( EXP, CONTEXTE :TREE; SANS_CONTEXTE :BOOLEAN := FALSE );	--| LOT 99 (LRM 4.3.2)
    procedure VERIFIER_INCOMPLETS		( DECL_S :TREE; SITE :TREE := TREE_VOID );		--| LOT 100 (LRM 3.8.1)
    procedure VERIFIER_CORPS			( DECL_S, ITEM_S, SITE :TREE );			--| LOT 102 (LRM 3.9, 7.3, 9.1)
    procedure NOTER_CORPS			( ID :TREE );					--| LOT 102 : SOUS-PROGRAMME A CORPS
    procedure CONTROLER_CHOIX_DISCRETS	( ELEMS, DOMAINE :TREE );			--| LOT 102 (LRM 3.7.3, 5.4)
    function  DOMAINE_DU_CASE			( EXP :TREE )		return TREE;		--| LOT 102 (LRM 5.4)
```

**Bloc à remplacer**

```ada
    function  VUE_SCALAIRE			( T :TREE )		return TREE;		--| LOT 104 : VUE COMPLETE D'UN PRIVE
```

**Bloc à insérer à la place**

```ada
    function  VUE_SCALAIRE			( T :TREE )		return TREE;
    procedure FORCER			( T :TREE );					--| LOT 106 : OCCURRENCE FORCANTE DU TYPE
    function  EST_FORCE			( T :TREE )		return BOOLEAN;		--| (LRM 13.1) ; PLUS DE CLAUSE DE
    procedure FORCER_PAR_EXPRESSION		( E :TREE );					--| REPRESENTATION ENSUITE
    procedure FORCER_MARQUE			( NOM :TREE );					--| ACTUEL D'INSTANCIATION
    procedure NOTER_TAILLE			( ID, VALEUR :TREE );				--| LOT 106 : T'SIZE D'UN DERIVE
    function  TAILLE_NOTEE			( ID :TREE )		return TREE;		--| D'UN PRIVE (cd1c04a, cd2a32c)		--| LOT 104 : VUE COMPLETE D'UN PRIVE
```


## `tests_TLALOC/legal106.ada`

### Nouveau temoin (tests_TLALOC/legal106.ada, fichier entier)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
-- LEGAL106 : lot 106.
--   Programme legal que les controles des clauses de representation ajoutes
--   au lot 106 doivent accepter (LRM 13.1 a 13.5), et qui exerce les
--   corrections de l'expanseur du lot :
--   clauses apres des occurrences non forcantes (declaration de type, de
--   sous-type, de composant, specification de sous-programme sans valeur
--   par defaut) ; tailles minimales legales (enumeration a valeurs de
--   representation, entier non signe, fixe dont la borne superieure est a
--   un small au-dela du champ, acces) ; clauses d'enumeration et de record
--   dans la partie privee pour un type de la partie visible ;
--   expanseur : T'SIZE d'un derive d'un prive a clause propre, 'SIZE d'un
--   composant a sous-type anonyme, A (I)'FIRST et A (I)'LENGTH pour un
--   composant d'acces a un tableau non contraint, 2 ** N.
WITH REPORT; USE REPORT;
PROCEDURE LEGAL106 IS

     TYPE COULEUR IS (ROUGE, VERT, BLEU, NOIR);
     SUBTYPE CLAIRE IS COULEUR RANGE ROUGE .. BLEU;
     TYPE TABLE_C IS ARRAY (1 .. 3) OF CLAIRE;
     PROCEDURE PEINDRE (C : COULEUR);
     FOR COULEUR USE (ROUGE => 1, VERT => 2, BLEU => 4, NOIR => 7);
     FOR COULEUR'SIZE USE 3;

     TYPE OCTET IS RANGE 0 .. 127;
     FOR OCTET'SIZE USE 7;

     TYPE FIXE IS DELTA 2.0 ** (-4) RANGE 0.0 .. 8.0;
     FOR FIXE'SIZE USE 7;

     TYPE PTR_S IS ACCESS STRING;
     FOR PTR_S'SIZE USE 64;
     FOR PTR_S'STORAGE_SIZE USE 1024;

     PACKAGE P IS
          TYPE PRIVE IS PRIVATE;
          TYPE ETAT IS (ARRET, MARCHE);
          FUNCTION VALEUR RETURN PRIVE;
     PRIVATE
          TYPE PRIVE IS RANGE -63 .. 63;
          FOR ETAT USE (ARRET => 0, MARCHE => 5);
     END P;
     USE P;

     TYPE DERIVE IS NEW PRIVE;
     FOR DERIVE'SIZE USE 7;

     TYPE REC IS
          RECORD
               N : INTEGER RANGE 0 .. 127 := 127;
          END RECORD;

     TYPE TAB_P IS ARRAY (1 .. 2) OF PTR_S;

     T  : TABLE_C := (ROUGE, VERT, BLEU);
     O  : OCTET := 100;
     F  : FIXE := 7.5;
     E  : ETAT := MARCHE;
     R  : REC;
     AP : TAB_P := (NEW STRING'("ABC"), NEW STRING'("DEFGH"));
     N  : INTEGER := IDENT_INT (0);

     PACKAGE BODY P IS
          FUNCTION VALEUR RETURN PRIVE IS
          BEGIN
               RETURN 42;
          END VALEUR;
     END P;

     PROCEDURE PEINDRE (C : COULEUR) IS
     BEGIN
          IF C /= NOIR THEN
               FAILED ("PEINDRE");
          END IF;
     END PEINDRE;

BEGIN
     TEST ("LEGAL106", "CLAUSES DE REPRESENTATION, LOT 106");

     PEINDRE (NOIR);
     IF T (3) /= BLEU OR COULEUR'POS (NOIR) /= 3 THEN
          FAILED ("ENUMERATION REPRESENTEE");
     END IF;
     IF COULEUR'SIZE /= 3 OR OCTET'SIZE /= 7 OR FIXE'SIZE /= 7 THEN
          FAILED ("TAILLES");
     END IF;
     IF O /= 100 OR F /= 7.5 OR E /= MARCHE THEN
          FAILED ("VALEURS");
     END IF;
     IF DERIVE'SIZE /= 7 THEN
          FAILED ("DERIVE D'UN PRIVE :" & INTEGER'IMAGE (DERIVE'SIZE));
     END IF;
     IF R.N'SIZE < 7 THEN
          FAILED ("COMPOSANT A SOUS-TYPE ANONYME");
     END IF;
     IF AP (1)'FIRST /= 1 OR AP (2)'LAST /= 5 OR AP (2)'LENGTH /= 5 THEN
          FAILED ("A (I)'FIRST, ACCES A UN TABLEAU");
     END IF;
     IF 2 ** N /= 1 OR 2 ** (N + 3) /= 8 THEN
          FAILED ("2 ** N");
     END IF;

     RESULT;
END LEGAL106;
```

