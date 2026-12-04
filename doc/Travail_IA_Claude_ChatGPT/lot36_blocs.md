# Lot 36 — Agrégats multidimensionnels : contrôles de LRM 4.3.2 (dette D6, seconde partie)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).

Un fichier : `src/expander/expander-expressions.adb`. Le patch `lot36.patch` s'applique sur l'état du lot 35
(`patch -p1`). Témoin : `agg2d2`. Contrôles faits pendant le **remplissage** (`CODE_ARRAY_AGGREGATE`), donc pour les
opérandes comme pour les affectations et les valeurs initiales, et pour les seuls agrégats **multidimensionnels**
(les agrégats à une dimension, nombreux dans TLALOC, ne changent pas).

1. **Mêmes bornes pour tous les sous-agrégats d'une dimension** (LRM 4.3.2). La borne basse du sous-agrégat courant
   (`_LO_`) est prise là où le remplissage l'évalue déjà (compte du premier choix), sans seconde évaluation. Le premier
   sous-agrégat la pose dans `_AF_`, les suivants y sont comparés : CONSTRAINT_ERROR **avant** le glissement vers la
   cible (`EMIT_CHECK_LO`). Un sous-agrégat avec `others` prend les bornes du contexte : pas de contrôle. Un
   sous-agrégat positionnel sans contrainte applicable (opérande) a pour borne basse `S'FIRST` (`POSITIONNEL_SFIRST`),
   comparée de même aux autres.
2. **Nombre de composants** : chaque sous-agrégat de profondeur ≥ 2 en écrit exactement `_LEN_` ; un sous-agrégat
   chaîne a la longueur de la dimension. Seulement quand les longueurs sont sûres (`LONGUEURS_SURES` : bloc info
   anonyme du lot 35 ou type contraint).
3. **Bornes dans le sous-type d'indice** pour un intervalle **non nul** (`EMIT_CHECK_INDICE`) : chaque choix
   intervalle ou valeur, évalué une fois dans `_LO_` / `_HI_` ; dans l'opérande, `S'FIRST + N − 1 <= S'LAST` pour un
   positionnel. `IDX_BASE` : sous-types d'indice du type tableau lui-même (pas d'un composant tableau d'un tableau de
   tableaux).
4. **Évaluations** : les bornes du premier sous-agrégat, évaluées par `OPERANDE_MULTIDIM` pour le bloc info, ne
   sont plus réévaluées au remplissage (`CHOIX_EVALUE` : le remplissage relit `_FST_K` / `_LST_K` pour ce choix-là).
   Quand un choix extérieur est **nul**, les bornes des choix du sous-agrégat sont évaluées une fois quand même
   (`EVALUER_CHOIX`), puisqu'elles donnent les bornes de la dimension suivante.

**Hors lot** (défauts préexistants relevés) :
- `(F .. G => (H .. I => J))` en affectation non nulle : les bornes `H .. I` sont évaluées pour chaque composant,
  le test les veut une fois (c43207c, cas C2) ;
- remplissage **séquentiel** : avec `others`, un choix nommé est écrit à la première place libre et non à son indice
  (`(3 => 5, others => 0)` sur `2 .. 3` donne `(5, 0)`) ; à corriger en plaçant les choix par valeur ;
- tableau de tableaux : pas de glissement pour un composant (c43213a) ; borne basse d'un sous-agrégat chaîne
  (c43214b).

**Résultats.** T1m 807 → 812, T2 810 → 815 : mêmes 5 gagnés (c43207a, c43207b, c43211a, c43212a, c43212c), 0 perdu des deux côtés ; TROU 88 → 88. Point fixe T2 = T3 (8 796 584 octets, +84 Ko). Tous les témoins passent avec T1 et avec T2, plus `agg2d2`.



## `expander-expressions.adb`

### Déclarations du corps d'EXPRESSIONS : INFO_AGG_CTX, CHOIX_EVALUE

**Ancre**

```ada
	-- CODE_ARRAY_AGGREGATE.
  INFO_AGG_VAR	: STRING( 1 .. 64 );
  INFO_AGG_LEN	: NATURAL		:= 0;
```

**Bloc à insérer après l'ancre**

```ada
  INFO_AGG_CTX	: BOOLEAN		:= FALSE;					--| lot 36 : contrainte applicable
  CHOIX_EVALUE	: array( 1 .. 8 ) of TREE	:= ( others => TREE_VOID );			--| lot 36 : choix intervalle deja
												--| evalue pour les bornes (dimension K)
```

