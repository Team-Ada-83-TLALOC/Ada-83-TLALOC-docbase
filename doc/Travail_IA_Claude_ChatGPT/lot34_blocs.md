# Lot 34 — Élaboration au type, variantes absentes, égalité à variantes, affectation contrôlée

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).

Six fichiers de `src/expander/` : `expander.adb`, `expander-utils.adb`, `expander-declarations.adb`,
`expander-declarations-types_decls.adb`, `expander-expressions.adb`, `expander-instructions.adb`. Ni le frontal ni le
runtime ne changent. Le patch `lot34.patch` s'applique sur l'état du lot 33 (`patch -p1`). Témoin : `elabd1`.

**1. Bornes et contraintes sans discriminant évaluées une fois, au type** (LRM 3.7, 3.6.1).
- *Bornes.* Dans `C : T (F (5) .. D)`, la borne `F (5)` ne référence pas de discriminant. Elle est évaluée une seule
  fois, à l'élaboration du record, et rangée dans `<record>.__BF_C` (`__BL_C` pour la borne haute). Avant ce lot,
  elle était réévaluée pour chaque objet.
  - Prédicat : `BORNE_ELABOREE` (UTILS). Un littéral reste réémis.
  - Émission : `ELABORER_BORNES` dans CODE_RECORD_DECL.
  - Lecture : `BORNE_DISCR_OU_TYPE` dans CODE_INIT_DESCRIPTEURS.
  - Un dérivé `TYPE D IS NEW R` lit les cellules de son parent (`RACINE_DISPOSITION` suit `SM_DERIVED`).
- *Contraintes.* Dans `C : R (D, F (3))`, l'expression `F (3)` est rangée de même dans `__DC_C_<discr>`
  (`DISCR_ELABORE`). Elle est lue par POSER_DISCRIMINANTS_COMPOSANT et par INIT_RECORD_A. Le contrôle reste fait à la
  création de l'objet.

**2. Compatibilité contrôlée à l'élaboration** (LRM 3.7.2). Les déclarations `SUBTYPE S IS CC (1)` et
`TYPE AC IS ACCESS CC (1)`, pour un record dynamique `CC`, construisent un objet d'essai puis l'abandonnent (`DROP`).
Une contrainte incompatible lève donc CONSTRAINT_ERROR à la déclaration.

**3. Variantes absentes non contrôlées** (LRM 3.7.3). Les composants d'une variante inactive ne sont pas contrôlés.
- `CODE_TEST_VARIANTE` empile 1 si la variante est active. `others` vaut « aucun choix des autres variantes ».
- Dans CODE_INIT_DESCRIPTEURS, PARCOURIR émet une voie active (contrôlée) et une voie inactive, où les bornes sont
  ramenées dans leur sous-type sans lever d'exception (`BORNER_COURANT`).
- CODE_POSER_COMPOSANTS_RECORDS ne pose que la variante active.
- Le gabarit d'un tableau de records dynamiques reçoit les valeurs implicites (`INITIALISER => TRUE`, trois sites).

**4. Égalité en présence de variantes** (LRM 4.5.2). La disposition additive laisse des zones mortes, donc un
BLKCMP global serait faux.
- Un tableau de records à variantes est comparé élément par élément.
- Un record sans variantes mais avec un composant à variantes passe par la voie champ par champ.
- Un champ record à variantes est comparé récursivement. Avant ce lot, ce cas levait PROGRAM_ERROR.

**5. Affectation contrôlée d'un record statique à discriminants** (LRM 5.2). Ce lot s'applique quand la destination
est contrainte : sous-type contraint, objet désigné, ou type sans discriminants par défaut.
- Les discriminants de la source sont comparés à ceux de la destination avant toute écriture (`RECORD_CONTROLE`,
  `COPIE_RECORD_CONTROLEE`).
- Un agrégat source est d'abord construit dans un temporaire de cadre.

**Hors lot** :
- c52008b : tableau dynamique de records dynamiques en composant ;
- c37213a/e et c37215a/e : opérande agrégat de taille non statique ;
- c37208a, c45264a.

**Résultats.** T1m 780 → 795, T2 783 → 798 : mêmes 15 gagnés (c37010b, c37206a, c37213b/c/d/f/g/h, c37215c/f/g/h, c52008a, c52009a/b), 0 perdu des deux côtés ; TROU 114 → 114. Point fixe T2 = T3 (8 617 968 octets, +105 Ko). Tous les témoins passent avec T1n et avec T2, plus `sub2` et `elabd1`.



## `expander-declarations-types_decls.adb`

### CODE_TYPE_DECL, branche DN_CONSTRAINED_ACCESS : objet d'essai (compatibilité de la contrainte du désigné)

**Ancre**

```ada
	EXPRESSIONS.ELABORER_DISCRIMINANTS( DES );
        end if;
        PUT_LINE( "end namespace" );
```

**Bloc à insérer après l'ancre**

```ada
	if  DES.TY = DN_CONSTRAINED_RECORD								--| lot 34 (LRM 3.7.2) : designe record
	  and then  CODI.EST_RECORD_DYNAMIQUE( DES )						--| dynamique contraint -- compatibilite
	then											--| controlee a l'elaboration du type
	  DECLARATIONS.CODE_OBJET_DYNAMIQUE( DES, LIST( D( SM_NORMALIZED_DSCRMT_S, DES ) ),
					     SUR_LE_TAS => FALSE );
	  PUT_LINE( tab & "DROP" );
	end if;
```

### COMPILE_ARRAY_TYPE_DIMENSION : gabarit initialisé (INITIALISER)

**Ancre**

```ada
	    end if;
	    if  E_TYPE.TY = DN_CONSTRAINED_RECORD  then
	      DECLARATIONS.CODE_OBJET_DYNAMIQUE( E_TYPE, LIST( D( SM_NORMALIZED_DSCRMT_S, E_TYPE ) ),
```

**Bloc à remplacer**

```ada
					 SUR_LE_TAS => FALSE );
```

**Bloc à insérer à la place**

```ada
					 SUR_LE_TAS => FALSE, INITIALISER => TRUE );
```

### CODE_RECORD_DECL, déclaration de TRAITER_LES_CHAMPS — nouveau : ELABORER_BORNES (locales UNE, DISCRS)

**Ancre**

