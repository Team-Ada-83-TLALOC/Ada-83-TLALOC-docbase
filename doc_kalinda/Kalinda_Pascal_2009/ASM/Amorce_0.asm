;--------------------------------------------------------------------------------------------------------------------------------------------------------------
;
;		amorce_0.asm	SECTEUR DE BOOT	Vincent MORIN	17 mai 2009
;
;	Assembleur : NASM	commande d'assemblage : nasm -f bin amorce_0.asm -o amorce_0.x
;
;     Ce logiciel a été développé (péniblement) pour charger Nb_Segments (voir variable ci dessous) de 64 Ko à partir d'une clé USB.
;     Le fichier binaire amorce_0.x doit être copié sur le premier secteur de la clé USB de démarrage (boot), par exemple par la commande
; dd if=amorce_0.x of=\\:\H: bs=512 count=1 (ou mutatis mutandis sur Linux, par exemple of=/dev/sda1). On peut aussi faire la copie par un logiciel
; à façon qui ne copie que les 440 octets et préserve l'éventuelle table des partitions.
;     Le code à charger doit être situé sur la clé USB à partir du bloc de LBA = 1 (second bloc) et ne peut dépasser la taille de 9 segments soit 576 Ko
; ou 1152 blocs de 512 octets.
;     Le code est chargé à l'adresse segmentée 0x1000:0x0000 où l'exécution est transférée.
;
;--------------------------------------------------------------------------------------------------------------------------------------------------------------

BITS	16			; Le BIOS fonctionne en mode réel 16 bits (une antiquité)
ORG	0x7C00			; Le code suivant est copié par le BIOS à l'adresse 0x0000:0x7C00

	jmp	0x0000:DEBUT		; cs := 0 ip := DEBUT, on règle le problème des BIOS qui arrivent avec cs:ip=0x07C0:0x0000
	
;############################################################################### VARIABLES
	; Variable au décalage de 5 octets à modifier en fonction de la taille du code chargé
	Nb_Segments	db 9		; Nombre de segments de 64 Ko à lire (ne peut excéder 9)

	No_Lecteur	dw 0x00		; Lecteur contenant le code
	
	No_Piste	dw 0x00		; (C) Piste (ou cylindre) du premier bloc de code
	No_Tete	db 0x00		; (H) Tete (head) lisant le premier bloc de code
	No_Secteur	db 0x02		; (S) Secteur de début du code chargé par segments
	Nb_Blocs	db 128		; Nombre de blocs lus au remplissage d'un segment mémoire

	bx_es	dw 0x0000, 0x1000		; Adresse initiale de chargement du code
	
	LBA	dd 1		; Adresse logique de bloc code (initialement le second bloc, LBA=1, CHS=0:0:2)

	Message_Debut	db 'Chargeur Papa 1, bonjour !',10,13,0	; Chaîne +CR+LF : message en cas d'arrêt sur erreur
	Echec_FormatCHS	db 'Param',138,'tres CHS : ',130,'chec',10,13,0	; Chaîne +CR+LF : message en cas d'échec de lecture du format
	FormatCHS_Ok	db 'Param',138,'tres CHS : OK',10,13,0	; Chaîne +CR+LF : message en cas de lecture de format ok
	Echec_Lecture	db 'Lecture : ',130,'chec',10,13,0	; Chaîne +CR+LF : message en cas d'échec de lecture des secteurs
	Lecture_Ok	db 'Lecture : OK',10,13,0	; Chaîne +CR+LF : message en cas de lecture des secteurs ok
	Message_Stop	db 'Bouclage stop',10,13,0	; Chaîne +CR+LF : message en cas d'arrêt sur erreur

;###############################################################################

times 8		db 0x90		; Pour que le désassembleur se rattrape après les données et alignement

DEBUT:	xor	ax, ax		; ax := 0 (segment actuel)
	mov	ds, ax		; ds := 0 (segment actuel)
	mov	ss, ax		; ss := 0 (idem)
	mov	sp, 0x7C00		; Pile au dessous du bloc

	mov	[No_Lecteur], dl		; Garer le no de lecteur
	
	call	Lire_FormatCHS		; Demander les nombres de pistes (cylindres), têtes, secteurs
	jc	Stopper		; Une erreur s'est produite
	
	mov	cl, [Nb_Segments]		; Nombre de segments à lire dans cl
Lire_Segment:	les	bx, [bx_es]		; Adresse de chargement du segment de code
	call	Lire_Secteurs		; Lire les secteurs du segment
	jc	Stopper		; Une erreur s'est produite
	dec	cl		; Un segment de moins
	jz	Poursuite		; Plus de segment à lire, poursuivre vers le saut au code
	
	add	[bx_es+2], word 0x1000	; Segment suivant de chargement
	
	xor	edx, edx		; Nettoyer dx (haut du dividende edx:eax pour DIV)
	mov	eax, [LBA]		; Ramener la LBA dans eax
	add	eax, 128		; Aller 128 bloc plus loin en LBA sur le lecteur
	mov	[LBA], eax		; Restocker pour plus tard
	movzx	ebx, word [Sec_par_Cyl]	; Mettre le Nb de secteurs par cylindre dans ebx
	div	ebx		; Diviser edx:eax par ebx
	mov	[No_Piste], ax		; Stocker le quotient (n° de piste ou de cylindre)
	mov	eax, edx		; Ramener le reste (edx) dans eax pour redivision
	xor	edx, edx		; Nettoyer edx (haut du dividende edx:eax pour DIV)
	movzx	ebx, byte [Nb_Secteurs]	; Mettre le Nb de secteurs dans ebx
	div	ebx		; Diviser edx:eax par ebx
	mov	[No_Tete], al		; Stocker le n° de tête
	inc	dl		; N° de secteur (les n° commencent à 1 pour les secteurs)
	mov	[No_Secteur], dl		; Stocker le n° de secteur

	jmp short	Lire_Segment		; Lire le segment suivant
	
