SECTION .text
;	FICHIER RESSOURCE EN ROM
global _ROM_ResourceFile
_ROM_ResourceFile:		; Ceci est un bloc de donnZes
; Ent_te du fichier ressource
  dd	16	; DZcalage d'ici aux data ressources
  dd	16+70	; DZcalage du dZbut ^ la cartographie des ressources
  dd	70	; Taille des donnZes ressources (compris les 4 octets de taille devant les data proprement dites)
  dd	72	; Taille de la cartographie
; Taille du premier bloc data (l'ent_te du pilote ".FLOPPY")
  dd	66	; Taille de la ressource qui suit

;	ENTETE DE LA RESSOURCE DE TYPE DRVR : ".FLOPPY"
; RZfZrences de saut pour le pilote ".FLOPPY"
extern _FloppyOpen
extern _FloppyPrime
extern _FloppyControl
extern _FloppyStatus
extern _FloppyClose

global _Floppy_DRVR_Header
_Floppy_DRVR_Header:		; Ceci est un bloc de donnZes contenu dans le fichier ressource "ROM"
  dw	0	; Espace du drvrQHdr :
  dd	0,0,0,0	; Soit 18 octets
  dw	0x004F	; b00000000_01001111 Read, Write, Control, Status
  dw	0x0000	; 0 Ticks, pas d'action pZriodique
  dw	0x0000	; Pas d'event mask
  dw	0x0000	; Pas de Menu
  dd	16384	; 16 Ko de pile
  	jmp _FloppyOpen	; +30 : Instruction de saut rel32 ^ la routine Open (5 octets)
  db	0x00	; Alignement ^ 6 octets
	jmp _FloppyPrime	; +36 : Instruction de saut rel32 ^ la routine Prime (5 octets)
  db	0x00	; Alignement ^ 6 octets
	jmp _FloppyControl	; +42 : Instruction de saut rel32 ^ la routine Control (5 octets)
  db	0x00	; Alignement ^ 6 octets
	jmp _FloppyStatus	; +48 : Instruction de saut rel32 ^ la routine Status (5 octets)
  db	0x00	; Alignement ^ 6 octets
	jmp _FloppyClose	; +54 : Instruction de saut rel32 ^ la routine Close (5 octets)
  db	0x00	; Alignement ^ 6 octets
  db	7	; Longueur du nom de driver
  db	'.','F','L','O','P','P','Y'
  
global _ROM_ResMap
_ROM_ResMap:		; Bloc de donnZes contenu dans le fichier ressource "ROM" et ent_te de la cartographie
; Resource Map Header
  dd	16,16+70,70,72,0	; Place du ResourceHeader et Hdl de cartographie suivante
  dw	-1	; Place du NumRef de fichier ressource
  dw	128	; Attributs du fichier (Lecture seule)
  dd	48	; DZcalage du ResMapHeader ^ la liste des refs
  dd	64	; DZcalage du ResMapHeader ^ la liste des noms
; Liste des types de ressources
  dd	1	; Nombre total de ressources
  db	'.','x','8','6'	; ResType pour les pilotes ^ code de processeur Intel x86
  dd	1	; Nombre de ressource de type .x86
  dd	12	; DZcalage du type ^ la liste des rZfZrences de ressources de ce type
; Liste des rZfZrences de ressources
  dw	4	; ID de la ressource (aussi le numZro du pZriphZrique dans la UnitTable)
  dw	64	; Attributs (Lecture en tas syst_me)
  dd	0	; DZcalage du dZbut de la liste des noms au nom de cette ressource
  dd	0	; DZcalage du dZbut des data ressources ^ la longueur de la prZsente ressource
  dd	0	; Place de la Hdl vers la ressource chargZe
; Liste des noms
  db	7,'.','F','L','O','P','P','Y'
  
global _ROM_ResMap_End
_ROM_ResMap_End:		; Bloc de donnZes contenu dans le fichier ressource "ROM" et ent_te de la cartographie
  dd	0,0
