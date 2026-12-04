# Lot 82 : patrons des sous-types anonymes, nommés d'après leur porteur

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### CODE_TYPE_DECL (branche DN_CONSTRAINED_ACCESS)

**Ancre**

```ada
      declare
        TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
        DES	: TREE		:= D( SM_DESIG_TYPE, TYPE_SPEC );
      begin
        DI( CD_LEVEL,    TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
        DB( CD_COMPILED, TYPE_SPEC, TRUE );
```

**Bloc à remplacer**

```ada
        PUT_LINE( TYPE_STR & " = '" & TYPE_STR & "'" );
        PUT_LINE( "namespace " & TYPE_STR );
        PUT_LINE( "VAR use__info, Q" );								-- patron d'acces (comme
        PUT_LINE( "VAR SIZ__, D" );									-- CODE_ACCESS_DECL) : lu par
        PUT_LINE( tab & "LVA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", SIZ__" );				-- les actuels generiques
        PUT_LINE( tab & "SA"  & tab & IMAGE( CODI.CUR_LEVEL ) & ", use__info" );
        PUT_LINE( tab & "LI"  & tab & IMAGE( CODI.ADDR_SIZE * CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "SD"  & tab & IMAGE( CODI.CUR_LEVEL ) & ", SIZ__" );
        PUT_LINE( "VAR DESIG__u, Q" );
        PUT_LINE( tab & "LI" & tab & "0" );								-- designe anonyme : pas de patron
```

**Bloc à insérer à la place**

```ada
        if  SUFFIXE_PORTEUR( DES ) = "__desig"  then							--| lot 82 : ACCESS T (c), designe tableau
          DECLARATIONS.ELABORER_PATRON( TYPE_INFO_STR( DES ), DES );				--| ANONYME : _A__desig, elabore avec le
        end if;											--| type (LRM 3.8)
        PUT_LINE( TYPE_STR & " = '" & TYPE_STR & "'" );
        PUT_LINE( "namespace " & TYPE_STR );
        PUT_LINE( "VAR use__info, Q" );								-- patron d'acces (comme
        PUT_LINE( "VAR SIZ__, D" );									-- CODE_ACCESS_DECL) : lu par
        PUT_LINE( tab & "LVA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", SIZ__" );				-- les actuels generiques
        PUT_LINE( tab & "SA"  & tab & IMAGE( CODI.CUR_LEVEL ) & ", use__info" );
        PUT_LINE( tab & "LI"  & tab & IMAGE( CODI.ADDR_SIZE * CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "SD"  & tab & IMAGE( CODI.CUR_LEVEL ) & ", SIZ__" );
        PUT_LINE( "VAR DESIG__u, Q" );
        if  SUFFIXE_PORTEUR( DES ) = "__desig"  then							--| lot 82 : son patron
          PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & TYPE_INFO_STR( DES ) & ".use__info" );
        else
          PUT_LINE( tab & "LI" & tab & "0" );								-- designe anonyme : pas de patron
        end if;
```

### CODE_TYPE_DECL -> ANTICIPATE_PRIVATE_LEVEL

**Ancre**

```ada
      declare
        FULL_TYPE_SPEC	: TREE	:= D( SM_TYPE_SPEC, TYPE_SPEC );

      begin
        if  not (FULL_TYPE_SPEC.TY = DN_VOID)
	and then  not ( (FULL_TYPE_SPEC.TY = DN_PRIVATE)  or  (FULL_TYPE_SPEC.TY = DN_L_PRIVATE ))
```

**Bloc à remplacer**

```ada
	and then  not DB( CD_COMPILED, FULL_TYPE_SPEC )  then
```

**Bloc à insérer à la place**

```ada
	and then  ( ( D( CD_COMPILED, FULL_TYPE_SPEC ).PT = P						--| lot 82 : CD_COMPILED jamais pose
		    and then  D( CD_COMPILED, FULL_TYPE_SPEC ).TY = DN_VIRGIN )				--| (vue complete : sous-type d'acces
		  or else  not DB( CD_COMPILED, FULL_TYPE_SPEC ) )  then				--| contraint, c38002a) : pas compile
```