Poursuite:	jmp	0x1000:0x0000		; SAUT AU CODE CHARGE

Stopper:	lea	si, [Message_Stop]		; Message d'arrêt
	call	Print
.Bloque:	jmp short	.Bloque
;-------------------------------------------------------------------------------
;	Procedure Lire_FormatCHS
;-------------------------------------------------------------------------------
Lire_FormatCHS:	mov	ah, 0x08		; Commande lecture du format
	mov	dl, byte [No_Lecteur]	; No du lecteur dont on veut le format
	int	0x13		; Appel du service BIOS
	pushf			; Garder le carry flag
	jnc	.stocker		; Pas de problème stocker les valeurs retournées
	lea	si, [Echec_FormatCHS]	; Problème : message échec
	jmp short	.sortie		; Sortir avec impression du message échec
.stocker:	inc	dh		; Ajouter 1 au plus grand n° de tête (les n° commencent à 0) pour avoir le Nb de têtes
	mov	[Nb_Tetes], dh
	mov	al, cl		; Bits 0..5 : plus grand n° de secteur
	and	al, 0x3F		; Les extraire
	mov	[Nb_Secteurs], al		; Plus grand n° de secteur égal au Nb de secteurs (n° commencent à 1)
	shr	cl, 6		; bits 8..9 piste mis en bas
	mov	[Nb_Pistes], ch		; Bits 0..7 du plus grand n° de piste (ou de cylindre)
	mov	[Nb_Pistes+1], cl		; Bits 8..9 du plus grand n° de piste
	inc	word [Nb_Pistes]		; Ajouter 1 au plus grand n° de piste (les n° commencent à 0) pour avoir le Nb de pistes
	movzx	ax, byte [Nb_Secteurs]	; N'excède pas 64
	movzx	bx, byte [Nb_Tetes]		; N'excède pas 256
	mul	bx
	mov	[Sec_par_Cyl], ax		; Stocker le nombre de secteurs par cylindre
	lea	si, [FormatCHS_Ok]		; Message ok
.sortie:	call	Print		; Imprimer le message
	popf			; Restaurer le carry flag
	ret			; Retour
;-------------------------------------------------------------------------------
;	Procedure Lire_Secteurs
;-------------------------------------------------------------------------------
Lire_Secteurs:	push	cx		; Garer cx qui est utilisé à l'extérieur  pour compter les segments !
	mov	ah, 0x02		; Commande lecture de secteurs
	mov	al, [Nb_Blocs]		; Nombe de blocs (reste à 128 : segment complet)
	mov	ch, [No_Piste]		; No de piste (ou de cylindre) début du transfert
	mov	cl, [No_Piste+1]		; Bits 8..9 (et supérieurs inutiles) amenés dans cl
	shl	cl, 6		; Amener les bits 8..9 qui sont en 0..1 en 6..7
	or	cl, [No_Secteur]		; adjoindre le No de secteur du début de transfert
	mov	dh, byte [No_Tete]		; No de tête pour le début du transfert
	mov	dl, byte [No_Lecteur]	; No du lecteur booté
	int	0x13		; Appel du service BIOS
	pushf			; Garer le carry flag
	jc	.echec		; Sauter si problème
	lea	si, [Lecture_Ok]		; Message ok
	jmp short	.sortie		; Aller à la sortie (impression du message et retour)
.echec:	lea	si, [Echec_Lecture]		; Message échec
.sortie:	call	Print		; Imprimer le message
	popf			; Restaurer le carry flag
	pop	cx		; Restaurer cx le compteur de segments
	ret			; Retour
;-------------------------------------------------------------------------------
;	Procedure print
;	Imprime une chaîne pointée par si et terminée par un "nul"
;-------------------------------------------------------------------------------
Print:	push	ax		; Garer ax que l'on utilise
	mov	ah, 0x0E		; Commande affichage
	cld			; Adresses montantes pour lodsb
.Imprime_Un_Car:	lodsb			; Charger le caractère et incrémenter si
	or	al, al		; Test du caractère nul
	jz short	.fini		; On a atteint le caractère nul de fin
	int	10h		; Appel BIOS video
	jmp short	.Imprime_Un_Car		; Caractère suivant
.fini:	pop ax			; restaurer ax
	ret			; Retour
;-------------------------------------------------------------------------------
;	( Je ne sais pas pourquoi l'inclusion de ces variables avec les autres au début plante la K7VM2 AmiBIOS !? )
	Nb_Pistes	dw 0x0000		; Nb de pistes du lecteur
	Nb_Tetes	db 0x00		; Nb de têtes du lecteur
	Nb_Secteurs	db 0x00		; Nb de secteurs du lecteur
	Sec_par_Cyl	dw 0x00		; Nb de secteurs par cylindre (Nb_Tetes * Nb_Secteurs)

times 510-($-$$)	db	0x90		; Terminer le bloc de boot en ajoutant des octets "nop"		
	dw	0xAA55		; Et la signature caractéristique du bloc de boot
