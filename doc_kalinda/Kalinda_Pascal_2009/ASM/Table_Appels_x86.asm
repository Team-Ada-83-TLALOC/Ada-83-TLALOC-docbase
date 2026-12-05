SECTION .text
	

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;	ToolBox
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;--------------------------------------------------------------------------------------------------
;	UNIT 01	Resources_.p
;--------------------------------------------------------------------------------------------------
extern _RsrcZoneInit
;	Ouverture et Fermeture des Fichiers Ressource
extern _CreateResFile
extern _OpenResFile
extern _CloseResFile
;	Choisir le Fichier Ressource Courant
extern _CurResFile
extern _HomeResFile
extern _UseResFile
;	Obtenir les Types de Ressources
extern _CountTypes
extern _GetIndType
;	AccZder et DZtruire les Ressources
extern _SetResLoad
extern _CountResources
extern _GetIndResource
extern _GetResource
extern _GetNamedResource
extern _LoadResource
extern _ReleaseResource
extern _DetachResource
;	Obtenir des Informations sur les Ressources
extern _UniqueId
extern _GetResInfo
extern _GetResAttrs
extern _SizeResource
;	Modifier les Ressources
extern _SetResInfo
extern _SetResAttrs
extern _ChangedResource
extern _AddResource
extern _RmveResource
extern _UpdateResFile
extern _WriteResource
extern _SetResPurge
;	Routines AvancZes
extern _GetResFileAttrs
extern _SetResFileAttrs
;--------------------------------------------------------------------------------------------------
;	JT 01	_Resources_JT
Resources_JT:
  dd _RsrcZoneInit
;	Ouverture et Fermeture des Fichiers Ressource
  dd _CreateResFile
  dd _OpenResFile
  dd _CloseResFile
;	Choisir le Fichier Ressource Courant
  dd _CurResFile
  dd _HomeResFile
  dd _UseResFile
;	Obtenir les Types de Ressources
  dd _CountTypes
  dd _GetIndType
;	AccZder et DZtruire les Ressources
  dd _SetResLoad
  dd _CountResources
  dd _GetIndResource
  dd _GetResource
  dd _GetNamedResource
  dd _LoadResource
  dd _ReleaseResource
  dd _DetachResource
;	Obtenir des Informations sur les Ressources
  dd _UniqueId
  dd _GetResInfo
  dd _GetResAttrs
  dd _SizeResource
;	Modifier les Ressources
  dd _SetResInfo
  dd _SetResAttrs
  dd _ChangedResource
  dd _AddResource
  dd _RmveResource
  dd _UpdateResFile
  dd _WriteResource
  dd _SetResPurge
;	Routines AvancZes
  dd _GetResFileAttrs
  dd _SetResFileAttrs
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 02	Draw_.p
;--------------------------------------------------------------------------------------------------
;	GrafPort Routines
extern _InitGraf
extern _OpenPort
extern _InitPort
extern _ClosePort
extern _SetPort
extern _GetPort
extern _GrafDevice
extern _SetPortBits
extern _PortSize
extern _MovePortTo
extern _SetOrigin
extern _SetClip
extern _GetClip
extern _ClipRect
extern _BackPat
;	Cursor Handling
extern _InitCursor
extern _SetCursor
extern _HideCursor
extern _ShowCursor
extern _ObscureCursor
;	Pen and Line Drawing
extern _HidePen
extern _ShowPen
extern _GetPen
extern _GetPenState
extern _SetPenState
extern _PenSize
extern _PenMode
extern _PenPat
extern _PenNormal
extern _MoveTo
extern _Move
extern _LineTo
extern _Line
;	Text Drawing
extern _TextFont
extern _TextFace
extern _TextMode
extern _TextSize
extern _SpaceExtra
extern _DrawChar
extern _DrawString
extern _DrawText
extern _CharWidth
extern _StringWidth
extern _TextWidth
extern _GetFontInfo
;	Calculations with Rectangles
extern _SetRect
extern _OffsetRect
extern _InsetRect
extern _SectRect
extern _UnionRect
extern _PtInRect
extern _Pt2Rect
extern _PtToAngle
extern _EqualRect
extern _EmptyRect
;	Graphic Operations on Rectangles
extern _FrameRect
extern _PaintRect
extern _EraseRect
extern _InvertRect
extern _FillRect
;	Graphic Operations on Ovals
extern _FrameOval
extern _PaintOval
extern _EraseOval
extern _InvertOval
extern _FillOval
;	Graphic Operations on Rounded-Corner Rectangles
extern _FrameRoundRect
extern _PaintRoundRect
extern _EraseRoundRect
extern _InvertRoundRect
extern _FillRoundRect
;	Graphic Operations on Arcs and Wedges
extern _FrameArc
extern _PaintArc
extern _EraseArc
extern _InvertArc
extern _FillArc
;	Calculations with Regions
extern _NewRgn
extern _OpenRgn
extern _CloseRgn
extern _DisposeRgn
extern _CopyRgn
extern _SetEmptyRgn
extern _SetRectRgn
extern _RectRgn
extern _OffsetRgn
extern _InsetRgn
extern _SectRgn
extern _UnionRgn
extern _DiffRgn
extern _XorRgn
extern _PtInRgn
extern _RectInRgn
extern _EqualRgn
extern _EmptyRgn
;	Graphic Operations on Regions
extern _FrameRgn
extern _PaintRgn
extern _EraseRgn
extern _InvertRgn
extern _FillRgn
;	Bit Transfer Operations
extern _ScrollRect
extern _CopyBits
extern _SeedFill
extern _CalcMask
extern _CopyMask
;	Pictures
extern _OpenPicture
extern _PicComment
extern _ClosePicture
extern _DrawPicture
extern _KillPicture

