# Lot 91 : discriminants et contraintes des composants

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### CODE_TYPE_DECL : ACCESS S RANGE L .. R, compatibilite

**Ancre**

```ada
        DB( CD_COMPILED, TYPE_SPEC, TRUE );
        if  SUFFIXE_PORTEUR( DES ) = "__desig"
          and then  D( AS_TYPE_DEF, TYPE_DECL ).TY = DN_ACCESS_DEF					--| lot 87 : avec la contrainte SOURCE
        then											--| (compatibilite des intervalles, c36104a)
          DECLARATIONS.ELABORER_PATRON( TYPE_INFO_STR( DES ), DES,
			D( AS_CONSTRAINT, D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) ) ) );
```

**Bloc à insérer après l'ancre**

```ada
	if  CODI.CHECKS_ENABLED									--| lot 91 (LRM 3.3.2) : ACCESS S RANGE
	  and then  ( DES.TY = DN_INTEGER  or else  DES.TY = DN_ENUMERATION )			--| L .. R -- intervalle compatible
	then											--| avec la marque S (c35003b)
	  declare
	    IND	: TREE	:= D( AS_SUBTYPE_INDICATION, D( AS_TYPE_DEF, TYPE_DECL ) );
	    MARQUE	: TREE;
	  begin
	    if  IND.TY = DN_SUBTYPE_INDICATION  and then  D( AS_CONSTRAINT, IND ) /= TREE_VOID
	      and then  ( D( AS_CONSTRAINT, IND ).TY = DN_RANGE  or else  D( AS_CONSTRAINT, IND ).TY = DN_RANGE_ATTRIBUTE )
	    then
	      MARQUE := D( AS_NAME, IND );
	      if  MARQUE.TY = DN_SELECTED  then
	        MARQUE := D( AS_DESIGNATOR, MARQUE );
	      end if;
	      if  ( MARQUE.TY = DN_USED_NAME_ID  or else  MARQUE.TY = DN_USED_OBJECT_ID )
	        and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
	      then
	        CODE_COMPATIBILITE_INTERVALLE( DES,
			FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) ), TYPE_INFO_STR( DES ) );
	      end if;
	    end if;
	  end;
	end if;
```

### CODE_INTEGER_DECL : NEW T RANGE L .. R, compatibilite

**Ancre**

```ada

    EXPRESSIONS.CODE_EXP( EXP_LST );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );

    PUT_LINE( "end namespace" );

```

**Bloc à insérer après l'ancre**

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

### CODE_RECORD_DECL : GAMMES_DES_COMPOSANTS (nouveau)

**Ancre**

```ada
    if  REPRESENTED_ITEMS.HAS_RECORD_REP( TYPE_SPEC )  then
      REPRESENTED_ITEMS.CODE_REPRESENTED_RECORD_DECL( TYPE_ID, TYPE_SPEC );
      return;
    end if;
    ALIGNEE := REPRESENTED_ITEMS.EST_REP_ALIGNEE( TYPE_SPEC );

```

**Bloc à insérer après l'ancre**

