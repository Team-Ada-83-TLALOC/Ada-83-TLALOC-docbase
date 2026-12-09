# Tasking E5

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `acvc_campagne/LISEZMOI.md`

### `en tete`

**Ancre**

```ada
(rien)
```

**Bloc à remplacer**

```ada
# Campagne ACVC 1.11 pour TLALOC (tests C, hors tasking)
```

**Bloc à insérer à la place**

```ada
# Campagne ACVC 1.11 pour TLALOC (tests C, tasking compris)
```

### `en tete`

**Ancre**

```ada
| `--verdicts COMPIL_PLANTE,TROU` | ne relancer que les tests ayant ces verdicts (après une correction) |
| `--refaire` | ignorer `resultats.tsv` et tout relancer |
| `--garder` | conserver les répertoires de travail (FINC, .fas, exécutables) |
```

**Bloc à insérer après l'ancre**

```ada
| `--tasking oui\|non\|seuls` | tests du tasking : lancés avec les autres (défaut), écartés avec le verdict `TASKING`, ou lancés seuls |
| `--delai-exec-tasking 400` | délai d'exécution, en secondes, d'un test du tasking (seize tests demandent de 60 à 240 s) |
```

### `en tete`

**Ancre**

```ada
| COMPIL_PLANTE | le compilateur lève hors TROU ; le détail donne le site T1 |
| BIND_KO, CODE_KO | échec du lieur ou de TARGET_CODE |
| EXEC_EXCEPTION, EXEC_PLANTE, EXEC_DELAI | exception non rattrapée, signal, délai dépassé à l'exécution |
```

**Bloc à remplacer**

```ada
| TASKING, RETIRE, NON_SUBSTITUE | non lancés : tasking, retiré par l'AVO (wdrwn83.txt), `.tst` ou dépendance à SPPRT13 (MACROSUB requis) |
```

**Bloc à insérer à la place**

```ada
| TASKING, RETIRE, NON_SUBSTITUE | non lancés : tasking (sous `--tasking non` seulement), retiré par l'AVO (wdrwn83.txt), `.tst` ou dépendance à SPPRT13 (MACROSUB requis) |
```


## `acvc_campagne/campagne_acvc.py`

### `inventaire`

**Ancre**

```ada
		prepare_base( os.path.join( c, "t1_bin" ), exe, os.path.join( c, "base_t1" ), a.acvc )


```

**Bloc à remplacer**

```ada
def inventaire( acvc, chapitres, motif, serie = 'c' ):
```

**Bloc à insérer à la place**

```ada
def inventaire( acvc, chapitres, motif, serie = 'c', tasking = 'oui' ):
```

### `inventaire`

**Ancre**

```ada
		if nom in retires:
			t[ 'statut' ] = 'RETIRE'
		elif any( RE_TASKING.search( code_sans_commentaires( x ) ) for x in textes ):
```

**Bloc à remplacer**

```ada
			t[ 'statut' ] = 'TASKING'
		elif any( p.endswith( '.tst' ) and macros_manquantes( x ) for ( _, _, p ), x in zip( t[ 'fichiers' ], textes ) ) \
		     or any( re.search( r'\bWITH\s+SPPRT13', x, re.I ) for x in textes ) and macros_manquantes( SPPRT13_TST ):
			t[ 'statut' ] = 'NON_SUBSTITUE'
		t[ 'principal' ] = unite_principale( t, textes )
```

**Bloc à insérer à la place**

```ada
			t[ 'tasking' ] = True						# lot E5 : lance, avec son propre delai d'execution
			if tasking == 'non':  t[ 'statut' ] = 'TASKING'
		elif any( p.endswith( '.tst' ) and macros_manquantes( x ) for ( _, _, p ), x in zip( t[ 'fichiers' ], textes ) ) \
		     or any( re.search( r'\bWITH\s+SPPRT13', x, re.I ) for x in textes ) and macros_manquantes( SPPRT13_TST ):
			t[ 'statut' ] = 'NON_SUBSTITUE'
		t[ 'principal' ] = unite_principale( t, textes )
		if tasking == 'seuls' and not t.get( 'tasking' ):  continue		# lot E5 : le seul chapitre 9 (et ses voisins)
```

### `lance_un`

**Ancre**

```ada
			else:
				patch_memsz( x, a.reserve_test )
				os.chmod( x, 0o755 )
```

**Bloc à remplacer**

```ada
				verdict, detail = execute( x, exec_dir or w, a.delai_exec, journal )
```

**Bloc à insérer à la place**

```ada
				delai = a.delai_exec_tasking if t.get( 'tasking' ) else a.delai_exec
				verdict, detail = execute( x, exec_dir or w, delai, journal )
```

### `cmd_lance`

**Ancre**

```ada
	c = os.path.abspath( a.campagne )
	verifie_base( c, a )
	for d in ( "travail", "journaux" ):  os.makedirs( os.path.join( c, d ), exist_ok = True )
```

**Bloc à remplacer**

```ada
	tests = inventaire( a.acvc, a.chapitres.split( ',' ) if a.chapitres else None, a.motif, a.serie )
```

**Bloc à insérer à la place**

```ada
	tests = inventaire( a.acvc, a.chapitres.split( ',' ) if a.chapitres else None, a.motif, a.serie, a.tasking )
```

### `main`

**Ancre**

```ada
	p.add_argument( "--jobs", type = int, default = os.cpu_count() or 1 )
	p.add_argument( "--delai-compil", type = int, default = 60 )
	p.add_argument( "--delai-exec", type = int, default = 20 )
```

**Bloc à insérer après l'ancre**

```ada
	p.add_argument( "--delai-exec-tasking", type = int, default = 400, help = "lot E5 : tests a taches (DELAY, attentes)" )
	p.add_argument( "--tasking", default = "oui", choices = [ "oui", "non", "seuls" ],
			help = "lot E5 : oui = tests a taches lances (defaut) ; non = verdict TASKING, non lances ; seuls = eux seuls" )
```


## `bin/tasking.adb`

### `REVEILLER_ECHEANCES`

**Ancre**

```ada
          RETIRER_DE_FILE( T );
        end if;
        RECHAUFFER( T, ECHEANCE_ATTEINTE );								-- la retire de la chaine
```

**Bloc à insérer après l'ancre**

```ada
        RETIRER_HORLOGE( T );										-- meme si elle n'etait pas froide
```

### `ACTIVER`

**Ancre**

```ada
      S := PREC;
    end loop;
    MOI.ECHEC := FALSE;
```

**Bloc à insérer après l'ancre**

```ada
    S := T;												-- lot E5 : un corps pas encore elabore
    while  S /= null  loop										-- (LRM 3.9(8)) : PROGRAM_ERROR, et aucune
      if  S.STATUT = NON_ACTIVEE  then									-- tache de la liste n'est activee (c39008c)
        declare
          P	: PATRON_DE_TACHE;
          for P use at S.PATRON;
        begin
          if  P.CORPS = 0  then
            SANS_CORPS := TRUE;
          end if;
        end;
      end if;
      S := S.A_ACTIVER;
    end loop;
```

### `ACTIVER`

**Ancre**

```ada
          P	: PATRON_DE_TACHE;
          for P use at T.PATRON;
        begin
```

**Bloc à remplacer**

```ada
          if  P.CORPS = 0  then									-- corps pas encore elabore (LRM 3.9(8)) :
            SANS_CORPS  := TRUE;									-- la tache ne s'executera pas
```

**Bloc à insérer à la place**

```ada
          if  SANS_CORPS  then									-- la tache ne s'executera pas
```


## `src/ada_comp/idl-lib_phase.adb`

### `CHARGER_SOUS_UNITES`

**Ancre**

```ada
      RESTE := LIST( D( AS_ITEM_S, D( AS_BODY, ALL_DECL ) ) );
      while  not IS_EMPTY( RESTE )  loop
        POP( RESTE, ITEM );
```

**Bloc à remplacer**

```ada
        if  ( ITEM.TY = DN_SUBPROGRAM_BODY  or else  ITEM.TY = DN_PACKAGE_BODY )
```

**Bloc à insérer à la place**

```ada
        if  ( ITEM.TY = DN_SUBPROGRAM_BODY  or else  ITEM.TY = DN_PACKAGE_BODY
	    or else  ( ITEM.TY = DN_TASK_BODY  and then  TOUTES ) )					--| tasking E5 : task body T is separate;
```


## `src/expander/expander-declarations-types_decls.adb`

### `CODE_TYPE_DECL`

**Ancre**

```ada
		& PRINT_NAME( D( LX_SYMREP, TYPE_NAME ) ) & " (deferred to full type)" );
      end if;

```

**Bloc à insérer après l'ancre**

```ada
    elsif  TYPE_SPEC.TY = DN_TASK_SPEC  then								--| tasking E5 : type derive d'un type tache
      TACHES.CODE_TYPE_DERIVE( TYPE_NAME );

```


## `src/expander/expander-declarations.adb`

### `CODE_OUT`

**Ancre**

```ada
	    PUT_LINE( tab & "LA" & tab & ", 8" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "__u" );

```

**Bloc à insérer après l'ancre**

```ada
	  elsif  ( SRC_TYPE.TY = DN_ARRAY  or else  SRC_TYPE.TY = DN_CONSTRAINED_ARRAY )		--| tasking E5 (c85005e, c85006a) : tableau
	    and then  not ( NAME.TY = DN_USED_OBJECT_ID						--| designe par un nom quelconque (P.all, R.C,
			and then  ( D( SM_DEFN, NAME ).TY = DN_VARIABLE_ID				--| A (I), F (X)) : ses bornes sont celles de
				  or else  D( SM_DEFN, NAME ).TY = DN_CONSTANT_ID			--| l'objet, dans le doublet de l'operande, non
				  or else  D( SM_DEFN, NAME ).TY in CLASS_PARAM_NAME ) )		--| celles du type qui le nomme
	  then
	    PUT_LINE( "VAR " & SRC_STR & "_disp, Q" );
	    PUT_LINE( "VAR " & SRC_STR & "__u, Q" );
	    EXPRESSIONS.CODE_ARRAY_OPERAND( NAME, SRC_STR & "__ren", D( SM_OBJ_TYPE, SOURCE_NAME ) );
	    PUT_LINE( tab & "DUP" );
	    PUT_LINE( tab & "LA" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "_disp" );
	    PUT_LINE( tab & "LA" & tab & ", 8" );
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & SRC_STR & "__u" );

```

### `CODE_SUBPROG_ENTRY_DECL` … `CODE_OUT`

**Ancre**

```ada
    CODI.NO_SUBP_PARAMS := SAVE_NO_SUB_PARAM;
    CODI.OUTPUT_CODE := SAVE_OUTPUT_CODE;

```

**Bloc à insérer après l'ancre**

```ada
    if  D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ).TY = DN_RENAMES_UNIT  and then  SAVE_OUTPUT_CODE  then	--| tasking E5 : procedure P renames T.E; la tache
      TACHES.CODE_RENOMMAGE_D_ENTREE( SUBPROG_ENTRY_DECL );						--| et l'indice sont evalues ici (LRM 8.5)
    end if;

```


## `src/expander/expander-expressions-agregats.adb`

### `AGREGATS`

**Ancre**

```ada


				-------------------
```

**Bloc à remplacer**

```ada
  procedure			CODE_AGGREGATE_INFO	( AGGREGATE, TYPE_SPEC :TREE;  INFO :STRING )
  is				-------------------
```

**Bloc à insérer à la place**

```ada
  procedure			CODE_AGGREGATE_INFO	( AGGREGATE, TYPE_SPEC :TREE;  INFO :STRING;
							  PATRON :BOOLEAN := TRUE )
  is				-------------------
	--| Tasking E5 (c85006a) : PATRON faux, INFO porte les bornes d'un OBJET d'un type non contraint
	--| (formel, renommage), cible de l'affectation de l'agregat.
```

### `AGREGATS`

**Ancre**

```ada
    C.INFO_VAR( 1 .. INFO'LENGTH ) := INFO;
    C.INFO_LEN := INFO'LENGTH;
    C.INFO_CTX := TRUE;
```

**Bloc à remplacer**

```ada
    C.INFO_PATRON := TRUE;
```

**Bloc à insérer à la place**

```ada
    C.INFO_PATRON := PATRON;
```


## `src/expander/expander-expressions-allocateurs.adb`

### `ALLOUER_EN_TETE_CONTRAINT` … `ALLOCATEURS`

**Ancre**

```ada
    PUT_LINE( tab & "LI" & tab & IMAGE( H ) );
    PUT_LINE( tab & "ADD" );									-- @donnees

```

**Bloc à insérer après l'ancre**

```ada
    if  TACHES.CONTIENT_DES_TACHES( DESIG )  and then  not DECLARATIONS.EST_TABLEAU_DYNAMIQUE( DESIG )  then	--| tasking E5 (LRM 4.8, c85006e) :
      declare											--| new T (1 .. N), composants taches
        OBJ	:constant STRING	:= "__INI" & NEW_LABEL;						--| crees (les autres restent a zero)
        LEN	:constant STRING	:= OBJ & "_L";
      begin
        PUT_LINE( "VAR " & OBJ & ", Q" );
        PUT_LINE( "VAR " & LEN & ", Q" );
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & OBJ );
        PUT_LINE( tab & "LD" & tab & LVL & ", __ASIZ" & N );
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
        PUT_LINE( tab & "SA" & tab & LVL & ", " & LEN );
        DECLARATIONS.CODE_INIT_IMPLICITE_TABLEAU( DESIG, OBJ, LEN );
      end;
    end if;

```

### `SUBTYPE_ALLOCATOR`

**Ancre**

```ada
        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
        PUT_LINE( tab & "DIV" );
        ALLOUER;
```

**Bloc à remplacer**

```ada
        D( CD_LEVEL, DESIG_TYPE, TREE_VIRGIN );							--| a refaire a chaque codage du noeud
      end;

```

**Bloc à insérer à la place**

