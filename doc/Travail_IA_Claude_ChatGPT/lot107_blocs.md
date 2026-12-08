# Lot 107 : série B, lexique (b2a), case (b54), visibilité (b83)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `idl-par_phase.adb`

### GET_TOKEN (litteral mal forme signale hors reprise)

**Ancre**

```ada
		--------------------

    if  LTYPE /= LT_END_MARK  then									--| ON EST SORTI AVEC UNE UNITE LEXICALE NON FIN
      if  DEBUG_PARSE  then PUT_LINE( "@GT3b F_COL=" & INTEGER'IMAGE( F_COL ) ); end if;
      SOURCEPOS := MAKE_SOURCE_POSITION( SOURCE_LINE, SRCCOL_IDX( F_COL ) );					--| FABRIQUER UN NOEUD POSITION SOURCE EN COLONNE DEBUT ET AVEC REFERENCE AU NOEUD LIGNE SOURCE
      if  DEBUG_PARSE  then PUT_LINE( "@GT4" ); end if;
```

**Bloc à insérer après l'ancre**

```ada
      if  LEX.NOMBRE_FAUTIF  then									--| LOT 107 : ERREUR LEXICALE SIGNALEE
        LEX.NOMBRE_FAUTIF := FALSE;									--| ICI, HORS DE LA REPRISE SYNTAXIQUE
        ERROR( SOURCEPOS, "LITTERAL NUMERIQUE MAL FORME - " & SLINE.BDY( F_COL .. E_COL ) );
      end if;
```


## `lex.adb`

### NEXT_TOKEN, ACCEPT_NUMBER (litteral suivi de _)

**Ancre**

```ada
    if W_COL <= LINE_LENGTH then CHR := SL.BDY( W_COL );
    else CHR := ' '; end if;
    goto SCAN_ERROR;
  end case;
      
<<ACCEPT_NUMBER>>
```

**Bloc à remplacer**

```ada
  if CHR in 'A' .. 'Z' or else CHR in 'a' .. 'z' or else CHR in '0' .. '9' then
```

**Bloc à insérer à la place**

```ada
  if CHR in 'A' .. 'Z' or else CHR in 'a' .. 'z' or else CHR in '0' .. '9'
    or else CHR = '_'											--| LOT 107 : 4:123:_E2 (b2a007a)
  then
```

### LEX_SCAN (litteral mal forme lu en entier, rendu 0)

**Ancre**

```ada
    if TOK_TYP = QUOTE then										--| TYPE BRUT AVEC GUILLEMENT
      LTYPE := LT_STRING_LIT;										--| ULEX CHAINE
    elsif TOK_TYP = INT or TOK_TYP = DEC then								--| TYPE BRUT ENTIER OU DECIMAL
      LTYPE := LT_NUMERIC_LIT;									--| ULEX NOMBRE
    elsif TOK_TYP = CHAR then										--| TYPE BRUT CARACTERE
      LTYPE := LT_CHAR_LIT;										--| ULEX CARACTERE
```

**Bloc à insérer après l'ancre**

```ada
    elsif TOK_TYP = ERROR and then TOK_LEN > 0 and then TEXT( 1 ) in '0' .. '9' then			--| LOT 107 : NOMBRE MAL FORME : LE
      declare											--| LIRE JUSQU'AU BOUT (CHIFFRES,
        REEL	: BOOLEAN	:= FALSE;							--| LETTRES, . # : _) ; LE SIGNALER
      begin											--| (NOMBRE_FAUTIF) ET RENDRE UN
        while COL < SLINE.LEN									--| LITTERAL NUL, SANS ERREUR DE
          and then ( SLINE.BDY( COL + 1 ) in '0' .. '9' or else SLINE.BDY( COL + 1 ) in 'A' .. 'Z'	--| SYNTAXE NI CASCADE
	         or else SLINE.BDY( COL + 1 ) in 'a' .. 'z' or else SLINE.BDY( COL + 1 ) = '_'
	         or else SLINE.BDY( COL + 1 ) = '#' or else SLINE.BDY( COL + 1 ) = ':'
	         or else ( SLINE.BDY( COL + 1 ) = '.' and then COL + 1 < SLINE.LEN
		         and then SLINE.BDY( COL + 2 ) /= '.' ) )
        loop
          COL := COL + 1;
        end loop;
        E_COL := COL;
        for K in F_COL .. E_COL loop
          if SLINE.BDY( K ) = '.' then
	REEL := TRUE;
          end if;
        end loop;
        if REEL then
          TEXT( 1 .. 3 ) := "0.0";
          TOKEN_LENGTH := 3;
        else
          TEXT( 1 ) := '0';
          TOKEN_LENGTH := 1;
        end if;
        NOMBRE_FAUTIF := TRUE;
        LTYPE := LT_NUMERIC_LIT;
        CHAR_CONTEXT := FALSE;
      end;
```


