# Étape 3 — records à discriminants, option B

Suite et fin de l'étape 2 : objets non contraints (taille maximale), résultats de fonction, contrôles de discriminants.

À appliquer après `etape2_discriminants.patch`. Le patch `etape3_discriminants.patch` contient les mêmes changements.

## Ce que fait l'étape 3

**Objets non contraints à défauts (mutables).** Exemple : `X : REC;` avec `REC (N : INT := 2)`.
- L'objet reçoit un bloc de taille maximale. Cette taille est le maximum de `__TAILLE` sur les 2^k combinaisons des bornes FIRST/LAST des sous-types de discriminants (k ≤ 4).
- `__MUTABLE` vaut 1.
- L'affectation d'une valeur dont les discriminants diffèrent est alors permise : pas de contrôle, la copie prend la taille de la source, et le drapeau de la destination est conservé.
- Les agrégats affectés ne contrôlent pas les discriminants d'une destination mutable.

**Résultats de fonction record dynamiques.**
- L'appelé construit l'objet sur sa propre co-pile. Il sort par `UNLINK` au lieu de `UNLINKR`, donc l'objet survit au retour.
- L'appelant reçoit un doublet vide que l'appelé remplit.

**`'CONSTRAINED`.**
- Formel `in out` / `out` : lit `__MUTABLE` de l'actuel, donc la valeur exacte.
- Formel `in` : TRUE (LRM 3.7.4 : un formel in est une constante).

**Contrôles ajoutés.**
- *Composant dynamique (LRM 3.6.1)* : un intervalle non vide doit avoir ses bornes dans le sous-type d'indice du type tableau de base. Sinon CONSTRAINT_ERROR à l'élaboration de l'objet. Exemple : `A : ARR (D .. 5)` avec `ARR` indexé par POSITIVE et `D = 0`.
- *Taille d'un composant* : au-delà de 64 Mio (`LIMITE_COMPOSANT`), STORAGE_ERROR.
- *Défauts* : un défaut de composant scalaire et un défaut de discriminant sont contrôlés contre leur sous-type.
- *Composant record contraint* : un composant comme `A : R (P => D)` reçoit enfin ses discriminants, contrôlés contre leur sous-type. Auparavant ils n'étaient pas écrits du tout, même pour une contrainte statique.
- *Paramètres (LRM 6.4.1)* : pour un formel de sous-type record contraint, les discriminants de l'actuel doivent égaler ceux de la contrainte, quel que soit le mode.

**Corrections rencontrées en chemin.**
- *Sous-type record contraint nommé* : un objet `X : S5;` (avec `SUBTYPE S5 IS S (5);`) ne s'assemblait pas, car le symbole `_S5.SIZ__` était introuvable. Ce défaut est antérieur à l'option B. La vue contrainte exporte désormais l'alias `SIZ__`.
- *Actuel agrégat d'un record dynamique* : il est construit par `CODE_OBJET_DYNAMIQUE`.
- *Littéral chaîne dans un agrégat de record dynamique* : il reçoit un nom unique. Auparavant, `A, B : T := agrégat` dupliquait l'étiquette STR.
- *Égalité* : une base privée est remplacée par sa vue complète.
- *TAILLE_MAX* : l'expression `0 .. 2 ** NB - 1` est remplacée par une boucle de doublement. Le front-end de TLALOC refuse `2 ** NB` dans un intervalle NATURAL (« DÉSACCORD DE TYPE »), alors que GNAT l'accepte. Ce point n'a été vu qu'à l'autocompilation.

**Reste un TROU explicite.**
- Tableaux de records dynamiques.
- Égalité de records dynamiques à variantes.

## Validation

**Témoins.** Tous passent avec T1m (gnat) :
- `discr1` à `discr9` ;
- `dflt1` : contrôles des défauts et discriminants de composants.

`discr7`, `discr8`, `discr9` et `dflt1` passent aussi compilés par T2.

**Campagne ACVC complète, comparée à l'étape 2.**
- PASSED : 513 → **521**, soit 8 gagnés : c37108b, c43104a, c45271a, c45273a, c62006a, c64104b, c64106d, c85007a.
- **0 perdu**.
- TROU : 193 → 184.

**Autocompilation.**
- T1m compile TLALOC entier, ce qui donne T2.
- T2 se recompile et donne T3, identique octet pour octet à T2 (point fixe).

**Tests qui ne sont plus masqués par le TROU « non contraint » et échouent pour une autre raison.** Ces familles sont hors discriminants.
- *Bornes des sous-agrégats tableau (LRM 4.3.2)* : c43004b, c32117a (D). Par exemple, `(1 => 1, 2 => 2, 3 => 3)` pour un composant `(2 .. 4)` devrait lever CONSTRAINT_ERROR, et ce n'est pas le cas non plus pour les tableaux statiques. Prochain site naturel côté agrégats.
- *Tableaux à 2 dimensions et bornes nulles* : c64106a, partie D. Les parties A à C, qui portent sur les discriminants, passent.
- *CD_LEVEL des génériques* : c34006j, cc1204a. Famille connue.
- *Alias en avant de TARGET_CODE (vue contrainte d'un type privé)* : c32113a. Famille connue cc3605a et c46053a.

## Changements, fichier par fichier

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).

## `expander.adb`

### Spécification UTILS — LIMITE_COMPOSANT

**Ancre**

```ada
    DESC_SIZ			: constant		:= 0;						--| deplacements dans un descripteur (octets)
    DESC_COMP_SIZ			: constant		:= 4;
    DESC_FST_1			: constant		:= 8;
    DESC_LST_1			: constant		:= 12;
    DESC_OFS			: constant		:= 16;
    DESC_TAILLE			: constant		:= 20;						--| taille d'un descripteur
```

