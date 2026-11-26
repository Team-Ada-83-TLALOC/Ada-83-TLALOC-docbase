# Lot 12 — '/=' implicite d'un '=' utilisateur : appel du '=' puis négation

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander.adb`

### Spécification de CODI (dans expander.adb) — déclaration de ORIGINE_EGALITE

**Ancre**

```ada
    function  CODE_DATA_TYPE_OF	( EXP_OR_TYPE_SPEC :TREE )		return CHARACTER;

    procedure LOAD_MEM		( DEFN :TREE );
    procedure STORE			( DEST_DEFN :TREE );

    function  SUBPROGRAM_ORIGIN	( DEFN :TREE )			return TREE;
```

**Bloc à insérer après l'ancre**

```ada
    function  ORIGINE_EGALITE	( DEFN :TREE )			return TREE;			-- "/=" implicite -> origine de son "="
```


## `expander-utils.adb`

### ORIGINE_EGALITE — nouvelle fonction, après SUBPROGRAM_ORIGIN

**Ancre**

```ada
    return  RESULT;

end	SUBPROGRAM_ORIGIN;
	-----------------


```

**Bloc à insérer après l'ancre**

```ada
		--^^^^^^^^^^^^^^^--
  function	  ORIGINE_EGALITE		( DEFN :TREE )	return TREE
  is		-----------------
		-- LRM 6.7 : le "/=" implicite qui accompagne un "=" declare
		-- par l'utilisateur (SM_UNIT_DESC = DN_IMPLICIT_NOT_EQ) n'a
		-- pas de corps ; il vaut NOT ( "=" ).  Rend l'origine de ce
		-- "=" (SM_EQUAL) ; DEFN inchange dans tout autre cas.  A
		-- l'appelant d'emettre la negation.
    UD	: TREE	:= D( SM_UNIT_DESC, DEFN );

  begin
    if  UD /= TREE_VOID  and then  UD /= TREE_NIL  and then  UD.TY = DN_IMPLICIT_NOT_EQ  then
      return  SUBPROGRAM_ORIGIN( D( SM_EQUAL, UD ) );
    end if;
    return  DEFN;

  end	ORIGINE_EGALITE;
	---------------


```


## `expander-instructions.adb`

### CODE_PROCEDURE_CALL — déclarations : ORIGINE, NEGATION, PROC_ID

**Ancre**

```ada

				-------------------
  procedure			CODE_PROCEDURE_CALL		( PROCEDURE_CALL :TREE; USED_NAME_ID : TREE )
  is
    NORM_ACT_PRM_S  : SEQ_TYPE	:= LIST( D( SM_NORMALIZED_PARAM_S, PROCEDURE_CALL ) );

```

**Bloc à remplacer**

```ada
    PROC_ID	: TREE		:= SUBPROGRAM_ORIGIN( D( SM_DEFN, USED_NAME_ID ) );
```

**Bloc à insérer à la place**

```ada
    ORIGINE	: TREE		:= SUBPROGRAM_ORIGIN( D( SM_DEFN, USED_NAME_ID ) );
    NEGATION	:constant BOOLEAN	:= D( SM_UNIT_DESC, ORIGINE ).TY = DN_IMPLICIT_NOT_EQ;		--| "/=" implicite : appel du "=", puis NOT
    PROC_ID	: TREE		:= ORIGINE_EGALITE( ORIGINE );
```

### CODE_PROCEDURE_CALL — négation après le CALL

**Ancre**

```ada
    else
      PUT( tab & "CALL" & tab );
      CODI.REGIONS_PATH( PROC_ID );
      PUT_LINE( " ," & SUB_NAME & '_' & LABEL_STR( LBL ) );
    end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  NEGATION  then										--| "/=" implicite : NOT du resultat booleen
      PUT_LINE( tab & "LI" & tab & "1" );								--| du "=" (LRM 6.7)
      PUT_LINE( tab & "OUX" );
    end if;

```

