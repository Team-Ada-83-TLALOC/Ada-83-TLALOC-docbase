# Lot 84 : contrôles absents, premières grappes

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### CODE_ACCESS_DECL (élaboration du désigné porté)

**Ancre**

```ada
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );

  begin
    DI( CD_LEVEL,	   TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED,   TYPE_SPEC, TRUE );

```

**Bloc à insérer après l'ancre**

```ada
    if  SUFFIXE_PORTEUR( RAW_DESIG_TYPE ) = "__desig"  then						--| lot 84 : ACCESS INTEGER RANGE L .. R :
      DECLARATIONS.ELABORER_PATRON( TYPE_INFO_STR( RAW_DESIG_TYPE ), RAW_DESIG_TYPE );		--| designe scalaire porte (_A__desig),
    end if;												--| elabore avant l'espace du type

```

### CODE_ACCESS_DECL (DESIG__u)

**Ancre**

```ada
	else
	  PUT( tab & "LVA" & tab & IMAGE( DESIG_LVL ) & ", " );
	  REGIONS_PATH( DESIG_NAME );
	  PUT_LINE( DESIG_STR & ".SIZ__" );								-- SIZ__ en patron
	end if;

```

**Bloc à insérer après l'ancre**

```ada
        elsif  SUFFIXE_PORTEUR( DESIG_TYPE )'LENGTH > 0  then						--| lot 84
	PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
	REGIONS_PATH( DESIG_NAME );
	PUT_LINE( TYPE_INFO_STR( DESIG_TYPE ) & ".use__info" );
```


## `expander-expressions-agregats-code_array_aggregate.adb`

### CODE_ARRAY_AGGREGATE -> EMIT_AGG_AT_DEPTH

**Ancre**

```ada
	end if;
	EMIT_ONE_COMP( ASSOC, DEPTH );
	PREMIER := FALSE;
        end if;
      end loop;

```

**Bloc à remplacer**

```ada
      if  DEPTH > 1  and then  CODI.CHECKS_ENABLED  and then  LONGUEURS_SURES  then		--| lot 36 (LRM 4.3.2, 5.2.1) :
```

**Bloc à insérer à la place**

```ada
      if  CODI.CHECKS_ENABLED  and then  LONGUEURS_SURES  then					--| lot 36 (LRM 4.3.2, 5.2.1) :
												--| lot 84 : premier niveau aussi
```


## `expander-expressions-allocateurs.adb`

### CONTROLE_DESIGNE (nouvelle procédure, en tête du paquetage ALLOCATEURS)

**Ancre**

```ada

  package CODI	renames EXPANDER.UTILS;
  use CODI;



```

**Bloc à insérer après l'ancre**

```ada
			----------------
  procedure		CONTROLE_DESIGNE	( ALLOUE :TREE; NOM_LOCAL :STRING; ACCES :TREE )
  is			----------------
	--| Lot 84 (LRM 4.8) : l'objet alloue doit satisfaire le sous-type designe du type d'acces.
	--| Tableau contraint : memes bornes, dimension par dimension (LRM 3.6.1), lues dans les deux
	--| patrons.  ALLOUE : sous-type de l'objet ; NOM_LOCAL : son patron local (NEW T (c), lot 82),
	--| sinon "".  Sans patron d'un cote ou de l'autre : rien (comme avant).
    CIBLE		: TREE		:= FULL_TYPE_VIEW( D( SM_DESIG_TYPE, FULL_TYPE_VIEW( ACCES ) ) );
    K		: NATURAL		:= 0;
    IDX_S		: SEQ_TYPE;
    IDX		: TREE;

    function	A_PATRON	( S :TREE )	return BOOLEAN
    is
    begin
      if  S.TY /= DN_CONSTRAINED_ARRAY
        or else  ( D( CD_LEVEL, S ).PT = P  and then  D( CD_LEVEL, S ).TY = DN_VIRGIN )
      then
        return  FALSE;
      end if;
      return  SUFFIXE_PORTEUR( S )'LENGTH > 0
	or else  ( D( XD_SOURCE_NAME, S ).TY in CLASS_TYPE_NAME
		 and then  FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, S ) ) ) = S );
    end	A_PATRON;

    procedure	BORNE	( S :TREE; NOM :STRING; IS_LAST :BOOLEAN )
    is
    begin
      if  NOM'LENGTH > 0  then
        PUT( tab & "LD" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & NOM );
      else
        PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, S ) ) & ", " );
        REGIONS_PATH( D( XD_SOURCE_NAME, S ) );
        PUT( TYPE_INFO_STR( S ) );
      end if;
      if  IS_LAST  then  PUT( "._LST_" );  else  PUT( "._FST_" );  end if;
      PUT_LINE( IMAGE( K ) );
    end	BORNE;

  begin
    if  not CODI.CHECKS_ENABLED  or else  CIBLE = ALLOUE  or else  not A_PATRON( CIBLE )
      or else  ALLOUE.TY /= DN_CONSTRAINED_ARRAY
      or else  ( NOM_LOCAL'LENGTH = 0  and then  not A_PATRON( ALLOUE ) )
    then
      return;
    end if;
    IDX_S := LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, CIBLE ) ) ) );
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      K := K + 1;
      BORNE( ALLOUE, NOM_LOCAL, IS_LAST => FALSE );
      BORNE( CIBLE, "", IS_LAST => FALSE );
      PUT_LINE( tab & "CNE" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      BORNE( ALLOUE, NOM_LOCAL, IS_LAST => TRUE );
      BORNE( CIBLE, "", IS_LAST => TRUE );
      PUT_LINE( tab & "CNE" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
    end loop;
  end	CONTROLE_DESIGNE;
	----------------



```

