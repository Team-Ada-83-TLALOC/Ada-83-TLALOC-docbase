# Lot 28 — tableaux de records dynamiques : égalité, agrégats

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).

Deux fichiers : `src/expander/expander.adb` (spécification d'`EXPRESSIONS`) et `expander-expressions.adb`. Le patch
`lot28.patch` s'applique sur l'état du lot 27 (`patch -p1`). Note de conception : `conception_records_discriminants.md`,
section « Lots 27 et 28 ».

Contenu :
- **égalité** de tableaux de records dynamiques : nombres de composants égaux, puis égalité de records (lot 24)
  composant par composant, au pas lu dans l'info, arrêt au premier composant différent ; `CODE_RECORD_EQUALITY`
  accepte des opérandes déjà en cellules (`A_CELL`, `B_CELL`). Un `BLKCMP` global serait faux (octets au-delà de
  `__TAILLE` d'un composant mutable, remplissage) ;
- **agrégats** (`CODE_AGREGAT_TABLEAU_DYNAMIQUE`, une dimension) : chaque composant est d'abord rendu valide (copie
  d'un gabarit pour un composant contraint, `__MUTABLE := 1` sinon), puis reçoit sa valeur comme par affectation
  (agrégat de record ou copie, avec contrôle des discriminants) ; `others` d'abord, puis positionnels et choix
  nommés (valeur, intervalle) ; agrégat nommé sans `others` : bornes propres, glissement, longueurs égales sinon
  `CONSTRAINT_ERROR` ; l'expression est évaluée pour chaque composant ;
- sites : affectation et valeur initiale (`CODE_ARRAY_AGGREGATE`, bornes et pas lus dans l'info du type), opérande
  (`CODE_ARRAY_AGGREGATE_OPERAND`, contexte contraint).
- Écarts connus : avec `others` et des choix nommés, les composants nommés évaluent aussi l'expression de `others`
  (écrasée ensuite) ; le gabarit d'un composant contraint est refabriqué à chaque agrégat (ses discriminants sont
  réévalués, sauf sous-type nommé élaboré).

Résultats : T1m 762 → 763, T2 765 → 766 (gagné c45264b dans les deux ; 0 perdu ; TROU 131 → 130). Les 8 autres tests visés s'arrêtent maintenant à `CHAMPS_REGULIERS` (composant record dynamique dans un record), famille suivante. Témoins tous verts, nouveau témoin `tabdyn3.ada`. Point fixe T2 = T3.

## `expander.adb`

### Spécification d'EXPRESSIONS : CODE_RECORD_EQUALITY (cellules A_CELL, B_CELL), CODE_AGREGAT_TABLEAU_DYNAMIQUE

**Ancre**

```ada
    procedure CODE_SLICE		( SLICE		:TREE; IS_DESTINATION :BOOLEAN := TRUE );
    procedure CODE_STATIC_FIXED_VALUE	( VALUE, FIXED_TYPE :TREE );
    procedure CODE_AGGREGATE		( AGGREGATE, TYPE_SPEC	:TREE; DST_SLICE_RANGE :TREE := TREE_VOID );
    procedure CODE_OBJECT_ADDRESS	( NAME : TREE );
    procedure CODE_COMPOSITE_DATA_ADDRESS( EXP : TREE );
    procedure CODE_DOUBLET_DYNAMIQUE	( SELECTED :TREE; ANON :STRING );					--| option B : R.A dynamique -> @doublet {donnees, descripteur}
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_RECORD_EQUALITY	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE;
				  A_CELL, B_CELL :STRING := "" );				--| lot 28 : operandes en cellules (composants)
    procedure CODE_AGREGAT_TABLEAU_DYNAMIQUE ( AGG, ARR_TYPE :TREE;  DATA_VAR, FST_VAR, LST_VAR, PAS_VAR :STRING );	--| lot 28
```


## `expander-expressions.adb`

### CODE_ARRAY_AGGREGATE_OPERAND : déclarations, indicateur DYN

**Ancre**

```ada
	    LVL		: constant STRING := IMAGE( CODI.CUR_LEVEL );

	    AGG_TYPE	: TREE := D( SM_EXP_TYPE, AGG );
	    RNG		: TREE := TREE_VOID;
	    CTX_TYPE	: TREE := FULL_TYPE_VIEW( CONTEXT_TYPE );
	    BORNES_DU_CONTEXTE : BOOLEAN := FALSE;
```

**Bloc à insérer après l'ancre**

```ada
	    DYN		: BOOLEAN := DECLARATIONS.EST_TABLEAU_DYNAMIQUE( CONTEXT_TYPE );		--| lot 28
```

### CODE_ARRAY_AGGREGATE_OPERAND : TROU du lot 27 remplacé (contexte contraint exigé)

**Ancre**

```ada
	        PUT_LINE( TYPE_INFO_STR( CTX_TYPE ) & "._FST_1" );
	      end if;

	    end	CODE_CONTEXT_BOUND;
		------------------
	  begin
```

**Bloc à remplacer**

```ada
	    if  DECLARATIONS.EST_TABLEAU_DYNAMIQUE( CONTEXT_TYPE )  then				--| lot 27 : composants records dynamiques
	      TROU( "CODE_ARRAY_AGGREGATE_OPERAND tableau de records dynamiques (lot 28)", CONTEXT_TYPE );
```

**Bloc à insérer à la place**

```ada
	    if  DYN  and then  CTX_TYPE.TY /= DN_CONSTRAINED_ARRAY  then				--| lot 28 : pas lu dans l'info du contexte
	      TROU( "CODE_ARRAY_AGGREGATE_OPERAND tableau de records dynamiques, contexte non contraint", CONTEXT_TYPE );
```

### CODE_ARRAY_AGGREGATE_OPERAND : pas et taille lus dans l'info du contexte

**Ancre**

```ada
	      PUT_LINE( tab & "LI" & tab & IMAGE( NB_POSITIONNELS - 1 ) );
	      PUT_LINE( tab & "ADD" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( NB_POSITIONNELS ) );
	    end if;

```

**Bloc à insérer après l'ancre**

```ada
	    if  DYN  then
				--| lot 28 : composants records dynamiques -- pas lu dans
				--| l'info du contexte (gabarit elabore avec le type)
	      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, CTX_TYPE ) ) & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, CTX_TYPE ) );
	      PUT_LINE( TYPE_INFO_STR( CTX_TYPE ) & "._COMP_SIZ" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );
	      PUT_LINE( tab & "DUP" );								-- SIZ = COUNT * COMP_SIZ
	      PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );
	      PUT_LINE( tab & "MUL" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info.SIZ__" );
	      PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );			-- donnees : COUNT * COMP_SIZ / 8
	      PUT_LINE( tab & "MUL" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	      PUT_LINE( tab & "DIV" );
	    else
```

### CODE_ARRAY_AGGREGATE_OPERAND : remplissage par CODE_AGREGAT_TABLEAU_DYNAMIQUE

**Ancre**

```ada

	    -- Allocation données : COUNT * COMP_BYTES
	    if COMP_BYTES /= 1 then
	      PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BYTES ) );
	      PUT_LINE( tab & "MUL" );
	    end if;
```

**Bloc à remplacer**

```ada
	    PUT_LINE( tab & "CO_VAR" );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );

	    -- use_info du doublet temporaire
	    PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_info.SIZ__" );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );

	    -- Remplissage des données de l'agrégat.
	    -- CODE_AGGREGATE attend l'adresse des données au sommet de pile.
	    PUT_LINE( tab & "LA  " & LVL & ", " & ANON & "_disp" );
	    CODE_AGGREGATE( AGG, AGG_TYPE );
```

**Bloc à insérer à la place**

```ada
	    end if;
	    PUT_LINE( tab & "CO_VAR" );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );

	    -- use_info du doublet temporaire
	    PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_info.SIZ__" );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );

	    -- Remplissage des données de l'agrégat.
	    -- CODE_AGGREGATE attend l'adresse des données au sommet de pile.
	    if  DYN  then
	      PUT_LINE( "VAR" & tab & ANON & "_pas, Q" );						--| lot 28
	      PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._COMP_SIZ" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	      PUT_LINE( tab & "DIV" );
	      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_pas" );
	      CODE_AGREGAT_TABLEAU_DYNAMIQUE( AGG, CTX_TYPE, ANON & "_disp",
				      ANON & "_info._FST_1", ANON & "_info._LST_1", ANON & "_pas" );
	    else
	    PUT_LINE( tab & "LA  " & LVL & ", " & ANON & "_disp" );
	    CODE_AGGREGATE( AGG, AGG_TYPE );
	    end if;
```

### CODE_COMPOSITE_OPERATOR : déclarations, indicateur DYN

**Ancre**

```ada
    ANON_D	:constant STRING	:= ANONYMOUS_NAME_AT( PRM_2 ) & "_" & CMP_UID & "_D";
    ANON_R	:constant STRING	:= ANONYMOUS_NAME_AT( PRM_1 ) & "_" & CMP_UID & "_R";
    LBL_END	:constant STRING	:= NEW_LABEL;

    TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, CONTEXT_TYPE );
    TYPE_STR	:constant STRING	:= TYPE_INFO_STR( CONTEXT_TYPE );
```

**Bloc à insérer après l'ancre**

```ada
    DYN		: BOOLEAN		:= DECLARATIONS.EST_TABLEAU_DYNAMIQUE( CONTEXT_TYPE );		--| lot 28
```

### CODE_COMPOSITE_OPERATOR : SETUP_OPERAND (nombre de composants) et égalité composant par composant

**Ancre**

```ada
      CODI.REGIONS_PATH( TYPE_NAME );
      PUT_LINE( TYPE_STR & ".FST_1" );

      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "CLAMP0" );						-- piege n 52
```

**Bloc à remplacer**

```ada
      if COMP_BYTES /= 1 then
        PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BYTES ) );
        PUT_LINE( tab & "MUL" );
      end if;
      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_len" );

    end	SETUP_OPERAND;
	-------------
  begin
    if  DECLARATIONS.EST_TABLEAU_DYNAMIQUE( CONTEXT_TYPE )  then				--| lot 27 : composants records dynamiques
      TROU( "CODE_COMPOSITE_OPERATOR tableau de records dynamiques (lot 28)", CONTEXT_TYPE );
    end if;
    if  OP_STR = """="""  or  OP_STR = """/="""  then
```

**Bloc à insérer à la place**

```ada
      if  COMP_BYTES /= 1  and then  not DYN  then					--| lot 28 : dynamique -> nombre de composants
        PUT_LINE( tab & "LI"  & tab & IMAGE( COMP_BYTES ) );
        PUT_LINE( tab & "MUL" );
      end if;
      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_len" );

    end	SETUP_OPERAND;
	-------------
  begin
    if  DYN  and then  ( OP_STR = """="""  or  OP_STR = """/=""" )  then
			--| Lot 28 : composants records DYNAMIQUES -- longueurs (nombres de
			--| composants) egales, puis egalite de records (lot 24) composant par
			--| composant, au pas lu dans l'info de l'operande gauche ; arret au
			--| premier composant different.  Un BLKCMP global serait faux : octets
			--| au-dela de __TAILLE d'un composant mutable, remplissage.
      SETUP_OPERAND( PRM_1, ANON_G );
      SETUP_OPERAND( PRM_2, ANON_D );
      declare
        ELEM	: TREE		:= DECLARATIONS.ELEMENT_TABLEAU( CONTEXT_TYPE );
        CA	:constant STRING	:= ANON_G & "_ca";
        CB	:constant STRING	:= ANON_D & "_cb";
        N	:constant STRING	:= ANON_G & "_n";
        PAS	:constant STRING	:= ANON_G & "_pas";
        BOUCLE	:constant STRING	:= LABEL_STR( NEW_LABEL );
        VRAI	:constant STRING	:= LABEL_STR( NEW_LABEL );
        FAUX	:constant STRING	:= LABEL_STR( NEW_LABEL );
      begin
        PUT_LINE( "VAR " & CA & ", Q" );
        PUT_LINE( "VAR " & CB & ", Q" );
        PUT_LINE( "VAR " & N & ", Q" );
        PUT_LINE( "VAR " & PAS & ", Q" );
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len" );				-- nombres de composants
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_len" );
        PUT_LINE( tab & "CEQ" );
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "BF" & tab & LBL_END );						-- le 0 restant EST le resultat
        PUT_LINE( tab & "DROP" );
        PUT( tab & "LID " & LVL & ", " & ANON_G & "_info, " );
        CODI.REGIONS_PATH( TYPE_NAME );
        PUT_LINE( TYPE_STR & ".COMP_SIZ" );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
        PUT_LINE( tab & "SA  " & LVL & ", " & PAS );
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_data" );
        PUT_LINE( tab & "SA  " & LVL & ", " & CA );
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_data" );
        PUT_LINE( tab & "SA  " & LVL & ", " & CB );
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len" );
        PUT_LINE( tab & "SA  " & LVL & ", " & N );
        PUT_LINE( BOUCLE & ':' );
        PUT_LINE( tab & "LA  " & LVL & ", " & N );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "CGT" );
        PUT_LINE( tab & "BF" & tab & VRAI );
        CODE_RECORD_EQUALITY( """=""", TREE_VOID, TREE_NIL, ELEM, CA, CB );		-- 0/1
        PUT_LINE( tab & "BF" & tab & FAUX );
        PUT_LINE( tab & "LA  " & LVL & ", " & CA );
        PUT_LINE( tab & "LA  " & LVL & ", " & PAS );
        PUT_LINE( tab & "ADD" );
        PUT_LINE( tab & "SA  " & LVL & ", " & CA );
        PUT_LINE( tab & "LA  " & LVL & ", " & CB );
        PUT_LINE( tab & "LA  " & LVL & ", " & PAS );
        PUT_LINE( tab & "ADD" );
        PUT_LINE( tab & "SA  " & LVL & ", " & CB );
        PUT_LINE( tab & "LA  " & LVL & ", " & N );
        PUT_LINE( tab & "LI" & tab & "1" );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "SA  " & LVL & ", " & N );
        PUT_LINE( tab & "BRA" & tab & BOUCLE );
        PUT_LINE( VRAI & ':' );
        PUT_LINE( tab & "LI" & tab & "1" );
        PUT_LINE( tab & "BRA" & tab & LBL_END );
        PUT_LINE( FAUX & ':' );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( LBL_END & ':' );
      end;
      if  OP_STR = """/="""  then
        PUT_LINE( tab & "LI"  & tab & "1" );
        PUT_LINE( tab & "OUX" );
      end if;

    elsif  DYN  then
      TROU( "CODE_COMPOSITE_OPERATOR tableau de records dynamiques : operateur non gere", CONTEXT_TYPE );

    elsif  OP_STR = """="""  or  OP_STR = """/="""  then
```

### CODE_RECORD_EQUALITY : en-tête (A_CELL, B_CELL)

**Ancre**

```ada
    BAS := L;  HAUT := H;  OK := TROUVE;
  end	BORNES_CHOIX;
	------------


			--------------------
```

**Bloc à remplacer**

```ada
  procedure		CODE_RECORD_EQUALITY	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE )
```

**Bloc à insérer à la place**

```ada
  procedure		CODE_RECORD_EQUALITY	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE;
						  A_CELL, B_CELL :STRING := "" )
```

### CODE_RECORD_EQUALITY / OPERAND_DATA_ADDRESS : opérandes en cellules

**Ancre**

```ada
    BASE  : TREE	:= CONTEXT_TYPE;

		--------------------
    procedure	OPERAND_DATA_ADDRESS	( E : TREE )
    is		--------------------
    begin
```

**Bloc à insérer après l'ancre**

```ada
      if  A_CELL /= ""  then								--| lot 28 : @donnees deja dans des cellules
        if  E = PRM_1  then									--| (composants d'un tableau)
	PUT_LINE( tab & "LA  " & IMAGE( CODI.CUR_LEVEL ) & ", " & A_CELL );
        else
	PUT_LINE( tab & "LA  " & IMAGE( CODI.CUR_LEVEL ) & ", " & B_CELL );
        end if;
        return;
      end if;
```

### Avant CODE_ARRAY_AGGREGATE : NB_DIMENSIONS_DE, CODE_AGREGAT_TABLEAU_DYNAMIQUE

**Ancre**

```ada
	----------------------


-- Replacement proposal for EXPANDER.EXPRESSIONS.CODE_ARRAY_AGGREGATE.
-- The procedure is still an assigning aggregate: the destination data address
-- is expected on top of the LLIR stack and is consumed by the generated code.
```

**Bloc à insérer après l'ancre**

```ada
			----------------
  function		NB_DIMENSIONS_DE	( T :TREE )		return NATURAL
  is			----------------
	-- Lot 28 : nombre de dimensions d'un type tableau.
    IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( T ) ) ) ) );
    IDX		: TREE;
    N		: NATURAL		:= 0;
  begin
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      N := N + 1;
    end loop;
    return  N;
  end	NB_DIMENSIONS_DE;
	----------------


			-------------------------------
  procedure		CODE_AGREGAT_TABLEAU_DYNAMIQUE	( AGG, ARR_TYPE :TREE;  DATA_VAR, FST_VAR, LST_VAR, PAS_VAR :STRING )
  is			-------------------------------
	-- Lot 28 : agregat (une dimension) d'un tableau de records DYNAMIQUES, ecrit
	-- dans des donnees dont l'adresse est dans DATA_VAR (Q), les bornes de la
	-- destination dans FST_VAR, LST_VAR (D) et le pas en octets dans PAS_VAR (Q),
	-- cellules du niveau courant.
	--   1. chaque composant devient un objet valide AVANT toute ecriture :
	--      contraint -> copie d'un gabarit (discriminants de la contrainte, pour le
	--      controle de l'affectation) ; non contraint -> __MUTABLE := 1 ;
	--   2. associations : others d'abord (tous les composants), puis positionnelles
	--      (FST + k - 1) et choix nommes (valeur, intervalle) ; agregat nomme SANS
	--      others : bornes propres (min .. max des choix), glissement vers la
	--      destination, longueurs egales sinon CONSTRAINT_ERROR (LRM 4.3.2, 5.2.1) ;
	--      positionnel sans others : longueur egale a celle de la destination ;
	--   3. chaque composant recoit sa valeur comme par affectation : agregat de
	--      record (CODE_AGGREGATE) ou copie (CODE_COPIE_RECORD_DYNAMIQUE), avec le
	--      controle des discriminants d'un composant contraint ; l'expression est
	--      evaluee pour chaque composant associe (LRM 4.3).
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    ELEM		: TREE		:= DECLARATIONS.ELEMENT_TABLEAU( ARR_TYPE );
    E_BASE	: TREE		:= ELEM;
    U		:constant STRING	:= "__AGT" & NEW_LABEL;
    CUR		:constant STRING	:= U & "_C";							-- @composant courant (Q)
    IDX		:constant STRING	:= U & "_I";							-- indice courant (D)
    HAUT		:constant STRING	:= U & "_H";							-- borne haute d'un intervalle (D)
    DECAL		:constant STRING	:= U & "_G";							-- glissement (D)
    GAB		:constant STRING	:= U & "_B";							-- gabarit (Q)
    SEQ		: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
    ASSOC		: TREE;
    NB_POS	: NATURAL		:= 0;
    AVEC_OTHERS	: BOOLEAN		:= FALSE;
    AVEC_NOMME	: BOOLEAN		:= FALSE;

		-----------
    procedure	ADR_INDICE								--| CUR := DATA + (IDX + DECAL - FST) * PAS,
    is		-----------								--| IDX + DECAL controle dans FST .. LST
    begin
      PUT_LINE( tab & "LD  " & LVL & ", " & IDX );
      PUT_LINE( tab & "LD  " & LVL & ", " & DECAL );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );
      PUT_LINE( tab & "CLT" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LD  " & LVL & ", " & LST_VAR );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "LA  " & LVL & ", " & PAS_VAR );
      PUT_LINE( tab & "MUL" );
      PUT_LINE( tab & "LA  " & LVL & ", " & DATA_VAR );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "SA  " & LVL & ", " & CUR );
    end	ADR_INDICE;
	----------

		------
    procedure	VALEUR	( V :TREE )							--| composant courant := V
    is		------
    begin
      PUT_LINE( tab & "LA  " & LVL & ", " & CUR );
      if  V.TY = DN_AGGREGATE  then
        CODE_AGGREGATE( V, ELEM );
      else
        CODE_COPIE_RECORD_DYNAMIQUE( V, ELEM );
      end if;
    end	VALEUR;
	------

		---------
    procedure	INTERVALLE	( BAS, HT :TREE;  V :TREE;  A_LA_DESTINATION :BOOLEAN )
    is		---------
	-- composants d'indices BAS .. HT (expressions ; A_LA_DESTINATION : bornes de
	-- la destination, deja dans FST_VAR / LST_VAR) := V, un par un
      BOUCLE	:constant STRING	:= LABEL_STR( NEW_LABEL );
      SORTIE	:constant STRING	:= LABEL_STR( NEW_LABEL );
    begin
      if  A_LA_DESTINATION  then
        PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );
        PUT_LINE( tab & "LD  " & LVL & ", " & DECAL );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "SD  " & LVL & ", " & IDX );
        PUT_LINE( tab & "LD  " & LVL & ", " & LST_VAR );
        PUT_LINE( tab & "LD  " & LVL & ", " & DECAL );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "SD  " & LVL & ", " & HAUT );
      else
        CODE_EXP( BAS );
        PUT_LINE( tab & "SD  " & LVL & ", " & IDX );
        CODE_EXP( HT );
        PUT_LINE( tab & "SD  " & LVL & ", " & HAUT );
      end if;
      PUT_LINE( BOUCLE & ':' );
      PUT_LINE( tab & "LD  " & LVL & ", " & IDX );
      PUT_LINE( tab & "LD  " & LVL & ", " & HAUT );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT" & tab & SORTIE );
      ADR_INDICE;
      VALEUR( V );
      PUT_LINE( tab & "LD  " & LVL & ", " & IDX );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "SD  " & LVL & ", " & IDX );
      PUT_LINE( tab & "BRA" & tab & BOUCLE );
      PUT_LINE( SORTIE & ':' );
    end	INTERVALLE;
	----------

		------
    procedure	BORNES_CHOIX_AGT	( CH :TREE;  BAS, HT :out TREE )
    is		------
	-- expressions des bornes d'un choix nomme (valeur, intervalle, sous-type)
      R		: TREE;
    begin
      if  CH.TY = DN_CHOICE_EXP  then
        BAS := D( AS_EXP, CH );  HT := D( AS_EXP, CH );
      else
        R := D( AS_DISCRETE_RANGE, CH );
        if  R.TY = DN_DISCRETE_SUBTYPE  then
	R := D( AS_CONSTRAINT, D( AS_SUBTYPE_INDICATION, R ) );
        end if;
        if  R = TREE_VOID  or else  R = TREE_NIL  or else  R.TY /= DN_RANGE  then
	TROU( "CODE_AGREGAT_TABLEAU_DYNAMIQUE choix non gere", CH );
        end if;
        BAS := D( AS_EXP1, R );  HT := D( AS_EXP2, R );
      end if;
    end	BORNES_CHOIX_AGT;
	------

  begin
    if  E_BASE.TY = DN_CONSTRAINED_RECORD  then
      E_BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, E_BASE ) );
    end if;
    while  not IS_EMPTY( SEQ )  loop							-- sortes d'associations
      POP( SEQ, ASSOC );
      if  ASSOC.TY = DN_NAMED  then
        declare
	CH_S	: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, ASSOC ) );
	CH	: TREE;
        begin
	while  not IS_EMPTY( CH_S )  loop
	  POP( CH_S, CH );
	  if  CH.TY = DN_CHOICE_OTHERS  then
	    AVEC_OTHERS := TRUE;
	  else
	    AVEC_NOMME := TRUE;
	  end if;
	end loop;
        end;
      else
        NB_POS := NB_POS + 1;
      end if;
    end loop;

    PUT_LINE( "VAR " & CUR & ", Q" );
    PUT_LINE( "VAR " & IDX & ", D" );
    PUT_LINE( "VAR " & HAUT & ", D" );
    PUT_LINE( "VAR " & DECAL & ", D" );
    PUT_LINE( "VAR " & GAB & ", Q" );
    PUT_LINE( tab & "LI" & tab & "0" );
    PUT_LINE( tab & "SD  " & LVL & ", " & DECAL );

    -- 1. composants valides avant toute ecriture
    if  ELEM.TY = DN_CONSTRAINED_RECORD  then
      DECLARATIONS.CODE_OBJET_DYNAMIQUE( ELEM, LIST( D( SM_NORMALIZED_DSCRMT_S, ELEM ) ), SUR_LE_TAS => FALSE );
      PUT_LINE( tab & "SA  " & LVL & ", " & GAB );
    end if;
    declare
      BOUCLE	:constant STRING	:= LABEL_STR( NEW_LABEL );
      SORTIE	:constant STRING	:= LABEL_STR( NEW_LABEL );
    begin
      PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );
      PUT_LINE( tab & "SD  " & LVL & ", " & IDX );
      PUT_LINE( BOUCLE & ':' );
      PUT_LINE( tab & "LD  " & LVL & ", " & IDX );
      PUT_LINE( tab & "LD  " & LVL & ", " & LST_VAR );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT" & tab & SORTIE );
      ADR_INDICE;
      if  ELEM.TY = DN_CONSTRAINED_RECORD  then
        PUT_LINE( tab & "LA  " & LVL & ", " & CUR );					-- @DST
        PUT_LINE( tab & "LA  " & LVL & ", " & PAS_VAR );					-- LEN
        PUT_LINE( tab & "LA  " & LVL & ", " & GAB );					-- @SRC
        PUT_LINE( tab & "BLKMOV" );
      else
        PUT_LINE( tab & "LI" & tab & "1" );						-- composant mutable
        PUT( tab & "SID" & tab & LVL & ", " & CUR & ", " );
        REGIONS_PATH( D( XD_SOURCE_NAME, E_BASE ) );
        PUT_LINE( TYPE_INFO_STR( E_BASE ) & ".__MUTABLE" );
      end if;
      PUT_LINE( tab & "LD  " & LVL & ", " & IDX );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "SD  " & LVL & ", " & IDX );
      PUT_LINE( tab & "BRA" & tab & BOUCLE );
      PUT_LINE( SORTIE & ':' );
    end;

    -- 2. glissement et longueurs
    if  AVEC_NOMME  and then  not AVEC_OTHERS  then						-- bornes propres : min / max des choix
      declare
        AF	:constant STRING	:= U & "_AF";
        AL	:constant STRING	:= U & "_AL";
        PREMIER	: BOOLEAN		:= TRUE;
        S2	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
        A2	: TREE;
        CH_S	: SEQ_TYPE;
        CH	: TREE;
        BAS, HT	: TREE;
      begin
        PUT_LINE( "VAR " & AF & ", D" );
        PUT_LINE( "VAR " & AL & ", D" );
        while  not IS_EMPTY( S2 )  loop
	POP( S2, A2 );
	CH_S := LIST( D( AS_CHOICE_S, A2 ) );
	while  not IS_EMPTY( CH_S )  loop
	  POP( CH_S, CH );
	  BORNES_CHOIX_AGT( CH, BAS, HT );
	  if  PREMIER  then
	    CODE_EXP( BAS );
	    PUT_LINE( tab & "SD  " & LVL & ", " & AF );
	    CODE_EXP( HT );
	    PUT_LINE( tab & "SD  " & LVL & ", " & AL );
	    PREMIER := FALSE;
	  else
	    declare
	      L1	:constant STRING	:= LABEL_STR( NEW_LABEL );
	      L2	:constant STRING	:= LABEL_STR( NEW_LABEL );
	    begin
	      CODE_EXP( BAS );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "LD  " & LVL & ", " & AF );
	      PUT_LINE( tab & "CLT" );
	      PUT_LINE( tab & "BF" & tab & L1 );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & AF );
	      PUT_LINE( L1 & ':' );
	      PUT_LINE( tab & "DROP" );
	      CODE_EXP( HT );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "LD  " & LVL & ", " & AL );
	      PUT_LINE( tab & "CGT" );
	      PUT_LINE( tab & "BF" & tab & L2 );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & AL );
	      PUT_LINE( L2 & ':' );
	      PUT_LINE( tab & "DROP" );
	    end;
	  end if;
	end loop;
        end loop;
        PUT_LINE( tab & "LD  " & LVL & ", " & AL );					-- AL - AF = LST - FST
        PUT_LINE( tab & "LD  " & LVL & ", " & AF );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LD  " & LVL & ", " & LST_VAR );
        PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "CNE" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );				-- DECAL = FST - AF
        PUT_LINE( tab & "LD  " & LVL & ", " & AF );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "SD  " & LVL & ", " & DECAL );
      end;
    elsif  NB_POS > 0  and then  not AVEC_OTHERS  then						-- positionnel : longueur egale
      PUT_LINE( tab & "LD  " & LVL & ", " & LST_VAR );
      PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "LI" & tab & IMAGE( NB_POS ) );
      PUT_LINE( tab & "CNE" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
    end if;

    -- 3. valeurs : others d'abord, puis le reste
    SEQ := LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
    while  not IS_EMPTY( SEQ )  loop
      POP( SEQ, ASSOC );
      if  ASSOC.TY = DN_NAMED  then
        declare
	CH_S	: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, ASSOC ) );
	CH	: TREE;
        begin
	while  not IS_EMPTY( CH_S )  loop
	  POP( CH_S, CH );
	  if  CH.TY = DN_CHOICE_OTHERS  then
	    INTERVALLE( TREE_VOID, TREE_VOID, D( AS_EXP, ASSOC ), A_LA_DESTINATION => TRUE );
	  end if;
	end loop;
        end;
      end if;
    end loop;
    SEQ := LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
    declare
      K		: NATURAL		:= 0;
      BAS, HT	: TREE;
    begin
      while  not IS_EMPTY( SEQ )  loop
        POP( SEQ, ASSOC );
        if  ASSOC.TY = DN_NAMED  then
	declare
	  CH_S	: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, ASSOC ) );
	  CH	: TREE;
	begin
	  while  not IS_EMPTY( CH_S )  loop
	    POP( CH_S, CH );
	    if  CH.TY /= DN_CHOICE_OTHERS  then
	      BORNES_CHOIX_AGT( CH, BAS, HT );
	      INTERVALLE( BAS, HT, D( AS_EXP, ASSOC ), A_LA_DESTINATION => FALSE );
	    end if;
	  end loop;
	end;
        else
	PUT_LINE( tab & "LD  " & LVL & ", " & FST_VAR );					-- IDX := FST + K
	PUT_LINE( tab & "LI" & tab & IMAGE( K ) );
	PUT_LINE( tab & "ADD" );
	PUT_LINE( tab & "SD  " & LVL & ", " & IDX );
	ADR_INDICE;
	VALEUR( ASSOC );
	K := K + 1;
        end if;
      end loop;
    end;
  end	CODE_AGREGAT_TABLEAU_DYNAMIQUE;
	-------------------------------


```

### CODE_ARRAY_AGGREGATE : chemin des tableaux de records dynamiques

**Ancre**

```ada
      end loop;

    end	EMIT_AGG_AT_DEPTH;
	-----------------

  begin
```

**Bloc à remplacer**

```ada
    if  DECLARATIONS.EST_TABLEAU_DYNAMIQUE( TYPE_SPEC )  then				--| lot 27 : composants records dynamiques
      TROU( "CODE_ARRAY_AGGREGATE tableau de records dynamiques (lot 28)", TYPE_SPEC );
```

**Bloc à insérer à la place**

```ada
    if  DECLARATIONS.EST_TABLEAU_DYNAMIQUE( TYPE_SPEC )  then				--| lot 28 : composants records dynamiques
      if  DST_SLICE_RANGE /= TREE_VOID  or else  TYPE_SPEC.TY /= DN_CONSTRAINED_ARRAY
        or else  NB_DIMENSIONS_DE( TYPE_SPEC ) /= 1
      then
        TROU( "CODE_ARRAY_AGGREGATE tableau de records dynamiques : tranche, non contraint ou multi-dimensions", TYPE_SPEC );
      end if;
      declare
        LVL_S	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        TLVL	:constant STRING	:= IMAGE( DI( CD_LEVEL, TYPE_SPEC ) );
        DST	:constant STRING	:= "__AGD" & NEW_LABEL;
      begin
        PUT_LINE( "VAR " & DST & ", Q" );
        PUT_LINE( "VAR " & DST & "_F, D" );
        PUT_LINE( "VAR " & DST & "_L, D" );
        PUT_LINE( "VAR " & DST & "_P, Q" );
        PUT_LINE( tab & "SA  " & LVL_S & ", " & DST );						-- @donnees (consommee)
        PUT( tab & "LD" & tab & TLVL & ", " );							-- bornes du TYPE (elaborees)
        REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
        PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & "._FST_1" );
        PUT_LINE( tab & "SD  " & LVL_S & ", " & DST & "_F" );
        PUT( tab & "LD" & tab & TLVL & ", " );
        REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
        PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & "._LST_1" );
        PUT_LINE( tab & "SD  " & LVL_S & ", " & DST & "_L" );
        PUT( tab & "LD" & tab & TLVL & ", " );							-- pas en octets
        REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
        PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & "._COMP_SIZ" );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
        PUT_LINE( tab & "SA  " & LVL_S & ", " & DST & "_P" );
        CODE_AGREGAT_TABLEAU_DYNAMIQUE( AGGREGATE, TYPE_SPEC, DST, DST & "_F", DST & "_L", DST & "_P" );
      end;
      return;
```