;	Calculations with Polygons
extern _OpenPoly
extern _ClosePoly
extern _KillPoly
extern _OffsetPoly
;	Graphic Operations on Polygons
extern _FramePoly
extern _PaintPoly
extern _ErasePoly
extern _InvertPoly
extern _FillPoly
;	Calculations with Points
extern _AddPt
extern _SubPt
extern _SetPt
extern _EqualPt
extern _LocalToGlobal
extern _GlobalToLocal
;	Miscellaneous Routines
extern _Random
extern _GetPixel
extern _StuffHex
extern _ScalePt
extern _MapPt
extern _MapRect
extern _MapRgn
extern _MapPoly
;	Customizing Operations
extern _SetStdProcs
extern _StdText
extern _StdLine
extern _StdRect
extern _StdRRect
extern _StdOval
extern _StdArc
extern _StdPoly
extern _StdRgn
extern _StdBits
extern _StdComment
extern _StdGetPic
extern _StdPutPic
;--------------------------------------------------------------------------------------------------
;	JT 02	_Draw_JT
Draw_JT:
;	GrafPort Routines
  dd _InitGraf
  dd _OpenPort
  dd _InitPort
  dd _ClosePort
  dd _SetPort
  dd _GetPort
  dd _GrafDevice
  dd _SetPortBits
  dd _PortSize
  dd _MovePortTo
  dd _SetOrigin
  dd _SetClip
  dd _GetClip
  dd _ClipRect
  dd _BackPat
;	Cursor Handling
  dd _InitCursor
  dd _SetCursor
  dd _HideCursor
  dd _ShowCursor
  dd _ObscureCursor
;	Pen and Line Drawing
  dd _HidePen
  dd _ShowPen
  dd _GetPen
  dd _GetPenState
  dd _SetPenState
  dd _PenSize
  dd _PenMode
  dd _PenPat
  dd _PenNormal
  dd _MoveTo
  dd _Move
  dd _LineTo
  dd _Line
;	Text Drawing
  dd _TextFont
  dd _TextFace
  dd _TextMode
  dd _TextSize
  dd _SpaceExtra
  dd _DrawChar
  dd _DrawString
  dd _DrawText
  dd _CharWidth
  dd _StringWidth
  dd _TextWidth
  dd _GetFontInfo
;	Calculations with Rectangles
  dd _SetRect
  dd _OffsetRect
  dd _InsetRect
  dd _SectRect
  dd _UnionRect
  dd _PtInRect
  dd _Pt2Rect
  dd _PtToAngle
  dd _EqualRect
  dd _EmptyRect
;	Graphic Operations on Rectangles
  dd _FrameRect
  dd _PaintRect
  dd _EraseRect
  dd _InvertRect
  dd _FillRect
;	Graphic Operations on Ovals
  dd _FrameOval
  dd _PaintOval
  dd _EraseOval
  dd _InvertOval
  dd _FillOval
;	Graphic Operations on Rounded-Corner Rectangles
  dd _FrameRoundRect
  dd _PaintRoundRect
  dd _EraseRoundRect
  dd _InvertRoundRect
  dd _FillRoundRect
;	Graphic Operations on Arcs and Wedges
  dd _FrameArc
  dd _PaintArc
  dd _EraseArc
  dd _InvertArc
  dd _FillArc
;	Calculations with Regions
  dd _NewRgn
  dd _OpenRgn
  dd _CloseRgn
  dd _DisposeRgn
  dd _CopyRgn
  dd _SetEmptyRgn
  dd _SetRectRgn
  dd _RectRgn
  dd _OffsetRgn
  dd _InsetRgn
  dd _SectRgn
  dd _UnionRgn
  dd _DiffRgn
  dd _XorRgn
  dd _PtInRgn
  dd _RectInRgn
  dd _EqualRgn
  dd _EmptyRgn
;	Graphic Operations on Regions
  dd _FrameRgn
  dd _PaintRgn
  dd _EraseRgn
  dd _InvertRgn
  dd _FillRgn
;	Bit Transfer Operations
  dd _ScrollRect
  dd _CopyBits
  dd _SeedFill
  dd _CalcMask
  dd _CopyMask
;	Pictures
  dd _OpenPicture
  dd _PicComment
  dd _ClosePicture
  dd _DrawPicture
  dd _KillPicture
;	Calculations with Polygons
  dd _OpenPoly
  dd _ClosePoly
  dd _KillPoly
  dd _OffsetPoly
;	Graphic Operations on Polygons
  dd _FramePoly
  dd _PaintPoly
  dd _ErasePoly
  dd _InvertPoly
  dd _FillPoly
;	Calculations with Points
  dd _AddPt
  dd _SubPt
  dd _SetPt
  dd _EqualPt
  dd _LocalToGlobal
  dd _GlobalToLocal
;	Miscellaneous Routines
  dd _Random
  dd _GetPixel
  dd _StuffHex
  dd _ScalePt
  dd _MapPt
  dd _MapRect
  dd _MapRgn
  dd _MapPoly
