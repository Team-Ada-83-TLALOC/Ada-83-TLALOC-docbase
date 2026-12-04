# Lot 44 — Comparaisons x86-64 : booléen dans la cellule entière

Trois fichiers changent : l'émetteur x86-64 de TARGET_CODE et les deux jeux de macros fasmg x86-64 (Linux et
Windows), qui en sont la spécification. `codi_x86_64U.finc`, qu'aucune cible ne choisit, n'est pas touché. Le patch
`lot44.patch` s'applique sur l'état du lot 43 (`patch -p1`). Nouveau témoin : `cmpbool1`.

## Ce qui change

- **Le défaut.** Les douze comparaisons (`CEQ`, `CNE`, `CGT`, `CGE`, `CLT`, `CLE` et leurs versions flottantes
  `FCxx`) écrivaient le booléen par `setcc byte [rbp]` : seul l'octet bas de la cellule était écrit, et les sept
  octets hauts gardaient ceux de l'opérande A, entier ou bits d'un flottant.
- **Où il passait inaperçu.** `BT` et `BF` ne lisent que l'octet bas.
- **Où il faussait le résultat.** Un booléen employé comme valeur entière était faux :
  - `BOOLEAN'IMAGE (F (X) <= 0)` levait PROGRAM_ERROR ;
  - une comparaison flottante servait mal d'indice ;
  - `(X < 0.0) = (Y < 0.0)` comparait des cellules différentes.
- **La correction.** On écrit désormais `setcc al ; movzx eax, al ; mov [rbp], rax`. Pour `FCEQ` et `FCNE`, le
  second drapeau (NaN) passe par `cl`.
- **Tailles.** Elles sont mises à jour dans `SIZE_OF` : entières 16 → 22, `FCEQ` et `FCNE` 28 → 33, autres flottantes
  22 → 28.
- AArch64 (`cset`) et RISC-V (`sd`) écrivaient déjà la cellule entière.

## Résultats

- T1m : 928 → **929**, T2 : 928 → **929**. 0 perdu ; gagné c49022a sur les deux.
- Les 79 témoins passent avec T1 et avec T2 (`cmpbool1` compris ; il lève PROGRAM_ERROR au lot 43).
- Point fixe T2 = T3 : 9 104 880 octets. TLALOC grossit de 113 Ko : 6 à 12 octets de plus par comparaison.

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `src/expander/fasmg/codi_x86_64L.finc` (macros fasmg Linux, la spécification des octets)

### Macros CEQ, CNE, CGT, CGE, CLT, CLE

**Ancre**

```ada
;			---
  POP_RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (NXT > TOP ?)
```

**Bloc à remplacer**

```ada
  db 0x0F, 0x94, 0x45, 0x00						; sete [rbp]
end macro
;			---
macro			CNE					; A /= B	 A empile puis B
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule A-B)
  db 0x0F, 0x95, 0x45, 0x00						; setne [rbp]
end macro
;			---
macro			CGT					; A > B A empile puis B (note pour avoir "A less than B" intervertir A et B)
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule B-A)
  db 0x0F, 0x9F, 0x45, 0x00						; setg [rbp]
end macro
;			---
macro			CGE					; A >= B A empile puis B (note pour avoir "A less or equal than B" intervertir A et B)
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule B-A)
  db 0x0F, 0x9D, 0x45, 0x00						; setge [rbp]
end macro
;			---
macro			CLT					; A < B	A empile puis B
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule A-B)
  db 0x0F, 0x9C, 0x45, 0x00						; setl [rbp]
end macro
;			---
macro			CLE					; A <= B	 A empile puis B
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule A-B)
  db 0x0F, 0x9E, 0x45, 0x00						; setle [rbp]
```

**Bloc à insérer à la place**

