# Site DN_CONSTRAINED_ACCESS — sous-types d'accès contraints

À appliquer après `etape3_discriminants.patch`. Le patch `acces_contraints.patch` contient les mêmes changements.

## Ce que fait ce lot

**Représentation.** Un sous-type d'accès contraint (`ACC (3)`, `SUBTYPE ACC3 IS ACC (3)`, `TYPE T IS NEW PARENT (5 .. 7)`) a la représentation de son type de base : une adresse.
- `FULL_TYPE_VIEW` le ramène à sa base. C'était la cause des 53 « ERREUR CODE_VC_NAME, TYPE_SPEC.TY = DN_CONSTRAINED_ACCESS ».
- La nouvelle fonction `EST_ACCES` (DN_ACCESS ou DN_CONSTRAINED_ACCESS) remplace les 40 tests `.TY = DN_ACCESS` de l'expanseur, et les `case` reçoivent `| DN_CONSTRAINED_ACCESS`. La substitution est mécanique : elle ne change rien pour un type d'accès ordinaire.

**Contrôle de la contrainte (LRM 3.8, 4.6, 4.7, 5.2, 6.4.1).**
- `CODE_ACCESS_CONSTRAINT_CHECK` contrôle une valeur non nulle d'un sous-type d'accès dont le désigné est un record contraint : les discriminants de l'objet désigné doivent égaler ceux de la contrainte, sinon CONSTRAINT_ERROR.
- `CODE_RANGE_CHECK` l'appelle de lui-même. Ce contrôle couvre donc d'un coup : initialisation, affectation d'un objet, paramètre in, valeur de retour, conversion et expression qualifiée.
- Un désigné tableau contraint n'est pas contrôlé : les bornes ne sont pas dans l'objet au tas (voir plus bas).

**Corrections rencontrées en chemin.**
- *Formel in d'accès, `P.C`* : déréférencement faux, d'où un segfault, même pour un accès ordinaire. Le slot contient la valeur d'accès, pas l'@doublet d'un composite : on empile désormais l'@slot. Défaut antérieur.
- *`new R (3)` pour un record statique* : la taille était lue dans un `SIZ__` inexistant (niveau 0) et les discriminants n'étaient pas écrits. On alloue maintenant `.size` de la base, puis on écrit les discriminants de la contrainte, ou les défauts pour `new R`, contrôlés contre leur sous-type.
- *`new T'(expression)` hors agrégat et littéral* : c'était un TROU (55 tests). On traite maintenant :
  - un désigné scalaire ou accès, valeur contrôlée contre le sous-type qualifié ;
  - un record statique ou un tableau contraint, copie du bloc.
- *Conversion entre types d'accès* : identité, plus le contrôle de la cible. C'était un TROU.

## Validation

**Témoins.** Tous passent :
- `acc1` : sous-types d'accès contraints, les six chemins de contrôle ;
- `acc3` : allocateurs qualifiés non agrégats ;
- `discr1` à `discr9` et `dflt1` : non-régression.

**Campagne ACVC complète, comparée à l'étape 3.**
- PASSED : 521 → **547**, soit 26 gagnés : c38006a, c38108a–d, c41303c/e/f/g/i/k/u/v, c43003a, c43107a, c47009b, c48004f, c48005c, c48006a, c48007a/b, c52011b, c64104d, c64105b, c64107a, c85005f.
- **0 perdu**.
- TROU : 184 → 149.

**Autocompilation.** Point fixe : T2 (par T1m) = T3 (par T2), octet pour octet.

**Sur les 63 tests de départ.**
- 8 passent.
- Il ne reste que 4 mentions de DN_CONSTRAINED_ACCESS. Elles concernent l'appariement des génériques (cc3504b/c/f/g) : la contrainte du désigné de l'actuel doit égaler celle du formel.
- Les autres échouent plus loin, dans des familles distinctes (ci-dessous).

## Ce qui reste (familles distinctes, non traitées ici)

1. *Accès à tableau non contraint (`access STRING`, `NEW STRING'(...)`)*. C'est la plus grosse famille : 14 des 63, et les 17 TROU d'allocateur restants. La valeur d'accès est aujourd'hui une @données nue, sans bornes : `.all`, `'FIRST` et les contrôles n'ont rien à lire. Il faut des bornes dans l'objet au tas. C'est une décision de représentation, comme l'option B pour les records.
2. *Évaluation unique des contraintes et compatibilité à l'élaboration (LRM 3.3.2, 3.7.2)*.
   - `TYPE TEST IS ACCESS T_INT6 (7)` doit lever CONSTRAINT_ERROR à l'élaboration du type (c38107a, c37211d, c37216a).
   - c37214a vérifie que l'expression de contrainte n'est évaluée qu'une fois. Aujourd'hui les expressions de `SM_NORMALIZED_DSCRMT_S` sont réévaluées à chaque usage. Il faudrait ranger les valeurs dans l'espace du sous-type, comme `_S.FST`/`_S.LST` pour les scalaires. Même famille que les ~20 `CHAMPS_REGULIERS`.
3. *Retour des formels out / in out d'accès contraint* : contrôle à la recopie (c64104h/k/l).
4. *Appartenance `X IN ACC3`* (CODE_TYPE_MEMBERSHIP) : le même contrôle, rendu comme booléen.
5. *Défaut découvert* : `Z.ALL.A` avec `Z : access ACC` manque une indirection. Ce défaut est antérieur ; il est contourné dans le témoin `acc3`.

## Changements, fichier par fichier

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).

## `expander.adb`

### Spécification UTILS — EST_ACCES

**Ancre**

```ada
    procedure INC_LEVEL;
    procedure DEC_LEVEL;

    function  TYPE_SIZE		( TYPE_SPEC :TREE )			return NATURAL;
    function  TYPE_INFO_STR		( TYPE_SPEC :TREE )			return STRING;
    function  FULL_TYPE_VIEW		( T : TREE )			return TREE;
```

**Bloc à insérer après l'ancre**

```ada
    function  EST_ACCES		( T : TREE )			return BOOLEAN;			--| DN_ACCESS ou DN_CONSTRAINED_ACCESS (3.8)
```


