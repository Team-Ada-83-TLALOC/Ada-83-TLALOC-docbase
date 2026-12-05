SECTION .text
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_Video_Init			
global _ASM_Video_Init
_ASM_Video_Init:
  push	eax		; Garer eax
  push	edx
  mov	dx, 0x3CC
  mov	al, 0xC3
  out	dx, al
  pop	edx
  pop	eax		; Restaurer eax
  ret			; Retourner
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 2)	Procedure _ASM_ReadScanLine(aBuf: Adr; v,h, L: S4)			
global _ASM_ReadScanLine
_ASM_ReadScanLine:
  pusha		; Pushad : sauver tous les registres
  mov	edi, dword [esp+36]		; EDI contient L
  or	edi, edi		; tester L
  jle	.Fin		; Longueur nulle ou nZgative : terminer

  mov	esi, dword [esp+44]		; esi = v
  mov	ebx, dword [esp+40]		; ebx = h
  ;	Calcul de l'adresse de l'octet Zcran
  mov	ecx, esi		; Dupliquer v
  shl	esi, 6		; v * 64
  shl	ecx, 4		; v * 16
  add	esi, ecx		; esi = 80 * v
  add	esi, 0x000A0000		; esi = 80 * v + VGABase
  mov	ecx, ebx		; ecx = h (pour plus tard)
  shr	ebx, 3		; ebx = h div 8
  add	esi, ebx		; ESI = aOctetEcran = VGABase + 80 * v + h div 8

  and	cl, 7		; h modulo 8 (rang du premier bit depuis la gauche)

  mov	edx, dword [esp+48]		; EDX contient aBuf
  mov	eax, esi		; Partie basse de l'adresse d'octet Zcran
  and	al, 1		; Adresse d'octet mod 2
  jz	.AlignePair		; Est nul, on est sur une fronti_re de mot ou de long

  ;	PRENDRE UN OCTET Pour rattraper une fronti_re paire
  mov	al, byte [esi]		; Lire l'octet Zcran
  rol	al, cl		; Mettre le bit de dZpart en position 7
.TesteBit1:
  xor	ch, ch		; Octet ^ Zcrire mis ^ 0 (Blanc)
  rol	al, 1		; Tourner pour tester le bit
  jc	.EcrireOctet1		; Bit ^ 1 (blanc sur Zcran PC)
  not	ch		; Octet ^ Zcrire mis ^ xFF (Noir)
.EcrireOctet1:
  mov	byte [edx], ch		; Ecrire l'octet dans le tampon
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  inc	edx		; Pointer la suite tampon
  inc	cl		; IncrZmenter le numZro de bit
  cmp	cl, 8		; Bit numZro 8 ?
  jl	.TesteBit1		; Non, traiter le bit suivant
  inc	esi		; Pointer l'octet suivant sur l'Zcran
  xor	cl, cl		; On partira avec le bit 0 ^ gauche sur la suite
  ;	ON EST SUR UNE FRONTIERE DE MOT   
.AlignePair:
   mov	eax, esi		; adresse d'octet Zcran dans eax
   and	eax, 0x0003		; h mod 4
   jz	.Aligne4		; On est sur une fronti_re de long
  ;	TRANSFERER 2 OCTETS	ECRANS	   Pour rattraper une fronti_re de long
  mov	ax, word [esi]		; Lire le mot Zcran
  xchg	al, ah		; Remettre les octets en ordre dans le registre
  rol	ax, cl		; Mettre le bit de dZpart en position 15
.TesteBit2:
  xor	ch, ch		; Octet ^ Zcrire mis ^ 0 (Blanc)
  rol	ax, 1		; Tourner pour tester le bit
  jc	.EcrireOctet2		; Bit ^ 1 (blanc sur Zcran PC)
  not	ch		; Octet ^ Zcrire mis ^ xFF (Noir)