### CODE_ARRAY_AGGREGATE_OPERAND, OPERANDE_MULTIDIM — nouveau : UN_CHOIX_INTERVALLE

**Ancre**

```ada
	      end	INDICE_FIRST;
		------------

```

**Bloc à insérer après l'ancre**

```ada
			-------------------
	      function	UN_CHOIX_INTERVALLE	( S, R :TREE )	return TREE
	      is		-------------------
	        -- Lot 36 : le choix intervalle unique de S, si son intervalle EST R
	        -- (meme noeud : memes expressions, deja evaluees) ; sinon TREE_VOID.
	        SEQ	: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, S ) );
	        ASSOC	: TREE;
	        CHOICES	: SEQ_TYPE;
	        CH	: TREE;
	      begin
	        while  not IS_EMPTY( SEQ )  loop
		POP( SEQ, ASSOC );
		if  ASSOC.TY = DN_NAMED  then
		  CHOICES := LIST( D( AS_CHOICE_S, ASSOC ) );
		  while  not IS_EMPTY( CHOICES )  loop
		    POP( CHOICES, CH );
		    if  CH.TY = DN_CHOICE_RANGE  and then  D( AS_DISCRETE_RANGE, CH ) = R  then
		      return  CH;
		    end if;
		  end loop;
		end if;
	        end loop;
	        return  TREE_VOID;
	      end	UN_CHOIX_INTERVALLE;
		-------------------

```

### OPERANDE_MULTIDIM, BORNES_DIM : positionnel, S'FIRST + N − 1 <= S'LAST ; intervalle du frontal enregistré

**Ancre**

```ada
		PUT_LINE( tab & "LI" & tab & IMAGE( NB_POS - 1 ) );
		PUT_LINE( tab & "ADD" );
		PUT_LINE( tab & "SD  " & LVL & ", " & LST_V );
```

**Bloc à remplacer**

```ada

	        elsif  R /= TREE_VOID  then							--| intervalle calcule par le frontal
		CODE_DISCRETE_RANGE_BOUND( R, IS_LAST => FALSE );
		PUT_LINE( tab & "SD  " & LVL & ", " & FST_V );
		CODE_DISCRETE_RANGE_BOUND( R, IS_LAST => TRUE );
		PUT_LINE( tab & "SD  " & LVL & ", " & LST_V );
```

**Bloc à insérer à la place**

```ada
		if  CODI.CHECKS_ENABLED  then							--| lot 36 : S'FIRST + N - 1 <= S'LAST
		  declare
		    IDX_TYPE	: TREE		:= IDX_NODE;
		    IDX_RANGE	: TREE;
		  begin
		    if  IDX_TYPE.TY = DN_INDEX  then
		      IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
		    end if;
		    IDX_RANGE := D( SM_RANGE, IDX_TYPE );
		    PUT_LINE( tab & "LD  " & LVL & ", " & LST_V );
		    if  IDX_RANGE.TY = DN_RANGE
		      and then  ( D( AS_EXP2, IDX_RANGE ).TY = DN_ENUMERATION_ID
				or else  D( AS_EXP2, IDX_RANGE ).TY = DN_CHARACTER_ID )
		    then
		      PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_REP, D( AS_EXP2, IDX_RANGE ) ) ) );
		    else
		      CODE_DISCRETE_RANGE_BOUND( IDX_RANGE, IS_LAST => TRUE );
		    end if;
		    PUT_LINE( tab & "CGT" );
		    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
		  end;
		end if;

	        elsif  R /= TREE_VOID  then							--| intervalle calcule par le frontal
		CODE_DISCRETE_RANGE_BOUND( R, IS_LAST => FALSE );
		PUT_LINE( tab & "SD  " & LVL & ", " & FST_V );
		CODE_DISCRETE_RANGE_BOUND( R, IS_LAST => TRUE );
		PUT_LINE( tab & "SD  " & LVL & ", " & LST_V );
		if  NB_NOM = 1  then
		  CHOIX_EVALUE( K ) := UN_CHOIX_INTERVALLE( S, R );
		end if;
```

### OPERANDE_MULTIDIM, BORNES_DIM : choix intervalle unique enregistré

**Ancre**

