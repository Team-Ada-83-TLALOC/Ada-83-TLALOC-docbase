# Lot 89 : qualification, « & » à composants non scalaires, paramètres tableau, agrégats contrôlés avant écriture

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations.adb`

### CODE_VC_NAME : objet contraint initialisé par T'(agrégat)

**Ancre**

```ada
	  elsif  TYPE_SPEC.TY = DN_ARRAY  then
	    CODI.TROU( "COMPILE_ARRAY_VAR clause d'adresse : objet non contraint", INIT_EXP );
	  elsif  INIT_EXP.TY = DN_AGGREGATE  then
	    PUT_LINE( tab &  "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	    EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );
	  elsif  INIT_EXP.TY = DN_QUALIFIED  and then  D( AS_EXP, INIT_EXP ).TY = DN_AGGREGATE  then
```

**Bloc à insérer après l'ancre**

```ada
	    EXPRESSIONS.CONTROLE_QUALIFICATION_AGREGAT( INIT_EXP );					--| lot 89 (LRM 4.7)
```

### CODE_VC_NAME : objet non contraint initialisé par T'(agrégat)

**Ancre**

```ada
  -- dans les donnees de cet objet. CODE_QUALIFIED seul construit
  -- une valeur d'expression et ne remplace pas l'initialisation.
	    declare
	      QUAL_EXP : TREE := D( AS_EXP, INIT_EXP );
	    begin
	      if  QUAL_EXP.TY = DN_AGGREGATE  then
```

**Bloc à insérer après l'ancre**

```ada
	        EXPRESSIONS.CONTROLE_QUALIFICATION_AGREGAT( INIT_EXP );				--| lot 89 (LRM 4.7)
```


## `expander-expressions-agregats-code_array_aggregate.adb`

### EMIT_ONE_COMP_NU : composant scalaire contrôlé

**Ancre**

```ada
			--| bootstrappe).  Regle unique n 112 : source BLKMOV = @data,
			--| soit CODE_COMPOSITE_DATA_ADDRESS (CODE_EXP + La discrimine).
	    CODE_COMPOSITE_DATA_ADDRESS( COMP );							-- @data source
	    PUT_LINE( tab & "BLKMOV" );
	  else
	    EXPRESSIONS.CODE_EXP( COMP );
```

**Bloc à remplacer**

```ada
	    PUT_LINE( tab & "SI" & EXP_TYPE_CHAR( COMP ) & "  " & LVL_STR & ", " & PTR_NAME( DEPTH ) & ", 0" );
```

**Bloc à insérer à la place**

```ada
	    EXPRESSIONS.CODE_RANGE_CHECK( COMP_TYPE );							--| lot 89 (LRM 4.3.2) : composant dans
	    PUT_LINE( tab & "SI" & EXP_TYPE_CHAR( COMP ) & "  " & LVL_STR & ", " & PTR_NAME( DEPTH ) & ", 0" );	--| son sous-type (c52012a)
```

### CODE_ARRAY_AGGREGATE : composants statiques contrôlés avant écriture

**Ancre**

```ada
      end loop;
    end	CONTROLE_APPARTENANCE;
	---------------------

  begin
    CONTROLER_CHOIX_DISCRETS( AGGREGATE );							--| lot 87 : choix MARQUE range L .. R
