   MEMBER
!region Notices
! ================================================================================
! Notice : Copyright (C) 2017, Devuna
!          Distributed under the MIT License (https://opensource.org/licenses/MIT)
!
!    This file is part of Devuna-Scintilla (https://github.com/Devuna/Devuna-Scintilla)
!
!    Devuna-Scintilla is free software: you can redistribute it and/or modify
!    it under the terms of the MIT License as published by
!    the Open Source Initiative.
!
!    Devuna-Scintilla is distributed in the hope that it will be useful,
!    but WITHOUT ANY WARRANTY; without even the implied warranty of
!    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
!    MIT License for more details.
!
!    You should have received a copy of the MIT License
!    along with Devuna-Scintilla.  If not, see <https://opensource.org/licenses/MIT>.
! ================================================================================
!  This copy is not Devuna's original. It is Devuna's CSciControl as changed for VitStyle (VitTransform), under
!  the name VitSciControl, in VitSci.inc and VitSci.clw. The main differences: it does not implement
!  WindowComponent, so it needs no ABC classes - VitStyle calls Init, Kill and TakeEvent itself; and it always
!  subclasses the control, to post the SCIEV: events of VitSci.inc to its owner for the owner's keys and for a
!  Ctrl+click on a character of a word (GetHotSpot gives the position and the keys held). There are smaller
!  changes as well. VitSciUtil.c beside it is Devuna's SciUtil.c under another name.
!endregion Notices
!========================================================================================
!Scintilla Control Class
!Author:        Randy Rogers <rrogers@devuna.com>
!
!Revisions:
!==========
! 2012.02.12    KCR Added missing methods
! 2003.07.15    KCR Added project PRAGMA statements to control class linking
!                   and inclusion of sciutil.c into the application project.
!                   Thanks to Mark Goldberg for the suggestion.
! 2003.11.28    KCR added deprecated keyword lists for use with new
!                   lexer dated 2003.11.27 or later
! 2003.12.20    KCR added GetWindowHandle() method
! 2003.12.21    KCR added themed support
!========================================================================================

  PRAGMA('compile(VITSCIUTIL.C)')                                                     ! 2003.07.15 KCR

  ! Include the class declaration
  INCLUDE('VitSci.inc'),ONCE


!================================================================
! windows.h (partial)
!================================================================
!!WS_CHILD            EQUATE(40000000h)
!!WS_VISIBLE          EQUATE(10000000h)
!!WS_EX_WINDOWEDGE    EQUATE(00000100h)
!!WS_EX_CLIENTEDGE    EQUATE(00000200h)
!!WS_BORDER           EQUATE(00800000h)

!!WM_PAINT            EQUATE(0000Fh)
!!WM_NOTIFY           EQUATE(004Eh)
!!WM_CONTEXTMENU      EQUATE(0007Bh)

!!SWP_NOZORDER        EQUATE(00004h)
!!SWP_SHOWWINDOW      EQUATE(00040h)

! ShowWindow() Command EQUATES
!!SW_HIDE             EQUATE(0)
!!SW_SHOW             EQUATE(5)

!!GWL_WNDPROC         EQUATE(-4)
!!GWL_USERDATA        EQUATE(-21)

!!POINT   GROUP,TYPE
!!x         LONG
!!y         LONG
!!        END

RECT    GROUP,TYPE
left      SIGNED
top       SIGNED
right     SIGNED
bottom    SIGNED
        END

BS_SOLID            EQUATE(0)
FLOODFILLSURFACE    EQUATE(1)

LOGBRUSH    GROUP,TYPE
lbStyle       UNSIGNED
lbColor       ULONG
lbHatch       LONG
            END

!================================================================
! Procedure Map
!================================================================
  MAP
    WindowProc(UNSIGNED hWnd,                                                         |
               UNSIGNED uMsg,                                                         |
               LONG wParam,                                                           |
               LONG lParam),LONG,PASCAL

    ClientWndProc(UNSIGNED hWnd,                                                      |
                  UNSIGNED uMsg,                                                      |
                  LONG wParam,                                                        |
                  LONG lParam),LONG,PASCAL

    MODULE('VitSciUtil.c')
      CallSciMsgProc(LONG fn,                                                         |
                     LONG ptr,                                                        |
                     LONG uMsg,                                                       |
                     LONG wParam,                                                     |
                     LONG lParam),LONG,RAW,PROC,NAME('_CallSciMsgProc@FPFllll_lllll')
      GetXPMData(LONG lImage),LONG,NAME('_GetXPMData')
    END

    MODULE('win32API')
      CallWindowProc(UNSIGNED wndprc,                                                 |
                    UNSIGNED hWnd,                                                    |
                    UNSIGNED uMsg,                                                    |
                    LONG wParam,                                                      |
                    LONG lParam                                                       |
                   ),LONG,PASCAL,NAME('CallWindowProcA')

      CreateWindowEx(UNSIGNED dwExStyle,                                              |
                    *CSTRING lpClassName,                                             |
                    <*CSTRING lpWindowName>,                                          |
                    UNSIGNED dwStyle,                                                 |
                    SIGNED x,                                                         |
                    SIGNED y,                                                         |
                    SIGNED nWidth,                                                    |
                    SIGNED nHeight,                                                   |
                    UNSIGNED hWndParent,                                              |
                    UNSIGNED hMenu,                                                   |
                    UNSIGNED hInstance,                                               |
                    LONG lpParam                                                      |
                   ),LONG,PASCAL,RAW,NAME('CreateWindowExA')

      DefWindowProc(UNSIGNED hWnd,                                                    |
                    UNSIGNED uMsg,                                                    |
                    LONG wParam,                                                      |
                    LONG lParam),LONG,PASCAL,NAME('DefWindowProcA')

      DestroyWindow(UNSIGNED hWnd),BOOL,PASCAL,PROC

      GetDlgItem(UNSIGNED hDlg, UNSIGNED nIDDlgItem),LONG,PASCAL

      GetWindowRect(UNSIGNED hWnd,                                                    | handle to window
                  *RECT lpRect                                                        | window coordinates
                  ),BOOL,PASCAL,RAW,PROC

      SetWindowPos(UNSIGNED hWnd,                                                     |
                  UNSIGNED hWndInsertAfter,                                           |
                  SIGNED X,                                                           |
                  SIGNED Y,                                                           |
                  SIGNED cx,                                                          |
                  SIGNED cy,                                                          |
                  UNSIGNED uFlags                                                     |
                ),BOOL,PASCAL,PROC

      SendMessage(UNSIGNED hWnd,                                                      |
                  UNSIGNED uMsg,                                                      |
                  UNSIGNED wParam,                                                    |
                  LONG lParam                                                         |
                 ),LONG,PASCAL,PROC,NAME('SendMessageA')


      LoadLibrary(*CSTRING pszModuleFileName), UNSIGNED, PASCAL, RAW, NAME('LoadLibraryA')
      FreeLibrary(UNSIGNED hModule), LONG, PASCAL, PROC
      SetErrorMode(UNSIGNED uMode), UNSIGNED, PASCAL, PROC, NAME('SetErrorMode')      ! VitStyle: Windows' own error boxes on or off
      GetKeyState(SIGNED nVirtKey),SHORT,PASCAL                                       ! VitStyle: Ctrl held at a key
      GetMessageTime(),LONG,PASCAL                                                    ! VitStyle: when the message being handled was sent
      GetDoubleClickTime(),UNSIGNED,PASCAL                                            ! VitStyle: the longest time between the presses of a double-click
      GetSystemMetrics(SIGNED nIndex),SIGNED,PASCAL
      GetLastError(),ULONG,PASCAL

      InvalidateRect(UNSIGNED,ULONG,BOOL),BOOL,RAW,PASCAL,PROC

      ScreenToClient(UNSIGNED,*POINT),PASCAL,RAW

      GlobalAlloc(UNSIGNED,ULONG),UNSIGNED,PASCAL
      GlobalFree(UNSIGNED),UNSIGNED,PASCAL,PROC
      GlobalHandle(UNSIGNED),UNSIGNED,PASCAL
      GlobalLock(UNSIGNED hMem),ULONG,PASCAL,PROC
      GlobalUnlock(UNSIGNED hMem),BOOL,PASCAL,PROC
      SetWindowLong(UNSIGNED hWnd, SIGNED Index, LONG dwNewLong),LONG,PASCAL,RAW,NAME('SetWindowLongA'),PROC
      GetWindowLong(UNSIGNED hWnd, SIGNED Index),LONG,PASCAL,RAW,NAME('GetWindowLongA')
      GetClassName(UNSIGNED hWnd, *CSTRING ClassName, LONG nClassName),LONG,PASCAL,RAW,PROC,NAME('GetClassNameA')
      ShowWindow(UNSIGNED hWnd, LONG nCmdShow),BYTE,PASCAL,PROC

      CreateBrushIndirect(*LOGBRUSH),UNSIGNED,PASCAL,RAW
      DeleteObject(UNSIGNED hGDIOBJ),BOOL,PASCAL,PROC
      ExtFloodFill(UNSIGNED hwnd, SIGNED x, SIGNED y, ULONG color, UNSIGNED),BOOL,PASCAL,PROC
      GetDC(UNSIGNED hwnd),UNSIGNED,PASCAL
      GetPixel(UNSIGNED hdc, SIGNED x, SIGNED y),ULONG,PASCAL
      GetWindowDC(UNSIGNED hwnd),UNSIGNED,PASCAL
      ReleaseDC(UNSIGNED hwnd, UNSIGNED hdc),SIGNED,PASCAL,PROC
      SelectObject(UNSIGNED hdc, UNSIGNED hGDIOBJ),UNSIGNED,PASCAL,PROC

    END
  END


!§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§
! Module Level Data - implicitly PRIVATE
!§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§
OrigClientWndProc &UNSIGNED,THREAD,STATIC                                             ! original subclassed ClientWndProc

! LIFO Queue of windows on this thread that have been subclassed
SubClassedClient  QUEUE,PRE(SubClassedClient),THREAD,STATIC
hWnd                UNSIGNED
WndProc             UNSIGNED
                  END

OrigWindowProc    &UNSIGNED,THREAD,STATIC                                             ! original subclassed ClientWndProc

! Queue of windows on this thread that have been subclassed
SubClassed        QUEUE,PRE(SubClassed),THREAD,STATIC
hWnd                UNSIGNED
WndProc             UNSIGNED
                  END

!§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§
! VitSciControl methods
!§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§

! =======================================================================================
! VitSciControl.Construct
! purpose:  The Construct method is automatically called when the object is instantiated
!           It performs the necessary code to initialize the VitSciControl object.
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.Construct PROCEDURE

szLibraryName    CSTRING(1024)

p                LONG,AUTO

  CODE                                   ! Enter Procedure

  SELF.lContextMenuEvent = EVENT:USER    ! NEW does not set the initial values of the CLASS
  SELF.CtrlDownPosition = -1

  ! the DLL beside the program, never one the working folder or the PATH holds

  szLibraryName = command('0')

  p = len(szLibraryName)

  loop while p > 0 and szLibraryName[p] <> '\'

    p -= 1

  end

  szLibraryName = sub(szLibraryName, 1, p) & 'SciLexer.DLL'

  SELF.bInitialised = FALSE
  p = SetErrorMode(1)                    ! SEM_FAILCRITICALERRORS: a DLL Windows cannot load gives no box, only no editor
  SELF.hLib = LoadLibrary(szLibraryName)
  SetErrorMode(p)

  RETURN                                 ! Exit Procedure


! =======================================================================================
! VitSciControl.Destruct
! purpose:  The Destruct method is an automatic destructor that is called when the object
!           is removed from memory. This ensures that all data allocated by the object is
!           removed from memory.
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.Destruct PROCEDURE

  CODE                                      ! Enter Procedure

  IF SELF.hLib <> 0
     FreeLibrary(SELF.hLib)
     SELF.hLib = 0
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.Init
! purpose:  The Init method initializes the VitSciControl object and returns a value
!           indicating whether it successfully initialised and is ready to proceed.
! inputs :  *WINDOW W - Window control will appear on
!           LONG feq - feq of clarion control to use for positioning and events
!           UNSIGNED id - ID used to identify control
!           BOOL Themed - flag to indicate control is to be XP themed
! returns:  BYTE    Level:Benign if control is initialised
!                   Level:Notify if initialisation failed
! =======================================================================================
VitSciControl.Init PROCEDURE(*WINDOW W, LONG feq, UNSIGNED id, BOOL Themed = 0) !,BYTE,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                                           ! Enter Procedure
  IF SELF.hLib <> 0                                              ! Make sure library got loaded
?    ASSERT(~W &= NULL AND feq <> 0 AND id <> 0)
     IF ~W &= NULL AND feq <> 0 AND id <> 0                      ! Make sure parameters are not null
        SELF.W &= W                                              ! The window the control appears on
        SELF.feq = feq                                           ! Control that will receive notification events
        SELF.hwndRegion = feq{PROP:Handle}                       ! Save window handle to use for positioning
        SELF.id = id                                             ! Save control ID
        SELF.bThemed = Themed                                    ! Save Themed option
        SELF.thread = THREAD()                                   ! Save thread
        SELF.SetAlerts()                                         ! Set alert keys

        ! Subclass the ClientWndProc
        ! note: ClientWndProc may already be subclassed by another instance of the class
        IF OrigClientWndProc &= NULL                             ! if not already subclassed
           SubClassedClient.hWnd = SELF.W{PROP:ClientHandle}
           SubClassedClient.WndProc = SELF.W{PROP:ClientWndProc}
           ADD(SubClassedClient,1)
           OrigClientWndProc &= SubClassedClient.WndProc
           SELF.W{PROP:ClientWndProc} = ADDRESS(ClientWndProc)
        ELSE
           IF SubClassedClient.hWnd <> SELF.W{PROP:ClientHandle} !If different window on same thread
              SubClassedClient.hWnd = SELF.W{PROP:ClientHandle}
              SubClassedClient.WndProc = SELF.W{PROP:ClientWndProc}
              ADD(SubClassedClient,1)
              SELF.W{PROP:ClientWndProc} = ADDRESS(ClientWndProc)
           END
        END
        SELF.bInitialised = TRUE                                 ! Set class initialised flag
     ELSE
        SELF.bInitialised = FALSE                                ! Set class initialised flag
     END
  ELSE
     SELF.bInitialised = FALSE                                   ! Set class initialised flag
  END

  IF SELF.bInitialised                                           ! Set return value
     ReturnValue = Level:Benign                                  !
  ELSE                                                           !
     ReturnValue = Level:Notify                                  !
  END                                                            !

  RETURN(ReturnValue)                                            ! Exit Procedure


! =======================================================================================
! VitSciControl.GetWindowHandle
! purpose:  Return the Window Handle
! inputs :
! outputs:
! returns:  BOOL the Control Hide Property
! =======================================================================================
VitSciControl.GetWindowHandle PROCEDURE()                        !,ULONG,VIRTUAL

ReturnValue ULONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.hWnd
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetHide
! purpose:  Return the Control Hide Property
! inputs :
! outputs:
! returns:  BOOL the Control Hide Property
! =======================================================================================
VitSciControl.GetHide PROCEDURE()           !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.bHide
  ELSE
     ReturnValue = FALSE
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetHide
! purpose:  Set the Control Hide Property
! inputs :  BOOL True to Hide the control window, False to Show
! outputs:  The control window is hidden/shown
! returns:
! =======================================================================================
VitSciControl.SetHide               PROCEDURE(BOOL bHide) !,VIRTUAL                 ! Set Hide Property

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.bHide = bHide
     ShowWindow(SELF.hWnd, CHOOSE(SELF.bHide=TRUE,SW_HIDE,SW_SHOW))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetContextMenuEvent
! purpose:  Get the Context Menu Event Property
! inputs :
! outputs:  The Event that is posted to the window when a WM_CONTEXTMENU event occurs
!           ie when the user right clicks on the control when the control default popup
!           menu has been disabled.
! returns:  LONG - the Event ID that the control uses for context menu notification
! =======================================================================================
VitSciControl.GetContextMenuEvent PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.lContextMenuEvent
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure



! =======================================================================================
! VitSciControl.GetHotSpot
! purpose:  the last hotspot click or Ctrl+click (VitStyle): its position and the keys held, SCMOD_CTRL and the rest
! =======================================================================================
VitSciControl.GetHotSpot  PROCEDURE(*LONG pPos, *LONG pMods) !,VIRTUAL
  CODE
  pPos = SELF.HotSpotClickPosition
  pMods = SELF.HotSpotModifiers
  RETURN

! =======================================================================================
! VitSciControl.TakeClick
! purpose:  the owner has acted on the last Ctrl+click (VitStyle). When that click turns out to be the first half of
!           a double-click, the control does not get the second press: it would be another Ctrl+click, on whatever
!           the first one brought under the mouse
! =======================================================================================
VitSciControl.TakeClick  PROCEDURE() !,VIRTUAL
  CODE
  SELF.CtrlClickTaken = 1
  RETURN

! =======================================================================================
! VitSciControl.GetDwell
! purpose:  where the mouse last rested (VitStyle), as SCN_DWELLSTART gave it: in the control's own pixels
! =======================================================================================
VitSciControl.GetDwell  PROCEDURE(*LONG pX, *LONG pY) !,VIRTUAL
  CODE
  pX = SELF.DwellX
  pY = SELF.DwellY
  RETURN

! =======================================================================================
! VitSciControl.GetMarginClick
! purpose:  the position that starts the line of the last click in a margin that takes clicks (VitStyle)
! =======================================================================================
VitSciControl.GetMarginClick  PROCEDURE() !,LONG,VIRTUAL
  CODE
  RETURN SELF.MarginClickPosition

! =======================================================================================
! VitSciControl.GetMarginKeys
! purpose:  the keys held at the last click in a margin that takes clicks: SCMOD_SHIFT and the rest (VitStyle)
! =======================================================================================
VitSciControl.GetMarginKeys  PROCEDURE() !,LONG,VIRTUAL
  CODE
  RETURN SELF.MarginClickModifiers

! =======================================================================================
! VitSciControl.SetContextMenuEvent
! purpose:  Set the Control Context Menu Event Property
! inputs :  LONG The Event ID to be used for context menu notification
! outputs:  The control context menu notification event is set
! returns:
! =======================================================================================
VitSciControl.SetContextMenuEvent PROCEDURE(LONG lNotifyEvent) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.lContextMenuEvent = lNotifyEvent
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.TakeOpenWindow
! purpose:  Handle the OpenWindow Event
! inputs :
! outputs:
! returns:  BYTE
!           Level:Benign to indicate processing of this event should continue normally
!           Level:Notify to indicate processing is completed for this event
!                                and the ACCEPT loop should CYCLE
!           Level:Fatal to indicate the event could not be processed
!                                and the ACCEPT loop should BREAK
! =======================================================================================
VitSciControl.TakeOpenWindow PROCEDURE !,BYTE,VIRTUAL

ReturnValue BYTE,AUTO
hwndParent  UNSIGNED,AUTO
hInstance   UNSIGNED,AUTO
szClassName CSTRING('Scintilla')

  CODE                                                                        ! Enter Procedure

  IF SELF.bInitialised
     ! Get window size
     SELF.GetWindowRect()

     ! Create the control window
     hWndParent = SELF.W{PROP:ClientHandle}
     hInstance = SYSTEM{PROP:AppInstance}
     IF SELF.bThemed
        SELF.hWnd = CreateWindowEx(WS_EX_WINDOWEDGE,                          |
                                 szClassName,                                 |
                                 ,                                            |
                                 WS_BORDER + WS_CHILD + WS_VISIBLE,           |
                                 SELF.rc.left,                                |
                                 SELF.rc.top,                                 |
                                 SELF.rc.left + SELF.rc.Right,                |
                                 SELF.rc.top + SELF.rc.Bottom,                |
                                 hWndParent,                                  |
                                 SELF.id,                                     |   !Id to use in notification messages
                                 hInstance,                                   |
                                 0)
     ELSE
        SELF.hWnd = CreateWindowEx(WS_EX_CLIENTEDGE,                          |
                                 szClassName,                                 |
                                 ,                                            |
                                 WS_CHILD + WS_VISIBLE,                       |
                                 SELF.rc.left,                                |
                                 SELF.rc.top,                                 |
                                 SELF.rc.left + SELF.rc.Right,                |
                                 SELF.rc.top + SELF.rc.Bottom,                |
                                 hWndParent,                                  |
                                 SELF.id,                                     |   !Id to use in notification messages
                                 hInstance,                                   |
                                 0)
     END

     ! Check for success
     IF SELF.hwnd
        SetWindowPos(SELF.hWnd,HWND_TOP,0,0,0,0,BOR(SWP_NOMOVE,SWP_NOSIZE))
        ! Subclass the WndProc - always (VitStyle): it passes Ctrl+S and Alt+Left/Right back as events
        SubClassed.hWnd = SELF.hwnd
        SubClassed.WndProc = GetWindowLong(SELF.hwnd,GWL_WNDPROC)
        ADD(SubClassed,+SubClassed.hWnd)
        SetWindowLong(SELF.hwnd,GWL_WNDPROC,ADDRESS(WindowProc))

        ! Setup for Direct Call to Scintilla message processing function
        SELF.SciMsgProc = SendMessage(SELF.hWnd, SCI_GETDIRECTFUNCTION, 0, 0)
        SELF.SciMsgPtr  = SendMessage(SELF.hWnd, SCI_GETDIRECTPOINTER, 0, 0)

        ! Store a pointer to ourself in the window USERDATA
        SetWindowLong(SELF.hwnd, GWL_USERDATA, ADDRESS(SELF))

        ! We're good to go
        ReturnValue = Level:Benign
     ELSE
        ! Bummer
        ReturnValue = Level:Fatal
     END

  ELSE                                                                        ! Not initialised
     ReturnValue = Level:Fatal
  END

  RETURN(ReturnValue)                                                         ! Exit Procedure


! =======================================================================================
! VitSciControl.TakeGainFocus
! purpose:  Handle the GainFocus Event
! inputs :
! outputs:
! returns:  BYTE
!           Level:Benign to indicate processing of this event should continue normally
!           Level:Notify to indicate processing is completed for this event
!                                and the ACCEPT loop should CYCLE
!           Level:Fatal to indicate the event could not be processed
!                                and the ACCEPT loop should BREAK
! =======================================================================================
VitSciControl.TakeGainFocus   PROCEDURE !,BYTE,VIRTUAL

ReturnValue BYTE,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.Reset(FALSE)
     ReturnValue = Level:Benign
  ELSE
     ReturnValue = Level:Fatal
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.TakeSized
! purpose:  Handle the Sized Event
! inputs :
! outputs:
! returns:  BYTE
!           Level:Benign to indicate processing of this event should continue normally
!           Level:Notify to indicate processing is completed for this event
!                                and the ACCEPT loop should CYCLE
!           Level:Fatal to indicate the event could not be processed
!                                and the ACCEPT loop should BREAK
! =======================================================================================
VitSciControl.TakeSized   PROCEDURE !,BYTE,VIRTUAL

ReturnValue BYTE,AUTO

  CODE                          ! Enter Procedure

  IF SELF.bInitialised
     SELF.Reset(FALSE)
     ReturnValue = Level:Benign
  ELSE                          ! Not initialised
     ReturnValue = Level:Fatal
  END

  RETURN(ReturnValue)           ! Exit Procedure


! =======================================================================================
! VitSciControl.TakeAlertKey
! purpose:  Handle the AlertKey Event
! inputs :
! outputs:
! returns:  BYTE
!           Level:Benign to indicate processing of this event should continue normally
!           Level:Notify to indicate processing is completed for this event
!                                and the ACCEPT loop should CYCLE
!           Level:Fatal to indicate the event could not be processed
!                                and the ACCEPT loop should BREAK
! =======================================================================================
VitSciControl.TakeAlertKey    PROCEDURE !,BYTE,VIRTUAL

ReturnValue BYTE,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = Level:Benign
  ELSE
     ReturnValue = Level:Fatal
  END

  RETURN(ReturnValue)                       ! Exit Procedure


!================================================================
!  Methods generated from Scintilla.iFace
!================================================================

! =======================================================================================
! VitSciControl.AddText
! purpose:
! inputs :  lLength
!           szText
! outputs:
! returns:
! =======================================================================================
VitSciControl.AddText PROCEDURE(LONG lLength, *CSTRING szText) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_ADDTEXT, lLength, ADDRESS(szText))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AddStyledText
! purpose:
! inputs :  lLength
!           szC
! outputs:
! returns:
! =======================================================================================
VitSciControl.AddStyledText   PROCEDURE(LONG lLength, *CSTRING szC) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_ADDSTYLEDTEXT, lLength, ADDRESS(szC))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.InsertText
! purpose:
! inputs :  lPos
!           szText
! outputs:
! returns:
! =======================================================================================
VitSciControl.InsertText  PROCEDURE(LONG lPos, *CSTRING szText) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_INSERTTEXT, lPos, ADDRESS(szText))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.ClearAll
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.ClearAll    PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CLEARALL, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.ClearDocumentStyle
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.ClearDocumentStyle  PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CLEARDOCUMENTSTYLE, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetLength
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetLength   PROCEDURE()       !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETLENGTH, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetCharAt
! purpose:
! inputs :  lPos
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetCharAt   PROCEDURE(LONG lPos) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETCHARAT, lPos, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetCurrentPos
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetCurrentPos   PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETCURRENTPOS, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetAnchor
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetAnchor   PROCEDURE()       !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETANCHOR, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetStyleAt
! purpose:
! inputs :  lPos
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetStyleAt  PROCEDURE(LONG lPos) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETSTYLEAT, lPos, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.Redo
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.Redo    PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_REDO, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetUndoCollection
! purpose:
! inputs :  bCollectUndo
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetUndoCollection   PROCEDURE(BOOL bCollectUndo) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETUNDOCOLLECTION, bCollectUndo, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SelectAll
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.SelectAll   PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SELECTALL, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetSavePoint
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetSavePoint    PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETSAVEPOINT, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetStyledText
! purpose:
! inputs :
!           tr
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetStyledText   PROCEDURE(*Sci_TextRange tr) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETSTYLEDTEXT, 0, ADDRESS(tr))
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.CanRedo
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.CanRedo PROCEDURE()           !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_CANREDO, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.MarkerLineFromHandle
! purpose:
! inputs :  lHandle
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.MarkerLineFromHandle    PROCEDURE(LONG lHandle) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_MARKERLINEFROMHANDLE, lHandle, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.MarkerDeleteHandle
! purpose:
! inputs :  lHandle
! outputs:
! returns:
! =======================================================================================
VitSciControl.MarkerDeleteHandle  PROCEDURE(LONG lHandle) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MARKERDELETEHANDLE, lHandle, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetUndoCollection
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetUndoCollection   PROCEDURE() !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETUNDOCOLLECTION, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetViewWS
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetViewWS   PROCEDURE()       !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETVIEWWS, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetViewWS
! purpose:
! inputs :  lViewWS
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetViewWS   PROCEDURE(LONG lViewWS) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETVIEWWS, lViewWS, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.PositionFromPoint
! purpose:
! inputs :  lX
!           lY
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.PositionFromPoint   PROCEDURE(LONG lX, LONG lY) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_POSITIONFROMPOINT, lX, lY)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.PositionFromPointClose
! purpose:
! inputs :  lX
!           lY
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.PositionFromPointClose  PROCEDURE(LONG lX, LONG lY) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_POSITIONFROMPOINTCLOSE, lX, lY)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GotoLine
! purpose:
! inputs :  lLine
! outputs:
! returns:
! =======================================================================================
VitSciControl.GotoLine    PROCEDURE(LONG lLine) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_GOTOLINE, lLine, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GotoPos
! purpose:
! inputs :  lPos
! outputs:
! returns:
! =======================================================================================
VitSciControl.GotoPos PROCEDURE(LONG lPos)  !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_GOTOPOS, lPos, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetAnchor
! purpose:
! inputs :  lPosAnchor
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetAnchor   PROCEDURE(LONG lPosAnchor) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETANCHOR, lPosAnchor, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetCurLine
! purpose:
! inputs :  lLength
!           szText
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetCurLine  PROCEDURE(LONG lLength, *CSTRING szText) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETCURLINE, lLength, ADDRESS(szText))
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetEndStyled
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetEndStyled    PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETENDSTYLED, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.ConvertEOLs
! purpose:
! inputs :  lEolMode
! outputs:
! returns:
! =======================================================================================
VitSciControl.ConvertEOLs PROCEDURE(LONG lEolMode) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CONVERTEOLS, lEolMode, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetEOLMode
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetEOLMode  PROCEDURE()       !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETEOLMODE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetEOLMode
! purpose:
! inputs :  lEolMode
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetEOLMode  PROCEDURE(LONG lEolMode) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETEOLMODE, lEolMode, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StartStyling
! purpose:
! inputs :  lPos
!           lMask
! outputs:
! returns:
! =======================================================================================
VitSciControl.StartStyling    PROCEDURE(LONG lPos, LONG lMask) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STARTSTYLING, lPos, lMask)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetStyling
! purpose:
! inputs :  lLength
!           lStyle
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetStyling  PROCEDURE(LONG lLength, LONG lStyle) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETSTYLING, lLength, lStyle)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetBufferedDraw
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetBufferedDraw PROCEDURE()   !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETBUFFEREDDRAW, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetBufferedDraw
! purpose:
! inputs :  bBuffered
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetBufferedDraw PROCEDURE(BOOL bBuffered) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETBUFFEREDDRAW, bBuffered, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetTabWidth
! purpose:
! inputs :  lTabWidth
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetTabWidth PROCEDURE(LONG lTabWidth) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETTABWIDTH, lTabWidth, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetTabWidth
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetTabWidth PROCEDURE()       !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETTABWIDTH, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetCodePage
! purpose:
! inputs :  lCodePage
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetCodePage PROCEDURE(LONG lCodePage) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETCODEPAGE, lCodePage, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetUsePalette
! purpose:
! inputs :  bUsePalette
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetUsePalette   PROCEDURE(BOOL bUsePalette) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETUSEPALETTE, bUsePalette, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.MarkerDefine
! purpose:
! inputs :  lMarkerNumber
!           lMarkerSymbol
! outputs:
! returns:
! =======================================================================================
VitSciControl.MarkerDefine    PROCEDURE(LONG lMarkerNumber, LONG lMarkerSymbol) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MARKERDEFINE, lMarkerNumber, lMarkerSymbol)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.MarkerSetFore
! purpose:
! inputs :  lMarkerNumber
!           lFore
! outputs:
! returns:
! =======================================================================================
VitSciControl.MarkerSetFore   PROCEDURE(LONG lMarkerNumber, LONG lFore) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MARKERSETFORE, lMarkerNumber, lFore)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.MarkerSetBack
! purpose:
! inputs :  lMarkerNumber
!           lBack
! outputs:
! returns:
! =======================================================================================
VitSciControl.MarkerSetBack   PROCEDURE(LONG lMarkerNumber, LONG lBack) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MARKERSETBACK, lMarkerNumber, lBack)
  END

  RETURN                                    ! Exit Procedure