**Bloc à insérer après l'ancre**

```ada
    LIMITE_COMPOSANT		: constant		:= 64 * 1024 * 1024;				--| octets ; au-dela : STORAGE_ERROR (taille
												--| max d'un discriminant NATURAL...)
```

### Spécification DECLARATIONS — CODE_OBJET_DYNAMIQUE (paramètre MUTABLE)

**Ancre**

```ada
    procedure CODE_PACKAGE_DECL	( PACKAGE_DECL :TREE );
    procedure CODE_HEADER		( HEADER :TREE );
    procedure CODE_PACKAGE_SPEC	( PACKAGE_SPEC :TREE );
    procedure CODE_GENERIC_DECL	( GENERIC_DECL :TREE );
    procedure CODE_INIT_DESCRIPTEURS	( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING );		--| option B : descripteurs et __TAILLE de l'objet
												--| dont l'adresse est dans la variable OBJ_VAR
```

**Bloc à remplacer**

```ada
    procedure CODE_OBJET_DYNAMIQUE	( REC_TYPE :TREE; DSCRMT_EXP_S :SEQ_TYPE; SUR_LE_TAS :BOOLEAN );	--| option B : pile -> @objet neuf (discriminants de
												--| DSCRMT_EXP_S, descripteurs, bloc de __TAILLE octets)
```

**Bloc à insérer à la place**

```ada
    procedure CODE_OBJET_DYNAMIQUE	( REC_TYPE :TREE; DSCRMT_EXP_S :SEQ_TYPE; SUR_LE_TAS :BOOLEAN;
				  MUTABLE :BOOLEAN := FALSE );						--| option B : pile -> @objet neuf (discriminants de
												--| DSCRMT_EXP_S, descripteurs, bloc de __TAILLE
												--| octets ; MUTABLE : bloc de taille MAXIMALE)
```


## `expander-utils.adb`

### EXIT_UNLINK_MNEMONIC — résultat record dynamique : UNLINK

**Ancre**

```ada
    RESULT_TS := D( SM_TYPE_SPEC, D( SM_DEFN, LAST_OF_SELECTED( D( AS_NAME, HEADER ) ) ) );
    if  RESULT_TS = TREE_VOID  or else  RESULT_TS = TREE_NIL  then
      return "UNLINK";										-- non prouvable : garder
    end if;
    RESULT_TS := FULL_TYPE_VIEW( RESULT_TS );

```

**Bloc à insérer après l'ancre**

```ada
    if  EST_RECORD_DYNAMIQUE( RESULT_TS )  then							-- option B, etape 3 : l'appele alloue le
      return "UNLINK";										-- resultat sur SA co-pile (contrat d'evasion)
    end if;

```


## `expander-declarations-types_decls.adb`

### CODE_RECORD_DECL — champs cachés __TAILLE et __MUTABLE

**Ancre**

```ada

    begin
      TRAITER_COMP_LIST( D( SM_COMP_LIST, TYPE_SPEC ) );

      if  IS_STATIC  and then  EST_DYNAMIQUE  then
        PUT_LINE( "STATOFS __TAILLE, 4, 4" );								--| taille totale de l'OBJET (octets)
```

**Bloc à remplacer**

```ada
        STATIC_SIZE := ( ( STATIC_SIZE + 31 ) / 32 ) * 32 + 32;
```

**Bloc à insérer à la place**

```ada
        PUT_LINE( "STATOFS __MUTABLE, 4, 4" );								--| /= 0 : objet NON CONTRAINT (taille max,
        STATIC_SIZE := ( ( STATIC_SIZE + 31 ) / 32 ) * 32 + 64;						--| discriminants modifiables, LRM 3.7.1)
```

### CODE_CONSTRAINED_RECORD_DECL — alias SIZ__

**Ancre**

```ada
  PUT_LINE( ".use__info" );

  PUT( "SIZ = " );
  EMIT_BASE_PREFIX;
  PUT_LINE( ".SIZ__" );

```

**Bloc à insérer après l'ancre**

```ada
  PUT( "SIZ__ = " );								-- objet d'un sous-type NOMME :
  EMIT_BASE_PREFIX;								-- COMPILE_RECORD_VAR lit <sous-type>.SIZ__
  PUT_LINE( ".SIZ__" );

```


## `expander-declarations.adb`

### COMPILE_RECORD_VAR — OBJET_MUTABLE

**Ancre**

```ada
        VC_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, VC_NAME ) );
        INIT_EXP		: TREE		:= D( SM_INIT_EXP, VC_NAME );
        LVL		: LEVEL_NUM	renames CODI.CUR_LEVEL;
        LVL_STR		:constant STRING	:= IMAGE( LVL );
        TYPE_NAME		: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
        TYPE_NAME_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
```

**Bloc à remplacer**

```ada

      begin
        if  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )						--| option B : objet NON CONTRAINT = variable d'un
        and then  TYPE_SPEC.TY /= DN_CONSTRAINED_RECORD						--| type a defauts : sa taille est le MAXIMUM
        and then  ( INIT_EXP = TREE_VOID							--| (etape 3).  Une constante, ou une variable
		  or else  ( VC_NAME.TY /= DN_CONSTANT_ID						--| initialisee d'un type sans defauts, est
			   and then  CODI.A_DISCRIMINANTS_PAR_DEFAUT( TYPE_SPEC ) ) )			--| contrainte par sa valeur (LRM 3.7.2).
        then
	CODI.TROU( "COMPILE_RECORD_VAR record dynamique non contraint (taille max : etape 3)", VC_NAME );
        end if;
```

