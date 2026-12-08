# Tasking, lot T1 : services de contexte, MACHINE_CODE étendu, adresse d'un sous-programme

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `campagne_acvc.py`

### PREDEFS

**Ancre**

```ada
import argparse, collections, concurrent.futures, csv, os, re, shutil, struct, subprocess, sys, time

ICI	= os.path.dirname( os.path.abspath( __file__ ) )
DEPOT	= os.path.dirname( ICI )

PREDEFS	= [ "_standrd.ads", "system.ads", "machine_code.ads", "calendar.ads", "io_exceptions.ads", "appels_systeme.ads", "text_io.ads",
```

**Bloc à remplacer**

```ada
	    "direct_io.ads", "sequential_io.ads", "unchecked_conversion.ads", "unchecked_deallocation.ads",
	    "_standrd.adb", "calendar.adb", "text_io.adb", "appels_systeme.adb", "direct_io.adb", "sequential_io.adb", "unchecked_conversion.adb" ]
```

**Bloc à insérer à la place**

```ada
	    "direct_io.ads", "sequential_io.ads", "unchecked_conversion.ads", "unchecked_deallocation.ads", "tasking.ads",
	    "_standrd.adb", "calendar.adb", "text_io.adb", "appels_systeme.adb", "direct_io.adb", "sequential_io.adb", "unchecked_conversion.adb",
	    "tasking.adb" ]							# lot T1 (tasking, etape 1)
```


## `comp_PREDEFS`

### spécifications

**Ancre**

```ada
./$AdaC appels_systeme.ads
./$AdaC text_io.ads
./$AdaC direct_io.ads
./$AdaC sequential_io.ads
./$AdaC unchecked_conversion.ads
./$AdaC unchecked_deallocation.ads
```

**Bloc à remplacer**

```ada

./$AdaC _standrd.adb
./$AdaC calendar.adb
./$AdaC text_io.adb
./$AdaC appels_systeme.adb
./$AdaC direct_io.adb
./$AdaC sequential_io.adb
```

**Bloc à insérer à la place**

```ada
./$AdaC tasking.ads

./$AdaC _standrd.adb
./$AdaC calendar.adb
./$AdaC text_io.adb
./$AdaC appels_systeme.adb
./$AdaC direct_io.adb
./$AdaC sequential_io.adb
./$AdaC tasking.adb
```


## `machine_code.ads`

### type ASM_OPCODE, sous-types

**Ancre**

```ada

  type ASM_OPCODE		is (ET,	OU,	NON,	OUX,	SYSCALL,  SYS_CLOCK_GETTIME,
			    SYS_PUT_CHAR,	SYS_PUT_STR,
			    SYS_GET_CHAR,	SYS_GET_STR,
			    SYS_FILE_CREATE, SYS_FILE_OPEN, SYS_FILE_SET_POS, SYS_FILE_GET_POS, SYS_FILE_GET_SIZE,
			    SYS_FILE_WRITE, SYS_FILE_READ, SYS_FILE_CLOSE, SYS_FILE_DELETE,
```

**Bloc à remplacer**

```ada
			    DB,	LI,	LIF,	LCA,	LINK,	UNLINK,
			    LVA,
			    LB,	LW,	LD,	LQ,	LA,
			    SB,	SW,	SD,	SQ,	SA,
			    LIB,  LIW,	LID,	LIQ,	LIA,
			    SIB,  SIW,	SID,	SIQ,	SIA
			   );

  subtype ASM_OPCODE_0	is ASM_OPCODE range ET .. SYS_FILE_DELETE;
  subtype ASM_OPCODE_1	is ASM_OPCODE range DB .. UNLINK;
```

**Bloc à insérer à la place**

```ada
			    SYS_CTX_SAVE,	SYS_CTX_RESTORE,						-- services machine 16 et 17 (LLIR V8)
			    DROP,	DUP,
			    DB,	LI,	LIF,	LCA,	LINK,	UNLINK,
			    BRA,	BT,	BF,	LBL,							-- branchements et pose d'une etiquette locale
			    LVA,
			    LB,	LW,	LD,	LQ,	LA,
			    SB,	SW,	SD,	SQ,	SA,
			    LIB,  LIW,	LID,	LIQ,	LIA,
			    SIB,  SIW,	SID,	SIQ,	SIA
			   );

  subtype ASM_OPCODE_0	is ASM_OPCODE range ET .. DUP;
  subtype ASM_OPCODE_1	is ASM_OPCODE range DB .. UNLINK;
  subtype ASM_OPCODE_B	is ASM_OPCODE range BRA .. LBL;
```

### types ASM_OP_B, ASM_CELLULE, ASM_OP_S

**Ancre**

```ada
			  OPCODE  : ASM_OPCODE_2;
			  LVL	: NATURAL;
			  DISP	: INTEGER;
			  OFS	: INTEGER;
			end record;

```

