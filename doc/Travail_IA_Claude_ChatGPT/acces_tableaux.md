# Accès à tableau non contraint (Q1b) — en-tête de bornes devant les données

Mise en œuvre de la note `claude/conception_acces_tableaux.md`, étapes 1 et 2.

À appliquer après `acces_contraints.patch`. Le patch `acces_tableaux.patch` contient les mêmes changements.

## Ce que fait ce lot

**Représentation.** Pour un type d'accès dont le désigné de base est un tableau non contraint, l'objet au tas est `[ bloc info | bourrage ][ données ]`.
- La valeur d'accès reste l'@données.
- `@info = @données - H`, avec H = 16 pour 1 dimension, 32 pour 2, 40 pour 3.
- Le bloc info a la disposition du patron, donc les déplacements du type de base (`_STRING.FST_1`, …) servent tels quels, et `(@données, @info)` est un doublet ordinaire.
- Prédicat : `EST_ACCES_TABLEAU_NC`. Les accès à tableau contraint ne changent pas.

**Allocateurs.**
- `new T (L .. H, …)` : bornes évaluées une fois, contrôlées contre les sous-types d'indice (LRM 3.6.1), puis pas des dimensions et en-tête.
- `new T'(X)` : toute source qu'accepte `CODE_ARRAY_OPERAND`, c'est-à-dire littéral, agrégat, objet, tranche, appel, concaténation ou `Y.all`.
  - On copie le bloc info de la source puis ses données.
  - Les bornes de la source sont contrôlées contre les sous-types d'indice.
  - Si `T'` est contraint, elles doivent aussi égaler celles de `T'` (LRM 4.7).
- Accès à tableau **contraint** avec `new T'(X)` et T non contraint : les bornes de X doivent égaler celles du désigné (LRM 4.8). Avant, ce cas allouait −1 octet puis faisait un segfault.
- Scalaire ou accès : la valeur est aussi contrôlée contre le sous-type **désigné** (LRM 4.8).

**Lectures par l'en-tête.**
- `X (I…)`, `X.all (I…)`, `F (Y) (I)`, `A (K) (I)` ;
- `X (L .. H)`, avec contrôle de la tranche non vide ;
- `'FIRST`, `'LAST`, `'LENGTH`, `'RANGE` sur `X` ou `X.all`, avec la dimension N.

Avant de lire l'en-tête, un contrôle de `null` lève CONSTRAINT_ERROR.

**`X.all` objet entier.**
- Opérande : concaténation, comparaison, égalité.
- Actuel de paramètre, par référence, quel que soit le mode.
- `X.all := V` : longueurs contrôlées dimension par dimension, glissement, copie.

**Sous-types d'accès contraints à désigné tableau** (`AS (1 .. 5)`).
- Les bornes de l'en-tête doivent égaler la contrainte. Le contrôle passe par `CODE_RANGE_CHECK`, comme pour les records.
- Ce contrôle a aussi lieu avant l'appel pour un formel in out, et au retour pour un actuel out ou in out (LRM 6.4.1).

**Défauts trouvés en chemin.**
- *Test de `null`* : `BT` et `BF` ne testent que l'**octet bas** du sommet (`or al,al`). Un pointeur aligné dont l'octet bas est nul (1 cas sur 32) passait pour `null`. Le contrôle d'accès contraint du lot précédent en souffrait. On teste maintenant `LI 0 ; CEQ ; BT`. Ce point est à garder en tête pour tout test d'adresse.
- *Composant indexé de type accès* : `A (I)` en position de valeur rendait l'**adresse** du composant, et non sa valeur. Cela concernait `A (I) (J)`, `A (I).all` et `X := A (I)`. Défaut antérieur.
- *Préfixe `X.all` d'un attribut* : il plantait sur `LX_SYMREP` ou `SM_DEFN` (famille « DN_ALL »).
- *Capacité de l'IR de TARGET_CODE* : l'autocompilation atteignait la limite de `ELT_MAX` (1 000 541 éléments pour 1 000 000). `ELT_MAX` passe à 1 500 000 et `OPS_MAX` à 7 500 000.

## Validation

**Témoins.**
- `acct1` (allocateurs, lectures, 1 à 2 dimensions), `acct2` (`X.all` objet entier) et `acct3` (sous-types d'accès contraints) passent avec T1m, et aussi compilés par T2.
- Les témoins des lots précédents passent toujours.

**Campagne ACVC complète, comparée au lot précédent.**
- PASSED : 547 → **572**, soit 25 gagnés : c32115a/b, c36180a, c45281a, c48005b, c48008c, c48009d, c48009i, c48010a, c52011a, c58005h, c64104e–m, c64105d, c64108a, ce2104b, ce2104d, ce3108b.
- **0 perdu**.
- TROU : 149 → 139.
- Il ne reste plus aucun `CD_LEVEL [DN_CONSTRAINED_ARRAY]` ni aucun TROU d'allocateur qualifié.

**Autocompilation.** Point fixe : T2 = T3, octet pour octet.

## Ce qui reste

- *c48009j* : contrôle de gamme d'un type entier défini par l'utilisateur (`type INT is range 1 .. 5`). `CODE_RANGE_CHECK` l'élide, car le type est sa propre base dans DIANA. C'est une question du modèle de contrôle, hors de ce lot.
- *c64103e (B2)* : contrôle au retour quand l'actuel in out est une conversion.
- *Passage d'un agrégat nommé à un formel tableau non contraint* (`P ((5 .. 6 => 9))`) : bornes fausses. Défaut antérieur, constaté en chemin.
- *`Z.ALL.A`* avec Z accès à un accès : il manque une indirection. Défaut antérieur.
- *c46012** : ils compilent et s'exécutent désormais, mais échouent sur l'arrondi des virgules fixes. Autre famille.

## Changements, fichier par fichier

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).

## `expander.adb`

### Spécification UTILS — prédicats Q1b

**Ancre**

```ada
    procedure DEC_LEVEL;

    function  TYPE_SIZE		( TYPE_SPEC :TREE )			return NATURAL;
    function  TYPE_INFO_STR		( TYPE_SPEC :TREE )			return STRING;
    function  FULL_TYPE_VIEW		( T : TREE )			return TREE;
    function  EST_ACCES		( T : TREE )			return BOOLEAN;			--| DN_ACCESS ou DN_CONSTRAINED_ACCESS (3.8)
```

**Bloc à insérer après l'ancre**

```ada
    function  EST_ACCES_TABLEAU_NC	( ACC_TYPE : TREE )		return BOOLEAN;			--| Q1b : designe de base = tableau NON contraint
    function  TABLEAU_DESIGNE		( ACC_TYPE : TREE )		return TREE;			--| Q1b : ce DN_ARRAY de base
    function  TAILLE_INFO_TABLEAU	( ARR : TREE )			return NATURAL;			--| Q1b : 4 + 12 n octets (bloc info a n dimensions)
    function  TAILLE_EN_TETE		( ARR : TREE )			return NATURAL;			--| Q1b : idem arrondi a 8 = @donnees - @info
```

### Spécification EXPRESSIONS — CODE_AFFECTATION_EN_TETE

**Ancre**

```ada
    procedure CODE_STATIC_FIXED_VALUE	( VALUE, FIXED_TYPE :TREE );
    procedure CODE_AGGREGATE		( AGGREGATE, TYPE_SPEC	:TREE; DST_SLICE_RANGE :TREE := TREE_VOID );
    procedure CODE_OBJECT_ADDRESS	( NAME : TREE );
    procedure CODE_COMPOSITE_DATA_ADDRESS( EXP : TREE );
    procedure CODE_DOUBLET_DYNAMIQUE	( SELECTED :TREE; ANON :STRING );					--| option B : R.A dynamique -> @doublet {donnees, descripteur}
    procedure CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP :TREE; REC_TYPE :TREE );					--| option B : pile @DST -> (copie de __TAILLE(source) octets)
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_AFFECTATION_EN_TETE	( DST_ALL, SRC_EXP :TREE );						--| Q1b : X.all := V, X acces a tableau non contraint
```

