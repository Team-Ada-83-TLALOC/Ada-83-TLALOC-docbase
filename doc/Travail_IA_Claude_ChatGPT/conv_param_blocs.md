# Conversion de type en paramètre effectif out / in out (c64103a, c64103b, c95084a)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `src/expander/expander-expressions-conversions.adb`

### nouvelle procédure `CONVERTIR_SCALAIRE`, avant `CODE_CONVERSION` (texte déplacé)

**Ancre**

```ada
	---------------------------


```

**Bloc à insérer après l'ancre**

```ada
			------------------
  procedure		CONVERTIR_SCALAIRE	( SRC_BRUT, TARGET_TYPE :TREE )
  is			------------------
		--| Convertit la valeur scalaire au sommet de la pile, du type SRC_BRUT à la représentation de
		--| TARGET_TYPE (vue complète).  Sans contrôle de gamme : à la charge de l'appelant.
		--| Extrait de CODE_CONVERSION pour la recopie des actuels convertis (LRM 6.4.1).
    SRC_TYPE	: TREE		:= FULL_TYPE_VIEW( SRC_BRUT );

  begin
    case  TARGET_TYPE.TY  is
  when DN_INTEGER | DN_ENUMERATION =>
				--------------
				INTEGER_TARGET:
    begin
      if  SRC_TYPE.TY = DN_FLOAT  or else  SRC_TYPE.TY = DN_UNIVERSAL_REAL  then			-- Verifier si la source est flottante (conversion float -> entier) ;
												--| lot 94 : litteral reel non plie (copie d'instance, cc1227a)
        PUT_LINE( tab & "CVTFIR" );								-- double -> entier ARRONDI au plus proche (LRM 4.6(7) ; mi-chemin :
												--| pair, admis par 4.6(7)) ; CVTFI tronquait (c46012a..k)

      elsif  SRC_TYPE.TY = DN_FIXED  then

				------------
				FIXED_TO_INT:
        begin
	  declare
		SMALL_VAL : TREE		:= D( CD_IMPL_SMALL, SRC_TYPE );
		NUMER	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SMALL_VAL ) ) );
		DENOM	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, SMALL_VAL ) ) );
	  begin
		PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( NUMER ) );
		PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( DENOM ) );
		PUT_LINE( tab & "CVTXI" );
	  end;

        end		FIXED_TO_INT;
			------------
      end if;

    end	INTEGER_TARGET;
		--------------

  when DN_FLOAT =>										-- Cible FLOAT
			------------
			FLOAT_TARGET:
    begin
      if  SRC_TYPE.TY /= DN_FLOAT  and  SRC_TYPE.TY /= DN_UNIVERSAL_REAL  then				-- Si la source n'est pas deja flottante, convertir entier -> float

        if  SRC_TYPE.TY = DN_FIXED  then								-- Source FIXED
				--------------
				FIXED_TO_FLOAT:
	begin
					-------------------------
					FIXED_TO_FLOAT_USUAL:
		declare
		  SOURCE_SMALL	: TREE		:= D( CD_IMPL_SMALL, SRC_TYPE );
		  NUMER_SMALL	: LONG_INTEGER
				  := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SOURCE_SMALL ) ) );
		  DENOM_SMALL	: LONG_INTEGER
				  := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, SOURCE_SMALL ) ) );
		begin
		  PUT_LINE( tab & "CVTIF" );								-- La mantisse fixed est deja au sommet de la pile.

		  if  NUMER_SMALL /= 1  then
		    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, SOURCE_SMALL ) ) );
		    PUT_LINE( tab & "CVTIF" );
		    PUT_LINE( tab & "FMUL" );
		  end if;

		  if DENOM_SMALL /= 1 then
		    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, SOURCE_SMALL ) ) );
		    PUT_LINE( tab & "CVTIF" );
		    PUT_LINE( tab & "FDIV" );
		  end if;
		end	FIXED_TO_FLOAT_USUAL;
			--------------------
	end FIXED_TO_FLOAT;
		--------------


        else
	PUT( tab &	"CVTIF" );								-- conversion entier signe 64 -> double IEEE 754
	if  CODI.DEBUG  then
	  PUT( TAB50 & "; CODE_CONVERSION FLOAT TARGET FROM " & NODE_NAME'IMAGE( SRC_TYPE.TY ) );
	end if;
	NEW_LINE;
        end if;
      end if;
			-- float->float :	no-op, meme representation IEEE 754 double
    end	FLOAT_TARGET;
		------------

  when DN_FIXED =>										-- Cible FIXED
				------------
				FIXED_TARGET:
    declare
      SRC_TYPE	: TREE	:= SRC_BRUT;									-- la vue non percée, comme avant
      TARGET_SMALL	: TREE	:= D( CD_IMPL_SMALL, TARGET_TYPE );

    begin
        if  SRC_TYPE.TY = DN_INTEGER  or  SRC_TYPE.TY = DN_UNIVERSAL_INTEGER  then			-- INTEGER deja empile (lot 67 : FIX (3),
	PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, TARGET_SMALL ) ) );				-- litteral universel ; il restait non converti)
	PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, TARGET_SMALL ) ) );				-- NUMER
	PUT_LINE( tab & "CVTIX" );

        elsif  SRC_TYPE.TY = DN_FLOAT  or  SRC_TYPE.TY = DN_UNIVERSAL_REAL  then				-- LONG_FLOAT deja empile
				--------------------
				FLOAT_TO_FIXED_USUAL:
	declare
	  NUMER_SMALL : LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, TARGET_SMALL ) ) );
	  DENOM_SMALL : LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, TARGET_SMALL ) ) );

	begin
	  if  DENOM_SMALL /= 1  then
		PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, TARGET_SMALL ) ) );
		PUT_LINE( tab & "CVTIF" );
		PUT_LINE( tab & "FMUL" );
	  end if;

	  if  NUMER_SMALL /= 1  then
		PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, TARGET_SMALL ) ) );
		PUT_LINE( tab & "CVTIF" );
		PUT_LINE( tab & "FDIV" );
	  end if;

	  PUT_LINE( tab & "CVTFIR" );

        end	FLOAT_TO_FIXED_USUAL;
		--------------------

        elsif  SRC_TYPE.TY = DN_FIXED  and then  TARGET_TYPE /= SRC_TYPE  then
	declare										-- rX deja empile
	  use ENTIERS_EXACTS;
	  SS	: TREE		:= D( CD_IMPL_SMALL, SRC_TYPE );
	begin										--| lot 43 : termes exacts
	  FIXES.EMIT_FIXED_RESCALE( PRODUIT( FIXES.TERME_SMALL( SS, TRUE ), FIXES.TERME_SMALL( TARGET_SMALL, FALSE ) ),
			    PRODUIT( FIXES.TERME_SMALL( SS, FALSE ), FIXES.TERME_SMALL( TARGET_SMALL, TRUE ) ) );		-- identite si rationnels reduits egaux
	end;
        end if;
												-- A COMPLETER pour FIXED vers FIXED
    end	FIXED_TARGET;
		------------

    when others =>
      null;
    end case;

  end	CONVERTIR_SCALAIRE;
	------------------


```

