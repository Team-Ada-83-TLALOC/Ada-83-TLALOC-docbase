SECTION .text
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	SERVICES D'ACCES AUX PORTS
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Function _ASM_InB (AdrPort: Adr): S4;
global _ASM_InB
_ASM_InB:
  push	edx		; Garer edx
  mov	edx, dword [esp+8]		; AdrPort dans edx
  xor	eax, eax		; Nettoyer eax
  in	al, dx		; Lire le port
  pop	edx		; Restaurer edx
  ret 4			; Ret near avec d‚sallocation de 4 octets
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 2)	Function _ASM_InW (AdrPort: Adr): S4;
global _ASM_InW
_ASM_InW:
  push	edx		; Garer edx
  mov	edx, dword [esp+8]		; AdrPort dans edx
  xor	eax, eax		; Nettoyer eax
  in	ax, dx		; 16 bits
  pop	edx		; Restaurer edx
  ret 4			; Ret near avec d‚sallocation de 4 octets
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 3)	Function _ASM_InD (AdrPort: Adr): S4;
global _ASM_InD
_ASM_InD:
  push	edx		; Garer edx
  mov	edx, dword [esp+8]		; AdrPort dans edx
  xor	eax, eax		; Nettoyer eax
  in	eax, dx		; Lire le port
  pop	edx		; Restaurer edx
  ret 4			; Ret near avec d‚sallocation de 4 octets
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 4)	Procedure _ASM_OutB (AdrPort: Adr; ValPort: S4);
global _ASM_OutB
_ASM_OutB:
  push	eax		; Garer eax
  push	edx		; Garer edx
  mov	edx, dword [esp+16]		; AdrPort dans edx
  mov	eax, dword [esp+12]		; ValPort dans eax
  out	dx, al		; 8 bits ecrire sur le port
  pop	edx		; Restaurer edx
  pop	eax		; Restaurer eax
  ret 8			; Ret near avec d‚sallocation de 8 octets
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 5)	Procedure _ASM_OutW (AdrPort: Adr; ValPort: S4);
global _ASM_OutW
_ASM_OutW:
  push	eax		; Garer eax
  push	edx		; Garer edx
  mov	edx, dword [esp+16]		; AdrPort dans edx
  mov	eax, dword [esp+12]		; ValPort dans eax
  out	dx, ax		; 16 bits
  pop	edx		; Restaurer edx
  pop	eax		; Restaurer eax
  ret 8			; Ret near avec d‚sallocation de 8 octets
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 6)	Procedure _ASM_OutD (AdrPort: Adr; ValPort: S4);
global _ASM_OutD
_ASM_OutD:
  push	eax		; Garer eax
  push	edx		; Garer edx
  mov	edx, dword [esp+16]		; AdrPort dans edx
  mov	eax, dword [esp+12]		; ValPort dans eax
  out	dx, eax		; Ecrire sur le port
  pop	edx		; Restaurer edx
  pop	eax		; Restaurer eax
  ret 8			; Ret near avec d‚sallocation de 8 octets
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||


;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	SERVICES DE GESTION DE LA DMA
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

; Erreurs
CanalDMAIncorrect	equ 0x00030001
ModeDMAIncorrect	equ 0x00030001
; DMA Esclave adresses de port utiles
DMA_E_A2		equ 4	; Canal 2 Adresse du tampon
DMA_E_T2		equ 5	; Canal 2 Taille du transfert en octets
DMA_E_StatCmd		equ 8	; Read Status/Write Command
DMA_E_RCmdWbm		equ 0xA	; Read Command/Write Single bit mask
DMA_E_Mode		equ 0xB	; Read/Write Mode register
DMA_E_FF		equ 0xC	; Writing this address clears byte flip flop
DMA_E_Clear		equ 0xD	; Write causes MASTER Clear (Read from Temp Reg)
DMA_E_MskBts		equ 0xF	; Read/Write DMA Rq Mask Register
;  DMA MaŒtre adresses de port utiles
DMA_M_StatCmd		equ 0xD0	; Read Status/Write Command
DMA_M_RCmdWbm		equ 0xD4	; Read Command/Write Single bit mask
DMA_M_Mode		equ 0xD6	; Read/Write Mode register
DMA_M_Clear		equ 0xDA	; Write causes MASTER Clear (Read from Temp Reg)
DMA_M_MskBts		equ 0xDE	; Read/Write DMA Rq Mask Register
; DMA registre de page utile
DMAPage2		equ 0x82

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	Procedure _ASM_Initialise_DMA
global _ASM_Initialise_DMA
_ASM_Initialise_DMA:
  mov	al, 4	; D‚sactivation du contr“leur DMA (bit 2)
  out	DMA_E_StatCmd, al	; Contr“leur 1 d‚sactiv‚
  out	DMA_M_StatCmd, al	; Contr“leur 2 d‚sactiv‚
  xor	al, al	; Valeur sans importance pour le RAZ mat‚riel d'un contr“leur
  out	DMA_E_Clear, al	; RAZ du contr“leur 1
  out	DMA_M_Clear, al	; RAZ du contr“leur 2
  xor	al, al	; Reconfiguration et r‚activation d'un contr“leur
  out	DMA_E_StatCmd, al	; Reconfiguration du contr“leur 1
  out	DMA_M_StatCmd, al	; Reconfiguration du contr“leur 2
  mov	al, 0xC0	; Canal 0 DMA maŒtre (DREQ 4) (en Mode Cascade)
  out	DMA_M_Mode, al	; Envoyer
  mov	al, 0x42	; Canal 2 DMA esclave (DREQ 2) pour la disquette
  out	DMA_E_Mode, al	; Envoyer
  mov	al, 0x0B	; Autoriser le canal 2 de la DMA esclave seulement
  out	DMA_E_MskBts, al	; Envoyer au registre de masque
  mov	al, 0x0E	; Autoriser le canal 0 de la DMA maŒtre la cascade seulement
  out	DMA_M_MskBts, al	; Envoyer
  ret		; Ret near
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	Function _ASM_PrepareFloppyDMA (Taille, Direction: S4): Erreur
global _ASM_PrepareFloppyDMA
_ASM_PrepareFloppyDMA:
  push	ebx		; Garer ebx
  mov	ebx, [esp+8]		; ebx = Direction
  cmp	bl, 0		; TypeTransfert = V‚rification (0)
  je	ConfigCanal  		; Oui
  cmp	bl, 1		; Ecriture en m‚moire (1)
  je	DMAWriteRAM		; Oui
  mov	bl, 8		; Lecture de la RAM (2) bit 3 ^ 1
  jmp	ConfigCanal