### Spécification DECLARATIONS — CODE_BORNE_SOUS_TYPE exportée

**Ancre**

```ada
    procedure CODE_DECL_S		( DECL_S :TREE );
    procedure CODE_SUBPROG_ENTRY_DECL	( SUBPROG_ENTRY_DECL :TREE );
    procedure CODE_PACKAGE_DECL	( PACKAGE_DECL :TREE );
    procedure CODE_HEADER		( HEADER :TREE );
    procedure CODE_PACKAGE_SPEC	( PACKAGE_SPEC :TREE );
    procedure CODE_GENERIC_DECL	( GENERIC_DECL :TREE );
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_BORNE_SOUS_TYPE	( T :TREE; IS_LAST :BOOLEAN );						--| empile FIRST / LAST d'un sous-type discret
```


## `expander-utils.adb`

### Nouvelles fonctions après EST_ACCES : TABLEAU_DESIGNE, EST_ACCES_TABLEAU_NC, TAILLE_INFO_TABLEAU, TAILLE_EN_TETE

**Ancre**

```ada
  begin
    return  T.TY = DN_ACCESS  or else  T.TY = DN_CONSTRAINED_ACCESS;
  end	EST_ACCES;
	---------


```

**Bloc à insérer après l'ancre**

```ada
			--^^^^^^^^^^^^^^^^^^^^--
  function		  TABLEAU_DESIGNE		( ACC_TYPE : TREE )	return TREE
  is			----------------------
	-- Q1b : designe du TYPE DE BASE d'un acces (vue complete), ou TREE_VOID
	-- si ACC_TYPE n'est pas un acces.
    A		: TREE	:= FULL_TYPE_VIEW( ACC_TYPE );
  begin
    if  A = TREE_VOID  or else  not EST_ACCES( A )  then
      return TREE_VOID;
    end if;
    return FULL_TYPE_VIEW( D( SM_DESIG_TYPE, A ) );
  end	TABLEAU_DESIGNE;
	---------------


			--^^^^^^^^^^^^^^^^^^^^--
  function		  EST_ACCES_TABLEAU_NC	( ACC_TYPE : TREE )	return BOOLEAN
  is			----------------------
	-- Q1b : l'objet designe porte ses bornes dans un EN-TETE place devant
	-- ses donnees (bloc info ordinaire), la valeur d'acces restant l'@donnees.
	-- Decide par le designe du TYPE DE BASE : un sous-type contraint d'un tel
	-- acces garde l'en-tete ; un acces a tableau contraint n'en a pas.
    DES		: TREE	:= TABLEAU_DESIGNE( ACC_TYPE );
  begin
    return  DES /= TREE_VOID  and then  DES.TY = DN_ARRAY;
  end	EST_ACCES_TABLEAU_NC;
	--------------------


			--^^^^^^^^^^^^^^^^^^^^--
  function		  TAILLE_INFO_TABLEAU	( ARR : TREE )		return NATURAL
  is			----------------------
	-- Bloc info a n dimensions : SIZ, puis COMP_SIZ FST_n LST_n, puis
	-- SIZ_k FST_k LST_k pour k = n-1 .. 1 (USEINFO_OFFSETS) : 4 + 12 n.
    IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_S, ARR ) );
    IDX		: TREE;
    N		: NATURAL		:= 0;
  begin
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      N := N + 1;
    end loop;
    return 4 + 12 * N;
  end	TAILLE_INFO_TABLEAU;
	-------------------


			--^^^^^^^^^^^^^^--
  function		  TAILLE_EN_TETE	( ARR : TREE )		return NATURAL
  is			----------------
  begin
    return ( ( TAILLE_INFO_TABLEAU( ARR ) + 7 ) / 8 ) * 8;					-- 16, 32, 40 ...
  end	TAILLE_EN_TETE;
	--------------


```


## `expander-expressions.adb`

### CODE_NAME_EXP — composant indexé d'accès : charger sa valeur

**Ancre**

```ada

      elsif NAME_EXP.TY = DN_ALL  then
        CODE_ALL( NAME_EXP );

      elsif  NAME_EXP.TY = DN_INDEXED  then
        CODE_INDEXED( NAME_EXP );									-- LAISSE UNE ADRESSE
```

**Bloc à remplacer**

```ada
        if  D( SM_EXP_TYPE, NAME_EXP ).TY in CLASS_SCALAR  then
	PUT_LINE( tab & OPER_LOAD_STR( D( SM_EXP_TYPE, NAME_EXP ) ) );
```

**Bloc à insérer à la place**

```ada
        if  D( SM_EXP_TYPE, NAME_EXP ).TY in CLASS_SCALAR
	or else  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME_EXP ) ) )		--| composant d'acces : sa VALEUR (A(I)(J),
        then											--| A(I).all, X := A(I))
	PUT_LINE( tab & OPER_LOAD_STR( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME_EXP ) ) ) );
```

### Nouveaux sous-programmes après CODE_USED_OBJECT_ID : PREFIXE_ACCES_TABLEAU, CODE_INFO_ACCES, CHAMP_EN_TETE

**Ancre**

```ada
    end case;

  end	CODE_USED_OBJECT_ID;
	-------------------


```

**Bloc à insérer après l'ancre**

```ada
		--=====================================================================--
		--  Q1b : objet designe par un acces a tableau NON contraint.  Le tas  --
		--  porte [ bloc info (SIZ COMP_SIZ FST LST ...) | bourrage ][ donnees ]--
		--  la valeur d'acces est l'@donnees, l'@info = @donnees - H.          --
		--=====================================================================--

			---------------------
    function		PREFIXE_ACCES_TABLEAU	( NAME :TREE; IMPLICITE :BOOLEAN := TRUE )	return TREE
    is			---------------------
	-- Expression qui donne la valeur d'acces quand NAME designe un objet
	-- a en-tete : NAME.all, ou NAME lui-meme (dereference IMPLICITE de
	-- X(I), X(L..H), X'FIRST...).  TREE_VOID sinon.
    begin
      if  NAME.TY = DN_ALL  then
        if  EST_ACCES_TABLEAU_NC( D( SM_EXP_TYPE, D( AS_NAME, NAME ) ) )  then
	return D( AS_NAME, NAME );
        end if;
      end if;
      if  IMPLICITE
        and then  ( NAME.TY = DN_USED_OBJECT_ID  or else  NAME.TY = DN_SELECTED
		or else  NAME.TY = DN_INDEXED  or else  NAME.TY = DN_FUNCTION_CALL
		or else  NAME.TY = DN_ALL )
        and then  EST_ACCES_TABLEAU_NC( D( SM_EXP_TYPE, NAME ) )
      then
        return NAME;
      end if;
      return TREE_VOID;
    end	PREFIXE_ACCES_TABLEAU;
	---------------------


			---------------
    function		CODE_INFO_ACCES	( ACC_EXP :TREE )	return LABEL_TYPE
    is			---------------
	-- Evalue la valeur d'acces, leve CONSTRAINT_ERROR si null (LRM 4.1),
	-- range l'@info dans __INF<n> (cadre courant) et laisse l'@donnees en
	-- sommet de pile.  Rend n.
      N		: LABEL_TYPE	:= NEW_LABEL;
      ARR		: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, ACC_EXP ) );
    begin
      PUT_LINE( "VAR __INF" & LABEL_STR( N ) & ", Q" );
      CODE_EXP( ACC_EXP );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & "0" );								-- 64 bits : BT/BF ne testent que l'octet bas
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );					-- acces null
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & IMAGE( TAILLE_EN_TETE( ARR ) ) );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", __INF" & LABEL_STR( N ) );
      return N;
    end	CODE_INFO_ACCES;
	---------------


			--------------
    procedure		CHAMP_EN_TETE	( N :LABEL_TYPE; ARR :TREE; CHAMP :STRING )
    is			--------------
	-- Empile le champ D (FST_k, LST_k, SIZ_k, COMP_SIZ, ou SIZ = deplacement 0)
	-- du bloc info pointe par __INF<n>, aux deplacements du type de base.
    begin
      PUT( tab & "LID" & tab & IMAGE( CODI.CUR_LEVEL ) & ", __INF" & LABEL_STR( N ) & ", " );
      if  CHAMP = "SIZ"  then
        PUT_LINE( "0" );
      else
        REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
        PUT_LINE( TYPE_INFO_STR( ARR ) & "." & CHAMP );
      end if;
    end	CHAMP_EN_TETE;
	-------------


```

