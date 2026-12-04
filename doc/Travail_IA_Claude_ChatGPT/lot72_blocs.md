# Lot 72 : clauses d'adresse générales

Note de conception : `claude/conception_macros_adresses.md` (§ 4, validée ; réalisation au § 8). Patch : `lot72.patch`, relatif au lot 71 (`7a81ec91`). Témoins : `claude/temoins_lot72.md`.

**Règle.** Un objet à clause d'adresse est désigné par une **cellule-adresse** : `CELLULE_ADRESSE` (dans `CODE_VC_NAME`) émet `VAR X_disp, Q`, le code de l'expression d'adresse, puis `SA lvl, X_disp` ; aucune donnée n'est allouée. Scalaire ou accès : lu par `LIx`, écrit par `SIx` à travers la cellule, comme un renommant — prédicat unique `CODI.EST_INDIRECT` (renommant **ou** `SM_ADDRESS`), aux sites `LOAD_MEM`, `STORE`, `CODE_VC_ID`, `CODE_OBJECT_ADDRESS`, `CODE_SELECTED` (`P.V`, `PTR.C`), affectation, actuel `out` / `in out`. Tableau ou record : la cellule est le data_ptr ; la valeur initiale s'écrit à travers (agrégat, copie contrôlée, discriminants et valeurs implicites). L'équation fasmg `X_disp = Y_disp` disparaît : `Y'ADDRESS` n'est qu'une expression. En passant : `A (I)'ADDRESS` et `A (L .. H)'ADDRESS` (LRM 13.7.2) ; `SYSTEM.TICK := 2.0**(-29)` (validé).

**Runtime.** `bin/system.ads` change : recompiler la bibliothèque prédéfinie (comme à chaque lot).

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `system.ads`

### SYSTEM.TICK (constante de SYSTEM)

**Ancre**

```ada
  MEMORY_SIZE		:constant		:= 2**48-1;						-- 48 bits d'adresse effective 256 To
  MAX_INT			:constant		:= 16#7FFFFFFFFFFFFFFF#;					-- 2**63-1 Evitement des debordements
  MIN_INT			:constant		:= -16#7FFFFFFFFFFFFFFF# - 1;					-- -(2**63) Evitement des debordements
  MAX_DIGITS		:constant		:= 15;							-- Pour virgule flottante
  MAX_MANTISSA		:constant		:= 63;							-- Pour virgule fixe
  FINE_DELTA		:constant		:= 2.0**(-63);
```

**Bloc à remplacer**

```ada
  TICK			:constant		:= 1.0**(-6);
```

**Bloc à insérer à la place**

```ada
  TICK			:constant		:= 2.0**(-29);							--| lot 72 : granularite de CALENDAR.CLOCK (TIME est un DURATION)
```


## `expander-declarations.adb`

### CODE_VC_NAME

**Ancre**

```ada
			------------
  procedure		CODE_VC_NAME		( VC_NAME :TREE; OBJECT_DECL :TREE := TREE_VOID )
  is			------------

    VC_ADDRESS		: TREE			:= D( SM_ADDRESS, VC_NAME );				-- adresse eventuelle

```

**Bloc à remplacer**

```ada
			--------------
    function		OVERLAY_TARGET		return TREE
    is			--------------
			--| C8 (oracle ADDR_OV1) : cible d'un overlay STATIQUE PAR NOM --
			--| << for X use at Y'ADDRESS >>, Y objet autonome (ni renames)
			--| ou PARAMETRE in.  La contrainte de NIVEAU appartient aux
			--| USAGERS : equation/LVA exigent le meme frame ; la voie
			--| parametre adresse FP(niveau cible) explicitement (univ_ops :
			--| VDP declare dans un BLOC, INC_LEVEL au-dessus de V).
			--| La resolution est alors DELEGUEE A
			--| FASMG par equation de symbole ( X_disp = Y_disp ) : meme
			--| cellule de frame, zero code -- et le seul schema qui couvre
			--| aussi les SCALAIRES (acces par VALEUR directe dans le slot,
			--| aucune indirection a detourner).  TREE_VOID sinon.
	  PREFIX	: TREE;
	  TARGET	: TREE;
    begin
      if  VC_ADDRESS = TREE_VOID  or else  VC_ADDRESS.TY /= DN_ATTRIBUTE  then
        return  TREE_VOID;
      end if;
      if  PRINT_NAME( D( LX_SYMREP, D( AS_USED_NAME_ID, VC_ADDRESS ) ) ) /= "ADDRESS"  then
        return  TREE_VOID;
      end if;
      PREFIX := D( AS_NAME, VC_ADDRESS );
      if  PREFIX.TY /= DN_USED_OBJECT_ID  then
        return  TREE_VOID;
      end if;

      TARGET := D( SM_DEFN, PREFIX );
      if  TARGET.TY in CLASS_VC_NAME  then
        if  DB( SM_RENAMES_OBJ, TARGET )  then								-- le _disp d'un renames porte une ADRESSE
	return TREE_VOID;
        end if;
      elsif  TARGET.TY = DN_IN_ID  or else  TARGET.TY = DN_IN_OUT_ID  then					-- C8 (univ_ops) : cible = PARAMETRE in --
        null;											--| slot = VALEUR (scalaire) ou @doublet (composite, n 91/94)
      else
        return TREE_VOID;
      end if;

      return  TARGET;

    end	OVERLAY_TARGET;
	--------------
```

**Bloc à insérer à la place**

```ada
			---------------
    procedure		CELLULE_ADRESSE
    is			---------------
			--| Lot 72 (LRM 13.5) : un objet a clause d'adresse est designe
			--| par une CELLULE-ADRESSE.  La cellule _disp recoit la valeur de
			--| l'expression d'adresse, evaluee a la declaration de l'objet ;
			--| aucune donnee n'est allouee.  Scalaire ou acces : lu et ecrit
			--| a travers la cellule (CODI.EST_INDIRECT, comme un renommant).
			--| Tableau ou record : la cellule est le data_ptr.  << for X use
			--| at Y'ADDRESS >> n'est qu'un cas particulier d'expression.
      VC_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, VC_NAME ) );
    begin
      PUT( "VAR " & VC_STR & "_disp, Q" );
      if  CODI.DEBUG  then PUT( tab50 & "; clause d'adresse : cellule-adresse" ); end if;
      NEW_LINE;
      DI( CD_LEVEL, VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
      EXPRESSIONS.CODE_EXP( VC_ADDRESS );
      PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & VC_STR & "_disp" );
    end	CELLULE_ADRESSE;
	---------------
```

