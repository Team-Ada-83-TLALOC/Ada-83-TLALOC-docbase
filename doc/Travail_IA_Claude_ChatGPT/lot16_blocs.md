# Lot 16 — symboles introuvables (formels tableaux, sous-types), X.ALL, bornes de dérivés

*24 novembre 2026. Relatif au dépôt après le lot 15 (commit `03525651`).*

## Contenu

| # | Défaut | Correction | Tests gagnés |
|---|---|---|---|
| 1 | `ARR := (ARR'RANGE => 10)` sur un formel tableau : `CODE_OBJECT` émettait `LVA niv, ARR`, symbole inexistant | `CODE_ASSIGN` (destination objet) : pour un formel, `@données` = `LOAD_MEM` + `LA`, comme la voie BLKMOV voisine | c64109a, c, e, h à l, c43224a, c62002a |
| 2 | `ARR'FIRST` d'un formel de sous-type tableau contraint dynamique : la branche « variable tableau » lisait `ARR__u` | `CODE_FIRST_LAST` : les formels sont exclus de cette branche et prennent la voie du doublet | c64109d, f |
| 3 | `SUBTYPE STR IS STRING;` : aucun patron `_STR`, alors que `STR (5 .. 9)` lit `_STR.FST_1` | `CODE_SUBTYPE_DECL`, branche `DN_ARRAY` : `CODE_UNCONSTRAINED_ARRAY_DECL (…, MARQUER => FALSE)` ; le paramètre évite d'écraser `CD_LEVEL` du nœud partagé avec la base | c36205a à i |
| 4 | `SUBTYPE CA_UR IS A_UR (2);` : patron sans `use__info`, lu par `NEW CA_UR'(…)` | `CODE_SUBTYPE_DECL`, branche `DN_CONSTRAINED_ACCESS` : `use__info`, `SIZ__`, `DESIG__u` (celui de la base nommée), comme `CODE_ACCESS_DECL` | c48009c, g |
| 5 | Actuel `in` de forme `X.ALL` scalaire : `CODE_SELECTED` lisait `AS_DESIGNATOR` sur un `DN_ALL` | `CODE_PROCEDURE_CALL` : `CODE_EXP` pour ce cas | c41303o, q, r, s, w, c61009a |
| 6 | `P.ALL := C` (tableau contraint nommé, source non agrégat) : `raise PROGRAM_ERROR` | `CODE_ASSIGN`, destination `DN_ALL` : BLKMOV, LEN = `SIZ__` du patron du type, source traitée comme sur la voie variable | c41303b, j |
| 7 | `T'FIRST` d'un type **dérivé** à contrainte dynamique : `PRINT_NUM` sur une borne non statique | `NORMAL_FIRST_LAST` : borne statique inchangée ; sinon tableau → `_T._FST_n`, entier → `_T.FST` ; énumération → `TROU` explicite (note `conception_derives_contraints.md`) | c35503o ; 11 plantages deviennent TROU ou FAILED |

c45265a passe aussi (effet de bord de 1 ou 5, non isolé).

## Mesures

| Compilateur | Lot 15 | Lot 16 | Perdus | TROU |
|---|---|---|---|---|
| T1m | 635 | **668** | 0 | 134 → 150 |
| T2 | 635 | **668** | 0 | 134 → 150 |

- Mêmes 33 tests gagnés sur T1m et sur T2 ; verdicts PASSED identiques.
- Plantages du compilateur : 254 → 232 (T1m), 248 → 226 (T2) ; CODE_KO : 71 → 42 (T1m), 67 → 38 (T2).
- Les 16 TROU de plus sont des tests qui plantaient ou échouaient au CODE et avancent jusqu'à un TROU.
- Point fixe T2 = T3 (`cmp` identique, chaîne TARGET_CODE).
- Témoins : tous passent avec T1m et avec T2 (sauf `agg2`, `agg3`, connus). Nouveaux : `aggfrm1`, `strsub1`, `accsub1`, `allarr1`, `derfst2`.

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### Déclarations anticipées (début du corps)

