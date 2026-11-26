# Lot 30 — bornes et longueurs des tableaux initialisés ou affectés ; étiquettes fixes des primitives de STANDARD

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).

Cinq fichiers : `bin/_standrd.adb` (**régénérer `bin/ADA__LIB`**), `src/expander/expander-declarations.adb`,
`src/expander/expander-expressions.adb`, `src/expander/expander-instructions.adb`, `src/expander/expander.adb`.
Le patch `lot30.patch` s'applique sur l'état du lot 29 (`patch -p1`). Témoin : `bornes1`.

**1. Valeur d'un objet tableau convertie à son sous-type (LRM 3.2.1, 5.2.1, 4.6).** Avant ce lot :
- un objet contraint initialisé par un littéral ou par un appel prenait les bornes de la valeur
  (`S : STRING (3 .. 7) := "ABCDE"` donnait `S'FIRST = 1`) ;
- aucune longueur n'était contrôlée, ni à l'initialisation (littéral, objet, tranche, appel), ni à l'affectation
  d'un objet ou d'un formel tableau entier : la longueur de la destination était copiée quelle que soit la source.

Nouvelle procédure `EXPRESSIONS.CODE_COPIE_TABLEAU (SRC_EXP, ARR, DST_D, DST_I)`. La source est mise sous forme de
doublet par `CODE_ARRAY_OPERAND`. Les longueurs sont égales dimension par dimension, sauf si source et destination
sont toutes deux sans composant (règle du lot 23 ; c52103s l'exige). Les bornes restent celles de l'objet, puis
`SIZ (destination) / 8` octets sont copiés. Sites :
- `COMPILE_ARRAY_VAR` : objet **contraint** initialisé par toute forme sauf agrégat, expression qualifiée et
  composant tableau en ligne ;
- `CODE_ASSIGN`, affectation à un objet ou à un formel tableau, mêmes exclusions.

Exclusions, qui gardent la copie non contrôlée d'avant :
- composants tableau en ligne (`X := R.C`, `X := T (I)`) : `CODE_ARRAY_OPERAND` ne sait pas toujours ré-émettre
  leurs bornes ;
- agrégat qualifié (`T := A2'(…)`) : les bornes d'un agrégat **vide multidimensionnel** ne sont pas fiables. Le
  premier état perdait c52103s sur T2 seulement (lecture de mémoire non initialisée, même famille que c45264a).

**2. Littéral d'une variable non contrainte.** `S : STRING := "ABC"` pointait sur les données du littéral : une
modification de `S` se retrouvait à l'élaboration suivante (second appel d'une procédure). La variable reçoit
maintenant sa copie sur la co-pile. Une constante continue de partager le littéral.

**3. Étiquettes fixes des primitives de STANDARD.** Les étiquettes `NOM_Lnn` des primitives appelées par
l'expanseur dépendaient du nombre d'étiquettes produites par les corps qui les précèdent. Ce lot en ajoute, ce qui
décalait `INTEGER_VALUE`, `INTEGER_POW` et `CONCAT_STRING`. Les six primitives sont maintenant **déclarées en tête
du corps**, avant tout corps. Leur étiquette est fixée à la déclaration (`CD_LABEL` n'est pas repris quand le corps
suit une déclaration) : `WIDTH_L3`, `INTEGER_IMAGE_L4`, `ENUM_IMAGE_L5`, `INTEGER_VALUE_L6`, `INTEGER_POW_L7`,
`CONCAT_STRING_L8`. L'expanseur est resynchronisé. Une primitive nouvelle s'ajoute **en fin de liste**.

**Résultats.** T1m **765** (+2 : c46044b, c52104y), T2 **768** (mêmes gains), 0 perdu ; point fixe T2 = T3 ; T2 fait 8,41 Mo (+72 Ko) ; tous les témoins passent, plus `bornes1`. TLALOC lui-même ne contenait aucune affectation de longueurs différentes.



## `_standrd.adb`

### Partie déclarative du corps (avant WIDTH) : déclarations des primitives

**Ancre**

```ada
			end record;
  EXC_CTX0		: EXCEPTION_CONTEXT;							-- contexte-sentinelle : 7 qwords d'en-tete + FP(0)

```

**Bloc à insérer après l'ancre**

