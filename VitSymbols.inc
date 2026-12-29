! VitSymbols Class - the symbol table and type registry of VitTransform (generalised Clarion code transformer)
! (c) 2019-2026 Geoffrey C. Robinson.  vitessegr AT gmail DOT com
! Released under the MIT License - see LICENSE.
!
!
! Scope-aware symbol table built once per source file from the VitTokenize
! token queue, modelled on vtxaDiff GetData (line-classified P/M/R/V entries
! with backward-computed scope ends), but token-based: the tokenizer already
! swallows OMITted code and stamps firstOnLine/level, so no line re-parsing.
!
! Scopes: module data -> procedure/method (params + locals; SELF in methods
! resolves to the receiver class) -> routine DATA sections. Lookup walks
! innermost-out. Structure blocks (GROUP/QUEUE/CLASS/FILE/MAP/...) are typed
! by the type registry (BuildTypeRegistry, ResolveMember, LookupChain), and a
! PRE(p) structure's fields are published under their prefix as well.
!
! Type canonicalisation: built-in keywords compared bare (STRING(20) is
! STRING; CSTRING is NOT STRING); classes by caseless name; &Type matches
! Type (isRef reported but ignored by the matcher per spec); LIKE(x)
! resolved through to x at lookup time (cycle-capped).
!
! Names are not interned (no vitWordStore): the matcher only needs name->type
! lookup, so plain queues suffice and keep this class free of the
! vitWordStore/VitBigFile dependency.
!
! Requires StringTheory and VitTokenize (include those first).
!
vs:maxName            EQUATE(255)                                                     ! Names are TRUNCATED to fit, and the symbol/type/proof queues are matched ON these strings, so two long names sharing
                                                                                      !   a prefix collide. 255 is past any Clarion label. (Same failure as vt:maxVarLen, which is why both are generous.)
vs:maxSlots           EQUATE(512)                                                     ! one prototype's parameter TYPE tokens, '|'-terminated. A prototype with more parameters than fit records NONE, and
                                                                                      !   the arity test carries the call on its own - a partial slot list would silently narrow on the wrong position.

! scope kinds
vs:scModule           EQUATE(1)
vs:scProc             EQUATE(2)
vs:scMethod           EQUATE(3)
vs:scRoutine          EQUATE(4)
vs:scMain             EQUATE(5)                                                       ! a PROGRAM's own CODE, from its CODE line to the first procedure: a procedure scope to a pass that asks for one
! "this field's declaring scope could not be determined". NOT a scope id, and
! deliberately negative so it can never equal a use site's answer: ScopeContaining
! returns 0 for a module-level token, and 0 has to keep meaning MODULE LEVEL.
vs:scUnknown          EQUATE(-1)

! the type a name is given when this table knows it is declared but cannot type it: a
! parameter with no type word, a declaration it cannot read, two declarations of it in one
! scope that disagree, or an outer declaration that one it cannot see may hide. No Clarion
! label is spelled '?', so no typed rule accepts it. It is answered as a reference too, so a
! pass that trusts only plain storage leaves the name alone.
vs:unknownType        EQUATE('?')

! what Visible found for a name at a token
vs:visNone            EQUATE(0)                                                       ! no declaration of it anywhere on the ladder
vs:visSym             EQUATE(1)                                                       ! one syms row answers
vs:visHidden          EQUATE(2)                                                       ! one hidden row answers
vs:visUnknown         EQUATE(3)                                                       ! declared, but which declaration binds, or what it is, cannot be told

ScopeQType            QUEUE,TYPE
scopeId                 LONG
kind                    BYTE                                                          ! vs:sc*
parentId                LONG                                                          ! routine -> its procedure; proc/method -> module
startTok                LONG
endTok                  LONG
selfClass               STRING(vs:maxName)                                            ! methods: upper receiver class name
hostId                  LONG                                                          ! a method of a class a procedure declares in its data: that procedure, whose locals the method
                                                                                      !   shares. -1 = such a method whose procedure cannot be told; 0 = none
unseen                  BYTE                                                          ! 1 = the data section INCLUDEs a file, so it may declare names this table never sees
dbgShape                BYTE                                                          ! does a debug line shape a block in it? 0 = not asked yet, 1 = no, 2 = yes (VitEngine.DebugShaped asks, and keeps the answer here)
                      END

! the MAP prototypes of the file by name: a name with two is an overload, and a summary of
! the one body here must not be credited to a call that may bind the other (VitEngine).
ProtoMemoQType        QUEUE,TYPE
key                     STRING(2 * vs:maxName + 4)
tok                     LONG
                      END

MapProtoQType         QUEUE,TYPE
nameU                   STRING(vs:maxName)
n                       LONG
retU                    STRING(vs:maxName)                                            ! the plain return type after the prototype's ')' - '' = none, or two prototypes that disagree
tok                     LONG                                                          ! the prototype's OWN first token, so its parameter list can be read on demand
tokA                    LONG                                                          ! the first prototype of the name, and
tokZ                    LONG                                                          !   the last: tok is 0 when they are two
isType                  BYTE                                                          ! a prototype of the name carries TYPE: it names a procedure type, and a parameter of that type is a procedure
                      END

