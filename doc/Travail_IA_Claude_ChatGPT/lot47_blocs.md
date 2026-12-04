# Lot 47 — Attributs des nombres modèles des fixes ; opérations universelles mixtes

Deux fichiers changent : `src/sem_phase/idl-sem_phase-att_walk.adb` (frontal) et
`src/expander/expander-expressions.adb`. Le patch `lot47.patch` s'applique sur l'état du lot 46 (`patch -p1`). Nouveau
témoin : `smallsub1`.

## Ce qui change

1. **Frontal : nombres modèles d'un sous-type fixe à delta propre** (LRM 3.5.9, 3.5.10).
   - Exemple : `SUBTYPE F IS LIKE_DURATION DELTA 0.25`. `F'SMALL` rendait le small de **représentation**, hérité de
     la base (`CD_IMPL_SMALL`, ici 1/64), au lieu de 0.25. `F'LARGE` et `F'MANTISSA` en dépendent.
   - Nouvelle fonction `GET_MODEL_SMALL`. Si le delta du sous-type diffère de celui de sa base, elle rend la plus
     grande puissance de 2 non supérieure à ce delta ; sinon, le small du type, clause `'SMALL` comprise (inchangé).
   - Elle sert à `'SMALL`, `'LARGE` et `'MANTISSA`.
   - **Prudence** :
     - `CD_IMPL_SMALL` n'est pas touché, et la représentation ne change pas ;
     - `'AFT` et `'FORE`, qui pilotent `FIXED_IO`, ne changent pas ;
     - pour un type, et non un sous-type, le résultat est identique à avant.
2. **Expanseur : `FIXED'MANTISSA` et `FIXED'LARGE`.**
   - Ils prenaient le chemin des flottants : `'MANTISSA` valait 53 pour tout fixe, `'LARGE` des bits flottants.
   - Le frontal les plie ; l'expanseur emploie désormais cette valeur (`FIXE_PLIE`, puis `CODE_FOLDED_ATTRIBUTE`),
     comme il le faisait déjà pour `'SMALL`.
3. **Expanseur : opérations `universal_real` mixtes** (LRM 4.10).
   - `universal_real * universal_integer`, et son symétrique, ainsi que `universal_real / universal_integer` :
     l'opérande entier est converti (`CVTIF`) avant `FMUL` / `FDIV`. Il était passé tel quel, si bien que
     `2.0 / 3` donnait n'importe quoi.
   - Une comparaison entre deux `universal_real` emploie les comparaisons flottantes. Elle comparait les bits comme
     des entiers, ce qui inverse l'ordre des négatifs.
   - Les expressions statiques en contexte fixe passent par la valeur exacte depuis le lot 42 ; ce correctif vaut
     pour les autres, celles qui restent `universal_real`.

## Résultats

- T1m : 939 → **943**. 0 perdu ; gagnés c45331a, c45331d, c49022c, cd7305a.
- T2 : 939 → **943**, mêmes gains, 0 perdu.
- Les 82 témoins passent avec T1 et avec T2 (`smallsub1` compris ; six de ses contrôles échouent au lot 46).
- Point fixe T2 = T3 : 9 206 144 octets.

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `src/expander/expander-expressions.adb`

### CODE_ATTRIBUTE : nouvelle fonction FIXE_PLIE (après EST_FLOTTANT_MODELE)

**Ancre**

```ada
    end	EST_FLOTTANT_MODELE;
	------------------

```

**Bloc à insérer après l'ancre**

```ada
		---------
    function	FIXE_PLIE		return BOOLEAN
    is		---------							--| lot 47 : prefixe fixe non formel dont le frontal a plie
      T		: TREE	:= PREFIX_TYPE_SPEC;					--| l'attribut (LARGE, MANTISSA : LRM 3.5.10)
    begin
      return  T /= TREE_VOID  and then  T.TY = DN_FIXED
	and then  not ( CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, T ) ) )
	and then  D( SM_VALUE, ATTRIBUTE ) /= TREE_VOID;
    end	FIXE_PLIE;
	---------

```

### CODE_ATTRIBUTE, cas 'L' : FIXED'LARGE plié

**Ancre**

```ada
    when  'L' =>
      if  CHN_ATTR( 2 .. 3 ) = "AR"  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'L' );						-- LARGE
```

**Bloc à insérer après l'ancre**

```ada
        elsif  FIXE_PLIE  then CODE_FOLDED_ATTRIBUTE;							--| lot 47 : FIXED'LARGE plie par le frontal
```

### CODE_ATTRIBUTE, cas 'M' : FIXED'MANTISSA plié

**Ancre**

```ada
    when  'M' =>
      if  CHN_ATTR( 3 ) = 'N'  then
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'M' );						-- MANTISSA
```

**Bloc à insérer après l'ancre**

