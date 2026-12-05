# Lot 92 : types dérivés (c34) et agrégats (c43)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### Déclarations anticipées (CONTROLE_DERIVE_INTERVALLE, CONTROLE_ACCES_TABLEAU)

**Ancre**

```ada

    procedure CODE_RECORD_DECL		( TYPE_DECL :TREE );
    procedure CODE_CONSTRAINED_RECORD_DECL	( TYPE_NAME : TREE; TYPE_SPEC : TREE );
    procedure CODE_UNCONSTRAINED_ARRAY_DECL	( TYPE_DECL :TREE;  MARQUER :BOOLEAN := TRUE );
    procedure CODE_CONSTRAINED_ARRAY_DECL	( TYPE_DECL :TREE );
    procedure CODE_ACCESS_DECL		( TYPE_DECL :TREE );
```

**Bloc à insérer après l'ancre**

```ada
    procedure CONTROLE_DERIVE_INTERVALLE	( TYPE_DECL, SPEC :TREE;  NOM :STRING );			--| lot 92
    procedure CONTROLE_ACCES_TABLEAU		( T :TREE );							--| lot 92
```

### CODE_TYPE_DECL : NEW ACC (L .. R), accès dérivé à tableau contraint

**Ancre**

```ada
	then											--| controlee a l'elaboration du type
	  DECLARATIONS.CODE_OBJET_DYNAMIQUE( DES, LIST( D( SM_NORMALIZED_DSCRMT_S, DES ) ),
					     SUR_LE_TAS => FALSE );
	  PUT_LINE( tab & "DROP" );
	elsif  DES.TY = DN_CONSTRAINED_ACCESS  then						--| lot 88 : ACCESS ACC (E), designe acces
	  DECLARATIONS.CONTROLER_COMPATIBILITE( DES, ANONYME_SEUL => TRUE );			--| contraint (c37211e)
```

**Bloc à insérer après l'ancre**

```ada
	elsif  FULL_TYPE_VIEW( DES ).TY = DN_CONSTRAINED_ARRAY  then					--| lot 92 : NEW ACC (L .. R) (c34011b)
	  CONTROLE_ACCES_TABLEAU( TYPE_SPEC );
```

### CODE_ENUMERATION_DECL : énumération dérivée contrainte, compatibilité

**Ancre**

```ada
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", IMAGES__d" );
        PUT_LINE( tab & "LA" & tab & LVL_STR & ", PARENT__u" );
        PUT_LINE( tab & "LA  ,  24" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", IMAGES__i" );
        PUT_LINE( "end namespace" );
      end;
```

**Bloc à insérer après l'ancre**

```ada
      CONTROLE_DERIVE_INTERVALLE( TYPE_DECL, TYPE_SPEC, TYPE_STR );					--| lot 92 (c34011b)
```

### CONTROLE_DERIVE_INTERVALLE (nouveau, sorti de CODE_INTEGER_DECL)

**Ancre**

```ada
    PUT_LINE( "end namespace");

  end	CODE_ENUMERATION_DECL;
	---------------------


```

**Bloc à insérer après l'ancre**

```ada
			--------------------------
  procedure		CONTROLE_DERIVE_INTERVALLE	( TYPE_DECL, SPEC :TREE;  NOM :STRING )
  is			--------------------------
	--| Lots 91, 92 (LRM 3.4, 3.3.2) : TYPE T IS NEW S RANGE L .. R -- l'intervalle,
	--| range dans NOM.FST / NOM.LST, doit etre compatible avec S : entier (c35003a/b),
	--| enumeration, flottant, fixe (c34011b).
  begin
    if  D( AS_TYPE_DEF, TYPE_DECL ).TY = DN_DERIVED_DEF  and then  CODI.CHECKS_ENABLED  then		--| lot 91 (LRM 3.4, 3.3.2) : NEW T
      declare											--| RANGE L .. R -- compatible avec T
        IND	: TREE	:= D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) );			--| (c35003a/b)
        MARQUE	: TREE;
      begin
        if  IND /= TREE_VOID  and then  IND.TY = DN_SUBTYPE_INDICATION
	and then  D( AS_CONSTRAINT, IND ) /= TREE_VOID
	and then  ( D( AS_CONSTRAINT, IND ).TY = DN_RANGE  or else  D( AS_CONSTRAINT, IND ).TY = DN_RANGE_ATTRIBUTE )
        then
	MARQUE := D( AS_NAME, IND );
	if  MARQUE.TY = DN_SELECTED  then
	  MARQUE := D( AS_DESIGNATOR, MARQUE );
	end if;
	if  ( MARQUE.TY = DN_USED_NAME_ID  or else  MARQUE.TY = DN_USED_OBJECT_ID )
	  and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
	then
	  CODE_COMPATIBILITE_INTERVALLE( SPEC, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) ), NOM );
	end if;
        end if;
      end;
    end if;
  end	CONTROLE_DERIVE_INTERVALLE;
	--------------------------


```

### CODE_INTEGER_DECL : appel de CONTROLE_DERIVE_INTERVALLE

**Ancre**

```ada

    EXPRESSIONS.CODE_EXP( EXP_LST );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );

    PUT_LINE( "end namespace" );

```

**Bloc à remplacer**

```ada
    if  D( AS_TYPE_DEF, TYPE_DECL ).TY = DN_DERIVED_DEF  and then  CODI.CHECKS_ENABLED  then		--| lot 91 (LRM 3.4, 3.3.2) : NEW T
      declare											--| RANGE L .. R -- compatible avec T
        IND	: TREE	:= D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) );			--| (c35003a/b)
        MARQUE	: TREE;
      begin
        if  IND /= TREE_VOID  and then  IND.TY = DN_SUBTYPE_INDICATION
	and then  D( AS_CONSTRAINT, IND ) /= TREE_VOID
	and then  ( D( AS_CONSTRAINT, IND ).TY = DN_RANGE  or else  D( AS_CONSTRAINT, IND ).TY = DN_RANGE_ATTRIBUTE )
        then
	MARQUE := D( AS_NAME, IND );
	if  MARQUE.TY = DN_SELECTED  then
	  MARQUE := D( AS_DESIGNATOR, MARQUE );
	end if;
	if  ( MARQUE.TY = DN_USED_NAME_ID  or else  MARQUE.TY = DN_USED_OBJECT_ID )
	  and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
	then
	  CODE_COMPATIBILITE_INTERVALLE( INTEGER_SPEC, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) ), TYPE_STR );
	end if;
        end if;
      end;
    end if;
```

**Bloc à insérer à la place**

```ada
    CONTROLE_DERIVE_INTERVALLE( TYPE_DECL, INTEGER_SPEC, TYPE_STR );					--| lot 91 (c35003a/b)
```

### CODE_FIXED_DECL : compatibilité du dérivé

**Ancre**

```ada

  begin
    DI( CD_LEVEL,	  FIXED_SPEC, INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED,  FIXED_SPEC, TRUE );

    EMIT_FIXED_TYPE_INFO( TYPE_STR, LVL_STR, FIXED_SPEC );
```

**Bloc à insérer après l'ancre**

```ada
    CONTROLE_DERIVE_INTERVALLE( TYPE_DECL, FIXED_SPEC, TYPE_STR );					--| lot 92 (c34011b)
```

### CODE_FLOAT_DECL : compatibilité du dérivé

**Ancre**

```ada
      PUT_LINE( tab & "SQ" & tab & LVL_STR & ", LST" );

      EMIT_FLOAT_MODEL_INFO( LVL_STR, FLOAT_SPEC );						-- DIGITS .. BASE_MANTISSA
    end;

    PUT_LINE( "end namespace" );
```

**Bloc à insérer après l'ancre**

```ada
    CONTROLE_DERIVE_INTERVALLE( TYPE_DECL, FLOAT_SPEC, TYPE_STR );					--| lot 92 (c34011b)
```

### CONTROLE_ACCES_TABLEAU (nouveau)

**Ancre**

```ada
    then
      EXPRESSIONS.ELABORER_DISCRIMINANTS( RAW_DESIG_TYPE );
    end if;
    PUT_LINE( "end namespace" );

  end	CODE_ACCESS_DECL;
```

**Bloc à insérer après l'ancre**