### COMPILE_VC_NAME_INTEGER

**Ancre**

```ada
      is		-----------------------

        OPER_TYPE		: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
        INIT_EXP		: TREE		:= D( SM_INIT_EXP, VC_NAME );

      begin
```

**Bloc à remplacer**

```ada
        if  VC_ADDRESS /= TREE_VOID  then								-- C8 : clause d'adresse = OVERLAY (LRM 13.5)
	declare
	  TGT	: TREE	:= OVERLAY_TARGET;
	begin
	  if  TGT = TREE_VOID  or else  INIT_EXP /= TREE_VOID
		or else  TGT.TY  not in  CLASS_VC_NAME							-- parametre : pas de symbole _disp, pas d'equation
		or else  DI( CD_LEVEL, TGT ) /= INTEGER( CODI.CUR_LEVEL )					-- equation : meme frame requis (ex-garde du helper)
		or else  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, TGT ) ).TY  not in  CLASS_SCALAR			-- slot cible = VALEUR : l'equation exige la meme sorte des deux cotes
	  then
	    CODI.TROU( "COMPILE_VC_NAME_INTEGER overlay 'ADDRESS non statique-par-nom (ou avec init)", VC_NAME );	--| discrimine (n 122) : absolue/dynamique, renames, autre niveau ; retombee : objet DISTINCT, FINC SUSPECT
	  else
	    PUT( PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "_disp = " & PRINT_NAME( D( LX_SYMREP, TGT ) ) & "_disp" );
	    if  CODI.DEBUG  then PUT( tab50 & "; variable entiere OVERLAY : equation fasmg, meme slot" ); end if;
	    NEW_LINE;
	    DI( CD_LEVEL, VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
	    return;
	  end if;
	end;
        end if;

        PUT( "VAR " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "_disp, " & OPER_TYPE );
        if  CODI.DEBUG  then PUT( tab50 & "; variable entiere" ); end if;
        NEW_LINE;
        DI( CD_LEVEL,     VC_NAME, INTEGER( CODI.CUR_LEVEL ) );

```

**Bloc à insérer à la place**

```ada
        if  VC_ADDRESS /= TREE_VOID  then								-- lot 72 : clause d'adresse (LRM 13.5)
	CELLULE_ADRESSE;									--| valeur initiale ecrite A TRAVERS
        else											--| la cellule (CODI.STORE)
	PUT( "VAR " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "_disp, " & OPER_TYPE );
	if  CODI.DEBUG  then PUT( tab50 & "; variable entiere" ); end if;
	NEW_LINE;
	DI( CD_LEVEL,     VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
        end if;

```

### COMPILE_VC_NAME_FIXED

**Ancre**

```ada
      is		---------------------

        OPER_TYPE		: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
        INIT_EXP		: TREE		:= D( SM_INIT_EXP, VC_NAME );
        VAR_NAME		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, VC_NAME ) );
      begin
```

**Bloc à remplacer**

```ada
        if  VC_ADDRESS /= TREE_VOID  then								-- Clause adressage presente
	PUT_LINE( "; COMPILE_VC_NAME_FIXED ADDRESS CLAUSE non geree" );
	raise  PROGRAM_ERROR;
        end if;

<<NORMALE>>
       PUT( "VAR "  & VAR_NAME & "_disp, " & OPER_TYPE );
       if  CODI.DEBUG  then PUT( tab50  & "; variable fixed" ); end	if;
	NEW_LINE;
	DI( CD_LEVEL,     VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
```

**Bloc à insérer à la place**

```ada
        if  VC_ADDRESS /= TREE_VOID  then								-- lot 72 : clause d'adresse (LRM 13.5)
	CELLULE_ADRESSE;
        else
	PUT( "VAR "  & VAR_NAME & "_disp, " & OPER_TYPE );
	if  CODI.DEBUG  then PUT( tab50  & "; variable fixed" ); end	if;
	NEW_LINE;
	DI( CD_LEVEL,     VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
        end if;
```

### COMPILE_VC_NAME_FLOAT

**Ancre**

```ada
      is		---------------------

        OPER_TYPE		: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
        INIT_EXP		: TREE		:= D( SM_INIT_EXP, VC_NAME );

      begin
```

**Bloc à remplacer**

```ada
        if  VC_ADDRESS /= TREE_VOID  then								-- Clause adressage présente
	PUT_LINE( "; COMPILE_VC_NAME_FLOAT ADDRESS CLAUSE non geree" );
	raise  PROGRAM_ERROR;
        end if;

        PUT( "VAR " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "_disp, " & OPER_TYPE );
        if  CODI.DEBUG  then PUT( tab50 & "; variable flottante" ); end if;
        NEW_LINE;
        DI( CD_LEVEL, VC_NAME, INTEGER( CODI.CUR_LEVEL ) );

```

**Bloc à insérer à la place**

```ada
        if  VC_ADDRESS /= TREE_VOID  then								-- lot 72 : clause d'adresse (LRM 13.5)
	CELLULE_ADRESSE;
        else
	PUT( "VAR " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "_disp, " & OPER_TYPE );
	if  CODI.DEBUG  then PUT( tab50 & "; variable flottante" ); end if;
	NEW_LINE;
	DI( CD_LEVEL, VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
        end if;

```

### COMPILE_VC_NAME_BOOL_CHAR

**Ancre**

```ada
        is	-------------------------

	OPER_TYPE		: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
	INIT_EXP		: TREE		:= D( SM_INIT_EXP, VC_NAME );

        begin
```

**Bloc à remplacer**

```ada
	PUT( "VAR " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "_disp, " & OPER_TYPE );
	if  CODI.DEBUG  then PUT( tab50 & "; variable bool char enum" ); end if;
	NEW_LINE;

	DI( CD_LEVEL,     VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
	DB( CD_COMPILED,  VC_NAME, TRUE );

	if  INIT_EXP /= TREE_VOID  then
	  EXPRESSIONS.CODE_EXP( INIT_EXP );
	  EXPRESSIONS.CODE_RANGE_CHECK( TYPE_SPEC );						-- E-D1 : gamme du sous-type de l'objet
	  CODI.STORE( VC_NAME );
	end if;

        end	COMPILE_VC_NAME_BOOL_CHAR;
		-------------------------

      begin
        if  VC_ADDRESS /= TREE_VOID  then								-- Clause adressage présente
	PUT_LINE( "; COMPILE_VC_NAME_ENUMERATION ADDRESS CLAUSE non geree" );
	raise  PROGRAM_ERROR;
        end if;

```