```ada
		      MIN_MAX( EST_MAX => FALSE );
		      CODE_DISCRETE_RANGE_BOUND( D( AS_DISCRETE_RANGE, CH ), IS_LAST => TRUE );
		      MIN_MAX( EST_MAX => TRUE );
```

**Bloc à insérer après l'ancre**

```ada
		      if  NB_NOM = 1  then							--| lot 36 : le remplissage relira
		        CHOIX_EVALUE( K ) := CH;							--| les bornes, sans reevaluer
		      end if;
```

### OPERANDE_MULTIDIM : CHOIX_EVALUE remis à zéro avant les bornes

**Ancre**

```ada
	      end loop;
	      PUT_LINE( "end namespace" );

```

**Bloc à insérer après l'ancre**

```ada
	      CHOIX_EVALUE := ( others => TREE_VOID );
```

### OPERANDE_MULTIDIM : INFO_AGG_CTX posé, CHOIX_EVALUE remis à zéro après le remplissage

**Ancre**

```ada

	      INFO_AGG_VAR( 1 .. INFO'LENGTH ) := INFO;						--| remplissage : bornes du bloc info
	      INFO_AGG_LEN := INFO'LENGTH;
```

**Bloc à remplacer**

```ada
	      PUT_LINE( tab & "LA  " & LVL & ", " & ANON & "_disp" );
	      CODE_AGGREGATE( AGG, AGG_TYPE );
	      INFO_AGG_LEN := 0;
```

**Bloc à insérer à la place**

```ada
	      INFO_AGG_CTX := CONTRAINTE_APPLICABLE  and then  CTX_TYPE.TY = DN_CONSTRAINED_ARRAY;
	      PUT_LINE( tab & "LA  " & LVL & ", " & ANON & "_disp" );
	      CODE_AGGREGATE( AGG, AGG_TYPE );
	      INFO_AGG_LEN := 0;
	      CHOIX_EVALUE := ( others => TREE_VOID );
```

### CODE_ARRAY_AGGREGATE : tables IDX_BASE, NB_MULTI

**Ancre**

```ada

    DIM_TBL	: array( 1 .. MAX_DIMS ) of DIM_INFO;
    NB_DIMS	: NATURAL := 0;
```

**Bloc à insérer après l'ancre**

```ada
    IDX_BASE	: array( 1 .. MAX_DIMS ) of TREE;						--| lot 36 : sous-types d'indice du
    NB_MULTI	: NATURAL := 0;									--| type tableau (premier niveau)
```

### CODE_ARRAY_AGGREGATE : constantes LONGUEURS_SURES, POSITIONNEL_SFIRST

**Ancre**

```ada
    ANON  : constant STRING	:= ANONYMOUS_NAME_AT( AGGREGATE ) & "_aga";
    DESC_LOC	: constant STRING	:= DESC_AGG_VAR( 1 .. DESC_AGG_LEN );			--| contexte consomme ci-dessous
    INFO_LOC	: constant STRING	:= INFO_AGG_VAR( 1 .. INFO_AGG_LEN );			--| lot 35 : idem, toutes dimensions
```

**Bloc à insérer après l'ancre**

```ada
    LONGUEURS_SURES : constant BOOLEAN	:= INFO_AGG_LEN > 0  or else  TYPE_SPEC.TY = DN_CONSTRAINED_ARRAY;	--| lot 36 : _LEN_ fiables
    POSITIONNEL_SFIRST : constant BOOLEAN := INFO_AGG_LEN > 0  and then  not INFO_AGG_CTX;	--| lot 36 : positionnel a S'FIRST
```

### CODE_ARRAY_AGGREGATE, DECLARE_TEMPORARIES : cellules _LO_, _AF_, _VU_, _HI_

**Ancre**

```ada
        PUT_LINE( "  VAR _PTR_"  & IMAGE( I ) & ", Q" );
        PUT_LINE( "  VAR _CNT_"  & IMAGE( I ) & ", D" );
        PUT_LINE( "  VAR _EMIS_" & IMAGE( I ) & ", D" );
```

**Bloc à insérer après l'ancre**

```ada
        PUT_LINE( "  VAR _LO_"   & IMAGE( I ) & ", D" );					--| lot 36 : borne basse du sous-agregat
        PUT_LINE( "  VAR _AF_"   & IMAGE( I ) & ", D" );					--| courant, du premier, et drapeau
        PUT_LINE( "  VAR _VU_"   & IMAGE( I ) & ", D" );
        PUT_LINE( "  VAR _HI_"   & IMAGE( I ) & ", D" );
```