.EcrireOctet2:
  mov	byte [edx], ch		; Ecrire l'octet dans le tampon
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  inc	edx		; Pointer la suite tampon
  inc	cl		; IncrZmenter le numZro de bit
  cmp	cl, 16		; Bit numZro 16 ?
  jl	.TesteBit2		; Non, traiter le bit suivant
  add	esi, 2		; Pointer l'octet suivant le mot sur l'Zcran
  xor	cl, cl		; On partira avec le bit 0 ^ gauche sur la suite
  ;	ON EST SUR UNE FRONTIERE DE LONG   
.Aligne4:
  ;	TRANSFERER 4 OCTETS ECRANS
  mov	eax, dword [esi]		; Lire le long Zcran
  bswap	eax		; bswap eax : Remettre les octets en ordre dans le registre
  rol	eax, cl		; Mettre le bit de dZpart en position 32
.TesteBit3:
  xor	ch, ch		; Octet ^ Zcrire mis ^ 0 (Blanc)
  rol	eax, 1		; Tourner pour tester le bit
  jc	.EcrireOctet3		; Bit ^ 1 (blanc sur Zcran PC)
  not	ch		; Octet ^ Zcrire mis ^ xFF (Noir)
.EcrireOctet3:
  mov	byte [edx], ch		; Ecrire l'octet dans le tampon
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  inc	edx		; Pointer la suite tampon
  inc	cl		; IncrZmenter le numZro de bit
  cmp	cl, 32		; Bit numZro 32 ?
  jl	.TesteBit3		; Non, traiter le bit suivant
  add	esi, 4		; Pointer l'octet suivant le mot sur l'Zcran
  xor	cl, cl
  jmp	.Aligne4

.Fin:
  popa			; Popad : Restaurer tous les registres
  ret 16			; Retour avec dZsallocation des param_tres
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 3)	Procedure _ASM_WriteScanLine(Mode: S4; aBuf: Adr; v,h, L: S4)
global _ASM_WriteScanLine
_ASM_WriteScanLine:
  pusha		; Pushad : sauver tous les registres

  mov	edi, dword [esp+36]	; EDI contient L
  or	edi, edi		; tester L
  jle	.Fin		; Longueur nulle ou nZgative : terminer

  mov	esi, dword [esp+44]	; ESI contient v
  mov	edx, dword [esp+48]	; EDX contient aBuf
  mov	ebx, dword [esp+40]	; ebx= h
  ;	Calcul de l'adresse de l'octet Zcran
  mov	ecx, esi		; Dupliquer v
  shl	esi, 6		; v * 64
  shl	ecx, 4		; v * 16
  add	esi, ecx		; esi = 80 * v
  add	esi, 0x000A0000		; esi = 80 * v + VGABase
  mov	ecx, ebx		; ecx = h (pour plus tard)
  shr	ebx, 3		; ebx = h div 8
  add	esi, ebx		; ESI = aOctetEcran = VGABase + 80 * v + h div 8

  and	cl, 7		; h modulo 8 (rang du premier bit depuis la gauche)
  mov	ah, 0x80		; AH = Masque du bit Zcran traitZ
  shr	ah, cl		; Glisser le masque sur le bit de dZpart suivant h
  ;	DETERMINATION DU MODE
  xor	cl, cl		; CL = registe d'inversion Zventuel
  mov	al, byte [esp+52]	; al contient Mode
  cmp	al, 4		; Mode - 4 ?
  jl	.PasNot		; Mode 0 ^ 3 sans not
  not	cl		; Registre d'inversion ^ FF
  sub	al, 4		; Ramener le mode standard
.PasNot:
  cmp	al, 1		; Mode - 1 ?
  jl	.Mode_Copy		; Mode 0 (copy)
  je	.Mode_Or		; Mode 1 (or)
  cmp	al, 3		; Mode - 3 ?
  jl	.Mode_Xor		; Mode 2 (xor)
  jmp	.Mode_Bic		; Mode 3 (bic)

  ;	MODE COPY	