**Bloc à insérer à la place**

```ada
	if  VC_ADDRESS /= TREE_VOID  then								-- lot 72 : clause d'adresse (LRM 13.5)
	  CELLULE_ADRESSE;
	else
	  PUT( "VAR " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "_disp, " & OPER_TYPE );
	  if  CODI.DEBUG  then PUT( tab50 & "; variable bool char enum" ); end if;
	  NEW_LINE;

	  DI( CD_LEVEL,     VC_NAME, INTEGER( CODI.CUR_LEVEL ) );
	end if;
	DB( CD_COMPILED,  VC_NAME, TRUE );

	if  INIT_EXP /= TREE_VOID  then
	  EXPRESSIONS.CODE_EXP( INIT_EXP );
	  EXPRESSIONS.CODE_RANGE_CHECK( TYPE_SPEC );						-- E-D1 : gamme du sous-type de l'objet
	  CODI.STORE( VC_NAME );
	end if;

        end	COMPILE_VC_NAME_BOOL_CHAR;
		-------------------------

      begin
```

### COMPILE_ACCESS_VAR

**Ancre**

```ada

        LVL		: LEVEL_NUM	renames CODI.CUR_LEVEL;
        LVL_STR		: constant STRING := IMAGE( CODI.CUR_LEVEL );
        VAR_STR		: constant STRING := PRINT_NAME( D( LX_SYMREP, VAR_ID ) );

      begin
```

**Bloc à remplacer**

```ada
        if  VC_ADDRESS /= TREE_VOID  then								-- Clause adressage présente
	PUT_LINE( "; COMPILE_ACCESS_VAR ADDRESS CLAUSE non geree" );
	raise  PROGRAM_ERROR;
        end if;

        DI( CD_LEVEL,     VAR_ID, INTEGER( LVL ) );
        DB( CD_COMPILED,  VAR_ID, TRUE );

        PUT_LINE( "VAR " & VAR_STR & "_disp, Q" );

        declare
		INIT_EXP		: TREE	:= D( SM_INIT_EXP, VAR_ID );
        begin
		if  INIT_EXP = TREE_VOID  then
		  PUT_LINE( tab & "LI" & tab & "0" );							-- null access
		else
		  EXPRESSIONS.CODE_EXP( INIT_EXP );
		  EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, VAR_ID ) );				-- sous-type d'acces contraint (3.8)
		end if;

		PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VAR_STR & "_disp" );
```

**Bloc à insérer à la place**

```ada
        DI( CD_LEVEL,     VAR_ID, INTEGER( LVL ) );
        DB( CD_COMPILED,  VAR_ID, TRUE );

        if  VC_ADDRESS /= TREE_VOID  then								-- lot 72 : clause d'adresse (LRM 13.5)
	CELLULE_ADRESSE;
        else
	PUT_LINE( "VAR " & VAR_STR & "_disp, Q" );
        end if;

        declare
		INIT_EXP		: TREE	:= D( SM_INIT_EXP, VAR_ID );
        begin
		if  INIT_EXP = TREE_VOID  then
		  PUT_LINE( tab & "LI" & tab & "0" );							-- null access
		else
		  EXPRESSIONS.CODE_EXP( INIT_EXP );
		  EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, VAR_ID ) );				-- sous-type d'acces contraint (3.8)
		end if;

		if  VC_ADDRESS /= TREE_VOID  then
		  CODI.STORE( VAR_ID );								--| lot 72 : a travers la cellule
		else
		  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VAR_STR & "_disp" );
		end if;
```

### COMPILE_ARRAY_VAR

**Ancre**

```ada
        LOCAL_TYPE_INFO_STR	:constant STRING		:= '_' & VC_STR & "__type";
        DIM_NBR		: NATURAL			:= 1;
        LVL		: LEVEL_NUM		renames CODI.CUR_LEVEL;
        LVL_STR		:constant STRING		:= IMAGE( CODI.CUR_LEVEL );
        ANONYMOUS_SUBTYPE	: BOOLEAN			:= FALSE;
        USE_LOCAL_TYPE_INFO	: BOOLEAN			:= FALSE;
```

**Bloc à remplacer**

```ada
        OVERLAY_TGT		: TREE			:= OVERLAY_TARGET;					-- C8 : overlay statique-par-nom (equation fasmg / LVA)
        OVERLAY_TGT_TYPE	: TREE			:= TREE_VOID;					-- vue complete du type de la cible (posee en tete de corps)
        OVERLAY_EQUATE	: BOOLEAN			:= FALSE;						-- cible COMPOSITE : equation, cellule data_ptr PARTAGEE
        OVERLAY_LVA		: BOOLEAN			:= FALSE;						-- cible SCALAIRE  : data_ptr := @slot de la cible (print_nod)
        DO_OVERLAY		: BOOLEAN			:= FALSE;
```

**Bloc à insérer à la place**

```ada
        PAR_ADRESSE		: BOOLEAN			:= VC_ADDRESS /= TREE_VOID;				-- lot 72 : clause d'adresse, cellule-adresse = data_ptr
```

### COMPILE_ARRAY_VAR (corps : calcul du recouvrement retire)

**Ancre**

```ada
        EXPRESSIONS.CODE_AGGREGATE( AGG, TYPE_SPEC );

      end UNCONSTRAINED_AGGREGATE_OBJECT;
	------------------------------

      begin
```

**Bloc à remplacer**

```ada
        if  OVERLAY_TGT /= TREE_VOID  then								-- C8 : la SORTE de la cible choisit le mecanisme
	OVERLAY_TGT_TYPE := CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, OVERLAY_TGT ) );
	OVERLAY_EQUATE   := OVERLAY_TGT.TY in CLASS_VC_NAME						-- parametre : pas de symbole _disp (TROU, cf. grille v2.2)
		     and then  DI( CD_LEVEL, OVERLAY_TGT ) = INTEGER( CODI.CUR_LEVEL )			-- equation/LVA : meme frame requis (ex-garde du helper)
		     and then  ( OVERLAY_TGT_TYPE.TY = DN_ARRAY   or else  OVERLAY_TGT_TYPE.TY = DN_CONSTRAINED_ARRAY
		     or else  OVERLAY_TGT_TYPE.TY = DN_RECORD  or else  OVERLAY_TGT_TYPE.TY = DN_CONSTRAINED_RECORD );
	OVERLAY_LVA      := OVERLAY_TGT.TY in CLASS_VC_NAME
		     and then  DI( CD_LEVEL, OVERLAY_TGT ) = INTEGER( CODI.CUR_LEVEL )
		     and then  OVERLAY_TGT_TYPE.TY in CLASS_SCALAR;
	DO_OVERLAY       := OVERLAY_EQUATE  or else  OVERLAY_LVA;
        end if;

```

