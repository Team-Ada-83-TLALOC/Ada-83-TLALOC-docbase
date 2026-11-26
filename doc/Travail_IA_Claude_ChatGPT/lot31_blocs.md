# Lot 31 — composant record dynamique contraint dans un record (CHAMPS_REGULIERS, formes contraintes)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).

Six fichiers de `src/expander/` : `expander-declarations-types_decls.adb`, `expander-declarations.adb`,
`expander-expressions.adb`, `expander-instructions.adb`, `expander-utils.adb`, `expander.adb`. Le runtime ne change
pas. Le patch `lot31.patch` s'applique sur l'état du lot 30 (`patch -p1`). Témoins : `recdyn1`, `recdyn2`, `recdyn3`.
Note : `conception_records_discriminants.md`, section « Lot 31 ».

**Portée.** Composant de sous-type record dynamique **contraint** :
- par un discriminant de l'englobant (`B : T_REC (A)`) ;
- ou par une contrainte fixe (`C1 : CONS (1)`).

Le lot va plus loin que la note : il couvre aussi l'égalité, les agrégats et l'affectation contrôlée, car
l'infrastructure existait (lots 24, 27, 28). Restent pour le lot suivant :
- le composant **mutable** (`C : REC`, 6 tests) ;
- le composant tableau de taille non statique sans discriminant (c43204e) ;
- un tableau de records dynamiques comme composant dynamique (c52008b).

**1. Disposition.** Dans la partie statique, un descripteur `OFS | TAILLE` (8 octets, aligné sur 4). L'objet
composant, auto-relatif, est dans la zone dynamique à `objet + OFS`, aligné sur 8. L'englobant devient dynamique
(`EST_RECORD_DYNAMIQUE`).

**2. Taille, avant l'allocation.** `CODE_INIT_DESCRIPTEURS` (procédure locale `UN_RECORD`) fabrique une partie
statique temporaire du composant dans le cadre. Il y pose les discriminants de la contrainte, l'englobant restant
l'objet courant, avec contrôle de gamme. Il s'appelle récursivement, puis écrit `OFS` et `TAILLE` dans le
descripteur.

**3. Pose en place, après l'allocation.** `CODE_POSER_COMPOSANTS_RECORDS` pose chaque composant à `objet + OFS` :
discriminants (réévalués sans effet de bord), descripteurs, `__MUTABLE = 0`, puis récursion. Elle est appelée par
`CODE_OBJET_DYNAMIQUE`, par `COMPILE_RECORD_VAR` (objet contraint sans valeur initiale) et après la remise à jour
des descripteurs d'un agrégat.

**4. Accès.** Dans `CODE_SELECTED`, l'adresse du composant devient `@descripteur + [OFS] − offset`
(`DESC_REC_VERS_OBJET`). `R.B.X`, les paramètres, `'CONSTRAINED` et les tableaux d'englobants suivent les chemins
existants.

**5. Contrôle des contraintes fixes.** Une contrainte fixe est contrôlée à l'élaboration du type englobant, par un
objet d'essai (LRM 3.7.2 : compatibilité des composants dépendants).

**6. Valeurs implicites, égalité, agrégats, affectation.**
- Valeurs implicites : défaut du composant par affectation, sinon ses propres valeurs implicites.
- Égalité : récursive, par cellules (lot 28).
- Agrégats : chaque composant reçoit sa valeur comme par affectation, avec contrôle des discriminants.
- `R.B := X` : `CODE_COPIE_RECORD_DYNAMIQUE`. Avant ce lot, une destination sélectée de type record dynamique
  ne copiait que la partie statique.

**7. Défauts voisins corrigés en chemin.**
- `TYPE N IS NEW R (C)`, y compris d'un record statique : le patron de `N` s'aliasait sur lui-même (symboles
  introuvables, témoin `recdyn2`). `RACINE_DERIVEE` remonte `SM_DERIVED`, et les champs cachés de l'option B ont
  désormais un alias.
- `DESTINATION_SELECTED` prend la vue complète : un composant de type privé retombait dans le chemin scalaire.
- Un actuel sélecté de sous-type record dynamique contraint prend le `use__info` de la base, remède annoncé par
  le TROU `SELARG`.

**Résultats.** T1m **769** (+4 : c43103a, c48008a, plus c34006f, c64106c), T2 **772** (mêmes gains), 0 perdu ; TROU 130 → 120 ; point fixe T2 = T3 ; T2 fait 8,49 Mo (+79 Ko, code source seul : les mêmes sources compilées par le compilateur du lot 30 donnent un exécutable de même taille) ; tous les témoins passent. Les autres tests visés avancent jusqu'à d'autres défauts, recensés dans la passation (section 7).



## `expander-declarations-types_decls.adb`

### CODE_RECORD_DECL, INSERER_COMP_LIST : le composant record dynamique garde la disposition statique

**Ancre**

```ada
		PUT_LINE( COMP_TYPE_STR & ".use__info" );
	        end if;

```

**Bloc à remplacer**