### CODE_QUALIFIED_ALLOCATOR

**Ancre**

```ada
      and then  DESIG_TYPE.TY = DN_ARRAY
    then												--| acces a tableau contraint, T'( X ) non
      ALLOUER_CONTRAINT_COPIE( QUALIFIED, TABLEAU_DESIGNE( D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) ) );	--| contraint : bornes de X controlees (4.8)
      return;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    CONTROLE_DESIGNE( DESIG_TYPE, "", D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) );				--| lot 84 : NEW T'(X), T contraint

```

### CODE_SUBTYPE_ALLOCATOR (NEW T)

**Ancre**

```ada
  begin
    if  EST_ACCES_TABLEAU_NC( D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR ) )  then				--| Q1b : en-tete de bornes
      ALLOUER_EN_TETE_CONTRAINT( DESIG_TYPE, TABLEAU_DESIGNE( D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR ) ) );
      return;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    CONTROLE_DESIGNE( DESIG_TYPE, "", D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR ) );				--| lot 84 : NEW T, T contraint nomme

```

### CODE_SUBTYPE_ALLOCATOR (NEW T (c), patron local)

**Ancre**

```ada
		--| patron : elabore ici, a l'evaluation de l'allocateur (LRM 4.8), dans un patron local ;
		--| la taille de l'objet est la sienne (c38201a, c48009h).
      declare
        NOM	:constant STRING	:= "__ALC" & NEW_LABEL;
      begin
        DECLARATIONS.ELABORER_PATRON( NOM, DESIG_TYPE );
```

**Bloc à insérer après l'ancre**

```ada
        CONTROLE_DESIGNE( DESIG_TYPE, NOM, D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR ) );			--| lot 84 : NEW T (c)
```


## `expander-structures.adb`

### CODE_BLOCK_BODY (CORPS_EN_CODE_MACHINE, LEVER_PROGRAM_ERROR : nouveaux sous-programmes locaux)

**Ancre**

```ada

    end loop;

  end	CODE_ITEM_S;
	-----------

```

**Bloc à insérer après l'ancre**

```ada
		---------------------
    function	CORPS_EN_CODE_MACHINE	return BOOLEAN					--| lot 84 : instructions-code (LRM 13.8),
    is		---------------------							--| ASM_OP_n'( ... ) : le corps ne contient
      STM_S	: SEQ_TYPE	:= LIST( D( AS_STM_S, BLOCK_BODY ) );				--| que cela
      STM	: TREE;
    begin
      if  IS_EMPTY( STM_S )  then
        return  FALSE;
      end if;
      POP( STM_S, STM );
      return  STM.TY = DN_CODE;
    end	CORPS_EN_CODE_MACHINE;
	---------------------

		-------------------
    procedure	LEVER_PROGRAM_ERROR
    is		-------------------
    begin
      PUT_LINE( tab & "LCA" & tab & "STANDARD.PROGRAM_ERROR__exc.data_ptr" );
      PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_CURRENT_disp" );
      PUT_LINE( tab & "BRA" & tab & "STANDARD.exc_raise_" );
    end	LEVER_PROGRAM_ERROR;
	-------------------

```

### CODE_BLOCK_BODY (EST_CORPS_DE_FONCTION)

**Ancre**

```ada
      elsif  ENCLOSING_BODY.TY = DN_PACKAGE_BODY  then PUT( "package BDY INSTRUCTIONS" );
      end if;
    end if;
    NEW_LINE;

    declare
```

**Bloc à insérer après l'ancre**