```ada
  db 0x0F, 0x94, 0xC0						; sete al
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
end macro
;			---
macro			CNE					; A /= B	 A empile puis B
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule A-B)
  db 0x0F, 0x95, 0xC0						; setne al
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
end macro
;			---
macro			CGT					; A > B A empile puis B (note pour avoir "A less than B" intervertir A et B)
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule B-A)
  db 0x0F, 0x9F, 0xC0						; setg al
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
end macro
;			---
macro			CGE					; A >= B A empile puis B (note pour avoir "A less or equal than B" intervertir A et B)
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule B-A)
  db 0x0F, 0x9D, 0xC0						; setge al
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
end macro
;			---
macro			CLT					; A < B	A empile puis B
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule A-B)
  db 0x0F, 0x9C, 0xC0						; setl al
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
end macro
;			---
macro			CLE					; A <= B	 A empile puis B
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule A-B)
  db 0x0F, 0x9E, 0xC0						; setle al
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
```

### Macro FCEQ

**Ancre**

```ada
  DROP
  db 0xF2, 0x0F, 0x10, 0x45, 0x00					; movsd xmm0, [rbp]		(A)
  db 0x66, 0x0F, 0x2E, 0xC1						; ucomisd xmm0, xmm1
```

**Bloc à remplacer**

```ada
  db 0x0F, 0x94, 0x45, 0x00						; sete [rbp]			(ZF=1 si egal)
  db 0x0F, 0x9B, 0xC0						; setnp al			(PF=0 si pas NaN)
  db 0x20, 0x45, 0x00						; and [rbp], al		(result = equal ET pas NaN)
```

**Bloc à insérer à la place**

```ada
  db 0x0F, 0x94, 0xC0						; sete al			(ZF=1 si egal)
  db 0x0F, 0x9B, 0xC1						; setnp cl			(PF=0 si pas NaN)
  db 0x20, 0xC8							; and al, cl			(equal ET pas NaN)
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
```

### Macro FCNE

**Ancre**

```ada
  DROP
  db 0xF2, 0x0F, 0x10, 0x45, 0x00					; movsd xmm0, [rbp]		(A)
  db 0x66, 0x0F, 0x2E, 0xC1						; ucomisd xmm0, xmm1
```

**Bloc à remplacer**

```ada
  db 0x0F, 0x95, 0x45, 0x00						; setne [rbp]			(ZF=0 si different)
  db 0x0F, 0x9A, 0xC0						; setp al			(PF=1 si NaN)
  db 0x08, 0x45, 0x00						; or [rbp], al			(result = different OU NaN)
```

**Bloc à insérer à la place**

```ada
  db 0x0F, 0x95, 0xC0						; setne al			(ZF=0 si different)
  db 0x0F, 0x9A, 0xC1						; setp cl			(PF=1 si NaN)
  db 0x08, 0xC8							; or al, cl			(different OU NaN)
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
```

### Macro FCGT

**Ancre**

```ada
  DROP
  db 0xF2, 0x0F, 0x10, 0x45, 0x00					; movsd xmm0, [rbp]		(A)
  db 0x66, 0x0F, 0x2E, 0xC1						; ucomisd xmm0, xmm1
```

**Bloc à remplacer**

```ada
  db 0x0F, 0x97, 0x45, 0x00						; seta [rbp]			(A above B)
```

**Bloc à insérer à la place**

```ada
  db 0x0F, 0x97, 0xC0						; seta al			(A above B)
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
```

### Macro FCGE

**Ancre**

```ada
  DROP
  db 0xF2, 0x0F, 0x10, 0x45, 0x00					; movsd xmm0, [rbp]		(A)
  db 0x66, 0x0F, 0x2E, 0xC1						; ucomisd xmm0, xmm1
```

**Bloc à remplacer**

```ada
  db 0x0F, 0x93, 0x45, 0x00						; setae [rbp]			(A above or equal B)
```

**Bloc à insérer à la place**

```ada
  db 0x0F, 0x93, 0xC0						; setae al			(A above or equal B)
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
```

### Macro FCLT

**Ancre**

```ada
  DROP
  db 0xF2, 0x0F, 0x10, 0x45, 0x00					; movsd xmm0, [rbp]		(A)
  db 0x66, 0x0F, 0x2E, 0xC8						; ucomisd xmm1, xmm0		(INVERSER : B vs A)
```

**Bloc à remplacer**

```ada
  db 0x0F, 0x97, 0x45, 0x00						; seta [rbp]			(B above A = A below B)
```

**Bloc à insérer à la place**

```ada
  db 0x0F, 0x97, 0xC0						; seta al			(B above A = A below B)
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
```

