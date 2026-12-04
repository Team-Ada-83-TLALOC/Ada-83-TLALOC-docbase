# Lot 40 — Agrégats tableaux : choix nommés avec `others` (LRM 4.3.2)

Deux fichiers changent, dans l'expanseur : `src/expander/expander-expressions.adb` et
`src/expander/expander-instructions.adb`. Le patch `lot40.patch` s'applique sur l'état du lot 39 (`patch -p1`). Le
runtime ne change pas. Note de conception : `claude/conception_agregats_others.md`. Nouveau témoin : `aggoth1`.

## Ce qui change

1. **Choix nommés avec `others` placés à leur indice.**
   - Le cas visé est un agrégat tableau dont toutes les associations sont nommées et qui a un `others`. Ses choix sont
     alors statiques (LRM 4.3.2(3)) et ses bornes sont celles du contexte.
   - `PLACER_CHOIX` place chaque choix à son indice : `_PTR_ := _BAS_ + (bas − _FST_) × _STR_`. Une borne d'un
     intervalle non nul hors de `_FST_ .. _LST_` lève CONSTRAINT_ERROR.
   - `PLACER_OTHERS` écrit `others` sur les seuls indices qu'aucun choix ne couvre : son expression est évaluée une
     fois par composant couvert (LRM 4.3).
   - Les autres agrégats gardent le remplissage séquentiel, qui est juste pour eux : positionnels, ou nommés sans
     `others` (le frontal range les choix dans l'ordre des indices).
2. **Actuel agrégat qualifié par un sous-type contraint** (`P (A15'(3 => 3, others => 1))`, formel non contraint).
   - Avant, ce cas tombait sur le TROU « agrégat nommé sans choix intervalle (ou others hors contexte contraint) ».
   - Maintenant, le sous-type qualifiant est transmis comme contrainte applicable (LRM 4.3.2).

## Résultats

- Campagne complète : T1m 900 → 902, T2 903 → 905, aucune perte. Les deux gagnés sont c45114b (`others` placé) et
  c47002c (actuel qualifié, qui était un TROU).
- Les 73 témoins passent sur T1 et sur T2, `aggoth1` compris.
- Point fixe T2 = T3 : 8 930 320 octets. La hausse de 48 Ko vient de ce que les agrégats « nommés avec others » des
  sources de TLALOC sont désormais placés par indice.


Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-expressions.adb`

### DECLARE_TEMPORARIES

**Ancre**

```ada
        PUT_LINE( "  VAR _AF_"   & IMAGE( I ) & ", D" );					--| courant, du premier, et drapeau
        PUT_LINE( "  VAR _VU_"   & IMAGE( I ) & ", D" );
        PUT_LINE( "  VAR _HI_"   & IMAGE( I ) & ", D" );
```

**Bloc à insérer après l'ancre**

```ada
        PUT_LINE( "  VAR _BAS_"  & IMAGE( I ) & ", Q" );					--| point 2 : debut du sous-tableau et
        PUT_LINE( "  VAR _IX_"   & IMAGE( I ) & ", D" );					--| indice courant (choix nommes + others)
```

### CODE_ARRAY_AGGREGATE, avant EMIT_COUNT_FOR_CHOICE — nouveaux : BORNE_CHOIX, PLACER_CHOIX, PLACER_OTHERS

**Ancre**

```ada
    end	EMIT_CHECK_LO;
	-------------

```

**Bloc à insérer après l'ancre**

```ada
			-----------
    procedure		BORNE_CHOIX	( CH :TREE;  IS_LAST :BOOLEAN )
    is			-----------
      -- Point 2 : empile la borne basse ou haute d'un choix nomme (valeur ou
      -- intervalle). Avec others, ces choix sont statiques (LRM 4.3.2(3)) :
      -- les evaluer plusieurs fois n'a pas d'effet observable.
      RNG	: TREE;
    begin
      if  CH.TY = DN_CHOICE_RANGE  then
        RNG := D( AS_DISCRETE_RANGE, CH );
        if  RNG.TY = DN_RANGE  then
	if  IS_LAST  then CODE_BOUND( D( AS_EXP2, RNG ) ); else CODE_BOUND( D( AS_EXP1, RNG ) ); end if;
        else
	CODE_DISCRETE_RANGE_BOUND( RNG, IS_LAST );
        end if;
      else
        CODE_EXP( D( AS_EXP, CH ) );
      end if;
    end	BORNE_CHOIX;
	-----------

			-----------
    procedure		PLACER_CHOIX	( CH :TREE;  DEPTH :NATURAL )
    is			-----------
      -- Point 2 (LRM 4.3.2) : un choix nomme d'un agregat avec others est place a
      -- son indice et non a la suite des precedents : _PTR_ := _BAS_ + (bas - _FST_)
      -- * _STR_. Intervalle non nul : ses bornes dans celles de l'agregat, sinon
      -- CONSTRAINT_ERROR (l'ecriture sortirait de l'objet).
      FIN	: constant STRING	:= NEW_LABEL;
    begin
      BORNE_CHOIX( CH, IS_LAST => FALSE );
      BORNE_CHOIX( CH, IS_LAST => TRUE );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT  " & FIN );								-- intervalle nul : rien a placer
      if  CODI.CHECKS_ENABLED  then
        BORNE_CHOIX( CH, IS_LAST => FALSE );
        PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( DEPTH ) );
        PUT_LINE( tab & "CLT" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        BORNE_CHOIX( CH, IS_LAST => TRUE );
        PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( DEPTH ) );
        PUT_LINE( tab & "CGT" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      end if;
      PUT_LINE( tab & "LA  " & LVL_STR & ", " & VAR_NAME( "_BAS", DEPTH ) );
      BORNE_CHOIX( CH, IS_LAST => FALSE );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( DEPTH ) );
      PUT_LINE( tab & "SUB" );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & STR_NAME( DEPTH ) );
      PUT_LINE( tab & "MUL" );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );
      PUT_LINE( FIN & ':' );
    end	PLACER_CHOIX;
	------------

			-----------------
    procedure		PLACER_OTHERS	( AGG, COMP :TREE;  DEPTH :NATURAL )
    is			-----------------
      -- Point 2 (LRM 4.3.2) : others couvre les indices qu'aucun choix nomme ne
      -- couvre ; son expression est evaluee une fois par composant couvert (LRM
      -- 4.3). Boucle sur _IX_ de _FST_ a _LST_ : un indice couvert par un choix
      -- est saute (pointeur avance sans ecriture).
      BOUCLE	: constant STRING	:= NEW_LABEL;
      FIN	: constant STRING	:= NEW_LABEL;
      SAUT	: constant STRING	:= NEW_LABEL;
      SUITE	: constant STRING	:= NEW_LABEL;
      SEQ	: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
      ASSOC	: TREE;
      CS	: SEQ_TYPE;
      C	: TREE;
    begin
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & FST_NAME( DEPTH ) );
      PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_IX", DEPTH ) );
      PUT_LINE( tab & "LA  " & LVL_STR & ", " & VAR_NAME( "_BAS", DEPTH ) );
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );
      PUT_LINE( BOUCLE & ':' );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_IX", DEPTH ) );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & LST_NAME( DEPTH ) );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT  " & FIN );
      while  not IS_EMPTY( SEQ )  loop								-- indice couvert par un choix ?
        POP( SEQ, ASSOC );
        if  ASSOC.TY = DN_NAMED  then
	CS := LIST( D( AS_CHOICE_S, ASSOC ) );
	while  not IS_EMPTY( CS )  loop
	  POP( CS, C );
	  if  C.TY /= DN_CHOICE_OTHERS  then
	    declare
	      HORS	: constant STRING	:= NEW_LABEL;
	    begin
	      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_IX", DEPTH ) );
	      BORNE_CHOIX( C, IS_LAST => FALSE );
	      PUT_LINE( tab & "CLT" );
	      PUT_LINE( tab & "BT  " & HORS );
	      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_IX", DEPTH ) );
	      BORNE_CHOIX( C, IS_LAST => TRUE );
	      PUT_LINE( tab & "CGT" );
	      PUT_LINE( tab & "BF  " & SAUT );							-- dans l'intervalle du choix
	      PUT_LINE( HORS & ':' );
	    end;
	  end if;
	end loop;
        end if;
      end loop;
      EMIT_ONE_COMP( COMP, DEPTH );								-- ecrit, avance, compte
      PUT_LINE( tab & "BRA " & SUITE );
      PUT_LINE( SAUT & ':' );
      EMIT_ADVANCE_PTR( DEPTH );
      PUT_LINE( SUITE & ':' );
      PUT_LINE( tab & "LD  " & LVL_STR & ", " & VAR_NAME( "_IX", DEPTH ) );
      PUT_LINE( tab & "INC" );
      PUT_LINE( tab & "SD  " & LVL_STR & ", " & VAR_NAME( "_IX", DEPTH ) );
      PUT_LINE( tab & "BRA " & BOUCLE );
      PUT_LINE( FIN & ':' );
    end	PLACER_OTHERS;
	-------------

