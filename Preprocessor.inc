! (c) 2019-2026 Geoffrey C. Robinson.  vitessegr AT gmail DOT com
! Released under the MIT License - see LICENSE.
!
! ===========================================================================
! Preprocessor.inc - INCLUDE / SECTION / ONCE directive expansion
! SHARED by two projects: it was written for the Clarion-to-C++ Transpiler, and
! VitTransform links it too (VitEngine.inc includes this file) to expand
! includes for the cross-file type registry that --thorough needs. Change it
! with both callers in mind.
!
! Clarion INCLUDE is textual: the named file (or one SECTION of it) is compiled
! "as if it appeared in sequence". This preprocessor runs BEFORE the lexer: it
! takes the main source, splices every INCLUDE in place (resolving via the .RED
! redirection file), honours ONCE the way the LangRef specifies - FILENAME-wide,
! so a ,ONCE include of a file that was already included (any section of it) is
! ignored - caps nesting at PP:MaxDepth, and is immune to INCLUDE text inside
! comments or string literals (a directive must be the first token on its line).
!
! It also emits a LineMapQueue so diagnostics can report the ORIGINAL file and
! line: expanded physical line N maps to record N of the LineMapQueue.
! ===========================================================================
  OMIT('__EndPreprocessorInc__', _PreprocessorIncPresent_)
_PreprocessorIncPresent_ EQUATE(1)

  INCLUDE('StringTheory.inc'), ONCE                                                     ! the one outside class this file uses

! Maximum INCLUDE nesting depth - a safety net against runaway/circular includes.
! it is the ONLY thing catching a cycle.
! ONCE is an attribute of a DIRECTIVE, not of a file: `INCLUDE('a.inc'),ONCE` is skipped
! when a.inc has been included before, but a PLAIN `INCLUDE('a.inc')` splices it again
! however many times it appears. So A-includes-B-includes-A without ONCE on the way round
! is a genuine cycle, and what stops it is this cap - after which it reports "nested too
! deep" and carries on. It will have spliced the loop PP:MaxDepth times by then.
! WHY IT IS GENEROUS: a real multi-module project has many .inc files all pulling in one
! shared common .inc, so depth adds up fast even when every individual chain is reasonable -
! a cap of 3 is too small for an ordinary file. A higher cap only relaxes the safety
! net and changes nothing for code within it, so it is set well clear of real code.
PP:MaxDepth       EQUATE(100)

! ---------------------------------------------------------------------------
! Line map - one record per physical line of the fully-expanded source.
! Record N corresponds to expanded line N (1-based); the lexer's token.LineNo
! indexes straight into this to recover the real file + line.
! ---------------------------------------------------------------------------
LineMapQueue      QUEUE, TYPE
FileName            STRING(256)
OrigLine            LONG
                  END

! ---------------------------------------------------------------------------
! Redirection entries - one record per (filemask, directory) pair, in .RED
! priority order (earlier lines first). Resolution walks this in Seq order.
! ---------------------------------------------------------------------------
RedDirQueue       QUEUE, TYPE
Seq                 LONG                                                                ! global priority order
Mask                STRING(64)                                                          ! e.g. '*.clw', '*.*'
Dir                 STRING(256)                                                         ! macro-expanded directory (native backslash form)
Stop                BYTE                                                                ! trailing '|' in the .RED -> stop searching if not found here
                  END

! ---------------------------------------------------------------------------
! Preprocessor
! ---------------------------------------------------------------------------
Preprocessor      CLASS, TYPE, MODULE('Preprocessor.clw'), LINK('Preprocessor.clw')
RedDirs             &RedDirQueue                                                        ! parsed .RED search table (owned)
LineMap             &LineMapQueue                                                       ! bound to the caller's queue during Process
Out                 &StringTheory                                                       ! bound to the caller's expanded output during Process
Seen                &StringTheory                                                       ! |-delimited lowercased resolved paths already included (owned).
                                                                                        ! FILENAME keys only: ONCE is filename-wide per the LangRef, so a
                                                                                        ! sectioned include records the same key as a whole-file one.