```ada
        if  TACHES.CONTIENT_DES_TACHES( DESIG_TYPE )							--| tasking E5 (LRM 4.8) : les taches composantes
	and then  not DECLARATIONS.EST_TABLEAU_DYNAMIQUE( DESIG_TYPE )				--| sont creees
        then
	declare
	  OBJ	:constant STRING	:= "__INI" & NEW_LABEL;
	  LEN	:constant STRING	:= OBJ & "_L";
	begin
	  PUT_LINE( "VAR " & OBJ & ", Q" );
	  PUT_LINE( "VAR " & LEN & ", Q" );
	  PUT_LINE( tab & "DUP" );								-- @donnees (reste : valeur d'acces)
	  PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & OBJ );
	  PUT_LINE( tab & "LD" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & NOM & ".SIZ__" );
	  PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	  PUT_LINE( tab & "DIV" );
	  PUT_LINE( tab & "SA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", " & LEN );
	  DECLARATIONS.CODE_INIT_IMPLICITE_TABLEAU( DESIG_TYPE, OBJ, LEN );
	end;
        end if;
        D( CD_LEVEL, DESIG_TYPE, TREE_VIRGIN );							--| a refaire a chaque codage du noeud
      end;

    elsif  DESIG_TYPE.TY = DN_ENUMERATION  then							--| tasking E5 (c87b41a) : NEW CHARACTER, NEW E :
												--| un type enumere n'a pas de cellule SIZ__ ;
												--| taille d'un composant
      PUT_LINE( tab & "LI" & tab & IMAGE( ( COMP_SIZE_BITS( DESIG_TYPE ) + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) );
      ALLOUER;

```


## `src/expander/expander-expressions-attributs.adb`

### `CODE_FIRST_LAST`

**Ancre**

```ada
		NUM_DIM := DI( SM_VALUE, DIM_EXP );
	        end if;

```

**Bloc à insérer après l'ancre**

```ada
	        CODE_EXP( PREFIX_NAME );								--| tasking E5 (LRM 4.1(10), c41401a) : prefixe
	        CONTROLE_ACCES_NUL;									--| d'acces, dereference implicite :
	        PUT_LINE( tab & "DROP" );								--| CONSTRAINT_ERROR s'il est nul

```

### `CODE_LENGTH`

**Ancre**

```ada
	        NUM_DIM := DI( SM_VALUE, DIM_EXP );
	      end if;

```

**Bloc à insérer après l'ancre**

```ada
	      CODE_EXP( PREFIX_NAME );								--| tasking E5 (LRM 4.1(10), c41401a) : prefixe
	      CONTROLE_ACCES_NUL;									--| d'acces nul, CONSTRAINT_ERROR
	      PUT_LINE( tab & "DROP" );

```

### `CODE_SIZE`

**Ancre**

```ada
      elsif  PREFIX_DEFN.TY in CLASS_OBJECT_NAME  then
        TYPE_SPEC := D( SM_OBJ_TYPE, PREFIX_DEFN );

```

**Bloc à insérer après l'ancre**

```ada
      elsif  PREFIX_NAME.TY = DN_ALL  then								--| tasking E5 (c87b26b) : P.ALL'SIZE, F.ALL'SIZE :
        CODE_EXP( D( AS_NAME, PREFIX_NAME ) );								--| le prefixe est evalue (appel, acces nul),
        CONTROLE_ACCES_NUL;										--| la taille est celle du sous-type designe
        PUT_LINE( tab & "DROP" );
        TYPE_SPEC := D( SM_EXP_TYPE, PREFIX_NAME );

```


## `src/expander/expander-expressions-conversions.adb`

### `CODE_CONVERSION`

**Ancre**

```ada
	  CODE_RANGE_CHECK( D( SM_EXP_TYPE, CONVERSION ) );						--| vue complete, est la base ; c46054a)
	end if;

```

**Bloc à insérer après l'ancre**

```ada
        when DN_TASK_SPEC =>										--| tasking E5 : entre un type tache et son derive,
	null;											--| identite sur la valeur (LRM 4.6)

```

### `CODE_TYPE_MEMBERSHIP`

**Ancre**

```ada
      TS := FULL_TYPE_VIEW( TS );									--| vue complete (pas un sous-type d'acces)
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  TS.TY = DN_TASK_SPEC  then									--| tasking E5 : marque d'un type tache, toujours
      CODE_EXP( EXP );											--| vrai ; l'operande est evalue
      PUT_LINE( tab & "DROP" );
      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( BOOLEAN'POS( OP.TY /= DN_NOT_IN ) ) );
      return;
    end if;

```


## `src/expander/expander-expressions.adb`

### `AGREGATS`

**Ancre**

```ada

    procedure CODE_AGGREGATE		( AGGREGATE, TYPE_SPEC :TREE;
					  DST_SLICE_RANGE :TREE := TREE_VOID );
```

**Bloc à remplacer**

```ada
    procedure CODE_AGGREGATE_INFO		( AGGREGATE, TYPE_SPEC :TREE;  INFO :STRING );		--| lot 93
```

**Bloc à insérer à la place**

```ada
    procedure CODE_AGGREGATE_INFO		( AGGREGATE, TYPE_SPEC :TREE;  INFO :STRING;		--| lot 93
					  PATRON :BOOLEAN := TRUE );
```

### `ALLOCATEURS`

**Ancre**

```ada
  end	CODE_AGGREGATE;

			-------------------
```

**Bloc à remplacer**

```ada
  procedure		CODE_AGGREGATE_INFO	( AGGREGATE, TYPE_SPEC :TREE;  INFO :STRING )	--| lot 93
  is			-------------------
  begin
    AGREGATS.CODE_AGGREGATE_INFO( AGGREGATE, TYPE_SPEC, INFO );
```

**Bloc à insérer à la place**

```ada
  procedure		CODE_AGGREGATE_INFO	( AGGREGATE, TYPE_SPEC :TREE;  INFO :STRING;	--| lot 93
					  PATRON :BOOLEAN := TRUE )
  is			-------------------
  begin
    AGREGATS.CODE_AGGREGATE_INFO( AGGREGATE, TYPE_SPEC, INFO, PATRON );
```

### `CODE_USED_NAME_ID`

**Ancre**

```ada
	end;
        end if;

```

**Bloc à insérer après l'ancre**

```ada
      elsif DEFN.TY = DN_VARIABLE_ID then								--| tasking E5 : le nom d'une tache simple,
        CODE_VC_ID( DEFN );										--| dans son corps (T.E, ABORT T, P( T ))

      elsif DEFN.TY in CLASS_TYPE_NAME then								--| celui d'un type tache, dans son corps :
        TACHES.CODE_NOM_D_UNITE( DEFN );								--| la tache qui l'execute (LRM 9.1(4))

```

### `CODE_USED_OBJECT_ID`

**Ancre**

```ada
	  PUT_LINE( PRINT_NAME( D( LX_SYMREP, DEFN ) ) );
	end if;

```

**Bloc à insérer après l'ancre**

```ada
    when CLASS_TYPE_NAME			=> TACHES.CODE_NOM_D_UNITE( DEFN );				--| tasking E5 : type tache nomme dans son corps

```

### `PROCESS_DESIGNATOR`

**Ancre**

```ada
      end if;
    end if;
  end;
```

**Bloc à insérer après l'ancre**

```ada
        elsif  DESIGNATOR_DEFN.TY = DN_ITERATION_ID  and then  IS_SOURCE  then				--| tasking E5 (c41307d) : L.I, parametre de la
	CODE_USED_OBJECT_ID( DESIGNATOR );								--| boucle L ; rien n'etait empile

```

### `CODE_OBJECT_ADDRESS`

**Ancre**

```ada
	REGIONS_PATH( DEFN );
	PUT_LINE( DEFN_STR & "_disp" );

```

**Bloc à insérer après l'ancre**

```ada
        elsif  DEFN.TY = DN_ITERATION_ID  then								--| tasking E5 (c85004b) : X : T renames I,
	PUT_LINE( tab & "LVA" & tab & IMAGE( DEFN_LVL ) & ", " & DEFN_STR					--| I parametre de boucle : sa cellule, du
		  & LABEL_STR( LABEL_TYPE( DI( CD_OFFSET, DEFN ) ) ) & "_disp" );				--| cadre de la boucle

```


## `src/expander/expander-instructions.adb`

### `CODE_BLOCK`

**Ancre**

```ada
  begin
    PUT_LINE( "namespace" & tab &  PROC_LBL );
    INC_LEVEL;
```

**Bloc à remplacer**

```ada
    STRUCTURES.CODE_BLOCK_BODY( D( AS_BLOCK_BODY, BLOCK ) );
```

**Bloc à insérer à la place**

```ada
    TACHES.DEBUT_DE_BLOC( LOOP_NAME_ID );								--| tasking E5 : bloc d'un corps d'accept
    STRUCTURES.CODE_BLOCK_BODY( D( AS_BLOCK_BODY, BLOCK ) );
    TACHES.FIN_DE_BLOC;
```

### `CODE_GOTO`

**Ancre**

```ada
    TARGET	: TREE	:= D( AS_NAME, ADA_GOTO );

  begin
```

**Bloc à insérer après l'ancre**

```ada
    while  TARGET.TY = DN_SELECTED  loop								--| tasking E5 (c41307d) : GOTO P.L, nom developpe
      TARGET := D( AS_DESIGNATOR, TARGET );
    end loop;
```

### `CODE_CALL_STM`

**Ancre**

```ada
    end loop;

    if  CALL_STM.TY = DN_PROCEDURE_CALL  then
```

**Bloc à insérer après l'ancre**

```ada
        if  NAME_ID.TY in CLASS_DESIGNATOR								--| tasking E5 : procedure qui renomme une entree :
	  and then  SUBPROGRAM_ORIGIN( D( SM_DEFN, NAME_ID ) ).TY = DN_ENTRY_ID			--| la tache relevee au renommage, puis les
        then												--| parametres
	TACHES.EMPILER_TACHE_RENOMMEE( D( SM_DEFN, NAME_ID ) );
        end if;
```

### `INVERSE_RECURSE_ON_PARAMETERS`

**Ancre**

```ada
												--| rvalue empilee = protocole attendu.
												--| Temoins : numarg_test +
												--| TARGET_CODE.EMITS ( Q64( ENTRY_PT ) ).
```

**Bloc à insérer après l'ancre**

```ada
	  elsif  DEFN.TY in CLASS_TYPE_NAME  then							--| tasking E5 : type tache nomme dans son corps,
	    TACHES.CODE_NOM_D_UNITE( DEFN );								--| la tache qui l'execute (LRM 9.1(4))

```

### `CODE_ASSIGN`

**Ancre**

```ada
        declare
	NAME_TYPE : TREE		:= D( SM_EXP_TYPE, DST_NAME );
	DEFN	: TREE		:= D( SM_DEFN, DST_NAME );
```

**Bloc à insérer après l'ancre**

```ada
	BORNES	: LABEL_TYPE	:= 0;								--| tasking E5 : bloc des bornes de l'objet
```

### `CODE_ASSIGN`

**Ancre**

```ada
	end	SOUS_TYPE_CONTROLE;
		-----------------

```

**Bloc à insérer après l'ancre**

```ada
			--------
	function		A_OTHERS		( AGG :TREE )	return BOOLEAN
	is		--------
	    -- Tasking E5 : l'agregat, ou un de ses sous-agregats, a-t-il un choix OTHERS ?  Lui seul
	    -- demande les bornes de l'objet ; sans lui l'agregat a les siennes (c64105e : tableaux nuls).
	  SEQ, CHOIX	: SEQ_TYPE;
	  X, C	: TREE;
	begin
	  if  AGG.TY /= DN_AGGREGATE  then
	    return  FALSE;
	  end if;
	  SEQ := LIST( D( AS_GENERAL_ASSOC_S, AGG ) );
	  while  not IS_EMPTY( SEQ )  loop
	    POP( SEQ, X );
	    if  X.TY = DN_NAMED  then
	      CHOIX := LIST( D( AS_CHOICE_S, X ) );
	      while  not IS_EMPTY( CHOIX )  loop
	        POP( CHOIX, C );
	        if  C.TY = DN_CHOICE_OTHERS  then
		return  TRUE;
	        end if;
	      end loop;
	      X := D( AS_EXP, X );
	    end if;
	    if  A_OTHERS( X )  then
	      return  TRUE;
	    end if;
	  end loop;
	  return  FALSE;
	end	A_OTHERS;
		--------

			----------------
	procedure		PREPARER_BORNES
	is		----------------
	    -- Tasking E5 (LRM 4.3.2, c85006a) : agregat affecte a un objet d'un type tableau NON
	    -- contraint (formel, renommage) : ses bornes sont celles de l'objet, relevees ici dans
	    -- un bloc local, lu par l'agregat (OTHERS, controle des longueurs).
	  LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, NAME_TYPE ) );
	  IDX	: TREE;
	  N	: NATURAL		:= 0;
	begin
	  while  not IS_EMPTY( IDX_S )  loop
	    POP( IDX_S, IDX );
	    N := N + 1;
	  end loop;
	  BORNES := NEW_LABEL;
	  declare
	    B	:constant STRING	:= "__BOA" & LABEL_STR( BORNES );
	    P	:constant STRING	:= B & "_p";

	    procedure	CHAMP	( SOURCE, CIBLE :STRING )
	    is
	    begin
	      PUT( tab & "LID" & tab & LVL & ", " & P & ", " );
	      REGIONS_PATH( D( XD_SOURCE_NAME, NAME_TYPE ) );
	      PUT_LINE( CODI.TYPE_INFO_STR( NAME_TYPE ) & '.' & SOURCE );
	      PUT_LINE( tab & "SD" & tab & LVL & ", " & B & '.' & CIBLE );
	    end	CHAMP;

	  begin
	    PUT_LINE( "namespace " & B );
	    PUT_LINE( "  VAR SIZ__, D" );
	    PUT_LINE( "  VAR _COMP_SIZ, D" );
	    for  K in 1 .. N  loop
	      PUT_LINE( "  VAR _FST_" & IMAGE( K ) & ", D" );
	      PUT_LINE( "  VAR _LST_" & IMAGE( K ) & ", D" );
	    end loop;
	    PUT_LINE( "end namespace" );
	    PUT_LINE( "VAR " & P & ", Q" );
	    if  DEFN.TY in CLASS_PARAM_NAME  then							-- @info : seconde moitie du doublet
	      PUT_LINE( tab & "LVA" & tab & IMAGE( DI( CD_LEVEL, DEFN ) )
		      & ", -" & PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );
	      PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	    else
	      PUT( tab & "LA" & tab & IMAGE( DI( CD_LEVEL, DEFN ) ) & ", " );
	      CODI.REGIONS_PATH( DEFN );
	      PUT_LINE( PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "__u" );
	    end if;
	    PUT_LINE( tab & "SA" & tab & LVL & ", " & P );
	    PUT_LINE( tab & "LID" & tab & LVL & ", " & P & ", 0" );
	    PUT_LINE( tab & "SD" & tab & LVL & ", " & B & ".SIZ__" );
	    CHAMP( "COMP_SIZ", "_COMP_SIZ" );
	    for  K in 1 .. N  loop
	      CHAMP( "FST_" & IMAGE( K ), "_FST_" & IMAGE( K ) );
	      CHAMP( "LST_" & IMAGE( K ), "_LST_" & IMAGE( K ) );
	    end loop;
	  end;
	end	PREPARER_BORNES;
		----------------

			------------------
	procedure		AGREGAT_DE_L_OBJET							--| @DST sur la pile
	is		------------------
	begin
	  if  BORNES /= 0  then
	    EXPRESSIONS.CODE_AGGREGATE_INFO( SRC_EXP, NAME_TYPE, "__BOA" & LABEL_STR( BORNES ), PATRON => FALSE );
	  else
	    EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, NAME_TYPE );
	  end if;
	end	AGREGAT_DE_L_OBJET;
		------------------

```

