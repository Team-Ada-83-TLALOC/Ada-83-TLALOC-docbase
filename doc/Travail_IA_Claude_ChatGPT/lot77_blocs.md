# Lot 77 : génériques imbriqués, instanciations modèles différées, sous-unités génériques

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `idl-lib_phase.adb`

### CHARGER_CORPS_GENERIQUES : nouvelle procédure CHARGER_SOUS_UNITES

**Ancre**

```ada
        end loop;
      end loop;
      return FALSE;
    end	GENERIQUE_MENTIONNE;
	-------------------

```

**Bloc à insérer après l'ancre**

```ada
			-------------------
    procedure		CHARGER_SOUS_UNITES	( NOM :STRING; CORPS :TREE )
    is
--|	LOT 77 : CORPS D'UN GENERIQUE DECLARE DANS UN PAQUETAGE DE BIBLIOTHEQUE, ECRIT EN SOUS-UNITE (IS SEPARATE) : LA
--|	COPIE EST CELLE DU CORPS PROPRE DE LA SOUS-UNITE, CHARGEE DE SON .SUB COMME LE .BDY DU PAQUETAGE ; ELLE ENTRE
--|	AUSSI DANS LA FERMETURE DES WITH (GEN_SUBS.NOTER_CORPS_CHARGES).  SANS .SUB : PAS DE CORPS, REFUS (LRM 10.3)
      ALL_DECL	: TREE		:= D( AS_ALL_DECL, CORPS );
      RESTE	: SEQ_TYPE;
      ITEM	: TREE;
      SOUS	: TREE;
    begin
      if  ALL_DECL.TY /= DN_PACKAGE_BODY  or else  D( AS_BODY, ALL_DECL ).TY /= DN_BLOCK_BODY  then
        return;
      end if;
      RESTE := LIST( D( AS_ITEM_S, D( AS_BODY, ALL_DECL ) ) );
      while  not IS_EMPTY( RESTE )  loop
        POP( RESTE, ITEM );
        if  ( ITEM.TY = DN_SUBPROGRAM_BODY  or else  ITEM.TY = DN_PACKAGE_BODY )
          and then  D( AS_BODY, ITEM ).TY = DN_STUB
          and then  D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) ).TY = DN_GENERIC_ID
        then
	  begin
	    SOUS := LOAD_UNIT( NOM_DE_FICHIER( NOM ) & '-' & PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, ITEM ) ) ), ".SUB" );
	  exception
	    when NAME_ERROR =>									--| SOUS-UNITE PERIMEE
	      SOUS := TREE_VOID;
	  end;
	  if  SOUS /= TREE_VOID  and then  EST_DANS( SOUS, LOADED_UNIT_LIST )
	    and then  not EST_DANS( SOUS, CORPS_GENERIQUES_CHARGES )
	  then
	    CORPS_GENERIQUES_CHARGES := APPEND( CORPS_GENERIQUES_CHARGES, SOUS );
	    INTEGRER_EN_FERMETURE_DES_WITH( SOUS );
	  end if;
        end if;
      end loop;
    end	CHARGER_SOUS_UNITES;
	-------------------

```

### CHARGER_CORPS

**Ancre**

```ada
      end if;

      if  not EST_DANS( CORPS, CORPS_GENERIQUES_CHARGES )  then
        CORPS_GENERIQUES_CHARGES := APPEND( CORPS_GENERIQUES_CHARGES, CORPS );
      end if;
      INTEGRER_EN_FERMETURE_DES_WITH( CORPS );
```

**Bloc à insérer après l'ancre**

```ada
      CHARGER_SOUS_UNITES( NOM, CORPS );								--| LOT 77
```


## `expander-expressions-appels.adb`

### CODE_FUNCTION_CALL.CODE_DN_BLTN_OPERATOR_ID : concaténation, procédure CHAMP_TYPE

**Ancre**

```ada
	  ANON_G		:constant STRING	:= ANONYMOUS_NAME_AT( PRM_1 ) & "_" & CONCAT_UID & "_G";
	  ANON_D		:constant STRING	:= ANONYMOUS_NAME_AT( PRM_2 ) & "_" & CONCAT_UID & "_D";
	  ANON_R		:constant STRING	:= ANONYMOUS_NAME_AT( FUNCTION_CALL ) & "_" & CONCAT_UID & "_R";

	  TYPE_STR	:constant STRING	:= TYPE_INFO_STR( RES_TYPE );

```

**Bloc à insérer après l'ancre**

```ada
	  procedure  CHAMP_TYPE  ( ANON, CHAMP :STRING )  is				--| lot 77 : champ de l'info de l'operande, au
	  begin									--| deplacement du type nomme par son chemin
	    PUT( tab & "LID " & LVL & ", " & ANON & "_info, " );				--| complet (P."&" ( X, Y ) hors du paquetage
	    REGIONS_PATH( D( XD_SOURCE_NAME, RES_TYPE ) );				--| du type : c41325a)
	    PUT_LINE( TYPE_STR & CHAMP );
	  end  CHAMP_TYPE;

```

### CODE_FUNCTION_CALL.CODE_DN_BLTN_OPERATOR_ID : concaténation, opérande gauche

**Ancre**

```ada
	  PUT_LINE( tab & "LA  ,  0" );
	  PUT_LINE( tab & "SA  " & LVL & ", " & ANON_G & "_data" );
	  PUT_LINE( tab & "LA  ,  8" );
	  PUT_LINE( tab & "SA  " & LVL & ", " & ANON_G & "_info" );

	  -- LEN_G = (LST_1 - FST_1 + 1) * COMP_BYTES
```

**Bloc à remplacer**

```ada
	  PUT_LINE( tab & "LID " & LVL & ", " & ANON_G & "_info, " & TYPE_STR & ".LST_1" );
	  PUT_LINE( tab & "LID " & LVL & ", " & ANON_G & "_info, " & TYPE_STR & ".FST_1" );
```