```

**Bloc à insérer après l'ancre**

```ada
    if  CODI.CHECKS_ENABLED  then								--| lot 89 (LRM 5.2, 4.3.2) : composant
      declare											--| STATIQUE hors du sous-type composant :
        CT	: TREE		:= FULL_TYPE_VIEW( D( SM_COMP_TYPE,				--| CONSTRAINT_ERROR avant toute ecriture
				FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( TYPE_SPEC ) ) ) ) );	--| (c52012a/b)
        R	: TREE;
        SEQ	: SEQ_TYPE;
        A	: TREE;
        E	: TREE;

        function  PETIT ( X :TREE )  return BOOLEAN  is
	V	: TREE;
        begin
	if  X = TREE_VOID  or else  X = TREE_NIL  or else  X.TY = DN_AGGREGATE  or else  X.TY = DN_STRING_LITERAL  then
	  return  FALSE;
	end if;
	V := CODI.VALEUR_OU_VIDE( X );
	return  V /= TREE_VOID  and then  V.PT = HI  and then  V.NOTY = DN_NUM_VAL;
        end  PETIT;

      begin
        if  CT /= TREE_VOID  and then  CT.TY in CLASS_SCALAR  then
	R := D( SM_RANGE, CT );
	if  R /= TREE_VOID  and then  R.TY = DN_RANGE
	  and then  not ( PETIT( D( AS_EXP1, R ) )  and then  PETIT( D( AS_EXP2, R ) ) )
	  and then  CT /= FULL_TYPE_VIEW( D( SM_BASE_TYPE, CT ) )
	then											-- bornes dynamiques : valeurs
	  SEQ := LIST( D( AS_GENERAL_ASSOC_S, AGGREGATE ) );					-- statiques controlees a part
	  while  not IS_EMPTY( SEQ )  loop
	    POP( SEQ, A );
	    if  A.TY = DN_NAMED  then  E := D( AS_EXP, A );  else  E := A;  end if;
	    if  PETIT( E )  then
	      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( DI( SM_VALUE, E ) ) );
	      EXPRESSIONS.CODE_RANGE_CHECK( D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( TYPE_SPEC ) ) ) ) );
	      PUT_LINE( tab & "DROP" );
	    end if;
	  end loop;
	elsif  R /= TREE_VOID  and then  R.TY = DN_RANGE
	  and then  PETIT( D( AS_EXP1, R ) )  and then  PETIT( D( AS_EXP2, R ) )
	then
	  SEQ := LIST( D( AS_GENERAL_ASSOC_S, AGGREGATE ) );
	  while  not IS_EMPTY( SEQ )  loop
	    POP( SEQ, A );
	    if  A.TY = DN_NAMED  then  E := D( AS_EXP, A );  else  E := A;  end if;
	    if  PETIT( E )
	      and then  ( DI( SM_VALUE, E ) < DI( SM_VALUE, D( AS_EXP1, R ) )
			or else  DI( SM_VALUE, E ) > DI( SM_VALUE, D( AS_EXP2, R ) ) )
	    then
	      PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	      exit;
	    end if;
	  end loop;
	end if;
        end if;
      end;
    end if;
