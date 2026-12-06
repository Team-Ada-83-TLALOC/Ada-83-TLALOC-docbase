# Lot 102 : corps exigés (LRM 3.9, 7.3, 9.1), constantes différées (7.4.3), choix d'un case et d'une partie variante (3.7.3, 5.4) ; privé complété par un dérivé d'article contraint (expanseur)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### RACINE_DERIVEE (prive complete par un derive contraint)

**Ancre**

```ada
  function	RACINE_DERIVEE	( NOM, T : TREE )	return TREE
  is		-------------
	--| Lot 31 : TYPE N IS NEW R (C) -- la base de la vue contrainte est le record DERIVE
	--| anonyme, dont le nom source est N lui-meme et qui n'a pas de disposition propre
	--| (alias de N sur N : symboles introuvables, derrec1).  Remonter SM_DERIVED jusqu'au
	--| record qui porte la disposition (representation identique, LRM 3.4).
```

**Bloc à remplacer**

```ada
    R	: TREE	:= ROOT_RECORD( T );
  begin
    while  R.TY = DN_RECORD  and then  D( XD_SOURCE_NAME, R ) = NOM
```

**Bloc à insérer à la place**

```ada
	--| Lot 102 : pour le type complet d'un prive, le record derive porte le nom du PRIVE
	--| (SM_FIRST du nom complet, LRM 7.4.1) : PRIVE ... ; TYPE P IS NEW CREC.
    R	: TREE	:= ROOT_RECORD( T );
    PREMIER	: TREE	:= NOM;
  begin
    if  NOM.PT = P  and then  A_ATTRIBUT( SM_FIRST, NOM )  and then  D( SM_FIRST, NOM ) /= TREE_VOID  then
      PREMIER := D( SM_FIRST, NOM );
    end if;
    while  R.TY = DN_RECORD
      and then  ( D( XD_SOURCE_NAME, R ) = NOM  or else  D( XD_SOURCE_NAME, R ) = PREMIER )
```

### CODE_CONSTRAINED_RECORD_DECL (record derive anonyme elabore)

**Ancre**

```ada
    raise PROGRAM_ERROR;
  end if;

  DI( CD_LEVEL, TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
  DB( CD_COMPILED, TYPE_SPEC, TRUE );

```

**Bloc à insérer après l'ancre**

```ada
  declare										--| lot 102 : TYPE N IS NEW R (C), N prive
    R	: TREE	:= ROOT_RECORD( TYPE_SPEC );						--| ou non : le record derive anonyme
  begin											--| (nom source N) n'a pas de disposition
    while  R /= BASE_REC  and then  R.TY = DN_RECORD						--| propre ; il est designe par N, dont le
      and then  ( D( CD_LEVEL, R ).PT = P  and then  D( CD_LEVEL, R ).TY = DN_VIRGIN )		--| namespace ci-dessous porte use__info,
    loop											--| SIZ__, size et les composants (resultat
      DI( CD_LEVEL, R, INTEGER( CODI.CUR_LEVEL ) );						--| de fonction, patron d'objet)
      DB( CD_COMPILED, R, TRUE );
      exit when  D( SM_DERIVED, R ) = TREE_VOID;
      R := ROOT_RECORD( D( SM_DERIVED, R ) );
    end loop;
  end;

```


## `expander-declarations.adb`

### CODE_VC_NAME (objet d'un prive complete par un sous-type contraint)

**Ancre**

```ada
	end if;
        end;

        if  A_PATRON_CONTRAINTE( TYPE_SPEC )							--| lot 51 (LRM 3.7.4) : objet CONTRAINT
          and then  ( ( TYPE_SPEC.TY = DN_CONSTRAINED_RECORD						--| d'un sous-type anonyme (C : R (3)), ou
		      and then  not ( ( TYPE_NAME.TY = DN_SUBTYPE_ID  or else  TYPE_NAME.TY = DN_TYPE_ID )	--| constante : patron anonyme contraint
```

**Bloc à remplacer**

```ada
				      and then  D( SM_TYPE_SPEC, TYPE_NAME ) = TYPE_SPEC ) )		--| (un sous-type nomme a le sien)
```

**Bloc à insérer à la place**

```ada
				      and then  D( SM_TYPE_SPEC, TYPE_NAME ) = TYPE_SPEC )		--| (un sous-type nomme a le sien)
			      and then  not ( TYPE_NAME.TY in DN_PRIVATE_TYPE_ID .. DN_L_PRIVATE_TYPE_ID		--| lot 102 : prive complete par un
				      and then  CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, TYPE_NAME ) ) = TYPE_SPEC ) )	--| sous-type contraint (son patron)
```


## `idl-sem_phase-def_walk.adb`

### WALK_COMP_LIST (DEFAUT_PERMIS, LRM 7.4.3)

**Ancre**

```ada
	      -- ... IN A RECORD DECLARATION OR [RECURSIVELY] IN A VARIANT PART
	      -- ... (CALLED FROM EVAL_TYPE_DEF FOR RECORD DECLARATION)

    DECL_S       : constant TREE := D (AS_DECL_S, COMP_LIST);
    VARIANT_PART : constant TREE := D (AS_VARIANT_PART, COMP_LIST);
    PRAGMA_S     : constant TREE := D (AS_PRAGMA_S, COMP_LIST);
```

**Bloc à remplacer**

```ada

  begin

	      -- WALK THE FIXED PART
    WALK_ITEM_S (DECL_S, H);
```

**Bloc à insérer à la place**

```ada
    SAUVE_DEFAUT : constant BOOLEAN := VIS_UTIL.DEFAUT_PERMIS;					--| LOT 102 (LRM 7.4.3)

  begin

	      -- WALK THE FIXED PART
    VIS_UTIL.DEFAUT_PERMIS := TRUE;
    WALK_ITEM_S (DECL_S, H);
    VIS_UTIL.DEFAUT_PERMIS := SAUVE_DEFAUT;
```

### WALK_COMP_LIST, partie variante (CONTROLER_CHOIX_DISCRETS)

**Ancre**

```ada
	else

				        -- WALK THE PRAGMA
	  WALK (D (AS_PRAGMA, VARIANT), H);
	end if;
        end loop;
```

**Bloc à insérer après l'ancre**

```ada
        if NAME.PT = P and then D (SM_DEFN, NAME).PT = P and then A_ATTRIBUT (SM_OBJ_TYPE, D (SM_DEFN, NAME)) then	--| LOT 102 :
	  declare										--| CHOIX COMPLETS ET
	    ST	: TREE	:= D (SM_OBJ_TYPE, D (SM_DEFN, NAME));					--| DISJOINTS (LRM 3.7.3)
	  begin
	    if ST.PT /= P or else ST.TY not in CLASS_SCALAR or else not CHK_STAT.IS_STATIC_SUBTYPE (ST) then
	      ST := GET_BASE_TYPE (ST);
	      if ST.PT /= P or else ST.TY not in CLASS_SCALAR or else not CHK_STAT.IS_STATIC_SUBTYPE (ST) then
	        ST := TREE_VOID;
	      end if;
	    end if;
	    REQ_UTIL.CONTROLER_CHOIX_DISCRETS (VARIANT_S, ST);
	  end;
        end if;
```