```ada
			------------------
			TRAITER_LES_CHAMPS:
    declare
```

**Bloc à insérer après l'ancre**

```ada
		---------------
      procedure	ELABORER_BORNES	( CL : TREE )
      is		---------------
	DECL_S	: SEQ_TYPE;
	DECL	: TREE;
	ID_S	: SEQ_TYPE;
	ID	: TREE;
	VP	: TREE;
	VAR_S	: SEQ_TYPE;
	VAR_E	: TREE;

		---
	procedure	UNE	( COMP_ID :TREE;  IS_LAST :BOOLEAN;  NOM :STRING )
	is		---
	  IDX_S	: SEQ_TYPE;
	  IDX	: TREE;
	begin
	  if  CODI.BORNE_ELABOREE( COMP_ID, IS_LAST )  then
	    IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, D( SM_OBJ_TYPE, COMP_ID ) ) );
	    POP( IDX_S, IDX );
	    PUT_LINE( "VAR " & NOM & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & ", D" );
	    EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST );
	    PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & NOM & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) );
	  end if;
	end	UNE;
		---

		------
	procedure	DISCRS	( COMP_ID :TREE )						--| composant record : expressions de
	is		------							--| contrainte sans discriminant
	  C	: TREE;
	  EXPS	: SEQ_TYPE;
	  DS	: SEQ_TYPE;
	  DD	: TREE;
	  IDS	: SEQ_TYPE;
	  DI_ID	: TREE;
	  EXP	: TREE;
	begin
	  if  COMP_ID.TY /= DN_COMPONENT_ID  or else  REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )  then
	    return;
	  end if;
	  C := CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
	  if  C.TY /= DN_CONSTRAINED_RECORD  then
	    return;
	  end if;
	  EXPS := LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
	  DS := LIST( D( SM_DISCRIMINANT_S, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, C ) ) ) );
	  while  not IS_EMPTY( DS )  loop
	    POP( DS, DD );
	    IDS := LIST( D( AS_SOURCE_NAME_S, DD ) );
	    while  not IS_EMPTY( IDS )  and then  not IS_EMPTY( EXPS )  loop
	      POP( IDS, DI_ID );
	      POP( EXPS, EXP );
	      if  CODI.DISCR_ELABORE( COMP_ID, EXP )  then
		declare
		  NOM	:constant STRING	:= "__DC_" & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '_'
						   & PRINT_NAME( D( LX_SYMREP, DI_ID ) );
		begin
		  PUT_LINE( "VAR " & NOM & ", Q" );
		  EXPRESSIONS.CODE_EXP( EXP );						--| controle a la creation de l'objet
		  PUT_LINE( tab & "S" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, DI_ID ) ) & tab & LVL_STR & ", " & NOM );
		end;
	      end if;
	    end loop;
	  end loop;
	end	DISCRS;
		------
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
	      UNE( ID, FALSE, "__BF_" );
	      UNE( ID, TRUE,  "__BL_" );
	      DISCRS( ID );
	    end loop;
	  end if;
	end loop;
	VP := D( AS_VARIANT_PART, CL );
	if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	  VAR_S := LIST( D( AS_VARIANT_S, VP ) );
	  while  not IS_EMPTY( VAR_S )  loop
	    POP( VAR_S, VAR_E );
	    if  VAR_E.TY = DN_VARIANT  then
	      ELABORER_BORNES( D( AS_COMP_LIST, VAR_E ) );
	    end if;
	  end loop;
	end if;
      end	ELABORER_BORNES;
		---------------

```

### CODE_RECORD_DECL, corps de TRAITER_LES_CHAMPS : appel de ELABORER_BORNES

**Ancre**

```ada
        end if;
      end if;

```

**Bloc à insérer après l'ancre**

```ada
      if  D( SM_DERIVED, TYPE_SPEC ) = TREE_VOID  then						--| lot 34 : bornes sans discriminant
	ELABORER_BORNES( D( SM_COMP_LIST, TYPE_SPEC ) );						--| evaluees UNE fois, ici (derive :
      end if;											--| celles du parent)

```

### CODE_CONSTRAINED_RECORD_DECL : objet d'essai à l'élaboration du sous-type

**Ancre**

```ada

  PUT_LINE( "end namespace" );

```

**Bloc à remplacer**

```ada
  end	CODE_CONSTRAINED_RECORD_DECL;
	----------------------------

```

**Bloc à insérer à la place**

```ada
  if  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  and then  D( XD_SOURCE_NAME, TYPE_SPEC ) = TYPE_NAME		--| lot 34 (LRM 3.7.2) : compatibilite de la
    and then  CODI.EST_RECORD_DYNAMIQUE( BASE_REC )						--| contrainte d'un record dynamique controlee
  then												--| a l'elaboration du sous-type : objet d'essai
    DECLARATIONS.CODE_OBJET_DYNAMIQUE( TYPE_SPEC, LIST( D( SM_NORMALIZED_DSCRMT_S, TYPE_SPEC ) ),
				       SUR_LE_TAS => FALSE );
    PUT_LINE( tab & "DROP" );
  end if;

  end	CODE_CONSTRAINED_RECORD_DECL;
	----------------------------

```


## `expander-declarations.adb`

### COMPILE_ARRAY_VAR : gabarit initialisé (INITIALISER)

**Ancre**

```ada
	        PUT_LINE( "._GABARIT" );
	      else										--| non contraint : gabarit aux defauts,
	        CODE_OBJET_DYNAMIQUE( ELEMENT_TABLEAU( TYPE_SPEC ), ( TREE_NIL, TREE_NIL ),		--| controle maintenant (LRM 3.7.2)
```

**Bloc à remplacer**

```ada
				SUR_LE_TAS => FALSE, MUTABLE => TRUE );
```

**Bloc à insérer à la place**

```ada
				SUR_LE_TAS => FALSE, MUTABLE => TRUE, INITIALISER => TRUE );
```

### Après BASE_RECORD — nouveaux : RECORD_A_VARIANTES, CHAMP_A_VARIANTES, RACINE_DISPOSITION ; en-tête de POSER_DISCRIMINANTS_COMPOSANT (COMP_ID, OWNER)

**Ancre**

```ada
	-----------


```

**Bloc à remplacer**

```ada
			-----------------------------
  procedure		POSER_DISCRIMINANTS_COMPOSANT	( COMP_TYPE :TREE; OBJ_VAR :STRING; CONTROLER :BOOLEAN )
```