**Ancre**

```ada
    procedure CODE_INTEGER_DECL		( TYPE_DECL :TREE );
    procedure CODE_FIXED_DECL			( TYPE_DECL :TREE );
    procedure CODE_FLOAT_DECL			( TYPE_DECL :TREE );

    procedure CODE_RECORD_DECL		( TYPE_DECL :TREE );
    procedure CODE_CONSTRAINED_RECORD_DECL	( TYPE_NAME : TREE; TYPE_SPEC : TREE );
```

**Bloc à remplacer**

```ada
    procedure CODE_UNCONSTRAINED_ARRAY_DECL	( TYPE_DECL :TREE );
```

**Bloc à insérer à la place**

```ada
    procedure CODE_UNCONSTRAINED_ARRAY_DECL	( TYPE_DECL :TREE;  MARQUER :BOOLEAN := TRUE );
```

### CODE_UNCONSTRAINED_ARRAY_DECL (en-tête)

**Ancre**

```ada

  end	CODE_FLOAT_DECL;
	---------------


			-----------------------------
```

**Bloc à remplacer**

```ada
  procedure		CODE_UNCONSTRAINED_ARRAY_DECL		( TYPE_DECL :TREE )
```

**Bloc à insérer à la place**

```ada
  procedure		CODE_UNCONSTRAINED_ARRAY_DECL		( TYPE_DECL :TREE;  MARQUER :BOOLEAN := TRUE )
```

### CODE_UNCONSTRAINED_ARRAY_DECL (corps : marquage conditionnel)

**Ancre**

```ada

      end;
    end	USEINFO_OFFSETS;
	---------------

  begin
```

**Bloc à remplacer**

```ada
    DI( CD_LEVEL,	  TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED,  TYPE_SPEC, TRUE );
```

**Bloc à insérer à la place**

```ada
    if  MARQUER  then										--| FALSE : sous-type sans contrainte, noeud
      DI( CD_LEVEL,	  TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );				--| PARTAGE avec le type de base
      DB( CD_COMPILED,  TYPE_SPEC, TRUE );
    end if;
```

### CODE_SUBTYPE_DECL (sous-type d'accès contraint ; sous-type de tableau sans contrainte)

**Ancre**

```ada
			--| subtype A3 is ACC (e) : contrainte du designe evaluee UNE
			--| fois, controlee, rangee (<sous-type>.__D_x) -- LRM 3.3.2
      PUT_LINE( SUBTYPE_STR & " = '" & SUBTYPE_STR & "'" );
      PUT_LINE( "namespace " & SUBTYPE_STR );
      declare
        DES	: TREE	:= D( SM_DESIG_TYPE, TYPE_SPEC );
```

**Bloc à remplacer**

```ada
      begin
        if  DES.TY = DN_CONSTRAINED_RECORD
	and then  not ( D( XD_SOURCE_NAME, DES ).TY = DN_SUBTYPE_ID
		    and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, DES ) ) = DES )
        then
	EXPRESSIONS.ELABORER_DISCRIMINANTS( DES );					-- designe ANONYME seulement
        end if;
      end;
      PUT_LINE( "end namespace" );

    else
      PUT_LINE( ";  CODE_SUBTYPE_DECL : TYPE_SPEC.TY PAS FAIT " & NODE_NAME'IMAGE( TYPE_SPEC.TY ) );
    end if;

  end	  CODE_SUBTYPE_DECL;
	--=================--
```

**Bloc à insérer à la place**

