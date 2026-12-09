# Tasking E3 : points d'accroche dans le compilateur (expander-taches.adb, tasking.ads et tasking.adb sont livres entiers)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations.adb`

### `CODE_NAMED_REP`, clause de longueur

**Ancre**

```ada
			--| au site.  Au premier temoin 'SIZE : verifier que CD_IMPL_SIZE
			--| reflete bien la clause, sinon rouvrir.  Restes n 117 :
			--| TYPE_SIZE scalaire ignore CD_IMPL_SIZE (arbitrage vague 2).
```

**Bloc à remplacer**

```ada
        null;											--| INTENTIONNEL (cf. ci-dessus)
```

**Bloc à insérer à la place**

```ada
        TACHES.CODE_CLAUSE_DE_LONGUEUR( NAMED_REP );							--| tasking E3 : 'STORAGE_SIZE d'un type tache
```

### `CODE_USE_PRAGMA`

**Ancre**

```ada
    if  USE_PRAGMA.TY = DN_USE  then
      null;											--| INTENTIONNEL : use = visibilite, aucun code
    elsif  USE_PRAGMA.TY = DN_PRAGMA  then
```

**Bloc à remplacer**

```ada
      null;											--| INTENTIONNEL (partiel) : cf. CODE_STM_PRAGMA --
```

**Bloc à insérer à la place**

```ada
      TACHES.CODE_PRAGMA( USE_PRAGMA );									--| tasking E3 : PRIORITY du programme principal
												--| le reste INTENTIONNEL (partiel) : cf. CODE_STM_PRAGMA --
```


## `expander-expressions.adb`

### aiguillage des noms : attributs de tâches

**Ancre**

```ada

        elsif  NAME_VAL.TY = DN_ATTRIBUTE  then
	declare											--| tasking E2 : attributs de taches (LRM 9.9)
```

**Bloc à remplacer**

```ada
	  NOM_ATTR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_USED_NAME_ID, NAME_VAL ) ) );
	begin
	  if  NOM_ATTR = "CALLABLE"  or else  NOM_ATTR = "TERMINATED"  or else  NOM_ATTR = "COUNT"  then
```

**Bloc à insérer à la place**

```ada
	begin
	  if  TACHES.EST_ATTRIBUT_TACHE( NAME_VAL )  then
```


## `expander-instructions.adb`

### `CODE_TERMINATE` : le `TROU` est remplacé

**Ancre**

```ada
  procedure		CODE_TERMINATE		( ADA_TERMINATE :TREE )
  is			--------------
  begin
```

**Bloc à remplacer**

```ada
    CODI.TROU( "CODE_TERMINATE (tasking hors perimetre)", ADA_TERMINATE );					--| vague 3 : corps vide, l'instruction etait avalee
```

**Bloc à insérer à la place**

```ada
    null;												--| tasking E3 : une alternative TERMINATE n'a pas de code a
												--| elle, TASKING.SELECTIONNER n'en revient pas
```

### `CODE_ABORT` : le `TROU` est remplacé

**Ancre**

```ada
  procedure		CODE_ABORT		( ADA_ABORT :TREE )
  is			----------
  begin
```

**Bloc à remplacer**

```ada
    CODI.TROU( "CODE_ABORT (tasking hors perimetre)", ADA_ABORT );					--| vague 3 : corps vide, l'instruction etait avalee
```

**Bloc à insérer à la place**

```ada
    TACHES.CODE_ABORT( ADA_ABORT );									--| tasking E3
```

### `CODE_SELECT_ALTERNATIVE` : message du `TROU` (jamais appelée)

**Ancre**

```ada
  procedure		CODE_SELECT_ALTERNATIVE	( SELECT_ALTERNATIVE :TREE )
  is			-----------------------
  begin
```

**Bloc à remplacer**

```ada
    CODI.TROU( "CODE_SELECT_ALTERNATIVE (tasking hors perimetre)", SELECT_ALTERNATIVE );			--| vague 3 : corps vide, l'instruction etait avalee
```

**Bloc à insérer à la place**

```ada
    CODI.TROU( "CODE_SELECT_ALTERNATIVE : les alternatives sont expansees par TACHES.CODE_SELECTIVE_WAIT", SELECT_ALTERNATIVE );
```

### `CODE_SELECTIVE_WAIT` : le `TROU` est remplacé

**Ancre**

```ada
  procedure		CODE_SELECTIVE_WAIT		( SELECTIVE_WAIT :TREE )
  is			-------------------
  begin
```

**Bloc à remplacer**

```ada
    CODI.TROU( "CODE_SELECTIVE_WAIT (tasking hors perimetre)", SELECTIVE_WAIT );				--| vague 3 : corps vide, l'instruction etait avalee
```

**Bloc à insérer à la place**

```ada
    TACHES.CODE_SELECTIVE_WAIT( SELECTIVE_WAIT );							--| tasking E3
```