## `idl-sem_phase-nod_walk.adb`

### FINISH_PARAM_S (DEFAUT_PERMIS)

**Ancre**

```ada
      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE FINISH_PARAM_S
  procedure FINISH_PARAM_S (DECL_S : TREE; H : H_TYPE) is
    DECL_LIST : SEQ_TYPE := LIST (DECL_S);
    DECL	    : TREE;
    SAUVE	    : constant TREE := VIS_UTIL.PARTIE_FORMELLE;					--| LOT 101
```

**Bloc à remplacer**

```ada
  begin
    VIS_UTIL.PARTIE_FORMELLE := DECL_S;
    while not IS_EMPTY (DECL_LIST) loop
      POP (DECL_LIST, DECL);
      WALK (DECL, H);
      FINISH_PARAM_DECL (DECL, H);
    end loop;
    VIS_UTIL.PARTIE_FORMELLE := SAUVE;
```

**Bloc à insérer à la place**

```ada
    SAUVE_DEFAUT  : constant BOOLEAN := VIS_UTIL.DEFAUT_PERMIS;					--| LOT 102 (LRM 7.4.3)
  begin
    VIS_UTIL.PARTIE_FORMELLE := DECL_S;
    VIS_UTIL.DEFAUT_PERMIS := TRUE;
    while not IS_EMPTY (DECL_LIST) loop
      POP (DECL_LIST, DECL);
      WALK (DECL, H);
      FINISH_PARAM_DECL (DECL, H);
    end loop;
    VIS_UTIL.PARTIE_FORMELLE := SAUVE;
    VIS_UTIL.DEFAUT_PERMIS := SAUVE_DEFAUT;
```

### VERIFIER_PRIVES (constante differee non completee)

**Ancre**

```ada
    if DECL_S1.PT /= P or else DECL_S1.TY not in CLASS_SEQUENCES then
      return;
    end if;
    SEQ := LIST (DECL_S1);
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, DECL);
```

**Bloc à insérer après l'ancre**

```ada
      if DECL.PT = P and then DECL.TY = DN_DEFERRED_CONSTANT_DECL then				--| LOT 102 : CONSTANTE DIFFEREE
        declare										--| SANS DECLARATION COMPLETE
	NOMS	: SEQ_TYPE	:= LIST (D (AS_SOURCE_NAME_S, DECL));				--| (LRM 7.4.3 ; b74301a)
	NOM	: TREE;
        begin
	while not IS_EMPTY (NOMS) loop
	  POP (NOMS, NOM);
	  if NOM.PT = P and then NOM.TY = DN_CONSTANT_ID and then D (SM_INIT_EXP, NOM) = TREE_VOID
	    and then REQ_UTIL.MARQUE_DIFFEREE (NOM) /= TREE_VOID and then not HOMONYME_EN_ERREUR (NOM)
	  then
	    ERROR (SITE, "DEFERRED CONSTANT " & PRINT_NAME (D (LX_SYMREP, NOM)) & " NOT COMPLETED IN THE PRIVATE PART");
	  end if;
	end loop;
        end;
      end if;
```

### FIN_DU_CORPS, FIN_DU_PAQUETAGE, FIN_DES_DECLARATIONS

**Ancre**

```ada
	end if;
        end if;
      end if;
    end loop;
  end VERIFIER_PRIVES;

```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 102 : POSITIONS SOURCE POUR LES CORPS MANQUANTS.  FIN_DES_DECLARATIONS : PREMIERE INSTRUCTION
      --|	(LIGNE QUI SUIT LE BEGIN), A DEFAUT LA FIN DU CORPS ; FIN_DU_CORPS : LE "END" (AS_ALTERNATIVE_S, QUI
      --|	PORTE LA POSITION DE LA FIN QUAND IL N'Y A PAS DE TRAITE-EXCEPTION)
  function FIN_DU_CORPS (BLOCK_BODY : TREE) return TREE is
    ALT	: constant TREE	:= D (AS_ALTERNATIVE_S, BLOCK_BODY);
  begin
    if ALT.PT = P and then A_ATTRIBUT (LX_SRCPOS, ALT) and then D (LX_SRCPOS, ALT) /= TREE_VOID then
      return D (LX_SRCPOS, ALT);
    end if;
    return D (LX_SRCPOS, BLOCK_BODY);
  end FIN_DU_CORPS;

      --|	FIN D'UN CORPS DE PAQUETAGE : SANS INSTRUCTIONS, AS_ALTERNATIVE_S PORTE LE LEXEME QUI SUIT LE CORPS ;
      --|	ON PREND LA FIN DU DERNIER ELEMENT DECLARE (CORPS : SON "END"), A DEFAUT LA LIGNE "PACKAGE BODY"
  function FIN_DU_PAQUETAGE (NODE, BLOCK_BODY : TREE) return TREE is
    STM_S	: constant TREE	:= D (AS_STM_S, BLOCK_BODY);
    ITEM_S	: constant TREE	:= D (AS_ITEM_S, BLOCK_BODY);
    SEQ	: SEQ_TYPE;
    ITEM	: TREE	:= TREE_VOID;
  begin
    if STM_S.PT = P and then STM_S.TY in CLASS_SEQUENCES and then not IS_EMPTY (LIST (STM_S)) then
      return FIN_DU_CORPS (BLOCK_BODY);
    end if;
    if ITEM_S.PT = P and then ITEM_S.TY in CLASS_SEQUENCES then
      SEQ := LIST (ITEM_S);
      while not IS_EMPTY (SEQ) loop
        POP (SEQ, ITEM);
      end loop;
    end if;
    if ITEM.PT = P and then ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY or else ITEM.TY = DN_TASK_BODY )
      and then D (AS_BODY, ITEM).PT = P and then D (AS_BODY, ITEM).TY = DN_BLOCK_BODY
    then
      return FIN_DU_CORPS (D (AS_BODY, ITEM));
    elsif ITEM.PT = P and then A_ATTRIBUT (LX_SRCPOS, ITEM) then
      return D (LX_SRCPOS, ITEM);
    end if;
    return D (LX_SRCPOS, NODE);
  end FIN_DU_PAQUETAGE;

  function FIN_DES_DECLARATIONS (BLOCK_BODY : TREE) return TREE is
    STM_S	: constant TREE	:= D (AS_STM_S, BLOCK_BODY);
  begin
    if STM_S.PT = P and then STM_S.TY in CLASS_SEQUENCES and then not IS_EMPTY (LIST (STM_S))
      and then A_ATTRIBUT (LX_SRCPOS, STM_S) and then D (LX_SRCPOS, STM_S) /= TREE_VOID
    then
      return D (LX_SRCPOS, STM_S);
    end if;
    return FIN_DU_CORPS (BLOCK_BODY);
  end FIN_DES_DECLARATIONS;