### `CODE_ASSIGN`

**Ancre**

```ada

	elsif  NAME_TYPE.TY = DN_ARRAY  or  NAME_TYPE.TY = DN_CONSTRAINED_ARRAY  then				-- OBJET ASSIGNE TABLEAU

```

**Bloc à insérer après l'ancre**

```ada
	  if  SRC_EXP.TY = DN_AGGREGATE  and then  NAME_TYPE.TY = DN_ARRAY				--| tasking E5 : objet d'un type non contraint
	    and then  ( DEFN.TY in CLASS_PARAM_NAME  or else  DEFN.TY in CLASS_VC_NAME )
	    and then  A_OTHERS( SRC_EXP )
	  then
	    PREPARER_BORNES;
	  end if;

```

### `CODE_ASSIGN`

**Ancre**

```ada
	      PUT_LINE( tab & "CO_VAR" );
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP );
	      PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
```

**Bloc à remplacer**

```ada
	      EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, NAME_TYPE );
```

**Bloc à insérer à la place**

```ada
	      AGREGAT_DE_L_OBJET;
```

### `CODE_ASSIGN`

**Ancre**

```ada
	    else											--| symbole introuvable, c64109)
	      CODE_OBJECT( DEFN );									-- @DST (data) — chemin valide, inchange
	    end if;
```

**Bloc à remplacer**

```ada
	    EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, NAME_TYPE );
```

**Bloc à insérer à la place**

```ada
	    AGREGAT_DE_L_OBJET;
```

### `CODE_ASSIGN`

**Ancre**

```ada
		--------------------------

      elsif  DST_NAME.TY = DN_SLICE  then								-- AFFECTATION A UNE TRANCHE
```

**Bloc à remplacer**

```ada
        if  SRC_EXP.TY = DN_AGGREGATE  then
```

**Bloc à insérer à la place**

```ada
        if  SRC_EXP.TY = DN_AGGREGATE  and then  D( AS_NAME, DST_NAME ).TY = DN_USED_OBJECT_ID	--| tasking E5 (LRM 5.2, c85006c) : l'agregat lit
	and then  REFERENCE_OBJET( SRC_EXP, D( SM_DEFN, D( AS_NAME, DST_NAME ) ) )		--| l'objet de la tranche : construit dans un
        then										--| temporaire de la co-pile, puis copie
	declare
	  N	:constant STRING	:= NEW_LABEL;
	  LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  TMP	:constant STRING	:= "__TAS" & N;
	  DST	:constant STRING	:= "__TAD" & N;
	  LEN	:constant STRING	:= "__TAL" & N;
	begin
	  PUT_LINE( "VAR " & TMP & ", Q" );
	  PUT_LINE( "VAR " & DST & ", Q" );
	  PUT_LINE( "VAR " & LEN & ", Q" );
	  EXPRESSIONS.CODE_SLICE( DST_NAME );							-- @donnees, octets
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & LEN );
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & DST );
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & LEN );
	  PUT_LINE( tab & "CO_VAR" );
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP );
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
	  EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, D( SM_EXP_TYPE, DST_NAME ), D( AS_DISCRETE_RANGE, DST_NAME ) );
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & DST );
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & LEN );
	  PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
	  PUT_LINE( tab & "BLKMOV" );
	end;

        elsif  SRC_EXP.TY = DN_AGGREGATE  then
```


## `src/expander/expander-structures.adb`

### `CODE_BLOCK_BODY`

**Ancre**

```ada
      ENCLOSING_BODY := SAVE_ENCLOSING;
    end;

```

**Bloc à remplacer**

```ada
    TACHES.ACTIVER_REGION( BLOCK_BODY );								--| tasking E2 : activation (LRM 9.3)

```

**Bloc à insérer à la place**

```ada
(rien)
```

### `CODE_BLOCK_BODY`

**Ancre**

```ada
        end;
      end if;

```

**Bloc à insérer après l'ancre**

```ada
      TACHES.ACTIVER_REGION( BLOCK_BODY );								--| tasking E2 : activation (LRM 9.3). Lot E5 : apres
												--| le BEGIN, sous les traite-exceptions du bloc, qui
												--| recoivent TASKING_ERROR (LRM 9.3(3))
```


## `src/expander/expander-taches.adb`

### `TACHES`

**Ancre**

```ada
  PAQUETAGES	: array( 1 .. MAX_PAQUETAGES ) of LISTE_DE_PAQUETAGE;
  NB_PAQUETAGES	: NATURAL		:= 0;

```

**Bloc à insérer après l'ancre**

```ada
			--| Lot E5. LRM 9.3(2) : le corps implicite d'un paquetage sans corps, declare dans une
			--| partie declarative, est a la fin de cette partie : ses taches y sont activees.
  MAX_DIFFERES	:constant		:= 64;
  DIFFERE_REGION	: array( 1 .. MAX_DIFFERES ) of NATURAL;					--| rang de la region ou il est declare
  DIFFERE_PAQUET	: array( 1 .. MAX_DIFFERES ) of NATURAL;					--| son rang dans PAQUETAGES
  NB_DIFFERES	: NATURAL		:= 0;

```

### `TACHES`

**Ancre**

```ada
			-- LES ACCEPT

  NB_ACCEPTS	: NATURAL		:= 0;								--| profondeur des accept en expansion
```

**Bloc à remplacer**

```ada
  NIVEAU_ACCEPT	: array( 1 .. 32 ) of LEVEL_NUM;						--| niveau du cadre de l'accept
  FIN_ACCEPT	: array( 1 .. 32 ) of LABEL_TYPE;						--| ou saute un RETURN

			-- LOT E3 : SELECT

  INDICE_D_APPEL	: TREE		:= TREE_VOID;							--| appel d'entree en cours : indice de famille
```

**Bloc à insérer à la place**

```ada
  BASE_ACCEPTS	: NATURAL		:= 0;								--| lot E5 : ceux des corps de taches englobants
  NIVEAU_ACCEPT	: array( 1 .. 32 ) of LEVEL_NUM;						--| niveau du cadre de l'accept
  FIN_ACCEPT	: array( 1 .. 32 ) of LABEL_TYPE;						--| ou saute un RETURN
  NUM_ACCEPT	: array( 1 .. 32 ) of LABEL_TYPE;						--| lot E5 : numero du namespace ACCEPT__<n>
  BLOCS_OUVERTS	: array( 1 .. 32 ) of NATURAL;							--| blocs en expansion dans le corps de l'accept

			-- LOT E3 : SELECT

  INDICE_D_APPEL	: TREE		:= TREE_VOID;							--| appel d'entree en cours : indice de famille
  RENOMMAGE_D_APPEL	: TREE		:= TREE_VOID;						--| lot E5 : appel par une procedure qui renomme
											--| l'entree : son numero est dans ren__<n>_num
  NUMERO_D_APPEL	: LABEL_TYPE	:= 0;								--| lot E5 : cellule nmr__<n> ou son numero est
											--| deja calcule ; 0 : entree simple
```

### `NOM_REGION`

**Ancre**

```ada
  function		NOM_REGION	( ID :TREE )				return STRING		--| namespace du corps : comme REGIONS_PATH
  is			----------
  begin
```

**Bloc à remplacer**

```ada
    if  ID.TY = DN_TYPE_ID  then
```

**Bloc à insérer à la place**

```ada
    if  ID.TY in CLASS_TYPE_NAME  then
```

### `TACHES`

**Ancre**

```ada
	----------


```

**Bloc à remplacer**

```ada
			----------
  function		SPEC_DE		( ID :TREE )				return TREE		--| le DN_TASK_SPEC d'un type tache ou
  is			-------										--| d'une tache simple
  begin
    if  ID.TY = DN_TYPE_ID  then
      return  CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, ID ) );
    end if;
    return  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) );

  end	SPEC_DE;
	-------


```

**Bloc à insérer à la place**

```ada
			-----------
  function		SPEC_PROPRE	( ID :TREE )				return TREE		--| le DN_TASK_SPEC d'un type tache (declare,
  is			-----------								--| prive ou derive) ou d'une tache simple
  begin
    if  ID.TY in CLASS_TYPE_NAME  then									--| lot E5 : aussi le type prive que complete
      return  CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, ID ) );						--| un type tache
    end if;
    return  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) );

  end	SPEC_PROPRE;
	-----------


			-------
  function		RACINE		( TASK_SPEC :TREE )			return TREE		--| lot E5 : le type tache declare dont derive
  is			------										--| TASK_SPEC ; lui seul a un patron et un corps
    R	: TREE	:= TASK_SPEC;
  begin
    while  R.TY = DN_TASK_SPEC  and then  D( SM_DERIVED, R ) /= TREE_VOID  and then  D( SM_DERIVED, R ) /= TREE_NIL  loop
      R := CODI.FULL_TYPE_VIEW( D( SM_DERIVED, R ) );
    end loop;
    return  R;

  end	RACINE;
	------


			-------
  function		SPEC_DE		( ID :TREE )				return TREE		--| celui qui porte le patron
  is			-------
  begin
    return  RACINE( SPEC_PROPRE( ID ) );

  end	SPEC_DE;
	-------


			-----------
  function		ID_PORTEUR	( ID :TREE )				return TREE		--| lot E5 : le type declare, ou la tache simple,
  is			----------								--| dont le nom prefixe le patron et les cellules
  begin
    return  D( XD_SOURCE_NAME, SPEC_DE( ID ) );

  end	ID_PORTEUR;
	----------


```

### `RANG_D_ENTREE`

**Ancre**

```ada
			---------------
  procedure		RANG_D_ENTREE	( ENTRY_ID :TREE; SIMPLE, FAMILLE :out NATURAL )		--| rang parmi les simples, ou parmi les
  is			-------------								--| familles ; l'autre est nul
```

**Bloc à remplacer**

```ada
    DECL_S	: SEQ_TYPE	:= LIST( D( SM_DECL_S, SPEC_DE( D( XD_REGION, ENTRY_ID ) ) ) );
```

**Bloc à insérer à la place**

```ada
    DECL_S	: SEQ_TYPE	:= LIST( D( SM_DECL_S, SPEC_PROPRE( D( XD_REGION, ENTRY_ID ) ) ) );		--| un type derive a ses copies
```

### `EMPILER_NUMERO`

**Ancre**

```ada
			--------------
  procedure		EMPILER_NUMERO	( ENTRY_ID, INDICE :TREE )					--| le numero de l'entree, sur la pile
  is			--------------
```

**Bloc à remplacer**

```ada
    TACHE_ID	: TREE	:= D( XD_REGION, ENTRY_ID );
```

**Bloc à insérer à la place**

```ada
    TACHE_ID	: TREE	:= ID_PORTEUR( D( XD_REGION, ENTRY_ID ) );
```

### `ASSURER_LA_LISTE`

**Ancre**

```ada


			----------------
```

**Bloc à remplacer**

```ada
  procedure		CELLULE_DE_LISTE	( OP :STRING )							--| emet OP sur la liste d'activation ou va
  is			----------------							--| la tache qui se cree ; la cree au besoin
    PACK_ID	: TREE	:= PAQUETAGE_DE( OBJET_EN_COURS );
    I		: NATURAL;
  begin
    if  ALLOCATEUR /= 0  then										--| 1. allocateur
      PUT_LINE( tab & OP & tab & IMAGE( NIVEAU_ALLOC ) & ", alc__" & LABEL_STR( ALLOCATEUR ) );

    elsif  PACK_ID /= TREE_VOID  then									--| 2. objet d'un paquetage
      I := RANG_DU_PAQUETAGE( PACK_ID );
      if  I = 0  then
```

**Bloc à insérer à la place**

```ada
  procedure		ASSURER_LA_LISTE								--| lot E5 : cree au besoin la liste d'activation
  is			----------------							--| ou ira une tache de l'objet en cours. Appelee
    PACK_ID	: TREE	:= PAQUETAGE_DE( OBJET_EN_COURS );						--| AVANT le code de l'objet : pas dans la boucle
    I		: NATURAL;										--| qui initialise un tableau de taches
  begin
    if  ALLOCATEUR /= 0  then										--| 1. allocateur : DEBUT_D_ALLOCATEUR l'a creee
      null;

    elsif  PACK_ID /= TREE_VOID  then									--| 2. objet d'un paquetage
      if  RANG_DU_PAQUETAGE( PACK_ID ) = 0  then
```

