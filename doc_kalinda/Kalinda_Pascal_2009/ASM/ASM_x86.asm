SECTION .text
; A utiliser pour tests Zventuels
;  db	0x68, 0x90, 0x01, 0x00, 0x00
;  call	SysBeep

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	SERVICES MEMOIRE
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Function _ASM_GetRAMBase: S4
global _ASM_GetRAMBase
_ASM_GetRAMBase:
  mov	eax, 0x00200000		; DZbut du second Mo de RAM, au dessus de la mZmoire de mode rZel
  ret			; Ret near
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 2)	Function _ASM_GetRAMEnd: S4
global _ASM_GetRAMEnd
_ASM_GetRAMEnd:
  mov	eax, 0x00400000		; DZbut du second Mo de RAM, au dessus de la mZmoire de mode rZel
  ret			; ret near
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Function _ASM_GetSP: S4			
global _ASM_GetSP
_ASM_GetSP:
  mov	eax, esp		; Rendre esp dans eax
  sub	eax, 4		; Moins la taille de l'adresse de retour
  ret			; Ret near

Saved_RetAdr:	dd	0
Saved_Efl:	dd	0
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_SetSP (SP: Adr);			
global _ASM_SetSP
_ASM_SetSP:
  pushf			; Empiler l'etat machine
  cli			; Couper les interruptions
  mov	eax, [esp]		; Etat machine dans eax
  mov	[Saved_Efl], eax		; Etat machine sauv dans la globale
  mov	eax, [esp+4]		; Adresse de retour de _ASM_SetSP dans eax
  mov	[Saved_RetAdr], eax		; Puis dans la globale
  mov	esp, [esp+8]		; METTRE LE NOUVEL ESP
  sub	esp, 8		; L'abaisser de deux longs
  mov	eax, [Saved_Efl]		; Ramener l'etat machine de sa globale
  mov	[esp], eax		; Replacer l'etat machine
  mov	eax, [Saved_RetAdr]		; Ramener l'adresse de retour de sa globale
  mov	[esp+4], eax		; Replacer l'adresse de retour
  popf			; reprendre l'etat machine
  ret			; Ret near
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	SERVICES VECTEURS D'INTERRUPTION
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_Init_IT;			
global _ASM_Init_IT
_ASM_Init_IT:
  push	eax
  mov	al, 0x11	; Valeur de l'ICW1 : Attaque, Cascade, ICW4
  out	0x20, al	; Envoyer au PIC ma"tre
  out	0xA0, al	; Envoyer au PIC esclave
  mov	al, 0x20	; ICW2 du PIC ma"tre : IR_M0..M7 en int x20..x27
  out	0x21, al
  mov	al, 0x28	; ICW2 du PIC esclave : IR_E0..E7 en int x28..x2F
  out	0xA1, al
  mov	al, 4	; ICW3 pour PIC ma"tre : IR2 pour l'esclave
  out	0x21, al
  mov	al, 2	; ICW3 pour PIC esclave : cascade sur IR2 du ma"tre
  out	0xA1, al
  mov	al, 1	; ICW4 : PICs ssociZs ^ un proceseur Intel
  out	0x21, al
  out	0xA1, al
  mov	al, 0xAA	; Autoriser Timer (bit 0), Cascade (bit 2), COM1 (bit(4), Floppy (bit 6)
  out	0x21, al	; Envoyer au PIC maitre
  mov	al, 0xFF	; Toute IT interdite pour l'esclave
  out	0xA1, al	; Envoyer au PIC esclave
  
;  in	al, 0x60
;  mov	al, 0x64	; PS2 ok
;  out	0xA0, al	; Envoyer au PIC esclave
  
  pop	eax
  ret
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_SetIntVector (nInterrupt: S4; Vector: Adr);			
global _ASM_SetIntVector
_ASM_SetIntVector:
  push	eax		; Sauver eax
  push	ebx		; Sauver ebx
  push	ecx		; Sauver ecx
  push	edx		; Sauver edx
  xor	ebx, ebx		; Nettoyer ebx
  mov	bl, byte [esp+24]		; bl contient nInterrupt
  mov	cl, bl		; Conserver le nInterrupt dans cl
  shl	ebx, 3		; ebx devient le dZcalage ^ l'interrupt gate
  mov	eax, 0x1058		; Base de la tables des interrupt gates (voir Tertiary_Boot_)
  add	eax, ebx		; eax contient l'adresse de l'interrupt gate
  mov	ebx, dword [esp+20]	; ebx contient maintenant le vecteur
  pushf			; Sauver l'Ztat machine
  cli			; Plus d'interruptions
  mov	word [eax], bx		; Offset 0..15 du vecteur dans le mot 0 de l'interrupt gate
  shr	ebx, 16		; Mettre le mot haut de ebx dans bx 
  mov	word [eax+6], bx		; Offset 16..31 du vecteur dans le mot 3 de l'interrupt gate
  popf			; Restaurer l'Ztat machine (les interruptions si elles Ztaient autorisZes)
  pop	edx		; Restaurer edx
  pop	ecx		; Restaurer ecx
  pop	ebx		; Restaurer ebx
  pop	eax		; Restaurer eax
  ret 8			; Ret near avec dZsallocation de 8 octets
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_SauveEtatEtDisableInterrupts			
global _ASM_SauveEtatEtDisableInterrupts
_ASM_SauveEtatEtDisableInterrupts:
  pop	eax		; Adresse de retour
  pushf			; Empiler l'Ztat machine
  cli			; Plus d'interruptions
  jmp	eax		; Retourner
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_RestaureEtat			
global _ASM_RestaureEtat
_ASM_RestaureEtat:
  pop	eax		; Adresse de retour
  popf			; DZpiler l'Ztat machine dans EFlags
  jmp	eax		; Retourner
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_DisableInterrupts			
global _ASM_DisableInterrupts
_ASM_DisableInterrupts:
  cli			; cli
  ret			; Ret near
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_EnableInterrupts			
global _ASM_EnableInterrupts
_ASM_EnableInterrupts:
  sti			; sti
  ret			; Ret near

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	SERVICES POINTEUR
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_InitPointer			
global _ASM_InitPointer
_ASM_InitPointer:
  push	eax
  push	edx
  mov	dx, 0x3F8+3		; Adresse du Line Ctrl Register de COM 1
  mov	al, 0x80		; Mettre le bit d'acc_s au diviseur
  out dx, al			; out dx, al : Ouvrir l'acc_s aux registres du diviseur
  mov	dx, 0x3F8		; Adresse de l'octet bas du diviseur
  mov	al, 96		; 115200 / 1200 bauds
  out dx, al			; out dx, al : Envoyer l'octet
  mov	dx, 0x3F9		; Adresse de l'octet haut du diviseur
  xor	al, al		; octet haut nul
  out	dx, al		; out dx, al : Envoyer l'octet
  mov	dx, 0x3F8+3		; Adresse du Line Ctrl Register de COM 1
  mov	al, 2		; 7 bits 1 stop, sans paritZ
  out	dx, al		; out dx, al : Configurer le LCR
  mov	dx, 0x3F8+4		; Adresse du Modem Ctrl Register de COM 1
  mov	al, 9		; DTR et OUT2
  out	dx, al		; out dx, al : DTR actif RTS Non actif
  mov	eax, 4000000 ; 2000000
Attente:
  dec	eax
  jnz	Attente
  mov	al, 11		; DTR et OUT2 et RTS
  out	dx, al		; out dx, al : DTR actif RTS actif

  mov	dx, 0x3F8+1		; Adresse du IER de COM1
  mov	al, 0x05		; interruptions rZception sZrie autorisZe et LineStatusChange
  out	dx, al		; out dx, al : modifier le IER
  pop	edx
  pop	eax
  ret

global SerACar
SerACar:	db	0
extern _Serial_0_IT
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_Launch_Serial_0_IT			
global _ASM_Launch_Serial_0_IT
_ASM_Launch_Serial_0_IT:
  pusha
.TraiteIT:
  mov	dx, 0x3F8+2		; Adresse du port Interrupt Identification Register
  in	al, dx		; Lire l'origine de l'interruption
  cmp	al, 0		; ModemStatusIT ?
  je	.ModemStatusChangeIT	; IIR = 0 (ModemStatusIT)
  cmp	al, 2		; Octet parti ?
  je	.TraiteIT		; IIR = 2 (Octet parti, inutile ici)
  cmp	al, 4		; Octet arrivZ ?
  je	.OctetArriveIT		; IIR = 4 (Octet arrive)
  cmp	al, 6		; IIR = 6 ? (ReceiverStatusIT)
  jne	.Fin		; Terminer si plus d'interruption
.LineStatusChangeIT:		; ReceiverStatusIT ou NoIntIT
  mov	dx, 0x3F8+5		; Adresse du Line Status Register
  in	al, dx
  jmp	.TraiteIT		; Terminer
.ModemStatusChangeIT:
  mov	dx, 0x3F8+6		; Adresse du Modem Status Register
  in	al, dx		; Le lire pour annuler les erreurs
  mov	dx, 0x3F9
  in	al, dx
  and	al, 0xFB
  out dx, al			; out dx, al
  jmp	.TraiteIT		; Terminer
.OctetArriveIT:
  mov	dx, 0x3F8		; Adresse du registre Data
  in	al, dx		; Prendre le caract_re arrivZ
  mov	[SerACar], al		; Stocker le caract_re dans SerACar
  mov	dx, 0x3F9
  in	al, dx
  and	al, 0xFE
  out	dx, al
  call	_Serial_0_IT		; Appel de la procZdure Pascal
  jmp	.TraiteIT
.Fin:
  mov	dx, 0x3F9
  mov	al, 5
  out	dx, al
  mov	al, 0x20		; Valeur pour End Of Interrupt sur le Programmable Interrupt Controller
  out	0x20, al		; Envoyer le EOI au PIC pour le libZrer
  popa
  iret			; iret retour de l'interruption

extern _Floppy_IT
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure ASM_Launch_Floppy_IT			
global _ASM_Launch_Floppy_IT
_ASM_Launch_Floppy_IT:
  pusha
  call	_Floppy_IT		; Appel de la procZdure Pascal
  mov	al, 0x20		; Valeur pour End Of Interrupt sur le Programmable Interrupt Controller
  out	0x20, al		; Envoyer le EOI au PIC pour le libZrer
  popa
  iret			; iret retour de l'interruption

extern _Serial_1_IT
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_Launch_Serial_1_IT			
global _ASM_Launch_Serial_1_IT
_ASM_Launch_Serial_1_IT:
  pusha
  call	_Serial_1_IT		; Appel de la procZdure Pascal
  mov	al, 0x20		; Valeur pour End Of Interrupt sur le Programmable Interrupt Controller
  out	0x20, al		; Envoyer le EOI au PIC pour le libZrer
  popa
  iret			; iret retour de l'interruption

extern _Timer_IT
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_Launch_Timer_IT			
global _ASM_Launch_Timer_IT
_ASM_Launch_Timer_IT:
  pusha
  call	_Timer_IT		; Appel de la procZdure Pascal
  mov	al, 0x20		; Valeur pour End Of Interrupt sur le Programmable Interrupt Controller
  out	0x20, al		; Envoyer le EOI au PIC pour le libZrer
  popa
  iret			; iret retour de l'interruption

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	SERVICES TEMPORELS
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	Procedure _ASM_InitTimer;
global _ASM_InitTimer
_ASM_InitTimer:
  push	eax
  mov	al, 0x9C	; Octet bas de x2E9C = 11932 diviseur pour 1,193182 MHz					; Makes the timer Tick (lo)
  out	0x40, al	; Sortir l'octet bas
  mov	al,0x2E	; Octet haut pour obtenir 100 Hz de frZquence Timer (pour les Ticks)					; clock divisior to (hi byte)
  out	0x40, al	; Sortir l'octet haut
  pop	eax
  ret		; Retourner
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	Procedure _ASM_LireDateHeure (Var DH: DateHeure);
global _ASM_LireDateHeure
_ASM_LireDateHeure:
  push	eax
  push	ebx
  push	ecx
  mov	ebx, [esp+16]	; Adresse du rZsultat ^ renvoyer
AttendreMAJ:
  mov	al, 0x0A	; NumZro du registre d'Ztat A
  out	0x70, al	; Envoyer le numZro
  in	al, 0x71	; Lire l'Ztat
  and	al, 0x80
  jnz	AttendreMAJ	; Attendre la fin de la mise ^ jour de l'heure

  mov	al, 0x32	; NumZro du registre de si_cle
  out	0x70, al	; Envoyer le numZro
  in	al, 0x71	; Lire les deux premiers chiffres BCD du si_cle
  mov	cl, al	; Mettre dans cl
  shl	ecx, 8	; DZcaler ecx vers le haut

  mov	al, 8	; NumZro du registre de mois
  out	0x70,al	; Envoyer le numZro
  in	al, 0x71	; Lire les deux chiffres BCD du mois
  mov	cl, al	; Mettre dans cl
  shl	ecx, 8	; DZcaler ecx vers le haut

  mov	al, 7	; NumZro du registre de jour du mois
  out	0x70, al	; Envoyer le numZro
  in	al, 0x71	; Lire les deux chiffres BCD du jour du mois
  mov	cl, al	; Mettre dans cl
  shl	ecx, 8	; DZcaler ecx vers le haut

  mov	al, 6	; NumZro du registre du jour de la semaine
  out	0x70, al	; Envoyer le numZro
  in	al, 0x71	; Lire les deux chiffres BCD du jour de la semaine
  mov	cl, al	; Mettre dans cl

  mov	[ebx], ecx	; Sauver la premi_re partie de la date-heure

  mov	al, 0	; Seconde
  out	0x70, al	; Envoyer le numZro
  in	al, 0x71	; Lire les deux chiffres BCD des secondes
  mov	cl, al	; Mettre dans cl
  shl	ecx, 8	; DZcaler ecx vers le haut

  mov	al, 2	; Minute
  out	0x70, al	; Envoyer le numZro
  in	al, 0x71	; Lire les deux chiffres BCD des minutes
  mov	cl, al	; Mettre dans cl
  shl	ecx, 8	; DZcaler ecx vers le haut

  mov	al, 4	; Heure
  out	0x70, al	; Envoyer le numZro
  in	al, 0x71	; Lire les deux chiffres BCD de l'heure
  mov	cl, al	; Mettre dans cl
  shl	ecx, 8	; DZcaler ecx vers le haut

  mov	al, 9	; NumZro du registre d'annZe
  out	0x70, al	; Envoyer le numZro
  in	al, 0x71	; Lire les deux chiffres BCD d'annZe
  mov	cl, al	; Mettre dans cl

  mov	[ebx+4], ecx	; Sauver la seconde partie de la date-heure

  pop	ecx
  pop	ebx
  pop	eax
  ret 4		; ret 4 near retourner avec dZsallocation du param_tre
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	Procedure _ASM_EcrireDateHeure (DH: DateHeure);
global _ASM_EcrireDateHeure
_ASM_EcrireDateHeure:
  push	eax
  push	ebx
  push	ecx
  mov	al, 0x0B	; NumZro du registre d'Ztat B
  out	0x70, al	; Envoyer le numZro
  in	al, 0x71	; Lire le registre d'Ztat
  or	al, 0x80	; DZsactiver la progression de l'horloge
  out	0x71, al	; Ecrire le registre d'Ztat
  mov	ebx, [esp+16]	; Adresse de la Date-Heure
  mov	ecx, [ebx]	; Premi_re partie (Mardi-3-Janvier-19..)

  mov	al, 6	; NumZro du registre du jour de la semaine
  out	0x70, al	; Envoyer le numZro
  mov	al, cl	; Mettre le jour de la semaine dans al
  out	0x71, al	; Ecrire les deux premiers chiffres BCD du jour de la semaine
  shr	ecx, 8	; DZcaler ecx  

  mov	al, 7	; NumZro du registre de jour du mois
  out	0x70, al	; Envoyer le numZro
  mov	al, cl	; Mettre le jour du mois dans al
  out	0x71, al	; Ecrire les deux premiers chiffres BCD du jour du mois
  shr	ecx, 8	; DZcaler ecx  

  mov	al, 8	; NumZro du registre de mois
  out	0x70,al	; Envoyer le numZro
  mov	al, cl	; Mettre le mois dans al
  out	0x71, al	; Ecrire les deux premiers chiffres BCD du mois
  shr	ecx, 8	; DZcaler ecx  

  mov	al, 0x32	; NumZro du registre de si_cle
  out	0x70, al	; Envoyer le numZro
  mov	al, cl	; Mettre le si_cle dans al
  out	0x71, al	; Ecrire les deux premiers chiffres BCD du si_cle

  mov	ecx, [ebx+4]	; Seconde partie (97-17:30:25)

  mov	al, 9	; NumZro du registre d'annZe
  out	0x70, al	; Envoyer le numZro
  mov	al, cl	; Mettre l'annZe dans al
  out	0x71, al	; Ecrire les deux chiffres BCD de l'annZe
  shr	ecx, 8	; DZcaler ecx  

  mov	al, 4	; Heure
  out	0x70, al	; Envoyer le numZro
  mov	al, cl	; Mettre l'heure dans al
  out	0x71, al	; Ecrire les deux chiffres BCD de l'heure
  shr	ecx, 8	; DZcaler ecx  

  mov	al, 2	; Minute
  out	0x70, al	; Envoyer le numZro
  mov	al, cl	; Mettre la minute dans al
  out	0x71, al	; Ecrire les deux chiffres BCD de la minute
  shr	ecx, 8	; DZcaler ecx  

  mov	al, 0	; Seconde
  out	0x70, al	; Envoyer le numZro
  mov	al, cl	; Mettre la seconde dans al
  out	0x71, al	; Ecrire les deux chiffres BCD de la seconde

  mov	al, 0x0B	; NumZro du registre d'Ztat B
  out	0x70, al	; Envoyer le numZro
  in	al, 0x71	; Lire le registre d'Ztat
  and	al, 0x7F	; RZactiver la progression de l'horloge
  out	0x71, al	; Ecrire le registre d'Ztat
  	
  pop	ecx
  pop	ebx
  pop	eax
  ret 4		; ret 4 near retourner avec dZsallocation du param_tre
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 11)	Procedure _ASM_Delai (Duree_mSec: S4);
global _ASM_Delai
_ASM_Delai:
  push	eax
  push	ecx
  mov	ecx, [esp+12]	; Nombre de millisecondes
  cmp	ecx, 0	; Attente nulle ?
  je	.Fin	; Terminer
  imul	ecx, 67	; 1 basculement de refresh prend 15 æsec (66,66 par mSec)