;	Customizing Operations
  dd _SetStdProcs
  dd _StdText
  dd _StdLine
  dd _StdRect
  dd _StdRRect
  dd _StdOval
  dd _StdArc
  dd _StdPoly
  dd _StdRgn
  dd _StdBits
  dd _StdComment
  dd _StdGetPic
  dd _StdPutPic
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 03	Fonts_.p
;--------------------------------------------------------------------------------------------------
;	Initializing the Font Manager
extern _InitFonts
;	Getting Font Information
extern _GetFontName
extern _GetFontNum
extern _RealFont
;	Keeping Fonts in Memory
extern _SetFontLock
;	Advanced Routine
extern _FMSwapFont
;--------------------------------------------------------------------------------------------------
;	JT 03	_Fonts_JT
Fonts_JT:
;	Initializing the Font Manager
  dd _InitFonts
;	Getting Font Information
  dd _GetFontName
  dd _GetFontNum
  dd _RealFont
;	Keeping Fonts in Memory
  dd _SetFontLock;
;	Advanced Routine
  dd _FMSwapFont
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 04	Tool_Events_.p
;--------------------------------------------------------------------------------------------------
;	Accessing Events
extern _GetNextEvent
extern _EventAvail
;	Reading the Mouse
extern _GetMouse
extern _Button
extern _StillDown
extern _WaitMouseUp
;	Reading the Keyboard
extern _GetKeys
;	Miscellaneous Routines
extern _TickCount
extern _GetDblTime
extern _GetCaretTime
;--------------------------------------------------------------------------------------------------
;	JT 04	_Tool_Events_JT
Tool_Events_JT:
;	Accessing Events
  dd _GetNextEvent
  dd _EventAvail
;	Reading the Mouse
  dd _GetMouse
  dd _Button
  dd _StillDown
  dd _WaitMouseUp
;	Reading the Keyboard
  dd _GetKeys
;	Miscellaneous Routines
  dd _TickCount
  dd _GetDblTime
  dd _GetCaretTime
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 05	Windows_.p
;--------------------------------------------------------------------------------------------------
;	Initialization and Allocation
extern _InitWindows
extern _GetWMgrPort
extern _NewWindow
extern _GetNewWindow
extern _DisposeWindow
;	Window Display
extern _SetWTitle
extern _GetWTitle
extern _SelectWindow
extern _HideWindow
extern _ShowWindow
extern _ShowHide
extern _HiliteWindow
extern _BringToFront
extern _SendBehind
extern _FrontWindow
extern _DrawGrowIcon
;	Mouse Location
extern _FindWindow
extern _TrackGoAway
;	Window Movement and Sizing
extern _MoveWindow
extern _DragWindow
extern _GrowWindow
extern _SizeWindow
;	Update Region Maintenance
extern _InvalRect
extern _InvalRgn
extern _ValidRect
extern _ValidRgn
extern _BeginUpdate
extern _EndUpdate
;	Miscellaneous Routines
extern _SetWRefCon
extern _GetWRefCon
extern _SetWindowPic
extern _GetWindowPic
extern _PinRect
extern _DragGrayRgn
;	Low Level Routines
extern _CheckUpdate
extern _ClipAbove
extern _SaveOld
extern _DrawNew
extern _PaintOne
extern _PaintBehind
extern _CalcVis
extern _CalcVisBehind
;--------------------------------------------------------------------------------------------------
;	JT 05	_Windows_JT
Windows_JT:
;	Initialization and Allocation
  dd _InitWindows
  dd _GetWMgrPort
  dd _NewWindow
  dd _GetNewWindow
  dd _DisposeWindow
;	Window Display
  dd _SetWTitle
  dd _GetWTitle
  dd _SelectWindow
  dd _HideWindow
  dd _ShowWindow
  dd _ShowHide
  dd _HiliteWindow
  dd _BringToFront
  dd _SendBehind
  dd _FrontWindow
  dd _DrawGrowIcon
;	Mouse Location
  dd _FindWindow
  dd _TrackGoAway
;	Window Movement and Sizing
  dd _MoveWindow
  dd _DragWindow
  dd _GrowWindow
  dd _SizeWindow
;	Update Region Maintenance
  dd _InvalRect
  dd _InvalRgn
  dd _ValidRect
  dd _ValidRgn
  dd _BeginUpdate
  dd _EndUpdate
;	Miscellaneous Routines
  dd _SetWRefCon
  dd _GetWRefCon
  dd _SetWindowPic
  dd _GetWindowPic
  dd _PinRect
  dd _DragGrayRgn
;	Low Level Routines
  dd _CheckUpdate
  dd _ClipAbove
  dd _SaveOld
  dd _DrawNew
  dd _PaintOne
  dd _PaintBehind
  dd _CalcVis
  dd _CalcVisBehind
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 06	Controls_.p
;--------------------------------------------------------------------------------------------------
;	Initialization and Allocation			}
extern _InitControls
extern _NewControl
extern _GetNewControl
extern _DisposeControl
extern _KillControls
;	Control Display
extern _SetCTitle
extern _GetCTitle
extern _HideControl
extern _ShowControl
extern _DrawControls
extern _HiliteControl
;	Mouse Location
extern _FindControl
extern _TrackControl
extern _TestControl
;	Control Movement and Sizing
extern _MoveControl
extern _DragControl
extern _SizeControl
;	Control Setting and Range
extern _SetCtlValue
extern _GetCtlValue
extern _SetCtlMin
extern _GetCtlMin
extern _SetCtlMax
extern _GetCtlMax
;	Miscellaneous Routines
extern _SetCRefCon
extern _GetCRefCon
extern _SetCtlAction
extern _GetCtlAction
;--------------------------------------------------------------------------------------------------
;	JT 06	_Controls_JT
Controls_JT:
;	Initialization and Allocation
  dd _InitControls;				External;
  dd _NewControl
  dd _GetNewControl
  dd _DisposeControl
  dd _KillControls