```ada
	        if  STATIC_TYPE_SIZE_BITS( COMP_TYPE ) = 0  and then  not CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
```

**Bloc à insérer à la place**

```ada
	        if  STATIC_TYPE_SIZE_BITS( COMP_TYPE ) = 0  and then  not CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )
		  and then  not CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( COMP_ID )					--| lot 31 : descripteur OFS | TAILLE
		then
```

### CODE_RECORD_DECL, CHAMPS_REGULIERS : descripteur OFS | TAILLE

**Ancre**

```ada
		STATIC_SIZE := ( ( STATIC_SIZE + 31 ) / 32 ) * 32
			   + CODI.DESC_TAILLE * CODI.STORAGE_UNIT;

```

**Bloc à insérer après l'ancre**

```ada
	        elsif  IS_STATIC  and then  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( COMP_ID )  then
		--| Lot 31 : composant record dynamique contraint -- descripteur OFS | TAILLE
		--| (aligne sur 4) ; l'objet composant est dans la zone dynamique.
		PUT_LINE( "STATOFS " & COMP_ID_STR & ',' & INTEGER'IMAGE( CODI.DESC_REC ) & ", 4" );
		STATIC_SIZE := ( ( STATIC_SIZE + 31 ) / 32 ) * 32
			   + CODI.DESC_REC * CODI.STORAGE_UNIT;

```

### Fin de CODE_RECORD_DECL : contrôle des contraintes fixes (CONTROLER_COMPOSANTS_RECORDS)

**Ancre**

```ada

    PUT_LINE( "end namespace" );

```

**Bloc à insérer après l'ancre**

```ada
			-------------------------------
			CONTROLER_COMPOSANTS_RECORDS:
    declare
	--| Lot 31 (LRM 3.7, 3.7.2) : un composant record dynamique a contrainte FIXE (C : T (1),
	--| sans discriminant englobant) a sa contrainte elaboree avec le type : sa compatibilite
	--| (bornes des composants dependants dans leurs sous-types d'indice) est controlee ICI,
	--| en fabriquant un objet composant d'essai (CONSTRAINT_ERROR a l'elaboration du type).
		-----------
      procedure	CTL_LISTE	( CL :TREE )
      is		-----------
	DECL_S	: SEQ_TYPE;
	DECL	: TREE;
	ID_S	: SEQ_TYPE;
	ID	: TREE;
	VP	: TREE;
	VAR_S	: SEQ_TYPE;
	VAR_E	: TREE;

		------
	function	FIXE	( C :TREE )	return BOOLEAN
	is		------
	  EXP_S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
	  EXP	: TREE;
	begin
	  while  not IS_EMPTY( EXP_S )  loop
	    POP( EXP_S, EXP );
	    if  CODI.CONTIENT_DISCRIMINANT( EXP )  then
	      return  FALSE;
	    end if;
	  end loop;
	  return  TRUE;
	end	FIXE;
		----
      begin
	if  CL = TREE_VOID  or else  CL = TREE_NIL  then
	  return;
	end if;
	DECL_S := LIST( D( AS_DECL_S, CL ) );
	while  not IS_EMPTY( DECL_S )  loop
	  POP( DECL_S, DECL );
	  if  DECL.TY /= DN_NULL_COMP_DECL  then
	    ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	    while  not IS_EMPTY( ID_S )  loop
	      POP( ID_S, ID );
	      if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )
		and then  FIXE( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) )
	      then
		DECLARATIONS.CODE_OBJET_DYNAMIQUE( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ),
					   LIST( D( SM_NORMALIZED_DSCRMT_S, CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) ) ),
					   SUR_LE_TAS => FALSE );
		PUT_LINE( tab & "DROP" );
	      end if;
	    end loop;
	  end if;
	end loop;
	VP := D( AS_VARIANT_PART, CL );
	if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	  VAR_S := LIST( D( AS_VARIANT_S, VP ) );
	  while  not IS_EMPTY( VAR_S )  loop
	    POP( VAR_S, VAR_E );
	    if  VAR_E.TY = DN_VARIANT  then
	      CTL_LISTE( D( AS_COMP_LIST, VAR_E ) );
	    end if;
	  end loop;
	end if;
      end	CTL_LISTE;
		---------
    begin
      if  EST_DYNAMIQUE  then
	CTL_LISTE( D( SM_COMP_LIST, TYPE_SPEC ) );
      end if;
    end			CONTROLER_COMPOSANTS_RECORDS;
			----------------------------

```

### Nouvelle fonction RACINE_DERIVEE (après ROOT_RECORD)

**Ancre**

```ada
    return R;
  end ROOT_RECORD;

```

**Bloc à insérer après l'ancre**

