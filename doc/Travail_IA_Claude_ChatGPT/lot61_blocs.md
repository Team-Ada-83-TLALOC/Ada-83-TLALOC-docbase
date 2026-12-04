# Lot 61 - attributs : 'VALUE et 'WIDTH des enumeres, 'IMAGE de CHARACTER, bornes d'un fixe derive

Sur le lot 60. Premier des deux lots d'attributs convenus avant les génériques : TROU « 'VALUE préfixe non entier » (6), « CODE_WIDTH type non traité » (6), « CODE_FIRST_LAST borne non statique d'un type dérivé » (6).

- **`T'VALUE` d'un énuméré** (CHARACTER et BOOLEAN compris) : nouvelle primitive cachée `ENUM_VALUE` de `_standrd.adb`, réciproque d'`ENUM_IMAGE` sur la même table (blancs de tête et de queue ignorés, identificateur sans casse, littéral caractère tel quel, CONSTRAINT_ERROR sinon). Rend la position (lot 60).
- **`CHARACTER'IMAGE`** par la table (`'A'`, `NUL`, `DEL`) au lieu de l'image du code ; les caractères non graphiques de STANDARD s'appellent `_nul`… : la table des littéraux s'écrit sans le `_` de tête (un identificateur Ada ne commence jamais par `_`).
- **`T'WIDTH`** (LRM 3.5.5) : énuméré — plus longue image des littéraux du sous-type, pliée si les bornes sont statiques, sinon primitive `ENUM_WIDTH` sur les bornes élaborées ; entier à bornes statiques — plus longue image des bornes (avant : d'après la taille, `INTEGER RANGE 1 .. 10` donnait 11) ; `T'BASE'WIDTH` porte sur le type de base.
- **`T'FIRST` / `T'LAST`** d'un fixe ou flottant dérivé : bornes du patron, comme pour un entier dérivé.

Le runtime change (`_standrd.adb`, deux primitives ajoutées **en fin de liste**, étiquettes `ENUM_VALUE_L9`, `ENUM_WIDTH_L10`) : recompiler `_standrd.adb` avec le reste.

Campagnes : T1 et T2 1 037 → **1 054** (+17), 0 perdu, TROU 48 → 30. Point fixe 9 872 824 octets. `T_a` (T2 du lot 60 sur ces sources) diffère du T2t — la table de CHARACTER de STANDARD (`NUL` au lieu de `_NUL`) — mais `T_b` = T2t. Témoin `attr61` (dans le patch) ; 103 témoins passent avec T1 et T2. Restent c35902b (`FIX4'LARGE`, borne réelle non pliée par le frontal) et c96005d (`TIME_ERROR` de CALENDAR).


Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `_standrd.adb`

### déclaration d'ENUM_VALUE et ENUM_WIDTH (en fin de liste : étiquettes L9, L10)

**Ancre**

```ada
  function		WIDTH		( BIT_SIZE :INTEGER )			return INTEGER;
  function		INTEGER_IMAGE	( ITEM :LONG_INTEGER )			return STRING;
  function		ENUM_IMAGE	( IMAGES :STRING; REP :INTEGER )	return STRING;
  function		INTEGER_VALUE	( S :STRING )				return LONG_INTEGER;
  function		INTEGER_POW	( X, N : LONG_INTEGER )			return LONG_INTEGER;
  function		CONCAT_STRING	( L, R :STRING )			return STRING;
```

**Bloc à insérer après l'ancre**

```ada
  function		ENUM_VALUE	( IMAGES :STRING; S :STRING )		return LONG_INTEGER;
  function		ENUM_WIDTH	( IMAGES :STRING; LO, HI :INTEGER )	return INTEGER;
```

### corps d'ENUM_VALUE et ENUM_WIDTH (fin du corps)

**Ancre**

```ada
    RES( L'LENGTH + 1 .. RES'LAST ) := R;
    return  RES;
  end	CONCAT_STRING;
	-------------


```

**Bloc à insérer après l'ancre**

```ada
			----------
  function		ENUM_VALUE	( IMAGES :STRING; S :STRING )	return LONG_INTEGER
  is			----------
  -- Lot 61 : primitive Ada cachee de 'VALUE des ENUMERES, reciproque
  -- d'ENUM_IMAGE.  Appelee par le code genere : CODE_VALUE empile le lieu
  -- resultat (qword), puis @doublet de S (l'argument, deja empile par
  -- l'appelant), puis le doublet IMAGES du type (use__info+16) -- les
  -- parametres arrivent en ordre inverse, comme pour ENUM_IMAGE.
  -- LRM 3.5.5 : blancs (espaces) de tete et de queue ignores ; un
  -- identificateur se compare sans tenir compte de la casse (les images
  -- de la table sont en majuscules), un litteral caractere tel quel.
  -- Aucune correspondance -> CONSTRAINT_ERROR.  Rend la POSITION (lot 60).
    F		: INTEGER	:= S'FIRST;
    L		: INTEGER	:= S'LAST;
    I		: INTEGER	:= IMAGES'FIRST;
    ITEM_REP	: INTEGER;
    LEN		: INTEGER;
    K		: INTEGER;
    C		: CHARACTER;
    EGAL	: BOOLEAN;
  begin
    while  F <= L  and then  S( F ) = ' '  loop					-- blancs de tete
      F := F + 1;
    end loop;
    while  L >= F  and then  S( L ) = ' '  loop					-- blancs de queue
      L := L - 1;
    end loop;
    if  F > L  then
      raise CONSTRAINT_ERROR;
    end if;

    while  I <= IMAGES'LAST  loop
      ITEM_REP := CHARACTER'POS( IMAGES( I ) );
      LEN	     := CHARACTER'POS( IMAGES( I + 1 ) );
      if  LEN = L - F + 1  then
        EGAL := TRUE;
        K := 0;
        while  EGAL  and then  K < LEN  loop
	C := S( F + K );
	if  S( F ) /= '''  and then  C >= 'a'  and then  C <= 'z'  then		-- identificateur : majuscules
	  C := CHARACTER'VAL( CHARACTER'POS( C ) - 32 );
	end if;
	EGAL := C = IMAGES( I + 2 + K );
	K := K + 1;
        end loop;
        if  EGAL  then
	return  LONG_INTEGER( ITEM_REP );
        end if;
      end if;
      I := I + 2 + LEN;
    end loop;

    raise CONSTRAINT_ERROR;

  end	ENUM_VALUE;
	----------


			----------
  function		ENUM_WIDTH	( IMAGES :STRING; LO, HI :INTEGER )	return INTEGER
  is			----------
  -- Lot 61 : 'WIDTH d'un sous-type ENUMERE a bornes dynamiques (LRM 3.5.5) :
  -- plus longue image des litteraux de positions LO .. HI (0 si l'intervalle
  -- est nul).  Les bornes statiques sont pliees par l'expanseur.  Appel :
  -- lieu resultat, puis HI, LO, IMAGES (ordre inverse, comme ENUM_IMAGE).
    I		: INTEGER	:= IMAGES'FIRST;
    ITEM_REP	: INTEGER;
    LEN		: INTEGER;
    W		: INTEGER	:= 0;
  begin
    while  I <= IMAGES'LAST  loop
      ITEM_REP := CHARACTER'POS( IMAGES( I ) );
      LEN	     := CHARACTER'POS( IMAGES( I + 1 ) );
      if  ITEM_REP >= LO  and then  ITEM_REP <= HI  and then  LEN > W  then
        W := LEN;
      end if;
      I := I + 2 + LEN;
    end loop;
    return  W;
  end	ENUM_WIDTH;
	----------


```


## `expander-declarations-types_decls.adb`

### CODE_ENUM_LITERAL_S : IMAGE_DE_TABLE (images sans '_')

**Ancre**

```ada
		-------------------
    procedure	CODE_ENUM_LITERAL_S		( ENUM_LITERAL_S :TREE )
    is
      ENUM_LITERAL_SEQ	: SEQ_TYPE	:= LIST ( ENUM_LITERAL_S );
      ENUM_LITERAL_ID	: TREE;
      LAST_LITERAL		: TREE;
```

**Bloc à remplacer**

```ada
    begin
      while  not IS_EMPTY( ENUM_LITERAL_SEQ )  loop
        POP( ENUM_LITERAL_SEQ, ENUM_LITERAL_ID );
        declare
	ENUM_ID_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, ENUM_LITERAL_ID ) );
```

**Bloc à insérer à la place**

```ada

      function	IMAGE_DE_TABLE	( S :STRING )	return STRING			--| lot 61 : les caracteres non graphiques
      is									--| de STANDARD s'appellent _nul, _soh... ;
      begin									--| leur image est NUL, SOH (LRM 3.5.5,
        if  S'LENGTH > 1  and then  S( S'FIRST ) = '_'  then			--| C.1) : un identificateur Ada ne
	return  S( S'FIRST + 1 .. S'LAST );					--| commence jamais par '_'
        end if;
        return  S;
      end	IMAGE_DE_TABLE;

    begin
      while  not IS_EMPTY( ENUM_LITERAL_SEQ )  loop
        POP( ENUM_LITERAL_SEQ, ENUM_LITERAL_ID );
        declare
	ENUM_ID_STR	:constant STRING	:= IMAGE_DE_TABLE( PRINT_NAME( D( LX_SYMREP, ENUM_LITERAL_ID ) ) );
```


## `expander-expressions-attributs.adb`

### CODE_FIRST_LAST : borne d'un fixe ou flottant dérivé

**Ancre**

```ada
		  if  IS_LAST  then								--| (c34005c)
		    PUT_LINE( TYPE_INFO_STR( PREFIX_TS ) & "._LST_" & IMAGE( DIM ) );
		  else
		    PUT_LINE( TYPE_INFO_STR( PREFIX_TS ) & "._FST_" & IMAGE( DIM ) );
		  end if;

```

**Bloc à remplacer**

```ada
		elsif  PREFIX_TS.TY = DN_INTEGER  or else  PREFIX_TS.TY = DN_ENUMERATION  then	--| entier ou enumere DERIVE a contrainte dynamique
```

**Bloc à insérer à la place**

```ada
		elsif  PREFIX_TS.TY = DN_INTEGER  or else  PREFIX_TS.TY = DN_ENUMERATION		--| entier ou enumere DERIVE a contrainte dynamique
		  or else  PREFIX_TS.TY = DN_FIXED  or else  PREFIX_TS.TY = DN_FLOAT  then		--| lot 61 : fixe ou flottant derive (borne reelle)
```

### CODE_IMAGE : CHARACTER par la table

**Ancre**

```ada
        while  TS /= TREE_VOID
	and then  D( SM_BASE_TYPE, TS ) /= TREE_VOID
	and then  D( SM_BASE_TYPE, TS ) /= TS  loop
	TS := D( SM_BASE_TYPE, TS );
        end loop;

```

**Bloc à remplacer**

```ada
        if      TS /= TREE_VOID
	and then  TS.TY = DN_ENUMERATION
	and then  D( XD_SOURCE_NAME, TS ) /= TREE_VOID
	and then  PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, TS ) ) ) /= "CHARACTER"
```

**Bloc à insérer à la place**

```ada
        if      TS /= TREE_VOID								--| lot 61 : CHARACTER aussi ('A' entre
	and then  TS.TY = DN_ENUMERATION						--| apostrophes, NUL... : table sans '_')
	and then  D( XD_SOURCE_NAME, TS ) /= TREE_VOID
```

### CODE_VALUE : énumérés ; BORNE_STATIQUE, LARGEUR_ENTIERE (nouvelles)

**Ancre**

```ada
        PUT( tab & "LI" & tab & '0' );
        if  CODI.DEBUG  then  PUT( tab50 & "; lieu resultat sur pile" );  end if;
        NEW_LINE;
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & ARG_TMP );			-- re-empiler @doublet
        PUT_LINE( tab & "CALL" & tab & "STANDARD. ,INTEGER_VALUE_L6" );		-- ATTENTION a ceci : changer synchro avec STANDARD

```

**Bloc à remplacer**

```ada
      else
        -- Enumere (tables de CODE_IMAGE a parcourir en inverse) et
        -- prefixes non resolus : NON instruits -- pas de besoin corpus.
        TROU( "CODE_ATTRIBUTE 'VALUE prefixe non entier" );
      end if;

    end	CODE_VALUE;
	----------


```

**Bloc à insérer à la place**

```ada
      elsif  TS /= TREE_VOID  and then  TS.TY = DN_ENUMERATION
        and then  D( XD_SOURCE_NAME, TS ) /= TREE_VOID
      then
			--| Lot 61 : ENUMERE (CHARACTER et BOOLEAN compris) : primitive cachee
			--| ENUM_VALUE( IMAGES, S ) -- la table de CODE_IMAGE parcourue en sens
			--| inverse ; parametres empiles en ordre inverse (S, puis IMAGES).
        PUT_LINE( "VAR" & tab & ARG_TMP & ", Q" );
        PUT_LINE( tab & "SA  " & LVL_STR & ", " & ARG_TMP );			-- depiler @doublet chaine
        PUT_LINE( tab & "LI" & tab & '0' );						-- lieu resultat
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & ARG_TMP );			-- S
        PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, TS ) ) & ", " );			-- IMAGES = use__info + 16
        CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TS ) );
        PUT_LINE( TYPE_INFO_STR( TS ) & ".use__info" );
        PUT_LINE( tab & "LI" & tab & "16" );
        PUT_LINE( tab & "ADD" );
        PUT_LINE( tab & "CALL" & tab & "STANDARD. ,ENUM_VALUE_L9" );		-- ATTENTION a ceci : changer synchro avec STANDARD

      else
        TROU( "CODE_ATTRIBUTE 'VALUE prefixe non discret" );			-- reels : 'VALUE n'existe pas (LRM 3.5.5)
      end if;

    end	CODE_VALUE;
	----------


		--------------
    function	BORNE_STATIQUE	( E :TREE )	return BOOLEAN			--| lot 61 : SM_VALUE entier (petit) pose
    is		--------------
      V	: TREE	:= D( SM_VALUE, E );
    begin
      return  V /= TREE_VOID  and then  V.PT = HI  and then  V.NOTY = DN_NUM_VAL;
    end	BORNE_STATIQUE;
	--------------

		---------------
    function	LARGEUR_ENTIERE	( RNG :TREE )	return INTEGER			--| lot 61 : 'WIDTH d'un intervalle entier
    is		---------------							--| statique (image : signe ou blanc)
      LO	: INTEGER	:= DI( SM_VALUE, D( AS_EXP1, RNG ) );
      HI	: INTEGER	:= DI( SM_VALUE, D( AS_EXP2, RNG ) );
      W1	: INTEGER	:= INTEGER'IMAGE( LO )'LENGTH;
      W2	: INTEGER	:= INTEGER'IMAGE( HI )'LENGTH;
    begin
      if  LO > HI  then
        return  0;
      elsif  W1 > W2  then
        return  W1;
      end if;
      return  W2;
    end	LARGEUR_ENTIERE;
	---------------

```

### CODE_WIDTH : T'BASE'WIDTH

**Ancre**

```ada
      end if;

      if  TYPE_SPEC.TY = DN_PRIVATE  or  TYPE_SPEC.TY = DN_L_PRIVATE  then
        TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
      end if;

```

**Bloc à insérer après l'ancre**

```ada
      if  PREFIX_HAS_BASE  and then  not IS_GENERIC_FORMAL_TYPE( PREFIX_DEFN )		--| lot 61 : T'BASE'WIDTH porte sur le
        and then  D( SM_BASE_TYPE, TYPE_SPEC ) /= TREE_VOID				--| type de base (c34001d)
      then
        TYPE_SPEC := D( SM_BASE_TYPE, TYPE_SPEC );
      end if;

```

### CODE_WIDTH : entiers, déclaration RNG

**Ancre**

```ada
	end;

      else
        case TYPE_SPEC.TY is
        when DN_INTEGER =>
	declare
```

**Bloc à insérer après l'ancre**

```ada
	  RNG	: TREE	:= D( SM_RANGE, TYPE_SPEC );
```

### CODE_WIDTH : entiers statiques, énumérés (statique et ENUM_WIDTH)

**Ancre**

```ada
	    end case;

	  end	SIGNED_WIDTH_FROM_SIZE;
		----------------------

	begin
```

**Bloc à remplacer**

```ada
	  BITS := DI( CD_IMPL_SIZE, TYPE_SPEC );
	  PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( SIGNED_WIDTH_FROM_SIZE( BITS ) ) );
	end;
```

**Bloc à insérer à la place**

```ada
	  if  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE
	    and then  BORNE_STATIQUE( D( AS_EXP1, RNG ) )  and then  BORNE_STATIQUE( D( AS_EXP2, RNG ) )
	  then									--| lot 61 (LRM 3.5.5) : plus longue image des
	    PUT_LINE( tab & "LI" & tab						--| valeurs du SOUS-TYPE (1 .. 10 -> 3),
		    & INTEGER'IMAGE( LARGEUR_ENTIERE( RNG ) ) );			--| 0 pour un intervalle nul
	  else
	    BITS := DI( CD_IMPL_SIZE, TYPE_SPEC );				-- bornes dynamiques : approximation par
	    PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( SIGNED_WIDTH_FROM_SIZE( BITS ) ) );	-- la taille (comportement d'origine)
	  end if;
	end;

        when DN_ENUMERATION =>							--| lot 61 (LRM 3.5.5) : plus longue image
	declare									--| des litteraux du sous-type (positions
	  BASE	: TREE		:= D( SM_BASE_TYPE, TYPE_SPEC );		--| FST .. LST) ; caractere : 'A' (3) ;
	  LITS	: SEQ_TYPE	:= LIST( D( SM_LITERAL_S, BASE ) );		--| non graphique de STANDARD : _nul -> NUL
	  LIT	: TREE;
	  RNG	: TREE		:= D( SM_RANGE, TYPE_SPEC );
	  LO	: INTEGER		:= INTEGER'FIRST;
	  HI	: INTEGER		:= INTEGER'LAST;
	  W	: INTEGER		:= 0;
	begin
	  if  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE  then
	    if  not BORNE_STATIQUE( D( AS_EXP1, RNG ) )  or else  not BORNE_STATIQUE( D( AS_EXP2, RNG ) )  then
			--| bornes DYNAMIQUES (TYPE T IS NEW P RANGE IDENT (A) .. B, c34001a ;
			--| sous-types de BOOLEAN, c35508a) : primitive ENUM_WIDTH sur la table,
			--| bornes elaborees du patron du sous-type ; ordre inverse des parametres.
	      PUT_LINE( tab & "LI" & tab & '0' );						-- lieu resultat
	      CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID => PREFIX_DEFN, TYPE_SPEC => TYPE_SPEC, IS_LAST => TRUE );
	      CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID => PREFIX_DEFN, TYPE_SPEC => TYPE_SPEC, IS_LAST => FALSE );
	      PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, BASE ) ) & ", " );				-- IMAGES = use__info + 16
	      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
	      PUT_LINE( TYPE_INFO_STR( BASE ) & ".use__info" );
	      PUT_LINE( tab & "LI" & tab & "16" );
	      PUT_LINE( tab & "ADD" );
	      PUT_LINE( tab & "CALL" & tab & "STANDARD. ,ENUM_WIDTH_L10" );			-- ATTENTION : synchro avec STANDARD
	      return;
	    end if;
	    LO := DI( SM_VALUE, D( AS_EXP1, RNG ) );
	    HI := DI( SM_VALUE, D( AS_EXP2, RNG ) );
	  end if;
	  while  not IS_EMPTY( LITS )  loop
	    POP( LITS, LIT );
	    if  DI( SM_POS, LIT ) >= LO  and then  DI( SM_POS, LIT ) <= HI  then
	      declare
	        NOM	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, LIT ) );
	        LG	: INTEGER		:= NOM'LENGTH;
	      begin
	        if  LG > 1  and then  NOM( NOM'FIRST ) = '_'  then  LG := LG - 1;  end if;
	        if  LG > W  then  W := LG;  end if;
	      end;
	    end if;
	  end loop;
	  PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( W ) );
	end;

```

