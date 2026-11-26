# Point 2 — contraintes évaluées une seule fois, contrôlées à l'élaboration

À appliquer après `petits_morceaux.patch`. Le patch `contraintes_elaborees.patch` contient les mêmes changements. Conception : `claude/conception_contraintes_elaborees.md` (étapes 1 et 2).

## Ce que fait ce lot

### Étape 1 — contraintes de discriminants (LRM 3.7.2, 3.3.2)

Une contrainte de discriminants non statique est évaluée **une fois**, à l'élaboration de la déclaration qui la porte, contrôlée, puis rangée.
- Sites élaborés :
  - `subtype S is R (F (X))` ;
  - `type T is access R (F (X))` ;
  - `subtype A is AR (F (X))` ;
  - désigné anonyme contraint d'une déclaration d'accès.
- Pour chaque discriminant non statique, `ELABORER_DISCRIMINANTS` :
  - émet `VAR __D_<d>` dans l'espace de noms du propriétaire ;
  - évalue l'expression et la contrôle contre le sous-type du discriminant (`CONSTRAINT_ERROR` à l'élaboration) ;
  - range la valeur.
- Une expression statique est seulement contrôlée.
- Le nœud contraint est marqué `CD_ALIGNMENT = 1`.
- Les lecteurs passent par `CODE_VALEUR_DISCRIMINANT`, qui relit la valeur rangée au lieu de réévaluer l'expression. Ce sont :
  - les objets ;
  - les objets dynamiques (option B) ;
  - les allocateurs ;
  - les contrôles de sous-type d'accès ;
  - l'appartenance ;
  - le contrôle des paramètres.
- `type T is access R (e)` arrivait en `DN_CONSTRAINED_ACCESS` dans `CODE_TYPE_DECL` (« NON FAIT »). Il a maintenant sa branche, avec un patron d'accès (`use__info`, nécessaire à cc3504*).

### Étape 2 — composants à bornes non statiques hors discriminant (CHAMPS_RÉGULIERS)

Un composant tableau dont les bornes ne sont pas statiques et ne dépendent d'aucun discriminant prend ses bornes **au type**, pas à chaque objet. Exemples : `A : S` avec `S is ARR (1 .. F (X))`, ou `C : ARR (1 .. F (X))`.
- `CODE_RECORD_DECL` le marque `CD_ALIGNMENT = 2` (pré-passe `MARQUER_LES_REGULIERS`, variantes comprises). Conditions : une dimension, élément de taille statique.
- Un tel composant est traité comme un composant dynamique de l'option B : il a un descripteur dans l'objet.
  - `EST_COMPOSANT_DYNAMIQUE` = `EST_COMPOSANT_DISCR` (l'ancienne logique) **ou** `EST_COMPOSANT_REGULIER`.
  - `MARQUE_ALIGNEMENT` lit la marque sans risque. Un attribut jamais posé n'est pas un entier : c'était 146 tests perdus lors d'une campagne intermédiaire.
- `CODE_INIT_DESCRIPTEURS` lit les bornes déjà élaborées, sans réévaluer :
  - dans le patron du sous-type ou du type nommé (`_<NOM>._FST_1`) ;
  - sinon dans le bloc info local du record racine (`_<REC>._<comp>__type`).
- Agrégat vers un composant dynamique. Les bornes de la dimension 1 sont lues dans le **descripteur** de la destination (contexte `DESC_AGG_VAR`), au lieu de réévaluer `SM_RANGE`. C'est le cas dans un agrégat record, pour une valeur par défaut, et dans `X.A := (…)`.
- Valeur par défaut d'un composant dynamique : `CODE_VALEUR_COMPOSANT_DYNAMIQUE` (agrégat, ou copie de SIZ octets). C'était un TROU.
- `X.A := agrégat` vers un composant dynamique : doublet à bornes propres, contrôle des longueurs (`CONSTRAINT_ERROR`, 5.2.1), puis copie. C'était un TROU.

### Corrections rencontrées en chemin

- `X'RANGE` comme intervalle d'un agrégat (`(ARR'RANGE => 5)`) : `ADD_DIMENSION_RANGE` et `EMIT_COUNT_FOR_CHOICE` acceptent `DN_RANGE_ATTRIBUTE`. Avant, il était pris pour un `DN_RANGE` sans `AS_EXP1`.
- Composant d'un type `access R (F)` déclaré ailleurs (c37003a) : on prend le `CD_LEVEL` de la vue complète.

## Validation

**Témoins.**
- `elab1` (étape 1 : 3 évaluations seulement, aucune réévaluation, CE à l'élaboration de 3 sortes de déclarations) et `elab2` (étape 2 : 2 évaluations, valeurs par défaut, agrégats, affectations, copie, égalité, paramètres) passent avec T1m.
- Compilés par T2 (bibliothèque de base recompilée par T2), `elab1`, `elab2`, `morc1`, `discr9` et `acct3` passent aussi.
- Les témoins des lots précédents passent toujours.

**Campagne ACVC complète, comparée au lot précédent (`petits_morceaux`).**
- PASSED : 585 → **592**, soit 7 gagnés : c37002a, c37102b, c37211d, c37217c, c38004a, c38107a, c52103s.
- **0 perdu**.
- TROU : 139 → 129.

**Autocompilation.** Point fixe : T2 = T3. Capacité de l'IR : 1 030 889 éléments sur 1 500 000.

## Ce qui reste

- Contraintes de discriminants **de composant** (`C : R (F (X))` dans un record), et compatibilité vérifiée à travers les sous-types : c37214a, c37216a.
- CHAMPS_RÉGULIERS non couverts :
  - composant record dynamique imbriqué (`C : REC2 (D)`) ;
  - tableau de records dynamiques ;
  - tableau régulier à plusieurs dimensions ou à élément de taille non statique. Ces cas gardent l'ancien chemin.
- c37003a s'exécute maintenant. Il échoue sur des comptes d'évaluation de contraintes **scalaires** (`subtype S is INTEGER range 1 .. F (X)`) : c'est le même principe, appliqué aux scalaires.

## Bogues antérieurs repérés, hors de ce lot

Les deux premiers sont vérifiés avec le compilateur du lot précédent.
- **Agrégat affecté à un formel `in out` tableau non contraint** (`ARR := (ARR'RANGE => 5)`, c64109a/d) : `LVA` émis sans niveau, puis « symbole introuvable : A » à l'assemblage.
- **Agrégat nommé vers un composant tableau contraint** (témoins `agg2`, `agg3`). `(1 => 1, 2 => 2, 3 => 3)` vers `OA (2 .. 4)`, dans un agrégat record ou un agrégat tableau, ne lève pas `CONSTRAINT_ERROR` : il glisse. En Ada 83, un composant d'agrégat ne glisse pas.
- Objets formels génériques tableau (`X_ofs`, c45112a/b) : relève de la famille générique.

---

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander.adb`

### Spécifications de UTILS (nouvelles fonctions)

**Ancre**

```ada
												--| max d'un discriminant NATURAL...)

    function  CONTIENT_DISCRIMINANT	( EXP :TREE )			return BOOLEAN;			--| EXP reference un discriminant (bornes, LRM 3.7.1)
```

**Bloc à insérer après l'ancre**

```ada
    function  MARQUE_ALIGNEMENT	( T :TREE )			return INTEGER;			--| CD_ALIGNMENT si pose (entier), sinon -1
    function  EST_COMPOSANT_DISCR	( COMP_ID :TREE )			return BOOLEAN;			--| bornes dependant d'un discriminant
    function  EST_COMPOSANT_REGULIER	( COMP_ID :TREE )			return BOOLEAN;			--| bornes non statiques elaborees au TYPE (marque)
```

### Spécifications de EXPRESSIONS (nouvelles procédures)

**Ancre**

```ada
    procedure CODE_COMPOSITE_DATA_ADDRESS( EXP : TREE );
    procedure CODE_DOUBLET_DYNAMIQUE	( SELECTED :TREE; ANON :STRING );					--| option B : R.A dynamique -> @doublet {donnees, descripteur}
    procedure CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP :TREE; REC_TYPE :TREE );					--| option B : pile @DST -> (copie de __TAILLE(source) octets)
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_VALEUR_COMPOSANT_DYNAMIQUE ( COMP_ID, VALEUR :TREE );						--| pile : @descripteur ; valeur -> donnees du composant
    procedure ELABORER_DISCRIMINANTS	( C :TREE );								--| 3.7.2 : evaluation unique + compatibilite, a l'elaboration
    procedure CODE_VALEUR_DISCRIMINANT	( C, ACCES, DISCR_ID, EXP :TREE );						--| valeur elaboree (ou expression statique)
