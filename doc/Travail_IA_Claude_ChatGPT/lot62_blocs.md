# Lot 62 - 'POSITION, 'FIRST_BIT, 'LAST_BIT, 'STORAGE_SIZE, 'SIZE d'un sous-type de prive, initialisation d'un tableau non contraint

Sur le lot 61. Second lot d'attributs avant les génériques.

- **`R.C'POSITION`, `R.C'FIRST_BIT`, `R.C'LAST_BIT`** (LRM 13.7.2) : composant d'une clause de représentation — valeurs de la clause ; sinon composant aligné sur l'octet — `POSITION` = déplacement du composant (le symbole `STATOFS` qu'emploie `CODE_SELECTED`), `FIRST_BIT` = 0, `LAST_BIT` = `C'SIZE` − 1. `'FIRST_BIT` tombait jusqu'ici dans `'FIRST` (même début de nom). Composant dynamique (option B) : TROU explicite.
- **`T'STORAGE_SIZE`** d'un type d'accès : valeur de la clause `FOR T'STORAGE_SIZE USE E` (sur le type ou un ancêtre), sinon 0 (tas commun). Type tâche : hors champ.
- **`T'SIZE`** d'un sous-type de type privé (`SUBTYPE C IS LP`) : patron de la vue pleine (`_C.use__info` était introuvable).
- **Objet tableau non contraint** initialisé par un objet entier, une conversion (`X : ARR := ARR (Z)`), un agrégat multidimensionnel ou un agrégat à choix non statiques : bornes de la valeur, à N dimensions (doublet de la valeur, info partagée, longueur = produit des longueurs × taille d'un composant).

Campagnes : T1 et T2 1 054 → **1 063** (+9 : c34005s, c34006a/g/j, c36205j, c41402a, cd1009j/r/s), 0 perdu, TROU 30 → 14. Point fixe 9 918 608 octets ; **aucun changement du code généré de TLALOC** (le T2 du lot 61 sur ces sources donne exactement le T2t). Témoin `attr62` (dans le patch) ; 104 témoins passent avec T1 et T2.

Tests qui sortent du TROU mais échouent plus loin, sur des défauts distincts : c34007m/p/s (déréférence d'un accès **nul** : signal 11 au lieu de CONSTRAINT_ERROR — aucun contrôle d'accès nul à la déréférence), cd7205c (dépassement de `'STORAGE_SIZE` non détecté), c36304a (bornes d'une concaténation `S & ""` : `CONCAT_STRING` rend 1 .. N), c45345a (débordement d'une concaténation), c36174a (agrégat à 5 dimensions : `_FST_5`), c36205k (`CODE_SLICE`, `idl.adb:402`).


Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations.adb`

### COMPILE_ARRAY_VAR : NB_DIMENSIONS_TYPE, INIT_NON_CONTRAINTE_PAR_DOUBLET (nouvelles, avant UNCONSTRAINED_AGGREGATE_OBJECT)

**Ancre**

```ada
	  PUT_LINE( tab & "LI" & tab & "3" );
	  PUT_LINE( tab & "SAR" );
	end	LONGUEUR_LITTERAL;
		-----------------


```

**Bloc à insérer après l'ancre**

```ada
		------------------
      function	NB_DIMENSIONS_TYPE	return INTEGER				--| lot 62 : dimensions de TYPE_SPEC
      is	------------------
        NB	: INTEGER	:= 0;
        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) ) );
        IDX	: TREE;
      begin
        while  not IS_EMPTY( IDX_S )  loop
	POP( IDX_S, IDX );
	NB := NB + 1;
        end loop;
        return  NB;
      end	NB_DIMENSIONS_TYPE;
	------------------

		-------------------------------
      procedure	INIT_NON_CONTRAINTE_PAR_DOUBLET	( INIT_EXP :TREE )
      is	-------------------------------
	--| Lot 62 (LRM 3.6.1) : objet NON contraint initialise par une valeur tableau qui a
	--| un doublet (objet entier, conversion, agregat multidimensionnel) : les bornes de
	--| l'objet sont celles de la valeur.  Modele de la branche tranche (commit 6), a N
	--| dimensions : doublet par CODE_ARRAY_OPERAND, __u partage son info (bornes
	--| immuables), longueur = produit des (LST_k - FST_k + 1) x COMP_SIZ / 8, deplacements
	--| numeriques de l'info (DESC_FST / DESC_LST, disposition d'un patron).
        NB_DIM	:constant INTEGER	:= NB_DIMENSIONS_TYPE;
      begin
	PUT_LINE( "VAR " & VC_STR & "__isrc, Q" );
	PUT_LINE( "VAR " & VC_STR & "__ilen, Q" );
	EXPRESSIONS.CODE_ARRAY_OPERAND( INIT_EXP, VC_STR & "__init", TYPE_SPEC );		-- @doublet source
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__isrc" );
	PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__isrc" );
	PUT_LINE( tab & "LA , 8" );
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__u" );			-- __u := info de la valeur
	PUT_LINE( tab & "LID " & LVL_STR & ", " & VC_STR & "__u, 4" );			-- COMP_SIZ (bits)
	PUT_LINE( tab & "LI" & tab & '8' );
	PUT_LINE( tab & "DIV" );
	for  K in 1 .. NB_DIM  loop
	  PUT_LINE( tab & "LID " & LVL_STR & ", " & VC_STR & "__u," & INTEGER'IMAGE( CODI.DESC_LST( K, NB_DIM ) ) );
	  PUT_LINE( tab & "LID " & LVL_STR & ", " & VC_STR & "__u," & INTEGER'IMAGE( CODI.DESC_FST( K, NB_DIM ) ) );
	  PUT_LINE( tab & "SUB" );
	  PUT_LINE( tab & "INC" );
	  PUT_LINE( tab & "CLAMP0" );
	  PUT_LINE( tab & "MUL" );
	end loop;
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__ilen" );
	PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__ilen" );
	PUT_LINE( tab & "CO_VAR" );
	PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );			-- @DST
	PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__ilen" );			-- LEN
	PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "__isrc" );
	PUT_LINE( tab & "LA" );								-- @SRC = data_ptr du doublet
	PUT_LINE( tab & "BLKMOV" );
      end	INIT_NON_CONTRAINTE_PAR_DOUBLET;
	-------------------------------