```ada


			----------------------
  procedure		CONTROLE_ACCES_TABLEAU	( T :TREE )
  is			----------------------
	--| Lot 92 (LRM 3.3.2, 3.6.1) : TYPE T IS NEW ACC (L .. R), SUBTYPE S IS ACC (L .. R) --
	--| la contrainte d'indice du designe ANONYME est compatible avec les sous-types
	--| d'indice : bornes relues dans le patron du designe s'il est elabore (lot 82),
	--| sinon evaluees (CONTROLER_INDICES_TABLEAU, via CONTROLER_COMPATIBILITE).
    DES	: TREE;
  begin
    if  T.TY /= DN_CONSTRAINED_ACCESS  then
      return;
    end if;
    DES := D( SM_DESIG_TYPE, T );
    if  FULL_TYPE_VIEW( DES ).TY /= DN_CONSTRAINED_ARRAY
      or else  ( D( XD_SOURCE_NAME, DES ).TY = DN_SUBTYPE_ID
	       and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, DES ) ) = DES )
    then
      return;
    end if;
    if  SUFFIXE_PORTEUR( DES ) = "__desig"  then						--| patron du designe deja elabore
      declare										--| (lot 82) : ses bornes, pas une
        LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );					--| seconde evaluation (anon1)
        PATRON	:constant STRING	:= TYPE_INFO_STR( DES );
        BASE_IDX	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( DES ) ) ) ) );
        IDX_B	: TREE;
        K	: NATURAL		:= 0;
      begin
        if  not CODI.CHECKS_ENABLED  then
	return;
        end if;
        while  not IS_EMPTY( BASE_IDX )  loop
	POP( BASE_IDX, IDX_B );
	K := K + 1;
	if  IDX_B.TY = DN_INDEX
	  and then  DI( CD_IMPL_SIZE, FULL_TYPE_VIEW( D( SM_BASE_TYPE,
			FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX_B ) ) ) ) ) <= 32
	then
	  IDX_B := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX_B ) );
	  CODE_COMPATIBILITE_BORNES( IDX_B, IDX_B, "LD",
			LVL & ", " & PATRON & "._FST_" & IMAGE( K ), LVL & ", " & PATRON & "._LST_" & IMAGE( K ) );
	end if;
        end loop;
      end;
    else
      DECLARATIONS.CONTROLER_COMPATIBILITE( T );
    end if;
  end	CONTROLE_ACCES_TABLEAU;
	----------------------
```

### CODE_SUBTYPE_DECL : SUBTYPE S IS ACC (L .. R)

**Ancre**

```ada
		    and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, DES ) ) = DES )
        then
	EXPRESSIONS.ELABORER_DISCRIMINANTS( DES );					-- designe ANONYME seulement
        end if;
      end;
      PUT_LINE( "end namespace" );
```

**Bloc à insérer après l'ancre**

```ada
      CONTROLE_ACCES_TABLEAU( TYPE_SPEC );								--| lot 92 : ACC (L .. R) (c34011b)
```


## `expander-expressions-agregats-code_array_aggregate.adb`

### PRE_EVALUER : aussi dans un composant multidimensionnel

**Ancre**

```ada
	      PUT_LINE( tab & "SD  " & LVL_STR & ", " & PRE_NOM( NB_PRE, IS_LAST => FALSE ) );
	      PUT_LINE( tab & "SD  " & LVL_STR & ", " & PRE_NOM( NB_PRE, IS_LAST => TRUE ) );
	    end if;
	  end if;
	end loop;
        end if;
```

**Bloc à remplacer**

```ada
        if  DEPTH < NB_MULTI  and then  SUB.TY = DN_AGGREGATE  then
```

**Bloc à insérer à la place**

```ada
        if  ( DEPTH < NB_MULTI  or else  ( DEPTH > NB_MULTI  and then  DEPTH < NB_DIMS ) )		--| lot 92 : aussi dans un composant
	and then  SUB.TY = DN_AGGREGATE								--| multidimensionnel (pas a travers
        then												--| la frontiere NB_MULTI)
```

### EMIT_ONE_COMP_NU : paramètre PARENTH ; CONTROLE_SOUS_AGREGAT, en-tête

**Ancre**

```ada

			-----------------
    procedure		EMIT_AGG_AT_DEPTH	( AGG :TREE; DEPTH :NATURAL );
			-----------------

			----------------
```

**Bloc à remplacer**

```ada
    procedure		EMIT_ONE_COMP_NU	( COMP :TREE; DEPTH :NATURAL )
    is			-------------

		----------------------
      procedure	CONTROLE_SOUS_AGREGAT	( C_TYPE :TREE )
      is		----------------------
	--| Lot 52 (LRM 4.3, 4.3.2) : agregat composant d'un tableau de tableaux dont le
	--| sous-type composant est CONTRAINT (une dimension, bornes statiques) : pas de
	--| glissement pour une expression de composant -- ses bornes (choix nommes sans
	--| others : min .. max ; positionnel : nombre de composants) doivent etre celles
	--| du sous-type, sinon CONSTRAINT_ERROR (c43213a).  Tout statique, sinon rien.
	CT	: TREE		:= FULL_TYPE_VIEW( C_TYPE );
	IDX_S	: SEQ_TYPE;
	IDX	: TREE;
	RNG	: TREE;
	SEQ	: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, COMP ) );
	ASSOC	: TREE;
	CS	: SEQ_TYPE;
	CH	: TREE;
	FST, LST	: INTEGER		:= 0;
	MIN, MAX	: INTEGER		:= 0;
	CLO, CHI	: INTEGER;
	OK	: BOOLEAN;
	NB_POS	: NATURAL		:= 0;
	NB_NOM	: NATURAL		:= 0;
```

**Bloc à insérer à la place**

```ada
    procedure		EMIT_ONE_COMP_NU	( COMP :TREE; DEPTH :NATURAL;  PARENTH :BOOLEAN := FALSE )	--| lot 92 : PARENTH,
    is			-------------

		----------------------
      procedure	CONTROLE_SOUS_AGREGAT	( C_TYPE :TREE;  AGG :TREE;  PARENTH :BOOLEAN := FALSE;
					  VARS_DIM :NATURAL := 0 )
      is		----------------------
	--| Lot 52 (LRM 4.3, 4.3.2) : agregat composant d'un tableau de tableaux dont le
	--| sous-type composant est CONTRAINT (une dimension) : pas de glissement pour une
	--| expression de composant -- ses bornes (choix nommes sans others : min .. max ;
	--| positionnel : nombre de composants) doivent etre celles du sous-type, sinon
	--| CONSTRAINT_ERROR (c43213a).  Choix statiques seulement.
	--| Lot 92 (c43004b/c) : bornes du sous-type DYNAMIQUES -- controle a l'execution,
	--| lues dans _FST/_LST_<VARS_DIM> (agregat aplati) ou reevaluees ; agregat
	--| positionnel PARENTHESE (PARENTH, hors contexte 4.3.2 c) : borne basse = 'FIRST du
	--| sous-type d'indice, la contrainte n'est pas applicable.
	CT	: TREE		:= FULL_TYPE_VIEW( C_TYPE );
	IDX_S	: SEQ_TYPE;
	IDX	: TREE;
	RNG	: TREE;
	SEQ	: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
	ASSOC	: TREE;
	CS	: SEQ_TYPE;
	CH	: TREE;
	FST, LST	: INTEGER		:= 0;
	MIN, MAX	: INTEGER		:= 0;
	CLO, CHI	: INTEGER;
	OK	: BOOLEAN;
	STATIQUE	: BOOLEAN		:= TRUE;
	NB_POS	: NATURAL		:= 0;
	NB_NOM	: NATURAL		:= 0;
	BAS	: INTEGER		:= 0;
```

### CONTROLE_SOUS_AGREGAT : BORNE_DYN

**Ancre**

```ada
	  end if;
	  SV := D( SM_VALUE, E );
	  if  SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL  then
	    V := DI( SM_VALUE, E );  LU := TRUE;
	  end if;
	end	VALEUR;
```

**Bloc à insérer après l'ancre**

```ada

	procedure	BORNE_DYN	( IS_LAST :BOOLEAN;  ATTENDU :INTEGER )
	is									--| lot 92 : borne du sous-type /= ATTENDU
	begin									--| -> CONSTRAINT_ERROR
	  if  VARS_DIM > 0  then
	    if  IS_LAST  then
	      PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( VARS_DIM ) );
	    else
	      PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( VARS_DIM ) );
	    end if;
	  else
	    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => IS_LAST );
	  end if;
	  PUT_LINE( tab & "LI" & tab & IMAGE( ATTENDU ) );
	  PUT_LINE( tab & "CNE" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	end	BORNE_DYN;
```

### CONTROLE_SOUS_AGREGAT : bornes du sous-type dynamiques

**Ancre**

```ada
	end if;
	RNG := D( SM_RANGE, FULL_TYPE_VIEW( IDX ) );
	if  RNG = TREE_VOID  or else  RNG = TREE_NIL  or else  RNG.TY /= DN_RANGE  then
	  return;
	end if;
	VALEUR( D( AS_EXP1, RNG ), FST, OK );
```

**Bloc à remplacer**

```ada
	if  not OK  then  return;  end if;
	VALEUR( D( AS_EXP2, RNG ), LST, OK );
	if  not OK  or else  LST < FST  then  return;  end if;
```

**Bloc à insérer à la place**

```ada
	if  OK  then
	  VALEUR( D( AS_EXP2, RNG ), LST, OK );
	end if;
	if  not OK  then
	  STATIQUE := FALSE;
	elsif  LST < FST  then
	  return;
	end if;
```

### CONTROLE_SOUS_AGREGAT : positionnel parenthésé, contrôle à l'exécution

**Ancre**