```

### EMIT_AGG_AT_DEPTH (1) : déclaration de PLACEMENT

**Ancre**

```ada
      SEQ : SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
      ASSOC	: TREE;
      PREMIER	: BOOLEAN		:= DEPTH > 1  and then  CODI.CHECKS_ENABLED;		--| lot 36 : sous-agregat
```

**Bloc à insérer après l'ancre**

```ada
      PLACEMENT	: BOOLEAN		:= FALSE;					--| point 2 : choix nommes et others
```

### EMIT_AGG_AT_DEPTH (2) — nouveau : TOUS_NOMMES ; début du remplissage

**Ancre**

```ada
        return  FALSE;
      end	AVEC_OTHERS;
	-----------
```

**Bloc à remplacer**

```ada
    begin
      if  PREMIER  and then  AVEC_OTHERS  then
        PREMIER := FALSE;
      end if;
      -- Consume the incoming data address and keep it in a depth-local
      -- temporary.  This avoids carrying the current pointer on the LLIR
      -- stack while nested dynamic loops are generated.
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );
```

**Bloc à insérer à la place**

```ada
			-----------
      function	TOUS_NOMMES	return BOOLEAN							--| aucune association positionnelle
      is		-----------
        S	: SEQ_TYPE	:= LIST( D( SM_NORMALIZED_COMP_S, AGG ) );
        A	: TREE;
      begin
        while  not IS_EMPTY( S )  loop
	POP( S, A );
	if  A.TY /= DN_NAMED  then
	  return  FALSE;
	end if;
        end loop;
        return  TRUE;
      end	TOUS_NOMMES;
	-----------
    begin
      if  PREMIER  and then  AVEC_OTHERS  then
        PREMIER := FALSE;
      end if;
      PLACEMENT := AVEC_OTHERS  and then  TOUS_NOMMES;
      -- Consume the incoming data address and keep it in a depth-local
      -- temporary.  This avoids carrying the current pointer on the LLIR
      -- stack while nested dynamic loops are generated.
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );
      if  PLACEMENT  then
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );
        PUT_LINE( tab & "SA  " & LVL_STR & ", " & VAR_NAME( "_BAS", DEPTH ) );
      end if;