! =======================================================================================
! VitSciControl.MarkerSetBackSelected
! purpose:
! inputs :  lMarkerNumber
!           lBack
! outputs:
! returns:
! =======================================================================================
VitSciControl.MarkerSetBackSelected   PROCEDURE(LONG lMarkerNumber, LONG lBack) !,VIRTUAL
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MARKERSETBACKSELECTED, lMarkerNumber, lBack)
  END

  RETURN

! =======================================================================================
! VitSciControl.MarkerEnableHighlight
! purpose:
! inputs :  enabled
! outputs:
! returns:
! =======================================================================================
VitSciControl.MarkerEnableHighlight   PROCEDURE(BOOL enabled) !,VIRTUAL
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MARKERENABLEHIGHLIGHT, enabled, 0)
  END

  RETURN


! =======================================================================================
! VitSciControl.MarkerAdd
! purpose:
! inputs :  lLine
!           lMarkerNumber
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.MarkerAdd   PROCEDURE(LONG lLine, LONG lMarkerNumber) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_MARKERADD, lLine, lMarkerNumber)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.MarkerDelete
! purpose:
! inputs :  lLine
!           lMarkerNumber
! outputs:
! returns:
! =======================================================================================
VitSciControl.MarkerDelete    PROCEDURE(LONG lLine, LONG lMarkerNumber) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MARKERDELETE, lLine, lMarkerNumber)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.MarkerDeleteAll
! purpose:
! inputs :  lMarkerNumber
! outputs:
! returns:
! =======================================================================================
VitSciControl.MarkerDeleteAll PROCEDURE(LONG lMarkerNumber) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MARKERDELETEALL, lMarkerNumber, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.MarkerGet
! purpose:
! inputs :  lLine
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.MarkerGet   PROCEDURE(LONG lLine) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_MARKERGET, lLine, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.MarkerNext
! purpose:
! inputs :  lLineStart
!           lMarkerMask
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.MarkerNext  PROCEDURE(LONG lLineStart, LONG lMarkerMask) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_MARKERNEXT, lLineStart, lMarkerMask)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.MarkerPrevious
! purpose:
! inputs :  lLineStart
!           lMarkerMask
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.MarkerPrevious  PROCEDURE(LONG lLineStart, LONG lMarkerMask) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_MARKERPREVIOUS, lLineStart, lMarkerMask)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.MarkerDefinePixmap
! purpose:
! inputs :  lMarkerNumber
!           lpXPMData
! outputs:
! returns:
! =======================================================================================
VitSciControl.MarkerDefinePixmap  PROCEDURE(LONG lMarkerNumber, LONG lpXPMData) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MARKERDEFINEPIXMAP, lMarkerNumber, lpXPMData)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.MarkerAddSet
! purpose:
! inputs :  lLine
!           lSet
! outputs:
! returns:
! =======================================================================================
VitSciControl.MarkerAddSet   PROCEDURE(LONG lLine, LONG lSet) !,VIRTUAL
  CODE
  IF SELF.bInitialised
     SELF.SendMessage(SCI_MARKERADDSET, lLine, lSet)
  END

  RETURN


! =======================================================================================
! VitSciControl.MarkerSetAlpha
! purpose:
! inputs :  lMarkerNumber
!           lAlpha
! outputs:
! returns:
! =======================================================================================
VitSciControl.MarkerSetAlpha PROCEDURE(LONG lMarkerNumber, LONG lAlpha) !,VIRTUAL
  CODE
  IF SELF.bInitialised
     SELF.SendMessage(SCI_MARKERSETALPHA, lMarkerNumber, lAlpha)
  END

  RETURN


! =======================================================================================
! VitSciControl.SetMarginTypeN
! purpose:
! inputs :  lMargin
!           lMarginType
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetMarginTypeN  PROCEDURE(LONG lMargin, LONG lMarginType) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETMARGINTYPEN, lMargin, lMarginType)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetMarginTypeN
! purpose:
! inputs :  lMargin
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetMarginTypeN  PROCEDURE(LONG lMargin) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETMARGINTYPEN, lMargin, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetMarginWidthN
! purpose:
! inputs :  lMargin
!           lPixelWidth
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetMarginWidthN PROCEDURE(LONG lMargin, LONG lPixelWidth) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETMARGINWIDTHN, lMargin, lPixelWidth)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetMarginWidthN
! purpose:
! inputs :  lMargin
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetMarginWidthN PROCEDURE(LONG lMargin) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETMARGINWIDTHN, lMargin, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetMarginMaskN
! purpose:
! inputs :  lMargin
!           lMask
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetMarginMaskN  PROCEDURE(LONG lMargin, LONG lMask) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETMARGINMASKN, lMargin, lMask)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetMarginMaskN
! purpose:
! inputs :  lMargin
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetMarginMaskN  PROCEDURE(LONG lMargin) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETMARGINMASKN, lMargin, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetMarginSensitiveN
! purpose:
! inputs :  lMargin
!           bSensitive
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetMarginSensitiveN PROCEDURE(LONG lMargin, BOOL bSensitive) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETMARGINSENSITIVEN, lMargin, bSensitive)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetMarginSensitiveN
! purpose:
! inputs :  lMargin
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetMarginSensitiveN PROCEDURE(LONG lMargin) !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETMARGINSENSITIVEN, lMargin, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetMarginCursorN
! purpose:
! inputs : lMargin
!          lCursor
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetMarginCursorN  PROCEDURE(LONG lMargin, LONG lCursor) !,VIRTUAL

  CODE ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETMARGINCURSORN, lMargin, lCursor)
  END

  RETURN

! =======================================================================================
! VitSciControl.GetMarginCursorN
! purpose:
! inputs : lMargin
! outputs:
! returns: MarginCursorN
! =======================================================================================
VitSciControl.GetMarginCursorN  PROCEDURE(LONG lMargin) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE               ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETMARGINCURSORN, lMargin, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue ! Exit Procedure

! =======================================================================================
! VitSciControl.StyleClearAll
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleClearAll   PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLECLEARALL, 0, 0)
  END

  RETURN                                    ! Exit Procedure

! =======================================================================================
! VitSciControl.StyleSetFore
! purpose:
! inputs :  lStyle
!           lFore
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleSetFore    PROCEDURE(LONG lStyle, LONG lFore) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLESETFORE, lStyle, lFore)
  END

  RETURN                                    ! Exit Procedure

! =======================================================================================
! VitSciControl.StyleGetFore
! purpose:
! inputs :  lStyle
! outputs:  lFore
! returns:
! =======================================================================================
VitSciControl.StyleGetFore    PROCEDURE(LONG lStyle) !LONG,VIRTUAL
ReturnValue    LONG,AUTO

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_STYLEGETFORE, lStyle, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure

! =======================================================================================
! VitSciControl.StyleSetBack
! purpose:
! inputs :  lStyle
!           lBack
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleSetBack    PROCEDURE(LONG lStyle, LONG lBack) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLESETBACK, lStyle, lBack)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleGetBack
! purpose:
! inputs :  lStyle
! outputs:  lBack
! returns:
! =======================================================================================
VitSciControl.StyleGetBack    PROCEDURE(LONG lStyle) !LONG,VIRTUAL
ReturnValue    LONG,AUTO

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_STYLEGETBACK, lStyle, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleSetBold
! purpose:
! inputs :  lStyle
!           bBold
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleSetBold    PROCEDURE(LONG lStyle, BOOL bBold) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLESETBOLD, lStyle, bBold)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleGetBold
! purpose:
! inputs :  lStyle
! outputs:  bold
! returns:
! =======================================================================================
VitSciControl.StyleGetBold    PROCEDURE(LONG lStyle) !LONG,VIRTUAL
ReturnValue    BOOL,AUTO

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_STYLEGETBOLD, lStyle, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleSetItalic
! purpose:
! inputs :  lStyle
!           bItalic
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleSetItalic  PROCEDURE(LONG lStyle, BOOL bItalic) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLESETITALIC, lStyle, bItalic)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleGetItalic
! purpose:
! inputs :  lStyle
! outputs:  italic
! returns:
! =======================================================================================
VitSciControl.StyleGetItalic  PROCEDURE(LONG lStyle) !LONG,VIRTUAL
ReturnValue    BOOL,AUTO

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_STYLEGETITALIC, lStyle, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleSetSize
! purpose:
! inputs :  lStyle
!           lSizePoints
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleSetSize    PROCEDURE(LONG lStyle, LONG lSizePoints) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLESETSIZE, lStyle, lSizePoints)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleGetSize
! purpose:
! inputs :  lStyle
! outputs:  Font Size
! returns:
! =======================================================================================
VitSciControl.StyleGetSize    PROCEDURE(LONG lStyle) !LONG,VIRTUAL
ReturnValue    LONG,AUTO

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_STYLEGETSIZE, lStyle, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleSetFont
! purpose:
! inputs :  lStyle
!           szFontName
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleSetFont    PROCEDURE(LONG lStyle, *CSTRING szFontName) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLESETFONT, lStyle, ADDRESS(szFontName))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleGetFont
! purpose:
! inputs :  lStyle
!           szFontName
! outputs:  szFontName
! returns:
! =======================================================================================
VitSciControl.StyleGetFont    PROCEDURE(LONG lStyle, *CSTRING szFontName) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLEGETFONT, lStyle, ADDRESS(szFontName))
  ELSE
     szFontName = ''
  END

  RETURN                                    ! Exit Procedure

! =======================================================================================
! VitSciControl.StyleSetEOLFilled
! purpose:
! inputs :  lStyle
!           bFilled
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleSetEOLFilled   PROCEDURE(LONG lStyle, BOOL bFilled) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLESETEOLFILLED, lStyle, bFilled)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleGetEOLFilled
! purpose:
! inputs :  lStyle
! outputs:  EOL Filled
! returns:
! =======================================================================================
VitSciControl.StyleGetEOLFilled  PROCEDURE(LONG lStyle) !LONG,VIRTUAL
ReturnValue    BOOL,AUTO

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_STYLEGETEOLFILLED, lStyle, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleResetDefault
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleResetDefault   PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLERESETDEFAULT, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleSetUnderline
! purpose:
! inputs :  lStyle
!           bUnderline
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleSetUnderline   PROCEDURE(LONG lStyle, BOOL bUnderline) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLESETUNDERLINE, lStyle, bUnderline)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleGetUnderline
! purpose:
! inputs :  lStyle
! outputs:  Underline
! returns:
! =======================================================================================
VitSciControl.StyleGetUnderline  PROCEDURE(LONG lStyle) !LONG,VIRTUAL
ReturnValue    BOOL,AUTO

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_STYLEGETUNDERLINE, lStyle, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleSetCase
! purpose:
! inputs :  lStyle
!           lCaseForce
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleSetCase    PROCEDURE(LONG lStyle, LONG lCaseForce) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLESETCASE, lStyle, lCaseForce)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleGetCase
! purpose:
! inputs :  lStyle
! outputs:  Case
! returns:
! =======================================================================================
VitSciControl.StyleGetCase  PROCEDURE(LONG lStyle) !LONG,VIRTUAL
ReturnValue    LONG,AUTO

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_STYLEGETCASE, lStyle, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleSetSizeFractional
! purpose:  Set the size of characters of a style. Size is in points multiplied by 100.
! inputs :  lStyle
!           lSize
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleSetSizeFractional  PROCEDURE(LONG lStyle, LONG lSize) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLESETSIZEFRACTIONAL, lStyle, lSize)
  END

  RETURN                                    ! Exit Procedure