**Bloc à insérer à la place**

```ada
		--^^^^^^^^^^^^^^^^^^--
  function	  RECORD_A_VARIANTES	( T :TREE )	return BOOLEAN
  is		--------------------
	-- Lot 34 : record non represente a partie variante -- la disposition additive
	-- laisse des zones mortes : un BLKCMP de tableaux de tels records serait faux.
    R		: TREE		:= CODI.FULL_TYPE_VIEW( T );
    VP		: TREE;
  begin
    while  R.TY = DN_CONSTRAINED_RECORD  loop
      R := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, R ) );
    end loop;
    if  R.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( R )  then
      return  FALSE;
    end if;
    VP := D( AS_VARIANT_PART, D( SM_COMP_LIST, R ) );
    return  VP /= TREE_VOID  and then  VP /= TREE_NIL;

  end	RECORD_A_VARIANTES;
	------------------


		--^^^^^^^^^^^^^^^^^--
  function	  CHAMP_A_VARIANTES	( T :TREE )	return BOOLEAN
  is		-------------------
	-- Lot 34 : record SANS variantes dont un composant (liste racine) est un record a
	-- variantes : un BLKCMP total comparerait les zones mortes du composant.
    R		: TREE		:= CODI.FULL_TYPE_VIEW( T );
    DECL_S	: SEQ_TYPE;
    DECL	: TREE;
    ID_S	: SEQ_TYPE;
    ID		: TREE;
  begin
    while  R.TY = DN_CONSTRAINED_RECORD  loop
      R := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, R ) );
    end loop;
    if  R.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( R )  then
      return  FALSE;
    end if;
    DECL_S := LIST( D( AS_DECL_S, D( SM_COMP_LIST, R ) ) );
    while  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      if  DECL.TY /= DN_NULL_COMP_DECL  then
	ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	while  not IS_EMPTY( ID_S )  loop
	  POP( ID_S, ID );
	  if  RECORD_A_VARIANTES( D( SM_OBJ_TYPE, ID ) )  then
	    return  TRUE;
	  end if;
	end loop;
      end if;
    end loop;
    return  FALSE;

  end	CHAMP_A_VARIANTES;
	-----------------


			------------------
  function		RACINE_DISPOSITION	( T :TREE )			return TREE
  is			------------------
	--| Lot 34 : record qui porte la disposition (un derive TYPE D IS NEW R partage la
	--| liste des composants : ses cellules elaborees au type sont celles du parent)
    R			: TREE		:= BASE_RECORD( T );
  begin
    while  D( SM_DERIVED, R ) /= TREE_VOID  loop
      R := BASE_RECORD( D( SM_DERIVED, R ) );
    end loop;
    return  R;
  end	RACINE_DISPOSITION;
	------------------


			-----------------------------
  procedure		POSER_DISCRIMINANTS_COMPOSANT	( COMP_TYPE :TREE; OBJ_VAR :STRING; CONTROLER :BOOLEAN;
						  COMP_ID, OWNER :TREE := TREE_VOID )
```

### POSER_DISCRIMINANTS_COMPOSANT : valeur de discriminant élaborée au type (__DC_)

**Ancre**

```ada
	  end if;
	  POP( EXPS, EXP );
	end if;
```

**Bloc à remplacer**

```ada
	EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( COMP_TYPE, TREE_VOID, DISCR_ID, EXP );
```

**Bloc à insérer à la place**

```ada
	if  COMP_ID /= TREE_VOID  and then  CODI.DISCR_ELABORE( COMP_ID, EXP )  then		--| lot 34 : valeur elaboree au type
	  PUT( tab & CODI.OPER_LOAD_STR( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DISCR_ID ) ) ) & tab
	       & IMAGE( DI( CD_LEVEL, OWNER ) ) & ", " );
	  REGIONS_PATH( D( XD_SOURCE_NAME, OWNER ) );
	  PUT_LINE( TYPE_INFO_STR( OWNER ) & ".__DC_" & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '_'
		    & PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
	else
	  EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( COMP_TYPE, TREE_VOID, DISCR_ID, EXP );
	end if;
```

### Après POSER_DISCRIMINANTS_COMPOSANT — nouveau : CODE_TEST_VARIANTE (locales CHOIX_DE, DISCR)

**Ancre**

```ada
	-----------------------------


```

**Bloc à insérer après l'ancre**

```ada
			------------------
  procedure		CODE_TEST_VARIANTE	( VP, VAR_E, BASE :TREE;  OBJ_LVL_STR, OBJ_VAR :STRING )
  is			------------------
	--| Lot 34 : empile 1 si la variante VAR_E de la partie variante VP est ACTIVE dans
	--| l'objet (adresse dans OBJ_VAR du niveau OBJ_LVL_STR), 0 sinon.  Choix statiques
	--| (LRM 3.7.3) ; others : aucun choix des autres variantes ne convient.
    GOV_ID		: TREE		:= D( SM_DEFN, D( AS_NAME, VP ) );
    N			: NATURAL	:= 0;
    EST_OTHERS		: BOOLEAN	:= FALSE;

		-----------
    procedure	CHOIX_DE	( V :TREE )						--| OU des choix de la variante V
    is		-----------
      CHOICES	: SEQ_TYPE	:= LIST( D( AS_CHOICE_S, V ) );
      CH		: TREE;
      LO, HI_B	: INTEGER;
      OK		: BOOLEAN;

      procedure	DISCR
      is
      begin
	PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, GOV_ID ) ) & tab & OBJ_LVL_STR & ", " & OBJ_VAR & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
	PUT_LINE( TYPE_INFO_STR( BASE ) & "." & PRINT_NAME( D( LX_SYMREP, GOV_ID ) ) );
      end	DISCR;
    begin
      while  not IS_EMPTY( CHOICES )  loop
	POP( CHOICES, CH );
	if  CH.TY /= DN_CHOICE_OTHERS  then
	  EXPRESSIONS.BORNES_CHOIX( CH, LO, HI_B, OK );
	  if  not OK  then
	    TROU( "CODE_TEST_VARIANTE choix de variante non statique", CH );
	  end if;
	  DISCR;
	  if  LO = HI_B  then
	    PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( LO ) );
	    PUT_LINE( tab & "CEQ" );
	  else
	    PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( LO ) );
	    PUT_LINE( tab & "CLT" );
	    DISCR;
	    PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( HI_B ) );
	    PUT_LINE( tab & "CGT" );
	    PUT_LINE( tab & "OU" );
	    PUT_LINE( tab & "LI" & tab & "1" );
	    PUT_LINE( tab & "OUX" );
	  end if;
	  N := N + 1;
	  if  N >= 2  then
	    PUT_LINE( tab & "OU" );
	  end if;
	else
	  EST_OTHERS := TRUE;
	end if;
      end loop;
    end	CHOIX_DE;
		--------

  begin
    CHOIX_DE( VAR_E );
    if  EST_OTHERS  then									--| others : non ( choix des autres )
      declare
	VAR_S	: SEQ_TYPE	:= LIST( D( AS_VARIANT_S, VP ) );
	V	: TREE;
      begin
	N := 0;
	while  not IS_EMPTY( VAR_S )  loop
	  POP( VAR_S, V );
	  if  V.TY = DN_VARIANT  and then  V /= VAR_E  then
	    CHOIX_DE( V );
	  end if;
	end loop;
	if  N = 0  then
	  PUT_LINE( tab & "LI" & tab & "1" );
	else
	  PUT_LINE( tab & "LI" & tab & "1" );
	  PUT_LINE( tab & "OUX" );
	end if;
      end;
    end if;
  end	CODE_TEST_VARIANTE;
	------------------


```