```ada
		-------------
  function	RACINE_DERIVEE	( NOM, T : TREE )	return TREE
  is		-------------
	--| Lot 31 : TYPE N IS NEW R (C) -- la base de la vue contrainte est le record DERIVE
	--| anonyme, dont le nom source est N lui-meme et qui n'a pas de disposition propre
	--| (alias de N sur N : symboles introuvables, derrec1).  Remonter SM_DERIVED jusqu'au
	--| record qui porte la disposition (representation identique, LRM 3.4).
    R	: TREE	:= ROOT_RECORD( T );
  begin
    while  R.TY = DN_RECORD  and then  D( XD_SOURCE_NAME, R ) = NOM
      and then  D( SM_DERIVED, R ) /= TREE_VOID
    loop
      R := ROOT_RECORD( D( SM_DERIVED, R ) );
    end loop;
    return  R;
  end	RACINE_DERIVEE;
	--------------

```

### CODE_CONSTRAINED_RECORD_DECL : base par RACINE_DERIVEE

**Ancre**

```ada
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );


```

**Bloc à remplacer**

```ada
    BASE_REC	: TREE		:= ROOT_RECORD( TYPE_SPEC );
```

**Bloc à insérer à la place**

```ada
    BASE_REC	: TREE		:= RACINE_DERIVEE( TYPE_NAME, TYPE_SPEC );				--| lot 31
```

### CODE_CONSTRAINED_RECORD_DECL : alias de __TAILLE et __MUTABLE

**Ancre**

```ada

  -- Composants ordinaires et variants du record racine.
  EMIT_COMP_LIST_ALIASES( D( SM_COMP_LIST, BASE_REC ) );
```

**Bloc à remplacer**

```ada

  -- LRM 3.7.2 : contrainte evaluee UNE fois, controlee, rangee (<vue>.__D_x)
  if  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  and then  D( XD_SOURCE_NAME, TYPE_SPEC ) = TYPE_NAME  then
```

**Bloc à insérer à la place**

```ada
  if  CODI.EST_RECORD_DYNAMIQUE( BASE_REC )  then						--| lot 31 : champs caches de l'option B
    EMIT_ALIAS( "__TAILLE" );								--| (TYPE N IS NEW R (C) d'un record dynamique)
    EMIT_ALIAS( "__MUTABLE" );
  end if;

  -- LRM 3.7.2 : contrainte evaluee UNE fois, controlee, rangee (<vue>.__D_x)
  if  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  and then  D( XD_SOURCE_NAME, TYPE_SPEC ) = TYPE_NAME  then
```


## `expander-declarations.adb`

### COMPILE_RECORD_VAR : composants records posés après l'allocation

**Ancre**

```ada
	    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & VC_STR & "__dat" );			-- @SRC
	    PUT_LINE( tab & "BLKMOV" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );			-- l'objet est desormais le bloc
```

**Bloc à insérer après l'ancre**

```ada
	    if  A_COMPOSANTS_RECORDS( BASE_REC )  then						--| lot 31 : composants records poses en place
	      CODE_POSER_COMPOSANTS_RECORDS( BASE_REC, LVL, VC_STR & "_disp" );
	    end if;
```

### Nouvelles BASE_RECORD et POSER_DISCRIMINANTS_COMPOSANT (avant CODE_INIT_DESCRIPTEURS)

**Ancre**

```ada
	--------------------


```

**Bloc à insérer après l'ancre**

```ada
			-----------
  function		BASE_RECORD		( T :TREE )			return TREE
  is			-----------
	--| Lot 31 : vue complete du record de base (contraintes depouillees)
    R			: TREE		:= CODI.FULL_TYPE_VIEW( T );
  begin
    while  R.TY = DN_CONSTRAINED_RECORD  loop
      R := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, R ) );
    end loop;
    return  R;
  end	BASE_RECORD;
	-----------


			-----------------------------
  procedure		POSER_DISCRIMINANTS_COMPOSANT	( COMP_TYPE :TREE; OBJ_VAR :STRING; CONTROLER :BOOLEAN )
  is			-----------------------------
	--| Lot 31 : discriminants de la contrainte COMP_TYPE (record contraint) ecrits dans
	--| l'objet dont l'adresse est dans la cellule OBJ_VAR du cadre courant.  Valeur
	--| elaboree, ou expression (un discriminant englobant se lit dans l'objet courant) ;
	--| CONTROLER : gamme du sous-type du discriminant (LRM 3.7.2).
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    C_BASE		: TREE		:= BASE_RECORD( COMP_TYPE );
    EXPS		: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_DSCRMT_S, COMP_TYPE ) );
    DECL_S		: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, C_BASE ) );
    DECL		: TREE;
    ID_S		: SEQ_TYPE;
    DISCR_ID		: TREE;
    EXP			: TREE;
  begin
    while  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
      while  not IS_EMPTY( ID_S )  loop
	POP( ID_S, DISCR_ID );
	if  IS_EMPTY( EXPS )  then
	  CODI.TROU( "POSER_DISCRIMINANTS_COMPOSANT : contrainte incomplete", COMP_TYPE );
	end if;
	POP( EXPS, EXP );
	EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( COMP_TYPE, TREE_VOID, DISCR_ID, EXP );
	if  CONTROLER  and then  CODI.CHECKS_ENABLED  and then  EXP.TY /= DN_NUMERIC_LITERAL  then
	  EXPRESSIONS.CODE_RANGE_CHECK( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DISCR_ID ) ) );
	end if;
	PUT( tab & "SI" & CODI.OPER_SIZ_CHAR( D( SM_OBJ_TYPE, DISCR_ID ) ) & tab & LVL_STR & ", " & OBJ_VAR & ", " );
	REGIONS_PATH( DISCR_ID );
	PUT_LINE( PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
      end loop;
    end loop;
  end	POSER_DISCRIMINANTS_COMPOSANT;
	-----------------------------


```

