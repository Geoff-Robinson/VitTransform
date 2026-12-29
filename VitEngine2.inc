! VitEngine2 Class - the engine of VitTransform with its built-in passes
! (c) 2019-2026 Geoffrey C. Robinson.  vitessegr AT gmail DOT com
! Released under the MIT License - see LICENSE.
!
! VitEngine2 is the class a program declares: it is VitEngine (VitEngine.inc) and the built-in passes,
! one method each, whose code is in VitEngine2.clw, with DoBuiltin, which runs them by name, and
! PoolHintFill. VitEngine declares those two as well, so that its own code can call them; an
! object of this class runs the ones here.
!
  INCLUDE('VitEngine.inc'),ONCE

VitEngine2          CLASS(VitEngine),TYPE,MODULE('VitEngine2.clw'),LINK('VitEngine2.clw',STRINGTheoryLinkMode),DLL(STRINGTheoryDLLMode)
DoBuiltin              Procedure(LONG pRow, StringTheory pLog),LONG,virtual            ! change count; may set wantReparse
BuiltinInlineSingleUse Procedure(StringTheory pLog),LONG,virtual                       ! v = <expr> immediately followed by a statement reading v ONCE -> the expression
BuiltinDropValueCopy   Procedure(StringTheory pLog),LONG,virtual                       ! a scratch object that only ever holds a COPY of another object's value, and only reads it, is that object
BuiltinTakeOverValue   Procedure(StringTheory pLog),LONG,virtual                       ! a scratch loaded with a copy of a local nothing mentions again is that local
BuiltinChangeBeforeSplit Procedure(StringTheory pLog),LONG,virtual                     ! a change made to every line of a split, one line at a time, is one change to the value before the split
BuiltinLineSearchToInLine Procedure(StringTheory pLog),LONG,virtual                    ! a loop that searches the lines for a value, one line at a time, is one inLine() call
BuiltinByteLoopToCall  Procedure(StringTheory pLog),LONG,virtual                       ! a byte-by-byte loop over the value is one StringTheory call - count, containsChar or findChar
BuiltinDeadValueWrite  Procedure(StringTheory pLog),LONG,virtual                       ! a value written to a StringTheory that nothing reads before the next write is a line that does nothing
BuiltinDeadLinesWrite  Procedure(StringTheory pLog),LONG,virtual                       ! a split whose lines nothing reads before the next split or freeLines did work nothing used
BuiltinCheckDeleteInLoop Procedure(StringTheory pLog),LONG,virtual                     ! REPORTS ONLY - deleteLine in a forward loop over the same lines skips the line after each delete
BuiltinFirstAddIsSet   Procedure(StringTheory pLog),LONG,virtual                       ! a += that is a zero-initialised local's FIRST write is an =, and the local can be AUTO
BuiltinLoopBlankRecords Procedure(StringTheory pLog),LONG,virtual                      ! the trailing-blank-record loop after a split. REPORTS ONLY - it names each site and, where it refuses, which of the seven guards said no
BuiltinClipAtSplit     Procedure(StringTheory pLog),LONG,virtual                       ! every read of a split's lines clips -> the clip moves onto the split, and the reads give theirs up
BuiltinDropLineBuffer  Procedure(StringTheory pLog),LONG,virtual                       ! a scratch object that only ever holds ONE LINE is the source object itself
BuiltinDeadTrim        Procedure(StringTheory pLog),LONG,virtual                       ! a trim()/clip() of a line from a lone-space split has nothing to strip: commented out
BuiltinCutToSplit      Procedure(StringTheory pLog),LONG,virtual                       ! a value cut at its first separator into a head and a tail is a split: line 1 and the lines after it
BuiltinSplitInPlace    Procedure(StringTheory pLog),LONG,virtual                       ! a scratch copied only to be split is the source split in place, joined back before the source is read again
BuiltinResplitToLines  Procedure(StringTheory pLog),LONG,virtual                       ! a joined range of lines split again on the same separator is those lines: the copy folds into the object
BuiltinTrimAtSplit     Procedure(StringTheory pLog),LONG,virtual                       ! every line read from a split is trimmed as it is loaded: the split trims them
BuiltinMergeDisjointLocals Procedure(StringTheory pLog),LONG,virtual                   ! two StringTheory locals never in use at once are one
BuiltinRepairNotes     Procedure(StringTheory pLog),LONG,virtual                       ! a note this tool wrote onto the end of a comment with no "!" of its own gets one - comment text only
BuiltinByteNotes       Procedure(StringTheory pLog),LONG,virtual                       ! findByte(46) and containsByte(46) get a comment naming the character, when the line has none that does
BuiltinPossibleLeak    Procedure(StringTheory pLog),LONG,virtual                       ! an object NEWed and not disposed on a way out of the procedure gets a comment above that way out
BuiltinPossibleRowLeak Procedure(StringTheory pLog),LONG,virtual                       ! a queue freed, or a row deleted, while its rows still hold what was NEWed into them gets a comment above that line
BuiltinErrorReadLate   Procedure(StringTheory pLog),LONG,virtual                       ! ERROR() or ERRORCODE() read after another statement has set the error state again gets a comment above the line that reads it
BuiltinPossibleOpenPair Procedure(StringTheory pLog, BYTE pMore),LONG,virtual          ! a LOGOUT, SETCURSOR, LOCK or OPEN closed further down, and a RETURN that leaves before it is, gets a comment above that RETURN
BuiltinUncalledProc    Procedure(StringTheory pLog),LONG,virtual                       ! a procedure a MAP of the file declares that nothing in the file calls gets a comment above its line in the MAP
BuiltinShadowedName    Procedure(StringTheory pLog),LONG,virtual                       ! a local with the name of one of the file's own, or of a field of SELF, gets a comment above its declaration
BuiltinLeftInDebug     Procedure(StringTheory pLog),LONG,virtual                       ! a line that calls STOP or MESSAGE, and a debug line, each get a comment above them
BuiltinRoutineReturns  Procedure(StringTheory pLog),LONG,virtual                       ! a RETURN inside a ROUTINE gets a comment above its line: it leaves the whole procedure
BuiltinExecuteRange    Procedure(StringTheory pLog),LONG,virtual                       ! an EXECUTE with no ELSE whose number is seen to go out of range gets a comment above its line
BuiltinPaddedString    Procedure(StringTheory pLog),LONG,virtual                       ! a fixed STRING joined with its padding, or whose LEN is tested, gets a comment above its line
BuiltinPictureWidth    Procedure(StringTheory pLog, BYTE pShow),LONG,virtual           ! a control whose picture is not the size of its field gets a comment: pShow 0 one typed into, 1 one that only shows it, 2 an @n with no sign
BuiltinNumberRange     Procedure(StringTheory pLog),LONG,virtual                       ! a number a BYTE, SHORT, USHORT, LONG or ULONG cannot hold, stored, compared or counted to, gets a comment
BuiltinNeverEqual      Procedure(StringTheory pLog, BYTE pMode),LONG,virtual           ! a compare that is not what it looks like gets a comment: pMode 0 a number with a text that has no digits, 1 a STRING with a longer text
BuiltinQueueScanGet    Procedure(StringTheory pLog),LONG,virtual                       ! a QUEUE searched from the top for one row becomes a keyed GET
BuiltinCountOnce       Procedure(StringTheory pLog),LONG,virtual                       ! a queue read whole inside a loop over it, to count one value, is counted once
BuiltinEmptyFromEnd    Procedure(StringTheory pLog, BYTE pHint),LONG,virtual           ! a queue emptied from the front: emptied from the end (0), or a hint (1)
BuiltinAddSortHint     Procedure(StringTheory pLog),LONG,virtual                       ! a QUEUE sorted again after every ADD in a loop: a hint
BuiltinFileOpen        Procedure(StringTheory pLog, BYTE pLocal),LONG,virtual          ! pLocal 0: a file opened and never closed in a procedure gets a note; 1: a local FILE used unopened gets a comment
BuiltinThreadGlobal    Procedure(StringTheory pLog),LONG,virtual                       ! a STARTed procedure that writes shared data not declared THREAD gets a comment
BuiltinUnusedParam     Procedure(StringTheory pLog),LONG,virtual                       ! a procedure parameter nothing in the procedure names gets a note
BuiltinSmallerScope    Procedure(StringTheory pLog),LONG,virtual                       ! a global one procedure uses, or a local one routine uses, gets a note: it could be declared there
BuiltinCloseParameter  Procedure(StringTheory pLog),LONG,virtual                       ! a CLOSE, FREE or DISPOSE of a FILE or QUEUE the procedure was given as a parameter gets a note above it
BuiltinIndexRange      Procedure(StringTheory pLog),LONG,virtual                       ! a subscript seen to run past the end of its array or string, or before its start, gets a comment above it
BuiltinStringZero      Procedure(StringTheory pLog),LONG,virtual                       ! a string variable compared with the number 0 gets a comment: the compare is numeric
BuiltinUntestedWrite   Procedure(StringTheory pLog),LONG,virtual                       ! a statement that changes or opens a FILE, with no ERRORCODE() test after it, gets a comment
BuiltinImplicitVars    Procedure(StringTheory pLog, BYTE pAll),LONG,virtual            ! an implicit variable (n#, r$, s") a procedure only reads or only sets gets a comment; pAll 1 every one, as a note
BuiltinRealToInteger   Procedure(StringTheory pLog),LONG,virtual                       ! a whole-number variable given a multiplication or a division by a number with a fraction gets a comment above its line
BuiltinStringAsFlag    Procedure(StringTheory pLog),LONG,virtual                       ! a STRING tested as true or false, or a number compared with a blank text, gets a comment above its line
BuiltinLoopLimitChanged Procedure(StringTheory pLog),LONG,virtual                      ! a LOOP whose body changes the variable it counts up to gets a comment above that line
BuiltinNotCompare      Procedure(StringTheory pLog),LONG,virtual                       ! a NOT straight in front of a comparison with = gets a note above its line
BuiltinRefAssign       Procedure(StringTheory pLog),LONG,virtual                       ! = written where a reference needs &=, or &= for a plain variable, gets a comment above its line
BuiltinUncheckedPosition Procedure(StringTheory pLog),LONG,virtual                     ! a position a search answered, used with no test that it found anything, gets a comment above that line
BuiltinChooseByNumber  Procedure(StringTheory pLog),LONG,virtual                       ! a two-value CHOOSE picked by a position, a code or a count gets a comment above its line
BuiltinRoutineDataLasts Procedure(StringTheory pLog),LONG,virtual                      ! a routine's own variable tested before the routine sets it gets a comment above the test
BuiltinBlockEndMarker  Procedure(StringTheory pLog),LONG,virtual                       ! an OMIT or COMPILE whose end marker is written again on its own line gets a comment above it
BuiltinDeadCaseValue   Procedure(StringTheory pLog),LONG,virtual                       ! a CASE value that an earlier OF of the same CASE already takes gets a comment above its OF
BuiltinUnknownControl  Procedure(StringTheory pLog),LONG,virtual                       ! an OF on FIELD(), ACCEPTED(), SELECTED() or FOCUS() naming a control the procedure's window does not have gets a comment above it
BuiltinRepeatedTest    Procedure(StringTheory pLog),LONG,virtual                       ! a test written twice in one IF, or twice in one condition, gets a comment above its line
BuiltinLitLoneMark     Procedure(StringTheory pLog),LONG,virtual                       ! a single < or { inside quotes that starts no character code or repeat count gets a comment above its line
BuiltinSelfCompare     Procedure(StringTheory pLog),LONG,virtual                       ! a variable compared with itself or assigned to itself gets a comment above its line
BuiltinUseAfterDispose Procedure(StringTheory pLog),LONG,virtual                       ! a reference used straight after its DISPOSE gets a comment above the line that uses it
BuiltinPoolLocals      Procedure(StringTheory pLog),LONG,virtual                       ! the StringTheory locals of a procedure marked #pool are borrowed from the pool VitStPool.inc declares
BuiltinPoolHint        Procedure(StringTheory pLog),LONG,virtual                       ! a procedure that builds StringTheory objects on every call, and is called in a loop, gets a comment above its PROCEDURE line
PoolHintFill           Procedure(StringTheory pLog, BYTE pFile),LONG,PROC,virtual      ! the line numbers of PoolHint's comments, put in when the file is finished; pFile = 1 when the text goes to a file
TypeHoldsName          Procedure(STRING pTypeU),BYTE                                   ! a type written with a name in its brackets - STRING(NameLen) - whose size may differ where it is read
StartAtLeastOne        Procedure(LONG pS, LONG pE),BYTE                                ! is the start position in tokens pS..pE 1 or more on every run - InstringToST, InstringSliceToST
StaleRead              Procedure(STRING pStU, LONG pFirst, LONG pLast, *STRING pMemU),LONG ! the first read of a StringTheory's buffer that may go past its value, 0 = none; pMemU = the member it reads through
RowCarriesOn           Procedure(LONG pFrom),LONG                                      ! 1 = a bar carries the row at pFrom on to the next one: what is deleted up to the line's end takes that row too
PastValueEnd           Procedure(STRING pTxU, LONG pY, STRING pBufU, LONG pLast),LONG  ! may a read of a StringTheory's buffer go past the end of its value - TakeOverValue, DropValueCopy
BuiltinUntestedNull    Procedure(StringTheory pLog),LONG,virtual                       ! a reference used with no NULL test, in a procedure that tests it for NULL elsewhere, gets a comment above the line that uses it
BuiltinUntestedGet     Procedure(StringTheory pLog),LONG,virtual                       ! a queue field read after a GET with no errorcode() test between gets a comment above the line that reads it
BuiltinGetKeyUnset     Procedure(StringTheory pLog),LONG,virtual                       ! a GET of a queue by a field, straight after a GET, ADD or PUT of it with the field not set between, gets a comment above it
BuiltinLoopNeverChanges Procedure(StringTheory pLog),LONG,virtual                      ! a loop whose test nothing in the loop can change gets a comment above the line the test is on
BuiltinSameBranches    Procedure(StringTheory pLog),LONG,virtual                       ! an IF whose two halves hold the same code gets a comment above it
BuiltinDeleteInLoop    Procedure(StringTheory pLog),LONG,virtual                       ! a DELETE in a loop counting up through the same queue gets a comment above its line
BuiltinDisplayInLoop   Procedure(StringTheory pLog),LONG,virtual                       ! a DISPLAY with nothing named, inside a LOOP, gets a #Hint above its line
BuiltinConcatInLoop    Procedure(StringTheory pLog),LONG,virtual                       ! x = clip(x) & ... inside a LOOP, x a long STRING, gets a #Hint above its line
BuiltinFileReadWhole   Procedure(StringTheory pLog),LONG,virtual                       ! a file read whole to keep the records of one value, when a KEY begins with that field, gets a #Hint naming it
BuiltinRoutineDataHint Procedure(StringTheory pLog),LONG,virtual                       ! a StringTheory or QUEUE in the DATA of a routine DOne inside a LOOP gets a #Hint above its line
BuiltinOpenCloseInLoop Procedure(StringTheory pLog),LONG,virtual                       ! an OPEN and a CLOSE of the same thing inside one LOOP get a #Hint above the OPEN
BuiltinPropInLoopTest  Procedure(StringTheory pLog),LONG,virtual                       ! a property read in a LOOP WHILE or UNTIL test gets a #Hint above the LOOP
BuiltinGuardRoutineDo  Procedure(StringTheory pLog),LONG,virtual                       ! do R becomes if C then do R. where R, which has DATA, would do nothing unless C
BuiltinHoistPureCall   Procedure(StringTheory pLog),LONG,virtual                       ! upper(V) or lower(V) of a STRING local a LOOP does not change is worked out once, before it
BuiltinWordListGuard   Procedure(StringTheory pLog),LONG,virtual                       ! instring(' ' & X & ' ', L, 1, 1) on a fixed word list gets a length test in front of it
BuiltinSwapForCopy     Procedure(StringTheory pLog),LONG,virtual                       ! a queue copied row by row from another that is then emptied: the two references change places
BuiltinIncludeBrackets Procedure(StringTheory pLog),LONG,virtual                       ! an INCLUDE written without brackets is written with them: INCLUDE 'x.clw' -> INCLUDE('x.clw'), the one-argument form only
BuiltinClippedCompare  Procedure(StringTheory pLog),LONG,virtual                       ! two values that are clipped lines of a split compare by length first, then bytes
BuiltinDirectReadEquals Procedure(StringTheory pLog),LONG,virtual                      ! a compare of two StringTheorys with a side read straight from the buffer becomes equals(), as st-equals writes the getValue() one
                                                                                       !   moves to the read and the store line goes. MOVES CODE: opt-in, own group, OFF
BuiltinCombineLiterals Procedure(StringTheory pLog),LONG,virtual                       ! 'abc' & 'xyz' -> 'abcxyz'; '<13><10>' -> '<13,10>' (vtxaDiff port)
BuiltinDoubledBrackets Procedure(StringTheory pLog),LONG,virtual                       ! foo((x)) -> foo(x) (vtxaDiff port)
BuiltinCheckCase       Procedure(StringTheory pLog),LONG,virtual                       ! case 'x' -> case val('x') -> integers + name comments (vtxaDiff checkCaseStatements + checkVals)
OneCharSel             Procedure(LONG pSelS, LONG pSelE, LONG pAtTok),LONG,virtual     ! is the text in these tokens provably ONE character? don't know says 0
CaseValueOn            Procedure(),LONG,virtual                                        ! does CheckCaseStatements run in this run?
BuiltinCheckReplaces   Procedure(StringTheory pLog),LONG,virtual                       ! replace() arg cleanup + replaceByte/removeByte (vtxaDiff port)
BuiltinCheckRemoves    Procedure(StringTheory pLog),LONG,virtual                       ! remove() arg cleanup + removeByte (vtxaDiff port)
BuiltinCheckSplits     Procedure(StringTheory pLog),LONG,virtual                       ! st.split() positional booleans -> st:clip / st:left
BuiltinCheckInLine     Procedure(StringTheory pLog),LONG,virtual                       ! st.inline() -> st:noCase / st:wholeLine / st:begins / st:clip
BuiltinCheckCat        Procedure(StringTheory pLog),LONG,virtual                       ! cat -> Append incl. literal truncation (vtxaDiff port)
BuiltinUnusedVars      Procedure(StringTheory pLog),LONG,virtual                       ! comment out unused declarations; internal OVER-cascade (vtxaDiff CheckForUnusedVars)
BuiltinUnusedRoutines  Procedure(StringTheory pLog),LONG,virtual                       ! comment out unreferenced ROUTINEs; DO-cascade via wantReparse
BuiltinUnreachableCode Procedure(StringTheory pLog),LONG,virtual                       ! comment statements after an unconditional transfer, per scope
BuiltinUnusedAssignments Procedure(StringTheory pLog),LONG,virtual                     ! comment dead stores (whole-var assignments to never-read locals)
BuiltinHoistNeutralTest Procedure(StringTheory pLog),LONG,virtual                      ! a test against a literal with no letters moves above the case fold it reads, when nothing can read the fold on the jump path
BuiltinAlwaysTrueTest  Procedure(StringTheory pLog),LONG,virtual                       ! an IF on clip() or left() of a number is always true: the IF and its ELSE side are commented out, its own code kept
BuiltinHoistCommonBranchCode Procedure(StringTheory pLog),LONG,virtual                 ! one hoist per pass, wantReparse -> fixpoint peels a run one line at a time
BuiltinMergeAdjacentCase Procedure(StringTheory pLog),LONG,virtual                     ! two tests of one expression, one after the other, become one CASE
BuiltinMergeSameTest   Procedure(StringTheory pLog),LONG,virtual                       ! a second IF with the same test as the one before it becomes part of it
ObjectMayEscape        Procedure(STRING pRootU, LONG pScope),BYTE,virtual              ! something in the scope may keep the object, or point at a field of it
TestHasField           Procedure(LONG pS, LONG pE),BYTE,virtual                        ! the expression names a field, by a dot
NewRunsCode            Procedure(LONG pTok),BYTE,virtual                               ! pTok is a NEW that may run a constructor of the program's
ConstName              Procedure(STRING pNameU, LONG pTok, LONG pDepth=0),BYTE,virtual ! 1 = an EQUATE of a constant, TRUE or FALSE; 2 = an EQUATE that may name a variable; 0 = neither
SelectorNames          Procedure(LONG pS, LONG pE, StringTheory pNames, *BYTE pLocal, *BYTE pAlias),virtual ! the variables an expression reads, and whether a call or a second name can change one
BuiltinIfChainToCase   Procedure(StringTheory pLog),LONG,virtual                       ! collapse an OR-chain of equality tests on ONE repeated PURE expression into a CASE;
                                                                                       !   bodies/ELSE/terminator untouched; refuses the whole IF on anything unusual
BuiltinKnownRanges     Procedure(StringTheory pLog),LONG,virtual                       ! value-range walk over each proc/method main code: `if C then S.` with C provably TRUE -> S; choose(C,A,B) with C decided -> A
                                                                                       !   or B; recv.sub(q, x - q + 1) -> recv.slice(q, x) when q and x are BOTH rk:posBound; every undecided comparison is left alone
BuiltinDeadGuard       Procedure(StringTheory pLog),LONG,virtual                       ! delete a guard THIS TOOL emitted when an earlier one proves it cannot fire
BuiltinDeadLeft        Procedure(StringTheory pLog),LONG,virtual                       ! drop a left() that provably has nothing to strip - the receiver was Trim()med above and the read starts at character 1
BuiltinTrailingSpaces  Procedure(StringTheory pLog),LONG,virtual                       ! per proc/method, per local StringTheory: find a top-level point from which EVERY use is blind to trailing
                                                                                       !   spaces AND cannot create any, insert recv.clip() there (once), and simplify the uses below it
BuiltinKeywordCase     Procedure(StringTheory pLog),LONG,virtual                       ! recase type='r' keyword tokens to STYLE(lower|upper|title); identifiers untouched
BuiltinSplitStatements Procedure(StringTheory pLog),LONG,virtual                       ! split `a=1 ; b=2` at top-level ';' onto separate lines at the same indent; bail on any line with a level mark
BuiltinChooseClip      Procedure(StringTheory pLog),LONG,virtual                       ! drop a dead clip() from the END of any ARM of a choose() assigned to a STRING - any number of arms, which is why it cannot be rules
BuiltinInstringToST    Procedure(StringTheory pLog, BYTE pLit=0),LONG,virtual          ! instring(needle, hay, 1[, start]) on a STRING variable becomes st.findChars(needle,
                                                                                       !   start,, hay) on a StringTheory already in scope - none in scope, no change
BuiltinInstringSliceToST Procedure(StringTheory pLog),LONG,virtual                     ! instring(x, st.valuePtr[lo : hi], 1[, start]) becomes st.findChars(x[, start][, hi]) - always on
BuiltinBracketAndOr    Procedure(StringTheory pLog),LONG,virtual                       ! where AND sits beside OR or XOR at one level, each AND run is bracketed - group and-or-brackets, off
BuiltinRejoinWrapped   Procedure(StringTheory pLog),LONG,virtual                       ! the inverse of SplitWideLines: a statement wrapped over two lines that would now FIT on one is put back. OPT-IN, own group, OFF
BuiltinExpandOneLiners Procedure(StringTheory pLog),LONG,virtual                       ! inline `if C then S. [else T.]` (THEN or the ';' separator form) -> block
                                                                                       !   form; flat single IF only, bail on extra-';'/ELSIF/nested/comment
BuiltinBlockEndStyle   Procedure(StringTheory pLog),LONG,virtual                       ! whole-line block terminator '.' <-> END via STYLE(end|period); inline/stacked terminators left
BuiltinContOp          Procedure(StringTheory pLog),LONG,virtual                       ! BUILTIN ContOp - which side of a wrapped line s break the AND/OR/& sits on
BuiltinReindent        Procedure(StringTheory pLog),LONG,virtual                       ! normalise executable block-body indent to WIDTH(n) from level marks; col-1
                                                                                       !   labels/data sections skipped; stack anchored to each opener's indent
BuiltinAutoCheck       Procedure(StringTheory pLog),LONG,virtual                       ! ADD/REMOVE ,AUTO on SAFE/UNSAFE simple locals
BuiltinMergeGuardChain Procedure(StringTheory pLog),LONG,virtual                       ! consecutive single-line IFs setting the SAME thing -> one
BuiltinInstringOrder   Procedure(StringTheory pLog),LONG,virtual                       ! an INSTRING whose first argument is longer than its second can hold - it never finds anything - gets a comment above its line
BuiltinInstringStep    Procedure(StringTheory pLog),LONG,virtual                       ! an INSTRING with no step, looking for more than one character in a text that is not a table, gets a comment above its line
BuiltinOmittedUnchecked Procedure(StringTheory pLog),LONG,virtual                      ! a parameter the caller may leave out, passed by address and used with no OMITTED() test, gets a comment above its first use
BuiltinRefCompare      Procedure(StringTheory pLog),LONG,virtual                       ! = written where &= was meant, for a reference that is a field (self.q = NULL) or between two references in a test, gets a comment above its line
BuiltinBareConstantTest Procedure(StringTheory pLog),LONG,virtual                      ! a constant that stands alone as a part of an OR or an AND in a test (x = 'A' or 'B') gets a comment above its line
BuiltinEndlessLoop     Procedure(StringTheory pLog),LONG,virtual                       ! a plain LOOP that nothing inside it can leave gets a comment above it
BuiltinZeroDivisor     Procedure(StringTheory pLog),LONG,virtual                       ! a division by a value the code shows to be 0 - a loop counter on its first pass from 0, a name just tested = 0 - gets a comment above its line
BuiltinWholeProduct    Procedure(StringTheory pLog),LONG,virtual                       ! a product of whole-number variables stored in a REAL or a DECIMAL, which is worked out as a LONG first, gets a hint above its line
BuiltinFormatWidth     Procedure(StringTheory pLog),LONG,virtual                       ! FORMAT() of a DECIMAL with a number picture too narrow for it gets a note above its line
InProgramCode          Procedure(LONG pTok),BYTE,virtual                               ! 1 = the token is in the PROGRAM's own code, its routines included
MainRuns               Procedure(LONG pTok),BYTE,virtual                               ! 1 = the word may let code run that changes the data the PROGRAM declares
ProgramDataFar         Procedure(),BYTE,virtual                                        ! 1 = code this file does not hold may use the data the PROGRAM declares
BuiltinUnboundRef      Procedure(StringTheory pLog),LONG,virtual                       ! a reference a procedure declares and uses but never points at anything (no &=) gets a comment above its first use
StealEffect            Procedure(STRING pTailU, LONG pNameTok),BYTE,virtual            ! a _StealValue(...) or _SetValuePointer(...) named at pNameTok: 1 = it may free the object's lines, 2 = it keeps them and gives its buffer a second name, 0 = neither, or another method
BareErrRead            Procedure(LONG pTok, LONG pSc),BYTE,virtual                     ! an object named alone at pTok, in scope pSc: 1 = what it is handed to may read its lastError or winErrorCode
FreeOfLines            Procedure(LONG pNameTok),BYTE,virtual                           ! the free call named at pNameTok: 0 = it keeps the lines, 1 = it frees them, 2 = it may
FreeKeepsLines         Procedure(LONG pTok),BYTE,virtual                               ! a free(...) whose arguments, from its first at pTok, are each the literal 0 or FALSE: 1 = it empties the value and keeps the lines, as free() does
BuiltinNoReturnValue   Procedure(StringTheory pLog),LONG,virtual                       ! a procedure that returns a value, whose code can reach its end without a RETURN of one, gets a comment
BuiltinLoopCounterSet  Procedure(StringTheory pLog),LONG,virtual                       ! a counted LOOP whose counter is given a new value inside it, or that holds a LOOP counting with the same name, gets a comment above that line
BuiltinRealEquals      Procedure(StringTheory pLog),LONG,virtual                       ! an SREAL or a BFLOAT4 tested with = or <> against a number with a fraction binary holds only nearly gets a comment above its line
BuiltinClockMidnight   Procedure(StringTheory pLog),LONG,virtual                       ! one reading of CLOCK() taken from another, in a procedure that makes no allowance for midnight, gets a comment above its line
BuiltinNextNoSet       Procedure(StringTheory pLog),LONG,virtual                       ! a file the procedure opens and reads with NEXT or PREVIOUS, with no SET or RESET of it anywhere in the procedure, gets a comment above the first read
                    END