```

### WALK_UNIT_DESC, DN_BLOCK_BODY (VERIFIER_CORPS)

**Ancre**

```ada
	ALTERNATIVE_S    : TREE := D (AS_ALTERNATIVE_S, NODE);
	ALTERNATIVE_LIST : SEQ_TYPE;
	ALTERNATIVE      : TREE;
        begin
	WALK_ITEM_S (ITEM_S, H);
	REQ_UTIL.VERIFIER_INCOMPLETS (ITEM_S);							--| LOT 100 (LRM 3.8.1)
```

**Bloc à insérer après l'ancre**

```ada
	REQ_UTIL.VERIFIER_CORPS (ITEM_S, ITEM_S, FIN_DES_DECLARATIONS (NODE));				--| LOT 102 (LRM 3.9)
```

### CONFORMER_DIFFEREE

**Ancre**

```ada
        ERROR (D (LX_SRCPOS, NODE), "LIMITED FULL TYPE, BUT OUT PARAMETER IN VISIBLE PART");
      end if;
    end if;
  end VERIFIER_COMPLETION;
      --|-------------------------------------------------------------------------------------------
      --|	      FUNCTION IS_CONSTANT_EXP
```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 102 : LA DECLARATION COMPLETE D'UNE CONSTANTE DIFFEREE EMPLOIE LA MEME MARQUE (CONFORMITE,
      --|	LRM 7.4.3, 6.3.1 ; b74303a), EVENTUELLEMENT CONTRAINTE (c74307a)
  procedure CONFORMER_DIFFEREE (SOURCE_NAME_S, TYPE_DEF : TREE) is
    NOMS	: SEQ_TYPE	:= LIST (SOURCE_NAME_S);
    NOM, PREMIER, MARQUE	: TREE;
    MARQUE_COMPLETE	: TREE	:= TREE_VOID;
  begin
    if TYPE_DEF.PT = P and then TYPE_DEF.TY = DN_SUBTYPE_INDICATION then			--| UNE CONTRAINTE EST PERMISE
      MARQUE_COMPLETE := GET_NAME_DEFN (D (AS_NAME, TYPE_DEF));					--| (c74307a)
    elsif TYPE_DEF.PT = P and then ( TYPE_DEF.TY = DN_USED_NAME_ID or else TYPE_DEF.TY = DN_USED_OBJECT_ID or else TYPE_DEF.TY = DN_SELECTED ) then
      MARQUE_COMPLETE := GET_NAME_DEFN (TYPE_DEF);
    end if;
    while not IS_EMPTY (NOMS) loop
      POP (NOMS, NOM);
      PREMIER := D (SM_FIRST, NOM);
      if PREMIER.PT = P and then PREMIER /= NOM then
        MARQUE := REQ_UTIL.MARQUE_DIFFEREE (PREMIER);
        if MARQUE /= TREE_VOID and then MARQUE /= MARQUE_COMPLETE then
	ERROR (D (LX_SRCPOS, NOM), "FULL DECLARATION DOES NOT CONFORM TO THE DEFERRED CONSTANT - " & PRINT_NAME (D (LX_SYMREP, NOM)));
        end if;
      end if;
    end loop;
  end CONFORMER_DIFFEREE;

```

### WALK, DN_CONSTANT_DECL (CONFORMER_DIFFEREE)

**Ancre**

```ada
	REQUIRE_NONLIMITED_TYPE (EXP, TYPESET);
	EXP := RESOLVE_EXP (EXP, TYPESET);
	D (AS_EXP, NODE, EXP);
	REQ_UTIL.CONTROLER_OTHERS (EXP, TYPE_SPEC);							--| LOT 99 (LRM 4.3.2)
				-- COMPLETE SOURCE_NAME DEFINITIONS AND MAKE VISIBLE
	INSERT_OBJ_TYPE_AND_INIT_EXP_IN_S (SOURCE_NAME_S, OBJ_TYPE => TYPE_SPEC, INIT_EXP => EXP);
```

**Bloc à insérer après l'ancre**

```ada
	CONFORMER_DIFFEREE (SOURCE_NAME_S, D (AS_TYPE_DEF, NODE));					--| LOT 102 (LRM 7.4.3)
```

### WALK, DN_DEFERRED_CONSTANT_DECL (meme paquetage, NOTER_DIFFEREE)

**Ancre**

```ada
	D (AS_NAME, NODE, NAME);
				-- CHECK THAT CURRENT DECLARATION IS IN VISIBLE PART
				-- ... AND THAT TYPE IS PRIVATE TYPE IS DEFINED IN THIS REGION
				-- ... (OUTSIDE THE PACKAGE, SM_TYPE_SPEC IS NOT VOID)
	if not H.IS_IN_SPEC or else GET_BASE_TYPE (TYPE_SPEC).TY not in CLASS_PRIVATE_SPEC then
	  ERROR (D (LX_SRCPOS, NODE), "DEFERRED CONSTANT NOT ALLOWED");
```

**Bloc à insérer après l'ancre**

```ada
	elsif H.REGION_DEF.PT = P and then D (XD_SOURCE_NAME, GET_BASE_TYPE (TYPE_SPEC)).PT = P		--| LOT 102 : LE TYPE PRIVE EST
	  and then A_ATTRIBUT (XD_REGION, D (XD_SOURCE_NAME, GET_BASE_TYPE (TYPE_SPEC)))			--| DECLARE DANS LE MEME PAQUETAGE
	  and then D (XD_REGION, D (XD_SOURCE_NAME, GET_BASE_TYPE (TYPE_SPEC))) /= D (XD_SOURCE_NAME, H.REGION_DEF)	--| (LRM 7.4.3 ; b74301a)
	then
	  ERROR (D (LX_SRCPOS, NODE), "DEFERRED CONSTANT OF A PRIVATE TYPE DECLARED IN ANOTHER PACKAGE");
	elsif NAME.PT = P and then GET_NAME_DEFN (NAME).PT = P then					--| LOT 102 : MARQUE A CONFORMER
	  declare										--| (LRM 7.4.3 ; b74303a)
	    NOMS	: SEQ_TYPE	:= LIST (SOURCE_NAME_S);
	    NOM	: TREE;
	  begin
	    while not IS_EMPTY (NOMS) loop
	      POP (NOMS, NOM);
	      REQ_UTIL.NOTER_DIFFEREE (NOM, GET_NAME_DEFN (NAME));
	    end loop;
	  end;
```

### WALK, DN_SUBPROGRAM_BODY (NOTER_CORPS)

**Ancre**

