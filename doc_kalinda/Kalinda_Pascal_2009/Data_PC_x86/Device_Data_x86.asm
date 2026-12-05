SECTION .text
global FloppyDRVRStr
FloppyDRVRStr:
db 7, '.','F','L','O','P','P','Y'		; Chaine nom du pilote de disquette

global ZIPDRVRStr
ZIPDRVRStr:
db 4, '.','Z','I','P'		; Chaine nom du pilote de super disquette ZIP

global DRVR_Type
DRVR_Type:
db '.','x','8','6'			; Restype pour les pilotes dont le code est fait pour les processeurs Intel x86