```


## `expander-utils.adb`

### EST_COMPOSANT_REGULIER, MARQUE_ALIGNEMENT (nouvelles) ; EST_COMPOSANT_DYNAMIQUE (réécrite)

**Ancre**

```ada


		--^^^^^^^^^^^^^^^^^^^^^^^--
```

**Bloc à remplacer**

```ada
  function	  EST_COMPOSANT_DYNAMIQUE	( COMP_ID :TREE )	return BOOLEAN
  is		---------------------------
```

**Bloc à insérer à la place**

```ada
  function	  EST_COMPOSANT_REGULIER	( COMP_ID :TREE )	return BOOLEAN
  is		----------------------
	-- Composant tableau dont les bornes, NON statiques, ne dependent d'aucun
	-- discriminant : evaluees UNE fois a l'elaboration du sous-type nomme ou
	-- du type record (bloc info _<comp>__type).  Marque posee par
	-- CODE_RECORD_DECL : CD_ALIGNMENT( sous-type ) = 2.  Traite comme un
	-- composant dynamique de l'option B (descripteur dans l'objet).
    T		: TREE;
  begin
    if  COMP_ID.TY /= DN_COMPONENT_ID  then
      return  FALSE;
    end if;
    T := D( SM_OBJ_TYPE, COMP_ID );
    return  T.TY = DN_CONSTRAINED_ARRAY  and then  MARQUE_ALIGNEMENT( T ) = 2;
  end	EST_COMPOSANT_REGULIER;
	----------------------


		--^^^^^^^^^^^^^^^^^--
  function	  MARQUE_ALIGNEMENT	( T :TREE )	return INTEGER
  is		-----------------
	-- CD_ALIGNMENT sert de MARQUE a l'expanseur (inutilise sinon) : 1 =
	-- contrainte de discriminants elaboree, 2 = composant regulier.  Jamais
	-- pose sur certains noeuds : valeur vierge (pas un entier) -> -1.
    V		: TREE	:= D( CD_ALIGNMENT, T );
  begin
    if  V.PT = HI  and then  V.NOTY = DN_NUM_VAL  then
      return  DI( CD_ALIGNMENT, T );
    end if;
    return  -1;
  end	MARQUE_ALIGNEMENT;
	-----------------


		--^^^^^^^^^^^^^^^^^^^^^^^--
  function	  EST_COMPOSANT_DYNAMIQUE	( COMP_ID :TREE )	return BOOLEAN
  is		---------------------------
  begin
    return  EST_COMPOSANT_DISCR( COMP_ID )  or else  EST_COMPOSANT_REGULIER( COMP_ID );
  end	EST_COMPOSANT_DYNAMIQUE;
	-----------------------


		--^^^^^^^^^^^^^^^^^^^--
  function	  EST_COMPOSANT_DISCR	( COMP_ID :TREE )	return BOOLEAN
  is		-------------------
```

### EST_COMPOSANT_DISCR (l'ancienne EST_COMPOSANT_DYNAMIQUE, renommée)

**Ancre**

```ada
    end loop;
    return  FALSE;