### CODE_UNCONSTRAINED_ARRAY_DECL

**Ancre**

```ada

  begin
    if  MARQUER  then										--| FALSE : sous-type sans contrainte, noeud
      DI( CD_LEVEL,	  TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );				--| PARTAGE avec le type de base
      DB( CD_COMPILED,  TYPE_SPEC, TRUE );
    end if;
```

**Bloc à insérer après l'ancre**

```ada
    if  SUFFIXE_PORTEUR( D( SM_COMP_TYPE, TYPE_SPEC ) ) = "__comp"  then				--| lot 82 : sous-type composant ANONYME
      DECLARATIONS.ELABORER_PATRON( TYPE_INFO_STR( D( SM_COMP_TYPE, TYPE_SPEC ) ),		--| (ARRAY (...) OF STRING (F .. 5)) :
				D( SM_COMP_TYPE, TYPE_SPEC ) );					--| _T__comp, elabore avec le type
    end if;
```

### PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC

**Ancre**

```ada
	      PUT( tab & "LI" & tab );
	      CODI.REGIONS_PATH( REC_NAME );
	      PUT_LINE( REC_STR & ".size*8" );							-- TAILLE SYMBOLIQUE (bits)
	    end;
	  end;

```

**Bloc à insérer après l'ancre**

```ada
	elsif  ELEMENT_SIZ = 0  and then  COMP_TYPE.TY = DN_CONSTRAINED_ARRAY
	  and then  not ( D( CD_LEVEL, COMP_TYPE ).PT = P  and then  D( CD_LEVEL, COMP_TYPE ).TY = DN_VIRGIN )
	then											--| lot 82 : composant tableau contraint a
	  IS_STATIC := FALSE;									--| bornes DYNAMIQUES (STRING (F .. 5)) : la
	  PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, COMP_TYPE ) ) & ", " );			--| taille de son patron (bits), et non 0
	  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, COMP_TYPE ) );
	  PUT_LINE( TYPE_INFO_STR( COMP_TYPE ) & ".SIZ__" );

```

### CODE_CONSTRAINED_ARRAY_DECL

**Ancre**

```ada

    TYPE_NAME		: TREE			:= D( AS_SOURCE_NAME, TYPE_DECL );
    TYPE_NAME_STR		:constant STRING		:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
    TYPE_SPEC		: TREE			:= D( SM_TYPE_SPEC, TYPE_NAME );

  begin
```

**Bloc à insérer après l'ancre**

```ada
    declare
      COMPOSANT	: TREE	:= D( SM_COMP_TYPE, D( SM_BASE_TYPE, TYPE_SPEC ) );
    begin
      if  SUFFIXE_PORTEUR( COMPOSANT ) = "__comp"  then						--| lot 82 : sous-type composant ANONYME
        DECLARATIONS.ELABORER_PATRON( TYPE_INFO_STR( COMPOSANT ), COMPOSANT );			--| _T__comp, avant le patron de T qui
      end if;											--| en lit la taille (_COMP_SIZ)
    end;
```


## `expander-declarations.adb`

### ELABORER_PATRON (nouvelle procédure, après CODE_TAILLE_MAX)

**Ancre**

```ada
      end;
    end loop;
  end	CODE_TAILLE_MAX;
	---------------


```

**Bloc à insérer après l'ancre**

```ada
			---------------
  procedure		ELABORER_PATRON		( NOM :STRING;  T :TREE )
  is			---------------
	--| Lot 82 (conception_lot82.md) : le patron d'un sous-type tableau contraint ANONYME est elabore
	--| une fois, au point ou la LRM elabore la contrainte : declaration du porteur (type d'acces :
	--| _A__desig, LRM 3.8 ; type tableau : _T__comp, LRM 3.6) ou evaluation d'un allocateur (4.8).
	--| PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC pose CD_LEVEL et ferme l'espace.
  begin
    PUT_LINE( NOM & " = '" & NOM & "'" );
    PUT_LINE( "namespace " & NOM );
    TYPES_DECLS.PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC( T );
  end	ELABORER_PATRON;
	---------------


```


