# Lot 53 — dette D6 : sous-agrégats répétés, composants 2-D inline, X (I) (J)

*29 novembre 2026. À appliquer après le lot 52 (et le remaniement `2bc54ea4`). Fichiers : `src/expander/expander-expressions.adb`, `src/expander/expander-expressions-code_indexed.adb` (LF). Patch : `lot53.patch`.*

Trois restes de la dette D6 :

1. **c43207c** (LRM 4.3.2) : les choix d'un agrégat et de ses sous-agrégats sont évalués une fois (première étape), puis les expressions. Un sous-agrégat **répété** par un choix intervalle ou `others` d'une dimension englobante réévaluait ses choix à chaque composant (`H .. I` évalués 8 fois). `PRE_EVALUER` range, avant la boucle, les choix non statiques du sous-agrégat et de ses propres sous-agrégats dans des cellules `__PCH<n>_L` / `_H` ; `EMIT_COUNT_FOR_CHOICE`, `BORNE_CHOIX` et `EVALUER_CHOIX` les relisent. Les choix statiques ne changent pas : le code des agrégats statiques est inchangé.
2. **c64109b** : composant de record de sous-type tableau contraint à **deux dimensions** en opérande (`REC.A /= (…)`). `CODE_ARRAY_OPERAND` levait PROGRAM_ERROR (« composant tableau inline multi-dimensions non géré »). Le doublet temporaire pointe désormais l'info **élaborée** du sous-type, comme `SELARG_` dans `CODE_PROCEDURE_CALL` (patron d'un sous-type nommé, ou bloc `_<comp>__type`). En chemin, `CODE_INDEXED` lisait le pas d'une dimension extérieure sous le nom `.SIZ_k` (déplacement d'un patron non contraint) au lieu de la cellule `._SIZ_k` d'un sous-type contraint : `REC.A (2, J)` lisait un octet avant `REC.A (1, J)`. Quatre sites corrigés, tous à plusieurs dimensions (TLALOC n'en a pas).
3. **`X (I) (J)`** sur un tableau de tableaux dont le sous-type composant est anonyme (`ARRAY (1 .. 2) OF T1 (2 .. 3)`) : l'expanseur plantait (`idl.adb:502`, CD_LEVEL absent, vu au lot 52). `INDEXER_SOUS_TYPE_ANONYME` ré-émet les bornes au site d'emploi (littéral, constante, nombre nommé, littéral d'énumération), comme le fait déjà l'opérande composant inline ; sinon TROU explicite.

Résultats : T1m 974 → 976 et T2 974 → 976 (c43207c, c64109b sur les deux), 0 perdu, TROU 84 → 84 ; cc1304b (génériques, valeur non initialisée) alterne encore entre FAILED et CONSTRAINT_ERROR, comme aux lots 48 à 51. Point fixe 9 619 528 octets (+60 824) ; les mêmes sources compilées par T1m et par T1x donnent le même T2 octet pour octet : le code généré de TLALOC est inchangé, la croissance n'est que du source. Témoins : les 93 précédents et `d6fin1` passent avec T1 et avec T2 (`temoins_lot53.md`).

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-expressions-code_indexed.adb`

### CODE_INDEXED — INDEX de la voie `X.ALL (I, J)` (cellule `_SIZ_k`)

**Ancre**

```ada

	    PUT_LINE( tab & "SUB" );

	    PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
	    REGIONS_PATH( DESIG_NAME );
	    if  INDEX_NUM < NB_DIMS  then
```

**Bloc à remplacer**

```ada
	      PUT_LINE( TYPE_NAME_STR & ".SIZ_" & INDEX_NUM_IMG );
	    else
```

**Bloc à insérer à la place**

```ada
	      PUT_LINE( TYPE_NAME_STR & "._SIZ_" & INDEX_NUM_IMG );					--| lot 53 : cellule _SIZ_k du
	    else													--| bloc (pas le deplacement SIZ_k)
```

### CODE_INDEXED — INDEX de la voie par type de l'expression (cellule `_SIZ_k`)

**Ancre**

```ada

	PUT_LINE( tab & "SUB" );

	PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
	REGIONS_PATH( EXP_TYPE_NAME );
	if  INDEX_NUM < NB_DIMS  then
```

**Bloc à remplacer**

```ada
	  PUT_LINE( TYPE_NAME_STR & ".SIZ_" & INDEX_NUM_IMG );
```

**Bloc à insérer à la place**

```ada
	  PUT_LINE( TYPE_NAME_STR & "._SIZ_" & INDEX_NUM_IMG );						--| lot 53 : idem
```

### CODE_INDEXED — NAME_DN_INDEXED : déclarations `NIVEAU_CONNU`, `INDEXER_SOUS_TYPE_ANONYME`

**Ancre**

```ada
      TYPE_NAME_LEN	   : NATURAL := 0;
      TYPE_LVL	   : INTEGER;
      INDEX_NUM	   : INTEGER := 1;
      NB_DIMS	   : INTEGER := 0;

		---------------
```

**Bloc à insérer après l'ancre**

```ada
      function	NIVEAU_CONNU	( T :TREE )	return BOOLEAN
      is		---------------
      -- Lot 53 : le sous-type a ete compile par l'expanseur (CD_LEVEL entier).
         ATTR	: TREE	:= D( CD_LEVEL, T );
      begin
         return  ( ATTR.PT = HI  and then  ATTR.NOTY = DN_NUM_VAL )
	or else  ( ATTR.PT = P  and then  ATTR.TY = DN_NUM_VAL );
      end NIVEAU_CONNU;
	------------

		------------------------
      procedure	INDEXER_SOUS_TYPE_ANONYME
      is		------------------------
      -- Lot 53 (dette D6) : X (I) (J), ou le prefixe X (I) est un composant d'un tableau
      -- de tableaux dont le sous-type composant ANONYME (ARRAY (1 .. 2) OF T1 (2 .. 3))
      -- n'a pas de bloc info elabore.  Bornes re-emises au site d'emploi, comme pour un
      -- operande composant inline (CODE_ARRAY_OPERAND) : litteral, constante, nombre
      -- nomme, litteral d'enumeration ; sinon TROU explicite.  Pas de la dimension K :
      -- taille du composant x produit des longueurs des dimensions suivantes.
         IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, PREFIX_TYPE ) );
         IDX	: TREE;
         RNG	: TREE;
         FST, LST	: array( 1 .. 8 ) of TREE;
         N	: NATURAL	:= 0;
         COMP_BITS	: INTEGER	:= COMP_SIZE_BITS( FULL_TYPE_VIEW( D( SM_COMP_TYPE, PREFIX_BASE_TYPE ) ) );
         EXP_SEQ	: SEQ_TYPE	:= LIST( D( AS_EXP_S, INDEXED ) );
         EXP	: TREE;

         function	RE_EMISSIBLE	( B :TREE )	return BOOLEAN
         is
         begin
	if  B = TREE_VOID  then
	  return  FALSE;
	elsif  B.TY = DN_NUMERIC_LITERAL  or else  B.TY = DN_USED_CHAR  then
	  return  TRUE;
	elsif  B.TY = DN_USED_OBJECT_ID  or else  B.TY = DN_USED_NAME_ID  then
	  return  D( SM_DEFN, B ).TY = DN_CONSTANT_ID  or else  D( SM_DEFN, B ).TY = DN_NUMBER_ID
	    or else  D( SM_DEFN, B ).TY = DN_ENUMERATION_ID  or else  D( SM_DEFN, B ).TY = DN_CHARACTER_ID;
	end if;
	return  FALSE;
         end RE_EMISSIBLE;

      begin
         while  not IS_EMPTY( IDX_S )  loop
	  POP( IDX_S, IDX );
	  RNG := D( SM_RANGE, FULL_TYPE_VIEW( IDX ) );
	  if  N = 8  or else  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE
	    or else  not RE_EMISSIBLE( D( AS_EXP1, RNG ) )  or else  not RE_EMISSIBLE( D( AS_EXP2, RNG ) )
	  then
	    TROU( "CODE_INDEXED composant de sous-type anonyme a bornes non re-emissibles", PREFIX_TYPE );
	  end if;
	  N := N + 1;
	  FST( N ) := D( AS_EXP1, RNG );
	  LST( N ) := D( AS_EXP2, RNG );
         end loop;

         CODE_INDEXED( NAME );								-- @donnees du composant X (I)

         for  K  in  1 .. N  loop
	  POP( EXP_SEQ, EXP );
	  CODE_EXP( EXP );
	  if  CODI.CHECKS_ENABLED  then							-- LRM 4.1.1
	    PUT_LINE( tab & "DUP" );
	    CODE_EXP( FST( K ) );
	    PUT_LINE( tab & "CLT" );
	    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	    PUT_LINE( tab & "DUP" );
	    CODE_EXP( LST( K ) );
	    PUT_LINE( tab & "CGT" );
	    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  end if;
	  CODE_EXP( FST( K ) );
	  PUT_LINE( tab & "SUB" );
	  PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS / CODI.STORAGE_UNIT ) );
	  for  J  in  K + 1 .. N  loop
	    CODE_EXP( LST( J ) );
	    CODE_EXP( FST( J ) );
	    PUT_LINE( tab & "SUB" );
	    PUT_LINE( tab & "INC" );
	    PUT_LINE( tab & "CLAMP0" );
	    PUT_LINE( tab & "MUL" );
	  end loop;
	  PUT_LINE( tab & "MUL" );
	  PUT_LINE( tab & "ADD" );
         end loop;
      end INDEXER_SOUS_TYPE_ANONYME;
	-------------------------

		---------------