## `expander-utils.adb`

### TYPE_SIZE

**Ancre**

```ada
			--^^^^^^^^^--
  function		  TYPE_SIZE		( TYPE_SPEC :TREE )		return NATURAL
  is			-------------

  begin
    case TYPE_SPEC.TY is
```

**Bloc à remplacer**

```ada
    when DN_ACCESS			=> return ADDR_SIZE;
```

**Bloc à insérer à la place**

```ada
    when DN_ACCESS | DN_CONSTRAINED_ACCESS			=> return ADDR_SIZE;
```

### FULL_TYPE_VIEW — sous-type d'accès contraint vers sa base ; nouvelle fonction EST_ACCES

**Ancre**

```ada
          return R;								-- ni completion ni parent : anomalie, bruyante en aval
        end if;

      elsif R.TY = DN_INCOMPLETE then
        R := D( XD_FULL_TYPE_SPEC, R );

```

**Bloc à remplacer**

```ada
      else
        return R;
      end if;
    end loop;

  end	FULL_TYPE_VIEW;
	--------------


```

**Bloc à insérer à la place**

```ada
      elsif R.TY = DN_CONSTRAINED_ACCESS then
			--| Sous-type d'acces contraint (LRM 3.8) : representation du
			--| type de base.  La contrainte ne sert qu'aux CONTROLES, lus sur
			--| la vue brute (CODE_RANGE_CHECK -> CODE_ACCESS_CONSTRAINT_CHECK).
        R := D( SM_BASE_TYPE, R );

      else
        return R;
      end if;
    end loop;

  end	FULL_TYPE_VIEW;
	--------------


			--^^^^^^^^^--
  function		  EST_ACCES		( T : TREE )	return BOOLEAN
  is			-----------
	-- Type d'acces, ou SOUS-TYPE d'acces contraint (meme representation :
	-- une adresse).  Les attributs de representation (CD_LEVEL, CD_IMPL_SIZE)
	-- vivent sur la base : passer par FULL_TYPE_VIEW pour les lire.
  begin
    return  T.TY = DN_ACCESS  or else  T.TY = DN_CONSTRAINED_ACCESS;
  end	EST_ACCES;
	---------


```

### CODE_DATA_TYPE_OF

**Ancre**

```ada
    elsif  EXP_OR_TYPE_SPEC.TY in CLASS_TYPE_SPEC  then
      declare
        TYPE_SPEC	: TREE	renames EXP_OR_TYPE_SPEC;

      begin
        case TYPE_SPEC.TY is
```

**Bloc à remplacer**

```ada
        when DN_ACCESS =>
```

**Bloc à insérer à la place**

```ada
        when DN_ACCESS | DN_CONSTRAINED_ACCESS =>
```

### OPER_SIZ_CHAR

**Ancre**

```ada


			--=============--
  function		  OPER_SIZ_CHAR		( DEFN :TREE )		return CHARACTER
  is			--=============--
  begin
```

**Bloc à remplacer**

```ada
    if  DEFN.TY = DN_FLOAT  or  DEFN.TY = DN_ACCESS  then return 'Q'; end if;
```

**Bloc à insérer à la place**

```ada
    if  DEFN.TY = DN_FLOAT  or  EST_ACCES( DEFN )  then return 'Q'; end if;
```

### EXP_TYPE_CHAR

**Ancre**

```ada
  is			-----------------

    EXP_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, EXP ) );

  begin
    -- Les flottants sont toujours en double IEEE 754 = 64 bits = qword
```

**Bloc à remplacer**

```ada
    if  EXP_TYPE.TY = DN_FLOAT  or  EXP_TYPE.TY = DN_ACCESS then return 'Q'; end if;
```

**Bloc à insérer à la place**

```ada
    if  EXP_TYPE.TY = DN_FLOAT  or  EST_ACCES( EXP_TYPE ) then return 'Q'; end if;
```

### LOAD_MEM

**Ancre**

```ada
	while  OBJ_TYPE.TY = DN_PRIVATE  or else  OBJ_TYPE.TY = DN_L_PRIVATE  loop
	  OBJ_TYPE := D( SM_TYPE_SPEC, OBJ_TYPE );
	end loop;

	PUT_LINE( tab & "LA " & IMAGE( CODI.GENERIC_BASE_LEVEL + 1 ) & "," & tab & "-GFP_ofs" );

```

**Bloc à remplacer**

```ada
	if  OBJ_TYPE.TY in CLASS_SCALAR  or else  OBJ_TYPE.TY = DN_ACCESS  then
	  PUT_LINE( tab & OPER_LOAD_STR( OBJ_TYPE ) & " ," & tab & "-" & DEFN_STR & "_ofs" );

	else
	  PUT_LINE( tab & "LVA ," & tab & "-" & DEFN_STR & "_ofs" );
	end if;
        end if;
        return;
      end;
    end if;

    if  DEFN.TY in CLASS_PARAM_NAME  then								-- in_id in_out_id out_id
      if  (DEFN.TY = DN_IN_ID) and (D( SM_OBJ_TYPE, DEFN ).TY in CLASS_SCALAR
			or else D( SM_OBJ_TYPE, DEFN ).TY = DN_ACCESS)	then

				-------------------
				SCALAR_IN_PARAMETER:
        begin
	PUT( tab & OPER_LOAD_STR( D( SM_OBJ_TYPE, DEFN ) ) & ' ' & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' );
	PUT( tab & '-' & PRINT_NAME( D( LX_SYMREP, DEFN ) ) );						-- ATTENTION signe offset de params opposé aux vars
	PUT_LINE( "_ofs" );										-- offset de parametre scalaire

        end		SCALAR_IN_PARAMETER;
			-------------------

      elsif  D( SM_OBJ_TYPE, DEFN ).TY in CLASS_SCALAR
	or else  D( SM_OBJ_TYPE, DEFN ).TY = DN_ACCESS  then						-- out/in_out SCALAIRE lu en expression :
```

**Bloc à insérer à la place**

