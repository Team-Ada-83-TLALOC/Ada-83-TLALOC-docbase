# Lot 97 : série B -- conformité (LRM 6.3.1), renommages (8.5), modes des sous-programmes renommés et formels (12.3.6), sous-composants dépendant d'un discriminant (8.5, 12.3.1), choix d'agrégat (4.3.2), types incomplets (3.8.1)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `idl-err_phase.adb`

### ERR_PHASE -- colonne de caret bornée (b22001a)

**Ancre**

```ada
      end loop;

      while not IS_EMPTY( ERRORLIST ) loop
        declare
	ERROR	: TREE;
	COL	: INTEGER;
```

**Bloc à remplacer**

```ada
        begin
	POP( ERRORLIST, ERROR );
	COL := INTEGER( GET_SOURCE_COL( D( XD_SRCPOS, ERROR ) ) );
	for  N in 1 .. NB_PREFIX_CHARS+COL-1 loop PUT( ' ' );  end loop;
```

**Bloc à insérer à la place**

```ada
	LARGEUR	: INTEGER;
        begin
	POP( ERRORLIST, ERROR );
	COL := INTEGER( GET_SOURCE_COL( D( XD_SRCPOS, ERROR ) ) );
	LARGEUR := NB_PREFIX_CHARS + COL - 1;
	if  LARGEUR > 300  then									--| LOT 97 : COLONNE ABERRANTE (LIGNE DE
	  LARGEUR := 300;										--| PLUS DE 256 CARACTERES) : DES MILLIONS
	end if;											--| DE BLANCS (b22001a, 60 S)
	for  N in 1 .. LARGEUR loop PUT( ' ' );  end loop;
```


## `idl-sem_phase-aggreso.adb`

### CONTROLER_CHOIX (nouveau, avant RESOLVE_ARRAY_SUBAGGREGATE) -- choix statiques (LRM 4.3.2)

**Ancre**