```

**Bloc à remplacer**

```ada
  end	EST_COMPOSANT_DYNAMIQUE;
	-----------------------
```

**Bloc à insérer à la place**

```ada
  end	EST_COMPOSANT_DISCR;
	-------------------
```


## `expander-expressions.adb`

### Variables du corps : DESC_AGG_VAR, DESC_AGG_LEN

**Ancre**

```ada
  package CODI	renames EXPANDER.UTILS;
  use CODI;

```

**Bloc à insérer après l'ancre**

```ada
	-- Agregat tableau vers un composant DYNAMIQUE (option B) : bornes de la
	-- dimension 1 lues dans le DESCRIPTEUR de la destination (variable de
	-- cadre DESC_AGG_VAR, niveau courant) au lieu de reevaluer SM_RANGE --
	-- evaluation unique (LRM 3.7, 3.3.2).  Pose par EMIT_ONE_COMPONENT,
	-- consomme (et efface) a l'entree de CODE_ARRAY_AGGREGATE.
  DESC_AGG_VAR	: STRING( 1 .. 32 );
  DESC_AGG_LEN	: NATURAL		:= 0;

```

### CODE_SUBTYPE_ALLOCATOR

**Ancre**

```ada
	      PUT( tab & "LVA" & tab & ", " );						-- @objet + deplacement
	      REGIONS_PATH( ID );
	      PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
```

**Bloc à remplacer**

```ada
	      CODE_EXP( EXP );
```

**Bloc à insérer à la place**

```ada
	      CODE_VALEUR_DISCRIMINANT( DESIG_TYPE, TREE_VOID, ID, EXP );
```

### CODE_ARRAY_AGGREGATE

**Ancre**

```ada

    LVL_STR	: constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    ANON  : constant STRING	:= ANONYMOUS_NAME_AT( AGGREGATE ) & "_aga";
```

**Bloc à insérer après l'ancre**

```ada
    DESC_LOC	: constant STRING	:= DESC_AGG_VAR( 1 .. DESC_AGG_LEN );			--| contexte consomme ci-dessous
```

### ADD_DIMENSION_RANGE

**Ancre**

```ada

      NB_DIMS := NB_DIMS + 1;

```

**Bloc à insérer après l'ancre**

```ada
      if  RNG.TY = DN_RANGE_ATTRIBUTE  then							--| X'RANGE : l'attribut lui-meme ;
        DIM_TBL( NB_DIMS ).FST_EXP := RNG;							--| CODE_BOUND le lit par
        DIM_TBL( NB_DIMS ).LST_EXP := RNG;							--| CODE_DISCRETE_RANGE_BOUND
        return;
      end if;

```

### COMPUTE_DYNAMIC_DIMS

**Ancre**

```ada
    is			--------------------
    begin
      for  I  in  1 .. NB_DIMS  loop
```

**Bloc à remplacer**

```ada
        CODE_BOUND( DIM_TBL( I ).FST_EXP );
        PUT_LINE( tab & "SD  " & LVL_STR & ", " & FST_NAME( I ) );

        CODE_BOUND( DIM_TBL( I ).LST_EXP );
        PUT_LINE( tab & "SD  " & LVL_STR & ", " & LST_NAME( I ) );
```

**Bloc à insérer à la place**

```ada
        if  DIM_TBL( I ).FST_EXP.TY = DN_RANGE_ATTRIBUTE
	and then  not ( I = 1  and then  DESC_LOC'LENGTH > 0  and then  DST_SLICE_RANGE = TREE_VOID )
        then
	CODE_DISCRETE_RANGE_BOUND( DIM_TBL( I ).FST_EXP, IS_LAST => FALSE );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & FST_NAME( I ) );
	CODE_DISCRETE_RANGE_BOUND( DIM_TBL( I ).LST_EXP, IS_LAST => TRUE );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & LST_NAME( I ) );
        elsif  I = 1  and then  DESC_LOC'LENGTH > 0  and then  DST_SLICE_RANGE = TREE_VOID  then
	PUT_LINE( tab & "LID " & LVL_STR & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_FST_1 ) );	--| bornes du DESCRIPTEUR
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & FST_NAME( I ) );					--| de la destination
	PUT_LINE( tab & "LID " & LVL_STR & ", " & DESC_LOC & "," & INTEGER'IMAGE( CODI.DESC_LST_1 ) );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & LST_NAME( I ) );
        else
        CODE_BOUND( DIM_TBL( I ).FST_EXP );
        PUT_LINE( tab & "SD  " & LVL_STR & ", " & FST_NAME( I ) );

        CODE_BOUND( DIM_TBL( I ).LST_EXP );
        PUT_LINE( tab & "SD  " & LVL_STR & ", " & LST_NAME( I ) );
        end if;
```

### EMIT_COUNT_FOR_CHOICE

**Ancre**

```ada
    begin
      if  CH.TY = DN_CHOICE_RANGE  then
        RNG := D( AS_DISCRETE_RANGE, CH );
```

**Bloc à remplacer**

```ada
        CODE_BOUND( D( AS_EXP2, RNG ) );
        CODE_BOUND( D( AS_EXP1, RNG ) );
```

**Bloc à insérer à la place**

```ada
        if  RNG.TY = DN_RANGE  then
	CODE_BOUND( D( AS_EXP2, RNG ) );
	CODE_BOUND( D( AS_EXP1, RNG ) );
        else											--| X'RANGE, marque de sous-type
	CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
	CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
        end if;
```

### CODE_ARRAY_AGGREGATE (première instruction du corps)

**Ancre**

```ada
	-----------------

  begin
```

**Bloc à insérer après l'ancre**

```ada
    DESC_AGG_LEN := 0;										--| un agregat imbrique ne le reprend pas
```

### EMIT_ONE_COMPONENT

**Ancre**

```ada
	    PUT( tab & "LVA" & tab & ", " );
	    CODI.REGIONS_PATH( TYPE_NAME );
	    PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );						-- @descripteur