! =======================================================================================
! VitSciControl.StyleGetSizeFractional
! purpose:  Get the size of characters of a style in points multiplied by 100
! inputs :  lStyle
! outputs:
! returns:  lSize
! =======================================================================================
VitSciControl.StyleGetSizeFractional  PROCEDURE(LONG lStyle) !,LONG,VIRTUAL
ReturnValue    LONG,AUTO

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_STYLEGETSIZEFRACTIONAL, lStyle, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleSetWeight
! purpose:
! inputs :  lStyle
!           lWeight
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleSetWeight PROCEDURE(LONG lStyle, LONG lWeight) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLESETWEIGHT, lStyle, lWeight)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleGetWeight
! purpose:
! inputs :  lStyle
! outputs:
! returns:  weight
! =======================================================================================
VitSciControl.StyleGetWeight PROCEDURE(LONG lStyle) !,LONG,VIRTUAL
ReturnValue    LONG,AUTO

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_STYLEGETWEIGHT, lStyle, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleSetCharacterSet
! purpose:
! inputs :  lStyle
!           lCharacterSet
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleSetCharacterSet    PROCEDURE(LONG lStyle, LONG lCharacterSet) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLESETCHARACTERSET, lStyle, lCharacterSet)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleGetCharacterSet
! purpose:
! inputs :  lStyle
! outputs:  CharacterSet
! returns:
! =======================================================================================
VitSciControl.StyleGetCharacterSet  PROCEDURE(LONG lStyle) !LONG,VIRTUAL
ReturnValue    LONG,AUTO

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_STYLEGETCHARACTERSET, lStyle, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleSetHotSpot
! purpose:
! inputs :  lStyle
!           bHotspot
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleSetHotSpot PROCEDURE(LONG lStyle, BOOL bHotspot) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLESETHOTSPOT, lStyle, bHotspot)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleGetHotSpot
! purpose:
! inputs :  lStyle
! outputs:  HotSpot
! returns:
! =======================================================================================
VitSciControl.StyleGetHotSpot  PROCEDURE(LONG lStyle) !LONG,VIRTUAL
ReturnValue    BOOL,AUTO

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_STYLEGETHOTSPOT, lStyle, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.SetSelFore
! purpose:
! inputs :  bUseSetting
!           lFore
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetSelFore  PROCEDURE(BOOL bUseSetting, LONG lFore) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETSELFORE, bUseSetting, lFore)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetSelBack
! purpose:
! inputs :  bUseSetting
!           lBack
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetSelBack  PROCEDURE(BOOL bUseSetting, LONG lBack) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETSELBACK, bUseSetting, lBack)
  END

  RETURN                                    ! Exit Procedure




! =======================================================================================
! VitSciControl.GetSelAlpha
! purpose:  Get the alpha of the selection.
! inputs :
! outputs:
! returns:  lAlpha
! =======================================================================================
VitSciControl.GetSelAlpha PROCEDURE() !,LONG,VIRTUAL
ReturnValue    LONG,AUTO

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETSELALPHA, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.SetSelAlpha
! purpose:  Set the alpha of the selection.
! inputs :  lAlpha
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetSelAlpha PROCEDURE(LONG lAlpha) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETSELALPHA, lAlpha, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetSelEOLFilled
! purpose:  Is the selection end of line filled?
! inputs :
! outputs:
! returns:  bFilled
! =======================================================================================
VitSciControl.GetSelEOLFilled   PROCEDURE() !,BOOL,VIRTUAL

ReturnValue    BOOL,AUTO                    ! AutoCheck: was BOOL(FALSE) - set before it is read, so that starting value is never used

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETSELEOLFILLED, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.SetSelEOLFilled
! purpose:  Set the selection to have its end of line filled or not.
! inputs :  bFilled
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetSelEOLFilled   PROCEDURE(BOOL bFilled) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETSELEOLFILLED, bFilled, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetCaretFore
! purpose:
! inputs :  lFore
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetCaretFore    PROCEDURE(LONG lFore) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETCARETFORE, lFore, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AssignCmdKey
! purpose:
! inputs :  lKm
!           lMsg
! outputs:
! returns:
! =======================================================================================
VitSciControl.AssignCmdKey    PROCEDURE(LONG lKm, LONG lMsg) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_ASSIGNCMDKEY, lKm, lMsg)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.ClearCmdKey
! purpose:
! inputs :  lKm
! outputs:
! returns:
! =======================================================================================
VitSciControl.ClearCmdKey PROCEDURE(LONG lKm) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CLEARCMDKEY, lKm, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.ClearAllCmdKeys
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.ClearAllCmdKeys PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CLEARALLCMDKEYS, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetStylingEx
! purpose:
! inputs :  lLength
!           szStyles
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetStylingEx    PROCEDURE(LONG lLength, *CSTRING szStyles) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETSTYLINGEX, lLength, ADDRESS(szStyles))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleSetVisible
! purpose:
! inputs :  lStyle
!           bVisible
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleSetVisible PROCEDURE(LONG lStyle, BOOL bVisible) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLESETVISIBLE, lStyle, bVisible)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleGetVisible
! purpose:
! inputs :  lStyle
! outputs:
! returns:  Visible
! =======================================================================================
VitSciControl.StyleGetVisible  PROCEDURE(LONG lStyle) !LONG,VIRTUAL
ReturnValue    BOOL,AUTO

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_STYLEGETVISIBLE, lStyle, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.GetCaretPeriod
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetCaretPeriod  PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETCARETPERIOD, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetCaretPeriod
! purpose:
! inputs :  lPeriodMilliseconds
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetCaretPeriod  PROCEDURE(LONG lPeriodMilliseconds) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETCARETPERIOD, lPeriodMilliseconds, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetWordChars
! purpose:
! inputs :
!           szCharacters
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetWordChars    PROCEDURE(*CSTRING szCharacters) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETWORDCHARS, 0, ADDRESS(szCharacters))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.BeginUndoAction
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.BeginUndoAction PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_BEGINUNDOACTION, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.EndUndoAction
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.EndUndoAction   PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_ENDUNDOACTION, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.IndicSetStyle
! purpose:
! inputs :  lIndic
!           lStyle
! outputs:
! returns:
! =======================================================================================
VitSciControl.IndicSetStyle   PROCEDURE(LONG lIndic, LONG lStyle) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_INDICSETSTYLE, lIndic, lStyle)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.IndicGetStyle
! purpose:
! inputs :  lIndic
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.IndicGetStyle   PROCEDURE(LONG lIndic) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_INDICGETSTYLE, lIndic, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.IndicSetFore
! purpose:
! inputs :  lIndic
!           lFore
! outputs:
! returns:
! =======================================================================================
VitSciControl.IndicSetFore    PROCEDURE(LONG lIndic, LONG lFore) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_INDICSETFORE, lIndic, lFore)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.IndicGetFore
! purpose:
! inputs :  lIndic
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.IndicGetFore    PROCEDURE(LONG lIndic) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_INDICGETFORE, lIndic, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.IndicSetUnder
! purpose:  Set an indicator to draw under text or over(default).
! inputs :  lIndic
!           bUnder
! outputs:
! returns:
! =======================================================================================
VitSciControl.IndicSetUnder  PROCEDURE(LONG lIndic, BOOL bUnder) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_INDICSETUNDER, lIndic, bUnder)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.IndicGetUnder
! purpose:  Retrieve whether indicator drawn under or over text.
! inputs :  lIndic
! outputs:
! returns:  bUnder
! =======================================================================================
VitSciControl.IndicGetUnder  PROCEDURE(LONG lIndic) !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_INDICGETUNDER, lIndic, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.SetWhitespaceFore
! purpose:
! inputs :  bUseSetting
!           lFore
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetWhitespaceFore   PROCEDURE(BOOL bUseSetting, LONG lFore) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETWHITESPACEFORE, bUseSetting, lFore)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetWhitespaceBack
! purpose:
! inputs :  bUseSetting
!           lBack
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetWhitespaceBack   PROCEDURE(BOOL bUseSetting, LONG lBack) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETWHITESPACEBACK, bUseSetting, lBack)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetWhitespaceSize
! purpose:  Set the size of the dots used to mark space characters.
! inputs :  lSize
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetWhitespaceSize PROCEDURE(LONG lSize) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETWHITESPACESIZE, lSize, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetWhitespaceSize
! purpose:  Get the size of the dots used to mark space characters.
! inputs :
! outputs:
! returns:  WhitespaceSize
! =======================================================================================
VitSciControl.GetWhitespaceSize PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETWHITESPACESIZE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.SetStyleBits
! purpose:
! inputs :  lBits
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetStyleBits    PROCEDURE(LONG lBits) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETSTYLEBITS, lBits, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetStyleBits
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetStyleBits    PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETSTYLEBITS, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetLineState
! purpose:
! inputs :  lLine
!           lState
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetLineState    PROCEDURE(LONG lLine, LONG lState) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETLINESTATE, lLine, lState)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetLineState
! purpose:
! inputs :  lLine
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetLineState    PROCEDURE(LONG lLine) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETLINESTATE, lLine, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetMaxLineState
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetMaxLineState PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETMAXLINESTATE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetCaretLineVisible
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetCaretLineVisible PROCEDURE() !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETCARETLINEVISIBLE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetCaretLineVisible
! purpose:
! inputs :  bShow
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetCaretLineVisible PROCEDURE(BOOL bShow) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETCARETLINEVISIBLE, bShow, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetCaretLineBack
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetCaretLineBack    PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETCARETLINEBACK, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetCaretLineBack
! purpose:
! inputs :  lBack
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetCaretLineBack    PROCEDURE(LONG lBack) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETCARETLINEBACK, lBack, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StyleSetChangeable
! purpose:
! inputs :  lStyle
!           bChangeable
! outputs:
! returns:
! =======================================================================================
VitSciControl.StyleSetChangeable  PROCEDURE(LONG lStyle, BOOL bChangeable) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STYLESETCHANGEABLE, lStyle, bChangeable)
  END

  RETURN                                    ! Exit Procedure

! =======================================================================================
! VitSciControl.StyleGetChangeable
! purpose:  Get is a style changeable or not (read only).
!           Experimental feature, currently buggy.
! inputs :  lStyle
! outputs:
! returns:  Changeable
! =======================================================================================
VitSciControl.StyleGetChangeable  PROCEDURE(LONG lStyle) !LONG,VIRTUAL
ReturnValue    BOOL,AUTO

  CODE                ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_STYLEGETCHANGEABLE, lStyle, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN  ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCShow
! purpose:
! inputs :  lLenEntered
!           szItemList
! outputs:
! returns:
! =======================================================================================
VitSciControl.AutoCShow   PROCEDURE(LONG lLenEntered, *CSTRING szItemList) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AUTOCSHOW, lLenEntered, ADDRESS(szItemList))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCCancel
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.AutoCCancel PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AUTOCCANCEL, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCActive
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.AutoCActive PROCEDURE()       !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AUTOCACTIVE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCPosStart
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.AutoCPosStart   PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AUTOCPOSSTART, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCComplete
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.AutoCComplete   PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AUTOCCOMPLETE, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCStops
! purpose:
! inputs :
!           szCharacterSet
! outputs:
! returns:
! =======================================================================================
VitSciControl.AutoCStops  PROCEDURE(*CSTRING szCharacterSet) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AUTOCSTOPS, 0, ADDRESS(szCharacterSet))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCSetSeparator
! purpose:
! inputs :  lSeparatorCharacter
! outputs:
! returns:
! =======================================================================================
VitSciControl.AutoCSetSeparator   PROCEDURE(LONG lSeparatorCharacter) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AUTOCSETSEPARATOR, lSeparatorCharacter, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCGetSeparator
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.AutoCGetSeparator   PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AUTOCGETSEPARATOR, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCSelect
! purpose:
! inputs :
!           szText
! outputs:
! returns:
! =======================================================================================
VitSciControl.AutoCSelect PROCEDURE(*CSTRING szText) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AUTOCSELECT, 0, ADDRESS(szText))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCSetCancelAtStart
! purpose:
! inputs :  bCancel
! outputs:
! returns:
! =======================================================================================
VitSciControl.AutoCSetCancelAtStart   PROCEDURE(BOOL bCancel) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AUTOCSETCANCELATSTART, bCancel, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCGetCancelAtStart
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.AutoCGetCancelAtStart   PROCEDURE() !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AUTOCGETCANCELATSTART, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCSetFillUps
! purpose:
! inputs :
!           szCharacterSet
! outputs:
! returns:
! =======================================================================================
VitSciControl.AutoCSetFillUps PROCEDURE(*CSTRING szCharacterSet) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AUTOCSETFILLUPS, 0, ADDRESS(szCharacterSet))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCSetChooseSingle
! purpose:
! inputs :  bChooseSingle
! outputs:
! returns:
! =======================================================================================
VitSciControl.AutoCSetChooseSingle    PROCEDURE(BOOL bChooseSingle) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AUTOCSETCHOOSESINGLE, bChooseSingle, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCGetChooseSingle
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.AutoCGetChooseSingle    PROCEDURE() !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AUTOCGETCHOOSESINGLE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCSetIgnoreCase
! purpose:
! inputs :  bIgnoreCase
! outputs:
! returns:
! =======================================================================================
VitSciControl.AutoCSetIgnoreCase  PROCEDURE(BOOL bIgnoreCase) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AUTOCSETIGNORECASE, bIgnoreCase, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCGetIgnoreCase
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.AutoCGetIgnoreCase  PROCEDURE() !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AUTOCGETIGNORECASE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.UserListShow
! purpose:
! inputs :  lListType
!           szItemList
! outputs:
! returns:
! =======================================================================================
VitSciControl.UserListShow    PROCEDURE(LONG lListType, *CSTRING szItemList) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_USERLISTSHOW, lListType, ADDRESS(szItemList))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCSetAutoHide
! purpose:
! inputs :  bAutoHide
! outputs:
! returns:
! =======================================================================================
VitSciControl.AutoCSetAutoHide    PROCEDURE(BOOL bAutoHide) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AUTOCSETAUTOHIDE, bAutoHide, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCGetAutoHide
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.AutoCGetAutoHide    PROCEDURE() !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AUTOCGETAUTOHIDE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCSetDropRestOfWord
! purpose:
! inputs :  bDropRestOfWord
! outputs:
! returns:
! =======================================================================================
VitSciControl.AutoCSetDropRestOfWord  PROCEDURE(BOOL bDropRestOfWord) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AUTOCSETDROPRESTOFWORD, bDropRestOfWord, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCGetDropRestOfWord
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.AutoCGetDropRestOfWord  PROCEDURE() !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AUTOCGETDROPRESTOFWORD, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.RegisterImage
! purpose:
! inputs :  lType
!           szXpmData
! outputs:
! returns:
! =======================================================================================
VitSciControl.RegisterImage   PROCEDURE(LONG lType, LONG lpXpmData) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_REGISTERIMAGE, lType, lpXpmData)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.ClearRegisteredImages
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.ClearRegisteredImages   PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CLEARREGISTEREDIMAGES, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCGetTypeSeparator
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.AutoCGetTypeSeparator   PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AUTOCGETTYPESEPARATOR, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCSetTypeSeparator
! purpose:
! inputs :  lSeparatorCharacter
! outputs:
! returns:
! =======================================================================================
VitSciControl.AutoCSetTypeSeparator   PROCEDURE(LONG lSeparatorCharacter) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AUTOCSETTYPESEPARATOR, lSeparatorCharacter, 0)
  END

  RETURN                                    ! Exit Procedure






! =======================================================================================
! VitSciControl.AutoCSetMaxWidth
! purpose:  Set the maximum width, in characters, of auto-completion and user lists.
!           Set to 0 to autosize to fit longest item, which is the default.
! inputs :  lCharacterCount
! outputs:
! returns:
! =======================================================================================
VitSciControl.AutoCSetMaxWidth  PROCEDURE(LONG lCharacterCount) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AUTOCSETMAXWIDTH, lCharacterCount, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCGetMaxWidth
! purpose:  Get the maximum width, in characters, of auto-completion and user lists.
! inputs :
! outputs:
! returns:  lCharacterCount
! =======================================================================================
VitSciControl.AutoCGetMaxWidth  PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AUTOCGETMAXWIDTH, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCSetMaxHeight
! purpose:  Set the maximum height, in rows, of auto-completion and user lists.
!           The default is 5 rows.
! inputs :  lRowCount
! outputs:
! returns:
! =======================================================================================
VitSciControl.AutoCSetMaxHeight PROCEDURE(LONG lRowCount) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AUTOCSETMAXHEIGHT, lRowCount, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.AutoCGetMaxHeight
! purpose:  Get the maximum height, in rows, of auto-completion and user lists.
! inputs :
! outputs:
! returns:  lRowCount
! =======================================================================================
VitSciControl.AutoCGetMaxHeight PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AUTOCGETMAXHEIGHT, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetIndent
! purpose:
! inputs :  lIndentSize
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetIndent   PROCEDURE(LONG lIndentSize) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETINDENT, lIndentSize, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetIndent
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetIndent   PROCEDURE()       !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETINDENT, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetUseTabs
! purpose:
! inputs :  bUseTabs
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetUseTabs  PROCEDURE(BOOL bUseTabs) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETUSETABS, bUseTabs, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetUseTabs
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetUseTabs  PROCEDURE()       !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETUSETABS, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetLineIndentation
! purpose:
! inputs :  lLine
!           lIndentSize
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetLineIndentation  PROCEDURE(LONG lLine, LONG lIndentSize) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETLINEINDENTATION, lLine, lIndentSize)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetLineIndentation
! purpose:
! inputs :  lLine
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetLineIndentation  PROCEDURE(LONG lLine) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETLINEINDENTATION, lLine, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetLineIndentPosition
! purpose:
! inputs :  lLine
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetLineIndentPosition   PROCEDURE(LONG lLine) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETLINEINDENTPOSITION, lLine, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetColumn
! purpose:
! inputs :  lPos
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetColumn   PROCEDURE(LONG lPos) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETCOLUMN, lPos, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetHScrollBar
! purpose:
! inputs :  bShow
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetHScrollBar   PROCEDURE(BOOL bShow) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETHSCROLLBAR, bShow, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetHScrollBar
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetHScrollBar   PROCEDURE()   !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETHSCROLLBAR, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetIndentationGuides
! purpose:
! inputs :  bShow
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetIndentationGuides    PROCEDURE(BOOL bShow) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETINDENTATIONGUIDES, bShow, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetIndentationGuides
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetIndentationGuides    PROCEDURE() !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETINDENTATIONGUIDES, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetHighlightGuide
! purpose:
! inputs :  lColumn
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetHighlightGuide   PROCEDURE(LONG lColumn) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETHIGHLIGHTGUIDE, lColumn, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetHighlightGuide
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetHighlightGuide   PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETHIGHLIGHTGUIDE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetLineEndPosition
! purpose:
! inputs :  lLine
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetLineEndPosition  PROCEDURE(LONG lLine) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETLINEENDPOSITION, lLine, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetCodePage
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetCodePage PROCEDURE()       !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETCODEPAGE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetCaretFore
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetCaretFore    PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETCARETFORE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetUsePalette
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetUsePalette   PROCEDURE()   !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETUSEPALETTE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetReadOnly
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetReadOnly PROCEDURE()       !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETREADONLY, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetCurrentPos
! purpose:
! inputs :  lPos
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetCurrentPos   PROCEDURE(LONG lPos) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETCURRENTPOS, lPos, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetSelectionStart
! purpose:
! inputs :  lPos
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetSelectionStart   PROCEDURE(LONG lPos) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETSELECTIONSTART, lPos, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetSelectionStart
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetSelectionStart   PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETSELECTIONSTART, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetSelectionEnd
! purpose:
! inputs :  lPos
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetSelectionEnd PROCEDURE(LONG lPos) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETSELECTIONEND, lPos, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetSelectionEnd
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetSelectionEnd PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETSELECTIONEND, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetEmptySelection
! purpose:  Set caret to a position, while removing any existing selection.
! inputs :  lPos
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetEmptySelection PROCEDURE(LONG lPos) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETEMPTYSELECTION, lPos, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetPrintMagnification
! purpose:
! inputs :  lMagnification
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetPrintMagnification   PROCEDURE(LONG lMagnification) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETPRINTMAGNIFICATION, lMagnification, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetPrintMagnification
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetPrintMagnification   PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETPRINTMAGNIFICATION, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetPrintColourMode
! purpose:
! inputs :  lMode
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetPrintColourMode  PROCEDURE(LONG lMode) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETPRINTCOLOURMODE, lMode, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetPrintColourMode
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetPrintColourMode  PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETPRINTCOLOURMODE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.FindText
! purpose:
! inputs :  lFlags
!           ft
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.FindText    PROCEDURE(LONG lFlags, *findtext ft) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_FINDTEXT, lFlags, ADDRESS(ft))
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.FormatRange
! purpose:
! inputs :  bDraw
!           fr
! outputs:
! returns:
! =======================================================================================
VitSciControl.FormatRange PROCEDURE(BOOL bDraw, *Sci_RangeToFormat fr) !,LONG,PROC,VIRTUAL