**Bloc à insérer à la place**

```ada
        OBJET_MUTABLE	: BOOLEAN;

      begin
        OBJET_MUTABLE := CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )					--| option B : objet NON CONTRAINT = variable d'un
		   and then  TYPE_SPEC.TY /= DN_CONSTRAINED_RECORD					--| type a defauts : taille MAXIMALE, discriminants
		   and then  VC_NAME.TY /= DN_CONSTANT_ID						--| modifiables (etape 3).  Une constante, ou une
		   and then  CODI.A_DISCRIMINANTS_PAR_DEFAUT( TYPE_SPEC );				--| variable initialisee d'un type sans defauts, est
											--| contrainte par sa valeur (LRM 3.7.2).
```

### COMPILE_RECORD_VAR — initialisation d'un objet mutable

**Ancre**

```ada
			--| Option B : objet dynamique INITIALISE.
			--| Agregat : objet neuf dont les discriminants sont ceux de l'agregat
			--| (tete de SM_NORMALIZED_COMP_S), puis remplissage complet.
			--| Expression : copie integrale (__TAILLE de la SOURCE) -- les OFS
			--| des descripteurs sont relatifs, la copie est donc coherente.
			--| (Controle de discriminants, LRM 4.6/5.2 : a faire.)
```

**Bloc à remplacer**

```ada
	if  INIT_EXP.TY = DN_AGGREGATE  then
```

**Bloc à insérer à la place**

```ada
	if  OBJET_MUTABLE  then
			--| Etape 3 : variable NON CONTRAINTE initialisee -- objet de taille
			--| maximale aux discriminants par defaut, puis AFFECTATION de la
			--| valeur (discriminants libres : ni controle, ni taille figee).
	  CODE_OBJET_DYNAMIQUE( TYPE_SPEC, ( TREE_NIL, TREE_NIL ), SUR_LE_TAS => FALSE, MUTABLE => TRUE );
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	  if  INIT_EXP.TY = DN_AGGREGATE  then
	    EXPRESSIONS.CODE_AGGREGATE( INIT_EXP, TYPE_SPEC );
	  else
	    EXPRESSIONS.CODE_COPIE_RECORD_DYNAMIQUE( INIT_EXP, TYPE_SPEC );
	  end if;

	elsif  INIT_EXP.TY = DN_AGGREGATE  then
```

### COMPILE_RECORD_VAR — objet initialisé par expression : __MUTABLE := 0

**Ancre**

```ada
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );			-- @DST
	    PUT( tab & "LID" & tab & LVL_STR & ", " & SRC & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );					-- LEN
	    PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & SRC );					-- @SRC
	    PUT_LINE( tab & "BLKMOV" );
```

**Bloc à insérer après l'ancre**

```ada
	    PUT_LINE( tab & "LI" & tab & "0" );								-- objet CONTRAINT, meme si la
	    PUT( tab & "SID" & tab & LVL_STR & ", " & VC_STR & "_disp, " );				-- source etait mutable
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__MUTABLE" );
```

### COMPILE_RECORD_VAR — contrôle de gamme des discriminants par défaut

**Ancre**

```ada
		      CODI.REGIONS_PATH( VC_NAME );
		      PUT( VC_STR & "_disp, " );

		      CODI.REGIONS_PATH( BASE_NAME );
		      PUT_LINE( BASE_STR & "." & PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
		      EXPRESSIONS.CODE_EXP( DSCRMT_EXP );
```

**Bloc à insérer après l'ancre**

```ada
		      EXPRESSIONS.CODE_RANGE_CHECK( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DISCR_ID ) ) );	-- LRM 3.7.2 : valeur dans le sous-type
```

### COMPILE_RECORD_VAR — objet mutable sans initialisation

**Ancre**

```ada
	end;

				-- Option B : record a composants dynamiques.  La partie
				-- statique (discriminants poses) est dans __dat ; on calcule
				-- descripteurs et __TAILLE, puis on reloge l'objet dans un
				-- bloc co-pile de __TAILLE octets (copie de la partie statique).
```

**Bloc à remplacer**

```ada
	if  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then
	  declare
	    BASE_REC	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) );
	    BASE_NAME	: TREE		:= D( XD_SOURCE_NAME, BASE_REC );
	    BASE_STR	:constant STRING	:= TYPE_INFO_STR( BASE_REC );
	  begin
	    CODE_INIT_DESCRIPTEURS( TYPE_SPEC, LVL, VC_STR & "_disp" );
```

**Bloc à insérer à la place**

```ada
	if  OBJET_MUTABLE  then
			--| Etape 3 : variable NON CONTRAINTE -- bloc de taille maximale,
			--| discriminants par defaut, __MUTABLE = 1.
	  CODE_OBJET_DYNAMIQUE( TYPE_SPEC, ( TREE_NIL, TREE_NIL ), SUR_LE_TAS => FALSE, MUTABLE => TRUE );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );

	elsif  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then
	  declare
	    BASE_REC	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) );
	    BASE_NAME	: TREE		:= D( XD_SOURCE_NAME, BASE_REC );
	    BASE_STR	:constant STRING	:= TYPE_INFO_STR( BASE_REC );
	  begin
	    CODE_INIT_DESCRIPTEURS( TYPE_SPEC, LVL, VC_STR & "_disp" );
	    PUT_LINE( tab & "LI" & tab & "0" );								-- objet CONTRAINT
	    PUT( tab & "SID" & tab & LVL_STR & ", " & VC_STR & "_disp, " );
	    REGIONS_PATH( BASE_NAME );
	    PUT_LINE( BASE_STR & ".__MUTABLE" );
```