### `CODE_CONVERSION` : les trois alternatives scalaires remplacées par un appel

**Ancre**

```ada

      if  TARGET_TYPE.TY in CLASS_TYPE_SPEC  then
        case  TARGET_TYPE.TY  is
```

**Bloc à remplacer**

```ada
        when DN_INTEGER | DN_ENUMERATION =>
				--------------
				INTEGER_TARGET:
	begin
	  if  SRC_TYPE.TY = DN_FLOAT  or else  SRC_TYPE.TY = DN_UNIVERSAL_REAL  then			-- Verifier si la source est flottante (conversion float -> entier) ;
												--| lot 94 : litteral reel non plie (copie d'instance, cc1227a)
	    PUT_LINE( tab & "CVTFIR" );								-- double -> entier ARRONDI au plus proche (LRM 4.6(7) ; mi-chemin :
												--| pair, admis par 4.6(7)) ; CVTFI tronquait (c46012a..k)

	  elsif  SRC_TYPE.TY = DN_FIXED  then

				------------
				FIXED_TO_INT:
	    begin
	        declare
		SMALL_VAL : TREE		:= D( CD_IMPL_SMALL, SRC_TYPE );
		NUMER	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SMALL_VAL ) ) );
		DENOM	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, SMALL_VAL ) ) );
	        begin
		PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( NUMER ) );
		PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( DENOM ) );
		PUT_LINE( tab & "CVTXI" );
	        end;

	    end		FIXED_TO_INT;
			------------
	  end if;

	end	INTEGER_TARGET;
		--------------

        when DN_FLOAT =>										-- Cible FLOAT
			------------
			FLOAT_TARGET:
	begin
	  if  SRC_TYPE.TY /= DN_FLOAT  and  SRC_TYPE.TY /= DN_UNIVERSAL_REAL  then				-- Si la source n'est pas deja flottante, convertir entier -> float

	    if  SRC_TYPE.TY = DN_FIXED  then								-- Source FIXED
				--------------
				FIXED_TO_FLOAT:
	      begin
					-------------------------
					FIXED_TO_FLOAT_USUAL:
		declare
		  SOURCE_SMALL	: TREE		:= D( CD_IMPL_SMALL, SRC_TYPE );
		  NUMER_SMALL	: LONG_INTEGER
				  := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SOURCE_SMALL ) ) );
		  DENOM_SMALL	: LONG_INTEGER
				  := LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, SOURCE_SMALL ) ) );
		begin
		  PUT_LINE( tab & "CVTIF" );								-- La mantisse fixed est deja au sommet de la pile.

		  if  NUMER_SMALL /= 1  then
		    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, SOURCE_SMALL ) ) );
		    PUT_LINE( tab & "CVTIF" );
		    PUT_LINE( tab & "FMUL" );
		  end if;

		  if DENOM_SMALL /= 1 then
		    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, SOURCE_SMALL ) ) );
		    PUT_LINE( tab & "CVTIF" );
		    PUT_LINE( tab & "FDIV" );
		  end if;
		end	FIXED_TO_FLOAT_USUAL;
			--------------------
	      end FIXED_TO_FLOAT;
		--------------


	    else
	      PUT( tab &	"CVTIF" );								-- conversion entier signe 64 -> double IEEE 754
	      if  CODI.DEBUG  then
	        PUT( TAB50 & "; CODE_CONVERSION FLOAT TARGET FROM " & NODE_NAME'IMAGE( SRC_TYPE.TY ) );
	      end if;
	      NEW_LINE;
	    end if;
	  end if;
			-- float->float :	no-op, meme representation IEEE 754 double
	end	FLOAT_TARGET;
		------------

        when DN_FIXED =>										-- Cible FIXED
				------------
				FIXED_TARGET:
	declare
	  SRC_TYPE	: TREE	:= D( SM_EXP_TYPE, SRC_EXP );
	  TARGET_SMALL	: TREE	:= D( CD_IMPL_SMALL, TARGET_TYPE );

	begin
	    if  SRC_TYPE.TY = DN_INTEGER  or  SRC_TYPE.TY = DN_UNIVERSAL_INTEGER  then			-- INTEGER deja empile (lot 67 : FIX (3),
	      PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, TARGET_SMALL ) ) );				-- litteral universel ; il restait non converti)
	      PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, TARGET_SMALL ) ) );				-- NUMER
	      PUT_LINE( tab & "CVTIX" );

	    elsif  SRC_TYPE.TY = DN_FLOAT  or  SRC_TYPE.TY = DN_UNIVERSAL_REAL  then				-- LONG_FLOAT deja empile
				--------------------
				FLOAT_TO_FIXED_USUAL:
	      declare
	        NUMER_SMALL : LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, TARGET_SMALL ) ) );
	        DENOM_SMALL : LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, TARGET_SMALL ) ) );

	      begin
	        if  DENOM_SMALL /= 1  then
		PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, TARGET_SMALL ) ) );
		PUT_LINE( tab & "CVTIF" );
		PUT_LINE( tab & "FMUL" );
	        end if;

	        if  NUMER_SMALL /= 1  then
		PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, TARGET_SMALL ) ) );
		PUT_LINE( tab & "CVTIF" );
		PUT_LINE( tab & "FDIV" );
	        end if;

	        PUT_LINE( tab & "CVTFIR" );

	    end	FLOAT_TO_FIXED_USUAL;
		--------------------

	    elsif  SRC_TYPE.TY = DN_FIXED  and then  TARGET_TYPE /= SRC_TYPE  then
	      declare										-- rX deja empile
	        use ENTIERS_EXACTS;
	        SS	: TREE		:= D( CD_IMPL_SMALL, SRC_TYPE );
	      begin										--| lot 43 : termes exacts
	        FIXES.EMIT_FIXED_RESCALE( PRODUIT( FIXES.TERME_SMALL( SS, TRUE ), FIXES.TERME_SMALL( TARGET_SMALL, FALSE ) ),
			    PRODUIT( FIXES.TERME_SMALL( SS, FALSE ), FIXES.TERME_SMALL( TARGET_SMALL, TRUE ) ) );		-- identite si rationnels reduits egaux
	      end;
	    end if;
												-- A COMPLETER pour FIXED vers FIXED
	end	FIXED_TARGET;
		------------
```