### CODE_INIT_DESCRIPTEURS : nouvelle procédure locale UN_RECORD (après UN_COMPOSANT)

**Ancre**

```ada
    end	UN_COMPOSANT;
	------------

```

**Bloc à insérer après l'ancre**

```ada
		---------
    procedure	UN_RECORD	( COMP_ID :TREE )
    is		---------
	-- Lot 31 : composant record dynamique CONTRAINT.  Sa taille demande ses
	-- discriminants et ses descripteurs : partie statique TEMPORAIRE du composant
	-- dans le cadre, discriminants de la contrainte (l'objet englobant reste l'objet
	-- courant), descripteurs par recursion ; puis OFS (deplacement courant) et TAILLE
	-- (__TAILLE du composant) dans le descripteur de l'englobant.  L'objet composant
	-- est pose EN PLACE apres l'allocation (CODE_POSER_COMPOSANTS_RECORDS).
      COMP_TYPE		: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
      C_BASE		: TREE		:= BASE_RECORD( COMP_TYPE );
      C_NAME		: TREE		:= D( XD_SOURCE_NAME, C_BASE );
      TMP		:constant STRING	:= "__CRD" & NEW_LABEL;
      SAUVE_NOM		:constant STRING	:= CODI.REC_COURANT_NOM( 1 .. CODI.REC_COURANT_LEN );
      SAUVE_LVL		: LEVEL_NUM	:= CODI.REC_COURANT_LVL;
    begin
      PUT( "VAR " & TMP & "__dat, " );
      REGIONS_PATH( C_NAME );
      PUT_LINE( TYPE_INFO_STR( C_BASE ) & ".size" );
      PUT_LINE( "VAR " & TMP & "_disp, Q" );
      PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & TMP & "__dat" );
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & TMP & "_disp" );
      POSER_DISCRIMINANTS_COMPOSANT( COMP_TYPE, TMP & "_disp", CONTROLER => TRUE );
      CODE_INIT_DESCRIPTEURS( C_BASE, CODI.CUR_LEVEL, TMP & "_disp", BORNER );
      CODI.POSER_REC_COURANT( SAUVE_LVL, SAUVE_NOM );						--| la recursion a ote l'objet courant

      PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );					--| OFS = deplacement courant
      DANS_OBJET( COMP_ID, CODI.DESC_REC_OFS );
      PUT( tab & "LID" & tab & LVL_STR & ", " & TMP & "_disp, " );					--| TAILLE = __TAILLE du composant
      REGIONS_PATH( C_NAME );
      PUT_LINE( TYPE_INFO_STR( C_BASE ) & ".__TAILLE" );
      PUT_LINE( tab & "DUP" );
      DANS_OBJET( COMP_ID, CODI.DESC_REC_TAILLE );
      PUT_LINE( tab & "LI" & tab & "7" );							--| deplacement courant += aligne8( TAILLE )
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "LI" & tab & "-8" );
      PUT_LINE( tab & "ET" );
      PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & OFS_VAR );
    end	UN_RECORD;
	---------

```

### CODE_INIT_DESCRIPTEURS, PARCOURIR : composant record

**Ancre**

```ada
	  POP( ID_S, ID );
	  if  CODI.EST_COMPOSANT_DYNAMIQUE( ID )  then
	    UN_COMPOSANT( ID );
```

**Bloc à insérer après l'ancre**

```ada
	  elsif  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )  then				--| lot 31
	    UN_RECORD( ID );
```

### Nouvelles A_COMPOSANTS_RECORDS et CODE_POSER_COMPOSANTS_RECORDS (après CODE_INIT_DESCRIPTEURS)

**Ancre**

```ada
	----------------------


```

**Bloc à insérer après l'ancre**