### `CODE_COND_ENTRY` : le `TROU` est remplacé

**Ancre**

```ada
  procedure		CODE_COND_ENTRY		( COND_ENTRY :TREE )
  is			---------------
  begin
```

**Bloc à remplacer**

```ada
    CODI.TROU( "CODE_COND_ENTRY (tasking hors perimetre)", COND_ENTRY );					--| vague 3 : corps vide, l'instruction etait avalee
```

**Bloc à insérer à la place**

```ada
    TACHES.CODE_APPEL_BORNE( COND_ENTRY );								--| tasking E3
```

### `CODE_TIMED_ENTRY` : le `TROU` est remplacé

**Ancre**

```ada
  procedure		CODE_TIMED_ENTRY		( TIMED_ENTRY :TREE )
  is			----------------
  begin
```

**Bloc à remplacer**

```ada
    CODI.TROU( "CODE_TIMED_ENTRY (tasking hors perimetre)", TIMED_ENTRY );					--| vague 3 : corps vide, l'instruction etait avalee
```

**Bloc à insérer à la place**

```ada
    TACHES.CODE_APPEL_BORNE( TIMED_ENTRY );								--| tasking E3
```

### `CODE_ENTRY_CALL`, entrée d'une famille

**Ancre**

```ada
  is			---------------
    NAME_ID	: TREE	:= D( AS_NAME, ENTRY_CALL );
  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  NAME_ID.TY = DN_INDEXED  then									--| tasking E3 : entree d'une famille
      NAME_ID := D( AS_NAME, NAME_ID );
    end if;
```

### `CODE_DELAY`

**Ancre**

```ada
  procedure		CODE_DELAY		( ADA_DELAY :TREE )
  is			----------
  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  TACHES.DELAI_DEJA_COMPTE( ADA_DELAY )  then							--| tasking E3 : le DELAY d'un select n'est pas
      return;											--| une instruction
    end if;
```


## `expander-utils.adb`

### `NOYAU_PRESENT`, avant `APPEL_NOYAU`

**Ancre**

```ada
  NB_SANS_TEST		: NATURAL	:= 0;								--| d'elaboration (ELABORATION_SANS_TEST)


```

**Bloc à insérer après l'ancre**

```ada
			-------------
  function		  NOYAU_PRESENT					return BOOLEAN
  is			-------------
    TW_SEQ	: SEQ_TYPE	:= LIST( UNITE_COURANTE );
    TW		: TREE;
    DECL		: TREE;
  begin
    while  not IS_EMPTY( TW_SEQ )  loop
      POP( TW_SEQ, TW );
      DECL := D( AS_ALL_DECL, D( TW_COMP_UNIT, TW ) );
      if  DECL.TY = DN_PACKAGE_DECL
	and then  PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, DECL ) ) ) = "TASKING"
      then
        return  TRUE;
      end if;
    end loop;
    return  FALSE;

  end	  NOYAU_PRESENT;
	-------------


```


## `expander.adb`

### `CODI`, avant la déclaration de `APPEL_NOYAU`

**Ancre**

```ada
    procedure TROU ( SITE :STRING; NOEUD :TREE := TREE_VOID );

    UNITE_COURANTE			: TREE		:= TREE_VOID;					--| tasking E1 : l'unite de compilation en cours d'expansion
```

**Bloc à insérer après l'ancre**

```ada
    function  NOYAU_PRESENT					return BOOLEAN;				--| tasking E3 : TASKING est dans la fermeture de l'unite
```

### spécification du paquetage `TACHES`

**Ancre**

```ada
    function  DANS_UN_ACCEPT						return BOOLEAN;
    procedure CODE_RETURN_D_ACCEPT;

```

**Bloc à remplacer**

```ada
    procedure CODE_ATTRIBUT		( ATTRIBUTE :TREE );						--| 'CALLABLE, 'TERMINATED, 'COUNT
```

**Bloc à insérer à la place**

```ada
    procedure CODE_ATTRIBUT		( ATTRIBUTE :TREE );						--| 'CALLABLE, 'TERMINATED, 'COUNT, 'STORAGE_SIZE
    function  EST_ATTRIBUT_TACHE	( ATTRIBUTE :TREE )		return BOOLEAN;			--| un de ceux-la

				--| lot E3
    procedure CODE_APPEL_BORNE	( STM :TREE );							--| appel conditionnel ou temporise
    procedure CODE_SELECTIVE_WAIT	( SELECTIVE_WAIT :TREE );
    function  DELAI_DEJA_COMPTE	( ADA_DELAY :TREE )		return BOOLEAN;			--| DELAY d'un select, pas une instruction
    procedure CODE_ABORT		( ADA_ABORT :TREE );
    procedure CODE_CLAUSE_DE_LONGUEUR	( NAMED_REP :TREE );						--| for T'STORAGE_SIZE use E;
    procedure CODE_PRAGMA		( ADA_PRAGMA :TREE );						--| PRIORITY du programme principal
```