### COMPILE_RECORD_VAR — défauts : contrôle de gamme, discriminants des composants record contraints

**Ancre**

```ada
		      PUT( tab & "LIVA " & LVL_STR & ", " );
		      CODI.REGIONS_PATH( VC_NAME );
		      PUT( VC_STR & "_disp, " );
		      CODI.REGIONS_PATH( TYPE_NAME );
		      PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );
		      EXPRESSIONS.CODE_EXP( FIELD_INIT );
```

**Bloc à remplacer**

```ada
		      PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( COMP_TYPE ) );
		    end if;
		  end if;

```

**Bloc à insérer à la place**

```ada
		      EXPRESSIONS.CODE_RANGE_CHECK( CODI.FULL_TYPE_VIEW( COMP_TYPE ) );		-- LRM 3.2.1 : defaut dans le sous-type du composant
		      PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( COMP_TYPE ) );
		    end if;
		  end if;

		elsif  CODI.FULL_TYPE_VIEW( COMP_TYPE ).TY = DN_CONSTRAINED_RECORD
		  and then  not REPRESENTED_ITEMS.HAS_COMPONENT_REP( COMP_ID )
		then
				-- Composant record CONTRAINT sans defaut : ses discriminants
				-- sont ceux de la contrainte (LRM 3.7.2), evalues avec l'objet
				-- englobant comme objet courant, controles contre leur sous-type.
		  declare
		    C_TYPE	: TREE		:= CODI.FULL_TYPE_VIEW( COMP_TYPE );
		    C_BASE	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, C_TYPE ) );
		    C_BASE_NAME	: TREE		:= D( XD_SOURCE_NAME, C_BASE );
		    C_BASE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, C_BASE_NAME ) );
		    C_EXP_S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_DSCRMT_S, C_TYPE ) );
		    C_EXP		: TREE;
		    C_DECL_S	: SEQ_TYPE;
		    C_DECL	: TREE;
		  begin
		    if  C_BASE.TY = DN_RECORD  and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( C_BASE )  then
		      C_DECL_S := LIST( D( SM_DISCRIMINANT_S, C_BASE ) );
		      while  not IS_EMPTY( C_DECL_S )  loop
		        POP( C_DECL_S, C_DECL );
		        declare
			C_ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, C_DECL ) );
			C_ID	: TREE;
		        begin
			while  not IS_EMPTY( C_ID_S )  and then  not IS_EMPTY( C_EXP_S )  loop
			  POP( C_ID_S, C_ID );
			  POP( C_EXP_S, C_EXP );
			  PUT( tab & "LIVA " & LVL_STR & ", " );				-- @composant
			  CODI.REGIONS_PATH( VC_NAME );
			  PUT( VC_STR & "_disp, " );
			  CODI.REGIONS_PATH( TYPE_NAME );
			  PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );
			  PUT( tab & "LI" & tab );						-- + deplacement du discriminant
			  CODI.REGIONS_PATH( C_BASE_NAME );
			  PUT_LINE( C_BASE_STR & "." & PRINT_NAME( D( LX_SYMREP, C_ID ) ) );
			  PUT_LINE( tab & "ADD" );
			  EXPRESSIONS.CODE_EXP( C_EXP );
			  EXPRESSIONS.CODE_RANGE_CHECK( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, C_ID ) ) );
			  PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( D( SM_OBJ_TYPE, C_ID ) ) );
			end loop;
		        end;
		      end loop;
		    end if;
		  end;

```

### CODE_BORNE_SOUS_TYPE — nouvelle procédure, juste avant CODE_INIT_DESCRIPTEURS

**Ancre**

```ada
    end if;

  end	CODE_USE_PRAGMA;
	---------------


```

**Bloc à insérer après l'ancre**

```ada
			--------------------
  procedure		CODE_BORNE_SOUS_TYPE	( T :TREE; IS_LAST :BOOLEAN )
  is			--------------------
	-- Option B : empile FIRST ou LAST d'un sous-type discret (litteral
	-- d'enumeration DEFINISSANT : SM_REP, regle de STATIC_BOUND_VALUE).
    FT		: TREE	:= CODI.FULL_TYPE_VIEW( T );
    RNG		: TREE;
    E		: TREE;
  begin
    if  FT.TY = DN_INDEX  then
      FT := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, FT ) );
    end if;
    RNG := D( SM_RANGE, FT );
    if  RNG.TY = DN_RANGE  then
      if  IS_LAST  then  E := D( AS_EXP2, RNG );  else  E := D( AS_EXP1, RNG );  end if;
      if  E.TY = DN_ENUMERATION_ID  or else  E.TY = DN_CHARACTER_ID  then
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_REP, E ) ) );
      else
        EXPRESSIONS.CODE_EXP( E );
      end if;
    else
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST );
    end if;

  end	CODE_BORNE_SOUS_TYPE;
	--------------------


```

### CODE_INIT_DESCRIPTEURS.UN_COMPOSANT — bornes contre le sous-type d'indice

**Ancre**

```ada
      -- FST_1, LST_1 : bornes evaluees dans l'objet courant
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
      DANS_OBJET( COMP_ID, CODI.DESC_FST_1 );
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
      DANS_OBJET( COMP_ID, CODI.DESC_LST_1 );

```

**Bloc à insérer après l'ancre**

