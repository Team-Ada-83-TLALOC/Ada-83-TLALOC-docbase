# Lot 93 : traîne de la série C, petites familles

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### Déclaration et corps de NOM_SIMPLE (nom développé d'une marque)

**Ancre**

```ada
    procedure CODE_CONSTRAINED_ARRAY_DECL	( TYPE_DECL :TREE );
    procedure CODE_ACCESS_DECL		( TYPE_DECL :TREE );
    procedure CONTROLE_DERIVE_INTERVALLE	( TYPE_DECL, SPEC :TREE;  NOM :STRING );			--| lot 92
    procedure CONTROLE_ACCES_TABLEAU		( T :TREE );							--| lot 92


```

**Bloc à insérer après l'ancre**

```ada
			----------
  function		NOM_SIMPLE	( N :TREE )	return TREE
  is			----------
	--| Lot 93 : marque ecrite STANDARD.INTEGER (nom developpe) -> l'identificateur.
    R	: TREE	:= N;
  begin
    while  R.TY = DN_SELECTED  loop
      R := D( AS_DESIGNATOR, R );
    end loop;
    return  R;
  end	NOM_SIMPLE;
	----------


```

### CODE_BORNE_FLOTTANTE (nouveau)

**Ancre**

```ada
    CHMP( "BASE_DIGITS",   'd' );
    CHMP( "BASE_MANTISSA", 'b' );
  end	EMIT_FLOAT_MODEL_INFO;
	---------------------


```

**Bloc à insérer après l'ancre**

```ada
			--------------------
  procedure		CODE_BORNE_FLOTTANTE	( EXP, CIBLE :TREE )
  is			--------------------
	--| Lot 93 (LRM 3.5.7, c35704a/d) : borne L ou R d'une contrainte flottante -- de
	--| n'importe quel type reel ; une borne FIXE est convertie dans le flottant (valeur
	--| statique exacte, sinon representant * small a l'execution).
    T	: TREE	:= TREE_VOID;
    V	: TREE;
  begin
    if  EXP /= TREE_VOID  and then  EXP.TY in CLASS_EXP  then
      T := D( SM_EXP_TYPE, EXP );
    end if;
    if  T /= TREE_VOID  then
      T := FULL_TYPE_VIEW( T );
    end if;
    if  T = TREE_VOID  or else  T.TY /= DN_FIXED  then
      EXPRESSIONS.CODE_EXP( EXP );
      return;
    end if;
    V := CODI.VALEUR_OU_VIDE( EXP );
    if  V /= TREE_VOID  then
      EXPRESSIONS.CODE_VALEUR_STATIQUE( V, CIBLE );
      return;
    end if;
    EXPRESSIONS.CODE_EXP( EXP );
    PUT_LINE( tab & "CVTIF" );
    if  PRINT_NUM( D( XD_NUMER, D( CD_IMPL_SMALL, T ) ) ) /= " 1"  and then  PRINT_NUM( D( XD_NUMER, D( CD_IMPL_SMALL, T ) ) ) /= "1"  then
      PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, D( CD_IMPL_SMALL, T ) ) ) );
      PUT_LINE( tab & "CVTIF" );
      PUT_LINE( tab & "FMUL" );
    end if;
    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, D( CD_IMPL_SMALL, T ) ) ) );
    PUT_LINE( tab & "CVTIF" );
    PUT_LINE( tab & "FDIV" );
  end	CODE_BORNE_FLOTTANTE;
	--------------------

```

### CODE_FLOAT_DECL : bornes par CODE_BORNE_FLOTTANTE

**Ancre**

```ada
      PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );							-- Adresse debut de ptron
      PUT_LINE( tab & "SA"  & tab & LVL_STR & ", use__info" );

      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( DI( CD_IMPL_SIZE, FLOAT_SPEC ) ) );
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille de patron

```

**Bloc à remplacer**

```ada
      EXPRESSIONS.CODE_EXP( EXP_FST );
      PUT_LINE( tab & "SQ" & tab & LVL_STR & ", FST" );

      EXPRESSIONS.CODE_EXP( EXP_LST );
```

**Bloc à insérer à la place**

```ada
      CODE_BORNE_FLOTTANTE( EXP_FST, FLOAT_SPEC );							--| lot 93 : borne fixe convertie
      PUT_LINE( tab & "SQ" & tab & LVL_STR & ", FST" );

      CODE_BORNE_FLOTTANTE( EXP_LST, FLOAT_SPEC );
```

### Indice STANDARD.INTEGER RANGE <> : NOM_SIMPLE

**Ancre**

```ada
      DIM_NBR_STR		:constant STRING	:= IMAGE( DIM_NBR );
    begin
      POP( IDX_TYPE_LIST, IDX_TYPE );

      declare
        IDX_TYPE_SPEC	: TREE		:= D( SM_TYPE_SPEC, IDX_TYPE );
```

**Bloc à remplacer**

```ada
        IDX_TYPE_NAME	: TREE		:= D( AS_NAME, IDX_TYPE );
```

**Bloc à insérer à la place**

```ada
        IDX_TYPE_NAME	: TREE		:= NOM_SIMPLE( D( AS_NAME, IDX_TYPE ) );		--| lot 93 : STANDARD.INTEGER RANGE <>
```

### Discriminant de type STANDARD.INTEGER : NOM_SIMPLE

**Ancre**

```ada
        DISPOSITION_ALIGNEE( TYPE_SPEC, TRUE, STATIC_SIZE );						--| aux octets de la clause
      end if;
      while  not ALIGNEE  and then  not IS_EMPTY( DSCRMT_DECL_S )  loop
        POP( DSCRMT_DECL_S, DSCRMT_DECL );
        declare
	DISCRIMINANT_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DSCRMT_DECL ) );
```

**Bloc à remplacer**

```ada
	DISCR_TYPE_DEFN	: TREE		:= D( SM_DEFN, D( AS_NAME, DSCRMT_DECL ) );
```

**Bloc à insérer à la place**

```ada
	DISCR_TYPE_DEFN	: TREE		:= D( SM_DEFN, NOM_SIMPLE( D( AS_NAME, DSCRMT_DECL ) ) );		--| lot 93 : (D : STANDARD.INTEGER)
```

### Sous-type contraint d'un privé pas encore complété : valeurs seules

**Ancre**

```ada

  PUT_LINE( "end namespace" );

  if  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  and then  D( XD_SOURCE_NAME, TYPE_SPEC ) = TYPE_NAME		--| lot 34 (LRM 3.7.2) : compatibilite de la
    and then  CODI.EST_RECORD_DYNAMIQUE( BASE_REC )						--| contrainte d'un record dynamique controlee
  then												--| a l'elaboration du sous-type : objet d'essai
```

**Bloc à remplacer**

```ada
    DECLARATIONS.CODE_OBJET_DYNAMIQUE( TYPE_SPEC, LIST( D( SM_NORMALIZED_DSCRMT_S, TYPE_SPEC ) ),
				       SUR_LE_TAS => FALSE );
    PUT_LINE( tab & "DROP" );
```

**Bloc à insérer à la place**

```ada
    if  ( D( CD_COMPILED, BASE_REC ).PT = P  and then  D( CD_COMPILED, BASE_REC ).TY = DN_VIRGIN )	--| lot 93 : base privee pas encore completee
      or else  not DB( CD_COMPILED, BASE_REC )
    then
      DECLARATIONS.CONTROLER_COMPATIBILITE( TYPE_SPEC );						--| (SUBTYPE C IS P (2) dans la partie
    else												--| visible, cc3605a) : pas de patron -- les
    DECLARATIONS.CODE_OBJET_DYNAMIQUE( TYPE_SPEC, LIST( D( SM_NORMALIZED_DSCRMT_S, TYPE_SPEC ) ),	--| valeurs seules
				       SUR_LE_TAS => FALSE );
    PUT_LINE( tab & "DROP" );
    end if;
```

### CODE_SUBTYPE_DECL : enveloppe (noeud tableau partagé, copie d'instance)

**Ancre**

```ada

  end	CODE_COMPATIBILITE_BORNES;
	-------------------------


				--^^^^^^^^^^^^^^^^^--
```

**Bloc à remplacer**

```ada
  procedure			  CODE_SUBTYPE_DECL		( SUBTYPE_DECL :TREE )
  is				---------------------
```

**Bloc à insérer à la place**

