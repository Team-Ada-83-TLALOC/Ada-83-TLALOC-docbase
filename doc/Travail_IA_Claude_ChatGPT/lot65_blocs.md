# Lot 65 : instances copiées des paquetages génériques (lot C)

Instances des **paquetages** génériques par copie (note `claude/conception_generiques.md`, § 9), et ce qui se mesure autour.

- **Frontal.** Pour un générique **local** (déclaré dans un corps : `GENERIQUE_LOCAL`), la table de l'instanciation fait désigner l'actuel par le formel **avant** la copie de la spécification, et non plus seulement dans le corps (lot 64). Le **type** d'un formel est remplacé par le **sous-type actuel**, contraintes comprises (12.3.2) : là où il servait de type de base (`SM_BASE_TYPE`), la copie prend la base de l'actuel (`BASE_SI_ATTRIBUT_BASE`).
- **Expanseur.** Instance d'un générique local (`INSTANCE_COPIEE`) : paquetage ordinaire — `namespace <instance>` avec les déclarations de `SM_DECL_S`, la spécification copiée, puis aussitôt le corps copié (`STRUCTURES.CODE_PACKAGE_BODY`, rendu public). Le corps partagé d'un paquetage générique local n'est plus codé.
- **Contrôles à l'instanciation** (`CODE_CONTROLES_D_INSTANCIATION`, instances de sous-programmes et de paquetages) : 12.3.4 et 12.3.5 (contraintes des indices et des composants d'un type tableau formel, du sous-type désigné d'un type d'accès formel → CONSTRAINT_ERROR) ; 3.9 (instanciation avant le corps du générique dans la même partie déclarative → PROGRAM_ERROR ; corps notés par `NOTER_CORPS_GENERIQUE`).
- **Gestionnaires d'un corps de paquetage** (`CODE_BLOCK_BODY`) : le contexte de reprise des corps de sous-programmes, dans le cadre où le paquetage s'élabore (11.4.1) ; avant : `;ANOMALIE`, exception propagée.
- `EST_GENERIQUE_LOCAL` passe de `STRUCTURES` à `UTILS`.
- Témoins `geninst6` à `geninst8` (dans le patch).

Fins de ligne : `sem_phase` en CRLF, l'expanseur en LF ; le `.patch` les respecte.


Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations.adb`

### Nouvelles procédures CODE_CONTROLES_D_INSTANCIATION et CODE_DECLARATIONS_D_INSTANCE, avant CODE_INSTANCE_COPIEE

**Ancre**

```ada
    NEW_LINE;

  end	CODE_GENERIC_ACTUALS;
	--------------------


