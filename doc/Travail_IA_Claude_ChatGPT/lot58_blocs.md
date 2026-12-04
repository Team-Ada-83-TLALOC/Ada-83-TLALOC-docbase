# Lot 58 - affectation a un composant tableau (R.C, A (I), X := R.C) : info elaboree, longueurs controlees

Sur `d5d852f9` (lots 53 à 57). Un patron de tableau n'a pas de `size` (seuls les records en ont une) : toute copie vers ou depuis un composant tableau passe désormais par l'info **élaborée** du sous-type du composant et par `CODE_COPIE_TABLEAU` (LRM 5.2.1 : longueurs égales dimension par dimension, glissement).

- `R.C := V` : plus de `<type>.size` (symbole introuvable) ;
- `A (I) := V`, tableau de tableaux : plus de TROU ; `A (I) := "…"` contrôle la longueur (avant : longueur du littéral, débordement silencieux) ;
- `R.C := V`, composant dynamique (option B) : le descripteur sert d'info, longueurs contrôlées (tranche source : plus de TROU) ;
- `X := R.C`, `X := A (I)` : longueurs contrôlées quand l'info du composant est disponible (avant : copie non contrôlée) ;
- règle unique `COMPOSITES.CODE_INFO_COMPOSANT` (sortes : patron nommé, bloc `_<comp>__type`, bornes ré-émises, longueur élaborée pour `X (I)`), reprise par la branche `COMPOSANT_MULTIDIM` du lot 53 ;
- en passant : `NI'(-3)` dans `CODE_QUALIFIED`.

Campagnes : T1 et T2 979 → 983 (c43204a, c45232b, c45411d, c46021a), 0 perdu, TROU 82 → 81. Point fixe 9 745 760 octets ; le T2 du lot 57 compilant ces sources donne le même T2 que T1 (aucun changement du code généré de TLALOC). Témoins `compsel1`, `compidx1`, `srccomp1` (dans le patch, `tests_TLALOC/`) ; 100 témoins passent avec T1 et T2.


Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-expressions-composites.adb`

### tête du corps de COMPOSITES : type SORTE_INFO

**Ancre**

```ada
	-- composites (egalite, comparaison, concatenation, logiques), copies de tableaux et
	-- de records dynamiques, affectation par en-tete (Q1b).

  package CODI	renames EXPANDER.UTILS;
  use CODI;

```

**Bloc à insérer après l'ancre**

```ada
  type	SORTE_INFO	is ( PATRON_NOMME, BLOC_COMPOSANT, BORNES_REEMISES, LONGUEUR_ELABOREE, INDISPONIBLE );	--| lot 58 : CODE_INFO_COMPOSANT

```

### SORTE_INFO_COMPOSANT, INFO_COMPOSANT_DISPONIBLE, CODE_INFO_COMPOSANT (nouveaux, après CODE_COPIE_TABLEAU)

**Ancre**

```ada
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_D );						-- @SRC
	    PUT_LINE( tab & "BLKMOV" );
	  end	CODE_COPIE_TABLEAU;
		------------------


