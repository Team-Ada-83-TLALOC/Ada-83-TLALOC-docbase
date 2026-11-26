# Petits morceaux — appartenance non scalaire, déréférences implicites, agrégats en paramètre

À appliquer après `acces_tableaux.patch`. Le patch `petits_morceaux.patch` contient les mêmes changements.

## Ce que fait ce lot

**Appartenance `X IN T` / `X NOT IN T` pour une marque non scalaire (LRM 4.5.2).** C'était un `PROGRAM_ERROR` (« MARQUE NON SCALAIRE »).
- Marque sans contrainte (record, tableau, accès) : VRAI.
- Record contraint : discriminants égaux à ceux de la marque.
- Tableau contraint : bornes égales.
- Accès contraint : `null`, ou un objet désigné qui satisfait la contrainte (discriminants, ou bornes de l'en-tête Q1b).
- Les mêmes tests que les contrôles, rendus en booléen. La vue complète est prise pour une marque privée ou incomplète.
- Les marques réelles (float, fixed, 6 tests) restent en PROGRAM_ERROR, comme convenu.

**Déréférence implicite devant un sélecteur (LRM 4.1.3).**
- `Z.ALL.C` avec `Z.ALL` lui-même un accès.
- `A (I).C` avec `A (I)` un composant d'accès.
- `F (...).C` avec F qui rend un accès (c'était un TROU).

**Agrégat passé à un formel tableau non contraint.** `P ((5 .. 6 => 9))` arrivait avec les bornes du patron du type de base (SIZ = −1). L'agrégat passe maintenant par `CODE_ARRAY_OPERAND`, qui calcule ses bornes : les choix, ou `S'FIRST` pour un agrégat positionnel. `CODE_ARRAY_AGGREGATE_OPERAND` traite désormais les agrégats nommés à choix individuels (`(3 => A, 4 => B)`) : bornes min .. max. Avant, c'était un TROU.

**Actuel out / in out `T (V)` d'accès (c64103e).** La valeur de V était passée au lieu de son adresse : l'appelé écrivait la nouvelle valeur d'accès **dans l'objet désigné**. V est maintenant passé par référence, et sa contrainte est contrôlée au retour (LRM 6.4.1).

**`subtype SS is S`, S record sans contrainte.** L'analyse renomme le nœud du type au nom du sous-type (`XD_SOURCE_NAME`). Les objets de S ou de SS cherchaient alors `_SS.size`, qui n'existait pas. `CODE_SUBTYPE_DECL` rend son nom au type et exporte les alias de vue de `_SS` (taille, champs). Le `CD_LEVEL` du type n'est plus écrasé.

## Validation

**Témoins.** `morc1` passe avec T1m et aussi compilé par T2. Les témoins des lots précédents passent toujours.

**Campagne ACVC complète, comparée au lot précédent.**
- PASSED : 572 → **585**, soit 13 gagnés : c37409a, c37411a, c41301a, c45274a/b/c, c45282a, c48011a, c64103e, c64103f, c64105c, cc3224a, cc3235a.
- **0 perdu**.

**Autocompilation.** Point fixe : T2 = T3. Capacité de l'IR : 1 014 871 éléments sur 1 500 000.

## Ce qui reste de ces familles

- Appartenance à une marque réelle (c35712a, c38102b/c, c45242b, c45252a/b).
- Tests débloqués qui échouent désormais ailleurs :
  - attributs `'LAST_BIT`, `'STORAGE_SIZE` (c34006a, c34007m) ;
  - sous-programme dérivé `CREATE.elab` (c34007f) ;
  - génériques (cc3236a, c34009g).

## Changements, fichier par fichier

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).

## `expander-declarations-types_decls.adb`

### CODE_SUBTYPE_DECL — `subtype SS is S` (record) : nom rendu au type, alias de vue

**Ancre**

```ada
      if  CODI.DEBUG  then
        PUT_LINE( "; CODE_SUBTYPE_DECL : skip INCOMPLETE subtype " & SUBTYPE_STR & " (deferred to full type)" );
      end if;
      return;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  TYPE_SPEC.TY = DN_RECORD  then
			--| subtype SS is S, S record : TYPE_SPEC EST le noeud de S (aucun
			--| noeud neuf).  Ne pas ecraser son CD_LEVEL ; exporter les alias
			--| de la vue (<SS>.size, .SIZ__, .use__info, champs) que lisent
			--| les sites qui nomment le sous-type (COMPILE_RECORD_VAR...).
      declare
        BASE	: TREE	:= D( SM_BASE_TYPE, TYPE_SPEC );
        MARQUE	: TREE	:= D( AS_NAME, D( AS_SUBTYPE_INDICATION, SUBTYPE_DECL ) );
        TYPE_ID	: TREE	:= TREE_VOID;
      begin
        if  MARQUE.TY = DN_USED_NAME_ID  or else  MARQUE.TY = DN_SELECTED  then
	if  MARQUE.TY = DN_SELECTED  then
	  MARQUE := D( AS_DESIGNATOR, MARQUE );
	end if;
	TYPE_ID := D( SM_DEFN, MARQUE );
        end if;
        if  D( XD_SOURCE_NAME, TYPE_SPEC ) = SUBTYPE_ID
	and then  TYPE_ID /= TREE_VOID  and then  TYPE_ID.TY = DN_TYPE_ID
	and then  D( SM_TYPE_SPEC, TYPE_ID ) = TYPE_SPEC
        then											--| noeud du TYPE renomme au nom du sous-type
	D( XD_SOURCE_NAME, TYPE_SPEC, TYPE_ID );						--| par l'analyse : rendre son nom au type
        end if;

        if  D( XD_SOURCE_NAME, TYPE_SPEC ) /= SUBTYPE_ID  then				--| noeud PARTAGE avec le type
	declare
	  NIVEAU	: INTEGER	:= DI( CD_LEVEL, TYPE_SPEC );
	begin
	  CODE_CONSTRAINED_RECORD_DECL( SUBTYPE_ID, TYPE_SPEC );
	  DI( CD_LEVEL, TYPE_SPEC, NIVEAU );
	end;
	return;

        elsif  BASE /= TREE_VOID  and then  BASE /= TYPE_SPEC  and then  BASE.TY = DN_RECORD  then	--| COPIE nommee du sous-type :
	declare										--| alias vers la base
	  NIVEAU	: INTEGER	:= DI( CD_LEVEL, BASE );
	begin
	  CODE_CONSTRAINED_RECORD_DECL( SUBTYPE_ID, BASE );
	  DI( CD_LEVEL, BASE, NIVEAU );
	  DI( CD_LEVEL, TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
	  DB( CD_COMPILED, TYPE_SPEC, TRUE );
	  if  D( CD_IMPL_SIZE, BASE ) /= TREE_VOID  then
	    DI( CD_IMPL_SIZE, TYPE_SPEC, DI( CD_IMPL_SIZE, BASE ) );
	  end if;
	end;
	return;
        end if;
      end;
    end if;

```


## `expander-expressions.adb`

### RECURSE_SELECTED — A(I).C et Z.all.C : déréférence implicite

**Ancre**

```ada
      if  NAME.TY = DN_SELECTED  then
        RECURSE_SELECTED( NAME ) ;
        PROCESS_DESIGNATOR;

      elsif  NAME.TY = DN_INDEXED  then
        CODE_INDEXED( NAME ) ;
```

**Bloc à remplacer**

```ada
        PROCESS_DESIGNATOR;

      elsif  NAME.TY = DN_ALL  then
        CODE_OBJECT_ADDRESS( NAME );
```

**Bloc à insérer à la place**

```ada
        if  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) )  then			--| A(I).C, composant d'acces :
	PUT_LINE( tab & "LA" );								--| dereference implicite (4.1.3)
        end if;
        PROCESS_DESIGNATOR;

      elsif  NAME.TY = DN_ALL  then
        CODE_OBJECT_ADDRESS( NAME );
        if  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) ) )  then			--| Z.all.C, Z.all lui-meme acces :
	PUT_LINE( tab & "LA" );								--| dereference implicite (4.1.3)
        end if;
