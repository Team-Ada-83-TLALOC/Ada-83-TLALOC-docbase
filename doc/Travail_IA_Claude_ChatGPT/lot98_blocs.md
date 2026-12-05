# Lot 98 : goto, exit, return ; lecture d'un parametre out ; expressions statiques

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `bin/text_io.adb`

### DIV_MOD : formel R en in out (LRM 6.2)

**Ancre**

```ada
      ------------------------------------------------------------------

      procedure DIV_MOD
        ( NUMERATOR   : in  BIG;
          DENOMINATOR : in  BIG;
          Q           : out LONG_INTEGER;
```

**Bloc à remplacer**

```ada
          R           : out BIG )
```

**Bloc à insérer à la place**

```ada
          R           : in out BIG )
```


## `expander-declarations-types_decls.adb`

### STATIC_BOUND_VALUE : variable locale TROUVE

**Ancre**

```ada
	-- la LECTURE est licite -- l'espece fixe son jeu d'attributs
	-- (diana.idl) et D est stricte. D'ou : case sur l'espece, chaque
	-- D(...) couvert. En particulier used_name_id / used_op ne portent
	-- PAS sm_value : on passe par sm_defn.

      DEFN	: TREE;
```

**Bloc à insérer après l'ancre**

```ada
      TROUVE	: BOOLEAN;										--| LOT 98 : OK EST OUT, NON LU (LRM 6.2)
```

### STATIC_BOUND_VALUE : OK n'est plus relu

**Ancre**

```ada
      VAL := 0;
      OK  := FALSE;

      case  BOUND.TY  is

      when  DN_NUMERIC_LITERAL  |  DN_CONVERSION  |  DN_PARENTHESIZED  |  DN_FUNCTION_CALL =>			-- especes portant sm_value
```

**Bloc à remplacer**

```ada
	LIRE_SM_VALUE( BOUND, VAL, OK );
	if  OK  then  return;  end if;

	if  BOUND.TY = DN_CONVERSION  or else  BOUND.TY = DN_PARENTHESIZED  then
	  STATIC_BOUND_VALUE( D( AS_EXP, BOUND ), VAL, OK );						-- conversion entiere statique :
												-- valeur inchangee (LRM 4.6)
	elsif  BOUND.TY = DN_FUNCTION_CALL  then
	  FOLD_BLTN_CALL( BOUND, VAL, OK );
	end if;

      when  DN_USED_NAME_ID | DN_USED_OP								-- PAS de sm_value ici : via sm_defn
	| DN_USED_OBJECT_ID | DN_USED_CHAR  =>								-- USED_OBJECT : sm_defn ET sm_value

	if  BOUND.TY in CLASS_USED_OBJECT  then								-- eux seuls portent sm_value
	  LIRE_SM_VALUE( BOUND, VAL, OK );
	  if  OK  then  return;  end if;
```

**Bloc à insérer à la place**

```ada
	LIRE_SM_VALUE( BOUND, VAL, TROUVE );
	OK := TROUVE;
	if  TROUVE  then  return;  end if;

	if  BOUND.TY = DN_CONVERSION  or else  BOUND.TY = DN_PARENTHESIZED  then
	  STATIC_BOUND_VALUE( D( AS_EXP, BOUND ), VAL, OK );						-- conversion entiere statique :
												-- valeur inchangee (LRM 4.6)
	elsif  BOUND.TY = DN_FUNCTION_CALL  then
	  FOLD_BLTN_CALL( BOUND, VAL, OK );
	end if;

      when  DN_USED_NAME_ID | DN_USED_OP								-- PAS de sm_value ici : via sm_defn
	| DN_USED_OBJECT_ID | DN_USED_CHAR  =>								-- USED_OBJECT : sm_defn ET sm_value

	if  BOUND.TY in CLASS_USED_OBJECT  then								-- eux seuls portent sm_value
	  LIRE_SM_VALUE( BOUND, VAL, TROUVE );
	  OK := TROUVE;
	  if  TROUVE  then  return;  end if;
```


## `idl-sem_phase-aggreso.adb`

### Choix d'agrégat : valeur statique au sens de 4.9

**Ancre**

```ada

		    -- REUSE EXP AS VALUE OF STATIC CHOICE
		    -- COMPUTE FIRST STATIC VALUE FOR CHOICE
      CHOICE := AGGREGATE_ARRAY (II).CHOICE;
      if CHOICE.TY = DN_CHOICE_EXP then
			  -- (IT'S A CHOICE_EXP)
```

**Bloc à remplacer**

```ada
        AGGREGATE_ARRAY (II).EXP := GET_STATIC_VALUE (D (AS_EXP, CHOICE));
```

**Bloc à insérer à la place**

```ada
        AGGREGATE_ARRAY (II).EXP := CHK_STAT.VALEUR_STATIQUE (D (AS_EXP, CHOICE));		--| LOT 98 (LRM 4.9)
```

### Choix intervalle d'agrégat : bornes statiques

**Ancre**

```ada
	    D (AS_CHOICE_S, AGGREGATE_ARRAY (II).ASSOC, CHOICE_S);
	  end;
	  D (AS_DISCRETE_RANGE, CHOICE, RANGE_NODE);
	end if;
        end if;
			  -- GET STATIC VALUE FOR FIRST ELEMENT OF RANGE
```

**Bloc à remplacer**

```ada
        if RANGE_NODE.TY = DN_RANGE then
	AGGREGATE_ARRAY (II).EXP := GET_STATIC_VALUE (D (AS_EXP1, RANGE_NODE));
```

**Bloc à insérer à la place**

```ada
        if RANGE_NODE.TY = DN_RANGE and then CHK_STAT.EST_STATIQUE (D (AS_EXP2, RANGE_NODE)) then	--| LOT 98 (LRM 4.9)
	AGGREGATE_ARRAY (II).EXP := CHK_STAT.VALEUR_STATIQUE (D (AS_EXP1, RANGE_NODE));
```


## `idl-sem_phase-att_walk.adb`

### Attribut CONSTRAINED : pas de déréférencement implicite

**Ancre**

```ada
	null;
        else
	PREFIX_ERROR := True;
        end if;
      when CONSTRAINED =>
        ATTRIBUTE_SUBTYPE := PREDEFINED_BOOLEAN;
```

**Bloc à remplacer**

```ada
        if (PREFIX_ID = TREE_VOID and then (GET_APPROPRIATE_BASE (PREFIX_TYPE).TY = DN_RECORD or else GET_APPROPRIATE_BASE (PREFIX_TYPE).TY in CLASS_PRIVATE_SPEC) and then not IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, GET_APPROPRIATE_BASE (PREFIX_TYPE)))))
```

**Bloc à insérer à la place**

```ada
        if PREFIX_ID = TREE_VOID and then PREFIX_TYPE.PT = P and then GET_BASE_STRUCT (PREFIX_TYPE).TY = DN_ACCESS then
	PREFIX_ERROR := True;						--| LOT 98 : PAS DE DEREFERENCEMENT IMPLICITE (LRM 3.7.4, 4.1)
        elsif (PREFIX_ID = TREE_VOID and then (GET_APPROPRIATE_BASE (PREFIX_TYPE).TY = DN_RECORD or else GET_APPROPRIATE_BASE (PREFIX_TYPE).TY in CLASS_PRIVATE_SPEC)
	     and then not IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, GET_APPROPRIATE_BASE (PREFIX_TYPE)))))
```


## `idl-sem_phase-chk_stat.adb`

### EST_STATIQUE, VALEUR_STATIQUE, INTERVALLE_STATIQUE (LRM 4.9)

**Ancre**

```ada
      end if;
    end loop;

    return True;
  end IS_STATIC_INDEX_CONSTRAINT;

```

**Bloc à insérer après l'ancre**