ReturnValue LONG(0)

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_FORMATRANGE, bDraw, ADDRESS(fr))
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.GetFirstVisibleLine
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetFirstVisibleLine PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETFIRSTVISIBLELINE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetLine
! purpose:
! inputs :  lLine
!           szText
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetLine PROCEDURE(LONG lLine, *CSTRING szText) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETLINE, lLine, ADDRESS(szText))
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetLineCount
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetLineCount    PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETLINECOUNT, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetMarginLeft
! purpose:
! inputs :
!           lPixelWidth
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetMarginLeft   PROCEDURE(LONG lPixelWidth) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETMARGINLEFT, 0, lPixelWidth)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetMarginLeft
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetMarginLeft   PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETMARGINLEFT, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetMarginRight
! purpose:
! inputs :
!           lPixelWidth
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetMarginRight  PROCEDURE(LONG lPixelWidth) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETMARGINRIGHT, 0, lPixelWidth)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetMarginRight
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetMarginRight  PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETMARGINRIGHT, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetModify
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetModify   PROCEDURE()       !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETMODIFY, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetSel
! purpose:
! inputs :  lStart
!           lEnd
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetSel  PROCEDURE(LONG lStart, LONG lEnd) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETSEL, lStart, lEnd)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetSelText
! purpose:
! inputs :
!           szText
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetSelText  PROCEDURE(*CSTRING szText) !,LONG,VIRTUAL,PROC

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETSELTEXT, 0, ADDRESS(szText))
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetTextRange
! purpose:
! inputs :
!           tr
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetTextRange    PROCEDURE(*Sci_TextRange tr) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETTEXTRANGE, 0, ADDRESS(tr))
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.HideSelection
! purpose:
! inputs :  bNormal
! outputs:
! returns:
! =======================================================================================
VitSciControl.HideSelection   PROCEDURE(BOOL bNormal) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_HIDESELECTION, bNormal, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.PointXFromPosition
! purpose:
! inputs :
!           lPos
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.PointXFromPosition  PROCEDURE(LONG lPos) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_POINTXFROMPOSITION, 0, lPos)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.PointYFromPosition
! purpose:
! inputs :
!           lPos
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.PointYFromPosition  PROCEDURE(LONG lPos) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_POINTYFROMPOSITION, 0, lPos)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.LineFromPosition
! purpose:
! inputs :  lPos
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.LineFromPosition    PROCEDURE(LONG lPos) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_LINEFROMPOSITION, lPos, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.PositionFromLine
! purpose:
! inputs :  lLine
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.PositionFromLine    PROCEDURE(LONG lLine) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_POSITIONFROMLINE, lLine, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.LineScroll
! purpose:
! inputs :  lColumns
!           lLines
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineScroll  PROCEDURE(LONG lColumns, LONG lLines) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINESCROLL, lColumns, lLines)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.ScrollCaret
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.ScrollCaret PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SCROLLCARET, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.ReplaceSel
! purpose:
! inputs :
!           szText
! outputs:
! returns:
! =======================================================================================
VitSciControl.ReplaceSel  PROCEDURE(*CSTRING szText) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_REPLACESEL, 0, ADDRESS(szText))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetReadOnly
! purpose:
! inputs :  bReadOnly
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetReadOnly PROCEDURE(BOOL bReadOnly) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETREADONLY, bReadOnly, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl._Null
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl._Null   PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_NULL, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.CanPaste
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.CanPaste    PROCEDURE()       !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_CANPASTE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.CanUndo
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.CanUndo PROCEDURE()           !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_CANUNDO, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.EmptyUndoBuffer
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.EmptyUndoBuffer PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_EMPTYUNDOBUFFER, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.Undo
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.Undo    PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_UNDO, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.Cut
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.Cut PROCEDURE()               !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CUT, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.Copy
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.Copy    PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_COPY, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.Paste
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.Paste   PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_PASTE, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetText
! purpose:
! inputs :
!           szText
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetText PROCEDURE(*CSTRING szText) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETTEXT, 0, ADDRESS(szText))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetText
! purpose:
! inputs :  lLength
!           szText
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetText PROCEDURE(LONG lLength, *CSTRING szText) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETTEXT, lLength, ADDRESS(szText))
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetTextLength
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetTextLength   PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETTEXTLENGTH, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetDirectFunction
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetDirectFunction   PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETDIRECTFUNCTION, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetDirectPointer
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetDirectPointer    PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETDIRECTPOINTER, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetOvertype
! purpose:
! inputs :  bOvertype
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetOvertype PROCEDURE(BOOL bOvertype) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETOVERTYPE, bOvertype, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetOvertype
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetOvertype PROCEDURE()       !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETOVERTYPE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetCaretWidth
! purpose:
! inputs :  lPixelWidth
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetCaretWidth   PROCEDURE(LONG lPixelWidth) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETCARETWIDTH, lPixelWidth, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetCaretWidth
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetCaretWidth   PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETCARETWIDTH, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetTargetStart
! purpose:
! inputs :  lPos
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetTargetStart  PROCEDURE(LONG lPos) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETTARGETSTART, lPos, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetTargetStart
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetTargetStart  PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETTARGETSTART, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetTargetEnd
! purpose:
! inputs :  lPos
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetTargetEnd    PROCEDURE(LONG lPos) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETTARGETEND, lPos, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetTargetEnd
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetTargetEnd    PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETTARGETEND, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.ReplaceTarget
! purpose:
! inputs :  lLength
!           szText
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.ReplaceTarget   PROCEDURE(LONG lLength, *CSTRING szText) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_REPLACETARGET, lLength, ADDRESS(szText))
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.ReplaceTargetRE
! purpose:
! inputs :  lLength
!           szText
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.ReplaceTargetRE PROCEDURE(LONG lLength, *CSTRING szText) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_REPLACETARGETRE, lLength, ADDRESS(szText))
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SearchInTarget
! purpose:
! inputs :  lLength
!           szText
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.SearchInTarget  PROCEDURE(LONG lLength, *CSTRING szText) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_SEARCHINTARGET, lLength, ADDRESS(szText))
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetSearchFlags
! purpose:
! inputs :  lFlags
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetSearchFlags  PROCEDURE(LONG lFlags) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETSEARCHFLAGS, lFlags, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetSearchFlags
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetSearchFlags  PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETSEARCHFLAGS, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.CallTipShow
! purpose:
! inputs :  lPos
!           szDefinition
! outputs:
! returns:
! =======================================================================================
VitSciControl.CallTipShow PROCEDURE(LONG lPos, *CSTRING szDefinition) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CALLTIPSHOW, lPos, ADDRESS(szDefinition))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.CallTipCancel
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.CallTipCancel   PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CALLTIPCANCEL, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.CallTipActive
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.CallTipActive   PROCEDURE()   !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_CALLTIPACTIVE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.CallTipPosStart
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.CallTipPosStart PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_CALLTIPPOSSTART, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.CallTipSetHlt
! purpose:
! inputs :  lStart
!           lEnd
! outputs:
! returns:
! =======================================================================================
VitSciControl.CallTipSetHlt   PROCEDURE(LONG lStart, LONG lEnd) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CALLTIPSETHLT, lStart, lEnd)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.CallTipSetBack
! purpose:
! inputs :  lBack
! outputs:
! returns:
! =======================================================================================
VitSciControl.CallTipSetBack  PROCEDURE(LONG lBack) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CALLTIPSETBACK, lBack, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.CallTipSetFore
! purpose:
! inputs :  lFore
! outputs:
! returns:
! =======================================================================================
VitSciControl.CallTipSetFore  PROCEDURE(LONG lFore) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CALLTIPSETFORE, lFore, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.CallTipSetForeHlt
! purpose:
! inputs :  lFore
! outputs:
! returns:
! =======================================================================================
VitSciControl.CallTipSetForeHlt   PROCEDURE(LONG lFore) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CALLTIPSETFOREHLT, lFore, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.CallTipUseStyle
! purpose:  Enable use of STYLE_CALLTIP and set call tip tab size in pixels.
! inputs :  lTabSize
! outputs:
! returns:
! =======================================================================================
VitSciControl.CallTipUseStyle   PROCEDURE(LONG lTabSize) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CALLTIPUSESTYLE, lTabSize, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.CallTipSetPosition
! purpose:  Set position of calltip, above or below text.
! inputs :  bAbove
! outputs:
! returns:
! =======================================================================================
VitSciControl.CallTipSetPosition   PROCEDURE(BOOL bAbove) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CALLTIPSETPOSITION, bAbove, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.VisibleFromDocLine
! purpose:
! inputs :  lLine
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.VisibleFromDocLine  PROCEDURE(LONG lLine) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_VISIBLEFROMDOCLINE, lLine, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.DocLineFromVisible
! purpose:
! inputs :  lLineDisplay
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.DocLineFromVisible  PROCEDURE(LONG lLineDisplay) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_DOCLINEFROMVISIBLE, lLineDisplay, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.WrapCount
! purpose:  The number of display lines needed to wrap a document line
! inputs :  lLine
! outputs:
! returns:  WrapCount
! =======================================================================================
VitSciControl.WrapCount   PROCEDURE(LONG lLine) !,LONG,VIRTUAL
ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_WRAPCOUNT, lLine, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetFoldLevel
! purpose:
! inputs :  lLine
!           lLevel
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetFoldLevel    PROCEDURE(LONG lLine, LONG lLevel) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETFOLDLEVEL, lLine, lLevel)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetFoldLevel
! purpose:
! inputs :  lLine
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetFoldLevel    PROCEDURE(LONG lLine) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETFOLDLEVEL, lLine, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetLastChild
! purpose:
! inputs :  lLine
!           lLevel
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetLastChild    PROCEDURE(LONG lLine, LONG lLevel) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETLASTCHILD, lLine, lLevel)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetFoldParent
! purpose:
! inputs :  lLine
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetFoldParent   PROCEDURE(LONG lLine) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETFOLDPARENT, lLine, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.ShowLines
! purpose:
! inputs :  lLineStart
!           lLineEnd
! outputs:
! returns:
! =======================================================================================
VitSciControl.ShowLines   PROCEDURE(LONG lLineStart, LONG lLineEnd) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SHOWLINES, lLineStart, lLineEnd)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.HideLines
! purpose:
! inputs :  lLineStart
!           lLineEnd
! outputs:
! returns:
! =======================================================================================
VitSciControl.HideLines   PROCEDURE(LONG lLineStart, LONG lLineEnd) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_HIDELINES, lLineStart, lLineEnd)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetLineVisible
! purpose:  Is a line visible?
! inputs :  lLine
! outputs:
! returns:  True or False
! =======================================================================================
VitSciControl.GetLineVisible  PROCEDURE(LONG lLine) !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETLINEVISIBLE, lLine, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.GetAllLinesVisible
! purpose:  Are all lines visible?
! inputs :
! outputs:
! returns:  True or False
! =======================================================================================
VitSciControl.GetAllLinesVisible  PROCEDURE() !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE               ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETALLLINESVISIBLE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.SetFoldExpanded
! purpose:
! inputs :  lLine
!           bExpanded
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetFoldExpanded PROCEDURE(LONG lLine, BOOL bExpanded) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETFOLDEXPANDED, lLine, bExpanded)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetFoldExpanded
! purpose:
! inputs :  lLine
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetFoldExpanded PROCEDURE(LONG lLine) !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETFOLDEXPANDED, lLine, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.ToggleFold
! purpose:
! inputs :  lLine
! outputs:
! returns:
! =======================================================================================
VitSciControl.ToggleFold  PROCEDURE(LONG lLine) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_TOGGLEFOLD, lLine, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.EnsureVisible
! purpose:
! inputs :  lLine
! outputs:
! returns:
! =======================================================================================
VitSciControl.EnsureVisible   PROCEDURE(LONG lLine) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_ENSUREVISIBLE, lLine, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetFoldFlags
! purpose:
! inputs :  lFlags
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetFoldFlags    PROCEDURE(LONG lFlags) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETFOLDFLAGS, lFlags, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.EnsureVisibleEnforcePolicy
! purpose:
! inputs :  lLine
! outputs:
! returns:
! =======================================================================================
VitSciControl.EnsureVisibleEnforcePolicy  PROCEDURE(LONG lLine) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_ENSUREVISIBLEENFORCEPOLICY, lLine, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetTabIndents
! purpose:
! inputs :  bTabIndents
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetTabIndents   PROCEDURE(BOOL bTabIndents) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETTABINDENTS, bTabIndents, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetTabIndents
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetTabIndents   PROCEDURE()   !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETTABINDENTS, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetBackSpaceUnIndents
! purpose:
! inputs :  bBsUnIndents
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetBackSpaceUnIndents   PROCEDURE(BOOL bBsUnIndents) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETBACKSPACEUNINDENTS, bBsUnIndents, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetBackSpaceUnIndents
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetBackSpaceUnIndents   PROCEDURE() !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETBACKSPACEUNINDENTS, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetMouseDwellTime
! purpose:
! inputs :  lPeriodMilliseconds
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetMouseDwellTime   PROCEDURE(LONG lPeriodMilliseconds) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETMOUSEDWELLTIME, lPeriodMilliseconds, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetMouseDwellTime
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetMouseDwellTime   PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETMOUSEDWELLTIME, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.WordStartPosition
! purpose:
! inputs :  lPos
!           bOnlyWordCharacters
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.WordStartPosition   PROCEDURE(LONG lPos, BOOL bOnlyWordCharacters) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_WORDSTARTPOSITION, lPos, bOnlyWordCharacters)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.WordEndPosition
! purpose:
! inputs :  lPos
!           bOnlyWordCharacters
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.WordEndPosition PROCEDURE(LONG lPos, BOOL bOnlyWordCharacters) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_WORDENDPOSITION, lPos, bOnlyWordCharacters)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetWrapMode
! purpose:
! inputs :  lMode
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetWrapMode PROCEDURE(LONG lMode) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETWRAPMODE, lMode, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetWrapMode
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetWrapMode PROCEDURE()       !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETWRAPMODE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetWrapVisualFlags
! purpose:  Set the display mode of visual flags for wrapped lines.
! inputs :  lWrapVisualFlags
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetWrapVisualFlags   PROCEDURE(LONG lWrapVisualFlags) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETWRAPVISUALFLAGS, lWrapVisualFlags, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetWrapVisualFlags
! purpose:  Retrive the display mode of visual flags for wrapped lines.
! inputs :
! outputs:
! returns:  lWrapVisualFlags
! =======================================================================================
VitSciControl.GetWrapVisualFlags   PROCEDURE() !,LONG,VIRTUAL
ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETWRAPVISUALFLAGS, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.SetWrapVisualFlagsLocation
! purpose:  Set the location of visual flags for wrapped lines.
! inputs :  lWrapVisualFlagsLocation
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetWrapVisualFlagsLocation PROCEDURE(LONG lWrapVisualFlagsLocation) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETWRAPVISUALFLAGSLOCATION, lWrapVisualFlagsLocation, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetWrapVisualFlagsLocation
! purpose:  Retrive the location of visual flags for wrapped lines.
! inputs :
! outputs:
! returns:  lWrapVisualFlagsLocation
! =======================================================================================
VitSciControl.GetWrapVisualFlagsLocation PROCEDURE() !,LONG,VIRTUAL
ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETWRAPVISUALFLAGSLOCATION, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.SetWrapStartIndent
! purpose:  Set the start indent for wrapped lines.
! inputs :  lIndent
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetWrapStartIndent   PROCEDURE(LONG lIndent) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETWRAPSTARTINDENT, lIndent, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetWrapStartIndent
! purpose:  Retrive the start indent for wrapped lines.
! inputs :
! outputs:
! returns:  lIndent
! =======================================================================================
VitSciControl.GetWrapStartIndent   PROCEDURE() !,LONG,VIRTUAL
ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETWRAPSTARTINDENT, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.SetWrapIndentMode
! purpose:  Sets how wrapped sublines are placed. Default is fixed.
! inputs :  lMode
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetWrapIndentMode    PROCEDURE(LONG lMode) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETWRAPINDENTMODE, lMode, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetWrapIndentMode
! purpose:  Retrieve how wrapped sublines are placed. Default is fixed.
! inputs :
! outputs:
! returns:  lMode
! =======================================================================================
VitSciControl.GetWrapIndentMode    PROCEDURE() !,LONG,VIRTUAL
ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETWRAPINDENTMODE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.SetLayoutCache
! purpose:
! inputs :  lMode
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetLayoutCache PROCEDURE(LONG lMode) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETLAYOUTCACHE, lMode, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetLayoutCache
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetLayoutCache  PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETLAYOUTCACHE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetScrollWidth
! purpose:
! inputs :  lPixelWidth
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetScrollWidth  PROCEDURE(LONG lPixelWidth) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETSCROLLWIDTH, lPixelWidth, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetScrollWidth
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetScrollWidth  PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETSCROLLWIDTH, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetScrollWidthTracking
! purpose:
! inputs :  lPixelWidth
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetScrollWidthTracking  PROCEDURE(BOOL tracking) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETSCROLLWIDTHTRACKING, tracking, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetScrollWidthTracking
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetScrollWidthTracking  PROCEDURE() !,LONG,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETSCROLLWIDTHTRACKING, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.TextWidth
! purpose:
! inputs :  lStyle
!           szText
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.TextWidth   PROCEDURE(LONG lStyle, *CSTRING szText) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_TEXTWIDTH, lStyle, ADDRESS(szText))
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetEndAtLastLine
! purpose:
! inputs :  bEndAtLastLine
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetEndAtLastLine    PROCEDURE(BOOL bEndAtLastLine) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETENDATLASTLINE, bEndAtLastLine, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetEndAtLastLine
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetEndAtLastLine    PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETENDATLASTLINE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.TextHeight
! purpose:
! inputs :  lLine
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.TextHeight  PROCEDURE(LONG lLine) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_TEXTHEIGHT, lLine, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetVScrollBar
! purpose:
! inputs :  bShow
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetVScrollBar   PROCEDURE(BOOL bShow) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETVSCROLLBAR, bShow, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetVScrollBar
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetVScrollBar   PROCEDURE()   !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETVSCROLLBAR, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.AppendText
! purpose:
! inputs :  lLength
!           szText
! outputs:
! returns:
! =======================================================================================
VitSciControl.AppendText  PROCEDURE(LONG lLength, *CSTRING szText) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_APPENDTEXT, lLength, ADDRESS(szText))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetTwoPhaseDraw
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetTwoPhaseDraw PROCEDURE()   !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETTWOPHASEDRAW, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetTwoPhaseDraw
! purpose:
! inputs :  bTwoPhase
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetTwoPhaseDraw PROCEDURE(BOOL bTwoPhase) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETTWOPHASEDRAW, bTwoPhase, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetFontQuality
! purpose:  Choose the quality level for text from the FontQuality enumeration.
! inputs :  lFontQuality
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetFontQuality PROCEDURE(LONG lFontQuality) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETFONTQUALITY, lFontQuality, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetFontQuality
! purpose:  Retrieve the quality level for text.
! inputs :
! outputs:
! returns:  lFontQuality
! =======================================================================================
VitSciControl.GetFontQuality PROCEDURE()    !,LONG,VIRTUAL
ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETFONTQUALITY, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.SetFirstVisibleLine
! purpose:  Scroll so that a display line is at the top of the display.
! inputs :  lLineDisplay
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetFirstVisibleLine  PROCEDURE(LONG lLineDisplay) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETFIRSTVISIBLELINE, lLineDisplay, 0)
  END

  RETURN                                    ! Exit Procedure

! =======================================================================================
! VitSciControl.SetMultiPaste
! purpose:  Change the effect of pasting when there are multiple selections.
! inputs :  lMultiPaste
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetMultiPaste  PROCEDURE(LONG lMultiPaste) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETMULTIPASTE, lMultiPaste, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetMultiPaste
! purpose:  Retrieve the effect of pasting when there are multiple selections.
! inputs :
! outputs:
! returns:  lMultiPaste
! =======================================================================================
VitSciControl.GetMultiPaste  PROCEDURE()    !,LONG,VIRTUAL
ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETMULTIPASTE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.GetTag
! purpose:  Retrieve the value of a tag from a regular expression search.
! inputs :  lTagNumber
!           szTagValue
! outputs:
! returns:  ??
! =======================================================================================
VitSciControl.GetTag   PROCEDURE(LONG lTagNumber, *CSTRING szTagValue) !,LONG,VIRTUAL
ReturnValue LONG,AUTO

  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETTAG, lTagNumber, ADDRESS(szTagValue))
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue ! Exit Procedure


