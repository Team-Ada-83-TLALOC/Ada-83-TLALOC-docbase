# Lot 67 : restes du lot C (génériques locaux) et défauts qu'ils révèlent

Suite du lot C (note `claude/conception_generiques.md`, § 10) : les échecs des tests à générique local, classés par cause ; on corrige ceux qui tiennent dans le modèle par copie, le plus souvent des défauts ordinaires de l'expanseur que les instances mettent au jour.

- **Contrôles d'instanciation** (`CODE_CONTROLES_D_INSTANCIATION`) : sous-types des discriminants d'un type privé formel et de l'actuel (12.3.2) ; contraintes de discriminants d'un sous-type désigné ; accès à un accès contraint (traité avant `FULL_TYPE_VIEW`, qui rendrait l'accès de base) (12.3.5).
- **Sous-programme formel dont l'actuel est un attribut** (`JOUR'SUCC`, `JOUR'IMAGE` ; 12.3.6) : `ATTRIBUT_RENOMME` remonte la chaîne de renommages, l'appel émet l'attribut ; `SUBPROGRAM_ORIGIN` s'arrête sur un attribut.
- **`SUBTYPE T IS ACTUEL` scalaire** compilé dans une instance (patron `_T` des défauts `T'FIRST` des objets formels) ; le nœud partagé garde son niveau pendant l'émission aussi (sinon `PARENT__u` d'une énumération au mauvais niveau).
- **Frontal** : un sous-type scalaire fait d'un formel (`SUBTYPE S IS F DELTA 0.1 RANGE ...`, `F` formel `DELTA <>`) prend dans la copie la taille, le small et l'intervalle de sa base substituée (`COMPLETER_SCALAIRE`).
- **Fixes** : `FIX (3)` (littéral universel) n'était pas converti ; bornes dynamiques d'un sous-type fixe (`FIX (L)`) ; conversion pliée par le frontal.
- **Renommages** : l'objet renommant a le sous-type de l'objet renommé pour le contrôle (8.5) ; un tableau renommé à marque non contrainte (formel `in out STRING`) prend l'info de l'objet ; chemins des renommages composites, de `X__u`, de `CODE_OBJECT`.
- **Constantes non statiques** : `P.C` (nom développé) lue comme une variable ; constante énumérée, réelle ou d'accès en actuel.
- Témoins `geninst9`, `fixe3`, `renom2` (dans le patch).