OnceSeen            &StringTheory                                                       ! |-delimited lowercased names as the INCLUDEs spell them: ONCE goes by these (owned)
DepthErrReported    &StringTheory                                                       ! |-delimited paths already given a "nested too deep" error (owned) -
                                                                                        ! tracks error *reporting* only, separate
                                                                                        ! from Seen (which governs actual include-skip behaviour) - see the
                                                                                        ! note at the check site in Preprocessor.clw for why these can't just
                                                                                        ! share one field.
ErrText             &StringTheory                                                       ! accumulated preprocessor diagnostics (owned)
ErrBase             LONG                                                                ! how much of ErrText Init recorded: Process rewinds to HERE, not to
                                                                                        ! zero, so a redirection file that never loaded is still reported
MainMap             &LineMapQueue                                                       ! set after Init by a caller whose text is not the file line for line: record N = the line of the file
                                                                                        ! that line N of the text is (not owned). NULL = the text is the file
MainFile            STRING(256)                                                         ! base name of the main source (line-map label for top level)
ProjDir             STRING(256)                                                         ! directory of the main source; '.' in the .RED resolves here
RootDir             STRING(256)                                                         ! %ROOT% macro value
BinDir              STRING(256)                                                         ! %BIN%  macro value
Config              STRING(32)                                                          ! %CONFIGURATION% macro value (Debug / Release)
RedDir              STRING(256)                                                         ! %REDDIR% macro value: the directory of the .RED being read (LoadRed sets it per file)
                                                                                        ! (OMIT/COMPILE region state is a LOCAL stack in ProcessText - one per
                                                                                        ! file, so the call stack is the region stack and nested regions in a
                                                                                        ! pass-through block are honoured, as the LangRef allows)
RedVer              LONG                                                                ! the highest version any .RED basename LoadRed opened implies, chained
                                                                                        ! files included - the version flags fall back to it when the file
                                                                                        ! named on the command line carries no version in its own name
SeedDefines         &StringTheory                                                       ! the project flags (_Cnn_ from the .red version, plus --define=) - PPDefines is reset to this per file
PPDefines           &StringTheory                                                       ! '|NAME=VALUE' compile-time equate registry (owned) -
                                                                                        ! fed by TrackEquate, read by EvalPPCondition
ocU                 &StringTheory                                                       ! CheckOmitCompile's upper-cased copy of the line it is asked about (owned)
eqU                 &StringTheory                                                       ! TrackEquate's upper-cased copy of the line it is asked about (owned)
ItzOn               BYTE                                                                ! inside an ITEMIZE structure
ItzKnown            BYTE                                                                !   ItzNext is known: the seed or the last value could be worked out
ItzNext             LONG                                                                !   the value the next equate with none of its own takes
ItzPre              STRING(64)                                                          !   what its equates' names start with, the colon included, or blank

Construct           PROCEDURE()
Destruct            PROCEDURE()
! pRootDir = Clarion install root (%ROOT%); pConfig = 'Debug'/'Release' (optional)
Init                PROCEDURE(STRING pMainFilePath, STRING pRedFilePath, STRING pRootDir, STRING pConfig, <STRING pDefines>)
SeedProjectFlags    PROCEDURE(STRING pRedFilePath, STRING pDefines)                     ! seed _Cnn_ from the .red version (cumulative) and the --define= flags into SeedDefines
DefineWords         PROCEDURE(STRING pDefines), STRING                                  ! the --define= flags given a word that is no value, such as _MyFlag_=yes, or ''
RedVersion          PROCEDURE(STRING pRedFilePath), LONG                                ! the version a .red FILE NAME implies: Clarion110.red -> 110, any other name -> 0
! Expand pMainSource into pExpandedOut and fill pLineMap. Returns the number of
! preprocessor errors encountered (0 = clean).
Process             PROCEDURE(*StringTheory pMainSource, *StringTheory pExpandedOut, *LineMapQueue pLineMap), LONG, PROC
HadErrors           PROCEDURE(), BYTE
GetErrors           PROCEDURE(), STRING