```ada
			--------------------------
			GAMMES_DES_COMPOSANTS:
    declare
	--| Lot 91 (LRM 3.7, 3.3.2) : composant scalaire a intervalle ECRIT, sous-type
	--| anonyme (C : INTEGER RANGE L .. R) : bornes evaluees a l'elaboration du type,
	--| rangees dans _<REC>__<C>__sta (FST, LST), ou CODE_RANGE_CHECK les lit
	--| (affectation, agregat, valeur par defaut) -- comme _X__sta d'un objet
	--| (lot 66) ; meme critere d'anonymat (c37005a).
      REC_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_ID ) );

      procedure	GAMMES	( CL :TREE )
      is
        L	: SEQ_TYPE;
        DECL	: TREE;
        ID	: TREE;
        T	: TREE;
        BASE	: TREE;
        SOURCE	: TREE;
        RNG	: TREE;
        SD	: TREE;
        IDS	: SEQ_TYPE;
      begin
        if  CL = TREE_VOID  or else  CL = TREE_NIL  then
	return;
        end if;
        L := LIST( D( AS_DECL_S, CL ) );
        while  not IS_EMPTY( L )  loop
	POP( L, DECL );
	if  DECL.TY = DN_VARIABLE_DECL
	  and then  not IS_EMPTY( LIST( D( AS_SOURCE_NAME_S, DECL ) ) )
	then
	  IDS := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  POP( IDS, ID );
	  T := D( SM_OBJ_TYPE, ID );
	  SD := D( AS_TYPE_DEF, DECL );
	  if  ( T.TY = DN_INTEGER  or else  T.TY = DN_ENUMERATION
	        or else  T.TY = DN_FLOAT  or else  T.TY = DN_FIXED )
	    and then  SD /= TREE_VOID  and then  SD.TY = DN_SUBTYPE_INDICATION
	    and then  D( AS_CONSTRAINT, SD ) /= TREE_VOID
	    and then  ( D( AS_CONSTRAINT, SD ).TY = DN_RANGE  or else  D( AS_CONSTRAINT, SD ).TY = DN_RANGE_ATTRIBUTE )
	  then
	    BASE   := D( SM_BASE_TYPE, T );
	    SOURCE := D( XD_SOURCE_NAME, T );
	    RNG    := D( SM_RANGE, T );
	    if  BASE /= TREE_VOID  and then  BASE /= TREE_NIL  and then  BASE /= T
	      and then  SOURCE = D( XD_SOURCE_NAME, BASE )
	      and then  not ( SOURCE.TY in CLASS_TYPE_NAME  and then  D( SM_TYPE_SPEC, SOURCE ) = T )
	      and then  RNG /= TREE_VOID  and then  RNG /= TREE_NIL
	      and then  ( RNG.TY = DN_RANGE  or else  RNG.TY = DN_RANGE_ATTRIBUTE )
	      and then  CODI.OBJET_DU_SOUS_TYPE_ANONYME( T ) = TREE_VOID
	    then
	      loop												--| A, B : T RANGE L .. F : une
	        declare											--| evaluation par composant (LRM 3.7 ;
		NOM	:constant STRING	:= REC_STR & "__" & PRINT_NAME( D( LX_SYMREP, ID ) ) & "__sta";
		C	:constant CHARACTER	:= OPER_SIZ_CHAR( T );
		LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	        begin
		PUT_LINE( NOM & " = '" & NOM & "'" );
		PUT_LINE( "namespace " & NOM );
		PUT_LINE( "VAR FST, " & C );
		PUT_LINE( "VAR LST, " & C );
		EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
		PUT_LINE( tab & 'S' & C & tab & LVL & ", FST" );
		EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
		PUT_LINE( tab & 'S' & C & tab & LVL & ", LST" );
		PUT_LINE( "end namespace" );
		DI( CD_LEVEL, T, INTEGER( CODI.CUR_LEVEL ) );
		CODI.NOTER_SOUS_TYPE_ANONYME( T, ID );						--| c37003a) ; noeud partage : la note
		declare										--| compatibilite avec la marque
		  MARQUE	: TREE	:= D( AS_NAME, SD );						--| (LRM 3.3.2, c35003a)
		begin
		  if  MARQUE.TY = DN_SELECTED  then
		    MARQUE := D( AS_DESIGNATOR, MARQUE );
		  end if;
		  if  ( MARQUE.TY = DN_USED_NAME_ID  or else  MARQUE.TY = DN_USED_OBJECT_ID )
		    and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
		  then
		    CODE_COMPATIBILITE_INTERVALLE( T, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) ), NOM );
		  end if;
		end;
	        end;
	        exit  when  IS_EMPTY( IDS );								--| designe le dernier
	        POP( IDS, ID );
	      end loop;
	    end if;
	  end if;
	end if;
        end loop;
        declare
	VP	: TREE	:= D( AS_VARIANT_PART, CL );
	VAR_S	: SEQ_TYPE;
	VAR_E	: TREE;
        begin
	if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	  VAR_S := LIST( D( AS_VARIANT_S, VP ) );
	  while  not IS_EMPTY( VAR_S )  loop
	    POP( VAR_S, VAR_E );
	    if  VAR_E.TY = DN_VARIANT  then
	      GAMMES( D( AS_COMP_LIST, VAR_E ) );
	    end if;
	  end loop;
	end if;
        end;
      end	GAMMES;

    begin
      if  CODI.CHECKS_ENABLED  then
        GAMMES( D( SM_COMP_LIST, TYPE_SPEC ) );
      end if;
    end	GAMMES_DES_COMPOSANTS;
		--------------------------

```

### CODE_RECORD_DECL : COMPATIBILITES_DIFFEREES

**Ancre**

```ada
      if  EST_DYNAMIQUE  or else  D( SM_DERIVED, TYPE_SPEC ) = TREE_VOID  then			--| lot 49 : aussi les records statiques
	CTL_LISTE( D( SM_COMP_LIST, TYPE_SPEC ) );						--| (derive : controles du parent)
      end if;
    end			CONTROLER_COMPOSANTS_RECORDS;
			----------------------------

```

**Bloc à insérer après l'ancre**

```ada
    DECLARATIONS.COMPATIBILITES_DIFFEREES( TYPE_SPEC );						--| lot 91 : ACCESS T (E), T incomplet

```

### CODE_SUBTYPE_DECL : S RANGE A'RANGE

**Ancre**

```ada
	end if;
        end if;

        if  CONTRAINTE.TY = DN_FLOAT_CONSTRAINT  or else  CONTRAINTE.TY = DN_FIXED_CONSTRAINT  then
	CONTRAINTE := D( AS_RANGE, CONTRAINTE );
        end if;
```

**Bloc à remplacer**

```ada
        if  CONTRAINTE.TY = DN_RANGE  and then  MARQUE_SPEC /= TREE_VOID  then
```

**Bloc à insérer à la place**

```ada
        if  ( CONTRAINTE.TY = DN_RANGE  or else  CONTRAINTE.TY = DN_RANGE_ATTRIBUTE )		--| lot 91 : aussi S RANGE A'RANGE
	and then  MARQUE_SPEC /= TREE_VOID								--| (c35003a/b)
        then
```


## `expander-declarations.adb`

### Compatibilites differees : table, SOUS_TYPE_RECORD_CONTRAINT

**Ancre**

```ada
is


  package CODI	renames EXPANDER.UTILS;
  use CODI;

```

**Bloc à insérer après l'ancre**

