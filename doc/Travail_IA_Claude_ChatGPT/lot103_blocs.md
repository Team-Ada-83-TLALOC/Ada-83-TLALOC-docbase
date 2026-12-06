# Lot 103 : reprise après erreur de syntaxe, en vérification seule (PAR_PHASE)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `idl-par_phase.adb`

### PARSE_COMPILATION : variables de reprise, ACCEPTE, REPRENDRE

**Ancre**

```ada
    AP			: INTEGER;
    ACTION		: INTEGER;
    ASYM			: AC_BYTE;
    NBR_OF_SYLS		: NATURAL;								--| NUMBER OF SYLLABLES TO BE POPPED
    ZERO_BYTE		:constant AC_BYTE			:= 0;

```

**Bloc à insérer après l'ancre**

```ada
	--| LOT 102 : REPRISE APRES ERREUR DE SYNTAXE, EN VERIFICATION SEULE.  APRES LA PREMIERE ERREUR, L'ARBRE
	--| N'EST PLUS CONSTRUIT (PILE SEMANTIQUE FIGEE, PAS D'ANALYSE SEMANTIQUE ENSUITE) ; L'ANALYSE CONTINUE POUR
	--| SIGNALER LES ERREURS SUIVANTES.  PAS DE CHANGEMENT DE GRAMMAIRE NI DE TABLES.
    EN_REPRISE		: BOOLEAN				:= FALSE;				--| UNE ERREUR A ETE VUE
    DEPUIS_REPRISE		: NATURAL				:= 0;					--| LEXEMES DEPLACES DEPUIS LA REPRISE
    SEUIL_SIGNAL		:constant				:= 3;					--| EN DECA : ERREUR EN CASCADE, TUE
    POS_REPRISE		: TREE				:= TREE_VOID;				--| LEXEME DE LA DERNIERE REPRISE
    PILE_BORNE		: array( 1 .. STACK_MAX ) of POSITIVE;					--| ETATS DE LA PILE A LA BORNE (AVANT
											--| LES REDUCTIONS PAR DEFAUT QU'UN
											--| LEXEME FAUTIF A DECLENCHEES)
    BORNE			: INTEGER				:= 1;					--| NIVEAU DE PILE DE LA LISTE (DECLARATIONS,
    DERNIER_LEX		: LEX_TYPE				:= LT_SEMICOLON;			--| INSTRUCTIONS...) OU COMMENCE LA CONSTRUCTION
											--| COURANTE : POSE AU DEPLACEMENT D'UN LEXEME
											--| QUI SUIT ";", BEGIN, IS, THEN, ELSE, LOOP...
    FINI			: BOOLEAN				:= FALSE;


				-------
    function			ACCEPTE		( S : POSITIVE )	return BOOLEAN
    is				-------
	--| L'ETAT S A-T-IL UNE ACTION EXPLICITE (NON ERREUR) POUR LE LEXEME COURANT ?  UNE REDUCTION PAR DEFAUT
	--| NE COMPTE PAS : ELLE ACCEPTERAIT N'IMPORTE QUEL LEXEME.
      P			: INTEGER	:= GRMR_TBL.GRMR.ST_TBL( S );
      SYM			: AC_BYTE;
    begin
      if  P <= 0  then
        return FALSE;
      end if;
      loop
        SYM := GRMR_TBL.GRMR.AC_SYM( P );
        if  SYM = ZERO_BYTE  then
	return FALSE;
        end if;
        if  SYM = LEX_TYPE'POS( TOKENSYM )  then
	return GRMR_TBL.GRMR.AC_TBL( P ) /= 0;
        end if;
        P := P + 1;
      end loop;
    end	ACCEPTE;
	-------


				--------
    procedure			REPRENDRE
    is				--------
	--| SAUTER LES LEXEMES JUSQU'APRES UN ";" OU JUSQU'A UN MOT CLE DE STRUCTURE (BEGIN, END, EXCEPTION,
	--| ELSE, ELSIF, WHEN, PRIVATE), PUIS DEPILER JUSQU'A UN ETAT QUI ACCEPTE LE LEXEME COURANT.  SI AUCUN
	--| ETAT NE L'ACCEPTE, LE LEXEME EST SAUTE ET L'ON RECOMMENCE.  UNE ERREUR SUR LE LEXEME MEME DE LA
	--| REPRISE PRECEDENTE, SANS AUCUN DEPLACEMENT ENTRE LES DEUX, FAIT D'ABORD SAUTER CE LEXEME.
    begin
      for  K in 1 .. BORNE  loop									--| PILE REMISE A LA BORNE : LES
        STACK( K ).STATE := PILE_BORNE( K );								--| REDUCTIONS PAR DEFAUT ONT PU
      end loop;											--| DEPILER LA LISTE OU L'ERREUR
      SP := BORNE;											--| EST APPARUE (bc1202e)
      if  DEPUIS_REPRISE = 0  and then  SOURCEPOS = POS_REPRISE  and then  LTYPE /= LT_END_MARK  then
        GET_TOKEN;
      end if;
      loop
        loop
	exit when  LTYPE = LT_END_MARK;
	if  LTYPE = LT_SEMICOLON  then
	  GET_TOKEN;
	  exit;
	end if;
	exit when  LTYPE = LT_BEGIN  or else  LTYPE = LT_END  or else  LTYPE = LT_EXCEPTION
		or else  LTYPE = LT_ELSE  or else  LTYPE = LT_ELSIF  or else  LTYPE = LT_WHEN
		or else  LTYPE = LT_PRIVATE;
	GET_TOKEN;
        end loop;
        if  LTYPE = LT_END_MARK  then
	FINI := TRUE;
	return;
        end if;
        for  K in reverse 1 .. SP  loop
	if  ACCEPTE( STACK( K ).STATE )  then
	  SP := K;
	  BORNE := K;
	  for  J in 1 .. K  loop
	    PILE_BORNE( J ) := STACK( J ).STATE;
	  end loop;
	  STATE := STACK( K ).STATE;
	  DEPUIS_REPRISE := 0;
	  POS_REPRISE := SOURCEPOS;
	  return;
	end if;
        end loop;
        GET_TOKEN;
      end loop;
    end	REPRENDRE;
	--------

```