```

**Bloc à insérer après l'ancre**

```ada
	--| Lot 58 (LRM 5.2.1) : info ELABOREE du sous-type tableau contraint d'un composant designe
	--| par E (R.C, A (I), P.C).  Un tableau n'a pas de .size : une copie lit SIZ et les bornes
	--| dans cette info.  Sortes, dans l'ordre :
	--|   PATRON_NOMME	sous-type NOMME -> patron _<nom>.use__info (idiome lot 53) ;
	--|   BLOC_COMPOSANT	composant de record anonyme -> bloc _<comp>__type elabore avec le record ;
	--|   BORNES_REEMISES	1 dimension, bornes re-emissibles -> info locale <ANON>_info ;
	--|   LONGUEUR_ELABOREE	X (I), X nom simple, 1 dimension, bornes elaborees une fois (c36204a)
	--|			-> info locale, longueur = COMP_SIZ de l'info de X / taille d'un element ;
	--|   INDISPONIBLE	sous-type composant anonyme non elabore (refus bruyant).

	--|   (type SORTE_INFO en tete du corps : Ada 83, pas de declaration apres un corps)

			------------
	  function	RE_EMISSIBLE	( B :TREE )	return BOOLEAN
	  is		------------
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
	  end	RE_EMISSIBLE;
		------------

			-------------------
	  function	SORTE_INFO_COMPOSANT	( E :TREE )	return SORTE_INFO
	  is		-------------------
	    T		: TREE	:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) );
	    TYPE_NAME	: TREE	:= D( XD_SOURCE_NAME, T );
	    IDX_S	: SEQ_TYPE;
	    IDX		: TREE;
	    RNG		: TREE	:= TREE_VOID;
	  begin
	    if  T.TY /= DN_CONSTRAINED_ARRAY  then
	      return  INDISPONIBLE;

	    elsif  TYPE_NAME /= TREE_VOID
	      and then  ( TYPE_NAME.TY = DN_TYPE_ID  or else  TYPE_NAME.TY = DN_SUBTYPE_ID )
	      and then  FULL_TYPE_VIEW( D( SM_TYPE_SPEC, TYPE_NAME ) ) = T
	    then
	      return  PATRON_NOMME;

	    elsif  E.TY = DN_SELECTED  and then  D( SM_DEFN, D( AS_DESIGNATOR, E ) ).TY = DN_COMPONENT_ID  then
	      return  BLOC_COMPOSANT;
	    end if;

	    IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, T ) );
	    if  not IS_EMPTY( IDX_S )  then
	      POP( IDX_S, IDX );
	      RNG := D( SM_RANGE, FULL_TYPE_VIEW( IDX ) );
	    end if;

	    if  not IS_EMPTY( IDX_S )  or else  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE  then
	      return  INDISPONIBLE;
	    elsif  RE_EMISSIBLE( D( AS_EXP1, RNG ) )  and then  RE_EMISSIBLE( D( AS_EXP2, RNG ) )  then
	      return  BORNES_REEMISES;
	    elsif  E.TY = DN_INDEXED  and then  D( AS_NAME, E ).TY = DN_USED_OBJECT_ID  then
	      return  LONGUEUR_ELABOREE;
	    end if;
	    return  INDISPONIBLE;
	  end	SORTE_INFO_COMPOSANT;
		--------------------

			-------------------------
	  function	INFO_COMPOSANT_DISPONIBLE	( E :TREE )	return BOOLEAN
	  is		-------------------------
	  begin
	    return  SORTE_INFO_COMPOSANT( E ) /= INDISPONIBLE;
	  end	INFO_COMPOSANT_DISPONIBLE;
		-------------------------

			-------------------
	  procedure	CODE_INFO_COMPOSANT	( E :TREE;  ANON :STRING )
	  is		-------------------
	--| Pile -> @info elaboree du sous-type du composant E, selon sa sorte.
	    T		: TREE	:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) );
	    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    SORTE	:constant SORTE_INFO	:= SORTE_INFO_COMPOSANT( E );

			---------
	    procedure	INFO_LOCALE						-- namespace <ANON>_info, 1 dimension
	    is		---------
	    begin
	      PUT_LINE( "namespace " & ANON & "_info" );
	      PUT_LINE( "  VAR SIZ__, D" );
	      PUT_LINE( "  VAR _COMP_SIZ, D" );
	      PUT_LINE( "  VAR _FST_1, D" );
	      PUT_LINE( "  VAR _LST_1, D" );
	      PUT_LINE( "end namespace" );
	    end	INFO_LOCALE;
		---------

	  begin
	    case  SORTE  is

	    when  PATRON_NOMME  =>
	      PUT( tab & "LA  " & IMAGE( DI( CD_LEVEL, T ) ) & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, T ) );
	      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, T ) ) ) & ".use__info" );

	    when  BLOC_COMPOSANT  =>
	      PUT( tab & "LA  " & IMAGE( DI( CD_LEVEL, T ) ) & ", " );
	      REGIONS_PATH( D( SM_DEFN, D( AS_DESIGNATOR, E ) ) );
	      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( SM_DEFN, D( AS_DESIGNATOR, E ) ) ) ) & "__type.use__info" );

	    when  BORNES_REEMISES  |  LONGUEUR_ELABOREE  =>
	      declare
	        COMP_BITS	: INTEGER	:= COMP_SIZE_BITS( FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, T ) ) ) );
	        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, T ) );
	        IDX	: TREE;
	        RNG	: TREE;
	      begin
	        POP( IDX_S, IDX );
	        RNG := D( SM_RANGE, FULL_TYPE_VIEW( IDX ) );
	        INFO_LOCALE;
	        if  SORTE = LONGUEUR_ELABOREE  then
			--| La copie ne lit que les longueurs (glissement) : SIZ du composant = COMP_SIZ de
			--| l'info de X (nom simple, sans effet de bord a re-evaluer), bornes 1 .. longueur.
		CODE_ARRAY_OPERAND( D( AS_NAME, E ), ANON & "p", FULL_TYPE_VIEW( D( SM_EXP_TYPE, D( AS_NAME, E ) ) ) );
		PUT_LINE( tab & "LA" & tab & "-1, 8" );						-- @info de X
		PUT_LINE( tab & "LD" & tab & ", 4" );							-- COMP_SIZ (bits)
		PUT_LINE( tab & "DUP" );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );
		PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );
		PUT_LINE( tab & "DIV" );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
		PUT_LINE( tab & "LI" & tab & "1" );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
	        else
		CODE_EXP( D( AS_EXP1, RNG ) );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
		CODE_EXP( D( AS_EXP2, RNG ) );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
		CODE_EXP( D( AS_EXP2, RNG ) );						-- SIZ = longueur x COMP_SIZ
		CODE_EXP( D( AS_EXP1, RNG ) );
		PUT_LINE( tab & "SUB" );  PUT_LINE( tab & "INC" );  PUT_LINE( tab & "CLAMP0" );
		PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );
		PUT_LINE( tab & "MUL" );
		PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );
	        end if;
	        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );
	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_info.SIZ__" );			-- @info locale
	      end;

	    when  INDISPONIBLE  =>
	      TROU( "CODE_INFO_COMPOSANT : sous-type composant anonyme non elabore", E );

	    end case;
	  end	CODE_INFO_COMPOSANT;
		-------------------