```ada
	      NB_NOM := NB_NOM + 1;
	    end loop;
	  else
	    NB_POS := NB_POS + 1;
	  end if;
	end loop;
```

**Bloc à remplacer**

```ada
	if  ( NB_NOM > 0  and then  NB_POS = 0  and then  ( MIN /= FST  or else  MAX /= LST ) )
	  or else  ( NB_POS > 0  and then  NB_NOM = 0  and then  NB_POS /= LST - FST + 1 )
	then
	  PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );					-- bornes /= celles du sous-type
	end if;
      end	CONTROLE_SOUS_AGREGAT;
	---------------------

    begin
      if  COMP.TY = DN_AGGREGATE  then
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );

        if  DEPTH < NB_DIMS  then
	if  DEPTH = NB_MULTI  then								--| lot 52 : dimension suivante = celle
	  CONTROLE_SOUS_AGREGAT( D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) ) );	--| du composant (tableau de tableaux)
	end if;
	EMIT_AGG_AT_DEPTH( COMP, DEPTH + 1 );
        else
	CONTROLE_SOUS_AGREGAT( COMP_TYPE );							--| lot 52
```

**Bloc à insérer à la place**

```ada
	if  PARENTH  and then  NB_POS > 0  and then  NB_NOM = 0  then				--| lot 92 : bornes S'FIRST ..
	  declare										--| S'FIRST + n - 1, S sous-type
	    BI	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, CT ) ) ) );	--| d'indice de la base
	    B	: TREE;
	    BR	: TREE;
	  begin
	    if  IS_EMPTY( BI )  then  return;  end if;
	    POP( BI, B );
	    BR := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, B ) ) );
	    if  BR = TREE_VOID  or else  BR = TREE_NIL  or else  BR.TY /= DN_RANGE  then  return;  end if;
	    VALEUR( D( AS_EXP1, BR ), BAS, OK );
	    if  not OK  then								--| S'FIRST dynamique (c43004b, 10) :
	      for  IS_LAST in BOOLEAN  loop						--| FST = S'FIRST, LST = S'FIRST + n - 1
	        if  STATIQUE  then
		if  IS_LAST  then  PUT_LINE( tab & "LI" & tab & IMAGE( LST ) );
		else  PUT_LINE( tab & "LI" & tab & IMAGE( FST ) );  end if;
	        elsif  VARS_DIM > 0  then
		if  IS_LAST  then  PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( VARS_DIM ) );
		else  PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( VARS_DIM ) );  end if;
	        else
		CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => IS_LAST );
	        end if;
	        CODE_DISCRETE_RANGE_BOUND( BR, IS_LAST => FALSE );
	        if  IS_LAST  then
		PUT_LINE( tab & "LI" & tab & IMAGE( NB_POS - 1 ) );
		PUT_LINE( tab & "ADD" );
	        end if;
	        PUT_LINE( tab & "CNE" );
	        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      end loop;
	      return;
	    end if;
	  end;
	  MIN := BAS;
	  MAX := BAS + NB_POS - 1;
	  NB_NOM := NB_POS;
	  NB_POS := 0;
	end if;
	if  STATIQUE  then
	  if  ( NB_NOM > 0  and then  NB_POS = 0  and then  ( MIN /= FST  or else  MAX /= LST ) )
	    or else  ( NB_POS > 0  and then  NB_NOM = 0  and then  NB_POS /= LST - FST + 1 )
	  then
	    PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );				-- bornes /= celles du sous-type
	  end if;
	elsif  NB_NOM > 0  and then  NB_POS = 0  then
	  BORNE_DYN( FALSE, MIN );
	  BORNE_DYN( TRUE, MAX );
	elsif  NB_POS > 0  and then  NB_NOM = 0  then						-- longueur : LST - FST + 1
	  if  VARS_DIM > 0  then
	    PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( VARS_DIM ) );
	    PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( VARS_DIM ) );
	  else
	    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
	    CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
	  end if;
	  PUT_LINE( tab & "SUB" );
	  PUT_LINE( tab & "INC" );
	  PUT_LINE( tab & "LI" & tab & IMAGE( NB_POS ) );
	  PUT_LINE( tab & "CNE" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	end if;
      end	CONTROLE_SOUS_AGREGAT;
	---------------------

    begin
      if  COMP.TY = DN_AGGREGATE  then
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );

        if  DEPTH < NB_DIMS  then
	if  DEPTH = NB_MULTI  then								--| lot 52 : dimension suivante = celle
	  CONTROLE_SOUS_AGREGAT( D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) ),	--| du composant (tableau de tableaux)
			   COMP, PARENTH => PARENTH, VARS_DIM => DEPTH + 1 );
	end if;
	if  DEPTH = NB_MULTI  and then  DEPTH + 1 < NB_DIMS  then					--| lot 92 (LRM 4.3.2, c43208b) : composant
	  PRE_EVALUER( COMP, DEPTH + 1 );							--| agregat multidimensionnel -- ses choix
	end if;											--| evalues une fois par composant
	EMIT_AGG_AT_DEPTH( COMP, DEPTH + 1 );
        else
	CONTROLE_SOUS_AGREGAT( COMP_TYPE, COMP, PARENTH => PARENTH );							--| lot 52
```

### EMIT_ONE_COMP : transmet PARENTH

**Ancre**

```ada
    procedure		EMIT_ONE_COMP	( COMP :TREE; DEPTH :NATURAL )
    is			-------------
	--| Lot 80 : composant ((sous-agregat)) entre parentheses (c43004b, c74302b) : le sous-agregat
	--| lui-meme, ecrit en place comme un sous-agregat nu ; par CODE_EXP, il n'avait ni type de
	--| contexte ni destination.  Les autres composants parentheses sont inchanges.
    begin
```

**Bloc à remplacer**

```ada
      EMIT_ONE_COMP_NU( CODI.AGREGAT_NU( COMP ), DEPTH );
```

**Bloc à insérer à la place**

```ada
      EMIT_ONE_COMP_NU( CODI.AGREGAT_NU( COMP ), DEPTH,
		    PARENTH => COMP.TY = DN_PARENTHESIZED );						--| lot 92 : bornes propres (c43004b)
```

### CONTROLE_DIMS_NULLES (nouveau)

**Ancre**

```ada
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( FIN & ':' );
    end	EMIT_CHECK_INDICE;
	-----------------

```

**Bloc à insérer après l'ancre**

```ada
			---------------------
    procedure		CONTROLE_DIMS_NULLES
    is			---------------------
      -- Lot 92 (LRM 4.3.2, c43206a C1) : agregat multidimensionnel dont la PREMIERE
      -- dimension peut etre nulle -- les sous-agregats ne sont alors jamais parcourus,
      -- et leurs choix jamais compares au sous-type d'indice (EMIT_CHECK_INDICE).  Les
      -- bornes _FST_K .. _LST_K (K >= 2) d'un intervalle NON NUL appartiennent au sous-type
      -- d'indice K, sinon CONSTRAINT_ERROR.  Premiere dimension statique non nulle : rien.
      V1, V2	: INTEGER;
      OK1, OK2	: BOOLEAN;

      procedure	VALEUR	( E :TREE;  V :out INTEGER;  LU :out BOOLEAN )
      is
        SV	: TREE;
      begin
        V := 0;  LU := FALSE;
        if  E = TREE_VOID  or else  E = TREE_NIL  or else  E.TY not in CLASS_EXP  then
	return;
        end if;
        SV := D( SM_VALUE, E );
        if  SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL  then
	V := DI( SM_VALUE, E );  LU := TRUE;
        end if;
      end	VALEUR;

    begin
      if  NB_MULTI < 2  or else  not CODI.CHECKS_ENABLED  then
        return;
      end if;
      VALEUR( DIM_TBL( 1 ).FST_EXP, V1, OK1 );
      VALEUR( DIM_TBL( 1 ).LST_EXP, V2, OK2 );
      if  OK1  and then  OK2  and then  V1 <= V2  then
        return;
      end if;
      for  K  in  2 .. NB_MULTI  loop
        declare
	FIN	: constant STRING	:= NEW_LABEL;
        begin
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( K ) );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( K ) );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT  " & FIN );							-- intervalle nul
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( K ) );
	BORNE_INDICE( K, IS_LAST => FALSE );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( K ) );
	BORNE_INDICE( K, IS_LAST => TRUE );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( FIN & ':' );
        end;
      end loop;
    end	CONTROLE_DIMS_NULLES;
	---------------------

```

### CONTROLE_APPARTENANCE : drapeau OTH

**Ancre**

```ada
      NB	: NATURAL;
      CONTROLABLE	: BOOLEAN;
      STATIQUE	: BOOLEAN;
      LO, HI	: INTEGER;
      CLO, CHI	: INTEGER;
      OK	: BOOLEAN;
```

**Bloc à remplacer**