### `ASSURER_LA_LISTE`

**Ancre**

```ada
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "SQ" & tab & IMAGE( CODI.CUR_LEVEL ) & ", act__liste" );
      end if;
```

**Bloc à remplacer**

```ada
      PUT( tab & OP & tab );
      CELLULE_DE_PAQUETAGE( I );
```

**Bloc à insérer à la place**

```ada
(rien)
```

### `ASSURER_LA_LISTE` … `CELLULE_DE_LISTE`

**Ancre**

```ada
        PUT_LINE( tab & "SQ" & tab & IMAGE( REGIONS( NB_REGIONS ).NIVEAU )
		  & ", act__" & LABEL_STR( REGIONS( NB_REGIONS ).LISTE ) );
      end if;
```

**Bloc à insérer après l'ancre**

```ada
    end if;

  end	ASSURER_LA_LISTE;
	----------------


			----------------
  procedure		CELLULE_DE_LISTE	( OP :STRING )							--| emet OP sur la liste d'activation ou va
  is			----------------							--| la tache qui se cree
    PACK_ID	: TREE	:= PAQUETAGE_DE( OBJET_EN_COURS );
  begin
    ASSURER_LA_LISTE;
    if  ALLOCATEUR /= 0  then
      PUT_LINE( tab & OP & tab & IMAGE( NIVEAU_ALLOC ) & ", alc__" & LABEL_STR( ALLOCATEUR ) );

    elsif  PACK_ID /= TREE_VOID  then
      PUT( tab & OP & tab );
      CELLULE_DE_PAQUETAGE( RANG_DU_PAQUETAGE( PACK_ID ) );

    else
```

### `EMPILER_NOUVELLE_TACHE`

**Ancre**

```ada
			----------------------
  procedure		EMPILER_NOUVELLE_TACHE	( TASK_SPEC :TREE )					--| cree une tache du type ; sa valeur reste
  is			----------------------							--| sur la pile
```

**Bloc à remplacer**

```ada
    TACHE_ID	: TREE	:= D( XD_SOURCE_NAME, TASK_SPEC );
```

**Bloc à insérer à la place**

```ada
    TACHE_ID	: TREE	:= D( XD_SOURCE_NAME, RACINE( TASK_SPEC ) );
```

### `DECLARER_UN_OBJET` … `TACHES`

**Ancre**

```ada
  is			-----------------
  begin
    OBJET_EN_COURS := VC_NAME;
```

**Bloc à insérer après l'ancre**

```ada
    if  ALLOCATEUR = 0  and then  CODI.NOYAU_PRESENT							--| lot E5 : la liste d'activation existe avant
        and then  CONTIENT_DES_TACHES( D( SM_OBJ_TYPE, VC_NAME ) )					--| le code de l'objet (tableau de taches : la
    then												--| creation est dans une boucle)
      ASSURER_LA_LISTE;
    end if;

```

### `TACHES`

**Ancre**

```ada
	-----


```

**Bloc à insérer après l'ancre**

```ada
			-----------------
  function		PRIORITE_STATIQUE	( ARG :TREE )				return INTEGER		--| lot E5. LRM 9.8(1), 2.8(9) : l'argument de
  is			-----------------							--| PRIORITY est statique et dans SYSTEM.PRIORITY,
    V	: TREE	:= CODI.VALEUR_OU_VIDE( ARG );								--| sinon le pragma est ignore, sans evaluation :
    N	: INTEGER;											--| -1
  begin
    if  V = TREE_VOID  or else  V.PT /= HI  or else  V.NOTY /= DN_NUM_VAL  then
      return  -1;
    end if;
    N := DI( SM_VALUE, ARG );
    if  N not in 0 .. 10  then										--| SYSTEM.PRIORITY
      return  -1;
    end if;
    return  N;

  end	PRIORITE_STATIQUE;
	-----------------


			-------------------
  procedure		DESCRIPTEUR_DE_TYPE	( NOM :STRING )							--| comme pour un type acces : lu par les
  is			-------------------							--| composites et les acces qui nomment ce type
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
  begin
    PUT_LINE( '_' & NOM & " = '_" & NOM & "'" );
    PUT_LINE( "namespace _" & NOM );
    PUT_LINE( "VAR use__info, Q" );
    PUT_LINE( "VAR SIZ__, D" );
    PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );
    PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.ADDR_SIZE * CODI.STORAGE_UNIT ) );
    PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );
    PUT_LINE( "end namespace" );

  end	DESCRIPTEUR_DE_TYPE;
	-------------------


			----------------
  procedure		CODE_TYPE_DERIVE	( TYPE_ID :TREE )							--| lot E5 : type NT is new T; T type tache.
  is			----------------							--| Le patron et le corps sont ceux de T
  begin
    DI( CD_LEVEL, D( SM_TYPE_SPEC, TYPE_ID ), INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED, D( SM_TYPE_SPEC, TYPE_ID ), TRUE );
    DESCRIPTEUR_DE_TYPE( NOM_TACHE( TYPE_ID ) );

  end	CODE_TYPE_DERIVE;
	----------------


```

### `CODE_TASK_DECL`

**Ancre**

```ada
    DI( CD_LEVEL, TASK_SPEC, INTEGER( CODI.CUR_LEVEL ) );
    DB( CD_COMPILED, TASK_SPEC, TRUE );

```

**Bloc à remplacer**

```ada
    if  ID.TY = DN_TYPE_ID  then										--| le descripteur de type, comme pour un type
      PUT_LINE( '_' & NOM & " = '_" & NOM & "'" );							--| acces : lu par les composites et les acces
      PUT_LINE( "namespace _" & NOM );									--| qui nomment ce type. Meme namespace que le
      PUT_LINE( "VAR use__info, Q" );									--| corps de la tache
      PUT_LINE( "VAR SIZ__, D" );
      PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );
      PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.ADDR_SIZE * CODI.STORAGE_UNIT ) );
      PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );
      PUT_LINE( "end namespace" );
```

**Bloc à insérer à la place**

```ada
    if  ID.TY = DN_TYPE_ID  then										--| le descripteur de type : meme namespace que le
      DESCRIPTEUR_DE_TYPE( NOM );									--| corps de la tache
```

### `CODE_TASK_DECL`

**Ancre**

```ada
	    PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & F & "first" );
	    EXPRESSIONS.CODE_DISCRETE_RANGE_BOUND( R, IS_LAST => TRUE );
	    PUT_LINE( tab & "SD" & tab & LVL_STR & ", " & F & "last" );
```

**Bloc à insérer après l'ancre**

```ada
	    DECLARATIONS.CONTROLER_INTERVALLE_DISCRET( R, "LD", LVL_STR & ", " & F & "first",		--| lot E5 : MARQUE range L .. R, bornes dans
						   LVL_STR & ", " & F & "last" );		--| la marque (LRM 3.3.2, 9.5(5))
```

### `CODE_TASK_DECL`

**Ancre**

```ada
	end if;
        end if;
      end loop;
```

**Bloc à remplacer**

```ada
      if  ARG = TREE_VOID  then
        PUT_LINE( tab & "LI" & tab & IMAGE( PRIORITE_PAR_DEFAUT ) );
      else
        EXPRESSIONS.CODE_EXP( ARG );
```

**Bloc à insérer à la place**

```ada
      if  ARG = TREE_VOID  or else  PRIORITE_STATIQUE( ARG ) < 0  then
        PUT_LINE( tab & "LI" & tab & IMAGE( PRIORITE_PAR_DEFAUT ) );
      else
        PUT_LINE( tab & "LI" & tab & IMAGE( PRIORITE_STATIQUE( ARG ) ) );
```

### `CODE_TASK_BODY`

**Ancre**

```ada
    RGN			:constant STRING	:= NOM_REGION( ID );
    SAVE_ENCLOSING		: TREE		:= CODI.ENCLOSING_BODY;
    SAVE_CORPS		: TREE		:= CORPS_EN_COURS;
```

**Bloc à remplacer**

```ada
    SAVE_NB_ACCEPTS		: NATURAL		:= NB_ACCEPTS;
```

**Bloc à insérer à la place**

```ada
    SAVE_BASE_ACCEPTS	: NATURAL		:= BASE_ACCEPTS;
```

### `CODE_TASK_BODY`

**Ancre**

```ada
    PUT_LINE( "PRO" & tab & RGN );
    CODI.ENCLOSING_BODY := TASK_BODY;
    CORPS_EN_COURS      := D( AS_BODY, TASK_BODY );
```

**Bloc à remplacer**

```ada
    NB_ACCEPTS	    := 0;
```

**Bloc à insérer à la place**

```ada
    BASE_ACCEPTS	    := NB_ACCEPTS;									--| lot E5 : les accept ouverts sont a d'autres
```

### `CODE_TASK_BODY`

**Ancre**

```ada
    CODI.GOTO_PEND_BASE  := SAVE_GOTO_PEND_BASE;
    CODI.ENCLOSING_BODY  := SAVE_ENCLOSING;
    CORPS_EN_COURS       := SAVE_CORPS;
```

**Bloc à remplacer**

```ada
    NB_ACCEPTS	     := SAVE_NB_ACCEPTS;
```

**Bloc à insérer à la place**

```ada
    BASE_ACCEPTS	     := SAVE_BASE_ACCEPTS;
```

### `TACHES`

**Ancre**

```ada



```

**Bloc à insérer après l'ancre**

```ada
			----------------
  procedure		CODE_NOM_D_UNITE	( DEFN :TREE )							--| lot E5. LRM 9.1(4) : dans le corps d'une unite
  is			----------------							--| tache, son nom designe la tache qui execute
    TS	: TREE	:= TREE_VOID;										--| ce corps
  begin
    if  DEFN.TY in CLASS_TYPE_NAME  then
      TS := CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, DEFN ) );
    end if;
    if  TS = TREE_VOID  or else  TS.TY /= DN_TASK_SPEC  then
      CODI.TROU( "CODE_NOM_D_UNITE : nom de type en position d'objet", DEFN );
    end if;
    declare												--| la cellule moi__ du cadre de ce corps : le
      ID	: TREE	:= D( XD_SOURCE_NAME, RACINE( TS ) );							--| nom peut venir d'une tache interieure, qui
    begin												--| n'est pas celle-la
      PUT( tab & "LQ" & tab & IMAGE( DI( CD_LEVEL, RACINE( TS ) ) + 1 ) & ", " );
      REGIONS_PATH( ID );
      PUT_LINE( NOM_REGION( ID ) & ".moi__" );
    end;

  end	CODE_NOM_D_UNITE;
	----------------



```

### `OUVRIR_REGION`

**Ancre**

```ada
	    and then  BLOCK_BODY /= CORPS_EN_COURS							--| dependent des taches ; le corps d'une
	    and then  CODI.ENCLOSING_BODY /= TREE_VOID							--| tache attend les siennes dans ACHEVER
	    and then  DECLARE_DES_TACHES( D( AS_ITEM_S, BLOCK_BODY ) );
```

**Bloc à insérer après l'ancre**

```ada
    if  BLOCK_BODY = CORPS_EN_COURS  then								--| lot E5 : corps de tache : la tache qui
      PUT_LINE( "VAR moi__, Q" );									--| l'execute, pour CODE_NOM_D_UNITE
      PUT_LINE( tab & "LI" & tab & "0" );
      CODI.APPEL_NOYAU( "MOI" );
      PUT_LINE( tab & "SQ" & tab & IMAGE( CODI.CUR_LEVEL ) & ", moi__" );
    end if;
```

### `ACTIVER_REGION`

**Ancre**

```ada
  procedure		ACTIVER_REGION	( BLOCK_BODY :TREE )						--| apres la partie declarative (LRM 9.3)
  is			--------------
  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  BLOCK_BODY = CORPS_EN_COURS  then								--| corps de tache : son activation est finie
      PUT_LINE( tab & "LI" & tab & "1" );								--| (LRM 9.3(2)), avant celle des taches qu'il
      CODI.APPEL_NOYAU( "FIN_D_ACTIVATION" );								--| declare : lot E5
    end if;
    for  K in 1 .. NB_DIFFERES  loop									--| les paquetages sans corps de cette partie
      if  DIFFERE_REGION( K ) = NB_REGIONS  then							--| declarative, dans l'ordre
        PUT( tab & "LVA" & tab );
        CELLULE_DE_PAQUETAGE( DIFFERE_PAQUET( K ) );
        CODI.APPEL_NOYAU( "ACTIVER" );
      end if;
    end loop;
    while  NB_DIFFERES > 0  and then  DIFFERE_REGION( NB_DIFFERES ) >= NB_REGIONS  loop
      NB_DIFFERES := NB_DIFFERES - 1;
    end loop;
```

### `ACTIVER_REGION`

**Ancre**

```ada
		& LABEL_STR( REGIONS( NB_REGIONS ).LISTE ) );
      CODI.APPEL_NOYAU( "ACTIVER" );
    end if;
```

**Bloc à remplacer**

```ada
    if  BLOCK_BODY = CORPS_EN_COURS  then								--| corps de tache : son activation est finie
      PUT_LINE( tab & "LI" & tab & "1" );
      CODI.APPEL_NOYAU( "FIN_D_ACTIVATION" );
    end if;
```

**Bloc à insérer à la place**

```ada
(rien)
```

### `FIN_DE_SPEC`

**Ancre**

```ada
  procedure		FIN_DE_SPEC	( PACK_ID, PACKAGE_SPEC :TREE )					--| fin de la specification d'un paquetage :
  is			-----------								--| sans corps exige, ses taches sont activees
    I	: NATURAL	:= RANG_DU_PAQUETAGE( PACK_ID );							--| ici (LRM 9.3(2))
```

**Bloc à remplacer**