## `expander-expressions-allocateurs.adb`

### CODE_SUBTYPE_ALLOCATOR

**Ancre**

```ada
	    DECLARATIONS.CODE_INIT_IMPLICITE( DESIG_TYPE, OBJ );
	  end;
	end if;
        end if;
      end;

```

**Bloc à insérer après l'ancre**

```ada
    elsif  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY
      and then  D( CD_LEVEL, DESIG_TYPE ).PT = P  and then  D( CD_LEVEL, DESIG_TYPE ).TY = DN_VIRGIN
    then
		--| Lot 82 (conception_lot82.md) : NEW T (c), sous-type ANONYME de l'allocateur, sans
		--| patron : elabore ici, a l'evaluation de l'allocateur (LRM 4.8), dans un patron local ;
		--| la taille de l'objet est la sienne (c38201a, c48009h).
      declare
        NOM	:constant STRING	:= "__ALC" & NEW_LABEL;
      begin
        DECLARATIONS.ELABORER_PATRON( NOM, DESIG_TYPE );
        PUT_LINE( tab & "LD" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & NOM & ".SIZ__" );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
        PUT_LINE( tab & "HEAP_ALLOC" );
        D( CD_LEVEL, DESIG_TYPE, TREE_VIRGIN );							--| a refaire a chaque codage du noeud
      end;

```


## `expander-expressions-attributs.adb`

### CODE_FIRST_LAST

**Ancre**

```ada
	  begin
	    DESIG_TYPE := CODI.VUE_COMPLETE( DESIG_TYPE );

	    if  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY or else DESIG_TYPE.TY = DN_ARRAY  then
	      declare
	        TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, DESIG_TYPE );
```

**Bloc à remplacer**

```ada
	        TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
```

**Bloc à insérer à la place**

```ada
	        TYPE_STR	:constant STRING	:= TYPE_INFO_STR( DESIG_TYPE );				--| lot 82 : regle unique (_A__desig)
```

### CODE_SIZE

**Ancre**

```ada
      begin
	TYPE_SPEC := FULL_TYPE_VIEW( TYPE_SPEC );							--| lot 81 : prive, incomplet, derive d'un prive
												--| hors paquetage (c34009a, cd1009v)
	PUT( tab & "LID" & tab );
	PUT( INTEGER'IMAGE( DI( CD_LEVEL, TYPE_SPEC ) ) & ", " );
	CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );				--| lot 62 : nom de la vue PLEINE --
```

**Bloc à remplacer**

```ada
	PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, TYPE_SPEC ) ) )		--| SUBTYPE C IS LP (prive) n'a pas de
		& ".use__info" );								--| patron _C (c34006g, c34005s)
```

**Bloc à insérer à la place**

```ada
	PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & ".use__info" );					--| SUBTYPE C IS LP (prive) n'a pas de
												--| patron _C (c34006g, c34005s) ; lot 82 :
												--| regle unique (_T__comp, _A__desig)
```

### CODE_ATTRIBUTE (aiguillage)

**Ancre**

```ada

    end	CODE_PREFIXE_TABLEAU_EVALUE;
	---------------------------

  begin
    if  PREFIX_NAME.TY = DN_FUNCTION_CALL
```

**Bloc à insérer après l'ancre**