```ada
    begin
      PRE_EVALUER( AGGREGATE, 1 );
      for  K  in  1 .. NB_MULTI  loop
        exit when  A = TREE_VOID  or else  A.TY /= DN_AGGREGATE;
        SEQ := LIST( D( SM_NORMALIZED_COMP_S, A ) );
        NB := 0;  CONTROLABLE := TRUE;  STATIQUE := TRUE;  LO := 0;  HI := 0;  UNIQUE := TREE_VOID;
        while  not IS_EMPTY( SEQ )  loop
	POP( SEQ, ASSOC );
	if  ASSOC.TY /= DN_NAMED  then
	  CONTROLABLE := FALSE;
	else
	  CS := LIST( D( AS_CHOICE_S, ASSOC ) );
	  while  not IS_EMPTY( CS )  loop
	    POP( CS, CH );
	    if  CH.TY = DN_CHOICE_OTHERS  then
	      CONTROLABLE := FALSE;
```

**Bloc à insérer à la place**

```ada
      OTH	: BOOLEAN;
    begin
      PRE_EVALUER( AGGREGATE, 1 );
      for  K  in  1 .. NB_MULTI  loop
        exit when  A = TREE_VOID  or else  A.TY /= DN_AGGREGATE;
        SEQ := LIST( D( SM_NORMALIZED_COMP_S, A ) );
        NB := 0;  OTH := FALSE;  CONTROLABLE := TRUE;  STATIQUE := TRUE;  LO := 0;  HI := 0;  UNIQUE := TREE_VOID;
        while  not IS_EMPTY( SEQ )  loop
	POP( SEQ, ASSOC );
	if  ASSOC.TY /= DN_NAMED  then
	  CONTROLABLE := FALSE;
	else
	  CS := LIST( D( AS_CHOICE_S, ASSOC ) );
	  while  not IS_EMPTY( CS )  loop
	    POP( CS, CH );
	    if  CH.TY = DN_CHOICE_OTHERS  then
	      CONTROLABLE := FALSE;
	      OTH := TRUE;
```

### CONTROLE_APPARTENANCE : composant ((positionnel)) d'un record

**Ancre**

```ada
	        if  NB = 1  or else  CHI > HI  then  HI := CHI;  end if;
	      end if;
	    end if;
	  end loop;
	end if;
        end loop;
```

**Bloc à remplacer**

```ada
        if  CONTROLABLE  and then  NB = 1  then
```

**Bloc à insérer à la place**

```ada
        if  K = 1  and then  CONTEXTE.PARENTHESE  and then  NB = 0  and then  not IS_EMPTY( LIST( D( SM_NORMALIZED_COMP_S, A ) ) )
	and then  not OTH
        then										--| lot 92 (LRM 4.3.2) : ((positionnel))
	declare									--| -- borne basse = S'FIRST, S sous-type
	  BI	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) ) );	--| d'indice (c43004b, 4)
	  B	: TREE;
	  BR	: TREE;
	begin
	  if  not IS_EMPTY( BI )  then
	    POP( BI, B );
	    BR := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, B ) ) );
	    if  BR /= TREE_VOID  and then  BR /= TREE_NIL  and then  BR.TY = DN_RANGE  then
	      CODE_DISCRETE_RANGE_BOUND( BR, IS_LAST => FALSE );
	      PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( K ) );
	      PUT_LINE( tab & "CNE" );
	      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	    end if;
	  end if;
	end;
        elsif  CONTROLABLE  and then  NB = 1  then
```

### CODE_ARRAY_AGGREGATE : appel de CONTROLE_DIMS_NULLES

**Ancre**

```ada
    if  COMP_BYTES = 0  then
      COMP_BYTES := 1;
    end if;

    DECLARE_TEMPORARIES;
    COMPUTE_DYNAMIC_DIMS;
```

**Bloc à insérer après l'ancre**

```ada
    CONTROLE_DIMS_NULLES;										--| lot 92 (c43206a)
```


## `expander-expressions-agregats-code_array_aggregate_operand.adb`

### CODE_INDEX_SUBTYPE_LAST (nouveau)

**Ancre**

```ada
	        CODE_DISCRETE_RANGE_BOUND( IDX_RANGE, IS_LAST => FALSE );
	      end if;

	    end	CODE_INDEX_SUBTYPE_FIRST;
		------------------------

```

**Bloc à insérer après l'ancre**

```ada
		------------------------
	    procedure	CODE_INDEX_SUBTYPE_LAST
	    is		------------------------
	      -- Lot 92 : S'LAST, comme CODE_INDEX_SUBTYPE_FIRST (c43215a/b).
	      BASE_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, CONTEXT_TYPE ) );
	      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, BASE_TYPE ) );				-- DN_ARRAY : sm_index_s (diana.idl)
	      IDX_TYPE	: TREE;
	      IDX_RANGE	: TREE;
	      FST		: TREE;
	    begin
	      POP( IDX_S, IDX_TYPE );
	      if  IDX_TYPE.TY = DN_INDEX  then							-- idiome ADD_INDEX_DIMENSION
	        IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
	      end if;
	      IDX_RANGE := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );

	      if  IDX_RANGE.TY = DN_RANGE  then
	        FST := D( AS_EXP2, IDX_RANGE );
	        if  FST.TY = DN_ENUMERATION_ID  or else  FST.TY = DN_CHARACTER_ID  then
		PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, FST ) ) );
	        else
		CODE_EXP( FST );
	        end if;
	      else
	        CODE_DISCRETE_RANGE_BOUND( IDX_RANGE, IS_LAST => TRUE );
	      end if;

	    end	CODE_INDEX_SUBTYPE_LAST;
		------------------------

```

### Positionnel hors contexte : S'FIRST + N - 1 <= S'LAST

**Ancre**

```ada
	      end if;
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( NB_POSITIONNELS - 1 ) );
	      PUT_LINE( tab & "ADD" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
```

**Bloc à insérer après l'ancre**

```ada
	      if  not BORNES_DU_CONTEXTE  and then  CODI.CHECKS_ENABLED  then			--| lot 92 (LRM 4.3.2, c43215a/b) :
	        PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._LST_1" );			--| S'FIRST + N - 1 <= S'LAST
	        CODE_INDEX_SUBTYPE_LAST;
	        PUT_LINE( tab & "CGT" );
	        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      end if;
```


## `expander-expressions-agregats.adb`

### CONTEXTE_AGREGAT : champ PARENTHESE

**Ancre**

```ada
    DESC_LEN		: NATURAL;
    APPARTENANCE		: BOOLEAN;
    INFO_VAR		: STRING( 1 .. 64 );
    INFO_LEN		: NATURAL;
    INFO_CTX		: BOOLEAN;
    CHOIX		: TABLE_CHOIX;
```

**Bloc à remplacer**

```ada
  end record;

			-------------
  function		SANS_CONTEXTE		return CONTEXTE_AGREGAT
  is			-------------
    C		: CONTEXTE_AGREGAT;
  begin
    C.DESC_LEN := 0;
    C.APPARTENANCE := FALSE;
    C.INFO_LEN := 0;
    C.INFO_CTX := FALSE;
```

**Bloc à insérer à la place**

```ada
    PARENTHESE		: BOOLEAN;								--| lot 92 : ((agregat)) (LRM 4.3.2)
  end record;

			-------------
  function		SANS_CONTEXTE		return CONTEXTE_AGREGAT
  is			-------------
    C		: CONTEXTE_AGREGAT;
  begin
    C.DESC_LEN := 0;
    C.APPARTENANCE := FALSE;
    C.INFO_LEN := 0;
    C.INFO_CTX := FALSE;
    C.PARENTHESE := FALSE;
```

### EMIT_ONE_COMPONENT_NU : paramètre PARENTH

**Ancre**

```ada
	DISCR_CNT		: NATURAL		:= 0;
	COMP_EXP		: TREE;
	EST_DYN		: BOOLEAN		:= CODI.EST_RECORD_DYNAMIQUE( EFFECTIVE_TYPE );			--| option B : destination a descripteurs
	REC_VAR		:constant STRING	:= "__RECAGG" & NEW_LABEL;					--| @record de destination (si EST_DYN)

			------------------
```

**Bloc à remplacer**

```ada
	procedure		EMIT_ONE_COMPONENT_NU  ( COMP_ID : TREE; COMP_EXP : TREE )
```

**Bloc à insérer à la place**

```ada
	procedure		EMIT_ONE_COMPONENT_NU  ( COMP_ID : TREE; COMP_EXP : TREE;  PARENTH :BOOLEAN := FALSE )	--| lot 92 : PARENTH
```

### Composant dynamique : contexte PARENTHESE

**Ancre**

```ada
	        declare
		C	: CONTEXTE_AGREGAT	:= SANS_CONTEXTE;
	        begin
		C.DESC_VAR( 1 .. DAG'LENGTH ) := DAG;
		C.DESC_LEN := DAG'LENGTH;
		C.APPARTENANCE := TRUE;								--| lot 55 (LRM 4.3.1)
```

**Bloc à insérer après l'ancre**

```ada
		C.PARENTHESE := PARENTH;							--| lot 92 (c43004b, 4)
```