Résultats : T1 1214 → 1243, T2 1214 → 1243, aucun perdu ; point fixe T2 = T3 (10 176 392 octets) ; « mêmes sources, deux compilateurs » : `T_b` = T2t, `T_a` diffère de 408 octets (chemins absolus de renommages et d'objets de paquetage, contrôles de gamme ajoutés à trois affectations d’`IDL.PAGE_MAN`, valeurs dans l’intervalle) ; fasmg assemble TLALOC entier (10 185 672 octets).

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### EMIT_FIXED_TYPE_INFO : nouvelle procédure locale BORNE

**Ancre**

```ada
      else
        TROU( "EMIT_FIXED_TYPE_INFO : terme de small au-dela de 2**63 (" & S & ")" );
      end if;
    end	EMIT_TERME_SMALL;
	----------------

```

**Bloc à insérer après l'ancre**

```ada
			-----
    procedure		BORNE		( EXP :TREE )
    is			-----
	--| Lot 67 : borne statique -> representant exact ; borne dynamique
	--| (SUBTYPE SFX IS FIX RANGE FIX (I) .. 3.0, cc3407b) : evaluee, sa
	--| valeur est deja le representant dans le type.
      VALEUR	: TREE	:= EXPRESSIONS.VALEUR_FIXE_STATIQUE( EXP, TYPE_SPEC );
    begin
      if  VALEUR = TREE_VOID  then
        EXPRESSIONS.CODE_EXP( EXP );
      else
        EXPRESSIONS.CODE_STATIC_FIXED_VALUE( VALEUR, TYPE_SPEC, BORNE_DE_TYPE => TRUE );
      end if;
    end	BORNE;
	-----

```

### EMIT_FIXED_TYPE_INFO : bornes par BORNE (statique ou dynamique)

**Ancre**

```ada
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
    PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, TYPE_SPEC ) ) );
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );

    PUT_LINE( "VAR FST, " & SIZE_CHAR );
    PUT_LINE( "VAR LST, " & SIZE_CHAR );
```

**Bloc à remplacer**

```ada
    EXPRESSIONS.CODE_STATIC_FIXED_VALUE( D( SM_VALUE, EXP_FST ), TYPE_SPEC, BORNE_DE_TYPE => TRUE );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );
    EXPRESSIONS.CODE_STATIC_FIXED_VALUE( D( SM_VALUE, EXP_LST ), TYPE_SPEC, BORNE_DE_TYPE => TRUE );
```

**Bloc à insérer à la place**

```ada
    BORNE( EXP_FST );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );
    BORNE( EXP_LST );
```

### CODE_SUBTYPE_DECL : le nœud partagé garde son niveau pendant l'émission

**Ancre**

```ada
    then											--| le niveau reste celui du type nomme :
      PARTAGE := TRUE;										--| ses bornes sont lues par _T, au niveau de T
      NIVEAU_PARTAGE := DI( CD_LEVEL, TYPE_SPEC );						--| (piege : sous-type d'un actuel dans une
      NOTER_NIVEAU_SOUS_TYPE( SUBTYPE_ID, INTEGER( CODI.CUR_LEVEL ) );				--| instance copiee, niveau plus profond) ;
    end if;											--| S'FIRST lit _S a son niveau

```

**Bloc à remplacer**

```ada
    DI( CD_LEVEL,	  TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
```

**Bloc à insérer à la place**

```ada
    if  not PARTAGE  then										--| lot 67 : le noeud partage garde son niveau
      DI( CD_LEVEL,	  TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );					--| PENDANT l'emission aussi (base = noeud
    end if;											--| d'une enumeration : PARENT__u, c35502e)
```


## `expander-declarations.adb`

### CODE_RENAMES_OBJ_DECL : info de l'objet renommé (tableau à marque non contrainte)

**Ancre**

```ada
	    PUT_LINE( "VAR " & SRC_STR & "_disp, Q" );

	    EXPRESSIONS.CODE_OBJECT_ADDRESS( NAME );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "_disp" );

	  -- Pour les composites non-tranches, on garde le doublet TLALOC habituel.
```

**Bloc à remplacer**

```ada
	    if  IS_COMPOSITE  then
```

**Bloc à insérer à la place**

```ada
	    if  SRC_TYPE.TY = DN_ARRAY								--| lot 67 (LRM 8.5, 12.1.1) : renommage
	      and then  NAME.TY = DN_USED_OBJECT_ID						--| d'un tableau a type marque non contraint
	      and then  ( D( SM_DEFN, NAME ).TY = DN_VARIABLE_ID					--| (formel in out STRING) : l'info est celle
		        or else  D( SM_DEFN, NAME ).TY = DN_CONSTANT_ID )				--| de l'objet renomme, ses bornes
	    then
	      PUT_LINE( "VAR " & SRC_STR & "__u, Q" );
	      PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", " );
	      CODI.REGIONS_PATH( D( SM_DEFN, NAME ) );
	      PUT_LINE( PRINT_NAME( D( LX_SYMREP, D( SM_DEFN, NAME ) ) ) & "__u" );
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "__u" );

	    elsif  IS_COMPOSITE  then
```

### MEMES_CONTRAINTES : accès à accès contraint, avant la vue complète

**Ancre**

```ada
    is		----------------
      F		: TREE	:= CODI.FULL_TYPE_VIEW( SF );
      A		: TREE	:= CODI.FULL_TYPE_VIEW( SA );
      LF, LA	: SEQ_TYPE;
      XF, XA	: TREE;
    begin
```

**Bloc à insérer après l'ancre**

```ada
      if  VU_D_ICI( SF ).TY = DN_CONSTRAINED_ACCESS  and then  SA.TY = DN_CONSTRAINED_ACCESS  then	--| lot 67 : acces a acces contraint
        if  VU_D_ICI( SF ) /= SA  then								--| (FULL_TYPE_VIEW rendrait l'acces de
	MEMES_CONTRAINTES( D( SM_DESIG_TYPE, VU_D_ICI( SF ) ), D( SM_DESIG_TYPE, SA ) );		--| base : cc3504c, cc3504g)
        end if;
        return;
      end if;
```

### MEMES_CONTRAINTES : contraintes de discriminants

**Ancre**

```ada
        LF := LIST( D( SM_INDEX_SUBTYPE_S, F ) );
        LA := LIST( D( SM_INDEX_SUBTYPE_S, A ) );
        while  not IS_EMPTY( LF )  and then  not IS_EMPTY( LA )  loop
	POP( LF, XF ); POP( LA, XA );
	MEMES_CONTRAINTES( XF, XA );
        end loop;
```

**Bloc à insérer après l'ancre**

```ada
      elsif  F.TY = DN_CONSTRAINED_RECORD  and then  A.TY = DN_CONSTRAINED_RECORD  then		--| lot 67 : contraintes de discriminants
        LF := LIST( D( SM_NORMALIZED_DSCRMT_S, F ) );						--| (valeurs, dans l'ordre normalise ;
        LA := LIST( D( SM_NORMALIZED_DSCRMT_S, A ) );						--| cc3504b, cc3504f)
        while  not IS_EMPTY( LF )  and then  not IS_EMPTY( LA )  loop
	POP( LF, XF ); POP( LA, XA );
	EXPRESSIONS.CODE_EXP( XF );
	EXPRESSIONS.CODE_EXP( XA );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
```

### CONTROLER_FORMEL : discriminants d'un privé formel (12.3.2)

**Ancre**

```ada
        MEMES_CONTRAINTES( D( SM_COMP_TYPE, BF ), D( SM_COMP_TYPE, BA ) );		--| sous-type des composants

      elsif  F.TY = DN_ACCESS  or else  F.TY = DN_CONSTRAINED_ACCESS  then
        if  A.TY = DN_ACCESS  or else  A.TY = DN_CONSTRAINED_ACCESS  then
	MEMES_CONTRAINTES( D( SM_DESIG_TYPE, F ), D( SM_DESIG_TYPE, A ) );		--| sous-type designe
        end if;
```

**Bloc à insérer après l'ancre**

```ada

      elsif  ( F.TY = DN_PRIVATE  or else  F.TY = DN_L_PRIVATE )					--| lot 67 (LRM 12.3.2) : sous-types des
        and then  A.TY = DN_RECORD									--| discriminants du formel prive et de
      then												--| l'actuel, un a un (cc3208a/b/c)
        declare
	DF	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, F ) );
	DA	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, A ) );
	IDF	: SEQ_TYPE	:= DF;
	IDA	: SEQ_TYPE	:= DA;
	EF, EA	: BOOLEAN	:= FALSE;
	XDF, XDA	: TREE;

	procedure SUIVANT ( DECLS, IDS :in out SEQ_TYPE; EN_COURS :in out BOOLEAN; ID :out TREE ) is
	  DECL	: TREE;
	begin
	  ID := TREE_VOID;
	  loop
	    if  EN_COURS  and then  not IS_EMPTY( IDS )  then
	      POP( IDS, ID );
	      return;
	    end if;
	    exit when  IS_EMPTY( DECLS );
	    POP( DECLS, DECL );
	    IDS := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	    EN_COURS := TRUE;
	  end loop;
	end SUIVANT;

        begin
	loop
	  SUIVANT( DF, IDF, EF, XDF );
	  SUIVANT( DA, IDA, EA, XDA );
	  exit when  XDF = TREE_VOID  or else  XDA = TREE_VOID;
	  MEMES_CONTRAINTES( D( SM_OBJ_TYPE, XDF ), D( SM_OBJ_TYPE, XDA ) );
	end loop;
        end;
```

### CODE_DECLARATIONS_D_INSTANCE : SUBTYPE T IS ACTUEL scalaire compilé

**Ancre**

```ada
    DECL	: TREE;
  begin
    while  not IS_EMPTY( DECLS )  loop
      POP( DECLS, DECL );
      if  DECL.TY = DN_SUBTYPE_DECL
        and then  D( XD_SOURCE_NAME, D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, DECL ) ) ) /= D( AS_SOURCE_NAME, DECL )
```

**Bloc à remplacer**

```ada
      then
```

**Bloc à insérer à la place**

```ada
        and then  D( SM_TYPE_SPEC, D( AS_SOURCE_NAME, DECL ) ).TY not in CLASS_SCALAR			--| lot 67 : scalaire compile (patron _T des
      then												--| defauts T'FIRST, cc1220a) : le CD_LEVEL de
											--| l'actuel est rendu (lot 66, PARTAGE)
```


## `expander-expressions-appels.adb`

### Nouvelle fonction ATTRIBUT_RENOMME, avant CODE_FUNCTION_CALL

**Ancre**

```ada

  end	PREPARE_FUNCTION_RESULT_PLACE;
	-----------------------------


				------------------
```

**Bloc à insérer après l'ancre**

```ada
			----------------
  function		ATTRIBUT_RENOMME	( DEFN :TREE )		return TREE
  is			----------------
	--| Lot 67 : l'attribut que renomme DEFN, a travers une chaine de renames
	--| (sous-programme formel remplace, 12.3.6) ; TREE_VOID sinon.
    R	: TREE	:= DEFN;
    UD	: TREE;
    NOM	: TREE;
  begin
    loop
      if  R.TY not in CLASS_SUBPROG_NAME  then
        return TREE_VOID;
      end if;
      UD := D( SM_UNIT_DESC, R );
      if  UD = TREE_VOID  or else  UD = TREE_NIL  or else  UD.TY /= DN_RENAMES_UNIT  then
        return TREE_VOID;
      end if;
      NOM := D( AS_NAME, UD );
      while  NOM.TY = DN_SELECTED  loop
        NOM := D( AS_DESIGNATOR, NOM );
      end loop;
      if  NOM.TY = DN_ATTRIBUTE  then
        return NOM;
      end if;
      R := D( SM_DEFN, NOM );
    end loop;
  end	ATTRIBUT_RENOMME;
	----------------


```

### CODE_FUNCTION_CALL : actuel attribut d'un sous-programme formel

**Ancre**

```ada
	      & PRINT_NAME( D( LX_SYMREP, DEFN ) ) );
      end if;
    end	CODE_DN_BLTN_OPERATOR_ID;
	------------------------

  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  NAME.TY = DN_USED_NAME_ID  then								--| lot 67 (12.3.6) : sous-programme formel dont
      declare											--| l'actuel est un attribut fonction
        ATTR	: TREE	:= ATTRIBUT_RENOMME( D( SM_DEFN, NAME ) );				--| (WEEKDAY'SUCC, cc3601a) : appel de l'attribut
      begin
        if  ATTR /= TREE_VOID  then
	NAME := ATTR;
        end if;
      end;
    end if;

```


## `expander-expressions-conversions.adb`

### CODE_CONVERSION : entier statique vers un fixe, conversion pliée

**Ancre**

```ada

  begin
    if  STATIC_VAL /= TREE_VOID									-- VOIR STATIC VAL REELLE ?
    and then  ( ( STATIC_VAL.PT = HI  and then  STATIC_VAL.NOTY = DN_NUM_VAL )
	      or else  STATIC_VAL.TY = DN_NUM_VAL )
    then
```

**Bloc à remplacer**

```ada
      if  STATIC_VAL.PT = HI  then
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_VALUE, CONVERSION ) ) );
      else
        PUT_LINE( tab & "LI" & tab & PRINT_NUM( STATIC_VAL ) );
      end if;

      if  TARGET_TYPE.TY = DN_FLOAT  then
        PUT_LINE( tab & "CVTIF" );
      end if;

```

**Bloc à insérer à la place**

```ada
      if  FULL_TYPE_VIEW( TARGET_TYPE ).TY = DN_FIXED  then					--| lot 67 : FIX (3), entier statique vers un fixe :
        declare										--| representant exact trunc( v . Ds / Ns ) (LRM 4.6)
	use ENTIERS_EXACTS;
	SMALL	: TREE		:= D( CD_IMPL_SMALL, FULL_TYPE_VIEW( TARGET_TYPE ) );
	V	: ENTIER_EXACT;
	REP	: ENTIER_EXACT;
        begin
	if  STATIC_VAL.PT = HI  then
	  V := EXACT( LONG_INTEGER( DI( SM_VALUE, CONVERSION ) ) );
	else
	  V := LIRE( PRINT_NUM( STATIC_VAL ) );
	end if;
	REP := QUOTIENT( PRODUIT( V, LIRE( PRINT_NUM( D( XD_DENOM, SMALL ) ) ) ),
		       LIRE( PRINT_NUM( D( XD_NUMER, SMALL ) ) ) );
	if  TIENT_64( REP )  then
	  PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( REP ) );
	else
	  PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );					--| hors du type de base
	  PUT_LINE( tab & "LI" & tab & "0" );
	end if;
        end;

      elsif  STATIC_VAL.PT = HI  then
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_VALUE, CONVERSION ) ) );
      else
        PUT_LINE( tab & "LI" & tab & PRINT_NUM( STATIC_VAL ) );
      end if;

      if  TARGET_TYPE.TY = DN_FLOAT  then
        PUT_LINE( tab & "CVTIF" );
      end if;

    elsif  VALEUR_FIXE_STATIQUE( CONVERSION, TARGET_TYPE ) /= TREE_VOID  then					--| lot 67 : conversion pliee par le frontal
      CODE_STATIC_FIXED_VALUE( VALEUR_FIXE_STATIQUE( CONVERSION, TARGET_TYPE ),					--| (FIX (3), valeur reelle 3) : representant exact
			 FULL_TYPE_VIEW( TARGET_TYPE ) );

```

### CODE_CONVERSION (FIXED_TARGET) : source entier universel

**Ancre**

```ada

	        end	FIXED_TO_FIXED_IN_GENERIC;
			-------------------------
	      end if;

	  else
```

**Bloc à remplacer**

```ada
	    if  SRC_TYPE.TY = DN_INTEGER  then								-- INTEGER deja empile
	      PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, TARGET_SMALL ) ) );				-- DENOM
```

**Bloc à insérer à la place**

```ada
	    if  SRC_TYPE.TY = DN_INTEGER  or  SRC_TYPE.TY = DN_UNIVERSAL_INTEGER  then			-- INTEGER deja empile (lot 67 : FIX (3),
	      PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, TARGET_SMALL ) ) );				-- litteral universel ; il restait non converti)
```


## `expander-expressions.adb`

### CODE_SELECTED : constante non statique d'un paquetage

**Ancre**

```ada
	if  CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( DESIGNATOR_DEFN )  then				--| lot 31 : @descripteur -> @objet composant
	  CODI.DESC_REC_VERS_OBJET( DESIGNATOR_DEFN );
	end if;

        elsif  DESIGNATOR_DEFN.TY = DN_CONSTANT_ID  then
	if  IS_SOURCE  then
```

**Bloc à remplacer**

```ada
	  if  FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DESIGNATOR_DEFN ) ).TY in CLASS_SCALAR
```

**Bloc à insérer à la place**

```ada
	  if  ( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DESIGNATOR_DEFN ) ).TY in CLASS_SCALAR
	      or else  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DESIGNATOR_DEFN ) ) ) )
	    and then  D( SM_VALUE, DESIGNATOR ) = TREE_VOID
	  then											--| lot 67 : PKG.C, constante NON statique
	    if  DESIG_TYPE.TY in CLASS_SCALAR  then						--| (C : CONSTANT T := IDENT_INT (3)) : lue
	      PUT( tab & OPER_LOAD_STR( DESIG_TYPE ) & tab						--| comme une variable (c64104o, c74401d)
		 & IMAGE( DI( CD_LEVEL, DESIGNATOR_DEFN ) ) & ", " );
	    else
	      PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, DESIGNATOR_DEFN ) ) & ", " );
	    end if;
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR & "_disp" );

	  elsif  FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DESIGNATOR_DEFN ) ).TY in CLASS_SCALAR
```


## `expander-instructions.adb`

### CODE_PROCEDURE_CALL : actuel constant non statique (énumération, réels, accès)

**Ancre**

```ada
	  if  DEFN.TY = DN_CONSTANT_ID  then

	    while  EXP_TYPE.TY = DN_PRIVATE  or else  EXP_TYPE.TY = DN_L_PRIVATE  loop				-- n 81 ter : vue privee -> vue complete
	      EXP_TYPE := D( SM_TYPE_SPEC, EXP_TYPE );							-- (TREE_VOID et autres constantes differees
	    end loop;										-- en actuel), reflexe maison avant dispatch.

```

**Bloc à remplacer**

```ada
	    if EXP_TYPE.TY = DN_ENUMERATION then
	      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( DI( SM_VALUE, ACT_PRM ) ) );

	    elsif EXP_TYPE.TY = DN_ARRAY  or else  EXP_TYPE.TY = DN_CONSTRAINED_ARRAY
	        or else  EXP_TYPE.TY = DN_RECORD  or else  EXP_TYPE.TY = DN_CONSTRAINED_RECORD  then
	      PUT( tab & "LVA" & ' ' & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' & tab );
	      REGIONS_PATH( DEFN );
	      PUT( DEFN_STR & "_disp" );
	      if  CODI.DEBUG  then PUT( tab50 & "; array actual" ); end if;
	      NEW_LINE;

	    elsif  EXP_TYPE.TY = DN_INTEGER  then							-- PIEGE n 81 : INTEGER/FIXED/FLOAT.
```

**Bloc à insérer à la place**

```ada
	    if  EXP_TYPE.TY = DN_ENUMERATION  and then  D( SM_VALUE, ACT_PRM ) /= TREE_VOID  then
	      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( DI( SM_VALUE, ACT_PRM ) ) );

	    elsif EXP_TYPE.TY = DN_ARRAY  or else  EXP_TYPE.TY = DN_CONSTRAINED_ARRAY
	        or else  EXP_TYPE.TY = DN_RECORD  or else  EXP_TYPE.TY = DN_CONSTRAINED_RECORD  then
	      PUT( tab & "LVA" & ' ' & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' & tab );
	      REGIONS_PATH( DEFN );
	      PUT( DEFN_STR & "_disp" );
	      if  CODI.DEBUG  then PUT( tab50 & "; array actual" ); end if;
	      NEW_LINE;

	    elsif  EXP_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( EXP_TYPE )  then			-- PIEGE n 81 : INTEGER/FIXED/FLOAT ; lot 67 :
												-- enumeration non statique, reels, acces
```

### DESTINATION_USED_OBJECT_ID : nouvelle fonction SOUS_TYPE_CONTROLE

**Ancre**

```ada
	    and then  EXPRESSIONS.IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, NAME_TYPE ) )
	    and then  ( DEFN.TY = DN_OUT_ID  or  DEFN.TY = DN_IN_OUT_ID );

	end	ST_VIA_CALLI;
		------------

```

**Bloc à insérer après l'ancre**

```ada
			-----------------
	function		SOUS_TYPE_CONTROLE	return TREE
	is		-----------------
	    -- Lot 67 (LRM 8.5) : un objet renommant a le sous-type de l'objet renomme
	    -- (XJ : INTEGER RENAMES J, J : INT -- XJ := INTEGER'LAST leve) ; a travers
	    -- une chaine de renommages (formel in out d'une instance, c85005g).
	  T	: TREE	:= NAME_TYPE;
	  O	: TREE	:= DEFN;
	  E	: TREE;
	begin
	  while  O.TY in CLASS_VC_NAME  and then  DB( SM_RENAMES_OBJ, O )  loop
	    E := D( SM_INIT_EXP, O );
	    exit when  E = TREE_VOID  or else  E.TY not in CLASS_NAME;
	    if  D( SM_EXP_TYPE, E ) /= TREE_VOID  then
	      T := D( SM_EXP_TYPE, E );
	    end if;
	    exit when  E.TY /= DN_USED_OBJECT_ID;
	    O := D( SM_DEFN, E );
	  end loop;
	  return  T;
	end	SOUS_TYPE_CONTROLE;
		-----------------

```

### MANAGE_RENAMES : contrôle de l'objet renommant scalaire

**Ancre**

```ada
	  declare
	    DEFN_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );
	    DEFN_LVL	: INTEGER		:= DI( CD_LEVEL, DEFN );
	  begin
	    if  NAME_TYPE.TY in CLASS_SCALAR  then
	      EXPRESSIONS.CODE_EXP( SRC_EXP );
```

**Bloc à insérer après l'ancre**

```ada
	      EXPRESSIONS.CODE_RANGE_CHECK( SOUS_TYPE_CONTROLE );					--| lot 67 : sous-type de l'objet renomme
```

### Copie de tableau : chemin absolu de X__u

**Ancre**

```ada
			& ", -" & PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );
	      PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );				-- @info
	      PUT_LINE( tab & "LD" & tab & ", 0" );							-- SIZ (bits)

	    else											-- idiome CODE_LENGTH, chemin variable
	      PUT( tab & "LID" & tab & IMAGE( DI( CD_LEVEL, DEFN ) ) & ", " );
```

**Bloc à remplacer**

```ada
	      if  DI( CD_LEVEL, DEFN ) /= INTEGER( CODI.CUR_LEVEL )  then					-- uplevel : chemin absolu
	        CODI.REGIONS_PATH( DEFN );								-- (! traverse mal une region generique, cf. PIEGES)
	      end if;										-- local : nom relatif, comme l'elaboration
	      PUT_LINE( PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "__u, 0" );					-- SIZ (bits)
```

**Bloc à insérer à la place**

```ada
	      CODI.REGIONS_PATH( DEFN );								-- chemin absolu (lot 67 : aussi au meme niveau,
	      PUT_LINE( PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "__u, 0" );					-- objet d'un paquetage ou d'une instance : cc3234a)
```

### Affectation d'un scalaire (énumération) : sous-type contrôlé

**Ancre**

```ada
	  if  ST_VIA_CALLI  then
	    PUT_LINE( tab & "LVA " & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ','
		    & tab & '-' & PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );
	    PUT_LINE( tab & "LA" );
	  end if;
	  EXPRESSIONS.CODE_EXP( SRC_EXP );
```

**Bloc à remplacer**

```ada
	  EXPRESSIONS.CODE_RANGE_CHECK( NAME_TYPE );							-- PILIER CHECKS : gamme du sous-type de la vue
```

**Bloc à insérer à la place**

```ada
	  EXPRESSIONS.CODE_RANGE_CHECK( SOUS_TYPE_CONTROLE );						-- PILIER CHECKS : gamme du sous-type de la vue
```

### Affectation d'un scalaire (entier, réel) : sous-type contrôlé

**Ancre**

```ada
		    & tab & '-' & PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );
	      PUT_LINE( tab & "LA" );

	  end if;

	  EXPRESSIONS.CODE_EXP( SRC_EXP );
```

**Bloc à remplacer**

```ada
	  EXPRESSIONS.CODE_RANGE_CHECK( NAME_TYPE );							-- PILIER CHECKS : gamme du sous-type de la vue
```

**Bloc à insérer à la place**

```ada
	  EXPRESSIONS.CODE_RANGE_CHECK( SOUS_TYPE_CONTROLE );						-- PILIER CHECKS : gamme du sous-type de la vue
```


## `expander-utils.adb`

### LOAD_MEM (MANAGE_RENAMING) : chemin d'un renommage composite

**Ancre**

```ada

	  if  OBJ_TYPE.TY in CLASS_SCALAR  or else EST_ACCES( OBJ_TYPE )  then
	    PUT( tab & OPER_LOADI_STR( OBJ_TYPE ) & tab & IMAGE( OBJ_LEVEL ) & ", " );
	    REGIONS_PATH( DEFN );
	    PUT_LINE( OBJ_STR & "_disp, 0" );
	  else
```

**Bloc à remplacer**

```ada
	    PUT_LINE( tab & "LVA" & tab & IMAGE( OBJ_LEVEL ) & ", " & OBJ_STR & "_disp" );
```

**Bloc à insérer à la place**

```ada
	    PUT( tab & "LVA" & tab & IMAGE( OBJ_LEVEL ) & ", " );					--| lot 67 : chemin (renames d'un formel in out
	    REGIONS_PATH( DEFN );									--| composite, dans <instance>__A : cc1111a)
	    PUT_LINE( OBJ_STR & "_disp" );
```

### SUBPROGRAM_ORIGIN : arrêt sur un attribut renommé

**Ancre**

```ada
	declare
	  NAME	: TREE	:= D( AS_NAME, UD );
	begin
	  while  NAME.TY = DN_SELECTED  loop
	    NAME := D( AS_DESIGNATOR, NAME );
	  end loop;
```

**Bloc à insérer après l'ancre**

```ada
	  exit when  NAME.TY = DN_ATTRIBUTE;							--| lot 67 : actuel attribut (ATTRIBUT_RENOMME)
```


## `expander.adb`

### CODE_OBJECT : chemin d'une variable de paquetage ou d'instance

**Ancre**

```ada


  procedure CODE_OBJECT ( OBJECT :TREE ) is
  begin
    case OBJECT.TY is
    when DN_VARIABLE_ID =>
```

**Bloc à remplacer**

```ada
      PUT_LINE( tab & "LA " & INTEGER'IMAGE( DI( CD_LEVEL, OBJECT ) ) & ',' & tab & PRINT_NAME( D( LX_SYMREP, OBJECT ) ) & "_disp" );
```

**Bloc à insérer à la place**

```ada
      PUT( tab & "LA " & INTEGER'IMAGE( DI( CD_LEVEL, OBJECT ) ) & ',' & tab );
      if  DI( CD_LEVEL, OBJECT ) /= INTEGER( CODI.CUR_LEVEL )					--| lot 67 : chemin (objet d'un paquetage,
        or else  D( XD_REGION, OBJECT ).TY = DN_PACKAGE_ID					--| d'une instance : cc3234a)
      then
        CODI.REGIONS_PATH( OBJECT );
      end if;
      PUT_LINE( PRINT_NAME( D( LX_SYMREP, OBJECT ) ) & "_disp" );
```


## `idl-sem_phase-gen_subs.adb`

### Nouvelle procédure COMPLETER_SCALAIRE, avant SUBSTITUTE

**Ancre**

```ada

  end	EST_PROPRE;
	----------



```

**Bloc à insérer après l'ancre**

```ada
			------------------
	procedure		COMPLETER_SCALAIRE		( NODE :TREE )
  is			------------------
		--| LOT 67 : UN SOUS-TYPE SCALAIRE FAIT D'UN FORMEL (SUBTYPE S IS FIX DELTA
		--| 0.1 RANGE ..., FIX FORMEL DELTA <>) N'A PAS, A L'ANALYSE, CE QUE SEUL
		--| L'ACTUEL CONNAIT : TAILLE, SMALL, INTERVALLE.  LA COPIE LES PREND A SA
		--| BASE, SUBSTITUEE PAR CELLE DE L'ACTUEL (12.3) : c35904b.  (UN TYPE DERIVE
		--| D'UN FORMEL, TYPE D IS NEW FORM, A POUR PARENT LA BASE PREDEFINIE DANS
		--| DIANA, PAS LE FORMEL : NON TRAITE, cc1227a, c35003b, c38102e.)
    PARENT	: TREE;

    function  VIDE ( T :TREE ) return BOOLEAN is
    begin
      return  T = TREE_VOID  or else  T = TREE_NIL;
    end VIDE;

  begin
    if  NODE.TY /= DN_INTEGER  and then  NODE.TY /= DN_ENUMERATION
      and then  NODE.TY /= DN_FLOAT  and then  NODE.TY /= DN_FIXED
    then
      return;
    end if;
    PARENT := D( SM_DERIVED, NODE );
    if  VIDE( PARENT )  then
      PARENT := D( SM_BASE_TYPE, NODE );
      if  not VIDE( PARENT )  and then  PARENT /= NODE  and then  PARENT.TY = NODE.TY  then
        if  not VIDE( D( SM_DERIVED, PARENT ) )  then
	PARENT := D( SM_DERIVED, PARENT );							--| PREMIER SOUS-TYPE D'UN DERIVE : PARENT DE SA BASE
        end if;
      end if;
    end if;
    if  VIDE( PARENT )  or else  PARENT = NODE  or else  PARENT.TY /= NODE.TY  then
      return;
    end if;

    if  VIDE( D( SM_RANGE, NODE ) )  and then  not VIDE( D( SM_RANGE, PARENT ) )  then
      D( SM_RANGE, NODE, D( SM_RANGE, PARENT ) );
    end if;
    if  NODE.TY /= DN_ENUMERATION  then
      if  ( VIDE( D( CD_IMPL_SIZE, NODE ) )  or else  ( D( CD_IMPL_SIZE, NODE ).PT = HI  and then  DI( CD_IMPL_SIZE, NODE ) <= 0 ) )
        and then  D( CD_IMPL_SIZE, PARENT ).PT = HI  and then  DI( CD_IMPL_SIZE, PARENT ) > 0
      then
        DI( CD_IMPL_SIZE, NODE, DI( CD_IMPL_SIZE, PARENT ) );
      end if;
    end if;
    if  NODE.TY = DN_FIXED  and then  VIDE( D( CD_IMPL_SMALL, NODE ) )  then
      D( CD_IMPL_SMALL, NODE, D( CD_IMPL_SMALL, PARENT ) );
    end if;

  end	COMPLETER_SCALAIRE;
	------------------


```

### SUBSTITUTE : copie forcée complétée

**Ancre**

```ada
	  return;
	end if;
        end;
      end if;
      REPLACE_NODE( NODE, NODE_HASH );									--| COPIE INSCRITE AVANT LES ATTRIBUTS (CYCLES, REFERENCES AVANT)
      SUBSTITUTE_ATTRIBUTES( NODE, NODE_HASH, H );
```

**Bloc à insérer après l'ancre**

```ada
      COMPLETER_SCALAIRE( NODE );
```

### SUBSTITUTE (CLASS_NON_TASK) : sous-type copié complété

**Ancre**

```ada
	end if;
        end;

      when CLASS_NON_TASK =>
        if D( SM_BASE_TYPE, NODE ) /= NODE then
	SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY( NODE, NODE_HASH, H );
```

**Bloc à insérer après l'ancre**

```ada
	if NODE /= OLD_NODE then
	  COMPLETER_SCALAIRE( NODE );								--| LOT 67 : SOUS-TYPE D'UN FORMEL
	end if;
```


## `fixe3.ada`

### Nouveau témoin fixe3.ada

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
PROCEDURE FIXE3 IS
     -- LOT 67 : FIXES.  CONVERSION D'UN ENTIER STATIQUE (FIX (3), LITTERAL
     -- UNIVERSEL) ; SOUS-TYPE A BORNE DYNAMIQUE (FIX (L)) ; SOUS-TYPE D'UN
     -- FORMEL DELTA <> DANS UNE INSTANCE (TAILLE ET SMALL DE L'ACTUEL) ;
     -- CONTROLE D'INSTANCIATION SUR LE SOUS-TYPE DESIGNE FIXE.
     TYPE FIX IS DELTA 0.125 RANGE 0.0 .. 5.0;
     L : INTEGER := IDENT_INT (2);
     V : FIX := FIX (3);
     SUBTYPE SFIX IS FIX RANGE FIX (L) .. FIX (3);
     SUBTYPE FX IS FIX RANGE 2.0 .. 3.0;
     TYPE AF IS ACCESS SFIX;
     GENERIC
          TYPE A IS ACCESS FX;
     PACKAGE PF IS END PF;
     GENERIC
          TYPE F IS DELTA <>;
     FUNCTION MOITIE (X : F) RETURN F;
     FUNCTION MOITIE (X : F) RETURN F IS
          SUBTYPE SF IS F RANGE 0.0 .. 2.0;
          Y : SF := X / 2;
     BEGIN
          RETURN Y;
     END MOITIE;
     FUNCTION M IS NEW MOITIE (FIX);
BEGIN
     TEST ("FIXE3", "FIXES : CONVERSIONS STATIQUES, BORNES DYNAMIQUES, INSTANCES");
     IF V /= 3.0 THEN FAILED ("FIX (3)"); END IF;
     V := FIX (1);
     IF V /= 1.0 THEN FAILED ("FIX (1)"); END IF;
     IF SFIX'FIRST /= 2.0 OR SFIX'LAST /= 3.0 THEN FAILED ("BORNES DE SFIX"); END IF;
     BEGIN
          V := SFIX (FIX (L - 1));
          FAILED ("SFIX NON CONTROLE");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     DECLARE
          PACKAGE P1 IS NEW PF (AF);
     BEGIN
          NULL;
     EXCEPTION
          WHEN OTHERS => FAILED ("EXCEPTION DANS P1");
     END;
     IF M (3.0) /= 1.5 THEN FAILED ("MOITIE"); END IF;
     BEGIN
          V := M (5.0);
          FAILED ("SF NON CONTROLE DANS L'INSTANCE");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     RESULT;
EXCEPTION
     WHEN CONSTRAINT_ERROR => FAILED ("CONSTRAINT_ERROR A TORT"); RESULT;
END FIXE3;
```


## `geninst9.ada`

### Nouveau témoin geninst9.ada

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
PROCEDURE GENINST9 IS
     -- LOT 67 : RESTES DU LOT C.  ATTRIBUT ACTUEL D'UN SOUS-PROGRAMME FORMEL
     -- (12.3.6) ; DEFAUTS DES OBJETS FORMELS LISANT T'FIRST ; CONTROLES
     -- D'INSTANCIATION : DISCRIMINANTS D'UN PRIVE FORMEL (12.3.2), SOUS-TYPE
     -- DESIGNE CONTRAINT PAR DISCRIMINANT, ACCES A ACCES CONTRAINT (12.3.5) ;
     -- OBJET FORMEL TABLEAU D'UNE INSTANCE DE PAQUETAGE.
     TYPE JOUR IS (LUN, MAR, MER, JEU, VEN);
     SUBTYPE INT IS INTEGER RANGE 1 .. 3;
     TYPE REC (D : INTEGER) IS RECORD NULL; END RECORD;
     TYPE AR IS ACCESS REC;
     TYPE TAB IS ARRAY (1 .. 3) OF INTEGER;
     TYPE TT IS ARRAY (POSITIVE RANGE <>) OF INTEGER;
     X : TT (1 .. 3) := (0, 0, 0);

     GENERIC
          TYPE E IS (<>);
          WITH FUNCTION SUIV (X : E) RETURN E;
          WITH FUNCTION IMG (X : E) RETURN STRING;
     FUNCTION APPLIQUER (X : E) RETURN STRING;
     FUNCTION APPLIQUER (X : E) RETURN STRING IS
     BEGIN
          RETURN IMG (SUIV (X));
     END APPLIQUER;
     FUNCTION F1 IS NEW APPLIQUER (JOUR, JOUR'SUCC, JOUR'IMAGE);

     GENERIC
          TYPE T IS RANGE <>;
          P1 : T := T'FIRST;
          P2 : T := T'LAST;
          P3 : INTEGER := T'SIZE;
     PACKAGE DEFAUTS IS
          V1 : T := P1;
          V2 : T := P2;
     END DEFAUTS;

     GENERIC
          TYPE P (D : INT) IS PRIVATE;
     PACKAGE DISCR IS END DISCR;

     GENERIC
          TYPE FA IS ACCESS AR (2);
     PACKAGE ACCACC IS END ACCACC;

     GENERIC
          TYPE FT IS ARRAY (POSITIVE RANGE <>) OF INTEGER;
          OBJ : IN OUT FT;
     PACKAGE TABLEAU IS
          PROCEDURE METTRE;
     END TABLEAU;
     PACKAGE BODY TABLEAU IS
          PROCEDURE METTRE IS
          BEGIN
               OBJ := (7, 8, 9);
          END METTRE;
     END TABLEAU;

BEGIN
     TEST ("GENINST9", "RESTES DU LOT C : ATTRIBUTS ACTUELS, DEFAUTS, CONTROLES");
     IF F1 (MAR) /= "MER" THEN FAILED ("ATTRIBUT ACTUEL : " & F1 (MAR)); END IF;
     DECLARE
          TYPE PETIT IS RANGE -5 .. 7;
          PACKAGE D1 IS NEW DEFAUTS (PETIT);
     BEGIN
          IF D1.V1 /= -5 OR D1.V2 /= 7 THEN FAILED ("DEFAUTS T'FIRST, T'LAST"); END IF;
     END;
     FOR I IN 2 .. 4 LOOP
          DECLARE
               SUBTYPE INT1 IS INTEGER RANGE 1 .. I;
               TYPE REC1 (D : INT1) IS RECORD NULL; END RECORD;
          BEGIN
               DECLARE
                    PACKAGE N IS NEW DISCR (REC1);
               BEGIN
                    IF I /= 3 THEN FAILED ("DISCRIMINANTS : PAS D'EXCEPTION" & INTEGER'IMAGE (I)); END IF;
               END;
          EXCEPTION
               WHEN CONSTRAINT_ERROR =>
                    IF I = 3 THEN FAILED ("DISCRIMINANTS : EXCEPTION A TORT"); END IF;
          END;
     END LOOP;
     FOR I IN 1 .. 3 LOOP
          BEGIN
               DECLARE
                    TYPE AAR IS ACCESS AR (IDENT_INT (I));
                    PACKAGE N IS NEW ACCACC (AAR);
               BEGIN
                    IF I /= 2 THEN FAILED ("ACCES A ACCES : PAS D'EXCEPTION" & INTEGER'IMAGE (I)); END IF;
               END;
          EXCEPTION
               WHEN CONSTRAINT_ERROR =>
                    IF I = 2 THEN FAILED ("ACCES A ACCES : EXCEPTION A TORT"); END IF;
          END;
     END LOOP;
     DECLARE
          PACKAGE TB IS NEW TABLEAU (TT, X);
     BEGIN
          TB.METTRE;
          IF X /= (7, 8, 9) THEN FAILED ("OBJET FORMEL TABLEAU"); END IF;
     END;
     RESULT;
END GENINST9;
```


## `renom2.ada`

### Nouveau témoin renom2.ada

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
PROCEDURE RENOM2 IS
     -- LOT 67 : RENOMMAGES ET CONSTANTES.  L'OBJET RENOMMANT A LE SOUS-TYPE DE
     -- L'OBJET RENOMME (8.5), AUSSI POUR UN FORMEL IN OUT ; CONSTANTE NON
     -- STATIQUE D'UN PAQUETAGE LUE PAR NOM DEVELOPPE ; CONSTANTE ENUMEREE NON
     -- STATIQUE EN ACTUEL ; FORMEL IN OUT COMPOSITE (CHEMIN DU RENOMMAGE).
     SUBTYPE INT IS INTEGER RANGE -100 .. 100;
     TYPE JOUR IS (LUN, MAR, MER);
     J : INT := 5;
     XJ : INTEGER RENAMES J;
     DG : INT := 0;
     CH : STRING (1 .. 3) := "ABC";
     PACKAGE P IS
          C : CONSTANT INTEGER := IDENT_INT (42);
          E : CONSTANT JOUR := JOUR'VAL (IDENT_INT (2));
     END P;
     GENERIC
          G : IN OUT INTEGER;
     PROCEDURE GEN;
     PROCEDURE GEN IS
          XG : INTEGER RENAMES G;
     BEGIN
          XG := IDENT_INT (INTEGER'LAST);
          FAILED ("XG NON CONTROLE");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END GEN;
     PROCEDURE PG IS NEW GEN (DG);
     PROCEDURE VERIF (X : JOUR) IS
     BEGIN
          IF X /= MER THEN FAILED ("P.E EN ACTUEL"); END IF;
     END VERIF;
     GENERIC
          S : IN OUT STRING;
     PROCEDURE REMPLIR;
     PROCEDURE REMPLIR IS
     BEGIN
          S := "XYZ";
          IF S /= "XYZ" THEN FAILED ("S DANS L'INSTANCE"); END IF;
     END REMPLIR;
     PROCEDURE R IS NEW REMPLIR (CH);
BEGIN
     TEST ("RENOM2", "RENOMMAGES, CONSTANTES NON STATIQUES");
     BEGIN
          XJ := IDENT_INT (INTEGER'LAST);
          FAILED ("XJ NON CONTROLE");
     EXCEPTION
          WHEN CONSTRAINT_ERROR => NULL;
     END;
     IF J /= 5 THEN FAILED ("J ALTERE"); END IF;
     PG;
     IF P.C /= 42 THEN FAILED ("P.C"); END IF;
     VERIF (P.E);
     R;
     IF CH /= "XYZ" THEN FAILED ("CH"); END IF;
     RESULT;
END RENOM2;
```