```ada
      and then  CODI.EST_ACCES( CODI.VUE_COMPLETE( D( SM_EXP_TYPE, PREFIX_NAME ) ) )
      and then  PREFIXE_ACCES_TABLEAU( PREFIX_NAME ) = TREE_VOID
      and then  CODI.VUE_COMPLETE( D( SM_DESIG_TYPE, CODI.VUE_COMPLETE( D( SM_EXP_TYPE, PREFIX_NAME ) ) ) ).TY
		= DN_CONSTRAINED_ARRAY
      and then  ( CHN_ATTR = "FIRST"  or else  CHN_ATTR = "LAST"  or else  CHN_ATTR = "LENGTH" )
    then
	--| Lot 82 : F'FIRST, F rendant un acces a un tableau CONTRAINT (c38201a) : l'appel est evalue
	--| (RM83 4.1.4) puis jete ; les bornes sont celles du patron du designe (_A__desig, ou le type).
      declare
        DESIG	: TREE	:= CODI.VUE_COMPLETE( D( SM_DESIG_TYPE, CODI.VUE_COMPLETE( D( SM_EXP_TYPE, PREFIX_NAME ) ) ) );
        NIV	:constant STRING	:= IMAGE( DI( CD_LEVEL, DESIG ) );
        DIM_EXP	: TREE	:= D( AS_EXP, ATTRIBUTE );
        DIM	: INTEGER	:= 1;

        procedure	BORNE	( SUFFIXE :STRING )
        is
        begin
          PUT( tab & "LD" & tab & NIV & ", " );
          REGIONS_PATH( D( XD_SOURCE_NAME, DESIG ) );
          PUT_LINE( TYPE_INFO_STR( DESIG ) & SUFFIXE & IMAGE( DIM ) );
        end	BORNE;
      begin
        if  DIM_EXP /= TREE_VOID  then
          DIM := DI( SM_VALUE, DIM_EXP );
        end if;
        CODE_EXP( PREFIX_NAME );
        PUT_LINE( tab & "DROP" );
        if  CHN_ATTR = "FIRST"  then
          BORNE( "._FST_" );
        elsif  CHN_ATTR = "LAST"  then
          BORNE( "._LST_" );
        else
          BORNE( "._LST_" );
          BORNE( "._FST_" );
          PUT_LINE( tab & "SUB" );
          PUT_LINE( tab & "INC" );
          PUT_LINE( tab & "CLAMP0" );
        end if;
      end;
      return;
    end if;

    if  PREFIX_NAME.TY = DN_FUNCTION_CALL
```


## `expander-expressions-composites.adb`

### SORTE_INFO_COMPOSANT

**Ancre**

```ada
	    elsif  TYPE_NAME /= TREE_VOID
	      and then  ( TYPE_NAME.TY = DN_TYPE_ID  or else  TYPE_NAME.TY = DN_SUBTYPE_ID )
	      and then  FULL_TYPE_VIEW( D( SM_TYPE_SPEC, TYPE_NAME ) ) = T
	    then
	      return  PATRON_NOMME;

```

**Bloc à insérer après l'ancre**

```ada
	    elsif  SUFFIXE_PORTEUR( T )'LENGTH > 0							--| lot 82 : sous-type composant anonyme
	      and then  not ( D( CD_LEVEL, T ).PT = P  and then  D( CD_LEVEL, T ).TY = DN_VIRGIN )	--| porte (_T__comp, _A__desig) : son
	    then											--| patron, elabore une fois avec le type
	      return  PATRON_NOMME;

```

### CODE_INFO_COMPOSANT

**Ancre**

```ada
	  begin
	    case  SORTE  is

	    when  PATRON_NOMME  =>
	      PUT( tab & "LA  " & IMAGE( DI( CD_LEVEL, T ) ) & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, T ) );
```

**Bloc à remplacer**

```ada
	      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, T ) ) ) & ".use__info" );
```

**Bloc à insérer à la place**

```ada
	      PUT_LINE( TYPE_INFO_STR( T ) & ".use__info" );						--| lot 82 : regle unique
```


## `expander-expressions-controles.adb`

### CODE_RANGE_ATTRIBUTE_BOUND

**Ancre**

```ada
        else
	PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( CODI.DESC_FST( NUM_DIM, CODI.DESC_DIMS( D( SM_DEFN, D( AS_DESIGNATOR, RAW_PREFIX ) ) ) ) ) );
        end if;
        return;
      end if;

```

**Bloc à insérer après l'ancre**