```

**Bloc à remplacer**

```ada
	    CODI.DESC_VERS_DONNEES( COMP_ID );							-- @donnees
	    if  COMP_EXP.TY = DN_AGGREGATE  then
	      CODI.POSER_REC_COURANT( CODI.CUR_LEVEL, REC_VAR );
	      CODE_AGGREGATE( COMP_EXP, COMP_TYPE );
	      CODI.OTER_REC_COURANT;
	    else
```

**Bloc à insérer à la place**

```ada
	    if  COMP_EXP.TY = DN_AGGREGATE  then
	      declare
	        DAG	:constant STRING	:= "__DAG" & LABEL_STR( NEW_LABEL );
	      begin
	        PUT_LINE( "VAR " & DAG & ", Q" );
	        PUT_LINE( tab & "DUP" );
	        PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & DAG );		-- @descripteur
	        CODI.DESC_VERS_DONNEES( COMP_ID );						-- @donnees
	        DESC_AGG_VAR( 1 .. DAG'LENGTH ) := DAG;
	        DESC_AGG_LEN := DAG'LENGTH;
	        CODI.POSER_REC_COURANT( CODI.CUR_LEVEL, REC_VAR );
	        CODE_AGGREGATE( COMP_EXP, COMP_TYPE );
	        CODI.OTER_REC_COURANT;
	        DESC_AGG_LEN := 0;
	      end;
	    else
	      CODI.DESC_VERS_DONNEES( COMP_ID );						-- @donnees
```

### TEST_DISCRIMINANTS (en-tête : paramètre ACCES)

**Ancre**

```ada


			-------------------
```

**Bloc à remplacer**

```ada
  procedure		TEST_DISCRIMINANTS	( OBJ :STRING; CONTRAINT :TREE )
```

**Bloc à insérer à la place**

```ada
  procedure		TEST_DISCRIMINANTS	( OBJ :STRING; CONTRAINT :TREE; ACCES :TREE := TREE_VOID )
```

### TEST_DISCRIMINANTS (valeur élaborée)

**Ancre**

```ada
        POP( EXP_S, EXP );
        PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", " & OBJ & ", " );
        REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
```

**Bloc à remplacer**

```ada
        CODE_EXP( EXP );
```

**Bloc à insérer à la place**

```ada
        CODE_VALEUR_DISCRIMINANT( CONTRAINT, ACCES, ID, EXP );
```

### CODE_TYPE_MEMBERSHIP

**Ancre**

```ada
	  if  DESIG.TY = DN_CONSTRAINED_RECORD
	    and then  FULL_TYPE_VIEW( D( SM_BASE_TYPE, DESIG ) ).TY = DN_RECORD
	  then
```

**Bloc à remplacer**

```ada
	    TEST_DISCRIMINANTS( V, DESIG );
```

**Bloc à insérer à la place**

```ada
	    TEST_DISCRIMINANTS( V, DESIG, TS );
```

### Nouvelles procédures : CODE_VALEUR_COMPOSANT_DYNAMIQUE, ELABORER_DISCRIMINANTS, CODE_VALEUR_DISCRIMINANT

**Ancre**

```ada
	-------------------------