### PARSE_COMPILATION, initialisation (PILE_BORNE)

**Ancre**

```ada
  begin
    LTYPE	    := LT_END_MARK;										--| INITIALISER A LIGNE VIDE
    SOURCEPOS := TREE_VOID;										--| INITIALISER LA POSITION SOURCE A VIDE
    GET_TOKEN;											--| ALLER CHERCHER UN LEXEME

    STACK( 1 ).STATE  := 1;
```

**Bloc à insérer après l'ancre**

```ada
    PILE_BORNE( 1 )   := 1;										--| LOT 102 : BORNE INITIALE
```

### PARSE_COMPILATION, deplacement (BORNE, pile semantique figee, fin de texte)

**Ancre**

```ada
	else
	  DEBUG_PRINT( TOKEN_STRING );
	end if;
        end if;

					-- ADD TO SEMANTIC STACK IF THIS TOKEN HAS SEMANTICS
```

**Bloc à remplacer**

```ada
        if  LTYPE in LT_WITH_SEMANTICS  then
	if  LTYPE = LT_NUMERIC_LIT  then
	  AUXA := ( TOKEN_ELMT, SOURCEPOS, STORE_TEXT( TOKEN_STRING ) );
	else
	  AUXA := ( TOKEN_ELMT, SOURCEPOS, STORE_SYM( TOKEN_STRING ) );
	end if;
	PUSH_AUXA_NODE;
        end if;

        if  LTYPE = LT_END_MARK  then									--| ARRIVE EN FIN DE COMPILATION
```

**Bloc à insérer à la place**

```ada
        if  DERNIER_LEX = LT_SEMICOLON  or else  DERNIER_LEX = LT_BEGIN  or else  DERNIER_LEX = LT_IS		--| LOT 102 : DEBUT D'UNE CONSTRUCTION
	or else  DERNIER_LEX = LT_THEN  or else  DERNIER_LEX = LT_ELSE  or else  DERNIER_LEX = LT_LOOP		--| DANS UNE LISTE
	or else  DERNIER_LEX = LT_DO  or else  DERNIER_LEX = LT_PRIVATE  or else  DERNIER_LEX = LT_DECLARE
	or else  DERNIER_LEX = LT_RECORD  or else  DERNIER_LEX = LT_GENERIC  or else  DERNIER_LEX = LT_ARROW
        then
	BORNE := SP;
	for  K in 1 .. SP  loop
	  PILE_BORNE( K ) := STACK( K ).STATE;
	end loop;
        end if;
        DERNIER_LEX := LTYPE;
        if  EN_REPRISE  then										--| LOT 102 : PLUS D'ARBRE
	DEPUIS_REPRISE := DEPUIS_REPRISE + 1;
        elsif  LTYPE in LT_WITH_SEMANTICS  then
	if  LTYPE = LT_NUMERIC_LIT  then
	  AUXA := ( TOKEN_ELMT, SOURCEPOS, STORE_TEXT( TOKEN_STRING ) );
	else
	  AUXA := ( TOKEN_ELMT, SOURCEPOS, STORE_SYM( TOKEN_STRING ) );
	end if;
	PUSH_AUXA_NODE;
        end if;

        if  LTYPE = LT_END_MARK  and then  EN_REPRISE  then							--| LOT 102 : PAS D'ARBRE A SAUVER
	exit;
        elsif  LTYPE = LT_END_MARK  then									--| ARRIVE EN FIN DE COMPILATION
```