! =======================================================================================
! VitSciControl.TargetFromSelection
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.TargetFromSelection PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_TARGETFROMSELECTION, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LinesJoin
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LinesJoin   PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINESJOIN, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LinesSplit
! purpose:
! inputs :  lPixelWidth
! outputs:
! returns:
! =======================================================================================
VitSciControl.LinesSplit  PROCEDURE(LONG lPixelWidth) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINESSPLIT, lPixelWidth, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetFoldMarginColour
! purpose:
! inputs :  bUseSetting
!           lBack
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetFoldMarginColour PROCEDURE(BOOL bUseSetting, LONG lBack) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETFOLDMARGINCOLOUR, bUseSetting, lBack)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetFoldMarginHiColour
! purpose:
! inputs :  bUseSetting
!           lFore
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetFoldMarginHiColour   PROCEDURE(BOOL bUseSetting, LONG lFore) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETFOLDMARGINHICOLOUR, bUseSetting, lFore)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineDown
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineDown    PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINEDOWN, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineDownExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineDownExtend  PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINEDOWNEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineUp
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineUp  PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINEUP, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineUpExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineUpExtend    PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINEUPEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.CharLeft
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.CharLeft    PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CHARLEFT, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.CharLeftExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.CharLeftExtend  PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CHARLEFTEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.CharRight
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.CharRight   PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CHARRIGHT, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.CharRightExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.CharRightExtend PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CHARRIGHTEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.WordLeft
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.WordLeft    PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_WORDLEFT, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.WordLeftExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.WordLeftExtend  PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_WORDLEFTEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.WordRight
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.WordRight   PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_WORDRIGHT, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.WordRightExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.WordRightExtend PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_WORDRIGHTEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.Home
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.Home    PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_HOME, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.HomeExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.HomeExtend  PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_HOMEEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineEnd
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineEnd PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINEEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineEndExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineEndExtend   PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINEENDEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.DocumentStart
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.DocumentStart   PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_DOCUMENTSTART, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.DocumentStartExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.DocumentStartExtend PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_DOCUMENTSTARTEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.DocumentEnd
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.DocumentEnd PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_DOCUMENTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.DocumentEndExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.DocumentEndExtend   PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_DOCUMENTENDEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.PageUp
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.PageUp  PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_PAGEUP, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.PageUpExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.PageUpExtend    PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_PAGEUPEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.PageDown
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.PageDown    PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_PAGEDOWN, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.PageDownExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.PageDownExtend  PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_PAGEDOWNEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.EditToggleOvertype
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.EditToggleOvertype  PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_EDITTOGGLEOVERTYPE, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.Cancel
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.Cancel  PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CANCEL, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.DeleteBack
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.DeleteBack  PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_DELETEBACK, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.Tab
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.Tab PROCEDURE()               !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_TAB, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.BackTab
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.BackTab PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_BACKTAB, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.NewLine
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.NewLine PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_NEWLINE, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.FormFeed
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.FormFeed    PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_FORMFEED, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.VCHome
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.VCHome  PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_VCHOME, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.VCHomeExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.VCHomeExtend    PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_VCHOMEEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.ZoomIn
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.ZoomIn  PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_ZOOMIN, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.ZoomOut
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.ZoomOut PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_ZOOMOUT, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.DelWordLeft
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.DelWordLeft PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_DELWORDLEFT, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.DelWordRight
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.DelWordRight    PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_DELWORDRIGHT, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.DelWordRightEnd
! purpose:  Delete the word to the right of the caret, but not the trailing non-word characters.
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.DelWordRightEnd                 PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_DELWORDRIGHTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineCut
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineCut PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINECUT, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineDelete
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineDelete  PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINEDELETE, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineTranspose
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineTranspose   PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINETRANSPOSE, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineDuplicate
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineDuplicate   PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINEDUPLICATE, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LowerCase
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LowerCase   PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LOWERCASE, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.UpperCase
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.UpperCase   PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_UPPERCASE, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineScrollDown
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineScrollDown  PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     !SELF.SendMessage(SCI_LINESCROLLDOWN, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineScrollUp
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineScrollUp    PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     !SELF.SendMessage(SCI_LINESCROLLUP, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.DeleteBackNotLine
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.DeleteBackNotLine   PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_DELETEBACKNOTLINE, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.HomeDisplay
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.HomeDisplay PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_HOMEDISPLAY, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.HomeDisplayExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.HomeDisplayExtend   PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_HOMEDISPLAYEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineEndDisplay
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineEndDisplay  PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINEENDDISPLAY, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineEndDisplayExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineEndDisplayExtend    PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINEENDDISPLAYEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.HomeWrap
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.HomeWrap    PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_HOMEWRAP, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.HomeWrapExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.HomeWrapExtend  PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_HOMEWRAPEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineEndWrap
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineEndWrap PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINEENDWRAP, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineEndWrapExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineEndWrapExtend   PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINEENDWRAPEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.VCHomeWrap
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.VCHomeWrap  PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_VCHOMEWRAP, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.VCHomeWrapExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.VCHomeWrapExtend    PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_VCHOMEWRAPEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineCopy
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.LineCopy    PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LINECOPY, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.MoveCaretInsideView
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.MoveCaretInsideView PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MOVECARETINSIDEVIEW, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LineLength
! purpose:
! inputs :  lLine
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.LineLength  PROCEDURE(LONG lLine) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_LINELENGTH, lLine, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.BraceHighlight
! purpose:
! inputs :  lPos1
!           lPos2
! outputs:
! returns:
! =======================================================================================
VitSciControl.BraceHighlight  PROCEDURE(LONG lPos1, LONG lPos2) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_BRACEHIGHLIGHT, lPos1, lPos2)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.BraceHighlightIndicator
! purpose:  Use specified indicator to highlight matching braces instead of changing their style.
! inputs :  bUseBraceHighlightIndicator
!           lIndicator
! outputs:
! returns:
! =======================================================================================
VitSciControl.BraceHighlightIndicator PROCEDURE(BOOL bUseBraceHighlightIndicator, LONG lIndicator) !,VIRTUAL

  CODE ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_BRACEHIGHLIGHTINDICATOR, bUseBraceHighlightIndicator, lIndicator)
  END

  RETURN


! =======================================================================================
! VitSciControl.BraceBadLight
! purpose:
! inputs :  lPos
! outputs:
! returns:
! =======================================================================================
VitSciControl.BraceBadLight   PROCEDURE(LONG lPos) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_BRACEBADLIGHT, lPos, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.BraceBadLightIndicator
! purpose:  Use specified indicator to highlight non matching brace instead of changing its style.
! inputs :  bUseBraceBadLightIndicator
!           lIndicator
! outputs:
! returns:
! =======================================================================================
VitSciControl.BraceBadLightIndicator  PROCEDURE(BOOL bUseBraceBadLightIndicator, LONG lIndicator) !,VIRTUAL

  CODE ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_BRACEBADLIGHTINDICATOR, bUseBraceBadLightIndicator, lIndicator)
  END

  RETURN


! =======================================================================================
! VitSciControl.BraceMatch
! purpose:
! inputs :  lPos
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.BraceMatch  PROCEDURE(LONG lPos) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_BRACEMATCH, lPos, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.GetViewEOL
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetViewEOL  PROCEDURE()       !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETVIEWEOL, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetViewEOL
! purpose:
! inputs :  bVisible
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetViewEOL  PROCEDURE(BOOL bVisible) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETVIEWEOL, bVisible, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetDocPointer
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetDocPointer   PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETDOCPOINTER, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetDocPointer
! purpose:
! inputs :
!           lPointer
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetDocPointer   PROCEDURE(LONG lPointer) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETDOCPOINTER, 0, lPointer)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetModEventMask
! purpose:
! inputs :  lMask
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetModEventMask PROCEDURE(LONG lMask) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETMODEVENTMASK, lMask, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetEdgeColumn
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetEdgeColumn   PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETEDGECOLUMN, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetEdgeColumn
! purpose:
! inputs :  lColumn
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetEdgeColumn   PROCEDURE(LONG lColumn) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETEDGECOLUMN, lColumn, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetEdgeMode
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetEdgeMode PROCEDURE()       !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETEDGEMODE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetEdgeMode
! purpose:
! inputs :  lMode
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetEdgeMode PROCEDURE(LONG lMode) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETEDGEMODE, lMode, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetEdgeColour
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetEdgeColour   PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETEDGECOLOUR, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetEdgeColour
! purpose:
! inputs :  lEdgeColour
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetEdgeColour   PROCEDURE(LONG lEdgeColour) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETEDGECOLOUR, lEdgeColour, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SearchAnchor
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.SearchAnchor    PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SEARCHANCHOR, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SearchNext
! purpose:
! inputs :  lFlags
!           szText
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.SearchNext  PROCEDURE(LONG lFlags, *CSTRING szText) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_SEARCHNEXT, lFlags, ADDRESS(szText))
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SearchPrev
! purpose:
! inputs :  lFlags
!           szText
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.SearchPrev  PROCEDURE(LONG lFlags, *CSTRING szText) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_SEARCHPREV, lFlags, ADDRESS(szText))
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.LinesOnScreen
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.LinesOnScreen   PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_LINESONSCREEN, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.UsePopUp
! purpose:
! inputs :  bAllowPopUp
! outputs:
! returns:
! =======================================================================================
VitSciControl.UsePopUp    PROCEDURE(BOOL bAllowPopUp) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_USEPOPUP, bAllowPopUp, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SelectionIsRectangle
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.SelectionIsRectangle    PROCEDURE() !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_SELECTIONISRECTANGLE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetZoom
! purpose:
! inputs :  lZoom
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetZoom PROCEDURE(LONG lZoom) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETZOOM, lZoom, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetZoom
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetZoom PROCEDURE()           !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETZOOM, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.CreateDocument
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.CreateDocument  PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_CREATEDOCUMENT, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.AddRefDocument
! purpose:
! inputs :
!           lDoc
! outputs:
! returns:
! =======================================================================================
VitSciControl.AddRefDocument  PROCEDURE(LONG lDoc) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_ADDREFDOCUMENT, 0, lDoc)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.ReleaseDocument
! purpose:
! inputs :
!           lDoc
! outputs:
! returns:
! =======================================================================================
VitSciControl.ReleaseDocument PROCEDURE(LONG lDoc) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_RELEASEDOCUMENT, 0, lDoc)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetModEventMask
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetModEventMask PROCEDURE()   !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETMODEVENTMASK, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetFocus
! purpose:
! inputs :  bFocus
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetFocus    PROCEDURE(BOOL bFocus) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETFOCUS, bFocus, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetFocus
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetFocus    PROCEDURE()       !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETFOCUS, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetStatus
! purpose:
! inputs :  lStatusCode
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetStatus   PROCEDURE(LONG lStatusCode) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETSTATUS, lStatusCode, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetStatus
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetStatus   PROCEDURE()       !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETSTATUS, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetMouseDownCaptures
! purpose:
! inputs :  bCaptures
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetMouseDownCaptures    PROCEDURE(BOOL bCaptures) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETMOUSEDOWNCAPTURES, bCaptures, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetMouseDownCaptures
! purpose:
! inputs :
! outputs:
! returns:  BOOL
! =======================================================================================
VitSciControl.GetMouseDownCaptures    PROCEDURE() !,BOOL,VIRTUAL

ReturnValue BOOL,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETMOUSEDOWNCAPTURES, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetCursor
! purpose:
! inputs :  lCursorType
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetCursor   PROCEDURE(LONG lCursorType) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETCURSOR, lCursorType, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetCursor
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetCursor   PROCEDURE()       !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETCURSOR, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetControlCharSymbol
! purpose:
! inputs :  lSymbol
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetControlCharSymbol    PROCEDURE(LONG lSymbol) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETCONTROLCHARSYMBOL, lSymbol, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetControlCharSymbol
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetControlCharSymbol    PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETCONTROLCHARSYMBOL, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.WordPartLeft
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.WordPartLeft    PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_WORDPARTLEFT, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.WordPartLeftExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.WordPartLeftExtend  PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_WORDPARTLEFTEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.WordPartRight
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.WordPartRight   PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_WORDPARTRIGHT, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.WordPartRightExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.WordPartRightExtend PROCEDURE() !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_WORDPARTRIGHTEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetVisiblePolicy
! purpose:
! inputs :  lVisiblePolicy
!           lVisibleSlop
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetVisiblePolicy    PROCEDURE(LONG lVisiblePolicy, LONG lVisibleSlop) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETVISIBLEPOLICY, lVisiblePolicy, lVisibleSlop)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.DelLineLeft
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.DelLineLeft PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_DELLINELEFT, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.DelLineRight
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.DelLineRight    PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_DELLINERIGHT, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetXOffset
! purpose:
! inputs :  lNewOffset
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetXOffset  PROCEDURE(LONG lNewOffset) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETXOFFSET, lNewOffset, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetXOffset
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetXOffset  PROCEDURE()       !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETXOFFSET, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.ChooseCaretX
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.ChooseCaretX    PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CHOOSECARETX, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GrabFocus
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.GrabFocus   PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_GRABFOCUS, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetXCaretPolicy
! purpose:
! inputs :  lCaretPolicy
!           lCaretSlop
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetXCaretPolicy PROCEDURE(LONG lCaretPolicy, LONG lCaretSlop) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETXCARETPOLICY, lCaretPolicy, lCaretSlop)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetYCaretPolicy
! purpose:
! inputs :  lCaretPolicy
!           lCaretSlop
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetYCaretPolicy PROCEDURE(LONG lCaretPolicy, LONG lCaretSlop) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETYCARETPOLICY, lCaretPolicy, lCaretSlop)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetPrintWrapMode
! purpose:
! inputs :  lMode
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetPrintWrapMode    PROCEDURE(LONG lMode) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETPRINTWRAPMODE, lMode, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetPrintWrapMode
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetPrintWrapMode    PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETPRINTWRAPMODE, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.SetHotspotActiveFore
! purpose:
! inputs :  bUseSetting
!           lFore
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetHotspotActiveFore    PROCEDURE(BOOL bUseSetting, LONG lFore) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETHOTSPOTACTIVEFORE, bUseSetting, lFore)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetHotspotActiveFore
! purpose:
! inputs :
! outputs:
! returns:  lFore
! =======================================================================================
VitSciControl.GetHotspotActiveFore    PROCEDURE() !,LONG,VIRTUAL
ReturnValue LONG                                  ! no AUTO: may be read before it is set

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETHOTSPOTACTIVEFORE, 0, 0)
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.SetHotspotActiveBack
! purpose:
! inputs :  bUseSetting
!           lBack
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetHotspotActiveBack    PROCEDURE(BOOL bUseSetting, LONG lBack) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETHOTSPOTACTIVEBACK, bUseSetting, lBack)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetHotspotActiveBack
! purpose:
! inputs :
! outputs:
! returns:  lBack
! =======================================================================================
VitSciControl.GetHotspotActiveBack    PROCEDURE() !,LONG,VIRTUAL
ReturnValue LONG                                  ! no AUTO: may be read before it is set

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETHOTSPOTACTIVEBACK, 0, 0)
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.SetHotspotActiveUnderline
! purpose:
! inputs :  bUnderline
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetHotspotActiveUnderline   PROCEDURE(BOOL bUnderline) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETHOTSPOTACTIVEUNDERLINE, bUnderline, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetHotspotActiveUnderline
! purpose:
! inputs :
! outputs:
! returns:  bUnderline
! =======================================================================================
VitSciControl.GetHotspotActiveUnderline   PROCEDURE() !,BOOL,VIRTUAL
ReturnValue    BOOL                                   ! no AUTO: may be read before it is set

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETHOTSPOTACTIVEUNDERLINE, 0, 0)
  END

  RETURN ReturnValue                        ! Exit Procedure



! =======================================================================================
! VitSciControl.SetHotspotSingleLine
! purpose:  Limit hotspots to single line so hotspots on two lines don't merge.
! inputs :  bSingleLine
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetHotspotSingleLine            PROCEDURE(BOOL bSingleLine) !,VIRTUAL
  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETHOTSPOTSINGLELINE, bSingleLine, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetHotspotSingleLine
! purpose:  Get the HotspotSingleLine property
! inputs :
! outputs:
! returns:  bSingleLine
! =======================================================================================
VitSciControl.GetHotspotSingleLine            PROCEDURE() !,BOOL,VIRTUAL
ReturnValue    BOOL                                       ! no AUTO: may be read before it is set

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETHOTSPOTSINGLELINE, 0, 0)
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.ParaDown
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.ParaDown    PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_PARADOWN, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.ParaDownExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.ParaDownExtend  PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_PARADOWNEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.ParaUp
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.ParaUp  PROCEDURE()           !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_PARAUP, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.ParaUpExtend
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.ParaUpExtend    PROCEDURE()   !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_PARAUPEXTEND, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.PositionBefore
! purpose:
! inputs :  lPos
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.PositionBefore  PROCEDURE(LONG lPos) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_POSITIONBEFORE, lPos, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.PositionAfter
! purpose:
! inputs :  lPos
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.PositionAfter   PROCEDURE(LONG lPos) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_POSITIONAFTER, lPos, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.CopyRange
! purpose:
! inputs :  lStart
!           lEnd
! outputs:
! returns:
! =======================================================================================
VitSciControl.CopyRange   PROCEDURE(LONG lStart, LONG lEnd) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_COPYRANGE, lStart, lEnd)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.CopyText
! purpose:
! inputs :  lLength
!           szText
! outputs:
! returns:
! =======================================================================================
VitSciControl.CopyText    PROCEDURE(LONG lLength, *CSTRING szText) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_COPYTEXT, lLength, ADDRESS(szText))
  END

  RETURN                                    ! Exit Procedure



VitSciControl.SetSelectionMode                PROCEDURE(LONG lMode) !,VIRTUAL
! Set the selection mode to stream (SC_SEL_STREAM) or rectangular (SC_SEL_RECTANGLE/SC_SEL_THIN) or by lines (SC_SEL_LINES).
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetSelectionMode, lMode, 0)
  END

  RETURN

VitSciControl.GetSelectionMode                PROCEDURE() !,LONG,VIRTUAL
! Get the mode of the current selection.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetSelectionMode, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.GetLineSelStartPosition         PROCEDURE(LONG lLine) !,LONG,VIRTUAL
! Retrieve the position of the start of the selection at the given line (INVALID_POSITION if no selection on this line).
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetLineSelStartPosition, lLine, 0)
  END

  RETURN ReturnValue


VitSciControl.GetLineSelEndPosition           PROCEDURE(LONG lLine) !,LONG,VIRTUAL
! Retrieve the position of the end of the selection at the given line (INVALID_POSITION if no selection on this line).
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetLineSelEndPosition, lLine, 0)
  END

  RETURN ReturnValue


VitSciControl.LineDownRectExtend              PROCEDURE() !,VIRTUAL
! RectExtended rectangular selection moves
! Move caret down one line, extending rectangular selection to new caret position.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LineDownRectExtend, 0, 0)
  END

  RETURN


VitSciControl.LineUpRectExtend                PROCEDURE() !,VIRTUAL
! Move caret up one line, extending rectangular selection to new caret position.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LineUpRectExtend, 0, 0)
  END

  RETURN


VitSciControl.CharLeftRectExtend              PROCEDURE() !,VIRTUAL
! Move caret left one character, extending rectangular selection to new caret position.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CharLeftRectExtend, 0, 0)
  END

  RETURN


VitSciControl.CharRightRectExtend             PROCEDURE() !,VIRTUAL
! Move caret right one character, extending rectangular selection to new caret position.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CharRightRectExtend, 0, 0)
  END

  RETURN


VitSciControl.HomeRectExtend                  PROCEDURE() !,VIRTUAL
! Move caret to first position on line, extending rectangular selection to new caret position.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_HomeRectExtend, 0, 0)
  END

  RETURN


VitSciControl.VCHomeRectExtend                PROCEDURE() !,VIRTUAL
! Move caret to before first visible character on line.
! If already there move to first character on line.
! In either case, extend rectangular selection to new caret position.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_VCHomeRectExtend, 0, 0)
  END

  RETURN


VitSciControl.LineEndRectExtend               PROCEDURE() !,VIRTUAL
! Move caret to last position on line, extending rectangular selection to new caret position.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LineEndRectExtend, 0, 0)
  END

  RETURN


VitSciControl.PageUpRectExtend                PROCEDURE() !,VIRTUAL
! Move caret one page up, extending rectangular selection to new caret position.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_PageUpRectExtend, 0, 0)
  END

  RETURN


VitSciControl.PageDownRectExtend              PROCEDURE() !,VIRTUAL
! Move caret one page down, extending rectangular selection to new caret position.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_PageDownRectExtend, 0, 0)
  END

  RETURN


VitSciControl.StutteredPageUp                 PROCEDURE() !,VIRTUAL
! Move caret to top of page, or one page up if already at top of page.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_StutteredPageUp, 0, 0)
  END

  RETURN


VitSciControl.StutteredPageUpExtend           PROCEDURE() !,VIRTUAL
! Move caret to top of page, or one page up if already at top of page, extending selection to new caret position.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_StutteredPageUpExtend, 0, 0)
  END

  RETURN


VitSciControl.StutteredPageDown               PROCEDURE() !,VIRTUAL
! Move caret to bottom of page, or one page down if already at bottom of page.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_StutteredPageDown, 0, 0)
  END

  RETURN


VitSciControl.StutteredPageDownExtend         PROCEDURE() !,VIRTUAL
! Move caret to bottom of page, or one page down if already at bottom of page, extending selection to new caret position.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_StutteredPageDownExtend, 0, 0)
  END

  RETURN


VitSciControl.WordLeftEnd                     PROCEDURE() !,VIRTUAL
! Move caret left one word, position cursor at end of word.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_WordLeftEnd, 0, 0)
  END

  RETURN


