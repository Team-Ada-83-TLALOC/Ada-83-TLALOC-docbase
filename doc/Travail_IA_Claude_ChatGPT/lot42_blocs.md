# Lot 42 — Fixes : valeurs statiques exactes (LRM 4.6, 4.9, 4.10)

Six fichiers changent : quatre dans l'expanseur et deux dans le frontal.
- Expanseur : `src/expander/expander.adb`, `expander-utils.adb`, `expander-expressions.adb` et
  `expander-declarations-types_decls.adb`.
- Frontal : `src/sem_phase/idl-sem_phase-expreso.adb` et `idl-sem_phase-eval_num.adb`, deux retouches d'une à trois
  lignes chacune.

Le patch `lot42.patch` s'applique sur l'état du lot 41 (`patch -p1`). Le runtime ne change pas. Note de conception :
`claude/conception_fixes_statiques_mul_div.md`, lot 42. Nouveaux témoins : `fxstat1` et `entex1`.

## Ce qui change

1. **Arithmétique exacte dans l'expanseur.** Le paquetage `ENTIERS_EXACTS` est ajouté dans `UTILS`.
   - Il traite des entiers relatifs jusqu'à 160 chiffres décimaux, en base 10 000.
   - Opérations : lecture de `PRINT_NUM`, image, produit, quotient et reste tronqués, PGCD, test « tient en 64 bits ».
   - Il est essayé contre les entiers de Python sur 3 000 cas (version gnat), et sur 150 cas compilé par TLALOC
     (`entex1`).
2. **`CODE_STATIC_FIXED_VALUE` calcule la représentation à la compilation.**
   - Formule : `rep = trunc( Nv·Ds / (Dv·Ns) )`, émise en `LI rep`. Plus de `CVTIX` ni de produit `Dv·Ns` en
     `LONG_INTEGER`.
   - Si `rep` sort de 64 bits, c'est-à-dire du type de base, CONSTRAINT_ERROR est levée à l'exécution (LRM 4.6).
   - Exception pour les bornes d'un type fixe (`BORNE_DE_TYPE`) : une borne égale à 2⁶³·small, comme
     `RANGE -1.0 .. 1.0` avec `DELTA SYSTEM.FINE_DELTA`, devient le dernier nombre modèle (LRM 3.5.9).
3. **La valeur exacte du frontal (LRM 4.9) est employée partout où un réel statique devient un fixe :**
   - littéral ;
   - conversion explicite `FX (DEL1 * (N + 1))`. C'est la cause principale des échecs de c4553x : l'expression était
     calculée en flottant, de travers, et donnait 0.
   - opérateur prédéfini typé fixe (`D * 128`) ;
   - nombre nommé dans un contexte fixe (`X : FX := D;`), qui recevait jusqu'ici les bits d'un flottant. Pour ce cas,
     le frontal range désormais le type du contexte dans `SM_EXP_TYPE`, comme pour un littéral, **seulement si ce
     type est un fixe**.
   - La fonction `VALEUR_FIXE_STATIQUE` regroupe les gardes : fixe non formel, nœud portant `SM_VALUE`, valeur réelle.
4. **Small de 2⁻⁶³.** `NUMER` et `DENOM` du bloc info émettent 2⁶³ sous son motif de 64 bits (`EMIT_TERME_SMALL`).
   Ces champs ne sont lus que par les génériques.
5. **Frontal : souligné dans l'exposant d'un littéral** (`8#3.4#E0_1`, LRM 2.4.1). Il était lu comme un chiffre, ce
   qui donnait un exposant de 471.

## Résultats

- T1m : 903 → **922** (+19), 0 perdu.
  - Gagnés : c24202a, c24202c, c45531b/f/j/n/o/p, c45532a à h, k, l, c45652a.
  - c45532o/p et c45534a ne plantent plus à la compilation et atteignent le lot 43 ou la question [Q4].
- T2 : 906 → **922** (+16).
  - Mêmes gains que T1m, sauf c45531o/p, que T2 passait déjà.
  - **Un PASSED perdu, c45532o.** T2 ne le passait que par l'artefact connu depuis le lot 19 : TARGET_CODE compilé
    par TLALOC enroulait en silence un littéral de plus de 64 bits que la version gnat refusait (CODE_KO sur T1m).
  - Au lot 42, T1m et T2 l'échouent tous deux de la même façon, sur `*` : c'est le défaut que le lot 43 corrige. Au
    lot 43, il passe sur T1m comme sur T2.
- Les 77 témoins passent avec T1 et avec T2 (`fxstat1` et `entex1` compris ; `fxstat1` fait planter le compilateur
  du lot 41).
- Point fixe T2 = T3 : 8 969 392 octets (+37 896, dont `ENTIERS_EXACTS`).

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### EMIT_FIXED_TYPE_INFO — nouveau : EMIT_TERME_SMALL

**Ancre**