**Bloc à insérer à la place**

```ada
	  CHAMP_TYPE( ANON_G, ".LST_1" );
	  CHAMP_TYPE( ANON_G, ".FST_1" );
```

### CODE_FUNCTION_CALL.CODE_DN_BLTN_OPERATOR_ID : concaténation, opérande droit

**Ancre**

```ada
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "LA  ,  0" );
	  PUT_LINE( tab & "SA  " & LVL & ", " & ANON_D & "_data" );
	  PUT_LINE( tab & "LA  ,  8" );
	  PUT_LINE( tab & "SA  " & LVL & ", " & ANON_D & "_info" );

```

**Bloc à remplacer**

```ada
	  PUT_LINE( tab & "LID " & LVL & ", " & ANON_D & "_info, " & TYPE_STR & ".LST_1" );
	  PUT_LINE( tab & "LID " & LVL & ", " & ANON_D & "_info, " & TYPE_STR & ".FST_1" );
```

**Bloc à insérer à la place**

```ada
	  CHAMP_TYPE( ANON_D, ".LST_1" );
	  CHAMP_TYPE( ANON_D, ".FST_1" );
```

### CODE_FUNCTION_CALL : opérateur par nom développé

**Ancre**

```ada
	      & PRINT_NAME( D( LX_SYMREP, DEFN ) ) );
      end if;
    end	CODE_DN_BLTN_OPERATOR_ID;
	------------------------

  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  NAME.TY = DN_SELECTED  and then  D( AS_DESIGNATOR, NAME ).TY = DN_USED_OP  then			--| lot 77 : P.">"( X, Y ) (operateur par nom
      NAME := D( AS_DESIGNATOR, NAME );								--| developpe) : le prefixe ne designe qu'une
    end if;										--| unite, rien a evaluer (c41324a, c83051a)
```


## `expander-expressions-attributs.adb`

### CODE_FIRST_LAST : composant d'un type privé

**Ancre**

```ada
      end if;

      if  PREFIX_NAME.TY = DN_USED_OBJECT_ID  then

        if  PREFIX_DEFN.TY = DN_COMPONENT_ID  then
	declare
```

**Bloc à remplacer**

```ada
	  PARENT_TYPE_SPEC	: TREE	:= D( SM_TYPE_SPEC, D( XD_REGION, PREFIX_DEFN ) );
```

**Bloc à insérer à la place**

```ada
	  PARENT_TYPE_SPEC	: TREE	:= FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( XD_REGION, PREFIX_DEFN ) ) );	--| LOT 77 : RECORD D'UN TYPE PRIVE
```

### CODE_FIRST_LAST : paramètre tableau

**Ancre**

```ada
	begin
	  if DIM_EXP /= TREE_VOID then
	    NUM_DIM := DI( SM_VALUE, DIM_EXP );
	  end if;
	  PUT_LINE( tab & "LVA" & tab & IMAGE( ARRAY_LVL ) & ", -" & CHN_PREFIX & "_ofs" );
	  PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
```

**Bloc à remplacer**

```ada
	  PUT( tab & "LD" & tab & ", " & TYPE_STR );
```

**Bloc à insérer à la place**

```ada
	  PUT( tab & "LD" & tab & ", " );
	  REGIONS_PATH( D( XD_SOURCE_NAME, PREFIX_TYPE ) );					--| lot 77 : chemin complet (copie d'un generique
	  PUT( TYPE_STR );								--| declare dans une instance, hors de l'espace du type)
```


## `expander-expressions-code_indexed.adb`

### CODE_INDEXED : accès à un tableau contraint, nom développé

**Ancre**

```ada
	PUT_LINE( tab & "ADD" );
        end loop;
      end;
      return;
    end if;

```

**Bloc à remplacer**

```ada
    if  NAME.TY = DN_FUNCTION_CALL							--| lot 59 : F (X) (I), F rendant un acces
      and then  DESIGNE_CONTRAINT_1D							--| a tableau CONTRAINT a une dimension
    then										--| (c41103a) : dereference implicite,
											--| valeur d'acces = @donnees, bornes
											--| du designe (regle C2)
```

**Bloc à insérer à la place**

```ada
    if  ( NAME.TY = DN_FUNCTION_CALL  or else  NAME.TY = DN_SELECTED )			--| lot 59 : F (X) (I), F rendant un acces
      and then  DESIGNE_CONTRAINT_1D							--| a tableau CONTRAINT a une dimension
    then										--| (c41103a) : dereference implicite,
											--| valeur d'acces = @donnees, bornes
											--| du designe (regle C2) ; lot 77 : aussi
											--| P.ACC (I), nom developpe (c83051a)
```


## `expander-structures.adb`

### CODE_COMPILATION_UNIT

**Ancre**

```ada
			--| compilait un cran trop haut et son LINK ecrasait le display du
			--| parent -- segfault ENUM_IMAGE de FIX_PRE (La 1, use__info -> 0).
      declare
        SUB_BODY		: TREE	:= D( AS_SUBUNIT_BODY, UNIT_ALL_DECL );
        FIRST_DECL_ID	: TREE	:= D( SM_FIRST, D( AS_SOURCE_NAME, SUB_BODY ) );
      begin
```

**Bloc à insérer après l'ancre**

```ada
        if  FIRST_DECL_ID.TY = DN_GENERIC_ID  then							--| lot 77 : sous-unite corps d'un generique :
	return;										--| jamais codee, comme tout corps generique ;
        end if;										--| les instances en sont des copies (cd5003i)
```

### CODE_TRANS_WITH_INCLUDES

**Ancre**