**Bloc à insérer à la place**

```ada
        when DN_INTEGER | DN_ENUMERATION | DN_FLOAT | DN_FIXED =>						--| sorti en procédure : sert aussi à la recopie
	  CONVERTIR_SCALAIRE( D( SM_EXP_TYPE, SRC_EXP ), TARGET_TYPE );					--| des actuels convertis (LRM 6.4.1)
```


## `src/expander/expander-expressions.adb`

### spécification du paquetage interne `CONVERSIONS`

**Ancre**

```ada
  is

    procedure CODE_CONVERSION		( CONVERSION :TREE );
```

**Bloc à insérer après l'ancre**

```ada
    procedure CONVERTIR_SCALAIRE		( SRC_BRUT, TARGET_TYPE :TREE );
```

### corps de `EXPRESSIONS` : relais `CONVERTIR_SCALAIRE`

**Ancre**

```ada
    CONVERSIONS.CONTROLE_CONVERSION_TABLEAU( SRC_EXP, SRC_TYPE, TARGET_TYPE, DOUBLET_GARANTI );
  end	CONTROLE_CONVERSION_TABLEAU;

```

**Bloc à insérer après l'ancre**

```ada
			------------------
  procedure		CONVERTIR_SCALAIRE	( SRC_BRUT, TARGET_TYPE :TREE )
  is			------------------
  begin
    CONVERSIONS.CONVERTIR_SCALAIRE( SRC_BRUT, TARGET_TYPE );
  end	CONVERTIR_SCALAIRE;

```


