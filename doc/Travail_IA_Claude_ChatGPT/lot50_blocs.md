# Lot 50 — paramètres et composants de type privé scalaire, contrôles des agrégats de records, bornes des agrégats nommés, agrégat qui lit sa destination

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-expressions.adb`

### CODE_EXP — valeur d'un composant indexé (vue pleine)

**Ancre**

```ada

      elsif  NAME_EXP.TY = DN_INDEXED  then
        CODE_INDEXED( NAME_EXP );									-- LAISSE UNE ADRESSE
```

**Bloc à remplacer**

```ada
        if  D( SM_EXP_TYPE, NAME_EXP ).TY in CLASS_SCALAR
	or else  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME_EXP ) ) )		--| composant d'acces : sa VALEUR (A(I)(J),
        then											--| A(I).all, X := A(I))
```

**Bloc à insérer à la place**

```ada
        if  FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME_EXP ) ).TY in CLASS_SCALAR			--| lot 50 : vue pleine (composant prive
	or else  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME_EXP ) ) )		--| scalaire, c61010a) ; composant d'acces :
        then											--| sa VALEUR (A(I)(J), A(I).all, X := A(I))
```

### CODE_ARRAY_AGGREGATE_OPERAND — nouveau : NB_CHOIX

**Ancre**

```ada
		---------------


```

**Bloc à insérer après l'ancre**

```ada
			--------
	    function	NB_CHOIX		return NATURAL
	    is		--------
	      -- Lot 50 : nombre de choix (hors others) des associations nommees.
	      SEQ		: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
	      ASSOC	: TREE;
	      CHOICES	: SEQ_TYPE;
	      CH		: TREE;
	      N		: NATURAL	:= 0;
	    begin
	      while  not IS_EMPTY( SEQ )  loop
	        POP( SEQ, ASSOC );
	        if  ASSOC.TY = DN_NAMED  then
		CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
		while  not IS_EMPTY( CHOICES )  loop
		  POP( CHOICES, CH );
		  if  CH.TY /= DN_CHOICE_OTHERS  then
		    N := N + 1;
		  end if;
		end loop;
	        end if;
	      end loop;
	      return  N;
	    end	NB_CHOIX;
		--------


```

### CODE_ARRAY_AGGREGATE_OPERAND

**Ancre**

```ada
	      PUT_LINE( tab & "INC" );
	      PUT_LINE( tab & "CLAMP0" );

```

**Bloc à remplacer**

```ada
	    elsif  RNG = TREE_VOID  and then  NB_POSITIONNELS = 0  then
	      -- AGREGAT NOMME a choix INDIVIDUELS (3 => A, 4 => B) : LRM 4.3.2,
	      -- bornes = plus petit et plus grand choix ; COUNT = LST - FST + 1.
```

**Bloc à insérer à la place**

```ada
	    elsif  ( RNG = TREE_VOID  or else  NB_CHOIX > 1 )  and then  NB_POSITIONNELS = 0  then
	      -- AGREGAT NOMME a choix INDIVIDUELS (3 => A, 4 => B) : LRM 4.3.2,
	      -- bornes = plus petit et plus grand choix ; COUNT = LST - FST + 1.
	      -- Lot 50 : aussi a choix INTERVALLES multiples (1 .. 2 | 4 .. 10 => A,
	      -- 3 => B ; statiques, LRM 4.3.2(3)) -- le premier intervalle seul
	      -- donnait les bornes (c37208a).
```

### CODE_ARRAY_AGGREGATE_OPERAND

**Ancre**

```ada
		CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
		while  not IS_EMPTY( CHOICES )  loop
		  POP( CHOICES, CH );
```

**Bloc à remplacer**

```ada
		  CODE_EXP( D( AS_EXP, CH ) );
		  if  PREMIER  then