```ada
				        -- (LOOK FOR A SUBPROGRAM DECLARATION)
	  MAKE_DEF_VISIBLE (SOURCE_DEF, HEADER);
	  PRIOR_DEF := GET_PRIOR_HOMOGRAPH_DEF (SOURCE_DEF);
	  if PRIOR_DEF /= TREE_VOID then
	    REMOVE_DEF_FROM_ENVIRONMENT (SOURCE_DEF);
	    FIRST_NAME := D (XD_SOURCE_NAME, PRIOR_DEF);
```

**Bloc à insérer après l'ancre**

```ada
	    REQ_UTIL.NOTER_CORPS (FIRST_NAME);							--| LOT 102 : LA DECLARATION A SON
												--| CORPS (VERIFIER_CORPS, LRM 3.9)
```

### WALK, DN_PACKAGE_BODY (VERIFIER_CORPS de la specification)

**Ancre**

```ada
	      REPROCESS_USE_CLAUSES (D (AS_DECL_S2, SPEC), H);
	    end if;
	  end;
	  WALK_UNIT_DESC (SOURCE_NAME, BODY_NODE, H);
	  if D (SM_SPEC, SOURCE_NAME).PT = P and then A_ATTRIBUT (AS_DECL_S2, D (SM_SPEC, SOURCE_NAME)) then	--| LOT 100 : INCOMPLETS DE LA
	    REQ_UTIL.VERIFIER_INCOMPLETS (D (AS_DECL_S2, D (SM_SPEC, SOURCE_NAME)), NODE);		--| PARTIE PRIVEE (LRM 3.8.1)
```

**Bloc à insérer après l'ancre**

```ada
	    if BODY_NODE.PT = P and then BODY_NODE.TY = DN_BLOCK_BODY then				--| LOT 102 : CORPS DES
	      REQ_UTIL.VERIFIER_CORPS (D (AS_DECL_S1, D (SM_SPEC, SOURCE_NAME)), D (AS_ITEM_S, BODY_NODE), FIN_DU_PAQUETAGE (NODE, BODY_NODE));	--| DECLARATIONS DE
	      REQ_UTIL.VERIFIER_CORPS (D (AS_DECL_S2, D (SM_SPEC, SOURCE_NAME)), D (AS_ITEM_S, BODY_NODE), FIN_DU_PAQUETAGE (NODE, BODY_NODE));	--| LA SPECIFICATION (LRM 7.3)
	    end if;
```


## `idl-sem_phase-req_util.adb`

### Variables du corps de REQ_UTIL (DIFFEREES, AVEC_CORPS)

**Ancre**

```ada

  FORMELS_MARQUES	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| LOT 99 : SPECS DE FORMELS MARQUES (LRM 12.3.2)
  ACTUELS_EN_ATTENTE	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| TRIPLETS (SPEC DU FORMEL, ACTUEL, SON TYPE)

  PROFONDEUR_NONLIMITED	: NATURAL	:= 0;						--| LOT 95 : TYPES CIRCULAIRES (b33001a)
  PROFONDEUR_ATTENTE	: NATURAL	:= 0;						--| LOT 95 : EST_EN_ATTENTE
```

**Bloc à insérer après l'ancre**

```ada
  DIFFEREES		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| LOT 102 : COUPLES (CONSTANTE DIFFEREE,
											--| DEFINITION DE SA MARQUE)
  AVEC_CORPS		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);				--| LOT 102 : DECLARATIONS DE SOUS-PROGRAMME
											--| DONT LE CORPS A ETE VU (PAS D'ATTRIBUT
											--| AJOUTE A L'ARBRE : LES COPIES
											--| GENERIQUES LE SUIVRAIENT)
```

### NOTER_CORPS, VERIFIER_CORPS, NOTER_DIFFEREE, CONTROLER_CHOIX_DISCRETS, DOMAINE_DU_CASE

**Ancre**