```ada
      end case;
    end loop;
    return False;
  end VALUE_IS_IN_CHOICE_S;
--|-------------------------------------------------------------------------------------------------
      --|
```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 97 : CHOIX STATIQUES D'UN AGREGAT TABLEAU NOMME (LRM 4.3.2) -- CHAQUE VALEUR D'INDICE EST
      --|	REPRESENTEE UNE FOIS AU PLUS ; SANS OTHERS, LES CHOIX COUVRENT SANS TROU L'INTERVALLE DE LEUR
      --|	PLUS PETITE A LEUR PLUS GRANDE VALEUR (b43201c).  RIEN N'EST JUGE SI UN CHOIX N'EST PAS STATIQUE.
  procedure CONTROLER_CHOIX (EXP : TREE; AGGREGATE_ARRAY : AGGREGATE_ARRAY_TYPE; OTHERS_SEEN : Boolean) is
    use UARITH;
    type BORNES is record
      BAS, HAUT	: TREE;
    end record;
    type TABLE_BORNES is array (Positive range <>) of BORNES;
    TABLE	: TABLE_BORNES (1 .. AGGREGATE_ARRAY'LENGTH);
    NB	: Natural := 0;
    CHOICE	: TREE;
    PLAGE	: TREE;
    ECHANGE	: BORNES;

    function VALEUR (E : TREE) return TREE is
    begin
      if E = TREE_VOID or else E.PT /= P or else E.TY not in CLASS_EXP or else not A_ATTRIBUT (SM_VALUE, E) then
        return TREE_VOID;
      end if;
      return D (SM_VALUE, E);
    end VALEUR;

  begin
    for I in AGGREGATE_ARRAY'RANGE loop
      CHOICE := AGGREGATE_ARRAY (I).CHOICE;
      if CHOICE /= TREE_VOID and then CHOICE.PT = P then
        case CHOICE.TY is
	when DN_CHOICE_EXP =>
	  NB := NB + 1;
	  TABLE (NB).BAS  := VALEUR (D (AS_EXP, CHOICE));
	  TABLE (NB).HAUT := TABLE (NB).BAS;
	when DN_CHOICE_RANGE =>
	  PLAGE := D (AS_DISCRETE_RANGE, CHOICE);
	  if PLAGE.PT /= P or else PLAGE.TY /= DN_RANGE then
	    return;
	  end if;
	  NB := NB + 1;
	  TABLE (NB).BAS  := VALEUR (D (AS_EXP1, PLAGE));
	  TABLE (NB).HAUT := VALEUR (D (AS_EXP2, PLAGE));
	  if TABLE (NB).BAS /= TREE_VOID and then TABLE (NB).HAUT /= TREE_VOID
	    and then not ( TABLE (NB).BAS <= TABLE (NB).HAUT )
	  then
	    NB := NB - 1;									--| INTERVALLE NUL
	  end if;
	when DN_CHOICE_OTHERS =>
	  null;
	when others =>
	  return;
        end case;
        if NB > 0 and then ( TABLE (NB).BAS = TREE_VOID or else TABLE (NB).HAUT = TREE_VOID ) then
	return;										--| CHOIX NON STATIQUE
        end if;
      end if;
    end loop;
    if NB = 0 then
      return;
    end if;
    for I in 2 .. NB loop									--| TRI PAR BORNE BASSE
      for J in reverse 2 .. I loop
        exit when TABLE (J - 1).BAS <= TABLE (J).BAS;
        ECHANGE := TABLE (J);
        TABLE (J) := TABLE (J - 1);
        TABLE (J - 1) := ECHANGE;
      end loop;
    end loop;
    for I in 2 .. NB loop
      if TABLE (I).BAS <= TABLE (I - 1).HAUT then
        ERROR (D (LX_SRCPOS, EXP), "INDEX VALUE GIVEN MORE THAN ONCE IN AGGREGATE");
        return;
      elsif not OTHERS_SEEN and then not U_EQUAL (TABLE (I).BAS, TABLE (I - 1).HAUT + U_VAL (1)) then
        ERROR (D (LX_SRCPOS, EXP), "INDEX VALUES MISSING IN AGGREGATE");
        return;
      end if;
    end loop;
  end CONTROLER_CHOIX;

```

### RESOLVE_ARRAY_SUBAGGREGATE -- appel de CONTROLER_CHOIX

**Ancre**

```ada
	when DN_CHOICE_OTHERS =>
	  null;
	when others =>
	  null;
        end case;
      end loop;
```

**Bloc à insérer après l'ancre**

```ada
      CONTROLER_CHOIX (EXP, AGGREGATE_ARRAY, OTHERS_SEEN);					--| LOT 97 (LRM 4.3.2)
```


## `idl-sem_phase-def_util.adb`

### CONFORM_PARAMETER_LISTS -- VERIFIER_EXPRESSIONS, NON_CONFORMES

**Ancre**

```ada
        return FALSE;
      end if;
    end loop;
  end IS_SAME_PARAMETER_PROFILE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
```

**Bloc à remplacer**

```ada
  procedure CONFORM_PARAMETER_LISTS (PARAM_S_1, PARAM_S_2 : TREE) is
    PARAM_LIST_1	     : SEQ_TYPE := LIST (PARAM_S_1);
    PARAM_LIST_2	     : SEQ_TYPE := LIST (PARAM_S_2);
    PARAM_1, PARAM_2     : TREE;
    ID_LIST_1, ID_LIST_2 : SEQ_TYPE := (TREE_NIL, TREE_NIL);
    ID_1, ID_2	     : TREE;
```

**Bloc à insérer à la place**

```ada
  procedure CONFORM_PARAMETER_LISTS (PARAM_S_1, PARAM_S_2 : TREE; VERIFIER_EXPRESSIONS : BOOLEAN := TRUE) is
    PARAM_LIST_1	     : SEQ_TYPE := LIST (PARAM_S_1);
    PARAM_LIST_2	     : SEQ_TYPE := LIST (PARAM_S_2);
    PARAM_1, PARAM_2     : TREE;
    ID_LIST_1, ID_LIST_2 : SEQ_TYPE := (TREE_NIL, TREE_NIL);
    ID_1, ID_2	     : TREE;
    NON_CONFORMES	     : BOOLEAN  := False;					--| LOT 97 (LRM 6.3.1)
```

### CONFORM_PARAMETER_LISTS -- expressions et mode IN (LRM 6.3.1)

**Ancre**

```ada

			  -- GET NEXT ELEMENT FROM PARAM_LISTS, IF ANY
			  -- RETURN IF NO MORE ELEMENTS
      end if;
      if IS_EMPTY (ID_LIST_1) then
        if IS_EMPTY (PARAM_LIST_1) then
```

**Bloc à remplacer**

```ada
	return;
        else
	POP (PARAM_LIST_1, PARAM_1);
	POP (PARAM_LIST_2, PARAM_2);
	ID_LIST_1 := LIST (D (AS_SOURCE_NAME_S, PARAM_1));
	ID_LIST_2 := LIST (D (AS_SOURCE_NAME_S, PARAM_2));

	if PARAM_1.TY /= PARAM_2.TY then
	  exit;
	end if;

	if not IS_COMPATIBLE_EXPRESSION (D (AS_NAME, PARAM_1), D (AS_NAME, PARAM_2)) or else not IS_COMPATIBLE_EXPRESSION (D (AS_EXP, PARAM_1), D (AS_EXP, PARAM_2)) then
	  exit;
```

**Bloc à insérer à la place**

```ada
	if NON_CONFORMES then
	  ERROR (D (LX_SRCPOS, PARAM_S_2), "PARAM LISTS NOT COMPATIBLE");
	end if;
	return;
        else
	POP (PARAM_LIST_1, PARAM_1);
	POP (PARAM_LIST_2, PARAM_2);
	ID_LIST_1 := LIST (D (AS_SOURCE_NAME_S, PARAM_1));
	ID_LIST_2 := LIST (D (AS_SOURCE_NAME_S, PARAM_2));

	if PARAM_1.TY /= PARAM_2.TY then
	  exit;
	end if;

	if VERIFIER_EXPRESSIONS and then ( not IS_COMPATIBLE_EXPRESSION (D (AS_NAME, PARAM_1), D (AS_NAME, PARAM_2))
	  or else not IS_COMPATIBLE_EXPRESSION (D (AS_EXP, PARAM_1), D (AS_EXP, PARAM_2)) )
	then
	  NON_CONFORMES := True;							--| LOT 97 : LES IDS RESTENT APPARIES
	end if;
	if VERIFIER_EXPRESSIONS and then PARAM_1.TY = DN_IN and then DB (LX_DEFAULT, PARAM_1) /= DB (LX_DEFAULT, PARAM_2) then
	  NON_CONFORMES := True;							--| LOT 97 : MODE IN ECRIT D'UN COTE SEULEMENT (b63009a)
```

### IS_COMPATIBLE_EXPRESSION -- conformité des expressions (remplace le stub)

**Ancre**

```ada
      ID_LIST_2 := LIST (D (AS_SOURCE_NAME_S, PARAM_2));
    end loop;

  end CONFORM_PARAMETER_LISTS;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
```

**Bloc à remplacer**

```ada
  function IS_COMPATIBLE_EXPRESSION (EXP_1, EXP_2 : TREE) return BOOLEAN is
	      -- ARGUMENTS ARE EXPRESSIONS OR RANGES OR VOID
	      -- RETURN TRUE IF COMPATIBLE (WITHIN PARAM OR DSCRMT LIST)
  begin
	      -- $$$$$$$$ STUB $$$$$$$
    return True;
```

**Bloc à insérer à la place**

```ada
      --|	LOT 97 : CONFORMITE DE DEUX EXPRESSIONS, MARQUES DE TYPE OU INTERVALLES (LRM 6.3.1) : MEME
      --|	SUITE D'ELEMENTS LEXICAUX, CHAQUE NOM DESIGNANT LA MEME DECLARATION.  SONT ADMIS : UN
      --|	LITTERAL NUMERIQUE D'UNE AUTRE FORME ET DE MEME VALEUR ; UN NOM SIMPLE CONTRE UN NOM DEVELOPPE
      --|	DONT IL EST LE SELECTEUR (IDENTIFICATEURS SEULEMENT, PAS UN SYMBOLE D'OPERATEUR NI UN
      --|	CARACTERE) ; LA CASSE D'UN SYMBOLE D'OPERATEUR (DEJA EN MAJUSCULES).  LES DEUX ARBRES SONT
      --|	RESOLUS.  UN GENRE DE NOEUD NON PREVU EST ADMIS.
  function IS_COMPATIBLE_EXPRESSION (EXP_1, EXP_2 : TREE) return BOOLEAN is

    function EST_NOM (E : TREE) return BOOLEAN is
    begin
      return E.TY in CLASS_DESIGNATOR or else E.TY = DN_SELECTED;
    end EST_NOM;

    function EST_IDENTIFICATEUR (E : TREE) return BOOLEAN is
    begin
      return E.TY = DN_USED_OBJECT_ID or else E.TY = DN_USED_NAME_ID;
    end EST_IDENTIFICATEUR;

    function MEME_SYMBOLE (S_1, S_2 : TREE) return BOOLEAN is				--| UNE SPECIFICATION LUE DANS LA BIBLIOTHEQUE
    begin										--| PORTE DES TXTREP (b63009c)
      if S_1 = S_2 then
        return True;
      elsif S_1.PT /= P or else S_2.PT /= P
        or else ( S_1.TY /= DN_SYMBOL_REP and then S_1.TY /= DN_TXTREP )
        or else ( S_2.TY /= DN_SYMBOL_REP and then S_2.TY /= DN_TXTREP )
      then
        return False;
      end if;
      return PRINT_NAME (S_1) = PRINT_NAME (S_2);
    end MEME_SYMBOLE;

    function MEME_DESIGNATEUR (E_1, E_2 : TREE) return BOOLEAN is			--| MEME SYMBOLE, MEME DECLARATION
      DEFN_1, DEFN_2	: TREE;
    begin
      if not ( (EST_IDENTIFICATEUR (E_1) and then EST_IDENTIFICATEUR (E_2)) or else E_1.TY = E_2.TY ) then
        return False;
      end if;
      if not MEME_SYMBOLE (D (LX_SYMREP, E_1), D (LX_SYMREP, E_2)) then
        return False;
      end if;
      DEFN_1 := D (SM_DEFN, E_1);
      DEFN_2 := D (SM_DEFN, E_2);
      return DEFN_1 = TREE_VOID or else DEFN_2 = TREE_VOID or else DEFN_1 = DEFN_2;	--| NON RESOLU : ERREUR DEJA SIGNALEE
    end MEME_DESIGNATEUR;

    function NOMS_CONFORMES (N_1, N_2 : TREE) return BOOLEAN is
    begin
      if N_1.TY = DN_SELECTED and then N_2.TY = DN_SELECTED then
        return MEME_DESIGNATEUR (D (AS_DESIGNATOR, N_1), D (AS_DESIGNATOR, N_2))
	and then NOMS_CONFORMES (D (AS_NAME, N_1), D (AS_NAME, N_2));
      elsif N_1.TY = DN_SELECTED then							--| NOM DEVELOPPE CONTRE NOM SIMPLE
        return EST_IDENTIFICATEUR (N_2) and then EST_IDENTIFICATEUR (D (AS_DESIGNATOR, N_1))
	and then MEME_DESIGNATEUR (D (AS_DESIGNATOR, N_1), N_2);
      elsif N_2.TY = DN_SELECTED then
        return EST_IDENTIFICATEUR (N_1) and then EST_IDENTIFICATEUR (D (AS_DESIGNATOR, N_2))
	and then MEME_DESIGNATEUR (N_1, D (AS_DESIGNATOR, N_2));
      else
        return MEME_DESIGNATEUR (N_1, N_2);
      end if;
    end NOMS_CONFORMES;

    function LISTES_CONFORMES (L_1, L_2 : TREE) return BOOLEAN is
      SEQ_1, SEQ_2	: SEQ_TYPE;
      E_1, E_2	: TREE;
    begin
      if L_1 = L_2 then
        return True;
      elsif L_1 = TREE_VOID or else L_2 = TREE_VOID or else L_1.PT /= P or else L_2.PT /= P then
        return False;
      end if;
      SEQ_1 := LIST (L_1);
      SEQ_2 := LIST (L_2);
      loop
        if IS_EMPTY (SEQ_1) or else IS_EMPTY (SEQ_2) then
	return IS_EMPTY (SEQ_1) and then IS_EMPTY (SEQ_2);
        end if;
        POP (SEQ_1, E_1);
        POP (SEQ_2, E_2);
        if not IS_COMPATIBLE_EXPRESSION (E_1, E_2) then
	return False;
        end if;
      end loop;
    end LISTES_CONFORMES;

    function VALEURS_EGALES (E_1, E_2 : TREE) return BOOLEAN is
      V_1	: constant TREE := D (SM_VALUE, E_1);
      V_2	: constant TREE := D (SM_VALUE, E_2);
    begin
      if V_1 = TREE_VOID or else V_2 = TREE_VOID then
        return D (LX_NUMREP, E_1) = D (LX_NUMREP, E_2);
      end if;
      return UARITH.U_EQUAL (V_1, V_2);
    end VALEURS_EGALES;

  begin
    if EXP_1 = EXP_2 then
      return True;
    elsif EXP_1 = TREE_VOID or else EXP_2 = TREE_VOID then
      return False;
    elsif EXP_1.PT /= P or else EXP_2.PT /= P then
      return True;
    elsif EST_NOM (EXP_1) and then EST_NOM (EXP_2) then
      return NOMS_CONFORMES (EXP_1, EXP_2);
    elsif EXP_1.TY /= EXP_2.TY then
      return False;
    end if;

    case EXP_1.TY is
      when DN_NUMERIC_LITERAL =>
        return VALEURS_EGALES (EXP_1, EXP_2);
      when DN_STRING_LITERAL =>
        return MEME_SYMBOLE (D (LX_SYMREP, EXP_1), D (LX_SYMREP, EXP_2));
      when DN_NULL_ACCESS | DN_CHOICE_OTHERS =>
        return True;
      when DN_PARENTHESIZED | DN_CHOICE_EXP =>
        return IS_COMPATIBLE_EXPRESSION (D (AS_EXP, EXP_1), D (AS_EXP, EXP_2));
      when DN_FUNCTION_CALL =>
        return DB (LX_PREFIX, EXP_1) = DB (LX_PREFIX, EXP_2)
	and then IS_COMPATIBLE_EXPRESSION (D (AS_NAME, EXP_1), D (AS_NAME, EXP_2))
	and then LISTES_CONFORMES (D (AS_GENERAL_ASSOC_S, EXP_1), D (AS_GENERAL_ASSOC_S, EXP_2));
      when DN_INDEXED =>
        return IS_COMPATIBLE_EXPRESSION (D (AS_NAME, EXP_1), D (AS_NAME, EXP_2))
	and then LISTES_CONFORMES (D (AS_EXP_S, EXP_1), D (AS_EXP_S, EXP_2));
      when DN_SLICE =>
        return IS_COMPATIBLE_EXPRESSION (D (AS_NAME, EXP_1), D (AS_NAME, EXP_2))
	and then IS_COMPATIBLE_EXPRESSION (D (AS_DISCRETE_RANGE, EXP_1), D (AS_DISCRETE_RANGE, EXP_2));
      when DN_ALL =>
        return IS_COMPATIBLE_EXPRESSION (D (AS_NAME, EXP_1), D (AS_NAME, EXP_2));
      when DN_ATTRIBUTE | DN_RANGE_ATTRIBUTE =>
        return IS_COMPATIBLE_EXPRESSION (D (AS_NAME, EXP_1), D (AS_NAME, EXP_2))
	and then MEME_SYMBOLE (D (LX_SYMREP, D (AS_USED_NAME_ID, EXP_1)), D (LX_SYMREP, D (AS_USED_NAME_ID, EXP_2)))
	and then IS_COMPATIBLE_EXPRESSION (D (AS_EXP, EXP_1), D (AS_EXP, EXP_2));
      when DN_CONVERSION | DN_QUALIFIED =>
        return IS_COMPATIBLE_EXPRESSION (D (AS_NAME, EXP_1), D (AS_NAME, EXP_2))
	and then IS_COMPATIBLE_EXPRESSION (D (AS_EXP, EXP_1), D (AS_EXP, EXP_2));
      when DN_SHORT_CIRCUIT =>
        return D (AS_SHORT_CIRCUIT_OP, EXP_1).TY = D (AS_SHORT_CIRCUIT_OP, EXP_2).TY
	and then IS_COMPATIBLE_EXPRESSION (D (AS_EXP1, EXP_1), D (AS_EXP1, EXP_2))
	and then IS_COMPATIBLE_EXPRESSION (D (AS_EXP2, EXP_1), D (AS_EXP2, EXP_2));
      when DN_RANGE_MEMBERSHIP =>
        return D (AS_MEMBERSHIP_OP, EXP_1).TY = D (AS_MEMBERSHIP_OP, EXP_2).TY
	and then IS_COMPATIBLE_EXPRESSION (D (AS_EXP, EXP_1), D (AS_EXP, EXP_2))
	and then IS_COMPATIBLE_EXPRESSION (D (AS_RANGE, EXP_1), D (AS_RANGE, EXP_2));
      when DN_TYPE_MEMBERSHIP =>
        return D (AS_MEMBERSHIP_OP, EXP_1).TY = D (AS_MEMBERSHIP_OP, EXP_2).TY
	and then IS_COMPATIBLE_EXPRESSION (D (AS_EXP, EXP_1), D (AS_EXP, EXP_2))
	and then IS_COMPATIBLE_EXPRESSION (D (AS_NAME, EXP_1), D (AS_NAME, EXP_2));
      when DN_RANGE =>
        return IS_COMPATIBLE_EXPRESSION (D (AS_EXP1, EXP_1), D (AS_EXP1, EXP_2))
	and then IS_COMPATIBLE_EXPRESSION (D (AS_EXP2, EXP_1), D (AS_EXP2, EXP_2));
      when DN_AGGREGATE =>
        return LISTES_CONFORMES (D (AS_GENERAL_ASSOC_S, EXP_1), D (AS_GENERAL_ASSOC_S, EXP_2));
      when DN_ASSOC =>
        return MEME_SYMBOLE (D (LX_SYMREP, D (AS_USED_NAME, EXP_1)), D (LX_SYMREP, D (AS_USED_NAME, EXP_2)))
	and then IS_COMPATIBLE_EXPRESSION (D (AS_EXP, EXP_1), D (AS_EXP, EXP_2));
      when DN_NAMED =>
        return LISTES_CONFORMES (D (AS_CHOICE_S, EXP_1), D (AS_CHOICE_S, EXP_2))
	and then IS_COMPATIBLE_EXPRESSION (D (AS_EXP, EXP_1), D (AS_EXP, EXP_2));
      when DN_CHOICE_RANGE =>
        return IS_COMPATIBLE_EXPRESSION (D (AS_DISCRETE_RANGE, EXP_1), D (AS_DISCRETE_RANGE, EXP_2));
      when others =>
        return True;
    end case;
```


## `idl-sem_phase-def_walk.adb`

### EVAL_TYPE_DEF, DN_CONSTRAINED_ARRAY_DEF -- composant incomplet (LRM 3.8.1)

**Ancre**

```ada
	DISCRETE_RANGE_LIST : SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
	INDEX_LIST	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
	SCALAR_LIST	: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
        begin
	COMP_TYPE := EVAL_SUBTYPE_INDICATION( SUBTYPE_INDICATION );
	RESOLVE_SUBTYPE_INDICATION( SUBTYPE_INDICATION, COMP_TYPE );
```

**Bloc à insérer après l'ancre**

```ada
	if REQ_UTIL.INCOMPLET_EN_ATTENTE( COMP_TYPE ) then							--| LOT 97 (LRM 3.8.1 ; b38105a)
	  ERROR( D( LX_SRCPOS, SUBTYPE_INDICATION ), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION" );
	end if;
```

### EVAL_TYPE_DEF, DN_UNCONSTRAINED_ARRAY_DEF -- composant incomplet

**Ancre**

```ada
	ERROR_SEEN : Boolean := False;
        begin

				-- EVALUATE COMPONENT TYPE
	COMP_TYPE := EVAL_SUBTYPE_INDICATION (SUBTYPE_INDICATION);
	RESOLVE_SUBTYPE_INDICATION( SUBTYPE_INDICATION, COMP_TYPE );
```

**Bloc à insérer après l'ancre**

```ada
	if REQ_UTIL.INCOMPLET_EN_ATTENTE (COMP_TYPE) then							--| LOT 97 (LRM 3.8.1 ; b38105a)
	  ERROR (D (LX_SRCPOS, SUBTYPE_INDICATION), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
```

### EVAL_TYPE_DEF, DN_ACCESS_DEF -- contrainte sur un incomplet

**Ancre**

```ada

	DESIG_TYPE : TREE;
        begin
				-- EVALUATE THE DESIGNATED TYPE
	DESIG_TYPE := EVAL_SUBTYPE_INDICATION (SUBTYPE_INDICATION);
	RESOLVE_SUBTYPE_INDICATION (SUBTYPE_INDICATION, DESIG_TYPE);
```

**Bloc à insérer après l'ancre**

```ada
	if SUBTYPE_INDICATION.TY = DN_SUBTYPE_INDICATION and then D (AS_CONSTRAINT, SUBTYPE_INDICATION) /= TREE_VOID	--| LOT 97 : PAS DE CONTRAINTE
	  and then REQ_UTIL.INCOMPLET_EN_ATTENTE (DESIG_TYPE)							--| D'INTERVALLE, DE PRECISION NI
	  and then D (AS_CONSTRAINT, SUBTYPE_INDICATION).TY /= DN_DSCRMT_CONSTRAINT					--| D'INDICE SUR UN INCOMPLET (LRM
	  and then not ( D (AS_CONSTRAINT, SUBTYPE_INDICATION).TY = DN_INDEX_CONSTRAINT					--| 3.8.1) ; UNE CONTRAINTE DE
		       and then A_ATTRIBUT (SM_DISCRIMINANT_S, GET_BASE_TYPE (DESIG_TYPE))					--| DISCRIMINANT EST PERMISE
		       and then D (SM_DISCRIMINANT_S, GET_BASE_TYPE (DESIG_TYPE)) /= TREE_VOID				--| (c37211d)
		       and then not IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, GET_BASE_TYPE (DESIG_TYPE)))))
	then
	  ERROR (D (LX_SRCPOS, SUBTYPE_INDICATION), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
```


## `idl-sem_phase-hom_unit.adb`

### MEMES_MODES (nouveau, avant WALK_HOMOGRAPH_UNIT)

**Ancre**

```ada
  use EXP_TYPE, EXPRESO;
  use ATT_WALK;
  use MAKE_NOD;

      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 97 : LES MODES DES PARAMETRES D'UN RENOMMAGE, D'UN DEFAUT OU D'UN ACTUEL DE SOUS-PROGRAMME
      --|	FORMEL SONT CEUX DU SOUS-PROGRAMME DESIGNE (LRM 8.5, 12.3.6 ; b85012a).
  function MEMES_MODES (PARAM_S_1, PARAM_S_2 : TREE) return BOOLEAN is
    LISTE_1, LISTE_2	: SEQ_TYPE;
    PARAM_1, PARAM_2	: TREE := TREE_VOID;
    RESTE_1, RESTE_2	: NATURAL := 0;
  begin
    if PARAM_S_1.PT /= P or else PARAM_S_2.PT /= P or else PARAM_S_1.TY /= DN_PARAM_S or else PARAM_S_2.TY /= DN_PARAM_S then
      return True;
    end if;
    LISTE_1 := LIST (PARAM_S_1);
    LISTE_2 := LIST (PARAM_S_2);
    loop
      if RESTE_1 = 0 then
        exit when IS_EMPTY (LISTE_1);
        POP (LISTE_1, PARAM_1);
        RESTE_1 := 0;
        declare
	IDS : SEQ_TYPE := LIST (D (AS_SOURCE_NAME_S, PARAM_1));
	ID  : TREE;
        begin
	while not IS_EMPTY (IDS) loop
	  POP (IDS, ID);
	  RESTE_1 := RESTE_1 + 1;
	end loop;
        end;
      end if;
      if RESTE_2 = 0 then
        exit when IS_EMPTY (LISTE_2);
        POP (LISTE_2, PARAM_2);
        declare
	IDS : SEQ_TYPE := LIST (D (AS_SOURCE_NAME_S, PARAM_2));
	ID  : TREE;
        begin
	while not IS_EMPTY (IDS) loop
	  POP (IDS, ID);
	  RESTE_2 := RESTE_2 + 1;
	end loop;
        end;
      end if;
      if RESTE_1 = 0 or else RESTE_2 = 0 then						--| LISTE D'IDS VIDE : NE PAS JUGER
        return True;
      end if;
      if PARAM_1.TY /= PARAM_2.TY then
        return False;
      end if;
      RESTE_1 := RESTE_1 - 1;
      RESTE_2 := RESTE_2 - 1;
    end loop;
    return True;										--| LE NOMBRE EST DEJA JUGE (HOMOGRAPHES)
  end MEMES_MODES;

```

### WALK_HOMOGRAPH_UNIT -- modes du sous-programme désigné (LRM 8.5, 12.3.6)

**Ancre**

```ada
	  ERROR (D (LX_SRCPOS, UNIT_NAME), "NO MATCHING SUBPROGRAMS - " & PRINT_NAME (D (LX_SYMREP, D (AS_DESIGNATOR, NEW_NAME))));
	else
	  ERROR (D (LX_SRCPOS, UNIT_NAME), "NO MATCHING SUBPROGRAMS - " & PRINT_NAME (D (LX_SYMREP, NEW_NAME)));
	end if;
        end if;
        REQUIRE_UNIQUE_DEF (NEW_NAME, DEFSET);
```

**Bloc à insérer après l'ancre**

```ada
        if not IS_EMPTY (DEFSET) and then INDEX = TREE_VOID and then HEADER.PT = P and then HEADER.TY in CLASS_SUBP_ENTRY_HEADER
          and then D (XD_HEADER, GET_DEF (HEAD (DEFSET))).PT = P
          and then D (XD_HEADER, GET_DEF (HEAD (DEFSET))).TY in CLASS_SUBP_ENTRY_HEADER
          and then not MEMES_MODES (D (AS_PARAM_S, HEADER), D (AS_PARAM_S, D (XD_HEADER, GET_DEF (HEAD (DEFSET)))))
        then
	ERROR (D (LX_SRCPOS, UNIT_NAME), "PARAMETER MODES DO NOT MATCH");			--| LOT 97 (LRM 8.5, 12.3.6)
        end if;
```


## `idl-sem_phase-instant.adb`

### WALK_GENERIC_ACTUAL -- objet IN OUT dépendant d'un discriminant (LRM 12.3.1)

**Ancre**

```ada
        SUBSTITUTE (BASE_TYPE, NODE_HASH, H);
        EVAL_EXP_TYPES (ACTUAL_EXP, TYPESET);
        REQUIRE_TYPE (GET_BASE_TYPE (BASE_TYPE), ACTUAL_EXP, TYPESET);
        ACTUAL_EXP := RESOLVE_EXP (ACTUAL_EXP, TYPESET);
        if FORMAL_ID.TY = DN_IN_OUT_ID and then not REQ_UTIL.EST_VARIABLE (ACTUAL_EXP, SORTIE_PERMISE => FALSE) then	--| LOT 96 (LRM 12.3.1)
	ERROR (D (LX_SRCPOS, ACTUAL_EXP), "GENERIC ACTUAL FOR IN OUT OBJECT IS NOT A VARIABLE");
```

**Bloc à insérer après l'ancre**

```ada
        elsif FORMAL_ID.TY = DN_IN_OUT_ID and then REQ_UTIL.DEPEND_DE_DISCRIMINANT (ACTUAL_EXP) then	--| LOT 97 (LRM 12.3.1)
	ERROR (D (LX_SRCPOS, ACTUAL_EXP), "GENERIC ACTUAL DEPENDS ON A DISCRIMINANT OF AN UNCONSTRAINED VARIABLE");
```


## `idl-sem_phase-nod_walk.adb`

### FINISH_PARAM_DECL -- paramètre d'un type incomplet

**Ancre**

```ada
      EXP := RESOLVE_EXP (EXP, TYPESET);
    end if;
	      -- GET SUBTYPE FOR OBJECT
    if TYPE_SPEC /= TREE_VOID then
      TYPE_SPEC := D (SM_TYPE_SPEC, GET_NAME_DEFN (NAME));
    end if;
```

**Bloc à insérer après l'ancre**

```ada
    if REQ_UTIL.INCOMPLET_EN_ATTENTE (TYPE_SPEC) then							--| LOT 97 (LRM 3.8.1 ; b38105a)
      ERROR (D (LX_SRCPOS, NODE), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION");
    end if;
```

### WALK, DN_CONSTANT_DECL -- type incomplet

**Ancre**

```ada
	  RESOLVE_SUBTYPE_INDICATION (TYPE_DEF, TYPE_SPEC);
	  D (AS_TYPE_DEF, NODE, TYPE_DEF);
	end if;
	if REQ_UTIL.EST_EN_ATTENTE (TYPE_SPEC) and then not EST_COMPOSANT (H) then		--| LOT 95 (LRM 7.4.1 ; b74103d)
	  ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
```

**Bloc à insérer après l'ancre**

```ada
	if REQ_UTIL.INCOMPLET_EN_ATTENTE (TYPE_SPEC) then						--| LOT 97 (LRM 3.8.1 ; b38105a)
	  ERROR (D (LX_SRCPOS, NODE), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
```

### WALK, DN_VARIABLE_DECL -- type incomplet

**Ancre**

```ada
	  D (AS_TYPE_DEF, NODE, TYPE_DEF);

	end if;
	if REQ_UTIL.EST_EN_ATTENTE (TYPE_SPEC) and then not EST_COMPOSANT (H) then		--| LOT 95 (LRM 7.4.1 ; b74103d)
	  ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
```

**Bloc à insérer après l'ancre**

```ada
	if REQ_UTIL.INCOMPLET_EN_ATTENTE (TYPE_SPEC) then						--| LOT 97 (LRM 3.8.1 ; b38105a)
	  ERROR (D (LX_SRCPOS, NODE), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
```

### WALK, DN_TYPE_DECL -- partie discriminante manquante (LRM 3.8.1, 7.4.1)

**Ancre**

```ada
	      NEW_DSCRMT_DECL_S := D (SM_DISCRIMINANT_S, PRIOR_SPEC);
	      if TYPE_DEF.TY /= DN_RECORD_DEF then
	        ERROR (D (LX_SRCPOS, DSCRMT_DECL_S), "FULL TYPE MUST BE RECORD");
	      end if;
	    end if;
	  end if;
```

**Bloc à insérer après l'ancre**

```ada
	elsif PRIOR_DEF /= TREE_VOID and then PRIOR_SPEC /= TREE_VOID and then PRIOR_SPEC.PT = P			--| LOT 97 : LA DECLARATION COMPLETE
	  and then A_ATTRIBUT (SM_DISCRIMINANT_S, PRIOR_SPEC)							--| D'UN PRIVE OU D'UN INCOMPLET A
	  and then D (SM_DISCRIMINANT_S, PRIOR_SPEC) /= TREE_VOID						--| DISCRIMINANTS LES REPETE (LRM
	  and then not IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, PRIOR_SPEC)))					--| 3.8.1, 7.4.1 ; b38103a)
	then
	  ERROR (D (LX_SRCPOS, NODE), "MISSING DISCRIMINANT PART IN FULL DECLARATION");
```

### WALK, DN_SUBTYPE_DECL -- type incomplet

**Ancre**

```ada
	SUBTYPE_INDICATION : TREE	:= D (AS_SUBTYPE_INDICATION, NODE);
	SOURCE_DEF         : TREE	:= MAKE_DEF_FOR_ID( SOURCE_NAME, H );
	TYPE_SPEC	         : TREE;
        begin
	TYPE_SPEC := EVAL_TYPE_DEF( SUBTYPE_INDICATION, SOURCE_NAME, H );
	D( SM_TYPE_SPEC, SOURCE_NAME, TYPE_SPEC );
```

**Bloc à insérer après l'ancre**

```ada
	if REQ_UTIL.INCOMPLET_EN_ATTENTE( TYPE_SPEC ) then							--| LOT 97 (LRM 3.8.1 ; b38105a)
	  ERROR( D( LX_SRCPOS, NODE ), "INCOMPLETE TYPE USED BEFORE ITS FULL DECLARATION" );
	end if;
```

### WALK, DN_RENAMES_OBJ_DECL -- objet exigé, sous-composant dépendant (LRM 8.5)

**Ancre**

```ada
	NAME	     : TREE := D (AS_NAME, NODE);
	TYPE_MARK_NAME : TREE := D (AS_TYPE_MARK_NAME, NODE);

	SOURCE_DEF : TREE := MAKE_DEF_FOR_ID (SOURCE_NAME, H);
	BASE_TYPE  : TREE;
	TYPESET	 : TYPESET_TYPE;
```

**Bloc à remplacer**

```ada
        begin
				-- EVALUATE AND RESOLVE THE TYPE MARK
	BASE_TYPE	     := GET_BASE_TYPE (EVAL_TYPE_MARK (TYPE_MARK_NAME));
	if REQ_UTIL.EST_EN_ATTENTE (EVAL_TYPE_MARK (TYPE_MARK_NAME)) then			--| LOT 95 (LRM 7.4.1 ; b74103i)
	  ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
	TYPE_MARK_NAME := RESOLVE_TYPE_MARK (TYPE_MARK_NAME);
	D (AS_TYPE_MARK_NAME, NODE, TYPE_MARK_NAME);
				-- EVALUATE THE NAME BEING REDEFINED; REQUIRE SAME BASE TYPE
	EVAL_EXP_TYPES (NAME, TYPESET);
	REQUIRE_TYPE (BASE_TYPE, NAME, TYPESET);
	NAME := RESOLVE_EXP (NAME, TYPESET);
```

**Bloc à insérer à la place**

```ada
	NB_ERREURS : INTEGER;
        begin
				-- EVALUATE AND RESOLVE THE TYPE MARK
	BASE_TYPE	     := GET_BASE_TYPE (EVAL_TYPE_MARK (TYPE_MARK_NAME));
	if REQ_UTIL.EST_EN_ATTENTE (EVAL_TYPE_MARK (TYPE_MARK_NAME)) then			--| LOT 95 (LRM 7.4.1 ; b74103i)
	  ERROR (D (LX_SRCPOS, NODE), "PRIVATE TYPE USED BEFORE ITS FULL DECLARATION");
	end if;
	TYPE_MARK_NAME := RESOLVE_TYPE_MARK (TYPE_MARK_NAME);
	D (AS_TYPE_MARK_NAME, NODE, TYPE_MARK_NAME);
				-- EVALUATE THE NAME BEING REDEFINED; REQUIRE SAME BASE TYPE
	NB_ERREURS := DI (XD_ERR_COUNT, TREE_ROOT);
	EVAL_EXP_TYPES (NAME, TYPESET);
	if IS_EMPTY (TYPESET) and then DI (XD_ERR_COUNT, TREE_ROOT) = NB_ERREURS then		--| LOT 97 : NOM D'UNE ENTITE QUI N'EST
	  ERROR (D (LX_SRCPOS, NAME), "RENAMED ENTITY IS NOT AN OBJECT");				--| PAS UN OBJET (b85001f)
	end if;
	REQUIRE_TYPE (BASE_TYPE, NAME, TYPESET);
	NAME := RESOLVE_EXP (NAME, TYPESET);
	if not REQ_UTIL.EST_VARIABLE (NAME, CONSTANTE_PERMISE => True) then	--| LOT 97 (LRM 8.5)
	  ERROR (D (LX_SRCPOS, NAME), "RENAMED ENTITY IS NOT AN OBJECT");
	elsif REQ_UTIL.DEPEND_DE_DISCRIMINANT (NAME) then
	  ERROR (D (LX_SRCPOS, NAME), "RENAMED SUBCOMPONENT DEPENDS ON A DISCRIMINANT OF AN UNCONSTRAINED VARIABLE");
	end if;
```

### WALK, DN_SUBPROGRAM_BODY -- corps de sous-unité (LRM 10.2)

**Ancre**

```ada
	  end if;
	end if;

	if FIRST_NAME /= SOURCE_NAME then
				        --D ( XD_BODY, FIRST_NAME, BODY_NODE);
	  D (SM_SPEC, SOURCE_NAME, D (SM_SPEC, FIRST_NAME));
```

**Bloc à remplacer**

```ada
	  CONFORM_PARAMETER_LISTS (D (AS_PARAM_S, D (SM_SPEC, FIRST_NAME)), D (AS_PARAM_S, HEADER));
```

**Bloc à insérer à la place**

```ada
	  CONFORM_PARAMETER_LISTS (D (AS_PARAM_S, D (SM_SPEC, FIRST_NAME)), D (AS_PARAM_S, HEADER),	--| LOT 97 : LE CORPS D'UNE SOUS-UNITE SE
			       VERIFIER_EXPRESSIONS => NODE /= CORPS_DE_SOUS_UNITE);		--| CONFORME A SA SOUCHE, NON A LA
											--| DECLARATION (LRM 10.2 ; ca2011b) :
											--| LA SOUCHE A ETE VERIFIEE

```


## `idl-sem_phase-red_subp.adb`

### RESOLVE_SUBP_PARAMETERS, VERIFIER_MODE -- marque d'une conversion (LRM 6.4.1)

**Ancre**

```ada

    EXP			: TREE;
    ACTUAL_SUB		: NATURAL;
    NEW_ASSOC_LIST		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);
    NEW_NORM_LIST		: SEQ_TYPE	:= (TREE_NIL, TREE_NIL);