;	Control Display
  dd _SetCTitle
  dd _GetCTitle
  dd _HideControl
  dd _ShowControl
  dd _DrawControls
  dd _HiliteControl
;	Mouse Location
  dd _FindControl
  dd _TrackControl
  dd _TestControl
;	Control Movement and Sizing
  dd _MoveControl
  dd _DragControl
  dd _SizeControl
;	Control Setting and Range
  dd _SetCtlValue
  dd _GetCtlValue
  dd _SetCtlMin
  dd _GetCtlMin
  dd _SetCtlMax
  dd _GetCtlMax
;	Miscellaneous Routines
  dd _SetCRefCon
  dd _GetCRefCon
  dd _SetCtlAction
  dd _GetCtlAction
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 07	Menus_.p
;--------------------------------------------------------------------------------------------------
;	Initializing the Menu Manager
extern _InitMenus
;	Allocating and Disposing of Menus
extern _NewMenu
extern _GetMenu
extern _DisposeMenu
;	Forming the Menus
extern _AppendMenu
extern _AddResMenu
extern _InsertResMenu
;	Forming theMenu Bar
extern _InsertMenu
extern _DrawMenuBar
extern _DeleteMenu
extern _ClearMenuBar
extern _GetNewMBar
extern _GetMenuBar
extern _SetMenuBar
;	Choosing From a Menu
extern _MenuSelect
extern _MenuKey
extern _HiliteMenu
;	Controlling the Appearance of Items
extern _SetItem
extern _GetItem
extern _DisableItem
extern _EnableItem
extern _CheckItem
extern _SetItemMark
extern _SetItemIcon
extern _GetItemIcon
extern _SetItemStyle
extern _GetItemStyle
;	Miscellaneous Routines
extern _CalcMenuSize
extern _CountMItems
extern _GetMHandle
extern _FlashMenuBar
extern _SetMenuFlash
;--------------------------------------------------------------------------------------------------
;	JT 07	_Menus_JT
Menus_JT:
  dd _InitMenus
;	Allocating and Disposing of Menus
  dd _NewMenu
  dd _GetMenu
  dd _DisposeMenu
;	Forming the Menus
  dd _AppendMenu
  dd _AddResMenu
  dd _InsertResMenu
;	Forming theMenu Bar
  dd _InsertMenu
  dd _DrawMenuBar
  dd _DeleteMenu
  dd _ClearMenuBar
  dd _GetNewMBar
  dd _GetMenuBar
  dd _SetMenuBar
;	Choosing From a Menu
  dd _MenuSelect
  dd _MenuKey
  dd _HiliteMenu
;	Controlling the Appearance of Items
  dd _SetItem
  dd _GetItem
  dd _DisableItem
  dd _EnableItem
  dd _CheckItem
  dd _SetItemMark
  dd _SetItemIcon
  dd _GetItemIcon
  dd _SetItemStyle
  dd _GetItemStyle
;	Miscellaneous Routines
  dd _CalcMenuSize
  dd _CountMItems
  dd _GetMHandle
  dd _FlashMenuBar
  dd _SetMenuFlash
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 08	TextEdit_.p
;--------------------------------------------------------------------------------------------------
;	Initialisation et Allocation
extern _TEInit
extern _TENew
extern _TEDispose
;	Acces au Texte d'un Enregistrement d'Edition
extern _TESetText
extern _TEGetText
;	Point d'Insertion et Zone de SZlection
extern _TEClick
extern _TESetSelect
extern _TEActivate
extern _TEDeactivate
;	Edition
extern _TEKey
extern _TECut
extern _TECopy
extern _TEPaste
extern _TEDelete
extern _TEInsert
;	Affichage et DZfilement
extern _TESetJust
extern _TEUpdate
extern _TextBox
extern _TEScroll
;	Manipulation de la dZcoupe
extern _TEFromScrap
extern _TEToScrap
extern _TEScrapHandle
extern _TEGetScrapLength
extern _TESetScrapLength
;	Routines de base
extern _SetWordBreak
extern _SetClickLoop
extern _TECalText
;--------------------------------------------------------------------------------------------------
;	JT 08	_TextEdit_JT
TextEdit_JT:
;	Initialisation et Allocation
  dd _TEInit
  dd _TENew
  dd _TEDispose
;	Acces au Texte d'un Enregistrement d'Edition
  dd _TESetText
  dd _TEGetText
;	Point d'Insertion et Zone de SZlection
  dd _TEClick
  dd _TESetSelect
  dd _TEActivate
  dd _TEDeactivate
;	Edition
  dd _TEKey
  dd _TECut
  dd _TECopy
  dd _TEPaste
  dd _TEDelete
  dd _TEInsert
;	Affichage et DZfilement
  dd _TESetJust
  dd _TEUpdate
  dd _TextBox
  dd _TEScroll
;	Manipulation de la dZcoupe
  dd _TEFromScrap
  dd _TEToScrap
  dd _TEScrapHandle
  dd _TEGetScrapLength
  dd _TESetScrapLength
