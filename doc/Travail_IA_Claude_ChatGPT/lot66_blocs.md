# Lot 66 : contrôles d'intervalle manquants (réels, sous-types anonymes, destinations composées, compatibilité)

Quatre trous du contrôle de gamme, et un défaut voisin qu'ils révèlent (note `claude/conception_controles_intervalle.md`).

- **Réels** (LRM 3.5.7, 3.5.9). `CODE_RANGE_CHECK` contrôle aussi les sous-types flottants (`FCLT` / `FCGT`) et fixes (représentants, `CLT` / `CGT`) ; mêmes règles d'élision que les entiers. Les déclarations d'objets flottants et fixes initialisés appellent le contrôle.
- **Sous-types anonymes des objets** (`X : T RANGE A .. B`, 3.3.1). `CODE_VC_NAME` élabore les bornes dans `_X__sta` (nouvelle `ELABORER_SOUS_TYPE_ANONYME`) et note le nœud (`UTILS.NOTER_SOUS_TYPE_ANONYME`) ; `CODE_RANGE_CHECK` les y lit. Seulement pour une contrainte d'intervalle **écrite** : le premier sous-type d'un dérivé (`TIME`) a le même `XD_SOURCE_NAME` que sa base. `A, B : T RANGE ..` : contrainte évaluée pour chaque objet.
- **Destinations composées** (5.2). `STORE_VAL` contrôle le scalaire rangé dans un composant, un élément, un objet désigné ou un nom développé (`P.Q`).
- **Compatibilité** (3.3.2, 3.5.7, 3.5.9). Nouvelle `TYPES_DECLS.CODE_COMPATIBILITE_INTERVALLE` : intervalle non nul hors de la marque → CONSTRAINT_ERROR, pour un sous-type déclaré et pour un objet anonyme ; `DIGITS` plus grand, `DELTA` plus fin que la marque : statiques. L'étiquette n'est prise que si le contrôle est émis : la numérotation du corps de STANDARD est figée (`CONCAT_STRING_L8`).
- **`SUBTYPE S IS T` scalaire sans contrainte.** Le nœud est celui de `T` : `CODE_SUBTYPE_DECL` lui rend son `CD_LEVEL` (il prenait celui de `S` ; faux CONSTRAINT_ERROR dans une instance copiée, cc3222a). Le niveau de `_S` est noté (`NOTER_NIVEAU_SOUS_TYPE`) pour `S'FIRST` (`CODE_SCALAR_SUBTYPE_FIRST_LAST`).
- Témoins `ctlreel1`, `ctlanon1`, `ctlcompat1`, `soustyp1` ; `fltatt2` corrigé (dans le patch).

Résultats : T1 1177 → 1214 PASSED, T2 1177 → 1214, aucun perdu ; point fixe T2 = T3 (10 135 144 octets) ; « mêmes sources, deux compilateurs » : T_b = T2t, T_a différent (38 Ko : les contrôles ajoutés au code de TLALOC lui-même) ; TLALOC entier assemblé par fasmg (20 passes, 10 144 424 octets).

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### Nouvelle procédure CODE_COMPATIBILITE_INTERVALLE, et variables PARTAGE de CODE_SUBTYPE_DECL

**Ancre**

```ada
    PUT_LINE( "end namespace" );

  end	CODE_ACCESS_DECL;
	----------------


```

**Bloc à remplacer**

```ada
				--^^^^^^^^^^^^^^^^^--
  procedure			  CODE_SUBTYPE_DECL		( SUBTYPE_DECL :TREE )
  is				---------------------

    SUBTYPE_ID		: TREE		:= D( AS_SOURCE_NAME, SUBTYPE_DECL) ;
    TYPE_SPEC		: TREE		:= D( SM_TYPE_SPEC, SUBTYPE_ID );
    SUBTYPE_STR		:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, SUBTYPE_ID	) );
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
```

**Bloc à insérer à la place**