```

### CODE_INDEXED — NAME_DN_INDEXED : INDEX (cellule `_SIZ_k`, c64109b)

**Ancre**

```ada
         PUT_LINE( tab & "SUB" );

         PUT( tab & "LD" & tab & INTEGER'IMAGE( TYPE_LVL ) & ", " );
         REGIONS_PATH( PREFIX_TYPE_NAME );

         if  INDEX_NUM < NB_DIMS  then
```

**Bloc à remplacer**

```ada
	  PUT_LINE( TYPE_NAME_STR(1 .. TYPE_NAME_LEN) & ".SIZ_" & INDEX_NUM_IMG );
```

**Bloc à insérer à la place**

```ada
	  PUT_LINE( TYPE_NAME_STR(1 .. TYPE_NAME_LEN) & "._SIZ_" & INDEX_NUM_IMG );			--| lot 53 : idem (c64109b)
```

### CODE_INDEXED — NAME_DN_INDEXED : sous-type composant anonyme non élaboré

**Ancre**

```ada
         PREFIX_BASE_TYPE := D( SM_BASE_TYPE, PREFIX_TYPE );
      else
         PREFIX_BASE_TYPE := PREFIX_TYPE;
      end if;

      PREFIX_TYPE_NAME := D( XD_SOURCE_NAME, PREFIX_TYPE );
```

**Bloc à insérer après l'ancre**

```ada
      if  PREFIX_TYPE.TY = DN_CONSTRAINED_ARRAY  and then  not NIVEAU_CONNU( PREFIX_TYPE )  then	--| lot 53 : sous-type composant
         INDEXER_SOUS_TYPE_ANONYME;									--| anonyme non elabore
         return;
      end if;
```

### CODE_INDEXED — voie générale, `PUT_INFO_DIRECT` (cellule `_SIZ_k`)

**Ancre**

```ada
	else
	  PUT_LINE( TYPE_NAME_STR & ".COMP_SIZ" );			-- En bits
	end if;

        elsif  USE_TYPE_INFO_DIRECT  then
	if  INDEX_NUM < NB_DIMS  then
```

**Bloc à remplacer**

```ada
	  PUT_INFO_DIRECT( ".SIZ_" & INDEX_NUM_IMG );			-- En bits
```

**Bloc à insérer à la place**

```ada
	  PUT_INFO_DIRECT( "._SIZ_" & INDEX_NUM_IMG );			-- En bits (lot 53 : cellule _SIZ_k)
```


## `expander-expressions.adb`

### Déclarations en tête du corps : `COMP_SIZE_BITS` visible de CODE_INDEXED

**Ancre**

```ada



  function  PREFIXE_ACCES_TABLEAU	( NAME :TREE; IMPLICITE :BOOLEAN := TRUE )	return TREE;
  procedure CHAMP_EN_TETE		( N :LABEL_TYPE; ARR :TREE; CHAMP :STRING );
  function  CODE_INFO_ACCES		( ACC_EXP :TREE )				return LABEL_TYPE;
```

**Bloc à insérer après l'ancre**

```ada
  function  COMP_SIZE_BITS		( T :TREE )					return INTEGER;		--| lot 53 : visible de CODE_INDEXED
```

### CODE_ARRAY_OPERAND — déclaration de `COMPOSANT_MULTIDIM`

**Ancre**

```ada

			------------------
	  procedure	CODE_ARRAY_OPERAND ( E : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
				     CONTRAINTE_APPLICABLE :BOOLEAN := FALSE )
	  is		------------------
	    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
```

**Bloc à insérer après l'ancre**

```ada

		-------------------
	    function	COMPOSANT_MULTIDIM	return BOOLEAN
	    is	-------------------
	    -- Lot 53 (dette D6, c64109b) : composant tableau inline (R.C, T (I), P.ALL) d'un
	    -- sous-type contraint a plusieurs dimensions.
	      T	: TREE;
	      IDX_S	: SEQ_TYPE;
	      IDX	: TREE;
	    begin
	      if  ( E.TY /= DN_SELECTED  and then  E.TY /= DN_INDEXED  and then  E.TY /= DN_ALL )
		or else  D( SM_EXP_TYPE, E ) = TREE_VOID
	      then
	        return  FALSE;
	      end if;
	      T := FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) );
	      if  T.TY /= DN_CONSTRAINED_ARRAY  then
	        return  FALSE;
	      end if;
	      IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, T ) );
	      if  IS_EMPTY( IDX_S )  then
	        return  FALSE;
	      end if;
	      POP( IDX_S, IDX );
	      return  not IS_EMPTY( IDX_S );
	    end	COMPOSANT_MULTIDIM;
		------------------