```ada
        BASE	: TREE	:= D( SM_BASE_TYPE, TYPE_SPEC );
      begin
        PUT_LINE( "VAR use__info, Q" );								--| patron d'acces, comme le type (CODE_ACCESS_DECL) :
        PUT_LINE( "VAR SIZ__, D" );								--| lu par un allocateur dont le designe est ce
        PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );					--| sous-type (NEW CA_UR'(...), c48009c)
        PUT_LINE( tab & "SA"  & tab & LVL_STR & ", use__info" );
        PUT_LINE( tab & "LI"  & tab & IMAGE( CODI.ADDR_SIZE * CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "SD"  & tab & LVL_STR & ", SIZ__" );
        PUT_LINE( "VAR DESIG__u, Q" );
        if  BASE.TY = DN_ACCESS  and then  D( XD_SOURCE_NAME, BASE ).TY = DN_TYPE_ID  then		--| patron du designe : celui de la base nommee
	  PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, BASE ) ) & ", " );
	  REGIONS_PATH( D( XD_SOURCE_NAME, BASE ) );
	  PUT_LINE( TYPE_INFO_STR( BASE ) & ".DESIG__u" );
        else
	  PUT_LINE( tab & "LI" & tab & "0" );
        end if;
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", DESIG__u" );
        if  DES.TY = DN_CONSTRAINED_RECORD
	and then  not ( D( XD_SOURCE_NAME, DES ).TY = DN_SUBTYPE_ID
		    and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, DES ) ) = DES )
        then
	EXPRESSIONS.ELABORER_DISCRIMINANTS( DES );					-- designe ANONYME seulement
        end if;
      end;
      PUT_LINE( "end namespace" );

    elsif  TYPE_SPEC.TY = DN_ARRAY  then							--| SUBTYPE STR IS STRING : le noeud est celui de la
      CODE_UNCONSTRAINED_ARRAY_DECL( SUBTYPE_DECL, MARQUER => FALSE );				--| base ; patron _STR propre au nom (STR (5 .. 9)
											--| y lit _STR.FST_1 ; c36205)
    else
      PUT_LINE( ";  CODE_SUBTYPE_DECL : TYPE_SPEC.TY PAS FAIT " & NODE_NAME'IMAGE( TYPE_SPEC.TY ) );
    end if;

  end	  CODE_SUBTYPE_DECL;
	--=================--
```


## `expander-expressions.adb`

### CODE_FIRST_LAST (branche « variable tableau » : formels exclus — correction 2)

**Ancre**

```ada
	      end;
	    end if;
	  end;
	end if;
        end;

```

**Bloc à remplacer**

```ada
        if  ( D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_CONSTRAINED_ARRAY )					-- UNE VARIABLE TABLEAU
	or ( D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_ARRAY  and  D( SM_DEFN, PREFIX_NAME ).TY = DN_CONSTANT_ID )
	or ( D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_ARRAY  and  D( SM_DEFN, PREFIX_NAME ).TY = DN_VARIABLE_ID )	-- variable non contrainte (SC : STRING := "..") : __u -> descripteur local a bornes reelles
```

**Bloc à insérer à la place**

```ada
        if  PREFIX_DEFN.TY not in CLASS_PARAM_NAME							--| formel : voie du doublet ci-dessous (c64109d)
        and then  ( ( D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_CONSTRAINED_ARRAY )				-- UNE VARIABLE TABLEAU
	or ( D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_ARRAY  and  D( SM_DEFN, PREFIX_NAME ).TY = DN_CONSTANT_ID )
	or ( D( SM_EXP_TYPE, PREFIX_NAME ).TY = DN_ARRAY  and  D( SM_DEFN, PREFIX_NAME ).TY = DN_VARIABLE_ID ) )	-- variable non contrainte (SC : STRING := "..") : __u -> descripteur local a bornes reelles
```

### CODE_FIRST_LAST / NORMAL_FIRST_LAST (déclaration de DIM — correction 7)

**Ancre**

```ada
	      CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID=> PREFIX_DEFN, TYPE_SPEC=> TYPE_SPEC, IS_LAST=> IS_LAST );

	    else
	      declare
	        PREFIX_TS	: TREE	:= D( SM_TYPE_SPEC, PREFIX_DEFN );
	        TYPE_RANGE  : TREE;
```

**Bloc à insérer après l'ancre**

```ada
	        DIM		: INTEGER	:= 1;
```

### CODE_FIRST_LAST / NORMAL_FIRST_LAST (bornes non statiques — correction 7)

**Ancre**