```ada
    FIXED_RANGE	: TREE		:= D( SM_RANGE, TYPE_SPEC );		-- contrainte pliee du subtype_indication
    EXP_FST	: TREE		:= D( AS_EXP1, FIXED_RANGE );
    EXP_LST	: TREE		:= D( AS_EXP2, FIXED_RANGE );
```

**Bloc à insérer après l'ancre**

```ada
			----------------
    procedure		EMIT_TERME_SMALL	( S :STRING )
    is			----------------
	--| Lot 42 : numerateur ou denominateur du small. 2**63 (small 2**-63, SYSTEM.FINE_DELTA)
	--| ne tient pas en LI signe : on emet son motif de 64 bits, -2**63. Seuls les generiques
	--| (FIXED_USE_INFO) lisent ces champs, et ne savent pas encore traiter ce cas.
      use ENTIERS_EXACTS;
      V		: ENTIER_EXACT	:= LIRE( S );
    begin
      if  TIENT_64( V )  then
        PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( V ) );
      elsif  EGAL( V, OPPOSE( EXACT( LONG_INTEGER'FIRST ) ) )  then
        PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( EXACT( LONG_INTEGER'FIRST ) ) );		--| 2**63 : motif non signe
      else
        TROU( "EMIT_FIXED_TYPE_INFO : terme de small au-dela de 2**63 (" & S & ")" );
      end if;
    end	EMIT_TERME_SMALL;
	----------------

```

### EMIT_FIXED_TYPE_INFO : bornes (BORNE_DE_TYPE) et termes du small

**Ancre**

```ada

    PUT_LINE( "VAR FST, " & SIZE_CHAR );
    PUT_LINE( "VAR LST, " & SIZE_CHAR );
```

**Bloc à remplacer**

```ada
    EXPRESSIONS.CODE_STATIC_FIXED_VALUE( D( SM_VALUE, EXP_FST ), TYPE_SPEC );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );
    EXPRESSIONS.CODE_STATIC_FIXED_VALUE( D( SM_VALUE, EXP_LST ), TYPE_SPEC );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );

    PUT_LINE( "VAR NUMER, Q" );
    PUT_LINE( "VAR DENOM, Q" );
    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, SMALL_VAL ) ) );
    PUT_LINE( tab & "SQ" & tab & LVL_STR & ", NUMER" );
    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, SMALL_VAL ) ) );
    PUT_LINE( tab & "SQ" & tab & LVL_STR & ", DENOM" );

    PUT_LINE( "end namespace" );
```

**Bloc à insérer à la place**

```ada
    EXPRESSIONS.CODE_STATIC_FIXED_VALUE( D( SM_VALUE, EXP_FST ), TYPE_SPEC, BORNE_DE_TYPE => TRUE );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );
    EXPRESSIONS.CODE_STATIC_FIXED_VALUE( D( SM_VALUE, EXP_LST ), TYPE_SPEC, BORNE_DE_TYPE => TRUE );
    PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );

    PUT_LINE( "VAR NUMER, Q" );
    PUT_LINE( "VAR DENOM, Q" );
    EMIT_TERME_SMALL( PRINT_NUM( D( XD_NUMER, SMALL_VAL ) ) );
    PUT_LINE( tab & "SQ" & tab & LVL_STR & ", NUMER" );
    EMIT_TERME_SMALL( PRINT_NUM( D( XD_DENOM, SMALL_VAL ) ) );
    PUT_LINE( tab & "SQ" & tab & LVL_STR & ", DENOM" );

    PUT_LINE( "end namespace" );
```


## `expander-expressions.adb`

### CODE_USED_OBJECT_ID : nombre nommé en contexte fixe

**Ancre**

```ada
      end if;

    when DN_NUMBER_ID			=>
```

**Bloc à remplacer**

```ada
	CODE_EXP( D( SM_INIT_EXP, DEFN ) );
```

**Bloc à insérer à la place**

```ada
      if  VALEUR_FIXE_STATIQUE( USED_OBJECT_ID, D( SM_EXP_TYPE, USED_OBJECT_ID ) ) /= TREE_VOID  then	--| lot 42 : nombre nomme reel en contexte
        CODE_STATIC_FIXED_VALUE( VALEUR_FIXE_STATIQUE( USED_OBJECT_ID, D( SM_EXP_TYPE, USED_OBJECT_ID ) ),	--| fixe (SM_EXP_TYPE = type du contexte,
			   FULL_TYPE_VIEW( D( SM_EXP_TYPE, USED_OBJECT_ID ) ) );			--| pose par RESOLVE_EXP comme pour un
      else											--| litteral)
	CODE_EXP( D( SM_INIT_EXP, DEFN ) );
      end if;
```

### Nouvelle fonction VALEUR_FIXE_STATIQUE ; CODE_STATIC_FIXED_VALUE réécrit (calcul exact)

**Ancre**

