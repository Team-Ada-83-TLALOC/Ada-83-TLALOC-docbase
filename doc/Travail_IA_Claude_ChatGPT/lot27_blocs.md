# Lot 27 — tableaux de records dynamiques : élaboration, objets, indexation

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).

Cinq fichiers : `src/expander/expander.adb` (spécification de `DECLARATIONS`), `expander-declarations.adb`,
`expander-declarations-types_decls.adb`, `expander-expressions.adb`, `expander-instructions.adb`. Le patch
`lot27.patch` s'applique sur l'état du lot 26 (`patch -p1`). Note de conception : `conception_records_discriminants.md`,
section « Lots 27 et 28 ».

Contenu :
- élaboration d'un type tableau de records dynamiques (`TYPES_DECLS`) : composant **contraint** → gabarit fabriqué
  avec le type (contrainte élaborée et contrôlée à ce moment), adresse dans `_GABARIT`, pas = sa taille ; composant
  **non contraint** → pas = taille maximale, sans contrôle ;
- `CODE_TAILLE_MAX` sortie de `CODE_OBJET_DYNAMIQUE` ; ses descripteurs sont évalués avec `BORNER` (intervalle non
  vide ramené dans le sous-type d'indice au lieu de lever) ;
- tableau déclaré sans valeur initiale et `new A` : copie du gabarit dans chaque composant (pour un composant non
  contraint, gabarit aux défauts fabriqué et contrôlé à la création de l'objet), puis valeurs implicites ;
- `A (I) := X` : `CODE_COPIE_RECORD_DYNAMIQUE` ; indexation et sélection inchangées ;
- égalité et agrégats de tels tableaux : TROU explicite « lot 28 », au lieu d'un code faux.

Résultats : T1m 762 → 762 (0 gagné, 0 perdu, TROU 131 → 131). T2 765 → 765 (0 perdu). Les 9 tests visés passent du TROU de
`PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC` au TROU « lot 28 » (égalité) : le gain viendra du lot 28. Aucun autre verdict ne
change, ce qui vaut aussi pour le calcul de taille maximale désormais borné. Témoins tous verts, nouveaux témoins
`tabdyn1.ada` (objets, indexation, sélection, affectation, contrôle, allocateur) et `tabdyn2.ada` (moment des
contrôles). Point fixe T2 = T3.

## `expander.adb`

### Spécification de DECLARATIONS : CODE_INIT_DESCRIPTEURS (paramètre BORNER), CODE_TAILLE_MAX, ELEMENT_TABLEAU, EST_TABLEAU_DYNAMIQUE, CODE_INIT_IMPLICITE_TABLEAU (PAS_VAR, GAB_VAR)

**Ancre**

```ada
    procedure CODE_SUBPROG_ENTRY_DECL	( SUBPROG_ENTRY_DECL :TREE );
    procedure CODE_PACKAGE_DECL	( PACKAGE_DECL :TREE );
    procedure CODE_HEADER		( HEADER :TREE );
    procedure CODE_PACKAGE_SPEC	( PACKAGE_SPEC :TREE );
    procedure CODE_GENERIC_DECL	( GENERIC_DECL :TREE );
    procedure CODE_BORNE_SOUS_TYPE	( T :TREE; IS_LAST :BOOLEAN );						--| empile FIRST / LAST d'un sous-type discret
```

**Bloc à remplacer**

```ada
    procedure CODE_INIT_DESCRIPTEURS	( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING );		--| option B : descripteurs et __TAILLE de l'objet
												--| dont l'adresse est dans la variable OBJ_VAR
    procedure CODE_OBJET_DYNAMIQUE	( REC_TYPE :TREE; DSCRMT_EXP_S :SEQ_TYPE; SUR_LE_TAS :BOOLEAN;
				  MUTABLE :BOOLEAN := FALSE );						--| option B : pile -> @objet neuf (discriminants de
												--| DSCRMT_EXP_S, descripteurs, bloc de __TAILLE
												--| octets ; MUTABLE : bloc de taille MAXIMALE)
    function  A_INIT_IMPLICITE	( REC_TYPE :TREE )		return BOOLEAN;				--| lot 25 : un composant recoit une valeur implicite
    procedure CODE_INIT_IMPLICITE	( REC_TYPE :TREE;  OBJ_VAR :STRING );				--| lot 25 : valeurs implicites des composants de l'objet
												--| dont l'adresse est dans OBJ_VAR (discriminants poses)
    function  A_INIT_IMPLICITE_TYPE	( T :TREE )		return BOOLEAN;				--| lot 26 : record ou tableau contraint a valeurs implicites
    procedure CODE_INIT_IMPLICITE_TABLEAU ( ARR_TYPE :TREE;  DATA_VAR, LEN_VAR :STRING );		--| lot 26 : composants d'un tableau (donnees dans DATA_VAR,
```

**Bloc à insérer à la place**

```ada
    procedure CODE_INIT_DESCRIPTEURS	( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING;
				  BORNER :BOOLEAN := FALSE );		--| option B : descripteurs et __TAILLE de l'objet
												--| dont l'adresse est dans la variable OBJ_VAR
    procedure CODE_OBJET_DYNAMIQUE	( REC_TYPE :TREE; DSCRMT_EXP_S :SEQ_TYPE; SUR_LE_TAS :BOOLEAN;
				  MUTABLE :BOOLEAN := FALSE );						--| option B : pile -> @objet neuf (discriminants de
												--| DSCRMT_EXP_S, descripteurs, bloc de __TAILLE
												--| octets ; MUTABLE : bloc de taille MAXIMALE)
    function  A_INIT_IMPLICITE	( REC_TYPE :TREE )		return BOOLEAN;				--| lot 25 : un composant recoit une valeur implicite
    procedure CODE_INIT_IMPLICITE	( REC_TYPE :TREE;  OBJ_VAR :STRING );				--| lot 25 : valeurs implicites des composants de l'objet
												--| dont l'adresse est dans OBJ_VAR (discriminants poses)
    function  ELEMENT_TABLEAU	( T :TREE )		return TREE;				--| lot 27 : type des composants d'un tableau
    function  EST_TABLEAU_DYNAMIQUE	( T :TREE )		return BOOLEAN;				--| lot 27 : composants records dynamiques
    procedure CODE_TAILLE_MAX	( REC_TYPE :TREE;  MAX_VAR :STRING );				--| lot 27 : taille maximale d'un objet non contraint (bornes ramenees)
    function  A_INIT_IMPLICITE_TYPE	( T :TREE )		return BOOLEAN;				--| lot 26 : record ou tableau contraint a valeurs implicites
    procedure CODE_INIT_IMPLICITE_TABLEAU ( ARR_TYPE :TREE;  DATA_VAR, LEN_VAR :STRING;
					  PAS_VAR, GAB_VAR :STRING := "" );		--| lot 26 : composants d'un tableau (donnees dans DATA_VAR,
```


## `expander-declarations.adb`

### CODE_VC_NAME / COMPILE_ARRAY_VAR : tableau de records dynamiques déclaré sans valeur initiale

**Ancre**

```ada
	    CODI.TROU( "COMPILE_ARRAY_VAR forme d'initialisation", INIT_EXP );				--| vague 5 : ni allocation ni init emises ;
												--| reste : DN_FUNCTION_CALL (chantier suspendu)
	  end if;

	else											-- PAS D'INITIALISATION, ALLOUER
	  COVAR_ALLOCATE;
```

**Bloc à remplacer**

```ada
	  if  A_INIT_IMPLICITE_TYPE( TYPE_SPEC )  then							--| lot 26 : composants records (LRM 3.2.1)
```

**Bloc à insérer à la place**

```ada
	  if  EST_TABLEAU_DYNAMIQUE( TYPE_SPEC )  then							--| lot 27 : composants records dynamiques
	    declare
	      LEN	:constant STRING	:= VC_STR & "__ilg";
	      PAS	:constant STRING	:= VC_STR & "__ips";
	      GAB	:constant STRING	:= VC_STR & "__igb";
	    begin
	      PUT_LINE( "VAR " & LEN & ", Q" );
	      PUT_LINE( "VAR " & PAS & ", Q" );
	      PUT_LINE( "VAR " & GAB & ", Q" );
	      PUT( tab & "LD" & tab & IMAGE( TYPE_LEVEL ) & ", " );					--| longueur en octets : SIZ / 8
	      PUT_TYPE_INFO_PREFIX;
	      PUT_LINE( ".SIZ__" );
	      PUT_LINE( tab & "LI" & tab & '8' );
	      PUT_LINE( tab & "DIV" );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & LEN );
	      PUT( tab & "LD" & tab & IMAGE( TYPE_LEVEL ) & ", " );					--| pas en octets : COMP_SIZ / 8
	      PUT_TYPE_INFO_PREFIX;
	      PUT_LINE( "._COMP_SIZ" );
	      PUT_LINE( tab & "LI" & tab & '8' );
	      PUT_LINE( tab & "DIV" );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & PAS );
	      if  ELEMENT_TABLEAU( TYPE_SPEC ).TY = DN_CONSTRAINED_RECORD  then			--| composant contraint : gabarit du type
	        PUT( tab & "LA" & tab & IMAGE( TYPE_LEVEL ) & ", " );
	        PUT_TYPE_INFO_PREFIX;
	        PUT_LINE( "._GABARIT" );
	      else										--| non contraint : gabarit aux defauts,
	        CODE_OBJET_DYNAMIQUE( ELEMENT_TABLEAU( TYPE_SPEC ), ( TREE_NIL, TREE_NIL ),		--| controle maintenant (LRM 3.7.2)
				SUR_LE_TAS => FALSE, MUTABLE => TRUE );
	      end if;
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & GAB );
	      CODE_INIT_IMPLICITE_TABLEAU( TYPE_SPEC, VC_STR & "_disp", LEN, PAS, GAB );
	    end;
	  elsif  A_INIT_IMPLICITE_TYPE( TYPE_SPEC )  then							--| lot 26 : composants records (LRM 3.2.1)
```

### CODE_INIT_DESCRIPTEURS : en-tête (paramètre BORNER)

**Ancre**

```ada

  end	CODE_BORNE_SOUS_TYPE;
	--------------------


			----------------------
```

**Bloc à remplacer**

```ada
  procedure		CODE_INIT_DESCRIPTEURS	( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING )
  is			----------------------
	-- Option B (claude/conception_records_discriminants.md).  L'objet a ses
	-- DISCRIMINANTS poses ; l'adresse de ses donnees (au moins la partie
	-- statique) est dans la variable de cadre OBJ_VAR du niveau OBJ_LVL.
	-- Pour chaque composant dynamique, dans l'ordre de la disposition (variantes
	-- comprises, disposition additive) : bornes evaluees avec l'objet comme
	-- OBJET RECORD COURANT, COMP_SIZ, SIZ, OFS ; puis __TAILLE.  Les donnees
	-- suivent la partie statique, chacune alignee sur 8 octets.
```

**Bloc à insérer à la place**

```ada
  procedure		CODE_INIT_DESCRIPTEURS	( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING;
						  BORNER :BOOLEAN := FALSE )
  is			----------------------
	-- Option B (claude/conception_records_discriminants.md).  L'objet a ses
	-- DISCRIMINANTS poses ; l'adresse de ses donnees (au moins la partie
	-- statique) est dans la variable de cadre OBJ_VAR du niveau OBJ_LVL.
	-- Pour chaque composant dynamique, dans l'ordre de la disposition (variantes
	-- comprises, disposition additive) : bornes evaluees avec l'objet comme
	-- OBJET RECORD COURANT, COMP_SIZ, SIZ, OFS ; puis __TAILLE.  Les donnees
	-- suivent la partie statique, chacune alignee sur 8 octets.
	-- BORNER (lot 27, calcul de la taille MAXIMALE) : un intervalle non vide est
	-- ramene dans le sous-type d'indice au lieu de lever CONSTRAINT_ERROR -- le
	-- maximum porte sur les valeurs LEGALES ; le controle reel se fait sur les
	-- discriminants effectifs de l'objet.
```

### CODE_INIT_DESCRIPTEURS / UN_COMPOSANT : bornes ramenées (BORNER) ou contrôlées

**Ancre**

```ada
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
      DANS_OBJET( COMP_ID, CODI.DESC_LST_1 );
      end if;

      -- LRM 3.6.1 : intervalle NON VIDE -> bornes dans le sous-type d'indice
      -- du type tableau de base, sinon CONSTRAINT_ERROR
```

**Bloc à remplacer**

```ada
      if  CODI.CHECKS_ENABLED  then
```

**Bloc à insérer à la place**

```ada
      if  BORNER  then
        declare
	VIDE	:constant STRING	:= LABEL_STR( NEW_LABEL );
	OK_F	:constant STRING	:= LABEL_STR( NEW_LABEL );
	OK_L	:constant STRING	:= LABEL_STR( NEW_LABEL );
	IDX_B_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, COMP_TYPE ) ) ) );
	IDX_B	: TREE;
        begin
	POP( IDX_B_S, IDX_B );
	DEPUIS_OBJET( COMP_ID, CODI.DESC_LST_1 );
	DEPUIS_OBJET( COMP_ID, CODI.DESC_FST_1 );
	PUT_LINE( tab & "CLT" );							-- LST < FST : vide
	PUT_LINE( tab & "BT" & tab & VIDE );
	DEPUIS_OBJET( COMP_ID, CODI.DESC_FST_1 );
	CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => FALSE );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BF" & tab & OK_F );
	CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => FALSE );				-- FST := INDEX'FIRST
	DANS_OBJET( COMP_ID, CODI.DESC_FST_1 );
	PUT_LINE( OK_F & ':' );
	DEPUIS_OBJET( COMP_ID, CODI.DESC_LST_1 );
	CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => TRUE );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BF" & tab & OK_L );
	CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => TRUE );				-- LST := INDEX'LAST
	DANS_OBJET( COMP_ID, CODI.DESC_LST_1 );
	PUT_LINE( OK_L & ':' );
	PUT_LINE( VIDE & ':' );
        end;

      elsif  CODI.CHECKS_ENABLED  then
```

### Après CODE_INIT_DESCRIPTEURS : nouvelle procédure CODE_TAILLE_MAX ; dans CODE_OBJET_DYNAMIQUE, BORNE_DISCR et TAILLE_MAX imbriquées retirées

**Ancre**

```ada
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );

  end	CODE_INIT_DESCRIPTEURS;
	----------------------


```

**Bloc à remplacer**

```ada
			--------------------
  procedure		CODE_OBJET_DYNAMIQUE	( REC_TYPE :TREE; DSCRMT_EXP_S :SEQ_TYPE; SUR_LE_TAS :BOOLEAN;
						  MUTABLE :BOOLEAN := FALSE )
  is			--------------------
	-- Option B.  Fabrique un objet record dynamique NEUF et laisse son adresse :
	--   1. partie statique temporaire dans le cadre ;
	--   2. discriminants : les premieres expressions de DSCRMT_EXP_S, dans
	--      l'ordre des discriminants (SM_NORMALIZED_DSCRMT_S d'une vue
	--      contrainte, ou SM_NORMALIZED_COMP_S d'un agregat : discriminants en tete) ;
	--      liste VIDE : valeurs par defaut des discriminants ;
	--   3. CODE_INIT_DESCRIPTEURS ;
	--   4. bloc de __TAILLE octets (co-pile, ou tas pour un allocateur) et copie
	--      de la partie statique.
	-- MUTABLE (objet NON CONTRAINT, etape 3) : avant tout, taille MAXIMALE --
	-- descripteurs evalues pour chaque combinaison des bornes FIRST/LAST des
	-- sous-types de discriminants (bornes de composants supposees monotones),
	-- plus grand __TAILLE garde ; le bloc a cette taille ; __MUTABLE = 1.
	-- Les autres composants restent a remplir (agregat, valeurs par defaut).

    BASE_REC		: TREE		:= CODI.FULL_TYPE_VIEW( REC_TYPE );
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    TMP			:constant STRING	:= "__DYN" & NEW_LABEL;
    BASE_NAME		: TREE;
    EXPS		: SEQ_TYPE	:= DSCRMT_EXP_S;
    DSCRMT_DECL_S		: SEQ_TYPE;
    DSCRMT_DECL		: TREE;
    ID_S		: SEQ_TYPE;
    DISCR_ID		: TREE;
    EXP			: TREE;
    MAX_VAR		:constant STRING	:= "__MAX" & NEW_LABEL;

		-------------
    procedure	BORNE_DISCR	( DISCR :TREE; IS_LAST :BOOLEAN )
    is		-------------
	-- empile FIRST ou LAST du sous-type du discriminant
    begin
      CODE_BORNE_SOUS_TYPE( D( SM_OBJ_TYPE, DISCR ), IS_LAST );
    end	BORNE_DISCR;
	-----------

		-----------
    procedure	TAILLE_MAX
    is		-----------
	-- MAX_VAR := max sur les combinaisons de bornes du __TAILLE de l'objet
      DISCRS	: array ( 1 .. 4 ) of TREE;
      NB		: NATURAL		:= 0;
      DECL_S2	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
      DECL2	: TREE;
      ID_S2	: SEQ_TYPE;
      ID2		: TREE;
      COMBI	: NATURAL;
      NB_COMB	: NATURAL		:= 1;							-- 2 ** NB (sans "**" : TLALOC refuse
    begin												-- 0 .. 2 ** NB - 1 en intervalle NATURAL)
      while  not IS_EMPTY( DECL_S2 )  loop
        POP( DECL_S2, DECL2 );
        ID_S2 := LIST( D( AS_SOURCE_NAME_S, DECL2 ) );
        while  not IS_EMPTY( ID_S2 )  loop
	POP( ID_S2, ID2 );
	if  NB = DISCRS'LAST  then
	  CODI.TROU( "CODE_OBJET_DYNAMIQUE taille max : plus de 4 discriminants", ID2 );
	else
	  NB := NB + 1;
	  DISCRS( NB ) := ID2;
	end if;
        end loop;
      end loop;

      PUT_LINE( "VAR " & MAX_VAR & ", D" );
      PUT_LINE( tab & "LI" & tab & "0" );
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & MAX_VAR );
      for  I in 1 .. NB  loop
        NB_COMB := NB_COMB * 2;
      end loop;
      for  C in NATURAL range 0 .. NB_COMB - 1  loop
        COMBI := C;
        for  I in 1 .. NB  loop
	BORNE_DISCR( DISCRS( I ), IS_LAST => COMBI mod 2 = 1 );
	COMBI := COMBI / 2;
	PUT( tab & "SI" & CODI.OPER_SIZ_CHAR( D( SM_OBJ_TYPE, DISCRS( I ) ) ) & tab & LVL_STR & ", " & TMP & "_disp, " );
	REGIONS_PATH( DISCRS( I ) );
	PUT_LINE( PRINT_NAME( D( LX_SYMREP, DISCRS( I ) ) ) );
        end loop;
        CODE_INIT_DESCRIPTEURS( BASE_REC, CODI.CUR_LEVEL, TMP & "_disp" );
        declare
	SKIP	:constant STRING	:= LABEL_STR( NEW_LABEL );
        begin
	PUT( tab & "LID" & tab & LVL_STR & ", " & TMP & "_disp, " );
	REGIONS_PATH( BASE_NAME );
	PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );
	PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & MAX_VAR );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BF" & tab & SKIP );
	PUT( tab & "LID" & tab & LVL_STR & ", " & TMP & "_disp, " );
	REGIONS_PATH( BASE_NAME );
	PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );
	PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & MAX_VAR );
	PUT_LINE( SKIP & ':' );
        end;
      end loop;
    end	TAILLE_MAX;
	----------
```

**Bloc à insérer à la place**

```ada
			---------------
  procedure		CODE_TAILLE_MAX	( REC_TYPE :TREE;  MAX_VAR :STRING )
  is			---------------
	-- Option B, taille MAXIMALE d'un objet NON CONTRAINT d'un type a discriminants
	-- par defaut : MAX_VAR (cellule D du cadre courant, declaree ici) := max du
	-- __TAILLE sur les combinaisons des bornes FIRST/LAST des sous-types de
	-- discriminants, posees dans une partie statique temporaire.  Les bornes
	-- des composants sont ramenees dans leur sous-type d'indice (BORNER) : aucun
	-- controle ici (lot 27) -- il revient aux discriminants effectifs de l'objet.
	-- Sortie de CODE_OBJET_DYNAMIQUE (etape 3) pour servir aussi au pas d'un
	-- tableau de records mutables, elabore avec le TYPE tableau.
    BASE_REC	: TREE		:= CODI.FULL_TYPE_VIEW( REC_TYPE );
    BASE_NAME	: TREE;
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    TMP		:constant STRING	:= "__TMX" & NEW_LABEL;
    DISCRS	: array ( 1 .. 4 ) of TREE;
    NB		: NATURAL		:= 0;
    DECL_S2	: SEQ_TYPE;
    DECL2	: TREE;
    ID_S2	: SEQ_TYPE;
    ID2		: TREE;
    COMBI	: NATURAL;
    NB_COMB	: NATURAL		:= 1;							-- 2 ** NB (sans "**" : TLALOC refuse 0 .. 2 ** NB - 1)

		-----------
    procedure	BORNE_DISCR	( DISCR :TREE; IS_LAST :BOOLEAN )
    is		-----------
	-- empile FIRST ou LAST du sous-type du discriminant
    begin
      CODE_BORNE_SOUS_TYPE( D( SM_OBJ_TYPE, DISCR ), IS_LAST );
    end	BORNE_DISCR;
	-----------

  begin
    if  BASE_REC.TY = DN_CONSTRAINED_RECORD  then
      BASE_REC := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
    end if;
    BASE_NAME := D( XD_SOURCE_NAME, BASE_REC );
    PUT( "VAR " & TMP & "__dat, " );								-- partie statique temporaire
    REGIONS_PATH( BASE_NAME );
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".size" );
    PUT_LINE( "VAR " & TMP & "_disp, Q" );
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & TMP & "__dat" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & TMP & "_disp" );
    DECL_S2 := LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
    while  not IS_EMPTY( DECL_S2 )  loop
      POP( DECL_S2, DECL2 );
      ID_S2 := LIST( D( AS_SOURCE_NAME_S, DECL2 ) );
      while  not IS_EMPTY( ID_S2 )  loop
	POP( ID_S2, ID2 );
	if  NB = DISCRS'LAST  then
	  CODI.TROU( "CODE_OBJET_DYNAMIQUE taille max : plus de 4 discriminants", ID2 );
	else
	  NB := NB + 1;
	  DISCRS( NB ) := ID2;
	end if;
      end loop;
    end loop;

    PUT_LINE( "VAR " & MAX_VAR & ", D" );
    PUT_LINE( tab & "LI" & tab & "0" );
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & MAX_VAR );
    for  I in 1 .. NB  loop
      NB_COMB := NB_COMB * 2;
    end loop;
    for  C in NATURAL range 0 .. NB_COMB - 1  loop
      COMBI := C;
      for  I in 1 .. NB  loop
	BORNE_DISCR( DISCRS( I ), IS_LAST => COMBI mod 2 = 1 );
	COMBI := COMBI / 2;
	PUT( tab & "SI" & CODI.OPER_SIZ_CHAR( D( SM_OBJ_TYPE, DISCRS( I ) ) ) & tab & LVL_STR & ", " & TMP & "_disp, " );
	REGIONS_PATH( DISCRS( I ) );
	PUT_LINE( PRINT_NAME( D( LX_SYMREP, DISCRS( I ) ) ) );
      end loop;
      CODE_INIT_DESCRIPTEURS( BASE_REC, CODI.CUR_LEVEL, TMP & "_disp", BORNER => TRUE );
      declare
	SKIP	:constant STRING	:= LABEL_STR( NEW_LABEL );
      begin
	PUT( tab & "LID" & tab & LVL_STR & ", " & TMP & "_disp, " );
	REGIONS_PATH( BASE_NAME );
	PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );
	PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & MAX_VAR );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BF" & tab & SKIP );
	PUT( tab & "LID" & tab & LVL_STR & ", " & TMP & "_disp, " );
	REGIONS_PATH( BASE_NAME );
	PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );
	PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & MAX_VAR );
	PUT_LINE( SKIP & ':' );
      end;
    end loop;
  end	CODE_TAILLE_MAX;
	---------------


			--------------------
  procedure		CODE_OBJET_DYNAMIQUE	( REC_TYPE :TREE; DSCRMT_EXP_S :SEQ_TYPE; SUR_LE_TAS :BOOLEAN;
						  MUTABLE :BOOLEAN := FALSE )
  is			--------------------
	-- Option B.  Fabrique un objet record dynamique NEUF et laisse son adresse :
	--   1. partie statique temporaire dans le cadre ;
	--   2. discriminants : les premieres expressions de DSCRMT_EXP_S, dans
	--      l'ordre des discriminants (SM_NORMALIZED_DSCRMT_S d'une vue
	--      contrainte, ou SM_NORMALIZED_COMP_S d'un agregat : discriminants en tete) ;
	--      liste VIDE : valeurs par defaut des discriminants ;
	--   3. CODE_INIT_DESCRIPTEURS ;
	--   4. bloc de __TAILLE octets (co-pile, ou tas pour un allocateur) et copie
	--      de la partie statique.
	-- MUTABLE (objet NON CONTRAINT, etape 3) : avant tout, taille MAXIMALE --
	-- descripteurs evalues pour chaque combinaison des bornes FIRST/LAST des
	-- sous-types de discriminants (bornes de composants supposees monotones),
	-- plus grand __TAILLE garde ; le bloc a cette taille ; __MUTABLE = 1.
	-- Les autres composants restent a remplir (agregat, valeurs par defaut).

    BASE_REC		: TREE		:= CODI.FULL_TYPE_VIEW( REC_TYPE );
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    TMP			:constant STRING	:= "__DYN" & NEW_LABEL;
    BASE_NAME		: TREE;
    EXPS		: SEQ_TYPE	:= DSCRMT_EXP_S;
    DSCRMT_DECL_S		: SEQ_TYPE;
    DSCRMT_DECL		: TREE;
    ID_S		: SEQ_TYPE;
    DISCR_ID		: TREE;
    EXP			: TREE;
    MAX_VAR		:constant STRING	:= "__MAX" & NEW_LABEL;

```

### CODE_OBJET_DYNAMIQUE : appel de CODE_TAILLE_MAX

**Ancre**

```ada
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".size" );
    PUT_LINE( "VAR " & TMP & "_disp, Q" );
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & TMP & "__dat" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & TMP & "_disp" );

    if  MUTABLE  then
```

**Bloc à remplacer**

```ada
      TAILLE_MAX;
```

**Bloc à insérer à la place**

```ada
      CODE_TAILLE_MAX( BASE_REC, MAX_VAR );							--| lot 27 : procedure partagee
```

### Après CODE_OBJET_DYNAMIQUE : ELEMENT_TABLEAU, EST_TABLEAU_DYNAMIQUE

**Ancre**

```ada
    PUT_LINE( tab & "BLKMOV" );

  end	CODE_OBJET_DYNAMIQUE;
	--------------------


```

**Bloc à insérer après l'ancre**

```ada
			---------------
  function		ELEMENT_TABLEAU	( T :TREE )		return TREE
  is			---------------
	-- Lot 27 : vue complete du type des composants d'un type tableau.
    TS		: TREE		:= FULL_TYPE_VIEW( T );
  begin
    if  TS.TY = DN_CONSTRAINED_ARRAY  then
      TS := FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
    end if;
    if  TS.TY /= DN_ARRAY  then
      return TREE_VOID;
    end if;
    return  FULL_TYPE_VIEW( D( SM_COMP_TYPE, TS ) );
  end	ELEMENT_TABLEAU;
	---------------


			---------------------
  function		EST_TABLEAU_DYNAMIQUE	( T :TREE )		return BOOLEAN
  is			---------------------
	-- Lot 27 : tableau dont les composants sont des records dynamiques (option B).
    E		: TREE		:= ELEMENT_TABLEAU( T );
  begin
    return  E /= TREE_VOID
	and then  ( E.TY = DN_RECORD  or else  E.TY = DN_CONSTRAINED_RECORD )
	and then  EST_RECORD_DYNAMIQUE( E );
  end	EST_TABLEAU_DYNAMIQUE;
	---------------------


```

### CODE_INIT_IMPLICITE_TABLEAU : en-tête (PAS_VAR, GAB_VAR)

**Ancre**

```ada
    end if;
  end	INIT_RECORD_A;
	-------------


			---------------------------
```

**Bloc à remplacer**

```ada
  procedure		CODE_INIT_IMPLICITE_TABLEAU	( ARR_TYPE :TREE;  DATA_VAR, LEN_VAR :STRING )
  is			---------------------------
	-- Lot 26 (LRM 3.2.1) : valeurs implicites des composants d'un tableau contraint
	-- dont l'adresse des donnees est dans DATA_VAR et la longueur en octets dans
	-- LEN_VAR (variables de cadre du niveau courant).  Boucle a l'execution sur
	-- les composants, au pas de leur taille (celui de TYPES_DECLS : CD_IMPL_SIZE
	-- arrondi a l'octet, ou <record>.size) : record -> INIT_RECORD_A ; tableau
	-- contraint de taille statique -> recursion.
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    TS		: TREE		:= FULL_TYPE_VIEW( ARR_TYPE );
    ELEM		: TREE		:= FULL_TYPE_VIEW( D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) ) ) );
    CUR		:constant STRING	:= "__INT" & NEW_LABEL;
    FIN		:constant STRING	:= CUR & "_F";
    BOUCLE	:constant STRING	:= NEW_LABEL;
    SORTIE	:constant STRING	:= NEW_LABEL;
  begin
    if  not A_INIT_IMPLICITE_TYPE( TS )  then
```

**Bloc à insérer à la place**

```ada
  procedure		CODE_INIT_IMPLICITE_TABLEAU	( ARR_TYPE :TREE;  DATA_VAR, LEN_VAR :STRING;
							  PAS_VAR, GAB_VAR :STRING := "" )
  is			---------------------------
	-- Lot 26 (LRM 3.2.1) : valeurs implicites des composants d'un tableau contraint
	-- dont l'adresse des donnees est dans DATA_VAR et la longueur en octets dans
	-- LEN_VAR (variables de cadre du niveau courant).  Boucle a l'execution sur
	-- les composants, au pas de leur taille (celui de TYPES_DECLS : CD_IMPL_SIZE
	-- arrondi a l'octet, ou <record>.size) : record -> INIT_RECORD_A ; tableau
	-- contraint de taille statique -> recursion.
	-- Lot 27, composants records DYNAMIQUES : GAB_VAR contient l'adresse d'un
	-- gabarit (objet auto-relatif, discriminants et descripteurs poses) et
	-- PAS_VAR le pas en octets ; chaque composant en recoit une copie (BLKMOV
	-- du pas entier), puis ses valeurs implicites.
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    TS		: TREE		:= FULL_TYPE_VIEW( ARR_TYPE );
    ELEM		: TREE		:= FULL_TYPE_VIEW( D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) ) ) );
    CUR		:constant STRING	:= "__INT" & NEW_LABEL;
    FIN		:constant STRING	:= CUR & "_F";
    BOUCLE	:constant STRING	:= NEW_LABEL;
    SORTIE	:constant STRING	:= NEW_LABEL;
  begin
    if  GAB_VAR = ""  and then  not A_INIT_IMPLICITE_TYPE( TS )  then
```

### CODE_INIT_IMPLICITE_TABLEAU : composant record dynamique (copie du gabarit)

**Ancre**

```ada
    PUT_LINE( BOUCLE & ':' );
    PUT_LINE( tab & "LA  " & LVL_STR & ", " & CUR );
    PUT_LINE( tab & "LA  " & LVL_STR & ", " & FIN );
    PUT_LINE( tab & "CLT" );
    PUT_LINE( tab & "BF" & tab & SORTIE );

```

**Bloc à remplacer**

```ada
    if  ELEM.TY = DN_CONSTRAINED_ARRAY  then
```

**Bloc à insérer à la place**

```ada
    if  GAB_VAR /= ""  then
      PUT_LINE( tab & "LA  " & LVL_STR & ", " & CUR );						-- @DST
      PUT_LINE( tab & "LA  " & LVL_STR & ", " & PAS_VAR );					-- LEN
      PUT_LINE( tab & "LA  " & LVL_STR & ", " & GAB_VAR );					-- @SRC
      PUT_LINE( tab & "BLKMOV" );
      if  A_INIT_IMPLICITE( ELEM )  then
        CODE_INIT_IMPLICITE( ELEM, CUR );
      end if;
    elsif  ELEM.TY = DN_CONSTRAINED_ARRAY  then
```

### CODE_INIT_IMPLICITE_TABLEAU : pas lu dans PAS_VAR

**Ancre**

```ada
      end;
    else
      INIT_RECORD_A( ELEM, CUR );
    end if;

    PUT_LINE( tab & "LA  " & LVL_STR & ", " & CUR );						-- composant suivant
```

**Bloc à remplacer**

```ada
    if  TAILLE_STATIQUE( ELEM ) > 0  then
```

**Bloc à insérer à la place**

```ada
    if  PAS_VAR /= ""  then
      PUT_LINE( tab & "LA  " & LVL_STR & ", " & PAS_VAR );
    elsif  TAILLE_STATIQUE( ELEM ) > 0  then
```


## `expander-declarations-types_decls.adb`

### PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC : TROU retiré

**Ancre**

```ada
    COMP_TYPE		: TREE			:= D( SM_COMP_TYPE, BASE_TYPE );
  begin
    if  COMP_TYPE.TY = DN_PRIVATE  or  COMP_TYPE.TY = DN_L_PRIVATE  then
      COMP_TYPE := D( SM_TYPE_SPEC, COMP_TYPE );
    end if;

```

**Bloc à remplacer**

```ada
    if  CODI.EST_RECORD_DYNAMIQUE( COMP_TYPE )  then						--| option B : pas de taille d'ELEMENT statique
      CODI.TROU( "PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC tableau de records dynamiques (taille max : etape 3)", COMP_TYPE );
    end if;

```

**Bloc à insérer à la place**

```ada
(rien)
```

### TYPE_SIZE_BITS : record dynamique sans taille statique

**Ancre**

```ada
          return  CONSTRAINED_ARRAY_SIZE_BITS( TS );

        elsif  TS.TY = DN_RECORD  or else  TS.TY = DN_CONSTRAINED_RECORD  then
          if  TS.TY = DN_CONSTRAINED_RECORD  then
            TS := D( SM_BASE_TYPE, TS );
          end if;
```

**Bloc à insérer après l'ancre**

```ada
          if  CODI.EST_RECORD_DYNAMIQUE( TS )  then						--| lot 27 : pas de taille statique
            return  0;										--| (CD_IMPL_SIZE non pose)
          end if;
```

### COMPILE_ARRAY_TYPE_DIMENSION : pas d'un composant record dynamique, gabarit

**Ancre**

```ada
        begin
	ARRAY_STATIC_SIZE := ELEMENT_SIZ;
	PUT_LINE( "VAR _COMP_SIZ, D" );
	PUT_LINE( "VAR _FST_" & DIM_NBR_STR & ", D" );
	PUT_LINE( "VAR _LST_" & DIM_NBR_STR & ", D" );

```

**Bloc à remplacer**

```ada
	if  ELEMENT_SIZ = 0
```

**Bloc à insérer à la place**

```ada
	if  CODI.EST_RECORD_DYNAMIQUE( COMP_TYPE )  then
		-- Lot 27 : composant record DYNAMIQUE (option B).  Pas = taille d'un
		-- objet composant, auto-relatif, en bits ; le tableau suit le chemin
		-- dynamique.
		--   contraint : GABARIT fabrique ici, avec le type (contrainte
		--     elaboree et controlee maintenant, LRM 3.6.1, 3.7.2) ; chaque
		--     objet tableau en recopie un par composant ;
		--   non contraint (discriminants par defaut, composants mutables) :
		--     pas = taille MAXIMALE, sans controle ; le gabarit aux defauts
		--     est fabrique, et controle, a chaque creation d'objet.
	  IS_STATIC := FALSE;
	  PUT_LINE( "VAR _GABARIT, Q" );
	  declare
	    E_TYPE	: TREE		:= CODI.FULL_TYPE_VIEW( COMP_TYPE );
	    E_BASE	: TREE		:= E_TYPE;
	  begin
	    if  E_BASE.TY = DN_CONSTRAINED_RECORD  then
	      E_BASE := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, E_BASE ) );
	    end if;
	    if  E_TYPE.TY = DN_CONSTRAINED_RECORD  then
	      DECLARATIONS.CODE_OBJET_DYNAMIQUE( E_TYPE, LIST( D( SM_NORMALIZED_DSCRMT_S, E_TYPE ) ),
					 SUR_LE_TAS => FALSE );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", _GABARIT" );
	      PUT( tab & "LID" & tab & LVL_STR & ", _GABARIT, " );
	      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, E_BASE ) );
	      PUT_LINE( CODI.TYPE_INFO_STR( E_BASE ) & ".__TAILLE" );
	    else
	      declare
	        MAX	:constant STRING	:= "__PAS" & CODI.NEW_LABEL;
	      begin
	        PUT_LINE( tab & "LI" & tab & "0" );
	        PUT_LINE( tab & "SA" & tab & LVL_STR & ", _GABARIT" );			--| pas de gabarit au type
	        DECLARATIONS.CODE_TAILLE_MAX( E_BASE, MAX );
	        PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & MAX );
	      end;
	    end if;
	    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	    PUT_LINE( tab & "MUL" );								-- octets -> bits
	  end;

	elsif  ELEMENT_SIZ = 0
```


## `expander-expressions.adb`

### CODE_ARRAY_AGGREGATE_OPERAND : TROU explicite (lot 28)

**Ancre**

```ada
	        PUT_LINE( TYPE_INFO_STR( CTX_TYPE ) & "._FST_1" );
	      end if;

	    end	CODE_CONTEXT_BOUND;
		------------------
	  begin
```

**Bloc à insérer après l'ancre**

```ada
	    if  DECLARATIONS.EST_TABLEAU_DYNAMIQUE( CONTEXT_TYPE )  then				--| lot 27 : composants records dynamiques
	      TROU( "CODE_ARRAY_AGGREGATE_OPERAND tableau de records dynamiques (lot 28)", CONTEXT_TYPE );
	    end if;
```

### CODE_COMPOSITE_OPERATOR : TROU explicite (lot 28)

**Ancre**

```ada
      end if;
      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_len" );

    end	SETUP_OPERAND;
	-------------
  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  DECLARATIONS.EST_TABLEAU_DYNAMIQUE( CONTEXT_TYPE )  then				--| lot 27 : composants records dynamiques
      TROU( "CODE_COMPOSITE_OPERATOR tableau de records dynamiques (lot 28)", CONTEXT_TYPE );
    end if;
```

### CODE_SUBTYPE_ALLOCATOR : new A d'un tableau de records dynamiques

**Ancre**

```ada
      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
      REGIONS_PATH( DESIG_NAME );
      PUT_LINE( DESIG_STR & ".SIZ__" );
      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
      PUT_LINE( tab & "DIV" );
      PUT_LINE( tab & "HEAP_ALLOC" );
```

**Bloc à remplacer**

```ada
      if  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY  and then  DECLARATIONS.A_INIT_IMPLICITE_TYPE( DESIG_TYPE )  then
```

**Bloc à insérer à la place**

```ada
      if  DECLARATIONS.EST_TABLEAU_DYNAMIQUE( DESIG_TYPE )  then					--| lot 27 : composants records dynamiques
        declare
	OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	LEN	:constant STRING	:= OBJ & "_L";
	PAS	:constant STRING	:= OBJ & "_P";
	GAB	:constant STRING	:= OBJ & "_G";
	NIV	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	TNIV	:constant STRING	:= IMAGE( DI( CD_LEVEL, DESIG_TYPE ) );
        begin
	PUT_LINE( "VAR " & OBJ & ", Q" );
	PUT_LINE( "VAR " & LEN & ", Q" );
	PUT_LINE( "VAR " & PAS & ", Q" );
	PUT_LINE( "VAR " & GAB & ", Q" );
	PUT_LINE( tab & "DUP" );								-- @donnees (reste : valeur d'acces)
	PUT_LINE( tab & "SA" & tab & NIV & ", " & OBJ );
	PUT( tab & "LD" & tab & TNIV & ", " );							-- longueur : SIZ / 8
	REGIONS_PATH( DESIG_NAME );
	PUT_LINE( DESIG_STR & ".SIZ__" );
	PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	PUT_LINE( tab & "DIV" );
	PUT_LINE( tab & "SA" & tab & NIV & ", " & LEN );
	PUT( tab & "LD" & tab & TNIV & ", " );							-- pas : COMP_SIZ / 8
	REGIONS_PATH( DESIG_NAME );
	PUT_LINE( DESIG_STR & "._COMP_SIZ" );
	PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	PUT_LINE( tab & "DIV" );
	PUT_LINE( tab & "SA" & tab & NIV & ", " & PAS );
	if  DECLARATIONS.ELEMENT_TABLEAU( DESIG_TYPE ).TY = DN_CONSTRAINED_RECORD  then
	  PUT( tab & "LA" & tab & TNIV & ", " );						-- gabarit du type
	  REGIONS_PATH( DESIG_NAME );
	  PUT_LINE( DESIG_STR & "._GABARIT" );
	else
	  DECLARATIONS.CODE_OBJET_DYNAMIQUE( DECLARATIONS.ELEMENT_TABLEAU( DESIG_TYPE ), ( TREE_NIL, TREE_NIL ),
					 SUR_LE_TAS => FALSE, MUTABLE => TRUE );			-- gabarit aux defauts
	end if;
	PUT_LINE( tab & "SA" & tab & NIV & ", " & GAB );
	DECLARATIONS.CODE_INIT_IMPLICITE_TABLEAU( DESIG_TYPE, OBJ, LEN, PAS, GAB );
        end;
      elsif  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY  and then  DECLARATIONS.A_INIT_IMPLICITE_TYPE( DESIG_TYPE )  then
```

### CODE_ARRAY_AGGREGATE : TROU explicite (lot 28)

**Ancre**

```ada
      end loop;

    end	EMIT_AGG_AT_DEPTH;
	-----------------

  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  DECLARATIONS.EST_TABLEAU_DYNAMIQUE( TYPE_SPEC )  then				--| lot 27 : composants records dynamiques
      TROU( "CODE_ARRAY_AGGREGATE tableau de records dynamiques (lot 28)", TYPE_SPEC );
    end if;
```


## `expander-instructions.adb`

### CODE_ASSIGN / DESTINATION_INDEXED : composant record dynamique

**Ancre**

```ada

	EXPRESSIONS.CODE_INDEXED( DST_NAME );								-- @DST

	if  SRC_EXP.TY = DN_AGGREGATE  then
	  EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, INDEXED_TYPE );

```

**Bloc à insérer après l'ancre**

```ada
	elsif  CODI.EST_RECORD_DYNAMIQUE( INDEXED_TYPE )  then						--| lot 27 : composant record dynamique,
	  EXPRESSIONS.CODE_COPIE_RECORD_DYNAMIQUE( SRC_EXP, INDEXED_TYPE );				--| LEN = __TAILLE de la source, controle

```

