# Tasking N3 : extension de MACHINE_CODE (ASM_OP_R)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `machine_code.ads`

### après le type `ASM_OP_S`

**Ancre**

```ada
			  CELLULE	: ASM_CELLULE;
			end record;

```

**Bloc à insérer après l'ancre**

```ada
			-- Branchement vers une etiquette du run-time : EXC_RAISE designe STANDARD.exc_raise_, ou
			-- arrive tout RAISE une fois l'identite de l'exception rangee dans EXCEPTIONS_CURRENT.
  type ASM_ETIQUETTE	is (EXC_RAISE, CE_RAISE, NE_RAISE, PE_RAISE);

  type ASM_OP_R		is record
			  OPCODE	  : ASM_OPCODE_B;
			  ETIQUETTE : ASM_ETIQUETTE;
			end record;

```


## `expander-instructions.adb`

### procédure `CODE_CODE`, après la branche `ASM_OP_S`

**Ancre**

```ada
	  PUT_LINE( tab & "0, STANDARD." & PRINT_NAME( D( LX_SYMREP, USED_OBJECT_ID ) ) & "_disp" );
	end if;

```

**Bloc à insérer après l'ancre**

```ada
				-- BRANCHEMENT VERS UNE ETIQUETTE DU RUN-TIME (MACHINE_CODE.ASM_OP_R)

        elsif  OP_TYPE_STR = "ASM_OP_R"  then
	POP( CHOICE_LIST, CHOICE_EXP );
	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "OPCODE"  then
	  PUT( tab & PRINT_NAME( D( LX_SYMREP, USED_OBJECT_ID ) ) );
	end if;

	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "ETIQUETTE"  then
	  declare
	    LITTERAL	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, USED_OBJECT_ID ) );		-- EXC_RAISE : STANDARD.exc_raise_
	    NOM		: STRING( LITTERAL'RANGE );
	  begin
	    for  I in LITTERAL'RANGE  loop
	      if  LITTERAL( I ) in 'A' .. 'Z'  then
	        NOM( I ) := CHARACTER'VAL( CHARACTER'POS( LITTERAL( I ) ) + 32 );
	      else
	        NOM( I ) := LITTERAL( I );
	      end if;
	    end loop;
	    PUT_LINE( tab & "STANDARD." & NOM & '_' );
	  end;
	end if;

```