```

### CODE_ARRAY_OPERAND — composant tableau inline multidimensionnel

**Ancre**

```ada
	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );		-- @doublet, comme les autres branches
	      end;

	    elsif  CODI.EST_SELECTION_DYNAMIQUE( E )  then						-- option B : bornes dans l'objet
	      CODE_DOUBLET_DYNAMIQUE( E, ANON );

```

**Bloc à insérer après l'ancre**

```ada
	    elsif  COMPOSANT_MULTIDIM  then
	    -- Lot 53 (dette D6, c64109b) : composant tableau inline multidimensionnel.  Pas
	    -- de bornes re-emises : le doublet temporaire pointe l'info ELABOREE de son
	    -- sous-type, a la disposition des types (toutes les dimensions), comme SELARG_
	    -- dans CODE_PROCEDURE_CALL : patron d'un sous-type NOMME, ou bloc _<comp>__type
	    -- d'un composant de record de sous-type anonyme.  Autre forme : refus bruyant.
	      declare
	        SEL_TYPE	: TREE	:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) );
	        TYPE_NAME	: TREE	:= D( XD_SOURCE_NAME, SEL_TYPE );
	        SEL_DEFN	: TREE	:= TREE_VOID;
	      begin
	        if  E.TY = DN_SELECTED  then
		SEL_DEFN := D( SM_DEFN, D( AS_DESIGNATOR, E ) );
	        end if;
	        PUT_LINE( "VAR" & tab & ANON & "_disp, Q" );
	        PUT_LINE( "VAR" & tab & ANON & "__u,   Q" );
	        CODE_OBJECT_ADDRESS( E );								-- @donnees dans la zone du parent
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );
	        if  TYPE_NAME /= TREE_VOID  and then  D( SM_TYPE_SPEC, TYPE_NAME ) = SEL_TYPE  then
		PUT( tab & "LA  " & IMAGE( DI( CD_LEVEL, SEL_TYPE ) ) & ", " );
		REGIONS_PATH( TYPE_NAME );
		PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) ) & ".use__info" );
	        elsif  SEL_DEFN /= TREE_VOID  and then  SEL_DEFN.TY = DN_COMPONENT_ID  then
		PUT( tab & "LA  " & IMAGE( DI( CD_LEVEL, SEL_TYPE ) ) & ", " );
		REGIONS_PATH( SEL_DEFN );
		PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, SEL_DEFN ) ) & "__type.use__info" );
	        else
		PUT_LINE( "; CODE_ARRAY_OPERAND : composant tableau inline multi-dimensions non gere" );
		raise PROGRAM_ERROR;
	        end if;
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );
	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );				-- @doublet, comme les autres branches
	      end;