```

**Bloc à remplacer**

```ada
    procedure VERIFIER_MODE( FORMEL :TREE; ACTUEL :TREE ) is					--| LOT 96 : L'ACTUEL D'UN PARAMETRE OUT OU
    begin											--| IN OUT EST UNE VARIABLE, OU LA
      if FORMEL.PT = P and then ( FORMEL.TY = DN_OUT_ID or else FORMEL.TY = DN_IN_OUT_ID )	--| CONVERSION D'UNE VARIABLE (LRM 6.4.1)
        and then not REQ_UTIL.EST_VARIABLE( ACTUEL, CONVERSION_PERMISE => TRUE )
      then
        ERROR( D( LX_SRCPOS, ACTUEL ), "ACTUAL FOR OUT OR IN OUT PARAMETER IS NOT A VARIABLE" );
```

**Bloc à insérer à la place**

```ada
    procedure VERIFIER_MODE( FORMEL :TREE; ACTUEL :TREE; DECL :TREE ) is			--| LOT 96 : L'ACTUEL D'UN PARAMETRE OUT OU
      CIBLE	: TREE;										--| IN OUT EST UNE VARIABLE, OU LA

      function DESIGNE( NOM :TREE ) return TREE is						--| LOT 97 : DECLARATION DESIGNEE PAR UNE
        N	: TREE	:= NOM;									--| MARQUE DE TYPE RESOLUE
      begin
        if N.PT = P and then N.TY = DN_SELECTED then
          N := D( AS_DESIGNATOR, N );
        end if;
        if N.PT = P and then N.TY in CLASS_DESIGNATOR then
          return D( SM_DEFN, N );
        end if;
        return TREE_VOID;
      end DESIGNE;

    begin											--| CONVERSION D'UNE VARIABLE (LRM 6.4.1)
      if FORMEL.PT /= P or else ( FORMEL.TY /= DN_OUT_ID and then FORMEL.TY /= DN_IN_OUT_ID ) then
        return;
      end if;
      if not REQ_UTIL.EST_VARIABLE( ACTUEL, CONVERSION_PERMISE => TRUE ) then
        ERROR( D( LX_SRCPOS, ACTUEL ), "ACTUAL FOR OUT OR IN OUT PARAMETER IS NOT A VARIABLE" );
      elsif ACTUEL.TY = DN_CONVERSION then							--| LOT 97 : LA MARQUE DE LA CONVERSION EST
        CIBLE := D( SM_EXP_TYPE, ACTUEL );							--| CELLE DU FORMEL (LRM 6.4.1 ; b64110a)
        if CIBLE /= TREE_VOID and then CIBLE.PT = P and then D( SM_OBJ_TYPE, FORMEL ) /= TREE_VOID
          and then D( SM_OBJ_TYPE, FORMEL ).PT = P and then CIBLE /= D( SM_OBJ_TYPE, FORMEL )
        then
          ERROR( D( LX_SRCPOS, ACTUEL ), "TYPE MARK OF CONVERSION DOES NOT CONFORM TO THE FORMAL" );
        elsif DECL.PT = P and then DECL.TY in CLASS_PARAM							--| MEME SOUS-TYPE, AUTRE NOM : SUBTYPE
          and then DESIGNE( D( AS_NAME, DECL ) ) /= TREE_VOID						--| S IS T PARTAGE LE NOEUD (b64110a)
          and then DESIGNE( D( AS_NAME, DECL ) ).TY in CLASS_TYPE_NAME
          and then D( SM_TYPE_SPEC, DESIGNE( D( AS_NAME, DECL ) ) ) = D( SM_OBJ_TYPE, FORMEL )
          and then DESIGNE( D( AS_NAME, ACTUEL ) ) /= TREE_VOID
          and then DESIGNE( D( AS_NAME, ACTUEL ) ) /= DESIGNE( D( AS_NAME, DECL ) )
        then
          ERROR( D( LX_SRCPOS, ACTUEL ), "TYPE MARK OF CONVERSION DOES NOT CONFORM TO THE FORMAL" );
        end if;