### CODE_ARRAY_AGGREGATE, COMPUTE_DYNAMIC_DIMS : _VU_ à zéro

**Ancre**

```ada
        PUT_LINE( tab & "SD  " & LVL_STR & ", " & STR_NAME( K ) );
      end loop;

```

**Bloc à insérer après l'ancre**

```ada
      for  K  in  2 .. NB_DIMS  loop							--| lot 36 : aucun sous-agregat vu
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_VU", K ) );
      end loop;

```

### CODE_ARRAY_AGGREGATE, EMIT_ONE_COMP : longueur d'un sous-agrégat chaîne

**Ancre**

```ada
			--| dimensions restantes deja posee par COMPUTE_DYNAMIC_DIMS
			--| (garde record symbolique comprise) ; source = @data par la
			--| regle unique n 112.
```

**Bloc à insérer après l'ancre**

```ada
	if  COMP.TY = DN_STRING_LITERAL  and then  DEPTH + 1 = NB_DIMS				--| lot 36 : sous-agregat chaine de
	  and then  CODI.CHECKS_ENABLED  and then  LONGUEURS_SURES				--| la longueur de la dimension
	then
	  declare
	    CHN	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP ) );
	    I	: INTEGER		:= CHN'FIRST + 1;
	    N	: NATURAL		:= 0;
	  begin
	    while  I <= CHN'LAST - 1  loop
	      N := N + 1;
	      if  CHN( I ) = '"'  then
	        I := I + 1;
	      end if;
	      I := I + 1;
	    end loop;
	    PUT_LINE( tab & "LI" & tab & IMAGE( N ) );
	    PUT_LINE( tab & "LD  " & LVL_STR & ", " & LEN_NAME( DEPTH + 1 ) );
	    PUT_LINE( tab & "CNE" );
	    PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  end;
	end if;
```

### CODE_ARRAY_AGGREGATE — nouveaux : BORNE_INDICE, EMIT_CHECK_INDICE, EMIT_CHECK_LO ; EMIT_COUNT_FOR_CHOICE (paramètre CAPTURE, bornes relues ou rangées et contrôlées)

**Ancre**

```ada
    end	EMIT_ONE_COMP;
	-------------

```

**Bloc à remplacer**

```ada
			---------------------
    procedure		EMIT_COUNT_FOR_CHOICE	( CH :TREE; DEPTH :NATURAL )
    is			---------------------
      RNG : TREE;
    begin
      if  CH.TY = DN_CHOICE_RANGE  then
        RNG := D( AS_DISCRETE_RANGE, CH );
        if  RNG.TY = DN_RANGE  then
	CODE_BOUND( D( AS_EXP2, RNG ) );
	CODE_BOUND( D( AS_EXP1, RNG ) );
        else											--| X'RANGE, marque de sous-type
	CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
	CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
        end if;
```

**Bloc à insérer à la place**