**Bloc à insérer après l'ancre**

```ada
			-- Branchement vers une etiquette locale du corps, ou pose de cette etiquette (OPCODE => LBL).
			-- CIBLE = 0 designe la sortie de la procedure (son epilogue) ; elle ne se pose pas.
  type ASM_OP_B		is record
			  OPCODE  : ASM_OPCODE_B;
			  CIBLE	: NATURAL;
			end record;

			-- Acces direct a une cellule du niveau 0 que le run-time partage avec le code engendre.
  type ASM_CELLULE		is (EXCEPTIONS_TOP_CTX, EXCEPTIONS_CURRENT);

  type ASM_OP_S		is record
			  OPCODE  : ASM_OPCODE_2;
			  CELLULE	: ASM_CELLULE;
			end record;

```


## `expander-expressions-attributs.adb`

### CODE_ADDRESS

**Ancre**

```ada
    end	CODE_FLOAT_MODEL;
	----------------

		------------
    procedure	CODE_ADDRESS
    is		------------
```

**Bloc à remplacer**

```ada
    begin
```

**Bloc à insérer à la place**

```ada
      DEFN	: TREE	:= TREE_VOID;
    begin
      if  RAW_PREFIX.TY = DN_USED_NAME_ID  then							--| P'ADDRESS, P sous-programme (LRM 13.7.2) :
        DEFN := D( SM_DEFN, RAW_PREFIX );								--| adresse de son code, par LSPA comme un CALL
      end if;
      if  DEFN.TY = DN_PROCEDURE_ID  or else  DEFN.TY = DN_FUNCTION_ID  then
        PUT( tab & "LSPA" & tab );
        CODI.REGIONS_PATH( DEFN );
        PUT_LINE( " ," & LETTERED_SUBNAME( PRINT_NAME( D( LX_SYMREP, DEFN ) ) ) & '_'
		& LABEL_STR( LABEL_TYPE( DI( CD_LABEL, DEFN ) ) ) );
        return;
      end if;

```


## `expander-instructions.adb`

### CODE_CODE

**Ancre**

```ada
  procedure			CODE_CODE			( CODE :TREE )
  is
    OP_TYPE_STR		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_NAME, CODE ) ) );
    AGGREG		: TREE		:= D( AS_EXP, CODE );
    NAMED_ASSOC_LIST	: SEQ_TYPE	:= LIST( D( AS_GENERAL_ASSOC_S, AGGREG ) );
    NAMED_ASSOC		: TREE;
```

**Bloc à insérer après l'ancre**

```ada
    CODE_OP_B		: TREE		:= TREE_VOID;							--| ASM_OP_B : l'opcode attend sa cible
```

### CODE_CODE

**Ancre**

```ada
	      POP( NAMED_ASSOC_LIST, NAMED_ASSOC );
	      PUT_LINE( " ," & tab & '-' & PRINT_NAME( D( LX_NUMREP, NAMED_ASSOC ) ) );
	    end;
	  end if;
	end if;

```

**Bloc à insérer après l'ancre**

```ada
				-- BRANCHEMENT OU ETIQUETTE LOCALE (MACHINE_CODE.ASM_OP_B)

        elsif  OP_TYPE_STR = "ASM_OP_B"  then
	POP( CHOICE_LIST, CHOICE_EXP );
	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "OPCODE"  then
	  CODE_OP_B := USED_OBJECT_ID;
	end if;

	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "CIBLE"  then
	  declare
	    OP	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, CODE_OP_B ) );
	    NUM	:constant STRING	:= PRINT_NAME( D( LX_NUMREP, USED_OBJECT_ID ) );
	  begin
	    if  OP = "LBL"  then
	      PUT_LINE( "MC" & NUM & ':' );								-- etiquette de l'espace de noms de la procedure
	    elsif  NUM = "0"  then
	      PUT_LINE( tab & OP & tab & "ret_lbl" );							-- sortie de la procedure
	    else
	      PUT_LINE( tab & OP & tab & "MC" & NUM );
	    end if;
	  end;
	end if;

				-- CELLULE DU NIVEAU 0 PARTAGEE AVEC LE RUN-TIME (MACHINE_CODE.ASM_OP_S)

        elsif  OP_TYPE_STR = "ASM_OP_S"  then
	POP( CHOICE_LIST, CHOICE_EXP );
	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "OPCODE"  then
	  PUT( tab & PRINT_NAME( D( LX_SYMREP, USED_OBJECT_ID ) ) );
	end if;

	if  PRINT_NAME( D( LX_SYMREP, D( AS_EXP, CHOICE_EXP ) ) ) = "CELLULE"  then
	  PUT_LINE( tab & "0, STANDARD." & PRINT_NAME( D( LX_SYMREP, USED_OBJECT_ID ) ) & "_disp" );
	end if;

```