```

### RESOLVE_SUBP_PARAMETERS -- actuels positionnels

**Ancre**

```ada
    INIT_PARAM_CURSOR( PARAM_CURSOR, LIST( PARAM_S ) );
    for I in 1 .. POSITIONAL_LAST loop
      ADVANCE_PARAM_CURSOR( PARAM_CURSOR );

	         -- RESOLVE THE ASSOCIATED ACTUAL
      EXP := RESOLVE_EXP_OR_UNIV_FIXED( ACTUAL( I ).ASSOC, D( SM_OBJ_TYPE, PARAM_CURSOR.ID ) );
```

**Bloc à remplacer**

```ada
      VERIFIER_MODE( PARAM_CURSOR.ID, EXP );							--| LOT 96 (LRM 6.4.1)
```

**Bloc à insérer à la place**

```ada
      VERIFIER_MODE( PARAM_CURSOR.ID, EXP, PARAM_CURSOR.PARAM );							--| LOT 96 (LRM 6.4.1)
```

### RESOLVE_SUBP_PARAMETERS -- actuels nommés

**Ancre**

```ada

	         -- IF THERE WAS ONE
      if ACTUAL_SUB <= ACTUAL'LAST then

		    -- RESOLVE THE ACTUAL EXPRESSION
        EXP := RESOLVE_EXP_OR_UNIV_FIXED( D( AS_EXP, ACTUAL( ACTUAL_SUB).ASSOC), D( SM_OBJ_TYPE, PARAM_CURSOR.ID ) );