```ada
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|	LOT 98 : EXPRESSION STATIQUE AU SENS DE L'ADA 83 (LRM 4.9).  SM_VALUE EST LA VALEUR CALCULEE A LA
      --|	COMPILATION, QUI SERT AUSSI AU REPLI DES CONSTANTES ; UNE EXPRESSION STATIQUE A UNE VALEUR, ET DE
      --|	PLUS : CONVERSION, FORME DE CONTROLE ET TEST D'APPARTENANCE NE SONT PAS STATIQUES ; UNE EXPRESSION
      --|	QUALIFIEE L'EST SI SA MARQUE DE TYPE DESIGNE UN SOUS-TYPE STATIQUE ; UNE CONSTANTE SI ELLE EST
      --|	DECLAREE (NON RENOMMEE) AVEC UN SOUS-TYPE STATIQUE ET UNE VALEUR INITIALE STATIQUE ; UN ATTRIBUT
      --|	SI SON PREFIXE DESIGNE UN SOUS-TYPE STATIQUE ET SON PARAMETRE EVENTUEL EST STATIQUE.
  function EST_STATIQUE (EXP : TREE) return BOOLEAN is
    DEFN	: TREE;
    SEQ	: SEQ_TYPE;
    X	: TREE;
  begin
    if EXP = TREE_VOID or else EXP.PT /= P or else EXP.TY not in CLASS_EXP then
      return FALSE;
    end if;
    if GET_STATIC_VALUE (EXP) = TREE_VOID then
      return FALSE;
    end if;
    case EXP.TY is
      when DN_USED_OBJECT_ID =>
        DEFN := D (SM_DEFN, EXP);
        if DEFN.PT = P and then DEFN.TY = DN_CONSTANT_ID then
	return not DB (SM_RENAMES_OBJ, DEFN)
	  and then IS_STATIC_SUBTYPE (D (SM_OBJ_TYPE, DEFN))
	  and then EST_STATIQUE (D (SM_INIT_EXP, DEFN));
        end if;
        return TRUE;
      when DN_SELECTED =>
        return EST_STATIQUE (D (AS_DESIGNATOR, EXP));
      when DN_PARENTHESIZED =>
        return EST_STATIQUE (D (AS_EXP, EXP));
      when DN_QUALIFIED =>
        return IS_STATIC_SUBTYPE (D (SM_EXP_TYPE, EXP)) and then EST_STATIQUE (D (AS_EXP, EXP));
      when DN_CONVERSION | DN_SHORT_CIRCUIT | DN_RANGE_MEMBERSHIP | DN_TYPE_MEMBERSHIP =>
        return FALSE;
      when DN_FUNCTION_CALL =>
        if D (AS_GENERAL_ASSOC_S, EXP).PT = P then
	SEQ := LIST (D (AS_GENERAL_ASSOC_S, EXP));
	while not IS_EMPTY (SEQ) loop
	  POP (SEQ, X);
	  if X.PT = P and then X.TY = DN_ASSOC then
	    X := D (AS_EXP, X);
	  end if;
	  if not EST_STATIQUE (X) then
	    return FALSE;
	  end if;
	end loop;
        end if;
        return TRUE;
      when DN_ATTRIBUTE =>
        X := D (AS_NAME, EXP);
        if X.PT = P and then X.TY = DN_SELECTED then
	X := D (AS_DESIGNATOR, X);
        end if;
        if X.PT = P and then X.TY in CLASS_DESIGNATOR then
	DEFN := D (SM_DEFN, X);
	if DEFN.PT /= P or else DEFN.TY not in CLASS_TYPE_NAME
	  or else not IS_STATIC_SUBTYPE (D (SM_TYPE_SPEC, DEFN))
	then
	  return FALSE;
	end if;
        end if;
        return D (AS_EXP, EXP) = TREE_VOID or else EST_STATIQUE (D (AS_EXP, EXP));
      when others =>
        return TRUE;
    end case;
  end EST_STATIQUE;

  function VALEUR_STATIQUE (EXP : TREE) return TREE is
  begin
    if EST_STATIQUE (EXP) then
      return GET_STATIC_VALUE (EXP);
    end if;
    return TREE_VOID;
  end VALEUR_STATIQUE;

      --|	INTERVALLE DISCRET STATIQUE (CHOIX D'UN CASE OU D'UNE PARTIE VARIANTE) ; INCONNU => VRAI
  function INTERVALLE_STATIQUE (R : TREE) return BOOLEAN is
    DEFN	: TREE;
  begin
    if R = TREE_VOID or else R.PT /= P then
      return TRUE;
    end if;
    case R.TY is
      when DN_RANGE =>
        return EST_STATIQUE (D (AS_EXP1, R)) and then EST_STATIQUE (D (AS_EXP2, R));
      when DN_RANGE_ATTRIBUTE =>
        return FALSE;
      when DN_DISCRETE_SUBTYPE =>
        return INTERVALLE_STATIQUE (D (AS_SUBTYPE_INDICATION, R));
      when DN_SUBTYPE_INDICATION =>
        if D (AS_CONSTRAINT, R) /= TREE_VOID and then not INTERVALLE_STATIQUE (D (AS_CONSTRAINT, R)) then
	return FALSE;
        end if;
        return INTERVALLE_STATIQUE (D (AS_NAME, R));
      when DN_SELECTED =>
        return INTERVALLE_STATIQUE (D (AS_DESIGNATOR, R));
      when DN_USED_NAME_ID =>
        DEFN := D (SM_DEFN, R);
        if DEFN.PT = P and then DEFN.TY in CLASS_TYPE_NAME then
	return IS_STATIC_SUBTYPE (D (SM_TYPE_SPEC, DEFN));
        end if;
        return TRUE;
      when others =>
        return TRUE;
    end case;
  end INTERVALLE_STATIQUE;

```


## `idl-sem_phase-def_walk.adb`

### Type entier : bornes statiques

**Ancre**

```ada
				-- EVALUATE THE LOWER BOUND EXPRESSION
	EVAL_EXP_TYPES (EXP1, TYPESET_1);
	REQUIRE_INTEGER_TYPE (EXP1, TYPESET_1);
	REQUIRE_UNIQUE_TYPE (EXP1, TYPESET_1);
	EXP1 := RESOLVE_EXP (EXP1, TYPESET_1);
	D (AS_EXP1, RANGE_NODE, EXP1);
```

**Bloc à remplacer**

```ada
	LOWER_BOUND := GET_STATIC_VALUE (EXP1);

				-- EVALUATE THE UPPER BOUND EXPRESSION
	EVAL_EXP_TYPES (EXP2, TYPESET_2);
	REQUIRE_INTEGER_TYPE (EXP2, TYPESET_2);
	REQUIRE_UNIQUE_TYPE (EXP2, TYPESET_2);
	EXP2 := RESOLVE_EXP (EXP2, TYPESET_2);
	D (AS_EXP2, RANGE_NODE, EXP2);
	UPPER_BOUND := GET_STATIC_VALUE (EXP2);
```

**Bloc à insérer à la place**

```ada
	LOWER_BOUND := CHK_STAT.VALEUR_STATIQUE (EXP1);

				-- EVALUATE THE UPPER BOUND EXPRESSION
	EVAL_EXP_TYPES (EXP2, TYPESET_2);
	REQUIRE_INTEGER_TYPE (EXP2, TYPESET_2);
	REQUIRE_UNIQUE_TYPE (EXP2, TYPESET_2);
	EXP2 := RESOLVE_EXP (EXP2, TYPESET_2);
	D (AS_EXP2, RANGE_NODE, EXP2);
	UPPER_BOUND := CHK_STAT.VALEUR_STATIQUE (EXP2);
```

### Type flottant : précision et bornes statiques

**Ancre**

```ada
				-- EVALUATE THE ACCURACY EXPRESSION
	EVAL_EXP_TYPES (EXP, TYPESET);
	REQUIRE_INTEGER_TYPE (EXP, TYPESET);
	REQUIRE_UNIQUE_TYPE (EXP, TYPESET);
	EXP := RESOLVE_EXP (EXP, TYPESET);
	D (AS_EXP, CONSTRAINT, EXP);
```

**Bloc à remplacer**