```ada
  procedure			  CODE_SUBTYPE_DECL_1		( SUBTYPE_DECL :TREE );

			--^^^^^^^^^^^^^^^^^--
  procedure			  CODE_SUBTYPE_DECL		( SUBTYPE_DECL :TREE )
  is				---------------------
	--| Lot 93 : SUBTYPE S IS T, T tableau, sans contrainte -- le frontal ne renomme plus
	--| le noeud de T (cc1301a) : S partage le noeud, qui garde son niveau (les patrons
	--| de T sont lus a son niveau, cc3224a).  Comme le record (lot 33) et le scalaire
	--| (PARTAGE, lot 67).
    SUBTYPE_ID	: TREE		:= D( AS_SOURCE_NAME, SUBTYPE_DECL );
    TYPE_SPEC	: TREE		:= D( SM_TYPE_SPEC, SUBTYPE_ID );
    NIVEAU	: TREE;
  begin
    if  ( TYPE_SPEC.TY = DN_ARRAY  or else  TYPE_SPEC.TY = DN_CONSTRAINED_ARRAY )
      and then  D( XD_SOURCE_NAME, TYPE_SPEC ) /= SUBTYPE_ID
      and then  not ( D( CD_LEVEL, TYPE_SPEC ).PT = P  and then  D( CD_LEVEL, TYPE_SPEC ).TY = DN_VIRGIN )
    then
      NIVEAU := D( CD_LEVEL, TYPE_SPEC );
      CODE_SUBTYPE_DECL_1( SUBTYPE_DECL );
      D( CD_LEVEL, TYPE_SPEC, NIVEAU );
    else
      if  ( TYPE_SPEC.TY = DN_ARRAY  or else  TYPE_SPEC.TY = DN_CONSTRAINED_ARRAY			--| noeud jamais compile qui n'est pas
	  or else  TYPE_SPEC.TY in CLASS_SCALAR )
        and then  D( CD_LEVEL, TYPE_SPEC ).PT = P  and then  D( CD_LEVEL, TYPE_SPEC ).TY = DN_VIRGIN
        and then  D( XD_SOURCE_NAME, TYPE_SPEC ) /= SUBTYPE_ID					--| celui du type nomme (copie d'une
        and then  D( XD_SOURCE_NAME, TYPE_SPEC ).TY in CLASS_TYPE_NAME				--| instance, cc3224a) : il est au
        and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, TYPE_SPEC ) ) /= TYPE_SPEC			--| sous-type, qui le nomme
      then
        D( XD_SOURCE_NAME, TYPE_SPEC, SUBTYPE_ID );
      end if;
      CODE_SUBTYPE_DECL_1( SUBTYPE_DECL );
    end if;
  end	CODE_SUBTYPE_DECL;
	-----------------

			--^^^^^^^^^^^^^^^^^^^--
  procedure			  CODE_SUBTYPE_DECL_1		( SUBTYPE_DECL :TREE )
  is				---------------------
```

### Fin de CODE_SUBTYPE_DECL_1

**Ancre**

```ada
    end if;

    if  PARTAGE  then
      DI( CD_LEVEL, TYPE_SPEC, NIVEAU_PARTAGE );
    end if;

```

**Bloc à remplacer**

```ada
  end	  CODE_SUBTYPE_DECL;
```

**Bloc à insérer à la place**

```ada
  end	  CODE_SUBTYPE_DECL_1;
```


## `expander-declarations.adb`

### Constante non contrainte : intervalle nul L .. R

**Ancre**

```ada
	        elsif  CH.TY = DN_CHOICE_RANGE  then
		EXP1 := D( AS_EXP1, D( AS_DISCRETE_RANGE, CH ) );
		EXP2 := D( AS_EXP2, D( AS_DISCRETE_RANGE, CH ) );
		if  IS_STATIC_CHOICE_EXP( EXP1 )
		  and then  IS_STATIC_CHOICE_EXP( EXP2 )
		then
```

**Bloc à remplacer**

```ada
		  NOTE_CHOICE_VALUE( DI( SM_VALUE, EXP1 ) );
		  NOTE_CHOICE_VALUE( DI( SM_VALUE, EXP2 ) );
```

**Bloc à insérer à la place**

```ada
		  if  DI( SM_VALUE, EXP1 ) > DI( SM_VALUE, EXP2 )  then			--| lot 93 (LRM 4.3.2) : intervalle NUL,
		    MIN_CHOICE := DI( SM_VALUE, EXP1 );					--| choix unique -- bornes L .. R telles
		    MAX_CHOICE := DI( SM_VALUE, EXP2 );					--| quelles (c36174a : (10 .. 9 => 'Q'))
		  else
		    NOTE_CHOICE_VALUE( DI( SM_VALUE, EXP1 ) );
		    NOTE_CHOICE_VALUE( DI( SM_VALUE, EXP2 ) );
		  end if;
```

### Constante non contrainte : nombre de composants nul

**Ancre**

```ada
				-- RM83 4.3.2 : bornes = min/max des choix
				-- (couverture contigue garantie par sem).
	EMIT_LI( MIN_CHOICE );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & INFO_STR & "._FST_1" );
	EMIT_LI( MAX_CHOICE );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & INFO_STR & "._LST_1" );
```

**Bloc à remplacer**

```ada
	EMIT_LI( MAX_CHOICE - MIN_CHOICE + 1 );				-- COUNT
```

**Bloc à insérer à la place**

```ada
	if  MAX_CHOICE < MIN_CHOICE  then						-- COUNT (lot 93 : nul -> 0)
	  EMIT_LI( 0 );
	else
	  EMIT_LI( MAX_CHOICE - MIN_CHOICE + 1 );
	end if;
```

### Valeur initiale agrégat : bornes du patron local (CODE_AGGREGATE_INFO)

**Ancre**

```ada
	    else
	      COVAR_ALLOCATE;
	      if  CODI.DEBUG  then PUT( tab50 & "; array data aggregate" ); end if;
	      NEW_LINE;

	      PUT_LINE( tab &  "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
```

**Bloc à remplacer**

```ada
	      EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );
```

**Bloc à insérer à la place**

```ada
	      if  USE_LOCAL_TYPE_INFO  and then  TYPE_SPEC.TY = DN_CONSTRAINED_ARRAY  then		--| lot 93 : bornes du patron local
	        EXPRESSIONS.CODE_AGGREGATE_INFO( INIT_EXP, TYPE_SPEC, LOCAL_TYPE_INFO_STR );		--| (H evalue une fois, c32107a)
	      else
	        EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );
	      end if;
```

### Objet record : contrainte évaluée avant la valeur initiale

**Ancre**

```ada
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__MUTABLE" );
	  end;
	end if;

        elsif  INIT_EXP.TY = DN_AGGREGATE  then
```

**Bloc à remplacer**

```ada
	PUT_LINE( tab & "LA " & LVL_STR & ", " & VC_STR & "_disp" );					-- Adresse de debut data
	EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );
	if  CODI.CHECKS_ENABLED  and then  SOUS_TYPE_RECORD_CONTRAINT( TYPE_SPEC )  then		--| lot 91 (LRM 3.2.1, 3.7.2) : objet
	  PUT_LINE( tab & "LA " & LVL_STR & ", " & VC_STR & "_disp" );				--| d'un sous-type contraint, valeur
	  EXPRESSIONS.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES => TRUE );			--| agregat (c37209b)
	  PUT_LINE( tab & "DROP" );
	end if;
```

**Bloc à insérer à la place**

```ada
	declare
	  PRE	:constant STRING	:= EXPRESSIONS.PRE_EVALUER_CONTRAINTE( TYPE_SPEC );		--| lot 93 : contrainte d'abord (c32107a)
	begin
	PUT_LINE( tab & "LA " & LVL_STR & ", " & VC_STR & "_disp" );					-- Adresse de debut data
	EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );
	if  CODI.CHECKS_ENABLED  and then  SOUS_TYPE_RECORD_CONTRAINT( TYPE_SPEC )  then		--| lot 91 (LRM 3.2.1, 3.7.2) : objet
	  PUT_LINE( tab & "LA " & LVL_STR & ", " & VC_STR & "_disp" );				--| d'un sous-type contraint, valeur
	  EXPRESSIONS.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES => TRUE, PRE => PRE );		--| agregat (c37209b)
	  PUT_LINE( tab & "DROP" );
	end if;
	end;
```


## `expander-expressions-agregats-code_array_aggregate.adb`

### INDICES_DU_TYPE

**Ancre**

```ada
      FST_EXP	: TREE;
      LST_EXP	: TREE;
    end record;

    DIM_TBL	: array( 1 .. MAX_DIMS ) of DIM_INFO;
    NB_DIMS	: NATURAL := 0;
```

**Bloc à remplacer**

```ada
    IDX_BASE	: array( 1 .. MAX_DIMS ) of TREE;							--| lot 36 : sous-types d'indice du
```

**Bloc à insérer à la place**

```ada
    IDX_BASE	: array( 1 .. MAX_DIMS ) of TREE;
    INDICES_DU_TYPE	: BOOLEAN	:= FALSE;									--| lot 93 : IDX_BASE = contrainte du type							--| lot 36 : sous-types d'indice du
```

### Dimensions du composant hors du bloc info du type

**Ancre**

```ada

			--------------------
    procedure		COMPUTE_DYNAMIC_DIMS
    is			--------------------
    begin
      for  I  in  1 .. NB_DIMS  loop
```

**Bloc à remplacer**