**Bloc à insérer à la place**

```ada
(rien)
```

### COMPILE_ARRAY_VAR (cellule data_ptr)

**Ancre**

```ada
	  TYPES_DECLS.PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( TYPE_SPEC, SOURCE_CONSTRAINT );
	end if;
        end;

        TYPE_LEVEL := DI( CD_LEVEL, TYPE_SPEC );

```

**Bloc à remplacer**

```ada
        if  OVERLAY_EQUATE  then
	PUT( VC_STR & "_disp = " & PRINT_NAME( D( LX_SYMREP, OVERLAY_TGT ) ) & "_disp" );		-- C8 : OVERLAY, equation fasmg -- meme cellule data_ptr
	if  CODI.DEBUG  then PUT( tab50 & "; variable array OVERLAY : data_ptr partage (pas d'allocation)" ); end if;
	NEW_LINE;
        elsif  OVERLAY_LVA  then									-- C8 : cible SCALAIRE (print_nod, endianite) --
	PUT( "VAR " & VC_STR & "_disp, Q" );								--| le slot scalaire contient sa VALEUR : pas d'equation --
	if  CODI.DEBUG  then PUT( tab50 & "; variable array OVERLAY sur scalaire" ); end if;		--| le data_ptr de l'overlay = ADRESSE du slot cible
	NEW_LINE;
	PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & PRINT_NAME( D( LX_SYMREP, OVERLAY_TGT ) ) & "_disp" );
	PUT( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	if  CODI.DEBUG  then PUT( tab50 & "; array data ptr at _disp (OVERLAY, pas d'allocation)" ); end if;
	NEW_LINE;
        else
	if  VC_ADDRESS /= TREE_VOID  then
	  CODI.TROU( "COMPILE_ARRAY_VAR overlay 'ADDRESS hors motif (non statique-par-nom, ou cible ni composite ni scalaire)", VC_NAME );	--| discrimine (n 122) ; retombee : objet DISTINCT, FINC SUSPECT
	end if;
```

**Bloc à insérer à la place**

```ada
        if  PAR_ADRESSE  then										-- lot 72 : clause d'adresse (LRM 13.5) --
	CELLULE_ADRESSE;									--| data_ptr := adresse donnee, pas d'allocation
        else
```

### COMPILE_ARRAY_VAR (INITIALIZE : valeur initiale a travers le data_ptr)

**Ancre**

```ada
        NEW_LINE;
				----------
				INITIALIZE:
        declare
	INIT_EXP		: TREE		:= D( SM_INIT_EXP, VC_NAME );
        begin
```

**Bloc à remplacer**

```ada
	if  DO_OVERLAY  then									-- C8 : OVERLAY -- les data sont celles de la cible
	  if  INIT_EXP = TREE_VOID  then
	    null;										--| ni allocation ni init ; __u (vue cible) pose ci-dessus
	  elsif  INIT_EXP.TY = DN_AGGREGATE  and then  TYPE_SPEC.TY /= DN_ARRAY  then
			--| print_nod (detection d'endianite) : init A TRAVERS l'overlay --
			--| PAS d'allocation ; l'agregat s'ecrit dans la memoire de la
			--| CIBLE via [_disp].  LRM 13.5 : l'elaboration de l'objet ECRIT
			--| l'emplacement vise -- c'est le but meme de l'idiome.
	    PUT_LINE( tab &  "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	    EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );
	  else
	    CODI.TROU( "COMPILE_ARRAY_VAR overlay : forme d'initialisation non observee", INIT_EXP );	--| n 122 ; un litteral chaine RE-POINTERAIT _disp sur la CONSTANTE -- jamais ici
```

**Bloc à insérer à la place**

```ada
	if  PAR_ADRESSE  then									-- lot 72 : les donnees sont a l'adresse donnee --
			--| ni allocation, ni partage des donnees d'un litteral : la valeur
			--| initiale s'ecrit A TRAVERS le data_ptr (LRM 13.5 : l'elaboration
			--| ecrit l'emplacement vise ; print_nod, detection d'endianite).
	  if  INIT_EXP = TREE_VOID  then
	    null;
	  elsif  TYPE_SPEC.TY = DN_ARRAY  then
	    CODI.TROU( "COMPILE_ARRAY_VAR clause d'adresse : objet non contraint", INIT_EXP );
	  elsif  INIT_EXP.TY = DN_AGGREGATE  then
	    PUT_LINE( tab &  "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	    EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );
	  elsif  INIT_EXP.TY = DN_QUALIFIED  and then  D( AS_EXP, INIT_EXP ).TY = DN_AGGREGATE  then
	    PUT_LINE( tab &  "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	    EXPRESSIONS.CODE_AGGREGATE( D( AS_EXP, INIT_EXP ), TYPE_SPEC );
	  else
	    EXPRESSIONS.CODE_COPIE_TABLEAU( INIT_EXP, TYPE_SPEC, VC_STR & "_disp", VC_STR & "__u" );	--| longueurs controlees (lot 30)
```

### COMPILE_RECORD_VAR

**Ancre**

```ada
		   and then  TYPE_SPEC.TY /= DN_CONSTRAINED_RECORD					--| type a defauts : taille MAXIMALE, discriminants
		   and then  VC_NAME.TY /= DN_CONSTANT_ID						--| modifiables (etape 3).  Une constante, ou une
		   and then  CODI.A_DISCRIMINANTS_PAR_DEFAUT( TYPE_SPEC );				--| variable initialisee d'un type sans defauts, est
											--| contrainte par sa valeur (LRM 3.7.2).

        declare
```

**Bloc à remplacer**