```


## `expander-expressions-agregats.adb`

### CODE_AGGREGATE_CTX (record) : composants statiques contrôlés avant écriture

**Ancre**

```ada
	return;
        end if;

        if  CODI.DEBUG  then PUT_LINE( tab50 & "; Assign_record_aggregate type " & NODE_NAME'IMAGE( EFFECTIVE_TYPE.TY ) );
        end if;

```

**Bloc à insérer après l'ancre**

```ada
        if  CODI.CHECKS_ENABLED  then							--| lot 89 (LRM 5.2, 4.3.1) : valeur
	declare										--| STATIQUE hors du sous-type de son
	  SEQ	: SEQ_TYPE	:= NORM_SEQ;							--| composant -- CONSTRAINT_ERROR AVANT
	  FINI	: BOOLEAN		:= FALSE;							--| toute ecriture : la cible reste
											--| intacte (c52012a/b)
	  function  PETIT ( E :TREE )  return BOOLEAN  is
	    V	: TREE	:= CODI.VALEUR_OU_VIDE( E );
	  begin
	    return  V /= TREE_VOID  and then  V.PT = HI  and then  V.NOTY = DN_NUM_VAL;
	  end  PETIT;

	  procedure  PAIRE ( ID, EXP :TREE )  is
	    T	: TREE	:= FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) );
	    R	: TREE;
	  begin
	    if  FINI  or else  T = TREE_VOID  or else  T.TY not in CLASS_SCALAR  then  return;  end if;
	    R := D( SM_RANGE, T );
	    if  R = TREE_VOID  or else  R.TY /= DN_RANGE  then  return;  end if;
	    if  PETIT( EXP )  and then  not ( PETIT( D( AS_EXP1, R ) )  and then  PETIT( D( AS_EXP2, R ) ) )
	      and then  T /= FULL_TYPE_VIEW( D( SM_BASE_TYPE, T ) )
	    then											-- valeur statique, bornes dynamiques
	      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( DI( SM_VALUE, EXP ) ) );			-- (c52012b) : controle a part
	      EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, ID ) );
	      PUT_LINE( tab & "DROP" );
	      return;
	    end if;
	    if  PETIT( EXP )  and then  PETIT( D( AS_EXP1, R ) )  and then  PETIT( D( AS_EXP2, R ) )
	      and then  ( DI( SM_VALUE, EXP ) < DI( SM_VALUE, D( AS_EXP1, R ) )
			or else  DI( SM_VALUE, EXP ) > DI( SM_VALUE, D( AS_EXP2, R ) ) )
	    then
	      PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	      FINI := TRUE;
	    end if;
	  end  PAIRE;

	  procedure  LISTE ( DECLS :TREE )  is
	    DS	: SEQ_TYPE;
	    DC	: TREE;
	    IDS	: SEQ_TYPE;
	    ID	: TREE;
	    EXP	: TREE;
	  begin
	    if  DECLS = TREE_VOID  or else  DECLS = TREE_NIL  then  return;  end if;
	    DS := LIST( DECLS );
	    while  not IS_EMPTY( DS )  and then  not FINI  loop
	      POP( DS, DC );
	      if  DC.TY /= DN_NULL_COMP_DECL  and then  DC.TY /= DN_PRAGMA  then
	        IDS := LIST( D( AS_SOURCE_NAME_S, DC ) );
	        while  not IS_EMPTY( IDS )  and then  not IS_EMPTY( SEQ )  loop
		POP( IDS, ID );
		POP( SEQ, EXP );
		PAIRE( ID, EXP );
	        end loop;
	      end if;
	    end loop;
	  end  LISTE;

	begin
	  LISTE( D( SM_DISCRIMINANT_S, EFFECTIVE_TYPE ) );
	  if  D( SM_COMP_LIST, EFFECTIVE_TYPE ) /= TREE_VOID  and then  D( SM_COMP_LIST, EFFECTIVE_TYPE ) /= TREE_NIL  then
	    LISTE( D( AS_DECL_S, D( SM_COMP_LIST, EFFECTIVE_TYPE ) ) );
	  end if;
	end;
        end if;

```


## `expander-expressions-allocateurs.adb`

### CODE_QUALIFIED_ALLOCATOR : NEW T'(agrégat)

**Ancre**

```ada
    ANON		:constant STRING	:= "NEW_" & NEW_LABEL;

    DESIG_NAME	: TREE		:= D( XD_SOURCE_NAME, DESIG_TYPE );
    DESIG_STR	:constant STRING	:= TYPE_INFO_STR( DESIG_TYPE );

  begin
```

**Bloc à insérer après l'ancre**

```ada
    CONTROLE_QUALIFICATION_AGREGAT( QUALIFIED );							--| lot 89 : NEW T'(L .. R => X) (LRM 4.7)
```


## `expander-expressions-appels.adb`

### CONCATENATION_OPERATOR : bornes (L nul : R), borne supérieure dans le sous-type d'indice

**Ancre**

```ada
	      FIN	:constant STRING	:= NEW_LABEL;
	    begin
	      CHAMP_TYPE( ANON_G, ".LST_1" );
	      CHAMP_TYPE( ANON_G, ".FST_1" );
	      PUT_LINE( tab & "CLT" );
	      PUT_LINE( tab & "BT  " & NUL );
