# Lot 35 — Agrégats multidimensionnels en opérande, résultats de fonction multidimensionnels (dette D6, première partie)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).

Deux fichiers de `src/expander/` : `expander-expressions.adb` et `expander-instructions.adb`. Ni le frontal ni le
runtime ne changent. Le patch `lot35.patch` s'applique sur l'état du lot 34 (`patch -p1`). Témoins : `agg2d1`,
`fonc2d1`. Note : `claude/conception_agregats_multidim.md` (validée le 26 novembre, en deux lots ; celui-ci est la
construction, les contrôles de LRM 4.3.2 forment le lot 36).

**1. Agrégat multidimensionnel en opérande** (`OPERANDE_MULTIDIM`, appelée par CODE_ARRAY_AGGREGATE_OPERAND à la
place du TROU D6). Dans toutes les formes vues (`=`, `/=`, actuel d'un formel non contraint, agrégat qualifié d'un type
non contraint), le type de l'agrégat est le type tableau **non contraint** : les bornes viennent de l'agrégat.
- Dimension K : premier sous-agrégat de profondeur K. Contexte contraint si `others` ou positionnel ; intervalle du
  frontal (`SM_DISCRETE_RANGE`) ; choix nommés : min .. max ; positionnel : `S'FIRST .. S'FIRST + N − 1`, S sous-type
  d'indice K ; **sous-agrégat chaîne** (`("AB", "CD")`) : positionnel de la longueur du littéral (`""` compte pour un).