```ada
      EST_CORPS_DE_FONCTION	:constant BOOLEAN	:= ENCLOSING_BODY.TY = DN_SUBPROGRAM_BODY		--| lot 84 : le corps propre d'une fonction
				  and then  D( AS_BODY, ENCLOSING_BODY ) = BLOCK_BODY
				  and then  ( D( AS_SOURCE_NAME, ENCLOSING_BODY ).TY = DN_FUNCTION_ID
					    or else  D( AS_SOURCE_NAME, ENCLOSING_BODY ).TY = DN_OPERATOR_ID )
				  and then  not CORPS_EN_CODE_MACHINE;						--| LRM 13.8 : le resultat est pose par le code

```

### CODE_BLOCK_BODY (après les instructions)

**Ancre**

```ada
	PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_TOP_CTX_disp" );
	CODI.HANDLER_CTX_AT( CODI.CUR_LEVEL ) := TRUE;							-- pour les pops de CODE_RETURN / CODE_EXIT
        end;
      end if;

      INSTRUCTIONS.CODE_STM_S( D( AS_STM_S, BLOCK_BODY ) );
```

**Bloc à insérer après l'ancre**

```ada
      if  EST_CORPS_DE_FONCTION  then								--| lot 84 (LRM 6.5) : fin du corps d'une
        LEVER_PROGRAM_ERROR;									--| fonction atteinte sans RETURN
      end if;
```

### CODE_BLOCK_BODY (après les handlers)

**Ancre**

```ada
	CODE_EXCEPTIONS_ALTERNATIVE_S( D( AS_ALTERNATIVE_S, BLOCK_BODY ) );
	CODI.HANDLER_LVL := OLD_LVL;
	CODI.HANDLER_CTX_SUF := OLD_SUF;
        end;
        PUT_LINE( POST_LBL & ':' );									-- chute des handlers et du flux normal :
												-- epilogue de l'appelant (ret_lbl / UNLINK)
```

**Bloc à insérer après l'ancre**

```ada
        if  EST_CORPS_DE_FONCTION  then								--| lot 84 : fonction, seuls les handlers
	LEVER_PROGRAM_ERROR;									--| chutent ici (le flux normal leve
        end if;											--| ci-dessus) : propagee a l'appelant
```


## `expander-utils.adb`

### SUFFIXE_PORTEUR

**Ancre**

```ada
	--| autre noeud : "" (nom ordinaire).
    SRC		: TREE;
    S		: TREE;
  begin
    if  T.TY /= DN_CONSTRAINED_ARRAY								--| lot 83 : aussi le composant scalaire
      and then  T.TY /= DN_INTEGER  and then  T.TY /= DN_FLOAT  and then  T.TY /= DN_FIXED		--| a intervalle ecrit (frontal, GET_SUBSTRUCT)
```

**Bloc à insérer après l'ancre**

```ada
      and then  T.TY /= DN_ENUMERATION									--| lot 84 : enumerations, designes scalaires
```


## `idl-sem_phase-def_walk.adb`

### GET_SUBSTRUCT (when DN_CONSTRAINED_ARRAY_DEF)

**Ancre**

```ada
	if  COMP_TYPE /= TREE_VOID
	  and then  ID.TY = DN_TYPE_ID
	  and then  SUBTYPE_INDICATION.TY = DN_SUBTYPE_INDICATION
	  and then  D( AS_CONSTRAINT, SUBTYPE_INDICATION ) /= TREE_VOID
	  and then  ( COMP_TYPE.TY = DN_CONSTRAINED_ARRAY
		      or else  ( ( COMP_TYPE.TY = DN_INTEGER  or else  COMP_TYPE.TY = DN_FLOAT		--| LOT 83 : SCALAIRE A INTERVALLE
```

**Bloc à remplacer**

```ada
				 or else  COMP_TYPE.TY = DN_FIXED )					--| ECRIT (_ID__comp.FST / .LST)
```

**Bloc à insérer à la place**

```ada
				 or else  COMP_TYPE.TY = DN_FIXED					--| ECRIT (_ID__comp.FST / .LST)
				 or else  COMP_TYPE.TY = DN_ENUMERATION )				--| LOT 84 : ENUMERATIONS AUSSI
```

### GET_SUBSTRUCT (when DN_UNCONSTRAINED_ARRAY_DEF)

**Ancre**

```ada
	if  COMP_TYPE /= TREE_VOID
	  and then  ID.TY = DN_TYPE_ID
	  and then  SUBTYPE_INDICATION.TY = DN_SUBTYPE_INDICATION
	  and then  D( AS_CONSTRAINT, SUBTYPE_INDICATION ) /= TREE_VOID
	  and then  ( COMP_TYPE.TY = DN_CONSTRAINED_ARRAY
		      or else  ( ( COMP_TYPE.TY = DN_INTEGER  or else  COMP_TYPE.TY = DN_FLOAT		--| LOT 83 : SCALAIRE A INTERVALLE
```

**Bloc à remplacer**

```ada
				 or else  COMP_TYPE.TY = DN_FIXED )					--| ECRIT (_ID__comp.FST / .LST)
```