```ada
  begin
    if  I /= 0  and then  PACKAGE_SPEC /= TREE_VOID  and then  PACKAGE_SPEC.TY = DN_PACKAGE_SPEC
        and then  not IDL.DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S1, PACKAGE_SPEC ) )				--| la regle du lot 111 (LRM 7.1)
        and then  not IDL.DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S2, PACKAGE_SPEC ) )
    then
      PUT( tab & "LVA" & tab );
      CELLULE_DE_PAQUETAGE( I );
      CODI.APPEL_NOYAU( "ACTIVER" );
```

**Bloc à insérer à la place**

```ada

    function	CORPS_DANS_LA_REGION				return BOOLEAN			--| lot E5 : un corps, meme facultatif, suit dans
    is											--| la meme partie declarative : c'est a son
      ITEM_S	: SEQ_TYPE;									--| BEGIN que les taches sont activees
      ITEM	: TREE;
    begin
      if  NB_REGIONS = 0  or else  D( XD_REGION, PACK_ID ).TY = DN_PACKAGE_ID  then			--| paquetage de bibliotheque, ou emboite dans
        return  FALSE;										--| une specification
      end if;
      ITEM_S := LIST( D( AS_ITEM_S, REGIONS( NB_REGIONS ).CLE ) );
      while  not IS_EMPTY( ITEM_S )  loop
        POP( ITEM_S, ITEM );
        if  ITEM.TY = DN_PACKAGE_BODY  and then  D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) ) = PACK_ID
	  and then  D( AS_BODY, ITEM ).TY = DN_BLOCK_BODY
        then
	return  TRUE;
        end if;
      end loop;
      return  FALSE;
    end	CORPS_DANS_LA_REGION;

  begin
    if  I /= 0  and then  PACKAGE_SPEC /= TREE_VOID  and then  PACKAGE_SPEC.TY = DN_PACKAGE_SPEC
        and then  not CORPS_DANS_LA_REGION
        and then  not IDL.DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S1, PACKAGE_SPEC ) )				--| la regle du lot 111 (LRM 7.1)
        and then  not IDL.DECLS_EXIGENT_UN_CORPS( D( AS_DECL_S2, PACKAGE_SPEC ) )
    then
      if  NB_REGIONS > 0  and then  D( XD_REGION, PACK_ID ).TY /= DN_PACKAGE_ID  then			--| lot E5 : dans une partie declarative, a la
        if  NB_DIFFERES = MAX_DIFFERES  then								--| fin de celle-ci (LRM 9.3(2))
	CODI.TROU( "TACHES.FIN_DE_SPEC : trop de paquetages sans corps", PACK_ID );
        end if;
        NB_DIFFERES := NB_DIFFERES + 1;
        DIFFERE_REGION( NB_DIFFERES ) := NB_REGIONS;
        DIFFERE_PAQUET( NB_DIFFERES ) := I;
      else
        PUT( tab & "LVA" & tab );
        CELLULE_DE_PAQUETAGE( I );
        CODI.APPEL_NOYAU( "ACTIVER" );
      end if;
```

### `NOUVELLE_UNITE`

**Ancre**

```ada
    NB_PAQUETAGES  := 0;
    NB_REGIONS     := 0;
    NB_ACCEPTS     := 0;
```

**Bloc à insérer après l'ancre**

```ada
    BASE_ACCEPTS   := 0;
    NB_DIFFERES    := 0;
    CODI.OUBLIER_BLOCS_D_ACCEPT;
```

### `EMPILER_TACHE`

**Ancre**

```ada
    T	: TREE;
  begin
    EXPRESSIONS.CODE_EXP( NOM );
```

**Bloc à remplacer**

```ada
    if  NOM.TY in CLASS_NAME_EXP  or else  NOM.TY in CLASS_DESIGNATOR  then
```

**Bloc à insérer à la place**

```ada
    if  NOM.TY in CLASS_NAME_EXP  or else  NOM.TY = DN_USED_OBJECT_ID  then				--| lot E5 : un DN_USED_NAME_ID (le nom de l'unite
												--| dans son corps) n'a pas de SM_EXP_TYPE
```

### `TACHES`

**Ancre**

```ada
	-------------


```

**Bloc à remplacer**

```ada
			---------------------
  procedure		EMPILER_TACHE_APPELEE	( ENTRY_CALL :TREE )					--| avant les parametres de l'appel
  is			---------------------
    NOM		: TREE	:= D( AS_NAME, ENTRY_CALL );
  begin
    INDICE_D_APPEL := TREE_VOID;
    if  NOM.TY = DN_INDEXED  then									--| T.E (I)
      declare
        L	: SEQ_TYPE	:= LIST( D( AS_EXP_S, NOM ) );
      begin
        POP( L, INDICE_D_APPEL );
      end;
      NOM := D( AS_NAME, NOM );
    end if;
    if  NOM.TY = DN_SELECTED
        and then  not ( D( AS_NAME, NOM ).TY in CLASS_DESIGNATOR
		    and then  D( SM_DEFN, D( AS_NAME, NOM ) ).TY not in CLASS_OBJECT_NAME )
    then
      EMPILER_TACHE( D( AS_NAME, NOM ) );								--| T.E : la valeur de T
    else
      PUT_LINE( tab & "LI" & tab & "0" );								--| E, ou TYPE.E, dans le corps : elle-meme
      CODI.APPEL_NOYAU( "MOI" );
    end if;

  end	EMPILER_TACHE_APPELEE;
	---------------------


```

**Bloc à insérer à la place**

```ada
			---------------------
  procedure		EMPILER_TACHE_DU_NOM	( NOM_D_ENTREE :TREE )					--| la tache que designe un nom d'entree :
  is			--------------------							--| E, T.E, E (I), T.E (I)
    NOM		: TREE	:= NOM_D_ENTREE;
  begin
    if  NOM.TY = DN_INDEXED  then
      NOM := D( AS_NAME, NOM );
    end if;
    if  NOM.TY = DN_SELECTED
        and then  not ( D( AS_NAME, NOM ).TY in CLASS_DESIGNATOR
		    and then  D( SM_DEFN, D( AS_NAME, NOM ) ).TY not in CLASS_OBJECT_NAME )
    then
      EMPILER_TACHE( D( AS_NAME, NOM ) );								--| T.E : la valeur de T
    else												--| E, ou TYPE.E : la tache dont le corps englobe
      declare											--| le nom, qui n'est pas toujours l'appelante
        ENTRY_ID, INDICE	: TREE;									--| (lot E5 : appel depuis une tache interieure)
        PORTEUR		: TREE;
      begin
        NOMMER_L_ENTREE( NOM_D_ENTREE, ENTRY_ID, INDICE );
        PORTEUR := D( XD_REGION, ENTRY_ID );
        if  PORTEUR.TY in CLASS_TYPE_NAME  then
	CODE_NOM_D_UNITE( PORTEUR );
        else												--| tache simple : sa variable
	PUT( tab & "LQ" & tab & IMAGE( DI( CD_LEVEL, PORTEUR ) ) & ", " );
	REGIONS_PATH( PORTEUR );
	PUT_LINE( PRINT_NAME( D( LX_SYMREP, PORTEUR ) ) & "_disp" );
        end if;
      end;
    end if;

  end	EMPILER_TACHE_DU_NOM;
	--------------------


			---------------------
  procedure		EMPILER_TACHE_APPELEE	( ENTRY_CALL :TREE )					--| avant les parametres de l'appel
  is			---------------------
    NOM		: TREE	:= D( AS_NAME, ENTRY_CALL );
  begin
    INDICE_D_APPEL    := TREE_VOID;
    RENOMMAGE_D_APPEL := TREE_VOID;
    if  NOM.TY = DN_INDEXED  then									--| T.E (I)
      declare
        L	: SEQ_TYPE	:= LIST( D( AS_EXP_S, NOM ) );
      begin
        POP( L, INDICE_D_APPEL );
      end;
    end if;
    EMPILER_TACHE_DU_NOM( NOM );

    NUMERO_D_APPEL := 0;
    if  INDICE_D_APPEL /= TREE_VOID  then								--| lot E5. LRM 9.5(10) : l'indice de la famille
      declare											--| est evalue avant les parametres
        ENTRY_ID, INDICE	: TREE;
      begin
        NOMMER_L_ENTREE( D( AS_NAME, ENTRY_CALL ), ENTRY_ID, INDICE );
        NUMERO_D_APPEL := NEW_LABEL;
        PUT_LINE( "VAR nmr__" & LABEL_STR( NUMERO_D_APPEL ) & ", Q" );
        EMPILER_NUMERO( ENTRY_ID, INDICE );
        PUT_LINE( tab & "SQ" & tab & IMAGE( CODI.CUR_LEVEL ) & ", nmr__" & LABEL_STR( NUMERO_D_APPEL ) );
      end;
    end if;

  end	EMPILER_TACHE_APPELEE;
	---------------------


			--| Lot E5. Procedure qui renomme une entree (LRM 8.5) : procedure P renames T.E (I);
			--| La tache et l'indice sont evalues a l'elaboration du renommage, et ranges dans deux
			--| cellules du cadre : ren__<n>_tsk, ren__<n>_num, <n> etant l'etiquette de P.


			------------------
  function		RENOMMAGE_D_ENTREE	( DEFN :TREE )				return TREE		--| la procedure qui renomme directement une
  is			------------------							--| entree, en suivant les renommages depuis
    R		: TREE	:= DEFN;									--| DEFN ; TREE_VOID sinon
    UD, NOM	: TREE;
  begin
    loop
      if  R.TY not in CLASS_SUBPROG_NAME  then
        return  TREE_VOID;
      end if;
      UD := D( SM_UNIT_DESC, R );
      if  UD = TREE_VOID  or else  UD = TREE_NIL  or else  UD.TY /= DN_RENAMES_UNIT  then
        return  TREE_VOID;
      end if;
      NOM := D( AS_NAME, UD );
      if  NOM.TY = DN_INDEXED  then
        NOM := D( AS_NAME, NOM );
      end if;
      while  NOM.TY = DN_SELECTED  loop
        NOM := D( AS_DESIGNATOR, NOM );
      end loop;
      if  NOM.TY not in CLASS_DESIGNATOR  then
        return  TREE_VOID;
      end if;
      if  D( SM_DEFN, NOM ).TY = DN_ENTRY_ID  then
        return  R;
      end if;
      R := D( SM_DEFN, NOM );
    end loop;

  end	RENOMMAGE_D_ENTREE;
	------------------


			--------------------
  procedure		CELLULE_DE_RENOMMAGE	( PROC_ID :TREE; QUOI :STRING )				--| LQ de la cellule tsk ou num de PROC_ID
  is			--------------------
  begin
    PUT( tab & "LQ" & tab & IMAGE( DI( CD_LEVEL, PROC_ID ) - 1 ) & ", " );
    REGIONS_PATH( PROC_ID );
    PUT_LINE( "ren__" & LABEL_STR( LABEL_TYPE( DI( CD_LABEL, PROC_ID ) ) ) & '_' & QUOI );

  end	CELLULE_DE_RENOMMAGE;
	--------------------


			-----------------------
  procedure		CODE_RENOMMAGE_D_ENTREE	( SUBPROG_ENTRY_DECL :TREE )
  is			-----------------------
    PROC_ID	: TREE		:= D( AS_SOURCE_NAME, SUBPROG_ENTRY_DECL );
    NOM		: TREE		:= D( AS_NAME, D( AS_UNIT_KIND, SUBPROG_ENTRY_DECL ) );
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    ENTRY_ID	: TREE;
    INDICE	: TREE;
  begin
    if  RENOMMAGE_D_ENTREE( PROC_ID ) /= PROC_ID  then							--| pas une entree, ou le renommage d'un renommage
      return;
    end if;
    declare
      CELLULE	:constant STRING	:= "ren__" & LABEL_STR( LABEL_TYPE( DI( CD_LABEL, PROC_ID ) ) ) & '_';
    begin
      NOMMER_L_ENTREE( NOM, ENTRY_ID, INDICE );
      PUT_LINE( "VAR " & CELLULE & "tsk, Q" );
      PUT_LINE( "VAR " & CELLULE & "num, Q" );
      EMPILER_TACHE_DU_NOM( NOM );
      PUT_LINE( tab & "SQ" & tab & LVL_STR & ", " & CELLULE & "tsk" );
      EMPILER_NUMERO( ENTRY_ID, INDICE );
      PUT_LINE( tab & "SQ" & tab & LVL_STR & ", " & CELLULE & "num" );
    end;

  end	CODE_RENOMMAGE_D_ENTREE;
	-----------------------


			----------------------
  procedure		EMPILER_TACHE_RENOMMEE	( PROC_ID :TREE )					--| avant les parametres de l'appel de PROC_ID
  is			----------------------
    P	: TREE	:= RENOMMAGE_D_ENTREE( PROC_ID );
  begin
    if  P = TREE_VOID  then
      CODI.TROU( "EMPILER_TACHE_RENOMMEE : entree renommee introuvable", PROC_ID );
    end if;
    INDICE_D_APPEL    := TREE_VOID;
    NUMERO_D_APPEL    := 0;
    RENOMMAGE_D_APPEL := P;
    CELLULE_DE_RENOMMAGE( P, "tsk" );

  end	EMPILER_TACHE_RENOMMEE;
	----------------------


```

### `APPELER_ENTREE`

**Ancre**

```ada
    BORNE		:constant BOOLEAN	:= APPEL_BORNE;
    DELAI		: TREE		:= DELAI_D_APPEL;
    INDICE	: TREE		:= INDICE_D_APPEL;
```

**Bloc à remplacer**

```ada
    HORS		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );						--| niveau de l'instruction
  begin
    APPEL_BORNE := FALSE;										--| ne vaut que pour cet appel
```

**Bloc à insérer à la place**

```ada
    NUMERO	:constant LABEL_TYPE	:= NUMERO_D_APPEL;
    RENOMMAGE	: TREE		:= RENOMMAGE_D_APPEL;
    HORS		:constant STRING	:= IMAGE( CODI.CUR_LEVEL );						--| niveau de l'instruction
  begin
    APPEL_BORNE       := FALSE;									--| ne valent que pour cet appel
    NUMERO_D_APPEL    := 0;
    RENOMMAGE_D_APPEL := TREE_VOID;
```