```ada
      -- LRM 3.6.1 : intervalle NON VIDE -> bornes dans le sous-type d'indice
      -- du type tableau de base, sinon CONSTRAINT_ERROR
      if  CODI.CHECKS_ENABLED  then
        declare
	VIDE	:constant STRING	:= LABEL_STR( NEW_LABEL );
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
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	DEPUIS_OBJET( COMP_ID, CODI.DESC_LST_1 );
	CODE_BORNE_SOUS_TYPE( IDX_B, IS_LAST => TRUE );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( VIDE & ':' );
        end;
      end if;

```

### CODE_INIT_DESCRIPTEURS.UN_COMPOSANT — STORAGE_ERROR au-delà de LIMITE_COMPOSANT

**Ancre**

```ada

      -- OFS = deplacement courant
      PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & OFS_VAR );
      DANS_OBJET( COMP_ID, CODI.DESC_OFS );

      -- deplacement courant += aligne8( COUNT * octets par element )
```

**Bloc à remplacer**

```ada
      PUT_LINE( tab & "LI" & tab & IMAGE( ELEM_BITS / CODI.STORAGE_UNIT ) );
      PUT_LINE( tab & "MUL" );
```

**Bloc à insérer à la place**

```ada
      -- (au-dela de LIMITE_COMPOSANT : STORAGE_ERROR, LRM 11.1 -- calcul en
      -- 64 bits, avant toute troncature des champs D)
      PUT_LINE( tab & "LI" & tab & IMAGE( ELEM_BITS / CODI.STORAGE_UNIT ) );
      PUT_LINE( tab & "MUL" );
      declare
        OK_LBL	:constant STRING	:= LABEL_STR( NEW_LABEL );
      begin
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.LIMITE_COMPOSANT ) );
        PUT_LINE( tab & "CGT" );
        PUT_LINE( tab & "BF" & tab & OK_LBL );
        PUT_LINE( tab & "LCA" & tab & "STANDARD.STORAGE_ERROR__exc.data_ptr" );
        PUT_LINE( tab & "SA" & tab & "0, STANDARD.EXCEPTIONS_CURRENT_disp" );
        PUT_LINE( tab & "BRA" & tab & "STANDARD.exc_raise_" );
        PUT_LINE( OK_LBL & ':' );
      end;
```

### CODE_OBJET_DYNAMIQUE — en-tête, TAILLE_MAX

**Ancre**

```ada

  end	CODE_INIT_DESCRIPTEURS;
	----------------------


			--------------------
```

**Bloc à remplacer**

```ada
  procedure		CODE_OBJET_DYNAMIQUE	( REC_TYPE :TREE; DSCRMT_EXP_S :SEQ_TYPE; SUR_LE_TAS :BOOLEAN )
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
```

**Bloc à insérer à la place**

```ada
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

### CODE_OBJET_DYNAMIQUE — appel de TAILLE_MAX

**Ancre**

```ada
    REGIONS_PATH( BASE_NAME );
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".size" );
    PUT_LINE( "VAR " & TMP & "_disp, Q" );
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & TMP & "__dat" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & TMP & "_disp" );

```

**Bloc à insérer après l'ancre**

```ada
    if  MUTABLE  then
      TAILLE_MAX;
    end if;

```

### CODE_OBJET_DYNAMIQUE — __MUTABLE, allocation MAX ou __TAILLE

**Ancre**

```ada
        PUT( tab & "SI" & CODI.OPER_SIZ_CHAR( D( SM_OBJ_TYPE, DISCR_ID ) ) & tab & LVL_STR & ", " & TMP & "_disp, " );
        REGIONS_PATH( DISCR_ID );
        PUT_LINE( PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
      end loop;
    end loop;

```

**Bloc à remplacer**

```ada
    -- 3. descripteurs et __TAILLE
    CODE_INIT_DESCRIPTEURS( BASE_REC, CODI.CUR_LEVEL, TMP & "_disp" );

    -- 4. bloc et copie de la partie statique
    PUT( tab & "LID" & tab & LVL_STR & ", " & TMP & "_disp, " );
    REGIONS_PATH( BASE_NAME );
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );
```

**Bloc à insérer à la place**

```ada
    -- 3. descripteurs, __TAILLE, __MUTABLE
    CODE_INIT_DESCRIPTEURS( BASE_REC, CODI.CUR_LEVEL, TMP & "_disp" );
    if  MUTABLE  then
      PUT_LINE( tab & "LI" & tab & "1" );
    else
      PUT_LINE( tab & "LI" & tab & "0" );
    end if;
    PUT( tab & "SID" & tab & LVL_STR & ", " & TMP & "_disp, " );
    REGIONS_PATH( BASE_NAME );
    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__MUTABLE" );

    -- 4. bloc (__TAILLE, ou maximum si MUTABLE) et copie de la partie statique
    if  MUTABLE  then
      PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & MAX_VAR );
    else
      PUT( tab & "LID" & tab & LVL_STR & ", " & TMP & "_disp, " );
      REGIONS_PATH( BASE_NAME );
      PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );
    end if;
```


## `expander-expressions.adb`

### PREPARE_FUNCTION_RESULT_PLACE — résultat record dynamique

**Ancre**

```ada

	if  RET_TS.TY = DN_CONSTRAINED_RECORD  then						-- pilier 3.7 : vue contrainte -> base
	  RET_TS := D( SM_BASE_TYPE, RET_TS );							-- (meme taille : layout additif ;
	end if;										--  symboles .size/.use__info de la base)
        end if;

```

**Bloc à remplacer**

```ada
        if  RET_TS /= TREE_VOID  and then  RET_TS.TY = DN_RECORD  then