```ada
	end if;
        end if;
      end if;
    end loop;
  end VERIFIER_INCOMPLETS;

```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 102 : CORPS EXIGES (LRM 3.9, 7.1, 7.3, 9.1).  UNE DECLARATION DE SOUS-PROGRAMME (NI RENOMMAGE, NI
      --|	INSTANCE, NI PRAGMA INTERFACE), DE TACHE, DE GENERIQUE, OU DE PAQUETAGE QUI EN DEMANDE UN, FAITE DANS
      --|	LA LISTE DECL_S, A SON CORPS (OU SA SOUCHE) DANS ITEM_S : LA MEME PARTIE DECLARATIVE (DECL_S = ITEM_S),
      --|	OU LE CORPS DU PAQUETAGE DONT DECL_S EST UNE PARTIE DE LA SPECIFICATION.  ERREUR PLACEE SUR SITE.
  function PAQUETAGE_EXIGE_CORPS (SPEC : TREE) return BOOLEAN;

  procedure NOTER_CORPS (ID : TREE) is
  begin
    if ID.PT = P then
      AVEC_CORPS := APPEND (AVEC_CORPS, ID);
    end if;
  end NOTER_CORPS;

  procedure NOTER_DIFFEREE (ID, MARQUE : TREE) is
  begin
    if ID.PT = P and then MARQUE.PT = P then
      DIFFEREES := APPEND (DIFFEREES, ID);
      DIFFEREES := APPEND (DIFFEREES, MARQUE);
    end if;
  end NOTER_DIFFEREE;

  function MARQUE_DIFFEREE (ID : TREE) return TREE is
    SEQ	: SEQ_TYPE	:= DIFFEREES;
    X, M	: TREE;
  begin
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      POP (SEQ, M);
      if X = ID then
        return M;
      end if;
    end loop;
    return TREE_VOID;
  end MARQUE_DIFFEREE;

  function A_UN_CORPS (ID : TREE) return BOOLEAN is
    SEQ	: SEQ_TYPE	:= AVEC_CORPS;
    X	: TREE;
  begin
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, X);
      if X = ID then
        return TRUE;
      end if;
    end loop;
    return FALSE;
  end A_UN_CORPS;

  function DECL_EXIGE_CORPS (DECL : TREE) return BOOLEAN is
    ID	: TREE;
  begin
    if DECL.PT /= P then
      return FALSE;
    end if;
    case DECL.TY is
      when DN_SUBPROG_ENTRY_DECL =>
        ID := D (AS_SOURCE_NAME, DECL);
        return ID.PT = P and then ID.TY in CLASS_SUBPROG_NAME
	and then D (AS_UNIT_KIND, DECL).TY not in CLASS_RENAME_INSTANT
	and then not ( A_ATTRIBUT (SM_INTERFACE, ID) and then D (SM_INTERFACE, ID) /= TREE_VOID );
      when DN_TASK_DECL =>
        return TRUE;
      when DN_GENERIC_DECL =>
        return D (AS_HEADER, DECL).TY /= DN_PACKAGE_SPEC or else PAQUETAGE_EXIGE_CORPS (D (AS_HEADER, DECL));
      when DN_PACKAGE_DECL =>
        return D (AS_UNIT_KIND, DECL).TY not in CLASS_RENAME_INSTANT
	and then D (AS_HEADER, DECL).TY = DN_PACKAGE_SPEC
	and then PAQUETAGE_EXIGE_CORPS (D (AS_HEADER, DECL));
      when others =>
        return FALSE;
    end case;
  end DECL_EXIGE_CORPS;

  function PAQUETAGE_EXIGE_CORPS (SPEC : TREE) return BOOLEAN is
    SEQ	: SEQ_TYPE;
    DECL	: TREE;
    SPECI	: TREE;
  begin
    for K in 1 .. 2 loop
      if K = 1 then DECL := D (AS_DECL_S1, SPEC); else DECL := D (AS_DECL_S2, SPEC); end if;
      if DECL.PT = P and then DECL.TY in CLASS_SEQUENCES then
        SEQ := LIST (DECL);
        while not IS_EMPTY (SEQ) loop
	POP (SEQ, DECL);
	if DECL_EXIGE_CORPS (DECL) then
	  return TRUE;
	elsif K = 2 and then DECL.PT = P and then DECL.TY = DN_TYPE_DECL and then D (AS_TYPE_DEF, DECL) = TREE_VOID
	  and then D (AS_SOURCE_NAME, DECL).PT = P and then D (AS_SOURCE_NAME, DECL).TY = DN_TYPE_ID
	then											--| INCOMPLET DE LA PARTIE PRIVEE
	  SPECI := D (SM_TYPE_SPEC, D (AS_SOURCE_NAME, DECL));					--| NON COMPLETE DANS CELLE-CI
	  if SPECI.PT = P and then SPECI.TY = DN_INCOMPLETE and then D (XD_FULL_TYPE_SPEC, SPECI) = TREE_VOID then
	    return TRUE;
	  end if;
	end if;
        end loop;
      end if;
    end loop;
    return FALSE;
  end PAQUETAGE_EXIGE_CORPS;

  function DEF_EN_ERREUR (ID : TREE) return BOOLEAN is
    DEF	: constant TREE	:= GET_DEF_FOR_ID (ID);
  begin
    return DEF.PT = P and then DEF /= TREE_VOID and then A_ATTRIBUT (XD_HEADER, DEF) and then D (XD_HEADER, DEF) = TREE_FALSE;
  end DEF_EN_ERREUR;

  procedure VERIFIER_CORPS (DECL_S, ITEM_S, SITE : TREE) is
    SEQ	: SEQ_TYPE;
    DECL, ID	: TREE;

    function CORPS_PRESENT return BOOLEAN is
      ITEMS	: SEQ_TYPE;
      ITEM, NOM	: TREE;
    begin
      if DECL.TY = DN_SUBPROG_ENTRY_DECL then
        return A_UN_CORPS (ID) or else ( A_ATTRIBUT (XD_BODY, ID) and then D (XD_BODY, ID) /= TREE_VOID );
      end if;
      if ITEM_S.PT /= P or else ITEM_S.TY not in CLASS_SEQUENCES then
        return FALSE;
      end if;
      ITEMS := LIST (ITEM_S);
      while not IS_EMPTY (ITEMS) loop
        POP (ITEMS, ITEM);
        if ITEM.PT = P and then ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY or else ITEM.TY = DN_TASK_BODY ) then
	NOM := D (AS_SOURCE_NAME, ITEM);
	if NOM.PT = P and then PRINT_NAME (D (LX_SYMREP, NOM)) = PRINT_NAME (D (LX_SYMREP, ID))
	  and then ( ( DECL.TY = DN_TASK_DECL ) = ( ITEM.TY = DN_TASK_BODY ) )
	then
	  return TRUE;
	end if;
        end if;
      end loop;
      return FALSE;
    end CORPS_PRESENT;

  begin
    if DECL_S.PT /= P or else DECL_S.TY not in CLASS_SEQUENCES then
      return;
    end if;
    SEQ := LIST (DECL_S);
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, DECL);
      if DECL_EXIGE_CORPS (DECL) then
        ID := D (AS_SOURCE_NAME, DECL);
        if ID.PT = P and then not CORPS_PRESENT
          and then not DEF_EN_ERREUR (ID)							--| DECLARATION DEJA EN ERREUR
        then
	ERROR (SITE, "BODY OF " & PRINT_NAME (D (LX_SYMREP, ID)) & " MISSING");
        end if;
      end if;
    end loop;
  end VERIFIER_CORPS;

      --|	LOT 102 : CHOIX D'UNE INSTRUCTION CASE OU D'UNE PARTIE VARIANTE (LRM 3.7.3, 5.4).  ELEMS : LISTE DES
      --|	ALTERNATIVES OU DES VARIANTES (LES PRAGMAS SONT SAUTES).  OTHERS SEUL ET DERNIER ; AUCUNE VALEUR DONNEE
      --|	DEUX FOIS ; SI LE DOMAINE (SOUS-TYPE SCALAIRE STATIQUE) EST CONNU, AUCUNE VALEUR HORS DE LUI ET, SANS
      --|	OTHERS, TOUTES SES VALEURS.  UN CHOIX NON STATIQUE (DEJA SIGNALE) ARRETE LE CONTROLE.
  procedure BORNES_STATIQUES (R : TREE; BAS, HAUT : out TREE) is
    DEFN	: TREE;
  begin
    BAS := TREE_VOID;
    HAUT := TREE_VOID;
    if R.PT /= P then
      return;
    end if;
    case R.TY is
      when DN_RANGE =>
        BAS := CHK_STAT.VALEUR_STATIQUE (D (AS_EXP1, R));
        HAUT := CHK_STAT.VALEUR_STATIQUE (D (AS_EXP2, R));
      when DN_DISCRETE_SUBTYPE =>
        BORNES_STATIQUES (D (AS_SUBTYPE_INDICATION, R), BAS, HAUT);
      when DN_SUBTYPE_INDICATION =>
        if D (AS_CONSTRAINT, R) /= TREE_VOID then
	BORNES_STATIQUES (D (AS_CONSTRAINT, R), BAS, HAUT);
        else
	BORNES_STATIQUES (D (AS_NAME, R), BAS, HAUT);
        end if;
      when DN_SELECTED =>
        BORNES_STATIQUES (D (AS_DESIGNATOR, R), BAS, HAUT);
      when DN_USED_NAME_ID | DN_USED_OBJECT_ID =>
        DEFN := D (SM_DEFN, R);
        if DEFN.PT = P and then DEFN.TY in CLASS_TYPE_NAME then
	BORNES_STATIQUES (D (SM_TYPE_SPEC, DEFN), BAS, HAUT);
        end if;
      when CLASS_SCALAR =>
        if CHK_STAT.IS_STATIC_SUBTYPE (R) and then A_ATTRIBUT (SM_RANGE, R) then
	BORNES_STATIQUES (D (SM_RANGE, R), BAS, HAUT);
        end if;
      when others =>
        null;
    end case;
  end BORNES_STATIQUES;

  function DOMAINE_DU_CASE (EXP : TREE) return TREE is
    DEFN, ST	: TREE	:= TREE_VOID;
  begin
    if EXP.PT /= P then
      return TREE_VOID;
    end if;
    if EXP.TY = DN_USED_OBJECT_ID or else EXP.TY = DN_SELECTED then
      if EXP.TY = DN_SELECTED then
        DEFN := D (SM_DEFN, D (AS_DESIGNATOR, EXP));
      else
        DEFN := D (SM_DEFN, EXP);
      end if;
      if DEFN.PT = P and then DEFN.TY in CLASS_OBJECT_NAME and then A_ATTRIBUT (SM_OBJ_TYPE, DEFN) then
        ST := D (SM_OBJ_TYPE, DEFN);
      end if;
    elsif EXP.TY = DN_QUALIFIED or else EXP.TY = DN_CONVERSION then
      ST := D (SM_EXP_TYPE, EXP);
    end if;
    if ST.PT = P and then ST.TY in CLASS_SCALAR and then CHK_STAT.IS_STATIC_SUBTYPE (ST) then
      return ST;
    end if;
    if A_ATTRIBUT (SM_EXP_TYPE, EXP) then
      ST := GET_BASE_TYPE (D (SM_EXP_TYPE, EXP));
      if ST.PT = P and then ST.TY in CLASS_SCALAR and then CHK_STAT.IS_STATIC_SUBTYPE (ST) then
        return ST;
      end if;
    end if;
    return TREE_VOID;
  end DOMAINE_DU_CASE;

  procedure CONTROLER_CHOIX_DISCRETS (ELEMS, DOMAINE : TREE) is
    use UARITH;
    MAX	: constant := 2000;
    type INTERVALLE is record
      BAS, HAUT	: TREE;
    end record;
    VUS	: array (1 .. MAX) of INTERVALLE;
    NB	: NATURAL	:= 0;
    SEQ, CHOIX_S	: SEQ_TYPE;
    ELEM, CHOIX	: TREE;
    DERNIER	: TREE	:= TREE_VOID;
    BAS, HAUT	: TREE;
    DBAS, DHAUT	: TREE	:= TREE_VOID;
    AUTRES	: BOOLEAN	:= FALSE;
    ECHANGE	: INTERVALLE;
    COURANT	: TREE;
    FAUTE	: BOOLEAN	:= FALSE;							--| CHEVAUCHEMENT OU HORS DOMAINE SIGNALE
  begin
    if ELEMS.PT /= P or else ELEMS.TY not in CLASS_SEQUENCES then
      return;
    end if;
    if DOMAINE /= TREE_VOID then
      BORNES_STATIQUES (DOMAINE, DBAS, DHAUT);
      if DBAS = TREE_VOID or else DHAUT = TREE_VOID then
        DBAS := TREE_VOID;
        DHAUT := TREE_VOID;
      end if;
    end if;
    SEQ := LIST (ELEMS);
    while not IS_EMPTY (SEQ) loop
      POP (SEQ, ELEM);
      if ELEM.PT = P and then ( ELEM.TY = DN_ALTERNATIVE or else ELEM.TY = DN_VARIANT ) then
        DERNIER := ELEM;
        if AUTRES then
	ERROR (D (LX_SRCPOS, ELEM), "OTHERS CHOICE MUST BE THE LAST ONE");
	return;
        end if;
        CHOIX_S := LIST (D (AS_CHOICE_S, ELEM));
        while not IS_EMPTY (CHOIX_S) loop
	POP (CHOIX_S, CHOIX);
	if CHOIX.PT /= P then
	  return;
	end if;
	case CHOIX.TY is
	  when DN_CHOICE_OTHERS =>
	    if not IS_EMPTY (CHOIX_S) or else HEAD (LIST (D (AS_CHOICE_S, ELEM))) /= CHOIX then
	      ERROR (D (LX_SRCPOS, CHOIX), "OTHERS CHOICE MUST BE ALONE");
	      return;
	    end if;
	    AUTRES := TRUE;
	    BAS := TREE_VOID;
	  when DN_CHOICE_EXP =>
	    BAS := CHK_STAT.VALEUR_STATIQUE (D (AS_EXP, CHOIX));
	    HAUT := BAS;
	    if BAS = TREE_VOID then
	      return;
	    end if;
	    if DOMAINE /= TREE_VOID and then A_ATTRIBUT (SM_EXP_TYPE, D (AS_EXP, CHOIX))		--| CHOIX D'UN AUTRE TYPE (DEJA
	      and then D (SM_EXP_TYPE, D (AS_EXP, CHOIX)).PT = P						--| SIGNALE) : IGNORE
	      and then GET_BASE_TYPE (D (SM_EXP_TYPE, D (AS_EXP, CHOIX))) /= GET_BASE_TYPE (DOMAINE)
	    then
	      BAS := TREE_VOID;
	    end if;
	  when DN_CHOICE_RANGE =>
	    BORNES_STATIQUES (D (AS_DISCRETE_RANGE, CHOIX), BAS, HAUT);
	    if BAS = TREE_VOID or else HAUT = TREE_VOID then
	      return;
	    end if;
	    if not ( BAS <= HAUT ) then
	      BAS := TREE_VOID;								--| INTERVALLE NUL
	    end if;
	  when others =>
	    return;
	end case;
	if BAS /= TREE_VOID then
	  if DBAS /= TREE_VOID and then not ( DBAS <= BAS and then HAUT <= DHAUT ) then
	    ERROR (D (LX_SRCPOS, CHOIX), "CHOICE VALUE OUTSIDE THE SUBTYPE OF THE EXPRESSION");
	    FAUTE := TRUE;
	  end if;
	  for I in 1 .. NB loop
	    if BAS <= VUS (I).HAUT and then VUS (I).BAS <= HAUT then
	      ERROR (D (LX_SRCPOS, CHOIX), "CHOICE VALUE GIVEN MORE THAN ONCE");
	      FAUTE := TRUE;
	      exit;
	    end if;
	  end loop;
	  if NB = MAX then
	    return;
	  end if;
	  NB := NB + 1;
	  VUS (NB) := ( BAS, HAUT );
	end if;
        end loop;
      end if;
    end loop;
    if AUTRES or else FAUTE or else DBAS = TREE_VOID or else DERNIER = TREE_VOID then
      return;
    end if;
    for I in 2 .. NB loop									--| TRI PAR BORNE BASSE
      for J in reverse 2 .. I loop
        exit when VUS (J - 1).BAS <= VUS (J).BAS;
        ECHANGE := VUS (J);
        VUS (J) := VUS (J - 1);
        VUS (J - 1) := ECHANGE;
      end loop;
    end loop;
    COURANT := DBAS;										--| PREMIERE VALEUR NON COUVERTE
    for I in 1 .. NB loop
      if not U_EQUAL (VUS (I).BAS, COURANT) then
        exit;
      end if;
      COURANT := VUS (I).HAUT + U_VAL (1);
    end loop;
    if COURANT <= DHAUT and then DBAS <= DHAUT then
      ERROR (D (LX_SRCPOS, DERNIER), "MISSING CHOICES (NO OTHERS)");
    end if;
  end CONTROLER_CHOIX_DISCRETS;

