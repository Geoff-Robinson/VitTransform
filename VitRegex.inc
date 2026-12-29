!===============================================================================
! VitRegex.inc - Powerful Regular Expression Engine for Clarion
!
! Copyright (c) 2026 Geoff Robinson (vitessegr AT gmail DOT com)
!
! written with some assistance from Claude and Gemini
!
! released under The MIT License (MIT)
!
! Permission is hereby granted, free of charge, to any person obtaining a copy
! of this software and associated documentation files (the "Software"), to deal
! in the Software without restriction, including without limitation the rights
! to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
! copies of the Software, and to permit persons to whom the Software is
! furnished to do so, subject to the following conditions:
!
! The above copyright notice and this permission notice shall be included in
! all copies or substantial portions of the Software.
!
! THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
! IMPLIED, INCLUDING BUT not LIMITED to THE WARRANTIES OF MERCHANTABILITY,
! FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL
! THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
! LIABILITY, WHETHER IN AN ACTION of CONTRACT, TORT OR OTHERWISE, ARISING
! FROM, OUT of OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
! IN THE SOFTWARE.
!
!===============================================================================
! requires Capesoft's StringTheory
!===============================================================================
! 2026-12-28 version 1.22 - see version history in clw file or docs
!===============================================================================
!
! QUEUE INDEXING CONVENTIONS
! --------------------------
! matchGroups Queue:
!   Position [1] = Group 0 (the full/complete match)
!   Position [2] = Group 1 (first capturing group)
!   Position [3] = Group 2 (second capturing group)
!   etc.
!
! groupNames Queue (StringTheory lines):
!   Line [1] = Name for Group 1 (not Group 0 - Group 0 has no name)
!   Line [2] = Name for Group 2
!   Line [3] = Name for Group 3
!   etc.
!   Note: Padded with empty lines to maintain alignment with groupID
!
! IMPORTANT: When accessing groups:
!   - GetGroup(0) retrieves full match from matchGroups[1]
!   - GetGroup(1) retrieves group 1 from matchGroups[2]
!   - Named group lookup: groupNames[groupID] gives name for that groupID
!
!===============================================================================

!-------------------------------------------------------------------------------
! tryMatch internal flags - 6 booleans packed into one byte
!   bit 0  TM_matched       : backreference memory compare succeeded
!   bit 1  TM_assertionOk   : lookahead/lookbehind assertion passed
!   bit 2  TM_qIsLazy       : quantifier on current token/group is lazy
!   bit 3  TM_qIsAtomic     : quantifier on current token/group is possessive
!   bit 4  TM_retVal        : saved return value from recursive tryMatch call
!   bit 5  TM_isAtomicGroup : opening group token itself is (?>...)
!
!   TM_atomicOrLazy : combined mask used in the Strategy 1/2/3 guard conditions
!                     tests qIsAtomic | isAtomicGroup | qIsLazy in one band()
!-------------------------------------------------------------------------------
tM_matched        equate(01h)                                                         ! bit 0
tM_assertionOk    equate(02h)                                                         ! bit 1
tM_qIsLazy        equate(04h)                                                         ! bit 2
tM_qIsAtomic      equate(08h)                                                         ! bit 3
tM_retVal         equate(10h)                                                         ! bit 4
tM_isAtomicGroup  equate(20h)                                                         ! bit 5
tM_atomicOrLazy   equate(2Ch)                                                         ! bits 2|3|5  (qIsLazy | qIsAtomic | isAtomicGroup)
tM_chained        equate(40h)                                                         ! bit 6  (single tokens are being matched one after another in this call)