VitSciControl.WordLeftEndExtend               PROCEDURE() !,VIRTUAL
! Move caret left one word, position cursor at end of word, extending selection to new caret position.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_WordLeftEndExtend, 0, 0)
  END

  RETURN


VitSciControl.WordRightEnd                    PROCEDURE() !,VIRTUAL
! Move caret right one word, position cursor at end of word.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_WordRightEnd, 0, 0)
  END

  RETURN


VitSciControl.WordRightEndExtend              PROCEDURE() !,VIRTUAL
! Move caret right one word, position cursor at end of word, extending selection to new caret position.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_WordRightEndExtend, 0, 0)
  END

  RETURN


VitSciControl.SetWhitespaceChars              PROCEDURE(*CSTRING szCharacters) !,VIRTUAL
! Set the set of characters making up whitespace for when moving or selecting by word.
! Should be called after SetWordChars.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetWhitespaceChars, 0, ADDRESS(szCharacters))
  END

  RETURN


VitSciControl.SetCharsDefault                 PROCEDURE() !,VIRTUAL
! Reset the set of characters for whitespace and word characters to the defaults.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetCharsDefault, 0, 0)
  END

  RETURN


VitSciControl.AutoCGetCurrent                 PROCEDURE() !,LONG,VIRTUAL
! Get currently selected item position in the auto-completion list
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AutoCGetCurrent, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.AutoCGetCurrentText             PROCEDURE(*CSTRING szCurrentText) !,LONG,VIRTUAL
! Get currently selected item text in the auto-completion list
! Returns the length of the item text
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AutoCGetCurrentText, 0, ADDRESS(szCurrentText))
  END

  RETURN ReturnValue


VitSciControl.Allocate                        PROCEDURE(LONG lBytes) !,VIRTUAL
! Enlarge the document to a particular size of text bytes.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_Allocate, lBytes, 0)
  END

  RETURN


VitSciControl.TargetAsUTF8                    PROCEDURE(*CSTRING szUTF8) !,LONG,VIRTUAL
! Returns the target converted to UTF8.
! Return the length in bytes.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_TargetAsUTF8, 0, ADDRESS(szUTF8))
  END

  RETURN ReturnValue


VitSciControl.SetLengthForEncode              PROCEDURE(LONG lBytes) !,VIRTUAL
! Set the length of the utf8 argument for calling EncodedFromUTF8.
! Set to -1 and the string will be measured to the first nul.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetLengthForEncode, lBytes, 0)
  END

  RETURN


VitSciControl.EncodedFromUTF8                 PROCEDURE(*CSTRING szUtf8, *CSTRING szEncoded) !,LONG,VIRTUAL
! Translates a UTF8 string into the document encoding.
! Return the length of the result in bytes.
! On error return 0.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_EncodedFromUTF8, ADDRESS(szUtf8), ADDRESS(szEncoded))
  END

  RETURN ReturnValue


VitSciControl.FindColumn                      PROCEDURE(LONG lLine, LONG lColumn) !,LONG,VIRTUAL
! Find the position of a column on a line taking into account tabs and
! multi-byte characters. If beyond end of line, return line end position.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_FindColumn, lLine, lColumn)
  END

  RETURN ReturnValue


VitSciControl.GetCaretSticky                  PROCEDURE() !,LONG,VIRTUAL
! Can the caret preferred x position only be changed by explicit movement commands?
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetCaretSticky, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.SetCaretSticky                  PROCEDURE(LONG lUseCaretStickyBehaviour) !,VIRTUAL
! Stop the caret preferred x position changing when the user types.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetCaretSticky, lUseCaretStickyBehaviour, 0)
  END

  RETURN


VitSciControl.ToggleCaretSticky               PROCEDURE() !,VIRTUAL
! Switch between sticky and non-sticky: meant to be bound to a key.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_ToggleCaretSticky, 0, 0)
  END

  RETURN


VitSciControl.SetPasteConvertEndings          PROCEDURE(BOOL bConvert) !,VIRTUAL
! Enable/Disable convert-on-paste for line endings
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetPasteConvertEndings, bConvert, 0)
  END

  RETURN


VitSciControl.GetPasteConvertEndings          PROCEDURE() !,BOOL,VIRTUAL
! Get convert-on-paste setting
ReturnValue    BOOL(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetPasteConvertEndings, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.SelectionDuplicate              PROCEDURE() !,VIRTUAL
! Duplicate the selection. If selection empty duplicate the line containing the caret.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SelectionDuplicate, 0, 0)
  END

  RETURN


VitSciControl.SetCaretLineBackAlpha           PROCEDURE(LONG lAlpha) !,VIRTUAL
! Set background alpha of the caret line.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetCaretLineBackAlpha, lAlpha, 0)
  END

  RETURN


VitSciControl.GetCaretLineBackAlpha           PROCEDURE() !,LONG,VIRTUAL
! Get the background alpha of the caret line.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetCaretLineBackAlpha, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.SetCaretLineVisibleAlways       PROCEDURE(BOOL bAlways) !,VIRTUAL
! VitStyle: draw the caret line while the control has not the keyboard too - a DLL older than the message ignores it.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETCARETLINEVISIBLEALWAYS, bAlways, 0)
  END

  RETURN


VitSciControl.SetCaretStyle                   PROCEDURE(LONG lCaretStyle) !,VIRTUAL
! Set the style of the caret to be drawn.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetCaretStyle, lCaretStyle, 0)
  END

  RETURN


VitSciControl.GetCaretStyle                   PROCEDURE() !,LONG,VIRTUAL
! Returns the current style of the caret.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetCaretStyle, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.SetIndicatorCurrent             PROCEDURE(LONG lIndicator) !,VIRTUAL
! Set the indicator used for IndicatorFillRange and IndicatorClearRange
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetIndicatorCurrent, lIndicator, 0)
  END

  RETURN


VitSciControl.GetIndicatorCurrent             PROCEDURE() !,LONG,VIRTUAL
! Get the current indicator
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetIndicatorCurrent, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.SetIndicatorValue               PROCEDURE(LONG lValue) !,VIRTUAL
! Set the value used for IndicatorFillRange
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetIndicatorValue, lValue, 0)
  END

  RETURN


VitSciControl.GetIndicatorValue               PROCEDURE() !,LONG,VIRTUAL
! Get the current indicator vaue
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetIndicatorValue, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.IndicatorFillRange              PROCEDURE(LONG lPosition, LONG lFillLength) !,VIRTUAL
! Turn a indicator on over a range.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_IndicatorFillRange, lPosition, lFillLength)
  END

  RETURN


VitSciControl.IndicatorClearRange             PROCEDURE(LONG lPosition, LONG lClearLength) !,VIRTUAL
! Turn a indicator off over a range.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_IndicatorClearRange, lPosition, lClearLength)
  END

  RETURN


VitSciControl.IndicatorAllOnFor               PROCEDURE(LONG lPosition) !,LONG,VIRTUAL
! Are any indicators present at position?
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_IndicatorAllOnFor, lPosition, 0)
  END

  RETURN ReturnValue


VitSciControl.IndicatorValueAt                PROCEDURE(LONG lIndicator, LONG lPosition) !,LONG,VIRTUAL
! What value does a particular indicator have at at a position?
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_IndicatorValueAt, lIndicator, lPosition)
  END

  RETURN ReturnValue


VitSciControl.IndicatorStart                  PROCEDURE(LONG lIndicator, LONG lPosition) !,LONG,VIRTUAL
! Where does a particular indicator start?
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_IndicatorStart, lIndicator, lPosition)
  END

  RETURN ReturnValue


VitSciControl.IndicatorEnd                    PROCEDURE(LONG lIndicator, LONG lPosition) !,LONG,VIRTUAL
! Where does a particular indicator end?
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_IndicatorEnd, lIndicator, lPosition)
  END

  RETURN ReturnValue


VitSciControl.SetPositionCache                PROCEDURE(LONG lSize) !,VIRTUAL
! Set number of entries in position cache
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetPositionCache, lSize, 0)
  END

  RETURN


VitSciControl.GetPositionCache                PROCEDURE() !,LONG,VIRTUAL
! How many entries are allocated to the position cache?
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetPositionCache, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.CopyAllowLine                   PROCEDURE() !,VIRTUAL
! Copy the selection, if selection empty copy the line with the caret
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_CopyAllowLine, 0, 0)
  END

  RETURN


VitSciControl.GetCharacterPointer             PROCEDURE() !,LONG,VIRTUAL
! Compact the document buffer and return a read-only pointer to the
! characters in the document.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetCharacterPointer, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.SetKeysUnicode                  PROCEDURE(BOOL bKeysUnicode) !,VIRTUAL
! Always interpret keyboard input as Unicode
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetKeysUnicode, bKeysUnicode, 0)
  END

  RETURN


VitSciControl.GetKeysUnicode                  PROCEDURE() !,BOOL,VIRTUAL
! Are keys always interpreted as Unicode?
ReturnValue    BOOL(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetKeysUnicode, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.IndicSetAlpha                   PROCEDURE(LONG lIndicator, LONG lAlpha) !,VIRTUAL
! Set the alpha fill colour of the given indicator.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_IndicSetAlpha, lIndicator, lAlpha)
  END

  RETURN


VitSciControl.IndicGetAlpha                   PROCEDURE(LONG lIndicator) !,LONG,VIRTUAL
! Get the alpha fill colour of the given indicator.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_IndicGetAlpha, lIndicator, 0)
  END

  RETURN ReturnValue


VitSciControl.IndicSetOutlineAlpha            PROCEDURE(LONG lIndicator, LONG lAlpha) !,VIRTUAL
! Set the alpha outline colour of the given indicator.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_IndicSetOutlineAlpha, lIndicator, lAlpha)
  END

  RETURN


VitSciControl.IndicGetOutlineAlpha            PROCEDURE(LONG lIndicator) !,LONG,VIRTUAL
! Get the alpha outline colour of the given indicator.
ReturnValue    LONG(FALSE)

  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_IndicGetOutlineAlpha, lIndicator, 0)
  END

  RETURN ReturnValue


VitSciControl.SetExtraAscent                  PROCEDURE(LONG lExtraAscent) !,VIRTUAL
! Set extra ascent for each line
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetExtraAscent, lExtraAscent, 0)
  END

  RETURN


VitSciControl.GetExtraAscent                  PROCEDURE() !,LONG,VIRTUAL
! Get extra ascent for each line
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetExtraAscent, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.SetExtraDescent                 PROCEDURE(LONG lExtraDescent) !,VIRTUAL
! Set extra descent for each line
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetExtraDescent, lExtraDescent, 0)
  END

  RETURN


VitSciControl.GetExtraDescent                 PROCEDURE() !,LONG,VIRTUAL
! Get extra descent for each line
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetExtraDescent, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.MarkerSymbolDefined             PROCEDURE(LONG lMarkerNumber) !,LONG,VIRTUAL
! Which symbol was defined for markerNumber with MarkerDefine
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_MarkerSymbolDefined, lMarkerNumber,0)
  END

  RETURN ReturnValue


VitSciControl.MarginSetText                   PROCEDURE(LONG lLine, *CSTRING szText) !,VIRTUAL
! Set the text in the text margin for a line
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MarginSetText, lLine, ADDRESS(szText))
  END

  RETURN


VitSciControl.MarginGetText                   PROCEDURE(LONG lLine, *CSTRING szText) !,LONG,VIRTUAL
! Get the text in the text margin for a line
ReturnValue    LONG(FALSE)

  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_MarginGetText, lLine, ADDRESS(szText))
  END

  RETURN ReturnValue


VitSciControl.MarginSetStyle                  PROCEDURE(LONG lLine, LONG lstyle) !,VIRTUAL
! Set the style number for the text margin for a line
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MarginSetStyle, lLine, lstyle)
  END

  RETURN


VitSciControl.MarginGetStyle                  PROCEDURE(LONG lLine) !,LONG,VIRTUAL
! Get the style number for the text margin for a line
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_MarginGetStyle, lLine, 0)
  END

  RETURN ReturnValue


VitSciControl.MarginSetStyles                 PROCEDURE(LONG lLine, *CSTRING szStyles) !,VIRTUAL
! Set the style in the text margin for a line
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MarginSetStyles, lLine, ADDRESS(szStyles))
  END

  RETURN


VitSciControl.MarginGetStyles                 PROCEDURE(LONG lLine, *CSTRING szStyles) !,LONG,VIRTUAL
! Get the styles in the text margin for a line
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_MarginGetStyles, lLine, ADDRESS(szStyles))
  END

  RETURN ReturnValue


VitSciControl.MarginTextClearAll              PROCEDURE() !,VIRTUAL
! Clear the margin text on all lines
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MarginTextClearAll, 0, 0)
  END

  RETURN


VitSciControl.MarginSetStyleOffset            PROCEDURE(LONG lStyle) !,VIRTUAL
! Get the start of the range of style numbers used for margin text
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MarginSetStyleOffset, lStyle, 0)
  END

  RETURN


VitSciControl.MarginGetStyleOffset            PROCEDURE() !,LONG,VIRTUAL
! Get the start of the range of style numbers used for margin text
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_MarginGetStyleOffset, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.SetMarginOptions                PROCEDURE(LONG lMarginOptions) !,VIRTUAL
! Set the margin options.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetMarginOptions, lMarginOptions, 0)
  END

  RETURN


VitSciControl.GetMarginOptions                PROCEDURE() !,LONG,VIRTUAL
! Get the margin options.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetMarginOptions, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.AnnotationSetText               PROCEDURE(LONG lLine, *CSTRING szText) !,VIRTUAL
! Set the annotation text for a line
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AnnotationSetText, lLine, ADDRESS(szText))
  END

  RETURN


VitSciControl.AnnotationGetText               PROCEDURE(LONG lLine, *CSTRING szText) !,LONG,VIRTUAL
! Get the annotation text for a line
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AnnotationGetText, lLine, ADDRESS(szText))
  END

  RETURN ReturnValue


VitSciControl.AnnotationSetStyle              PROCEDURE(LONG lLine, LONG lStyle) !,VIRTUAL
! Set the style number for the annotations for a line
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AnnotationSetStyle, lLine, lStyle)
  END

  RETURN


VitSciControl.AnnotationGetStyle              PROCEDURE(LONG lLine) !,LONG,VIRTUAL
! Get the style number for the annotations for a line
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AnnotationGetStyle, lLine, 0)
  END

  RETURN ReturnValue


VitSciControl.AnnotationSetStyles             PROCEDURE(LONG lLine, *CSTRING szStyles) !,VIRTUAL
! Set the annotation styles for a line
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AnnotationSetStyles, lLine, ADDRESS(szStyles))
  END

  RETURN


VitSciControl.AnnotationGetStyles             PROCEDURE(LONG lLine, *CSTRING szStyles) !,LONG,VIRTUAL
! Get the annotation styles for a line
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AnnotationGetStyles, lLine, ADDRESS(szStyles))
  END

  RETURN ReturnValue


VitSciControl.AnnotationGetLines              PROCEDURE(LONG lLine) !,LONG,VIRTUAL
! Get the number of annotation lines for a line
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AnnotationGetLines, lLine, 0)
  END

  RETURN ReturnValue


VitSciControl.AnnotationClearAll              PROCEDURE() !,VIRTUAL
! Clear the annotations from all lines
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AnnotationClearAll, 0, 0)
  END

  RETURN


VitSciControl.AnnotationSetVisible            PROCEDURE(LONG lVisible) !,VIRTUAL
! Set the visibility for the annotations for a view
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AnnotationSetVisible, lVisible, 0)
  END

  RETURN


VitSciControl.AnnotationGetVisible            PROCEDURE() !,LONG,VIRTUAL
! Get the visibility for the annotations for a view
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AnnotationGetVisible, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.AnnotationSetStyleOffset        PROCEDURE(LONG lStyle) !,VIRTUAL
! Get the start of the range of style numbers used for annotations
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AnnotationSetStyleOffset,lStyle , 0)
  END

  RETURN


VitSciControl.AnnotationGetStyleOffset        PROCEDURE() !,LONG,VIRTUAL
! Get the start of the range of style numbers used for annotations
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AnnotationGetStyleOffset, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.AddUndoAction                   PROCEDURE(LONG lToken, LONG lFlags) !,VIRTUAL
! Add a container action to the undo stack
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_AddUndoAction, lToken, lFlags)
  END

  RETURN


VitSciControl.CharPositionFromPoint           PROCEDURE(LONG X, LONG Y) !,LONG,VIRTUAL
! Find the position of a character from a point within the window.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_CharPositionFromPoint, X, Y)
  END

  RETURN ReturnValue


VitSciControl.CharPositionFromPointClose      PROCEDURE(LONG X, LONG Y) !,LONG,VIRTUAL
! Find the position of a character from a point within the window.
! Return INVALID_POSITION if not close to text.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_CharPositionFromPointClose, X, Y)
  END

  RETURN ReturnValue


VitSciControl.SetMultipleSelection            PROCEDURE(BOOL bMultipleSelection) !,VIRTUAL
! Set whether multiple selections can be made
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetMultipleSelection, bMultipleSelection, 0)
  END

  RETURN


VitSciControl.GetMultipleSelection            PROCEDURE() !,BOOL,VIRTUAL
! Whether multiple selections can be made
ReturnValue    BOOL(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetMultipleSelection, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.SetAdditionalSelectionTyping    PROCEDURE(BOOL bAdditionalSelectionTyping) !,VIRTUAL
! Set whether typing can be performed into multiple selections
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetAdditionalSelectionTyping, bAdditionalSelectionTyping, 0)
  END

  RETURN


VitSciControl.GetAdditionalSelectionTyping    PROCEDURE() !,BOOL,VIRTUAL
! Whether typing can be performed into multiple selections
ReturnValue    BOOL(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetAdditionalSelectionTyping, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.SetAdditionalCaretsBlink        PROCEDURE(BOOL bAdditionalCaretsBlink) !,VIRTUAL
! Set whether additional carets will blink
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetAdditionalCaretsBlink, bAdditionalCaretsBlink, 0)
  END

  RETURN


VitSciControl.GetAdditionalCaretsBlink        PROCEDURE() !,BOOL,VIRTUAL
! Whether additional carets will blink
ReturnValue    BOOL(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetAdditionalCaretsBlink, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.SetAdditionalCaretsVisible      PROCEDURE(BOOL bAdditionalCaretsVisible) !,VIRTUAL
! Set whether additional carets are visible
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetAdditionalCaretsVisible, bAdditionalCaretsVisible, 0)
  END

  RETURN


VitSciControl.GetAdditionalCaretsVisible      PROCEDURE() !,BOOL,VIRTUAL
! Whether additional carets are visible
ReturnValue    BOOL(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetAdditionalCaretsVisible, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.GetSelections                   PROCEDURE() !,LONG,VIRTUAL
! How many selections are there?
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetSelections, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.ClearSelections                 PROCEDURE() !,VIRTUAL
! Clear selections to a single empty stream selection
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_ClearSelections, 0, 0)
  END

  RETURN


VitSciControl.SetSelection                    PROCEDURE(LONG lCaret,LONG lAnchor) !,LONG,VIRTUAL
! Set a simple selection
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_SetSelection, lCaret, lAnchor)
  END

  RETURN ReturnValue


VitSciControl.AddSelection                    PROCEDURE(LONG lCaret,LONG lAnchor) !,LONG,VIRTUAL
! Add a selection
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_AddSelection, lCaret, lAnchor)
  END

  RETURN ReturnValue


VitSciControl.SetMainSelection                PROCEDURE(LONG lSelection) !,VIRTUAL
! Set the main selection
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetMainSelection, lSelection, 0)
  END

  RETURN


VitSciControl.GetMainSelection                PROCEDURE() !,LONG,VIRTUAL
! Which selection is the main selection
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetMainSelection, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.SetSelectionNCaret              PROCEDURE(LONG lSelection, LONG lPos) !,VIRTUAL
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetSelectionNCaret, lSelection, lPos)
  END

  RETURN

VitSciControl.GetSelectionNCaret              PROCEDURE(LONG lSelection) !,LONG,VIRTUAL
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetSelectionNCaret, lSelection, 0)
  END

  RETURN ReturnValue

VitSciControl.SetSelectionNAnchor             PROCEDURE(LONG lSelection, LONG lPosAnchor) !,VIRTUAL
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetSelectionNAnchor, lSelection, lPosAnchor)
  END

  RETURN

VitSciControl.GetSelectionNAnchor             PROCEDURE(LONG lSelection) !,LONG,VIRTUAL
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetSelectionNAnchor, lSelection, 0)
  END

  RETURN ReturnValue

VitSciControl.SetSelectionNCaretVirtualSpace  PROCEDURE(LONG lSelection, LONG lSpace) !,VIRTUAL
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetSelectionNCaretVirtualSpace, lSelection, lSpace)
  END

  RETURN

VitSciControl.GetSelectionNCaretVirtualSpace  PROCEDURE(LONG lSelection) !,LONG,VIRTUAL
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetSelectionNCaretVirtualSpace, lSelection, 0)
  END

  RETURN ReturnValue

VitSciControl.SetSelectionNAnchorVirtualSpace PROCEDURE(LONG lSelection, LONG lSpace) !,VIRTUAL
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetSelectionNAnchorVirtualSpace, lSelection, lSpace)
  END

  RETURN