```ada

				-- PRIMITIVES APPELEES PAR L'EXPANSEUR (CALL STANDARD. ,NOM_Lnn) : declarees ici,
				-- avant tout corps, pour que leurs etiquettes ne dependent pas du code des corps.
				-- Ajouter une primitive EN FIN de liste ; resynchroniser l'expanseur si l'on change
				-- ce qui precede (types, objets).
  function		WIDTH		( BIT_SIZE :INTEGER )			return INTEGER;
  function		INTEGER_IMAGE	( ITEM :LONG_INTEGER )			return STRING;
  function		ENUM_IMAGE	( IMAGES :STRING; REP :INTEGER )	return STRING;
  function		INTEGER_VALUE	( S :STRING )				return LONG_INTEGER;
  function		INTEGER_POW	( X, N : LONG_INTEGER )			return LONG_INTEGER;
  function		CONCAT_STRING	( L, R :STRING )			return STRING;

```

### CONCAT_STRING (commentaire)

**Ancre**

```ada
  -- octet (CONCATENATION_OPERATOR) : convention fonction-tableau, descripteur
  -- resultat, puis R, puis L.  Meme resultat que le developpement en ligne :
  -- bornes 1 .. L'LENGTH + R'LENGTH, octets de L puis de R.  Ecrite SANS "&"
```

**Bloc à remplacer**

```ada
  -- (elle s'appellerait elle-meme).  Placee en FIN de corps : les etiquettes
  -- des primitives precedentes (WIDTH_L3 ... INTEGER_POW_L63) ne bougent pas.
    RES		: STRING( 1 .. L'LENGTH + R'LENGTH );
  begin
    RES( 1 .. L'LENGTH ) := L;
```

**Bloc à insérer à la place**

```ada
  -- (elle s'appellerait elle-meme).  Etiquette fixee par la declaration en
  -- tete de corps (CONCAT_STRING_L8, lot 30).
    RES		: STRING( 1 .. L'LENGTH + R'LENGTH );
  begin
    RES( 1 .. L'LENGTH ) := L;
```


## `expander-declarations.adb`

### COMPILE_ARRAY_VAR : nouvelle procédure locale LONGUEUR_LITTERAL (après COVAR_ALLOCATE)

**Ancre**

```ada
        end	COVAR_ALLOCATE;
		--------------

```

**Bloc à insérer après l'ancre**

```ada
			-----------------
	procedure		LONGUEUR_LITTERAL							--| lot 30 : longueur en octets du litteral
	is		-----------------							--| initial (SIZ de son info / 8)
	begin
	  PUT_LINE( tab & "LCA" & tab & VC_STR & ".info_ptr" );
	  PUT_LINE( tab & "LA" );
	  PUT_LINE( tab & "LD" & tab & ", 0" );
	  PUT_LINE( tab & "LI" & tab & "3" );
	  PUT_LINE( tab & "SAR" );
	end	LONGUEUR_LITTERAL;
		-----------------

```

### COMPILE_ARRAY_VAR, bloc INITIALIZE : objet contraint, littéral d'une variable non contrainte

**Ancre**

```ada
	  end if;
	elsif  INIT_EXP /= TREE_VOID  then

```

**Bloc à remplacer**

```ada
	  if  INIT_EXP.TY = DN_STRING_LITERAL								-- vraie constante chaine
	  then
	    EXPRESSIONS.CODE_STRING_LITERAL( INIT_EXP, VC_STR );

	    PUT_LINE( tab & "LCA" & tab & VC_STR & ".data_ptr" );
	    PUT_LINE( tab & "LA" );
	    PUT( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	    if  CODI.DEBUG  then PUT( tab50 & "; array data ptr at _disp" ); end if;
	    NEW_LINE;
```

**Bloc à insérer à la place**