```ada
  MAX_DIFFEREES		:constant		:= 64;						--| lot 91 : compatibilites differees
											--| (COMPATIBILITES_DIFFEREES)
  type	T_DIFFEREES	is array( 1 .. MAX_DIFFEREES ) of TREE;
  NB_DIFFEREES		: NATURAL		:= 0;
  DIFFEREES_T		: T_DIFFEREES;
  DIFFEREES_ACCES		: T_DIFFEREES;
  DIFFEREES_BASE		: T_DIFFEREES;

  function  SOUS_TYPE_RECORD_CONTRAINT	( T :TREE )	return BOOLEAN;			--| lot 91

```

### COMPILE_RECORD_VAR : agregat initial, objet dynamique

**Ancre**

```ada

	elsif  INIT_EXP.TY = DN_AGGREGATE  then
	  CODE_OBJET_DYNAMIQUE( TYPE_SPEC, LIST( D( SM_NORMALIZED_COMP_S, INIT_EXP ) ), SUR_LE_TAS => FALSE );
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	  EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );						-- consomme @objet
```

**Bloc à insérer après l'ancre**

```ada
	  if  CODI.CHECKS_ENABLED  and then  SOUS_TYPE_RECORD_CONTRAINT( TYPE_SPEC )  then		--| lot 91 : idem, objet dynamique
	    PUT_LINE( tab & "LA " & LVL_STR & ", " & VC_STR & "_disp" );
	    EXPRESSIONS.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES => TRUE );
	    PUT_LINE( tab & "DROP" );
	  end if;
```

### COMPILE_RECORD_VAR : agregat initial, objet statique

**Ancre**

```ada
	  end;
	end if;

        elsif  INIT_EXP.TY = DN_AGGREGATE  then
	PUT_LINE( tab & "LA " & LVL_STR & ", " & VC_STR & "_disp" );					-- Adresse de debut data
	EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );
```

**Bloc à insérer après l'ancre**

```ada
	if  CODI.CHECKS_ENABLED  and then  SOUS_TYPE_RECORD_CONTRAINT( TYPE_SPEC )  then		--| lot 91 (LRM 3.2.1, 3.7.2) : objet
	  PUT_LINE( tab & "LA " & LVL_STR & ", " & VC_STR & "_disp" );				--| d'un sous-type contraint, valeur
	  EXPRESSIONS.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES => TRUE );			--| agregat (c37209b)
	  PUT_LINE( tab & "DROP" );
	end if;
```

### INIT_UN : composant dynamique, sans glissement

**Ancre**

```ada
	    CODE_INIT_IMPLICITE( C_TYPE, C_OBJ );
	  end;
	end if;

      elsif  FIELD_INIT /= TREE_VOID  and then  EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
        ADR_COMPOSANT( COMP_STR );								--| @descripteur dans l'objet
```

**Bloc à remplacer**

```ada
        EXPRESSIONS.CODE_VALEUR_COMPOSANT_DYNAMIQUE( COMP_ID, FIELD_INIT );
```

**Bloc à insérer à la place**

```ada
        EXPRESSIONS.CODE_VALEUR_COMPOSANT_DYNAMIQUE( COMP_ID, FIELD_INIT, SANS_GLISSEMENT => TRUE );	--| lot 91
```

### INIT_UN : composant tableau, bloc local et sans glissement

**Ancre**

```ada
	ADR_COMPOSANT( COMP_STR );
	EXPRESSIONS.CODE_AGGREGATE( FIELD_INIT, COMP_TYPE );					-- l'adresse du champ est sur la pile, CODE_AGGREGATE la consomme

        elsif  C_TYPE.TY = DN_CONSTRAINED_ARRAY							--| lot 83 : composant tableau contraint,
	and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )				--| defaut qui n'est pas un agregat
	and then  not ( D( CD_LEVEL, C_TYPE ).PT = P  and then  D( CD_LEVEL, C_TYPE ).TY = DN_VIRGIN )
```

**Bloc à remplacer**

```ada
	and then  ( SUFFIXE_PORTEUR( C_TYPE )'LENGTH > 0						--| patron propre : nomme, ou porte
		  or else  ( D( XD_SOURCE_NAME, C_TYPE ).TY in CLASS_TYPE_NAME
			   and then  FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, C_TYPE ) ) ) = C_TYPE ) )
        then											--| (C : A1 := X1, C : A2 := X (L .. R),
	declare										--| conversion) : copie controlee
	  N	:constant STRING	:= "__ICT" & NEW_LABEL;					--| (longueurs, LRM 3.2.1), comme
	begin										--| pour un objet
	  PUT_LINE( "VAR " & N & "_d, Q" );
	  PUT_LINE( "VAR " & N & "_i, Q" );
	  ADR_COMPOSANT( COMP_STR );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & N & "_d" );
	  PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, C_TYPE ) ) & ", " );
	  REGIONS_PATH( D( XD_SOURCE_NAME, C_TYPE ) );
	  PUT_LINE( TYPE_INFO_STR( C_TYPE ) & ".use__info" );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & N & "_i" );
	  EXPRESSIONS.CODE_COPIE_TABLEAU( FIELD_INIT, C_TYPE, N & "_d", N & "_i" );
```

**Bloc à insérer à la place**