DMAWriteRAM:
  mov	bl, 4		; Mode "Ecriture" bit 2 ^ 1
ConfigCanal:
  or	bl, 0x42		; Transfert unique, canal 2
  pushf			; 4 octets d'‚tat sur la pile
  cli			; Plus d'interruption
  mov	al, 6		; Pour masquer le canal 2
  out	0x0A, al		; Canal 2 de DMA esclave inactif
  mov	al, bl		; al:= bl (Mode)
  out	0x0B, al		; Envoyer le Mode
  out	0x0C, al		; FlipFlop mis ^ 0
  xor	al, al		; Adresse de transfert octet bas = 0x00
  out	0x04, al		; Octet bas de l'adresse envoy‚ (puis le flip-flop bascule)
  mov	al, 0x0E		; Octet haut 0x0E
  out	0x04, al		; Octet bas de l'adresse envoy‚
  xor	al, al		; Page 0
  out	0x81, al		; Envoyer le num‚ro de la page de 64Ko
  out	0x0C, al		; FlipFlop mis ^ 0
  mov	eax, [esp+16]		; Taille dans eax
  dec	eax
  out	0x05, al		; Octet bas de la taille du transfert envoy‚ (puis le flip-flop bascule)
  shr	eax, 8		; Octet haut de taille mis en bas
  out	0x05, al		; Octet haut de la taille du transfert envoy‚
  mov	al, 2		; Pour r‚activer le canal 2
  out	0x0A, al		; Canal 2 actif
  xor	eax, eax		; Pas de problŠme
  popf			; Restaurer l'‚tat processeur
  pop	ebx		; Restaurer ebx
  ret 8			; Ret near avec d‚sallocation de 8 octets
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	SERVICES D'INFORMATION PROCESSEUR
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
CUC	dd	0
FrequenceUC	dd	1;
global _ASM_DetermineFrequenceUC
_ASM_DetermineFrequenceUC:
	push eax
	push ebx
	push edx
;	cli
AttendreUIPZero_1:			; Attente de l'UIP a zero
	mov eax, 0x0A		; Cellule RegA
	out 0x70, al		; Envoyer le num‚ro de cellule
	in al, 0x71		; Lire la cellule RegA
	and al, 0x80		; Bit UIP seul
	jnz AttendreUIPZero_1	; S'il est ^ 1 attendre son retour ^ 0
AttendreUIPUn_1:	; Attente de l'UIP ^ un (d‚marrage)
	mov eax, 0x0A		; Cellule RegA
	out 0x70, al		; Envoyer le num‚ro de cellule
	in al, 0x71		; Lire la cellule RegA
	and al, 0x80		; Bit UIP seul
	jz AttendreUIPUn_1		; Tant qu'il est ^ 0 attendre son passage ^ 1
	; Compteur de l'UC m‚moris‚
	rdtsc		; RDTSC
	mov [CUC], eax		; M‚moriser le bas du compteur UC
AttendreUIPZero_2:	; Attente de l'UIP ^ z‚ro (retour)
	mov eax, 0x0A		; Cellule RegA
	out 0x70, al		; Envoyer le num‚ro de cellule
	in al, 0x71		; Lire la cellule RegA
	and al, 0x80		; Bit UIP seul
	jnz AttendreUIPZero_2	; Tant qu'il est ^ 1 attendre son retour ^ 0
AttendreUIPUn_2:	; Attente de l'UIP ^ un (fin de comptage)
	mov eax, 0x0A		; Cellule RegA
	out 0x70, al		; Envoyer le num‚ro de cellule
	in al, 0x71		; Lire la cellule RegA
	and al, 0x80		; Bit UIP seul
	jz AttendreUIPUn_2		; Tant qu'il est ^ 0 attendre son passage ^ 1
	; Compteur de l'UC m‚moris‚
	rdtsc		; RDTSC
	sub eax, CUC		; Faire la difference de compteur UC
	mov [FrequenceUC], eax	; Memoriser la frequence en Hz
;	sti
	pop edx
	pop ebx
	pop eax
	ret