```

### UNCONSTRAINED_AGGREGATE_OBJECT : choix non statiques par le doublet

**Ancre**

```ada

        if  SEEN_POSITIONAL  and  SEEN_NAMED  then				-- melange : illegal RM83 4.3
	PUT_LINE( "; COMPILE_ARRAY_VAR : agregat mixte positionnel/nomme" );
	raise PROGRAM_ERROR;
        end if;

```

**Bloc à remplacer**

```ada
        if  SEEN_NAMED  and then  not ALL_CHOICES_STATIC  then
	PUT_LINE( "; COMPILE_ARRAY_VAR : agregat non contraint a choix non statiques" );
	raise PROGRAM_ERROR;
```

**Bloc à insérer à la place**

```ada
        if  SEEN_NAMED  and then  not ALL_CHOICES_STATIC  then			--| lot 62 : choix NON statiques (c36304a) :
	INIT_NON_CONTRAINTE_PAR_DOUBLET( AGG );					--| bornes evaluees par l'agregat operande
	return;									--| (doublet, CHOIX_EVALUE du lot 36)
```

### COMPILE_ARRAY_VAR : agrégat non contraint multidimensionnel

**Ancre**

```ada
	    PUT( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__u" );
	    if  CODI.DEBUG  then PUT( tab50 & "; array info ptr from function result" ); end if;
	    NEW_LINE;


	  elsif  INIT_EXP.TY = DN_AGGREGATE  then
```

**Bloc à remplacer**

```ada
	    if  TYPE_SPEC.TY = DN_ARRAY  then								-- objet NON contraint : bornes déduites
```

**Bloc à insérer à la place**

```ada
	    if  TYPE_SPEC.TY = DN_ARRAY  and then  NB_DIMENSIONS_TYPE > 1  then			--| lot 62 : agregat MULTIDIMENSIONNEL
	      INIT_NON_CONTRAINTE_PAR_DOUBLET( INIT_EXP );							--| (c36174a, c36304a) : doublet (lot 35)
	    elsif  TYPE_SPEC.TY = DN_ARRAY  then								-- objet NON contraint : bornes déduites
```

### COMPILE_ARRAY_VAR : initialisation non contrainte par objet ou conversion

**Ancre**

```ada
	  -- X : ARR := ARR(Z) (Z derive) passe par le meme chemin.  L'init par
	  -- APPEL DE FONCTION reste au TROU ci-dessous : protocole << lieu
	  -- resultat >> des fonctions a resultat composite SUSPENDU (carnet,
	  -- preuve CONV_DER1 v1 du 30/07) -- le bilan prescrivait cette forme
	  -- au temoin, il precedait la preuve.
	    if  TYPE_SPEC.TY = DN_ARRAY  then
```

**Bloc à remplacer**

```ada
	      CODI.TROU( "COMPILE_ARRAY_VAR init NON CONTRAINTE par objet entier (remede : modele tranche, commit 6)", INIT_EXP );
	    end if;
	    COVAR_ALLOCATE;
	    PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );					-- @DST
	    PUT( tab & "LD" & tab & IMAGE( TYPE_LEVEL ) & ", " );						-- LEN en octets : SIZ destination / 8
	    PUT_TYPE_INFO_PREFIX;
	    PUT_LINE( ".SIZ__" );
	    PUT_LINE( tab & "LI" & tab & '8' );
	    PUT_LINE( tab & "DIV" );
	    EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( INIT_EXP );						-- @SRC (@doublet -> La par la regle)
	    PUT_LINE( tab & "BLKMOV" );