```

### RECURSE_SELECTED — F(...).C, retour d'accès

**Ancre**

```ada
        begin
	if  RET_TS.TY = DN_RECORD  or else  RET_TS.TY = DN_CONSTRAINED_RECORD  then
	  CODE_EXP( NAME );					-- appel : laisse @doublet resultat anonyme
	  PUT_LINE( tab & "LA" );				-- @doublet -> data_ptr (pilier 3.7)
	  PROCESS_DESIGNATOR;

```

**Bloc à insérer après l'ancre**

```ada
	elsif  CODI.EST_ACCES( RET_TS )  then			--| F(...).C, retour d'acces : la valeur
	  CODE_EXP( NAME );					--| EST l'@donnees du record designe
	  PROCESS_DESIGNATOR;

```

### CODE_ARRAY_AGGREGATE_OPERAND — le TROU ne vise plus que others hors contexte

**Ancre**

```ada
	    -- sous-type de retour contraint...) : others et positionnel prennent
	    -- les bornes du sous-type contraint.
	    BORNES_DU_CONTEXTE := CONTRAINTE_APPLICABLE
				and then  CTX_TYPE.TY = DN_CONSTRAINED_ARRAY
				and then  ( AVEC_OTHERS  or else  NB_POSITIONNELS > 0  or else  RNG = TREE_VOID );

