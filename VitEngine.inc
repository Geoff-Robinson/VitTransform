! VitEngine Class - the driver of VitTransform (generalised Clarion code transformer)
! (c) 2019-2026 Geoffrey C. Robinson.  vitessegr AT gmail DOT com
! Released under the MIT License - see LICENSE.
!
!
! Per-file transform driver: parse -> build symbols -> fixpoint loop over the
! rule file (rules AND builtins in file order; whole pass repeats until a pass
! makes zero changes, hard cap maxPasses with a did-not-converge warning) ->
! write output. The execution model and the CLI switches are documented in README.md.
!
!  - Untouched files are never rewritten (byte-lossless trivially).
!  - Changed files are ALWAYS written CRLF. The tokenizer emits CRLF on rejoin
!    and nothing converts it back. There is no LF-preserving mode: LF-only is
!    not valid Clarion, so preserving it would only ever apply to input the
!    compiler would reject. An LF-only file comes back normalised to CRLF.
!  - Builtins dispatch through DoBuiltin (virtual); its CASE is the inventory.
!    The comment aligner and the FINAL groups are deferred: they run once after
!    the fixpoint has converged, and never count as a fixpoint change. The vtxaDiff009 ports (CombineAdjacentLiterals,
!    RemoveDoubledBrackets, the Check* family) work on self.tk; after a builtin
!    edits tokens RunPass rebuilds the symbol table, mirroring VitRewrite.
!    THE CASE IN DoBuiltin IS THE INVENTORY. Do not keep a list of them here:
!    a list in a comment goes stale the moment a builtin is added, and the CASE
!    cannot. BuiltinNames is the one other list, because a refusal has to be able
!    to name the builtins that DO exist; the build's namecheck preflight compares
!    it with the CASE labels and fails if either has a name the other lacks.
!    A builtin may set wantReparse to request rejoin->reparse->resymbol
!    (the UnusedVars OVER-cascade mechanism).
!  - ONCE is enforced by VitMatch (first match per scan) + VitRewrite.onceQ
!    (across passes). WHERE guards are evaluated by VitMatch.GuardOK.
!
! Requires StringTheory, VitTokenize, VitRules, VitSymbols, VitMatch,
! VitRewrite, VitTimer.
!
  INCLUDE('VitRewrite.inc'),ONCE
  INCLUDE('Preprocessor.inc'),ONCE                                                       ! .red-driven include expansion for the cross-file type registry

! AutoCheck verdicts. The design doc AutoCheck-spec.md is NOT shipped -
! the reasoning that matters is written out at BuiltinAutoCheck in VitEngine.clw
! DeclAttrBits masks
ab:auto               EQUATE(1)
ab:over               EQUATE(2)
ab:dim                EQUATE(4)
ab:static             EQUATE(8)
ab:thread             EQUATE(16)

RoutSpanQType         QUEUE,TYPE                                                       ! routine token spans of the cached scope
rStart                  LONG
rEnd                    LONG
                      END

VitRowQType           QUEUE,TYPE                                                       ! the tokens of one physical row, upper-cased (FillRow)
tx                      STRING(96)
tk                      LONG                                                           ! the row's token in the real stream
tkE                     LONG                                                           !   and its last (a joined name spans three)
                      END

DotRootQType          QUEUE,TYPE                                                       ! ROOTS of merged dotted tokens in the cached scope (guard, amortized)
rootU                   STRING(vs:maxName)
                      END

ac:unknown            EQUATE(0)                                                        ! default: touch nothing
ac:safe               EQUATE(1)                                                        ! assigned before every read on every path -> may ADD ,AUTO
ac:unsafe             EQUATE(2)                                                        ! read before write on some path -> may REMOVE ,AUTO

! KnownRanges - the value-range lattice.  Deliberately tiny: every fact records the
! receiver it is bounded by, and ANY doubt collapses to rk:none (see BuiltinKnownRanges).
rk:none               EQUATE(0)                                                        ! unknown - the default, and what any doubt collapses to
rk:zeroBound          EQUATE(1)                                                        ! 0 <= x <= <receiver>._DataEnd
rk:posBound           EQUATE(2)                                                        ! 1 <= x <= <receiver>._DataEnd
rk:nonNeg             EQUATE(3)                                                        ! x >= 0, no upper bound (no receiver)

! --receiver=: what to do about a Check* builtin's receiver when the symbol table cannot
! resolve it. These builtins find their work by METHOD NAME, so they can be pointed at any
! object that happens to have a same-named method (see README, D.3).
rm:assume             EQUATE(0)                                                        ! rewrite it as a StringTheory, identified or not
rm:check              EQUATE(1)                                                        ! DEFAULT: refuse if any use of it in scope is not a StringTheory method
rm:strict             EQUATE(2)                                                        ! refuse unless it PROVABLY resolves to a StringTheory

! DeadGuard / DeadLeft - which fact the ONE backward walk is being asked to prove about
! a receiver. Both are proved the same way and unproved by the same mutation list; only
! the statement being looked for differs (see VitEngine.DgProvenNonEmpty).
dg:wantGuard          EQUATE('GUARD')                                                  ! NOT EMPTY, from   if R._DataEnd < 1 then return.
dg:wantTrim           EQUATE('TRIM')                                                   ! NO LEADING SPACE, from   R.Trim()  or  R.setLeft()

! TrailingSpaces - how ONE textual use of a StringTheory receiver is classified.
! ts:bad is the default and any doubt collapses to it (see BuiltinTrailingSpaces).
ts:bad                EQUATE(0)                                                        ! the use may OBSERVE trailing spaces, or may CREATE them - refuses the region
ts:read               EQUATE(1)                                                        ! blind read: same answer with or without trailing spaces, and writes nothing
ts:cleanSet           EQUATE(2)                                                        ! clip()/trim()/removeByte(32)/setValue(x,st:clip) - the buffer is provably clean after it
ts:clipLen            EQUATE(3)                                                        ! recv.clipLength() - a blind read AND the target of simplification A1
ts:anchor             EQUATE(4)                                                        ! clip(recv.getValue()) - a blind read AND the target of simplification A2
ts:bare               EQUATE(5)                                                        ! a BARE receiver token (foo(st), st &= other) - refuses the receiver for the whole scope

! PROCEDURE SUMMARIES - what a procedure or method body IN THIS FILE provably RETURNS.
! sm:none is the default and ANY doubt collapses to it (see BuildSummaries). A summary is about
! the RETURN VALUE and nothing else - it says NOTHING about what the body did to a *STRING
! argument, and must never be read as if it did.
sm:none               EQUATE(0)                                                        ! unknown - the default, and what any doubt collapses to
sm:spaceless          EQUATE(1)                                                        ! the returned STRING contains NO SPACES AT ALL. Stronger than "no trailing spaces" on purpose: setLength(n)
                                                                                       !   truncates INTO the string, so only "no spaces anywhere" rules out a cut EXPOSING one (DEVIATION 1)
sm:nonNeg             EQUATE(2)                                                        ! the returned number is >= 0
sm:posBound           EQUATE(3)                                                        ! the returned number is >= 1