### CODE_INIT_DESCRIPTEURS : variable BORNER_COURANT

**Ancre**

```ada
    OBJ_LVL_STR		:constant STRING	:= IMAGE( OBJ_LVL );
    OFS_VAR		:constant STRING	:= "__OFS" & NEW_LABEL;				-- deplacement courant (octets)
    BASE_NAME		: TREE;
```

**Bloc à insérer après l'ancre**

```ada
    BORNER_COURANT	: BOOLEAN		:= BORNER;					--| lot 34 : vrai aussi dans une variante ABSENTE
```

### CODE_INIT_DESCRIPTEURS, après DEPUIS_OBJET — nouveau : BORNE_DISCR_OU_TYPE

**Ancre**

```ada
    end	DEPUIS_OBJET;
	------------

```

**Bloc à insérer après l'ancre**

```ada
		-------------------
    procedure	BORNE_DISCR_OU_TYPE	( COMP_ID, IDX :TREE;  IS_LAST :BOOLEAN )
    is		-------------------
	-- Lot 34 : borne evaluee au type (cellule __BF_ / __BL_ du record qui porte la
	-- disposition : un derive lit celle de son parent), sinon dans l'objet courant.
      R		: TREE		:= RACINE_DISPOSITION( BASE_REC );
    begin
      if  CODI.BORNE_ELABOREE( COMP_ID, IS_LAST )  then
	PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, R ) ) & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, R ) );
	if  IS_LAST  then
	  PUT( TYPE_INFO_STR( R ) & ".__BL_" );
	else
	  PUT( TYPE_INFO_STR( R ) & ".__BF_" );
	end if;
	PUT_LINE( PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) );
      else
	EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST );
      end if;
    end	BORNE_DISCR_OU_TYPE;
	-------------------

```

### CODE_INIT_DESCRIPTEURS, UN_COMPOSANT : bornes lues au type, BORNER_COURANT

**Ancre**

```ada
	DANS_OBJET( COMP_ID, CODI.DESC_LST_1 );
        end;
      else
```

**Bloc à remplacer**

```ada
      -- FST_1, LST_1 : bornes evaluees dans l'objet courant
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
      DANS_OBJET( COMP_ID, CODI.DESC_FST_1 );
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
      DANS_OBJET( COMP_ID, CODI.DESC_LST_1 );
      end if;

      -- LRM 3.6.1 : intervalle NON VIDE -> bornes dans le sous-type d'indice
      -- du type tableau de base, sinon CONSTRAINT_ERROR
      if  BORNER  then
```

**Bloc à insérer à la place**

```ada
      -- FST_1, LST_1 : bornes evaluees dans l'objet courant ; une borne sans
      -- discriminant est celle evaluee au type (lot 34)
      BORNE_DISCR_OU_TYPE( COMP_ID, IDX, IS_LAST => FALSE );
      DANS_OBJET( COMP_ID, CODI.DESC_FST_1 );
      BORNE_DISCR_OU_TYPE( COMP_ID, IDX, IS_LAST => TRUE );
      DANS_OBJET( COMP_ID, CODI.DESC_LST_1 );
      end if;

      -- LRM 3.6.1 : intervalle NON VIDE -> bornes dans le sous-type d'indice
      -- du type tableau de base, sinon CONSTRAINT_ERROR
      if  BORNER_COURANT  then
```

### CODE_INIT_DESCRIPTEURS, UN_RECORD : discriminants élaborés, BORNER_COURANT

**Ancre**

```ada
	DANS_OBJET( COMP_ID, CODI.DESC_REC_OFS );
	PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & TMP & "_max" );
      else
```

**Bloc à remplacer**

```ada
	POSER_DISCRIMINANTS_COMPOSANT( COMP_TYPE, TMP & "_disp", CONTROLER => TRUE );
	CODE_INIT_DESCRIPTEURS( C_BASE, CODI.CUR_LEVEL, TMP & "_disp", BORNER );
```

**Bloc à insérer à la place**

```ada
	POSER_DISCRIMINANTS_COMPOSANT( COMP_TYPE, TMP & "_disp", CONTROLER => not BORNER_COURANT,
				       COMP_ID => COMP_ID, OWNER => RACINE_DISPOSITION( BASE_REC ) );
	CODE_INIT_DESCRIPTEURS( C_BASE, CODI.CUR_LEVEL, TMP & "_disp", BORNER_COURANT );
```

### CODE_INIT_DESCRIPTEURS, PARCOURIR : variante absente non contrôlée

**Ancre**

```ada
        VAR_S := LIST( D( AS_VARIANT_S, VP ) );
        while  not IS_EMPTY( VAR_S )  loop
	POP( VAR_S, VAR_E );
```

**Bloc à remplacer**

```ada
	if  VAR_E.TY = DN_VARIANT  then
	  PARCOURIR( D( AS_COMP_LIST, VAR_E ) );
```