```ada
	OVERLAY_TGT	: TREE		:= OVERLAY_TARGET;						-- C8 : overlay statique-par-nom (equation fasmg)
	DO_OVERLAY	: BOOLEAN		:= OVERLAY_TGT /= TREE_VOID
		and then  INIT_EXP = TREE_VOID
		and then  TYPE_SPEC.TY = DN_RECORD
		and then  IS_EMPTY( LIST( D( SM_DISCRIMINANT_S, TYPE_SPEC ) ) )
		and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, OVERLAY_TGT ) ).TY  not in  CLASS_SCALAR		-- slot cible = data_ptr requis :
		and then  not CODI.EST_ACCES( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, OVERLAY_TGT ) ) );			-- l'equation exige la meme sorte
        begin
	if  VC_ADDRESS /= TREE_VOID  and then  not DO_OVERLAY  then
	  CODI.TROU( "COMPILE_RECORD_VAR overlay 'ADDRESS non statique-par-nom (ou init/discriminants)", VC_NAME );	--| discrimine (n 122) : l'elaboration ecraserait la cible ; retombee : objet DISTINCT, FINC SUSPECT
	end if;

	if  DO_OVERLAY  then
	  if  OVERLAY_TGT.TY = DN_IN_ID  or else  OVERLAY_TGT.TY = DN_IN_OUT_ID  then				-- C8 : cible = PARAMETRE composite (univ_ops) --
	    PUT( "VAR " & VC_STR & "_disp, Q" );							--| son slot porte l'@doublet de l'ACTUEL (n 91/94) :
	    if  CODI.DEBUG  then  PUT( tab50 & "; variable record OVERLAY sur parametre" ); end if;		--| data_ptr := [[-ofs]+0] -- pas d'equation possible
	    NEW_LINE;
	    PUT_LINE( tab & "LA  " & IMAGE( DI( CD_LEVEL, OVERLAY_TGT ) ) & ", -"
			& PRINT_NAME( D( LX_SYMREP, OVERLAY_TGT ) ) & "_ofs" );				-- niveau de la CIBLE (VDP peut etre dans un bloc)
	    PUT_LINE( tab & "LA  ,  0" );
	    PUT( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	    if  CODI.DEBUG  then  PUT( tab50 & "; record data ptr at _disp (OVERLAY, data de l'actuel)" ); end if;
	    NEW_LINE;
	  else
	    PUT( VC_STR & "_disp = " & PRINT_NAME( D( LX_SYMREP, OVERLAY_TGT ) ) & "_disp" );			-- C8 : OVERLAY, equation fasmg -- meme cellule data_ptr, pas de __dat
	    if  CODI.DEBUG  then  PUT( tab50 & "; variable record OVERLAY : data_ptr partage" ); end if;
	    NEW_LINE;
	  end if;
	  PUT( "VAR " & VC_STR & "__u, Q" );								-- Ptr to rec
```

**Bloc à insérer à la place**

```ada
	PAR_ADRESSE	: BOOLEAN		:= VC_ADDRESS /= TREE_VOID;					-- lot 72 : clause d'adresse (LRM 13.5)
        begin
	if  PAR_ADRESSE  and then  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then
	  CODI.TROU( "COMPILE_RECORD_VAR clause d'adresse : record dynamique (option B)", VC_NAME );
	end if;

	if  PAR_ADRESSE  then										--| cellule-adresse = data_ptr, pas de __dat ;
	  CELLULE_ADRESSE;									--| valeurs initiales ou implicites ecrites
	  PUT( "VAR " & VC_STR & "__u, Q" );								--| A TRAVERS (agregat, BLKMOV, discriminants)
```

### CODE_NAMED_REP

**Ancre**

```ada

    if  NAMED_REP.TY = DN_ADDRESS  then
      declare
        OBJ_DEFN	: TREE	:= D( SM_DEFN, D( AS_NAME, NAMED_REP ) );
      begin
        if  OBJ_DEFN.TY in CLASS_VC_NAME  and then  D( SM_ADDRESS, OBJ_DEFN ) /= TREE_VOID  then
```

**Bloc à remplacer**

```ada
			--| INTENTIONNEL (C8, oracle ADDR_OV1, 01/08) : clause d'adresse
			--| d'OBJET entierement traitee a la DECLARATION via SM_ADDRESS --
			--| equation de symbole fasmg ( X_disp = Y_disp ), scalaires ET
			--| composites ; hors statique-par-nom le TROU est leve LA-BAS.
```

**Bloc à insérer à la place**

```ada
			--| INTENTIONNEL : clause d'adresse d'OBJET entierement traitee a
			--| la DECLARATION via SM_ADDRESS (lot 72 : cellule-adresse,
			--| CELLULE_ADRESSE de CODE_VC_NAME, toutes sortes d'objets).
```


## `expander-expressions-attributs.adb`

### CODE_ATTRIBUTE ('ADDRESS d'un prefixe indexe ou tranche)

**Ancre**

```ada
      and then  CHN_ATTR = "CONSTRAINED"
    then											--| lot 33 : A (I)'CONSTRAINED
      CODE_CONSTRAINED;
      return;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  ( PREFIX_NAME.TY = DN_INDEXED  or else  PREFIX_NAME.TY = DN_SLICE )
      and then  CHN_ATTR = "ADDRESS"
    then											--| lot 72 : A (I)'ADDRESS, A (L .. H)'ADDRESS
      CODE_ADDRESS;										--| (LRM 13.7.2 : adresse de tout objet)
      return;
    end if;

```


## `expander-expressions.adb`

### CODE_SELECTED (P.V, V designe par une cellule-adresse)

**Ancre**

```ada
        begin
	return  CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, DESIGNATOR ) );
        end	DESIG_TYPE;
		----------

      begin
```

**Bloc à remplacer**

```ada
        if  DESIGNATOR_DEFN.TY = DN_VARIABLE_ID  then
```

**Bloc à insérer à la place**

```ada
        if  DESIGNATOR_DEFN.TY = DN_VARIABLE_ID
	and then  CODI.EST_INDIRECT( DESIGNATOR_DEFN )
	and then  ( DESIG_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( DESIG_TYPE ) )
        then
			--| Lot 72 : P.V, V scalaire ou acces designe par une cellule-adresse
			--| (clause d'adresse, renommant) : la cellule porte l'adresse de V.
	if  IS_SOURCE  then
	  PUT( tab & OPER_LOADI_STR( DESIG_TYPE ) & tab & IMAGE( DI( CD_LEVEL, DESIGNATOR_DEFN ) ) & ", " );
	  REGIONS_PATH( DESIGNATOR_DEFN );
	  PUT_LINE( DESIGNATOR_STR & "_disp, 0" );
	else
	  PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, DESIGNATOR_DEFN ) ) & ", " );
	  REGIONS_PATH( DESIGNATOR_DEFN );
	  PUT_LINE( DESIGNATOR_STR & "_disp" );
	end if;

        elsif  DESIGNATOR_DEFN.TY = DN_VARIABLE_ID  then
```