```ada
        if  INFO_LOC'LENGTH > 0  then								--| lot 35 : bornes du bloc info
```

**Bloc à insérer à la place**

```ada
        if  INFO_LOC'LENGTH > 0  and then  I <= NB_MULTI  then					--| lot 35 : bornes du bloc info (lot 93 :
												--| dimensions du TYPE seulement ; celles du
												--| composant tableau suivent, c36174a)
```

### CHAINE_NUE (nouveau)

**Ancre**

```ada
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & STR_NAME( DEPTH ) );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );
    end	EMIT_ADVANCE_PTR;
	----------------

```

**Bloc à insérer après l'ancre**

```ada
			----------
    function		CHAINE_NUE	( E :TREE )	return TREE
    is			----------
      -- Lot 93 : ("ABC") -> "ABC" ; toute autre expression inchangee.
    begin
      if  E.TY = DN_PARENTHESIZED  and then  D( AS_EXP, E ).TY = DN_STRING_LITERAL  then
        return  D( AS_EXP, E );
      end if;
      return  E;
    end	CHAINE_NUE;
	----------

```

### Chaîne parenthésée en composant (tableau de tableaux)

**Ancre**

```ada
			--| blocs STR successifs), rognage '!' aveugle, symboles-poison
			--| dedupliques, deflist de "-" vide, HEAD leve.
			--| Copie en bloc : longueur = _STR_(DEPTH), taille du bloc des
			--| dimensions restantes deja posee par COMPUTE_DYNAMIC_DIMS
			--| (garde record symbolique comprise) ; source = @data par la
			--| regle unique n 112.
```

**Bloc à remplacer**

```ada
	if  COMP.TY = DN_STRING_LITERAL  and then  DEPTH + 1 = NB_DIMS				--| lot 36 : sous-agregat chaine de
	  and then  CODI.CHECKS_ENABLED  and then  LONGUEURS_SURES				--| la longueur de la dimension
	then
	  declare
	    CHN	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP ) );
```

**Bloc à insérer à la place**

```ada
	if  COMP.TY = DN_PARENTHESIZED  and then  D( AS_EXP, COMP ).TY = DN_STRING_LITERAL		--| lot 93 (LRM 4.3.2) : ("WHO") --
	  and then  DEPTH = NB_MULTI  and then  DEPTH + 1 = NB_DIMS  and then  CODI.CHECKS_ENABLED	--| bornes S'FIRST .., celles du
	then											--| composant sinon (c42007f, 1A)
	  declare
	    BI	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE,
					FULL_TYPE_VIEW( D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) ) ) ) ) ) );
	    B, BR	: TREE;
	  begin
	    if  not IS_EMPTY( BI )  then
	      POP( BI, B );
	      BR := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, B ) ) );
	      if  BR /= TREE_VOID  and then  BR.TY = DN_RANGE  then
	        CODE_DISCRETE_RANGE_BOUND( BR, IS_LAST => FALSE );
	        PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( DEPTH + 1 ) );
	        PUT_LINE( tab & "CNE" );
	        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      end if;
	    end if;
	  end;
	end if;
	if  CHAINE_NUE( COMP ).TY = DN_STRING_LITERAL  and then  DEPTH + 1 = NB_DIMS	--| lot 36 : sous-agregat chaine de
	  and then  CODI.CHECKS_ENABLED  and then  LONGUEURS_SURES				--| la longueur de la dimension
	then
	  declare
	    CHN	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, CHAINE_NUE( COMP ) ) );
```

### BORNE_INDICE : bornes du patron (local ou du type nommé)

**Ancre**

```ada
    is			-----------
      -- Lot 36 : empile S'FIRST ou S'LAST, S sous-type d'indice K du type de base.
      IDX_TYPE	: TREE		:= IDX_BASE( K );
      IDX_RANGE	: TREE;
      B		: TREE;
    begin
```

**Bloc à insérer après l'ancre**

```ada
      if  INDICES_DU_TYPE  and then  INFO_LOC'LENGTH > 0  and then  CONTEXTE.INFO_PATRON  then		--| lot 93 : sous-type d'indice = contrainte
        if  IS_LAST  then										--| du type, deja elaboree dans le patron
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._LST_" & IMAGE( K ) );		--| local (c32107a : pas de second appel
        else												--| de H)
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._FST_" & IMAGE( K ) );
        end if;
        return;
      elsif  INDICES_DU_TYPE
        and then  D( XD_SOURCE_NAME, FULL_TYPE_VIEW( TYPE_SPEC ) ).TY = DN_TYPE_ID			--| type NOMME : son patron
        and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, FULL_TYPE_VIEW( TYPE_SPEC ) ) ) = FULL_TYPE_VIEW( TYPE_SPEC )
      then
        PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, FULL_TYPE_VIEW( TYPE_SPEC ) ) ) & ", " );
        CODI.REGIONS_PATH( D( XD_SOURCE_NAME, FULL_TYPE_VIEW( TYPE_SPEC ) ) );
        if  IS_LAST  then
	PUT_LINE( TYPE_INFO_STR( FULL_TYPE_VIEW( TYPE_SPEC ) ) & "._LST_" & IMAGE( K ) );
        else
	PUT_LINE( TYPE_INFO_STR( FULL_TYPE_VIEW( TYPE_SPEC ) ) & "._FST_" & IMAGE( K ) );
        end if;
        return;
      end if;
```

### INDICE_STATIQUE, CONTROLE_1D_STATIQUE (nouveaux)

**Ancre**

```ada
      else
        CODE_DISCRETE_RANGE_BOUND( IDX_RANGE, IS_LAST );
      end if;
    end	BORNE_INDICE;
	------------

```

**Bloc à insérer après l'ancre**

```ada
			--------------
    procedure		INDICE_STATIQUE	( K :NATURAL;  BAS, HAUT :out INTEGER;  OK :out BOOLEAN )
    is			--------------
      -- Lot 93 : bornes statiques du sous-type d'indice K (OK sinon FALSE).
      IDX_TYPE	: TREE		:= IDX_BASE( K );
      IDX_RANGE	: TREE;
      V		: INTEGER;
      LU		: BOOLEAN	:= TRUE;

      procedure	UNE	( B :TREE )
      is
        SV	: TREE;
      begin
        V := 0;
        if  B.TY = DN_ENUMERATION_ID  or else  B.TY = DN_CHARACTER_ID  then
	V := DI( SM_POS, B );
        else
	SV := CODI.VALEUR_OU_VIDE( B );
	if  SV /= TREE_VOID  and then  SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL  then
	  V := DI( SM_VALUE, B );
	else
	  LU := FALSE;
	end if;
        end if;
      end	UNE;
    begin
      BAS := 0;  HAUT := 0;  OK := FALSE;
      if  IDX_TYPE.TY = DN_INDEX  then
        IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
      end if;
      IDX_RANGE := D( SM_RANGE, CODI.VUE_COMPLETE( IDX_TYPE ) );
      if  IDX_RANGE = TREE_VOID  or else  IDX_RANGE.TY /= DN_RANGE  then
        return;
      end if;
      UNE( D( AS_EXP1, IDX_RANGE ) );  BAS := V;
      UNE( D( AS_EXP2, IDX_RANGE ) );  HAUT := V;
      OK := LU;
    end	INDICE_STATIQUE;
	--------------

			------------------
    function		CONTROLE_1D_STATIQUE	( CH :TREE;  DEPTH :NATURAL )	return BOOLEAN
    is			------------------
      -- Lot 93 (LRM 4.3.2, c36004a) : une dimension -- choix et sous-type d'indice
      -- statiques : decide ici (BRA ce_raise_ si hors du sous-type), rend TRUE ; sinon
      -- FALSE, et le controle se fait a l'execution comme en multidimensionnel.
      LO, HI, ILO, IHI	: INTEGER;
      OK1, OK2		: BOOLEAN;
      IDX		: TREE		:= IDX_BASE( DEPTH );
    begin
      if  IDX.TY = DN_INDEX  then
        IDX := D( SM_TYPE_SPEC, IDX );
      end if;
      IDX := CODI.VUE_COMPLETE( IDX );
      if  D( CD_IMPL_SIZE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, IDX ) ) ) = TREE_VOID			--| bornes rangees en D : un indice de
        or else  DI( CD_IMPL_SIZE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, IDX ) ) ) > 32			--| plus de 32 bits n'est pas controle
      then												--| (c64103c, comme le lot 87)
        return  TRUE;
      end if;
      BORNES_CHOIX( CH, LO, HI, OK1 );
      INDICE_STATIQUE( DEPTH, ILO, IHI, OK2 );
      if  not ( OK1  and then  OK2 )  then
        return  FALSE;
      end if;
      if  LO <= HI  and then  ( LO < ILO  or else  HI > IHI )  then
        PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
      end if;
      return  TRUE;
    end	CONTROLE_1D_STATIQUE;
	------------------

```

