# Lot 57 — contexte des agrégats en paramètre explicite

*29 novembre 2026. À appliquer après le lot 56. Point (e) de `claude/conception_remaniement_expressions.md`, validé : « on remplace mécaniquement ». Fichiers (LF) : `expander-expressions-agregats.adb`, `expander-expressions-agregats-code_array_aggregate.adb`, `expander-expressions-agregats-code_array_aggregate_operand.adb`. Patch : `lot57.patch`.*

Au lot 56, les sept variables du contexte d'un agrégat tableau étaient encapsulées dans le corps d'`AGREGATS`, mais toujours posées avant l'appel puis consommées et effacées à l'entrée de `CODE_ARRAY_AGGREGATE` :
- `DESC_AGG_VAR` / `LEN` et `AGG_APPARTENANCE` : descripteur de la destination, composant d'un agrégat de record ;
- `INFO_AGG_VAR` / `LEN` / `CTX` et `CHOIX_EVALUE` : bloc info d'un opérande multidimensionnel.

Désormais :
- **`CONTEXTE_AGREGAT`**, type record du corps d'`AGREGATS`, réunit ces sept champs ; `SANS_CONTEXTE` rend un contexte vide ;
- **`CODE_ARRAY_AGGREGATE`** reçoit un paramètre `CONTEXTE` et lit ses constantes d'entrée dedans. Les effacements à l'entrée et dans la voie des tableaux de records dynamiques disparaissent : un agrégat imbriqué reçoit un contexte vide par construction ;
- **`CODE_AGGREGATE_CTX`** est l'ancien corps de `CODE_AGGREGATE`, avec le paramètre `CONTEXTE`, qu'il passe à `CODE_ARRAY_AGGREGATE`. `CODE_AGGREGATE` (spécification inchangée) l'appelle avec `SANS_CONTEXTE` ;
- **les trois sites qui posaient le contexte** construisent un `CONTEXTE_AGREGAT` local et appellent `CODE_AGGREGATE_CTX` : `EMIT_ONE_COMPONENT` (descripteur et appartenance), `CODE_VALEUR_COMPOSANT_DYNAMIQUE` (descripteur) et `OPERANDE_MULTIDIM` (bloc info, contrainte applicable, choix évalués). Dans `OPERANDE_MULTIDIM`, `CHOIX_EVALUE` devient une variable locale, et son texte ne change pas.

Le corps d'`AGREGATS` n'a plus de variable.

**Défaut préexistant trouvé en route**, contourné et non corrigé ici. `R.C := V`, où `C` est un composant de record d'un type tableau **nommé** contraint, émet `LI <type>.size`, un symbole que le patron d'un type tableau n'a pas : « symbole introuvable : …`_TABLE.size` » au CODE, avec le compilateur du lot 55 comme avec celui-ci. La copie `C.CHOIX := CHOIX_EVALUE` est donc écrite composant par composant. Témoin de réduction : `ctx2.ada`. Une trentaine de sites émettent `.size` : à corriger dans un lot à part, puisque la correction changera des `.FINC`.

Résultats :
- **code généré inchangé** : mêmes sources, compilées par le T1 du lot 56 et par celui du lot 57 : même T2 (9 701 280 octets), mêmes 87 `.FINC` ;
- ACVC : 23 293 `.FINC` identiques entre les deux compilateurs, 979 / 979 ;
- point fixe atteint ; 96 témoins avec T1 et T2.

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-expressions-agregats-code_array_aggregate.adb`

### Tête de la sous-unité : profil de CODE_ARRAY_AGGREGATE (paramètre CONTEXTE)

**Ancre**

```ada


with TEXT_IO; use TEXT_IO;

separate ( EXPANDER.EXPRESSIONS.AGREGATS )

```

**Bloc à remplacer**

```ada
  procedure		CODE_ARRAY_AGGREGATE	( AGGREGATE, TYPE_SPEC :TREE; DST_SLICE_RANGE :TREE := TREE_VOID )
```

**Bloc à insérer à la place**

```ada
  procedure		CODE_ARRAY_AGGREGATE	( AGGREGATE, TYPE_SPEC :TREE; DST_SLICE_RANGE :TREE;
					  CONTEXTE :CONTEXTE_AGREGAT )