```ada
  end	CODE_ATTRIBUTE;
	--------------


```

**Bloc à remplacer**

```ada
			-----------------------
  procedure		CODE_STATIC_FIXED_VALUE	( VALUE, FIXED_TYPE :TREE )
  is			-----------------------

    SMALL		: TREE		:= D( CD_IMPL_SMALL, FIXED_TYPE );
    NUMER_SMALL	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, SMALL ) ) );
    DENOM_VALUE	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, VALUE ) ) );

  begin
	-- repr = Nv.Ds / (Dv.Ns) -- FORMULE UNIQUE du pilier fixed (note v1.1 §1).
	-- CVTIX recoit I.D.N et calcule I*D/N en 128 bits intermediaires ;
	-- le produit Dv.Ns est fait statiquement ici. Fossile F-1 : l'ancien
	-- bail Ns /= 1 rendait la main a un appelant emetteur de SQ -> store
	-- depuis une pile jamais alimentee (_T34.FST/LST corrompus).
    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, VALUE ) ) );			-- I = Nv
    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, SMALL ) ) );			-- D = Ds
    PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE( DENOM_VALUE * NUMER_SMALL ) );	-- N = Dv.Ns
    PUT_LINE( tab & "CVTIX" );
```

**Bloc à insérer à la place**

```ada
			--------------------
  function		VALEUR_FIXE_STATIQUE	( EXP, FIXED_TYPE :TREE )		return TREE
  is			--------------------
	--| Lot 42 : valeur statique reelle (rationnel exact du frontal, LRM 4.9) de EXP, a
	--| materialiser dans le fixe FIXED_TYPE par CODE_STATIC_FIXED_VALUE. TREE_VOID si
	--| FIXED_TYPE n'est pas un fixe, s'il est formel generique (small inconnu), si le
	--| noeud ne porte pas SM_VALUE (classes de GET_STATIC_VALUE du frontal) ou si la
	--| valeur n'est pas un reel.
    VAL		: TREE;
  begin
    if  FIXED_TYPE = TREE_VOID  or else  FULL_TYPE_VIEW( FIXED_TYPE ).TY /= DN_FIXED  then
      return TREE_VOID;
    end if;
    if  CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, FULL_TYPE_VIEW( FIXED_TYPE ) ) )  then
      return TREE_VOID;
    end if;
    if  EXP.TY not in CLASS_USED_OBJECT  and then  EXP.TY not in CLASS_NAME_VAL
      and then  EXP.TY not in CLASS_EXP_VAL
    then
      return TREE_VOID;
    end if;
    VAL := D( SM_VALUE, EXP );
    if  VAL = TREE_VOID  or else  VAL.PT = HI  or else  VAL.TY /= DN_REAL_VAL  then
      return TREE_VOID;
    end if;
    return VAL;
  end	VALEUR_FIXE_STATIQUE;
	--------------------


			-----------------------
  procedure		CODE_STATIC_FIXED_VALUE	( VALUE, FIXED_TYPE :TREE;  BORNE_DE_TYPE :BOOLEAN := FALSE )
  is			-----------------------
	--| Lot 42 (LRM 4.9, 4.6) : representation d'une valeur statique reelle dans le
	--| fixe FIXED_TYPE, calculee EXACTEMENT a la compilation :
	--|   rep = trunc( Nv.Ds / (Dv.Ns) )		(formule unique du pilier fixed, note v1.1 §1)
	--| avec ENTIERS_EXACTS (numerateurs et denominateurs au-dela de 64 bits : small de
	--| 2**-63, SAFE_LARGE ** 2...). rep hors de 64 bits, donc hors du type de base :
	--| CONSTRAINT_ERROR a l'execution (LRM 4.6 ; AI83-00387).  La pile recoit une valeur
	--| dans les deux cas (LI 0, mort, apres le BRA).
    use ENTIERS_EXACTS;
    SMALL		: TREE		:= D( CD_IMPL_SMALL, FIXED_TYPE );
    REP		: ENTIER_EXACT;
  begin
    REP := QUOTIENT( PRODUIT( LIRE( PRINT_NUM( D( XD_NUMER, VALUE ) ) ), LIRE( PRINT_NUM( D( XD_DENOM, SMALL ) ) ) ),
		 PRODUIT( LIRE( PRINT_NUM( D( XD_DENOM, VALUE ) ) ), LIRE( PRINT_NUM( D( XD_NUMER, SMALL ) ) ) ) );
    if  TIENT_64( REP )  then
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( REP ) );
    elsif  BORNE_DE_TYPE  and then  EGAL( REP, OPPOSE( EXACT( LONG_INTEGER'FIRST ) ) )  then			--| borne 2**63 . small (RANGE .. 1.0, small 2**-63) :
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( EXACT( LONG_INTEGER'LAST ) ) );				--| a un small du dernier nombre modele (LRM 3.5.9)
    else
      PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );					--| valeur hors du type de base
      PUT_LINE( tab & "LI" & tab & "0" );
    end if;

  exception
    when TROP_GRAND =>
      TROU( "CODE_STATIC_FIXED_VALUE : valeur statique de plus de 160 chiffres" );
```