```ada
			-----------
    procedure		BORNE_INDICE	( K :NATURAL;  IS_LAST :BOOLEAN )
    is			-----------
      -- Lot 36 : empile S'FIRST ou S'LAST, S sous-type d'indice K du type de base.
      IDX_TYPE	: TREE		:= IDX_BASE( K );
      IDX_RANGE	: TREE;
      B		: TREE;
    begin
      if  IDX_TYPE.TY = DN_INDEX  then
        IDX_TYPE := D( SM_TYPE_SPEC, IDX_TYPE );
      end if;
      IDX_RANGE := D( SM_RANGE, IDX_TYPE );
      if  IDX_RANGE.TY = DN_RANGE  then
        if  IS_LAST  then  B := D( AS_EXP2, IDX_RANGE );  else  B := D( AS_EXP1, IDX_RANGE );  end if;
        if  B.TY = DN_ENUMERATION_ID  or else  B.TY = DN_CHARACTER_ID  then
	PUT_LINE( tab & "LI" & tab & IMAGE( DI( SM_REP, B ) ) );
        else
	CODE_EXP( B );
        end if;
      else
        CODE_DISCRETE_RANGE_BOUND( IDX_RANGE, IS_LAST );
      end if;
    end	BORNE_INDICE;
	------------

			----------------
    procedure		EMIT_CHECK_INDICE	( DEPTH :NATURAL )
    is			----------------
      -- Lot 36 (LRM 4.3.2) : intervalle NON NUL _LO_ .. _HI_ d'un choix -> ses bornes
      -- appartiennent au sous-type d'indice, sinon CONSTRAINT_ERROR.
      FIN	: constant STRING	:= NEW_LABEL;
    begin
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_HI", DEPTH ) );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT  " & FIN );								-- intervalle nul
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
      BORNE_INDICE( DEPTH, IS_LAST => FALSE );
      PUT_LINE( tab & "CLT" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_HI", DEPTH ) );
      BORNE_INDICE( DEPTH, IS_LAST => TRUE );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( FIN & ':' );
    end	EMIT_CHECK_INDICE;
	-----------------

			--------------
    procedure		EMIT_CHECK_LO	( DEPTH :NATURAL )
    is			--------------
      -- Lot 36 (LRM 4.3.2) : tous les sous-agregats d'une meme dimension ont les
      -- MEMES bornes.  _LO_ : borne basse du sous-agregat courant, deja evaluee
      -- (pas de seconde evaluation) ; le premier la pose dans _AF_, les suivants
      -- y sont compares (CONSTRAINT_ERROR, avant le glissement vers la cible).
      PREM	: constant STRING	:= NEW_LABEL;
      FIN	: constant STRING	:= NEW_LABEL;
    begin
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_VU", DEPTH ) );
      PUT_LINE( tab & "BF  " & PREM );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_AF", DEPTH ) );
      PUT_LINE( tab & "CNE" );
      PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      PUT_LINE( tab & "BRA " & FIN );
      PUT_LINE( PREM & ':' );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
      PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_AF", DEPTH ) );
      PUT_LINE( tab & "LI" & tab & "1" );
      PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_VU", DEPTH ) );
      PUT_LINE( FIN & ':' );
    end	EMIT_CHECK_LO;
	-------------

			---------------------
    procedure		EMIT_COUNT_FOR_CHOICE	( CH :TREE; DEPTH :NATURAL; CAPTURE :BOOLEAN := FALSE )
    is			---------------------
      RNG : TREE;
    begin
      if  CH.TY = DN_CHOICE_RANGE  then
        RNG := D( AS_DISCRETE_RANGE, CH );
        if  INFO_LOC'LENGTH > 0  and then  DEPTH <= 8  and then  CHOIX_EVALUE( DEPTH ) = CH  then	--| lot 36 : deja evalue pour les
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._LST_" & IMAGE( DEPTH ) );	--| bornes de l'operande (LRM 4.3.2 :
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & INFO_LOC & "._FST_" & IMAGE( DEPTH ) );	--| une seule evaluation)
        elsif  RNG.TY = DN_RANGE  then
	CODE_BOUND( D( AS_EXP2, RNG ) );
	CODE_BOUND( D( AS_EXP1, RNG ) );
        else											--| X'RANGE, marque de sous-type
	CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => TRUE );
	CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST => FALSE );
        end if;
        if  CODI.CHECKS_ENABLED  and then  NB_MULTI > 1  and then  DEPTH <= NB_MULTI  then	--| lot 36 : bornes dans le sous-type
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );		--| d'indice (evaluees une fois)
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_HI", DEPTH ) );
	EMIT_CHECK_INDICE( DEPTH );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_HI", DEPTH ) );
	PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
        elsif  CAPTURE  then								--| lot 36 : borne basse gardee
	PUT_LINE( tab & "DUP" );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
        end if;
```

### EMIT_COUNT_FOR_CHOICE (choix valeur) ; EMIT_REPEATED_COMP — nouveau : EVALUER_CHOIX ; paramètre CAPTURE

**Ancre**

```ada

      else
        -- Single discrete choice.
```

**Bloc à remplacer**