```ada
		:= PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, D( AS_ALL_DECL, COMPILATION_UNIT ) ) ) );

  begin
    while  not IS_EMPTY( TW_SEQ )  loop
      POP( TW_SEQ, TW );

```

**Bloc à remplacer**

```ada
      declare
```

**Bloc à insérer à la place**

```ada
      if  D( AS_ALL_DECL, D( TW_COMP_UNIT, TW ) ).TY /= DN_SUBUNIT  then				--| lot 77 : sous-unite corps d'un generique,
      declare										--| chargee pour etre copiee : rien a inclure
```

### CODE_TRANS_WITH_INCLUDES

**Ancre**

```ada
	  if  CODI.GENERATE_BINARY_MAP  then
	    PUT_LINE( "display 'including trans withed unit " & UNIT_NAME & ".FINC'" & ", 10" );
	  end if;
	  PUT_LINE( "end if" );
        end if;
      end;
```

**Bloc à insérer après l'ancre**

```ada
      end if;
```


## `expander-utils.adb`

### LOAD_MEM

**Ancre**

```ada
        if  OBJ_TYPE.TY in CLASS_SCALAR  or else EST_ACCES( OBJ_TYPE )  then
	declare
	  DEFN_LVL	: INTEGER		:= DI( CD_LEVEL, DEFN );

	begin
	  PUT( tab & OPER_LOAD_STR( OBJ_TYPE ) & ' ' & IMAGE( DEFN_LVL ) & ',' & tab );
```

**Bloc à remplacer**

```ada
	  if  DEFN_LVL /= INTEGER( CUR_LEVEL )  or else  D( XD_REGION, DEFN ).TY = DN_PACKAGE_ID  then
	    REGIONS_PATH( DEFN );
	  end if;
	  PUT_LINE( PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_disp" );
	end;

        else											-- variable non scalaire
	declare
	  DEFN_LVL	: INTEGER		:= DI( CD_LEVEL, DEFN );
	begin
	  PUT( tab & "LVA " & IMAGE( DEFN_LVL ) & ',' & tab );
	  if  DEFN_LVL /= INTEGER( CUR_LEVEL )  or else  D( XD_REGION, DEFN ).TY = DN_PACKAGE_ID  then
```

**Bloc à insérer à la place**

```ada
	  if  DEFN_LVL /= INTEGER( CUR_LEVEL )  or else  D( XD_REGION, DEFN ).TY = DN_PACKAGE_ID
	    or else  ( ( D( XD_REGION, DEFN ).TY = DN_PROCEDURE_ID  or else  D( XD_REGION, DEFN ).TY = DN_FUNCTION_ID )
		     and then  EST_DECLARATION_D_INSTANCE( DEFN, D( XD_REGION, DEFN ) ) )		--| lot 77 : formel copie dans <instance>__A,
	  then										--| lu par un defaut a l'appel (c83025c)
	    REGIONS_PATH( DEFN );
	  end if;
	  PUT_LINE( PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_disp" );
	end;

        else											-- variable non scalaire
	declare
	  DEFN_LVL	: INTEGER		:= DI( CD_LEVEL, DEFN );
	begin
	  PUT( tab & "LVA " & IMAGE( DEFN_LVL ) & ',' & tab );
	  if  DEFN_LVL /= INTEGER( CUR_LEVEL )  or else  D( XD_REGION, DEFN ).TY = DN_PACKAGE_ID
	    or else  ( ( D( XD_REGION, DEFN ).TY = DN_PROCEDURE_ID  or else  D( XD_REGION, DEFN ).TY = DN_FUNCTION_ID )
		     and then  EST_DECLARATION_D_INSTANCE( DEFN, D( XD_REGION, DEFN ) ) )		--| lot 77 : formel copie dans <instance>__A,
	  then										--| lu par un defaut a l'appel (c83025c)
```


## `idl-sem_phase-fix_with.adb`

### FIX_WITH_CLAUSES

**Ancre**

```ada
	     else
	        SUBUNIT := TREE_VOID;
	     end if;
	  end if;
	  FIX_WITH_ONE_DECL ( ALL_DECL, REGION_DEF, IN_SPEC_IN => TRUE, SUBUNIT_IN => SUBUNIT );
		    -- CLEAR PARENT, SO THAT UNIT IS NOT WITH'ED
```

**Bloc à remplacer**

```ada
	  D ( XD_REGION_DEF, GET_DEF_FOR_ID ( D ( SM_FIRST, D ( AS_SOURCE_NAME, ALL_DECL ) ) ), TREE_VOID );
```

**Bloc à insérer à la place**

```ada
	  if  D ( AS_ALL_DECL, WITH_UNIT ).TY /= DN_SUBUNIT					--| LOT 77 : PAS POUR LA SOUS-UNITE CORPS D'UN
	    or else  D ( SM_FIRST, D ( AS_SOURCE_NAME, ALL_DECL ) ).TY /= DN_GENERIC_ID		--| GENERIQUE, CHARGEE POUR ETRE COPIEE : LE
	  then										--| GENERIQUE RESTE DANS SON PAQUETAGE
	    D ( XD_REGION_DEF, GET_DEF_FOR_ID ( D ( SM_FIRST, D ( AS_SOURCE_NAME, ALL_DECL ) ) ), TREE_VOID );
	  end if;
```


## `idl-sem_phase-gen_subs.adb`

### Déclarations : FICHE_CORPS

**Ancre**

```ada
  type FICHE_CORPS		is record										--| UN CORPS GENERIQUE ANALYSE DANS CETTE COMPILATION
			  GENERIQUE	: TREE;
			  AST_DEB	: INTEGER;							--| NOEUDS SYNTAXIQUES : DU NOM DU CORPS AU NOEUD DU CORPS
			  AST_FIN	: INTEGER;
			  SEM_DEB	: INTEGER;							--| NOEUDS FABRIQUES PENDANT L'ANALYSE SEMANTIQUE DU CORPS
			  SEM_FIN	: INTEGER;
```