```ada
			--------------------
  function		A_COMPOSANTS_RECORDS	( REC_TYPE :TREE )	return BOOLEAN
  is			--------------------
	--| Lot 31 : le record (variantes comprises) a un composant record dynamique contraint
			-----------
    function		DANS_LISTE	( CL :TREE )	return BOOLEAN
    is			-----------
      DECL_S	: SEQ_TYPE;
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID		: TREE;
      VP		: TREE;
      VAR_S	: SEQ_TYPE;
      VAR_E	: TREE;
    begin
      if  CL = TREE_VOID  or else  CL = TREE_NIL  then
	return  FALSE;
      end if;
      DECL_S := LIST( D( AS_DECL_S, CL ) );
      while  not IS_EMPTY( DECL_S )  loop
	POP( DECL_S, DECL );
	if  DECL.TY /= DN_NULL_COMP_DECL  then
	  ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  while  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
	    if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )  then
	      return  TRUE;
	    end if;
	  end loop;
	end if;
      end loop;
      VP := D( AS_VARIANT_PART, CL );
      if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	VAR_S := LIST( D( AS_VARIANT_S, VP ) );
	while  not IS_EMPTY( VAR_S )  loop
	  POP( VAR_S, VAR_E );
	  if  VAR_E.TY = DN_VARIANT  and then  DANS_LISTE( D( AS_COMP_LIST, VAR_E ) )  then
	    return  TRUE;
	  end if;
	end loop;
      end if;
      return  FALSE;
    end	DANS_LISTE;
	-----------
  begin
    return  DANS_LISTE( D( SM_COMP_LIST, BASE_RECORD( REC_TYPE ) ) );
  end	A_COMPOSANTS_RECORDS;
	--------------------


			-----------------------------
  procedure		CODE_POSER_COMPOSANTS_RECORDS	( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING )
  is			-----------------------------
	-- Lot 31.  L'objet (adresse dans OBJ_VAR, niveau OBJ_LVL) est alloue, sa partie
	-- statique et ses descripteurs sont poses.  Chaque composant record dynamique
	-- contraint (variantes comprises, disposition additive) est pose EN PLACE a
	-- objet + OFS : discriminants de la contrainte (reevalues sans effet de bord :
	-- discriminant englobant, LRM 3.7.1, ou valeur elaboree au type), descripteurs,
	-- __MUTABLE = 0, puis ses propres composants records (recursion).
    BASE_REC		: TREE		:= BASE_RECORD( REC_TYPE );
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    OBJ_LVL_STR		:constant STRING	:= IMAGE( OBJ_LVL );

		---------
    procedure	UN_RECORD	( COMP_ID :TREE )
    is		---------
      COMP_TYPE		: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
      C_BASE		: TREE		:= BASE_RECORD( COMP_TYPE );
      CELL		:constant STRING	:= "__CRP" & NEW_LABEL;
    begin
      PUT_LINE( "VAR " & CELL & ", Q" );
      PUT( tab & "LIVA" & tab & OBJ_LVL_STR & ", " & OBJ_VAR & ", " );				--| @descripteur
      REGIONS_PATH( COMP_ID );
      PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) );
      CODI.DESC_REC_VERS_OBJET( COMP_ID );							--| @objet composant
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CELL );
      CODI.POSER_REC_COURANT( OBJ_LVL, OBJ_VAR );						--| discriminant englobant : dans l'objet
      POSER_DISCRIMINANTS_COMPOSANT( COMP_TYPE, CELL, CONTROLER => FALSE );			--| controles faits au calcul de taille
      CODI.OTER_REC_COURANT;
      CODE_INIT_DESCRIPTEURS( C_BASE, CODI.CUR_LEVEL, CELL );
      PUT_LINE( tab & "LI" & tab & "0" );							--| composant CONTRAINT
      PUT( tab & "SID" & tab & LVL_STR & ", " & CELL & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, C_BASE ) );
      PUT_LINE( TYPE_INFO_STR( C_BASE ) & ".__MUTABLE" );
      if  A_COMPOSANTS_RECORDS( C_BASE )  then
	CODE_POSER_COMPOSANTS_RECORDS( C_BASE, CODI.CUR_LEVEL, CELL );
      end if;
    end	UN_RECORD;
	---------

		-----------
    procedure	PARCOURIR	( CL :TREE )
    is		-----------
      DECL_S	: SEQ_TYPE;
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID		: TREE;
      VP		: TREE;
      VAR_S	: SEQ_TYPE;
      VAR_E	: TREE;
    begin
      if  CL = TREE_VOID  or else  CL = TREE_NIL  then
	return;
      end if;
      DECL_S := LIST( D( AS_DECL_S, CL ) );
      while  not IS_EMPTY( DECL_S )  loop
	POP( DECL_S, DECL );
	if  DECL.TY /= DN_NULL_COMP_DECL  then
	  ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  while  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
	    if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )  then
	      UN_RECORD( ID );
	    end if;
	  end loop;
	end if;
      end loop;
      VP := D( AS_VARIANT_PART, CL );
      if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	VAR_S := LIST( D( AS_VARIANT_S, VP ) );
	while  not IS_EMPTY( VAR_S )  loop
	  POP( VAR_S, VAR_E );
	  if  VAR_E.TY = DN_VARIANT  then
	    PARCOURIR( D( AS_COMP_LIST, VAR_E ) );
	  end if;
	end loop;
      end if;
    end	PARCOURIR;
	---------

  begin
    PARCOURIR( D( SM_COMP_LIST, BASE_REC ) );
  end	CODE_POSER_COMPOSANTS_RECORDS;
	----------------------


```

### CODE_OBJET_DYNAMIQUE : composants records posés après l'allocation

**Ancre**

```ada
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & TMP & "__dat" );				-- @SRC
    PUT_LINE( tab & "BLKMOV" );

```