```ada
	if  OBJ_TYPE.TY in CLASS_SCALAR  or else  EST_ACCES( OBJ_TYPE )  then
	  PUT_LINE( tab & OPER_LOAD_STR( OBJ_TYPE ) & " ," & tab & "-" & DEFN_STR & "_ofs" );

	else
	  PUT_LINE( tab & "LVA ," & tab & "-" & DEFN_STR & "_ofs" );
	end if;
        end if;
        return;
      end;
    end if;

    if  DEFN.TY in CLASS_PARAM_NAME  then								-- in_id in_out_id out_id
      if  (DEFN.TY = DN_IN_ID) and (D( SM_OBJ_TYPE, DEFN ).TY in CLASS_SCALAR
			or else EST_ACCES( D( SM_OBJ_TYPE, DEFN ) ))	then

				-------------------
				SCALAR_IN_PARAMETER:
        begin
	PUT( tab & OPER_LOAD_STR( D( SM_OBJ_TYPE, DEFN ) ) & ' ' & INTEGER'IMAGE( DI( CD_LEVEL, DEFN ) ) & ',' );
	PUT( tab & '-' & PRINT_NAME( D( LX_SYMREP, DEFN ) ) );						-- ATTENTION signe offset de params opposé aux vars
	PUT_LINE( "_ofs" );										-- offset de parametre scalaire

        end		SCALAR_IN_PARAMETER;
			-------------------

      elsif  D( SM_OBJ_TYPE, DEFN ).TY in CLASS_SCALAR
	or else  EST_ACCES( D( SM_OBJ_TYPE, DEFN ) )  then						-- out/in_out SCALAIRE lu en expression :
```

### LOAD_MEM

**Ancre**

```ada
				MANAGE_RENAMING:
	declare
	  OBJ_LEVEL	: LEVEL_NUM	:= DI( CD_LEVEL, DEFN );
	  OBJ_STR		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );
	begin

```

**Bloc à remplacer**

```ada
	  if  OBJ_TYPE.TY in CLASS_SCALAR  or else OBJ_TYPE.TY = DN_ACCESS  then
```

**Bloc à insérer à la place**

```ada
	  if  OBJ_TYPE.TY in CLASS_SCALAR  or else EST_ACCES( OBJ_TYPE )  then
```

### LOAD_MEM

**Ancre**

```ada
	  return;

	end		MANAGE_RENAMING;
			---------------
        end if;

```

**Bloc à remplacer**

```ada
        if  OBJ_TYPE.TY in CLASS_SCALAR  or else OBJ_TYPE.TY = DN_ACCESS  then
```

**Bloc à insérer à la place**

```ada
        if  OBJ_TYPE.TY in CLASS_SCALAR  or else EST_ACCES( OBJ_TYPE )  then
```

### EXIT_UNLINK_MNEMONIC

**Ancre**

```ada

    if  EST_RECORD_DYNAMIQUE( RESULT_TS )  then							-- option B, etape 3 : l'appele alloue le
      return "UNLINK";										-- resultat sur SA co-pile (contrat d'evasion)
    end if;

    if  RESULT_TS.TY in CLASS_SCALAR
```

**Bloc à remplacer**

```ada
    or else  RESULT_TS.TY = DN_ACCESS
```

**Bloc à insérer à la place**

```ada
    or else  EST_ACCES( RESULT_TS )
```


## `expander-declarations-types_decls.adb`

### TYPE_SIZE_BITS

**Ancre**

```ada
      is		--------------

        TS	: TREE		:= CODI.FULL_TYPE_VIEW( T );
        RAW	: INTEGER;

      begin
```

**Bloc à remplacer**

```ada
        if  TS.TY = DN_ACCESS  or else  TS.TY = DN_FLOAT  then
```

**Bloc à insérer à la place**

```ada
        if  CODI.EST_ACCES( TS )  or else  TS.TY = DN_FLOAT  then
```

### COMPUTE_INFO_OFFSETS

**Ancre**

```ada
      end if;

    end	COMPUTE_INFO_OFFSETS;
	--------------------

  begin
```

**Bloc à remplacer**

```ada
    if  COMP_TYPE.TY = DN_ACCESS  or else  COMP_TYPE.TY in CLASS_SCALAR  then
```

**Bloc à insérer à la place**

```ada
    if  CODI.EST_ACCES( COMP_TYPE )  or else  COMP_TYPE.TY in CLASS_SCALAR  then
```

### STATIC_TYPE_SIZE_BITS

**Ancre**

```ada
	--| levent, en RECENSEMENT ils rendent 0 (= chemin dynamique) apres
	--| comptage.
      if  TS = TREE_VOID  or else  TS = TREE_NIL  then
        return  0;											-- INTENTIONNEL : vue vide -> non statique
      end if;

```

**Bloc à remplacer**

```ada
      if  TS.TY = DN_ACCESS  then
```

**Bloc à insérer à la place**

```ada
      if  CODI.EST_ACCES( TS )  then
```


## `expander-declarations.adb`

### COMPILE_ACCESS_VAR

**Ancre**

```ada
		INIT_EXP		: TREE	:= D( SM_INIT_EXP, VAR_ID );
        begin
		if  INIT_EXP = TREE_VOID  then
		  PUT_LINE( tab & "LI" & tab & "0" );							-- null access
		else
		  EXPRESSIONS.CODE_EXP( INIT_EXP );
```

**Bloc à insérer après l'ancre**

```ada
		  EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, VAR_ID ) );				-- sous-type d'acces contraint (3.8)
```

### COMPILE_RECORD_VAR

**Ancre**

```ada
	OVERLAY_TGT	: TREE		:= OVERLAY_TARGET;						-- C8 : overlay statique-par-nom (equation fasmg)
	DO_OVERLAY	: BOOLEAN		:= OVERLAY_TGT /= TREE_VOID
		and then  INIT_EXP = TREE_VOID
		and then  TYPE_SPEC.TY = DN_RECORD
		and then  IS_EMPTY( LIST( D( SM_DISCRIMINANT_S, TYPE_SPEC ) ) )
		and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, OVERLAY_TGT ) ).TY  not in  CLASS_SCALAR		-- slot cible = data_ptr requis :
```