```

**Bloc à remplacer**

```ada
	    if  not BORNES_DU_CONTEXTE  and then  ( AVEC_OTHERS  or else  ( RNG = TREE_VOID  and then  NB_POSITIONNELS = 0 ) )  then
```

**Bloc à insérer à la place**

```ada
	    if  not BORNES_DU_CONTEXTE  and then  AVEC_OTHERS  then
```

### CODE_ARRAY_AGGREGATE_OPERAND — agrégat nommé à choix individuels : bornes min .. max

**Ancre**

```ada
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
	      CODE_CONTEXT_BOUND( IS_LAST => FALSE );
	      PUT_LINE( tab & "SUB" );
	      PUT_LINE( tab & "INC" );
	      PUT_LINE( tab & "CLAMP0" );

```

**Bloc à insérer après l'ancre**

```ada
	    elsif  RNG = TREE_VOID  and then  NB_POSITIONNELS = 0  then
	      -- AGREGAT NOMME a choix INDIVIDUELS (3 => A, 4 => B) : LRM 4.3.2,
	      -- bornes = plus petit et plus grand choix ; COUNT = LST - FST + 1.
	      declare
	        SEQ	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
	        ASSOC	: TREE;
	        CHOICES	: SEQ_TYPE;
	        CH	: TREE;
	        PREMIER	: BOOLEAN		:= TRUE;
	      begin
	        while  not IS_EMPTY( SEQ )  loop
		POP( SEQ, ASSOC );
		CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
		while  not IS_EMPTY( CHOICES )  loop
		  POP( CHOICES, CH );
		  CODE_EXP( D( AS_EXP, CH ) );
		  if  PREMIER  then
		    PUT_LINE( tab & "DUP" );
		    PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
		    PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
		    PREMIER := FALSE;
		  else
		    declare
		      PAS_MIN	:constant STRING	:= LABEL_STR( NEW_LABEL );
		      PAS_MAX	:constant STRING	:= LABEL_STR( NEW_LABEL );
		    begin
		      PUT_LINE( tab & "DUP" );
		      PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._FST_1" );
		      PUT_LINE( tab & "CLT" );
		      PUT_LINE( tab & "BF" & tab & PAS_MIN );
		      PUT_LINE( tab & "DUP" );
		      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._FST_1" );
		      PUT_LINE( PAS_MIN & ':' );
		      PUT_LINE( tab & "DUP" );
		      PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._LST_1" );
		      PUT_LINE( tab & "CGT" );
		      PUT_LINE( tab & "BF" & tab & PAS_MAX );
		      PUT_LINE( tab & "DUP" );
		      PUT_LINE( tab & "SD  " & LVL & ", " & ANON & "_info._LST_1" );
		      PUT_LINE( PAS_MAX & ':' );
		      PUT_LINE( tab & "DROP" );
		    end;
		  end if;
		end loop;
	        end loop;
	        PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._LST_1" );
	        PUT_LINE( tab & "LD  " & LVL & ", " & ANON & "_info._FST_1" );
	        PUT_LINE( tab & "SUB" );
	        PUT_LINE( tab & "INC" );
	        PUT_LINE( tab & "CLAMP0" );
	      end;