## `lex.ads`

### LEX : NOMBRE_FAUTIF

**Ancre**

```ada
  LTYPE		: LEX_TYPE;									--| TYPE DU LEXEME

  LEX_DEBUG	: BOOLEAN		:= FALSE;
    
  procedure LEX_SCAN;
  function  TOKEN_STRING				return STRING;
```

**Bloc à insérer après l'ancre**

```ada
  NOMBRE_FAUTIF	: BOOLEAN		:= FALSE;							--| LOT 107 : LITTERAL NUMERIQUE MAL FORME
												--| (LRM 2.4) LU EN ENTIER, RENDU COMME "0"
												--| OU "0.0" (b2a003a A F)
```


## `idl-sem_phase-nod_walk.adb`

### LITTERAL_HOMOGRAPHE (nouvelle) ; CONTROLER_GOTO : NOMS, NOTER_NOM

**Ancre**

```ada
    if DEFN /= TREE_VOID and then DEFN.PT = P and then DEFN.TY in CLASS_TYPE_NAME then
      return D (SM_TYPE_SPEC, DEFN);
    end if;
    return TREE_VOID;
  end SOUS_TYPE_DE_MARQUE;

```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 107 (LRM 8.3) : UNE FONCTION SANS PARAMETRE EST HOMOGRAPHE D'UN LITTERAL D'ENUMERATION DE
      --|	MEME NOM ET DE MEME TYPE, DECLARE DANS LA MEME REGION (PAS UN LITTERAL DERIVE, IMPLICITE).
  function LITTERAL_HOMOGRAPHE (SOURCE_NAME, SOURCE_DEF, HEADER : TREE) return BOOLEAN is
    DEFS	: SEQ_TYPE;
    DEF	: TREE;
    LIT	: TREE;
    RESULTAT	: TREE;
  begin
    if SOURCE_NAME.TY /= DN_FUNCTION_ID or else HEADER.PT /= P or else HEADER.TY /= DN_FUNCTION_SPEC
      or else ( D (AS_PARAM_S, HEADER) /= TREE_VOID and then not IS_EMPTY (LIST (D (AS_PARAM_S, HEADER))) )
      or else D (AS_NAME, HEADER).PT /= P
    then
      return False;
    end if;
    RESULTAT := GET_BASE_TYPE (D (AS_NAME, HEADER));
    if RESULTAT = TREE_VOID or else RESULTAT.PT /= P or else RESULTAT.TY /= DN_ENUMERATION
      or else ( A_ATTRIBUT (SM_DERIVED, RESULTAT) and then D (SM_DERIVED, RESULTAT) /= TREE_VOID )
    then
      return False;
    end if;
    DEFS := LIST (D (LX_SYMREP, SOURCE_NAME));
    while not IS_EMPTY (DEFS) loop
      POP (DEFS, DEF);
      if DEF /= SOURCE_DEF and then DEF.PT = P and then DEF.TY = DN_DEF
        and then D (XD_REGION_DEF, DEF) = D (XD_REGION_DEF, SOURCE_DEF)
      then
        LIT := D (XD_SOURCE_NAME, DEF);
        if LIT.PT = P and then LIT.TY in CLASS_ENUM_LITERAL
          and then GET_BASE_TYPE (D (SM_OBJ_TYPE, LIT)) = RESULTAT
        then
	return True;
        end if;
      end if;
    end loop;
    return False;
  end LITTERAL_HOMOGRAPHE;