### `APPELER_ENTREE`

**Ancre**

```ada
      end if;
    end if;
    PUT_LINE( tab & "LVA" & tab & IMAGE( CODI.CUR_LEVEL ) & ", 0" );					--| PARAMETRES
```

**Bloc à remplacer**

```ada
    EMPILER_NUMERO( ENTRY_ID, INDICE );									--| ENTREE
```

**Bloc à insérer à la place**

```ada
    if  RENOMMAGE /= TREE_VOID  then									--| ENTREE
      CELLULE_DE_RENOMMAGE( RENOMMAGE, "num" );
    elsif  NUMERO /= 0  then
      PUT_LINE( tab & "LQ" & tab & HORS & ", nmr__" & LABEL_STR( NUMERO ) );
    else
      EMPILER_NUMERO( ENTRY_ID, INDICE );
    end if;
```

### `CODE_ACCEPT`

**Ancre**

```ada
    NB_ACCEPTS := NB_ACCEPTS + 1;
    NIVEAU_ACCEPT( NB_ACCEPTS ) := CODI.CUR_LEVEL;
    FIN_ACCEPT( NB_ACCEPTS )    := NEW_LABEL;
```

**Bloc à insérer après l'ancre**

```ada
    NUM_ACCEPT( NB_ACCEPTS )    := NUM;
    BLOCS_OUVERTS( NB_ACCEPTS ) := 0;
```

### `DANS_UN_ACCEPT` … `TACHES`

**Ancre**

```ada
  function		DANS_UN_ACCEPT					return BOOLEAN
  is			--------------
  begin
```

**Bloc à remplacer**

```ada
    return  NB_ACCEPTS > 0										--| pas dans un sous-programme declare par
	    and then  CODI.ENCLOSING_BODY.TY = DN_TASK_BODY;						--| un bloc du corps de l'accept
  end	DANS_UN_ACCEPT;
	--------------


```

**Bloc à insérer à la place**

```ada
    return  NB_ACCEPTS > BASE_ACCEPTS									--| pas dans un sous-programme declare par
	    and then  CODI.ENCLOSING_BODY.TY = DN_TASK_BODY;						--| un bloc du corps de l'accept
  end	DANS_UN_ACCEPT;
	--------------


			-------------
  procedure		DEBUT_DE_BLOC	( BLOCK_ID :TREE )						--| lot E5
  is			-------------
    P	: STRING( 1 .. 96 );
    L	: NATURAL	:= 0;
  begin
    if  NB_ACCEPTS = BASE_ACCEPTS  then
      return;
    end if;
    if  BLOCS_OUVERTS( NB_ACCEPTS ) = 0  then								--| directement dans le corps de l'accept
      for  K in reverse BASE_ACCEPTS + 1 .. NB_ACCEPTS  loop						--| et de ceux qui l'emboitent sans bloc
        exit when  BLOCS_OUVERTS( K ) /= 0;
        declare
	NOM	:constant STRING	:= "ACCEPT__" & LABEL_STR( NUM_ACCEPT( K ) ) & '.';
        begin
	if  NOM'LENGTH + L > P'LENGTH  then
	  CODI.TROU( "TACHES.DEBUT_DE_BLOC : trop d'accept emboites", BLOCK_ID );
	end if;
	P( NOM'LENGTH + 1 .. NOM'LENGTH + L ) := P( 1 .. L );
	P( 1 .. NOM'LENGTH ) := NOM;
	L := L + NOM'LENGTH;
        end;
      end loop;
      CODI.NOTER_BLOC_D_ACCEPT( BLOCK_ID, P( 1 .. L ) );
    end if;
    BLOCS_OUVERTS( NB_ACCEPTS ) := BLOCS_OUVERTS( NB_ACCEPTS ) + 1;

  end	DEBUT_DE_BLOC;
	-------------


			-----------
  procedure		FIN_DE_BLOC
  is			-----------
  begin
    if  NB_ACCEPTS > BASE_ACCEPTS  then
      BLOCS_OUVERTS( NB_ACCEPTS ) := BLOCS_OUVERTS( NB_ACCEPTS ) - 1;
    end if;

  end	FIN_DE_BLOC;
	-----------


```

### `TYPE_TACHE_DE`

**Ancre**

```ada
  is			-------------								--| d'objet tache ; TREE_VOID sinon
    TS	: TREE	:= TREE_VOID;
  begin
```

**Bloc à remplacer**

```ada
    if  NOM.TY in CLASS_DESIGNATOR  and then  D( SM_DEFN, NOM ).TY = DN_TYPE_ID  then
```

**Bloc à insérer à la place**

```ada
    if  NOM.TY = DN_ATTRIBUTE  then									--| lot E5 : T'BASE
      if  PRINT_NAME( D( LX_SYMREP, D( AS_USED_NAME_ID, NOM ) ) ) = "BASE"  then
        return  TYPE_TACHE_DE( D( AS_NAME, NOM ) );
      end if;
      return  TREE_VOID;
    end if;
    if  NOM.TY in CLASS_DESIGNATOR  and then  D( SM_DEFN, NOM ).TY in CLASS_TYPE_NAME  then
```

### `TYPE_TACHE_DE`

**Ancre**

```ada
    if  TS.TY /= DN_TASK_SPEC  then
      return  TREE_VOID;
    end if;
```

**Bloc à remplacer**

```ada
    return  TS;
```

**Bloc à insérer à la place**

```ada
    return  RACINE( TS );
```

### `EST_ATTRIBUT_TACHE`

**Ancre**

```ada
    if  NOM_ATTR = "CALLABLE"  or else  NOM_ATTR = "TERMINATED"  or else  NOM_ATTR = "COUNT"  then
      return  TRUE;
    end if;
```

**Bloc à remplacer**

```ada
    return  NOM_ATTR = "STORAGE_SIZE"  and then  TYPE_TACHE_DE( D( AS_NAME, ATTRIBUTE ) ) /= TREE_VOID;
```

**Bloc à insérer à la place**

```ada
    if  NOM_ATTR = "ADDRESS"  then									--| lot E5 : T'ADDRESS, T unite tache (LRM 13.7.2)
      return  D( AS_NAME, ATTRIBUTE ).TY in CLASS_DESIGNATOR
	      and then  D( SM_DEFN, D( AS_NAME, ATTRIBUTE ) ).TY in CLASS_TYPE_NAME
	      and then  TYPE_TACHE_DE( D( AS_NAME, ATTRIBUTE ) ) /= TREE_VOID;
    end if;
    return  ( NOM_ATTR = "STORAGE_SIZE"  or else  NOM_ATTR = "SIZE" )					--| T'SIZE, X'SIZE : un mot
	    and then  TYPE_TACHE_DE( D( AS_NAME, ATTRIBUTE ) ) /= TREE_VOID;
```

### `CODE_PRAGMA`

**Ancre**

```ada
    ARG_S := LIST( D( AS_GENERAL_ASSOC_S, ADA_PRAGMA ) );
    if  not IS_EMPTY( ARG_S )  then
      POP( ARG_S, ARG );
```

**Bloc à remplacer**

```ada
      EXPRESSIONS.CODE_EXP( ARG );
      CODI.APPEL_NOYAU( "FIXER_PRIORITE" );
```

**Bloc à insérer à la place**

```ada
      if  PRIORITE_STATIQUE( ARG ) >= 0  then
        PUT_LINE( tab & "LI" & tab & IMAGE( PRIORITE_STATIQUE( ARG ) ) );
        CODI.APPEL_NOYAU( "FIXER_PRIORITE" );
      end if;
```

### `CODE_ATTRIBUT`

**Ancre**

```ada
      return;
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  NOM_ATTR = "SIZE"  then										--| lot E5 : la valeur d'une tache est un mot
      PUT_LINE( tab & "LI" & tab & IMAGE( CODI.ADDR_SIZE * CODI.STORAGE_UNIT ) );
      return;
    end if;

    if  NOM_ATTR = "ADDRESS"  then									--| l'adresse d'une unite tache : celle du patron
      ADRESSE_PATRON( D( XD_SOURCE_NAME, TYPE_TACHE_DE( PREFIXE ) ) );					--| de son type
      return;
    end if;

```

### `CODE_ATTRIBUT`

**Ancre**

```ada
      CODI.APPEL_NOYAU( "NOMBRE_D_APPELANTS" );

    else
```

**Bloc à remplacer**

```ada
      if  PREFIXE.TY in CLASS_DESIGNATOR  and then  D( SM_DEFN, PREFIXE ).TY not in CLASS_OBJECT_NAME  then	--| nom du type, dans son corps : elle-meme
        PUT_LINE( tab & "LI" & tab & "0" );
        CODI.APPEL_NOYAU( "MOI" );
```

**Bloc à insérer à la place**

```ada
      if  PREFIXE.TY in CLASS_DESIGNATOR  and then  D( SM_DEFN, PREFIXE ).TY not in CLASS_OBJECT_NAME  then	--| nom du type, dans son corps
        CODE_NOM_D_UNITE( D( SM_DEFN, PREFIXE ) );
```


## `src/expander/expander-utils.adb`

### `UTILS`

**Ancre**

```ada
  MAX_CORPS_NOTES	: constant	:= 256;									--| lot 65 : cf. NOTER_CORPS_GENERIQUE
  CORPS_GENERIQUES_NOTES	: array( 1 .. MAX_CORPS_NOTES ) of TREE;
  NB_CORPS_NOTES		: NATURAL	:= 0;
```

**Bloc à insérer après l'ancre**

```ada

			--| Tasking E5. Le cadre d'un accept est un namespace ACCEPT__<n> que l'arbre ne connait
			--| pas : un bloc declare directement dans le corps d'un accept est note ici, avec le
			--| prefixe a inserer devant son nom (des accept peuvent s'emboiter sans bloc).

  type BLOC_D_ACCEPT	is record
			  BLOCK_ID	: TREE;
			  PREFIXE		: STRING( 1 .. 96 );
			  LONGUEUR	: NATURAL;
			end record;
  MAX_BLOCS_D_ACCEPT	:constant		:= 256;
  BLOCS_D_ACCEPT	: array( 1 .. MAX_BLOCS_D_ACCEPT ) of BLOC_D_ACCEPT;
  NB_BLOCS_D_ACCEPT	: NATURAL		:= 0;

```

### `SUBPROGRAM_ORIGIN`

**Ancre**

```ada
	declare
	  NAME	: TREE	:= D( AS_NAME, UD );
	begin
```

**Bloc à insérer après l'ancre**

```ada
	  if  NAME.TY = DN_INDEXED  then								--| tasking E5 : entree d'une famille, T.F (I)
	    NAME := D( AS_NAME, NAME );
	  end if;
```

### `LBL_IO`

**Ancre**

```ada
	--=====--


```

**Bloc à insérer après l'ancre**

```ada
			-------------------
  procedure		NOTER_BLOC_D_ACCEPT	( BLOCK_ID :TREE; PREFIXE :STRING )
  is			-------------------
  begin
    if  NB_BLOCS_D_ACCEPT = MAX_BLOCS_D_ACCEPT  or else  PREFIXE'LENGTH > 96  then
      TROU( "NOTER_BLOC_D_ACCEPT : trop de blocs dans des accept, ou d'accept emboites", BLOCK_ID );
    end if;
    NB_BLOCS_D_ACCEPT := NB_BLOCS_D_ACCEPT + 1;
    BLOCS_D_ACCEPT( NB_BLOCS_D_ACCEPT ).BLOCK_ID := BLOCK_ID;
    BLOCS_D_ACCEPT( NB_BLOCS_D_ACCEPT ).LONGUEUR := PREFIXE'LENGTH;
    BLOCS_D_ACCEPT( NB_BLOCS_D_ACCEPT ).PREFIXE( 1 .. PREFIXE'LENGTH ) := PREFIXE;

  end	NOTER_BLOC_D_ACCEPT;
	-------------------


			----------------------
  procedure		OUBLIER_BLOCS_D_ACCEPT
  is			----------------------
  begin
    NB_BLOCS_D_ACCEPT := 0;

  end	OUBLIER_BLOCS_D_ACCEPT;
	----------------------


```

### `REGIONS_PATH`

**Ancre**

```ada
        PUT( '_' );
      end if;

```

**Bloc à insérer après l'ancre**

```ada
      if  REGION.TY = DN_BLOCK_LOOP_ID  then								--| tasking E5 : un bloc du corps d'un accept
        for  I in reverse 1 .. NB_BLOCS_D_ACCEPT  loop							--| est dans le namespace du cadre de l'accept
	if  BLOCS_D_ACCEPT( I ).BLOCK_ID = REGION  then
	  PUT( BLOCS_D_ACCEPT( I ).PREFIXE( 1 .. BLOCS_D_ACCEPT( I ).LONGUEUR ) );
	  exit;
	end if;
        end loop;
      end if;

```


## `src/expander/expander.adb`

### `UTILS`

**Ancre**

```ada

    UNITE_COURANTE			: TREE		:= TREE_VOID;					--| tasking E1 : l'unite de compilation en cours d'expansion
    function  NOYAU_PRESENT					return BOOLEAN;				--| tasking E3 : TASKING est dans la fermeture de l'unite
```

**Bloc à insérer après l'ancre**

```ada
    procedure NOTER_BLOC_D_ACCEPT	( BLOCK_ID :TREE; PREFIXE :STRING );					--| tasking E5 : bloc du corps d'un accept, et le
    procedure OUBLIER_BLOCS_D_ACCEPT;										--| prefixe "ACCEPT__n." que REGIONS_PATH lui donne
```

### `CODE_SLICE`

**Ancre**