;	Routines de base
  dd _SetWordBreak
  dd _SetClickLoop
  dd _TECalText
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 09	Dialogs_.p
;--------------------------------------------------------------------------------------------------
;	Initialization and Allocation			}
extern _InitDialogs
extern _ErrorSound
extern _SetDAFont
;	Creating and Disposing of Dialogs			}
extern _NewDialog
extern _GetNewDialog
extern _DisposeDialog
extern _CouldDialog
extern _FreeDialog
;	Handling Dialog Events			}
extern _ModalDialog
extern _IsDialogEvent
extern _DialogSelect
extern _DlgCut
extern _DlgCopy
extern _DlgPaste
extern _DlgDelete
extern _DrawDialog
;	Invoking Alerts				}
extern _Alert
extern _StopAlert
extern _NoteAlert
extern _CautionAlert
extern _CouldAlert
extern _FreeAlert
;	Manipulating Items in Dialogs and Alerts		}
extern _ParamText
extern _GetDItem
extern _SetDItem
extern _HideDItem
extern _ShowDItem
extern _FindDItem
extern _GetIText
extern _SetIText
extern _SelIText
extern _GetAlertStage
extern _ResetAlertStage
;--------------------------------------------------------------------------------------------------
;	JT 09	_Dialogs_JT
Dialogs_JT:
;	Initialization and Allocation
  dd _InitDialogs
  dd _ErrorSound
  dd _SetDAFont
;	Creating and Disposing of Dialogs
  dd _NewDialog
  dd _GetNewDialog
  dd _DisposeDialog
  dd _CouldDialog
  dd _FreeDialog
;	Handling Dialog Events
  dd _ModalDialog
  dd _IsDialogEvent
  dd _DialogSelect
  dd _DlgCut	
  dd _DlgCopy
  dd _DlgPaste
  dd _DlgDelete
  dd _DrawDialog
;	Invoking Alerts
  dd _Alert
  dd _StopAlert
  dd _NoteAlert
  dd _CautionAlert
  dd _CouldAlert
  dd _FreeAlert
;	Manipulating Items in Dialogs and Alerts
  dd _ParamText
  dd _GetDItem
  dd _SetDItem
  dd _HideDItem
  dd _ShowDItem
  dd _FindDItem
  dd _GetIText
  dd _SetIText
  dd _SelIText
  dd _GetAlertStage
  dd _ResetAlertStage
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 10	Desk_.p
;--------------------------------------------------------------------------------------------------
Desk_JT:
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 11	Scrap_.p
;--------------------------------------------------------------------------------------------------
;	Information sur le Scrap
extern _InfoScrap
;	Conserver le Scrap sur disque
extern _UnloadScrap
extern _LoadScrap
;	Ecrire dans le Scrap
extern _ZeroScrap
extern _PutScrap
;	Lire le Scrap
extern _GetScrap
;--------------------------------------------------------------------------------------------------
;	JT 11	_Scrap_JT
Scrap_JT:
;	Information sur le Scrap			}
  dd _InfoScrap
;	Conserver le Scrap sur disque			}
  dd _UnloadScrap
  dd _LoadScrap
;	Ecrire dans le Scrap			}
  dd _ZeroScrap
  dd _PutScrap
 ;	Lire le Scrap				}
  dd _GetScrap
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 12	Tool_Utils_.p
;--------------------------------------------------------------------------------------------------
;	Fixed Point Arithmetic			}
extern _FixRatio
extern _FixMul
extern _FixDiv
extern _FixRound
;	String Manipulation				}
extern _NewString
extern _SetString
extern _GetString
extern _GetIndString
;	Byte Manipulation				}
extern _Munger
extern _PackBits
extern _UnpackBits
;	Bit Manipulation				}
extern _BitTst
extern _BitSet
extern _BitClr
;	Logical Operations				}
extern _BitAnd
extern _BitOr
extern _BitXor
extern _BitNot
extern _BitShift
;	Other Operations on S4			}
extern _HiWord
extern _LoWord
extern _LongMul
;	Graphics Utilities				}
extern _ScreenRes
extern _GetIcon
extern _PlotIcon
extern _GetPattern
extern _GetIndPattern
extern _GetCursor
extern _ShieldCursor
extern _GetPicture
;	Miscellaneous Utilities			}
extern _DeltaPoint
extern _SlopeFromAngle
extern _AngleFromSlope
;--------------------------------------------------------------------------------------------------
;	JT 12	_Tool_Utils_JT
Tool_Utils_JT:
;	Fixed Point Arithmetic			}
  dd _FixRatio
  dd _FixMul
  dd _FixDiv
  dd _FixRound
;	String Manipulation				}
  dd _NewString
  dd _SetString
  dd _GetString
  dd _GetIndString
;	Byte Manipulation				}
  dd _Munger
  dd _PackBits
  dd _UnpackBits
;	Bit Manipulation				}
  dd _BitTst
  dd _BitSet
  dd _BitClr
;	Logical Operations				}
  dd _BitAnd
  dd _BitOr
  dd _BitXor
  dd _BitNot	
  dd _BitShift
;	Other Operations on S4			}
  dd _HiWord
  dd _LoWord	
  dd _LongMul
;	Graphics Utilities				}
  dd _ScreenRes
  dd _GetIcon
  dd _PlotIcon
  dd _GetPattern
  dd _GetIndPattern
  dd _GetCursor
  dd _ShieldCursor
  dd _GetPicture
;	Miscellaneous Utilities			}
  dd _DeltaPoint
  dd _SlopeFromAngle
  dd _AngleFromSlope
;--------------------------------------------------------------------------------------------------