! the MAP prototypes of the include-expanded stream, one row per prototype line, sorted by
! name: the files a MAP INCLUDEs are counted there as well as this file (ReadIncProtos).
IncProtoQType         QUEUE,TYPE
nameU                   STRING(vs:maxName)
sig                     STRING(vs:maxSlots)                                           ! the line's words (ProtoSig), to tell this file's own line from another
isType                  BYTE                                                          ! the line carries TYPE: it names a procedure type
                      END

SymQType              QUEUE,TYPE
nameU                   STRING(vs:maxName)                                            ! upper-cased identifier
scopeId                 LONG
typeU                   STRING(vs:maxName)                                            ! upper canonical type keyword / class name; LIKE target while isLike
isRef                   BYTE                                                          ! declared with &
isLike                  BYTE                                                          ! typeU holds the LIKE target, resolve at lookup
declTok                 LONG
isField                 BYTE                                                          ! structure field published as PRE:name - typed for matching, but NEVER an
                                                                                      !   UnusedVars/AutoCheck candidate (its decl line is structure layout)
dimHeld                 BYTE                                                          ! 1 = an ARRAY whose DIM is not on its own line: an array parameter (*STRING[] p), or a field
                                                                                      !   inside a DIM'd structure, whose subscript is the structure's
linked                  BYTE                                                          ! 1 = declared EXTERNAL, DLL or EXPORT, or a field of a structure that is: another module
                                                                                      !   holds it or reaches it, so it is never the main code's own (FindOwn)
blkTok                  LONG                                                          ! the token of the COMPILE or OMIT keyword of the innermost block the declaration is in, 0 = none
blkEnd                  LONG                                                          !   and the first token after that block (MarkBlocks)
isProc                  BYTE                                                          ! 1 = a parameter whose type is a procedure prototype: its bare name CALLS it, so it is never data (Build)
mayProc                 BYTE                                                          ! 1 = a parameter by value whose type word nothing read declares: it MAY be a procedure passed in (Build; 2 while Build runs)
                      END

! NAMES A SCOPE DECLARES THAT ARE NOT FILED AS SYMBOLS: the label of a structure written as a
! block (a local QUEUE, GROUP or CLASS), a parameter with no type word, a declaration this table
! cannot read. They are kept apart from syms, so no pass that walks the symbols for candidates
! ever meets one, and Visible asks them, so each one HIDES an outer declaration of its name -
! which is what the compiler does with it.
HideQType             QUEUE,TYPE
nameU                   STRING(vs:maxName)
scopeId                 LONG
typeU                   STRING(vs:maxName)                                            ! a structure's own label - the type registry's name for it - or vs:unknownType
declTok                 LONG                                                          ! the label's token: a structure's DIM is read from its opener line
blkTok                  LONG                                                          ! the block the declaration is in, as for a symbol
blkEnd                  LONG                                                          !   and the first token after it
parN                    LONG                                                          ! a header parameter written with no type word: its place in the header, 1 = the first
mayProc                 BYTE                                                          ! 1 = a header parameter with no type word that may be a procedure passed in (Build)
                      END

! EVERY COMPILE AND CONDITIONAL OMIT BLOCK OF THE FILE, in the order their keywords stand. A token is in
! a block exactly when it lies between the two tokens of its row.
CondBlkQType          QUEUE,TYPE
kwTok                   LONG                                                          ! the token of the COMPILE or OMIT keyword
endTok                  LONG                                                          ! the first token after the block; one past the last token of the file when nothing ends it
                      END

! NAMES DECLARED IN THE INCLUDE-EXPANDED STREAM outside every structure, with the type each is declared
! with. That stream carries no scopes, so a row says only that the name is declared somewhere the run
! read, and as what: an ASSUME line never answers for such a name (VitMatch.AssumeOf). Built with the
! expanded registry, once per file, and sorted by name.
IncDeclQType          QUEUE,TYPE
nameU                   STRING(vs:maxName)
typeU                   STRING(vs:maxName)                                            ! the type keyword or class name; vs:unknownType for a LIKE or a declaration that cannot be read
isLoc                   BYTE                                                          ! it comes after a procedure, method or routine began: that one's own data
                      END

! --- Design B (member/field typing) - the cross-structure TYPE REGISTRY ---------------
! Records every structure DEFINITION (named TYPE, CLASS, or labelled instance) and its
! data members, so a dotted receiver (self.RequestData.DataStringTheory) can be walked
! field-by-field to its terminal type. Populated by BuildTypeRegistry from the same token
! stream (in-file structures, plus the .red-expanded include closure under --thorough).
! structure kinds
vs:tkGroup            EQUATE(1)
vs:tkQueue            EQUATE(2)
vs:tkClass            EQUATE(3)
vs:tkRecord           EQUATE(4)
vs:tkOther            EQUATE(5)                                                       ! FILE/VIEW/WINDOW/... tracked for nesting, rarely a receiver