## `codi_x86_64L.finc`

### SYS_CLOCK_GETTIME

**Ancre**

```ada
  db 0x68, 0xE4, 0x00, 0x00, 0x00					; push 228	sys_clock_gettime
  db 0x58								; pop rax
  db 0x0F, 0x05							; syscall
end macro


```

**Bloc à insérer après l'ancre**

```ada
;-----------------------------------------------------------------------
; SYS_CTX_SAVE -- @blk → r		SYS_CTX_RESTORE -- @blk →
;
; Services machine 16 et 17 de LLIR_hardware_support V8 (§7 des fautes) :
; changement de contexte entre taches. Bloc de 192 octets :
;	+0  PC de reprise	+8  DSP (rbp)	+16 RSP (rsp)	+24 CFP (r13)
;	+32 CSP (r14)	+40 DR		+48 LIM_DSP	+56 LIM_RSP
;	+64 LIM_CSP	+72 + 8*i  DISPLAY[i], i = 0..14
; SYS_CTX_SAVE range le contexte et empile 0. SYS_CTX_RESTORE restaure le
; contexte, empile 1 et reprend apres le SYS_CTX_SAVE qui a rempli le bloc
; (ou au PC d'un bloc fabrique par le run-time pour une tache neuve).
; HP (r12) n'appartient pas au contexte. En x86-64, DR et les limites
; n'existent pas : ranges a 0, non relus.
; Detruisent RAX, RBX, RCX, RSI, RDI.
;-----------------------------------------------------------------------

;			------------
macro			SYS_CTX_SAVE
;			------------
  local suite
  POP_RDI								; rdi = @blk ; rbp = DSP apres retrait de @blk
  db 0x48, 0x8D, 0x05						; lea rax, [rip + suite]	(PC suivant)
  dd suite - $ - 4
  db 0x48, 0x89, 0x07						; mov [rdi], rax		PC de reprise
  db 0x48, 0x89, 0x6F, 0x08						; mov [rdi+8], rbp		DSP
  db 0x48, 0x89, 0x67, 0x10						; mov [rdi+16], rsp		RSP
  db 0x4C, 0x89, 0x6F, 0x18						; mov [rdi+24], r13		CFP
  db 0x4C, 0x89, 0x77, 0x20						; mov [rdi+32], r14		CSP
  db 0x31, 0xC0							; xor eax, eax
  db 0x48, 0x89, 0x47, 0x28						; mov [rdi+40], rax		DR = 0
  db 0x48, 0x89, 0x47, 0x30						; mov [rdi+48], rax		LIM_DSP
  db 0x48, 0x89, 0x47, 0x38						; mov [rdi+56], rax		LIM_RSP
  db 0x48, 0x89, 0x47, 0x40						; mov [rdi+64], rax		LIM_CSP
  db 0x48, 0x8D, 0x7F, 0x48						; lea rdi, [rdi+72]		(destination : DISPLAY du bloc)
  db 0x4C, 0x89, 0xFE						; mov rsi, r15		(source : le display)
  db 0xB9, 0x0F, 0x00, 0x00, 0x00					; mov ecx, 15
  db 0xF3, 0x48, 0xA5						; rep movsq			DISPLAY[0..14]
  PUSH_RAX								; r = 0 (rax est reste nul)
suite:
end macro

;			---------------
macro			SYS_CTX_RESTORE
;			---------------
  POP_RBX								; rbx = @blk
  db 0x48, 0x8D, 0x73, 0x48						; lea rsi, [rbx+72]		(source : DISPLAY du bloc)
  db 0x4C, 0x89, 0xFF						; mov rdi, r15		(destination : le display)
  db 0xB9, 0x0F, 0x00, 0x00, 0x00					; mov ecx, 15
  db 0xF3, 0x48, 0xA5						; rep movsq			DISPLAY[0..14]
  db 0x48, 0x8B, 0x6B, 0x08						; mov rbp, [rbx+8]		DSP
  db 0x48, 0x8B, 0x63, 0x10						; mov rsp, [rbx+16]		RSP
  db 0x4C, 0x8B, 0x6B, 0x18						; mov r13, [rbx+24]		CFP
  db 0x4C, 0x8B, 0x73, 0x20						; mov r14, [rbx+32]		CSP
  db 0xB8, 0x01, 0x00, 0x00, 0x00					; mov eax, 1
  PUSH_RAX								; r = 1, sur la pile data restauree
  db 0xFF, 0x23							; jmp qword [rbx]		PC de reprise
end macro


```


## `target_code-emits-x86_64_target.adb`

### SIZE_OF

**Ancre**

```ada


				------------------------------
--				SPECIFIQUE  L I N U X   X86-64

    elsif  M = "SYS_CLOCK_GETTIME"  then return  19;							--| clock_gettime(REALTIME, @timespec)
```