```ada
	ACCURACY := GET_STATIC_VALUE (EXP);

				-- IF A RANGE IS GIVEN
	if RANGE_NODE /= TREE_VOID then

				        -- EVALUATE THE LOWER BOUND EXPRESSION
	  EXP1 := D (AS_EXP1, RANGE_NODE);
	  EVAL_EXP_TYPES (EXP1, TYPESET_1);
	  REQUIRE_REAL_TYPE (EXP1, TYPESET_1);
	  REQUIRE_UNIQUE_TYPE (EXP1, TYPESET_1);
	  EXP1 := RESOLVE_EXP (EXP1, TYPESET_1);
	  D (AS_EXP1, RANGE_NODE, EXP1);
	  LOWER_BOUND := GET_STATIC_VALUE (EXP1);

				        -- EVALUATE THE UPPER BOUND EXPRESSION
	  EXP2 := D (AS_EXP2, RANGE_NODE);
	  EVAL_EXP_TYPES (EXP2, TYPESET_2);
	  REQUIRE_REAL_TYPE (EXP2, TYPESET_2);
	  REQUIRE_UNIQUE_TYPE (EXP2, TYPESET_2);
	  EXP2 := RESOLVE_EXP (EXP2, TYPESET_2);
	  D (AS_EXP2, RANGE_NODE, EXP2);
	  UPPER_BOUND := GET_STATIC_VALUE (EXP2);
```

**Bloc à insérer à la place**

```ada
	ACCURACY := CHK_STAT.VALEUR_STATIQUE (EXP);

				-- IF A RANGE IS GIVEN
	if RANGE_NODE /= TREE_VOID then

				        -- EVALUATE THE LOWER BOUND EXPRESSION
	  EXP1 := D (AS_EXP1, RANGE_NODE);
	  EVAL_EXP_TYPES (EXP1, TYPESET_1);
	  REQUIRE_REAL_TYPE (EXP1, TYPESET_1);
	  REQUIRE_UNIQUE_TYPE (EXP1, TYPESET_1);
	  EXP1 := RESOLVE_EXP (EXP1, TYPESET_1);
	  D (AS_EXP1, RANGE_NODE, EXP1);
	  LOWER_BOUND := CHK_STAT.VALEUR_STATIQUE (EXP1);

				        -- EVALUATE THE UPPER BOUND EXPRESSION
	  EXP2 := D (AS_EXP2, RANGE_NODE);
	  EVAL_EXP_TYPES (EXP2, TYPESET_2);
	  REQUIRE_REAL_TYPE (EXP2, TYPESET_2);
	  REQUIRE_UNIQUE_TYPE (EXP2, TYPESET_2);
	  EXP2 := RESOLVE_EXP (EXP2, TYPESET_2);
	  D (AS_EXP2, RANGE_NODE, EXP2);
	  UPPER_BOUND := CHK_STAT.VALEUR_STATIQUE (EXP2);
```

### Type fixe : delta et bornes statiques

**Ancre**

```ada
			-- EVALUATE THE ACCURACY EXPRESSION
        EVAL_EXP_TYPES( EXP, TYPESET );
        REQUIRE_REAL_TYPE( EXP, TYPESET );
        REQUIRE_UNIQUE_TYPE( EXP, TYPESET );
        EXP := RESOLVE_EXP( EXP, TYPESET );
        D( AS_EXP, CONSTRAINT, EXP );
```

**Bloc à remplacer**

```ada
        ACCURACY := GET_STATIC_VALUE( EXP );
```

**Bloc à insérer à la place**

```ada
        ACCURACY := CHK_STAT.VALEUR_STATIQUE( EXP );
```

### Type fixe : bornes statiques, message de la borne supérieure

**Ancre**

```ada
        EXP1 := D( AS_EXP1, RANGE_NODE );								-- EVALUATE THE LOWER BOUND EXPRESSION
        EVAL_EXP_TYPES( EXP1, TYPESET_1 );
        REQUIRE_REAL_TYPE( EXP1, TYPESET_1 );
        REQUIRE_UNIQUE_TYPE( EXP1, TYPESET_1 );
        EXP1 := RESOLVE_EXP( EXP1, TYPESET_1 );
        D( AS_EXP1, RANGE_NODE, EXP1 );
```

**Bloc à remplacer**

```ada
        LOWER_BOUND := GET_STATIC_VALUE( EXP1 );

        EXP2 := D( AS_EXP2, RANGE_NODE );								-- EVALUATE THE UPPER BOUND EXPRESSION
        EVAL_EXP_TYPES( EXP2, TYPESET_2 );
        REQUIRE_REAL_TYPE( EXP2, TYPESET_2 );
        REQUIRE_UNIQUE_TYPE( EXP2, TYPESET_2 );
        EXP2 := RESOLVE_EXP( EXP2, TYPESET_2 );
        D( AS_EXP2, RANGE_NODE, EXP2 );
        UPPER_BOUND := GET_STATIC_VALUE( EXP2 );

        if  ACCURACY = TREE_VOID  or  LOWER_BOUND = TREE_VOID  or  UPPER_BOUND = TREE_VOID  then			-- IF RANGE AND BOUNDS ARE NOT STATIC
	if  LOWER_BOUND = TREE_VOID  then								-- IF LOWER BOUND IS NOT STATIC
	  ERROR( D( LX_SRCPOS, EXP1 ), "LOWER BOUND MUST BE STATIC" );
	end if;
	if  UPPER_BOUND = TREE_VOID  then								-- IF UPPER BOUND IS NOT STATIC
	  ERROR( D( LX_SRCPOS, EXP1 ), "UPPER BOUND MUST BE STATIC" );
```

**Bloc à insérer à la place**

```ada
        LOWER_BOUND := CHK_STAT.VALEUR_STATIQUE( EXP1 );

        EXP2 := D( AS_EXP2, RANGE_NODE );								-- EVALUATE THE UPPER BOUND EXPRESSION
        EVAL_EXP_TYPES( EXP2, TYPESET_2 );
        REQUIRE_REAL_TYPE( EXP2, TYPESET_2 );
        REQUIRE_UNIQUE_TYPE( EXP2, TYPESET_2 );
        EXP2 := RESOLVE_EXP( EXP2, TYPESET_2 );
        D( AS_EXP2, RANGE_NODE, EXP2 );
        UPPER_BOUND := CHK_STAT.VALEUR_STATIQUE( EXP2 );

        if  ACCURACY = TREE_VOID  or  LOWER_BOUND = TREE_VOID  or  UPPER_BOUND = TREE_VOID  then			-- IF RANGE AND BOUNDS ARE NOT STATIC
	if  LOWER_BOUND = TREE_VOID  then								-- IF LOWER BOUND IS NOT STATIC
	  ERROR( D( LX_SRCPOS, EXP1 ), "LOWER BOUND MUST BE STATIC" );
	end if;
	if  UPPER_BOUND = TREE_VOID  then								-- IF UPPER BOUND IS NOT STATIC
	  ERROR( D( LX_SRCPOS, EXP2 ), "UPPER BOUND MUST BE STATIC" );
```


## `idl-sem_phase-expreso.adb`

### Contrainte de delta statique

**Ancre**

```ada
	  D (SM_DERIVED, NEW_TYPE_SPEC, TREE_VOID);
	  EVAL_EXP_TYPES (EXP, TYPESET);
	  REQUIRE_REAL_TYPE (EXP, TYPESET);
	  REQUIRE_UNIQUE_TYPE (EXP, TYPESET);
	  EXP := RESOLVE_EXP (EXP, TYPESET);
	  D (AS_EXP, CONSTRAINT, EXP);
```

**Bloc à remplacer**

```ada
	  ACCURACY := GET_STATIC_VALUE (EXP);
```

**Bloc à insérer à la place**

```ada
	  ACCURACY := CHK_STAT.VALEUR_STATIQUE (EXP);			--| LOT 98 (LRM 4.9)
```

### Contrainte de digits statique

**Ancre**

```ada
	  D (SM_DERIVED, NEW_TYPE_SPEC, TREE_VOID);
	  EVAL_EXP_TYPES (EXP, TYPESET);
	  REQUIRE_INTEGER_TYPE (EXP, TYPESET);
	  REQUIRE_UNIQUE_TYPE (EXP, TYPESET);
	  EXP := RESOLVE_EXP (EXP, TYPESET);
	  D (AS_EXP, CONSTRAINT, EXP);
```