TypeDefQType          QUEUE,TYPE
typeU                   STRING(vs:maxName)                                            ! upper structure/type name (named type, class, or instance label)
kind                    BYTE                                                          ! vs:tk*
parentU                 STRING(vs:maxName)                                            ! CLASS(parent) / GROUP(base) inheritance target; '' = none
                                                                                      !   vs:unknownType = the name is declared again with another parent, so which one applies cannot be told
fromRaw                 BYTE                                                          ! recorded from the RAW in-file stream - see TypeFieldQType.fromRaw
dimmed                  BYTE                                                          ! 1 = a declaration of this name, or a structure it sits in, carries DIM: owner.field[i] is then a
                                                                                      !   whole element, never one character
isInst                  BYTE                                                          ! 1 = the label of a structure declared as an instance, not a TYPE: a variable whose type is its own label
openU                   STRING(16)                                                    ! the word that opens it when it is none of the four kinds above - FILE, WINDOW, VIEW, REPORT ...; vs:unknownType = two words
                      END

TypeFieldQType        QUEUE,TYPE
ownerU                  STRING(vs:maxName)                                            ! the type this field belongs to
nameU                   STRING(vs:maxName)                                            ! field name (upper)
fieldTypeU              STRING(vs:maxName)                                            ! declared type (upper): class/named-type/keyword, or synthetic for anon inline
isRef                   BYTE                                                          ! declared with &
isLike                  BYTE                                                          ! fieldTypeU holds the LIKE target
declScope               LONG                                                          ! the scope this field was DECLARED in, at the finest granularity the scope table has - the ROUTINE if it is
                                                                                      !   inside one, else the PROC/METHOD, else 0 for module level. Routine granularity is load-bearing: a routine's
                                                                                      !   DATA is invisible to its procedure's code, and the coarser answer would offer it there. vs:scUnknown means
                                                                                      !   the scan could not tell, and an unknown row is never narrowed to - which is the refusal, unchanged.
declTok                 LONG                                                          ! the TOKEN the field was declared at. A LIKE(someVariable) field has to resolve that variable from where the DECLARATION stands,
                                                                                      !   not from the use site, or an inner-scope shadow of the target wins and the field takes the wrong type. 0 = not known, which
                                                                                      !   is what the include-EXPANDED pass records: its positions index a different stream from the scope table, and 0 refuses.
fromRaw                 BYTE                                                          ! this row was read from the RAW in-file stream, so declScope and declTok are positions in the stream the scope table was
                                                                                      !   measured on - and they go STALE the moment a rewrite moves a token. Every Build under include expansion DROPS these
                                                                                      !   rows and re-reads them; the expanded rows, which carry no positions to go stale, are built once per file and kept.
noDim                   BYTE                                                          ! 1 = the declaration was read to its end and has no DIM, so x[i] of it is one character; 0 = DIM, or not known
dimOn                   BYTE                                                          ! 1 = the declaration carries DIM, sits in a structure that does, or was not read to its end: owner.name is an array, or may be
                      END

! method PROTOTYPE return types, recorded from CLASS (and other pushed structure)
! bodies by BuildTypeRegistry. The return class is the attribute directly after the
! prototype's closing paren (,String / ,Long / ,Real / a class name); '' = none.
! Overloads are separate rows of one (owner,name) run: MethodReturnClass walks the
! run, picks by arity and argument types, and refuses when the candidates disagree
! on the return class.
TypeMethodQType       QUEUE,TYPE
ownerU                  STRING(vs:maxName)                                            ! the class whose body declares the prototype
nameU                   STRING(vs:maxName)                                            ! method name (upper)
retClassU               STRING(vs:maxName)                                            ! return class (upper); '' = no return type
retRef                  BYTE                                                          ! return carries * or & (pointer/reference return)
isVirtual               BYTE                                                          ! the prototype carries VIRTUAL - a derived class may override it, so NOTHING
                                                                                      !   learned from the body in this file may be assumed at a call site
argMin                  LONG                                                          ! parameters that must be supplied (no '=' default, not <omittable>)
argMax                  LONG                                                          !   and the total declared. -1/-1 = the prototype had no '(' we could read, so arity is UNKNOWN and the
                                                                                      !   row matches any call. Overloads are legal and deliberate Clarion - GetTok is declared (LONG),STRING
                                                                                      !   and (LONG,ST,ST) - so the return class is a property of the OVERLOAD, not of the name.
tok                     LONG                                                          ! the prototype's OWN first token, so its parameter list is read from source
p1TypeU                 STRING(vs:maxName)                                            ! first parameter's TYPE token, for the tie arity cannot break
pSlotsU                 STRING(vs:maxSlots)                                           ! EVERY parameter's TYPE token, '|'-terminated, in order, MARKER-STRIPPED ('*STRING' records as STRING - the
                                                                                      !   spelling a call site can produce). p1TypeU is slot 1 and stays; this generalises the same test to every
                                                                                      !   position. The decoration principle: a prototype is identified by its parameter TYPES only - names and defaults
                                                                                      !   never appear, so nothing can drift. Wanted per ARGUMENT, not as a whole-signature key (see ArgAdmits).