### Composant de sous-type contraint d'un privé : vue complète de la base

**Ancre**

```ada
	    return;
	  end if;

	  COMP_TYPE := CODI.VUE_COMPLETE( COMP_TYPE );

	  if  COMP_TYPE.TY = DN_CONSTRAINED_RECORD  then
```

**Bloc à remplacer**

```ada
	    COMP_TYPE := D( SM_BASE_TYPE, COMP_TYPE );
	  end if;

	  PUT_LINE( tab & "DUP" );
	  PUT( tab & "LVA" & tab & ", " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );

	  if  COMP_EXP.TY = DN_AGGREGATE  then
```

**Bloc à insérer à la place**

```ada
	    COMP_TYPE := CODI.VUE_COMPLETE( D( SM_BASE_TYPE, COMP_TYPE ) );					--| lot 92 : P.PRIV (0), base privee
	  end if;											--| (c43004c, 7)

	  PUT_LINE( tab & "DUP" );
	  PUT( tab & "LVA" & tab & ", " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );

	  if  COMP_EXP.TY = DN_AGGREGATE  then
	    if  PARENTH  and then  FULL_TYPE_VIEW( COMP_TYPE ).TY = DN_CONSTRAINED_ARRAY  and then  CODI.CHECKS_ENABLED  then
	      declare										--| lot 92 (LRM 4.3.2) : composant
	        SEQ	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, COMP_EXP ) );		--| ((positionnel)) -- borne basse
	        ASSOC	: TREE;									--| S'FIRST du sous-type d'indice,
	        POSIT	: BOOLEAN	:= not IS_EMPTY( SEQ );						--| celle du composant sinon
	        CT	: TREE		:= FULL_TYPE_VIEW( COMP_TYPE );					--| CONSTRAINT_ERROR (c43205f, F2)
	        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, CT ) );
	        BI	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, CT ) ) ) );
	        IDX, B, RNG, BR	: TREE;
	      begin
	        while  not IS_EMPTY( SEQ )  loop
		POP( SEQ, ASSOC );
		if  ASSOC.TY = DN_NAMED  then  POSIT := FALSE;  end if;
	        end loop;
	        if  POSIT  and then  not IS_EMPTY( IDX_S )  and then  not IS_EMPTY( BI )  then
		POP( IDX_S, IDX );
		POP( BI, B );
		RNG := D( SM_RANGE, FULL_TYPE_VIEW( IDX ) );
		BR  := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, B ) ) );
		if  IS_EMPTY( IDX_S )  and then  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE
		  and then  BR /= TREE_VOID  and then  BR.TY = DN_RANGE
		then
		  CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
		  CODE_DISCRETE_RANGE_BOUND( BR, IS_LAST => FALSE );
		  PUT_LINE( tab & "CNE" );
		  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
		end if;
	        end if;
	      end;
	    end if;
```

### Composant tableau statique : ((positionnel)), littéral chaîne à nom unique

**Ancre**

```ada
	    begin
	      if  SIZ_BITS = 0  then
		PUT_LINE( "; CODE_AGGREGATE record : composant tableau de taille dynamique non gere" );
		raise PROGRAM_ERROR;								-- n 96 : bruyant, on completera au premier client
	      end if;
	      PUT_LINE( tab & "LI" & tab & IMAGE( SIZ_BITS / 8 ) );
```

**Bloc à remplacer**

```ada
	      CODE_EXP( COMP_EXP );									-- valeur tableau : adresse des data
```

**Bloc à insérer à la place**

```ada
	      if  COMP_EXP.TY = DN_STRING_LITERAL  then							--| lot 92 : nom UNIQUE -- P | R => "ABC"
	        CODE_DOUBLET_LITTERAL( COMP_EXP, "STRCMP_" & NEW_LABEL );				--| code deux fois le meme arbre
	      else											--| (c43106a, symbole duplique)
	        CODE_EXP( COMP_EXP );									-- valeur tableau : adresse des data
	      end if;
```

### EMIT_ONE_COMPONENT : transmet PARENTH

**Ancre**

```ada
			------------------
	procedure		EMIT_ONE_COMPONENT  ( COMP_ID : TREE; COMP_EXP : TREE )
	is		------------------
		--| Lot 80 : composant ((sous-agregat)) entre parentheses (c43004b) : le sous-agregat
		--| lui-meme, comme un composant agregat nu (type de contexte, destination).
	begin
```

**Bloc à remplacer**

```ada
	  EMIT_ONE_COMPONENT_NU( COMP_ID, CODI.AGREGAT_NU( COMP_EXP ) );
```

**Bloc à insérer à la place**

```ada
	  EMIT_ONE_COMPONENT_NU( COMP_ID, CODI.AGREGAT_NU( COMP_EXP ), PARENTH => COMP_EXP.TY = DN_PARENTHESIZED );
```


## `expander-expressions-attributs.adb`

### Déclarations anticipées (FORE_DYNAMIQUE, MANTISSE_DYNAMIQUE)

**Ancre**

```ada
      end loop;
      return N + 1;

    end	FIXED_FORE;
	----------

```

**Bloc à insérer après l'ancre**

```ada
    procedure	CODE_SCALAR_SUBTYPE_FIRST_LAST	( SUBTYPE_ID :TREE; TYPE_SPEC  :TREE; IS_LAST :BOOLEAN );
    procedure	FORE_DYNAMIQUE		( DEFN, SPEC :TREE );					--| lot 92
    procedure	MANTISSE_DYNAMIQUE	( DEFN, SPEC :TREE;  LARGE :BOOLEAN;  FAIT :out BOOLEAN );		--| lot 92

```

### CODE_FOLDED_ATTRIBUTE : 'FORE à bornes dynamiques

**Ancre**

```ada
	  end if;
	  if  SPEC.TY = DN_FIXED  then
	    if  CHN_ATTR( 1 ) = 'A'  then							-- AFT
	      PUT_LINE( tab & "LI" & tab & IMAGE( FIXED_AFT( SPEC ) ) );
	      return;
	    elsif  CHN_ATTR( 1 ) = 'F'  and then  CHN_ATTR( 2 ) = 'O'  then			-- FORE
```

**Bloc à remplacer**

```ada
	      PUT_LINE( tab & "LI" & tab & IMAGE( FIXED_FORE( SPEC ) ) );
```

**Bloc à insérer à la place**

```ada
	      if  PREFIX_HAS_BASE  then								--| lot 92 : T'BASE'FORE
	        SPEC := D( SM_BASE_TYPE, SPEC );
	      end if;
	      if  CODI.VALEUR_OU_VIDE( D( AS_EXP1, D( SM_RANGE, SPEC ) ) ) /= TREE_VOID
	        and then  CODI.VALEUR_OU_VIDE( D( AS_EXP2, D( SM_RANGE, SPEC ) ) ) /= TREE_VOID
	      then
	        PUT_LINE( tab & "LI" & tab & IMAGE( FIXED_FORE( SPEC ) ) );
	      else
	        FORE_DYNAMIQUE( DEFN, SPEC );							--| lot 92 : bornes dynamiques (c34004a)
	      end if;
```

### CODE_FOLDED_ATTRIBUTE : réel plié en flottant, quotient machine

**Ancre**

```ada

      elsif  EXP_TYPE /= TREE_VOID  and then  ( EXP_TYPE.TY = DN_FLOAT  or else  EXP_TYPE.TY = DN_UNIVERSAL_REAL )  then	-- rationnel, contexte FLOTTANT ou universel
	--| lot 45 : contexte universal_real (T'SMALL /= 2.0), code en flottant comme toute
	--| expression universal_real ; levait PROGRAM_ERROR (contexte non traite).
	-- A83041C : FLT := D'DELTA -- l'attribut fixed consomme en flottant.
	-- Meme idiome que CODE_SMALL (rationnel -> LONG_FLOAT -> LIF).
```

**Bloc à remplacer**

```ada
        declare
	NV	: LONG_FLOAT	:= LONG_FLOAT( LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, VAL ) ) ) );
	DV	: LONG_FLOAT	:= LONG_FLOAT( LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, VAL ) ) ) );
	package LF_IO	is new FLOAT_IO( LONG_FLOAT );
        begin
	PUT( tab & "LIF" & tab ); LF_IO.PUT( NV / DV ); NEW_LINE;
```

**Bloc à insérer à la place**

```ada
        declare											--| lot 92 : quotient calcule par la machine
	NV	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, VAL ) ) );	--| (num, den en double, FDIV) -- arrondi
	DV	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, VAL ) ) );	--| correct, et independant de l'image
        begin											--| 15 chiffres de FLOAT_IO, que T2
	PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( NV ) );				--| n'imprime pas comme T1 au-dela
	PUT_LINE( tab & "CVTIF" );								--| (T'BASE'LARGE, c34004a)
	if  DV /= 1  then
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( DV ) );
	  PUT_LINE( tab & "CVTIF" );
	  PUT_LINE( tab & "FDIV" );
	end if;
```

### FIXE_DYNAMIQUE (nouveau)