;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;	OSBox
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;--------------------------------------------------------------------------------------------------
;	UNIT 13	Memory_.p
;--------------------------------------------------------------------------------------------------
;	Initialization and Allocation
extern _InitApplZone
extern _SetApplBase
extern _InitZone	
extern _GetApplLimit
extern _SetApplLimit
extern _MaxApplZone
extern _MoreMasters
;	Allocationg and Releasing Relocatable Blocks
extern _NewHandle
extern _NewEmptyHandle
extern _DisposeHandle
extern _GetHandleSize
extern _SetHandleSize
extern _HandleZone
extern _RecoverHandle
extern _ReallocHandle
;	Allocationg and Releasing Nonrelocatable Blocks
extern _NewPtr	
extern _DisposePtr
extern _GetPtrSize	
extern _SetPtrSize
extern _PtrZone
;	Controlling Space in Stack and Heap
extern _StackSpace
extern _FreeMem
extern _MaxMem
extern _MaxBlock	
extern _CompactMem	
extern _ResrvMem
extern _PurgeSpace
extern _PurgeMem
extern _EmptyHandle
;	Properties of Relocatable Blocks
extern _HLock
extern _HUnlock
extern _HPurge
extern _HNoPurge
extern _HResource
extern _HNoResource
extern _HROM
extern _HNoROM
extern _IsHOrdered
extern _HInOrder
extern _HNoInOrder
;	Grow Zone Operations
extern _SetGrowZone
extern _GZSaveHnd
;	Miscellaneous Routines
extern _BlockMove
extern _TopMem
extern _MoveHHi
;--------------------------------------------------------------------------------------------------
;	JT 13	_Memory_JT
Memory_JT:
;	Initialization and Allocation
  dd _InitApplZone
  dd _SetApplBase
  dd _InitZone
  dd _GetApplLimit
  dd _SetApplLimit
  dd _MaxApplZone
  dd _MoreMasters
;	Allocationg and Releasing Relocatable Blocks
  dd _NewHandle
  dd _NewEmptyHandle
  dd _DisposeHandle
  dd _GetHandleSize
  dd _SetHandleSize
  dd _HandleZone
  dd _RecoverHandle
  dd _ReallocHandle
;	Allocationg and Releasing Nonrelocatable Blocks
  dd _NewPtr
  dd _DisposePtr
  dd _GetPtrSize
  dd _SetPtrSize
  dd _PtrZone
;	Controlling Space in Stack and Heap
  dd _StackSpace
  dd _FreeMem
  dd _MaxMem
  dd _MaxBlock
  dd _CompactMem
  dd _ResrvMem
  dd _PurgeSpace
  dd _PurgeMem
  dd _EmptyHandle
;	Properties of Relocatable Blocks
  dd _HLock
  dd _HUnlock
  dd _HPurge
  dd _HNoPurge
  dd _HResource
  dd _HNoResource
  dd _HROM
  dd _HNoROM
  dd _IsHOrdered
  dd _HInOrder
  dd _HNoInOrder
;	Grow Zone Operations
  dd _SetGrowZone
  dd _GZSaveHnd
;	Miscellaneous Routines
  dd _BlockMove
  dd _TopMem
  dd _MoveHHi
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 14	SegLoad_.p
;--------------------------------------------------------------------------------------------------
extern _Launch
extern _ExitToShell
;--------------------------------------------------------------------------------------------------
;	JT 14	_SegLoad_JT
SegLoad_JT:
  dd _Launch
  dd _ExitToShell
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 15	OS_Events_.p
;--------------------------------------------------------------------------------------------------
extern _Init_OS_Events
;	Posting and Removing Events
extern _PostEvent
extern _FlushEvents
;	Accessing Events
extern _GetOSEvent
extern _OSEventAvail
;	Setting the System Event Mask
extern _SetEventMask
extern _GetEvQHdr
;--------------------------------------------------------------------------------------------------
;	JT 15	_OS_Events_JT
OS_Events_JT:
  dd _Init_OS_Events
;	Posting and Removing Events
  dd _PostEvent
  dd _FlushEvents
;	Accessing Events
  dd _GetOSEvent
  dd _OSEventAvail
;	Setting the System Event Mask
  dd _SetEventMask
  dd _GetEvQHdr
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 16	Files_.p
;--------------------------------------------------------------------------------------------------
;	Acces aux Volumes
extern _PB_MountVol
extern _PB_GetVolInfo
extern _PB_SetVolInfo
extern _PB_FlushVol
extern _PB_UnmountVol
extern _PB_OffLineVol
extern _PB_EjectVol
;	CrZation, Destruction, Informations et Mouvements de Dossiers et Fichiers				}
extern _PB_CatCreate
extern _PB_CatDelete
extern _PB_GetCatInfo
extern _PB_SetCatInfo
extern _PB_CatMove
extern _PB_Rename
;	Acces aux Fichiers
extern _PB_OpenFile
extern _PB_OpenResFork
extern _PB_ReadFile
extern _PB_WriteFile
extern _PB_GetFilePos
extern _PB_SetFilePos
extern _PB_GetEOF
extern _PB_SetEOF
extern _PB_Allocate
extern _PB_FlushFile
extern _PB_CloseFile
;	Changement d'information des Fichiers
extern _PB_GetFileInfo
extern _PB_SetFileInfo
;--------------------------------------------------------------------------------------------------
;	JT 16	_Files_JT
Files_JT:
;	Acces aux Volumes
  dd _PB_MountVol
  dd _PB_GetVolInfo
  dd _PB_SetVolInfo
  dd _PB_FlushVol
  dd _PB_UnmountVol
  dd _PB_OffLineVol
  dd _PB_EjectVol