fromRaw                 BYTE                                                          ! recorded from the RAW in-file stream - see TypeFieldQType.fromRaw
                      END

! prototype ATTRIBUTES that can follow the closing paren - never return types
! VIRTUAL is stepped past here and also RECORDED (isVirtual above).
vs:protoAttrs         EQUATE(' VIRTUAL DERIVED PROC REPLACE PRIVATE PROTECTED FINAL NAME DLL PASCAL C RAW BINDABLE TYPE ')

! the answer CallArgTypes gives for an argument that is a numeric or quoted
! LITERAL. Not a type name - it cannot collide with one, since no Clarion label starts
! with '#' - and it means "definitely a value, definitely not a class instance", which is
! a POSITIVE fact about the argument and so may exclude a class-typed parameter. Distinct
! from '', which means "could not tell" and excludes nothing.
vs:scalarArg          EQUATE('#SCALAR')

! the SCALAR types of the language, space-wrapped for a whole-word test. A value parameter of
! one of these takes an argument of any other: the compiler converts on the call, and its
! overloading rules count every value parameter as one type. So two of these that differ are
! never a positive mismatch in ArgAdmits; a class or structure type against anything else is.
vs:scalarTypes        EQUATE(' BYTE SHORT USHORT LONG ULONG INT64 UINT64 REAL SREAL DECIMAL PDECIMAL BFLOAT4 BFLOAT8 STRING CSTRING PSTRING DATE TIME BOOL SIGNED UNSIGNED ')

VitSymbols          CLASS,TYPE,MODULE('VitSymbols.clw'),LINK('VitSymbols.clw',STRINGTheoryLinkMode),DLL(STRINGTheoryDLLMode)
tk                     &VitTokenize
pmQ                    &ProtoMemoQType
pmStamp                STRING(80)
scopes                 &ScopeQType
mapProtos              &MapProtoQType                                                   ! MAP prototypes by name (owned)
mapIncl                BYTE                                                             ! a MAP or MODULE of this file INCLUDEs a file, which may prototype a name again (Build); read only when incRead is 0
modIncl                BYTE                                                             ! the module's own data INCLUDEs a file, which may declare a name this table never sees (Build)
modIncX                BYTE                                                             ! and one of those files is not StringTheory.inc: it may hold a MAP of the program's own (Build)
incOwnX                BYTE                                                             ! a MAP or the module's data INCLUDEs a file that is not one of Clarion's own headers (OwnInc)
incProtos              &IncProtoQType                                                   ! the MAP prototypes of the include-expanded stream (owned)
incRead                BYTE                                                             ! incProtos was read for this file: the includes were read, so they answer instead of mapIncl
incMissX               BYTE                                                             ! one of those includes is not StringTheory.inc nor a header of Clarion's own (ReadIncProtos)
incMiss                BYTE                                                             ! a MAP or MODULE in the expanded stream holds an include that could not be read
incLost                BYTE                                                             ! an include in the data, outside those blocks, could not be read; with the includes not read, incOwnX (Build)
nProcType              LONG                                                             ! prototypes of this file's MAPs that carry TYPE (Build)
nColonProc             LONG                                                             ! procedures and methods of this file whose label holds a colon (Build)
incProcType            LONG                                                             ! and of the include-expanded stream (ReadIncProtos)
nParamCand             LONG                                                             ! parameters by value with a type word that is no Clarion type, to be looked up when Build ends
nBareParam             LONG                                                             ! header parameters written with no type word, asked of the prototype when Build ends
mayCall                BYTE                                                             ! set by Lookup: 1 = the name found is such a parameter, and its bare name may call a procedure
isMember               BYTE                                                             ! not a PROGRAM file (a MEMBER or a fragment): it may call procedures a MAP it cannot see declares (Build)
incDecl                &IncDeclQType                                                    ! names the include-expanded stream declares outside any structure (owned)
incDeclLoc             BYTE                                                             ! set by IncDeclType: every declaration it found is a procedure's own (local)
syms                   &SymQType
hidden                 &HideQType                                                       ! names declared but not filed as symbols (owned)
sects                  &CondBlkQType                                                    ! the SECTION lines of the file, kwTok the token of the word (owned; MarkBlocks fills it)
nSect                  LONG                                                             !   and how many
blocks                 &CondBlkQType                                                    ! the COMPILE and conditional OMIT blocks of the file (owned; MarkBlocks fills it)
types                  &TypeDefQType                                                    ! Design B type registry (owned)
fields                 &TypeFieldQType                                                  ! Design B field table (owned)
methods                &TypeMethodQType                                                 ! method return-type table (owned)
expTk                  &VitTokenize                                                     ! .red-expanded token stream (NOT owned; engine sets it). When set, Build sources the type
                                                                                        !   registry from this superset, so cross-file header types survive post-rewrite resymbols.