```

### CODE_ARRAY_AGGREGATE — table des choix pré-évalués

**Ancre**

```ada
    LVL_STR	: constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    ANON  	: constant STRING	:= ANONYMOUS_NAME_AT( AGGREGATE ) & "_aga";
    DESC_LOC	: constant STRING	:= DESC_AGG_VAR( 1 .. DESC_AGG_LEN );					--| contexte consomme ci-dessous
    INFO_LOC	: constant STRING	:= INFO_AGG_VAR( 1 .. INFO_AGG_LEN );					--| lot 35 : idem, toutes dimensions
    LONGUEURS_SURES : constant BOOLEAN	:= INFO_AGG_LEN > 0  or else  TYPE_SPEC.TY = DN_CONSTRAINED_ARRAY;		--| lot 36 : _LEN_ fiables
    POSITIONNEL_SFIRST : constant BOOLEAN := INFO_AGG_LEN > 0  and then  not INFO_AGG_CTX;			--| lot 36 : positionnel a S'FIRST
```

**Bloc à insérer après l'ancre**

```ada
    MAX_PRE	: constant NATURAL	:= 16;									--| lot 53 : choix non statiques des
    PRE_CH	: array( 1 .. MAX_PRE ) of TREE;								--| sous-agregats repetes, evalues une
    PRE_LBL	: array( 1 .. MAX_PRE ) of LABEL_TYPE;								--| fois (__PCH<n>_L / _H)
    NB_PRE	: NATURAL		:= 0;