```

**Bloc à insérer après l'ancre**

```ada
			-------------------------------
  procedure		CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE )
  is			-------------------------------
	-- Option B : pile = @descripteur du composant dynamique COMP_ID dans un
	-- objet qui a ses descripteurs.  Ecrit VALEUR dans ses donnees : agregat
	-- tableau aux bornes du DESCRIPTEUR (evaluation unique), sinon copie de
	-- SIZ octets.  Consomme l'adresse.
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    DAG		:constant STRING	:= "__DAG" & LABEL_STR( NEW_LABEL );
  begin
    PUT_LINE( "VAR " & DAG & ", Q" );
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "SA" & tab & LVL & ", " & DAG );
    CODI.DESC_VERS_DONNEES( COMP_ID );								-- @donnees
    if  VALEUR.TY = DN_AGGREGATE  then
      DESC_AGG_VAR( 1 .. DAG'LENGTH ) := DAG;
      DESC_AGG_LEN := DAG'LENGTH;
      CODE_AGGREGATE( VALEUR, D( SM_OBJ_TYPE, COMP_ID ) );
      DESC_AGG_LEN := 0;
    else
      PUT_LINE( tab & "LID" & tab & LVL & ", " & DAG & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );
      PUT_LINE( tab & "LI" & tab & "3" );
      PUT_LINE( tab & "SAR" );									-- LEN (octets)
      if  VALEUR.TY = DN_STRING_LITERAL  then
        declare
	NOM	:constant STRING	:= "STRDYN_" & NEW_LABEL;
        begin
	CODE_STRING_LITERAL( VALEUR, NOM );
	PUT_LINE( tab & "LCA" & tab & NOM & ".data_ptr" );
	PUT_LINE( tab & "LA" );
        end;
      else
        CODE_COMPOSITE_DATA_ADDRESS( VALEUR );
      end if;
      PUT_LINE( tab & "BLKMOV" );
    end if;
  end	CODE_VALEUR_COMPOSANT_DYNAMIQUE;
	-------------------------------


		--=====================================================================--
		--  Contraintes ELABOREES (LRM 3.3.2, 3.7.2) : une contrainte de       --
		--  discriminant ecrite dans une declaration (sous-type nomme, type    --
		--  derive, sous-type d'acces, type d'acces a designe contraint) est   --
		--  evaluee UNE fois a l'elaboration, controlee, et rangee chez son    --
		--  proprietaire : <proprio>.__D_<discr>.  Expression statique : non   --
		--  rangee, relue.  Marque : CD_ALIGNMENT( C ) = 1 (inutilise sinon,   --
		--  -1 a la creation du noeud).                                        --
		--=====================================================================--

			-----------
    function		EST_STATIQUE	( EXP :TREE )	return BOOLEAN
    is			-----------
	-- Litteral, caractere, litteral d'enumeration, nombre nomme : relu sans
	-- effet de bord.  Tout le reste est range (valeur a l'elaboration).
    begin
      case  EXP.TY  is
      when DN_NUMERIC_LITERAL | DN_USED_CHAR =>
        return TRUE;
      when DN_PARENTHESIZED =>
        return EST_STATIQUE( D( AS_EXP, EXP ) );
      when DN_USED_OBJECT_ID =>
        return  D( SM_DEFN, EXP ).TY = DN_ENUMERATION_ID
	or else  D( SM_DEFN, EXP ).TY = DN_CHARACTER_ID
	or else  D( SM_DEFN, EXP ).TY = DN_NUMBER_ID;
      when others =>
        return FALSE;
      end case;
    end	EST_STATIQUE;
	------------


			-----------
    function		PROPRIETAIRE	( C :TREE; ACCES :TREE )	return TREE
    is			-----------
	-- Entite dont l'espace de nom porte les valeurs elaborees de C : le
	-- sous-type (ou type derive) NOMME qui le designe ; sinon, le type ou
	-- sous-type d'acces ACCES dont C est le designe anonyme ; sinon VIDE.
      N		: TREE	:= D( XD_SOURCE_NAME, C );
    begin
      if  N /= TREE_VOID
        and then  ( N.TY = DN_SUBTYPE_ID  or else  N.TY = DN_TYPE_ID )
        and then  D( SM_TYPE_SPEC, N ) = C
      then
        return N;
      end if;
      if  ACCES /= TREE_VOID  then
        N := D( XD_SOURCE_NAME, ACCES );
        if  N /= TREE_VOID  and then  ( N.TY = DN_SUBTYPE_ID  or else  N.TY = DN_TYPE_ID )  then
	return N;
        end if;
      end if;
      return TREE_VOID;
    end	PROPRIETAIRE;
	------------


			----------------------
  procedure		ELABORER_DISCRIMINANTS	( C :TREE )
  is			----------------------
	-- A emettre DANS l'espace de nom du proprietaire (deja ouvert).  Chaque
	-- valeur : evaluee, controlee contre le sous-type de son discriminant
	-- (CONSTRAINT_ERROR a l'elaboration), rangee si non statique.
    LVL		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    BASE_REC	: TREE;
    EXP_S		: SEQ_TYPE;
    EXP		: TREE;
    DECL_S	: SEQ_TYPE;
    DECL		: TREE;
    ID_S		: SEQ_TYPE;
    ID		: TREE;
  begin
    if  C.TY /= DN_CONSTRAINED_RECORD  then
      return;
    end if;
    BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, C ) );
    while  BASE_REC.TY = DN_CONSTRAINED_RECORD  loop
      BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
    end loop;
    if  BASE_REC.TY /= DN_RECORD  then
      return;
    end if;
    EXP_S  := LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
    DECL_S := LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
    while  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
      while  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
        POP( ID_S, ID );
        POP( EXP_S, EXP );
        if  not EST_STATIQUE( EXP )  then
	PUT_LINE( "VAR __D_" & PRINT_NAME( D( LX_SYMREP, ID ) ) & ", "
		  & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, ID ) ) );
        end if;
        CODE_EXP( EXP );
        CODE_RANGE_CHECK( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) );
        if  EST_STATIQUE( EXP )  then
	PUT_LINE( tab & "DROP" );
        else
	PUT_LINE( tab & "S" & OPER_SIZ_CHAR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", __D_"
		  & PRINT_NAME( D( LX_SYMREP, ID ) ) );
	DI( CD_ALIGNMENT, C, 1 );
        end if;
      end loop;
    end loop;
  end	ELABORER_DISCRIMINANTS;
	----------------------


			------------------------
  procedure		CODE_VALEUR_DISCRIMINANT	( C, ACCES, DISCR_ID, EXP :TREE )
  is			------------------------
	-- Empile la valeur du discriminant DISCR_ID donnee par EXP, expression
	-- de la contrainte C : valeur ELABOREE chez le proprietaire si C a ete
	-- elabore et EXP est bien SA i-eme expression ; sinon CODE_EXP( EXP ).
    PROPRIO	: TREE;
    BASE_REC	: TREE;
    EXP_S		: SEQ_TYPE;
    E		: TREE;
    DECL_S	: SEQ_TYPE;
    DECL		: TREE;
    ID_S		: SEQ_TYPE;
    ID		: TREE;
    TROUVE	: BOOLEAN		:= FALSE;
  begin
    if  C = TREE_VOID  or else  C.TY /= DN_CONSTRAINED_RECORD
      or else  EST_STATIQUE( EXP )  or else  MARQUE_ALIGNEMENT( C ) /= 1
    then
      CODE_EXP( EXP );
      return;
    end if;
    BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, C ) );
    while  BASE_REC.TY = DN_CONSTRAINED_RECORD  loop
      BASE_REC := FULL_TYPE_VIEW( D( SM_BASE_TYPE, BASE_REC ) );
    end loop;
    EXP_S  := LIST( D( SM_NORMALIZED_DSCRMT_S, C ) );
    DECL_S := LIST( D( SM_DISCRIMINANT_S, BASE_REC ) );
    while  not TROUVE  and then  not IS_EMPTY( DECL_S )  loop
      POP( DECL_S, DECL );
      ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
      while  not TROUVE  and then  not IS_EMPTY( ID_S )  and then  not IS_EMPTY( EXP_S )  loop
        POP( ID_S, ID );
        POP( EXP_S, E );
        TROUVE := ID = DISCR_ID;
      end loop;
    end loop;
    PROPRIO := PROPRIETAIRE( C, ACCES );
    if  not TROUVE  or else  E /= EXP  or else  PROPRIO = TREE_VOID  then
      CODE_EXP( EXP );
      return;
    end if;

    declare
      LVL	: INTEGER	:= DI( CD_LEVEL, D( SM_TYPE_SPEC, PROPRIO ) );
    begin
      PUT( tab & OPER_LOAD_STR( FULL_TYPE_VIEW( D( SM_OBJ_TYPE, DISCR_ID ) ) ) & tab & IMAGE( LVL ) & ", " );
      if  LVL /= INTEGER( CODI.CUR_LEVEL )
        or else  D( XD_REGION, PROPRIO ).TY = DN_PACKAGE_ID
      then
        REGIONS_PATH( PROPRIO );
      end if;
      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, PROPRIO ) ) & ".__D_" & PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
    end;
  end	CODE_VALEUR_DISCRIMINANT;
	------------------------


