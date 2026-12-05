SECTION .text

extern nInt
extern R_eip
extern EFlags
extern R_eax
extern R_ebx
extern R_ecx
extern R_edx
extern R_esi
extern R_edi
extern R_ebp
extern R_esp
extern R_dr0
extern R_dr1
extern R_dr2
extern R_dr3
extern R_dr4
extern R_dr5
extern R_dr6
extern R_dr7
extern R_cr0
extern R_cr1
extern R_cr2
extern R_cr3
extern R_es
extern R_cs
extern R_ss
extern R_ds
extern R_fs
extern R_gs

extern _HideCursor
extern _Entree_Debogueur
extern _ShowCursor
SECTION .bss
SauveEcran:	resd	9600		; Pour sauver l'Zcran application
SECTION .text
extern _SysBeep
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure ASM_EntreeDebug
global _ASM_EntreeDebug
_ASM_EntreeDebug:
  pop	dword [R_eip]		; Pointeur programme interrompu
  pop	dword [R_cs]		; Registre segment de code
  pop	dword [EFlags]		; Etat de la machine ^ l'interruption
  mov	dword [R_eax], eax	; Sauver tous les registres
  mov	dword [R_ebx], ebx
  mov	dword [R_ecx], ecx
  mov	dword [R_edx], edx
  mov	dword [R_esi], esi
  mov	dword [R_edi], edi
  mov	dword [R_ebp], ebp
  mov	dword [R_esp], esp

  mov	eax, DR0
  mov	dword [R_dr0], eax
  mov	eax, DR1
  mov	dword [R_dr1], eax
  mov	eax, DR2
  mov	dword [R_dr2], eax
  mov	eax, DR3
  mov	dword [R_dr3], eax
  mov	eax, DR4
  mov	dword [R_dr4], eax
  mov	eax, DR5
  mov	dword [R_dr5], eax
  mov	eax, DR6
  mov	dword [R_dr6], eax
  mov	eax, DR7
  mov	dword [R_dr7], eax
  mov	eax, 0x00000000		; Plus de point d'arr_t (Zviter que le dZbogueur se pi_ge lui m_me)
  mov	DR7, eax

  mov	eax, cr0
  mov	dword [R_cr0], eax
  mov	eax, cr1
  mov	dword [R_cr1], eax
  mov	eax, cr2
  mov	dword [R_cr2], eax
  mov	eax, cr3
  mov	dword [R_cr3], eax

  xor	eax, eax		; Nettoyer eax (les registres de segments sont en 16 bits)
  mov	ax, ES
  mov	dword [R_es], eax
;	Le CS est dZj^ pris ^ l'entrZ du dZbogueur
  mov	ax, SS
  mov	dword [R_ss], eax
  mov	ax, DS
  mov	dword [R_ds], eax
  mov	ax, FS
  mov	dword [R_fs], eax
  mov	ax, GS
  mov	dword [R_gs], eax

  call	_HideCursor

  mov	ecx, 9600		; 9600 fois 4 octets pour 640 480 en NB
  mov	eax, 0x000A0000		; Origine : VRAM
  lea	ebx, [SauveEcran]		; Destination : tampon SauveEcran
.RecopieSauve:
  mov	edx, dword [eax]
  mov	dword [ebx], edx
  add	eax, 4
  add	ebx, 4
  dec	ecx
  jnz	.RecopieSauve

  mov	dx, 0x3DA
AttenteRetrace:			; Attendre la rettrace verticale pour un affichage plus agrZable
  in	al, dx
  and	al, 0x08
  jz	AttenteRetrace
  call	_Entree_Debogueur		; Routine du dZbogueur

  mov	ecx, 9600		; 9600 fois 4 octets pour 640 480 en NB
  lea	eax, [SauveEcran]		; Origine : tampon SauveEcran
  mov	ebx, 0x000A0000		; Destination : VRAM