### Macro FCLE

**Ancre**

```ada
  DROP
  db 0xF2, 0x0F, 0x10, 0x45, 0x00					; movsd xmm0, [rbp]		(A)
  db 0x66, 0x0F, 0x2E, 0xC8						; ucomisd xmm1, xmm0		(INVERSER : B vs A)
```

**Bloc à remplacer**

```ada
  db 0x0F, 0x93, 0x45, 0x00						; setae [rbp]			(B above or equal A = A below or equal B)
end macro


```

**Bloc à insérer à la place**

```ada
  db 0x0F, 0x93, 0xC0						; setae al			(B above or equal A = A below or equal B)
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
end macro


```


## `src/expander/fasmg/codi_x86_64W.finc` (macros fasmg Windows, même changement)

### Macros CEQ, CNE, CGT, CGE, CLT, CLE

**Ancre**

```ada
;			---
  POP_RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (NXT > TOP ?)
```

**Bloc à remplacer**

```ada
  db 0x0F, 0x94, 0x45, 0x00						; sete [rbp]
end macro
;			---
macro			CNE					; A /= B	 A empile puis B
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule A-B)
  db 0x0F, 0x95, 0x45, 0x00						; setne [rbp]
end macro
;			---
macro			CGT					; A > B A empile puis B (note pour avoir "A less than B" intervertir A et B)
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule B-A)
  db 0x0F, 0x9F, 0x45, 0x00						; setg [rbp]
end macro
;			---
macro			CGE					; A >= B A empile puis B (note pour avoir "A less or equal than B" intervertir A et B)
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule B-A)
  db 0x0F, 0x9D, 0x45, 0x00						; setge [rbp]
end macro
;			---
macro			CLT					; A < B	A empile puis B
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule A-B)
  db 0x0F, 0x9C, 0x45, 0x00						; setl [rbp]
end macro
;			---
macro			CLE					; A <= B	 A empile puis B
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule A-B)
  db 0x0F, 0x9E, 0x45, 0x00						; setle [rbp]
```

**Bloc à insérer à la place**

```ada
  db 0x0F, 0x94, 0xC0						; sete al
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
end macro
;			---
macro			CNE					; A /= B	 A empile puis B
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule A-B)
  db 0x0F, 0x95, 0xC0						; setne al
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
end macro
;			---
macro			CGT					; A > B A empile puis B (note pour avoir "A less than B" intervertir A et B)
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule B-A)
  db 0x0F, 0x9F, 0xC0						; setg al
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
end macro
;			---
macro			CGE					; A >= B A empile puis B (note pour avoir "A less or equal than B" intervertir A et B)
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule B-A)
  db 0x0F, 0x9D, 0xC0						; setge al
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
end macro
;			---
macro			CLT					; A < B	A empile puis B
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule A-B)
  db 0x0F, 0x9C, 0xC0						; setl al
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
end macro
;			---
macro			CLE					; A <= B	 A empile puis B
;			---
  POP_RBX								; depiler le B dans RBX
  db 0x48, 0x39, 0x5D, 0x00						; cmp [rbp], rbx   (comparer avec A, calcule A-B)
  db 0x0F, 0x9E, 0xC0						; setle al
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
```

### Macro FCEQ

**Ancre**

```ada
  DROP
  db 0xF2, 0x0F, 0x10, 0x45, 0x00					; movsd xmm0, [rbp]		(A)
  db 0x66, 0x0F, 0x2E, 0xC1						; ucomisd xmm0, xmm1
```

**Bloc à remplacer**

```ada
  db 0x0F, 0x94, 0x45, 0x00						; sete [rbp]			(ZF=1 si egal)
  db 0x0F, 0x9B, 0xC0						; setnp al			(PF=0 si pas NaN)
  db 0x20, 0x45, 0x00						; and [rbp], al		(result = equal ET pas NaN)
```

**Bloc à insérer à la place**

```ada
  db 0x0F, 0x94, 0xC0						; sete al			(ZF=1 si egal)
  db 0x0F, 0x9B, 0xC1						; setnp cl			(PF=0 si pas NaN)
  db 0x20, 0xC8							; and al, cl			(equal ET pas NaN)
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
```