```

### EMIT_AGG_AT_DEPTH (3) : choix placés, others sur les indices libres

**Ancre**

```ada
	  while not  IS_EMPTY( CHOICES )  loop
	    POP( CHOICES, CH );
	    HAD_CHOICE := TRUE;
```

**Bloc à remplacer**

```ada
	    EMIT_REPEATED_COMP( COMP_EXP, CH, DEPTH,
			    CAPTURE => PREMIER  and then  CH.TY /= DN_CHOICE_OTHERS );
	    PREMIER := FALSE;
	  end loop;

```

**Bloc à insérer à la place**

```ada
	    if  PLACEMENT  and then  CH.TY = DN_CHOICE_OTHERS  then				--| point 2 : indices non couverts
	      PLACER_OTHERS( AGG, COMP_EXP, DEPTH );
	    else
	      if  PLACEMENT  then								--| point 2 : a son indice
	        PLACER_CHOIX( CH, DEPTH );
	      end if;
	      EMIT_REPEATED_COMP( COMP_EXP, CH, DEPTH,
			      CAPTURE => PREMIER  and then  CH.TY /= DN_CHOICE_OTHERS );
	    end if;
	    PREMIER := FALSE;
	  end loop;

```


## `expander-instructions.adb`

### INVERSE_RECURSE_ON_PARAMETERS (1) : actuel agrégat qualifié

**Ancre**

```ada
        elsif  ACT_PRM.TY = DN_AGGREGATE
	 or  ( ACT_PRM.TY = DN_QUALIFIED  and then D( AS_EXP, ACT_PRM).TY = DN_AGGREGATE ) then

```

**Bloc à insérer après l'ancre**

```ada
	declare												--| point 2 : agregat qualifie ?
	  QUALIFIE	:constant BOOLEAN	:= ACT_PRM.TY = DN_QUALIFIED;
	begin
```

### INVERSE_RECURSE_ON_PARAMETERS (2) : contrainte applicable du sous-type qualifiant

**Ancre**

```ada
	  TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, TYPE_SPEC );
	  TYPE_NAME_STR	:constant STRING	:= '_' & PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) );
	begin
```

**Bloc à remplacer**

```ada
	  if  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_ARRAY  then			--| formel tableau NON contraint : bornes
```

**Bloc à insérer à la place**

```ada
	  if  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_ARRAY
	    and then  QUALIFIE  and then  CODI.FULL_TYPE_VIEW( TYPE_SPEC ).TY = DN_CONSTRAINED_ARRAY
	  then												--| point 2 : agregat qualifie par un
	    EXPRESSIONS.CODE_ARRAY_OPERAND( ACT_PRM, ANONYMOUS_STR,					--| sous-type contraint : contrainte
				      CODI.FULL_TYPE_VIEW( TYPE_SPEC ),				--| applicable (others, LRM 4.3.2)
				      CONTRAINTE_APPLICABLE => TRUE );
	  elsif  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_ARRAY  then			--| formel tableau NON contraint : bornes
```

### INVERSE_RECURSE_ON_PARAMETERS (3) : fin du bloc

**Ancre**

```ada
	  PUT_LINE( tab & "LVA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "_disp" );
	  end if;
	end;
```

**Bloc à insérer après l'ancre**

```ada
	end;
```