.Mode_Copy:
  mov	bl, ah		; bl = masque
  not	bl		; BL = masque inversZ
.Copy_OctetEcranSuivant:
  mov	al, byte [esi]		; Prendre l'octet Zcran
.Copy_TraiteOctetTampon:
  mov	ch, byte [edx]		; Lire l'octet tampon
  inc	edx		; Pointer la suite du tampon
  or	al, ah		; Hypoth_se : Octet blanc, bit ^ 1
  xor	ch, cl		; Inversion Zventuelle de cet octet
  jz	.Copy_BitMis		; Octet blanc, le bit est dZj^ mis ^ 1
  and	al, bl		; Octet noir, bit ^ 0
.Copy_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  ror	bl, 1		; Tourner le masque inversZ
  ror	ah, 1		; Tourner le masque
  jnc	.Copy_TraiteOctetTampon	; Le bit du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  jmp	.Copy_OctetEcranSuivant

  ;	MODE OR	
.Mode_Or:
  not	ah		; Inverser le masque
.Or_OctetEcranSuivant:
  mov	al, byte [esi]		; Prendre l'octet Zcran
.Or_TraiteOctetTampon:
  mov	ch, byte [edx]		; Lire l'octet tampon
  inc	edx		; Pointer la suite du tampon
  xor	ch, cl		; Inversion Zventuelle de cet octet
  jz	.Or_BitMis		; Pixel blanc du tampon, le bit est laissZ ^ sa valeur (mode Ou)
  and	al, ah		; Bit ^ 0 (noir)
.Or_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  ror	ah, 1		; Tourner le masque
  jc	.Or_TraiteOctetTampon	; Le bit ^ 0 du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  jmp	.Or_OctetEcranSuivant

  ;	MODE XOR	
.Mode_Xor:
  mov	al, byte [esi]		; Prendre l'octet Zcran
.Xor_TraiteOctetTampon:
  mov	ch, byte [edx]		; Lire l'octet tampon
  inc	edx		; Pointer la suite du tampon
  xor	ch, cl		; Inversion Zventuelle de cet octet
  jz	.Xor_BitMis		; Pixel blanc du tampon, le bit est laissZ ^ sa valeur (mode Xor)
  xor	al, ah		; Bit basculZ
.Xor_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  ror	ah, 1		; Tourner le masque
  jnc	.Xor_TraiteOctetTampon	; Le bit du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  jmp	.Mode_Xor

  ;	MODE BIC	
.Mode_Bic:
  mov	al, byte [esi]		; Prendre l'octet Zcran
.Bic_TraiteOctetTampon:
  mov	ch, byte [edx]		; Lire l'octet tampon
  inc	edx		; Pointer la suite du tampon
  xor	ch, cl		; Inversion Zventuelle de cet octet
  jz	.Bic_BitMis		; Pixel blanc du tampon, le bit est laissZ ^ sa valeur (mode Xor)
  or	al, ah		; Bit forcZ ^ blanc
.Bic_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  ror	ah, 1		; Tourner le masque
  jnc	.Bic_TraiteOctetTampon	; Le bit du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  jmp	.Mode_Bic