**Bloc à insérer à la place**

```ada
				 or else  COMP_TYPE.TY = DN_FIXED					--| ECRIT (_ID__comp.FST / .LST)
				 or else  COMP_TYPE.TY = DN_ENUMERATION )				--| LOT 84 : ENUMERATIONS AUSSI
```

### GET_SUBSTRUCT (when DN_ACCESS_DEF)

**Ancre**

```ada
				-- EVALUATE THE DESIGNATED TYPE
	DESIG_TYPE := EVAL_SUBTYPE_INDICATION (SUBTYPE_INDICATION);
	RESOLVE_SUBTYPE_INDICATION (SUBTYPE_INDICATION, DESIG_TYPE);
				-- LOT 82 : SOUS-TYPE ANONYME CONTRAINT (TABLEAU), NOEUD NEUF DE LA CONTRAINTE :
				-- NOMME D'APRES SON PORTEUR, LE TYPE ID (PATRON _ID__comp / _ID__desig DE
				-- L'EXPANSEUR, COMME _X__type POUR UN OBJET) -- JAMAIS UN NOEUD PARTAGE (LOT 70)
```

**Bloc à remplacer**

```ada
	if  DESIG_TYPE /= TREE_VOID  and then  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY
	  and then  ID.TY = DN_TYPE_ID
	  and then  SUBTYPE_INDICATION.TY = DN_SUBTYPE_INDICATION
	  and then  D( AS_CONSTRAINT, SUBTYPE_INDICATION ) /= TREE_VOID
```

**Bloc à insérer à la place**

```ada
	if  DESIG_TYPE /= TREE_VOID
	  and then  ID.TY = DN_TYPE_ID
	  and then  SUBTYPE_INDICATION.TY = DN_SUBTYPE_INDICATION
	  and then  D( AS_CONSTRAINT, SUBTYPE_INDICATION ) /= TREE_VOID
	  and then  ( DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY
		      or else  ( ( DESIG_TYPE.TY = DN_INTEGER  or else  DESIG_TYPE.TY = DN_FLOAT		--| LOT 84 : DESIGNE SCALAIRE A
				 or else  DESIG_TYPE.TY = DN_FIXED  or else  DESIG_TYPE.TY = DN_ENUMERATION )	--| INTERVALLE ECRIT (_ID__desig)
			     and then  D( AS_CONSTRAINT, SUBTYPE_INDICATION ).TY = DN_RANGE ) )
```


## `idl-sem_phase-instant.adb`

### CONSTRUCT_INSTANCE_DECL (when DN_IN_ID)

**Ancre**

```ada
      D (LX_SYMREP, FORMAL_ID, SYMREP);
    end if;

    case FORMAL_ID.TY is
      when DN_IN_ID =>
        SUBTYPE_NODE := D (SM_OBJ_TYPE, FORMAL_ID);
```

**Bloc à remplacer**

```ada
        SUBSTITUTE (SUBTYPE_NODE, NODE_HASH, H);
```

**Bloc à insérer à la place**

```ada
        declare
          MARQUE : TREE := D (XD_SOURCE_NAME, SUBTYPE_NODE);						--| LOT 84 : C : T, T PRIVE OU ACCES FORMEL : LE
        begin											--| SOUS-TYPE DE C EST LE SOUS-TYPE ACTUEL
          if (SUBTYPE_NODE.TY = DN_PRIVATE or else SUBTYPE_NODE.TY = DN_L_PRIVATE			--| (LRM 12.3.2), CONTRAINTES COMPRISES, PAS
              or else SUBTYPE_NODE.TY = DN_ACCESS)						--| (ACCES FORMEL AUSSI : cc3128a)
            and then (MARQUE.TY = DN_TYPE_ID or else MARQUE.TY = DN_PRIVATE_TYPE_ID			--| SA BASE (c74409b).  L'ID FORMEL A DEJA
                      or else MARQUE.TY = DN_L_PRIVATE_TYPE_ID)					--| POUR IMAGE "SUBTYPE T IS ACTUEL" (LES
            and then D (SM_TYPE_SPEC, MARQUE) = SUBTYPE_NODE					--| FORMELS SONT TRAITES DANS L'ORDRE)
          then
            SUBSTITUTE (MARQUE, NODE_HASH, H);
          end if;
          if MARQUE.TY = DN_SUBTYPE_ID and then MARQUE /= D (XD_SOURCE_NAME, SUBTYPE_NODE)
            and then D (SM_TYPE_SPEC, MARQUE) /= TREE_VOID
          then
            SUBTYPE_NODE := D (SM_TYPE_SPEC, MARQUE);
          else
            SUBSTITUTE (SUBTYPE_NODE, NODE_HASH, H);
          end if;
        end;
```