```ada
      if  RAW_PREFIX.TY = DN_FUNCTION_CALL								--| lot 82 : F'RANGE, F rendant un acces a
        and then  CODI.EST_ACCES( CODI.VUE_COMPLETE( D( SM_EXP_TYPE, RAW_PREFIX ) ) )			--| un tableau CONTRAINT (c38201a) : appel
        and then  CODI.VUE_COMPLETE( D( SM_DESIG_TYPE, CODI.VUE_COMPLETE( D( SM_EXP_TYPE, RAW_PREFIX ) ) ) ).TY	--| evalue puis jete, bornes du patron
		= DN_CONSTRAINED_ARRAY									--| du designe
      then
        declare
	DESIG	: TREE	:= CODI.VUE_COMPLETE( D( SM_DESIG_TYPE, CODI.VUE_COMPLETE( D( SM_EXP_TYPE, RAW_PREFIX ) ) ) );
        begin
	CODE_EXP( RAW_PREFIX );
	PUT_LINE( tab & "DROP" );
	PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DESIG ) ) & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, DESIG ) );
	if  IS_LAST  then
	  PUT_LINE( TYPE_INFO_STR( DESIG ) & "._LST_" & IMAGE( NUM_DIM ) );
	else
	  PUT_LINE( TYPE_INFO_STR( DESIG ) & "._FST_" & IMAGE( NUM_DIM ) );
	end if;
        end;
        return;
      end if;

```


## `expander-utils.adb`

### TYPE_INFO_STR, puis SUFFIXE_PORTEUR (nouvelle fonction)

**Ancre**

```ada
	-- type ANONYME (XD_SOURCE_NAME = l'OBJET, espece CLASS_VC_NAME,
	-- cf n 80/95c) -> '_' & nom_de_l_objet & "__type", comme au site
	-- de declaration. Toute fabrication manuelle de ce nom est un
	-- bug en attente.
    SRC		: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
    NAME_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, SRC ) );
```

**Bloc à remplacer**

```ada
  begin
    if  SRC.TY in CLASS_VC_NAME  then
      return  NAME_STR & "__type";
    elsif  TYPE_SPEC.TY = DN_ENUMERATION							--| base ANONYME d'une enumeration derivee
      and then  SRC.TY = DN_TYPE_ID								--| contrainte (TYPE T IS NEW P RANGE A .. B) :
      and then  D( SM_TYPE_SPEC, SRC ) /= TYPE_SPEC					--| le nom T designe le sous-type, la base a
      and then  D( SM_BASE_TYPE, D( SM_TYPE_SPEC, SRC ) ) = TYPE_SPEC			--| son propre espace _T__base (table des
    then											--| litteraux) -- note conception_derives_
      return  NAME_STR & "__base";							--| contraints
    else
      return  NAME_STR;
    end if;

  end	TYPE_INFO_STR;
	-------------

```

**Bloc à insérer à la place**