```

### CODE_ARRAY_OPERAND, branche COMPOSANT_MULTIDIM : règle unique

**Ancre**

```ada

	    elsif  COMPOSANT_MULTIDIM  then
	    -- Lot 53 (dette D6, c64109b) : composant tableau inline multidimensionnel.  Pas
	    -- de bornes re-emises : le doublet temporaire pointe l'info ELABOREE de son
	    -- sous-type, a la disposition des types (toutes les dimensions), comme SELARG_
	    -- dans CODE_PROCEDURE_CALL : patron d'un sous-type NOMME, ou bloc _<comp>__type
```

**Bloc à remplacer**

```ada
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

**Bloc à insérer à la place**

```ada
	    -- d'un composant de record de sous-type anonyme.  Lot 58 : regle unique
	    -- CODE_INFO_COMPOSANT (et info locale pour X (I) a bornes elaborees).
	      PUT_LINE( "VAR" & tab & ANON & "_disp, Q" );
	      PUT_LINE( "VAR" & tab & ANON & "__u,   Q" );
	      CODE_OBJECT_ADDRESS( E );								-- @donnees dans la zone du parent
	      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );
	      CODE_INFO_COMPOSANT( E, ANON );							-- @info elaboree
	      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );
	      PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );				-- @doublet, comme les autres branches
```


## `expander-expressions-conversions.adb`

### CODE_QUALIFIED : littéral statique négatif (NI'(-3))

**Ancre**

```ada
  begin
    -- Si la valeur est connue statiquement, emettre un LI direct
    if  VAL /= TREE_VOID
    and then  ( ( VAL.PT = HI  and then  VAL.NOTY = DN_NUM_VAL )
	      or else  VAL.TY = DN_NUM_VAL )
    then
```

**Bloc à remplacer**

```ada
      if  VAL.PT = HI  then
```

**Bloc à insérer à la place**

```ada
      if  VAL.PT = HI  and then  DI( SM_VALUE, QUALIFIED ) < 0  then					--| lot 58 : NI'(-3) (c36204a) --
        PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( DI( SM_VALUE, QUALIFIED ) ) );			--| IMAGE ne prend qu'un NATURAL
      elsif  VAL.PT = HI  then
```


## `expander-expressions.adb`

### spec interne de COMPOSITES

**Ancre**