**Bloc à remplacer**

```ada
	  ACCURACY := GET_STATIC_VALUE (EXP);
```

**Bloc à insérer à la place**

```ada
	  ACCURACY := CHK_STAT.VALEUR_STATIQUE (EXP);			--| LOT 98 (LRM 4.9)
```


## `idl-sem_phase-nod_walk.adb`

### CONTROLER_GOTO : goto, étiquettes, exit, return, lectures de formels out

**Ancre**

```ada
	WALK_ITEM_S (DECL_S2, H);
	DB (XD_BODY_IS_REQUIRED, NODE, True);
        end;
    end case;
  end WALK_HEADER;
      --|-------------------------------------------------------------------------------------------
```

**Bloc à insérer après l'ancre**

```ada
      --|	      PROCEDURE CONTROLER_GOTO
      --|	LOT 98 : CIBLE D'UN GOTO (LRM 5.9).  LA SUITE D'INSTRUCTIONS QUI CONTIENT L'INSTRUCTION
      --|	ETIQUETEE DOIT ENGLOBER LE GOTO, DANS LE MEME CORPS : PAS DE SAUT DANS UNE INSTRUCTION
      --|	COMPOSEE, D'UNE ALTERNATIVE A UNE AUTRE, D'UN TRAITEMENT D'EXCEPTION VERS SA SUITE, NI HORS
      --|	D'UN CORPS OU D'UN ACCEPT.  APPELE POUR LE CORPS (DN_BLOCK_BODY) D'UN SOUS-PROGRAMME, D'UN
      --|	PAQUETAGE OU D'UNE TACHE, APRES SON PARCOURS ; LES CORPS INTERNES ONT LEUR PROPRE APPEL.
      --|	AUSSI : EXIT DANS UNE BOUCLE DU MEME CORPS, HORS D'UN ACCEPT (LRM 5.7 ; b57001a/b/d) ; RETURN
      --|	DANS UN SOUS-PROGRAMME OU UN ACCEPT, AVEC EXPRESSION DANS UNE FONCTION SEULEMENT (5.8 ; b58*).
  procedure CONTROLER_GOTO (BLOCK_BODY : TREE; SOURCE_NAME : TREE) is
    MAX		: constant := 400;
    type TABLE_TREE is array (1 .. MAX) of TREE;
    type GENRE_CORPS is (AUTRE, PROCEDURE_CORPS, FONCTION, INCONNU);
    GENRE		: GENRE_CORPS	:= INCONNU;
    DANS_ACCEPT	: BOOLEAN	:= False;
    BOUCLES		: TABLE_TREE;							--| BOUCLES ENGLOBANTES DU POINT COURANT
    NB_BOUCLES	: NATURAL	:= 0;
    PORTEES		: TABLE_TREE;							--| BLOC OU CORPS OU L'ETIQUETTE EST DECLAREE
    PORTEE		: TREE	:= BLOCK_BODY;
    ETIQUETTES	: TABLE_TREE;							--| ETIQUETTE -> SUITE QUI LA CONTIENT
    SUITES		: TABLE_TREE;
    NB_ETIQUETTES	: NATURAL	:= 0;
    CHAINE		: TABLE_TREE;							--| SUITES ENGLOBANTES DU POINT COURANT
    PROFONDEUR	: NATURAL	:= 0;
    COLLECTE	: BOOLEAN	:= True;

    procedure VISITER_SUITE (STM_S : TREE);

    procedure VISITER_ALTERNATIVES (ALTERNATIVE_S : TREE) is
      ALTS	: SEQ_TYPE;
      ALT	: TREE;
    begin
      if ALTERNATIVE_S = TREE_VOID or else ALTERNATIVE_S.PT /= P then
        return;
      end if;
      ALTS := LIST (ALTERNATIVE_S);
      while not IS_EMPTY (ALTS) loop
        POP (ALTS, ALT);
        if ALT.TY = DN_ALTERNATIVE then
	VISITER_SUITE (D (AS_STM_S, ALT));
        end if;
      end loop;
    end VISITER_ALTERNATIVES;

    procedure VISITER_INSTRUCTION (STM : TREE; SUITE : TREE) is
      ELEMS	: SEQ_TYPE;
      ELEM	: TREE;
      CIBLE	: TREE;
      TROUVE	: BOOLEAN;
      SAUVE	: NATURAL;
    begin
      if STM = TREE_VOID or else STM.PT /= P then
        return;
      end if;
      case STM.TY is
        when DN_LABELED =>
	if COLLECTE then
	  ELEMS := LIST (D (AS_SOURCE_NAME_S, STM));
	  while not IS_EMPTY (ELEMS) loop
	    POP (ELEMS, ELEM);
	    for I in 1 .. NB_ETIQUETTES loop						--| MEME NOM DANS LE MEME BLOC (LRM 5.1 ;
	      if PORTEES (I) = PORTEE and then ELEM.PT = P and then ETIQUETTES (I).PT = P	--| b53009b)
	        and then PRINT_NAME (D (LX_SYMREP, ETIQUETTES (I))) = PRINT_NAME (D (LX_SYMREP, ELEM))
	      then
	        ERROR (D (LX_SRCPOS, ELEM), "DUPLICATE LABEL IN THE SAME BODY OR BLOCK");
	      end if;
	    end loop;
	    if NB_ETIQUETTES < MAX then
	      NB_ETIQUETTES := NB_ETIQUETTES + 1;
	      ETIQUETTES (NB_ETIQUETTES) := ELEM;
	      SUITES (NB_ETIQUETTES) := SUITE;
	      PORTEES (NB_ETIQUETTES) := PORTEE;
	    end if;
	  end loop;
	end if;
	VISITER_INSTRUCTION (D (AS_STM, STM), SUITE);
        when DN_GOTO =>
	if not COLLECTE then
	  CIBLE := D (AS_NAME, STM);
	  if CIBLE.PT = P and then CIBLE.TY in CLASS_DESIGNATOR then
	    CIBLE := D (SM_DEFN, CIBLE);
	  else
	    CIBLE := TREE_VOID;
	  end if;
	  if CIBLE /= TREE_VOID and then CIBLE.PT = P and then CIBLE.TY = DN_LABEL_ID then
	    TROUVE := False;
	    for I in 1 .. NB_ETIQUETTES loop
	      if ETIQUETTES (I) = CIBLE then
	        for J in 1 .. PROFONDEUR loop
		if CHAINE (J) = SUITES (I) then
		  TROUVE := True;
		end if;
	        end loop;
	      end if;
	    end loop;
	    if not TROUVE then
	      ERROR (D (LX_SRCPOS, STM), "ILLEGAL TARGET FOR GOTO STATEMENT");
	    end if;
	  end if;
	end if;
        when DN_ASSIGN =>									--| LOT 98 : LECTURE D'UN PARAMETRE OUT
	if not COLLECTE then								--| (LRM 6.2)
	  REQ_UTIL.VERIFIER_LECTURES (D (AS_NAME, STM), ECRITURE => True);
	  REQ_UTIL.VERIFIER_LECTURES (D (AS_EXP, STM));
	end if;
        when DN_EXIT =>
	if not COLLECTE then
	  REQ_UTIL.VERIFIER_LECTURES (D (AS_EXP, STM));
	end if;
	if not COLLECTE and then D (SM_STM, STM) /= TREE_VOID and then D (SM_STM, STM).PT = P then
	  TROUVE := False;
	  for J in 1 .. NB_BOUCLES loop
	    if BOUCLES (J) = D (SM_STM, STM) then
	      TROUVE := True;
	    end if;
	  end loop;
	  if not TROUVE then
	    ERROR (D (LX_SRCPOS, STM), "EXIT STATEMENT NOT WITHIN THE LOOP IN THIS BODY");
	  end if;
	end if;
        when DN_RETURN =>
	if not COLLECTE then
	  REQ_UTIL.VERIFIER_LECTURES (D (AS_EXP, STM));
	  if DANS_ACCEPT or else GENRE = PROCEDURE_CORPS then
	    if D (AS_EXP, STM) /= TREE_VOID then
	      ERROR (D (LX_SRCPOS, STM), "RETURN WITH AN EXPRESSION OUTSIDE A FUNCTION");
	    end if;
	  elsif GENRE = FONCTION then
	    if D (AS_EXP, STM) = TREE_VOID then
	      ERROR (D (LX_SRCPOS, STM), "RETURN WITHOUT AN EXPRESSION IN A FUNCTION");
	    end if;
	  elsif GENRE = AUTRE then
	    ERROR (D (LX_SRCPOS, STM), "RETURN STATEMENT OUTSIDE A SUBPROGRAM OR ACCEPT");
	  end if;
	end if;
        when DN_IF | DN_SELECTIVE_WAIT =>
	ELEMS := LIST (D (AS_TEST_CLAUSE_ELEM_S, STM));
	while not IS_EMPTY (ELEMS) loop
	  POP (ELEMS, ELEM);
	  if ELEM.TY = DN_COND_CLAUSE or else ELEM.TY = DN_SELECT_ALTERNATIVE then
	    if not COLLECTE then
	      REQ_UTIL.VERIFIER_LECTURES (D (AS_EXP, ELEM));
	    end if;
	    VISITER_SUITE (D (AS_STM_S, ELEM));
	  end if;
	end loop;
	VISITER_SUITE (D (AS_STM_S, STM));
        when DN_CASE =>
	if not COLLECTE then
	  REQ_UTIL.VERIFIER_LECTURES (D (AS_EXP, STM));
	end if;
	VISITER_ALTERNATIVES (D (AS_ALTERNATIVE_S, STM));
        when DN_LOOP =>
	if not COLLECTE and then D (AS_ITERATION, STM).PT = P then
	  ELEM := D (AS_ITERATION, STM);
	  if ELEM.TY = DN_WHILE then
	    REQ_UTIL.VERIFIER_LECTURES (D (AS_EXP, ELEM));
	  elsif ELEM.TY = DN_FOR or else ELEM.TY = DN_REVERSE then
	    REQ_UTIL.VERIFIER_LECTURES (D (AS_DISCRETE_RANGE, ELEM));
	  end if;
	end if;
	SAUVE := NB_BOUCLES;
	if NB_BOUCLES < MAX then
	  NB_BOUCLES := NB_BOUCLES + 1;
	  BOUCLES (NB_BOUCLES) := STM;
	end if;
	VISITER_SUITE (D (AS_STM_S, STM));
	NB_BOUCLES := SAUVE;
        when DN_BLOCK =>
	ELEM := D (AS_BLOCK_BODY, STM);
	if ELEM.PT = P and then ELEM.TY = DN_BLOCK_BODY then
	  declare
	    SAUVE_PORTEE	: constant TREE := PORTEE;
	  begin
	    PORTEE := ELEM;
	    VISITER_SUITE (D (AS_STM_S, ELEM));
	    VISITER_ALTERNATIVES (D (AS_ALTERNATIVE_S, ELEM));
	    PORTEE := SAUVE_PORTEE;
	  end;
	end if;
        when DN_ACCEPT =>									--| PAS DE SORTIE D'UN ACCEPT
	declare
	  SAUVE_BOUCLES	: constant NATURAL := NB_BOUCLES;
	  SAUVE_ACCEPT	: constant BOOLEAN := DANS_ACCEPT;
	begin
	  SAUVE := PROFONDEUR;
	  PROFONDEUR := 0;
	  NB_BOUCLES := 0;
	  DANS_ACCEPT := True;
	  VISITER_SUITE (D (AS_STM_S, STM));
	  PROFONDEUR := SAUVE;
	  NB_BOUCLES := SAUVE_BOUCLES;
	  DANS_ACCEPT := SAUVE_ACCEPT;
	end;
        when DN_COND_ENTRY | DN_TIMED_ENTRY =>
	VISITER_SUITE (D (AS_STM_S1, STM));
	VISITER_SUITE (D (AS_STM_S2, STM));
        when others =>
	null;
      end case;
    end VISITER_INSTRUCTION;

    procedure VISITER_SUITE (STM_S : TREE) is
      STMS	: SEQ_TYPE;
      STM	: TREE;
      SAUVE	: constant NATURAL := PROFONDEUR;
    begin
      if STM_S = TREE_VOID or else STM_S.PT /= P or else STM_S.TY /= DN_STM_S then
        return;
      end if;
      if PROFONDEUR < MAX then
        PROFONDEUR := PROFONDEUR + 1;
        CHAINE (PROFONDEUR) := STM_S;
      end if;
      STMS := LIST (STM_S);
      while not IS_EMPTY (STMS) loop
        POP (STMS, STM);
        VISITER_INSTRUCTION (STM, STM_S);
      end loop;
      PROFONDEUR := SAUVE;
    end VISITER_SUITE;

  begin
    if BLOCK_BODY = TREE_VOID or else BLOCK_BODY.PT /= P or else BLOCK_BODY.TY /= DN_BLOCK_BODY then
      return;
    end if;
    if SOURCE_NAME.PT = P then
      case SOURCE_NAME.TY is
        when DN_PACKAGE_ID | DN_TASK_BODY_ID =>
	GENRE := AUTRE;
        when DN_FUNCTION_ID | DN_OPERATOR_ID =>
	GENRE := FONCTION;
        when DN_PROCEDURE_ID =>
	GENRE := PROCEDURE_CORPS;
        when DN_GENERIC_ID =>
	if D (SM_SPEC, SOURCE_NAME).PT = P then
	  case D (SM_SPEC, SOURCE_NAME).TY is
	    when DN_FUNCTION_SPEC  => GENRE := FONCTION;
	    when DN_PROCEDURE_SPEC => GENRE := PROCEDURE_CORPS;
	    when DN_PACKAGE_SPEC   => GENRE := AUTRE;
	    when others	       => null;
	  end case;
	end if;
        when others =>
	null;
      end case;
    end if;
    for PASSE in 1 .. 2 loop
      COLLECTE := PASSE = 1;
      PROFONDEUR := 0;
      VISITER_SUITE (D (AS_STM_S, BLOCK_BODY));
      PROFONDEUR := 0;
      VISITER_ALTERNATIVES (D (AS_ALTERNATIVE_S, BLOCK_BODY));
    end loop;
  end CONTROLER_GOTO;
      --|-------------------------------------------------------------------------------------------
```

