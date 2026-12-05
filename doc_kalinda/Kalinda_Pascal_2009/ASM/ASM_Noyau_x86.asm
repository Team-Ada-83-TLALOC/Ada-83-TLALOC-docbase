SECTION .text
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	SERVICES DU NOYAU
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Function _ASM_Noyau_InitTaskState (aPile, aCode: Adr; aEP: aEtatProcessor);			
global _ASM_Noyau_InitTaskState
_ASM_Noyau_InitTaskState:
  push	eax	; Garer eax
  push	edi	; Garer edi
  mov	edi, [esp+12]	; aEP dans edi
  mov	eax, [esp+20]	; aPile dans eax
  mov	[edi], eax	; aPile reportZ
  add	edi, 4	; Monter edi
  mov	eax, [esp+16]	; aCode dans eax
  mov	[edi], eax	; aCode reportZ
  add	edi, 4	; Monter edi
  pushf		; Empiler le eFlags actuel
  mov	eax, [esp]	; eFlags dans eax
  mov	[edi], eax	; eFlags reportZ
  add	esp, 4	; Remonter esp
  pop	edi	; Restaurer edi
  pop	eax	; Restaurer eax
  ret	12	; ret 12 near retourner avec dZsallocation des param_tres
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 2)	Function _ASM_Noyau_SwitchToTask (aOldEP, aNewEP: aEtatProcessor);			
global _ASM_Noyau_SwitchToTask
_ASM_Noyau_SwitchToTask:
  pushf		; Garer l'Ztat d'entrZe
  push	edi	; Garer edi sur la pile
  mov	edi, [esp+16]	; Mettre aOldEP dans edi
  add	esp, 20	; Replacer esp ^ son Ztat avant empilement des param_tres et entrZe dans la routine
  mov	[edi], esp	; esp	stockZ
  sub	esp, 20	; remettre esp ^ sa valeur dans la routine
  add	edi, 4	; Monter edi
  push	eax	; Garer eax
  mov	eax, [esp+12]	; Ramener eip dans eax
  mov	[edi], eax	; eip	stockZ
  add	edi, 4	; Monter edi
  mov	eax, [esp+8]	; Ramener eFlags dans eax
  mov	[edi], eax	; eFlags	stockZ
  add	edi, 4	; Monter edi
  pop	eax	; Reprendre eax
  mov	[edi], eax	; eax	stockZ
  add	edi, 4	; Monter edi
  mov	[edi], ebx	; ebx	stockZ
  add	edi, 4	; Monter edi
  mov	[edi], ecx	; ecx	stockZ
  add	edi, 4	; Monter edi
  mov	[edi], edx	; edx	stockZ
  add	edi, 4	; Monter edi
  mov	[edi], ebp	; ebp	stockZ
  add	edi, 4	; Monter edi
  mov	[edi], esi	; esi	stockZ
  add	edi, 4	; Monter edi
  mov	eax, [esp]	; Ramener edi dans eax
  mov	[edi], eax	; edi	stockZ

  mov	edi, [esp+12]	; Mettre aNewEP dans edi
  mov	esp, [edi]	; esp	repris
  mov	eax, [edi+4]	; Ramener eip dans eax
  sub	esp, 4	; Descendre esp
  mov	[esp], eax	; eip	empilZ
  mov	eax, [edi+8]	; Ramener eFlags dans eax
  sub	esp, 4	; Descendre esp
  mov	[esp], eax	; eFlags	empilZ
  add	edi, 12	; Monter edi
  mov	eax, [edi]	; eax	repris
  add	edi, 4	; Monter edi
  mov	ebx, [edi]	; ebx	repris
  add	edi, 4	; Monter edi
  mov	ecx, [edi]	; ecx	repris
  add	edi, 4	; Monter edi
  mov	edx, [edi]	; edx	repris
  add	edi, 4	; Monter edi
  mov	ebp, [edi]	; ebp	repris
  add	edi, 4	; Monter edi
  mov	esi, [edi]	; esi	repris
  add	edi, 4	; Monter edi
  mov	edi, [edi]	; edi	repris
  popf		; eflags	repris
  ret		; ret = eip	repris
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 3)	Function _ASM_Noyau_ProcessorWait;			
global _ASM_Noyau_ProcessorWait
_ASM_Noyau_ProcessorWait:
  hlt			; Mise en Ztat d'attente d'interruption
  ret			; Ret near
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 3)	Function _ASM_SetSysTrap (aDispatch: Adr);			
global _ASM_SetSysTrap
_ASM_SetSysTrap:
  mov eax, [esp+4]		; Amener aDispatch dans eax
  mov dword [0], eax	; Le mettre ^ l'adresse 0
  ret 4		; ret 4 near retourner avec dZsallocation des param_tres
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

