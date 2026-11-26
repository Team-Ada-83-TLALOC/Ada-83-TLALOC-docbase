# Lot 18 — énumération dérivée contrainte (`_T__base`) ; `T'BASE'FIRST`

*24 novembre 2026. Relatif à l'état après le lot 17. Note : `conception_derives_contraints.md` (suffixe `__base` validé le 24 novembre).*

## Contenu

**1. Énumération dérivée contrainte.** Pour `TYPE T IS NEW P RANGE A .. B` (ou `NEW S`, `S` sous-type contraint), l'analyse crée une base dérivée anonyme et un sous-type, tous deux nommés `T`.
- `CODE_ENUMERATION_DECL` émet la table des littéraux dans **`_T__base`** (`CD_LEVEL` et `CD_COMPILED` sur la base), puis `_T` comme un patron de sous-type d'énumération : `use__info`, `SIZ__`, `VAR FST, LST` élaborées depuis la contrainte, `PARENT__u` vers `_T__base.use__info`.
- `TYPE_INFO_STR` : pour un nœud **énumération** dont le nom désigne un autre nœud (le sous-type) qui l'a pour base, l'espace est `'_' & nom & "__base"`. La règle est limitée aux énumérations : les dérivés entiers gardent `_I` pour leur base (leurs `FST`, `LST` sont déjà des variables).
- `CODE_IMAGE` trouve la table par `TYPE_INFO_STR` au lieu de fabriquer le nom.
- `NORMAL_FIRST_LAST` : la borne non statique d'une énumération dérivée se lit dans `_T.FST` / `_T.LST`, comme pour un entier (le `TROU` du lot 16 tombe).

Avant ce lot, `_T.FST` désignait une **étiquette** de la table des littéraux : le contrôle d'élaboration de `X : T := E3` lisait le cadre à cet offset, d'où le SIGSEGV de `derfst0`.

**2. `'BASE'FIRST` et `'BASE'LAST`** (`NORMAL_FIRST_LAST`). Ces cas plantaient ou tombaient en TROU ; ils aboutissent maintenant, ce qui a révélé l'erreur :
- `S'BASE'FIRST` (`S` sous-type) prenait la voie du sous-type et lisait `_S.FST` ;
- `T'BASE'FIRST` (`T` type) relisait `SM_TYPE_SPEC` du nom en ignorant `'BASE`.

Les deux suivent maintenant `PREFIX_TYPE_SPEC`, qui tient compte de `'BASE`. La base a des bornes statiques : `LI`.

Hors lot : flottants et fixes dérivés (`c34003c`, `'BASE'FIRST` par la branche `DN_FLOAT`, même défaut de nommage).

## Mesures

| Compilateur | Lot 17 | Lot 18 | Perdus | TROU |
|---|---|---|---|---|
| T1m | 672 | **678** | 0 | 150 → 147 |
| T2 | 672 | **678** | 0 | 150 → 147 |

- Gagnés : c25003a, c34001c, c34001f, c34002c, c35502o, c35508o. c34001a/d avancent jusqu'au TROU `'VALUE` non entier.
- Point fixe T2 = T3. Taille de T2 : +71 640 octets, entièrement dus au code ajouté à l'expanseur (à sources égales, les compilateurs des lots 17 et 18 produisent les mêmes FINC pour TLALOC).
- Témoins : tous passent avec T1m et T2 (sauf `agg2`, `agg3`). Nouveau : `derenum1` (élaboration, `'FIRST`, `'IMAGE`, `'SUCC`, appartenance, contrôles, `'BASE'FIRST` d'énumérations et d'un entier dérivé ; dérivé non contraint et sous-type ordinaire pour la non-régression).

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations-types_decls.adb`

### CODE_ENUMERATION_DECL (déclarations : BASE)

**Ancre**

```ada
  procedure		CODE_ENUMERATION_DECL	( TYPE_DECL :TREE )
  is			---------------------

    TYPE_ID	: TREE		:= D( AS_SOURCE_NAME, TYPE_DECL );
    TYPE_SPEC	: TREE		:= D( SM_TYPE_SPEC, TYPE_ID );
    TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_ID ) );
```

**Bloc à insérer après l'ancre**

```ada
    BASE		: TREE		:= D( SM_BASE_TYPE, TYPE_SPEC );
```

### CODE_ENUMERATION_DECL (corps : énumération dérivée contrainte, _T__base et _T)

**Ancre**

```ada
	-------------------

  begin
    DI( CD_LEVEL,	  TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED,  TYPE_SPEC, TRUE );

```

**Bloc à remplacer**

```ada
    if  CODI.DEBUG  then NEW_LINE; PUT_LINE( tab50 & "; " & TYPE_STR & " ENUMERATION TYPE INFO" ); end if;

    PUT_LINE( TYPE_STR & " = '" & TYPE_STR & "'" );
    PUT_LINE( "namespace " & TYPE_STR );
    PUT_LINE( "VAR use__info, Q" );