### CODE_SELECTED (PTR.C, PTR acces designe par une cellule-adresse)

**Ancre**

```ada
	    end	if;

	    PUT( tab & ", 0, " );
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR );

```

**Bloc à insérer après l'ancre**

```ada
	  elsif  CODI.EST_INDIRECT( D( SM_DEFN, NAME ) )
	    and then  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, D( SM_DEFN, NAME ) ) ) )
	  then
			--| Lot 72 : PTR.C, PTR acces designe par une cellule-adresse (clause
			--| d'adresse, renommant) : la cellule porte l'adresse de PTR --
			--| empiler cette adresse, l'indirection [@+0] rend PTR (comme un
			--| formel in d'acces ci-dessus).
	    PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", " );
	    REGIONS_PATH( D( SM_DEFN, NAME ) );
	    PUT_LINE( PRINT_NAME( D( LX_SYMREP, NAME ) ) & "_disp" );
	    if  ( DESIG_TYPE.TY in CLASS_SCALAR
			  or else CODI.EST_ACCES( DESIG_TYPE ) )
			  and  IS_SOURCE  then
	      PUT( tab & OPER_LOADI_STR( DESIG_TYPE ) );
	    else
	      PUT( tab & "LIVA " );
	    end	if;
	    PUT( tab & ", 0, " );
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR );

```

### CODE_OBJECT_ADDRESS

**Ancre**

```ada
        OBJ_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) );			--| lot 69 : vue pleine (prive scalaire :
        DEFN_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );			--| ITEM'ADDRESS de SEQUENTIAL_IO, ce2201f)
        DEFN_LVL	: INTEGER		:= DI( CD_LEVEL, DEFN );

      begin
      -- Cas d’un alias déjà construit : son _disp contient l’adresse réelle.
```

**Bloc à remplacer**

```ada
        if  DEFN.TY in CLASS_VC_NAME  and then  DB( SM_RENAMES_OBJ, DEFN )
```

**Bloc à insérer à la place**

```ada
        if  EST_INDIRECT( DEFN )									--| lot 72 : renommant ou clause d'adresse
```

### CODE_VC_ID

**Ancre**

```ada
    VC_LEVEL	: LEVEL_NUM	:= DI( CD_LEVEL, VC_ID );
    VC_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, VC_ID ) );

  begin
    VC_TYPE := FULL_TYPE_VIEW( VC_TYPE );									--| regle unique de percage (suit SM_DERIVED) -- temoin CONV_DER1

```

**Bloc à remplacer**

```ada
    if  DB( SM_RENAMES_OBJ, VC_ID )  then
      if  VC_TYPE.TY in CLASS_SCALAR  then
```

**Bloc à insérer à la place**

```ada
    if  EST_INDIRECT( VC_ID )  then									--| lot 72 : renommant ou clause d'adresse
      if  VC_TYPE.TY in CLASS_SCALAR  or else  EST_ACCES( VC_TYPE )  then				--| un acces est une cellule, comme LOAD_MEM
```


## `expander-instructions.adb`

### COPIE_PAR_VALEUR

**Ancre**

```ada
      then
        return FALSE;
      end if;
      if  ACT.TY = DN_USED_OBJECT_ID  then
        DEFN := D( SM_DEFN, ACT );
        if  DEFN.TY = DN_VARIABLE_ID  then
```

**Bloc à remplacer**

```ada
	return  not DB( SM_RENAMES_OBJ, DEFN );
```

**Bloc à insérer à la place**

```ada
	return  not CODI.EST_INDIRECT( DEFN );								--| lot 72 : ni renommant, ni clause d'adresse
```

### CODE_PROCEDURE_CALL (actuel out / in out designe par une cellule-adresse)

**Ancre**

```ada
	    end if;

	  elsif  DEFN.TY = DN_VARIABLE_ID  then
	    if FRM_PRM_ID.TY = DN_IN_ID then
	      LOAD_MEM( DEFN );
	    else
```

**Bloc à remplacer**

```ada
	      if  D( SM_OBJ_TYPE, DEFN ).TY in CLASS_SCALAR  then
```

**Bloc à insérer à la place**

```ada
	      if  CODI.EST_INDIRECT( DEFN )
	        and then  ( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DEFN ) ).TY in CLASS_SCALAR
			or else  CODI.EST_ACCES( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DEFN ) ) ) )
	      then										--| lot 72 : la cellule porte l'adresse
	        PUT( tab & "LA" & ' ' & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' & tab );	--| de l'objet (clause d'adresse,
	        REGIONS_PATH( DEFN );								--| renommant) : @actuel = son contenu
	        PUT_LINE( DEFN_STR & "_disp" );

	      elsif  D( SM_OBJ_TYPE, DEFN ).TY in CLASS_SCALAR  then
```

### CODE_ASSIGN (MANAGE_RENAMES)

**Ancre**

```ada

        begin
				-- Resolve private to full type -- regle unique de percage (suit
				-- SM_DERIVED : temoin CONV_DER1 30/07, DS := DSET(S), derive d'un prive)
	NAME_TYPE := CODI.FULL_TYPE_VIEW( NAME_TYPE );

```

**Bloc à remplacer**

```ada
	if  DEFN.TY in CLASS_VC_NAME  and then  DB( SM_RENAMES_OBJ, DEFN )  then
```

**Bloc à insérer à la place**

```ada
	if  CODI.EST_INDIRECT( DEFN )  then								--| lot 72 : renommant ou clause d'adresse
```


## `expander-utils.adb`

### EST_INDIRECT (nouvelle fonction)

**Ancre**

```ada
    end if;
    return FULL_TYPE_VIEW( D( SM_DESIG_TYPE, A ) );
  end	TABLEAU_DESIGNE;
	---------------


```

**Bloc à insérer après l'ancre**