### Macro FCNE

**Ancre**

```ada
  DROP
  db 0xF2, 0x0F, 0x10, 0x45, 0x00					; movsd xmm0, [rbp]		(A)
  db 0x66, 0x0F, 0x2E, 0xC1						; ucomisd xmm0, xmm1
```

**Bloc à remplacer**

```ada
  db 0x0F, 0x95, 0x45, 0x00						; setne [rbp]			(ZF=0 si different)
  db 0x0F, 0x9A, 0xC0						; setp al			(PF=1 si NaN)
  db 0x08, 0x45, 0x00						; or [rbp], al			(result = different OU NaN)
```

**Bloc à insérer à la place**

```ada
  db 0x0F, 0x95, 0xC0						; setne al			(ZF=0 si different)
  db 0x0F, 0x9A, 0xC1						; setp cl			(PF=1 si NaN)
  db 0x08, 0xC8							; or al, cl			(different OU NaN)
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
```

### Macro FCGT

**Ancre**

```ada
  DROP
  db 0xF2, 0x0F, 0x10, 0x45, 0x00					; movsd xmm0, [rbp]		(A)
  db 0x66, 0x0F, 0x2E, 0xC1						; ucomisd xmm0, xmm1
```

**Bloc à remplacer**

```ada
  db 0x0F, 0x97, 0x45, 0x00						; seta [rbp]			(A above B)
```

**Bloc à insérer à la place**

```ada
  db 0x0F, 0x97, 0xC0						; seta al			(A above B)
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
```

### Macro FCGE

**Ancre**

```ada
  DROP
  db 0xF2, 0x0F, 0x10, 0x45, 0x00					; movsd xmm0, [rbp]		(A)
  db 0x66, 0x0F, 0x2E, 0xC1						; ucomisd xmm0, xmm1
```

**Bloc à remplacer**

```ada
  db 0x0F, 0x93, 0x45, 0x00						; setae [rbp]			(A above or equal B)
```

**Bloc à insérer à la place**

```ada
  db 0x0F, 0x93, 0xC0						; setae al			(A above or equal B)
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
```

### Macro FCLT

**Ancre**

```ada
  DROP
  db 0xF2, 0x0F, 0x10, 0x45, 0x00					; movsd xmm0, [rbp]		(A)
  db 0x66, 0x0F, 0x2E, 0xC8						; ucomisd xmm1, xmm0		(INVERSER : B vs A)
```

**Bloc à remplacer**

```ada
  db 0x0F, 0x97, 0x45, 0x00						; seta [rbp]			(B above A = A below B)
```

**Bloc à insérer à la place**

```ada
  db 0x0F, 0x97, 0xC0						; seta al			(B above A = A below B)
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
```

### Macro FCLE

**Ancre**

```ada
  DROP
  db 0xF2, 0x0F, 0x10, 0x45, 0x00					; movsd xmm0, [rbp]		(A)
  db 0x66, 0x0F, 0x2E, 0xC8						; ucomisd xmm1, xmm0		(INVERSER : B vs A)
```

**Bloc à remplacer**

```ada
  db 0x0F, 0x93, 0x45, 0x00						; setae [rbp]			(B above or equal A = A below or equal B)
end macro


```

**Bloc à insérer à la place**

```ada
  db 0x0F, 0x93, 0xC0						; setae al			(B above or equal A = A below or equal B)
  db 0x0F, 0xB6, 0xC0						; movzx eax, al		(lot 44 : cellule entiere)
  db 0x48, 0x89, 0x45, 0x00					; mov [rbp], rax
end macro


```


## `src/target_code/target_code-emits-x86_64_target.adb`

### Procédures d'émission : nouvelle E_SETCC_CELLULE (après E_POP_RBX)

**Ancre**

```ada
  end	E_POP_RBX;
	---------

```

**Bloc à insérer après l'ancre**

