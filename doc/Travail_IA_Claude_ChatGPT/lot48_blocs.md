# Lot 48 — Débordements des entiers étroits ; 'SUCC, 'PRED, 'VAL contre le type de base

Deux fichiers de l'expanseur changent : `src/expander/expander.adb` et `src/expander/expander-expressions.adb`. Le
patch `lot48.patch` s'applique sur l'état du lot 47 (`patch -p1`). Nouveau témoin : `ovfi1`.

## Ce qui change

1. **Résultat d'un opérateur arithmétique prédéfini d'un type entier étroit** (LRM 4.5, 4.5.7 ; LLIR V8,
   « Arithmétique entière » : pour INTEGER et les types plus étroits, le contrôle reste au code engendré).
   - Concerne `+`, `−`, `*`, `/`, `**`, `−` unaire et `ABS`, pour un type dont le type de base fait moins de 64 bits :
     INTEGER, SHORT_INTEGER, et les types `RANGE` qui en dérivent, dont la base est l'un d'eux.
   - Le calcul se fait sur 64 bits sans faute. Le résultat est ensuite comparé aux bornes **statiques** du type de base,
     avec `NUMERIC_ERROR` hors de celles-ci (`CODE_CONTROLE_TYPE_DE_BASE` : `DUP`, `LI`, `CLT`, `BT`, deux fois).
   - Un résultat intermédiaire hors du sous-type mais dans le type de base passe, comme le veut le LRM. Par exemple,
     `A + B − B` pour `TYPE T IS RANGE 1 .. 100` passe, la base étant SHORT_INTEGER.
   - Ne sont pas contrôlés ici :
     - les types de 64 bits, contrôlés par la machine (lot 46) ;
     - les formels génériques et les bornes non statiques ;
     - le code compilé sous `pragma SUPPRESS` (`CHECKS_ENABLED`).
2. **`'SUCC`, `'PRED` et `'VAL`** (LRM 3.5.5) : CONSTRAINT_ERROR hors du type de base, entiers et énumérations
   (positions `0 .. n−1`, sans clause de représentation).
   - **Choix d'implantation** : `CHARACTER'VAL` n'est pas contrôlé. CHARACTER a 128 valeurs en Ada 83, mais TARGET_CODE
     écrit son binaire par `CHARACTER'VAL` d'octets `0 .. 255` (`BIO.WRITE`), et le runtime transporte des octets de
     la même façon.
   - `CHARACTER'SUCC` et `CHARACTER'PRED` restent contrôlés.
3. **`MAX_LABEL` : 10 000 → 1 000 000.** `EXPANDER.EXPRESSIONS` dépassait 10 000 étiquettes. `NEW_LABEL` levait alors
   CONSTRAINT_ERROR à la compilation de l'unité par T1, et le `.FINC` restait tronqué (« déclaration dupliquée »
   au CODE).

**Piège rencontré (outillage, pas le compilateur).**
- Le compteur `T` d'`ADA__LIB.CTL` augmente à chaque compilation. Au-delà de 32 767, les estampilles d'unités
  (attributs entiers `DI`, sur 16 bits) ne se relisent plus (`idl.adb:648`, `discriminant check failed`, au
  chargement d'une unité). Ce défaut est indépendant du lot, car le T1 gnat échoue aussi.
- Après de nombreuses autocompilations dans la même autoracine, il faut remettre l'`ADA__LIB.CTL` du dépôt (compteur
  25 095). `outils/autocomp.sh` le fait désormais.
- C'est une limite latente de TLALOC (bibliothèque très souvent recompilée), consignée dans la passation.

## Résultats

- T1m : 943 → **963** (+20), 0 perdu.
  - Gagnés : c35502k, c35503k, c35505a, c35505b, c35505f, c35508g, c35508k, c45304a/b, c45412a/b, c45504a/b,
    c45613a/b, c45632a/b, c48006b, c64106a, c85009a.
- Changements de catégorie, d'échec à échec :
  - c43206a et c46014a passent de plantage à échec ;
  - cc1304b, un générique, passe d'échec à CONSTRAINT_ERROR, sur un `'SUCC` d'une valeur fausse venue du mécanisme
    des génériques.
- T2 : 943 → **963**, mêmes gains, 0 perdu. Sur T2, cc1304b ne change pas.
- Les 83 témoins passent avec T1 et avec T2 (`ovfi1` compris ; 13 de ses contrôles échouent au lot 47).
- Point fixe T2 = T3 : 9 411 416 octets (+205 Ko, environ 2 %). TLALOC compilé avec tous ces contrôles n'en
  déclenche aucun.

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `src/expander/expander-expressions.adb`

### CODE_ATTRIBUTE, 'PRED : contrôle contre le type de base

**Ancre**

```ada
	TROU( "CODE_ATTRIBUTE 'PRED : forme directe AS_EXP imprevue" );
        end if;
        PUT_LINE( tab & "DEC" );