VitSciControl.GetSelectionNAnchorVirtualSpace PROCEDURE(LONG lSelection) !,LONG,VIRTUAL
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetSelectionNAnchorVirtualSpace, lSelection, 0)
  END

  RETURN ReturnValue


VitSciControl.SetSelectionNStart              PROCEDURE(LONG lselection, LONG lPos) !,VIRTUAL
! Sets the position that starts the selection - this becomes the anchor.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetSelectionNStart, lselection, lPos)
  END

  RETURN


VitSciControl.GetSelectionNStart              PROCEDURE(LONG lSelection) !,LONG,VIRTUAL
! Returns the position at the start of the selection.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetSelectionNStart, lSelection, 0)
  END

  RETURN ReturnValue


VitSciControl.SetSelectionNEnd                PROCEDURE(LONG lSelection, LONG lPos) !,VIRTUAL
! Sets the position that ends the selection - this becomes the currentPosition.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetSelectionNEnd, lSelection, lPos)
  END

  RETURN


VitSciControl.GetSelectionNEnd                PROCEDURE(LONG lSelection) !,LONG,VIRTUAL
! Returns the position at the end of the selection.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetSelectionNEnd, lSelection, 0)
  END

  RETURN ReturnValue


VitSciControl.SetRectangularSelectionCaret    PROCEDURE(LONG lPos) !,VIRTUAL
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetRectangularSelectionCaret, lPos, 0)
  END

  RETURN

VitSciControl.GetRectangularSelectionCaret    PROCEDURE() !,LONG,VIRTUAL
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetRectangularSelectionCaret, 0, 0)
  END

  RETURN ReturnValue

VitSciControl.SetRectangularSelectionAnchor   PROCEDURE(LONG lPosAnchor) !,VIRTUAL
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetRectangularSelectionAnchor, lPosAnchor, 0)
  END

  RETURN

VitSciControl.GetRectangularSelectionAnchor   PROCEDURE() !,LONG,VIRTUAL
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetRectangularSelectionAnchor, 0, 0)
  END

  RETURN ReturnValue

VitSciControl.SetRectangularSelectionCaretVirtualSpace  PROCEDURE(LONG lSpace) !,VIRTUAL
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetRectangularSelectionCaretVirtualSpace, lSpace, 0)
  END

  RETURN

VitSciControl.GetRectangularSelectionCaretVirtualSpace  PROCEDURE() !,LONG,VIRTUAL
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetRectangularSelectionCaretVirtualSpace, 0, 0)
  END

  RETURN ReturnValue

VitSciControl.SetRectangularSelectionAnchorVirtualSpace PROCEDURE(LONG lSpace) !,VIRTUAL
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetRectangularSelectionAnchorVirtualSpace, lSpace, 0)
  END

  RETURN

VitSciControl.GetRectangularSelectionAnchorVirtualSpace PROCEDURE() !,LONG,VIRTUAL
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetRectangularSelectionAnchorVirtualSpace, 0, 0)
  END

  RETURN ReturnValue

VitSciControl.SetVirtualSpaceOptions          PROCEDURE(LONG lVirtualSpaceOptions) !,VIRTUAL
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetVirtualSpaceOptions, lVirtualSpaceOptions, 0)
  END

  RETURN

VitSciControl.GetVirtualSpaceOptions          PROCEDURE() !,LONG,VIRTUAL
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetVirtualSpaceOptions, 0, 0)
  END

  RETURN ReturnValue



VitSciControl.SetRectangularSelectionModifier PROCEDURE(LONG lModifier) !,VIRTUAL
! On GTK+, allow selecting the modifier key to use for mouse-based
! rectangular selection. Often the window manager requires Alt+Mouse Drag
! for moving windows.
! Valid values are SCMOD_CTRL(default), SCMOD_ALT, or SCMOD_SUPER.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetRectangularSelectionModifier, lModifier, 0)
  END

  RETURN


VitSciControl.GetRectangularSelectionModifier PROCEDURE() !,LONG,VIRTUAL
! Get the modifier key used for rectangular selection.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetRectangularSelectionModifier, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.SetAdditionalSelFore            PROCEDURE(LONG lFore) !,VIRTUAL
! Set the foreground colour of additional selections.
! Must have previously called SetSelFore with non-zero first argument for this to have an effect.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetAdditionalSelFore, lFore, 0)
  END

  RETURN


VitSciControl.SetAdditionalSelBack            PROCEDURE(LONG lBack) !,VIRTUAL
! Set the background colour of additional selections.
! Must have previously called SetSelBack with non-zero first argument for this to have an effect.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetAdditionalSelBack, lBack, 0)
  END

  RETURN


VitSciControl.SetAdditionalSelAlpha           PROCEDURE(LONG lAlpha) !,VIRTUAL
! Set the alpha of the selection.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetAdditionalSelAlpha, lAlpha, 0)
  END

  RETURN


VitSciControl.GetAdditionalSelAlpha           PROCEDURE() !,LONG,VIRTUAL
! Get the alpha of the selection.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetAdditionalSelAlpha, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.SetAdditionalCaretFore          PROCEDURE(LONG lFore) !,VIRTUAL
! Set the foreground colour of additional carets.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetAdditionalCaretFore, lFore, 0)
  END

  RETURN


VitSciControl.GetAdditionalCaretFore          PROCEDURE() !,LONG,VIRTUAL
! Get the foreground colour of additional carets.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetAdditionalCaretFore, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.RotateSelection                 PROCEDURE() !,VIRTUAL
! Set the main selection to the next selection.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_RotateSelection, 0, 0)
  END

  RETURN


VitSciControl.SwapMainAnchorCaret             PROCEDURE() !,VIRTUAL
! Swap that caret and anchor of the main selection.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SwapMainAnchorCaret, 0, 0)
  END

  RETURN


VitSciControl.ChangeLexerState                PROCEDURE(LONG lStart, LONG lEnd) !,LONG,VIRTUAL
! Indicate that the internal state of a lexer has changed over a range and therefore
! there may be a need to redraw.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_ChangeLexerState, lStart, lEnd)
  END

  RETURN ReturnValue


VitSciControl.ContractedFoldNext              PROCEDURE(LONG lLineStart) !,LONG,VIRTUAL
! Find the next line at or after lineStart that is a contracted fold header line.
! Return -1 when no more lines.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_ContractedFoldNext, lLineStart, 0)
  END

  RETURN ReturnValue


VitSciControl.VerticalCentreCaret             PROCEDURE() !,VIRTUAL
! Centre current line in window.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_VerticalCentreCaret, 0, 0)
  END

  RETURN


VitSciControl.MoveSelectedLinesUp             PROCEDURE() !,VIRTUAL
! Move the selected lines up one line, shifting the line above after the selection
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MoveSelectedLinesUp, 0, 0)
  END

  RETURN


VitSciControl.MoveSelectedLinesDown           PROCEDURE() !,VIRTUAL
! Move the selected lines down one line, shifting the line below before the selection
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MoveSelectedLinesDown, 0, 0)
  END

  RETURN


VitSciControl.SetIdentifier                   PROCEDURE(LONG lIdentifier) !,VIRTUAL
! Set the identifier reported as idFrom in notification messages.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SetIdentifier, lIdentifier, 0)
  END

  RETURN


VitSciControl.GetIdentifier                   PROCEDURE() !,LONG,VIRTUAL
! Get the identifier.
ReturnValue    LONG(FALSE)
  CODE

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GetIdentifier, 0, 0)
  END

  RETURN ReturnValue


VitSciControl.RGBAImageSetWidth               PROCEDURE(LONG lWidth) !,VIRTUAL
! Set the width for future RGBA image data.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_RGBAImageSetWidth, lWidth, 0)
  END

  RETURN


VitSciControl.RGBAImageSetHeight              PROCEDURE(LONG lHeight) !,VIRTUAL
! Set the height for future RGBA image data.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_RGBAImageSetHeight, lHeight, 0)
  END

  RETURN


VitSciControl.MarkerDefineRGBAImage           PROCEDURE(LONG lMarkerNumber, *STRING sPixels) !,VIRTUAL
! Define a marker from RGBA data.
! It has the width and height from RGBAImageSetWidth/Height
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_MarkerDefineRGBAImage, lMarkerNumber, ADDRESS(sPixels))
  END

  RETURN


VitSciControl.RegisterRGBAImage               PROCEDURE(LONG lType, *STRING sPixels) !,VIRTUAL
! Register an RGBA image for use in autocompletion lists.
! It has the width and height from RGBAImageSetWidth/Height
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_RegisterRGBAImage, lType, ADDRESS(sPixels))
  END

  RETURN


VitSciControl.ScrollToStart                   PROCEDURE() !,VIRTUAL
! Scroll to start of document.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_ScrollToStart, 0, 0)
  END

  RETURN


VitSciControl.ScrollToEnd                     PROCEDURE() !,VIRTUAL
! Scroll to end of document.
  CODE

  IF SELF.bInitialised
     SELF.SendMessage(SCI_ScrollToEnd, 0, 0)
  END

  RETURN






! =======================================================================================
! VitSciControl.SetTechnology
! purpose:
! inputs :  technology
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetTechnology  PROCEDURE(LONG technology) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETTECHNOLOGY, technology, 0)
  END

  RETURN                                    ! Exit Procedure

! =======================================================================================
! VitSciControl.GetTechnology
! purpose:
! inputs :
! outputs:  technology
! returns:
! =======================================================================================
VitSciControl.GetTechnology  PROCEDURE()    !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETTECHNOLOGY, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.CreateLoader
! purpose:
! inputs :  initial memory allocation in bytes
! outputs:  Document pointer
! returns:
! =======================================================================================
VitSciControl.CreateLoader   PROCEDURE(LONG lBytes) !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_CREATELOADER, lBytes, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure

! =======================================================================================
! VitSciControl.StartRecord
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.StartRecord PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STARTRECORD, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.StopRecord
! purpose:
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.StopRecord  PROCEDURE()       !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_STOPRECORD, 0, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetLexer
! purpose:
! inputs :  lLexer
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetLexer    PROCEDURE(LONG lLexer) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETLEXER, lLexer, 0)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetLexer
! purpose:
! inputs :
! outputs:
! returns:  LONG
! =======================================================================================
VitSciControl.GetLexer    PROCEDURE()       !,LONG,VIRTUAL

ReturnValue LONG,AUTO

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETLEXER, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN(ReturnValue)                       ! Exit Procedure


! =======================================================================================
! VitSciControl.Colourise
! purpose:
! inputs :  lStart
!           lEnd
! outputs:
! returns:
! =======================================================================================
VitSciControl.Colourise   PROCEDURE(LONG lStart, LONG lEnd) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_COLOURISE, lStart, lEnd)
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetProperty
! purpose:
! inputs :  szKey
!           szValue
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetProperty PROCEDURE(*CSTRING szKey, *CSTRING szValue) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETPROPERTY, ADDRESS(szKey), ADDRESS(szValue))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetKeyWords
! purpose:
! inputs :  lKeywordSet
!           szKeyWords
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetKeyWords PROCEDURE(LONG lKeywordSet, *CSTRING szKeyWords) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETKEYWORDS, lKeywordSet, ADDRESS(szKeyWords))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.SetLexerLanguage
! purpose:
! inputs :
!           szLanguage
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetLexerLanguage    PROCEDURE(*CSTRING szLanguage) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_SETLEXERLANGUAGE, 0, ADDRESS(szLanguage))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.LoadLexerLibrary
! purpose:
! inputs :  szPath
! outputs:
! returns:
! =======================================================================================
VitSciControl.LoadLexerLibrary    PROCEDURE(*CSTRING szPath) !,VIRTUAL

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.SendMessage(SCI_LOADLEXERLIBRARY, 0, ADDRESS(szPath))
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.GetProperty
! purpose:  Retrieve a "property" value previously set with SetProperty.
! inputs :  szKey
! outputs:  szBuf
! returns:
! =======================================================================================
VitSciControl.GetProperty PROCEDURE(*CSTRING szKey, *CSTRING szBuf) !,LONG,VIRTUAL

ReturnValue LONG,AUTO                                               ! AutoCheck: was LONG(FALSE) - set before it is read, so that starting value is never used

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETPROPERTY, ADDRESS(szKey), ADDRESS(szBuf))
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.GetPropertyExpanded
! purpose:  Retrieve a "property" value previously set with SetProperty,
!           with "$()" variable replacement on returned buffer.
! inputs :  szKey
! outputs:  szBuf
! returns:
! =======================================================================================
VitSciControl.GetPropertyExpanded  PROCEDURE(*CSTRING szKey, *CSTRING szBuf) !,LONG,VIRTUAL

ReturnValue LONG,AUTO                                                        ! AutoCheck: was LONG(FALSE) - set before it is read, so that starting value is never used

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETPROPERTYEXPANDED, ADDRESS(szKey), ADDRESS(szBuf))
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure



! =======================================================================================
! VitSciControl.GetPropertyInt
! purpose:  Retrieve a "property" value previously set with SetProperty,
!           interpreted as an int AFTER any "$()" variable replacement.
! inputs :  szKey
! outputs:
! returns:  PropertyInt
! =======================================================================================
VitSciControl.GetPropertyInt PROCEDURE(*CSTRING szKey) !,LONG,VIRTUAL

ReturnValue LONG,AUTO                                  ! AutoCheck: was LONG(FALSE) - set before it is read, so that starting value is never used

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETPROPERTYINT, ADDRESS(szKey), 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.GetStyleBitsNeeded
! purpose:  Retrieve the number of bits the current lexer needs for styling.
! inputs :
! outputs:
! returns:  StyleBitsNeeded
! =======================================================================================
VitSciControl.GetStyleBitsNeeded   PROCEDURE() !,LONG,VIRTUAL

ReturnValue LONG,AUTO                          ! AutoCheck: was LONG(FALSE) - set before it is read, so that starting value is never used

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETSTYLEBITSNEEDED, 0, 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.GetLexerLanguage
! purpose:  Retrieve the name of the lexer.
! inputs :
! outputs:  szText
! returns:  Return the length of the text.
! =======================================================================================
VitSciControl.GetLexerLanguage  PROCEDURE(*CSTRING szText) !,LONG,VIRTUAL

ReturnValue LONG,AUTO                                      ! AutoCheck: was LONG(FALSE) - set before it is read, so that starting value is never used

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_GETLEXERLANGUAGE, 0, ADDRESS(szText))
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure

! =======================================================================================
! VitSciControl.PrivateLexerCall
! purpose:  For private communication between an application and a known lexer.
! inputs :  lOperation
!           lPointer
! outputs:
! returns:
! =======================================================================================
VitSciControl.PrivateLexerCall  PROCEDURE(LONG lOperation, LONG lPointer) !,LONG,VIRTUAL

ReturnValue LONG,AUTO                                                     ! AutoCheck: was LONG(FALSE) - set before it is read, so that starting value is never used

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_PRIVATELEXERCALL, lOperation, lPointer)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.PropertyNames
! purpose:  Retrieve a '\n' separated list of properties understood by the current lexer.
! inputs :
! outputs:  szNames
! returns:
! =======================================================================================
VitSciControl.PropertyNames  PROCEDURE(*CSTRING szNames) !,LONG,VIRTUAL

ReturnValue LONG,AUTO                                    ! AutoCheck: was LONG(FALSE) - set before it is read, so that starting value is never used

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_PROPERTYNAMES, 0, ADDRESS(szNames))
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.PropertyType
! purpose:  Retrieve the type of a property.
! inputs :  szName
! outputs:
! returns:  PropertyType
! =======================================================================================
VitSciControl.PropertyType   PROCEDURE(*CSTRING szName) !,LONG,VIRTUAL

ReturnValue LONG,AUTO                                   ! AutoCheck: was LONG(FALSE) - set before it is read, so that starting value is never used

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_PROPERTYTYPE, ADDRESS(szName), 0)
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.DescribeProperty
! purpose:  Describe a property.
! inputs :  szName
! outputs:  szDescription
! returns:
! =======================================================================================
VitSciControl.DescribeProperty  PROCEDURE(*CSTRING szName, *CSTRING szDescription) !,LONG,VIRTUAL

ReturnValue LONG,AUTO                                                              ! AutoCheck: was LONG(FALSE) - set before it is read, so that starting value is never used

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_DESCRIBEPROPERTY, ADDRESS(szName), ADDRESS(szDescription))
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.DescribeKeyWordSets
! purpose:  Retrieve a '\n' separated list of descriptions of the keyword sets understood by the current lexer.
! inputs :
! outputs:  szDescriptions
! returns:
! =======================================================================================
VitSciControl.DescribeKeyWordSets  PROCEDURE(*CSTRING szDescriptions) !,LONG,VIRTUAL

ReturnValue LONG,AUTO                                                 ! AutoCheck: was LONG(FALSE) - set before it is read, so that starting value is never used

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     ReturnValue = SELF.SendMessage(SCI_DESCRIBEKEYWORDSETS, 0, ADDRESS(szDescriptions))
  ELSE
     ReturnValue = 0
  END

  RETURN ReturnValue                        ! Exit Procedure


!§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§
! PROTECTED methods of the class
!§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§


! =======================================================================================
! VitSciControl.GetWindowRect
! purpose:  Get client coordinates for bounding region
! outputs:  SELF.rc is filled with proper client coordinates
! inputs :
! returns:
! =======================================================================================
VitSciControl.GetWindowRect         PROCEDURE() !,PROTECTED

pt  LIKE(POINT)

  CODE   ! Enter Procedure

  IF SELF.bInitialised = TRUE
     !get position of the region
     !====================================================================
     GetWindowRect(SELF.hWndRegion, SELF.rc)

     !convert upper left to client coordinates
     !====================================================================
     pt.x = SELF.rc.left
     pt.y = SELF.rc.top
     ScreenToClient(SELF.W{PROP:Handle},pt)
     SELF.rc.left = pt.x - 1
     SELF.rc.top = pt.y - 1

     !convert lower right to client coordinates
     !====================================================================
     pt.x = SELF.rc.right
     pt.y = SELF.rc.bottom
     ScreenToClient(SELF.W{PROP:Handle},pt)
     SELF.rc.right = pt.x + 1
     SELF.rc.bottom = pt.y + 1
  END

  RETURN ! Exit Procedure


! =======================================================================================
! VitSciControl.SetWindowPos
! purpose:  Position the control window
! outputs:
! inputs :
! returns:
! =======================================================================================
VitSciControl.SetWindowPos          PROCEDURE() !,PROTECTED

  CODE                                             ! Enter Procedure

  IF SELF.bInitialised = TRUE
     !reposition the control
     !====================================================================
     IF SELF.hWnd <> 0
        InvalidateRect(SELF.hWnd,0,0)
        SetWindowPos(SELF.hWnd, 0,                 |
                     SELF.rc.left , SELF.rc.top,   |
                     SELF.rc.right - SELF.rc.left, |
                     SELF.rc.bottom - SELF.rc.top, BOR(SWP_NOZORDER, CHOOSE(SELF.GetHide() = FALSE,SWP_SHOWWINDOW,SWP_HIDEWINDOW)))
     END
  END

  RETURN                                           ! Exit Procedure


! =======================================================================================
! VitSciControl.SendMessage
! purpose:  Provide access to scintilla control the fast way
! outputs:
! inputs :
! returns:
! =======================================================================================
VitSciControl.SendMessage PROCEDURE(LONG uMsg, LONG wParam, LONG lParam) !LONG,PROTECTED,PROC

ReturnValue LONG,AUTO

  CODE                                                 ! Enter Procedure

  IF SELF.bInitialised = TRUE AND SELF.SciMsgProc <> 0 ! no function while the control's window is not made
     ReturnValue = CallSciMsgProc(SELF.SciMsgProc, SELF.SciMsgPtr, uMsg, wParam, lParam)
  ELSE
     ReturnValue = FALSE
  END

  RETURN(ReturnValue)                                  ! Exit Procedure


!§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§
! WindowComponent Callback Methods
!§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§§

! =======================================================================================
! VitSciControl.Kill
! purpose:  The Kill method releases any memory allocated during the life of the object
!           and performs any other required termination code.
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.Kill PROCEDURE

  CODE                                   ! Enter Procedure

  IF SELF.bInitialised = TRUE

     ! Destroy the Window
     IF SELF.hWnd <> 0
        DestroyWindow(SELF.hWnd)
        SubClassed.hWnd = SELF.hWnd      ! its row of the subclassed windows goes with it
        GET(SubClassed,+SubClassed.hWnd)
        IF ~ERRORCODE() THEN DELETE(SubClassed).
        SELF.hWnd = 0
        SELF.SciMsgProc = 0
        SELF.SciMsgPtr = 0
     END

     ! Unsubclass the ClientWndProc
     IF OrigClientWndProc <> 0
        SELF.W{PROP:ClientWndProc} = OrigClientWndProc

        ! This next bit of code handles the LIFO queue
        ! of windows subclassed on this thread
        !---------------------------------------------
        ! Pop Top Entry off LIFO queue
        IF RECORDS(SubClassedClient)
           GET(SubClassedClient,1)
           DELETE(SubClassedClient)
        END
        ! Get Top Entry of LIFO queue
        IF RECORDS(SubClassedClient)
           GET(SubClassedClient,1)
        ELSE
           CLEAR(SubClassedClient)
        END

     END

     ! Not initialised any more
     SELF.bInitialised = FALSE
  END

  RETURN                                 ! Exit Procedure


