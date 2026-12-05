{---------------------------------------------------------------------------------------------------}
{	UNIT	ASM_Specifique_x86_.p		}
Unit ASM_Specifique_x86_;
{---------------------------------------------------------------------------------------------------}
Interface Uses Types_;

  Function  ASM_InB	(AdrPort: Adr):	S4;	External;
  Function  ASM_InW	(AdrPort: Adr):	S4;	External;
  Function  ASM_InD	(AdrPort: Adr):	S4;	External;
  Procedure ASM_OutB	(AdrPort: Adr; ValPort: S4);	External;
  Procedure ASM_OutW	(AdrPort: Adr; ValPort: S4);	External;
  Procedure ASM_OutD	(AdrPort: Adr; ValPort: S4);	External;
  Procedure ASM_Initialise_DMA;			External;
  Function  ASM_PrepareFloppyDMA	(Taille, Direction: S4): Erreur;	External;
{---------------------------------------------------------------------------------------------------}
End.