```

**Bloc à insérer après l'ancre**

```ada
			------------------------------
  procedure		CODE_CONTROLES_D_INSTANCIATION	( UNIT_KIND :TREE; UNIT_ID :TREE )
  is			------------------------------
		--| Lot 65 (LRM 12.3.4, 12.3.5) : a l'instanciation, les sous-types d'indice et de composant
		--| d'un type tableau formel, le sous-type designe d'un type d'acces formel, doivent avoir les
		--| memes contraintes que ceux de l'actuel, sinon CONSTRAINT_ERROR.  Formels et declarations de
		--| SM_DECL_S vont dans le meme ordre (une declaration par identificateur formel).
    MODELE	: TREE		:= D( AS_NAME, UNIT_KIND );
    FORMELS	: SEQ_TYPE;
    DECLS		: SEQ_TYPE	:= LIST( D( SM_DECL_S, UNIT_KIND ) );
    FORMEL	: TREE;
    DECL		: TREE;
    MAX_PAIRES	:constant	:= 64;
    PAIRES	: array( 1 .. MAX_PAIRES ) of TREE;						--| (type formel, sous-type actuel) deja vus :
    ACTUELS	: array( 1 .. MAX_PAIRES ) of TREE;						--| un formel peut nommer un formel precedent
    NB_PAIRES	: NATURAL	:= 0;									--| (ARRAY (T RANGE <>) OF ...)

		-----------
    function	VU_D_ICI		( T :TREE )	return TREE
    is		-----------
    begin
      for  K in 1 .. NB_PAIRES  loop
        if  PAIRES( K ) = T  then
	return ACTUELS( K );
        end if;
      end loop;
      return T;
    end	VU_D_ICI;
	-----------

		----------------
    procedure	MEMES_CONTRAINTES	( SF, SA :TREE )
    is		----------------
      F		: TREE	:= CODI.FULL_TYPE_VIEW( SF );
      A		: TREE	:= CODI.FULL_TYPE_VIEW( SA );
      LF, LA	: SEQ_TYPE;
      XF, XA	: TREE;
    begin
      if  F.TY = DN_INDEX  then F := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, F ) ); end if;
      if  A.TY = DN_INDEX  then A := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, A ) ); end if;
      F := CODI.FULL_TYPE_VIEW( VU_D_ICI( F ) );
      if  F = A  then
        return;
      end if;
      if  F.TY in CLASS_SCALAR  and then  A.TY in CLASS_SCALAR
        and then  D( SM_RANGE, F ) /= TREE_VOID  and then  D( SM_RANGE, A ) /= TREE_VOID
      then
        for  DERNIERE in BOOLEAN  loop
	CODE_BORNE_SOUS_TYPE( F, DERNIERE );
	CODE_BORNE_SOUS_TYPE( A, DERNIERE );
	if  F.TY = DN_FLOAT  then PUT_LINE( tab & "FCNE" ); else PUT_LINE( tab & "CNE" ); end if;
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
      elsif  F.TY = DN_CONSTRAINED_ARRAY  and then  A.TY = DN_CONSTRAINED_ARRAY  then
        LF := LIST( D( SM_INDEX_SUBTYPE_S, F ) );
        LA := LIST( D( SM_INDEX_SUBTYPE_S, A ) );
        while  not IS_EMPTY( LF )  and then  not IS_EMPTY( LA )  loop
	POP( LF, XF ); POP( LA, XA );
	MEMES_CONTRAINTES( XF, XA );
        end loop;
      end if;
    end	MEMES_CONTRAINTES;
	----------------

		-----------------
    procedure	CONTROLER_FORMEL	( SF, SA :TREE )
    is		-----------------
      F		: TREE	:= SF;
      A		: TREE	:= CODI.FULL_TYPE_VIEW( SA );
      BF, BA	: TREE;
      LF, LA	: SEQ_TYPE;
      XF, XA	: TREE;
    begin
      if  F.TY = DN_CONSTRAINED_ARRAY  or else  F.TY = DN_ARRAY  then
        if  A.TY /= DN_CONSTRAINED_ARRAY  and then  A.TY /= DN_ARRAY  then
	return;
        end if;
        if  F.TY = DN_CONSTRAINED_ARRAY  then
	MEMES_CONTRAINTES( F, A );							--| contrainte d'indice du formel contraint
	BF := D( SM_BASE_TYPE, F );
        else
	BF := F;
        end if;
        BA := A;
        if  BA.TY = DN_CONSTRAINED_ARRAY  then BA := D( SM_BASE_TYPE, BA ); end if;
        if  F.TY = DN_ARRAY  then								--| sous-types d'indice du formel non contraint
	LF := LIST( D( SM_INDEX_S, BF ) );
	LA := LIST( D( SM_INDEX_S, BA ) );
	while  not IS_EMPTY( LF )  and then  not IS_EMPTY( LA )  loop
	  POP( LF, XF ); POP( LA, XA );
	  MEMES_CONTRAINTES( XF, XA );
	end loop;
        end if;
        MEMES_CONTRAINTES( D( SM_COMP_TYPE, BF ), D( SM_COMP_TYPE, BA ) );		--| sous-type des composants

      elsif  F.TY = DN_ACCESS  or else  F.TY = DN_CONSTRAINED_ACCESS  then
        if  A.TY = DN_ACCESS  or else  A.TY = DN_CONSTRAINED_ACCESS  then
	MEMES_CONTRAINTES( D( SM_DESIG_TYPE, F ), D( SM_DESIG_TYPE, A ) );		--| sous-type designe
        end if;
      end if;
    end	CONTROLER_FORMEL;
	-----------------

		-----------------------
    function	REGION_D_ELABORATION	( ID :TREE )	return TREE
    is		-----------------------
      R		: TREE	:= D( XD_REGION, ID );						--| premiere region non paquetage : les declarations
    begin											--| d'un paquetage s'elaborent avec celles de son
      while  R /= TREE_VOID  and then  R.TY = DN_PACKAGE_ID  loop					--| englobant, dans l'ordre du texte
        R := D( XD_REGION, R );
      end loop;
      return R;
    end	REGION_D_ELABORATION;
	-----------------------

  begin
    while  MODELE.TY = DN_SELECTED  loop
      MODELE := D( AS_DESIGNATOR, MODELE );
    end loop;
    if  D( SM_BODY, D( SM_DEFN, MODELE ) ) /= TREE_VOID						--| LRM 3.9 : corps du generique pas encore
      and then  not CODI.CORPS_GENERIQUE_NOTE( D( SM_DEFN, MODELE ) )					--| elabore, dans la meme partie declarative
      and then  REGION_D_ELABORATION( D( SM_DEFN, MODELE ) ) = REGION_D_ELABORATION( UNIT_ID )		--| (ailleurs : instance dans un corps appele
      and then  REGION_D_ELABORATION( UNIT_ID ) /= TREE_VOID						--| plus tard, controle dynamique non fait ;
    then											--| bibliotheque : ordre d'elaboration des unites)
      PUT_LINE( tab & "LCA" & tab & "STANDARD.PROGRAM_ERROR__exc.data_ptr" );
      PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_CURRENT_disp" );
      PUT_LINE( tab & "BRA" & tab & "STANDARD.exc_raise_" );
    end if;
    FORMELS := LIST( D( SM_GENERIC_PARAM_S, D( SM_DEFN, MODELE ) ) );
    while  not IS_EMPTY( FORMELS )  and then  not IS_EMPTY( DECLS )  loop
      POP( FORMELS, FORMEL );
      if  FORMEL.TY = DN_TYPE_DECL  then
        POP( DECLS, DECL );
        if  DECL.TY = DN_SUBTYPE_DECL  then
	CONTROLER_FORMEL( D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, FORMEL ) ),
			  D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, DECL ) ) );
	if  NB_PAIRES < MAX_PAIRES  then
	  NB_PAIRES := NB_PAIRES + 1;
	  PAIRES( NB_PAIRES )  := D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, FORMEL ) );
	  ACTUELS( NB_PAIRES ) := D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, DECL ) );
	end if;
        end if;
      elsif  FORMEL.TY = DN_IN  or else  FORMEL.TY = DN_IN_OUT  or else  FORMEL.TY = DN_OUT  then
        declare
	NOMS	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, FORMEL ) );
	NOM	: TREE;
        begin
	while  not IS_EMPTY( NOMS )  and then  not IS_EMPTY( DECLS )  loop
	  POP( NOMS, NOM );
	  POP( DECLS, DECL );
	end loop;
        end;
      elsif  FORMEL.TY = DN_SUBPROG_ENTRY_DECL  then
        POP( DECLS, DECL );
      end if;
    end loop;

  end	CODE_CONTROLES_D_INSTANCIATION;
	------------------------------


			----------------------------
  procedure		CODE_DECLARATIONS_D_INSTANCE	( DECL_S :TREE )
  is			----------------------------
		--| SM_DECL_S d'une instance copiee (formels -> actuels).  SUBTYPE T IS ACTUEL : sans
		--| contrainte, T designe le sous-type actuel lui-meme (noeud partage ; le frontal fait
		--| d'ailleurs designer l'actuel par le formel dans la copie) : rien a elaborer, et les CD_*
		--| de l'actuel ne doivent pas etre ecrases.
    DECLS	: SEQ_TYPE	:= LIST( DECL_S );
    DECL	: TREE;
  begin
    while  not IS_EMPTY( DECLS )  loop
      POP( DECLS, DECL );
      if  DECL.TY = DN_SUBTYPE_DECL
        and then  D( XD_SOURCE_NAME, D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, DECL ) ) ) /= D( AS_SOURCE_NAME, DECL )
      then
        null;
      else
        CODE_DECL( DECL );
      end if;
    end loop;

  end	CODE_DECLARATIONS_D_INSTANCE;
	----------------------------