```

**Bloc à insérer après l'ancre**

```ada
        CODE_CONTROLE_TYPE_DE_BASE( PREFIX_TYPE_SPEC, "STANDARD.ce_raise_", DISCRET => TRUE );		--| lot 48 : LRM 3.5.5
```

### CODE_ATTRIBUTE, 'SUCC : contrôle contre le type de base

**Ancre**

```ada
	TROU( "CODE_ATTRIBUTE 'SUCC : forme directe AS_EXP imprevue" );
        end if;
        PUT_LINE( tab & "INC" );
```

**Bloc à insérer après l'ancre**

```ada
        CODE_CONTROLE_TYPE_DE_BASE( PREFIX_TYPE_SPEC, "STANDARD.ce_raise_", DISCRET => TRUE );		--| lot 48 : LRM 3.5.5
```

### CODE_ATTRIBUTE, 'VAL : contrôle contre le type de base

**Ancre**

```ada
        if  D( AS_EXP, ATTRIBUTE ) /= TREE_VOID  then
	TROU( "CODE_ATTRIBUTE 'VAL : forme directe AS_EXP imprevue" );
        end if;
```

**Bloc à insérer après l'ancre**

```ada
        CODE_CONTROLE_TYPE_DE_BASE( PREFIX_TYPE_SPEC, "STANDARD.ce_raise_", DISCRET => TRUE, OCTETS_PERMIS => TRUE );		--| lot 48 : LRM 3.5.5
```

### Nouvelle procédure CODE_CONTROLE_TYPE_DE_BASE (avant CODE_FUNCTION_CALL)

**Ancre**

```ada
  end	CODE_RECORD_EQUALITY;
	--------------------