```

**Bloc à insérer à la place**

```ada
        if  RET_TS /= TREE_VOID  and then  RET_TS.TY = DN_RECORD  and then  CODI.EST_RECORD_DYNAMIQUE( RET_TS )  then
	-- Option B, etape 3 : resultat record DYNAMIQUE -- l'appele alloue l'objet
	-- sur sa co-pile (gardee : UNLINK) et range son adresse dans data_ptr.
	declare
	  ANON_STR	: constant STRING	:= RESULT_ANON_NAME;
	  LVL_STR		: constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	begin
	  PUT_LINE( "VAR" & tab & ANON_STR & "_disp, Q" );
	  PUT_LINE( "VAR" & tab & ANON_STR & "__u,    Q" );
	  PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON_STR & "_disp" );
	end;

        elsif  RET_TS /= TREE_VOID  and then  RET_TS.TY = DN_RECORD  then
```

### CODE_CONSTRAINED — formel in : TRUE (LRM 3.7.4)

**Ancre**

```ada
		  HAS_DEFAULTS := TRUE;
		end if;
	        end loop;
	      end;
	    end loop;

```

**Bloc à remplacer**

```ada
	    if  not HAS_DEFAULTS  then
	      PUT_LINE( tab & "LI" & tab & "1" );					-- exact, formel compris
```

**Bloc à insérer à la place**

```ada
	    if  not HAS_DEFAULTS  or else  PREFIX_DEFN.TY = DN_IN_ID  then		-- formel in = constante (3.7.4)
	      PUT_LINE( tab & "LI" & tab & "1" );					-- exact, formel compris
	    elsif  IS_FORMAL  and then  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then
	      -- option B, etape 3 : l'objet porte __MUTABLE -> valeur EXACTE de l'actuel
	      CODE_COMPOSITE_DATA_ADDRESS( RAW_PREFIX );
	      PUT( tab & "LD" & tab & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
	      PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & ".__MUTABLE" );
	      PUT_LINE( tab & "LI" & tab & "1" );
	      PUT_LINE( tab & "OUX" );							-- contraint = non mutable
```

### CODE_COPIE_RECORD_DYNAMIQUE — déclarations

**Ancre**

```ada
	    -- OFS relatifs : la copie est coherente) ; LEN = __TAILLE de la SOURCE.
	    -- Destination CONTRAINTE : discriminants egaux, sinon CONSTRAINT_ERROR
	    -- (LRM 5.2) -- controle avant toute ecriture.
	    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    SRC		:constant STRING	:= "__SRC" & NEW_LABEL;
	    DST		:constant STRING	:= "__DST" & NEW_LABEL;
```

**Bloc à insérer après l'ancre**

```ada
	    MUT		:constant STRING	:= "__MUT" & NEW_LABEL;
	    LIBRE	:constant STRING	:= LABEL_STR( NEW_LABEL );
```

### CODE_COPIE_RECORD_DYNAMIQUE — destination mutable : pas de contrôle

**Ancre**

```ada
	    PUT_LINE( "VAR " & DST & ", Q" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & DST );
	    PUT_LINE( "VAR " & SRC & ", Q" );
	    CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );							-- @data source (regle n 112)
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC );

```

**Bloc à remplacer**

```ada
	    if  CODI.CHECKS_ENABLED  then
```

**Bloc à insérer à la place**

```ada
	    -- etape 3 : destination MUTABLE -> pas de controle ; son drapeau est
	    -- garde (la copie apporte celui de la source)
	    PUT_LINE( "VAR " & MUT & ", D" );
	    PUT( tab & "LID" & tab & LVL & ", " & DST & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__MUTABLE" );
	    PUT_LINE( tab & "SD" & tab & LVL & ", " & MUT );

	    if  CODI.CHECKS_ENABLED  then
	      PUT_LINE( tab & "LD" & tab & LVL & ", " & MUT );
	      PUT_LINE( tab & "BT" & tab & LIBRE );
```

### CODE_COPIE_RECORD_DYNAMIQUE — drapeau de la destination conservé

**Ancre**

```ada
		PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", " & SRC & ", " );
		REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
		PUT_LINE( tab & "CNE" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	        end loop;
	      end loop;
```

**Bloc à remplacer**

```ada
	    end if;

	    PUT_LINE( tab & "LA" & tab & LVL & ", " & DST );						-- @DST
	    PUT( tab & "LID" & tab & LVL & ", " & SRC & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );						-- LEN
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC );						-- @SRC
	    PUT_LINE( tab & "BLKMOV" );