```

### CODE_ACCESS_CONSTRAINT_CHECK (valeur élaborée)

**Ancre**

```ada
	POP( EXP_S, EXP );
	PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL & ", " & ACC & ", " );
	REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
```

**Bloc à remplacer**

```ada
	CODE_EXP( EXP );
```

**Bloc à insérer à la place**

```ada
	CODE_VALEUR_DISCRIMINANT( DESIG, TYPE_SPEC, ID, EXP );
```


## `expander-declarations.adb`

### COMPILE_RECORD_VAR

**Ancre**

```ada

		      CODI.REGIONS_PATH( BASE_NAME );
		      PUT_LINE( BASE_STR & "." & PRINT_NAME( D( LX_SYMREP, DISCR_ID ) ) );
```

**Bloc à remplacer**

```ada
		      EXPRESSIONS.CODE_EXP( DSCRMT_EXP );
```

**Bloc à insérer à la place**

```ada
		      EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( TYPE_SPEC, TREE_VOID, DISCR_ID, DSCRMT_EXP );	-- valeur ELABOREE d'un sous-type nomme
```

### COMPILE_RECORD_VAR (défaut d'un composant dynamique)

**Ancre**

```ada
		COMP_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
	        begin
		if  FIELD_INIT /= TREE_VOID  and then  CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
```

**Bloc à remplacer**

```ada
		  CODI.TROU( "COMPILE_RECORD_VAR defaut d'un composant dynamique (etape 2)", COMP_ID );
```

**Bloc à insérer à la place**

```ada
		  PUT( tab & "LIVA " & LVL_STR & ", " );						--| @descripteur dans l'objet
		  CODI.REGIONS_PATH( VC_NAME );
		  PUT( VC_STR & "_disp, " );
		  CODI.REGIONS_PATH( TYPE_NAME );
		  PUT_LINE( TYPE_NAME_STR & "." & COMP_STR );
		  EXPRESSIONS.CODE_VALEUR_COMPOSANT_DYNAMIQUE( COMP_ID, FIELD_INIT );
```

### CODE_INIT_DESCRIPTEURS.UN_COMPOSANT (bornes d'un composant régulier)

**Ancre**

```ada
        CODI.TROU( "CODE_INIT_DESCRIPTEURS element de taille non statique", ELEM );
      end if;

```

**Bloc à remplacer**

```ada
      -- FST_1, LST_1 : bornes evaluees dans l'objet courant
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
      DANS_OBJET( COMP_ID, CODI.DESC_FST_1 );
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
      DANS_OBJET( COMP_ID, CODI.DESC_LST_1 );
```

**Bloc à insérer à la place**

```ada
      if  CODI.EST_COMPOSANT_REGULIER( COMP_ID )  then
	-- Composant REGULIER : bornes elaborees UNE fois au type -- patron du
	-- sous-type nomme, ou bloc local _<comp>__type du type record.
        declare
	NOM	: TREE		:= D( XD_SOURCE_NAME, COMP_TYPE );
	NIVEAU	:constant STRING	:= IMAGE( DI( CD_LEVEL, COMP_TYPE ) );

	procedure	BORNE	( CHAMP :STRING )
	is
	begin
	  PUT( tab & "LD" & tab & NIVEAU & ", " );
	  if  NOM /= TREE_VOID  and then  ( NOM.TY = DN_SUBTYPE_ID  or else  NOM.TY = DN_TYPE_ID )
	    and then  D( SM_TYPE_SPEC, NOM ) = COMP_TYPE
	  then
	    REGIONS_PATH( NOM );
	    PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, NOM ) ) & "." & CHAMP );
	  else
	    declare
	      R	: TREE	:= BASE_REC;
	    begin
	      while  R.TY = DN_CONSTRAINED_RECORD  loop
	        R := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, R ) );
	      end loop;
	      REGIONS_PATH( D( XD_SOURCE_NAME, R ) );
	      PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, R ) ) ) & "._"
		        & PRINT_NAME( D( LX_SYMREP, COMP_ID ) ) & "__type." & CHAMP );
	    end;
	  end if;
	end	BORNE;

        begin
	BORNE( "_FST_1" );
	DANS_OBJET( COMP_ID, CODI.DESC_FST_1 );
	BORNE( "_LST_1" );
	DANS_OBJET( COMP_ID, CODI.DESC_LST_1 );
        end;
      else
      -- FST_1, LST_1 : bornes evaluees dans l'objet courant
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => FALSE );
      DANS_OBJET( COMP_ID, CODI.DESC_FST_1 );
      EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( D( SM_RANGE, IDX ), IS_LAST => TRUE );
      DANS_OBJET( COMP_ID, CODI.DESC_LST_1 );
      end if;
```

### CODE_OBJET_DYNAMIQUE (valeur élaborée des discriminants)

**Ancre**

```ada
        else
	POP( EXPS, EXP );
        end if;
```

**Bloc à remplacer**

```ada
        EXPRESSIONS.CODE_EXP( EXP );
```

**Bloc à insérer à la place**

```ada
        EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( REC_TYPE, TREE_VOID, DISCR_ID, EXP );			-- valeur elaboree, ou l'expression