**Ancre**

```ada
    begin
      return  T /= TREE_VOID  and then  T.TY = DN_FIXED
	and then  D( SM_VALUE, ATTRIBUTE ) /= TREE_VOID;
    end	FIXE_PLIE;
	---------

```

**Bloc à insérer après l'ancre**

```ada

		--------------
    function	FIXE_DYNAMIQUE		return BOOLEAN
    is		--------------							--| lot 92 : prefixe = sous-type fixe nomme,
      DEFN	: TREE	:= DEFN_OU_VIDE( PREFIX_NAME );				--| non plie (bornes dynamiques), hors 'BASE
    begin
      return  not PREFIX_HAS_BASE
	and then  ( DEFN.TY = DN_TYPE_ID  or else  DEFN.TY = DN_SUBTYPE_ID )
	and then  D( SM_TYPE_SPEC, DEFN ).TY = DN_FIXED
	and then  D( SM_VALUE, ATTRIBUTE ) = TREE_VOID;
    end	FIXE_DYNAMIQUE;
	--------------

```

### MAX_ABS_BORNES, MODELE_RAPPORT, MANTISSE_DYNAMIQUE, FORE_DYNAMIQUE (nouveaux)

**Ancre**

```ada
        PUT_LINE( "FST" );
      end if;

    end	CODE_SCALAR_SUBTYPE_FIRST_LAST;
	------------------------------

```

**Bloc à insérer après l'ancre**

```ada

		--------------
    procedure	MAX_ABS_BORNES	( DEFN, SPEC :TREE;  M :STRING )
    is		--------------
	--| Lot 92 : VAR M := max( |FST|, |LST| ) du sous-type DEFN, en smalls d'implementation.
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      L_MAX	:constant STRING	:= LABEL_STR( NEW_LABEL );
      L_FIN	:constant STRING	:= LABEL_STR( NEW_LABEL );
    begin
      PUT_LINE( "VAR " & M & ", Q" );
      CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID => DEFN, TYPE_SPEC => SPEC, IS_LAST => FALSE );
      PUT_LINE( tab & "ABS" );
      PUT_LINE( tab & "SQ" & tab & LVL & ", " & M );
      CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID => DEFN, TYPE_SPEC => SPEC, IS_LAST => TRUE );
      PUT_LINE( tab & "ABS" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LQ" & tab & LVL & ", " & M );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BF" & tab & L_MAX );
      PUT_LINE( tab & "SQ" & tab & LVL & ", " & M );
      PUT_LINE( tab & "BRA" & tab & L_FIN );
      PUT_LINE( L_MAX & ':' );
      PUT_LINE( tab & "DROP" );
      PUT_LINE( L_FIN & ':' );
    end	MAX_ABS_BORNES;
	--------------


		--------------
    procedure	MODELE_RAPPORT	( SPEC :TREE;  R, MSN, MSD :out LONG_INTEGER )
    is		--------------
	--| Lot 92 (LRM 3.5.9) : small des nombres modeles du sous-type SPEC = MSN / MSD (la
	--| plus grande puissance de 2 <= son delta s'il a un delta propre, sinon le small
	--| d'implementation), et R = small modele / small d'implementation.  R = 0 si ce
	--| rapport n'est pas entier ou si les nombres sortent de LONG_INTEGER.
      IMPL	: TREE		:= D( CD_IMPL_SMALL, SPEC );
      ACC	: TREE		:= D( SM_ACCURACY, SPEC );
      B_ACC	: TREE		:= D( SM_ACCURACY, D( SM_BASE_TYPE, SPEC ) );
      I_N, I_D, AN, AD, P	: LONG_INTEGER;
      XN, XD		: LONG_INTEGER	:= 1;

      function  VAL	( N :TREE )	return LONG_INTEGER	is
        S	:constant STRING	:= PRINT_NUM( N );
      begin
        if  S'LENGTH > 18  then  raise CONSTRAINT_ERROR;  end if;
        return  LONG_INTEGER'VALUE( S );
      end	VAL;

    begin
      R := 0;  MSN := 1;  MSD := 1;				--| (Ada 83 : les out ne se relisent pas)
      if  IMPL = TREE_VOID  or else  ACC = TREE_VOID  or else  B_ACC = TREE_VOID  then  return;  end if;
      I_N := VAL( D( XD_NUMER, IMPL ) );  I_D := VAL( D( XD_DENOM, IMPL ) );
      AN  := VAL( D( XD_NUMER, ACC ) );   AD  := VAL( D( XD_DENOM, ACC ) );
      if  PRINT_NUM( D( XD_NUMER, ACC ) ) = PRINT_NUM( D( XD_NUMER, B_ACC ) )
        and then  PRINT_NUM( D( XD_DENOM, ACC ) ) = PRINT_NUM( D( XD_DENOM, B_ACC ) )
      then
        XN := I_N;  XD := I_D;							-- pas de delta propre
      elsif  AN >= AD  then
        P := 1;
        while  2 * P * AD <= AN  loop  P := 2 * P;  end loop;
        XN := P;
      else
        P := 1;
        while  AD > AN * P  loop  P := 2 * P;  end loop;
        XD := P;
      end if;
      MSN := XN;  MSD := XD;
      if  ( XN * I_D ) mod ( XD * I_N ) = 0  then
        R := ( XN * I_D ) / ( XD * I_N );
      end if;
    exception
      when  CONSTRAINT_ERROR | NUMERIC_ERROR =>  R := 0;
    end	MODELE_RAPPORT;
	--------------


		------------------
    procedure	MANTISSE_DYNAMIQUE	( DEFN, SPEC :TREE;  LARGE :BOOLEAN;  FAIT :out BOOLEAN )
    is		------------------
	--| Lot 92 (LRM 3.5.9, 3.5.10) : T'MANTISSA / T'LARGE d'un fixe a bornes dynamiques.
	--| Comme le frontal (GET_FIXED_MANTISSA) : B minimal avec (M - r) / r <= 2**B, soit
	--| M <= r * (2**B + 1), M = max( |FST|, |LST| ) en smalls, r = small modele / small.
	--| LARGE = (2**B - 1) * small modele, en flottant (contexte universal_real).
      R, MSN, MSD	: LONG_INTEGER;
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      M	:constant STRING	:= "MANT_" & LABEL_STR( NEW_LABEL );
      B	:constant STRING	:= M & "_b";
      P	:constant STRING	:= M & "_p";
      L_BCL	:constant STRING	:= LABEL_STR( NEW_LABEL );
      L_SORT	:constant STRING	:= LABEL_STR( NEW_LABEL );
    begin
      MODELE_RAPPORT( SPEC, R, MSN, MSD );
      FAIT := R > 0;
      if  R <= 0  then  return;  end if;
      PUT_LINE( "VAR " & B & ", Q" );
      PUT_LINE( "VAR " & P & ", Q" );
      MAX_ABS_BORNES( DEFN, SPEC, M );
      PUT_LINE( tab & "LI" & tab & "0" );
      PUT_LINE( tab & "SQ" & tab & LVL & ", " & B );
      PUT_LINE( tab & "LI" & tab & "1" );
      PUT_LINE( tab & "SQ" & tab & LVL & ", " & P );
      PUT_LINE( L_BCL & ':' );							-- tant que M > r * (P + 1)
      PUT_LINE( tab & "LQ" & tab & LVL & ", " & M );
      PUT_LINE( tab & "LQ" & tab & LVL & ", " & P );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( R ) );
      PUT_LINE( tab & "MUL" );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BF" & tab & L_SORT );
      PUT_LINE( tab & "LQ" & tab & LVL & ", " & P );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "SQ" & tab & LVL & ", " & P );
      PUT_LINE( tab & "LQ" & tab & LVL & ", " & B );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "SQ" & tab & LVL & ", " & B );
      PUT_LINE( tab & "BRA" & tab & L_BCL );
      PUT_LINE( L_SORT & ':' );
      if  LARGE  then
        PUT_LINE( tab & "LQ" & tab & LVL & ", " & P );
        PUT_LINE( tab & "DEC" );
        PUT_LINE( tab & "CVTIF" );
        PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( MSN ) );
        PUT_LINE( tab & "CVTIF" );
        PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( MSD ) );
        PUT_LINE( tab & "CVTIF" );
        PUT_LINE( tab & "FDIV" );
        PUT_LINE( tab & "FMUL" );
      else
        PUT_LINE( tab & "LQ" & tab & LVL & ", " & B );
      end if;
    end	MANTISSE_DYNAMIQUE;
	------------------


		--------------
    procedure	FORE_DYNAMIQUE	( DEFN, SPEC :TREE )
    is		--------------
	--| Lot 92 (LRM 3.5.10) : T'FORE d'un fixe a bornes dynamiques (TYPE T IS NEW P RANGE
	--| F (..) .. G (..)) -- a l'execution : M = max( |FST|, |LST| ) en smalls, partie
	--| entiere M * num / den du small, puis 1 + nombre de chiffres (au moins 2).
      SMALL	: TREE		:= D( CD_IMPL_SMALL, SPEC );
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      M	:constant STRING	:= "FORE_" & LABEL_STR( NEW_LABEL );
      N	:constant STRING	:= M & "_n";
      L_BCL	:constant STRING	:= LABEL_STR( NEW_LABEL );
      L_SORT	:constant STRING	:= LABEL_STR( NEW_LABEL );
    begin
      PUT_LINE( "VAR " & N & ", Q" );
      MAX_ABS_BORNES( DEFN, SPEC, M );
      PUT_LINE( tab & "LQ" & tab & LVL & ", " & M );					-- partie entiere
      if  PRINT_NUM( D( XD_NUMER, SMALL ) ) /= " 1"  and then  PRINT_NUM( D( XD_NUMER, SMALL ) ) /= "1"  then
        PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, SMALL ) ) );
        PUT_LINE( tab & "MUL" );
      end if;
      PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, SMALL ) ) );
      PUT_LINE( tab & "DIV" );
      PUT_LINE( tab & "SQ" & tab & LVL & ", " & M );
      PUT_LINE( tab & "LI" & tab & "2" );							-- signe + un chiffre
      PUT_LINE( tab & "SQ" & tab & LVL & ", " & N );
      PUT_LINE( L_BCL & ':' );
      PUT_LINE( tab & "LQ" & tab & LVL & ", " & M );
      PUT_LINE( tab & "LI" & tab & "10" );
      PUT_LINE( tab & "CLT" );
      PUT_LINE( tab & "BT" & tab & L_SORT );
      PUT_LINE( tab & "LQ" & tab & LVL & ", " & M );
      PUT_LINE( tab & "LI" & tab & "10" );
      PUT_LINE( tab & "DIV" );
      PUT_LINE( tab & "SQ" & tab & LVL & ", " & M );
      PUT_LINE( tab & "LQ" & tab & LVL & ", " & N );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "SQ" & tab & LVL & ", " & N );
      PUT_LINE( tab & "BRA" & tab & L_BCL );
      PUT_LINE( L_SORT & ':' );
      PUT_LINE( tab & "LQ" & tab & LVL & ", " & N );
    end	FORE_DYNAMIQUE;
	--------------

```