```

**Bloc à insérer à la place**

```ada
		  if  CH.TY = DN_CHOICE_RANGE  then						--| lot 50 : intervalle -- sa borne
		    CODE_DISCRETE_RANGE_BOUND( D( AS_DISCRETE_RANGE, CH ), IS_LAST => TRUE );	--| haute pour le maximum, puis sa
		    if  PREMIER  then							--| borne basse comme une valeur
		      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
		    else
		      declare
		        PAS_MAX	:constant STRING	:= LABEL_STR( NEW_LABEL );
		      begin
		        PUT_LINE( tab & "DUP" );
		        PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._LST_1" );
		        PUT_LINE( tab & "CGT" );
		        PUT_LINE( tab & "BF" & tab & PAS_MAX );
		        PUT_LINE( tab & "DUP" );
		        PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
		        PUT_LINE( PAS_MAX & ':' );
		        PUT_LINE( tab & "DROP" );
		      end;
		    end if;
		    CODE_DISCRETE_RANGE_BOUND( D( AS_DISCRETE_RANGE, CH ), IS_LAST => FALSE );
		  else
		    CODE_EXP( D( AS_EXP, CH ) );
		  end if;
		  if  PREMIER  and then  CH.TY = DN_CHOICE_RANGE  then
		    PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
		    PREMIER := FALSE;
		  elsif  PREMIER  then
```

### EMIT_ONE_COMPONENT — nouveau : CONTROLER_CONTRAINTE_COMPOSANT

**Ancre**

```ada
	is		------------------
	  COMP_TYPE	: TREE		:= D( SM_OBJ_TYPE, COMP_ID );
	  COMP_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
```

**Bloc à insérer après l'ancre**

```ada

			-------------------------
	  procedure	CONTROLER_CONTRAINTE_COMPOSANT
	  is		-------------------------
		--| Lot 50 (LRM 4.3, 4.3.1) : valeur d'un composant de sous-type record CONTRAINT
		--| (D : REC (C)) -- ses discriminants, ecrits dans la destination, egaux a ceux
		--| de la contrainte, sinon CONSTRAINT_ERROR.  Une expression de la contrainte qui
		--| nomme un discriminant de l'englobant le lit dans l'agregat en construction
		--| (discriminants ecrits les premiers) : objet record courant.  Expression sans
		--| discriminant : valeur elaboree au type (__DC_, lot 34).  Pile : @record, rendue.
	    CT		: TREE		:= FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
	    CB		: TREE;
	    PROPRIO	: TREE		:= EFFECTIVE_TYPE;
	    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    AGD		:constant STRING	:= "__AGD" & LABEL_STR( NEW_LABEL );
	    AGC		:constant STRING	:= "__AGC" & LABEL_STR( NEW_LABEL );
	    SAUVE_NOM	:constant STRING	:= CODI.REC_COURANT_NOM( 1 .. CODI.REC_COURANT_LEN );
	    SAUVE_LVL	:constant LEVEL_NUM	:= CODI.REC_COURANT_LVL;
	    EXP_S	: SEQ_TYPE;
	    EXP		: TREE;
	    DECL_S	: SEQ_TYPE;
	    DECL	: TREE;
	  begin
	    if  not CODI.CHECKS_ENABLED  or else  CT.TY /= DN_CONSTRAINED_RECORD  then
	      return;
	    end if;
	    CB := FULL_TYPE_VIEW( D( SM_BASE_TYPE, CT ) );
	    while  CB.TY = DN_CONSTRAINED_RECORD  loop
	      CB := FULL_TYPE_VIEW( D( SM_BASE_TYPE, CB ) );
	    end loop;
	    if  CB.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( CB )  then
	      return;
	    end if;
	    while  D( SM_DERIVED, PROPRIO ) /= TREE_VOID  loop					--| __DC_ : chez le record qui
	      PROPRIO := FULL_TYPE_VIEW( D( SM_DERIVED, PROPRIO ) );				--| declare le composant
	      while  PROPRIO.TY = DN_CONSTRAINED_RECORD  loop
	        PROPRIO := FULL_TYPE_VIEW( D( SM_BASE_TYPE, PROPRIO ) );
	      end loop;
	    end loop;
	    PUT_LINE( "VAR " & AGD & ", Q" );
	    PUT_LINE( "VAR " & AGC & ", Q" );
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & AGD );					-- @record en construction
	    PUT( tab & "LIVA" & tab & LVL & ", " & AGD & ", " );
	    CODI.REGIONS_PATH( TYPE_NAME );
	    PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & AGC );					-- @composant
	    CODI.POSER_REC_COURANT( CODI.CUR_LEVEL, AGD );
	    EXP_S  := LIST( D( SM_NORMALIZED_DSCRMT_S, CT ) );
	    DECL_S := LIST( D( SM_DISCRIMINANT_S, CB ) );
	    while  not IS_EMPTY( DECL_S )  loop
	      POP( DECL_S, DECL );
	      declare
	        ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DECL ) );
	        ID	: TREE;
	      begin
	        while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
		POP( ID_S, ID );
		POP( EXP_S, EXP );
		PUT( tab & OPER_LOADI_STR( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) ) & tab & LVL & ", " & AGC & ", " );
		CODI.REGIONS_PATH( D( XD_SOURCE_NAME, CB ) );
		PUT_LINE( TYPE_INFO_STR( CB ) & "." & PRINT_NAME( D( LX_SYMREP, ID ) ) );
		if  CODI.DISCR_ELABORE( COMP_ID, EXP )  then
		  PUT( tab & OPER_LOAD_STR( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) ) & tab
		       & IMAGE( DI( CD_LEVEL, PROPRIO ) ) & ", " );
		  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, PROPRIO ) );
		  PUT_LINE( TYPE_INFO_STR( PROPRIO ) & ".__DC_" & COMP_STR & '_'
			    & PRINT_NAME( D( LX_SYMREP, ID ) ) );
		else
		  CODE_VALEUR_DISCRIMINANT( CT, TREE_VOID, ID, EXP );
		end if;
		PUT_LINE( tab & "CNE" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	        end loop;
	      end;
	    end loop;
	    if  SAUVE_NOM'LENGTH > 0  then
	      CODI.POSER_REC_COURANT( SAUVE_LVL, SAUVE_NOM );
	    else
	      CODI.OTER_REC_COURANT;
	    end if;
	  end	CONTROLER_CONTRAINTE_COMPOSANT;
		------------------------------
```

### EMIT_ONE_COMPONENT

**Ancre**

```ada

	  if  COMP_EXP.TY = DN_AGGREGATE  then
	    CODE_AGGREGATE( COMP_EXP, COMP_TYPE );
```

**Bloc à insérer après l'ancre**

```ada
	    if  COMP_TYPE.TY = DN_RECORD  then							--| lot 50 : contrainte du composant
	      CONTROLER_CONTRAINTE_COMPOSANT;
	    end if;
```

### EMIT_ONE_COMPONENT

**Ancre**

```ada

	    CODE_COMPOSITE_DATA_ADDRESS( COMP_EXP );
	    PUT_LINE( tab & "BLKMOV" );
```

**Bloc à insérer après l'ancre**

```ada
	    CONTROLER_CONTRAINTE_COMPOSANT;							--| lot 50
```

### EMIT_ONE_COMPONENT

**Ancre**

```ada

	  else
	    CODE_EXP( COMP_EXP );
```

**Bloc à remplacer**

```ada
	    PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( COMP_TYPE ) );