```


## `expander-declarations-types_decls.adb`

### CODE_TYPE_DECL

**Ancre**

```ada

    elsif  TYPE_SPEC.TY = DN_ACCESS		then  CODE_ACCESS_DECL	     ( TYPE_DECL );

```

**Bloc à insérer après l'ancre**

```ada
    elsif  TYPE_SPEC.TY = DN_CONSTRAINED_ACCESS  then
			--| type T is access R (e) : l'analyse donne un sous-type d'acces
			--| contraint d'une base anonyme.  Contrainte du designe evaluee
			--| UNE fois, controlee, rangee (<type>.__D_x) -- LRM 3.3.2, 3.7.2
      declare
        TYPE_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
        DES	: TREE		:= D( SM_DESIG_TYPE, TYPE_SPEC );
      begin
        DI( CD_LEVEL,    TYPE_SPEC, INTEGER( CODI.CUR_LEVEL ) );
        DB( CD_COMPILED, TYPE_SPEC, TRUE );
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
        PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", DESIG__u" );
        if  DES.TY = DN_CONSTRAINED_RECORD
	and then  not ( D( XD_SOURCE_NAME, DES ).TY = DN_SUBTYPE_ID
		    and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, DES ) ) = DES )
        then
	EXPRESSIONS.ELABORER_DISCRIMINANTS( DES );
        end if;
        PUT_LINE( "end namespace" );
      end;

```

### CODE_RECORD_DECL : pré-passe MARQUER_LES_REGULIERS

**Ancre**

```ada
      return;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
			-------------------------
			MARQUER_LES_REGULIERS:
    declare
	-- Composant tableau a bornes NON statiques, hors discriminant (A : S
	-- avec S IS ARR (1 .. F (X)), ou A : ARR (1 .. F (X))) : ses bornes
	-- sont elaborees UNE fois au type (patron du sous-type nomme, ou bloc
	-- local _<comp>__type ci-dessous) ; l'objet le porte comme un composant
	-- DYNAMIQUE de l'option B.  Marque CD_ALIGNMENT( sous-type ) = 2.
		-------------
      procedure	MARQUER_LISTE	( CL :TREE )
      is		-------------
        DECL_S	: SEQ_TYPE;
        DECL	: TREE;
        ID_S	: SEQ_TYPE;
        ID	: TREE;
        T	: TREE;
      begin
        if  CL = TREE_VOID  or else  CL = TREE_NIL  then
	return;
        end if;
        DECL_S := LIST( D( AS_DECL_S, CL ) );
        while  not IS_EMPTY( DECL_S )  loop
	POP( DECL_S, DECL );
	if  DECL.TY /= DN_NULL_COMP_DECL  then
	  ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  while  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
	    T := D( SM_OBJ_TYPE, ID );
	    if  T.TY = DN_CONSTRAINED_ARRAY
	      and then  not CODI.EST_COMPOSANT_DISCR( ID )
	      and then  STATIC_TYPE_SIZE_BITS( T ) = 0
	    then
	      declare
	        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, T ) );
	        IDX	: TREE;
	        ELEM	: TREE		:= FULL_TYPE_VIEW( D( SM_COMP_TYPE, D( SM_BASE_TYPE, T ) ) );
	      begin
	        POP( IDX_S, IDX );
	        if  IS_EMPTY( IDX_S )								-- 1 dimension (descripteur 1-dim)
		and then  ( CODI.EST_ACCES( ELEM )  or else  ELEM.TY = DN_FLOAT
			  or else  ( D( CD_IMPL_SIZE, ELEM ) /= TREE_VOID
				   and then  DI( CD_IMPL_SIZE, ELEM ) > 0 ) )		-- element de taille statique
	        then
		DI( CD_ALIGNMENT, T, 2 );
	        end if;
	      end;
	    end if;
	  end loop;
	end if;
        end loop;
        declare
	VP	: TREE	:= D( AS_VARIANT_PART, CL );
	VAR_S	: SEQ_TYPE;
	VAR_E	: TREE;
        begin
	if  VP /= TREE_VOID  and then  VP /= TREE_NIL  then
	  VAR_S := LIST( D( AS_VARIANT_S, VP ) );
	  while  not IS_EMPTY( VAR_S )  loop
	    POP( VAR_S, VAR_E );
	    if  VAR_E.TY = DN_VARIANT  then
	      MARQUER_LISTE( D( AS_COMP_LIST, VAR_E ) );
	    end if;
	  end loop;
	end if;
        end;
      end	MARQUER_LISTE;
	-------------
    begin
      MARQUER_LISTE( D( SM_COMP_LIST, TYPE_SPEC ) );
    end	MARQUER_LES_REGULIERS;
	---------------------

```

### CODE_RECORD_DECL.INSERER_COMP_LIST (bloc info conservé pour un composant régulier)

**Ancre**

```ada
	        LOCAL_INFO_STR	:constant STRING	:= '_' & COMP_ID_STR & "__type";

	      begin
```

**Bloc à remplacer**

```ada
	        if  CODI.EST_COMPOSANT_DYNAMIQUE( COMP_ID )  then
```

**Bloc à insérer à la place**

```ada
	        if  CODI.EST_COMPOSANT_DISCR( COMP_ID )  then					--| (un composant REGULIER garde son bloc info :
```

### CODE_RECORD_DECL.INSERER_COMP_LIST (niveau de la vue complète)

**Ancre**

```ada

	        else
		PUT( "USEINFO " & LVL_STR & ", " & COMP_ID_STR & ", " );
```

**Bloc à remplacer**

```ada
		PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, COMP_TYPE ) ) & ", " );
```

**Bloc à insérer à la place**

```ada
		PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, FULL_TYPE_VIEW( COMP_TYPE ) ) ) & ", " );	--| ACR (F) : niveau de la base