## `src/expander/expander-instructions.adb`

### `CODE_PROCEDURE_CALL` : recopie au retour : type `T_COPIE`

**Ancre**

```ada
    MAX_COPIES	:constant	:= 64;									--| LRM 6.2 : scalaires et acces out / in out PAR
    type T_COPIE	is record									--| COPIE, cote appelant (note conception_copie_
		  FRM, ACT	: TREE;								--| parametres) : l'appele recoit l'adresse d'une
```

**Bloc à insérer après l'ancre**

```ada
		  V_TYPE		: TREE;								--| actuel T (V) d'un autre type : type de V, sinon vide
```

### `INVERSE_RECURSE_ON_PARAMETERS` : copie avant l'appel : reconnaissance de `T (V)` : variable locale

**Ancre**

```ada
      ACT_PRM	: TREE;
      FRM_PRM_ID	: TREE;
      COPIE	: BOOLEAN	:= FALSE;							--| actuel passe par COPIE (cellule __CP<n>)
```

**Bloc à insérer après l'ancre**

```ada
      V_TYPE	: TREE	:= TREE_VOID;								--| T (V) scalaire d'un autre type : type de V
```

### `INVERSE_RECURSE_ON_PARAMETERS`

**Ancre**

```ada
	ACT_PRM := D( AS_EXP, ACT_PRM );
        end if;

```

