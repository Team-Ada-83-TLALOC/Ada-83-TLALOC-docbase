# Lot 51 — le patron dit la contrainte : 'CONSTRAINED et affectation des formels de records statiques à discriminants par défaut

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### CODE_RECORD_DECL — patron du type

**Ancre**

```ada

    PUT_LINE( "VAR use__info, Q" );
    PUT_LINE( "VAR SIZ__, D" );									-- Var taille de patron
```

**Bloc à insérer après l'ancre**

```ada
    if  DECLARATIONS.A_PATRON_CONTRAINTE( TYPE_SPEC )  then						--| lot 51 (LRM 3.7.4) : patron du TYPE
      PUT_LINE( "VAR _CONTR, D" );									--| a defauts, adjacent a SIZ__ : non
      PUT_LINE( tab & "LI" & tab & "0" );								--| contraint
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", _CONTR" );
    end if;
```

### CODE_CONSTRAINED_RECORD_DECL — patron propre du sous-type contraint

**Ancre**

```ada
  PUT_LINE( TYPE_STR & " = '" & TYPE_STR & "'" );
  PUT_LINE( "namespace " & TYPE_STR );

```

**Bloc à remplacer**

```ada
  PUT( "use__info = " );
  EMIT_BASE_PREFIX;
  PUT_LINE( ".use__info" );

  PUT( "SIZ = " );
  EMIT_BASE_PREFIX;
  PUT_LINE( ".SIZ__" );

  PUT( "SIZ__ = " );								-- objet d'un sous-type NOMME :
  EMIT_BASE_PREFIX;								-- COMPILE_RECORD_VAR lit <sous-type>.SIZ__
  PUT_LINE( ".SIZ__" );

  PUT( "size = " );
  EMIT_BASE_PREFIX;
  PUT_LINE( ".size" );
```

**Bloc à insérer à la place**

```ada
  if  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  and then  DECLARATIONS.A_PATRON_CONTRAINTE( TYPE_SPEC )
    and then  D( SM_TYPE_SPEC, TYPE_NAME ) = TYPE_SPEC
  then										--| lot 51 (LRM 3.7.4) : sous-type CONTRAINT
    PUT_LINE( "VAR use__info, Q" );							--| d'un record a defauts -- patron PROPRE,
    PUT_LINE( "VAR SIZ__, D" );								--| disposition de celui du type, _CONTR = 1 ;
												--| chaque nom a le sien (SUBTYPE T IS S :
												--| noeud partage, XD_SOURCE_NAME renomme)
    PUT_LINE( "VAR _CONTR, D" );
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
    PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, BASE_REC ) ) & ", " );
    EMIT_BASE_PREFIX;
    PUT_LINE( ".SIZ__" );
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );
    PUT_LINE( tab & "LI" & tab & "1" );
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", _CONTR" );

  else
    PUT( "use__info = " );
    EMIT_BASE_PREFIX;
    PUT_LINE( ".use__info" );

    PUT( "SIZ__ = " );								-- objet d'un sous-type NOMME :
    EMIT_BASE_PREFIX;								-- COMPILE_RECORD_VAR lit <sous-type>.SIZ__
    PUT_LINE( ".SIZ__" );
  end if;

  PUT( "SIZ = " );
  EMIT_BASE_PREFIX;
  PUT_LINE( ".SIZ__" );

  PUT( "size = " );
  EMIT_BASE_PREFIX;
  PUT_LINE( ".size" );
```


## `expander-declarations.adb`

### COMPILE_RECORD_VAR — patron d'un objet contraint anonyme

**Ancre**

```ada
	end if;
        end;

```

**Bloc à remplacer**

```ada
        PUT( tab & "LVA" & tab & LVL_STR & ", " );
        REGIONS_PATH( TYPE_NAME );
        PUT_LINE( TYPE_NAME_STR & ".SIZ__" );
```

**Bloc à insérer à la place**