### Choix intervalle : contrôle d'indice en une dimension aussi

**Ancre**

```ada
	CODE_BOUND( D( AS_EXP2, RNG ) );
	CODE_BOUND( D( AS_EXP1, RNG ) );
        else											--| X'RANGE, marque de sous-type
	CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
	CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
        end if;
```

**Bloc à remplacer**

```ada
        if  CODI.CHECKS_ENABLED  and then  NB_MULTI > 1  and then  DEPTH <= NB_MULTI  then	--| lot 36 : bornes dans le sous-type
```

**Bloc à insérer à la place**

```ada
        if  CODI.CHECKS_ENABLED  and then  DEPTH <= NB_MULTI					--| lot 36 : bornes dans le sous-type
	and then  ( NB_MULTI > 1  or else  not CONTROLE_1D_STATIQUE( CH, DEPTH ) )		--| lot 93 : une dimension aussi
        then
```

### Choix simple : contrôle d'indice en une dimension aussi

**Ancre**

```ada
        PUT_LINE( tab & "LD  " & LVL_STR & ", " & EMIS_NAME( DEPTH ) );
        PUT_LINE( tab & "SUB" );

      else
        -- Single discrete choice.
        if  CAPTURE												--| lot 36 : valeur evaluee une fois :
```

**Bloc à remplacer**

```ada
	or else  ( CODI.CHECKS_ENABLED  and then  NB_MULTI > 1  and then  DEPTH <= NB_MULTI )	--| borne du premier choix, et
        then													--| appartenance au sous-type d'indice
	if  PRE_INDEX( CH ) > 0  then										--| lot 53 : deja evalue
	  PRE_BORNE( PRE_INDEX( CH ), IS_LAST => FALSE );
	else
	  CODE_EXP( D( AS_EXP, CH ) );
	end if;
	PUT_LINE( tab & "DUP" );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_HI", DEPTH ) );
	if  CODI.CHECKS_ENABLED  and then  NB_MULTI > 1  and then  DEPTH <= NB_MULTI  then
```

**Bloc à insérer à la place**

```ada
	or else  ( CODI.CHECKS_ENABLED  and then  DEPTH <= NB_MULTI						--| borne du premier choix, et
		 and then  ( NB_MULTI > 1  or else  not CONTROLE_1D_STATIQUE( CH, DEPTH ) ) )		--| appartenance au sous-type d'indice
        then													--| (lot 93 : une dimension aussi)
	if  PRE_INDEX( CH ) > 0  then										--| lot 53 : deja evalue
	  PRE_BORNE( PRE_INDEX( CH ), IS_LAST => FALSE );
	else
	  CODE_EXP( D( AS_EXP, CH ) );
	end if;
	PUT_LINE( tab & "DUP" );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_HI", DEPTH ) );
	if  CODI.CHECKS_ENABLED  and then  DEPTH <= NB_MULTI  then
```

### Sous-types d'indice d'une définition de tableau contraint

**Ancre**

```ada
    end if;

    COLLECT_DIMENSIONS( AGGREGATE, TYPE_SPEC );
    declare											--| lot 36 : sous-types d'indice du
      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) ) );	--| type tableau lui-meme (pas
      IDX	: TREE;										--| d'un composant tableau)
```

**Bloc à remplacer**

```ada
    begin
      while  not IS_EMPTY( IDX_S )  and then  NB_MULTI < MAX_DIMS  loop
        POP( IDX_S, IDX );
        NB_MULTI := NB_MULTI + 1;
        IDX_BASE( NB_MULTI ) := IDX;
      end loop;
```

**Bloc à insérer à la place**

```ada
      BASE	: TREE		:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) );
      NOM	: TREE		:= D( XD_SOURCE_NAME, BASE );
    begin
      if  NOM /= TREE_VOID  and then  NOM.TY = DN_TYPE_ID						--| lot 93 (LRM 3.6, c36004a) : TYPE A IS
        and then  D( SM_TYPE_SPEC, NOM ) /= BASE							--| ARRAY (1 .. 3) -- la base anonyme a
        and then  FULL_TYPE_VIEW( D( SM_TYPE_SPEC, NOM ) ).TY = DN_CONSTRAINED_ARRAY			--| pour sous-types d'indice ceux de la
      then												--| contrainte, pas INTEGER
        IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, NOM ) ) ) );
        INDICES_DU_TYPE := TRUE;
      end if;
      while  not IS_EMPTY( IDX_S )  and then  NB_MULTI < MAX_DIMS  loop
        POP( IDX_S, IDX );
        NB_MULTI := NB_MULTI + 1;
        IDX_BASE( NB_MULTI ) := IDX;
      end loop;
      if  not INDICES_DU_TYPE  and then  FULL_TYPE_VIEW( TYPE_SPEC ).TY = DN_CONSTRAINED_ARRAY  then	--| lot 93 : base ANONYME d'un sous-type
        declare											--| anonyme (A : ARRAY (1 .. H) OF T) : ses
	CS	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, FULL_TYPE_VIEW( TYPE_SPEC ) ) );	--| sous-types d'indice SONT la contrainte
	CI	: TREE;										--| (memes intervalles) -- bornes lues
	K	: NATURAL	:= 0;									--| dans _FST_K, pas reevaluees (c32107a)
	PAREIL	: BOOLEAN	:= NB_MULTI > 0;

	function  INTERV	( T :TREE )	return TREE	is
	  X	: TREE	:= T;
	begin
	  if  X.TY = DN_INDEX  then  X := D( SM_TYPE_SPEC, X );  end if;
	  return  D( SM_RANGE, CODI.VUE_COMPLETE( X ) );
	end	INTERV;
        begin
	while  not IS_EMPTY( CS )  and then  K < NB_MULTI  loop
	  POP( CS, CI );
	  K := K + 1;
	  if  INTERV( CI ) /= INTERV( IDX_BASE( K ) )  then
	    PAREIL := FALSE;
	  end if;
	end loop;
	INDICES_DU_TYPE := PAREIL  and then  K = NB_MULTI;
        end;
      end if;
```


## `expander-expressions-agregats.adb`

### CONTEXTE_AGREGAT : champ INFO_PATRON

**Ancre**

```ada
    APPARTENANCE		: BOOLEAN;
    INFO_VAR		: STRING( 1 .. 64 );
    INFO_LEN		: NATURAL;
    INFO_CTX		: BOOLEAN;
    CHOIX		: TABLE_CHOIX;
    PARENTHESE		: BOOLEAN;								--| lot 92 : ((agregat)) (LRM 4.3.2)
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
    C.PARENTHESE := FALSE;
```

**Bloc à insérer à la place**

```ada
    INFO_PATRON		: BOOLEAN;								--| lot 93 : INFO = patron du sous-type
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
    C.INFO_PATRON := FALSE;
```

### BORNES_CHOIX.VALEUR : valeur au-delà de 32 bits

**Ancre**

```ada
      SV := D( SM_VALUE, E );
      if  SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL  then
        V := DI( SM_VALUE, E );  LU := TRUE;
      elsif  SV.TY = DN_NUM_VAL  then
        V := INTEGER'VALUE( PRINT_NUM( SV ) );  LU := TRUE;
      end if;
```

**Bloc à insérer après l'ancre**

```ada
    exception
      when  CONSTRAINT_ERROR =>								--| lot 93 : valeur au-dela de 32 bits
        V := 0;  LU := FALSE;									--| (c64103c) : non statique ici
```

### CODE_AGGREGATE_INFO (nouveau)

**Ancre**

```ada
  begin
    CODE_AGGREGATE_CTX( AGGREGATE, TYPE_SPEC, DST_SLICE_RANGE, SANS_CONTEXTE );
  end	CODE_AGGREGATE;
	--------------


```

**Bloc à insérer après l'ancre**

```ada
				-------------------
  procedure			CODE_AGGREGATE_INFO	( AGGREGATE, TYPE_SPEC :TREE;  INFO :STRING )
  is				-------------------
	--| Lot 93 (LRM 3.2.1, c32107a) : agregat valeur initiale d'un objet de sous-type
	--| anonyme (A : ARRAY (1 .. H) OF T := (...)) -- bornes lues dans le patron local
	--| INFO deja elabore (contrainte applicable), pas reevaluees (H une seule fois).
    C	: CONTEXTE_AGREGAT	:= SANS_CONTEXTE;
  begin
    if  INFO'LENGTH = 0  or else  INFO'LENGTH > C.INFO_VAR'LENGTH  then
      CODE_AGGREGATE_CTX( AGGREGATE, TYPE_SPEC, TREE_VOID, C );
      return;
    end if;
    C.INFO_VAR( 1 .. INFO'LENGTH ) := INFO;
    C.INFO_LEN := INFO'LENGTH;
    C.INFO_CTX := TRUE;
    C.INFO_PATRON := TRUE;
    CODE_AGGREGATE_CTX( AGGREGATE, TYPE_SPEC, TREE_VOID, C );
  end	CODE_AGGREGATE_INFO;
	-------------------


```