```


## `idl-sem_phase-stm_walk.adb`

### WALK_STM, DN_CASE (CONTROLER_CHOIX_DISCRETS)

**Ancre**

```ada

					      -- WALK THE SEQUENCE OF STATEMENTS FOR THIS CHOICE
	    WALK_STM_S (D (AS_STM_S, ALTERNATIVE), H);
	  end if;
	end loop;

```

**Bloc à remplacer**

```ada
				-- $$$$ CHECK THAT CHOICES ARE COMPLETE AND NOT OVERLAPPING
```

**Bloc à insérer à la place**

```ada
				-- LOT 102 : CHOIX COMPLETS ET DISJOINTS (LRM 5.4)
	REQ_UTIL.CONTROLER_CHOIX_DISCRETS (ALTERNATIVE_S, REQ_UTIL.DOMAINE_DU_CASE (EXP));
```

### WALK_STM, DN_BLOCK (VERIFIER_CORPS)

**Ancre**

```ada

	ENTER_BODY (SOURCE_DEF, H, S);
	H.RETURN_TYPE := WALK_STM.H.RETURN_TYPE;
	H.RETURN_SUBTYPE := WALK_STM.H.RETURN_SUBTYPE;						--| LOT 99
	WALK_ITEM_S (ITEM_S, H);
	REQ_UTIL.VERIFIER_INCOMPLETS (ITEM_S);							--| LOT 100 (LRM 3.8.1)