```ada
    procedure CODE_COMPOSITE_OPERATOR	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE );
    procedure CODE_RECORD_EQUALITY	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE;
					  A_CELL, B_CELL :STRING := "" );
    procedure CODE_DOUBLET_DYNAMIQUE	( SELECTED : TREE; ANON : STRING );
    procedure CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP : TREE; REC_TYPE : TREE );
    procedure CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING );
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_INFO_COMPOSANT	( E :TREE;  ANON :STRING );
    function  INFO_COMPOSANT_DISPONIBLE	( E :TREE )	return BOOLEAN;
```

### points d'entrée CODE_INFO_COMPOSANT, INFO_COMPOSANT_DISPONIBLE

**Ancre**

```ada
  procedure		CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING )
  is			------------------
  begin
    COMPOSITES.CODE_COPIE_TABLEAU( SRC_EXP, ARR, DST_D, DST_I );
  end	CODE_COPIE_TABLEAU;

```

**Bloc à insérer après l'ancre**

```ada
			-------------------
  procedure		CODE_INFO_COMPOSANT	( E :TREE;  ANON :STRING )
  is			-------------------
  begin
    COMPOSITES.CODE_INFO_COMPOSANT( E, ANON );
  end	CODE_INFO_COMPOSANT;

			-------------------------
  function		INFO_COMPOSANT_DISPONIBLE	( E :TREE )	return BOOLEAN
  is			-------------------------
  begin
    return  COMPOSITES.INFO_COMPOSANT_DISPONIBLE( E );
  end	INFO_COMPOSANT_DISPONIBLE;

```


## `expander-instructions.adb`

### CODE_ASSIGN, DESTINATION_SELECTED : composant dynamique (option B), source non agrégat

**Ancre**

```ada
	  begin
	    PUT_LINE( "VAR " & DESC & ", Q" );
	    EXPRESSIONS.CODE_SELECTED( DST_NAME, IS_SOURCE => FALSE );				-- @descripteur
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & DESC );
	    CODI.DESC_VERS_DONNEES( D( SM_DEFN, D( AS_DESIGNATOR, DST_NAME ) ) );		-- @DST
```

**Bloc à remplacer**

```ada
	    PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );
	    PUT_LINE( tab & "LI" & tab & "3" );
	    PUT_LINE( tab & "SAR" );									-- LEN
	    if  SRC_EXP.TY = DN_AGGREGATE  then							--| agregat : doublet a bornes propres
	      declare										--| (choix, ou S'FIRST) ; longueur
	        SRCI	:constant STRING	:= "__AFI" & NEW_LABEL;					--| controlee (SIZ egales, 5.2.1)
	      begin
	        PUT_LINE( "VAR " & SRCI & ", Q" );
	        EXPRESSIONS.CODE_ARRAY_OPERAND( SRC_EXP, "AFDYN_" & NEW_LABEL,
					  CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, D( SM_EXP_TYPE, DST_NAME ) ) ) );
	        PUT_LINE( tab & "DUP" );
	        PUT_LINE( tab & "LA" & tab & "-1, 8" );
	        PUT_LINE( tab & "SA" & tab & LVL & ", " & SRCI );
	        PUT_LINE( tab & "LA" & tab & "-1, 0" );						-- @SRC
	        if  CODI.CHECKS_ENABLED  then
		PUT_LINE( tab & "LID" & tab & LVL & ", " & SRCI & ", 0" );
		PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );
		PUT_LINE( tab & "CNE" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	        end if;
	      end;
	    else
	      EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );					-- @SRC
	    end if;
```

**Bloc à insérer à la place**