```

### CONTROLER_GOTO, DN_LABELED (noms distincts ; etiquette cachee par un parametre de boucle)

**Ancre**

```ada
    ETIQUETTES	: TABLE_TREE;							--| ETIQUETTE -> SUITE QUI LA CONTIENT
    SUITES		: TABLE_TREE;
    NB_ETIQUETTES	: NATURAL	:= 0;
    CHAINE		: TABLE_TREE;							--| SUITES ENGLOBANTES DU POINT COURANT
    PROFONDEUR	: NATURAL	:= 0;
    COLLECTE	: BOOLEAN	:= True;
```

**Bloc à insérer après l'ancre**

```ada
    NOMS		: TABLE_TREE;							--| LOT 107 : ETIQUETTES, NOMS DE BOUCLE
    NB_NOMS		: NATURAL	:= 0;						--| ET DE BLOC DU CORPS ENTIER

    procedure NOTER_NOM (ID : TREE) is							--| LOT 107 (LRM 5.1) : DISTINCTS DANS
    begin											--| TOUT LE CORPS, BLOCS ET ACCEPT
      if not COLLECTE or else ID = TREE_VOID or else ID.PT /= P or else D (LX_SYMREP, ID).PT /= P then	--| COMPRIS (b83a01a/b/c)
        return;
      end if;
      for I in 1 .. NB_NOMS loop
        if PRINT_NAME (D (LX_SYMREP, NOMS (I))) = PRINT_NAME (D (LX_SYMREP, ID)) then
	ERROR (D (LX_SRCPOS, ID), "LABEL, LOOP OR BLOCK NAME NOT DISTINCT IN THE BODY (LRM 5.1)");
	return;
        end if;
      end loop;
      if NB_NOMS < MAX then
        NB_NOMS := NB_NOMS + 1;
        NOMS (NB_NOMS) := ID;
      end if;
    end NOTER_NOM;
```

### VISITER_INSTRUCTION, DN_LOOP (nom de boucle)

**Ancre**

```ada
      case STM.TY is
        when DN_LABELED =>
	if COLLECTE then
	  ELEMS := LIST (D (AS_SOURCE_NAME_S, STM));
	  while not IS_EMPTY (ELEMS) loop
	    POP (ELEMS, ELEM);
```

**Bloc à remplacer**

```ada
	    for I in 1 .. NB_ETIQUETTES loop						--| MEME NOM DANS LE MEME BLOC (LRM 5.1 ;
	      if PORTEES (I) = PORTEE and then ELEM.PT = P and then ETIQUETTES (I).PT = P	--| b53009b)
	        and then PRINT_NAME (D (LX_SYMREP, ETIQUETTES (I))) = PRINT_NAME (D (LX_SYMREP, ELEM))
	      then
	        ERROR (D (LX_SRCPOS, ELEM), "DUPLICATE LABEL IN THE SAME BODY OR BLOCK");
```

**Bloc à insérer à la place**

```ada
	    NOTER_NOM (ELEM);								--| LOT 98 (b53009b), 107
	    for J in 1 .. NB_BOUCLES loop							--| LOT 107 (LRM 8.3) : ETIQUETTE CACHEE
	      if ELEM.PT = P and then BOUCLES (J).PT = P					--| PAR LE PARAMETRE D'UNE BOUCLE
	        and then D (AS_ITERATION, BOUCLES (J)).PT = P					--| ENGLOBANTE (b83a05a)
	        and then ( D (AS_ITERATION, BOUCLES (J)).TY = DN_FOR or else D (AS_ITERATION, BOUCLES (J)).TY = DN_REVERSE )
	        and then D (AS_SOURCE_NAME, D (AS_ITERATION, BOUCLES (J))).PT = P
	        and then PRINT_NAME (D (LX_SYMREP, D (AS_SOURCE_NAME, D (AS_ITERATION, BOUCLES (J)))))
		     = PRINT_NAME (D (LX_SYMREP, ELEM))
	      then
	        ERROR (D (LX_SRCPOS, ELEM), "LABEL NOT VISIBLE : HIDDEN BY A LOOP PARAMETER (LRM 8.3)");
```

### VISITER_INSTRUCTION, DN_BLOCK (nom de bloc)

**Ancre**

```ada
	  if ELEM.TY = DN_WHILE then
	    REQ_UTIL.VERIFIER_LECTURES (D (AS_EXP, ELEM));
	  elsif ELEM.TY = DN_FOR or else ELEM.TY = DN_REVERSE then
	    REQ_UTIL.VERIFIER_LECTURES (D (AS_DISCRETE_RANGE, ELEM));
	  end if;
	end if;