**Bloc à insérer après l'ancre**

```ada
			  AUTRES	: ACCES_INTERVALLE	:= null;					--| LOT 77 : COPIES DIFFEREES D'INSTANCIATIONS MODELES
```

### Déclarations : NOUVELLES, INSTANCES

**Ancre**

```ada
			  GENERIQUE	: TREE;
			  NODE_HASH	: NODE_HASH_TYPE;							--| TABLE DE L'INSTANCIATION, SPECIFICATION COPIEE
			  H		: H_TYPE;
			  SUIVANTE	: ACCES_ATTENTE;
			end record;
  ATTENTES			: ACCES_ATTENTE	:= null;
```

**Bloc à insérer après l'ancre**

```ada
  NOUVELLES			: ACCES_ATTENTE	:= null;						--| LOT 77 : COPIES D'INSTANCIATIONS MODELES EN ATTENTE

  type INSTANCE_COPIEE;
  type ACCES_INSTANCE		is access INSTANCE_COPIEE;
  type INSTANCE_COPIEE		is record										--| LOT 77 : INSTANCE DONT LE CORPS EST COPIE, ET SA TABLE
			  UNIT_ID	: TREE;
			  HASH		: ACCES_HASH;
			  SUIVANTE	: ACCES_INSTANCE;
			end record;
  INSTANCES			: ACCES_INSTANCE	:= null;
```

### TRADUIRE (nouvelle fonction)

**Ancre**

```ada

  end	REPLACE_NODE;
	--========--



```

**Bloc à insérer après l'ancre**

```ada
			--------
	function		TRADUIRE		( HASH :ACCES_HASH; NODE :TREE ) return TREE
  is
--|	LOT 77 : IMAGE D'UN NOEUD PAR LA TABLE D'UNE INSTANCE ET PAR CELLES DES INSTANCES DONT ELLE DESCEND (COPIE D'UN
--|	GENERIQUE DECLARE DANS UNE INSTANCE) : LA TABLE PROPRE D'ABORD ; SINON L'IMAGE PAR LE PARENT, REPRISE PAR LA TABLE
--|	PROPRE (UN FORMEL DU GENERIQUE D'ORIGINE A POUR IMAGE CELUI DE SA COPIE, QUI A POUR IMAGE L'ACTUEL)
    X		: TREE		:= NODE;
  begin
    if HASH = null then
      return NODE;
    end if;
    SEARCH_NODE_HASH( HASH.T, X );
    if X = NODE then
      X := TRADUIRE( HASH.T.PARENT, NODE );
      if X /= NODE then
	SEARCH_NODE_HASH( HASH.T, X );
      end if;
    end if;
    return X;

  end	TRADUIRE;
	--------



```

### EST_PROPRE

**Ancre**

```ada
						  NODE	  :TREE )
						return BOOLEAN
  is
--|	UN NOEUD APPARTIENT EN PROPRE AU CORPS GENERIQUE EN COPIE S'IL A ETE FABRIQUE PAR L'ANALYSE SYNTAXIQUE
--|	DU CORPS, OU PENDANT SON ANALYSE SEMANTIQUE (HORS PAGES D'UNITES WITHEES CHARGEES AVANT SEM_PHASE)
    K		: constant INTEGER	:= CLE( NODE );
```

**Bloc à remplacer**

```ada
  begin
    if K >= NODE_HASH.AST_DEB and then K <= NODE_HASH.AST_FIN then
      return TRUE;
    end if;
    if K >= NODE_HASH.SEM_DEB and then K <= NODE_HASH.SEM_FIN then
      return INTEGER( NODE.PG ) = PAGE_SEM_ZERO  or else  INTEGER( NODE.PG ) > PAGE_LIB_FIN;
    end if;
```

**Bloc à insérer à la place**

```ada
    AUTRE		: ACCES_INTERVALLE	:= NODE_HASH.AUTRES;
  begin
    if K >= NODE_HASH.AST_DEB and then K <= NODE_HASH.AST_FIN then
      return TRUE;
    end if;
    if K >= NODE_HASH.SEM_DEB and then K <= NODE_HASH.SEM_FIN then
      return INTEGER( NODE.PG ) = PAGE_SEM_ZERO  or else  INTEGER( NODE.PG ) > PAGE_LIB_FIN;
    end if;
    while AUTRE /= null loop									--| LOT 77 : COPIES DIFFEREES D'INSTANCIATIONS MODELES
      if K >= AUTRE.DEB and then K <= AUTRE.FIN then
	return INTEGER( NODE.PG ) = PAGE_SEM_ZERO  or else  INTEGER( NODE.PG ) > PAGE_LIB_FIN;
      end if;
      AUTRE := AUTRE.SUIVANT;
    end loop;
```

### SUBSTITUTE

**Ancre**

```ada
      REPLACE_NODE( NODE, NODE_HASH );									--| COPIE INSCRITE AVANT LES ATTRIBUTS (CYCLES, REFERENCES AVANT)
      SUBSTITUTE_ATTRIBUTES( NODE, NODE_HASH, H );
      COMPLETER_SCALAIRE( NODE );
      return;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if NODE_HASH.PARENT /= null then								--| LOT 77 : GENERIQUE DECLARE DANS UNE INSTANCE : CE QUE
      NODE := TRADUIRE( NODE_HASH.PARENT, NODE );						--| L'INSTANCE ENGLOBANTE A COPIE (SPECIFICATION, CORPS)
      if NODE /= OLD_NODE then
	SEARCH_NODE_HASH( NODE_HASH, NODE );							--| PUIS L'ACTUEL D'UN FORMEL DE LA COPIE DU GENERIQUE
	return;
      end if;
    end if;

```

