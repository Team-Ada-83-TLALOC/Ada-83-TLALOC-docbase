# Lot 32 — composant record dynamique mutable ; composants FLOAT des records

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).

Quatre fichiers de `src/expander/` : `expander-declarations-types_decls.adb`, `expander-declarations.adb`,
`expander-expressions.adb`, `expander-utils.adb`. Le runtime ne change pas. Le patch `lot32.patch` s'applique sur
l'état du lot 31 (`patch -p1`). Témoin : `recdyn4`.

**1. Composant record dynamique mutable** (`C : REC`, `REC` à discriminants par défaut ; LRM 3.7.1, 3.7.2).
`EST_COMPOSANT_RECORD_DYNAMIQUE` couvre désormais aussi le composant non contraint. Le reste reprend le mécanisme
du lot 31 :
- *taille* : la place réservée est la taille **maximale** (`CODE_TAILLE_MAX`, bornes ramenées). Rien n'est évalué
  ni contrôlé avant l'allocation ;
- *pose en place* : discriminants **par défaut**, évalués une fois par objet et contrôlés, puis descripteurs
  contrôlés (CONSTRAINT_ERROR à la création de l'objet, pas au type, comme l'attend c37215d), et
  `__MUTABLE = 1` dans l'objet composant ;
- *affectation* `R.C := X` et *agrégats* : la destination est mutable, ses discriminants peuvent changer, sans
  contrôle (`CODE_COPIE_RECORD_DYNAMIQUE` lit `__MUTABLE`) ;
- `R.C'CONSTRAINED` : lu dans l'objet composant (FALSE pour un composant mutable, TRUE pour un composant
  contraint). Approximation : le composant d'une constante devrait rendre TRUE ;
- rien n'est contrôlé à l'élaboration du type englobant pour un composant mutable.

**2. Composants FLOAT des records** (défaut préexistant, révélé par c37009a). `FLOAT` et `LONG_FLOAT` sont portés
en double (`LIQ`, `SQ`), mais la disposition d'un record donnait 4 octets à un composant `FLOAT`. Le champ suivant
écrasait donc la moitié haute du double. Avec `C : R := (5, 6.0, TRUE)`, `C.X /= 6.0`. Il n'y avait pas d'effet
visible quand l'octet écrasé valait 0, ce qui est le cas avec 3.5, d'où sa discrétion. `STATIC_TYPE_SIZE_BITS` rend
maintenant 64 pour `FLOAT`, comme `COMP_SIZE_BITS` le fait déjà pour les tableaux. `FLOAT'SIZE` reste 32.

**Hors lot** :
- forme D (c43204e, composants tableau **multidimensionnels** à bornes élaborées au type) : elle relève de la dette
  D6 ;
- c37213d/h et c37215d/h : défaut du frontal, traité au lot 33.

**Résultats.** T1m **774** (+5 : c32114a, c37009a, c45272a visés, plus c34006l, c34007u), T2 **777** (mêmes gains), 0 perdu ; TROU 120 → 113 ; point fixe T2 = T3 ; T2 fait 8,50 Mo (+12 Ko) ; tous les témoins passent.



## `expander-declarations-types_decls.adb`

### STATIC_TYPE_SIZE_BITS : FLOAT sur 8 octets

**Ancre**

```ada
      elsif  TS.TY = DN_ARRAY  then
        return  0;											-- INTENTIONNEL : non contraint -> non statique

```

**Bloc à insérer après l'ancre**

```ada
      elsif  TS.TY = DN_FLOAT  then									--| lot 32 : FLOAT et LONG_FLOAT sont portes en
	return  64;										--| double (LIQ / SQ) : 8 octets dans un record,
												--| comme dans un tableau (COMP_SIZE_BITS) ; avec
												--| 4, le champ suivant ecrasait la moitie haute
												--| (C : R := (5, 6.0, TRUE), c37009a)

```

### CODE_RECORD_DECL, CONTROLER_COMPOSANTS_RECORDS : rien au type pour un composant mutable

**Ancre**

```ada
	    while  not IS_EMPTY( ID_S )  loop
	      POP( ID_S, ID );
	      if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )
```

**Bloc à remplacer**

```ada
		and then  FIXE( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) )
	      then
		DECLARATIONS.CODE_OBJET_DYNAMIQUE( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ),
```

**Bloc à insérer à la place**

```ada
		and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ).TY = DN_CONSTRAINED_RECORD	--| lot 32 : mutable, rien au type
		and then  FIXE( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) )
	      then
		DECLARATIONS.CODE_OBJET_DYNAMIQUE( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ),
```


## `expander-declarations.adb`

### POSER_DISCRIMINANTS_COMPOSANT : valeurs par défaut d'un composant mutable