### PARSE_COMPILATION, erreur de syntaxe (signalement, REPRENDRE)

**Ancre**

```ada
        STACK( SP ).STATE    := ACTION;
        STACK( SP ).SRCPOS   := SOURCEPOS;
        STACK( SP+1 ).SRCPOS := SOURCEPOS;
        GET_TOKEN;

      elsif  ACTION = 0  then										--| ERREUR DE SYNTAXE
```

**Bloc à remplacer**

```ada
        ERROR( SOURCEPOS, "ERREUR DE SYNTAXE - " & SLINE.BDY( F_COL..E_COL ) );					--| INSERE UN NOEUD ERREUR ET AFFICHE UN MESSAGE
        exit;

      else
					-- SEMANTIC AND REDUCE ACTIONS
        NODE_CREATED := FALSE;
        loop

	if  ACTION > -10000  then  -- TRANSFER TO SEMANTIC ACTION TABLE
	  AP := - ACTION; -- TRANSFER IN TABLE
	  if  DEBUG_PARSE  then PUT_LINE( "@PC3 XFER AP=" & INTEGER'IMAGE( AP ) ); end if;
	  loop
	    ACTION := INTEGER( GRMR_TBL.GRMR.AC_TBL( AP ) );
	    exit when  ACTION <= 0;
	    BUILD_TREE( ACTION, AP );									--| CONSTRUCTION DE L ARBRE INCREMENTE AP EN INTERNE
```

**Bloc à insérer à la place**

```ada
        if  not EN_REPRISE												--| LOT 102 : LES SUIVANTES AUSSI,
	or else  ( DEPUIS_REPRISE >= SEUIL_SIGNAL  and then  LTYPE /= LT_END_MARK				--| SAUF CASCADE IMMEDIATE, OU SUR
		 and then  not ( LTYPE = LT_END  and then  DERNIER_LEX = LT_SEMICOLON )			--| UN "END" QUI SUIT ";" ET SUR LE
		 and then  DERNIER_LEX /= LT_END )							--| NOM QUI SUIT "END" (IMBRICATION
        then													--| PERDUE PAR LA REPRISE)
	ERROR( SOURCEPOS, "ERREUR DE SYNTAXE - " & SLINE.BDY( F_COL..E_COL ) );
        end if;
        EN_REPRISE := TRUE;
        REPRENDRE;
        exit when  FINI;

      else
					-- SEMANTIC AND REDUCE ACTIONS
        NODE_CREATED := FALSE;
        loop

	if  ACTION > -10000  then  -- TRANSFER TO SEMANTIC ACTION TABLE
	  AP := - ACTION; -- TRANSFER IN TABLE
	  if  DEBUG_PARSE  then PUT_LINE( "@PC3 XFER AP=" & INTEGER'IMAGE( AP ) ); end if;
	  loop
	    ACTION := INTEGER( GRMR_TBL.GRMR.AC_TBL( AP ) );
	    exit when  ACTION <= 0;
	    if  EN_REPRISE  then									--| LOT 102 : ACTION SEMANTIQUE SAUTEE
	      if  GRMR_OP'VAL( ACTION / 1000 ) = G_INFIX  or else  GRMR_OP'VAL( ACTION / 1000 ) = G_UNARY  then
	        AP := AP + 1;										--| (OPERANDE DE MAKE_FCN_NODE)
	      end if;
	      AP := AP + 1;
	    else
	      BUILD_TREE( ACTION, AP );									--| CONSTRUCTION DE L ARBRE INCREMENTE AP EN INTERNE
	    end if;
```

### PARSE_COMPILATION, reduction (actions semantiques sautees)

**Ancre**

```ada
	  if  DEBUG_PARSE  then
	    PUT_LINE( "@PC4 RED NBR=" & INTEGER'IMAGE( NBR_OF_SYLS ) & " RULE=" & INTEGER'IMAGE( ACTION )
		& " SP=" & INTEGER'IMAGE( SP ) & " SSITOP=" & INTEGER'IMAGE( SSITOP ) );
	  end if;
	  SP := SP - NBR_OF_SYLS; -- POP THE STACK
	  STATE := STACK( SP ).STATE;
```

**Bloc à remplacer**

```ada
	  SEMSTAK( SSITOP ).SPOS := STACK( SP+1 ).SRCPOS;
	  if  NODE_CREATED  and then  SEMSTAK( SSITOP ).KIND = NODE_ELMT
```

**Bloc à insérer à la place**

```ada
	  if  EN_REPRISE  then										--| LOT 102 : PILE SEMANTIQUE FIGEE
	    null;
	  else
	  SEMSTAK( SSITOP ).SPOS := STACK( SP+1 ).SRCPOS;
	  end if;
	  if  not EN_REPRISE  and then  NODE_CREATED  and then  SEMSTAK( SSITOP ).KIND = NODE_ELMT
```