```ada
		  if  DIM_EXP /= TREE_VOID  then
		    NUM_DIM := DI( SM_VALUE, DIM_EXP );
		  end if;
		  for K in 1 .. NUM_DIM  loop			-- avancer jusqu'a la dimension
		    POP( IDX_S, IDX_TYPE );
		  end loop;
```

**Bloc à remplacer**

```ada
		  TYPE_RANGE := D( SM_RANGE, IDX_TYPE );
		end;
	        else
		TYPE_RANGE := D( SM_RANGE, PREFIX_TS ); -- scalaires : comportement d'origine
	        end if;

	        PUT( tab & "LI" & tab );
	        if  IS_LAST  then
		PUT_LINE( PRINT_NUM( D( SM_VALUE, D( AS_EXP2, TYPE_RANGE ) ) ) );
	        else
		PUT_LINE( PRINT_NUM( D( SM_VALUE, D( AS_EXP1, TYPE_RANGE ) ) ) );
	        end if;
	      end;
	    end if;

	  end		NORMAL_FIRST_LAST;
			-----------------
	end if;
```

**Bloc à insérer à la place**

```ada
		  DIM := NUM_DIM;
		  TYPE_RANGE := D( SM_RANGE, IDX_TYPE );
		end;
	        else
		TYPE_RANGE := D( SM_RANGE, PREFIX_TS ); -- scalaires : comportement d'origine
	        end if;

	        declare
		BORNE	: TREE	:= D( AS_EXP1, TYPE_RANGE );
		SV	: TREE;
	        begin
		if  IS_LAST  then
		  BORNE := D( AS_EXP2, TYPE_RANGE );
		end if;
		SV := D( SM_VALUE, BORNE );
		if  ( SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL )
		  or else  ( SV.PT /= HI  and then  SV.TY = DN_NUM_VAL )
		then
		  PUT_LINE( tab & "LI" & tab & PRINT_NUM( SV ) );					-- borne statique

		elsif  PREFIX_TS.TY = DN_CONSTRAINED_ARRAY  then					--| type tableau DERIVE a contrainte dynamique
		  PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, PREFIX_TS ) ) & ", " );		--| (TYPE T IS NEW P (F (5) .. 7)) : borne
		  REGIONS_PATH( D( XD_SOURCE_NAME, PREFIX_TS ) );					--| elaboree dans le patron, _T._FST_n
		  if  IS_LAST  then								--| (c34005c)
		    PUT_LINE( TYPE_INFO_STR( PREFIX_TS ) & "._LST_" & IMAGE( DIM ) );
		  else
		    PUT_LINE( TYPE_INFO_STR( PREFIX_TS ) & "._FST_" & IMAGE( DIM ) );
		  end if;

		elsif  PREFIX_TS.TY = DN_INTEGER  then						--| entier DERIVE a contrainte dynamique
		  CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID=> PREFIX_DEFN, TYPE_SPEC=> PREFIX_TS,	--| (TYPE I IS NEW INTEGER RANGE F (2) .. 9) :
						  IS_LAST=> IS_LAST );				--| patron _I.FST / _I.LST

		else										--| enumeration derivee : _T.FST est une
		  TROU( "CODE_FIRST_LAST borne non statique d'un type derive", PREFIX_TS );		--| etiquette de la table des litteraux
		end if;									--| (note conception_derives_contraints)
	        end;
	      end;
	    end if;

	  end		NORMAL_FIRST_LAST;
			-----------------
	end if;
```


## `expander-instructions.adb`

### CODE_PROCEDURE_CALL / INVERSE_RECURSE_ON_PARAMETERS (actuel `in` X.ALL — correction 5)

**Ancre**

```ada
	      PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & ANON & "__u" );

	      PUT_LINE( tab & "LVA " & LVL_STR & ", " & ANON & "_disp" );
	    end;

	  else
```

**Bloc à remplacer**

```ada
	    if  FRM_PRM_ID.TY = DN_IN_ID  then
	      EXPRESSIONS.CODE_SELECTED( ACT_PRM );							-- in : rvalue (historique, couvre aussi DN_ALL)
```