```ada
	and then  not EST_COMPOSANT_DYNAMIQUE( COMP_ID )						--| lot 91 : ou bloc local
        then												--| _<comp>__type (sous-type anonyme ;
													--| C : A1 := X1, C : A2 := X (L .. R),
	declare										--| conversion) : copie controlee
	  N	:constant STRING	:= "__ICT" & NEW_LABEL;					--| (longueurs, LRM 3.2.1), comme
	begin										--| pour un objet
	  PUT_LINE( "VAR " & N & "_d, Q" );
	  PUT_LINE( "VAR " & N & "_i, Q" );
	  ADR_COMPOSANT( COMP_STR );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & N & "_d" );
	  PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, C_TYPE ) ) & ", " );
	  if  SUFFIXE_PORTEUR( C_TYPE )'LENGTH > 0							--| patron propre : nomme, ou porte
	    or else  ( D( XD_SOURCE_NAME, C_TYPE ).TY in CLASS_TYPE_NAME
		     and then  FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, C_TYPE ) ) ) = C_TYPE )
	  then
	    REGIONS_PATH( D( XD_SOURCE_NAME, C_TYPE ) );
	    PUT_LINE( TYPE_INFO_STR( C_TYPE ) & ".use__info" );
	  else											--| STRING (2 .. 4) : bloc local
	    REGIONS_PATH( COMP_ID );								--| du composant (le defaut etait
	    PUT_LINE( '_' & COMP_STR & "__type.use__info" );					--| range comme un scalaire)
	  end if;
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & N & "_i" );
	  EXPRESSIONS.CODE_COPIE_TABLEAU( FIELD_INIT, C_TYPE, N & "_d", N & "_i", SANS_GLISSEMENT => TRUE );	--| lot 91
```

### CONTROLER_COMPATIBILITE : designe incomplet, controle differe

**Ancre**

```ada
      VALEURS_SEULES;										--| lot 87
      return;
    end if;
    NOM := RACINE_DISPOSITION( C_BASE );							--| taille encore inconnue (composant de
    if  D( CD_IMPL_SIZE, NOM ) = TREE_VOID  or else  DI( CD_IMPL_SIZE, NOM ) <= 0  then		--| type prive non complete) : valeurs
      VALEURS_SEULES;										--| seules (lot 87 ; c37214a, c37216a)
```

**Bloc à insérer après l'ancre**

```ada
      if  ACCES /= TREE_VOID  and then  COMP_ID = TREE_VOID  and then  NB_DIFFEREES < MAX_DIFFEREES  then	--| lot 91 (LRM 3.7.2, 3.8.1) : designe
        NB_DIFFEREES := NB_DIFFEREES + 1;							--| encore incomplet -- controle complet
        DIFFEREES_T( NB_DIFFEREES ) := T;							--| repris a la declaration complete
        DIFFEREES_ACCES( NB_DIFFEREES ) := ACCES;						--| (COMPATIBILITES_DIFFEREES, c37216a)
        DIFFEREES_BASE( NB_DIFFEREES ) := C_BASE;
      end if;
```

### COMPATIBILITES_DIFFEREES, SOUS_TYPE_RECORD_CONTRAINT (nouveaux)

**Ancre**

```ada

      CODE_INIT_IMPLICITE( C_TYPE, ESSAI, CONTROLES_SEULS => TRUE );
    end;
  end	CONTROLER_COMPATIBILITE;
	-----------------------

```

**Bloc à insérer après l'ancre**

```ada

			-------------------------
  procedure		COMPATIBILITES_DIFFEREES	( BASE :TREE )
  is			-------------------------
	--| Lot 91 (LRM 3.7.2, 3.8.1) : ACCESS T (E), T encore incomplet a la declaration du
	--| type d'acces -- valeurs seules alors (CONTROLER_COMPATIBILITE) ; la compatibilite
	--| avec les composants dependants est controlee a la declaration complete de T
	--| (fin de CODE_RECORD_DECL), ou sa disposition est connue (c37216a).
    K		: NATURAL	:= 1;
  begin
    while  K <= NB_DIFFEREES  loop
      if  DIFFEREES_BASE( K ) = BASE  then
        declare
	T	: constant TREE	:= DIFFEREES_T( K );
	A	: constant TREE	:= DIFFEREES_ACCES( K );
        begin
	DIFFEREES_T( K ) := DIFFEREES_T( NB_DIFFEREES );
	DIFFEREES_ACCES( K ) := DIFFEREES_ACCES( NB_DIFFEREES );
	DIFFEREES_BASE( K ) := DIFFEREES_BASE( NB_DIFFEREES );
	NB_DIFFEREES := NB_DIFFEREES - 1;
	CONTROLER_COMPATIBILITE( T, ACCES => A );
        end;
      else
        K := K + 1;
      end if;
    end loop;
  end	COMPATIBILITES_DIFFEREES;
	-------------------------


			--------------------------
  function		SOUS_TYPE_RECORD_CONTRAINT	( T :TREE )	return BOOLEAN
  is			--------------------------
	--| Lot 91 : sous-type record contraint (vue complete) -- seul cas ou le controle
	--| des discriminants d'une valeur initiale emet du code.
  begin
    return  T /= TREE_VOID
      and then  ( T.TY = DN_CONSTRAINED_RECORD  or else  FULL_TYPE_VIEW( T ).TY = DN_CONSTRAINED_RECORD );
  end	SOUS_TYPE_RECORD_CONTRAINT;
	--------------------------

```


## `expander-expressions-agregats.adb`