hdrBuilt               BYTE                                                             ! expTk registry built for the current file (stable - skip the re-scan on
                                                                                        !   resymbol). Engine clears it, with expTk, when moving to the next file.
runClash               LONG                                                             ! times ResolveMember refused because an (owner,name) run disagreed - the SCOPE-BLIND registry unioning two procedures'
                                                                                        !   same-named local types - AND the use site's own scope could not pick one of them out. Refusing is correct and it
                                                                                        !   COSTS conversions; this counts them, so the price of the residual blindness is a number instead of an argument.
runScoped              LONG                                                             ! times that narrowing RESCUED a refusal - the run disagreed and exactly one of its rows was declared where the use site could see it.
                                                                                        !   runClash's CONTROL: a zero clash count means nothing unless something in the same run is non-zero, and this is the half that must move.
stMeth                 &StringTheory                                                    ! the engine's ' NAME NAME ' list of every StringTheory method (NOT owned); PureStKin asks it
regSorted              BYTE                                                             ! syms/types/fields sorted for keyed GETs (set at Build end; FindTypeDef falls back to linear while building)
regRaw                 BYTE                                                             ! WHICH PASS is running: BuildTypeRegistry sets it from pScoped and the three Add methods stamp it onto every
                                                                                        !   row they add. It is how the raw rows are told from the expanded ones when the raw ones have to go.
dirty                  BYTE                                                             ! token stream edited since the last Build - rebuild before the next CONSUMER reads (EnsureFresh)
visMode                BYTE                                                             ! the next Visible call only: 1 = a question of type alone, 2 = read past the blocks (Visible)
scmOn                  BYTE                                                             ! ScopeContaining: scmLo and scmP answer for the token scmTok - 0 when a scope row is added or the rows are freed
scmTok                 LONG                                                             !   the token last searched for (ScopeSpot)
scmLo                  LONG                                                             !   the last scopes row that starts at or before it, or 1
scmP                   LONG                                                             !   the last procedure, method or main CODE row at or before that one, or 0
tBuild                 LONG                                                             ! --timing: clock ticks spent in Build this file, and how many calls
nBuild                 LONG
traceReg               BYTE                                                             ! build a BuildTypeRegistry decision trace into regTrace (engine sets = verbose)
regTrace               &StringTheory                                                    ! the trace (owned) - every opener/nest/pop/resync decision with token index
regEofDepth            LONG                                                             ! depth left at EOF of the last registry scan (0 = balanced)
regEofStack            LONG                                                             ! owner-stack entries left at EOF (0 = fully popped) - non-zero = the desync signature

Construct              Procedure()
Destruct               Procedure()
Build                  Procedure(VitTokenize pTk),LONG,PROC,virtual                     ! returns symbol count
EnsureFresh            Procedure(),virtual                                              ! Build(self.tk) if dirty - called at every consumer entry
Lookup                 Procedure(STRING pName, LONG pTokPos, *STRING pTypeU, *BYTE pIsRef),LONG,virtual ! true = resolved
_List                  Procedure(StringTheory pOut),virtual                             ! dump for eyeballing
! --- Design B: member/field typing over the type registry ---
BuildTypeRegistry      Procedure(VitTokenize pTk, BYTE pScoped),virtual                 ! scan structure defs -> types/fields (append; call per unit). pScoped = pTk's token positions line up with the scope table, so a
                                                                                        !   field's declaring scope can be recorded; 0 = record vs:scUnknown (the include-EXPANDED stream, whose positions do not line up)
ResolveMember          Procedure(STRING pOwnerU, STRING pNameU, LONG pUseTok),STRING,virtual ! one hop: field type (walks parentU); '' if none. pUseTok = the USE SITE's token, consulted
                                                                                             !   only when the (owner,name) run disagrees - see ScopeNarrow. NO default: every caller must
                                                                                             !   say where it is asking from, and a caller that cannot must pass 0 and be told nothing
LookupChain            Procedure(STRING pHeadTypeU, STRING pSegsBar, LONG pUseTok),STRING,virtual ! walk '|'-delimited segs; terminal typeU or ''. pUseTok is passed to every hop
KinOf                  Procedure(STRING pTypeU, StringTheory pKin),BYTE,virtual         ! the class and those above it, up to StringTheory: 2 = StringTheory is the top, 1 = another class is, 0 = cannot be told
PureStKin              Procedure(STRING pTypeU),BYTE,virtual                            ! 1 = a class derived from StringTheory, through headers held here, that overrides none of its methods
FindTypeDef            Procedure(STRING pTypeU),LONG,virtual                            ! types row; 0 = none
ArgAdmits              Procedure(STRING pSlotsU, LONG pArgCount, STRING pArgTypesU),LONG,virtual ! could THIS CALL be this prototype? Tests every argument position the caller
                                                                                                 !   could type. Narrows only on a positive determination, per position