**Ancre**

```ada
	--| CONTROLER : gamme du sous-type du discriminant (LRM 3.7.2).
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    C_BASE		: TREE		:= BASE_RECORD( COMP_TYPE );
```

**Bloc à remplacer**

```ada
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
```

**Bloc à insérer à la place**

```ada
    MUTABLE		: BOOLEAN	:= CODI.FULL_TYPE_VIEW( COMP_TYPE ).TY = DN_RECORD;		--| lot 32 : valeurs par DEFAUT
    EXPS		: SEQ_TYPE;
    DECL_S		: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, C_BASE ) );
    DECL		: TREE;
    ID_S		: SEQ_TYPE;
    DISCR_ID		: TREE;
    EXP			: TREE;
  begin
    if  not MUTABLE  then
      EXPS := LIST( D( SM_NORMALIZED_DSCRMT_S, COMP_TYPE ) );
    end if;
    while  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
      while  not IS_EMPTY( ID_S )  loop
	POP( ID_S, DISCR_ID );
	if  MUTABLE  then
	  EXP := D( SM_INIT_EXP, DISCR_ID );
	  if  EXP = TREE_VOID  or else  EXP = TREE_NIL  then
	    CODI.TROU( "POSER_DISCRIMINANTS_COMPOSANT : discriminant sans valeur par defaut", DISCR_ID );
	  end if;
	else
	  if  IS_EMPTY( EXPS )  then
	    CODI.TROU( "POSER_DISCRIMINANTS_COMPOSANT : contrainte incomplete", COMP_TYPE );
	  end if;
	  POP( EXPS, EXP );
	end if;
```

### CODE_INIT_DESCRIPTEURS, UN_RECORD : taille maximale d'un composant mutable

**Ancre**

```ada
      PUT_LINE( "VAR " & TMP & "_disp, Q" );
      PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & TMP & "__dat" );
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & TMP & "_disp" );
```

**Bloc à remplacer**

```ada
      POSER_DISCRIMINANTS_COMPOSANT( COMP_TYPE, TMP & "_disp", CONTROLER => TRUE );
      CODE_INIT_DESCRIPTEURS( C_BASE, CODI.CUR_LEVEL, TMP & "_disp", BORNER );
      CODI.POSER_REC_COURANT( SAUVE_LVL, SAUVE_NOM );						--| la recursion a ote l'objet courant

      PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );					--| OFS = deplacement courant
      DANS_OBJET( COMP_ID, CODI.DESC_REC_OFS );
      PUT( tab & "LID" & tab & LVL_STR & ", " & TMP & "_disp, " );					--| TAILLE = __TAILLE du composant
      REGIONS_PATH( C_NAME );
      PUT_LINE( TYPE_INFO_STR( C_BASE ) & ".__TAILLE" );
```

**Bloc à insérer à la place**

```ada
      if  COMP_TYPE.TY = DN_RECORD  then							--| lot 32 : composant MUTABLE -- taille
	CODE_TAILLE_MAX( C_BASE, TMP & "_max" );						--| maximale (bornes ramenees) ; defauts
	CODI.POSER_REC_COURANT( SAUVE_LVL, SAUVE_NOM );					--| controles a la pose de l'objet
	PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );
	DANS_OBJET( COMP_ID, CODI.DESC_REC_OFS );
	PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & TMP & "_max" );
      else
	POSER_DISCRIMINANTS_COMPOSANT( COMP_TYPE, TMP & "_disp", CONTROLER => TRUE );
	CODE_INIT_DESCRIPTEURS( C_BASE, CODI.CUR_LEVEL, TMP & "_disp", BORNER );
	CODI.POSER_REC_COURANT( SAUVE_LVL, SAUVE_NOM );					--| la recursion a ote l'objet courant

	PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );				--| OFS = deplacement courant
	DANS_OBJET( COMP_ID, CODI.DESC_REC_OFS );
	PUT( tab & "LID" & tab & LVL_STR & ", " & TMP & "_disp, " );				--| TAILLE = __TAILLE du composant
	REGIONS_PATH( C_NAME );
	PUT_LINE( TYPE_INFO_STR( C_BASE ) & ".__TAILLE" );
      end if;
```

### CODE_POSER_COMPOSANTS_RECORDS, UN_RECORD : contrôles et __MUTABLE = 1 d'un composant mutable

**Ancre**

```ada
      CODI.DESC_REC_VERS_OBJET( COMP_ID );							--| @objet composant
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CELL );
      CODI.POSER_REC_COURANT( OBJ_LVL, OBJ_VAR );						--| discriminant englobant : dans l'objet
```

**Bloc à remplacer**

