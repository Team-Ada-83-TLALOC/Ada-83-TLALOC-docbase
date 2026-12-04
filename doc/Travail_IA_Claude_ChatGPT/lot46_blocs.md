# Lot 46 — Débordements x86-64 : NUMERIC_ERROR comme TAHX (LLIR V8, fautes 128 et 129)

Trois fichiers changent : l'émetteur x86-64 de TARGET_CODE et les macros fasmg x86-64 Linux et Windows. Rien ne
change dans la LLIR, l'expanseur, le frontal ou le runtime. Le patch `lot46.patch` s'applique sur l'état du lot 45
(`patch -p1`). Nouveau témoin : `ovf1`.

## Ce qui change

But : la référence x86-64 se comporte comme TAHX (`LLIR_hardware_support_V8.txt`, « Arithmétique entière »). Les
fautes 128 (diviseur nul) et 129 (résultat signé hors de [−2⁶³, 2⁶³)) valent un `raise NUMERIC_ERROR` à
l'instruction fautive. Sur x86, on saute à `STANDARD.ne_raise_`, le trampoline déjà employé pour la division par zéro
des entiers utilisateur.

- **`ADD`, `SUB`, `MUL`, `NEG`, `ABS`, `INC`, `DEC`** : un `jo ne_raise_` (6 octets) suit l'opération.
  - TARGET_CODE laissait la valeur enrouler en silence.
  - Les macros fasmg Linux faisaient `jno +2 ; ud2` (SIGILL), ce qui arrêtait le programme au lieu de lever
    l'exception ; les macros Windows ne contrôlaient rien.