```

### CODE_ARRAY_AGGREGATE — `PRE_INDEX`, `PRE_NOM`, `PRE_BORNE`, `PRE_EVALUER` (après CODE_BOUND)

**Ancre**

```ada

      CODE_EXP( B );

    end	CODE_BOUND;
	----------

```

**Bloc à insérer après l'ancre**

```ada
			---------
    function		PRE_INDEX	( CH :TREE )	return NATURAL
    is			---------
    begin
      for  K  in  1 .. NB_PRE  loop
        if  PRE_CH( K ) = CH  then
	return  K;
        end if;
      end loop;
      return  0;
    end	PRE_INDEX;
	---------

			---------
    function		PRE_NOM	( K :NATURAL;  IS_LAST :BOOLEAN )	return STRING
    is			---------
    begin
      if  IS_LAST  then
        return  "__PCH" & LABEL_STR( PRE_LBL( K ) ) & "_H";
      end if;
      return  "__PCH" & LABEL_STR( PRE_LBL( K ) ) & "_L";
    end	PRE_NOM;
	-------

			---------
    procedure		PRE_BORNE	( K :NATURAL;  IS_LAST :BOOLEAN )
    is			---------
    begin
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & PRE_NOM( K, IS_LAST ) );
    end	PRE_BORNE;
	---------

			-----------
    procedure		PRE_EVALUER	( AGG :TREE;  DEPTH :NATURAL )
    is			-----------
      -- Lot 53 (LRM 4.3.2) : les choix d'un agregat et de ses sous-agregats sont evalues
      -- une seule fois (premiere etape), puis les expressions (seconde etape).  Un
      -- sous-agregat REPETE (choix intervalle ou others d'une dimension englobante) ne
      -- reevalue donc pas ses choix a chaque composant (c43207c, cas C2).  AGG est un
      -- sous-agregat de la dimension DEPTH ; ses choix non statiques, et ceux de ses
      -- propres sous-agregats, sont ranges dans __PCH<n>_L / _H, relus par
      -- EMIT_COUNT_FOR_CHOICE, BORNE_CHOIX et EVALUER_CHOIX.  Un choix deja range
      -- (repetition imbriquee) ou deja evalue pour les bornes d'un operande (CHOIX_EVALUE)
      -- ne l'est pas deux fois.  Table pleine : evaluation a chaque composant, comme avant.
      SEQ	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
      ASSOC	: TREE;
      CS	: SEQ_TYPE;
      CH	: TREE;
      SUB	: TREE;
      RNG	: TREE;

		----------
      function	SANS_EFFET	( E :TREE )	return BOOLEAN
      is		----------
      begin
        case  E.TY  is
        when DN_NUMERIC_LITERAL | DN_USED_CHAR =>
	return  TRUE;
        when DN_PARENTHESIZED =>
	return  SANS_EFFET( D( AS_EXP, E ) );
        when DN_USED_OBJECT_ID =>
	return  D( SM_DEFN, E ).TY = DN_ENUMERATION_ID
	  or else  D( SM_DEFN, E ).TY = DN_CHARACTER_ID
	  or else  D( SM_DEFN, E ).TY = DN_NUMBER_ID;
        when others =>
	return  FALSE;
        end case;
      end	SANS_EFFET;
	----------

		--------
      procedure	NOUVEAU
      is		--------
      begin
        NB_PRE := NB_PRE + 1;
        PRE_CH( NB_PRE ) := CH;
        PRE_LBL( NB_PRE ) := NEW_LABEL;
        PUT_LINE( "VAR " & PRE_NOM( NB_PRE, IS_LAST => FALSE ) & ", D" );
        PUT_LINE( "VAR " & PRE_NOM( NB_PRE, IS_LAST => TRUE ) & ", D" );
      end	NOUVEAU;
	-------

    begin
      while  not IS_EMPTY( SEQ )  loop
        POP( SEQ, ASSOC );
        SUB := ASSOC;
        if  ASSOC.TY = DN_NAMED  then
	SUB := D( AS_EXP, ASSOC );
	CS := LIST( D( AS_CHOICE_S, ASSOC ) );
	while  not IS_EMPTY( CS )  loop
	  POP( CS, CH );
	  if  NB_PRE < MAX_PRE  and then  PRE_INDEX( CH ) = 0
	    and then  not ( INFO_LOC'LENGTH > 0  and then  DEPTH <= 8  and then  CHOIX_EVALUE( DEPTH ) = CH )
	  then
	    if  CH.TY = DN_CHOICE_RANGE  then
	      RNG := D( AS_DISCRETE_RANGE, CH );
	      if  RNG.TY = DN_RANGE
	        and then  not ( SANS_EFFET( D( AS_EXP1, RNG ) )  and then  SANS_EFFET( D( AS_EXP2, RNG ) ) )
	      then
	        NOUVEAU;
	        CODE_BOUND( D( AS_EXP1, RNG ) );
	        PUT_LINE( tab & "SD  " & LVL_STR & ", " & PRE_NOM( NB_PRE, IS_LAST => FALSE ) );
	        CODE_BOUND( D( AS_EXP2, RNG ) );
	        PUT_LINE( tab & "SD  " & LVL_STR & ", " & PRE_NOM( NB_PRE, IS_LAST => TRUE ) );
	      end if;
	    elsif  CH.TY /= DN_CHOICE_OTHERS  and then  not SANS_EFFET( D( AS_EXP, CH ) )  then
	      NOUVEAU;
	      CODE_EXP( D( AS_EXP, CH ) );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL_STR & ", " & PRE_NOM( NB_PRE, IS_LAST => FALSE ) );
	      PUT_LINE( tab & "SD  " & LVL_STR & ", " & PRE_NOM( NB_PRE, IS_LAST => TRUE ) );
	    end if;
	  end if;
	end loop;
        end if;
        if  DEPTH < NB_MULTI  and then  SUB.TY = DN_AGGREGATE  then
	PRE_EVALUER( SUB, DEPTH + 1 );
        end if;
      end loop;
    end	PRE_EVALUER;
	-----------

```

### CODE_ARRAY_AGGREGATE — BORNE_CHOIX

**Ancre**

```ada
    is			-----------
      -- Point 2 : empile la borne basse ou haute d'un choix nomme (valeur ou
      -- intervalle). Avec others, ces choix sont statiques (LRM 4.3.2(3)) :
      -- les evaluer plusieurs fois n'a pas d'effet observable.
      RNG	: TREE;
    begin