```ada
	  if  TYPE_SPEC.TY /= DN_ARRAY								--| lot 30 : objet CONTRAINT, valeur convertie
	    and then  INIT_EXP.TY /= DN_AGGREGATE							--| implicitement a son sous-type (LRM 3.2.1, 5.2.1) :
	    and then  INIT_EXP.TY /= DN_QUALIFIED							--| longueurs controlees, bornes de l'objet
	    and then  not ( ( INIT_EXP.TY = DN_INDEXED  or else  INIT_EXP.TY = DN_SELECTED )		--| composant tableau inline : copie
			    and then  not CODI.EST_SELECTION_DYNAMIQUE( INIT_EXP ) )		--| non controlee, comme avant (bornes
	  then											--| du composant non re-emissibles)
	    COVAR_ALLOCATE;
	    EXPRESSIONS.CODE_COPIE_TABLEAU( INIT_EXP, TYPE_SPEC, VC_STR & "_disp", VC_STR & "__u" );

	  elsif  INIT_EXP.TY = DN_STRING_LITERAL							-- objet NON contraint : bornes du litteral
	  then
	    EXPRESSIONS.CODE_STRING_LITERAL( INIT_EXP, VC_STR );

	    if  VC_NAME.TY = DN_CONSTANT_ID  then							-- vraie constante chaine : donnees partagees
	      PUT_LINE( tab & "LCA" & tab & VC_STR & ".data_ptr" );
	      PUT_LINE( tab & "LA" );
	    else											--| lot 30 : VARIABLE -- copie propre ; partager
	      LONGUEUR_LITTERAL;								--| les donnees du litteral transmettait les
	      PUT_LINE( tab & "CO_VAR" );								--| modifications aux elaborations suivantes
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );			-- @DST
	      LONGUEUR_LITTERAL;									-- LEN
	      PUT_LINE( tab & "LCA" & tab & VC_STR & ".data_ptr" );
	      PUT_LINE( tab & "LA" );									-- @SRC
	      PUT_LINE( tab & "BLKMOV" );
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	    end if;
	    PUT( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	    if  CODI.DEBUG  then PUT( tab50 & "; array data ptr at _disp" ); end if;
	    NEW_LINE;
```


## `expander-expressions.adb`

### CODE_IMAGE : étiquette ENUM_IMAGE

**Ancre**

```ada
	  PUT_LINE( TYPE_NAME_STR & ".use__info" );
	  PUT_LINE( tab & "LI" & tab & "16" );
	  PUT_LINE( tab & "ADD" );
```

**Bloc à remplacer**

```ada
	  PUT_LINE( tab & "CALL" & tab & "STANDARD. ,ENUM_IMAGE_L31" );					-- ATTENTION a ceci : changer avec STANDARD
```

**Bloc à insérer à la place**

```ada
	  PUT_LINE( tab & "CALL" & tab & "STANDARD. ,ENUM_IMAGE_L5" );					-- ATTENTION a ceci : changer avec STANDARD
```

### CODE_IMAGE : étiquette INTEGER_IMAGE

**Ancre**

```ada
	if  TS = TREE_VOID  or else  TS.TY /= DN_INTEGER  then
	  PUT_LINE( "; CODE_IMAGE : prefixe non entier -- retombee image de position" );
	end if;
```

**Bloc à remplacer**

```ada
	PUT_LINE( tab & "CALL" & tab & "STANDARD. ,INTEGER_IMAGE_L11" );					-- ATTENTION a ceci : changer avec STANDARD
```

**Bloc à insérer à la place**

```ada
	PUT_LINE( tab & "CALL" & tab & "STANDARD. ,INTEGER_IMAGE_L4" );					-- ATTENTION a ceci : changer avec STANDARD
```

### CODE_VALUE : étiquette INTEGER_VALUE

**Ancre**

```ada
        if  CODI.DEBUG  then  PUT( tab50 & "; lieu resultat sur pile" );  end if;
        NEW_LINE;
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & ARG_TMP );			-- re-empiler @doublet
```

**Bloc à remplacer**

```ada
        PUT_LINE( tab & "CALL" & tab & "STANDARD. ,INTEGER_VALUE_L40" );		-- ATTENTION a ceci : changer synchro avec STANDARD
```

**Bloc à insérer à la place**

```ada
        PUT_LINE( tab & "CALL" & tab & "STANDARD. ,INTEGER_VALUE_L6" );		-- ATTENTION a ceci : changer synchro avec STANDARD
```

### Nouvelle procédure CODE_COPIE_TABLEAU (après CODE_AFFECTATION_EN_TETE)

**Ancre**

```ada
		------------------------


```

**Bloc à insérer après l'ancre**