```ada
        elsif  FIXE_PLIE  then CODE_FOLDED_ATTRIBUTE;							--| lot 47 : FIXED'MANTISSA plie (rendait 53)
```

### CODE_FUNCTION_CALL, CODE_DN_BLTN_OPERATOR_ID : nouvelle fonction OPERANDE_ENTIER_UNIVERSEL

**Ancre**

```ada
        RES_TYPE		: TREE		:= D( SM_EXP_TYPE, FUNCTION_CALL );
        IS_FLOAT		: BOOLEAN		:= RES_TYPE.TY = DN_FLOAT  or  RES_TYPE.TY = DN_UNIVERSAL_REAL;

```

**Bloc à insérer après l'ancre**

```ada

		---------------------------
        function	OPERANDE_ENTIER_UNIVERSEL	( PRM :TREE )	return BOOLEAN
        is		---------------------------
	--| Lot 47 : operande entier d'un "*" ou d'un "/" universal_real (LRM 4.10) ; son type
	--| est universal_integer (ou un entier, si le frontal l'a resolu ainsi).
	  T	: TREE	:= D( SM_EXP_TYPE, PRM );
        begin
	return ( OP_STR = """*"""  or else  OP_STR = """/""" )
	  and then  RES_TYPE /= TREE_VOID  and then  RES_TYPE.TY = DN_UNIVERSAL_REAL
	  and then  T /= TREE_VOID
	  and then  ( T.TY = DN_UNIVERSAL_INTEGER  or else  T.TY = DN_INTEGER );
        end	OPERANDE_ENTIER_UNIVERSEL;
		---------------------------

```

### CODE_DN_BLTN_OPERATOR_ID : opérandes des opérateurs binaires

**Ancre**

```ada
			-------------------

        CODE_EXP( PRM_1 );
```

**Bloc à remplacer**

```ada
        if  PRM_2.TY = DN_AGGREGATE  then
	CODE_AGGREGATE( PRM_2, D( SM_EXP_TYPE, PRM_1 ) );
        else
	CODE_EXP( PRM_2 );
        end if;
```

**Bloc à insérer à la place**

```ada
        if  IS_FLOAT  and then  OPERANDE_ENTIER_UNIVERSEL( PRM_1 )  then				--| lot 47 : universal_integer * universal_real
	PUT_LINE( tab & "CVTIF" );								--| (LRM 4.10) : l'entier passe en flottant
        end if;
        if  PRM_2.TY = DN_AGGREGATE  then
	CODE_AGGREGATE( PRM_2, D( SM_EXP_TYPE, PRM_1 ) );
        else
	CODE_EXP( PRM_2 );
        end if;
        if  IS_FLOAT  and then  OPERANDE_ENTIER_UNIVERSEL( PRM_2 )  then				--| lot 47 : universal_real * / universal_integer
	PUT_LINE( tab & "CVTIF" );
        end if;
```

### CODE_DN_BLTN_OPERATOR_ID : comparaison universal_real

**Ancre**

```ada
	  declare
	    PRM_TYPE	: TREE	:= D( SM_EXP_TYPE, PRM_1 );
	  begin
```

**Bloc à remplacer**

```ada
	    IS_FLOAT := PRM_TYPE.TY = DN_FLOAT;
	  end;
	end if;
        end if;
```

**Bloc à insérer à la place**

```ada
	    IS_FLOAT := PRM_TYPE.TY = DN_FLOAT  or else  PRM_TYPE.TY = DN_UNIVERSAL_REAL;		--| lot 47 : comparaison universal_real
	  end;
	end if;
        end if;
```


## `src/sem_phase/idl-sem_phase-att_walk.adb` (frontal, fichier en CRLF)

### Nouvelle fonction GET_MODEL_SMALL (après GET_FIXED_SMALL) ; GET_FIXED_BOUND, paramètre MODELE

**Ancre**

```ada
    return SMALL;
  end GET_FIXED_SMALL;

```

**Bloc à remplacer**

```ada
  function GET_FIXED_BOUND (CONSTRAINT : TREE) return TREE is
    SMALL	    : constant TREE := GET_FIXED_SMALL (CONSTRAINT);
    BOUND	    : TREE	:= GET_STATIC_VALUE (D (AS_EXP2, D (SM_RANGE, CONSTRAINT)));
    LOW_BOUND : TREE	:= GET_STATIC_VALUE (D (AS_EXP1, D (SM_RANGE, CONSTRAINT)));
    REAL_ZERO : constant TREE := U_REAL (0);
  begin
```

**Bloc à insérer à la place**