```

**Bloc à remplacer**

```ada
        VERIFIER_MODE( PARAM_CURSOR.ID, EXP );							--| LOT 96 (LRM 6.4.1)
```

**Bloc à insérer à la place**

```ada
        VERIFIER_MODE( PARAM_CURSOR.ID, EXP, PARAM_CURSOR.PARAM );							--| LOT 96 (LRM 6.4.1)
```


## `idl-sem_phase-req_util.adb`

### EST_VARIABLE -- CONSTANTE_PERMISE

**Ancre**

```ada
      --|	CONVERSION_PERMISE), ACTUEL D'UN OBJET GENERIQUE IN OUT (12.3.1).  NE REND FAUX QUE POUR LES
      --|	FORMES QUI NE SONT SUREMENT PAS DES VARIABLES : CONSTANTE, PARAMETRE OU OBJET GENERIQUE IN,
      --|	PARAMETRE DE BOUCLE, DISCRIMINANT, NOMBRE NOMME, LITTERAL, AGREGAT, ATTRIBUT, APPEL DE
      --|	FONCTION, EXPRESSION PARENTHESEE OU QUALIFIEE, ET LEURS COMPOSANTS.  TOUTE DEREFERENCE,
      --|	EXPLICITE OU IMPLICITE, EST UNE VARIABLE.  TOUT CE QUI N'EST PAS RECONNU EST ADMIS.  UN
      --|	PARAMETRE OUT N'EST PAS ADMIS COMME ACTUEL D'UN OBJET GENERIQUE IN OUT (SORTIE_PERMISE, 12.3.1).