```ada
			-------------------
	  procedure	CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING )
	  is		-------------------
	--| LRM 3.2.1, 5.2.1 : valeur affectee a un objet tableau (valeur initiale ou affectation),
	--| convertie implicitement au sous-type de l'objet (4.6) : longueurs egales dimension par
	--| dimension, sauf source et destination toutes deux sans composant ; glissement (les bornes
	--| restent celles de l'objet).  DST_D, DST_I : cellules du cadre courant contenant @donnees
	--| et @info de la destination.  Copie de SIZ (destination) / 8 octets.
	    N	:constant STRING	:= "" & LABEL_STR( NEW_LABEL );
	    LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	    SRC_D	:constant STRING	:= "__CTS" & N;
	    SRC_I	:constant STRING	:= "__CTI" & N;
	    SAUT	:constant STRING	:= "__CTV" & N;
	    NDIM	: INTEGER		:= 0;
	    IDX_S	: SEQ_TYPE		:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, ARR ) ) ) );
	    IDX	: TREE;

			---------
	    function	OFS_BORNE	( K :INTEGER;  IS_LAST :BOOLEAN )	return INTEGER		--| comme dans CONTROLE_CONVERSION_TABLEAU
	    is		---------
	      OFS	: INTEGER;
	    begin
	      if  K = NDIM  then  OFS := 8;  else  OFS := 20 + 12 * ( NDIM - 1 - K );  end if;
	      if  IS_LAST  then  OFS := OFS + 4;  end if;
	      return  OFS;
	    end	OFS_BORNE;
		---------

			-------
	    procedure	LONGUEUR	( CELLULE :STRING;  K :INTEGER )				--| longueur de la dimension K
	    is		-------
	    begin
	      PUT_LINE( tab & "LA  " & LVL & ", " & CELLULE );
	      PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS_BORNE( K, IS_LAST => TRUE ) ) );
	      PUT_LINE( tab & "LA  " & LVL & ", " & CELLULE );
	      PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS_BORNE( K, IS_LAST => FALSE ) ) );
	      PUT_LINE( tab & "SUB" );  PUT_LINE( tab & "INC" );  PUT_LINE( tab & "CLAMP0" );
	    end	LONGUEUR;
		-------

	  begin
	    while  not IS_EMPTY( IDX_S )  loop
	      POP( IDX_S, IDX );
	      NDIM := NDIM + 1;
	    end loop;

	    PUT_LINE( "VAR " & SRC_D & ", Q" );
	    PUT_LINE( "VAR " & SRC_I & ", Q" );
	    CODE_ARRAY_OPERAND( SRC_EXP, "CTA_" & N, ARR );						-- @doublet source
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "LA" & tab & "-1, 0" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_D );
	    PUT_LINE( tab & "LA" & tab & "-1, 8" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_I );

	    if  CODI.CHECKS_ENABLED  then
	      for  K in 1 .. NDIM  loop								--| source sans composant ?
		LONGUEUR( SRC_I, K );
		if  K > 1  then  PUT_LINE( tab & "MUL" );  end if;
	      end loop;
	      PUT_LINE( tab & "LI" & tab & "0" );  PUT_LINE( tab & "CEQ" );
	      for  K in 1 .. NDIM  loop								--| destination sans composant ?
		LONGUEUR( DST_I, K );
		if  K > 1  then  PUT_LINE( tab & "MUL" );  end if;
	      end loop;
	      PUT_LINE( tab & "LI" & tab & "0" );  PUT_LINE( tab & "CEQ" );
	      PUT_LINE( tab & "ET" );
	      PUT_LINE( tab & "BT" & tab & SAUT );						--| les deux : appariement vide
	      for  K in 1 .. NDIM  loop								--| longueurs egales
		LONGUEUR( SRC_I, K );  LONGUEUR( DST_I, K );
		PUT_LINE( tab & "CNE" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      end loop;
	      PUT_LINE( SAUT & ":" );
	    end if;

	    PUT_LINE( tab & "LA" & tab & LVL & ", " & DST_D );						-- @DST
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & DST_I );
	    PUT_LINE( tab & "LD" & tab & ", 0" );							-- LEN : SIZ (destination) / 8
	    PUT_LINE( tab & "LI" & tab & "3" );
	    PUT_LINE( tab & "SAR" );
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_D );						-- @SRC
	    PUT_LINE( tab & "BLKMOV" );
	  end	CODE_COPIE_TABLEAU;
		------------------


```

### CONCATENATION_OPERATOR : étiquette CONCAT_STRING

**Ancre**

```ada
	    PUT_LINE( tab & "LVA " & LVL & ", " & ANON_R & "_disp" );			-- descripteur resultat
	    PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_data" );			-- R
	    PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_data" );			-- L
```