```ada
  function GET_MODEL_SMALL (CONSTRAINT : TREE) return TREE is
			-- LOT 47 : SMALL DES NOMBRES MODELES (LRM 3.5.9, 3.5.10). POUR UN SOUS-TYPE
			-- A CONTRAINTE DE DELTA PROPRE (SM_ACCURACY DIFFERENT DE CELUI DE LA BASE),
			-- LA PLUS GRANDE PUISSANCE DE 2 NON SUPERIEURE A CE DELTA ; SINON LE SMALL DU
			-- TYPE (GET_FIXED_SMALL, CLAUSE 'SMALL COMPRISE). CD_IMPL_SMALL, SMALL DE
			-- REPRESENTATION HERITE DE LA BASE, N'EST PAS TOUCHE.
    ACC	     : constant TREE := D (SM_ACCURACY, CONSTRAINT);
    BASE_ACC : constant TREE := D (SM_ACCURACY, GET_BASE_STRUCT (CONSTRAINT));
    SMALL    : TREE	   := U_REAL (1);
  begin
    if ACC = TREE_VOID or else BASE_ACC = TREE_VOID or else U_EQUAL (ACC, BASE_ACC) then
      return GET_FIXED_SMALL (CONSTRAINT);
    end if;
    while SMALL * U_VAL (2) <= ACC loop
      SMALL := SMALL * U_VAL (2);
    end loop;
    while SMALL > ACC loop
      SMALL := SMALL / U_VAL (2);
    end loop;
    return SMALL;
  end GET_MODEL_SMALL;

  function GET_FIXED_BOUND (CONSTRAINT : TREE; MODELE : Boolean := False) return TREE is
    SMALL	    : TREE	:= GET_FIXED_SMALL (CONSTRAINT);
    BOUND	    : TREE	:= GET_STATIC_VALUE (D (AS_EXP2, D (SM_RANGE, CONSTRAINT)));
    LOW_BOUND : TREE	:= GET_STATIC_VALUE (D (AS_EXP1, D (SM_RANGE, CONSTRAINT)));
    REAL_ZERO : constant TREE := U_REAL (0);
  begin
    if MODELE then						-- LOT 47 : MANTISSE DES NOMBRES MODELES
      SMALL := GET_MODEL_SMALL (CONSTRAINT);
    end if;
```

### GET_FIXED_MANTISSA : nombres modèles

**Ancre**

```ada
  function GET_FIXED_MANTISSA (CONSTRAINT : TREE) return TREE is
    RESULT : TREE;
  begin
```

**Bloc à remplacer**

```ada
    RESULT := U_VAL (BITS_IN_INTEGER_PART (GET_FIXED_BOUND (CONSTRAINT) / GET_FIXED_SMALL (CONSTRAINT)));
```

**Bloc à insérer à la place**

```ada
    RESULT := U_VAL (BITS_IN_INTEGER_PART (GET_FIXED_BOUND (CONSTRAINT, MODELE => True) / GET_MODEL_SMALL (CONSTRAINT)));	-- LOT 47
```

### CHECK_PREFIX_AND_ATTRIBUTE, cas LARGE et SMALL des fixes

**Ancre**

```ada
	else -- FIXED
	  case WHICH_ATTRIBUTE is
	    when LARGE =>
```

**Bloc à remplacer**

```ada
	      ATTRIBUTE_VALUE := (U_VAL (2)**GET_FIXED_MANTISSA (PREFIX_SUBSTRUCT) - U_VAL (1)) * GET_FIXED_SMALL (PREFIX_SUBSTRUCT);
	    when SAFE_LARGE =>
	      ATTRIBUTE_VALUE := GET_STATIC_VALUE (D (AS_EXP2, D (SM_RANGE, GET_BASE_TYPE (PREFIX_TYPE))));
	    when SAFE_SMALL =>
	      ATTRIBUTE_VALUE := GET_FIXED_SMALL (GET_BASE_TYPE (PREFIX_TYPE));
	    when SMALL =>
	      ATTRIBUTE_VALUE := GET_FIXED_SMALL (PREFIX_SUBSTRUCT);
```

**Bloc à insérer à la place**

```ada
	      ATTRIBUTE_VALUE := (U_VAL (2)**GET_FIXED_MANTISSA (PREFIX_SUBSTRUCT) - U_VAL (1)) * GET_MODEL_SMALL (PREFIX_SUBSTRUCT);	-- LOT 47
	    when SAFE_LARGE =>
	      ATTRIBUTE_VALUE := GET_STATIC_VALUE (D (AS_EXP2, D (SM_RANGE, GET_BASE_TYPE (PREFIX_TYPE))));
	    when SAFE_SMALL =>
	      ATTRIBUTE_VALUE := GET_FIXED_SMALL (GET_BASE_TYPE (PREFIX_TYPE));
	    when SMALL =>
	      ATTRIBUTE_VALUE := GET_MODEL_SMALL (PREFIX_SUBSTRUCT);		-- LOT 47 : NOMBRES MODELES DU SOUS-TYPE
```