### CONTROLE_BAS_PARENTHESE (nouveau)

**Ancre**

```ada
	      CODI.POSER_REC_COURANT( SAUVE_LVL, SAUVE_NOM );
	    else
	      CODI.OTER_REC_COURANT;
	    end if;
	  end	CONTROLER_CONTRAINTE_COMPOSANT;
		------------------------------
```

**Bloc à insérer après l'ancre**

```ada

			-----------------------
	  procedure	CONTROLE_BAS_PARENTHESE
	  is		-----------------------
		--| Lot 93 : composant tableau contraint, valeur ((positionnel)) ou ("chaine") entre
		--| parentheses (LRM 4.3.2) : ses bornes partent de S'FIRST, S sous-type d'indice de
		--| la base, et doivent etre celles du composant (pas de glissement, LRM 4.3.1).
	    CT		: TREE		:= FULL_TYPE_VIEW( COMP_TYPE );
	    IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, CT ) );
	    BI		: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, CT ) ) ) );
	    IDX, B, RNG, BR	: TREE;
	  begin
	    if  not CODI.CHECKS_ENABLED  or else  CT.TY /= DN_CONSTRAINED_ARRAY
	      or else  IS_EMPTY( IDX_S )  or else  IS_EMPTY( BI )
	    then
	      return;
	    end if;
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
	  end	CONTROLE_BAS_PARENTHESE;
		-----------------------
```

### Composant ((positionnel)) : CONTROLE_BAS_PARENTHESE

**Ancre**

```ada
	  PUT_LINE( tab & "DUP" );
	  PUT( tab & "LVA" & tab & ", " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );

	  if  COMP_EXP.TY = DN_AGGREGATE  then
```

**Bloc à remplacer**

```ada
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
```

**Bloc à insérer à la place**

```ada
	    if  PARENTH  and then  FULL_TYPE_VIEW( COMP_TYPE ).TY = DN_CONSTRAINED_ARRAY  then		--| lot 92 (LRM 4.3.2) : composant
	      declare										--| ((positionnel)) -- borne basse
	        SEQ	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, COMP_EXP ) );		--| S'FIRST du sous-type d'indice
	        ASSOC	: TREE;									--| (c43205f, F2)
	        POSIT	: BOOLEAN	:= not IS_EMPTY( SEQ );
	      begin
	        while  not IS_EMPTY( SEQ )  loop
		POP( SEQ, ASSOC );
		if  ASSOC.TY = DN_NAMED  then  POSIT := FALSE;  end if;
	        end loop;
	        if  POSIT  then
		CONTROLE_BAS_PARENTHESE;
```

### Composant ("chaîne") parenthésée : CONTROLE_BAS_PARENTHESE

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
	      if  COMP_EXP.TY = DN_STRING_LITERAL  then							--| lot 92 : nom UNIQUE -- P | R => "ABC"
```

**Bloc à insérer à la place**

```ada
	      if  COMP_EXP.TY = DN_PARENTHESIZED  and then  D( AS_EXP, COMP_EXP ).TY = DN_STRING_LITERAL  then	--| lot 93 : ("WHY") -- bornes
	        CONTROLE_BAS_PARENTHESE;								--| S'FIRST .. (c42007f, 2A)
	        CODE_DOUBLET_LITTERAL( D( AS_EXP, COMP_EXP ), "STRCMP_" & NEW_LABEL );
	      elsif  COMP_EXP.TY = DN_STRING_LITERAL  then						--| lot 92 : nom UNIQUE -- P | R => "ABC"
```


## `expander-expressions-attributs.adb`

### MANTISSE_DYNAMIQUE : commentaire, règle du lot 93

**Ancre**

```ada


		------------------
    procedure	MANTISSE_DYNAMIQUE	( DEFN, SPEC :TREE;  LARGE :BOOLEAN;  FAIT :out BOOLEAN )
    is		------------------
	--| Lot 92 (LRM 3.5.9, 3.5.10) : T'MANTISSA / T'LARGE d'un fixe a bornes dynamiques.
```

**Bloc à remplacer**

```ada
	--| Comme le frontal (GET_FIXED_MANTISSA) : B minimal avec (M - r) / r <= 2**B, soit
	--| M <= r * (2**B + 1), M = max( |FST|, |LST| ) en smalls, r = small modele / small.
```

**Bloc à insérer à la place**

```ada
	--| Comme le frontal (GET_FIXED_MANTISSA, lot 93) : B >= 1 minimal avec (M - r) / r
	--| <= 2**B - 1, soit M <= r * 2**B, M = max( |FST|, |LST| ) en smalls, r = small
	--| modele / small.
```

### MANTISSE_DYNAMIQUE : M <= r * 2**B

**Ancre**

```ada
      MODELE_RAPPORT( SPEC, R, MSN, MSD );
      FAIT := R > 0;
      if  R <= 0  then  return;  end if;
      PUT_LINE( "VAR " & B & ", Q" );
      PUT_LINE( "VAR " & P & ", Q" );
      MAX_ABS_BORNES( DEFN, SPEC, M );
```

**Bloc à remplacer**

```ada
      PUT_LINE( tab & "LI" & tab & "0" );
      PUT_LINE( tab & "SQ" & tab & LVL & ", " & B );
      PUT_LINE( tab & "LI" & tab & "1" );
      PUT_LINE( tab & "SQ" & tab & LVL & ", " & P );
      PUT_LINE( L_BCL & ':' );							-- tant que M > r * (P + 1)
      PUT_LINE( tab & "LQ" & tab & LVL & ", " & M );
      PUT_LINE( tab & "LQ" & tab & LVL & ", " & P );
      PUT_LINE( tab & "INC" );
```

**Bloc à insérer à la place**

```ada
      PUT_LINE( tab & "LI" & tab & "1" );
      PUT_LINE( tab & "SQ" & tab & LVL & ", " & B );
      PUT_LINE( tab & "LI" & tab & "2" );
      PUT_LINE( tab & "SQ" & tab & LVL & ", " & P );
      PUT_LINE( L_BCL & ':' );							-- tant que M > r * P (P = 2**B)
      PUT_LINE( tab & "LQ" & tab & LVL & ", " & M );
      PUT_LINE( tab & "LQ" & tab & LVL & ", " & P );
```


## `expander-expressions-controles.adb`

### CODE_RECORD_CONSTRAINT_CHECK : paramètre PRE

**Ancre**

```ada
    end;
  end	CODE_VALEUR_DISCRIMINANT;
	------------------------


			----------------------------
```

**Bloc à remplacer**

```ada
  procedure		CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE )
  is			----------------------------
```

**Bloc à insérer à la place**

```ada
  procedure		CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE;  PRE :STRING := "" )
  is			----------------------------
	--| Lot 93 : PRE /= "" -- valeurs de la contrainte deja evaluees (PRE_EVALUER_CONTRAINTE),
	--| relues dans PRE_1, PRE_2... au lieu d'etre reevaluees (c32107a).
```

### CODE_RECORD_CONSTRAINT_CHECK : compteur

**Ancre**

```ada
      EXP_S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
      EXP	: TREE;
      DECL_S	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID	: TREE;
```

**Bloc à insérer après l'ancre**

```ada
      K	: NATURAL	:= 0;
```

### CODE_RECORD_CONSTRAINT_CHECK : valeurs relues ; PRE_EVALUER_CONTRAINTE (nouveau)

**Ancre**

```ada
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
        while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
	POP( ID_S, ID );
	POP( EXP_S, EXP );
```

**Bloc à remplacer**

```ada
	PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", " & OBJ & ", " );
	REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
	CODE_VALEUR_DISCRIMINANT( C, TREE_VOID, ID, EXP );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
      end loop;
    end;
  end	CODE_RECORD_CONSTRAINT_CHECK;
	----------------------------


