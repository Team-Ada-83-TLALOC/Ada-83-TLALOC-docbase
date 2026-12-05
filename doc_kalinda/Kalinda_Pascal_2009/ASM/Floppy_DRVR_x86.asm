SECTION .text

DOR	equ	0x3F2
DATA	equ	0x3F5
; Main Status Register
MSR	equ	0x3F4

extern _ASM_Delai

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _OutFDC (Octet: S4)			
global _OutFDC
_OutFDC:
  push	ecx		; Garer ecx
  push	edx		; Garer edx
  mov	ecx, 100		; 100 essais d'envoi
.EssaiEnvoi:
  mov	dx, MSR		; Adresse du Main Status Register
  in	al, dx		; Lire l'Ztat du contr(tm)leur
  test	al, 0x80		; Test du bit RQM
  jz	.NouvelEssai		; Bit RQM ^ 0 : le contr(tm)leur n'est pas pr_t pour le transfert
  test	al, 0x40		; Test du bit DIO (Direction Input Output)
  jz	.SortirOctet		; DIO ^ 0, on peut envoyer un octet
  mov	dx, DATA		; Adresse du port DATA
  in	al, dx		; Lire l'octet prZsentZ
.NouvelEssai:
  push	1		; 1 msec
  call	_ASM_Delai		; Attendre un peu avant de relire le MSR
  dec	ecx		; Un essai ratZ
  jnz	.EssaiEnvoi		; RZessayer s'il reste des essais
  mov	eax, 1		; Echec, rendre un indicateur d'erreur
  jmp	.Fin

.SortirOctet:
  mov	eax, [esp+12]		; Prendre l'octet ^ envoyer
  mov	dx, DATA		; Adresse du port DATA
  out	dx, al		; Ecrire
  xor	eax, eax		; Pas d'erreur
.Fin:
  pop	edx
  pop	ecx
  ret 4			; ret 4 near retourner avec dZsallocation du param_tre

global DOR_Courant
DOR_Courant:	db	0	; Etat courant du registre DOR
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _MoteurDisquette (OnOff: S4)			
global _MoteurDisquette
_MoteurDisquette:
  and	byte [DOR_Courant], 0xFE		; Bit 0 de sZlection du lecteur mis ^ 0 (lecteur 0)
  cmp	dword [esp+4], 0		; Mettre ^ l'arr_t ?
  jnz	.MettreEnMarche		; Non mettre en marche
  and	byte [DOR_Courant], 0xEF		; Bit 4 (moteur lecteur 0) mis ^ 0 (Arr_t)
  jmp	.Envoyer_DOR
.MettreEnMarche:
  or	byte [DOR_Courant], 0x10		; Bit 4 (moteur lecteur 0) mis ^ 1 (Marche)
.Envoyer_DOR:
  push	edx		; Garer edx
  push	eax		;ÒGarer eax
  mov	dx, DOR		; Mettre le port DOR dans dx
  mov	al, byte [DOR_Courant]	; Prendre la valeur courante du DOR
  out	dx, al		; out dx, al (mal compilZ) Envoyer la valeur du DOR
  pop	eax		; Restaurer eax
  pop	edx		; Restaurer edx
  ret 4			; ret 4 near retourner avec dZsallocation des param_tres