```ada
        if  A_PATRON_CONTRAINTE( TYPE_SPEC )							--| lot 51 (LRM 3.7.4) : objet CONTRAINT
          and then  ( ( TYPE_SPEC.TY = DN_CONSTRAINED_RECORD						--| d'un sous-type anonyme (C : R (3)), ou
		      and then  not ( ( TYPE_NAME.TY = DN_SUBTYPE_ID  or else  TYPE_NAME.TY = DN_TYPE_ID )	--| constante : patron anonyme contraint
				      and then  D( SM_TYPE_SPEC, TYPE_NAME ) = TYPE_SPEC ) )		--| (un sous-type nomme a le sien)
		    or else  VC_NAME.TY = DN_CONSTANT_ID )
        then
	CODE_PATRON_CONTRAINT( VC_STR & "__pat", TYPE_SPEC );
	PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & VC_STR & "__pat" );
        else
	PUT( tab & "LVA" & tab & LVL_STR & ", " );
	REGIONS_PATH( TYPE_NAME );
	PUT_LINE( TYPE_NAME_STR & ".SIZ__" );
        end if;
```

### Nouveau, après BASE_RECORD : A_PATRON_CONTRAINTE, CODE_PATRON_CONTRAINT

**Ancre**

```ada
	-----------


```

**Bloc à remplacer**

```ada
		--^^^^^^^^^^^^^^^^^^--
  function	  RECORD_A_VARIANTES	( T :TREE )	return BOOLEAN
  is		--------------------
```

**Bloc à insérer à la place**

```ada
			-------------------
  function		A_PATRON_CONTRAINTE	( T :TREE )			return BOOLEAN
  is			-------------------
	--| Lot 51 (LRM 3.7.4, 6.2) : record STATIQUE (non dynamique, non represente) a
	--| discriminants par defaut.  Son patron porte, apres SIZ__ (deplacement 0), le mot
	--| _CONTR (deplacement CODI.PATRON_CONTR) : 0 pour le type, 1 pour un sous-type
	--| contraint.  Un formel out / in out le lit dans le patron de son doublet.  Le
	--| record dynamique garde __MUTABLE (lot 32).
    B			: TREE		:= BASE_RECORD( T );
  begin
    return  B.TY = DN_RECORD
      and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( B )
      and then  not CODI.EST_RECORD_DYNAMIQUE( B )
      and then  CODI.A_DISCRIMINANTS_PAR_DEFAUT( B );
  end	A_PATRON_CONTRAINTE;
	-------------------


			---------------------
  procedure		CODE_PATRON_CONTRAINT	( NOM :STRING;  T :TREE )
  is			---------------------
	--| Lot 51 : patron d'un sous-type contraint ANONYME de T (C : R (3), composant de
	--| ARRAY (...) OF R (4)) dans deux cellules adjacentes du cadre courant, a la
	--| disposition du patron du type : NOM = SIZ__ (recopie), NOM_c = _CONTR = 1.
	--| L'appelant range @NOM dans le second mot du doublet.
    B			: TREE		:= BASE_RECORD( T );
    LVL			:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
  begin
    PUT_LINE( "VAR " & NOM & ", D" );
    PUT_LINE( "VAR " & NOM & "_c, D" );
    PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, B ) ) & ", " );
    REGIONS_PATH( D( XD_SOURCE_NAME, B ) );
    PUT_LINE( TYPE_INFO_STR( B ) & ".SIZ__" );
    PUT_LINE( tab & "SD" & tab & LVL & ", " & NOM );
    PUT_LINE( tab & "LI" & tab & "1" );
    PUT_LINE( tab & "SD" & tab & LVL & ", " & NOM & "_c" );
  end	CODE_PATRON_CONTRAINT;
	---------------------


		--^^^^^^^^^^^^^^^^^^--
  function	  RECORD_A_VARIANTES	( T :TREE )	return BOOLEAN
  is		--------------------
```


## `expander-expressions.adb`

### CODE_CONSTRAINED — formel out / in out

**Ancre**

```ada
	      PUT_LINE( tab & "OUX" );
	    elsif  PREFIX_DEFN.TY = DN_COMPONENT_ID  then
	      PUT_LINE( tab & "LI" & tab & "0" );						--| lot 32 : composant non contraint, defauts
```