**Bloc à insérer à la place**

```ada
	if  VAR_E.TY = DN_VARIANT  and then  BORNER_COURANT  then
	  PARCOURIR( D( AS_COMP_LIST, VAR_E ) );
	elsif  VAR_E.TY = DN_VARIANT  then							--| lot 34 (LRM 3.7.2, 3.7.3) : une variante
	  declare									--| ABSENTE n'est pas controlee : ses
	    INACTIF	:constant STRING	:= NEW_LABEL;					--| bornes y sont ramenees dans leur
	    FIN	:constant STRING	:= NEW_LABEL;					--| sous-type (disposition additive)
	  begin
	    CODE_TEST_VARIANTE( VP, VAR_E, BASE_REC, OBJ_LVL_STR, OBJ_VAR );
	    PUT_LINE( tab & "BF" & tab & INACTIF );
	    PARCOURIR( D( AS_COMP_LIST, VAR_E ) );
	    PUT_LINE( tab & "BRA" & tab & FIN );
	    PUT_LINE( INACTIF & ':' );
	    BORNER_COURANT := TRUE;
	    PARCOURIR( D( AS_COMP_LIST, VAR_E ) );
	    BORNER_COURANT := FALSE;
	    PUT_LINE( FIN & ':' );
	  end;
```

### CODE_POSER_COMPOSANTS_RECORDS, UN_RECORD : discriminants élaborés

**Ancre**

```ada
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CELL );
      CODI.POSER_REC_COURANT( OBJ_LVL, OBJ_VAR );						--| discriminant englobant : dans l'objet
      POSER_DISCRIMINANTS_COMPOSANT( COMP_TYPE, CELL,					--| contraint : controles faits au calcul
```

**Bloc à remplacer**

```ada
				     CONTROLER => COMP_TYPE.TY = DN_RECORD );			--| de taille ; mutable (lot 32) : ICI
```

**Bloc à insérer à la place**

```ada
				     CONTROLER => COMP_TYPE.TY = DN_RECORD,
				     COMP_ID => COMP_ID, OWNER => RACINE_DISPOSITION( BASE_REC ) );			--| de taille ; mutable (lot 32) : ICI
```

### CODE_POSER_COMPOSANTS_RECORDS, PARCOURIR : variante active seule

**Ancre**

```ada
	VAR_S := LIST( D( AS_VARIANT_S, VP ) );
	while  not IS_EMPTY( VAR_S )  loop
	  POP( VAR_S, VAR_E );
```

**Bloc à remplacer**

```ada
	  if  VAR_E.TY = DN_VARIANT  then
	    PARCOURIR( D( AS_COMP_LIST, VAR_E ) );
```

**Bloc à insérer à la place**

```ada
	  if  VAR_E.TY = DN_VARIANT  then							--| lot 34 : variante ACTIVE seule
	    declare
	      SAUT	:constant STRING	:= NEW_LABEL;
	    begin
	      CODE_TEST_VARIANTE( VP, VAR_E, BASE_REC, OBJ_LVL_STR, OBJ_VAR );
	      PUT_LINE( tab & "BF" & tab & SAUT );
	      PARCOURIR( D( AS_COMP_LIST, VAR_E ) );
	      PUT_LINE( SAUT & ':' );
	    end;
```

### CODE_OBJET_DYNAMIQUE : en-tête, paramètre INITIALISER

**Ancre**

```ada

			--------------------
  procedure		CODE_OBJET_DYNAMIQUE	( REC_TYPE :TREE; DSCRMT_EXP_S :SEQ_TYPE; SUR_LE_TAS :BOOLEAN;
```

**Bloc à remplacer**

```ada
						  MUTABLE :BOOLEAN := FALSE )
```

**Bloc à insérer à la place**

```ada
						  MUTABLE :BOOLEAN := FALSE;  INITIALISER :BOOLEAN := FALSE )
```

### CODE_OBJET_DYNAMIQUE : valeurs implicites du gabarit

**Ancre**

```ada
      CODE_POSER_COMPOSANTS_RECORDS( BASE_REC, CODI.CUR_LEVEL, TMP & "_obj" );
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  INITIALISER  and then  A_INIT_IMPLICITE( BASE_REC )  then				--| lot 34 : GABARIT d'un tableau de records
      PUT_LINE( "VAR " & TMP & "_ini, Q" );							--| dynamiques -- valeurs implicites posees
      PUT_LINE( tab & "DUP" );								--| avant les copies (evaluees une fois par
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & TMP & "_ini" );				--| gabarit, non par composant : ecart connu)
      CODE_INIT_IMPLICITE( REC_TYPE, TMP & "_ini" );
    end if;

```

### INIT_RECORD_A : en-tête (COMP_ID, OWNER)

**Ancre**

```ada


			-------------
```

**Bloc à remplacer**

```ada
  procedure		INIT_RECORD_A	( REC_TYPE :TREE;  OBJ_VAR :STRING )
```

**Bloc à insérer à la place**

```ada
  procedure		INIT_RECORD_A	( REC_TYPE :TREE;  OBJ_VAR :STRING;
					  COMP_ID, OWNER :TREE := TREE_VOID )				--| lot 34 : composant d'un record
```

### INIT_RECORD_A : valeur de discriminant élaborée au type (__DC_)

**Ancre**

```ada
	  PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, C_BASE ) ) )
		& "." & PRINT_NAME( D( LX_SYMREP, C_ID ) ) );
	  PUT_LINE( tab & "ADD" );
```

**Bloc à remplacer**

```ada
	  EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( C_TYPE, TREE_VOID, C_ID, C_EXP );		-- valeur elaboree d'un sous-type nomme
```

**Bloc à insérer à la place**

```ada
	  if  COMP_ID /= TREE_VOID  and then  CODI.DISCR_ELABORE( COMP_ID, C_EXP )  then		--| lot 34 : valeur elaboree au type
	    PUT( tab & CODI.OPER_LOAD_STR( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, C_ID ) ) ) & tab
		 & IMAGE( DI( CD_LEVEL, OWNER ) ) & ", " );						--| englobant
	    REGIONS_PATH( D( XD_SOURCE_NAME, OWNER ) );
	    PUT_LINE( TYPE_INFO_STR( OWNER ) & ".__DC_" & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & '_'
		      & PRINT_NAME( D( LX_SYMREP, C_ID ) ) );
	  else
	    EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( C_TYPE, TREE_VOID, C_ID, C_EXP );		-- valeur elaboree d'un sous-type nomme
	  end if;
```