```

**Bloc à insérer à la place**

```ada
			--| Lot 62 (LRM 3.6.1) : X : ARR := Y, ou ARR (Z), ARR NON contraint.
	      INIT_NON_CONTRAINTE_PAR_DOUBLET( INIT_EXP );
	    else
	      COVAR_ALLOCATE;
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );					-- @DST
	      PUT( tab & "LD" & tab & IMAGE( TYPE_LEVEL ) & ", " );						-- LEN en octets : SIZ destination / 8
	      PUT_TYPE_INFO_PREFIX;
	      PUT_LINE( ".SIZ__" );
	      PUT_LINE( tab & "LI" & tab & '8' );
	      PUT_LINE( tab & "DIV" );
	      EXPRESSIONS.CODE_COMPOSITE_DATA_ADDRESS( INIT_EXP );						-- @SRC (@doublet -> La par la regle)
	      PUT_LINE( tab & "BLKMOV" );
	    end if;
```


## `expander-expressions-attributs.adb`

### CODE_SIZE : patron de la vue pleine

**Ancre**

```ada
	if  TYPE_SPEC.TY = DN_PRIVATE  or  TYPE_SPEC.TY = DN_L_PRIVATE  then
	  TYPE_SPEC := D( SM_TYPE_SPEC, TYPE_SPEC );
	end if;

	PUT( tab & "LID" & tab );
	PUT( INTEGER'IMAGE( DI( CD_LEVEL, TYPE_SPEC ) ) & ", " );
```

**Bloc à remplacer**

```ada
	CODI.REGIONS_PATH( TYPE_NAME );
	PUT_LINE( '_' & TYPE_STR & ".use__info" );
```

**Bloc à insérer à la place**

```ada
	CODI.REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );				--| lot 62 : nom de la vue PLEINE --
	PUT_LINE( '_' & PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, TYPE_SPEC ) ) )		--| SUBTYPE C IS LP (prive) n'a pas de
		& ".use__info" );								--| patron _C (c34006g, c34005s)