### CODE_AGGREGATE_CTX : base privee d'un sous-type contraint

**Ancre**

```ada
    NORM_SEQ		: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, AGGREGATE ) );

  begin
    EFFECTIVE_TYPE := CODI.VUE_COMPLETE( EFFECTIVE_TYPE );

    if  EFFECTIVE_TYPE.TY = DN_CONSTRAINED_RECORD  then
```

**Bloc à remplacer**

```ada
      EFFECTIVE_TYPE := D( SM_BASE_TYPE, EFFECTIVE_TYPE );
    end if;
```

**Bloc à insérer à la place**

```ada
      EFFECTIVE_TYPE := CODI.VUE_COMPLETE( D( SM_BASE_TYPE, EFFECTIVE_TYPE ) );			--| lot 91 : base privee (sous-type
    end if;											--| contraint d'un prive, c32113a)
```

### CODE_VALEUR_COMPOSANT_DYNAMIQUE : SANS_GLISSEMENT

**Ancre**

```ada

  end	CODE_ARRAY_AGGREGATE_DYNAMIC;
	----------------------------


			-------------------------------
```

**Bloc à remplacer**

```ada
  procedure		CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE )
```

**Bloc à insérer à la place**

```ada
  procedure		CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE;  SANS_GLISSEMENT :BOOLEAN := FALSE )
```

### CODE_VALEUR_COMPOSANT_DYNAMIQUE : bornes egales au descripteur

**Ancre**

```ada
        C	: CONTEXTE_AGREGAT	:= SANS_CONTEXTE;
      begin
        C.DESC_VAR( 1 .. DAG'LENGTH ) := DAG;
        C.DESC_LEN := DAG'LENGTH;
        CODE_AGGREGATE_CTX( VALEUR, D( SM_OBJ_TYPE, COMP_ID ), TREE_VOID, C );
      end;
```

**Bloc à insérer après l'ancre**

```ada
    elsif  SANS_GLISSEMENT  and then  CODI.CHECKS_ENABLED  then					--| lot 91 (LRM 3.7) : valeur par defaut
      declare											--| d'un composant -- bornes de la valeur
	N	:constant NATURAL	:= CODI.DESC_DIMS( COMP_ID );					--| egales a celles du descripteur, pas
	SI	:constant STRING	:= DAG & "_si";							--| de glissement (c37008c) ; puis copie
	SD	:constant STRING	:= DAG & "_sd";
	function  OFS_BORNE ( K :INTEGER;  IS_LAST :BOOLEAN )  return INTEGER  is			-- disposition d'un patron
	  OFS	: INTEGER;
	begin
	  if  K = N  then  OFS := 8;  else  OFS := 20 + 12 * ( N - 1 - K );  end if;
	  if  IS_LAST  then  OFS := OFS + 4;  end if;
	  return  OFS;
	end  OFS_BORNE;
      begin
	PUT_LINE( tab & "DROP" );									-- @donnees, reprises du descripteur
	PUT_LINE( "VAR " & SI & ", Q" );
	PUT_LINE( "VAR " & SD & ", Q" );
	CODE_ARRAY_OPERAND( VALEUR, "VCD_" & NEW_LABEL, FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) ) );	-- @doublet de la valeur
	PUT_LINE( tab & "DUP" );
	PUT_LINE( tab & "LA" & tab & "-1, 0" );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & SD );
	PUT_LINE( tab & "LA" & tab & "-1, 8" );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & SI );
	for  K in 1 .. N  loop
	  for  B in BOOLEAN  loop
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & SI );
	    PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS_BORNE( K, B ) ) );
	    if  B  then
	      PUT_LINE( tab & "LID" & tab & LVL & ", " & DAG & "," & INTEGER'IMAGE( CODI.DESC_LST( K, N ) ) );
	    else
	      PUT_LINE( tab & "LID" & tab & LVL & ", " & DAG & "," & INTEGER'IMAGE( CODI.DESC_FST( K, N ) ) );
	    end if;
	    PUT_LINE( tab & "CNE" );
	    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  end loop;
	end loop;
	PUT_LINE( tab & "LA" & tab & LVL & ", " & DAG );
	CODI.DESC_VERS_DONNEES( COMP_ID );								-- @donnees
	PUT_LINE( tab & "LID" & tab & LVL & ", " & DAG & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );
	PUT_LINE( tab & "LI" & tab & "3" );
	PUT_LINE( tab & "SAR" );									-- LEN (octets)
	PUT_LINE( tab & "LA" & tab & LVL & ", " & SD );
	PUT_LINE( tab & "BLKMOV" );
      end;
```


## `expander-expressions-composites.adb`

### CODE_COPIE_TABLEAU : SANS_GLISSEMENT

**Ancre**

```ada
	    PUT_LINE( tab & "BLKMOV" );
	  end	CODE_AFFECTATION_EN_TETE;
		------------------------


			-------------------
```

**Bloc à remplacer**

```ada
	  procedure	CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING;  RECOUVREMENT :BOOLEAN := FALSE )
```

**Bloc à insérer à la place**

```ada
	  procedure	CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING;  RECOUVREMENT :BOOLEAN := FALSE;
				  SANS_GLISSEMENT :BOOLEAN := FALSE )
```

### CODE_COPIE_TABLEAU : bornes basses egales

**Ancre**