```ada
					  DISCRET :BOOLEAN := FALSE;
					  OCTETS_PERMIS :BOOLEAN := FALSE );				--| lot 48 : resultat dans le type de base (LRM 4.5, 3.5.5)
    procedure CODE_AGGREGATE			( AGGREGATE, TYPE_SPEC	:TREE; DST_SLICE_RANGE :TREE := TREE_VOID );
```

**Bloc à remplacer**

```ada
    procedure CODE_AGGREGATE_INFO		( AGGREGATE, TYPE_SPEC	:TREE; INFO :STRING );		--| lot 93 : bornes lues dans le patron INFO
```

**Bloc à insérer à la place**

```ada
    procedure CODE_AGGREGATE_INFO		( AGGREGATE, TYPE_SPEC	:TREE; INFO :STRING;		--| lot 93 : bornes lues dans le patron INFO
					  PATRON :BOOLEAN := TRUE );				--| E5 : FALSE, INFO = bornes d'un objet
```

### `OUVRIR_REGION`

**Ancre**

```ada
    procedure CODE_PRAGMA		( ADA_PRAGMA :TREE );						--| PRIORITY du programme principal
    function  CONTIENT_DES_TACHES	( T :TREE )			return BOOLEAN;			--| type tache, ou composite qui en contient

```

**Bloc à insérer après l'ancre**

```ada
				--| lot E5
    procedure CODE_NOM_D_UNITE	( DEFN :TREE );							--| le nom d'un type tache, dans son corps
    procedure CODE_TYPE_DERIVE	( TYPE_ID :TREE );						--| type NT is new T; : son descripteur de type
    procedure CODE_RENOMMAGE_D_ENTREE	( SUBPROG_ENTRY_DECL :TREE );					--| procedure P renames T.E;
    procedure EMPILER_TACHE_RENOMMEE	( PROC_ID :TREE );						--| appel de P : la tache, avant les parametres
    procedure DEBUT_DE_BLOC		( BLOCK_ID :TREE );						--| CODE_BLOCK : un bloc du corps d'un accept est
    procedure FIN_DE_BLOC;										--| dans le namespace du cadre de l'accept

```


## `src/sem_phase/idl-sem_phase-def_util.adb`

### `GET_DEF_EXP_TYPE`

**Ancre**

```ada
      return GET_BASE_TYPE (D (AS_NAME, HEADER));
    elsif SOURCE_NAME.TY in CLASS_OBJECT_NAME then
      return GET_BASE_TYPE (D (SM_OBJ_TYPE, D (XD_SOURCE_NAME, DEF)));
```

**Bloc à remplacer**

```ada
    elsif SOURCE_NAME.TY in CLASS_TYPE_SPEC then
      if GET_BASE_TYPE (SOURCE_NAME).TY /= DN_TASK_SPEC then
```

**Bloc à insérer à la place**

```ada
    elsif SOURCE_NAME.TY in CLASS_TYPE_NAME then							--| tasking E5 : un nom (CLASS_TYPE_SPEC ne
      if GET_BASE_TYPE (SOURCE_NAME).TY /= DN_TASK_SPEC then						--| pouvait jamais etre vrai) : type tache nomme
											--| dans son corps (LRM 9.1(4))
```


## `src/sem_phase/idl-sem_phase-gen_subs.adb`

### `GREFFON`

**Ancre**

```ada
    NOM		: TREE;
    G		: ACCES_GREFFE	:= GREFFES;
  begin
```

**Bloc à remplacer**

```ada
    if ( ITEM.TY /= DN_SUBPROGRAM_BODY and then ITEM.TY /= DN_PACKAGE_BODY )
      or else D( AS_BODY, ITEM ).TY /= DN_STUB
```

**Bloc à insérer à la place**

```ada
    if ( ITEM.TY /= DN_SUBPROGRAM_BODY and then ITEM.TY /= DN_PACKAGE_BODY and then ITEM.TY /= DN_TASK_BODY )	--| TASKING E5 : AUSSI UN
      or else D( AS_BODY, ITEM ).TY /= DN_STUB									--| CORPS DE TACHE
```

### `BASE_SI_ATTRIBUT_BASE`

**Ancre**

```ada
  begin
    if A_SPEC( N_SPEC( NODE.TY ).NS_FIRST_A + RANG - 1 ).ATTR = SM_BASE_TYPE
      and then  VALEUR.TY in CLASS_TYPE_SPEC  and then  VALEUR.TY /= DN_INCOMPLETE
```

**Bloc à insérer après l'ancre**

```ada
      and then  A_ATTRIBUT( SM_BASE_TYPE, VALEUR )							--| TASKING E5 : PAS UN TYPE TACHE (cc1207b)
```

### `SOUCHES_MANQUANTES`

**Ancre**

```ada
    RESTE := LIST( D( AS_ITEM_S, BLOC ) );
    while not IS_EMPTY( RESTE ) loop
      POP( RESTE, ITEM );
```

**Bloc à remplacer**

```ada
      if ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY )
```

**Bloc à insérer à la place**

```ada
      if ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY or else ITEM.TY = DN_TASK_BODY )
```

### `NOTER_CORPS_CHARGES`

**Ancre**

```ada
        then
	  NOTER_UN_CORPS( UNITE, ITEM, INTEGER( UNITE.PG ) * 129,
			  ( INTEGER( UNITE.PG ) + DI( XD_NBR_PAGES, UNITE ) ) * 129 - 1 );
```

**Bloc à remplacer**

```ada
	elsif ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY then			--| LOT 78 : SOUS-UNITE D'UN CORPS GENERIQUE,
```

**Bloc à insérer à la place**

```ada
	elsif ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY				--| LOT 78 : SOUS-UNITE D'UN CORPS GENERIQUE,
	  or else ITEM.TY = DN_TASK_BODY								--| TASKING E5 : CORPS DE TACHE COMPRIS
	then
```


## `src/sem_phase/idl-sem_phase-nod_walk.adb`

### `CONTROLER_GOTO`

**Ancre**

```ada
    NB_ETIQUETTES	: NATURAL	:= 0;
    CHAINE		: TABLE_TREE;							--| SUITES ENGLOBANTES DU POINT COURANT
    PROFONDEUR	: NATURAL	:= 0;
```

**Bloc à insérer après l'ancre**

```ada
    BASE		: NATURAL	:= 0;						--| TASKING E5 : SUITES HORS DE L'ACCEPT COURANT
```

### `VISITER_INSTRUCTION`

**Ancre**

```ada
	    TROUVE := False;
	    for I in 1 .. NB_ETIQUETTES loop
	      if ETIQUETTES (I) = CIBLE then
```

**Bloc à remplacer**

```ada
	        for J in 1 .. PROFONDEUR loop
```

**Bloc à insérer à la place**

```ada
	        for J in BASE + 1 .. PROFONDEUR loop
```

### `VISITER_INSTRUCTION`

**Ancre**

```ada
	  SAUVE_BOUCLES	: constant NATURAL := NB_BOUCLES;
	  SAUVE_ACCEPT	: constant BOOLEAN := DANS_ACCEPT;
	begin
```

**Bloc à remplacer**

```ada
	  SAUVE := PROFONDEUR;
	  PROFONDEUR := 0;
	  NB_BOUCLES := 0;
	  DANS_ACCEPT := True;
	  VISITER_SUITE (D (AS_STM_S, STM));
	  PROFONDEUR := SAUVE;
```

**Bloc à insérer à la place**

```ada
	  SAUVE := BASE;								--| TASKING E5 : LES SUITES ENGLOBANTES RESTENT
	  BASE := PROFONDEUR;							--| DANS CHAINE (REMISE A ZERO, LA PROFONDEUR
	  NB_BOUCLES := 0;								--| LES FAISAIT ECRASER : GOTO REFUSE APRES
	  DANS_ACCEPT := True;							--| UN ACCEPT, c59002c)
	  VISITER_SUITE (D (AS_STM_S, STM));
	  BASE := SAUVE;
```

### `WALK`

**Ancre**

```ada

	SOURCE_DEF : TREE := MAKE_DEF_FOR_ID (SOURCE_NAME, H);
	BASE_TYPE  : TREE;
```

**Bloc à remplacer**

```ada
	TYPESET	 : TYPESET_TYPE;
	NB_ERREURS : INTEGER;
        begin
				-- EVALUATE AND RESOLVE THE TYPE MARK
	BASE_TYPE	     := GET_BASE_TYPE (EVAL_TYPE_MARK (TYPE_MARK_NAME));
	if REQ_UTIL.EST_EN_ATTENTE (EVAL_TYPE_MARK (TYPE_MARK_NAME)) then			--| LOT 95 (LRM 7.4.1 ; b74103i)
```

**Bloc à insérer à la place**

```ada
	MARQUE	 : TREE;
	TYPESET	 : TYPESET_TYPE;
	NB_ERREURS : INTEGER;
        begin
				-- EVALUATE AND RESOLVE THE TYPE MARK
	MARQUE	     := EVAL_TYPE_MARK (TYPE_MARK_NAME);					--| TASKING E5 : UNE SEULE EVALUATION ; LA SECONDE
	BASE_TYPE	     := GET_BASE_TYPE (MARQUE);						--| TROUVAIT LE PREFIXE DE P.T DEJA RESOLU
	if REQ_UTIL.EST_EN_ATTENTE (MARQUE) then						--| LOT 95 (LRM 7.4.1 ; b74103i)
```


## `src/sem_phase/idl-sem_phase-stm_walk.adb`

### `WALK_STM`

**Ancre**

```ada
	D (AS_NAME, STM, NAME);
	if NAME.PT = P and then NAME.TY = DN_USED_OBJECT_ID and then D (SM_DEFN, NAME).PT = P		--| LOT 99 (LRM 4.3.2)
	  and then D (SM_DEFN, NAME).TY in CLASS_OBJECT_NAME and then A_ATTRIBUT (SM_OBJ_TYPE, D (SM_DEFN, NAME))
```

**Bloc à remplacer**

```ada
	then
```

**Bloc à insérer à la place**

```ada
	  and then D (SM_OBJ_TYPE, D (SM_DEFN, NAME)).TY /= DN_ARRAY				--| TASKING E5 : UN OBJET D'UN TYPE TABLEAU NON
	then										--| CONTRAINT (FORMEL, RENOMMAGE) EST CONTRAINT
											--| PAR SA VALEUR (c85006a)
```


## `tests_TLALOC/divers_e5.ada`