```

### CODE_ARRAY_AGGREGATE — constantes lues dans le contexte

**Ancre**

```ada
    COMP_TYPE	: TREE		:= TREE_VOID;
    COMP_BITS	: INTEGER := 0;
    COMP_BYTES	: INTEGER := 0;

    LVL_STR	: constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    ANON  	: constant STRING	:= ANONYMOUS_NAME_AT( AGGREGATE ) & "_aga";
```

**Bloc à remplacer**

```ada
    DESC_LOC	: constant STRING	:= DESC_AGG_VAR( 1 .. DESC_AGG_LEN );					--| contexte consomme ci-dessous
    APPARTENANCE : constant BOOLEAN	:= AGG_APPARTENANCE  and then  DESC_AGG_LEN > 0;				--| lot 55 : idem
    INFO_LOC	: constant STRING	:= INFO_AGG_VAR( 1 .. INFO_AGG_LEN );					--| lot 35 : idem, toutes dimensions
    LONGUEURS_SURES : constant BOOLEAN	:= INFO_AGG_LEN > 0  or else  TYPE_SPEC.TY = DN_CONSTRAINED_ARRAY;		--| lot 36 : _LEN_ fiables
    POSITIONNEL_SFIRST : constant BOOLEAN := INFO_AGG_LEN > 0  and then  not INFO_AGG_CTX;			--| lot 36 : positionnel a S'FIRST
```

**Bloc à insérer à la place**

```ada
    DESC_LOC	: constant STRING	:= CONTEXTE.DESC_VAR( 1 .. CONTEXTE.DESC_LEN );				--| contexte : descripteur de la destination
    APPARTENANCE : constant BOOLEAN	:= CONTEXTE.APPARTENANCE  and then  CONTEXTE.DESC_LEN > 0;			--| lot 55 : sans glissement (LRM 4.3.1)
    INFO_LOC	: constant STRING	:= CONTEXTE.INFO_VAR( 1 .. CONTEXTE.INFO_LEN );				--| lot 35 : bloc info, toutes dimensions
    LONGUEURS_SURES : constant BOOLEAN	:= CONTEXTE.INFO_LEN > 0  or else  TYPE_SPEC.TY = DN_CONSTRAINED_ARRAY;		--| lot 36 : _LEN_ fiables
    POSITIONNEL_SFIRST : constant BOOLEAN := CONTEXTE.INFO_LEN > 0  and then  not CONTEXTE.INFO_CTX;			--| lot 36 : positionnel a S'FIRST
```

### CODE_ARRAY_AGGREGATE — PRE_EVALUER : choix déjà évalués (CONTEXTE.CHOIX)

**Ancre**

```ada
        if  ASSOC.TY = DN_NAMED  then
	SUB := D( AS_EXP, ASSOC );
	CS := LIST( D( AS_CHOICE_S, ASSOC ) );
	while  not IS_EMPTY( CS )  loop
	  POP( CS, CH );
	  if  NB_PRE < MAX_PRE  and then  PRE_INDEX( CH ) = 0