```ada
			-----------------------------
  procedure		CODE_COMPATIBILITE_INTERVALLE	( TYPE_SPEC, MARQUE :TREE;  NOM :STRING )
  is			-----------------------------
	-- Lot 66 (LRM 3.3.2, 3.5) : une contrainte d'intervalle NON NULLE est compatible
	-- avec le sous-type MARQUE de l'indication si ses deux bornes appartiennent a
	-- l'intervalle de MARQUE ; sinon CONSTRAINT_ERROR a l'elaboration.  Les bornes
	-- de la contrainte viennent d'etre rangees dans le patron NOM, au niveau courant.
	-- MARQUE egale a sa base (INTEGER, FLOAT, formel generique) : pas de controle.
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    FLOTTANT	:constant BOOLEAN	:= TYPE_SPEC.TY = DN_FLOAT;
    MARQUE_NOM	: TREE;
    MARQUE_LVL	: INTEGER;

  begin
    if  not CODI.CHECKS_ENABLED  or else  CODI.IN_GENERIC_BODY  then
      return;
    end if;
    if  MARQUE = TREE_VOID  or else  MARQUE.TY /= TYPE_SPEC.TY
      or else  MARQUE = D( SM_BASE_TYPE, MARQUE )
    then
      return;
    end if;
    MARQUE_NOM := D( XD_SOURCE_NAME, MARQUE );
    if  MARQUE_NOM = D( XD_SOURCE_NAME, D( SM_BASE_TYPE, MARQUE ) )				--| marque sans patron propre (meme critere
      and then  ( MARQUE_NOM.TY not in CLASS_TYPE_NAME						--| que l'elision du controle de gamme)
	        or else  D( SM_TYPE_SPEC, MARQUE_NOM ) /= MARQUE )
    then
      return;
    end if;
    MARQUE_LVL := DI( CD_LEVEL, MARQUE );

    declare
      NULLE	:constant STRING	:= LABEL_STR( NEW_LABEL );					--| etiquette prise seulement si le controle est
      CHARGE	:constant STRING	:= OPER_LOAD_STR( TYPE_SPEC );					--| emis (numerotation des etiquettes stable)

		-----------
      procedure	BORNE_MARQUE	( CHAMP :STRING )
      is		-----------
      begin
        PUT( tab & CHARGE & tab & IMAGE( MARQUE_LVL ) & ", " );
        if  MARQUE_LVL /= INTEGER( CODI.CUR_LEVEL )
	or else  D( XD_REGION, MARQUE_NOM ).TY = DN_PACKAGE_ID
        then
	REGIONS_PATH( MARQUE_NOM );
        end if;
        PUT_LINE( TYPE_INFO_STR( MARQUE ) & '.' & CHAMP );
      end	BORNE_MARQUE;
	-----------

    begin
      PUT_LINE( tab & CHARGE & tab & LVL_STR & ", " & NOM & ".FST" );
      PUT_LINE( tab & CHARGE & tab & LVL_STR & ", " & NOM & ".LST" );
      if  FLOTTANT  then  PUT_LINE( tab & "FCGT" );  else  PUT_LINE( tab & "CGT" );  end if;
      PUT_LINE( tab & "BT" & tab & NULLE );								--| intervalle nul : toujours compatible
      PUT_LINE( tab & CHARGE & tab & LVL_STR & ", " & NOM & ".FST" );
      BORNE_MARQUE( "FST" );
      if  FLOTTANT  then  PUT_LINE( tab & "FCLT" );  else  PUT_LINE( tab & "CLT" );  end if;
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & CHARGE & tab & LVL_STR & ", " & NOM & ".LST" );
      BORNE_MARQUE( "LST" );
      if  FLOTTANT  then  PUT_LINE( tab & "FCGT" );  else  PUT_LINE( tab & "CGT" );  end if;
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( NULLE & ':' );
    end;

  end	CODE_COMPATIBILITE_INTERVALLE;
	-----------------------------


				--^^^^^^^^^^^^^^^^^--
  procedure			  CODE_SUBTYPE_DECL		( SUBTYPE_DECL :TREE )
  is				---------------------

    SUBTYPE_ID		: TREE		:= D( AS_SOURCE_NAME, SUBTYPE_DECL) ;
    TYPE_SPEC		: TREE		:= D( SM_TYPE_SPEC, SUBTYPE_ID );
    SUBTYPE_STR		:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, SUBTYPE_ID	) );
    LVL_STR		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    PARTAGE		: BOOLEAN		:= FALSE;					--| SUBTYPE S IS T scalaire sans contrainte :
    NIVEAU_PARTAGE	: INTEGER		:= 0;					--| TYPE_SPEC est le noeud de T
```

### CODE_SUBTYPE_DECL : niveau du nœud partagé (SUBTYPE S IS T scalaire) mis de côté

**Ancre**

```ada
	end;
	return;
        end if;
      end;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  ( TYPE_SPEC.TY = DN_INTEGER  or else  TYPE_SPEC.TY = DN_ENUMERATION
	or else  TYPE_SPEC.TY = DN_FLOAT  or else  TYPE_SPEC.TY = DN_FIXED )
      and then  D( XD_SOURCE_NAME, TYPE_SPEC ) /= SUBTYPE_ID
      and then  not ( D( CD_LEVEL, TYPE_SPEC ).PT = P  and then  D( CD_LEVEL, TYPE_SPEC ).TY = DN_VIRGIN )
    then											--| le niveau reste celui du type nomme :
      PARTAGE := TRUE;										--| ses bornes sont lues par _T, au niveau de T
      NIVEAU_PARTAGE := DI( CD_LEVEL, TYPE_SPEC );						--| (piege : sous-type d'un actuel dans une
      NOTER_NIVEAU_SOUS_TYPE( SUBTYPE_ID, INTEGER( CODI.CUR_LEVEL ) );				--| instance copiee, niveau plus profond) ;
    end if;											--| S'FIRST lit _S a son niveau

```

### CODE_SUBTYPE_DECL (GARDE_FORMEL) : niveau rendu avant le retour

**Ancre**

```ada
	      & SUBTYPE_STR & " treated as alias" );
      end if;

      -- Minimalement : le type est connu/compilé, mais aucun patron FST/LST
      -- propre n'est généré.
      DB( CD_COMPILED, TYPE_SPEC, TRUE );
```

**Bloc à remplacer**

```ada

```

**Bloc à insérer à la place**

```ada
      if  PARTAGE  then
        DI( CD_LEVEL, TYPE_SPEC, NIVEAU_PARTAGE );
      end if;
```

### CODE_SUBTYPE_DECL : compatibilité DIGITS, DELTA, intervalle ; niveau rendu

**Ancre**