```ada
        PUT_LINE( tab & "LI" & tab & "1" );
      end if;
    end	EMIT_COUNT_FOR_CHOICE;
	---------------------

			------------------
    procedure		EMIT_REPEATED_COMP  ( COMP :TREE; CH :TREE; DEPTH :NATURAL )
    is			------------------
      LBL_LOOP	: constant STRING	:= NEW_LABEL;
      LBL_END	: constant STRING	:= NEW_LABEL;
    begin
      EMIT_COUNT_FOR_CHOICE( CH, DEPTH );
      PUT_LINE( tab & "SD  " & LVL_STR & ", " & CNT_NAME( DEPTH ) );

      PUT_LINE( tab & "LD  " & LVL_STR & ", " & CNT_NAME( DEPTH ) );
      PUT_LINE( tab & "LI" & tab & "0" );
      PUT_LINE( tab & "CLE" );
      PUT_LINE( tab & "BT  " & LBL_END );
```

**Bloc à insérer à la place**

```ada
        if  CAPTURE												--| lot 36 : valeur evaluee une fois :
	or else  ( CODI.CHECKS_ENABLED  and then  NB_MULTI > 1  and then  DEPTH <= NB_MULTI )	--| borne du premier choix, et
        then													--| appartenance au sous-type d'indice
	CODE_EXP( D( AS_EXP, CH ) );
	PUT_LINE( tab & "DUP" );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );
	PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_HI", DEPTH ) );
	if  CODI.CHECKS_ENABLED  and then  NB_MULTI > 1  and then  DEPTH <= NB_MULTI  then
	  EMIT_CHECK_INDICE( DEPTH );
	end if;
        end if;
        PUT_LINE( tab & "LI" & tab & "1" );
      end if;
    end	EMIT_COUNT_FOR_CHOICE;
	---------------------

			------------------
    procedure		EMIT_REPEATED_COMP  ( COMP :TREE; CH :TREE; DEPTH :NATURAL; CAPTURE :BOOLEAN := FALSE )
    is			------------------
      LBL_LOOP	: constant STRING	:= NEW_LABEL;
      LBL_END	: constant STRING	:= NEW_LABEL;
      LBL_NUL	: constant STRING	:= NEW_LABEL;
      SOUS_NUL	: constant BOOLEAN	:= COMP.TY = DN_AGGREGATE  and then  NB_MULTI > 1		--| lot 36 (LRM 4.3.2) : choix nul ->
					   and then  DEPTH < NB_MULTI;					--| bornes du sous-agregat evaluees

			-------------
      procedure	EVALUER_CHOIX	( AGG :TREE )							--| bornes des choix intervalles du
      is		-------------							--| sous-agregat, evaluees et jetees
        SEQ	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
        ASSOC	: TREE;
        CS	: SEQ_TYPE;
        C	: TREE;
      begin
        while  not IS_EMPTY( SEQ )  loop
	POP( SEQ, ASSOC );
	if  ASSOC.TY = DN_NAMED  then
	  CS := LIST( D( AS_CHOICE_S, ASSOC ) );
	  while  not IS_EMPTY( CS )  loop
	    POP( CS, C );
	    if  C.TY = DN_CHOICE_RANGE  then
	      CODE_DISCRETE_RANGE_BOUND( D( AS_DISCRETE_RANGE, C ), IS_LAST => FALSE );
	      PUT_LINE( tab & "DROP" );
	      CODE_DISCRETE_RANGE_BOUND( D( AS_DISCRETE_RANGE, C ), IS_LAST => TRUE );
	      PUT_LINE( tab & "DROP" );
	    end if;
	  end loop;
	end if;
        end loop;
      end	EVALUER_CHOIX;
	-------------
    begin
      EMIT_COUNT_FOR_CHOICE( CH, DEPTH, CAPTURE );
      PUT_LINE( tab & "SD  " & LVL_STR & ", " & CNT_NAME( DEPTH ) );
      if  CAPTURE  then
        EMIT_CHECK_LO( DEPTH );
      end if;

      PUT_LINE( tab & "LD  " & LVL_STR & ", " & CNT_NAME( DEPTH ) );
      PUT_LINE( tab & "LI" & tab & "0" );
      PUT_LINE( tab & "CLE" );
      if  SOUS_NUL  then
        PUT_LINE( tab & "BT  " & LBL_NUL );
      else
        PUT_LINE( tab & "BT  " & LBL_END );
      end if;
```

### EMIT_REPEATED_COMP : choix nul, bornes du sous-agrégat évaluées

**Ancre**

```ada
      PUT_LINE( tab & "LI" & tab & "0" );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT  " & LBL_LOOP );
```

**Bloc à insérer après l'ancre**