### CODE_INDEXED — X(I), X.all(I), F(Y)(I) : bornes et pas lus dans l'en-tête

**Ancre**

```ada

    NAME		: TREE	:= D( AS_NAME, INDEXED );
    DESC_DYN	: LABEL_TYPE	:= 0;						--| option B : /= 0 -> R.A(N), A composant dynamique,
											--| @descripteur dans la variable __DESC<n>

  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  PREFIXE_ACCES_TABLEAU( NAME ) /= TREE_VOID  then					--| Q1b : X(I), X.all(I), F(Y)(I) ...
      declare										--| bornes et pas lus dans l'en-tete
        ACC_EXP	: TREE		:= PREFIXE_ACCES_TABLEAU( NAME );
        ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, ACC_EXP ) );
        INF	: LABEL_TYPE	:= CODE_INFO_ACCES( ACC_EXP );				-- @donnees en sommet
        EXP_S	: SEQ_TYPE	:= LIST( D( AS_EXP_S, INDEXED ) );
        EXP	: TREE;
        NB	: NATURAL		:= 0;
        K	: NATURAL		:= 0;
      begin
        while  not IS_EMPTY( EXP_S )  loop
	POP( EXP_S, EXP );
	NB := NB + 1;
        end loop;
        EXP_S := LIST( D( AS_EXP_S, INDEXED ) );
        while  not IS_EMPTY( EXP_S )  loop
	POP( EXP_S, EXP );
	K := K + 1;
	CODE_EXP( EXP );
	if  CODI.CHECKS_ENABLED  then							-- LRM 4.1.1
	  PUT_LINE( tab & "DUP" );
	  CHAMP_EN_TETE( INF, ARR, "FST_" & IMAGE( K ) );
	  PUT_LINE( tab & "CLT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  PUT_LINE( tab & "DUP" );
	  CHAMP_EN_TETE( INF, ARR, "LST_" & IMAGE( K ) );
	  PUT_LINE( tab & "CGT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	end if;
	CHAMP_EN_TETE( INF, ARR, "FST_" & IMAGE( K ) );
	PUT_LINE( tab & "SUB" );
	if  K < NB  then
	  CHAMP_EN_TETE( INF, ARR, "SIZ_" & IMAGE( K ) );				-- pas de la dimension (bits)
	else
	  CHAMP_EN_TETE( INF, ARR, "COMP_SIZ" );
	end if;
	PUT_LINE( tab & "LI" & tab & "3" );
	PUT_LINE( tab & "SAR" );								-- bits -> octets
	PUT_LINE( tab & "MUL" );
	PUT_LINE( tab & "ADD" );
        end loop;
      end;
      return;
    end if;

```

### CODE_SLICE — X(L .. H) : FST lu dans l'en-tête, contrôle de la tranche

**Ancre**

```ada
      SLICE_ARRAY_TYPE := D( SM_BASE_TYPE, SLICE_ARRAY_TYPE );
    end if;

    SLICE_COMP_TYPE := D( SM_COMP_TYPE, SLICE_ARRAY_TYPE );
    COMP_SIZE := COMP_SIZE_BITS( SLICE_COMP_TYPE );

```

**Bloc à remplacer**

```ada
    if  CODI.EST_SELECTION_DYNAMIQUE( NAME )  then						--| option B : R.A(L..H), A dynamique --
```

**Bloc à insérer à la place**

```ada
    if  PREFIXE_ACCES_TABLEAU( NAME ) /= TREE_VOID  then					--| Q1b : X(L..H), X.all(L..H) --
      declare										--| FIRST(prefixe) lu dans l'en-tete
        ACC_EXP	: TREE		:= PREFIXE_ACCES_TABLEAU( NAME );
        ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, ACC_EXP ) );
        INF	: LABEL_TYPE	:= CODE_INFO_ACCES( ACC_EXP );				-- @donnees en sommet
        VIDE	:constant STRING	:= LABEL_STR( NEW_LABEL );
      begin
        if  CODI.CHECKS_ENABLED  then							-- LRM 4.1.2 : tranche NON vide
	CODE_EXP( D( AS_EXP2, DISCRETE_RANGE ) );						-- dans les bornes du prefixe
	CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & VIDE );
	CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );
	CHAMP_EN_TETE( INF, ARR, "FST_1" );
	PUT_LINE( tab & "CLT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	CODE_EXP( D( AS_EXP2, DISCRETE_RANGE ) );
	CHAMP_EN_TETE( INF, ARR, "LST_1" );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	PUT_LINE( VIDE & ':' );
        end if;
        CODE_EXP( D( AS_EXP1, DISCRETE_RANGE ) );
        CHAMP_EN_TETE( INF, ARR, "FST_1" );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "LI" & tab & IMAGE( COMP_SIZE / CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "MUL" );
        PUT_LINE( tab & "ADD" );
      end;

    elsif  CODI.EST_SELECTION_DYNAMIQUE( NAME )  then						--| option B : R.A(L..H), A dynamique --
```

### PREFIX_NAME_STR — préfixe X.all

**Ancre**

```ada
	-- CODE_ATTRIBUTE ne sont jamais prises pour ces prefixes (interception
	-- en tete du begin), mais l'ELABORATION ne doit plus tuer l'entree.
    begin
      if  PREFIX_NAME.TY = DN_FUNCTION_CALL
       or else  PREFIX_NAME.TY = DN_INDEXED
       or else  PREFIX_NAME.TY = DN_SLICE
```

**Bloc à remplacer**

```ada
      then
        return "";
      else
        return  PRINT_NAME( D( LX_SYMREP, PREFIX_NAME ) );
      end if;

    end	PREFIX_NAME_STR;
	---------------

```

**Bloc à insérer à la place**

```ada
       or else  PREFIX_NAME.TY = DN_ALL							--| Q1b : X.all'LENGTH
      then
        return "";
      else
        return  PRINT_NAME( D( LX_SYMREP, PREFIX_NAME ) );
      end if;

    end	PREFIX_NAME_STR;
	---------------


		------------
    function	DEFN_OU_VIDE	( N :TREE )	return TREE
    is		------------
	-- Q1b : un prefixe X.all (DN_ALL) n'a pas de SM_DEFN.
    begin
      if  N.TY in CLASS_DESIGNATOR  then
        return D( SM_DEFN, N );
      end if;
      return TREE_VOID;
    end	DEFN_OU_VIDE;
	------------

```

### CODE_FIRST_LAST — préfixe X.all (DEFN_OU_VIDE) et borne lue dans l'en-tête

**Ancre**