```ada
      CODE_UNCONSTRAINED_ARRAY_DECL( SUBTYPE_DECL, MARQUER => FALSE );				--| base ; patron _STR propre au nom (STR (5 .. 9)
											--| y lit _STR.FST_1 ; c36205)
    else
      PUT_LINE( ";  CODE_SUBTYPE_DECL : TYPE_SPEC.TY PAS FAIT " & NODE_NAME'IMAGE( TYPE_SPEC.TY ) );
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  ( TYPE_SPEC.TY = DN_INTEGER  or else  TYPE_SPEC.TY = DN_ENUMERATION
	or else  TYPE_SPEC.TY = DN_FLOAT  or else  TYPE_SPEC.TY = DN_FIXED )
      and then  not PARTAGE
    then											--| lot 66 : contrainte d'intervalle ecrite,
      declare										--| compatible avec la marque (LRM 3.3.2)
        INDICATION	: TREE	:= D( AS_SUBTYPE_INDICATION, SUBTYPE_DECL );
        CONTRAINTE	: TREE	:= D( AS_CONSTRAINT, INDICATION );
        MARQUE	: TREE	:= D( AS_NAME, INDICATION );
        MARQUE_SPEC	: TREE	:= TREE_VOID;
      begin
        if  MARQUE.TY = DN_SELECTED  then
	MARQUE := D( AS_DESIGNATOR, MARQUE );
        end if;
        if  ( MARQUE.TY = DN_USED_NAME_ID  or else  MARQUE.TY = DN_USED_OBJECT_ID )
	and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
        then
	MARQUE_SPEC := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) );
        end if;

        if  MARQUE_SPEC /= TREE_VOID  and then  MARQUE_SPEC.TY = TYPE_SPEC.TY
	and then  CODI.CHECKS_ENABLED  and then  not CODI.IN_GENERIC_BODY
        then
	if  CONTRAINTE.TY = DN_FLOAT_CONSTRAINT						--| LRM 3.5.7 : DIGITS au plus celui de la marque
	  and then  MODELE_FLOTTANT( MARQUE_SPEC, 'D' ) > 0
	  and then  MODELE_FLOTTANT( TYPE_SPEC, 'D' ) > MODELE_FLOTTANT( MARQUE_SPEC, 'D' )
	then
	  PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	elsif  CONTRAINTE.TY = DN_FIXED_CONSTRAINT					--| LRM 3.5.9 : DELTA au moins celui de la marque
	  and then  D( SM_ACCURACY, TYPE_SPEC ) /= TREE_VOID
	  and then  D( SM_ACCURACY, MARQUE_SPEC ) /= TREE_VOID
	then
	  declare
	    use ENTIERS_EXACTS;
	    SOUS	: TREE	:= D( SM_ACCURACY, TYPE_SPEC );
	    MAR	: TREE	:= D( SM_ACCURACY, MARQUE_SPEC );
	    A	: ENTIER_EXACT	:= PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, SOUS ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, MAR ) ) ) );
	    B	: ENTIER_EXACT	:= PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, MAR ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, SOUS ) ) ) );
	  begin
	    if  EST_NUL( QUOTIENT( A, B ) )  and then  not EST_NUL( A )  then	--| 0 < A < B : delta plus fin que la marque
	      PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	    end if;
	  end;
	end if;
        end if;

        if  CONTRAINTE.TY = DN_FLOAT_CONSTRAINT  or else  CONTRAINTE.TY = DN_FIXED_CONSTRAINT  then
	CONTRAINTE := D( AS_RANGE, CONTRAINTE );
        end if;
        if  CONTRAINTE.TY = DN_RANGE  and then  MARQUE_SPEC /= TREE_VOID  then
	CODE_COMPATIBILITE_INTERVALLE( TYPE_SPEC, MARQUE_SPEC, SUBTYPE_STR );
        end if;
      end;
    end if;

    if  PARTAGE  then
      DI( CD_LEVEL, TYPE_SPEC, NIVEAU_PARTAGE );
    end if;

```


## `expander-declarations.adb`

### Spécification de TYPES_DECLS : CODE_COMPATIBILITE_INTERVALLE

**Ancre**

```ada
  is

    procedure CODE_TYPE_DECL			( TYPE_DECL :TREE );
    procedure CODE_SUBTYPE_DECL		( SUBTYPE_DECL :TREE );
    procedure PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC ( TYPE_SPEC :TREE; CONSTRAINT :TREE := TREE_VOID );
    procedure STATIC_BOUND_VALUE		( BOUND :TREE;  VAL :out INTEGER;  OK :out BOOLEAN );
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_COMPATIBILITE_INTERVALLE	( TYPE_SPEC, MARQUE :TREE;  NOM :STRING );			--| lot 66 (LRM 3.3.2)
```

### COMPILE_VC_NAME_FIXED : contrôle de l'initialisation

**Ancre**

```ada
	  PUT_LINE( tab & "LVA " & IMAGE( CUR_LEVEL ) & ", " & VAR_NAME & "_disp" );
	end if;

	EXPRESSIONS.CODE_EXP( INIT_EXP );

	if  not IS_GENERIC_FORMAL  then
```

**Bloc à insérer après l'ancre**

```ada
	  EXPRESSIONS.CODE_RANGE_CHECK( TYPE_SPEC );						-- E-D1 : gamme du sous-type de l'objet
```

### COMPILE_VC_NAME_FLOAT : contrôle de l'initialisation

**Ancre**

```ada
        if  CODI.DEBUG  then PUT( tab50 & "; variable flottante" ); end if;
        NEW_LINE;
        DI( CD_LEVEL, VC_NAME, INTEGER( CODI.CUR_LEVEL ) );

        if  INIT_EXP /= TREE_VOID  then
	EXPRESSIONS.CODE_EXP( INIT_EXP );
```

**Bloc à insérer après l'ancre**

```ada
	EXPRESSIONS.CODE_RANGE_CHECK( TYPE_SPEC );							-- E-D1 : gamme du sous-type de l'objet
```

### CODE_VC_NAME : nouvelle procédure ELABORER_SOUS_TYPE_ANONYME, et son appel

**Ancre**

```ada
	CODE_INIT_IMPLICITE( TYPE_SPEC, VC_STR & "_disp" );						--| lot 25 : variantes, composants records
        end if;
      end COMPILE_RECORD_VAR;
	------------------


```

**Bloc à remplacer**

```ada
    begin
      TYPE_SPEC := CODI.FULL_TYPE_VIEW( TYPE_SPEC );

      if  CODI.GENERATE_BINARY_MAP  then
        PUT_LINE( " hexa_show 'var elab " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & " ', $" );
      end if;

```

**Bloc à insérer à la place**