### WALK_UNIT_DESC : appel de CONTROLER_GOTO

**Ancre**

```ada
	  end loop;
	end if;
	if STM_S /= TREE_VOID then
	  WALK_STM_S (STM_S, H);
	end if;
	WALK_ALTERNATIVE_S (ALTERNATIVE_S, H);
```

**Bloc à insérer après l'ancre**

```ada
	CONTROLER_GOTO (NODE, SOURCE_NAME);							--| LOT 98 (LRM 5.7, 5.8, 5.9)
```

### Nombre nommé : expression statique (LRM 3.2.2)

**Ancre**

```ada
	WALK_SOURCE_NAME_S (SOURCE_NAME_S, H);
	EVAL_EXP_TYPES (EXP, TYPESET);
	REQUIRE_UNIVERSAL_TYPE (EXP, TYPESET);
	REQUIRE_UNIQUE_TYPE (EXP, TYPESET);
	TYPE_SPEC := GET_THE_TYPE (TYPESET);
	EXP	:= RESOLVE_EXP (EXP, TYPE_SPEC);
```

**Bloc à insérer après l'ancre**

```ada
	if TYPE_SPEC /= TREE_VOID and then not CHK_STAT.EST_STATIQUE (EXP) then			--| LOT 98 (LRM 3.2.2, 4.9)
	  ERROR (D (LX_SRCPOS, EXP), "NAMED NUMBER EXPRESSION MUST BE STATIC");
	end if;
```

### WALK_DISCRETE_CHOICE_S : choix statiques (LRM 3.7.3, 5.4)

**Ancre**