```

**Bloc à remplacer**

```ada
  function EST_VARIABLE (NOM : TREE; CONVERSION_PERMISE : BOOLEAN := FALSE; SORTIE_PERMISE : BOOLEAN := TRUE) return BOOLEAN is
```

**Bloc à insérer à la place**

```ada
      --|	LOT 97 : CONSTANTE_PERMISE -- LE NOM DESIGNE-T-IL UN OBJET (VARIABLE OU CONSTANTE) ?  RENOMMAGE
      --|	D'OBJET (LRM 8.5 ; b85001f, b85001g).  UN NOM DE TYPE, DE PAQUETAGE, D'ETIQUETTE, D'EXCEPTION,
      --|	D'ENTREE N'EST JAMAIS UN OBJET.
  function EST_VARIABLE (NOM : TREE; CONVERSION_PERMISE : BOOLEAN := FALSE; SORTIE_PERMISE : BOOLEAN := TRUE;
		     CONSTANTE_PERMISE : BOOLEAN := FALSE) return BOOLEAN is
```

### EST_VARIABLE_DEFN -- objets, noms qui ne sont pas des objets

**Ancre**

```ada
      if DEFN.PT /= P then
        return TRUE;
      end if;
      case DEFN.TY is
        when DN_VARIABLE_ID =>
	if DB (SM_RENAMES_OBJ, DEFN) and then D (SM_INIT_EXP, DEFN) /= TREE_VOID then
```

**Bloc à remplacer**

```ada
	  return EST_VARIABLE (D (SM_INIT_EXP, DEFN), SORTIE_PERMISE => SORTIE_PERMISE);
	end if;
	return TRUE;
        when DN_OUT_ID =>
	return SORTIE_PERMISE;
        when DN_CONSTANT_ID | DN_NUMBER_ID | DN_IN_ID | DN_ITERATION_ID | DN_DISCRIMINANT_ID
	| DN_ENUMERATION_ID | DN_CHARACTER_ID | CLASS_SUBPROG_NAME | DN_BLTN_OPERATOR_ID =>
```

**Bloc à insérer à la place**

```ada
	  return EST_VARIABLE (D (SM_INIT_EXP, DEFN), SORTIE_PERMISE => SORTIE_PERMISE, CONSTANTE_PERMISE => CONSTANTE_PERMISE);
	end if;
	return TRUE;
        when DN_OUT_ID =>
	return SORTIE_PERMISE;
        when DN_CONSTANT_ID | DN_IN_ID | DN_ITERATION_ID | DN_DISCRIMINANT_ID =>
	return CONSTANTE_PERMISE;
        when DN_NUMBER_ID | DN_ENUMERATION_ID | DN_CHARACTER_ID | CLASS_SUBPROG_NAME | DN_BLTN_OPERATOR_ID
	| CLASS_TYPE_NAME | DN_PACKAGE_ID | DN_GENERIC_ID | DN_TASK_BODY_ID | CLASS_LABEL_NAME
	| DN_ENTRY_ID | DN_EXCEPTION_ID =>
```

### EST_VARIABLE -- composants et discriminants

**Ancre**

```ada
	DESIGNATEUR	: constant TREE := D (AS_DESIGNATOR, NOM);
	DEFN	: TREE	      := TREE_VOID;
        begin
	if DESIGNATEUR.PT = P and then DESIGNATEUR.TY in CLASS_DESIGNATOR then
	  DEFN := D (SM_DEFN, DESIGNATEUR);
	end if;
```

**Bloc à remplacer**

```ada
	if DEFN.PT = P and then DEFN.TY = DN_DISCRIMINANT_ID then
	  return FALSE;
	elsif DEFN.PT = P and then DEFN.TY = DN_COMPONENT_ID then
	  return EST_ACCES (D (AS_NAME, NOM)) or else EST_VARIABLE (D (AS_NAME, NOM), SORTIE_PERMISE => SORTIE_PERMISE);
	else
	  return EST_VARIABLE_DEFN (DEFN);						--| NOM DEVELOPPE
	end if;
        end;
      when DN_INDEXED | DN_SLICE =>
        return EST_ACCES (D (AS_NAME, NOM)) or else EST_VARIABLE (D (AS_NAME, NOM), SORTIE_PERMISE => SORTIE_PERMISE);