**Bloc à remplacer**

```ada
		and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, OVERLAY_TGT ) ).TY /= DN_ACCESS;			-- l'equation exige la meme sorte
```

**Bloc à insérer à la place**

```ada
		and then  not CODI.EST_ACCES( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, OVERLAY_TGT ) ) );			-- l'equation exige la meme sorte
```

### COMPILE_RECORD_VAR

**Ancre**

```ada
      case TYPE_SPEC.TY is
      when DN_ENUMERATION		=> TYPE_SYMREP := D( XD_SOURCE_NAME, TYPE_SPEC );
				   COMPILE_VC_NAME_ENUMERATION(	VC_NAME, TYPE_SPEC );
      when DN_INTEGER		=> COMPILE_VC_NAME_INTEGER(		VC_NAME );
      when DN_FIXED			=> COMPILE_VC_NAME_FIXED(		VC_NAME );
      when DN_FLOAT			=> COMPILE_VC_NAME_FLOAT(		VC_NAME );
```

**Bloc à remplacer**

```ada
      when DN_ACCESS		=> COMPILE_ACCESS_VAR(		VC_NAME, TYPE_SPEC );
```

**Bloc à insérer à la place**

```ada
      when DN_ACCESS | DN_CONSTRAINED_ACCESS		=> COMPILE_ACCESS_VAR(		VC_NAME, TYPE_SPEC );
```

### CODE_ACTUAL_OBJECT_VALUE

**Ancre**

```ada
	  FORMAL_NAME	: TREE;
		------------------------
	procedure CODE_ACTUAL_OBJECT_VALUE	( ACTUAL :TREE; FORMAL_TYPE :TREE )
	is	------------------------
	   ANON	:constant STRING	:= "STR_" & NEW_LABEL;
	begin
```

**Bloc à remplacer**

```ada
	  if  FORMAL_TYPE.TY in CLASS_SCALAR  or else  FORMAL_TYPE.TY = DN_ACCESS  then
```

**Bloc à insérer à la place**

```ada
	  if  FORMAL_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( FORMAL_TYPE )  then
```

### CODE_ACTUAL_OBJECT_VALUE

**Ancre**

```ada
	    POP( NAME_SEQ, FORMAL_NAME );

	    declare
	      FORMAL_STR	:constant STRING	:= ACTUALS_PREFIX & PRINT_NAME( D( LX_SYMREP, FORMAL_NAME ) );

	    begin
```

**Bloc à remplacer**

```ada
	      if  ACTUAL_TYPE.TY in CLASS_SCALAR  or else  ACTUAL_TYPE.TY = DN_ACCESS  then
```

**Bloc à insérer à la place**

```ada
	      if  ACTUAL_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( ACTUAL_TYPE )  then
```

### EMIT_TYPE_SIZE_BYTES

**Ancre**

```ada
	        PUT_LINE( TS & ".SIZ__" );

	        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	        PUT_LINE( tab & "DIV" );
	      end;

```

**Bloc à remplacer**

```ada
	    elsif TT.TY in CLASS_SCALAR or else TT.TY = DN_ACCESS then
```

**Bloc à insérer à la place**

```ada
	    elsif TT.TY in CLASS_SCALAR or else CODI.EST_ACCES( TT ) then
```

### IS_COMPOSITE

**Ancre**

```ada
	    PUT_LINE( tab & "LA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", -S_ofs" );
	    PUT_LINE( tab & "LA" );

	    PUT_LINE( tab & "BLKMOV" );

	elsif  IS_COMPOSITE( SRC_TYPE )
```

**Bloc à remplacer**

```ada
	and then (DST_TYPE.TY in CLASS_SCALAR or else DST_TYPE.TY = DN_ACCESS)
```

**Bloc à insérer à la place**

```ada
	and then (DST_TYPE.TY in CLASS_SCALAR or else CODI.EST_ACCES( DST_TYPE ))
```

### UN_COMPOSANT

**Ancre**

```ada
      IDX			: TREE;
      ELEM		: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, COMP_TYPE ) ) );
      ELEM_BITS		: INTEGER		:= CODI.STORAGE_UNIT;
    begin
      POP( IDX_S, IDX );									-- 1-dim (multi : TROU a la declaration)

```

**Bloc à remplacer**

```ada
      if  ELEM.TY = DN_ACCESS  or else  ELEM.TY = DN_FLOAT  then				-- convention octet (COMP_SIZE_BITS)
```

**Bloc à insérer à la place**

```ada
      if  CODI.EST_ACCES( ELEM )  or else  ELEM.TY = DN_FLOAT  then				-- convention octet (COMP_SIZE_BITS)
```


## `expander-expressions.adb`

### CODE_ALL

**Ancre**

```ada
    CODE_OBJECT_ADDRESS( ADA_ALL );

    while  DESIG_TYPE.TY = DN_PRIVATE  or else  DESIG_TYPE.TY = DN_L_PRIVATE  loop
      DESIG_TYPE := D( SM_TYPE_SPEC, DESIG_TYPE );
    end loop;

```

**Bloc à remplacer**

```ada
    if  DESIG_TYPE.TY in CLASS_SCALAR  or else DESIG_TYPE.TY = DN_ACCESS  then
```

**Bloc à insérer à la place**

```ada
    if  DESIG_TYPE.TY in CLASS_SCALAR  or else CODI.EST_ACCES( DESIG_TYPE )  then
```

### CODE_INDEXED

**Ancre**

```ada
        ACCESS_TYPE		: TREE	:= D( SM_EXP_TYPE, NAME );
      begin
        while ACCESS_TYPE.TY = DN_PRIVATE or else ACCESS_TYPE.TY = DN_L_PRIVATE loop
	ACCESS_TYPE := D( SM_TYPE_SPEC, ACCESS_TYPE );
        end loop;

```

**Bloc à remplacer**

```ada
        if  ACCESS_TYPE.TY = DN_ACCESS  then
```

**Bloc à insérer à la place**