```

**Bloc à insérer à la place**

```ada
	      PUT_LINE( LIBRE & ':' );
	    end if;

	    PUT_LINE( tab & "LA" & tab & LVL & ", " & DST );						-- @DST
	    PUT( tab & "LID" & tab & LVL & ", " & SRC & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__TAILLE" );						-- LEN
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC );						-- @SRC
	    PUT_LINE( tab & "BLKMOV" );
	    PUT_LINE( tab & "LD" & tab & LVL & ", " & MUT );						-- drapeau de la DESTINATION
	    PUT( tab & "SID" & tab & LVL & ", " & DST & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__MUTABLE" );
```

### CODE_RECORD_EQUALITY — vue complète de la base privée

**Ancre**

```ada
--      end if;
    end	OPERAND_DATA_ADDRESS;
	--------------------

  begin
    if  BASE.TY = DN_CONSTRAINED_RECORD  then
```

**Bloc à remplacer**

```ada
      BASE := D( SM_BASE_TYPE, BASE );
```

**Bloc à insérer à la place**

```ada
      BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE ) );					-- base PRIVEE possible (derive d'un prive)
```

### CANONICAL_RECORD_AGGREGATE.EMIT_ONE_COMPONENT — littéral chaîne à nom unique

**Ancre**

```ada
	    else
	      PUT( tab & "LID" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & REC_VAR & ", " );
	      CODI.REGIONS_PATH( TYPE_NAME );
	      PUT_LINE( TYPE_NAME_STR & "." & COMP_STR & '+' & IMAGE( CODI.DESC_SIZ ) );
	      PUT_LINE( tab & "LI" & tab & "3" );
	      PUT_LINE( tab & "SAR" );								-- LEN (octets)
```

**Bloc à remplacer**

```ada
	      CODE_COMPOSITE_DATA_ADDRESS( COMP_EXP );
```

**Bloc à insérer à la place**

```ada
	      if  COMP_EXP.TY = DN_STRING_LITERAL  then						-- nom UNIQUE : A, B : T := agregat
	        declare										-- code deux fois le meme arbre
		NOM	:constant STRING	:= "STRDYN_" & NEW_LABEL;
	        begin
		CODE_STRING_LITERAL( COMP_EXP, NOM );
		PUT_LINE( tab & "LCA" & tab & NOM & ".data_ptr" );
		PUT_LINE( tab & "LA" );								-- @doublet -> @data
	        end;
	      else
	        CODE_COMPOSITE_DATA_ADDRESS( COMP_EXP );
	      end if;
```

### CANONICAL_RECORD_AGGREGATE — destination mutable : pas de contrôle des discriminants

**Ancre**

```ada
		    DISCR_IDS ( DISCR_CNT ) := DISCR_ID;
		    DISCR_VALS( DISCR_CNT ) := DI( SM_VALUE, COMP_EXP );
		  end if;
		end;

		if  EST_DYN  and then  CODI.CHECKS_ENABLED  then				--| option B : la destination a deja ses
```

**Bloc à remplacer**

```ada
		  PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, DISCR_ID ) ) & tab		--| discriminants (objet existant ou neuf) :
		       & IMAGE( CODI.CUR_LEVEL ) & ", " & REC_VAR & ", " );		--| egalite exigee (LRM 5.2), avant d'ecrire
		  CODI.REGIONS_PATH( DISCR_ID );
		  PUT_LINE( PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
		  CODE_EXP( COMP_EXP );
		  PUT_LINE( tab & "CNE" );
		  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
		end if;

		EMIT_ONE_COMPONENT( DISCR_ID, COMP_EXP );
	        end loop;
	      end;
	    end loop;
	  end;

```

**Bloc à insérer à la place**

```ada
		  declare								--| discriminants (objet existant ou neuf) :
		    LIBRE	:constant STRING	:= LABEL_STR( NEW_LABEL );			--| egalite exigee (LRM 5.2), avant d'ecrire --
		  begin									--| sauf destination MUTABLE (etape 3)
		    PUT( tab & "LID" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & REC_VAR & ", " );
		    CODI.REGIONS_PATH( TYPE_NAME );
		    PUT_LINE( TYPE_NAME_STR & ".__MUTABLE" );
		    PUT_LINE( tab & "BT" & tab & LIBRE );
		    PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, DISCR_ID ) ) & tab
		         & IMAGE( CODI.CUR_LEVEL ) & ", " & REC_VAR & ", " );
		    CODI.REGIONS_PATH( DISCR_ID );
		    PUT_LINE( PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
		    CODE_EXP( COMP_EXP );
		    PUT_LINE( tab & "CNE" );
		    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
		    PUT_LINE( LIBRE & ':' );
		  end;
		end if;

		EMIT_ONE_COMPONENT( DISCR_ID, COMP_EXP );
	        end loop;
	      end;
	    end loop;
	  end;

	  if  EST_DYN  then									--| option B : les discriminants ont pu
	    DECLARATIONS.CODE_INIT_DESCRIPTEURS( EFFECTIVE_TYPE, CODI.CUR_LEVEL, REC_VAR );	--| CHANGER (destination mutable) : les
	  end if;										--| descripteurs suivent

```


## `expander-instructions.adb`

### INVERSE_RECURSE_ON_PARAMETERS — actuel agrégat de record dynamique

**Ancre**

```ada
	declare
	  ANONYMOUS_STR	:constant STRING	:= ANONYMOUS_NAME_AT( ACT_PRM );
	  TYPE_SPEC	: TREE		:= D( SM_EXP_TYPE, ACT_PRM );
	  TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
	  TYPE_NAME_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	begin
```

**Bloc à insérer après l'ancre**

```ada
	  if  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then						--| option B : objet neuf sur la co-pile
	    declare										--| (discriminants de l'agregat), doublet
	      B_TYPE	: TREE	:= CODI.FULL_TYPE_VIEW( TYPE_SPEC );				--| use__info de la BASE (pilier 3.7)
	    begin
	      if  B_TYPE.TY = DN_CONSTRAINED_RECORD  then
	        B_TYPE := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, B_TYPE ) );
	      end if;
	      PUT_LINE( tab & "VAR " & ANONYMOUS_STR & "_disp, q" );
	      PUT_LINE( tab & "VAR " & ANONYMOUS_STR & "__u, q" );
	      DECLARATIONS.CODE_OBJET_DYNAMIQUE( TYPE_SPEC, LIST( D( SM_NORMALIZED_COMP_S, ACT_PRM ) ), SUR_LE_TAS => FALSE );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "_disp" );
	      EXPRESSIONS.CODE_AGGREGATE( ACT_PRM, TYPE_SPEC );
	      PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, B_TYPE ) ) & ", " );
	      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, B_TYPE ) );
	      PUT_LINE( TYPE_INFO_STR( B_TYPE ) & ".use__info" );
	      PUT_LINE( tab & "SA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "__u" );
	      PUT_LINE( tab & "LVA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "_disp" );
	    end;

	  else
```

### INVERSE_RECURSE_ON_PARAMETERS — fin de la branche agrégat

**Ancre**

```ada
	  PUT_LINE( TYPE_NAME_STR & ".use__info" );
	  PUT_LINE( tab & "SA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "__u" );

	  PUT_LINE( tab & "LVA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "__dat" );
	  EXPRESSIONS.CODE_AGGREGATE( ACT_PRM, TYPE_SPEC );
	  PUT_LINE( tab & "LVA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "_disp" );
```

**Bloc à insérer après l'ancre**

```ada
	  end if;
```

### INVERSE_RECURSE_ON_PARAMETERS — discriminants de l'actuel contre le formel contraint

**Ancre**

```ada
	end if;

        else
	EXPRESSIONS.CODE_EXP( ACT_PRM );
        end if;

```

**Bloc à insérer après l'ancre**

```ada
	-- LRM 6.4.1 : formel de sous-type record CONTRAINT -> discriminants de
	-- l'actuel egaux a ceux de la contrainte, tout mode.  Pile = @doublet
	-- (rendu tel quel) ; [@doublet] = @donnees.
        if  CODI.CHECKS_ENABLED
	and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_CONSTRAINED_RECORD
        then
	declare
	  F_TYPE	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) );
	  F_BASE	: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, F_TYPE ) );
	  ADR		:constant STRING	:= "__PRM" & NEW_LABEL;
	  LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  EXP_S		: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_DSCRMT_S, F_TYPE ) );
	  EXP		: TREE;
	  DECL_S	: SEQ_TYPE;
	  DECL		: TREE;
	begin
	  if  F_BASE.TY = DN_RECORD  and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( F_BASE )  then
	    PUT_LINE( "VAR " & ADR & ", Q" );
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "LA" & tab & "-1, 0" );						-- @donnees de l'actuel
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & ADR );
	    DECL_S := LIST( D( SM_DISCRIMINANT_S, F_BASE ) );
	    while  not IS_EMPTY( DECL_S )  loop
	      POP( DECL_S, DECL );
	      declare
	        ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DECL ) );
	        ID	: TREE;
	      begin
	        while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
		POP( ID_S, ID );
		POP( EXP_S, EXP );
		PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL_STR & ", " & ADR & ", " );
		REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
		EXPRESSIONS.CODE_EXP( EXP );
		PUT_LINE( tab & "CNE" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	        end loop;
	      end;
	    end loop;
	  end if;
	end;
        end if;

```

### CODE_RETURN — résultat record dynamique

**Ancre**

```ada

	    declare
	      TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
	      TN_STR	: constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	      LVL_STR	: constant STRING	:= INTEGER'IMAGE( ENCLOSING_LEVEL );
	    begin
```

**Bloc à remplacer**

```ada
	      if  EXP.TY = DN_AGGREGATE  then
```

**Bloc à insérer à la place**

```ada
	      if  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then
			--| Option B, etape 3 : objet resultat alloue sur la co-pile de
			--| l'APPELE (gardee : EXIT_UNLINK_MNEMONIC -> UNLINK) ; son adresse
			--| va dans data_ptr du doublet de l'appelant.  Resultat = valeur
			--| CONTRAINTE : __MUTABLE := 0.
	        declare
		RES	:constant STRING	:= "__RES" & NEW_LABEL;
		CUR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	        begin
		PUT_LINE( "VAR " & RES & ", Q" );
		if  EXP.TY = DN_AGGREGATE  then
		  DECLARATIONS.CODE_OBJET_DYNAMIQUE( TYPE_SPEC, LIST( D( SM_NORMALIZED_COMP_S, EXP ) ), SUR_LE_TAS => FALSE );
		  PUT_LINE( tab & "DUP" );
		  PUT_LINE( tab & "SA" & tab & CUR & ", " & RES );
		  EXPRESSIONS.CODE_AGGREGATE( EXP, TYPE_SPEC );
		else
		  declare
		    SRC	:constant STRING	:= "__SRC" & NEW_LABEL;
		  begin
		    PUT_LINE( "VAR " & SRC & ", Q" );
		    EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( EXP );
		    PUT_LINE( tab & "SA" & tab & CUR & ", " & SRC );
		    PUT( tab & "LID" & tab & CUR & ", " & SRC & ", " );
		    CODI.REGIONS_PATH( TYPE_NAME );
		    PUT_LINE( TN_STR & ".__TAILLE" );
		    PUT_LINE( tab & "CO_VAR" );
		    PUT_LINE( tab & "DUP" );
		    PUT_LINE( tab & "SA" & tab & CUR & ", " & RES );					-- @DST
		    PUT( tab & "LID" & tab & CUR & ", " & SRC & ", " );
		    CODI.REGIONS_PATH( TYPE_NAME );
		    PUT_LINE( TN_STR & ".__TAILLE" );						-- LEN
		    PUT_LINE( tab & "LA" & tab & CUR & ", " & SRC );					-- @SRC
		    PUT_LINE( tab & "BLKMOV" );
		  end;
		end if;
		PUT_LINE( tab & "LI" & tab & "0" );
		PUT( tab & "SID" & tab & CUR & ", " & RES & ", " );
		CODI.REGIONS_PATH( TYPE_NAME );
		PUT_LINE( TN_STR & ".__MUTABLE" );
		PUT_LINE( tab & "LA" & tab & CUR & ", " & RES );						-- data_ptr := @objet
		PUT_LINE( tab & "SIQ  " & LVL_STR & ", -result__ofs,  0" );
	        end;

	      elsif  EXP.TY = DN_AGGREGATE  then
```