### CODE_FUNCTION_CALL, CODE_DN_BLTN_OPERATOR_ID : tout opérateur typé fixe à valeur statique

**Ancre**

```ada
        IS_FLOAT		: BOOLEAN		:= RES_TYPE.TY = DN_FLOAT  or  RES_TYPE.TY = DN_UNIVERSAL_REAL;

      begin
```

**Bloc à remplacer**

```ada
        if OP_STR = """-"""
	  and then RES_TYPE /= TREE_VOID
	  and then RES_TYPE.TY = DN_FIXED
	  and then D( SM_VALUE, FUNCTION_CALL ).TY = DN_REAL_VAL
        then
	CODE_STATIC_FIXED_VALUE( D( SM_VALUE, FUNCTION_CALL ), RES_TYPE );
```

**Bloc à insérer à la place**

```ada
        if  VALEUR_FIXE_STATIQUE( FUNCTION_CALL, RES_TYPE ) /= TREE_VOID  then				--| lot 42 : tout operateur predefini type
	CODE_STATIC_FIXED_VALUE( VALEUR_FIXE_STATIQUE( FUNCTION_CALL, RES_TYPE ),			--| fixe a valeur statique (le "-" unaire
			   FULL_TYPE_VIEW( RES_TYPE ) );					--| seul auparavant)
```

### CODE_NUMERIC_LITERAL : littéral fixe par CODE_STATIC_FIXED_VALUE

**Ancre**

```ada
	  end;

	else
```

**Bloc à remplacer**

```ada
	  declare
	    TARGET_SMALL	: TREE		:= D( CD_IMPL_SMALL, NUM_LIT_TYPE );
	    NUMER_SMALL	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_NUMER, TARGET_SMALL ) ) );
	    DENOM_SMALL	: LONG_INTEGER	:= LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, TARGET_SMALL ) ) );

	  begin		-- repr = Nv.Ds / (Dv.Ns) -- formule unique (note v1.1 §1)
	    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_NUMER, VALUE ) ) );		-- Nv
	    PUT_LINE( tab & "LI" & tab & PRINT_NUM( D( XD_DENOM, TARGET_SMALL ) ) );	-- Ds
	    PUT_LINE( tab & "LI" & tab & LONG_INTEGER'IMAGE(
			LONG_INTEGER'VALUE( PRINT_NUM( D( XD_DENOM, VALUE ) ) ) * NUMER_SMALL ) );		-- Dv.Ns
	    PUT_LINE( tab & "CVTIX" );
	  end;

```

**Bloc à insérer à la place**

```ada
	  CODE_STATIC_FIXED_VALUE( VALUE, NUM_LIT_TYPE );							--| lot 42 : calcul exact, formule unique
```

### CODE_CONVERSION : opérande réel statique vers un fixe

**Ancre**

```ada
        PUT_LINE( tab & "CVTIF" );
      end if;

```

**Bloc à remplacer**

```ada
    else
	-- F-D : le multiplicatif fixed n'a QUE la conversion comme
	-- consommateur (universal_fixed jamais materialise). Intercepter
```

**Bloc à insérer à la place**

```ada
    elsif  VALEUR_FIXE_STATIQUE( SRC_EXP, TARGET_TYPE ) /= TREE_VOID  then				--| lot 42 : operande reel statique vers un
      CODE_STATIC_FIXED_VALUE( VALEUR_FIXE_STATIQUE( SRC_EXP, TARGET_TYPE ),			--| fixe : valeur exacte du frontal (LRM 4.9),
			 FULL_TYPE_VIEW( TARGET_TYPE ) );					--| pas le calcul flottant de l'expression

    else
	-- F-D : le multiplicatif fixed n'a QUE la conversion comme
	-- consommateur (universal_fixed jamais materialise). Intercepter
```


## `expander-utils.adb`

### Fin du corps de UTILS : nouveau paquetage ENTIERS_EXACTS

**Ancre**

```ada
  end	OTER_REC_COURANT;
	----------------


```

**Bloc à remplacer**

```ada
	-----
end	UTILS;
	-----
```

**Bloc à insérer à la place**