```

**Bloc à insérer à la place**

```ada
	    CODE_RANGE_CHECK( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) ) );			--| lot 50 (LRM 4.3) : sous-type du composant
	    PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( COMP_TYPE ) );				--| (discriminant compris)
```

### CODE_QUALIFIED — nouveau : UN_SEUL_INTERVALLE

**Ancre**

```ada
    SRC_EXP	: TREE		:= D( AS_EXP,      QUALIFIED );
    VAL		: TREE		:= D( SM_VALUE,    QUALIFIED );

```

**Bloc à insérer après l'ancre**

```ada
		------------------
    function	UN_SEUL_INTERVALLE	( AGG :TREE )		return BOOLEAN
    is		------------------
	-- Lot 50 : agregat de la seule forme T'(L .. H => X), que la voie historique
	-- ci-dessous sait traiter (premier choix lu comme DN_RANGE) ; toute autre forme
	-- (positionnelle, choix multiples, valeur) faisait planter l'expanseur.
      SEQ	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
      ASSOC	: TREE;
      CHOICES	: SEQ_TYPE;
      CH	: TREE;
    begin
      if  IS_EMPTY( SEQ )  then
        return  FALSE;
      end if;
      POP( SEQ, ASSOC );
      if  not IS_EMPTY( SEQ )  or else  ASSOC.TY /= DN_NAMED  then
        return  FALSE;
      end if;
      CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
      if  IS_EMPTY( CHOICES )  then
        return  FALSE;
      end if;
      POP( CHOICES, CH );
      return  IS_EMPTY( CHOICES )  and then  CH.TY = DN_CHOICE_RANGE
        and then  D( AS_DISCRETE_RANGE, CH ).TY = DN_RANGE;
    end	UN_SEUL_INTERVALLE;
	------------------