```ada
		--------------------------
      procedure	ELABORER_SOUS_TYPE_ANONYME
      is		--------------------------
	-- Lot 66 (LRM 3.3.1, 3.3.2) : X : T RANGE A .. B.  La contrainte anonyme est
	-- evaluee a l'elaboration de l'objet ; ses bornes sont rangees dans _X__sta,
	-- ou le controle de gamme les lit (CONTROLES.CODE_RANGE_CHECK).  Meme critere
	-- d'anonymat que l'elision du controle (piege n 80), et contrainte ecrite.
	-- Pas dans un corps generique partage.  A, B : T RANGE .. : noeud partage,
	-- contrainte evaluee pour chaque objet (LRM 3.2, c32001a) ; la note
	-- designe le dernier objet elabore.
        BASE	: TREE;
        SOURCE	: TREE;
        RNG	: TREE;
        NOM	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & "__sta";
        LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        SIZE_CHAR	: CHARACTER;
      begin
        if  not CODI.CHECKS_ENABLED  or else  CODI.IN_GENERIC_BODY  then
	return;
        end if;
        if  TYPE_SPEC.TY /= DN_INTEGER  and  TYPE_SPEC.TY /= DN_ENUMERATION
	and  TYPE_SPEC.TY /= DN_FLOAT  and  TYPE_SPEC.TY /= DN_FIXED
        then
	return;
        end if;
        BASE   := D( SM_BASE_TYPE, TYPE_SPEC );
        SOURCE := D( XD_SOURCE_NAME, TYPE_SPEC );
        RNG    := D( SM_RANGE, TYPE_SPEC );
        if  BASE = TREE_VOID  or else  BASE = TREE_NIL  or else  BASE = TYPE_SPEC  then
	return;
        end if;
        if  SOURCE /= D( XD_SOURCE_NAME, BASE )
	or else  ( SOURCE.TY in CLASS_TYPE_NAME  and then  D( SM_TYPE_SPEC, SOURCE ) = TYPE_SPEC )
        then
	return;											--| sous-type nomme
        end if;
        if  OBJECT_DECL = TREE_VOID									--| contrainte ECRITE dans la declaration :
	or else  D( AS_TYPE_DEF, OBJECT_DECL ).TY /= DN_SUBTYPE_INDICATION				--| un noeud partage (premier sous-type d'un
	or else  D( AS_CONSTRAINT, D( AS_TYPE_DEF, OBJECT_DECL ) ).TY /= DN_RANGE			--| derive, TIME de CALENDAR) a le meme
        then											--| XD_SOURCE_NAME que sa base
	return;
        end if;
        if  RNG = TREE_VOID  or else  RNG = TREE_NIL  or else  RNG.TY /= DN_RANGE  then
	return;
        end if;

        SIZE_CHAR := OPER_SIZ_CHAR( TYPE_SPEC );
        PUT_LINE( NOM & " = '" & NOM & "'" );
        PUT_LINE( "namespace " & NOM );
        PUT_LINE( "VAR FST, " & SIZE_CHAR );
        PUT_LINE( "VAR LST, " & SIZE_CHAR );
        EXPRESSIONS.CODE_EXP( D( AS_EXP1, RNG ) );
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );
        EXPRESSIONS.CODE_EXP( D( AS_EXP2, RNG ) );
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );
        PUT_LINE( "end namespace" );
        NOTER_SOUS_TYPE_ANONYME( TYPE_SPEC, VC_NAME );

        declare										--| compatibilite avec la marque (LRM 3.3.2)
	MARQUE	: TREE	:= D( AS_NAME, D( AS_TYPE_DEF, OBJECT_DECL ) );
        begin
	if  MARQUE.TY = DN_SELECTED  then
	  MARQUE := D( AS_DESIGNATOR, MARQUE );
	end if;
	if  ( MARQUE.TY = DN_USED_NAME_ID  or else  MARQUE.TY = DN_USED_OBJECT_ID )
	  and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
	then
	  TYPES_DECLS.CODE_COMPATIBILITE_INTERVALLE( TYPE_SPEC,
			FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) ), NOM );
	end if;
        end;

      end ELABORER_SOUS_TYPE_ANONYME;
	--------------------------


    begin
      TYPE_SPEC := CODI.FULL_TYPE_VIEW( TYPE_SPEC );

      if  CODI.GENERATE_BINARY_MAP  then
        PUT_LINE( " hexa_show 'var elab " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & " ', $" );
      end if;

      ELABORER_SOUS_TYPE_ANONYME;

```


## `expander-expressions-attributs.adb`

### CODE_SCALAR_SUBTYPE_FIRST_LAST : niveau d'un sous-type partagé

**Ancre**

```ada
    procedure	CODE_SCALAR_SUBTYPE_FIRST_LAST	( SUBTYPE_ID :TREE; TYPE_SPEC  :TREE; IS_LAST :BOOLEAN )
    is		------------------------------
      SUBTYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, SUBTYPE_ID ) );
      TYPE_LVL	: INTEGER		:= DI( CD_LEVEL, TYPE_SPEC );

    begin
```

**Bloc à insérer après l'ancre**

```ada
      if  D( XD_SOURCE_NAME, TYPE_SPEC ) /= SUBTYPE_ID						--| lot 66 : SUBTYPE S IS T, patron _S au
        and then  NIVEAU_SOUS_TYPE( SUBTYPE_ID ) >= 0						--| niveau de S (noeud de T)
      then
        TYPE_LVL := NIVEAU_SOUS_TYPE( SUBTYPE_ID );
      end if;
```


## `expander-expressions-controles.adb`

### CODE_RANGE_CHECK : commentaire, variable ANONYME

**Ancre**

```ada
	-- Elision : sous-type = type de base, par comparaison de NOEUDS, jamais de bornes (note §5).
	--   Le placeholder d'un formel generique est son propre SM_BASE_TYPE (dump CHK_DUMP0) :
	--   l'elision couvre donc AUSSI les corps partages -- bornes du formel via GENERIC_FIRST_LAST
	--   a l'etape E-D, pas ici.
	-- E-A : DN_INTEGER et DN_ENUMERATION seulement ; fixed/float -> perimetre 2 (note §4).
	-- Comparaisons CLT/CGT signees, coherentes par construction : fetch codi movsx des deux cotes.
```

**Bloc à remplacer**

```ada
  begin
    if  not CODI.CHECKS_ENABLED  then
      return;
    end if;

    if  TYPE_SPEC.TY = DN_CONSTRAINED_ACCESS  then
      CODE_ACCESS_CONSTRAINT_CHECK( TYPE_SPEC );								-- LRM 3.8 : contrainte d'acces
      return;
    end if;

    if  TYPE_SPEC.TY /= DN_INTEGER  and  TYPE_SPEC.TY /= DN_ENUMERATION  then
      return;											-- fixed/float : perimetre 2
```

**Bloc à insérer à la place**

```ada
	-- Lot 66 : flottants (FCLT/FCGT) et fixes (representants, CLT/CGT) ; sous-type anonyme
	-- d'un objet (X : T RANGE A .. B) : bornes dans _X__sta (UTILS.OBJET_DU_SOUS_TYPE_ANONYME).
    ANONYME	: TREE	:= TREE_VOID;
  begin
    if  not CODI.CHECKS_ENABLED  then
      return;
    end if;

    if  TYPE_SPEC.TY = DN_CONSTRAINED_ACCESS  then
      CODE_ACCESS_CONSTRAINT_CHECK( TYPE_SPEC );								-- LRM 3.8 : contrainte d'acces
      return;
    end if;

    if  TYPE_SPEC.TY /= DN_INTEGER  and  TYPE_SPEC.TY /= DN_ENUMERATION
      and  TYPE_SPEC.TY /= DN_FLOAT  and  TYPE_SPEC.TY /= DN_FIXED
    then
      return;
```