```ada
		--^^^^^^^^^^^^--
  function	  EST_INDIRECT		( DEFN : TREE )	return BOOLEAN
  is		--------------
		--| Lot 72 (LRM 8.5, 13.5) : objet designe par une CELLULE-ADRESSE --
		--| son _disp porte l'adresse de la donnee, lue par LIx, ecrite par
		--| SIx.  Renommant d'objet, ou objet a clause d'adresse (SM_ADDRESS,
		--| ecrit dans la bibliotheque : vrai aussi depuis une autre unite).
		--| Pour un composite, le _disp est de toute facon le data_ptr.
  begin
    return  DEFN.TY in CLASS_VC_NAME
	and then  ( DB( SM_RENAMES_OBJ, DEFN )  or else  D( SM_ADDRESS, DEFN ) /= TREE_VOID );
  end	EST_INDIRECT;
	------------


```

### LOAD_MEM

**Ancre**

```ada
    else												-- NON PARAM
      declare
        OBJ_TYPE	:TREE	:= D( SM_OBJ_TYPE, DEFN );
      begin
        OBJ_TYPE := FULL_TYPE_VIEW( OBJ_TYPE );								--| vue pleine (prive derive hors paquetage : SM_DERIVED)

```

**Bloc à remplacer**

```ada
        if DEFN.TY in CLASS_VC_NAME  and then  DB( SM_RENAMES_OBJ, DEFN )  then
```

**Bloc à insérer à la place**

```ada
        if  EST_INDIRECT( DEFN )  then								--| lot 72 : renommant ou clause d'adresse
```

### STORE

**Ancre**

```ada
    end if;

    if  DEST_DEFN.TY = DN_OUT_ID  or  DEST_DEFN.TY = DN_IN_OUT_ID  then
      PUT_LINE( tab & "SI" & SIZ_CHAR & ' ' & INTEGER'IMAGE( STORE_LEVEL )
	& ',' & tab & '-' & DEST_DEFN_STR & "_ofs" );

```

**Bloc à insérer après l'ancre**

```ada
    elsif  EST_INDIRECT( DEST_DEFN )  then								--| lot 72 : la cellule porte l'ADRESSE
      PUT( tab & "SI" & SIZ_CHAR & ' ' & INTEGER'IMAGE( STORE_LEVEL ) & ',' & tab );		--| de la donnee (clause d'adresse,
      REGIONS_PATH( DEST_DEFN );										--| renommant) : ecriture a travers
      PUT_LINE( DEST_DEFN_STR & "_disp, 0" );

```


## `expander.adb`

### Specification de CODI (EST_INDIRECT)

**Ancre**

```ada

    function  TYPE_SIZE		( TYPE_SPEC :TREE )			return NATURAL;
    function  TYPE_INFO_STR		( TYPE_SPEC :TREE )			return STRING;
    function  FULL_TYPE_VIEW		( T : TREE )			return TREE;
    function  MODELE_FLOTTANT		( T : TREE; QUOI : CHARACTER )	return INTEGER;			--| LRM 3.5.7/3.5.8 : 'D' DIGITS 'B' MANTISSA 'S' SAFE_EMAX 'd' 'b' de la base
    function  EST_ACCES		( T : TREE )			return BOOLEAN;			--| DN_ACCESS ou DN_CONSTRAINED_ACCESS (3.8)
```

**Bloc à insérer après l'ancre**

```ada
    function  EST_INDIRECT		( DEFN : TREE )			return BOOLEAN;			--| lot 72 : objet renommant ou a clause d'adresse (_disp porte l'ADRESSE)
```


## `adrgen1.ada`

### Temoin adrgen1 (fichier nouveau)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
WITH SYSTEM; USE SYSTEM;
WITH ADRGEN1_0; USE ADRGEN1_0;
PROCEDURE ADRGEN1 IS
     -- LOT 72 : CLAUSES D'ADRESSE GENERALES (LRM 13.5).  UN OBJET A CLAUSE
     -- D'ADRESSE EST DESIGNE PAR UNE CELLULE-ADRESSE : ENTIER, ENUMERE,
     -- BOOLEEN, CARACTERE, FLOTTANT, FIXE, ACCES, TABLEAU, CHAINE, RECORD ;
     -- VALEUR INITIALE ECRITE A TRAVERS LA CELLULE, VALEUR IMPLICITE (NULL,
     -- COMPOSANTS PAR DEFAUT) ; X'ADDRESS = ADRESSE DONNEE ; DEUX OBJETS A LA
     -- MEME ADRESSE ; PARAMETRE OUT ; NOM DEVELOPPE P.V ; DEREFERENCE P.C ;
     -- RECOUVREMENT D'UNE VARIABLE LOCALE (ANCIENNE FORME C8) ; INSTANCE.
     TYPE COULEUR IS (ROUGE, VERT, BLEU);
     TYPE FIX IS DELTA 0.125 RANGE -100.0 .. 100.0;
     TYPE CELL;
     TYPE PTR IS ACCESS CELL;
     TYPE CELL IS
          RECORD
               V : INTEGER;
               N : PTR;
          END RECORD;
     TYPE TAB IS ARRAY (1 .. 10) OF INTEGER;
     TYPE REC IS
          RECORD
               A : INTEGER := 11;
               B : CHARACTER := 'B';
          END RECORD;
     TYPE ATAB IS ACCESS TAB;

     I  : INTEGER := 5;                   FOR I  USE AT Z1'ADDRESS;
     J  : INTEGER;                        FOR J  USE AT Z1'ADDRESS;
     C  : COULEUR := VERT;                FOR C  USE AT Z2 (1)'ADDRESS;
     B  : BOOLEAN := TRUE;                FOR B  USE AT Z2 (2)'ADDRESS;
     CH : CHARACTER := 'X';               FOR CH USE AT Z2 (3)'ADDRESS;
     F  : FLOAT := 2.5;                   FOR F  USE AT Z2 (4)'ADDRESS;
     X  : FIX := 1.5;                     FOR X  USE AT Z2 (5)'ADDRESS;
     P  : PTR;                            FOR P  USE AT Z2 (6)'ADDRESS;
     T  : TAB := (OTHERS => 7);           FOR T  USE AT Z2 (10)'ADDRESS;
     S  : STRING (1 .. 5) := "ABCDE";     FOR S  USE AT Z2 (20)'ADDRESS;
     R  : REC;                            FOR R  USE AT Z2 (25)'ADDRESS;
     PA : ATAB := NEW TAB'(OTHERS => 1);  FOR PA USE AT Z2 (30)'ADDRESS;

     PROCEDURE SET (V : OUT INTEGER) IS
     BEGIN
          V := IDENT_INT (42);
     END SET;

     PROCEDURE DOUBLE (V : IN OUT FLOAT) IS
     BEGIN
          V := V * 2.0;
     END DOUBLE;

     GENERIC
          TYPE ELEM IS PRIVATE;
          VAL : ELEM;
     PACKAGE GEN IS
          OBJ : ELEM := VAL;
          FOR OBJ USE AT Z1 (40)'ADDRESS;
     END GEN;