```ada
	      PUT_LINE( tab & "BT" & tab & SAUT );						--| les deux : appariement vide
	      for  K in 1 .. NDIM  loop								--| longueurs egales
		LONGUEUR( SRC_I, K );  LONGUEUR( DST_I, K );
		PUT_LINE( tab & "CNE" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      end loop;
```

**Bloc à insérer après l'ancre**

```ada
	      if  SANS_GLISSEMENT  then								--| lot 91 (LRM 3.7, 3.6.1) : valeur par
		for  K in 1 .. NDIM  loop							--| defaut d'un composant -- pas de
		  PUT_LINE( tab & "LA  " & LVL & ", " & SRC_I );					--| glissement : bornes egales a celles
		  PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS_BORNE( K, IS_LAST => FALSE ) ) );	--| du sous-type (c37008c)
		  PUT_LINE( tab & "LA  " & LVL & ", " & DST_I );
		  PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS_BORNE( K, IS_LAST => FALSE ) ) );
		  PUT_LINE( tab & "CNE" );
		  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
		end loop;
	      end if;
```


## `expander-expressions-controles.adb`

### CODE_RANGE_CHECK.SUBTYPE_STR : composant de record

**Ancre**

```ada
      FLOTTANT	:constant BOOLEAN	:= TYPE_SPEC.TY = DN_FLOAT;

		-----------
      function	SUBTYPE_STR	return STRING
      is		-----------
      begin
```

**Bloc à remplacer**

```ada
        if  ANONYME /= TREE_VOID  then
```

**Bloc à insérer à la place**

```ada
        if  ANONYME /= TREE_VOID  and then  ANONYME.TY = DN_COMPONENT_ID  then			--| lot 91 : composant de record
	return  '_' & PRINT_NAME( D( LX_SYMREP, D( XD_REGION, ANONYME ) ) )
	      & "__" & PRINT_NAME( D( LX_SYMREP, ANONYME ) ) & "__sta";
        elsif  ANONYME /= TREE_VOID  then
```

### CODE_RANGE_CHECK : patron du composant, niveau du type

**Ancre**

```ada
        if  IS_LAST  then  PUT_LINE( "LST" );  else  PUT_LINE( "FST" );  end if;

      end LOAD_BOUND;
	----------

    begin
```

**Bloc à remplacer**

```ada
      if  ANONYME /= TREE_VOID  then
```

**Bloc à insérer à la place**

```ada
      if  ANONYME /= TREE_VOID  and then  ANONYME.TY = DN_COMPONENT_ID  then			--| lot 91 : patron pose avec le type
        SUBTYPE_NAME := D( XD_REGION, ANONYME );							--| du record, au niveau du type
        TYPE_LVL := DI( CD_LEVEL, TYPE_SPEC );
      elsif  ANONYME /= TREE_VOID  then
```


## `expander-expressions.adb`

### COMPOSITES, AGREGATS : specifications

**Ancre**

```ada

    procedure CODE_AGGREGATE		( AGGREGATE, TYPE_SPEC :TREE;
					  DST_SLICE_RANGE :TREE := TREE_VOID );
    procedure CODE_ARRAY_AGGREGATE_OPERAND	( AGG : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
					  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE );
    procedure CODE_AGREGAT_TABLEAU_DYNAMIQUE	( AGG, ARR_TYPE :TREE;  DATA_VAR, FST_VAR, LST_VAR, PAS_VAR :STRING );
```

**Bloc à remplacer**

```ada
    procedure CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE );
```

**Bloc à insérer à la place**

```ada
    procedure CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE;  SANS_GLISSEMENT :BOOLEAN := FALSE );
```

### COMPOSITES : specification de CODE_COPIE_TABLEAU

**Ancre**

```ada
					  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE );
    procedure CODE_COMPOSITE_OPERATOR	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE );
    procedure CODE_RECORD_EQUALITY	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE;
					  A_CELL, B_CELL :STRING := "" );
    procedure CODE_DOUBLET_DYNAMIQUE	( SELECTED : TREE; ANON : STRING );
    procedure CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP : TREE; REC_TYPE : TREE );
```

**Bloc à remplacer**

```ada
    procedure CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING;  RECOUVREMENT :BOOLEAN := FALSE );
```

**Bloc à insérer à la place**

```ada
    procedure CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING;  RECOUVREMENT :BOOLEAN := FALSE;
				  SANS_GLISSEMENT :BOOLEAN := FALSE );
```

### CODE_VALEUR_COMPOSANT_DYNAMIQUE : relais

**Ancre**

```ada
  is			------------------------------
  begin
    AGREGATS.CODE_AGREGAT_TABLEAU_DYNAMIQUE( AGG, ARR_TYPE, DATA_VAR, FST_VAR, LST_VAR, PAS_VAR );
  end	CODE_AGREGAT_TABLEAU_DYNAMIQUE;

			-------------------------------
```

**Bloc à remplacer**

```ada
  procedure		CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE )
  is			-------------------------------
  begin
    AGREGATS.CODE_VALEUR_COMPOSANT_DYNAMIQUE( COMP_ID, VALEUR );
```

**Bloc à insérer à la place**

```ada
  procedure		CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE;  SANS_GLISSEMENT :BOOLEAN := FALSE )
  is			-------------------------------
  begin
    AGREGATS.CODE_VALEUR_COMPOSANT_DYNAMIQUE( COMP_ID, VALEUR, SANS_GLISSEMENT );
```

