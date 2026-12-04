# Lot 64 : l'expanseur compile les instances copiées des sous-programmes génériques (lot B)

L'instance d'un sous-programme générique dont le frontal a copié le corps (lot 63) est compilée comme un sous-programme ordinaire (note `claude/conception_generiques.md`, § 8).

- `DECLARATIONS.CODE_INSTANCE_COPIEE` : `namespace <instance>_L<n>` avec les déclarations de `SM_DECL_S` élaborées au point d'instanciation, puis `STRUCTURES.CODE_SUBPROGRAM_BODY` sur le corps copié.
- Les types formels désignent l'actuel dans le corps copié (`GEN_SUBS.FORMELS_TYPES_A_L_ACTUEL`) ; le `SUBTYPE T IS ACTUEL` sans contrainte n'est pas compilé (il écrasait les `CD_*` du nœud partagé de l'actuel).
- Sous-programmes formels : `SM_UNIT_DESC` = renames (frontal) ; actuel prédéfini ou littéral, `"/="` implicite d'un `"="` formel (frontal et expanseur).
- Corps partagé d'un générique **local** (déclaré dans un corps) : plus compilé (`EST_GENERIQUE_LOCAL`).
- Sous-type énumération d'un formel `(<>)` dont l'actuel est entier : la copie devient un nœud entier.
- `T'SMALL` non plié : rationnel exact.
- `expander.adb` : `CODE_SUBPROGRAM_BODY` public, souche de `DECLARATIONS` après la spécification de `STRUCTURES`.
- Témoins `geninst1` à `geninst5` (dans le patch, `tests_TLALOC/`).

Fins de ligne : `sem_phase` en CRLF, l'expanseur en LF ; le `.patch` les respecte.


Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations.adb`

### Nouvelle procédure CODE_INSTANCE_COPIEE, avant CODE_SUBPROG_ENTRY_DECL

**Ancre**

```ada
    NEW_LINE;

  end	CODE_GENERIC_ACTUALS;
	--------------------


```

**Bloc à insérer après l'ancre**

```ada
			--------------------
  procedure		CODE_INSTANCE_COPIEE	( SUBPROG_ENTRY_DECL :TREE )
  is			--------------------
		--| Lot 64 (LRM 12.3) : l'instance d'un sous-programme generique dont le
		--| frontal a copie le corps (XD_BODY de l'instance, lot 63) est un
		--| sous-programme ordinaire.  Les declarations qui relient formels et
		--| actuels (SM_DECL_S : sous-types, constantes des objets in, renommages)
		--| sont elaborees ICI, au point d'instanciation et au niveau courant
		--| (12.3 : l'actuel d'un objet in est evalue a l'instanciation), dans le
		--| namespace de l'instance : leur XD_REGION est l'instance, REGIONS_PATH
		--| les nomme donc <instance>_L<n>.X ; le PRO du corps rouvre ce namespace.
    SOURCE_NAME	: TREE		:= D( AS_SOURCE_NAME, SUBPROG_ENTRY_DECL );
    LBL		: LABEL_TYPE	:= NEW_LABEL;
    INSTANCE	:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, SOURCE_NAME ) ) )
					   & '_' & LABEL_STR( LBL );
  begin
    DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );
    DI( CD_LEVEL, SOURCE_NAME, INTEGER( CODI.CUR_LEVEL ) + 1 );						--| niveau d'execution du corps (cf. CODE_SUBPROGRAM_BODY)
    DB( CD_COMPILED, SOURCE_NAME, TRUE );

    PUT( "namespace " & INSTANCE );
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
    PUT_LINE( "end namespace" );

    STRUCTURES.CODE_SUBPROGRAM_BODY( D( XD_BODY, SOURCE_NAME ) );

  end	CODE_INSTANCE_COPIEE;
	--------------------