```

### TEST_DISCRIMINANTS, TEST_BORNES (nouvelles) et CODE_TYPE_MEMBERSHIP — marques non scalaires

**Ancre**

```ada
    if  IS_LAST  then  PUT_LINE( "LST" );  else  PUT_LINE( "FST" );  end if;

  end	CODE_SCALAR_SUBTYPE_BOUND;
	-------------------------


```

**Bloc à remplacer**

```ada
				--------------------
  procedure			CODE_TYPE_MEMBERSHIP	( TYPE_MEMBERSHIP :TREE )
  is				--------------------

	-- LRM 4.5.2, forme X in MARQUE : pour un scalaire, FST <= X <= LST du sous-type designe.
	-- MIROIR de CODE_RANGE_MEMBERSHIP. SEMANTIQUE, pas un check : PAS de garde CHECKS_ENABLED.
	-- Piege n 80 sans objet : la marque est un NOM, jamais un sous-type anonyme.
    EXP	: TREE	:= D( AS_EXP,  TYPE_MEMBERSHIP );
    OP	: TREE	:= D( AS_MEMBERSHIP_OP, TYPE_MEMBERSHIP );
    TS	: TREE	:= D( SM_TYPE_SPEC, D( SM_DEFN, D( AS_NAME, TYPE_MEMBERSHIP ) ) );

  begin