```

**Bloc à insérer à la place**

```ada
	if DEFN.PT = P and then DEFN.TY = DN_DISCRIMINANT_ID and then not CONSTANTE_PERMISE then
	  return FALSE;
	elsif DEFN.PT = P and then ( DEFN.TY = DN_COMPONENT_ID or else DEFN.TY = DN_DISCRIMINANT_ID ) then
	  return EST_ACCES (D (AS_NAME, NOM))
	    or else EST_VARIABLE (D (AS_NAME, NOM), SORTIE_PERMISE => SORTIE_PERMISE, CONSTANTE_PERMISE => CONSTANTE_PERMISE);
	else
	  return EST_VARIABLE_DEFN (DEFN);						--| NOM DEVELOPPE
	end if;
        end;
      when DN_INDEXED | DN_SLICE =>
        return EST_ACCES (D (AS_NAME, NOM))
	or else EST_VARIABLE (D (AS_NAME, NOM), SORTIE_PERMISE => SORTIE_PERMISE, CONSTANTE_PERMISE => CONSTANTE_PERMISE);
```

### INCOMPLET_EN_ATTENTE, DEPEND_DE_DISCRIMINANT (nouveaux, après EST_VARIABLE)

**Ancre**

```ada
        return FALSE;
      when others =>
        return TRUE;
    end case;
  end EST_VARIABLE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 97 : LE NOM RESOLU NOM DESIGNE-T-IL UN SOUS-COMPOSANT QUI DEPEND D'UN DISCRIMINANT D'UNE
      --|	VARIABLE NON CONTRAINTE ?  (LRM 8.5 : RENOMMAGE D'OBJET ; 12.3.1 : ACTUEL D'UN OBJET GENERIQUE IN
      --|	OUT ; b85002a, bc3103a).  UN COMPOSANT EN DEPEND S'IL EST DANS UNE PARTIE VARIANTE OU SI SA
      --|	CONTRAINTE NOMME UN DISCRIMINANT.  LA VARIABLE EST NON CONTRAINTE SI SON SOUS-TYPE NOMINAL EST
      --|	UN ARTICLE NON CONTRAINT DONT LES DISCRIMINANTS ONT DES VALEURS PAR DEFAUT.  UN OBJET DESIGNE PAR
      --|	UN ACCES EST TOUJOURS CONTRAINT.
      --|	LOT 97 : TYPE INCOMPLET AVANT SA DECLARATION COMPLETE (LRM 3.8.1) : SON NOM NE SERT QU'A UNE
      --|	DEFINITION DE TYPE ACCES, SANS CONTRAINTE (b38105a).
  function INCOMPLET_EN_ATTENTE (ITEM : TREE) return BOOLEAN is
    T	: TREE := ITEM;
  begin
    if T = TREE_VOID or else T.PT /= P or else T.TY not in CLASS_TYPE_SPEC then
      return FALSE;
    end if;
    if T.TY /= DN_INCOMPLETE then
      T := GET_BASE_TYPE (T);
    end if;
    return T.PT = P and then T.TY = DN_INCOMPLETE and then A_ATTRIBUT (XD_FULL_TYPE_SPEC, T)
      and then D (XD_FULL_TYPE_SPEC, T) = TREE_VOID;
  end INCOMPLET_EN_ATTENTE;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
      --|
  function DEPEND_DE_DISCRIMINANT (NOM : TREE) return BOOLEAN is

    DESIGNATEUR	: TREE;

    function NOMME_DISCRIMINANT (E : TREE; PROF : NATURAL) return BOOLEAN is
      SEQ	: SEQ_TYPE;
      X	: TREE;
    begin
      if PROF > 20 or else E = TREE_VOID or else E.PT /= P then
        return FALSE;
      end if;
      case E.TY is
        when DN_USED_OBJECT_ID | DN_USED_NAME_ID =>
	return D (SM_DEFN, E).PT = P and then D (SM_DEFN, E).TY = DN_DISCRIMINANT_ID;
        when DN_RANGE =>
	return NOMME_DISCRIMINANT (D (AS_EXP1, E), PROF + 1) or else NOMME_DISCRIMINANT (D (AS_EXP2, E), PROF + 1);
        when DN_PARENTHESIZED | DN_CONVERSION | DN_QUALIFIED | DN_ASSOC | DN_NAMED =>
	return NOMME_DISCRIMINANT (D (AS_EXP, E), PROF + 1);
        when DN_FUNCTION_CALL =>
	X := D (AS_GENERAL_ASSOC_S, E);
	if X /= TREE_VOID and then X.PT = P then
	  SEQ := LIST (X);
	  while not IS_EMPTY (SEQ) loop
	    POP (SEQ, X);
	    if NOMME_DISCRIMINANT (X, PROF + 1) then
	      return TRUE;
	    end if;
	  end loop;
	end if;
	return FALSE;
        when DN_EXP_S | DN_SCALAR_S | DN_GENERAL_ASSOC_S =>
	SEQ := LIST (E);
	while not IS_EMPTY (SEQ) loop
	  POP (SEQ, X);
	  if NOMME_DISCRIMINANT (X, PROF + 1) then
	    return TRUE;
	  end if;
	end loop;
	return FALSE;
        when CLASS_TYPE_SPEC =>								--| SOUS-TYPE D'INDICE
	if A_ATTRIBUT (SM_RANGE, E) then
	  return NOMME_DISCRIMINANT (D (SM_RANGE, E), PROF + 1);
	end if;
	return FALSE;
        when others =>
	return FALSE;
      end case;
    end NOMME_DISCRIMINANT;

    function DANS_VARIANTE (COMP_LIST : TREE; COMPOSANT : TREE; DANS : BOOLEAN) return BOOLEAN is
      SEQ, IDS	: SEQ_TYPE;
      DECL, ID	: TREE;
      VARIANT_PART	: TREE;
    begin
      if COMP_LIST = TREE_VOID or else COMP_LIST.PT /= P or else COMP_LIST.TY /= DN_COMP_LIST then
        return FALSE;
      end if;
      if D (AS_DECL_S, COMP_LIST) /= TREE_VOID then
        SEQ := LIST (D (AS_DECL_S, COMP_LIST));
        while not IS_EMPTY (SEQ) loop
	POP (SEQ, DECL);
	if DECL.TY = DN_VARIABLE_DECL then
	  IDS := LIST (D (AS_SOURCE_NAME_S, DECL));
	  while not IS_EMPTY (IDS) loop
	    POP (IDS, ID);
	    if ID = COMPOSANT then
	      return DANS;
	    end if;
	  end loop;
	end if;
        end loop;
      end if;
      VARIANT_PART := D (AS_VARIANT_PART, COMP_LIST);
      if VARIANT_PART.PT = P and then VARIANT_PART.TY = DN_VARIANT_PART then
        SEQ := LIST (D (AS_VARIANT_S, VARIANT_PART));
        while not IS_EMPTY (SEQ) loop
	POP (SEQ, DECL);
	if DECL.TY = DN_VARIANT and then DANS_VARIANTE (D (AS_COMP_LIST, DECL), COMPOSANT, TRUE) then
	  return TRUE;
	end if;
        end loop;
      end if;
      return FALSE;
    end DANS_VARIANTE;

    function COMPOSANT_DEPENDANT (COMPOSANT : TREE; ARTICLE : TREE) return BOOLEAN is
      T	: TREE := D (SM_OBJ_TYPE, COMPOSANT);
    begin
      if ARTICLE.PT = P and then ARTICLE.TY = DN_RECORD and then DANS_VARIANTE (D (SM_COMP_LIST, ARTICLE), COMPOSANT, FALSE) then
        return TRUE;
      end if;
      if T /= TREE_VOID and then T.PT = P and then T.TY = DN_CONSTRAINED_ACCESS then		--| ACCES CONTRAINT : LA CONTRAINTE DU
        T := D (SM_DESIG_TYPE, T);								--| DESIGNE (bc3103a)
      end if;
      if T = TREE_VOID or else T.PT /= P then
        return FALSE;
      elsif T.TY = DN_CONSTRAINED_RECORD then
        return NOMME_DISCRIMINANT (D (SM_NORMALIZED_DSCRMT_S, T), 0);
      elsif T.TY = DN_CONSTRAINED_ARRAY then
        return NOMME_DISCRIMINANT (D (SM_INDEX_SUBTYPE_S, T), 0);
      end if;
      return FALSE;
    end COMPOSANT_DEPENDANT;

    function VARIABLE_NON_CONTRAINTE (PREFIXE : TREE) return BOOLEAN is
      T	: TREE;
      DSCRMTS	: SEQ_TYPE;
      DSCRMT	: TREE;
    begin
      if PREFIXE.PT /= P or else PREFIXE.TY not in CLASS_EXP or else not A_ATTRIBUT (SM_EXP_TYPE, PREFIXE) then
        return FALSE;
      end if;
      if PREFIXE.TY = DN_ALL then
        return FALSE;
      elsif ( PREFIXE.TY = DN_SELECTED or else PREFIXE.TY = DN_INDEXED )			--| DEREFERENCE IMPLICITE
        and then D (SM_EXP_TYPE, D (AS_NAME, PREFIXE)).PT = P
        and then GET_BASE_TYPE (D (SM_EXP_TYPE, D (AS_NAME, PREFIXE))).TY = DN_ACCESS
      then
        return FALSE;
      end if;
      if not EST_VARIABLE (PREFIXE) then
        return FALSE;
      end if;
      T := D (SM_EXP_TYPE, PREFIXE);
      if T = TREE_VOID or else T.PT /= P then
        return FALSE;
      end if;
      if PREFIXE.TY = DN_USED_OBJECT_ID and then D (SM_DEFN, PREFIXE).PT = P				--| OBJET GENERIQUE IN OUT : IL PREND LES
        and then D (SM_DEFN, PREFIXE).TY = DN_IN_OUT_ID							--| CONTRAINTES DE L'ACTUEL, SA MARQUE NE
        and then A_ATTRIBUT (XD_REGION, D (SM_DEFN, PREFIXE))						--| CONTRAINT PAS (LRM 12.1.1 ; b85003a)
        and then D (XD_REGION, D (SM_DEFN, PREFIXE)).PT = P
        and then D (XD_REGION, D (SM_DEFN, PREFIXE)).TY = DN_GENERIC_ID
      then
        T := GET_BASE_TYPE (T);
        return T.PT = P and then T.TY = DN_RECORD and then D (SM_DISCRIMINANT_S, T) /= TREE_VOID
          and then D (SM_DISCRIMINANT_S, T).PT = P and then not IS_EMPTY (LIST (D (SM_DISCRIMINANT_S, T)));
      end if;
      if T.TY /= DN_RECORD then
        return FALSE;
      end if;
      if D (SM_DISCRIMINANT_S, T) = TREE_VOID or else D (SM_DISCRIMINANT_S, T).PT /= P then
        return FALSE;
      end if;
      DSCRMTS := LIST (D (SM_DISCRIMINANT_S, T));
      if IS_EMPTY (DSCRMTS) then
        return FALSE;
      end if;
      DSCRMT := HEAD (DSCRMTS);
      return DSCRMT.PT = P and then DSCRMT.TY = DN_DSCRMT_DECL and then D (AS_EXP, DSCRMT) /= TREE_VOID;
    end VARIABLE_NON_CONTRAINTE;

  begin
    if NOM = TREE_VOID or else NOM.PT /= P then
      return FALSE;
    end if;
    case NOM.TY is
      when DN_SELECTED =>
        DESIGNATEUR := D (AS_DESIGNATOR, NOM);
        if DESIGNATEUR.PT = P and then DESIGNATEUR.TY in CLASS_DESIGNATOR
          and then D (SM_DEFN, DESIGNATEUR).PT = P and then D (SM_DEFN, DESIGNATEUR).TY = DN_COMPONENT_ID
          and then A_ATTRIBUT (SM_EXP_TYPE, D (AS_NAME, NOM))
          and then COMPOSANT_DEPENDANT (D (SM_DEFN, DESIGNATEUR), GET_BASE_TYPE (D (SM_EXP_TYPE, D (AS_NAME, NOM))))
          and then VARIABLE_NON_CONTRAINTE (D (AS_NAME, NOM))
        then
	return TRUE;
        end if;
        return DEPEND_DE_DISCRIMINANT (D (AS_NAME, NOM));
      when DN_INDEXED | DN_SLICE =>
        return DEPEND_DE_DISCRIMINANT (D (AS_NAME, NOM));
      when DN_USED_OBJECT_ID =>								--| RENOMMAGE D'UN TEL SOUS-COMPOSANT
        if D (SM_DEFN, NOM).PT = P and then D (SM_DEFN, NOM).TY = DN_VARIABLE_ID
          and then DB (SM_RENAMES_OBJ, D (SM_DEFN, NOM))
        then
	return DEPEND_DE_DISCRIMINANT (D (SM_INIT_EXP, D (SM_DEFN, NOM)));
        end if;
        return FALSE;
      when others =>
        return FALSE;
    end case;
  end DEPEND_DE_DISCRIMINANT;
      --||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