```ada
    end	CODE_SCALAR_SUBTYPE_FIRST_LAST;
	------------------------------

		---------------
    procedure	CODE_FIRST_LAST	( IS_LAST :BOOLEAN )
    is		---------------
```

**Bloc à remplacer**

```ada
      PREFIX_DEFN		: TREE		:= D( SM_DEFN, PREFIX_NAME );
      PREFIX_LVL		: INTEGER;

    begin
```

**Bloc à insérer à la place**

```ada
      PREFIX_DEFN		: TREE		:= DEFN_OU_VIDE( PREFIX_NAME );
      PREFIX_LVL		: INTEGER;

    begin
      if  PREFIXE_ACCES_TABLEAU( RAW_PREFIX ) /= TREE_VOID  then					--| Q1b : borne lue dans l'en-tete
        declare
	ACC_EXP	: TREE		:= PREFIXE_ACCES_TABLEAU( RAW_PREFIX );
	ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, ACC_EXP ) );
	INF	: LABEL_TYPE	:= CODE_INFO_ACCES( ACC_EXP );
	DIM	: INTEGER		:= 1;
        begin
	if  D( AS_EXP, ATTRIBUTE ) /= TREE_VOID  then
	  DIM := DI( SM_VALUE, D( AS_EXP, ATTRIBUTE ) );
	end if;
	PUT_LINE( tab & "DROP" );								-- @donnees inutile
	if  IS_LAST  then
	  CHAMP_EN_TETE( INF, ARR, "LST_" & IMAGE( DIM ) );
	else
	  CHAMP_EN_TETE( INF, ARR, "FST_" & IMAGE( DIM ) );
	end if;
        end;
        return;
      end if;

```

### CODE_LENGTH — idem

**Ancre**

```ada
	----------

		-----------
    procedure	CODE_LENGTH
    is		-----------

```

**Bloc à remplacer**

```ada
      PREFIX_DEFN		: TREE		:= D( SM_DEFN, PREFIX_NAME );					-- toujours present
      PREFIX_TYPE		: TREE		:= TREE_VOID;						-- differe : marque de type -> pas de SM_EXP_TYPE

    begin
```

**Bloc à insérer à la place**

```ada
      PREFIX_DEFN		: TREE		:= DEFN_OU_VIDE( PREFIX_NAME );					-- toujours present
      PREFIX_TYPE		: TREE		:= TREE_VOID;						-- differe : marque de type -> pas de SM_EXP_TYPE

    begin
      if  PREFIXE_ACCES_TABLEAU( RAW_PREFIX ) /= TREE_VOID  then					--| Q1b : LST - FST + 1 de l'en-tete
        declare
	ACC_EXP	: TREE		:= PREFIXE_ACCES_TABLEAU( RAW_PREFIX );
	ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, ACC_EXP ) );
	INF	: LABEL_TYPE	:= CODE_INFO_ACCES( ACC_EXP );
	DIM	: INTEGER		:= 1;
        begin
	if  D( AS_EXP, ATTRIBUTE ) /= TREE_VOID  then
	  DIM := DI( SM_VALUE, D( AS_EXP, ATTRIBUTE ) );
	end if;
	PUT_LINE( tab & "DROP" );
	CHAMP_EN_TETE( INF, ARR, "LST_" & IMAGE( DIM ) );
	CHAMP_EN_TETE( INF, ARR, "FST_" & IMAGE( DIM ) );
	PUT_LINE( tab & "SUB" );
	PUT_LINE( tab & "INC" );
	PUT_LINE( tab & "CLAMP0" );
        end;
        return;
      end if;

```

### CODE_SMALL (et nouvelle fonction DEFN_OU_VIDE) — préfixe sans SM_DEFN

**Ancre**

```ada
	---------


		----------
    procedure	CODE_SMALL
    is		----------
```

**Bloc à remplacer**

```ada
      PREFIX_DEFN		: TREE		:= D( SM_DEFN, PREFIX_NAME );
```

**Bloc à insérer à la place**

```ada
      PREFIX_DEFN		: TREE		:= DEFN_OU_VIDE( PREFIX_NAME );
```

### CODE_AFFECTATION_EN_TETE (nouvelle) et CODE_ARRAY_OPERAND — opérande X.all

**Ancre**

```ada
	    PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".__MUTABLE" );

	  end	CODE_COPIE_RECORD_DYNAMIQUE;
		---------------------------


```

**Bloc à remplacer**

```ada
			------------------
	  procedure	CODE_ARRAY_OPERAND ( E : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
				     CONTRAINTE_APPLICABLE :BOOLEAN := FALSE )
	  is		------------------
	    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  begin
	    if  E.TY = DN_STRING_LITERAL  then
```

**Bloc à insérer à la place**

```ada
			------------------------
	  procedure	CODE_AFFECTATION_EN_TETE	( DST_ALL, SRC_EXP :TREE )
	  is		------------------------
	-- Q1b : X.all := V.  Longueur de chaque dimension de V egale a celle de
	-- l'en-tete (LRM 5.2.1, glissement), sinon CONSTRAINT_ERROR ; puis copie
	-- de SIZ(en-tete) / 8 octets.
	    ACC_EXP	: TREE		:= PREFIXE_ACCES_TABLEAU( DST_ALL, IMPLICITE => FALSE );
	    ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, ACC_EXP ) );
	    N	:constant STRING	:= "" & LABEL_STR( NEW_LABEL );
	    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    DST	:constant STRING	:= "__AFD" & N;
	    SRC_D	:constant STRING	:= "__AFS" & N;
	    SRC_I	:constant STRING	:= "__AFI" & N;
	    INF	: LABEL_TYPE;
	    NB	: NATURAL		:= ( TAILLE_INFO_TABLEAU( ARR ) - 4 ) / 12;

	    procedure	CHAMP_SOURCE	( CHAMP :STRING )
	    is
	    begin
	      PUT( tab & "LID" & tab & LVL & ", " & SRC_I & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
	      PUT_LINE( TYPE_INFO_STR( ARR ) & "." & CHAMP );
	    end	CHAMP_SOURCE;

	  begin
	    PUT_LINE( "VAR " & DST & ", Q" );
	    PUT_LINE( "VAR " & SRC_D & ", Q" );
	    PUT_LINE( "VAR " & SRC_I & ", Q" );
	    INF := CODE_INFO_ACCES( ACC_EXP );							-- @donnees destination
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & DST );
	    CODE_ARRAY_OPERAND( SRC_EXP, "AFF_" & N, ARR );						-- @doublet source
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "LA" & tab & "-1, 0" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_D );
	    PUT_LINE( tab & "LA" & tab & "-1, 8" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_I );

	    if  CODI.CHECKS_ENABLED  then
	      for  K in 1 .. NB  loop
	        CHAMP_SOURCE( "LST_" & IMAGE( K ) );
	        CHAMP_SOURCE( "FST_" & IMAGE( K ) );
	        PUT_LINE( tab & "SUB" );
	        PUT_LINE( tab & "INC" );
	        PUT_LINE( tab & "CLAMP0" );
	        CHAMP_EN_TETE( INF, ARR, "LST_" & IMAGE( K ) );
	        CHAMP_EN_TETE( INF, ARR, "FST_" & IMAGE( K ) );
	        PUT_LINE( tab & "SUB" );
	        PUT_LINE( tab & "INC" );
	        PUT_LINE( tab & "CLAMP0" );
	        PUT_LINE( tab & "CNE" );
	        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      end loop;
	    end if;

	    PUT_LINE( tab & "LA" & tab & LVL & ", " & DST );
	    CHAMP_EN_TETE( INF, ARR, "SIZ" );
	    PUT_LINE( tab & "LI" & tab & "3" );
	    PUT_LINE( tab & "SAR" );
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_D );
	    PUT_LINE( tab & "BLKMOV" );
	  end	CODE_AFFECTATION_EN_TETE;
		------------------------


			------------------
	  procedure	CODE_ARRAY_OPERAND ( E : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
				     CONTRAINTE_APPLICABLE :BOOLEAN := FALSE )
	  is		------------------
	    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  begin
	    if  PREFIXE_ACCES_TABLEAU( E, IMPLICITE => FALSE ) /= TREE_VOID  then
	    -- Q1b : X.all, X acces a tableau non contraint -> doublet ( @donnees,
	    -- @donnees - H ) : l'en-tete EST un bloc info ordinaire.
	      declare
	        INF	: LABEL_TYPE	:= CODE_INFO_ACCES( PREFIXE_ACCES_TABLEAU( E, IMPLICITE => FALSE ) );
	      begin
	        PUT_LINE( "VAR" & tab & ANON & "_disp, Q" );
	        PUT_LINE( "VAR" & tab & ANON & "__u,   Q" );
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );
	        PUT_LINE( tab & "LA  " & LVL & ", __INF" & LABEL_STR( INF ) );
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );
	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );
	      end;

	    elsif  E.TY = DN_STRING_LITERAL  then
```