.Fin:
  mov	byte [esi], al		; Ecrire le dernier octet ^ l'Zcran
  popa			; Popad : Restaurer tous les registres
  ret 20			; Retour avec dZsallocation des param_tres
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 4)	Procedure _ASM_WritePatScanLine(Mode: S4; aPat: Adr; v,h,L: S4)			
global _ASM_WritePatScanLine
_ASM_WritePatScanLine:
  pusha			; Pushad : sauver tous les registres

  mov	edi, dword [esp+36]	; EDI contient L
  or	edi, edi		; tester L
  jle	.Fin		; Longueur nulle ou nZgative : terminer

 ;	Calcul de aPatV, adresse du dZbut sur le Pat
  mov	ebp, dword [esp+44]		; ebp = v
  mov	esi, ebp		; esi = v (pour plus tard)
  and	ebp, 0x00000007		; ebp = v mod 8
  shl	ebp, 3		; ebp = 8 * (v mod 8) = dZcalage sur le pat dz au v
  add	ebp, dword [esp+48]		; EBP = DZbut de ligne Pat = 8 * (v mod 8) + aPat
  mov	edx, dword [esp+40]		; edx = h
  mov	ebx, edx		; ebx = h (pour plus tard)
  and	edx, 0x00000007		; edx = h mod 8 
  add	edx, ebp		; EDX = Adresse dZbut sur Pat = aPat + 8 * (v mod 8) + h mod 8
  ;	Calcul de l'adresse de l'octet Zcran
  mov	ecx, esi		; Dupliquer v
  shl	esi, 6		; v * 64
  shl	ecx, 4		; v * 16
  add	esi, ecx		; esi = 80 * v
  add	esi, 0x000A0000		; esi = 80 * v + VGABase
  mov	ecx, ebx		; ecx = h (pour plus tard)
  shr	ebx, 3		; ebx = h div 8
  add	esi, ebx		; ESI = aOctetEcran = VGABase + 80 * v + h div 8

  and	cl, 7		; h modulo 8 (rang du premier bit depuis la gauche)
  mov	ah, 0x80		; AH = Masque de positionnement de bit
  ror	ah, cl		; Glisser le masque sur le bit de dZpart

  ;	DETERMINATION DU MODE
  mov	al, byte [esp+52]		; al contient Mode
  xor	cl, cl		; CL = Registre d'inversion de pattern
  cmp	al, 4		; Mode - 4 ?
  jl	.PasNot		; Mode 0 ^ 3 sans not
  not	cl		; Registre d'inversion ^ FF
  sub	al, 4		; Ramener le mode standard
.PasNot:
  cmp	al, 1		; Mode - 1 ?
  jl	.Mode_Copy		; Mode 0 (copy)
  je	.Mode_Or		; Mode 1 (or)
  cmp	al, 3		; Mode - 3 ?
  jl	.Mode_Xor		; Mode 2 (xor)
  jmp	.Mode_Bic		; Mode 3 (bic)

  ;	MODE COPY	
.Mode_Copy:
  mov	bl, ah		; bl = masque
  not	bl		; bl = masque inversZ
.Copy_OctetEcranSuivant:
  mov	al, byte [esi]		; Prendre l'octet Zcran dans al
.Copy_TraiteOctetTampon:
  mov	ch, byte [edx]		; Lire l'octet Pat dans ch
  inc	edx		; Pointer la suite du tampon
  or	al, ah		; Hypoth_se : Octet blanc, bit ^ 1
  xor	ch, cl		; Inversion Zventuelle de l'octet Pat
  jz	.Copy_BitMis		; Octet blanc, la bit est dZj^ mis ^ 1
  and	al, bl		; Octet noir, bit ^ 0
.Copy_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  ror	bl, 1		; Tourner le masque inversZ
  ror	ah, 1		; Tourner le masque
  jnc	.Copy_TraiteOctetTampon	; Le bit du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  mov	edx, ebp		; Replacer le pointeur d'octet pat en dZbut de ligne Pat
  jmp	.Copy_OctetEcranSuivant

  ;	MODE OR	
.Mode_Or:
  not	ah		; Inverser le masque
.Or_OctetEcranSuivant:
  mov	al, byte [esi]		; Prendre l'octet Zcran
.Or_TraiteOctetTampon:
  mov	ch, byte [edx]		; Lire l'octet tampon
  inc	edx		; Pointer la suite du tampon
  xor	ch, cl		; Inversion Zventuelle de cet octet
  jz	.Or_BitMis		; Pixel blanc du tampon, le bit est laissZ ^ sa valeur (mode Ou)
  and	al, ah		; Bit ^ 0 (noir)