```ada
	EXP := D (AS_EXP, CHOICE);
	EVAL_EXP_SUBTYPE_TYPES (EXP, TYPESET, IS_SUBTYPE);
	REQUIRE_TYPE (TYPE_SPEC, EXP, TYPESET);
	if not IS_SUBTYPE then
	  EXP := RESOLVE_EXP (EXP, GET_THE_TYPE (TYPESET));
	  D (AS_EXP, CHOICE, EXP);
```

**Bloc à remplacer**

```ada
	else
	  EXP    := RESOLVE_DISCRETE_RANGE (EXP, GET_THE_TYPE (TYPESET));
	  CHOICE := MAKE_CHOICE_RANGE (LX_SRCPOS => D (LX_SRCPOS, CHOICE), AS_DISCRETE_RANGE => EXP);

	end if;
        when DN_CHOICE_RANGE =>
	EXP := D (AS_DISCRETE_RANGE, CHOICE);
	EVAL_DISCRETE_RANGE (EXP, TYPESET);
	REQUIRE_TYPE (TYPE_SPEC, EXP, TYPESET);
	EXP := RESOLVE_DISCRETE_RANGE (EXP, GET_THE_TYPE (TYPESET));
	D (AS_DISCRETE_RANGE, CHOICE, EXP);
```

**Bloc à insérer à la place**

```ada
	  if not IS_EMPTY (TYPESET) and then not CHK_STAT.EST_STATIQUE (EXP) then			--| LOT 98 (LRM 3.7.3, 5.4)
	    ERROR (D (LX_SRCPOS, CHOICE), "CHOICE MUST BE STATIC");
	  end if;
	else
	  EXP    := RESOLVE_DISCRETE_RANGE (EXP, GET_THE_TYPE (TYPESET));
	  CHOICE := MAKE_CHOICE_RANGE (LX_SRCPOS => D (LX_SRCPOS, CHOICE), AS_DISCRETE_RANGE => EXP);
	  if not IS_EMPTY (TYPESET) and then not CHK_STAT.INTERVALLE_STATIQUE (EXP) then		--| LOT 98
	    ERROR (D (LX_SRCPOS, CHOICE), "CHOICE MUST BE STATIC");
	  end if;
	end if;
        when DN_CHOICE_RANGE =>
	EXP := D (AS_DISCRETE_RANGE, CHOICE);
	EVAL_DISCRETE_RANGE (EXP, TYPESET);
	REQUIRE_TYPE (TYPE_SPEC, EXP, TYPESET);
	EXP := RESOLVE_DISCRETE_RANGE (EXP, GET_THE_TYPE (TYPESET));
	D (AS_DISCRETE_RANGE, CHOICE, EXP);
	if not IS_EMPTY (TYPESET) and then not CHK_STAT.INTERVALLE_STATIQUE (EXP) then		--| LOT 98 (LRM 3.7.3, 5.4)
	  ERROR (D (LX_SRCPOS, CHOICE), "CHOICE MUST BE STATIC");
	end if;
```


## `idl-sem_phase-red_subp.adb`

### VERIFIER_MODE : actuel lu ou écrit

**Ancre**

```ada
          return D( SM_DEFN, N );
        end if;
        return TREE_VOID;
      end DESIGNE;

    begin											--| CONVERSION D'UNE VARIABLE (LRM 6.4.1)
```

**Bloc à insérer après l'ancre**

```ada
      if FORMEL.PT = P and then FORMEL.TY in CLASS_PARAM_NAME then					--| LOT 98 : LECTURE D'UN PARAMETRE OUT
        REQ_UTIL.VERIFIER_LECTURES( ACTUEL, ECRITURE => FORMEL.TY = DN_OUT_ID );			--| (LRM 6.2)
      end if;
```


## `idl-sem_phase-req_util.adb`

### VERIFIER_LECTURES (LRM 6.2)

**Ancre**

```ada
      --|	LOT 97 : LE NOM RESOLU NOM DESIGNE-T-IL UN SOUS-COMPOSANT QUI DEPEND D'UN DISCRIMINANT D'UNE
      --|	VARIABLE NON CONTRAINTE ?  (LRM 8.5 : RENOMMAGE D'OBJET ; 12.3.1 : ACTUEL D'UN OBJET GENERIQUE IN
      --|	OUT ; b85002a, bc3103a).  UN COMPOSANT EN DEPEND S'IL EST DANS UNE PARTIE VARIANTE OU SI SA
      --|	CONTRAINTE NOMME UN DISCRIMINANT.  LA VARIABLE EST NON CONTRAINTE SI SON SOUS-TYPE NOMINAL EST
      --|	UN ARTICLE NON CONTRAINT DONT LES DISCRIMINANTS ONT DES VALEURS PAR DEFAUT.  UN OBJET DESIGNE PAR
      --|	UN ACCES EST TOUJOURS CONTRAINT.
```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 98 : LECTURE D'UN PARAMETRE OUT (LRM 6.2).  LA VALEUR D'UN FORMEL OUT, OU D'UN DE SES
      --|	SOUS-COMPOSANTS, NE PEUT ETRE LUE ; SONT PERMIS SES DISCRIMINANTS, ET LES ATTRIBUTS QUI NE LISENT
      --|	PAS LA VALEUR (FIRST, LAST, LENGTH, RANGE, SIZE, ADDRESS, CONSTRAINED...) SI LE PREFIXE N'EST PAS
      --|	D'UN TYPE ACCES.  ECRITURE : E EST LA CIBLE D'UNE AFFECTATION OU L'ACTUEL D'UN FORMEL OUT ; LES
      --|	INDICES ET LES PREFIXES D'ACCES RESTENT LUS.  UN APPEL DE FONCTION N'EST PAS PARCOURU : SES
      --|	ACTUELS SONT VUS PAR RESOLVE_SUBP_PARAMETERS.  SITE : POSITION DE L'EMPLOI D'UN RENOMMAGE.
  procedure VERIFIER_LECTURES (E : TREE; ECRITURE : BOOLEAN := FALSE; SITE : TREE := TREE_VOID) is
    POSITION	: TREE := SITE;
    DEFN	: TREE;

    function TYPE_ACCES (PREFIXE : TREE) return BOOLEAN is
      T	: TREE;
    begin
      if PREFIXE.PT /= P or else PREFIXE.TY not in CLASS_EXP or else not A_ATTRIBUT (SM_EXP_TYPE, PREFIXE) then
        return FALSE;
      end if;
      T := D (SM_EXP_TYPE, PREFIXE);
      if T = TREE_VOID or else T.PT /= P then
        return FALSE;
      end if;
      T := GET_BASE_TYPE (T);
      return T.PT = P and then T.TY = DN_ACCESS;
    end TYPE_ACCES;

    procedure LIRE_LISTE (L : TREE) is
      SEQ	: SEQ_TYPE;
      X	: TREE;
    begin
      if L = TREE_VOID or else L.PT /= P then
        return;
      end if;
      SEQ := LIST (L);
      while not IS_EMPTY (SEQ) loop
        POP (SEQ, X);
        VERIFIER_LECTURES (X, FALSE, POSITION);
      end loop;
    end LIRE_LISTE;

    procedure PREFIXE (N : TREE; MODE : BOOLEAN) is
    begin
      if TYPE_ACCES (N) then
        VERIFIER_LECTURES (N, FALSE, POSITION);
      else
        VERIFIER_LECTURES (N, MODE, POSITION);
      end if;
    end PREFIXE;

  begin
    if E = TREE_VOID or else E.PT /= P then
      return;
    end if;
    if POSITION = TREE_VOID and then A_ATTRIBUT (LX_SRCPOS, E) then
      POSITION := D (LX_SRCPOS, E);
    end if;
    case E.TY is
      when DN_USED_OBJECT_ID | DN_USED_NAME_ID =>
        DEFN := D (SM_DEFN, E);
        if DEFN.PT /= P then
	return;
        elsif DEFN.TY = DN_OUT_ID then
	if not ECRITURE and then POSITION /= TREE_VOID then
	  ERROR (POSITION, "VALUE OF AN OUT PARAMETER CANNOT BE READ");
	end if;
        elsif DEFN.TY = DN_VARIABLE_ID and then DB (SM_RENAMES_OBJ, DEFN) then
	VERIFIER_LECTURES (D (SM_INIT_EXP, DEFN), ECRITURE, POSITION);			--| ERREUR SIGNALEE A L'EMPLOI
        end if;
      when DN_SELECTED =>
        DEFN := D (AS_DESIGNATOR, E);
        if DEFN.PT = P and then DEFN.TY in CLASS_DESIGNATOR then
	DEFN := D (SM_DEFN, DEFN);
        end if;
        if DEFN.PT = P and then DEFN.TY = DN_DISCRIMINANT_ID then
	PREFIXE (D (AS_NAME, E), TRUE);
        elsif DEFN.PT = P and then DEFN.TY = DN_COMPONENT_ID then
	PREFIXE (D (AS_NAME, E), ECRITURE);
        else
	VERIFIER_LECTURES (D (AS_DESIGNATOR, E), ECRITURE, POSITION);			--| NOM DEVELOPPE
        end if;
      when DN_INDEXED =>
        LIRE_LISTE (D (AS_EXP_S, E));
        PREFIXE (D (AS_NAME, E), ECRITURE);
      when DN_SLICE =>
        VERIFIER_LECTURES (D (AS_DISCRETE_RANGE, E), FALSE, POSITION);
        PREFIXE (D (AS_NAME, E), ECRITURE);
      when DN_ALL =>
        VERIFIER_LECTURES (D (AS_NAME, E), FALSE, POSITION);
      when DN_ATTRIBUTE | DN_RANGE_ATTRIBUTE =>
        VERIFIER_LECTURES (D (AS_EXP, E), FALSE, POSITION);
        declare
	ATTR	: TREE	:= D (AS_USED_NAME_ID, E);
	NOM	: TREE	:= TREE_VOID;
        begin
	if ATTR.PT = P and then A_ATTRIBUT (LX_SYMREP, ATTR) then
	  NOM := D (LX_SYMREP, ATTR);
	end if;
	if NOM /= TREE_VOID and then NOM.PT = P and then not TYPE_ACCES (D (AS_NAME, E))
	  and then ( PRINT_NAME (NOM) = "FIRST" or else PRINT_NAME (NOM) = "LAST"
		   or else PRINT_NAME (NOM) = "LENGTH" or else PRINT_NAME (NOM) = "RANGE"
		   or else PRINT_NAME (NOM) = "SIZE" or else PRINT_NAME (NOM) = "ADDRESS"
		   or else PRINT_NAME (NOM) = "CONSTRAINED" or else PRINT_NAME (NOM) = "POSITION"
		   or else PRINT_NAME (NOM) = "FIRST_BIT" or else PRINT_NAME (NOM) = "LAST_BIT" )
	then
	  VERIFIER_LECTURES (D (AS_NAME, E), TRUE, POSITION);
	else
	  VERIFIER_LECTURES (D (AS_NAME, E), FALSE, POSITION);
	end if;
        end;
      when DN_CONVERSION =>
        VERIFIER_LECTURES (D (AS_EXP, E), ECRITURE, POSITION);
      when DN_QUALIFIED | DN_PARENTHESIZED =>
        VERIFIER_LECTURES (D (AS_EXP, E), FALSE, POSITION);
      when DN_SHORT_CIRCUIT | DN_RANGE =>
        VERIFIER_LECTURES (D (AS_EXP1, E), FALSE, POSITION);
        VERIFIER_LECTURES (D (AS_EXP2, E), FALSE, POSITION);
      when DN_RANGE_MEMBERSHIP =>
        VERIFIER_LECTURES (D (AS_EXP, E), FALSE, POSITION);
        VERIFIER_LECTURES (D (AS_RANGE, E), FALSE, POSITION);
      when DN_TYPE_MEMBERSHIP =>
        VERIFIER_LECTURES (D (AS_EXP, E), FALSE, POSITION);
      when DN_AGGREGATE =>
        LIRE_LISTE (D (AS_GENERAL_ASSOC_S, E));
      when DN_NAMED | DN_ASSOC =>
        VERIFIER_LECTURES (D (AS_EXP, E), FALSE, POSITION);
      when DN_QUALIFIED_ALLOCATOR =>
        VERIFIER_LECTURES (D (AS_QUALIFIED, E), FALSE, POSITION);
      when others =>
        null;
    end case;
  end VERIFIER_LECTURES;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