```ada
	    if  SRC_EXP.TY /= DN_AGGREGATE  then						--| lot 58 (LRM 5.2.1) : le descripteur a la
	      declare									--| disposition d'un patron (lot 55) : c'est
	        DD	:constant STRING	:= "__AFV" & NEW_LABEL;			--| l'info de la destination ; longueurs
	      begin									--| controlees (tranche, fonction, objet)
	        PUT_LINE( "VAR " & DD & ", Q" );
	        PUT_LINE( tab & "SA" & tab & LVL & ", " & DD );
	        EXPRESSIONS.CODE_COPIE_TABLEAU( SRC_EXP, DST_TYPE, DD, DESC );
	      end;
	      return;
	    end if;
	    PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );
	    PUT_LINE( tab & "LI" & tab & "3" );
	    PUT_LINE( tab & "SAR" );									-- LEN
	    declare										--| agregat : doublet a bornes propres (choix,
	      SRCI	:constant STRING	:= "__AFI" & NEW_LABEL;					--| ou S'FIRST) ; longueur controlee (SIZ egales)
	    begin
	      PUT_LINE( "VAR " & SRCI & ", Q" );
	      EXPRESSIONS.CODE_ARRAY_OPERAND( SRC_EXP, "AFDYN_" & NEW_LABEL,
					  CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, D( SM_EXP_TYPE, DST_NAME ) ) ) );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "LA" & tab & "-1, 8" );
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & SRCI );
	      PUT_LINE( tab & "LA" & tab & "-1, 0" );						-- @SRC
	      if  CODI.CHECKS_ENABLED  then
		PUT_LINE( tab & "LID" & tab & LVL & ", " & SRCI & ", 0" );
		PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );
		PUT_LINE( tab & "CNE" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      end if;
	    end;
```

### DESTINATION_SELECTED : composant tableau contraint (plus de .size)

**Ancre**

```ada

	elsif  DST_TYPE.TY = DN_ARRAY  or else  DST_TYPE.TY = DN_CONSTRAINED_ARRAY  then

	  if  SRC_EXP.TY = DN_AGGREGATE  then
	    EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, DST_TYPE );
	  else
```

**Bloc à remplacer**

```ada
	    PUT( tab & "LI" & tab );
	    CODI.REGIONS_PATH( D( XD_SOURCE_NAME, DST_TYPE ) );
	    PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, DST_TYPE ) ) ) & ".size" );
	    EXPRESSIONS.CODE_EXP( SRC_EXP );						-- A VERIFIER POUR EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );
	    PUT_LINE( tab & "BLKMOV" );
```

**Bloc à insérer à la place**

```ada
			--| Lot 58 (LRM 5.2.1) : composant tableau R.C d'un sous-type contraint.  Pas
			--| de .size pour un tableau : la destination devient un doublet de cellules
			--| ( @donnees, @info ELABOREE du sous-type du composant ), puis copie avec
			--| controle des longueurs et glissement.
	    declare
	      N	:constant STRING	:= NEW_LABEL;
	      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	      DD	:constant STRING	:= "__AFV" & N;
	      DIC	:constant STRING	:= "__AFW" & N;
	    begin
	      PUT_LINE( "VAR " & DD & ", Q" );
	      PUT_LINE( "VAR " & DIC & ", Q" );
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & DD );					-- @donnees du composant (deja empilee)
	      EXPRESSIONS.CODE_INFO_COMPOSANT( DST_NAME, "AFC_" & N );				-- @info
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & DIC );
	      EXPRESSIONS.CODE_COPIE_TABLEAU( SRC_EXP, DST_TYPE, DD, DIC );
	    end;
```

### DESTINATION_INDEXED : littéral vers tableau contraint

**Ancre**

```ada
	  EXPRESSIONS.CODE_COPIE_RECORD_DYNAMIQUE( SRC_EXP, INDEXED_TYPE );				--| LEN = __TAILLE de la source, controle

	elsif  INDEXED_TYPE.TY in CLASS_UNCONSTRAINED_COMPOSITE						-- DN_RECORD .. DN_ARRAY
		or else  INDEXED_TYPE.TY = DN_CONSTRAINED_RECORD
		or else  INDEXED_TYPE.TY = DN_CONSTRAINED_ARRAY
	then
```

**Bloc à remplacer**

```ada
	  if  SRC_EXP.TY = DN_STRING_LITERAL  then
```

**Bloc à insérer à la place**

```ada
	  if  SRC_EXP.TY = DN_STRING_LITERAL  and then  INDEXED_TYPE.TY /= DN_CONSTRAINED_ARRAY  then	--| lot 58 : tableau contraint -> copie controlee
```

### DESTINATION_INDEXED : élément tableau d'un tableau de tableaux

**Ancre**

```ada
	      EXPRESSIONS.CODE_STRING_LITERAL( SRC_EXP, IDL.ANONYMOUS_NAME_AT( SRC_EXP ) );
	      PUT_LINE( tab & "LCA" & tab & IDL.ANONYMOUS_NAME_AT( SRC_EXP ) & ".data_ptr" );
	      PUT_LINE( tab & "LA" );							-- @SRC = data_ptr
	      PUT_LINE( tab & "BLKMOV" );
	    end;

```