!-------------------------------------------------------------------------------
! patternQType - Compiled Pattern Storage
!-------------------------------------------------------------------------------
! Stores the tokenized/compiled representation of the regex pattern.
! Each token represents one element of the regex (literal, quantifier, group, etc.)
!-------------------------------------------------------------------------------
patternQType       queue,type
tokenType           string(1)                                                         ! Single character token type identifier (see TOKEN TYPES below)
value               &StringTheory                                                     ! The actual value/content of this token
quantMin            long                                                              ! Minimum repetitions for quantifiers (default 1)
quantMax            long                                                              ! Maximum repetitions for quantifiers (-1 = infinite, default 1)
isLazy              bool                                                              ! true if quantifier is lazy (*?, +?, ??, {{n,m}?)
groupID             long                                                              ! Capturing group ID (0 = non-capturing, >0 = capturing group number)
noCase              bool                                                              ! true if (?i) mode active when this token compiled
isAtomic            bool                                                              ! true if possessive quantifier (*+, ++, ?+, {{n,m}+) or atomic group (?>)
linkIndex           long                                                              ! Index of matching bracket or end of alternation
bitmap              string(32)                                                        ! bitmap for character classes - has 256 bits
nextAltIndex        long
capFirst            long                                                              ! on an opening bracket or a lookaround: the first capturing group inside it (0 = none)
capLast             long                                                              ! ... and the last one
setsAt              long                                                              ! on a lookbehind: the place in lbSets of its table of character sets
closeGroupID        long                                                              ! on a closing bracket: the number of the capturing group it closes (0 = that group captures nothing); on a backreference: the number of the group it means
oneWay              byte                                                              ! on an opening bracket: can each repetition of the group match in one way only? (0 = not asked yet, 1 = yes, 2 = no)
minLen              long
maxLen              long
tokenDotAll         bool                                                              ! true if (?s) dotall mode active when this token compiled
tokenMultiLine      bool                                                              ! true if (?m) multiline mode active when this token compiled
nextPlain           byte                                                              ! true if the token after this one is a single token without a quantifier that takes text (a literal, a class, \d ...)
nextSetKnown        byte                                                              ! not 0 if the next character of the text is known to be read by single tokens only (a literal, a class, \d ...): the number of tokens up to the one that is not optional
nextSet             string(32)                                                        !   and the characters they can begin with (256 bits)
endNext             byte                                                              ! 1 on a backreference: $ (not multiline), \Z or \z comes straight after it; 2 on another token: it is the X+ of (X+)\1$ (see sameTwiceToEnd)
altNext             long                                                              ! the | that ends the alternative this token begins (0 = it is not the first token of an alternative, or no | follows at its level)
altSame             long                                                              ! on the first token of an alternative, in a list of alternatives that each begin with a literal: the | before the next alternative that begins with the same character (-1 = there is none, 0 = not in such a list)
altTab              long                                                              ! ... and on the first token of the first alternative of the list: the place of the list's table in altTabs
                   end

!-------------------------------------------------------------------------------
! TOKEN TYPES (tokenType field values):
!-------------------------------------------------------------------------------
! 'L' = Literal character (e.g., 'a', 'b', '1', etc.)
! 'A' = Any character (.) - matches any char except newline (unless dotAll mode); \N is this too, never in dotAll mode
! 'D' = Digit (\d) - matches [0-9]
! 'W' = Word character (\w) - matches [a-zA-Z0-9_]
! 'S' = Whitespace (\s) - matches space, tab, CR, LF
! 'H' = Horizontal whitespace (\h) - matches space, tab, non-breaking space
! 'I' = Vertical whitespace (\v) - matches LF, VT, FF, CR
! 'U' = Line end (\R) - matches CR LF as one, or a single CR or LF
! 'X' = Non-digit (\D) - matches anything except [0-9]
! 'Y' = Non-word character (\W) - matches anything except [a-zA-Z0-9_]
! 'Z' = Non-whitespace (\S) - matches anything except whitespace
! 'C' = Character class ([...]) - value contains the class definition; \H and \V are this too
! 'G' = Group delimiter - value is '(' or ')'
! 'Q' = Assertion (lookahead/lookbehind) - value indicates type ('=', '!', '<<=', '<<!')
! 'R' = Backreference (\1-\9 or \k<<name>) - value is the group number to reference
! 'N' = Start anchor (^)
! 'E' = End anchor ($)
! 'B' = Word boundary (\b)
! 'V' = Non-word boundary (\B)
! 'O' = Alternation operator (|)
! 'K' = \K reset match start - zero-width, resets where the match is reported to start
! 'P' = Absolute start anchor (\A) - matches ONLY at position 1; ignores (?m) multiline mode entirely
! 'T' = Absolute end anchor (\z) - matches ONLY at absolute end of string; no exceptions, ignores (?m)
! 'J' = End-or-before-final-newline anchor (\Z) - like \z but also matches just before a trailing \n, \r or \r\n
! 'F' = Contiguous/previous-match-end anchor (\G) - matches only at gAnchorPos (set to pStart per findPos call)
!-------------------------------------------------------------------------------

!-------------------------------------------------------------------------------
! matchGroupQType - Match Group Results
!-------------------------------------------------------------------------------
! Stores the start/end positions for each captured group in a successful match.
! Position [1] is always Group 0 (full match).
! Position [2] is Group 1, etc.
!-------------------------------------------------------------------------------
matchGroupQType queue,type
startPos          long             ! Starting position in text (1-based, 0 = not matched)
endPos            long             ! Ending position in text (inclusive)
groupID           long             ! The group ID this entry represents (0 = full match)
                end

!-------------------------------------------------------------------------------
! The stack for nested groups
!-------------------------------------------------------------------------------
! The fields of one entry of the stack that tracks nested group state for backtracking.
! Pushed when entering a repeated group, popped when exiting successfully
! (a group matched once, or an optional one, needs no entry: see openAddr).
! Restored on backtrack failures. The entries are kept in memory (see stackAddr), with these fields in this order:
!   groupID          long  Which group this stack entry belongs to
!   startTextPos     long  Text position where this group started matching
!   startPatternPos  long  Pattern position of the opening '('
!   remainingIters   long  Strategy 3: iterations remaining for {n} exact repeats
!   iterDone         long  Strategy 4: repetitions of the group complete before the one this entry is for
!   flowThrough      byte  Strategy 4: true for an entry of a repeated group matched by flow-through
!-------------------------------------------------------------------------------

!-------------------------------------------------------------------------------
! stPoolQType - StringTheory Object Pool
!-------------------------------------------------------------------------------
! Memory optimisation: reuses StringTheory objects instead of constantly
! allocating/deallocating them during pattern compilation.
!-------------------------------------------------------------------------------
stPoolQType      queue,type
st                &StringTheory                                                       ! Pooled StringTheory object
                 end

!===============================================================================
!===============================================================================
! VitRegex CLASS - Main Regular Expression Engine
!===============================================================================
!===============================================================================
vitRegex         CLASS,TYPE,MODULE('VitRegex.clw'),LINK('VitRegex.clw',StringTheoryLinkMode),DLL(StringTheoryDLLMode)

!-------------------------------------------------------------------------------
! Class Data Members
!-------------------------------------------------------------------------------
patterns            &patternQType                                                     ! Compiled pattern tokens
matchGroups         &matchGroupQType                                                  ! Captured group results (matchGroups[1]=Group 0, [2]=Group 1, etc.)
stPool              &stPoolQType                                                      ! Object pool for StringTheory instances
compiledPattern     &StringTheory                                                     ! The original regex pattern that was compiled
lastError           &StringTheory                                                     ! Last error message from compilation or matching
stTmp               &StringTheory                                                     ! Temporary StringTheory for internal use
groupNames          &StringTheory                                                     ! Named groups storage (uses lines queue: [1]=name for Group 1, [2]=Group 2, etc.)
passedText          &StringTheory                                                     ! Copy of haystack text passed to findPos by string value
lowerText           &StringTheory                                                     ! Lowercased copy of haystack - allocated by matchAll for the duration of its loop
matchedText         &string                                                           ! Reference to the text that was matched (for backreferences)
posArray            &VitDynaLong                                                      ! dynamic array of position longs
capArray            &VitDynaLong                                                      ! the captures of the groups inside a group matched one repetition at a time
capNow              &VitDynaLong                                                      ! the captures while a search runs (see capAddr), and behind them where each group matched once began (see openAddr)
stackMem            &VitDynaLong                                                      ! the stack of the repeated groups that are open (see stackAddr)
capTop              long                                                              ! the last place of capArray in use
capAddr             long                                                              ! while a search runs the captures are kept in memory, not in matchGroups: the start of group n is the long at capAddr + 8 * n,
                                                                                      !   its end the long 4 further on (group 0 = the whole match). tryMatch puts them into matchGroups when the whole pattern has matched
capCount            long                                                              ! records(matchGroups) when the search began: the groups, and one for the whole match
openAddr            long                                                              ! where each capturing group that is matched once, or optional, began: the long at openAddr + 4 * n (set by its opening bracket for its closing bracket)
lastToken           long                                                              ! records(patterns) when the search began
stackAddr           long                                                              ! the stack of the repeated groups: entry n is six longs at stackAddr + 24 * n - the group, where this repetition began, the opening bracket,
                                                                                      !   the repetitions an exact count still needs, the repetitions complete, and 1 for a group matched by flow-through
stackTop            long                                                              ! the entries on it
stackMax            long                                                              ! the entries stackMem has room for
lowerTextNeeded     bool                                                              ! true if matchAll, split and replace make a lowercased copy of the text (set at compile time)
compilerRetCode     bool                                                              ! Last compilation result (true = success)
groupCounter        long                                                              ! Counter for assigning group IDs during compilation
noCase              bool                                                              ! Global case-insensitive mode flag (set by (?i))
multiLine           bool                                                              ! Multiline mode flag (set by (?m)) - ^ and $ match line boundaries
dotAll              bool                                                              ! DotAll mode flag (set by (?s)) - . matches newlines
extendedMode        bool                                                              ! Extended mode flag (set by (?x)) - ignore whitespace and allow comments
isPureLiteral       bool                                                              ! Pattern is just a simple literal string
kAnchorPos          long                                                              ! position set by \K (0 = not used)
limitFallbacks      long                                                              ! counts the times a repeated group was matched one repetition at a time because a limit was reached
limitWarned         byte                                                              ! the warning this search has to leave in lastError: 0 = none, 1 = maxRecursionDepth, 2 = maxFlowSteps
nestedFallbacks     long                                                              ! the groups that met a limit at the place being tried
keepWarning         bool                                                              ! set by matchAll, split and replace: the next search keeps the limit message of the one before
maxRecursionDepth   long(3500)                                                        ! limit recursion depth to protect against pathological or untrusted regex patterns with catastrophic backtracking etc
                                                                                      !   note: you can alter the depth in code if you think a higher or lower limit is required
recursionExceeded   bool                                                              ! this flag is set to true when the depth or maxMatchSteps has been exceeded - the searching stops and returns failed to match
matchAttemptStart   long                                                              ! text position where current findPos attempt started
gAnchorPos          long                                                              ! position for \G anchor - set by findPos to pStart each call; in matchAll
                                                                                      !   this naturally advances because each successive findPos call passes
                                                                                      !   the previous match end as pStart, so \G enforces contiguous matching
reqdTok1Pos         long                                                              ! start position of first found required token
flowSteps           long                                                              ! repetitions of repeated groups closed (by backtracking into them) at the place being tried
flowStepsExceeded   bool                                                              ! set when a search passed maxFlowSteps at one place: from there it matched repeated groups one repetition at a time, and a match may have been missed (lastError says so too)
maxFlowSteps        long(100000)                                                      ! past this many at one place, for the rest of that search repeated groups are matched one repetition after another without
                                                                                      !   looking back into a repetition (as before 1.19) - protects against patterns such as (a+)+$
                                                                                      !   note: you can alter it in code, as maxRecursionDepth
matchSteps          long                                                              ! the steps (calls of tryMatch) made at the place being tried
maxMatchSteps       long(10000000)                                                    ! past this many steps at one place the search stops: recursionExceeded is set and lastError says why
                                                                                      !   - protects against patterns such as (?:a|a){30}b that backtrack for ever outside a repeated group
                                                                                      !   note: you can alter it in code, as maxRecursionDepth
maxSearchTime       long                                                              ! the longest time one call may take, in hundredths of a second (0 = no limit, the default). Past it the search stops:
                                                                                      !   searchTimedOut and recursionExceeded are set and lastError says why. matchAll, split and replace count their
                                                                                      !   searches together
searchTimedOut      bool                                                              ! the last search was stopped by maxSearchTime
textHeld            bool                                                              ! replace is at work: its text is still there (see textThere)
searchStart         long                                                              ! the tick count when the call began (used with maxSearchTime)
timeSteps           long                                                              ! the steps since then: the clock is read once in 256
traceMaxChars       long                                                              ! debug version: the trace lines that show the text show only this many characters of it (0 = all, the default)
possessiveOpen      long                                                              ! the opening bracket of a group X{n,m}+ (n > 1) while it is matched as the greedy X{n,m} inside its atomic limit
lastRepStart        long                                                              ! ... and, when that call has matched its first n repetitions, where the n-th of them began
slowSearch          bool                                                              ! this search has used a hundredth of maxMatchSteps at one place while groups met the depth limit (see limitFallback)
lookbehindPatEnd    long                                                              ! while the contents of a lookbehind are matched: the pattern position of their last token (0 = not in one)
lookbehindEnd       long                                                              ! ... and the text position they must end at
lbSets              &StringTheory                                                     ! a table of 258 bytes for each lookbehind: bit 1 = a character its text can hold, 2 = can start with, 4 = can end with
flowMemo            &VitDynaLong                                                      ! places where a repeated group is known to fail, while a search runs: see knownFail
flowMemoStamp       long                                                              ! ... the number of this search
flowMemoFrom        long                                                              ! ... limitFallbacks when the attempt began: nothing is noted once it has changed
chainStamp          long                                                              ! ... the search in which ends of a group matched one repetition at a time were noted
memoValid           bool                                                              ! ... true when findPos calls tryMatch, false when a program does
plainSearch         bool                                                              ! the pattern has a recursion or a condition on a group: it is searched without any of the shortcuts below
callAt              long                                                              ! while a search runs: the place in capArray of the innermost recursion that is open (0 = none), see the M arm of tryMatch
codePage            long                                                              ! the Windows code page of the text, for \p{..}: 0 = the one Windows uses (set it before the pattern is compiled)
pageCompiled        long                                                              ! ... the one the pattern was compiled with
newPattern          &StringTheory                                                     ! a pattern with \Q..\E or \cX is written in another way first: see rewritePattern
rewriting           bool                                                              ! ... while that is done
again               bool                                                              ! ... the pattern in newPattern is to be compiled
noBackref           bool                                                              ! the pattern has no backreference (set at compile time)
!-------------------------------------------------------------------------------
! Optimisation Properties
!-------------------------------------------------------------------------------
literalPrefix       &StringTheory                                                     ! The literal string to search for at START of pattern
literalPrefixNoCase bool                                                              ! Is prefix case-insensitive?
literalSuffix       &StringTheory                                                     ! Literal string at end of pattern
literalSuffixNoCase bool                                                              ! Is suffix case-insensitive?
requiredToken       &StringTheory                                                     ! A literal string that MUST exist somewhere in the pattern.  Note we use the lines queue.
requiredTokenNoCase bool,dim(10)                                                      ! Is required token N case-insensitive? (Array of 10) Note: collects literal strings that must exist
                                                                                      !  somewhere in the text for a match to be possible. The engine uses this to do a fast pre-scan
                                                                                      !  rejection before calling tryMatch. In practice, finding 2 or 3 required tokens is already a great
                                                                                      !  optimisation, and finding even 5 would be exceptional. (have reduced to 10 but could go lower)
minMatchLength      long                                                              ! Minimum possible match length (characters)
hasTopAlternation   bool                                                              ! True if the pattern has a | outside every group
firstCharSet        string(32)                                                        ! Bitmap of characters that can start a match (256 bits)
hasFirstCharSet     bool                                                              ! True if firstCharSet was successfully calculated
leadRunMap          string(256)                                                       ! For each character the number of the leading repeated token it belongs to (0 = none), when hasLeadRun: see analyseLeadRun
leadRepMask         string(256)                                                       ! For each character the tokens of a leading repeated group that can take it (bit 0 = the first), when leadRepTokens
leadRepMin          long,dim(8)                                                       ! ... the least and the most characters each of those tokens takes (-1 = no limit)
leadRepMax          long,dim(8)
leadRepTokens       long                                                              ! ... and how many they are (0 = the pattern does not start with such a group): see analyseLeadRun
leadRepPos          long                                                              ! In a search: a place where a leading repeated group is known not to match (0 = none)
hasLeadRun          bool                                                              ! True if findPos can pass over places after a failed attempt: see analyseLeadRun
leadRunAfterText    bool                                                              ! ... but only after an attempt at a place where the literal prefix stands (the run follows fixed text, as in a\w+\d)
prefixAt            long                                                              ! The token that the literal prefix starts with: 1, or more after \b, (?m)^, \K or a lookaround
behindText          &StringTheory                                                     ! Fixed text that stands right before every match: the pattern starts with a lookbehind that ends with it
behindTextNoCase    bool                                                              ! Is that text case-insensitive?
mustEnd             bool                                                              ! True if a match can only end at the end of the text or before its last line end: see analyseEndBound
endMaxLen           long                                                              ! ... the most characters such a match can hold (-1 = no limit)
endMapKnown         bool                                                              ! ... whether some character can stand in no match
endMap              string(256)                                                       ! ... and for each character chr(1) when some token of the pattern can take it
altTabs             &StringTheory                                                     ! a table of 256 longs for each list of alternatives that each begin with a literal: for each character the first token of the first alternative that begins with it (0 = none)

!-------------------------------------------------------------------------------
! Lifecycle Methods
!-------------------------------------------------------------------------------
construct             Procedure()                                                     ! Constructor - initializes all queues and objects
destruct              Procedure()                                                     ! Destructor - cleans up all allocated memory
start                 Procedure()                                                     ! Resets all state for a new pattern compilation

!-------------------------------------------------------------------------------
! Compilation Methods
!-------------------------------------------------------------------------------
compileRegex          Procedure(*string pattern), bool, proc                          ! Compiles a regex pattern into internal token format
compileRegex          Procedure(string pattern),  bool, proc                          ! Overload for value parameter
compileRegex          Procedure(StringTheory pattern), bool, proc                     ! Overload for StringTheory parameter

!-------------------------------------------------------------------------------
! Internal Compilation Support
!-------------------------------------------------------------------------------
rewritePattern           Procedure(*string pRegex), bool, private                     ! compiles a pattern with \Q..\E, \E or \cX
freePatterns             Procedure()                                                  ! Releases all pattern tokens and returns StringTheory objects to pool
simplifyGroups           Procedure()                                                  ! Post-compile: takes out the brackets of groups that do nothing and joins literals that stand side by side
linkPatterns             Procedure()                                                  ! Post-compile: Pre-calculates jumps for brackets and alternation
analyseLiteralPrefix     Procedure()                                                  ! Analyses pattern for literal prefix optimisation
analyseLiteralSuffix     Procedure()                                                  ! Analyses pattern for literal suffix
analyseRequiredToken     Procedure()                                                  ! Analyses pattern for any required literal anywhere
analyseMinLength         Procedure()                                                  ! Calculates minimum match length
analyseFirstCharSet      Procedure()                                                  ! Calculates first character set bitmap
analyseLeadRun           Procedure()                                                  ! Notes what findPos can pass over after a failed attempt
leadSkip                 Procedure(*string pText, long pPos), long                    ! The last place after a failed attempt that cannot start a match either
analyseBehindText        Procedure()                                                  ! Notes the fixed text that a lookbehind at the start of the pattern ends with
analyseEndBound          Procedure()                                                  ! Notes whether a match can only end at the end of the text, and what it can hold
endStart                 Procedure(*string pText, long pStart, long pLen, bool pScan), long ! The first place where such a match can start
mergeTokenFirstChars     Procedure(*string pTarget), bool                             ! helper: OR current token's first-char bits into pTarget (32-byte bitmap)
analyseNextTokens        Procedure()                                                  ! notes on each token what the token after it is, for tryMatch
lookbehindCharSet        Procedure(long pStart, long pEnd, *string pTarget)           ! the characters that the contents of a lookbehind can hold
lookbehindLastSet        Procedure(long pStart, long pEnd, *string pTarget), long     ! ... and those they can end with: 0 = not known, 1 = known, 2 = the contents can be empty
lookbehindFirstSet       Procedure(long pStart, long pEnd, *string pTarget), long     ! ... and those they can start with: the same answers
lookbehindFirstCount     Procedure(long pOpen, long pClose)                           ! a first token of the lookbehind that may repeat is given its least count
lookbehindSets           Procedure(long pOpen, long pClose)                           ! makes the table of the three sets for the lookbehind between pOpen and pClose
scanForAlternation       Procedure(long pStartPos, long pEndPos=0), bool              ! scan pattern for top-level alternations - returns true/false
                                                                                      ! pEndPos=0 means scan to end of patterns
isOneWayRepeat           Procedure(long pOpen, long pClose), bool                     ! can every repetition of this group match in one way only?
startChars               Procedure(long pFrom, long pTo, *string pSet), bool          ! the characters that the tokens from pFrom on can start with
repeatStarts            Procedure(long pOpen, long pClose, *string pSet), bool        ! the characters that a repetition of a group can start with
backrefIndex             Procedure(), long                                            ! the place in matchGroups of the group a backreference stands for
initialiseMatchGroups    Procedure()                                                  ! Resets match group positions (keeps groupID intact)
storeMatchGroups         Procedure()                                                  ! puts the captures of the search into matchGroups (tryMatch calls it at the end of the whole pattern)
pushGroup                Procedure(long pGroupID, long pTextPos, long pPatternPos, long pIters, long pDone, long pFlow) ! a new entry on the stack of the repeated groups
knownFail                Procedure(long pClose, long pTextPos, long pPatternEnd, long pCount, bool pNote), bool, proc ! notes a failure of a repeated group, or asks for one
analyseSubPatternLengths Procedure(long pStart, long pEnd, *long pMin, *long pMax)
analyseAltLists          Procedure()                                                  ! finds the lists of alternatives that each begin with a literal, as cat|dog|cow (tryMatch then tries only those that begin with the character in the text)
firstChars               Procedure(long pFrom, long pTo, *string pSet, long pLevel), long ! the characters a match of these tokens can begin with, groups inside groups followed: 1 = known, 2 = and they can match nothing, 0 = not known

!-------------------------------------------------------------------------------
! Matching Methods
!-------------------------------------------------------------------------------
! All findPos methods return the 1-based position where the match was found (0 = no match)
!-------------------------------------------------------------------------------
findPos               Procedure(StringTheory pSt, string pRegex,  long pStart), long, proc ! Compile pattern and match
findPos               Procedure(StringTheory pSt, *string pRegex, long pStart), long, proc ! Overload
findPos               Procedure(StringTheory pSt, StringTheory pRegex, long pStart=1), long, proc ! Overload
findPos               Procedure(StringTheory pSt, long pStart=1), long, proc          ! Match using pre-compiled pattern
findPos               Procedure(string pText,  long pStart=1), long, proc             ! Match string using pre-compiled pattern
findPos               Procedure(string pText, string pRegex, long pStart), long, proc
! the following one does the actual work
findPos               Procedure(*string pText, long pStart=1), long, proc             ! Match string using pre-compiled pattern

!-------------------------------------------------------------------------------
! Match Methods
!-------------------------------------------------------------------------------
! The following methods return the matched text or '' if no match
!-------------------------------------------------------------------------------
match        Procedure(StringTheory pSt, string pRegex, long pStart),string
match        Procedure(StringTheory pSt, *string pRegex, long pStart),string
match        Procedure(StringTheory pSt, StringTheory pRegex, long pStart),string
match        Procedure(StringTheory pSt, long pStart=1),string
match        Procedure(string  pText, long pStart=1),string
match        Procedure(string  pText, string pRegex, long pStart),string
! the following one does the actual work
match        Procedure(*string pText, long pStart=1),string

!-------------------------------------------------------------------------------
! MatchPosition Methods
!-------------------------------------------------------------------------------
! The following methods return the start and end positions of the match.
! RETURNS the matched text and sets position parameters.
! pStart is both IN (search start) and OUT (match start position).
! pEnd is OUT only (match end position).
! Sets pStart=0 and pEnd=0 if no match found.
!-------------------------------------------------------------------------------
matchPositions        Procedure(StringTheory pSt, string pRegex, *long pStart, *long pEnd),string
matchPositions        Procedure(StringTheory pSt, *string pRegex, *long pStart, *long pEnd),string
matchPositions        Procedure(StringTheory pSt, StringTheory pRegex, *long pStart, *long pEnd),string
matchPositions        Procedure(StringTheory pSt, *long pStart, *long pEnd),string
matchPositions        Procedure(string  pText, *long pStart, *long pEnd),string
! the following one does the actual work
matchPositions        Procedure(*string pText, *long pStart, *long pEnd),string

!-------------------------------------------------------------------------------
! MatchAll Methods
!-------------------------------------------------------------------------------
! Finds ALL occurrences of the pattern in the text.
! Results are stored in pText's lines queue.
! Returns the number of matches found.
!
! pPositions mode:
!   false (default) = stores matched text strings
!   true = stores position pairs (startPos, endPos)
!
! pGroup:
!   can pass digits
!     0 = return full matches (Group 0)
!     N = return only Group N captures
!   or a group Name
!     if passing a group name it will be converted internally to a group number
!-------------------------------------------------------------------------------
!-------------------------------------------------------------------------------
! matchAll versions using precompiled regex:
matchAll              Procedure(StringTheory pText),long,proc
matchAll              Procedure(StringTheory pText, long pStart),long,proc
matchAll              Procedure(StringTheory pText, long pStart=1, bool pPositions),long,proc

! matchAll versions specifying the regex - these will compile the regex (if necessary) first
matchAllRegex         Procedure(StringTheory pText, StringTheory pRegex),long,proc
matchAllRegex         Procedure(StringTheory pText, StringTheory pRegex, long pStart),long,proc
matchAllRegex         Procedure(StringTheory pText, StringTheory pRegex, long pStart=1, bool pPositions),long,proc
matchAllRegex         Procedure(StringTheory pText, StringTheory pRegex, long pStart=1, bool pPositions=false, string pGroup),long,proc

matchAllRegex         Procedure(StringTheory pText, string pRegex),long,proc
matchAllRegex         Procedure(StringTheory pText, string pRegex, long pStart),long,proc
matchAllRegex         Procedure(StringTheory pText, string pRegex, long pStart=1, bool pPositions),long,proc
matchAllRegex         Procedure(StringTheory pText, string pRegex, long pStart=1, bool pPositions=false, string pGroup),long,proc

matchAllRegex         Procedure(StringTheory pText, *string pRegex),long,proc
matchAllRegex         Procedure(StringTheory pText, *string pRegex, long pStart),long,proc
matchAllRegex         Procedure(StringTheory pText, *string pRegex, long pStart=1, bool pPositions),long,proc
matchAllRegex         Procedure(StringTheory pText, *string pRegex, long pStart=1, bool pPositions=false, string pGroup),long,proc

! the following one does the actual work:
matchAll              Procedure(StringTheory pText, long pStart=1, bool pPositions=false, string pGroup),long,proc

!-------------------------------------------------------------------------------
! TryMatch - Core Matching Engine (RECURSIVE)
!-------------------------------------------------------------------------------
! tryMatch is the beating heart of the regex engine. It uses recursive backtracking
! to try all possible match paths until it finds a match or exhausts all options.
!
! ALGORITHM OVERVIEW:
! 1. Check if we've reached the end of pattern (success case)
! 2. Get current pattern token
! 3. Handle special cases:
!    - Zero-width assertions (lookahead/lookbehind)
!    - Groups (opening/closing brackets)
!    - Backreferences
!    - Alternation
! 4. Handle quantifiers (greedy, lazy, possessive)
! 5. Handle simple matches (literals, character classes, anchors)
! 6. On failure, try next alternation branch (if available)
!-------------------------------------------------------------------------------
tryMatch              Procedure(*string pText, long textPos, long patternPos=1, long patternEnd=0, long depth=0, long startMatchIdx=0, long textEnd=0), bool

!-------------------------------------------------------------------------------
! Split Methods
!-------------------------------------------------------------------------------
! Splits text on regex pattern matches, returning the text BETWEEN matches.
! Results are stored in pText's lines queue.
! Returns the number of parts found.
!
! EXAMPLE:
!   text.setValue('apple,banana,cherry')
!   regex.split(text, ',', 1)
!   ! Result: text.lines contains ['apple', 'banana', 'cherry']
!   !         mind you, for a simple split like that you could just use the standard st.split
!   !         so save VitRegex.split for more complex boundaries
!
!   text.setValue('one123two456three')
!   regex.split(text, '\d+', 1)
!   ! Result: text.lines contains ['one', 'two', 'three']
!
!-------------------------------------------------------------------------------
split                 Procedure(StringTheory pText, string pRegex, long pStart), long, proc
split                 Procedure(StringTheory pText, *string pRegex, long pStart), long, proc
split                 Procedure(StringTheory pText, StringTheory pRegex, long pStart=1), long, proc
! the following one does the actual work
split                 Procedure(StringTheory pText, long pStart=1), long, proc        ! uses precompiled regex

!-------------------------------------------------------------------------------
! Group Access Methods
!-------------------------------------------------------------------------------
! REMEMBER THE INDEXING:
!   GetGroup(0) returns the full match (stored in matchGroups[1])
!   GetGroup(1) returns first group    (stored in matchGroups[2])
!   GetGroup(N) returns Nth group      (stored in matchGroups[N+1])
!-------------------------------------------------------------------------------
getGroupIndex         Procedure(string pName), long                                   ! Returns group number for a named group (0 if not found)
getGroupIndex         Procedure(*string pName), long                                  ! Overload
getGroup              Procedure(long pIndex),string                                   ! Returns captured text for group N (0-based index)

getNamedGroup         Procedure(*string pName), string                                ! Returns captured text for named group
getNamedGroup         Procedure(string pName), string                                 ! Overload
getNamedGroup         Procedure(StringTheory pName), string                           ! Overload

!-------------------------------------------------------------------------------
! Replace Methods
!-------------------------------------------------------------------------------
! Replaces all matches in pText with pReplacement string.
! Replacement can include:
!   $0 or $& = full match
!   $1-$9 or higher = captured groups
!   ${name} = named groups
! Returns the number of replacements made.
!-------------------------------------------------------------------------------
replace               Procedure(StringTheory pText, string pRegex,  string pReplacement, long pStart), long, proc
replace               Procedure(StringTheory pText, *string pRegex, string pReplacement, long pStart), long, proc
replace               Procedure(StringTheory pText, StringTheory pRegex, string pReplacement, long pStart=1), long, proc
! the following one does the actual work
replace               Procedure(StringTheory pText, string pReplacement, long pStart=1), long, proc ! uses precompiled regex

!-------------------------------------------------------------------------------
! Character Classification Methods
!-------------------------------------------------------------------------------
! These implement the character class checks for escape sequences
!-------------------------------------------------------------------------------
!isDigit                 Procedure(string pChar),bool             ! \d - matches [0-9]
isWordChar              Procedure(string pChar),bool                                  ! \w - matches [a-zA-Z0-9_]
!isWhiteSpace            Procedure(string pChar),bool             ! \s - matches space, tab, CR, LF
!isHorizontalWhitespace  Procedure(string pChar),bool             ! \h - matches space, tab, non-breaking space
isVerticalWhitespace    Procedure(string pChar),bool                                  ! \v - matches LF, VT, FF, CR

!-------------------------------------------------------------------------------
! Pattern Matching Support
!-------------------------------------------------------------------------------
checkChar             Procedure(string pChar, string pTokenType, *StringTheory pTokenValue, bool pNoCase, bool pDotAll),BOOL
checkLineBreak        Procedure(*string pText, long pPos, long pLen),long             ! returns 0 or 1 (cr or lf) or 2 (crlf)
isEndOrFinalBreak     Procedure(*string pText, long pPos, long pLen),bool             ! true at the end of the text or just before a line end that ends it
timeIsUp              Procedure(),bool                                                ! true when the call has taken longer than maxSearchTime: the search then stops
sameTwiceToEnd        Procedure(long pPos),bool                                       ! is this token the X+ of (X+)\1$ ?
endFollows            Procedure(long pPos),bool                                       ! does the end of the text come straight after this token?
textThere             Procedure(long pFrom, long pTo),bool                            ! can these places of the text searched last still be read?
traceCut              Procedure(*string pText),string                                 ! the text, or its first traceMaxChars characters: for the trace lines
traceEnd              Procedure(long pFrom, long pTo),long                            ! the last place of a matched text to show in a trace line

!-------------------------------------------------------------------------------
! Pattern Navigation Helpers
!-------------------------------------------------------------------------------
! These methods navigate through the compiled pattern structure
!-------------------------------------------------------------------------------
getNextAlt            Procedure(long pStart, long pEnd), long                         ! Finds next alternation (|) at same nesting level
getBranchAlt          Procedure(long pStart, long pEnd), long                         ! The same for the matcher: 0 unless pStart is the first token of its alternative

!-------------------------------------------------------------------------------
! Debugging and Utility
!-------------------------------------------------------------------------------
debugInfo             Procedure(StringTheory pSt, bool pTrace=true, bool pLog=true, <string pFileName>) ! Dumps pattern info

pad                   Procedure(StringTheory pText, long pLen),string                 ! Pads text to specified length
pad                   Procedure(string pText, long pLen),string                       ! Overload
pad                   Procedure(*string pText, long pLen),string                      ! Overload
timeStamp             Procedure(),string                                              ! Returns formatted timestamp string

!-------------------------------------------------------------------------------
! Object Pool Management
!-------------------------------------------------------------------------------
getStFromPool         Procedure(),*StringTheory                                       ! Gets a StringTheory object from pool (or creates new)
returnStToPool        Procedure(StringTheory pSt),*StringTheory                       ! Returns a StringTheory object to the pool, returns null
 end

!===============================================================================
!===============================================================================
! VitDynaLong CLASS - Dynamic long class
!   - used to replace queue in recursive tryMatch for ultimate speed
!===============================================================================
!===============================================================================
vitDynaLong   CLASS,TYPE,MODULE('VitRegex.clw'),LINK('VitRegex.clw',StringTheoryLinkMode),DLL(StringTheoryDLLMode)
!-------------------------------------------------------------------------------
! Class Data Members
!-------------------------------------------------------------------------------
intArraySt         &StringTheory                       ! string to hold array - each long is 4 bytes
!-------------------------------------------------------------------------------
! Class Methods
!-------------------------------------------------------------------------------
construct             Procedure()                      ! Constructor - initializes anything that needs it
destruct              Procedure()                      ! Destructor - cleans up all allocated memory
get                   Procedure(long pIdx),long        ! get long value
set                   Procedure(long pIdx,long pValue) ! set long value - expands array if necessary
 end
!===============================================================================