```

**Bloc à remplacer**

```ada
	      CHAMP_TYPE( ANON_G, ".FST_1" );
	      PUT_LINE( tab & "BRA " & FIN );
	      PUT_LINE( NUL & ':' );
	      CHAMP_TYPE( ANON_D, ".FST_1" );
	      PUT_LINE( FIN & ':' );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info._FST_1" );
	      PUT_LINE( tab & "LD  " & LVL & ", " & ANON_R & "_info._LST_1" );
	      PUT_LINE( tab & "ADD" );
	      PUT_LINE( tab & "DEC" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info._LST_1" );
```

**Bloc à insérer à la place**

```ada
	      CHAMP_TYPE( ANON_G, ".FST_1" );								-- L non nul : L'FIRST ..
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info._FST_1" );
	      PUT_LINE( tab & "LD  " & LVL & ", " & ANON_R & "_info._LST_1" );
	      PUT_LINE( tab & "ADD" );
	      PUT_LINE( tab & "DEC" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info._LST_1" );
	      PUT_LINE( tab & "BRA " & FIN );
	      PUT_LINE( NUL & ':' );									-- L nul : les bornes de R
	      CHAMP_TYPE( ANON_D, ".FST_1" );								-- (lot 89 : R nul compris, c45343a)
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info._FST_1" );
	      CHAMP_TYPE( ANON_D, ".LST_1" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info._LST_1" );
	      PUT_LINE( FIN & ':' );
	    end;
	  end if;

	  if  CODI.CHECKS_ENABLED  then								--| lot 89 (LRM 4.5.3) : borne superieure
	    declare											--| du resultat dans le sous-type d'indice
	      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, RES_TYPE ) ) ) );	--| (c45345a/c/d) ; omis si ce sous-type
	      IDX	: TREE;										--| finit a la borne de sa base (STRING)
	      S_RNG	: TREE;
	      B_RNG	: TREE;
	      OMIS	: BOOLEAN		:= FALSE;

	      function  MEME_VALEUR ( E1, E2 :TREE )  return BOOLEAN  is				-- valeurs statiques egales (petites
		V1, V2	: TREE;									-- ou longues : INTEGER'LAST)
	      begin
	        if  E1 = TREE_VOID  or else  E2 = TREE_VOID  then  return  FALSE;  end if;
	        V1 := CODI.VALEUR_OU_VIDE( E1 );
	        V2 := CODI.VALEUR_OU_VIDE( E2 );
	        if  V1 = TREE_VOID  or else  V2 = TREE_VOID  then  return  FALSE;  end if;
	        if  V1.PT = HI  and then  V1.NOTY = DN_NUM_VAL  and then  V2.PT = HI  and then  V2.NOTY = DN_NUM_VAL  then
		return  DI( SM_VALUE, E1 ) = DI( SM_VALUE, E2 );
	        elsif  V1.PT /= HI  and then  V1.TY = DN_NUM_VAL  and then  V2.PT /= HI  and then  V2.TY = DN_NUM_VAL  then
		return  PRINT_NUM( V1 ) = PRINT_NUM( V2 );
	        end if;
	        return  FALSE;
	      end  MEME_VALEUR;

	    begin
	      if  not IS_EMPTY( IDX_S )  then
	        POP( IDX_S, IDX );
	        S_RNG := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX ) ) );
	        B_RNG := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX ) ) ) ) );
	        if  S_RNG /= TREE_VOID  and then  S_RNG.TY = DN_RANGE
		and then  B_RNG /= TREE_VOID  and then  B_RNG.TY = DN_RANGE
		and then  MEME_VALEUR( D( AS_EXP2, S_RNG ), D( AS_EXP2, B_RNG ) )
	        then
		OMIS := TRUE;
	        end if;
	        if  FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX ) ) = FULL_TYPE_VIEW( D( SM_BASE_TYPE,
				FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX ) ) ) )
	        then
		OMIS := TRUE;										-- indice = sa base
	        end if;
	        if  not OMIS  then
		PUT_LINE( tab & "LD  " & LVL & ", " & ANON_R & "_info._LST_1" );
		DECLARATIONS.CODE_BORNE_SOUS_TYPE( IDX, IS_LAST => TRUE );
		PUT_LINE( tab & "CGT" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	        end if;
	      end if;
```


## `expander-expressions-composites.adb`

### CODE_ARRAY_OPERAND : composant scalaire, vue complète

**Ancre**

```ada
	    -- CODE_EXP(slice) laisse : @data_slice, len_slice.
	      CODE_EXP( E );

	    elsif E.TY = DN_AGGREGATE then
	      AGREGATS.CODE_ARRAY_AGGREGATE_OPERAND( E, ANON, CONTEXT_TYPE, CONTRAINTE_APPLICABLE );

```

**Bloc à remplacer**

```ada
	    elsif  D( SM_EXP_TYPE, E ) /= TREE_VOID  and then  D( SM_EXP_TYPE, E ).TY in CLASS_SCALAR then
```

**Bloc à insérer à la place**

```ada
	    elsif  D( SM_EXP_TYPE, E ) /= TREE_VOID
	      and then  FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) ).TY in CLASS_SCALAR  then			--| lot 89 : vue complete (prive, c45347c)