.Attendre:
  in	al, 0x61	; Port Ztat syst_me
  and	al, 0x10	; Bit "refresh"
  cmp	ah, al	; BasculZ ?
  je	.Attendre	; Non, attendre
  mov	ah, al	; Oui, prendre le nouvel Ztat
  dec	ecx	; DZcompter le nombre de basculements
  jnz	.Attendre	; Si non nul attendre
.Fin:
  pop	ecx
  pop	eax
  ret 4		; ret 4 near retourner avec dZsallocation du param_tre
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	SERVICES HAUT-PARLEUR
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 11)	Procedure _ASM_Bip (Frequence, Duree_mSec: S4);
global _ASM_Bip
_ASM_Bip:
  push	eax
  push	ebx
  push	edx
  mov	al,  182	; 10110110 : Timer 2, LSB, MSB, Binary
  out	0x43, al
  xor	edx, edx
  mov	eax, 1193182	; FrZquence d'horloge du temporisateur = 1.193182Mhz
  mov	ebx, [esp+20]	; FrZquence acoustique
  div	ebx	; Diviser eax par par la frZquence dans ebx
  out	0x42, al	; Facteur de division octet bas
  mov	al, ah
  out	0x42, al	; Facteur de division octet haut
  in	al, 0x61	; Lire le registre contenant les bits de contr(tm)le du HP
  or	al, 0x03	; 00000011 = HP en route
  out	0x61, al	; Alimenter le HP
  mov	eax, [esp+16]	; DurZe en mSec
  push	eax	; Empiler
  call	_ASM_Delai	; Attendre le temps requis
  in	al, 0x61	; Lire le registre contenant les bits de contr(tm)le du HP
  and	al, 0xFC	; 11111100 = HP Zteint
  out	0x61, al	; Couper le HP
  pop	edx
  pop	ebx
  pop	eax
  ret 8		; ret 8 near retourner avec dZsallocation des param_tres
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	REDEMARRAGE OU ARRET DEFINITIF DU SYSTEME
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