```

### CODE_QUALIFIED

**Ancre**

```ada
        declare
	AGG_TYPE : TREE := D( SM_EXP_TYPE, QUALIFIED );
        begin
```

**Bloc à remplacer**

```ada
	if  AGG_TYPE.TY = DN_ARRAY  and then  NB_DIMENSIONS_DE( AGG_TYPE ) > 1  then		--| lot 35 (dette D6) : bornes de
	  CODE_ARRAY_AGGREGATE_OPERAND( SRC_EXP, ANONYMOUS_NAME_AT( SRC_EXP ), AGG_TYPE );		--| l'agregat ; laisse @doublet

	elsif  AGG_TYPE.TY = DN_ARRAY  then
	  -- =========================================================
```

**Bloc à insérer à la place**

```ada
	if  AGG_TYPE.TY = DN_ARRAY
	  and then  ( NB_DIMENSIONS_DE( AGG_TYPE ) > 1  or else  not UN_SEUL_INTERVALLE( SRC_EXP ) )	--| lot 35 (dette D6) : bornes de
	then											--| l'agregat ; laisse @doublet.  Lot 50 :
	  CODE_ARRAY_AGGREGATE_OPERAND( SRC_EXP, ANONYMOUS_NAME_AT( SRC_EXP ), AGG_TYPE );		--| aussi T'(5 => A, 3 | 4 => B), T'(A, B)

	elsif  AGG_TYPE.TY = DN_ARRAY  then
	  -- =========================================================
```


## `expander-instructions.adb`

### Nouveau, avant RECORD_CONTROLE : REFERENCE_OBJET

**Ancre**

```ada


			---------------
```

**Bloc à insérer après l'ancre**

```ada
  function		REFERENCE_OBJET	( E, DEFN :TREE )		return BOOLEAN
  is			---------------
	--| Lot 50 (LRM 5.2) : l'expression E nomme-t-elle l'objet DEFN ?  Pour un agregat
	--| affecte a son propre objet (R := (X => 1, Y => R.X)), la valeur doit etre
	--| construite AVANT d'ecrire la destination.  Reponse prudente : TRUE pour toute
	--| forme non reconnue.
    S	: SEQ_TYPE;
    X	: TREE;
  begin
    if  E = TREE_VOID  or else  E = TREE_NIL  then
      return  FALSE;
    end if;
    case  E.TY  is
    when  DN_USED_OBJECT_ID  =>
      return  D( SM_DEFN, E ) = DEFN;
    when  DN_NUMERIC_LITERAL | DN_STRING_LITERAL | DN_NULL_ACCESS | DN_USED_CHAR  =>
      return  FALSE;
    when  DN_PARENTHESIZED | DN_QUALIFIED | DN_CONVERSION | DN_NAMED  =>
      return  REFERENCE_OBJET( D( AS_EXP, E ), DEFN );
    when  DN_SELECTED | DN_ALL | DN_SLICE  =>
      return  REFERENCE_OBJET( D( AS_NAME, E ), DEFN );
    when  DN_SHORT_CIRCUIT  =>
      return  REFERENCE_OBJET( D( AS_EXP1, E ), DEFN )  or else  REFERENCE_OBJET( D( AS_EXP2, E ), DEFN );
    when  DN_INDEXED  =>
      if  REFERENCE_OBJET( D( AS_NAME, E ), DEFN )  then
        return  TRUE;
      end if;
      S := LIST( D( AS_EXP_S, E ) );
    when  DN_FUNCTION_CALL  =>
      S := LIST( D( SM_NORMALIZED_PARAM_S, E ) );
    when  DN_AGGREGATE  =>
      S := LIST( D( SM_NORMALIZED_COMP_S, E ) );
      if  IS_EMPTY( S )  then
        return  TRUE;
      end if;
    when  others  =>
      return  TRUE;
    end case;
    while  not IS_EMPTY( S )  loop
      POP( S, X );
      if  REFERENCE_OBJET( X, DEFN )  then
        return  TRUE;
      end if;
    end loop;
    return  FALSE;
  end	REFERENCE_OBJET;
	---------------


			---------------