```

**Bloc à remplacer**

```ada
	    and then  not ( INFO_LOC'LENGTH > 0  and then  DEPTH <= 8  and then  CHOIX_EVALUE( DEPTH ) = CH )
```

**Bloc à insérer à la place**

```ada
	    and then  not ( INFO_LOC'LENGTH > 0  and then  DEPTH <= 8  and then  CONTEXTE.CHOIX( DEPTH ) = CH )
```

### CODE_ARRAY_AGGREGATE — EMIT_COUNT_FOR_CHOICE : CONTEXTE.CHOIX

**Ancre**

```ada
    procedure		EMIT_COUNT_FOR_CHOICE	( CH :TREE; DEPTH :NATURAL; CAPTURE :BOOLEAN := FALSE )
    is			---------------------
      RNG : TREE;
    begin
      if  CH.TY = DN_CHOICE_RANGE  then
        RNG := D( AS_DISCRETE_RANGE, CH );
```

**Bloc à remplacer**

```ada
        if  INFO_LOC'LENGTH > 0  and then  DEPTH <= 8  and then  CHOIX_EVALUE( DEPTH ) = CH  then	--| lot 36 : deja evalue pour les
```

**Bloc à insérer à la place**

```ada
        if  INFO_LOC'LENGTH > 0  and then  DEPTH <= 8  and then  CONTEXTE.CHOIX( DEPTH ) = CH  then	--| lot 36 : deja evalue pour les
```

### CODE_ARRAY_AGGREGATE — tableau de records dynamiques : plus d'effacement du contexte

**Ancre**

```ada
        if  DESC_LOC'LENGTH > 0  then								--| lot 54 (c52008b) : composant dynamique
	PUT_LINE( tab & "LID " & LVL_S & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_FST_1 ) );	--| d'un record -- bornes et pas dans le
	PUT_LINE( tab & "SD  " & LVL_S & ", " & DST & "_F" );					--| DESCRIPTEUR de la destination
	PUT_LINE( tab & "LID " & LVL_S & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_LST_1 ) );
	PUT_LINE( tab & "SD  " & LVL_S & ", " & DST & "_L" );
	PUT_LINE( tab & "LID " & LVL_S & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_COMP_SIZ ) );
```

**Bloc à remplacer**

```ada
	DESC_AGG_LEN := 0;									--| un agregat imbrique ne le reprend pas
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_ARRAY_AGGREGATE — entrée : plus d'effacement du contexte

**Ancre**

```ada
        PUT_LINE( tab & "DIV" );
        PUT_LINE( tab & "SA  " & LVL_S & ", " & DST & "_P" );
        CODE_AGREGAT_TABLEAU_DYNAMIQUE( AGGREGATE, TYPE_SPEC, DST, DST & "_F", DST & "_L", DST & "_P" );
      end;
      return;
    end if;
```

**Bloc à remplacer**

```ada
    DESC_AGG_LEN := 0;										--| un agregat imbrique ne le reprend pas
    INFO_AGG_LEN := 0;
    AGG_APPARTENANCE := FALSE;
```

**Bloc à insérer à la place**

```ada
(rien)
```


## `expander-expressions-agregats-code_array_aggregate_operand.adb`

### CODE_ARRAY_AGGREGATE_OPERAND — OPERANDE_MULTIDIM : CHOIX_EVALUE devient local

**Ancre**

```ada
	      INFO	:constant STRING	:= ANON & "_info";
	      N		: NATURAL		:= NB_DIMENSIONS;
	      BASE_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, CONTEXT_TYPE ) );
	      IDX_S	: SEQ_TYPE		:= LIST( D( SM_INDEX_S, BASE_TYPE ) );
	      IDX	: TREE;
	      SUB	: TREE		:= AGG;
```

**Bloc à remplacer**

```ada

```

**Bloc à insérer à la place**

```ada
	      CHOIX_EVALUE	: TABLE_CHOIX;							--| lot 36 : choix intervalle deja evalue
										--| pour les bornes (dimension K)
```

### CODE_ARRAY_AGGREGATE_OPERAND — OPERANDE_MULTIDIM : appel avec contexte

**Ancre**

```ada
	      PUT_LINE( tab & "DIV" );
	      PUT_LINE( tab & "CO_VAR" );
	      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "_disp" );
	      PUT_LINE( tab & "LVA " & LVL & ", " & INFO & ".SIZ__" );
	      PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );

```

**Bloc à remplacer**

```ada
	      INFO_AGG_VAR( 1 .. INFO'LENGTH ) := INFO;						--| remplissage : bornes du bloc info
	      INFO_AGG_LEN := INFO'LENGTH;
	      INFO_AGG_CTX := CONTRAINTE_APPLICABLE  and then  CTX_TYPE.TY = DN_CONSTRAINED_ARRAY;
	      PUT_LINE( tab & "LA  " & LVL & ", " & ANON & "_disp" );
	      CODE_AGGREGATE( AGG, AGG_TYPE );
	      INFO_AGG_LEN := 0;
	      CHOIX_EVALUE := ( others => TREE_VOID );
```