.Or_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  ror	ah, 1		; Tourner le masque
  jc	.Or_TraiteOctetTampon	; Le bit ^ 0 du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  mov	edx, ebp		; Replacer le pointeur d'octet pat en dZbut de ligne Pat
  jmp	.Or_OctetEcranSuivant

  ;	MODE XOR	
.Mode_Xor:
  mov	al, byte [esi]		; Prendre l'octet Zcran
.Xor_TraiteOctetTampon:
  mov	ch, byte [edx]		; Lire l'octet tampon
  inc	edx		; Pointer la suite du tampon
  xor	ch, cl		; Inversion Zventuelle de cet octet
  jz	.Xor_BitMis		; Pixel blanc du tampon, le bit est laissZ ^ sa valeur (mode Xor)
  xor	al, ah		; Bit basculZ
.Xor_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  ror	ah, 1		; Tourner le masque
  jnc	.Xor_TraiteOctetTampon	; Le bit du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  mov	edx, ebp		; Replacer le pointeur d'octet pat en dZbut de ligne Pat
  jmp	.Mode_Xor

  ;	MODE BIC	
.Mode_Bic:
  mov	al, byte [esi]		; Prendre l'octet Zcran
.Bic_TraiteOctetTampon:
  mov	ch, byte [edx]		; Lire l'octet tampon
  inc	edx		; Pointer la suite du tampon
  xor	ch, cl		; Inversion Zventuelle de cet octet
  jz	.Bic_BitMis		; Pixel blanc du tampon, le bit est laissZ ^ sa valeur (mode Xor)
  or	al, ah		; Bit forcZ ^ blanc
.Bic_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  ror	ah, 1		; Tourner le masque
  jnc	.Bic_TraiteOctetTampon	; Le bit du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  mov	edx, ebp		; Replacer le pointeur d'octet pat en dZbut de ligne Pat
  jmp	.Mode_Bic

.Fin:
  mov	byte [esi], al		; Ecrire le dernier octet ^ l'Zcran
  popa			; Popad : Restaurer tous les registres
  ret 20			; Retour avec dZsallocation des param_tres
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 5)	Procedure _ASM_WriteMaskedScanLine(Mode: S4; aBuf, aMask: Adr; v,h, L: S4)
global _ASM_WriteMaskedScanLine
_ASM_WriteMaskedScanLine:
  pusha			; Pushad : sauver tous les registres

  mov	edi, dword [esp+36]		; EDI contient L
  or	edi, edi		; tester L
  jle	.Fin		; Longueur nulle ou nZgative : terminer

  mov	ebp, dword [esp+48]		; EBP = aMask
  mov	esi, dword [esp+44]		; esi = v
  mov	edx, dword [esp+52]		; EDX = aBuf
  ;	Calcul de l'adresse de l'octet Zcran
  mov	ecx, esi		; Dupliquer v
  shl	esi, 6		; v * 64
  shl	ecx, 4		; v * 16
  add	esi, ecx		; esi = 80 * v
  mov	ebx, dword [esp+40]	; ebx = h
  mov	ecx, ebx		; ecx = h
  sar	ebx, 3		; ebx = h div 8
  lea	esi, [0x000A0000 + esi + ebx]	; ESI = aOctetEcran = VGABase + 80 * v + h div 8
  and	cl, 7		; h modulo 8 (rang du premier bit depuis la gauche)
  mov	ah, 0x80		; Masque de positionnement de bit
  shr	ah, cl		; Glisser le masque sur le bit de dZpart
  ;	DETERMINATION DU MODE
  xor	cl, cl		; Registe d'inversion Zventuel
  mov	al, byte [esp+56]		; al contient Mode
  cmp	al, 4		; Mode - 4 ?
  jl	.PasNot		; Mode 0 ^ 3 sans not
  not	cl		; Registre d'inversion ^ FF
  sub	al, 4		; Ramener le mode standard