**Bloc à remplacer**

```ada
	  elsif  INDEXED_TYPE.TY = DN_CONSTRAINED_ARRAY  then
	    CODI.TROU( "CODE_ASSIGN composant TABLEAU indexe, source non litterale (LEN indisponible : CD_IMPL_SIZE absent des sous-types composants)", DST_NAME );
```

**Bloc à insérer à la place**

```ada
	  elsif  INDEXED_TYPE.TY = DN_CONSTRAINED_ARRAY  then					--| lot 58 (LRM 5.2.1) : element tableau d'un
	    declare									--| tableau de tableaux -- doublet de cellules
	      N	:constant STRING	:= NEW_LABEL;					--| ( @donnees, @info elaboree ), longueurs
	      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );			--| controlees, glissement
	      DD	:constant STRING	:= "__AFV" & N;
	      DIC	:constant STRING	:= "__AFW" & N;
	    begin
	      PUT_LINE( "VAR " & DD & ", Q" );
	      PUT_LINE( "VAR " & DIC & ", Q" );
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & DD );
	      EXPRESSIONS.CODE_INFO_COMPOSANT( DST_NAME, "AFC_" & N );
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & DIC );
	      EXPRESSIONS.CODE_COPIE_TABLEAU( SRC_EXP, INDEXED_TYPE, DD, DIC );
	    end;
```

### CODE_ASSIGN, objet tableau : source composant inline à info disponible -> copie contrôlée

**Ancre**

```ada
	      PUT_LINE( tab & "LA" );									--| (CODE_OBJECT emettait LVA niv, ARR :
	    else											--| symbole introuvable, c64109)
	      CODE_OBJECT( DEFN );									-- @DST (data) — chemin valide, inchange
	    end if;
	    EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, NAME_TYPE );

```

**Bloc à remplacer**

```ada
	  elsif  ( ( SRC_EXP.TY = DN_INDEXED  or else  SRC_EXP.TY = DN_SELECTED )		--| composant tableau inline (bornes non
		    and then  not CODI.EST_SELECTION_DYNAMIQUE( SRC_EXP ) )			--| re-emissibles en general), agregat
```

**Bloc à insérer à la place**

```ada
	  elsif  ( ( SRC_EXP.TY = DN_INDEXED  or else  SRC_EXP.TY = DN_SELECTED )		--| composant tableau inline dont l'info
		    and then  not CODI.EST_SELECTION_DYNAMIQUE( SRC_EXP )			--| n'est pas disponible (lot 58 : sinon
		    and then  not ( ( SRC_EXP.TY = DN_INDEXED					--| copie controlee ci-dessous), agregat
				  or else  D( SM_DEFN, D( AS_DESIGNATOR, SRC_EXP ) ).TY = DN_COMPONENT_ID )
				and then  EXPRESSIONS.INFO_COMPOSANT_DISPONIBLE( SRC_EXP ) ) )
```


## `expander.adb`

### spec EXPRESSIONS (partie privée de EXPANDER)

**Ancre**

```ada
    procedure CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP :TREE; REC_TYPE :TREE );				--| option B : pile @DST -> (copie de __TAILLE(source) octets)
    procedure CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE );					--| pile : @descripteur ; valeur -> donnees du composant
    procedure ELABORER_DISCRIMINANTS		( C :TREE );						--| 3.7.2 : evaluation unique + compatibilite, a l'elaboration
    procedure CODE_VALEUR_DISCRIMINANT		( C, ACCES, DISCR_ID, EXP :TREE );				--| valeur elaboree (ou expression statique)
    procedure CODE_AFFECTATION_EN_TETE		( DST_ALL, SRC_EXP :TREE );					--| Q1b : X.all := V, X acces a tableau non contraint
    procedure CODE_COPIE_TABLEAU		( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING );			--| LRM 5.2.1 : controle des longueurs, glissement, copie
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_INFO_COMPOSANT		( E :TREE;  ANON :STRING );					--| lot 58 : pile -> @info elaboree d'un composant tableau
    function  INFO_COMPOSANT_DISPONIBLE	( E :TREE )			return BOOLEAN;			--| lot 58 : CODE_INFO_COMPOSANT sans refus
```