### A_INIT_IMPLICITE, LISTE_A_INIT : composant record dynamique

**Ancre**

```ada
	      return TRUE;
	    end if;
	    CT := FULL_TYPE_VIEW( D( SM_OBJ_TYPE, I ) );
```

**Bloc à insérer après l'ancre**

```ada
	    if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( I )						--| lot 34 : composant record dynamique
	      and then  A_INIT_IMPLICITE( BASE_RECORD( CT ) )					--| (INIT_UN, lot 31) a valeurs implicites
	    then
	      return TRUE;
	    end if;
```

### CODE_INIT_IMPLICITE, INIT_UN : passage de COMP_ID et du record porteur

**Ancre**

```ada
	PUT_LINE( "VAR " & C_OBJ & ", Q" );							-- @donnees du composant
	ADR_COMPOSANT( COMP_STR );
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & C_OBJ );
```

**Bloc à remplacer**

```ada
	INIT_RECORD_A( C_TYPE, C_OBJ );
        end;

      elsif  C_TYPE.TY = DN_CONSTRAINED_ARRAY
```

**Bloc à insérer à la place**

```ada
	INIT_RECORD_A( C_TYPE, C_OBJ, COMP_ID, RACINE_DISPOSITION( REC_BASE ) );
        end;

      elsif  C_TYPE.TY = DN_CONSTRAINED_ARRAY
```


## `expander-expressions.adb`

### CODE_COMPOSITE_OPERATOR : égalité de tableaux de records à variantes élément par élément

**Ancre**

```ada

    TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, CONTEXT_TYPE );
    TYPE_STR	:constant STRING	:= TYPE_INFO_STR( CONTEXT_TYPE );
```

**Bloc à remplacer**

```ada
    DYN		: BOOLEAN		:= DECLARATIONS.EST_TABLEAU_DYNAMIQUE( CONTEXT_TYPE );		--| lot 28
```

**Bloc à insérer à la place**

```ada
    DYN		: BOOLEAN		:= DECLARATIONS.EST_TABLEAU_DYNAMIQUE( CONTEXT_TYPE )		--| lot 28
					   or else  DECLARATIONS.RECORD_A_VARIANTES( COMP_TYPE );			--| lot 34 : zones mortes
```

### CODE_RECORD_EQUALITY : record à composant à variantes, voie champ par champ

**Ancre**

```ada
        end;

      elsif  ( VP_ROOT = TREE_VOID  or else  VP_ROOT = TREE_NIL )
```

**Bloc à remplacer**

```ada
	and then  TROUS_DE_REMPLISSAGE( BASE )
```

**Bloc à insérer à la place**

```ada
	and then  ( TROUS_DE_REMPLISSAGE( BASE )
		    or else  DECLARATIONS.CHAMP_A_VARIANTES( BASE ) )				--| lot 34 : composant a variantes
```

### CODE_RECORD_EQUALITY, COMPARER.CHAMP : champ record à variantes comparé récursivement

**Ancre**

```ada
	      CODI.REGIONS_PATH( REC_NAME );  PUT_LINE( REC_STR & "." & F_STR );
	      PUT_LINE( tab & "CEQ" );

```

**Bloc à insérer après l'ancre**

```ada
	    elsif  F_TYPE.TY = DN_RECORD  and then  DECLARATIONS.RECORD_A_VARIANTES( F_TYPE )  then
	      declare									--| lot 34 : record a variantes --
		AV2	:constant STRING	:= AV & "_" & NEW_LABEL;			--| egalite 4.5.2 (variante active seule)
		BV2	:constant STRING	:= BV & "_" & NEW_LABEL;
	      begin
		PUT_LINE( "VAR" & tab & AV2 & ", Q" );
		PUT_LINE( "VAR" & tab & BV2 & ", Q" );
		ADR_CHAMP( AV );  PUT_LINE( tab & "SA  " & LVL & ", " & AV2 );
		ADR_CHAMP( BV );  PUT_LINE( tab & "SA  " & LVL & ", " & BV2 );
		CODE_RECORD_EQUALITY( """=""", TREE_VOID, TREE_NIL, F_TYPE, AV2, BV2 );
	      end;

```

### CODE_RECORD_EQUALITY, EMIT_FIELD_CMP : champ record à variantes comparé récursivement

**Ancre**

```ada
	      SUB_NAME	: TREE		:= D( XD_SOURCE_NAME, F_TYPE );
	      SUB_STR	:constant STRING	:= TYPE_INFO_STR( F_TYPE );
	    begin
```

**Bloc à remplacer**

```ada
	      if  SUB_VP /= TREE_VOID  and then  SUB_VP /= TREE_NIL  then
	        PUT_LINE( "; CODE_RECORD_EQUALITY : champ record a variantes imbrique non supporte" );
	        raise PROGRAM_ERROR;
```

**Bloc à insérer à la place**

```ada
	      if  SUB_VP /= TREE_VOID  and then  SUB_VP /= TREE_NIL  then		--| lot 34 : recursion (cellules)
		declare
		  CA	:constant STRING	:= "__EQV" & NEW_LABEL;
		  CB	:constant STRING	:= "__EQW" & NEW_LABEL;
		begin
		  PUT_LINE( "VAR " & CA & ", Q" );
		  PUT_LINE( "VAR " & CB & ", Q" );
		  PUT_LINE( tab & "LA  " & LVL & ", " & A_VAR );
		  PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );    NEW_LINE;
		  PUT_LINE( tab & "SA  " & LVL & ", " & CA );
		  PUT_LINE( tab & "LA  " & LVL & ", " & B_VAR );
		  PUT( tab & "LVA" & tab & ", " );  PATH_FIELD( F_STR );    NEW_LINE;
		  PUT_LINE( tab & "SA  " & LVL & ", " & CB );
		  CODE_RECORD_EQUALITY( """=""", TREE_VOID, TREE_NIL, F_TYPE, CA, CB );
		  PUT_LINE( tab & "ET" );
		end;
		return;
```

### CODE_SUBTYPE_ALLOCATOR : gabarit initialisé (INITIALISER)

**Ancre**