extern _Boot
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_Restart			
global _ASM_Restart
_ASM_Restart:
  jmp	_Boot		; Sauter au point d'entrZe du boot
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_Stop			
global _ASM_Stop
_ASM_Stop:
  cli			; PLus d'interruptions
  hlt			; Arr_t
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	LECTURE ET ECRITURE NORMALISEES EN O+ST_te POUR LE SYSTEME DE FICHIERS
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_LE_KS4			
global _ASM_LE_KS4
_ASM_LE_KS4:
  mov	eax, [esp+8]		; Constante entrZe
  bswap	eax		; swap eax Mettre en Little Endian
  mov	ecx, [esp+4]		; Adresse de retour
  mov	[ecx], eax		; Valeur retournZe
  ret 8			; ret 8 near retourner avec dZsallocation des param_tres
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_LE_KS2			
global _ASM_LE_KS2 
_ASM_LE_KS2:
  mov	eax, [esp+8]		; Constante entrZe
  bswap	eax		; swap eax Mettre en Little Endian
  shr	eax, 0x10		; Remettre en bas les deux octets partis en haut
  mov	ecx, [esp+4]		; Adresse de retour
  mov	word [ecx], ax		; Valeur retournZe
  ret 8			; ret 8 near retourner avec dZsallocation du param_tre
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_LES4			
global _ASM_LES4
_ASM_LES4:
  mov	eax, [esp+8]		; Adresse d'entrZe
  mov	eax, [eax]		; Valeur entrZe
  bswap	eax		; swap eax Mettre en Little Endian
  mov	ecx, [esp+4]		; Adresse de retour
  mov	[ecx], eax		; Valeur retournZe
  ret 8			; ret 8 near retourner avec dZsallocation des param_tres
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_LES2			
global _ASM_LES2
_ASM_LES2:
  mov	eax, [esp+8]		; Adresse d'entrZe
  mov	ax, word [eax]		; Valeur entrZe
  bswap	eax		; swap eax Mettre en Little Endian
  shr	eax, 0x10		; Remettre en bas les deux octets partis en haut
  mov	ecx, [esp+4]		; Adresse de retour
  mov	word [ecx], ax		; Valeur retournZe
  ret 8			; ret 8 near retourner avec dZsallocation des param_tres
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