**Bloc à remplacer**

```ada
	    elsif  IS_FORMAL  then
	      PUT_LINE( "; ATTRIBUTE CONSTRAINED formel mutable : approximation statique FALSE"
			& " (valeur exacte = celle de l'actuel)" );
```

**Bloc à insérer à la place**

```ada
	    elsif  IS_FORMAL  and then  not CODI.IN_GENERIC_BODY
	      and then  DECLARATIONS.A_PATRON_CONTRAINTE( TYPE_SPEC )
	    then
	      --| lot 51 (LRM 3.7.4, 6.2) : valeur EXACTE de l'actuel, lue dans le patron
	      --| du doublet recu : _CONTR (deplacement 4, apres SIZ__)
	      PUT_LINE( tab & "LA  " & IMAGE( DI( CD_LEVEL, PREFIX_DEFN ) ) & ", -"
		      & PRINT_NAME( D( LX_SYMREP, PREFIX_DEFN ) ) & "_ofs" );			-- @doublet de l'actuel
	      PUT_LINE( tab & "LA  ,  8" );							-- @patron
	      PUT_LINE( tab & "LD  ,  4" );							-- _CONTR
	      PUT_LINE( tab & "LI" & tab & "0" );
	      PUT_LINE( tab & "CNE" );
	    elsif  IS_FORMAL  then
	      PUT_LINE( "; ATTRIBUTE CONSTRAINED formel mutable : approximation statique FALSE"
			& " (valeur exacte = celle de l'actuel)" );
```


## `expander-instructions.adb`

### WRAP_COMPOSITE_ACTUAL_DOUBLET — composant de sous-type contraint

**Ancre**

```ada
	PUT_LINE( "VAR" & tab & ANON & "__u,   q" );

	PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "_disp" );		-- consomme l'@element de CODE_EXP
```

**Bloc à remplacer**

```ada
	PUT( tab & "LA  " & IMAGE( DI( CD_LEVEL, FRM_TYPE ) ) & ", " );
	CODI.REGIONS_PATH( TYPE_NAME );
	PUT_LINE( TN_STR & ".use__info" );
```

**Bloc à insérer à la place**

```ada
	if  DECLARATIONS.A_PATRON_CONTRAINTE( FRM_TYPE )					--| lot 51 (LRM 3.7.4) : composant de
	  and then  CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, ACT_PRM ) ).TY = DN_CONSTRAINED_RECORD	--| sous-type contraint -- patron
	then											--| anonyme contraint
	  DECLARATIONS.CODE_PATRON_CONTRAINT( ANON & "_pat", CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, ACT_PRM ) ) );
	  PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "_pat" );
	else
	  PUT( tab & "LA  " & IMAGE( DI( CD_LEVEL, FRM_TYPE ) ) & ", " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TN_STR & ".use__info" );
	end if;
```

### COPIE_RECORD_CONTROLEE — en-tête

**Ancre**

```ada


			----------------------
```

**Bloc à remplacer**

```ada
  procedure		COPIE_RECORD_CONTROLEE	( SRC_EXP, REC_TYPE :TREE )
  is			----------------------
	--| Lot 34 : pile = @DST.  Source (agregat : temporaire de cadre) ; discriminants
	--| egaux, sinon CONSTRAINT_ERROR avant toute ecriture ; copie de .size octets.
    N	:constant STRING	:= NEW_LABEL;
```

**Bloc à insérer à la place**

```ada
  procedure		COPIE_RECORD_CONTROLEE	( SRC_EXP, REC_TYPE :TREE;  PATRON :STRING := "" )
  is			----------------------
	--| Lot 34 : pile = @DST.  Source (agregat : temporaire de cadre) ; discriminants
	--| egaux, sinon CONSTRAINT_ERROR avant toute ecriture ; copie de .size octets.
	--| Lot 51 : PATRON /= "" (formel out / in out d'un record a defauts) -- cellule
	--| contenant @patron de l'actuel : controle seulement si son _CONTR /= 0.
    N	:constant STRING	:= NEW_LABEL;
    LIBRE	:constant STRING	:= NEW_LABEL;
```