```

**Bloc à insérer après l'ancre**

```ada
			-------------------------
  procedure		CODE_CONTROLE_TYPE_DE_BASE	( RES_TYPE :TREE;
						  EXCEPTION_LBL :STRING := "STANDARD.ne_raise_";
						  DISCRET :BOOLEAN := FALSE;
						  OCTETS_PERMIS :BOOLEAN := FALSE )
  is			-------------------------
	--| DISCRET (attributs 'SUCC, 'PRED, 'VAL, LRM 3.5.5) : CONSTRAINT_ERROR hors du type de
	--| base, enumerations comprises (positions 0 .. n-1, sans clause de representation).
	--| Lot 48 (LRM 4.5, 4.5.7 ; LLIR V8, « Arithmetique entiere ») : le resultat d'un
	--| operateur arithmetique predefini d'un type entier dont le type de base fait moins de
	--| 64 bits (INTEGER, SHORT_INTEGER, et les types derives d'eux) est calcule sur 64 bits
	--| sans faute ; le code engendre le compare aux bornes du TYPE DE BASE (statiques) et
	--| leve NUMERIC_ERROR hors de celles-ci.  Les types de 64 bits sont controles par la
	--| machine (faute 129, lot 46).  Formels generiques et bornes non statiques : rien.
	--| Pile : resultat au sommet, PRESERVE.
    use ENTIERS_EXACTS;
    T		: TREE;
    BASE		: TREE;
    INTERVALLE	: TREE;
    BAS, HAUT	: TREE;
  begin
    if  not CODI.CHECKS_ENABLED  or else  RES_TYPE = TREE_VOID  then
      return;
    end if;
    T := FULL_TYPE_VIEW( RES_TYPE );
    if  DISCRET  and then  T /= TREE_VOID  and then  T.TY = DN_ENUMERATION  then
      declare
        LITS	: SEQ_TYPE	:= LIST( D( SM_LITERAL_S, D( SM_BASE_TYPE, T ) ) );
        LIT	: TREE;
        N	: INTEGER		:= 0;
      begin
        while  not IS_EMPTY( LITS )  loop
	POP( LITS, LIT );
	if  DI( SM_REP, LIT ) /= N  then
	  return;									--| clause de representation : rien
	end if;
	N := N + 1;
        end loop;
        if  N = 0  then
	return;
        end if;
        if  OCTETS_PERMIS  and then  N = 128  and then  PRINT_NAME( D( LX_SYMREP, D( XD_SOURCE_NAME, D( SM_BASE_TYPE, T ) ) ) ) = "CHARACTER"  then
	return;									--| CHARACTER'VAL : 128 valeurs en Ada 83, mais le
        end if;									--| runtime et TARGET_CODE transportent des octets
										--| 0 .. 255 par CHARACTER'VAL (BIO.WRITE du binaire) :
										--| pas de controle (choix d'implantation, lot 48) ;
										--| 'SUCC et 'PRED restent controles
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "LI" & tab & "0" );
        PUT_LINE( tab & "CLT" );
        PUT_LINE( tab & "BT" & tab & EXCEPTION_LBL );
        PUT_LINE( tab & "DUP" );
        PUT_LINE( tab & "LI" & tab & IMAGE( N - 1 ) );
        PUT_LINE( tab & "CGT" );
        PUT_LINE( tab & "BT" & tab & EXCEPTION_LBL );
      end;
      return;
    end if;
    if  T = TREE_VOID  or else  T.TY /= DN_INTEGER  then
      return;
    end if;
    if  CODI.IN_GENERIC_BODY  and then  IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, T ) )  then
      return;
    end if;
    BASE := D( SM_BASE_TYPE, T );
    if  BASE = TREE_VOID  or else  BASE.TY /= DN_INTEGER  then
      return;
    end if;
    INTERVALLE := D( SM_RANGE, BASE );
    if  INTERVALLE = TREE_VOID  or else  INTERVALLE.TY /= DN_RANGE  then
      return;
    end if;
    BAS  := D( SM_VALUE, D( AS_EXP1, INTERVALLE ) );
    HAUT := D( SM_VALUE, D( AS_EXP2, INTERVALLE ) );
    if  BAS = TREE_VOID  or else  HAUT = TREE_VOID  then
      return;
    end if;
    declare
      B	: ENTIER_EXACT	:= LIRE( PRINT_NUM( BAS ) );
      H	: ENTIER_EXACT	:= LIRE( PRINT_NUM( HAUT ) );
    begin
      if  EGAL( B, EXACT( LONG_INTEGER'FIRST ) )  and then  EGAL( H, EXACT( LONG_INTEGER'LAST ) )  then
        return;										--| 64 bits : faute 129 de la machine
      end if;
      if  not TIENT_64( B )  or else  not TIENT_64( H )  then
        return;
      end if;
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( B ) );
      PUT_LINE( tab & "CLT" );
      PUT_LINE( tab & "BT" & tab & EXCEPTION_LBL );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LI" & tab & IMAGE_EXACTE( H ) );
      PUT_LINE( tab & "CGT" );
      PUT_LINE( tab & "BT" & tab & EXCEPTION_LBL );
    end;
  end	CODE_CONTROLE_TYPE_DE_BASE;
	-------------------------


```

### CODE_DN_BLTN_OPERATOR_ID, "+", "-", "*", "/" entiers

**Ancre**

```ada
        end if;

        if    OP_STR = """+"""   then
```

**Bloc à remplacer**

```ada
	if IS_FLOAT then PUT_LINE( tab & "FADD" ); else PUT_LINE( tab & "ADD" ); end if;
        elsif OP_STR = """-"""   then
	if IS_FLOAT then PUT_LINE( tab & "FSUB" ); else PUT_LINE( tab & "SUB" ); end if;
        elsif OP_STR = """*"""   then
	if IS_FLOAT then PUT_LINE( tab & "FMUL" ); else PUT_LINE( tab & "MUL" ); end if;
        elsif OP_STR = """/"""   then
	if IS_FLOAT then
	  PUT_LINE( tab & "FDIV" );
	else
	  CODE_ZERO_DIVIDE_CHECK;								-- E-E
	  PUT_LINE( tab & "DIV"	);
```

**Bloc à insérer à la place**

```ada
	if IS_FLOAT then PUT_LINE( tab & "FADD" ); else PUT_LINE( tab & "ADD" ); CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE ); end if;
        elsif OP_STR = """-"""   then
	if IS_FLOAT then PUT_LINE( tab & "FSUB" ); else PUT_LINE( tab & "SUB" ); CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE ); end if;
        elsif OP_STR = """*"""   then
	if IS_FLOAT then PUT_LINE( tab & "FMUL" ); else PUT_LINE( tab & "MUL" ); CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE ); end if;
        elsif OP_STR = """/"""   then
	if IS_FLOAT then
	  PUT_LINE( tab & "FDIV" );
	else
	  CODE_ZERO_DIVIDE_CHECK;								-- E-E
	  PUT_LINE( tab & "DIV"	);
	  CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE );						--| lot 48 : FIRST / -1