**Bloc à insérer après l'ancre**

```ada
        if  FRM_PRM_ID.TY /= DN_IN_ID								--| LRM 6.4.1 : out / in out, T (V) entre
	and then  ACT_PRM.TY = DN_CONVERSION							--| types scalaires DIFFERENTS (entiers
	and then  D( SM_EXP_TYPE, D( AS_EXP, ACT_PRM ) ) /= TREE_VOID				--| distincts, entier / réel...) : V passe
	and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY in CLASS_SCALAR		--| par copie ; la valeur est convertie
	and then  CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, D( AS_EXP, ACT_PRM ) ) ).TY in CLASS_SCALAR	--| vers le formel avant l'appel (in out),
	and then  COPIE_PAR_VALEUR( FRM_PRM_ID, D( AS_EXP, ACT_PRM ) )				--| vers V au retour (c64103a, b, c95084a)
        then
	V_TYPE  := CODI.FULL_TYPE_VIEW( D( SM_EXP_TYPE, D( AS_EXP, ACT_PRM ) ) );
	ACT_PRM := D( AS_EXP, ACT_PRM );
        end if;

```

### `INVERSE_RECURSE_ON_PARAMETERS`

**Ancre**

```ada
	begin
	  COPIE := TRUE;
	  NB_COPIES := NB_COPIES + 1;
```

**Bloc à remplacer**

```ada
	  COPIES( NB_COPIES ) := ( FRM_PRM_ID, ACT_PRM, LBL );
	  PUT_LINE( "VAR " & CA & ", Q" );
	  PUT_LINE( "VAR " & CP & ", " & OPER_SIZ_CHAR( F_TYPE ) );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CA );					-- @actuel
	  PUT_LINE( tab & OPER_LOADI_STR( F_TYPE ) & tab & LVL_STR & ", " & CA & ", 0" );		-- valeur de l'actuel
	  if  FRM_PRM_ID.TY = DN_IN_OUT_ID  then
	    EXPRESSIONS.CODE_RANGE_CHECK( VUE_CONTROLE( F_TYPE ) );			-- avant l'appel : sous-type du formel
	  end if;
	  PUT_LINE( tab & 'S' & OPER_SIZ_CHAR( F_TYPE ) & tab & LVL_STR & ", " & CP );
```

**Bloc à insérer à la place**

```ada
	  COPIES( NB_COPIES ) := ( FRM_PRM_ID, ACT_PRM, V_TYPE, LBL );
	  PUT_LINE( "VAR " & CA & ", Q" );
	  PUT_LINE( "VAR " & CP & ", " & OPER_SIZ_CHAR( F_TYPE ) );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CA );					-- @actuel
	  if  V_TYPE = TREE_VOID  then
	    PUT_LINE( tab & OPER_LOADI_STR( F_TYPE ) & tab & LVL_STR & ", " & CA & ", 0" );		-- valeur de l'actuel
	    if  FRM_PRM_ID.TY = DN_IN_OUT_ID  then
	      EXPRESSIONS.CODE_RANGE_CHECK( VUE_CONTROLE( F_TYPE ) );			-- avant l'appel : sous-type du formel
	    end if;
	    PUT_LINE( tab & 'S' & OPER_SIZ_CHAR( F_TYPE ) & tab & LVL_STR & ", " & CP );

	  elsif  FRM_PRM_ID.TY = DN_IN_OUT_ID  then							--| T (V) : valeur de V convertie vers le formel.
	    PUT_LINE( tab & OPER_LOADI_STR( V_TYPE ) & tab & LVL_STR & ", " & CA & ", 0" );		--| En mode out, V n'est pas lu : sa valeur peut
	    EXPRESSIONS.CONVERTIR_SCALAIRE( V_TYPE, CODI.FULL_TYPE_VIEW( F_TYPE ) );			--| ne pas être convertible, et la cellule reste
	    EXPRESSIONS.CODE_RANGE_CHECK( VUE_CONTROLE( F_TYPE ) );					--| indéfinie (LRM 6.4.1)
	    PUT_LINE( tab & 'S' & OPER_SIZ_CHAR( F_TYPE ) & tab & LVL_STR & ", " & CP );
	  end if;
```