```

### CODE_ARRAY_OPERAND : composant non scalaire (record, accès, tableau)

**Ancre**

```ada
	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_info.SIZ__" );
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );

	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );		-- @doublet, comme les autres branches
	      end;

```

**Bloc à insérer après l'ancre**

```ada
	    elsif  D( SM_EXP_TYPE, E ) /= TREE_VOID  and then  CONTEXT_TYPE /= TREE_VOID			--| lot 89 (LRM 4.5.3) : COMPOSANT non
	      and then  FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) ) ) )		--| scalaire d'un "&" (record, acces,
		      = FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( D( SM_COMP_TYPE,			--| tableau) : tableau d'un element sur
				D( SM_BASE_TYPE, FULL_TYPE_VIEW( CONTEXT_TYPE ) ) ) ) ) )		--| la co-pile, valeur copiee
	      and then  not CODI.EST_RECORD_DYNAMIQUE( FULL_TYPE_VIEW( D( SM_EXP_TYPE, E ) ) )		--| (c45347a/b/c/d)
	    then
	      declare
	        COMP_TYPE	: TREE	:= FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, CONTEXT_TYPE ) ) );
	        COMP_BITS	: INTEGER := COMP_SIZE_BITS( COMP_TYPE );
	        COMP_BYTES  : INTEGER := COMP_BITS / CODI.STORAGE_UNIT;
	      begin
	        PUT_LINE( "VAR" & tab & ANON & "_disp, Q" );
	        PUT_LINE( "VAR" & tab & ANON & "__u,   Q" );
	        PUT_LINE( "namespace " & ANON & "_info" );
	        PUT_LINE( "  VAR SIZ__, D" );
	        PUT_LINE( "  VAR _COMP_SIZ, D" );
	        PUT_LINE( "  VAR _FST_1, D" );
	        PUT_LINE( "  VAR _LST_1, D" );
	        PUT_LINE( "end namespace" );
	        PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BYTES ) );
	        PUT_LINE( tab & "CO_VAR" );								-- @data (1 composant)
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );
	        if  CODI.EST_ACCES( COMP_TYPE )  then
		CODE_EXP( E );
		PUT_LINE( tab & "SI" & OPER_SIZ_CHAR( COMP_TYPE ) & "  " & LVL & ", " & ANON & "_disp, 0" );
	        else
		PUT_LINE( tab & "LA  " & LVL & ", " & ANON & "_disp" );					-- @DST
		PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BYTES ) );					-- LEN
		CODE_COMPOSITE_DATA_ADDRESS( E );							-- @SRC
		PUT_LINE( tab & "BLKMOV" );
	        end if;
	        PUT_LINE( tab & "LI"  & tab & "1" );
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
	        PUT_LINE( tab & "LI"  & tab & "1" );
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
	        PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BITS ) );
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );
	        PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BITS ) );
	        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );
	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_info.SIZ__" );
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );
	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );
	      end;

```


## `expander-expressions-controles.adb`

### CODE_RANGE_CHECK : sous-type anonyme à bornes statiques

**Ancre**

```ada
    if  ANONYME = TREE_VOID
      and then  D( XD_SOURCE_NAME, TYPE_SPEC )
	      = D( XD_SOURCE_NAME, D( SM_BASE_TYPE, TYPE_SPEC ) )
      and then  ( D( XD_SOURCE_NAME, TYPE_SPEC ).TY not in CLASS_TYPE_NAME
		or else  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, TYPE_SPEC ) ) /= TYPE_SPEC )
    then