### CODE_RANGE_CHECK : réels, sous-type anonyme noté, SUBTYPE_STR

**Ancre**

```ada
    -- NOEUDS de nom. La contrainte anonyme reste NON CONTROLEE : dette consignee
    -- (NOTE_MODELE_CHECKS, restrictions).
    -- Le PREMIER sous-type d'un type a intervalle propre (TYPE INT IS RANGE 1 .. 100)
    -- partage son XD_SOURCE_NAME avec sa base anonyme, mais il EST le sous-type
    -- designe par ce nom (SM_TYPE_SPEC du nom) : bornes _INT.FST/LST elaborees,
    -- controle du. Seul le sous-type vraiment anonyme est elide.
```

**Bloc à remplacer**

```ada
    if  D( XD_SOURCE_NAME, TYPE_SPEC )
      = D( XD_SOURCE_NAME, D( SM_BASE_TYPE, TYPE_SPEC ) )
      and then  ( D( XD_SOURCE_NAME, TYPE_SPEC ).TY not in CLASS_TYPE_NAME
		or else  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, TYPE_SPEC ) ) /= TYPE_SPEC )
    then
      return;
    end if;

    declare
      SUBTYPE_NAME  :constant TREE	:= D( XD_SOURCE_NAME, TYPE_SPEC );
      SUBTYPE_STR	:constant STRING	:= TYPE_INFO_STR( TYPE_SPEC );
      TYPE_LVL	:constant INTEGER	:= DI( CD_LEVEL, TYPE_SPEC );
```

**Bloc à insérer à la place**

```ada
    ANONYME := OBJET_DU_SOUS_TYPE_ANONYME( TYPE_SPEC );

    if  ANONYME = TREE_VOID
      and then  D( XD_SOURCE_NAME, TYPE_SPEC )
	      = D( XD_SOURCE_NAME, D( SM_BASE_TYPE, TYPE_SPEC ) )
      and then  ( D( XD_SOURCE_NAME, TYPE_SPEC ).TY not in CLASS_TYPE_NAME
		or else  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, TYPE_SPEC ) ) /= TYPE_SPEC )
    then
      return;
    end if;

    declare
      SUBTYPE_NAME  : TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
      TYPE_LVL	: INTEGER;
      FLOTTANT	:constant BOOLEAN	:= TYPE_SPEC.TY = DN_FLOAT;

		-----------
      function	SUBTYPE_STR	return STRING
      is		-----------
      begin
        if  ANONYME /= TREE_VOID  then
	return  '_' & PRINT_NAME( D( LX_SYMREP, ANONYME ) ) & "__sta";
        else
	return  TYPE_INFO_STR( TYPE_SPEC );
        end if;

      end SUBTYPE_STR;
	-----------
```

### CODE_RANGE_CHECK : niveau, comparaisons flottantes

**Ancre**

```ada
        if  IS_LAST  then  PUT_LINE( "LST" );  else  PUT_LINE( "FST" );  end if;

      end LOAD_BOUND;
	----------

    begin
```

**Bloc à remplacer**

```ada
      PUT_LINE( tab & "DUP" );
      LOAD_BOUND( IS_LAST => FALSE );
      PUT_LINE( tab & "CLT" );									-- val < FST ?
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & "DUP" );
      LOAD_BOUND( IS_LAST => TRUE );
      PUT_LINE( tab & "CGT" );									-- val > LST ?
```

**Bloc à insérer à la place**

```ada
      if  ANONYME /= TREE_VOID  then
        SUBTYPE_NAME := ANONYME;
        TYPE_LVL := DI( CD_LEVEL, ANONYME );
      else
        TYPE_LVL := DI( CD_LEVEL, TYPE_SPEC );
      end if;

      PUT_LINE( tab & "DUP" );
      LOAD_BOUND( IS_LAST => FALSE );
      if  FLOTTANT  then  PUT_LINE( tab & "FCLT" );  else  PUT_LINE( tab & "CLT" );  end if;
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & "DUP" );
      LOAD_BOUND( IS_LAST => TRUE );
      if  FLOTTANT  then  PUT_LINE( tab & "FCGT" );  else  PUT_LINE( tab & "CGT" );  end if;
```


## `expander-instructions.adb`

### STORE_VAL : contrôle des destinations composées

**Ancre**

```ada

        case  TYPE_SPEC.TY  is
        when  DN_ACCESS | DN_CONSTRAINED_ACCESS =>
	PUT_LINE( tab & "SA" );

        when  DN_ENUMERATION | DN_INTEGER | DN_FIXED | DN_FLOAT =>
```

**Bloc à remplacer**

```ada
	PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( TYPE_SPEC ) );						-- Juste stocker la valeur sur pile
```

**Bloc à insérer à la place**

```ada
	EXPRESSIONS.CODE_RANGE_CHECK( TYPE_SPEC );							--| lot 66 (LRM 5.2) : gamme du sous-type du
	PUT_LINE( tab & "S" & CODI.OPER_SIZ_CHAR( TYPE_SPEC ) );						--| composant, de l'objet designe ou nomme
```


## `expander-utils.adb`

### Tables des sous-types anonymes et des sous-types partagés

**Ancre**

```ada

  INT_LABEL	: LABEL_TYPE	:= 1;
  FS		: FILE_TYPE;
  MAX_CORPS_NOTES	: constant	:= 256;									--| lot 65 : cf. NOTER_CORPS_GENERIQUE
  CORPS_GENERIQUES_NOTES	: array( 1 .. MAX_CORPS_NOTES ) of TREE;
  NB_CORPS_NOTES		: NATURAL	:= 0;
```

**Bloc à insérer après l'ancre**