```

**Bloc à insérer à la place**

```ada
	K := K + 1;
	PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", " & OBJ & ", " );
	REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
	if  PRE'LENGTH > 0  then
	  PUT_LINE( tab & "LQ" & tab & LVL & ", " & PRE & '_' & IMAGE( K ) );
	else
	  CODE_VALEUR_DISCRIMINANT( C, TREE_VOID, ID, EXP );
	end if;
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
      end loop;
    end;
  end	CODE_RECORD_CONSTRAINT_CHECK;
	----------------------------


			----------------------
  function		PRE_EVALUER_CONTRAINTE	( TYPE_SPEC :TREE )	return STRING
  is			----------------------
	--| Lot 93 (LRM 3.2.1, 3.3.2, c32107a) : X : REC (G * 100) := (...) -- l'indication
	--| de sous-type est elaboree AVANT la valeur initiale : valeurs de la contrainte
	--| (non statiques) evaluees ici, une fois, dans <PRE>_1, _2... ; rend PRE, ou ""
	--| si rien a pre-evaluer (contrainte statique ou elaboree avec son sous-type).
    C		: TREE		:= FULL_TYPE_VIEW( TYPE_SPEC );
    BASE_REC	: TREE;
    EXP_S	: SEQ_TYPE;
    EXP		: TREE;
    DYN		: BOOLEAN	:= FALSE;
  begin
    if  not CODI.CHECKS_ENABLED  or else  C.TY /= DN_CONSTRAINED_RECORD  then
      return  "";
    end if;
    BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, C ) );
    while  BASE_REC.TY = DN_CONSTRAINED_RECORD  loop
      BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
    end loop;
    if  BASE_REC.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( BASE_REC )
      or else  ( D( XD_SOURCE_NAME, C ).TY = DN_SUBTYPE_ID					--| sous-type NOMME : contrainte elaboree
	       and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, C ) ) = C )			--| avec lui
    then
      return  "";
    end if;
    EXP_S := LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
    while  not IS_EMPTY( EXP_S )  loop
      POP( EXP_S, EXP );
      if  CODI.VALEUR_OU_VIDE( EXP ) = TREE_VOID  then
        DYN := TRUE;
      end if;
    end loop;
    if  not DYN  then
      return  "";
    end if;
    declare
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      PRE	:constant STRING	:= "__PRC" & LABEL_STR( NEW_LABEL );
      DECL_S	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID	: TREE;
      K	: NATURAL	:= 0;
    begin
      EXP_S := LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
        while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
	POP( ID_S, ID );
	POP( EXP_S, EXP );
	K := K + 1;
	PUT_LINE( "VAR " & PRE & '_' & IMAGE( K ) & ", Q" );
	CODE_VALEUR_DISCRIMINANT( C, TREE_VOID, ID, EXP );
	PUT_LINE( tab & "SQ" & tab & LVL & ", " & PRE & '_' & IMAGE( K ) );
        end loop;
      end loop;
      return  PRE;
    end;
  end	PRE_EVALUER_CONTRAINTE;
	----------------------


```


## `expander-expressions.adb`

### Spécifications : PRE, PRE_EVALUER_CONTRAINTE ; CODE_AGGREGATE_INFO

**Ancre**

```ada
    procedure CODE_CONTROLE_TYPE_DE_BASE	( RES_TYPE :TREE;
					  EXCEPTION_LBL :STRING := "STANDARD.ne_raise_";
					  DISCRET :BOOLEAN := FALSE;
					  OCTETS_PERMIS :BOOLEAN := FALSE );
    procedure ELABORER_DISCRIMINANTS	( C :TREE );
    procedure CODE_VALEUR_DISCRIMINANT	( C, ACCES, DISCR_ID, EXP :TREE );
```

**Bloc à remplacer**

```ada
    procedure CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE );

  end	CONTROLES;
	---------

			--------
  package			AGREGATS
			--------
  is

    procedure CODE_AGGREGATE		( AGGREGATE, TYPE_SPEC :TREE;
					  DST_SLICE_RANGE :TREE := TREE_VOID );
```

**Bloc à insérer à la place**

```ada
    procedure CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE;  PRE :STRING := "" );
    function  PRE_EVALUER_CONTRAINTE	( TYPE_SPEC :TREE )	return STRING;

  end	CONTROLES;
	---------

			--------
  package			AGREGATS
			--------
  is

    procedure CODE_AGGREGATE		( AGGREGATE, TYPE_SPEC :TREE;
					  DST_SLICE_RANGE :TREE := TREE_VOID );
    procedure CODE_AGGREGATE_INFO		( AGGREGATE, TYPE_SPEC :TREE;  INFO :STRING );		--| lot 93
```

### Enveloppes CODE_VALEUR_STATIQUE (exportée)

**Ancre**

```ada
  is			--------------------
  begin
    return  FIXES.VALEUR_FIXE_STATIQUE( EXP, FIXED_TYPE );
  end	VALEUR_FIXE_STATIQUE;


```

**Bloc à insérer après l'ancre**

```ada
  procedure		CODE_VALEUR_STATIQUE	( VALUE, CIBLE :TREE )				--| lot 93 : exportee
  is
  begin
    FIXES.CODE_VALEUR_STATIQUE( VALUE, CIBLE );
  end	CODE_VALEUR_STATIQUE;


```

### Enveloppes CODE_RECORD_CONSTRAINT_CHECK, PRE_EVALUER_CONTRAINTE, CODE_AGGREGATE_INFO

**Ancre**

```ada
  is			------------------------
  begin
    CONTROLES.CODE_VALEUR_DISCRIMINANT( C, ACCES, DISCR_ID, EXP );
  end	CODE_VALEUR_DISCRIMINANT;

			----------------------------
```

**Bloc à remplacer**

```ada
  procedure		CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE )
  is			----------------------------
  begin
    CONTROLES.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES );
  end	CODE_RECORD_CONSTRAINT_CHECK;


	-- AGREGATS

			--------------
  procedure		CODE_AGGREGATE	( AGGREGATE, TYPE_SPEC :TREE;
						  DST_SLICE_RANGE :TREE := TREE_VOID )
  is			--------------
  begin
    AGREGATS.CODE_AGGREGATE( AGGREGATE, TYPE_SPEC, DST_SLICE_RANGE );
  end	CODE_AGGREGATE;

```

**Bloc à insérer à la place**

```ada
  procedure		CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE;  PRE :STRING := "" )
  is			----------------------------
  begin
    CONTROLES.CODE_RECORD_CONSTRAINT_CHECK( TYPE_SPEC, DONNEES, PRE );
  end	CODE_RECORD_CONSTRAINT_CHECK;

  function		PRE_EVALUER_CONTRAINTE	( TYPE_SPEC :TREE )	return STRING			--| lot 93
  is
  begin
    return  CONTROLES.PRE_EVALUER_CONTRAINTE( TYPE_SPEC );
  end	PRE_EVALUER_CONTRAINTE;


	-- AGREGATS

			--------------
  procedure		CODE_AGGREGATE	( AGGREGATE, TYPE_SPEC :TREE;
						  DST_SLICE_RANGE :TREE := TREE_VOID )
  is			--------------
  begin
    AGREGATS.CODE_AGGREGATE( AGGREGATE, TYPE_SPEC, DST_SLICE_RANGE );
  end	CODE_AGGREGATE;

			-------------------
  procedure		CODE_AGGREGATE_INFO	( AGGREGATE, TYPE_SPEC :TREE;  INFO :STRING )	--| lot 93
  is			-------------------
  begin
    AGREGATS.CODE_AGGREGATE_INFO( AGGREGATE, TYPE_SPEC, INFO );
  end	CODE_AGGREGATE_INFO;

```

### NOM_DESIGNATEUR (nouveau)

**Ancre**

```ada
	end if;
        end loop;

      end	ROOT_RECORD;
	-----------

```

**Bloc à remplacer**

```ada
		------------------
      procedure	PROCESS_DESIGNATOR
      is		------------------

        DESIGNATOR		: TREE		:= D( AS_DESIGNATOR, SELECTED );
        DESIGNATOR_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, DESIGNATOR ) );
        DESIGNATOR_DEFN	: TREE		:= D( SM_DEFN, DESIGNATOR );
```

**Bloc à insérer à la place**

```ada
		---------------
      function	NOM_DESIGNATEUR	( DESIGNATOR, DEFN :TREE )	return STRING
      is		---------------
	--| Lot 93 (LRM 12.3.2, cc3240a) : X.A, A discriminant d'un formel prive dont
	--| l'actuel nomme autrement le discriminant correspondant (REC (L)) -- la copie
	--| designe le discriminant de l'actuel : son nom, pas celui ecrit.
      begin
        if  DEFN /= TREE_VOID  and then  ( DEFN.TY = DN_DISCRIMINANT_ID  or else  DEFN.TY = DN_COMPONENT_ID )  then
	return  PRINT_NAME( D( LX_SYMREP, DEFN ) );
        end if;
        return  PRINT_NAME( D( LX_SYMREP, DESIGNATOR ) );
      end	NOM_DESIGNATEUR;
	---------------

		------------------
      procedure	PROCESS_DESIGNATOR
      is		------------------

        DESIGNATOR		: TREE		:= D( AS_DESIGNATOR, SELECTED );
        DESIGNATOR_DEFN	: TREE		:= D( SM_DEFN, DESIGNATOR );
        DESIGNATOR_STR	:constant STRING	:= NOM_DESIGNATEUR( DESIGNATOR, DESIGNATOR_DEFN );
```

### P.C composite en contexte adresse : @données

**Ancre**

```ada
			--| (TR.PROLOGUE_SIZE = octets d'info_ptr, placement STR incoherent
			--| P2B/P3 sur ADA_COMP).  Scalaires : LI inchange.
	    PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, DESIGNATOR_DEFN ) ) & ", " );
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR & "_disp" );
	  end if;