**Bloc à insérer à la place**

```ada
	      declare										--| remplissage : bornes du bloc info
	        C	: CONTEXTE_AGREGAT	:= SANS_CONTEXTE;
	      begin
	        C.INFO_VAR( 1 .. INFO'LENGTH ) := INFO;
	        C.INFO_LEN := INFO'LENGTH;
	        C.INFO_CTX := CONTRAINTE_APPLICABLE  and then  CTX_TYPE.TY = DN_CONSTRAINED_ARRAY;
	        for  K  in  C.CHOIX'RANGE  loop							--| composant par composant : R.C := V,
		C.CHOIX( K ) := CHOIX_EVALUE( K );							--| C de type tableau nomme, appelle un
	        end loop;										--| symbole <type>.size absent (defaut connu)
	        PUT_LINE( tab & "LA  " & LVL & ", " & ANON & "_disp" );
	        CODE_AGGREGATE_CTX( AGG, AGG_TYPE, TREE_VOID, C );
	      end;
```


## `expander-expressions-agregats.adb`

### Corps d'AGREGATS : type CONTEXTE_AGREGAT, SANS_CONTEXTE, CODE_AGGREGATE_CTX (à la place des variables)

**Ancre**

```ada
	-- Agregats : tableaux (operande, remplissage a N dimensions, tableaux de records
	-- dynamiques), records (statiques et dynamiques), choix et bornes des choix.

  package CODI	renames EXPANDER.UTILS;
  use CODI;

```

**Bloc à remplacer**

```ada
	-- Agregat tableau vers un composant DYNAMIQUE (option B) : bornes de la
	-- dimension 1 lues dans le DESCRIPTEUR de la destination (variable de
	-- cadre DESC_AGG_VAR, niveau courant) au lieu de reevaluer SM_RANGE --
	-- evaluation unique (LRM 3.7, 3.3.2).  Pose par EMIT_ONE_COMPONENT,
	-- consomme (et efface) a l'entree de CODE_ARRAY_AGGREGATE.
  DESC_AGG_VAR	: STRING( 1 .. 32 );
  DESC_AGG_LEN	: NATURAL		:= 0;
  AGG_APPARTENANCE	: BOOLEAN		:= FALSE;										--| lot 55 : agregat composant d'un agregat de
															--| record (LRM 4.3.1) : bornes = celles du
															--| descripteur, sans glissement

	-- Lot 35 (dette D6) : agregat MULTIDIMENSIONNEL en operande -- bornes de
	-- TOUTES les dimensions lues dans le bloc info anonyme INFO_AGG_VAR (niveau
	-- courant), calculees par CODE_ARRAY_AGGREGATE_OPERAND d'apres l'agregat.
	-- Pose par CODE_ARRAY_AGGREGATE_OPERAND, consomme (et efface) a l'entree de
	-- CODE_ARRAY_AGGREGATE.
  INFO_AGG_VAR	: STRING( 1 .. 64 );
  INFO_AGG_LEN	: NATURAL		:= 0;
  INFO_AGG_CTX	: BOOLEAN		:= FALSE;											--| lot 36 : contrainte applicable
  CHOIX_EVALUE	: array( 1 .. 8 ) of TREE	:= ( others => TREE_VOID );								--| lot 36 : choix intervalle deja
												--| evalue pour les bornes (dimension K)

	-- Les deux plus grosses procedures des agregats, en sous-unites ; elles voient l'etat
	-- ci-dessus.
  procedure CODE_ARRAY_AGGREGATE	( AGGREGATE, TYPE_SPEC :TREE; DST_SLICE_RANGE :TREE := TREE_VOID )  is separate;
```

**Bloc à insérer à la place**