```ada
			-----------------
  procedure		E_SETCC_CELLULE		( CC :INTEGER )						--| 10 octets (lot 44)
  is			-----------------
	--| Booleen d'une comparaison dans la cellule ENTIERE du sommet : setcc al, movzx eax, al,
	--| mov [rbp], rax.  Avant : setcc [rbp], qui laissait les 7 octets hauts de l'operande A
	--| (BT / BF ne lisent que l'octet bas ; une valeur entiere du booleen etait fausse).
  begin
    B( 16#0F# ); B( CC ); B( 16#C0# );									--| setcc al
    B( 16#0F# ); B( 16#B6# ); B( 16#C0# );								--| movzx eax, al
    B( 16#48# ); B( 16#89# ); B( 16#45# ); B( 16#00# );							--| mov [rbp], rax
  end	E_SETCC_CELLULE;
	-----------------

```

### SIZE_OF : tailles des comparaisons

**Ancre**

```ada
				-----------------------
--				C O M P A R A I S O N S

```

**Bloc à remplacer**

```ada
    elsif  M = "CEQ"  then return  16;									--| POP_RBX + cmp + sete
    elsif  M = "CNE"  or else  M = "CGT"  or else  M = "CGE"  or else  M = "CLT"  or else  M = "CLE"
    then return  16;


		-------------------------------------------------------------------------
--		C O M P A R A I S O N S   F L O T T A N T E S   ( S S E 2	d o u b l e )

    elsif  M = "FCEQ"  then return  28;									--| ucomisd + sete, NaN exclu (setnp)
    elsif  M = "FCNE"  then return  28;
    elsif  M = "FCGT"  or else  M = "FCGE"  or else  M = "FCLT"
    then return  22;
    elsif  M = "FCLE"  then return  22;									--| ucomisd inverse + setae
```

**Bloc à insérer à la place**

```ada
    elsif  M = "CEQ"  then return  22;									--| POP_RBX + cmp + setcc al, movzx, mov (lot 44)
    elsif  M = "CNE"  or else  M = "CGT"  or else  M = "CGE"  or else  M = "CLT"  or else  M = "CLE"
    then return  22;


		-------------------------------------------------------------------------
--		C O M P A R A I S O N S   F L O T T A N T E S   ( S S E 2	d o u b l e )

    elsif  M = "FCEQ"  then return  33;									--| ucomisd + sete, NaN exclu (setnp) ; cellule entiere (lot 44)
    elsif  M = "FCNE"  then return  33;
    elsif  M = "FCGT"  or else  M = "FCGE"  or else  M = "FCLT"
    then return  28;
    elsif  M = "FCLE"  then return  28;									--| ucomisd inverse + setae
```

### ENCODE : comparaisons entières

**Ancre**

```ada
    elsif  M = "CEQ"  then
      E_POP_RBX;
      B( 16#48# ); B( 16#39# ); B( 16#5D# ); B( 16#00# );							--| cmp [rbp], rbx
```

**Bloc à remplacer**

```ada
      B( 16#0F# ); B( 16#94# ); B( 16#45# ); B( 16#00# );							--| sete [rbp]

    elsif  M = "CNE"  then										--| A /= B
      E_POP_RBX;
      B( 16#48# ); B( 16#39# ); B( 16#5D# ); B( 16#00# );
      B( 16#0F# ); B( 16#95# ); B( 16#45# ); B( 16#00# );

    elsif  M = "CGT"  then										--| A > B
      E_POP_RBX;
      B( 16#48# ); B( 16#39# ); B( 16#5D# ); B( 16#00# );
      B( 16#0F# ); B( 16#9F# ); B( 16#45# ); B( 16#00# );

    elsif  M = "CGE"  then										--| A >= B
      E_POP_RBX;
      B( 16#48# ); B( 16#39# ); B( 16#5D# ); B( 16#00# );
      B( 16#0F# ); B( 16#9D# ); B( 16#45# ); B( 16#00# );

    elsif  M = "CLT"  then										--| A < B
      E_POP_RBX;
      B( 16#48# ); B( 16#39# ); B( 16#5D# ); B( 16#00# );
      B( 16#0F# ); B( 16#9C# ); B( 16#45# ); B( 16#00# );

    elsif  M = "CLE"  then										--| A <= B
      E_POP_RBX;
      B( 16#48# ); B( 16#39# ); B( 16#5D# ); B( 16#00# );
      B( 16#0F# ); B( 16#9E# ); B( 16#45# ); B( 16#00# );
```