```

**Bloc à insérer à la place**

```ada
			-------------------
  procedure		TEST_DISCRIMINANTS	( OBJ :STRING; CONTRAINT :TREE )
  is			-------------------
	-- Empile VRAI ssi les discriminants de l'objet dont l'@donnees est dans
	-- la variable OBJ egalent ceux du sous-type record CONTRAINT (4.5.2).
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    BASE_REC	: TREE		:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, CONTRAINT ) );
    EXP_S		: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_DSCRMT_S, CONTRAINT ) );
    EXP		: TREE;
    DECL_S	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
    DECL		: TREE;
    ID_S		: SEQ_TYPE;
    ID		: TREE;
  begin
    PUT_LINE( tab & "LI" & tab & "1" );
    while  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
      while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
        POP( ID_S, ID );
        POP( EXP_S, EXP );
        PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", " & OBJ & ", " );
        REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
        CODE_EXP( EXP );
        PUT_LINE( tab & "CEQ" );
        PUT_LINE( tab & "ET" );
      end loop;
    end loop;
  end	TEST_DISCRIMINANTS;
	------------------


			------------
  procedure		TEST_BORNES	( INFO :STRING; CONTRAINT :TREE; ARR :TREE )
  is			------------
	-- Empile VRAI ssi les bornes du bloc info pointe par la variable INFO
	-- egalent celles du sous-type tableau CONTRAINT (deplacements de ARR).
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    IDX_S		: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, CONTRAINT ) );
    IDX		: TREE;
    K		: NATURAL		:= 0;

    procedure	BORNE	( CHAMP :STRING )
    is
    begin
      PUT( tab & "LID" & tab & LVL & ", " & INFO & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, ARR ) );
      PUT_LINE( TYPE_INFO_STR( ARR ) & "." & CHAMP );
    end	BORNE;

  begin
    PUT_LINE( tab & "LI" & tab & "1" );
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      K := K + 1;
      BORNE( "FST_" & IMAGE( K ) );
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "ET" );
      BORNE( "LST_" & IMAGE( K ) );
      CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
      PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "ET" );
    end loop;
  end	TEST_BORNES;
	-----------


				--------------------
  procedure			CODE_TYPE_MEMBERSHIP	( TYPE_MEMBERSHIP :TREE )
  is				--------------------

	-- LRM 4.5.2, forme X in MARQUE : pour un scalaire, FST <= X <= LST du sous-type designe.
	-- MIROIR de CODE_RANGE_MEMBERSHIP. SEMANTIQUE, pas un check : PAS de garde CHECKS_ENABLED.
	-- Piege n 80 sans objet : la marque est un NOM, jamais un sous-type anonyme.
    EXP	: TREE	:= D( AS_EXP,  TYPE_MEMBERSHIP );
    OP	: TREE	:= D( AS_MEMBERSHIP_OP, TYPE_MEMBERSHIP );
    TS	: TREE	:= D( SM_TYPE_SPEC, D( SM_DEFN, D( AS_NAME, TYPE_MEMBERSHIP ) ) );

  begin
    if  TS.TY = DN_PRIVATE  or else  TS.TY = DN_L_PRIVATE  or else  TS.TY = DN_INCOMPLETE  then
      TS := FULL_TYPE_VIEW( TS );									--| vue complete (pas un sous-type d'acces)
    end if;

    if  TS.TY = DN_CONSTRAINED_ACCESS  or else  TS.TY = DN_CONSTRAINED_RECORD
      or else  TS.TY = DN_CONSTRAINED_ARRAY
      or else  TS.TY = DN_RECORD  or else  TS.TY = DN_ARRAY  or else  TS.TY = DN_ACCESS
    then
			--| LRM 4.5.2 : marque non scalaire.  Sans contrainte : VRAI.
			--| Record contraint : discriminants egaux ; tableau contraint :
			--| bornes egales ; acces contraint : null, ou objet designe qui
			--| satisfait la contrainte (memes tests que les CHECKS, en booleen).
      declare
        N	:constant STRING	:= "" & LABEL_STR( NEW_LABEL );
        LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        V	:constant STRING	:= "__MBR" & N;
      begin
        case  TS.TY  is
        when DN_CONSTRAINED_RECORD =>
	PUT_LINE( "VAR " & V & ", Q" );
	CODE_COMPOSITE_DATA_ADDRESS( EXP );
	PUT_LINE( tab & "SA" & tab & LVL & ", " & V );
	TEST_DISCRIMINANTS( V, TS );

        when DN_CONSTRAINED_ARRAY =>
	PUT_LINE( "VAR " & V & ", Q" );
	CODE_ARRAY_OPERAND( EXP, "MBA_" & N, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) ) );
	PUT_LINE( tab & "LA" & tab & "-1, 8" );							-- @info
	PUT_LINE( tab & "SA" & tab & LVL & ", " & V );
	TEST_BORNES( V, TS, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) ) );

        when DN_CONSTRAINED_ACCESS =>
	declare
	  DESIG	: TREE		:= FULL_TYPE_VIEW( D( SM_DESIG_TYPE, TS ) );
	  VRAI	:constant STRING	:= LABEL_STR( NEW_LABEL );
	  FIN	:constant STRING	:= LABEL_STR( NEW_LABEL );
	begin
	  PUT_LINE( "VAR " & V & ", Q" );
	  CODE_EXP( EXP );
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & V );
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & V );
	  PUT_LINE( tab & "LI" & tab & "0" );
	  PUT_LINE( tab & "CEQ" );
	  PUT_LINE( tab & "BT" & tab & VRAI );							-- null appartient
	  if  DESIG.TY = DN_CONSTRAINED_RECORD
	    and then  FULL_TYPE_VIEW( D( SM_BASE_TYPE, DESIG ) ).TY = DN_RECORD
	  then
	    TEST_DISCRIMINANTS( V, DESIG );
	  elsif  DESIG.TY = DN_CONSTRAINED_ARRAY  and then  EST_ACCES_TABLEAU_NC( TS )  then
	    PUT_LINE( tab & "LA" & tab & LVL & ", " & V );
	    PUT_LINE( tab & "LI" & tab & IMAGE( TAILLE_EN_TETE( TABLEAU_DESIGNE( TS ) ) ) );
	    PUT_LINE( tab & "SUB" );
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & V );
	    TEST_BORNES( V, DESIG, TABLEAU_DESIGNE( TS ) );
	  else
	    PUT_LINE( tab & "LI" & tab & "1" );							-- rien a controler
	  end if;
	  PUT_LINE( tab & "BRA" & tab & FIN );
	  PUT_LINE( VRAI & ':' );
	  PUT_LINE( tab & "LI" & tab & "1" );
	  PUT_LINE( FIN & ':' );
	end;

        when others =>
	PUT_LINE( tab & "LI" & tab & "1" );							-- marque sans contrainte
        end case;
      end;

      if  OP.TY = DN_NOT_IN  then
        PUT_LINE( tab & "LI" & tab & "1" );
        PUT_LINE( tab & "OUX" );
      end if;
      return;
    end if;