```

**Bloc à remplacer**

```ada
      if  CH.TY = DN_CHOICE_RANGE  then
```

**Bloc à insérer à la place**

```ada
      if  PRE_INDEX( CH ) > 0  then								--| lot 53 : deja evalue
        PRE_BORNE( PRE_INDEX( CH ), IS_LAST );
      elsif  CH.TY = DN_CHOICE_RANGE  then
```

### CODE_ARRAY_AGGREGATE — PLACER_OTHERS

**Ancre**

```ada
      SUITE	: constant STRING	:= NEW_LABEL;
      SEQ	: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
      ASSOC	: TREE;
      CS	: SEQ_TYPE;
      C	: TREE;
    begin
```

**Bloc à insérer après l'ancre**

```ada
      if  COMP.TY = DN_AGGREGATE  and then  DEPTH < NB_MULTI  then					--| lot 53 : sous-agregat repete
        PRE_EVALUER( COMP, DEPTH + 1 );
      end if;
```

### CODE_ARRAY_AGGREGATE — EMIT_COUNT_FOR_CHOICE (choix intervalle)

**Ancre**

```ada
    begin
      if  CH.TY = DN_CHOICE_RANGE  then
        RNG := D( AS_DISCRETE_RANGE, CH );
        if  INFO_LOC'LENGTH > 0  and then  DEPTH <= 8  and then  CHOIX_EVALUE( DEPTH ) = CH  then	--| lot 36 : deja evalue pour les
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._LST_" & IMAGE( DEPTH ) );	--| bornes de l'operande (LRM 4.3.2 :
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._FST_" & IMAGE( DEPTH ) );	--| une seule evaluation)
```

**Bloc à insérer après l'ancre**

```ada
        elsif  PRE_INDEX( CH ) > 0  then								--| lot 53 : choix d'un sous-agregat
	PRE_BORNE( PRE_INDEX( CH ), IS_LAST => TRUE );						--| repete, evalue avant la boucle
	PRE_BORNE( PRE_INDEX( CH ), IS_LAST => FALSE );
