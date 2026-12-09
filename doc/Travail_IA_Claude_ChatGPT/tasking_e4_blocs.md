# Tasking E4 : points d'accroche dans le compilateur (expander-taches.adb, tasking.ads et tasking.adb sont livres entiers)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### fin de `CODE_TYPE_DECL`

**Ancre**

```ada
	        );
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    TACHES.CODE_TYPE_ACCES( TYPE_NAME );								--| tasking E4 : maitre d'un type acces a des taches

```


## `expander-declarations.adb`

### `CODE_VC_NAME` : le `TROU` est remplacé

**Ancre**

```ada
        end;
      end if;											--| suit l'acces contraint vers sa base)

```

**Bloc à remplacer**

```ada
      if  TYPE_SPEC.TY /= DN_TASK_SPEC  and then  TACHES.CONTIENT_DES_TACHES( TYPE_SPEC )  then		--| tasking E2 : pas encore
        CODI.TROU( "objet compose de taches (tasking : lot E4)", VC_NAME );
      end if;
```

**Bloc à insérer à la place**

```ada
      TACHES.DECLARER_UN_OBJET( VC_NAME );								--| tasking E4 : ses composants taches iront
												--| sur la liste d'activation de sa region
```

### fin de `CODE_PACKAGE_DECL` : juste avant le `if  CAS_NORMAL  then` qui émet `end namespace`

**Ancre**

```ada
      end;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  UNIT_KIND.TY /= DN_INSTANTIATION  or else  INSTANCE_COPIEE  then				--| tasking E4 : taches d'un paquetage sans
      TACHES.FIN_DE_SPEC( PACK_ID, D( SM_SPEC, PACK_ID ) );						--| corps exige
    end if;
```

### `CODE_INIT_IMPLICITE_TABLEAU`, élément de type accès

**Ancre**

```ada
        CODE_INIT_IMPLICITE( ELEM, CUR );
      end if;
    elsif  CODI.EST_ACCES( ELEM )  then								--| lot 87 : composant d'acces <- null
```

**Bloc à remplacer**

```ada
      PUT_LINE( tab & "LI" & tab & "0" );
```

**Bloc à insérer à la place**

```ada
      TACHES.VALEUR_INITIALE( ELEM );									--| tasking E4 : composant tache <- une tache
```

### `CODE_INIT_IMPLICITE`, composant de type accès

**Ancre**

```ada
        and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )
      then
        ADR_COMPOSANT( COMP_STR );
```

**Bloc à remplacer**

```ada
        PUT_LINE( tab & "LI" & tab & "0" );
```

**Bloc à insérer à la place**

```ada
        TACHES.VALEUR_INITIALE( C_TYPE );								--| tasking E4 : composant tache <- une tache
```


## `expander-expressions-allocateurs.adb`

### `CODE_SUBTYPE_ALLOCATOR` : le `TROU` est remplacé

**Ancre**

```ada
    SAUVE	: constant TREE	:= COLLECTION;
  begin
    COLLECTION := D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR );
```

**Bloc à remplacer**

```ada
    if  TACHES.CONTIENT_DES_TACHES( D( SM_DESIG_TYPE, SUBTYPE_ALLOCATOR ) )  then			--| tasking E2 : pas encore
      CODI.TROU( "allocateur de tache (tasking : lot E4)", SUBTYPE_ALLOCATOR );
```

**Bloc à insérer à la place**

```ada
    if  TACHES.CONTIENT_DES_TACHES( D( SM_DESIG_TYPE, SUBTYPE_ALLOCATOR ) )  then			--| tasking E4 : les taches de l'objet alloue
      TACHES.DEBUT_D_ALLOCATEUR( SUBTYPE_ALLOCATOR );							--| sont creees puis activees (LRM 9.3(6))
      ALLOCATEURS.SUBTYPE_ALLOCATOR( SUBTYPE_ALLOCATOR );
      TACHES.FIN_D_ALLOCATEUR( SUBTYPE_ALLOCATOR );
      return;
```


## `expander-structures.adb`

### `CODE_COMPILATION_UNIT`, début

**Ancre**

```ada
    CODI.ENCLOSING_BODY := TREE_VOID;
    THE_COMPILATION_UNIT := COMPILATION_UNIT;
    CODI.UNITE_COURANTE  := COMPILATION_UNIT;								--| tasking E1
```

**Bloc à insérer après l'ancre**

```ada
    TACHES.NOUVELLE_UNITE;										--| tasking E4
```

### `CODE_COMPILATION_UNIT`, sous-unité : corps de tâche séparé

**Ancre**

```ada
	  end if;
	end;

```

**Bloc à remplacer**

```ada
       else
	CODI.TROU( "CODE_COMPILATION_UNIT subunit non couvert", SUB_BODY );			-- task body separe : hors corpus, refus bruyant
```

**Bloc à insérer à la place**

```ada
        elsif  SUB_BODY.TY = DN_TASK_BODY  then							--| tasking E4 : corps de tache separe ; le niveau
	if  FIRST_DECL_ID.TY = DN_TYPE_ID  then								--| de sa declaration est sur sa specification
	  CODI.CUR_LEVEL := DI( CD_LEVEL, CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, FIRST_DECL_ID ) ) );
	else
	  CODI.CUR_LEVEL := DI( CD_LEVEL, CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FIRST_DECL_ID ) ) );
	end if;

       else
	CODI.TROU( "CODE_COMPILATION_UNIT subunit non couvert", SUB_BODY );			-- refus bruyant
```


## `expander.adb`

### spécification du paquetage `TACHES`

**Ancre**

```ada
    procedure CODE_ATTRIBUT		( ATTRIBUTE :TREE );						--| 'CALLABLE, 'TERMINATED, 'COUNT, 'STORAGE_SIZE
    function  EST_ATTRIBUT_TACHE	( ATTRIBUTE :TREE )		return BOOLEAN;			--| un de ceux-la

```

**Bloc à insérer après l'ancre**

```ada
				--| lot E4
    procedure NOUVELLE_UNITE;									--| debut d'une unite de compilation
    procedure DECLARER_UN_OBJET	( VC_NAME :TREE );						--| l'objet qui se declare
    procedure VALEUR_INITIALE		( T :TREE );							--| composant acces : null ; tache : une tache neuve
    procedure FIN_DE_SPEC		( PACK_ID, PACKAGE_SPEC :TREE );				--| activation sans corps de paquetage
    procedure CODE_TYPE_ACCES		( TYPE_ID :TREE );						--| maitre d'un type acces a des taches
    procedure DEBUT_D_ALLOCATEUR	( ALLOCATOR :TREE );
    procedure FIN_D_ALLOCATEUR	( ALLOCATOR :TREE );

```