```ada
	--=====================================================================--
	--  CONTEXTE d'un agregat tableau (remaniement, 29 novembre 2026) :    --
	--  ce que l'appelant sait de la destination ou des bornes, transmis   --
	--  par parametre a CODE_ARRAY_AGGREGATE (il etait pose avant l'appel  --
	--  dans des variables du corps, puis consomme et efface a l'entree).  --
	--                                                                     --
	--  DESC : agregat vers un composant DYNAMIQUE (option B) -- bornes    --
	--    lues dans le DESCRIPTEUR de la destination (cellule de cadre au  --
	--    niveau courant qui contient son adresse) au lieu de reevaluer    --
	--    SM_RANGE : evaluation unique (LRM 3.7, 3.3.2).  Pose par         --
	--    EMIT_ONE_COMPONENT et CODE_VALEUR_COMPOSANT_DYNAMIQUE.           --
	--  APPARTENANCE (lot 55) : composant d'un agregat de RECORD           --
	--    (LRM 4.3.1) -- bornes = celles du descripteur, sans glissement.  --
	--  INFO (lot 35, dette D6) : agregat MULTIDIMENSIONNEL en operande -- --
	--    bornes de TOUTES les dimensions lues dans le bloc info anonyme   --
	--    calcule par CODE_ARRAY_AGGREGATE_OPERAND d'apres l'agregat ;     --
	--    INFO_CTX (lot 36) : une contrainte applicable fournit les bornes.--
	--  CHOIX (lot 36) : choix intervalle deja evalue pour les bornes de   --
	--    la dimension K, a ne pas reevaluer au remplissage.               --
	--=====================================================================--

  type TABLE_CHOIX	is array( 1 .. 8 ) of TREE;

  type CONTEXTE_AGREGAT	is record
    DESC_VAR		: STRING( 1 .. 32 );
    DESC_LEN		: NATURAL;
    APPARTENANCE		: BOOLEAN;
    INFO_VAR		: STRING( 1 .. 64 );
    INFO_LEN		: NATURAL;
    INFO_CTX		: BOOLEAN;
    CHOIX		: TABLE_CHOIX;
  end record;

			-------------
  function		SANS_CONTEXTE		return CONTEXTE_AGREGAT
  is			-------------
    C		: CONTEXTE_AGREGAT;
  begin
    C.DESC_LEN := 0;
    C.APPARTENANCE := FALSE;
    C.INFO_LEN := 0;
    C.INFO_CTX := FALSE;
    for  K  in  C.CHOIX'RANGE  loop
      C.CHOIX( K ) := TREE_VOID;
    end loop;
    return  C;
  end	SANS_CONTEXTE;
	-------------

	-- CODE_AGGREGATE avec un contexte (CODE_AGGREGATE : sans contexte).
  procedure CODE_AGGREGATE_CTX	( AGGREGATE, TYPE_SPEC :TREE; DST_SLICE_RANGE :TREE;
				  CONTEXTE :CONTEXTE_AGREGAT );

	-- Les deux plus grosses procedures des agregats, en sous-unites ; elles voient le
	-- contexte ci-dessus.
  procedure CODE_ARRAY_AGGREGATE	( AGGREGATE, TYPE_SPEC :TREE; DST_SLICE_RANGE :TREE;
				  CONTEXTE :CONTEXTE_AGREGAT )  is separate;
```

### CODE_AGGREGATE appelle CODE_AGGREGATE_CTX sans contexte ; l'ancien corps devient CODE_AGGREGATE_CTX

**Ancre**

```ada


				--------------
  procedure			CODE_AGGREGATE		( AGGREGATE, TYPE_SPEC :TREE;
							  DST_SLICE_RANGE :TREE := TREE_VOID )
  is				--------------
```

**Bloc à insérer après l'ancre**

```ada
  begin
    CODE_AGGREGATE_CTX( AGGREGATE, TYPE_SPEC, DST_SLICE_RANGE, SANS_CONTEXTE );
  end	CODE_AGGREGATE;
	--------------


				------------------
  procedure			CODE_AGGREGATE_CTX	( AGGREGATE, TYPE_SPEC :TREE; DST_SLICE_RANGE :TREE;
							  CONTEXTE :CONTEXTE_AGREGAT )
  is				------------------
```

### CODE_AGGREGATE_CTX — appel de CODE_ARRAY_AGGREGATE avec le contexte

**Ancre**

