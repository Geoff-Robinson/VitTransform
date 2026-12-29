! VitStyle - the rule-selection chooser: pick what runs, watch it run on your
! own source, and save the choice as a named profile.
! (c) 2019-2026 Geoffrey C. Robinson.  vitessegr AT gmail DOT com
! Released under the MIT License - see LICENSE.
!
!
! usage:  VitStyle [rulefile]          (default vitrules.txt, and it says so on screen)
!
! Shows every GROUP/CHOICE of the rule file with its resolved state, lets the
! user pick a shipped STYLE or a saved profile, toggle groups, and save the
! result as a named PROFILE in VitStyle.profiles.txt NEXT TO THE EXE. A profile
! is one STYLE line (names only, never line numbers; name members express
! deselection), a SETTINGS line carrying its alignment settings, and a LASTUSED
! marker naming the profile saved last - the one the chooser opens on.
!
! THE HONESTY INVARIANT: this program decides NOTHING. The
! checkboxes merely edit an override list that is fed to VitRules.Resolve -
! the SAME resolver the VitTransform CLI uses - and every state shown is read
! back from the resolved groups queue; the effective-selection panel is the
! engine's own SelectionTable output. Preview-vs-real divergence is impossible
! by construction.
!
! Group descriptions are harvested from the comment block immediately
! preceding each GROUP line in the rule file (the files are already commented
! in exactly that shape - no new DOC syntax).
!
!
! the RULE WORKBENCH - write/lint/test/save USER rules into
! VitStyle.rules.txt next to the exe. The user file is
! auto-loaded NON-FATALLY at startup (validated on a scratch VitRules first;
! broken -> message + skipped, the workbench still opens). All draft work runs on
! the scratch wbRl/wbEng - the live set changes only through Save's full reload.
!
  PROGRAM

  INCLUDE('KEYCODES.CLW'),ONCE                                                         ! MouseLeft2 for the ALRT double-click (not in EQUATES.CLW;
                                                                                       ! template apps include it for you, a hand-coded PROGRAM must ask)
  INCLUDE('StringTheory.inc'),ONCE
  INCLUDE('VitTokenize.inc'),ONCE
  INCLUDE('VitRules.inc'),ONCE
  INCLUDE('VitSymbols.inc'),ONCE                                                       ! the live-preview engine (same classes VitTransform links)
  INCLUDE('VitMatch.inc'),ONCE
  INCLUDE('VitRewrite.inc'),ONCE
  INCLUDE('VitTimer.inc'),ONCE
  INCLUDE('VitEngine2.inc'),ONCE
  INCLUDE('VitSci.inc'),ONCE                                                           ! the Before pane as an editor: the Scintilla control
  INCLUDE('CWSYNCHM.INC'),ONCE                                                         ! the lock on the boxes the viewer's messages wait in
  INCLUDE('VitRegex.inc'),ONCE                                                         ! the Regex tick of the editor's find row

  MAP
    CmdArg(LONG pN),STRING                                                             ! word pN of the command line, blank when there is none
    LoadEverything()
    ChgApply()                                                                         ! Apply this change: the change picked in the Changes list written into the editor
    ChgApplyShow()                                                                     ! the Apply this button shown while the editor is up and the Changes list is in its place
    ChgApplyPlace()                                                                    ! the Apply this button at the left of the Changes list's row of buttons
    RefreshProfiles()                                                                  ! drop+reload profile styles from profFn
    HarvestDocs()                                                                      ! comment block above each GROUP line -> docsQ
    HarvestDocsFile(STRING pFn)                                                        ! one rule file's blocks - the shipped file, then the user file
    BuildStyleList()
    BuildDisplay()                                                                     ! groups queue -> DispQ + effective table + doc panel
    ApplyOverrides()                                                                   ! ovrQ -> csv lists -> rl.Resolve -> BuildDisplay -> RefreshPreview
    ToggleCurrent()                                                                    ! flip the highlighted group via the override list
    ShowDoc()                                                                          ! doc panel for the highlighted group
    SaveProfile()
    ShippedStyleNamed(STRING pName),BYTE                                               ! 1 = a shipped STYLE answers to that name, as FindStyle reads it
    WriteProfileLine(STRING pName, STRING pMembers, <STRING pSettings>),BYTE,PROC      ! read-modify-write profFn; 0 = save failed (box already shown)
    AlignSettings()                                                                    ! the Alignment settings dialog (layer 3)
    CaptureAlignDefaults()                                                             ! the engine's own alignment defaults, taken once at startup
    AlignToScratch()                                                                   ! the live engine's alignment settings onto the workbench's scratch engine
    ApplyStyleSettings()                                                               ! those defaults, then the applied style's SETTINGS body
    KeepStyleAlign()                                                                   ! what that style gives, kept in StyAl
    AlignSwitches(StringTheory pOut, StringTheory pNo)                                 ! the switches for every setting in force that the style does not give
    SpinRoom(LONG pFeq, LONG pV)                                                       ! a number box of that window made to hold a value past its range
    CurrentMembers(),STRING                                                            ! FULL-spelling member list of the resolved state
    ExeDir(),STRING
    RefreshPreview()                                                                   ! run eng.TransformText on the source buffer under the current selection
    BuildPreviewLists(StringTheory pSrc, StringTheory pOut, StringTheory pLog)         ! split + diff + change list
    HideLayout(StringTheory pB, StringTheory pA)                                       ! Hide layout changes: the marks of the lines only spaced or broken another way go
    LaySame(StringTheory pB, LONG pB1, LONG pB2, StringTheory pA, LONG pA1, LONG pA2),BYTE ! 1 = these lines of the two texts say the same, layout apart
    LayFlat(StringTheory pT, LONG pFrom, LONG pTo, StringTheory pCode, StringTheory pCmt) ! lines without their layout: the code, and the text of the comments
    LayWord(STRING pC),BYTE                                                            ! 1 = a character of a name or a number
    ResizeControls()                                                                   ! reflow the preview + lists to the current window size
    FileNoBytes(STRING pFn),BYTE                                                       ! 1 = the file is there and holds 0 bytes: LoadFile's false that is not a failure
    SaveReplacing(StringTheory pSt, STRING pFn),BYTE                                   ! 1 = saved through pFn.tmp: a write that fails leaves pFn as it was
    LoadSourceFile(<string pFn>)                                                       ! open a .clw/.inc as the preview source (in-file fidelity)
    PasteSnippet()                                                                     ! paste a snippet as the preview source (ASSUME fidelity)
    SetDemo()                                                                          ! built-in demo source
    GotoChange()                                                                       ! scroll both panes to the highlighted change
    GotoName(BYTE pOpen)                                                               ! scroll both panes to the line of the highlighted name
    JumpToLine(LONG pLn)                                                               ! scroll both panes to source line pLn
    BuildNames()                                                                       ! fill the Names list from the cross-reference, as the search narrows it
    NamesMode()                                                                        ! show the Names list, or the Changes list, in their shared place
    SciCopies()                                                                        ! Ctrl+K in the editor: where the statements of the lines selected appear again
    BuildCopies()                                                                      ! fill the Copies list for the lines cpFrom to cpTo
    GotoCopy()                                                                         ! the editor to the highlighted row of the Copies list
    SyncPanes(BYTE pWhich)                                                             ! 1 = before selected -> scroll after; 2 = after selected -> scroll before
    SortChanges()                                                                      ! (re)sort the change list by rule# or line# per sortMode
    OverrideLists(StringTheory pGrps, StringTheory pNogr)                              ! OvrQ -> csv pick/unpick lists (shared by ApplyOverrides + the workbench test)
    Workbench()                                                                        ! the modal rule workbench
    WbBuildRuleList()                                                                  ! existing user rules -> the workbench droplist
    WbLoadPick()                                                                       ! droplist pick -> editor (edit-in-place) / (new rule)
    WbComposeUser(StringTheory pOut, *LONG pDraftLn)                                   ! prospective VitStyle.rules.txt text = disk file + draft (replace or append)
    WbLint(BYTE pShowOk),LONG,PROC                                                     ! lint the prospective COMBINED set on the scratch instances; fills the panel; returns SEV:Error count
    WbTest()                                                                           ! run the draft on the current preview source via the scratch engine
    WbIsCopy(),BYTE                                                                    ! 1 = the draft's group already holds this rule, word for word (read from WbLint's scratch set)
    WbSave(),LONG                                                                      ! lint gate + write userFn; 1 = saved (refresh happens post-close)
    WbAfterSave()                                                                      ! AFTER close(WbW): full reload + force group on + profile offer - main-window
                                                                                       !   controls must never be touched while the modal child is open
    SciSetup()                                                                         ! the editor: lexer, colours, names a click goes from
    SciShow()                                                                          ! the source just loaded, into the editor
    SciTyped()                                                                         ! typing paused: the text becomes the preview's source
    SciCaret()                                                                         ! the caret moved: the After pane follows
    SciGoto(LONG pLn)                                                                  ! the caret to a source line
    SciDecls()                                                                         ! the cross-reference as rows a Ctrl+click looks up
    SciRows(StringTheory pX)                                                           ! a cross-reference as rows a click looks up, in this thread's SciDeclQ
    SciStyle(VitSciControl pS)                                                         ! the colours, the font and the clickable names of an editor control
    SciName(VitSciControl pS),BYTE                                                     ! 1 = the last Ctrl+click in an editor control was on a name
    ViewerGo(STRING pFile, LONG pLine, STRING pFrom, LONG pSeq)                        ! another file, in the viewer window, at a line
    VwPut(LONG pKind, LONG pMsg)                                                       ! a VwMsgT into the box of its kind, for the other thread to take
    VwTake(LONG pKind),LONG                                                            ! the VwMsgT waiting in a box, which is then empty; 0 = none waits
    VwFree(LONG pMsg)                                                                  ! a VwMsgT disposed, with the text it holds
    VwEnd()                                                                            ! the main thread is ending: the boxes emptied, and nothing kept in them again
    ViewerNote()                                                                       ! word from the viewer's thread
    ViewerUp(),BYTE                                                                    ! 1 = the viewer's window is there, or is being made
    NameOther()                                                                        ! a Names row declared in another file
    Viewer()                                                                           ! the viewer window, on its own thread
    SciMarks()                                                                         ! the changed lines coloured in the editor
    SciClick(BYTE pView)                                                               ! Ctrl+click: to the declaration; pView 1 = the click was in the After view
    SciLook(VitSciControl pS, LONG pPos, StringTheory pWd, LONG pLn),LONG              ! the name at a place in an editor, and its row of the cross-reference; pLn = the source line it stands for
    SciFieldRow(STRING pU, LONG pLn, LONG pFrom),LONG                                  ! the next row used on a line that is a name, or a field of that name
    SciStep(LONG pLn)                                                                  ! a jump to a line, kept for Alt+Left and Alt+Right
    SciBack(LONG pDir)                                                                 ! Alt+Left / Alt+Right
    SciSave()                                                                          ! Ctrl+S
    SciMayClose(),BYTE                                                                 ! 1 = unsaved changes saved or left
    MODULE('win32')
      SciSleep(ULONG pMs),PASCAL,NAME('Sleep')
      SciThisProcess(),UNSIGNED,PASCAL,NAME('GetCurrentProcess')
      SciEndProcess(UNSIGNED pProc, UNSIGNED pCode),SIGNED,PASCAL,PROC,NAME('TerminateProcess')
      SciWinFocus(UNSIGNED pHwnd),UNSIGNED,PASCAL,PROC,NAME('SetFocus')                ! the keyboard to the editor
      SciWinGetFocus(),UNSIGNED,PASCAL,NAME('GetFocus')
      SciGetWinLong(UNSIGNED pHwnd, SIGNED pIndex),LONG,PASCAL,NAME('GetWindowLongA')
      SciSetWinLong(UNSIGNED pHwnd, SIGNED pIndex, LONG pNew),LONG,PASCAL,PROC,NAME('SetWindowLongA')
      SciMonitor(UNSIGNED pHwnd, LONG pFlags),UNSIGNED,PASCAL,NAME('MonitorFromWindow')
      SciSetProp(UNSIGNED pHwnd, *CSTRING pName, UNSIGNED pData),LONG,PASCAL,RAW,PROC,NAME('SetPropA')
      SciGetProp(UNSIGNED pHwnd, *CSTRING pName),UNSIGNED,PASCAL,RAW,NAME('GetPropA')
      SciGetText(UNSIGNED pHwnd, *CSTRING pText, LONG pMax),LONG,PASCAL,RAW,PROC,NAME('GetWindowTextA')
      SciTextLen(UNSIGNED pHwnd),LONG,PASCAL,NAME('GetWindowTextLengthA')
      SciRemoveProp(UNSIGNED pHwnd, *CSTRING pName),UNSIGNED,PASCAL,RAW,PROC,NAME('RemovePropA')
      SciIsWindow(UNSIGNED pHwnd),LONG,PASCAL,NAME('IsWindow')
      VsMoveFileEx(*CSTRING pFrom, *CSTRING pTo, ULONG pFlags),LONG,PASCAL,RAW,NAME('MoveFileExA')
      VsSetHook(LONG pKind, LONG pProc, LONG pMod, LONG pThread),LONG,PASCAL,NAME('SetWindowsHookExA')
      VsUnhook(LONG pHook),LONG,PASCAL,PROC,NAME('UnhookWindowsHookEx')
      VsNextHook(LONG pHook, LONG pCode, LONG pKey, LONG pBits),LONG,PASCAL,NAME('CallNextHookEx')
      VsActiveWin(),LONG,PASCAL,NAME('GetActiveWindow')
      VsThisThread(),LONG,PASCAL,NAME('GetCurrentThreadId')
    END
    SciInit()                                                                          ! the editor made, when SciLexer.dll is there
    AftSetup()                                                                         ! the After view dressed and hidden, at the window's first event
    AftFill(StringTheory pOut)                                                         ! the transformed text into the After view, its place on screen kept
    AftMarks()                                                                         ! the changed lines of the After view: their fill and their dot
    AmSetup(VitSciControl pS)                                                          ! the changed-line dots of a control and their margin
    AftShow(LONG pA)                                                                   ! the After view to line pA, on the editor's caret row on screen
    AftCaret()                                                                         ! the view's caret moved: the editor follows
    AftFocus()                                                                         ! the keyboard on to the view
    AftKeys()                                                                          ! the view took the keyboard
    SciScroll(BYTE pWhich)                                                             ! one pane scrolled: the other to the aligned line
    SciToggle()                                                                        ! the Edit source button: the editor shown, or the list again
    SciOff()                                                                           ! the list in the editor's place again, nothing asked
    SciPlain()                                                                         ! the window's title with no message after it
    SciWide()                                                                          ! the Wide button: the editor wider, widest, then as it was
    SciFocus()                                                                         ! the keyboard on to the editor
    SciUnder()                                                                         ! the keyboard, found in the TEXT under the editor, on to the editor
    SciJump(LONG pLn)                                                                  ! JumpToLine with the editor up
    SciKeys()                                                                          ! the editor took the keyboard
    SciXref()                                                                          ! the cross-reference, for Ctrl+click
    SciTextOf(VitSciControl pS, StringTheory pSt)                                      ! an editor control's whole text
    FndBox(LONG pFeq, *CSTRING pZ, BYTE pTyped)                                        ! THE reader of a find box: its text as typed, the spaces on its end too
    SciFindRead(BYTE pTyped)                                                           ! the main row's box that has the keyboard, read
    SciFindSeed(VitSciControl pS, *CSTRING pZ)                                         ! the selection, or the word at the caret, as the text to find
    SciFind(VitSciControl pS, *CSTRING pTxt, BYTE pCase, BYTE pWord, BYTE pRx, LONG pDir, *STRING pMsg),BYTE,PROC ! the next or previous match selected; 1 = found
    SciFindShow(BYTE pRows)                                                            ! Ctrl+F, Ctrl+H: the find row under the editor
    SciFindHide()                                                                      ! Esc: the find row away
    SciFindLay()                                                                       ! the find row's controls shown or hidden, the editor sized to suit
    SciFindGo(LONG pDir)                                                               ! Enter, F3, Shift+F3 in the editor
    SciFindKey()                                                                       ! a key in the find row
    SciRepl(BYTE pAll)                                                                 ! Replace, Replace all
    SciHit(VitSciControl pS, *CSTRING pTxt, BYTE pWord),LONG                           ! the control's search in its target, Whole word as Regex reads it
    SciWordAt(VitSciControl pS, LONG pPos),BYTE                                        ! 1 = the character at pPos is one of a name
    SciPutTarget(StringTheory pSt),LONG,PROC                                           ! the editor's target replaced; the length put there
    RxCompile(vitRegex pRx, *CSTRING pPat, BYTE pCase, BYTE pWord, *STRING pMsg),BYTE  ! the Regex tick: every use of VitRegex is in these four
    RxFind(StringTheory pText, *CSTRING pPat, BYTE pCase, BYTE pWord, LONG pFrom, LONG pDir, *LONG pS, *LONG pE, *STRING pMsg),BYTE
    RxRepl(StringTheory pText, *CSTRING pPat, BYTE pCase, BYTE pWord, LONG pS, LONG pE, StringTheory pRepl, StringTheory pOut, *STRING pMsg),BYTE
    RxReplAll(StringTheory pText, *CSTRING pPat, BYTE pCase, BYTE pWord, StringTheory pRepl, *STRING pMsg),LONG
    LoadUiPrefs()                                                                      ! colour: read VitStyle.ui.txt (CHGCOLOR/CHGCOLOR2) or defaults
    SaveUiPrefs()                                                                      ! colour: write it (best-effort)
    DarkenColor(LONG pC),LONG                                                          ! colour: selected-variant shade of the changed-line fill
    UiNum(StringTheory pSt, STRING pKey),LONG                                          ! colour: digit-walk the number after pKey in the UPPERED prefs text (0 = absent)
    VmEvent()                                                                          ! Go to a procedure, Find in all files, the marks of the checks: what each takes from an event
    TextAll(LONG pFeq)                                                                 ! Ctrl+A in a TEXT box: all of its text selected
    VmAlrt(LONG pKey)                                                                  ! a key the window takes wherever the keyboard is in it
    VgOpen()                                                                           ! Ctrl+G: the list of the procedures, methods and routines, to go to one
    HelpOpen()                                                                         ! Help, or F1: what the buttons and the keys do
    HelpKey(LONG pCode, LONG pKey, LONG pBits),LONG,PASCAL                             ! F1 in the main window, taken before the runtime has it
    HelpText(LONG pTopic, StringTheory pTo)                                            ! the text of one topic of the help
    VgScan(StringTheory pSrc)                                                          ! the procedures, methods and routines of a text, into VgAllQ
    VgNarrow(STRING pFind, LONG pCur),LONG                                             ! VgQ: the rows of VgAllQ whose name holds pFind; returns the row of the one line pCur is in
    VgJump(LONG pLn)                                                                   ! the editor, or the Before list, to a line - with the editor, Alt+Left comes back
    VgCh(STRING pC, BYTE pDots),BYTE                                                   ! 1 = a character of a name: a letter, a digit or _, and with pDots : and .
    FiaRun()                                                                           ! Ctrl+Shift+F: the find row's text in the file in the editor and the files read with it
    FiaFile(StringTheory pT, STRING pPath, STRING pShown, vitRegex pRx)                ! the lines of one text that hold a match, into FiaQ; pRx the pattern compiled, with Regex ticked
    FiaWord(StringTheory pS, LONG pK),BYTE                                             ! 1 = character pK of pS is one of a name, as Whole word reads it
    FiaShow()                                                                          ! the lines found, in the Changes list's place
    FiaHide()                                                                          ! the Changes list, or the Names list, in that place again
    FiaPlace()                                                                         ! the lines found kept where the Changes list is, through a reflow
    FiaGo()                                                                            ! Enter or a double-click on a line found: to that line
    BmMarks()                                                                          ! after a preview run: the marks of the checks in the editor's margin
    BmKind(StringTheory pO, StringTheory pB, LONG pI, StringTheory pT, StringTheory pW),BYTE ! After row pI: 1 = a possible-bug comment the run adds, 2 = a note, 0 = neither
    BmDwell(BYTE pOn)                                                                  ! the mouse rests in the editor (1), or moves on (0)
    BmClick()                                                                          ! a click in the margin of the marks
    BmShow(LONG pLn)                                                                   ! the text of the mark of line pLn, shown under it
  END

rl        VitRules
eng       VitEngine2                                                                   ! owns tk/syms/rw/tmr for the in-process preview
wbRl      VitRules                                                                     ! SCRATCH rules instance - startup user-file validation + workbench lint/test; the LIVE rl/eng are never touched by a draft
wbEng     VitEngine2                                                                   ! scratch engine over wbRl for the workbench test run
rulesFn   StringTheory
profFn    StringTheory
userFn    StringTheory                                                                 ! VitStyle.rules.txt next to the exe
raw       StringTheory                                                                 ! rule file raw text (doc harvesting)
scratch   StringTheory
selSt     StringTheory
srcBuf    StringTheory                                                                 ! the current preview SOURCE (demo / opened file / pasted snippet)
Sci       VitSciControl                                                                ! the Before pane as an editor, over ?BeforeSci
sciOn     BYTE                                                                         ! 1 = the editor is showing, the Before list hidden behind it
sciHas    BYTE                                                                         ! 1 = SciLexer.dll is there and the editor is made: the Edit source button shows
sciWide   BYTE                                                                         ! the Wide button: 0 = the editor in the Before pane, 1 = over the After pane too, 2 = the whole window
Aft       VitSciControl                                                                ! the After pane as a read-only view, over ?AfterSci: shown with the editor
aftHas    BYTE                                                                         ! 1 = the view is made, beside an editor that was made
aftOn     BYTE                                                                         ! 1 = the view is showing, the After list hidden behind it
aftTxt    &CSTRING                                                                     ! the text the view holds, so a run that changes nothing sets nothing
aftBad    BYTE                                                                         ! 1 = the view's lines are not the After rows one for one: its marks are left off
scrBef    LONG                                                                         ! the editor's first visible line (0-based) we last know: a scroll that leaves it so is our own echo
scrAft    LONG                                                                         ! the same for the After view
scrLock   BYTE                                                                         ! 1 = one pane is being scrolled to the other: its scroll is not passed back
vwThread  LONG                                                                         ! the viewer window's thread, 0 while it is not open
vwEng     VitEngine2                                                                   ! the cross-reference of a file the viewer shows: never the preview's engine
vwEngOk   BYTE                                                                         ! vwEng.Init done
VwIncQ    QUEUE,PRE(vwi)                                                               ! each file the viewer read: its INCLUDEd files, and where each was read from
seq         LONG                                                                       ! the reading it belongs to (vwSeq)
nameU       STRING(260)                                                                ! an INCLUDEd file's name, upper case
path        STRING(520)                                                                ! and where it was read from
          END
vwSeq     LONG                                                                         ! the files read for the viewer, counted: each reading has its own rows in VwIncQ
vwProp    CSTRING('VitStyleViewer')                                                    ! a property of the main window: the viewer's window, 1 while it is being made
vwX       LONG                                                                         ! where the viewer was last, for the next time (VitStyle.ui.txt); vwW 0 = never shown
vwY       LONG
vwW       LONG
vwH       LONG
vwOwn     UNSIGNED                                                                     ! the main window, which carries vwProp
vwLock    &ICriticalSection                                                            ! held while a box is looked in or changed
vwBox     LONG,DIM(4)                                                                  ! a VwMsgT waiting to be taken, by its kind: VW:Show, VW:Need, VW:Moved; 0 = none
vwWin     UNSIGNED                                                                     ! as the main thread ends: the viewer's window
vwQuit    BYTE                                                                         ! 1 = the main thread is ending: nothing more is kept in a box
VW:Show   EQUATE(1)                                                                    ! main thread to viewer: a VwMsgT to show waits in its box
VW:Need   EQUATE(2)                                                                    ! viewer to main thread: a VwMsgT naming a file it wants waits in its box
VW:Closed EQUATE(3)                                                                    ! viewer to main thread: the window has closed
VW:Moved  EQUATE(4)                                                                    ! viewer to main thread: a VwMsgT with where its window now is waits in its box
VwMsgT    CLASS,TYPE                                                                   ! made by one thread, put in a box, taken by the other, which then owns it
path        CSTRING(261)                                                               ! to the viewer: the file read. To the main thread: the file wanted, as the cross-reference names it
from        CSTRING(261)                                                               ! to the main thread: the file whose cross-reference named it
line        LONG
seq         LONG                                                                       ! the reading of the file (vwSeq): the one to show, or the one whose cross-reference named the file wanted
x           LONG
y           LONG
w           LONG
h           LONG
err         CSTRING(200)                                                               ! to the viewer: why there is nothing to show
txt         &CSTRING                                                                   ! the file's text
xrf         &CSTRING                                                                   ! its cross-reference
          END
sciLoad   BYTE                                                                         ! 1 = srcBuf was loaded, not typed: the editor takes it
sciBak    BYTE                                                                         ! 1 = the file as it was opened is on disk as name.bak, written by a save of this opening
sciDisk   StringTheory                                                                 ! the bytes of the file shown, as VitStyle read them or last wrote them
sciTxt    &CSTRING                                                                     ! the text handed to the editor
sciFont   CSTRING('Consolas')
sciWords  CSTRING('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_:')  ! a name's characters
sciFile   CSTRING(261)                                                                 ! the file shown, for Ctrl+S; blank for the demo or a paste
sciTyped  BYTE                                                                         ! 1 = text that has no file holds typing from before the editor was put away
sciTitle  STRING(200)                                                                  ! the window's own title
sciNul    BYTE                                                                         ! 1 = the title says that the text holds a NUL byte
sciBackN  LONG                                                                         ! the place in SciBackQ shown now
sciJump   LONG                                                                         ! a Ctrl+click's line, gone to on the next tick
fndUp     BYTE                                                                         ! the find row under the editor: 0 = away, 1 = find, 2 = find and replace
fndIn     BYTE(1)                                                                      ! what the find row searches: 1 = the editor, 2 = the After view (no Replace there)
fndTxt    STRING(200)                                                                  ! the Find box's own variable - what it shows; the text looked for is fndZ
fndRep    STRING(200)                                                                  ! the Replace box's own variable; the text put in is fndRepZ
fndZ      CSTRING(201)                                                                 ! the text to find, exactly as typed: a space on its end counts (FndBox)
fndRepZ   CSTRING(201)                                                                 ! what a match is replaced by, exactly as typed; empty = the match is taken out
fndCase   BYTE                                                                         ! Match case
fndWord   BYTE                                                                         ! Whole word
fndRx     BYTE                                                                         ! Regex: the text to find is a VitRegex pattern
fndMsg    STRING(120)                                                                  ! what the last search said
SciBackQ  QUEUE,PRE(sbk)                                                               ! the lines Ctrl+click went from and to
ln          LONG
          END
SciDeclQ  QUEUE,PRE(sdq),THREAD                                                        ! the cross-reference: a row a use
nmU         STRING(100)
file        STRING(260)                                                                ! another file, or blank for the one shown
dln         LONG                                                                       ! where it is declared
uln         LONG                                                                       ! a line that uses it, or the declaration's own
          END
outBuf    StringTheory                                                                 ! transformed text
logBuf    StringTheory                                                                 ! change log from TransformText
fidelity  STRING(96),AUTO                                                              ! 80 overflowed by 3 on the longest form - 'file: ' + 55 of the name + '  (in-file types only)'
                                                                                       !   = 83 - and it is the DISCLAIMER at the end that was cut, which is the half that matters.
                                                                                       ! badge - what the preview is running against
engReady  BYTE,AUTO                                                                    ! eng.Init done
progBef   LONG                                                                         ! the Before row we last KNOW about (baseline). A NewSelection whose row = this is our own echo / a no-op - skip.
progAft   LONG                                                                         ! ditto for After
syncLock  BYTE                                                                         ! re-entrancy guard held across a sync (NB SyncPanes must NOT test it - the handler holds it while calling SyncPanes)
lastSync  LONG                                                                         ! clock() (centiseconds) of the last sync - the DEBOUNCE: the echo of our
                                                                                       !   select() lands within ~50ms and is skipped, breaking the ping-pong
syncRow   LONG                                                                         ! scratch row for the sync handlers (global 'r' clashed with local r's)
! syncOn SHIPS AS 1, i.e. pane sync is ON. Set it to 0 to turn pane sync off - the tool
! stays perfectly usable without it. The debounce is the guard repeated at every use: if ~syncOn or syncLock or (clock() >= lastSync and clock() - lastSync < 5).
! the `clock() >= lastSync` half is the MIDNIGHT guard. CLOCK() is centiseconds since
! midnight, so at the rollover it restarts at 0 and `clock() - lastSync` goes hugely NEGATIVE -
! which is < 5, so the debounce swallowed every sync for the rest of the session. Comparing
! first means a rolled-over clock reads as "the window has passed", and the next sync resets
! lastSync to the new day's value, so it recovers on the first click rather than never.
syncOn    BYTE(1)                                                                      ! pane->pane click sync master switch. 1 = ON, and that is what ships - see the note above.
shortCap  BYTE                                                                         ! 1 = the change-list button row is in its NARROW form. Set by ResizeControls and read by SortChanges, which also writes
                                                                                       !   ?SortBtn's caption - without this the two fight and the long text reappears on a narrow window at the next sort.
sortMode  BYTE                                                                         ! 0 = changes sorted by rule#, 1 = by line#
hideLay   BYTE                                                                         ! 1 = Hide layout changes is ticked (HIDELAYOUT in VitStyle.ui.txt)
layHid    LONG                                                                         ! how many changed lines it hides in this preview
helpHook  LONG                                                                         ! the keyboard hook that takes F1, and the window it is for
helpWin   LONG

DocsQ     QUEUE,PRE(dq)
name        STRING(vr:maxName)
txt         STRING(8000)
          END

DispQ     QUEUE,PRE(pq)
state       STRING(6)
name        STRING(vr:maxName)
choice      STRING(vr:maxName)
info        STRING(20)
grpRow      LONG
          END

OvrQ      QUEUE,PRE(oq)                                                                ! per-group override, one row per touched group,
grpRow      LONG                                                                       ! row order = click order (latest wins in its list)
mode        BYTE                                                                       ! 1 = force-on, 2 = force-off
          END

StyQ      QUEUE,PRE(sq)                                                                ! style droplist backing store
shown       STRING(70)
nm          STRING(vr:maxName)                                                         ! '' = file defaults
          END

PvBefQ    QUEUE,PRE(bq)                                                                ! before pane, one row per source line (2 cols = ln + txt)
ln          LONG
txt         STRING(255)                                                                ! '> ' prefix marks changed lines.
txtFg       LONG                                                                       ! colour: the * column tuple - text, fill, SELECTED text, SELECTED fill.
txtBg       LONG                                                                       !   ALL FOUR longs must sit right after txt - the colour failure fits
txtSFg      LONG                                                                       !   a 2-long fg/bg tuple exactly (the LIST read the sync field as the
txtSBg      LONG                                                                       !   selected pair). COLOR:None (-1) = no override, theme default.
aln         LONG                                                                       ! pane sync: the aligned AFTER line (trailing data field, not displayed - like DispQ.grpRow)
lay         BYTE                                                                       ! 1 = only its layout changed, and Hide layout changes took its mark off
          END

PvAftQ    QUEUE,PRE(aq)                                                                ! after pane, one row per transformed line
ln          LONG
txt         STRING(255)
txtFg       LONG                                                                       ! colour tuple - see PvBefQ
txtBg       LONG
txtSFg      LONG
txtSBg      LONG
bln         LONG                                                                       ! pane sync: the aligned BEFORE line
          END

ChgQ      QUEUE,PRE(cq)                                                                ! change list (from the rule log) - cols: Line, Rule, Change
ln          LONG                                                                       ! source line
rule        LONG                                                                       ! rule id (SORT key for by-rule# vs by-line#)
desc        STRING(255)                                                                ! the change text (before ==> after)
          END
chgLint   LONG                                                                         ! how many rows of ChgQ a check wrote
NmQ       QUEUE,PRE(nq)                                                                ! the Names list: the cross-reference of the file shown
ln          LONG                                                                       ! the line a double-click goes to: where it is declared, or the row's first use
txt         STRING(255)
          END
namesOn   BYTE                                                                         ! 1 = the Names list shows in the Changes list's place
nmFind    STRING(40)                                                                   ! the Names search box: only the names with this in them
CpQ       QUEUE,PRE(cpq)                                                               ! the Copies list: the places the lines chosen in the editor appear again
ln          LONG                                                                       ! the line a double-click goes to
txt         STRING(255)
          END
CpHitQ    QUEUE(VitCopyHitQType)                                                       ! the places, as the engine answers them
          END
copiesOn  BYTE                                                                         ! 1 = the Copies list shows in the Changes list's place
cpFrom    LONG                                                                         ! the lines chosen
cpTo      LONG
cpHdr     STRING(60)                                                                   ! the words over the Copies list

EffQ      QUEUE,PRE(eq)                                                                ! the Effective selection panel, one row per line of the engine's selection table
txt         STRING(255)
          END

curStyle   STRING(vr:maxName)                                                          ! '' = file defaults
styPickTxt STRING(70)
rulesLbl   STRING(120),AUTO
docTxt     STRING(8000),AUTO
profNm     STRING(vr:maxName)
setGapV    LONG                                                                        ! Alignment-settings dialog binds (mirror eng.cmt* while open)
setLimitV  LONG
setSlackV  LONG
setOutV    LONG
setDeclV   LONG
setWrapV   LONG
setSplitV  LONG
setReachV  LONG
setRunV    LONG
setWidthV  LONG
setWidthP  LONG                                                                        ! the width the dialog PREFILLED: an untouched spin must leave widthArg as it was
setNeverV  LONG                                                                        ! 1 = Never split ticked (widthArg -1)
setNeverP  LONG                                                                        !   and as the dialog prefilled it
setFloorV  LONG                                                                        ! 1 near / 2 commented / 3 all (OPTION index)
setOpV     LONG                                                                        ! 1 code / 2 bar
setEndV    LONG                                                                        ! 1 take / 2 count
setContV   LONG                                                                        ! 1 indent / 2 none
setBarV    LONG                                                                        ! 1 bar / 2 comment
setKeepV   LONG                                                                        ! 1 aligned / 2 off
x          LONG
nameOk     LONG

EngDf     GROUP,PRE(df)                                                                ! the engine's SHIPPED alignment defaults, copied out of the object at startup so that picking a style can put them back
cmtGap        LONG
alignLimit    LONG
alignSlack    LONG
alignOutlier  LONG
declOutlier   LONG
cmtWrap       LONG
cmtSplit      LONG
cmtReach      LONG
cmtInner      LONG
cmtRun        LONG
widthArg      LONG
cmtFloor      BYTE
cmtKeep       BYTE
ignoreMarks   BYTE
contBracket   BYTE
cmtOpBar      BYTE
cmtEndCount   BYTE
cmtContNone   BYTE
cmtBarCmt     BYTE
          END
setStyle   STRING(vr:maxName)                                                          ! the style those settings were last loaded for - a style CHANGE reloads them, a group toggle does not
setForce   BYTE                                                                        ! Apply asks for the style's settings again, even when that style is already in force
StyAl     GROUP,PRE(sa)                                                                ! what the style in force gives, taken by KeepStyleAlign - the Align settings that differ go on the batch line
cmtGap        LONG
alignLimit    LONG
alignSlack    LONG
alignOutlier  LONG
declOutlier   LONG
cmtWrap       LONG
cmtSplit      LONG
cmtReach      LONG
cmtInner      LONG
cmtRun        LONG
widthArg      LONG
cmtFloor      BYTE
cmtKeep       BYTE
ignoreMarks   BYTE
contBracket   BYTE
cmtOpBar      BYTE
cmtEndCount   BYTE
cmtContNone   BYTE
cmtBarCmt     BYTE
          END

! ---- changed-line colour ----
chgColor   LONG                                                                        ! fill colour A for changed lines (user-choosable via COLORDIALOG; persisted as CHGCOLOR in VitStyle.ui.txt; default pale yellow)
chgColor2  LONG                                                                        ! fill colour B: contiguous changed BLOCKS alternate A/B on the Before side and each changed After row INHERITS its source block's colour
                                                                                       !   through the line map, so corresponding lhs/rhs regions share a colour at a glance. Persisted as CHGCOLOR2; default pale green.
uiFn       StringTheory                                                                ! VitStyle.ui.txt next to the exe (UI prefs - NOT the profile file, whose engine-side parser warns on unknown lines)

! ---- workbench state ----
userLoaded BYTE                                                                        ! VitStyle.rules.txt present + validated + appended to the live set
profSaid   BYTE                                                                        ! the PROFILES SKIPPED box has been shown - once a session is enough
profLoaded BYTE                                                                        ! VitStyle.profiles.txt is in the live set - the workbench's scratch set loads it only then
wbPfBad    BYTE                                                                        ! WbLint found an error in VitStyle.profiles.txt: Save will skip that file
wbPickTxt  STRING(70)                                                                  ! workbench droplist display
draftVar   CSTRING(4096)                                                               ! the draft rule text (TEXT control; one logical rule, | continuations ok)
wbGrp      STRING(vr:maxName)                                                          ! target GROUP (default my-rules)
wbLintTxt  STRING(2500),AUTO                                                           ! lint panel
wbEditId   LONG                                                                        ! ruleId being edited in place (0 = new rule)
wbEditSrc  StringTheory                                                                !   and that rule's text as it was loaded - the disk line the save replaces has to still read as it
wbEditGrp  STRING(vr:maxName)                                                          !   and the group it was in - a Group changed before Save MOVES the rule into the new one
wbDraftId  LONG                                                                        ! the draft's ruleId in the prospective file (userBase + line) - the fires filter
wbOut      StringTheory                                                                ! scratch-engine output buffer
wbLog      StringTheory                                                                ! scratch-engine change log

WbrQ      QUEUE,PRE(wr)                                                                ! workbench droplist backing store
shown       STRING(70)
id          LONG                                                                       ! ruleId (vr:userBase-offset); 0 = (new rule)
grpNm       STRING(vr:maxName)
          END

WbBefQ    QUEUE,PRE(wb)                                                                ! mini before pane
ln          LONG
txt         STRING(255)
txtFg       LONG                                                                       ! colour tuple - see PvBefQ
txtBg       LONG
txtSFg      LONG
txtSBg      LONG
          END

WbAftQ    QUEUE,PRE(wa)                                                                ! mini after pane
ln          LONG
txt         STRING(255)
txtFg       LONG                                                                       ! colour tuple - see PvBefQ
txtBg       LONG
txtSFg      LONG
txtSBg      LONG
bln         LONG                                                                       ! source line (from the scratch engine line map; 0 = unmapped)
          END

WbChgQ    QUEUE,PRE(wc)                                                                ! the DRAFT's fires only (wbDraftId range test)
ln          LONG                                                                       ! source line
desc        STRING(255)
aln         LONG                                                                       ! first after-pane row of that source line (click-to-jump)
          END

! debugIt - the workbench debug switch. 0 (the shipped value) and NOTHING is written to
! disk. Set it to 1 in the debugger, or add a line of code, to get logFile.txt (the raw
! engine change log) plus PvBefQ.csv and PvAftQ.csv (the two preview panes, for eyeballing
! how lines were paired up) dropped in the CURRENT WORKING DIRECTORY. Keep them behind this
! switch: unconditional, they land in whatever folder the user happened to run from on every
! single preview refresh, which is the sort of thing that is nobody's bug until it is.
debugIt long

! ---- Go to a procedure (Ctrl+G) ----
VgAllQ    QUEUE,PRE(vga)                                                               ! every procedure, method and routine of the source, in the order of the text
ln          LONG                                                                       ! the line its header is on
kind        STRING(10)                                                                 ! Procedure, Method or Routine
nm          STRING(160)                                                                ! its label; for a routine, the procedure it is in as well
nmU         STRING(160)                                                                ! the same in upper case, for the box that narrows the list
          END
VgQ       QUEUE,PRE(vgq)                                                               ! the rows of VgAllQ the list shows: those whose name holds the text typed
ln          LONG                                                                       ! as VgAllQ
kind        STRING(10)                                                                 ! as VgAllQ
nm          STRING(160)                                                                ! as VgAllQ
nmU         STRING(160)                                                                ! as VgAllQ
          END
! the first words that open a structure the data can hold, each between blanks: the declarations, and the parts
! of a window or a report
VG:Open1  EQUATE(' CLASS INTERFACE MAP MODULE GROUP QUEUE RECORD FILE VIEW JOIN WINDOW ')
VG:Open2  EQUATE(' APPLICATION REPORT SHEET TAB OPTION MENU MENUBAR TOOLBAR ITEMIZE OLE DETAIL HEADER FOOTER FORM BREAK ')
! ---- Find in all files (Ctrl+Shift+F) ----
FiaQ      QUEUE,PRE(fia)                                                               ! a row a line found
shown       STRING(60)                                                                 ! its file, as the list names it
ln          LONG                                                                       ! its number
txt         STRING(255)                                                                ! its text
path        STRING(260)                                                                ! the file read; blank for the text in the editor
col         LONG                                                                       ! where the first match on the line starts, from 1
mlen        LONG                                                                       ! and how long it is
          END
fiaOn     BYTE                                                                         ! 1 = the lines found show in the Changes list's place
fiaSrc    CSTRING(261)                                                                 ! the file in the editor when they were found
fiaNone   LONG                                                                         ! the files whose Regex search was given up: too many matches of no characters
FIA:Max   EQUATE(2000)                                                                 ! the most lines listed
! ---- the marks of the checks in the editor's margin ----
BmQ       QUEUE,PRE(bmq)                                                               ! a row a line marked
ln          LONG                                                                       ! the source line the comments would be written above
bug         BYTE                                                                       ! 1 = a possible bug among them: the red mark; 0 = notes only: the blue one
tip         STRING(1000)                                                               ! their text, a comment a line
          END
bmTip     BYTE                                                                         ! 1 = the text of a mark is showing
BM:Bug    EQUATE(20)                                                                   ! the markers: a possible bug, a red circle
BM:Note   EQUATE(21)                                                                   ! a note or a hint, a blue square
BM:Mask   EQUATE(0300000h)                                                             ! the two as the margin's mask: bits 20 and 21
AM:ChgA   EQUATE(3)                                                                    ! a changed line's dot, in a margin of its own beside the code: a block of colour A
AM:ChgB   EQUATE(4)                                                                    !   and of colour B
AM:Mask   EQUATE(018h)                                                                 ! the two as that margin's mask: bits 3 and 4
EV:Help   EQUATE(EVENT:User + 60)                                                      ! F1 was pressed in the main window

! the main window. FORMAT picture widths, ALRT keys and the resize reflow are where the layout is decided.
!    Left column = selection controls (fixed width); right column = live preview (grows on resize).
!    RESIZE + MAX + opens maximized (0{PROP:Maximize} after open); ResizeControls reflows the LISTs.
W WINDOW('VitStyle - rule selection & live preview'),AT(,,640,384),CENTER,GRAY,SYSTEM, |
      MAX,Iconize,FONT('Segoe UI',9),RESIZE,IMM                                        ! IMM IS WHAT MAKES A RESIZE ARRIVE.
    PROMPT('Rules:'),AT(6,6),USE(?PROMPT1)
    STRING(@s120),AT(34,6,220,10),USE(rulesLbl)
    PROMPT('Style:'),AT(6,20),USE(?PROMPT2)
    LIST,AT(34,18,140,12),USE(styPickTxt),DROP(15),FROM(StyQ),FORMAT('156L(2)@s70@')
    BUTTON('&Apply'),AT(178,17,48,14),USE(?ApplyBtn)
    BUTTON('Help'),AT(230,17,26,14),USE(?HelpBtn),TIP('What the buttons and the keys do - F1')
    LIST,AT(6,36,250,150),USE(?GrpList),VSCROLL,FROM(DispQ),FORMAT('24L(2)~St~@s' &    |
        '6@88L(2)~Group~@s50@66L(2)~Choice~@s50@42L(2)~Rules~@s20@'),ALRT(MouseLeft2)
    BUTTON('&Toggle'),AT(6,190,40,14),USE(?ToggleBtn)
    BUTTON('Ali&gn...'),AT(48,190,44,14),USE(?SettingsBtn)
    BUTTON('&Save...'),AT(94,190,50,14),USE(?SaveBtn)
    BUTTON('&Bench...'),AT(146,190,52,14),USE(?WbBtn)
    BUTTON('&Close'),AT(200,190,56,14),USE(?CloseBtn)
    PROMPT('About the highlighted group:'),AT(6,210),USE(?PROMPT3)
    CHECK('Hide &layout changes'),AT(168,208,88,10),USE(hideLay),TIP('Do not mark a line when only its spacing or line breaks changed')
    TEXT,AT(6,220,250,66),USE(docTxt),VSCROLL,READONLY,ALRT(CtrlA)
    PROMPT('Effective selection (the engine''s own table):'),AT(6,290),USE(?PROMPT4)
    LIST,AT(6,300,250,78),USE(?EffList),VSCROLL,HSCROLL,FROM(EffQ),FORMAT('1020L(2)@s255@')
    ! ---- right column: live preview ----
    BUTTON('&Open file...'),AT(262,4,56,14),USE(?OpenBtn)
    BUTTON('&Demo'),AT(320,4,40,14),USE(?DemoBtn)
    BUTTON('&Paste...'),AT(362,4,44,14),USE(?PasteBtn)
    STRING(@s96),AT(410,7,,10),FULL,USE(fidelity)                                      ! @s96 = the buffer: @s80 would clip the 83-character longest form
    PROMPT('Before'),AT(262,22),USE(?PROMPT5)
    BUTTON('&Edit source'),AT(296,19,56,12),USE(?SciBtn),HIDE
    BUTTON('&Wide'),AT(354,19,48,12),USE(?SciWideBtn),HIDE
    PROMPT('After (live)'),AT(450,22),USE(?AfterHdr)
    ! changed lines: '> ' prefix + cell colour (the * modifier + 4-LONG tuple per column)
    ! A FIXED-WIDTH FONT, so code that lines up in the file lines up on screen. The text column scrolls on its own
    !   (S) far enough to show all 255 characters - 4 units a character in Consolas 9 - where a line cut to fit
    !   ends in '...'; ResizeControls fits the column to its pane so that scroll bar stays in view.
    LIST,AT(262,32,184,252),USE(?BeforeList),VSCROLL,FROM(PvBefQ),FONT('Consolas',9),FORMAT('36R(2)' & |
        '~Line~@n7@136L(2)*~Source~S(1040)@s255@')
    TEXT,AT(262,32,184,252),USE(?BeforeSci)                                            ! the editor sits over it: a TEXT, so it can hold the focus
    LIST,AT(450,32,184,252),USE(?AfterList),VSCROLL,FROM(PvAftQ),FONT('Consolas',9),FORMAT('36R(2)~' & |
        'Line~@n7@136L(2)*~Transformed~S(1040)@s255@')
    TEXT,AT(450,32,184,252),USE(?AfterSci)                                             ! the After view sits over it, as the editor sits over the Before list
    PROMPT('Changes (click a row to jump both panes):'),AT(262,290),USE(?ChangesHdr)
    ! Widths here and the Xpos offsets in ResizeControls MUST be kept in step: the resize
    ! sets Xpos only, never Width, so a button widened here and not re-offset there overlaps
    ! its neighbour the moment the window is sized. Both lay the row out RIGHT-ANCHORED with
    ! 4-unit gaps, ending flush with ?ChangeList's right edge (rX + rW, 634 at design size).
    BUTTON('Chg colour...'),AT(396,288,72,12),USE(?ChgColorBtn)
    BUTTON('Sort: rule#'),AT(472,288,66,12),USE(?SortBtn)
    BUTTON('&<< Prev'),AT(542,288,44,12),USE(?PrevChg)
    BUTTON('&Next >'),AT(590,288,44,12),USE(?NextChg)
    BUTTON('Appl&y this'),AT(262,288,46,12),USE(?ChgApplyBtn),HIDE,TIP('Write the change picked into the editor, and nothing else - Alt+Y')
    LIST,AT(262,300,372,78),USE(?ChangeList),VSCROLL,FROM(ChgQ),FORMAT('40R(2)~L' &    |
        'ine~@n7@50R(2)~Rule~@n6@340L(2)~Change~@s255@'),ALRT(MouseLeft2),ALRT(CtrlMouseLeft2)
    LIST,AT(262,300,372,78),USE(?NamesList),VSCROLL,FROM(NmQ),FONT('Consolas',9),FORMAT('40R(2)~Line~@n7@330L(2)~Name, where it is declared, and its uses~@s255@'),ALRT(MouseLeft2),HIDE
    LIST,AT(262,300,372,78),USE(?CopiesList),VSCROLL,FROM(CpQ),FONT('Consolas',9),FORMAT('40R(2)~Line~@n7@330L(2)~Where the same statements are~@s255@'),ALRT(MouseLeft2),HIDE
    BUTTON('Na&mes'),AT(348,288,44,12),USE(?NamesBtn)
    ENTRY(@s40),AT(262,288,82,12),USE(nmFind),IMM,HIDE
    STRING(@s60),AT(262,290,82,10),USE(cpHdr),HIDE
    ! ---- the editor's find row: hidden until Ctrl+F or Ctrl+H in the editor, placed by ResizeControls ----
    ! in the order Tab goes through them; SciFindLay shows and hides them by ranges of this order
    PROMPT('Find'),AT(262,254),USE(?fndPrompt),HIDE
    ENTRY(@s200),AT(292,252,60,12),USE(fndTxt),IMM,HIDE,ALRT(EnterKey),ALRT(CtrlF),ALRT(CtrlH),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    PROMPT('Replace'),AT(262,240),USE(?fndRepPrompt),HIDE
    ENTRY(@s200),AT(292,238,60,12),USE(fndRep),IMM,HIDE,ALRT(EnterKey),ALRT(CtrlF),ALRT(CtrlH),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    BUTTON('Next'),AT(394,252,28,12),USE(?fndNextBtn),HIDE,ALRT(CtrlF),ALRT(CtrlH),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    BUTTON('Previous'),AT(354,252,38,12),USE(?fndPrevBtn),HIDE,ALRT(CtrlF),ALRT(CtrlH),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    BUTTON('Replace'),AT(354,238,38,12),USE(?fndRepBtn),HIDE,ALRT(CtrlF),ALRT(CtrlH),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    BUTTON('Replace all'),AT(394,238,44,12),USE(?fndAllBtn),HIDE,ALRT(CtrlF),ALRT(CtrlH),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    CHECK('Match case'),AT(262,268,50,12),USE(fndCase),HIDE,ALRT(CtrlF),ALRT(CtrlH),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    CHECK('Whole word'),AT(314,268,52,12),USE(fndWord),HIDE,ALRT(CtrlF),ALRT(CtrlH),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    CHECK('Regex'),AT(368,268,36,12),USE(fndRx),HIDE,ALRT(CtrlF),ALRT(CtrlH),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    BUTTON('X'),AT(424,252,14,12),USE(?fndCloseBtn),HIDE,TIP('Close the find row - Esc'),ALRT(CtrlF),ALRT(CtrlH),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    STRING(@s120),AT(406,270,40,10),USE(fndMsg),HIDE
    ! ---- Find in all files (Ctrl+Shift+F): the lines found, in the Changes list's place - FiaPlace puts them there ----
    PROMPT('Found'),AT(262,290,200,10),USE(?FiaHdr),HIDE
    LIST,AT(262,300,372,78),USE(?FiaList),VSCROLL,FROM(FiaQ),FONT('Consolas',9),FORMAT('80L(2)~File~@s60@36R(2)~Line~@n6@240L(2)~Text~S(1040)@s255@'),ALRT(MouseLeft2),ALRT(EnterKey),ALRT(EscKey),HIDE
  END

NameW WINDOW('Save profile'),AT(,,210,52),CENTER,MODAL,SYSTEM,GRAY,FONT('Segoe UI',9)
    PROMPT('Name:'),AT(6,8)
    ENTRY(@s50),AT(34,6,168,12),USE(profNm)
    BUTTON('&OK'),AT(104,32,45,14),USE(?OkBtn),DEFAULT
    BUTTON('&Cancel'),AT(154,32,45,14),USE(?CancelBtn)
  END


! the Alignment settings dialog (layer 3) - a modal panel that edits the engine's alignment
! fields and refreshes the live preview; Save profile writes them as a SETTINGS line. Numbers
! are spins; the six choices are rows of radio buttons. width is a code-split width
! (40-400 here), and the Never split box beside it is --width=0.
SetW WINDOW('Alignment settings'),AT(,,250,322),CENTER,MODAL,SYSTEM,GRAY,FONT('Segoe UI',9)
    PROMPT('These set comment and declaration alignment for the preview. Save profile keeps them with the style.'),AT(8,6,234,18),USE(?stHdr)
    PROMPT('Comment gap:'),AT(8,30),USE(?stL1)
    SPIN(@n3),AT(150,28,52,11),USE(setGapV),RANGE(1,40)
    PROMPT('Comment limit:'),AT(8,44),USE(?stL2)
    SPIN(@n3),AT(150,42,52,11),USE(setLimitV),RANGE(0,400)
    PROMPT('Comment slack:'),AT(8,58),USE(?stL3)
    SPIN(@n3),AT(150,56,52,11),USE(setSlackV),RANGE(0,400)
    PROMPT('Comment outlier:'),AT(8,72),USE(?stL4)
    SPIN(@n3),AT(150,70,52,11),USE(setOutV),RANGE(0,400)
    PROMPT('Declaration outlier:'),AT(8,86),USE(?stL5)
    SPIN(@n3),AT(150,84,52,11),USE(setDeclV),RANGE(0,400)
    PROMPT('Comment wrap:'),AT(8,100),USE(?stL6)
    SPIN(@n4),AT(150,98,52,11),USE(setWrapV),RANGE(0,400)
    PROMPT('Comment split:'),AT(8,114),USE(?stL7)
    SPIN(@n4),AT(150,112,52,11),USE(setSplitV),RANGE(0,400)
    PROMPT('Comment reach:'),AT(8,128),USE(?stL8)
    SPIN(@n3),AT(150,126,52,11),USE(setReachV),RANGE(0,400)
    PROMPT('Comment run:'),AT(8,142),USE(?stL9)
    SPIN(@n3),AT(150,140,52,11),USE(setRunV),RANGE(0,400)
    ! the check box starts at 70, where the choice rows' frames start, and ends clear of the spin
    PROMPT('Code width:'),AT(8,156),USE(?stL10)
    CHECK('Never split'),AT(70,155,74,10),USE(setNeverV)
    SPIN(@n4),AT(150,154,52,11),USE(setWidthV),RANGE(40,400)
    ! THE SIX CHOICE ROWS: one frame each, all the same size. A BOXED OPTION draws its top line about half a text
    !   height below its top edge, so the radios sit 5 units down in an 18-unit frame, clear of the line.
    PROMPT('Floor:'),AT(8,174),USE(?stL11)
    OPTION,AT(70,168,172,18),USE(setFloorV),BOXED
      RADIO('near'),AT(76,173,44,10),USE(?stFl1)
      RADIO('commented'),AT(130,173,62,10),USE(?stFl2)
      RADIO('all'),AT(196,173,30,10),USE(?stFl3)
    END
    PROMPT('Operator:'),AT(8,196),USE(?stL12)
    OPTION,AT(70,190,172,18),USE(setOpV),BOXED
      RADIO('code'),AT(76,195,44,10),USE(?stOp1)
      RADIO('bar'),AT(130,195,40,10),USE(?stOp2)
    END
    PROMPT('End row:'),AT(8,218),USE(?stL13)
    OPTION,AT(70,212,172,18),USE(setEndV),BOXED
      RADIO('take'),AT(76,217,44,10),USE(?stEn1)
      RADIO('count'),AT(130,217,50,10),USE(?stEn2)
    END
    PROMPT('Continuation:'),AT(8,240),USE(?stL14)
    OPTION,AT(70,234,172,18),USE(setContV),BOXED
      RADIO('indent'),AT(76,239,50,10),USE(?stCo1)
      RADIO('none'),AT(130,239,44,10),USE(?stCo2)
    END
    PROMPT('Bar + comment:'),AT(8,262),USE(?stL15)
    OPTION,AT(70,256,172,18),USE(setBarV),BOXED
      RADIO('bar'),AT(76,261,36,10),USE(?stBa1)
      RADIO('comment'),AT(130,261,64,10),USE(?stBa2)
    END
    PROMPT('Keep lined up:'),AT(8,284),USE(?stL16)
    OPTION,AT(70,278,172,18),USE(setKeepV),BOXED
      RADIO('aligned'),AT(76,283,56,10),USE(?stKe1)
      RADIO('off'),AT(130,283,36,10),USE(?stKe2)
    END
    BUTTON('&OK'),AT(140,302,50,14),USE(?SetOk),DEFAULT
    BUTTON('&Cancel'),AT(194,302,50,14),USE(?SetCancel)
  END

! the rule workbench - a second modal window with lists. FIXED size (no RESIZE, so
!    no reflow). One rule per visit. NameW/PasteW modal pattern: local accept loop,
!    break on Save/Cancel.
WbW WINDOW('Rule workbench - user rules in VitStyle.rules.txt'),AT(,,480,326),CENTER,MODAL,SYSTEM,GRAY, |
      FONT('Segoe UI',9)
    PROMPT('Rule:'),AT(6,6),USE(?WbP1)
    LIST,AT(30,4,300,12),USE(wbPickTxt),DROP(15),FROM(WbrQ),FORMAT('300L(2)@s70@')     ! pick-to-edit: EVENT:NewSelection of the DROP loads the rule (WbLoadPick)
    PROMPT('Group:'),AT(340,6),USE(?WbP2)
    ENTRY(@s50),AT(366,4,108,12),USE(wbGrp)
    PROMPT('Rule text - pattern ==> replacement, then optional WHERE / NOTE(...) / SKIP / ONCE:'),AT(6,20),USE(?WbP3)
    TEXT,AT(6,30,468,44),USE(draftVar),VSCROLL,ALRT(CtrlA)
    BUTTON('&Lint'),AT(6,78,44,14),USE(?WbLintBtn)
    BUTTON('&Test'),AT(54,78,44,14),USE(?WbTestBtn)
    BUTTON('&Save'),AT(388,78,44,14),USE(?WbSaveBtn)
    BUTTON('Cancel'),AT(436,78,38,14),USE(?WbCancelBtn)
    PROMPT('Lint (combined shipped + user + draft; zero errors required to save):'),AT(6,96),USE(?WbP4)
    TEXT,AT(6,106,468,40),USE(wbLintTxt),VSCROLL,READONLY,ALRT(CtrlA)
    PROMPT('Draft fires on the current preview source:'),AT(6,150),USE(?WbChgHdr)
    LIST,AT(6,160,468,48),USE(?WbChgList),VSCROLL,FROM(WbChgQ),FORMAT('40R(2)~Lin' &   |
        'e~@n7@420L(2)~Change~@s255@')
    PROMPT('Before'),AT(6,212),USE(?WbP5)
    PROMPT('After (draft applied on top of the current selection)'),AT(242,212),USE(?WbP6)
    ! the same font and scrolling text column as the main window's panes; 184 = 232 less 36 for Line and 12 for the scroll bar
    LIST,AT(6,222,232,98),USE(?WbBefList),VSCROLL,FROM(WbBefQ),FONT('Consolas',9),FORMAT('36R(2)~Lin' & |
        'e~@n7@184L(2)*~Source~S(1040)@s255@')
    LIST,AT(242,222,232,98),USE(?WbAftList),VSCROLL,FROM(WbAftQ),FONT('Consolas',9),FORMAT('36R(2)~L' & |
        'ine~@n7@184L(2)*~Transformed~S(1040)@s255@')
  END

dbg StringTheory                                                                       ! for trace

  CODE
  rulesFn.setValue(CmdArg(1))
  rulesFn.trim()
  if ~rulesFn._DataEnd
    ! the default rule file, and it is named on screen: a preview has to say which rule
    ! set it ran, or it cannot be compared with a batch run.
    rulesFn.setValue('vitrules.txt')
    if ~exists(rulesFn.getValue())
      Message('VitStyle: no rule file given, and the default ' & clip(rulesFn.getValue()) & |
              ' is not in this directory.||Run:  VitStyle <<rulefile>', 'VitStyle', ICON:Exclamation)
      halt(1)                                                                ! fatal path: a bare halt() exits 0 and scripts read SUCCESS
    end
    Message('No rule file given - using ' & clip(rulesFn.getValue()) & '.' & |
            '||Run  VitStyle <<rulefile>  to choose a different one.', 'VitStyle', ICON:Asterisk)
  end
  profFn.setValue(ExeDir())
  profFn.append('VitStyle.profiles.txt')
  userFn.setValue(ExeDir())                                                  ! the user rulefile lives next to the exe,
  userFn.append('VitStyle.rules.txt')                                        !        like the profile file
  uiFn.setValue(ExeDir())                                                    ! UI prefs (changed-line colour)
  uiFn.append('VitStyle.ui.txt')
  LoadUiPrefs()
  vwLock &= NewCriticalSection()

  LoadEverything()
  eng.Init(rl)                                                               ! preview engine shares the loaded rules + resolver
  eng.progressFn = ''                                                        ! no heartbeat file for the interactive preview
  eng.copiesText = 1                                                         ! each preview keeps the statements of the text, for Ctrl+K
  engReady = 1
  CaptureAlignDefaults()                                                     ! the engine is untouched here, so these ARE the shipped values
  setStyle = rl.appliedStyle                                                 ! and the opening style's own alignment settings, so the
  ApplyStyleSettings()                                                       !   first preview is already what a batch run would write
  SetDemo()                                                                  ! start with the built-in demo source

  open(W)
  0{PROP:Text} = 'VitStyle ' & vr:version & ' - rule selection & live preview'
  sciTitle = 0{PROP:Text}
  SciInit()
                                                               ! the version in the title, from the SAME
                                                               !   equate every report prints, so the two
                                                               !   cannot drift. Set here rather than in
                                                               !   the WINDOW literal for exactly that.
  0{PROP:MinWidth}  = 440                                                    ! A FLOOR THE RESIZE CANNOT BE ASKED TO COPE WITH.
  0{PROP:MinHeight} = 260                                                    !   440 is what the SHORT button row needs. ResizeControls
                                                                             !   works to rW = winW - 268, so 440 leaves 172 for a row
                                                                             !   of 120 plus 12 of gaps, and it drops to the short
                                                                             !   captions below rW 274 rather than clipping them.
                                                                             !   260 keeps the preview panes above their own 40-unit
                                                                             !   floor with the change list and the row below it.
                                                                             !   Set BEFORE the maximise so the first reflow has them.
  0{PROP:Maximize} = 1                                                       ! open MAXIMIZED (PROP:Maximize on the window) - the preview panes are what the window is for
  ResizeControls()                                                           ! reflow the preview lists to the maximized client size
  post(EVENT:Sized)                                                          ! one reflow from INSIDE the loop, so the opening layout is settled whatever order the maximise and the
                                                                             !   first paint happen in. Cheap, and it makes startup deterministic rather than order-dependent.
  syncLock = 0 ; lastSync = 0 ; progBef = 1 ; progAft = 1                    ! pane sync baselines
  BuildStyleList()
  BuildDisplay()                                                             ! BuildDisplay does not refresh the preview itself, so:
  if CmdArg(2) then LoadSourceFile(CmdArg(2)).                               ! a source named after the rule file: opened at once
  if ~records(PvBefQ) then RefreshPreview().                                 ! none named, or it could not be opened: the demo
  accept
    if sciHas then Sci.TakeEvent().
    if aftHas then Aft.TakeEvent().
    case accepted()
    of ?ApplyBtn
      x = choice(?styPickTxt)                                                ! the DROP's current selection, 1-based; 0 = none
      if x
        get(StyQ, x)
        if ~errorcode()
          curStyle = sq:nm
          SciPlain()                                                         ! what the title said of the style before is no longer so
          free(OvrQ)                                                         ! picking a style resets individual overrides - a style IS the selection
          setForce = 1                                                       !   and its Align settings, even when it is the style already in force
          ApplyOverrides()
        end
      end
    of ?ToggleBtn
      ToggleCurrent()
    of ?HelpBtn
      HelpOpen()
    of ?ChgColorBtn                                                          ! pick fills A then B; persists in VitStyle.ui.txt
      if COLORDIALOG('Changed-line colour A', chgColor)
        if COLORDIALOG('Changed-line colour B (alternating blocks)', chgColor2) then.
        SaveUiPrefs()
        RefreshPreview()                                                     ! re-mark with the new colours
      end
    of ?hideLay
      SaveUiPrefs()
      RefreshPreview()
    of ?NamesBtn
      if copiesOn
        copiesOn = 0                                                         ! the Copies list away: the Changes list back
      else
        namesOn = 1 - namesOn                                                ! Changes <-> Names, in the same place
      end
      NamesMode()
      RefreshPreview()
    of ?SortBtn
      sortMode = 1 - sortMode                                                ! toggle rule# <-> line#
      SortChanges()
    of ?PrevChg
      if ~records(ChgQ) then cycle.
      x = choice(?ChangeList)                                                ! 0 if the change list was never clicked
      if x > 1 then x -= 1 else x = 1.
      select(?ChangeList, x)
      GotoChange()
    of ?NextChg
      if ~records(ChgQ) then cycle.
      x = choice(?ChangeList)
      if x < records(ChgQ) then x += 1 else x = records(ChgQ).               ! x=0 -> 1 (first)
      select(?ChangeList, x)
      GotoChange()
    of ?fndTxt      orof ?fndRep                                             ! the keyboard leaves a box of the find row
      SciFindRead(0)
    of ?fndPrevBtn
      SciFindGo(-1)
    of ?fndNextBtn
      SciFindGo(1)
    of ?fndCloseBtn
      SciFindHide()
    of ?fndRepBtn
      SciRepl(0)
    of ?fndAllBtn
      SciRepl(1)
    of ?ChgApplyBtn
      ChgApply()
    of ?SciBtn
      SciToggle()
    of ?SciWideBtn
      SciWide()
    of ?OpenBtn                                                              ! each of the three replaces the editor's text:
      if SciMayClose() then LoadSourceFile().                                !   unsaved changes are asked about first
    of ?DemoBtn
      if SciMayClose() then SetDemo() ; RefreshPreview().
    of ?PasteBtn
      if SciMayClose() then PasteSnippet().
    of ?SettingsBtn
      SciTyped()                                                             ! text just typed reaches the preview first
      AlignSettings()
    of ?SaveBtn
      SciTyped()                                                             ! text just typed reaches the preview first
      SaveProfile()
    of ?WbBtn
      SciTyped()                                                             ! text just typed reaches the preview first
      Workbench()                                                            ! modal - returns after Save/Cancel; Save already refreshed everything
    of ?CloseBtn
      if ~SciMayClose() then SciUnder() ; cycle.
      break
    end
    case event()
    of EVENT:OpenWindow
      if sciHas then SciSetup() ; Sci.SetHide(true) ; hide(?BeforeSci).      ! made, and out of sight until the button asks for it
      AftSetup()                                                             ! the After view too
    of SCEN_CHANGE
      if field() = ?BeforeSci then 0{PROP:Timer} = 50.                       ! half a second after the last key
    of EVENT:Timer
      0{PROP:Timer} = 0
      if sciJump then JumpToLine(sciJump) ; sciJump = 0.                     ! a Ctrl+click's jump
      SciTyped()
    of SCIEV:Click
      if field() = ?BeforeSci and SciName(Sci) then SciClick(0).
      if field() = ?AfterSci and SciName(Aft) then SciClick(1).              ! in the After view: the name through its source line
    of SCN_UPDATEUI                                                          ! the caret first: a caret sync places both panes, and the
      if field() = ?BeforeSci then SciCaret() ; SciScroll(1).                !   scroll it makes is then known, not passed on
      if field() = ?AfterSci then AftCaret() ; SciScroll(2).
    of SCEN_SETFOCUS                                                         ! the editor has the keyboard: it is the window's field too
      if field() = ?BeforeSci then SciKeys().
      if field() = ?AfterSci then AftKeys().
    of EVENT:Selected
      if field() = ?BeforeSci then SciFocus().
      if field() = ?AfterSci then AftFocus().
    ! the keys below come from every Scintilla control of the window: each acts on the editor only when the editor
    !   sent it, so Ctrl+S in the After view never saves the editor's file
    ! The After view is read-only: Ctrl+S there saves nothing and says so, Ctrl+F and F3 search the view, Ctrl+H
    !   shows the find row without its Replace boxes, Alt+Left and Alt+Right go back and forward as in the editor
    of SCIEV:Save
      if field() = ?BeforeSci then SciSave().
      if field() = ?AfterSci then 0{PROP:Text} = clip(sciTitle) & ' - the After pane is read-only: nothing is saved from it. Ctrl+S in the editor saves the source'.
    of SCIEV:Back
      if field() = ?BeforeSci or field() = ?AfterSci then SciBack(-1).
    of SCIEV:Forward
      if field() = ?BeforeSci or field() = ?AfterSci then SciBack(1).
    of SCIEV:Find    orof SCIEV:Replace orof SCIEV:FindNext orof SCIEV:FindPrev
      if field() = ?BeforeSci then fndIn = 1.
      if field() = ?AfterSci then fndIn = 2.
      if field() = ?BeforeSci or field() = ?AfterSci
        case event()
        of SCIEV:Find
          SciFindShow(1)
        of SCIEV:Replace
          SciFindShow(2)
        of SCIEV:FindNext
          SciFindGo(1)
        of SCIEV:FindPrev
          SciFindGo(-1)
        end
      end
    of SCIEV:Esc
      if field() = ?BeforeSci or field() = ?AfterSci
        if copiesOn and ~fndUp then copiesOn = 0 ; NamesMode().              ! the find row closes first, then the Copies list
        SciFindHide()
      end
    of SCIEV:Copies
      if field() = ?BeforeSci then SciCopies().
    end
    case event()
    of EVENT:Notify
      ViewerNote()
    of EVENT:AlertKey
      if field() = ?GrpList and keycode() = MouseLeft2
        ToggleCurrent()
      elsif field() = ?ChangeList and keycode() = MouseLeft2
        GotoChange()
      elsif field() = ?ChangeList and keycode() = CtrlMouseLeft2
        ChgApply()
      elsif field() = ?NamesList and keycode() = MouseLeft2
        GotoName(1)
      elsif field() = ?CopiesList and keycode() = MouseLeft2
        GotoCopy()
      elsif field() >= ?fndPrompt and field() <= ?fndMsg                     ! Enter, F3, Shift+F3, Esc in the find row
        SciFindKey()
      end
    of EVENT:NewSelection
      if field() = ?GrpList
        ShowDoc()
      elsif field() = ?ChangeList
        GotoChange()
      elsif field() = ?NamesList
        GotoName(0)
      elsif field() = ?CopiesList
        GotoCopy()
      elsif field() = ?fndTxt or field() = ?fndRep                           ! IMM: a box of the find row, as it is typed in
        SciFindRead(1)
      elsif field() = ?nmFind                                                ! IMM: each key narrows the list
        update(?nmFind)
        BuildNames()
      ! ---- pane->pane click sync (DEBOUNCE approach) ----
      ! The echo of our own programmatic select() lands within a few centiseconds, so a
      ! CLOCK() debounce skips it (and any burst), which is what breaks the ping-pong.
      ! syncLock guards re-entrancy; SyncPanes must NOT test it.
      ! The progBef/progAft baseline stops a same-row no-op from re-syncing.
      elsif field() = ?BeforeList                                            ! select a source line -> scroll After to its aligned line
        if ~syncOn or syncLock or (clock() >= lastSync and clock() - lastSync < 5) then cycle. ! syncOn=0 -> pane sync OFF (usable, no loop). Flip syncOn to debug.
        syncLock = 1
        syncRow = choice(?BeforeList)
        if syncRow and syncRow <> progBef
          progBef = syncRow
          SyncPanes(1)
          lastSync = clock()
        end
        syncLock = 0
      elsif field() = ?AfterList
        if ~syncOn or syncLock or (clock() >= lastSync and clock() - lastSync < 5) then cycle.
        syncLock = 1
        syncRow = choice(?AfterList)
        if syncRow and syncRow <> progAft
          progAft = syncRow
          SyncPanes(2)
          lastSync = clock()
        end
        syncLock = 0
      end
    of EVENT:Sized        orof EVENT:Maximized orof EVENT:Restored
      ! *** THESE ARE THREE SEPARATE EVENTS AND THE WINDOW SENDS THE RIGHT ONE. *** LRM: Sized
      ! is "the user has RESIZED the window", Maximized is "the user has MAXIMIZED" and Restored
      ! is "restored the window's previous size". Handle Sized alone and maximising or restoring
      ! reflows nothing, so a maximised window lays itself out for whatever size it happened to
      ! have at startup and leaves dead grey down the right and along the bottom. All three are
      ! caught here, on purpose.
      ResizeControls()
      if sciHas then Sci.TakeSized().
      if aftHas then Aft.TakeSized().
    of EVENT:CloseWindow
      if ~SciMayClose() then SciUnder() ; cycle.
      break
    end
    ChgApplyShow()
    ! Go to a procedure, Find in all files and the marks of the checks: their keys and events, after the window's own
    VmEvent()
    SciUnder()
  end
  if helpHook then VsUnhook(helpHook) ; helpHook = 0.
  VwEnd()
  if vwThread
    if ViewerUp() then post(EVENT:CloseWindow, , vwThread).
    SaveUiPrefs()
    vwWin = SciGetProp(W{PROP:Handle}, vwProp)                               ! the viewer's window, 1 while it is being made, 0 when there is none
  end
  if sciHas then Sci.Kill() ; Aft.Kill().                                    ! both together: the second Kill finds the window's procedure given back
  close(W)
  ! the program ends when the viewer has closed. One deep in a Regex search closes when the search ends, which can be
  ! never: after three seconds the program is ended without it. The viewer only reads, so nothing is lost
  if vwWin > 1
    loop 30 times
      if ~SciIsWindow(vwWin) then break.
      SciSleep(100)
    end
    if SciIsWindow(vwWin) then SciEndProcess(SciThisProcess(), 0).
  end
  return

! ====================================================================================
! word pN of the command line. A blank ends a word unless it is inside quotes, and the quotes are taken off. A comma
! is a character like any other: COMMAND(n) would end the word there, and a file name can hold one.
! ------------------------------------------------------------------------------------
CmdArg PROCEDURE(LONG pN)
ln    StringTheory
  code
  ln.setValue(command())
  ln.replaceByte(9, 32)                                                            ! a tab separates words too
  ln.split(' ', '"', '"', , st:clip, st:left)
  ln.removeLines()
  if pN > ln.records() then return ''.
  ln.setValueFromLine(pN)
  ln.removeByte(34)                                                                ! remove all <double quote>
  return ln.getValue()

! ====================================================================================
LoadEverything PROCEDURE()
e     LONG,AUTO
i     LONG,AUTO
biBad StringTheory ! BUILTIN lines naming a builtin the engine does not have - the issues list carries them, this is not shown
  code
  rl.LoadFile(rulesFn.getValue())                                                  ! load errors surface via the issues list below

  ! ---- THE SHIPPED RULE FILE IS CHECKED FIRST, AND ON ITS OWN. An error in it is fatal.
  !      Checked before the user file and the profiles are added, every error found here
  !      is the shipped file's - and every error the combined set shows below is not.
  rl.Lint()
  eng.CheckBuiltinNames(rl, biBad)                                                 ! a misspelt BUILTIN in it is fatal like every other error in it
  e = rl.ErrorCount()
  if e
    scratch.setValue('VitStyle: ' & e & ' error(s) in ' & clip(rulesFn.getValue()) & ' - fix the rule file first.')
    loop i = 1 to records(rl.issues)
      get(rl.issues, i)
      if rl.issues.sev <> vr:sevError then cycle.
      scratch.append('|line ' & rl.issues.lineNo & ': ' & clip(rl.issues.msg))
      if scratch._DataEnd > 700 then break.
    end
    message(scratch.getValue(), 'VitStyle', ICON:Exclamation)
    halt(1)                                                                        ! fatal path: a bare halt() exits 0 and scripts read SUCCESS
  end

  ! ---- the user rulefile loads NON-FATALLY - validate the combined set on the
  !      SCRATCH instance first; only a clean set is appended to the live rl. A broken
  !      user file -> message + skipped for the session; the workbench still opens (its
  !      lint/test rebuild wbRl from disk, so the user can fix and re-save from there).
  !      The shipped file passed on its own above, so EVERY error the combined set has
  !      is the user file's: a line that does not parse, a lint error (a metavar its
  !      pattern lacks, a rule that is the exact inverse of a shipped one) or a misspelt
  !      BUILTIN. An error that carries no user-file line is listed by its text alone.
  userLoaded = 0
  if exists(userFn.getValue())
    wbRl.LoadFile(rulesFn.getValue())
    wbRl.LoadUserRules(userFn.getValue())
    wbRl.Lint()
    eng.CheckBuiltinNames(wbRl, biBad)                                             ! a misspelt BUILTIN is an error in the user file, not a silent skip
    e = wbRl.ErrorCount()
    if e
      scratch.setValue('VitStyle: ' & wbRl.ErrorCount() & ' error(s) with ' & clip(userFn.getValue()) & |
                       ' loaded - USER RULES SKIPPED this session.|Fix them in the Workbench or an editor.')
      loop i = 1 to records(wbRl.issues)
        get(wbRl.issues, i)
        if wbRl.issues.sev <> vr:sevError then cycle.
        if wbRl.issues.lineNo >= vr:userBase                                       ! workbench display = U<n>
          scratch.append('|U' & (wbRl.issues.lineNo - vr:userBase) & ': ')
        else
          scratch.append('|')
        end
        scratch.append(clip(wbRl.issues.msg))
        if scratch._DataEnd > 700 then break.
      end
      message(scratch.getValue(), 'VitStyle', ICON:Exclamation)                    ! NON-fatal: only a shipped-file error halts
    else
      rl.LoadUserRules(userFn.getValue())                                          ! clean -> append to the LIVE set (load order:
      userLoaded = 1                                                               !   shipped, then user, then the profile styles)
    end
  end

  profLoaded = 0
  if exists(profFn.getValue())
    e = rl.ErrorCount()                                                            ! parse errors so far belong to the rules (+user) load
    rl.LoadStyleFile(profFn.getValue())
    if rl.ErrorCount() > e
      ! profiles are machine-written convenience - a broken one must not brick
      ! startup, and its errors are not the rule file's. Report against the RIGHT
      ! file, then rebuild WITHOUT the profile layer - the same non-fatal treatment
      ! the user rulefile gets above - so no half-read profile is ever offered.
      scratch.setValue('VitStyle: ' & rl.ErrorCount() - e & ' error(s) in ' & clip(profFn.getValue()) & |
                       ' (your saved profiles) - PROFILES SKIPPED this session.'                      & |
                       '|Fix or delete that file; until then the style list shows shipped styles only.')
      ! Said once a session: a workbench Save reloads this file, and the box has been seen already.
      if ~profSaid
        message(scratch.getValue(), 'VitStyle', ICON:Exclamation)
        profSaid = 1
      end
      rl.LoadFile(rulesFn.getValue())                                              ! full rebuild, no profile layer
      if userLoaded then rl.LoadUserRules(userFn.getValue()).
    else
      profLoaded = 1
    end
  end
  if rl.lastUsed and rl.FindStyle(rl.lastUsed)                                     ! open on the profile saved last (the LASTUSED marker)
    curStyle = rl.lastUsed
  end
  rl.Resolve(curStyle, '', '')
  HarvestDocs()
  rulesLbl = clip(rulesFn.getValue()) & '   (' & records(rl.groups) & ' groups, ' & records(rl.rules) & ' rules' & |
             choose(userLoaded = 1, ' incl user', '') & ')'

! ====================================================================================
RefreshProfiles PROCEDURE()
i  LONG,AUTO
  code
  loop i = records(rl.styles) to 1 by -1 ! drop old profile rows. The row OWNS its member
    get(rl.styles, i)                    !   list, so the object goes FIRST - deleting the
    if rl.styles.isProfile               !   row drops the only pointer there is to it, and
      dispose(rl.styles.members)         !   every save comes back through here.
      delete(rl.styles)                  ! dispose of a NULL is a no-op, so no guard is needed
    end
  end
  ! A shipped style's settings come only from a SETTINGS line in the profiles file (a rule
  ! file refuses one), and a profile that takes the shipped name is given them as it loads.
  ! So they are cleared before the file is read again: after a save, every style has only
  ! the settings the file now holds.
  loop i = 1 to records(rl.styles)
    get(rl.styles, i)
    if rl.styles.settings
      rl.styles.settings = ''
      put(rl.styles)
    end
  end
  profLoaded = 0
  if exists(profFn.getValue())
    rl.LoadStyleFile(profFn.getValue())
    profLoaded = 1
  end

! ====================================================================================
! Comment block immediately preceding each GROUP line -> DocsQ. Blank lines and
! rule lines reset the accumulator, so only the directly-attached block counts.
! BOTH FILES ARE HARVESTED. The user rule file's groups sit in rl.groups beside the
! shipped ones and are offered in the same list, so a group described in the user file
! has to find its description here too - otherwise the panel tells the reader there is
! no description while the block is sitting in the file they wrote it in.
! ------------------------------------------------------------------------------------
HarvestDocs PROCEDURE()
  code
  free(DocsQ)
  HarvestDocsFile(rulesFn.getValue())
  if userLoaded then HarvestDocsFile(userFn.getValue()).

! ====================================================================================
! One rule file's blocks, appended to DocsQ. A line is read as the rule loader reads it,
! a tab as a blank, so a GROUP line with a tab after the keyword finds its block too.
! ------------------------------------------------------------------------------------
HarvestDocsFile PROCEDURE(STRING pFn)
i    LONG,AUTO
j    LONG,AUTO
p    LONG,AUTO
line StringTheory
body StringTheory ! the note text, indent intact
acc  StringTheory
! #Removed as not used: up   StringTheory
nm   StringTheory
cut  StringTheory ! the line that ends a description cut to fit
  code
  if not raw.LoadFile(pFn) then return.
  raw.LineEndings(st:unix)
  raw.split('<10>')
  loop i = 1 to raw.records()
    line.setValue(raw.getLine(i))
    line.replaceByte(9, 32)
    line.trim()
    if ~line._DataEnd
      acc.free()
      cycle
    end
    if line.valuePtr[1] = '!'
      line.removeFromPosition(1, 1)                 ! strip the bang; keep the text
      body.setValue(line)                           ! KEEP THE INDENT OF AN EXAMPLE.
      if body._DataEnd and body.valuePtr[1] = ' '   !   The line arrives already trimmed at
        body.removeFromPosition(1, 1)               ! both ends, so only ONE leading space
      end                                           !   is dropped - the space that separates the bang from the text. Whatever is left was put there on purpose, and for a note whose example is a
                                                    !   BLOCK the indent IS the example: trimming it showed the user if x / y = 1 / end flush left, which is the one thing the note was drawing.
      line.trim()                                   ! the ruler test wants it flush
      if line._DataEnd and (line.valuePtr[1] = '-' or line.valuePtr[1] = '=')
        j = 1                                       ! A RULER IS ALL DASHES, not merely
        loop while j <= line._DataEnd               !   STARTING with one. Testing the first
          if line.valuePtr[j] <> '-' and            |              !   byte alone ate every example line in
             line.valuePtr[j] <> '=' then break.    !   the file - `--group=analysis` and the
          j += 1                                    !   like - so notes that introduced a
        end                                         !   switch showed the user a dangling
        if j > line._DataEnd then cycle.            !   colon and no switch.
      end
      if acc._DataEnd then acc.append('<13,10>').
      acc.append(body)
      cycle
    end
    if line._DataEnd > 6 and upper(line.valuePtr[1 : 6]) = 'GROUP '
      nm.setValue(line.valuePtr[7 : line._DataEnd])
      p = nm.findByte(33)                           ! a trailing comment is no part of the name  ! <bang>  ! '!'
      if p then nm.setLength(p - 1).
      p = nm.findByte(44)                           ! <comma>
      if p then nm.setLength(p - 1).
      nm.trim()
      clear(DocsQ)
      dq:name = nm.getValue()
      ! A DESCRIPTION LONGER THAN THE PANEL HOLDS SAYS SO. Cut without a word, it stops
      ! mid-sentence and reads as complete; the rest is still in the rule file.
      if acc._DataEnd > size(dq:txt)
        cut.setValue('<13,10>... (the rest is in the rule file, above GROUP ' & clip(dq:name) & ')')
        acc.setLength(size(dq:txt) - cut._DataEnd)
        acc.append(cut)
      end
      dq:txt  = acc.getValue()
      add(DocsQ)
    end
    acc.free()
  end

! ====================================================================================
! The Style list. A ROW IS OFFERED ONLY WHEN PICKING IT GETS IT. A profile named like a
! shipped style hides that style - FindStyle takes the last match, and profiles load last -
! so the shipped row is left out, and the profile's row says that it hides one.
! ------------------------------------------------------------------------------------
BuildStyleList PROCEDURE()
i  LONG,AUTO
hd BYTE,AUTO
  code
  free(StyQ)
  clear(StyQ)
  sq:shown = '(file defaults)'
  sq:nm    = ''
  add(StyQ)
  loop i = 1 to records(rl.styles) ! shipped first, then profiles (load order gives that)
    get(rl.styles, i)
    hd = 0
    if rl.styles.isProfile
      hd = ShippedStyleNamed(rl.styles.name)
    elsif rl.FindStyle(rl.styles.name) <> i
      cycle
    end
    get(rl.styles, i)
    clear(StyQ)
    sq:shown = clip(rl.styles.name) & choose(rl.styles.isProfile = 1, '  (profile)', '')
    if hd then sq:shown = clip(rl.styles.name) & '  (profile, hides shipped)'.
    sq:nm    = rl.styles.name
    add(StyQ)
    if upper(rl.styles.name) = upper(curStyle)
      styPickTxt = sq:shown
    end
  end
  if ~curStyle then styPickTxt = '(file defaults)'.
  display()

! ====================================================================================
BuildDisplay PROCEDURE()
g    LONG,AUTO
n    LONG
sv   LONG,AUTO
  code
  sv = choice(?GrpList)
  free(DispQ)
  loop g = 1 to records(rl.groups)
    get(rl.groups, g)
    clear(DispQ)
    if rl.groups.choiceName
      pq:state  = choose(rl.groups.selected = 1, '  (o)', '  ( )')
    else
      pq:state  = choose(rl.groups.selected = 1, '  [X]', '  [ ]')
    end
    pq:name   = rl.groups.name
    pq:choice = rl.groups.choiceName
    if rl.groups.isUser = 1
      pq:choice = choose(~rl.groups.choiceName, '(user)', clip(rl.groups.choiceName) & ' (user)')
    end
    pq:info   = '' & (rl.groups.handCount + rl.groups.autoCount)
    pq:grpRow = g
    add(DispQ)
  end
  loop g = 1 to records(rl.rules)
    get(rl.rules, g)
    if ~rl.rules.groupId then n += 1.
  end
  clear(DispQ)
  pq:state  = '   - '
  pq:name   = '(ungrouped rules)'
  pq:choice = choose(~rl.ungroupedOff, 'always on', 'off in this style')
  pq:info   = '' & n
  pq:grpRow = 0
  add(DispQ)
  selSt.free()
  rl.SelectionTable(selSt)
  ! ONE ROW PER LINE OF THE ENGINE'S TABLE. This panel is the one thing in the window meant
  ! to be beyond doubt, so it holds the table whole: a queue has no length to run out of,
  ! however many groups there are, and a user's own groups are listed last. A line longer
  ! than a row holds ends in '...', so a cut line is never taken for the whole of it.
  free(EffQ)
  if selSt._DataEnd >= 2 and selSt.valuePtr[selSt._DataEnd - 1 : selSt._DataEnd] = '<13,10>' then selSt.setLength(selSt._DataEnd - 2). ! the ending goes first: split() keeps the empty piece after it
  selSt.split('<13,10>')
  loop g = 1 to selSt.records()
    clear(EffQ)
    eq:txt = selSt.getLine(g)
    if len(clip(selSt.getLine(g))) > size(eq:txt) then eq:txt[size(eq:txt) - 2 : size(eq:txt)] = '...'. ! cut for display: say so
    add(EffQ)
  end
  if sv then select(?GrpList, sv). ! keep the highlight through a rebuild
  display()
  ShowDoc()

! ====================================================================================
ApplyOverrides PROCEDURE()
grps  StringTheory
nogr  StringTheory
  code
  OverrideLists(grps, nogr) ! shared with the workbench test (same selection = honesty)
  rl.Resolve(curStyle, grps.getValue(), nogr.getValue())
  ! A STYLE CHANGE CARRIES ITS ALIGNMENT SETTINGS WITH IT; A GROUP TOGGLE DOES NOT. Resolve
  ! is what decides which style is in force - the rule file's own default when the user has
  ! picked none - so the test belongs after it. Toggling a group inside the same style leaves
  ! whatever the Align dialog holds exactly where it is.
  if setForce or upper(rl.appliedStyle) <> upper(setStyle)
    setForce = 0
    setStyle = rl.appliedStyle
    ApplyStyleSettings()
  end
  BuildDisplay()
  RefreshPreview()          ! selection changed -> re-run the live preview (same resolver, honesty invariant)

! ====================================================================================
! OvrQ -> comma lists for Resolve. Factored from ApplyOverrides so the workbench
! test resolves its SCRATCH set under the SAME style + overrides as the live preview
! (plus the draft group) - the honesty invariant extended to drafts.
! ------------------------------------------------------------------------------------
OverrideLists PROCEDURE(StringTheory pGrps, StringTheory pNogr)
i    LONG,AUTO
  code
  loop i = 1 to records(OvrQ) ! row order = click order; Resolve applies picks then unpicks
    get(OvrQ, i)
    get(rl.groups, oq:grpRow)
    if errorcode() then cycle.
    if oq:mode = 1
      if pGrps._DataEnd then pGrps.append(',').
      pGrps.append(clip(rl.groups.name))
    else
      if pNogr._DataEnd then pNogr.append(',').
      pNogr.append(clip(rl.groups.name))
    end
  end

! ====================================================================================
ToggleCurrent PROCEDURE()
r    LONG,AUTO
g    LONG,AUTO
m    BYTE,AUTO
i    LONG,AUTO
  code
  r = choice(?GrpList)
  if ~r then return.
  get(DispQ, r)
  if errorcode() or ~pq:grpRow then return. ! the (ungrouped) footer row toggles nothing
  g = pq:grpRow
  get(rl.groups, g)
  m = choose(rl.groups.selected = 1, 2, 1)  ! flip the RESOLVED state
  loop i = 1 to records(OvrQ)               ! one row per group, re-added at the END so the
    get(OvrQ, i)                            ! latest click wins inside its list
    if oq:grpRow = g then delete(OvrQ) ; break.
  end
  clear(OvrQ)
  oq:grpRow = g
  oq:mode   = m
  add(OvrQ)
  ApplyOverrides()

! ====================================================================================
ShowDoc PROCEDURE()
r  LONG,AUTO
i  LONG,AUTO
  code
  r = choice(?GrpList)
  docTxt = ''
  if r
    get(DispQ, r)
    if ~errorcode() and pq:grpRow
      loop i = 1 to records(DocsQ)
        get(DocsQ, i)
        if upper(dq:name) = upper(pq:name)
          docTxt = dq:txt
          break
        end
      end
      if ~docTxt then docTxt = clip(pq:name) & ': no description block above its GROUP line.'.
    elsif ~errorcode()
      docTxt = choose(~rl.ungroupedOff, 'Rules outside any GROUP - always active, not selectable.', 'Rules outside any GROUP - off: this style begins with -* and runs only the groups it names.')
    end
  end
  display(?docTxt)

! ====================================================================================
! FULL-spelling member list of the CURRENT resolved state: every choice's winner
! by name (or -defaultMember when the choice sits at none), every standalone that
! diverges... plus ON standalones spelled explicitly. Full spelling survives
! future changes to the file defaults.
! ------------------------------------------------------------------------------------
CurrentMembers PROCEDURE()
g      LONG,AUTO
g2     LONG,AUTO
first  LONG,AUTO
chcU   STRING(vr:maxName),AUTO
win    STRING(vr:maxName),AUTO
def    STRING(vr:maxName),AUTO
nmG    STRING(vr:maxName),AUTO
selG   BYTE,AUTO
offG   BYTE,AUTO
mems   StringTheory
  code
  mems.free()
  if rl.ungroupedOff then mems.append('-*'). ! everything off first, the rules in no group too: what follows names what is on
  loop g = 1 to records(rl.groups)
    get(rl.groups, g)
    if rl.groups.choiceName
      chcU = upper(rl.groups.choiceName)
      first = 1
      loop g2 = 1 to g - 1
        get(rl.groups, g2)
        if upper(rl.groups.choiceName) = chcU then first = 0 ; break.
      end
      if ~first then cycle.
      win = ''
      def = ''
      loop g2 = 1 to records(rl.groups)
        get(rl.groups, g2)
        if upper(rl.groups.choiceName) <> chcU then cycle.
        if rl.groups.selected then win = rl.groups.name.
        if rl.groups.isDefault then def = rl.groups.name.
      end
      if win
        if mems._DataEnd then mems.append(', ').
        mems.append(clip(win))
      elsif def and ~rl.ungroupedOff         ! none of them: each is named as off, so none comes on if the rule file moves the default
        loop g2 = 1 to records(rl.groups)
          get(rl.groups, g2)
          if upper(rl.groups.choiceName) <> chcU or rl.groups.isUser then cycle.
          if mems._DataEnd then mems.append(', ').
          mems.append('-' & clip(rl.groups.name))
        end
      end
    else
      nmG  = rl.groups.name
      selG = rl.groups.selected
      offG = rl.groups.isOff
      if selG
        if mems._DataEnd then mems.append(', ').
        mems.append(clip(nmG))
      elsif ~offG and ~rl.ungroupedOff       ! off although the file default is on -> negate
        if mems._DataEnd then mems.append(', ').
        mems.append('-' & clip(nmG))
      end
    end
  end
  return choose(mems._DataEnd < 1, '', mems.valuePtr[1 : mems._DataEnd])

! ====================================================================================
SaveProfile PROCEDURE()
mems  StringTheory
sBody StringTheory ! layer 3: the alignment settings written on the SETTINGS line
  code
  profNm = ''
  nameOk = 0
  open(NameW)
  accept
    case accepted()
    of ?OkBtn
      if ~rl.IsGroupName(profNm)
        message('Profile names start with a letter and use letters/digits/_/:/- only.', 'VitStyle', ICON:Exclamation)
        select(?profNm)
        cycle
      end
      ! A SHIPPED STYLE'S NAME IS ASKED ABOUT FIRST. A profile of that name hides the shipped
      ! style, here and in a batch run given this profiles file - allowed on purpose, so it is
      ! the user's call, but one made knowingly. No keeps the box open for another name.
      if ShippedStyleNamed(profNm)
        if message('A shipped style is called ' & clip(profNm) & '. A profile of that name hides it' & |
                   ' - here, and in any batch run given this profiles file.'                         & |
                   '||Save the profile under this name anyway?', 'VitStyle', ICON:Question, BUTTON:Yes + BUTTON:No, BUTTON:No) = BUTTON:No
          select(?profNm)
          cycle
        end
      end
      nameOk = 1
      break
    of ?CancelBtn
      break
    end
    if event() = EVENT:CloseWindow then break.
  end
  close(NameW)
  if ~nameOk then return.
  mems.setValue(CurrentMembers())
  if ~mems._DataEnd
    message('Nothing to save: the whole file is at its defaults with no groups.', 'VitStyle', ICON:Asterisk)
    return
  end
  sBody.free()                                                                 ! layer 3: emit only the alignment settings that DIFFER from the tool's defaults - the word-valued ones included
  if eng.cmtGap       <> df:cmtGap       then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'cmtgap=' & eng.cmtGap). ! ONE list of defaults: what the engine
  if eng.alignLimit   <> df:alignLimit   then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'cmtlimit=' & eng.alignLimit). !   started with, captured by
  if eng.alignSlack   <> df:alignSlack   then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'cmtslack=' & eng.alignSlack). !   CaptureAlignDefaults - a literal
  if eng.alignOutlier <> df:alignOutlier then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'cmtoutlier=' & eng.alignOutlier). ! here would be a second list,
  if eng.declOutlier  <> df:declOutlier  then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'decloutlier=' & eng.declOutlier). ! and the day a default moves a
  if eng.cmtWrap      <> df:cmtWrap      then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'cmtwrap=' & eng.cmtWrap). !   setting a user set back to the
  if eng.cmtSplit     <> df:cmtSplit     then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'cmtsplit=' & eng.cmtSplit). !   OLD default would be lost
  if eng.cmtReach     <> df:cmtReach     then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'cmtreach=' & eng.cmtReach).
  if eng.cmtInner     <> df:cmtInner     then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'cmtinner=' & eng.cmtInner).
  if eng.cmtRun       <> df:cmtRun       then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'cmtrun=' & eng.cmtRun).
  if eng.widthArg     <> df:widthArg     then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'width=' & choose(eng.widthArg < 0, 0, eng.widthArg)).
  if eng.cmtFloor     <> df:cmtFloor     then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'cmtfloor=' & choose(eng.cmtFloor = 0, 'near', choose(eng.cmtFloor = 1, 'commented', 'all'))).
  if eng.cmtKeep      <> df:cmtKeep      then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'cmtkeep=' & choose(eng.cmtKeep = 0, 'off', 'aligned')).
  if eng.ignoreMarks  <> df:ignoreMarks  then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'ignoremarks=' & choose(eng.ignoreMarks = 0, 'off', 'on')).
  if eng.contBracket  <> df:contBracket  then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'contindent=' & choose(eng.contBracket = 0, 'indent', 'bracket')).
  if eng.cmtOpBar     <> df:cmtOpBar     then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'cmtop=' & choose(eng.cmtOpBar = 0, 'code', 'bar')).
  if eng.cmtEndCount  <> df:cmtEndCount  then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'cmtend=' & choose(eng.cmtEndCount = 0, 'take', 'count')).
  if eng.cmtContNone  <> df:cmtContNone  then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'cmtcont=' & choose(eng.cmtContNone = 0, 'indent', 'none')).
  if eng.cmtBarCmt    <> df:cmtBarCmt    then sBody.append(choose(~sBody._DataEnd, '', ' ') & 'cmtbar=' & choose(eng.cmtBarCmt = 0, 'bar', 'comment')).
  ! no length check: the engine's member list is a StringTheory with no length to
  ! exceed, so a selection can never be too long to write to the profiles file.
  if ~WriteProfileLine(profNm, mems.getValue(), sBody.getValue()) then return. ! the failure box has already shown - do not reload, reselect and then claim success
  RefreshProfiles()
  rl.Lint()                                                                    ! re-validate the new profile against the groups
  SciPlain()
  curStyle = profNm
  free(OvrQ)                                                                   ! the profile now IS the selection
  ApplyOverrides()
  KeepStyleAlign()
  BuildStyleList()
  message('Saved profile ' & clip(profNm) & ' to|' & clip(profFn.getValue())                                           & |
          '||Batch use:|VitTransform <<rules> <<src> <<out> --stylefile=VitStyle.profiles.txt --style=' & clip(profNm) & |
          choose(userLoaded = 1, ' --userrules=VitStyle.rules.txt', ''),                                                 |
          'VitStyle', ICON:Asterisk)

! ====================================================================================
! ShippedStyleNamed - 1 when a shipped STYLE answers to pName as FindStyle reads names: no
! case, and optimise / optimize / optimized all meaning optimised. FindStyle is asked for
! both names, so its own reading is the only one there is: two names that find the same
! row are the same name. FindStyle moves the styles buffer, so a caller re-gets its row.
! ------------------------------------------------------------------------------------
ShippedStyleNamed PROCEDURE(STRING pName)
i   LONG,AUTO
f   LONG,AUTO
nm  STRING(vr:maxName),AUTO
  code
  f = rl.FindStyle(pName)
  if ~f then return 0.
  loop i = 1 to records(rl.styles)
    get(rl.styles, i)
    if rl.styles.isProfile then cycle.
    nm = rl.styles.name
    if rl.FindStyle(nm) = f then return 1.
  end
  return 0

! ====================================================================================
! AlignSettings (layer 3) - the modal Alignment settings panel. Prefill the controls from
! the engine's current alignment fields, let the user edit, and on OK write them back and
! refresh the live preview. Save profile then records them as a SETTINGS line. The enum
! radios are 1-based; the engine fields are 0-based, so +1 on the way in, -1 on the way out.
! ------------------------------------------------------------------------------------
AlignSettings PROCEDURE()
  code
  setGapV   = eng.cmtGap
  setLimitV = eng.alignLimit
  setSlackV = eng.alignSlack
  setOutV   = eng.alignOutlier
  setDeclV  = eng.declOutlier
  setWrapV  = eng.cmtWrap
  setSplitV = eng.cmtSplit
  setReachV = eng.cmtReach
  setRunV   = eng.cmtRun
  setWidthV = choose(eng.widthArg < 40, 240, eng.widthArg)                  ! the spin edits a real split width; never split (--width=0) is the box beside it. 240 is the ENGINE's own default for a width never given
  setWidthP = setWidthV
  setNeverV = choose(eng.widthArg < 0)
  setNeverP = setNeverV
  setFloorV = eng.cmtFloor    + 1
  setOpV    = eng.cmtOpBar     + 1
  setEndV   = eng.cmtEndCount  + 1
  setContV  = eng.cmtContNone  + 1
  setBarV   = eng.cmtBarCmt    + 1
  setKeepV  = choose(~eng.cmtKeep, 2, 1)
  open(SetW)
  SpinRoom(?setGapV, setGapV)
  SpinRoom(?setLimitV, setLimitV)
  SpinRoom(?setSlackV, setSlackV)
  SpinRoom(?setOutV, setOutV)
  SpinRoom(?setDeclV, setDeclV)
  SpinRoom(?setWrapV, setWrapV)
  SpinRoom(?setSplitV, setSplitV)
  SpinRoom(?setReachV, setReachV)
  SpinRoom(?setRunV, setRunV)
  SpinRoom(?setWidthV, setWidthV)
  if setNeverV then disable(?setWidthV).
  accept
    case accepted()
    of ?SetOk
      ! ONE CHOICE WITH TWO ANSWERS. Comment wrap and Comment split both set the width a
      ! trailing comment is cut at, and a run given both keeps one of them and drops the
      ! other. The command line refuses the pair outright, so a profile written here must
      ! not be able to ask for something no run can honour.
      if setWrapV and setSplitV
        message('Comment wrap and Comment split cannot both be set.'                         & |
                '||Both cut a trailing comment at a width. Comment wrap also joins the rows' & |
                ' that fit back together again; Comment split only cuts.'                    & |
                '||Set one of the two to 0.', 'VitStyle', ICON:Exclamation)
        select(?setWrapV)
        cycle
      end
      eng.cmtGap       = setGapV
      eng.alignLimit   = setLimitV
      eng.alignSlack   = setSlackV
      eng.alignOutlier = setOutV
      eng.declOutlier  = setDeclV
      eng.cmtWrap      = setWrapV
      eng.cmtSplit     = setSplitV
      eng.cmtReach     = setReachV
      eng.cmtRun       = setRunV
      eng.cmtFloor     = setFloorV  - 1
      eng.cmtOpBar     = setOpV     - 1
      eng.cmtEndCount  = setEndV    - 1
      eng.cmtContNone  = setContV   - 1
      eng.cmtBarCmt    = setBarV    - 1
      eng.cmtKeep      = choose(setKeepV = 1)
      ! THE SPIN CANNOT SAY not-given (widthArg 0, the per-file scan) OR never-split
      ! (widthArg -1): its range is 40 to 400. So write the width back only when it was
      ! actually moved, or opening this dialog to change the comment gap pins every later
      ! run - and every profile saved from here on - to the number the box happened to show.
      ! NEVER SPLIT IS THE CHECK BOX. Ticked, it is never split. Unticked after it opened
      ! ticked, the spin's number is the width - 240 included, though the spin showed it.
      if setNeverV
        eng.widthArg = -1
      elsif setNeverP or setWidthV <> setWidthP
        eng.widthArg = setWidthV
      end
      break
    of ?SetCancel
      break
    of ?setNeverV
      if setNeverV then disable(?setWidthV) else enable(?setWidthV).
    end
    if event() = EVENT:CloseWindow then break.
  end
  close(SetW)
  RefreshPreview()

! ====================================================================================
! SpinRoom - a profile may hold a number past the range of its box, or with more digits than the box shows. The box
! pFeq is made to hold pV, so that it shows the number in force and not only its last digits.
! ------------------------------------------------------------------------------------
SpinRoom PROCEDURE(LONG pFeq, LONG pV)
top   LONG,AUTO
  code
  top = pFeq{PROP:RangeHigh}
  if pV <= top then return.
  pFeq{PROP:RangeHigh} = pV
  pFeq{PROP:Text} = '@n_9'

! ====================================================================================
! CaptureAlignDefaults - the engine's own alignment defaults, taken from the object before
! anything has had a chance to change them. Picking a style puts these back and then applies
! that style's SETTINGS, so a style is a whole answer rather than a layer over whatever was
! last typed into the Align dialog. The values are COPIED from the engine rather than
! written out again here, so there is only ever one list of them to keep right.
! ------------------------------------------------------------------------------------
CaptureAlignDefaults PROCEDURE()
  code
  df:cmtGap       = eng.cmtGap       ; df:alignLimit  = eng.alignLimit  ; df:alignSlack   = eng.alignSlack
  df:alignOutlier = eng.alignOutlier ; df:declOutlier = eng.declOutlier ; df:cmtWrap      = eng.cmtWrap
  df:cmtSplit     = eng.cmtSplit     ; df:cmtReach    = eng.cmtReach    ; df:cmtInner     = eng.cmtInner
  df:cmtRun       = eng.cmtRun       ; df:widthArg    = eng.widthArg    ; df:cmtFloor     = eng.cmtFloor
  df:cmtKeep      = eng.cmtKeep      ; df:contBracket = eng.contBracket ; df:cmtOpBar     = eng.cmtOpBar
  df:ignoreMarks  = eng.ignoreMarks
  df:cmtEndCount  = eng.cmtEndCount  ; df:cmtContNone = eng.cmtContNone ; df:cmtBarCmt    = eng.cmtBarCmt

! ====================================================================================
! AlignToScratch - the live engine's alignment settings, copied onto the workbench's scratch
! engine. Test runs the draft there, and its After pane must be laid out as the main preview
! is: under the style's SETTINGS line and whatever the Align dialog holds. A scratch engine
! left alone keeps the shipped defaults. The same eighteen fields CaptureAlignDefaults takes.
! ------------------------------------------------------------------------------------
AlignToScratch PROCEDURE()
  code
  wbEng.cmtGap       = eng.cmtGap       ; wbEng.alignLimit  = eng.alignLimit  ; wbEng.alignSlack   = eng.alignSlack
  wbEng.alignOutlier = eng.alignOutlier ; wbEng.declOutlier = eng.declOutlier ; wbEng.cmtWrap      = eng.cmtWrap
  wbEng.cmtSplit     = eng.cmtSplit     ; wbEng.cmtReach    = eng.cmtReach    ; wbEng.cmtInner     = eng.cmtInner
  wbEng.cmtRun       = eng.cmtRun       ; wbEng.widthArg    = eng.widthArg    ; wbEng.cmtFloor     = eng.cmtFloor
  wbEng.cmtKeep      = eng.cmtKeep      ; wbEng.contBracket = eng.contBracket ; wbEng.cmtOpBar     = eng.cmtOpBar
  wbEng.ignoreMarks  = eng.ignoreMarks
  wbEng.cmtEndCount  = eng.cmtEndCount  ; wbEng.cmtContNone = eng.cmtContNone ; wbEng.cmtBarCmt    = eng.cmtBarCmt

! ====================================================================================
! KeepStyleAlign - the alignment settings the style in force gives, kept in StyAl. Taken
! as ApplyStyleSettings finishes, and again when a profile is saved (the profile then gives
! exactly what is in force). AlignSwitches compares against it.
! ------------------------------------------------------------------------------------
KeepStyleAlign PROCEDURE()
  code
  sa:cmtGap       = eng.cmtGap       ; sa:alignLimit  = eng.alignLimit  ; sa:alignSlack   = eng.alignSlack
  sa:alignOutlier = eng.alignOutlier ; sa:declOutlier = eng.declOutlier ; sa:cmtWrap      = eng.cmtWrap
  sa:cmtSplit     = eng.cmtSplit     ; sa:cmtReach    = eng.cmtReach    ; sa:cmtInner     = eng.cmtInner
  sa:cmtRun       = eng.cmtRun       ; sa:widthArg    = eng.widthArg    ; sa:cmtFloor     = eng.cmtFloor
  sa:cmtKeep      = eng.cmtKeep      ; sa:contBracket = eng.contBracket ; sa:cmtOpBar     = eng.cmtOpBar
  sa:ignoreMarks  = eng.ignoreMarks
  sa:cmtEndCount  = eng.cmtEndCount  ; sa:cmtContNone = eng.cmtContNone ; sa:cmtBarCmt    = eng.cmtBarCmt

! ====================================================================================
! AlignSwitches - the command-line switches for every alignment setting in force that the
! style itself does not give (StyAl), so a batch line printed beside the preview lays the
! file out as the preview does. A switch beats the profile's value for its own key, and
! either comment width settles the cmtwrap/cmtsplit pair, so one of the two is enough.
! A WIDTH CANNOT BE PUT BACK TO "NOT GIVEN" on the command line. Such a value is not written as
! a switch the run would refuse; it goes to pNo, for the message. --cmtlimit=, --cmtslack= and both
! outlier switches do take 0. A gap of 0 never gets here: the Align box starts at 1, and a profile's
! cmtgap=0 is refused as --cmtgap=0 is.
! ------------------------------------------------------------------------------------
AlignSwitches PROCEDURE(StringTheory pOut, StringTheory pNo)
  code
  if eng.cmtGap <> sa:cmtGap then pOut.append(' --cmtgap=' & eng.cmtGap).
  if eng.alignLimit <> sa:alignLimit then pOut.append(' --cmtlimit=' & eng.alignLimit).
  if eng.alignSlack <> sa:alignSlack then pOut.append(' --cmtslack=' & eng.alignSlack).
  if eng.alignOutlier <> sa:alignOutlier then pOut.append(' --cmtoutlier=' & eng.alignOutlier).
  if eng.declOutlier <> sa:declOutlier then pOut.append(' --decloutlier=' & eng.declOutlier).
  if eng.cmtWrap <> sa:cmtWrap or eng.cmtSplit <> sa:cmtSplit
    if eng.cmtSplit then pOut.append(' --cmtsplit=' & eng.cmtSplit) else pOut.append(' --cmtwrap=' & eng.cmtWrap).
  end
  if eng.cmtReach <> sa:cmtReach then pOut.append(' --cmtreach=' & eng.cmtReach).
  if eng.cmtInner <> sa:cmtInner then pOut.append(' --cmtinner=' & eng.cmtInner).
  if eng.cmtRun <> sa:cmtRun then pOut.append(' --cmtrun=' & eng.cmtRun).
  if eng.widthArg <> sa:widthArg
    if eng.widthArg then pOut.append(' --width=' & choose(eng.widthArg < 0, 0, eng.widthArg)) else pNo.append(' width (not given)').
  end
  if eng.cmtFloor <> sa:cmtFloor then pOut.append(' --cmtfloor=' & choose(eng.cmtFloor = 0, 'near', choose(eng.cmtFloor = 1, 'commented', 'all'))).
  if eng.cmtKeep <> sa:cmtKeep then pOut.append(' --cmtkeep=' & choose(eng.cmtKeep = 0, 'off', 'aligned')).
  if eng.ignoreMarks and ~sa:ignoreMarks then pOut.append(' --ignoremarks').
  if eng.contBracket <> sa:contBracket then pOut.append(' --contindent=' & choose(eng.contBracket = 0, 'indent', 'bracket')).
  if eng.cmtOpBar <> sa:cmtOpBar then pOut.append(' --cmtop=' & choose(eng.cmtOpBar = 0, 'code', 'bar')).
  if eng.cmtEndCount <> sa:cmtEndCount then pOut.append(' --cmtend=' & choose(eng.cmtEndCount = 0, 'take', 'count')).
  if eng.cmtContNone <> sa:cmtContNone then pOut.append(' --cmtcont=' & choose(eng.cmtContNone = 0, 'indent', 'none')).
  if eng.cmtBarCmt <> sa:cmtBarCmt then pOut.append(' --cmtbar=' & choose(eng.cmtBarCmt = 0, 'bar', 'comment')).

! ====================================================================================
! ApplyStyleSettings - the ALIGNMENT half of the style in force. A profile carries its
! alignment settings on a SETTINGS line and the command-line program applies them before it
! transforms anything; this window has to do the same, or the After pane shows one file
! while the batch command printed beside it writes another - and a preview that matches a
! batch run is what this window is for.
!
! The defaults go back FIRST. Without that a style saying nothing about the comment gap
! would keep the gap the style before it asked for, and Save profile would then write that
! borrowed gap onto it as though the user had chosen it.
!
! A VALUE THE ENGINE REFUSES (cmtfloor=wide, width=30), or cmtwrap and cmtsplit given
! together, keeps its default here, and the box names it. A batch run under the same
! profile stops on it instead, so the box says that too - and that
! Save profile writes what is shown, which leaves the refused value out.
!
! What the style gives is kept (KeepStyleAlign) on both ways out, so the batch line shown
! after a Workbench save can name each Align setting changed since.
! ------------------------------------------------------------------------------------
ApplyStyleSettings PROCEDURE()
body  StringTheory
bad   StringTheory    ! the settings this style could not apply, one per line
keyS  STRING(40),AUTO
valS  STRING(64),AUTO
errS  STRING(200)
eqp   LONG,AUTO
i     LONG,AUTO
  code
  eng.cmtGap       = df:cmtGap       ; eng.alignLimit  = df:alignLimit  ; eng.alignSlack   = df:alignSlack
  eng.alignOutlier = df:alignOutlier ; eng.declOutlier = df:declOutlier ; eng.cmtWrap      = df:cmtWrap
  eng.cmtSplit     = df:cmtSplit     ; eng.cmtReach    = df:cmtReach    ; eng.cmtInner     = df:cmtInner
  eng.cmtRun       = df:cmtRun       ; eng.widthArg    = df:widthArg    ; eng.cmtFloor     = df:cmtFloor
  eng.cmtKeep      = df:cmtKeep      ; eng.contBracket = df:contBracket ; eng.cmtOpBar     = df:cmtOpBar
  eng.ignoreMarks  = df:ignoreMarks
  eng.cmtEndCount  = df:cmtEndCount  ; eng.cmtContNone = df:cmtContNone ; eng.cmtBarCmt    = df:cmtBarCmt
  body.setValue(rl.SettingsFor(rl.appliedStyle))
  if ~body._DataEnd then KeepStyleAlign() ; return.
  body.split(' ')
  loop i = 1 to body.records()
    body.setValueFromLine(i)
    if ~body._DataEnd then cycle.
    eqp = body.findByte(61)                                                              ! '='
    if eqp < 2 then cycle.
    ! A KEY WITH NOTHING AFTER ITS = . The value slice below would run backwards, which is
    ! illegal, and the setting WAS asked for - so say so rather than drop it in silence.
    if eqp >= body._DataEnd
      bad.append(choose(~bad._DataEnd, '', '|') & clip(body.getValue()) & ': no value given')
      cycle
    end
    keyS = body.valuePtr[1 : eqp - 1]
    valS = body.valuePtr[eqp + 1 : body._DataEnd]
    if ~eng.ApplyCmtSetting(keyS, valS, errS)
      bad.append(choose(~bad._DataEnd, '', '|') & clip(errS))
    end
  end
  ! BOTH COMMENT WIDTHS AT ONCE IS NOT A SETTING. The Align dialog refuses the pair and a
  ! batch run stops on it, so a profile that sets both has neither applied here.
  if eng.cmtWrap and eng.cmtSplit
    eng.cmtWrap  = df:cmtWrap
    eng.cmtSplit = df:cmtSplit
    bad.append(choose(~bad._DataEnd, '', '|') & 'cmtwrap and cmtsplit cannot both be set')
  end
  if bad._DataEnd
    message('Profile ' & clip(rl.appliedStyle) & ' - these alignment settings were not applied:||' & |
            bad.getValue() & '||Everything else in it is in force here. A batch run under this'    & |
            ' profile stops until each of them is corrected on its SETTINGS line, and'             & |
            ' Save... saves what is shown here, without them.', 'VitStyle', ICON:Exclamation)
  end
  KeepStyleAlign()

! ====================================================================================
! Read-modify-write the profile file: replace this profile's STYLE line if it
! exists, keep everything else, refresh the LASTUSED marker at the end.
! (Hand-written continuation lines inside profFn are not reassembled - the file
! is normally machine-written, one STYLE per line.) A line is tested as the profile
! loader reads it, a tab as a blank, so a hand-edited STYLE line with a tab after its
! keyword is still found and replaced, not kept beside the new one as a duplicate.
! The new text is loaded on the scratch rules before it is saved: the file may have been given an error by hand
! since it was read. A text that a batch run would refuse, or that does not give the profile back, is not saved.
! ------------------------------------------------------------------------------------
WriteProfileLine PROCEDURE(STRING pName, STRING pMembers, <STRING pSettings>)
i     LONG,AUTO
line  StringTheory
up    StringTheory
outSt StringTheory
have  StringTheory
nmU   STRING(vr:maxName),AUTO
wU    STRING(vr:maxName),AUTO ! LineName: the name a saved line starts with, folded
wP    LONG,AUTO
chk   StringTheory            ! the name the new text is tried under
why   StringTheory            ! what is wrong with it
e     LONG,AUTO
  code
  nmU = upper(pName)
  wU = nmU ; do FoldW ; nmU = wU                                                    ! optimised, optimized, optimise and optimize are one name
  ! A FILE THAT IS THERE BUT CANNOT BE READ MUST NOT BE OVERWRITTEN. What goes out below is
  ! what came in, plus this profile - so a read that failed leaves nothing to carry over, and
  ! the save would replace every profile already stored with just this one. Whether the file
  ! EXISTS and whether it could be READ are two different questions, and only the second one
  ! licenses a write. A file that is genuinely absent is the fresh-header case below, which is
  ! correct. A file held open by another program, or on a path that has gone away, is not.
  if exists(profFn.getValue())
    if ~have.LoadFile(profFn.getValue()) and                                        |
       (have.winErrorCode or ~FileNoBytes(profFn.getValue()))                       ! 0 bytes is empty, not unreadable
      message('Could not read ' & clip(profFn.getValue()) & '||' & have.LastError           & |
              '||Nothing has been saved. Saving now would replace the profiles already in ' & |
              'that file with just this one.', 'VitStyle', ICON:Exclamation)
      return 0
    end
    have.LineEndings(st:unix)
    ! The file ends in a line ending, and split() keeps the EMPTY piece that follows it -
    ! re-emitting that piece is what grew both of these files by a line on every save.
    if have._DataEnd
      if have.valuePtr[have._DataEnd] = '<10>' then have.setLength(have._DataEnd - 1).
    end
    have.split('<10>')
    loop i = 1 to have.records()
      line.setValue(have.getLine(i))
      up.setValue(line)
      up.replaceByte(9, 32)
      up.trim()
      up.upper()
      if up._DataEnd > 9 and up.valuePtr[1 : 9] = 'LASTUSED ' then cycle.           ! rewritten below
      if up._DataEnd > 9 and up.valuePtr[1 : 9] = 'SETTINGS '                       ! this profile's old SETTINGS line, replaced below
        up.removeFromPosition(1, 9)
        up.trim()
        do LineName
        if wU = nmU then cycle.
      end
      if up._DataEnd > 6 and up.valuePtr[1 : 6] = 'STYLE '
        up.removeFromPosition(1, 6)
        up.trim()
        ! this profile already saved? whole-word match (a saved MINE must not
        ! swallow MINE2): the name ends at a space or '='
        do LineName
        if wU = nmU then cycle.                                                     ! replaced below
      end
      outSt.append(line.getValue() & '<13,10>')
    end
  else
    outSt.append('! VitStyle.profiles.txt - saved profiles (STYLE and SETTINGS lines) + LASTUSED marker.<13,10>')
    outSt.append('! Written by VitStyle; safe to hand-edit. Names only, never line numbers.<13,10>')
  end
  outSt.append('STYLE ' & clip(pName) & ' = ' & clip(pMembers) & '<13,10>')
  if ~omitted(pSettings) and pSettings then outSt.append('SETTINGS ' & clip(pName) & ' ' & clip(pSettings) & '<13,10>'). ! layer 3: alignment settings
  outSt.append('LASTUSED ' & clip(pName) & '<13,10>')
  if ~line.LoadFile(rulesFn.getValue())                                             ! the new text cannot be tried without the rules
    message('Could not read the rule file ' & clip(rulesFn.getValue()) & '||' & line.LastError &           |
            '||Profile ' & clip(pName) & ' has not been saved, and your saved profiles are as they were.', |
            'VitStyle', ICON:Exclamation)
    return 0
  end
  chk.setValue(clip(profFn.getValue()) & '.chk')
  if ~outSt.SaveFile(chk.getValue())
    message('Could not save ' & clip(profFn.getValue()) & '||' & outSt.LastError, 'VitStyle', ICON:Exclamation)
    remove(chk.getValue())
    return 0
  end
  wbRl.LoadFile(rulesFn.getValue())
  e = records(wbRl.issues)
  wbRl.LoadStyleFile(chk.getValue())
  remove(chk.getValue())
  loop i = e + 1 to records(wbRl.issues)
    get(wbRl.issues, i)
    if wbRl.issues.sev = vr:sevError then why.setValue(wbRl.issues.msg,st:clip) ; break.
  end
  if ~why._DataEnd
    i = wbRl.FindStyle(pName)
    if i then get(wbRl.styles, i).
    if ~i or ~wbRl.styles.isProfile
      why.setValue('its last line ends in a bar, so the new profile would be read as part of that line')
    end
  end
  if why._DataEnd
    message(clip(profFn.getValue()) & ' has an error in it:||' & why.getValue()                         & |
            '||Profile ' & clip(pName) & ' has not been saved, and the file is as it was. Your choices' & |
            ' are still in the window: correct the file, then save again.', 'VitStyle', ICON:Exclamation)
    return 0
  end
  if not SaveReplacing(outSt, profFn.getValue())
    message('Could not save ' & clip(profFn.getValue()) & '||' & outSt.LastError, 'VitStyle', ICON:Exclamation)
    return 0                                                                        ! callers must not proceed as if saved
  end
  return 1

! the profile name up begins with, to the first space or '=', upper and folded
LineName ROUTINE
  wU = ''
  loop wP = 1 to up._DataEnd
    if up.valuePtr[wP] = ' ' or up.valuePtr[wP] = '=' then break.
  end
  if wP > 1 then wU = up.valuePtr[1 : wP - 1].
  do FoldW

! the four spellings of the shipped style read as one, as FindStyle reads them
FoldW ROUTINE
  case wU
  of 'OPTIMIZE' orof 'OPTIMIZED' orof 'OPTIMISE'
    wU = 'OPTIMISED'
  end

! ====================================================================================
ExeDir PROCEDURE()
p   StringTheory
i   LONG,AUTO
  code
  p.setValue(command('0'))
  loop i = p._DataEnd to 1 by -1
    if p.valuePtr[i] = '\' then return p.valuePtr[1 : i].
  end
  ! command('0') can come back as a BARE NAME - a launch that found the exe on the PATH
  ! rather than by path - and then there is no directory here to return. The empty string makes
  ! the three side files (profiles, user rules, UI prefs) CURRENT-DIRECTORY relative for that
  ! launch, so a VitStyle started from elsewhere writes a second set somewhere else and appears
  ! to have forgotten its profiles. That is the behaviour, said out loud rather than left to be
  ! inferred from an empty return; changing it needs the exe path from the OS, which is a
  ! Windows API call this file does not otherwise make.
  return '' ! = current directory

! ====================================================================================
! re-run the live preview on the current source buffer under the CURRENT resolved
! selection. TransformText is the SAME pipeline a batch run uses (honesty invariant),
! so the After pane is exactly what VitTransform would write under this selection.
! ------------------------------------------------------------------------------------
RefreshPreview PROCEDURE()
  code
  if ~engReady then return.
  if ~srcBuf._DataEnd
    free(PvBefQ) ; free(PvAftQ) ; free(ChgQ)
    ?BeforeList{PROP:Selected} = 0 ; ?AfterList{PROP:Selected} = 0
    progBef = 0 ; progAft = 0
    display(?BeforeList) ; display(?AfterList) ; display(?ChangeList)
    if sciLoad then SciShow().            ! an empty source just loaded: the editor takes it too, and
    SciMarks() ; BmMarks()                !   the marks of the text it held go
    AftFill(srcBuf)                       ! the view emptied too: srcBuf is empty here
    ?AfterHdr{PROP:Text} = 'After (live)'
    eng.xrefOut.free()                    ! the Names list and the Copies list of the text before go too
    if namesOn then BuildNames().
    free(CpQ) ; display(?CopiesList)
    display(?fidelity)                    ! the badge names the file just loaded
    return
  end
  logBuf.free()                           ! TransformText APPENDS to the log (like TransformFile) - reset per preview run
  ! the Names list reads the cross-reference of the file shown
  SciXref()
  eng.xrefOut.free()
  eng.TransformText(srcBuf, outBuf, logBuf)
  BuildPreviewLists(srcBuf, outBuf, logBuf)
  if namesOn then BuildNames().
  if copiesOn then BuildCopies().
  ! the header counts the rows of the Changes list, layout rows included (BuildPreviewLists)
  ?AfterHdr{PROP:Text} = 'After (live) - ' & records(ChgQ) & ' change(s)' & choose(~chgLint, '', ', ' & chgLint & ' to check')
  if layHid then ?AfterHdr{PROP:Text} = ?AfterHdr{PROP:Text} & ', ' & layHid & ' layout hidden'.
  display(?fidelity)                      ! fidelity variable was set by the caller (SetDemo/LoadSourceFile/PasteSnippet)

! ====================================================================================
! Split before/after into per-line queues; align the panes line-by-line (aln/bln);
! mark changed lines on BOTH panes by comparing each line with its ALIGNED counterpart.
! The change list is descriptive (rule + line + summary), from the rule log, plus a layout row
! for each changed line the log says nothing about.
! ------------------------------------------------------------------------------------
BuildPreviewLists PROCEDURE(StringTheory pSrc, StringTheory pOut, StringTheory pLog)
befS    StringTheory
aftS    StringTheory
line    StringTheory
! #Removed as not used: line2   StringTheory
i       LONG,AUTO
j       LONG,AUTO
mi      LONG,AUTO ! alignment: before index
mj      LONG,AUTO ! alignment: after index
mk      LONG,AUTO
found   LONG,AUTO
nB      LONG,AUTO
nA      LONG,AUTO
tot     LONG,AUTO ! anchor search: total distance di+dj
di      LONG,AUTO
dj      LONG,AUTO
adi     LONG,AUTO ! chosen anchor offsets
adj     LONG,AUTO
mk2     LONG,AUTO ! block map: candidate offset in the opposite block
pk      LONG,AUTO ! block map: previous pick (monotone floor)
pt      LONG,AUTO ! block map: proportional slot
b2      LONG,AUTO ! block map: best candidate so far
bl2     LONG,AUTO ! block map: best common-prefix length so far
bd      LONG,AUTO ! block map: best distance-to-slot so far
cp      LONG,AUTO ! block map: this candidate's common-prefix length
d2      LONG,AUTO ! block map: this candidate's distance to the slot
lp      LONG,AUTO ! block map: char loop
minL    LONG,AUTO ! block map: shorter of the two stripped lines
tot2    LONG,AUTO ! anchor search: adaptive range for this divergence
farOff  LONG,AUTO ! anchor search: 1 = full-range scan missed, stop paying for far scans until an anchor resets it
mapOk   LONG,AUTO ! engine map: 1 = aln/bln came from eng.tk.lineMap (walk skipped)
s2      LONG,AUTO ! engine map: source line for the After row in hand
lastA2  LONG,AUTO ! engine map: carry for combined-away source lines
ind     LONG,AUTO ! unit scan: leading-space count of the raw line
baseI   LONG,AUTO ! unit scan: block base indent (first non-blank line)
isCont  LONG,AUTO ! unit scan: 1 = this line continues the open unit
ub      LONG,AUTO ! unit map: current unit index while assigning
zeb     LONG,AUTO ! zebra: 0 = colour A block, 1 = colour B block
lastChg LONG,AUTO ! zebra: last changed row seen (contiguity test)
col     LONG,AUTO ! zebra: this After row's inherited colour
pcol    LONG,AUTO ! zebra: previous changed After row's colour (insert carry)
UBQ    QUEUE      ! unit starts, BEFORE side of the current block (0-based offsets)
ofs      LONG
       END
UAQ    QUEUE      ! unit starts, AFTER side
ofs      LONG
       END
  code
  free(PvBefQ) ; free(PvAftQ) ; free(ChgQ)
  chgLint = 0
  layHid = 0
  befS.setValue(pSrc) ; befS.LineEndings(st:unix) ; befS.split('<10>')
  aftS.setValue(pOut) ; aftS.LineEndings(st:unix) ; aftS.split('<10>')

  ! THE CHANGE LIST. The engine lists every change as it writes it to the log, and says itself
  ! which rows are changes, so nothing here reads the wording of a log line: a refusal, a note
  ! and a summary are never listed, and a change is listed however its row is spelt.
  if debugIt then pLog.SaveFile('logFile.txt').                      ! debug dump of the raw engine log - see debugIt
  loop i = 1 to records(eng.tk.logRows)
    get(eng.tk.logRows, i)
    clear(ChgQ)
    cq:ln   = eng.tk.logRows.ln
    cq:rule = eng.tk.logRows.rule
    cq:desc = eng.tk.logRows.txt
    if eng.tk.logRows.lint then cq:desc = 'To check - ' & eng.tk.logRows.txt ; chgLint += 1. ! a check's finding: a comment was added, no code changed
    add(ChgQ)
  end

  loop i = 1 to befS.records()
    clear(PvBefQ)
    bq:ln = i
    bq:txt = '  ' & befS.getLine(i)
    if len(clip(befS.getLine(i))) > size(bq:txt) - 2 then bq:txt[size(bq:txt) - 2 : size(bq:txt)] = '...'. ! cut for display: say so
    bq:txtFg = COLOR:None ; bq:txtBg = COLOR:None                    ! clear() leaves 0 = BLACK - the tuple must be
    bq:txtSFg = COLOR:None ; bq:txtSBg = COLOR:None                  !      explicitly no-override on every unchanged row
    add(PvBefQ)
  end
  loop i = 1 to aftS.records()
    clear(PvAftQ)
    aq:ln = i
    aq:txt = '  ' & aftS.getLine(i)
    if len(clip(aftS.getLine(i))) > size(aq:txt) - 2 then aq:txt[size(aq:txt) - 2 : size(aq:txt)] = '...'. ! cut for display: say so
    aq:txtFg = COLOR:None ; aq:txtBg = COLOR:None
    aq:txtSFg = COLOR:None ; aq:txtSBg = COLOR:None
    add(PvAftQ)
  end

  ! ---- offset-aware before<->after LINE ALIGNMENT (for the click-to-sync) ----
  ! Anchor-region walk: identical lines are anchors (the vast majority - most rules
  ! rewrite in place). At a divergence, find the NEAREST next anchor (smallest di+dj)
  ! over an ADAPTIVE range (up to the remaining lines, capped at 400 - a fixed small
  ! window broke expand-oneliners: 4 expansions in a row put the next anchor 18 away,
  ! and the whole region degraded to a 1:1 walk). Far anchors (di+dj > 12) must be
  ! SOLID (>= 4 stripped chars). Then map the two divergent blocks onto each other
  ! line-by-line:
  !  - EQUAL-size blocks pair k<->k positionally (in-place rewrites; content matching
  !    is deliberately NOT used here - a weak shared prefix like 'st.' must not lure a
  !    line off its slot when the rewrite renames the method).
  !  - UNEQUAL blocks: STRUCTURAL UNIT PAIRING first - group each side into indent-
  !    delimited units (base-indent line starts one; deeper lines, blanks and the
  !    closers end/else/'.' continue it); same unit count both sides -> unit k <-> k,
  !    no content matching at all (expand-oneliners is exactly this shape, and rules
  !    rewrite the conditions so content CANNOT be trusted there). Only when unit
  !    counts differ: each line snaps to the opposite line with the longest space-
  !    stripped case-folded common PREFIX (>= 4 chars); ties and no-signal fall to
  !    the nearest PROPORTIONAL slot; monotone via a previous-pick floor. So a
  !    combine's source lines all land on the combined line, a split's fragments all
  !    land on their one source line, and an adjacent rewrite in the same block (the
  !    st4-combine + st5-rewrite case) does not bleed into its neighbour.
  ! BOTH maps are built here from the same walk, so pane->pane sync agrees in both
  ! directions by construction. Stored in the trailing aln/bln fields (not displayed).
  ! Blocks are bounded by the 400 range cap; the scans are trivial at preview scale.
  nB = records(PvBefQ) ; nA = records(PvAftQ)

  ! ---- ENGINE LINE MAP first (the honesty invariant applied to alignment) ----
  ! TransformText maintained an exact output-line -> source-line map through every
  ! rewrite (VitTokenize.lineMap, folded at each renumber INSIDE the engine), so when
  ! its size matches the After pane we use it verbatim: bln straight from the map,
  ! aln = FIRST output line of each source line (so a split's source line lands on its
  ! opener), carry for combined-away/deleted lines (they land on the line their content
  ! merged into). The text-walk below survives only as the FALLBACK (empty map = engine
  ! ran unarmed; size mismatch = bug guard) - it should not run in normal preview use.
  mapOk = 0
  if nA > 0 and nB > 0 and records(eng.tk.lineMap) = nA
    j = 1                                                            ! monotone floor while filling bln
    loop i = 1 to nA
      get(eng.tk.lineMap, i)
      s2 = eng.tk.lineMap.srcLn
      if s2 < j then s2 = j.
      if s2 > nB then s2 = nB.
      j = s2
      get(PvAftQ, i) ; aq:bln = s2 ; put(PvAftQ)
    end
    j = 1 ; lastA2 = 1                                               ! invert: aln = first After row of each source line
    loop i = 1 to nB
      loop while j <= nA
        get(PvAftQ, j)
        if aq:bln >= i then break.
        j += 1
      end
      if j <= nA and aq:bln = i then lastA2 = j.                     ! else: combined/deleted source line - keep the carry
      get(PvBefQ, i) ; bq:aln = lastA2 ; put(PvBefQ)
    end
    mapOk = 1
  end

  if ~mapOk                                                          ! FALLBACK: the text walk (anchors + units + snap)
  mi = 1 ; mj = 1 ; farOff = 0
  loop while mi <= nB or mj <= nA
    if mi <= nB and mj <= nA and befS.getLine(mi) = aftS.getLine(mj) ! anchor
      get(PvBefQ, mi) ; bq:aln = mj ; put(PvBefQ)
      get(PvAftQ, mj) ; aq:bln = mi ; put(PvAftQ)
      mi += 1 ; mj += 1 ; farOff = 0
      cycle
    end
    if mi > nB                                                       ! only after-lines remain
      get(PvAftQ, mj) ; aq:bln = nB ; put(PvAftQ)
      mj += 1 ; cycle
    end
    if mj > nA                                                       ! only before-lines remain
      get(PvBefQ, mi) ; bq:aln = nA ; put(PvBefQ)
      mi += 1 ; cycle
    end
    found = 0 ; adi = 0 ; adj = 0                                    ! find the nearest next anchor (di,dj)
    tot2 = (nB - mi) + (nA - mj)                                     ! ADAPTIVE range - expand-oneliners pushes the true
    if tot2 > 400 then tot2 = 400.                                   ! anchor far past any small fixed window (the demo's
    if farOff and tot2 > 12 then tot2 = 12.                          ! 4 expansions + a choose rewrite = di+dj of 18)
    loop tot = 1 to tot2
      loop di = 0 to tot
        dj = tot - di
        if mi + di <= nB and mj + dj <= nA and befS.getLine(mi + di) = aftS.getLine(mj + dj)
          if tot > 12                                                ! far anchors must be SOLID - a blank or a lone
            line.setValue(befS.getLine(mi + di))                     ! 'end' far ahead would pair unrelated regions
            line.removeByte(32)
            if line._DataEnd < 4 then cycle.
          end
          adi = di ; adj = dj ; found = 1 ; break
        end
      end
      if found then break.
    end
    if found
      farOff = 0
    elsif tot2 = (nB - mi) + (nA - mj)                               ! scanned the WHOLE remainder: no anchor exists at all
      adi = nB - mi + 1 ; adj = nA - mj + 1                          ! -> ONE final block (short pasted snippets, fully-rewritten tails)
    else
      if tot2 > 12 then farOff = 1.                                  ! full-range miss: degrade to the near window until an anchor is seen again (perf guard for fully-rewritten regions)
      adi = 1 ; adj = 1                                              ! capped miss: 1:1 the pair
    end
    if adi = adj                                                     ! equal-size block: pair k<->k
      loop mk = 0 to adi - 1
        get(PvBefQ, mi + mk) ; bq:aln = mj + mk ; put(PvBefQ)
        get(PvAftQ, mj + mk) ; aq:bln = mi + mk ; put(PvAftQ)
      end
    else                                                             ! unequal block: try STRUCTURAL unit pairing first
      ! Group each side into indent-delimited UNITS: a line at the block's base indent
      ! starts a unit; deeper lines (bodies), blanks, and closers (end / else / a
      ! leading '.') continue it. An expanded one-liner is exactly one unit, so when
      ! both sides have the SAME unit count we pair unit k <-> unit k positionally -
      ! NO content matching, immune to condition rewrites (the 'if s = <39,39>' vs
      ! 'if s = <39>ab<39>' prefix trap that content snapping fell into).
      free(UBQ) ; baseI = -1                                         ! -- unit starts, before side --
      loop mk = 0 to adi - 1
        line.setValue(befS.getLine(mi + mk))
        ind = 0
        loop lp = 1 to line._DataEnd                                 ! leading-space count of the raw line
          if line.valuePtr[lp] <> ' ' then break.
          ind = lp
        end
        line.removeByte(32) ; line.lower()
        isCont = 0
        if ~line._DataEnd
          isCont = choose(records(UBQ) > 0)                          ! blank attaches to the open unit
        else
          if baseI < 0 then baseI = ind.
          if ind > baseI
            isCont = 1                                               ! deeper than the block base = a body line
          elsif line._DataEnd >= 3 and line.valuePtr[1 : line._DataEnd] = 'end' or line._DataEnd >= 4 and line.valuePtr[1 : line._DataEnd] = 'else' or line.valuePtr[1] = '.'
            isCont = 1                                               ! closers continue their unit
          elsif line._DataEnd > 3 and (line.valuePtr[1 : 4] = 'end!' or line.valuePtr[1 : 4] = 'end;')
            isCont = 1                                               ! 'end' + trailing comment/separator
          elsif line._DataEnd > 4 and line.valuePtr[1 : 5] = 'else!'
            isCont = 1
          end
        end
        if ~isCont or ~records(UBQ)
          UBQ.ofs = mk ; add(UBQ)
        end
      end
      free(UAQ) ; baseI = -1                                         ! -- unit starts, after side (same rule) --
      loop mk = 0 to adj - 1
        line.setValue(aftS.getLine(mj + mk))
        ind = 0
        loop lp = 1 to line._DataEnd
          if line.valuePtr[lp] <> ' ' then break.
          ind = lp
        end
        line.removeByte(32) ; line.lower()
        isCont = 0
        if ~line._DataEnd
          isCont = choose(records(UAQ) > 0)
        else
          if baseI < 0 then baseI = ind.
          if ind > baseI
            isCont = 1
          elsif line._DataEnd >= 3 and line.valuePtr[1 : line._DataEnd] = 'end' or line._DataEnd >= 4 and line.valuePtr[1 : line._DataEnd] = 'else' or line.valuePtr[1] = '.'
            isCont = 1
          elsif line._DataEnd > 3 and (line.valuePtr[1 : 4] = 'end!' or line.valuePtr[1 : 4] = 'end;')
            isCont = 1
          elsif line._DataEnd > 4 and line.valuePtr[1 : 5] = 'else!'
            isCont = 1
          end
        end
        if ~isCont or ~records(UAQ)
          UAQ.ofs = mk ; add(UAQ)
        end
      end
      if records(UBQ) and records(UBQ) = records(UAQ)                ! same unit count -> pair unit k<->k
        ub = 1
        loop mk = 0 to adi - 1                                       ! every before line -> FIRST line of its paired after unit
          loop while ub < records(UBQ)                               ! advance to the unit containing offset mk
            get(UBQ, ub + 1)
            if UBQ.ofs > mk then break.
            ub += 1
          end
          get(UAQ, ub)
          get(PvBefQ, mi + mk) ; bq:aln = mj + UAQ.ofs ; put(PvBefQ)
        end
        ub = 1
        loop mk = 0 to adj - 1                                       ! every after line -> FIRST line of its paired before unit
          loop while ub < records(UAQ)
            get(UAQ, ub + 1)
            if UAQ.ofs > mk then break.
            ub += 1
          end
          get(UBQ, ub)
          get(PvAftQ, mj + mk) ; aq:bln = mi + UBQ.ofs ; put(PvAftQ)
        end
        mi += adi ; mj += adj
        cycle                                                        ! block done - next region
      end
      ! unit counts differ -> fall back to prefix-snap with proportional tie-break
      pk = 0                                                         ! -- before block -> after block --
      loop mk = 0 to adi - 1
        line.setValue(befS.getLine(mi + mk))
        line.removeByte(32) ; line.lower()                           ! space-stripped, case-folded
        pt = int(mk * adj / adi)                                     ! a LONG assignment TRUNCATES toward zero, and so does
        if pt < pk then pt = pk.                                     ! int(); rounding UP would push a combine's 2nd source
        b2 = pk ; bl2 = -1 ; bd = 99999                              ! line past the combined line (adi > 0, divide is safe)
        loop mk2 = pk to adj - 1
          aftS.setValueFromLine(mj + mk2)
          aftS.removeByte(32) ; aftS.lower()
          minL = choose(line._DataEnd < aftS._DataEnd, line._DataEnd, aftS._DataEnd)
          cp = 0
          loop lp = 1 to minL                                        ! common-prefix length of the stripped lines
            if line.valuePtr[lp] <> aftS.valuePtr[lp] then break.
            cp = lp
          end
          if cp < 4 then cp = 0.                                     ! a prefix under 4 stripped chars ('if', 's=', 'st.') is
          d2 = abs(mk2 - pt)                                         ! NOISE - it must not beat the proportional slot
          if cp > bl2 or (cp = bl2 and d2 < bd)                      ! longest prefix wins; ties -> nearest the slot
            b2 = mk2 ; bl2 = cp ; bd = d2
          end
        end
        get(PvBefQ, mi + mk) ; bq:aln = mj + b2 ; put(PvBefQ)        ! adj = 0 (pure delete): scan is empty, b2 = 0 -> mj
        pk = b2
      end
      pk = 0                                                         ! -- after block -> before block (same rule) --
      loop mk = 0 to adj - 1
        line.setValue(aftS.getLine(mj + mk))
        line.removeByte(32) ; line.lower()
        pt = int(mk * adi / adj)                                     ! adj > 0 whenever this loop body runs
        if pt < pk then pt = pk.
        b2 = pk ; bl2 = -1 ; bd = 99999
        loop mk2 = pk to adi - 1
          befS.setValueFromLine(mi + mk2)
          befS.removeByte(32) ; befS.lower()
          minL = choose(line._DataEnd < befS._DataEnd, line._DataEnd, befS._DataEnd)
          cp = 0
          loop lp = 1 to minL
            if line.valuePtr[lp] <> befS.valuePtr[lp] then break.
            cp = lp
          end
          if cp < 4 then cp = 0.                                     ! same noise floor as the before->after pass
          d2 = abs(mk2 - pt)
          if cp > bl2 or (cp = bl2 and d2 < bd)
            b2 = mk2 ; bl2 = cp ; bd = d2
          end
        end
        get(PvAftQ, mj + mk) ; aq:bln = mi + b2 ; put(PvAftQ)        ! adi = 0 (pure insert): b2 = 0 -> mi = next anchor's line
        pk = b2
      end
    end
    mi += adi ; mj += adj
  end
  end                                                                ! if ~mapOk (fallback walk)

! mark changed lines on BOTH panes: a line is changed if it differs from its ALIGNED
! counterpart. Compare the pristine split lines (befS/aftS), not the queue txt - a
! queue row may already carry a '>' from an earlier iteration (order-dependent false
! positives). The second pass catches after-lines no before-line maps to (the extra
! fragments of a split).
  loop i = 1 to records(PvBefQ)
    get(PvBefQ, i)
    if bq:aln < 1 or bq:aln > nA then cycle.
    ! (a line that differs only by blanks on its end compares equal: the lengths too)
    if len(befS.getLine(i)) <> len(aftS.getLine(bq:aln)) or befS.getLine(i) <> aftS.getLine(bq:aln)
      bq:txt[1] = '>'
      put(PvBefQ)
      get(PvAftQ, bq:aln)
      if ~errorcode() and aq:bln = i                                 ! its own After row - not one a line that went was only carried to
        aq:txt[1] = '>'
        put(PvAftQ)
      end
    end
  end
  loop i = 1 to records(PvAftQ)
    get(PvAftQ, i)
    if aq:txt[1] = '>' or aq:bln < 1 or aq:bln > nB then cycle.
    if len(aftS.getLine(i)) <> len(befS.getLine(aq:bln)) or aftS.getLine(i) <> befS.getLine(aq:bln)
      aq:txt[1] = '>'
      put(PvAftQ)
    end
  end

  if hideLay then HideLayout(befS, aftS).

! ZEBRA colour pass: one colour per TRANSFORMATION -
! groups are keyed by the CORRESPONDENCE POINTER, not by contiguity. Before side:
! adjacent changed rows pointing at the SAME After line (bq:aln - a combine) share a
! colour; a different pointer alternates A/B. After side: each changed row INHERITS
! its source row's colour through the map (aq:bln) - a split (many rows, one bln)
! is one colour, and a changed lhs line and its rhs line(s) match by construction;
! carry/insert rows whose bln points at an UNCHANGED row group by that pointer too
! (same bln as the previous changed row = same colour, else alternate from it).
! Selected variants = DarkenColor of the fill (changed-under-cursor stays distinct).
  lastChg = -1                                                       ! the previous changed row's aln POINTER (not its row no)
  zeb = 1                                                            ! first pointer toggles to 0 = colour A
  loop i = 1 to records(PvBefQ)
    get(PvBefQ, i)
    if bq:txt[1] <> '>' then cycle.
    if bq:aln <> lastChg then zeb = 1 - zeb.                         ! same target line = same transformation = same colour
    lastChg = bq:aln
    bq:txtBg  = choose(zeb = 0, chgColor, chgColor2)
    bq:txtSBg = DarkenColor(bq:txtBg)
    put(PvBefQ)
  end
  pcol = 0
  lastChg = -1                                                       ! the previous changed After row's bln POINTER
  loop i = 1 to records(PvAftQ)
    get(PvAftQ, i)
    if aq:txt[1] <> '>' then cycle.
    col = 0
    if aq:bln >= 1 and aq:bln <= records(PvBefQ)
      get(PvBefQ, aq:bln)                                            ! separate queue buffer - aq: fields keep row i
      if bq:txt[1] = '>' then col = bq:txtBg.
    end
    if ~col                                                          ! carry/insert rows: group purely by the source pointer
      if aq:bln = lastChg and pcol
        col = pcol
      elsif pcol
        col = choose(pcol = chgColor, chgColor2, chgColor)
      else
        col = chgColor
      end
    end
    aq:txtBg  = col
    aq:txtSBg = DarkenColor(col)
    put(PvAftQ)
    pcol = col
    lastChg = aq:bln
  end

  if debugIt                                                         ! the two panes as CSV, for eyeballing the pairing
    dbg.SerializeQueue(PvBefQ)                                       ! see debugIt at the top of this file
    dbg.SaveFile('PvBefQ.csv')
    dbg.SerializeQueue(PvAftQ)
    dbg.SaveFile('PvAftQ.csv')
  end


! LAYOUT ROWS. Lining up comments, declaration types and CASE labels, wrapping and splitting
! comments, splitting a wide line and trimming trailing spaces each change lines and write
! nothing to the log, so the Changes list had no row for them while the header counted them.
! Each run of changed Before lines that no logged change falls inside gets one `layout` row
! per line. A whole run is left alone when ANY change in it is logged: a rule rewriting several
! lines logs only one of them, and its other lines must not be called layout.
  i = 1
  loop while i <= records(PvBefQ)
    get(PvBefQ, i)
    if bq:txt[1] <> '>' and ~bq:lay then i += 1 ; cycle.
    j = i                                                            ! the run of changed lines is i to j
    loop while j < records(PvBefQ)
      get(PvBefQ, j + 1)
      if bq:txt[1] <> '>' and ~bq:lay then break.
      j += 1
    end
    found = 0
    loop mk = 1 to records(ChgQ)
      get(ChgQ, mk)
      if cq:ln >= i and cq:ln <= j then found = 1 ; break.
    end
    if ~found
      loop mk = i to j
        get(PvBefQ, mk)
        if bq:lay then cycle.
        clear(ChgQ)
        cq:ln   = mk
        cq:rule = 0
        cq:desc = 'layout: ' & left(befS.getLine(mk))
        add(ChgQ)
      end
    end
    i = j + 1
  end

  ! Reindent lists each line it moved: a row of a line that is hidden goes too
  if layHid
    loop mk = records(ChgQ) to 1 by -1
      get(ChgQ, mk)
      if cq:rule or cq:desc[1 : 9] <> 'Reindent:' then cycle.
      if cq:ln < 1 or cq:ln > records(PvBefQ) then cycle.
      get(PvBefQ, cq:ln)
      if bq:lay then delete(ChgQ).
    end
  end

! No line-number remapping here: the engine emits every change-log line number in
! SOURCE coordinates (VitRewrite and the builtins log through tk.MapLine / LogLineOf
! against the live line map), so cq:ln arrived correct when the log was parsed above.

  SortChanges()                                                      ! honour the current sort mode
  if records(PvBefQ)                                                 ! give each pane a valid selection + baseline after a rebuild
    ?BeforeList{PROP:Selected} = 1 ; progBef = 1
  end
  if records(PvAftQ)
    ?AfterList{PROP:Selected} = 1 ; progAft = 1
  end
  display(?BeforeList) ; display(?AfterList) ; display(?ChangeList)
  AftFill(pOut)                                                      ! before SciDecls, whose caret sync puts the view on its line
  SciDecls()
  SciMarks()
  BmMarks()


! ====================================================================================
! HIDE LAYOUT CHANGES. Takes the mark off every changed line that says the same as before, only spaced or broken over
! lines another way. What a line says is compared, not what the log lists, so a real change is never hidden: a line
! with any other difference keeps its mark. pB and pA are the two texts by lines. bq:lay marks the Before lines hidden,
! and layHid counts them.
! ------------------------------------------------------------------------------------
HideLayout PROCEDURE(StringTheory pB, StringTheory pA)
nB    LONG,AUTO
nA    LONG,AUTO
i     LONG,AUTO
k     LONG,AUTO
b1    LONG,AUTO
b2    LONG,AUTO
a1    LONG,AUTO
a2    LONG,AUTO
top   LONG,AUTO
marks LONG,AUTO
moved BYTE,AUTO
  code
  nB = records(PvBefQ)
  nA = records(PvAftQ)
  ! ---- a line and the one After line that is the same line. A comment put in above it keeps its own mark, and the
  !      mark of the Before line, which stands for both
  loop i = 1 to nB
    get(PvBefQ, i)
    if bq:txt[1] <> '>' or bq:aln < 1 then cycle.
    loop k = bq:aln to nA
      get(PvAftQ, k)
      if aq:bln <> i then break.
      if aq:txt[1] <> '>' then cycle.
      if ~LaySame(pB, i, i, pA, k, k) then cycle.
      aq:txt[1] = ' '
      put(PvAftQ)
      layHid += 1
      if k = bq:aln
        bq:txt[1] = ' '
        bq:lay = 1
        put(PvBefQ)
      end
      break
    end
  end
  ! ---- then the lines that were broken or joined: each group of lines that go together, compared whole
  b1 = 1
  a1 = 1
  loop while b1 <= nB
    b2 = b1
    a2 = a1 - 1
    loop
      moved = 0
      loop while a2 < nA
        get(PvAftQ, a2 + 1)
        if aq:bln > b2 then break.
        a2 += 1
        moved = 1
      end
      loop while b2 < nB
        get(PvBefQ, b2 + 1)
        if bq:aln > a2 then break.
        b2 += 1
        moved = 1
      end
      if ~moved then break.
    end
    if b2 > b1 or a2 <> a1
      marks = 0
      loop i = b1 to b2
        get(PvBefQ, i)
        if bq:txt[1] = '>' then marks += 1.
      end
      top = marks
      loop k = a1 to a2
        get(PvAftQ, k)
        if aq:txt[1] = '>' then marks += 1.
      end
      if marks and LaySame(pB, b1, b2, pA, a1, a2)
        layHid += choose(~top, 1, top)
        loop i = b1 to b2
          get(PvBefQ, i)
          if bq:txt[1] <> '>' then cycle.
          bq:txt[1] = ' '
          bq:lay = 1
          put(PvBefQ)
        end
        loop k = a1 to a2
          get(PvAftQ, k)
          if aq:txt[1] <> '>' then cycle.
          aq:txt[1] = ' '
          put(PvAftQ)
        end
      end
    end
    b1 = b2 + 1
    a1 = a2 + 1
  end

! ------------------------------------------------------------------------------------
! 1 = lines pB1 to pB2 of pB and lines pA1 to pA2 of pA hold the same code and the same comments, layout apart
LaySame PROCEDURE(StringTheory pB, LONG pB1, LONG pB2, StringTheory pA, LONG pA1, LONG pA2)
cdB   StringTheory
cmB   StringTheory
cdA   StringTheory
cmA   StringTheory
  code
  LayFlat(pB, pB1, pB2, cdB, cmB)
  LayFlat(pA, pA1, pA2, cdA, cmA)
  if cdB._DataEnd <> cdA._DataEnd or cmB._DataEnd <> cmA._DataEnd then return 0.
  if cdB._DataEnd and ~cdB.equals(cdA, st:clip) then return 0.
  if cmB._DataEnd and ~cmB.equals(cmA, st:clip) then return 0.
  return 1

! ------------------------------------------------------------------------------------
! lines pFrom to pTo without their layout: the code into pCode, the text of the comments into pCmt. Blanks inside a
! literal are kept. Elsewhere they go, but for one between two words. A line carried on with a bar is one line. A line
! that begins in column 1 is not the same as one that does not: that is where a label stands.
LayFlat PROCEDURE(StringTheory pT, LONG pFrom, LONG pTo, StringTheory pCode, StringTheory pCmt)
ln    StringTheory
L     LONG,AUTO
xc    LONG,AUTO
c     STRING(1),AUTO
inQ   BYTE,AUTO
inC   BYTE,AUTO ! 1 = in the comment, or after the bar
gap   BYTE,AUTO
any   BYTE,AUTO ! 1 = the line has code
cont  BYTE      ! 1 = the line above ends with a bar
bar   BYTE,AUTO
  code
  loop L = pFrom to pTo
    ln.setValue(pT.getLine(L))
    inQ = 0
    inC = 0
    any = 0
    bar = 0
    gap = cont
    loop xc = 1 to ln._DataEnd
      c = ln.valuePtr[xc]
      if ~inQ and (c = ' ' or c = '<9>') then gap = 1 ; cycle.
      if inC
        if c <> '!' then pCmt.append(c).
        cycle
      end
      if ~inQ and (c = '!' or c = '|')
        inC = 1
        if c = '|' then bar = 1.
        cycle
      end
      if ~any
        any = 1
        if ~cont then pCode.append(choose(xc > 1, '<10,2>', '<10,1>')).
      end
      if gap and ~inQ and pCode._DataEnd
        if LayWord(pCode.valuePtr[pCode._DataEnd]) and LayWord(c) then pCode.append(' ').
      end
      gap = 0
      pCode.append(c)
      if c = '''' then inQ = 1 - inQ.
    end
    if any or bar then cont = bar.
  end

! a character of a name or a number
LayWord PROCEDURE(STRING pC)
  code
  case val(upper(pC))
  of 48 to 58 orof 65 to 90 orof 95 ! '0' to ':' orof 'A' to 'Z' orof '_'
    return 1
  end
  return 0

! ====================================================================================
! APPLY THIS CHANGE. With the editor up, the change picked in the Changes list is written into the editor's text,
! and nothing else, as one step that Ctrl+Z takes back. The preview then runs again, as after typing, and the change
! leaves the list because the text now has it. The Apply this button by the list, Alt+Y, or Ctrl and a double-click
! on the row.
! The list keeps no text of a change, so the change is made again, alone, on the workbench's scratch engine under
! the selection in force. Three runs over the editor's text:
!   1. nothing chosen at all (--only= of an id no rule has): what every run does whatever is chosen - spaces taken
!      off the end of a line, a long line split
!   2. the row's rule or built-in alone (--only=): the lines it changes beyond what run 1 does are its changes. The
!      row's change is the one of them on the row's line, in the row's words; its lines are the changed lines there,
!      from its own line down to the line before the next change listed, and the lines above it as well when it is
!      the first. Run 1 must leave those lines exactly as they are, or what it does would be written with the change.
!   3. the rule alone again, on the text with just those lines replaced: it must come to the same text as run 2, with
!      one change fewer. So nothing but the one change was taken, and all of it.
! Whenever one of these fails, a box says why and nothing is written.
! ------------------------------------------------------------------------------------
ChgApply PROCEDURE()
befS    StringTheory
aftS    StringTheory
aft0S   StringTheory
rep     StringTheory
cur     StringTheory
lg      StringTheory
res     StringTheory
resE    StringTheory
inp     StringTheory
why     STRING(300)
rowDesc STRING(255),AUTO
dsc     STRING(255),AUTO
nm      STRING(vr:maxName),AUTO
eol     CSTRING(3),AUTO
r       LONG,AUTO
ln      LONG,AUTO
rowRule LONG,AUTO
rid     LONG,AUTO
only    LONG,AUTO
mapIt   BYTE,AUTO
good    BYTE,AUTO
n       LONG,AUTO
i       LONG,AUTO
a       LONG,AUTO
b       LONG,AUTO
k       LONG,AUTO
m       LONG,AUTO
s       LONG,AUTO
prev    LONG,AUTO
hits    LONG,AUTO
hit1    BYTE,AUTO
nRows   LONG,AUTO
pcs     LONG,AUTO
ps      LONG,AUTO
pe      LONG,AUTO
top     LONG,AUTO
! one row per line of the editor's text. For the run in hand: how many lines of its result came from the line, and
! the first of them. Kept from run 1: the same two, and 1 when it gave the line back exactly. From run 2: 1 when it
! gave the line exactly as run 1 did - the rule did not touch it.
LnQ     QUEUE
nOut      LONG
fRow      LONG
n0        LONG
f0        LONG
same0     BYTE
kept      BYTE
        END
! one row per line of the result of the run in hand (with mapIt): the line of the editor's text it is counted for -
! the engine's line map, but a comment put in above a line counted for that line, not the one before it
RmQ     QUEUE
sl        LONG
        END
! #Removed as not used: cmtL    StringTheory
  code
  if ~sciOn or ~Sci.GetWindowHandle()
    if sciHas then message('Apply this change writes into the editor. Press Edit source first, then pick the change.', 'VitStyle', ICON:Asterisk).
    return
  end
  why = ''
  do ApTake
  setcursor()
  if why then message(clip(why), 'VitStyle - Apply this change', ICON:Asterisk).

! ---- the change found, made alone, checked and written; or why, and nothing written
ApTake routine
  if namesOn or copiesOn or fiaOn
    why = 'Apply this change takes a row of the Changes list, and another list is in its place. Bring the Changes ' & |
          'list back - the Changes button, or Esc in the list of lines found - then pick the change.'
    exit
  end
  if Sci.GetReadOnly()
    why = 'The editor is read-only: nothing can be written into it.'
    exit
  end
  ! typing the preview has not seen yet: the list is brought up to date first, and the row may now be another change
  SciTextOf(Sci, cur)
  if cur._DataEnd <> Sci.GetLength()
    why = 'The text holds a NUL byte - a character of value 0. Nothing can be applied until it is taken out.'
    exit
  end
  if cur._DataEnd <> srcBuf._DataEnd or (cur._DataEnd and ~cur.equals(srcBuf, st:clip))
    0{PROP:Timer} = 0
    SciTyped()
    why = 'The Changes list has just been brought up to date with what you typed. Pick the change again.'
    exit
  end
  r = choice(?ChangeList)
  if r < 1 or r > records(ChgQ)
    why = 'Pick a change in the Changes list first.'
    exit
  end
  get(ChgQ, r)
  if errorcode() then why = 'Pick a change in the Changes list first.' ; exit.
  ln = cq:ln
  rowRule = cq:rule
  rowDesc = cq:desc
  if ~rowRule and rowDesc[1 : 8] = 'layout: '
    why = 'This row is layout: lining up or tidying lines, which is done to many lines together. It cannot be applied on its own.'
    exit
  end
  befS.setValue(srcBuf)
  befS.LineEndings(st:unix)
  befS.split('<10>')
  n = befS.records()
  if ln < 1 or ln > n
    why = 'This change names no line of the text, so it cannot be applied on its own.'
    exit
  end
  if n <> Sci.GetLineCount()
    why = 'The lines of the editor and of the preview do not agree, so nothing was written.'
    exit
  end
  rid = rowRule
  if ~rid
    ! a built-in's row begins with its name, after 'To check - ' for a check's finding
    i = choose(rowDesc[1 : 11] = 'To check - ', 12, 1)
    k = befS.findByte(58, i,, rowDesc)                                                         ! <colon>
    if k <= i
      why = 'VitStyle cannot tell which built-in made this change, so it cannot be applied on its own.'
      exit
    end
    nm = rowDesc[i : k - 1]
    do ApBuiltin
    if why then exit.
  end
  setcursor(CURSOR:Wait)
  free(LnQ)
  loop i = 1 to n
    clear(LnQ)
    add(LnQ)
  end
  inp.setValue(srcBuf)
  mapIt = 1
  ! run 1: nothing chosen at all
  only = -1
  do ApRun
  if ~good
    why = 'VitStyle cannot tell which lines this change is on, so it cannot be applied on its own.'
    exit
  end
  aft0S.setValue(res)
  aft0S.LineEndings(st:unix)
  aft0S.split('<10>')
  loop i = 1 to n
    get(LnQ, i)
    LnQ.n0 = LnQ.nOut
    LnQ.f0 = LnQ.fRow
    LnQ.same0 = 0
    ! compared with the length too: '=' takes no notice of spaces at the end
    if LnQ.nOut = 1
      if len(aft0S.getLine(LnQ.fRow)) = len(befS.getLine(i)) and aft0S.getLine(LnQ.fRow) = befS.getLine(i) then LnQ.same0 = 1.
    end
    put(LnQ)
  end
  ! run 2: the rule or built-in alone
  only = rid
  do ApRun
  if ~good
    why = 'VitStyle cannot tell which lines this change is on, so it cannot be applied on its own.'
    exit
  end
  resE.setValue(res)
  nRows = records(wbEng.tk.logRows)
  loop i = 1 to n
    get(LnQ, i)
    LnQ.kept = 0
    if LnQ.nOut = 1 and LnQ.n0 = 1
      if len(aftS.getLine(LnQ.fRow)) = len(aft0S.getLine(LnQ.f0)) and aftS.getLine(LnQ.fRow) = aft0S.getLine(LnQ.f0) then LnQ.kept = 1.
    end
    put(LnQ)
  end
  ! the row's change among the run's: on the row's line, by its rule, in the row's words - and the only one there
  hits = 0
  hit1 = 0
  loop i = 1 to records(wbEng.tk.logRows)
    get(wbEng.tk.logRows, i)
    if wbEng.tk.logRows.ln <> ln then cycle.
    hits += 1
    dsc = wbEng.tk.logRows.txt
    if wbEng.tk.logRows.lint then dsc = 'To check - ' & wbEng.tk.logRows.txt.
    if wbEng.tk.logRows.rule = rowRule and dsc = rowDesc then hit1 = 1.
  end
  if ~hit1
    why = 'On its own, this change is not made here, or not in these words: other changes come first on these lines. Apply those first.'
    exit
  end
  if hits > 1
    why = 'This line takes more than one change of the same kind, so this one cannot be applied on its own.'
    exit
  end
  ! the lines the rule changed at the row's line - or just above it, where it put a line in above the row's line
  a = 0
  get(LnQ, ln)
  if ~LnQ.kept
    a = ln
  elsif ln > 1
    get(LnQ, ln - 1)
    if ~LnQ.kept then a = ln - 1.
  end
  if ~a
    why = 'On its own, this change is not made at this line: it needs another change first. Apply that one first.'
    exit
  end
  b = a
  loop while a > 1
    get(LnQ, a - 1)
    if LnQ.kept then break.
    a -= 1
  end
  loop while b < n
    get(LnQ, b + 1)
    if LnQ.kept then break.
    b += 1
  end
  if b < ln then b = ln.
  ! a change listed on those lines above the row's line has the lines down to the row's line; one listed below it
  ! has its own line and those after it
  loop i = 1 to records(wbEng.tk.logRows)
    get(wbEng.tk.logRows, i)
    s = wbEng.tk.logRows.ln
    if s > ln and s <= b then b = s - 1.
    if s < ln and s >= a then a = ln.
  end
  ! run 1 must have left those lines as they are
  loop i = a to b
    get(LnQ, i)
    if ~LnQ.same0
      why = 'These lines are also tidied by every run - spaces taken off the end of a line, or a long line split - ' & |
            'and that cannot be told apart from this change. It cannot be applied on its own.'
      exit
    end
  end
  ! run 2's lines that came from lines a to b, k to m; none when the change takes the lines out
  k = 0
  m = 0
  loop i = 1 to records(RmQ)
    get(RmQ, i)
    if RmQ.sl < a or RmQ.sl > b then cycle.
    if ~k then k = i.
    m = i
  end
  case Sci.GetEOLMode()
  of SC_EOL_LF
    eol = '<10>'
  of SC_EOL_CR
    eol = '<13>'
  else
    eol = '<13,10>'
  end
  rep.free()
  if k
    loop i = k to m
      if i > k then rep.append(eol).
      rep.append(aftS.getLine(i))
    end
  end
  ! run 3: the text with lines a to b replaced, which the rule alone must take on to run 2's text, one change fewer
  inp.free()
  pcs = 0
  loop i = 1 to a - 1
    if pcs then inp.append('<13,10>').
    inp.append(befS.getLine(i))
    pcs += 1
  end
  if k
    loop i = k to m
      if pcs then inp.append('<13,10>').
      inp.append(aftS.getLine(i))
      pcs += 1
    end
  end
  loop i = b + 1 to n
    if pcs then inp.append('<13,10>').
    inp.append(befS.getLine(i))
    pcs += 1
  end
  mapIt = 0
  do ApRun
  if records(wbEng.tk.logRows) <> nRows - 1 or res._DataEnd <> resE._DataEnd or (res._DataEnd and ~res.equals(resE, st:clip))
    why = 'This change cannot be taken apart from the changes next to it, so it cannot be applied on its own.'
    exit
  end
  ! from the start of line a to the end of line b, whose own line end stays; lines taken out take one line end with them
  ps = Sci.PositionFromLine(a - 1)
  pe = Sci.GetLineEndPosition(b - 1)
  if ~k
    if b < n
      pe = Sci.PositionFromLine(b)
    elsif a > 1
      ps = Sci.GetLineEndPosition(a - 2)
    end
  end
  top = Sci.GetFirstVisibleLine()
  Sci.BeginUndoAction()
  Sci.SetTargetStart(ps)
  Sci.SetTargetEnd(pe)
  SciPutTarget(rep)
  Sci.EndUndoAction()
  Sci.GotoLine(a - 1)
  Sci.SetFirstVisibleLine(top)
  setcursor()
  ! the preview runs again at once, as after typing; the same row number is picked, so the next press takes the next change
  0{PROP:Timer} = 0
  SciTyped()
  if r > records(ChgQ) then r = records(ChgQ).
  if r then ?ChangeList{PROP:Selected} = r.

! ---- the one BUILTIN line of that name in the selection, by its id; none, or more than one, cannot be told
ApBuiltin routine
  hits = 0
  loop i = 1 to records(rl.rules)
    get(rl.rules, i)
    if rl.rules.kind <> vr:kindBuiltin then cycle.
    if upper(rl.rules.builtinName) <> upper(nm) then cycle.
    if rl.rules.groupId
      get(rl.groups, rl.rules.groupId)
      if errorcode() then cycle.
      if ~rl.groups.selected then cycle.
    elsif rl.ungroupedOff
      cycle
    end
    hits += 1
    rid = rl.rules.ruleId
  end
  if hits <> 1
    why = 'VitStyle cannot tell which built-in made this change, so it cannot be applied on its own.'
  end

! ---- one run over inp with only rule `only` (-1: none at all). The onlyId goes back to 0 at once: the workbench's
!      Test runs on the same engine and must run every rule. With mapIt, the result by lines in aftS, and for each
!      line of the editor's text in LnQ, how many result lines came from it and the first of them - or good 0 when
!      the engine's line map cannot say
ApRun routine
  wbEng.Init(rl)
  wbEng.progressFn = ''
  AlignToScratch()
  wbEng.previewFile = eng.previewFile
  wbEng.xref = 0
  wbEng.onlyId = only
  lg.free()
  wbEng.TransformText(inp, res, lg)
  wbEng.onlyId = 0
  wbEng.previewFile = ''
  if ~mapIt then exit.
  aftS.setValue(res)
  aftS.LineEndings(st:unix)
  aftS.split('<10>')
  loop i = 1 to n
    get(LnQ, i)
    LnQ.nOut = 0
    LnQ.fRow = 0
    put(LnQ)
  end
  good = choose(records(wbEng.tk.lineMap) = aftS.records())
  if ~good then exit.
  ! the line map: for each result line, the line it came from. A line put in above a line is in the map as the line
  ! before's; one that holds only a comment, and is not the first line its source line gives, is counted for the
  ! line the result goes on to below it - so a check's comment goes with its own statement. Up from the end: the
  ! line below is counted already, the line above not yet
  free(RmQ)
  loop i = 1 to aftS.records()
    get(wbEng.tk.lineMap, i)
    RmQ.sl = wbEng.tk.lineMap.srcLn
    add(RmQ)
  end
  loop i = aftS.records() - 1 to 2 by -1
    get(RmQ, i - 1)
    prev = RmQ.sl
    get(RmQ, i + 1)
    s = RmQ.sl
    get(RmQ, i)
    if RmQ.sl <> prev or s <= RmQ.sl then cycle.
    aftS.setValueFromLine(i)
    aftS.Trim(' <9>')
    if ~aftS._DataEnd or aftS.valuePtr[1] <> '!' then cycle.
    RmQ.sl = s
    put(RmQ)
  end
  ! never going back
  prev = 1
  loop i = 1 to aftS.records()
    get(RmQ, i)
    s = RmQ.sl
    if s < prev or s > n then good = 0 ; exit.
    prev = s
    get(LnQ, s)
    LnQ.nOut += 1
    if LnQ.nOut = 1 then LnQ.fRow = i.
    put(LnQ)
  end

! ------------------------------------------------------------------------------------
! the Apply this button shows while the editor is up and the Changes list - not the Names list, the Copies list or
! the lines found - is in its place.
! Asked after every event; the row is laid out again only when the answer changes.
ChgApplyShow PROCEDURE()
upNow   BYTE,STATIC
  code
  if sciOn and ~namesOn and ~copiesOn and ~fiaOn
    if upNow then return.
    upNow = 1
    unhide(?ChgApplyBtn)
  else
    if ~upNow then return.
    upNow = 0
    hide(?ChgApplyBtn)
  end
  ResizeControls()

! ------------------------------------------------------------------------------------
! the Apply this button at the left end of the Changes list's row of buttons, and while it shows, the prompt moved
! along to make room for it - cut to 'Changes:' when its long form would run into the buttons on the right. Called at
! the end of ResizeControls, which has just placed the rest of the row.
ChgApplyPlace PROCEDURE()
cx   LONG,AUTO
  code
  ?ChgApplyBtn{PROP:Width} = choose(shortCap = 1, 30, 46)
  ?ChgApplyBtn{PROP:Text} = choose(shortCap = 1, 'Appl&y', 'Appl&y this')
  cx = ?ChangeList{PROP:Xpos}
  ?ChgApplyBtn{PROP:Xpos} = cx
  ?ChgApplyBtn{PROP:Ypos} = ?ChangeList{PROP:Ypos} - 17
  if ~sciOn or namesOn or copiesOn or fiaOn then return.
  cx += ?ChgApplyBtn{PROP:Width} + 4
  ?ChangesHdr{PROP:Xpos} = cx
  if ?NamesBtn{PROP:Xpos} - 4 - cx < 100 then ?ChangesHdr{PROP:Text} = 'Changes:'.

! ====================================================================================
! sort the change list by rule# (default) or line#, and label the toggle button.
! ------------------------------------------------------------------------------------
SortChanges PROCEDURE()
  code
  ! shortCap is ResizeControls' answer to how much room this row has. Reading it here is what
  ! stops the long caption reappearing on a narrow window the next time the sort is toggled -
  ! two places write this one caption, so both have to ask the same question.
  if sortMode = 1
    sort(ChgQ, +cq:ln, +cq:rule)
    ?SortBtn{PROP:Text} = choose(shortCap = 1, 'line#', 'Sort: line#')
  else
    sort(ChgQ, +cq:rule, +cq:ln)
    ?SortBtn{PROP:Text} = choose(shortCap = 1, 'rule#', 'Sort: rule#')
  end
  display(?ChangeList)

! ====================================================================================
! Reflow to the CURRENT window size - on open, and on every resize, maximise and restore.
!
! *** IT IS `IMM` ON THE WINDOW THAT MAKES A RESIZE ARRIVE HERE, not RESIZE. *** RESIZE lets
! the user drag the frame; IMM is what makes the program hear about it (LRM p418: IMM "specifies
! immediate event generation whenever the user moves or resizes the window", and lists
! EVENT:Sized among what it then generates). Without it this ran ONCE, at open, and the window
! kept that layout no matter what the user did to it - a maximised window laid out for its
! startup size, with dead grey down the right and along the bottom.
!
! Both columns grow. The left keeps its WIDTH - it is a column of controls - but its height
! follows the window; the two preview LISTs split the right column; the change list spans the
! bottom. All in dialog units via PROP:Width/Height/Xpos/Ypos.
! ------------------------------------------------------------------------------------
ResizeControls PROCEDURE()
winW    LONG,AUTO
winH    LONG,AUTO
rX      LONG,AUTO
rW      LONG,AUTO
topY    LONG(34)
chH     LONG(78)
chY     LONG,AUTO
listH   LONG,AUTO
halfW   LONG,AUTO
lcExtra LONG,AUTO ! height the left column gained
lcY     LONG,AUTO ! running Y down that column
bw1     LONG,AUTO ! button widths, scaled
bw2     LONG,AUTO
bw3     LONG,AUTO
bw4     LONG,AUTO
bw0     LONG,AUTO ! the Names button
grpH    LONG,AUTO
effH    LONG,AUTO
fH      LONG,AUTO ! the find row: its height,
fY      LONG,AUTO !   the top of the row being placed
eW      LONG,AUTO !   and the width of its two boxes
fW      LONG,AUTO !   the width the row has
  code
  winW = 0{PROP:Width}
  winH = 0{PROP:Height}
  if winW < 300 or winH < 200 then return.    ! too small to reflow sensibly
  rX = 262
  if sciWide = 2 then rX = 6.
  rW = winW - rX - 6
  if rW < 120 then return.
  chY   = winH - chH - 6
  ! THE GAP MUST CLEAR THE BUTTON ROW THAT SITS IN IT. The button/prompt row lives between the
  ! preview panes and the change list, and the buttons are 12 units tall - so a gap of 8, which
  ! is what this was, put them 4 units INSIDE the bottom of the panes. The design-time AT() did
  ! not show it: there the panes end at 284 and the buttons start at 288. This formula makes the
  ! panes 8 units taller than the designer does, and the window opens MAXIMIZED, so the reflow
  ! always runs and the overlap was always there. 20 = 3 above the buttons + 12 for them + 5 below.
  listH = chY - 20 - topY
  if listH < 40 then listH = 40.
  halfW = (rW - 6) / 2
  if sciWide then halfW = rW.
  ! before pane
  ?BeforeList{PROP:Xpos} = rX ; ?BeforeList{PROP:Ypos} = topY
  ?BeforeList{PROP:Width} = halfW ; ?BeforeList{PROP:Height} = listH
  ?BeforeSci{PROP:Xpos} = rX ; ?BeforeSci{PROP:Ypos} = topY ; ?BeforeSci{PROP:Width} = halfW ; ?BeforeSci{PROP:Height} = listH
  do FindRow
  ?BeforeList{PROPLIST:Width, 2} = halfW - 48 ! the text column inside the pane: 36 for Line, 12 for the
                                              !   vertical scroll bar - so its own scroll bar shows whole
  ! after pane
  ?AfterList{PROP:Xpos} = rX + halfW + 6 ; ?AfterList{PROP:Ypos} = topY
  ?AfterList{PROP:Width} = halfW ; ?AfterList{PROP:Height} = listH
  ?AfterSci{PROP:Xpos} = rX + halfW + 6 ; ?AfterSci{PROP:Ypos} = topY ; ?AfterSci{PROP:Width} = halfW ; ?AfterSci{PROP:Height} = listH
  ! the find row runs under both panes
  if fndUp and halfW < 142 then ?AfterList{PROP:Height} = listH - fH ; ?AfterSci{PROP:Height} = listH - fH.
  ?AfterList{PROPLIST:Width, 2} = halfW - 48
  ?AfterHdr{PROP:Xpos} = rX + halfW + 6
  ! change list
  ?ChangesHdr{PROP:Ypos} = chY - 15
  ?ChangesHdr{PROP:Xpos} = rX
  ! THESE OFFSETS ARE THE BUTTON WIDTHS IN THE WINDOW STRUCTURE, ACCUMULATED FROM THE RIGHT.
  ! Widths are set ONCE, in the structure - the resize moves Xpos only - so the two have to be
  ! changed together or the row overlaps as soon as the window is sized. Right-anchored with
  ! 4-unit gaps: Next 44, Prev 44, Sort 66, Chg colour 72, Names 44, ending flush with the change list.
  ! THE BUTTON ROW NARROWS IN TWO STEPS AS THE WINDOW DOES, rather than running into the prompt
  ! on its left. Squeezing the widths alone does not work - the captions clip, which is what
  ! this row was reported for in the first place - so the SHORT step changes the captions too.
  ! The prompt gives way FIRST, being the widest thing on the row and the least useful.
  !     rW >= 389   full prompt,    full buttons     72 + 66 + 44 + 44 + 44 = 270, gaps 16
  !     rW >= 322   'Changes:',     full buttons
  !     below       'Changes:',     short buttons    40 + 36 + 22 + 22 + 30 = 150, gaps 16
  ! PROP:MinWidth 440 keeps rW at 166 or more, which the short row fits inside.
  ! Xpos is DERIVED from the widths, right to left, so there is nothing to keep in step by hand.
  if rW >= 322                                ! the Names button takes 44 more
    ?ChangesHdr{PROP:Text} = choose(rW >= 389, 'Changes (click a row to jump both panes):', 'Changes:')
    bw1 = 72 ; bw2 = 66 ; bw3 = 44 ; bw4 = 44
    shortCap = 0
    ?ChgColorBtn{PROP:Text} = 'Chg colour...'
    ?PrevChg{PROP:Text}     = '&<< Prev'
    ?NextChg{PROP:Text}     = '&Next >'
  else
    ?ChangesHdr{PROP:Text} = 'Changes:'
    bw1 = 40 ; bw2 = 36 ; bw3 = 22 ; bw4 = 22
    shortCap = 1
    ?ChgColorBtn{PROP:Text} = 'Colour'
    ?PrevChg{PROP:Text}     = '&<<'
    ?NextChg{PROP:Text}     = '&>'
  end
  ! ?SortBtn's caption belongs to sortMode, so pick the form matching BOTH it and the tier.
  ! SortChanges writes this same caption when you toggle the sort, and reads shortCap for the
  ! same reason - without that the long text reappears on a narrow window at the next sort.
  if sortMode = 1
    ?SortBtn{PROP:Text} = choose(shortCap = 1, 'line#', 'Sort: line#')
  else
    ?SortBtn{PROP:Text} = choose(shortCap = 1, 'rule#', 'Sort: rule#')
  end
  ?NextChg{PROP:Ypos}     = chY - 17 ; ?NextChg{PROP:Width}     = bw4
  ?NextChg{PROP:Xpos}     = rX + rW - bw4
  ?PrevChg{PROP:Ypos}     = chY - 17 ; ?PrevChg{PROP:Width}     = bw3
  ?PrevChg{PROP:Xpos}     = rX + rW - bw4 - 4 - bw3
  ?SortBtn{PROP:Ypos}     = chY - 17 ; ?SortBtn{PROP:Width}     = bw2
  ?SortBtn{PROP:Xpos}     = rX + rW - bw4 - 4 - bw3 - 4 - bw2
  ?ChgColorBtn{PROP:Ypos} = chY - 17 ; ?ChgColorBtn{PROP:Width} = bw1
  ?ChgColorBtn{PROP:Xpos} = rX + rW - bw4 - 4 - bw3 - 4 - bw2 - 4 - bw1
  ?ChangeList{PROP:Xpos} = rX ; ?ChangeList{PROP:Ypos} = chY
  ?ChangeList{PROP:Width} = rW ; ?ChangeList{PROP:Height} = chH
  bw0 = choose(shortCap = 1, 30, 44)          ! the Names button, leftmost, and in Names mode the search box in the prompt's place
  ?NamesBtn{PROP:Ypos} = chY - 17 ; ?NamesBtn{PROP:Width} = bw0
  ?NamesBtn{PROP:Xpos} = rX + rW - bw4 - 4 - bw3 - 4 - bw2 - 4 - bw1 - 4 - bw0
  ?NamesBtn{PROP:Text} = choose(namesOn = 1 or copiesOn = 1, choose(shortCap = 1, 'C&hg', 'C&hanges'), choose(shortCap = 1, 'N&m', 'Na&mes'))
  ?nmFind{PROP:Ypos} = chY - 17 ; ?nmFind{PROP:Xpos} = rX
  ?nmFind{PROP:Width} = rW - bw4 - 4 - bw3 - 4 - bw2 - 4 - bw1 - 4 - bw0 - 4
  ?NamesList{PROP:Xpos} = rX ; ?NamesList{PROP:Ypos} = chY
  ?NamesList{PROP:Width} = rW ; ?NamesList{PROP:Height} = chH
  do CopiesRow

  ! ---- THE LEFT COLUMN GROWS AS WELL ----------------------------------------------------
  ! Left entirely alone, a maximised window puts the group list, the doc box and the selection
  ! table all in the top 384 units with dead grey under them. Its WIDTH is still fixed - that
  ! is deliberate, it is a column of controls - but its height should follow the window like
  ! everything else.
  !
  ! The extra height is SPLIT between the group list and the effective-selection table, the
  ! two that can run long; the doc box keeps its 66. At the design height this computes the
  ! designed layout exactly, so nothing moves until the window does.
  lcExtra = (winH - 156) - 228
  if lcExtra < 0 then lcExtra = 0.
  grpH = 150 + lcExtra / 2
  effH = 78 + lcExtra - lcExtra / 2
  ?GrpList{PROP:Height} = grpH
  lcY = 36 + grpH + 4
  ?ToggleBtn{PROP:Ypos} = lcY ; ?SettingsBtn{PROP:Ypos} = lcY ; ?SaveBtn{PROP:Ypos} = lcY
  ?WbBtn{PROP:Ypos}     = lcY ; ?CloseBtn{PROP:Ypos} = lcY
  lcY += 20
  ?PROMPT3{PROP:Ypos} = lcY
  ?hideLay{PROP:Ypos} = lcY - 2
  lcY += 10
  ?docTxt{PROP:Ypos} = lcY
  lcY += 66 + 4
  ?PROMPT4{PROP:Ypos} = lcY
  lcY += 10
  ?EffList{PROP:Ypos} = lcY ; ?EffList{PROP:Height} = effH
  ! the Apply this button, and the prompt beside it, once the rest of the Changes row is placed
  ChgApplyPlace()

! ---- the find row under the editor
FindRow routine
  ! the find row: its rows come off the foot of the editor, whatever its width
  if fndUp
    fH = choose(fndUp = 2, 58, 43)
    ! as wide as the editor - or, where that is too narrow for the row, as wide as both panes:
    ! the After pane then ends above the row as the editor does
    fW = halfW
    if fW < 142 then fW = rW.
    ! what the prompt (30) and the buttons (86) leave of that
    eW = fW - 116
    if eW < 24 then eW = 24.
    ?BeforeSci{PROP:Height} = listH - fH
    fY = topY + listH - fH + 2
    ?fndPrompt{PROP:Xpos} = rX ; ?fndPrompt{PROP:Ypos} = fY + 2
    ?fndTxt{PROP:Xpos} = rX + 30 ; ?fndTxt{PROP:Ypos} = fY ; ?fndTxt{PROP:Width} = eW
    ?fndPrevBtn{PROP:Xpos} = rX + 32 + eW ; ?fndPrevBtn{PROP:Ypos} = fY
    ?fndNextBtn{PROP:Xpos} = rX + 72 + eW ; ?fndNextBtn{PROP:Ypos} = fY
    ?fndCloseBtn{PROP:Xpos} = rX + 102 + eW ; ?fndCloseBtn{PROP:Ypos} = fY
    ! the Replace row, when it shows, is the second
    if fndUp = 2 then fY += 15.
    ?fndRepPrompt{PROP:Xpos} = rX ; ?fndRepPrompt{PROP:Ypos} = fY + 2
    ?fndRep{PROP:Xpos} = rX + 30 ; ?fndRep{PROP:Ypos} = fY ; ?fndRep{PROP:Width} = eW
    ?fndRepBtn{PROP:Xpos} = rX + 32 + eW ; ?fndRepBtn{PROP:Ypos} = fY
    ?fndAllBtn{PROP:Xpos} = rX + 72 + eW ; ?fndAllBtn{PROP:Ypos} = fY
    ! the ticks
    fY += 15
    ?fndCase{PROP:Xpos} = rX ; ?fndCase{PROP:Ypos} = fY
    ?fndWord{PROP:Xpos} = rX + 52 ; ?fndWord{PROP:Ypos} = fY
    ?fndRx{PROP:Xpos} = rX + 106 ; ?fndRx{PROP:Ypos} = fY
    ! what the search said: a line of its own, the width of the pane
    fY += 12
    ?fndMsg{PROP:Xpos} = rX ; ?fndMsg{PROP:Ypos} = fY
    ?fndMsg{PROP:Width} = fW
  end


! ---- the Copies list, in the Changes list's place
CopiesRow routine
  ! the Copies list in the same place, its words where the search box is
  ?cpHdr{PROP:Ypos} = chY - 15 ; ?cpHdr{PROP:Xpos} = rX
  ?cpHdr{PROP:Width} = rW - bw4 - 4 - bw3 - 4 - bw2 - 4 - bw1 - 4 - bw0 - 4
  ?CopiesList{PROP:Xpos} = rX ; ?CopiesList{PROP:Ypos} = chY
  ?CopiesList{PROP:Width} = rW ; ?CopiesList{PROP:Height} = chH
! ====================================================================================
LoadSourceFile PROCEDURE(<string pFn>)
fn   CSTRING(261)
nm   CSTRING(56),AUTO
n    LONG,AUTO
st   StringTheory
  code
  if omitted(pFn) or ~pFn
    if ~FILEDIALOG('Open a Clarion source for preview', fn,                        |
         'Clarion source|*.clw;*.inc|All files|*.*', FILE:KeepDir + FILE:LongName)
      if sciOn and Sci.GetWindowHandle() then SciWinFocus(Sci.GetWindowHandle()) else select(?BeforeList). ! cancelled: the keyboard back to the source
      return
    end
  else
    fn = pFn
  end
  ! A TEMPLATE EXPORT IS NOT PREVIEWED. A batch run reads a .txa with the export's own handling -
  ! the procedure it belongs to, its embeds, what may be removed there - and the preview runs plain
  ! Clarion source, so its After pane would not be what a batch run writes for that file.
  if upper(st.ExtensionOnly(clip(fn))) = 'TXA'
    message('A template export (.txa) is not previewed here.'                                 & |
            '||The preview runs plain Clarion source, and a batch run reads a .txa with'      & |
            ' the export''s own handling, so the After pane would not show what VitTransform' & |
            ' writes for it.||See the result with a batch run:|VitTransform <<rules> ' & clip(fn) & ' out', 'VitStyle', ICON:Exclamation)
    if sciOn and Sci.GetWindowHandle() then SciWinFocus(Sci.GetWindowHandle()) else select(?BeforeList).
    return
  end

  if ~st.LoadFile(fn) and (st.winErrorCode or ~FileNoBytes(fn))                    ! false and no Windows error: a file of 0 bytes, opened empty - or one not there, or too big
    message('Could not open ' & clip(fn) & '||' & st.LastError, 'VitStyle', ICON:Exclamation)
    if sciOn and Sci.GetWindowHandle() then SciWinFocus(Sci.GetWindowHandle()) else select(?BeforeList).
    return
  end
  FiaHide()
  ! a new source: the Copies list goes, as the lines found do
  if copiesOn then copiesOn = 0 ; NamesMode().
  sciDisk.setValue(st)
  srcBuf._StealValue(st)
  sciLoad = 1 ; sciFile = fn ; sciBak = 0 ; sciTyped = 0
  ! THE BADGE KEEPS THE END OF A LONG PATH, behind three dots: the file name is the part
  ! that says what is being previewed. 55 characters of it at most, as the buffer allows.
  n = len(clip(fn))
  if n > 55
    nm = '...' & fn[n - 51 : n]
  else
    nm = clip(fn)
  end
  SciPlain()
  eng.previewFile = fn                                                             ! a MEMBER file's program module is beside it
  fidelity = 'file: ' & nm & '  (in-file types only)'                              ! the preview runs without include expansion
  RefreshPreview()

! ====================================================================================
! paste a snippet as the preview source. A bare snippet has no declarations, so the
! rule file's ASSUME lines (st* -> StringTheory, ...) supply receiver types - the badge
! says so. Local window so the paste box is self-contained.
! ------------------------------------------------------------------------------------
PasteSnippet PROCEDURE()
pasteVar CSTRING(16384),AUTO
okHit    BYTE,AUTO
PasteW WINDOW('Paste a snippet'),AT(,,300,220),CENTER,MODAL,SYSTEM,GRAY,RESIZE,FONT('Segoe UI',9)
    PROMPT('Paste Clarion code; the preview runs it under the current selection.'),AT(6,4,288,10)
    TEXT,AT(6,18,288,170),USE(pasteVar),VSCROLL,HSCROLL,ALRT(CtrlA)
    BUTTON('&Preview'),AT(192,194,50,14),USE(?PvOk),DEFAULT
    BUTTON('&Cancel'),AT(246,194,48,14),USE(?PvCancel)
  END
  code
  pasteVar = ''
  okHit = 0
  open(PasteW)
  accept
    case accepted()
    of ?PvOk
      if len(pasteVar) >= size(pasteVar) - 2                                           ! full: what was pasted may have been longer
        if message('The box is full. It holds ' & size(pasteVar) - 1 & ' characters, and anything pasted after those was left out,' & |
                   ' so the end of your code may be missing.||For a longer piece, save it in a file and use Open file...',            |
                   'VitStyle', ICON:Exclamation, '&Back|&Preview it as it is', 1) <> 2
          cycle
        end
      end
      okHit = 1 ; break
    of ?PvCancel
      break
    end
    if event() = EVENT:AlertKey and keycode() = CtrlA then TextAll(?pasteVar).
    if event() = EVENT:CloseWindow then break.
  end
  close(PasteW)
  if ~okHit or ~pasteVar then return.
  FiaHide()
  ! a new source: the Copies list goes, as the lines found do
  if copiesOn then copiesOn = 0 ; NamesMode().
  srcBuf.setValue(pasteVar)
  sciLoad = 1 ; sciFile = '' ; sciBak = 0 ; sciTyped = 0
  eng.previewFile = ''
  fidelity = 'snippet  (undeclared receivers typed by ASSUME)'
  SciPlain()
  RefreshPreview()

! ====================================================================================
SetDemo PROCEDURE()
  code
  FiaHide()
  ! a new source: the Copies list goes, as the lines found do
  if copiesOn then copiesOn = 0 ; NamesMode().
  sciLoad = 1 ; sciFile = '' ; sciBak = 0 ; sciTyped = 0
  eng.previewFile = ''
  srcBuf.setValue('Demo PROCEDURE()<13,10>'         & |
    'st   StringTheory<13,10>'                      & |
    's    STRING(20)<13,10>'                        & |
    'n    LONG<13,10>'                              & |
    '  CODE<13,10>'                                 & |
    '  if s = '''' then n = 1.<13,10>'              & |
    '  if n <<> 0 then s = ''x''.<13,10>'           & |
    '  if clip(s) = ''ab'' then n = 2.<13,10>'      & |
    '  s = choose(n = 1, true, false)<13,10>'       & |
    '  if st.getValue() = ''y'' then n = 3.<13,10>' & |
    '  return<13,10>')
  fidelity = 'built-in demo  (in-file types)'
  SciPlain()

! ====================================================================================
! Change-list click: cq:ln is a SOURCE line. Select it in the Before pane, then use the
! alignment map to scroll the After pane to its corresponding (offset-aware) line.
! ------------------------------------------------------------------------------------
NamesMode PROCEDURE()
  code
  if copiesOn ! the Copies list, Ctrl+K's
    hide(?ChangeList) ; hide(?ChgColorBtn) ; hide(?SortBtn) ; hide(?PrevChg) ; hide(?NextChg) ; hide(?ChangesHdr)
    hide(?NamesList) ; hide(?nmFind)
    unhide(?CopiesList) ; unhide(?cpHdr)
  elsif namesOn
    hide(?CopiesList) ; hide(?cpHdr)
    hide(?ChangeList) ; hide(?ChgColorBtn) ; hide(?SortBtn) ; hide(?PrevChg) ; hide(?NextChg) ; hide(?ChangesHdr)
    unhide(?NamesList) ; unhide(?nmFind)
    select(?nmFind)
  else
    hide(?CopiesList) ; hide(?cpHdr)
    hide(?NamesList) ; hide(?nmFind)
    unhide(?ChangeList) ; unhide(?ChgColorBtn) ; unhide(?SortBtn) ; unhide(?PrevChg) ; unhide(?NextChg) ; unhide(?ChangesHdr)
  end
  ?NamesBtn{PROP:Text} = choose(namesOn = 1 or copiesOn = 1, choose(shortCap = 1, 'C&hg', 'C&hanges'), choose(shortCap = 1, 'N&m', 'Na&mes'))

! ====================================================================================
! The Names list, from the cross-reference of the file shown (eng.xrefOut): each name with where it is
! declared, and the rows of its uses under it. With a search, only the names that hold it - in any case.
BuildNames PROCEDURE()
s     StringTheory
! #Removed as not used: ln    StringTheory
fd    StringTheory
i     LONG,AUTO
j     LONG,AUTO
p     LONG,AUTO
keep  BYTE
sp    LONG,AUTO
  code
  free(NmQ)
  fd.setValue(upper(clip(nmFind)))
  s.setValue(eng.xrefOut)
  s.split('<13,10>')
  loop i = 1 to s.records()
    s.setValueFromLine(i)
    if ~s._DataEnd then cycle.
    if s.valuePtr[1] = '=' or s.valuePtr[1] = '-' then cycle. ! the section's own lines
    clear(NmQ)
    if s.valuePtr[1] <> ' '                                   ! a name, and where it is declared
      sp = s.findByte(32)                                     ! <space>
      if ~sp then sp = s._DataEnd + 1.                        ! the whole name, up to it
      keep = choose(~fd._DataEnd or instring(fd.getValue(), upper(s.sub(1, sp - 1)), 1, 1) > 0)
      if ~keep then cycle.
      p = 0
      loop j = 1 to s._DataEnd
        if s.valuePtr[j] = ':' then p = j.
      end
      if ~s.findChars('declared  (preview):') then p = 0.     ! in another file: no line here
      if p then nq:ln = s.slice(p + 1).
    else                                                      ! a row of its uses: the first line on it
      if ~keep then cycle.
      p = 0
      sp = 0                                                  ! the number, a comma inside it passed over: 1,234
      loop j = 22 to s._DataEnd
        case val(s.valuePtr[j])
        of 48 to 57
          p = j
          sp = sp * 10 + val(s.valuePtr[j]) - 48
        of 44                                                 ! <comma>
          if ~p then cycle.
        else
          if p then break.
        end
      end
      if p then nq:ln = sp.
    end
    nq:txt = s.getValue()
    j = instring('declared  (preview):', nq:txt, 1, 1)        ! the file shown has no other name
    if j then nq:txt = sub(nq:txt, 1, j - 1) & 'declared, line ' & sub(nq:txt, j + 20, size(nq:txt)).
    add(NmQ)
  end
  display(?NamesList)

! ====================================================================================
GotoChange PROCEDURE()
r  LONG,AUTO
  code
  r = choice(?ChangeList)
  if ~r then return.
  get(ChgQ, r)
  if errorcode() or ~cq:ln then return.
  JumpToLine(cq:ln)

! ====================================================================================
! The highlighted row of the Names list: both panes go to its line. A name another file declares has no line
! here: a double-click (pOpen) opens that file in the viewer, selecting the row does nothing.
GotoName PROCEDURE(BYTE pOpen)
r  LONG,AUTO
  code
  r = choice(?NamesList)
  if ~r then return.
  get(NmQ, r)
  if errorcode() then return.
  if ~nq:ln
    if pOpen then NameOther().
    return
  end
  JumpToLine(nq:ln)

! ====================================================================================
! Ctrl+K in the editor: the Copies list in the Changes list's place - every other place in the text where the
! statements of the lines selected appear again, in whatever layout. With no selection, the caret's line. A
! selection that ends at the start of a line does not take that line. Esc in the editor, or the Changes
! button, brings the Changes list back.
SciCopies PROCEDURE()
a  LONG,AUTO
b  LONG,AUTO
  code
  if ~sciOn or ~Sci.GetWindowHandle() then return.
  a = Sci.GetSelectionStart()
  b = Sci.GetSelectionEnd()
  cpFrom = Sci.LineFromPosition(a) + 1
  cpTo = Sci.LineFromPosition(b) + 1
  if b > a and cpTo > cpFrom and b = Sci.PositionFromLine(cpTo - 1) then cpTo -= 1.
  0{PROP:Timer} = 0
  SciTyped()   ! text just typed reaches the preview first
  copiesOn = 1
  namesOn = 0
  FiaHide()    ! the lines found away first: one list in that place at a time
  NamesMode()
  BuildCopies()

! ====================================================================================
! The Copies list: the places eng.CopiesOf finds in the text shown for the lines cpFrom to cpTo, each as its
! lines and the procedure it is in. Each preview keeps the statements of the text (eng.copiesText).
BuildCopies PROCEDURE()
k  LONG,AUTO
n  LONG,AUTO
  code
  free(CpQ)
  cpHdr = 'Copies of lines ' & cpFrom & '-' & cpTo
  n = eng.CopiesOf(1, cpFrom, cpTo, CpHitQ)
  clear(CpQ)
  if n < 0
    cpq:txt = 'Lines ' & cpFrom & '-' & cpTo & ' hold no whole statement.'
    add(CpQ)
  elsif ~n
    cpq:txt = 'No other place holds these statements.'
    add(CpQ)
  end
  loop k = 1 to records(CpHitQ)
    get(CpHitQ, k)
    cpq:ln = CpHitQ.fromLn
    cpq:txt = 'line ' & CpHitQ.fromLn & '-' & CpHitQ.toLn & choose(~CpHitQ.procNm, '', ' (' & clip(CpHitQ.procNm) & ')')
    add(CpQ)
  end
  display(?CopiesList)
  display(?cpHdr)

! ====================================================================================
! The highlighted row of the Copies list: both panes go to its first line.
GotoCopy PROCEDURE()
r  LONG,AUTO
  code
  r = choice(?CopiesList)
  if ~r then return.
  get(CpQ, r)
  if errorcode() or ~cpq:ln then return.
  JumpToLine(cpq:ln)

! ====================================================================================
! Both panes go to source line pLn: the Before pane to it, the After pane to the line aligned with it.
JumpToLine PROCEDURE(LONG pLn)
a  LONG,AUTO
  code
  if sciOn then SciJump(pLn) ; return.
  a = 0
  if pLn <= records(PvBefQ)
    progBef = pLn              ! programmatic selects - record baselines so the echoes are recognised
    select(?BeforeList, pLn)   ! line number = row index (1 row per source line)
    get(PvBefQ, pLn)
    if ~errorcode() then a = bq:aln.
  end
  if ~a then a = pLn.          ! fall back to same number if unmapped
  if a <= records(PvAftQ)
    progAft = a
    select(?AfterList, a)
  end

! ====================================================================================
! Click a line in one pane -> scroll the other pane to its aligned line (offset-aware
! via aln/bln). progBef/progAft hold the row we last set each pane to; a NewSelection
! whose row equals that baseline is our own echo (or a no-op) and is NOT re-synced, so
! the panes never ping-pong - and it is robust even when select() posts no echo.
! ------------------------------------------------------------------------------------
SyncPanes PROCEDURE(BYTE pWhich)
r  LONG,AUTO
  code

  if pWhich = 1             ! before -> after
    r = choice(?BeforeList)
    if r
      get(PvBefQ, r)
      if ~errorcode() and bq:aln and bq:aln <= records(PvAftQ)
        progAft = bq:aln    ! record what we set After to, so its echo is recognised
        ?AfterList{prop:selected} = bq:aln
        AftShow(bq:aln)     ! and the After view, when it shows
      end
    end
  else                      ! after -> before
    r = choice(?AfterList)
    if r
      get(PvAftQ, r)
      if ~errorcode() and aq:bln and aq:bln <= records(PvBefQ)
        progBef = aq:bln
        ?BeforeList{prop:selected} = aq:bln
        SciGoto(aq:bln)
      end
    end
  end

! ====================================================================================
! the rule workbench - one rule per visit.
! Everything runs on the SCRATCH wbRl/wbEng - the live rl/eng change only via
! WbSave's full reload. Lint = the save gate = lint of the PROSPECTIVE file (disk +
! draft composed exactly as save would write it), so what you lint IS what you save.
! ------------------------------------------------------------------------------------
Workbench PROCEDURE()
r      LONG,AUTO
saved  BYTE
  code
  WbBuildRuleList()
  if ~wbGrp then wbGrp = 'my-rules'.      ! default target group; sticky across visits
  wbEditId  = 0
  wbPickTxt = '(new rule)'
  wbLintTxt = ''
  free(WbBefQ) ; free(WbAftQ) ; free(WbChgQ)
  open(WbW)
  accept
    case accepted()
    of ?WbLintBtn
      WbLint(1)
    of ?WbTestBtn
      WbTest()
    of ?WbSaveBtn
      if WbSave() then saved = 1 ; break. ! stays open on a failed gate / declined confirm
    of ?WbCancelBtn
      break
    end
    case event()
    of EVENT:NewSelection
      if field() = ?wbPickTxt
        WbLoadPick()                      ! DROP NewSelection - load the picked rule
      elsif field() = ?WbChgList          ! fire row -> jump both mini panes
        r = choice(?WbChgList)
        if r
          get(WbChgQ, r)
          if ~errorcode()
            if wc:ln and wc:ln <= records(WbBefQ) then select(?WbBefList, wc:ln).
            if wc:aln and wc:aln <= records(WbAftQ) then select(?WbAftList, wc:aln).
          end
        end
      end
    of EVENT:AlertKey
      if keycode() = CtrlA and (field() = ?draftVar or field() = ?wbLintTxt) then TextAll(field()).
    of EVENT:CloseWindow
      break
    end
  end
  close(WbW)
  if saved then WbAfterSave().            ! refresh the MAIN window only after the modal child is gone (field equates resolve per current window)

! ====================================================================================
! existing user rules -> the droplist. Filter: real rules only (no builtins, no
! REVERSE copies), ruleId in the user band [userBase, userBase + revBase).
! ------------------------------------------------------------------------------------
WbBuildRuleList PROCEDURE()
i  LONG,AUTO
g  LONG,AUTO
  code
  free(WbrQ)
  clear(WbrQ)
  wr:shown = '(new rule)'
  wr:id    = 0
  add(WbrQ)
  loop i = 1 to records(rl.rules)
    get(rl.rules, i)
    if rl.rules.kind <> vr:kindRule or                                              |
       rl.rules.revOf               or                                              |
       rl.rules.ruleId < vr:userBase or rl.rules.ruleId >= vr:revBase + vr:userBase
      cycle
    end
    clear(WbrQ)
    wr:id = rl.rules.ruleId
    g = rl.rules.groupId
    if g
      get(rl.groups, g)
      if ~errorcode() then wr:grpNm = rl.groups.name.
    end
    if not (rl.rules.srcText &= NULL)
      wr:shown = 'U' & (rl.rules.ruleId - vr:userBase) & '  ' & clip(sub(rl.rules.srcText, 1, 40)) & '   [' & clip(wr:grpNm) & ']'
    else
      wr:shown = 'U' & (rl.rules.ruleId - vr:userBase) & '  [' & clip(wr:grpNm) & ']'
    end
    add(WbrQ)
  end

! ====================================================================================
! droplist pick. (new rule) keeps the current text (copy-as-new comes free);
! an existing rule loads its CLEANED logical text (comments/continuations folded -
! the v01 edit granularity) + its group, and save REPLACES it in place - or, when
! the Group was changed, moves it into that group.
! ------------------------------------------------------------------------------------
WbLoadPick PROCEDURE()
r  LONG,AUTO
i  LONG,AUTO
  code
  r = choice(?wbPickTxt)
  if ~r then return.
  get(WbrQ, r)
  if errorcode() then return.
  if ~wr:id
    wbEditId = 0
    wbEditSrc.free()
    display()
    return
  end
  loop i = 1 to records(rl.rules)
    get(rl.rules, i)
    if rl.rules.ruleId = wr:id and rl.rules.kind = vr:kindRule and ~rl.rules.revOf
      wbEditId = wr:id
      wbGrp    = wr:grpNm
      wbEditGrp = wr:grpNm
      wbEditSrc.free()
      if not (rl.rules.srcText &= NULL) then wbEditSrc.setValue(rl.rules.srcText).
      if not (rl.rules.srcText &= NULL)
        if len(clip(rl.rules.srcText)) > size(draftVar) - 1
          ! the editor buffer is finite and the assignment below TRUNCATES
          ! silently - and Save then writes the truncation BACK over the whole rule.
          ! A truncation at a clean token boundary even lints clean, so part of the
          ! user's rule is destroyed with no complaint. Refuse to load it instead.
          message('This rule is ' & len(clip(rl.rules.srcText)) & ' characters - longer than the'  & |
                  ' workbench editor holds (' & size(draftVar) - 1 & '). Edit it in the rule file' & |
                  ' directly: loading it here would truncate it, and Save would write the'         & |
                  ' truncation back.', 'VitStyle', ICON:Exclamation)
          wbEditId = 0
          wbEditGrp = ''
          wbEditSrc.free()
          draftVar = ''
          loop i = 1 to records(WbrQ)                                ! the drop list says "(new rule)" again, as the state is
            get(WbrQ, i)
            if ~errorcode() and ~wr:id then ?wbPickTxt{PROP:Selected} = i ; break.
          end
          break
        end
        draftVar = clip(rl.rules.srcText)
      else
        draftVar = ''
      end
      break
    end
  end
  display()

! ====================================================================================
! build the PROSPECTIVE VitStyle.rules.txt text: the disk file with the draft
! REPLACED in place (editing - the old rule's whole logical span incl | continuation
! lines is consumed) or APPENDED inside its GROUP block (before the block's end),
! creating the block (and the file header) when absent. An edited rule whose Group was
! changed is not replaced: its old span is dropped and the draft is appended in the
! new group's block. pDraftLn returns the 1-based
! OUTPUT line of the draft's first content line - the rule's ruleId in the prospective
! file is vr:userBase + pDraftLn (the fires filter and the U-number shown in the panel).
! Every line it tests is read as the rule loader reads it, a tab as a blank: a GROUP line
! with a tab after the keyword has to be found, or a second block of that name is written
! and the file is then refused for it. The lines are written back as they were.
! ------------------------------------------------------------------------------------
WbComposeUser PROCEDURE(StringTheory pOut, *LONG pDraftLn)
have    StringTheory
line    StringTheory
up      StringTheory
draft   StringTheory
dl      StringTheory            ! EmitDraft scratch (routines share procedure scope)
i       LONG,AUTO
pos     LONG,AUTO
dx      LONG,AUTO               ! EmitDraft scratch
dp      LONG,AUTO               ! EmitDraft scratch
outLn   LONG
tgtLn   LONG
spanEnd LONG                    ! no AUTO: may be read before it is set
grpLn   LONG
endLn   LONG,AUTO
endEg   BYTE,AUTO               ! the block is closed by its own ENDGROUP, not by the next GROUP or STYLE
grpU    STRING(vr:maxName),AUTO
lineOk  BYTE                    ! WbLineOk's answer: the disk line in hand still reads as the rule being edited
  code
  pOut.free()
  pDraftLn = 0
  draft.setValue(draftVar)
  draft.replace('<13,10>', '<10>')                         ! the TEXT control stores CRLF between lines
  draft.split('<10>')
  if exists(userFn.getValue()) and have.LoadFile(userFn.getValue())
    have.LineEndings(st:unix)
    ! The file ends in a line ending, and split() keeps the EMPTY piece that follows it -
    ! re-emitting that piece is what grew both of these files by a line on every save.
    if have._DataEnd
      if have.valuePtr[have._DataEnd] = '<10>' then have.setLength(have._DataEnd - 1).
    end
    have.split('<10>')
  end

  if wbEditId                                              ! ---- replace-in-place path ----
    tgtLn = wbEditId - vr:userBase
    if tgtLn < 1 or tgtLn > have.records() then tgtLn = 0. ! disk changed underneath - fall through to append
  end
  if tgtLn
    ! THE LINE IS CHECKED, NOT ONLY ITS NUMBER. The rule's id is the line it had when the file
    ! was loaded, and the file is "safe to hand-edit" - two comment lines added above the rule
    ! in an editor move every rule down, and the number alone would cut a different rule out
    ! and leave the edited one standing. The disk line has to read as the loaded rule; when
    ! it does not, the rule is looked for by its text, and found once it is replaced where it
    ! now is. Found twice or not at all, the draft is appended, which the file can survive.
    line.setValue(have.getLine(tgtLn))
    do WbLineOk
    if ~lineOk
      tgtLn = 0
      loop i = 1 to have.records()
        line.setValue(have.getLine(i))
        do WbLineOk
        if lineOk
          if tgtLn then tgtLn = 0 ; break.
          tgtLn = i
        end
      end
    end
  end
  if tgtLn
    spanEnd = tgtLn                                        ! whole logical span: follow | continuations
    loop while spanEnd < have.records()
      line.setValue(have.getLine(spanEnd))
      line.replaceByte(9, 32)
      pos = rl.PosOutsideQuotes(line, '!')
      if pos then line.setLength(pos - 1).
      line.trim()
      if line._DataEnd and line.valuePtr[line._DataEnd] = '|'
        spanEnd += 1
      else
        break
      end
    end
    ! A GROUP CHANGED BEFORE SAVE MOVES THE RULE: its old lines go, and the draft takes the
    ! append path into the group now named - the group Test switches on and the batch line
    ! names. Written over its old lines, it would stay in the group it was in.
    if upper(wbGrp) <> upper(wbEditGrp)
      loop i = spanEnd to tgtLn by -1
        have.deleteLine(i)
      end
      tgtLn = 0
    end
  end
  if tgtLn
    loop i = 1 to have.records()
      if i = tgtLn then do EmitDraft.
      if i >= tgtLn and i <= spanEnd then cycle.           ! the old spelling goes
      outLn += 1
      pOut.append(have.getLine(i) & '<13,10>')
    end
    return
  end

  ! ---- append path: find the target GROUP block ----
  grpU = upper(wbGrp)
  loop i = 1 to have.records()
    line.setValue(have.getLine(i))
    line.replaceByte(9, 32)
    pos = rl.PosOutsideQuotes(line, '!')
    if pos then line.setLength(pos - 1).
    line.trim()
    up.setValue(line)
    up.upper()
    if up._DataEnd > 6 and up.valuePtr[1 : 6] = 'GROUP '
      up.removeFromPosition(1, 6)
      pos = up.findByte(44)                                ! name ends at the first attribute comma <comma>
      if pos then up.setLength(pos - 1).
      up.trim()
      if choose(up._DataEnd < 1, '', up.valuePtr[1 : up._DataEnd]) = grpU
        grpLn = i
        break
      end
    end
  end
  if grpLn
    endLn = 0 ; endEg = 0                                  ! block ends at ENDGROUP / next GROUP / STYLE / EOF
    loop i = grpLn + 1 to have.records()
      line.setValue(have.getLine(i))
      line.replaceByte(9, 32)
      pos = rl.PosOutsideQuotes(line, '!')
      if pos then line.setLength(pos - 1).
      line.trim()
      up.setValue(line)
      up.upper()
      if up._DataEnd = 8 and up.valuePtr[1 : 8] = 'ENDGROUP'
        endLn = i ; endEg = 1 ; break
      elsif up._DataEnd > 6 and (up.valuePtr[1 : 6] = 'GROUP ' or up.valuePtr[1 : 6] = 'STYLE ')
        endLn = i ; break
      end
    end
    if ~endLn then endLn = have.records() + 1.
    if endLn <= have.records() and ~endEg                  ! closed by the next GROUP or STYLE: the blank and comment
      loop while endLn - 1 > grpLn                         !   lines above it are that block's own description - the
        line.setValue(have.getLine(endLn - 1))             !   draft goes after this block's last rule instead
        line.replaceByte(9, 32)
        line.trim()
        if line._DataEnd and line.valuePtr[1] <> '!' then break.
        endLn -= 1
      end
    end
    loop i = 1 to have.records()
      if i = endLn then do EmitDraft.
      outLn += 1
      pOut.append(have.getLine(i) & '<13,10>')
    end
    if endLn > have.records() then do EmitDraft.           ! block ran to EOF
    return
  end
  ! group absent: keep the whole file (or seed the header), append a new block
  if have.records()
    loop i = 1 to have.records()
      outLn += 1
      pOut.append(have.getLine(i) & '<13,10>')
    end
  else
    outLn += 1
    pOut.append('! VitStyle.rules.txt - user rules (plain DSL, GROUP blocks). Written by the VitStyle<13,10>')
    outLn += 1
    pOut.append('! workbench; safe to hand-edit. Loaded after the shipped rule file - CLI reproduction:<13,10>')
    outLn += 1
    pOut.append('!   VitTransform <<rules> <<src> <<out> --userrules=VitStyle.rules.txt --group=<<group><13,10>')
  end
  outLn += 1
  pOut.append('<13,10>')                                   ! one blank line before the new block
  outLn += 1
  pOut.append('GROUP ' & clip(wbGrp) & '<13,10>')
  do EmitDraft
  outLn += 1
  pOut.append('ENDGROUP<13,10>')
  return

! ---- does disk line `line` read as the first line of the rule being edited? The rule loader
!      strips the comment, turns tabs outside quotes to blanks, trims, and joins a continued rule's
!      lines with one blank after dropping the bar - so the first physical line, read the same way,
!      is the whole loaded text, or, when it ends in a bar, its start up to that blank. ----
WbLineOk routine
  lineOk = 0
  rl.TabsOutsideQuotes(line)
  pos = rl.PosOutsideQuotes(line, '!')
  if pos then line.setLength(pos - 1).
  line.trim()
  if ~line._DataEnd then exit.
  if line.valuePtr[line._DataEnd] = '|'
    line.setLength(line._DataEnd - 1) ; line.trim()
    if ~line._DataEnd or wbEditSrc._DataEnd < line._DataEnd then exit.
    if wbEditSrc._DataEnd > line._DataEnd and wbEditSrc.valuePtr[line._DataEnd + 1] <> ' ' then exit.
  elsif wbEditSrc._DataEnd <> line._DataEnd
    exit
  end
  if wbEditSrc.valuePtr[1 : line._DataEnd] = line.valuePtr[1 : line._DataEnd] then lineOk = 1.

! ---- emit the draft lines; pDraftLn = output line of the first CONTENT line ----
EmitDraft routine
  loop dx = 1 to draft.records()
    outLn += 1
    pOut.append(draft.getLine(dx) & '<13,10>')
    if ~pDraftLn
      dl.setValue(draft.getLine(dx))
      dl.replaceByte(9, 32)
      dp = rl.PosOutsideQuotes(dl, '!')
      if dp then dl.setLength(dp - 1).
      dl.trim()
      if dl._DataEnd then pDraftLn = outLn.
    end
  end

! ====================================================================================
! lint the prospective combined set (shipped + prospective user file + profile
! styles) on the SCRATCH wbRl. Fills the panel with U-numbers, sets wbDraftId,
! clears stale test results. Returns the SEV:Error count, which is the save gate.
! The set is judged as the reload after Save judges it - Lint and the BUILTIN names -
! so a rule that saves here is not then skipped by that reload.
! ------------------------------------------------------------------------------------
WbLint PROCEDURE(BYTE pShowOk)
prosp  StringTheory
d      StringTheory
pf     StringTheory ! what the profiles file's own load said - shown apart, never counted
bi     StringTheory ! CheckBuiltinNames' list; the issues list carries the same errors
i      LONG,AUTO
e      LONG,AUTO
ln     LONG
pf0    LONG,AUTO
room   LONG,AUTO
  code
  wbLintTxt = ''
  free(WbChgQ) ; free(WbBefQ) ; free(WbAftQ)                      ! stale test panes would show an older draft
  display(?WbChgList) ; display(?WbBefList) ; display(?WbAftList)
  ?WbChgHdr{PROP:Text} = 'Draft fires on the current preview source:'
  wbDraftId = 0
  wbPfBad = 0
  d.setValue(draftVar)
  d.replaceByte(9, 32)
  d.trim()
  if ~d._DataEnd
    wbLintTxt = 'nothing to lint - the rule text is empty.'
    display(?wbLintTxt)
    return 1
  end
  d.upper()
  if (d._DataEnd > 6 and d.valuePtr[1 : 6] = 'GROUP ')    or (d._DataEnd >= 8 and d.valuePtr[1 : 8] = 'ENDGROUP')  |
  or (d._DataEnd > 6 and d.valuePtr[1 : 6] = 'STYLE ')    or (d._DataEnd > 9  and d.valuePtr[1 : 9] = 'LASTUSED ') |
  or (d._DataEnd > 8 and d.valuePtr[1 : 8] = 'BUILTIN ')
    wbLintTxt = 'enter only the RULE text - the workbench writes the GROUP block for you. STYLE and LASTUSED lines belong in the profile file; a BUILTIN line goes in your rule file directly, not through this box.'
    display(?wbLintTxt)
    return 1
  end
  if ~wbGrp or ~rl.IsGroupName(wbGrp)
    wbLintTxt = 'the Group name must start with a letter and use letters/digits/_/:/- only.'
    display(?wbLintTxt)
    return 1
  end
  WbComposeUser(prosp, ln)
  wbDraftId = vr:userBase + ln
  wbRl.LoadFile(rulesFn.getValue())
  wbRl.LoadUserText(prosp)
  wbRl.Lint()
  eng.CheckBuiltinNames(wbRl, bi)
  e = wbRl.ErrorCount()
  ! THE PROFILES FILE IS NOT PART OF THIS SAVE. It is loaded only when the main window's set
  ! holds it, so Test resolves the style the main preview runs; a file skipped at startup
  ! stays out. It is loaded after the lint, so no check of a profile is counted here, and
  ! what its own load says is shown under its name and then taken out of the list: it
  ! neither blocks a Save nor asks for a confirm, and is never shown as a line of the rule file.
  pf0 = records(wbRl.issues)
  if profLoaded and exists(profFn.getValue())
    wbRl.LoadStyleFile(profFn.getValue())                         ! so Resolve(curStyle) works in WbTest
  end
  if records(wbRl.issues) > pf0
    pf.setValue('<13,10>VitStyle.profiles.txt - not part of this save, and not counted above:<13,10>')
  end
  loop i = pf0 + 1 to records(wbRl.issues)
    get(wbRl.issues, i)
    if pf._DataEnd > 400 then pf.append('...<13,10>') ; break.
    pf.append(choose(wbRl.issues.sev = vr:sevError, 'ERROR ', 'warn  '))
    pf.append('line ' & wbRl.issues.lineNo & ': ')
    pf.append(clip(wbRl.issues.msg) & '<13,10>')
  end
  loop i = records(wbRl.issues) to pf0 + 1 by -1
    get(wbRl.issues, i)
    if wbRl.issues.sev = vr:sevError then wbPfBad = 1.
    delete(wbRl.issues)
  end
  if wbPfBad                                                      ! Save skips a file with an error whole, so Test uses no profile of it
    loop i = records(wbRl.styles) to 1 by -1
      get(wbRl.styles, i)
      if wbRl.styles.isProfile
        dispose(wbRl.styles.members)
        delete(wbRl.styles)
      end
    end
  end
  room = size(wbLintTxt) - vr:maxMsg - 60 - pf._DataEnd
  scratch.free()
  if ~records(wbRl.issues)
    scratch.setValue('lint clean - no errors, no warnings.')
  else
    if ~e and pShowOk
      scratch.setValue('no errors; ' & wbRl.WarnCount() & ' warning(s):<13,10>')
    end
    ! STOP BEFORE THE ROW, NOT AFTER IT. A row carries a message of up to vr:maxMsg
    ! characters and wbLintTxt is a fixed STRING, so a length tested after the append
    ! leaves scratch past the end of the panel, and the store then cuts the last and
    ! longest error message in half without a word about it. The profiles file's
    ! lines, added at the end, have their room kept.
    loop i = 1 to records(wbRl.issues)
      get(wbRl.issues, i)
      if scratch._DataEnd > room
        scratch.append('... more - fix these and lint again.<13,10>')
        break
      end
      scratch.append(choose(wbRl.issues.sev = vr:sevError, 'ERROR ', 'warn  '))
      if wbRl.issues.lineNo >= vr:userBase                        ! the workbench shows U<n>
        scratch.append('U' & (wbRl.issues.lineNo - vr:userBase))
      else
        scratch.append('line ' & wbRl.issues.lineNo)
      end
      scratch.append(': ' & clip(wbRl.issues.msg) & '<13,10>')
    end
  end
  scratch.append(pf)
  wbLintTxt = scratch.getValue()
  display(?wbLintTxt)
  return e

! ====================================================================================
! run the draft against the CURRENT preview source through the scratch engine.
! Selection = the LIVE selection (same style + overrides via OverrideLists) PLUS the
! draft's group (user groups are opt-in - the test must see the draft fire), under the
! LIVE alignment settings (AlignToScratch), so its After pane is laid out as the main
! one is. The fires list keeps ONLY wbDraftId rows; both mini panes mark its lines with '>'.
! ------------------------------------------------------------------------------------
WbTest PROCEDURE()
grps    StringTheory
nogr    StringTheory
befS    StringTheory
aftS    StringTheory
i       LONG,AUTO
j       LONG,AUTO
chg     LONG,AUTO
nA      LONG,AUTO
zeb     LONG,AUTO ! zebra (see BuildPreviewLists)
lastChg LONG,AUTO
col     LONG,AUTO
pcol    LONG,AUTO
wasP    BYTE      ! the style selected is a profile
  code
  if WbLint(0)
    ?WbChgHdr{PROP:Text} = 'Draft fires: lint errors - fix first (see the panel above).'
    return
  end
  if ~srcBuf._DataEnd
    message('No preview source - open a file, load the demo or paste a snippet first.', 'VitStyle', ICON:Asterisk)
    return
  end
  if curStyle
    i = rl.FindStyle(curStyle)
    if i
      get(rl.styles, i)
      wasP = rl.styles.isProfile
    end
    i = wbRl.FindStyle(curStyle)
    if i
      get(wbRl.styles, i)
      if wasP and ~wbRl.styles.isProfile then i = 0.
    end
    if ~i and wasP and wbPfBad
      ?WbChgHdr{PROP:Text} = 'Not run: VitStyle.profiles.txt has an error in it (see the panel above). Save will select (file defaults).'
      return
    end
    if ~i
      ?WbChgHdr{PROP:Text} = 'Not run: the selected style ' & clip(curStyle) & ' is no longer in ' & |
                             choose(wasP = 1, 'VitStyle.profiles.txt', 'the rule file') & '. Save will select (file defaults).'
      return
    end
  end
  OverrideLists(grps, nogr)
  if nogr._DataEnd                                                                   ! the draft's group is picked below, and an unpick
    nogr.split(',')                                                                  !   of it in the main window - which Resolve applies
    loop i = nogr.records() to 1 by -1                                               !   after the picks - would undo it; Save drops it
      if upper(nogr.getLine(i)) = upper(wbGrp) then nogr.deleteLine(i).              !   too (WbAfterSave), so Test runs what Save shows
    end
    nogr.join(',')
  end
  if grps._DataEnd then grps.append(',').
  grps.append(clip(wbGrp))
  wbRl.Resolve(curStyle, grps.getValue(), nogr.getValue())
  if wbRl.ErrorCount()
    ?WbChgHdr{PROP:Text} = 'Draft fires: selection resolve failed - re-run Lint for the issue list.'
    return
  end
  wbEng.Init(wbRl)
  wbEng.progressFn = ''
  AlignToScratch()
  wbEng.previewFile = eng.previewFile                                                ! the file shown: a MEMBER module's program module is read
  wbLog.free()
  chg = wbEng.TransformText(srcBuf, wbOut, wbLog)
  wbEng.previewFile = ''
  free(WbBefQ) ; free(WbAftQ) ; free(WbChgQ)
  befS.setValue(srcBuf) ; befS.LineEndings(st:unix) ; befS.split('<10>')
  aftS.setValue(wbOut)  ; aftS.LineEndings(st:unix) ; aftS.split('<10>')
  loop i = 1 to befS.records()
    clear(WbBefQ)
    wb:ln  = i
    wb:txt = '  ' & befS.getLine(i)
    if len(clip(befS.getLine(i))) > size(wb:txt) - 2 then wb:txt[size(wb:txt) - 2 : size(wb:txt)] = '...'. ! cut for display: say so
    wb:txtFg = COLOR:None ; wb:txtBg = COLOR:None                                    ! colour tuple - see BuildPreviewLists
    wb:txtSFg = COLOR:None ; wb:txtSBg = COLOR:None
    add(WbBefQ)
  end
  nA = aftS.records()
  loop i = 1 to nA
    clear(WbAftQ)
    wa:ln  = i
    wa:txt = '  ' & aftS.getLine(i)
    if len(clip(aftS.getLine(i))) > size(wa:txt) - 2 then wa:txt[size(wa:txt) - 2 : size(wa:txt)] = '...'. ! cut for display: say so
    wa:txtFg = COLOR:None ; wa:txtBg = COLOR:None
    wa:txtSFg = COLOR:None ; wa:txtSBg = COLOR:None
    add(WbAftQ)
  end
  if records(wbEng.tk.lineMap) = nA                                                  ! the engine line map: after row -> source line
    j = 1
    loop i = 1 to nA
      get(wbEng.tk.lineMap, i)
      get(WbAftQ, i)
      wa:bln = wbEng.tk.lineMap.srcLn
      if wa:bln < j then wa:bln = j.                                                 ! monotone clamp, as the main pane does
      if wa:bln > records(WbBefQ) then wa:bln = records(WbBefQ).
      j = wa:bln
      put(WbAftQ)
    end
  end
  loop i = 1 to records(wbEng.tk.logRows)                                            ! the changes as the engine lists them, in SOURCE coords: a refusal,
    get(wbEng.tk.logRows, i)                                                         !   a note and a summary are not among them, whatever their wording
    if wbEng.tk.logRows.rule <> wbDraftId then cycle.                                ! the draft's fires ONLY (one rule per visit = one id)
    if ~wbEng.tk.logRows.ln then cycle.                                              ! a row that names no line has nowhere to be shown
    clear(WbChgQ)
    wc:ln   = wbEng.tk.logRows.ln
    wc:desc = wbEng.tk.logRows.txt
    wc:aln = 0                                                                       ! first after row of that source line (click-to-jump)
    loop j = 1 to records(WbAftQ)
      get(WbAftQ, j)
      if wa:bln = wc:ln then wc:aln = j ; break.
      if wa:bln > wc:ln then break.
    end
    if ~wc:aln then wc:aln = choose(wc:ln <= records(WbAftQ), wc:ln, records(WbAftQ)).
    add(WbChgQ)
    get(WbBefQ, wc:ln)
    if ~errorcode()
      wb:txt[1] = '>'
      put(WbBefQ)
    end
  end
  loop i = 1 to records(WbAftQ)                                                      ! mark after rows born from a fired source line
    get(WbAftQ, i)
    if ~wa:bln then cycle.
    loop j = 1 to records(WbChgQ)
      get(WbChgQ, j)
      if wc:ln = wa:bln
        wa:txt[1] = '>'
        put(WbAftQ)
        break
      end
    end
  end
  lastChg = -1                                                                       ! zebra pass, pointer-keyed like BuildPreviewLists:
  zeb = 1                                                                            ! Before rows group by their fire's target row (wc:aln),
  loop i = 1 to records(WbBefQ)                                                      ! After inherits via bln
    get(WbBefQ, i)
    if wb:txt[1] <> '>' then cycle.
    col = 0                                                                          ! this row's target pointer = its fire's aln
    loop j = 1 to records(WbChgQ)
      get(WbChgQ, j)
      if wc:ln = i then col = wc:aln ; break.
    end
    if col <> lastChg then zeb = 1 - zeb.                                            ! pointer change = new transformation = alternate
    lastChg = col
    wb:txtBg  = choose(zeb = 0, chgColor, chgColor2)
    wb:txtSBg = DarkenColor(wb:txtBg)
    put(WbBefQ)
  end
  pcol = 0
  lastChg = -1
  loop i = 1 to records(WbAftQ)
    get(WbAftQ, i)
    if wa:txt[1] <> '>' then cycle.
    col = 0
    if wa:bln >= 1 and wa:bln <= records(WbBefQ)
      get(WbBefQ, wa:bln)
      if wb:txt[1] = '>' then col = wb:txtBg.
    end
    if ~col                                                                          ! carry/insert rows: group purely by the source pointer
      if wa:bln = lastChg and pcol
        col = pcol
      elsif pcol
        col = choose(pcol = chgColor, chgColor2, chgColor)
      else
        col = chgColor
      end
    end
    wa:txtBg  = col
    wa:txtSBg = DarkenColor(col)
    put(WbAftQ)
    pcol = col
    lastChg = wa:bln
  end
  ?WbChgHdr{PROP:Text} = 'Draft fires on the current preview source: ' & records(WbChgQ) & |
                         '  (all rules under this selection: ' & chg & ' change(s))'
  display(?WbChgList) ; display(?WbBefList) ; display(?WbAftList)

! ====================================================================================
! Is the draft a rule its group already holds, word for word? Reads the scratch set WbLint has just
! loaded from the file as it would be saved: the draft is rule wbDraftId there, and every rule's text
! is cleaned the same way, so two spellings of one rule compare equal. An edit in place replaces the
! rule it edits, so that rule is not there to match itself.
! ------------------------------------------------------------------------------------
WbIsCopy PROCEDURE()
txt  StringTheory ! the draft's text, cleaned as the rule set cleans every rule
grp  LONG         ! and its group
i    LONG,AUTO
  code
  loop i = 1 to records(wbRl.rules)
    get(wbRl.rules, i)
    if wbRl.rules.ruleId = wbDraftId and wbRl.rules.kind = vr:kindRule and not (wbRl.rules.srcText &= NULL)
      txt.setValue(wbRl.rules.srcText)
      grp = wbRl.rules.groupId
      break
    end
  end
  if ~txt._DataEnd then return 0.
  loop i = 1 to records(wbRl.rules)
    get(wbRl.rules, i)
    if wbRl.rules.ruleId = wbDraftId or wbRl.rules.ruleId < vr:userBase or wbRl.rules.kind <> vr:kindRule then cycle.
    if wbRl.rules.revOf or wbRl.rules.groupId <> grp or (wbRl.rules.srcText &= NULL) then cycle.
    if wbRl.rules.srcText = txt.getValue() then return 1.
  end
  return 0

! ====================================================================================
! the save GATE + write only. zero SEV:Error on the prospective combined set;
! warnings -> confirm. NO main-window refresh here - WbW is still open and Clarion
! field equates resolve against the CURRENT window; the refresh is WbAfterSave, run
! by Workbench() after close(WbW).
! ------------------------------------------------------------------------------------
WbSave PROCEDURE()
prosp  StringTheory
chk    StringTheory ! proves the file on disk can be READ before anything is written over it
e      LONG,AUTO
nWarn  LONG,AUTO    ! NB not 'w' - labels are caseless and W is the main WINDOW label
ln     LONG
  code
  ! A FILE THAT IS THERE BUT CANNOT BE READ MUST NOT BE OVERWRITTEN. The compose below starts
  ! from what is on disk and adds the draft, so a read that failed leaves nothing to start
  ! from - and the save would replace the whole rule file with just this one rule. Whether the
  ! file EXISTS and whether it could be READ are two different questions, and only the second
  ! one licenses a write. A file held open by another program, or on a path that has gone
  ! away, exists and cannot be read.
  if exists(userFn.getValue())
    if ~chk.LoadFile(userFn.getValue()) and                                        |
       (chk.winErrorCode or ~FileNoBytes(userFn.getValue()))                       ! 0 bytes is empty, not unreadable
      message('Could not read ' & clip(userFn.getValue()) & '||' & chk.LastError             & |
              '||Nothing has been saved. Saving now would replace the whole file with just ' & |
              'this rule, because the rules already in it could not be read.',                 |
              'VitStyle', ICON:Exclamation)
      return 0
    end
  end
  e = WbLint(1)
  if e
    message('The combined set has ' & e & ' lint error(s) - a rule only saves clean (see the panel).', 'VitStyle', ICON:Exclamation)
    return 0
  end
  ! A RULE ITS GROUP ALREADY HOLDS IS NOT SAVED AGAIN. The workbench keeps the last rule in the box
  ! so a new one can start from it, and a second Save with nothing changed would put the same rule
  ! into the group twice - a copy that never fires, because the first has changed the code already.
  if WbIsCopy()
    message('Group ' & clip(wbGrp) & ' already holds this rule, word for word.||Nothing has been saved. Change the text to save it as a new rule.', 'VitStyle', ICON:Exclamation)
    return 0
  end
  nWarn = wbRl.WarnCount()
  if nWarn
    if message('Lint shows ' & nWarn & ' warning(s) - see the panel.|Save anyway?', 'VitStyle', ICON:Question, BUTTON:Yes + BUTTON:No, BUTTON:Yes) = BUTTON:No
      return 0
    end
  end
  WbComposeUser(prosp, ln)                                                         ! recompose - WbLint's copy was consumed by the load
  if not SaveReplacing(prosp, userFn.getValue())
    message('Could not save ' & clip(userFn.getValue()) & '||' & prosp.LastError, 'VitStyle', ICON:Exclamation)
    return 0
  end
  return 1

! ====================================================================================
! post-save refresh - runs AFTER close(WbW), main window is current again. The
! FULL normal reload (no incremental patching of live queues), force the saved
! group ON for the session, the profile offer, then the standard refresh chain.
! The batch line it shows carries every group override in force - the ones made
! before the save as well as the saved group - since the preview runs with all of them,
! and a switch for each Align setting changed from what the style gives (AlignSwitches).
! It names the profiles file whenever the preview's style needs it: a style picked while
! the file is loaded, and under (file defaults) a profile that takes the default style's
! name, or SETTINGS the file gives that style. It is left off when the file is not loaded,
! as a batch run stops on a --stylefile= it cannot read.
! THE SELECTED PROFILE MAY BE GONE: the profiles file can be edited by hand while this window is open. Then
! (file defaults) is selected, the Style box shows it and the window's title says so, and the batch line names no
! style. A shipped style with the name of a profile that is gone is not the style that was selected, so it is not taken.
! ------------------------------------------------------------------------------------
WbAfterSave PROCEDURE()
mem   StringTheory
grps  StringTheory
nogr  StringTheory
sw    StringTheory
swNo  StringTheory
ovn   StringTheory
g     LONG,AUTO
i     LONG,AUTO
s     LONG,AUTO
svSty STRING(vr:maxName),AUTO
oldAp STRING(vr:maxName),AUTO
oldSt StringTheory            ! its SETTINGS before the reload
newSt StringTheory            ! and after it
olA   LIKE(StyAl),PRE(olA)    ! the Align settings that style gave
scA   LIKE(StyAl),PRE(scA)    ! the ones on screen
newA  BYTE                    ! 1 = the SETTINGS were changed in the file
wasP  BYTE                    ! the style selected is a profile
gone  BYTE                    ! and is not in the files as now loaded
pf    BYTE
  code
  loop i = 1 to records(OvrQ)                                                           ! each override's group by NAME: the reload below numbers
    get(OvrQ, i)                                                                        !   the groups afresh, and a rule file may have gained or
    get(rl.groups, oq:grpRow)                                                           !   lost a group on disk since the last load
    ovn.addLine(choose(~errorcode(), clip(rl.groups.name), ''))
  end
  ! THE SESSION'S STYLE GOES BACK AFTER THE RELOAD, (file defaults), a blank, included. LoadEverything puts the file's
  ! LASTUSED profile in force, which is right at startup and wrong here: the overrides would be re-applied on its base.
  ! ApplyOverrides below resolves again with the style put back.
  SciPlain()
  svSty = curStyle
  oldAp = rl.appliedStyle
  oldSt.setValue(rl.SettingsFor(oldAp))
  olA = StyAl
  KeepStyleAlign()
  scA = StyAl
  StyAl = olA
  s = rl.FindStyle(svSty)
  if s
    get(rl.styles, s)
    wasP = rl.styles.isProfile
  end
  curStyle = ''                                                                         ! a style that is gone is not asked for by the reload
  LoadEverything()
  curStyle = ''
  if svSty
    s = rl.FindStyle(svSty)
    if s
      get(rl.styles, s)
      if rl.styles.isProfile or ~wasP then curStyle = rl.styles.name.                   ! as the file spells it now: the Style box looks for that
    end
    if ~curStyle
      gone = 1
      setForce = 1                                                                      ! the default style's Align settings, even when it has the name of the one gone
    end
  end
  if ~gone
    newSt.setValue(rl.SettingsFor(choose(curStyle <> '', curStyle, rl.defaultStyle)))
    if ~newSt.equals(oldSt, st:clip)
      newA = 1
      setForce = 1
    end
  end
  loop i = records(OvrQ) to 1 by -1                                                     ! each override back on its group's row as now loaded;
    get(OvrQ, i)                                                                        !   a group no longer there takes its override with it
    g = 0
    if ovn.getLine(i) then g = rl.FindGroup(ovn.getLine(i)).
    if g
      oq:grpRow = g
      put(OvrQ)
    else
      delete(OvrQ)
    end
  end
  g = rl.FindGroup(wbGrp)                                                               ! force the saved group ON for this session (the group is
  if g                                                                                  !   opt-in, but the author wants to SEE the rule live)
    loop i = 1 to records(OvrQ)
      get(OvrQ, i)
      if oq:grpRow = g then delete(OvrQ) ; break.
    end
    clear(OvrQ)
    oq:grpRow = g
    oq:mode   = 1
    add(OvrQ)
  end
  if curStyle                                                                           ! offer the group to the ACTIVE profile's STYLE line
    s = rl.FindStyle(curStyle)
    if s
      get(rl.styles, s)
      mem.setValue(' ' & upper(clip(rl.styles.members.getValue())) & ' ')               ! whole-word membership test - the old
      mem.replaceByte(44, 32)                                                           !   substring instring() found group `st` inside  ! replace all <comma> with <space>
      if rl.styles.isProfile and ~mem.findChars(' ' & upper(clip(wbGrp)) & ' ')         ! member `strings` and silently
                                                                                        ! suppressed the offer
        if message('Add group ' & clip(wbGrp) & ' to the active profile ' & clip(curStyle) & '?', 'VitStyle', ICON:Question, BUTTON:Yes + BUTTON:No, BUTTON:Yes) = BUTTON:Yes
          if WriteProfileLine(rl.styles.name, clip(rl.styles.members.getValue()) & ', ' & clip(wbGrp), rl.styles.settings) ! a failed write must not refresh-and-relint; the SETTINGS body goes back in or the writer drops it
            RefreshProfiles()                                                           !   as if it happened
            rl.Lint()
          end
        end
      end
    end
  end
  ApplyOverrides()                                                                      ! Resolve + BuildDisplay + RefreshPreview
  if gone or newA or upper(rl.appliedStyle) <> upper(oldAp) then do AlignBack.
  BuildStyleList()
  if newA
    0{PROP:Text} = clip(sciTitle) & ' - the Align settings of ' & clip(rl.appliedStyle) & ' were changed in VitStyle.profiles.txt and are now in force'
  end
  if gone
    0{PROP:Text} = clip(sciTitle) & ' - the style ' & clip(svSty) & ' was no longer there, so (file defaults) was selected'
  end
  OverrideLists(grps, nogr)                                                             ! every override in force, the saved group among them
  AlignSwitches(sw, swNo)                                                               ! and every Align setting the style does not give
  if curStyle
    pf = profLoaded
  elsif rl.appliedStyle
    s = rl.FindStyle(rl.appliedStyle)
    if s
      get(rl.styles, s)
      if rl.styles.isProfile or rl.styles.settings then pf = 1.
    end
  end
  message('Saved to ' & clip(userFn.getValue())                                                      & |
          '||Batch reproduction:|VitTransform <<rules> <<src> <<out> --userrules=VitStyle.rules.txt' & |
          choose(~pf, '', ' --stylefile=VitStyle.profiles.txt')                                      & |
          choose(curStyle <> '', ' --style=' & clip(curStyle), '')                                   & |
          choose(~grps._DataEnd, '', ' --group=' & grps.getValue())                                  & |
          choose(~nogr._DataEnd, '', ' --nogroup=' & nogr.getValue()) & sw.getValue()                & |
          choose(~swNo._DataEnd, '', '||Not in that line, as the command line cannot give'           & |
          ' them:' & swNo.getValue() & '|Save... a profile to keep them.'), 'VitStyle', ICON:Asterisk)

! The Align settings changed on screen go back over the ones the style has just given. The two comment widths
! go back as a pair, as only one of them may be set.
AlignBack routine
  if scA = olA then exit.
  if scA:cmtGap <> olA:cmtGap then eng.cmtGap = scA:cmtGap.
  if scA:alignLimit <> olA:alignLimit then eng.alignLimit = scA:alignLimit.
  if scA:alignSlack <> olA:alignSlack then eng.alignSlack = scA:alignSlack.
  if scA:alignOutlier <> olA:alignOutlier then eng.alignOutlier = scA:alignOutlier.
  if scA:declOutlier <> olA:declOutlier then eng.declOutlier = scA:declOutlier.
  if scA:cmtReach <> olA:cmtReach then eng.cmtReach = scA:cmtReach.
  if scA:cmtInner <> olA:cmtInner then eng.cmtInner = scA:cmtInner.
  if scA:cmtRun <> olA:cmtRun then eng.cmtRun = scA:cmtRun.
  if scA:widthArg <> olA:widthArg then eng.widthArg = scA:widthArg.
  if scA:cmtFloor <> olA:cmtFloor then eng.cmtFloor = scA:cmtFloor.
  if scA:cmtKeep <> olA:cmtKeep then eng.cmtKeep = scA:cmtKeep.
  if scA:ignoreMarks <> olA:ignoreMarks then eng.ignoreMarks = scA:ignoreMarks.
  if scA:contBracket <> olA:contBracket then eng.contBracket = scA:contBracket.
  if scA:cmtOpBar <> olA:cmtOpBar then eng.cmtOpBar = scA:cmtOpBar.
  if scA:cmtEndCount <> olA:cmtEndCount then eng.cmtEndCount = scA:cmtEndCount.
  if scA:cmtContNone <> olA:cmtContNone then eng.cmtContNone = scA:cmtContNone.
  if scA:cmtBarCmt <> olA:cmtBarCmt then eng.cmtBarCmt = scA:cmtBarCmt.
  if scA:cmtWrap <> olA:cmtWrap or scA:cmtSplit <> olA:cmtSplit
    eng.cmtWrap  = scA:cmtWrap
    eng.cmtSplit = scA:cmtSplit
  end
  RefreshPreview()

! ====================================================================================
! colour: UI prefs live in their OWN file (VitStyle.ui.txt) - the profile file's
! engine-side parser (VitRules.LoadStyleFile) warns on unknown lines, so CHGCOLOR
! cannot ride there without an engine change. Format: a 'CHGCOLOR <n>' line and a
! 'CHGCOLOR2 <n>' line, one colour each; 'HIDELAYOUT 1' when that box is ticked.
! ------------------------------------------------------------------------------------
LoadUiPrefs PROCEDURE()
st  StringTheory
v   LONG,AUTO
  code
  chgColor  = 0C0FFFFh        ! defaults: A = pale yellow, B = pale green (BGR)
  chgColor2 = 0C0FFC0h
  if not st.LoadFile(uiFn.getValue()) then return.
  st.upper()
  v = UiNum(st, 'CHGCOLOR ')
  if v > 0 then chgColor = v. ! 0 = absent or BLACK fill = unusable; keep default
  v = UiNum(st, 'CHGCOLOR2 ')
  if v > 0 then chgColor2 = v.
  hideLay = choose(UiNum(st, 'HIDELAYOUT ') > 0)
  v = UiNum(st, 'VIEWERW ')
  if v > 0
    vwW = v
    vwH = UiNum(st, 'VIEWERH ')
    vwX = UiNum(st, 'VIEWERX ') - 100000
    vwY = UiNum(st, 'VIEWERY ') - 100000
  end

! ------------------------------------------------------------------------------------
SaveUiPrefs PROCEDURE()
st  StringTheory
  code
  st.setValue('! VitStyle.ui.txt - UI preferences (machine-written by VitStyle).<13,10>' & |
              'CHGCOLOR ' & chgColor & '<13,10>'                                         & |
              'CHGCOLOR2 ' & chgColor2 & '<13,10>'                                       & |
              'HIDELAYOUT ' & hideLay & '<13,10>')
  if vwW > 0
    st.append('VIEWERX ' & vwX + 100000 & '<13,10>VIEWERY ' & vwY + 100000 & '<13,10>VIEWERW ' & vwW & '<13,10>VIEWERH ' & vwH & '<13,10>')
  end
  st.SaveFile(uiFn.getValue())                       ! best-effort: a failure only loses persistence

! ------------------------------------------------------------------------------------
! colour: digit-walk the number after pKey in the (already UPPERED) prefs text.
! Explicit walk - the line ends in CR/LF and whole-string numeric coercion of
! trailing junk is not to be trusted. 0 = key absent / no digits.
! NB 'CHGCOLOR ' cannot false-match 'CHGCOLOR2 ' (the trailing space differs).
! ------------------------------------------------------------------------------------
UiNum PROCEDURE(StringTheory pSt, STRING pKeyx)
p   LONG,AUTO
v   LONG
c   STRING(1),AUTO
  code
  p = pSt.findChars(pKeyx)
  if ~p then return 0.
  p += len(pKeyx)
  loop while p <= pSt._DataEnd
    c = pSt.valuePtr[p]
    if c < '0' or c > '9' then break.
    v = v * 10 + c
    p += 1
  end
  return v

! ====================================================================================
! colour: the SELECTED-row variant of the changed-line fill - each RGB component
! scaled to 4/5 so a changed line stays visibly tinted under the cursor while the
! un-starred Line column still shows the normal selection bar (= the selection cue).
! ------------------------------------------------------------------------------------
DarkenColor PROCEDURE(LONG pC)
  code
  if pC < 0 then return pC. ! COLOR:None and friends pass through
  return band(pC, 0FFh) * 4 / 5 + bshift(band(bshift(pC, -8), 0FFh) * 4 / 5, 8) + bshift(band(bshift(pC, -16), 0FFh) * 4 / 5, 16)

! ====================================================================================
! THE BEFORE PANE AS AN EDITOR. When SciLexer.dll is beside VitStyle.exe, the Before pane is the
! Scintilla control (VitSci.inc), over ?BeforeSci: the source coloured, a Ctrl+click on a name goes to
! its declaration, Alt+Left and Alt+Right go back and forward, typing reruns the preview half a second
! after the last key, and Ctrl+S saves the file, keeping the version opened as name.clw.bak. The Before list
! stays behind it, hidden, and keeps the line rows the After pane is aligned with. Without the DLL the
! list shows as it is.
! The control is asked nothing before its window is made, at the window's first event: a call
! before then has no window to answer it.
! ------------------------------------------------------------------------------------
SciSetup PROCEDURE()
  code
  SciStyle(Sci)
  sciLoad = 1
  SciShow()

! ------------------------------------------------------------------------------------
! an editor control dressed: Clarion's words, the colours, the font, names that can be clicked, line numbers
SciStyle PROCEDURE(VitSciControl pS)
  code
  pS.SetLexer(SCLEX_CLWNOCASE)
  pS.SetKeyWords(0, rgClarionKeywords)
  pS.SetKeyWords(1, rgCompilerDirectives)
  pS.SetKeyWords(2, rgRuntimeExpressions)
  pS.SetKeyWords(3, rgBuiltinProcsFuncs)
  pS.SetKeyWords(4, rgStructDataTypes)
  pS.SetKeyWords(5, rgAttributes)
  pS.SetKeyWords(6, rgStandardEquates)
  pS.SetKeyWords(7, rgReservedWordsLabels)
  pS.SetKeyWords(8, rgReservedWordsProcLabels)
  pS.StyleSetFont(STYLE_DEFAULT, sciFont)
  pS.StyleSetSize(STYLE_DEFAULT, 9)
  pS.StyleClearAll()
  pS.StyleSetFore(SCE_CLW_KEYWORD, 0CC0000h)                   ! the colours of the HTML explorer
  pS.StyleSetFore(SCE_CLW_STRUCTURE_DATA_TYPE, 0CC0000h)
  pS.StyleSetFore(SCE_CLW_ATTRIBUTE, 0CC0000h)
  pS.StyleSetFore(SCE_CLW_COMPILER_DIRECTIVE, 0CC0000h)
  pS.StyleSetFore(SCE_CLW_STRING, 0006600h)
  pS.StyleSetFore(SCE_CLW_PICTURE_STRING, 0006600h)
  pS.StyleSetFore(SCE_CLW_INTEGER_CONSTANT, 0990099h)
  pS.StyleSetFore(SCE_CLW_REAL_CONSTANT, 0990099h)
  pS.StyleSetFore(SCE_CLW_COMMENT, 0808080h)
  pS.StyleSetItalic(SCE_CLW_COMMENT, true)
  pS.SetWordChars(sciWords)                                    ! a name's characters: a Ctrl+click takes the name under it
  pS.SetMarginTypeN(0, SC_MARGIN_NUMBER)
  pS.SetMarginWidthN(0, 48)
  pS.SetScrollWidth(1)
  pS.SetScrollWidthTracking(true)

! ------------------------------------------------------------------------------------
! 1 = the last Ctrl+click in an editor control was on a name: text the lexer leaves plain, a name it knows as
! the user's, or a label. Never a comment, text in quotes, a picture or a number. A word the lexer colours as
! one of Clarion's own - Name, Value, Size - is a name when the cross-reference has it, and is not when it has
! not: a keyword stays silent.
SciName PROCEDURE(VitSciControl pS)
hp    LONG
hm    LONG
wd    StringTheory
  code
  pS.GetHotSpot(hp, hm)
  case band(pS.GetStyleAt(hp), 31)
  of SCE_CLW_DEFAULT          orof SCE_CLW_USER_IDENTIFIER orof SCE_CLW_LABEL
    return 1
  of SCE_CLW_COMMENT          orof SCE_CLW_STRING          orof SCE_CLW_PICTURE_STRING
    return 0
  of SCE_CLW_INTEGER_CONSTANT orof SCE_CLW_REAL_CONSTANT
    return 0
  end
  if SciLook(pS, hp, wd, 0) then return 1.
  return 0

! ------------------------------------------------------------------------------------
! the source just loaded, given to the control: no undo before it, and the point it is saved at
SciShow PROCEDURE()
p     LONG,AUTO
  code
  if ~sciOn or ~Sci.GetWindowHandle() then return.
  if srcBuf.findByte(0)                                                                ! a NUL byte: the editor would hold the text before it only  ! <null>
    SciOff()
    select(?BeforeList)
    message('This source holds a NUL byte - a character of value 0. The editor would show, and save, only the text before it, so editing has stopped.' & |
            '||The Before list shows the whole source.', 'VitStyle', ICON:Exclamation)
    return
  end
  if not sciTxt &= NULL then dispose(sciTxt).
  sciTxt &= new CSTRING(srcBuf._DataEnd + 1)
  if srcBuf._DataEnd then sciTxt = srcBuf.getValue() else sciTxt = ''.
  Sci.SetText(sciTxt)
  p = srcBuf.findByte(10)                                                              ! Enter gives the line end the text has: its first one  ! <line feed>
  if p > 1 and srcBuf.valuePtr[p - 1] = '<13>'
    Sci.SetEOLMode(SC_EOL_CRLF)
  elsif p
    Sci.SetEOLMode(SC_EOL_LF)
  elsif srcBuf.findByte(13)                                                            ! <carriage return>
    Sci.SetEOLMode(SC_EOL_CR)
  else
    Sci.SetEOLMode(SC_EOL_CRLF)
  end
  Sci.EmptyUndoBuffer()
  Sci.SetSavePoint()
  sciLoad = 0
  free(SciBackQ)
  sciBackN = 0

! ------------------------------------------------------------------------------------
! typing paused: the text, when it differs from the preview's source, becomes it, and the preview runs
SciTyped PROCEDURE()
t   &CSTRING
n   LONG,AUTO
  code
  if ~sciOn or ~Sci.GetWindowHandle() then return.
  n = Sci.GetLength()
  t &= new CSTRING(n + 1)
  Sci.GetText(n + 1, t)
  if len(t) <> n   ! a NUL byte in the text: it was read short, and is not taken
    dispose(t)
    0{PROP:Text} = clip(sciTitle) & ' - the text holds a NUL byte: the preview waits until it is removed'
    sciNul = 1
    return
  end
  ! the byte has gone
  if sciNul then sciNul = 0 ; SciPlain().
  if n = srcBuf._DataEnd and (~n or t = srcBuf.getValue())
    dispose(t)
    return
  end
  if n then srcBuf.setValue(t) else srcBuf.free().
  dispose(t)
  SciPlain()       ! the text has changed: what the title said of it is no longer so
  RefreshPreview()

! ------------------------------------------------------------------------------------
! after a preview run: each line the run changed gets the background the Before list gives it - the two
! change colours, turn about by change
SciMarks PROCEDURE()
i   LONG,AUTO
mh  LONG,AUTO
  code
  if ~sciOn or ~Sci.GetWindowHandle() then return.
  Sci.MarkerDeleteAll(1)
  Sci.MarkerDeleteAll(2)
  Sci.MarkerDefine(1, SC_MARK_BACKGROUND)
  Sci.MarkerDefine(2, SC_MARK_BACKGROUND)
  Sci.MarkerSetBack(1, chgColor)
  Sci.MarkerSetBack(2, chgColor2)
  AmSetup(Sci) ! and a dot beside the code, as in the After view
  loop i = 1 to records(PvBefQ)
    get(PvBefQ, i)
    if errorcode() then break.
    if bq:txt[1] <> '>' then cycle.
    mh = Sci.MarkerAdd(i - 1, choose(bq:txtBg <> chgColor, 2, 1))
    mh = Sci.MarkerAdd(i - 1, choose(bq:txtBg <> chgColor, AM:ChgB, AM:ChgA))
  end

! ------------------------------------------------------------------------------------
! the caret moved: the After pane to the line aligned with its line
SciCaret PROCEDURE()
ln  LONG,AUTO
  code
  if ~sciOn or ~Sci.GetWindowHandle() or ~syncOn or syncLock then return. ! no window yet: nothing to ask it
  ln = Sci.LineFromPosition(Sci.GetCurrentPos()) + 1
  if ln = progBef or ln > records(PvBefQ) then return.
  syncLock = 1
  progBef = ln
  ?BeforeList{PROP:Selected} = ln
  SyncPanes(1)
  syncLock = 0

! ------------------------------------------------------------------------------------
! the caret to the start of source line pLn, the line shown
SciGoto PROCEDURE(LONG pLn)
  code
  if ~sciOn or ~Sci.GetWindowHandle() or pLn < 1 then return.
  progBef = pLn
  Sci.EnsureVisible(pLn - 1)
  Sci.GotoLine(pLn - 1)

! ------------------------------------------------------------------------------------
! the cross-reference of the source shown, as rows a click can look up: for each declaration, a row
! for its own line and one for each line that uses it
SciDecls PROCEDURE()
  code
  free(SciDeclQ)
  if ~sciOn then return.
  SciRows(eng.xrefOut)
  if sciLoad then SciShow().                            ! a source just loaded goes to the editor
  SciCaret()                                            ! the After pane back to the caret's line

! ------------------------------------------------------------------------------------
! the rows of a cross-reference, in the SciDeclQ of the thread that asks
SciRows PROCEDURE(StringTheory pX)
s     StringTheory
i     LONG,AUTO
j     LONG,AUTO
p     LONG,AUTO
q     LONG,AUTO
  code
  free(SciDeclQ)
  s.setValue(pX)
  s.split('<13,10>')
  loop i = 1 to s.records()
    s.setValueFromLine(i)
    if ~s._DataEnd then cycle.
    case val(s.valuePtr[1])
    of 61 orof 45             ! '=' orof '-'                                     ! the section's own lines
      cycle
    of 32                     ! <space>                                              ! a row of uses: every line number on it
      if ~sdq:nmU then cycle.
      p = 22
      loop while p <= s._DataEnd
        case val(s.valuePtr[p])
        of 48 to 57
          q = p
          sdq:uln = 0
          loop
            sdq:uln = sdq:uln * 10 + val(s.valuePtr[q]) - 48
            ! a comma between digits: 1,234 is one number
            if q < s._DataEnd and s.valuePtr[q + 1] = ',' then q += 1.
            if q >= s._DataEnd or val(s.valuePtr[q + 1]) < 48 or val(s.valuePtr[q + 1]) > 57 then break.
            q += 1
          end
          add(SciDeclQ)
          p = q + 1
        else
          p += 1
        end
      end
    else                                                ! a name, and where it is declared
      clear(SciDeclQ)
      j = s.findByte(32)                                ! <space>
      if ~j then cycle.
      sdq:nmU = upper(s.sub(1, j - 1))
      p = 0
      loop                                              ! the last one of the row: a name may end in the word
        j = s.findChars('declared  ', p + 1)
        if ~j then break.
        p = j
      end
      if ~p then cycle.
      q = 0
      loop j = p + 10 to s._DataEnd
        if s.valuePtr[j] = ':' then q = j.
      end
      if ~q then cycle.
      sdq:dln = s.slice(q + 1)
      if s.sub(p + 10, 10) <> '(preview):' then sdq:file = s.sub(p + 10, q - p - 10).
      sdq:uln = sdq:dln
      add(SciDeclQ)
    end
  end

! ------------------------------------------------------------------------------------
! the next row of this thread's SciDeclQ, from row pFrom on, that is used on line pLn and is named pU, or is a
! field of that name: a field of a structure with a prefix is listed with it, CUS:Name, and one of a structure
! with none under its structure, Customers.CustName. 0 = none. The row found is in the queue's buffer.
SciFieldRow PROCEDURE(STRING pU, LONG pLn, LONG pFrom)
u     STRING(100),AUTO
k     LONG,AUTO
n     LONG,AUTO
l     LONG,AUTO
  code
  n = len(pU)
  if n < 1 or n > size(u) then return 0.
  u = upper(pU)
  loop k = pFrom to records(SciDeclQ)
    get(SciDeclQ, k)
    if errorcode() then break.
    if sdq:uln <> pLn then cycle.
    if sdq:nmU = u then return k.
    l = len(clip(sdq:nmU))
    if l > n + 1 and sdq:nmU[l - n : l] = ':' & u[1 : n] then return k.
    if l > n + 1 and sdq:nmU[l - n : l] = '.' & u[1 : n] then return k.
  end
  return 0

! ------------------------------------------------------------------------------------
! the name at place pPos of an editor control, into pWd, and its row of this thread's SciDeclQ - 0 = none.
! A name written after a dot, the Name of Cust.Name, is looked up as a field first, among the rows used on its
! line: the row listed as the whole dotted name up to it, Customers.CustName; else, of several, the one declared
! soonest after the name before the dot, in the same file; else one listed with a prefix or under a structure;
! else the first. Every other name, and a field not found so: the declaration whose use is on
! this line, or declared on it, else the first of that name.
SciLook PROCEDURE(VitSciControl pS, LONG pPos, StringTheory pWd, LONG pLn)
hd    StringTheory
chn   StringTheory
seg   StringTheory
nmU   STRING(100),AUTO
chnU  STRING(100),AUTO
hf    STRING(260)
ws    LONG,AUTO
we    LONG,AUTO
k     LONG,AUTO
ln    LONG,AUTO
hl    LONG
best  LONG
pre   LONG
any   LONG
fnd   LONG
  code
  pWd.free()
  ws = pS.WordStartPosition(pPos, true)
  we = pS.WordEndPosition(pPos, true)
  loop k = ws to we - 1
    pWd.append(chr(band(pS.GetCharAt(k), 255)))
  end
  if ~pWd._DataEnd or pWd._DataEnd > size(nmU) then return 0.
  nmU = upper(pWd.getValue())
  ln = pS.LineFromPosition(pPos) + 1
  if pLn > 0 then ln = pLn.               ! a name in the After view: the source line its line came from
  if ws > 0 and pS.GetCharAt(ws - 1) = 46 ! <dot>: a field of the name before it
    we = ws - 1
    ws = pS.WordStartPosition(we, true)
    loop k = ws to we - 1
      hd.append(chr(band(pS.GetCharAt(k), 255)))
    end
    ! the whole dotted name, back to its first word: a row listed so and used on this line is the field
    chn.setValue(hd.getValue() & '.' & pWd.getValue())
    loop while hd._DataEnd and ws > 0 and pS.GetCharAt(ws - 1) = 46
      we = ws - 1
      ws = pS.WordStartPosition(we, true)
      if ws >= we then break.
      seg.free()
      loop k = ws to we - 1
        seg.append(chr(band(pS.GetCharAt(k), 255)))
      end
      chn.prepend(seg.getValue() & '.')
    end
    if hd._DataEnd and chn._DataEnd <= size(chnU)
      chnU = upper(chn.getValue())
      loop k = 1 to records(SciDeclQ)
        get(SciDeclQ, k)
        if errorcode() then break.
        if sdq:uln = ln and sdq:nmU = chnU then return k.
      end
    end
    if hd._DataEnd
      k = SciFieldRow(hd.getValue(), ln, 1)
      if k then hl = sdq:dln ; hf = sdq:file.
    end
    k = 0
    loop
      k = SciFieldRow(pWd.getValue(), ln, k + 1)
      if ~k then break.
      if ~any then any = k.
      if ~pre and sdq:nmU <> nmU then pre = k.
      if hl and sdq:file = hf and sdq:dln > hl
        if ~fnd or sdq:dln < best then fnd = k ; best = sdq:dln.
      end
    end
    if ~fnd then fnd = pre.
    if ~fnd then fnd = any.
    if fnd then return fnd.
  end
  loop k = 1 to records(SciDeclQ)
    get(SciDeclQ, k)
    if errorcode() then break.
    if sdq:nmU <> nmU then cycle.
    if ~fnd then fnd = k.
    if sdq:uln = ln
      fnd = k
      break
    end
  end
  return fnd

! ------------------------------------------------------------------------------------
! Ctrl+click on a name: the caret to its declaration - SciLook finds it. One in another file is named in
! the window's title, and opens in the viewer.
SciClick PROCEDURE(BYTE pView)
hp    LONG
hm    LONG
fnd   LONG,AUTO
wd    StringTheory
  code
  if ~Sci.GetWindowHandle() then return.
  if pView                                              ! a Ctrl+click in the After view: the name there, looked up on the
    if ~aftOn or ~Aft.GetWindowHandle() then return.    !   source line its line came from; the editor goes to the declaration
    Aft.GetHotSpot(hp, hm)
    if ~band(hm, SCMOD_CTRL) then return.
    get(PvAftQ, Aft.LineFromPosition(hp) + 1)
    if errorcode() or aq:bln < 1 then return.
    fnd = SciLook(Aft, hp, wd, aq:bln)
  else
    Sci.GetHotSpot(hp, hm)
    if ~band(hm, SCMOD_CTRL) then return.
    fnd = SciLook(Sci, hp, wd, 0)
  end
  if ~wd._DataEnd then return.
  if ~fnd
    0{PROP:Text} = clip(sciTitle) & ' - ' & wd.getValue() & ': no declaration the cross-reference knows'
    return
  end
  get(SciDeclQ, fnd)
  if pView then Aft.TakeClick() else Sci.TakeClick(). ! the second press of a double-click is no click of its own
  if sdq:file
    0{PROP:Text} = clip(sciTitle) & ' - ' & wd.getValue() & ' is declared in ' & clip(sdq:file) & ', line ' & sdq:dln
    ViewerGo(sdq:file, sdq:dln, '', 0)
    return
  end
  0{PROP:Text} = clip(sciTitle)
  if sciJump and sciJump = sdq:dln then return.       ! the second click of a double-click: that jump is on its way
  SciStep(sdq:dln)
  sciJump = sdq:dln                                   ! made once the mouse button is up - the editor puts
  0{PROP:Timer} = 10                                  !   its caret where the click was when it is released

! ------------------------------------------------------------------------------------
! the editor goes to source line pLn: the line its caret is on, then that one, are kept, so Back returns. A jump to the
! line the caret is on already is no step: Alt+Left would seem to do nothing.
SciStep PROCEDURE(LONG pLn)
cur   LONG,AUTO
  code
  cur = Sci.LineFromPosition(Sci.GetCurrentPos()) + 1
  if sciBackN
    get(SciBackQ, sciBackN)
    if ~errorcode() then sbk:ln = cur ; put(SciBackQ).
  end
  if cur = pLn then return.
  if ~sciBackN
    sbk:ln = cur ; add(SciBackQ)
    sciBackN = 1
  end
  loop while records(SciBackQ) > sciBackN
    get(SciBackQ, records(SciBackQ))
    delete(SciBackQ)
  end
  sbk:ln = pLn ; add(SciBackQ)
  sciBackN = records(SciBackQ)

! ------------------------------------------------------------------------------------
! Alt+Left (pDir -1) and Alt+Right (1): back and forward through the declarations gone to
SciBack PROCEDURE(LONG pDir)
  code
  if ~sciBackN then return.
  if sciBackN + pDir < 1 or sciBackN + pDir > records(SciBackQ) then return.
  sciBackN += pDir
  get(SciBackQ, sciBackN)
  if ~errorcode() then JumpToLine(sbk:ln).

! ------------------------------------------------------------------------------------
! Ctrl+S: the text written to the file it was opened from. The first save after a file is opened keeps the
! file as it was read, as name.clw.bak beside it, before anything is written over; when that copy cannot be made
! nothing is saved. A file that is no longer what VitStyle read from it, or last wrote to it, has been
! changed by another program: the user is asked before it is written over. It is the bytes that are
! compared, not a date, and after each save the bytes written are the ones remembered - so a save of
! VitStyle's own never brings the question. Text not opened from a file - the demo, a paste - has nowhere to go.
SciSave PROCEDURE()
t    &CSTRING
n    LONG,AUTO
dn   LONG,AUTO
st   StringTheory
dk   StringTheory
  code
  if ~sciOn or ~Sci.GetWindowHandle() then return.
  if ~sciFile
    message('This text was not opened from a file, so there is nowhere to save it.', 'VitStyle', ICON:Exclamation)
    return
  end
  SciTyped()                                                          ! the preview has the text that is saved: no typing pause is left to take the title's word away
  if exists(sciFile)                                                  ! is it still the file VitStyle read, or wrote last?
    dn = -1
    if dk.LoadFile(sciFile)
      dn = dk._DataEnd
    elsif ~dk.winErrorCode and FileNoBytes(sciFile)                   ! 0 bytes is empty, not unreadable
      dn = 0
    end
    if dn < 0
      if message(sciFile & ' could not be read to see whether it has been changed on disk since VitStyle read it or'     & |
                 ' last saved it - another program may have it open.||' & dk.LastError & '||Save the text in the editor' & |
                 ' over it anyway?', 'VitStyle', ICON:Exclamation, 'Save|Cancel', 2) <> 1
        return
      end
    elsif dn <> sciDisk._DataEnd or (dn and dk.valuePtr[1 : dn] <> sciDisk.valuePtr[1 : dn])
      if message(sciFile & ' has been changed on disk since VitStyle read it or last saved it - by another program, or by a batch run.' & |
                 '||Overwrite it with the text in the editor? What is on disk now is then lost.', 'VitStyle', ICON:Exclamation, 'Overwrite|Cancel', 2) <> 1
        return
      end
    end
    dk.free()
  end
  ! the file as it was read, kept before it is ever written over
  if ~sciBak
    if ~sciDisk.SaveFile(sciFile & '.bak')
      message('Could not keep the file as it was opened, as ' & sciFile & '.bak, so nothing is saved.' & |
              '||' & sciDisk.LastError, 'VitStyle', ICON:Exclamation)
      return
    end
    sciBak = 1
  end
  n = Sci.GetLength()
  t &= new CSTRING(n + 1)
  Sci.GetText(n + 1, t)
  ! a NUL byte in the text: it was read short, and is never written
  if len(t) <> n
    dispose(t)
    message('The text holds a NUL byte - a character of value 0 - and only the text before it could be written.' & |
            '||Nothing is saved. Remove that character, then save again.', 'VitStyle', ICON:Exclamation)
    return
  end
  if n then st.setValue(t).
  dispose(t)
  if ~SaveReplacing(st, sciFile)                                      ! a write that fails part-way leaves the file as it was
    message('Could not save ' & sciFile & '||' & st.LastError, 'VitStyle', ICON:Exclamation)
    return
  end
  ! what is on disk now, for the next save to compare
  if n then sciDisk.setValue(st) else sciDisk.free().
  Sci.SetSavePoint()
  0{PROP:Text} = clip(sciTitle) & ' - saved ' & sciFile

! ------------------------------------------------------------------------------------
! 1 = the text may go - the window may close, or another source may take its place: there are no changes, or
! they were saved, or they are to be left. Changes to a file are asked about with Yes, No and Cancel. Text that
! has no file - the demo, a paste - cannot be saved: when it holds typing, the question is whether to discard it.
SciMayClose PROCEDURE()
ed    BYTE,AUTO
  code
  ed = choose(sciOn and Sci.GetWindowHandle() and Sci.GetModify())
  if ~sciFile
    if ~ed and ~sciTyped then return 1.
    if message('This text was not opened from a file, so it cannot be saved.||Discard the changes?', 'VitStyle', ICON:Question, BUTTON:Yes + BUTTON:Cancel, BUTTON:Cancel) = BUTTON:Yes then return 1.
    return 0
  end
  if ~ed then return 1.
  case message('Save the changes to ' & sciFile & '?', 'VitStyle', ICON:Question, BUTTON:Yes + BUTTON:No + BUTTON:Cancel, BUTTON:Yes)
  of BUTTON:Yes
    SciSave()
    return choose(~Sci.GetModify())
  of BUTTON:No
    return 1
  end
  return 0

! ------------------------------------------------------------------------------------
! the editor made over ?BeforeSci when SciLexer.dll is there, and the Edit source button shown. The window
! opens with the Before list; the button puts the editor in its place. Without the DLL there is no button.
SciInit PROCEDURE()
  code
  if Sci.Init(W, ?BeforeSci, 1001) <> Level:Benign
    hide(?BeforeSci)
    hide(?AfterSci)
    return
  end
  sciHas = 1
  unhide(?SciBtn)
  SciSetWinLong(?BeforeSci{PROP:Handle}, -16, bor(SciGetWinLong(?BeforeSci{PROP:Handle}, -16), 04000000h)) ! WS_CLIPSIBLINGS: the TEXT under it never paints over it
  if Aft.Init(W, ?AfterSci, 1003) <> Level:Benign ! the After view: without it the editor still works,
    hide(?AfterSci)                               !   and the After pane stays the list
    return
  end
  aftHas = 1
  SciSetWinLong(?AfterSci{PROP:Handle}, -16, bor(SciGetWinLong(?AfterSci{PROP:Handle}, -16), 04000000h)) ! WS_CLIPSIBLINGS, as for the editor

! ------------------------------------------------------------------------------------
! the After view dressed as the editor is, read-only and out of sight until Edit source shows it. Its window is
! made at the window's first event; when it was not, the After pane stays the list.
AftSetup PROCEDURE()
  code
  if ~aftHas then return.
  if ~Aft.GetWindowHandle()
    aftHas = 0
    hide(?AfterSci)
    return
  end
  SciStyle(Aft)
  Aft.SetReadOnly(true)
  ! margin 1 as the editor's, for the checks' marks; it takes no clicks: a click there puts the caret on the line
  Aft.SetMarginTypeN(1, SC_MARGIN_SYMBOL)
  Aft.SetMarginWidthN(1, 16)
  Aft.SetMarginMaskN(1, BM:Mask)
  ! the caret line: a grey over the line's own fill, so a changed line under the caret still shows its colour,
  !   darker; drawn while the editor has the keyboard too, since the view follows the editor
  Aft.SetCaretLineVisible(true)
  Aft.SetCaretLineBack(0808080h)
  Aft.SetCaretLineBackAlpha(60)
  Aft.SetCaretLineVisibleAlways(true)
  Aft.SetHide(true)
  hide(?AfterSci)

! ------------------------------------------------------------------------------------
! after a preview run, with the view showing: the transformed text, whole - no line cut short and no '>' - read-only,
! with the same lines on screen as before. Line i of the view is After row i; when the two disagree the title says
! so and the view's marks are left off. A text the view holds already is not set again.
AftFill PROCEDURE(StringTheory pOut)
top   LONG,AUTO
n     LONG,AUTO
  code
  if ~aftOn or ~Aft.GetWindowHandle() then return.
  if pOut.findByte(0) then return.                       ! a NUL byte: the editor stops next, and the view with it  ! <null>
  if aftTxt &= NULL or len(aftTxt) <> pOut._DataEnd or (pOut._DataEnd and aftTxt <> pOut.getValue())
    top = choose(~sciLoad, Aft.GetFirstVisibleLine(), 0) ! a source just loaded starts at its top
    if not aftTxt &= NULL then dispose(aftTxt).
    aftTxt &= new CSTRING(pOut._DataEnd + 1)
    if pOut._DataEnd then aftTxt = pOut.getValue() else aftTxt = ''.
    Aft.SetReadOnly(false)
    Aft.SetText(aftTxt)
    Aft.EmptyUndoBuffer()
    Aft.SetReadOnly(true)
    Aft.SetFirstVisibleLine(top)
  end
  n = Aft.GetLineCount()
  if pOut._DataEnd and n <> records(PvAftQ)
    aftBad = 1
    0{PROP:Text} = clip(sciTitle) & ' - the After view shows ' & n & ' lines for ' & records(PvAftQ) & ' After rows: its marks are left off'
  elsif aftBad
    aftBad = 0
    SciPlain()
  end
  AftMarks()

! ------------------------------------------------------------------------------------
! the After view's changed lines, as the After list shows them: each filled with its block's change colour, and a
! dot of that colour, darker, in the margin beside the code. Left off when the view's lines are not the rows.
AftMarks PROCEDURE()
i   LONG,AUTO
mh  LONG,AUTO
  code
  if ~aftOn or ~Aft.GetWindowHandle() then return.
  Aft.MarkerDeleteAll(1)
  Aft.MarkerDeleteAll(2)
  Aft.MarkerDefine(1, SC_MARK_BACKGROUND)
  Aft.MarkerDefine(2, SC_MARK_BACKGROUND)
  Aft.MarkerSetBack(1, chgColor)
  Aft.MarkerSetBack(2, chgColor2)
  AmSetup(Aft)
  if aftBad then return.
  loop i = 1 to records(PvAftQ)
    get(PvAftQ, i)
    if errorcode() then break.
    if aq:txt[1] <> '>' then cycle.
    mh = Aft.MarkerAdd(i - 1, choose(aq:txtBg <> chgColor, 2, 1))
    mh = Aft.MarkerAdd(i - 1, choose(aq:txtBg <> chgColor, AM:ChgB, AM:ChgA))
  end

! ------------------------------------------------------------------------------------
! a control's changed-line dots, none placed yet: a circle of each change colour, darker, in margin 2 - right of the
! line numbers and of the checks' marks - which holds nothing else and takes no clicks
AmSetup PROCEDURE(VitSciControl pS)
  code
  pS.MarkerDeleteAll(AM:ChgA)
  pS.MarkerDeleteAll(AM:ChgB)
  pS.MarkerDefine(AM:ChgA, SC_MARK_CIRCLE)
  pS.MarkerSetBack(AM:ChgA, DarkenColor(chgColor))
  pS.MarkerSetFore(AM:ChgA, DarkenColor(DarkenColor(chgColor)))
  pS.MarkerDefine(AM:ChgB, SC_MARK_CIRCLE)
  pS.MarkerSetBack(AM:ChgB, DarkenColor(chgColor2))
  pS.MarkerSetFore(AM:ChgB, DarkenColor(DarkenColor(chgColor2)))
  pS.SetMarginTypeN(2, SC_MARGIN_SYMBOL)
  pS.SetMarginWidthN(2, 12)
  pS.SetMarginMaskN(2, AM:Mask)
  pS.SetMarginSensitiveN(2, false)

! ------------------------------------------------------------------------------------
! the After view to After line pA: its caret to the start of the line, and the line on the same row of the screen as
! the editor's caret line, so the two read side by side. The keyboard stays where it is. Where both panes now stand
! is noted, so the scrolls this makes are not passed back.
AftShow PROCEDURE(LONG pA)
cRow  LONG,AUTO ! the screen row of the editor's caret line, 0 = the top one
  code
  if ~aftOn or ~Aft.GetWindowHandle() or pA < 1 then return.
  progAft = pA
  cRow = Sci.LineFromPosition(Sci.GetCurrentPos()) - Sci.GetFirstVisibleLine()
  if cRow < 0 or cRow >= Sci.LinesOnScreen() then cRow = 0. ! the caret line is off the screen: the line at the top
  Aft.GotoLine(pA - 1)
  if pA - 1 - cRow > 0 then Aft.SetFirstVisibleLine(pA - 1 - cRow) else Aft.SetFirstVisibleLine(0).
  scrAft = Aft.GetFirstVisibleLine()
  scrBef = Sci.GetFirstVisibleLine()

! ------------------------------------------------------------------------------------
! the caret moved in the After view - a click, an arrow key, Page Up or Down: the editor to the source line aligned
! with it. A line the view was put on by the program is its own echo and is not passed back.
AftCaret PROCEDURE()
ln  LONG,AUTO
  code
  if ~aftOn or ~Aft.GetWindowHandle() or ~syncOn or syncLock then return.
  ln = Aft.LineFromPosition(Aft.GetCurrentPos()) + 1
  if ln = progAft or ln > records(PvAftQ) then return.
  syncLock = 1
  progAft = ln
  ?AfterList{PROP:Selected} = ln                                     ! the list behind the view keeps the row, for when it shows again
  SyncPanes(2)                                                       ! the editor to the row's source line (SciGoto)
  scrAft = Aft.GetFirstVisibleLine()
  scrBef = Sci.GetFirstVisibleLine()
  syncLock = 0

! ------------------------------------------------------------------------------------
! the TEXT under the After view was selected: the keyboard goes on to the view
AftFocus PROCEDURE()
  code
  if ~aftOn or ~Aft.GetWindowHandle() then return.
  if SciWinGetFocus() <> Aft.GetWindowHandle() then SciWinFocus(Aft.GetWindowHandle()).

! ------------------------------------------------------------------------------------
! the After view took the keyboard: the TEXT under it becomes the window's field too
AftKeys PROCEDURE()
  code
  if ~aftOn then return.
  if focus() <> ?AfterSci then select(?AfterSci).

! ------------------------------------------------------------------------------------
! one pane scrolled - the mouse wheel, the scroll bar, Page Up or Down, a jump: the other pane's first line on
! screen becomes the line aligned with this pane's first line, through the same line map the caret sync uses (the
! two panes do not have the same lines). pWhich 1 = the editor scrolled, 2 = the After view. A first line that is
! the one last noted is our own echo, or a caret sync that has placed both panes already, and is not passed on.
SciScroll PROCEDURE(BYTE pWhich)
t   LONG,AUTO   ! the scrolled pane's first visible line, 0-based
o   LONG,AUTO   ! the other pane's line aligned with it, 1-based; 0 = none
  code
  if ~aftOn or ~Aft.GetWindowHandle() or ~Sci.GetWindowHandle() or ~syncOn or scrLock then return.
  o = 0
  if pWhich = 1
    t = Sci.GetFirstVisibleLine()
    if t = scrBef then return.
    scrBef = t
    if t + 1 <= records(PvBefQ)
      get(PvBefQ, t + 1)
      if ~errorcode() then o = bq:aln.
    end
    if o < 1 or o > records(PvAftQ) then return.
    scrLock = 1
    if Aft.GetFirstVisibleLine() <> o - 1 then Aft.SetFirstVisibleLine(o - 1).
    scrAft = Aft.GetFirstVisibleLine()
  else
    t = Aft.GetFirstVisibleLine()
    if t = scrAft then return.
    scrAft = t
    if t + 1 <= records(PvAftQ)
      get(PvAftQ, t + 1)
      if ~errorcode() then o = aq:bln.
    end
    if o < 1 or o > records(PvBefQ) then return.
    scrLock = 1
    if Sci.GetFirstVisibleLine() <> o - 1 then Sci.SetFirstVisibleLine(o - 1).
    scrBef = Sci.GetFirstVisibleLine()
  end
  scrLock = 0

! ------------------------------------------------------------------------------------
! the Edit source button. On: the editor takes the Before list's place, with the source the preview has
! and the caret on the line the list had selected. Off: text just typed reaches the preview first, unsaved
! changes are asked about - No opens the file again as it is on disk - and the list shows again. Text that
! has no file is not asked about here: it stays, as typed, in the list, and is asked about when it is replaced.
SciToggle PROCEDURE()
ln   LONG,AUTO
bk   BYTE,AUTO
  code
  if ~sciHas or ~Sci.GetWindowHandle() then return.
  if sciOn
    0{PROP:Timer} = 0
    SciTyped()
    ln = Sci.LineFromPosition(Sci.GetCurrentPos()) + 1
    if ~sciFile
      if sciNul                                                                          ! SciTyped could not take the text: stopping now would lose what was typed
        message('The text holds a NUL byte - a character of value 0 - and only the text before it could be kept.' & |
                '||Editing goes on. Remove that character - Ctrl+Z takes back what was typed last - then stop editing again.', 'VitStyle', ICON:Exclamation)
        SciWinFocus(Sci.GetWindowHandle())
        return
      end
      if Sci.GetModify() then sciTyped = 1.
    elsif ~SciMayClose()
      SciWinFocus(Sci.GetWindowHandle())
      return
    end
    bk = sciBak
    SciOff()
    if sciFile and Sci.GetModify()
      srcBuf.setValue(sciDisk)                                                           ! the refused text goes, also when the file cannot be read again
      sciLoad = 0
      LoadSourceFile(sciFile)
      if ~sciLoad then RefreshPreview().                                                 ! it could not be read: the lists show the text put back
      sciBak = bk
    end
    JumpToLine(ln)
    select(?BeforeList)
  else
    if srcBuf.findByte(0)                                                                ! <null>
      message('This source holds a NUL byte - a character of value 0. The editor would show, and save, only the text before it, so it is not turned on.' & |
              '||The Before list shows the whole source.', 'VitStyle', ICON:Exclamation)
      return
    end
    ln = choice(?BeforeList)
    sciOn = 1
    hide(?BeforeList)
    unhide(?BeforeSci)
    unhide(?SciWideBtn)
    Sci.SetHide(false)
    Sci.TakeSized()
    if aftHas and Aft.GetWindowHandle()                                                  ! the After view in the After list's place: both panes alike
      aftOn = 1
      hide(?AfterList)
      unhide(?AfterSci)
      Aft.SetHide(false)
      Aft.TakeSized()
    end
    ?SciBtn{PROP:Text} = 'Stop &editing'
    sciLoad = 1
    SciPlain()
    RefreshPreview()
    if sciLoad then SciShow().                                                           ! an empty source runs no preview: the editor takes it here
    if ln then JumpToLine(ln).
    select(?BeforeSci)
  end

! ------------------------------------------------------------------------------------
! the editor out of sight and the Before list in its place again. Nothing is asked and nothing is read from
! the editor: the callers do that first, when it is wanted.
SciOff PROCEDURE()
  code
  0{PROP:Timer} = 0
  sciJump = 0
  sciOn = 0
  sciNul = 0
  SciPlain()
  if fndUp then fndUp = 0 ; SciFindLay().
  Sci.SetHide(true)
  hide(?BeforeSci)
  unhide(?BeforeList)
  if aftOn    ! the After list back, on the row it kept
    aftOn = 0
    fndIn = 1
    aftBad = 0
    Aft.SetHide(true)
    hide(?AfterSci)
    unhide(?AfterList)
  end
  ?SciBtn{PROP:Text} = '&Edit source'
  if sciWide then sciWide = 2 ; SciWide().
  hide(?SciWideBtn)

! ------------------------------------------------------------------------------------
! the window's title with no message after it. A message the editor puts in the title - saved, a name with no
! declaration, a name declared in another file, a file not found, a search with no match, a NUL byte - goes
! when the next action makes it untrue: another source is loaded, the text is typed into, the editor is
! turned on or off, a Names row is looked up, a search finds its text, the NUL byte is removed. Before the
! window is open there is no title to set.
SciPlain PROCEDURE()
  code
  if sciTitle then 0{PROP:Text} = clip(sciTitle).

! ------------------------------------------------------------------------------------
! the Wide button, shown while the editor is, goes round three widths: the editor in the Before pane's place;
! over the After pane's room too; and across the whole window, the left column - ?PROMPT1 to ?EffList, none of
! them ever hidden otherwise - out of sight as well. Then back to the first.
SciWide PROCEDURE()
  code
  if ~sciHas then return.
  sciWide += 1
  if sciWide > 2 then sciWide = 0.
  case sciWide
  of 0
    unhide(?PROMPT1, ?EffList)
    if aftOn
      unhide(?AfterSci)
      Aft.SetHide(false)
    else
      unhide(?AfterList)
    end
    unhide(?AfterHdr)
    ?SciWideBtn{PROP:Text} = '&Wide'
  of 1
    hide(?AfterList)
    if aftOn then hide(?AfterSci) ; Aft.SetHide(true).
    if fndIn = 2 then fndIn = 1. ! the find row searches what can be seen: the editor
    hide(?AfterHdr)
    ?SciWideBtn{PROP:Text} = 'Full &width'
  of 2
    hide(?PROMPT1, ?EffList)
    ?SciWideBtn{PROP:Text} = 'Normal'
  end
  ResizeControls()
  Sci.TakeSized()
  if aftOn then Aft.TakeSized().

! ====================================================================================
! The viewer: a second window, on its own thread, that shows another file read-only at a declaration -
! where a Ctrl+click in the editor, or a double-click in the Names list, leads to a name this file does
! not declare. One window, used again for every such jump; Alt+Left and Alt+Right go back and forward
! through all it has shown, and a view gone back to is the view that was left: the same text, the same
! lines on screen, the caret and the selection where they were.
!
! The engine runs on the main thread only. The viewer's thread has its own window, its own control and
! its own rows of the cross-reference (SciDeclQ is one a thread), and is handed everything else: a
! VwMsgT made by one thread and taken by the other, which then owns it - nothing is shared. Who owns a
! message, and who disposes it, is set out above the Viewer procedure.
! ------------------------------------------------------------------------------------
! pFile, as the cross-reference names it, read and given to the viewer at line pLine. pFrom is the file
! whose cross-reference named it - blank for the file VitStyle shows - and pSeq the reading of it the viewer
! shows. pSeq -1: pFile is the path itself, to be read as it is.
ViewerGo PROCEDURE(STRING pFile, LONG pLine, STRING pFrom, LONG pSeq)
m     &VwMsgT
st    StringTheory
ob    StringTheory
lg    StringTheory
fl    StringTheory
dir   CSTRING(261)
pth   CSTRING(261),AUTO
k     LONG,AUTO
known LONG ! 1 = pth is where the file was read from: no folder is tried
  code
  if ~sciHas or ~pFile then return.
  if ~pFrom and ~ViewerUp() then free(VwIncQ).                  ! no viewer: nothing it showed can ask again
  m &= new VwMsgT
  m.line = pLine
  dir = choose(~pFrom, sciFile, clip(pFrom))
  loop k = len(dir) to 1 by -1
    if dir[k] = '\' or dir[k] = '/' then break.
  end
  dir = sub(dir, 1, k)
  pth = clip(pFile)
  if pSeq < 0
    known = 1
  elsif ~pFrom                                          ! an INCLUDEd file: where the cross-reference read it from
    loop k = 1 to records(eng.xrefIncs)
      get(eng.xrefIncs, k)
      if errorcode() then break.
      if eng.xrefIncs.nameU <> upper(pFile) then cycle.
      if len(clip(eng.xrefIncs.path)) <= 260 and exists(clip(eng.xrefIncs.path)) then pth = clip(eng.xrefIncs.path) ; known = 1.
      break
    end
  else                                                  ! named by the file the viewer shows: that file's own INCLUDE list
    vwi:seq = pSeq
    vwi:nameU = upper(pFile)
    get(VwIncQ, vwi:seq, vwi:nameU)
    if ~errorcode()
      if len(clip(vwi:path)) <= 260 and exists(clip(vwi:path)) then pth = clip(vwi:path) ; known = 1.
    end
  end
  if ~pFrom and ~known and eng.progShown and upper(fl.FileNameOnly(clip(eng.progShown), true)) = upper(pth)
    pth = clip(eng.progShown)
    known = exists(pth)
  end
  if ~known and dir and exists(dir & pth) then pth = dir & pth. ! the folder of the file shown first, then the working folder
  if ~exists(pth)
    m.err = clip(pFile) & ' was not found'
  elsif ~st.LoadFile(pth) and (st.winErrorCode or ~FileNoBytes(pth))
    m.err = 'Could not open ' & pth
  elsif st.findByte(0)                                          ! <null>
    m.err = pth & ' holds a NUL byte and cannot be shown'
  else
    m.path = pth
    m.txt &= new CSTRING(st._DataEnd + 1)
    if st._DataEnd then m.txt = st.getValue() else m.txt = ''.
    if ~vwEngOk
      vwEng.Init(rl)
      vwEng.progressFn = ''
      vwEngOk = 1
    end
    vwEng.xref = 1
    vwEng.previewFile = pth
    vwEng.xrefOut.free()
    if st._DataEnd then vwEng.TransformText(st, ob, lg) else free(vwEng.xrefIncs).
    ! this reading's INCLUDE list, kept: a jump from it later looks there. The viewer keeps an earlier text of a
    ! changed file, and a jump from that one looks in the list of its own reading
    vwSeq += 1
    m.seq = vwSeq
    loop k = 1 to records(vwEng.xrefIncs)
      get(vwEng.xrefIncs, k)
      if errorcode() then break.
      vwi:seq = vwSeq
      vwi:nameU = vwEng.xrefIncs.nameU
      get(VwIncQ, vwi:seq, vwi:nameU)
      if errorcode()
        vwi:seq = vwSeq
        vwi:nameU = vwEng.xrefIncs.nameU
        vwi:path = vwEng.xrefIncs.path
        add(VwIncQ, vwi:seq, vwi:nameU)
      else
        vwi:path = vwEng.xrefIncs.path
        put(VwIncQ)
      end
    end
    if st._DataEnd and vwEng.progAsked and vwEng.progOk         ! a MEMBER file: the program module it names, as it was read
      vwi:seq = vwSeq
      vwi:nameU = upper(fl.FileNameOnly(clip(vwEng.progShown), true))
      get(VwIncQ, vwi:seq, vwi:nameU)
      if errorcode()
        vwi:seq = vwSeq
        vwi:nameU = upper(fl.FileNameOnly(clip(vwEng.progShown), true))
        vwi:path = vwEng.progShown
        add(VwIncQ, vwi:seq, vwi:nameU)
      end
    end
    m.xrf &= new CSTRING(vwEng.xrefOut._DataEnd + 1)
    if vwEng.xrefOut._DataEnd then m.xrf = vwEng.xrefOut.getValue() else m.xrf = ''.
  end
  if ViewerUp()
    VwPut(VW:Show, address(m))
    notify(VW:Show, vwThread)
    return
  end
  if m.err
    0{PROP:Text} = clip(sciTitle) & ' - ' & m.err
    dispose(m)
    return
  end
  if vwW < 1                                                    ! never shown: the right half of this window, inside the screen
    vwW = 0{PROP:Width} / 2 - 6
    vwH = 0{PROP:Height} - 24
    vwX = 0{PROP:Xpos} + 0{PROP:Width} / 2
    vwY = 0{PROP:Ypos} + 4
    if vwY < 4 then vwY = 4.
  end
  vwOwn = W{PROP:Handle}
  ! being made: ViewerUp says yes until the viewer puts its window there
  SciSetProp(vwOwn, vwProp, 1)
  ! in its box before the thread is started: the viewer takes it as it starts
  VwPut(VW:Show, address(m))
  ! twice the main thread's stack: a Regex search calls itself deeply
  vwThread = start(Viewer, 2097152)
  if ~vwThread then SciRemoveProp(vwOwn, vwProp).

! ------------------------------------------------------------------------------------
! 1 = the viewer's window is there to be told something, or is being made. The viewer says that it has closed by
! NOTIFY, and that word is lost when it arrives while another window of this thread has the events - the
! Workbench, a message. So Windows is asked about the window itself: the viewer leaves its handle as the
! property vwProp of the main window and takes it away as it closes.
ViewerUp PROCEDURE()
h     UNSIGNED,AUTO
  code
  if ~vwThread then return 0.
  h = SciGetProp(W{PROP:Handle}, vwProp)
  if h = 1 then return 1.
  if h
    if SciIsWindow(h) then return 1.
    SciRemoveProp(W{PROP:Handle}, vwProp)
  end
  vwThread = 0
  return 0

! ------------------------------------------------------------------------------------
! word from the viewer: a file it wants, or that it has closed
ViewerNote PROCEDURE()
cd    UNSIGNED ! no AUTO: may be read before it is set
th    SIGNED   ! no AUTO: may be read before it is set
pa    LONG     ! no AUTO: may be read before it is set
m     &VwMsgT
  code
  if ~notification(cd, th, pa) then return.
  case cd
  of VW:Need   orof VW:Moved
    ! the place box on either; a file wanted only on its own word - a Need whose word was lost is never
    ! carried out at a later move (VwPut disposes it when the next one comes)
    pa = VwTake(VW:Moved)
    if pa
      m &= (pa)
      vwX = m.x
      vwY = m.y
      vwW = m.w
      vwH = m.h
      VwFree(pa)
    end
    pa = choose(cd = VW:Need, VwTake(VW:Need), 0)
    if pa
      m &= (pa)
      ViewerGo(m.path, m.line, m.from, m.seq)
      VwFree(pa)
    end
  of VW:Closed ! a viewer has closed - another may be open by now
    if ~ViewerUp() then SaveUiPrefs().
  end

! ------------------------------------------------------------------------------------
! a VwMsgT, by its address, into the box of its kind, for the other thread to take. One that still waits
! there was never taken: it is disposed, and the newer one has its place. Once the main thread is ending
! nothing is kept: the message is disposed at once.
VwPut PROCEDURE(LONG pKind, LONG pMsg)
old   LONG,AUTO
  code
  vwLock.Wait()
  if vwQuit
    old = pMsg
  else
    old = vwBox[pKind]
    vwBox[pKind] = pMsg
  end
  vwLock.Release()
  VwFree(old)

! ------------------------------------------------------------------------------------
! the VwMsgT that waits in a box, by its address; the box is then empty and the caller owns the message.
! 0 = none waits.
VwTake PROCEDURE(LONG pKind)
a     LONG,AUTO
  code
  vwLock.Wait()
  a = vwBox[pKind]
  vwBox[pKind] = 0
  vwLock.Release()
  return a

! ------------------------------------------------------------------------------------
! a VwMsgT disposed, by its address, with the text and the cross-reference it holds; 0 = there is none
VwFree PROCEDURE(LONG pMsg)
m     &VwMsgT
  code
  if ~pMsg then return.
  m &= (pMsg)
  dispose(m.txt)
  dispose(m.xrf)
  dispose(m)

! ------------------------------------------------------------------------------------
! the main thread is ending. What the boxes hold is disposed - where the viewer's window was last is read
! first, for the next run - and from now on VwPut keeps nothing. The lock itself is left: the viewer's
! thread may still be closing.
VwEnd PROCEDURE()
k     LONG,AUTO
pa    LONG,AUTO
a     LONG,DIM(4)
m     &VwMsgT
  code
  vwLock.Wait()
  vwQuit = 1
  loop k = 1 to 4
    a[k] = vwBox[k]
    vwBox[k] = 0
  end
  vwLock.Release()
  pa = a[VW:Moved]
  if pa
    m &= (pa)
    vwX = m.x
    vwY = m.y
    vwW = m.w
    vwH = m.h
  end
  loop k = 1 to 4
    VwFree(a[k])
  end

! ------------------------------------------------------------------------------------
! a double-click on a Names row whose name another file declares: that file, in the viewer
NameOther PROCEDURE()
j     LONG,AUTO
p     LONG,AUTO
r     CSTRING(256)
  code
  j = 0
  loop  ! the last one of the row: a name may end in the word
    p = instring('declared  ', nq:txt, 1, j + 1)
    if ~p then break.
    j = p
  end
  p = 0
  if ~j then return.
  r = clip(sub(nq:txt, j + 10, 255))
  loop j = 1 to len(r)
    if r[j] = ':' then p = j.
  end
  if p < 2 or p = len(r) then return.
  SciPlain()
  ViewerGo(sub(r, 1, p - 1), sub(r, p + 1, len(r) - p), '', 0)

! ------------------------------------------------------------------------------------
! Who owns a VwMsgT. The thread that sends a message makes it with NEW. It is never handed over by its
! address in a NOTIFY, because a NOTIFY can be lost: the other thread has gone, or a message box or the
! Workbench has its events. The sender puts the message in the box of its kind (VwPut) and then sends a
! NOTIFY that carries nothing; the receiver takes what the box holds (VwTake). A box is looked in and
! changed under vwLock only, so a message is in one place at a time:
!
!   with the sender, from NEW to VwPut         - no other thread knows of it
!   in the box, from VwPut to VwTake           - neither thread uses it
!   with the receiver, from VwTake to DISPOSE  - the sender has let go of it
!
! Each message is disposed once, by whoever has it last:
!
!   VW:Show   ViewerGo makes it, on the main thread. The viewer takes it as it starts, at its window's first
!             event and at each NOTIFY, and Take disposes it; its text and cross-reference go into FilesQ,
!             which the viewer disposes as it closes. One taken before the window is made waits in m: a
!             newer one takes its place and the older is disposed; one still in m as the viewer closes is
!             disposed there.
!   VW:Need   The viewer's Click makes it. ViewerNote, on the main thread, takes it and disposes it when
!             ViewerGo has read the file it names.
!   VW:Moved  The viewer makes it when its window is moved or sized. ViewerNote takes it and disposes it.
!
! A message that nobody takes stays in its box: the viewer closed first, its thread could not be started,
! or the NOTIFY was lost. The next VwPut of that kind disposes it and puts the newer one in its place. As
! the main thread ends VwEnd disposes what the boxes hold, and after that VwPut disposes whatever it is
! given. The viewer never looks in the VW:Show box once its window is closing, so it cannot take a message
! meant for the viewer that is opened next.
! ------------------------------------------------------------------------------------
! the viewer's window and all it does. Its first VwMsgT waits in the VW:Show box as it starts; a NOTIFY says
! when another is there.
Viewer PROCEDURE()
m       &VwMsgT
mv      &VwMsgT
Vw      VitSciControl
st      StringTheory
wd      StringTheory
cur     LONG           ! the step of HistQ shown
shown   LONG           ! the row of FilesQ whose text the control holds
jmp     LONG           ! a Ctrl+click's line, gone to once the mouse button is up
jf      LONG           !   and the file it is in: the row of FilesQ shown then
dir     LONG
fi      LONG
ln      LONG
k       LONG,AUTO
cd      UNSIGNED,AUTO
th      SIGNED,AUTO
pa      LONG,AUTO
hp      LONG
hm      LONG
fvUp    BYTE           ! the find row is showing
fvTxt   STRING(200)    ! the text to find
fvZ     CSTRING(201)   ! the text to find, exactly as typed (FndBox)
fvW     LONG           ! the width of the find box
fvCase  BYTE
fvWord  BYTE
fvRx    BYTE
fvMsg   STRING(120)    ! what the last search said
fvDir   LONG
fvY     LONG
own     UNSIGNED,AUTO  ! the main window
FilesQ  QUEUE,PRE(vf)  ! every file shown, kept while the window is open
pathU     CSTRING(261)
path      CSTRING(261)
seq       LONG         ! the reading its cross-reference is from
txt       &CSTRING
xrf       &CSTRING     ! its cross-reference, as the engine wrote it
        END
HistQ   QUEUE,PRE(vh)  ! the steps Alt+Left and Alt+Right go through
file      LONG         ! a row of FilesQ
line      LONG         ! the line a new step goes to
top       LONG         ! once the step has been left: the first line on screen (-1 before)
pos       LONG         !   the caret
anchor    LONG         !   and where the selection starts
        END
VwWin WINDOW('VitStyle viewer'),AT(,,420,300),GRAY,SYSTEM,MAX,RESIZE,IMM,FONT('Segoe UI',9)
    TEXT,AT(0,0,420,300),USE(?VwSci)
    ! the find row, in the order Tab goes through it; the routine Lay places it
    PROMPT('Find'),AT(2,262),USE(?fvPrompt),HIDE
    ENTRY(@s200),AT(24,260,110,12),USE(fvTxt),IMM,HIDE,ALRT(EnterKey),ALRT(CtrlF),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    BUTTON('Next'),AT(176,260,28,12),USE(?fvNextBtn),HIDE,ALRT(CtrlF),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    BUTTON('Previous'),AT(136,260,38,12),USE(?fvPrevBtn),HIDE,ALRT(CtrlF),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    CHECK('Match case'),AT(2,274,50,12),USE(fvCase),HIDE,ALRT(CtrlF),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    CHECK('Whole word'),AT(54,274,52,12),USE(fvWord),HIDE,ALRT(CtrlF),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    CHECK('Regex'),AT(108,274,36,12),USE(fvRx),HIDE,ALRT(CtrlF),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    BUTTON('X'),AT(206,260,14,12),USE(?fvCloseBtn),HIDE,TIP('Close the find row - Esc'),ALRT(CtrlF),ALRT(F3Key),ALRT(ShiftF3),ALRT(EscKey)
    STRING(@s120),AT(2,288,416,10),USE(fvMsg),HIDE
  END
  code
  pa = VwTake(VW:Show)
  m &= (pa)
  own = vwOwn
  open(VwWin)
  SciSetProp(own, vwProp, 0{PROP:Handle})
  if vwW > 0
    0{PROP:Xpos} = vwX
    0{PROP:Ypos} = vwY
    0{PROP:Width} = vwW
    0{PROP:Height} = vwH
  end
  if ~SciMonitor(0{PROP:Handle}, 0) ! on no screen now - the one it was on has gone: where it can be seen
    0{PROP:Xpos} = 8
    0{PROP:Ypos} = 8
  end
  ?VwSci{PROP:Width} = 0{PROP:Width}
  ?VwSci{PROP:Height} = 0{PROP:Height}
  if Vw.Init(VwWin, ?VwSci, 1002) <> Level:Benign
    VwFree(pa)
    SciRemoveProp(own, vwProp)
    close(VwWin)
    notify(VW:Closed, 1)
    return
  end
  SciSetWinLong(?VwSci{PROP:Handle}, -16, bor(SciGetWinLong(?VwSci{PROP:Handle}, -16), 04000000h))
  accept
    Vw.TakeEvent()
    case event()
    of EVENT:OpenWindow
      if ~Vw.GetWindowHandle()      ! the control's window was not made: nothing can be shown
        if ~m &= NULL
          dispose(m.txt)
          dispose(m.xrf)
          dispose(m)
          m &= NULL
        end
        post(EVENT:CloseWindow)
        cycle
      end
      SciStyle(Vw)
      Vw.SetReadOnly(true)
      do Inbox                      ! a newer one may wait: its NOTIFY found no window to go to
      do Take
    of EVENT:Notify
      if notification(cd, th, pa) and cd = VW:Show then do Inbox.
    of SCIEV:Click
      if field() = ?VwSci and SciName(Vw) then do Click.
    of EVENT:Timer
      0{PROP:Timer} = 0
      if jmp then do Hop.
    of SCIEV:Back
      dir = -1
      do Back
    of SCIEV:Forward
      dir = 1
      do Back
    of SCIEV:Find
      do FindShow
    of SCIEV:FindNext
      fvDir = 1
      do FindGo
    of SCIEV:FindPrev
      fvDir = -1
      do FindGo
    of SCIEV:Esc
      do FindHide
    of EVENT:AlertKey               ! a key in the find row
      if field() >= ?fvPrompt and field() <= ?fvMsg
        if field() = ?fvTxt then FndBox(?fvTxt, fvZ, 0).
        case keycode()
        of EscKey
          do FindHide
        of CtrlF
          select(?fvTxt)
        of ShiftF3
          fvDir = -1
          do FindGo
        of F3Key   orof EnterKey
          fvDir = 1
          do FindGo
        end
      end
    of EVENT:NewSelection                                                    ! IMM: the find box, as it is typed in
      if field() = ?fvTxt then FndBox(?fvTxt, fvZ, 1).
    of EVENT:Accepted
      case field()
      of ?fvTxt                                                              ! the keyboard leaves the find box
        FndBox(?fvTxt, fvZ, 0)
      of ?fvPrevBtn
        fvDir = -1
        do FindGo
      of ?fvNextBtn
        fvDir = 1
        do FindGo
      of ?fvCloseBtn
        do FindHide
      end
    of SCEN_SETFOCUS
      if field() = ?VwSci and focus() <> ?VwSci then select(?VwSci).
    of EVENT:Selected
      if field() = ?VwSci and SciWinGetFocus() <> Vw.GetWindowHandle() then SciWinFocus(Vw.GetWindowHandle()).
    of EVENT:Sized       orof EVENT:Maximized orof EVENT:Restored orof EVENT:Moved
      do Lay
      if ~0{PROP:Maximize} and ~0{PROP:Iconize}
        mv &= new VwMsgT
        mv.x = 0{PROP:Xpos}
        mv.y = 0{PROP:Ypos}
        mv.w = 0{PROP:Width}
        mv.h = 0{PROP:Height}
        VwPut(VW:Moved, address(mv))
        mv &= NULL
        notify(VW:Moved, 1)
      end
    of EVENT:CloseWindow
      break
    end
    if Vw.GetWindowHandle() and SciWinGetFocus() = ?VwSci{PROP:Handle} then SciWinFocus(Vw.GetWindowHandle()).
  end
  loop k = 1 to records(FilesQ)
    get(FilesQ, k)
    if errorcode() then break.
    dispose(vf:txt)
    dispose(vf:xrf)
  end
  if ~m &= NULL                     ! a file taken and never shown
    dispose(m.txt)
    dispose(m.xrf)
    dispose(m)
  end
  Vw.Kill()
  SciRemoveProp(own, vwProp)
  close(VwWin)
  notify(VW:Closed, 1)
  return

! ---- the message that waits in the VW:Show box, if there is one, in place of one taken and not yet shown
Inbox routine
  pa = VwTake(VW:Show)
  if ~pa then exit.
  if ~m &= NULL    ! taken before the window was made, and never shown
    dispose(m.txt)
    dispose(m.xrf)
    dispose(m)
  end
  m &= (pa)
  if Vw.GetWindowHandle() then do Take.

! ---- a message from the main thread: a file to show at a line, or why it could not be
Take routine
  if m &= NULL then exit.
  if m.err
    0{PROP:Text} = 'VitStyle viewer - ' & m.err
    dispose(m)
    m &= NULL
    do Front
    exit
  end
  do Keep
  fi = 0
  loop k = records(FilesQ) to 1 by -1 ! the newest text kept of that file
    get(FilesQ, k)
    if errorcode() then break.
    if vf:pathU = upper(m.path)
      fi = k
      break
    end
  end
  if fi and vf:txt = m.txt            ! kept already, the same text: the kept one stays, so its earlier views do. A changed text is kept beside it
    dispose(m.txt)
    dispose(vf:xrf)                   ! the cross-reference is the new one: a file it INCLUDEs may have changed
    vf:xrf &= m.xrf
    vf:seq = m.seq
    put(FilesQ)
    if shown = fi
      st.setValue(vf:xrf)
      SciRows(st)
    end
  else
    clear(FilesQ)
    vf:pathU = upper(m.path)
    vf:path = m.path
    vf:seq = m.seq
    vf:txt &= m.txt
    vf:xrf &= m.xrf
    add(FilesQ)
    fi = records(FilesQ)
  end
  ln = m.line
  dispose(m)
  m &= NULL
  do Push
  do Paint
  do Front

! ---- a jump from the main window is a request to see this one: off the task bar if it is there, in front
! ---- of the main window, and the keyboard in its text - as when the window is first opened
Front routine
  if 0{PROP:Iconize} then 0{PROP:Iconize} = 0.
  0{PROP:Active} = 1
  select(?VwSci)
  if Vw.GetWindowHandle() then SciWinFocus(Vw.GetWindowHandle()).

! ---- the view being left, written into its step
Keep routine
  if ~cur then exit.
  get(HistQ, cur)
  if errorcode() then exit.
  vh:top = Vw.GetFirstVisibleLine()
  vh:pos = Vw.GetCurrentPos()
  vh:anchor = Vw.GetAnchor()
  put(HistQ)

! ---- a new step after the one shown, to line ln of file fi; the steps that were ahead of it go
Push routine
  loop while records(HistQ) > cur
    get(HistQ, records(HistQ))
    delete(HistQ)
  end
  clear(HistQ)
  vh:file = fi
  vh:line = ln
  vh:top = -1
  add(HistQ)
  cur = records(HistQ)

! ---- a Ctrl+click on a name this file declares: a new step in the same file
Hop routine
  if jf <> shown then jmp = 0 ; exit. ! another file came in before the timer: the line was the other's
  do Keep
  fi = shown
  ln = jmp
  jmp = 0
  do Push
  do Paint

! ---- Alt+Left (dir -1) and Alt+Right (1)
Back routine
  if cur + dir < 1 or cur + dir > records(HistQ) then exit.
  do Keep
  cur += dir
  do Paint

! ---- the step cur on screen: a new one at its line, one gone back to as it was left
Paint routine
  get(HistQ, cur)
  if errorcode() then exit.
  get(FilesQ, vh:file)
  if errorcode() then exit.
  if shown <> vh:file
    Vw.SetReadOnly(false)
    Vw.SetText(vf:txt)
    Vw.EmptyUndoBuffer()
    Vw.SetReadOnly(true)
    st.setValue(vf:xrf)
    SciRows(st)
    shown = vh:file
  end
  if vh:top < 0
    Vw.EnsureVisible(vh:line - 1)
    Vw.GotoLine(vh:line - 1)
  else
    Vw.SetSel(vh:anchor, vh:pos)
    Vw.SetFirstVisibleLine(vh:top)
  end
  0{PROP:Text} = 'VitStyle viewer - ' & vf:path & ', line ' & (Vw.LineFromPosition(Vw.GetCurrentPos()) + 1) & ' (read-only)'

! ---- Ctrl+click on a name: its declaration - here, or in a file the main thread is asked for
Click routine
  Vw.GetHotSpot(hp, hm)
  if ~band(hm, SCMOD_CTRL) then exit.
  fi = SciLook(Vw, hp, wd, 0)
  if ~wd._DataEnd then exit.
  get(FilesQ, shown)
  if ~fi
    0{PROP:Text} = 'VitStyle viewer - ' & vf:path & ' - ' & wd.getValue() & ': no declaration the cross-reference knows'
    exit
  end
  get(SciDeclQ, fi)
  Vw.TakeClick()    ! the second press of a double-click is no click of its own
  if sdq:file
    mv &= new VwMsgT
    mv.path = clip(sdq:file)
    mv.line = sdq:dln
    mv.from = vf:path
    mv.seq = vf:seq
    VwPut(VW:Need, address(mv))
    mv &= NULL
    notify(VW:Need, 1)
    exit
  end
  jmp = sdq:dln
  jf  = shown
  0{PROP:Timer} = 10

! ---- the control fills the window, less the find row at its foot while that shows: three lines the width of
! the window - the box and its buttons, the ticks, and what the search said
Lay routine
  ?VwSci{PROP:Width} = 0{PROP:Width}
  ?VwSci{PROP:Height} = 0{PROP:Height} - choose(~fvUp, 0, 42)
  if fvUp
    fvY = 0{PROP:Height} - 40
    fvW = 0{PROP:Width} - 110  ! the box: what the prompt (24) and the buttons (86) leave
    if fvW < 24 then fvW = 24.
    ?fvPrompt{PROP:Ypos} = fvY + 2
    ?fvTxt{PROP:Ypos} = fvY ; ?fvTxt{PROP:Width} = fvW
    ?fvPrevBtn{PROP:Xpos} = 26 + fvW ; ?fvPrevBtn{PROP:Ypos} = fvY
    ?fvNextBtn{PROP:Xpos} = 66 + fvW ; ?fvNextBtn{PROP:Ypos} = fvY
    ?fvCloseBtn{PROP:Xpos} = 96 + fvW ; ?fvCloseBtn{PROP:Ypos} = fvY
    ?fvCase{PROP:Ypos} = fvY + 14
    ?fvWord{PROP:Ypos} = fvY + 14
    ?fvRx{PROP:Ypos} = fvY + 14
    ?fvMsg{PROP:Ypos} = fvY + 28
    ?fvMsg{PROP:Width} = 0{PROP:Width} - 4
  end
  Vw.TakeSized()

! ---- Ctrl+F: the find row, its box holding the selection or the word at the caret
FindShow routine
  if ~Vw.GetWindowHandle() then exit.
  SciFindSeed(Vw, fvZ)
  fvTxt = fvZ
  fvUp = 1
  fvMsg = ''
  unhide(?fvPrompt, ?fvMsg)
  do Lay
  display(?fvTxt)
  display(?fvMsg)
  select(?fvTxt)

! ---- Esc: the find row away, the keyboard back to the text
FindHide routine
  if ~fvUp then exit.
  fvUp = 0
  hide(?fvPrompt, ?fvMsg)
  do Lay
  select(?VwSci)

! ---- Enter, F3 (fvDir 1), Shift+F3 (-1): the next or the previous match; with nothing to look for, the row
FindGo routine
  if ~len(fvZ)
    do FindShow
    exit
  end
  SciFind(Vw, fvZ, fvCase, fvWord, fvRx, fvDir, fvMsg)
  if fvUp
    display(?fvMsg)
  elsif fvMsg
    0{PROP:Text} = 'VitStyle viewer - ' & fvZ & ': ' & fvMsg
  end

! ------------------------------------------------------------------------------------
! the TEXT under the editor was selected: the keyboard goes on to the editor
SciFocus PROCEDURE()
  code
  if ~sciOn then return.
  if SciWinGetFocus() <> Sci.GetWindowHandle() then SciWinFocus(Sci.GetWindowHandle()).

! ------------------------------------------------------------------------------------
! the keyboard is in the TEXT that lies under the editor - where the window puts it back when a message, a
! file dialog or another window closes: on to the editor. Nothing is done while the keyboard is anywhere
! else: in a list, a button, the find row, a message, another program.
SciUnder PROCEDURE()
  code
  if ~sciOn or ~Sci.GetWindowHandle() then return.
  if SciWinGetFocus() = ?BeforeSci{PROP:Handle} then SciWinFocus(Sci.GetWindowHandle()).
  if aftOn and Aft.GetWindowHandle() and SciWinGetFocus() = ?AfterSci{PROP:Handle} then SciWinFocus(Aft.GetWindowHandle()). ! the same for the After view

! ------------------------------------------------------------------------------------
! JumpToLine with the editor up: both panes to source line pLn without taking the keyboard from it
SciJump PROCEDURE(LONG pLn)
a  LONG
  code
  if pLn <= records(PvBefQ)
    progBef = pLn
    ?BeforeList{PROP:Selected} = pLn
    SciGoto(pLn)
    get(PvBefQ, pLn)
    if ~errorcode() then a = bq:aln.
  end
  if ~a then a = pLn.
  if a <= records(PvAftQ)
    progAft = a
    ?AfterList{PROP:Selected} = a
    AftShow(a)
  end

! ------------------------------------------------------------------------------------
! the editor took the keyboard: the TEXT under it becomes the window's field too, so the window
! does not hand the keyboard back to another control
SciKeys PROCEDURE()
  code
  if focus() <> ?BeforeSci then select(?BeforeSci).

! ------------------------------------------------------------------------------------
! before a preview run: the run writes the cross-reference for the Names list, and with the editor up
! for a Ctrl+click too
SciXref PROCEDURE()
  code
  eng.xref = choose(namesOn or sciOn)

! ====================================================================================
! Find, and find-and-replace, in the editor. Ctrl+F in the editor shows a row under it: the text to find, Match
! case, Whole word and Regex; Ctrl+H shows the row with a Replace box as well. Enter or F3 goes to the next
! match, Shift+F3 to the previous one, round the end of the text; Esc takes the row away and gives the keyboard
! back to the code. A replace changes the text in the editor only - the preview follows it as it follows typing,
! and nothing is written to the file before Ctrl+S. The viewer window has the same row without the Replace box.
! Plain text is searched by the control itself; with Regex ticked the text is a VitRegex pattern (RxFind below).
! ------------------------------------------------------------------------------------
! an editor control's whole text, into pSt
SciTextOf PROCEDURE(VitSciControl pS, StringTheory pSt)
t     &CSTRING
n     LONG,AUTO
  code
  pSt.free()
  n = pS.GetLength()
  if ~n then return.
  t &= new CSTRING(n + 1)
  pS.GetText(n + 1, t)
  pSt.setValue(t)
  dispose(t)

! ------------------------------------------------------------------------------------
! THE reader of a find row's box: every text looked for or put in comes through here. The text is kept in pZ
! exactly as it was typed - a space on its end counts, and a box of spaces is not an empty box - which the box's
! own variable, padded with spaces, cannot say. It is read from the box's window while the keyboard is in it.
! pTyped 1: the text is being typed, and is taken as it stands. pTyped 0: the box is read for another reason -
! a key, the keyboard leaving - when it may show the text without the spaces on its end: pZ is kept unless the
! box holds a different text.
FndBox PROCEDURE(LONG pFeq, *CSTRING pZ, BYTE pTyped)
t     CSTRING(256)
  code
  SciGetText(pFeq{PROP:Handle}, t, size(t))
  if len(t) >= size(pZ) then t = t[1 : size(pZ) - 1].
  if len(t) = size(pZ) - 1 then t = clip(t). ! as long as the box can be: it is showing its variable, padded
  if pTyped or t <> pZ then pZ = t.

! ------------------------------------------------------------------------------------
! the text a find row starts with, into pZ: the selection of an editor control when it is within one line, else
! the word the caret is in. With neither, pZ stays as it was - the text looked for last.
SciFindSeed PROCEDURE(VitSciControl pS, *CSTRING pZ)
a     LONG,AUTO
b     LONG,AUTO
k     LONG,AUTO
  code
  a = pS.GetSelectionStart()
  b = pS.GetSelectionEnd()
  if a = b
    a = pS.WordStartPosition(a, true)
    b = pS.WordEndPosition(b, true)
  end
  if b <= a or b - a >= size(pZ) then return.
  if pS.LineFromPosition(a) <> pS.LineFromPosition(b) then return.
  pZ = ''
  loop k = a to b - 1
    pZ = pZ & chr(band(pS.GetCharAt(k), 255))
  end

! ------------------------------------------------------------------------------------
! the next match (pDir 1) after the selection of an editor control, or the previous one (pDir -1) before it,
! selected and brought into view; past the end of the text the search goes round. 1 = found. pTxt is looked for
! exactly as it stands, the spaces on its end too. pMsg says what the user should know: nothing, that the search
! went round, that there is no match, or why a pattern is refused.
SciFind PROCEDURE(VitSciControl pS, *CSTRING pTxt, BYTE pCase, BYTE pWord, BYTE pRx, LONG pDir, *STRING pMsg)
st    StringTheory
n     LONG,AUTO
a     LONG,AUTO
b     LONG,AUTO
p     LONG,AUTO
k     LONG,AUTO
  code
  pMsg = ''
  n = len(pTxt)
  if ~n or ~pS.GetWindowHandle() then return 0.
  a = pS.GetSelectionStart()
  b = pS.GetSelectionEnd()
  if pRx
    SciTextOf(pS, st)
    if ~RxFind(st, pTxt, pCase, pWord, choose(pDir > 0, b, a) + 1, pDir, a, b, pMsg) then return 0.
    a -= 1                                                  ! the editor counts from 0, and its end is the place after the last character
  else
    pS.SetSearchFlags(choose(~pCase, 0, SCFIND_MATCHCASE))
    p = -1
    loop k = 1 to 2                                         ! from the selection, then round from the far end of the text
      if pDir > 0
        pS.SetTargetStart(choose(k = 1, b, 0))
        pS.SetTargetEnd(pS.GetLength())
      else
        pS.SetTargetStart(choose(k = 1, a, pS.GetLength())) ! a start after its end: the control searches backwards
        pS.SetTargetEnd(0)
      end
      p = SciHit(pS, pTxt, pWord)
      if p >= 0 then break.
    end
    if p < 0
      pMsg = 'Not found'
      return 0
    end
    if k = 2 then pMsg = 'Went round'.
    a = pS.GetTargetStart()
    b = pS.GetTargetEnd()
  end
  pS.EnsureVisible(pS.LineFromPosition(a))
  pS.SetSel(a, b)
  return 1

! ------------------------------------------------------------------------------------
! Ctrl+F (pRows 1) and Ctrl+H (2) in the editor: the find row shown, its box holding the selection or the word
! at the caret, and the keyboard in the box
SciFindShow PROCEDURE(BYTE pRows)
  code
  if ~sciOn or ~Sci.GetWindowHandle() then return.
  if fndIn = 2 and (~aftOn or ~Aft.GetWindowHandle()) then fndIn = 1.
  if fndIn = 2 ! in the After view: find only - nothing can be replaced there
    SciFindSeed(Aft, fndZ)
    fndUp = 1
  else
    SciFindSeed(Sci, fndZ)
    if pRows > fndUp then fndUp = pRows.
  end
  fndTxt = fndZ
  fndMsg = ''
  SciFindLay()
  display(?fndTxt)
  display(?fndMsg)
  select(?fndTxt)

! ------------------------------------------------------------------------------------
! Esc: the find row away, the keyboard back to the code
SciFindHide PROCEDURE()
  code
  if ~fndUp then return.
  fndUp = 0
  SciFindLay()
  if fndIn = 2 and aftOn ! the keyboard back to the pane searched
    select(?AfterSci)
  elsif sciOn
    select(?BeforeSci)
  end

! ------------------------------------------------------------------------------------
! the find row's controls shown or hidden as fndUp says, and the editor's height to suit (ResizeControls). The
! controls stand in the window in the order Tab goes through them, the Replace ones among the others.
SciFindLay PROCEDURE()
  code
  if fndUp
    unhide(?fndPrompt, ?fndTxt)
    unhide(?fndNextBtn, ?fndPrevBtn)
    unhide(?fndCase, ?fndMsg)
  else
    hide(?fndPrompt, ?fndMsg)
  end
  if fndUp = 2
    unhide(?fndRepPrompt, ?fndRep)
    unhide(?fndRepBtn, ?fndAllBtn)
  elsif fndUp
    hide(?fndRepPrompt, ?fndRep)
    hide(?fndRepBtn, ?fndAllBtn)
  end
  ResizeControls()
  if sciHas then Sci.TakeSized().
  if aftOn then Aft.TakeSized().

! ------------------------------------------------------------------------------------
! the box of the find row that has the keyboard, read (FndBox) - as it is typed in (pTyped 1), at a key, or as
! the keyboard leaves it
SciFindRead PROCEDURE(BYTE pTyped)
  code
  case field()
  of ?fndTxt
    FndBox(?fndTxt, fndZ, pTyped)
  of ?fndRep
    FndBox(?fndRep, fndRepZ, pTyped)
  end

! ------------------------------------------------------------------------------------
! Enter, F3 (pDir 1) and Shift+F3 (-1): the next or the previous match in the editor. With nothing to look for
! yet, the row is shown. What the search says goes in the row, or in the window's title when the row is away.
SciFindGo PROCEDURE(LONG pDir)
  code
  if ~sciOn or ~Sci.GetWindowHandle() then return.
  if ~len(fndZ)
    SciFindShow(1)
    return
  end
  if fndIn = 2 and aftOn and Aft.GetWindowHandle()
    if fndUp = 2 then fndUp = 1 ; SciFindLay().    ! the row searches the After view: find only, no Replace
    SciFind(Aft, fndZ, fndCase, fndWord, fndRx, pDir, fndMsg)
  else
    SciFind(Sci, fndZ, fndCase, fndWord, fndRx, pDir, fndMsg)
  end
  if fndUp
    display(?fndMsg)
  elsif fndMsg
    0{PROP:Text} = clip(sciTitle) & ' - ' & fndZ & ': ' & fndMsg
  else
    SciPlain()
  end

! ------------------------------------------------------------------------------------
! a key pressed in the find row
SciFindKey PROCEDURE()
  code
  SciFindRead(0)
  case keycode()
  of EscKey
    SciFindHide()
  of F3Key
    SciFindGo(1)
  of ShiftF3
    SciFindGo(-1)
  of EnterKey
    if field() = ?fndRep then SciRepl(0) else SciFindGo(1).
  of CtrlF
    select(?fndTxt)
  of CtrlH
    if fndIn = 2 ! the After view: no Replace
      select(?fndTxt)
    else
      if fndUp < 2
        fndUp = 2
        SciFindLay()
      end
      select(?fndRep)
    end
  end

! ------------------------------------------------------------------------------------
! the control's own search of pTxt in its target, as SearchInTarget: the place found, -1 for none. With pWord a
! match with a character of a name just before or just after it is passed over and the search goes on, so Whole
! word means here what it means with Regex and in Find in all files. The search moves on at every pass, so it ends.
SciHit PROCEDURE(VitSciControl pS, *CSTRING pTxt, BYTE pWord)
lim   LONG,AUTO
back  BYTE,AUTO
p     LONG,AUTO
was   LONG,AUTO
  code
  back = choose(pS.GetTargetStart() > pS.GetTargetEnd())
  lim = pS.GetTargetEnd()
  was = choose(back = 1, pS.GetTargetStart() + 1, pS.GetTargetStart() - 1)
  loop
    p = pS.SearchInTarget(len(pTxt), pTxt)
    if p < 0 or ~pWord then return p.
    if back and p >= was then return -1.
    if ~back and p <= was then return -1.
    if ~SciWordAt(pS, p - 1) and ~SciWordAt(pS, pS.GetTargetEnd()) then return p.
    was = p
    if back
      if p <= lim then return -1.
      pS.SetTargetStart(p)
    else
      if p + 1 >= lim then return -1.
      pS.SetTargetStart(p + 1)
    end
    pS.SetTargetEnd(lim)
  end

! ------------------------------------------------------------------------------------
! 1 = the character at pPos (from 0) of the control's text is one of a name: a letter, a digit, _ or : (sciWords);
! 0 = it is not, or there is no character there
SciWordAt PROCEDURE(VitSciControl pS, LONG pPos)
  code
  if pPos < 0 or pPos >= pS.GetLength() then return 0.
  return choose(instring(chr(band(pS.GetCharAt(pPos), 255)), sciWords, 1, 1) > 0)

! ------------------------------------------------------------------------------------
! the editor's target replaced by pSt; returns the length put there
SciPutTarget PROCEDURE(StringTheory pSt)
z     &CSTRING
n     LONG,AUTO
  code
  z &= new CSTRING(pSt._DataEnd + 1)
  if pSt._DataEnd then z = pSt.getValue() else z = ''.
  n = Sci.ReplaceTarget(pSt._DataEnd, z)
  dispose(z)
  return n

! ------------------------------------------------------------------------------------
! Replace (pAll 0): the selection, when it is a match exactly, is replaced; then - and when it is not one - the
! next match is selected. Replace all (1): every match in the text, as ONE step for Ctrl+Z. The editor's text
! changes and nothing else: the preview runs again as after typing, and the file is written by Ctrl+S only.
! Both boxes are used exactly as typed: a Replace box of one space puts a space, an empty one takes the match out.
SciRepl PROCEDURE(BYTE pAll)
st    StringTheory
rp    StringTheory
out   StringTheory
! #Removed as not used: n     LONG,AUTO
a     LONG,AUTO
b     LONG,AUTO
p     LONG,AUTO
cnt   LONG
ln    LONG,AUTO
top   LONG,AUTO
  code
  if ~sciOn or ~Sci.GetWindowHandle() or fndUp < 2 or fndIn = 2 then return.
  fndMsg = ''
  if ~len(fndZ)
    fndMsg = 'Nothing to find: the Find box is empty'
    display(?fndMsg)
    return
  end
  if len(fndRepZ) then rp.setValue(fndRepZ).
  Sci.SetSearchFlags(choose(~fndCase, 0, SCFIND_MATCHCASE))
  if ~pAll
    a = Sci.GetSelectionStart()
    b = Sci.GetSelectionEnd()
    p = 0
    if b > a and fndRx
      SciTextOf(Sci, st)
      p = RxRepl(st, fndZ, fndCase, fndWord, a + 1, b, rp, out, fndMsg)
    elsif b > a
      Sci.SetTargetStart(a)
      Sci.SetTargetEnd(b)
      p = choose(SciHit(Sci, fndZ, fndWord) = a and Sci.GetTargetEnd() = b)
      out.setValue(rp)
    end
    if fndMsg                         ! a pattern that is refused, or a match Replace cannot take: said in the row
      display(?fndMsg)
      return
    end
    if p
      Sci.SetTargetStart(a)
      Sci.SetTargetEnd(b)
      a += SciPutTarget(out)
      Sci.SetSel(a, a)
    end
    SciFindGo(1)
    return
  end
  top = Sci.GetFirstVisibleLine()
  ln = Sci.LineFromPosition(Sci.GetCurrentPos())
  if fndRx
    SciTextOf(Sci, st)
    if st._DataEnd <> Sci.GetLength() ! a NUL byte: the text was read short, and is never put back short
      cnt = -1
      fndMsg = 'Nothing replaced: the text holds a NUL byte'
    else
      cnt = RxReplAll(st, fndZ, fndCase, fndWord, rp, fndMsg)
    end
    if cnt > 0
      Sci.BeginUndoAction()
      Sci.SetTargetStart(0)
      Sci.SetTargetEnd(Sci.GetLength())
      SciPutTarget(st)
      Sci.EndUndoAction()
    end
  else
    Sci.BeginUndoAction()
    a = 0
    loop
      Sci.SetTargetStart(a)
      Sci.SetTargetEnd(Sci.GetLength())
      if SciHit(Sci, fndZ, fndWord) < 0 then break.
      a = Sci.GetTargetStart()
      a += SciPutTarget(rp)
      cnt += 1
    end
    Sci.EndUndoAction()
  end
  if cnt > 0
    Sci.GotoLine(ln)
    Sci.SetFirstVisibleLine(top)
  end
  if ~fndMsg then fndMsg = choose(cnt > 0, cnt & ' replaced', 'Not found').
  display(?fndMsg)

! ====================================================================================
! The Regex tick. EVERY use of the VitRegex class is in the four procedures below. The text is the editor's,
! as bytes; a position here counts from 1 (the editor's counts from 0) and a match is given by its first and its
! last character. A match of no characters is never reported: there is nothing to select.
! ------------------------------------------------------------------------------------
! pPat compiled into pRx, as the find row means it: ^ and $ are the ends of a line - (?m) - and without Match case
! upper and lower case are the same - (?i). With Whole word no character of a name - a letter, a digit, _ or :, the
! word the editor's own search reads (sciWords) - may stand just before or just after a match, so Whole word finds
! the same with Regex ticked as without: (?<![A-Za-z0-9_:])(?:pattern)(?![A-Za-z0-9_:]), the pattern in a group
! that takes no number, so $1 in a replacement is still the pattern's own first group. A (?x) pattern that ends in
! a # comment would hide the closing part in the comment: when the pattern so wrapped is refused and holds a #, it
! is tried once more with a line feed before the closing part - it ends the comment, and (?x) skips it. 0 = refused,
! and pMsg says why, in the class's words; a place it names is counted in the pattern as the user typed it.
RxCompile PROCEDURE(vitRegex pRx, *CSTRING pPat, BYTE pCase, BYTE pWord, *STRING pMsg)
pt    StringTheory
i     LONG,AUTO
j     LONG,AUTO
pre   LONG,AUTO
n     LONG
  code
  pt.setValue(choose(~pCase, '(?im)', '(?m)'))
  ! the pattern on its own first: a ) of its own would close the group put round it for Whole word, and what
  ! follows would run as another pattern - refused on its own, it is refused as it is without Whole word
  if pWord and ~pRx.compileRegex(pt.getValue() & pPat) then pWord = 0.
  if pWord then pt.append('(?<<![A-Za-z0-9_:])(?:').
  pre = pt._DataEnd
  pt.append(pPat)
  if pWord then pt.append(')(?![A-Za-z0-9_:])').
  if pRx.compileRegex(pt) then return 1.
  pMsg = pRx.lastError.getValue()
  if pWord and instring('#', pPat, 1, 1) and pPat[len(pPat)] <> '\'
    pt.insert(pre + len(pPat) + 1, '<10>')
    if pRx.compileRegex(pt) then return 1.
  end
  i = instring('] ', pMsg, 1, 1)                        ! the class's own name, in front of what it says
  if i then pMsg = sub(pMsg, i + 2, size(pMsg)).
  i = instring(' in: ', pMsg, 1, 1)                     ! and the pattern, after it
  if i then pMsg = sub(pMsg, 1, i - 1).
  i = instring(' at position ', pMsg, 1, 1)             ! a place: less the characters put in front of the pattern
  if i
    j = i + 13
    loop while j <= size(pMsg)
      if val(pMsg[j]) < 48 or val(pMsg[j]) > 57 then break.
      n = n * 10 + val(pMsg[j]) - 48
      j += 1
    end
    n -= pre
    if n > 0 then pMsg = sub(pMsg, 1, i + 12) & n & sub(pMsg, j, size(pMsg)).
  end
  pMsg = 'Pattern refused: ' & pMsg
  return 0

! ------------------------------------------------------------------------------------
! the match of pPat in pText that is next from position pFrom on (pDir 1), or the last one that ends before
! pFrom (pDir -1); with none that way, the first, or the last, of the whole text. 1 = found, pS and pE its first
! and last character. pMsg: nothing, that the search went round, that there is no match, why the pattern is
! refused, or that the search is given up - the class at its limit of depth, or, forward, this procedure after
! 2,000 matches of no characters - then nothing is selected. Backward walks the matches from the top one after
! another, as the class's matchAll finds them, and stops at the first that ends at pFrom or later: no list of every
! match. Every step of that walk moves on, so it has no such stop: a match of no characters at every place before
! the caret does not hide a real match among them.
RxFind PROCEDURE(StringTheory pText, *CSTRING pPat, BYTE pCase, BYTE pWord, LONG pFrom, LONG pDir, *LONG pS, *LONG pE, *STRING pMsg)
rx    vitRegex
s     LONG,AUTO
e     LONG ! no AUTO: handed to the class by address before it is set
k     LONG,AUTO
none  LONG
ls    LONG
le    LONG
txt   &STRING
  code
  pS = 0
  pE = 0
  if ~RxCompile(rx, pPat, pCase, pWord, pMsg) then return 0.
  if pDir > 0
    loop k = 1 to 2                                                   ! from the place asked, then round from the top
      s = choose(k = 1, pFrom, 1)
      loop while s <= pText._DataEnd and none < 2000                  ! a pattern that keeps matching no characters is given up
        if len(rx.matchPositions(pText, s, e)) = 0 and ~s then break. ! s and e come back as the match's first and last character; s 0 = none
        if s and e >= s
          pS = s
          pE = e
          if k = 2 then pMsg = 'Went round'.
          return 1
        end
        none += 1
        s += 1                                                        ! a match of no characters: on from the next one
      end
      if rx.recursionExceeded then break.
    end
  else
    txt &= pText.getValuePtr()
    s = 1
    loop while s <= pText._DataEnd                                    ! each step moves on: no match of no characters is counted
      if len(rx.matchPositions(txt, s, e)) = 0 and ~s then break.
      if e >= s
        if e < pFrom
          pS = s
          pE = e
        elsif pS
          break                                                       ! the matches go on in order: every later one ends later still
        end
        ls = s                                                        ! the last so far, for going round
        le = e
        s = e + 1
      else
        if ~rx.kAnchorPos or rx.matchAttemptStart >= s then s += 1.   ! a match of no characters: on from the next one, as matchAll
      end
    end
    if rx.recursionExceeded                                           ! the walk stops short: none of it is used
      pS = 0
      pE = 0
    elsif pS
      return 1
    elsif ls
      pS = ls
      pE = le
      pMsg = 'Went round'
      return 1
    end
  end
  if rx.recursionExceeded
    pMsg = 'Search given up: the pattern is too complex for this text'
  elsif none >= 2000
    pMsg = 'Search given up: the pattern matches no characters at too many places'
  else
    pMsg = 'Not found'
  end
  return 0

! ------------------------------------------------------------------------------------
! what one match is replaced by. pS to pE of pText must be a match of pPat exactly, as RxFind gave it: then pOut
! is what the class's own replace puts in its place for pRepl - there is one reader of $1, $&, ${name} and $$,
! the class. The class replaces every match from a place on, so it is asked twice, on two copies of the text:
! from pS, and from just after pE. Both go on alike after this match, so the two results differ by this match's
! replacement alone, and its length is the difference. 0 = not a match, or pMsg says why. A pattern with \K has
! matches that begin after the place their search began, which a search from pS cannot find again: for those
! pMsg says that Replace all is the way.
RxRepl PROCEDURE(StringTheory pText, *CSTRING pPat, BYTE pCase, BYTE pWord, LONG pS, LONG pE, StringTheory pRepl, StringTheory pOut, *STRING pMsg)
rx    vitRegex
t1    StringTheory
t2    StringTheory
s     LONG,AUTO
e     LONG ! no AUTO: handed to the class by address before it is set
l     LONG,AUTO
  code
  pOut.free()
  if ~RxCompile(rx, pPat, pCase, pWord, pMsg) then return 0.
  s = pS
  if len(rx.matchPositions(pText, s, e)) = 0 or s <> pS or e <> pE
    if rx.recursionExceeded
      pMsg = 'Search given up: the pattern is too complex for this text'
    elsif instring('\K', pPat, 1, 1)
      pMsg = 'Replace cannot take one match of a pattern with \K: use Replace all'
    end
    return 0
  end
  t1.setValue(pText)
  rx.replace(t1, pRepl.getValue(), pS)                  ! this match and all after it
  if ~rx.recursionExceeded
    t2.setValue(pText)
    rx.replace(t2, pRepl.getValue(), pE + 1)            ! all after it
  end
  l = t1._DataEnd - t2._DataEnd + pE - pS + 1
  if rx.recursionExceeded or l < 0 or pS + l - 1 > t1._DataEnd
    pMsg = 'Search given up: the pattern is too complex for this text'
    return 0
  end
  if l then pOut.setValue(t1.sub(pS, l)).
  return 1

! ------------------------------------------------------------------------------------
! every match of pPat in pText replaced by pRepl, by the class's own replace; returns how many, -1 when the
! pattern is refused or the class gave the search up part of the way (pMsg says which): pText is not to be used then
RxReplAll PROCEDURE(StringTheory pText, *CSTRING pPat, BYTE pCase, BYTE pWord, StringTheory pRepl, *STRING pMsg)
rx    vitRegex
n     LONG,AUTO
  code
  if ~RxCompile(rx, pPat, pCase, pWord, pMsg) then return -1.
  n = rx.replace(pText, pRepl.getValue(), 1)
  if rx.recursionExceeded
    pMsg = 'Nothing replaced: the pattern is too complex for this text'
    return -1
  end
  return n

! ====================================================================================
! Go to a procedure, Find in all files, and the marks the checks leave in the editor's margin take what they need
! from the window's events here, at the end of each pass of the window's loop: after the window's own handling, so
! that a list in the Changes list's place follows a reflow that has just been made.
! ------------------------------------------------------------------------------------
VmEvent PROCEDURE()
  code
  case event()
  of EVENT:OpenWindow
    ! Ctrl+G and Ctrl+Shift+F anywhere in the window, the editor too: the window's alert takes the key first.
    VmAlrt(CtrlG)
    VmAlrt(CtrlShiftF)
    ! F1 is not one the window can alert: the runtime keeps it for a help file
    helpWin = 0{PROP:Handle}
    if ~helpHook then helpHook = VsSetHook(2, address(HelpKey), 0, VsThisThread()).
  of EV:Help
    HelpOpen()
  of SCIEV:Goto
    if field() = ?BeforeSci or field() = ?AfterSci then VgOpen(). ! the After view: Ctrl+G acts as in the editor
  of SCIEV:FindAll
    if field() = ?BeforeSci or field() = ?AfterSci then FiaRun().
  of SCN_DWELLSTART
    if field() = ?BeforeSci then BmDwell(1).
  of SCN_DWELLEND
    if field() = ?BeforeSci then BmDwell(0).
  of SCN_MARGINCLICK
    if field() = ?BeforeSci then BmClick().
  of EVENT:AlertKey
    case keycode()
    of CtrlG
      VgOpen()
    of CtrlShiftF
      FiaRun()
    of CtrlA
      if field() = ?docTxt then TextAll(?docTxt).
    of MouseLeft2 orof EnterKey
      if field() = ?FiaList then FiaGo().
    of EscKey
      if field() = ?FiaList then FiaHide().
    end
  end
  ! the lines found keep the Changes list's place: they give it back when the Names button changes the list shown,
  ! and when another source is in the editor; otherwise they follow a reflow
  if fiaOn
    if accepted() = ?NamesBtn or fiaSrc <> sciFile
      FiaHide()
    else
      FiaPlace()
    end
  end

! ------------------------------------------------------------------------------------
! Ctrl+A in a TEXT box: all of its text selected, as it is on screen. A TEXT does not do this for itself. Each such box
! alerts the key on the box alone: alerted for the window, it would be taken from the editor and the After view, which
! have a Ctrl+A of their own.
TextAll PROCEDURE(LONG pFeq)
n   LONG,AUTO
  code
  n = SciTextLen(pFeq{PROP:Handle})
  if ~n then return.
  pFeq{PROP:SelStart} = 1
  pFeq{PROP:SelEnd}   = n

! ------------------------------------------------------------------------------------
! pKey alerted for the whole window, in the first free place of its list of alerted keys: the key comes as
! EVENT:AlertKey wherever the keyboard is in the window. Alerted already: nothing changes.
VmAlrt PROCEDURE(LONG pKey)
k     LONG,AUTO
  code
  loop k = 1 to 255
    if 0{PROP:Alrt, k} = pKey then return.
    if 0{PROP:Alrt, k} = 0   ! a property reads as text: a free place is '0', which is not blank
      0{PROP:Alrt, k} = pKey
      return
    end
  end

! ====================================================================================
! HELP (the Help button, or F1 anywhere in the window): a list of topics on the left, and what the picked one says
! on the right. Esc or Close closes it, and the keyboard goes back to where it was.
! ------------------------------------------------------------------------------------
HelpOpen PROCEDURE()
st      StringTheory
helpTxt STRING(3000),AUTO
HelpW WINDOW('VitStyle help'),AT(,,440,270),CENTER,MODAL,SYSTEM,GRAY,FONT('Segoe UI',10),ALRT(EscKey)
       LIST,AT(6,6,92,238),USE(?helpList),FROM('Start here|The buttons|Editing your code|Find and replace|Finding your way|Making more room|All the keys')
       TEXT,AT(102,6,332,238),USE(helpTxt),VSCROLL,READONLY,ALRT(CtrlA)
       BUTTON('Close'),AT(390,250,44,14),USE(?helpClose)
     END
  code
  open(HelpW)
  ?helpList{PROP:Selected} = 1
  do Shown
  accept
    case event()
    of EVENT:OpenWindow
      select(?helpList, 1)
    of EVENT:NewSelection
      if field() = ?helpList then do Shown.
    of EVENT:AlertKey
      case keycode()
      of EscKey
        break
      of CtrlA
        TextAll(?helpTxt)
      end
    end
    if accepted() = ?helpClose then break.
  end
  close(HelpW)
  return

! the text of the topic picked
Shown routine
  HelpText(choice(?helpList), st)
  helpTxt = st.getValue()
  display(?helpTxt)

! ------------------------------------------------------------------------------------
! Windows calls this for each key of the main thread (WH_KEYBOARD). F1 pressed while the main window is the active one
! posts EV:Help and goes no further; every other key, and F1 in any other window, is passed on as it came. Bit 31 of
! pBits is a key let go, bit 30 a key held down.
HelpKey PROCEDURE(LONG pCode, LONG pKey, LONG pBits)
  code
  if pCode < 0 or pKey <> F1Key or VsActiveWin() <> helpWin then return VsNextHook(helpHook, pCode, pKey, pBits).
  if ~band(pBits, 0C0000000h) and ~pCode then post(EV:Help, , 1).
  return 1

! ------------------------------------------------------------------------------------
! what the help says on topic pTopic, by its place in the list of HelpOpen, into pTo
HelpText PROCEDURE(LONG pTopic, StringTheory pTo)
  code
  pTo.free()
  case pTopic
  of 1 ! Start here
    pTo.append('WHAT VITSTYLE IS FOR<13,10>')
    pTo.append('VitStyle shows you what VitTransform would do to your code, before you let it. Your code is on the ')
    pTo.append('left (Before). The same code after the changes is on the right (After).<13,10,13,10>')
    pTo.append('YOUR FILE IS SAFE<13,10>')
    pTo.append('Your file on disk changes only if you press Edit source and then save it. Everything else is ')
    pTo.append('just a preview.<13,10,13,10>')
    pTo.append('FIRST STEPS<13,10>')
    pTo.append('1. Press Open file... and pick one of your .clw or .inc files.<13,10>')
    pTo.append('2. Pick a style in the Style list, then press Apply.<13,10>')
    pTo.append('3. Look at the coloured lines. Those are the lines that change.<13,10>')
    pTo.append('4. Click a row in the Changes list at the bottom. Both sides jump to that line.<13,10>')
    pTo.append('5. Don''t like a change? Find its group in the list on the left and double-click it to turn it off.<13,10>')
    pTo.append('6. Press Save... to keep your choices under a name. VitStyle then shows you the command that runs ')
    pTo.append('VitTransform with those choices.<13,10,13,10>')
    pTo.append('To close this help, press Esc. To open it again, press F1.')
  of 2 ! The buttons
    pTo.append('AT THE TOP LEFT<13,10>')
    pTo.append('Apply - use the style picked in the Style list.<13,10>')
    pTo.append('Help - this window. F1 opens it too.<13,10,13,10>')
    pTo.append('UNDER THE LIST OF GROUPS<13,10>')
    pTo.append('Toggle - turn the highlighted group on or off. A double-click on the group does the same.<13,10>')
    pTo.append('Align... - choose how comments and declarations are lined up.<13,10>')
    pTo.append('Save... - keep your choices under a name of your own.<13,10>')
    pTo.append('Bench... - write and test a rule of your own.<13,10>')
    pTo.append('Close - close VitStyle.<13,10>')
    pTo.append('Hide layout changes - tick this to see only the real changes. Lines that were only lined up, ')
    pTo.append('re-indented or split are no longer marked.<13,10,13,10>')
    pTo.append('ABOVE YOUR CODE<13,10>')
    pTo.append('Open file... - open one of your files.<13,10>')
    pTo.append('Demo - bring back the sample code.<13,10>')
    pTo.append('Paste... - try a few lines of code without opening a file.<13,10>')
    pTo.append('Edit source - change your code here. See "Editing your code".<13,10>')
    pTo.append('Wide - give the editor more room. See "Making more room".<13,10,13,10>')
    pTo.append('ABOVE THE CHANGES LIST<13,10>')
    pTo.append('Apply this - make the picked change in your code, and no other. It shows only while you edit.<13,10>')
    pTo.append('Names - list every name in the file, and where it is used. Press it again, now called Changes, to go ')
    pTo.append('back.<13,10>')
    pTo.append('Chg colour... - pick the two colours of the changed lines.<13,10>')
    pTo.append('Sort - put the changes in order of line, or of rule.<13,10>')
    pTo.append('Prev and Next - go to the change before or after.')
  of 3 ! Editing your code
    pTo.append('Press Edit source, above your code. Now you can type in the Before side. Half a second after you ')
    pTo.append('stop typing, the After side catches up.<13,10,13,10>')
    pTo.append('Ctrl+S - save your file. What is saved is your code as you see it on the left, not the After side. ')
    pTo.append('The first save also keeps the file as it was, with .bak added to its name.<13,10,13,10>')
    pTo.append('Ctrl+Z - undo the last thing you did. Press it again to go further back.<13,10>')
    pTo.append('Ctrl+Y - put back what you just undid.<13,10>')
    pTo.append('Ctrl+X, Ctrl+C, Ctrl+V - cut, copy and paste.<13,10>')
    pTo.append('Ctrl+A - select everything.<13,10,13,10>')
    pTo.append('TO TAKE ONE CHANGE<13,10>')
    pTo.append('Click it in the Changes list, then press Apply this, or Alt+Y. Only that change is made in your ')
    pTo.append('code. Ctrl+Z takes it back. Ctrl+S saves it. A row that starts with "layout" cannot be taken on its ')
    pTo.append('own.<13,10,13,10>')
    pTo.append('TO TAKE ALL THE CHANGES<13,10>')
    pTo.append('Run VitTransform on the file. VitStyle does not do that for you.<13,10,13,10>')
    pTo.append('TO FINISH<13,10>')
    pTo.append('Press Stop editing. If something is not saved, VitStyle asks you first.<13,10,13,10>')
    pTo.append('NO EDIT SOURCE BUTTON?<13,10>')
    pTo.append('Put SciLexer.dll in the same folder as VitStyle.exe, then start VitStyle again.')
  of 4 ! Find and replace
    pTo.append('Press Edit source first. Then:<13,10,13,10>')
    pTo.append('Ctrl+F - find. Type the text and press Enter.<13,10>')
    pTo.append('F3 - go to the next one.<13,10>')
    pTo.append('Shift+F3 - go to the one before.<13,10>')
    pTo.append('Esc - close the find row.<13,10,13,10>')
    pTo.append('Ctrl+H - find and replace. Type the text to find and the text to put in its place.<13,10>')
    pTo.append('Replace changes the one that is selected and goes to the next. Replace all changes every one. Ctrl+Z ')
    pTo.append('takes it back.<13,10,13,10>')
    pTo.append('THE THREE TICK BOXES<13,10>')
    pTo.append('Match case - Total and total are not the same.<13,10>')
    pTo.append('Whole word - find Tot, but not the Tot inside Total.<13,10>')
    pTo.append('Regex - look for a pattern. For example, \d+ finds any number.<13,10,13,10>')
    pTo.append('Ctrl+Shift+F - find the text in your file and in the files it INCLUDEs. The lines found are listed ')
    pTo.append('at the bottom. Double-click one to go there. Esc in that list closes it. Nothing is replaced.')
  of 5 ! Finding your way
    pTo.append('Ctrl+click a name - go to the line that declares it. Hold Ctrl and click a variable, a field, a ')
    pTo.append('procedure or a routine. If another file declares it, that file opens in a second window, for reading ')
    pTo.append('only. This works after you press Edit source.<13,10,13,10>')
    pTo.append('Alt+Left - go back to where you were.<13,10>')
    pTo.append('Alt+Right - go forward again.<13,10,13,10>')
    pTo.append('Ctrl+G - list the procedures and routines. Type part of a name, then press Enter to go there.<13,10,13,10>')
    pTo.append('Ctrl+K - show where else the selected lines appear in the file. Esc in the editor goes back to the ')
    pTo.append('Changes list. This one also needs Edit source.<13,10,13,10>')
    pTo.append('MARKS BESIDE YOUR CODE<13,10>')
    pTo.append('While you edit, a red dot means a possible bug, and a blue square means a note or a hint. Rest the ')
    pTo.append('mouse on it to read what it says.')
  of 6 ! Making more room
    pTo.append('The Wide button is above your code, and shows after you press Edit source. Each press makes the next ')
    pTo.append('change:<13,10,13,10>')
    pTo.append('Press 1 (Wide) - your code takes the room of the After side too.<13,10>')
    pTo.append('Press 2 (Full width) - your code takes the whole window.<13,10>')
    pTo.append('Press 3 (Normal) - everything is back as it was.<13,10,13,10>')
    pTo.append('Only what you see changes. Your code stays the same.<13,10,13,10>')
    pTo.append('At full width the Help button is out of sight, but F1 still opens this help.')
  of 7 ! All the keys
    pTo.append('F1 - this help<13,10,13,10>')
    pTo.append('THESE WORK AFTER YOU PRESS EDIT SOURCE<13,10>')
    pTo.append('Ctrl+S - save your file<13,10>')
    pTo.append('Ctrl+Z - undo<13,10>')
    pTo.append('Ctrl+Y - redo<13,10>')
    pTo.append('Ctrl+X, Ctrl+C, Ctrl+V - cut, copy, paste<13,10>')
    pTo.append('Ctrl+A - select everything<13,10>')
    pTo.append('Ctrl+F - find<13,10>')
    pTo.append('F3 - find the next one<13,10>')
    pTo.append('Shift+F3 - find the one before<13,10>')
    pTo.append('Ctrl+H - find and replace<13,10>')
    pTo.append('Ctrl+Shift+F - find in the INCLUDEd files too<13,10>')
    pTo.append('Ctrl+click - go to where a name is declared<13,10>')
    pTo.append('Alt+Left - go back<13,10>')
    pTo.append('Alt+Right - go forward<13,10>')
    pTo.append('Ctrl+K - where else these lines appear<13,10>')
    pTo.append('Alt+Y - make the picked change in your code<13,10>')
    pTo.append('Esc - close the find row<13,10,13,10>')
    pTo.append('THIS WORKS AT ANY TIME<13,10>')
    pTo.append('Ctrl+G - go to a procedure')
  end

! ====================================================================================
! Go to a procedure (Ctrl+G): a short list of the procedures, methods and routines of the source, each with the
! line its header is on, and a box above it: what is typed there narrows the list to the names that hold it, in
! any case. The list opens on the procedure the caret is in. Enter, Go or a double-click puts the editor's caret
! on the header line - Alt+Left comes back, as after a Ctrl+click - or, with the editor off, moves the Before list
! there. Up, Down, Page Up and Page Down in the box move through the list. Esc or Cancel closes it.
! ------------------------------------------------------------------------------------
VgOpen PROCEDURE()
vgFind  STRING(60)
cur     LONG,AUTO
r       LONG,AUTO
pick    LONG
GoW WINDOW('Go to a procedure'),AT(,,280,222),CENTER,MODAL,SYSTEM,GRAY,FONT('Segoe UI',9),ALRT(EscKey)
       PROMPT('&Name:'),AT(6,7),USE(?vgPrompt)
       ENTRY(@s60),AT(34,5,240,12),USE(vgFind),IMM,ALRT(DownKey),ALRT(UpKey),ALRT(PgDnKey),ALRT(PgUpKey),ALRT(EscKey)
       LIST,AT(6,22,268,174),USE(?vgList),VSCROLL,FROM(VgQ),FONT('Consolas',9),FORMAT('36R(2)~Line~@n6@46L(2)~Kind~@s10@400L(2)~Name~@s160@'),ALRT(MouseLeft2),ALRT(EscKey)
       PROMPT('0 of 0'),AT(6,205,170,10),USE(?vgCnt)
       BUTTON('&Go'),AT(184,202,44,14),USE(?vgGo),DEFAULT
       BUTTON('Cancel'),AT(232,202,42,14),USE(?vgCancel)
     END
  code
  ! the text in the editor reaches the preview's source first, so the lines are the editor's
  if sciOn and Sci.GetWindowHandle()
    SciTyped()
    cur = Sci.LineFromPosition(Sci.GetCurrentPos()) + 1
  else
    cur = choice(?BeforeList)
  end
  VgScan(srcBuf)
  open(GoW)
  r = VgNarrow(vgFind, cur)
  do Shown
  accept
    case event()
    of EVENT:OpenWindow
      select(?vgFind)
    of EVENT:CloseWindow
      break
    of EVENT:NewSelection
      if field() = ?vgFind
        update(?vgFind)
        r = VgNarrow(vgFind, 0)
        do Shown
      end
    of EVENT:AlertKey
      case keycode()
      of EscKey
        break
      of MouseLeft2
        if field() = ?vgList then pick = choice(?vgList) ; break.
      of DownKey
        r = choice(?vgList) + 1
        do Move
      of UpKey
        r = choice(?vgList) - 1
        do Move
      of PgDnKey
        r = choice(?vgList) + 10
        do Move
      of PgUpKey
        r = choice(?vgList) - 10
        do Move
      end
    end
    case accepted()
    of ?vgGo
      pick = choice(?vgList)
      break
    of ?vgCancel
      break
    end
  end
  ! the row picked, as the line it goes to - read before the window is closed
  if pick
    get(VgQ, pick)
    if errorcode() then pick = 0 else pick = vgq:ln.
  end
  close(GoW)
  if pick then VgJump(pick).
  return

! the count under the list, the list itself, and the row r selected in it
Shown routine
  ?vgCnt{PROP:Text} = records(VgQ) & ' of ' & records(VgAllQ)
  display(?vgList)
  if r > 0 then ?vgList{PROP:Selected} = r.

! row r of the list selected, kept within the list; the keyboard stays in the box
Move routine
  if r > records(VgQ) then r = records(VgQ).
  if r < 1 and records(VgQ) then r = 1.
  if r > 0 then ?vgList{PROP:Selected} = r.

! ------------------------------------------------------------------------------------
! the procedures, methods and routines of pSrc into VgAllQ, in the order of the text. A line starts one when it has
! a label in column 1 followed by PROCEDURE, FUNCTION or ROUTINE, and stands outside every structure: the PROCEDURE
! lines of a MAP, a CLASS or an INTERFACE only declare one, and are not taken. Structures are counted in the data
! only - from a header or a DATA line to the CODE after it - by the first word of each line (VG:Open1, VG:Open2),
! by END, and by a period that ends one; code holds none that is counted. A line that goes on from the line
! before it, after a |, is not read for either. Two COMPILE or OMIT blocks one right after the other in the data
! are the two ways one build may go: a pair that opens one structure twice opens it once. A PROCEDURE or FUNCTION
! line that no CODE line follows before the next header, or the end of the text, is a prototype - a file of them
! is INCLUDEd in a MAP - and is not taken.
VgScan PROCEDURE(StringTheory pSrc)
s       StringTheory
! #Removed as not used: t     StringTheory
nm      StringTheory
prc     STRING(100)
vgw     STRING(20),AUTO
i       LONG,AUTO
k       LONG,AUTO
n       LONG,AUTO
p       LONG,AUTO
q       LONG,AUTO
lb      LONG,AUTO
cut     LONG,AUTO
dep     LONG
inCd    BYTE
cont    BYTE
inQ     BYTE,AUTO
pend    LONG       ! the row of VgAllQ of a PROCEDURE line no CODE has followed yet
blkEnd  STRING(40) ! the terminator of the COMPILE or OMIT block the data is in; blank = none
blkBase LONG       ! dep where that block began
blkD0   LONG       ! dep where the first of the blocks one after the other began
blkNet  LONG       ! the most any of them has moved dep
blkNow  LONG       ! how far the block that ends moved it
blkAlt  BYTE       ! 1 = a block has just ended, and nothing counted has come since
  code
  free(VgAllQ)
  s.setValue(pSrc)
  s.LineEndings(st:unix)
  s.split('<10>')
  loop i = 1 to s.records()
    s.setValueFromLine(i)
    n = s._DataEnd
    if ~n then cycle.
    ! the label: a letter or _ in column 1, then letters, digits, _ : and .
    lb = 0
    case val(s.valuePtr[1])
    of 65 to 90 orof 97 to 122 orof 95
      lb = 1
      loop while lb < n and VgCh(s.valuePtr[lb + 1], 1)
        lb += 1
      end
    end
    ! the word after it; on a line with no label, its first word
    p = lb + 1
    loop while p <= n and (s.valuePtr[p] = ' ' or s.valuePtr[p] = '<9>')
      p += 1
    end
    q = p
    loop while q <= n and VgCh(s.valuePtr[q], 0)
      q += 1
    end
    vgw = ''
    if q > p and q - p <= size(vgw) then vgw = upper(s.sub(p, q - p)).
    ! a header
    if lb and ~dep and ~cont and (vgw = 'PROCEDURE' or vgw = 'FUNCTION' or vgw = 'ROUTINE')
      if pend
        get(VgAllQ, pend)
        if ~errorcode() then delete(VgAllQ).
        pend = 0
      end
      nm.setValue(s.sub(1, lb))
      blkEnd = ''
      blkAlt = 0
      clear(VgAllQ)
      vga:ln = i
      if vgw = 'ROUTINE'
        vga:kind = 'Routine'
        if prc then nm.append('   in ' & clip(prc)).
        inCd = 1
      else
        vga:kind = choose(nm.containsByte(46), 'Method', 'Procedure') ! <dot>
        prc = nm.getValue()
        inCd = 0
      end
      vga:nm = nm.getValue()
      vga:nmU = upper(vga:nm)
      add(VgAllQ)
      if vgw <> 'ROUTINE' then pend = records(VgAllQ).
      cycle
    end
    ! in code: only the DATA of a ROUTINE starts data again
    if inCd
      if ~lb and vgw = 'DATA' then inCd = 0 ; dep = 0 ; cont = 0.
      cycle
    end
    if ~lb and vgw = 'CODE'
      inCd = 1
      dep = 0
      cont = 0
      pend = 0
      blkEnd = ''
      blkAlt = 0
      cycle
    end
    ! the line without its comment - a ! that is not inside quotes - and the blanks before that
    cut = n
    inQ = 0
    loop k = 1 to n
      if s.valuePtr[k] = '''' then inQ = 1 - inQ.
      if s.valuePtr[k] = '!' and ~inQ then cut = k - 1 ; break.
    end
    loop while cut > 0 and (s.valuePtr[cut] = ' ' or s.valuePtr[cut] = '<9>')
      cut -= 1
    end
    if ~cont
      if vgw and (instring(' ' & clip(vgw) & ' ', VG:Open1, 1, 1) or instring(' ' & clip(vgw) & ' ', VG:Open2, 1, 1)) then dep += 1.
      if dep and (vgw = 'END' or (lb = 3 and ~vgw and upper(s.sub(1, 3)) = 'END')) then dep -= 1.
      ! or an END that is the last word of a line with more on it
      if dep and cut > 3 and q <= cut and ~inQ and upper(s.sub(cut - 2, 3)) = 'END' and ~VgCh(s.valuePtr[cut - 3], 1) then dep -= 1.
    end
    ! a structure ended by a period: a line of periods, or periods at the end of a line
    k = cut
    loop while k > 0 and s.valuePtr[k] = '.'
      if dep then dep -= 1.
      k -= 1
    end
    ! a COMPILE or OMIT block: it ends at the line that holds its terminator, or at once when the directive line's
    ! own comment holds it. A line counted between two blocks parts them
    if blkEnd
      if instring(upper(clip(blkEnd)), upper(s.getValue()), 1, 1)
        blkEnd = ''
        do BlkDone
      end
    elsif ~lb and ~cont and (vgw = 'COMPILE' or vgw = 'OMIT')
      k = q
      loop while k <= n and (s.valuePtr[k] = ' ' or s.valuePtr[k] = '<9>')
        k += 1
      end
      if k < n and s.valuePtr[k] = '('
        if s.valuePtr[k + 1] = ''''
          p = k + 2
          k = p
          loop while k <= n and s.valuePtr[k] <> ''''
            k += 1
          end
          if k <= n and k > p and k - p <= size(blkEnd)
            blkEnd = s.sub(p, k - p)
            blkBase = dep
            if k < n
              if instring(upper(clip(blkEnd)), upper(s.sub(k + 1, n - k)), 1, 1)
                blkEnd = ''
                do BlkDone
              end
            end
          end
        end
      end
    elsif lb or vgw
      blkAlt = 0
    end
    cont = choose(cut > 0 and s.valuePtr[cut] = '|')
  end
  if pend
    get(VgAllQ, pend)
    if ~errorcode() then delete(VgAllQ).
  end

! a COMPILE or OMIT block has ended. Right after another, it is the other way the build may go: dep is what the
! larger of them left, from where the first began
BlkDone routine
  blkNow = dep - blkBase
  if blkAlt
    if blkNow < blkNet then blkNow = blkNet.
    dep = blkD0 + blkNow
    if dep < 0 then dep = 0.
  else
    blkD0 = blkBase
  end
  blkNet = blkNow
  blkAlt = 1

! ------------------------------------------------------------------------------------
! VgQ filled from VgAllQ: every row when pFind is blank, else the rows whose name holds it, in any case. Returns
! the row to select: the last header at or before line pCur, else the first row; 0 = the list is empty.
VgNarrow PROCEDURE(STRING pFind, LONG pCur)
f     STRING(60),AUTO
i     LONG,AUTO
r     LONG
  code
  free(VgQ)
  f = upper(left(pFind))
  loop i = 1 to records(VgAllQ)
    get(VgAllQ, i)
    if errorcode() then break.
    if f and ~instring(clip(f), vga:nmU, 1, 1) then cycle.
    clear(VgQ)
    vgq:ln = vga:ln
    vgq:kind = vga:kind
    vgq:nm = vga:nm
    vgq:nmU = vga:nmU
    add(VgQ)
    if pCur and vga:ln <= pCur then r = records(VgQ).
  end
  if ~r and records(VgQ) then r = 1.
  return r

! ------------------------------------------------------------------------------------
! both panes to source line pLn, as a Ctrl+click goes: with the editor up, where the caret was is kept first, so
! Alt+Left comes back to it and Alt+Right goes on again; with it off, the Before list goes to the line.
VgJump PROCEDURE(LONG pLn)
  code
  if pLn < 1 then return.
  if ~sciOn or ~Sci.GetWindowHandle()
    JumpToLine(pLn)
    select(?BeforeList)
    return
  end
  SciStep(pLn)
  JumpToLine(pLn)
  select(?BeforeSci)

! ------------------------------------------------------------------------------------
! 1 = pC is a character of a name: a letter, a digit or the underline - and with pDots, the colon of a prefix and
! the dot of a method's label as well
VgCh PROCEDURE(STRING pC, BYTE pDots)
  code
  case val(pC)
  of 48 to 57 orof 65 to 90 orof 97 to 122 orof 95
    return 1
  of 58 orof 46
    return pDots
  end
  return 0

! ====================================================================================
! The checks' comments as marks in the editor's margin. After a preview run, each line the run writes a comment
! about a possible bug above has a red circle in the margin between the line numbers and the code; a line it writes
! only a note or a hint above has a blue square. The mouse resting on a mark, or a click on it, shows the comments'
! text under the line. Only the comments the run adds are marked: one the source has already is there to be read.
! The marks are markers of the control - the text does not change - and they are made again at every run.
! ------------------------------------------------------------------------------------
BmMarks PROCEDURE()
o     StringTheory
b     StringTheory                                                                     ! the Before text, by lines
bmW   StringTheory                                                                     ! BmKind's scratch
t     StringTheory
tp    StringTheory
i     LONG,AUTO
j     LONG,AUTO
k     LONG,AUTO
c     BYTE,AUTO
bug   BYTE,AUTO
tl    LONG,AUTO
mh    LONG,AUTO
  code
  free(BmQ)
  if ~sciOn or ~Sci.GetWindowHandle() then return.
  if bmTip then Sci.CallTipCancel() ; bmTip = 0.
  Sci.MarkerDeleteAll(BM:Bug)
  Sci.MarkerDeleteAll(BM:Note)
  Sci.MarkerDefine(BM:Bug, SC_MARK_CIRCLE)
  Sci.MarkerSetFore(BM:Bug, 0000080h)
  Sci.MarkerSetBack(BM:Bug, 02020E0h)
  Sci.MarkerDefine(BM:Note, SC_MARK_SMALLRECT)
  Sci.MarkerSetFore(BM:Note, 0804000h)
  Sci.MarkerSetBack(BM:Note, 0E0A040h)
  ! margin 1, beside the line numbers, holds these two marks and takes clicks - BmClick selects the line, as Scintilla
  ! would; the mouse resting is told after half a second
  Sci.SetMarginTypeN(1, SC_MARGIN_SYMBOL)
  Sci.SetMarginWidthN(1, 16)
  Sci.SetMarginMaskN(1, BM:Mask)
  Sci.SetMarginSensitiveN(1, true)
  Sci.SetMouseDwellTime(500)
  ! the same marks in the After view, on the comment lines themselves: their text is there to read, so no tip
  if aftOn and Aft.GetWindowHandle()
    Aft.MarkerDeleteAll(BM:Bug)
    Aft.MarkerDeleteAll(BM:Note)
    Aft.MarkerDefine(BM:Bug, SC_MARK_CIRCLE)
    Aft.MarkerSetFore(BM:Bug, 0000080h)
    Aft.MarkerSetBack(BM:Bug, 02020E0h)
    Aft.MarkerDefine(BM:Note, SC_MARK_SMALLRECT)
    Aft.MarkerSetFore(BM:Note, 0804000h)
    Aft.MarkerSetBack(BM:Note, 0E0A040h)
  end
  if ~records(PvAftQ) then return.
  ! the After pane's lines, cut as BuildPreviewLists cuts them: line i is row i of PvAftQ
  o.setValue(outBuf)
  o.LineEndings(st:unix)
  o.split('<10>')
  b.setValue(srcBuf)
  b.LineEndings(st:unix)
  b.split('<10>')
  i = 1
  loop while i <= records(PvAftQ)
    if ~BmKind(o, b, i, t, bmW) then i += 1 ; cycle.
    ! the comments that stand together, one above the other, go on one mark
    tp.free()
    bug = 0
    j = i
    loop while j <= records(PvAftQ)
      c = BmKind(o, b, j, t, bmW)
      if ~c then break.
      if c = 1 then bug = 1.
      if aftOn and ~aftBad and Aft.GetWindowHandle() then mh = Aft.MarkerAdd(j - 1, choose(c = 1, BM:Bug, BM:Note)).
      do Wrap
      j += 1
    end
    i = j
    ! the line marked: the source line of the row they stand above - of the last of them, at the end of the text
    tl = 0
    get(PvAftQ, choose(j <= records(PvAftQ), j, j - 1))
    if ~errorcode() then tl = aq:bln.
    if tl < 1 then cycle.
    if tp._DataEnd > size(bmq:tip) - 4 then tp.setLength(size(bmq:tip) - 4) ; tp.append(' ...').
    ! one row a line: comments for the same line from two places go together
    bmq:ln = tl
    get(BmQ, bmq:ln)
    if errorcode()
      clear(BmQ)
      bmq:ln = tl
      bmq:bug = bug
      bmq:tip = tp.getValue()
      add(BmQ)
    else
      if bug then bmq:bug = 1.
      tp.prepend(clip(bmq:tip) & '<10>')
      if tp._DataEnd > size(bmq:tip) then tp.setLength(size(bmq:tip) - 4) ; tp.append(' ...').
      bmq:tip = tp.getValue()
      put(BmQ)
    end
  end
  loop k = 1 to records(BmQ)
    get(BmQ, k)
    if errorcode() then break.
    mh = Sci.MarkerAdd(bmq:ln - 1, choose(bmq:bug = 1, BM:Bug, BM:Note))
  end

! the comment in t onto the end of tp, as lines of at most 100 characters, broken at a space where there is one
Wrap routine
  if tp._DataEnd then tp.append('<10>').
  loop while t._DataEnd > 100
    k = 100
    loop while k > 40 and t.valuePtr[k] <> ' '
      k -= 1
    end
    if t.valuePtr[k] <> ' ' then k = 100.
    tp.append(t.sub(1, k))
    tp.append('<10>')
    t.setValue(t.slice(k + 1))
  end
  tp.append(t)

! ------------------------------------------------------------------------------------
! row pI of the After pane: 1 = a comment about a possible bug that the run adds - its line is changed, and reads
! ! #Possible bug or ! #Possible leak after its indent - 2 = a note or a hint it adds, ! #Note: or ! #Hint:, and
! 0 = anything else. pT is the comment without its indent and its !. A row whose Before line (pB, the source by lines)
! is the same comment, but for blanks at either end, is one the source holds already, only tidied: 0. pW is scratch.
BmKind PROCEDURE(StringTheory pO, StringTheory pB, LONG pI, StringTheory pT, StringTheory pW)
k     LONG,AUTO
c     BYTE,AUTO
u     STRING(16),AUTO
  code
  pT.free()
  get(PvAftQ, pI)
  if errorcode() or aq:txt[1] <> '>' then return 0.
  pT.setValue(pO.getLine(pI))
  k = 1
  loop while k <= pT._DataEnd and (pT.valuePtr[k] = ' ' or pT.valuePtr[k] = '<9>')
    k += 1
  end
  if k + 7 > pT._DataEnd
    pT.free()
    return 0
  end
  u = upper(pT.sub(k, 16))
  if u[1 : 15] = '! #POSSIBLE BUG' or u = '! #POSSIBLE LEAK'
    c = 1
  elsif u[1 : 8] = '! #NOTE:' or u[1 : 8] = '! #HINT:'
    c = 2
  else
    pT.free()
    return 0
  end
  if aq:bln >= 1 and aq:bln <= pB.records()
    pW.setValue(pB.getLine(aq:bln))
    pW.Trim(' <9>')
    if pW._DataEnd and pW.getValue() = pT.slice(k)
      pT.free()
      return 0
    end
  end
  pT.setValue(pT.slice(k + 2))
  pT.clip()
  return c

! ------------------------------------------------------------------------------------
! the mouse rests in the editor (pOn 1): over a mark, the text of that mark is shown. It moves on (0): the text
! goes. Where it rests is in the control's own pixels, the margins first from the left.
BmDwell PROCEDURE(BYTE pOn)
dx    LONG
dy    LONG
m0    LONG,AUTO
m1    LONG,AUTO
  code
  if ~sciOn or ~Sci.GetWindowHandle() then return.
  if ~pOn
    if bmTip then Sci.CallTipCancel() ; bmTip = 0.
    return
  end
  if ~records(BmQ) then return.
  Sci.GetDwell(dx, dy)
  m0 = Sci.GetMarginWidthN(0)
  m1 = Sci.GetMarginWidthN(1)
  if dx < m0 or dx >= m0 + m1 then return.
  BmShow(Sci.LineFromPosition(Sci.PositionFromPoint(m0 + m1, dy)) + 1)

! ------------------------------------------------------------------------------------
! a click in the margin of the marks: the line is selected, as a click beside the line numbers selects it - with Shift
! held, from where the selection starts to that line - and the text of the mark on that line is shown
BmClick PROCEDURE()
ln    LONG,AUTO
an    LONG,AUTO
  code
  if ~sciOn or ~Sci.GetWindowHandle() then return.
  ln = Sci.LineFromPosition(Sci.GetMarginClick())
  if band(Sci.GetMarginKeys(), SCMOD_SHIFT)
    an = Sci.GetAnchor()
    if Sci.PositionFromLine(ln) >= an
      Sci.SetSel(an, Sci.PositionFromLine(ln + 1))
    else
      Sci.SetSel(an, Sci.PositionFromLine(ln))
    end
  else
    Sci.SetSel(Sci.PositionFromLine(ln), Sci.PositionFromLine(ln + 1))
  end
  BmShow(ln + 1)

! ------------------------------------------------------------------------------------
! the text of the mark on source line pLn, shown under the line; a line with no mark shows nothing
BmShow PROCEDURE(LONG pLn)
z     CSTRING(1001),AUTO
  code
  if pLn < 1 or ~band(Sci.MarkerGet(pLn - 1), BM:Mask) then return.
  bmq:ln = pLn
  get(BmQ, bmq:ln)
  if errorcode() then return.
  z = clip(bmq:tip)
  Sci.CallTipShow(Sci.PositionFromLine(pLn - 1), z)
  bmTip = 1

! ====================================================================================
! Find in all files (Ctrl+Shift+F, in the editor or its find row). The find row's text - plain, or as Match case,
! Whole word and Regex have it - is looked for in the file in the editor, as it stands, unsaved typing too; in the
! files it INCLUDEs, and the files those INCLUDE, read from disk as they are saved; and, for a MEMBER module whose
! program module the preview has read, in that program module and the files it INCLUDEs. The INCLUDEs are found as
! the cross-reference finds them: beside the file, or beside the file that INCLUDEs them - so Clarion's own library
! files, which a redirection file finds, are not searched; how many were not found is said. Each line that holds a
! match is a row of the list put in the Changes list's place: the file, the line, its text. Nothing is replaced.
! With the find row away it is shown first, with the selection or the word at the caret in it.
! ------------------------------------------------------------------------------------
FiaRun PROCEDURE()
pp     Preprocessor
mp     QUEUE(LineMapQueue)
       END
rx     vitRegex
src    StringTheory
ex     StringTheory
f      StringTheory
fl     StringTheory
one    StringTheory
pth    StringTheory
lbl    StringTheory
done   StringTheory
nms    StringTheory
miss   StringTheory ! the INCLUDEs not found, upper case, each between bars
nmL    STRING(256)
leaf   STRING(260)
nFiles LONG
nf     LONG
cut    BYTE,AUTO    ! the editor's text holds a NUL byte: it was read only up to it
k      LONG,AUTO
j      LONG,AUTO
n      LONG,AUTO
lnEnd  LONG,AUTO    ! Seen: the end of the line being read
bk     LONG,AUTO    ! Seen: a bracket on it
  code
  if ~sciHas then return.
  if ~sciOn or ~Sci.GetWindowHandle()
    0{PROP:Text} = clip(sciTitle) & ' - Find in all files is a key of the editor: press Edit source, then Ctrl+Shift+F'
    return
  end
  ! typing not yet taken by the preview is taken first, so that the lines found are the lines both panes have
  SciTyped()
  if ~fndUp then SciFindShow(1).
  if ~len(fndZ)
    fndMsg = 'Type the text, then Ctrl+Shift+F again'
    display(?fndMsg)
    return
  end
  fndMsg = ''
  if fndRx and ~RxCompile(rx, fndZ, fndCase, fndWord, fndMsg)
    display(?fndMsg)
    return
  end
  free(FiaQ)
  fiaSrc = sciFile
  fiaNone = 0
  SciTextOf(Sci, src)
  cut = choose(src._DataEnd <> Sci.GetLength())
  nFiles = 1
  nms.setValue(choose(~sciFile, 'the text in the editor', fl.FileNameOnly(sciFile, true)))
  FiaFile(src, '', choose(~sciFile, '(this text)', fl.FileNameOnly(sciFile, true)), rx)
  ! text with no file has no folder to find an INCLUDE in
  if sciFile
    done.setValue('|' & upper(sciFile) & '|')
    pp.Init(sciFile, '', '', 'Release')
    pp.Process(src, ex, mp)
    do Seen
    if eng.progAsked and eng.progOk and eng.progShown and ~done.findChars('|' & upper(clip(eng.progShown)) & '|')
      pth.setValue(eng.progShown,st:clip)
      done.append('|' & upper(pth.getValue()) & '|')
      if f.LoadFile(pth.getValue())
        nFiles += 1
        nms.append(', ' & fl.FileNameOnly(pth.getValue(), true))
        FiaFile(f, pth.getValue(), fl.FileNameOnly(pth.getValue(), true), rx)
        pp.Init(pth.getValue(), '', '', 'Release')
        pp.Process(f, ex, mp)
        do Seen
      else
        nf += 1
      end
    end
  end
  ex.free()
  free(mp)
  n = records(FiaQ)
  if n
    fndMsg = n & choose(n = 1, ' line', ' lines') & ' in ' & nFiles & choose(nFiles = 1, ' file', ' files')
  else
    fndMsg = 'Not found in ' & nFiles & choose(nFiles = 1, ' file', ' files')
  end
  if cut then fndMsg = clip(fndMsg) & '; searched only up to a NUL byte in the editor'.
  if nf then fndMsg = clip(fndMsg) & '; ' & nf & ' INCLUDE ' & choose(nf = 1, 'file', 'files') & ' not found, not searched'.
  if fiaNone then fndMsg = clip(fndMsg) & '; given up in ' & fiaNone & choose(fiaNone = 1, ' file', ' files') & ': the pattern matches no characters too often'.
  if n >= FIA:Max then fndMsg = clip(fndMsg) & '; the first ' & FIA:Max & ' are listed'.
  display(?fndMsg)
  if ~n
    FiaHide()
    return
  end
  ?FiaHdr{PROP:Text} = 'Found: ' & clip(fndMsg) & ' - double-click a line to go to it, Esc closes this list'
  ?FiaHdr{PROP:Tip} = 'Searched: ' & nms.getValue()
  FiaShow()

! the files the last Process read, each searched once, with its name as the INCLUDE wrote it (the line map has it);
! and the INCLUDEs it did not find, counted - each file once, however many INCLUDEs name it
Seen routine
  k = 0
  loop
    k = pp.ErrText.findChars('INCLUDE not found: ', k + 1)
    if ~k then break.
    ! the name runs from after the colon and its blank to the blank before the LAST bracket on its line - the one
    !   that says where it is named; a name can hold a bracket of its own, as C:\Program Files (x86)\ does
    lnEnd = pp.ErrText.findChars('<13,10>', k + 19)
    if ~lnEnd then lnEnd = pp.ErrText._DataEnd + 1.
    j = 0
    bk = pp.ErrText.findChars(' (', k + 19)
    loop while bk and bk < lnEnd
      j = bk
      bk = pp.ErrText.findChars(' (', bk + 1)
    end
    if ~j then j = lnEnd.
    if j > k + 19
      if miss.findChars('|' & upper(pp.ErrText.sub(k + 19, j - k - 19)) & '|') then cycle.
      miss.append('|' & upper(pp.ErrText.sub(k + 19, j - k - 19)) & '|')
    end
    nf += 1
  end
  lbl.setValue('|')
  nmL = ''
  loop k = 1 to records(mp)
    get(mp, k)
    if errorcode() then break.
    if mp.FileName = nmL then cycle.
    nmL = mp.FileName
    if ~instring('|' & upper(clip(nmL)) & '|', upper(lbl.getValue()), 1, 1) then lbl.append(clip(nmL) & '|').
  end
  one.setValue(pp.Seen)
  one.split('|')
  loop k = 1 to one.records()
    one.setValueFromLine(k)
    if ~one._DataEnd then cycle.
    if done.findChars('|' & upper(one.getValue()) & '|') then cycle.
    done.append('|' & upper(one.getValue()) & '|')
    if ~f.LoadFile(one.getValue())
      nf += 1
      cycle
    end
    leaf = fl.FileNameOnly(one.getValue(), true)
    j = instring('|' & upper(clip(leaf)) & '|', upper(lbl.getValue()), 1, 1)
    if j then leaf = lbl.sub(j + 1, len(clip(leaf))).
    nFiles += 1
    nms.append(', ' & clip(leaf))
    FiaFile(f, one.getValue(), leaf, rx)
  end

! ------------------------------------------------------------------------------------
! the lines of pT that hold a match of the find row's text, into FiaQ, one row a line: pShown names the file in the
! list, pPath is the file read - blank for the text in the editor. Plain text: Match case off compares both in
! upper case; Whole word wants no character of a name just before or just after (FiaWord). Regex: pRx, the
! pattern as FiaRun compiled it once for all the files (RxCompile), walked as F3 walks it: the first match on a
! line taken, then on from the next line; a match of no characters stepped over, and after 2,000 of them the
! rest of the file is given up and counted in fiaNone. The text is put in lower case once for the whole walk.
FiaFile PROCEDURE(StringTheory pT, STRING pPath, STRING pShown, vitRegex pRx)
u     StringTheory
z     CSTRING(201),AUTO
n     LONG,AUTO
p     LONG,AUTO
e     LONG ! no AUTO: handed to the class by address before it is set
le    LONG,AUTO
k     LONG,AUTO
q     LONG,AUTO
s     LONG,AUTO
ln    LONG
ls    LONG
scan  LONG
nxt   LONG
none  LONG
txt   &STRING
  code
  if ~pT._DataEnd or records(FiaQ) >= FIA:Max then return.
  ln = 1
  ls = 1
  scan = 1
  nxt = 1
  if fndRx
    txt &= pT.getValuePtr()
    s = 1
    loop while s <= pT._DataEnd and none < 2000                       ! a pattern that keeps matching no characters is given up
      if len(pRx.matchPositions(txt, s, e)) = 0 and ~s then break.    ! s and e come back as the match's first and last character; s 0 = none
      if e >= s
        p = s
        n = e - s + 1
        do Row
        if records(FiaQ) >= FIA:Max then break.
        s = nxt                                                       ! on from the next line: one row a line
        if e >= s then s = e + 1.                                     ! or from after a match that runs on past it
      else
        none += 1
        if ~pRx.kAnchorPos or pRx.matchAttemptStart >= s then s += 1. ! a match of no characters: on from the next one, as matchAll
      end
    end
    if none >= 2000 then fiaNone += 1.
    return
  end
  n = len(fndZ)
  z = fndZ
  u.setValue(pT)
  if ~fndCase
    u.upper()
    z = upper(fndZ)
  end
  p = 1
  loop
    p = u.findChars(z, p)
    if ~p then break.
    if fndWord and (FiaWord(u, p - 1) or FiaWord(u, p + n))
      p += 1
      cycle
    end
    do Row
    if records(FiaQ) >= FIA:Max or nxt > u._DataEnd then break.
    p = nxt
  end

! the line position p is on - counted on from the last one - listed with its first match; nxt = the start of
! the next line, where the search goes on
Row routine
  loop k = scan to p - 1
    if pT.valuePtr[k] = '<10>' then ln += 1 ; ls = k + 1.
  end
  scan = p
  le = pT.findByte(10, p) ! <line feed>
  if ~le then le = pT._DataEnd + 1.
  q = le - 1
  if q >= ls and pT.valuePtr[q] = '<13>' then q -= 1.
  clear(FiaQ)
  fia:shown = pShown
  fia:ln = ln
  fia:path = pPath
  fia:col = p - ls + 1
  fia:mlen = n
  if q >= ls then fia:txt = pT.sub(ls, q - ls + 1).
  add(FiaQ)
  nxt = le + 1

! ------------------------------------------------------------------------------------
! 1 = character pK of pS is one of a name - a letter, a digit, _ or : as the editor's own Whole word reads them
! (sciWords); 0 = it is not, or there is no character there
FiaWord PROCEDURE(StringTheory pS, LONG pK)
  code
  if pK < 1 or pK > pS._DataEnd then return 0.
  return choose(instring(pS.valuePtr[pK], sciWords, 1, 1) > 0)

! ------------------------------------------------------------------------------------
! the lines found in the Changes list's place - the Changes list, the Names list, the Copies list and their row of
! buttons out of sight - the first row selected
FiaShow PROCEDURE()
fiw     LONG,AUTO
  code
  fiaOn = 1
  copiesOn = 0
  hide(?ChangeList) ; hide(?NamesList) ; hide(?nmFind) ; hide(?CopiesList) ; hide(?cpHdr)
  ?NamesBtn{PROP:Text} = choose(namesOn = 1, choose(shortCap = 1, 'C&hg', 'C&hanges'), choose(shortCap = 1, 'N&m', 'Na&mes'))
  hide(?ChgColorBtn) ; hide(?SortBtn) ; hide(?PrevChg) ; hide(?NextChg) ; hide(?ChangesHdr)
  ChgApplyShow()
  FiaPlace()
  fiw = ?FiaList{PROP:Width}
  if fiw > 200 then ?FiaList{PROPLIST:Width, 3} = fiw - 132.
  unhide(?FiaHdr) ; unhide(?FiaList)
  display(?FiaList)
  if records(FiaQ) then ?FiaList{PROP:Selected} = 1.

! ------------------------------------------------------------------------------------
! the lines found away, and the Changes list or the Names list - whichever the Names button last chose - back
FiaHide PROCEDURE()
  code
  if ~fiaOn then return.
  fiaOn = 0
  hide(?FiaList) ; hide(?FiaHdr)
  NamesMode()
  ChgApplyShow()

! ------------------------------------------------------------------------------------
! the lines found where the Changes list is, its heading where the Changes list's heading is, up to the Names
! button: ResizeControls places the Changes list, and this follows it. A property is set only when it differs.
FiaPlace PROCEDURE()
lx  LONG,AUTO
fpw LONG,AUTO
  code
  if ~fiaOn then return.
  lx = ?ChangeList{PROP:Xpos}
  if ?FiaList{PROP:Xpos} <> lx then ?FiaList{PROP:Xpos} = lx.
  if ?FiaList{PROP:Ypos} <> ?ChangeList{PROP:Ypos} then ?FiaList{PROP:Ypos} = ?ChangeList{PROP:Ypos}.
  if ?FiaList{PROP:Height} <> ?ChangeList{PROP:Height} then ?FiaList{PROP:Height} = ?ChangeList{PROP:Height}.
  fpw = ?ChangeList{PROP:Width}
  if ?FiaList{PROP:Width} <> fpw
    ?FiaList{PROP:Width} = fpw
    if fpw > 200 then ?FiaList{PROPLIST:Width, 3} = fpw - 132.
  end
  if ?FiaHdr{PROP:Xpos} <> lx then ?FiaHdr{PROP:Xpos} = lx.
  if ?FiaHdr{PROP:Ypos} <> ?ChangesHdr{PROP:Ypos} then ?FiaHdr{PROP:Ypos} = ?ChangesHdr{PROP:Ypos}.
  fpw = ?NamesBtn{PROP:Xpos} - lx - 4
  if fpw < 40 then fpw = 40.
  if ?FiaHdr{PROP:Width} <> fpw then ?FiaHdr{PROP:Width} = fpw.

! ------------------------------------------------------------------------------------
! Enter or a double-click on a line found. In another file: that file in the viewer, at the line. In the text in
! the editor: the caret to the line, as Go to a procedure goes - Alt+Left comes back - with the match selected
! while the line still has room for it.
FiaGo PROCEDURE()
r     LONG,AUTO
a     LONG,AUTO
  code
  r = choice(?FiaList)
  if ~r then return.
  get(FiaQ, r)
  if errorcode() then return.
  if fia:path
    SciPlain()
    ViewerGo(fia:path, fia:ln, '', -1)
    return
  end
  VgJump(fia:ln)
  if ~sciOn or ~Sci.GetWindowHandle() then return.
  a = Sci.PositionFromLine(fia:ln - 1) + fia:col - 1
  if a + fia:mlen <= Sci.GetLineEndPosition(fia:ln - 1) then Sci.SetSel(a, a + fia:mlen).

! ------------------------------------------------------------------------------------
! 1 when pFn is there and holds 0 bytes. StringTheory's LoadFile answers false with no Windows error for such a
! file - and in the same way for a file that is not there, and for one too big to load - so a caller tells the
! empty file, which opens empty, from the other two, which must not, by asking the folder.
FileNoBytes PROCEDURE(STRING pFn)
fq   QUEUE(File:queue),PRE(fnq)
     END
  code
  directory(fq, clip(pFn), ff_:NORMAL + ff_:READONLY + ff_:HIDDEN + ff_:SYSTEM)
  if records(fq) <> 1 then return 0.
  get(fq, 1)
  return choose(fnq:size = 0)

! A WRITE THAT FAILS PART-WAY MUST NOT EMPTY THE FILE. SaveFile empties the file it opens and then writes, so a
! full disk or a share that goes away in between leaves the rules or the profiles cut short, with no copy kept.
! The new text goes to name.tmp beside the file first, and takes the file's place only once it is all written:
! a write that fails loses only the .tmp. MoveFileEx replaces the file in one step (MOVEFILE_REPLACE_EXISTING,
! 1) and has it on the disk before it returns (MOVEFILE_WRITE_THROUGH, 8). 0 = not saved, pSt.LastError says why.
SaveReplacing PROCEDURE(StringTheory pSt, STRING pFn)
tmpC  CSTRING(st:MAX_PATH + 5),AUTO
fnC   CSTRING(st:MAX_PATH + 1),AUTO
  code
  fnC  = clip(pFn)
  tmpC = fnC & '.tmp'
  if ~pSt.SaveFile(tmpC)
    remove(tmpC)
    return 0
  end
  if ~VsMoveFileEx(tmpC, fnC, 1 + 8)
    ! another program may have the file open in a way that lets it be written but not replaced. All of the new text is
    ! in the .tmp by now, so writing the file itself can lose nothing
    if pSt.SaveFile(fnC)
      remove(tmpC)
      return 1
    end
    pSt.ErrorTrap('SaveReplacing', 'The new text is in ' & tmpC & ', which could not take the place of the file.')
    return 0
  end
  return 1