```ada
      if  SOUS_NUL  then
        PUT_LINE( tab & "BRA " & LBL_END );
        PUT_LINE( LBL_NUL & ':' );
        EVALUER_CHOIX( COMP );
      end if;
```

### EMIT_AGG_AT_DEPTH — nouveau : AVEC_OTHERS ; variable PREMIER

**Ancre**

```ada
    is			-----------------
      SEQ : SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
      ASSOC	: TREE;
```

**Bloc à remplacer**

```ada
    begin
```

**Bloc à insérer à la place**

```ada
      PREMIER	: BOOLEAN		:= DEPTH > 1  and then  CODI.CHECKS_ENABLED;		--| lot 36 : sous-agregat

			-----------
      function	AVEC_OTHERS	return BOOLEAN							--| lot 36 : others -> bornes du
      is		-----------							--| contexte, pas de controle
        S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
        A	: TREE;
        CS	: SEQ_TYPE;
        C	: TREE;
      begin
        while  not IS_EMPTY( S )  loop
	POP( S, A );
	if  A.TY = DN_NAMED  then
	  CS := LIST( D( AS_CHOICE_S, A ) );
	  while  not IS_EMPTY( CS )  loop
	    POP( CS, C );
	    if  C.TY = DN_CHOICE_OTHERS  then
	      return  TRUE;
	    end if;
	  end loop;
	end if;
        end loop;
        return  FALSE;
      end	AVEC_OTHERS;
	-----------
    begin
      if  PREMIER  and then  AVEC_OTHERS  then
        PREMIER := FALSE;
      end if;
```

### EMIT_AGG_AT_DEPTH : capture au premier choix

**Ancre**

```ada
	  while not  IS_EMPTY( CHOICES )  loop
	    POP( CHOICES, CH );
	    HAD_CHOICE := TRUE;
```

**Bloc à remplacer**

```ada
	    EMIT_REPEATED_COMP( COMP_EXP, CH, DEPTH );
```

**Bloc à insérer à la place**

```ada
	    EMIT_REPEATED_COMP( COMP_EXP, CH, DEPTH,
			    CAPTURE => PREMIER  and then  CH.TY /= DN_CHOICE_OTHERS );
	    PREMIER := FALSE;
```

### EMIT_AGG_AT_DEPTH : sous-agrégat positionnel à S'FIRST ; nombre de composants

**Ancre**

```ada
	end;

        else
```

**Bloc à remplacer**

```ada
	EMIT_ONE_COMP( ASSOC, DEPTH );
        end if;
      end loop;

```

**Bloc à insérer à la place**

```ada
	if  PREMIER  and then  POSITIONNEL_SFIRST  and then  DEPTH <= NB_MULTI  then		--| lot 36 : sous-agregat positionnel
	  BORNE_INDICE( DEPTH, IS_LAST => FALSE );						--| sans contrainte applicable : borne
	  PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_LO", DEPTH ) );			--| basse S'FIRST, comparee aux autres
	  EMIT_CHECK_LO( DEPTH );
	end if;
	EMIT_ONE_COMP( ASSOC, DEPTH );
	PREMIER := FALSE;
        end if;
      end loop;

      if  DEPTH > 1  and then  CODI.CHECKS_ENABLED  and then  LONGUEURS_SURES  then		--| lot 36 (LRM 4.3.2, 5.2.1) :
        PUT_LINE( tab & "LD  " & LVL_STR & ", " & EMIS_NAME( DEPTH ) );			--| autant de composants que la
        PUT_LINE( tab & "LD  " & LVL_STR & ", " & LEN_NAME( DEPTH ) );				--| dimension
        PUT_LINE( tab & "CNE" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      end if;

```

### CODE_ARRAY_AGGREGATE, corps : sous-types d'indice du type tableau

**Ancre**

```ada
    end if;

    COLLECT_DIMENSIONS( AGGREGATE, TYPE_SPEC );
```

**Bloc à insérer après l'ancre**

```ada
    declare											--| lot 36 : sous-types d'indice du
      IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) ) );	--| type tableau lui-meme (pas
      IDX	: TREE;										--| d'un composant tableau)
    begin
      while  not IS_EMPTY( IDX_S )  and then  NB_MULTI < MAX_DIMS  loop
        POP( IDX_S, IDX );
        NB_MULTI := NB_MULTI + 1;
        IDX_BASE( NB_MULTI ) := IDX;
      end loop;
    end;
```