### `CODE_PROCEDURE_CALL`

**Ancre**

```ada
        F_TYPE	: TREE		:= D( SM_OBJ_TYPE, COPIES( K ).FRM );
      begin
        PUT_LINE( tab & OPER_LOAD_STR( F_TYPE ) & tab & LVL_STR & ", __CP" & LABEL_STR( COPIES( K ).LBL ) );
```

**Bloc à insérer après l'ancre**

```ada
        if  COPIES( K ).V_TYPE /= TREE_VOID  then								--| T (V) : conversion inverse vers le type de V,
          EXPRESSIONS.CONVERTIR_SCALAIRE( F_TYPE, COPIES( K ).V_TYPE );					--| puis contrôle contre le sous-type de V
          F_TYPE := COPIES( K ).V_TYPE;									--| et rangement à la taille de V
        end if;
```


## `src/expander/expander.adb`

### spécification de `EXPRESSIONS`

**Ancre**

```ada
					  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE );			--| LRM 4.3.2 : CONTEXT_TYPE contraint fournit les bornes
    procedure CONTROLE_CONVERSION_TABLEAU	( SRC_EXP, SRC_TYPE, TARGET_TYPE :TREE;
					  DOUBLET_GARANTI :BOOLEAN := FALSE );				--| LRM 4.6 ; lot 41 : return (LRM 5.8)
```

**Bloc à insérer après l'ancre**

```ada
    procedure CONVERTIR_SCALAIRE		( SRC_BRUT, TARGET_TYPE :TREE );				--| sommet de pile converti, sans contrôle (LRM 4.6)
```


## `tests_TLALOC/conv_param1.ada`

### fichier nouveau

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
-- conv_param1.ada : conversion de type en parametre effectif out / in out, types scalaires differents (LRM 6.4.1).
-- 1. entier <-> entier : valeur convertie a l'aller (in out), au retour ; V inchange si le retour leve
-- 2. CONSTRAINT_ERROR avant l'appel (in out, hors du sous-type du formel) ; mode out : V n'est pas lu
-- 3. entier <-> flottant, flottant <-> fixe, arrondis
-- 4. V composant indexe, selectionne, designe ; nom evalue une seule fois
-- 5. appel d'entree
with REPORT; use REPORT;
procedure CONV_PARAM1 is

  type PETIT is range 1 .. 10;
  type GRAND is range -2**40 .. 2**40;
  subtype GRAND_POS is GRAND range 0 .. 1000;
  type FIXE is delta 0.125 range -100.0 .. 100.0;
  type TAB is array (1 .. 3) of PETIT;
  type ART is record
    C : PETIT := 4;
  end record;
  type ACC is access PETIT;

  P	: PETIT := 2;
  I	: INTEGER := 0;
  F	: FLOAT := 0.0;
  X	: FIXE := 0.0;
  T	: TAB := (1, 2, 3);
  R	: ART;
  A	: ACC := new PETIT'(5);
  APPELS	: INTEGER := 0;
  APPELE	: BOOLEAN := FALSE;

  procedure PLUS (G : in out GRAND; N : GRAND) is
  begin
    APPELE := TRUE;
    G := G + N;
  end PLUS;

  procedure POS (G : in out GRAND_POS) is
  begin
    APPELE := TRUE;
    G := G + 1;
  end POS;

  procedure DONNE (G : out GRAND; N : GRAND) is
  begin
    G := N;
  end DONNE;

  procedure DOUBLE_F (V : in out FLOAT) is
  begin
    V := V * 2.0 + 0.75;
  end DOUBLE_F;

  procedure DONNE_F (V : out FLOAT; N : FLOAT) is
  begin
    V := N;
  end DONNE_F;

  function RANG return INTEGER is
  begin
    APPELS := APPELS + 1;
    return IDENT_INT (2);
  end RANG;

  task TACHE is
    entry E (G : in out GRAND; N : GRAND);
  end TACHE;

  task body TACHE is
  begin
    loop
      select
        accept E (G : in out GRAND; N : GRAND) do
          G := G + N;
        end E;
      or
        terminate;
      end select;
    end loop;
  end TACHE;