```

**Bloc à remplacer**

```ada
	SAUVE := NB_BOUCLES;
	if NB_BOUCLES < MAX then
	  NB_BOUCLES := NB_BOUCLES + 1;
	  BOUCLES (NB_BOUCLES) := STM;
	end if;
	VISITER_SUITE (D (AS_STM_S, STM));
	NB_BOUCLES := SAUVE;
        when DN_BLOCK =>
```

**Bloc à insérer à la place**

```ada
	NOTER_NOM (D (AS_SOURCE_NAME, STM));							--| LOT 107 : NOM DE BOUCLE
	SAUVE := NB_BOUCLES;
	if NB_BOUCLES < MAX then
	  NB_BOUCLES := NB_BOUCLES + 1;
	  BOUCLES (NB_BOUCLES) := STM;
	end if;
	VISITER_SUITE (D (AS_STM_S, STM));
	NB_BOUCLES := SAUVE;
        when DN_BLOCK =>
	NOTER_NOM (D (AS_SOURCE_NAME, STM));							--| LOT 107 : NOM DE BLOC
```

### WALK, DN_SUBPROGRAM_DECL (homographe d'un litteral)

**Ancre**

```ada
	  MAKE_DEF_IN_ERROR (SOURCE_DEF);
	elsif PRIOR_DEF /= TREE_VOID then
	  if D (XD_HEADER, PRIOR_DEF) /= TREE_FALSE then
	    ERROR (D (LX_SRCPOS, SOURCE_NAME), "DUPLICATE DEF FOR SUBPROGRAM NAME - " & PRINT_NAME (D (LX_SYMREP, SOURCE_NAME)));
	  end if;
	  MAKE_DEF_IN_ERROR (SOURCE_DEF);
```

**Bloc à remplacer**

```ada
	else
```

**Bloc à insérer à la place**

```ada
	elsif LITTERAL_HOMOGRAPHE (SOURCE_NAME, SOURCE_DEF, HEADER) then				--| LOT 107 (LRM 8.3) : FONCTION SANS
	  ERROR (D (LX_SRCPOS, SOURCE_NAME), "HOMOGRAPH OF AN ENUMERATION LITERAL - " & PRINT_NAME (D (LX_SYMREP, SOURCE_NAME)));
	  MAKE_DEF_IN_ERROR (SOURCE_DEF);								--| PARAMETRE ET LITTERAL DU MEME TYPE
	else											--| DANS LA MEME REGION (b83004a)
```


## `idl-sem_phase-rep_clau.adb`

### REP_CLAU : TYPE_FORMEL deplacee dans REQ_UTIL

**Ancre**

```ada
        return D (XD_REGION_DEF, DEF) = H.REGION_DEF and then not (H.IS_IN_BODY and then DB (XD_IS_IN_SPEC, DEF));
      end if;
    end loop;
    return TRUE;
  end MEME_PARTIE;

```

**Bloc à remplacer**

```ada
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
```

**Bloc à insérer à la place**

```ada
      --|	TYPE_FORMEL : DANS REQ_UTIL DEPUIS LE LOT 107 (LRM 13.1(10)).
```

### PREFIXE_DE_CLAUSE (REQ_UTIL.TYPE_FORMEL)

**Ancre**

```ada
      return FALSE;
    end if;
    if not MEME_PARTIE (PREFIX, ID, H) then
      ERROR (D (LX_SRCPOS, ATTRIBUTE), "REPRESENTATION CLAUSE NOT IN THE DECLARATIVE PART OF THE TYPE (LRM 13.1)");
      return FALSE;
    end if;
```

**Bloc à remplacer**

```ada
    if TYPE_FORMEL (ID) then
```

**Bloc à insérer à la place**

```ada
    if REQ_UTIL.TYPE_FORMEL (ID) then
```


## `idl-sem_phase-req_util.adb`

### TYPE_FORMEL (deplacee, parametre DERIVES)

**Ancre**

```ada
        end if;
      when others =>
        null;
    end case;
  end FORCER_PAR_EXPRESSION;