```ada
			--=============================================================--
			--  ENTIERS EXACTS (lot 42) : chiffres de base 10 000, C(1)     --
			--  poids faible, chiffres au-dela de LONG toujours nuls.       --
			--=============================================================--

		--^^^^^^^^^^^^^^--
	package body	ENTIERS_EXACTS
	is	--------------

		---
    function	NUL		return ENTIER_EXACT
    is		---
      R		: ENTIER_EXACT;
    begin
      R.NEGATIF := FALSE;
      R.LONG := 0;
      for  I in R.C'RANGE  loop
        R.C( I ) := 0;
      end loop;
      return R;
    end	NUL;

		-------------
    function	COMPARER_ABS	( A, B :ENTIER_EXACT )	return INTEGER				--| -1, 0, 1 sur |A| et |B|
    is		-------------
    begin
      if  A.LONG /= B.LONG  then
        if  A.LONG < B.LONG  then  return -1;  else  return 1;  end if;
      end if;
      for  I in reverse 1 .. A.LONG  loop
        if  A.C( I ) /= B.C( I )  then
	if  A.C( I ) < B.C( I )  then  return -1;  else  return 1;  end if;
        end if;
      end loop;
      return 0;
    end	COMPARER_ABS;

		----------
    procedure	NORMALISER	( E :in out ENTIER_EXACT )						--| retire les chiffres de tete nuls ; zero non signe
    is		----------
    begin
      while  E.LONG > 0  and then  E.C( E.LONG ) = 0  loop
        E.LONG := E.LONG - 1;
      end loop;
      if  E.LONG = 0  then
        E.NEGATIF := FALSE;
      end if;
    end	NORMALISER;

		--------------
    function	DIFFERENCE_ABS	( A, B :ENTIER_EXACT )	return ENTIER_EXACT			--| |A| - |B|, avec |A| >= |B|
    is		--------------
      R		: ENTIER_EXACT	:= NUL;
      EMPRUNT	: INTEGER		:= 0;
      V		: INTEGER;
    begin
      for  I in 1 .. A.LONG  loop
        V := A.C( I ) - B.C( I ) - EMPRUNT;
        if  V < 0  then
	V := V + BASE;  EMPRUNT := 1;
        else
	EMPRUNT := 0;
        end if;
        R.C( I ) := V;
      end loop;
      R.LONG := A.LONG;
      NORMALISER( R );
      return R;
    end	DIFFERENCE_ABS;

		-------------
    function	PRODUIT_PETIT	( A :ENTIER_EXACT; K :INTEGER )	return ENTIER_EXACT		--| |A| * K, 0 <= K < BASE
    is		-------------
      R		: ENTIER_EXACT	:= NUL;
      RETENUE	: INTEGER		:= 0;
    begin
      if  K = 0  or else  A.LONG = 0  then
        return R;
      end if;
      for  I in 1 .. A.LONG  loop
        RETENUE := RETENUE + A.C( I ) * K;
        R.C( I ) := RETENUE mod BASE;
        RETENUE := RETENUE / BASE;
      end loop;
      R.LONG := A.LONG;
      if  RETENUE /= 0  then
        if  R.LONG = MAX_CHIFFRES  then  raise TROP_GRAND;  end if;
        R.LONG := R.LONG + 1;
        R.C( R.LONG ) := RETENUE;
      end if;
      return R;
    end	PRODUIT_PETIT;

		-----------
    procedure	DIVISER_ABS	( A, B :ENTIER_EXACT; Q, R :out ENTIER_EXACT )			--| |A| / |B| et |A| rem |B|, B non nul
    is		-----------
      QL, RL	: ENTIER_EXACT	:= NUL;
      BAS, HAUT, MIL	: INTEGER;
    begin
      for  I in reverse 1 .. A.LONG  loop
        if  RL.LONG > 0  then									--| RL := RL * BASE + A.C( I )
	if  RL.LONG = MAX_CHIFFRES  then  raise TROP_GRAND;  end if;
	for  J in reverse 1 .. RL.LONG  loop
	  RL.C( J + 1 ) := RL.C( J );
	end loop;
	RL.LONG := RL.LONG + 1;
        else
	RL.LONG := 1;
        end if;
        RL.C( 1 ) := A.C( I );
        NORMALISER( RL );

        BAS := 0;  HAUT := BASE - 1;							--| plus grand chiffre K : |B| * K <= RL
        while  BAS < HAUT  loop
	MIL := ( BAS + HAUT + 1 ) / 2;
	if  COMPARER_ABS( PRODUIT_PETIT( B, MIL ), RL ) <= 0  then
	  BAS := MIL;
	else
	  HAUT := MIL - 1;
	end if;
        end loop;
        if  BAS > 0  then
	RL := DIFFERENCE_ABS( RL, PRODUIT_PETIT( B, BAS ) );
        end if;
        QL.C( I ) := BAS;
      end loop;
      QL.LONG := A.LONG;
      NORMALISER( QL );
      Q := QL;
      R := RL;
    end	DIVISER_ABS;

		----------
    function	AVEC_SIGNE	( E :ENTIER_EXACT; NEGATIF :BOOLEAN )	return ENTIER_EXACT
    is		----------
      R		: ENTIER_EXACT	:= E;
    begin
      R.NEGATIF := NEGATIF;
      NORMALISER( R );
      return R;
    end	AVEC_SIGNE;

		----
    function	LIRE	( S :STRING )	return ENTIER_EXACT
    is		----
      R		: ENTIER_EXACT	:= NUL;
      NEGATIF	: BOOLEAN		:= FALSE;
      POIDS	: INTEGER		:= 1;
      RANG	: NATURAL		:= 1;
    begin
      for  I in S'RANGE  loop
        if  S( I ) = '-'  then
	NEGATIF := TRUE;
        end if;
      end loop;
      for  I in reverse S'RANGE  loop
        if  S( I ) in '0' .. '9'  then
	if  RANG > MAX_CHIFFRES  then
	  if  S( I ) /= '0'  then  raise TROP_GRAND;  end if;
	else
	  R.C( RANG ) := R.C( RANG ) + ( CHARACTER'POS( S( I ) ) - CHARACTER'POS( '0' ) ) * POIDS;
	  if  POIDS = 1_000  then
	    POIDS := 1;  RANG := RANG + 1;
	  else
	    POIDS := POIDS * 10;
	  end if;
	end if;
        end if;
      end loop;
      R.LONG := RANG;
      if  R.LONG > MAX_CHIFFRES  then
        R.LONG := MAX_CHIFFRES;
      end if;
      return AVEC_SIGNE( R, NEGATIF );
    end	LIRE;

		-----
    function	EXACT	( I :LONG_INTEGER )	return ENTIER_EXACT
    is		-----
      R		: ENTIER_EXACT	:= NUL;
      V		: LONG_INTEGER	:= I;
    begin
      while  V /= 0  loop									--| reste et quotient tronques : LONG_INTEGER'FIRST compris
        R.LONG := R.LONG + 1;
        R.C( R.LONG ) := INTEGER( abs ( V rem LONG_INTEGER( BASE ) ) );
        V := V / LONG_INTEGER( BASE );
      end loop;
      return AVEC_SIGNE( R, I < 0 );
    end	EXACT;

		------------
    function	IMAGE_EXACTE	( E :ENTIER_EXACT )	return STRING
    is		------------
      BUF		: STRING( 1 .. 4 * MAX_CHIFFRES + 1 );
      P		: NATURAL		:= 0;
      V		: INTEGER;
    begin
      if  E.LONG = 0  then
        return "0";
      end if;
      if  E.NEGATIF  then
        P := 1;  BUF( 1 ) := '-';
      end if;
      declare
        IM		:constant STRING	:= INTEGER'IMAGE( E.C( E.LONG ) );
      begin
        BUF( P + 1 .. P + IM'LENGTH - 1 ) := IM( IM'FIRST + 1 .. IM'LAST );
        P := P + IM'LENGTH - 1;
      end;
      for  I in reverse 1 .. E.LONG - 1  loop
        V := E.C( I );
        for  K in reverse 1 .. 4  loop
	BUF( P + K ) := CHARACTER'VAL( CHARACTER'POS( '0' ) + V mod 10 );
	V := V / 10;
        end loop;
        P := P + 4;
      end loop;
      return BUF( 1 .. P );
    end	IMAGE_EXACTE;

		-------
    function	EST_NUL	( E :ENTIER_EXACT )	return BOOLEAN
    is		-------
    begin
      return E.LONG = 0;
    end	EST_NUL;

		----
    function	EGAL	( A, B :ENTIER_EXACT )	return BOOLEAN
    is		----
    begin
      return A.NEGATIF = B.NEGATIF  and then  COMPARER_ABS( A, B ) = 0;
    end	EGAL;

		------
    function	OPPOSE	( A :ENTIER_EXACT )	return ENTIER_EXACT
    is		------
    begin
      return AVEC_SIGNE( A, not A.NEGATIF );
    end	OPPOSE;

		-------
    function	PRODUIT	( A, B :ENTIER_EXACT )	return ENTIER_EXACT
    is		-------
      R		: ENTIER_EXACT	:= NUL;
      RETENUE	: INTEGER;
      V		: INTEGER;
      K		: INTEGER;
    begin
      if  A.LONG = 0  or else  B.LONG = 0  then
        return R;
      end if;
      if  A.LONG + B.LONG - 1 > MAX_CHIFFRES  then
        raise TROP_GRAND;
      end if;
      for  I in 1 .. A.LONG  loop
        RETENUE := 0;
        for  J in 1 .. B.LONG  loop
	V := R.C( I + J - 1 ) + A.C( I ) * B.C( J ) + RETENUE;
	R.C( I + J - 1 ) := V mod BASE;
	RETENUE := V / BASE;
        end loop;
        K := I + B.LONG;
        while  RETENUE /= 0  loop
	if  K > MAX_CHIFFRES  then  raise TROP_GRAND;  end if;
	V := R.C( K ) + RETENUE;
	R.C( K ) := V mod BASE;
	RETENUE := V / BASE;
	K := K + 1;
        end loop;
      end loop;
      R.LONG := A.LONG + B.LONG;
      if  R.LONG > MAX_CHIFFRES  then
        R.LONG := MAX_CHIFFRES;
      end if;
      return AVEC_SIGNE( R, A.NEGATIF /= B.NEGATIF );
    end	PRODUIT;

		--------
    function	QUOTIENT	( A, B :ENTIER_EXACT )	return ENTIER_EXACT
    is		--------
      Q, R		: ENTIER_EXACT;
    begin
      if  B.LONG = 0  then
        raise CONSTRAINT_ERROR;
      end if;
      DIVISER_ABS( A, B, Q, R );
      return AVEC_SIGNE( Q, A.NEGATIF /= B.NEGATIF );
    end	QUOTIENT;

		-----
    function	RESTE	( A, B :ENTIER_EXACT )	return ENTIER_EXACT
    is		-----
      Q, R		: ENTIER_EXACT;
    begin
      if  B.LONG = 0  then
        raise CONSTRAINT_ERROR;
      end if;
      DIVISER_ABS( A, B, Q, R );
      return AVEC_SIGNE( R, A.NEGATIF );
    end	RESTE;

		----
    function	PGCD	( A, B :ENTIER_EXACT )	return ENTIER_EXACT
    is		----
      X		: ENTIER_EXACT	:= AVEC_SIGNE( A, FALSE );
      Y		: ENTIER_EXACT	:= AVEC_SIGNE( B, FALSE );
      T		: ENTIER_EXACT;
    begin
      while  Y.LONG /= 0  loop
        T := RESTE( X, Y );
        X := Y;
        Y := T;
      end loop;
      return X;
    end	PGCD;

		--------
    function	TIENT_64	( E :ENTIER_EXACT )	return BOOLEAN
    is		--------
    begin
      if  E.NEGATIF  then
        return COMPARER_ABS( E, EXACT( LONG_INTEGER'FIRST ) ) <= 0;
      else
        return COMPARER_ABS( E, EXACT( LONG_INTEGER'LAST ) ) <= 0;
      end if;
    end	TIENT_64;

		---------
    function	VALEUR_64	( E :ENTIER_EXACT )	return LONG_INTEGER
    is		---------
      V		: LONG_INTEGER	:= 0;
    begin
      for  I in reverse 1 .. E.LONG  loop							--| cumul negatif : LONG_INTEGER'FIRST compris
        V := V * LONG_INTEGER( BASE ) - LONG_INTEGER( E.C( I ) );
      end loop;
      if  E.NEGATIF  then
        return V;
      else
        return -V;
      end if;
    end	VALEUR_64;

	end	ENTIERS_EXACTS;
	------------------



	-----
end	UTILS;
	-----
```