```

### CODE_DN_BLTN_OPERATOR_ID, "**" : 2 ** N par décalage

**Ancre**

```ada
	elsif  PRM_1.TY = DN_NUMERIC_LITERAL  and then  DI( SM_VALUE, PRM_1 ) = 2  then
	  PUT_LINE( tab & "DEC" );
	  PUT_LINE( tab & "SHL" );
```

**Bloc à insérer après l'ancre**

```ada
	  CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE );						--| lot 48
```

### CODE_DN_BLTN_OPERATOR_ID, "**" : appel de INTEGER_POW

**Ancre**

```ada
	      PUT_LINE( tab & "LQ  " & LVL_STR & ", " & POW_X );					-- puis N (sommet)
	      PUT_LINE( tab & "CALL" & tab & "STANDARD. ,INTEGER_POW_L7" );				-- ATTENTION a ceci : changer synchro avec STANDARD
	    end;
```

**Bloc à insérer après l'ancre**

```ada
	    CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE );						--| lot 48
```

### CODE_DN_BLTN_OPERATOR_ID, "-" et ABS unaires

**Ancre**

```ada
	return;
<<UNARY>>
	if  OP_STR = """-"""   then
```

**Bloc à remplacer**

```ada
	  if IS_FLOAT then PUT_LINE( tab & "FNEG" ); else PUT_LINE( tab & "NEG" ); end if;
	end if;
	if  OP_STR = """ABS"""  then
	if  IS_FLOAT  then PUT_LINE( tab & "FABS" ); else PUT_LINE( tab & "ABS" ); end if;
	end if;

	if  OP_STR = """NOT"""  then
```

**Bloc à insérer à la place**

```ada
	  if IS_FLOAT then PUT_LINE( tab & "FNEG" ); else PUT_LINE( tab & "NEG" ); CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE ); end if;
	end if;
	if  OP_STR = """ABS"""  then
	if  IS_FLOAT  then PUT_LINE( tab & "FABS" ); else PUT_LINE( tab & "ABS" ); CODE_CONTROLE_TYPE_DE_BASE( RES_TYPE ); end if;
	end if;

	if  OP_STR = """NOT"""  then
```


## `src/expander/expander.adb`

### Spécification d'UTILS : MAX_LABEL

**Ancre**

```ada
    tab				: CHARACTER	renames ASCII.HT;

    MAX_INSTR			: constant		:= 10_000;				--| NB MAX D'INSTRUCTIONS
```

**Bloc à remplacer**

```ada
    MAX_LABEL			: constant		:= 10_000;				--| NB MAX D'ETIQUETTES DE SAUT
```

**Bloc à insérer à la place**

```ada
    MAX_LABEL			: constant		:= 1_000_000;				--| NB MAX D'ETIQUETTES DE SAUT (lot 48 : 10_000 atteint par EXPANDER.EXPRESSIONS)
```

### Spécification d'EXPRESSIONS : CODE_CONTROLE_TYPE_DE_BASE

**Ancre**

```ada
    procedure CODE_STATIC_FIXED_VALUE	( VALUE, FIXED_TYPE :TREE;  BORNE_DE_TYPE :BOOLEAN := FALSE );			--| lot 42 : calcul exact ; BORNE_DE_TYPE, LRM 3.5.9
    function  VALEUR_FIXE_STATIQUE	( EXP, FIXED_TYPE :TREE )		return TREE;				--| lot 42 : SM_VALUE reel de EXP si FIXED_TYPE est un fixe
								--| non formel, sinon TREE_VOID (LRM 4.9)
```

**Bloc à insérer après l'ancre**

```ada
    procedure CODE_CONTROLE_TYPE_DE_BASE	( RES_TYPE :TREE;
					  EXCEPTION_LBL :STRING := "STANDARD.ne_raise_";
					  DISCRET :BOOLEAN := FALSE;
					  OCTETS_PERMIS :BOOLEAN := FALSE );					--| lot 48 : resultat dans le type de base (LRM 4.5, 3.5.5)
```

