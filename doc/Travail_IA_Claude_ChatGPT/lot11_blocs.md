# Lot 11 — appels de sous-programmes dérivés : SUBPROGRAM_ORIGIN remonte DN_DERIVED_SUBPROG

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-utils.adb`

### SUBPROGRAM_ORIGIN — remontée des dérivations, garde de représentation (fonction CHANGE_DE_REPRESENTATION et procédure GARDE_REPRESENTATION locales)

**Ancre**

```ada
  is		---------------------
		-- LRM 8.5 : un renames de sous-programme ne declare pas un
		-- nouveau corps -- l'appel vise l'ORIGINE.  On suit la chaine
		-- SM_UNIT_DESC = DN_RENAMES_UNIT jusqu'au premier id porteur
		-- d'un vrai corps.  Meme prudence que EXCEPTION_ID_OF : la
		-- representation reelle est a confirmer au dump.
```

**Bloc à remplacer**

```ada
    RESULT	: TREE	:= DEFN;

  begin
    loop
      declare
        UD	: TREE	:= D( SM_UNIT_DESC, RESULT );
      begin
        exit when  UD = TREE_VOID  or else  UD = TREE_NIL
	or else  UD.TY /= DN_RENAMES_UNIT;

        declare
	NAME	: TREE	:= D( AS_NAME, UD );
        begin
	while  NAME.TY = DN_SELECTED  loop
	  NAME := D( AS_DESIGNATOR, NAME );
	end loop;
	RESULT := D( SM_DEFN, NAME );
        end;
```

**Bloc à insérer à la place**

```ada
		-- LRM 3.4 : un sous-programme DERIVE (SM_UNIT_DESC =
		-- DN_DERIVED_SUBPROG) est une copie sans corps de l'id parent
		-- (SM_DERIVABLE) ; son appel equivaut a celui du parent, avec
		-- conversions des parametres et du resultat entre type derive et
		-- type parent.  Representation partagee : conversions sans effet,
		-- on appelle le parent.  Sauf changement de representation
		-- (LRM 13.6) : TROU, plutot qu'un code faux en silence.
    RESULT	: TREE	:= DEFN;

		------------------------
    function	CHANGE_DE_REPRESENTATION	( T :TREE )	return BOOLEAN
    is		------------------------
		--| VRAI si le type T (vue pleine, ramenee a sa base) est un
		--| record ou une enumeration DERIVE(E) dont la representation
		--| differe de celle de son parent : clause de record propre, ou
		--| codes de litteraux propres.
      F		: TREE	:= FULL_TYPE_VIEW( T );
      P		: TREE;
      LF, LP	: SEQ_TYPE;
      XF, XP	: TREE;
    begin
      if  F.TY = DN_CONSTRAINED_RECORD  or else  F.TY = DN_ENUMERATION  then
        if  D( SM_BASE_TYPE, F ) /= TREE_VOID  and then  D( SM_BASE_TYPE, F ) /= TREE_NIL  then
	F := FULL_TYPE_VIEW( D( SM_BASE_TYPE, F ) );
        end if;
      end if;
      if  F.TY /= DN_RECORD  and then  F.TY /= DN_ENUMERATION  then
        return FALSE;
      end if;
      P := D( SM_DERIVED, F );
      if  P = TREE_VOID  or else  P = TREE_NIL  then
        return FALSE;
      end if;
      P := FULL_TYPE_VIEW( P );
      if  ( P.TY = DN_CONSTRAINED_RECORD  or else  P.TY = DN_ENUMERATION )
        and then  D( SM_BASE_TYPE, P ) /= TREE_VOID  and then  D( SM_BASE_TYPE, P ) /= TREE_NIL
      then
        P := FULL_TYPE_VIEW( D( SM_BASE_TYPE, P ) );
      end if;
      if  P.TY /= F.TY  then
        return FALSE;
      end if;

      if  F.TY = DN_RECORD  then
        return  D( SM_REPRESENTATION, F ) /= D( SM_REPRESENTATION, P );
      end if;

      LF := LIST( D( SM_LITERAL_S, F ) );
      LP := LIST( D( SM_LITERAL_S, P ) );
      while  not IS_EMPTY( LF )  and then  not IS_EMPTY( LP )  loop
        POP( LF, XF );
        POP( LP, XP );
        if  DI( SM_REP, XF ) /= DI( SM_REP, XP )  then
	return TRUE;
        end if;
      end loop;
      return FALSE;

    end	CHANGE_DE_REPRESENTATION;
	------------------------

		--------------------
    procedure	GARDE_REPRESENTATION	( DERIVE :TREE )
    is		--------------------
		--| Types des parametres et du resultat du sous-programme derive.
      SPEC	: TREE		:= D( SM_SPEC, DERIVE );
      DECL_S	: SEQ_TYPE	:= LIST( D( AS_PARAM_S, SPEC ) );
      DECL	: TREE;
      ID_S	: SEQ_TYPE;
      ID		: TREE;
      MARQUE	: TREE;
    begin
      while  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        ID_S := LIST( D( AS_SOURCE_NAME_S, DECL ) );
        while  not IS_EMPTY( ID_S )  loop
	POP( ID_S, ID );
	if  CHANGE_DE_REPRESENTATION( D( SM_OBJ_TYPE, ID ) )  then
	  TROU( "appel de sous-programme derive avec changement de representation (LRM 13.6)", DERIVE );
	end if;
        end loop;
      end loop;

      if  SPEC.TY = DN_FUNCTION_SPEC  then
        MARQUE := D( AS_NAME, SPEC );
        if  MARQUE.TY = DN_USED_NAME_ID
	and then  D( SM_DEFN, MARQUE ).TY in CLASS_TYPE_NAME
	and then  CHANGE_DE_REPRESENTATION( D( SM_TYPE_SPEC, D( SM_DEFN, MARQUE ) ) )
        then
	TROU( "appel de fonction derivee avec changement de representation (LRM 13.6)", DERIVE );
        end if;
      end if;

    end	GARDE_REPRESENTATION;
	--------------------

  begin
    loop
      declare
        UD	: TREE	:= D( SM_UNIT_DESC, RESULT );
      begin
        exit when  UD = TREE_VOID  or else  UD = TREE_NIL
	or else  ( UD.TY /= DN_RENAMES_UNIT  and then  UD.TY /= DN_DERIVED_SUBPROG );

        if  UD.TY = DN_DERIVED_SUBPROG  then
	GARDE_REPRESENTATION( RESULT );
	RESULT := D( SM_DERIVABLE, UD );								--| le parent (lui-meme derive ou renomme : on boucle)

        else
	declare
	  NAME	: TREE	:= D( AS_NAME, UD );
	begin
	  while  NAME.TY = DN_SELECTED  loop
	    NAME := D( AS_DESIGNATOR, NAME );
	  end loop;
	  RESULT := D( SM_DEFN, NAME );
	end;
        end if;
```