**Bloc à insérer après l'ancre**

```ada
    elsif  M = "SYS_CTX_SAVE"  then return  75;								--| POP_RDI (8) + lea (7) + 52 + PUSH_RAX (8)
    elsif  M = "SYS_CTX_RESTORE"  then return  54;							--| POP_RBX (8) + 36 + PUSH_RAX (8) + jmp (2)
```

### ENCODE

**Ancre**

```ada
      E_POP_RSI;
      B( 16#48# ); B( 16#31# ); B( 16#FF# );								--| xor rdi, rdi (CLOCK_REALTIME)
      B( 16#68# ); B( 16#E4# ); B( 16#00# ); B( 16#00# ); B( 16#00# );					--| push 228
      B( 16#58# );											--| pop rax
      B( 16#0F# ); B( 16#05# );									--| syscall

```

**Bloc à insérer après l'ancre**

```ada
    elsif  M = "SYS_CTX_SAVE"  then									--| service machine 16 (LLIR V8) : ( @blk -- 0 )
      E_POP_RDI;											--| rdi = @blk
      B( 16#48# ); B( 16#8D# ); B( 16#05# ); D32( 60 );						--| lea rax, [rip + 60] : PC suivant
      B( 16#48# ); B( 16#89# ); B( 16#07# );								--| mov [rdi], rax		PC
      B( 16#48# ); B( 16#89# ); B( 16#6F# ); B( 16#08# );						--| mov [rdi+8], rbp	DSP
      B( 16#48# ); B( 16#89# ); B( 16#67# ); B( 16#10# );						--| mov [rdi+16], rsp	RSP
      B( 16#4C# ); B( 16#89# ); B( 16#6F# ); B( 16#18# );						--| mov [rdi+24], r13	CFP
      B( 16#4C# ); B( 16#89# ); B( 16#77# ); B( 16#20# );						--| mov [rdi+32], r14	CSP
      B( 16#31# ); B( 16#C0# );									--| xor eax, eax
      B( 16#48# ); B( 16#89# ); B( 16#47# ); B( 16#28# );						--| mov [rdi+40], rax	DR
      B( 16#48# ); B( 16#89# ); B( 16#47# ); B( 16#30# );						--| mov [rdi+48], rax	LIM_DSP
      B( 16#48# ); B( 16#89# ); B( 16#47# ); B( 16#38# );						--| mov [rdi+56], rax	LIM_RSP
      B( 16#48# ); B( 16#89# ); B( 16#47# ); B( 16#40# );						--| mov [rdi+64], rax	LIM_CSP
      B( 16#48# ); B( 16#8D# ); B( 16#7F# ); B( 16#48# );						--| lea rdi, [rdi+72]
      B( 16#4C# ); B( 16#89# ); B( 16#FE# );								--| mov rsi, r15
      B( 16#B9# ); B( 16#0F# ); B( 16#00# ); B( 16#00# ); B( 16#00# );					--| mov ecx, 15
      B( 16#F3# ); B( 16#48# ); B( 16#A5# );								--| rep movsq		DISPLAY[0..14]
      E_PUSH_RAX;											--| r = 0

    elsif  M = "SYS_CTX_RESTORE"  then									--| service machine 17 (LLIR V8) : ( @blk -- ) puis 1
      E_POP_RBX;											--| rbx = @blk
      B( 16#48# ); B( 16#8D# ); B( 16#73# ); B( 16#48# );						--| lea rsi, [rbx+72]
      B( 16#4C# ); B( 16#89# ); B( 16#FF# );								--| mov rdi, r15
      B( 16#B9# ); B( 16#0F# ); B( 16#00# ); B( 16#00# ); B( 16#00# );					--| mov ecx, 15
      B( 16#F3# ); B( 16#48# ); B( 16#A5# );								--| rep movsq		DISPLAY[0..14]
      B( 16#48# ); B( 16#8B# ); B( 16#6B# ); B( 16#08# );						--| mov rbp, [rbx+8]	DSP
      B( 16#48# ); B( 16#8B# ); B( 16#63# ); B( 16#10# );						--| mov rsp, [rbx+16]	RSP
      B( 16#4C# ); B( 16#8B# ); B( 16#6B# ); B( 16#18# );						--| mov r13, [rbx+24]	CFP
      B( 16#4C# ); B( 16#8B# ); B( 16#73# ); B( 16#20# );						--| mov r14, [rbx+32]	CSP
      B( 16#B8# ); B( 16#01# ); B( 16#00# ); B( 16#00# ); B( 16#00# );					--| mov eax, 1
      E_PUSH_RAX;											--| r = 1, sur la pile data restauree
      B( 16#FF# ); B( 16#23# );									--| jmp qword [rbx]	PC de reprise

```