RecopieRestaure:
  mov	edx, dword [eax]
  mov	dword [ebx], edx
  add	eax, 4
  add	ebx, 4
  dec	ecx
  jnz	RecopieRestaure

  call	_ShowCursor
  mov	eax, dword [R_dr7]			; Remettre les Zventuels points d'arr_t
  mov	DR7, eax
  mov	eax, dword [R_eax]			; Restaurer tous les registres
  mov	ebx, dword [R_ebx]
  mov	ecx, dword [R_ecx]
  mov	edx, dword [R_edx]
  mov	esi, dword [R_esi]
  mov	edi, dword [R_edi]
  mov	ebp, dword [R_ebp]
  mov	esp, dword [R_esp]
  or	dword [EFlags], 0x00010000		; Mettre le Resume Flag pour passer un point d'arr_t Zventuel (sera Zteint ^ la reprise d'instruction)
  push	dword [EFlags]			; Etat de la machine ^ l'interruption
  push	dword [R_cs]			; Registre segment de code
  push	dword [R_eip]			; Pointeur programme interrompu
  iret				; iret retour de l'interruption
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 2)	_ZeroDivide_EXC
global _ZeroDivide_EXC
_ZeroDivide_EXC:
  mov	dword [nInt], 0
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 3)	_Debug_EXC
global _Debug_EXC
_Debug_EXC:
  mov	dword [nInt], 1
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 4)	_NMI_EXC
global _NMI_EXC
_NMI_EXC:
  mov	dword [nInt], 2
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 5)	_Break_EXC
global _Break_EXC
_Break_EXC:
  mov	dword [nInt], 3
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 6)	_Overflow_EXC
global _Overflow_EXC
_Overflow_EXC:
  mov	dword [nInt], 4
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	_Bounds_EXC
global _Bounds_EXC
_Bounds_EXC:
  mov	dword [nInt], 5
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	_Invalid_Code_EXC
global _Invalid_Code_EXC
_Invalid_Code_EXC:
  mov	dword [nInt], 6
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	_DeviceNotAvail_EXC
global _DeviceNotAvail_EXC
_DeviceNotAvail_EXC:
  mov	dword [nInt], 7
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	_Double_Fault_EXC
global _Double_Fault_EXC
_Double_Fault_EXC:
  mov	dword [nInt], 8
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	_Coprocessor_Overrun_EXC
global _Coprocessor_Overrun_EXC
_Coprocessor_Overrun_EXC:
  mov	dword [nInt], 9
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	_Invalid_TSS_EXC
global _Invalid_TSS_EXC
_Invalid_TSS_EXC:
  mov	dword [nInt], 10
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	_Segment_Absent_EXC
global _Segment_Absent_EXC
_Segment_Absent_EXC:
  mov	dword [nInt], 11
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	_Stack_Fault_EXC
global _Stack_Fault_EXC
_Stack_Fault_EXC:
  mov	dword [nInt], 12
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	_Protection_EXC
global _Protection_EXC
_Protection_EXC:
  mov	dword [nInt], 13
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	_Page_Fault_EXC
global _Page_Fault_EXC
_Page_Fault_EXC:
  mov	dword [nInt], 14
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	_Float_Error_EXC
global _Float_Error_EXC
_Float_Error_EXC:
  mov	dword [nInt], 16
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	_Alignment_Check_EXC
global _Alignment_Check_EXC
_Alignment_Check_EXC:
  mov	dword [nInt], 17
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	_Machine_Check_EXC
global _Machine_Check_EXC
_Machine_Check_EXC:
  mov	dword [nInt], 18
  jmp	_ASM_EntreeDebug  
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	Procedure _ASM_Debug_MettreArret(Adresse: Adr);
global _ASM_Debug_MettreArret
_ASM_Debug_MettreArret:
  push	eax
  or	dword [R_dr7], 0x00000002	; Point d'arr_t 0 global et local
  mov	eax,[esp+8]		; Adresse du point d'arr_t
  mov	DR0, eax
  pop	eax
  ret 4
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	Procedure _ASM_Debug_EnleveArret;
global _ASM_Debug_EnleveArret
_ASM_Debug_EnleveArret:
  and	dword [R_dr7], 0xFFFFFFFC	; Plus de point d'arr_t 0
  ret 
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	Procedure _ASM_Debug_MettrePointTest(Taille, Ecriture: S4; Adresse: Adr);
global _ASM_Debug_MettrePointTest
_ASM_Debug_MettrePointTest:
  push	eax
  mov	eax, 0x00300008		; Point de test octet sur DR1 global et lecture ou Zcriture
  cmp	dword [esp+12], 0	; Arr_t sur lecture et Zcriture ?
  je	TypeTestOk		; Oui, c'est bon
  mov	eax, 0x00100008		; Test sur Zcriture seulement
TypeTestOk:
  cmp	dword [esp+16], 1		; Taille de 1 octet ?
  je	TailleTestOk		; Oui c'est dZj^ bon (champ b18..b19 ^ 0)
  cmp	dword [esp+16], 2		; Taille de 2 octets ?
  jne	RegardeSi4		; Non alors regarder si c'est 4 octets
  or	eax, 0x00400000		; Ajouter le bit 22
  jmp	TailleTestOk		; Bon pour la taille
RegardeSi4:
  cmp	dword [esp+16], 4		; Taille de 4 octets ?
  jne	TailleTestOk		; C'est autre chose ce sera 1 octet !
  or	eax, 0x00C00000		; Ajouter les deux bits 22 et 23
TailleTestOk:
  or	dword [R_dr7], eax		; Point d'arr_t 1 global et local sur acc_s data
  mov	eax,[esp+8]		; Adresse du point d'arr_t
  mov	DR1, eax
  pop	eax
  ret 12
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	Procedure _ASM_Debug_EnlevePointTest;
global _ASM_Debug_EnlevePointTest
_ASM_Debug_EnlevePointTest:
  and	dword [R_dr7], 0xFFFFFFF3	; Plus de point d'arr_t 1
  ret
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	Procedure _ASM_Debug_MettrePasParPas;
global _ASM_Debug_MettrePasParPas
_ASM_Debug_MettrePasParPas:
  or	dword [EFlags], 0x00000100	; Mettre le Trap Flag ^ 1 dans le EFlags en retour de dZbogueur
  ret
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	Procedure _ASM_Debug_EnlevePasParPas;
global _ASM_Debug_EnlevePasParPas
_ASM_Debug_EnlevePasParPas:
  and	dword [EFlags], 0xFFFFFEFF	; Mettre le Trap Flag ^ 0 dans le EFlags en retour de dZbogueur
  ret
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	Procedure _ASM_Debug_Int3;
global _ASM_Debug_Int3
_ASM_Debug_Int3:
  int 3		; Interruption dZboguage
  ret		; Ret near
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