```

**Bloc à insérer après l'ancre**

```ada
	elsif  not ( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DESIGNATOR_DEFN ) ).TY in CLASS_SCALAR		--| lot 93 : P.C composite en contexte
		     or else  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DESIGNATOR_DEFN ) ) ) )	--| adresse : @donnees, comme P.V
	then												--| (c74209a : P.C actuel par defaut)
	  PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, DESIGNATOR_DEFN ) ) & ", " );
	  REGIONS_PATH( DESIGNATOR_DEFN );
	  PUT_LINE( DESIGNATOR_STR & "_disp" );
```

### P.'C' : sa position

**Ancre**

```ada
	if  not IS_SOURCE  then									-- pas d'objet, pas d'adresse (n 96)
	  PUT_LINE( "; CODE_SELECTED : adresse d'un nombre nomme / litteral d'enumeration" );
	  raise PROGRAM_ERROR;
	end if;
	FIXES.CODE_VALEUR_STATIQUE( D( SM_VALUE, DESIGNATOR ), D( SM_EXP_TYPE, DESIGNATOR ) );		--| lot 73 : SYSTEM.TICK, SYSTEM.MIN_INT

```

**Bloc à insérer après l'ancre**

```ada
        elsif  DESIGNATOR_DEFN.TY = DN_CHARACTER_ID  then							--| lot 93 : P.'C' (c41320a) -- sa
	PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, DESIGNATOR_DEFN ) ) );				--| position, comme 'C' direct

```


## `expander-instructions.adb`

### AGREGAT_POSITIONNEL (nouveau)

**Ancre**

```ada
        end loop;
      end loop;
    end	CONTROLE_BORNES_FORMEL;
	----------------------


```

**Bloc à insérer après l'ancre**

```ada
			-------------------
    function		AGREGAT_POSITIONNEL	( AGG :TREE )	return BOOLEAN
    is			-------------------
	--| Lot 93 : agregat sans association nommee (ni others).
      SEQ	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
      ASSOC	: TREE;
    begin
      if  IS_EMPTY( SEQ )  then
        return  FALSE;
      end if;
      while  not IS_EMPTY( SEQ )  loop
        POP( SEQ, ASSOC );
        if  ASSOC.TY = DN_NAMED  then
	return  FALSE;
        end if;
      end loop;
      return  TRUE;
    end	AGREGAT_POSITIONNEL;
	-------------------

```

### Appel par un renommage : contrainte du formel appelé

**Ancre**

```ada
	    and then  CODI.FULL_TYPE_VIEW( TYPE_SPEC ).TY = DN_ARRAY					--| type par la base ANONYME du type
	    and then  D( SM_TYPE_SPEC, TYPE_NAME ) /= TYPE_SPEC						--| tableau contraint (jamais compilee :
	  then												--| c61008a, c74302b) : contrainte du
	    EXPRESSIONS.CODE_ARRAY_OPERAND( ACT_PRM, ANONYMOUS_STR,					--| formel applicable (LRM 4.3.2)
				      CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ),
				      CONTRAINTE_APPLICABLE => TRUE );
```

**Bloc à insérer après l'ancre**

```ada
	  elsif  not QUALIFIE										--| lot 93 (LRM 8.5, c85013a) : appel par
	    and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_CONSTRAINED_ARRAY		--| un renommage -- le frontal a type
	    and then  CODI.FULL_TYPE_VIEW( TYPE_SPEC ).TY = DN_CONSTRAINED_ARRAY				--| l'agregat par le formel du RENOMMANT
	    and then  CODI.FULL_TYPE_VIEW( TYPE_SPEC ) /= CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) )	--| (STA2) ; la contrainte applicable
	    and then  AGREGAT_POSITIONNEL( ACT_PRM )							--| est celle du formel appele (STA1) --
	  then												--| positionnel seulement (choix nommes :
												--| leurs bornes, c61008a)
	    EXPRESSIONS.CODE_ARRAY_OPERAND( ACT_PRM, ANONYMOUS_STR,
				      CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ),
				      CONTRAINTE_APPLICABLE => TRUE );
```


## `expander-structures.adb`

### Sous-unité : niveau des paramètres des sous-programmes englobants

**Ancre**

```ada
	  then
	    return;
	  end if;
	  R := D( XD_REGION, R );
	end loop;
        end;
```

**Bloc à insérer après l'ancre**

```ada
        declare										--| lot 93 (c64005d) : parametres des sous-
	R	: TREE	:= D( XD_REGION, FIRST_DECL_ID );					--| programmes englobants (P.L dans une
	G, N	: SEQ_TYPE;									--| sous-unite de P) : leur niveau est
	SEC, ID	: TREE;									--| celui du corps de P, non relu de la
        begin										--| bibliotheque pour les ids de la souche
	while  R /= TREE_VOID  and then  R.TY in CLASS_DEF_NAME  loop
	  if  ( R.TY = DN_PROCEDURE_ID  or else  R.TY = DN_FUNCTION_ID )
	    and then  not ( D( CD_LEVEL, R ).PT = P  and then  D( CD_LEVEL, R ).TY = DN_VIRGIN )
	    and then  D( SM_SPEC, R ) /= TREE_VOID
	  then
	    G := LIST( D( AS_PARAM_S, D( SM_SPEC, R ) ) );
	    while  not IS_EMPTY( G )  loop
	      POP( G, SEC );
	      N := LIST( D( AS_SOURCE_NAME_S, SEC ) );
	      while  not IS_EMPTY( N )  loop
	        POP( N, ID );
	        if  D( CD_LEVEL, ID ).PT = P  and then  D( CD_LEVEL, ID ).TY = DN_VIRGIN  then
		DI( CD_LEVEL, ID, DI( CD_LEVEL, R ) );
	        end if;
	      end loop;
	    end loop;
	  end if;
	  R := D( XD_REGION, R );
	end loop;
        end;
```


## `expander.adb`

### Spécifications EXPRESSIONS : CODE_VALEUR_STATIQUE, CODE_AGGREGATE_INFO, PRE_EVALUER_CONTRAINTE

**Ancre**

```ada
					  CONTROLE_NUL :BOOLEAN := FALSE );			--| litteral nul : S'FIRST /= BASE'FIRST
    procedure CODE_SELECTED			( SELECTED	:TREE; IS_SOURCE :BOOLEAN := TRUE;
					  CONTEXT :TREE := TREE_VOID );
    procedure CODE_SLICE			( SLICE		:TREE; IS_DESTINATION :BOOLEAN := TRUE );
    procedure CODE_STATIC_FIXED_VALUE		( VALUE, FIXED_TYPE :TREE;  BORNE_DE_TYPE :BOOLEAN := FALSE );	--| lot 42 : calcul exact ; BORNE_DE_TYPE, LRM 3.5.9
    function  VALEUR_FIXE_STATIQUE		( EXP, FIXED_TYPE :TREE )		return TREE;		--| lot 42 : SM_VALUE reel de EXP si FIXED_TYPE est un fixe
```

**Bloc à remplacer**

```ada
												--| non formel, sinon TREE_VOID (LRM 4.9)
    procedure CODE_CONTROLE_TYPE_DE_BASE	( RES_TYPE :TREE;
					  EXCEPTION_LBL :STRING := "STANDARD.ne_raise_";
					  DISCRET :BOOLEAN := FALSE;
					  OCTETS_PERMIS :BOOLEAN := FALSE );				--| lot 48 : resultat dans le type de base (LRM 4.5, 3.5.5)
    procedure CODE_AGGREGATE			( AGGREGATE, TYPE_SPEC	:TREE; DST_SLICE_RANGE :TREE := TREE_VOID );
    procedure CODE_OBJECT_ADDRESS		( NAME :TREE );
    procedure CODE_COMPOSITE_DATA_ADDRESS	( EXP :TREE );
    procedure CODE_DOUBLET_DYNAMIQUE		( SELECTED :TREE; ANON :STRING );				--| option B : R.A dynamique -> @doublet {donnees, descripteur}
    procedure CODE_RECORD_EQUALITY		( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE;
					  A_CELL, B_CELL :STRING := "" );				--| lot 28 : operandes en cellules (composants)
    procedure CODE_AGREGAT_TABLEAU_DYNAMIQUE	( AGG, ARR_TYPE :TREE;  DATA_VAR, FST_VAR, LST_VAR, PAS_VAR :STRING );--| lot 28
    procedure CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP :TREE; REC_TYPE :TREE );				--| option B : pile @DST -> (copie de __TAILLE(source) octets)
    procedure CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE;  SANS_GLISSEMENT :BOOLEAN := FALSE );					--| pile : @descripteur ; valeur -> donnees du composant
    procedure ELABORER_DISCRIMINANTS		( C :TREE );						--| 3.7.2 : evaluation unique + compatibilite, a l'elaboration
    procedure CODE_VALEUR_DISCRIMINANT		( C, ACCES, DISCR_ID, EXP :TREE );				--| valeur elaboree (ou expression statique)
    procedure CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE );		--| lot 86 : @doublet (ou @donnees) en sommet, y reste ;