### NORMAL_FIRST_LAST : T'BASE'FIRST / 'LAST d'un flottant

**Ancre**

```ada
				-----------------
				NORMAL_FIRST_LAST:
	  declare
	    TYPE_SPEC	: TREE	:= PREFIX_TYPE_SPEC;
	  begin

```

**Bloc à remplacer**

```ada
	    if  TYPE_SPEC.TY = DN_FLOAT  then
```

**Bloc à insérer à la place**

```ada
	    if  TYPE_SPEC.TY = DN_FLOAT  and then  PREFIX_HAS_BASE  then				--| lot 92 (LRM 3.5.7) : T'BASE'FIRST d'un
	      PUT( tab & "LQ" & tab & "0, STANDARD." );						--| flottant -- bornes du flottant predefini
	      if  MODELE_FLOTTANT( TYPE_SPEC, 'd' ) <= 6  then						--| qui porte la base (FLOAT : 6 chiffres ;
	        PUT( "_FLOAT" );									--| BASE_DIGITS) ; la base anonyme n'a pas
	      else											--| de niveau propre (c34003a/c)
	        PUT( "_LONG_FLOAT" );
	      end if;
	      if  IS_LAST  then
	        PUT_LINE( ".LST" );
	      else
	        PUT_LINE( ".FST" );
	      end if;

	    elsif  TYPE_SPEC.TY = DN_FLOAT  then
```

### TYPE_SIZE : 'SIZE d'un accès

**Ancre**

```ada
        TYPE_NAME		: TREE	:= D( XD_SOURCE_NAME, TYPE_SPEC );
        TYPE_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );

      begin
	TYPE_SPEC := FULL_TYPE_VIEW( TYPE_SPEC );							--| lot 81 : prive, incomplet, derive d'un prive
												--| hors paquetage (c34009a, cd1009v)
```

**Bloc à insérer après l'ancre**

```ada
	if  TYPE_SPEC.TY = DN_ACCESS  or else  TYPE_SPEC.TY = DN_CONSTRAINED_ACCESS  then		--| lot 92 : acces -- 64 bits ; le
	  PUT_LINE( tab & "LI" & tab & "64" );								--| patron d'un derive contraint
	  return;											--| (NEW PARENT (5 .. 7)) n'a pas
	end if;												--| de niveau propre (c34007d)
```

### 'LARGE d'un fixe à bornes dynamiques

**Ancre**

```ada
    when  'I' => CODE_IMAGE;										-- IMAGE

    when  'L' =>
      if  CHN_ATTR( 2 .. 3 ) = "AR"  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'L' );						-- LARGE
        elsif  FIXE_PLIE  then CODE_FOLDED_ATTRIBUTE;							--| lot 47 : FIXED'LARGE plie par le frontal
```

**Bloc à insérer après l'ancre**

```ada
        elsif  FIXE_DYNAMIQUE  then									--| lot 92 : bornes dynamiques (c34004a)
	declare
	  FAIT	: BOOLEAN;
	begin
	  MANTISSE_DYNAMIQUE( DEFN_OU_VIDE( PREFIX_NAME ), D( SM_TYPE_SPEC, DEFN_OU_VIDE( PREFIX_NAME ) ), TRUE, FAIT );
	  if  not FAIT  then  CODE_FLOAT_LARGE;  end if;
	end;
```

### 'MANTISSA d'un fixe à bornes dynamiques

**Ancre**

```ada
      end if;

    when  'M' =>
      if  CHN_ATTR( 3 ) = 'N'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'M' );						-- MANTISSA
        elsif  FIXE_PLIE  then CODE_FOLDED_ATTRIBUTE;							--| lot 47 : FIXED'MANTISSA plie (rendait 53)
```

**Bloc à insérer après l'ancre**

```ada
        elsif  FIXE_DYNAMIQUE  then									--| lot 92 : bornes dynamiques (c34004a)
	declare
	  FAIT	: BOOLEAN;
	begin
	  MANTISSE_DYNAMIQUE( DEFN_OU_VIDE( PREFIX_NAME ), D( SM_TYPE_SPEC, DEFN_OU_VIDE( PREFIX_NAME ) ), FALSE, FAIT );
	  if  not FAIT  then  CODE_FLOAT_MANTISSA;  end if;
	end;
```

### 'SAFE_LARGE, 'SAFE_SMALL d'un fixe : valeur pliée

**Ancre**

```ada
      elsif  CHN_ATTR( 6 ) = 'E'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'e' );						-- SAFE_EMAX
        else CODE_FLOAT_EMAX;
        end if;
      elsif  CHN_ATTR( 6 ) = 'L'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'l' );						-- SAFE_LARGE
```

**Bloc à remplacer**

```ada
        else CODE_FLOAT_LARGE;
        end if;
      elsif  CHN_ATTR( 6 ) = 'S'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 's' );						-- SAFE_SMALL
```

**Bloc à insérer à la place**

```ada
        elsif  FIXE_PLIE  then CODE_FOLDED_ATTRIBUTE;							--| lot 92 : FIXED'SAFE_LARGE plie
        else CODE_FLOAT_LARGE;
        end if;
      elsif  CHN_ATTR( 6 ) = 'S'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 's' );						-- SAFE_SMALL
        elsif  FIXE_PLIE  then CODE_FOLDED_ATTRIBUTE;							--| lot 92 : FIXED'SAFE_SMALL plie
```


## `expander-instructions.adb`

### CONTROLE_BORNES_FORMEL (nouveau, sorti de INVERSE_RECURSE_ON_PARAMETERS)

**Ancre**

```ada
      end if;
      return  VUE_CONTROLE( D( SM_EXP_TYPE, ACT ) );

    end	SOUS_TYPE_ACTUEL;
	----------------

```

**Bloc à insérer après l'ancre**

```ada
			----------------------
    procedure		CONTROLE_BORNES_FORMEL	( FRM_PRM_ID :TREE )
    is			----------------------
	--| Lot 89 (LRM 6.4.1, 3.6.1 ; c64104c, cc1311b) : l'actuel tableau (doublet en pile,
	--| conserve) d'un formel de sous-type CONTRAINT a des bornes EGALES a celles du
	--| formel, controlees avant l'appel, tout mode.  Lot 92 : sorti en procedure, aussi
	--| pour un actuel appel de fonction (c34005u).
      FT	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) );
      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, FT ) );
      IDX	: TREE;
      NDIM	: NATURAL		:= 0;
      K	: NATURAL		:= 0;
      PB	:constant STRING	:= "__PBI" & NEW_LABEL;
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );

      function  OFS ( K :INTEGER;  IS_LAST :BOOLEAN )  return INTEGER  is			-- disposition de l'info (comme
        O	: INTEGER;									-- CODE_COPIE_TABLEAU)
      begin
        if  K = NDIM  then  O := 8;  else  O := 20 + 12 * ( NDIM - 1 - K );  end if;
        if  IS_LAST  then  O := O + 4;  end if;
        return  O;
      end  OFS;

    begin
      if  not CODI.CHECKS_ENABLED  then
        return;
      end if;
      while  not IS_EMPTY( IDX_S )  loop
        POP( IDX_S, IDX );
        NDIM := NDIM + 1;
      end loop;
      PUT_LINE( "VAR " & PB & ", Q" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LA" & tab & "-1, 8" );
      PUT_LINE( tab & "SA" & tab & LVL & ", " & PB );
      IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, FT ) );
      while  not IS_EMPTY( IDX_S )  loop
        POP( IDX_S, IDX );
        K := K + 1;
        for  B in BOOLEAN  loop
	PUT_LINE( tab & "LA" & tab & LVL & ", " & PB );
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS( K, IS_LAST => B ) ) );
	EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => B );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
      end loop;
    end	CONTROLE_BORNES_FORMEL;
	----------------------


```