```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 107 : TYPE FORMEL GENERIQUE, OU DERIVE (A TRAVERS SES PARENTS) D'UN TYPE FORMEL SI DERIVES
      --|	(LRM 5.4, 13.1(10)).
  function TYPE_FORMEL (ID : TREE; DERIVES : BOOLEAN := TRUE) return BOOLEAN is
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
      if not DERIVES then
        return FALSE;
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

```

### DOMAINE_DU_CASE (objet formel IN OUT)

**Ancre**

```ada
      else
        DEFN := D (SM_DEFN, EXP);
      end if;
      if DEFN.PT = P and then DEFN.TY in CLASS_OBJECT_NAME and then A_ATTRIBUT (SM_OBJ_TYPE, DEFN) then
        ST := D (SM_OBJ_TYPE, DEFN);
      end if;
```

**Bloc à insérer après l'ancre**

```ada
      if DEFN.PT = P and then DEFN.TY = DN_IN_OUT_ID and then A_ATTRIBUT (XD_REGION, DEFN)		--| LOT 107 (LRM 12.1.1) : OBJET
        and then D (XD_REGION, DEFN).PT = P and then D (XD_REGION, DEFN).TY = DN_GENERIC_ID		--| FORMEL IN OUT : SOUS-TYPE DE
      then												--| L'ACTUEL, PAS STATIQUE (b54b02d)
        ST := TREE_VOID;
      end if;
```

### CONTROLER_CHOIX_DISCRETS (UNIVERSEL)

**Ancre**

```ada
        return ST;
      end if;
    end if;
    return TREE_VOID;
  end DOMAINE_DU_CASE;

```

**Bloc à remplacer**

```ada
  procedure CONTROLER_CHOIX_DISCRETS (ELEMS, DOMAINE : TREE) is
```

**Bloc à insérer à la place**

```ada
  procedure CONTROLER_CHOIX_DISCRETS (ELEMS, DOMAINE : TREE; UNIVERSEL : BOOLEAN := FALSE) is
```

### CONTROLER_CHOIX_DISCRETS (universal_integer : OTHERS exige)

**Ancre**

```ada
	  NB := NB + 1;
	  VUS (NB) := ( BAS, HAUT );
	end if;
        end loop;
      end if;
    end loop;
```

**Bloc à insérer après l'ancre**

```ada
    if UNIVERSEL and then not AUTRES and then not FAUTE and then DERNIER /= TREE_VOID then	--| LOT 107 (LRM 5.4) : UNIVERSAL_INTEGER,
      ERROR (D (LX_SRCPOS, DERNIER), "MISSING CHOICES (NO OTHERS)");				--| OTHERS EXIGE (b54b01b)
      return;
    end if;
```


## `idl-sem_phase-stm_walk.adb`

### DECLARE_ONE_LABEL_BLOCK_LOOP_ID (CHECK_UNIQUE_DEF)

**Ancre**

```ada
	      -- (CALLED ONLY BY DECLARE_LABEL_BLOCK_LOOP_IDS)
	      -- CREATES DEF NODE FOR THE SOURCE NAME AND SETS ITS SM_STM
	      -- ... ATTRIBUTE TO THE STATEMENT REFERRED TO

    SOURCE_DEF : TREE := MAKE_DEF_FOR_ID (SOURCE_NAME, H);
  begin
```

**Bloc à remplacer**

```ada
    MAKE_DEF_VISIBLE (SOURCE_DEF);
```

**Bloc à insérer à la place**

```ada
    CHECK_UNIQUE_DEF (SOURCE_DEF);								--| LOT 107 (LRM 5.1, 8.3) : HOMOGRAPHE
    MAKE_DEF_VISIBLE (SOURCE_DEF);								--| D'UNE DECLARATION DU CORPS (b83a06b)
```

### WALK_STM, DN_CASE (type formel generique)

**Ancre**

```ada
				-- $$$$ REQUIRE_NOT_GENERIC_FORMAL_TYPE(EXP, TYPESET);
				-- ???? IS THIS USED IN OVERLOAD RESOLUTION?
	REQUIRE_UNIQUE_TYPE (EXP, TYPESET);
	REQUIRED_TYPE := GET_THE_TYPE (TYPESET);
	EXP	    := RESOLVE_EXP (EXP, REQUIRED_TYPE);
	D (AS_EXP, STM, EXP);
```