```


## `idl-sem_phase.adb`

### Spécification de VERIFIER_LECTURES

**Ancre**

```ada
    function  IS_LIMITED_TYPE			( ITEM :TREE )			return BOOLEAN;
    function  EST_EN_ATTENTE			( ITEM :TREE )			return BOOLEAN;		--| LOT 95 (LRM 7.4.1)
    function  EST_VARIABLE			( NOM :TREE; CONVERSION_PERMISE :BOOLEAN := FALSE;
					  SORTIE_PERMISE :BOOLEAN := TRUE;
					  CONSTANTE_PERMISE :BOOLEAN := FALSE )	return BOOLEAN;
    function  DEPEND_DE_DISCRIMINANT		( NOM :TREE )			return BOOLEAN;		--| LOT 97 (LRM 8.5, 12.3.1)
```

**Bloc à remplacer**

```ada
    function  INCOMPLET_EN_ATTENTE		( ITEM :TREE )			return BOOLEAN;		--| LOT 97 (LRM 3.8.1)		--| LOT 96 (LRM 5.2, 6.4.1, 12.3.1)
```

**Bloc à insérer à la place**

```ada
    function  INCOMPLET_EN_ATTENTE		( ITEM :TREE )			return BOOLEAN;		--| LOT 97 (LRM 3.8.1)
    procedure VERIFIER_LECTURES			( E :TREE; ECRITURE :BOOLEAN := FALSE; SITE :TREE := TREE_VOID );	--| LOT 98 (LRM 6.2)		--| LOT 96 (LRM 5.2, 6.4.1, 12.3.1)
```

### Spécifications de CHK_STAT

**Ancre**

```ada
  package CHK_STAT is

    function  IS_STATIC_RANGE			( A :TREE )		return BOOLEAN;
    function  IS_STATIC_SUBTYPE		( A :TREE )		return BOOLEAN;
    function  IS_STATIC_DISCRETE_RANGE		( A :TREE )		return BOOLEAN;
    function  IS_STATIC_INDEX_CONSTRAINT	( ARRAY_TYPE, INDEX_CONSTRAINT :TREE )  return BOOLEAN;
```

**Bloc à insérer après l'ancre**

```ada
    function  EST_STATIQUE			( EXP :TREE )		return BOOLEAN;		--| LOT 98 (LRM 4.9)
    function  VALEUR_STATIQUE			( EXP :TREE )		return TREE;		--| LOT 98 (LRM 4.9)
    function  INTERVALLE_STATIQUE		( R :TREE )		return BOOLEAN;		--| LOT 98 (LRM 4.9)
```


## `tests_TLALOC/d6fin1.ada`

### SOMME : formel S en in out, S initialisé

**Ancre**

```ada
     END RECORD;
     TYPE T1 IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     TYPE T2 IS ARRAY (1 .. 2) OF T1 (2 .. 3);
     C2 : T0 (1 .. 4, 1 .. 3);
     R : RT := ('X', ((1, 2, 3), (4, 5, 6)), (1 .. 3 => (2 .. 3 => IDENT_INT (0))));
     A : T2;
```

**Bloc à remplacer**

```ada
     S : INTEGER;
     FUNCTION CALC (X : IDX; V : INTEGER) RETURN INTEGER IS
     BEGIN
          CNT (X) := CNT (X) + 1;
          RETURN IDENT_INT (V);
     END CALC;
     PROCEDURE SOMME (M : MT; S : OUT INTEGER) IS
```

**Bloc à insérer à la place**

```ada
     S : INTEGER := 0;
     FUNCTION CALC (X : IDX; V : INTEGER) RETURN INTEGER IS
     BEGIN
          CNT (X) := CNT (X) + 1;
          RETURN IDENT_INT (V);
     END CALC;
     PROCEDURE SOMME (M : MT; S : IN OUT INTEGER) IS