```

**Bloc à insérer à la place**

```ada
    if  BASE /= TREE_VOID  and then  BASE /= TYPE_SPEC  and then  BASE.TY = DN_ENUMERATION  then
			--| Enumeration DERIVEE CONTRAINTE (TYPE T IS NEW P RANGE A .. B, ou NEW S,
			--| S sous-type contraint) : SM_TYPE_SPEC (T) est un SOUS-TYPE de la base
			--| derivee anonyme, qui porte aussi le nom T.  La table des litteraux va
			--| dans _T__base (TYPE_INFO_STR de la base) ; _T est un patron de sous-type
			--| (FST, LST elaborees, PARENT__u) -- note conception_derives_contraints.
      DI( CD_LEVEL,    BASE, INTEGER( CODI.CUR_LEVEL ) );
      DB( CD_COMPILED, BASE, TRUE );
      declare
        BASE_STR	:constant STRING	:= TYPE_INFO_STR( BASE );				-- _T__base
        LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        SIZE_CHAR	: CHARACTER	:= OPER_SIZ_CHAR( TYPE_SPEC );
        RNG		: TREE		:= D( SM_RANGE, TYPE_SPEC );
      begin
        PUT_LINE( BASE_STR & " = '" & BASE_STR & "'" );
        PUT_LINE( "namespace " & BASE_STR );
        PUT_LINE( "VAR use__info, Q" );
        PUT_LINE( "BEGIN_BLOC_DEF" );
        CODE_ENUM_LITERAL_S( D( SM_LITERAL_S, BASE ) );
        PUT_LINE( "END_BLOC_DEF " & IMAGE( DI( CD_IMPL_SIZE, BASE ) )
			& ',' & INTEGER'IMAGE( MIN_REP ) & ',' & INTEGER'IMAGE( MAX_REP ) );
        PUT_LINE( tab & "LCA" & tab & "SIZ" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
        PUT_LINE( "end namespace");

        PUT_LINE( TYPE_STR & " = '" & TYPE_STR & "'" );					-- _T : patron de sous-type
        PUT_LINE( "namespace " & TYPE_STR );						-- (meme forme qu'ENUMERATION_SUBTYPE)
        PUT_LINE( "VAR use__info, Q" );
        PUT_LINE( "VAR SIZ__, D" );
        PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
        PUT_LINE( "VAR FST, " & SIZE_CHAR );
        PUT_LINE( "VAR LST, " & SIZE_CHAR );
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, BASE ) ) );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );
        EXPRESSIONS.CODE_EXP( D( AS_EXP1, RNG ) );
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );
        EXPRESSIONS.CODE_EXP( D( AS_EXP2, RNG ) );
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );
        PUT_LINE( "VAR PARENT__u, Q" );
        PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & BASE_STR & ".use__info" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", PARENT__u" );
        PUT_LINE( "end namespace" );
      end;
      return;
    end if;

    if  CODI.DEBUG  then NEW_LINE; PUT_LINE( tab50 & "; " & TYPE_STR & " ENUMERATION TYPE INFO" ); end if;

    PUT_LINE( TYPE_STR & " = '" & TYPE_STR & "'" );
    PUT_LINE( "namespace " & TYPE_STR );
    PUT_LINE( "VAR use__info, Q" );

```


## `expander-expressions.adb`

### CODE_FIRST_LAST / NORMAL_FIRST_LAST (S'BASE'FIRST : pas la voie du sous-type)

**Ancre**

```ada
		PUT_LINE( "LST" );
	        else
		PUT_LINE( "FST" );
	        end if;
	      end;

```

**Bloc à remplacer**

```ada
	    elsif PREFIX_DEFN.TY = DN_SUBTYPE_ID  and then
		( TYPE_SPEC.TY = DN_INTEGER  or else  TYPE_SPEC.TY = DN_ENUMERATION
		  or else  TYPE_SPEC.TY = DN_FIXED )  then
	      CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID=> PREFIX_DEFN, TYPE_SPEC=> TYPE_SPEC, IS_LAST=> IS_LAST );

	    else
	      declare
	        PREFIX_TS	: TREE	:= D( SM_TYPE_SPEC, PREFIX_DEFN );
	        TYPE_RANGE  : TREE;
	        DIM		: INTEGER	:= 1;
	      begin