```ada
        if  CODI.EST_ACCES( ACCESS_TYPE )  then
```

### COMP_SIZE_BITS

**Ancre**

```ada

		--------------
    function	COMP_SIZE_BITS	( T : TREE )	return INTEGER
    is		--------------
      E	: TREE	:= CODI.FULL_TYPE_VIEW( T );
    begin
```

**Bloc à remplacer**

```ada
      if  E.TY = DN_ACCESS  then
```

**Bloc à insérer à la place**

```ada
      if  CODI.EST_ACCES( E )  then
```

### PROCESS_DESIGNATOR

**Ancre**

```ada
        DESIGNATOR_DEFN	: TREE		:= D( SM_DEFN, DESIGNATOR );
        DESIGNATOR_LEVEL	: INTEGER;

      begin
        if  DESIGNATOR_DEFN.TY = DN_VARIABLE_ID  then

```

**Bloc à remplacer**

```ada
	if  ( D( SM_EXP_TYPE, DESIGNATOR ).TY in CLASS_SCALAR  or else  D( SM_EXP_TYPE, DESIGNATOR ).TY = DN_ACCESS )
```

**Bloc à insérer à la place**

```ada
	if  ( D( SM_EXP_TYPE, DESIGNATOR ).TY in CLASS_SCALAR  or else  CODI.EST_ACCES( D( SM_EXP_TYPE, DESIGNATOR ) ) )
```

### PROCESS_DESIGNATOR — P.C avec P formel in d'accès : @slot (LVA) au lieu de LA

**Ancre**

```ada
	  return;
	end if;

	if  NAME.TY = DN_USED_OBJECT_ID  then

	  if  D( SM_DEFN, NAME ).TY	in  CLASS_PARAM_NAME  then
```

**Bloc à remplacer**

```ada
	    PUT_LINE( tab & "LA " & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", "
		& '-' & PRINT_NAME( D(LX_SYMREP, NAME ) ) & "_ofs" );

	    if  ( D( SM_EXP_TYPE, DESIGNATOR ).TY in CLASS_SCALAR
			  or else D( SM_EXP_TYPE, DESIGNATOR ).TY = DN_ACCESS )
```

**Bloc à insérer à la place**

```ada
	    if  D( SM_DEFN, NAME ).TY = DN_IN_ID
	    and then  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, D( SM_DEFN, NAME ) ) ) )
	    then
			--| Formel in d'ACCES (P.C, dereference implicite) : le slot
			--| contient la valeur d'acces elle-meme, pas l'@doublet d'un
			--| composite -- empiler l'@slot, l'indirection [@+0] rend P.
	      PUT_LINE( tab & "LVA " & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", "
		& '-' & PRINT_NAME( D(LX_SYMREP, NAME ) ) & "_ofs" );
	    else
	      PUT_LINE( tab & "LA " & IMAGE( DI( CD_LEVEL, D( SM_DEFN, NAME ) ) ) & ", "
		& '-' & PRINT_NAME( D(LX_SYMREP, NAME ) ) & "_ofs" );
	    end if;

	    if  ( D( SM_EXP_TYPE, DESIGNATOR ).TY in CLASS_SCALAR
			  or else CODI.EST_ACCES( D( SM_EXP_TYPE, DESIGNATOR ) ) )
```

### PROCESS_DESIGNATOR

**Ancre**

```ada
	    PUT( tab & ", 0, " );
	    REGIONS_PATH( DESIGNATOR_DEFN );
	    PUT_LINE( DESIGNATOR_STR );

	  else
	    if	( D( SM_EXP_TYPE, DESIGNATOR ).TY in CLASS_SCALAR
```

**Bloc à remplacer**

```ada
			  or else D( SM_EXP_TYPE, DESIGNATOR ).TY = DN_ACCESS )
```

**Bloc à insérer à la place**

```ada
			  or else CODI.EST_ACCES( D( SM_EXP_TYPE, DESIGNATOR ) ) )
```

### PROCESS_DESIGNATOR

**Ancre**

```ada

	  end if;

	else
	    -- NAME est une expression composite resolue en adresse directe sur la pile
	  if  ( D( SM_EXP_TYPE, DESIGNATOR ).TY in CLASS_SCALAR
```

**Bloc à remplacer**

```ada
		   or else D( SM_EXP_TYPE, DESIGNATOR ).TY = DN_ACCESS )
```

**Bloc à insérer à la place**

```ada
		   or else CODI.EST_ACCES( D( SM_EXP_TYPE, DESIGNATOR ) ) )
```

### PROCESS_DESIGNATOR

**Ancre**

```ada

	end if;

        elsif  DESIGNATOR_DEFN.TY = DN_CONSTANT_ID  then
	if  IS_SOURCE  then
	  if  FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DESIGNATOR_DEFN ) ).TY in CLASS_SCALAR
```

**Bloc à remplacer**

```ada
	  or else  FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DESIGNATOR_DEFN ) ).TY = DN_ACCESS
```

**Bloc à insérer à la place**

```ada
	  or else  CODI.EST_ACCES( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DESIGNATOR_DEFN ) ) )
```

### PROCESS_DESIGNATOR

**Ancre**

```ada
    end loop;

    if  IS_SOURCE  then
      LOAD_MEM( DESIGNATOR_DEFN );

      if  not (OBJ_TYPE.TY in CLASS_SCALAR
```

**Bloc à remplacer**

```ada
               or else OBJ_TYPE.TY = DN_ACCESS)
      then
        -- LOAD_MEM(param composite) -> @doublet
        -- CODE_SELECTED composite   -> @data
        PUT_LINE( tab & "LA" );
      end if;

    else
      -- expanded name employé comme destination
      if  DESIGNATOR_DEFN.TY = DN_IN_ID  then
        TROU( "CODE_SELECTED destination parametre IN", DESIGNATOR_DEFN );

      elsif  OBJ_TYPE.TY in CLASS_SCALAR
        or else OBJ_TYPE.TY = DN_ACCESS
```

**Bloc à insérer à la place**