.PasNot:
  cmp	al, 1		; Mode - 1 ?
  jl	.Mode_Copy		; Mode 0 (copy)
  je	.Mode_Or		; Mode 1 (or)
  cmp	al, 3		; Mode - 3 ?
  jl	.Mode_Xor		; Mode 2 (xor)
  jmp	.Mode_Bic		; Mode 3 (bic)

  ;	MODE COPY	
.Mode_Copy:
  mov	bl, ah		; bl = masque
  not	bl		; bl = masque inversZ
.Copy_OctetEcranSuivant:
  mov	al, byte [esi]		; Prendre l'octet Zcran
.Copy_TraiteOctetTampon:
  cmp	byte [ebp], 0
  jz	.Copy_BitMis		; Octet du masque ^ 0, ne pas modifier le bit
  mov	ch, byte [edx]		; Lire l'octet tampon
  or	al, ah		; Hypoth_se : Octet blanc, bit ^ 1
  xor	ch, cl		; Inversion Zventuelle de cet octet
  jz	.Copy_BitMis		; Octet blanc, la bit est dZj^ mis ^ 1
  and	al, bl		; Octet noir, bit ^ 0
.Copy_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  inc	edx		; Pointer la suite du tampon
  inc	ebp		; Pointer la suite du masque
  ror	bl, 1		; Tourner le masque inversZ
  ror	ah, 1		; Tourner le masque
  jnc	.Copy_TraiteOctetTampon	; Le bit du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  jmp	.Copy_OctetEcranSuivant

  ;	MODE OR	
.Mode_Or:
  not	ah		; Inverser le masque
.Or_OctetEcranSuivant:
  mov	al, byte [esi]		; Prendre l'octet Zcran
.Or_TraiteOctetTampon:
  cmp	byte [ebp], 0
  jz	.Or_BitMis		; Octet du masque ^ 0, ne pas modifier le bit
  mov	ch, byte [edx]		; Lire l'octet tampon
  xor	ch, cl		; Inversion Zventuelle de cet octet
  jz	.Or_BitMis		; Pixel blanc du tampon, le bit est laissZ ^ sa valeur (mode Ou)
  and	al, ah		; Bit ^ 0 (noir)
.Or_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  inc	edx		; Pointer la suite du tampon
  inc	ebp		; Pointer la suite du masque
  ror	ah, 1		; Tourner le masque
  jc	.Or_TraiteOctetTampon	; Le bit ^ 0 du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  jmp	.Or_OctetEcranSuivant

  ;	MODE XOR	
.Mode_Xor:
  mov	al, byte [esi]		; Prendre l'octet Zcran
.Xor_TraiteOctetTampon:
  cmp	byte [ebp], 0
  jz	.Xor_BitMis		; Octet du masque ^ 0, ne pas modifier le bit
  mov	ch, byte [edx]		; Lire l'octet tampon
  xor	ch, cl		; Inversion Zventuelle de cet octet
  jz	.Xor_BitMis		; Pixel blanc du tampon, le bit est laissZ ^ sa valeur (mode Xor)
  xor	al, ah		; Bit basculZ
.Xor_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  inc	edx		; Pointer la suite du tampon
  inc	ebp		; Pointer la suite du masque
  ror	ah, 1		; Tourner le masque
  jnc	.Xor_TraiteOctetTampon	; Le bit du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  jmp	.Mode_Xor

  ;	MODE BIC	
.Mode_Bic:
  mov	al, byte [esi]		; Prendre l'octet Zcran
.Bic_TraiteOctetTampon:
  cmp	byte [ebp], 0
  jz	.Bic_BitMis		; Octet du masque ^ 0, ne pas modifier le bit
  mov	ch, byte [edx]		; Lire l'octet tampon
  xor	ch, cl		; Inversion Zventuelle de cet octet
  jz	.Bic_BitMis		; Pixel blanc du tampon, le bit est laissZ ^ sa valeur (mode Xor)
  or	al, ah		; Bit forcZ ^ blanc