### Nouveaux sous-programmes avant CODE_QUALIFIED_ALLOCATOR : COMPATIBILITE_INDICES, ECRIRE_EN_TETE, ALLOUER_EN_TETE_CONTRAINT, ALLOUER_EN_TETE_COPIE, ALLOUER_CONTRAINT_COPIE ; aiguillage en tête de CODE_QUALIFIED_ALLOCATOR

**Ancre**

```ada
    end if;

  end	CODE_FUNCTION_CALL;
	------------------


```

**Bloc à remplacer**

```ada
				------------------------
  procedure			CODE_QUALIFIED_ALLOCATOR	( QUALIFIED_ALLOCATOR :TREE )
  is				------------------------

    QUALIFIED	: TREE		:= D( AS_QUALIFIED, QUALIFIED_ALLOCATOR );
    DESIG_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, QUALIFIED ) );
    ANON		:constant STRING	:= "NEW_" & NEW_LABEL;

    DESIG_NAME	: TREE		:= D( XD_SOURCE_NAME, DESIG_TYPE );
    DESIG_STR	:constant STRING	:= TYPE_INFO_STR( DESIG_TYPE );

  begin
```

**Bloc à insérer à la place**

```ada
			----------------------
  procedure		COMPATIBILITE_INDICES	( ARR :TREE; K :NATURAL; INFO :STRING; FST, LST :STRING := "" )
  is			----------------------
	-- LRM 3.6.1 : intervalle NON vide de la dimension K -> ses bornes dans
	-- le sous-type d'indice de ARR, sinon CONSTRAINT_ERROR.  Bornes lues
	-- soit dans un bloc info pointe par la variable INFO (FST_k / LST_k du
	-- type ARR), soit, INFO = "", dans les variables D nommees FST et LST.
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_S, ARR ) );
    IDX		: TREE;
    VIDE		:constant STRING	:= LABEL_STR( NEW_LABEL );

    procedure	BORNE	( IS_LAST :BOOLEAN )
    is
    begin
      if  INFO = ""  then
        if  IS_LAST  then  PUT_LINE( tab & "LD" & tab & LVL & ", " & LST );
        else  PUT_LINE( tab & "LD" & tab & LVL & ", " & FST );  end if;
      else
        PUT( tab & "LID" & tab & LVL & ", " & INFO & ", " );
        REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
        if  IS_LAST  then  PUT_LINE( TYPE_INFO_STR( ARR ) & ".LST_" & IMAGE( K ) );
        else  PUT_LINE( TYPE_INFO_STR( ARR ) & ".FST_" & IMAGE( K ) );  end if;
      end if;
    end	BORNE;

  begin
    if  not CODI.CHECKS_ENABLED  then
      return;
    end if;
    for  I in 1 .. K  loop
      POP( IDX_S, IDX );
    end loop;
    BORNE( TRUE );
    BORNE( FALSE );
    PUT_LINE( tab & "CLT" );
    PUT_LINE( tab & "BT" & tab & VIDE );
    BORNE( FALSE );
    DECLARATIONS.CODE_BORNE_SOUS_TYPE( IDX, IS_LAST => FALSE );
    PUT_LINE( tab & "CLT" );
    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
    BORNE( TRUE );
    DECLARATIONS.CODE_BORNE_SOUS_TYPE( IDX, IS_LAST => TRUE );
    PUT_LINE( tab & "CGT" );
    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
    PUT_LINE( VIDE & ':' );
  end	COMPATIBILITE_INDICES;
	---------------------


			---------------------
  procedure		ECRIRE_EN_TETE		( BASE :STRING; ARR :TREE; CHAMP :STRING; VALEUR :STRING )
  is			---------------------
	-- Q1b : [__AB<n> + deplacement(CHAMP)] := valeur D.  VALEUR est une ligne
	-- LLIR complete qui empile la valeur (LD lvl, var | LI n).
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
  begin
    PUT_LINE( tab & "LA" & tab & LVL & ", " & BASE );
    if  CHAMP /= "SIZ"  then
      PUT( tab & "LVA" & tab & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
      PUT_LINE( TYPE_INFO_STR( ARR ) & "." & CHAMP );
    end if;
    PUT_LINE( VALEUR );
    PUT_LINE( tab & "SD" );
  end	ECRIRE_EN_TETE;
	--------------


			----------------------------
  procedure		ALLOUER_EN_TETE_CONTRAINT	( DESIG :TREE; ARR :TREE )
  is			----------------------------
	-- Q1b : new T (L1 .. H1, ...) / new S (S sous-type contraint de T non
	-- contraint).  Bornes evaluees UNE fois, pas des dimensions, en-tete
	-- ecrit, donnees laissees a zero (tas neuf : acces null).  Laisse
	-- l'@donnees = valeur d'acces.
    N		:constant STRING	:= "" & NEW_LABEL;
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    BASE		:constant STRING	:= "__AB" & N;
    H		: NATURAL		:= TAILLE_EN_TETE( ARR );
    COMP_BITS	: INTEGER		:= COMP_SIZE_BITS( D( SM_COMP_TYPE, ARR ) );
    IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, DESIG ) );
    IDX		: TREE;
    NB		: NATURAL		:= 0;

    function	V	( NOM :STRING; K :NATURAL )	return STRING
    is
    begin
      return "__A" & NOM & N & '_' & IMAGE( K );
    end	V;

  begin
    PUT_LINE( "VAR " & BASE & ", Q" );
    PUT_LINE( "VAR __ASIZ" & N & ", D" );
    while  not IS_EMPTY( IDX_S )  loop								-- bornes, une evaluation
      POP( IDX_S, IDX );
      NB := NB + 1;
      PUT_LINE( "VAR " & V( "F", NB ) & ", D" );
      PUT_LINE( "VAR " & V( "L", NB ) & ", D" );
      PUT_LINE( "VAR " & V( "S", NB ) & ", D" );
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
      PUT_LINE( tab & "SD" & tab & LVL & ", " & V( "F", NB ) );
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
      PUT_LINE( tab & "SD" & tab & LVL & ", " & V( "L", NB ) );
      COMPATIBILITE_INDICES( ARR, NB, "", V( "F", NB ), V( "L", NB ) );
    end loop;

    PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );						-- pas de la derniere dimension
    for  K in reverse 1 .. NB  loop
      if  K < NB  then
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SD" & tab & LVL & ", " & V( "S", K ) );					-- SIZ_k = pas de la dimension k
      end if;
      PUT_LINE( tab & "LD" & tab & LVL & ", " & V( "L", K ) );
      PUT_LINE( tab & "LD" & tab & LVL & ", " & V( "F", K ) );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "CLAMP0" );
      PUT_LINE( tab & "MUL" );
    end loop;
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "SD" & tab & LVL & ", __ASIZ" & N );						-- SIZ (bits)
    PUT_LINE( tab & "LI" & tab & "3" );
    PUT_LINE( tab & "SAR" );
    PUT_LINE( tab & "LI" & tab & IMAGE( H ) );
    PUT_LINE( tab & "ADD" );
    PUT_LINE( tab & "HEAP_ALLOC" );
    PUT_LINE( tab & "SA" & tab & LVL & ", " & BASE );

    ECRIRE_EN_TETE( BASE, ARR, "SIZ", tab & "LD" & tab & LVL & ", __ASIZ" & N );
    ECRIRE_EN_TETE( BASE, ARR, "COMP_SIZ", tab & "LI" & tab & IMAGE( COMP_BITS ) );
    for  K in 1 .. NB  loop
      ECRIRE_EN_TETE( BASE, ARR, "FST_" & IMAGE( K ), tab & "LD" & tab & LVL & ", " & V( "F", K ) );
      ECRIRE_EN_TETE( BASE, ARR, "LST_" & IMAGE( K ), tab & "LD" & tab & LVL & ", " & V( "L", K ) );
      if  K < NB  then
        ECRIRE_EN_TETE( BASE, ARR, "SIZ_" & IMAGE( K ), tab & "LD" & tab & LVL & ", " & V( "S", K ) );
      end if;
    end loop;

    PUT_LINE( tab & "LA" & tab & LVL & ", " & BASE );
    PUT_LINE( tab & "LI" & tab & IMAGE( H ) );
    PUT_LINE( tab & "ADD" );									-- @donnees

  end	ALLOUER_EN_TETE_CONTRAINT;
	-------------------------


			-------------------------
  procedure		ALLOUER_EN_TETE_COPIE	( QUALIFIED :TREE; ARR :TREE )
  is			-------------------------
	-- Q1b : new T'( expression ) -- litteral, agregat, objet, tranche, appel,
	-- concatenation : doublet de la source, copie de son bloc info (bornes de
	-- la source, LRM 4.8) puis de ses donnees.  T'(...) sous-type contraint :
	-- bornes de la source egales aux siennes (LRM 4.7), sinon CONSTRAINT_ERROR.
    N		:constant STRING	:= "" & NEW_LABEL;
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    BASE		:constant STRING	:= "__AB" & N;
    SRC_D		:constant STRING	:= "__ASD" & N;
    SRC_I		:constant STRING	:= "__ASI" & N;
    H		: NATURAL		:= TAILLE_EN_TETE( ARR );
    QUAL_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, QUALIFIED ) );
    EXP		: TREE		:= D( AS_EXP, QUALIFIED );

    procedure	CHAMP_SOURCE	( CHAMP :STRING )
    is
    begin
      PUT( tab & "LID" & tab & LVL & ", " & SRC_I & ", " );
      if  CHAMP = "SIZ"  then
        PUT_LINE( "0" );
      else
        REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
        PUT_LINE( TYPE_INFO_STR( ARR ) & "." & CHAMP );
      end if;
    end	CHAMP_SOURCE;

  begin
    PUT_LINE( "VAR " & BASE & ", Q" );
    PUT_LINE( "VAR " & SRC_D & ", Q" );
    PUT_LINE( "VAR " & SRC_I & ", Q" );
    while  EXP.TY = DN_PARENTHESIZED  loop
      EXP := D( AS_EXP, EXP );
    end loop;
    CODE_ARRAY_OPERAND( EXP, "ALQ_" & N, QUAL_TYPE,
		    CONTRAINTE_APPLICABLE => QUAL_TYPE.TY = DN_CONSTRAINED_ARRAY );		-- @doublet
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "LA" & tab & "-1, 0" );
    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_D );
    PUT_LINE( tab & "LA" & tab & "-1, 8" );
    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_I );

    if  CODI.CHECKS_ENABLED  and then  QUAL_TYPE.TY = DN_CONSTRAINED_ARRAY  then
      declare
        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, QUAL_TYPE ) );
        IDX	: TREE;
        K	: NATURAL		:= 0;
      begin
        while  not IS_EMPTY( IDX_S )  loop
	POP( IDX_S, IDX );
	K := K + 1;
	CHAMP_SOURCE( "FST_" & IMAGE( K ) );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	CHAMP_SOURCE( "LST_" & IMAGE( K ) );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
      end;
    end if;

    for  K in 1 .. ( TAILLE_INFO_TABLEAU( ARR ) - 4 ) / 12  loop					-- LRM 3.6.1 / 4.8 : bornes
      COMPATIBILITE_INDICES( ARR, K, SRC_I );							-- de la source
    end loop;

    CHAMP_SOURCE( "SIZ" );
    PUT_LINE( tab & "LI" & tab & "3" );
    PUT_LINE( tab & "SAR" );
    PUT_LINE( tab & "LI" & tab & IMAGE( H ) );
    PUT_LINE( tab & "ADD" );
    PUT_LINE( tab & "HEAP_ALLOC" );
    PUT_LINE( tab & "SA" & tab & LVL & ", " & BASE );

    PUT_LINE( tab & "LA" & tab & LVL & ", " & BASE );						-- bloc info
    PUT_LINE( tab & "LI" & tab & IMAGE( TAILLE_INFO_TABLEAU( ARR ) ) );
    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_I );
    PUT_LINE( tab & "BLKMOV" );

    PUT_LINE( tab & "LA" & tab & LVL & ", " & BASE );						-- donnees
    PUT_LINE( tab & "LI" & tab & IMAGE( H ) );
    PUT_LINE( tab & "ADD" );
    CHAMP_SOURCE( "SIZ" );
    PUT_LINE( tab & "LI" & tab & "3" );
    PUT_LINE( tab & "SAR" );
    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_D );
    PUT_LINE( tab & "BLKMOV" );

    PUT_LINE( tab & "LA" & tab & LVL & ", " & BASE );
    PUT_LINE( tab & "LI" & tab & IMAGE( H ) );
    PUT_LINE( tab & "ADD" );									-- @donnees

  end	ALLOUER_EN_TETE_COPIE;
	---------------------


			-----------------------
  procedure		ALLOUER_CONTRAINT_COPIE	( QUALIFIED :TREE; DESIG_C :TREE )
  is			-----------------------
	-- Acces a tableau CONTRAINT (pas d'en-tete), new T'( X ) avec T non
	-- contraint : bornes de X egales a celles du designe (LRM 4.8), sinon
	-- CONSTRAINT_ERROR ; bloc de SIZ(X) / 8 octets, copie.  @donnees.
    N		:constant STRING	:= "" & NEW_LABEL;
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    SRC_D		:constant STRING	:= "__ACD" & N;
    SRC_I		:constant STRING	:= "__ACI" & N;
    ARR		: TREE		:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, DESIG_C ) );
    IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, DESIG_C ) );
    IDX		: TREE;
    K		: NATURAL		:= 0;
    EXP		: TREE		:= D( AS_EXP, QUALIFIED );

    procedure	CHAMP_SOURCE	( CHAMP :STRING )
    is
    begin
      PUT( tab & "LID" & tab & LVL & ", " & SRC_I & ", " );
      if  CHAMP = "SIZ"  then
        PUT_LINE( "0" );
      else
        REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
        PUT_LINE( TYPE_INFO_STR( ARR ) & "." & CHAMP );
      end if;
    end	CHAMP_SOURCE;

  begin
    PUT_LINE( "VAR " & SRC_D & ", Q" );
    PUT_LINE( "VAR " & SRC_I & ", Q" );
    while  EXP.TY = DN_PARENTHESIZED  loop
      EXP := D( AS_EXP, EXP );
    end loop;
    CODE_ARRAY_OPERAND( EXP, "ACQ_" & N, FULL_TYPE_VIEW( D( SM_EXP_TYPE, QUALIFIED ) ) );
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "LA" & tab & "-1, 0" );
    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_D );
    PUT_LINE( tab & "LA" & tab & "-1, 8" );
    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_I );
    if  CODI.CHECKS_ENABLED  then
      while  not IS_EMPTY( IDX_S )  loop
        POP( IDX_S, IDX );
        K := K + 1;
        CHAMP_SOURCE( "FST_" & IMAGE( K ) );
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
        PUT_LINE( tab & "CNE" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        CHAMP_SOURCE( "LST_" & IMAGE( K ) );
        CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
        PUT_LINE( tab & "CNE" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      end loop;
    end if;
    CHAMP_SOURCE( "SIZ" );
    PUT_LINE( tab & "LI" & tab & "3" );
    PUT_LINE( tab & "SAR" );
    PUT_LINE( tab & "HEAP_ALLOC" );
    PUT_LINE( tab & "DUP" );									-- @DST (reste : valeur d'acces)
    CHAMP_SOURCE( "SIZ" );
    PUT_LINE( tab & "LI" & tab & "3" );
    PUT_LINE( tab & "SAR" );
    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_D );
    PUT_LINE( tab & "BLKMOV" );
  end	ALLOUER_CONTRAINT_COPIE;
	-----------------------


				------------------------
  procedure			CODE_QUALIFIED_ALLOCATOR	( QUALIFIED_ALLOCATOR :TREE )
  is				------------------------

    QUALIFIED	: TREE		:= D( AS_QUALIFIED, QUALIFIED_ALLOCATOR );
    DESIG_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, QUALIFIED ) );
    ANON		:constant STRING	:= "NEW_" & NEW_LABEL;

    DESIG_NAME	: TREE		:= D( XD_SOURCE_NAME, DESIG_TYPE );
    DESIG_STR	:constant STRING	:= TYPE_INFO_STR( DESIG_TYPE );

  begin
    if  EST_ACCES_TABLEAU_NC( D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) )  then				--| Q1b : en-tete de bornes
      ALLOUER_EN_TETE_COPIE( QUALIFIED, TABLEAU_DESIGNE( D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) ) );
      return;
    end if;

    if  TABLEAU_DESIGNE( D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) ) /= TREE_VOID
      and then  TABLEAU_DESIGNE( D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) ).TY = DN_CONSTRAINED_ARRAY
      and then  DESIG_TYPE.TY = DN_ARRAY
    then												--| acces a tableau contraint, T'( X ) non
      ALLOUER_CONTRAINT_COPIE( QUALIFIED, TABLEAU_DESIGNE( D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) ) );	--| contraint : bornes de X controlees (4.8)
      return;
    end if;

```