### SUIVRE_MODELES_EN_ATTENTE, VERSER_NOUVELLES (nouvelles procédures) ; FAIRE_COPIE

**Ancre**

```ada

  end	GENERIQUE_DE_BIBLIOTHEQUE;
	-------------------------



```

**Bloc à remplacer**

```ada
			-----------
	procedure		FAIRE_COPIE		( UNIT_ID	  :TREE;
						  FICHE	  :ACCES_FICHE;
						  NODE_HASH :in out NODE_HASH_TYPE;
						  H	  :H_TYPE )
  is
    CORPS		: TREE	:= D( SM_BODY, FICHE.GENERIQUE );
  begin
    NODE_HASH.COPIE_CORPS := TRUE;										--| LES NOEUDS PROPRES AU CORPS SONT TOUS RECOPIES
    NODE_HASH.AST_DEB	  := FICHE.AST_DEB;
    NODE_HASH.AST_FIN	  := FICHE.AST_FIN;
    NODE_HASH.SEM_DEB	  := FICHE.SEM_DEB;
    NODE_HASH.SEM_FIN	  := FICHE.SEM_FIN;
    if D( SM_UNIT_DESC, UNIT_ID ).TY = DN_INSTANTIATION then
      FORMELS_TYPES_A_L_ACTUEL( D( SM_DECL_S, D( SM_UNIT_DESC, UNIT_ID ) ), NODE_HASH );
    end if;
    SUBSTITUTE( CORPS, NODE_HASH, H );
    NODE_HASH.COPIE_CORPS := FALSE;

    D( XD_BODY, UNIT_ID, CORPS );										--| LE CORPS DE L'INSTANCE
    D( LX_SYMREP, D( AS_SOURCE_NAME, CORPS ), D( LX_SYMREP, UNIT_ID ) );						--| QUI PORTE LE NOM DE L'INSTANCE
```

**Bloc à insérer à la place**

```ada
			-------------------------
	procedure		SUIVRE_MODELES_EN_ATTENTE	( NODE_HASH :in out NODE_HASH_TYPE; H :H_TYPE )
  is
--|	LOT 77 : UNE INSTANCIATION MODELE QUI ATTEND ENCORE LE CORPS DE SON GENERIQUE, CONTENUE DANS LE CORPS QU'ON VIENT
--|	DE COPIER, Y A UNE COPIE QUI L'ATTEND AUSSI.  SA TABLE EST CELLE DU MODELE, DONT CHAQUE IMAGE EST REPRISE PAR LA
--|	TABLE DE LA COPIE (L'ACTUEL D'UN FORMEL, LES NOEUDS DE LA SPECIFICATION COPIEE DEVIENNENT LEURS IMAGES DANS LA
--|	COPIE).  LES NOUVELLES ATTENTES S'AJOUTENT A LA LISTE APRES LE PARCOURS EN COURS (VERSER_NOUVELLES)
    COUR		: ACCES_ATTENTE	:= ATTENTES;
    ATT		: ACCES_ATTENTE;

    function	IMAGE	( X :TREE ) return TREE
    is
      Y		: TREE		:= X;
    begin
      SEARCH_NODE_HASH( NODE_HASH, Y );
      if Y = X and then NODE_HASH.PARENT /= null then
	Y := TRADUIRE( NODE_HASH.PARENT, X );
	if Y /= X then
	  SEARCH_NODE_HASH( NODE_HASH, Y );
	end if;
      end if;
      return Y;
    end	IMAGE;

    procedure	REPRENDRE	( MAILLON :TREE )						--| LA PLUS ANCIENNE ENTREE D'ABORD : L'ORDRE
    is											--| DES CHAINES EST GARDE (FORMELS_TYPES_A_L_ACTUEL)
    begin
      if MAILLON /= TREE_VOID then
	REPRENDRE( D( XD_SHORT, MAILLON ) );
	INSERT_NODE_HASH( ATT.NODE_HASH, IMAGE( D( XD_SECONDARY, MAILLON ) ), D( XD_PRIMARY, MAILLON ) );
      end if;
    end	REPRENDRE;

  begin
    while COUR /= null loop
      if EST_PROPRE( NODE_HASH, COUR.UNIT_ID ) and then IMAGE( COUR.UNIT_ID ) /= COUR.UNIT_ID then
	ATT := new ATTENTE;
	ATT.UNIT_ID   := IMAGE( COUR.UNIT_ID );
	ATT.GENERIQUE := IMAGE( COUR.GENERIQUE );
	ATT.H	    := H;
	ATT.NODE_HASH.PARENT := COUR.NODE_HASH.PARENT;
	for I in COUR.NODE_HASH.A'RANGE loop
	  REPRENDRE( COUR.NODE_HASH.A( I ) );
	end loop;
	ATT.SUIVANTE  := NOUVELLES;
	NOUVELLES := ATT;
      end if;
      COUR := COUR.SUIVANTE;
    end loop;

  end	SUIVRE_MODELES_EN_ATTENTE;
	-------------------------



			---------------
	procedure		VERSER_NOUVELLES
  is
    DERNIERE		: ACCES_ATTENTE	:= NOUVELLES;
  begin
    if DERNIERE /= null then
      while DERNIERE.SUIVANTE /= null loop
	DERNIERE := DERNIERE.SUIVANTE;
      end loop;
      DERNIERE.SUIVANTE := ATTENTES;
      ATTENTES  := NOUVELLES;
      NOUVELLES := null;
    end if;

  end	VERSER_NOUVELLES;
	---------------



			-----------
	procedure		FAIRE_COPIE		( UNIT_ID	  :TREE;
						  FICHE	  :ACCES_FICHE;
						  NODE_HASH :in out NODE_HASH_TYPE;
						  H	  :H_TYPE )
  is
    CORPS		: TREE	:= D( SM_BODY, FICHE.GENERIQUE );
    CELLULE		: ACCES_HASH;
  begin
    NODE_HASH.COPIE_CORPS := TRUE;										--| LES NOEUDS PROPRES AU CORPS SONT TOUS RECOPIES
    NODE_HASH.AST_DEB	  := FICHE.AST_DEB;
    NODE_HASH.AST_FIN	  := FICHE.AST_FIN;
    NODE_HASH.SEM_DEB	  := FICHE.SEM_DEB;
    NODE_HASH.SEM_FIN	  := FICHE.SEM_FIN;
    NODE_HASH.AUTRES	  := FICHE.AUTRES;
    if D( SM_UNIT_DESC, UNIT_ID ).TY = DN_INSTANTIATION then
      FORMELS_TYPES_A_L_ACTUEL( D( SM_DECL_S, D( SM_UNIT_DESC, UNIT_ID ) ), NODE_HASH );
    end if;
    SUBSTITUTE( CORPS, NODE_HASH, H );
    NODE_HASH.COPIE_CORPS := FALSE;
    SUIVRE_MODELES_EN_ATTENTE( NODE_HASH, H );							--| LOT 77

    D( XD_BODY, UNIT_ID, CORPS );										--| LE CORPS DE L'INSTANCE
    D( LX_SYMREP, D( AS_SOURCE_NAME, CORPS ), D( LX_SYMREP, UNIT_ID ) );						--| QUI PORTE LE NOM DE L'INSTANCE
    CELLULE := new CELLULE_HASH;										--| LOT 77 : SA TABLE, POUR LES
    CELLULE.T := NODE_HASH;										--| GENERIQUES QU'ELLE DECLARE
    INSTANCES := new INSTANCE_COPIEE'( UNIT_ID, CELLULE, INSTANCES );
```