```ada
	  PUT_LINE( DESIG_STR & "._GABARIT" );
	else
	  DECLARATIONS.CODE_OBJET_DYNAMIQUE( DECLARATIONS.ELEMENT_TABLEAU( DESIG_TYPE ), ( TREE_NIL, TREE_NIL ),
```

**Bloc à remplacer**

```ada
					 SUR_LE_TAS => FALSE, MUTABLE => TRUE );			-- gabarit aux defauts
	end if;
	PUT_LINE( tab & "SA" & tab & NIV & ", " & GAB );
	DECLARATIONS.CODE_INIT_IMPLICITE_TABLEAU( DESIG_TYPE, OBJ, LEN, PAS, GAB );
```

**Bloc à insérer à la place**

```ada
					 SUR_LE_TAS => FALSE, MUTABLE => TRUE, INITIALISER => TRUE );	-- gabarit aux defauts
	end if;
	PUT_LINE( tab & "SA" & tab & NIV & ", " & GAB );
	DECLARATIONS.CODE_INIT_IMPLICITE_TABLEAU( DESIG_TYPE, OBJ, LEN, PAS, GAB );
```


## `expander-instructions.adb`

### Après CODE_CODE — nouveaux : RECORD_CONTROLE, COPIE_RECORD_CONTROLEE (locale CHAMP)

**Ancre**

```ada
	---------


```

**Bloc à insérer après l'ancre**

```ada
			---------------
  function		RECORD_CONTROLE	( REC_TYPE :TREE;  SOUS_TYPE_CONTRAINT :BOOLEAN )	return BOOLEAN
  is			---------------
	--| Lot 34 (LRM 5.2) : affectation a un record STATIQUE a discriminants dont la
	--| destination est CONTRAINTE (sous-type contraint, objet designe, ou type sans
	--| defauts) : les discriminants de la valeur doivent etre ceux de la destination.
    BASE	: TREE	:= CODI.FULL_TYPE_VIEW( REC_TYPE );
  begin
    return  CODI.CHECKS_ENABLED
      and then  BASE.TY = DN_RECORD
      and then  not CODI.EST_RECORD_DYNAMIQUE( BASE )
      and then  not IS_EMPTY( LIST( D( SM_DISCRIMINANT_S, BASE ) ) )
      and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( BASE )
      and then  ( SOUS_TYPE_CONTRAINT  or else  not CODI.A_DISCRIMINANTS_PAR_DEFAUT( BASE ) );
  end	RECORD_CONTROLE;
	---------------


			----------------------
  procedure		COPIE_RECORD_CONTROLEE	( SRC_EXP, REC_TYPE :TREE )
  is			----------------------
	--| Lot 34 : pile = @DST.  Source (agregat : temporaire de cadre) ; discriminants
	--| egaux, sinon CONSTRAINT_ERROR avant toute ecriture ; copie de .size octets.
    N	:constant STRING	:= NEW_LABEL;
    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    DST	:constant STRING	:= "__RDD" & N;
    SRC	:constant STRING	:= "__RDS" & N;
    TMP	:constant STRING	:= "__RDT" & N;
    BASE	: TREE		:= CODI.FULL_TYPE_VIEW( REC_TYPE );
    DECL_S	: SEQ_TYPE;
    DECL	: TREE;
    ID_S	: SEQ_TYPE;
    ID	: TREE;

    procedure	CHAMP	( V :STRING;  DISCR :TREE )
    is
    begin
      PUT( tab & CODI.OPER_LOADI_STR( D( SM_OBJ_TYPE, DISCR ) ) & tab & LVL & ", " & V & ", " );
      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, BASE ) ) ) & "."
    	    & PRINT_NAME( D( LX_SYMREP, DISCR ) ) );
    end	CHAMP;
  begin
    PUT_LINE( "VAR " & DST & ", Q" );
    PUT_LINE( "VAR " & SRC & ", Q" );
    PUT_LINE( tab & "SA" & tab & LVL & ", " & DST );
    if  SRC_EXP.TY = DN_AGGREGATE  then							--| agregat : temporaire de cadre
      PUT( "VAR " & TMP & "__dat, " );
      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, BASE ) ) ) & ".size" );
      PUT_LINE( tab & "LVA" & tab & LVL & ", " & TMP & "__dat" );
      EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, REC_TYPE );
      PUT_LINE( tab & "LVA" & tab & LVL & ", " & TMP & "__dat" );
    else
      EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );
    end if;
    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC );
    DECL_S := LIST( D( SM_DISCRIMINANT_S, BASE ) );
    while  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
      while  not IS_EMPTY( ID_S )  loop
        POP( ID_S, ID );
        CHAMP( DST, ID );
        CHAMP( SRC, ID );
        PUT_LINE( tab & "CNE" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      end loop;
    end loop;
    PUT_LINE( tab & "LA" & tab & LVL & ", " & DST );
    PUT( tab & "LI" & tab );
    CODI.REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
    PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, BASE ) ) ) & ".size" );
    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC );
    PUT_LINE( tab & "BLKMOV" );
  end	COPIE_RECORD_CONTROLEE;
	----------------------


```

### CODE_ASSIGN, destination DN_ALL record : copie contrôlée

**Ancre**

```ada

	EXPRESSIONS.CODE_OBJECT_ADDRESS( DST_NAME );							-- @objet designe

```

**Bloc à remplacer**

```ada
	if  DST_TYPE.TY = DN_RECORD  then
```

**Bloc à insérer à la place**

```ada
	if  DST_TYPE.TY = DN_RECORD  and then  RECORD_CONTROLE( DST_TYPE, TRUE )  then		--| lot 34 : objet designe, contraint
	  COPIE_RECORD_CONTROLEE( SRC_EXP, DST_TYPE );
	elsif  DST_TYPE.TY = DN_RECORD  then
```

### CODE_ASSIGN, DESTINATION_USED_OBJECT_ID record : copie contrôlée

**Ancre**

```ada
	    end if;
	    PUT_LINE( tab & "LA" );									-- @DST (adresse des data)

```

**Bloc à remplacer**

```ada
	    if  SRC_EXP.TY = DN_AGGREGATE  then
	      EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, REC_TYPE );

	    elsif  CODI.EST_RECORD_DYNAMIQUE( REC_TYPE )  then						--| option B : LEN = __TAILLE de la source
```

**Bloc à insérer à la place**