```ada
               or else CODI.EST_ACCES( OBJ_TYPE ))
      then
        -- LOAD_MEM(param composite) -> @doublet
        -- CODE_SELECTED composite   -> @data
        PUT_LINE( tab & "LA" );
      end if;

    else
      -- expanded name employé comme destination
      if  DESIGNATOR_DEFN.TY = DN_IN_ID  then
        TROU( "CODE_SELECTED destination parametre IN", DESIGNATOR_DEFN );

      elsif  OBJ_TYPE.TY in CLASS_SCALAR
        or else CODI.EST_ACCES( OBJ_TYPE )
```

### CODE_CONSTRAINED

**Ancre**

```ada
	  end;

        when DN_CONSTRAINED_ARRAY
	   | DN_INTEGER
	   | DN_FLOAT
	   | DN_ENUMERATION
```

**Bloc à remplacer**

```ada
	   | DN_ACCESS =>
```

**Bloc à insérer à la place**

```ada
	   | DN_ACCESS | DN_CONSTRAINED_ACCESS =>
```

### CODE_FIRST_LAST

**Ancre**

```ada
	PREFIX_TYPE : TREE := D( SM_EXP_TYPE, PREFIX_NAME );
        begin
	while  PREFIX_TYPE.TY = DN_PRIVATE  or else  PREFIX_TYPE.TY = DN_L_PRIVATE  loop
	  PREFIX_TYPE := D( SM_TYPE_SPEC, PREFIX_TYPE );
	end loop;

```

**Bloc à remplacer**

```ada
          if  PREFIX_TYPE.TY = DN_ACCESS  then
```

**Bloc à insérer à la place**

```ada
          if  CODI.EST_ACCES( PREFIX_TYPE )  then
```

### CODE_LENGTH

**Ancre**

```ada
        PTYPE : TREE := D( SM_EXP_TYPE, PREFIX_NAME );
      begin
        while  PTYPE.TY = DN_PRIVATE or else PTYPE.TY = DN_L_PRIVATE  loop
	PTYPE := D( SM_TYPE_SPEC, PTYPE );
        end loop;

```

**Bloc à remplacer**

```ada
        if  PTYPE.TY = DN_ACCESS  then
```

**Bloc à insérer à la place**

```ada
        if  CODI.EST_ACCES( PTYPE )  then
```

### CODE_QUALIFIED_ALLOCATOR — taille d'un désigné scalaire ou accès

**Ancre**

```ada
    end if;

    if  DESIG_TYPE.TY = DN_RECORD  then
      PUT( tab & "LI" & tab );
      REGIONS_PATH( DESIG_NAME );
      PUT_LINE( DESIG_STR & ".size" );
```

**Bloc à insérer après l'ancre**

```ada
    elsif  DESIG_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( DESIG_TYPE )  then
      PUT_LINE( tab & "LI" & tab & "8" );							-- scalaire ou acces : un mot au plus
```

### CODE_QUALIFIED_ALLOCATOR — new T'(expression) : scalaire, accès, record, tableau contraint

**Ancre**

```ada
        CODE_STRING_LITERAL( D( AS_EXP, QUALIFIED ), LIT_STR );
        PUT_LINE( tab & "LCA" & tab & LIT_STR & ".data_ptr" );
        PUT_LINE( tab & "LA" );
        PUT_LINE( tab & "BLKMOV" );
      end;

```

**Bloc à insérer après l'ancre**

```ada
    elsif  D( AS_EXP, QUALIFIED ).TY /= DN_VOID
      and then  ( DESIG_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( DESIG_TYPE ) )
    then
			--| new T'( expression ), T scalaire ou acces : valeur controlee
			--| contre le sous-type qualifie (4.7), rangee dans le bloc.
      PUT_LINE( tab & "DUP" );									-- @objet (reste : valeur d'acces)
      CODE_EXP( D( AS_EXP, QUALIFIED ) );
      CODE_RANGE_CHECK( D( SM_EXP_TYPE, QUALIFIED ) );
      PUT_LINE( tab & "S" & OPER_SIZ_CHAR( DESIG_TYPE ) );

    elsif  D( AS_EXP, QUALIFIED ).TY /= DN_VOID
      and then  ( DESIG_TYPE.TY = DN_RECORD  or else  DESIG_TYPE.TY = DN_CONSTRAINED_ARRAY )
    then
			--| new T'( objet ), T composite statique : copie du bloc.  Record :
			--| .size octets ; tableau contraint : SIZ du sous-type.  Sous-type
			--| record contraint : discriminants de la source controles (4.7).
      PUT_LINE( tab & "DUP" );									-- @DST
      if  DESIG_TYPE.TY = DN_RECORD  then
        PUT( tab & "LI" & tab );
        REGIONS_PATH( DESIG_NAME );
        PUT_LINE( DESIG_STR & ".size" );
      else
        PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
        REGIONS_PATH( DESIG_NAME );
        PUT_LINE( DESIG_STR & ".SIZ__" );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
      end if;
      CODE_COMPOSITE_DATA_ADDRESS( D( AS_EXP, QUALIFIED ) );					-- @SRC
      PUT_LINE( tab & "BLKMOV" );

```

### CODE_SUBTYPE_ALLOCATOR — record statique : discriminants (contrainte ou défauts)

**Ancre**

```ada
      else
        DECLARATIONS.CODE_OBJET_DYNAMIQUE( DESIG_TYPE, ( TREE_NIL, TREE_NIL ), SUR_LE_TAS => TRUE );
      end if;
      return;
    end if;

```

**Bloc à remplacer**

```ada
    if  DESIG_TYPE.TY = DN_RECORD  then
      PUT( tab & "LI" & tab );
      REGIONS_PATH( DESIG_NAME );
      PUT_LINE( DESIG_STR & ".size" );

    else
      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
      REGIONS_PATH( DESIG_NAME );
      PUT_LINE( DESIG_STR & ".SIZ__" );
      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
      PUT_LINE( tab & "DIV" );
    end if;
    PUT_LINE( tab & "HEAP_ALLOC" );
```

**Bloc à insérer à la place**