### DANS_UN_CORPS_GENERIQUE ; COPIER_MODELE (nouvelle procédure)

**Ancre**

```ada
  begin
    while FICHE /= null loop
      HASH.AST_DEB := FICHE.AST_DEB;
      HASH.AST_FIN := FICHE.AST_FIN;
      HASH.SEM_DEB := FICHE.SEM_DEB;
      HASH.SEM_FIN := FICHE.SEM_FIN;
```

**Bloc à remplacer**

```ada
      if EST_PROPRE( HASH, NODE ) then
        return TRUE;
      end if;
      FICHE := FICHE.SUIVANTE;
    end loop;
    return FALSE;

  end	DANS_UN_CORPS_GENERIQUE;
	-----------------------



```

**Bloc à insérer à la place**

```ada
      HASH.AUTRES  := FICHE.AUTRES;
      if EST_PROPRE( HASH, NODE ) then
        return TRUE;
      end if;
      FICHE := FICHE.SUIVANTE;
    end loop;
    return FALSE;

  end	DANS_UN_CORPS_GENERIQUE;
	-----------------------



			-------------
	procedure		COPIER_MODELE		( ATT :ACCES_ATTENTE; FICHE :ACCES_FICHE )
  is
--|	LOT 77 : UNE INSTANCIATION MODELE (DANS UN CORPS GENERIQUE DEJA ANALYSE) DONT LE GENERIQUE A SON CORPS PLUS LOIN
--|	EST COPIEE QUAND CE CORPS ARRIVE ; LES NOEUDS DE LA COPIE SONT DECLARES PROPRES AUX CORPS GENERIQUES QUI CONTIENNENT
--|	L'INSTANCIATION : LEURS COPIES EMPORTENT CELLE DE L'INSTANCE, COMME SI LE CORPS AVAIT PRECEDE (cc1305b)
    DEB		: constant INTEGER	:= MARQUE_ALLOCATION;
    AUTRE		: ACCES_FICHE	:= FICHES;
    HASH		: NODE_HASH_TYPE;
  begin
    FAIRE_COPIE( ATT.UNIT_ID, FICHE, ATT.NODE_HASH, ATT.H );
    while AUTRE /= null loop
      if AUTRE /= FICHE then
	HASH.AST_DEB := AUTRE.AST_DEB;
	HASH.AST_FIN := AUTRE.AST_FIN;
	HASH.SEM_DEB := AUTRE.SEM_DEB;
	HASH.SEM_FIN := AUTRE.SEM_FIN;
	HASH.AUTRES  := AUTRE.AUTRES;
	if EST_PROPRE( HASH, ATT.UNIT_ID ) then
	  AUTRE.AUTRES := new INTERVALLE'( DEB, MARQUE_ALLOCATION - 1, AUTRE.AUTRES );
	end if;
      end if;
      AUTRE := AUTRE.SUIVANTE;
    end loop;

  end	COPIER_MODELE;
	-------------



```

### NOTER_CORPS_GENERIQUE

**Ancre**

```ada
    FICHES := FICHE;

    while COUR /= null loop											--| INSTANCIATIONS QUI ATTENDAIENT CE CORPS
      if COUR.GENERIQUE = GENERIC_ID then
        if not DANS_UN_CORPS_GENERIQUE( COUR.UNIT_ID ) then
	FAIRE_COPIE( COUR.UNIT_ID, FICHE, COUR.NODE_HASH, COUR.H );
```

**Bloc à remplacer**

```ada
        end if;
        if PREC = null then
	ATTENTES := COUR.SUIVANTE;
        else
	PREC.SUIVANTE := COUR.SUIVANTE;
        end if;
      else
        PREC := COUR;
      end if;
      COUR := COUR.SUIVANTE;
    end loop;
```

**Bloc à insérer à la place**

```ada
        else
	COPIER_MODELE( COUR, FICHE );								--| LOT 77
        end if;
        if PREC = null then
	ATTENTES := COUR.SUIVANTE;
        else
	PREC.SUIVANTE := COUR.SUIVANTE;
        end if;
      else
        PREC := COUR;
      end if;
      COUR := COUR.SUIVANTE;
    end loop;
    VERSER_NOUVELLES;										--| LOT 77
```