```

### CODE_CONSTRAINED_RECORD_DECL (élaboration de la contrainte)

**Ancre**

```ada
  -- Composants ordinaires et variants du record racine.
  EMIT_COMP_LIST_ALIASES( D( SM_COMP_LIST, BASE_REC ) );

```

**Bloc à insérer après l'ancre**

```ada
  -- LRM 3.7.2 : contrainte evaluee UNE fois, controlee, rangee (<vue>.__D_x)
  if  TYPE_SPEC.TY = DN_CONSTRAINED_RECORD  and then  D( XD_SOURCE_NAME, TYPE_SPEC ) = TYPE_NAME  then
    EXPRESSIONS.ELABORER_DISCRIMINANTS( TYPE_SPEC );
  end if;

```

### CODE_ACCESS_DECL

**Ancre**

```ada
    end if;

    PUT_LINE( tab & "SA" & tab & LVL_STR & ", DESIG__u" );
```

**Bloc à insérer après l'ancre**

```ada

    -- access R (e) : contrainte ANONYME du designe, elaboree ici (<type>.__D_x)
    if  RAW_DESIG_TYPE.TY = DN_CONSTRAINED_RECORD
      and then  not ( D( XD_SOURCE_NAME, RAW_DESIG_TYPE ).TY = DN_SUBTYPE_ID
		  and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, RAW_DESIG_TYPE ) ) = RAW_DESIG_TYPE )
    then
      EXPRESSIONS.ELABORER_DISCRIMINANTS( RAW_DESIG_TYPE );
    end if;
```

### CODE_SUBTYPE_DECL

**Ancre**

```ada
    elsif  TYPE_SPEC.TY = DN_FIXED  then
      EMIT_FIXED_TYPE_INFO( SUBTYPE_STR, LVL_STR, TYPE_SPEC );

```

**Bloc à insérer après l'ancre**

```ada
    elsif  TYPE_SPEC.TY = DN_CONSTRAINED_ACCESS  then
			--| subtype A3 is ACC (e) : contrainte du designe evaluee UNE
			--| fois, controlee, rangee (<sous-type>.__D_x) -- LRM 3.3.2
      PUT_LINE( SUBTYPE_STR & " = '" & SUBTYPE_STR & "'" );
      PUT_LINE( "namespace " & SUBTYPE_STR );
      declare
        DES	: TREE	:= D( SM_DESIG_TYPE, TYPE_SPEC );
      begin
        if  DES.TY = DN_CONSTRAINED_RECORD
	and then  not ( D( XD_SOURCE_NAME, DES ).TY = DN_SUBTYPE_ID
		    and then  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, DES ) ) = DES )
        then
	EXPRESSIONS.ELABORER_DISCRIMINANTS( DES );					-- designe ANONYME seulement
        end if;
      end;
      PUT_LINE( "end namespace" );

```


## `expander-instructions.adb`

### WRAP_COMPOSITE_ACTUAL_DOUBLET (contrôle des discriminants d'un paramètre)

**Ancre**

```ada
		POP( EXP_S, EXP );
		PUT( tab & OPER_LOADI_STR( D( SM_OBJ_TYPE, ID ) ) & tab & LVL_STR & ", " & ADR & ", " );
		REGIONS_PATH( ID );  PUT_LINE( PRINT_NAME( D( LX_SYMREP, ID ) ) );
```

**Bloc à remplacer**

```ada
		EXPRESSIONS.CODE_EXP( EXP );
```

**Bloc à insérer à la place**

```ada
		EXPRESSIONS.CODE_VALEUR_DISCRIMINANT( F_TYPE, TREE_VOID, ID, EXP );
```

### CODE_ASSIGN, destination dynamique (TROU retiré)

**Ancre**

```ada
	if  CODI.EST_SELECTION_DYNAMIQUE( DST_NAME )  then
			--| Option B : destination = donnees du composant, LEN = SIZ du
			--| descripteur (bits -> octets), source = @data (regle n 112).
```

**Bloc à remplacer**

```ada
	  if  SRC_EXP.TY = DN_AGGREGATE  then
	    CODI.TROU( "CODE_ASSIGN agregat vers composant dynamique (etape 2)", SRC_EXP );
	  end if;
```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_ASSIGN, destination dynamique (source agrégat)

**Ancre**

```ada
	    PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );
	    PUT_LINE( tab & "LI" & tab & "3" );
	    PUT_LINE( tab & "SAR" );									-- LEN
```

**Bloc à remplacer**

```ada
	    EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );						-- @SRC
```

**Bloc à insérer à la place**

```ada
	    if  SRC_EXP.TY = DN_AGGREGATE  then							--| agregat : doublet a bornes propres
	      declare										--| (choix, ou S'FIRST) ; longueur
	        SRCI	:constant STRING	:= "__AFI" & NEW_LABEL;					--| controlee (SIZ egales, 5.2.1)
	      begin
	        PUT_LINE( "VAR " & SRCI & ", Q" );
	        EXPRESSIONS.CODE_ARRAY_OPERAND( SRC_EXP, "AFDYN_" & NEW_LABEL,
					  CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, D( SM_EXP_TYPE, DST_NAME ) ) ) );
	        PUT_LINE( tab & "DUP" );
	        PUT_LINE( tab & "LA" & tab & "-1, 8" );
	        PUT_LINE( tab & "SA" & tab & LVL & ", " & SRCI );
	        PUT_LINE( tab & "LA" & tab & "-1, 0" );						-- @SRC
	        if  CODI.CHECKS_ENABLED  then
		PUT_LINE( tab & "LID" & tab & LVL & ", " & SRCI & ", 0" );
		PUT_LINE( tab & "LID" & tab & LVL & ", " & DESC & "," & INTEGER'IMAGE( CODI.DESC_SIZ ) );
		PUT_LINE( tab & "CNE" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	        end if;
	      end;
	    else
	      EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( SRC_EXP );					-- @SRC
	    end if;
```