```

**Bloc à insérer après l'ancre**

```ada
	if STM_S.PT = P and then STM_S.TY in CLASS_SEQUENCES and then not IS_EMPTY (LIST (STM_S)) then	--| LOT 102 (LRM 3.9) :
	  REQ_UTIL.VERIFIER_CORPS (ITEM_S, ITEM_S, D (LX_SRCPOS, STM_S));				--| ERREUR SUR LA LIGNE
	else											--| QUI SUIT LE BEGIN
	  REQ_UTIL.VERIFIER_CORPS (ITEM_S, ITEM_S, D (LX_SRCPOS, BLOCK_BODY));
	end if;
```


## `idl-sem_phase-vis_util.adb`

### CONTROLER_DIFFEREE

**Ancre**

```ada
	end if;
        end loop;
      end if;
    end loop;
  end CONTROLER_FORMEL;

```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 102 : UNE CONSTANTE DIFFEREE N'EST EMPLOYEE AVANT LA FIN DE SA DECLARATION COMPLETE QUE DANS LA
      --|	VALEUR PAR DEFAUT D'UN COMPOSANT D'ARTICLE OU D'UN PARAMETRE DE SOUS-PROGRAMME (LRM 7.4.3 ; b74304b/c)
  procedure CONTROLER_DIFFEREE (ID, DEF : TREE) is
    CIBLE	: TREE;
  begin
    if DEFAUT_PERMIS or else DEF.PT /= P then
      return;
    end if;
    CIBLE := D (XD_SOURCE_NAME, DEF);
    if CIBLE.PT = P and then CIBLE.TY = DN_CONSTANT_ID and then D (SM_INIT_EXP, CIBLE) = TREE_VOID
      and then REQ_UTIL.MARQUE_DIFFEREE (CIBLE) /= TREE_VOID
    then
      ERROR (D (LX_SRCPOS, ID), "DEFERRED CONSTANT USED BEFORE ITS FULL DECLARATION - " & PRINT_NAME (D (LX_SYMREP, ID)));
    end if;
  end CONTROLER_DIFFEREE;

```

### FIND_DIRECT_VISIBILITY (CONTROLER_DIFFEREE)

**Ancre**

```ada
				-- ELSE -- SINCE IT IS FULLY DECLARED AND NOT IN ERROR
        else

				-- THIS IS THE CORRECT DEF
	ADD_TO_DEFSET( NEW_DEFSET, NEST_UNIQUE );
	CONTROLER_FORMEL( ID, NEST_UNIQUE );							--| LOT 101 (LRM 6.1(5))
```

**Bloc à insérer après l'ancre**

```ada
	CONTROLER_DIFFEREE( ID, NEST_UNIQUE );							--| LOT 102 (LRM 7.4.3)
```


## `idl-sem_phase.adb`

### REQ_UTIL : VERIFIER_CORPS, NOTER_CORPS, CONTROLER_CHOIX_DISCRETS, DOMAINE_DU_CASE, NOTER_DIFFEREE, MARQUE_DIFFEREE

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
    procedure VERIFIER_CORPS			( DECL_S, ITEM_S, SITE :TREE );			--| LOT 102 (LRM 3.9, 7.3, 9.1)
    procedure NOTER_CORPS			( ID :TREE );					--| LOT 102 : SOUS-PROGRAMME A CORPS
    procedure CONTROLER_CHOIX_DISCRETS	( ELEMS, DOMAINE :TREE );			--| LOT 102 (LRM 3.7.3, 5.4)
    function  DOMAINE_DU_CASE			( EXP :TREE )		return TREE;		--| LOT 102 (LRM 5.4)
    procedure NOTER_DIFFEREE			( ID, MARQUE :TREE );				--| LOT 102 : CONSTANTE DIFFEREE ET LA
    function  MARQUE_DIFFEREE			( ID :TREE )		return TREE;		--| DEFINITION DE SA MARQUE (LRM 7.4.3)
```

### VIS_UTIL : DEFAUT_PERMIS

**Ancre**

```ada

        --- $$$$ TEMPORARY $$$$$$$$$$$$$$
    function IS_OVERLOADABLE_HEADER		( HEADER :TREE )			return BOOLEAN;
        -- $$$$$

    function  EST_MASQUE			( ID :TREE )		return BOOLEAN;	--| LOT 101 (LRM 8.3(16))
```

**Bloc à insérer après l'ancre**

```ada
    DEFAUT_PERMIS	: BOOLEAN	:= FALSE;		--| LOT 102 : VALEUR PAR DEFAUT D'UN COMPOSANT OU D'UN
						--| PARAMETRE DE SOUS-PROGRAMME : UNE CONSTANTE DIFFEREE
						--| Y EST PERMISE AVANT SA DECLARATION COMPLETE (7.4.3)