```

### CODE_ARRAY_AGGREGATE — EMIT_COUNT_FOR_CHOICE (choix valeur)

**Ancre**

```ada

      else
        -- Single discrete choice.
        if  CAPTURE												--| lot 36 : valeur evaluee une fois :
	or else  ( CODI.CHECKS_ENABLED  and then  NB_MULTI > 1  and then  DEPTH <= NB_MULTI )	--| borne du premier choix, et
        then													--| appartenance au sous-type d'indice
```

**Bloc à remplacer**

```ada
	CODE_EXP( D( AS_EXP, CH ) );
```

**Bloc à insérer à la place**

```ada
	if  PRE_INDEX( CH ) > 0  then										--| lot 53 : deja evalue
	  PRE_BORNE( PRE_INDEX( CH ), IS_LAST => FALSE );
	else
	  CODE_EXP( D( AS_EXP, CH ) );
	end if;
```

### CODE_ARRAY_AGGREGATE — EMIT_REPEATED_COMP : EVALUER_CHOIX

**Ancre**

```ada
        while  not IS_EMPTY( SEQ )  loop
	POP( SEQ, ASSOC );
	if  ASSOC.TY = DN_NAMED  then
	  CS := LIST( D( AS_CHOICE_S, ASSOC ) );
	  while  not IS_EMPTY( CS )  loop
	    POP( CS, C );
```

**Bloc à remplacer**

```ada
	    if  C.TY = DN_CHOICE_RANGE  then
```

**Bloc à insérer à la place**

```ada
	    if  C.TY = DN_CHOICE_RANGE  and then  PRE_INDEX( C ) = 0  then			--| lot 53 : sinon deja evalue
```

### CODE_ARRAY_AGGREGATE — EMIT_REPEATED_COMP : avant la boucle

**Ancre**

```ada
        end loop;
      end	EVALUER_CHOIX;
	-------------
    begin
      EMIT_COUNT_FOR_CHOICE( CH, DEPTH, CAPTURE );
      PUT_LINE( tab & "SD  " & LVL_STR & ", " & CNT_NAME( DEPTH ) );
```

**Bloc à insérer après l'ancre**

```ada
      if  COMP.TY = DN_AGGREGATE  and then  DEPTH < NB_MULTI						--| lot 53 (LRM 4.3.2) : choix du
        and then  ( CH.TY = DN_CHOICE_RANGE  or else  CH.TY = DN_CHOICE_OTHERS )			--| sous-agregat repete evalues une
      then												--| fois, avant la boucle
        PRE_EVALUER( COMP, DEPTH + 1 );
      end if;
```