### Réel statique vers un formel fixe : représentant exact

**Ancre**

```ada
		= CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, D( AS_EXP, ACT_PRM ) ) ) ) )
	and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY in CLASS_SCALAR
        then
	ACT_PRM := D( AS_EXP, ACT_PRM );
        end if;

```

**Bloc à remplacer**

```ada
        if  CODI.EST_SELECTION_DYNAMIQUE( ACT_PRM )  then						--| option B : doublet {donnees, descripteur}
```

**Bloc à insérer à la place**

```ada
        if  FRM_PRM_ID.TY = DN_IN_ID									--| lot 92 (LRM 4.9, 4.6) : reel statique
	and then  EXPRESSIONS.VALEUR_FIXE_STATIQUE( ACT_PRM, D( SM_OBJ_TYPE, FRM_PRM_ID ) ) /= TREE_VOID	--| (nombre nomme R : CONSTANT := 1.0)
        then												--| vers un formel fixe : representant
	EXPRESSIONS.CODE_STATIC_FIXED_VALUE(								--| exact dans le type du formel, pas
	  EXPRESSIONS.VALEUR_FIXE_STATIQUE( ACT_PRM, D( SM_OBJ_TYPE, FRM_PRM_ID ) ),			--| un flottant (c34004a)
	  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ) );

        elsif  CODI.EST_SELECTION_DYNAMIQUE( ACT_PRM )  then						--| option B : doublet {donnees, descripteur}
```

### Objet tableau : appel de CONTROLE_BORNES_FORMEL

**Ancre**

```ada
	if  ACT_PRM.TY = DN_USED_OBJECT_ID								--| lot 89 (LRM 6.4.1) : objet tableau
	  and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_CONSTRAINED_ARRAY	--| actuel d'un formel CONTRAINT :
	  and then  D( SM_EXP_TYPE, ACT_PRM ) /= TREE_VOID
	  and then  ( CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, ACT_PRM ) ).TY = DN_CONSTRAINED_ARRAY
		    or else  CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, ACT_PRM ) ).TY = DN_ARRAY )
	then
```

**Bloc à remplacer**

```ada
	  if  CODI.CHECKS_ENABLED  then							--| tout mode : l'actuel appartient au
	    declare										--| sous-type du formel -- bornes EGALES,
												--| avant l'appel (LRM 6.4.1, 3.6.1 ;
												--| c64104c, cc1311b)
	      FT	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) );
	      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, FT ) );
	      IDX	: TREE;
	      NDIM	: NATURAL		:= 0;
	      K	: NATURAL		:= 0;
	      PB	:constant STRING	:= "__PBI" & NEW_LABEL;
	      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );

	      function  OFS ( K :INTEGER;  IS_LAST :BOOLEAN )  return INTEGER  is		-- disposition de l'info (comme
		O	: INTEGER;								-- CODE_COPIE_TABLEAU)
	      begin
		if  K = NDIM  then  O := 8;  else  O := 20 + 12 * ( NDIM - 1 - K );  end if;
		if  IS_LAST  then  O := O + 4;  end if;
		return  O;
	      end  OFS;

	    begin
	      while  not IS_EMPTY( IDX_S )  loop
		POP( IDX_S, IDX );
		NDIM := NDIM + 1;
	      end loop;
	      PUT_LINE( "VAR " & PB & ", Q" );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "LA" & tab & "-1, 8" );
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & PB );
	      IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, FT ) );
	      while  not IS_EMPTY( IDX_S )  loop
		POP( IDX_S, IDX );
		K := K + 1;
		for  B in BOOLEAN  loop
		  PUT_LINE( tab & "LA" & tab & LVL & ", " & PB );
		  PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS( K, IS_LAST => B ) ) );
		  EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) ), IS_LAST => B );
		  PUT_LINE( tab & "CNE" );
		  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
		end loop;
	      end loop;
	    end;
	  end if;
```

**Bloc à insérer à la place**

```ada
	  CONTROLE_BORNES_FORMEL( FRM_PRM_ID );							--| lot 92 : sorti en procedure
```

### Appel de fonction tableau : CONTROLE_BORNES_FORMEL

**Ancre**

```ada
												--| indarg_test + TARGET_CODE.LEX
												--| ( OPEN( FILES( FTOP ), ... ) ).
	end if;

        else
	EXPRESSIONS.CODE_EXP( ACT_PRM );
```

**Bloc à insérer après l'ancre**

```ada
	if  ACT_PRM.TY = DN_FUNCTION_CALL								--| lot 92 (LRM 6.4.1) : resultat tableau
	  and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_CONSTRAINED_ARRAY	--| d'une fonction, formel CONTRAINT :
	  and then  D( SM_EXP_TYPE, ACT_PRM ) /= TREE_VOID						--| bornes egales (c34005u)
	  and then  ( CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, ACT_PRM ) ).TY = DN_CONSTRAINED_ARRAY
		    or else  CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, ACT_PRM ) ).TY = DN_ARRAY )
	then
	  CONTROLE_BORNES_FORMEL( FRM_PRM_ID );
	end if;
```


## `idl-sem_phase-att_walk.adb`

### SMALL, SAFE_SMALL, SAFE_LARGE d'un fixe à bornes dynamiques : pliés

**Ancre**

```ada
	PREFIX_ERROR := True;
        end if;
      when LARGE | SAFE_LARGE | SAFE_SMALL | SMALL =>
        ATTRIBUTE_SUBTYPE := MAKE (DN_ANY_REAL);
        if PREFIX_ID.TY in CLASS_TYPE_NAME and then GET_BASE_STRUCT (PREFIX_TYPE).TY in CLASS_REAL then
	PREFIX_SUBSTRUCT := GET_SUBSTRUCT (SPEC_DU_PREFIXE);
```

**Bloc à remplacer**

```ada
	if not IS_STATIC_SUBTYPE (PREFIX_SUBSTRUCT) then
```

**Bloc à insérer à la place**

```ada
	if not IS_STATIC_SUBTYPE (PREFIX_SUBSTRUCT)
	  and then (PREFIX_SUBSTRUCT.TY /= DN_FIXED			-- LOT 92 : SMALL, SAFE_SMALL, SAFE_LARGE D'UN FIXE
		  or else WHICH_ATTRIBUTE = LARGE			-- A BORNES DYNAMIQUES NE DEPENDENT QUE DU DELTA
		  or else not IS_STATIC_SUBTYPE (GET_BASE_STRUCT (PREFIX_SUBSTRUCT)))	-- ET DE LA BASE (C34004A) ; LARGE A L'EXECUTION
	then
```


## `idl-sem_phase-def_walk.adb`

### Base d'un fixe en smalls

**Ancre**

```ada
        DERIVED_BASE :=
  MAKE_FIXED(
	XD_SOURCE_NAME=> ID,
	SM_IS_ANONYMOUS=> True,
	SM_RANGE=> MAKE_RANGE( SM_TYPE_SPEC => BASE_TYPE,
			AS_EXP1 => MAKE_USED_OBJECT_ID( LX_SYMREP => TREE_VOID,
```

**Bloc à remplacer**

```ada
						  SM_VALUE => -POWER_MAX_MANTISSA * ACCURACY,
						  SM_EXP_TYPE => BASE_TYPE
					),
			AS_EXP2 => MAKE_USED_OBJECT_ID (LX_SYMREP => TREE_VOID,
						  SM_VALUE =>  POWER_MAX_MANTISSA * ACCURACY - ACCURACY,
```

**Bloc à insérer à la place**

```ada
						  SM_VALUE => -POWER_MAX_MANTISSA * TYPE_IMPL_SMALL,		-- LOT 92 : BASE EN SMALLS (LRM 3.5.9),
						  SM_EXP_TYPE => BASE_TYPE
					),
			AS_EXP2 => MAKE_USED_OBJECT_ID (LX_SYMREP => TREE_VOID,
						  SM_VALUE =>  POWER_MAX_MANTISSA * TYPE_IMPL_SMALL - TYPE_IMPL_SMALL,	-- PAS EN DELTAS (C34004C)
```