```


## `legal102.ada`

### LEGAL102 (nouveau)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
-- LEGAL102 : lot 102.
--   Programme legal que les controles ajoutes au lot 102 doivent accepter,
--   et qui exerce la correction de l'expanseur du lot :
--   corps exiges (LRM 3.9, 7.3, 9.1) : sous-programme declare puis defini
--   plus loin, paquetage dont la specification exige un corps, paquetage
--   generique sans corps exige, sous-programmes surcharges ;
--   constantes differees (7.4.3) : nommees dans une valeur par defaut de
--   composant et de parametre avant leur declaration complete, sous-type
--   nomme repete dans la declaration complete ;
--   choix d'un case et d'une partie variante (3.7.3, 5.4) : couverture
--   exacte d'un sous-type statique sans OTHERS, intervalles et sous-types
--   en choix, expression qualifiee, OTHERS seul et dernier ;
--   expanseur : type prive complete par un derive d'un sous-type article
--   contraint (objet, resultat de fonction).
WITH REPORT; USE REPORT;
PROCEDURE LEGAL102 IS

     TYPE JOUR IS (LUN, MAR, MER, JEU, VEN, SAM, DIM);
     SUBTYPE OUVRE IS JOUR RANGE LUN .. VEN;
     SUBTYPE FIN IS JOUR RANGE SAM .. DIM;
     SUBTYPE PETIT IS INTEGER RANGE 1 .. 10;

     TYPE DREC (D : INTEGER := 1) IS
          RECORD
               C : INTEGER := 0;
          END RECORD;
     SUBTYPE CREC IS DREC (2);

     TYPE VAR (J : OUVRE := LUN) IS
          RECORD
               CASE J IS
                    WHEN LUN | MAR =>
                         A : INTEGER := 1;
                    WHEN MER .. JEU =>
                         B : INTEGER := 2;
                    WHEN VEN =>
                         NULL;
               END CASE;
          END RECORD;

     PACKAGE DIFF IS
          TYPE T IS PRIVATE;
          SUBTYPE ST IS T;
          C0 : CONSTANT T;
          C1 : CONSTANT ST;
          TYPE R IS
               RECORD
                    X : T := C0;                  -- AVANT LA COMPLETE
               END RECORD;
          FUNCTION VAL (X : T := C1) RETURN INTEGER;
          FUNCTION VAL (X : R) RETURN INTEGER;    -- SURCHARGE
     PRIVATE
          TYPE T IS RANGE 0 .. 100;
          C0 : CONSTANT T := 7;
          C1 : CONSTANT ST := 9;
     END DIFF;

     GENERIC
          TYPE E IS PRIVATE;
     PACKAGE SANS_CORPS IS                        -- AUCUN CORPS EXIGE
          V : E;
     END SANS_CORPS;

     PACKAGE PRIV IS
          TYPE P1 IS PRIVATE;
          FUNCTION VAL (X : P1) RETURN INTEGER;
          FUNCTION MK RETURN P1;
     PRIVATE
          TYPE P1 IS NEW CREC;                    -- DERIVE CONTRAINT
     END PRIV;

     FUNCTION GENRE (J : JOUR) RETURN INTEGER;    -- CORPS PLUS LOIN

     PACKAGE I IS NEW SANS_CORPS (INTEGER);

     V1 : VAR;
     V2 : VAR (MER);
     RD : DIFF.R;

     PACKAGE BODY DIFF IS
          FUNCTION VAL (X : T := C1) RETURN INTEGER IS
          BEGIN
               RETURN INTEGER (X);
          END VAL;
          FUNCTION VAL (X : R) RETURN INTEGER IS
          BEGIN
               RETURN INTEGER (X.X);
          END VAL;
     END DIFF;

     PACKAGE BODY PRIV IS
          FUNCTION VAL (X : P1) RETURN INTEGER IS
          BEGIN
               RETURN X.D;
          END VAL;
          FUNCTION MK RETURN P1 IS
               R : P1;
          BEGIN
               R.C := 5;
               RETURN R;
          END MK;
     END PRIV;

     FUNCTION GENRE (J : JOUR) RETURN INTEGER IS
          K : FIN;
     BEGIN
          CASE J IS
               WHEN OUVRE =>
                    RETURN 1;
               WHEN SAM | DIM =>
                    K := J;
                    CASE K IS                     -- SOUS-TYPE STATIQUE
                         WHEN SAM => RETURN 2;
                         WHEN DIM => RETURN 3;
                    END CASE;
          END CASE;
     END GENRE;

     FUNCTION CLASSE (N : PETIT) RETURN INTEGER IS
     BEGIN
          CASE N IS
               WHEN 1 .. 3 | 5 => RETURN 1;
               WHEN 4 | 6 .. 9 => RETURN 2;
               WHEN 10 => RETURN 3;
          END CASE;
     END CLASSE;

     FUNCTION SIGNE (N : INTEGER) RETURN INTEGER IS
     BEGIN
          CASE PETIT'(N) IS                       -- QUALIFIEE
               WHEN PETIT'FIRST .. 5 => RETURN -1;
               WHEN 6 .. PETIT'LAST => RETURN 1;
          END CASE;
     END SIGNE;

     FUNCTION AUTRE (N : INTEGER) RETURN INTEGER IS
     BEGIN
          CASE N IS
               WHEN 0 => RETURN 0;
               WHEN OTHERS => RETURN 1;
          END CASE;
     END AUTRE;

BEGIN
     TEST ("LEGAL102", "CORPS EXIGES, CONSTANTES DIFFEREES, CHOIX D'UN CASE " &
                       "ET D'UNE VARIANTE (LOT 102)");

     IF GENRE (MAR) /= 1 OR GENRE (SAM) /= 2 OR GENRE (DIM) /= 3 THEN
          FAILED ("GENRE");
     END IF;
     IF CLASSE (5) /= 1 OR CLASSE (6) /= 2 OR CLASSE (10) /= 3 OR
        SIGNE (5) /= -1 OR SIGNE (6) /= 1 OR AUTRE (0) /= 0 OR AUTRE (9) /= 1
     THEN
          FAILED ("CASE");
     END IF;
     IF V1.A /= 1 OR V2.B /= 2 THEN
          FAILED ("VARIANTES");
     END IF;
     IF DIFF.VAL /= 9 OR DIFF.VAL (RD) /= 7 OR DIFF.VAL (DIFF.C0) /= 7 THEN
          FAILED ("CONSTANTES DIFFEREES");
     END IF;
     IF PRIV.VAL (PRIV.MK) /= 2 THEN
          FAILED ("PRIVE COMPLETE PAR UN DERIVE CONTRAINT");
     END IF;
     I.V := 3;
     IF I.V /= 3 THEN
          FAILED ("PAQUETAGE SANS CORPS");
     END IF;

     RESULT;
END LEGAL102;
```