**Bloc à insérer après l'ancre**

```ada
    if  A_COMPOSANTS_RECORDS( BASE_REC )  then							--| lot 31 : composants records poses en place
      PUT_LINE( "VAR " & TMP & "_obj, Q" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & TMP & "_obj" );
      CODE_POSER_COMPOSANTS_RECORDS( BASE_REC, CODI.CUR_LEVEL, TMP & "_obj" );
    end if;

```

### CODE_INIT_IMPLICITE, INIT_UN : composant record dynamique

**Ancre**

```ada
      COMP_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
      C_TYPE	: TREE		:= FULL_TYPE_VIEW( COMP_TYPE );
    begin
```

**Bloc à remplacer**

```ada
      if  FIELD_INIT /= TREE_VOID  and then  EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
        ADR_COMPOSANT( COMP_STR );								--| @descripteur dans l'objet
        EXPRESSIONS.CODE_VALEUR_COMPOSANT_DYNAMIQUE( COMP_ID, FIELD_INIT );

```

**Bloc à insérer à la place**

```ada
      if  EST_COMPOSANT_RECORD_DYNAMIQUE( COMP_ID )  then						--| lot 31 : objet composant deja pose
	if  FIELD_INIT /= TREE_VOID  then							--| (discriminants, descripteurs) a
	  ADR_COMPOSANT( COMP_STR );								--| objet + OFS : valeur par defaut comme
	  DESC_REC_VERS_OBJET( COMP_ID );							--| par affectation, sinon ses propres
	  if  FIELD_INIT.TY = DN_AGGREGATE  then						--| valeurs implicites
	    EXPRESSIONS.CODE_AGGREGATE( FIELD_INIT, COMP_TYPE );
	  else
	    EXPRESSIONS.CODE_COPIE_RECORD_DYNAMIQUE( FIELD_INIT, COMP_TYPE );
	  end if;
	elsif  A_INIT_IMPLICITE( BASE_RECORD( C_TYPE ) )  then
	  declare
	    C_OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	  begin
	    PUT_LINE( "VAR " & C_OBJ & ", Q" );
	    ADR_COMPOSANT( COMP_STR );
	    DESC_REC_VERS_OBJET( COMP_ID );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_OBJ );
	    CODE_INIT_IMPLICITE( C_TYPE, C_OBJ );
	  end;
	end if;

      elsif  FIELD_INIT /= TREE_VOID  and then  EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
        ADR_COMPOSANT( COMP_STR );								--| @descripteur dans l'objet
        EXPRESSIONS.CODE_VALEUR_COMPOSANT_DYNAMIQUE( COMP_ID, FIELD_INIT );

```


## `expander-expressions.adb`

### CODE_SELECTED : @descripteur vers @objet composant

**Ancre**

```ada

	end if;

```

**Bloc à insérer après l'ancre**

```ada
	if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( DESIGNATOR_DEFN )  then				--| lot 31 : @descripteur -> @objet composant
	  CODI.DESC_REC_VERS_OBJET( DESIGNATOR_DEFN );
	end if;

```

### CODE_RECORD_EQUALITY, CMP_CHAMP : composant record (récursion)

**Ancre**

```ada
	    PUT_LINE( tab & "ADD" );
	    PUT_LINE( tab & "BLKCMP" );

```

**Bloc à insérer après l'ancre**

```ada
	  elsif  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( COMP_ID )  then				--| lot 31 : composant record dynamique --
	    declare									--| egalite de records (recursion), operandes
	      CA	:constant STRING	:= "__EQC" & NEW_LABEL;				--| a objet + OFS (cellules)
	      CB	:constant STRING	:= "__EQD" & NEW_LABEL;
	    begin
	      PUT_LINE( "VAR " & CA & ", Q" );
	      PUT_LINE( "VAR " & CB & ", Q" );
	      PUT_LINE( tab & "LA  " & LVL & ", " & A_VAR );
	      PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );  NEW_LINE;
	      CODI.DESC_REC_VERS_OBJET( COMP_ID );
	      PUT_LINE( tab & "SA  " & LVL & ", " & CA );
	      PUT_LINE( tab & "LA  " & LVL & ", " & B_VAR );
	      PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );  NEW_LINE;
	      CODI.DESC_REC_VERS_OBJET( COMP_ID );
	      PUT_LINE( tab & "SA  " & LVL & ", " & CB );
	      CODE_RECORD_EQUALITY( """=""", TREE_VOID, TREE_NIL, F_TYPE, CA, CB );			-- 0/1
	    end;

```

### CODE_AGGREGATE, EMIT_ONE_COMPONENT : composant record

**Ancre**

```ada
	    return;
	  end if;

```

**Bloc à insérer après l'ancre**