### `en tete` … `DIVERS_E5`

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
-- divers_e5.ada : defauts sans rapport avec les taches, reveles par les tests du chapitre 9 (lot E5).
-- 1. renommage d'objet a marque selectionnee (P.T renames)
-- 2. renommage d'un tableau designe par un nom quelconque (P.all, R.C), puis d'un renommage ; formel in out
-- 3. agregat OTHERS affecte a un formel ou a un renommage de type non contraint, a une tranche qu'il lit
-- 4. nom developpe du parametre d'une boucle (L.I), GOTO vers un nom developpe, renommage du parametre
-- 5. allocateurs de types enumeres ; P.ALL'SIZE ; attribut de tableau a prefixe d'acces nul
with REPORT; use REPORT;
procedure DIVERS_E5 is

  type TAB is array (POSITIVE range <>) of INTEGER;
  type ACC_TAB is access TAB;

  package PACK1 is
    type PRIVY is private;
    ZERO : constant PRIVY;
    function SUIVANT (X : PRIVY) return PRIVY;
  private
    type PRIVY is range 0 .. 127;
    ZERO : constant PRIVY := 0;
  end PACK1;

  generic
    GA : in out TAB;
  package GENERIQUE is
  end GENERIQUE;

  type REC is record
    C : TAB (1 .. 3) := (others => 0);
  end record;

  package body PACK1 is
    function SUIVANT (X : PRIVY) return PRIVY is
    begin
      return X + 1;
    end SUIVANT;
  end PACK1;

  package body GENERIQUE is
  begin
    GA := (others => GA (GA'FIRST) + 1);
  end GENERIQUE;

  procedure INCREMENTER (PA : in out TAB) is
  begin
    PA := (others => PA (PA'FIRST) + 1);
  end INCREMENTER;

begin
  TEST ("DIVERS_E5", "DEFAUTS REVELES PAR LE CHAPITRE 9, HORS TACHES");

  declare									-- 1
    V1 : PACK1.PRIVY := PACK1.ZERO;
    XV1 : PACK1.PRIVY renames V1;
  begin
    XV1 := PACK1.SUIVANT (XV1);
    if PACK1."/=" (V1, PACK1.SUIVANT (PACK1.ZERO)) then  FAILED ("1 : P.T RENAMES");  end if;
  end;

  declare									-- 2
    A : ACC_TAB := new TAB'(0, 0, 0);
    R : REC;
    X : TAB renames A.all;
    Y : TAB renames X;
    Z : TAB renames R.C;
  begin
    if X'FIRST /= 1 or Y'LAST /= 3 or Z'LENGTH /= 3 then  FAILED ("2 : BORNES");  end if;
    Y := (Y (1) + 1, Y (2) + 1, Y (3) + 1);
    declare
      package G1 is new GENERIQUE (X);
      package G2 is new GENERIQUE (Z);
    begin
      null;
    end;
    if A.all /= (2, 2, 2) or R.C /= (1, 1, 1) then  FAILED ("2 : VALEURS");  end if;
  end;

  declare									-- 3
    T : TAB (1 .. 8) := (others => 0);
    X : TAB renames T (2 .. 4);
  begin
    INCREMENTER (X);
    X := (others => X (X'FIRST) + 1);
    if T /= (0, 2, 2, 2, 0, 0, 0, 0) then  FAILED ("3 : FORMEL, RENOMMAGE");  end if;
    T (X'RANGE) := (others => T (X'FIRST) + 1);
    if T /= (0, 3, 3, 3, 0, 0, 0, 0) then  FAILED ("3 : TRANCHE");  end if;
  end;

  BLOC :									-- 4
  declare
    N : INTEGER := 0;
    C : CHARACTER := '*';
  begin
    LP : for I in 1 .. 2 loop
      if BLOC.LP.I = IDENT_INT (2) or LP.I = IDENT_INT (1) then
        goto BLOC.SUITE;
      end if;
      C := '+';
      <<SUITE>>
      declare
        X : INTEGER renames I;
      begin
        N := N + X;
      end;
    end loop LP;
    if N /= 3 or C /= '*' then  FAILED ("4 : BOUCLE");  end if;
  end BLOC;

  declare									-- 5
    type COULEUR is (ROUGE, VERT, BLEU);
    type ACC_CAR is access CHARACTER;
    type ACC_COU is access COULEUR;
    type ACC_REC is access REC;
    type FIXE is array (1 .. 4) of INTEGER;
    type ACC_FIXE is access FIXE;
    PC : ACC_CAR := new CHARACTER;
    PE : ACC_COU := new COULEUR;
    PR : ACC_REC := new REC;
    PF : ACC_FIXE;
    N : INTEGER;
  begin
    PC.all := 'A';
    PE.all := BLEU;
    if PC.all /= IDENT_CHAR ('A') or PE.all /= BLEU then  FAILED ("5 : ALLOCATEURS");  end if;
    if PR.all'SIZE /= REC'SIZE then  FAILED ("5 : 'SIZE");  end if;
    begin
      N := IDENT_INT (PF'FIRST);
      FAILED ("5 : PAS DE CONSTRAINT_ERROR - 'FIRST");
    exception
      when CONSTRAINT_ERROR =>  null;
    end;
    begin
      N := IDENT_INT (PF'LENGTH);
      FAILED ("5 : PAS DE CONSTRAINT_ERROR - 'LENGTH");
    exception
      when CONSTRAINT_ERROR =>  null;
    end;
  end;

  RESULT;
end DIVERS_E5;
```


## `tests_TLALOC/vtaches1.ada`

### `ECHECS` … `VTACHES1`

**Ancre**

```ada
    begin
      NOTER ('!');
    exception
```

**Bloc à remplacer**

```ada
      when others =>  NOTER ('!');
    end;
  exception
    when TASKING_ERROR =>  NOTER ('T');
```

**Bloc à insérer à la place**

```ada
      when TASKING_ERROR =>  NOTER ('T');					-- LRM 9.3(3) : levee apres le BEGIN du bloc,
      when others =>  NOTER ('!');						-- donc traitee par le bloc lui-meme
    end;
  exception
    when others =>  NOTER ('?');
```


## `tests_TLALOC/vtaches5.ada`

### `en tete` … `VTACHES5`

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
-- vtaches5.ada : tasking, lot E5 (ouverture du chapitre 9 de l'ACVC). Vrai Ada 83.
-- 1. nom de l'unite tache dans son corps (type et tache simple) : attribut, parametre, appel, abort
-- 2. type tache derive, type prive complete par un type tache, conversion, appartenance, 'SIZE, 'ADDRESS
-- 3. entree d'une tache englobante appelee sans prefixe par une tache interieure
-- 4. tableau de taches (liste d'activation), tache qui s'avorte dans un rendez-vous
-- 5. activation : TASKING_ERROR traitee par le bloc ; paquetage sans corps ; corps facultatif
-- 6. bloc declare dans un accept, avec une tache et un traite-exception
-- 7. famille : indice evalue avant les parametres, bornes controlees ; PRIORITY non statique ignore
-- 8. entrees renommees en procedures ; tableau de taches alloue, tranche renommee
with REPORT; use REPORT;
with SYSTEM;
procedure VTACHES5 is

  TRACE	: STRING (1 .. 40)	:= (others => ' ');
  LONGUEUR	: NATURAL		:= 0;

  procedure NOTER (C : CHARACTER) is
  begin
    if LONGUEUR < TRACE'LAST then
      LONGUEUR := LONGUEUR + 1;
      TRACE (LONGUEUR) := C;
    end if;
  end NOTER;

  procedure VERIFIER (ATTENDUE, TITRE : STRING) is
  begin
    if TRACE (1 .. LONGUEUR) /= ATTENDUE then
      FAILED (TITRE & " : TRACE = " & TRACE (1 .. LONGUEUR) & ", ATTENDUE = " & ATTENDUE);
    end if;
    LONGUEUR := 0;
  end VERIFIER;

  -- 1. nom de l'unite dans son corps

  procedure NOMS is
    task type TT is
      entry E;
    end TT;
    task T is
      entry E;
    end T;
    X : TT;
    procedure P (Q : TT) is
    begin
      if Q'CALLABLE then  NOTER ('p');  end if;
    end P;
    task body TT is
    begin
      if TT'CALLABLE and not TT'TERMINATED then  NOTER ('c');  end if;
      P (TT);
      select
        TT.E;
      else
        NOTER ('e');
      end select;
      abort TT;
      NOTER ('!');
    end TT;
    task body T is
    begin
      select
        T.E;
      or
        delay 0.05;
        NOTER ('d');
      end select;
      abort T;
      NOTER ('!');
    end T;
  begin
    delay 0.3;
    if not X'TERMINATED or not T'TERMINATED then  NOTER ('?');  end if;
  end NOMS;

  -- 2. types derives et prives

  package PRIVES is
    type LT is limited private;
    procedure APPELER (X : LT; N : in out INTEGER);
  private
    task type LT is
      entry E (N : in out INTEGER);
    end LT;
  end PRIVES;

  package body PRIVES is
    procedure APPELER (X : LT; N : in out INTEGER) is
    begin
      X.E (N);
    end APPELER;
    task body LT is
    begin
      accept E (N : in out INTEGER) do
        N := N + 1;
      end E;
    end LT;
  end PRIVES;

  procedure DERIVES is
    task type T is
      entry E (X : in out INTEGER);
    end T;
    type NT is new T;
    A : T;
    B : NT;
    C : PRIVES.LT;
    V : INTEGER := 0;
    task body T is
    begin
      accept E (X : in out INTEGER) do
        X := X + 10;
      end E;
    end T;
    procedure ADRESSE (X : SYSTEM.ADDRESS) is
    begin
      NOTER ('a');
    end ADRESSE;
  begin
    if B in NT and not (A not in T) then  NOTER ('m');  end if;
    if T (B)'CALLABLE then  NOTER ('c');  end if;
    if T'SIZE = NT'SIZE and B'SIZE >= T'SIZE and T'BASE'SIZE > 0 then  NOTER ('s');  end if;
    ADRESSE (T'ADDRESS);
    ADRESSE (B'ADDRESS);
    A.E (V);
    B.E (V);
    PRIVES.APPELER (C, V);
    if V /= 21 then  FAILED ("DERIVES : V =" & INTEGER'IMAGE (V));  end if;
  end DERIVES;

  -- 3. entree d'une tache englobante

  procedure ENGLOBANTES is
    task REGISTRE is
      entry SYNC;
    end REGISTRE;
    task type SERVEUR is
      entry SYNC;
    end SERVEUR;
    S : SERVEUR;
    task body REGISTRE is
      task INTERIEURE;
      task body INTERIEURE is
      begin
        SYNC;									-- REGISTRE.SYNC, pas la sienne
        NOTER ('1');
      end INTERIEURE;
    begin
      accept SYNC;
    end REGISTRE;
    task body SERVEUR is
      task INTERIEURE;
      task body INTERIEURE is
      begin
        SYNC;									-- l'entree de la tache qui execute SERVEUR
        NOTER ('2');
      end INTERIEURE;
    begin
      accept SYNC;
    end SERVEUR;
  begin
    null;
  end ENGLOBANTES;

  -- 4. tableau de taches, avortement de soi dans un rendez-vous

  procedure TABLEAUX is
    task type TT is
      entry E (P : INTEGER);
      entry BYE;
    end TT;
    X : array (1 .. 3) of TT;
    task body TT is
    begin
      accept E (P : INTEGER) do
        if P = 1 then
          abort TT;
          accept BYE;
        end if;
        NOTER (CHARACTER'VAL (CHARACTER'POS ('0') + P));
      end E;
    end TT;
  begin
    begin
      X (1).E (1);
      NOTER ('!');
    exception
      when TASKING_ERROR =>  NOTER ('T');
    end;
    X (2).E (2);
    X (3).E (3);
  end TABLEAUX;

  -- 5. activation

  procedure ACTIVATIONS is
    N : INTEGER := 0;
    task type TT is
      entry E;
    end TT;
    task body TT is
    begin
      N := N + 1;
      accept E;
    end TT;
  begin
    begin
      declare
        task type MAUVAISE;
        M : MAUVAISE;
        task body MAUVAISE is
          X : POSITIVE := IDENT_INT (0);						-- CONSTRAINT_ERROR a l'activation
        begin
          NOTER ('!');
        end MAUVAISE;
      begin
        NOTER ('!');
      exception
        when TASKING_ERROR =>  NOTER ('T');						-- LRM 9.3(3)
      end;
    exception
      when others =>  NOTER ('?');
    end;
    declare
      package SANS_CORPS is
        A : TT;
      end SANS_CORPS;
      I : INTEGER := N;								-- pas encore activee (LRM 9.3(2))
      package FACULTATIF is
        B : TT;
      end FACULTATIF;
      package body FACULTATIF is
      begin
        B.E;									-- activee a ce BEGIN
        NOTER ('f');
      exception
        when others =>  NOTER ('?');
      end FACULTATIF;
    begin
      if I /= 0 then  NOTER ('?');  end if;
      SANS_CORPS.A.E;
      NOTER ('s');
    end;
  end ACTIVATIONS;

  -- 6. bloc dans un accept

  procedure BLOCS is
    subtype PETIT is INTEGER range 1 .. 10;
    task T is
      entry E (M, N : in out INTEGER);
    end T;
    V, W : INTEGER := 0;
    task body T is
      FAUTE : PETIT;
    begin
      accept E (M, N : in out INTEGER) do
        begin
          M := IDENT_INT (1);
          FAUTE := IDENT_INT (11);
          NOTER ('!');
        exception
          when CONSTRAINT_ERROR =>  NOTER ('c');
        end;
        declare
          X : INTEGER renames N;
          task INTERNE is
            entry I (K : out INTEGER);
          end INTERNE;
          task body INTERNE is
          begin
            accept I (K : out INTEGER) do
              K := 7;
            end I;
          end INTERNE;
        begin
          INTERNE.I (X);
        end;
      end E;
    end T;
  begin
    T.E (V, W);
    if V /= 1 or W /= 7 then  FAILED ("BLOCS : V, W");  end if;
  end BLOCS;

  -- 7. familles, priorite

  procedure FAMILLES is
    type ENUM is (ALPHA, BETA, GAMMA);
    subtype SOUS is ENUM range ALPHA .. BETA;
    function PRIO return SYSTEM.PRIORITY is
    begin
      NOTER ('!');
      return SYSTEM.PRIORITY'FIRST;
    end PRIO;
    function INDICE return INTEGER is
    begin
      NOTER ('i');
      return 2;
    end INDICE;
    function PARAM return INTEGER is
    begin
      NOTER ('p');
      return 5;
    end PARAM;
    task T is
      entry F (1 .. 3) (X : INTEGER);
      pragma PRIORITY (PRIO);							-- non statique : ignore, non evalue
    end T;
    task body T is
    begin
      accept F (2) (X : INTEGER) do
        if X = 5 then  NOTER ('f');  end if;
      end F;
    end T;
  begin
    T.F (INDICE) (PARAM);
    begin
      declare
        task U is
          entry G (SOUS range ALPHA .. GAMMA);					-- CONSTRAINT_ERROR
        end U;
        task body U is
        begin
          NOTER ('!');
        end U;
      begin
        NOTER ('!');
      end;
    exception
      when CONSTRAINT_ERROR =>  NOTER ('c');
    end;
  end FAMILLES;

  -- 8. renommages, allocateurs

  procedure RENOMMAGES is
    task type TT is
      entry E (X : in out INTEGER);
      entry F (1 .. 3) (X : in out INTEGER);
    end TT;
    type TAB is array (POSITIVE range <>) of TT;
    type ACC_TAB is access TAB;
    A, B : TT;
    V : INTEGER := 0;
    function QUI return INTEGER is
    begin
      V := V + 100;
      return 2;
    end QUI;
    task body TT is
    begin
      loop
        select
          accept E (X : in out INTEGER) do
            X := X + 1;
          end E;
        or
          accept F (2) (X : in out INTEGER) do
            X := X + 10;
          end F;
        or
          terminate;
        end select;
      end loop;
    end TT;
  begin
    declare
      procedure PA (X : in out INTEGER) renames A.E;
      procedure PB (X : in out INTEGER) renames B.F (QUI);				-- QUI evaluee une fois, ici
      procedure PC (X : in out INTEGER) renames PB;
    begin
      PA (V);
      PB (V);
      PC (V);
    end;
    if V /= 121 then  FAILED ("RENOMMAGES : V =" & INTEGER'IMAGE (V));  end if;
    declare
      P : ACC_TAB := new TAB (1 .. 4);
      X : TAB renames P (3 .. 4);
      W : INTEGER := 0;
    begin
      for J in X'RANGE loop
        X (J).E (W);
      end loop;
      P (1).F (2) (W);
      if W /= 12 or X'FIRST /= 3 then  FAILED ("RENOMMAGES : W =" & INTEGER'IMAGE (W));  end if;
    end;
  end RENOMMAGES;

begin
  TEST ("VTACHES5", "TASKING E5 : CAS REVELES PAR LE CHAPITRE 9 DE L'ACVC");
  NOMS;
  VERIFIER ("cped", "NOMS");
  DERIVES;
  VERIFIER ("mcsaa", "DERIVES");
  ENGLOBANTES;
  VERIFIER ("12", "ENGLOBANTES");
  TABLEAUX;
  VERIFIER ("T23", "TABLEAUX");
  ACTIVATIONS;
  VERIFIER ("Tfs", "ACTIVATIONS");
  BLOCS;
  VERIFIER ("c", "BLOCS");
  FAMILLES;
  VERIFIER ("ipfc", "FAMILLES");
  RENOMMAGES;
  VERIFIER ("", "RENOMMAGES");
  RESULT;
end VTACHES5;
```