```

### CODE_SUBPROG_ENTRY_DECL : aiguillage vers l'instance copiée

**Ancre**

```ada
        if  not IN_GENERIC_INSTANTIATION  and then  DB( CD_COMPILED, SOURCE_NAME )  then
	return;
        end if;
      end if;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  IS_AN_INSTANTIATION
      and then  D( XD_BODY, SOURCE_NAME ).TY = DN_SUBPROGRAM_BODY						--| corps copie par le frontal (lot 63)
      and then  not CODI.IN_GENERIC_BODY									--| hors corps generique partage
    then
      CODE_INSTANCE_COPIEE( SUBPROG_ENTRY_DECL );
      return;
    end if;

```


## `expander-expressions-appels.adb`

### CODE_FUNCTION_CALL.CODE_DN_BLTN_OPERATOR_ID : opérateur de l'origine

**Ancre**

```ada

		------------------------
    procedure	CODE_DN_BLTN_OPERATOR_ID
    is
      DEFN		: TREE		:= D( SM_DEFN,		NAME );
    begin
```

**Bloc à insérer après l'ancre**

```ada
      if  DEFN.TY in CLASS_SUBPROG_NAME  and then  SUBPROGRAM_ORIGIN( DEFN ).TY = DN_BLTN_OPERATOR_ID  then	--| lot 64 : renommage d'un predefini (sous-programme
        DEFN := SUBPROGRAM_ORIGIN( DEFN );								--| formel d'une instance) : l'operateur de l'origine
      end if;
```

### CODE_FUNCTION_CALL : nom simple et opérateur dont l'origine est prédéfinie

**Ancre**

```ada
        CODE_EXP( PRM );										-- Un seul paramètre pour les attributs fonctions
      end;
      ATTRIBUTS.CODE_ATTRIBUTE( NAME );									-- Gerer l'appel de fonction au besoin
      return;											-- On a fini pour ce cas

    elsif  NAME.TY = DN_USED_NAME_ID  then
```

**Bloc à remplacer**

```ada
      PREPARE_FUNCTION_RESULT_PLACE( D( SM_DEFN, NAME ), FUNCTION_CALL );
      INSTRUCTIONS.CODE_PROCEDURE_CALL( FUNCTION_CALL, NAME );

    elsif  NAME.TY = DN_USED_OP  then
      declare
        OP_DEFN	: TREE	:= D( SM_DEFN, NAME );
      begin
        if  OP_DEFN.TY = DN_OPERATOR_ID  then
	OP_DEFN := SUBPROGRAM_ORIGIN( OP_DEFN );						-- renames d'un predefini : viser l'origine (LRM 8.5)
        end if;
        if  OP_DEFN.TY = DN_OPERATOR_ID  or else  OP_DEFN.TY = DN_FUNCTION_ID  then			--| FUNCTION "+" ( .. ) RENAMES G : l'origine
```

**Bloc à insérer à la place**

```ada
      declare
        ORIGINE	: TREE	:= SUBPROGRAM_ORIGIN( D( SM_DEFN, NAME ) );
      begin
        if  ORIGINE.TY = DN_BLTN_OPERATOR_ID  then							--| lot 64 : sous-programme formel dont l'actuel
	CODE_DN_BLTN_OPERATOR_ID;								--| est un operateur predefini
        elsif  ORIGINE.TY = DN_ENUMERATION_ID  or else  ORIGINE.TY = DN_CHARACTER_ID  then		--| ou un litteral (fonction sans parametre)
	PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_POS, ORIGINE ) ) );
        else
	PREPARE_FUNCTION_RESULT_PLACE( D( SM_DEFN, NAME ), FUNCTION_CALL );
	INSTRUCTIONS.CODE_PROCEDURE_CALL( FUNCTION_CALL, NAME );
        end if;
      end;

    elsif  NAME.TY = DN_USED_OP  then
      declare
        OP_DEFN	: TREE	:= D( SM_DEFN, NAME );
      begin
        if  OP_DEFN.TY = DN_OPERATOR_ID  or else  OP_DEFN.TY = DN_FUNCTION_ID  then			--| lot 64 : un "=" formel est copie en fonction
	OP_DEFN := SUBPROGRAM_ORIGIN( OP_DEFN );						-- renames d'un predefini : viser l'origine (LRM 8.5)
        end if;
        if  OP_DEFN.TY = DN_OPERATOR_ID  and then  ORIGINE_EGALITE( OP_DEFN ).TY = DN_BLTN_OPERATOR_ID  then	--| lot 64 : "/=" implicite d'un "=" formel dont
	CODE_DN_BLTN_OPERATOR_ID;								--| l'actuel est predefini : "/=" predefini
        elsif  OP_DEFN.TY = DN_OPERATOR_ID  or else  OP_DEFN.TY = DN_FUNCTION_ID  then			--| FUNCTION "+" ( .. ) RENAMES G : l'origine