ArityAdmits            Procedure(LONG pArgMin, LONG pArgMax, LONG pArgCount),LONG,virtual ! could a call with pArgCount arguments be THIS prototype? -1 anywhere = unknown = yes
MethodReturnClass      Procedure(STRING pOwnerU, STRING pNameU, *BYTE pIsRef, LONG pArgCount, STRING pArgTypesU),STRING,virtual ! prototype return class, walks parentU (derived shadows parent); '' = none/unknown.
                                                                                                                                !   pArgCount selects the OVERLOAD (-1 = caller does not know, consider all rows)
MethodIsVirtual        Procedure(STRING pOwnerU, STRING pNameU),LONG,virtual            ! -1 = NO prototype visible, 0 = visible and not virtual, 1 = VIRTUAL anywhere in the parentU chain
MethodProtoTok         Procedure(STRING pOwnerU, STRING pNameU),LONG,virtual            ! the ONE prototype's first token; 0 if none or overloaded (VIRTUAL is answered)
MethodProtoTokWork     Procedure(STRING pOwnerU, STRING pNameU),LONG,virtual
MethodProtoUp          Procedure(STRING pOwnerU, STRING pNameU, BYTE pFromParent=0),LONG,virtual ! the ONE prototype in the nearest class that declares the method, the class itself or a parent; 0 if none, or overloaded there
MethodProtoUpWork      Procedure(STRING pOwnerU, STRING pNameU, BYTE pFromParent),LONG,virtual ! its work, without the memo
MethodProtoUpRaw       Procedure(STRING pOwnerU, STRING pNameU, BYTE pFromParent),LONG,virtual ! the memo: the token, 0, or -1 for an overload
MethodOverUp           Procedure(STRING pOwnerU, STRING pNameU, BYTE pFromParent=0),LONG,virtual ! 1 = the nearest class that declares the method declares it more than once
MethodProtoCount       Procedure(STRING pOwnerU, STRING pNameU),LONG,virtual            ! prototypes of the method seen from the class, parents included: 2+ = an overload
MethodChainOver        Procedure(STRING pOwnerU, STRING pNameU, LONG pTok),LONG,virtual ! 1 = a parent declares the method with other parameters than the prototype at pTok, or it cannot be told
ProtoRefMask           Procedure(LONG pTok),STRING,virtual                              ! one character a parameter of the prototype at pTok: '*' passed by address, '-' by value
AddMapProto            Procedure(STRING pNameU, STRING pRetU, LONG pTok),virtual        ! one MAP / MODULE prototype of that name, from the scan
MapProtoAt             Procedure(LONG pIx),LONG,virtual                                 ! the line's first token is a MAP / MODULE prototype, any column, keyword or not
MapProtoTok            Procedure(STRING pNameU),LONG,virtual                            ! the ONE prototype's first token; 0 if none or overloaded
MapProtoTokWork        Procedure(STRING pNameU),LONG,virtual
PmCheck                Procedure(),virtual
MapProtoCount          Procedure(STRING pNameU),LONG,virtual                            ! MAP prototypes of that name: 2+ = an overload
ProtoFirsts            Procedure(STRING pNameU, StringTheory pOut),virtual              ! adds the type word of the first parameter of every prototype of that name, each with a blank after it
ClarionHeader          Procedure(STRING pLeafU),BYTE,virtual                            ! 1 = a file name, folder dropped, upper case, is StringTheory.inc or a header of Clarion's own
ReadIncProtos          Procedure(),virtual                                              ! file incProtos from the include-expanded stream (Build, once per file)
IncProtoCount          Procedure(STRING pNameU),LONG,virtual                            ! prototypes of that name in incProtos; at one, its row is in the buffer
StreamSig              Procedure(VitTokenize pTk, LONG pIx, StringTheory pOut),virtual  ! the words of the prototype line at pIx of that stream, as ProtoSig writes them
SigParamWord           Procedure(STRING pSig, LONG pN, *BYTE pAdr),STRING,virtual       ! the type word of parameter pN in a prototype line's words; pAdr = 1 by address
PlainTypeWord          Procedure(STRING pU),LONG,virtual                                ! 1 = one of Clarion's own data types, or StringTheory: never a procedure type
ProtoSig               Procedure(LONG pIx),STRING,virtual                               ! the words of the prototype line at pIx, upper-cased, no continuation bar
OneProtoTypes          Procedure(STRING pNameU),STRING,virtual                          ! the parameter types of the one prototype of that name; '' = none, two, or not read whole
SigTypes               Procedure(STRING pSig),STRING,virtual                            ! the parameter types in a prototype line's words, no names and no defaults
ProtoIsType            Procedure(LONG pIx),BYTE,virtual                                 ! the prototype line at pIx carries the TYPE attribute: it names a procedure type
MapProtoRetAt          Procedure(LONG pIx),STRING,virtual                               ! the plain return type of the prototype at pIx: the keyword after its ')' - '' = none, a reference, a pointer
ProtoRetAt             Procedure(LONG pIx, *BYTE pIsRef),STRING,virtual                 ! the return type of the prototype at pIx, pIsRef 1 for a * return; '' = none
ProcReturnAt           Procedure(LONG pTokPos, *BYTE pIsRef),STRING,virtual             ! what the procedure or method around pTokPos is prototyped to return; '' = nothing, or no prototype found
ProcReturnRead         Procedure(LONG pTok, *BYTE pRef, *BYTE pKnown),STRING,virtual    ! ProcReturnAt, and pKnown 0 when no single prototype was found
MapProtoReturn         Procedure(STRING pNameU),STRING,virtual                          ! that of the ONE MAP prototype of the name; '' = none, unknown, or an overload
IncLocalMay            Procedure(LONG pTokPos),LONG,virtual                             ! 1 = the data around the token INCLUDEs a file, so a local the expanded stream declares may be its own
IncDeclType            Procedure(STRING pNameU, BYTE pOuter=0),STRING,virtual           ! the type the include-expanded stream declares the name with; '' = not declared there, vs:unknownType = cannot be told
_ListTypes             Procedure(StringTheory pOut),virtual                             ! registry dump for eyeballing