```

**Bloc à insérer à la place**

```ada
	    elsif PREFIX_DEFN.TY = DN_SUBTYPE_ID  and then  not PREFIX_HAS_BASE  and then		--| S'BASE'FIRST : bornes de la BASE (ci-dessous)
		( TYPE_SPEC.TY = DN_INTEGER  or else  TYPE_SPEC.TY = DN_ENUMERATION
		  or else  TYPE_SPEC.TY = DN_FIXED )  then
	      CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID=> PREFIX_DEFN, TYPE_SPEC=> TYPE_SPEC, IS_LAST=> IS_LAST );

	    else
	      declare
	        PREFIX_TS	: TREE	:= D( SM_TYPE_SPEC, PREFIX_DEFN );
	        TYPE_RANGE  : TREE;
	        DIM		: INTEGER	:= 1;
	      begin
	        if  PREFIX_HAS_BASE  then							--| T'BASE'FIRST : la base (PREFIX_TYPE_SPEC),
		PREFIX_TS := TYPE_SPEC;							--| pas le sous-type nomme (c34001c, c34002c)
	        end if;
```

### CODE_FIRST_LAST / NORMAL_FIRST_LAST (T'BASE'FIRST : la base ; borne non statique d'une énumération dérivée)

**Ancre**

```ada
		  if  IS_LAST  then								--| (c34005c)
		    PUT_LINE( TYPE_INFO_STR( PREFIX_TS ) & "._LST_" & IMAGE( DIM ) );
		  else
		    PUT_LINE( TYPE_INFO_STR( PREFIX_TS ) & "._FST_" & IMAGE( DIM ) );
		  end if;

```

**Bloc à remplacer**

```ada
		elsif  PREFIX_TS.TY = DN_INTEGER  then						--| entier DERIVE a contrainte dynamique
		  CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID=> PREFIX_DEFN, TYPE_SPEC=> PREFIX_TS,	--| (TYPE I IS NEW INTEGER RANGE F (2) .. 9) :
						  IS_LAST=> IS_LAST );				--| patron _I.FST / _I.LST

		else										--| enumeration derivee : _T.FST est une
		  TROU( "CODE_FIRST_LAST borne non statique d'un type derive", PREFIX_TS );		--| etiquette de la table des litteraux
		end if;									--| (note conception_derives_contraints)
```

**Bloc à insérer à la place**

```ada
		elsif  PREFIX_TS.TY = DN_INTEGER  or else  PREFIX_TS.TY = DN_ENUMERATION  then	--| entier ou enumere DERIVE a contrainte dynamique
		  CODE_SCALAR_SUBTYPE_FIRST_LAST( SUBTYPE_ID=> PREFIX_DEFN, TYPE_SPEC=> PREFIX_TS,	--| (TYPE I IS NEW INTEGER RANGE F (2) .. 9) :
						  IS_LAST=> IS_LAST );				--| patron _I.FST / _I.LST

		else										--| (enumere : _T.FST est une VAR depuis
		  TROU( "CODE_FIRST_LAST borne non statique d'un type derive", PREFIX_TS );		--| le lot 18, base dans _T__base)
		end if;
```

### CODE_IMAGE (table des littéraux par TYPE_INFO_STR)

**Ancre**

```ada
        -- descripteur resultat, puis parametres en ordre source) ; on
        -- empile IMAGES = use__info+16 du type de base, le doublet
        -- contractuel pose par END_BLOC_DEF (pieges n 29 et 87) --
        -- directement un doublet STRING, zero copie.
	declare
	  TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, TS );
```

**Bloc à remplacer**

```ada
	  TYPE_NAME_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	begin
	  PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, TS ) ) & ", " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & ".use__info" );
	  PUT_LINE( tab & "LI" & tab & "16" );
	  PUT_LINE( tab & "ADD" );
```

**Bloc à insérer à la place**

```ada
	  TYPE_NAME_STR	:constant STRING	:= TYPE_INFO_STR( TS );			-- _T__base pour une derivee contrainte
	begin
	  PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, TS ) ) & ", " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & ".use__info" );
	  PUT_LINE( tab & "LI" & tab & "16" );
	  PUT_LINE( tab & "ADD" );
```


## `expander-utils.adb`

### TYPE_INFO_STR (règle __base)

**Ancre**

```ada
	-- bug en attente.
    SRC		: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
    NAME_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, SRC ) );
  begin
    if  SRC.TY in CLASS_VC_NAME  then
      return  NAME_STR & "__type";
```

**Bloc à insérer après l'ancre**

```ada
    elsif  TYPE_SPEC.TY = DN_ENUMERATION							--| base ANONYME d'une enumeration derivee
      and then  SRC.TY = DN_TYPE_ID								--| contrainte (TYPE T IS NEW P RANGE A .. B) :
      and then  D( SM_TYPE_SPEC, SRC ) /= TYPE_SPEC					--| le nom T designe le sous-type, la base a
      and then  D( SM_BASE_TYPE, D( SM_TYPE_SPEC, SRC ) ) = TYPE_SPEC			--| son propre espace _T__base (table des
    then											--| litteraux) -- note conception_derives_
      return  NAME_STR & "__base";							--| contraints
```