```ada
	    if  RECORD_CONTROLE( REC_TYPE, NAME_TYPE.TY = DN_CONSTRAINED_RECORD )  then		--| lot 34 (LRM 5.2)
	      COPIE_RECORD_CONTROLEE( SRC_EXP, REC_TYPE );

	    elsif  SRC_EXP.TY = DN_AGGREGATE  then
	      EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, REC_TYPE );

	    elsif  CODI.EST_RECORD_DYNAMIQUE( REC_TYPE )  then						--| option B : LEN = __TAILLE de la source
```


## `expander-utils.adb`

### Avant EST_COMPOSANT_RECORD_DYNAMIQUE — nouveaux : BORNE_ELABOREE, DISCR_ELABORE

**Ancre**

```ada
	-----------------------


```

**Bloc à remplacer**

```ada
		--^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^--
  function	  EST_COMPOSANT_RECORD_DYNAMIQUE	( COMP_ID :TREE )	return BOOLEAN
  is		--------------------------------
```

**Bloc à insérer à la place**

```ada
		--^^^^^^^^^^^^^^--
  function	  BORNE_ELABOREE	( COMP_ID :TREE;  IS_LAST :BOOLEAN )	return BOOLEAN
  is		----------------
	-- Lot 34 (LRM 3.7, 3.6.1) : composant tableau dependant d'un discriminant
	-- (C : T (F .. D)) -- une borne qui ne reference PAS de discriminant est evaluee
	-- UNE fois, a l'elaboration du type record, et rangee dans <record>.__BF_C
	-- (__BL_C pour la borne haute) ; un litteral reste re-emis.
    T		: TREE;
    IDX_S	: SEQ_TYPE;
    IDX		: TREE;
    RNG		: TREE;
    EXP		: TREE;
  begin
    if  not EST_COMPOSANT_DISCR( COMP_ID )  then
      return  FALSE;
    end if;
    T := D( SM_OBJ_TYPE, COMP_ID );
    IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, T ) );
    POP( IDX_S, IDX );
    RNG := D( SM_RANGE, IDX );
    if  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE  then
      return  FALSE;
    end if;
    if  IS_LAST  then  EXP := D( AS_EXP2, RNG );  else  EXP := D( AS_EXP1, RNG );  end if;
    return  EXP.TY /= DN_NUMERIC_LITERAL  and then  not CONTIENT_DISCRIMINANT( EXP );

  end	BORNE_ELABOREE;
	--------------




		--^^^^^^^^^^^^^--
  function	  DISCR_ELABORE	( COMP_ID, EXP :TREE )	return BOOLEAN
  is		---------------
	-- Lot 34 (LRM 3.7) : expression de la contrainte de discriminants d'un composant
	-- record dynamique (C : R (D, F)) qui ne reference pas de discriminant : evaluee
	-- UNE fois a l'elaboration du type englobant, rangee dans <record>.__DC_C_<discr>.
  begin
    return  COMP_ID.TY = DN_COMPONENT_ID
      and then  FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) ).TY = DN_CONSTRAINED_RECORD
      and then  MARQUE_ALIGNEMENT( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) ) ) /= 1
      and then  EXP.TY /= DN_NUMERIC_LITERAL
      and then  not CONTIENT_DISCRIMINANT( EXP );

  end	DISCR_ELABORE;
	-------------


		--^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^--
  function	  EST_COMPOSANT_RECORD_DYNAMIQUE	( COMP_ID :TREE )	return BOOLEAN
  is		--------------------------------
```


## `expander.adb`

### Spécification de CODI : BORNE_ELABOREE, DISCR_ELABORE

**Ancre**

```ada
    function  EST_COMPOSANT_REGULIER	( COMP_ID :TREE )			return BOOLEAN;			--| bornes non statiques elaborees au TYPE (marque)
    function  EST_COMPOSANT_DYNAMIQUE	( COMP_ID :TREE )			return BOOLEAN;			--| composant tableau contraint par un discriminant
    function  EST_RECORD_DYNAMIQUE	( REC_TYPE :TREE )		return BOOLEAN;			--| record (vue quelconque) a composant(s) dynamique(s)
```

**Bloc à insérer après l'ancre**

```ada
    function  BORNE_ELABOREE	( COMP_ID :TREE;  IS_LAST :BOOLEAN )	return BOOLEAN;		--| lot 34 : borne d'un composant dependant d'un
												--| discriminant, SANS discriminant : evaluee au type
    function  DISCR_ELABORE	( COMP_ID, EXP :TREE )		return BOOLEAN;			--| lot 34 : expression de contrainte d'un composant
												--| record, SANS discriminant : evaluee au type
```

### Spécification de DECLARATIONS : CODE_OBJET_DYNAMIQUE, paramètre INITIALISER

**Ancre**

```ada
				  BORNER :BOOLEAN := FALSE );		--| option B : descripteurs et __TAILLE de l'objet
												--| dont l'adresse est dans la variable OBJ_VAR
    procedure CODE_OBJET_DYNAMIQUE	( REC_TYPE :TREE; DSCRMT_EXP_S :SEQ_TYPE; SUR_LE_TAS :BOOLEAN;
```

**Bloc à remplacer**

```ada
				  MUTABLE :BOOLEAN := FALSE );						--| option B : pile -> @objet neuf (discriminants de
```

**Bloc à insérer à la place**

```ada
				  MUTABLE :BOOLEAN := FALSE;  INITIALISER :BOOLEAN := FALSE );						--| option B : pile -> @objet neuf (discriminants de
```

### Spécification de DECLARATIONS : RECORD_A_VARIANTES, CHAMP_A_VARIANTES

**Ancre**

```ada
												--| dont l'adresse est dans OBJ_VAR (discriminants poses)
    function  ELEMENT_TABLEAU	( T :TREE )		return TREE;				--| lot 27 : type des composants d'un tableau
    function  EST_TABLEAU_DYNAMIQUE	( T :TREE )		return BOOLEAN;				--| lot 27 : composants records dynamiques
```

**Bloc à insérer après l'ancre**

```ada
    function  CHAMP_A_VARIANTES	( T :TREE )		return BOOLEAN;				--| lot 34 : record a composant record a variantes
    function  RECORD_A_VARIANTES	( T :TREE )		return BOOLEAN;				--| lot 34 : record (non represente) a partie variante
```