```

### CODE_INSTANCE_COPIEE : contrôles, déclarations factorisées

**Ancre**

```ada
					   & '_' & LABEL_STR( LBL );
  begin
    DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );
    DI( CD_LEVEL, SOURCE_NAME, INTEGER( CODI.CUR_LEVEL ) + 1 );						--| niveau d'execution du corps (cf. CODE_SUBPROGRAM_BODY)
    DB( CD_COMPILED, SOURCE_NAME, TRUE );

```

**Bloc à remplacer**

```ada
    PUT( "namespace " & INSTANCE & "__A" );								--| cf. CODI.EST_DECLARATION_D_INSTANCE
    if  CODI.DEBUG  then PUT( tab50 & ";---------- instance copiee : formels et actuels" ); end if;
    NEW_LINE;
    declare
      DECLS	: SEQ_TYPE	:= LIST( D( SM_DECL_S, D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ) ) );
      DECL	: TREE;
    begin
      while  not IS_EMPTY( DECLS )  loop
        POP( DECLS, DECL );
        if  DECL.TY = DN_SUBTYPE_DECL
	and then  D( XD_SOURCE_NAME, D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, DECL ) ) ) /= D( AS_SOURCE_NAME, DECL )
        then
	null;										--| SUBTYPE T IS ACTUEL : sans contrainte, T designe le
        else										--| sous-type actuel lui-meme (noeud partage) : rien a
	CODE_DECL( DECL );									--| elaborer, ses CD_* ne doivent pas etre ecrases
        end if;
      end loop;
    end;
```

**Bloc à insérer à la place**

```ada
    CODE_CONTROLES_D_INSTANCIATION( D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ), SOURCE_NAME );
    PUT( "namespace " & INSTANCE & "__A" );								--| cf. CODI.EST_DECLARATION_D_INSTANCE
    if  CODI.DEBUG  then PUT( tab50 & ";---------- instance copiee : formels et actuels" ); end if;
    NEW_LINE;
    CODE_DECLARATIONS_D_INSTANCE( D( SM_DECL_S, D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ) ) );
```

### CODE_PACKAGE_DECL : fonction INSTANCE_COPIEE

**Ancre**

```ada
    SAVE_MODEL_SEQ		: SEQ_TYPE		:= CODI.GENERIC_MODEL_DECL_SEQ;
    CAS_NORMAL		: BOOLEAN			:= PACK_NAME /= "STANDARD" and PACK_NAME /= "_STANDRD";
    SAVE_IN_GENERIC_INSTANTIATION	: BOOLEAN := CODI.IN_GENERIC_INSTANTIATION;
    SAVE_INSTANTIATION_MODEL_NAME	: TREE	:= CODI.INSTANTIATION_MODEL_NAME;
    SAVE_OUTPUT_CODE		: BOOLEAN := CODI.OUTPUT_CODE;

```

**Bloc à insérer après l'ancre**

```ada
		---------------
    function	INSTANCE_COPIEE	return BOOLEAN
    is		---------------
		--| Lot 65 : instance d'un generique LOCAL (frontal : copie de la specification ou un type
		--| formel designe l'actuel, copie du corps), hors corps generique partage.
      MODELE	: TREE;
    begin
      if  UNIT_KIND.TY /= DN_INSTANTIATION  or else  CODI.IN_GENERIC_BODY  then
        return FALSE;
      end if;
      MODELE := D( AS_NAME, UNIT_KIND );
      while  MODELE.TY = DN_SELECTED  loop
        MODELE := D( AS_DESIGNATOR, MODELE );
      end loop;
      MODELE := D( SM_DEFN, MODELE );
      return  MODELE.TY = DN_GENERIC_ID  and then  CODI.EST_GENERIQUE_LOCAL( MODELE );
    end	INSTANCE_COPIEE;
	---------------

```

### CODE_PACKAGE_DECL : instance copiée (contrôles, déclarations, spécification)

**Ancre**

```ada
			--| (SUBPROGRAM_ORIGIN) et d'exceptions (pilier 11).  Avant
			--| cette garde : namespace _SYSTEM VIDE emis + TROU CODE_HEADER.
      return;
    end if;


```

**Bloc à remplacer**

```ada
    if  CAS_NORMAL  then
      PUT_LINE( PACK_NAME & " = '" & PACK_NAME & "'" );
      PUT( "namespace " & PACK_NAME );
    end if;
    if  UNIT_KIND.TY = DN_INSTANTIATION