```ada
    PORTEUR	:constant STRING	:= SUFFIXE_PORTEUR( TYPE_SPEC );				--| lot 82
  begin
    if  SRC.TY in CLASS_VC_NAME  then
      return  NAME_STR & "__type";
    elsif  PORTEUR'LENGTH > 0  then								--| lot 82 : sous-type anonyme nomme
      return  NAME_STR & PORTEUR;								--| d'apres son porteur (_A__desig, _T__comp)
    elsif  TYPE_SPEC.TY = DN_ENUMERATION							--| base ANONYME d'une enumeration derivee
      and then  SRC.TY = DN_TYPE_ID								--| contrainte (TYPE T IS NEW P RANGE A .. B) :
      and then  VUE_COMPLETE( D( SM_TYPE_SPEC, SRC ) ) /= TYPE_SPEC				--| le nom T designe le sous-type, la base a
      and then  D( SM_BASE_TYPE, VUE_COMPLETE( D( SM_TYPE_SPEC, SRC ) ) ) = TYPE_SPEC		--| son propre espace _T__base (table des
    then											--| litteraux) -- note conception_derives_
      return  NAME_STR & "__base";							--| contraints
    else
      return  NAME_STR;
    end if;

  end	TYPE_INFO_STR;
	-------------


			--^^^^^^^^^^^^^^^^--
  function		  SUFFIXE_PORTEUR		( T : TREE )	return STRING
  is			-------------------
	--| Lot 82 (conception_lot82.md) : un sous-type tableau ANONYME contraint, ecrit dans une definition
	--| de type, est nomme par le frontal d'apres son PORTEUR (XD_SOURCE_NAME = le type id, noeud neuf
	--| de la contrainte) : designe d'un type d'acces A -> "__desig" ; composant d'un type tableau T
	--| -> "__comp".  Le patron _A__desig / _T__comp est elabore a la declaration du porteur.  Tout
	--| autre noeud : "" (nom ordinaire).
    SRC		: TREE;
    S		: TREE;
  begin
    if  T.TY /= DN_CONSTRAINED_ARRAY  then
      return  "";
    end if;
    SRC := D( XD_SOURCE_NAME, T );
    if  SRC = TREE_VOID  or else  SRC.TY /= DN_TYPE_ID  or else  D( SM_TYPE_SPEC, SRC ) = T  then
      return  "";
    end if;
    S := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, SRC ) );
    if  ( S.TY = DN_ACCESS  or else  S.TY = DN_CONSTRAINED_ACCESS )  and then  D( SM_DESIG_TYPE, S ) = T  then
      return  "__desig";
    end if;
    if  S.TY = DN_CONSTRAINED_ARRAY  then
      S := D( SM_BASE_TYPE, S );
    end if;
    if  S.TY = DN_ARRAY  and then  D( SM_COMP_TYPE, S ) = T  then
      return  "__comp";
    end if;
    return  "";

  end	SUFFIXE_PORTEUR;
	---------------

```


## `expander.adb`

### spécification de CODI

**Ancre**

```ada
    function  TYPE_SIZE		( TYPE_SPEC :TREE )			return NATURAL;
    function  TYPE_INFO_STR		( TYPE_SPEC :TREE )			return STRING;
    function  FULL_TYPE_VIEW		( T : TREE )			return TREE;
    function  VUE_COMPLETE		( T : TREE )			return TREE;			--| lot 79 : prive (SM_TYPE_SPEC) et incomplet (XD_FULL_TYPE_SPEC)
    function  AGREGAT_NU		( E : TREE )			return TREE;			--| lot 80 : ((agregat)) -> agregat ; toute autre expression inchangee
    function  VALEUR_OU_VIDE		( E : TREE )			return TREE;			--| lot 81 : SM_VALUE si le noeud le porte, sinon TREE_VOID
```

**Bloc à insérer après l'ancre**

```ada
    function  SUFFIXE_PORTEUR		( T : TREE )			return STRING;			--| lot 82 : "__desig", "__comp" ou ""
```

### spécification de DECLARATIONS

**Ancre**

```ada
    procedure CODE_PACKAGE_SPEC	( PACKAGE_SPEC :TREE );
    procedure CODE_GENERIC_DECL	( GENERIC_DECL :TREE );
    procedure CODE_BORNE_SOUS_TYPE	( T :TREE; IS_LAST :BOOLEAN );						--| empile FIRST / LAST d'un sous-type discret
    procedure CODE_INIT_DESCRIPTEURS	( REC_TYPE :TREE; OBJ_LVL :LEVEL_NUM; OBJ_VAR :STRING;
				  BORNER :BOOLEAN := FALSE );		--| option B : descripteurs et __TAILLE de l'objet
												--| dont l'adresse est dans la variable OBJ_VAR
```

**Bloc à insérer après l'ancre**

```ada
    procedure ELABORER_PATRON		( NOM :STRING;  T :TREE );						--| lot 82 : patron NOM du sous-type tableau
												--| contraint T (anonyme), elabore ici
```


## `idl-sem_phase-def_walk.adb`

### GET_SUBSTRUCT (when DN_CONSTRAINED_ARRAY_DEF)

**Ancre**