```ada
    if  DESIG_TYPE.TY = DN_RECORD  or else  DESIG_TYPE.TY = DN_CONSTRAINED_RECORD  then
			--| Record statique : bloc de .size (base), puis DISCRIMINANTS
			--| (LRM 4.8) : ceux de la contrainte (new R (3)), sinon les
			--| defauts (new R).  Les autres composants ne sont pas initialises
			--| (dette : valeurs par defaut des composants d'un objet alloue).
      declare
        BASE_REC	: TREE		:= DESIG_TYPE;
        EXP_S	: SEQ_TYPE	:= ( TREE_NIL, TREE_NIL );
        USE_NORM	: BOOLEAN		:= FALSE;
        EXP	: TREE;
        DECL_S	: SEQ_TYPE;
        DECL	: TREE;
        ID_S	: SEQ_TYPE;
        ID	: TREE;
      begin
        if  DESIG_TYPE.TY = DN_CONSTRAINED_RECORD  then
	BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, DESIG_TYPE ) );
	EXP_S    := LIST( D( SM_NORMALIZED_DSCRMT_S, DESIG_TYPE ) );
	USE_NORM := TRUE;
        end if;
        PUT( tab & "LI" & tab );
        REGIONS_PATH( D( XD_SOURCE_NAME, BASE_REC ) );
        PUT_LINE( TYPE_INFO_STR( BASE_REC ) & ".size" );
        PUT_LINE( tab & "HEAP_ALLOC" );							-- @objet (valeur d'acces)

        if  BASE_REC.TY = DN_RECORD  and then  not REPRESENTED_ITEMS.HAS_RECORD_REP( BASE_REC )  then
	DECL_S := LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
	while  not IS_EMPTY( DECL_S )  loop
	  POP( DECL_S, DECL );
	  ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  while  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
	    EXP := TREE_VOID;
	    if  USE_NORM  then
	      if  not IS_EMPTY( EXP_S )  then  POP( EXP_S, EXP );  end if;
	    else
	      EXP := D( SM_INIT_EXP, ID );
	    end if;
	    if  EXP /= TREE_VOID  and then  EXP /= TREE_NIL  then
	      PUT_LINE( tab & "DUP" );
	      PUT( tab & "LVA" & tab & ", " );						-- @objet + deplacement
	      REGIONS_PATH( ID );
	      PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
	      CODE_EXP( EXP );
	      CODE_RANGE_CHECK( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) );
	      PUT_LINE( tab & "S" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, ID ) ) );
	    end if;
	  end loop;
	end loop;
        end if;
      end;

    else
      PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DESIG_TYPE ) ) & ", " );
      REGIONS_PATH( DESIG_NAME );
      PUT_LINE( DESIG_STR & ".SIZ__" );
      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
      PUT_LINE( tab & "DIV" );
      PUT_LINE( tab & "HEAP_ALLOC" );
    end if;
```

### CODE_CONVERSION — conversion entre types d'accès

**Ancre**

```ada
			--| idl.adb) : derivation, identite sur l'@doublet.  DETTE au
			--| carnet (ETAT_PILIERS) : glissement de bornes + verification
			--| d'index LRM 4.6(11) NON EMIS -- non exerce par le corpus
			--| (conversion entre sous-types de MEME profil d'index).
	null;											--| INTENTIONNEL (cf. ci-dessus)

```

**Bloc à insérer après l'ancre**

```ada
        when DN_ACCESS | DN_CONSTRAINED_ACCESS =>
			--| LRM 4.6(13) : conversion entre types d'acces de MEME designe
			--| (derivation), identite sur la valeur.  La contrainte d'un
			--| sous-type d'acces cible est controlee par CODE_RANGE_CHECK aval.
	null;

```

### CODE_VC_ID

**Ancre**

```ada

      return;
    end if;

    case VC_TYPE.TY is

```

**Bloc à remplacer**

```ada
    when DN_INTEGER | DN_ACCESS | DN_ENUMERATION | DN_FLOAT | DN_FIXED
```

**Bloc à insérer à la place**

```ada
    when DN_INTEGER | DN_ACCESS | DN_CONSTRAINED_ACCESS | DN_ENUMERATION | DN_FLOAT | DN_FIXED
```

### CODE_RANGE_ATTRIBUTE_BOUND

**Ancre**

```ada
	PREFIX_DEFN	: TREE		:= D( SM_DEFN, RAW_PREFIX );
	ARRAY_LVL		: INTEGER		:= DI( CD_LEVEL, PREFIX_DEFN );
	PREFIX_TYPE	: TREE		:= D( SM_EXP_TYPE, RAW_PREFIX );
	PREFIX_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, PREFIX_DEFN ) );
        begin

```

**Bloc à remplacer**

```ada
	if  PREFIX_TYPE.TY = DN_ACCESS  then
```

**Bloc à insérer à la place**

```ada
	if  CODI.EST_ACCES( PREFIX_TYPE )  then
```

### CODE_ACCESS_CONSTRAINT_CHECK — nouvelle procédure, juste avant CODE_RANGE_CHECK

**Ancre**

```ada
    end if;

  end	CODE_DISCRETE_RANGE_BOUND;
	-------------------------


```

**Bloc à insérer après l'ancre**