- **`DIV`** : diviseur nul → `ne_raise_`. `a / −1` est calculé par `neg`, avec `jo` pour −2⁶³, sans `idiv` (qui
  levait #DE, donc SIGFPE).
- **`REMI` et `MODI`** : diviseur nul → `ne_raise_`. `a rem −1 = a mod −1 = 0` sans `idiv`, −2⁶³ compris, comme le
  prévoit la V8.
- **`CVTIX` et `CVTXI`** : diviseur nul → `ne_raise_`. La division 128 / 64 bits se fait sans `idiv`.
  - On divise les valeurs absolues en non signé (`E_DIVISION_EXACTE`). Si le quotient atteint 2⁶⁴ → `ne_raise_`.
  - On applique ensuite le signe (`E_SIGNE_QUOTIENT`). Si le quotient sort de [−2⁶³, 2⁶³) → `ne_raise_`.
  - `CVTXI` arrondit sur le quotient exact, à l'écart de zéro, quel que soit le signe du diviseur ([Q16]). L'ancien
    code ne le faisait juste que pour un diviseur positif et ne contrôlait pas le résultat arrondi : c'étaient deux
    écarts relevés par la V8.
- **Tailles** dans `SIZE_OF`, contrôlées par l'auto-vérification de TARGET_CODE : `INC` / `DEC` / `NEG` 10, `ABS`
  22, `ADD` / `SUB` 18, `MUL` 30, `DIV` 55, `REMI` 51, `MODI` 67, `CVTIX` 113, `CVTXI` 131.
- **Hors lot :**
  - les décalages de 64 positions ou plus (faute 137, PROGRAM_ERROR) restent non contrôlés dans TARGET_CODE, et
    restent en `ud2` dans les macros fasmg Linux ;
  - AArch64 et RISC-V ont le même écart que x86-64, mais la campagne ne les exerce pas.
- **Macros fasmg non essayées** : il n'y a pas de fasmg dans cet environnement. Les séquences d'octets sont les mêmes
  que celles de TARGET_CODE ; les sauts passent par la macro `JCC_NE`, écrite comme `BT`
  (`dd disp`, puis `disp = STANDARD.ne_raise_ - $`).

## Résultats

- T1m : 933 → **939**, T2 : 933 → **939**. 0 perdu ; gagnés sur les deux : c45304c, c45412c, c45504c, c45534a,
  c45613c, c45632c (débordements de `LONG_INTEGER`, et de `FIX * INT` pour c45534a).
- Les 81 témoins passent avec T1 et avec T2 (`ovf1` compris ; il échoue puis plante sur SIGFPE au lot 45).
- Point fixe T2 = T3 : 9 197 672 octets (+92 584).
  - TLALOC s'est compilé lui-même avec tous ses débordements contrôlés, sans en rencontrer aucun, comme l'avait
    mesuré tx_run en V7.

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `src/expander/fasmg/codi_x86_64L.finc` (macros fasmg Linux)

### Nouvelles macros JCC_NE, DIVISEUR_NON_NUL, DIVISION_EXACTE, SIGNE_QUOTIENT (en tête des opérations entières) ; macros DEC, INC, NEG

**Ancre**

```ada
;		O P E R A T I O N S	  A R I T H M E T I Q U E   E N T I E R E
;-----------------------------------------------------------------------------------------------------------------------

```

**Bloc à remplacer**

```ada
;			---
macro			DEC
;			---
  db 0x48, 0xFF, 0x4D, 0x00						; dec qword ptr [rbp]
  db 0x71, 0x02, 0x0F, 0x0B						; jno +2 ; ud2		debordement signe : faute 129 (V7)
end macro
;			---
macro			INC
;			---
  db 0x48, 0xFF, 0x45, 0x00						; inc qword ptr [rbp]
  db 0x71, 0x02, 0x0F, 0x0B						; jno +2 ; ud2		debordement signe : faute 129 (V7)
end macro
;			---
macro			NEG
;			---
  db 0x48, 0xF7, 0x5D, 0x00						; neg qword ptr [rbp]
  db 0x71, 0x02, 0x0F, 0x0B						; jno +2 ; ud2		debordement signe : faute 129 (V7)
```

**Bloc à insérer à la place**

```ada
;			------
macro			JCC_NE	cc*				; lot 46 : jcc rel32 vers STANDARD.ne_raise_
;			------					; (V8 : fautes 128, 129 = raise NUMERIC_ERROR)
  db 0x0F, cc							; 80 jo, 82 jc, 83 jae, 84 jz, 88 js, 8F jg
  local disp
  dd disp
  disp = STANDARD.ne_raise_-$
end macro
;			-----------------
macro			DIVISEUR_NON_NUL				; lot 46 : rbx = diviseur, nul -> faute 128
;			-----------------
  db 0x48, 0x85, 0xDB						; test rbx, rbx
  JCC_NE 0x84							; jz ne_raise_
end macro
;			----------------
macro			DIVISION_EXACTE				; lot 46 : rdx:rax / rbx (non nul) sans idiv :
;			----------------				; rax = |q|, rdx = |r|, rbx = |diviseur|, r8 bit 63 = signe de q
  db 0x49, 0x89, 0xD0						; mov r8, rdx
  db 0x49, 0x31, 0xD8						; xor r8, rbx
  db 0x48, 0x85, 0xD2						; test rdx, rdx
  db 0x79, 0x0A							; jns +10
  db 0x48, 0xF7, 0xD8						; neg rax
  db 0x48, 0x83, 0xD2, 0x00						; adc rdx, 0
  db 0x48, 0xF7, 0xDA						; neg rdx		(|dividende|, 128 bits)
  db 0x48, 0x85, 0xDB						; test rbx, rbx
  db 0x79, 0x03							; jns +3
  db 0x48, 0xF7, 0xDB						; neg rbx		(|diviseur|)
  db 0x48, 0x39, 0xDA						; cmp rdx, rbx
  JCC_NE 0x83							; jae ne_raise_	(quotient >= 2**64 : faute 129)
  db 0x48, 0xF7, 0xF3						; div rbx		(non signe)
end macro
;			---------------
macro			SIGNE_QUOTIENT				; lot 46 : rax = |q|, signe en r8 : rax := q,
;			---------------				; hors de [-2**63, 2**63) -> faute 129
  db 0x4D, 0x85, 0xC0						; test r8, r8
  db 0x78, 0x0B							; js +11
  db 0x48, 0x85, 0xC0						; test rax, rax
  JCC_NE 0x88							; js ne_raise_
  db 0xEB, 0x0C							; jmp +12
  db 0x48, 0xF7, 0xD8						; neg rax
  db 0x48, 0x85, 0xC0						; test rax, rax
  JCC_NE 0x8F							; jg ne_raise_
end macro

;			---
macro			DEC
;			---
  db 0x48, 0xFF, 0x4D, 0x00						; dec qword ptr [rbp]
  JCC_NE 0x80							; jo ne_raise_	debordement signe : faute 129 (V7), NUMERIC_ERROR (lot 46)
end macro
;			---
macro			INC
;			---
  db 0x48, 0xFF, 0x45, 0x00						; inc qword ptr [rbp]
  JCC_NE 0x80							; jo ne_raise_	debordement signe : faute 129 (V7), NUMERIC_ERROR (lot 46)
end macro
;			---
macro			NEG
;			---
  db 0x48, 0xF7, 0x5D, 0x00						; neg qword ptr [rbp]
  JCC_NE 0x80							; jo ne_raise_	debordement signe : faute 129 (V7), NUMERIC_ERROR (lot 46)
```

### Macro ABS

**Ancre**

```ada
  db 0x48, 0xC1, 0xF8, 0x3F						; sar rax, 63			(RAX = tout bit de signe = allsign)
  db 0x48, 0x31, 0x45, 0x00						; xor QWORD PTR [rbp], rax		(X xor allsign)
  db 0x48, 0x29, 0x45, 0x00						; sub QWORD PTR [rbp], rax		( (X xor allsign) - allsign )
```

**Bloc à remplacer**

```ada
  db 0x71, 0x02, 0x0F, 0x0B						; jno +2 ; ud2		debordement signe : faute 129 (V7)
```

**Bloc à insérer à la place**

```ada
  JCC_NE 0x80							; jo ne_raise_	debordement signe : faute 129 (V7), NUMERIC_ERROR (lot 46)
```

### Macros ADD, SUB, MUL

**Ancre**

```ada
;			---
  POP_RAX
  db 0x48, 0x01, 0x45, 0x00						; add qword ptr [rbp], rax
```

**Bloc à remplacer**

```ada
  db 0x71, 0x02, 0x0F, 0x0B						; jno +2 ; ud2		debordement signe : faute 129 (V7)
end macro
;			---
macro			SUB
;			---
  POP_RAX
  db 0x48, 0x29, 0x45, 0x00						; sub qword ptr [rbp], rax
  db 0x71, 0x02, 0x0F, 0x0B						; jno +2 ; ud2		debordement signe : faute 129 (V7)
end macro
;			---
macro			MUL
;			---
  POP_RAX
  db 0x48, 0xF7, 0x6D, 0x00						; imul qword ptr [rbp]
  db 0x71, 0x02, 0x0F, 0x0B						; jno +2 ; ud2		debordement signe : faute 129 (V7)
```

**Bloc à insérer à la place**

```ada
  JCC_NE 0x80							; jo ne_raise_	debordement signe : faute 129 (V7), NUMERIC_ERROR (lot 46)
end macro
;			---
macro			SUB
;			---
  POP_RAX
  db 0x48, 0x29, 0x45, 0x00						; sub qword ptr [rbp], rax
  JCC_NE 0x80							; jo ne_raise_	debordement signe : faute 129 (V7), NUMERIC_ERROR (lot 46)
end macro
;			---
macro			MUL
;			---
  POP_RAX
  db 0x48, 0xF7, 0x6D, 0x00						; imul qword ptr [rbp]
  JCC_NE 0x80							; jo ne_raise_	debordement signe : faute 129 (V7), NUMERIC_ERROR (lot 46)
```

### Macro DIV

**Ancre**

```ada
;			---
  POP_RBX
  POP_RAX
```

**Bloc à insérer après l'ancre**

```ada
  DIVISEUR_NON_NUL						; lot 46 : faute 128
  db 0x48, 0x83, 0xFB, 0xFF						; cmp rbx, -1
  db 0x75, 0x0B							; jne +11
  db 0x48, 0xF7, 0xD8						; neg rax		(a / -1 = -a)
  JCC_NE 0x80							; jo ne_raise_	(-2**63 / -1 : faute 129)
  db 0xEB, 0x05							; jmp +5		(sans idiv)
```

### Macro REMI

**Ancre**

```ada
;			----
  POP_RBX								; depiler B (diviseur) dans RBX
  POP_RAX								; depiler A (dividende) dans RAX
```

**Bloc à insérer après l'ancre**

```ada
  DIVISEUR_NON_NUL						; lot 46 : faute 128
  db 0x48, 0x83, 0xFB, 0xFF						; cmp rbx, -1
  db 0x75, 0x04							; jne +4
  db 0x31, 0xC0							; xor eax, eax	(a rem -1 = 0, -2**63 compris)
  db 0xEB, 0x08							; jmp sans idiv
```

### Macro MODI

**Ancre**

```ada
;			----
  POP_RBX								; depiler B (diviseur) dans RBX
  POP_RAX								; depiler A (dividende) dans RAX
```

**Bloc à insérer après l'ancre**

```ada
  DIVISEUR_NON_NUL						; lot 46 : faute 128
  db 0x48, 0x83, 0xFB, 0xFF						; cmp rbx, -1
  db 0x75, 0x04							; jne +4
  db 0x31, 0xC0							; xor eax, eax	(a rem -1 = 0, -2**63 compris)
  db 0xEB, 0x18							; jmp sans idiv
```

### Macro CVTIX

**Ancre**

```ada
  POP_RBX								; rbx = NUMER : diviseur
  POP_RCX								; rcx = DENOM : multiplicateur
  POP_RAX								; rax = I : multiplicande
```

**Bloc à remplacer**

```ada
  db 0x48, 0xF7, 0xE9						; imul rcx : RDX:RAX = RAX * RCX
  db 0x48, 0xF7, 0xFB						; idiv rbx : RAX = (RDX:RAX) / RBX
```

**Bloc à insérer à la place**

```ada
  DIVISEUR_NON_NUL						; lot 46 : faute 128
  db 0x48, 0xF7, 0xE9						; imul rcx : RDX:RAX = RAX * RCX
  DIVISION_EXACTE						; lot 46 : quotient tronque vers zero,
  SIGNE_QUOTIENT							; faute 129 hors de 64 bits
```

### Macro CVTXI

**Ancre**

```ada
  POP_RBX								; rbx = DENOM : diviseur
  POP_RCX								; rcx = NUMER : multiplicateur
  POP_RAX								; rax = X : multiplicande
```

**Bloc à remplacer**

```ada
  db 0x48, 0xF7, 0xE9			     ; imul rcx
  db 0x48, 0xF7, 0xFB			     ; idiv rbx

  db 0x48, 0x89, 0xD1			     ; mov rcx, rdx
  db 0x48, 0xC1, 0xF9, 0x3F			     ; sar rcx, 63
  db 0x48, 0x31, 0xCA			     ; xor rdx, rcx
  db 0x48, 0x29, 0xCA			     ; sub rdx, rcx

  db 0x48, 0xD1, 0xEB			     ; shr rbx, 1
  db 0x48, 0x83, 0xD3, 0x00			     ; adc rbx, 0

  db 0x48, 0x39, 0xDA			     ; cmp rdx, rbx
  db 0x72, 0x07				     ; jb no_round

  db 0x48, 0x83, 0xC9, 0x01			     ; or rcx, 1
  db 0x48, 0x01, 0xC8			     ; add rax, rcx
  PUSH_RAX							; Resultat INTEGER I sur 64 bits
end macro

```

**Bloc à insérer à la place**

```ada
  DIVISEUR_NON_NUL						; lot 46 : faute 128
  db 0x48, 0xF7, 0xE9						; imul rcx
  DIVISION_EXACTE						; lot 46 : |q|, |r|, |DENOM|
  db 0x48, 0x29, 0xD3						; sub rbx, rdx		(|DENOM| - |r|)
  db 0x48, 0x39, 0xDA						; cmp rdx, rbx
  db 0x72, 0x0A							; jb +10		(2.|r| < |DENOM| : pas d'arrondi)
  db 0x48, 0x83, 0xC0, 0x01						; add rax, 1		(a l'ecart de zero)
  JCC_NE 0x82							; jc ne_raise_
  SIGNE_QUOTIENT							; sur le quotient exact arrondi (V8, [Q16])
  PUSH_RAX							; Resultat INTEGER I sur 64 bits
end macro

```


## `src/expander/fasmg/codi_x86_64W.finc` (macros fasmg Windows)

### Nouvelles macros JCC_NE, DIVISEUR_NON_NUL, DIVISION_EXACTE, SIGNE_QUOTIENT (en tête des opérations entières) ; macros DEC, INC, NEG

**Ancre**

```ada
;		O P E R A T I O N S	  A R I T H M E T I Q U E   E N T I E R E
;-----------------------------------------------------------------------------------------------------------------------

```

**Bloc à remplacer**

```ada
;			---
macro			DEC
;			---
  db 0x48, 0xFF, 0x4D, 0x00						; dec qword ptr [rbp]
end macro
;			---
macro			INC
;			---
  db 0x48, 0xFF, 0x45, 0x00						; inc qword ptr [rbp]
end macro
;			---
macro			NEG
;			---
  db 0x48, 0xF7, 0x5D, 0x00						; neg qword ptr [rbp]
```

**Bloc à insérer à la place**

```ada
;			------
macro			JCC_NE	cc*				; lot 46 : jcc rel32 vers STANDARD.ne_raise_
;			------					; (V8 : fautes 128, 129 = raise NUMERIC_ERROR)
  db 0x0F, cc							; 80 jo, 82 jc, 83 jae, 84 jz, 88 js, 8F jg
  local disp
  dd disp
  disp = STANDARD.ne_raise_-$
end macro
;			-----------------
macro			DIVISEUR_NON_NUL				; lot 46 : rbx = diviseur, nul -> faute 128
;			-----------------
  db 0x48, 0x85, 0xDB						; test rbx, rbx
  JCC_NE 0x84							; jz ne_raise_
end macro
;			----------------
macro			DIVISION_EXACTE				; lot 46 : rdx:rax / rbx (non nul) sans idiv :
;			----------------				; rax = |q|, rdx = |r|, rbx = |diviseur|, r8 bit 63 = signe de q
  db 0x49, 0x89, 0xD0						; mov r8, rdx
  db 0x49, 0x31, 0xD8						; xor r8, rbx
  db 0x48, 0x85, 0xD2						; test rdx, rdx
  db 0x79, 0x0A							; jns +10
  db 0x48, 0xF7, 0xD8						; neg rax
  db 0x48, 0x83, 0xD2, 0x00						; adc rdx, 0
  db 0x48, 0xF7, 0xDA						; neg rdx		(|dividende|, 128 bits)
  db 0x48, 0x85, 0xDB						; test rbx, rbx
  db 0x79, 0x03							; jns +3
  db 0x48, 0xF7, 0xDB						; neg rbx		(|diviseur|)
  db 0x48, 0x39, 0xDA						; cmp rdx, rbx
  JCC_NE 0x83							; jae ne_raise_	(quotient >= 2**64 : faute 129)
  db 0x48, 0xF7, 0xF3						; div rbx		(non signe)
end macro
;			---------------
macro			SIGNE_QUOTIENT				; lot 46 : rax = |q|, signe en r8 : rax := q,
;			---------------				; hors de [-2**63, 2**63) -> faute 129
  db 0x4D, 0x85, 0xC0						; test r8, r8
  db 0x78, 0x0B							; js +11
  db 0x48, 0x85, 0xC0						; test rax, rax
  JCC_NE 0x88							; js ne_raise_
  db 0xEB, 0x0C							; jmp +12
  db 0x48, 0xF7, 0xD8						; neg rax
  db 0x48, 0x85, 0xC0						; test rax, rax
  JCC_NE 0x8F							; jg ne_raise_
end macro

;			---
macro			DEC
;			---
  db 0x48, 0xFF, 0x4D, 0x00						; dec qword ptr [rbp]
  JCC_NE 0x80							; jo ne_raise_	debordement signe : faute 129 (V7), NUMERIC_ERROR (lot 46)
end macro
;			---
macro			INC
;			---
  db 0x48, 0xFF, 0x45, 0x00						; inc qword ptr [rbp]
  JCC_NE 0x80							; jo ne_raise_	debordement signe : faute 129 (V7), NUMERIC_ERROR (lot 46)
end macro
;			---
macro			NEG
;			---
  db 0x48, 0xF7, 0x5D, 0x00						; neg qword ptr [rbp]
  JCC_NE 0x80							; jo ne_raise_	debordement signe : faute 129 (V7), NUMERIC_ERROR (lot 46)
```

### Macro ABS

**Ancre**

```ada
  db 0x48, 0xC1, 0xF8, 0x3F						; sar rax, 63			(RAX = tout bit de signe = allsign)
  db 0x48, 0x31, 0x45, 0x00						; xor QWORD PTR [rbp], rax		(X xor allsign)
  db 0x48, 0x29, 0x45, 0x00						; sub QWORD PTR [rbp], rax		( (X xor allsign) - allsign )
```

**Bloc à insérer après l'ancre**

```ada
  JCC_NE 0x80							; jo ne_raise_	debordement signe : faute 129 (V7), NUMERIC_ERROR (lot 46)
```

### Macros ADD, SUB, MUL

**Ancre**

```ada
;			---
  POP_RAX
  db 0x48, 0x01, 0x45, 0x00						; add qword ptr [rbp], rax
```

**Bloc à remplacer**

```ada
end macro
;			---
macro			SUB
;			---
  POP_RAX
  db 0x48, 0x29, 0x45, 0x00						; sub qword ptr [rbp], rax
end macro
;			---
macro			MUL
;			---
  POP_RAX
  db 0x48, 0xF7, 0x6D, 0x00						; imul qword ptr [rbp]
```

**Bloc à insérer à la place**

```ada
  JCC_NE 0x80							; jo ne_raise_	debordement signe : faute 129 (V7), NUMERIC_ERROR (lot 46)
end macro
;			---
macro			SUB
;			---
  POP_RAX
  db 0x48, 0x29, 0x45, 0x00						; sub qword ptr [rbp], rax
  JCC_NE 0x80							; jo ne_raise_	debordement signe : faute 129 (V7), NUMERIC_ERROR (lot 46)
end macro
;			---
macro			MUL
;			---
  POP_RAX
  db 0x48, 0xF7, 0x6D, 0x00						; imul qword ptr [rbp]
  JCC_NE 0x80							; jo ne_raise_	debordement signe : faute 129 (V7), NUMERIC_ERROR (lot 46)
```

### Macro DIV

**Ancre**

```ada
;			---
  POP_RBX
  POP_RAX
```

**Bloc à insérer après l'ancre**

```ada
  DIVISEUR_NON_NUL						; lot 46 : faute 128
  db 0x48, 0x83, 0xFB, 0xFF						; cmp rbx, -1
  db 0x75, 0x0B							; jne +11
  db 0x48, 0xF7, 0xD8						; neg rax		(a / -1 = -a)
  JCC_NE 0x80							; jo ne_raise_	(-2**63 / -1 : faute 129)
  db 0xEB, 0x05							; jmp +5		(sans idiv)
```

### Macro REMI

**Ancre**

```ada
;			----
  POP_RBX								; depiler B (diviseur) dans RBX
  POP_RAX								; depiler A (dividende) dans RAX
```

**Bloc à insérer après l'ancre**

```ada
  DIVISEUR_NON_NUL						; lot 46 : faute 128
  db 0x48, 0x83, 0xFB, 0xFF						; cmp rbx, -1
  db 0x75, 0x04							; jne +4
  db 0x31, 0xC0							; xor eax, eax	(a rem -1 = 0, -2**63 compris)
  db 0xEB, 0x08							; jmp sans idiv
```

### Macro MODI

**Ancre**

```ada
;			----
  POP_RBX								; depiler B (diviseur) dans RBX
  POP_RAX								; depiler A (dividende) dans RAX
```

**Bloc à insérer après l'ancre**

```ada
  DIVISEUR_NON_NUL						; lot 46 : faute 128
  db 0x48, 0x83, 0xFB, 0xFF						; cmp rbx, -1
  db 0x75, 0x04							; jne +4
  db 0x31, 0xC0							; xor eax, eax	(a rem -1 = 0, -2**63 compris)
  db 0xEB, 0x18							; jmp sans idiv
```

### Macro CVTIX

**Ancre**

```ada
  POP_RBX								; rbx = NUMER : diviseur
  POP_RCX								; rcx = DENOM : multiplicateur
  POP_RAX								; rax = I : multiplicande
```

**Bloc à remplacer**

```ada
  db 0x48, 0xF7, 0xE9						; imul rcx : RDX:RAX = RAX * RCX
  db 0x48, 0xF7, 0xFB						; idiv rbx : RAX = (RDX:RAX) / RBX
```

**Bloc à insérer à la place**

```ada
  DIVISEUR_NON_NUL						; lot 46 : faute 128
  db 0x48, 0xF7, 0xE9						; imul rcx : RDX:RAX = RAX * RCX
  DIVISION_EXACTE						; lot 46 : quotient tronque vers zero,
  SIGNE_QUOTIENT							; faute 129 hors de 64 bits
```

### Macro CVTXI

**Ancre**

```ada
  POP_RBX								; rbx = DENOM : diviseur
  POP_RCX								; rcx = NUMER : multiplicateur
  POP_RAX								; rax = X : multiplicande
```

**Bloc à remplacer**

```ada
  db 0x48, 0xF7, 0xE9			     ; imul rcx
  db 0x48, 0xF7, 0xFB			     ; idiv rbx

  db 0x48, 0x89, 0xD1			     ; mov rcx, rdx
  db 0x48, 0xC1, 0xF9, 0x3F			     ; sar rcx, 63
  db 0x48, 0x31, 0xCA			     ; xor rdx, rcx
  db 0x48, 0x29, 0xCA			     ; sub rdx, rcx

  db 0x48, 0xD1, 0xEB			     ; shr rbx, 1
  db 0x48, 0x83, 0xD3, 0x00			     ; adc rbx, 0

  db 0x48, 0x39, 0xDA			     ; cmp rdx, rbx
  db 0x72, 0x07				     ; jb no_round

  db 0x48, 0x83, 0xC9, 0x01			     ; or rcx, 1
  db 0x48, 0x01, 0xC8			     ; add rax, rcx
  PUSH_RAX							; Resultat INTEGER I sur 64 bits
end macro

```

**Bloc à insérer à la place**

```ada
  DIVISEUR_NON_NUL						; lot 46 : faute 128
  db 0x48, 0xF7, 0xE9						; imul rcx
  DIVISION_EXACTE						; lot 46 : |q|, |r|, |DENOM|
  db 0x48, 0x29, 0xD3						; sub rbx, rdx		(|DENOM| - |r|)
  db 0x48, 0x39, 0xDA						; cmp rdx, rbx
  db 0x72, 0x0A							; jb +10		(2.|r| < |DENOM| : pas d'arrondi)
  db 0x48, 0x83, 0xC0, 0x01						; add rax, 1		(a l'ecart de zero)
  JCC_NE 0x82							; jc ne_raise_
  SIGNE_QUOTIENT							; sur le quotient exact arrondi (V8, [Q16])
  PUSH_RAX							; Resultat INTEGER I sur 64 bits
end macro

```


## `src/target_code/target_code-emits-x86_64_target.adb`

### Procédures d'émission : nouvelles E_JCC_NE, E_DIVISEUR_NON_NUL, E_DIVISION_EXACTE, E_SIGNE_QUOTIENT

**Ancre**

```ada
  end	E_SETCC_CELLULE;
	-----------------

```

**Bloc à insérer après l'ancre**

```ada
			--------
  procedure		E_JCC_NE		( CC :INTEGER )						--| 6 octets (lot 46)
  is			--------
	--| jcc rel32 vers STANDARD.ne_raise_ (NUMERIC_ERROR) : alignement sur LLIR V8, ou
	--| les fautes 128 (diviseur nul) et 129 (resultat signe hors de 64 bits) valent un
	--| raise NUMERIC_ERROR a l'instruction fautive (TAHX). CC : 80 jo, 82 jc, 83 jae,
	--| 84 jz, 88 js, 8F jg.
    V	: SYMBOLS.VALUE_TYPE	:= SYMBOLS.VALUE_OF( SYMBOLS.RESOLVE( "STANDARD.ne_raise_" ) );
  begin
    B( 16#0F# ); B( CC );
    D32( INTEGER( V - ( ORG + SYMBOLS.VALUE_TYPE( TOP ) + 4 ) ) );
  end	E_JCC_NE;
	--------

			---------------------
  procedure		E_DIVISEUR_NON_NUL								--| 9 octets (lot 46)
  is			---------------------
	--| rbx = diviseur : nul -> NUMERIC_ERROR (faute 128)
  begin
    B( 16#48# ); B( 16#85# ); B( 16#DB# );								--| test rbx, rbx
    E_JCC_NE( 16#84# );										--| jz ne_raise_
  end	E_DIVISEUR_NON_NUL;
	---------------------

			-------------------
  procedure		E_DIVISION_EXACTE								--| 41 octets (lot 46)
  is			-------------------
	--| rdx:rax = dividende sur 128 bits, rbx = diviseur non nul. Quotient tronque vers zero
	--| dans rax, |reste| dans rdx, signe du quotient dans le bit 63 de r8. Quotient hors de
	--| [-2**63, 2**63) -> NUMERIC_ERROR (faute 129 de CVTIX, CVTXI), sans idiv (#DE). rbx
	--| ressort avec |diviseur|.
	--| Division non signee des valeurs absolues, puis signe.
  begin
    B( 16#49# ); B( 16#89# ); B( 16#D0# );								--| mov r8, rdx
    B( 16#49# ); B( 16#31# ); B( 16#D8# );								--| xor r8, rbx (signe du quotient)
    B( 16#48# ); B( 16#85# ); B( 16#D2# );								--| test rdx, rdx
    B( 16#79# ); B( 16#0A# );									--| jns +10
    B( 16#48# ); B( 16#F7# ); B( 16#D8# );								--| neg rax
    B( 16#48# ); B( 16#83# ); B( 16#D2# ); B( 16#00# );							--| adc rdx, 0
    B( 16#48# ); B( 16#F7# ); B( 16#DA# );								--| neg rdx (|dividende|)
    B( 16#48# ); B( 16#85# ); B( 16#DB# );								--| test rbx, rbx
    B( 16#79# ); B( 16#03# );									--| jns +3
    B( 16#48# ); B( 16#F7# ); B( 16#DB# );								--| neg rbx (|diviseur|, 2**63 non signe)
    B( 16#48# ); B( 16#39# ); B( 16#DA# );								--| cmp rdx, rbx
    E_JCC_NE( 16#83# );										--| jae ne_raise_ (quotient >= 2**64)
    B( 16#48# ); B( 16#F7# ); B( 16#F3# );								--| div rbx (non signe)
  end	E_DIVISION_EXACTE;
	-------------------

			-------------------
  procedure		E_SIGNE_QUOTIENT								--| 28 octets (lot 46)
  is			-------------------
	--| rax = |quotient| (non signe), signe dans le bit 63 de r8 : rax := quotient signe,
	--| NUMERIC_ERROR s'il sort de [-2**63, 2**63).
  begin
    B( 16#4D# ); B( 16#85# ); B( 16#C0# );								--| test r8, r8
    B( 16#78# ); B( 16#0B# );									--| js +11 (negatif)
    B( 16#48# ); B( 16#85# ); B( 16#C0# );								--| test rax, rax
    E_JCC_NE( 16#88# );										--| js ne_raise_ (>= 2**63)
    B( 16#EB# ); B( 16#0C# );									--| jmp +12
    B( 16#48# ); B( 16#F7# ); B( 16#D8# );								--| neg rax
    B( 16#48# ); B( 16#85# ); B( 16#C0# );								--| test rax, rax
    E_JCC_NE( 16#8F# );										--| jg ne_raise_ (|q| > 2**63)
  end	E_SIGNE_QUOTIENT;
	-------------------

```

### SIZE_OF : opérations entières

**Ancre**

```ada
		-------------------------------------------------------------
--		O P E R A T I O N S	  A R I T H M E T I Q U E   E N T I E R E

```

**Bloc à remplacer**

```ada
    elsif  M = "DEC"  or else  M = "INC"  or else  M = "NEG"  then return  4;
    elsif  M = "ABS"  then return  16;									--| (x xor allsign) - allsign
    elsif  M = "CLAMP0"  then return  15;
    elsif  M = "ADD"  or else  M = "SUB"  then return 12;							--| POP_RAX(8) + op qword [rbp],rax (4)
    elsif  M = "MUL"  then return  24;									--| POP_RAX + imul qword [rbp] + DROP + PUSH_RAX
    elsif  M = "DIV"  then return  29;
    elsif  M = "REMI"  then return  32;
    elsif  M = "MODI"  then return  48;
```

**Bloc à insérer à la place**

```ada
    elsif  M = "DEC"  or else  M = "INC"  or else  M = "NEG"  then return  10;					--| + jo ne_raise_ (lot 46)
    elsif  M = "ABS"  then return  22;									--| (x xor allsign) - allsign
    elsif  M = "CLAMP0"  then return  15;
    elsif  M = "ADD"  or else  M = "SUB"  then return 18;							--| POP_RAX(8) + op qword [rbp],rax (4) + jo (6)
    elsif  M = "MUL"  then return  30;									--| POP_RAX + imul qword [rbp] + jo + DROP + PUSH_RAX
    elsif  M = "DIV"  then return  29 + 9 + 4 + 2 + 3 + 6 + 2;						--| lot 46 : diviseur nul, -2**63 / -1
    elsif  M = "REMI"  then return  32 + 9 + 4 + 2 + 2 + 2;
    elsif  M = "MODI"  then return  48 + 9 + 4 + 2 + 2 + 2;
```

### SIZE_OF : CVTIX, CVTXI

**Ancre**

```ada
	---------------------------------------------------
--	C O N V E R S I O N S   E N T I E R  <->  F I X E D

```

**Bloc à remplacer**

```ada
    elsif  M = "CVTIX"  then return  38;
    elsif  M = "CVTXI"  then return  70;								--| X*NUMER/DENOM arrondi au plus pres
```

**Bloc à insérer à la place**

```ada
    elsif  M = "CVTIX"  then return  24 + 9 + 3 + 41 + 28 + 8;						--| lot 46 : division exacte controlee
    elsif  M = "CVTXI"  then return  24 + 9 + 3 + 41 + 18 + 28 + 8;						--| lot 46 : division exacte controlee, arrondi								--| X*NUMER/DENOM arrondi au plus pres
```

### ENCODE : INC, DEC, NEG, ABS

**Ancre**

```ada

    elsif  M = "DEC"  then										--| dec qword [rbp]
      B( 16#48# ); B( 16#FF# ); B( 16#4D# ); B( 16#00# );
```

**Bloc à remplacer**

```ada

    elsif  M = "INC"  then										--| inc qword [rbp]
      B( 16#48# ); B( 16#FF# ); B( 16#45# ); B( 16#00# );

    elsif  M = "NEG"  then										--| neg qword [rbp]
      B( 16#48# ); B( 16#F7# ); B( 16#5D# ); B( 16#00# );

    elsif  M = "ABS"  then										--| valeur absolue entiere
      B( 16#48# ); B( 16#8B# ); B( 16#45# ); B( 16#00# );							--| mov rax, [rbp]
      B( 16#48# ); B( 16#C1# ); B( 16#F8# ); B( 16#3F# );							--| sar rax, 63 (allsign)
      B( 16#48# ); B( 16#31# ); B( 16#45# ); B( 16#00# );							--| xor [rbp], rax
      B( 16#48# ); B( 16#29# ); B( 16#45# ); B( 16#00# );							--| sub [rbp], rax
```

**Bloc à insérer à la place**

```ada
      E_JCC_NE( 16#80# );										--| jo ne_raise_ (lot 46, faute 129)

    elsif  M = "INC"  then										--| inc qword [rbp]
      B( 16#48# ); B( 16#FF# ); B( 16#45# ); B( 16#00# );
      E_JCC_NE( 16#80# );										--| jo ne_raise_ (lot 46, faute 129)

    elsif  M = "NEG"  then										--| neg qword [rbp]
      B( 16#48# ); B( 16#F7# ); B( 16#5D# ); B( 16#00# );
      E_JCC_NE( 16#80# );										--| jo ne_raise_ (lot 46, faute 129)

    elsif  M = "ABS"  then										--| valeur absolue entiere
      B( 16#48# ); B( 16#8B# ); B( 16#45# ); B( 16#00# );							--| mov rax, [rbp]
      B( 16#48# ); B( 16#C1# ); B( 16#F8# ); B( 16#3F# );							--| sar rax, 63 (allsign)
      B( 16#48# ); B( 16#31# ); B( 16#45# ); B( 16#00# );							--| xor [rbp], rax
      B( 16#48# ); B( 16#29# ); B( 16#45# ); B( 16#00# );							--| sub [rbp], rax
      E_JCC_NE( 16#80# );										--| jo ne_raise_ (lot 46, faute 129)
```

### ENCODE : ADD, SUB, MUL

**Ancre**

```ada
    elsif  M = "ADD"  then
      E_POP_RAX;
      B( 16#48# ); B( 16#01# ); B( 16#45# ); B( 16#00# );							--| add qword [rbp], rax
```

**Bloc à remplacer**

```ada

    elsif  M = "SUB"  then
      E_POP_RAX;
      B( 16#48# ); B( 16#29# ); B( 16#45# ); B( 16#00# );							--| sub qword [rbp], rax

    elsif  M = "MUL"  then
      E_POP_RAX;
      B( 16#48# ); B( 16#F7# ); B( 16#6D# ); B( 16#00# );							--| imul qword [rbp]
      B( 16#48# ); B( 16#8D# ); B( 16#6D# ); B( 16#F8# );							--| DROP
      E_PUSH_RAX;

    elsif  M = "DIV"  then										--| division signee tronquee
      E_POP_RBX;
      E_POP_RAX;
```

**Bloc à insérer à la place**

```ada
      E_JCC_NE( 16#80# );										--| jo ne_raise_ (lot 46, faute 129)

    elsif  M = "SUB"  then
      E_POP_RAX;
      B( 16#48# ); B( 16#29# ); B( 16#45# ); B( 16#00# );							--| sub qword [rbp], rax
      E_JCC_NE( 16#80# );										--| jo ne_raise_ (lot 46, faute 129)

    elsif  M = "MUL"  then
      E_POP_RAX;
      B( 16#48# ); B( 16#F7# ); B( 16#6D# ); B( 16#00# );							--| imul qword [rbp]
      E_JCC_NE( 16#80# );										--| jo ne_raise_ (lot 46, faute 129)
      B( 16#48# ); B( 16#8D# ); B( 16#6D# ); B( 16#F8# );							--| DROP
      E_PUSH_RAX;

    elsif  M = "DIV"  then										--| division signee tronquee
      E_POP_RBX;
      E_POP_RAX;
      E_DIVISEUR_NON_NUL;									--| lot 46 : fautes 128, 129 (V8)
      B( 16#48# ); B( 16#83# ); B( 16#FB# ); B( 16#FF# );							--| cmp rbx, -1
      B( 16#75# ); B( 16#0B# );									--| jne +11
      B( 16#48# ); B( 16#F7# ); B( 16#D8# );								--| neg rax (a / -1 = -a)
      E_JCC_NE( 16#80# );										--| jo ne_raise_ (-2**63 / -1)
      B( 16#EB# ); B( 16#05# );									--| jmp +5 (sans idiv)
```

### ENCODE : DIV, REMI, MODI

**Ancre**

```ada
    elsif  M = "REMI"  then										--| reste (signe du dividende)
      E_POP_RBX;
      E_POP_RAX;
```

**Bloc à insérer après l'ancre**

```ada
      E_DIVISEUR_NON_NUL;									--| lot 46 : faute 128 ; a rem -1 = 0
      B( 16#48# ); B( 16#83# ); B( 16#FB# ); B( 16#FF# );							--| cmp rbx, -1
      B( 16#75# ); B( 16#04# );									--| jne +4
      B( 16#31# ); B( 16#C0# );									--| xor eax, eax
      B( 16#EB# ); B( 16#08# );									--| jmp +8 (sans idiv : -2**63 rem -1 = 0)
```

### ENCODE : CVTIX

**Ancre**

```ada
    elsif  M = "MODI"  then										--| modulo Ada (signe du diviseur)
      E_POP_RBX;
      E_POP_RAX;
```

**Bloc à insérer après l'ancre**

```ada
      E_DIVISEUR_NON_NUL;									--| lot 46 : faute 128 ; a rem -1 = 0
      B( 16#48# ); B( 16#83# ); B( 16#FB# ); B( 16#FF# );							--| cmp rbx, -1
      B( 16#75# ); B( 16#04# );									--| jne +4
      B( 16#31# ); B( 16#C0# );									--| xor eax, eax
      B( 16#EB# ); B( 16#18# );									--| jmp +24 (sans idiv : -2**63 rem -1 = 0)
```

### ENCODE : CVTXI

**Ancre**

```ada
      E_POP_RBX;
      E_POP_RCX;
      E_POP_RAX;
```

**Bloc à remplacer**

```ada
      B( 16#48# ); B( 16#F7# ); B( 16#E9# );
      B( 16#48# ); B( 16#F7# ); B( 16#FB# );
      E_PUSH_RAX;

    elsif  M = "CVTXI"  then										--| X * NUMER / DENOM, arrondi au plus pres
      E_POP_RBX;											--| DENOM
      E_POP_RCX;											--| NUMER
      E_POP_RAX;											--| X
      B( 16#48# ); B( 16#F7# ); B( 16#E9# );								--| imul rcx
      B( 16#48# ); B( 16#F7# ); B( 16#FB# );								--| idiv rbx
      B( 16#48# ); B( 16#89# ); B( 16#D1# );								--| mov rcx, rdx
      B( 16#48# ); B( 16#C1# ); B( 16#F9# ); B( 16#3F# );							--| sar rcx, 63
      B( 16#48# ); B( 16#31# ); B( 16#CA# );								--| xor rdx, rcx (|reste|)
      B( 16#48# ); B( 16#29# ); B( 16#CA# );								--| sub rdx, rcx
      B( 16#48# ); B( 16#D1# ); B( 16#EB# );								--| shr rbx, 1
      B( 16#48# ); B( 16#83# ); B( 16#D3# ); B( 16#00# );							--| adc rbx, 0 (demi-DENOM arrondi)
      B( 16#48# ); B( 16#39# ); B( 16#DA# );								--| cmp rdx, rbx
      B( 16#72# ); B( 16#07# );									--| jb +7 (pas d arrondi)
      B( 16#48# ); B( 16#83# ); B( 16#C9# ); B( 16#01# );							--| or rcx, 1 (signe du quotient)
      B( 16#48# ); B( 16#01# ); B( 16#C8# );								--| add rax, rcx
```

**Bloc à insérer à la place**

```ada
      E_DIVISEUR_NON_NUL;									--| lot 46 : faute 128
      B( 16#48# ); B( 16#F7# ); B( 16#E9# );								--| imul rcx (128 bits)
      E_DIVISION_EXACTE;									--| lot 46 : quotient tronque, faute 129
      E_SIGNE_QUOTIENT;
      E_PUSH_RAX;

    elsif  M = "CVTXI"  then										--| X * NUMER / DENOM, arrondi au plus pres
      E_POP_RBX;											--| DENOM
      E_POP_RCX;											--| NUMER
      E_POP_RAX;											--| X
      E_DIVISEUR_NON_NUL;									--| lot 46 : faute 128
      B( 16#48# ); B( 16#F7# ); B( 16#E9# );								--| imul rcx
      E_DIVISION_EXACTE;									--| |q| dans rax, |r| dans rdx, |DENOM| dans rbx
      B( 16#48# ); B( 16#29# ); B( 16#D3# );								--| sub rbx, rdx (|DENOM| - |r|)
      B( 16#48# ); B( 16#39# ); B( 16#DA# );								--| cmp rdx, rbx
      B( 16#72# ); B( 16#0A# );									--| jb +10 (2.|r| < |DENOM| : pas d'arrondi)
      B( 16#48# ); B( 16#83# ); B( 16#C0# ); B( 16#01# );							--| add rax, 1 (a l'ecart de zero)
      E_JCC_NE( 16#82# );										--| jc ne_raise_ (|q| + 1 = 2**64)
      E_SIGNE_QUOTIENT;									--| sur le quotient exact arrondi (V8, [Q16])
```