```ada
	  if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( COMP_ID )  then					--| lot 31 : objet composant a objet + OFS,
	    PUT_LINE( tab & "DUP" );								--| deja pose (discriminants, descripteurs) ;
	    PUT( tab & "LVA" & tab & ", " );							--| valeur comme par affectation (controle
	    CODI.REGIONS_PATH( TYPE_NAME );							--| des discriminants)
	    PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );
	    CODI.DESC_REC_VERS_OBJET( COMP_ID );
	    if  COMP_EXP.TY = DN_AGGREGATE  then
	      CODE_AGGREGATE( COMP_EXP, COMP_TYPE );
	    else
	      CODE_COPIE_RECORD_DYNAMIQUE( COMP_EXP, COMP_TYPE );
	    end if;
	    return;
	  end if;

```

### CODE_AGGREGATE : composants records reposés après les descripteurs

**Ancre**

```ada
	  end;

	  if  EST_DYN  then									--| option B : les discriminants ont pu
```

**Bloc à remplacer**

```ada
	    DECLARATIONS.CODE_INIT_DESCRIPTEURS( EFFECTIVE_TYPE, CODI.CUR_LEVEL, REC_VAR );	--| CHANGER (destination mutable) : les
	  end if;										--| descripteurs suivent

				-- 2. Comp_list racine puis variante active, recursivement.
```

**Bloc à insérer à la place**

```ada
	    DECLARATIONS.CODE_INIT_DESCRIPTEURS( EFFECTIVE_TYPE, CODI.CUR_LEVEL, REC_VAR );
	    if  DECLARATIONS.A_COMPOSANTS_RECORDS( EFFECTIVE_TYPE )  then				--| lot 31 : composants records reposes
	      DECLARATIONS.CODE_POSER_COMPOSANTS_RECORDS( EFFECTIVE_TYPE, CODI.CUR_LEVEL, REC_VAR );
	    end if;	--| CHANGER (destination mutable) : les
	  end if;										--| descripteurs suivent

				-- 2. Comp_list racine puis variante active, recursivement.
```


## `expander-instructions.adb`

### CODE_PROCEDURE_CALL : actuel sélecté de sous-type record dynamique contraint

**Ancre**

```ada
	    ACT_TYPE := D( SM_TYPE_SPEC, ACT_TYPE );
	  end loop;

```

**Bloc à insérer après l'ancre**

```ada
	  while  ACT_TYPE.TY = DN_CONSTRAINED_RECORD							--| lot 31 : remede annonce ci-dessous --
	    and then  CODI.EST_RECORD_DYNAMIQUE( ACT_TYPE )						--| use__info de la BASE dans le doublet
	  loop											--| (composant record dynamique contraint)
	    ACT_TYPE := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, ACT_TYPE ) );
	  end loop;

```

### CODE_ASSIGN, DESTINATION_SELECTED : vue complète

**Ancre**

```ada
			--------------------
			DESTINATION_SELECTED:
        declare
```

**Bloc à remplacer**

```ada
	DST_TYPE : TREE := D( SM_EXP_TYPE, DST_NAME );
        begin
	if  DST_TYPE.TY = DN_CONSTRAINED_RECORD  then						-- pilier 3.7 : vue contrainte -> base
	  DST_TYPE := D( SM_BASE_TYPE, DST_TYPE );
```

**Bloc à insérer à la place**

```ada
	DST_TYPE : TREE := CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, DST_NAME ) );				--| lot 31 : vue complete (composant de type
												--| prive, c61010a : retombait au scalaire)
        begin
	if  DST_TYPE.TY = DN_CONSTRAINED_RECORD  then						-- pilier 3.7 : vue contrainte -> base
	  DST_TYPE := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, DST_TYPE ) );
```

### CODE_ASSIGN, DESTINATION_SELECTED : composant record dynamique

**Ancre**

```ada
	  if  SRC_EXP.TY = DN_AGGREGATE  then
	    EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, DST_TYPE );

```

**Bloc à remplacer**

```ada
	  else
	    PUT( tab & "LI" & tab );
	    CODI.REGIONS_PATH( D( XD_SOURCE_NAME, DST_TYPE ) );
```

**Bloc à insérer à la place**

```ada
	  elsif  CODI.EST_RECORD_DYNAMIQUE( DST_TYPE )  then					--| lot 31 : composant record dynamique --
	    EXPRESSIONS.CODE_COPIE_RECORD_DYNAMIQUE( SRC_EXP, DST_TYPE );			--| __TAILLE de la source, discriminants

	  else
	    PUT( tab & "LI" & tab );
	    CODI.REGIONS_PATH( D( XD_SOURCE_NAME, DST_TYPE ) );
```


## `expander-utils.adb`

### Nouvelle fonction EST_COMPOSANT_RECORD_DYNAMIQUE (après EST_COMPOSANT_DYNAMIQUE)

**Ancre**

```ada
	-----------------------


```

**Bloc à insérer après l'ancre**