```


## `idl-sem_phase.adb`

### spécification de DEF_UTIL -- CONFORM_PARAMETER_LISTS

**Ancre**

```ada
    function  GET_DEF_IN_REGION		( ID :TREE; H :H_TYPE )		return TREE;
    procedure CHECK_UNIQUE_DEF		( SOURCE_DEF :TREE);
    procedure CHECK_CONSTANT_DEF		( SOURCE_DEF :TREE; H :H_TYPE );
    procedure CHECK_TYPE_DEF			( SOURCE_DEF :TREE; H :H_TYPE );
    function  ARE_HOMOGRAPH_HEADERS		( HEADER_1, HEADER_2 :TREE )		return BOOLEAN;
    function  IS_SAME_PARAMETER_PROFILE		( PARAM_S_1, PARAM_S_2 :TREE )	return BOOLEAN;
```

**Bloc à remplacer**

```ada
    procedure CONFORM_PARAMETER_LISTS		( PARAM_S_1, PARAM_S_2 :TREE );
```

**Bloc à insérer à la place**

```ada
    procedure CONFORM_PARAMETER_LISTS		( PARAM_S_1, PARAM_S_2 :TREE; VERIFIER_EXPRESSIONS :BOOLEAN := TRUE );
```

### spécification de REQ_UTIL -- EST_VARIABLE, DEPEND_DE_DISCRIMINANT, INCOMPLET_EN_ATTENTE

**Ancre**

```ada
    procedure REQUIRE_TYPE			( TYPE_SPEC :TREE; EXP :TREE;
					  TYPESET :in out TYPESET_TYPE );
    function  IS_NONLIMITED_TYPE		( ITEM :TREE )			return BOOLEAN;
    function  IS_LIMITED_TYPE			( ITEM :TREE )			return BOOLEAN;
    function  EST_EN_ATTENTE			( ITEM :TREE )			return BOOLEAN;		--| LOT 95 (LRM 7.4.1)
    function  EST_VARIABLE			( NOM :TREE; CONVERSION_PERMISE :BOOLEAN := FALSE;
```

**Bloc à remplacer**

```ada
					  SORTIE_PERMISE :BOOLEAN := TRUE )	return BOOLEAN;		--| LOT 96 (LRM 5.2, 6.4.1, 12.3.1)
```

**Bloc à insérer à la place**

```ada
					  SORTIE_PERMISE :BOOLEAN := TRUE;
					  CONSTANTE_PERMISE :BOOLEAN := FALSE )	return BOOLEAN;
    function  DEPEND_DE_DISCRIMINANT		( NOM :TREE )			return BOOLEAN;		--| LOT 97 (LRM 8.5, 12.3.1)
    function  INCOMPLET_EN_ATTENTE		( ITEM :TREE )			return BOOLEAN;		--| LOT 97 (LRM 3.8.1)		--| LOT 96 (LRM 5.2, 6.4.1, 12.3.1)
```

### spécification de NOD_WALK -- CORPS_DE_SOUS_UNITE

**Ancre**

```ada
--		  SB		: SB_TYPE;
		  SU		: SU_TYPE;
		end record;

    procedure WALK			( NODE :TREE; H :H_TYPE );
    procedure FINISH_PARAM_S		( DECL_S :TREE; H :H_TYPE );
```

**Bloc à insérer après l'ancre**

```ada
    CORPS_DE_SOUS_UNITE		: TREE	:= TREE_VOID;					--| LOT 97 : CORPS DE LA SOUS-UNITE COMPILEE
```

### SEM_PHASE, sous-unité -- CORPS_DE_SOUS_UNITE posé et remis

**Ancre**

```ada

      if  ALL_DECL.TY = DN_SUBUNIT  then
        ENTER_ANCESTOR_REGION( D( AS_NAME, ALL_DECL ), H );
        declare
	MARQUE	: constant INTEGER	:= MARQUE_ALLOCATION;
        begin
```

**Bloc à remplacer**

```ada
	WALK_ITEM( D( AS_SUBUNIT_BODY, ALL_DECL ), H );
```

**Bloc à insérer à la place**

```ada
	NOD_WALK.CORPS_DE_SOUS_UNITE := D( AS_SUBUNIT_BODY, ALL_DECL );
	WALK_ITEM( D( AS_SUBUNIT_BODY, ALL_DECL ), H );
	NOD_WALK.CORPS_DE_SOUS_UNITE := TREE_VOID;
```