```ada
    if  EFFECTIVE_TYPE = TREE_VOID  then
      PUT_LINE( "; CODE_AGGREGATE : type contexte absent pour l'agregat" );
      raise PROGRAM_ERROR;
    end if;

    if  EFFECTIVE_TYPE.TY = DN_CONSTRAINED_ARRAY  or  TYPE_SPEC.TY = DN_ARRAY  then				-- L'adresse de debut data est deja empilee
```

**Bloc à remplacer**

```ada
      CODE_ARRAY_AGGREGATE( AGGREGATE, EFFECTIVE_TYPE, DST_SLICE_RANGE );
```

**Bloc à insérer à la place**

```ada
      CODE_ARRAY_AGGREGATE( AGGREGATE, EFFECTIVE_TYPE, DST_SLICE_RANGE, CONTEXTE );
```

### CODE_AGGREGATE_CTX — EMIT_ONE_COMPONENT : composant dynamique (DESC, APPARTENANCE)

**Ancre**

```ada
	        DAG	:constant STRING	:= "__DAG" & LABEL_STR( NEW_LABEL );
	      begin
	        PUT_LINE( "VAR " & DAG & ", Q" );
	        PUT_LINE( tab & "DUP" );
	        PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & DAG );				-- @descripteur
	        CODI.DESC_VERS_DONNEES( COMP_ID );							-- @donnees
```

**Bloc à remplacer**

```ada
	        DESC_AGG_VAR( 1 .. DAG'LENGTH ) := DAG;
	        DESC_AGG_LEN := DAG'LENGTH;
	        AGG_APPARTENANCE := TRUE;								--| lot 55 (LRM 4.3.1)
	        CODI.POSER_REC_COURANT( CODI.CUR_LEVEL, REC_VAR );
	        CODE_AGGREGATE( COMP_EXP, COMP_TYPE );
	        CODI.OTER_REC_COURANT;
	        DESC_AGG_LEN := 0;
	        AGG_APPARTENANCE := FALSE;
```

**Bloc à insérer à la place**

```ada
	        declare
		C	: CONTEXTE_AGREGAT	:= SANS_CONTEXTE;
	        begin
		C.DESC_VAR( 1 .. DAG'LENGTH ) := DAG;
		C.DESC_LEN := DAG'LENGTH;
		C.APPARTENANCE := TRUE;								--| lot 55 (LRM 4.3.1)
		CODI.POSER_REC_COURANT( CODI.CUR_LEVEL, REC_VAR );
		CODE_AGGREGATE_CTX( COMP_EXP, COMP_TYPE, TREE_VOID, C );
		CODI.OTER_REC_COURANT;
	        end;
```

### CODE_AGGREGATE_CTX — fin

**Ancre**

```ada

        end	ASSIGN_RECORD_AGGREGATE;
		-----------------------
      end;
    end if;

```

**Bloc à remplacer**

```ada
  end	CODE_AGGREGATE;
	--------------
```

**Bloc à insérer à la place**

```ada
  end	CODE_AGGREGATE_CTX;
	------------------
```

### CODE_VALEUR_COMPOSANT_DYNAMIQUE — contexte DESC

**Ancre**

```ada
  begin
    PUT_LINE( "VAR " & DAG & ", Q" );
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "SA" & tab & LVL & ", " & DAG );
    CODI.DESC_VERS_DONNEES( COMP_ID );									-- @donnees
    if  VALEUR.TY = DN_AGGREGATE  then
```

**Bloc à remplacer**

```ada
      DESC_AGG_VAR( 1 .. DAG'LENGTH ) := DAG;
      DESC_AGG_LEN := DAG'LENGTH;
      CODE_AGGREGATE( VALEUR, D( SM_OBJ_TYPE, COMP_ID ) );
      DESC_AGG_LEN := 0;
```

**Bloc à insérer à la place**

```ada
      declare
        C	: CONTEXTE_AGREGAT	:= SANS_CONTEXTE;
      begin
        C.DESC_VAR( 1 .. DAG'LENGTH ) := DAG;
        C.DESC_LEN := DAG'LENGTH;
        CODE_AGGREGATE_CTX( VALEUR, D( SM_OBJ_TYPE, COMP_ID ), TREE_VOID, C );
      end;
```