### NOTER_CORPS_CHARGES ; CHERCHER_FICHE (nouvelle procédure) ; COPIER_CORPS_GENERIQUE

**Ancre**

```ada
      CORPS := D( AS_ALL_DECL, UNITE );
      if ( CORPS.TY = DN_SUBPROGRAM_BODY or else CORPS.TY = DN_PACKAGE_BODY )
        and then D( SM_FIRST, D( AS_SOURCE_NAME, CORPS ) ).TY = DN_GENERIC_ID
      then
        NOTER_UN_CORPS( UNITE, CORPS, INTEGER( UNITE.PG ) * 129,
		    ( INTEGER( UNITE.PG ) + DI( XD_NBR_PAGES, UNITE ) ) * 129 - 1 );
```

**Bloc à remplacer**

```ada
      elsif CORPS.TY = DN_PACKAGE_BODY and then D( AS_BODY, CORPS ).TY = DN_BLOCK_BODY then
        ITEMS := LIST( D( AS_ITEM_S, D( AS_BODY, CORPS ) ) );
        while not IS_EMPTY( ITEMS ) loop
	POP( ITEMS, ITEM );
	if ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY )
	  and then D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) ).TY = DN_GENERIC_ID
	then
	  NOTER_UN_CORPS( UNITE, ITEM, CLE( ITEM ), FIN_DU_SOUS_ARBRE( UNITE, ITEM ) );
	end if;
        end loop;
      end if;
    end loop;

  end	NOTER_CORPS_CHARGES;
	--===============--


			--==================--
	procedure		COPIER_CORPS_GENERIQUE	( UNIT_ID	  :TREE;
						  GENERIC_ID :TREE;
						  NODE_HASH  :in out NODE_HASH_TYPE;
						  H_IN	  :H_TYPE )
  is
    FICHE		: ACCES_FICHE	:= FICHES;
    ATT		: ACCES_ATTENTE;
  begin
    while FICHE /= null and then FICHE.GENERIQUE /= GENERIC_ID loop
      FICHE := FICHE.SUIVANTE;
    end loop;

    if FICHE /= null then											--| CORPS DEJA ANALYSE : COPIE IMMEDIATE
      FAIRE_COPIE( UNIT_ID, FICHE, NODE_HASH, H_IN );
    else													--| CORPS A VENIR (OU HORS COMPILATION) : ATTENTE
      ATT := new ATTENTE;
      ATT.UNIT_ID   := UNIT_ID;
      ATT.GENERIQUE := GENERIC_ID;
      ATT.NODE_HASH := NODE_HASH;
      ATT.H	    := H_IN;
      ATT.SUIVANTE  := ATTENTES;
      ATTENTES := ATT;
    end if;
```

**Bloc à insérer à la place**

```ada
      elsif CORPS.TY = DN_SUBUNIT then								--| LOT 77 : SOUS-UNITE CORPS D'UN GENERIQUE
        ITEM := D( AS_SUBUNIT_BODY, CORPS );							--| (IDL-LIB_PHASE.CHARGER_SOUS_UNITES) : TOUTES
        if ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY )				--| SES PAGES LUI SONT PROPRES
          and then D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) ).TY = DN_GENERIC_ID
        then
	  NOTER_UN_CORPS( UNITE, ITEM, INTEGER( UNITE.PG ) * 129,
			  ( INTEGER( UNITE.PG ) + DI( XD_NBR_PAGES, UNITE ) ) * 129 - 1 );
        end if;
      elsif CORPS.TY = DN_PACKAGE_BODY and then D( AS_BODY, CORPS ).TY = DN_BLOCK_BODY then
        ITEMS := LIST( D( AS_ITEM_S, D( AS_BODY, CORPS ) ) );
        while not IS_EMPTY( ITEMS ) loop
	POP( ITEMS, ITEM );
	if ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY )
	  and then D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) ).TY = DN_GENERIC_ID
	  and then D( AS_BODY, ITEM ).TY /= DN_STUB							--| LOT 77 : LE CORPS EST DANS LE .SUB
	then
	  NOTER_UN_CORPS( UNITE, ITEM, CLE( ITEM ), FIN_DU_SOUS_ARBRE( UNITE, ITEM ) );
	end if;
        end loop;
      end if;
    end loop;

  end	NOTER_CORPS_CHARGES;
	--===============--


			--------------
	procedure		CHERCHER_FICHE		( GENERIC_ID :TREE; FICHE :out ACCES_FICHE; PARENT :out ACCES_HASH )
  is
--|	LOT 77 : FICHE DU CORPS A COPIER POUR INSTANCIER GENERIC_ID.  UN GENERIQUE DECLARE DANS LA SPECIFICATION D'UN
--|	PAQUETAGE GENERIQUE EST RECOPIE AVEC ELLE PAR CHAQUE INSTANCE DU PAQUETAGE, ET SA COPIE N'A PAS DE FICHE.  ON
--|	REMONTE A L'ORIGINAL PAR LA TABLE DE L'INSTANCE (ORIGINAL -> COPIE), DE PROCHE EN PROCHE ; LE CORPS A COPIER EST
--|	CELUI DE L'ORIGINAL, ET LA TABLE DE L'INSTANCE DEVIENT LE PARENT DE CELLE DE LA NOUVELLE (cc3019a, c83051a)
    F		: ACCES_FICHE	:= FICHES;
    INST		: ACCES_INSTANCE	:= INSTANCES;
    TABLE		: ACCES_HASH;								--| PAS DE INST.HASH.A( I ) : X.ACCES.TABLEAU( I )
    MAILLON		: TREE;								--| EST MAL CODE PAR LE T2 DU LOT 76
    P		: ACCES_HASH;
  begin
    FICHE  := null;
    PARENT := null;
    while F /= null loop
      if F.GENERIQUE = GENERIC_ID then
	FICHE := F;
	return;
      end if;
      F := F.SUIVANTE;
    end loop;
    while INST /= null loop
      TABLE := INST.HASH;
      for I in NODE_ARRAY_TYPE'RANGE loop
	MAILLON := TABLE.T.A( I );
	while MAILLON /= TREE_VOID loop
	  if D( XD_SECONDARY, MAILLON ) = GENERIC_ID  and then  D( XD_PRIMARY, MAILLON ).TY = DN_GENERIC_ID  then
	    CHERCHER_FICHE( D( XD_PRIMARY, MAILLON ), F, P );
	    if F /= null then
	      FICHE  := F;
	      PARENT := TABLE;
	    end if;
	    return;
	  end if;
	  MAILLON := D( XD_SHORT, MAILLON );
	end loop;
      end loop;
      INST := INST.SUIVANTE;
    end loop;

  end	CHERCHER_FICHE;
	--------------



			--==================--
	procedure		COPIER_CORPS_GENERIQUE	( UNIT_ID	  :TREE;
						  GENERIC_ID :TREE;
						  NODE_HASH  :in out NODE_HASH_TYPE;
						  H_IN	  :H_TYPE )
  is
    FICHE		: ACCES_FICHE;
    PARENT		: ACCES_HASH;
    ATT		: ACCES_ATTENTE;
  begin
    CHERCHER_FICHE( GENERIC_ID, FICHE, PARENT );							--| LOT 77 : AUSSI LA COPIE D'UN GENERIQUE
    NODE_HASH.PARENT := PARENT;									--| DECLARE DANS UNE INSTANCE

    if FICHE /= null then											--| CORPS DEJA ANALYSE : COPIE IMMEDIATE
      FAIRE_COPIE( UNIT_ID, FICHE, NODE_HASH, H_IN );
    else													--| CORPS A VENIR (OU HORS COMPILATION) : ATTENTE
      ATT := new ATTENTE;
      ATT.UNIT_ID   := UNIT_ID;
      ATT.GENERIQUE := GENERIC_ID;
      ATT.NODE_HASH := NODE_HASH;
      ATT.H	    := H_IN;
      ATT.SUIVANTE  := ATTENTES;
      ATTENTES := ATT;
    end if;
    VERSER_NOUVELLES;										--| LOT 77
```


