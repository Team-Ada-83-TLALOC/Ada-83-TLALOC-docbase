SECTION .text

global StdComment
 StdComment: db 3, 'D','B','G'
 
global StdComment1
 StdComment1: db 4, 'D','B','G','1'
 
global StdComment2
 StdComment2: db 4, 'D','B','G','2'
 
global StdComment3
 StdComment3: db 4, 'D','B','G','3'
 
global HexDigit
 HexDigit: db '0','1','2','3','4','5','6','7','8','9','A','B','C','D','E','F'
 
global ParOuv
 ParOuv: db 1,'('
 
global ParFer
 ParFer: db 1,')'
 
global CroOuv
 CroOuv: db 1,'['
 
global CroFer
 CroFer: db 1,']'
 
global Virg
 Virg: db 1,','
 
global QuatreBlancsStr
 QuatreBlancsStr: db 4,' ',' ',' ',' '
 
global VideStr
 VideStr: db 0
 
global EgaleStr
 EgaleStr: db 3,' ','=',' '
 
global DeuxPointsStr
 DeuxPointsStr: db 3,' ',':',' '
 
global SPStr
 SPStr: db 2,'S','P'

global EntryCauseStr
 EntryCauseStr: db 15, 'C','a','u','s','e',' ','E','n','t','r','Z','e',' ',':',' '

global RegistersStr
 RegistersStr: db 9, 'R','e','g','i','s','t','r','e','s'

global eaxStr
 eaxStr: db 4, 'E','A','X',' '

global ebxStr
 ebxStr: db 4, 'E','B','X',' '

global ecxStr
 ecxStr: db 4, 'E','C','X',' '

global edxStr
 edxStr: db 4, 'E','D','X',' '

global esiStr
 esiStr: db 4, 'E','S','I',' '

global ediStr
 ediStr: db 4, 'E','D','I',' '

global ebpStr
 ebpStr: db 4, 'E','B','P',' '

global espStr
 espStr: db 4, 'E','S','P',' '

global eipStr
 eipStr: db 4, 'E','I','P',' '

global EFlagsStr
 EFlagsStr: db 4, 'E','F','l',' '

global DR0Str
 DR0Str: db 4, 'D','R','0',' '

global DR1Str
 DR1Str: db 4, 'D','R','1',' '

global DR2Str
 DR2Str: db 4, 'D','R','2',' '

global DR3Str
 DR3Str: db 4, 'D','R','3',' '

global DR4Str
 DR4Str: db 4, 'D','R','4',' '

global DR5Str
 DR5Str: db 4, 'D','R','5',' '

global DR6Str
 DR6Str: db 4, 'D','R','6',' '

global DR7Str
 DR7Str: db 4, 'D','R','7',' '

global CR0Str
 CR0Str: db 4, 'C','R','0',' '

global CR1Str
 CR1Str: db 4, 'C','R','1',' '

global CR2Str
 CR2Str: db 4, 'C','R','2',' '

global CR3Str
 CR3Str: db 4, 'C','R','3',' '

global ESStr
 ESStr: db 4, 'E','S',' ',' '

global CSStr
 CSStr: db 4, 'C','S',' ',' '

global SSStr
 SSStr: db 4, 'S','S',' ',' '

global DSStr
 DSStr: db 4, 'D','S',' ',' '

global FSStr
 FSStr: db 4, 'F','S',' ',' '

global GSStr
 GSStr: db 4, 'G','S',' ',' '

global Exc_0_ZeroDivStr
 Exc_0_ZeroDivStr: db 17, 'D','i','v','i','s','i','o','n',' ','p','a','r',' ','Z','Z','r','o'

global Exc_1_DebugStr
 Exc_1_DebugStr: db 9, 'D','Z','b','o','g','u','e','u','r'

global Exc_2_NMIStr
 Exc_2_NMIStr: db 3, 'N','M','I'

global Exc_3_BreakStr
 Exc_3_BreakStr: db 5, 'B','r','e','a','k'

global Exc_4_OverflowStr
 Exc_4_OverflowStr: db 11, 'D','Z','b','o','r','d','e','m','e','n','t'

global Exc_5_BoundsStr
 Exc_5_BoundsStr: db 12, 'H','o','r','s',' ','L','i','m','i','t','e','s'

global Exc_6_InvalidCodeStr
 Exc_6_InvalidCodeStr: db 13, 'C','o','d','e',' ','i','n','v','a','l','i','d','e'

global Exc_7_DeviceStr
 Exc_7_DeviceStr: db 6, 'D','e','v','i','c','e'

global Exc_8_DoubleStr
 Exc_8_DoubleStr: db 6, 'D','o','u','b','l','e'

global Exc_9_CoprocStr
 Exc_9_CoprocStr: db 12, 'C','o','p','r','o','c','e','s','s','e','u','r'

global Exc_10_TSSStr
 Exc_10_TSSStr: db 3, 'T','S','S'

global Exc_11_SegmentStr
 Exc_11_SegmentStr: db 7, 'S','e','g','m','e','n','t'

global Exc_12_StackStr
 Exc_12_StackStr: db 4, 'P','i','l','e'

global Exc_13_ProtectionStr
 Exc_13_ProtectionStr: db 10, 'P','r','o','t','e','c','t','i','o','n'

global Exc_14_PageStr
 Exc_14_PageStr: db 10, 'F','a','u','t','e',' ','P','a','g','e'

global Exc_16_FloatStr
 Exc_16_FloatStr: db 5, 'F','l','o','a','t'

global Exc_17_AlignmentStr
 Exc_17_AlignmentStr: db 10, 'A','l','i','g','n','e','m','e','n','t'

global Exc_18_MachineCheckStr
 Exc_18_MachineCheckStr: db 7, 'M','a','c','h','i','n','e'

global Exc_h19_Forced_Debug
 Exc_h19_Forced_Debug: db 8, 'M','a','n','u','e','l','l','e'