**Bloc à insérer à la place**

```ada
      E_SETCC_CELLULE( 16#94# );								--| lot 44 : cellule entiere

    elsif  M = "CNE"  then										--| A /= B
      E_POP_RBX;
      B( 16#48# ); B( 16#39# ); B( 16#5D# ); B( 16#00# );
      E_SETCC_CELLULE( 16#95# );								--| lot 44 : cellule entiere

    elsif  M = "CGT"  then										--| A > B
      E_POP_RBX;
      B( 16#48# ); B( 16#39# ); B( 16#5D# ); B( 16#00# );
      E_SETCC_CELLULE( 16#9F# );								--| lot 44 : cellule entiere

    elsif  M = "CGE"  then										--| A >= B
      E_POP_RBX;
      B( 16#48# ); B( 16#39# ); B( 16#5D# ); B( 16#00# );
      E_SETCC_CELLULE( 16#9D# );								--| lot 44 : cellule entiere

    elsif  M = "CLT"  then										--| A < B
      E_POP_RBX;
      B( 16#48# ); B( 16#39# ); B( 16#5D# ); B( 16#00# );
      E_SETCC_CELLULE( 16#9C# );								--| lot 44 : cellule entiere

    elsif  M = "CLE"  then										--| A <= B
      E_POP_RBX;
      B( 16#48# ); B( 16#39# ); B( 16#5D# ); B( 16#00# );
      E_SETCC_CELLULE( 16#9E# );								--| lot 44 : cellule entiere
```

### ENCODE : comparaisons flottantes

**Ancre**

```ada
      B( 16#48# ); B( 16#8D# ); B( 16#6D# ); B( 16#F8# );							--| DROP
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#45# ); B( 16#00# );					--| movsd xmm0, [rbp] (A)
      B( 16#66# ); B( 16#0F# ); B( 16#2E# ); B( 16#C1# );							--| ucomisd xmm0, xmm1
```

**Bloc à remplacer**

```ada
      B( 16#0F# ); B( 16#94# ); B( 16#45# ); B( 16#00# );							--| sete [rbp]
      B( 16#0F# ); B( 16#9B# ); B( 16#C0# );								--| setnp al (pas NaN)
      B( 16#20# ); B( 16#45# ); B( 16#00# );								--| and [rbp], al

    elsif  M = "FCNE"  then										--| A /= B flottant (NaN -> vrai)
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#4D# ); B( 16#00# );
      B( 16#48# ); B( 16#8D# ); B( 16#6D# ); B( 16#F8# );
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#45# ); B( 16#00# );
      B( 16#66# ); B( 16#0F# ); B( 16#2E# ); B( 16#C1# );
      B( 16#0F# ); B( 16#95# ); B( 16#45# ); B( 16#00# );
      B( 16#0F# ); B( 16#9A# ); B( 16#C0# );
      B( 16#08# ); B( 16#45# ); B( 16#00# );

    elsif  M = "FCGT"  then										--| A > B flottant
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#4D# ); B( 16#00# );
      B( 16#48# ); B( 16#8D# ); B( 16#6D# ); B( 16#F8# );
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#45# ); B( 16#00# );
      B( 16#66# ); B( 16#0F# ); B( 16#2E# ); B( 16#C1# );
      B( 16#0F# ); B( 16#97# ); B( 16#45# ); B( 16#00# );

    elsif  M = "FCGE"  then										--| A >= B flottant
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#4D# ); B( 16#00# );
      B( 16#48# ); B( 16#8D# ); B( 16#6D# ); B( 16#F8# );
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#45# ); B( 16#00# );
      B( 16#66# ); B( 16#0F# ); B( 16#2E# ); B( 16#C1# );
      B( 16#0F# ); B( 16#93# ); B( 16#45# ); B( 16#00# );

    elsif  M = "FCLT"  then										--| A < B flottant (ucomisd inverse)
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#4D# ); B( 16#00# );
      B( 16#48# ); B( 16#8D# ); B( 16#6D# ); B( 16#F8# );
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#45# ); B( 16#00# );
      B( 16#66# ); B( 16#0F# ); B( 16#2E# ); B( 16#C8# );
      B( 16#0F# ); B( 16#97# ); B( 16#45# ); B( 16#00# );

    elsif  M = "FCLE"  then										--| A <= B flottant
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#4D# ); B( 16#00# );					--| movsd xmm1, [rbp] (B)
      B( 16#48# ); B( 16#8D# ); B( 16#6D# ); B( 16#F8# );							--| DROP
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#45# ); B( 16#00# );					--| movsd xmm0, [rbp] (A)
      B( 16#66# ); B( 16#0F# ); B( 16#2E# ); B( 16#C8# );							--| ucomisd xmm1, xmm0 (inverse)
      B( 16#0F# ); B( 16#93# ); B( 16#45# ); B( 16#00# );							--| setae [rbp]
```