```


## `tests_TLALOC/legal98.ada` (nouveau)

### Nouveau témoin

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
-- LEGAL98 : lot 98.
--   Programme legal que les controles ajoutes au lot 98 doivent accepter :
--   goto (LRM 5.9) vers une etiquette de la meme suite ou d'une suite
--   englobante, y compris depuis une boucle et un bloc ; etiquettes de meme
--   nom dans deux corps differents (5.1) ; exit (5.7) d'une boucle nommee
--   englobante depuis une boucle interne et un bloc ; return (5.8) avec
--   expression dans une fonction, sans expression dans une procedure ;
--   parametre OUT (6.2) : discriminants, bornes et attributs FIRST, LAST,
--   LENGTH, RANGE, CONSTRAINED d'un formel non acces, ecriture d'un
--   composant, actuel OUT d'un appel ; attributs d'un formel IN OUT d'acces ;
--   expressions statiques (4.9) : nombres nommes, choix de case et de partie
--   variante (constantes, attributs de sous-types statiques, qualifications
--   statiques, intervalles), bornes de types.
WITH REPORT; USE REPORT;
PROCEDURE LEGAL98 IS

     TYPE COULEUR IS (ROUGE, VERT, BLEU, NOIR);
     SUBTYPE CHAUDE IS COULEUR RANGE ROUGE .. VERT;
     TYPE PETIT IS RANGE 1 .. 10;
     SUBTYPE MINI IS PETIT RANGE 1 .. 3;
     C_BLEU : CONSTANT COULEUR := BLEU;
     C_SEPT : CONSTANT PETIT := PETIT'LAST - 3;
     N1     : CONSTANT := 4 * 25;
     N2     : CONSTANT := COULEUR'POS (NOIR) + MINI'POS (MINI'LAST);
     N3     : CONSTANT := 2.0 ** 3 * 0.5;
     N4     : CONSTANT := PETIT'POS (PETIT'(7)) - 1;
     TYPE ENTIER IS RANGE - N1 .. N1;
     TYPE FIXE IS DELTA 0.125 RANGE 0.0 .. N3;
     TYPE TAB IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     TYPE ENR (D : COULEUR := ROUGE) IS
          RECORD
               CASE D IS
                    WHEN CHAUDE      => I : INTEGER := 1;
                    WHEN C_BLEU      => F : FIXE := 1.5;
                    WHEN COULEUR'LAST => NULL;
               END CASE;
          END RECORD;
     TYPE ACC IS ACCESS TAB;
     TYPE COMPOSE (L : NATURAL := 2) IS
          RECORD
               T : TAB (1 .. L);
               N : INTEGER;
          END RECORD;

     N : INTEGER := 0;
     E1 : ENR (BLEU);
     E2 : ENR;
     T1 : TAB (5 .. 7);
     C1 : COMPOSE (3);
     B1 : BOOLEAN;
     A1 : ACC := NEW TAB'(1 => 40, 2 => 41);
     L1 : INTEGER;

     FUNCTION CLASSE (C : COULEUR; P : PETIT) RETURN INTEGER IS
          R : INTEGER := 0;
     BEGIN
          CASE C IS
               WHEN ROUGE | C_BLEU          => R := 1;
               WHEN COULEUR'SUCC (ROUGE)    => R := 2;
               WHEN COULEUR'LAST            => R := 3;
          END CASE;
          CASE P IS
               WHEN MINI                    => R := R + 10;
               WHEN 4 .. C_SEPT             => R := R + 20;
               WHEN PETIT'(8) | PETIT'LAST  => RETURN R + 30;
               WHEN OTHERS                  => NULL;
          END CASE;
          RETURN R;
     END CLASSE;

     PROCEDURE SAUTS (K : IN OUT INTEGER) IS
     BEGIN
          <<DEBUT>>
          K := K + 1;
          FOR I IN 1 .. 3 LOOP
               IF K < 3 THEN
                    GOTO DEBUT;
               END IF;
               DECLARE
               BEGIN
                    IF K = 3 THEN
                         K := 10;
                         GOTO FIN;
                    END IF;
               END;
          END LOOP;
          <<FIN>>
          IF K = 10 THEN
               RETURN;
          END IF;
          K := -1;
     END SAUTS;

     PROCEDURE AUTRES_SAUTS (K : IN OUT INTEGER) IS
     BEGIN
          GOTO DEBUT;
          K := -100;
          <<DEBUT>>
          EXTERNE :
          LOOP
               LOOP
                    K := K + 1;
                    EXIT EXTERNE WHEN K > 12;
                    BEGIN
                         EXIT WHEN K = 11;
                    END;
               END LOOP;
          END LOOP EXTERNE;
     END AUTRES_SAUTS;

     PROCEDURE SORTIE (E : OUT ENR; T : OUT TAB; C : OUT COMPOSE; B : OUT BOOLEAN) IS
          LOC : INTEGER;
     BEGIN
          IF E.D = BLEU THEN
               E.F := 2.5;
          ELSIF E.D IN CHAUDE THEN
               E.I := 5;
          END IF;
          FOR I IN T'RANGE LOOP
               T (I) := I;
          END LOOP;
          LOC := T'FIRST + T'LAST + T'LENGTH;
          C.N := C.T'LENGTH + C.L;
          FOR I IN C.T'RANGE LOOP
               C.T (I) := LOC;
          END LOOP;
          B := E'CONSTRAINED;
          T (T'FIRST) := 0;
     END SORTIE;

     PROCEDURE ECRIRE (X : OUT INTEGER) IS
     BEGIN
          X := 8;
     END ECRIRE;

     PROCEDURE RELAIS (X : OUT INTEGER) IS
     BEGIN
          ECRIRE (X);
     END RELAIS;

     PROCEDURE ACCES (A : IN OUT ACC; L : OUT INTEGER) IS
     BEGIN
          L := A'LENGTH + A (A'FIRST);
     END ACCES;


BEGIN
     TEST ("LEGAL98", "CONTROLES DU LOT 98 SUR UN PROGRAMME LEGAL");

     IF CLASSE (ROUGE, 2) /= 11 OR CLASSE (VERT, 5) /= 22 OR CLASSE (NOIR, 8) /= 33
        OR CLASSE (BLEU, 9) /= 1 OR N2 /= 6 OR N4 /= 6 OR ENTIER'LAST /= 100
     THEN
          FAILED ("STATIQUES");
     END IF;

     SAUTS (N);
     IF N /= 10 THEN
          FAILED ("GOTO : N =" & INTEGER'IMAGE (N));
     END IF;
     N := 0;
     AUTRES_SAUTS (N);
     IF N /= 13 THEN
          FAILED ("EXIT : N =" & INTEGER'IMAGE (N));
     END IF;

     SORTIE (E1, T1, C1, B1);
     IF E1.F /= 2.5 OR T1 /= (0, 6, 7) OR C1.N /= 6 OR C1.T /= (15, 15, 15) OR NOT B1 THEN
          FAILED ("PARAMETRES OUT (1)");
     END IF;
     SORTIE (E2, T1, C1, B1);
     IF E2.I /= 5 OR B1 THEN
          FAILED ("PARAMETRES OUT (2)");
     END IF;

     RELAIS (N);
     ACCES (A1, L1);
     IF N /= 8 OR L1 /= 42 THEN
          FAILED ("ACTUEL OUT, ACCES");
     END IF;

     RESULT;
END LEGAL98;
```


## `tests_TLALOC/recdyn2d1.ada`

### SOMME : formel S en in out, S initialisé

**Ancre**

```ada
          Z : INTEGER := 9;
     END RECORD;
     L : REC (IDENT_INT (2), IDENT_INT (2));
     M : REC (3, 4);
     N : REC;
     G : REG;
```

**Bloc à remplacer**

```ada
     S : INTEGER;
     PROCEDURE SOMME (T : A2; S : OUT INTEGER) IS
```

**Bloc à insérer à la place**

```ada
     S : INTEGER := 0;
     PROCEDURE SOMME (T : A2; S : IN OUT INTEGER) IS
```