! --- internals (left virtual for tinkering) ---
AddScope               Procedure(BYTE pKind, LONG pParent, LONG pStartTok, STRING pSelfClass),LONG,virtual
AddSym                 Procedure(STRING pNameU, LONG pScope, STRING pTypeU, BYTE pIsRef, BYTE pIsLike, LONG pDeclTok, BYTE pIsField=0, BYTE pLinked=0),virtual
ParseParams            Procedure(LONG pOpenTok, LONG pScope),virtual                    ! pOpenTok = the '(' token
SetScopeEnds           Procedure(),virtual                                              ! backward pass, mirrors GetData
LookupIn               Procedure(STRING pNameU, LONG pTokPos, *STRING pTypeU, *BYTE pIsRef, LONG pDepth),LONG,virtual
DeclaredStrLen         Procedure(STRING pName, LONG pTokPos),LONG,virtual               ! the n of a plain `STRING(n)` local or global visible at pTokPos, read from the declaration
                                                                                        !   itself; 0 = not that (a reference, a LIKE, a field, an unknown, no length, a DIM)
DeclaredCharCap        Procedure(STRING pName, LONG pTokPos),LONG,virtual               ! how many characters a STRING(n), CSTRING(n) or PSTRING(n) - a variable or a field - holds, 0 = not one or cannot tell
DeclaredDeclTok        Procedure(STRING pName, LONG pTokPos),LONG,virtual               ! the label token of pName's one plain declaration visible at pTokPos, 0 = none or cannot tell
DottedDeclTok          Procedure(STRING pName, LONG pTokPos),LONG,virtual               ! the same for a dotted field, grp.name: read through the type registry
DottedFieldRow         Procedure(STRING pName, LONG pTokPos),LONG,virtual               ! the fields row a dotted name means there, for a list of names; 0 = none or cannot tell
DottedFieldWork        Procedure(STRING pName, LONG pTokPos),LONG,virtual               ! its work
FieldOwnerShown        Procedure(LONG pRow),STRING,virtual                              ! the structure that fields row sits in, as written: Cust, or Cust.Addr; blank = not one to list
DeclaredDecimal        Procedure(STRING pName, LONG pTokPos, *LONG pDigits, *LONG pPlaces),LONG,virtual ! 1 = a DECIMAL(p,s) or PDECIMAL(p,s): p - s digits before the point, s places
DeclaredHasDim         Procedure(STRING pName, LONG pTokPos),LONG,virtual               ! 1 = the declaration carries DIM, 0 = it provably does not, -1 = cannot tell
DimOnLine              Procedure(LONG pDeclTok),LONG,virtual                            ! the same three answers for the declaration whose label is token pDeclTok
FieldOneChar           Procedure(STRING pOwnerU, STRING pNameU, LONG pUseTok=0),LONG,virtual ! 1 = owner.name[i] is one character: every row of the field a string or a reference to one, declared without DIM
FieldMayDim            Procedure(STRING pOwnerU, STRING pNameU),LONG,virtual            ! 1 = owner.name is an array, or may be: a row of the field with DIM, or a LIKE of something that may carry one
VarOneChar             Procedure(STRING pName, LONG pTokPos),LONG,virtual               ! 1 = x[i] is one character: a variable, or a reference to a string, declared without DIM
FirstInstanceOf        Procedure(STRING pTypeU, LONG pTokPos),LONG,virtual              ! the declaration token of the first plain INSTANCE of that type (never a reference or a
                                                                                        !   LIKE) visible at pTokPos - routine, then procedure or method, then module; 0 = none