## `expander.adb`

### Spécification d'UTILS : paquetage ENTIERS_EXACTS

**Ancre**

```ada

    OPERAND_OVERFLOW		: exception;

```

**Bloc à insérer après l'ancre**

```ada
			-- ENTIERS EXACTS (lot 42, claude/conception_fixes_statiques_mul_div.md) :
			-- entiers relatifs de taille bornee, en chiffres de base 10 000 (C(1) poids
			-- faible), pour les valeurs statiques des fixes (numerateurs et denominateurs
			-- de PRINT_NUM, au-dela de 64 bits). Chiffres inutilises toujours nuls ;
			-- comparer par EGAL, jamais par "=" (lot 17).

	package	ENTIERS_EXACTS
	is
    BASE			: constant		:= 10_000;
    MAX_CHIFFRES		: constant		:= 40;						--| 160 chiffres decimaux
    type CHIFFRES		is array( 1 .. MAX_CHIFFRES ) of INTEGER;
    type ENTIER_EXACT	is record
			  NEGATIF	: BOOLEAN		:= FALSE;
			  LONG	: NATURAL		:= 0;					--| 0 : valeur nulle
			  C	: CHIFFRES;						--| pas de valeur implicite (composant tableau d'un
			end record;							--| record, non traite par l'expanseur) : partir de NUL
    TROP_GRAND		: exception;							--| plus de MAX_CHIFFRES chiffres

    function  NUL								return ENTIER_EXACT;		--| zero, tous chiffres nuls (initialisation)
    function  LIRE			( S :STRING )			return ENTIER_EXACT;		--| chaine de PRINT_NUM : blancs, '-', zeros de tete
    function  EXACT			( I :LONG_INTEGER )		return ENTIER_EXACT;
    function  IMAGE_EXACTE		( E :ENTIER_EXACT )		return STRING;		--| "123", "-123", "0"
    function  EST_NUL		( E :ENTIER_EXACT )		return BOOLEAN;
    function  EGAL			( A, B :ENTIER_EXACT )		return BOOLEAN;
    function  OPPOSE		( A :ENTIER_EXACT )		return ENTIER_EXACT;
    function  PRODUIT		( A, B :ENTIER_EXACT )		return ENTIER_EXACT;
    function  QUOTIENT		( A, B :ENTIER_EXACT )		return ENTIER_EXACT;		--| tronque vers zero (comme "/" d'Ada)
    function  RESTE			( A, B :ENTIER_EXACT )		return ENTIER_EXACT;		--| signe de A (comme "rem")
    function  PGCD			( A, B :ENTIER_EXACT )		return ENTIER_EXACT;		--| positif ; PGCD( 0, 0 ) = 0
    function  TIENT_64		( E :ENTIER_EXACT )		return BOOLEAN;		--| -2**63 .. 2**63 - 1
    function  VALEUR_64		( E :ENTIER_EXACT )		return LONG_INTEGER;		--| exige TIENT_64
	end	ENTIERS_EXACTS;

```