**Bloc à insérer à la place**

```ada
	    if  FRM_PRM_ID.TY = DN_IN_ID  and then  ACT_PRM.TY = DN_ALL  then				--| in : X.ALL scalaire ou d'acces, rvalue par
	      EXPRESSIONS.CODE_EXP( ACT_PRM );								--| CODE_EXP (CODE_SELECTED lit AS_DESIGNATOR, absent
												--| de DN_ALL : c41303o)
	    elsif  FRM_PRM_ID.TY = DN_IN_ID  then
	      EXPRESSIONS.CODE_SELECTED( ACT_PRM );							-- in : rvalue (historique)
```

### CODE_ASSIGN, destination DN_ALL (tableau contraint nommé — correction 6)

**Ancre**

```ada
	    PUT_LINE( tab & "BLKMOV" );
	  end if;

	elsif  DST_TYPE.TY = DN_ARRAY or else DST_TYPE.TY = DN_CONSTRAINED_ARRAY  then
	  if  SRC_EXP.TY = DN_AGGREGATE  then
	    EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, DST_TYPE );
```

**Bloc à insérer après l'ancre**

```ada
	  elsif  DST_TYPE.TY = DN_CONSTRAINED_ARRAY						--| designe tableau contraint NOMME : BLKMOV,
	    and then  ( D( XD_SOURCE_NAME, DST_TYPE ).TY = DN_TYPE_ID				--| LEN = SIZ du patron du type (comme la voie
		      or else  D( XD_SOURCE_NAME, DST_TYPE ).TY = DN_SUBTYPE_ID )			--| variable) ; c41303b/j
	  then
	    PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DST_TYPE ) ) & ", " );
	    CODI.REGIONS_PATH( D( XD_SOURCE_NAME, DST_TYPE ) );
	    PUT_LINE( CODI.TYPE_INFO_STR( DST_TYPE ) & ".SIZ__" );					-- SIZ (bits)
	    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	    PUT_LINE( tab & "DIV" );									-- LEN en octets
	    if  SRC_EXP.TY = DN_STRING_LITERAL  then
	      EXPRESSIONS.CODE_STRING_LITERAL( SRC_EXP, IDL.ANONYMOUS_NAME_AT( SRC_EXP ) );
	      PUT_LINE( tab & "LCA" & tab & IDL.ANONYMOUS_NAME_AT( SRC_EXP ) & ".data_ptr" );
	      PUT_LINE( tab & "LA" );									-- @SRC = data_ptr
	    elsif  SRC_EXP.TY = DN_SLICE  then
	      EXPRESSIONS.CODE_SLICE( SRC_EXP, IS_DESTINATION => TRUE );				-- @src, len_src
	      PUT_LINE( tab & "DROP" );								-- longueur = celle de la destination
	    else
	      EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );
	    end if;
	    PUT_LINE( tab & "BLKMOV" );

```

### CODE_ASSIGN / DESTINATION_USED_OBJECT_ID (agrégat vers un formel tableau — correction 1)

**Ancre**

```ada
	  end if;
	  CODI.STORE( DEFN );

	elsif  NAME_TYPE.TY = DN_ARRAY  or  NAME_TYPE.TY = DN_CONSTRAINED_ARRAY  then				-- OBJET ASSIGNE TABLEAU

	  if  SRC_EXP.TY = DN_AGGREGATE  then
```

**Bloc à remplacer**

```ada
	    CODE_OBJECT( DEFN );									-- @DST (data) — chemin valide, inchange
```

**Bloc à insérer à la place**

```ada
	    if  DEFN.TY in CLASS_PARAM_NAME  then							--| formel tableau : @donnees lues dans le
	      CODI.LOAD_MEM( DEFN );									--| doublet, comme la voie BLKMOV ci-dessous
	      PUT_LINE( tab & "LA" );									--| (CODE_OBJECT emettait LVA niv, ARR :
	    else											--| symbole introuvable, c64109)
	      CODE_OBJECT( DEFN );									-- @DST (data) — chemin valide, inchange
	    end if;
```

