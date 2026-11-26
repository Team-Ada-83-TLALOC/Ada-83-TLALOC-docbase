# Lot 10 — vue pleine des types privés dans OPER_SIZ_CHAR, LOAD_MEM et STORE

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-utils.adb`

### OPER_SIZ_CHAR — taille lue sur la vue pleine (FULL_TYPE_VIEW)

**Ancre**

```ada
	--==============--


			--=============--
  function		  OPER_SIZ_CHAR		( DEFN :TREE )		return CHARACTER
  is			--=============--
```

**Bloc à remplacer**

```ada
  begin
    if  DEFN.TY = DN_FLOAT  or  EST_ACCES( DEFN )  then return 'Q'; end if;

    declare
      TS		: TREE		:= DEFN;
```

**Bloc à insérer à la place**

```ada

    VUE		:constant TREE	:= FULL_TYPE_VIEW( DEFN );						--| taille de la vue PLEINE : un type prive
												--| (ou incomplet) n'a pas de CD_IMPL_SIZE
  begin
    if  VUE.TY = DN_FLOAT  or  EST_ACCES( VUE )  then return 'Q'; end if;

    declare
      TS		: TREE		:= VUE;
```

### LOAD_MEM — objet lu dans un corps générique (type non formel) : vue pleine

**Ancre**

```ada
	PUT_LINE( tab & "LA ," & tab & '-'
			& PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, DEFN ) ) ) )
			& "__ld_ofs" );
	PUT_LINE( tab & "CALLI" );

        else
```

**Bloc à remplacer**

```ada
	while  OBJ_TYPE.TY = DN_PRIVATE  or else  OBJ_TYPE.TY = DN_L_PRIVATE  loop
	  OBJ_TYPE := D( SM_TYPE_SPEC, OBJ_TYPE );
	end loop;
```

**Bloc à insérer à la place**

```ada
	OBJ_TYPE := FULL_TYPE_VIEW( OBJ_TYPE );								--| vue pleine (prive derive hors paquetage : SM_DERIVED)
```

### LOAD_MEM — objet non paramètre : vue pleine

**Ancre**

```ada
      end if;

    else												-- NON PARAM
      declare
        OBJ_TYPE	:TREE	:= D( SM_OBJ_TYPE, DEFN );
      begin
```

**Bloc à remplacer**

```ada
        while  OBJ_TYPE.TY = DN_PRIVATE  or  OBJ_TYPE.TY = DN_L_PRIVATE  loop
	OBJ_TYPE := D( SM_TYPE_SPEC, OBJ_TYPE );
        end loop;
```

**Bloc à insérer à la place**

```ada
        OBJ_TYPE := FULL_TYPE_VIEW( OBJ_TYPE );								--| vue pleine (prive derive hors paquetage : SM_DERIVED)
```

### STORE — vue pleine (au lieu de la boucle sur SM_TYPE_SPEC)

**Ancre**

```ada
    SIZ_CHAR	: CHARACTER;
    STORE_LEVEL	: INTEGER;
    DEST_DEFN_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEST_DEFN ) );

  begin

```

**Bloc à remplacer**

```ada
    while  TYPE_SPEC.TY = DN_L_PRIVATE  or  TYPE_SPEC.TY = DN_PRIVATE  loop
      TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
    end loop;
```

**Bloc à insérer à la place**

```ada
    TYPE_SPEC := FULL_TYPE_VIEW( TYPE_SPEC );								--| vue pleine (prive derive hors paquetage : SM_DERIVED)
```

