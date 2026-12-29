! Vitesse Tokenize Class
!
! (c) 2019-2026 Geoffrey C. Robinson.
! Released under the MIT License - see LICENSE.
!
! scans Clarion source and breaks into tokens in a queue
! requires StringTheory from Capesoft
!
vt:maxVarLen          EQUATE(255)                                                      ! a lower value TRUNCATES longer labels - and since the vars queue is
                                                                                       ! KEYED on varName, two labels sharing their first n chars merge into one row
                                                                                       ! and the second one's type is filed against the first. 255 is past Clarion's limit.

vt:label              EQUATE('b')
vt:literal            EQUATE('''')                                                     ! a quote, not L, so no confusion with Long
vt:decPoint           EQUATE('d')
vt:plusMinus          EQUATE('p')
vt:multiplication     EQUATE('m')
vt:exponentiation     EQUATE('^')
vt:Integer            EQUATE('I')
vt:NumericWithDecPt   EQUATE('N')
vt:end                EQUATE('e')                                                      ! could be END or end etc. or '.'
vt:dot                EQUATE('.')                                                      ! used when checking for 'End' type dots
vt:reservedWord       EQUATE('r')
vt:notCode            EQUATE('!')                                                      ! text the compiler leaves out: a row from a block's end marker on (CutAt)
!------
! variable types eg. String, Long, StringTheory etc
vt:String             EQUATE('S')
vt:CString            EQUATE('C')
vt:PString            EQUATE('P')
vt:AString            EQUATE('A')
vt:Any                EQUATE('a')
vt:PDecimal           EQUATE('n')                                                      ! not 'p', which is vt:Procedure - a PDECIMAL variable and a
                                                                                       ! PROCEDURE label would be indistinguishable downstream ('D' is vt:Decimal).
vt:Decimal            EQUATE('D')
vt:StringTheory       EQUATE('s')
vt:Long               EQUATE('L')
vt:ULong              EQUATE('U')
vt:Byte               EQUATE('B')
vt:Real               EQUATE('R')
vt:Short              EQUATE('H')
vt:UShort             EQUATE('h')
vt:Procedure          EQUATE('p')                                                      ! 'p'; vt:PDecimal is 'n' so the two never meet
vt:Routine            EQUATE('r')
vt:Map                EQUATE('M')
vt:Group              EQUATE('g')
vt:Class              EQUATE('c')
vt:Queue              EQUATE('q')
vt:Equate             EQUATE('e')
vt:Like               EQUATE('l')
vt:File               EQUATE('f')
vt:Key                EQUATE('k')
vt:Blob               EQUATE('b')
vt:Memo               EQUATE('m')
vt:Date               EQUATE('d')
vt:Time               EQUATE('t')
vt:View               EQUATE('v')
vt:SReal              EQUATE('E')
vt:Window             EQUATE('w')
vt:BFloat4            EQUATE('o')
vt:BFloat8            EQUATE('O')


TokenQType            QUEUE,TYPE
lineNo                  long
firstOnLine             byte                                                           ! true/false - is this the first token on this line?
strBefore               &STRING
tok                     &STRING
type                    STRING(1)                                                      ! see equates above: I=integer,N=numeric with dec pt,'=literal 'ABC', d=dec point,
                                                                                       ! p=Plus type (+-),m=Multiplication type (*/%),b=laBel
varType                 STRING(1)                                                      ! see equates above: s=StringTheory S=String L=Long B=Byte R=Real D=Decimal etc
level                   STRING(1)                                                      ! code "indent" level. + for if/group, - for end/., / for else elsif
                      END

searchQType           queue,type                                                       ! used when searching for a particular sequence of tokens
noCase                  long                                                           ! case insensitive search for this token?     true/false
wsBefore                long                                                           ! can there be white space before the token?  true/false
tok                     &STRING                                                        ! the token to search for
                      end

VarTypeQType          QUEUE,TYPE
varName                 STRING(vt:maxVarLen)
varTypes                STRING(32)                                                     ! an array in case diff values see equates above: s=StringTheory S=String L=Long B=Byte R=Real D=Decimal etc
                      END

NoteQType             QUEUE,TYPE                                                       ! one row per note InsertStringAtEOL adds while one rule is being applied - see NoteInOrder
lineNo                  long                                                           !   the line the note went on, as numbered when it went in
siteTok                 long                                                           !   the token the note was asked for - where its match sat
                      END

SpellQType            QUEUE,TYPE                                                       ! a joined name that was written with blanks in front of a dot, `Grp .Fld`: what was written
addr                    LONG                                                           ! the address of the joined token's text
txt                     &STRING                                                        ! the name as written
                      END

TokLineMapQType       QUEUE,TYPE                                                       ! record N = current-text line N -> ORIGINAL source line
srcLn                   LONG
isNew                   BYTE                                                           !   1 = not that line but one a change put in below it
                      END

RoLineQType           QUEUE,TYPE                                                       ! --generated: one row per ORIGINAL line of the file - who owns it, and where its text is
own                     LONG                                                           !   0 generated, -1 inside a marked embed point and not given to a region yet (read-only), k > 0 the editable region k
bPos                    LONG                                                           !   where the line starts in roText
bLen                    LONG                                                           !   its length, its CR and LF not counted
                      END

RoRegionQType         QUEUE,TYPE                                                       ! --generated: one row per editable region - one embed block, one [DATA] declaration, one control
rKind                   BYTE                                                           !   vt:regEmbed, vt:regData or vt:regControl
rInd                    LONG                                                           !   the indent the generator added to every line of it
txaBlk                  LONG                                                           !   the .txa block it is written back to (0 until the .txa is read)
txaItem                 LONG                                                           !   --txa=: a declaration (vt:regData) or a control (vt:regControl) of the .txa it is written back to
firstLn                 LONG                                                           !   its first and last ORIGINAL lines
lastLn                  LONG
                      END

RoFitQType            QUEUE,TYPE                                                       ! --txa=: one row per run of region lines GenIntact placed - where the regions of the original are in the current text
fFirstO                 LONG                                                           !   the first ORIGINAL line of the run, and how many there were
fNO                     LONG
fPos                    LONG                                                           !   its current lines in roFitTxt, each ending in a line feed
fLen                    LONG
fNC                     LONG                                                           !   and how many there are now
fOrgAt                  LONG                                                           !   the first of them in roFitOrgs
                      END

RoFitOrgQType         QUEUE,TYPE                                                       ! --txa=: one row per current line in roFitTxt - the original line its first token came from, by the line map; 0 not known
foOrg                   LONG
foNew                   BYTE                                                           !   1 = that is only the line above it: a change put the line in
                      END

vt:regEmbed           EQUATE(1)                                                        ! a region of code from an embed: its lines may change, go and be added
vt:regData            EQUATE(2)                                                        ! a declaration of the Data pad: its lines may change, none go or are added
vt:regControl         EQUATE(3)                                                        ! a control of a window or report: the same

vt:rowChange          EQUATE(1)                                                        ! a report row for a change made at its line
vt:rowRefused         EQUATE(2)                                                        ! a report row for a change that was looked at and not made
vt:rowNote            EQUATE(3)                                                        ! any other row a clean-up writes about the file

LogRowQType           QUEUE,TYPE                                                       ! one row per change written to the report while rowsOn
rule                    LONG                                                           !   the rule's id, 0 for a built-in
ln                      LONG                                                           !   its source line, 0 when the row names none
txt                     STRING(255)                                                    !   the text a list of changes shows for it
lint                    BYTE                                                           !   1 when a check wrote it: a comment about the code, not a change to what it does
                      END



VitTokenize         CLASS,TYPE,MODULE('VitTokenize.clw'),LINK('VitTokenize.clw',STRINGTheoryLinkMode),DLL(STRINGTheoryDLLMode) !,_ABCLinkMode_),DLL(_ABCDllMode_)
tokens                 &TokenQType
vars                   &VarTypeQType,private
searchQ                &searchQType, private
searchSt               &stringTheory,private
!reservedSt             &stringTheory,private

sepChar                string(1)
noCaseChar             string(1)
wsBeforeChar           string(1)

fileSize               LONG                                                            ! size of file read in
separatorA             BYTE,DIM(256)                                                   ! note separator is a RESERVED word hence added 'A'
delimiter              BYTE,DIM(256)
operator               BYTE,DIM(256)

ignoreOmittedCode      BYTE(1)                                                         ! option to ignore or process omitted code Note: ignoring omitted code means more vars #remove'd etc
isTxa                  BYTE                                                            ! the text is a .txa template export: a '!' followed by a byte below 9 is one of its markers, not a comment. Set by the caller for each file
midLine                BYTE                                                            ! this tokenizer is parsing a FRAGMENT spliced mid-line, so it has no column 1 at all
startCode              BYTE                                                            ! the text parsed goes into a CODE body: it is read as code from its first word
keepSpell              BYTE                                                            ! the file is to be written as it was written: a whole-stream JoinToks writes `Grp .Fld` with its blank
spellQ                 &SpellQType                                                     ! the names written with a blank in front of a dot; NULL when the text has none
spellPend              &STRING                                                         ! a spelling the label merge has built, waiting for the joined token
mergeTail              BYTE                                                            ! ParseText ended on `a.b` with no token after it - the merge waits for the token that follows (InsertString)
traceIt                BYTE                                                            ! turn on to start logging to debugOutput
logIt                  BYTE                                                            ! turn on to start logging to log file
stopIt                 BYTE                                                            ! turn on to give STOP() messages
acDiag                 BYTE                                                            ! --acdiag - report why AlignComments left each comment where it is
cmtGap                 LONG(1)                                                         ! --cmtgap=<n> - spaces between the code and the marker. 1 is the shipped behaviour
alignLimit             LONG                                                            ! --cmtlimit=<n> - a comment column never goes past column n to line anything up. 90 if not given
alignSlack             LONG                                                            ! --cmtslack=<n> - a block with nothing under the limit: widest within n of its narrowest. 60 if not given
alignOutlier           LONG                                                            ! --cmtoutlier=<n> - a floor more than n past the block's MIDDLE does not set the column. OFF unless given
declOutlier            LONG                                                            ! --decloutlier=<n> - a label more than n past the block's MIDDLE name does not set the type column. OFF unless given
cmtReach               LONG(3)                                                         ! --cmtreach=<n> - the reach: how much wider than the widest line that sets a column a neighbour may be and still move it. 3
cmtInner               LONG(12)                                                        ! --cmtinner=<n> - the reach for a plain line lying BETWEEN two commented rows of a run, which is inside the column they share. 0 = it never lifts the column
cmtFloor               BYTE                                                            ! --cmtfloor= - does a plain line set a floor: 0 near (touching a commented line, in reach), 1 commented (never, save a wrapped statement's last line), 2 all
contBracket            BYTE(1)                                                         ! --contindent=bracket - ON by default: a break inside a bracket starts its continuation one past that bracket, under the first argument, the column decided once per statement (BracketPlan, see ApplyBreak). --contindent=indent: every continuation takes the indent plus two
cmtKeep                BYTE(1)                                                         ! --cmtkeep=aligned - a GROUP of neighbouring comments that already share one column which still clears every one of them is left exactly as it is. ON by default
cmtOpBar               BYTE                                                            ! --cmtop=bar - the AND/OR/& before a bar ends one space before the bar (0 = anchored to the code, two past the widest carrier)
cmtEndCount            BYTE                                                            ! --cmtend=count - an `end ! text` row also counts towards the block column (0 = it only takes the column)
cmtBarCmt              BYTE                                                            ! --cmtbar=comment - on a line carrying BOTH a '|' and a '!', the '!' owns the shared column and the '|' sits in front of it. 0 = the '|' owns it, as shipped
cmtContNone            BYTE                                                            ! --cmtcont=none - a whole-line comment whose text is indented after the ! is NOT the continuation of the one above (0 = it is)
cmtRun                 LONG(10)                                                        ! --cmtrun=<n> - how far back a line looks for the comment column it joins - the look-back in PullLookBack, NOT the case-label window. 10
cmtSplitOnly           BYTE                                                            ! --cmtsplit=<n> - WrapComments cuts rows over the width and never joins rows back (0 = split and join, --cmtwrap)
contOp                 BYTE                                                            ! BUILTIN ContOp - 0 keep, 1 end, 2 front, 3 flush. The splitter and the aligner must know which side of a break the AND/OR/& sits on, or they spell it the other way from the pass
LogFn                  STRING(256)
dumpFailed             BYTE                                                            ! the last DumpTokens save FAILED. TraceIt and the log both ship OFF, so without
                                                                                       !   this a caller has no way to know the dump it asked for was never written.

lineMap                &TokLineMapQType                                                ! current-text line -> ORIGINAL source line; maintained only while mapOn (preview)
lineMap2               &TokLineMapQType                                                ! MapFold compose scratch (owned)
noteQ                  &NoteQType                                                      ! the notes added while one rule is being applied, so several on one line come out in source order (owned; emptied by SetLineNumbers)
ppTerms                &StringTheory                                                   ! the OMIT/COMPILE terminator strings of the file that END IN A BLANK OR A TAB, one per line (owned; ParseText fills it). The
                                                                                       !   pre-processor matches a terminator byte for byte, so ClipLines leaves the tail of a line holding one of them alone
mapOn                  BYTE                                                            ! armed by MapInit (TransformText preview only); CLI/batch never sets it -> zero cost there
tLineNums              LONG                                                            ! --timing: clock ticks spent in SetLineNumbers this file, and how many calls
nLineNums              LONG
logRows                &LogRowQType                                                    ! the changes written to the report, in the order written (owned); filled only while rowsOn
rowsOn                 BYTE                                                            ! set by a caller that wants logRows filled (the preview); a batch run leaves it 0
lintRows               BYTE                                                            ! set by the engine while a check runs: the changes listed meanwhile are marked as its findings
logFrom                LONG                                                            ! how long the report was when the file in hand began: SaidHere looks only past it
nChgRows               LONG                                                            ! how many change rows have been written - counted whether or not rowsOn
nEdit                  LONG                                                            ! how many times a token, or the text in front of one, was written, added, moved or removed
roOn                   BYTE                                                            ! --generated: the owner table below is filled, and the lines it gives to no region are read-only
roLines                &RoLineQType                                                    ! the owner of each ORIGINAL line (owned; filled by RoInit, then by RoSetOwner/RoAddRegion)
roRegs                 &RoRegionQType                                                  ! the editable regions (owned)
roText                 &StringTheory                                                   ! the file as it was parsed: the text roLines points into, and what GenIntact compares with (owned)
roHit                  LONG                                                            ! SetTok changed a token on a read-only line: the ORIGINAL line of the first one, 0 none. Read by the --rename= check of a run
roFitOn                BYTE                                                            ! --txa=: GenIntact records where it placed the regions, in roFit and roFitTxt
roFit                  &RoFitQType                                                     ! (owned)
roFitTxt               &StringTheory                                                   ! (owned)
roFitOrgs              &RoFitOrgQType                                                  ! (owned)
roDoubt                BYTE                                                            ! GenIntact said 0 because the place of a generated line cannot be told for sure, not because one changed
roItemOk               BYTE                                                            ! --txa=: set by the engine only while a fix that may change a declaration's size or a control's picture asks Editable

! methods...
Construct              Procedure()
Destruct               Procedure()
FreeToks               Procedure(),virtual                                             ! free the entries in the tokens queue
FreeSpell              Procedure(),virtual                                             ! free the spellings kept beside the tokens
SpellHold              Procedure(TokenQType pQ, LONG pDot, StringTheory pName),virtual ! the label merge: the spelling of the name about to be joined, when it is written with a blank before a dot
SpellSet               Procedure(LONG pAddr),virtual                                   ! the spelling SpellHold built is kept for the token whose text is at pAddr
SpellMove              Procedure(LONG pFrom, LONG pTo),virtual                         ! the token whose text was at pFrom has it at pTo now, or, 0, is gone: so its spelling
SpellPut               Procedure(StringTheory st),BYTE,virtual                         ! JoinToks: 1 = the token in the buffer has a spelling kept, and it was appended to st
FreeSearchQ            Procedure(),virtual                                             ! free the entries in the search queue
Records                Procedure(),LONG,virtual                                        ! returns number of records in tokens queue

ParseText              Procedure(STRING pfileName),virtual                             ! read file in to Tokens queue
ParseText              Procedure(StringTheory st,<string pFileName>,LONG pMergeLabels=FALSE),virtual ! put contents of ST in to Tokens queue
SetLineNumbers         Procedure(),virtual                                             ! set or update line numbers in self.tokens queue (folds the line map FIRST when mapOn)
MapInit                Procedure(),virtual                                             ! identity line map sized from the CURRENT stream (same line-count rule as SetLineNumbers); arms mapOn
MapFold                Procedure(),virtual                                             ! compose the stream's new-line->old-line structure into lineMap; MUST run before anything restamps lineNo
MapLine                Procedure(LONG pLn),LONG,virtual                                ! translate a CURRENT (last-stamp) line number to its ORIGINAL source line via lineMap; identity when mapOn is off (CLI) or out of range
TokInnerLFs            Procedure(),LONG,virtual                                        ! the line feeds INSIDE the text of the token in the buffer - one a built-in wrote as several lines in one token, which the next re-lex splits; 0 for a line-end token
LogRow                 Procedure(StringTheory pLog, BYTE pKind, STRING pName, LONG pLine, STRING pText),virtual ! write a built-in's report row `BUILTIN <name> line <n>: <text>`; pKind says what the row is (vt:rowChange, vt:rowRefused, vt:rowNote)
SaidHere               Procedure(StringTheory pLog, STRING pText),BYTE,virtual         ! 1 = the report of the file in hand holds pText already
LogRowOnce             Procedure(StringTheory pLog, BYTE pKind, STRING pName, LONG pLine, STRING pText),virtual ! LogRow, unless the report holds that very row already: a site refused again on a later pass
LogRowAs               Procedure(StringTheory pLog, BYTE pKind, LONG pLine, STRING pRow),virtual ! write a report row whose whole text the caller spells; pLine is the line it is about, 0 for none
LogRuleRow             Procedure(StringTheory pLog, BYTE pKind, LONG pRule, LONG pLine, STRING pText),virtual ! write a rule's report row `rule <id> line <n><text>`; pText starts with its own ': ' or ' WORD'
ChangeAt               Procedure(LONG pRule, LONG pLine, STRING pText),virtual         ! count a change, and list it in logRows while rowsOn
RowsBackTo             Procedure(LONG pRows, LONG pCount),virtual                      ! forget the changes listed and counted since logRows held pRows rows and nChgRows was pCount
RoInit                 Procedure(),LONG,proc,virtual                                   ! --generated: arm the owner table from the CURRENT stream, a fresh parse - every line generated. Returns the line count
RoOff                  Procedure(),virtual                                             ! the owner table is let go: nothing is read-only
RoSetOwner             Procedure(LONG pFirst, LONG pLast, LONG pOwn),LONG,proc,virtual ! ORIGINAL lines pFirst to pLast get the owner pOwn. 0 = a line out of range, nothing set
RoAddRegion            Procedure(BYTE pKind, LONG pIndent, LONG pFirst, LONG pLast),LONG,virtual ! a new editable region over ORIGINAL lines pFirst to pLast; returns its number, 0 = refused
RoOwner                Procedure(LONG pSrcLn),LONG,virtual                             ! the owner of an ORIGINAL line; 0 (generated) out of range
RoTextOf               Procedure(LONG pSrcLn),STRING,virtual                           ! the text of an ORIGINAL line, its first 80 characters, for a report row
RoLine                 Procedure(LONG pCurLn),BYTE,virtual                             ! 1 = the CURRENT (last-stamp) line pCurLn is read-only; always 0 when roOn is off
RoLineOfTok            Procedure(LONG pTok),LONG,virtual                               ! the last-stamp line of token pTok, or of the nearest stamped token before it; 0 none
RoTriviaRO             Procedure(LONG pTok),BYTE,virtual                               ! 1 = a line that token pTok's trivia or the token itself stands on is read-only (the trivia's own lines from the stamp back)
RoRegOf                Procedure(LONG pTok),LONG,virtual                               ! the owner of the line token pTok stands on: k > 0 its region, 0 or -1 read-only; 0 when roOn is off
RoTokRO                Procedure(LONG pTok),BYTE,virtual                               ! 1 = token pTok stands on a read-only line
RoEmbedLine            Procedure(LONG pCurLn),BYTE,virtual                             ! 1 = the CURRENT line pCurLn is a line of an embed region, where lines may be added; always 1 when roOn is off
RoItemLine             Procedure(LONG pCurLn),BYTE,virtual                             ! 1 = the CURRENT line pCurLn is a line of a declaration of the Data pad or of a control; always 0 when roOn is off
Editable               Procedure(LONG pFirstTok, LONG pLastTok),BYTE,virtual           ! 1 = every line the tokens pFirstTok to pLastTok stand on may be changed; always 1 when roOn is off
InsertOk               Procedure(LONG pTok),BYTE,virtual                               ! 1 = a NEW line may be written in front of the line of token pTok: the line above it or that line is editable
GenIntact              Procedure(StringTheory pWhy),BYTE,virtual                       ! 1 = every generated line of the original is in the current text, in order, byte for byte; 0 = not, and pWhy says where
BracketStep            Procedure(LONG pIx),LONG,virtual                                ! 1 for an opening ( [ or {, -1 for a closing ) ] or }, 0 for anything else - a literal holding one included
ArgCount               Procedure(LONG pOpen),LONG,virtual                              ! the items of the bracket at pOpen: 0 for an empty pair, -1 when it opens none or does not close
ArgSlotOf              Procedure(LONG pTok, *LONG pOpen),LONG,virtual                  ! which item of the innermost bracket round it token pTok is in, 1 on; pOpen = that bracket. 0 = in no bracket on its statement
IsMemberDot            Procedure(LONG pIx),BYTE,virtual                                ! the token at pIx is a '.' that joins a member to what is before it, not one that ends a block
NameRefAt              Procedure(LONG pTok, STRING pNameU, *LONG pDot),LONG,virtual    ! the token at pTok and the plain name pNameU: 1 the name, 2 the root of a merged member (pDot the dot), -1 a member of something else, 0 none
CheckLevels            Procedure(),virtual                                             ! warn if levels go -ve (mismatched "end")
FindFirstTokOnLine     Procedure(LONG pLineNumber),LONG,virtual                        ! returns tokNumber or 0 if fails
!FindLastTokOnLine      Procedure(LONG pLineNumber),LONG,virtual ! returns tokNumber or 0 if fails

WriteText              Procedure(STRING pfileName),long,proc,virtual                   ! format output from tokens
JoinToks               Procedure(LONG pStart=1, LONG pEnd=0),STRING,virtual            ! return join tokens
JoinToks               Procedure(StringTheory st, LONG pStart=1, LONG pEnd=0),virtual  ! join tokens queue into ST
TokenIsAllDigits       Procedure(),LONG,virtual
TokenIsDecimal         Procedure(),LONG,virtual
TokenIsValidLabel      Procedure(),LONG,virtual
TokenIsReservedWord    Procedure(),LONG,virtual
TokenIsDataType        Procedure(),LONG,virtual
TokenType              Procedure(),virtual

InsertString           Procedure(LONG pPos=1, StringTheory in, BYTE pMid=0),virtual    ! tokenize and insert at a position. pMid=1 says the text is a FRAGMENT
InsertString           Procedure(LONG pPos=1, STRING in, BYTE pMid=0),virtual          !   and not the start of a line, so a leading reserved word stays one

MoveTok                Procedure(LONG pSrc, LONG pDst),LONG,proc,virtual               ! returns st:ok or st:notOK
MoveToks               Procedure(LONG pSrc, LONG pDst, LONG pNumToMove),LONG,proc,virtual ! returns st:ok or st:notOK

GetTok                 Procedure(LONG pTokNumber),STRING,proc,virtual
BufColOne              Procedure(),LONG,virtual                                        ! the buffered token stands in column 1 - no trivia in front, or trivia ending at a line feed (a folded OMIT block)
IsContRow              Procedure(LONG pIx),BYTE,virtual                                ! the token at pIx is the first of a row that a '|' carries on from the row above
IsQLabel               Procedure(LONG pIx),BYTE,virtual                                ! the token at pIx is a '?' in column 1 with a TAB after it: a label, not the debug mark
IsDebugText            Procedure(STRING pLine),BYTE,virtual                            ! the text of a line begins with the '?' that makes it a debug line
IsDebugMark            Procedure(LONG pIx, LONG pCol),BYTE,virtual                     ! the token at pIx, in column pCol, is the '?' that makes its line a debug line
GetTok                 Procedure(LONG pTokNumber, StringTheory pStrBefore, StringTheory pTok),virtual
GetTokStartPos         Procedure(LONG pTokNumber), LONG,virtual                        ! find the start position of this token in the string
SetTok                 Procedure(long pTokNumber,STRING pValue,<string pStrBefore>),virtual
SetTok                 Procedure(long pTokNumber,*STRING pValue,<string pStrBefore>),virtual
InsertStringAtEOL      Procedure(long pTokNumber, string pStr, byte pComment=true),virtual
AlignComments          Procedure(LONG pMaxWidth),LONG,proc,virtual                     ! returns comments moved. pMaxWidth is NOT honoured - the width test at plTgt = plMin is not applied: it is a layout change, not a fix
AlignCaseLabels        Procedure(LONG pMaxWidth),LONG,proc,virtual                     ! column-align CASE labels. Returns tokens moved.
AlignDeclTypes         Procedure(LONG pMaxWidth),LONG,proc,virtual                     ! line up the TYPE column of a run of declarations. Returns lines moved.
WrapComments           Procedure(LONG pWidth),LONG,proc,virtual                        ! --cmtwrap=<n>: split a trailing comment that passes column n onto rows at its own column, join rows that fit. Returns lines changed.
ClipLines              Procedure(),LONG,proc,virtual                                   ! strip trailing spaces/tabs from every line. Returns lines clipped.
TermLine               Procedure(StringTheory pLine),LONG,virtual                      ! the line holds one of the ppTerms terminators - ClipLines keeps its tail
SplitWideLines         Procedure(LONG pMaxWidth),LONG,proc,virtual                     ! break over-wide lines at a sensible point. Returns lines split.
SplitLongLiteral       Procedure(LONG pTokNumber, LONG pCutAt, LONG pIndentW),LONG,proc,virtual ! cut ONE literal token into  'a' & | / 'b'
LitSafeCut             Procedure(LONG pTokNumber, LONG pWant),LONG,virtual             ! nearest escape-safe cut offset to pWant, 0 = none
GetCurrLineComment     Procedure(stringTheory pSt, long pTokNumber),virtual
PrependStrBefore       Procedure(long pTokNumber, string pStrBefore),virtual
AppendStrBefore        Procedure(long pTokNumber, string pStrAfter),virtual
SetStrBefore           Procedure(long pTokNumber, string pStrBefore),virtual
AddTok                 Procedure(long pTokNumber=0,STRING pValue,<string pStrBefore>),virtual
AddTok                 Procedure(long pTokNumber=0,*STRING pValue,<string pStrBefore>),virtual
DeleteTok              Procedure(long pTokNumber), virtual
DeleteToks             Procedure(long pStart, long pEnd, byte pRaw=0), virtual         ! pRaw = 1: other text goes in at once, so the two sides are not parted here
PartWords              Procedure(LONG pIx),virtual                                     ! one blank in front of the token when it would run into the word before it

GetCurrentLine         Procedure(StringTheory pSt,LONG pPos),STRING,virtual

CharNameOfByte         Procedure(LONG pByte),STRING,virtual                            ! pretty name for an unprintable byte ('<newline>' etc); BLANK = no special name.
                                                                                       !   ONE table, shared by VitEngine.CharName and the rule NOTE charname() helper
FoldStr                Procedure(STRING in),STRING,virtual                             ! simplify integer numeric expressions eg. 4+1 -> 5  -4+1 -> -3
FoldStr                Procedure(LONG pStart=1, LONG pEnd=0), virtual
MatchLeftBracket       Procedure(String pLeftBracket, String pRightBracket, Long pStart=1),LONG,virtual ! returns matching token number
MatchRightBracket      Procedure(String pLeftBracket, String pRightBracket, Long pStart=0),LONG,virtual ! searches BACKWARDS; 0 = from the last token
GetParms               Procedure(StringTheory pParms,*Long pStart,*LONG pEnd), LONG, virtual ! returns number of parms

FindSeq                Procedure(STRING in,   LONG pStart=1, LONG pEnd=0),LONG,virtual ! find a sequence of tokens. 1st char is sep character,2ndChar is noCaseChar,3rd
                                                                                       !   char is ws char that indicates white space ok before token
FindTok                Procedure(STRING pStr, LONG pStart=1, LONG pEnd=0, BOOL pNoCase=false),LONG,virtual ! find a given token
FindTokInLines         Procedure(STRING pStr, LONG pStartLine=1, LONG pEndLine=0),LONG,virtual ! find a given token in a line number range
FindTokInLines         Procedure(*STRING pStr,LONG pStartLine=1, LONG pEndLine=0),LONG,virtual ! find a given token in a line number range
FindFirstTokNumOnLine  Procedure(LONG pSearchLine, LONG pStartAtTok=1),LONG,virtual    ! find first token on a given line
FindLastTokNumOnLine   Procedure(LONG pSearchLine, LONG pStartAtTok=1),LONG,virtual    ! find the last token on a given line



_List                  Procedure(StringTheory st,long pShowType=0), virtual            ! dumps the tokens to text for debugging purposes
TraceIt                Procedure(string pStr),virtual
DescribeChar           Procedure(string pStr),STRING,virtual
MatchLevel             Procedure(),LONG,proc,virtual                                   ! if current level is + position on matching - (and vice versa) Repositions in token Queue.
DumpTokens             Procedure(<string pFn>),virtual                                 ! dump token list to disk - optionally provide file name

FindNotInLiteralOrComment PROCEDURE(stringTheory pSt, string pNeedle,long pStartCol=0, long pNoCase=0),long,virtual
               END