;	CrZation, Destruction, Informations et Mouvements de Dossiers et Fichiers
  dd _PB_CatCreate
  dd _PB_CatDelete
  dd _PB_GetCatInfo
  dd _PB_SetCatInfo
  dd _PB_CatMove
  dd _PB_Rename
;	Acces aux Fichiers
  dd _PB_OpenFile
  dd _PB_OpenResFork
  dd _PB_ReadFile
  dd _PB_WriteFile
  dd _PB_GetFilePos
  dd _PB_SetFilePos
  dd _PB_GetEOF
  dd _PB_SetEOF
  dd _PB_Allocate
  dd _PB_FlushFile
  dd _PB_CloseFile
;	Changement d'information des Fichiers
  dd _PB_GetFileInfo
  dd _PB_SetFileInfo
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 17	Print_.p
;--------------------------------------------------------------------------------------------------
;--------------------------------------------------------------------------------------------------
;	JT 17	_Print_JT
Print_JT:
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 18	Device_.p
;--------------------------------------------------------------------------------------------------
extern _OpenDriver
extern _CloseDriver
extern _Control
extern _Status
extern _KillIO
;	Low Level Routines
extern _LL_OpenDriver
extern _LL_ReadDriver
extern _LL_WriteDriver
extern _LL_Control
extern _LL_Status
extern _LL_CloseDriver
extern _LL_KillIO
;--------------------------------------------------------------------------------------------------
;	JT 18	_Device_JT
Device_JT:
  dd _OpenDriver
  dd _CloseDriver
  dd _Control
  dd _Status
  dd _KillIO
;	Low Level Routines
  dd _LL_OpenDriver
  dd _LL_ReadDriver
  dd _LL_WriteDriver
  dd _LL_Control
  dd _LL_Status
  dd _LL_CloseDriver
  dd _LL_KillIO
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 19	Retrace_.p
;--------------------------------------------------------------------------------------------------
;	Manipulating The VBL Queue
extern _VInstall
extern _VRemove
extern _GetVBLQueueHdr
;--------------------------------------------------------------------------------------------------
;	JT 19	_Retrace_JT
;--------------------------------------------------------------------------------------------------
Retrace_JT:
;	Manipulating The VBL Queue
  dd _VInstall
  dd _VRemove
  dd _GetVBLQueueHdr
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 20	OS_Utils_.p
;--------------------------------------------------------------------------------------------------
;	Pointer and Hdl Manipulation
extern _HandToHand
extern _PtrToHand
extern _PtrToXHand
extern _HandAndHand
extern _PtrAndHand
;	String Comparison
extern _RelString
extern _EqualString
extern _UprString
;	Date and Time Operations
extern _ReadDateTime
extern _GetDateTime
extern _SetDateTime
extern _RecToDateTime
extern _DateTimeToRec
extern _GetTime
extern _SetTime
;	Parameter RAM Operations
extern _InitUtil
extern _GetSysPPtr
extern _WriteParam
;	Queue manipulations
extern _Enqueue
extern _Dequeue
;	Trap Dispatch Utilities
extern _SetTrapAddress
extern _GetTrapAddress
;	Miscellaneous Utilities
extern _Delay
extern _SysBeep
extern _Restart
extern _SetUpAGlobals
extern _RestoreAGlobals
;--------------------------------------------------------------------------------------------------
;	JT 20	_OS_Utils_JT
OS_Utils_JT:
;	Pointer and Hdl Manipulation
  dd _HandToHand
  dd _PtrToHand
  dd _PtrToXHand
  dd _HandAndHand
  dd _PtrAndHand
;	String Comparison
  dd _RelString
  dd _EqualString
  dd _UprString
;	Date and Time Operations
  dd _ReadDateTime
  dd _GetDateTime
  dd _SetDateTime
  dd _RecToDateTime
  dd _DateTimeToRec
  dd _GetTime
  dd _SetTime
;	Parameter RAM Operations
  dd _InitUtil
  dd _GetSysPPtr
  dd _WriteParam
;	Queue manipulations
  dd _Enqueue
  dd _Dequeue
;	Trap Dispatch Utilities
  dd _SetTrapAddress
  dd _GetTrapAddress
;	Miscellaneous Utilities
  dd _Delay
  dd _SysBeep
  dd _Restart
  dd _SetUpAGlobals
  dd _RestoreAGlobals
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 21	Noyau_.p
;--------------------------------------------------------------------------------------------------
;	Gestion des programmes			}
extern _NewBCP
extern _FreeBCP
;	Gestion des t%ches				}
extern _NewTCB
extern _FreeTCB
extern _NewTask
extern _SubTask
extern _TermineTask
;	Allocation et libZration des entrZes de t%che		}
extern _GetEntry
extern _FreeEntry
;	Communication entre t%ches
extern _SendInterruptMsg
extern _SendMsg
extern _DropMsg
extern _WaitMsg
extern _CheckMsg
extern _EndRendezVous
extern _SetError
extern _GetError
;--------------------------------------------------------------------------------------------------
;	JT 21	Noyau_JT
Noyau_JT:
;	Gestion des programmes			}
  dd _NewBCP
  dd _FreeBCP
;	Gestion des t%ches				}
  dd _NewTCB
  dd _FreeTCB
  dd _NewTask
  dd _SubTask
  dd _TermineTask
;	Allocation et libZration des entrZes de t%che		}
  dd _GetEntry
  dd _FreeEntry