! =======================================================================================
! VitSciControl.Reset
! purpose:  The Reset method resets the object's data if needed or if Force is TRUE.
! inputs :  (BYTE Force)
! outputs:
! returns:
! =======================================================================================
VitSciControl.Reset PROCEDURE(BYTE Force)

  CODE                                      ! Enter Procedure

  IF SELF.bInitialised
     SELF.GetWindowRect()
     SELF.SetWindowPos()
  END

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.ResetRequired
! purpose:  The ResetRequired method determines whether the objects data needs to be
!           refreshed.  A TRUE return value indicates a refresh occurred and a screen
!           redraw is necessary.
! inputs :
! outputs:
! returns:  BYTE
! =======================================================================================
VitSciControl.ResetRequired PROCEDURE !,BYTE

ReturnValue BYTE,AUTO

  CODE                                      ! Enter Procedure

  ReturnValue = FALSE

  RETURN ReturnValue                        ! Exit Procedure


! =======================================================================================
! VitSciControl.SetAlerts
! purpose:  The SetAlerts method alerts standard keystrokes for the control associated
!           with the window componet's object.
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.SetAlerts PROCEDURE

  CODE                                      ! Enter Procedure

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.TakeEvent
! purpose:  Process the current ACCEPT loop event.
!           The TakeEvent method processes all window events and returns a value indicating
!           whether ACCEPT loop processing is complete and should stop.
! inputs :
! outputs:
! returns:  BYTE
!           Level:Benign to indicate processing of this event should continue normally
!           Level:Notify to indicate processing is completed for this event
!                                and the ACCEPT loop should CYCLE
!           Level:Fatal to indicate the event could not be processed
!                                and the ACCEPT loop should BREAK
! =======================================================================================
VitSciControl.TakeEvent PROCEDURE !,BYTE

ReturnValue BYTE,AUTO

  CODE                                      ! Enter the procedure

  ReturnValue = Level:Benign                ! initialise ReturnValue

  CASE EVENT()                              ! What event occurred?
  OF EVENT:OpenWindow                       !   OpenWindow
     ReturnValue = SELF.TakeOpenWindow()    !       call event handler
!     DO PaintBorder
  OF EVENT:GainFocus                        !   GainFocus
     ReturnValue = SELF.TakeGainFocus()     !       call event handler
!     DO PaintBorder
  OF EVENT:Sized                            !   Sized
     ReturnValue = SELF.TakeSized()         !       call event handler
!     DO PaintBorder
  OF EVENT:AlertKey                         !   AlertKey
     ReturnValue = SELF.TakeAlertKey()      !       call event handler
  END                                       ! End of Event Processor

  RETURN ReturnValue                        ! Exit the procedure

! #Removed unused routine: PaintBorder ROUTINE
!  DATA
!lb          LIKE(LOGBRUSH)
!hOldBrush   UNSIGNED,AUTO
!hBrush      UNSIGNED,AUTO
!hDC         UNSIGNED,AUTO
! #Removed as not used: hCheckBox   UNSIGNED
! #Removed as not used: rVal        UNSIGNED

!  CODE
!  lb.lbStyle = BS_SOLID
!  lb.lbColor = 0B99D7FH
!  lb.lbHatch = 0
!  hBrush = CreateBrushIndirect(lb)
!  hDC = getWindowDC(SELF.hwnd)
!  hOldBrush = SelectObject(hDC,hBrush)
!  ExtFloodFill(hDC,0,0,COLOR:BLACK,FLOODFILLSURFACE)
!  SelectObject(hDC,hOldBrush)
!  DeleteObject(hBrush)
!  ReleaseDC(SELF.hwnd,hDC)
!  EXIT

! =======================================================================================
! VitSciControl.Update
! purpose:  Get VIEW data for the selected item.
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.Update PROCEDURE

  CODE                                      ! Enter Procedure

  RETURN                                    ! Exit Procedure


! =======================================================================================
! VitSciControl.UpdateWindow
! purpose:  The UpdateWindow method updates the controls on the window based upon
!           certain conditions set by the WindowComponent object.
! inputs :
! outputs:
! returns:
! =======================================================================================
VitSciControl.UpdateWindow PROCEDURE

  CODE                                      ! Enter Procedure

  RETURN                                    ! Exit Procedure



WindowProc     PROCEDURE(UNSIGNED hWnd, |
                         UNSIGNED uMsg, |
                         LONG wParam,   |
                         LONG lParam)   !,LONG,PASCAL

lb          LIKE(LOGBRUSH)
hOldBrush   UNSIGNED
hBrush      UNSIGNED
hDC         UNSIGNED
! #Removed as not used: hCheckBox   UNSIGNED
rVal        UNSIGNED
! #Removed as not used: _hwnd       UNSIGNED
crColor     ULONG
crBrush     ULONG(0B99D7FH)
thisControl &VitSciControl,AUTO
pressX      LONG,AUTO
pressY      LONG,AUTO
pressT      LONG,AUTO                   ! the milliseconds since the last press with Ctrl held

  CODE                                                                                 ! Enter Procedure

  SubClassed.hWnd = hwnd
  GET(SubClassed,+SubClassed.hWnd)
  ASSERT(~ERRORCODE())
  OrigWindowProc &= SubClassed.WndProc

  CASE uMsg
  OF 0100h                                                                             ! WM_KEYDOWN: Ctrl+S and the find keys are the owner's (VitStyle)
     IF wParam = 53h AND GetKeyState(11h) < 0 AND GetKeyState(12h) >= 0                ! Ctrl without Alt: AltGr+S may be a letter
        IF ~BAND(lParam, 40000000h)                                                    ! the press itself, not a repeat of a held key
           thisControl &= GetWindowLong(hwnd, GWL_USERDATA)
           IF ~thisControl &= NULL THEN POST(SCIEV:Save, thisControl.feq, thisControl.thread).
        END
        RETURN 0
     END
     IF (wParam = 46h OR wParam = 48h) AND GetKeyState(11h) < 0 AND GetKeyState(12h) >= 0 AND GetKeyState(10h) >= 0 ! Ctrl+F, Ctrl+H: Ctrl alone
        IF ~BAND(lParam, 40000000h)                                                    ! the press itself, not a repeat
           thisControl &= GetWindowLong(hwnd, GWL_USERDATA)
           IF ~thisControl &= NULL THEN POST(CHOOSE(wParam = 46h, SCIEV:Find, SCIEV:Replace), thisControl.feq, thisControl.thread).
        END
        RETURN 0
     END
     IF wParam = 4Bh AND GetKeyState(11h) < 0 AND GetKeyState(12h) >= 0 AND GetKeyState(10h) >= 0 ! Ctrl+K: Ctrl alone
        IF ~BAND(lParam, 40000000h)                                                    ! the press itself, not a repeat
           thisControl &= GetWindowLong(hwnd, GWL_USERDATA)
           IF ~thisControl &= NULL THEN POST(SCIEV:Copies, thisControl.feq, thisControl.thread).
        END
        RETURN 0
     END
     IF wParam = 72h AND GetKeyState(11h) >= 0 AND GetKeyState(12h) >= 0               ! F3, Shift+F3: neither Ctrl nor Alt held
        thisControl &= GetWindowLong(hwnd, GWL_USERDATA)
        IF ~thisControl &= NULL THEN POST(CHOOSE(GetKeyState(10h) < 0, SCIEV:FindPrev, SCIEV:FindNext), thisControl.feq, thisControl.thread).
        RETURN 0
     END
     IF wParam = 1Bh AND GetKeyState(11h) >= 0 AND GetKeyState(12h) >= 0 AND GetKeyState(10h) >= 0 ! Esc alone: the owner is told, and
        thisControl &= GetWindowLong(hwnd, GWL_USERDATA)                               !   the control still gets the key
        IF ~thisControl &= NULL THEN POST(SCIEV:Esc, thisControl.feq, thisControl.thread).
     END
     IF wParam = 47h AND GetKeyState(11h) < 0 AND GetKeyState(12h) >= 0 AND GetKeyState(10h) >= 0 ! Ctrl+G: Ctrl alone (VitStyle)
        IF ~BAND(lParam, 40000000h)                                                    ! the press itself, not a repeat
           thisControl &= GetWindowLong(hwnd, GWL_USERDATA)
           IF ~thisControl &= NULL THEN POST(SCIEV:Goto, thisControl.feq, thisControl.thread).
        END
        RETURN 0
     END
     IF wParam = 46h AND GetKeyState(11h) < 0 AND GetKeyState(12h) >= 0 AND GetKeyState(10h) < 0 ! Ctrl+Shift+F, no Alt (VitStyle)
        IF ~BAND(lParam, 40000000h)                                                    ! the press itself, not a repeat
           thisControl &= GetWindowLong(hwnd, GWL_USERDATA)
           IF ~thisControl &= NULL THEN POST(SCIEV:FindAll, thisControl.feq, thisControl.thread).
        END
        RETURN 0
     END
  OF 0102h                                                                             ! WM_CHAR: the characters of Ctrl+S, Ctrl+F, Ctrl+H and Ctrl+K are not text (VitStyle)
     IF wParam = 07h THEN RETURN 0.                                                    ! Ctrl+G's character is not text either (VitStyle)
     IF wParam = 13h OR wParam = 06h OR wParam = 0Bh THEN RETURN 0.
     IF wParam = 08h AND GetKeyState(11h) < 0 AND GetKeyState(12h) >= 0 THEN RETURN 0. ! Ctrl+H; Backspace alone is the same character
  OF 0104h                                                                             ! WM_SYSKEYDOWN: Alt+Left and Alt+Right are Back and Forward (VitStyle)
     IF (wParam = 25h OR wParam = 27h) AND GetKeyState(10h) >= 0                       ! without Shift: Alt+Shift+arrow is Scintilla's
        thisControl &= GetWindowLong(hwnd, GWL_USERDATA)
        IF ~thisControl &= NULL THEN POST(CHOOSE(wParam = 25h, SCIEV:Back, SCIEV:Forward), thisControl.feq, thisControl.thread).
        RETURN 0
     END
  OF 0201h                                                                             ! WM_LBUTTONDOWN: with Ctrl held, the character a Ctrl+click starts on (VitStyle)
     thisControl &= GetWindowLong(hwnd, GWL_USERDATA)
     IF ~thisControl &= NULL
        thisControl.CtrlDownPosition = -1
        IF BAND(wParam, 12) = 8 AND GetKeyState(12h) >= 0                              ! MK_CONTROL without MK_SHIFT, and Alt not held
           pressX = BAND(lParam, 0FFFFh)
           pressY = BAND(BSHIFT(lParam, -16), 0FFFFh)
           pressT = GetMessageTime() - thisControl.CtrlDownTime
           IF pressT < 0 OR pressT > GetDoubleClickTime()                              |
              OR ABS(pressX - thisControl.CtrlDownX) > GetSystemMetrics(36)            | ! SM_CXDOUBLECLK
              OR ABS(pressY - thisControl.CtrlDownY) > GetSystemMetrics(37)            ! SM_CYDOUBLECLK
              thisControl.CtrlClickTaken = 0                                           ! not a double-click: a click of its own
           END
           thisControl.CtrlDownTime = GetMessageTime()
           thisControl.CtrlDownX = pressX
           thisControl.CtrlDownY = pressY
           IF thisControl.CtrlClickTaken THEN RETURN 0.                                ! the second press of a Ctrl+click the owner has acted on
           thisControl.CtrlDownPosition = thisControl.CharPositionFromPointClose(BAND(lParam, 0FFFFh), BAND(BSHIFT(lParam, -16), 0FFFFh))
        END
     END
  OF 0202h                                                                             ! WM_LBUTTONUP: Ctrl still held, on the character it went down on, is a Ctrl+click (VitStyle)
     rVal = CallWindowProc(OrigWindowProc, hWnd, uMsg, wParam, lParam )
     thisControl &= GetWindowLong(hwnd, GWL_USERDATA)
     IF ~thisControl &= NULL
        IF BAND(wParam, 8) AND thisControl.CtrlDownPosition >= 0
           IF thisControl.CharPositionFromPointClose(BAND(lParam, 0FFFFh), BAND(BSHIFT(lParam, -16), 0FFFFh)) = thisControl.CtrlDownPosition
              IF thisControl.WordEndPosition(thisControl.CtrlDownPosition, TRUE) > thisControl.CtrlDownPosition ! a character of a word
                 thisControl.HotSpotClickPosition = thisControl.CtrlDownPosition
                 thisControl.HotSpotModifiers = SCMOD_CTRL
                 POST(SCIEV:Click, thisControl.feq, thisControl.thread)
              END
           END
        END
        thisControl.CtrlDownPosition = -1
     END
     RETURN(rVal)
  OF WM_PAINT
     rVal = CallWindowProc(OrigWindowProc, hWnd, uMsg, wParam, lParam )

     thisControl &= GetWindowLong(hwnd, GWL_USERDATA)
     IF ~thisControl &= NULL AND thisControl.bThemed
        hDC = getWindowDC(hwnd)
        crColor = GetPixel(hDC,0,0)
        IF crColor <> crBrush
           lb.lbStyle = BS_SOLID
           lb.lbColor = crBrush
           lb.lbHatch = 0
           hBrush = CreateBrushIndirect(lb)
           hOldBrush = SelectObject(hDC,hBrush)
           ExtFloodFill(hDC,0,0,crColor,FLOODFILLSURFACE)
           SelectObject(hDC,hOldBrush)
           DeleteObject(hBrush)
        END
        ReleaseDC(hwnd,hDC)
     END

     RETURN(rVal)
  END

  RETURN CallWindowProc(OrigWindowProc, hWnd, uMsg, wParam, lParam )
                                            ! Exit Procedure

! =======================================================================================
! ClientWndProc
! purpose:  The ClientWindow Procedure Callback
! inputs :  UNSIGNED hWnd - The handle of the window receiving the message
!           UNSIGNED uMsg - The message
!           LONG wParam   - The wParam data of the message (depends on uMsg)
!           LONG lParam   - The lParam data of the message (depends on uMsg)
! outputs:
! returns:  LONG - The return value of the message processing
! =======================================================================================
ClientWndProc  PROCEDURE(UNSIGNED hWnd, |
                         UNSIGNED uMsg, |
                         LONG wParam,   |
                         LONG lParam)   !,LONG,PASCAL

NM          &NMHDR,AUTO
SCN         &SCNotification,AUTO
thisControl &VitSciControl,AUTO
szClassName CSTRING(32),AUTO
hwndControl LONG,AUTO
  OMIT('End_Omit')
SCNotification          GROUP,TYPE
NotifyHeader              LIKE(NMHDR)
Position                  LONG          ! SCN_STYLENEEDED, SCN_MODIFIED, SCN_DWELLSTART,
                                        ! SCN_DWELLEND, SCN_CALLTIPCLICK,
                                        ! SCN_HOTSPOTCLICK, SCN_HOTSPOTDOUBLECLICK
ch                        LONG          ! SCN_CHARADDED, SCN_KEY
modifiers                 LONG          ! SCN_KEY, SCN_HOTSPOTCLICK, SCN_HOTSPOTDOUBLECLICK
modificationType          LONG          ! SCN_MODIFIED
pszText                   LONG          ! SCN_MODIFIED
length                    LONG          ! SCN_MODIFIED
linesAdded                LONG          ! SCN_MODIFIED
message                   LONG          ! SCN_MACRORECORD
wParam                    LONG          ! SCN_MACRORECORD
lParam                    LONG          ! SCN_MACRORECORD
line                      LONG          ! SCN_MODIFIED
foldLevelNow              LONG          ! SCN_MODIFIED
foldLevelPrev             LONG          ! SCN_MODIFIED
margin                    LONG          ! SCN_MARGINCLICK
listType                  LONG          ! SCN_USERLISTSELECTION
x                         LONG          ! SCN_DWELLSTART, SCN_DWELLEND
y                         LONG          ! SCN_DWELLSTART, SCN_DWELLEND
                        END
  !End_Omit

  CODE                                    ! Enter Procedure

  CASE uMsg
  OF WM_CONTEXTMENU
     IF hWnd = SubClassedClient.hWnd
        szClassName = ''
        IF GetClassName(wParam, szClassName, 32) <> 0
           IF szClassName = 'Scintilla'
              thisControl &= GetWindowLong(wParam, GWL_USERDATA)
              IF ~thisControl &= NULL
                 POST(thisControl.lContextMenuEvent,thisControl.feq)
              END
           END
        END
     END

  OF WM_COMMAND
     IF BSHIFT(BAND(wParam,0ffff0000h),-16) = SCEN_CHANGE
        hwndControl = GetDlgItem(hWnd, BAND(wParam,0ffffh))
        IF hwndControl <> 0
           szClassName = ''
           IF GetClassName(hwndControl, szClassName, 32) <> 0
              IF szClassName = 'Scintilla'
                 thisControl &= GetWindowLong(hwndControl, GWL_USERDATA)
                 IF ~thisControl &= NULL
                    POST(SCEN_CHANGE,thisControl.feq,thisControl.thread)
                 END
              END
           END
        END
     ELSIF BSHIFT(BAND(wParam,0ffff0000h),-16) = SCEN_SETFOCUS
        hwndControl = GetDlgItem(hWnd, BAND(wParam,0ffffh))
        IF hwndControl <> 0
           szClassName = ''
           IF GetClassName(hwndControl, szClassName, 32) <> 0
              IF szClassName = 'Scintilla'
                 thisControl &= GetWindowLong(hwndControl, GWL_USERDATA)
                 IF ~thisControl &= NULL
                    POST(SCEN_SETFOCUS,thisControl.feq,thisControl.thread)
                 END
              END
           END
        END
     ELSIF BSHIFT(BAND(wParam,0ffff0000h),-16) = SCEN_KILLFOCUS
        hwndControl = GetDlgItem(hWnd, BAND(wParam,0ffffh))
        IF hwndControl <> 0
           szClassName = ''
           IF GetClassName(hwndControl, szClassName, 32) <> 0
              IF szClassName = 'Scintilla'
                 thisControl &= GetWindowLong(hwndControl, GWL_USERDATA)
                 IF ~thisControl &= NULL
                    POST(SCEN_KILLFOCUS,thisControl.feq,thisControl.thread)
                 END
              END
           END
        END
     END

  OF WM_NOTIFY
     NM &= (lParam)
     !--------------------------------------------------------------
     ! When the Scintilla edit control was created, we gave it an id.
     ! This and the hWnd of the control can be used for identification
     ! of the notification message.  To get the hwnd of the control
     ! we placed the address of our class instance in the USERDATA of
     ! thecontrol window.
     ! Notify messages can come from anywhere and there may be other
     ! controls that generate notification messages that are using the
     ! USERDATA in their window for some purpose.
     ! Before assigning the class reference, we need to know that
     ! the window that sent the notification message is one of our
     ! scintilla control windows.  We check by looking at the window
     ! class of the notification window.
     ! If we find our class name, we know it is our control and that
     ! the USERDATA contains the address of the class. We then use it
     ! to reference our class.
     !--------------------------------------------------------------
     szClassName = ''
     IF GetClassName(NM.hwndFrom, szClassName, 32) <> 0
        IF szClassName = 'Scintilla'
           thisControl &= GetWindowLong(NM.hwndFrom, GWL_USERDATA)
           IF ~thisControl &= NULL
              CASE NM.Code
              OF   SCN_MARGINCLICK
                 SCN &= (lParam)
                 thisControl.MarginClickPosition = SCN.Position
                 thisControl.MarginClickModifiers = SCN.modifiers
                 IF NM.hwndFrom = thisControl.hWnd AND NM.idFrom = thisControl.id
                    POST(NM.Code,thisControl.feq,thisControl.thread)
                 END
              OF   SCN_HOTSPOTCLICK       |
              OROF SCN_HOTSPOTDOUBLECLICK
                 SCN &= (lParam)
                 thisControl.HotSpotClickPosition = SCN.Position
                 thisControl.HotSpotModifiers = SCN.modifiers
                 IF NM.hwndFrom = thisControl.hWnd AND NM.idFrom = thisControl.id
                    POST(NM.Code,thisControl.feq,thisControl.thread)
                 END
              OF   SCN_UPDATEUI
                 SCN &= (lParam)
                 thisControl.Updated = SCN.updated
                 IF NM.hwndFrom = thisControl.hWnd AND NM.idFrom = thisControl.id
                    POST(NM.Code,thisControl.feq,thisControl.thread)
                 END
              OF   SCN_DWELLSTART         |
              OROF SCN_DWELLEND
                 SCN &= (lParam)
                 thisControl.DwellX = SCN.x
                 thisControl.DwellY = SCN.y
                 IF NM.hwndFrom = thisControl.hWnd AND NM.idFrom = thisControl.id
                    POST(NM.Code,thisControl.feq,thisControl.thread)
                 END
              OF   SCN_DOUBLECLICK
              !   SCN &= (lParam)
              !   thisControl.HotSpotClickPosition = SCN.Position
              !   IF NM.hwndFrom = thisControl.hWnd AND NM.idFrom = thisControl.id
              !      POST(NM.Code,thisControl.feq,thisControl.thread)
              !   END
              END
           END
        END
     END
  END

  RETURN CallWindowProc(OrigClientWndProc, hWnd, uMsg, wParam, lParam )
  ! Exit Procedure