### CODE_QUALIFIED_ALLOCATOR — contrôle du sous-type désigné (LRM 4.8)

**Ancre**

```ada
    then
			--| new T'( expression ), T scalaire ou acces : valeur controlee
			--| contre le sous-type qualifie (4.7), rangee dans le bloc.
      PUT_LINE( tab & "DUP" );									-- @objet (reste : valeur d'acces)
      CODE_EXP( D( AS_EXP, QUALIFIED ) );
      CODE_RANGE_CHECK( D( SM_EXP_TYPE, QUALIFIED ) );
```

**Bloc à insérer après l'ancre**

```ada
      CODE_RANGE_CHECK( D( SM_DESIG_TYPE, FULL_TYPE_VIEW( D( SM_EXP_TYPE, QUALIFIED_ALLOCATOR ) ) ) );	-- LRM 4.8 : et le sous-type DESIGNE
```

### CODE_SUBTYPE_ALLOCATOR — aiguillage vers l'en-tête

**Ancre**

```ada
  is				----------------------
    DESIG_TYPE	: TREE	:= FULL_TYPE_VIEW( D( SM_DESIG_TYPE, SUBTYPE_ALLOCATOR ) );
    DESIG_NAME	: TREE	:= D( XD_SOURCE_NAME, DESIG_TYPE );
    DESIG_STR	:constant STRING := TYPE_INFO_STR( DESIG_TYPE );

  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  EST_ACCES_TABLEAU_NC( D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR ) )  then				--| Q1b : en-tete de bornes
      ALLOUER_EN_TETE_CONTRAINT( DESIG_TYPE, TABLEAU_DESIGNE( D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR ) ) );
      return;
    end if;

```