```


## `expander-expressions-attributs.adb`

### CODE_SMALL : rationnel exact

**Ancre**

```ada

	NUM_PART		: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SMALL_VAL ) ) );
	DEN_PART		: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, SMALL_VAL ) ) );
	REAL_SMALL	: LONG_FLOAT	:= LONG_FLOAT( NUM_PART ) / LONG_FLOAT( DEN_PART );
	package LF_IO	is new FLOAT_IO( LONG_FLOAT );
        begin
```

**Bloc à remplacer**

```ada
	PUT( tab & "LIF" & tab ); LF_IO.PUT( REAL_SMALL ); NEW_LINE;
```

**Bloc à insérer à la place**

```ada
	if  abs NUM_PART <= 2**31 - 1  and then  DEN_PART <= 2**31 - 1  then			--| lot 64 : rationnel exact (2**-24 n'a pas
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( NUM_PART ) );				--| d'image decimale exacte a 15 chiffres) ;
	  PUT_LINE( tab & "CVTIF" );								--| le quotient flottant est l'arrondi du
	  PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( DEN_PART ) );				--| rationnel, comme un litteral
	  PUT_LINE( tab & "CVTIF" );
	  PUT_LINE( tab & "FDIV" );
	else
	  PUT( tab & "LIF" & tab ); LF_IO.PUT( REAL_SMALL ); NEW_LINE;
	end if;
```


## `expander-structures.adb`

### Nouvelle fonction EST_GENERIQUE_LOCAL, avant CODE_SUBPROGRAM_BODY

**Ancre**

```ada
    end if;

  end	CODE_GENERIC_FRAME_OFFSETS;
	--------------------------


```

**Bloc à insérer après l'ancre**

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

### CODE_SUBPROGRAM_BODY : corps partagé d'un générique local non codé

**Ancre**

```ada
    SAVE_GOTO_BASE		: GOTO_LBL_IDX	:= CODI.GOTO_BODY_BASE;
    SAVE_GOTO_TOP		: GOTO_LBL_IDX	:= CODI.GOTO_LBL_TOP;
    SAVE_GOTO_PEND_BASE	: GOTO_LBL_IDX	:= CODI.GOTO_PEND_BASE;
    SAVE_GOTO_PEND_TOP	: GOTO_LBL_IDX	:= CODI.GOTO_PEND_TOP;

  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  DECL_ID.TY = DN_GENERIC_ID  and then  not CODI.IN_GENERIC_BODY  and then  EST_GENERIQUE_LOCAL( DECL_ID )  then
      return;											--| lot 64 : seules ses instances copiees sont codees
    end if;

```


## `expander-utils.adb`

### SUBPROGRAM_ORIGIN : arrêt sur un non-sous-programme

**Ancre**

```ada

    end	GARDE_REPRESENTATION;
	--------------------

  begin
    loop
```

**Bloc à remplacer**

```ada
      declare