```ada
		--^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^--
  function	  EST_COMPOSANT_RECORD_DYNAMIQUE	( COMP_ID :TREE )	return BOOLEAN
  is		--------------------------------
	-- Lot 31 : composant dont le sous-type est un record DYNAMIQUE (option B) CONTRAINT
	-- (C : T (D), C : T (1)) : descripteur OFS | TAILLE dans la partie statique de
	-- l'englobant, objet composant auto-relatif a objet + OFS (zone dynamique).
	-- Le composant NON contraint (mutable) n'est pas couvert (CHAMPS_REGULIERS).
    T		: TREE;
  begin
    if  COMP_ID.TY /= DN_COMPONENT_ID  then
      return  FALSE;
    end if;
    T := FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
    return  T.TY = DN_CONSTRAINED_RECORD  and then  EST_RECORD_DYNAMIQUE( T );

  end	EST_COMPOSANT_RECORD_DYNAMIQUE;
	------------------------------


```

### EST_RECORD_DYNAMIQUE : composant record

**Ancre**

```ada
	ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	while  not IS_EMPTY( ID_S )  loop
	  POP( ID_S, ID );
```

**Bloc à remplacer**

```ada
	  if  EST_COMPOSANT_DYNAMIQUE( ID )  then
```

**Bloc à insérer à la place**

```ada
	  if  EST_COMPOSANT_DYNAMIQUE( ID )  or else  EST_COMPOSANT_RECORD_DYNAMIQUE( ID )  then
```

### Nouvelle procédure DESC_REC_VERS_OBJET (après DESC_VERS_DONNEES)

**Ancre**

```ada
	-----------------


```

**Bloc à remplacer**

```ada
		--^^^^^^^^^^^^^^^^^^^^^^^--
  function	  EST_SELECTION_DYNAMIQUE	( NAME :TREE )	return BOOLEAN
  is		---------------------------
```

**Bloc à insérer à la place**

```ada
		--^^^^^^^^^^^^^^^^^^^--
  procedure	  DESC_REC_VERS_OBJET	( COMP_ID :TREE )
  is		---------------------
	-- Lot 31 : @desc = objet + COMP ; objet composant = objet + [@desc + OFS]
	--        = @desc + [@desc + OFS] - COMP
  begin
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( DESC_REC_OFS ) );
    PUT_LINE( tab & "ADD" );
    PUT( tab & "LI" & tab );
    REGIONS_PATH( COMP_ID );
    PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) );
    PUT_LINE( tab & "SUB" );

  end	DESC_REC_VERS_OBJET;
	-------------------


		--^^^^^^^^^^^^^^^^^^^^^^^--
  function	  EST_SELECTION_DYNAMIQUE	( NAME :TREE )	return BOOLEAN
  is		---------------------------
```


## `expander.adb`

### Spécification d'UTILS : constantes du descripteur de composant record

**Ancre**

```ada
    DESC_FST_1			: constant		:= 8;
    DESC_LST_1			: constant		:= 12;
    DESC_OFS			: constant		:= 16;
```

**Bloc à remplacer**

```ada
    DESC_TAILLE			: constant		:= 20;						--| taille d'un descripteur
```

**Bloc à insérer à la place**

```ada
    DESC_TAILLE			: constant		:= 20;
    DESC_REC_OFS			: constant		:= 0;						--| lot 31 : descripteur d'un composant RECORD
    DESC_REC_TAILLE		: constant		:= 4;						--| dynamique : OFS | TAILLE (objet composant
    DESC_REC			: constant		:= 8;						--| auto-relatif a objet + OFS)						--| taille d'un descripteur
```

### Spécification d'UTILS : EST_COMPOSANT_RECORD_DYNAMIQUE, DESC_REC_VERS_OBJET

**Ancre**

```ada
    function  EST_COMPOSANT_REGULIER	( COMP_ID :TREE )			return BOOLEAN;			--| bornes non statiques elaborees au TYPE (marque)
    function  EST_COMPOSANT_DYNAMIQUE	( COMP_ID :TREE )			return BOOLEAN;			--| composant tableau contraint par un discriminant
    function  EST_RECORD_DYNAMIQUE	( REC_TYPE :TREE )		return BOOLEAN;			--| record (vue quelconque) a composant(s) dynamique(s)
```

**Bloc à insérer après l'ancre**

```ada
    function  EST_COMPOSANT_RECORD_DYNAMIQUE ( COMP_ID :TREE )		return BOOLEAN;			--| lot 31 : composant de sous-type record dynamique CONTRAINT
    procedure DESC_REC_VERS_OBJET	( COMP_ID :TREE );							--| lot 31 : pile : @descripteur -> @objet composant
```

### Spécification de DECLARATIONS : CODE_POSER_COMPOSANTS_RECORDS, A_COMPOSANTS_RECORDS

**Ancre**

```ada
				  MUTABLE :BOOLEAN := FALSE );						--| option B : pile -> @objet neuf (discriminants de
												--| DSCRMT_EXP_S, descripteurs, bloc de __TAILLE
												--| octets ; MUTABLE : bloc de taille MAXIMALE)
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_POSER_COMPOSANTS_RECORDS ( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING );	--| lot 31 : apres allocation, composants records
												--| dynamiques poses en place (objet + OFS)
    function  A_COMPOSANTS_RECORDS	( REC_TYPE :TREE )		return BOOLEAN;				--| lot 31 : record a composant record dynamique
```