```

**Bloc à insérer à la place**

```ada
    procedure CODE_VALEUR_STATIQUE		( VALUE, CIBLE :TREE );					--| lot 93 : exportee (bornes flottantes)
												--| non formel, sinon TREE_VOID (LRM 4.9)
    procedure CODE_CONTROLE_TYPE_DE_BASE	( RES_TYPE :TREE;
					  EXCEPTION_LBL :STRING := "STANDARD.ne_raise_";
					  DISCRET :BOOLEAN := FALSE;
					  OCTETS_PERMIS :BOOLEAN := FALSE );				--| lot 48 : resultat dans le type de base (LRM 4.5, 3.5.5)
    procedure CODE_AGGREGATE			( AGGREGATE, TYPE_SPEC	:TREE; DST_SLICE_RANGE :TREE := TREE_VOID );
    procedure CODE_AGGREGATE_INFO		( AGGREGATE, TYPE_SPEC	:TREE; INFO :STRING );		--| lot 93 : bornes lues dans le patron INFO
    procedure CODE_OBJECT_ADDRESS		( NAME :TREE );
    procedure CODE_COMPOSITE_DATA_ADDRESS	( EXP :TREE );
    procedure CODE_DOUBLET_DYNAMIQUE		( SELECTED :TREE; ANON :STRING );				--| option B : R.A dynamique -> @doublet {donnees, descripteur}
    procedure CODE_RECORD_EQUALITY		( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE;
					  A_CELL, B_CELL :STRING := "" );				--| lot 28 : operandes en cellules (composants)
    procedure CODE_AGREGAT_TABLEAU_DYNAMIQUE	( AGG, ARR_TYPE :TREE;  DATA_VAR, FST_VAR, LST_VAR, PAS_VAR :STRING );--| lot 28
    procedure CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP :TREE; REC_TYPE :TREE );				--| option B : pile @DST -> (copie de __TAILLE(source) octets)
    procedure CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE;  SANS_GLISSEMENT :BOOLEAN := FALSE );					--| pile : @descripteur ; valeur -> donnees du composant
    procedure ELABORER_DISCRIMINANTS		( C :TREE );						--| 3.7.2 : evaluation unique + compatibilite, a l'elaboration
    procedure CODE_VALEUR_DISCRIMINANT		( C, ACCES, DISCR_ID, EXP :TREE );				--| valeur elaboree (ou expression statique)
    procedure CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE;  PRE :STRING := "" );
    function  PRE_EVALUER_CONTRAINTE	( TYPE_SPEC :TREE )	return STRING;					--| lot 93 : valeurs de contrainte d'abord
   		--| lot 86 : @doublet (ou @donnees) en sommet, y reste ;
```


## `idl-sem_phase-att_walk.adb`

### GET_FIXED_MANTISSA : plus petit B, 2**B - 1 >= X

**Ancre**

```ada
    return BOUND;
  end GET_FIXED_BOUND;

  function GET_FIXED_MANTISSA (CONSTRAINT : TREE) return TREE is
    RESULT : TREE;
  begin
```

**Bloc à remplacer**

```ada
    RESULT := U_VAL (BITS_IN_INTEGER_PART (GET_FIXED_BOUND (CONSTRAINT, MODELE => True) / GET_MODEL_SMALL (CONSTRAINT)));	-- LOT 47
```

**Bloc à insérer à la place**

```ada
    declare								-- LOT 93 (LRM 3.5.9, C35902B) : PLUS PETIT B
      X   : constant TREE := GET_FIXED_BOUND (CONSTRAINT, MODELE => True) / GET_MODEL_SMALL (CONSTRAINT);
      LIM : TREE    := U_REAL (2);						-- TEL QUE 2**B - 1 >= X (BORNE MOINS UN SMALL,
      B   : Integer := 1;						-- EN SMALLS MODELES) ; AU MOINS 1
    begin
      while LIM - U_REAL (1) < X loop
        LIM := LIM * U_VAL (2);
        B   := B + 1;
      end loop;
      RESULT := U_VAL (B);
    end;
```


## `idl-sem_phase-nod_walk.adb`

### FORCE_UPPER_CASE : minuscules -> majuscules

**Ancre**

```ada
  NOT_EQUAL_SYM : TREE := TREE_VOID; -- STORESYM("/=");

      --|-------------------------------------------------------------------------------------------
      --|	      PROCEDURE FORCE_UPPER_CASE
  procedure FORCE_UPPER_CASE (OPERATOR_ID : TREE) is
    function MAKE_UPPER_CASE (A_IN : String) return String is
```

**Bloc à remplacer**

```ada
      MAGIC : constant	    := Character'POS ('A') - Character'POS ('A');
      A	  : String (A_IN'RANGE) := A_IN;
    begin
      for II in A'RANGE loop
        if A (II) in 'A' .. 'Z' then
```

**Bloc à insérer à la place**

```ada
      MAGIC : constant	    := Character'POS ('a') - Character'POS ('A');		-- LOT 93 : 'a' (C67002B)
      A	  : String (A_IN'RANGE) := A_IN;
    begin
      for II in A'RANGE loop
        if A (II) in 'a' .. 'z' then
```

### SUBTYPE S IS T : aucun noeud partagé renommé

**Ancre**

```ada
-- composants (XD_REGION des composants /= XD_SOURCE_NAME du type : NOT VISIBLE BY
-- SELECTION, c37206a, c37404a/b...) et le nom du patron dans l'expanseur (c37213d).
-- On ne renomme que le noeud NOUVEAU d'une contrainte -- pour un RECORD seulement
-- (tableaux, scalaires : l'expanseur nomme le patron du sous-type d'apres ce nom,
-- notamment dans une instance, cc3224a).
	if  TYPE_SPEC /= TREE_VOID
```

**Bloc à remplacer**

```ada
	  and then  ( TYPE_SPEC.TY /= DN_RECORD
		      or else  D( XD_SOURCE_NAME, TYPE_SPEC ) = TREE_VOID
		      or else  D( XD_SOURCE_NAME, TYPE_SPEC ).TY not in CLASS_TYPE_NAME
		      or else  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, TYPE_SPEC ) ) /= TYPE_SPEC )
	then
	  D( XD_SOURCE_NAME, TYPE_SPEC, SOURCE_NAME );
```

**Bloc à insérer à la place**

```ada
	  and then  ( D( XD_SOURCE_NAME, TYPE_SPEC ) = TREE_VOID			-- LOT 93 : AUCUN NOEUD PARTAGE RENOMME,
		      or else  D( XD_SOURCE_NAME, TYPE_SPEC ).TY not in CLASS_TYPE_NAME
		      or else  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, TYPE_SPEC ) ) /= TYPE_SPEC )	-- SCALAIRE OU TABLEAU AUSSI
	then										-- (SUBTYPE INT IS STANDARD.INTEGER
	  D( XD_SOURCE_NAME, TYPE_SPEC, SOURCE_NAME );					-- RENOMMAIT INTEGER, CC1301A)
```


## `idl-sem_phase-vis_util.adb`

### MAKE_USED_OP_FROM_STRING : minuscules -> majuscules

**Ancre**

```ada
        ----------------------------------------------------------------

  function MAKE_USED_OP_FROM_STRING (STRING_NODE : TREE) return TREE is

    function MAKE_UPPER_CASE (A : String) return String is
      A_WORK : String (1 .. A'LENGTH) := A;
```

**Bloc à remplacer**

```ada
      MAGIC  : constant	        := Character'POS ('A') - Character'POS ('A');
    begin
      for I in A_WORK'RANGE loop
        if A_WORK (I) in 'A' .. 'Z' then
```

**Bloc à insérer à la place**

```ada
      MAGIC  : constant	        := Character'POS ('a') - Character'POS ('A');		-- LOT 93 : 'a' (C67002B)
    begin
      for I in A_WORK'RANGE loop
        if A_WORK (I) in 'a' .. 'z' then
```


## `idl-sem_phase-vis_util_sondes.adb`

### MAKE_USED_OP_FROM_STRING (sondes) : minuscules -> majuscules

**Ancre**

```ada
        ----------------------------------------------------------------

  function MAKE_USED_OP_FROM_STRING (STRING_NODE : TREE) return TREE is

    function MAKE_UPPER_CASE (A : String) return String is
      A_WORK : String (1 .. A'LENGTH) := A;
```

**Bloc à remplacer**

```ada
      MAGIC  : constant	        := Character'POS ('A') - Character'POS ('A');
    begin
      for I in A_WORK'RANGE loop
        if A_WORK (I) in 'A' .. 'Z' then
```

**Bloc à insérer à la place**

```ada
      MAGIC  : constant	        := Character'POS ('a') - Character'POS ('A');		-- LOT 93 : 'a' (C67002B)
    begin
      for I in A_WORK'RANGE loop
        if A_WORK (I) in 'a' .. 'z' then
```