```

### CODE_BIT_ATTRIBUTE, CODE_STORAGE_SIZE (nouvelles, avant CODE_FUNCTION_PREFIX_ATTRIBUTE)

**Ancre**

```ada
      end if;

    end	CODE_WIDTH;
	----------


```

**Bloc à insérer après l'ancre**

```ada
		------------------
    procedure	CODE_BIT_ATTRIBUTE	( QUOI :CHARACTER )
    is		------------------
		--| Lot 62 (LRM 13.7.2) : R.C'POSITION (octets depuis le debut du record),
		--| R.C'FIRST_BIT, R.C'LAST_BIT (bits depuis cet octet).  Composant d'une
		--| clause de representation : valeurs de la clause (GET_COMPONENT_REP) ;
		--| sinon composant aligne sur l'octet : POSITION = deplacement STATOFS du
		--| composant (le symbole de CODE_SELECTED), FIRST_BIT = 0, LAST_BIT =
		--| C'SIZE - 1.  Composant dynamique (option B) : refus bruyant.
      CID		: TREE	:= D( SM_DEFN, D( AS_DESIGNATOR, RAW_PREFIX ) );
      OCTET, PREMIER, DERNIER, LARGEUR	: INTEGER;
    begin
      if  REPRESENTED_ITEMS.HAS_COMPONENT_REP( CID )  then
        REPRESENTED_ITEMS.GET_COMPONENT_REP( CID, OCTET, PREMIER, DERNIER, LARGEUR );
        case  QUOI  is
        when  'P'	=> PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( OCTET ) );
        when  'F'	=> PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( PREMIER ) );
        when  others	=> PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( DERNIER ) );
        end case;

      elsif  CODI.EST_SELECTION_DYNAMIQUE( RAW_PREFIX )  then
        TROU( "CODE_BIT_ATTRIBUTE composant dynamique (option B)", CID );

      else
        case  QUOI  is
        when  'P'	=> PUT( tab & "LI" & tab );
		   REGIONS_PATH( CID );
		   PUT_LINE( PRINT_NAME( D( LX_SYMREP, CID ) ) );
        when  'F'	=> PUT_LINE( tab & "LI" & tab & "0" );
        when  others	=> CODE_SIZE;							-- C'SIZE - 1 : coherent avec
		   PUT_LINE( tab & "DEC" );						-- l'attribut 'SIZE du composant
        end case;
      end if;
    end	CODE_BIT_ATTRIBUTE;
	------------------

		-----------------
    procedure	CODE_STORAGE_SIZE
    is		-----------------
		--| Lot 62 (LRM 13.2, 13.7.2) : T'STORAGE_SIZE d'un type d'ACCES : valeur
		--| de la clause FOR T'STORAGE_SIZE USE E (SM_STORAGE_SIZE, posee par le
		--| frontal sur le type, ou sur un ancetre pour un type derive), sinon 0
		--| (tas commun, aucune reserve propre a la collection).  E est evaluee a
		--| l'emploi (regle C2).  Type tache : hors champ (tasking).
      PREFIX_DEFN	: TREE	:= DEFN_OU_VIDE( PREFIX_NAME );
      TS		: TREE	:= TREE_VOID;
      PRECEDENT	: TREE	:= TREE_VOID;
    begin
      if  PREFIX_DEFN /= TREE_VOID  and then  PREFIX_DEFN.TY in CLASS_TYPE_NAME  then
        TS := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, PREFIX_DEFN ) );
      end if;
      if  TS = TREE_VOID  or else  TS.TY = DN_TASK_SPEC  then
        TROU( "CODE_ATTRIBUTE 'STORAGE_SIZE (tache ou prefixe non traite)" );
      end if;

      while  TS /= TREE_VOID  and then  TS /= PRECEDENT  loop
        if  TS.TY = DN_ACCESS  and then  D( SM_STORAGE_SIZE, TS ) /= TREE_VOID  then
	CODE_EXP( D( SM_STORAGE_SIZE, TS ) );
	return;
        end if;
        PRECEDENT := TS;
        if  D( SM_BASE_TYPE, TS ) /= TREE_VOID  and then  D( SM_BASE_TYPE, TS ) /= TS  then
	TS := FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
        elsif  TS.TY = DN_ACCESS  and then  D( SM_DERIVED, TS ) /= TREE_VOID  then
	TS := FULL_TYPE_VIEW( D( SM_DERIVED, TS ) );
        end if;
      end loop;
      PUT_LINE( tab & "LI" & tab & "0" );								-- pas de clause
    end	CODE_STORAGE_SIZE;
	-----------------