.Bic_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  inc	edx		; Pointer la suite du tampon
  inc	ebp		; Pointer la suite du masque
  ror	ah, 1		; Tourner le masque
  jnc	.Bic_TraiteOctetTampon	; Le bit du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  jmp	.Mode_Bic

.Fin:
  mov	byte [esi], al		; Ecrire le dernier octet ^ l'Zcran
  popa			; Popad : Restaurer tous les registres
  ret 24			; Retour avec dZsallocation des param_tres
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 6)	Procedure _ASM_WriteMaskedPatScanLine (Mode: S4; aPat, aMask: Adr; v,h, L: S4);
global _ASM_WriteMaskedPatScanLine
_ASM_WriteMaskedPatScanLine:

  pusha		; Pushad : sauver tous les registres

  mov	edi, dword [esp+36]		; EDI contient L
  or	edi, edi		; tester L
  jle	.Fin		; Longueur nulle ou nZgative : terminer

 ;	Calcul de aPatV, adresse du dZbut sur le Pat
  mov	ebp, dword [esp+44]		; ebp = v
  mov	esi, ebp		; esi = v (pour plus tard)
  and	ebp, 0x00000007		; ebp = v mod 8
  shl	ebp, 3		; ebp = 8 * (v mod 8) = dZcalage sur le pat dz au v
  add	ebp, dword [esp+52]		; EBP = DZbut de ligne Pat = 8 * (v mod 8) + aPat
  mov	edx, dword [esp+40]		; edx = h
  mov	ebx, edx		; ebx = h (pour plus tard)
  and	edx, 0x00000007		; edx = h mod 8 
  add	edx, ebp		; EDX = Adresse dZbut sur Pat = aPat + 8 * (v mod 8) + h mod 8
  ;	Calcul de l'adresse de l'octet Zcran
  mov	ecx, esi		; Dupliquer v
  shl	esi, 6		; v * 64
  shl	ecx, 4		; v * 16
  add	esi, ecx		; esi = 80 * v
  mov	ecx, ebx		; ecx = h
  sar	ebx, 3		; ebx = h div 8
  lea	esi, [0x000A0000 + esi + ebx]	; ESI = aOctetEcran = VGABase + 80 * v + h div 8
  and	cl, 7		; h modulo 8 (rang du premier bit depuis la gauche)
  mov	ah, 0x80		; AH = Masque de positionnement de bit
  shr	ah, cl		; Glisser le masque sur le bit de dZpart

  mov	ebx, dword [esp+48]		; EBX = aMask

  ;	DETERMINATION DU MODE
  mov	al, byte [esp+56]		; al contient Mode
  xor	cl, cl		; CL = Registre d'inversion de pattern
  cmp	al, 4		; Mode - 4 ?
  jl	.PasNot		; Mode 0 ^ 3 sans not
  not	cl		; Registre d'inversion ^ FF
  sub	al, 4		; Ramener le mode standard
.PasNot:
  cmp	al, 1		; Mode - 1 ?
  jl	.Mode_Copy		; Mode 0 (copy)
  je	.Mode_Or		; Mode 1 (or)
  cmp	al, 3		; Mode - 3 ?
  jl	.Mode_Xor		; Mode 2 (xor)
  jmp	.Mode_Bic		; Mode 3 (bic)

  ;	MODE COPY	
.Mode_Copy:
  mov	al, byte [esi]		; Prendre l'octet Zcran
.Copy_TraiteOctetTampon:
  cmp	byte [ebx], 0
  jz	.Copy_BitMis		; Octet du masque ^ 0, ne pas modifier le bit
  mov	al, byte [edx]		; Lire l'octet Pat
  or	al, ah		; Hypoth_se : Octet blanc, bit ^ 1
  xor	al, cl		; Inversion Zventuelle de cet octet
  jz	.Copy_BitMis		; Octet blanc, la bit est dZj^ mis ^ 1
  not	ah
  and	al, ah		; Octet noir, bit ^ 0
  not	ah