**Bloc à remplacer**

```ada
	    PUT_LINE( tab & "CALL" & tab & "STANDARD. ,CONCAT_STRING_L69" );		-- ATTENTION a ceci : changer synchro avec STANDARD
```

**Bloc à insérer à la place**

```ada
	    PUT_LINE( tab & "CALL" & tab & "STANDARD. ,CONCAT_STRING_L8" );		-- ATTENTION a ceci : changer synchro avec STANDARD
```

### Exponentiation : étiquette INTEGER_POW

**Ancre**

```ada
	      NEW_LINE;
	      PUT_LINE( tab & "LQ  " & LVL_STR & ", " & POW_N );					-- re-empiler X (ordre source)
	      PUT_LINE( tab & "LQ  " & LVL_STR & ", " & POW_X );					-- puis N (sommet)
```

**Bloc à remplacer**

```ada
	      PUT_LINE( tab & "CALL" & tab & "STANDARD. ,INTEGER_POW_L63" );				-- ATTENTION a ceci : changer synchro avec STANDARD
	    end;
	  end if;

```

**Bloc à insérer à la place**

```ada
	      PUT_LINE( tab & "CALL" & tab & "STANDARD. ,INTEGER_POW_L7" );				-- ATTENTION a ceci : changer synchro avec STANDARD
	    end;
	  end if;

```


## `expander-instructions.adb`

### CODE_ASSIGN, DESTINATION_USED_OBJECT_ID : composant en ligne et agrégat qualifié (chemin conservé)

**Ancre**

```ada
	    end if;
	    EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, NAME_TYPE );

```

**Bloc à remplacer**

```ada
	  else
```

**Bloc à insérer à la place**

```ada
	  elsif  ( ( SRC_EXP.TY = DN_INDEXED  or else  SRC_EXP.TY = DN_SELECTED )		--| composant tableau inline (bornes non
		    and then  not CODI.EST_SELECTION_DYNAMIQUE( SRC_EXP ) )			--| re-emissibles en general), agregat
	    or else  ( SRC_EXP.TY = DN_QUALIFIED							--| qualifie (bornes d'un agregat vide
		       and then  D( AS_EXP, SRC_EXP ).TY = DN_AGGREGATE )			--| multidimensionnel non fiables, c52103s) :
	  then										--| copie non controlee, comme avant le lot 30
```

### CODE_ASSIGN, DESTINATION_USED_OBJECT_ID : autres sources, CODE_COPIE_TABLEAU

**Ancre**

```ada
	    end if;

	    PUT_LINE( tab & "BLKMOV" );
```

**Bloc à remplacer**

```ada
	  end if;


```

**Bloc à insérer à la place**

```ada

	  else										--| lot 30 (LRM 5.2.1) : conversion implicite
	    declare									--| au sous-type de la variable -- longueurs
	      N	:constant STRING	:= NEW_LABEL;					--| controlees, bornes de la variable
	      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	      DD	:constant STRING	:= "__AFV" & N;
	      DIC	:constant STRING	:= "__AFW" & N;
	    begin
	      PUT_LINE( "VAR " & DD & ", Q" );
	      PUT_LINE( "VAR " & DIC & ", Q" );
	      CODI.LOAD_MEM( DEFN );							-- @doublet destination (variable ou parametre)
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "LA" );							-- @donnees
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & DD );
	      PUT_LINE( tab & "LA" & tab & "," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );		-- @info
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & DIC );
	      EXPRESSIONS.CODE_COPIE_TABLEAU( SRC_EXP, NAME_TYPE, DD, DIC );
	    end;
	  end if;


```


## `expander.adb`

### Spécification d'EXPRESSIONS : CODE_COPIE_TABLEAU

**Ancre**

```ada
    procedure ELABORER_DISCRIMINANTS	( C :TREE );								--| 3.7.2 : evaluation unique + compatibilite, a l'elaboration
    procedure CODE_VALEUR_DISCRIMINANT	( C, ACCES, DISCR_ID, EXP :TREE );						--| valeur elaboree (ou expression statique)
    procedure CODE_AFFECTATION_EN_TETE	( DST_ALL, SRC_EXP :TREE );						--| Q1b : X.all := V, X acces a tableau non contraint
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING );				--| LRM 5.2.1 : controle des longueurs, glissement, copie
```