```

### CODE_ATTRIBUTE : 'FIRST_BIT

**Ancre**

```ada
        if  EST_FLOTTANT_MODELE  then CODE_FLOAT_MODEL( 'P' );						-- EPSILON
        else CODE_FLOAT_EPSILON;
        end if;
      end if;

    when  'F' =>
```

**Bloc à remplacer**

```ada
      if  CHN_ATTR( 2 ) = 'I'  then									-- FIRST
```

**Bloc à insérer à la place**

```ada
      if  CHN_ATTR = "FIRST_BIT"  then CODE_BIT_ATTRIBUTE( 'F' );						--| lot 62 : FIRST_BIT (prenait FIRST)
      elsif  CHN_ATTR( 2 ) = 'I'  then									-- FIRST
```

### CODE_ATTRIBUTE : 'LAST_BIT

**Ancre**

```ada
        elsif  FIXE_PLIE  then CODE_FOLDED_ATTRIBUTE;							--| lot 47 : FIXED'LARGE plie par le frontal
        else CODE_FLOAT_LARGE;
        end if;
      elsif  CHN_ATTR( 2 .. 3 ) = "AS"  then
        if  CHN_ATTR'LENGTH = 4  then									-- LAST
	CODE_FIRST_LAST( IS_LAST => TRUE );
```

**Bloc à remplacer**

```ada
        else TROU( "CODE_ATTRIBUTE 'LAST_BIT (rep-clauses)" );						-- LAST_BIT
```

**Bloc à insérer à la place**

```ada
        else CODE_BIT_ATTRIBUTE( 'L' );									--| lot 62 : LAST_BIT
```

### CODE_ATTRIBUTE : 'POSITION

**Ancre**

```ada
        PUSH_INT( 1 );							-- MACHINE_ROUNDS

      else TROU( "CODE_ATTRIBUTE '" & CHN_ATTR );
      end if;

    when  'P' =>
```

**Bloc à remplacer**

```ada
      if  CHN_ATTR'LENGTH = 8  then TROU( "CODE_ATTRIBUTE 'POSITION (rep-clauses)" );	-- POSITION
```

**Bloc à insérer à la place**

```ada
      if  CHN_ATTR'LENGTH = 8  then CODE_BIT_ATTRIBUTE( 'P' );						--| lot 62 : POSITION
```

### CODE_ATTRIBUTE : 'STORAGE_SIZE

**Ancre**

```ada
	    CODE_SMALL;							-- corps generique : via use__info
	  end if;
	end if;
        end;

      elsif  CHN_ATTR( 2 ) = 'T'  then						-- STORAGE_SIZE
```

**Bloc à remplacer**

```ada
        TROU( "CODE_ATTRIBUTE 'STORAGE_SIZE (contexte expression, rien empile)" );				--| vague 5 : n 115 survivant de la vague 1,
												--| pris par le grep de la definition de fini
```

**Bloc à insérer à la place**

```ada
        CODE_STORAGE_SIZE;										--| lot 62
```