.Copy_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  inc	edx		; Pointer la suite du tampon
  inc	ebx		; Pointer la suite du masque
  ror	ah, 1		; Tourner le masque
  jnc	.Copy_TraiteOctetTampon	; Le bit du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  mov	edx, ebp		; Replacer le pointeur d'octet pat en dZbut de ligne Pat
  jmp	.Mode_Copy

  ;	MODE OR	
.Mode_Or:
  not	ah		; Inverser le masque
.Or_OctetEcranSuivant:
  mov	al, byte [esi]		; Prendre l'octet Zcran
.Or_TraiteOctetTampon:
  cmp	byte [ebx], 0
  jz	.Or_BitMis		; Octet du masque ^ 0, ne pas modifier le bit
  mov	ch, byte [edx]		; Lire l'octet tampon
  xor	ch, cl		; Inversion Zventuelle de cet octet
  jz	.Or_BitMis		; Pixel blanc du tampon, le bit est laissZ ^ sa valeur (mode Ou)
  and	al, ah		; Bit ^ 0 (noir)
.Or_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  inc	edx		; Pointer la suite du tampon
  inc	ebx		; Pointer la suite du masque
  ror	ah, 1		; Tourner le masque
  jc	.Or_TraiteOctetTampon	; Le bit ^ 0 du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  mov	edx, ebp		; Replacer le pointeur d'octet pat en dZbut de ligne Pat
  jmp	.Or_OctetEcranSuivant

  ;	MODE XOR	
.Mode_Xor:
  mov	al, byte [esi]		; Prendre l'octet Zcran
.Xor_TraiteOctetTampon:
  cmp	byte [ebx], 0
  jz	.Xor_BitMis		; Octet du masque ^ 0, ne pas modifier le bit
  mov	ch, byte [edx]		; Lire l'octet tampon
  xor	ch, cl		; Inversion Zventuelle de cet octet
  jz	.Xor_BitMis		; Pixel blanc du tampon, le bit est laissZ ^ sa valeur (mode Xor)
  xor	al, ah		; Bit basculZ
.Xor_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  inc	edx		; Pointer la suite du tampon
  inc	ebx		; Pointer la suite du masque
  ror	ah, 1		; Tourner le masque
  jnc	.Xor_TraiteOctetTampon	; Le bit du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  mov	edx, ebp		; Replacer le pointeur d'octet pat en dZbut de ligne Pat
  jmp	.Mode_Xor

  ;	MODE BIC	
.Mode_Bic:
  mov	al, byte [esi]		; Prendre l'octet Zcran
.Bic_TraiteOctetTampon:
  cmp	byte [ebx], 0
  jz	.Bic_BitMis		; Octet du masque ^ 0, ne pas modifier le bit
  mov	ch, byte [edx]		; Lire l'octet tampon
  xor	ch, cl		; Inversion Zventuelle de cet octet
  jz	.Bic_BitMis		; Pixel blanc du tampon, le bit est laissZ ^ sa valeur (mode Xor)
  or	al, ah		; Bit forcZ ^ blanc
.Bic_BitMis:
  dec	edi		; L:= L - 1
  jz	.Fin		; L = 0 terminer
  inc	edx		; Pointer la suite du tampon
  inc	ebx		; Pointer la suite du masque
  ror	ah, 1		; Tourner le masque
  jnc	.Bic_TraiteOctetTampon	; Le bit du masque n'est pas remontZ en haut
  mov	byte [esi], al		; Ecrire l'octet ^ l'Zcran
  inc	esi		; Pointer la suite Zcran
  mov	edx, ebp		; Replacer le pointeur d'octet pat en dZbut de ligne Pat
  jmp	.Mode_Bic

.Fin:
  mov	byte [esi], al		; Ecrire le dernier octet ^ l'Zcran
  popa			; Popad : Restaurer tous les registres
  ret 24			; Retour avec dZsallocation des param_tres