```ada
  MAX_ANONYMES		: constant	:= 4096;									--| lot 66 : cf. NOTER_SOUS_TYPE_ANONYME
  ANONYMES_SPEC		: array( 1 .. MAX_ANONYMES ) of TREE;
  ANONYMES_OBJET		: array( 1 .. MAX_ANONYMES ) of TREE;
  NB_ANONYMES		: NATURAL	:= 0;
  MAX_PARTAGES		: constant	:= 1024;									--| lot 66 : cf. NOTER_NIVEAU_SOUS_TYPE
  PARTAGES_ID		: array( 1 .. MAX_PARTAGES ) of TREE;
  PARTAGES_NIVEAU		: array( 1 .. MAX_PARTAGES ) of INTEGER;
  NB_PARTAGES		: NATURAL	:= 0;
```

### Nouvelles procédures NOTER_SOUS_TYPE_ANONYME, OBJET_DU_SOUS_TYPE_ANONYME, NOTER_NIVEAU_SOUS_TYPE, NIVEAU_SOUS_TYPE

**Ancre**

```ada
    return NB_CORPS_NOTES = MAX_CORPS_NOTES;							--| table pleine : ne pas lever a tort

  end	CORPS_GENERIQUE_NOTE;
	--------------------


```

**Bloc à insérer après l'ancre**

```ada
			-----------------------
  procedure		NOTER_SOUS_TYPE_ANONYME	( TYPE_SPEC, OBJET :TREE )
  is			-----------------------
		--| Lot 66 (LRM 3.3.1, 3.3.2) : X : T RANGE A .. B -- la contrainte anonyme
		--| est evaluee a l'elaboration de X, ses bornes rangees dans _X__sta
		--| (DECLARATIONS.CODE_VC_NAME).  Le controle de gamme y retrouve le
		--| sous-type par son noeud.  Table pleine : pas de note, pas de controle.
		--| Noeud deja note (A, B : T RANGE ..) : la note passe au dernier objet.
  begin
    for  K in 1 .. NB_ANONYMES  loop
      if  ANONYMES_SPEC( K ) = TYPE_SPEC  then
        ANONYMES_OBJET( K ) := OBJET;
        return;
      end if;
    end loop;
    if  NB_ANONYMES < MAX_ANONYMES  then
      NB_ANONYMES := NB_ANONYMES + 1;
      ANONYMES_SPEC( NB_ANONYMES ) := TYPE_SPEC;
      ANONYMES_OBJET( NB_ANONYMES ) := OBJET;
    end if;

  end	NOTER_SOUS_TYPE_ANONYME;
	-----------------------


			--------------------------
  function		OBJET_DU_SOUS_TYPE_ANONYME	( TYPE_SPEC :TREE )	return TREE
  is			--------------------------
  begin
    for  K in 1 .. NB_ANONYMES  loop
      if  ANONYMES_SPEC( K ) = TYPE_SPEC  then
        return ANONYMES_OBJET( K );
      end if;
    end loop;
    return TREE_VOID;

  end	OBJET_DU_SOUS_TYPE_ANONYME;
	--------------------------


			----------------------
  procedure		NOTER_NIVEAU_SOUS_TYPE	( SUBTYPE_ID :TREE; NIVEAU :INTEGER )
  is			----------------------
		--| Lot 66 : SUBTYPE S IS T (scalaire, sans contrainte) -- S'FIRST lit le
		--| patron _S, elabore au niveau de la declaration de S, alors que le noeud
		--| de sous-type est celui de T et garde le niveau de T.  subtype_id n'a pas
		--| d'attribut CD_LEVEL : le niveau de S est note ici.
  begin
    if  NB_PARTAGES < MAX_PARTAGES  then
      NB_PARTAGES := NB_PARTAGES + 1;
      PARTAGES_ID( NB_PARTAGES ) := SUBTYPE_ID;
      PARTAGES_NIVEAU( NB_PARTAGES ) := NIVEAU;
    end if;

  end	NOTER_NIVEAU_SOUS_TYPE;
	----------------------


			----------------
  function		NIVEAU_SOUS_TYPE	( SUBTYPE_ID :TREE )	return INTEGER
  is			----------------
  begin
    for  K in 1 .. NB_PARTAGES  loop
      if  PARTAGES_ID( K ) = SUBTYPE_ID  then
        return PARTAGES_NIVEAU( K );
      end if;
    end loop;
    return -1;

  end	NIVEAU_SOUS_TYPE;
	----------------


```


## `expander.adb`

### Spécification d'UTILS : les quatre nouvelles procédures

**Ancre**

```ada

    procedure REGIONS_PATH		( ID : TREE; WITH_DOT :BOOLEAN := TRUE );
    function  EST_DECLARATION_D_INSTANCE ( ID :TREE; REGION :TREE )	return BOOLEAN;		--| lot 64 : namespace <instance>__A
    function  EST_GENERIQUE_LOCAL	( GENERIC_ID :TREE )		return BOOLEAN;		--| lot 64 : instances toutes copiees
    procedure NOTER_CORPS_GENERIQUE	( GENERIC_ID :TREE );						--| lot 65 : corps (non code) d'un generique local atteint
    function  CORPS_GENERIQUE_NOTE	( GENERIC_ID :TREE )		return BOOLEAN;
```

**Bloc à insérer après l'ancre**

```ada
    procedure NOTER_SOUS_TYPE_ANONYME	( TYPE_SPEC, OBJET :TREE );					--| lot 66 : bornes de X : T RANGE A .. B dans _X__sta
    function  OBJET_DU_SOUS_TYPE_ANONYME ( TYPE_SPEC :TREE )		return TREE;			--| TREE_VOID si non note
    procedure NOTER_NIVEAU_SOUS_TYPE	( SUBTYPE_ID :TREE; NIVEAU :INTEGER );				--| lot 66 : SUBTYPE S IS T scalaire, patron _S
    function  NIVEAU_SOUS_TYPE		( SUBTYPE_ID :TREE )		return INTEGER;			--| -1 si non note
```


## `ctlanon1.ada`