```

### CODE_ASSIGN — DESTINATION_USED_OBJECT_ID, record

**Ancre**

```ada
	    if  RECORD_CONTROLE( REC_TYPE, NAME_TYPE.TY = DN_CONSTRAINED_RECORD )  then		--| lot 34 (LRM 5.2)
	      COPIE_RECORD_CONTROLEE( SRC_EXP, REC_TYPE );

```

**Bloc à remplacer**

```ada
	    elsif  SRC_EXP.TY = DN_AGGREGATE  then
	      EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, REC_TYPE );

```

**Bloc à insérer à la place**

```ada
	    elsif  SRC_EXP.TY = DN_AGGREGATE
	      and then  not CODI.EST_RECORD_DYNAMIQUE( REC_TYPE )
	      and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( CODI.FULL_TYPE_VIEW( REC_TYPE ) )
	      and then  REFERENCE_OBJET( SRC_EXP, DEFN )
	    then
	      declare									--| lot 50 (LRM 5.2) : l'agregat lit
		TMP	:constant STRING	:= "__RAT" & NEW_LABEL;				--| la destination -- construit dans
		LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );			--| un temporaire, puis copie
	      begin
		PUT( "VAR " & TMP & "__dat, " );
		CODI.REGIONS_PATH( D( XD_SOURCE_NAME, CODI.FULL_TYPE_VIEW( REC_TYPE ) ) );
		PUT_LINE( CODI.TYPE_INFO_STR( CODI.FULL_TYPE_VIEW( REC_TYPE ) ) & ".size" );
		PUT_LINE( tab & "LVA" & tab & LVL & ", " & TMP & "__dat" );
		EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, REC_TYPE );
		PUT( tab & "LI" & tab );
		CODI.REGIONS_PATH( D( XD_SOURCE_NAME, CODI.FULL_TYPE_VIEW( REC_TYPE ) ) );
		PUT_LINE( CODI.TYPE_INFO_STR( CODI.FULL_TYPE_VIEW( REC_TYPE ) ) & ".size" );
		PUT_LINE( tab & "LVA" & tab & LVL & ", " & TMP & "__dat" );
		PUT_LINE( tab & "BLKMOV" );							-- @DST LEN @SRC
	      end;

	    elsif  SRC_EXP.TY = DN_AGGREGATE  then
	      EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, REC_TYPE );

```


## `expander-utils.adb`

### LOAD_MEM — formel out / in out

**Ancre**

```ada
        end		SCALAR_IN_PARAMETER;
			-------------------

```

**Bloc à remplacer**

```ada
      elsif  D( SM_OBJ_TYPE, DEFN ).TY in CLASS_SCALAR
	or else  EST_ACCES( D( SM_OBJ_TYPE, DEFN ) )  then						-- out/in_out SCALAIRE lu en expression :

				--------------------							-- le slot contient l'ADRESSE, dereferencer
				SCALAR_REF_PARAMETER:							-- (meme geste que la re-passe out->in de
        begin
	PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, DEFN ) ) & ' ' & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' );
```

**Bloc à insérer à la place**

```ada
      elsif  ( D( SM_OBJ_TYPE, DEFN ).TY in CLASS_SCALAR  or else  EST_ACCES( D( SM_OBJ_TYPE, DEFN ) ) )
	or else  ( DEFN.TY /= DN_IN_ID								--| lot 50 : vue pleine d'un formel
		 and then  ( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DEFN ) ).TY in CLASS_SCALAR		--| out / in out de type prive
			     or else  EST_ACCES( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DEFN ) ) ) ) )	--| scalaire (c61010a)
      then
												-- out/in_out SCALAIRE lu en expression :

				--------------------							-- le slot contient l'ADRESSE, dereferencer
				SCALAR_REF_PARAMETER:							-- (meme geste que la re-passe out->in de
        begin
	PUT( tab & OPER_LOADI_STR( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DEFN ) ) ) & ' ' & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' );
```

