# Lot 52 — dette D6 : littéral chaîne actuel d'un formel contraint, sous-agrégat d'un tableau de tableaux

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-expressions.adb`

### EMIT_ONE_COMP (CODE_ARRAY_AGGREGATE) — nouvelle procédure locale CONTROLE_SOUS_AGREGAT, et ses deux appels

**Ancre**

```ada
			-------------
    procedure		EMIT_ONE_COMP	( COMP :TREE; DEPTH :NATURAL )
    is			-------------
```

**Bloc à remplacer**

```ada
    begin
      if  COMP.TY = DN_AGGREGATE  then
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );

        if  DEPTH < NB_DIMS  then
	EMIT_AGG_AT_DEPTH( COMP, DEPTH + 1 );
        else
	CODE_AGGREGATE( COMP, COMP_TYPE );
        end if;

```

**Bloc à insérer à la place**

```ada

		----------------------
      procedure	CONTROLE_SOUS_AGREGAT	( C_TYPE :TREE )
      is		----------------------
	--| Lot 52 (LRM 4.3, 4.3.2) : agregat composant d'un tableau de tableaux dont le
	--| sous-type composant est CONTRAINT (une dimension, bornes statiques) : pas de
	--| glissement pour une expression de composant -- ses bornes (choix nommes sans
	--| others : min .. max ; positionnel : nombre de composants) doivent etre celles
	--| du sous-type, sinon CONSTRAINT_ERROR (c43213a).  Tout statique, sinon rien.
	CT	: TREE		:= FULL_TYPE_VIEW( C_TYPE );
	IDX_S	: SEQ_TYPE;
	IDX	: TREE;
	RNG	: TREE;
	SEQ	: SEQ_TYPE		:= LIST( D( SM_NORMALIZED_COMP_S, COMP ) );
	ASSOC	: TREE;
	CS	: SEQ_TYPE;
	CH	: TREE;
	FST, LST	: INTEGER		:= 0;
	MIN, MAX	: INTEGER		:= 0;
	CLO, CHI	: INTEGER;
	OK	: BOOLEAN;
	NB_POS	: NATURAL		:= 0;
	NB_NOM	: NATURAL		:= 0;

	procedure	VALEUR	( E :TREE;  V :out INTEGER;  LU :out BOOLEAN )
	is
	  SV	: TREE;
	begin
	  V := 0;  LU := FALSE;
	  if  E = TREE_VOID  or else  E = TREE_NIL  or else  E.TY = DN_USED_NAME_ID  or else  E.TY = DN_USED_OP  then
	    return;
	  end if;
	  SV := D( SM_VALUE, E );
	  if  SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL  then
	    V := DI( SM_VALUE, E );  LU := TRUE;
	  end if;
	end	VALEUR;
      begin
	if  CT.TY /= DN_CONSTRAINED_ARRAY  or else  not CODI.CHECKS_ENABLED  then
	  return;
	end if;
	IDX_S := LIST( D( SM_INDEX_SUBTYPE_S, CT ) );
	if  IS_EMPTY( IDX_S )  then
	  return;
	end if;
	POP( IDX_S, IDX );
	if  not IS_EMPTY( IDX_S )  then
	  return;										-- une dimension seulement
	end if;
	RNG := D( SM_RANGE, FULL_TYPE_VIEW( IDX ) );
	if  RNG = TREE_VOID  or else  RNG = TREE_NIL  or else  RNG.TY /= DN_RANGE  then
	  return;
	end if;
	VALEUR( D( AS_EXP1, RNG ), FST, OK );
	if  not OK  then  return;  end if;
	VALEUR( D( AS_EXP2, RNG ), LST, OK );
	if  not OK  or else  LST < FST  then  return;  end if;
	while  not IS_EMPTY( SEQ )  loop
	  POP( SEQ, ASSOC );
	  if  ASSOC.TY = DN_NAMED  then
	    CS := LIST( D( AS_CHOICE_S, ASSOC ) );
	    while  not IS_EMPTY( CS )  loop
	      POP( CS, CH );
	      if  CH.TY = DN_CHOICE_OTHERS  then
	        return;									-- bornes du sous-type
	      end if;
	      BORNES_CHOIX( CH, CLO, CHI, OK );
	      if  not OK  or else  CHI < CLO  then
	        return;
	      end if;
	      if  NB_NOM = 0  or else  CLO < MIN  then  MIN := CLO;  end if;
	      if  NB_NOM = 0  or else  CHI > MAX  then  MAX := CHI;  end if;
	      NB_NOM := NB_NOM + 1;
	    end loop;
	  else
	    NB_POS := NB_POS + 1;
	  end if;
	end loop;
	if  ( NB_NOM > 0  and then  NB_POS = 0  and then  ( MIN /= FST  or else  MAX /= LST ) )
	  or else  ( NB_POS > 0  and then  NB_NOM = 0  and then  NB_POS /= LST - FST + 1 )
	then
	  PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );					-- bornes /= celles du sous-type
	end if;
      end	CONTROLE_SOUS_AGREGAT;
	---------------------

    begin
      if  COMP.TY = DN_AGGREGATE  then
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & PTR_NAME( DEPTH ) );

        if  DEPTH < NB_DIMS  then
	if  DEPTH = NB_MULTI  then								--| lot 52 : dimension suivante = celle
	  CONTROLE_SOUS_AGREGAT( D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ) ) );	--| du composant (tableau de tableaux)
	end if;
	EMIT_AGG_AT_DEPTH( COMP, DEPTH + 1 );
        else
	CONTROLE_SOUS_AGREGAT( COMP_TYPE );							--| lot 52
	CODE_AGGREGATE( COMP, COMP_TYPE );
        end if;

```


## `expander-instructions.adb`

### INVERSE_RECURSE_ON_PARAMETERS — actuel littéral chaîne

**Ancre**

```ada
	begin
	  EXPRESSIONS.CODE_STRING_LITERAL( ACT_PRM, NOM_ANONYME );
	  PUT_LINE( tab & "LCA" & tab & NOM_ANONYME & ".data_ptr" );					-- LOAD CONSTANT ADDRESS
```

**Bloc à insérer après l'ancre**

```ada
	  if  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM_PRM_ID ) ).TY = DN_CONSTRAINED_ARRAY  then		--| lot 52 (LRM 6.4.1) : formel de
	    EXPRESSIONS.CONTROLE_CONVERSION_TABLEAU( ACT_PRM, D( SM_OBJ_TYPE, FRM_PRM_ID ),		--| sous-type contraint -- valeur
						     D( SM_OBJ_TYPE, FRM_PRM_ID ),			--| convertie : longueur, bornes du
						     DOUBLET_GARANTI => TRUE );			--| formel (glissement, c43214b)
	  end if;
```