### COPIE_RECORD_CONTROLEE

**Ancre**

```ada
      EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );
    end if;
    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC );
```

**Bloc à insérer après l'ancre**

```ada
    if  PATRON /= ""  then									--| lot 51 : actuel non contraint ->
      PUT_LINE( tab & "LA" & tab & LVL & ", " & PATRON );					--| discriminants libres
      PUT_LINE( tab & "LD  ,  4" );
      PUT_LINE( tab & "LI" & tab & "0" );
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "BT" & tab & LIBRE );
    end if;
```

### COPIE_RECORD_CONTROLEE

**Ancre**

```ada
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      end loop;
    end loop;
```

**Bloc à insérer après l'ancre**

```ada
    if  PATRON /= ""  then
      PUT_LINE( LIBRE & ':' );
    end if;
```

### CODE_ASSIGN — DESTINATION_USED_OBJECT_ID, formel record

**Ancre**

```ada
	    end if;
	    PUT_LINE( tab & "LA" );									-- @DST (adresse des data)

```

**Bloc à remplacer**

```ada
	    if  RECORD_CONTROLE( REC_TYPE, NAME_TYPE.TY = DN_CONSTRAINED_RECORD )  then		--| lot 34 (LRM 5.2)
	      COPIE_RECORD_CONTROLEE( SRC_EXP, REC_TYPE );

	    elsif  SRC_EXP.TY = DN_AGGREGATE
```

**Bloc à insérer à la place**

```ada
	    if  ( DEFN.TY = DN_OUT_ID  or else  DEFN.TY = DN_IN_OUT_ID )				--| lot 51 (LRM 5.2, 6.2) : formel d'un
	      and then  CODI.CHECKS_ENABLED  and then  not CODI.IN_GENERIC_BODY			--| record a defauts -- controle si le
	      and then  NAME_TYPE.TY = DN_RECORD							--| patron de l'actuel est contraint
	      and then  DECLARATIONS.A_PATRON_CONTRAINTE( REC_TYPE )
	    then
	      declare
		PAT	:constant STRING	:= "__PAT" & NEW_LABEL;
	      begin
		PUT_LINE( "VAR " & PAT & ", Q" );
		PUT_LINE( tab & "LA  " & IMAGE( DI( CD_LEVEL, DEFN ) ) & ", -"
			& PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );				-- @doublet de l'actuel
		PUT_LINE( tab & "LA  ,  8" );							-- @patron
		PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & PAT );
		COPIE_RECORD_CONTROLEE( SRC_EXP, REC_TYPE, PAT );
	      end;

	    elsif  RECORD_CONTROLE( REC_TYPE, NAME_TYPE.TY = DN_CONSTRAINED_RECORD )  then		--| lot 34 (LRM 5.2)
	      COPIE_RECORD_CONTROLEE( SRC_EXP, REC_TYPE );

	    elsif  SRC_EXP.TY = DN_AGGREGATE
```


## `expander.adb`

### Spécification de DECLARATIONS

**Ancre**

```ada
				  CONTROLES_SEULS :BOOLEAN := FALSE );				--| lot 25 : valeurs implicites des composants de l'objet
												--| dont l'adresse est dans OBJ_VAR (discriminants poses) ;
												--| lot 49 : CONTROLES_SEULS, contraintes seules (LRM 3.7.2)
```

**Bloc à insérer après l'ancre**

```ada
    function  A_PATRON_CONTRAINTE	( T :TREE )		return BOOLEAN;				--| lot 51 : record statique a discriminants par
												--| defaut -- son patron porte _CONTR (LRM 3.7.4)
    procedure CODE_PATRON_CONTRAINT	( NOM :STRING;  T :TREE );					--| lot 51 : patron de cadre d'un sous-type contraint
												--| anonyme de T (SIZ__, _CONTR = 1)
```