## `idl-sem_phase.adb`

### Spécification de GEN_SUBS : NODE_HASH_TYPE, CELLULE_HASH

**Ancre**

```ada

  --|------------------------------------------------------------------------------------------------
  package GEN_SUBS is

    NODE_HASH_SIZE		: constant	:= 131;
    type NODE_ARRAY_TYPE	is array( 0 .. INTEGER( NODE_HASH_SIZE - 1 ) ) of TREE;
```

**Bloc à remplacer**

```ada
    type NODE_HASH_TYPE	is record
			  LIMIT	: NATURAL		:= 1_000_000;
			  A	: NODE_ARRAY_TYPE	:= (others => TREE_VOID);
			  COPIE_CORPS	: BOOLEAN		:= FALSE;				--| COPIE D'UN CORPS GENERIQUE EN COURS
			  AST_DEB	: INTEGER		:= 0;					--| NOEUDS DU CORPS FABRIQUES PAR L'ANALYSE SYNTAXIQUE
			  AST_FIN	: INTEGER		:= 0;
			  SEM_DEB	: INTEGER		:= 0;					--| NOEUDS FABRIQUES PENDANT L'ANALYSE SEMANTIQUE DU CORPS
			  SEM_FIN	: INTEGER		:= 0;
			end record;
```

**Bloc à insérer à la place**

```ada
    type INTERVALLE;
    type ACCES_INTERVALLE	is access INTERVALLE;
    type INTERVALLE	is record							--| LOT 77 : AUTRES NOEUDS PROPRES A UN CORPS GENERIQUE
			  DEB, FIN	: INTEGER;					--| (COPIE DIFFEREE D'UNE INSTANCIATION MODELE)
			  SUIVANT	: ACCES_INTERVALLE;
			end record;
    type CELLULE_HASH;
    type ACCES_HASH	is access CELLULE_HASH;
    type NODE_HASH_TYPE	is record
			  LIMIT	: NATURAL		:= 1_000_000;
			  A	: NODE_ARRAY_TYPE	:= (others => TREE_VOID);
			  COPIE_CORPS	: BOOLEAN		:= FALSE;				--| COPIE D'UN CORPS GENERIQUE EN COURS
			  AST_DEB	: INTEGER		:= 0;					--| NOEUDS DU CORPS FABRIQUES PAR L'ANALYSE SYNTAXIQUE
			  AST_FIN	: INTEGER		:= 0;
			  SEM_DEB	: INTEGER		:= 0;					--| NOEUDS FABRIQUES PENDANT L'ANALYSE SEMANTIQUE DU CORPS
			  SEM_FIN	: INTEGER		:= 0;
			  AUTRES	: ACCES_INTERVALLE	:= null;			--| LOT 77 : INTERVALLES PROPRES DE PLUS
			  PARENT	: ACCES_HASH		:= null;			--| LOT 77 : TABLE DE L'INSTANCE QUI A COPIE LE GENERIQUE
			end record;
    type CELLULE_HASH	is record							--| LOT 77 : TABLE GARDEE D'UNE INSTANCE.  NODE_HASH_TYPE
			  T	: NODE_HASH_TYPE;					--| N'EST PAS DECLARE D'ABORD INCOMPLET : L'EXPANSEUR
			end record;							--| PASSERAIT MAL SES PARAMETRES (PAS DE DOUBLET)
```

