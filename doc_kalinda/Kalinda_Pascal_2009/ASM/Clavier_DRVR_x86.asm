SECTION .text
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
;	SERVICES CLAVIER
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||

DataPort	equ	0x60
CmdStatusPort	equ	0x64
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_Init_Clavier			
global _ASM_Init_Clavier
_ASM_Init_Clavier:
  cli
  push	eax		; Garer eax
  push	ecx		; Garer ecx
; L'interface clavier est dZj^ en marche avec le BIOS
  call	AttendreOctetParti 		; Attendre qu'un Zventuel octet prZcZdent soit parti
  mov	al, 0xF0		; Pour le jeu de codes clavier
  out	DataPort, al		; Envoyer au clavier
  call	AttendreOctetArrive		; Attendre la rZponse d'acquittement
  in	al, DataPort		; Prendre l'acquittement
  call	AttendreOctetParti 		; Attendre qu'un Zventuel octet prZcZdent soit parti
  mov	al, 3		; Jeu de codes 3
  out	DataPort, al		; Envoyer la commande
  call	AttendreOctetArrive		; Attendre la rZponse d'acquittement
  in	al, DataPort		; Prendre l'acquittement
  call	AttendreOctetParti 		; Attendre qu'un Zventuel octet prZcZdent soit parti
  mov	al, 0xFA		; Typematic Make Break
  out	DataPort, al		; Envoyer la commande
  call	AttendreOctetArrive		; Attendre la rZponse d'acquittement
  in	al, DataPort		; Prendre l'acquittement
; Activation du port auxilliaire (souris PS/2)
;  mov	al, 0xA8		; Commande "enable auxilliary interface"
;  out	CmdStatusPort, al		; Interface auxilliaire en route (pour souris PS/2)
;  call	AttendreOctetParti 		; Attendre que l'octet soit parti
; Activation de la souris PS/2 elle m_me
;  mov	al, 0xD4		; Commande "envoi ^ l'auxilliaire"
;  out	CmdStatusPort, al		; Envoyer ^ l'auxilliaire (souris PS/2)
;  call	AttendreOctetParti 		; Attendre que l'octet soit parti
;  mov	al, 0xF4		; Commande "enable keyboard" pour dZmarrer la souris
;  out	DataPort, al		; Envoyer la commande ^ la souris
;  call	AttendreOctetParti 		; Attendre que l'octet soit parti
; Configuration du registre commande pour les interruptions clavier et souris PS/2
  mov	al, 0x60		; Commande "envoi au 8042"
  out	CmdStatusPort, al		; Envoyer "envoi au 8042"
  call	AttendreOctetParti 		; Attendre que l'octet soit parti
  mov	al, 0x47		; Commande de configuration : bits 6(IBM translate XT) + (2)System + (1)aux obf int + (0)kbd obf int
  out	DataPort, al		; Envoyer la configuration
; Autoriser la prise en compte des interruptions clavier et souris PS/2 par le PIC
  in	al, 0x21		; Masque des interruptions sur le PIC maitre
  and	al, 0xFD		; Bit 1 mis ^ 0 (autorise l'IT clavier)
  out	0x21, al		; Renvoyer le masque d'IT modifiZ
;  in	al, 0xA1		; Masque des interruptions sur le PIC esclave
;  and	al, 0xEF		; Bit 4 ^ 0 pour autoriser l'IT souris PS/2
;  out	0xA1, al		; Envoyer

  pop	ecx		; Restaurer ecx
  pop	eax		; Restaurer eax
  sti
  ret			; Ret near
; Routines d'attente --------------------------------------
AttendreOctetParti:
  mov	ecx, 0x2FFFF		; 128K fois
Attente1:
  in	al, CmdStatusPort		; Octet d'Ztat 82042
  and	al, 2		; Bit registre dZpart non vide
  loopnz	Attente1		; Attendre qu'il se vide
  ret			; Ret near
AttendreOctetArrive:
  mov	ecx, 0x2FFFF		; 128K fois
Attente2:
  in	al, CmdStatusPort		; Octet d'Ztat 82042
  and	al, 1		; Bit registre arrivZe plein
  loopz	Attente2		; Attendre qu'il se remplisse
  ret			; Ret near
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
global ClavCode
ClavCode:	db	0
extern _Clavier_IT			; Routine de traitement du caract_re clavier
extern ForceDebug			; Octet indique si le dZbogueur vient d'_tre demandZ au clavier Maj-Escape
extern nInt			; Long, pour le numZro d'interruption -1 en cas d'appel manuel au dZbogueur
extern _ASM_EntreeDebug		; Voir Debug_ASM_.c (entrZe au dZbogueur)

;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Procedure _ASM_Launch_Clav_IT			
global _ASM_Launch_Clav_IT
_ASM_Launch_Clav_IT:
  pusha
  in	al, 0x60	  	; Lire l'octet clavier
  mov	[ClavCode], al		; Mettre dans ClavCode
  mov	al, 0x20		; Valeur pour End Of Interrupt sur le Programmable Interrupt Controller
  out	0x20, al		; Envoyer le EOI au PIC maitre pour le libZrer
  call	_Clavier_IT		; Traiter l'interruption
  popa
  cmp	byte [ForceDebug], 0	; Le clavier a pu indiquer un saut forcZ au dZbogueur
  jz	RetourNormal		; Non, rien de tel
  mov	dword [nInt], -1		; nInt pour passage manuel au dZbogueur
  jmp	_ASM_EntreeDebug		; Sauter au dZbogueur qui fera le iret lui m_me
RetourNormal:
  iret			; iret retour de l'interruption
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
PS2_IT	dd	0
PS2Car	db	0
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 7)	Procedure _ASM_Launch_PS2_IT			
global _ASM_Launch_PS2_IT
_ASM_Launch_PS2_IT:
  pusha
  in	al, 0x60	  	; Lire l'octet clavier
  mov	[PS2Car], al		; Mettre dans ClavCode
  mov	al, 0x20		; Valeur pour End Of Interrupt sur le Programmable Interrupt Controller
  out	0xA0, al		; Envoyer le EOI au PIC Esclave pour le libZrer
  out	0x20, al		; Envoyer le EOI au PIC Maitre pour le libZrer
  call	PS2_IT		; Traiter l'interruption
  popa
  iret			; iret retour de l'interruption
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
; 1)	Function _ASM_TesteFrappeClavier: S4;			
global _ASM_TesteFrappeClavier
_ASM_TesteFrappeClavier:		; UtilisZe par le dZbogueur
  xor	eax, eax		; Nettoyer le retour de fonction
  in	al, 0x64		; Octet d'Ztat 82042
  and	al, 1		; Bit registre arrivZe plein
  jz	.Fin
  in	al, 0x60	  	; Lire l'octet clavier rendu par la fonction
  cmp	al, 0		; Tester le ScanCode
  jg	.Fin		; Doit _tre positif (enfoncement de touche)
  xor	eax, eax		; Sinon rendre 0
.Fin:
  ret			; Ret near
;||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