**Bloc à insérer à la place**

```ada
      B( 16#0F# ); B( 16#94# ); B( 16#C0# );								--| sete al (lot 44)
      B( 16#0F# ); B( 16#9B# ); B( 16#C1# );								--| setnp cl (pas NaN)
      B( 16#20# ); B( 16#C8# );									--| and al, cl
      B( 16#0F# ); B( 16#B6# ); B( 16#C0# );								--| movzx eax, al
      B( 16#48# ); B( 16#89# ); B( 16#45# ); B( 16#00# );							--| mov [rbp], rax

    elsif  M = "FCNE"  then										--| A /= B flottant (NaN -> vrai)
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#4D# ); B( 16#00# );
      B( 16#48# ); B( 16#8D# ); B( 16#6D# ); B( 16#F8# );
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#45# ); B( 16#00# );
      B( 16#66# ); B( 16#0F# ); B( 16#2E# ); B( 16#C1# );
      B( 16#0F# ); B( 16#95# ); B( 16#C0# );								--| setne al (lot 44)
      B( 16#0F# ); B( 16#9A# ); B( 16#C1# );								--| setp cl (NaN)
      B( 16#08# ); B( 16#C8# );									--| or al, cl
      B( 16#0F# ); B( 16#B6# ); B( 16#C0# );								--| movzx eax, al
      B( 16#48# ); B( 16#89# ); B( 16#45# ); B( 16#00# );							--| mov [rbp], rax

    elsif  M = "FCGT"  then										--| A > B flottant
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#4D# ); B( 16#00# );
      B( 16#48# ); B( 16#8D# ); B( 16#6D# ); B( 16#F8# );
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#45# ); B( 16#00# );
      B( 16#66# ); B( 16#0F# ); B( 16#2E# ); B( 16#C1# );
      E_SETCC_CELLULE( 16#97# );								--| lot 44 : cellule entiere

    elsif  M = "FCGE"  then										--| A >= B flottant
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#4D# ); B( 16#00# );
      B( 16#48# ); B( 16#8D# ); B( 16#6D# ); B( 16#F8# );
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#45# ); B( 16#00# );
      B( 16#66# ); B( 16#0F# ); B( 16#2E# ); B( 16#C1# );
      E_SETCC_CELLULE( 16#93# );								--| lot 44 : cellule entiere

    elsif  M = "FCLT"  then										--| A < B flottant (ucomisd inverse)
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#4D# ); B( 16#00# );
      B( 16#48# ); B( 16#8D# ); B( 16#6D# ); B( 16#F8# );
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#45# ); B( 16#00# );
      B( 16#66# ); B( 16#0F# ); B( 16#2E# ); B( 16#C8# );
      E_SETCC_CELLULE( 16#97# );								--| lot 44 : cellule entiere

    elsif  M = "FCLE"  then										--| A <= B flottant
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#4D# ); B( 16#00# );					--| movsd xmm1, [rbp] (B)
      B( 16#48# ); B( 16#8D# ); B( 16#6D# ); B( 16#F8# );							--| DROP
      B( 16#F2# ); B( 16#0F# ); B( 16#10# ); B( 16#45# ); B( 16#00# );					--| movsd xmm0, [rbp] (A)
      B( 16#66# ); B( 16#0F# ); B( 16#2E# ); B( 16#C8# );							--| ucomisd xmm1, xmm0 (inverse)
      E_SETCC_CELLULE( 16#93# );								--| lot 44 : cellule entiere
```