```ada
      POSER_DISCRIMINANTS_COMPOSANT( COMP_TYPE, CELL, CONTROLER => FALSE );			--| controles faits au calcul de taille
      CODI.OTER_REC_COURANT;
      CODE_INIT_DESCRIPTEURS( C_BASE, CODI.CUR_LEVEL, CELL );
      PUT_LINE( tab & "LI" & tab & "0" );							--| composant CONTRAINT
      PUT( tab & "SID" & tab & LVL_STR & ", " & CELL & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, C_BASE ) );
      PUT_LINE( TYPE_INFO_STR( C_BASE ) & ".__MUTABLE" );
```

**Bloc à insérer à la place**

```ada
      POSER_DISCRIMINANTS_COMPOSANT( COMP_TYPE, CELL,					--| contraint : controles faits au calcul
				     CONTROLER => COMP_TYPE.TY = DN_RECORD );			--| de taille ; mutable (lot 32) : ICI
      CODI.OTER_REC_COURANT;
      CODE_INIT_DESCRIPTEURS( C_BASE, CODI.CUR_LEVEL, CELL );
      if  COMP_TYPE.TY = DN_RECORD  then
	PUT_LINE( tab & "LI" & tab & "1" );							--| composant MUTABLE (LRM 3.7.1)
      else
	PUT_LINE( tab & "LI" & tab & "0" );							--| composant CONTRAINT
      end if;
      PUT( tab & "SID" & tab & LVL_STR & ", " & CELL & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, C_BASE ) );
      PUT_LINE( TYPE_INFO_STR( C_BASE ) & ".__MUTABLE" );
```


## `expander-expressions.adb`

### CODE_CONSTRAINED : composant record d'un record

**Ancre**

```ada
	      PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & ".__MUTABLE" );
	      PUT_LINE( tab & "LI" & tab & "1" );
	      PUT_LINE( tab & "OUX" );							-- contraint = non mutable
```

**Bloc à remplacer**

```ada
	    elsif  IS_FORMAL  then
	      PUT_LINE( "; ATTRIBUTE CONSTRAINED formel mutable : approximation statique FALSE"
			& " (valeur exacte = celle de l'actuel)" );
```

**Bloc à insérer à la place**

```ada
	    elsif  PREFIX_DEFN.TY = DN_COMPONENT_ID  and then  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then
	      --| lot 32 : composant MUTABLE d'un record -- __MUTABLE de l'objet composant
	      --| (approximation : le composant d'une CONSTANTE devrait rendre TRUE)
	      CODE_COMPOSITE_DATA_ADDRESS( RAW_PREFIX );
	      PUT( tab & "LD" & tab & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
	      PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & ".__MUTABLE" );
	      PUT_LINE( tab & "LI" & tab & "1" );
	      PUT_LINE( tab & "OUX" );
	    elsif  PREFIX_DEFN.TY = DN_COMPONENT_ID  then
	      PUT_LINE( tab & "LI" & tab & "0" );						--| lot 32 : composant non contraint, defauts
	    elsif  IS_FORMAL  then
	      PUT_LINE( "; ATTRIBUTE CONSTRAINED formel mutable : approximation statique FALSE"
			& " (valeur exacte = celle de l'actuel)" );
```


## `expander-utils.adb`

### EST_COMPOSANT_RECORD_DYNAMIQUE : composant non contraint

**Ancre**

```ada
	-- Lot 31 : composant dont le sous-type est un record DYNAMIQUE (option B) CONTRAINT
	-- (C : T (D), C : T (1)) : descripteur OFS | TAILLE dans la partie statique de
	-- l'englobant, objet composant auto-relatif a objet + OFS (zone dynamique).
```

**Bloc à remplacer**

```ada
	-- Le composant NON contraint (mutable) n'est pas couvert (CHAMPS_REGULIERS).
    T		: TREE;
  begin
    if  COMP_ID.TY /= DN_COMPONENT_ID  then
      return  FALSE;
    end if;
    T := FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
    return  T.TY = DN_CONSTRAINED_RECORD  and then  EST_RECORD_DYNAMIQUE( T );
```

**Bloc à insérer à la place**

```ada
	-- Lot 32 : aussi le composant NON contraint (C : R, discriminants par defaut) --
	-- MUTABLE : place de taille maximale, __MUTABLE = 1 dans l'objet composant.
    T		: TREE;
  begin
    if  COMP_ID.TY /= DN_COMPONENT_ID  then
      return  FALSE;
    end if;
    T := FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
    return  ( T.TY = DN_CONSTRAINED_RECORD  or else  T.TY = DN_RECORD )
      and then  EST_RECORD_DYNAMIQUE( T );
```