### CODE_COPIE_TABLEAU : relais

**Ancre**

```ada
  is			---------------------------
  begin
    COMPOSITES.CODE_COPIE_RECORD_DYNAMIQUE( SRC_EXP, REC_TYPE );
  end	CODE_COPIE_RECORD_DYNAMIQUE;

			------------------
```

**Bloc à remplacer**

```ada
  procedure		CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING;  RECOUVREMENT :BOOLEAN := FALSE )
  is			------------------
  begin
    COMPOSITES.CODE_COPIE_TABLEAU( SRC_EXP, ARR, DST_D, DST_I, RECOUVREMENT );
```

**Bloc à insérer à la place**

```ada
  procedure		CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING;  RECOUVREMENT :BOOLEAN := FALSE;
				  SANS_GLISSEMENT :BOOLEAN := FALSE )
  is			------------------
  begin
    COMPOSITES.CODE_COPIE_TABLEAU( SRC_EXP, ARR, DST_D, DST_I, RECOUVREMENT, SANS_GLISSEMENT );
```


## `expander-instructions.adb`

### INVERSE_RECURSE_ON_PARAMETERS : SELARG de vue contrainte

**Ancre**

```ada
	  if  ACT_TYPE.TY = DN_CONSTRAINED_RECORD  then
			--| Vague 2 (n 112, dette commune SELARG/INDARG) : vue contrainte
			--| absente du test composite -- l'actuel serait retombe dans la
			--| branche scalaire (adresse seule, pas de doublet).  Refus
			--| bruyant ; remede le jour du temoin : use__info de la BASE
			--| (pilier 3.7) dans le doublet SELARG.
```

**Bloc à remplacer**

```ada
	    CODI.TROU( "SELARG actuel selecte de vue record contrainte", ACT_TYPE );
```

**Bloc à insérer à la place**

```ada
	    if  ACT_PRM.TY = DN_SELECTED  then							--| lot 91 : paye comme INDARG -- @donnees,
	      EXPRESSIONS.CODE_SELECTED( ACT_PRM, IS_SOURCE => FALSE );				--| puis doublet ( @donnees, patron contraint
	    else										--| anonyme ou use__info de la base ) (c37405a)
	      EXPRESSIONS.CODE_OBJECT_ADDRESS( ACT_PRM );
	    end if;
	    WRAP_COMPOSITE_ACTUAL_DOUBLET( FRM_PRM_ID, ACT_PRM );
```

### INVERSE_RECURSE_ON_PARAMETERS : formel contraint transmis

**Ancre**

```ada
	        else
	      -- out/inout -> in composite : le slot contient deja l'adresse, la propager
		PUT_LINE( tab & "LA " & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' & tab
			& '-' & DEFN_STR & "_ofs" );
	        end if;
	      end;
```

**Bloc à insérer après l'ancre**

```ada
	    elsif  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DEFN ) ).TY = DN_CONSTRAINED_RECORD		--| lot 91 (LRM 3.7.4) : formel d'un
	      and then  DECLARATIONS.A_PATRON_CONTRAINTE( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DEFN ) ) )	--| sous-type contraint, contraint quel que
	    then											--| soit son actuel : doublet neuf a patron
	      PUT_LINE( tab & "LA " & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' & tab		--| contraint (c37405a)
		      & '-' & DEFN_STR & "_ofs" );
	      PUT_LINE( tab & "LA" );									-- @donnees
	      WRAP_COMPOSITE_ACTUAL_DOUBLET( FRM_PRM_ID, ACT_PRM );
```

### DESTINATION_INDEXED : element de sous-type contraint

**Ancre**

```ada

      elsif  DST_NAME.TY = DN_INDEXED  then								-- AFFECTATION A UN ELEMENT DE TABLEAU
				-------------------
				DESTINATION_INDEXED:
        declare
	INDEXED_TYPE	: TREE	:= D( SM_EXP_TYPE, DST_NAME );
```

**Bloc à remplacer**

```ada

        begin
	INDEXED_TYPE := CODI.VUE_COMPLETE( INDEXED_TYPE );

	if  INDEXED_TYPE.TY = DN_CONSTRAINED_RECORD  then							-- pilier 3.7 : vue contrainte -> base
	  INDEXED_TYPE := D( SM_BASE_TYPE, INDEXED_TYPE );
	end if;

	EXPRESSIONS.CODE_INDEXED( DST_NAME );								-- @DST

	if  SRC_EXP.TY = DN_AGGREGATE  then
```

**Bloc à insérer à la place**

```ada
	CONTRAINT		: BOOLEAN;

        begin
	INDEXED_TYPE := CODI.VUE_COMPLETE( INDEXED_TYPE );
	CONTRAINT := INDEXED_TYPE.TY = DN_CONSTRAINED_RECORD;

	if  INDEXED_TYPE.TY = DN_CONSTRAINED_RECORD  then							-- pilier 3.7 : vue contrainte -> base
	  INDEXED_TYPE := D( SM_BASE_TYPE, INDEXED_TYPE );
	end if;

	EXPRESSIONS.CODE_INDEXED( DST_NAME );								-- @DST

	if  INDEXED_TYPE.TY = DN_RECORD  and then  RECORD_CONTROLE( INDEXED_TYPE, CONTRAINT )  then	--| lot 91 (LRM 5.2) : element d'un
	  COPIE_RECORD_CONTROLEE( SRC_EXP, INDEXED_TYPE );						--| sous-type composant contraint

	elsif  SRC_EXP.TY = DN_AGGREGATE  then
```