```

**Bloc à insérer après l'ancre**

```ada
      declare											--| lot 89 : sous-type anonyme sans patron
        RNG	: TREE	:= D( SM_RANGE, TYPE_SPEC );						--| (composant de record C : T RANGE 1 .. 10)
        B_LO, B_HI	: INTEGER;									--| a bornes STATIQUES : controle en ligne
        OK_L, OK_H	: BOOLEAN	:= FALSE;							--| (c62009a)

        procedure  BORNE ( E :TREE;  V :out INTEGER;  OK :out BOOLEAN )  is
	SV	: TREE;
        begin
	V := 0;  OK := FALSE;
	if  E = TREE_VOID  then  return;  end if;
	if  E.TY = DN_ENUMERATION_ID  or else  E.TY = DN_CHARACTER_ID  then
	  V := DI( SM_POS, E );  OK := TRUE;  return;
	end if;
	SV := CODI.VALEUR_OU_VIDE( E );
	if  SV /= TREE_VOID  and then  SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL  then
	  V := DI( SM_VALUE, E );  OK := TRUE;
	end if;
        end  BORNE;

      begin
        if  ( TYPE_SPEC.TY = DN_INTEGER  or else  TYPE_SPEC.TY = DN_ENUMERATION )
	and then  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE
        then
	BORNE( D( AS_EXP1, RNG ), B_LO, OK_L );
	BORNE( D( AS_EXP2, RNG ), B_HI, OK_H );
	if  OK_L  and then  OK_H  then
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( B_LO ) );
	  PUT_LINE( tab & "CLT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( B_HI ) );
	  PUT_LINE( tab & "CGT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	end if;
        end if;
      end;
```


## `expander-expressions-conversions.adb`

### CODE_CONVERSION : sous-type d'accès contraint, type brut

**Ancre**

```ada
	CONTROLE_CONVERSION_TABLEAU( SRC_EXP, SRC_TYPE, TARGET_TYPE );

        when DN_ACCESS | DN_CONSTRAINED_ACCESS =>
			--| LRM 4.6(13) : conversion entre types d'acces de MEME designe
			--| (derivation), identite sur la valeur.  La contrainte d'un
			--| sous-type d'acces cible est controlee par CODE_RANGE_CHECK aval.
```

**Bloc à remplacer**

```ada
	null;
```

**Bloc à insérer à la place**

```ada
	if  D( SM_EXP_TYPE, CONVERSION ).TY = DN_CONSTRAINED_ACCESS  then				--| lot 89 : sur le type BRUT (TARGET_TYPE,
	  CODE_RANGE_CHECK( D( SM_EXP_TYPE, CONVERSION ) );						--| vue complete, est la base ; c46054a)
	end if;
```

### CODE_QUALIFIED : contrôle de qualification

**Ancre**

```ada
        PUT_LINE( tab & "LI" & tab & PRINT_NUM( VAL ) );
      end if;

      CODE_RANGE_CHECK( D( SM_EXP_TYPE, QUALIFIED ) );							-- E-D5 : gamme du sous-type qualifie (4.7)

    else
```

**Bloc à insérer après l'ancre**

```ada
      CONTROLE_QUALIFICATION_AGREGAT( QUALIFIED );							--| lot 89 (LRM 4.7)
```


## `expander-expressions.adb`

### CODE_STRING_LITERAL (CONTROLE_COMPOSANTS) : VALEUR_OU_VIDE

**Ancre**

```ada
        V  := 0;
        if  E.TY = DN_ENUMERATION_ID  or else  E.TY = DN_CHARACTER_ID  then
	OK := TRUE;
	V  := DI( SM_POS, E );
	return;
        end if;
```

**Bloc à remplacer**

```ada
        VAL := D( SM_VALUE, E );
```

**Bloc à insérer à la place**

```ada
        VAL := CODI.VALEUR_OU_VIDE( E );
```

### CONTROLE_QUALIFICATION_AGREGAT : corps

**Ancre**

```ada
    NEW_LINE;

  end	CODE_STRING_LITERAL;
	-------------------


```

**Bloc à insérer après l'ancre**

```ada
				------------------------------
  procedure			CONTROLE_QUALIFICATION_AGREGAT	( QUALIFIED :TREE )
  is				------------------------------
	-- Lot 89 (LRM 4.7, 4.3.2) : T'(agregat), T tableau CONTRAINT ; un agregat a
	-- un seul choix nomme (sans others) a les bornes de ce choix, qui doivent
	-- etre celles de T dans chaque dimension -- pas de glissement (c47007a,
	-- c48009e/f).  Bornes du choix relues (expressions sans effet de bord en
	-- pratique) ; autres formes : rien ici (longueurs controlees ailleurs).
    T		: TREE		:= CODI.VUE_COMPLETE( D( SM_EXP_TYPE, QUALIFIED ) );
    A		: TREE		:= CODI.AGREGAT_NU( D( AS_EXP, QUALIFIED ) );
    IDX_S	: SEQ_TYPE;
    IDX		: TREE;
    RNG		: TREE;
    SEQ		: SEQ_TYPE;
    ASSOC	: TREE;
    CHOICES	: SEQ_TYPE;
    CH		: TREE;

		-----------
    procedure	COMPARER	( IS_LAST :BOOLEAN )
    is		-----------
    begin
      if  CH.TY = DN_CHOICE_RANGE  then
        CODE_DISCRETE_RANGE_BOUND( D( AS_DISCRETE_RANGE, CH ), IS_LAST );
      else
        CODE_EXP( D( AS_EXP, CH ) );
      end if;
      CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST );
      PUT_LINE( tab & "CNE" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
    end	COMPARER;
	-----------

  begin
    if  not CODI.CHECKS_ENABLED  or else  A = TREE_VOID  or else  A.TY /= DN_AGGREGATE
      or else  T = TREE_VOID  or else  T.TY /= DN_CONSTRAINED_ARRAY
    then
      return;
    end if;
    IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, T ) );
    while  not IS_EMPTY( IDX_S )  and then  A /= TREE_VOID  and then  A.TY = DN_AGGREGATE  loop
      POP( IDX_S, IDX );
      RNG := D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) );
      exit when  RNG = TREE_VOID;
      SEQ := LIST( D( AS_GENERAL_ASSOC_S, A ) );
      exit when  IS_EMPTY( SEQ );
      POP( SEQ, ASSOC );
      exit when  not IS_EMPTY( SEQ )  or else  ASSOC.TY /= DN_NAMED;
      CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
      exit when  IS_EMPTY( CHOICES );
      POP( CHOICES, CH );
      exit when  not IS_EMPTY( CHOICES )
	or else  ( CH.TY /= DN_CHOICE_RANGE  and then  CH.TY /= DN_CHOICE_EXP );
      COMPARER( IS_LAST => FALSE );
      COMPARER( IS_LAST => TRUE );
      A := CODI.AGREGAT_NU( D( AS_EXP, ASSOC ) );
    end loop;
  end	CONTROLE_QUALIFICATION_AGREGAT;
	------------------------------