begin
  TEST ("CONV_PARAM1", "CONVERSION EN PARAMETRE EFFECTIF OUT / IN OUT");

  -- 1.
  PLUS (GRAND (P), 3);
  if P /= 5 then
    FAILED ("1 : IN OUT ENTIER");
  end if;
  DONNE (GRAND (P), 7);
  if P /= 7 then
    FAILED ("1 : OUT ENTIER");
  end if;
  begin
    PLUS (GRAND (P), 4);
    FAILED ("1 : PAS DE CONSTRAINT_ERROR AU RETOUR");
  exception
    when CONSTRAINT_ERROR =>
      if P /= 7 then
        FAILED ("1 : V MODIFIE");
      end if;
  end;

  -- 2.
  I := IDENT_INT (-1);
  APPELE := FALSE;
  begin
    POS (GRAND_POS (I));
    FAILED ("2 : PAS DE CONSTRAINT_ERROR AVANT L'APPEL");
  exception
    when CONSTRAINT_ERROR =>
      if APPELE then
        FAILED ("2 : APPEL FAIT");
      end if;
  end;
  I := IDENT_INT (5);
  POS (GRAND_POS (I));
  if I /= 6 then
    FAILED ("2 : SOUS-TYPE DU FORMEL");
  end if;
  F := 1.0E30;
  DONNE (GRAND (F), 12);
  if F /= 12.0 then
    FAILED ("2 : OUT, V NON CONVERTIBLE");
  end if;

  -- 3.
  I := 3;
  DOUBLE_F (FLOAT (I));
  if I /= 7 then
    FAILED ("3 : ENTIER <-> FLOTTANT" & INTEGER'IMAGE (I));
  end if;
  DONNE_F (FLOAT (I), 2.4);
  if I /= 2 then
    FAILED ("3 : ARRONDI" & INTEGER'IMAGE (I));
  end if;
  X := 1.5;
  DOUBLE_F (FLOAT (X));
  if X /= 3.75 then
    FAILED ("3 : FIXE <-> FLOTTANT");
  end if;
  F := 2.0;
  PLUS (GRAND (F), 5);
  if F /= 7.0 then
    FAILED ("3 : FLOTTANT <-> ENTIER");
  end if;
  begin
    DONNE_F (FLOAT (P), 11.0);
    FAILED ("3 : PAS DE CONSTRAINT_ERROR AU RETOUR");
  exception
    when CONSTRAINT_ERROR =>  null;
  end;

  -- 4.
  PLUS (GRAND (T (RANG)), 6);
  if T /= (1, 8, 3) or APPELS /= 1 then
    FAILED ("4 : INDEXE");
  end if;
  PLUS (GRAND (R.C), 5);
  if R.C /= 9 then
    FAILED ("4 : SELECTIONNE");
  end if;
  DONNE (GRAND (A.all), 10);
  if A.all /= 10 then
    FAILED ("4 : DESIGNE");
  end if;

  -- 5.
  P := 2;
  TACHE.E (GRAND (P), 3);
  if P /= 5 then
    FAILED ("5 : ENTREE");
  end if;
  begin
    TACHE.E (GRAND (P), 6);
    FAILED ("5 : PAS DE CONSTRAINT_ERROR AU RETOUR");
  exception
    when CONSTRAINT_ERROR =>
      if P /= 5 then
        FAILED ("5 : V MODIFIE");
      end if;
  end;

  RESULT;
end CONV_PARAM1;
```