```


## `expander-instructions.adb`

### INVERSE_RECURSE_ON_PARAMETERS — out / in out `T (V)` d'accès : V par référence

**Ancre**

```ada
        end if;
        POP( SPEC_PRM_ID_S, FRM_PRM_ID );
        POP( NORM_ACT_PRM_S, ACT_PRM );

        INVERSE_RECURSE_ON_PARAMETERS;

```

**Bloc à insérer après l'ancre**

```ada
        if  FRM_PRM_ID.TY /= DN_IN_ID
	and then  ACT_PRM.TY = DN_CONVERSION
	and then  D( AS_EXP, ACT_PRM ).TY = DN_USED_OBJECT_ID
	and then  CODI.EST_ACCES( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ) )
        then											--| out / in out : T (V), T et V d'acces (meme
	ACT_PRM := D( AS_EXP, ACT_PRM );							--| representation) : passer V PAR REFERENCE ;
        end if;											--| contraintes : avant / au retour (6.4.1)

```

### INVERSE_RECURSE_ON_PARAMETERS — agrégat pour un formel tableau non contraint

**Ancre**

```ada
	declare
	  ANONYMOUS_STR	:constant STRING	:= ANONYMOUS_NAME_AT( ACT_PRM );
	  TYPE_SPEC	: TREE		:= D( SM_EXP_TYPE, ACT_PRM );
	  TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
	  TYPE_NAME_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	begin
```

**Bloc à remplacer**

```ada
	  if  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then						--| option B : objet neuf sur la co-pile
```

**Bloc à insérer à la place**

```ada
	  if  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_ARRAY  then			--| formel tableau NON contraint : bornes
	    EXPRESSIONS.CODE_ARRAY_OPERAND( ACT_PRM, ANONYMOUS_STR,					--| de l'agregat (choix, ou S'FIRST en
				      CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ) );	--| positionnel, LRM 4.3.2) -- le patron
												--| du type de base n'en a pas (SIZ = -1)
	  elsif  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then						--| option B : objet neuf sur la co-pile
```

### CODE_PROCEDURE_CALL — contrôle au retour : actuel `T (V)`

**Ancre**

```ada
        while  not IS_EMPTY( GRP_S )  loop
	POP( GRP_S, GRP );
	ID_S := LIST( D( AS_SOURCE_NAME_S, GRP ) );
	while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( ACT_S )  loop
	  POP( ID_S, ID );
	  POP( ACT_S, ACT );
```

**Bloc à insérer après l'ancre**

```ada
	  if  ACT.TY = DN_CONVERSION  then							--| T (V) en actuel : c'est V qui recoit
	    ACT := D( AS_EXP, ACT );								--| la valeur au retour (6.4.1)
	  end if;
```