BEGIN
     TEST ("ADRGEN1", "CLAUSES D'ADRESSE GENERALES (LOT 72)");

     IF I'ADDRESS /= Z1'ADDRESS OR ELSE J'ADDRESS /= Z1'ADDRESS THEN
          FAILED ("ADRESSE DE I OU J");
     END IF;
     IF I /= 5 OR ELSE J /= 5 THEN
          FAILED ("VALEUR INITIALE DE I VUE PAR J");
     END IF;
     J := IDENT_INT (9);
     IF I /= 9 THEN
          FAILED ("J ECRIT, I NE LE VOIT PAS");
     END IF;
     SET (I);
     IF I /= 42 OR ELSE J /= 42 THEN
          FAILED ("PARAMETRE OUT");
     END IF;

     IF C /= VERT OR ELSE C'ADDRESS /= Z2 (1)'ADDRESS THEN
          FAILED ("ENUMERE");
     END IF;
     C := COULEUR'VAL (IDENT_INT (2));
     IF COULEUR'POS (C) /= 2 THEN
          FAILED ("ENUMERE ECRIT");
     END IF;
     IF NOT B OR ELSE CH /= 'X' THEN
          FAILED ("BOOLEEN OU CARACTERE");
     END IF;
     B := IDENT_BOOL (FALSE);
     CH := IDENT_CHAR ('Y');
     IF B OR ELSE CH /= 'Y' OR ELSE CH'ADDRESS /= Z2 (3)'ADDRESS THEN
          FAILED ("BOOLEEN OU CARACTERE ECRIT");
     END IF;
     IF F /= 2.5 OR ELSE X /= 1.5 THEN
          FAILED ("FLOTTANT OU FIXE");
     END IF;
     DOUBLE (F);
     X := X * 3;
     IF F /= 5.0 OR ELSE X /= 4.5 OR ELSE X'ADDRESS /= Z2 (5)'ADDRESS THEN
          FAILED ("FLOTTANT OU FIXE ECRIT");
     END IF;

     IF P /= NULL THEN
          FAILED ("ACCES : NULL IMPLICITE");
     END IF;
     P := NEW CELL'(1, NULL);
     P.V := IDENT_INT (2);
     P.N := P;
     IF P.N.V /= 2 OR ELSE P.ALL /= (2, P) OR ELSE P'ADDRESS /= Z2 (6)'ADDRESS THEN
          FAILED ("ACCES ECRIT, DEREFERENCE");
     END IF;

     IF T /= (1 .. 10 => 7) OR ELSE T'ADDRESS /= Z2 (10)'ADDRESS THEN
          FAILED ("TABLEAU INITIAL");
     END IF;
     T (3) := IDENT_INT (4);
     T (5 .. 6) := (8, 9);
     IF T /= (7, 7, 4, 7, 8, 9, 7, 7, 7, 7) THEN
          FAILED ("TABLEAU ECRIT");
     END IF;
     IF S /= "ABCDE" THEN
          FAILED ("CHAINE INITIALE");
     END IF;
     S (2 .. 3) := "XY";
     IF S /= "AXYDE" OR ELSE S'ADDRESS /= Z2 (20)'ADDRESS THEN
          FAILED ("CHAINE ECRITE");
     END IF;
     IF R.A /= 11 OR ELSE R.B /= 'B' THEN
          FAILED ("RECORD : COMPOSANTS PAR DEFAUT");
     END IF;
     R := (IDENT_INT (12), 'C');
     IF R /= (12, 'C') OR ELSE R'ADDRESS /= Z2 (25)'ADDRESS THEN
          FAILED ("RECORD ECRIT");
     END IF;
     PA (2) := IDENT_INT (5);
     IF PA.ALL (2) /= 5 OR ELSE PA (1) /= 1 THEN
          FAILED ("ACCES A TABLEAU");
     END IF;

     ADRGEN1_0.COMPTEUR := IDENT_INT (0);
     INCR;
     INCR;
     IF COMPTEUR /= 2 OR ELSE ADRGEN1_0.COMPTEUR /= 2
       OR ELSE COMPTEUR'ADDRESS /= Z3'ADDRESS THEN
          FAILED ("VARIABLE DE PAQUETAGE");
     END IF;

     DECLARE
          N  : INTEGER;
          NA : INTEGER;
          FOR NA USE AT N'ADDRESS;
          V  : TAB;
          W  : TAB;
          FOR W USE AT V'ADDRESS;
     BEGIN
          N := IDENT_INT (3);
          V := (OTHERS => IDENT_INT (6));
          IF NA /= 3 OR ELSE W (4) /= 6 THEN
               FAILED ("RECOUVREMENT D'UNE VARIABLE LOCALE");
          END IF;
     END;

     DECLARE
          PACKAGE INST IS NEW GEN (INTEGER, 77);
          K : INTEGER;
          FOR K USE AT Z1 (40)'ADDRESS;
     BEGIN
          IF K /= 77 OR ELSE INST.OBJ'ADDRESS /= Z1 (40)'ADDRESS THEN
               FAILED ("INSTANCE");
          END IF;
     END;

     RESULT;
END ADRGEN1;
```


## `adrgen1_0.ada`

### Unite prealable adrgen1_0 (fichier nouveau)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH SYSTEM;
PACKAGE ADRGEN1_0 IS
     -- LOT 72 : ZONES ADRESSEES PAR LE TEMOIN ADRGEN1, ET VARIABLE DE
     -- PAQUETAGE A CLAUSE D'ADRESSE LUE ET ECRITE DEPUIS UNE AUTRE UNITE.
     TYPE ZONE IS ARRAY (1 .. 64) OF LONG_INTEGER;
     Z1, Z2, Z3 : ZONE;
     COMPTEUR : INTEGER;
     FOR COMPTEUR USE AT Z3'ADDRESS;
     PROCEDURE INCR;
END ADRGEN1_0;

PACKAGE BODY ADRGEN1_0 IS
     PROCEDURE INCR IS
     BEGIN
          COMPTEUR := COMPTEUR + 1;
     END INCR;
END ADRGEN1_0;
```