### Spécification d'EXPRESSIONS : CODE_STATIC_FIXED_VALUE, VALEUR_FIXE_STATIQUE

**Ancre**

```ada
    procedure CODE_STRING_LITERAL	( STRING_LITERAL	:TREE; STR_NAME :STRING );
    procedure CODE_SELECTED		( SELECTED	:TREE; IS_SOURCE :BOOLEAN := TRUE; CONTEXT :TREE := TREE_VOID );
    procedure CODE_SLICE		( SLICE		:TREE; IS_DESTINATION :BOOLEAN := TRUE );
```

**Bloc à remplacer**

```ada
    procedure CODE_STATIC_FIXED_VALUE	( VALUE, FIXED_TYPE :TREE );
    procedure CODE_AGGREGATE		( AGGREGATE, TYPE_SPEC	:TREE; DST_SLICE_RANGE :TREE := TREE_VOID );
    procedure CODE_OBJECT_ADDRESS	( NAME : TREE );
    procedure CODE_COMPOSITE_DATA_ADDRESS( EXP : TREE );
```

**Bloc à insérer à la place**

```ada
    procedure CODE_STATIC_FIXED_VALUE	( VALUE, FIXED_TYPE :TREE;  BORNE_DE_TYPE :BOOLEAN := FALSE );			--| lot 42 : calcul exact ; BORNE_DE_TYPE, LRM 3.5.9
    function  VALEUR_FIXE_STATIQUE	( EXP, FIXED_TYPE :TREE )		return TREE;				--| lot 42 : SM_VALUE reel de EXP si FIXED_TYPE est un fixe
								--| non formel, sinon TREE_VOID (LRM 4.9)
    procedure CODE_AGGREGATE		( AGGREGATE, TYPE_SPEC	:TREE; DST_SLICE_RANGE :TREE := TREE_VOID );
    procedure CODE_OBJECT_ADDRESS	( NAME : TREE );
    procedure CODE_COMPOSITE_DATA_ADDRESS( EXP : TREE );
```