```

**Bloc à insérer à la place**

```ada
      exit when  RESULT.TY not in CLASS_SUBPROG_NAME;							--| lot 64 : predefini ou litteral renomme (actuel
      declare											--| d'un sous-programme formel) : pas de SM_UNIT_DESC
```


## `expander.adb`

### Retrait de la souche de DECLARATIONS (après sa spécification)

**Ancre**

```ada
    procedure CODE_ID_DECL		( ID_DECL :TREE );

	------------
  end	DECLARATIONS;
	------------

```

**Bloc à remplacer**

```ada
  package body DECLARATIONS is separate;
```

**Bloc à insérer à la place**

```ada
(rien)
```

### STRUCTURES : CODE_SUBPROGRAM_BODY public ; souche de DECLARATIONS après STRUCTURES

**Ancre**

```ada
	package			STRUCTURES
				----------
  is

    procedure CODE_COMPILATION_UNIT	( COMPILATION_UNIT :TREE );
    procedure CODE_BLOCK_BODY		( BLOCK_BODY :TREE; IS_PACK_BODY :BOOLEAN := FALSE );
```

**Bloc à remplacer**

```ada


  private

    procedure CODE_WITH_CONTEXT	( CONTEXT_ELEM_S  :TREE; EMIT_INCLUDES :BOOLEAN := TRUE );
    procedure CODE_SUBPROGRAM_BODY	( SUBPROGRAM_BODY :TREE );
    procedure CODE_PACKAGE_BODY	( PACKAGE_BODY :TREE );
    procedure CODE_SUBUNIT_BODY	( SUBUNIT_BODY :TREE );
    procedure CODE_TASK_BODY		( TASK_BODY :TREE );
    procedure CODE_EXCEPTIONS_ALTERNATIVE_S ( ALTERNATIVE_S :TREE );

	----------
  end	STRUCTURES;
	----------

```

**Bloc à insérer à la place**

```ada
    procedure CODE_SUBPROGRAM_BODY	( SUBPROGRAM_BODY :TREE );					--| lot 64 : aussi pour le corps copie d'une instance


  private

    procedure CODE_WITH_CONTEXT	( CONTEXT_ELEM_S  :TREE; EMIT_INCLUDES :BOOLEAN := TRUE );
    procedure CODE_PACKAGE_BODY	( PACKAGE_BODY :TREE );
    procedure CODE_SUBUNIT_BODY	( SUBUNIT_BODY :TREE );
    procedure CODE_TASK_BODY		( TASK_BODY :TREE );
    procedure CODE_EXCEPTIONS_ALTERNATIVE_S ( ALTERNATIVE_S :TREE );

	----------
  end	STRUCTURES;
	----------

  package body DECLARATIONS  is separate;								--| lot 64 : apres STRUCTURES (instances copiees)
```


## `idl-sem_phase-gen_subs.adb`

### SUBSTITUTE : sous-type énumération d'un formel (<>) dont l'actuel est entier

**Ancre**

```ada

    SEARCH_NODE_HASH( NODE_HASH, NODE );

    if NODE /= OLD_NODE then return; end if;

    if NODE_HASH.COPIE_CORPS  and then  COPIABLE( NODE )  and then  EST_PROPRE( NODE_HASH, NODE ) then	--| NOEUD PROPRE AU CORPS GENERIQUE : COPIE FORCEE
```

**Bloc à insérer après l'ancre**

```ada
      if NODE.TY = DN_ENUMERATION  and then  D( SM_BASE_TYPE, NODE ) /= NODE then
        declare										--| SOUS-TYPE D'UN TYPE FORMEL DISCRET (<>) DONT L'ACTUEL
	BASE	: TREE	:= D( SM_BASE_TYPE, NODE );					--| EST ENTIER : LE SOUS-TYPE COPIE EST UN ENTIER
        begin
	SUBSTITUTE( BASE, NODE_HASH, H );
	if BASE.TY = DN_INTEGER then
	  NODE := COPY_NODE( BASE );
	  D ( SM_DERIVED,	  NODE, D ( SM_DERIVED,	    OLD_NODE ) );
	  DB( SM_IS_ANONYMOUS, NODE, DB( SM_IS_ANONYMOUS, OLD_NODE ) );
	  D ( SM_BASE_TYPE,	  NODE, D ( SM_BASE_TYPE,   OLD_NODE ) );
	  D ( SM_RANGE,	  NODE, D ( SM_RANGE,	    OLD_NODE ) );
	  D ( XD_SOURCE_NAME,  NODE, D ( XD_SOURCE_NAME, OLD_NODE ) );
	  DI( CD_LEVEL,	  NODE, 0 );
	  DB( CD_COMPILED,	  NODE, FALSE );
	  INSERT_NODE_HASH( NODE_HASH, NODE, OLD_NODE );
	  SUBSTITUTE_ATTRIBUTES( NODE, NODE_HASH, H );
	  return;
	end if;
        end;
      end if;
```

### Nouvelle procédure FORMELS_TYPES_A_L_ACTUEL, avant FAIRE_COPIE

**Ancre**

```ada

  end	CONTROLER_COPIE;
	---------------



```

**Bloc à insérer après l'ancre**

```ada
			----------------------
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
    while not IS_EMPTY( DECLS ) loop
      POP( DECLS, DECL );
      if DECL.TY = DN_SUBTYPE_DECL then
        NOUVEAU := D( AS_SOURCE_NAME, DECL );
        ACTUEL  := D( AS_SUBTYPE_INDICATION, DECL );
        while ACTUEL.TY = DN_SELECTED loop
	ACTUEL := D( AS_DESIGNATOR, ACTUEL );
        end loop;
        if ACTUEL.TY = DN_USED_NAME_ID or else ACTUEL.TY = DN_USED_OBJECT_ID then
	ACTUEL := D( SM_DEFN, ACTUEL );
	for I in NODE_HASH.A'RANGE loop									--| RETROUVER LE FORMEL : L'ENTREE FORMEL -> NOUVEAU
	  MAILLON := NODE_HASH.A( I );
	  while MAILLON /= TREE_VOID loop
	    if D( XD_SECONDARY, MAILLON ) = NOUVEAU then
	      INSERT_NODE_HASH( NODE_HASH, ACTUEL, D( XD_PRIMARY, MAILLON ) );
	    end if;
	    MAILLON := D( XD_SHORT, MAILLON );
	  end loop;
	end loop;
        end if;
      end if;
    end loop;

  end	FORMELS_TYPES_A_L_ACTUEL;
	----------------------



```

### FAIRE_COPIE : formels types vers l'actuel, nom de l'instance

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
    SUBSTITUTE( CORPS, NODE_HASH, H );
    NODE_HASH.COPIE_CORPS := FALSE;

    D( XD_BODY, UNIT_ID, CORPS );										--| LE CORPS DE L'INSTANCE
```

**Bloc à insérer à la place**

```ada
    FORMELS_TYPES_A_L_ACTUEL( UNIT_ID, NODE_HASH );
    SUBSTITUTE( CORPS, NODE_HASH, H );
    NODE_HASH.COPIE_CORPS := FALSE;

    D( XD_BODY, UNIT_ID, CORPS );										--| LE CORPS DE L'INSTANCE
    D( LX_SYMREP, D( AS_SOURCE_NAME, CORPS ), D( LX_SYMREP, UNIT_ID ) );						--| QUI PORTE LE NOM DE L'INSTANCE
```


## `idl-sem_phase-instant.adb`

### CONSTRUCT_INSTANCE_DECL : déclarations

**Ancre**

```ada
    NEW_ID       : TREE;
    NEW_DEF      : TREE;
    NEW_DECL     : TREE;
    DEFN	       : TREE;
    SUBTYPE_NODE : TREE;
    HEADER       : TREE;
```

**Bloc à insérer après l'ancre**

```ada
    RENAMES_UNIT : TREE;
```

### CONSTRUCT_INSTANCE_DECL : sous-programmes formels (renames)

**Ancre**

```ada
        NEW_ID   := MAKE_SUBTYPE_ID (SM_TYPE_SPEC => SUBTYPE_NODE);
        NEW_DECL := MAKE_SUBTYPE_DECL (LX_SRCPOS => SRCPOS, AS_SOURCE_NAME => NEW_ID, AS_SUBTYPE_INDICATION => ACTUAL_EXP);

      when DN_PROCEDURE_ID =>
        HEADER := D (SM_SPEC, FORMAL_ID);
        SUBSTITUTE (HEADER, NODE_HASH, H);
```

**Bloc à remplacer**

```ada
        NEW_ID := MAKE_PROCEDURE_ID (SM_SPEC => HEADER, SM_UNIT_DESC => TREE_VOID);
        D (SM_FIRST, NEW_ID, NEW_ID);
        NEW_DECL := MAKE_SUBPROG_ENTRY_DECL (LX_SRCPOS => SRCPOS, AS_SOURCE_NAME => NEW_ID, AS_HEADER => HEADER, AS_UNIT_KIND => MAKE_RENAMES_UNIT (LX_SRCPOS => SRCPOS, AS_NAME => ACTUAL_EXP));

      when DN_FUNCTION_ID | DN_OPERATOR_ID =>
        HEADER := D (SM_SPEC, FORMAL_ID);
        SUBSTITUTE (HEADER, NODE_HASH, H);
        NEW_ID := MAKE_FUNCTION_ID (SM_SPEC => HEADER, SM_UNIT_DESC => TREE_VOID);
        D (SM_FIRST, NEW_ID, NEW_ID);
        NEW_DECL := MAKE_SUBPROG_ENTRY_DECL (LX_SRCPOS => SRCPOS, AS_SOURCE_NAME => NEW_ID, AS_HEADER => HEADER, AS_UNIT_KIND => MAKE_RENAMES_UNIT (LX_SRCPOS => SRCPOS, AS_NAME => ACTUAL_EXP));
```

**Bloc à insérer à la place**

```ada
        RENAMES_UNIT := MAKE_RENAMES_UNIT (LX_SRCPOS => SRCPOS, AS_NAME => ACTUAL_EXP);
        NEW_ID := MAKE_PROCEDURE_ID (SM_SPEC => HEADER, SM_UNIT_DESC => RENAMES_UNIT);		--| LRM 12.3.6 : LE FORMEL RENOMME L'ACTUEL
        D (SM_FIRST, NEW_ID, NEW_ID);
        NEW_DECL := MAKE_SUBPROG_ENTRY_DECL (LX_SRCPOS => SRCPOS, AS_SOURCE_NAME => NEW_ID, AS_HEADER => HEADER, AS_UNIT_KIND => RENAMES_UNIT);

      when DN_FUNCTION_ID | DN_OPERATOR_ID =>
        HEADER := D (SM_SPEC, FORMAL_ID);
        SUBSTITUTE (HEADER, NODE_HASH, H);
        RENAMES_UNIT := MAKE_RENAMES_UNIT (LX_SRCPOS => SRCPOS, AS_NAME => ACTUAL_EXP);
        NEW_ID := MAKE_FUNCTION_ID (SM_SPEC => HEADER, SM_UNIT_DESC => RENAMES_UNIT);		--| LRM 12.3.6 : LE FORMEL RENOMME L'ACTUEL
        D (SM_FIRST, NEW_ID, NEW_ID);
        NEW_DECL := MAKE_SUBPROG_ENTRY_DECL (LX_SRCPOS => SRCPOS, AS_SOURCE_NAME => NEW_ID, AS_HEADER => HEADER, AS_UNIT_KIND => RENAMES_UNIT);
```

### CONSTRUCT_INSTANCE_DECL : "/=" implicite d'un "=" formel

**Ancre**

```ada
    if NEW_ID.TY in CLASS_SUBPROG_NAME then
      MAKE_DEF_VISIBLE (NEW_DEF, HEADER);
    else
      MAKE_DEF_VISIBLE (NEW_DEF);
    end if;
    INSERT_NODE_HASH (NODE_HASH, NEW_ID, FORMAL_ID);
```

**Bloc à insérer après l'ancre**

```ada
    if FORMAL_ID.TY = DN_OPERATOR_ID and then D (XD_NOT_EQUAL, FORMAL_ID) /= TREE_VOID then
      declare				-- LE "/=" IMPLICITE D'UN "=" FORMEL VAUT NOT DE L'ACTUEL (LRM 6.7)
        NOT_EQUAL : constant TREE := COPY_NODE (D (XD_NOT_EQUAL, FORMAL_ID));
      begin
        D (SM_FIRST, NOT_EQUAL, NOT_EQUAL);
        D (SM_SPEC, NOT_EQUAL, HEADER);
        D (SM_UNIT_DESC, NOT_EQUAL, MAKE_IMPLICIT_NOT_EQ (SM_EQUAL => NEW_ID));
        INSERT_NODE_HASH (NODE_HASH, NOT_EQUAL, D (XD_NOT_EQUAL, FORMAL_ID));
      end;
    end if;
```