! what ONE use of a StringTheory receiver can do to the SPACES in its buffer. This is a
! DIFFERENT question from the ts:* (which asks about TRAILING spaces and about blindness), so it
! is a separate ladder - see VitEngine.SmMethodKind, the one place this whitelist lives.
sk:bad                EQUATE(0)                                                        ! may put a space into the buffer, or we cannot tell - refuses
sk:read               EQUATE(1)                                                        ! reads only; writes nothing at all
sk:keep               EQUATE(2)                                                        ! writes, but can only REMOVE or TRUNCATE - a spaceless buffer stays spaceless
sk:strip              EQUATE(3)                                                        ! removeByte(n) - keeps, and removeByte(32) MAKES the buffer spaceless
sk:store              EQUATE(4)                                                        ! setValue(...) - the ARGUMENTS decide, and only a spaceless call qualifies
sk:repl               EQUATE(5)                                                        ! replace(old, new) - keeps only while `new` is a literal with no space in it
sk:trunc              EQUATE(6)                                                        ! setLength(n) - NOT sk:keep. StringTheory.SetLength GROWS as well as truncates, padding the new space with
                                                                                       !   byte 32, so it can put trailing spaces INTO a spaceless buffer. Refused everywhere (it is absent from
                                                                                       !   SpaceKeepUse's CASE, so it lands on the safe default); the only place it is ever accepted is TsTruncGuard,
                                                                                       !   which matches the author's own same-line proof that the call shrinks. Keep it OUT of that CASE.

TsProvenQType         QUEUE,TYPE                                                       ! one row per guarded setLength TrailingSpaces has ALREADY proved
tpNameU                 STRING(vs:maxName)                                             ! UPPER declaration label of the proc/method the proof was made in. NOT the scopeId. Ids are positional and a
                                                                                       !   scope-REMOVING builtin (UnusedRoutines) renumbers them mid-run, so a banked proof could migrate to a different procedure
                                                                                       !   that inherited the id - and `st` / `p - 1` are exactly the names that repeat. The label is stable across a reparse
                                                                                       !   unless the procedure is renamed, in which case the proof simply stops matching and we refuse, as before.
tpRecvU                 STRING(vs:maxName)                                             ! UPPER receiver the proof is about
tpArgU                  STRING(vs:maxName)                                             ! UPPER setLength argument, token text joined - the proof's identity
tpOrd                   LONG                                                           ! the setLength's place among the receiver's setLength calls in the scope's code - with the count, the SITE
tpCnt                   LONG                                                           !   how many there are: text alone names an expression, not the call it was proved for
                      END

SumQType              QUEUE,TYPE                                                       ! one row per proc/method body we could summarise
smOwnerU                STRING(vs:maxName)                                             ! UPPER class name for a method; '' for a plain procedure
smNameU                 STRING(vs:maxName)                                             ! UPPER procedure / method name
smFact                  BYTE                                                           ! sm:*
smParamRO               STRING(32)                                                     ! per parameter, by position: 'R' = the body only READS it, 'M' = R, and reads its encoding or base64 flag, 'W' = it may write it but keeps no reference, '.' = it may keep one, or no answer
                      END

DoRefQType            QUEUE,TYPE                                                       ! UnusedRoutines' index: one row per `DO name` in the file, built once per pass (BuildDoIndex)
drName                  STRING(vs:maxName)                                             ! UPPER name after the DO
drDo                    LONG                                                           ! the DO token, and
drAt                    LONG                                                           !   the name token - the pair must lie inside the span asked about
                      END

ClsDeclQType          QUEUE,TYPE                                                       ! and one row per column-1 `Name CLASS` line
cdName                  STRING(vs:maxName)                                             ! UPPER label
cdPos                   LONG                                                           ! its token
cdCode                  LONG                                                           ! the last CODE statement before it (0 = none): a declaration counts for a procedure only in its DATA section
                      END

TimeRowQType          QUEUE,TYPE                                                       ! --timing: one row per built-in, and one per rule, that ran in this file
trName                  STRING(70)                                                     ! the built-in's name; for a rule, 'rule' and its id, plus its NAME(...) when it has one
trTicks                 LONG                                                           ! clock ticks (1/100 s) spent in it
trCalls                 LONG                                                           ! built-in passes, or rule scans
trChg                   LONG                                                           ! changes it made
                      END

! --xref over several files: every declaration and use of the run, for the section that merges them
VitXrAllQType         QUEUE,TYPE
homeU                   STRING(260)
homeShown               STRING(260)                                                    ! the home as it is written, for the section's lines
nameU                   STRING(vs:maxName)
shown                   STRING(vs:maxName)
typeT                   STRING(60)
scopeT                  STRING(60)
dline                   LONG
file                    STRING(260)
inT                     STRING(vs:maxName)
line                    LONG
mark                    STRING(1)
                      END

! --xref: the INCLUDEd files a name was found declared in, each with the path it was read from. VitStyle
! opens a declaration's file from here, and --xref=html writes a page for each.
VitXrIncQType         QUEUE,TYPE
nameU                   STRING(260)                                                    ! the file's name in upper case: the name the cross-reference writes after "declared", before the colon
shown                   STRING(260)                                                    ! the name as it is written
path                    STRING(520)                                                    ! where it was read from: the folder in lower case, then the name
cg                      BYTE                                                           ! --xref=html: code of it is in the index, so its page is written even with no name
page                    STRING(260)                                                    ! --xref=html: its page, without .html - the name, or for a second file of that name the name and a number
shownAs                 STRING(530)                                                    ! --xref=html: its name as its page and the index write it - the name, and when another file has that name, " in " and place
place                   STRING(260)                                                    ! --xref=html: when another file has its name, the folder it was read from: .\ the folder of the run's files, common\ one in it, ..\common\ beside it
                      END

! --copies: every statement of the run, in order, as a hash of its words
VitCopyQType          QUEUE,TYPE
fileIx                  LONG
line                    LONG                                                           ! its first line
lastLine                LONG                                                           ! and its last: a statement continued with | goes on to the next
procIx                  LONG                                                           ! its procedure: line n of copyProcs, 0 = none
h                       LONG
hs                      LONG                                                           ! --copies=names: the same with each name as one mark, and each number or text in quotes as another
nmAt                    LONG                                                           ! --copies=names: its first name's row in copyNmSeq
nmN                     LONG                                                           !   and how many names it has
vAt                     LONG                                                           ! --copies=suggest: its first number or text in quotes in copyVlSeq
vN                      LONG                                                           !   and how many it has
sk                      BYTE                                                           ! --copies=suggest: what it is - see CpMark in CopiesAdd
sl                      BYTE                                                           ! --copies=suggest: 1 = it uses SELF or PARENT, 2 = OMITTED
                      END

! --copies=names: each name of the run once, in upper case, and its number
VitCopyNmQType        QUEUE,TYPE
nameU                   STRING(vs:maxName)
id                      LONG                                                           ! its row in copyNmShown
                      END

! --copies=names: the names of the statements of the run, in order, by their number
VitCopyIdQType        QUEUE,TYPE
id                      LONG
ty                      LONG                                                           ! --copies=suggest, a name: its type's place in vs:scalarTypes, 0 = not known; a value: 1 text, 2 whole number, 3 number with a point
dl                      LONG                                                           ! --copies=suggest: the line that declares it, when its procedure or routine does; -1 a MEMBER module's own data; -2 cannot be told; else 0
wr                      BYTE                                                           ! --copies=suggest: 1 = the statement writes it, or it is a reference
cl                      BYTE                                                           ! --copies=suggest: 1 = a ( follows it: it is called
ix                      BYTE                                                           ! --copies=suggest: 1 = a [ follows it and it is, or may be, an array; 2 = an &= follows it; 3 = an implicit variable
                      END

! --copies-of= and VitStyle's Copies list: a place where the statements chosen appear again
VitCopyHitQType       QUEUE,TYPE
fileIx                  LONG                                                           ! its file: line n of copyFiles
fromLn                  LONG                                                           ! its first line
toLn                    LONG                                                           !   and its last
fileNm                  STRING(260)                                                    ! the file, as the run names it
procNm                  STRING(vs:maxName)                                             ! the procedure it is in, blank = none
names                   STRING(255)                                                    ! --copies=names: the names that differ, blank = word for word the same
                      END

! --copies=names: each name as it was first written, row n for name n
VitCopyShownQType     QUEUE,TYPE
txt                     STRING(vs:maxName)
                      END

! --copies: the text of each file of the run as it was read, row n for file n, for the lines a report
! quotes; st is NULL when it was not kept
VitCopySrcQType       QUEUE,TYPE
st                      &StringTheory
                      END

! --copies=suggest: a name, number or text in quotes of a copy's first place, and the parameter it becomes
VitCopyParQType       QUEUE,TYPE
id                      LONG                                                           ! its row in copyNmShown
vl                      BYTE                                                           ! 1 = a number or a text in quotes
par                     BYTE                                                           ! 1 = a parameter; 0 = a value the same in every place, kept to check it
t                       LONG                                                           ! where it is first met: its place among the copy's names, or its values
ty                      LONG                                                           ! as in VitCopyIdQType
wr                      BYTE                                                           ! 1 = the copy writes it, or it is a reference
mt                      STRING(vs:maxName)                                             ! the text it is matched by: a name in upper case, a value as CopiesAdd keeps it
pNm                     STRING(vs:maxName)                                             ! the parameter's name
                      END

! --compare=: a statement of a file, in order, in the standard form --copies reads statements in
VitStmtQType          QUEUE,TYPE
seq                     LONG                                                           ! its place in the file, from 1
line                    LONG                                                           ! its first line
lastLine                LONG                                                           !   and its last
sc                      LONG                                                           ! the routine, procedure, method or program code it is in: a scopeId, 0 = none
k                       STRING(7)                                                      ! its two hashes, three bytes each, and a bar so that it never ends in a blank
                      END

! --compare=: a procedure, method or routine of a file, where its statements are, and its match
VitCmpUnitQType       QUEUE,TYPE
key                     STRING(2 * vs:maxName + 24)                                    ! its name in upper case, a routine's after its procedure's; #2 after the second of one name
shown                   STRING(2 * vs:maxName + 24)                                    !   and as it is written, for the report
sc                      LONG                                                           ! its scopeId, 0 = the statements outside any procedure
ord                     LONG                                                           ! its place in the file: its first statement's
at                      LONG                                                           ! its first statement's row in the statements, sorted by scope
n                       LONG                                                           !   and how many it has
fromLn                  LONG                                                           ! its first line
toLn                    LONG                                                           !   and its last
hU                      LONG                                                           ! all its statements as one hash: the same for a procedure renamed, its label left out
hU2                     LONG                                                           !   and a second one
mate                    LONG                                                           ! its row in the other version's list, the same name; 0 = none
ren                     LONG                                                           !   or the row of the one it may be renamed from or to
                      END
cmp:cells             EQUATE(1000000)                                                  ! --compare=: the most pairs of statements matched one by one in a procedure; past it, the statements between the first and the last difference all count

! --files: the FILEs, keys, records, prefixes and VIEWs the run's files declare, one row a name in the file it
! is declared in
VitFiDeclQType        QUEUE,TYPE
homeU                   STRING(260)                                                    ! the file it is declared in, upper case
homeShown               STRING(260)                                                    ! and as it was given
nameU                   STRING(vs:maxName)                                             ! the name a use is looked up by: a key and the record with the prefix, a prefix with its colon
kind                    BYTE                                                           ! 1 a FILE, 2 a key, 3 its record, 4 its prefix, 5 a VIEW
fileU                   STRING(vs:maxName)                                             ! the FILE it belongs to, upper case; blank for a VIEW
shown                   STRING(vs:maxName)                                             ! the label as it is written
dline                   LONG                                                           ! the line it is declared on
own                     BYTE                                                           ! 1 = read from a file of the run, not only as the program module of one
hit                     BYTE                                                           ! FilesWrite: something touches the FILE
tgt                     STRING(512)                                                    ! a VIEW: the files and keys it reads, upper case, each between bars
                      END

! --files: one row a statement or a field that touches a FILE
VitFiUseQType         QUEUE,TYPE
homeU                   STRING(260)                                                    ! the FILE: the file it is declared in, upper case,
fileU                   STRING(vs:maxName)                                             !   and its label, upper case
cat                     BYTE                                                           ! 1 opened or closed, 2 read, 3 written, 4 a field read, 5 a field written, 6 another statement
srcNo                   LONG                                                           ! the file of the run the use is in: its place in the run,
src                     STRING(260)                                                    !   and its name
line                    LONG
verb                    STRING(60)                                                     ! the statement, the ABC method or the field, as the row shows it
inT                     STRING(100)                                                    ! the procedure, method or routine it is in
via                     STRING(vs:maxName)                                             ! the VIEW it goes through, as written; blank = none
                      END

! --unused: a name the run's code names, or that code outside the run may call
VitUnMentQType        QUEUE,TYPE
nameU                   STRING(100)                                                    ! upper case
                      END

! --unused: a procedure, method, routine or piece of global data the run declares, which must be named somewhere
VitUnCandQType        QUEUE,TYPE
kind                    BYTE                                                           ! 1 a procedure, 2 a method, 3 a routine nothing DOes, 4 global data, 5 module data
srcNo                   LONG                                                           ! the file of the run it is declared in: its place in the run,
src                     STRING(260)                                                    !   and its name
line                    LONG
shown                   STRING(200)                                                    ! as the list writes it
keyU                    STRING(vs:maxName)                                             ! the name a use must give, upper case: a method's without its class
preU                    STRING(vs:maxName)                                             ! data with a prefix: the prefix and its colon
clsU                    STRING(vs:maxName)                                             ! a method: its class
                      END

! --unused: a CLASS the run's files declare
VitUnClsQType         QUEUE,TYPE
clsU                    STRING(vs:maxName)                                             ! upper case
ok                      BYTE                                                           ! 1 = its methods can be judged: no parent class, no IMPLEMENTS, not EXTERNAL, DLL or EXPORT
ctor                    BYTE                                                           ! 1 = it has a CONSTRUCT or DESTRUCT, or a parent class; 2 = a type of the run that is no class
                      END

! --baseline: the findings a baseline file holds, one row a finding, with how many times it may still be met
VitBaseQType          QUEUE,TYPE
key                     STRING(400)
n                       LONG
                      END

! --history: this run's count of each kind of finding and of each check, one row a name, kept in name order
VitHistQType          QUEUE,TYPE
name                    STRING(60)                                                     ! 'possible bugs', 'possible leaks', 'notes', 'hints', 'marked #ok', 'in the baseline', or a check's name
n                       LONG
                      END

VitBiQuietQType       QUEUE,TYPE                                                       ! a built-in's last run found nothing: the stream it ran on
r                       LONG                                                           ! its row in the rules
ver                     LONG                                                           ! the stream version it found nothing in
                      END

VitSarifQType         QUEUE,TYPE
grp                     STRING(40)                                                     ! the check group
lvl                     STRING(8)                                                      ! warning or note, blank = held back: counted among its like, not written
ln                      LONG                                                           ! its line when it was found
isEnd                   BYTE                                                           ! 1 = about the end of the code: the comment is after it; 2 = the comment is the line itself (AlwaysMark)
ns                      LONG                                                           ! a .txa control's finding: its place among the lines outside [SOURCE] code (TxaPlainLine), else 0
                      END

! --rename=: a program module read earlier in the run, kept as it was first read (ProgramKeep)
ProgKeptQType         QUEUE,TYPE
kpFnU                   STRING(260)                                                    ! its file, upper case, as progFn holds it
kpTok                   LONG                                                           ! its first CODE token, as progTok
kpTk                    &VitTokenize                                                   ! its tokens and its symbols: the row owns them
kpSy                    &VitSymbols
                      END

! --generated: one row per marked embed point of a .clw, in the order the points close (GenMark)
GenPtQType            QUEUE,TYPE
ptFirst                 LONG                                                           ! the lines inside it, markers not counted
ptLast                  LONG
ptInd                   LONG                                                           ! the marker's indent: what the generator added to each line of the point
ptKPos                  LONG                                                           ! where the text after `Point: ` of its marker is in the tokenizer's roText
ptKLen                  LONG
ptBef                   BYTE                                                           ! 1 = it has its Before marker; 0 = only its After
                      END

! --txa=: one row per line of the .txa
TxaLineQType          QUEUE,TYPE
tlPos                   LONG                                                           ! where it starts in txaSrc
tlLen                   LONG                                                           ! its length, its line ending not counted
                      END

! --txa=: one row per [SOURCE] block of the .txa, in the order of the file
TxaBlockQType         QUEUE,TYPE
tbScope                 BYTE                                                           ! 1 a procedure's embed, 2 a module's, 3 the program's
tbProc                  STRING(128)                                                    ! the procedure's NAME, as written; blank for a module or the program
tbMod                   STRING(255)                                                    ! a module's block: the NAME of its [MODULE] - its .clw - quotes off; blank when the .txa gives none
tbPoint                 STRING(80)                                                     ! the embed point, as written: %WindowManagerMethodCodeSection
tbInst                  STRING(255)                                                    ! its instance as the embed comment writes it in ARG(...): the WHEN values joined by ', '
tbPri                   LONG                                                           ! its PRIORITY
tbHdr                   LONG                                                           ! the line of its [SOURCE]
tbLabel                 BYTE                                                           ! it says LABEL: generated from column 1, not indented as its point is
tbFirst                 LONG                                                           ! its first line of code (the line after PROPERTY:END)
tbN                     LONG                                                           ! how many lines of code; the line after them is its [END] or the next [SOURCE]
tbFound                 LONG                                                           ! the files of the run it was found in
                      END

! --txa=: one row per local of a procedure's Data pad, in its [DATA] section (ruling 2)
TxaDeclQType          QUEUE,TYPE
dProc                   LONG                                                           ! the procedure: its row in txaProcs
dLabelU                 STRING(128)                                                    ! its label, upper case
dLn                     LONG                                                           ! its declaration line, `Name  STRING(40)`
dPic                    LONG                                                           ! the `!!>` line after it, 0 = none
dCtlFrom                LONG                                                           ! its default controls, `! ENTRY(@s40),USE(Name)`: lines dCtlFrom to dCtlTo, 0 = none
dCtlTo                  LONG
                      END

! --txa=: one row per control of a procedure's [WINDOW] or [REPORT] that has a picture (ruling 5)
TxaCtlQType           QUEUE,TYPE
cProc                   LONG                                                           ! the procedure: its row in txaProcs
cUseU                   STRING(128)                                                    ! what its USE() names, upper case
cFirst                  LONG                                                           ! its lines, a continued one included
cLast                   LONG
cDup                    BYTE                                                           ! 1 = another control of the procedure has the same USE(): neither is used
                      END

! --txa=: one row per change to be written into the .txa: bytes eFrom to eTo - 1 become txaNew[ePos : ePos + eLen - 1]
TxaEditQType          QUEUE,TYPE
eFrom                   LONG
eTo                     LONG
ePos                    LONG
eLen                    LONG
                      END

! --txa=: one row per [PROCEDURE] of the .txa
TxaProcQType          QUEUE,TYPE
tpName                  STRING(128)                                                      ! its NAME, as written
tpFound                 LONG                                                             ! the files of the run whose code holds it
                      END

VitEngine           CLASS,TYPE,MODULE('VitEngine.clw'),LINK('VitEngine.clw',STRINGTheoryLinkMode),DLL(STRINGTheoryDLLMode)
rl                     &VitRules                                                         ! not owned
tk                     &VitTokenize                                                      ! owned
syms                   &VitSymbols                                                       ! owned
plainAsk               &VitPlainAsk                                                      ! owned: a VitEnginePlainAsk, the isPlain() guard's answer
rw                     &VitRewrite                                                       ! owned
tmr                    &VitTimer                                                         ! owned (class members must be references - GCR note)
pp                     &Preprocessor                                                     ! include preprocessor (owned; NULL until SetupIncludes)
exptk                  &VitTokenize                                                      ! tokenizer for the include-expanded source (owned)
progTk                 &VitTokenize                                                      ! the PROGRAM module a MEMBER module names, read for its global data (owned)
progSyms               &VitSymbols                                                       ! the symbols of progTk (owned)
progFn                 STRING(260)                                                       ! the program file last read, upper: every module of an app names the same one, so it is read once a run
progTok                LONG                                                              ! progTk's first CODE token, where its global data is visible; 0 = not found, or no CODE
progAsked              BYTE                                                              ! this file's MEMBER statement has been read
progOk                 BYTE                                                              ! ... and the program module it names can be asked
progQuiet              BYTE                                                              ! ProgramQuiet's answer for this file: 0 = not asked, 1 = the program module can be asked, 2 = it cannot
progInc                BYTE                                                              ! ColonUnplaced: the files the program module INCLUDEs, read as the run reads includes: 0 = not yet, 1 = read, 2 = one was not found or could not be read
progIncSy              &VitSymbols                                                       !   and the MAP prototypes among them (owned; ReadIncProtos only)
progRt                 BYTE                                                              ! ProgRuntimeNames' answer for the program module in hand: 0 = not asked, 1 = its MAP holds a runtime function's name, 2 = it does not
progMiss               BYTE                                                              ! ... or it names one that was not found, or that holds no CODE
progShown              STRING(260)                                                       ! the program file last read, as written
efOthU                 STRING(260)                                                       ! EmptyFromEnd: the program module whose other modules were read, upper case
efOthBad               BYTE                                                              !   and 1 = one of them builds a class on StringTheory or streams one
progKept               &ProgKeptQType                                                    ! --rename=: the program modules read before the one in hand, as first read (owned, and their rows)
previewFile            STRING(260)                                                       ! VitStyle: the file shown, whose folder the program module a MEMBER one names is in; blank for a snippet
xrProg                 BYTE                                                              ! --xref: this file is a PROGRAM, whose module data is global
fileScope              LONG                                                              ! NameIsFile: the scope the FILE is declared in, 0 = program or module
fixGroups              STRING(200)                                                       ! --fix=: the checks that write their fix, upper, each with a blank before and after
sarif                  BYTE                                                              ! --sarif: every finding is also written as SARIF
sarifOut               &StringTheory                                                     ! the SARIF results of the run so far, comma-separated (owned)
sarifPend              &StringTheory                                                     ! --sarif: the text of this file's results, one a line, till SarifFlush; the rest is in sarifPQ
sarifPQ                &VitSarifQType                                                    ! --sarif: this file's results but their text, which is line n of sarifPend
biQuiet                &VitBiQuietQType                                                  ! this file's built-ins whose last run found nothing, and on which stream
sarifFile              STRING(260)                                                       ! the file this file's results name: the output once written, else the input
sarifOff               LONG                                                              ! the lines the banner adds above the code
sarifWrote             BYTE                                                              ! the output of this file was written: its comment lines are where the results are
txaNs                  LONG                                                              ! TxaPicAlone to LintFound, for the one finding being made: its ns (VitSarifQType)
parseStamp             LONG                                                              ! one more at every parse of the file's text
lbStamp                LONG                                                              ! LintBlocked: the parse lbKw was counted for
lbKw                   LONG                                                              !   and whether that parse holds an OMIT or COMPILE word
ovStamp                LONG                                                              ! RuleOwnVal: the parse ovOwn was asked for
opStamp                LONG                                                              ! OwnProc: the parse opSeen holds answers for
opSeen                 &StringTheory                                                     !   and its answers, ' NAME=1 NAME=0 ' (owned)
fuSeen                 &StringTheory                                                     ! ForeignRecv: its answers for this file, ' NAME=1 NAME=0 ' (owned)
tsInsU                 &StringTheory                                                     ! the clip() lines TrailingSpaces added to this file, each as ' line ' (owned): DeadTrim takes one out whole
ovOwn                  BYTE                                                              !   and whether the program has a procedure of its own named Val (1), Chr (2)
ovSaid                 LONG                                                              !   the file (filesDone) the note that its val or chr rules are not used was written for
ovNm                   STRING(vs:maxName)                                                ! RuleOwnVal: another runtime function the rule calls that the program gives a procedure of its own, blank for none
txaMap                 &LineMapQueue                                                     ! a .txa: record N = the line of the file that line N of its wrapped text is (TxaMapLines, owned)
baseMode               BYTE                                                              ! --baseline=: 1 = the file was read, its findings are quiet; 2 = it is being written
baseQ                  &VitBaseQType                                                     ! the findings the baseline file holds (owned)
baseNew                &StringTheory                                                     ! the findings of this run, for a baseline being written (owned)
histOn                 BYTE                                                              ! --history=: this run's counts are kept, to be added to the file at the end
histQ                  &VitHistQType                                                     ! --history=: each kind of finding and each check, with how many this run found (owned)
lintBaseN              LONG                                                              ! this file's findings the baseline quietened
lintHeldN              LONG                                                              ! those of lintOkN and lintBaseN that AlwaysTrueTest marked: the mark is in the code all the same
lintBugs               LONG                                                              ! possible-bug comments written this run, for --fail-on=
lintNotes              LONG                                                              ! notes written this run
lintGroup              STRING(40)                                                        ! the lint- group of the built-in running now, '' = none: what a `! #ok lint-x` names
lintOkN                LONG                                                              ! this file's findings a `! #ok` quietened
phOpen                 LONG                                                              ! PoolHint comments of this file that still wait for the line number of their call
phFill                 BYTE                                                              ! 1 = PoolHint is asked for those line numbers only: the file is finished
phBanner               BYTE                                                              !   ... and 1 = the Processed-by line will stand above every call, so each is one line lower
xref                   BYTE                                                              ! --xref: write where each name of each file is declared and used
xrefCsv                BYTE                                                              ! --xref=csv: as comma-separated rows
xrefWhat               BYTE                                                              ! --xref=vars 1, --xref=procs 2, 0 = everything
xrefHtml               BYTE                                                              ! --xref=html: linked pages of the code, in explDir
explDir                STRING(260)                                                       ! --xref=html: the explorer folder, ending in a backslash; blank = no pages
explSrc                STRING(260)                                                       ! --xref=html: the folder of the run's files as given, src\ for src\*.clw; blank = the working folder
explIdx                &StringTheory                                                     ! --xref=html: the index entries of the run so far, one a line
explRun                &StringTheory                                                     ! --xref=html: the files whose pages are written, upper case, each between bars: the files of the run, and each INCLUDEd file once its page is saved
explCg                 &StringTheory                                                     ! --xref=html: the calls of the run so far, a row a line: F a page, D a procedure, method, routine or program's own code, E a call
explFailed             BYTE                                                              ! --xref=html: a page, the index or the colours could not be written
explTabs               BYTE                                                              ! --xref-tabs=: the tab width a page of the explorer starts with, 2, 3, 4 or 8; 0 = the browser's own, 8
xrefOut                &StringTheory                                                     ! the cross-reference of the run so far, saved beside the report (owned)
xrefAll                &VitXrAllQType                                                    ! every file's declarations and uses, for the merged section (owned)
xrefFiles              LONG                                                              ! how many files the cross-reference has read this run
ipMemo                 BYTE                                                              ! InProtoLine may keep its last answer: set only while Xref reads the uses, which changes nothing
ipK                    LONG                                                              !   the line start that answer was read back from; 0 = none
ipAns                  LONG                                                              !   the answer
ipN                    LONG                                                              !   the number of tokens then
xpFn                   STRING(260)                                                       ! --xref: the program module whose INCLUDEs are read, upper: once a run, as progFn
xpPp                   &Preprocessor                                                     !   the reader of its INCLUDEs (owned)
xpExp                  &StringTheory                                                     !   its text with them in place (owned)
xpMap                  &LineMapQueue                                                     !   the file and line each line of it came from (owned)
xpTk                   &VitTokenize                                                      !   its tokens (owned)
xpSyms                 &VitSymbols                                                       !   and its symbols (owned)
xpTok                  LONG                                                              !   the program's own first CODE token there, where its global data is visible; 0 = none
xrefIncs               &VitXrIncQType                                                    ! --xref: the INCLUDEd files a name was found declared in, with the path of each (owned)
xrSrc                  &StringTheory                                                     ! --xref: the text of the file as given, while Xref runs (not owned)
xrPp                   &Preprocessor                                                     ! --xref: reads a file's INCLUDEs when the run does not (owned)
xrExp                  &StringTheory                                                     !   the text with them in place (owned)
xrMap                  &LineMapQueue                                                     !   the file and line each line of it came from (owned)
xrTk                   &VitTokenize                                                      !   and its tokens (owned)
xrSyms                 &VitSymbols                                                       ! --xref: the symbols of the file with its INCLUDEs in place (owned)
calls                  BYTE                                                              ! --calls: write what each procedure calls and what calls it
callsDot               BYTE                                                              ! --calls=dot: as a Graphviz graph
callsOut               &StringTheory                                                     ! the call graph of the run so far (owned)
metrics                BYTE                                                              ! --metrics: write each procedure's size, paths and nesting
metricsCsv             BYTE                                                              ! --metrics=csv
metricsOut             &StringTheory                                                     ! the complexity report of the run so far (owned)
fiOn                   BYTE                                                              ! --files: write what touches each FILE
fiCsv                  BYTE                                                              ! --files=csv
fiNo                   LONG                                                              ! --files: the files of the run read so far
fiDecl                 &VitFiDeclQType                                                   ! --files: the FILEs, keys, records, prefixes and VIEWs declared (owned)
fiUse                  &VitFiUseQType                                                    ! --files: every statement and field that touches a FILE (owned)
fiScan                 &StringTheory                                                     ! --files: the program modules read for their FILEs, upper case, each between bars (owned)
unOn                   BYTE                                                              ! --unused: list what nothing in the run calls or uses
unFileNo               LONG                                                              ! --unused: the files of the run read so far,
unProgs                LONG                                                              !   the PROGRAM files among them,
unDll                  LONG                                                              !   those with no code of their own: a DLL,
unExp                  LONG                                                              !   and those with an export list, name.exp, beside them
unMent                 &VitUnMentQType                                                   ! --unused: every name the run's code names (owned)
unCand                 &VitUnCandQType                                                   ! --unused: what the run declares, which must be named somewhere (owned)
unCls                  &VitUnClsQType                                                    ! --unused: the CLASSes the run declares (owned)
unRun                  &StringTheory                                                     ! --unused: the files of the run, upper case, each between bars (owned)
unNeed                 &StringTheory                                                     ! --unused: the source modules the MAPs name, one a line (owned)
unNote                 &StringTheory                                                     ! --unused: the INCLUDEs of code the run cannot read, one a line (owned)
doc                    BYTE                                                              ! --doc: write each procedure's header and the comment above it, as Markdown
docOut                 &StringTheory                                                     ! the documentation of the run so far (owned)
copiesN                LONG                                                              ! --copies: the shortest run of statements reported, 0 = off
copiesNames            BYTE                                                              ! --copies=names: copies with other names as well
copiesSuggest          BYTE                                                              ! --copies=suggest: under each copy, the procedure it could become
copiesOfFn             STRING(260)                                                       ! --copies-of=: the file of the lines chosen, as given
copiesOfFrom           LONG                                                              !   their first line
copiesOfTo             LONG                                                              !   and their last; 0 = no --copies-of=
copiesText             BYTE                                                              ! VitStyle: TransformText keeps the statements of the text, for CopiesOf
copyNmQ                &VitCopyNmQType                                                   ! --copies=names: each name once, by its upper case (owned)
copyNmSeq              &VitCopyIdQType                                                   ! --copies=names: the names of the statements, in order (owned)
copyNmShown            &VitCopyShownQType                                                ! --copies=names: each name as first written (owned)
renameFrom             STRING(vs:maxName)                                                ! --rename=: the name to rename, as given
renameTo               STRING(vs:maxName)                                                !   ... and what it becomes
renScan                BYTE                                                              !   every file of the run was read for the name before any was changed (RenameScan)
renDiMod               BYTE                                                              !   RenameDataInc: 1 = the INCLUDE it reads stands in the module's data, outside every procedure
renDiSeen              &StringTheory                                                     !   RenameDataInc: the files read this run, |0path| or |1path| (1 = as a library header)
renDone                BYTE                                                              !   what the name is, and whether it may be renamed, is decided (RenameDecide)
renGenDone             BYTE                                                              !   --generated: RenameGenCheck has been asked, once a run
renKind                BYTE                                                              !   0 = a variable or field, as Rename finds it; 2 = a procedure; 3 = a routine; 4 = a method
renBody                LONG                                                              !   its PROCEDURE lines found in the run, the procedure's or the method's
renProto               LONG                                                              !   its prototypes, in a MAP or in its CLASS
renRout                LONG                                                              !   routines of the name
renVar                 LONG                                                              !   variables, fields and structures of the name
renMeth                LONG                                                              !   methods of the name, of any class
renCls                 LONG                                                              !   a method: the CLASS structures of its class
renStru                STRING(8)                                                         !   a method: the first GROUP, QUEUE, RECORD or FILE labelled as its class, when it is not a CLASS
renStruPre             STRING(vs:maxName)                                                !   ... and the prefix on its line, as written; blank = none seen
renStruBare            BYTE                                                              !   ... or PRE() with nothing in it: its fields are named by their labels alone
renOpen                BYTE                                                              !   another module may call it: a prototype not PRIVATE and not in a procedure's MAP, or a class of the program's data
renProg                BYTE                                                              !   a PROGRAM module is among the files of the run
renTxa                 BYTE                                                              !   a template export is among them
renOut                 BYTE                                                              !   the file being read is not one of the run: the program module a MEMBER module names
renWhy                 STRING(400)                                                       !   why the name may not be renamed, whatever it is; blank = it may
renVarDone             BYTE                                                              !   --generated, a program global: 0 not asked yet, 1 every place of it in the run may change, 2 one may not
renVarWhy              STRING(400)                                                       !   and why not
renCheckOnly           BYTE                                                              ! --rename= of a program global: this file is read only to see whether it would refuse
renGlob                BYTE                                                              !   1 = a program global was renamed in a file of the run; 2 = and the .txa was not written for it
renFar                 BYTE                                                              !   1 = this file's uses of a program global were renamed: ProgName asks the program module by the old name
renAllWhy              STRING(400)                                                       !   the first file's reason; set = the global is renamed in no file of the run
renNoRead              STRING(400)                                                       !   a file of the run could not be read: the reason, which refuses a program global in every file
renMapWhy              STRING(400)                                                       !   a MAP INCLUDEs a file that was not read through: it may name more modules - refuses a program global
renExpWhy              STRING(400)                                                       !   the export list (.exp) of a file of the run names the variable, $OLD: refuses its rename
renDefHere             BYTE                                                              !   a file of the run declares the variable in its module data without EXTERNAL
renPWhy                STRING(400)                                                       !   ... as a procedure
renRWhy                STRING(400)                                                       !   ... as a routine
renMWhy                STRING(400)                                                       !   ... as a method
renAt                  STRING(300)                                                       !   where its PROCEDURE line or its ROUTINE line is: the file and the line
renProgFn              STRING(260)                                                       !   the program module a MEMBER module of the run names
renRun                 &StringTheory                                                     !   the files of the run, upper case, each between bars (owned)
renMods                &StringTheory                                                     !   the .clw modules the MAPs name, the same way (owned)
renClasses             &StringTheory                                                     !   a method: every CLASS of the run, NAME>PARENT>flags| - 1 = a member of the old name, 2 = of the new (owned)
renSig                 &StringTheory                                                     !   a procedure: the parameters of its first prototype, as their types (owned)
renTypes               &StringTheory                                                     !   a method: each class its name is used on, a tab and where, after a line end; a procedure: the same for each object its name is used on (owned)
copyQ                  &VitCopyQType                                                     ! the statements of the run so far (owned)
copyFiles              &StringTheory                                                     ! their files, one a line, in the order run (owned)
copyNF                 LONG                                                              ! how many files copyFiles holds
copyProcs              &StringTheory                                                     ! --copies: the procedures the lines are in, one a line, each once in a row
copyNP                 LONG                                                              ! how many copyProcs holds
copyLastSc             LONG                                                              ! the scope of the line before, in this file
copySrc                &StringTheory                                                     ! --copies: the text of the file CopiesAdd is reading (not owned)
copySrcQ               &VitCopySrcQType                                                  ! --copies: the text of each file of the run (owned, and each text in it)
copyLnSt               &StringTheory                                                     ! --copies: the lines of one file of copySrcQ, split (owned)
copyLnF                LONG                                                              !   that file's number, 0 = none yet
copyVlSeq              &VitCopyIdQType                                                   ! --copies=suggest: the numbers and texts in quotes of the statements, in order (owned)
ppLineMap              &LineMapQueue                                                     ! expanded-line -> origin header (owned)
ppSrc                  &StringTheory                                                     ! expanded source buffer (owned)
cmpDir                 STRING(260)                                                       ! --compare=: the folder of the old version, ending in \; blank = off
cmpOut                 &StringTheory                                                     ! --compare=: the report of the run so far, file by file (owned)
cmpSeen                &StringTheory                                                     !   the names of the run's files in upper case, each between bars (owned)
cmpFiles               LONG                                                              !   how many files were compared
cmpNewOnly             LONG                                                              !   the run's files with none of their name in the old folder
cmpOldOnly             LONG                                                              !   the old folder's files with none of their name in the run
cmpChg                 LONG                                                              !   procedures, methods and routines changed
cmpAdd                 LONG                                                              !   added
cmpRem                 LONG                                                              !   removed
cmpRen                 LONG                                                              !   added and removed with the same statements
cmpSame                LONG                                                              !   whose statements are the same
recvMode               BYTE                                                              ! rm:assume / rm:check / rm:strict
dgPure                 &StringTheory                                                     ! KnownRangePureList, for the DeadGuard fact walk
stMeth                 &StringTheory                                                     ! ' NAME NAME ' - every StringTheory method
urData                 &StringTheory                                                     ! ' NAME ' - names the data section of the AutoScopePrep scope mentions (UnseenRead)
urEsc                  &StringTheory                                                     ! ' NAME ' - names whose storage escapes in that scope's code: &=, ADDRESS(), BIND
urInc                  BYTE                                                              ! that scope INCLUDEs a file - in its data, its code or a method that follows it (ScopeIncludes)
lmNames                &StringTheory                                                     ! ' A B C ' - every name the local methods of procedure [lmProcS, lmProcE] use
lmProcS                LONG                                                              ! the procedure lmNames belongs to; -1 = list afresh
lmProcE                LONG
lmInc                  BYTE                                                              ! 1 = one of those methods INCLUDEs a file after its CODE
kwUpper                &StringTheory                                                     ! --kwupper=A,B,C - keywords KeywordCase puts in UPPER whatever its style (owned, ' A B C ')
kwLower                &StringTheory                                                     ! --kwlower=A,B,C - ditto, lower
kwTitle                &StringTheory                                                     ! --kwcapitalise=A,B,C (or --kwcapitalize=, --kwtitle=) - ditto, first letter capitalised
useIncludes            BYTE                                                              ! include expansion enabled (SetupIncludes succeeded)
softIncludes           BYTE                                                              ! the includes are read because a Clarion was found, not because the run asked: a header not found is a note
ppMissed               BYTE                                                              ! the includes of the file in hand were read, and one of them was not found
redPath                STRING(260)                                                       ! .red redirection file
ppDefines              STRING(512)                                                       ! --define= flags for the preprocessor (project compiler flags under --thorough)
rootDir                STRING(260)                                                       ! %ROOT% (Clarion install dir, e.g. c:\Clarion11)
config                 STRING(32)                                                        ! %CONFIGURATION% (Debug/Release)
! engine switches (CLI)
dryRun                 BYTE
verbose                BYTE
timing                 BYTE                                                              ! --timing: a second report line per file - where the run spent its time
tRules                 LONG                                                              !   clock ticks (1/100 s) in rule scans this file, and how many scans ran
nRules                 LONG
tBuiltins              LONG                                                              !   in built-in passes
nBuiltins              LONG
tReparse               LONG                                                              !   in RejoinReparse (a full re-lex)
nReparse               LONG
biTime                 &TimeRowQType                                                     !   the per-built-in breakdown for this file (owned)
ruTime                 &TimeRowQType                                                     !   the per-rule breakdown for this file (owned)
planQ                  &PlanQType                                                        ! grouped dispatch: the rules a pass visits, in order (BuildPlan; the group walk reads it through rw.plan)
loose                  BYTE
widthArg               LONG                                                              ! --width=N. 0 = not given, use the per-file scan. -1 = --width=0, never split.
splitWidth             LONG                                                              ! the limit SplitWideLines works to. Absolute (240), NOT the per-file scan - see WidthPolicy.
acDiag                 BYTE                                                              ! --acdiag - passed to the tokenizer so AlignComments explains itself
cmtGap                 LONG(1)                                                           ! --cmtgap=<n> - spaces between the code and a trailing comment. 1 = as shipped
alignLimit             LONG                                                              ! --cmtlimit=<n> - passed to the tokenizer
alignSlack             LONG                                                              ! --cmtslack=<n> - passed to the tokenizer
alignOutlier           LONG                                                              ! --cmtoutlier=<n> - passed to the tokenizer
declOutlier            LONG                                                              ! --decloutlier=<n> - passed to the tokenizer
cmtWrap                LONG                                                              ! --cmtwrap=<n> - reflow trailing comments so no line passes n. 0 = off
cmtSplit               LONG                                                              ! --cmtsplit=<n> - cut trailing comment rows over n, never join (exclusive with --cmtwrap=)
cmtReach               LONG(3)                                                           ! --cmtreach=<n> - passed to the tokenizer
cmtInner               LONG(12)                                                          ! --cmtinner=<n> - reach for a plain line BETWEEN two commented rows - passed to the tokenizer
cmtFloor               BYTE                                                              ! --cmtfloor= - 0 near, 1 commented, 2 all - passed to the tokenizer
contBracket            BYTE(1)                                                           ! --contindent=bracket - ON by default; indent turns it off - passed to the tokenizer
ignoreMarks            BYTE                                                              ! --ignoremarks / SETTINGS ignoremarks=on: the base64, encoding and gzip marks are not guarded (default off)
cmtKeep                BYTE(1)                                                           ! --cmtkeep=aligned - ON by default - passed to the tokenizer. --cmtkeep=off to align a tidy group anyway
cmtOpBar               BYTE                                                              ! --cmtop=bar - passed to the tokenizer
cmtEndCount            BYTE                                                              ! --cmtend=count - passed to the tokenizer
cmtBarCmt              BYTE                                                              ! --cmtbar=comment - passed to the tokenizer
cmtContNone            BYTE                                                              ! --cmtcont=none - passed to the tokenizer
cmtRun                 LONG(10)                                                          ! --cmtrun=<n> - passed to the tokenizer
colSeqCustom           BYTE                                                              ! --colseq=custom - the program sets its own collating sequence: a CASE on one character keeps its characters
onlyId                 LONG                                                              ! --only=<name-or-id>, resolved to the rule id  (0 = all)
skipId                 LONG                                                              ! --skip=<name-or-id>, resolved to the rule id  (0 = none)
outDir                 STRING(260)                                                       ! blank = in-place (only when inPlace set)
outSuffix              &StringTheory                                                     ! inserted before the extension of each output file (--outsuffix= and/or --outstamp)
bannerUsing            &StringTheory                                                     ! the "using" part of the Processed-by line - the rule file and every switch, as entered (set by the CLI)
inPlace                BYTE                                                              ! --in-place: overwrite originals (outDir blank); a timestamped .bak of each changed file is kept first
stamp                  STRING(40)                                                        ! ' on yyyymmdd at hhmmssth' - one per run; used by --outstamp and the in-place backup name
noBanner               BYTE                                                              ! --nobanner: no Processed-by line at the top of an output file
genMode                BYTE                                                              ! --generated: the .clw files are template-generated with embed comments; generated lines are read-only
genTestRegions         BYTE                                                              ! --testregions (the suite's own): <name>.clw.vtregions names the editable lines of a --generated run without --txa=
genErrors              LONG                                                              ! --generated: files refused (no embed comments, a bad region list) or that failed the end-of-file proof - these reach ERRORLEVEL
genFiles               LONG                                                              ! --generated: the .clw files of the run, and how many of them have embed comments - a run with none is refused
genMarked              LONG
txaOn                  BYTE                                                              ! --txa=<file>: the .txa the .clw files were generated from; each embed is found in them, and their changes go back into it
txaPath                &StringTheory                                                     ! --txa=: its path as given (owned)
txaSrc                 &StringTheory                                                     ! --txa=: the .txa as read, byte for byte (owned)
txaLns                 &TxaLineQType                                                     ! --txa=: its lines (owned)
txaBlks                &TxaBlockQType                                                    ! --txa=: its [SOURCE] blocks (owned)
txaProcs               &TxaProcQType                                                     ! --txa=: its procedures (owned)
txaNew                 &StringTheory                                                     ! --txa=: the new code of each block that changed, end to end (owned)
txaLong                &StringTheory                                                     ! --txa=: the instances too long for tbInst, whole, upper case, each between line feeds (owned)
txaCR                  BYTE                                                              ! --txa=: 1 = its lines end CR LF, 0 = LF alone
txaBad                 LONG                                                              ! --txa=: files refused because an embed of the .txa is not in them as it is there - the .txa is then not written
txaLost                LONG                                                              ! --txa=: files whose changes could not be written back into their blocks
txaChg                 LONG                                                              ! --txa=: blocks whose code changed, declarations and controls whose size or picture changed
txaDecls               &TxaDeclQType                                                     ! --txa=: the locals of the Data pads (owned)
txaCtls                &TxaCtlQType                                                      ! --txa=: the controls with a picture (owned)
txaEdits               &TxaEditQType                                                     ! --txa=: what is written into the .txa (owned)
genFind                &StringTheory                                                     ! --generated: this file's findings on generated code, one row each, not written into the file (owned)
genFindN               LONG                                                              !   and how many
genOff                 &StringTheory                                                     ! --generated: '|NAME|' for each built-in turned off for this file, its changes having touched generated code (owned)
genSiteSaid            &StringTheory                                                     ! --generated: '|NAME:line|' for each site of a built-in refused in this file - its row is written once (owned)
genSiteRows            &StringTheory                                                     ! --generated: the refusal rows GenSiteSay wrote since GenSaveState - name<1>line<1>what, one a line - written again when the net cuts the report (owned)
genSave                &StringTheory                                                     ! --generated: the text before the built-in running now, to go back to (owned)
genMapSave             &TokLineMapQType                                                  !   and the line map that went with it (owned)
genSaveVer             LONG                                                              !   the stream version genSave was taken at; -1 = none taken in this file
genRowsAt              LONG                                                              !   the rows of the list of changes, and the change count, when it was last asked to keep
genChgAt               LONG
genBugsAt              LONG                                                              !   and what the checks had counted then - lintBugs, lintNotes, lintOkN, lintBaseN - so a step undone takes its findings out of every count
genNotesAt             LONG
genOkAt                LONG
genBaseAt              LONG
genHeldAt              LONG
genSarifAt             LONG                                                              !   records(sarifPQ) and the length of sarifPend then (--sarif)
genSarifTxtAt          LONG
genBaseNewAt           LONG                                                              !   the length of baseNew then (a --baseline= being written)
genHist                &VitHistQType                                                     !   a copy of histQ then (--history=; owned)
renPaths               &StringTheory                                                     ! --rename= with --generated: '|path|' for each file of the run, read again to see whether a place is on a generated line (owned)
maxPasses              LONG                                                              ! default 20
! per-run state
totalChanges           LONG
filesChanged           LONG
filesDone              LONG
saveErrors             LONG                                                              ! failed WriteOutput saves (e.g. missing output dir)
loadErrors             LONG                                                              ! sources that were asked for and could not be loaded - these reach ERRORLEVEL
ppErrors               LONG                                                              ! headers that could not be expanded - the type registry is then incomplete
ppNotes                LONG                                                              ! the same, in a run that read the includes only because a Clarion was found - a note, not a failure
curPass                LONG
wantReparse            BYTE                                                              ! set by a builtin to request rejoin/reparse
rulesDirty             BYTE                                                              ! a level-hazard rule replacement fired since the last reparse. A MEMBER, not a RunPass local: a rule that fires AFTER the last builtin
                                                                                         !   of a pass must still force the reparse before the NEXT pass's first builtin (and before the deferred FINAL pass) - as a local the
                                                                                         !   flag died at RunPass exit and the damage leaked across. Cleared by RejoinReparse itself (whoever reparses, the stream is fresh).
sawAlign               BYTE                                                              ! AlignComments requested by the rule file (run once, after convergence)
noEndEol               BYTE                                                              ! the file's last line had no line end: one is added while it is worked on and taken off when it is written
txaSaid                BYTE                                                              ! the refusal has been logged for this file (once, not once per pass)
txaHigh                LONG                                                              ! a byte from 0 to 8 the current .txa holds in its own text, -1 = none: the file is read, not written
isTxa                  BYTE                                                              ! the current file is a .txa (template export), not plain source. Set by TransformFile from the extension. It turns on
                                                                                         !   the pre/post wrap below AND refuses the three analyses that cannot see template-generated code - see TxaPreProcess.
tsProven               &TsProvenQType                                                    ! guarded-setLength proofs carried ACROSS passes (owned; per FILE, freed in TransformFile/TransformText)
progressFn             STRING(260)                                                       ! live progress file, overwritten per step; blank = off
progLast               LONG                                                              ! last Progress() write (clock centisec) - throttle disk writes
acScopeId              LONG                                                              ! scope the ac* cache below describes (0 = none)
acVer                  LONG                                                              ! the version of the token stream the cache was filled on (StreamVer)
acCodeT                LONG
acMainEnd              LONG
acBail                 BYTE                                                              ! GOTO/COMPILE/OMIT in the scope (or no CODE) -> verdict UNKNOWN
dbgFlow                BYTE                                                              ! the built-in running follows the order statements run in (FlowCheck): its comments stand aside where a debug line shapes a block (LintSay)
dbgSaid                &StringTheory                                                     ! ' NAME ' - the procedures of this file already reported as left alone for a debug line (owned)
dbgPend                &StringTheory                                                     ! the report rows about them not written yet, a line feed after each: DebugTell writes them (owned)
acWhyLine              LONG                                                              ! diag: source line of the token that made AutoVerdict return UNSAFE (0 = n/a)
acWhyTxt               STRING(900)                                                       ! diag: conviction state + push/pop ledger for the traced symbol
acWhyElig              STRING(120)                                                       ! WHY: why AutoEligible refused the last symbol it was asked about ('' = it did not)
hoistWhy               STRING(120)                                                       ! WHY: what stopped CondIsPureRead proving the last IF test it was asked about
acRoutQ                &RoutSpanQType                                                    ! routines of the cached scope
acRoutNames            &StringTheory                                                     ! ' NAME ' - each name used in those routines, not after a dot (AutoEligible)
afParam                BYTE                                                              ! AutoVerdict is walking a callee's PARAMETER (AutoParamFirst), not a local
afLeak                 BYTE                                                              !   a RETURN or a DO was met while it was unset
afEnd                  BYTE                                                              !   it was set where the main code ends
afUntouched            BYTE                                                              !   the walk met it nowhere
afUHit                 BYTE                                                              !   the walk stopped at a call whose answer is not known (U)
afTaint                BYTE                                                              ! an answer met a body still being walked: it is U, and not kept
afIfW                  BYTE                                                              ! AfAlways: the W just answered is a call that is the start of an IF's test
afWr                   BYTE                                                              ! AutoArgFirst: the callee writes that slot before it reads it, wherever the call stands
afMemo                 &StringTheory                                                     ! ' OWNER.NAME#k=X ' - AutoParamFirst's answers in this AutoCheck pass (owned)
afBase                 &StringTheory                                                     ! ' NAME#k CLASS.NAME#k ' - calls known not to read that slot first (owned)
afUser                 &StringTheory                                                     !   and those the AutoCheck line's FILLS(...) adds (owned)
acDotQ                 &DotRootQType                                                     ! sorted roots of the scope's merged dotted tokens (may hold dups; hit/miss lookup only)
sums                   &SumQType                                                         ! per-file procedure summaries (owned); BuildSummaries makes them for the token stream as it stands
sumsVer                LONG                                                              ! the version of the token stream the summaries were made on (StreamVer); -1 = they are made again
sumsBuild              LONG                                                              !   the symbol table's count of builds then
sumsEdit               LONG                                                              !   the tokenizer's count of writes then (nEdit)
sumsProg               LONG                                                              !   and what was known of the program module then
argMarks               BYTE                                                              ! ArgFact's second answer: 1 = the R it gave is M - the body reads that parameter's encoding or base64 flag
sumsOn                 BYTE                                                              ! a built-in is running: the summaries made for it are kept while all four still hold
doRefs                 &DoRefQType                                                       ! UnusedRoutines' index of every DO (owned) - see BuildDoIndex
clsDecls               &ClsDeclQType                                                     !   and of every column-1 CLASS declaration (owned)
doIdxOn                BYTE                                                              !   1 while the index is current: RoutineReferenced and LocalClassDeclared look it up instead of walking
lbClipNext             LONG                                                              ! LbClipLineAt's second answer: the first token past the clip line (a member: the method's second answer)
lbWhy                  STRING(200)                                                       ! LbValueReadOK's reason when it refuses (a member: its second answer)
lbSepTxt               STRING(96)                                                        ! LbSepAt's answers: the split's separator literal as written,
lbSepN                 LONG                                                              !   its length in bytes,
lbSepByte              LONG                                                              !   that byte when there is only one,
lbSepSpc               BYTE                                                              !   and 1 when a space is one of its bytes
scOpen                 LONG                                                              ! SplitOwnArgs' answers: the split call's own brackets, found by
scClose                LONG                                                              !   depth across a '|' continuation,
scArgN                 LONG                                                              !   its number of arguments,
scSepTok               LONG                                                              !   the first argument's token when it is one token,
scQrm                  BYTE                                                              !   the fourth given and not false (pRemoveQuotes),
scQuo                  BYTE                                                              !   the second given and not '' or a space (pQuoteStart),
scClip                 BYTE                                                              !   st:clip as the fifth (pClip),
scSpace                BYTE                                                              !   and a lone space as an argument
slWhy                  STRING(200)                                                       ! SplitLineKind's reason when it answers 0,
slStmt                 LONG                                                              !   the split statement's first token - its receiver -
slLine                 LONG                                                              !   and the first token of its logical line
curFile                STRING(260)
layRow                 BYTE                                                              ! a file no rule changed: GenLayoutOk names each layout step in the report - 2 once one has

Construct              Procedure()
Destruct               Procedure()
Init                   Procedure(VitRules pRl),virtual
SetupIncludes          Procedure(STRING pRedPath, STRING pRootDir, STRING pConfig, <STRING pDefines>),BYTE,PROC,virtual ! enable include expansion; returns 1 if enabled
ApplyCmtSetting        Procedure(STRING pKey, STRING pVal, *STRING pErr),BYTE,PROC,virtual ! set one alignment field from a name=value (profile SETTINGS or workbench); 1 ok, 0 fail (pErr says why)
ApplyAlignToTokenizer  Procedure(),virtual                                               ! hand those settings to the TOKENIZER, where the aligners read them. Called by BOTH entry points, so the preview cannot drift from a batch run
TransformFile          Procedure(STRING pFn, StringTheory pLog),LONG,PROC,virtual        ! returns changes for this file
TransformText          Procedure(StringTheory pSrc, StringTheory pOut, StringTheory pLog),LONG,PROC,virtual ! in-process preview - transform a text buffer, never writes; pOut = transformed text, returns change
                                                                                                            !   count. Uses the SAME parse/symbols/fixpoint/resolver as TransformFile (honesty invariant).
RunPass                Procedure(StringTheory pLog),LONG,virtual                         ! one pass; returns its change count
RepHasLevelKeyword     Procedure(),LONG,virtual                                          ! current rule replacement carries IF/LOOP/CASE/ELSE/END/... (level damage possible)
DoBuiltin              Procedure(LONG pRow, StringTheory pLog),LONG,virtual              ! change count; may set wantReparse
BuiltinNames           Procedure(),STRING,virtual                                        ! every name DoBuiltin dispatches, comma-separated, spelt as the README spells them
KnownBuiltin           Procedure(STRING pName),BYTE                                      ! 1 = BuiltinNames carries pName, in any case
CheckBuiltinNames      Procedure(VitRules pRl, StringTheory pBad),LONG,PROC              ! a BUILTIN line naming no builtin is a rule-file ERROR; pBad gets one line each; returns how many
SetOnceFresh           Procedure(STRING pNameU, LONG pSc, LONG pFirst, LONG pLast, LONG pLine),LONG,virtual ! 1 = that local StringTheory is set once, fresh, before pLine: its whole buffer is its value
QsPlain                Procedure(LONG pTok),BYTE,virtual                                 ! QueueScanGet: a label with no dot
QsTypeText             Procedure(LONG pDecl, StringTheory pOut),virtual                  ! QueueScanGet, CountOnce: the type after a declaration, to the end of its brackets
QsInBlock              Procedure(LONG pDecl, LONG pTok),BYTE,virtual                     ! QueueScanGet, CountOnce: pTok is inside the QUEUE declared at pDecl
DeclInOver             Procedure(LONG pDecl),BYTE,virtual                                ! QueueScanGet, CountOnce: the declaration is OVER another, or in a structure OVER one
DeclOwnerTok           Procedure(LONG pDecl),LONG,virtual                                ! OpenCloseInLoop, PictureDisplay: the opening word of the structure the declaration is a field of; 0 = none
QsLineEnd              Procedure(LONG pTok),BYTE,virtual                                 ! QueueScanGet: a line end with no comment or continuation
NameIsFile             Procedure(STRING pNameU, LONG pTok, StringTheory pLog),LONG,virtual ! 1 = the name at pTok is a FILE, declared here or in the program module
ScopeHasInclude        Procedure(LONG pScopeId),LONG,virtual                             ! 1 = the code of that procedure, method or routine INCLUDEs a file - what it does there cannot be seen
ThreadAround           Procedure(VitTokenize pTk, LONG pDeclTok),LONG,virtual            ! 1 = the declaration at pDeclTok is inside a structure declared THREAD
MayBeIncluded          Procedure(STRING pNameU, LONG pTok),LONG,virtual                  ! 1 = the name used at pTok may be declared in a file INCLUDEd there, out of this table's sight
SarifFlush             Procedure(),virtual                                               ! --sarif: this file's results, with the lines of the file written
SarifEsc               Procedure(StringTheory pSt),virtual                               ! pSt as JSON string text, in ASCII
SarifUri               Procedure(StringTheory pSt),virtual                               ! pSt, a path, as a URI
Cp1252                 Procedure(LONG pByte),LONG,virtual                                ! the character a Windows-1252 byte stands for
Hex                    Procedure(LONG pV, LONG pDigits),STRING,virtual                   ! pV in pDigits hex digits
DeclNameTok            Procedure(LONG pDeclTok, STRING pNameU),LONG,virtual              ! the token that spells the declaration's name: a parameter's declTok is its ',' or ')'
InProtoLine            Procedure(LONG pTok),LONG,virtual                                 ! 1 = the line of pTok is a PROCEDURE or FUNCTION header or prototype, up to pTok, or a MAP prototype
ProgramRead            Procedure(StringTheory pLog),LONG,virtual                         ! 1 = the program module this MEMBER module names is read: progSyms at progTok answer for its global data
ProgramQuiet           Procedure(),virtual                                               ! the same read with nothing written to the report: progQuiet gets the answer
ProgramLoad            Procedure(VitTokenize pTk, STRING pHere, StringTheory pFn),LONG,virtual ! the program module pTk's MEMBER statement names, into progTk/progSyms: 1 = read, -1 = not found or no CODE, 0 = no MEMBER('name')
ProgramKeep            Procedure(),virtual                                               ! --rename=: the program module in hand goes to progKept, as it was first read
ProgramKept            Procedure(),BYTE,virtual                                          ! --rename=: 1 = the program module progFn names was kept, and is in hand again
PicShown               Procedure(STRING pTok),STRING,virtual                             ! --compare=, --copies: a picture in capitals but the text it shows
StmtsOf                Procedure(VitTokenize pTk, VitSymbols pSyms, VitStmtQType pQ),virtual ! --compare=: the statements of a file, in order, with their lines, scopes and hashes
CmpUnits               Procedure(VitTokenize pTk, VitSymbols pSyms, VitStmtQType pQ, VitCmpUnitQType pU),virtual ! --compare=: the procedures, methods and routines those statements are in
CmpDiff                Procedure(VitStmtQType pO, LONG pOA, LONG pON, VitStmtQType pN, LONG pNA, LONG pNN, StringTheory pTxt),LONG,virtual ! --compare=: how many statements of one procedure differ, 0 = none; pTxt says how and where
CompareFile            Procedure(STRING pFn),virtual                                     ! --compare=: this file against the old folder's file of its name, into cmpOut
CompareOldOnly         Procedure(STRING pName),virtual                                   ! --compare=: a file of the old folder, said when the run has none of its name
CompareWrite           Procedure(StringTheory pOut),virtual                              ! --compare=: the report, at the end of the run
Xref                   Procedure(STRING pFn, StringTheory pLog),virtual                  ! --xref: this file's cross-reference, appended to xrefOut
XrefAllWrite           Procedure(),virtual                                               ! --xref over several files: the merged section, appended to xrefOut
XrefHtmlIndexWrite     Procedure(),virtual                                               ! --xref=html: index.html and explorer.css, at the end of the run
XrefHtmlIncWrite       Procedure(),virtual                                               ! --xref=html: a page for each INCLUDEd file a name of the run is declared in
XrefHtmlCalls          Procedure(StringTheory pIdx),virtual                              ! --xref=html: what each piece of code calls and what calls it, and its figures, on the pages of the run, and as a table in pIdx
Metrics                Procedure(STRING pFn),virtual                                     ! --metrics: this file's procedures, appended to metricsOut
ScopeFigures           Procedure(LONG pFrom, LONG pTo, BYTE pKind, *LONG pPaths, *LONG pDepth, <VitTokenize pTk>),virtual ! the paths and the depth of one scope's code, as --metrics counts them
Doc                    Procedure(STRING pFn),virtual                                     ! --doc: this file's procedures, appended to docOut
FilesAdd               Procedure(STRING pFn, StringTheory pLog),virtual                  ! --files: this file's FILEs, and every statement and field that touches one
FilesWrite             Procedure(StringTheory pOut),virtual                              ! --files: what touches each FILE, into pOut
UnusedAdd              Procedure(STRING pFn, StringTheory pLog),virtual                  ! --unused: what this file declares, and every name its code names
UnusedWrite            Procedure(StringTheory pOut),virtual                              ! --unused: what nothing in the run calls or uses, into pOut
UnusedMapInc           Procedure(STRING pName, STRING pFn, LONG pDepth, BYTE pD=0),virtual ! --unused: a file a MAP INCLUDEs - its source modules and its prototypes called from outside; pD 1 = a file of data
UnusedMapMod           Procedure(STRING pLit, STRING pFn, STRING pFn2),virtual           ! --unused: the source module a MAP names
UnusedClassMod         Procedure(STRING pLit, STRING pFn, STRING pFn2),virtual           ! --unused: the class module a CLASS names, when its MEMBER line names a program
CopiesAdd              Procedure(STRING pFn),virtual                                     ! --copies: this file's statements, added to copyQ
Rename                 Procedure(StringTheory pLog),LONG,virtual                         ! --rename=: this file's declaration and uses of the name; the count of tokens changed
RenameScan             Procedure(STRING pFn),virtual                                     ! --rename=: one file of the run, read before any is changed - what the name is there, and what stops the rename
RenameScanInc          Procedure(STRING pName, STRING pDir, STRING pFrom, LONG pLine),virtual ! a file a MAP INCLUDEs: a prototype of either name, and the modules it names
RenameDataInc          Procedure(STRING pName, STRING pDir, STRING pFrom, LONG pLine, BYTE pDepth=0, BYTE pLib=0),virtual ! a file an INCLUDE in data names: the old name in it, or a declaration of the new
RenameIncUses          Procedure(STRING pLit, STRING pFn, STRING pWordU),BYTE,virtual    ! a .clw file an INCLUDE in data names: 1 = it may use the method pWordU
RenameModule           Procedure(STRING pLit, STRING pFrom, BYTE pCls=0),virtual         ! MODULE(name) in a MAP of the file pFrom: the .clw module it names, kept in renMods
RenameDecide           Procedure(),virtual                                               ! once a run, after every file is read: what the name is, and whether it may be renamed
RenameRefuse           Procedure(BYTE pFor, STRING pWhy),virtual                         ! keep the first reason: pFor 1 = whatever the name is, 2 = as a procedure, 3 = a routine, 4 = a method
RenameFileKind         Procedure(VitTokenize pTk, VitSymbols pSy, STRING pFn),BYTE,PROC,virtual ! 1 = a MEMBER module, whose program module is kept in renProgFn; 2 = a PROGRAM; 0 = neither
RenameWalk             Procedure(VitTokenize pTk, VitSymbols pSy, STRING pFn, BYTE pWrite),LONG,PROC,virtual ! a procedure or a routine: its places in one file, read (pWrite 0) or renamed (1); the count renamed
RenameTypeOf           Procedure(VitTokenize pTk, VitSymbols pSy, STRING pFn, LONG pTok, STRING pRcv, BYTE pWrite, *LONG pProg, *BYTE pFar),STRING,virtual ! the class of what a method is used on; blank = it cannot be told
RenameObjKin           Procedure(VitSymbols pSy, BYTE pFar, STRING pType, STRING pNameU, StringTheory pKin),BYTE,virtual ! the classes of an object: 0 = it is no class; 1 = none has a method of the name; 2 = cannot be told; 3 = one has
RenameFirstType        Procedure(),STRING,virtual                                        ! a procedure: the type of its first parameter; blank = none, or no object
RenameMethWalk         Procedure(VitTokenize pTk, VitSymbols pSy, STRING pFn, BYTE pWrite),LONG,PROC,virtual ! the same for a method, Class.Method
RenameProgOpen         Procedure(VitTokenize pTk, STRING pFn),LONG,virtual               ! 1 = progSyms at progTok answer for the program module pTk, read from pFn, names as a MEMBER module
RenameCode             Procedure(StringTheory pLog),LONG,virtual                         ! --rename= of a procedure, a routine or a method in this file, as RenameDecide settled it
RenameInCode           Procedure(VitTokenize pTk, VitSymbols pSy, LONG pTok),BYTE,virtual ! 1 = the token stands in code; 0 = in data, a MAP, a header or between procedures
RenameLineOf           Procedure(VitTokenize pTk, LONG pTok),LONG,virtual                ! the line of a token in that stream
RenameTaken            Procedure(STRING pNameU),BYTE,virtual                             ! Clarion's own word: 1 = a keyword, 2 = a data type, 3 = a built-in procedure; 0 = none of them
RenameVarTaken         Procedure(STRING pNameU, BYTE pPrefixed),BYTE,virtual             ! a variable's new name: 1 = a word that may label nothing, 2 = a data type with no prefix, 3 = a structure only; 0 = it may
RenameSpellCount       Procedure(VitTokenize pTk, STRING pU, BYTE pTy=0),LONG,virtual    ! a variable: the words of the expanded stream pTk spelt pU that an INCLUDEd file holds, where a use may stand
RenameIncFile          Procedure(STRING pLit, STRING pOldU, STRING pNewU, BYTE pDepth=0),BYTE,virtual ! a variable: the file an INCLUDE names, and the files it INCLUDEs, read on the spot: 0 = neither name in them, 1 = one is, 2 = one was not read
RenameOwnerIsClass     Procedure(VitSymbols pSy, STRING pDotted, LONG pTok),BYTE,virtual ! a field: 1 = the dotted name reaches its last part through an object of a CLASS
RenameFldOwner         Procedure(VitSymbols pSy, LONG pDt, STRING pLblU),STRING,virtual  ! a field: the label of the structure that holds the field declared at pDt
RenameLikePre          Procedure(VitTokenize pTk, VitSymbols pSy, LONG pDt, STRING pOwnerU, STRING pLblU, STRING pPreU),LONG,virtual ! a field: the first declaration with the same fields and a prefix of its own; 0 = none
RenameIncNew           Procedure(STRING pNameU),BYTE,virtual                             ! a program global in a MEMBER module: 1 = a file INCLUDEd here declares the new name
RenameIsA              Procedure(STRING pTypeU, STRING pClsU),BYTE,virtual               ! 1 = the class pTypeU is pClsU, or is derived from it through the classes of the run
RenameClsOf            Procedure(STRING pU, *STRING pParent),BYTE,virtual                ! the CLASS pU of the run: pParent its parent, blank = none; its flags + 1; 0 = not a class of the run
RenameNamesOk          Procedure(STRING pFrom, STRING pTo),BYTE,virtual                  ! the two names of --rename=: labels, the first may be Class.Method and then the second Class.NewName
CopiesWrite            Procedure(StringTheory pOut),virtual                              ! --copies: the runs of statements that appear twice or more, and the copies with a statement or two different, into pOut
CopiesNames            Procedure(LONG pA, LONG pB, LONG pN, StringTheory pTxt),LONG,virtual ! --copies=names: how many statements from rows pA and pB use their names the same way; pTxt the names that differ
CopiesWord             Procedure(STRING pU),BYTE,virtual                                 ! --copies=names: 1 = a word of the language, kept as written; 0 = a name
CopiesReset            Procedure(),virtual                                               ! the statements of the run so far forgotten
CopiesOf               Procedure(LONG pFile, LONG pFrom, LONG pTo, VitCopyHitQType pHits),LONG,virtual ! the places the statements of lines pFrom to pTo of file pFile appear again; -1 = no whole statement there
CopiesOfWrite          Procedure(StringTheory pOut),LONG,virtual                         ! --copies-of=: those places, appended to pOut; -1 = the file is not one of the run's
CopiesSrcFree          Procedure(),virtual                                               ! --copies: the text kept of each file forgotten
CopiesLn               Procedure(LONG pFile, LONG pLn, StringTheory pOut),BYTE,proc,virtual ! line pLn of file pFile of the run, as written; 0 = not kept
CopiesLines            Procedure(LONG pFile, LONG pFrom, LONG pTo, StringTheory pOut),BYTE,proc,virtual ! the code of those lines, to quote; 0 = not kept
CopiesBody             Procedure(LONG pFile, LONG pFrom, LONG pTo, VitCopyParQType pPar, BYTE pIndent, StringTheory pOut),BYTE,proc,virtual ! those lines with the parameters' names in; 0 = not kept
ProgramCharCap         Procedure(STRING pName, StringTheory pLog),LONG,virtual           ! DeclaredCharCap asked of the program module's global data, 0 = not one or not read
PwAsk                  Procedure(STRING pName, LONG pUse),LONG,virtual                   ! the token at which to ask for the name a control uses: the use, or the file's first when its own scope declares it below
ProgramDecimal         Procedure(STRING pName, *LONG pDigits, *LONG pPlaces, StringTheory pLog),LONG,virtual ! DeclaredDecimal asked of the program module's global data
ProgName               Procedure(STRING pName),STRING,virtual                            ! the name as the program module in hand spells it: the old one for a name --rename= changed here
PoolHintFill           Procedure(StringTheory pLog, BYTE pFile),LONG,PROC,virtual        ! the line numbers of PoolHint's comments, put in when the file is finished; pFile = 1 when the text goes to a file
SameBranchesNote       Procedure(LONG pIfTok),LONG,PROC,virtual                          ! the same comment above an IF that HoistCommonBranchCode has just emptied; said only when SameBranches is on
LintSay                Procedure(LONG pTok, STRING pMark, STRING pRest, BYTE pEnd=0, <STRING pTail>),BYTE,virtual ! the comment a possible-bug check leaves above the statement pTok is in; 0 = it is there already, or may not be written
LintBlocked            Procedure(LONG pTok, STRING pText),LONG,virtual                   ! 1 = a comment line pText may not be written on the line pTok begins: a COMPILE or OMIT block there forbids it
LintOk                 Procedure(LONG pTok, BYTE pEnd),LONG,virtual                      ! 1 = a `! #ok` quietens the check running now for the statement at pTok
FixFor                 Procedure(LONG pTok, <STRING pText>),LONG,virtual                 ! 1 = --fix= names the check running now, and no `! #ok` stands at the statement of pTok
LintTally              Procedure(LONG pTok, STRING pText, BYTE pEnd=0, BYTE pOnce=0),BYTE,virtual ! 1 = a finding counted; 0 = a `! #ok` or the baseline holds it
LintMarked             Procedure(LONG pTok, STRING pText),virtual                        ! an IF marked as always or never true, counted as a finding
AlwaysMark             Procedure(LONG pTok, StringTheory pOut),BYTE,virtual              ! 1 = the comment line that ends at pTok is an IF AlwaysTrueTest commented out; pOut = its finding
AlwaysMarkText         Procedure(StringTheory pSt, StringTheory pOut),BYTE,virtual       ! the same, of a text's last line
SarifHold              Procedure(LONG pTok, STRING pText, BYTE pEnd, LONG pLine, LONG pNs, STRING pLvl),virtual ! --sarif: one result, held till the file is finished
LintFound              Procedure(LONG pTok, STRING pText, BYTE pEnd=0, LONG pLine=0, BYTE pOnce=0),LONG,virtual ! 1 = the baseline holds this finding; else it is recorded for --sarif and a baseline being written
LintUnsay              Procedure(LONG pTok, STRING pMark),LONG,virtual                   ! a fix written: the comment of an earlier run above it, holding pMark, goes; 1 = a line went
LintIsBug              Procedure(STRING pText),BYTE,virtual                              ! 1 = a #Possible bug: or #Possible leak: finding
CallTests              Procedure(LONG pTok, StringTheory pLog, BYTE pD=0),BYTE,virtual   ! 1 = the statement at pTok calls a procedure or routine that tests ERRORCODE(), or one whose code is not here
RoutineNoCode          Procedure(LONG pRow),BYTE,virtual                                 ! 1 = that scopes row is a ROUTINE with no CODE: the prep would bail
ScopeHasWord           Procedure(LONG pRow, STRING pWordU),BYTE,virtual                  ! 1 = the scope at that scopes row holds the word
BaselineLoad           Procedure(STRING pFn, StringTheory pErr),BYTE,virtual             ! --baseline=: read the file, or set it to be written
HistCount              Procedure(STRING pMark),virtual                                   ! --history=: one finding more, of the kind pMark begins with and of the check running now
HistAdd                Procedure(STRING pName, LONG pN),virtual                          ! --history=: pN more of the count named pName
HistWrite              Procedure(STRING pFn, STRING pFiles, StringTheory pErr),LONG,virtual ! --history=: this run's counts added to the end of the file; 0 = not written, pErr says why
HistWriteWide          Procedure(STRING pFn, STRING pFiles, StringTheory pErr),LONG,virtual ! --history-wide=: this run's counts as one line, a column each; 0 = not written, pErr says why
RepairNoteText         Procedure(StringTheory pTxt),LONG,virtual                         ! the repair on one piece of comment text - every glued note phrase gets "  !" in front; returns how many
CcValueAt              Procedure(LONG pIx, *STRING pRecvU, *LONG pEnd),LONG,virtual      ! ClippedCompare: a value read at pIx - getValue() or the direct read - its receiver and last token
CcRecvText             Procedure(LONG pIx),STRING,virtual                                ! ClippedCompare: the receiver as written, from the first token of a value read
IsuSpanText            Procedure(LONG pS, LONG pE, StringTheory pOut),virtual            ! a token span rendered with its ORIGINAL spacing (strBefore), unlike MgSpanText which joins with one space
IsuNearMark            Procedure(LONG pFrom, LONG pTo),BYTE,virtual                      ! 1 = a store or its reads sit beside or inside code the always-true test marked
IsuStmtEnd             Procedure(LONG pFirst),LONG,virtual                               ! last token of the statement starting at pFirst, or 0 if it is continued with '|' or runs off the end
IsuNextStmt            Procedure(LONG pAfter),LONG,virtual                               ! first token of the next statement after pAfter, skipping EOLs; 0 = none
IsuIsWrite             Procedure(LONG pTok),LONG,virtual                                 ! is pTok WRITTEN - next token '=' - rather than read? A write KILLS an earlier store
IsuExprType            Procedure(LONG pS, LONG pE, *LONG pWidth, *LONG pLit),STRING,virtual ! the static type of an expression: STRING (pWidth), BYTE..ULONG, SREAL, REAL; '' = not readable
IsuOperandType         Procedure(LONG pS, LONG pE, *LONG pWidth, *LONG pLit),STRING,virtual ! one operand of it: a token, a call, a StringTheory reader, a subscript
IsuJoinType            Procedure(LONG pS, LONG pE, *LONG pWidth),STRING,virtual          ! `a & b` at the top: a STRING, the sum of known widths or 0
IsuKeywordClass        Procedure(STRING pTypeU),STRING,virtual                           ! a type keyword as one of those classes
IsuLiteralWidth        Procedure(StringTheory pTok),LONG,virtual                         ! characters in a string literal, quotes off, escapes counted
IsuTypeExact           Procedure(LONG pSymRow, BYTE pIsST, LONG pS, LONG pE),LONG,virtual ! does the store's target hold the expression's value exactly?
SplitCallArgs          Procedure(StringTheory pOut, LONG pS, LONG pE),virtual            ! a call's arguments one to a line, split at the commas outside every bracket
RemoveUnusedPass       Procedure(StringTheory pPrefix, StringTheory pExclU, StringTheory pLog),LONG,virtual ! one scan of the symbol table; returns count commented
SymUsed                Procedure(STRING pNameU, LONG pStart, LONG pEnd, LONG pDeclLine),LONG,virtual ! name referenced as a token after its decl line, within scope
! --- UnusedRoutines: comment out routines never invoked via DO in their owning proc ---
LbClipLineAt           Procedure(LONG pFrom, STRING pNameU),LONG,virtual                 ! LoopBlankRecords: is the line at pFrom exactly <name>.clip()? lbClipNext = the line after it
LbValueReadOK          Procedure(STRING pNameU, LONG pEndTok, LONG pTo),LONG,virtual     ! LoopBlankRecords' G2: 1 = no read of the value after the loop before a write certain to run; 0 = refused, lbWhy says
LbSepAt                Procedure(LONG pTok),LONG,virtual                                 ! LoopBlankRecords' G1: the separator token pTok is a string literal? lbSepTxt/lbSepN/lbSepByte
LbEmitAt               Procedure(LONG pSplitTok, LONG pSepTok, LONG pLoopTok, LONG pPastTok, LONG pLogLine, StringTheory pLog),virtual ! LoopBlankRecords' edit: the loop goes, the clip or the strip loop goes in front of the split
SplitOwnArgs           Procedure(LONG pTail),LONG,virtual                                ! the split call's arguments, by depth from its own '(' - scOpen, scClose, scArgN, scSepTok, scQrm, scClip, scSpace
SplitLineKind          Procedure(LONG pTail, STRING pRecvU),LONG,virtual                 ! 1 = the split is its whole line, 2 = it shares it with ;-joined plain statements, 0 = refused (slWhy)
RelineSplitLine        Procedure(LONG pTok),LONG,PROC,virtual                            ! put each ;-joined statement of the line on a line of its own, as SplitStatements does
GotoBackTop            Procedure(LONG pAt, LONG pFirst, LONG pLast),LONG,virtual         ! the earliest column-1 label at or above pAt that a GOTO after it names, 0 = none
RemoveUnusedRoutinesPass Procedure(StringTheory pPrefix, StringTheory pExclU, StringTheory pLog),LONG,virtual ! one scan of routine scopes; returns count commented
BuildDoIndex           Procedure(),virtual                                               ! UnusedRoutines: one walk of the file into doRefs and clsDecls, sorted by name
BuildPlan              Procedure(),virtual                                               ! grouped dispatch: fill planQ for this pass and hand it to the rewriter
PassVisits             Procedure(LONG pRow),LONG,virtual                                 ! 1 = RunPass would give this rule its turn (kind, SKIP, group, --only=, --skip=)
RoutineReferenced      Procedure(STRING pNameU, LONG pProcStart, LONG pProcEnd),LONG,virtual ! a `DO <pNameU>` token pair anywhere in the owning proc span
RoutineRefByMethod     Procedure(STRING pNameU, LONG pProcStart, LONG pProcEnd, StringTheory pFileCls),LONG,virtual ! 1 = a method of a class in the proc's DATA DOes it; 2 = one of a class this file never declares does
LocalClassDeclared     Procedure(STRING pClsU, LONG pProcStart, LONG pProcEnd),LONG,virtual ! is `<pClsU> CLASS` a column-1 declaration between the proc header and its CODE?
FileClassList          Procedure(StringTheory pOut),virtual                              ! ' A B C ' - every column-1 CLASS label in the file, one scan
ProcIncludes           Procedure(LONG pStart, LONG pEnd),LONG,virtual                    ! an INCLUDE after the span's CODE statement - the included file may hold the DO
ScopeIncludes          Procedure(LONG pScopeId),LONG,virtual                             ! 1 = an INCLUDE in the scope (data, code, routines) or, for a procedure, in a method that follows it
IncOrSectionAt         Procedure(LONG pTok),BYTE,virtual                                 ! 1 = that token is the word INCLUDE or SECTION with its bracket
SectionIn              Procedure(LONG pStart, LONG pEnd),LONG,virtual                    ! the first SECTION line in that span, by its token; 0 = none
MayHaveLocalMethods    Procedure(LONG pScopeId),LONG,virtual                             ! 1 = ask UsedInLocalMethods: a procedure, or a method whose data section declares a CLASS or INCLUDEs a file
CommentOutSpan         Procedure(LONG pStartTok, LONG pEndTok, STRING pHeader),LONG,PROC,virtual ! '!'-prefix every first-on-line token in the span (header on line 1); returns lines commented
! --- UnreachableCode: comment code after an unconditional RETURN/EXIT/BREAK/CYCLE/GOTO ---
RemoveUnreachablePass  Procedure(StringTheory pPrefix, StringTheory pLog),LONG,virtual   ! one scan of proc/method/routine exec ranges
WalkUnreachable        Procedure(LONG pExecStart, LONG pExecEnd, StringTheory pPrefix, StringTheory pLog),LONG,virtual ! dead-state walk over one code range; returns lines commented
IsTransferKw           Procedure(STRING pKwU),LONG,virtual                               ! RETURN/EXIT/BREAK/CYCLE/GOTO = unconditional transfer of control
FirstTokAfterLine      Procedure(LONG pTok),LONG,virtual                                 ! first token on a later line than pTok's (0 if none) - routine exec start when no CODE keyword
! --- UnusedAssignments: comment assignments to a simple local never READ (write-only var) ---
RemoveDeadStoresPass   Procedure(StringTheory pPrefix, StringTheory pLog),LONG,virtual   ! one scan: per eligible local, classify reads/writes; comment writes if 0 reads
PerStoreDeadStores     Procedure(LONG pCodeT, LONG pEndT, STRING pNameU, BYTE pAllowEnd, StringTheory pPrefix, StringTheory pLog, BYTE pStr=0),LONG,virtual ! v2: straight-line per-store liveness (overwritten-before-read)
                                                                                                                                                            !   for a read>0 var; pAllowEnd=0 for STATIC/THREAD
RhsSingleSafe          Procedure(LONG pAssignTok),LONG,virtual                           ! 1 = RHS is a single non-'(' token ending the line (no call, no continuation) = side-effect-free
InExecute              Procedure(LONG pTok, LONG pFromT),LONG,virtual                    ! the enclosing EXECUTE's token, or 0 - its arms are alternatives, so dropping one RENUMBERS the rest
HayType                Procedure(STRING pTok, LONG pIx),STRING,virtual                   ! the type an instring() haystack token resolves to, dotted chains included; '' = unresolved
InstrOneChar           Procedure(LONG pS, LONG pE),BYTE,virtual                          ! 1 = the needle in tokens pS..pE is provably one character (InstringOneCharToST)
ValuePtrPick           Procedure(STRING pNameU, LONG pAt),LONG,virtual                   ! 1 = pNameU is a StringTheory's valuePtr, so a single-index pick of it is one character
ArmOfExecute           Procedure(LONG pTok),LONG,virtual                                 ! the EXECUTE whose ARM the statement at pTok is (innermost block only), or 0
UsedInLocalMethods     Procedure(STRING pNameU, LONG pProcStart, LONG pProcEnd),LONG,virtual ! the name is used in a method of a class the procedure declares - they share its locals
UlmFill                Procedure(LONG pProcStart, LONG pProcEnd),virtual
ObjEscapes             Procedure(STRING pNameU, LONG pAtTok),BYTE,virtual                ! 1 = the object can be read without being named: a parameter, a reference, a local class's method, handed whole to a call
NameHolds              Procedure(STRING pOuterU, STRING pNameU),LONG,virtual             ! 1 = pNameU is a member of pOuterU, at any depth: SELF holds SELF.BUF
ObjReach               Procedure(STRING pNameU, LONG pAt, BYTE pWhat),STRING,virtual     ! why the object can be reached unseen, or blank: 1 a reference or a call that may keep one, 2 its Stream(), 4 the summaries are built, 8 only its lines matter
IsPlainAt              Procedure(LONG pTok),BYTE,virtual                                 ! 1 = the StringTheory named at pTok is a plain local: nothing but its code reaches, marks, streams or hands it on
RenameTypeWhy          Procedure(STRING pFromU, STRING pToU, LONG pSc),STRING,virtual    ! why the mentions of local pFromU may not be renamed onto local pToU: not declared with one type word; blank = they may
UvPlainType            Procedure(STRING pTypeU),LONG,virtual                             ! 1 = declaring this type runs nothing: built-in data, a structure, a StringTheory
! --- HoistCommonBranchCode: move common trailing code out of an IF/ELSE/END (END-hoist) ---
HoistArmEmpty          Procedure(LONG pFromTok, LONG pToTok),LONG,virtual                ! 1 = not one statement between the two tokens - an arm with nothing left in it
CondIsPureRead         Procedure(LONG pIfTok),LONG,virtual                               ! the IF test is ONE token that PROVABLY names data - never a call, never an unresolved name
HoistDeadIf            Procedure(LONG pIfTok, LONG pEndTok),LONG,virtual                 ! 0 nothing to do, 1 commented the dead IF out, 2 arms empty but the
                                                                                         !   test is not provably a read - the caller reports that and leaves it
HoistDropElse          Procedure(LONG pIfTok, LONG pEndTok),LONG,virtual                 ! 1 = the ELSE this run emptied, alone on its line and with no comment near it, is gone
HoistOnePass           Procedure(StringTheory pLog),LONG,virtual                         ! find the first clean IF/ELSE/END and END-hoist (then START-hoist) one common statement
HoistFindElse          Procedure(LONG pIfTok, LONG pEndTok),LONG,virtual                 ! single depth-1 ELSE token, or 0 if not a clean two-branch IF (ELSIF/OF/no-else/multi)
TryEndHoist            Procedure(LONG pIfTok, LONG pElseTok, LONG pEndTok, StringTheory pLog),LONG,virtual ! perform the END-hoist if both trailing statements are identical single lines; 1=done
TryStartHoist          Procedure(LONG pIfTok, LONG pElseTok, LONG pEndTok, StringTheory pLog),LONG,virtual ! perform the gated START-hoist if both leading statements are identical + independent of C; 1=done
StartMove              Procedure(LONG pSrc, LONG pDst, LONG pNum),virtual                ! backward block relocation (pDst<pSrc), order-preserving, via per-token MoveTok
MoveLinesAbove         Procedure(LONG pSrc, LONG pDst, LONG pNum),virtual                ! StartMove of whole lines in front of the line at pDst; a folded OMIT block stays above them
FirstEolAfter          Procedure(LONG pTok),LONG,virtual                                 ! first <10> token after pTok (0 if none)
LeavesLoopAfter        Procedure(LONG pTok, LONG pEndT, BYTE pBrk=0),BYTE,virtual        ! 1 = the statement at pTok cannot run twice: a BREAK or RETURN follows it before its LOOP's END pEndT
FirstEolOrEnd          Procedure(LONG pTok),LONG,virtual                                 ! the same, or one past the last token
SpanHasParen           Procedure(LONG pS, LONG pE),LONG,virtual                          ! a '(' anywhere in the span (call/grouping)
OpLevel                Procedure(LONG pTok),LONG,virtual                                 ! how tightly an operator binds: 4 '^' .. 8 a comparison, 9 NOT, 10 AND, 11 OR/XOR; 0 = not one
SpanTopLevel           Procedure(LONG pS, LONG pE),LONG,virtual                          ! the loosest operator outside every bracket, as OpLevel numbers it; 0 = one term
SpanTopWord            Procedure(LONG pS, LONG pE, STRING pWordsU),LONG,virtual          ! the first token outside every bracket that is one of pWordsU (' OR XOR '); 0 = none
CondNamesAreData       Procedure(LONG pCS, LONG pCE),LONG,virtual                        ! every NAME in the span provably reads DATA - a parenless call carries no '(' to find
NameRoot               Procedure(STRING pName),STRING,virtual                            ! the name before any '.' or ':' - what the STORAGE is
DeclRoot               Procedure(STRING pName, LONG pTok),STRING,virtual                 ! the label a name used at pTok is declared under
SpanHasName            Procedure(STRING pNameU, LONG pS, LONG pE),LONG,virtual           ! a label token caselessly = pNameU in the span
StmtIsPlainAssign      Procedure(LONG pFirst, LONG pCEnd),LONG,virtual                   ! `label = ...` with no call -> only effect is writing the lhs
IsFirstOnLine          Procedure(LONG pTok),LONG,virtual                                 ! token's firstOnLine flag (0 on error)
BeginsStmt             Procedure(LONG pTok),LONG,virtual                                 ! pTok begins a statement: after a line end, ';', THEN, ELSE or a column-1 label
StoreHead              Procedure(LONG pTok),LONG,virtual                                 ! `=` after the name at pTok stores: it begins its statement, follows a column-1 '?', or counts a LOOP. 2 = on a debug-only line
DebugLine              Procedure(LONG pTok),LONG,virtual                                 ! the physical line pTok is on begins with the DEBUG mark, a '?' alone - it runs in debug builds only
DebugShapes            Procedure(LONG pFrom, LONG pTo),LONG,virtual                      ! the mark of the first debug line in the range that opens, closes, splits or leaves a block; 0 = none
DebugShaped            Procedure(LONG pScopeId),LONG,virtual                             ! the procedure of this scope, its routines with it, holds such a line: asked once for each scope row, kept in the row
DebugShapedAt          Procedure(LONG pTok),LONG,virtual                                 ! the same for the procedure the token is in
DebugTell              Procedure(StringTheory pLog),virtual                              ! the report row for each procedure found so, once a file
FlowCheck              Procedure(STRING pName),LONG,virtual                              ! does the check of this name follow the order statements run in? 0 = it reads one statement or one declaration
IsEolTok               Procedure(LONG pTok),LONG,virtual                                 ! token is the physical newline (<10>)
UrLastLineTok          Procedure(LONG pStart, LONG pEnd),LONG,virtual                    ! --generated: the last token of a routine's own lines - the comment and blank lines under it left out
FillRow                Procedure(LONG pFrom, VitRowQType pQ, <*BYTE pCont>),LONG,PROC,virtual ! the tokens of pFrom's physical row into pQ; returns the token after the row
RowHasTail             Procedure(LONG pFrom, STRING pWordU, <STRING pWord2U>),LONG,virtual ! 1 = a token of pFrom's physical row ends in the word: the row may hold that method call
LineStartOf            Procedure(LONG pEolTok),LONG,virtual                              ! first-on-line token of the line ending at pEolTok (0 if blank/error)
LineHasLevelMark       Procedure(LONG pFirst, LONG pEol),LONG,virtual                    ! any +/-/'/' level mark in the line -> not a simple statement
LineEndsCondBlock      Procedure(LONG pFirst, LONG pEol),BYTE,virtual                    ! 1 = the line from pFirst to pEol is the last line of a COMPILE or OMIT block: re-lining it would put part of it outside
LineHoldsEndMark       Procedure(LONG pFirst, LONG pEol),BYTE,virtual                    ! LineEndsCondBlock: the line's text holds the end marker of a block open at pFirst
LineHasComment         Procedure(LONG pFirst, LONG pEol),LONG,virtual                    ! a '!' in any of the line's trivia (leading/interior/trailing)
LineCommentText        Procedure(LONG pFirst, LONG pEol, StringTheory pOut),virtual      ! the line's comment TEXT, normalised - identical comments must not block a hoist
IndentOf               Procedure(LONG pTok, StringTheory pOut),virtual                   ! the trivia after the last line feed of pTok's strBefore - its indent, never a folded OMIT block
HasAbsorbedBlock       Procedure(LONG pTok),LONG,virtual                                 ! pTok's strBefore holds a line feed - an OMIT block folded in front of it
AbsorbedBlockOf        Procedure(LONG pTok, StringTheory pOut),virtual                   ! pTok's strBefore up to its last line feed - a folded OMIT block, or nothing
InsertLinesAbove       Procedure(LONG pTok, StringTheory pTxt),virtual                   ! whole lines in front of the line at pTok; a folded OMIT block stays above them
LineBlocks             Procedure(LONG pFirst, LONG pLast, StringTheory pOut),virtual     ! every OMIT block folded in front of a line from pFirst to pLast, in order
SpanTokEqual           Procedure(LONG pAF, LONG pAE, LONG pBF, LONG pBE),LONG,virtual    ! caseless token-for-token span equality
! --- IfChainToCase (ungrouped, on by default): `if E = a or E = b ... elsif E = c` -> `case E / of a orof b / of c` ---
IfCasePureList         Procedure(StringTheory pOut),virtual                              ! the space-delimited UPPER list of calls allowed inside that repeated expression (rule files add more with PURE(a b))
PureMethod             Procedure(STRING pNameU, StringTheory pPure),BYTE,virtual         ! 1 = a name on that pure list is a reader AFTER an object's '.': a StringTheory method that leaves the object as it was
PureMethodAt           Procedure(LONG pParen, StringTheory pPure),BYTE,virtual           ! 1 = the call whose '(' is at pParen is a method PureMethod takes, on a receiver that is a StringTheory
PureOwnList            Procedure(StringTheory pPure, StringTheory pOut),virtual          ! the names on that pure list this file gives a PROCEDURE of its own - a body here or a MAP prototype
RtOwnHidden            Procedure(),BYTE,virtual                                          ! 1 = an include the run lost or did not read may prototype the program's own Val, Size or Chr
PureProc               Procedure(STRING pNameU, StringTheory pPure, StringTheory pOwn),BYTE,virtual ! 1 = a call of that name with no object in front is the runtime's own reader on the list, and no procedure of the file's
! --- KnownRanges (S3, runs by default): retire a guard / a choose() that provably cannot go the other way, and collapse a computed sub() length into a slice() ---
DgShapeAt              Procedure(LONG pIx, *STRING pRecvU, *LONG pEnd, *LONG pKeep),LONG,virtual !   the emitted choose() shape, on one receiver - pKeep is the one token that survives
DgProvenNonEmpty       Procedure(STRING pRecvU, LONG pIx, STRING pWant),LONG,virtual     !   ONE backward walk: dg:wantGuard / dg:wantTrim, both unproved by the same mutation list
DgMemberAt             Procedure(LONG pIx, STRING pRecvU),STRING,virtual                 !   '.NAME' when this token uses our receiver - merged (c._DataEnd) or split (c . Free)
DgGuardAt              Procedure(LONG pIx, STRING pRecvU),LONG,virtual                   !   the whole one-line `if R._DataEnd < 1 then return`
DlShapeAt              Procedure(LONG pIx, *STRING pRecvU, *LONG pEnd),LONG,virtual      !   left( R.valuePtr[1 : ... / left( R.sub(1, ...
DgRecvAt               Procedure(LONG pIx, *STRING pRecvU, *STRING pMemU, *LONG pNext),LONG,virtual ! read a member reference and NAME its receiver, either spelling
DgOpenAfter            Procedure(LONG pIx),LONG,virtual                                  !   where the call bracket is, whichever spelling the member has
DgArgCountAt           Procedure(LONG pOpenIx),LONG,virtual                              !   arguments at depth 1; 99 = not a call bracket at all
DgSetLeftProves        Procedure(LONG pOpenIx),LONG,virtual                              !   does this setLeft() strip leading SPACES? Its What argument may be a sum
DgLastDot              Procedure(STRING pTok),LONG,virtual                               !   the LAST dot - the receiver of self.buf._DataEnd is self.buf, not self
DgIsMemberDot          Procedure(LONG pIx),LONG,virtual                                  !   a '.' that JOINS, not the '.' that closes a block
KnownRangePureList     Procedure(StringTheory pOut),virtual                              ! the space-delimited UPPER list of calls that can move neither a tracked value nor a bound (rule files add more with PURE(a b))
! --- TrailingSpaces (spaceless mode, runs by default): make "no trailing spaces" TRUE, then simplify the uses that ask about them ---
TsMethodKind           Procedure(STRING pMethodU),LONG,virtual                           ! the ts:* kind a StringTheory method name COULD be, on its NAME alone; ts:bad for everything not on the
                                                                                         !   list. The caller still has to validate the arguments - this is the one place the whitelist lives
! --- Procedure summaries: what a proc/method body IN THIS FILE provably RETURNS ---
BuildSummaries         Procedure(),virtual                                               ! rebuild self.sums for the CURRENT token stream (called at the entry of every consumer)
SummaryOf              Procedure(STRING pOwnerU, STRING pNameU),BYTE,virtual             ! the sm:* fact for one body; sm:none when there is no row (another file, a refusal, or an ambiguous overload)
TicksSince             Procedure(LONG pT0),LONG,virtual                                  ! clock() ticks (1/100 s) since pT0, across midnight - the --timing counters
NoteTime               Procedure(TimeRowQType pQ, STRING pName, LONG pTicks, LONG pChg),virtual ! --timing: add one call's ticks and changes to pName's row of pQ
RuleTag                Procedure(),STRING,virtual                                        ! --timing: 'rule' and the current rule's id, plus its NAME(...) when it has one
Secs                   Procedure(LONG pTicks),STRING,virtual                             ! --timing: ticks as seconds, two decimals, no padding
TimeBreakdown          Procedure(STRING pFn, StringTheory pLog),virtual                  ! --timing: the per-built-in and slowest-rule lines after the summary line
SummaryOfCallAt        Procedure(LONG pFirst, LONG pLast, STRING pSelfClassU, *STRING pNameOut),BYTE,virtual ! the sm:* fact of the call occupying EXACTLY [pFirst..pLast]; pNameOut = the callee's source-case name, for the log
ArgReadsOnly           Procedure(LONG pArgTok, STRING pSelfClassU),BYTE,virtual          ! 1 = the bare argument at pArgTok goes to a body of this file whose summary says it only READS that parameter; 2 = and reads its marks
StCopyRecv             Procedure(LONG pRecvTok, LONG pArgTok),BYTE,virtual               ! 1 = the receiver at pRecvTok is a plain StringTheory local, whose setValue or append only copies the argument
ArgFact                Procedure(LONG pArgTok, STRING pSelfClassU),STRING,virtual        ! what the call around the bare argument at pArgTok does with it: R reads, W writes, . may keep it, P pure call, F copies it and its flags, blank no answer
ArgFactPure            Procedure(STRING pNameU),BYTE,virtual                             ! 1 = that plain call is one of the runtime's readers on the pure list - ArgFact's answer P; it builds the two lists, so ArgFact need not
ArgMayKeep             Procedure(LONG pArgTok, STRING pSelfClassU),LONG,virtual          ! 1 = the call around the argument at pArgTok may keep its address: a second name for it that outlives the call
HeaderParmTok          Procedure(LONG pNameTok, LONG pLast, LONG pSlot, *LONG pOpen),LONG,virtual ! the name of the parameter in slot pSlot of the header at pNameTok, 0 = none; pOpen = the header's '('
ParamErrRead           Procedure(LONG pArgTok),LONG,virtual                              ! 1 = the call around the bare argument at pArgTok may read that object's lastError or winErrorCode
ArgMayWrite            Procedure(LONG pS, LONG pE, STRING pRd, *BYTE pSm),BYTE,virtual   ! 1 = a call around the whole argument pS..pE - a buffer, a slice of it, its _DataEnd - may write through it
ReadOnlyCallAt         Procedure(LONG pParen),BYTE,virtual                               ! 1 = the call whose '(' is at pParen only reads what it is handed: MESSAGE and the like, or a StringTheory method on a short list
LinesOptAt             Procedure(LONG pAt),BYTE,virtual                                  ! the setValue, append or prepend at pAt (its '(', name or receiver): 1 = it is given st:lines, 2 = an option not read here may hold it
BareArgLines           Procedure(LONG pTok),BYTE,virtual                                 ! an object named whole at pTok, an argument: 0 = the call is a setValue, append or prepend that copies no lines, else LinesOptAt's answer; 2 = any other call, or none
CallWordAt             Procedure(LONG pTok),LONG,virtual                                 ! the word at pTok, in front of a '(', names a call: a name, or a structure word after a member dot
BareNameIsCall         Procedure(LONG pTok),LONG,virtual                                 ! the name at pTok may be a call with no brackets - it is not placed as data, an equate or a member
TailIsData             Procedure(LONG pTok),LONG,virtual                                 ! BareNameIsCall: the name after a member dot reads a field - its receiver resolves hop by hop
ColonNameIsProc        Procedure(STRING pNameU),LONG,virtual                             ! BareNameIsCall: a name holding a colon may be a procedure - a MAP here or in the program module, or a PROCEDURE of this file
ColonUnplaced          Procedure(STRING pNameU, LONG pTok),LONG,virtual                  ! BareNameIsCall: a MAP the run did not read may prototype the name, and no table places it as data
NameIsProcParam        Procedure(STRING pNameU, LONG pTok),LONG,virtual                  ! BareNameIsCall: the name is a parameter of a procedure type - a procedure handed in
ProgMapOk              Procedure(),LONG,virtual                                          ! a MEMBER module whose program module's MAP can be asked; read with nothing written to the report
ProgMapProto           Procedure(STRING pNameU),LONG,virtual                             ! the prototypes the program module's MAP gives the name; 0 when there is none to ask
ProgIncRead            Procedure(),virtual                                               ! the program module read once with its includes written in: progInc, progIncSy
ProgOverMay            Procedure(STRING pNameU),LONG,virtual                             ! 1 = a plain call may bind a prototype of the program module's MAP and not the body of that name here
ProgSameProto          Procedure(STRING pNameU),LONG,virtual                             ! 1 = the one prototype here and the one in the program module's MAP have the same parameter types
ProgRuntimeNames       Procedure(),LONG,virtual                                          ! the program module's MAP prototypes a name that is also a runtime function
RuleOwnVal             Procedure(),LONG,virtual                                          ! 1 = the rule in hand calls val( or chr( and the program has a procedure of its own of that name: not run
OwnProcNamed           Procedure(STRING pNameU),LONG,virtual                             ! a call by this name may run a procedure of the program's own: a body or a MAP prototype here, or the program module's MAP
BareCallAt             Procedure(LONG pTok),LONG,virtual                                 ! BareNameIsCall, but a StringTheory's own _DataEnd or valuePtr is data even when its fields are not known
BareCallFar            Procedure(LONG pTok),LONG,virtual                                 ! BareCallAt, but a plain name declared as data in an INCLUDEd file or in the program module is data: for the hints
MayRunOwn              Procedure(LONG pTok),LONG,virtual                                 ! the name there may run code of the program's own: a method, a call with no brackets, or name( that is not the runtime's
StatWhy                Procedure(LONG pD, LONG pS, LONG pE, STRING pTxt, BYTE pOne=0),STRING,virtual ! why a STATIC or THREAD scratch may not be renamed onto its source: a call between its load and last use may come back in
SmMethodKind           Procedure(STRING pMethodU),BYTE,virtual                           ! the sk:* a StringTheory method name COULD be, on its NAME alone - the one place that whitelist lives
SpaceKeepUse           Procedure(LONG pTok),LONG,virtual                                 ! 1 = the use of the receiver AT pTok cannot put a space INTO the buffer
SpaceMakeUse           Procedure(LONG pTok),LONG,virtual                                 ! 1 = the use of the receiver AT pTok is recv.removeByte(32) - it MAKES the buffer spaceless
! --- KeywordCase (OPT-IN, cosmetic): normalise reserved-word case ---
RecaseWord             Procedure(STRING pText, STRING pStyleU),STRING,virtual            ! one word recased to the style (upper/title/lower)
CaseStyleWord          Procedure(STRING pWordU),STRING,virtual                           ! the one word for a keyword-case style: CAPITALISE, CAPITALIZE, CAMEL and PASCAL are TITLE; anything else is itself
IsScalarType           Procedure(STRING pUpperName),LONG,virtual                         ! 1 = a Clarion scalar data type that can never be a label (safe to recase)
IsRuntimeBuiltin       Procedure(STRING pUpperName),LONG,virtual                         ! 1 = a Clarion runtime builtin function (parser.IsRuntimeBuiltinName set); recase only in call position
IsClarionAttribute     Procedure(STRING pUpperName),LONG,virtual                         ! 1 = a decl/prototype attribute safe to recase after a ',' (dual-use TYPE/NAME/C/RAW excluded)
IsUserProc             Procedure(STRING pNameU),LONG,virtual                             ! 1 = pNameU is a user-declared proc/method here (so a builtin-named call that is really the user's proc is left alone)
LineIndent             Procedure(LONG pLineStart, StringTheory pOut),virtual             ! SplitStatements' indent: the trailing spaces and tabs of the line's first token's strBefore
SemiTriviaBad          Procedure(LONG pSemi, StringTheory pTriv),BYTE,virtual            ! SplitStatements: 1 = beside the ';' is a line break that is not a '|' continuation
SemiToBreak            Procedure(LONG pSemi, StringTheory pIndent, StringTheory pTriv),BYTE,PROC,virtual ! SplitStatements: the ';' becomes the line break, the next statement takes pIndent; 1 = words kept
ContOpBarTok           Procedure(LONG pTok),LONG,virtual                                 ! where a REAL continuation bar sits in that token s leading trivia, or 0
ContOpIsOp             Procedure(LONG pTok),LONG,virtual                                 ! AND, OR or & at bracket depth 0 - the same three padPrev knows
ContOpDepth            Procedure(LONG pTok),LONG,virtual                                 ! how many brackets are open in front of it on its own logical line
ContOpMove             Procedure(LONG pFrom, LONG pTo, StringTheory pLog),LONG,virtual   ! hand the bar-carrying trivia across the operator
ContOpStmtIndent       Procedure(LONG pTok, StringTheory pOut),virtual                   ! the indent of the PHYSICAL LINE pTok sits on - what flush lines an operator up with
ContOpFlushOnly        Procedure(LONG pTok),LONG,virtual                                 ! an operator ALREADY at the front still owes flush its column - re-indent, move nothing
! --- AutoCheck: ,AUTO safety analysis (definite-assignment). The design doc AutoCheck-spec.md is not shipped; see BuiltinAutoCheck ---
AutoEligible           Procedure(LONG pSymRow, LONG pPersistOk=0),LONG,virtual           ! 1 = a simple scalar local worth analysing (not param/ref/like/over/dim/routine-touched); pPersistOk
UnseenRead             Procedure(STRING pNameU),LONG,virtual                             ! 1 = named in another declaration, 2 = an INCLUDE, 3 = its storage escapes: read where the code scans cannot see
                                                                                         !   keeps PERSISTENT locals (STATIC and THREAD) in - it says which question the caller is asking,
                                                                                         !   "can this live on the stack" (no) or "does anything read it" (yes, storage is irrelevant)
AutoSetFirst           Procedure(LONG pTok, STRING pNameU, BYTE pStr),BYTE,virtual       ! 1 = a call in the statement sets the local pNameU by address before the read of it at pTok
AutoVerdict            Procedure(LONG pSymRow),LONG,virtual                              ! ac:safe / ac:unsafe / ac:unknown by definite-assignment over the scope CODE
NameRefdInRange        Procedure(STRING pNameU, LONG pStart, LONG pEnd),LONG,virtual     ! bare-label token = pNameU anywhere in [pStart,pEnd] (member/qualified excluded)
CodeTokOfScope         Procedure(LONG pStart, LONG pEnd),LONG,virtual                    ! token pos of the first col-1 'CODE' in the scope, else 0

ScopeIsConditional     Procedure(LONG pFromTok, LONG pToTok),LONG,virtual                ! OMIT/COMPILE in the range - the code there may not be part of THIS build at all
InCondBlock            Procedure(LONG pTok),LONG,virtual                                 ! pTok lies in a COMPILE or conditional OMIT block some build leaves out
CondBlockAt            Procedure(LONG pTok, LONG pFrom=0),LONG,virtual                   ! the COMPILE or OMIT token of the innermost such block open at pTok, 0 = none
CondBlockWalk          Procedure(LONG pTok, LONG pFrom),LONG,virtual                     ! CondBlockAt's walk, when the file holds a COMPILE or OMIT block
CondLeavesOut          Procedure(LONG pTok, LONG pRef),LONG,virtual                      ! some build leaves pTok out and keeps pRef: pTok is in a COMPILE or OMIT block pRef is not in
DeclIsSure             Procedure(LONG pSymRow, LONG pRef),LONG,virtual                   ! 1 = that row is the one declaration pRef reads in every build: declared once, in no block pRef is not in
MemberAt               Procedure(STRING pNameU, STRING pList, LONG pFirst, LONG pLast, BYTE pWhole=0),LONG,virtual ! the first mention of the object with a member on pList, or handed whole (pWhole), or 0
CallGivesObject        Procedure(LONG pTok),BYTE,virtual                                 ! 1 = the argument at pTok is one call that may give back an object by reference
MarkSetterAt           Procedure(STRING pNameU, LONG pFirst, LONG pLast, *BYTE pEnc),LONG,virtual ! the first mention that can set the object's base64 flag or encoding, or 0
NameShared             Procedure(LONG pTok, STRING pNameU),LONG,virtual                  ! the storage has a second name: OVER, a &= on it, a field, a by-address parameter
StoreUnseen            Procedure(LONG pTok, BYTE pMode),BYTE,virtual                     ! the store at pTok may write what a test reads under another name
ParamByAddr            Procedure(LONG pEnd),LONG,virtual                                 ! the header parameter that ends at pEnd is passed by address
AddrParamsOf           Procedure(LONG pScope, LONG pSkip),LONG,virtual                   ! how many of the scope's parameters pass by address, pSkip's left out
MgRhsShared            Procedure(LONG pS, LONG pE),LONG,virtual                          ! MergeGuardChain: a right-hand side reads storage with a second name
PreOf                  Procedure(STRING pNameU, LONG pTok),STRING,virtual                ! the label of the structure a prefixed name's PRE belongs to, or blank
LevelSpanBalanced      Procedure(LONG pS, LONG pE),LONG,virtual                          ! 0 = opens outlive the span - refuse the walk
SpanTriviaHasComment   Procedure(LONG pFromTok, LONG pToTok),LONG,virtual                ! a comment - a '!', or words after a '|' - in any of those tokens' leading trivia
MgSpanText             Procedure(LONG pS, LONG pE, StringTheory pOut),virtual            ! tokens joined, one space each
MgOneCharTest          Procedure(LONG pS, LONG pE, StringTheory pRecv),LONG,virtual      ! r.containsByte(n) -> n
MgAllDigits            Procedure(STRING pTxt),LONG,virtual                               ! every character is 0-9
MgSpanRaw              Procedure(LONG pS, LONG pE, StringTheory pOut),virtual            ! tokens AS WRITTEN
MgCondIsPure           Procedure(LONG pS, LONG pE, StringTheory pPure, StringTheory pAdd, StringTheory pOwn),LONG,virtual ! every call in the span only READS, so the test may be short-circuited
MgBareCall             Procedure(LONG pS, LONG pE, BYTE pStore),LONG,virtual             ! a name in the span may be a call with no brackets; pStore = 1 asks the right-hand sides only
MgCollapseRuns         Procedure(),LONG,virtual                                          ! one condition testing the same receiver for several characters -> one containsA
MgPlainRecv            Procedure(LONG pS, LONG pE),LONG,virtual                          ! the span is a bare name chain a, a.b, a.b.c - and NOTHING else. An
                                                                                         !   operator, a '~' or a call in there means the receiver is not a receiver
MgSameStmt             Procedure(StringTheory pA, StringTheory pB),LONG,virtual          ! same statement? case-blind for code, AS WRITTEN once a literal is in it
MgQualClash            Procedure(StringTheory pLhs, StringTheory pRhs),LONG,virtual      ! a qualified name in play against a non-constant: two spellings, one storage
MgOneStore             Procedure(StringTheory pOne, StringTheory pLhs, StringTheory pRhs),LONG,virtual ! ONE store; the target and the source come back so the caller can cross-check parts
MgStmtRepeatable       Procedure(StringTheory pStmt),LONG,virtual                        ! running this statement ONCE is the same as running it N times. A merge does
                                                                                         !   exactly that, so a chain whose body is not repeatable must not merge
MgAlphaFix             Procedure(StringTheory pAlpha),LONG,virtual                       ! fit the alphabet for containsA, which CLIPS it:
                                                                                         !   0 = unusable, all spaces
MgLitAlphabet          Procedure(StringTheory pAlpha, StringTheory pOut),virtual         ! the alphabet as a Clarion literal body, in the CANONICAL spelling
MgLitByte              Procedure(LONG pB, StringTheory pOut),virtual                     ! one byte, escaped for a Clarion literal
MgCmtText              Procedure(LONG pEolTok, StringTheory pOut),virtual                ! the trailing comment on this line, WHOLE - read at flush time, so no fixed field can cut an author's words down to fit it
DropLinesKeepCmts      Procedure(LONG pFirst, LONG pLastEol, LONG pCarryS=0, LONG pCarryE=0),LONG,PROC,virtual ! drop these lines; each comment comes back as a line at the first line's indent, and a folded OMIT block stays; returns how many
EolHasCmt              Procedure(LONG pEol),BYTE,virtual                                 ! 1 = this EOL carries a trailing comment (the peek a log line takes before the drop)
TriviaCmtRows          Procedure(LONG pTok, StringTheory pOut),LONG,virtual              ! the comments riding this token's leading trivia - a '!', or words after a '|' - a row each
CmtRowsJoin            Procedure(StringTheory pRows, StringTheory pAcc),virtual          ! those rows joined onto pAcc as ONE comment
CmtToLineEnd           Procedure(LONG pEol, StringTheory pCmt),virtual                   ! a carried comment goes in front of this line's own, as one comment
TxaMarkOff             Procedure(StringTheory pS),BYTE,PROC,virtual                      ! on a .txa, the shift marker comes off the end of this text; 1 = it was there
TxaShiftOf             Procedure(LONG pTok),BYTE,virtual                                 ! on a .txa, 1 = the line pTok is on began in column 1, so it ends with the shift marker
TxaMarkLines           Procedure(StringTheory pTxt, BYTE pShf),virtual                   ! on a .txa, each line of pTxt loses its shift marker and, when pShf, ends with one
                                                                                         !
HoistAliasRisk         Procedure(LONG pTokPos, STRING pNameU),LONG,virtual               ! could the hoist's lhs be read through an OVER alias? refuses when it cannot tell
HoistDbgMarker         Procedure(LONG pTok),LONG,virtual                                 ! the line starts with a column-1 '?' - the DEBUG marker, which moving would unmake
HoistDbgPad            Procedure(StringTheory pIndent),STRING,virtual                    ! the indent for such a line, less the column the marker itself occupies
HoistIncOk             Procedure(LONG pTok, LONG pEol),BYTE,virtual                      ! the INCLUDE line at pTok brings in whole statements, read through the preprocessor
HoistTargetsClear      Procedure(LONG pFirst, LONG pCEnd, LONG pCS, LONG pCE),LONG,virtual ! every statement on the hoisted LINE clears the condition, not just the first
FieldMayRef            Procedure(STRING pNameU, LONG pTok),LONG,virtual                  ! a member in the name is a reference or an ANY: 1, 2 = cannot tell
HasSiblingOver         Procedure(LONG pSymRow, STRING pNameU),LONG,virtual               ! another decl in this scope is OVER this one - the fifth spelling of one storage
DeclHasAttr            Procedure(LONG pDeclTok, STRING pAttrU),LONG,virtual              ! decl line carries the attribute keyword (AUTO/OVER/DIM/...), as a real token
DeclHasInitValue       Procedure(LONG pDeclTok),LONG,virtual                             ! the declaration's initial value: 1 = a number's, which can go; 2 = a string literal, which sets the length too; 0 = none
EquateIsText           Procedure(LONG pTok, LONG pDepth=0),LONG,virtual                  ! 1 = the name is an EQUATE of a text, 2 = this file does not declare it
DropInitValue          Procedure(LONG pDeclTok, StringTheory pWas),LONG,proc,virtual     ! take a number's initial value out of the declaration; pWas = the type as it was written
DeclLineMentions       Procedure(LONG pDeclTok, STRING pNameU),LONG,virtual              ! does the decl LINE mention pNameU (e.g. OVER(V))?
AutoScopePrep          Procedure(LONG pScopeId),virtual                                  ! fill the ac* cache for a scope (no-op when already cached)
StreamVer              Procedure(),LONG,virtual                                          ! the version of the token stream - every change of it is counted
RenameTexts            Procedure(StringTheory pLog),virtual                              ! --rename=: the texts that hold the old name, one report row each
RecvForeignUse         Procedure(LONG pRecvTok),LONG,virtual                             ! some use of this object is NOT a StringTheory method
StRuns                 Procedure(STRING pNameU),BYTE,virtual                             ! 1 = st.Name() runs StringTheory's own code: a method or a property, and no procedure the file can see may be meant
StMethod               Procedure(STRING pNameU),BYTE,virtual                             ! 1 = StringTheory has a method or a property of this name
StInherits             Procedure(STRING pNameU, STRING pTypeU),BYTE,virtual              ! 1 = an object of that class has StringTheory's method or property of this name: it is a StringTheory, or derived from it
ProcOnObj              Procedure(STRING pNameU, STRING pTypeU),LONG,virtual              ! obj.Name(x), obj of that class, is Name(obj, x): the token of its one prototype in a MAP here; 0 = it is a method, or it cannot be told
ProcMayKeep            Procedure(STRING pNameU, STRING pTypeU, LONG pPos),BYTE,virtual   ! obj.Name(x), x in slot pPos: 1 = a procedure of the name may keep the address of x, 2 = it is called and does not, 0 = none takes such an object
ProcTakes              Procedure(STRING pNameU, STRING pTypeU),BYTE,virtual              ! 1 = a procedure the file can see of this name takes such an object first: obj.Name(x) may call it
RecvNameForeign        Procedure(STRING pNameU, LONG pTok),LONG,virtual                  ! the same, asked by the object's name at this token
ProtoUnseen            Procedure(),BYTE,virtual                                          ! 1 = a file this run did not read may prototype a procedure this file calls
RecvDeclAt             Procedure(STRING pNameU, LONG pTok, *LONG pRow),LONG,virtual      ! vs:vis* - what a plain name binds to at this token; pRow = its row
RecvIsOtherClass       Procedure(LONG pRecvTok),LONG,virtual                             ! this receiver PROVABLY names something that is not a StringTheory
DgMemberIsTarget       Procedure(LONG pTok),LONG,virtual                                 ! this member is the TARGET of an assignment, not a read
DgStmtIsBareName       Procedure(LONG pTok),LONG,virtual                                 ! the statement is a bare name
                                                                                         !   - a call with no brackets
DgRecvIsLocal          Procedure(STRING pRecvU, LONG pAtTok, BYTE pStat=0),LONG,virtual  ! the receiver is a LOCAL, so a parenless PROCEDURE call cannot reach it; pStat = 1: a STATIC or THREAD one counts
DeclIsString1          Procedure(LONG pDeclTok),LONG,virtual                             ! this declaration is a STRING(1) - so a DIM'd element is still one char
NameSliceOk            Procedure(STRING pNameU, LONG pAtTok),LONG,virtual                ! a single-index pick of this name is PROVABLY one char - don't know refuses
DeclAttrBits           Procedure(LONG pDeclTok),LONG,virtual                             ! one decl-line walk -> ab:* bitmask
CommentLineStart       Procedure(LONG pTok, STRING pHeader),virtual                      ! insert pHeader at the PHYSICAL line start (after the last LF in strBefore)
AutoOutArgWrite        Procedure(LONG pTok, STRING pPrevU),LONG,virtual                  ! 9b: 1 = a builtin writes V via an output arg here (CLEAR(V..)/GETPOSITION(feq,V..))
ProtoParamIsRef        Procedure(LONG pProtoTok, LONG pPos, VitTokenize pTk),LONG,virtual ! 1 = parameter pPos of that prototype is declared BY REFERENCE
AutoArgIsRefParam      Procedure(LONG pTok, BYTE pUnknown=0),LONG,virtual                ! 1 = the name at pTok is an argument in a BY-REFERENCE slot
AutoArgFirst           Procedure(LONG pTok, LONG pRef, BYTE pStr=0),STRING,virtual       ! R / W / N / U: what the callee does first with the argument at pTok - reads it, writes it on every path, neither, not known
AutoParamFirst         Procedure(STRING pOwnU, STRING pDeclU, STRING pNameU, LONG pSlot),STRING,virtual ! the same for slot pSlot of one body; ? = no body here answers
RuntimeSlotByValue     Procedure(STRING pU, LONG pOpen, LONG pSlot),LONG,virtual         ! 1 = the Clarion runtime's prototypes of pU take that slot of the call at pOpen by value
AutoAddrTaken          Procedure(LONG pTok, STRING pPrevU),LONG,virtual                  ! 1 = V's ADDRESS is taken here, so the storage escapes and nothing is known
AutoSizeOnly           Procedure(LONG pTok, BYTE pStr=0),LONG,virtual                    ! 1 = V is the whole argument of SIZE(), OMITTED() or, a STRING (pStr), LEN(): none reads a byte of it
AutoTokIsWrite         Procedure(LONG pTok),LONG,virtual                                 ! 1 = the name token at pTok is an assignment TARGET. Used for the ZERO GUARD, where the question is asked about a name other than the one being walked
DeclLastTok            Procedure(LONG pDeclTok),LONG,virtual                             ! last token of the declaration statement (same line, before any trailing comment/EOL)
AddAutoAttr            Procedure(LONG pDeclTok),LONG,virtual                             ! append ',AUTO' to the decl; 1 = edited
RemoveAutoAttr         Procedure(LONG pDeclTok, StringTheory pNote),LONG,virtual         ! strip ',AUTO', append NOTE comment; 1 = edited
LineOfTok              Procedure(LONG pTok),LONG,virtual                                 ! token queue lineNo
WidthPolicy            Procedure(StringTheory pSrc),virtual                              ! width limit from the source's own prevailing width. ONE copy, called by BOTH entry points.
LogLineOf              Procedure(LONG pTok),LONG,virtual                                 ! LOG-facing line of a token: SOURCE coordinates in preview (tk.MapLine), stream line in batch. pLog use ONLY - never logic
LogNote                Procedure(StringTheory pLog, STRING pRow),virtual                 ! write a report row that is a note, spelt whole by the caller
LogSkip                Procedure(StringTheory pLog, STRING pRow),virtual                 ! write a report row for a change looked at and not made, spelt whole by the caller
LogChg                 Procedure(StringTheory pLog, LONG pLine, STRING pRow),virtual     ! write a report row for a change made on line pLine, spelt whole by the caller
GetSingleCharVal       Procedure(STRING pStr),LONG,virtual                               ! 0-255 or -1: 'x', '<13>', '''', doubled pairs, bare single digit
IsSingleChar           Procedure(STRING pStr),LONG,virtual                               ! GetSingleCharVal <> -1
CharName               Procedure(STRING pStr),STRING,virtual                             ! vtxaDiff DescribeChar: <tab>/<carriage return>/... else the literal itself
LitTruncate            Procedure(StringTheory pInOut, LONG pWant),virtual                ! truncate a RAW quoted literal to pWant logical chars (escape-aware)
LitBytes               Procedure(STRING pLit, StringTheory pOut),LONG,virtual            ! the bytes a RAW quoted literal stands for, escapes read, into pOut; 0 = not well formed
SpanHasNL              Procedure(LONG pS, LONG pE),LONG,virtual                          ! any strBefore in span carries a line break (comment/continuation)
RejoinReparse          Procedure(),virtual                                               ! join -> reparse -> rebuild symbols
TxaMapLines            Procedure(StringTheory pSrc),virtual                              ! the line of the .txa that each line of its wrapped text is, in txaMap
TxaPreProcess          Procedure(StringTheory pSrc),virtual                              ! .txa -> something the tokenizer can read
TxaPreOne              Procedure(StringTheory pSt),virtual                               !   one application within it
TxaPostProcess         Procedure(StringTheory pOut),virtual                              ! ... and exactly back again
TxaAnalysisRefused     Procedure(STRING pBuiltin),LONG,virtual                           ! 1 = this analysis is RESTRICTED on a .txa (per-scope gate does the restricting)
ScopeFullyEmbedded     Procedure(LONG pStartTok, LONG pEndTok),LONG,virtual              ! 1 = scope sits wholly inside one .txa embed (always 1 on a .clw)
GenMarker              Procedure(STRING pLine, *LONG pKeyAt, *LONG pInd),BYTE,virtual    ! --generated: THE ONE PLACE an embed comment is recognised. 1 = `! Before Embed Point: `, 2 = `! After ...`, 0 = neither; pKeyAt = where the point's name starts, pInd = the line's indent
GenHeaderLine          Procedure(STRING pLine),BYTE,virtual                              ! --generated: 1 = a line in column 1 that begins a PROCEDURE, FUNCTION or ROUTINE - a bound for a marker that has no partner
GenMark                Procedure(VitTokenize pTk, STRING pFn, StringTheory pLog, BYTE pScratch=0),LONG,virtual ! --generated: fill pTk's owner table from the embed comments (and, with --txa=, its blocks); 0 = the file is refused, and the report says why. pScratch: a copy read for --rename=, which leaves the run's .txa state alone
GenFinding             Procedure(LONG pTok, STRING pText),virtual                        ! --generated: a check's finding on generated code - listed in the report, not written
GenSiteOk              Procedure(STRING pName, LONG pFirstTok, LONG pLastTok, STRING pWhat, StringTheory pLog, BYTE pItemOk=0),BYTE,virtual ! --generated: THE PER-SITE ASK of a built-in. 1 = every line tokens pFirstTok to pLastTok stand on may change; 0 = not, and a refusal row is written, once for the file. pItemOk: a declaration of the .txa's Data pad may take this change
GenSiteSay             Procedure(STRING pName, LONG pTok, STRING pWhat, StringTheory pLog),virtual ! --generated: the refusal row of a site of a built-in on the line of pTok, written once for the file
GenNamesOk             Procedure(LONG pFrom, LONG pTo, STRING pNameU, LONG pSkip),BYTE,virtual ! --generated: 1 = every token pFrom..pTo naming pNameU (pSkip passed by) stands on an editable line
GenSaveState           Procedure(BYTE pForce=0),virtual                                  ! --generated: keep the text and the line map as they are now, to go back to; pForce = even when streamVer has not moved
GenLayoutOk            Procedure(STRING pName, LONG pDid, StringTheory pLog),LONG,virtual ! --generated: after a layout step - pDid when no generated line moved, else 0 and the step undone
GenCountsBack          Procedure(),virtual                                               ! --generated: the counts of the checks go back to what GenSaveState kept - with the text, so a finding undone is in no count
GenRollback            Procedure(),virtual                                               ! --generated: the text and the line map go back to those GenSaveState kept
GenNetOk               Procedure(STRING pName, StringTheory pLog, LONG pLogAt, LONG pRows, LONG pChgRows),BYTE,virtual ! --generated: after a step that changed the text - 1 = no generated line was touched; 0 = it was, and the step was undone and turned off for the file
GenProof               Procedure(StringTheory pWhy),BYTE,virtual                         ! --generated: 1 = every generated line is where it was, as it was, and (--txa=) every declaration and control changed only as the .txa can take; 0 = not, pWhy says where
TxaItemsOk             Procedure(StringTheory pWhy),BYTE,virtual                         ! --txa=: 1 = each declaration of the Data pad changed in its size only, each control in its picture only, or not at all (read from the fit GenIntact just made)
TxaItemSays            Procedure(StringTheory pCurL, StringTheory pCurE, StringTheory pWhy),BYTE,virtual ! --txa=: the region in roRegs' buffer, a declaration or a control, as it is now (first line, what it says): 1 = a change the .txa can take, or none
RenameGenCheck         Procedure(),virtual                                               ! --rename= with --generated: refuse the rename when a place of it, in any file of the run, is on a generated line
RenameFarGen           Procedure(LONG pDeclTok),LONG,virtual                             ! --rename= of a program global with --generated: the line of its declaration (token pDeclTok of progTk) when that line is read-only in the program module, else 0
RenameCheckFile        Procedure(STRING pFn),virtual                                     ! --rename= of a program global: read pFn as its run will, and keep the reason it would refuse
RenameVarGenCheck      Procedure(STRING pNameU),BYTE,virtual                             ! --rename= of a program global with --generated: 1 = a place of it in some file of the run is read-only (renVarWhy says where) - then it is renamed in no file
RenameIsProg           Procedure(),BYTE,virtual                                          ! 1 = the file in hand is a PROGRAM module
RenProgIn              Procedure(StringTheory pLog),BYTE,virtual                         ! --rename= of a program global in a MEMBER module: 1 = the program module is a file of the run
TxaLoad                Procedure(STRING pFn, StringTheory pWhy),BYTE,virtual             ! --txa=: read the .txa and its [SOURCE] blocks; 0 = it cannot be used, and pWhy says why
TxaMap                 Procedure(VitTokenize pTk, STRING pFn, StringTheory pLog, GenPtQType pPts, BYTE pScratch),LONG,virtual ! --txa=: find each block of the .txa in the marked points pPts of this .clw and make it a region; -1 = the file is refused
TxaTakeBack            Procedure(STRING pFn, StringTheory pLog),virtual                  ! --txa=: after the run of a .clw, each region's lines go back into its block, its indent taken off
TxaWrite               Procedure(StringTheory pLog),virtual                              ! --txa=: at the end of the run, the .txa with the changed blocks written into it, to the output folder
TxaCtlGone             Procedure(LONG pBlk),LONG,virtual                                 ! --txa=: this block is the code of a control that is no longer in its procedure's window or report
TxaSecEnds             Procedure(STRING pLine),LONG,virtual                              ! a line of a .txa that ends the code of the [SOURCE] above it
TxaLine                Procedure(LONG pLn),STRING,virtual                                ! --txa=: the text of line pLn of the .txa, its line ending not included
TxaInstKey             Procedure(StringTheory pInst),STRING,virtual                      ! --txa=: the instance of an embed point as tbInst keeps it - a long one as its beginning and a number
TxaEssAdd              Procedure(STRING pLine, StringTheory pOut),virtual                ! --txa=: what a line says, onto pOut: its comment, its continuation bar and its runs of blanks outside a literal left out
TxaUseOf               Procedure(STRING pStmt, StringTheory pUseU),BYTE,virtual          ! --txa=: 1 = the control has a picture and a USE(); pUseU = what the USE() names, upper case
TxaNoAuto              Procedure(StringTheory pE),BYTE,PROC,virtual                      ! --txa=: what a declaration says (TxaEssAdd): its ,AUTO taken out; 1 = it had one
TxaSizeAt              Procedure(StringTheory pLine, *LONG pAt, *LONG pLen),BYTE,virtual ! --txa=: 1 = the declaration is Label STRING(n), CSTRING(n) or PSTRING(n); pAt, pLen = where n is
TxaPicAlone            Procedure(StringTheory pSrc, StringTheory pRows, StringTheory pFind),LONG,virtual ! a .txa on its own: the @s pictures of its windows and reports against its Data pads; the fixes made
TxaPlainLine           Procedure(StringTheory pLines, LONG pLine, LONG pNth),LONG,virtual ! a .txa's line known by its place among the lines a write keeps as they were
TxaPicAt               Procedure(StringTheory pTxt, *LONG pAt, *LONG pLen),BYTE,virtual  ! --txa=: 1 = the text has a picture `(@...`; pAt, pLen = where it is, from the @ to before the , or )
CommentTriviaLines     Procedure(LONG pTok),virtual                                      ! '!' every complete absorbed line inside pTok's strBefore (span commenting)
WriteOutput            Procedure(STRING pFn, StringTheory pLog),virtual
AddBanner              Procedure(StringTheory pOut),virtual                              ! the Processed-by line at the top of the text about to be written - after !ABCIncludeFile when that is line 1
OutName                Procedure(STRING pFn),STRING,virtual                              ! outDir\name or pFn (in-place)
WildMatch              Procedure(STRING pPat, STRING pName),BYTE                         ! 1 = the file name matches the wildcard pattern by its own (long) name - * and ?, case not minded
LeafName               Procedure(STRING pFn),STRING,virtual                              ! the name of the file alone: what follows the last \, / or : of a path
FullPath               Procedure(STRING pFn, StringTheory pOut),virtual                  ! the path in full, upper case, with every . and .. worked out
SameFile               Procedure(STRING pA, STRING pB),BYTE,virtual                      ! 1 = the two paths name one file
BackupName             Procedure(STRING pFn),STRING,virtual                              ! in-place backup path: stamp before the extension + '.bak' (e.g. Foo on 20260714 at 1430.clw.bak)
Progress               Procedure(STRING pMsg),virtual                                    ! overwrite progressFn with one status line
                    END

! ---- the engine's answer to the isPlain() rule guard: it asks the engine that owns it ----
VitEnginePlainAsk   CLASS(VitPlainAsk),TYPE,MODULE('VitEngine.clw'),LINK('VitEngine.clw',STRINGTheoryLinkMode),DLL(STRINGTheoryDLLMode)
eng                    &VitEngine                                                        ! not owned
IsPlain                Procedure(LONG pTok),BYTE,virtual
MarksSafe              Procedure(LONG pTok),BYTE,virtual
ForeignRecv            Procedure(STRING pU, LONG pTok),BYTE,virtual
OwnProc                Procedure(STRING pU),BYTE,virtual
ProgOver               Procedure(STRING pU),BYTE,virtual
                    END