### CODE_RANGE_ATTRIBUTE_BOUND — X'RANGE lu dans l'en-tête

**Ancre**

```ada

    begin
      if  DIM_EXP /= TREE_VOID  then
        NUM_DIM := DI( SM_VALUE, DIM_EXP );
      end if;

```

**Bloc à insérer après l'ancre**

```ada
      if  PREFIXE_ACCES_TABLEAU( RAW_PREFIX ) /= TREE_VOID  then					--| Q1b : X'RANGE, X.all'RANGE
        declare
	ACC_EXP	: TREE		:= PREFIXE_ACCES_TABLEAU( RAW_PREFIX );
	ARR	: TREE		:= TABLEAU_DESIGNE( D( SM_EXP_TYPE, ACC_EXP ) );
	INF	: LABEL_TYPE	:= CODE_INFO_ACCES( ACC_EXP );
        begin
	PUT_LINE( tab & "DROP" );
	if  IS_LAST  then
	  CHAMP_EN_TETE( INF, ARR, "LST_" & IMAGE( NUM_DIM ) );
	else
	  CHAMP_EN_TETE( INF, ARR, "FST_" & IMAGE( NUM_DIM ) );
	end if;
        end;
        return;
      end if;

```

### CODE_ACCESS_CONSTRAINT_CHECK — désigné tableau à en-tête

**Ancre**

```ada
	-- de l'objet egaux a ceux de la contrainte, sinon CONSTRAINT_ERROR.
	-- Designe tableau contraint : bornes absentes de l'objet au tas (valeur
	-- d'acces = @donnees nue) -- pas de controle (consigne).
    DESIG	: TREE		:= FULL_TYPE_VIEW( D( SM_DESIG_TYPE, TYPE_SPEC ) );
    BASE_REC	: TREE;
  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  DESIG.TY = DN_CONSTRAINED_ARRAY  and then  EST_ACCES_TABLEAU_NC( TYPE_SPEC )  then
			--| Q1b : designe tableau a en-tete -- bornes de l'objet egales a
			--| celles de la contrainte, dimension par dimension.
      declare
        LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        ACC	:constant STRING	:= "__ACC" & NEW_LABEL;
        INF	:constant STRING	:= "__ACI" & NEW_LABEL;
        NUL	:constant STRING	:= LABEL_STR( NEW_LABEL );
        ARR	: TREE		:= TABLEAU_DESIGNE( TYPE_SPEC );
        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, DESIG ) );
        IDX	: TREE;
        K	: NATURAL		:= 0;

        procedure	BORNE	( CHAMP :STRING )
        is
        begin
	PUT( tab & "LID" & tab & LVL & ", " & INF & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
	PUT_LINE( TYPE_INFO_STR( ARR ) & "." & CHAMP );
        end	BORNE;

      begin
        PUT_LINE( "VAR " & ACC & ", Q" );
        PUT_LINE( "VAR " & INF & ", Q" );
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & ACC );
        PUT_LINE( tab & "LA" & tab & LVL & ", " & ACC );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "CEQ" );
        PUT_LINE( tab & "BT" & tab & NUL );							-- null : rien a controler
        PUT_LINE( tab & "LA" & tab & LVL & ", " & ACC );
        PUT_LINE( tab & "LI" & tab & IMAGE( TAILLE_EN_TETE( ARR ) ) );
        PUT_LINE( tab & "SUB" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & INF );
        while  not IS_EMPTY( IDX_S )  loop
	POP( IDX_S, IDX );
	K := K + 1;
	BORNE( "FST_" & IMAGE( K ) );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	BORNE( "LST_" & IMAGE( K ) );
	CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
        PUT_LINE( NUL & ':' );
      end;
      return;
    end if;

```