```

### CODE_DOUBLET_LITTERAL (VAL_STATIQUE) : VALEUR_OU_VIDE

**Ancre**

```ada
        return;
      elsif  E.TY = DN_ENUMERATION_ID  or else  E.TY = DN_CHARACTER_ID  then
        OK := TRUE;
        V  := DI( SM_POS, E );
        return;
      end if;
```

**Bloc à remplacer**

```ada
      VAL := D( SM_VALUE, E );
```

**Bloc à insérer à la place**

```ada
      VAL := CODI.VALEUR_OU_VIDE( E );
```


## `expander-instructions.adb`

### CODE_PROCEDURE_CALL : S (V) en mode out / in out

**Ancre**

```ada
	and then  D( AS_EXP, ACT_PRM ).TY = DN_USED_OBJECT_ID
	and then  CODI.EST_ACCES( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ) )
        then											--| out / in out : T (V), T et V d'acces (meme
	ACT_PRM := D( AS_EXP, ACT_PRM );							--| representation) : passer V PAR REFERENCE ;
        end if;											--| contraintes : avant / au retour (6.4.1)

```

**Bloc à insérer après l'ancre**

```ada
        if  FRM_PRM_ID.TY /= DN_IN_ID								--| lot 89 : out / in out, S (V) entre
	and then  ACT_PRM.TY = DN_CONVERSION							--| sous-types d'une meme base entiere ou
	and then  D( AS_EXP, ACT_PRM ).TY = DN_USED_OBJECT_ID					--| enumeree : V par copie (COPIE_PAR_VALEUR),
	and then  D( SM_EXP_TYPE, D( AS_EXP, ACT_PRM ) ) /= TREE_VOID				--| sans controle avant l'appel en mode out,
	and then  CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ) ) )	--| sous-type de V au retour (c64105a)
		= CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, D( AS_EXP, ACT_PRM ) ) ) ) )
	and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY in CLASS_SCALAR
        then
	ACT_PRM := D( AS_EXP, ACT_PRM );
        end if;