**Bloc à insérer après l'ancre**

```ada
	if REQUIRED_TYPE /= TREE_VOID and then REQUIRED_TYPE.PT = P					--| LOT 107 (LRM 5.4) : PAS D'EXPRESSION
	  and then A_ATTRIBUT (XD_SOURCE_NAME, GET_BASE_TYPE (REQUIRED_TYPE))				--| D'UN TYPE FORMEL GENERIQUE (b54a08a)
	  and then REQ_UTIL.TYPE_FORMEL (D (XD_SOURCE_NAME, GET_BASE_TYPE (REQUIRED_TYPE)), DERIVES => FALSE)
	then
	  ERROR (D (LX_SRCPOS, EXP), "CASE EXPRESSION OF A GENERIC FORMAL TYPE (LRM 5.4)");
	end if;
```

### WALK_STM, DN_CASE (expression ambigue ; UNIVERSEL)

**Ancre**

```ada
	    WALK (D (AS_PRAGMA, ALTERNATIVE), H);

					      -- ELSE -- SINCE IT MUST BE AN ALTERNATIVE
	  else

					      -- WALK THE LIST OF CHOICES
```

**Bloc à remplacer**

```ada
	    WALK_DISCRETE_CHOICE_S (D (AS_CHOICE_S, ALTERNATIVE), REQUIRED_TYPE);

					      -- WALK THE SEQUENCE OF STATEMENTS FOR THIS CHOICE
	    WALK_STM_S (D (AS_STM_S, ALTERNATIVE), H);
	  end if;
	end loop;

				-- LOT 102 : CHOIX COMPLETS ET DISJOINTS (LRM 5.4)
	REQ_UTIL.CONTROLER_CHOIX_DISCRETS (ALTERNATIVE_S, REQ_UTIL.DOMAINE_DU_CASE (EXP));
```

**Bloc à insérer à la place**

```ada
	    if REQUIRED_TYPE /= TREE_VOID then							--| LOT 107 : EXPRESSION AMBIGUE (DEJA
	      WALK_DISCRETE_CHOICE_S (D (AS_CHOICE_S, ALTERNATIVE), REQUIRED_TYPE);			--| SIGNALEE) : PAS DE CASCADE SUR LES
	    end if;										--| CHOIX (b54a60a)

					      -- WALK THE SEQUENCE OF STATEMENTS FOR THIS CHOICE
	    WALK_STM_S (D (AS_STM_S, ALTERNATIVE), H);
	  end if;
	end loop;

				-- LOT 102 : CHOIX COMPLETS ET DISJOINTS (LRM 5.4)
	if REQUIRED_TYPE /= TREE_VOID then
	  REQ_UTIL.CONTROLER_CHOIX_DISCRETS (ALTERNATIVE_S, REQ_UTIL.DOMAINE_DU_CASE (EXP),
				       UNIVERSEL => REQUIRED_TYPE.PT = P and then REQUIRED_TYPE.TY = DN_UNIVERSAL_INTEGER);
	end if;
```


## `idl-sem_phase.adb`

### REQ_UTIL : specifications

**Ancre**

```ada
    procedure CONTROLER_ACTUEL_NON_CONTRAINT	( FS, ACT, SITE :TREE );				--| LOT 99 (LRM 12.3.2)
    procedure RECOPIER_MARQUE			( ORIGINAL, COPIE :TREE );				--| LOT 99 (LRM 12.3.2)
    procedure CONTROLER_OTHERS			( EXP, CONTEXTE :TREE; SANS_CONTEXTE :BOOLEAN := FALSE );	--| LOT 99 (LRM 4.3.2)
    procedure VERIFIER_INCOMPLETS		( DECL_S :TREE; SITE :TREE := TREE_VOID );		--| LOT 100 (LRM 3.8.1)
    procedure VERIFIER_CORPS			( DECL_S, ITEM_S, SITE :TREE );			--| LOT 102 (LRM 3.9, 7.3, 9.1)
    procedure NOTER_CORPS			( ID :TREE );					--| LOT 102 : SOUS-PROGRAMME A CORPS
```

**Bloc à remplacer**