### CODE_ACCESS_CONSTRAINT_CHECK — test de null sur 64 bits

**Ancre**

```ada
      ID	: TREE;
    begin
      PUT_LINE( "VAR " & ACC & ", Q" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "SA" & tab & LVL & ", " & ACC );
      PUT_LINE( tab & "LA" & tab & LVL & ", " & ACC );
```

**Bloc à remplacer**

```ada
      PUT_LINE( tab & "BF" & tab & NUL );							-- null : rien a controler
```

**Bloc à insérer à la place**

```ada
      PUT_LINE( tab & "LI" & tab & "0" );								-- 64 bits : BT/BF ne testent que l'octet bas
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "BT" & tab & NUL );							-- null : rien a controler
```


## `expander-instructions.adb`

### INVERSE_RECURSE_ON_PARAMETERS — actuel X.all : doublet

**Ancre**

```ada

        INVERSE_RECURSE_ON_PARAMETERS;

        if  CODI.EST_SELECTION_DYNAMIQUE( ACT_PRM )  then						--| option B : doublet {donnees, descripteur}
	EXPRESSIONS.CODE_DOUBLET_DYNAMIQUE( ACT_PRM, "SELARG_" & NEW_LABEL );			--| (par reference, tout mode)

```

**Bloc à insérer après l'ancre**

```ada
        elsif  ACT_PRM.TY = DN_ALL
	and then  CODI.EST_ACCES_TABLEAU_NC( D( SM_EXP_TYPE, D( AS_NAME, ACT_PRM ) ) )
        then											--| Q1b : doublet ( @donnees, en-tete ),
	EXPRESSIONS.CODE_ARRAY_OPERAND( ACT_PRM, "ALLARG_" & NEW_LABEL,				--| par reference, tout mode
				  CODI.TABLEAU_DESIGNE( D( SM_EXP_TYPE, D( AS_NAME, ACT_PRM ) ) ) );

```

### INVERSE_RECURSE_ON_PARAMETERS — in out d'accès contraint : contrôle avant l'appel

**Ancre**

```ada

	-- E-D2 : gamme du SOUS-TYPE DU FORMEL (LRM 6.4.1), mode in seul.
	-- Les modes out/in_out posent une ADRESSE : pas de check ici
	-- (copy-back hors perimetre 1, consigne).
        if  FRM_PRM_ID.TY = DN_IN_ID  then
	EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, FRM_PRM_ID ) );
```

**Bloc à insérer après l'ancre**

```ada
        elsif  FRM_PRM_ID.TY = DN_IN_OUT_ID
	and then  D( SM_OBJ_TYPE, FRM_PRM_ID ).TY = DN_CONSTRAINED_ACCESS
	and then  ( ACT_PRM.TY = DN_USED_OBJECT_ID  or else  ACT_PRM.TY = DN_CONVERSION )	--| conversion : son propre controle (4.6)
        then											--| in out d'acces contraint (6.4.1) : la VALEUR
	EXPRESSIONS.CODE_EXP( ACT_PRM );							--| de l'actuel, controlee avant l'appel
	EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, FRM_PRM_ID ) );
	PUT_LINE( tab & "DROP" );
```

### CODE_PROCEDURE_CALL — out / in out d'accès contraint : contrôle au retour

**Ancre**

```ada
    else
      PUT( tab & "CALL" & tab );
      CODI.REGIONS_PATH( PROC_ID );
      PUT_LINE( " ," & SUB_NAME & '_' & LABEL_STR( LBL ) );
    end if;

```

**Bloc à insérer après l'ancre**

```ada
			--| LRM 6.4.1 : au RETOUR, un actuel out / in out de sous-type
			--| d'acces CONTRAINT doit encore satisfaire sa contrainte.
    if  CODI.CHECKS_ENABLED  then
      declare
        ACT_S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_PARAM_S, PROCEDURE_CALL ) );
        GRP_S	: SEQ_TYPE	:= LIST( D( AS_PARAM_S, D( SM_SPEC, PROC_ID ) ) );
        GRP	: TREE;
        ID_S	: SEQ_TYPE;
        ID	: TREE;
        ACT	: TREE;
      begin
        while  not IS_EMPTY( GRP_S )  loop
	POP( GRP_S, GRP );
	ID_S := LIST( D( AS_SOURCE_NAME_S, GRP ) );
	while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( ACT_S )  loop
	  POP( ID_S, ID );
	  POP( ACT_S, ACT );
	  if  ( ID.TY = DN_OUT_ID  or else  ID.TY = DN_IN_OUT_ID )
	    and then  ACT.TY = DN_USED_OBJECT_ID
	    and then  ( D( SM_DEFN, ACT ).TY in CLASS_VC_NAME  or else  D( SM_DEFN, ACT ).TY in CLASS_PARAM_NAME )
	    and then  D( SM_OBJ_TYPE, D( SM_DEFN, ACT ) ).TY = DN_CONSTRAINED_ACCESS
	  then
	    EXPRESSIONS.CODE_EXP( ACT );
	    EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, D( SM_DEFN, ACT ) ) );
	    PUT_LINE( tab & "DROP" );
	  end if;
	end loop;
        end loop;
      end;
    end if;

```

### CODE_ASSIGN — X.all := V avec en-tête

**Ancre**

```ada

      if  D( SM_EXP_TYPE, DST_NAME ).TY = DN_VOID  then
        PUT_LINE( "!!! CODE_ASSIGN: destination selected non typee ou composante inexistante probleme frontend probable" );
        raise PROGRAM_ERROR;
      end if;

```

**Bloc à remplacer**

```ada
      if  DST_NAME.TY = DN_ALL  then									-- AFFECTATION A UN ELEMENT POINTE
```

**Bloc à insérer à la place**

```ada
      if  DST_NAME.TY = DN_ALL
        and then  CODI.EST_ACCES_TABLEAU_NC( D( SM_EXP_TYPE, D( AS_NAME, DST_NAME ) ) )
      then												--| Q1b : bornes dans l'en-tete
        EXPRESSIONS.CODE_AFFECTATION_EN_TETE( DST_NAME, SRC_EXP );

      elsif  DST_NAME.TY = DN_ALL  then									-- AFFECTATION A UN ELEMENT POINTE
```


## `target_code.adb`

### Capacité de l'IR — ELT_MAX et OPS_MAX

**Ancre**

```ada
    --| INVERSE (LIFO fasmg, releve DIS_BONJOUR) juste apres le code ;
    --| ASM_SIZE en tout dernier. TAILLE et ADRESSE par element : champs
    --| poses en P2 (livraison TC-03).

    IR_FAULT		: exception;								--| refus bruyant (doctrine R6)

```

**Bloc à remplacer**

```ada
    ELT_MAX		:constant			:= 1_000_000;
    type ELT_ID		is range 0 .. ELT_MAX;

    OPS_MAX		:constant			:= 5_000_000;
```

**Bloc à insérer à la place**

```ada
    ELT_MAX		:constant			:= 1_500_000;							--| 1_000_000 atteint par l'autocompilation (expandeur, nov. 2026)
    type ELT_ID		is range 0 .. ELT_MAX;

    OPS_MAX		:constant			:= 7_500_000;							--| suit ELT_MAX
```

