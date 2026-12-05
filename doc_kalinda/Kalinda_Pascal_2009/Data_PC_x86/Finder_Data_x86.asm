SECTION .text

global Text_ResType
Text_ResType:
	db	'T', 'E', 'X', 'T'
global Appl_OSType
Appl_OSType:
	db	'A', 'P', 'P', 'L'

global ProgsStr
ProgsStr:
	db	8, '"', 'B', 'u', 'r', 'e', 'a', 'u', '"'

global SystemStr
SystemStr:
db 1
db 0xA5

global SystemMenuStr
SystemMenuStr:
db  7
;  1   2   3   4   5   6   7   8   9  10  11  12  13  14  15  16  17  18  19  20  21  22  23  24  25
db 'D','e',' ','V','M','O','S'				; 7

global FileStr
FileStr:
db 7, 'F','i','c','h','i','e','r'

global FileMenuStr
FileMenuStr:
db  19+10+10+2+25+13+2+14+2+20+11
;  1   2   3   4   5   6   7   8   9  10  11  12  13  14  15  16  17  18  19  20  21  22  23  24  25	*/
db 'N','o','u','v','e','a','u',' ','D','o','s','s','i','e','r','/','N','(',';'		; 19	*/
db 'O','u','v','r','i','r','/','O','(',';'			; 10	*/
db 'F','e','r','m','e','r','/','W','(',';'			; 10	*/
db '#',';'					; 2	*/
db 'L','i','r','e',' ','l','e','s',' ','i','n','f','o','r','m','a','t','i','o','n','s','/','I','(',';'; 25*/
db 'D','u','p','l','i','q','u','e','r','/','D','(',';'			; 13	*/
db '#',';'					; 2	*/
db 'R','e','c','h','e','r','c','h','e','r','/','F','(',';'			; 14	*/
db '#',';'					; 2	*/
db 'F','o','r','m','a','t',' ','d','\'','i','m','p','r','e','s','s','i','o','n',';'	; 20	*/
db 'I','m','p','r','i','m','e','r','/','P','('			; 11	*/

global EditStr
EditStr:
db 7, 'E','d','i','t','i','o','n'

global EditMenuStr
EditMenuStr:
db  11+2+10+10+10+9+20+2+26
;  1   2   3   4   5   6   7   8   9  10  11  12  13  14  15  16  17  18  19  20  21  22  23  24  25
db 'A','n','n','u','l','e','r','/','Z','(',';'			; 11
db '#',';'					; 2
db 'C','o','u','p','e','r','/','X','(',';'			; 10
db 'C','o','p','i','e','r','/','C','(',';'			; 10
db 'C','o','l','l','e','r','/','V','(',';'			; 10
db 'E','f','f','a','c','e','r','(',';'				; 9
db 'T','o','u','t',' ','s','Z','l','e','c','t','i','o','n','n','e','r','/','A',';'	; 20
db '#',';'					; 2
db 'A','f','f','i','c','h','e','r',' ','l','e',' ','P','r','e','s','s','e','-','p','a','p','i','e','r','s'; 26

global DiskStr
DiskStr:
db 7, 'D','i','s','q','u','e','s'

global DiskMenuStr
DiskMenuStr:
db 19+11+2+24
;  1   2   3   4   5   6   7   8   9  10  11  12  13  14  15  16  17  18  19  20  21  22  23  24  25
db 'M','o','n','t','e','r',' ','l','e',' ','d','i','s','q','u','e','/','M',';'		; 19
db 'E','j','e','c','t','e','r','/','E','(',';'			; 11
db '#',';'					; 2
db 'I','n','i','t','i','a','l','i','s','e','r',' ','l','e',' ','d','i','s','q','u','e','.','.','.'	; 24

global CleanupStr
CleanupStr:
db 9, 'R','a','n','g','e','m','e','n','t'

global CleanupMenuStr
CleanupMenuStr:
db 19+23+2+11+8
;  1   2   3   4   5   6   7   8   9  10  11  12  13  14  15  16  17  18  19  20  21  22  23  24  25
db 'R','a','n','g','e','r',' ','l','a',' ','f','e','n','_','t','r','e','(',';'		; 19
db 'V','i','d','e','r',' ','l','a',' ','c','o','r','b','e','i','l','l','e','.','.','.','(',';'	; 23
db '#',';'					; 2
db 'R','e','d','Z','m','a','r','r','e','r',';'			; 11
db 'E','t','e','i','n','d','r','e'				; 8

global ClipboardStr
ClipboardStr:
db 13, 'P','r','e','s','s','e','-','P','a','p','i','e','r'

global TrashStr
TrashStr:
db 9, 'C','o','r','b','e','i','l','l','e'

global TypeStr
TypeStr:
db 7, 'T','y','p','e',' ',':',' '

global TailleStr
TailleStr:
db 9, 'T','a','i','l','l','e',' ',':',' '

global AccesStr
AccesStr:
db 8, 'A','c','c','_','s',' ',':',' '

global CreeLeStr
CreeLeStr:
db 10, 'C','r','Z','Z',' ','l','e',' ',':',' '

global ModifieLeStr
ModifieLeStr:
db 13, 'M','o','d','i','f','i','Z',' ','l','e',' ',':',' '

global MemoireStr
MemoireStr:
db 9, 'M','Z','m','o','i','r','e',':',' '

global DirSansTitreStr
DirSansTitreStr:
db 18, 'D','o','s','s','i','e','r',' ','s','a','n','s',' ', 'T','i','t','r','e'

global FinderStr
FinderStr:
db 6, 'F','i','n','d','e','r'

global DesktopStr
DesktopStr:
db 7, 'D','e','s','k','t','o','p'

global FinderPathStr
FinderPathStr:
db 23, ':','D','o','s','s','i','e','r','_','S','y','s','t','_','m','e',':','B','u','r','e','a','u'

global SystemPathStr
SystemPathStr:
db 24, ':','D','o','s','s','i','e','r','_','S','y','s','t','_','m','e',':','S','y','s','t','_','m','e'