! ---- internals ----
LineAt              PROCEDURE(LONG pLine, LONG pDepth), LONG, PRIVATE                   ! line pLine of the text being walked, as a line of its file
LoadRed             PROCEDURE(stringTheory pRedPath, LONG pDepth, <*STRING pSection>), PRIVATE
ExpandMacros        PROCEDURE(stringTheory s), PRIVATE
LoadedEmpty         PROCEDURE(StringTheory pSt, STRING pPath), BYTE, PRIVATE            ! a LoadFile that failed only because the file holds nothing: pSt emptied, 1
ResolveFile         PROCEDURE(STRING pName, <STRING pFromDir>), STRING                  ! pFromDir = the INCLUDING file's directory, tried before ProjDir
MaskMatches         PROCEDURE(STRING pMask, STRING pBase), BYTE, PRIVATE
! These three take *StringTheory, as their definitions in Preprocessor.clw do.
! Native Clarion tolerates a by-value prototype against a by-reference
! definition; the Clarion-to-C++ transpiler that shares this file reads them as
! two different functions, and a by-value StringTheory would copy a heap-owning
! class.
ProcessText         PROCEDURE(*StringTheory pSrc, STRING pFileLabel, LONG pDepth, LONG pLineOfs=0, <STRING pFileDir>), PRIVATE ! section includes carry their true start line
ParseDirective      PROCEDURE(StringTheory pLine, *STRING pFile, *STRING pSection, *BYTE pOnce), BYTE, PRIVATE
Unquote             PROCEDURE(*STRING pName), PRIVATE
ExtractSection      PROCEDURE(*StringTheory pBody, STRING pSection, *StringTheory pResult, *LONG pStartLine), PRIVATE ! pStartLine = SECTION line index (0 = section not found)
StripSections       PROCEDURE(*StringTheory pBody, *StringTheory pResult), PRIVATE
CheckOmitCompile    PROCEDURE(StringTheory pTrimmed, StringTheory pTerm, *BYTE pSuppress, <*LONG pAfter>), BYTE, PRIVATE
                                    ! OMIT('t'[,cond]) / COMPILE('t'[,cond]) region opener. Fills the
                                    ! region's terminator + suppress flag; the CALLER stacks it (regions
                                    ! nest when parsing is continuing). pAfter: where the text after the
                                    ! directive's closing ')' starts, 0 when the ')' is not on the line
IsSectionLine       PROCEDURE(StringTheory pTrimmed), BYTE, PRIVATE
                                    ! a real SECTION('name') directive - the word THEN a '('. A label
                                    ! merely STARTING 'Section' (SectionSize EQUATE(100)) is body text,
                                    ! not a boundary
EvalPPCondition     PROCEDURE(STRING pCond), BYTE, PRIVATE
TrackEquate         PROCEDURE(StringTheory pTrimmed), PRIVATE
EquateAgain         PROCEDURE(LONG pAt, STRING pEntry), PRIVATE
ItemizeLine         PROCEDURE(StringTheory pUpper), PRIVATE                             ! pUpper opens or ends an ITEMIZE: ItzOn and the rest are set
ConstValue          PROCEDURE(STRING pText, *BYTE pKnown, LONG pDepth=0), LONG, PRIVATE ! a number, a tracked equate, or a sum of them; pKnown = 0: not worked out
EmitLine            PROCEDURE(STRING pLine, STRING pFileLabel, LONG pOrigLine), PRIVATE
SeenKey             PROCEDURE(STRING pResolved), STRING                                 ! '|key|' lowercase lookup token
DirName             PROCEDURE(STRING pPath), STRING, PRIVATE
ParentDir           PROCEDURE(STRING pDir), STRING, PRIVATE                             ! the directory ABOVE pDir, understanding the navigation spellings - NOT DirName
BaseName            PROCEDURE(STRING pPath), STRING, PRIVATE
HasExtension        PROCEDURE(STRING pName), BYTE, PRIVATE
IsAbsolute          PROCEDURE(STRING pName), BYTE, PRIVATE
JoinPath            PROCEDURE(STRING pDir, STRING pName), STRING, PRIVATE
NormalizeDir        PROCEDURE(stringTheory pDir), PRIVATE                               ! expand macros + resolve '.'/'..' (mutates pDir)
                  END

  __EndPreprocessorInc__