```ada
	DISCRETE_RANGE_LIST : SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
	INDEX_LIST	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
	SCALAR_LIST	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
        begin
	COMP_TYPE := EVAL_SUBTYPE_INDICATION( SUBTYPE_INDICATION );
	RESOLVE_SUBTYPE_INDICATION( SUBTYPE_INDICATION, COMP_TYPE );
```

**Bloc à insérer après l'ancre**

```ada
				-- LOT 82 : SOUS-TYPE ANONYME CONTRAINT (TABLEAU), NOEUD NEUF DE LA CONTRAINTE :
				-- NOMME D'APRES SON PORTEUR, LE TYPE ID (PATRON _ID__comp / _ID__desig DE
				-- L'EXPANSEUR, COMME _X__type POUR UN OBJET) -- JAMAIS UN NOEUD PARTAGE (LOT 70)
	if  COMP_TYPE /= TREE_VOID  and then  COMP_TYPE.TY = DN_CONSTRAINED_ARRAY
	  and then  ID.TY = DN_TYPE_ID
	  and then  SUBTYPE_INDICATION.TY = DN_SUBTYPE_INDICATION
	  and then  D( AS_CONSTRAINT, SUBTYPE_INDICATION ) /= TREE_VOID
	then
	  D( XD_SOURCE_NAME, COMP_TYPE, ID );
	end if;
```

### GET_SUBSTRUCT (when DN_UNCONSTRAINED_ARRAY_DEF)

**Ancre**

```ada
	ERROR_SEEN : Boolean := False;
        begin

				-- EVALUATE COMPONENT TYPE
	COMP_TYPE := EVAL_SUBTYPE_INDICATION (SUBTYPE_INDICATION);
	RESOLVE_SUBTYPE_INDICATION( SUBTYPE_INDICATION, COMP_TYPE );
```

**Bloc à insérer après l'ancre**

```ada
				-- LOT 82 : SOUS-TYPE ANONYME CONTRAINT (TABLEAU), NOEUD NEUF DE LA CONTRAINTE :
				-- NOMME D'APRES SON PORTEUR, LE TYPE ID (PATRON _ID__comp / _ID__desig DE
				-- L'EXPANSEUR, COMME _X__type POUR UN OBJET) -- JAMAIS UN NOEUD PARTAGE (LOT 70)
	if  COMP_TYPE /= TREE_VOID  and then  COMP_TYPE.TY = DN_CONSTRAINED_ARRAY
	  and then  ID.TY = DN_TYPE_ID
	  and then  SUBTYPE_INDICATION.TY = DN_SUBTYPE_INDICATION
	  and then  D( AS_CONSTRAINT, SUBTYPE_INDICATION ) /= TREE_VOID
	then
	  D( XD_SOURCE_NAME, COMP_TYPE, ID );
	end if;
```

### GET_SUBSTRUCT (when DN_ACCESS_DEF)

**Ancre**

```ada

	DESIG_TYPE : TREE;
        begin
				-- EVALUATE THE DESIGNATED TYPE
	DESIG_TYPE := EVAL_SUBTYPE_INDICATION (SUBTYPE_INDICATION);
	RESOLVE_SUBTYPE_INDICATION (SUBTYPE_INDICATION, DESIG_TYPE);
```

**Bloc à insérer après l'ancre**

```ada
				-- LOT 82 : SOUS-TYPE ANONYME CONTRAINT (TABLEAU), NOEUD NEUF DE LA CONTRAINTE :
				-- NOMME D'APRES SON PORTEUR, LE TYPE ID (PATRON _ID__comp / _ID__desig DE
				-- L'EXPANSEUR, COMME _X__type POUR UN OBJET) -- JAMAIS UN NOEUD PARTAGE (LOT 70)
	if  DESIG_TYPE /= TREE_VOID  and then  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY
	  and then  ID.TY = DN_TYPE_ID
	  and then  SUBTYPE_INDICATION.TY = DN_SUBTYPE_INDICATION
	  and then  D( AS_CONSTRAINT, SUBTYPE_INDICATION ) /= TREE_VOID
	then
	  D( XD_SOURCE_NAME, DESIG_TYPE, ID );
	end if;
```