### Nouveau témoin ctlanon1.ada

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
PROCEDURE CTLANON1 IS
     -- LOT 66 : SOUS-TYPES ANONYMES DES OBJETS (X : T RANGE A .. B, LRM 3.3.1,
     -- 3.3.2) ET DESTINATIONS COMPOSEES (COMPOSANT, ELEMENT, OBJET DESIGNE,
     -- NOM DEVELOPPE ; LRM 5.2).
     TYPE FIXED IS DELTA 0.25 RANGE 0.0 .. 10.0;
     TYPE DAY IS (MON, TUE, WED, THU, FRI);
     SUBTYPE PETIT IS INTEGER RANGE 1 .. 5;
     TYPE REC IS RECORD
          C : PETIT := 1;
     END RECORD;
     TYPE TAB IS ARRAY (1 .. 3) OF PETIT;
     TYPE ACC IS ACCESS PETIT;
     COMPTE : INTEGER := 0;
     N : INTEGER := IDENT_INT (5);
     I : INTEGER RANGE 1 .. N := 3;
     F : FLOAT RANGE 0.0 .. 100.0 := 50.0;
     X : FIXED RANGE 0.0 .. 5.0 := 1.0;
     D : DAY RANGE TUE .. THU := WED;
     R : REC;
     T : TAB := (1, 2, 3);
     A : ACC := NEW PETIT'(2);
     PACKAGE P IS
          Q : INTEGER RANGE 0 .. 9 := 1;
     END P;
     FUNCTION BORNE RETURN INTEGER IS
     BEGIN
          COMPTE := COMPTE + 1;
          RETURN COMPTE;
     END BORNE;
     PROCEDURE MODIFIER IS
     BEGIN
          I := IDENT_INT (6);
     END MODIFIER;