```ada
			-----------------------------
  procedure		CODE_ACCESS_CONSTRAINT_CHECK	( TYPE_SPEC :TREE )
  is			-----------------------------
	-- LRM 3.8 / 4.8 : une valeur d'acces non nulle d'un sous-type d'acces
	-- CONTRAINT designe un objet qui satisfait la contrainte.  Valeur au
	-- SOMMET de pile, elle y RESTE.  Designe record contraint : discriminants
	-- de l'objet egaux a ceux de la contrainte, sinon CONSTRAINT_ERROR.
	-- Designe tableau contraint : bornes absentes de l'objet au tas (valeur
	-- d'acces = @donnees nue) -- pas de controle (consigne).
    DESIG	: TREE		:= FULL_TYPE_VIEW( D( SM_DESIG_TYPE, TYPE_SPEC ) );
    BASE_REC	: TREE;
  begin
    if  DESIG.TY /= DN_CONSTRAINED_RECORD  then
      return;
    end if;
    BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, DESIG ) );
    if  BASE_REC.TY /= DN_RECORD  or else  REPRESENTED_ITEMS.HAS_RECORD_REP( BASE_REC )  then
      return;
    end if;

    declare
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      ACC	:constant STRING	:= "__ACC" & NEW_LABEL;
      NUL	:constant STRING	:= LABEL_STR( NEW_LABEL );
      EXP_S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_DSCRMT_S, DESIG ) );
      EXP	: TREE;
      DECL_S	: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID	: TREE;
    begin
      PUT_LINE( "VAR " & ACC & ", Q" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "SA" & tab & LVL & ", " & ACC );
      PUT_LINE( tab & "LA" & tab & LVL & ", " & ACC );
      PUT_LINE( tab & "BF" & tab & NUL );							-- null : rien a controler
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
        while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
	POP( ID_S, ID );
	POP( EXP_S, EXP );
	PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", " & ACC & ", " );
	REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
	CODE_EXP( EXP );
	PUT_LINE( tab & "CNE" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end loop;
      end loop;
      PUT_LINE( NUL & ':' );
    end;

  end	CODE_ACCESS_CONSTRAINT_CHECK;
	-----------------------------


```

### CODE_RANGE_CHECK — aiguillage vers le contrôle d'accès contraint

**Ancre**

```ada
	-- Comparaisons CLT/CGT signees, coherentes par construction : fetch codi movsx des deux cotes.
  begin
    if  not CODI.CHECKS_ENABLED  then
      return;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  TYPE_SPEC.TY = DN_CONSTRAINED_ACCESS  then
      CODE_ACCESS_CONSTRAINT_CHECK( TYPE_SPEC );							-- LRM 3.8 : contrainte d'acces
      return;
    end if;

```


## `expander-instructions.adb`

### INVERSE_RECURSE_ON_PARAMETERS — EST_ACCES

**Ancre**

```ada
	        OBJ_TYPE	: TREE	:= D( SM_OBJ_TYPE, DEFN );
	      begin
	        if  OBJ_TYPE.TY = DN_PRIVATE  or  OBJ_TYPE.TY = DN_L_PRIVATE  then
		OBJ_TYPE := D( SM_TYPE_SPEC, OBJ_TYPE );
	        end if;

```

**Bloc à remplacer**

```ada
	        if  OBJ_TYPE.TY in CLASS_SCALAR  or else  OBJ_TYPE.TY = DN_ACCESS  then
```

**Bloc à insérer à la place**

```ada
	        if  OBJ_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( OBJ_TYPE )  then
```

### CODE_RETURN — contrôle du sous-type de retour aussi pour l'accès

**Ancre**

```ada
	end if;

	if  FULL_TYPE.TY = DN_UNIVERSAL_INTEGER  or  FULL_TYPE.TY = DN_UNIVERSAL_REAL  then
	  FULL_TYPE := CODI.FULL_TYPE_VIEW( RETURN_SUBTYPE );						-- LRM 83 : conversion implicite
	end if;

```

**Bloc à remplacer**

```ada
	if  FULL_TYPE.TY in CLASS_SCALAR  or else  FULL_TYPE.TY = DN_ACCESS  then
	  EXPRESSIONS.CODE_EXP( EXP );
	  if  FULL_TYPE.TY /= DN_ACCESS  then								-- E-D3 : gamme du SOUS-TYPE DE RETOUR --
	    EXPRESSIONS.CODE_RANGE_CHECK( RETURN_SUBTYPE );
	  end if;
```

**Bloc à insérer à la place**

```ada
	if  FULL_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( FULL_TYPE )  then
	  EXPRESSIONS.CODE_EXP( EXP );
	  EXPRESSIONS.CODE_RANGE_CHECK( RETURN_SUBTYPE );						-- E-D3 : gamme / contrainte d'acces du
												-- SOUS-TYPE DE RETOUR
```

### STORE_VAL

**Ancre**

```ada
      begin
        if  TYPE_SPEC.TY = DN_L_PRIVATE  or  TYPE_SPEC.TY = DN_PRIVATE  then
	TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
        end if;

        case  TYPE_SPEC.TY  is
```

**Bloc à remplacer**

```ada
        when  DN_ACCESS =>
```

**Bloc à insérer à la place**

```ada
        when  DN_ACCESS | DN_CONSTRAINED_ACCESS =>
```

### CODE_ASSIGN — objet d'accès : contrôle du sous-type de la destination

**Ancre**

```ada
	      return;
	    end if;
	  end	MANAGE_RENAMES;
		--------------
	end if;

```

**Bloc à remplacer**

```ada
	if  NAME_TYPE.TY = DN_ACCESS  then								-- OBJET ASSIGNE DE TYPE ACCES
	  EXPRESSIONS.CODE_EXP( SRC_EXP );
```

**Bloc à insérer à la place**

```ada
	if  CODI.EST_ACCES( NAME_TYPE )  then								-- OBJET ASSIGNE DE TYPE ACCES
	  EXPRESSIONS.CODE_EXP( SRC_EXP );
	  if  DEFN.TY in CLASS_VC_NAME  or else  DEFN.TY in CLASS_PARAM_NAME  then
	    EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, DEFN ) );					-- sous-type d'acces contraint (3.8)
	  end if;
```


## `expander-structures.adb`

### INVERSE_RECURSE

**Ancre**

```ada
	    GOBJ_TYPE	: TREE		:= D( SM_OBJ_TYPE, GOBJ_ID );
	  begin
	    while  GOBJ_TYPE.TY = DN_PRIVATE  or else  GOBJ_TYPE.TY = DN_L_PRIVATE  loop
	      GOBJ_TYPE := D( SM_TYPE_SPEC, GOBJ_TYPE );
	    end loop;

```

**Bloc à remplacer**

```ada
	    if  GOBJ_TYPE.TY in CLASS_SCALAR  or else  GOBJ_TYPE.TY = DN_ACCESS  then
```

**Bloc à insérer à la place**

```ada
	    if  GOBJ_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( GOBJ_TYPE )  then
```