```

**Bloc à insérer à la place**

```ada
    if  INSTANCE_COPIEE  then
      CODE_CONTROLES_D_INSTANCIATION( UNIT_KIND, PACK_ID );
    end if;
    if  CAS_NORMAL  then
      PUT_LINE( PACK_NAME & " = '" & PACK_NAME & "'" );
      PUT( "namespace " & PACK_NAME );
    end if;
    if  INSTANCE_COPIEE  then										--| lot 65 : paquetage ordinaire (LRM 12.3)
      if  CODI.DEBUG  then PUT( tab50 & ";---------- instance copiee de paquetage generique" ); end if;
      NEW_LINE;
      CODE_DECLARATIONS_D_INSTANCE( D( SM_DECL_S, UNIT_KIND ) );
      CODE_PACKAGE_SPEC( D( SM_SPEC, PACK_ID ) );

    elsif  UNIT_KIND.TY = DN_INSTANTIATION
```

### CODE_PACKAGE_DECL : corps de l'instance aussitôt après

**Ancre**

```ada
    if  CAS_NORMAL  then
      PUT_LINE( "end namespace" );
    end if;
    DB( CD_COMPILED, PACK_ID, TRUE );
    if  CODI.DEBUG  then  NEW_LINE; end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  INSTANCE_COPIEE  and then  D( XD_BODY, PACK_ID ).TY = DN_PACKAGE_BODY  then			--| lot 65 : corps de l'instance elabore
      STRUCTURES.CODE_PACKAGE_BODY( D( XD_BODY, PACK_ID ) );						--| aussitot apres sa specification (12.3)
    end if;

```


## `expander-structures.adb`

### Retrait d'EST_GENERIQUE_LOCAL (passée dans UTILS)

**Ancre**

```ada
    end if;

  end	CODE_GENERIC_FRAME_OFFSETS;
	--------------------------


```

**Bloc à remplacer**

```ada
			-------------------
  function		EST_GENERIQUE_LOCAL	( GENERIC_ID :TREE )	return BOOLEAN
  is			-------------------
		--| Lot 64 : un generique declare dans un corps (sous-programme, tache,
		--| bloc ; au travers de paquetages) n'est instanciable que dans la
		--| compilation qui l'analyse : toutes ses instances y ont leur corps
		--| copie par le frontal (lot 63), son corps partage n'a pas a etre code.
		--| Un generique de paquetage de bibliotheque garde son corps partage
		--| (instanciations depuis d'autres unites).
    REGION	: TREE	:= D( XD_REGION, GENERIC_ID );
  begin
    while  REGION /= TREE_VOID  and then  REGION /= TREE_NIL  loop
      case  REGION.TY  is
      when  DN_PROCEDURE_ID | DN_FUNCTION_ID | DN_OPERATOR_ID | DN_TASK_BODY_ID | DN_BLOCK_LOOP_ID =>
        return TRUE;
      when  DN_PACKAGE_ID =>
        REGION := D( XD_REGION, REGION );
      when  others =>
        return FALSE;										--| generique englobant : corps partage (inchange)
      end case;
    end loop;
    return FALSE;

  end	EST_GENERIQUE_LOCAL;
	-------------------


```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_SUBPROGRAM_BODY : corps générique noté

**Ancre**

```ada
    SAVE_GOTO_BASE		: GOTO_LBL_IDX	:= CODI.GOTO_BODY_BASE;
    SAVE_GOTO_TOP		: GOTO_LBL_IDX	:= CODI.GOTO_LBL_TOP;
    SAVE_GOTO_PEND_BASE	: GOTO_LBL_IDX	:= CODI.GOTO_PEND_BASE;
    SAVE_GOTO_PEND_TOP	: GOTO_LBL_IDX	:= CODI.GOTO_PEND_TOP;

  begin
```

**Bloc à remplacer**

```ada
    if  DECL_ID.TY = DN_GENERIC_ID  and then  not CODI.IN_GENERIC_BODY  and then  EST_GENERIQUE_LOCAL( DECL_ID )  then
```

**Bloc à insérer à la place**

```ada
    if  DECL_ID.TY = DN_GENERIC_ID  then
      CODI.NOTER_CORPS_GENERIQUE( DECL_ID );								--| lot 65 : point d'elaboration du corps (LRM 3.9)
    end if;
    if  DECL_ID.TY = DN_GENERIC_ID  and then  not CODI.IN_GENERIC_BODY  and then  CODI.EST_GENERIQUE_LOCAL( DECL_ID )  then
```

### CODE_PACKAGE_BODY : corps générique noté, corps partagé d'un générique local non codé

**Ancre**

```ada
    PACK_NAME	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, PACK_ID ) );
    PACK_DEF	: TREE		:= D( SM_FIRST, PACK_ID );
    PACK_BODY	: TREE		:= D( AS_BODY, PACKAGE_BODY );
    CAS_NORMAL	: BOOLEAN		:= PACK_NAME /= "STANDARD" and PACK_NAME /= "_STANDRD";
  begin
    if  PACK_DEF.TY = DN_GENERIC_ID  then
```

**Bloc à insérer après l'ancre**

```ada
      CODI.NOTER_CORPS_GENERIQUE( PACK_DEF );								--| lot 65 : point d'elaboration du corps (LRM 3.9)
    end if;
    if  PACK_DEF.TY = DN_GENERIC_ID  and then  not CODI.IN_GENERIC_BODY  and then  CODI.EST_GENERIQUE_LOCAL( PACK_DEF )  then
      return;											--| lot 65 : seules ses instances copiees sont codees
    end if;

    if  PACK_DEF.TY = DN_GENERIC_ID  then