```ada
    procedure CONTROLER_CHOIX_DISCRETS	( ELEMS, DOMAINE :TREE );			--| LOT 102 (LRM 3.7.3, 5.4)
```

**Bloc à insérer à la place**

```ada
    procedure CONTROLER_CHOIX_DISCRETS	( ELEMS, DOMAINE :TREE;				--| LOT 102 (LRM 3.7.3, 5.4) ; LOT 107 :
					  UNIVERSEL :BOOLEAN := FALSE );		--| EXPRESSION UNIVERSAL_INTEGER
    function  TYPE_FORMEL			( ID :TREE;  DERIVES :BOOLEAN := TRUE )	return BOOLEAN;	--| LOT 107 : TYPE FORMEL GENERIQUE
											--| (OU DERIVE D'UN FORMEL)
```


## `tests_TLALOC/legal107.ada`

### Nouveau temoin (tests_TLALOC/legal107.ada, fichier entier)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
-- LEGAL107 : lot 107.
--   Programme legal que les controles ajoutes au lot 107 doivent accepter :
--   litteraux bases avec ':' a la place de '#' (LRM 2.10), et litteraux
--   decimaux et bases ordinaires ; etiquette d'un bloc homonyme d'une
--   declaration du corps englobant (declaree dans le bloc, LRM 5.1) ; memes
--   noms d'etiquette et de boucle dans deux corps differents ; case sur un
--   nombre nomme avec OTHERS ; case sur un objet formel IN OUT avec OTHERS ;
--   fonction sans parametre homonyme d'un litteral d'un type derive (le
--   litteral derive est implicite : la fonction le cache, LRM 8.3).
WITH REPORT; USE REPORT;
PROCEDURE LEGAL107 IS

     TYPE COULEUR IS (ROUGE, VERT, BLEU);
     TYPE TEINTE IS NEW COULEUR;

     FUNCTION ROUGE RETURN TEINTE;

     I     : INTEGER := 16:FF:;
     J     : INTEGER := 2#1010#;
     F     : FLOAT := 16:F.8:E1;
     DEUX  : CONSTANT := 2;
     MARQUE : EXCEPTION;
     N     : INTEGER := 0;

     GENERIC
          V : IN OUT INTEGER;
     PROCEDURE CLASSER;

     PROCEDURE CLASSER IS
     BEGIN
          CASE V IS
               WHEN 1 .. 5 => V := 1;
               WHEN OTHERS => V := 2;
          END CASE;
     END CLASSER;

     PROCEDURE CLASSER_N IS NEW CLASSER (N);

     FUNCTION ROUGE RETURN TEINTE IS
     BEGIN
          RETURN BLEU;
     END ROUGE;

     PROCEDURE P1 IS
     BEGIN
          BOUCLE : FOR K IN 1 .. 2 LOOP
               EXIT BOUCLE;
          END LOOP BOUCLE;
          << FIN >> NULL;
     END P1;

     PROCEDURE P2 IS
     BEGIN
          BOUCLE : FOR K IN 1 .. 2 LOOP
               EXIT BOUCLE;
          END LOOP BOUCLE;
          << FIN >> NULL;
     END P2;

BEGIN
     TEST ("LEGAL107", "LEXIQUE, CASE, ETIQUETTES, LOT 107");

     IF I /= 255 OR J /= 10 OR F /= 248.0 THEN
          FAILED ("LITTERAUX BASES");
     END IF;

     BLOC :
     DECLARE
     BEGIN
          << MARQUE >> NULL;
          GOTO SUITE;
          << SUITE >> NULL;
     END BLOC;

     CASE DEUX IS
          WHEN 1 => FAILED ("CASE UNIVERSEL 1");
          WHEN 2 => NULL;
          WHEN OTHERS => FAILED ("CASE UNIVERSEL 2");
     END CASE;

     N := IDENT_INT (3);
     CLASSER_N;
     IF N /= 1 THEN
          FAILED ("CASE SUR UN FORMEL IN OUT");
     END IF;

     IF TEINTE'(ROUGE) /= TEINTE'(BLEU) THEN
          FAILED ("FONCTION HOMONYME D'UN LITTERAL DERIVE");
     END IF;

     P1;
     P2;
     RESULT;
END LEGAL107;
```