BEGIN
     TEST ("CTLANON1", "SOUS-TYPES ANONYMES ET DESTINATIONS COMPOSEES");
     BEGIN I := IDENT_INT (6); FAILED ("I"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     I := IDENT_INT (5);
     BEGIN F := 100.5; FAILED ("F"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     IF F /= 50.0 THEN FAILED ("F ALTERE"); END IF;
     BEGIN X := 5.25; FAILED ("X"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     X := 5.0;
     BEGIN D := DAY'VAL (IDENT_INT (4)); FAILED ("D"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     D := DAY'VAL (IDENT_INT (3));
     BEGIN P.Q := IDENT_INT (10); FAILED ("Q"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN MODIFIER; FAILED ("MODIFIER"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN R.C := IDENT_INT (6); FAILED ("R.C"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN T (2) := IDENT_INT (0); FAILED ("T (2)"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN A.ALL := IDENT_INT (9); FAILED ("A.ALL"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     IF R.C /= 1 OR T (2) /= 2 OR A.ALL /= 2 THEN FAILED ("VALEURS ALTEREES"); END IF;
     DECLARE
          -- CONTRAINTE EVALUEE POUR CHAQUE OBJET (LRM 3.2) : 1 .. 1 PUIS 1 .. 2
          B1, B2 : INTEGER RANGE 1 .. BORNE := IDENT_INT (COMPTE);
     BEGIN
          IF B1 /= 1 OR B2 /= 2 THEN FAILED ("B1 B2"); END IF;
     END;
     BEGIN
          DECLARE
               C : CONSTANT INTEGER RANGE 1 .. 3 := IDENT_INT (4);
          BEGIN
               FAILED ("C");
          END;
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     RESULT;
END CTLANON1;
```


## `ctlcompat1.ada`

### Nouveau témoin ctlcompat1.ada

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
PROCEDURE CTLCOMPAT1 IS
     -- LOT 66 : COMPATIBILITE D'UNE CONTRAINTE AVEC LA MARQUE (LRM 3.3.2,
     -- 3.5.7, 3.5.9) : INTERVALLE NON NUL HORS DE LA MARQUE, DIGITS PLUS
     -- GRAND, DELTA PLUS FIN.  UN INTERVALLE NUL EST TOUJOURS COMPATIBLE.
     TYPE INT IS RANGE 1 .. 10;
     TYPE FL IS DIGITS 4 RANGE -1.0 .. 10.0;
     TYPE FIX IS DELTA 0.5 RANGE -3.0 .. 3.0;
     PROCEDURE ESSAI (NOM : STRING; LEVEE : BOOLEAN) IS
     BEGIN
          IF NOT LEVEE THEN FAILED (NOM); END IF;
     END ESSAI;
BEGIN
     TEST ("CTLCOMPAT1", "COMPATIBILITE DES CONTRAINTES SCALAIRES");
     BEGIN
          DECLARE SUBTYPE S IS INT RANGE 0 .. INT (IDENT_INT (5)); BEGIN ESSAI ("INT", FALSE); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE SUBTYPE S IS FL RANGE -2.0 .. 5.0; BEGIN ESSAI ("FL", FALSE); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE SUBTYPE S IS FIX RANGE -1.0 .. 3.5; BEGIN ESSAI ("FIX", FALSE); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE SUBTYPE S IS FL DIGITS 5; BEGIN ESSAI ("DIGITS", FALSE); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE SUBTYPE S IS FIX DELTA 0.25; BEGIN ESSAI ("DELTA", FALSE); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE X : INT RANGE 5 .. INT (IDENT_INT (11)) := 5; BEGIN ESSAI ("OBJET", FALSE); END;
     EXCEPTION WHEN CONSTRAINT_ERROR => NULL;
     END;
     BEGIN
          DECLARE
               SUBTYPE S1 IS FL RANGE 20.0 .. -5.0;
               SUBTYPE S2 IS INT RANGE 11 .. INT (IDENT_INT (1));
               SUBTYPE S3 IS FL DIGITS 3 RANGE 0.0 .. 5.0;
               SUBTYPE S4 IS FIX DELTA 1.0 RANGE 0.0 .. 2.0;
          BEGIN
               NULL;
          END;
     EXCEPTION WHEN CONSTRAINT_ERROR => FAILED ("COMPATIBLES");
     END;
     RESULT;
END CTLCOMPAT1;
```


## `ctlreel1.ada`

### Nouveau témoin ctlreel1.ada

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
PROCEDURE CTLREEL1 IS
     -- LOT 66 : CONTROLES D'INTERVALLE DES SOUS-TYPES FLOTTANTS ET FIXES
     -- (LRM 3.5.7, 3.5.9) : CONVERSION, AFFECTATION, PARAMETRE, RETOUR,
     -- INITIALISATION, PARAMETRE IN D'UNE INSTANCE (12.3.1).
     TYPE F IS DIGITS 5 RANGE -1.0 .. 1.0;
     SUBTYPE SD IS FLOAT DIGITS 3;
     SUBTYPE SD2 IS F DIGITS 4 RANGE 0.0 .. 0.5;
     TYPE FX IS DELTA 0.125 RANGE -4.0 .. 4.0;
     SUBTYPE SFX IS FX RANGE -1.0 .. 2.0;
     N : INTEGER := IDENT_INT (3);
     SUBTYPE DYN IS FLOAT RANGE 0.0 .. FLOAT (N);
     X : F := 0.0;
     Y : SD := 1.0E10;
     Z : SD2 := 0.25;
     U : SFX := 0.0;
     V : DYN := 1.0;
     W : FX := 0.0;
     D : DURATION := 0.0;
     PROCEDURE P (A : SFX) IS BEGIN NULL; END P;
     FUNCTION G (A : FLOAT) RETURN DYN IS BEGIN RETURN A; END G;
     GENERIC
          GEN_F : IN SD2;
     PACKAGE GP IS
          COPIE : F := GEN_F;
     END GP;
BEGIN
     TEST ("CTLREEL1", "CONTROLES D'INTERVALLE DES SOUS-TYPES REELS");
     Y := SD (IDENT_INT (-7));
     IF Y /= -7.0 THEN FAILED ("SD SANS INTERVALLE"); END IF;
     BEGIN X := F (IDENT_INT (2)); FAILED ("F"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     X := F (IDENT_INT (1));
     BEGIN Z := SD2 (X); FAILED ("SD2"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     IF Z /= 0.25 THEN FAILED ("SD2 ALTERE"); END IF;
     BEGIN U := SFX (IDENT_INT (3)); FAILED ("SFX"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     U := SFX (IDENT_INT (-1)); IF U /= -1.0 THEN FAILED ("SFX2"); END IF;
     W := 3.0;
     BEGIN P (W); FAILED ("P"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     W := -1.0; P (W);
     BEGIN V := DYN (IDENT_INT (4)); FAILED ("DYN"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     V := DYN (IDENT_INT (3));
     BEGIN V := G (-0.5); FAILED ("G"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     V := G (2.5);
     D := DURATION (IDENT_INT (5));
     IF D /= 5.0 THEN FAILED ("DURATION"); END IF;
     DECLARE
          PACKAGE I1 IS NEW GP (0.5);
     BEGIN
          IF I1.COPIE /= 0.5 THEN FAILED ("INSTANCE I1"); END IF;
     END;
     BEGIN
          DECLARE
               PACKAGE I2 IS NEW GP (F (IDENT_INT (-1)));
          BEGIN
               FAILED ("INSTANCE I2");
          END;
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     DECLARE
          B : SFX := SFX (IDENT_INT (2));
     BEGIN
          BEGIN
               DECLARE
                    C : SFX := B + SFX (IDENT_INT (1));
               BEGIN
                    FAILED ("INITIALISATION FIXE");
               END;
          EXCEPTION
               WHEN CONSTRAINT_ERROR => NULL;
          END;
     END;
     RESULT;
END CTLREEL1;
```


## `fltatt2.ada`

### fltatt2.ada : intervalle de FW élargi (SAFE_LARGE dans FW)

**Ancre**

```ada
WITH REPORT; USE REPORT;
PROCEDURE FLTATT2 IS
     TYPE F5 IS DIGITS 5;
     TYPE F15 IS DIGITS 15;
     SUBTYPE S3 IS F5 DIGITS 3;
```

**Bloc à remplacer**

```ada
     TYPE FW IS DIGITS 5 RANGE -1.0E300 .. 1.0E300;
```

**Bloc à insérer à la place**

```ada
     TYPE FW IS DIGITS 5 RANGE -1.0E308 .. 1.0E308;
```


## `soustyp1.ada`

### Nouveau témoin soustyp1.ada

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
PROCEDURE SOUSTYP1 IS
     -- LOT 66 : SUBTYPE S IS T SANS CONTRAINTE (SCALAIRE) -- LE NOEUD DE
     -- SOUS-TYPE EST CELUI DE T ET GARDE LE NIVEAU DE T ; S'FIRST LIT LE
     -- PATRON _S A SON NIVEAU.  CAS D'UNE INSTANCE COPIEE (SUB_T IS T).
     TYPE FLT IS DIGITS 5 RANGE 0.0 .. 10.0;
     TYPE INT IS RANGE -6 .. 6;
     SUBTYPE NOINT IS INT RANGE INT (IDENT_INT (1)) .. INT (IDENT_INT (-1));
     OBJ : FLT := 1.0;
     GENERIC
          TYPE T IS DIGITS <>;
     PACKAGE P IS
          SUBTYPE SUB_T IS T;
          VAR : SUB_T;
     END P;
     GENERIC
          TYPE I IS (<>);
     PROCEDURE R;
     PROCEDURE R IS
          SUBTYPE SI IS I;
     BEGIN
          IF SI'FIRST /= SI'VAL (IDENT_INT (1)) OR SI'LAST /= SI'VAL (IDENT_INT (-1)) THEN
               FAILED ("SI'FIRST, SI'LAST");
          END IF;
     END R;
     PROCEDURE R1 IS NEW R (NOINT);
     PROCEDURE R2 IS NEW R (NOINT);
BEGIN
     TEST ("SOUSTYP1", "SOUS-TYPE SANS CONTRAINTE D'UN SCALAIRE");
     DECLARE
          PACKAGE P1 IS NEW P (FLT);
          USE P1;
     BEGIN
          VAR := SUB_T'(1.0);
          OBJ := OBJ + VAR;
          IF OBJ NOT IN SUB_T THEN FAILED ("SUB_T"); END IF;
          BEGIN
               VAR := SUB_T (IDENT_INT (11));
               FAILED ("SUB_T NON CONTROLE");
          EXCEPTION
               WHEN CONSTRAINT_ERROR => NULL;
          END;
     END;
     OBJ := 10.0;
     R1;
     R2;
     RESULT;
END SOUSTYP1;
```