### DESTINATION_USED_OBJECT_ID : objet renomme contraint

**Ancre**

```ada
			& PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );				-- @doublet de l'actuel
		PUT_LINE( tab & "LA  ,  8" );							-- @patron
		PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & PAT );
		COPIE_RECORD_CONTROLEE( SRC_EXP, REC_TYPE, PAT );
	      end;

```

**Bloc à remplacer**

```ada
	    elsif  RECORD_CONTROLE( REC_TYPE, NAME_TYPE.TY = DN_CONSTRAINED_RECORD )  then		--| lot 34 (LRM 5.2)
```

**Bloc à insérer à la place**

```ada
	    elsif  RECORD_CONTROLE( REC_TYPE, NAME_TYPE.TY = DN_CONSTRAINED_RECORD			--| lot 34 (LRM 5.2) ; lot 91 : objet
				or else  CODI.FULL_TYPE_VIEW( SOUS_TYPE_CONTROLE ).TY		--| renomme contraint (formel in out
					 = DN_CONSTRAINED_RECORD )					--| generique, c37208b)
	    then
```


## `expander.adb`

### EXPANDER : specification de CODE_VALEUR_COMPOSANT_DYNAMIQUE

**Ancre**

```ada
    procedure CODE_COMPOSITE_DATA_ADDRESS	( EXP :TREE );
    procedure CODE_DOUBLET_DYNAMIQUE		( SELECTED :TREE; ANON :STRING );				--| option B : R.A dynamique -> @doublet {donnees, descripteur}
    procedure CODE_RECORD_EQUALITY		( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE;
					  A_CELL, B_CELL :STRING := "" );				--| lot 28 : operandes en cellules (composants)
    procedure CODE_AGREGAT_TABLEAU_DYNAMIQUE	( AGG, ARR_TYPE :TREE;  DATA_VAR, FST_VAR, LST_VAR, PAS_VAR :STRING );--| lot 28
    procedure CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP :TREE; REC_TYPE :TREE );				--| option B : pile @DST -> (copie de __TAILLE(source) octets)
```

**Bloc à remplacer**

```ada
    procedure CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE );					--| pile : @descripteur ; valeur -> donnees du composant
    procedure ELABORER_DISCRIMINANTS		( C :TREE );						--| 3.7.2 : evaluation unique + compatibilite, a l'elaboration
    procedure CODE_VALEUR_DISCRIMINANT		( C, ACCES, DISCR_ID, EXP :TREE );				--| valeur elaboree (ou expression statique)
    procedure CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE );		--| lot 86 : @doublet (ou @donnees) en sommet, y reste ;
															--| discriminants = ceux de la contrainte
    procedure CODE_AFFECTATION_EN_TETE		( DST_ALL, SRC_EXP :TREE );					--| Q1b : X.all := V, X acces a tableau non contraint
    procedure CODE_COPIE_TABLEAU		( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING;  RECOUVREMENT :BOOLEAN := FALSE );			--| LRM 5.2.1 : controle des longueurs, glissement, copie
```

**Bloc à insérer à la place**

```ada
    procedure CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE;  SANS_GLISSEMENT :BOOLEAN := FALSE );					--| pile : @descripteur ; valeur -> donnees du composant
    procedure ELABORER_DISCRIMINANTS		( C :TREE );						--| 3.7.2 : evaluation unique + compatibilite, a l'elaboration
    procedure CODE_VALEUR_DISCRIMINANT		( C, ACCES, DISCR_ID, EXP :TREE );				--| valeur elaboree (ou expression statique)
    procedure CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE );		--| lot 86 : @doublet (ou @donnees) en sommet, y reste ;
															--| discriminants = ceux de la contrainte
    procedure CODE_AFFECTATION_EN_TETE		( DST_ALL, SRC_EXP :TREE );					--| Q1b : X.all := V, X acces a tableau non contraint
    procedure CODE_COPIE_TABLEAU		( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING;  RECOUVREMENT :BOOLEAN := FALSE;
				  SANS_GLISSEMENT :BOOLEAN := FALSE );			--| LRM 5.2.1 : controle des longueurs, glissement, copie
```

### DECLARATIONS : specification de COMPATIBILITES_DIFFEREES

**Ancre**

```ada
												--| dont l'adresse est dans OBJ_VAR (discriminants poses) ;
												--| lot 49 : CONTROLES_SEULS, contraintes seules (LRM 3.7.2)
    function  A_PATRON_CONTRAINTE	( T :TREE )		return BOOLEAN;				--| lot 51 : record statique a discriminants par
												--| defaut -- son patron porte _CONTR (LRM 3.7.4)
    procedure CODE_PATRON_CONTRAINT	( NOM :STRING;  T :TREE );					--| lot 51 : patron de cadre d'un sous-type contraint
												--| anonyme de T (SIZ__, _CONTR = 1)
```

**Bloc à insérer après l'ancre**

```ada
    procedure COMPATIBILITES_DIFFEREES	( BASE :TREE );						--| lot 91
```