;	Communication entre t%ches
  dd _SendInterruptMsg
  dd _SendMsg
  dd _DropMsg
  dd _WaitMsg
  dd _CheckMsg
  dd _EndRendezVous
  dd _SetError
  dd _GetError
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 22	Lists_Pack0.p
;--------------------------------------------------------------------------------------------------
;	CrZation et destruction de listes			}
extern _LNew
extern _LDispose
;	Ajouter et dZtruire lignes et colonnes			}
extern _LAddColumn
extern _LAddRow
extern _LDelColumn
extern _LDelRow
;	OpZrations sur les cellules			}
extern _LAddToCell
extern _LClrCell
extern _LGetCell
extern _LSetCell
extern _LCellSize
extern _LGetSelect
extern _LSetSelect
;	Situation de la souris			}
extern _LClick
extern _LLastClick
;	Acc_s aux cellules				}
extern _LFind
extern _LNextCell
extern _LRect
extern _LSearch
extern _LSize
;	Affichage de liste				}
extern _LDraw
extern _LDoDraw
extern _LScroll
extern _LAutoScroll
extern _LUpdate
extern _LActivate
;--------------------------------------------------------------------------------------------------
;	JT 22	Lists_Pack0_JT
Lists_Pack0_JT:
;	CrZation et destruction de listes			}
  dd _LNew
  dd _LDispose
;	Ajouter et dZtruire lignes et colonnes			}
  dd _LAddColumn
  dd _LAddRow
  dd _LDelColumn
  dd _LDelRow
;	OpZrations sur les cellules			}
  dd _LAddToCell
  dd _LClrCell
  dd _LGetCell
  dd _LSetCell
  dd _LCellSize
  dd _LGetSelect
  dd _LSetSelect
;	Situation de la souris			}
  dd _LClick
  dd _LLastClick
;	Acc_s aux cellules				}
  dd _LFind
  dd _LNextCell
  dd _LRect
  dd _LSearch
  dd _LSize
;	Affichage de liste				}
  dd _LDraw
  dd _LDoDraw
  dd _LScroll
  dd _LAutoScroll
  dd _LUpdate
  dd _LActivate
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 23	Neant_Pack1.p
;--------------------------------------------------------------------------------------------------
;--------------------------------------------------------------------------------------------------
;	JT 23	Neant_Pack1_JT
Neant_Pack1_JT:
  dd 0
;--------------------------------------------------------------------------------------------------





;--------------------------------------------------------------------------------------------------
;	UNIT 24	DiskInit_Pack2.p
;--------------------------------------------------------------------------------------------------
;	ProcZdures de formattage de disques
extern _DILoad
extern _DIUnload
extern _DIBadMount
extern _DIFormat
extern _DIVerify
extern _DIZero
;--------------------------------------------------------------------------------------------------
;	JT 24	DiskInit_Pack2_JT
DiskInit_Pack2_JT:
;	ProcZdures de formattage de disques
  dd _DILoad
  dd _DIUnload
  dd _DIBadMount
  dd _DIFormat
  dd _DIVerify
  dd _DIZero
;--------------------------------------------------------------------------------------------------






;--------------------------------------------------------------------------------------------------
;	UNIT 25	StandardFile_Pack3.p
;--------------------------------------------------------------------------------------------------
;	Dialogues standards pour l'interaction avec les fichiers
extern _SFPutFile
extern _SFGetFile
;--------------------------------------------------------------------------------------------------
;	JT 25	StandardFile_Pack3_JT
StandardFile_Pack3_JT:
;	Dialogues standards pour l'interaction avec les fichiers
  dd _SFPutFile
  dd _SFGetFile
;--------------------------------------------------------------------------------------------------
;		_JTAddrs
JTAddrs:
  dd Resources_JT		; DZcalage vers Unit 1
  dd Draw_JT		; Unit 2
  dd Fonts_JT		; Unit 3
  dd Tool_Events_JT		; Unit 4
  dd Windows_JT		; Unit 5
  dd Controls_JT		; Unit 6
  dd Menus_JT		; Unit 7
  dd TextEdit_JT		; Unit 8
  dd Dialogs_JT		; Unit 9
  dd Desk_JT		; Unit 10
  dd Scrap_JT		; Unit 11
  dd Tool_Utils_JT		; Unit 12
  dd Memory_JT		; Unit 13
  dd SegLoad_JT		; Unit 14
  dd OS_Events_JT		; Unit 15
  dd Files_JT		; Unit 16
  dd Print_JT		; Unit 17
  dd Device_JT		; Unit 18
  dd Retrace_JT		; Unit 19
  dd OS_Utils_JT		; Unit 20
  dd Noyau_JT		; Unit 21
  dd Lists_Pack0_JT		; Unit 22
  dd Neant_Pack1_JT		; Unit 23
  dd DiskInit_Pack2_JT	; Unit 24
  dd StandardFile_Pack3_JT	; Unit 25

;--------------------------------------------------------------------------------------------------
;		_Dispatch
global _Dispatch
_Dispatch:
  pop	eax	; Retirer le code de routine
  mov	ecx, eax	; Dupliquer dans ecx
  shr	eax, 22	; Mettre l'octet haut en bas multiplie par 4 (decalage a l'adresse de table)
  mov	eax, [JTAddrs+eax]	; Amener en eax l'adresse de table
  and	ecx, 0x0000FFFF	; Isoler les 16 bits du bas du code de la routine
  shl	ecx, 2	; Multiplier par 4 pour avoir le decalage
  add	eax, ecx	; Ajouter adresse de table et decalage
  mov	eax, [eax]	; Adresse de la routine
  jmp	[eax]	; Sauter au jmp