DeclFar                Procedure(LONG pDeclScope, LONG pUseTok),LONG,virtual            ! 1 = a field row declared in scope pDeclScope is out of reach of the use at pUseTok: another routine, procedure or method declares it
FieldFar               Procedure(LONG pRow, LONG pUseTok),LONG,virtual                  ! 1 = fields row pRow is passed over at the use at pUseTok: it belongs to a structure local to a scope the use cannot see
ScopeContaining        Procedure(LONG pTokPos, BYTE pKind1, BYTE pKind2),LONG,virtual   ! a scopeId, NOT a scopes row - unlike FindSym below; 0 = none
ScopeSpot              Procedure(LONG pTokPos, LONG pN),virtual                         ! ScopeContaining's search: the rows that can hold the token, kept in scmLo and scmP
FindSym                Procedure(STRING pNameU, LONG pScopeId),LONG,virtual             ! syms row; 0 = none
FindOwn                Procedure(STRING pNameU, LONG pScopeId),LONG,virtual             ! FindSym - and for the main CODE, a program-level name that no procedure, method or routine outside it mentions
Visible                Procedure(STRING pNameU, LONG pTok, *LONG pRow),LONG,virtual     ! vs:vis* - what the name at pTok binds to; pRow = its syms or hidden row
Unplaced               Procedure(STRING pName, LONG pTokPos),LONG,virtual               ! 1 = the name is declared, but what a build binds it to cannot be told, or it is a parameter that is a procedure - it may not be data
SectBetween            Procedure(LONG pDeclTok, LONG pTok),LONG,virtual                 ! 1 = a SECTION line stands between a declaration and a use below it
FindHidden             Procedure(STRING pNameU, LONG pScopeId),LONG,virtual             ! hidden row; 0 = none
SymRunLen              Procedure(LONG pRow),LONG,virtual                                ! rows sharing that row's scope and name: 2+ = declared twice in one scope
ArmsOpposed            Procedure(LONG pKw1, LONG pKw2, LONG pTok),LONG,virtual          ! 1 = of the blocks those two keywords open, every build that has pTok compiles one and leaves the other out
SymRunAgrees           Procedure(LONG pRow),LONG,virtual                                ! 1 = every row of that run says the same type, reference and LIKE
HiddenRunAgrees        Procedure(LONG pRow),LONG,virtual                                ! the same for a hidden row's run
SymRunCovers           Procedure(LONG pRow, LONG pTok),LONG,virtual                     ! the row of that run in no block, or in one that holds pTok; 0 = none, -1 = none of 2+
HiddenRunCovers        Procedure(LONG pRow, LONG pTok),LONG,virtual                     ! the same for a hidden row's run
MarkBlocks             Procedure(),virtual                                              ! mark each row declared inside a COMPILE or conditional OMIT block (Build)
BlockLeavesOut         Procedure(LONG pTok, LONG pRef),LONG,virtual                     ! 1 = pTok is in a COMPILE or conditional OMIT block that pRef is not in: some build leaves pTok out and keeps pRef
AddHidden              Procedure(STRING pNm, LONG pSc, STRING pTy, LONG pTok),virtual   ! file a name a scope declares that syms does not hold
TokText                Procedure(LONG pIx),STRING,virtual
TokIsEOL               Procedure(LONG pIx),LONG,virtual
TokLevel               Procedure(LONG pIx),STRING,virtual                               ! token level mark: + - / or blank
IsColOneLabel          Procedure(LONG pIx),LONG,virtual                                 ! firstOnLine, no strBefore, label text
IsLabelTok             Procedure(STRING pTok),LONG,virtual
IsDottedLabel          Procedure(STRING pTok),LONG,virtual                              ! 'Class.Method' or 'Class.Interface.Method' -> pos of the first '.', else 0
ColOneMethodDot        Procedure(LONG pIx),LONG,virtual                                 ! col-1 'Class.Method' impl label -> '.' pos, else 0
! --- Design B internals ---
AddTypeDef             Procedure(STRING pTypeU, BYTE pKind, STRING pParentU),virtual
AddTypeField           Procedure(STRING pOwnerU, STRING pNameU, STRING pTypeU, BYTE pIsRef, BYTE pIsLike, LONG pDeclScope, LONG pDeclTok),virtual ! pDeclScope: the innermost scope of the DECLARATION - routine, else
                                                                                                                                                  !   proc/method, else 0 for module level; vs:scUnknown = could not tell.
                                                                                                                                                  !   pDeclTok: the declaration's own token, 0 = not known.
                                                                                                                                                  !   No default, for AddTypeMethod's reason - BuildTypeRegistry
                                                                                                                                                  !   is the only caller and passes all seven
AddTypeMethod          Procedure(STRING pOwnerU, STRING pNameU, STRING pRetClassU, BYTE pRetRef, BYTE pIsVirtual, LONG pArgMin, LONG pArgMax, STRING pP1TypeU, STRING pSlotsU, LONG pTok),virtual ! ; pIsVirtual and arity. NO defaults:
                                                                                                                                                                                                  !   a STRING parameter cannot carry one,
                                                                                                                                                                                                  !   and Clarion requires every defaulted
                                                                                                                                                                                                  !   parameter to follow the undefaulted
                                                                                                                                                                                                  !   ones, so none of them carries one.
                                                                                                                                                                                                  !   BuildTypeRegistry is the only
                                                                                                                                                                                                  !   caller and passes all ten.
StructKind             Procedure(STRING pKwU),BYTE,virtual                              ! GROUP/QUEUE/CLASS/RECORD -> vs:tk*; 0 = not a structure keyword
                    END