```

### CODE_PROCEDURE_CALL : objet tableau actuel, bornes égales au formel

**Ancre**

```ada
			--| Vague 3, DECOUVERTE (etait liste vague 5, mais c'est une
			--| frontiere d'appel) : demi-bruyant, l'actuel n'etait PAS
			--| empile -- desequilibre du protocole d'appel garanti.
	    CODI.TROU( "INVERSE_RECURSE_ON_PARAMETERS DEFN non fait", DEFN );
	  end if;
	end;
```

**Bloc à insérer après l'ancre**

```ada
	if  ACT_PRM.TY = DN_USED_OBJECT_ID								--| lot 89 (LRM 6.4.1) : objet tableau
	  and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_CONSTRAINED_ARRAY	--| actuel d'un formel CONTRAINT :
	  and then  D( SM_EXP_TYPE, ACT_PRM ) /= TREE_VOID
	  and then  ( CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, ACT_PRM ) ).TY = DN_CONSTRAINED_ARRAY
		    or else  CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, ACT_PRM ) ).TY = DN_ARRAY )
	then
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
	end if;
```

### CODE_PROCEDURE_CALL : agrégat qualifié en actuel

**Ancre**

```ada
        elsif  ACT_PRM.TY = DN_AGGREGATE
	 or  ( ACT_PRM.TY = DN_QUALIFIED  and then D( AS_EXP, ACT_PRM).TY = DN_AGGREGATE ) then

	declare												--| point 2 : agregat qualifie ?
	  QUALIFIE	:constant BOOLEAN	:= ACT_PRM.TY = DN_QUALIFIED;
	begin
```

**Bloc à remplacer**

```ada
	if  ACT_PRM.TY = DN_QUALIFIED  then ACT_PRM := D( AS_EXP, ACT_PRM); end if;
```

**Bloc à insérer à la place**

```ada
	if  ACT_PRM.TY = DN_QUALIFIED  then
	  EXPRESSIONS.CONTROLE_QUALIFICATION_AGREGAT( ACT_PRM );					--| lot 89 (LRM 4.7)
	  ACT_PRM := D( AS_EXP, ACT_PRM);
	end if;
```

### CODE_ASSIGN : agrégat qualifié affecté

**Ancre**

```ada
				  or else  D( SM_DEFN, D( AS_DESIGNATOR, SRC_EXP ) ).TY = DN_COMPONENT_ID )
				and then  EXPRESSIONS.INFO_COMPOSANT_DISPONIBLE( SRC_EXP ) ) )
	    or else  ( SRC_EXP.TY = DN_QUALIFIED							--| qualifie (bornes d'un agregat vide
		       and then  D( AS_EXP, SRC_EXP ).TY = DN_AGGREGATE )			--| multidimensionnel non fiables, c52103s) :
	  then										--| copie non controlee, comme avant le lot 30
			-- Convention BLKMOV : pile = @DST, LEN, @SRC.
```

**Bloc à insérer après l'ancre**

```ada
	    if  SRC_EXP.TY = DN_QUALIFIED  then
	      EXPRESSIONS.CONTROLE_QUALIFICATION_AGREGAT( SRC_EXP );					--| lot 89 (LRM 4.7, c47007a)
	    end if;
```


## `expander.adb`

### EXPRESSIONS : spécification de CONTROLE_QUALIFICATION_AGREGAT

**Ancre**

```ada
  is

    procedure CODE_EXP			( EXP		:TREE );
    procedure CODE_INDEXED			( INDEXED		:TREE );
    procedure CODE_STRING_LITERAL		( STRING_LITERAL	:TREE; STR_NAME :STRING;
					  TYPE_CTX :TREE := TREE_VOID );			--| lot 88 : composants controles (LRM 4.2)
```

**Bloc à insérer après l'ancre**

```ada
    procedure CONTROLE_QUALIFICATION_AGREGAT	( QUALIFIED :TREE );					--| lot 89 : T'(L .. R => X), T tableau
												--| contraint : bornes egales (LRM 4.7)
```

