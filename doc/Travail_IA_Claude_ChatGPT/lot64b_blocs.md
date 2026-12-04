# Lot 64 bis : namespace des déclarations d'une instance copiée (assemblage fasmg)

Correctif du lot 64, signalé par l'assemblage fasmg de T2 (`./comp_TLALOC T1`) : `invalid or inaccessible addressing area` sur `VAR MESSAGE_disp` dans `IDL-SEM_PHASE-REQ_UTIL.FINC`.

Cause : le lot 64 élaborait les déclarations de `SM_DECL_S` d'une instance copiée (ici la constante `MESSAGE` des instances de `REQ_TYPE_XXX`) dans `namespace <instance>_L<n>`, le même que celui du `PRO` de l'instance. Pour fasmg, `virtual VARzone` du macro `VAR` se résout alors sur `<instance>_L<n>.VARzone`, posée plus loin par l'`ELB` du `PRO` de l'instance, et non sur celle du cadre englobant. TARGET_CODE, qui rattache un `VAR` au `PRO` courant, ne voyait rien.

Remède : ces déclarations vont dans un namespace frère, `<instance>_L<n>__A` ; `REGIONS_PATH` y nomme les identificateurs déclarés par `SM_DECL_S` de l'instance (`EST_DECLARATION_D_INSTANCE`), les autres entités de l'instance restent sous `<instance>_L<n>`.

À appliquer après le lot 64.


Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations.adb`

### CODE_INSTANCE_COPIEE

**Ancre**

```ada
		--| Lot 64 (LRM 12.3) : l'instance d'un sous-programme generique dont le
		--| frontal a copie le corps (XD_BODY de l'instance, lot 63) est un
		--| sous-programme ordinaire.  Les declarations qui relient formels et
		--| actuels (SM_DECL_S : sous-types, constantes des objets in, renommages)
		--| sont elaborees ICI, au point d'instanciation et au niveau courant
		--| (12.3 : l'actuel d'un objet in est evalue a l'instanciation), dans le
```

**Bloc à remplacer**

```ada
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
```

**Bloc à insérer à la place**

```ada
		--| namespace <instance>_L<n>__A, frere de celui du PRO : REGIONS_PATH les
		--| nomme ainsi (EST_DECLARATION_D_INSTANCE) ; dans <instance>_L<n>, fasmg
		--| prendrait pour leurs VAR la VARzone du PRO de l'instance.
    SOURCE_NAME	: TREE		:= D( AS_SOURCE_NAME, SUBPROG_ENTRY_DECL );
    LBL		: LABEL_TYPE	:= NEW_LABEL;
    INSTANCE	:constant STRING	:= LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, SOURCE_NAME ) ) )
					   & '_' & LABEL_STR( LBL );
  begin
    DI( CD_LABEL, SOURCE_NAME, INTEGER( LBL ) );
    DI( CD_LEVEL, SOURCE_NAME, INTEGER( CODI.CUR_LEVEL ) + 1 );						--| niveau d'execution du corps (cf. CODE_SUBPROGRAM_BODY)
    DB( CD_COMPILED, SOURCE_NAME, TRUE );

    PUT( "namespace " & INSTANCE & "__A" );								--| cf. CODI.EST_DECLARATION_D_INSTANCE
```


## `expander-utils.adb`

### REGIONS_PATH

**Ancre**

```ada
      end if;

      PUT( RGN_NAME );

      if  REGION.TY = DN_PROCEDURE_ID  or  REGION.TY = DN_FUNCTION_ID  or  REGION.TY = DN_OPERATOR_ID  then
        PUT( '_' & LABEL_STR( LABEL_TYPE( DI( CD_LABEL, REGION ) ) ) );
```

**Bloc à insérer après l'ancre**

```ada
        if  EST_DECLARATION_D_INSTANCE( ID, REGION )  then
	PUT( "__A" );									--| lot 64 : namespace frere du PRO de l'instance
        end if;
```

### Nouvelle fonction EST_DECLARATION_D_INSTANCE, avant LETTERED_SUBNAME

**Ancre**

```ada
    end if;

  end	  REGIONS_PATH;
	--============--


```

**Bloc à insérer après l'ancre**

```ada
			--^^^^^^^^^^^^^^^^^^^^^^^^^^--
  function		  EST_DECLARATION_D_INSTANCE	( ID :TREE; REGION :TREE )	return BOOLEAN
  is			------------------------------
		--| Lot 64 : ID est-il declare par SM_DECL_S de l'instance copiee REGION (formels -> actuels) ?
		--| Ces declarations sont elaborees au point d'instanciation, dans le cadre englobant, sous le
		--| namespace <instance>_L<n>__A : pas dans <instance>_L<n>, namespace du PRO de l'instance, ou
		--| fasmg resoudrait la VARzone du VAR sur celle du PRO (definie par son ELB).
    UNIT_DESC	: TREE;
    DECLS		: SEQ_TYPE;
    DECL		: TREE;
    NOMS		: SEQ_TYPE;
    NOM		: TREE;
  begin
    if  D( XD_BODY, REGION ).TY /= DN_SUBPROGRAM_BODY  then
      return FALSE;
    end if;
    UNIT_DESC := D( SM_UNIT_DESC, REGION );
    if  UNIT_DESC.TY /= DN_INSTANTIATION  then
      return FALSE;
    end if;
    DECLS := LIST( D( SM_DECL_S, UNIT_DESC ) );
    while  not IS_EMPTY( DECLS )  loop
      POP( DECLS, DECL );
      if  DECL.TY = DN_CONSTANT_DECL  or else  DECL.TY = DN_VARIABLE_DECL  then
        NOMS := LIST( D( AS_SOURCE_NAME_S, DECL ) );
        while  not IS_EMPTY( NOMS )  loop
	POP( NOMS, NOM );
	if  NOM = ID  then
	  return TRUE;
	end if;
        end loop;
      elsif  D( AS_SOURCE_NAME, DECL ) = ID  then
        return TRUE;
      end if;
    end loop;
    return FALSE;

  end	  EST_DECLARATION_D_INSTANCE;
	--------------------------


```


## `expander.adb`

### Spécification de UTILS (après REGIONS_PATH)

**Ancre**

```ada
    function  EXCEPTION_ID_OF		( NAME :TREE )			return TREE;			--| PILIER 11 : SM_DEFN a travers DN_SELECTED, puis chaine des renommages (LRM 8.5)

    function  TAB50							return STRING;
    function  IMAGE			( I : NATURAL )			return STRING;

    procedure REGIONS_PATH		( ID : TREE; WITH_DOT :BOOLEAN := TRUE );
```

**Bloc à insérer après l'ancre**

```ada
    function  EST_DECLARATION_D_INSTANCE ( ID :TREE; REGION :TREE )	return BOOLEAN;		--| lot 64 : namespace <instance>__A
```