## `src/sem_phase/idl-sem_phase-eval_num.adb` (frontal, fichier en CRLF)

### EVAL_NUM : soulignés de l'exposant (LRM 2.4.1)

**Ancre**

```ada
        Put_Line ("!! EXPONENT IN NUMERIC LIT TOO LARGE");
        raise Program_Error;
      end if;
```

**Bloc à remplacer**

```ada
      EXPONENT := EXPONENT * 10 + Character'POS (CHR) - Character'POS ('0');
      NEXT_CHR;
    end loop;
    if not EXPONENT_POSITIVE then
```

**Bloc à insérer à la place**

```ada
      if CHR /= '_' then					-- LOT 42 : SOULIGNE DE L'EXPOSANT (LRM 2.4.1)
        EXPONENT := EXPONENT * 10 + Character'POS (CHR) - Character'POS ('0');
      end if;
      NEXT_CHR;
    end loop;
    if not EXPONENT_POSITIVE then
```


## `src/sem_phase/idl-sem_phase-expreso.adb` (frontal, fichier en CRLF)

### RESOLVE_EXP, branche DN_USED_OBJECT_ID : nombre nommé en contexte fixe

**Ancre**

```ada
	elsif DEFN /= TREE_VOID then
	  D (SM_EXP_TYPE, EXP, D (SM_OBJ_TYPE, DEFN));
	  D (SM_VALUE, EXP, GET_STATIC_VALUE (DEFN));
```

**Bloc à insérer après l'ancre**

```ada
	  if DEFN.TY = DN_NUMBER_ID and then TYPE_SPEC /= TREE_VOID and then TYPE_SPEC.TY = DN_FIXED then
	    D (SM_EXP_TYPE, EXP, TYPE_SPEC);			-- LOT 42 : NOMBRE NOMME EN CONTEXTE FIXE, TYPE RESULTAT DE LA
	  end if;						-- CONVERSION IMPLICITE (COMME UN LITTERAL ; LRM 4.6(15))
```