- Bloc info anonyme à la **disposition des types** (dimension intérieure d'abord) :
  `SIZ__ | _COMP_SIZ | _FST_n | _LST_n | _SIZ_n-1 | _FST_n-1 | _LST_n-1 | … | _SIZ_1 | _FST_1 | _LST_1`. `_SIZ_K` est
  la taille d'une tranche de la dimension K (`COMP_SIZ × Π LEN_j`, j > K). Données sur la co-pile.
- Remplissage par `CODE_AGGREGATE` / `CODE_ARRAY_AGGREGATE`, qui lit les bornes de toutes les dimensions dans ce bloc
  (contexte `INFO_AGG_VAR`, généralisation de `DESC_AGG_VAR`). Le repli de `ADD_INDEX_DIMENSION` sur l'intervalle
  **entier** du sous-type d'indice, faux pour une dimension positionnelle, n'est plus emprunté sur ce chemin.
- `CODE_QUALIFIED` : un agrégat qualifié multidimensionnel d'un type non contraint (`M'((1, 2), (3, 4))`) passe par
  la même procédure (il plantait : la voie existante ne connaît qu'une dimension et un seul choix intervalle).

**2. Égalité de tableaux multidimensionnels** (défaut préexistant, révélé en écrivant le témoin). `SETUP_OPERAND`
calculait la longueur sur la **dimension 1** seule, donc `BLKCMP` ne comparait que la première ligne : `A = B` était
vrai pour deux objets 2 × 2 dont la seconde ligne diffère. Désormais : longueur = produit des longueurs ; égalité si
longueurs totales égales **et** (tableaux nuls, toujours égaux en Ada 83, c45264a, **ou** longueurs égales dans
chaque dimension : 2 × 3 /= 3 × 2).

**3. Résultat de fonction multidimensionnel** (défaut préexistant de même nature). Le lieu-résultat
(`PREPARE_ARRAY_RESULT_PLACE`) déclarait un bloc info à une dimension, et le `return` (CODE_RETURN) en copiait 16
octets : pour un tableau 2-D, la dimension 1 était perdue. Le lieu-résultat suit maintenant le nombre de dimensions
du type du résultat, et `return` copie `16 + 12 × (N − 1)` octets. `F (X)'FIRST (K)` et `F (X) (I, J)` lisent les bornes
et les pas par l'info du **doublet** (`CHAMP_INFO`, offsets du type du résultat), ce qui vaut aussi pour un résultat
de sous-type **contraint** (patron du sous-type, au lieu d'un `<anon>_info` qui n'existe pas : symbole introuvable).

**Hors lot** :
- contrôles de LRM 4.3.2 (mêmes bornes pour tous les sous-agrégats d'une dimension, bornes dans le sous-type
  d'indice, évaluations des choix) : lot 36 (c43207a/b, c43211a, c43212a, c43213a) ;
- `return` d'une valeur vers un sous-type résultat **contraint** : les bornes du sous-type sont écrasées par celles
  de la valeur (`return "WHO"` pour `STR (3 .. 5)` rend 1 .. 3 ; c42007i) ; défaut préexistant, LRM 5.8 ;
- composants tableau multidimensionnels en ligne et composants dynamiques multidimensionnels (c43103b, c64109b).

**Résultats.** T1m 795 → 807, T2 798 → 810 : mêmes 12 gagnés (c34007i, c41101d, c43204i, c43205a, c43205c, c43205g, c43205i, c43209a, c43214d, c45264a, c45264c, c62004a), 0 perdu des deux côtés ; TROU 114 → 88. Point fixe T2 = T3 (8 712 048 octets, +94 Ko). Tous les témoins passent avec T1 et avec T2, plus `agg2d1` et `fonc2d1`.



## `expander-expressions.adb`

### Déclarations du corps d'EXPRESSIONS : contexte INFO_AGG_VAR / INFO_AGG_LEN

**Ancre**

```ada
  DESC_AGG_VAR	: STRING( 1 .. 32 );
  DESC_AGG_LEN	: NATURAL		:= 0;

```

**Bloc à insérer après l'ancre**

```ada
	-- Lot 35 (dette D6) : agregat MULTIDIMENSIONNEL en operande -- bornes de
	-- TOUTES les dimensions lues dans le bloc info anonyme INFO_AGG_VAR (niveau
	-- courant), calculees par CODE_ARRAY_AGGREGATE_OPERAND d'apres l'agregat.
	-- Pose par CODE_ARRAY_AGGREGATE_OPERAND, consomme (et efface) a l'entree de
	-- CODE_ARRAY_AGGREGATE.
  INFO_AGG_VAR	: STRING( 1 .. 64 );
  INFO_AGG_LEN	: NATURAL		:= 0;

```

### CODE_INDEXED, préfixe appel de fonction — nouveau : CHAMP_INFO (info lue par le doublet)

**Ancre**

```ada
        INDEX_NUM : INTEGER := 1;
        NB_DIMS   : INTEGER := 0;

```

**Bloc à insérer après l'ancre**

```ada
        RES_TYPE  : TREE    := D( SM_EXP_TYPE, NAME );

        procedure CHAMP_INFO ( NOM :STRING ) is						--| lot 35 : [info + offset NOM du type
        begin										--| du resultat], info lue par le doublet
	PUT( tab & "LID " & LVL_STR & ", " & ANON & "_inf, " );
	REGIONS_PATH( D( XD_SOURCE_NAME, RES_TYPE ) );
	PUT_LINE( TYPE_INFO_STR( RES_TYPE ) & "." & NOM );
        end CHAMP_INFO;

```

### CODE_INDEXED, appel de fonction, INDEX : bornes et pas lus par CHAMP_INFO

**Ancre**

```ada
	-- PILIER CHECKS (E-C) : FST_1 <= index <= LST_1 (LRM 4.1.1)
	if  CODI.CHECKS_ENABLED  then
	  PUT_LINE( tab & "DUP" );
```

**Bloc à remplacer**

```ada
	  PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & ANON & "_info._FST_" & INDEX_NUM_IMG );
	  PUT_LINE( tab & "CLT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & ANON & "_info._LST_" & INDEX_NUM_IMG );
	  PUT_LINE( tab & "CGT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	end if;

	PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & ANON & "_info._FST_" & INDEX_NUM_IMG );
	PUT_LINE( tab & "SUB" );
	PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & ANON & "_info._COMP_SIZ" );
```

**Bloc à insérer à la place**

```ada
	  CHAMP_INFO( "FST_" & INDEX_NUM_IMG );
	  PUT_LINE( tab & "CLT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  PUT_LINE( tab & "DUP" );
	  CHAMP_INFO( "LST_" & INDEX_NUM_IMG );
	  PUT_LINE( tab & "CGT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	end if;

	CHAMP_INFO( "FST_" & INDEX_NUM_IMG );
	PUT_LINE( tab & "SUB" );
	if  INDEX_NUM < NB_DIMS  then							--| lot 35 : pas de la dimension =
	  CHAMP_INFO( "SIZ_" & INDEX_NUM_IMG );						--| taille d'une tranche
	else
	  CHAMP_INFO( "COMP_SIZ" );
	end if;
```

### CODE_INDEXED, appel de fonction : info du doublet rangée dans `<anon>_inf`

**Ancre**

```ada

      begin
        CODE_EXP( NAME );			 -- appel : laisse @doublet anonyme
```

**Bloc à insérer après l'ancre**

```ada
        PUT_LINE( "VAR" & tab & ANON & "_inf, Q" );						--| lot 35 : info du doublet
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "LA  ,  8" );
        PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "_inf" );
```

### CODE_INDEXED, appel de fonction : garde D6 retirée

**Ancre**

```ada
	end loop;
        end;

```

**Bloc à remplacer**

```ada
        if  NB_DIMS > 1  then			 -- dette D6 : bloc info anonyme 1-dim
	PUT_LINE( "; CODE_INDEXED : prefixe appel de fonction multi-dim non gere (D6)" );
	raise PROGRAM_ERROR;		 -- refus bruyant (piege n 53)
        end if;
```

**Bloc à insérer à la place**

```ada
(rien)
```

### PREPARE_ARRAY_RESULT_PLACE : bloc info à N dimensions

**Ancre**

```ada
			--| FUNCTION_CALL parametre en CALL_NODE.
    ANON	:constant STRING	:= ANONYMOUS_NAME_AT( CALL_NODE );
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
```

**Bloc à remplacer**

```ada
  begin
      PUT_LINE( "VAR" & tab & ANON & "_disp, Q" );
      PUT_LINE( "VAR" & tab & ANON & "__u,   Q" );
      PUT_LINE( "namespace " & ANON & "_info" );
      PUT_LINE( "  VAR SIZ__, D" );
      PUT_LINE( "  VAR _COMP_SIZ, D" );
      PUT_LINE( "  VAR _FST_1, D" );
      PUT_LINE( "  VAR _LST_1, D" );
```

**Bloc à insérer à la place**

```ada
    RES_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, CALL_NODE ) );
    N		: NATURAL		:= 0;						--| lot 35 (dette D6) : dimensions
  begin
      if  RES_TYPE.TY = DN_ARRAY  or else  RES_TYPE.TY = DN_CONSTRAINED_ARRAY  then	--| du resultat ; bloc info a la
        declare									--| disposition des types (dimension
	IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, RES_TYPE ) ) ) );	--| interieure d'abord)
	IDX	: TREE;
        begin
	while  not IS_EMPTY( IDX_S )  loop
	  POP( IDX_S, IDX );
	  N := N + 1;
	end loop;
        end;
      end if;
      if  N = 0  then
        N := 1;
      end if;
      PUT_LINE( "VAR" & tab & ANON & "_disp, Q" );
      PUT_LINE( "VAR" & tab & ANON & "__u,   Q" );
      PUT_LINE( "namespace " & ANON & "_info" );
      PUT_LINE( "  VAR SIZ__, D" );
      PUT_LINE( "  VAR _COMP_SIZ, D" );
      PUT_LINE( "  VAR _FST_" & IMAGE( N ) & ", D" );
      PUT_LINE( "  VAR _LST_" & IMAGE( N ) & ", D" );
      for  K  in reverse  1 .. N - 1  loop
        PUT_LINE( "  VAR _SIZ_" & IMAGE( K ) & ", D" );
        PUT_LINE( "  VAR _FST_" & IMAGE( K ) & ", D" );
        PUT_LINE( "  VAR _LST_" & IMAGE( K ) & ", D" );
      end loop;
```

### CODE_FUNCTION_PREFIX_ATTRIBUTE — nouveau : CHAMP_INFO ; variables DIM_K, RES_TYPE

**Ancre**

```ada
      ANON	:constant STRING	:= ANONYMOUS_NAME_AT( PREFIX_NAME );	-- MEME nom que PREPARE_ARRAY_RESULT_PLACE
      LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      DIM_EXP	: TREE		:= D( AS_EXP, ATTRIBUTE );
```

**Bloc à insérer après l'ancre**

```ada
      DIM_K	: INTEGER		:= 1;
      RES_TYPE	: TREE		:= D( SM_EXP_TYPE, PREFIX_NAME );

      procedure	CHAMP_INFO	( NOM :STRING )						--| lot 35 : [info + offset NOM du type]
      is
      begin
        PUT( tab & "LID " & LVL_STR & ", " & ANON & "_inf, " );
        REGIONS_PATH( D( XD_SOURCE_NAME, RES_TYPE ) );
        PUT_LINE( TYPE_INFO_STR( RES_TYPE ) & "." & NOM );
      end	CHAMP_INFO;
```

### CODE_FUNCTION_PREFIX_ATTRIBUTE : dimension K, bornes lues par le doublet

**Ancre**

```ada
        raise PROGRAM_ERROR;						-- refus bruyant (piege n 53)
      end if;

```

**Bloc à remplacer**

```ada
      if  DIM_EXP /= TREE_VOID  and then  DI( SM_VALUE, DIM_EXP ) /= 1  then
        PUT_LINE( "; CODE_ATTRIBUTE : prefixe appel, dimension > 1 non geree (D6)" );
        raise PROGRAM_ERROR;
      end if;

      CODE_EXP( PREFIX_NAME );						-- appel : laisse @doublet anonyme
      PUT_LINE( tab & "DROP" );						-- bornes lues via <anon>_info, pas via le doublet

      if	   CHN_ATTR( 1 ) = 'F'  and then  CHN_ATTR( 2 ) = 'I'  then -- FIRST
        PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & ANON & "_info._FST_1" );

      elsif  CHN_ATTR( 1 ) = 'L'  and then  CHN_ATTR( 2 ) = 'A'  then -- LAST
        PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & ANON & "_info._LST_1" );

      elsif  CHN_ATTR( 1 ) = 'L'  and then  CHN_ATTR( 2 ) = 'E'  then -- LENGTH
        PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & ANON & "_info._LST_1" );
        PUT_LINE( tab & "LD" & tab & LVL_STR & ", " & ANON & "_info._FST_1" );
```

**Bloc à insérer à la place**

```ada
      if  DIM_EXP /= TREE_VOID  and then  DI( SM_VALUE, DIM_EXP ) > 1  then		--| lot 35 (dette D6) : dimension K
        DIM_K := DI( SM_VALUE, DIM_EXP );							--| du bloc info du lieu-resultat
      end if;

      CODE_EXP( PREFIX_NAME );						-- appel : laisse @doublet
      PUT_LINE( tab & "LA  ,  8" );						--| lot 35 : bornes lues par l'info du DOUBLET,
      PUT_LINE( "VAR" & tab & ANON & "_inf, Q" );					--| aux offsets du type du resultat (lieu-resultat
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & ANON & "_inf" );			--| anonyme, ou patron d'un sous-type contraint)

      if	   CHN_ATTR( 1 ) = 'F'  and then  CHN_ATTR( 2 ) = 'I'  then -- FIRST
        CHAMP_INFO( "FST_" & IMAGE( DIM_K ) );

      elsif  CHN_ATTR( 1 ) = 'L'  and then  CHN_ATTR( 2 ) = 'A'  then -- LAST
        CHAMP_INFO( "LST_" & IMAGE( DIM_K ) );

      elsif  CHN_ATTR( 1 ) = 'L'  and then  CHN_ATTR( 2 ) = 'E'  then -- LENGTH
        CHAMP_INFO( "LST_" & IMAGE( DIM_K ) );
        CHAMP_INFO( "FST_" & IMAGE( DIM_K ) );
```

### CODE_ARRAY_AGGREGATE_OPERAND — nouveau : OPERANDE_MULTIDIM (locales BORNE_DE, INDICE_FIRST, BORNES_DIM, MIN_MAX, PREMIER_SOUS_AGREGAT)

**Ancre**

```ada

	    end	CODE_CONTEXT_BOUND;
		------------------
```

**Bloc à insérer après l'ancre**

```ada

			-----------------
	    procedure	OPERANDE_MULTIDIM
	    is		-----------------
	      -- Lot 35 (dette D6, LRM 4.3.2) : agregat a N > 1 dimensions en
	      -- operande.  Bornes de la dimension K : PREMIER sous-agregat de
	      -- profondeur K (contexte contraint si others ou positionnel, choix
	      -- nommes min .. max, positionnel S'FIRST .. S'FIRST + N - 1).  Bloc
	      -- info anonyme a la disposition des types, dimension interieure
	      -- d'abord : SIZ__, _COMP_SIZ, _FST_n, _LST_n, _SIZ_n-1, _FST_n-1, ...,
	      -- _SIZ_1, _FST_1, _LST_1 (_SIZ_K : taille d'une tranche, en bits).
	      -- Remplissage : CODE_ARRAY_AGGREGATE lit les bornes dans ce bloc.
	      INFO	:constant STRING	:= ANON & "_info";
	      N		: NATURAL		:= NB_DIMENSIONS;
	      BASE_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, CONTEXT_TYPE ) );
	      IDX_S	: SEQ_TYPE		:= LIST( D( SM_INDEX_S, BASE_TYPE ) );
	      IDX	: TREE;
	      SUB	: TREE		:= AGG;

			---------
	      procedure	BORNE_DE	( NOM :STRING;  K :NATURAL )
	      is		---------
	      begin
	        PUT_LINE( tab & "LD  " & LVL & ", " & INFO & "." & NOM & "_" & IMAGE( K ) );
	      end	BORNE_DE;
		--------

			-------------
	      procedure	INDICE_FIRST	( IDX_NODE :TREE )						--| S'FIRST, S sous-type d'indice
	      is		-------------							--| (idiome CODE_INDEX_SUBTYPE_FIRST)
	        IDX_TYPE	: TREE		:= IDX_NODE;
	        IDX_RANGE	: TREE;
	        FST	: TREE;
	      begin
	        if  IDX_TYPE.TY = DN_INDEX  then
		IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
	        end if;
	        IDX_RANGE := D( SM_RANGE, IDX_TYPE );
	        if  IDX_RANGE.TY = DN_RANGE  then
		FST := D( AS_EXP1, IDX_RANGE );
		if  FST.TY = DN_ENUMERATION_ID  or else  FST.TY = DN_CHARACTER_ID  then
		  PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_REP, FST ) ) );
		else
		  CODE_EXP( FST );
		end if;
	        else
		CODE_DISCRETE_RANGE_BOUND( IDX_RANGE, IS_LAST => FALSE );
	        end if;
	      end	INDICE_FIRST;
		------------

			----------
	      procedure	BORNES_DIM	( K :NATURAL;  S :TREE;  IDX_NODE :TREE )
	      is		----------
	        FST_V	:constant STRING	:= INFO & "._FST_" & IMAGE( K );
	        LST_V	:constant STRING	:= INFO & "._LST_" & IMAGE( K );
	        R	: TREE		:= D( SM_DISCRETE_RANGE, S );
	        NB_POS	: NATURAL		:= 0;
	        NB_NOM	: NATURAL		:= 0;
	        OTH	: BOOLEAN		:= FALSE;
	        SEQ	: SEQ_TYPE;
	        ASSOC	: TREE;
	        CHOICES	: SEQ_TYPE;
	        CH	: TREE;
	        PREMIER	: BOOLEAN		:= TRUE;

			--------
	        procedure	MIN_MAX	( EST_MAX :BOOLEAN )					--| pile : valeur candidate
	        is		--------
		V	:constant STRING	:= LABEL_STR( NEW_LABEL );
		CIBLE	: STRING( 1 .. LST_V'LENGTH + FST_V'LENGTH );
		LC	: NATURAL;
	        begin
		if  EST_MAX  then
		  CIBLE( 1 .. LST_V'LENGTH ) := LST_V;  LC := LST_V'LENGTH;
		else
		  CIBLE( 1 .. FST_V'LENGTH ) := FST_V;  LC := FST_V'LENGTH;
		end if;
		if  PREMIER  then
		  PUT_LINE( tab & "SD  " & LVL & ", " & CIBLE( 1 .. LC ) );
		  return;
		end if;
		PUT_LINE( tab & "DUP" );
		PUT_LINE( tab & "LD  " & LVL & ", " & CIBLE( 1 .. LC ) );
		if  EST_MAX  then
		  PUT_LINE( tab & "CGT" );
		else
		  PUT_LINE( tab & "CLT" );
		end if;
		PUT_LINE( tab & "BF" & tab & V );
		PUT_LINE( tab & "DUP" );
		PUT_LINE( tab & "SD  " & LVL & ", " & CIBLE( 1 .. LC ) );
		PUT_LINE( V & ':' );
		PUT_LINE( tab & "DROP" );
	        end	MIN_MAX;
		-------

	      begin
	        if  S.TY = DN_STRING_LITERAL  then							--| sous-agregat chaine : positionnel
		declare										--| de longueur le nombre de caracteres
		  CHN	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, S ) );		--| ("" compte pour un)
		  I	: INTEGER		:= CHN'FIRST + 1;
		begin
		  while  I <= CHN'LAST - 1  loop
		    NB_POS := NB_POS + 1;
		    if  CHN( I ) = '"'  then
		      I := I + 1;
		    end if;
		    I := I + 1;
		  end loop;
		end;
		INDICE_FIRST( IDX_NODE );
		PUT_LINE( tab & "DUP" );
		PUT_LINE( tab & "SD  " & LVL & ", " & FST_V );
		PUT_LINE( tab & "LI" & tab & IMAGE( NB_POS - 1 ) );
		PUT_LINE( tab & "ADD" );
		PUT_LINE( tab & "SD  " & LVL & ", " & LST_V );
		return;
	        elsif  S.TY /= DN_AGGREGATE  then
		TROU( "CODE_ARRAY_AGGREGATE_OPERAND sous-agregat multi-dimensions non agregat", S );
	        end if;
	        SEQ := LIST( D( SM_NORMALIZED_COMP_S, S ) );
	        while  not IS_EMPTY( SEQ )  loop
		POP( SEQ, ASSOC );
		if  ASSOC.TY = DN_NAMED  then
		  CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
		  while  not IS_EMPTY( CHOICES )  loop
		    POP( CHOICES, CH );
		    if  CH.TY = DN_CHOICE_OTHERS  then
		      OTH := TRUE;
		    else
		      NB_NOM := NB_NOM + 1;
		    end if;
		  end loop;
		else
		  NB_POS := NB_POS + 1;
		end if;
	        end loop;

	        if  CONTRAINTE_APPLICABLE  and then  CTX_TYPE.TY = DN_CONSTRAINED_ARRAY
		and then  ( OTH  or else  NB_POS > 0 )
	        then											--| contrainte applicable
		PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, CTX_TYPE ) ) & ", " );
		REGIONS_PATH( D( XD_SOURCE_NAME, CTX_TYPE ) );
		PUT_LINE( TYPE_INFO_STR( CTX_TYPE ) & "._FST_" & IMAGE( K ) );
		PUT_LINE( tab & "SD  " & LVL & ", " & FST_V );
		PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, CTX_TYPE ) ) & ", " );
		REGIONS_PATH( D( XD_SOURCE_NAME, CTX_TYPE ) );
		PUT_LINE( TYPE_INFO_STR( CTX_TYPE ) & "._LST_" & IMAGE( K ) );
		PUT_LINE( tab & "SD  " & LVL & ", " & LST_V );

	        elsif  OTH  then
		TROU( "CODE_ARRAY_AGGREGATE_OPERAND agregat multi-dimensions : others hors contexte contraint", S );

	        elsif  NB_POS > 0  then								--| positionnel (LRM 4.3.2)
		INDICE_FIRST( IDX_NODE );
		PUT_LINE( tab & "DUP" );
		PUT_LINE( tab & "SD  " & LVL & ", " & FST_V );
		PUT_LINE( tab & "LI" & tab & IMAGE( NB_POS - 1 ) );
		PUT_LINE( tab & "ADD" );
		PUT_LINE( tab & "SD  " & LVL & ", " & LST_V );

	        elsif  R /= TREE_VOID  then							--| intervalle calcule par le frontal
		CODE_DISCRETE_RANGE_BOUND( R, IS_LAST => FALSE );
		PUT_LINE( tab & "SD  " & LVL & ", " & FST_V );
		CODE_DISCRETE_RANGE_BOUND( R, IS_LAST => TRUE );
		PUT_LINE( tab & "SD  " & LVL & ", " & LST_V );

	        else										--| choix nommes : min .. max
		SEQ := LIST( D( SM_NORMALIZED_COMP_S, S ) );
		while  not IS_EMPTY( SEQ )  loop
		  POP( SEQ, ASSOC );
		  CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
		  while  not IS_EMPTY( CHOICES )  loop
		    POP( CHOICES, CH );
		    if  CH.TY = DN_CHOICE_RANGE  then
		      CODE_DISCRETE_RANGE_BOUND( D( AS_DISCRETE_RANGE, CH ), IS_LAST => FALSE );
		      MIN_MAX( EST_MAX => FALSE );
		      CODE_DISCRETE_RANGE_BOUND( D( AS_DISCRETE_RANGE, CH ), IS_LAST => TRUE );
		      MIN_MAX( EST_MAX => TRUE );
		    else
		      CODE_EXP( D( AS_EXP, CH ) );
		      PUT_LINE( tab & "DUP" );
		      MIN_MAX( EST_MAX => FALSE );
		      MIN_MAX( EST_MAX => TRUE );
		    end if;
		    PREMIER := FALSE;
		  end loop;
		end loop;
	        end if;
	      end	BORNES_DIM;
		----------

			---------------
	      function	PREMIER_SOUS_AGREGAT	( S :TREE )	return TREE
	      is		---------------
	        SEQ	: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, S ) );
	        ASSOC	: TREE;
	      begin
	        if  IS_EMPTY( SEQ )  then
		return  TREE_VOID;
	        end if;
	        POP( SEQ, ASSOC );
	        if  ASSOC.TY = DN_NAMED  then
		return  D( AS_EXP, ASSOC );
	        end if;
	        return  ASSOC;
	      end	PREMIER_SOUS_AGREGAT;
		--------------------

	    begin
	      if  DYN  then
	        TROU( "CODE_ARRAY_AGGREGATE_OPERAND tableau multi-dimensions de records dynamiques", AGG );
	      end if;
	      PUT_LINE( "VAR" & tab & ANON & "_disp, Q" );
	      PUT_LINE( "VAR" & tab & ANON & "__u,   Q" );
	      PUT_LINE( "namespace " & INFO );
	      PUT_LINE( "  VAR SIZ__,      D" );
	      PUT_LINE( "  VAR _COMP_SIZ, D" );
	      PUT_LINE( "  VAR _FST_" & IMAGE( N ) & ", D" );
	      PUT_LINE( "  VAR _LST_" & IMAGE( N ) & ", D" );
	      for  K  in reverse  1 .. N - 1  loop
	        PUT_LINE( "  VAR _SIZ_" & IMAGE( K ) & ", D" );
	        PUT_LINE( "  VAR _FST_" & IMAGE( K ) & ", D" );
	        PUT_LINE( "  VAR _LST_" & IMAGE( K ) & ", D" );
	      end loop;
	      PUT_LINE( "end namespace" );

	      for  K  in  1 .. N  loop								--| bornes, dimension par dimension
	        POP( IDX_S, IDX );
	        if  SUB = TREE_VOID  then
		TROU( "CODE_ARRAY_AGGREGATE_OPERAND agregat multi-dimensions vide", AGG );
	        end if;
	        BORNES_DIM( K, SUB, IDX );
	        if  K < N  then
		SUB := PREMIER_SOUS_AGREGAT( SUB );
	        end if;
	      end loop;

	      PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );					--| tailles : COMP_SIZ, tranches, total
	      PUT_LINE( tab & "SD  " & LVL & ", " & INFO & "._COMP_SIZ" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( COMP_BITS ) );
	      for  K  in reverse  1 .. N  loop
	        if  K < N  then
		PUT_LINE( tab & "DUP" );
		PUT_LINE( tab & "SD  " & LVL & ", " & INFO & "._SIZ_" & IMAGE( K ) );
	        end if;
	        BORNE_DE( "_LST", K );
	        BORNE_DE( "_FST", K );
	        PUT_LINE( tab & "SUB" );
	        PUT_LINE( tab & "INC" );
	        PUT_LINE( tab & "CLAMP0" );
	        PUT_LINE( tab & "MUL" );
	      end loop;
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & INFO & ".SIZ__" );
	      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );				--| donnees : octets
	      PUT_LINE( tab & "DIV" );
	      PUT_LINE( tab & "CO_VAR" );
	      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );
	      PUT_LINE( tab & "LVA " & LVL & ", " & INFO & ".SIZ__" );
	      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );

	      INFO_AGG_VAR( 1 .. INFO'LENGTH ) := INFO;						--| remplissage : bornes du bloc info
	      INFO_AGG_LEN := INFO'LENGTH;
	      PUT_LINE( tab & "LA  " & LVL & ", " & ANON & "_disp" );
	      CODE_AGGREGATE( AGG, AGG_TYPE );
	      INFO_AGG_LEN := 0;
	      PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );

	    end	OPERANDE_MULTIDIM;
		-----------------

```

### CODE_ARRAY_AGGREGATE_OPERAND, corps : appel d'OPERANDE_MULTIDIM au lieu du TROU D6

**Ancre**

```ada

	    RNG := AGGREGATE_RANGE;

```

**Bloc à remplacer**

```ada
	    if  NB_DIMENSIONS > 1  then
	      TROU( "CODE_ARRAY_AGGREGATE_OPERAND agregat multi-dimensions (info 1-dim, dette D6)", AGG );
```

**Bloc à insérer à la place**

```ada
	    if  NB_DIMENSIONS > 1  then								--| lot 35 (dette D6)
	      OPERANDE_MULTIDIM;
	      return;
```

### CODE_COMPOSITE_OPERATOR — nouveau : LONGUEUR_DIM ; variable NB_DIM

**Ancre**

```ada
    TYPE_STR	:constant STRING	:= TYPE_INFO_STR( CONTEXT_TYPE );
    DYN		: BOOLEAN		:= DECLARATIONS.EST_TABLEAU_DYNAMIQUE( CONTEXT_TYPE )		--| lot 28
					   or else  DECLARATIONS.RECORD_A_VARIANTES( COMP_TYPE );			--| lot 34 : zones mortes
```

**Bloc à insérer après l'ancre**

```ada
    NB_DIM	: NATURAL		:= 0;								--| lot 35 : dimensions du type

		-------------
    procedure	LONGUEUR_DIM	( ANON :STRING;  K :NATURAL )
    is		-------------
    -- Lot 35 : empile LST_K - FST_K + 1 (borne a 0), lus dans l'info de l'operande.
    begin
      PUT( tab & "LID " & LVL & ", " & ANON & "_info, " );
      CODI.REGIONS_PATH( TYPE_NAME );
      PUT_LINE( TYPE_STR & ".LST_" & IMAGE( K ) );
      PUT( tab & "LID " & LVL & ", " & ANON & "_info, " );
      CODI.REGIONS_PATH( TYPE_NAME );
      PUT_LINE( TYPE_STR & ".FST_" & IMAGE( K ) );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "CLAMP0" );
    end	LONGUEUR_DIM;
	------------
```

### CODE_COMPOSITE_OPERATOR, SETUP_OPERAND : longueur = produit des longueurs

**Ancre**

```ada
      PUT_LINE( tab & "LA  ,  8" );
      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_info" );

```

**Bloc à remplacer**

```ada
      -- LEN = (LST_1 - FST_1 + 1) * COMP_BYTES
      PUT( tab & "LID " & LVL & ", " & ANON & "_info, " );
      CODI.REGIONS_PATH( TYPE_NAME );						-- offsets d'info : namespace du TYPE (n 99/100)
      PUT_LINE( TYPE_STR & ".LST_1" );
      PUT( tab & "LID " & LVL & ", " & ANON & "_info, " );
      CODI.REGIONS_PATH( TYPE_NAME );
      PUT_LINE( TYPE_STR & ".FST_1" );

      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "CLAMP0" );						-- piege n 52
```

**Bloc à insérer à la place**

```ada
      -- LEN = (LST_1 - FST_1 + 1) * COMP_BYTES ; lot 35 : produit des longueurs
      -- de TOUTES les dimensions (offsets d'info : namespace du TYPE, n 99/100)
      LONGUEUR_DIM( ANON, 1 );							-- piege n 52 : CLAMP0
      for  K  in  2 .. NB_DIM  loop
        LONGUEUR_DIM( ANON, K );
        PUT_LINE( tab & "MUL" );
      end loop;
```

### CODE_COMPOSITE_OPERATOR, corps : nombre de dimensions

**Ancre**

```ada
    end	SETUP_OPERAND;
	-------------
  begin
```

**Bloc à insérer après l'ancre**

```ada
    declare											--| lot 35 : nombre de dimensions
      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, CONTEXT_TYPE ) ) ) );
      IDX	: TREE;
    begin
      while  not IS_EMPTY( IDX_S )  loop
        POP( IDX_S, IDX );
        NB_DIM := NB_DIM + 1;
      end loop;
    end;
```

### CODE_COMPOSITE_OPERATOR, égalité : longueurs par dimension, tableaux nuls égaux

**Ancre**

```ada
      PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len" );
      PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_len" );
      PUT_LINE( tab & "CEQ" );
```

**Bloc à insérer après l'ancre**

```ada
      if  NB_DIM > 1  then								--| lot 35 (LRM 4.5.2) : meme nombre de
        PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_len" );				--| composants dans CHAQUE dimension,
        PUT_LINE( tab & "LI" & tab & "0" );						--| sauf deux tableaux nuls (toujours
        PUT_LINE( tab & "CEQ" );								--| egaux)
        for  K  in  2 .. NB_DIM  loop
	LONGUEUR_DIM( ANON_G, K );
	LONGUEUR_DIM( ANON_D, K );
	PUT_LINE( tab & "CEQ" );
	if  K > 2  then
	  PUT_LINE( tab & "ET" );
	end if;
        end loop;
        PUT_LINE( tab & "OU" );
        PUT_LINE( tab & "ET" );
      end if;
```

### CODE_ARRAY_AGGREGATE : capture de INFO_LOC

**Ancre**

```ada
    LVL_STR	: constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    ANON  : constant STRING	:= ANONYMOUS_NAME_AT( AGGREGATE ) & "_aga";
    DESC_LOC	: constant STRING	:= DESC_AGG_VAR( 1 .. DESC_AGG_LEN );			--| contexte consomme ci-dessous
```

**Bloc à insérer après l'ancre**

```ada
    INFO_LOC	: constant STRING	:= INFO_AGG_VAR( 1 .. INFO_AGG_LEN );			--| lot 35 : idem, toutes dimensions
```

### CODE_ARRAY_AGGREGATE, COMPUTE_DYNAMIC_DIMS : bornes lues dans le bloc info anonyme

**Ancre**

```ada
    is			--------------------
    begin
      for  I  in  1 .. NB_DIMS  loop
```

**Bloc à remplacer**

```ada
        if  DIM_TBL( I ).FST_EXP.TY = DN_RANGE_ATTRIBUTE
```

**Bloc à insérer à la place**

```ada
        if  INFO_LOC'LENGTH > 0  then								--| lot 35 : bornes du bloc info
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._FST_" & IMAGE( I ) );		--| anonyme (operande multidimensionnel)
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & FST_NAME( I ) );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._LST_" & IMAGE( I ) );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & LST_NAME( I ) );
        elsif  DIM_TBL( I ).FST_EXP.TY = DN_RANGE_ATTRIBUTE
```

### CODE_ARRAY_AGGREGATE : effacement de INFO_AGG_LEN

**Ancre**

```ada
      return;
    end if;
    DESC_AGG_LEN := 0;										--| un agregat imbrique ne le reprend pas
```

**Bloc à insérer après l'ancre**

```ada
    INFO_AGG_LEN := 0;
```

### CODE_QUALIFIED : agrégat qualifié multidimensionnel d'un type non contraint

**Ancre**

```ada
        declare
	AGG_TYPE : TREE := D( SM_EXP_TYPE, QUALIFIED );
        begin
```

**Bloc à remplacer**

```ada
	if  AGG_TYPE.TY = DN_ARRAY  then
	  -- =========================================================
	  -- Agrégat qualifié de tableau non contraint :
	  -- STRING'(1..COMPL=>'0')
```

**Bloc à insérer à la place**

```ada
	if  AGG_TYPE.TY = DN_ARRAY  and then  NB_DIMENSIONS_DE( AGG_TYPE ) > 1  then		--| lot 35 (dette D6) : bornes de
	  CODE_ARRAY_AGGREGATE_OPERAND( SRC_EXP, ANONYMOUS_NAME_AT( SRC_EXP ), AGG_TYPE );		--| l'agregat ; laisse @doublet

	elsif  AGG_TYPE.TY = DN_ARRAY  then
	  -- =========================================================
	  -- Agrégat qualifié de tableau non contraint :
	  -- STRING'(1..COMPL=>'0')
```


## `expander-instructions.adb`

### CODE_RETURN (résultat tableau) : longueur de l'info copiée selon les dimensions

**Ancre**

```ada
	      PUT_LINE( tab & "SA  " & SRC_LVL_STR & ", " & INFO_SRC );
	      PUT_LINE( tab & "DROP" );

```

**Bloc à remplacer**

```ada
      -- Copier 16 octets d'info vers info_ptr_dest = [@doublet_dest + 8].
	      PUT_LINE( tab & "LA  " & RES_LVL_STR & ", -result__ofs" );
	      PUT_LINE( tab & "LA  ,  8" );
	      PUT_LINE( tab & "LI" & tab & "16" );
```

**Bloc à insérer à la place**

```ada
      -- Copier l'info vers info_ptr_dest = [@doublet_dest + 8] : 16 octets pour une
      -- dimension, + 12 par dimension de plus (lot 35 : SIZ_K, FST_K, LST_K).
	      PUT_LINE( tab & "LA  " & RES_LVL_STR & ", -result__ofs" );
	      PUT_LINE( tab & "LA  ,  8" );
	      declare
	        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, CODI.FULL_TYPE_VIEW( RETURN_SUBTYPE ) ) ) ) );
	        IDX	: TREE;
	        LONG	: NATURAL		:= 4;
	      begin
	        while  not IS_EMPTY( IDX_S )  loop
		POP( IDX_S, IDX );
		LONG := LONG + 12;
	        end loop;
	        PUT_LINE( tab & "LI" & tab & IMAGE( LONG ) );
	      end;
```