```

### CODE_BLOCK_BODY : gestionnaires d'un corps de paquetage

**Ancre**

```ada
      HAS_HANDLERS		:constant BOOLEAN	:= not IS_EMPTY( LIST( D( AS_ALTERNATIVE_S, BLOCK_BODY ) ) );
      LVL_STR		:constant STRING	:= INTEGER'IMAGE( CODI.CUR_LEVEL );
      DSP_NUM		:constant LABEL_TYPE	:= NEW_LABEL;					-- la surcharge NUMERIQUE
      DSP_LBL		:constant STRING	:= LABEL_STR( DSP_NUM );
      POST_LBL		:constant STRING	:= NEW_LABEL;
      CTX_NAME		:constant STRING	:= "exc_ctx_" & LABEL_STR( DSP_NUM );
```

**Bloc à remplacer**

```ada

    begin
      if  HAS_HANDLERS  then
        if  IS_PACK_BODY  then
	PUT_LINE( ";ANOMALIE : handlers sur corps de package non modelises" );				--| DEFAUT DOCUMENTE (vague 5) : bruyant volontairement
												--| non fatal -- exceptions d'elaboration, differe
												--| (croiser pilier 11)

        else
			-- PILIER 11 : frame porteur -> contexte de reprise (push a begin:, apres
			-- l'elaboration : LRM 11.4.2 gratuit).  Publication d'EXC_TOP en DERNIER.
	PUT_LINE( "VAR" & tab & CTX_NAME & ", q," & INTEGER'IMAGE( 8 + CODI.CUR_LEVEL ) );			-- 7 en-tete + (lvl+1) display
	PUT_LINE( tab & "LA" & tab & "0, STANDARD.EXCEPTIONS_TOP_CTX_disp" );
	PUT_LINE( tab & "SA " & LVL_STR & ',' & tab & CTX_NAME );						-- PREV_CTX
	PUT_LINE( tab & "LCA" & tab & DSP_LBL );
	PUT_LINE( tab & "SA " & LVL_STR & ',' & tab & CTX_NAME & " + STANDARD._EXCEPTION_CONTEXT.DISPATCH" );	-- offset symbolique : suit le record Ada
	PUT_LINE( tab & "EXC_MACH " & LVL_STR & ',' & tab & CTX_NAME );					-- RBP RSP R13 R14 NXT_LVL FP(0..lvl)
	PUT_LINE( tab & "LVA " & LVL_STR & ',' & tab & CTX_NAME );
	PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_TOP_CTX_disp" );
	CODI.HANDLER_CTX_AT( CODI.CUR_LEVEL ) := TRUE;							-- pour les pops de CODE_RETURN / CODE_EXIT
        end if;
      end if;

      INSTRUCTIONS.CODE_STM_S( D( AS_STM_S, BLOCK_BODY ) );

      if  HAS_HANDLERS  and then  not IS_PACK_BODY  then
        CODI.HANDLER_CTX_AT( CODI.CUR_LEVEL ) := FALSE;							-- AVANT les handlers : leur contexte est
```

**Bloc à insérer à la place**

```ada
      CTX_ENGLOBANT		:constant BOOLEAN	:= CODI.HANDLER_CTX_AT( CODI.CUR_LEVEL );	--| lot 65 : un corps de paquetage partage le niveau

    begin
      if  HAS_HANDLERS  then
        begin											--| lot 65 : corps de paquetage (instance comprise) :
			-- PILIER 11 : frame porteur -> contexte de reprise (push a begin:, apres		--| meme contexte de reprise, dans le cadre englobant
			-- l'elaboration : LRM 11.4.2 gratuit).  Publication d'EXC_TOP en DERNIER.		--| ou il s'elabore (LRM 11.4.1)
	PUT_LINE( "VAR" & tab & CTX_NAME & ", q," & INTEGER'IMAGE( 8 + CODI.CUR_LEVEL ) );			-- 7 en-tete + (lvl+1) display
	PUT_LINE( tab & "LA" & tab & "0, STANDARD.EXCEPTIONS_TOP_CTX_disp" );
	PUT_LINE( tab & "SA " & LVL_STR & ',' & tab & CTX_NAME );						-- PREV_CTX
	PUT_LINE( tab & "LCA" & tab & DSP_LBL );
	PUT_LINE( tab & "SA " & LVL_STR & ',' & tab & CTX_NAME & " + STANDARD._EXCEPTION_CONTEXT.DISPATCH" );	-- offset symbolique : suit le record Ada
	PUT_LINE( tab & "EXC_MACH " & LVL_STR & ',' & tab & CTX_NAME );					-- RBP RSP R13 R14 NXT_LVL FP(0..lvl)
	PUT_LINE( tab & "LVA " & LVL_STR & ',' & tab & CTX_NAME );
	PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_TOP_CTX_disp" );
	CODI.HANDLER_CTX_AT( CODI.CUR_LEVEL ) := TRUE;							-- pour les pops de CODE_RETURN / CODE_EXIT
        end;
      end if;

      INSTRUCTIONS.CODE_STM_S( D( AS_STM_S, BLOCK_BODY ) );

      if  HAS_HANDLERS  then
        CODI.HANDLER_CTX_AT( CODI.CUR_LEVEL ) := IS_PACK_BODY  and then  CTX_ENGLOBANT;							-- AVANT les handlers : leur contexte est
```


## `expander-utils.adb`

### Tête du corps de UTILS : table des corps génériques notés

**Ancre**

```ada
					-----
	package body			UTILS
is					-----

  INT_LABEL	: LABEL_TYPE	:= 1;
  FS		: FILE_TYPE;
```

**Bloc à insérer après l'ancre**

```ada
  MAX_CORPS_NOTES	: constant	:= 256;									--| lot 65 : cf. NOTER_CORPS_GENERIQUE
  CORPS_GENERIQUES_NOTES	: array( 1 .. MAX_CORPS_NOTES ) of TREE;
  NB_CORPS_NOTES		: NATURAL	:= 0;
```

### EST_GENERIQUE_LOCAL (déplacée), NOTER_CORPS_GENERIQUE, CORPS_GENERIQUE_NOTE, avant EST_DECLARATION_D_INSTANCE

**Ancre**

```ada
    end if;

  end	  REGIONS_PATH;
	--============--


```

**Bloc à insérer après l'ancre**

```ada
			---------------------
  procedure		NOTER_CORPS_GENERIQUE	( GENERIC_ID :TREE )
  is			---------------------
		--| Lot 65 (LRM 3.9) : le corps d'un generique local n'est pas code (lot 64), mais son point
		--| d'elaboration compte : une instanciation de la meme partie declarative qui le precede leve
		--| PROGRAM_ERROR.  Liste des generiques dont le corps a ete atteint.
  begin
    if  NB_CORPS_NOTES < MAX_CORPS_NOTES  then
      NB_CORPS_NOTES := NB_CORPS_NOTES + 1;
      CORPS_GENERIQUES_NOTES( NB_CORPS_NOTES ) := GENERIC_ID;
    end if;

  end	NOTER_CORPS_GENERIQUE;
	---------------------


			--------------------
  function		CORPS_GENERIQUE_NOTE	( GENERIC_ID :TREE )	return BOOLEAN
  is			--------------------
  begin
    for  K in 1 .. NB_CORPS_NOTES  loop
      if  CORPS_GENERIQUES_NOTES( K ) = GENERIC_ID  then
        return TRUE;
      end if;
    end loop;
    return NB_CORPS_NOTES = MAX_CORPS_NOTES;							--| table pleine : ne pas lever a tort

  end	CORPS_GENERIQUE_NOTE;
	--------------------


			-------------------
  function		EST_GENERIQUE_LOCAL	( GENERIC_ID :TREE )	return BOOLEAN
  is			-------------------
		--| Lot 64 : un generique declare dans un corps (sous-programme, tache,
		--| bloc ; au travers de paquetages) n'est instanciable que dans la
		--| compilation qui l'analyse : toutes ses instances y ont leur corps
		--| copie par le frontal (lot 63), son corps partage n'a pas a etre code.
		--| Un generique de paquetage de bibliotheque garde son corps partage
		--| (instanciations depuis d'autres unites).
    REGION	: TREE	:= D( XD_REGION, GENERIC_ID );
  begin
    while  REGION /= TREE_VOID  and then  REGION /= TREE_NIL  loop
      case  REGION.TY  is
      when  DN_PROCEDURE_ID | DN_FUNCTION_ID | DN_OPERATOR_ID | DN_TASK_BODY_ID | DN_BLOCK_LOOP_ID =>
        return TRUE;
      when  DN_PACKAGE_ID =>
        REGION := D( XD_REGION, REGION );
      when  others =>
        return FALSE;										--| generique englobant : corps partage (inchange)
      end case;
    end loop;
    return FALSE;

  end	EST_GENERIQUE_LOCAL;
	-------------------


```


## `expander.adb`

### Spécification de UTILS

**Ancre**

```ada

    function  TAB50							return STRING;
    function  IMAGE			( I : NATURAL )			return STRING;

    procedure REGIONS_PATH		( ID : TREE; WITH_DOT :BOOLEAN := TRUE );
    function  EST_DECLARATION_D_INSTANCE ( ID :TREE; REGION :TREE )	return BOOLEAN;		--| lot 64 : namespace <instance>__A
```

**Bloc à insérer après l'ancre**

```ada
    function  EST_GENERIQUE_LOCAL	( GENERIC_ID :TREE )		return BOOLEAN;		--| lot 64 : instances toutes copiees
    procedure NOTER_CORPS_GENERIQUE	( GENERIC_ID :TREE );						--| lot 65 : corps (non code) d'un generique local atteint
    function  CORPS_GENERIQUE_NOTE	( GENERIC_ID :TREE )		return BOOLEAN;
```

### STRUCTURES : CODE_PACKAGE_BODY public

**Ancre**

```ada
				----------
  is

    procedure CODE_COMPILATION_UNIT	( COMPILATION_UNIT :TREE );
    procedure CODE_BLOCK_BODY		( BLOCK_BODY :TREE; IS_PACK_BODY :BOOLEAN := FALSE );
    procedure CODE_SUBPROGRAM_BODY	( SUBPROGRAM_BODY :TREE );					--| lot 64 : aussi pour le corps copie d'une instance
```

**Bloc à remplacer**

```ada


  private

    procedure CODE_WITH_CONTEXT	( CONTEXT_ELEM_S  :TREE; EMIT_INCLUDES :BOOLEAN := TRUE );
    procedure CODE_PACKAGE_BODY	( PACKAGE_BODY :TREE );
```

**Bloc à insérer à la place**

```ada
    procedure CODE_PACKAGE_BODY	( PACKAGE_BODY :TREE );						--| lot 65 : aussi pour le corps copie d'une instance


  private

    procedure CODE_WITH_CONTEXT	( CONTEXT_ELEM_S  :TREE; EMIT_INCLUDES :BOOLEAN := TRUE );
```


## `idl-sem_phase-gen_subs.adb`

### Nouvelle fonction BASE_SI_ATTRIBUT_BASE, avant SUBSTITUTE_ATTRIBUTES

**Ancre**

```ada

  end	REPLACE_NODE;
	--========--



```

**Bloc à insérer après l'ancre**

```ada
			---------------------
	function		BASE_SI_ATTRIBUT_BASE	( NODE :TREE; RANG :INTEGER; ANCIEN, VALEUR :TREE ) return TREE
  is
--|	UN TYPE FORMEL DE GENERIQUE LOCAL EST REMPLACE PAR LE SOUS-TYPE ACTUEL (FORMELS_TYPES_A_L_ACTUEL) ; LA OU IL
--|	SERVAIT DE TYPE DE BASE (ATTRIBUT SM_BASE_TYPE), C'EST LA BASE DE L'ACTUEL QU'IL FAUT.  (UNE COPIE EN COURS
--|	D'UN TYPE DE BASE DU CORPS A ENCORE POUR BASE L'ORIGINAL : ELLE N'EST PAS CONCERNEE)
    use IDL_TBL;
  begin
    if A_SPEC( N_SPEC( NODE.TY ).NS_FIRST_A + RANG - 1 ).ATTR = SM_BASE_TYPE
      and then  VALEUR.TY in CLASS_TYPE_SPEC  and then  VALEUR.TY /= DN_INCOMPLETE
      and then  D( SM_BASE_TYPE, VALEUR ) /= TREE_VOID
      and then  D( SM_BASE_TYPE, VALEUR ) /= VALEUR
      and then  D( SM_BASE_TYPE, VALEUR ) /= ANCIEN
    then
      return D( SM_BASE_TYPE, VALEUR );
    end if;
    return VALEUR;

  end	BASE_SI_ATTRIBUT_BASE;
	---------------------



```

### SUBSTITUTE_ATTRIBUTES : base de l'actuel pour SM_BASE_TYPE

**Ancre**

```ada
      ATTRIBUTE	:= DABS( I, NODE );
      OLD_ATTRIBUTE := ATTRIBUTE;

      SUBSTITUTE( ATTRIBUTE, NODE_HASH, H );

      if ATTRIBUTE /= OLD_ATTRIBUTE then
```

**Bloc à insérer après l'ancre**

```ada
        ATTRIBUTE := BASE_SI_ATTRIBUT_BASE( NODE, INTEGER( I ), OLD_ATTRIBUTE, ATTRIBUTE );
```

### SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY : idem

**Ancre**

```ada
      ATTRIBUTE	:= DABS (I, NODE);
      OLD_ATTRIBUTE := ATTRIBUTE;

      SUBSTITUTE( ATTRIBUTE, NODE_HASH, H );

      if ATTRIBUTE /= OLD_ATTRIBUTE then
```

**Bloc à insérer après l'ancre**

```ada
        ATTRIBUTE := BASE_SI_ATTRIBUT_BASE( NODE, INTEGER( I ), OLD_ATTRIBUTE, ATTRIBUTE );
```

### FORMELS_TYPES_A_L_ACTUEL : prend SM_DECL_S

**Ancre**

```ada
  end	CONTROLER_COPIE;
	---------------



			----------------------
```

**Bloc à remplacer**

```ada
	procedure		FORMELS_TYPES_A_L_ACTUEL	( UNIT_ID	  :TREE;
						  NODE_HASH :in out NODE_HASH_TYPE )
  is
--|	DANS LE CORPS COPIE, UN TYPE FORMEL DESIGNE LE SOUS-TYPE ACTUEL LUI-MEME (LRM 12.3) : LA TABLE, QUI L'ASSOCIE AU
--|	SOUS-TYPE "SUBTYPE T IS ACTUEL" DE SM_DECL_S (UTILE AU MODELE PARTAGE), RECOIT UNE ENTREE PLUS RECENTE, FORMEL ->
--|	ID DE L'ACTUEL ; LA DECLARATION DU SOUS-TYPE N'A ALORS RIEN A ELABORER
    INSTANCIATION	: constant TREE	:= D( SM_UNIT_DESC, UNIT_ID );
    DECLS		: SEQ_TYPE;
    DECL		: TREE;
    NOUVEAU	: TREE;
    ACTUEL	: TREE;
    MAILLON	: TREE;
  begin
    if INSTANCIATION.TY /= DN_INSTANTIATION then
      return;
    end if;
    DECLS := LIST( D( SM_DECL_S, INSTANCIATION ) );
```

**Bloc à insérer à la place**

```ada
	procedure		FORMELS_TYPES_A_L_ACTUEL	( DECL_S	  :TREE;
						  NODE_HASH :in out NODE_HASH_TYPE )
  is
--|	DANS LE CORPS COPIE, UN TYPE FORMEL DESIGNE LE SOUS-TYPE ACTUEL LUI-MEME (LRM 12.3) : LA TABLE, QUI L'ASSOCIE AU
--|	SOUS-TYPE "SUBTYPE T IS ACTUEL" DE SM_DECL_S (UTILE AU MODELE PARTAGE), RECOIT UNE ENTREE PLUS RECENTE, FORMEL ->
--|	ID DE L'ACTUEL ; LA DECLARATION DU SOUS-TYPE N'A ALORS RIEN A ELABORER
    DECLS		: SEQ_TYPE	:= LIST( DECL_S );
    DECL		: TREE;
    NOUVEAU	: TREE;
    ACTUEL	: TREE;
    MAILLON	: TREE;
  begin
```

### FORMELS_TYPES_A_L_ACTUEL : type du formel -> sous-type actuel

**Ancre**

```ada
	ACTUEL := D( SM_DEFN, ACTUEL );
	for I in NODE_HASH.A'RANGE loop									--| RETROUVER LE FORMEL : L'ENTREE FORMEL -> NOUVEAU
	  MAILLON := NODE_HASH.A( I );
	  while MAILLON /= TREE_VOID loop
	    if D( XD_SECONDARY, MAILLON ) = NOUVEAU then
	      INSERT_NODE_HASH( NODE_HASH, ACTUEL, D( XD_PRIMARY, MAILLON ) );
```

**Bloc à insérer après l'ancre**

```ada
	      INSERT_NODE_HASH( NODE_HASH, D( SM_TYPE_SPEC, NOUVEAU ),					--| LE TYPE DU FORMEL : LE SOUS-TYPE ACTUEL,
			    REQ_UTIL.GET_BASE_STRUCT( D( SM_TYPE_SPEC, D( XD_PRIMARY, MAILLON ) ) ) );	--| CONTRAINTES COMPRISES (LRM 12.3.2)
```

### Nouvelle fonction GENERIQUE_LOCAL, après FORMELS_TYPES_A_L_ACTUEL

**Ancre**

```ada

  end	FORMELS_TYPES_A_L_ACTUEL;
	----------------------



```

**Bloc à insérer après l'ancre**

```ada
			---------------
	function		GENERIQUE_LOCAL		( GENERIC_ID :TREE ) return BOOLEAN
  is
--|	UN GENERIQUE DECLARE DANS UN CORPS (SOUS-PROGRAMME, TACHE, BLOC ; AU TRAVERS DE PAQUETAGES) N'EST INSTANCIABLE
--|	QUE DANS LA COMPILATION QUI L'ANALYSE : SES INSTANCES SONT DES COPIES COMPILEES COMME DU CODE ORDINAIRE (MEME
--|	CRITERE QUE EXPANDER.STRUCTURES.EST_GENERIQUE_LOCAL)
    REGION	: TREE	:= D( XD_REGION, GENERIC_ID );
  begin
    while REGION /= TREE_VOID and then REGION /= TREE_NIL loop
      case REGION.TY is
        when DN_PROCEDURE_ID | DN_FUNCTION_ID | DN_OPERATOR_ID | DN_TASK_BODY_ID | DN_BLOCK_LOOP_ID =>
	return TRUE;
        when DN_PACKAGE_ID =>
	REGION := D( XD_REGION, REGION );
        when others =>
	return FALSE;
      end case;
    end loop;
    return FALSE;

  end	GENERIQUE_LOCAL;
	---------------



```

### FAIRE_COPIE : appel de FORMELS_TYPES_A_L_ACTUEL

**Ancre**

```ada
  begin
    NODE_HASH.COPIE_CORPS := TRUE;										--| LES NOEUDS PROPRES AU CORPS SONT TOUS RECOPIES
    NODE_HASH.AST_DEB	  := FICHE.AST_DEB;
    NODE_HASH.AST_FIN	  := FICHE.AST_FIN;
    NODE_HASH.SEM_DEB	  := FICHE.SEM_DEB;
    NODE_HASH.SEM_FIN	  := FICHE.SEM_FIN;
```

**Bloc à remplacer**

```ada
    FORMELS_TYPES_A_L_ACTUEL( UNIT_ID, NODE_HASH );
```

**Bloc à insérer à la place**

```ada
    if D( SM_UNIT_DESC, UNIT_ID ).TY = DN_INSTANTIATION then
      FORMELS_TYPES_A_L_ACTUEL( D( SM_DECL_S, D( SM_UNIT_DESC, UNIT_ID ) ), NODE_HASH );
    end if;
```


## `idl-sem_phase-instant.adb`

### WALK_INSTANTIATION : générique local, formels -> actuels avant la copie de la spécification

**Ancre**

```ada
      DI (XD_LEX_LEVEL, UNIT_DEF, 0);

		    -- RESOLVE FORMAL PARAMETERS
      RESOLVE_GENERIC_FORMALS (NODE_HASH, D (SM_GENERIC_PARAM_S, GENERIC_ID), GEN_ASSOC_S, NEW_DECL_S, H);
      D (SM_DECL_S, INSTANTIATION, NEW_DECL_S);

```

**Bloc à insérer après l'ancre**

```ada
		    -- GENERIQUE LOCAL : INSTANCE COMPILEE PAR COPIE, OU UN TYPE FORMEL DESIGNE L'ACTUEL (LRM 12.3)
      if GENERIQUE_LOCAL (GENERIC_ID) then
        FORMELS_TYPES_A_L_ACTUEL (NEW_DECL_S, NODE_HASH);
      end if;

```


## `idl-sem_phase.adb`

### Spécification de GEN_SUBS

**Ancre**

```ada
				  H_IN :H_TYPE );
    procedure SUBSTITUTE		( NODE :in out TREE; NODE_HASH :in out NODE_HASH_TYPE;
				  H_IN :H_TYPE );
    procedure NOTER_CORPS_GENERIQUE	( GENERIC_ID :TREE; CORPS :TREE; SEM_DEB :INTEGER );
    procedure COPIER_CORPS_GENERIQUE	( UNIT_ID :TREE; GENERIC_ID :TREE;
				  NODE_HASH :in out NODE_HASH_TYPE; H_IN :H_TYPE );
```

**Bloc à insérer après l'ancre**

```ada
    procedure FORMELS_TYPES_A_L_ACTUEL	( DECL_S :TREE; NODE_HASH :in out NODE_HASH_TYPE );
    function  GENERIQUE_LOCAL		( GENERIC_ID :TREE ) return BOOLEAN;
```

