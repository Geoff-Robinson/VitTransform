!===============================================================================
! VitRegex.clw - Powerful Regular Expression Engine for Clarion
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
!
! 2026-12-28 version 1.22 - new functionality, optimisations and bug fixes.
!  Everything has tests: the suite now has 5,334 tests (3572 new).
!
!  New in patterns
!
!  Many patterns written for Perl, PCRE, .NET or Python now work as they are.
!  The manual has examples of each form (sections 3.5, 3.6 and 3.10 to 3.13).
!  - Recursion: a pattern can use itself, or one of its groups, again.
!    '\((?:[^()]++|(?R))*+\)' finds a pair of brackets with everything between
!    them, however deep other brackets are nested inside. '(?1)', '(?-1)' and
!    '(?+1)' call a group by number, '(?&name)', '(?P>name)' and '\g<name>' by
!    name.
!  - Conditions: '(?(1)yes|no)' goes on with 'yes' when group 1 took part in
!    the match, and with 'no' when it did not. A condition can also be a group
!    name, '(?(<name>)...)', a lookahead or lookbehind, '(?(?=\d)...)', or a
!    test for recursion, '(?(R)...)'.
!  - '(?(DEFINE)...)' holds groups that are only there to be called, so a long
!    pattern can be built from named parts.
!  - '\p{L}', '\p{Lu}', '\p{Greek}' and the like: letters, capitals, digits,
!    punctuation, currency signs or one script, also above character 127.
!    '\P{...}' is the opposite, and both work inside '[...]'. The code page is
!    that of Windows. Set the new property 'codePage' for a text in another
!    one.
!  - '\Q...\E': everything between the two is plain text, so '\Q(a+b)*2\E'
!    needs no other backslashes.
!  - '(?P<name>...)' and '(?'name'...)' are other ways to write a named group.
!    '(?P=name)', '\k{name}' and '\k'name'' refer to one.
!  - '\g1', '\g{1}', '\g{name}' and '\g{-1}' are backreferences. '\g{-1}' is
!    the last group that was opened before it.
!  - '\cA' to '\cZ' are the control characters 1 to 26.
!
!  Things that went wrong in 1.21
!  - A possessive group with a minimum of 2 or more now works inside a
!    lookbehind. '(?<=(?:a|ab){2}+)c' could match, or fail to match, in the
!    wrong place.
!  - A possessive group with a minimum of 2 or more, as in '^(?:a|ab|c){2,}+$',
!    works on a long text again. In 1.21 it could miss the match when the group
!    repeated more than about a thousand times. A simpler one such as
!    '^(?:a|b){2,}+$' found its match, but with a message that a limit was
!    reached; the message is gone.
!  - A negative lookahead or lookbehind that repeats a group with a '|' in it,
!    as in '^(?!"(?:[^"\\]|\\.)*"$)', works on a long text again when no two of
!    the alternatives can start with the same character. In 1.21 the search was
!    given up, with a message.
!  - 'matchAll()', 'split()' and 'replace()' keep the message in 'lastError'
!    when one of their searches reached a limit. In 1.21 a later search in the
!    same call could remove it, so nothing said that a match may have been
!    missed.
!  - A group that '{0}' removed no longer counts as a second group with the
!    same name: '(?<n>a){0}(?<n>b)' and '(?<n>a)(?<n>b){0}' compile.
!  - '${0000000001}' in a replacement is group 1. A number with many leading
!    zeros inserted nothing.
!
!  Searching
!  - When a search reaches 'maxRecursionDepth' it now stops at once and falls
!    back in the right place. Before, a group later in the pattern, or a
!    counted group inside a repeated one, could hide the limit. The result was
!    a wrong match or a missed one, with no message: '^(?:[a-z]|(?:\d\d){2})+$'
!    did not match 1,175 letters.
!  - '(?<=\R)' and '(?<!\R)' treat a CR LF as one line end. Before, '(?<=\R)'
!    matched between the two, so a replace could put text inside a line end.
!  - 'matchAll()' looks for a group name first, and then for a group number, as
!    'getNamedGroup()' does. A name that starts with a digit, such as '2a', was
!    taken as the number 2.
!  - A list with thousands of alternatives, as in '^(?:word1|word2|...)$',
!    finds all its words. Before, each alternative used one level of
!    'maxRecursionDepth', so words after about the 3,490th were missed, with a
!    message.
!  - Very large counts, as in '(?:[ab]{65536}){65535}', no longer go wrong when
!    the longest or shortest possible match is worked out.
!  - A counted group inside a group with an exact count, as in
!    '^(?:(?:\d\d,){4}\n){250}$', no longer becomes very slow and then misses
!    the match when a long text makes it reach 'maxRecursionDepth'.
!  - A repeated group no longer uses 'maxRecursionDepth' for its repetitions
!    when each of them can match in one way only. This covers '(?:\w+,)+',
!    '(?:[^\n]*\n)+' and '(?:(\d)|([a-z]))+', for example. A list of thousands
!    of fields or lines is matched without a message about the limit, also
!    inside a negative lookahead or lookbehind. The same holds when each
!    repetition ends with something that repeats and neither the next
!    repetition nor what follows can begin with one of its characters, as in
!    '^(?:\w+\s+)+end' or '^(?:"[^"]*" *)+$'.
!  - A search with no pattern compiled says so in 'lastError'. Before, it found
!    nothing and 'lastError' was empty. After a compile that failed, the
!    message of that compile stays, because it says what is wrong with the
!    pattern.
!  - 'matchAll()' reads a group number as 'replace()' does: leading zeros do
!    not count, so '0000000001' is group 1 and '00' is the whole match. When
!    the pattern has no group with the name or number asked for, 'lastError'
!    says so. Before, a wrong name looked the same as "nothing found".
!  - '${2}' where a group has the NAME '2' and took no part in the match
!    inserts nothing, and 'matchAll()' agrees. Before, 'replace()' then
!    inserted group number 2.
!  - 'split()' of a plain text such as a comma, and any search that is refused,
!    no longer keep the groups of the search before.
!  - 'replace()' keeps the encoding settings of the StringTheory it changes.
!    Before, they went back to the defaults.
!  - 'recursionExceeded', 'flowStepsExceeded' and the groups always speak of
!    the last search, also when that search was refused because its start was
!    0. The message about a start of 0, or about a limit, goes away with the
!    next search, whichever method makes it. Compiling another pattern clears
!    the two flags as well.
!  - 'getGroupIndex('')' returns 0. Before, it returned the first group without
!    a name.
!  - A lookahead or lookbehind that holds a repeated group and no capturing
!    group, as in 'a(?=(?:\w+,)+)x', no longer takes more memory at every place
!    of the text where it is tried. Before, the memory grew with the square of
!    the length of the text, so one search of a long text could use up the
!    memory of the program; the answers were right.
!  - A reference to a StringTheory that has no object (it is NULL, because
!    'NEW' was forgotten, for example) no longer ends the program when it is
!    given as the text or as the pattern. Nothing is found, and 'lastError'
!    says that the StringTheory is NULL.
!  - A repeated group round something that repeats itself, such as '(.*)+\d',
!    '(\w+)+\d' or '(a+)+[bc]', no longer runs into 'maxFlowSteps' on a short
!    text. Before, '(.*)+\d' found nothing in the 20 characters 'aa---1
!    AAAAAAaaaaaa', and 'lastError' said that a match may have been missed; now
!    it finds 'aa---1'. A way of matching that has failed at a place is not
!    tried there again. This does not hold for a pattern with a backreference,
!    a call or a condition, nor inside a lookahead, a lookbehind, or an atomic
!    or possessive group.
!  - 'matchAll()', 'split()' and 'replace()' take a CR LF as one line end when
!    they step over an empty match. Before, a pattern that can match nothing,
!    such as '.*' or 'x*', was matched once more between the CR and the LF, so
!    'replace()' of '.*' by '<$0>' wrote '<>' inside the line end. A match that
!    takes text is still found there.
!  - New property 'maxSearchTime': the longest time one call may take, in
!    hundredths of a second. It is 0, no limit, unless you set it. When the
!    time is up the search stops, 'searchTimedOut' and 'recursionExceeded' are
!    set, and 'lastError' says so. It is meant for patterns or texts that come
!    from outside. The searches of one 'matchAll()', 'split()' or 'replace()'
!    count together.
!  - A repeated group inside a repeated group, as in '(?:(a|b)+,)+;', no longer
!    leaves the warning "a match may have been missed" on a long text when
!    nothing can have been missed. The warning still comes when it could.
!  - The message for a start position below 1 says so. Before, it spoke of a
!    "zero start position" for a negative one too.
!  - 'getGroup()', 'getNamedGroup()' and 'debugInfo()' no longer end the
!    program when the memory of the text that was searched, a long one, has
!    been released since. They give nothing, and 'lastError' says why. After a
!    plain 'free()' the StringTheory object keeps its memory, so the old
!    characters may still be given. Read the groups before you free or change
!    the text.
!  - 'match()' with a text and a pattern in strings has no default for the
!    start position any more. It could never be used: Clarion took a call
!    without a start for another form of 'match()'. No call needs to be
!    changed.
!
!  Reading the pattern
!  - New: '(?i:...)' sets a mode for one group only, as in Perl, PCRE and .NET.
!    '(?i:error) \d+' finds 'Error 12', and the rest of the pattern keeps its
!    own modes. 'm', 's' and 'x' work in the same way, several letters may
!    stand together, and a '-' turns modes off: '(?i-s:...)', '(?-i:...)'. The
!    group captures nothing. Before, this was an error.
!  - More than 1000 brackets inside each other are an error. Before, many
!    thousands of them could end the program.
!  - '\k<name>' works when several groups share the name: it means the one that
!    took part in the match. Before, it always meant the first of them, so
!    '(?:(?<q>")|(?<q>'))\w+\k<q>' left the closing quote out of ''abc''.
!  - A comment between a character and its quantifier no longer changes what is
!    repeated. In 'ab(?#note)*' the '*' repeats the 'b'. Before, it repeated
!    'ab'.
!  - A blank or a comment may stand between a quantifier and its '+' or '?':
!    '(?x) a + +' is 'a++', and 'a+(?#note)?' is 'a+?'. Before, this was an
!    error.
!  - 'a{0}{2}' is an error, as 'a{2}{3}' is. Before, the '{2}' was read as
!    plain text.
!  - '\0' followed by a digit is an error. Before, '\012' quietly meant a null
!    and then '12', where other engines read an octal code. Write '\x0A' for
!    the character, or '\x001' for a null and a '1'.
!  - '\N{' is an error when no count follows, as in '\N{U+41}' or '\N{name}',
!    which mean a character by its number or name in Perl. Before, they were
!    read as '\N' and then plain text. '\N{3}' is three characters, as before.
!  - The message for '\x' without two hex digits after it says where it stands.
!    Before, it said "at end of pattern" also when it was not at the end.
!  - '[:cntrl:]', '[:graph:]', '[:print:]' and '[:ascii:]' are added to the
!    POSIX names.
!  - '\b{wb}', '\B{sb}' and the like are an error. In Perl and PCRE2 they are
!    other kinds of word boundary. Before, they were read as '\b' and then the
!    plain text '{wb}'. For that text write '\b\{wb}'.
!  - '(?xx)' is an error. In Perl and PCRE2 it also skips blanks inside
!    '[...]'. Before, it was read as '(?x)'.
!  - A backreference to a group the pattern does not have, as in '(a)\2', is an
!    error. Before, it never matched, without a message. A group that opens
!    later in the pattern is still allowed, as in '(?:\2|(a))(b)'.
!  - '[[.a.]]' and '[[=a=]]' are an error, and so are the empty '[[..]]' and
!    '[[==]]'. Before, they were quietly read as something else. In a class
!    that holds a '[', such as '[[=>=]', write it as '\['.
!  - A hyphen straight after a set is an ordinary character, as in Perl:
!    '[\d--/]' is a digit, a hyphen or a slash. Before, '--/' was read as a
!    range, so it matched a dot too.
!  - A hyphen just before a POSIX name is an ordinary character, as in Perl: '[
!    -[:alpha:]]' is a blank, a hyphen or a letter. Before, it was read as a
!    range.
!  - '[[:^upper:]]' and '[[:^lower:]]' without regard to case mean "not a
!    letter". Before, they matched every character.
!  - A blank after a POSIX name, as in '[[:digit :]]', is an error, as any
!    other unknown name is. It is an error after a hyphen too: '[+-[:digit :]]'
!    was read as a set of single characters.
!  - A pattern that ends with '(?' gives the message "Incomplete (? construct
!    at end of pattern". Before, the message spoke of a '?' with nothing to
!    repeat.
!  - The message about a group name used twice gives the place where the second
!    group starts. Before, it gave the place where the name ends.
!
!  Replacements
!  - '${' starts a group name only when a name and a closing brace follow. A
!    name cannot hold a blank, '$', '{', '}' or '\'. Anything else stays as
!    text: before, '${ $1 ${n}!' lost everything up to the closing brace.
!
!  Speed
!  - A pattern that starts with something repeated without limit, such as
!    '\w+\d', '.*X', '\s+$' or 'a+\d', is much faster on a long run of
!    characters that does not match. Before, twice the text took four times as
!    long. This also holds when the repeated part is captured or stands in a
!    group, as in '(\w+)\d' or '(?<name>[a-z]+)\s*=', when an optional part
!    comes first, as in '\s*\w+\d', and when the pattern has alternatives, as
!    in '"[^"]*"|\w+='.
!  - A pattern that starts with a repeated group, such as '(?:ab)+\d',
!    '(?:[a-z]+ )+\d' or '(?:\w+\.)+\d', is much faster on a text that does not
!    match.
!  - A pattern that starts with fixed text and has more fixed text further on,
!    such as 'a\d+b\d+c', is much faster on a long text that holds the start
!    many times and no whole match.
!  - A pattern that starts with '\b', '\B', '\K', a lookbehind, a lookahead or
!    a multi-line '^', such as '\b[A-Z]\w+', '(?<=\$)\d+' or '(?m)^#\w+', is
!    about two to three times faster on a long text. It is now tried only where
!    the text has a character the match can begin with.
!  - A pattern that starts with a group inside a group, such as '((a|b)c)',
!    '((Mr|Mrs|Ms)\.?) (\w+)' or '(?:(?:Mon|Tues)day|Sunday)', is tried only
!    where the text has a character the match can begin with. It is much faster
!    on a long text with few matches.
!  - A lookbehind without an upper limit, such as '(?<=\w+=)' or
!    '(?<=name:\s*)', is much faster on a long text. It looks back only where
!    the characters before can end it, only as far as the characters can belong
!    to it, and it tries only the places where it can start. When it begins
!    with something that repeats, as '\w+' in '(?<=\w+==)' or '(?:ab)+' in
!    '(?<=(?:ab)+=)', only the least number of repetitions is looked for,
!    because that is enough. On a word of 8,000 letters '(?<=\w+==)\d' stopped
!    with a message about 'maxMatchSteps'; it now takes no time that can be
!    measured.
!  - A lookbehind that begins with '^' or '\A', such as '(?<=^[^=]*)' or
!    '(?m)(?<=^[^,]*,)', is tried only from the start of the text, or with a
!    multi-line '^' only from the start of a line. It is much faster on a long
!    line.
!  - Patterns such as '(?:(?:\d{1,3}\.){3}\d{1,3};)+!' no longer become very
!    slow when a long text makes them reach 'maxRecursionDepth'.
!  - A group that is matched once, or an optional one, costs much less, with or
!    without a capture. Everyday patterns such as '(\w+)=(\S+)', '(\w+) (\w+)'
!    or '(\d+)-(\d+)-(\d+)' take about half the time, or less.
!  - A class, '\d', '\w', '\s' and the like, or a dot, without a quantifier is
!    matched about twice as fast, and so are several of them in a row, as in
!    '\d\d\d\d-\d\d-\d\d'.
!  - A repeated character that is followed by a single character, such as
!    '"[^"]*"', '\w+@' or '.*?;', is faster where it does not match, because
!    the next character of the text is looked at first. This also holds when
!    the repeated character is captured, when the next character is, or when
!    optional characters stand between the two, as in '(\w+)=(\d+)',
!    '"([^"]*)":', '\w+\s*=' or '([a-z]+)(\d+)'.
!  - A search that fails on a repeated group is about twice as fast when each
!    repetition can match in one way only: '"(?:[^"\\]|\\.)*"' on a text with a
!    quote that is never closed did the work twice.
!  - A repeated group that can match in more than one way, or that is lazy or
!    has a count, is faster: '(\w+ )*?fox', '(?:\w+\s+){5}fox',
!    '(?:(\w+)\s+){3}' and '((\w+),)*x\d' take a quarter to a half less time.
!  - A group that captures nothing round a single character, with the
!    quantifier on the group, as in '(?:\w)+', '(?:\d){4}' or '(?:.)+?', is
!    matched as '\w+', '\d{4}' and '.+?' are: three to seven times faster on a
!    long text. The same holds for '(?>\d+)', which is matched as '\d++'.
!  - Brackets that only group, with no quantifier, no '|' and no capture, as in
!    '(?:\w+)=\S+', cost nothing: the pattern is matched as it would be without
!    them. They use no recursion depth any more, so a very long pattern made of
!    them no longer runs into 'maxRecursionDepth'.
!  - A list of alternatives inside a group, as in '\w+(?:=x|\.y|:z)' or
!    '\d(?:us|ms|ns)', is tried about a third faster where none of them
!    matches.
!  - A list of three or more words, such as 'error|warning|fatal|info' or
!    '\b(?:if|else|end|loop|while)\b', is much faster when the list is long. At
!    each place only the words that begin with the character found there are
!    tried, so a long list takes little longer than a short one. Before, the
!    time grew with the number of words. This holds when every alternative
!    begins with a plain character, also under '(?i)'.
!  - '\b' and '\B' are tested faster. A pattern that asks for a word boundary
!    at many places of a long text, such as '\b[a-z]\b' or '\b\w+\b\d', takes
!    about a third less time.
!  - A backreference that is tried very often, as in '(["']).*?\1',
!    '<(\w+)>.*?</\1>' or '(\w)\1' on a long text, is a little faster.
!  - A group that is repeated by a backreference up to the end of the text, as
!    in '(\w+)\1$', is much faster on a long text. Before, 6,000 characters
!    could take 40 seconds.
!  - A repeated group that is followed by something the text does not have,
!    such as '(?:\w+,)+;', '(?:(?:a|b)+,)+;' or '(?:\w+,)*;', is much faster on
!    a long text. When everything after the end of one repetition has been
!    tried and has failed, a later start that comes to the same end does not
!    try it again. No place is left out as a start.
!  - A group that only chooses between single characters, as in '(?:a|b)+' or
!    '(a|b|\d)', is matched as the class '[ab]' or '[ab\d]' is.
!  - Brackets round the whole pattern, as in '(?:.+foo|\z)', no longer make it
!    slower than the same pattern without them.
!  - A pattern with the end of the text as one of its alternatives, as in
!    '.{2,}foo$|\z', is much faster on a very long line.
!  - A pattern that can only end at the end of the text, such as '(\w+)\s*$',
!    '\d{4}$', '\s+\z' or 'yes$|no$', is not tried from the start of a long
!    text any more, only as far back as a match can reach. On 256 KB such a
!    search took up to a second and now takes no time that can be measured.
!    This does not apply to '$' in multi-line mode, or to a pattern that can
!    take every character, such as '\S+\s*$'.
!  - A pattern that starts with a lookbehind that ends with fixed text, such as
!    '(?<=user=)\w+' or '(?<=\d\d cm)\w+', searches for that text and tries
!    only the place after it. With alternatives, as in '(?<=user=|name=)\w+',
!    it searches for what all of them end with.
!  - Fixed text is also searched for when it follows '\b', '\B', a multi-line
!    '^', '\K' or a lookaround, as in '\bERROR\b', '(?m)^Subject: ' or
!    '(?i)\bthe\b': two to five times faster on ordinary text.
!  - A pattern that starts with fixed text and then something repeated without
!    limit that could take that text too, such as 'a\w+\d' or 'ab\w*!', is much
!    faster on a long run of characters that does not match.
!  - When one place of a search reaches 'maxRecursionDepth' in a repeated group
!    and the search goes on, the places after it stay fast.
!  - A place where no match can start is not tried, so a limit that only such a
!    place would have reached is not reached, and its message does not come.
!  - 'matchAll()', 'split()' and 'replace()' stay fast after one of their
!    searches reached a limit, and a search that reaches one ends sooner.
!  - Long patterns compile much faster: a list of 5,000 alternatives takes
!    about 0.1 second instead of 5.
!  - A pattern that holds very many '{' that open no quantifier and have no '}'
!    near them compiles in a time that grows with its length, not with the
!    square of it.
!  - An object that searches many large texts with different patterns uses less
!    memory: a buffer of more than 64 KB is given back after use.
!
!  Debugging
!  - 'debugInfo()' also shows 'lastError', the three limit flags and the modes
!    ('i', 's', 'm') of each token, and says when no pattern is compiled. Its
!    file name may hold a whole path, such as 'C:\logs\myregex'.
!  - 'debugInfo()' says 'group 1 has no name' for a group without a name.
!    Before, it showed 'group 1 name = ' with nothing after it.
!  - Debug version: in 'replace()', a trace line that was meant to show where
!    the text is in memory wrote the whole text instead, once for every '$1' of
!    every match. It now shows the address.
!  - Debug version: four trace lines of 'tryMatch' were tagged
!    '[Vitregex.tryMatch]', with a small r. They are now tagged
!    '[VitRegex.tryMatch]' like the others, so a filter on that tag shows them
!    all.
!  - Debug version: new property 'traceMaxChars'. Set it to show only that many
!    characters of the text in the trace lines that show the whole text. It is
!    0, no limit, unless you set it.
!  - Debug version: it no longer opens a message box when it finds a token
!    without characters, which should never happen. 'lastError' and the trace
!    say so.
!
!  Documentation
!  - The advice on 'maxRecursionDepth' is corrected: the default of 3500 is
!    close to what the normal stack can hold, so a higher value such as 4096
!    needs a larger stack. To limit the time of a search, lower 'maxMatchSteps'
!    and 'maxFlowSteps'.
!  - Several examples did less than they said, and are corrected: the phone
!    number check on a fixed STRING (it needs 'clip'), the dates with one-digit
!    days and months, the CSV loop, the numbers with thousand separators, the
!    times, and the IP addresses.
!  - The replace example with named groups had no start position, so it
!    replaced nothing. It is corrected.
!  - New: always give the start position with a pattern in a string, use 'clip'
!    on a replacement in a STRING, where 'split()' begins, and when to read the
!    groups (before the text is changed).
!  - New: how to use VitRegex in an application of several DLLs. The lines for
!    the export list are in the new file 'VitRegex exports.txt'.
!  - The error message list is complete.
!
! 2026-12-21 version 1.21 - bugfix release.
!  Every fix has tests: the suite now has 1,761 tests (124 new).
!
!  Thanks to Mark Sarson, whose careful reviews of 1.20 and of this release
!  found most of what it fixes, with a test for each.
!
!  Searching and replacing
!  - A VitRegex object made with 'NEW' now works. It started with
!    'maxRecursionDepth' and 'maxFlowSteps' at 0 (an object made with 'NEW'
!    does not get the starting values of the class data), so almost no pattern
!    could match: 'b.' did not find 'abc'. A local or global object was not
!    affected.
!  - A pattern whose first alternative starts with something that may repeat or
!    be left out, as in '\s*foo|(?>bar)' or 'x?y|(b)++c', no longer goes wrong
!    when that alternative fails: an atomic or possessive group in a later
!    alternative could end the match in the wrong place, lose its captures or
!    miss the match, and could read outside its list of positions.
!  - A possessive quantifier on a group with a minimum of 2 or more, as in
!    '(?:a|ab){2}+c', works as the atomic group around the greedy one,
!    '(?>(?:a|ab){2})c', as in PCRE: the repetitions may backtrack into each
!    other until the count is met. Before, each repetition kept the first way
!    it matched, so '(?:a|ab){2}+c' did not find 'abac'.
!  - When a repeated group reaches 'maxRecursionDepth' and is matched one
!    repetition at a time, 'lastError' now says so: the match found may not be
!    the first one, or a match may have been missed. Before, nothing said so,
!    and '(?:a|ab)+$' on 2,000 times 'ab' silently reported a match starting at
!    1669. Such a message is cleared when the next search starts. A group whose
!    repetitions match one way only, as '(?:ab)', gives the same answer that
!    way, so it gives no message.
!  - A search without regard to case now works in a program that declares a
!    VitRegex object as a global. Such an object can be made before VitRegex's
!    own data is set up, and the case tables were then left blank: every search
!    with '(?i)', in every VitRegex object of the program, could miss a match
!    or give a wrong one. '(?i)a+b' did not find 'AAB', and '(?i)cat|dog|fish'
!    found "The Dog barked" at position 1.
!  - A pattern with a '|' at the top level no longer misses a match when a '.'
!    follows something that may be left out. '\s*.|x' and '\n?.|x' on a line
!    feed followed by 'y' found the match one place too late, and '(\n|.)|y' on
!    a line feed found none.
!  - A pattern with a '|' at the top level no longer misses a match when the
!    alternative before the '|' holds ten or more runs of plain text:
!    'a1.b2.c3.d4.e5.f6.g7.h8.i9.j0.|k' now finds 'k'.
!  - A negative lookahead or lookbehind no longer gives a wrong match when what
!    is inside it reaches 'maxRecursionDepth' or 'maxFlowSteps'. A repeated
!    group that reaches one of these limits is matched one repetition at a
!    time, and that can miss a match. Inside '(?!...)' or '(?<!...)' a missed
!    match becomes a wrong one, so the search now gives no match there, and
!    'recursionExceeded' and 'lastError' say why. This is only when the limit
!    is reached by what is inside the lookaround (a limit passed earlier in the
!    search does not change it), and only when a repetition of the group that
!    met it could match in more than one way, as '(?:a|ab)' can: a group such
!    as '(?:ab)' matches one way only, and matching it one repetition at a time
!    gives the same answer. 1.20 did this only when the limit was not handled
!    by matching one repetition at a time, as in '^(?!(?:a|ab)+c)' on a long
!    text.
!  - '$' and '\Z' no longer match between the CR and the LF of a CR LF that
!    ends the text. '$' on 'a' CR LF now matches twice, before the CR and at
!    the end, as multiline '$' already did.
!  - 'matchAll()' asked for a group by a name that several groups share now
!    gives the group of that name that took part in each match. Before, it
!    always gave the first group of that name, so '(?<v>\d+)|(?<v>[A-Z]+)' on
!    '12 AB' gave '12' and an empty line.
!  - After 'match()' is refused because the start is 0, 'getGroup()' gives
!    nothing. Before, it could read the groups of the previous match out of
!    text that had already been replaced or freed.
!  - 'split()' after a pattern that failed to compile returns 0, as
!    'matchAll()' and 'replace()' do. Before, it returned 1 and the whole text.
!  - A backreference inside a lookbehind to a group that a lookahead before it
!    captured, as in 'a(?=(b))(?<=\1)b', compares the captured text. Before, it
!    was taken as a group that took no part, and matched empty.
!  - A backreference with '?' or '*' to a group the pattern does not have, as
!    in 'a\5?b', never matches, as 'a\5b' already did. Before, it matched as if
!    it were not there.
!  - A pattern that holds nothing to match, such as '(?i)' or 'a{0}' alone,
!    matches the empty text, as in PCRE. Before, it never matched.
!  - A loop of 'findPos()' or 'matchPositions()' calls over one text with a
!    pattern without regard to case is much faster on a long text: each call
!    lowered the whole text again. 8,192 matches in 229 KB took 8 seconds.
!  - A group repeated very many times, when it is matched one repetition at a
!    time, no longer slows down with the square of the count: its list of
!    positions now at least doubles when it grows.
!  - Multiline '^' no longer matches after a line end that ends the text, as in
!    PCRE and Perl: '(?m)^$' on 'a' LF finds nothing, and 'matchAll' of '(?m)^'
!    on two lines that each end with a line end gives 2, not 3.
!
!  Captures
!  - A possessive optional group that takes no part in a later repetition keeps
!    what it captured in an earlier one: '(?:(a)?+b)+' on 'abb' gives group 1
!    'a', as '(?:(a)?b)+' already did.
!  - In a possessive repeated group, a backreference to the group itself sees
!    what the group captured in the repetition before: '(b|\1)++' on 'b' gives
!    group 1 'b', and '(\1 ){3}+' does not match three spaces, as in PCRE.
!
!  Replacements
!  - '${0}' is the whole match, as '$0' is.
!  - A group number too large for any group, such as '$4294967297' or
!    '${4294967297}', inserts nothing. Before, a number that large wrapped
!    round and could insert the whole match or another group. '${...}' holding
!    anything but digits, as '${1.5}', is a name, not a group number.
!  - 'getNamedGroup()' takes a name of digits only as a group number, as
!    before, but no longer '1.5', '+1' or a number too large for any group.
!  - 'getNamedGroup('')' returns nothing. Before, it returned the first group
!    without a name.
!
!  Reading the pattern
!  - A named group removed by '{0}' keeps its name, so '(?<n>a){0}\k<n>'
!    compiles, as '(a){0}\1' does. Before, it was refused.
!  - '\N' is any character but a line break, as in PCRE: a '.' that never
!    matches CR or LF, even in '(?s)' mode.
!  - '\H' and '\V' outside a class are the negated sets, as they already were
!    inside a class: '\H' is any character but a space, a tab or a no-break
!    space, and '\V' is any character but LF, VT, FF or CR. Before, they were
!    the letters H and V.
!  - '(?i-s)' turns some modes on and others off in one group, as in PCRE, .NET
!    and JavaScript.
!  - A count with leading zeros is read by its value: 'a{0000001}' is 'a{1}'.
!    Before, it was refused as too large.
!  - In extended mode '(?x)', a vertical tab and a form feed are skipped too,
!    as a space, a tab, CR and LF are.
!  - A pattern now compiles much faster when it repeats text many times before
!    '$'. 'a{999999}$' took minutes.
!
!  Now refused at compile time
!
!  These compiled before, into a pattern that could never match, or into a
!  different pattern:
!  - an escaped letter or digit that VitRegex does not know, such as '\p{L}',
!    '\Q...\E', '\g' or '\c'. Before, the letter was taken as plain text, and
!    only 'lastError' held a warning. The same inside a class: '[\p{L}]' was
!    quietly the characters 'p', '{', 'L' and '}'.
!  - '\k' not followed by '<name>'. Before, it was the letter 'k'.
!  - an invalid '\x' escape at the end of a range in a class, as in
!    '[\t-\xZZ]'. Before, it was accepted and the rest of the class was
!    dropped.
!  - a quantifier straight after a mode change, as in 'a(?i)+'. Before, it
!    repeated the 'a'. A counted quantifier there, as in 'a(?i){2}', is plain
!    text, as it is after an opening bracket.
!  - a second '-' in a mode group, as in '(?i-s-m)'.
!
!  New
!  - Property 'maxMatchSteps' (default 10,000,000, as PCRE's 'match_limit'):
!    how many steps a search may take at one place of the text. Past it the
!    search stops with no match, 'recursionExceeded' is set and 'lastError'
!    says why. 'maxFlowSteps' bounds the backtracking into repeated groups;
!    this bounds everything else, such as '(?:a|a){30}b', which ran for hours,
!    or 'a*a*a*a*a*a*a*a*c' on a long line.
!
!  Code
!  - VitRegex compiles with Clarion 12. Two messages held '{0}' in a string
!    literal, which Clarion 12 refuses (and Clarion 10 and 11 dropped from the
!    message).
!
!  A change to check in your own code
!  - Multiline '^' no longer matches after a line end that ends the text (see
!    above). A loop over the lines of a text that ends with a line end now
!    stops at the last line, and no longer finds an empty one after it.
!  - An escaped letter or digit that VitRegex does not know is now a compile
!    error, inside a class too. It used to be taken as the character, with a
!    warning in 'lastError' (or, in a class, without one). If a pattern of
!    yours has one, write the character without the '\'.
!
! 2026-12-20 version 1.20 - bugfix release with stricter checking of patterns.
!  Every fix has tests: the suite now has 1,637 tests (200 new).
!
!  Searching and replacing
!  - A match that has to hold many positions at once no longer goes wrong.
!    '.*\R+' on a line of 128 characters or more, or 'c{200}(?:ab)++' on 200
!    c's and 'ab', gave the wrong end of the match. The list of positions now
!    grows in one step to the size it needs.
!  - 'maxFlowSteps' is counted at each place in the text, not over the whole
!    search. Before, a long text could use up the limit early and miss a later
!    match: '(a|ab)+c' did not find the 'abc' after 50,000 times 'ab '. Once
!    one place passes the limit, the rest of that search matches repeated
!    groups as in 1.18, as before.
!  - A search no longer reports a match it reached while the recursion limit
!    stood. When the body of a negative lookahead or lookbehind reached
!    'maxRecursionDepth' it was taken as not matching, so a search could
!    return a match that is not one. Now the search gives no match, and
!    'recursionExceeded' and 'lastError' say why.
!  - A group with an exact count, as '(?:ab){2000}', is matched one repetition
!    at a time when it reaches 'maxRecursionDepth', as '*', '+' and '{n,m}'
!    already were. Before, it gave no match.
!  - The case tables that every VitRegex object shares were filled by the
!    first object made, so two threads making their first objects at the same
!    moment could both fill them. They are now filled once when the program
!    starts, before any thread can make a VitRegex object.
!  - In a code page where Windows lowers two letters of one case set to
!    different letters, a literal without regard to case, a class holding it
!    and the first-character shortcut could disagree on what matches. They now
!    use one case key for every character of a set. In Windows-1252 nothing
!    changes.
!  - 'matchAll()' asked for a group, and 'split()', no longer go one place too
!    far after a match that ends with '\K': '(f)oo\K' on 'foofoo' gives group
!    1 twice, and 'split()' of 'ooo' at 'o\K' gives 'o', 'o', 'o' and an empty
!    part.
!  - 'matchAll()', 'split()' and 'replace()' no longer take one empty match
!    twice after a '\K': 'o?\K' on 'xo' gives two matches, and 'replace()'
!    with '-' gives '-xo-'.
!
!  Patterns that did not match and now do
!  - A quantifier on a backreference repeats the captured text: '(a)\1*b'
!    matches 'ab', and '(a)\1{2}b' matches 'aaab'. The lazy and possessive
!    forms work too. Before, the quantifier was ignored.
!  - A lookbehind that holds a backreference, as in '(ab)(?<=\1)c', matches.
!  - '(?:a|ab){2}(?:x)*c' matches 'aabc': a counted group followed by a
!    repeated group keeps count of its repetitions.
!  - An empty alternative goes on to the next alternative when the rest of the
!    pattern fails: '(|a)b' and 'x(?:|y)z'.
!  - A pattern that starts with a group in which nothing takes a character, as
!    '()b' or '(\b)a', finds its match.
!
!  Patterns that matched the wrong text
!  - 'a|{0}b' and '({3}a)': a counted quantifier straight after an opening
!    bracket or a '|' is plain text. Before, it removed the bracket or the '|'
!    and the pattern ran as a different one.
!  - Inside a lookbehind, '\b', '\B', '$', '\z' and '\Z' look at the character
!    that really follows. Before, they took the end of the lookbehind for the
!    end of the text, so '(?<=foo\b)bar' matched 'foobar'.
!  - A group inside a lookahead or lookbehind keeps nothing when the
!    lookaround is refused or what follows it fails: '(?=(a))ab|c' on 'ac'
!    gives the match 'c' with group 1 empty.
!  - A '\K' inside an atomic group, or inside a group matched one repetition
!    at a time, no longer moves the start of the match when that repetition is
!    given up: '(?>a\K)?ab' on 'ab' finds 'ab'.
!  - A group inside an atomic group, or inside a possessive or repeated group,
!    no longer keeps the text of a repetition that was given up: '(?>(a|b))*b'
!    on 'ab' gives group 1 'a', and '(?:(?>(a))x|ab)' on 'ab' gives group 1
!    empty.
!  - An optional group reached again in a repetition keeps what it captured
!    when that last repetition is given up: '(?:(\d+)?,)+' on '1,2,x' gives
!    group 1 '2'.
!
!  Reading the pattern
!  - A class range may start with an escape and end with an escaped character:
!    '[\x20-\/]' and '[\t-\\]' are ranges. '\b' and '\0' can end such a range
!    too. Before, these were read as three single characters.
!  - An escaped character in a class is that character, as in PCRE: '[\\/]'
!    matches '\' and '/'. Before, an escaped backslash that was not the last
!    character in the class took the character after it as an escape of its
!    own.
!  - '[[:^digit:]]' is any character but a digit: a '^' after the colon
!    negates a POSIX name, as in PCRE and Perl.
!  - '\k<name>' may name a group that opens later in the pattern, as in PCRE2
!    and .NET: '(?:\k<n>b|(?<n>a))+' matches 'aab'. It was a compile error.
!  - In a class, '\H' and '\V' are the negated sets, as '\D', '\W' and '\S'
!    are: '[\H]' matches any character but a space, a tab or a no-break space.
!    Before, they were the letters H and V.
!  - A blank between two digits in braces is plain text, as in PCRE2: 'a{1 2}'
!    matches the text 'a{1 2}'. Before, it was read as a quantifier. Blanks
!    next to a brace or the comma are still allowed: 'a{1, 2}'.
!
!  Now refused at compile time
!  These compiled before, into a pattern that could never match or into a
!  different pattern, without a message:
!  - a quantifier on a position ('^ $ \b \B \A \z \Z \G \K'), as in '\b+'
!  - a comment '(?#' with no closing ')'
!  - '\k<name' with no closing '>', and '\k<>' with no name
!  - one name given to two groups, unless the two are in different
!    alternatives: '(?<n>a|b)(?<n>c)' was accepted whenever a '|' stood
!    anywhere before the second group
!  - a .NET balancing group, '(?<name-other>...)' or '(?<-other>...)', which
!    was compiled as an ordinary group called 'name-other'
!  - a POSIX name that holds anything but letters, as in '[[:al1:]]'
!  - a quantifier straight after a quantifier, as in 'a**', 'a{2}*' or
!    'a{2}{3}' (the second replaced the first)
!  - a quantifier on a lookahead or lookbehind, as in '(?=a)?' or '(?<=a){2}',
!    and '{0}' on one (see below)
!  - '\R', '\N', '\B', '\A', '\Z', '\z', '\K' and '\G' inside a class, which
!    have no meaning there
!  - a group name that holds anything but letters, digits and '_' (see below)
!
!  New
!  - Property 'flowStepsExceeded': TRUE after a search that passed
!    'maxFlowSteps' at one place, so a caller can tell that a match may have
!    been missed ('lastError' says so too). After 'matchAll', 'split' and
!    'replace', this flag and 'recursionExceeded' tell what any of their
!    searches met, not only the last.
!
!  Code
!  - The source has been tidied by VitTransform's default rules: a search for
!    one character uses 'findByte', a test of one character against several
!    values is a 'CASE', locals that are always set before they are read are
!    'AUTO', and the comments line up. No method does anything different, and
!    the recursion depth the stack allows is the same.
!  - About 80 lines that could never run are removed: an extra-repetitions
!    phase in the closing bracket for '{n,}' and '{n,m}', which another part
!    of the matcher handles. A stray label that did nothing is removed too.
!
!  A change to check in your own code
!  - A group name may hold only letters, digits and '_', as in PCRE, .NET and
!    JavaScript. A name such as '(?<a.b>x)' or '(?<my name>x)', and a
!    '\k<name>' backreference with such a name, is now a compile error. Rename
!    the group, for example to '(?<a_b>x)'.
!  - In a class, '[\\n]' now means a backslash or an 'n'; it was a line feed.
!    '[\\/]' now also matches a backslash.
!  - A group that takes no part in a later repetition keeps what it captured
!    in an earlier one, as in PCRE2: '(?:(a)?b)+' on 'abb' gives group 1 'a'.
!    1.19 gave nothing.
!  - A quantifier on a lookahead or lookbehind is a compile error. It used to
!    be ignored: '(?=a)?b' did not match 'b', because the lookahead stayed
!    required. A lookaround matches no characters, so it cannot be repeated.
!  - The patterns listed under "Now refused at compile time" no longer
!    compile. Check the result of the compile where a pattern comes from a
!    user or a file.
!
! 2026-12-01 version 1.19 - bugfix release
!
!  Searching and replacing
!  - fix: replace() with a start position above 1 lost the text before that
!    position. The text before pStart is now kept as it is.
!  - fix: a pattern that differed from the previously compiled one only by
!    spaces on the end was taken to be the same pattern and was not compiled.
!  - fix: compiling an empty pattern made the next compile of the pattern
!    before it return false. An empty pattern now leaves nothing compiled.
!  - fix: after a compile that failed, the calls that use the compiled pattern
!    (findPos, match, matchAll, split, replace without a pattern) searched with
!    the part of the pattern read before the error. They now find nothing.
!  - fix: ${} in a replacement text is plain text (it made a bad slice).
!  - fix: getGroup after match() or matchPositions() with the text passed as a
!    plain string could read memory that had been released. These overloads
!    now keep a copy of the text, as findPos already did. After replace() the
!    groups are empty (the text they pointed into has been replaced).
!  - fix: matchPositions could not report a match of no length at the end of
!    the text, nor a match in an empty text.
!  - fix: after a search that found nothing, getGroup could still return text
!    from an attempt that had failed, or from the search before.
!  - findPos with a start position more than one past the end returns 0.
!  - a pattern that ends with \K (foo\K): matchAll and replace now carry on
!    from the \K, so 'foofoo' gives two matches. \K inside a lookahead or
!    lookbehind no longer moves the reported start of the match (it could
!    make matchAll loop for ever).
!
!  Shortcuts that rejected text the pattern matches
!  - fix: a required text was joined across an optional or repeated character,
!    so \bcolou?r\b did not find 'colour', \bhttps?:// did not find
!    'https://' and \d+ab+c did not find '1abbc'. A required text now ends at
!    an optional character, after a character that may repeat, and at an
!    optional group.
!  - fix: text inside a lookahead or lookbehind was required to come after the
!    text before it, so (?=.*foo).*bar did not match 'bar foo'. The contents of
!    an assertion are no longer used as required text.
!  - fix: the end-of-text shortcut for patterns ending in $ rejected hel+o$ on
!    'hello', a|bc$ on 'xa' and (?<!;)$ on 'x = 1'. It now stops at a character
!    that may repeat, is not used when the pattern has an alternation at the
!    top level, and never takes the contents of a lookaround.
!  - fix: the minimum-length shortcut counted the contents of a lookaround
!    inside a group, so (q(?!u)) did not find the q at the end of 'Iraq'.
!  - fix: the first-character shortcut said a dot cannot match a vertical tab
!    or a form feed. It can (only CR and LF are excluded).
!  - fix: the required texts of one pattern could be shown for the next one
!    when that was a plain literal.
!
!  Reading the pattern
!  - fix: a [ inside a character class is an ordinary character. [^[]+ and
!    [][] did not compile. A [ only has a special meaning in a class when it
!    opens a POSIX name such as [:digit:].
!  - POSIX names may be of any length; [:word:] is added; a name that is not
!    known is now a compile error (it was read as single characters).
!  - fix: a range that ends with an escape, [A-\x5A], was read as "A to
!    backslash". \b inside a class is a backspace.
!  - fix: extended mode (?x) removed spaces inside a character class, and put
!    a quantifier written after a space on the whole run of letters before it
!    ("ab +" was (ab)+). In extended mode each letter is now its own token.
!  - fix: an inline modifier (?i) (?m) (?s) (?x) inside a group now ends with
!    that group: (a(?i)b)c no longer matches 'abC'.
!  - a group form that is not supported - (?P<name>..) (?'name'..) (?|..)
!    (?R) (?1) (?(1)a|b) - is now a compile error. Before, it was compiled
!    into a different pattern without a word. A quantifier straight after an
!    opening bracket or after | is a compile error too.
!  - fix: braces. a{ } a{,} and a{1,2,3} are plain text (a{ } removed the a).
!    A ? or + after {0} no longer lands on the token before. After (a){0} the
!    groups that follow keep their numbers and are captured.
!  - backreferences: \1 to \9 are always backreferences; a further digit is
!    taken only while a group of that number exists, so (a)\10 is group 1
!    followed by a literal 0.
!    A backreference to a group that took no part in the match matches the
!    empty string (unchanged, now stated in the documentation).
!
!  Matching
!  - fix: when a token in the middle of an alternative failed, the next
!    alternative was tried from the place of the failure and not from where
!    the alternation began, and the match reported included the part of the
!    first alternative that had matched: end\s+if|if on 'endif' gave 'endif'
!    at 1 (now 'if' at 4), a\d|b on 'ab' gave 'ab' (now 'b').
!    Only the first token of an alternative goes on to the next alternative
!    now (new method getBranchAlt).
!  - fix: a repeated group - (..)* (..)+ (..){n,m} and lazy groups - took the
!    first way each repetition could match and never tried another, so
!    (a|ab)*c did not match 'abc' and ^(?:\d+\.?)+\d$ did not match '1.23'.
!    When the rest of the pattern fails, the repetitions are now matched again
!    in other ways ("Strategy 4" in tryMatch). Two guards: if the recursion
!    limit is reached, or more than maxFlowSteps (a new property, default
!    100000) repetitions have been closed in one search, the group is matched
!    the previous way, so a long run of repetitions still matches and a
!    pattern such as (a+)+$ cannot take for ever.
!  - fix: a group could keep the text of a repetition that was given up.
!  - fix: variable-length lookbehind. The end limit was only applied to the
!    first token of the contents, so (?<=foo.*)bar and (?<=a\w+)c did not
!    match, and (?<=a|ab)c did not try its second alternative.
!  - $ (without (?m)) now also matches just before a line end that ends the
!    text (LF, CR or CRLF), as the documentation has always said and as \Z
!    does: abc$ matches 'abc<10>'.
!
!  Stack
!  - tryMatch uses less stack at each level of recursion than 1.18 (the
!    places where it called itself to try the next alternative are now one
!    routine), so the default maxRecursionDepth of 3500 has more room.
!
!  Case
!  - (?i) now knows the letters above 127 (an e-acute matches an E-acute).
!    Until now only A-Z were matched without regard to case. One case mapping
!    is used throughout the engine - literals, character classes,
!    backreferences and the searches for a prefix, a suffix or a required
!    text: the one Windows gives for the system's ANSI code page
!    (CharLowerBuffA / CharUpperBuffA).
!
!  Debug version (the lines that start with ?)
!  - fix: three trace lines (in findPos, matchAll and split) sliced the text of
!    the match without looking whether the match had any length, so a match of
!    no length at the end of the text stopped a debug build with "Index out of
!    range" (foo\K on 'foo'). They now trace "Zero Width Match".
!
!  - 203 tests added
!
!
! 2026-04-21 version 1.18
!  - change to allow leniency where group name is given as a number.
!    Some regex engines allow an alternative syntax ${1} as a numbered
!    reference so that has been implemented now in VitRegex in addition to the
!    normal $1 form.
!
!  - fix bug where variable lookbehind was not constraining end position.
!    The lookbehind sub-match needed a hard end position constraint passed into
!    tryMatch. This required a new optional parameter on tryMatch such that the
!    candidate start position *and* the required end position are both enforced.
!
!  - lots more tests added
!
!
! 2026-04-16 version 1.17
!  - minor optimisation in findPos - code on pure-literal fast path was checking
!    for kAnchorPos but pure literal patterns cannot contain \K, so kAnchorPos
!    is always 0 here so simplified code.
!
!  - improved analyseLiteralSuffix to look inside closing groups.  Previously
!    the backward scan in analyseLiteralSuffix did a break on any non-literal
!    token, including ")". This has been improved to prepend mandatory
!    non-alternating groups containing only simple literals.  This is similar
!    to what we did recently in analyseLiteralPrefix, but in reverse order.
!
!  - fix problem where {n,0} quantifier became {n,} (infinite) whereas it
!    should have thrown an error of max < min where min > 0
!
!  - improvement/optimisation: analyseMinLength called scanForAlternation
!    without an upper bound and hence potentially did more work than needed.
!    (it still got the correct answer but could take longer)
!
!  - optimisation: analyseFirstCharSet, in the non-top-level-alternation scan
!    loop (non-alternation path) it previously bailed out on \K, \z, and \Z
!    whereas these can in fact be optimised as the first character is known.
!
!  - When a group has a {0} or {0,0} quantifier (meaning it would never match
!    anything as zero repetitions required and zero allowed), we remove the
!    group and issue a warning message. Previously we also decremented
!    self.groupCounter when we deleted the "zero times" group. Note that
!    following groups retain their position numbers and this is their
!    "groupID". There is a check near the start of MatchAll that checks the
!    (optional) groupNumber passed in to make sure it doesn't exceed
!    self.groupCounter. Hence I have decided it is best *not* to decrement
!    self.groupCounter when deleting any dodgy "zero times" groups so that
!    subsequent groups will always still work fine and not be rejected as
!    having too high an ID. Note: Improved warning message when {0} is
!    applied to a group so it now explicitly notes that group numbers after
!    the removed group are unaffected.
!
!  - when skipping zero-width tokens be sure to include E ('$')
!
!  - added zeroWidthTokenBitmap to speed checking for zero width tokens
!    so:
!
!    case z
!    of 78 orof 69 orof 66 orof 86 orof 75 orof 80 orof 84 orof 74 orof 70
!
!    replaced by:
!
!    if band(val(zeroWidthTokenBitmap[bshift(z, -3) + 1]), bshift(1, band(z, 7)))
!
!  - in v1.07 change for PCRE compatibility, we altered ^ and $ (multiline)
!    to correctly treat only <10> and <13> as line separators but . (when
!    ~dotAll) still excluded 10 to 13 (LF, VT, FF, CR).  This was altered to
!    only specifically exclude 13 (CR) and 10 (LF) for both consistency and
!    PCRE compatibility.
!
!
! 2026-04-13 version 1.16
!  - where there were invalid character-class ranges like [z-a] or [7-4] or
!    [\x61-\x41] the code silently matched nothing as the bitmap setting loop
!    would not execute and those characters were silently excluded. I decided
!    that this could lead to hard-to-diagnose bugs for users so the compiler
!    has been changed to throw an error and the compilation fails hence forcing
!    the user (programmer) to correct the regex.  The message is of the form:
!     [VitRegex.compileRegex] Invalid character class range:
!            start ('zz') > end ('xx') in: <regex>
!    where zz and xx are the decimal values of the characters.
!
!  - in extended mode comments are skipped (ie. between # and EOL).  The code
!    for this has been tightened up to consume LF after CR in CRLF typical
!    Windows style EOL character pair.
!
!  - also in extended mode we now skip unescaped whitespace (space, tab, CR,
!    LF) inside character classes
!
!  - previously nested named groups with the same name were not reported as a
!    compile error.  We now check for duplicate named groups outside of
!    alternation and give a compile error when found.  Note that PCRE allows
!    duplicate named groups in alternation branches ((?<n>...) | (?<n>...))
!    which seems reasonable so we have adopted the same approach here.
!
!  - new helper method mergeTokenFirstChars(pTarget) which ORs current token's
!    first-char bits into passed pTarget (32-byte bitmap).  This is called from
!    four places in analyseFirstCharSet and serves to remove code duplication
!    and guarantee a consistent approach across all paths. Note: all paths use
!    tmpBitmap as the intermediate accumulator and the caller ORs tmpLongs into
!    mergedLongs. For the 'G' group cases in the top-level alternation path,
!    each inner branch is OR'd into tmpBitmap via the helper (since the helper
!    itself uses OR, multiple inner branches accumulate correctly), then the
!    outer merge handles tmpBitmap -> mergedBitmap as normal.
!
!  - improvements to required tokens search logic where a prefix is found
!    in order to more often avoid going into tryMatch due to earlier rejection.
!
!  - if start position for split() is beyond the end of the data (including
!    empty data) simply return one blank line
!
!  - performance improvements in split() where splitting on a pure literal but
!    not starting at position 1.  We can use st.findChars directly in a loop
!    rather than falling back to using vr.findPos (which has more overheads,
!    including initialiseMatchGroups, the recursion depth reset, all the
!    optimisation checks, and the tryMatch call itself).  Also when doing a
!    noCase split, we can still use st.findChars but on the lowered text copy.
!
!  - enhancement to analyseLiteralPrefix so that phase 2 now handles both bare
!    literals (as before) *and* mandatory non-alternating groups containing
!    only simple literals. So (A) (B) can now yield prefix "A B" not just "A "
!
!  - enhancements in findPos when searching for required tokens.  We store
!    the position of the first one found so we do not have to search again
!    for all the required tokens if a subsequent search starts prior to
!    this first required token match in the haystack.
!
!  - added further comments in the code to aid future maintenance
!
!  - in the debug/tracing version there are traces for each call of tryMatch.
!    There are 53 of these:
!         5 from findPos and 48 recursive calls from tryMatch itself.
!    These 53 calls have had some descriptive comments added to aid tracing
!    the code.
!
!  - change mergeTokenFirstChars to use 8 long operations rather than 32 byte
!    operations for 'C' character classes.
!
!  - new optimisation in analyseRequiredToken as I realised that nextAltIndex
!    on the opening ( token is already set by linkPatterns (Pass 3) to the
!    position of the first | directly inside the group. If it is > 0 there is
!    alternation whereas if it is 0 there is none. This enables us to avoid
!    calls to scanForAlternation for every mandatory group it encounters.
!    scanForAlternation does a linear scan of the group contents so it is
!    good to avoid this by short-circuiting it in the common case where a
!    group does not contain alternation.
!
! 2026-04-01 version 1.15
!  - do not do analyseLiteralSuffix when in multiline mode as it is not used as
!    $ matches line endings not just absolute end.  Computing suffix might risk
!    spuriously clearing literalPrefix when prefix=suffix.  While this would not
!    create a wrong answer it would remove an optimisation and slow things down.
!
!  - fixed missed optimisation in analyseFirstCharSet, non-alternating group
!    section - needed to add one so
!       x = self.patterns.linkIndex + 1
!    rather than
!       x = self.patterns.linkIndex
!    as the loop was fetching the assertion's closing ) token (type G), which
!    is *not* in the consuming-token case list hence the correct first
!    character set was never computed.  Note this was a performance miss, not
!    a correctness bug - the engine still produced correct results, just
!    without the position-skipping optimisation.
!
! 2026-03-31 version 1.14
!  - in analyseFirstCharSet, the test for "of 81" ('Q') was lumped in with
!    simple zero-width tokens that just need tokenPos += 1. But 'Q' assertions
!    have a body that extends to its linkIndex. So just incrementing tokenPos by
!    one walked INTO the assertion content, not past it, causing the first
!    character of the assertion's body to be mistakenly used as the first char
!    of the branch. Kudos to Claude for noticing this bug.  It was introduced
!    in vers 1.04 and had been hiding in plain sight since then. (I've now
!    added specific tests for this to guard against any future regression).
!
!  - in yesterday's Version 1.13 in the new "of 71 code",
!    self.scanForAlternation(tokenPos + 1) was not bounded by (closingPos - 1)
!    and could therefore potentially find an outer | and take the "alternating
!    group" path for a non-alternating group like "(cat)" in "(cat)|dog".
!  - note this did *not* create a bug as the alternating path has
!    getNextAlt(x, closingPos) properly bounded so it was ultimately handled
!    correctly, if somewhat serendipidously rather than by design.  You gotta
!    get lucky some times <g>. Still, I decided it was better to "do it right"
!    so have added an extra parameter, pEndPos, to scanForAlternation.
!
!    So:
!        scanForAlternation    Procedure(long pStartPos), bool
!    is now
!        scanForAlternation    Procedure(long pStartPos, long pEndPos=0), bool
!
!    so when pEndPos is zero (the default when not supplied), which is the case
!    when currently called from analyseLiteralPrefix, analyseFirstCharSet (the
!    non-"of 71" paths) and findPos, it will continue to scan to the end of
!    the pattern as before.
!
! 2026-03-30 version 1.13
!  - fixed an "off by one" error in POSIX character classes inside bracket
!    expressions that was introduced in vers 1.05 - we were advancing one
!    character too few for the next loop iteration.
!
!  - previously in analyseFirstCharSet I had a statement at the bottom
!    "Non-alternating groups would require recursive analysis - skip for now"
!    This was intended as something to come back to at a later date (and that
!    later date is now). That's a roundabout way of saying I had forgotten all
!    about it until now <g>.  The code has now been extended to cover this as
!    previously a non-alternating group with something like say "(\d+)foo" or
!    "([A-Z]+):" as the first token meant the first-character optimisation
!    was not done but completely skipped. We now do this by looking at the
!    first token inside the group.
!
!  - found another similar comment in analyseFirstCharSet:
!     ! Merge this token's first chars into merged set
!     ! (Simplified: just handle literals and char classes for now)
!    This meant that patterns like \d, \w, \R, etc were not optimised as the
!    group-alternation only handled L (literals) and C (Character classes).
!    The code has now been expanded to do a full optimisation.
!
!  - and found yet another similar earlier comment again in analyseFirstCharSet:
!     ! Groups are complex - could contain alternation, optional elements, etc.
!     ! For now, skip optimisation if branch starts with a group
!     ! (Could be enhanced later to recursively analyse the group)
!    So again the time has come to flesh this out for a fuller optimisation.
!    Note that this is in the top-level alternation branch-scanning loop
!    (where scanForAlternation(1) is true), and up to now it aborted entirely
!    whenever a top-level branch started with a group so things like
!    "(cat|dog)|fish" or "(\d+)|abc" were not optimised - but they are now.
!
! 2026-03-29 version 1.12
!  - changes in linkPatterns() to replace queue       (StackQ)
!                                    with vitDynaLong (bracketPos)
!  - minor formatting changes and fixes here and there throughout
!
! 2026-03-28 version 1.11
!  - lowered default maxRecursionDepth from 4096 to 3500.
!  - on stress testing VitRegex I found that (for some currently unknown
!    reason) there seems to be a *lower* stack limit in programs compiled in
!    release mode compared to debug mode.  Note this is irrespective of the
!    stack size set in the IDE under Project Options. (Hence I am reducing the
!    default maxRecursionDepth to reduce likelihood of exhausting the stack
!    when user compiles in release mode.)
!  - remember you can alter the maxRecursionDepth in code if you think a
!    higher or lower limit is required - see docs S4.1 and S6.9
!
! 2026-03-27 version 1.10
!  - removed MatchesQueue from tryMatch (which is recursive and so a new
!    queue was created at each level of recursion)
!  - MatchesQueue was replaced by new Class VitDynaLong which is a dynamic
!    array of longs which expands if and when needed.
!  - this VitDynaLong class has simple set and get methods.
!  - the new posArray (of type VitDynaLong) is at the VitRegex level of
!    scope and so no new object is required for each call of tryMatch.
!  - tryMatch altered to have an extra parameter startMatchIdx which is
!    the number of entries in the VitDynaLong object *prior* to tryMatch
!    being called.
!  - further tryMatch and findPos debug tracing added (only visible in
!    the debug/tracing version)
!  - minor formatting changes in debugInfo
!
! 2026-03-24 version 1.09
!  - cache lowerText when findPos is repeatedly called from matchAll where
!    there is a noCase search.  So rather than get ST from pool and copy text
!    and lower it on each call to findPos, it is done just once in matchAll.
!  - there is a new bool class property lowerTextNeeded which is set at compile
!    time to alert us if a lowered copy of the text (haystack) is required.
!  - applied the same lowerText optimisation to both Replace() and Split()
!  - improvements in greedy backtracking in tryMatch: added branchEnd to cap
!    patternEnd to current branch.
!
! 2026-03-22 version 1.08
!  - changes in tryMatch to replace six bools with one byte.
!    bools are equated to long so this change reduces 24 bytes to one and while
!    a saving of 23 bytes sounds like no big deal, you need to remember that
!    tryMatch is recursive.  We have a maximum recursion depth (that you can
!    alter) where the default for maxRecursionDepth is 4096.  So at a depth of
!    4096 this would save 94,208 bytes - so no longer trivial - and hence
!    relieves pressure on the stack (and even more so if you decide to increase
!    the allowable recursion depth).
!    See the 7 bitmap equates in VitRegex.inc all prefixed tM_ for "tryMatch".
!
!    There are two potential downsides with this change:
!
!    - slightly longer runtime as we need to isolate and set or get individual
!      bits.  Clarion's bit operations are so fast that this time is negligible.
!      Furthermore we (that's the royal "we") have been able to combine some
!      checks by pre-merging bitmaps so using
!         tM_atomicOrLazy equate(2Ch) ! bits 2|3|5
!                                     ! qIsLazy | qIsAtomic | isAtomicGroup
!      where, for example, we previously had three checks
!          ~qIsAtomic and ~isAtomicGroup and ~qIsLazy
!      we can now do it in one check
!          ~band(flags, tM_atomicOrLazy)
!      so it is possible that on balance things net out timewise or even
!      possible that the new code is actually a *tiny* bit faster.
!
!    - more complex code.  Unfortunately a side effect of optimising is often
!      an increase in code complexity which makes things harder to understand
!      and therefore maintain. To mitigate this it is often good to increase
!      comment density (both for others and your future self). Here I have
!      maintained the old "equivalent" code as a comment to the right on each
!      line so one can (hopefully) quickly understand what is going on.
!
! 2026-03-21 version 1.07
!  - Change to allow \Z to handle a trailing lone CR (for old Mac files)
!  - Claude informed me that "most" regex engines' multiline mode only treats
!    \n (10) and \r (13) as line separators for ^/$, not VT (11) or FF (12).
!    VitRegex previously allowed for LF, VT, FF, CR so this has been changed
!    to just CR 13 and LF 10 for modern PCRE compatibility.
!  - in the previous version we did an optimisation on Lazy \R backtracking. I
!    realised we could do exactly the same on Greedy case and implemented it.
!  - in previous version (1.06) there was a change "check escaped literals are
!    in list '\[](){{}.*+?|^$' otherwise give warning but still treat
!    following char as a literal".  I now have found in
!      https://en.wikipedia.org/wiki/Perl_Compatible_Regular_Expressions
!    that "any non-alpha-numeric character may be escaped to mean its literal
!    value by prefixing a \ (backslash) before the character." so the warning
!    has been relaxed and only now occurs for alpha-numeric chars (that haven't
!    already been processed due to having a special meaning).
!
! 2026-03-16 version 1.06
!  - Change to returnStToPool to return null rather than set object ref to null
!    and also free value and lines queue on returning object to the pool
!  - optimisation of setting bitmaps for character classes - more cases where
!    we now do it in longs rather than bytes (so 8 operations rather than 32)
!  - check escaped literals are in list '\[](){{}.*+?|^$' otherwise give
!    warning but still treat following char as a literal
!  - optimise some code relating to recently added POSIX support
!  - some code cleanup and combining of separate tests
!  - now testing for Trailing backslash at end of pattern which will now
!    make compile fail with error:
!        '[VitRegex.compileRegex] Trailing backslash at end of pattern'
!  - check that pStart=1 before calling st.split() on pure literal noCase path
!  - optimisation: findPos:  remove redundant get(self.patterns, 1)
!  - optimisation: tryMatch: lazy \R re-walked from textPos every iteration,
!    but we can just use scanPos which is already tracking the exact
!    cumulative position.
!  - optimisation: ESCAPE SEQUENCES: use pre-calculated global bitmaps wherever
!    possible and add missing cases ('H', 'I', 'X', 'Y', 'Z')
!  - optimisation: analyseMinLength: in several places where it was getting
!    complex this simply threw up its arms and said "too complex" and took a
!    minimal conservative count.  This is now more sophisticated and uses
!    analyseSubPatternLengths to accurately calculate lengths for nested groups.
!    Note this does *not* alter the seach results but speeds things up by
!    allowing findPos to reject any text that is "too short" immediately.
!
! 2026-03-15 version 1.05
!  - Added support for POSIX character classes inside bracket expressions.
!  - Supported classes: [:digit:], [:alpha:], [:alnum:], [:space:], [:blank:],
!    [:lower:], [:upper:], [:xdigit:], [:punct:].
!  - Optimised POSIX compilation using pre-calculated 256-bit bitmaps.
!
! 2026-03-14 version 1.04
!  - added new anchors as suggested by MarkS.
!   \A (absolute start anchor),
!   \z (absolute end anchor),
!   \Z (end or before final newline anchor),
!   \G (contiguous/previous-match-end anchor)
!
! 2026-03-13 version 1.03
!  - couple of fixes and minor optimisations
!  - added remainingIters to groupStackQType used for iterations remaining
!    where we have {n} exact repeats
!
! 2026-03-11 version 1.02
!  - limit quantifier specs to less than a million (999999 is plenty)
!  - fix:  []] means "character class containing ]" as the first character
!          inside [...] should be treated as the literal ], not the closing
!          bracket. Fixed so now []] matches ] and [^]] matches anything except ]
!  - analyseMinLength previously bailed out when it hit top-level alternation
!    considering it "too complex".  This is fixed now to track minimum length
!    across *all* branches and use the smallest.
!  - fix: regex ^a(bc+|b[eh])g|.h$ on 'abh' should match bh
!  - fix: potential "nested groups" catastrophic backtracking problem
!
! 2026-03-10 version 1.01 - bugfix release (thanks to MarkS.)
!
! 2026-03-05 version 1.0 - first public release
!
! 2026-02-06 version initial beta 1
!
MEMBER

  Include('VitRegex.inc'),ONCE
  Include('StringTheory.inc'),ONCE

  map
    module ('')
      vrMemCmp  (long buf1,  long buf2, unsigned count), long, name('_memcmp'),dll(DLL_Mode)
      vrMemiCmp (long buf1,  long buf2, unsigned count), long, name('_memicmp'),dll(DLL_Mode) ! case insensitive
      vrMemSet  (long dest,  long char, unsigned count), long, proc, name('_memset'),dll(DLL_Mode)
      vrMemCpy  (long dest,  long src,  unsigned count), long, proc, name('_memcpy'),dll(DLL_Mode)
    end
    module ('user32')
      vrCharLowerBuff (long lpsz, ulong cch), ulong, pascal, raw, proc, name('CharLowerBuffA')
      vrCharUpperBuff (long lpsz, ulong cch), ulong, pascal, raw, proc, name('CharUpperBuffA')
    end
    module ('kernel32')
      vrGetACP (), ulong, pascal, raw, proc, name('GetACP')
      vrReadMemory (long hProcess, ulong lpAddress, long lpBuffer, ulong nSize, long lpRead), long, pascal, raw, proc, name('ReadProcessMemory')
      vrTickCount  (), long, pascal, name('GetTickCount')
    end
    vrFoldInit ()                                                    ! fills foldLower and foldUpper (once)
    vrFoldCmp  (long buf1, long buf2, long count), long              ! case insensitive compare: 0 = the same
    vrFindNoCase (*string pText, long pStart, *string pNeedle), long
    vrLowerSt  (StringTheory pSt)                                    ! lower case in place
    vrAddChar  (*string pSet, long pChar, bool pNoCase)              ! adds a character to a set of 256 bits
    vrPosixAt  (StringTheory pSt, long pPos), long                   ! does a [:name:] stand at pPos?
    vrAddLen   (long pSum, long pLen, long pTimes), long             ! pSum + pLen * pTimes, but never more than vrMaxLen
    vrDropSearchMsg (StringTheory pError)                            ! empties lastError when its message is about an earlier search
    vrSearchOk (vitRegex pRx, long pStart, string pMethod), bool     ! the start of match, matchAll and split: can they search?
    vrCrLfAt   (StringTheory pText, long pPos), bool                 ! does a CR LF stand at this place?
    vrNullText (vitRegex pRx, string pMethod)                        ! the text given to a search is a reference without an object
    vrPropertySet (vitRegex pRx, string pName, *string pSet), bool   ! the characters of a property, for \p{..}
  end

! Case mapping. ONE mapping is used everywhere a pattern is matched without regard to case: the one Windows gives
! for the system's ANSI code page, so that (?i) knows the accented letters too (in Windows-1252 an e-acute and an
! E-acute, for instance). foldLower[c+1] is the case key of character c (its lower case - see vrFoldInit for a code page
! where Windows lowers two letters of one case set to different letters), foldUpper[c+1] its upper case.
foldLower            string(256),static
foldUpper            string(256),static
foldAgrees           byte,static                                     ! 1: characters that _memicmp takes as equal have the same case key (see analyseAltLists)
vrMaxLen             equate(1000000000)                              ! the longest length counted: more than any text

! The case tables are filled when the program (or the DLL that holds VitRegex) starts: Clarion constructs this
! module-level object then, on the main thread, before any thread can make a VitRegex object. After that the tables
! are only read, so they need no lock. A VitRegex object declared GLOBAL in the program can be constructed before
! this module's data is set up, which then blanks the tables again: so this object always fills them, and an
! object's constructor fills them too while they are blank (judged by the upper case of a, which every ANSI code
! page has as A).
vrFoldStart          class
Construct              procedure()
                     end

! Pre-calculated character class bitmaps (256 bits = 32 bytes)
wordCharBitmap       string('<0,0,0,0,0,0,255,3,254,255,255,135,254,255,255,7,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static
wordCharLongs        long,dim(8),over(wordCharBitMap)
digitBitmap          string('<0,0,0,0,0,0,255,3,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static
digitLongs           long,dim(8),over(digitBitMap)
whitespaceBitmap     string('<0,38,0,0,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static
whitespaceLongs      long,dim(8),over(whitespaceBitmap)
hWhitespaceBitmap    string('<0,2,0,0,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0,0>'),static
hWhitespaceLongs     long,dim(8),over(hWhitespaceBitmap)
vWhitespaceBitmap    string('<0,60,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static
vWhitespaceLongs     long,dim(8),over(vWhitespaceBitmap)

! Zero-width token bitmap for fast isZeroWidthToken check
! Covers: N(^) E($) B(\b) V(\B) K(\K) P(\A) T(\z) J(\Z) F(\G)
zeroWidthTokenBitmap string('<0,0,0,0,0,0,0,0,100,76,81,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static

! POSIX specific bitmaps
alphaBitmap          string('<0,0,0,0,0,0,0,0,254,255,255,7,254,255,255,7,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static
alnumBitmap          string('<0,0,0,0,0,0,255,3,254,255,255,7,254,255,255,7,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static
lowerBitmap          string('<0,0,0,0,0,0,0,0,0,0,0,0,254,255,255,7,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static
upperBitmap          string('<0,0,0,0,0,0,0,0,254,255,255,7,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static
xdigitBitmap         string('<0,0,0,0,0,0,255,3,126,0,0,0,126,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static
blankBitmap          string('<0,2,0,0,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static
punctBitmap          string('<0,0,0,0,254,255,0,252,1,0,0,248,1,0,0,120,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static
cntrlBitmap          string('<255,255,255,255,0,0,0,0,0,0,0,0,0,0,0,128,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static
graphBitmap          string('<0,0,0,0,254,255,255,255,255,255,255,255,255,255,255,127,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static
printBitmap          string('<0,0,0,0,255,255,255,255,255,255,255,255,255,255,255,127,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static
asciiBitmap          string('<255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static

!===============================================================================
! vrFoldInit - fill the two case tables from Windows (system ANSI code page)
!===============================================================================
vrFoldInit  Procedure()
lowTab  string(256),auto
upTab   string(256),auto
keyTab  string(256),auto
codes   string(256),auto   ! every character at its own place
setOf   byte,dim(256),auto ! the smallest code of each character's case set
mixed   byte,dim(256)      ! 1 at the smallest code of a set whose members Windows lowers to different letters
x       long,auto
k       long,auto
moved   long,auto
  code
  loop x = 1 to 256
    lowTab[x] = chr(x - 1)
  end
  upTab = lowTab
  codes = lowTab
  loop x = 0 to 255  ! one at a time: in a longer text a double-byte Windows (Chinese, Japanese, Korean) reads some codes as pairs
    vrCharLowerBuff(address(lowTab) + x, 1)
    vrCharUpperBuff(address(upTab) + x, 1)
  end
  lowTab[1] = chr(0) ! character 0 stays character 0
  upTab[1] = chr(0)
  ! the case sets: a character, its lower case and its upper case belong together
  loop x = 1 to 256
    setOf[x] = x - 1
  end
  loop
    moved = false
    loop x = 1 to 256
      k = setOf[x]
      if setOf[val(lowTab[x]) + 1] < k then k = setOf[val(lowTab[x]) + 1].
      if setOf[val(upTab[x]) + 1] < k then k = setOf[val(upTab[x]) + 1].
      if setOf[x] <> k then setOf[x] = k ; moved = true.
      if setOf[val(lowTab[x]) + 1] <> k then setOf[val(lowTab[x]) + 1] = k ; moved = true.
      if setOf[val(upTab[x]) + 1] <> k then setOf[val(upTab[x]) + 1] = k ; moved = true.
    end
    if ~moved then break.
  end
  loop x = 1 to 256
    if lowTab[x] <> lowTab[setOf[x] + 1] then mixed[setOf[x] + 1] = 1.
  end
  ! the key: the Windows lower case, or in a mixed set the set's smallest code
  loop x = 1 to 256
    if mixed[setOf[x] + 1]
      keyTab[x] = chr(setOf[x])
    else
      keyTab[x] = lowTab[x]
    end
  end
  foldLower = keyTab
  foldUpper = upTab
  moved = true       ! do the two ways of vrFoldCmp agree on every pair of characters?
  loop x = 0 to 254
    loop k = x + 1 to 255
      if keyTab[x + 1] = keyTab[k + 1] then cycle.
      if vrMemiCmp(address(codes) + x, address(codes) + k, 1) = 0 then moved = false ; break.
    end
    if ~moved then break.
  end
  foldAgrees = moved

!===============================================================================
! vrFoldStart.Construct - fill the case tables when the program starts
!===============================================================================
vrFoldStart.Construct  Procedure()
  code
  vrFoldInit() ! always: see the note above vrFoldStart

!===============================================================================
! vrFoldCmp - compare two pieces of memory without regard to case
!===============================================================================
! Returns 0 when they are the same, not 0 when they differ (as _memicmp does).
! _memicmp is asked first: it is fast and knows A-Z. Only when it says "differ"
! are the bytes looked at through the case table, which also knows the letters
! above 127 - and that look stops at the first byte that really differs.
!===============================================================================
vrFoldCmp  Procedure(long buf1, long buf2, long count)
x   long,auto
b1  byte,auto
b2  byte,auto
  code
  if vrMemiCmp(buf1, buf2, count) = 0 then return 0.
  loop x = 0 to count - 1
    peek(buf1 + x, b1)
    peek(buf2 + x, b2)
    if b1 <> b2 and foldLower[b1 + 1] <> foldLower[b2 + 1] then return 1.
  end
  return 0

!===============================================================================
! vrFindNoCase - find a lowered text in a text, without regard to case
!===============================================================================
! Returns the first place at or after pStart where pNeedle (already lowered by vrLowerSt) stands in pText without
! regard to case, or 0. It looks only as far as that place, so a loop of findPos calls along one text costs as much
! as one walk over it (lowering a copy of the text on every call made such a loop slow with the square of the
! length).
!===============================================================================
vrFindNoCase  Procedure(*string pText, long pStart, *string pNeedle)
x     long,auto
last  long,auto
first string(1),auto
  code
  last = size(pText) - size(pNeedle) + 1
  if pStart < 1 then pStart = 1.
  first = pNeedle[1]
  loop x = pStart to last
    if foldLower[val(pText[x]) + 1] <> first then cycle.
    if size(pNeedle) = 1 or vrFoldCmp(address(pText) + x, address(pNeedle) + 1, size(pNeedle) - 1) = 0 then return x.
  end
  return 0

!===============================================================================
! vrLowerSt - lower case a StringTheory value in place, by the same mapping
!===============================================================================
vrLowerSt  Procedure(StringTheory pSt)
x  long,auto
  code
  loop x = 1 to pSt._dataEnd
    pSt.valuePtr[x] = foldLower[val(pSt.valuePtr[x]) + 1]
  end

!===============================================================================
! vrAddLen - pSum + pLen * pTimes for the lengths worked out from a pattern, held at vrMaxLen
!===============================================================================
! (a pattern such as (?:[ab]{65536}){65535} asks for more characters than a LONG can count)
!===============================================================================
vrAddLen   Procedure(long pSum, long pLen, long pTimes)
total  real,auto
  code
  total = pLen
  total = total * pTimes + pSum
  if total > vrMaxLen then return vrMaxLen.
  return total

!===============================================================================
! vrAddChar - put a character in a set of 256 bits; without regard to case: every character of its case set
!===============================================================================
vrAddChar  Procedure(*string pSet, long pChar, bool pNoCase)
setBytes  byte,dim(32),over(pSet)
fold      long,auto
y         long,auto
  code
  setBytes[bshift(pChar, -3) + 1] = bor(setBytes[bshift(pChar, -3) + 1], bshift(1, band(pChar, 7)))
  if pNoCase
    fold = val(foldLower[pChar + 1])
    loop y = 0 to 255
      if val(foldLower[y + 1]) = fold
        setBytes[bshift(y, -3) + 1] = bor(setBytes[bshift(y, -3) + 1], bshift(1, band(y, 7)))
      end
    end
  end

!===============================================================================
! vrPosixAt - 1 when a POSIX name, as [:digit:] or [:^digit:], stands at pPos of the class text, else 0
!             (a name that is not known, as [:digit :], counts too: the class reader refuses it)
!===============================================================================
vrPosixAt  Procedure(StringTheory pSt, long pPos)
x  long,auto
  code
  if pPos + 4 > pSt._dataEnd then return 0.
  if pSt.valuePtr[pPos] <> '[' or pSt.valuePtr[pPos+1] <> ':' then return 0.
  x = pPos + 2
  if pSt.valuePtr[x] = '^' then x += 1.
  pPos = x                     ! where the name itself starts
  loop while x < pSt._dataEnd
    case val(pSt.valuePtr[x])
    of 58                      ! ':'
      return choose(pSt.valuePtr[x+1] = ']' and x > pPos)
    of 91 orof 92 orof 93      ! [ \ ]: not a name
      return 0
    end
    x += 1                     ! any other character belongs to the name, as in the class reader
  end
  return 0

!===============================================================================
! vrDropSearchMsg - empty lastError when its message is about an earlier search
!===============================================================================
! A message of compileRegex stays: it speaks of the pattern, which is still the same.
!===============================================================================
vrDropSearchMsg  Procedure(StringTheory pError)
x  long,auto
  code
  if pError._dataEnd < 12 or pError.valuePtr[1 : 10] <> '[VitRegex.' then return.
  x = pError.findByte(93) ! ']'
  if x < 12 then return.
  case pError.valuePtr[11 : x - 1]
  of 'findPos' orof 'tryMatch' orof 'match' orof 'matchAll' orof 'split' orof 'getGroup'
    pError._dataEnd = 0
  end

!===============================================================================
! vrSearchOk - the start of match, matchAll and split
!===============================================================================
! What an earlier search left behind goes: its groups, its limit flags and its message. Returns false, with the
! reason in lastError, when there is no pattern to search with or pStart is below 1. (findPos does the same itself.)
!===============================================================================
vrSearchOk  Procedure(vitRegex pRx, long pStart, string pMethod)
  code
  pRx.initialiseMatchGroups()
  pRx.recursionExceeded = false
  pRx.flowStepsExceeded = false
  pRx.searchTimedOut    = false
  vrDropSearchMsg(pRx.lastError)
  if pRx.compilerRetCode and pStart > 0 then return true.

  pRx.matchedText &= null                      ! the caller may just have replaced the text this pointed into
  if pRx.compilerRetCode
    pRx.lastError.setValue('[VitRegex.' & pMethod & '] called with a start position below 1. You may need to explicitly set start position (usually to 1) to avoid calling wrong overload.')
    pRx.lastError.trace()
  elsif ~pRx.lastError._dataEnd                ! (after a failed compile its own message stays: it says what is wrong)
    pRx.lastError.setValue('[VitRegex.' & pMethod & '] no pattern is compiled: compileRegex was not called, or it failed')
    pRx.lastError.trace()
  end
  return false

!===============================================================================
! vrNullText - the text given to a search is a StringTheory reference that has no object
!===============================================================================
! Reading such a text would end the program. The search finds nothing instead, and lastError says why. What an earlier search
! left behind goes, as in every search. A message that no pattern is compiled comes first and stays.
!===============================================================================
vrNullText  Procedure(vitRegex pRx, string pMethod)
  code
  if ~vrSearchOk(pRx, 1, pMethod) then return.
  pRx.matchedText &= null
  pRx.lastError.setValue('[VitRegex.' & pMethod & '] the StringTheory given as the text is NULL: the reference has no object (was NEW forgotten?)')
  pRx.lastError.trace()

!===============================================================================
! vrCrLfAt - does a CR LF stand at this place of the text?
!===============================================================================
! matchAll, split and replace ask it after an empty match. The place between the CR and the LF is then no place for
! another empty match: a CR LF is one line end. A match that takes text is still found there, as the LF by x*|\n.
!===============================================================================
vrCrLfAt  Procedure(StringTheory pText, long pPos)
  code
  if pPos < 1 or pPos >= pText._dataEnd then return false.
  if pText.valuePtr[pPos] = '<13>' and pText.valuePtr[pPos + 1] = '<10>' then return true.
  return false

!===============================================================================
! vrPropertySet - the characters that have a property, for \p{..}
!===============================================================================
! A character is one byte here. What it is depends on the Windows code page: the byte 233 is a small letter in 1252 and a
! Cyrillic one in 1251. The two tables hold, for the 256 bytes of a code page, the general category and the script
! that Unicode gives to the character the byte stands for, one letter each:
!   A Lu  B Ll  C Lt  D Lm  E Lo   F Mn  G Mc  H Me   I Nd  J Nl  K No   L Pc  M Pd  N Ps  O Pe  P Pi  Q Pf  R Po
!   S Sm  T Sc  U Sk  V So   W Zs  X Zl  Y Zp   Z Cc  a Cf  b Cn
!   C Common  L Latin  G Greek  Y Cyrillic  H Hebrew  A Arabic  T Thai  I Inherited  U Unknown
! In any other code page (UTF-8, or one of two bytes a character) only the first 128 characters are known.
! Gives false when there is no property of that name.
!===============================================================================
vrPropertySet  Procedure(vitRegex pRx, string pName, *string pSet) !, bool
!===============================================================================
propName      string(40)
cats          string(256),auto
scripts       string(256),auto
wanted        string(30)                                           ! the categories asked for
script        string(1)                                            ! or the script
extra         string(8)                                            ! and characters of their own
prefix        string(1)                                            ! the word before = or :, G = a category, S = a script
page          long,auto
x             long,auto
y             long,auto
  code
  y = 0
  loop x = 1 to size(pName)
    case val(pName[x])
    of 32 orof 95 orof 45 ! blanks, _ and - in a name do not count
      cycle
    end
    y += 1
    if y > size(propName) then return false.
    propName[y] = lower(pName[x])
  end
  if ~y then return false.
  x = instring('=', propName, 1, 1)
  if ~x then x = instring(':', propName, 1, 1).
  if x > 1 and x < size(propName)
    case propName[1 : x - 1]
    of 'gc' orof 'generalcategory' orof 'category' ; prefix = 'G'
    of 'sc' orof 'script'                          ; prefix = 'S'
    else
      return false
    end
    propName = propName[x + 1 : size(propName)]
  end

  cats[1 : 128]    = 'ZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZWRRRTRRRNORSRMRRIIIIIIIIIIRRSSSRRAAAAAAAAAAAAAAAAAAAAAAAAAANROULUBBBBBBBBBBBBBBBBBBBBBBBBBBNSOSZ'
  scripts[1 : 128] = 'CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCLLLLLLLLLLLLLLLLLLLLLLLLLLCCCCCCLLLLLLLLLLLLLLLLLLLLLLLLLLCCCCC'
  page = pRx.codePage
  if ~page then page = vrGetACP().
  case page
  of 874
    cats[129 : 256]    = 'TZZZZRZZZZZZZZZZZPQPQRMMZZZZZZZZWEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEFEEFFFFFFFbbbbTEEEEEEDFFFFFFFFRIIIIIIIIIIRRbbbb'
    scripts[129 : 256] = 'CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTTUUUUCTTTTTTTTTTTTTTTTTTTTTTTTTTTTUUUU'
  of 1250
    cats[129 : 256]    = 'TZNZNRRRZRAPAAAAZPQPQRMMZVBQBBBBWDUATAVRUVAPSaVAVSUBUBRRUBBQAUBBAAAAAAAAAAAAAAAAAAAAAAASAAAAAAABBBBBBBBBBBBBBBBBBBBBBBBSBBBBBBBU'
    scripts[129 : 256] = 'CCCCCCCCCCLCLLLLCCCCCCCCCCLCLLLLCCCLCLCCCCLCCCCLCCCLCCCCCLLCLCLLLLLLLLLLLLLLLLLLLLLLLLLCLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLCLLLLLLLC'
  of 1251
    cats[129 : 256]    = 'AANBNRRRTRAPAAAABPQPQRMMZVBQBBBBWABATAVRAVAPSaVAVSABBBRRBVBQBABBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB'
    scripts[129 : 256] = 'YYCYCCCCCCYCYYYYYCCCCCCCCCYCYYYYCYYYCYCCYCYCCCCYCCYYYCCCYCYCYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYYY'
  of 1252
    cats[129 : 256]    = 'TZNBNRRRDRAPAZAZZPQPQRMMUVBQBZBAWRTTTTVRUVEPSaVUVSKKUBRRUKEQKKKRAAAAAAAAAAAAAAAAAAAAAAASAAAAAAABBBBBBBBBBBBBBBBBBBBBBBBSBBBBBBBB'
    scripts[129 : 256] = 'CCCLCCCCCCLCLCLCCCCCCCCCCCLCLCLLCCCCCCCCCCLCCCCCCCCCCCCCCCLCCCCCLLLLLLLLLLLLLLLLLLLLLLLCLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLCLLLLLLLL'
  of 1253
    cats[129 : 256]    = 'TZNBNRRRZRZPZZZZZPQPQRMMZVZQZZZZWUATTTVRUVbPSaVMVSKKUBRRAAAQAKAABAAAAAAAAAAAAAAAAAbAAAAAAAAABBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBb'
    scripts[129 : 256] = 'CCCLCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCGCCCCCCCUCCCCCCCCCGCCCGGGCGCGGGGGGGGGGGGGGGGGGGGUGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGU'
  of 1254
    cats[129 : 256]    = 'TZNBNRRRDRAPAZZZZPQPQRMMUVBQBZZAWRTTTTVRUVEPSaVUVSKKUBRRUKEQKKKRAAAAAAAAAAAAAAAAAAAAAAASAAAAAAABBBBBBBBBBBBBBBBBBBBBBBBSBBBBBBBB'
    scripts[129 : 256] = 'CCCLCCCCCCLCLCCCCCCCCCCCCCLCLCCLCCCCCCCCCCLCCCCCCCCCCCCCCCLCCCCCLLLLLLLLLLLLLLLLLLLLLLLCLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLCLLLLLLLL'
  of 1255
    cats[129 : 256]    = 'TZNBNRRRDRZPZZZZZPQPQRMMUVZQZZZZWRTTTTVRUVSPSaVUVSKKUBRRUKSQKKKRFFFFFFFFFFbFFFMFRFFREEERRbbbbbbbEEEEEEEEEEEEEEEEEEEEEEEEEEEbbaab'
    scripts[129 : 256] = 'CCCLCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCHHHHHHHHHHUHHHHHHHHHHHHHHUUUUUUUHHHHHHHHHHHHHHHHHHHHHHHHHHHUUCCU'
  of 1256
    cats[129 : 256]    = 'TENBNRRRDREPAEEEEPQPQRMMEVEQBaaEWRTTTTVRUVEPSaVUVSKKUBRRUKRQKKKREEEEEEEEEEEEEEEEEEEEEEESEEEEDEEEBEBEEEEBBBBBEEBBFFFFBFFSFBFBBaaE'
    scripts[129 : 256] = 'CACLCCCCCCACLAAAACCCCCCCACACLIIACCCCCCCCCCACCCCCCCCCCCCCCCCCCCCCAAAAAAAAAAAAAAAAAAAAAAACAAAACAAALALAAAALLLLLAALLIIIILIICILILLCCA'
  of 1257
    cats[129 : 256]    = 'TZNZNRRRZRZPZUDUZPQPQRMMZVZQZUUZWbTTTbVRAVAPSaVAVSKKUBRRBKBQKKKBAAAAAAAAAAAAAAAAAAAAAAASAAAAAAABBBBBBBBBBBBBBBBBBBBBBBBSBBBBBBBU'
    scripts[129 : 256] = 'CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCUCCCUCCLCLCCCCLCCCCCCCCLCLCCCCLLLLLLLLLLLLLLLLLLLLLLLLCLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLCLLLLLLLC'
  of 1258
    cats[129 : 256]    = 'TZNBNRRRDRZPAZZZZPQPQRMMUVZQBZZAWRTTTTVRUVEPSaVUVSKKUBRRUKEQKKKRAAAAAAAAAAAAFAAAAAFAAAASAAAAAAFBBBBBBBBBBBBBFBBBBBFBBBBSBBBBBBTB'
    scripts[129 : 256] = 'CCCLCCCCCCCCLCCCCCCCCCCCCCCCLCCLCCCCCCCCCCLCCCCCCCCCCCCCCCLCCCCCLLLLLLLLLLLLILLLLLILLLLCLLLLLLILLLLLLLLLLLLLILLLLLILLLLCLLLLLLCL'
  else
    cats[129 : 256]    = all('b', 128)
    scripts[129 : 256] = all('U', 128)
  end

  case propName
  of 'any'                                          ;  wanted = 'ABCDEFGHIJKLMNOPQRSTUVWXYZab'
  of 'assigned'                                     ;  wanted = 'ABCDEFGHIJKLMNOPQRSTUVWXYZa'
  of 'l'  orof 'letter'                             ;  wanted = 'ABCDE'
  of 'l&' orof 'lc' orof 'casedletter'              ;  wanted = 'ABC'
  of 'lu' orof 'uppercaseletter'                    ;  wanted = choose(~pRx.noCase, 'A', 'ABC') ! without regard to case any letter that has a case
  of 'll' orof 'lowercaseletter'                    ;  wanted = choose(~pRx.noCase, 'B', 'ABC')
  of 'lt' orof 'titlecaseletter'                    ;  wanted = choose(~pRx.noCase, 'C', 'ABC')
  of 'lm' orof 'modifierletter'                     ;  wanted = 'D'
  of 'lo' orof 'otherletter'                        ;  wanted = 'E'
  of 'm'  orof 'mark' orof 'combiningmark'          ;  wanted = 'FGH'
  of 'mn' orof 'nonspacingmark'                     ;  wanted = 'F'
  of 'mc' orof 'spacingmark'                        ;  wanted = 'G'
  of 'me' orof 'enclosingmark'                      ;  wanted = 'H'
  of 'n'  orof 'number'                             ;  wanted = 'IJK'
  of 'nd' orof 'decimalnumber' orof 'digit'         ;  wanted = 'I'
  of 'nl' orof 'letternumber'                       ;  wanted = 'J'
  of 'no' orof 'othernumber'                        ;  wanted = 'K'
  of 'p'  orof 'punctuation' orof 'punct'           ;  wanted = 'LMNOPQR'
  of 'pc' orof 'connectorpunctuation'               ;  wanted = 'L'
  of 'pd' orof 'dashpunctuation'                    ;  wanted = 'M'
  of 'ps' orof 'openpunctuation'                    ;  wanted = 'N'
  of 'pe' orof 'closepunctuation'                   ;  wanted = 'O'
  of 'pi' orof 'initialpunctuation'                 ;  wanted = 'P'
  of 'pf' orof 'finalpunctuation'                   ;  wanted = 'Q'
  of 'po' orof 'otherpunctuation'                   ;  wanted = 'R'
  of 's'  orof 'symbol'                             ;  wanted = 'STUV'
  of 'sm' orof 'mathsymbol'                         ;  wanted = 'S'
  of 'sc' orof 'currencysymbol'                     ;  wanted = 'T'
  of 'sk' orof 'modifiersymbol'                     ;  wanted = 'U'
  of 'so' orof 'othersymbol'                        ;  wanted = 'V'
  of 'z'  orof 'separator'                          ;  wanted = 'WXY'
  of 'zs' orof 'spaceseparator'                     ;  wanted = 'W'
  of 'zl' orof 'lineseparator'                      ;  wanted = 'X'
  of 'zp' orof 'paragraphseparator'                 ;  wanted = 'Y'
  of 'c'  orof 'other'                              ;  wanted = 'Zab'
  of 'cc' orof 'control' orof 'cntrl'               ;  wanted = 'Z'
  of 'cf' orof 'format'                             ;  wanted = 'a'
  of 'cn' orof 'unassigned'                         ;  wanted = 'b'
  of 'xan'                                          ;  wanted = 'ABCDEIJK'
  of 'xwd'                                          ;  wanted = 'ABCDEIJK' ;                    extra = '_'
  of 'xsp' orof 'xps' orof 'space' orof 'whitespace' ; wanted = 'WXY'     ;                     extra = '<9,10,11,12,13>'
  of 'common'                                       ;  script = 'C'
  of 'latin' orof 'latn'                            ;  script = 'L'
  of 'greek' orof 'grek'                            ;  script = 'G'
  of 'cyrillic' orof 'cyrl'                         ;  script = 'Y'
  of 'hebrew' orof 'hebr'                           ;  script = 'H'
  of 'arabic' orof 'arab'                           ;  script = 'A'
  of 'thai'                                         ;  script = 'T'
  of 'inherited' orof 'zinh'                        ;  script = 'I'
  else
    return false
  end
  if prefix = 'S' and ~script then return false.
  if prefix = 'G' and script then return false.

  clear(pSet, -1)
  loop x = 0 to 255
    if script
      if scripts[x + 1] <> script then cycle.
    elsif ~instring(cats[x + 1], clip(wanted), 1, 1)
      if ~extra or x = 32 or ~instring(chr(x), clip(extra), 1, 1) then cycle.
    end
    pSet[bshift(x, -3) + 1] = chr(bor(val(pSet[bshift(x, -3) + 1]), bshift(1, band(x, 7))))
  end
  return true

!===============================================================================
! VitRegex.construct - Constructor
!===============================================================================
! Initializes all queues and StringTheory objects.
!===============================================================================
vitRegex.construct Procedure()
!===============================================================================
  code
  self.maxRecursionDepth = 3500                ! an object made with NEW does not get the initial values of the CLASS data,
  self.maxFlowSteps      = 100000              ! so the limits are set here as well (with 0 almost no pattern could match)
  self.maxMatchSteps     = 10000000
  self.textHeld      = false
  self.maxSearchTime     = 0                   ! no limit
  self.traceMaxChars     = 0                   ! no limit
  self.stPool           &= new stPoolQType     ! Object pool for StringTheory reuse
  self.patterns         &= new patternQType    ! Compiled pattern tokens
  self.matchGroups      &= new matchGroupQType ! Match results (remember: [1]=Group 0, [2]=Group 1, etc.)
  self.posArray         &= new VitDynaLong     ! dynamic array of position longs
  self.capArray         &= new VitDynaLong     ! the captures saved by the match of a group one repetition at a time
  self.capNow           &= new VitDynaLong     ! the captures while a search runs, and where each group matched once began
  self.stackMem         &= new VitDynaLong     ! the stack of the repeated groups that are open
  self.flowMemo         &= new VitDynaLong     ! the failures noted for a repeated group (see knownFail)
  self.stackTop          = 0
  self.stackMax          = 0
  self.initialiseMatchGroups()                 ! gives the captures their first memory

  self.lastError        &= new StringTheory    ! Error messages
  self.compiledPattern  &= new StringTheory    ! Stores original pattern
  self.stTmp            &= new StringTheory    ! Temp workspace
  self.groupNames       &= new StringTheory    ! Named groups ([1]=name for Group 1, [2]=Group 2, etc.)
  self.literalPrefix    &= new StringTheory
  self.literalSuffix    &= new StringTheory
  self.requiredToken    &= new StringTheory
  self.behindText       &= new StringTheory
  self.lbSets           &= new StringTheory    ! the character sets of the lookbehinds
  self.newPattern       &= new StringTheory    ! see rewritePattern
  self.codePage          = 0                   ! that of Windows
  self.altTabs          &= new StringTheory    ! the tables of the lists of alternatives that each begin with a literal
  if foldUpper[98] <> 'A' then vrFoldInit().   ! the case tables are still blank (see the note above vrFoldStart)

!===============================================================================
! VitRegex.destruct - Destructor
!===============================================================================
! Cleans up all allocated memory.
! IMPORTANT: Disposes stPool LAST to ensure pattern values are returned first.
!===============================================================================
vitRegex.destruct Procedure()
!===============================================================================
x long,auto
  code
  ! Free pattern values (RETURNS StringTheory objects to pool)
  self.freePatterns()
  dispose(self.patterns)

  ! Dispose queues
  dispose(self.matchGroups)

  ! Dispose VitDynaLong objects
  dispose(self.posArray)
  dispose(self.capArray)
  dispose(self.capNow)
  dispose(self.stackMem)
  dispose(self.flowMemo)

  ! Dispose StringTheory objects
  dispose(self.lastError)
  dispose(self.compiledPattern)
  dispose(self.stTmp)
  dispose(self.groupNames)
  dispose(self.literalPrefix)
  dispose(self.literalSuffix)
  dispose(self.requiredToken)
  dispose(self.behindText)
  dispose(self.lbSets)
  dispose(self.altTabs)
  dispose(self.newPattern)
  dispose(self.passedText)
  dispose(self.lowerText)

  ! Clear out stPool LAST (after all pattern values returned)
  loop x = 1 to records(self.stPool)
    get(self.stPool,x)
    dispose(self.stPool.st)
  end
  dispose(self.stPool)

!===============================================================================
! VitRegex.freePatterns - Release Pattern Memory
!===============================================================================
! RETURNS all StringTheory objects in patterns to the pool for reuse.
! This is a memory optimisation to avoid constant allocation/deallocation.
!===============================================================================
vitRegex.freePatterns  Procedure()
!===============================================================================
x long,auto
  code
  loop x = 1 to records(self.patterns)
    get(self.patterns, x)
    ! Return the StringTheory to the pool (don't dispose it)
    self.patterns.value &= self.returnStToPool(self.patterns.value)
  end
  free(self.patterns)

!===============================================================================
! VitRegex.initialiseMatchGroups - Reset Match Positions
!===============================================================================
! Clears startPos and endPos but KEEPS groupID intact.
! Used before each match attempt to reset state while preserving structure.
! While a search runs tryMatch keeps the captures in memory, not in the queue (see capAddr in the .inc):
! that memory is made ready and cleared here as well.
!===============================================================================
vitRegex.initialiseMatchGroups  Procedure()
!===============================================================================
x             long,auto
  code
  loop x = 1 to records(self.matchGroups)
    get(self.matchGroups, x)
    if self.matchGroups.startPos or self.matchGroups.endPos ! (a group that holds nothing is left as it is)
      self.matchGroups.startPos = 0                         ! Reset to "not matched"
      self.matchGroups.endPos = 0                           ! Reset to "not matched"
      put(self.matchGroups)
    end
  end
  self.capCount  = records(self.matchGroups)
  self.lastToken = records(self.patterns)
  self.capNow.set(self.capCount * 3 + 1, 0)                 ! room: two longs a group for its capture, one more a group for where it began
  self.capAddr  = address(self.capNow.intArraySt.valuePtr)
  self.openAddr = self.capAddr + bshift(self.capCount, 3)
  vrMemSet(self.capAddr, 0, bshift(self.capCount, 3))       ! no group has matched

!===============================================================================
! VitRegex.storeMatchGroups - the captures of the search go into matchGroups
!===============================================================================
! Called by tryMatch when the end of the whole pattern is reached. The start of the whole match (group 0)
! is set by findPos afterwards.
!===============================================================================
vitRegex.storeMatchGroups  Procedure()
!===============================================================================
x             long,auto
s             long,auto
e             long,auto
  code
  loop x = 1 to self.capCount
    get(self.matchGroups, x)
    if errorcode() then break.
    peek(self.capAddr + bshift(x - 1, 3), s)
    peek(self.capAddr + bshift(x - 1, 3) + 4, e)
    if self.matchGroups.startPos <> s or self.matchGroups.endPos <> e
      self.matchGroups.startPos = s
      self.matchGroups.endPos   = e
      put(self.matchGroups)
    end
  end

!===============================================================================
! VitRegex.pushGroup - a new entry on the stack of the repeated groups
!===============================================================================
! The stack is kept in memory, six longs an entry (see stackAddr in the .inc). tryMatch reads the top entry
! and takes it off by itself; only adding one is a call, because the memory may have to grow.
!===============================================================================
vitRegex.pushGroup  Procedure(long pGroupID, long pTextPos, long pPatternPos, long pIters, long pDone, long pFlow)
!===============================================================================
a             long,auto
  code
  if self.stackTop >= self.stackMax
    self.stackMem.set((self.stackTop + 1) * 6, 0) ! room for one more entry (the array at least doubles when it grows)
    self.stackMax  = bshift(self.stackMem.intArraySt._dataEnd, -2) / 6
    self.stackAddr = address(self.stackMem.intArraySt.valuePtr) - 24
  end
  self.stackTop += 1
  a = self.stackAddr + self.stackTop * 24
  poke(a,      pGroupID)
  poke(a + 4,  pTextPos)
  poke(a + 8,  pPatternPos)
  poke(a + 12, pIters)
  poke(a + 16, pDone)
  poke(a + 20, pFlow)

!===============================================================================
! VitRegex.knownFail - failures of a repeated group that is matched by flow-through
!===============================================================================
! (.*)+\d can divide a text without a digit into repetitions in a great many ways, twice as many with every
! character more. But when one repetition is complete, what is still to be matched depends only on the closing
! bracket, the place in the text and the number of repetitions complete (all numbers from the minimum on are the
! same when there is no maximum), not on how that place was reached. So when it has failed once it fails always:
! tryMatch notes it here (pNote = true) and asks here (pNote = false; true = it is known to fail).
! That holds when
!   - the pattern has no backreference: nothing else that is matched depends on what the groups captured
!   - what is matched is the whole pattern, not the contents of a lookaround or of an atomic or possessive group
!   - each repeated group around it that is still open has no maximum, meets its minimum with the repetition it is
!     in, and that repetition has taken a character: then it can always go on, or end, whatever its number is
!   - no limit was met since this attempt began: the "no" is certain then. (It holds for the later places of the same
!     search too, where the pattern is tried again.)
! A failed attempt leaves nothing behind, so an answer "no" given at once is the same as one found by trying.
!
! A repeated group matched one repetition at a time (Strategy 2, a greedy group with no maximum) notes here as well,
! with the number -1: the ends of its repetitions. No place is left out as a START because of it. When every number of
! repetitions has been tried from one start and each failed, then from the end of any of them (from the minimum on)
!   - the repetitions that follow are the same ones, whatever the start was: each takes the first way it can match, and
!     that depends only on the place it begins at
!   - what comes after the group has been tried at that end and at every later one, and failed.
! So a later start whose repetitions come to such an end needs to go no further: it tries the ends before it only. For a
! possessive group, which tries the last end alone, the whole group fails. The conditions above hold for this too.
! The nearest 256 ends are noted there. When there are more, about 500 spread over all are noted with the number -2 in
! 4096 entries of their own, so that a start behind the nearest ones soon comes to a noted end too. (No more than that:
! several starts can run over different ends, as in (?:\w,\w,)+; and would replace what the others have noted.)
! There are 4096 entries of four longs: the search, the closing bracket, the place and the number. A new one
! replaces what stood there; then the work is done again, and the answer is the same.
!===============================================================================
vitRegex.knownFail  Procedure(long pClose, long pTextPos, long pPatternEnd, long pCount, bool pNote) !, bool, proc
!===============================================================================
a             long,auto
v             long,auto
x             long,auto
e             long,auto
  code
  if ~self.noBackref or pPatternEnd <> self.lastToken or self.lookbehindPatEnd or self.possessiveOpen then return false.
  if self.flowMemo.intArraySt &= null
    if ~pNote then return false.
    self.flowMemo.set(32768, 0)         ! (all entries are cleared: no search has the number 0)
  end
  a = address(self.flowMemo.intArraySt.valuePtr) + bshift(band(pTextPos + pCount * 67 + pClose * 1021, 4095), 4)
  if pCount = -2 then a = address(self.flowMemo.intArraySt.valuePtr) + 65536 + bshift(band(bxor(pTextPos, bshift(pTextPos, -12)), 4095), 4). ! the far ends: the second part
  if pNote
    if self.limitFallbacks <> self.flowMemoFrom then return false.
  else
    peek(a, v)
    if v <> self.flowMemoStamp then return false.
    peek(a + 4, v)
    if v <> pClose then return false.
    peek(a + 8, v)
    if v <> pTextPos then return false.
    peek(a + 12, v)
    if v <> pCount then return false.
  end

  ! The repeated groups around this one (its own entry is still on the stack when tryMatch asks, not when it notes)
  loop x = 1 to self.stackTop - choose(~pNote and pCount >= 0)
    e = self.stackAddr + x * 24
    peek(e + 20, v)
    if ~v then return false.                       ! an exact count
    peek(e + 4, v)
    if v >= pTextPos then return false.            ! its repetition has taken nothing yet
    peek(e + 8, v)
    get(self.patterns, v)
    v = self.patterns.linkIndex
    if v <= pClose then return false.
    get(self.patterns, v)
    peek(e + 16, v)
    if self.patterns.quantMax <> -1 or v + 1 < self.patterns.quantMin then return false.
  end

  if pNote
    poke(a,      self.flowMemoStamp)
    poke(a + 4,  pClose)
    poke(a + 8,  pTextPos)
    poke(a + 12, pCount)
  end
  return true

!===============================================================================
! VitRegex.start - Reset All State
!===============================================================================
! Prepares the engine for a new pattern compilation.
! Clears all previous state including patterns, groups, and mode flags.
!===============================================================================
vitRegex.start  Procedure()
!===============================================================================
  code
  self.freePatterns()                  ! Return StringTheory objects to pool
  free(self.matchGroups)               ! Clear match results
  self.stackTop = 0                    ! Clear backtracking stack

  self.compiledPattern._dataEnd = 0    ! free()     ! Clear stored pattern
  self.lastError._dataEnd = 0          ! free()     ! Clear errors
  self.groupNames.freeLines()          ! Clear named groups lines

  ! Reset counters and flags
  self.compilerRetCode   = false       ! no pattern is compiled now
  self.recursionExceeded = false       ! and no search was made with the next one
  self.flowStepsExceeded = false
  self.searchTimedOut    = false
  self.groupCounter = 0
  self.reqdTok1Pos  = 0
  self.noCase       = false
  self.multiLine    = false
  self.dotAll       = false
  self.extendedMode = false

  self.literalPrefix._dataEnd = 0      ! free()
  self.literalPrefixNoCase  = false
  self.literalSuffix._dataEnd = 0      ! free()
  self.literalSuffixNoCase  = false
  self.requiredToken.free(true)        ! value and the lines queue (the required tokens are kept in the lines)
  self.lbSets._dataEnd = 0             ! free()
  self.altTabs._dataEnd = 0            ! free()
  self.requiredTokenNoCase :=: false   ! clear the array
  self.minMatchLength = 0              ! Reset minimum match length
  self.hasTopAlternation = false
  clear(self.firstCharSet,-1)          ! Reset first character set bitmap
  self.hasFirstCharSet = false         ! Reset first char set flag
  self.hasLeadRun      = false
  self.noBackref       = false
  self.plainSearch     = false
  self.behindText._dataEnd = 0         ! free()
  self.behindTextNoCase = false
  self.mustEnd         = false
  self.prefixAt        = 1
  self.isPureLiteral   = false
  self.lowerTextNeeded = false

!===============================================================================
! VitRegex.compileRegex (overloads)
!===============================================================================
vitRegex.compileRegex  Procedure(string pRegex)
!===============================================================================
  code
  return self.compileRegex(pRegex)

vitRegex.compileRegex  Procedure(StringTheory pRegex)
  code
  if pRegex &= null
    self.start()    ! nothing is compiled now, as after every pattern that is refused
    self.compilerRetCode = false
    self.lastError.setValue('[VitRegex.compileRegex] the StringTheory given as the pattern is NULL: the reference has no object (was NEW forgotten?)')
    self.lastError.trace()
    return false
  end
  return self.compileRegex(pRegex.getValuePtr())

!===============================================================================
! VitRegex.compileRegex - Main Pattern Compiler
!===============================================================================
! Converts a regex pattern string into internal token-based representation.
!
! COMPILATION PROCESS:
! 1. Parse pattern character by character
! 2. Identify tokens (literals, special chars, groups, etc.)
! 3. Handle escape sequences (\d, \w, \s, etc.)
! 4. Process inline modifiers (?i), (?m), (?s), (?x)
! 5. Track groups and assign group IDs
! 6. Store named groups with proper indexing
! 7. Build patterns queue with all tokens
!
! INDEXING:
!   - matchGroups[1] = Group 0 (full match) - created here
!   - matchGroups[2] = Group 1 - created when first group compiled
!   - groupNames[1] = name for Group 1 (not Group 0!)
!   - groupNames is padded with empty lines to align with groupID
!
! RETURNS true on success, false on error (check lastError for details)
!===============================================================================
vitRegex.compileRegex  Procedure(*string pRegex)
!===============================================================================
x                        long, auto
y                        long, auto
z                        long, auto
len                      long, auto
c                        string(1),auto
b                        byte,over(c)
c1                       string(1),auto
b1                       byte,over(c1)
tokenType                string(1),auto
tokenValue               StringTheory,static,thread
inEscapeSequence         long(false)
bracketCount             long(0)
quantEnd                 long,auto
isAtomic                 bool,auto
thisGroupID              long,auto
thisGroupName            StringTheory,static,thread
isCapturing              bool,auto
isAssertion              bool,auto
isNegated                bool,auto
assertionType            string(3),auto
foundGroup               long,auto
refNum                   long,auto
topRef                   long(0)                   ! the highest N of a \N in the pattern
nameEnd                  long,auto
hx1                      long,auto
hx2                      long,auto
closingBracket           long,auto
! keyBits / keyBytes: the case keys of a class's members
keyBits                  string(32),auto
keyBytes                 byte,dim(32),over(keyBits)
tmpBitmap                string(32),auto
tmpBitmapBytes           byte,dim(32),over(tmpBitmap)
tmpBitmapLongs           long,dim(8),over(tmpBitmap)
posixMap                 &string
afterSet                 long,auto       ! in a class: the place just after a set such as \d or [:alpha:] (a - there is an ordinary character)
flagStack                vitDynaLong     ! the four modes in force at each open bracket
dupAlt                   bool,auto       ! two groups of one name: a | between them at their level
nmPos                    long,auto       ! a place in a group name: letters, digits and _ only
fwdNames                 bool(false)     ! a \k<name> read before its group: looked up when the whole pattern is read
quantRecs                long(0)         ! the number of tokens when the last quantifier was read: a quantifier straight after it repeats nothing
quantJust                bool(false)     ! the last thing read was a quantifier, one that removed its token ({0}) included
optModes                 long(-1)        ! (?i:...) was read: the modes for the inside of the group, set when its ( is a token (-1 = none)
afterModifier            bool(false)     ! the last thing read was a mode change such as (?i): a quantifier straight after it has nothing to repeat
anyAt                    long,auto       ! where the last \N stands
anyEnd                   long(0)         ! where a count for the last \N would stand: after blanks (extended mode) and comments
lineBreakDot             bool(false)     ! the token is \N: a dot that never matches a line break
modOff                   bool,auto       ! in (?i-s): the flags after the - are turned off
afterDigit               long,auto       ! in braces: 1 just after a digit, 2 after a digit and a blank
sufPos                   long,auto       ! set by findSuffix: where a ? or + that belongs to the quantifier would stand
lookEnd                  bool,auto       ! set by isLookaroundEnd: token y is the ) of a lookahead or lookbehind
zeroPos                  long(0)         ! where the last {0} that removed something ended (minus that place when it removed no group)
nameLink                 vitDynaLong     ! the named groups: see linkName
sameName                 bool(false)     ! a name was given to more than one group
groupTok                 vitDynaLong     ! the token that opens each group (0 = it was removed by a {0})
condStack                vitDynaLong     ! for each open bracket: the first token of the condition of (?(..)a|b), minus that place after its | (0 = another bracket)
readAs                   byte,auto       ! set by newForms: 0 = none of its forms, 1 = a named group, 2 = something else, read to its end
condCopies               long(0)         ! notCondition: the number of tokens it has copied
condKind                 string(1),auto
nmFrom                   long,auto       ! readName, readRef: where the name starts,
nmTerm                   long,auto       ! ... and the character that ends it (nmPos = its place)
nameBack                 long,auto       ! how far the name of a group starts after its bracket
xtLink                   long(0)         ! for addTok
xtAt                     long(0)
copySt                   &StringTheory
propMap                  string(32),auto ! \p{..}: its characters
propLongs                long,dim(8),over(propMap)
clsProp                  string(32),auto ! the characters of every \p{..} of a class
clsPropLongs             long,dim(8),over(clsProp)
  code

  if ~address(pRegex) or size(pRegex) < 1
    self.start()                                                                         ! nothing is compiled now: the pattern compiled before this one is forgotten
    self.lastError.setValue('[VitRegex.compileRegex] Empty Regex sent to compile')
    self.lastError.trace()
    self.compilerRetCode = false
    return false
  end

  len = size(pRegex)

  ! Check if already compiled (optimisation to save re-doing it unnecessarily)
  ! The comparison is exact: a pattern that differs only by trailing spaces is a different pattern.
  if self.compiledPattern._dataEnd = len and self.compiledPattern.equals(pRegex, st:SimpleCompare) and self.pageCompiled = self.codePage then return self.compilerRetCode.

  ! A pattern with \Q..\E, a \E by itself or \cX is written in another way first
  if ~self.rewriting
    if instring('\Q', pRegex, 1, 1) or instring('\E', pRegex, 1, 1) or instring('\c', pRegex, 1, 1) then return self.rewritePattern(pRegex).
  end

  ! Reset all state
  self.start()
  self.pageCompiled = self.codePage

  ! Create matchGroups[1] for Group 0 (the full match)
  clear(self.matchGroups)
  add(self.matchGroups)        ! Position [1] = Group 0

  !-----------------------------------------------------------------------------
  ! MAIN COMPILATION loop - Process each character
  !-----------------------------------------------------------------------------
  loop x = 1 to len
    c = pRegex[x]

    ! Initialize token variables for this character
    tokenType = ''
    tokenValue._dataEnd = 0    !free()
    thisGroupID = 0
    thisGroupName._dataEnd = 0 !free()
    isCapturing = true
    isAtomic    = false
    isAssertion = false
    assertionType = ''
    nameBack = 3

    !---------------------------------------------------------------------------
    ! ESCAPE SEQUENCE PROCESSING
    !---------------------------------------------------------------------------
    ! Handles backslash sequences like \d, \w, \s, \xNN, \k<Name>, etc.
    !---------------------------------------------------------------------------
    if inEscapeSequence
      case b                                                                             ! b is effectively val(c) as it is a byte over string(1)
      ! Digit class: \d matches [0-9]
      of 100 ; tokenType = 'D' ; tokenValue.setValue('\d')                               ! 'd'
      ! Word char class: \w matches [a-zA-Z0-9_]
      of 119 ; tokenType = 'W' ; tokenValue.setValue('\w')                               ! 'w'
      ! Whitespace class: \s matches space, tab, CR, LF
      of 115 ; tokenType = 'S' ; tokenValue.setValue('\s')                               ! 's'
      ! Word boundary: \b (zero-width assertion)
      of 98 ;  tokenType = 'B' ; tokenValue.setValue('\b')                               ! 'b'
        do boundName
      ! Generic line break: \R matches any newline sequence
      of 82 ;  tokenType = 'U' ; tokenValue.setValue('\R')                               ! 'R'
      ! NEGATED versions (uppercase)
      of 68 ;  tokenType = 'X' ; tokenValue.setValue('\D')                               ! 'D'  ! Non-digit
      of 87 ;  tokenType = 'Y' ; tokenValue.setValue('\W')                               ! 'W'  ! Non-word
      of 83 ;  tokenType = 'Z' ; tokenValue.setValue('\S')                               ! 'S'  ! Non-whitespace
      of 66 ;  tokenType = 'V' ; tokenValue.setValue('\B')                               ! 'B'  ! Non-word boundary
        do boundName
      of 75 ;  tokenType = 'K' ; tokenValue.setValue('\K')                               ! Reset match start: \K
      of 65 ;  tokenType = 'P' ; tokenValue.setValue('\A')                               ! 'A' - Absolute start anchor \A
      of 122 ; tokenType = 'T' ; tokenValue.setValue('\z')                               ! 'z' - Absolute end anchor \z
      of 90 ;  tokenType = 'J' ; tokenValue.setValue('\Z')                               ! 'Z' - End or before final newline \Z
      of 71 ;  tokenType = 'F' ; tokenValue.setValue('\G')                               ! 'G' - Contiguous/previous match end \G

      !-------------------------------------------------------------------------
      ! BACKREFERENCES: \1 through \9 (and \10, \11 etc)
      !-------------------------------------------------------------------------
      of 49 to 57                                                                        ! '1' to '9'
        tokenType = 'R'
        ! Multi-digit backreferences (\10, \12 ...) - but do not blindly
        ! max-munch every following digit.  PCRE rule: \1-\9 are always
        ! backreferences; a further digit is only absorbed while the running
        ! group number stays within the count of capturing groups seen so far
        ! (self.groupCounter).  Any surplus digits are left in the stream and
        ! the main loop then treats them as ordinary literals.
        ! e.g. (a)\10  with 1 group  ->  backref \1 followed by literal '0'
        !      ((..)x10 groups)\10   ->  single backref to group 10
        ! Note: VitRegex does not implement octal escapes, so where PCRE would
        ! fall back to octal for an out-of-range \NN we fall back to literals.
        y      = x                                                                       ! y = last digit position consumed so far
        refNum = val(pRegex[x]) - 48                                                     ! first digit always belongs to the backref
        loop while y < len
          case val(pRegex[y+1])
          of 48 to 57
            z = refNum * 10 + (val(pRegex[y+1]) - 48)
            if z > self.groupCounter then break.                                         ! would exceed groups seen so far - stop
            refNum = z
            y += 1
          else
            break
          end
        end
        if refNum > topRef then topRef = refNum.                                         ! (the group may still open later: tested when all are known)
        tokenValue.setValue(pRegex[x : y])
        x = y

      !-------------------------------------------------------------------------
      ! STANDARD ESCAPES (\n, \r, \t, etc)
      !-------------------------------------------------------------------------
      of 110 ; tokenType = 'L' ; tokenValue.setValue('<10>')                             ! 'n' (Line Feed)
      of 114 ; tokenType = 'L' ; tokenValue.setValue('<13>')                             ! 'r' (Carriage Return)
      of 116 ; tokenType = 'L' ; tokenValue.setValue('<9>')                              ! 't' (Tab)
      of 97  ; tokenType = 'L' ; tokenValue.setValue('<7>')                              ! 'a' (Bell)
      of 101 ; tokenType = 'L' ; tokenValue.setValue('<27>')                             ! 'e' (Escape)
      of 102 ; tokenType = 'L' ; tokenValue.setValue('<12>')                             ! 'f' (Form Feed)
      of 48                                                                              ! '0' (Null)
        if x < len and val(pRegex[x+1]) >= 48 and val(pRegex[x+1]) <= 57                 ! \012 is an octal code elsewhere: refused, not read as \0 and 12
          self.lastError.setValue('[VitRegex.compileRegex] \0 before a digit, at position ' & x-1 & ': octal codes are not supported, write \x and two hex digits in: ' & pRegex)
          self.lastError.trace()
          self.compilerRetCode = false
          return false
        end
        tokenType = 'L'
        tokenValue.setValue('<0>')

      ! Horizontal whitespace: \h matches space, tab, NBSP
      of 104 ; tokenType = 'H' ; tokenValue.setValue('\h')                               ! 'h'

      ! Vertical whitespace: \v matches LF, VT, FF, CR
      of 118 ; tokenType = 'I' ; tokenValue.setValue('\v')                               ! 'v'

      ! Any character but a line break: \N is a dot that never matches CR or LF, whatever (?s) says
      of 78 ;  tokenType = 'A' ; tokenValue.setValue('.') ; lineBreakDot = true
        do findSuffix
        anyAt  = x - 1
        anyEnd = sufPos

      ! Not horizontal and not vertical whitespace: \H and \V are the classes [^\h] and [^\v]
      of 72                                                                              ! 'H'
        tokenType = 'C' ; tokenValue.setValue('\H')                                      ! (the class [\H], which is the same set)
        loop hx1 = 1 to 8
          tmpBitmapLongs[hx1] = bxor(hWhitespaceLongs[hx1], -1)
        end
      of 86                                                                              ! 'V'
        tokenType = 'C' ; tokenValue.setValue('\V')
        loop hx1 = 1 to 8
          tmpBitmapLongs[hx1] = bxor(vWhitespaceLongs[hx1], -1)
        end

      !-------------------------------------------------------------------------
      ! Hex Escape: \xNN
      !-------------------------------------------------------------------------
      ! Converts hex digits to character: \x41 = 'A'
      ! Highly optimised manual parser using bshift etc
      !-------------------------------------------------------------------------
      of 120                                                                             ! 'x' (hex)
        if x + 2 <= len
          hx1 = val(pRegex[x+1])
          hx2 = val(pRegex[x+2])

          ! Validate hex digits to prevent out-of-bounds calculations

          if ((hx1 >= 48 and hx1 <= 57) or (hx1 >= 65 and hx1 <= 70) or (hx1 >= 97 and hx1 <= 102)) and |
             ((hx2 >= 48 and hx2 <= 57) or (hx2 >= 65 and hx2 <= 70) or (hx2 >= 97 and hx2 <= 102))
            tokenType = 'L'
            if hx1 >= 97 then hx1 -= 87; elsif hx1 >= 65 then hx1 -= 55; else hx1 -= 48.
            if hx2 >= 97 then hx2 -= 87; elsif hx2 >= 65 then hx2 -= 55; else hx2 -= 48.
            tokenValue.setValue(chr(bshift(hx1, 4) + hx2))                               ! note: bshift 4 to multiply by 16
            x += 2                                                                       ! Skip the two hex digits
          else
            ! Invalid hex digits after \x - compile error
            self.lastError.setValue('[VitRegex.compileRegex] Invalid hex escape \x' & pRegex[x+1 : x+2] & ' at position ' & x-1 & ' in: ' & pRegex)
            self.lastError.trace()
            self.compilerRetCode = false
            return false
          end
        else
          ! \x at end of pattern with no digits - compile error
          self.lastError.setValue('[VitRegex.compileRegex] Incomplete hex escape \x at position ' & x-1 & ' (it needs two hex digits) in: ' & pRegex)
          self.lastError.trace()
          self.compilerRetCode = false
          return false
        end

      !-------------------------------------------------------------------------
      ! Named Backreference: \k<Name>
      !-------------------------------------------------------------------------
      ! References a previously captured named group
      ! Syntax: \k<groupname>
      !-------------------------------------------------------------------------
      of 107                                                                             ! 'k'
        if x < len and (pRegex[x+1] = '{{' or pRegex[x+1] = '''')                        ! \k{name} \k'name'
          nmFrom = x + 2
          nmTerm = choose(pRegex[x+1] = '{{', 125, 39)
          do readName
          tokenType = 'R'
          tokenValue.setValue('?' & thisGroupName.getValue())
          x = nmPos
          fwdNames = true
        elsif x < len and pRegex[x+1] = '<<'
          nameEnd = self.stTmp.findByte(62, x+2,,pRegex)                                 ! '>'
          if nameEnd > x+2
            ! A name holds only letters, digits and _
            loop nmPos = x+2 to nameEnd-1
              if ~self.isWordChar(pRegex[nmPos]) then break.
            end
            if nmPos < nameEnd
              self.lastError.setValue('[VitRegex.compileRegex] A group name may hold only letters, digits and _, at position ' & x-1 & ' in: ' & pRegex)
              self.lastError.trace()
              self.compilerRetCode = false
              return false
            end
            ! Extract the group name
            thisGroupName.setValue(pRegex[x+2 : nameEnd-1])

            ! The name is kept, behind a ?, and looked up at the end: a group of this name may be opened later in the pattern
            tokenType = 'R'
            tokenValue.setValue('?' & thisGroupName.getValue())
            x = nameEnd
            fwdNames = true
            thisGroupName._dataEnd = 0                                                   !free()
          else
            ! No closing > found, or no name - compilation error
            self.lastError.setValue('[VitRegex.compileRegex] Named backreference at position ' & x-1 & ' has no name or no closing > in: ' & pRegex)
            self.lastError.trace()
            self.compilerRetCode = false
            return false
          end
        else
          ! Not followed by < : \k is only a named backreference
          self.lastError.setValue('[VitRegex.compileRegex] \k at position ' & x-1 & ' is not followed by <<name>, {{name} or ''name'' in: ' & pRegex)
          self.lastError.trace()
          self.compilerRetCode = false
          return false
        end

      !-------------------------------------------------------------------------
      ! \p{..} \P{..}: the characters that have a property, or do not have it
      !-------------------------------------------------------------------------
      of 112 orof 80                                                                     ! 'p' 'P'
        nmFrom = x + 1
        do readProperty
        tokenType = 'C'
        tokenValue.setValue('\' & pRegex[x : nmPos])
        tmpBitmap = propMap
        x = nmPos

      !-------------------------------------------------------------------------
      ! \g: \g1 \g{1} \g{-1} \g{name} are backreferences, \g<1> \g'name' call the group (see newForms)
      !-------------------------------------------------------------------------
      of 103                                                                             ! 'g'
        nmFrom = x + 2
        case val(pRegex[choose(x >= len, x, x + 1)])
        of 123 ; nmTerm = 125                                                            ! braces
        of 60  ; nmTerm = 62                                                             ! < and >
        of 39  ; nmTerm = 39                                                             ! '
        else
          nmFrom = x + 1                                                                 ! \g1 \g-1: the number ends with its last digit
          nmTerm = -1
        end
        do readRef
        case nmTerm
        of 62 orof 39
          do addCall
        else
          tokenType = 'R'
          tokenValue.setValue('?' & thisGroupName.getValue())
          fwdNames = true
          x = nmPos
        end

      !-------------------------------------------------------------------------
      ! \Q..\E \E \cX: written in another way, and the compile starts again
      !-------------------------------------------------------------------------
      of 81 orof 69 orof 99                                                              ! 'Q' 'E' 'c'
        y = x - 1
        do rewrite

      ! All other escaped characters: a letter or digit not handled above is refused, so that a pattern
      ! written for another engine (\X, \C) does not quietly mean something else. Any other
      ! character escaped is that character.
      else
        if band(val(alNumBitmap[bshift(b, -3) + 1]), bshift(1, band(b, 7)))
          self.lastError.setValue('[VitRegex.compileRegex] Unknown escape sequence \' & c & ' at position ' & x-1 & ' in: ' & pRegex)
          self.lastError.trace()
          self.compilerRetCode = false
          return false
        end
        tokenType = 'L'
        tokenValue.setValue(c)
      end
      inEscapeSequence = false

    else
      !-------------------------------------------------------------------------
      ! EXTENDED MODE HANDLING: (?x)
      !-------------------------------------------------------------------------
      ! In extended mode:
      ! - Whitespace is ignored (unless escaped or in character class)
      ! - # starts a comment that continues to end of line
      ! This allows more readable regex patterns
      !-------------------------------------------------------------------------
      if self.extendedMode
        ! Skip whitespace characters
        case b                                                                           ! inlined code for: if self.isWhiteSpace(c) then cycle.
        of 32 orof 9 orof 13 orof 10 orof 11 orof 12                                     ! space tab CR LF VT FF
          cycle
        of 35                                                                            ! #
          ! Handle comments: # to end of line
          loop while x < len
            x += 1
            ! Stop at CR or LF
            c = pRegex[x]
            case b                                                                       ! val(pRegex[x])
            of 13                                                                        ! CR - also consume following LF if present (CRLF)
              if x < len and pRegex[x+1] = '<10>'
                x += 1
              end
              break
            of 10                                                                        ! LF
              break
            end
          end
          cycle
        end
      end

      !-------------------------------------------------------------------------
      ! quantifiers: * + ? {n,m}
      !-------------------------------------------------------------------------
      ! These modify the PREVIOUS token to repeat
      ! * = 0 or more (greedy)
      ! + = 1 or more (greedy)
      ! ? = 0 or 1 (greedy)
      ! *? = 0 or more (lazy - minimal matching)
      ! +? = 1 or more (lazy)
      ! ?? = 0 or 1 (lazy)
      ! *+ = 0 or more (possessive - no backtracking)
      ! ++ = 1 or more (possessive)
      ! ?+ = 0 or 1 (possessive)
      !-------------------------------------------------------------------------
      case b                                                                             ! val(c)
      of 42 orof 43 orof 63                                                              ! '*' orof '+' orof '?'
        y = records(self.patterns)
        if afterModifier                                                                 ! straight after (?i) and the like: a mode change cannot repeat
          self.lastError.setValue('[VitRegex.compileRegex] Quantifier "' & c & '" at position ' & x & ' has nothing to repeat in: ' & pRegex)
          self.lastError.trace()
          self.compilerRetCode = false
          return false
        end
        if y > 0
          ! Modify the PREVIOUS token's quantifiers
          get(self.patterns, y)

          ! ... which must be something that can repeat: not an opening bracket, not a | and not a position (^ $ \b \B \A \z \Z \G \K)
          if self.patterns.tokenType = 'O' or self.patterns.tokenType = 'Q' or           |
             instring(self.patterns.tokenType, 'NEBVKPTJF', 1, 1)           or           |
             (self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '(')
            self.lastError.setValue('[VitRegex.compileRegex] Quantifier "' & c & '" at position ' & x & ' has nothing to repeat in: ' & pRegex)
            self.lastError.trace()
            self.compilerRetCode = false
            return false
          end
          do isLookaroundEnd
          if quantRecs = y or lookEnd                                                    ! straight after a quantifier (a**), or on a lookaround ((?=a)?)
            self.lastError.setValue('[VitRegex.compileRegex] Quantifier "' & c & '" at position ' & x & ' has nothing to repeat in: ' & pRegex)
            self.lastError.trace()
            self.compilerRetCode = false
            return false
          end

          case b                                                                         !val(c)
          of 42 ; self.patterns.quantMin = 0 ; self.patterns.quantMax = -1               ! '*'  ! -1 means infinite
          of 43 ; self.patterns.quantMin = 1 ; self.patterns.quantMax = -1               ! '+'  ! -1 means infinite
          of 63 ; self.patterns.quantMin = 0 ; self.patterns.quantMax = 1                ! '?'
          end

          ! Check for lazy (?) or possessive modifier
          do findSuffix
          if sufPos <= len and pRegex[sufPos] = '?'
            ! Lazy QUANTIFIER: match as few as possible
            self.patterns.isLazy = true
            x = sufPos
          elsif sufPos <= len and pRegex[sufPos] = '+'
            ! Possessive QUANTIFIER: no backtracking allowed
            self.patterns.isAtomic = true
            x = sufPos
          end
          put(self.patterns)
          quantRecs = y
          quantJust = true
        else
          ! Quantifier at start of pattern with no preceding token - compile error
          self.lastError.setValue('[VitRegex.compileRegex] Quantifier "' & c & '" at position ' & x & ' has no preceding token in: ' & pRegex)
          self.lastError.trace()
          self.compilerRetCode = false
          return false
        end
        cycle                                                                            ! Don't create a new token for quantifiers

      !-------------------------------------------------------------------------
      ! COUNTED QUANTIFIER: {n,m}
      !-------------------------------------------------------------------------
      ! {n} = exactly n times
      ! {n,} = n or more times
      ! {n,m} = between n and m times
      ! Can be made lazy with ? or possessive with +
      !-------------------------------------------------------------------------
      of 123                                                                             ! {                                                    ! this is '{{' where {{ represents a single {
        y = records(self.patterns)
        ! A counted quantifier straight after an opening bracket, a | or a mode change such as (?i) has nothing to
        ! repeat: it is literal text, as at the start
        if afterModifier then y = 0.
        if y > 0
          get(self.patterns, y)
          if self.patterns.tokenType = 'O' or self.patterns.tokenType = 'Q' or           |
             (self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '(')
            y = 0
          end
        end
        if y > 0 or quantJust
          loop quantEnd = x+1 to len
            if pRegex[quantEnd] <> '}'
              case val(pRegex[quantEnd])
              of 48 to 57 orof 32 orof 44                                                ! a digit, a blank or a comma: this may still be a quantifier
                cycle
              end
              break                                                                      ! any other character before the closing brace: plain text, and the rest need not be read
            end
            if quantEnd > x+1
              ! Extract the quantifier value(s)
              tokenValue.setValue(pRegex[x+1 : quantEnd-1])
              ! Validate it's actually numeric before treating as quantifier
              if not tokenValue.isAll('0123456789 ,') then break.
              ! ... with at least one number, at most one comma and no blank between two digits: a{{ } a{{,}
              ! a{{1,2,3} and a{{1 2} are plain text
              hx1 = 0
              hx2 = 0
              afterDigit = 0
              loop z = x+1 to quantEnd-1
                case val(pRegex[z])
                of 48 to 57
                  if afterDigit = 2 then hx2 = 2.                                        ! a blank between two digits: not a quantifier
                  hx1 += 1
                  afterDigit = 1
                of 44
                  hx2 += 1
                  afterDigit = 0
                of 32
                  if afterDigit then afterDigit = 2.
                end
              end
              if hx1 = 0 or hx2 > 1 then break.

              ! Extract the QUANTIFIER value(s)
              tokenValue.split(',',,,,st:clip,st:left)                                   ! Split on comma

              ! Note we modify the PREVIOUS token
              lookEnd = quantJust                                                        ! (after a{0} there may be no token left to look at)
              if ~lookEnd
                get(self.patterns, y)
                do isLookaroundEnd
              end
              if lookEnd or instring(self.patterns.tokenType, 'NEBVKPTJF', 1, 1)         ! a position (^ $ \b \B \A \z \Z \G \K), a quantifier, a lookaround cannot repeat
                self.lastError.setValue('[VitRegex.compileRegex] Quantifier "' & pRegex[x : quantEnd] & '" at position ' & x & ' has nothing to repeat in: ' & pRegex)
                self.lastError.trace()
                self.compilerRetCode = false
                return false
              end

              ! First number is the minimum
              ! guard against overflow - say quantifiers must be under a million
              tokenValue.setValueFromLine(1)
              loop while tokenValue._dataEnd > 1 and tokenValue.valuePtr[1] = '0'        ! leading zeros do not count: {{0000001} is {{1}
                tokenValue.RemoveFromPosition(1,1)
              end
              if tokenValue._dataEnd > 6                                                 ! more than 999999 so a million or more
                self.lastError.setValue('[VitRegex.compileRegex] Minimum quantifier is too large (must be under a million): (' & |
                      tokenValue.getvalue() & ') at position ' & x & ' in: ' & pRegex)
                self.lastError.trace()
                self.compilerRetCode = false
                return false
              end

              if tokenValue._dataEnd
                self.patterns.quantMin = tokenValue.valuePtr[1 : tokenValue._dataEnd]
              else
                self.patterns.quantMin = 0
              end

              ! Handle the different forms
              case tokenValue.records()
              of 1                                                                       ! {n} - exact count
                self.patterns.quantMax = self.patterns.quantMin
              of 2                                                                       ! {n,m} or {n,}
                tokenValue.setValueFromLine(2)
                loop while tokenValue._dataEnd > 1 and tokenValue.valuePtr[1] = '0'      ! leading zeros do not count: {{0000001} is {{1}
                  tokenValue.RemoveFromPosition(1,1)
                end
                if tokenValue._dataEnd > 6                                               ! more than 999999 so a million or more
                  self.lastError.setValue('[VitRegex.compileRegex] Maximum quantifier is too large (must be under a million): (' & |
                        tokenValue.getvalue() & ') at position ' & x & ' in: ' & pRegex)
                  self.lastError.trace()
                  self.compilerRetCode = false
                  return false
                end

                if tokenValue._dataEnd
                  self.patterns.quantMax = tokenValue.valuePtr[1 : tokenValue._dataEnd]
                  if self.patterns.quantMax < self.patterns.quantMin
                    ! Invalid quantifier: min > max
                    self.lastError.setValue('[VitRegex.compileRegex] Invalid quantifier: min (' & self.patterns.quantMin & ') > max (' & self.patterns.quantMax & ') at position ' & x & ' in: ' & pRegex)
                    self.lastError.trace()
                    self.compilerRetCode = false
                    return false
                  end
                else
                  self.patterns.quantMax = -1                                            ! {n,} means infinite
                end
              end
              x = quantEnd

              ! Check for lazy or possessive modifier
              do findSuffix
              if sufPos <= len and pRegex[sufPos] = '?'
                self.patterns.isLazy = true
                x = sufPos
              elsif sufPos <= len and pRegex[sufPos] = '+'
                self.patterns.isAtomic = true
                x = sufPos
              end

              ! {0} or {0,0} - token can never match anything, remove it entirely. eg. a{0}b is equivalent to b
              hx1 = 0
              if self.patterns.quantMin = 0 and self.patterns.quantMax = 0
                if self.patterns.tokenType = 'G' then do callsLater.                     ! hx1: a (?1) and the like may call a group inside
              end
              if hx1
                do keepUnmatched
              elsif self.patterns.quantMin = 0 and self.patterns.quantMax = 0

                if self.patterns.tokenType = 'G' and                                     |
                   self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = ')'

                  zeroPos = x                                                            ! (the warning is given when the whole pattern is read)

                  !---------------------------------------------------------------------
                  ! The {0} was applied to a GROUP - find and delete the entire group.
                  ! linkIndex is not yet set (linkPatterns hasn't run), so scan backwards
                  ! using a nesting counter to find the matching opening bracket.
                  !---------------------------------------------------------------------
                  hx1 = 1                                                                ! nesting counter: start at 1 (we need to find the ( that matches this ))
                  z = y - 1
                  loop while z >= 1
                    get(self.patterns, z)
                    if self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1
                      case val(self.patterns.value.valuePtr[1])
                      of 41                                                              ! ')'
                        hx1 += 1                                                         ! nested closer - go deeper
                      of 40                                                              ! '('
                        hx1 -= 1
                        if hx1 = 0 then break.                                           ! found matching opener
                      end
                    elsif self.patterns.tokenType = 'Q'
                      ! Assertion opener also increments bracketCount at compile time
                      hx1 -= 1
                      if hx1 = 0 then break.
                    end
                    z -= 1
                  end

                  ! z now points to the matching opening bracket (or 0 if not found - shouldn't happen)
                  if z < 1 then z = y.                                                   ! safety fallback: delete at least the ) we have

                  ! Capturing groups inside: their matchGroups entry STAYS (it will never be filled), because every
                  ! group is looked up by its number: removing the row would move the groups after it (their names
                  ! stay too, so that \k<name> is allowed as \1 is: it matches empty, as for any group that took no part)
                  ! note: groupCounter is not reduced, as subsequent groups have not been renumbered

                  !-------------------------------------------------------------------
                  ! Delete all tokens y down to z (reverse order preserves positions)
                  !-------------------------------------------------------------------
                  loop hx2 = y to z by -1
                    get(self.patterns, hx2)
                    self.patterns.value &= self.returnStToPool(self.patterns.value)
                    delete(self.patterns)
                  end

                  ! The matched ( and ) were already counted in bracketCount and then
                  ! balanced back to zero, so bracketCount needs no adjustment.

                else
                  !-------------------------------------------------------------------
                  ! Simple non-group token (literal, character class, etc.) - just delete it
                  !-------------------------------------------------------------------
                  zeroPos = -x                                                           ! (the warning is given when the whole pattern is read)

                  self.patterns.value &= self.returnStToPool(self.patterns.value)
                  delete(self.patterns)
                end
                ! (x stays past a ? or + that followed the {{0}: it belonged to the removed token)
              else
                put(self.patterns)
              end
              quantRecs = records(self.patterns)
              quantJust = true
            end
            break
          end
          if x < quantEnd and x = anyEnd                                                 ! \N{{U+41} and \N{{name}, a character by its number or name in Perl
            self.lastError.setValue('[VitRegex.compileRegex] \N{{ at position ' & anyAt & ' is not followed by a count: \N{{U+41} and \N{{name} are not supported (write \x41) in: ' & pRegex)
            self.lastError.trace()
            self.compilerRetCode = false
            return false
          end
          if x < quantEnd                                                                ! didn't consume as quantifier - fall through to literal
            tokenType = 'L'
            tokenValue.setValue('{{')
          else
            cycle
          end
        else
          ! Quantifier at start of pattern with no preceding token - strictly speaking this is a compile error
!          self.lastError.setValue('[VitRegex.compileRegex] Quantifier "{{"' & ' at position ' & x & ' has no preceding token in: ' & pRegex)
!          self.lastError.trace()
!          self.compilerRetCode = false
!          return false
          ! first token in pattern queue so cannot be quantifier for prev token - decided to be flexible and *not* to throw error
          tokenType = 'L'
          tokenValue.setValue('{{')
        end

      !-------------------------------------------------------------------------
      ! BACKSLASH: Start escape sequence
      !-------------------------------------------------------------------------
      of 92 ; inEscapeSequence = true                                                    ! '\'

      !-------------------------------------------------------------------------
      ! DOT: Match any character (except newline unless (?s) mode)
      !-------------------------------------------------------------------------
      of 46 ; tokenType = 'A' ;       tokenValue.setValue('.')                           ! <dot>

      !-------------------------------------------------------------------------
      ! CHARACTER CLASS: [...]
      !-------------------------------------------------------------------------
      ! [abc] = match a, b, or c
      ! [^abc] = match anything except a, b, or c
      ! [a-z] = match any letter from a to z
      ! Special chars lose meaning inside [...] except ^ at start and -
      !-------------------------------------------------------------------------

      of 91                                                                              ! '['
        y = x

        ! Find the closing ] allowing for POSIX names like [[:digit:]]
        loop
          y += 1
          if y > len
            y = 0
            break
          end

          ! Ignore escaped characters
          if pRegex[y] = '\'
            y += 1
            if y <= len
              case val(pRegex[y])
              of 81 orof 69 orof 99                                                      ! \Q..\E \E \cX: see rewritePattern
                y -= 1
                do rewrite
              end
            end
            cycle
          end

          case val(pRegex[y])
          of 91                                                                          ! '['
            ! A [ inside a class is an ordinary character ([^[]+ is "anything but a ["), unless it
            ! opens a POSIX name such as [:digit:] - then step over the name to its closing :]
            ! (the ] of that :] does not close the class)
            if y < len and pRegex[y+1] = ':'
              z = y + 2
              if z <= len and pRegex[z] = '^' then z += 1.                               ! [:^name:] is the name negated
              loop while z <= len
                case val(pRegex[z])
                of 58 orof 91 orof 92 orof 93                                            ! the name ends at a : (and is no name at a [ \ or ])
                  break
                end
                z += 1
              end
              if z > y + 2 and (pRegex[y+2] <> '^' or z > y + 3) and z < len and pRegex[z] = ':' and pRegex[z+1] = ']' then y = z + 1.
            elsif y < len and (pRegex[y+1] = '.' or pRegex[y+1] = '=')
              ! [.a.] and [=a=] (and the empty [..] and [==]) are POSIX too, but not supported: refused, not read as single characters
              loop z = y + 2 to len - 1
                case val(pRegex[z])
                of 91 orof 92 orof 93                                                    ! [ \ ]
                  break
                end
                if pRegex[z] = pRegex[y+1] and pRegex[z+1] = ']'
                  self.lastError.setValue('[VitRegex.compileRegex] POSIX ' & pRegex[y : z+1] & ' at position ' & y & ' is not supported (for the character [ itself write \[) in: ' & pRegex)
                  self.lastError.trace()
                  self.compilerRetCode = false
                  return false
                end
              end
            end
          of 93                                                                          ! ']'
            ! ] as the FIRST char inside [ (or first after [^) is a literal, not a closer.
            ! Standard regex rule: []] matches ] and [^]] matches anything except ]
            if y = x + 1 then cycle.                                                     ! ] immediately after [
            if y = x + 2 and pRegex[x+1] = '^' then cycle.                               ! ] immediately after [^
            break
          end
        end

        if y and y > x+1
          ! Save closing bracket position NOW - x and y are reused as scratch vars in the bitmap loop below
          closingBracket = y
          ! Create character class token
          tokenType = 'C'
          tokenValue.setValue(pRegex[x+1 : y-1])                                         ! Everything between [ and ]

          ! A \ before a letter or digit that has no meaning in a class is refused, as outside a class: [\X] would
          ! otherwise quietly mean something else
          nmPos = 1
          loop while nmPos < tokenValue._dataEnd
            if tokenValue.valuePtr[nmPos] = '\'
              c1 = tokenValue.valuePtr[nmPos + 1]
              if band(val(alNumBitmap[bshift(b1, -3) + 1]), bshift(1, band(b1, 7))) and ~instring(c1, 'dwshvDWSHVbnrtaef0xRNBAZzKGpP', 1, 1)
                self.lastError.setValue('[VitRegex.compileRegex] Unknown escape sequence \' & c1 & ' inside a character class in: ' & pRegex)
                self.lastError.trace()
                self.compilerRetCode = false
                return false
              end
              if c1 = '0' and nmPos + 2 <= tokenValue._dataEnd and val(tokenValue.valuePtr[nmPos+2]) >= 48 and val(tokenValue.valuePtr[nmPos+2]) <= 57
                self.lastError.setValue('[VitRegex.compileRegex] \0 before a digit inside a character class: octal codes are not supported, write \x and two hex digits in: ' & pRegex)
                self.lastError.trace()
                self.compilerRetCode = false
                return false
              end
              nmPos += 2                                                                 ! (so that the second \ of \\ is not read as an escape)
            else
              nmPos += 1
            end
          end

          !---------------------------------------------------------------------
          ! BITMAP OPTIMISATION GENERATION
          !---------------------------------------------------------------------

          ! 1. Initialize local Bitmap to all BINARY ZEROS
          clear(tmpBitmap, -1)
          clear(clsProp, -1)

          ! 2. Check for Negation
          if tokenValue.valuePtr[1] = '^'
            isNegated = true
            hx1 = 2                                                                      ! Skip the ^
          else
            isNegated = false
            hx1 = 1
          end

          ! 3. Scan the class string and set bits
!---------
! bit fiddling notes:
!  bshift(x, -3) + 1      calculates byte index (1-based) (note -3 does divide by 8)
!  band(x, 7)             gets bit position
!  bshift(1, band(x, 7))  creates bit mask
!---------
          afterSet = 0
          loop while hx1 <= tokenValue._dataEnd

            ! A - straight after a set cannot start a range: [\d--/] is a digit, a - or a /
            if hx1 = afterSet and tokenValue.valuePtr[hx1] = '-'
              tmpBitmapBytes[6] = bor(tmpBitmapBytes[6], 32)                             ! 45 = '-'
              hx1 += 1
              cycle
            end

            ! (extended mode does not reach inside a class: a space in [ ] is a space)

            !-------------------------------------------------------------------
            ! CHECK FOR POSIX CHARACTER CLASS: [:name:] eg. [:digit:]
            !-------------------------------------------------------------------
            posixMap &= null
            if hx1 < tokenValue._dataEnd and tokenValue.valuePtr[hx1] = '[' and tokenValue.valuePtr[hx1+1] = ':'
              y = hx1 + 2                                                                ! y = where the name starts, after a ^ that negates it
              if y <= tokenValue._dataEnd and tokenValue.valuePtr[y] = '^' then y += 1.
              z = y                                                                      ! z steps over the name, to its :
              loop while z <= tokenValue._dataEnd
                case val(tokenValue.valuePtr[z])
                of 58 orof 91 orof 92 orof 93                                            ! : [ \ ]
                  break
                end
                z += 1
              end
              if z > y and z < tokenValue._dataEnd and tokenValue.valuePtr[z] = ':' and tokenValue.valuePtr[z+1] = ']'
                case choose(tokenValue.valuePtr[z-1] = ' ', '?', lower(tokenValue.valuePtr[y : z-1])) ! (a space after the name makes it an unknown one)
                of 'digit'  ; posixMap &= digitBitmap
                of 'alpha'  ; posixMap &= alphaBitmap
                of 'alnum'  ; posixMap &= alnumBitmap
                of 'space'  ; posixMap &= whitespaceBitmap
                of 'blank'  ; posixMap &= blankBitmap
                of 'lower' orof 'upper'                                                  ! without regard to case both are "a letter", and [:^upper:] is "not a letter"
                  if self.noCase
                    posixMap &= alphaBitmap
                  elsif lower(tokenValue.valuePtr[y]) = 'l'
                    posixMap &= lowerBitmap
                  else
                    posixMap &= upperBitmap
                  end
                of 'punct'  ; posixMap &= punctBitmap
                of 'xdigit' ; posixMap &= xdigitBitmap
                of 'word'   ; posixMap &= wordCharBitmap
                of 'cntrl'  ; posixMap &= cntrlBitmap
                of 'graph'  ; posixMap &= graphBitmap
                of 'print'  ; posixMap &= printBitmap
                of 'ascii'  ; posixMap &= asciiBitmap
                else
                  ! a name that is not known is refused, not read as a set of single characters
                  self.lastError.setValue('[VitRegex.compileRegex] Unknown POSIX class [:' & tokenValue.valuePtr[hx1+2 : z-1] & ':] in: ' & pRegex)
                  self.lastError.trace()
                  self.compilerRetCode = false
                  return false
                end
                loop hx2 = 1 to 32
                  tmpBitmapBytes[hx2] = bor(tmpBitmapBytes[hx2], choose(y > hx1 + 2, bxor(val(posixMap[hx2]), 255), val(posixMap[hx2])))
                end
                hx1 = z + 2                                                              ! past the closing :]
                afterSet = hx1
                cycle
              end
            end

            !-------------------------------------------------------------------
            ! HANDLE ESCAPE SEQUENCES
            !-------------------------------------------------------------------
            if tokenValue.valuePtr[hx1] = '\'
              if hx1 < tokenValue._dataEnd
                case val(tokenValue.valuePtr[hx1+1])
                !---------------------------------------------------------------
                ! CLASS ESCAPES - Cannot be used in ranges
                !---------------------------------------------------------------
                of 119                                                                   ! 'w' - \w
                  loop hx2 = 1 to 8
                    tmpBitmapLongs[hx2] = bor(tmpBitmapLongs[hx2], wordCharLongs[hx2])
                  end
                  hx1 += 2
                  afterSet = hx1
                  cycle

                of 115                                                                   ! 's' - \s
                  loop hx2 = 1 to 8
                    tmpBitmapLongs[hx2] = bor(tmpBitmapLongs[hx2], whitespaceLongs[hx2])
                  end
                  hx1 += 2
                  afterSet = hx1
                  cycle

                of 100                                                                   ! 'd' - \d
                  loop hx2 = 1 to 8
                    tmpBitmapLongs[hx2] = bor(tmpBitmapLongs[hx2], digitLongs[hx2])
                  end
                  hx1 += 2
                  afterSet = hx1
                  cycle

                of 104                                                                   ! 'h' - \h
                  loop hx2 = 1 to 8
                    tmpBitmapLongs[hx2] = bor(tmpBitmapLongs[hx2], hWhitespaceLongs[hx2])
                  end
                  hx1 += 2
                  afterSet = hx1
                  cycle

                of 118                                                                   ! 'v' - \v
                  loop hx2 = 1 to 8
                    tmpBitmapLongs[hx2] = bor(tmpBitmapLongs[hx2], vWhitespaceLongs[hx2])
                  end
                  hx1 += 2
                  afterSet = hx1
                  cycle

                of 83                                                                    ! 'S' - \S = non-whitespace (inverted \s)
                  loop hx2 = 1 to 8
                    tmpBitmapLongs[hx2] = bor(tmpBitmapLongs[hx2], bxor(whitespaceLongs[hx2], -1))
                  end
                  hx1 += 2
                  afterSet = hx1
                  cycle

                of 68                                                                    ! 'D' - \D = non-digit (inverted \d)
                  loop hx2 = 1 to 8
                    tmpBitmapLongs[hx2] = bor(tmpBitmapLongs[hx2], bxor(digitLongs[hx2], -1))
                  end
                  hx1 += 2
                  afterSet = hx1
                  cycle

                of 87                                                                    ! 'W' - \W = non-word (inverted \w)
                  loop hx2 = 1 to 8
                    tmpBitmapLongs[hx2] = bor(tmpBitmapLongs[hx2], bxor(wordCharLongs[hx2], -1))
                  end
                  hx1 += 2
                  afterSet = hx1
                  cycle

                of 72                                                                    ! 'H' - \H = not horizontal whitespace (inverted \h)
                  loop hx2 = 1 to 8
                    tmpBitmapLongs[hx2] = bor(tmpBitmapLongs[hx2], bxor(hWhitespaceLongs[hx2], -1))
                  end
                  hx1 += 2
                  afterSet = hx1
                  cycle

                of 86                                                                    ! 'V' - \V = not vertical whitespace (inverted \v)
                  loop hx2 = 1 to 8
                    tmpBitmapLongs[hx2] = bor(tmpBitmapLongs[hx2], bxor(vWhitespaceLongs[hx2], -1))
                  end
                  hx1 += 2
                  afterSet = hx1
                  cycle

                of 112 orof 80                                                           ! 'p' 'P' - \p{..} \P{..}
                  nmFrom = closingBracket - 1 - tokenValue._dataEnd + hx1 + 2            ! (the place in the pattern: the class starts at closingBracket - _dataEnd)
                  do readProperty
                  loop hx2 = 1 to 8
                    clsPropLongs[hx2] = bor(clsPropLongs[hx2], propLongs[hx2])
                  end
                  hx1 += nmPos - nmFrom + 3
                  afterSet = hx1
                  cycle

                of 82  orof 78 orof 66 orof 65 orof 90 orof 122 orof 75 orof 71          ! \R \N \B \A \Z \z \K \G have no meaning inside a class
                  self.lastError.setValue('[VitRegex.compileRegex] \' & tokenValue.valuePtr[hx1+1] & ' cannot be used inside a character class in: ' & pRegex)
                  self.lastError.trace()
                  self.compilerRetCode = false
                  return false

                !---------------------------------------------------------------
                ! SINGLE-CHARACTER ESCAPES - Can be used in ranges
                !---------------------------------------------------------------
                of 98                                                                    ! 'b' - \b inside a class = Backspace (8)
                  hx2 = 8
                  z = 2                                                                  ! Escape sequence length

                of 110                                                                   ! 'n' - \n = Line Feed (10)
                  hx2 = 10
                  z = 2

                of 114                                                                   ! 'r' - \r = Carriage Return (13)
                  hx2 = 13
                  z = 2

                of 116                                                                   ! 't' - \t = Tab (9)
                  hx2 = 9
                  z = 2

                of 97                                                                    ! 'a' - \a = Bell (7)
                  hx2 = 7
                  z = 2

                of 101                                                                   ! 'e' - \e = Escape (27)
                  hx2 = 27
                  z = 2

                of 102                                                                   ! 'f' - \f = Form Feed (12)
                  hx2 = 12
                  z = 2

                of 48                                                                    ! '0' - \0 = Null (0)
                  hx2 = 0
                  z = 2

                of 120                                                                   ! 'x' - \xNN = Hex escape inside character class
                  if hx1 + 3 <= tokenValue._dataEnd
                    ! Get the two hex digits
                    x = val(tokenValue.valuePtr[hx1+2])
                    y = val(tokenValue.valuePtr[hx1+3])

                    ! Validate hex digits
                    if ((x >= 48 and x <= 57) or (x >= 65 and x <= 70) or (x >= 97 and x <= 102)) and |
                       ((y >= 48 and y <= 57) or (y >= 65 and y <= 70) or (y >= 97 and y <= 102))

                      ! Convert hex to decimal
                      if x >= 97 then x -= 87; elsif x >= 65 then x -= 55; else x -= 48.
                      if y >= 97 then y -= 87; elsif y >= 65 then y -= 55; else y -= 48.

                      hx2 = bshift(x, 4) + y                                             ! The character value
                      z = 4                                                              ! Escape sequence length (\xNN)
                    else
                      ! Invalid hex - give compile error
                      self.lastError.setValue('[VitRegex.compileRegex] Invalid hex escape inside character class in: ' & pRegex)
                      self.lastError.trace()
                      self.compilerRetCode = false
                      return false
                    end
                  else
                    ! Invalid hex - give compile error
                    self.lastError.setValue('[VitRegex.compileRegex] Incomplete hex escape inside character class in: ' & pRegex)
                    self.lastError.trace()
                    self.compilerRetCode = false
                    return false
                  end
                else
                  ! Other escape like \|, \[, \], \\ - the character itself, which may start a range
                  hx2 = val(tokenValue.valuePtr[hx1+1])
                  z = 2
                end

                !---------------------------------------------------------------
                ! CHECK FOR RANGE after single-char escape
                !---------------------------------------------------------------
                ! At this point: hx2 = start char value, z = escape length
                ! Check if followed by '-' indicating a range
                !---------------------------------------------------------------
                if hx1 + z < tokenValue._dataEnd and tokenValue.valuePtr[hx1 + z] = '-'
                  ! This is a range! Parse the end value
                  y = hx1 + z + 1                                                        ! Position after the '-'

                  ! Check if range end is also an escape sequence
                  if tokenValue.valuePtr[y] = '\' and y < tokenValue._dataEnd
                    case val(tokenValue.valuePtr[y+1])
                    of 110 ; x = 10                                                      ! \n
                    of 114 ; x = 13                                                      ! \r
                    of 116 ; x = 9                                                       ! \t
                    of 97  ; x = 7                                                       ! \a
                    of 101 ; x = 27                                                      ! \e
                    of 102 ; x = 12                                                      ! \f
                    of 98  ; x = 8                                                       ! \b (a backspace in a class)
                    of 48  ; x = 0                                                       ! \0
                    of 120                                                               ! \xNN
                      if y + 3 <= tokenValue._dataEnd
                        ! Parse hex escape for range end
                        x = val(tokenValue.valuePtr[y+2])
                        z = val(tokenValue.valuePtr[y+3])

                        if ((x >= 48 and x <= 57) or (x >= 65 and x <= 70) or (x >= 97 and x <= 102)) and |
                           ((z >= 48 and z <= 57) or (z >= 65 and z <= 70) or (z >= 97 and z <= 102))
                          ! Valid hex
                          if x >= 97 then x -= 87; elsif x >= 65 then x -= 55; else x -= 48.
                          if z >= 97 then z -= 87; elsif z >= 65 then z -= 55; else z -= 48.
                          x = bshift(x, 4) + z                                           ! Range end value

                          if hx2 > x
                            self.lastError.setValue('[VitRegex.compileRegex] Invalid character class range: start (' & hx2 & ') > end (' & x & ') in: ' & pRegex)
                            self.lastError.trace()
                            self.compilerRetCode = false
                            return false
                          end

                          ! Create range from hx2 to x
                          loop z = hx2 to x
                            tmpBitmapBytes[bshift(z, -3) + 1] =                          |
                              bor(tmpBitmapBytes[bshift(z, -3) + 1], bshift(1, band(z, 7)))
                            if self.noCase
                              tmpBitmapBytes[bshift(val(foldUpper[z + 1]), -3) + 1] =    |
                                bor(tmpBitmapBytes[bshift(val(foldUpper[z + 1]), -3) + 1], bshift(1, band(val(foldUpper[z + 1]), 7)))
                              tmpBitmapBytes[bshift(val(foldLower[z + 1]), -3) + 1] =    |
                                bor(tmpBitmapBytes[bshift(val(foldLower[z + 1]), -3) + 1], bshift(1, band(val(foldLower[z + 1]), 7)))
                            end
                          end
                          hx1 = y + 4                                                    ! Skip entire range including ending \xNN
                          cycle
                        else
                          ! Invalid hex at range end - a compile error, as on the other \x paths
                          self.lastError.setValue('[VitRegex.compileRegex] Invalid hex escape inside character class in: ' & pRegex)
                          self.lastError.trace()
                          self.compilerRetCode = false
                          return false
                        end
                      else
                        x = -1                                                           ! Invalid hex
                      end
                    of 100 orof 119 orof 115 orof 104 orof 118 orof 68 orof 87 orof 83 orof 72 orof 86 |
                    orof 82 orof 78 orof 66 orof 65 orof 90 orof 122 orof 75 orof 71 orof 112 orof 80
                      x = -1                                                             ! a set (\d \w \s \h \v \D \W \S \H \V) or an escape refused in a class cannot end a range: the - is an ordinary character
                    else
                      x = val(tokenValue.valuePtr[y+1])                                  ! an escaped ordinary character, as in [\x20-\/]
                    end

                    if x >= 0                                                            ! (-1 = not a range; \0 = 0 is a real end)

                      if hx2 > x
                        self.lastError.setValue('[VitRegex.compileRegex] Invalid character class range: start (' & hx2 & ') > end (' & x & ') in: ' & pRegex)
                        self.lastError.trace()
                        self.compilerRetCode = false
                        return false
                      end

                      ! Create range from hx2 to x
                      loop z = hx2 to x
                        tmpBitmapBytes[bshift(z, -3) + 1] =                              |
                          bor(tmpBitmapBytes[bshift(z, -3) + 1], bshift(1, band(z, 7)))
                        if self.noCase
                          tmpBitmapBytes[bshift(val(foldUpper[z + 1]), -3) + 1] =        |
                            bor(tmpBitmapBytes[bshift(val(foldUpper[z + 1]), -3) + 1], bshift(1, band(val(foldUpper[z + 1]), 7)))
                          tmpBitmapBytes[bshift(val(foldLower[z + 1]), -3) + 1] =        |
                            bor(tmpBitmapBytes[bshift(val(foldLower[z + 1]), -3) + 1], bshift(1, band(val(foldLower[z + 1]), 7)))
                        end
                      end
                      hx1 = y + 2                                                        ! Skip entire range
                      cycle
                    end
                  elsif ~vrPosixAt(tokenValue, y)                                        ! (a [:name:] cannot end a range: the - is an ordinary character)
                    ! Range end is a literal character
                    x = val(tokenValue.valuePtr[y])

                    if hx2 > x
                      self.lastError.setValue('[VitRegex.compileRegex] Invalid character class range: start (' & hx2 & ') > end (' & x & ') in: ' & pRegex)
                      self.lastError.trace()
                      self.compilerRetCode = false
                      return false
                    end

                    ! Create range from hx2 to x
                    loop z = hx2 to x
                      tmpBitmapBytes[bshift(z, -3) + 1] =                                |
                        bor(tmpBitmapBytes[bshift(z, -3) + 1], bshift(1, band(z, 7)))
                      if self.noCase
                        tmpBitmapBytes[bshift(val(foldUpper[z + 1]), -3) + 1] =          |
                          bor(tmpBitmapBytes[bshift(val(foldUpper[z + 1]), -3) + 1], bshift(1, band(val(foldUpper[z + 1]), 7)))
                        tmpBitmapBytes[bshift(val(foldLower[z + 1]), -3) + 1] =          |
                          bor(tmpBitmapBytes[bshift(val(foldLower[z + 1]), -3) + 1], bshift(1, band(val(foldLower[z + 1]), 7)))
                      end
                    end
                    hx1 = y + 1                                                          ! Skip entire range
                    cycle
                  end
                end

                !---------------------------------------------------------------
                ! NOT A RANGE - Just set single character bit
                !---------------------------------------------------------------
                tmpBitmapBytes[bshift(hx2, -3) + 1] =                                    |
                  bor(tmpBitmapBytes[bshift(hx2, -3) + 1], bshift(1, band(hx2, 7)))
                if self.noCase
                  tmpBitmapBytes[bshift(val(foldUpper[hx2 + 1]), -3) + 1] =              |
                    bor(tmpBitmapBytes[bshift(val(foldUpper[hx2 + 1]), -3) + 1], bshift(1, band(val(foldUpper[hx2 + 1]), 7)))
                  tmpBitmapBytes[bshift(val(foldLower[hx2 + 1]), -3) + 1] =              |
                    bor(tmpBitmapBytes[bshift(val(foldLower[hx2 + 1]), -3) + 1], bshift(1, band(val(foldLower[hx2 + 1]), 7)))
                end
                hx1 += z                                                                 ! Skip the escape sequence
                cycle
              end
            end

            !-------------------------------------------------------------------
            ! CHECK FOR LITERAL CHARACTER RANGE: a-z, 0-9, etc.
            !-------------------------------------------------------------------
            ! y = the character value the range ends with
            ! z = how many characters of the class the range takes (0 = this is not a range)
            z = 0
            if hx1 + 2 <= tokenValue._dataEnd and tokenValue.valuePtr[hx1+1] = '-'
              y = val(tokenValue.valuePtr[hx1+2])
              z = choose(vrPosixAt(tokenValue, hx1+2) = 0, 3, 0)                         ! (a [:name:] cannot end a range: the - is an ordinary character)
              if y = 92 and hx1 + 3 <= tokenValue._dataEnd                               ! the range ends with an escape, as in [A-\x5A]
                z = 4
                case val(tokenValue.valuePtr[hx1+3])
                of 110 ; y = 10                                                          ! \n
                of 114 ; y = 13                                                          ! \r
                of 116 ; y = 9                                                           ! \t
                of 97  ; y = 7                                                           ! \a
                of 101 ; y = 27                                                          ! \e
                of 102 ; y = 12                                                          ! \f
                of 98  ; y = 8                                                           ! \b
                of 48  ; y = 0                                                           ! \0
                of 120                                                                   ! \xNN
                  z = 0
                  if hx1 + 5 <= tokenValue._dataEnd
                    x = val(tokenValue.valuePtr[hx1+4])
                    y = val(tokenValue.valuePtr[hx1+5])
                    if ((x >= 48 and x <= 57) or (x >= 65 and x <= 70) or (x >= 97 and x <= 102)) and |
                       ((y >= 48 and y <= 57) or (y >= 65 and y <= 70) or (y >= 97 and y <= 102))
                      if x >= 97 then x -= 87; elsif x >= 65 then x -= 55; else x -= 48.
                      if y >= 97 then y -= 87; elsif y >= 65 then y -= 55; else y -= 48.
                      y = bshift(x, 4) + y
                      z = 6
                    end
                  end
                  if z = 0
                    self.lastError.setValue('[VitRegex.compileRegex] Invalid hex escape inside character class in: ' & pRegex)
                    self.lastError.trace()
                    self.compilerRetCode = false
                    return false
                  end
                of 100 orof 119 orof 115 orof 104 orof 118 orof 68 orof 87 orof 83 orof 72 orof 86 |
                orof 82 orof 78 orof 66 orof 65 orof 90 orof 122 orof 75 orof 71 orof 112 orof 80
                  z = 0                                                                  ! a set (\d \w \s \h \v \D \W \S \H \V) or an escape refused in a class cannot end a range: the - is an ordinary character
                else
                  y = val(tokenValue.valuePtr[hx1+3])                                    ! an escaped ordinary character, as in [+-\]]
                end
              end
            end

            if z

              if val(tokenValue.valuePtr[hx1]) > y
                self.lastError.setValue('[VitRegex.compileRegex] Invalid character class range: start (' & val(tokenValue.valuePtr[hx1]) & ') > end (' & y & ') in: ' & pRegex)
                self.lastError.trace()
                self.compilerRetCode = false
                return false
              end

              ! Loop through the range
              loop hx2 = val(tokenValue.valuePtr[hx1]) to y
                ! Set bit for this char
                tmpBitmapBytes[bshift(hx2,-3) + 1] =                                     |
                  bor(tmpBitmapBytes[bshift(hx2,-3) + 1], bshift(1, band(hx2, 7)))

                ! Handle Case Insensitivity
                if self.noCase
                  tmpBitmapBytes[bshift(val(foldUpper[hx2 + 1]),-3) + 1] =               |
                    bor(tmpBitmapBytes[bshift(val(foldUpper[hx2 + 1]),-3) + 1], bshift(1, band(val(foldUpper[hx2 + 1]), 7)))
                  tmpBitmapBytes[bshift(val(foldLower[hx2 + 1]),-3) + 1] =               |
                    bor(tmpBitmapBytes[bshift(val(foldLower[hx2 + 1]),-3) + 1], bshift(1, band(val(foldLower[hx2 + 1]), 7)))
                end
              end
              hx1 += z                                                                   ! Skip a-z
            else
              !-----------------------------------------------------------------
              ! LITERAL CHARACTER (not part of range)
              !-----------------------------------------------------------------
              hx2 = val(tokenValue.valuePtr[hx1])

              ! Set bit for this char
              tmpBitmapBytes[bshift(hx2,-3) + 1] =                                       |
                bor(tmpBitmapBytes[bshift(hx2,-3) + 1], bshift(1, band(hx2, 7)))

              ! Handle Case Insensitivity
              if self.noCase
                tmpBitmapBytes[bshift(val(foldUpper[hx2 + 1]),-3) + 1] =                 |
                  bor(tmpBitmapBytes[bshift(val(foldUpper[hx2 + 1]),-3) + 1], bshift(1, band(val(foldUpper[hx2 + 1]), 7)))
                tmpBitmapBytes[bshift(val(foldLower[hx2 + 1]),-3) + 1] =                 |
                  bor(tmpBitmapBytes[bshift(val(foldLower[hx2 + 1]),-3) + 1], bshift(1, band(val(foldLower[hx2 + 1]), 7)))
              end
              hx1 += 1
            end
          end

          ! 3b. Without regard to case: every character of a member's case set belongs to the class
          if self.noCase
            keyBits = all('<0>', 32)
            loop hx1 = 0 to 255
              if band(tmpBitmapBytes[bshift(hx1, -3) + 1], bshift(1, band(hx1, 7)))
                hx2 = val(foldLower[hx1 + 1])
                keyBytes[bshift(hx2, -3) + 1] = bor(keyBytes[bshift(hx2, -3) + 1], bshift(1, band(hx2, 7)))
              end
            end
            loop hx1 = 0 to 255
              hx2 = val(foldLower[hx1 + 1])
              if band(keyBytes[bshift(hx2, -3) + 1], bshift(1, band(hx2, 7)))
                tmpBitmapBytes[bshift(hx1, -3) + 1] = bor(tmpBitmapBytes[bshift(hx1, -3) + 1], bshift(1, band(hx1, 7)))
              end
            end
          end

          ! 3c. The characters of \p{..}, which knows about case itself
          loop hx1 = 1 to 8
            tmpBitmapLongs[hx1] = bor(tmpBitmapLongs[hx1], clsPropLongs[hx1])
          end

          ! 4. Handle Negation (Invert the whole bitmap)
          if isNegated
            loop hx1 = 1 to 32
              tmpBitmapBytes[hx1] = bxor(tmpBitmapBytes[hx1], 255)                       ! flip the bits
            end
          end

          x = closingBracket
        else
          ! No closing ] found - compile error
          self.lastError.setValue('[VitRegex.compileRegex] Unterminated character class "[" at position ' & x & ' in: ' & pRegex)
          self.lastError.trace()
          self.compilerRetCode = false
          return false
        end

      !-------------------------------------------------------------------------
      ! OPENING PARENTHESIS: Group or Special Construct
      !-------------------------------------------------------------------------
      ! ( = capturing group
      ! (?: = non-capturing group
      ! (?> = atomic group (no backtracking)
      ! (?= = positive lookahead
      ! (?! = negative lookahead
      ! (?<= = positive lookbehind
      ! (?<! = negative lookbehind
      ! (?<Name> = named capturing group
      ! (?i) = case insensitive mode
      ! (?m) = multiline mode
      ! (?s) = dotall mode
      ! (?x) = extended mode
      ! (?-i) = turn off case insensitive
      ! (?i:...) (?-i:...) (?i-s:...) = non-capturing group with these modes
      !-------------------------------------------------------------------------
      of 40                                                                              ! '('
        readAs = 0
        if x + 1 = len and pRegex[len] = '?'
          self.lastError.setValue('[VitRegex.compileRegex] Incomplete (? construct at end of pattern in: ' & pRegex)
          self.lastError.trace()
          self.compilerRetCode = false
          return false
        end
        if x + 2 <= len and pRegex[x+1] = '?'
          ! Special construct starting with (?
          do newForms
          case choose(readAs = 0, val(pRegex[x+2]), -1)
          of -1                                                                          ! one of the forms that newForms reads


          !---------------------------------------------------------------------
          ! NON-CAPTURING GROUP: (?:...)
          !---------------------------------------------------------------------
          of 58 ; isCapturing = false ; x += 2                                           ! <colon>

          !---------------------------------------------------------------------
          ! ATOMIC GROUP: (?>...)
          !---------------------------------------------------------------------
          of 62 ; isCapturing = false ; isAtomic = true ; x += 2                         ! '>'

          !---------------------------------------------------------------------
          ! INLINE MODIFIERS: (?i), (?m), (?s), (?x) or combinations (?im) etc
          !---------------------------------------------------------------------
          ! Change matching mode - these affect all subsequent pattern elements
          !---------------------------------------------------------------------
          of 105 orof 109 orof 115 orof 120                                              ! 'i' orof 'm' orof 's' orof 'x'
            ! Scan forward consuming all modifier chars until we hit )
            y = x + 2
            modOff = false
            z = self.noCase + 2 * self.multiLine + 4 * self.dotAll + 8 * self.extendedMode ! the modes in force before it
            loop while y <= len
              case val(pRegex[y])
              of 105 ; self.noCase       = choose(~modOff)                               ! on, or off after a -
              of 109 ; self.multiLine    = choose(~modOff)
              of 115 ; self.dotAll       = choose(~modOff)
              of 120
                if ~modOff
                  if instring('x', pRegex[x + 1 : y - 1], 1, 1)                          ! (?xx) also skips blanks inside [...] in other engines
                    self.lastError.setValue('[VitRegex.compileRegex] (?xx) at position ' & x & ' is not supported (write one x, and no blanks inside [...]) in: ' & pRegex)
                    do refuse
                  end
                end
                self.extendedMode = choose(~modOff)
              of 45                                                                      ! '-' as in (?i-s): the flags after it are turned off
                if modOff                                                                ! only one - is allowed
                  self.lastError.setValue('[VitRegex.compileRegex] Invalid modifier syntax at position ' & y & ' in: ' & pRegex)
                  self.lastError.trace()
                  self.compilerRetCode = false
                  return false
                end
                modOff = true
              of 58                                                                      ! <colon> - (?i:...) a group with these modes
                do optGroup
                break
              of 41                                                                      ! ')' - closes the modifier group
                x = y
                break
              else
                ! Unknown char or unterminated - compile error
                self.lastError.setValue('[VitRegex.compileRegex] Invalid modifier syntax at position ' & y & ' in: ' & pRegex)
                self.lastError.trace()
                self.compilerRetCode = false
                return false
              end
              y += 1
            end
            if y > len                                                                   ! Loop exhausted without finding )
              self.lastError.setValue('[VitRegex.compileRegex] Unterminated modifier group in: ' & pRegex)
              self.lastError.trace()
              self.compilerRetCode = false
              return false
            end
            if optModes < 0                                                              ! (the ( of an option group is made below)
              afterModifier = true                                                       ! (a quantifier straight after this has nothing to repeat)
              quantJust = false
              cycle
            end

          !---------------------------------------------------------------------
          ! TURN OFF MODIFIERS: (?-i), (?-m), (?-is) etc
          !---------------------------------------------------------------------
          of 45                                                                          ! '-'
            y = x + 3
            z = self.noCase + 2 * self.multiLine + 4 * self.dotAll + 8 * self.extendedMode ! the modes in force before it
            loop while y <= len
              case val(pRegex[y])
              of 105 ; self.noCase       = false                                         ! 'i'
              of 109 ; self.multiLine    = false                                         ! 'm'
              of 115 ; self.dotAll       = false                                         ! 's'
              of 120 ; self.extendedMode = false                                         ! 'x'
              of 58                                                                      ! <colon> - (?-i:...) a group with these modes
                do optGroup
                break
              of 41                                                                      ! ')' - end of modifier group
                x = y
                break
              else
                ! Unknown char or unterminated - compile error
                self.lastError.setValue('[VitRegex.compileRegex] Invalid modifier syntax at position ' & y & ' in: ' & pRegex)
                self.lastError.trace()
                self.compilerRetCode = false
                return false
              end
              y += 1
            end
            if y > len                                                                   ! Loop exhausted without finding )
              self.lastError.setValue('[VitRegex.compileRegex] Unterminated modifier group in: ' & pRegex)
              self.lastError.trace()
              self.compilerRetCode = false
              return false
            end
            if optModes < 0                                                              ! (the ( of an option group is made below)
              afterModifier = true                                                       ! (a quantifier straight after this has nothing to repeat)
              quantJust = false
              cycle
            end

          !---------------------------------------------------------------------
          ! INLINE COMMENT: (?#...)
          !---------------------------------------------------------------------
          ! Everything between (?# and the closing ) is ignored completely.
          ! Allows readable pattern documentation without affecting matching.
          !---------------------------------------------------------------------
          of 35                                                                          ! '#'
            ! Find the closing ) - note: backslash has no special meaning inside comments
            y = self.stTmp.findByte(41, x+3,,pRegex)                                     ! ')'
            if y = 0
              ! No closing ) found - compilation error
              self.lastError.setValue('[VitRegex.compileRegex] Comment (?# at position ' & x & ' has no closing ) in: ' & pRegex)
              self.lastError.trace()
              self.compilerRetCode = false
              return false
            end
            x = y                                                                        ! Skip entire comment including closing )
            cycle                                                                        ! Do not create any token

          !---------------------------------------------------------------------
          ! POSITIVE LOOKAHEAD: (?=...)
          !---------------------------------------------------------------------
          ! Matches if pattern ahead matches, but doesn't consume characters
          !---------------------------------------------------------------------
          of 61                                                                          ! '='
            isAssertion = true
            assertionType = '='
            x += 2

          !---------------------------------------------------------------------
          ! NEGATIVE LOOKAHEAD: (?!...)
          !---------------------------------------------------------------------
          ! Matches if pattern ahead does not match
          !---------------------------------------------------------------------
          of 33                                                                          ! '!'
            isAssertion = true
            assertionType = '!'
            x += 2

          !---------------------------------------------------------------------
          ! LOOKBEHIND AND NAMED GROUPS: (?<...
          !---------------------------------------------------------------------
          ! (?<=...) = positive lookbehind
          ! (?<!...) = negative lookbehind
          ! (?<Name>...) = named capturing group
          !---------------------------------------------------------------------
          of 60                                                                          ! < ie.'<<' where '<<' represents a single <
            if x + 3 <= len
              case val(pRegex[x+3])
              of 61 orof 33                                                              ! '=' orof '!'
                ! Lookbehind assertion
                isAssertion = true
                assertionType = '<<' & pRegex[x+3]                                       ! <= or <!
                x += 3
              else
                ! Named capturing group: (?<Name>...)
                y = x+2
                loop
                  y = self.stTmp.findByte(62, y+1,,pRegex)                               ! '>'
                  if ~y
                    ! No closing > found - compile error
                    self.lastError.setValue('[VitRegex.compileRegex] Named group missing closing > in: ' & pRegex)
                    self.lastError.trace()
                    self.compilerRetCode = false
                    return false
                  end
                  if pRegex[y-1] = '\' then cycle.                                       ! Escaped > so keep looking

                  if y = x + 3 or ~pRegex[x+3 : y-1]
                    ! Empty name: (?<>) or (?<    >) - compile error
                    self.lastError.setValue('[VitRegex.compileRegex] Empty named group (no name between << and >) at position ' & x & ' in: ' & pRegex)
                    self.lastError.trace()
                    self.compilerRetCode = false
                    return false
                  end

                  if self.stTmp.findByte(45, x+3, y-1, pRegex)                           ! '-'
                    ! A .NET balancing group: (?<<name-other>...) or (?<<-other>...)
                    self.lastError.setValue('[VitRegex.compileRegex] Balancing groups (?<<name-other>...) are not supported, at position ' & x & ' in: ' & pRegex)
                    self.lastError.trace()
                    self.compilerRetCode = false
                    return false
                  end

                  ! A name holds only letters, digits and _
                  loop nmPos = x+3 to y-1
                    if ~self.isWordChar(pRegex[nmPos]) then break.
                  end
                  if nmPos < y
                    self.lastError.setValue('[VitRegex.compileRegex] A group name may hold only letters, digits and _, at position ' & x & ' in: ' & pRegex)
                    self.lastError.trace()
                    self.compilerRetCode = false
                    return false
                  end

                  ! Extract the group name
                  thisGroupName.setValue(pRegex[x+3 : y-1])
                  isCapturing = true
                  x = y
                  break
                end
              end
            else
              ! (?< at end of pattern with nothing after - compile error
              self.lastError.setValue('[VitRegex.compileRegex] Incomplete (?<< construct at end of pattern in: ' & pRegex)
              self.lastError.trace()
              self.compilerRetCode = false
              return false
            end

          !---------------------------------------------------------------------
          ! ANY OTHER (?... FORM IS NOT SUPPORTED: refuse it
          !---------------------------------------------------------------------
          ! e.g. (?|...)
          !---------------------------------------------------------------------
          else
            self.lastError.setValue('[VitRegex.compileRegex] Unsupported group syntax (?' & pRegex[x+2] & ' at position ' & x & ' in: ' & pRegex)
            self.lastError.trace()
            self.compilerRetCode = false
            return false
          end
        end

        !-----------------------------------------------------------------------
        ! CREATE GROUP TOKEN
        !-----------------------------------------------------------------------
        if readAs < 2
          if isAssertion
            ! Zero-width assertion token (Q)
            tokenType = 'Q'
            tokenValue.setValue(assertionType)
          else
            ! Regular group token (G)
            tokenType = 'G'
            tokenValue.setValue('(')
            if isCapturing
              ! Assign a group ID for capturing groups
              self.groupCounter += 1
              thisGroupID = self.groupCounter
            else
              ! Non-capturing group has groupID = 0
              thisGroupID = 0
            end
          end
          bracketCount += 1
          if bracketCount > 1000                                                         ! the methods that study a pattern call themselves for each level: many thousands would use up the stack
            self.lastError.setValue('[VitRegex.compileRegex] More than 1000 brackets inside each other, at position ' & x & ' in: ' & pRegex)
            self.lastError.trace()
            self.compilerRetCode = false
            return false
          end
          ! Remember the modes in force here: (?i) (?m) (?s) (?x) inside the group end with the group
          ! (and whether it is a lookahead or lookbehind)
          flagStack.set(bracketCount, self.noCase + 2 * self.multiLine + 4 * self.dotAll + 8 * self.extendedMode + 16 * isAssertion)
          condStack.set(bracketCount, 0)
        end

      !-------------------------------------------------------------------------
      ! CLOSING PARENTHESIS: )
      !-------------------------------------------------------------------------
      of 41                                                                              ! ')'
        if bracketCount > 0
          if condStack.get(bracketCount) > 0 then do notCondition.                       ! (?(..)a) is (?(..)a|)
          tokenType = 'G'
          tokenValue.setValue(')')
          z = flagStack.get(bracketCount)                                                ! back to the modes in force before the group
          self.noCase       = band(z, 1)
          self.multiLine    = band(bshift(z, -1), 1)
          self.dotAll       = band(bshift(z, -2), 1)
          self.extendedMode = band(bshift(z, -3), 1)
          isAssertion       = band(bshift(z, -4), 1)                                     ! (marks the token of this ) : see isLookaroundEnd)
          bracketCount -= 1
        else
          ! Unmatched ) - compile error
          self.lastError.setValue('[VitRegex.compileRegex] Unmatched closing parenthesis at position ' & x & ' in: ' & pRegex)
          self.lastError.trace()
          self.compilerRetCode = false
          return false
        end

      !-------------------------------------------------------------------------
      ! ANCHORS
      !-------------------------------------------------------------------------

      of 94 ; tokenType = 'N' ; tokenValue.setValue('^')                                 ! '^'  ! Start of line/string
      of 36 ; tokenType = 'E' ; tokenValue.setValue('$')                                 ! '$'  ! End of line/string

      !-------------------------------------------------------------------------
      ! ALTERNATION: |
      !-------------------------------------------------------------------------
      ! Matches left side OR right side
      !-------------------------------------------------------------------------
      of 124                                                                             ! '|'
        y = 0
        if bracketCount then y = condStack.get(bracketCount).
        if ~y
          tokenType = 'O'
          tokenValue.setValue('|')
        else
          if y > 0
            get(self.patterns, y)
            if self.patterns.value.getValue() = '?F' then y = 0.
          end
          if y < 1
            self.lastError.setValue('[VitRegex.compileRegex] ' & choose(y = 0, 'A | in (?(DEFINE)...)', 'More than two alternatives after a condition') & ', at position ' & x & ' in: ' & pRegex)
            do refuse
          end
          do notCondition                                                                ! the | between the two parts of (?(..)a|b)
        end


      !-------------------------------------------------------------------------
      ! DEFAULT: Literal character (COALESCING OPTIMISATION)
      !-------------------------------------------------------------------------
      else
        tokenType = 'L'
        tokenValue.setValue(c)

        ! Look ahead to grab consecutive literals
        ! (not in extended mode: there a blank or a comment may stand between a character and its
        !  quantifier, as in "ab +", so each character stays a token of its own)
        loop while x < len and ~self.extendedMode
           ! 1. Peek at next char (candidate to merge)
           c1 = pRegex[x+1]

           ! 2. Stop if next char is special (start of new token type)
           if self.stTmp.containsByte(b1,'\[](){{}.*+?|^$')                              ! note b1 is over c1
              break
           end

           ! 3. Stop if the next char is followed by a quantifier!
           if x + 2 <= len
              case val(pRegex[x+2])
              of 42 orof 43 orof 63 orof 123                                             ! * + ? {
                 break
              end
              if x + 4 <= len and pRegex[x+2 : x+4] = '(?#' then break.                  ! a comment: a quantifier may follow it
           end

           ! 4. Safe to merge - append to current token
           tokenValue.append(c1)
           x += 1
        end
      end
    end

    !---------------------------------------------------------------------------
    ! ADD TOKEN to PATTERNS queue
    !---------------------------------------------------------------------------
    if tokenType
      afterModifier = false
      quantJust = false
      clear(self.patterns)

      if tokenType = 'C'
        self.patterns.bitmap = tmpBitmap
      end

      ! === OPTIMISATION: PRE-LOWERCASE LITERALS ===
      ! If case-insensitive, lower the pattern NOW so we don't have to do it
      ! repeatedly inside the tight matching loop.
      if tokenType = 'L' and self.noCase
         vrLowerSt(tokenValue)
      end
      ! ============================================

      self.patterns.tokenType = tokenType
      self.patterns.value &= self.getStFromPool()                                        ! Get StringTheory from pool
      self.patterns.value.setValue(tokenValue)
      self.patterns.quantMin = 1
      self.patterns.quantMax = 1
      self.patterns.isLazy   = false
      self.patterns.groupID  = thisGroupID
      self.patterns.noCase = self.noCase                                                 ! Capture current mode
      self.patterns.isAtomic = isAtomic
      self.patterns.linkIndex = choose(tokenType = 'G' and isAssertion, -1, 0)           ! Initialize link index (-1 on the ) of a lookahead or lookbehind)
      self.patterns.nextAltIndex = 0                                                     ! Initialize next alternation index
      self.patterns.tokenDotAll   = choose(self.dotAll and ~lineBreakDot)                ! (\N never matches a line break)
      lineBreakDot = false
      self.patterns.tokenMultiLine = self.multiLine
      add(self.patterns)
      if optModes >= 0                                                                   ! the ( of (?i:...): from here on its modes hold, until its )
        self.noCase       = band(optModes, 1)
        self.multiLine    = band(bshift(optModes, -1), 1)
        self.dotAll       = band(bshift(optModes, -2), 1)
        self.extendedMode = band(bshift(optModes, -3), 1)
        optModes = -1
      end

      !-------------------------------------------------------------------------
      ! REGISTER CAPTURING GROUP
      !-------------------------------------------------------------------------
      ! If this is a capturing group, create entries in matchGroups and groupNames
      !-------------------------------------------------------------------------
      if thisGroupId
        ! Handle named groups
        if thisGroupName._dataEnd

          ! Explicitly pad groupNames to ensure the index matches the GroupID
          ! This is necessary because groupNames[N] must correspond to Group N
          loop while self.groupNames.records() < thisGroupId
             self.groupNames.addLine('')
          end

          do linkName                                                                    ! (a name given twice is looked at when the whole pattern is read)
          self.groupNames.setLine(thisGroupId, thisGroupName.valuePtr[1 : thisGroupName._dataEnd])
        end

        ! Add matchGroup entry for this group
        ! REMEMBER: matchGroups[1] = Group 0, matchGroups[2] = Group 1, etc.
        clear(self.matchGroups)
        self.matchGroups.groupId = thisGroupId
        add(self.matchGroups)
      end
    end
  end                                                                                    ! end of main compilation loop x = 1 to len

  ! Check for trailing backslash on pattern
  if inEscapeSequence
    self.lastError.setValue('[VitRegex.compileRegex] Trailing backslash at end of pattern in: ' & pRegex)
    self.lastError.trace()
    self.compilerRetCode = false
    return false
  end

  ! Check for unmatched opening parentheses
  if bracketCount > 0
    self.lastError.setValue('[VitRegex.compileRegex] ' & bracketCount & ' unmatched opening parenthesis "(" in: ' & pRegex)
    self.lastError.trace()
    self.compilerRetCode = false
    return false
  end

  ! The warning about a {0} that removed something: the last one, written once here as it holds the whole pattern
  if zeroPos > 0
    self.lastError.setValue('[VitRegex.compileRegex] Warning: {{0} quantifier finishing at position ' & zeroPos & |
                            ' makes preceding group impossible - group removed in: ' & pRegex                   & |
                            ' Note: group numbers after this are unaffected.')
    self.lastError.trace()
  elsif zeroPos < 0
    self.lastError.setValue('[VitRegex.compileRegex] Warning: {{0} quantifier finishing at position ' & -zeroPos & |
                            ' makes preceding token impossible - token removed in: ' & pRegex)
    self.lastError.trace()
  end

  ! Every group is known now: a \N needs its group
  if topRef > self.groupCounter
    self.lastError.setValue('[VitRegex.compileRegex] A backreference to group ' & topRef & ', which does not exist, in: ' & pRegex)
    do refuse
  end

  ! The names in \k<name>
  if fwdNames
    loop x = 1 to records(self.patterns)
      get(self.patterns, x)
      if self.patterns.tokenType = 'R' and self.patterns.value._dataEnd > 1 and self.patterns.value.valuePtr[1] = '?'
        thisGroupName.setValue(self.patterns.value.valuePtr[2 : self.patterns.value._dataEnd])
        do findGroup
        if ~foundGroup and thisGroupName.valuePtr[1] = '#'
          self.lastError.setValue('[VitRegex.compileRegex] A backreference to group ' & thisGroupName.valuePtr[2 : thisGroupName._dataEnd] & ', which does not exist, in: ' & pRegex)
          do refuse
        end
        if ~foundGroup
          self.lastError.setValue('[VitRegex.compileRegex] Named backreference not found: ' & thisGroupName.getValue())
          self.lastError.trace()
          self.compilerRetCode = false
          return false
        end
        self.patterns.value.setValue(foundGroup)
        loop y = foundGroup + 1 to records(self.groupNames)
          if self.groupNames.getLine(y) = thisGroupName.getValue() then self.patterns.oneWay = 3 ; break. ! other groups have this name too (see backrefIndex)
        end
        put(self.patterns)
      elsif self.patterns.tokenType = 'M' or (self.patterns.tokenType = 'Q' and self.patterns.value.valuePtr[1] = '?')
        self.plainSearch = true
        y = choose(self.patterns.tokenType = 'M', 2, 3)
        if self.patterns.value._dataEnd < y then cycle.                                  ! (?(DEFINE)
        thisGroupName.setValue(self.patterns.value.valuePtr[y : self.patterns.value._dataEnd])
        do findGroup
        if ~foundGroup and thisGroupName.getValue() <> '#0'
          self.lastError.setValue('[VitRegex.compileRegex] ' & choose(y = 2, 'A call of', 'A condition on') & ' group ' & |
                                  choose(thisGroupName.valuePtr[1] <> '#', thisGroupName.getValue(), thisGroupName.sub(2, 20)) & ', which does not exist, in: ' & pRegex)
          do refuse
        end
        self.patterns.setsAt = foundGroup
        put(self.patterns)
      end
    end
    thisGroupName._dataEnd = 0
  end

  !-----------------------------------------------------------------------------
  ! OPTIMISATIONS - we spend time during regex compile to save time in searching
  !-----------------------------------------------------------------------------
  if ~self.plainSearch then self.simplifyGroups().                                       ! brackets that do nothing go, literals side by side become one (before the tokens are linked)
  self.linkPatterns()                                                                    ! Link Brackets and Alternations. do this one FIRST (others rely on it)
  if self.plainSearch then do linkCalls.
  if ~self.plainSearch then self.analyseNextTokens().                                    ! what follows each token (tryMatch uses it)
  if ~self.plainSearch then self.analyseAltLists().                                      ! lists of alternatives that each begin with a literal, as cat|dog|cow (tryMatch uses it)

  ! A name given to two groups is allowed only where the two are different alternatives: a | between them at the
  ! level of the closest group that holds both (or at the top level)
  ! Each group is compared only with the nearest one before it that has its name. That is enough: of three groups in
  ! a row, the closest group that holds the first and the third also holds the second, and it is the closest one that
  ! holds the first and the second, or the second and the third: the | found for those two stands between the outer two
  ! (a group that {0} removed has no bracket left: its name is free)
  if sameName
    loop x = 1 to records(self.patterns)
      get(self.patterns, x)
      if self.patterns.groupID and ~groupTok.get(self.patterns.groupID) then groupTok.set(self.patterns.groupID, x). ! (the first: a condition is copied with its groups)
    end
    loop z = 2 to self.groupNames.records()
      hx2 = groupTok.get(z)
      if ~hx2 then cycle.
      y = nameLink.get(255 + 2 * z)
      loop while y
        if groupTok.get(y) and self.groupNames.getLine(y) = self.groupNames.getLine(z) then break.
        y = nameLink.get(255 + 2 * y)
      end
      if ~y then cycle.
      hx1 = groupTok.get(y)
      dupAlt = false
      loop x = hx1 to hx2 - 1
        get(self.patterns, x)
        if self.patterns.tokenType = 'O'
          dupAlt = true                                                                  ! a | at the level walked
        elsif self.patterns.tokenType = 'Q' or (self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '(')
          if self.patterns.linkIndex > x then x = self.patterns.linkIndex.               ! a group the second is not in: skipped whole
        elsif self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = ')'
          dupAlt = false                                                                 ! out of a group the second is not in: its | do not count
        end
      end
      if ~dupAlt
        loop x = 1 to hx2                                                                ! is there a | before the second group?
          get(self.patterns, x)
          if self.patterns.tokenType = 'O' then break.
        end
        if x > hx2
          self.lastError.setValue('[VitRegex.compileRegex] Duplicate named group ''' & self.groupNames.getLine(y) & |
                                  ''' at position ' & nameLink.get(256 + 2 * z) & ' in: ' & pRegex)
        else
          self.lastError.setValue('[VitRegex.compileRegex] Duplicate named group ''' & self.groupNames.getLine(y) & ''' outside of alternation in: ' & pRegex)
        end
        self.lastError.trace()
        self.compilerRetCode = false
        return false
      end
    end
  end
  if ~self.plainSearch then self.analyseLiteralPrefix().                                 ! look for prefix optimisation opportunities

  !-----------------------------------------------------------------------------
  ! PURE LITERAL DETECTION
  !-----------------------------------------------------------------------------
  ! If we extracted a literal prefix AND the pattern is just that single literal,
  ! we can skip TryMatch entirely and use direct string search
  !-----------------------------------------------------------------------------
  if self.literalPrefix._dataEnd > 0 and records(self.patterns) = 1
    get(self.patterns, 1)
    if self.patterns.tokenType = 'L' and                                                 |
       self.patterns.quantMin = 1    and                                                 |
       self.patterns.quantMax = 1
      self.isPureLiteral = true
      self.minMatchLength = self.literalPrefix._dataEnd
    end
  end

  ! we run extra analysis unless it's a pure literal (as we do a simple search in that case)
  if ~self.isPureLiteral and ~self.plainSearch
    self.analyseLiteralSuffix()
    self.analyseRequiredToken()                                                          ! look for required token optimisation opportunities
    self.analyseMinLength()                                                              ! calculate minimum match length
    self.analyseFirstCharSet()                                                           ! calculate first character set
    if ~self.hasFirstCharSet                                                             ! not found: a pattern that starts with a group inside a group, as ((a|b)c), is looked at once more
      if self.firstChars(1, records(self.patterns), self.firstCharSet, 1) = 1
        self.hasFirstCharSet = true
      else
        clear(self.firstCharSet, -1)
      end
    end
    self.analyseLeadRun()                                                                ! a pattern that starts with a single character repeated without limit, as \w+\d or .*X
    self.analyseBehindText()                                                             ! a pattern that starts with a lookbehind that ends with fixed text, as (?<=user=)\w+
    self.analyseEndBound()                                                               ! a pattern that can only end at the end of the text, as \w+\s*$
  end

  if self.requiredToken.records() = 0                    and                             |
     self.literalPrefixNoCase = self.literalSuffixNoCase and                             |
     self.literalPrefix.equals(self.literalSuffix)
  ! check if prefix and suffix the same as there is no point searching both - do not move this code higher up!
    self.literalPrefix._dataEnd = 0                                                      ! free()
  end

  !-----------------------------------------------------------------------------
  ! OPTIMISATION: Pre-calculate Lookbehind Lengths
  !-----------------------------------------------------------------------------
  ! This allows O(1) checking in TryMatch instead of re-scanning
  !-----------------------------------------------------------------------------
  loop x = 1 to records(self.patterns)

    get(self.patterns, x)

    ! If this is a Lookaround node ('Q')
    if self.patterns.tokenType = 'Q' and self.plainSearch
      hx1 = 0
      hx2 = 0                                                                            ! the end of a lookaround inside this one
      z   = self.patterns.linkIndex - 1
      loop y = x to z
        get(self.patterns, y)
        if self.patterns.tokenType = 'M' or (self.patterns.tokenType = 'Q' and self.patterns.value.valuePtr[1] = '?')
          hx1 = 1
          if y > hx2 then hx1 = 2 ; break.
        elsif self.patterns.tokenType = 'Q' and y > x and y > hx2
          hx2 = self.patterns.linkIndex
        end
      end
      get(self.patterns, x)
      if hx1
        ! A recursion or a condition inside: nothing is known about its characters, nor about its length, unless
        ! each of them stands in a lookaround of its own, which takes no text
        if hx1 = 2
          hx1 = 0
          hx2 = -1
        else
          self.analyseSubPatternLengths(x + 1, self.patterns.linkIndex - 1, hx1, hx2)
          get(self.patterns, x)
        end
        self.patterns.minLen = hx1
        self.patterns.maxLen = hx2
        if self.patterns.value.valuePtr[1] = '<<'
          y = self.lbSets._dataEnd
          self.lbSets.setLength(y + 258)
          self.lbSets.valuePtr[y + 1 : y + 256] = all(chr(255), 256)
          self.lbSets.valuePtr[y + 257] = chr(1)
          self.lbSets.valuePtr[y + 258] = chr(0)
          self.patterns.setsAt = y + 1
        end
        put(self.patterns)
        cycle
      end
    end
    if self.patterns.tokenType = 'Q'
      if self.patterns.value.valuePtr[1] = '<<'
        if ~self.plainSearch then self.lookbehindFirstCount(x, self.patterns.linkIndex). ! (before the lengths and the sets, which then see the count it leaves)
        get(self.patterns, x)
      end
      ! Calculate min/max length of the pattern inside the lookaround
      ! We pass x+1 (start of content) and linkIndex-1 (end of content)

      self.analyseSubPatternLengths(x + 1, self.patterns.linkIndex - 1, hx1, hx2)        ! last 2 parms are min and max lengths

      get(self.patterns, x)                                                              ! reget this as queue position likely moved
      self.patterns.minLen = hx1
      self.patterns.maxLen = hx2
      put(self.patterns)                                                                 ! and update

      ! A lookbehind: which characters its text can hold, start with and end with (all 256 when that is not known)
      if self.patterns.value.valuePtr[1] = '<<' then self.lookbehindSets(x, self.patterns.linkIndex).
    end
  end

  ! Store the compiled pattern for future reference
  self.compiledPattern.setValue(pRegex)

  self.lowerTextNeeded = self.literalPrefixNoCase
  if self.behindTextNoCase then self.lowerTextNeeded = true.
  if ~self.lowerTextNeeded
    ! check if at least one required token is case-insensitive
    loop x = 1 to maximum(self.requiredTokenNoCase, 1)
      if self.requiredTokenNoCase[x]
        self.lowerTextNeeded = true
        break
      end
    end
  end

  self.hasTopAlternation = choose(self.plainSearch or self.scanForAlternation(1))        ! a fact about the pattern that findPos needs at every search

  self.initialiseMatchGroups()                                                           ! the memory for the captures is ready, also for a program that calls tryMatch by itself

  self.compilerRetCode = true
  return true

! optGroup: (?i:...) is the same as (?:(?i)...). The modes just read go into optModes, and those in force before (z) come back until the ( is a token
optGroup  routine
  optModes = self.noCase + 2 * self.multiLine + 4 * self.dotAll + 8 * self.extendedMode
  self.noCase       = band(z, 1)
  self.multiLine    = band(bshift(z, -1), 1)
  self.dotAll       = band(bshift(z, -2), 1)
  self.extendedMode = band(bshift(z, -3), 1)
  isCapturing = false
  x = y

! boundName: \b{wb}, \b{sb} and the like are other kinds of boundary in Perl and PCRE2, not a \b and plain text
boundName  routine
  y = x + 1
  if y < len and pRegex[y] = '{{'
    loop
      y += 1
      if y > len then break.
      case val(pRegex[y])
      of 65 to 90 orof 97 to 122 orof 95 orof 32             ! a letter, _ or a blank
      of 125                                                 ! '}'
        if y = x + 2 then break.
        self.lastError.setValue('[VitRegex.compileRegex] \' & c & pRegex[x + 1 : y] & ' at position ' & x-1 & ' is not supported (for the text itself write \{{) in: ' & pRegex)
        do refuse
      else
        break
      end
    end
  end

! refuse: the pattern is not accepted. lastError says why
refuse  routine
  self.lastError.trace()
  self.compilerRetCode = false
  return false

! readName: the name that starts at nmFrom and ends before the character nmTerm goes into thisGroupName. nmPos = the place of nmTerm
readName  routine
  nmPos = nmFrom
  loop while nmPos <= len
    if val(pRegex[nmPos]) = nmTerm then break.
    if ~self.isWordChar(pRegex[nmPos])
      self.lastError.setValue('[VitRegex.compileRegex] A group name may hold only letters, digits and _, at position ' & nmPos & ' in: ' & pRegex)
      do refuse
    end
    nmPos += 1
  end
  if nmPos > len or nmPos = nmFrom
    self.lastError.setValue('[VitRegex.compileRegex] ' & choose(nmPos = nmFrom, 'A name is missing', 'No ' & chr(nmTerm) & ' after the name') & ' at position ' & nmFrom & ' in: ' & pRegex)
    do refuse
  end
  thisGroupName.setValue(pRegex[nmFrom : nmPos - 1])

! readRef: a group given by its number (3), counted back or on from here (-1 +1), or by its name. A number goes into thisGroupName
! with a # before it. nmPos = the place of nmTerm, or, when nmTerm is -1, of the last digit
readRef  routine
  nmPos = nmFrom
  hx1 = 0
  if nmPos <= len and (pRegex[nmPos] = '-' or pRegex[nmPos] = '+')
    hx1 = val(pRegex[nmPos])
    nmPos += 1
  end
  z = nmPos
  refNum = 0
  loop while nmPos <= len
    case val(pRegex[nmPos])
    of 48 to 57
      if refNum < 100000 then refNum = refNum * 10 + val(pRegex[nmPos]) - 48.
      nmPos += 1
      cycle
    end
    break
  end
  if nmPos = z and ~hx1 and nmTerm <> -1
    do readName
  else
    if nmTerm = -1
      nmPos -= 1
      if nmPos < z then z = 0.
    elsif nmPos = z or nmPos > len
      z = 0
    elsif val(pRegex[nmPos]) <> nmTerm
      z = 0
    end
    if ~z or (hx1 and ~refNum)
      self.lastError.setValue('[VitRegex.compileRegex] A group number or name is expected at position ' & nmFrom & ' in: ' & pRegex)
      do refuse
    end
    case hx1
    of 45 ; refNum = self.groupCounter + 1 - refNum                                      ! -1 is the last group opened
    of 43 ; refNum = self.groupCounter + refNum                                          ! +1 is the next one
    end
    if hx1 and refNum < 1
      self.lastError.setValue('[VitRegex.compileRegex] There are not so many groups before position ' & nmFrom & ' in: ' & pRegex)
      do refuse
    end
    thisGroupName.setValue('#' & refNum)
  end

! findGroup: foundGroup = the number of the group that thisGroupName names (0 = there is none)
findGroup  routine
  if thisGroupName.valuePtr[1] = '#'
    foundGroup = thisGroupName.valuePtr[2 : thisGroupName._dataEnd]
    if foundGroup > self.groupCounter then foundGroup = 0.
  else
    foundGroup = self.getGroupIndex(thisGroupName.getValuePtr())
  end

! addTok: one more token, tokenType with tokenValue
addTok  routine
  clear(self.patterns)
  self.patterns.tokenType      = tokenType
  self.patterns.value         &= self.getStFromPool()
  self.patterns.value.setValue(tokenValue)
  self.patterns.quantMin       = 1
  self.patterns.quantMax       = 1
  self.patterns.noCase         = self.noCase
  self.patterns.tokenDotAll    = self.dotAll
  self.patterns.tokenMultiLine = self.multiLine
  self.patterns.linkIndex      = xtLink                                                  ! (-1 on the ) of a lookaround)
  if xtAt
    add(self.patterns, xtAt)                                                             ! in the middle, at this place
  else
    add(self.patterns)
  end
  tokenType     = ''
  afterModifier = false
  quantJust     = false

! addCall: a call of the group in thisGroupName: (?1) is the token M in brackets of its own, which take the quantifier.
! The closing bracket is left to the main loop
addCall  routine
  xtLink = 0
  xtAt   = 0
  tokenType = 'G' ; tokenValue.setValue('(') ; do addTok
  tokenType = 'M' ; tokenValue.setValue('&' & thisGroupName.getValue()) ; do addTok
  tokenType = 'G' ; tokenValue.setValue(')')
  fwdNames  = true
  x         = nmPos

! newForms: the forms (?P..) (?'name'..) (?&name) (?R) (?1) (?(..)..|..)
!
! A condition becomes two alternatives, each with its own test: (?(1)a|b) is (?:[group 1 is set]a|(?![group 1 is set])b).
! The test is a lookaround without contents, '?' and a letter: ?N a group, ?R a recursion, ?F never (DEFINE). When the
! condition is a lookaround itself it is the test. The second test stops b when a was right but what follows failed
newForms  routine
  readAs = 0
  y = x + 3
  case val(pRegex[x+2])
  of 80                                                                                  ! 'P'
    if y > len then exit.
    nmFrom = x + 4
    case val(pRegex[y])
    of 60                                                                                ! (?P<name>..)
      nmTerm = 62
      do readName
      nameBack = 4
      x = nmPos
      readAs = 1
    of 61                                                                                ! (?P=name) is \k<name>
      nmTerm = 41
      do readName
      tokenType = 'R'
      tokenValue.setValue('?' & thisGroupName.getValue())
      fwdNames = true
      x = nmPos
      readAs = 2
    of 62                                                                                ! (?P>name)
      nmTerm = 41
      do readName
      do addCall
      readAs = 2
    end
  of 39                                                                                  ! (?'name'..)
    nmFrom = y
    nmTerm = 39
    do readName
    x = nmPos
    readAs = 1
  of 38                                                                                  ! (?&name)
    nmFrom = y
    nmTerm = 41
    do readName
    do addCall
    readAs = 2
  of 82                                                                                  ! (?R)
    if y > len then exit.
    if pRegex[y] <> ')' then exit.
    thisGroupName.setValue('#0')
    nmPos = y
    do addCall
    readAs = 2
  of 48 to 57 orof 43 orof 45                                                            ! (?1) (?+1) (?-1)
    if pRegex[x+2] = '-'                                                                 ! ((?-i) is a mode change)
      if y > len then exit.
      if val(pRegex[y]) < 48 or val(pRegex[y]) > 57 then exit.
    end
    nmFrom = x + 2
    nmTerm = 41
    do readRef
    do addCall
    readAs = 2
  of 40                                                                                  ! (?(..)..|..)
    if y > len then exit.
    condKind = ''
    case val(pRegex[y])
    of 63                                                                                ! a lookaround: it is read next, by the main loop
      z = 0
      if y < len
        case val(pRegex[y+1])
        of 61 orof 33
          z = 1
        of 60
          if y + 2 <= len
            if pRegex[y+2] = '=' or pRegex[y+2] = '!' then z = 1.
          end
        end
      end
      if ~z then do badCondition.
      nmPos = x + 1
    of 48 to 57 orof 43 orof 45
      condKind = 'N'
      nmFrom = y
      nmTerm = 41
      do readRef
      if ~refNum then do badCondition.
    of 60 orof 39                                                                        ! <name> 'name'
      condKind = 'N'
      nmFrom = y + 1
      nmTerm = choose(pRegex[y] = '''', 39, 62)
      do readName
      nmPos += 1
    of 82                                                                                ! R, R1, R&name
      condKind = 'R'
      nmPos = y + 1
      thisGroupName.setValue('#0')
      if nmPos <= len
        nmFrom = nmPos
        nmTerm = 41
        case val(pRegex[nmPos])
        of 48 to 57
          do readRef
        of 38
          nmFrom += 1
          do readName
        end
      end
    of 68                              ! DEFINE
      condKind = 'F'
      nmPos = y + 6
      thisGroupName._dataEnd = 0
      if nmPos > len then do badCondition.
      if pRegex[y : y+5] <> 'DEFINE' then do badCondition.
    else
      do badCondition
    end
    if condKind
      if nmPos > len then do badCondition.
      if pRegex[nmPos] <> ')' then do badCondition.
    end
    xtLink = 0
    xtAt   = 0
    tokenType = 'G' ; tokenValue.setValue('(') ; do addTok
    bracketCount += 1
    if bracketCount > 1000
      self.lastError.setValue('[VitRegex.compileRegex] More than 1000 brackets inside each other, at position ' & x & ' in: ' & pRegex)
      do refuse
    end
    flagStack.set(bracketCount, self.noCase + 2 * self.multiLine + 4 * self.dotAll + 8 * self.extendedMode)
    condStack.set(bracketCount, records(self.patterns) + 1)
    self.plainSearch = true
    if condKind
      tokenType = 'Q'
      tokenValue.setValue('?' & condKind)
      if thisGroupName._dataEnd then tokenValue.append(thisGroupName).
      do addTok
      tokenType = 'G' ; tokenValue.setValue(')') ; xtLink = -1 ; do addTok
      xtLink = 0
      fwdNames = true
    end
    x = nmPos
    readAs = 2
  end

badCondition  routine
  self.lastError.setValue('[VitRegex.compileRegex] The condition at position ' & x & ' is not a group number, <<name>, ''name'', R, R1, R&name, DEFINE or a lookaround, in: ' & pRegex)
  do refuse

! notCondition: the | of (?(..)a|b), and before b the opposite of the condition: (?!..) round a copy of it
notCondition  routine
  z = condStack.get(bracketCount)
  condStack.set(bracketCount, -z)
  xtLink = 0
  xtAt   = 0
  tokenType = 'O' ; tokenValue.setValue('|') ; do addTok
  get(self.patterns, z)
  if self.patterns.value.getValue() <> '?F'            ! (DEFINE: nothing is left to match, and that is right)
    ! (?(?!X)a|b): the opposite of the condition is (?=X), which keeps what X captures, as in PCRE and Perl
    nmFrom = self.patterns.value.findByte(33)          ! '!'
    if self.patterns.tokenType <> 'Q' then nmFrom = 0.
    if ~nmFrom then tokenType = 'Q' ; tokenValue.setValue('!') ; do addTok.
    hx1 = 0
    hx2 = z
    loop
      get(self.patterns, hx2)
      case self.patterns.tokenType
      of 'Q'
        hx1 += 1
      of 'G'
        hx1 += choose(self.patterns.value.valuePtr[1] = '(', 1, -1)
      end
      copySt &= self.patterns.value
      self.patterns.value &= self.getStFromPool()
      self.patterns.value.setValue(copySt)
      if nmFrom and hx2 = z then self.patterns.value.valuePtr[nmFrom] = '='.
      add(self.patterns)
      condCopies += 1
      if condCopies > 100000                           ! (each level of a condition inside a condition doubles them)
        self.lastError.setValue('[VitRegex.compileRegex] Too many conditions inside conditions, at position ' & x & ' in: ' & pRegex)
        do refuse
      end
      if hx1 < 1 then break.
      hx2 += 1
    end
    if ~nmFrom then tokenType = 'G' ; tokenValue.setValue(')') ; xtLink = -1 ; do addTok.
    xtLink = 0
  end

! callsLater: hx1 = 1 when the pattern may hold a call of a group (a call in a comment counts too: it does no harm)
callsLater  routine
  loop z = 1 to len - 2
    case val(pRegex[z])
    of 40
      if pRegex[z+1] <> '?' then cycle.
      case val(pRegex[z+2])
      of 38 orof 82 orof 43 orof 48 to 57
        hx1 = 1
        break
      of 80                                                                              ! (?P>n), not (?P<n>..)
        if z + 3 <= len
          if pRegex[z+3] = '>' then hx1 = 1 ; break.
        end
      of 45                                                                              ! (?-1), not (?-i)
        if z + 3 <= len
          if val(pRegex[z+3]) >= 48 and val(pRegex[z+3]) <= 57 then hx1 = 1 ; break.
        end
      end
    of 92
      if pRegex[z+1] = 'g' then hx1 = 1 ; break.
    end
  end

! keepUnmatched: (..){0} in a pattern with calls. The group matches nothing here, but (?1) can call it: it becomes
! (?(DEFINE)(..)). Token y is its closing bracket
keepUnmatched  routine
  hx1 = 1
  z = y - 1
  loop while z >= 1
    get(self.patterns, z)
    case self.patterns.tokenType
    of 'Q'
      hx1 -= 1
    of 'G'
      hx1 += choose(self.patterns.value.valuePtr[1] = '(', -1, 1)
    end
    if ~hx1 then break.
    z -= 1
  end
  xtLink = 0
  xtAt   = z
  tokenType = 'G' ; tokenValue.setValue('(')  ; do addTok
  xtAt   = z + 1
  tokenType = 'Q' ; tokenValue.setValue('?F') ; do addTok
  xtAt   = z + 2
  xtLink = -1
  tokenType = 'G' ; tokenValue.setValue(')')  ; do addTok
  xtAt   = 0
  xtLink = 0
  tokenType = 'O' ; tokenValue.setValue('|')  ; do addTok
  tokenType = 'G' ; tokenValue.setValue(')')  ; do addTok
  fwdNames = true

! linkCalls: each call knows the first and the last token of its group; the captures inside each group and lookaround are
! found again, as the copy of a condition holds its groups a second time; no group is matched one repetition at a time
linkCalls  routine
  loop x = 1 to records(self.patterns)
    get(self.patterns, x)
    if self.patterns.groupID and ~groupTok.get(self.patterns.groupID) then groupTok.set(self.patterns.groupID, x).
    case self.patterns.tokenType
    of 'R'
      self.plainSearch = 2                       ! a call can depend on what has been captured before it (see the M arm)
    of 'Q'
      if self.patterns.value._dataEnd > 1 and self.patterns.value.valuePtr[1 : 2] = '?N' then self.plainSearch = 2.
    end
  end
  loop x = 1 to records(self.patterns)
    get(self.patterns, x)
    if self.patterns.tokenType = 'M'
      hx1 = 1
      hx2 = records(self.patterns)
      if self.patterns.setsAt
        hx1 = groupTok.get(self.patterns.setsAt)
        if ~hx1                                  ! (its token went with a {0}: not when the pattern has a call)
          self.lastError.setValue('[VitRegex.compileRegex] A call of a group that {{0} has removed, in: ' & pRegex)
          do refuse
        end
        get(self.patterns, hx1)
        hx2  = self.patterns.linkIndex - 1
        hx1 += 1
        get(self.patterns, x)
      end
      self.patterns.capFirst = hx1
      self.patterns.capLast  = hx2
      put(self.patterns)
    elsif self.patterns.linkIndex > x and (self.patterns.tokenType = 'Q' or self.patterns.tokenType = 'G')
      hx1 = 0
      hx2 = 0
      z   = self.patterns.linkIndex - 1          ! (a loop reads its end again each time, and the token read changes)
      loop y = x + 1 to z
        get(self.patterns, y)
        if self.patterns.groupID
          if ~hx1 or self.patterns.groupID < hx1 then hx1 = self.patterns.groupID.
          if self.patterns.groupID > hx2 then hx2 = self.patterns.groupID.
        end
      end
      get(self.patterns, x)
      self.patterns.capFirst = hx1
      self.patterns.capLast  = hx2
      self.patterns.oneWay   = 2
      put(self.patterns)
    end
  end

! readProperty: propMap = the characters of the property whose { or single letter stands at nmFrom, after \p or \P. nmPos = the last character of it
readProperty  routine
  nmPos = nmFrom
  z = nmFrom
  if nmPos <= len and pRegex[nmPos] = '{{'
    z += 1
    loop while nmPos <= len
      if pRegex[nmPos] = '}' or pRegex[nmPos] = ']' then break.
      nmPos += 1
    end
    if nmPos <= len and pRegex[nmPos] <> '}' then nmPos = len + 1.
  end
  if nmPos > len
    self.lastError.setValue('[VitRegex.compileRegex] \' & pRegex[nmFrom-1] & ' at position ' & nmFrom-2 & ' is not followed by {{name} or a letter in: ' & pRegex)
    do refuse
  end
  afterDigit = choose(pRegex[nmFrom-1] = 'P')                                            ! (afterDigit is free here: 1 = the characters that do not have it)
  refNum = nmPos - choose(z > nmFrom)                                                    ! the last character of the name
  if z <= refNum and z > nmFrom and pRegex[z] = '^'                                      ! \p{^L} is \P{L}
    afterDigit = 1 - afterDigit
    z += 1
  end
  y = 0
  if z <= refNum then y = vrPropertySet(self, pRegex[z : refNum], propMap).
  if ~y
    self.lastError.setValue('[VitRegex.compileRegex] Unknown property \' & pRegex[nmFrom-1 : nmPos] & ' at position ' & nmFrom-2 & ' in: ' & pRegex)
    do refuse
  end
  if afterDigit
    loop z = 1 to 8
      propLongs[z] = bxor(propLongs[z], -1)
    end
  end

! rewrite: y = the place of a \Q, \E or \c. The pattern with that one written in another way goes into newPattern (see rewritePattern)
rewrite  routine
  self.newPattern._dataEnd = 0
  if y > 1 then self.newPattern.setValue(pRegex[1 : y - 1]).
  do rewriteOne
  ! The next one is done at once, so that many of them do not start the compile as many times. What stands before it is
  ! copied; a # or a (?# ends that, because a comment may begin there
  loop while x < len
    case val(pRegex[x])
    of 35
      break
    of 40
      if x + 2 <= len
        if pRegex[x : x+2] = '(?#' then break.
      end
      self.newPattern.append('(')
      x += 1
    of 92
      case val(pRegex[x+1])
      of 69  orof 81 orof 99 ! \E \Q \c
        y = x
        do rewriteOne
        cycle
      of 120                 ! \x and its two digits go together: a \E between them is a mistake
        z = x + 3
        if z > len then z = len.
        self.newPattern.append(pRegex[x : z])
        x = z + 1
        cycle
      end
      self.newPattern.append(pRegex[x : x+1])
      x += 2
    else
      self.newPattern.append(pRegex[x])
      x += 1
    end
  end
  if x <= len then self.newPattern.append(pRegex[x : len]).
  if ~self.newPattern._dataEnd then self.newPattern.setValue('(?:)').
  self.again = true
  self.compilerRetCode = false
  return false

! rewriteOne: what the \Q..\E, \E or \cX at y stands for goes to newPattern. x = the place after it
rewriteOne  routine
  case val(pRegex[y+1])
  of 69                                                                                  ! \E without a \Q: nothing
    x = y + 2
  of 99                                                                                  ! \cX: the character X with the bit 64 turned over
    hx1 = 0
    if y + 2 <= len then hx1 = val(pRegex[y+2]).
    if hx1 >= 97 and hx1 <= 122 then hx1 -= 32.
    if hx1 < 32 or hx1 > 126 or hx1 = 92
      self.lastError.setValue('[VitRegex.compileRegex] \c at position ' & y & ' is not followed by a letter or one of @ [ ] ^ _ ? in: ' & pRegex)
      do refuse
    end
    hx1 = bxor(hx1, 64)
    self.newPattern.append('\x' & sub('0123456789ABCDEF', bshift(hx1, -4) + 1, 1) & sub('0123456789ABCDEF', band(hx1, 15) + 1, 1))
    x = y + 3
  of 81                                                                                  ! \Q..\E, or \Q up to the end
    x = y + 2
    loop while x <= len
      if pRegex[x] = '\' and x < len
        if pRegex[x+1] = 'E' then break.
      end
      hx1 = val(pRegex[x])
      case hx1
      of 48 to 57                                                                        ! a digit could go on with what stands before it, as \1
        self.newPattern.append('\x3' & pRegex[x])
      of 65 to 90 orof 97 to 122 orof 128 to 255
        self.newPattern.append(pRegex[x])
      else
        self.newPattern.append('\' & pRegex[x])
      end
      x += 1
    end
    x += 2                                                                               ! past the \E
  end
  if x <= len and self.newPattern._dataEnd
    if val(pRegex[x]) >= 48 and val(pRegex[x]) <= 57                                     ! \1\E0 is \1 and then a 0, not \10
      case val(self.newPattern.valuePtr[self.newPattern._dataEnd])
      of 48 to 57 orof 44 orof 123                                                       ! (nor does a count begin or go on after a \E)
        self.newPattern.append('\x3' & pRegex[x])
        x += 1
      end
    end
  end

! sufPos: the first character after x that is not in a comment (?#...) and, in extended mode, not a blank or in a # comment
findSuffix  routine
  sufPos = x + 1
  loop while sufPos <= len
    if sufPos + 2 <= len and pRegex[sufPos : sufPos+2] = '(?#'
      ! past the closing ) - when there is none the main loop refuses the comment
      sufPos = self.stTmp.findByte(41, sufPos+3,,pRegex) ! ')'
      if sufPos = 0 then sufPos = len.
      sufPos += 1
      cycle
    end
    if ~self.extendedMode then break.
    case val(pRegex[sufPos])
    of 9 to 13 orof 32
      sufPos += 1
    of 35
      ! '#': the comment ends with its line
      loop while sufPos <= len
        if pRegex[sufPos] = '<13>' or pRegex[sufPos] = '<10>' then break.
        sufPos += 1
      end
    else
      break
    end
  end

isLookaroundEnd  routine ! lookEnd: is token y the ) that closes a lookahead or lookbehind? (marked -1 until linkPatterns)
  get(self.patterns, y)
  lookEnd = choose(self.patterns.tokenType = 'G' and self.patterns.linkIndex = -1)

! linkName: enters group thisGroupId, named thisGroupName, in nameLink, and sets sameName when an earlier group has the name
! The named groups are in 256 lists, chosen by the characters of the name, so groups of one name are in one list:
!   places 1 to 256 hold the last group of each list
!   places 255 + 2 * n and 256 + 2 * n hold, for group n, the group before it in its list and the position of its (
linkName  routine
  hx2 = 0
  loop nmPos = 1 to thisGroupName._dataEnd
    hx2 = band(hx2 * 31 + val(thisGroupName.valuePtr[nmPos]), 255)
  end
  hx1 = nameLink.get(hx2 + 1)
  nameLink.set(hx2 + 1, thisGroupId)
  nameLink.set(255 + 2 * thisGroupId, hx1)
  nameLink.set(256 + 2 * thisGroupId, x - thisGroupName._dataEnd - nameBack) ! x is at the > that ends the name
  loop while hx1 and ~sameName
    if self.groupNames.getLine(hx1) = thisGroupName.getValue() then sameName = true.
    hx1 = nameLink.get(255 + 2 * hx1)
  end

!===============================================================================
! VitRegex.rewritePattern - a pattern with \Q..\E, a \E by itself or \cX
!===============================================================================
! compileRegex stops at the first of these that it really reads as such (not in a comment, nor after another \ ) and
! leaves in newPattern the same pattern with that one written in another way: the characters between \Q and \E each
! with a \ before it, \cX as \xHH, and a \E without a \Q left out. That pattern is compiled then, and so on.
!===============================================================================
vitRegex.rewritePattern Procedure(*string pRegex) !, bool
!===============================================================================
st         StringTheory
ok         bool,auto
  code
  st.setValue(pRegex)
  self.rewriting = true
  loop
    self.again = false
    ok = self.compileRegex(st)
    if ~self.again then break.
    st.setValue(self.newPattern)
  end
  self.rewriting = false
  ! a message speaks of the pattern as it was rewritten: the one that was given is shown as well
  if self.lastError._dataEnd and st.getValue() <> pRegex then self.lastError.append(' - which was written as: ' & pRegex).
  if ok then self.compiledPattern.setValue(pRegex). ! (the pattern as it was given)
  return ok

!===============================================================================
! VitRegex.simplifyGroups - Brackets that do nothing are taken out
!===============================================================================
! Post-compilation optimisation, run before linkPatterns: one pass over the tokens.
! First, a group of which every alternative is ONE token that takes one character, as (?:a|b|\d) or (a|b): it takes one
! character of a set, so its alternatives become one class, [ab\d]. Which alternative takes the character makes no
! difference. (Not with \R, which may take two characters, and not in a lookaround.)
!
! Apart from that it looks only at a group that captures nothing and has no | at its own level, or is the whole pattern
! (the brackets of a capturing group and of a lookaround are never touched):
!
! 1. No quantifier on the group, not atomic:   ab(?:cd)+e keeps its brackets, ab(?:cd)e becomes abcde
!    The brackets only say that the tokens inside belong together. With no | inside, no quantifier
!    behind and no capture, nothing asks that.
! 2. The group holds ONE token that takes one character (a literal of one character, . \d \w \s \h \v
!    \D \W \S, a class, \R) with no quantifier of its own:   (?:\w)+ becomes \w+
!    Such a token can match in one way only, so repeating the group is repeating the token - greedy,
!    lazy or possessive - and making the group atomic changes nothing.
! 3. An atomic group, or a possessive {1}, round ONE such token with a greedy quantifier:
!    (?>\d+) becomes \d++ , which is what possessive means.
!
! A group with a quantifier keeps its brackets when it stands round a backreference (\9? never matches
! when there is no group 9, but (?:\9)? does), round a position such as ^ or \b (a position takes no
! quantifier), round a literal of several characters, or round a token that has a quantifier already,
! as (?:a+)+ . An empty group is left as it is.
!
! Where brackets went, plain literals that now stand side by side become one literal: a(?:b)c becomes
! abc. Only the letter case mode has to agree: no other mode matters to a literal.
!
! What is left is the list of tokens of the simpler pattern, and all that follows works on that.
! A token uses no recursion depth and no flow steps where a group does.
!===============================================================================
vitRegex.simplifyGroups Procedure()
!===============================================================================
openPos   vitDynaLong                                                              ! the opening token of each group we are in (minus: a | stands at its level)
nOpen     long(0)
x         long(0)
y         long,auto
o         long,auto
qMin      long,auto
qMax      long,auto
qLazy     bool,auto
qAtomic   bool,auto
gAtomic   bool,auto                                                                ! the group itself is atomic: (?>...)
how       long,auto                                                                ! 1 = the brackets go, 2 = and the token takes the group's quantifier, 3 = and the token becomes possessive
seam      long(0)                                                                  ! the token that follows the place where the last brackets went
joined    bool,auto
chars     string(32),auto                                                          ! the characters that a group such as (?:a|b) takes, a bit for each
st        &StringTheory
  code
  loop
    x += 1
    if x > records(self.patterns) then break.
    get(self.patterns, x)
    case self.patterns.tokenType
    of 'O'
      if nOpen then openPos.set(nOpen, -abs(openPos.get(nOpen))).
    of 'Q'
      nOpen += 1
      openPos.set(nOpen, x)
    of 'L'
      if x = seam                                                                  ! the first token after brackets that went
        y = x
        do joinLiteral
        if joined then x -= 1.
        seam = 0                                                                   ! (only that one token)
      end
    of 'G'
      if self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '('
        nOpen += 1
        openPos.set(nOpen, x)
        cycle
      end
      if nOpen < 1 then cycle.
      o = openPos.get(nOpen)
      nOpen -= 1
      if x = o + 1 then cycle.                                                     ! nothing inside
      if o < 0                                                                     ! a | at its level: only when it is one set of characters, as (?:a|b)
        o = -o
        do oneSet
        if ~joined
          get(self.patterns, x)                                                    ! or when it is the whole pattern, as in (?:ab|cd): the list needs no brackets
          if o <> 1 or x <> records(self.patterns) or self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 or self.patterns.isAtomic then cycle.
        end
      end
      qMin    = self.patterns.quantMin
      qMax    = self.patterns.quantMax
      qLazy   = self.patterns.isLazy
      qAtomic = self.patterns.isAtomic
      get(self.patterns, o)
      if self.patterns.tokenType <> 'G' or self.patterns.groupID then cycle.       ! a lookaround, or a group that captures
      gAtomic = self.patterns.isAtomic
      how = 0
      if qMin = 1 and qMax = 1 and ~qAtomic and ~gAtomic
        how = 1
      elsif x = o + 2
        get(self.patterns, o + 1)
        case self.patterns.tokenType
        of 'L'
          if self.patterns.value._dataEnd = 1 then how = 2.
        of 'A' orof 'D' orof 'W' orof 'S' orof 'H' orof 'I' orof 'X' orof 'Y' orof 'Z' orof 'C' orof 'U'
          how = 2
        end
        if how and (self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1)
          ! The token has a quantifier: only (?>X+) and (?:X+){1}+ are taken, and not a lazy X
          how = 0
          if qMin = 1 and qMax = 1 and ~self.patterns.isLazy then how = 3.
        end
        case how
        of 2
          self.patterns.quantMin = qMin
          self.patterns.quantMax = qMax
          self.patterns.isLazy   = choose(qLazy and (qMin <> 1 or qMax <> 1))
          self.patterns.isAtomic = choose(qAtomic and (qMin <> 1 or qMax <> 1))
          put(self.patterns)
        of 3
          self.patterns.isAtomic = true
          put(self.patterns)
        end
      end
      if ~how then cycle.
      get(self.patterns, x)                                                        ! the closing bracket goes, then the opening one
      self.patterns.value &= self.returnStToPool(self.patterns.value)
      delete(self.patterns)
      get(self.patterns, o)
      self.patterns.value &= self.returnStToPool(self.patterns.value)
      delete(self.patterns)
      x -= 2                                                                       ! the last token that was inside; the first is now at o
      y = o
      do joinLiteral
      if joined then x -= 1.
      seam = x + 1
    end
  end

! oneSet: when every alternative of the group from o to x is ONE token that takes one character, with no quantifier, as in (?:a|b|\d),
! the group takes one character of a set: the alternatives become one class. joined tells whether that was so; x is then the closing bracket's new place
oneSet  routine
  joined = false
  if band(x - o, 1) then exit.                                                     ! token | token ) : never an odd number
  get(self.patterns, o)
  if self.patterns.tokenType <> 'G' then exit.                                     ! a lookaround
  clear(chars, -1)
  loop y = o + 1 to x - 1
    get(self.patterns, y)
    if ~band(y - o, 1)
      if self.patterns.tokenType <> 'O' then exit.
      cycle
    end
    if self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 or self.patterns.isLazy or self.patterns.isAtomic then exit.
    case self.patterns.tokenType
    of 'L'
      if self.patterns.value._dataEnd <> 1 then exit.
    of 'A' orof 'D' orof 'W' orof 'S' orof 'H' orof 'I' orof 'X' orof 'Y' orof 'Z' orof 'C'
    else
      exit                                                                         ! (\R too: it may take two)
    end
    if ~self.mergeTokenFirstChars(chars) then exit.
  end
  st &= self.getStFromPool()                                                       ! what debugInfo shows: the alternatives as they were
  st._dataEnd = 0
  loop y = o + 1 to x - 1
    get(self.patterns, y)
    st.append(self.patterns.value.valuePtr[1 : self.patterns.value._dataEnd])
  end
  loop y = x - 1 to o + 2 by -1
    get(self.patterns, y)
    self.patterns.value &= self.returnStToPool(self.patterns.value)
    delete(self.patterns)
  end
  get(self.patterns, o + 1)
  self.patterns.tokenType = 'C'
  self.patterns.bitmap    = chars
  self.patterns.value.setValue(st)
  put(self.patterns)
  st &= self.returnStToPool(st)
  x = o + 2
  get(self.patterns, x)
  seam   = 0
  joined = true

! joinLiteral: token y is added to the token before it when both are literals with no quantifier and the same letter case mode
joinLiteral  routine
  joined = false
  if y < 2 then exit.
  get(self.patterns, y)
  if self.patterns.tokenType <> 'L' or self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 or self.patterns.isLazy or self.patterns.isAtomic then exit.
  st &= self.patterns.value
  how = self.patterns.noCase ! (how is free here)
  get(self.patterns, y - 1)
  if self.patterns.tokenType <> 'L' or self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 or self.patterns.isLazy or self.patterns.isAtomic then exit.
  if self.patterns.noCase <> how then exit.
  self.patterns.value.append(st.valuePtr[1 : st._dataEnd])
  get(self.patterns, y)
  self.patterns.value &= self.returnStToPool(self.patterns.value)
  delete(self.patterns)
  joined = true

!===============================================================================
! VitRegex.linkPatterns - Link Brackets and Alternations
!===============================================================================
! Post-compilation optimisation.
! Scans the pattern queue and links:
! 1. Opening brackets '(' or 'Q' to their matching closing bracket ')'
! 2. Closing brackets ')' back to their opening bracket (for debugging)
! 3. Alternation operators '|' to the end of their level
! 4. Chain Alternations: Links '(' and '|' to the *next* '|' (nextAltIndex)
!
! This speeds up TryMatch.
!===============================================================================
vitRegex.linkPatterns Procedure()
!===============================================================================
bracketPos vitDynaLong
maxPos     long(0)
x          long,auto
y          long,auto
lvl        long,auto
openTok    long,auto
  code
  !-----------------------------------------------------------------------------
  ! PASS 1: Link Brackets ( and )
  !-----------------------------------------------------------------------------
  loop x = 1 to records(self.patterns)
    get(self.patterns, x)

    ! Determine if this is an opening structure (Group or Assertion)
    if self.patterns.tokenType = 'Q' or                                            |
       (self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '(')
    ! Push Opening Bracket
      maxPos += 1
      bracketPos.set(maxPos,x)                                                     ! Push (add to end of array)

    elsif self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = ')'
      if maxPos > 0
        y = bracketPos.get(maxPos)
        maxPos -= 1                                                                ! Pop Closing Bracket

        ! Link Opening to Closing
        get(self.patterns, y)
        self.patterns.linkIndex = x
        put(self.patterns)
        lvl = 0                                                                    ! (lvl is free in this pass)
        if self.patterns.tokenType = 'G' then lvl = self.patterns.groupID.

        ! Link Closing to Opening (useful for debugging)
        get(self.patterns, x)
        self.patterns.linkIndex = y
        self.patterns.closeGroupID = lvl                                           ! the closing bracket knows the number of its group
        put(self.patterns)
      else
      end

    elsif self.patterns.tokenType = 'R'
      self.patterns.closeGroupID = self.patterns.value.getValue()                  ! a backreference knows the number of its group (see backrefIndex)
      put(self.patterns)
    end
  end

  !-----------------------------------------------------------------------------
  ! PASS 2: Link Alternations | (Jump to End)
  !-----------------------------------------------------------------------------
  ! For each '|', set linkIndex to the end of its alternation level -> Where to jump if Left match succeeds:
  ! the ) of the group it stands in, or the number of tokens + 1 at the top level.
  ! We go from the last token to the first with the ) of every group we are in on the stack: the innermost
  ! one is on top. So the pattern is read once, however many alternatives it has.
  !-----------------------------------------------------------------------------
  maxPos = 0
  loop x = records(self.patterns) to 1 by -1
    get(self.patterns, x)

    if self.patterns.tokenType = 'O'                                               ! '|'
      self.patterns.linkIndex = choose(maxPos = 0, records(self.patterns) + 1, bracketPos.get(maxPos))
      put(self.patterns)
    elsif self.patterns.tokenType = 'Q'
      maxPos -= 1
    elsif self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1
      case val(self.patterns.value.valuePtr[1])
      of 41                                                                        ! ')'
        maxPos += 1
        bracketPos.set(maxPos, x)
      of 40 ; maxPos -= 1                                                          ! '('
      end
    end
  end

  !-----------------------------------------------------------------------------
  ! PASS 3: Chain Alternations (nextAltIndex)
  !-----------------------------------------------------------------------------
  ! For '(' and '|' AND 'Q', find the NEXT '|' at the same level.
  ! This allows TryMatch to jump directly to the next alternative on failure
  ! without scanning.
  !-----------------------------------------------------------------------------
  loop x = 1 to records(self.patterns)
    get(self.patterns, x)

    ! Only interested in Group Starts (G='(', Q) or Alternation Operators (O)
    if self.patterns.tokenType = 'Q' or self.patterns.tokenType = 'O' or           |
       (self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '(')
       ! Scan forward for the next '|' at this level
       y = x + 1
       lvl = 0

       loop while y <= records(self.patterns)
         get(self.patterns, y)

         ! Check nesting
         if (self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '(') OR |
            self.patterns.tokenType = 'Q'
            ! Use linkIndex to skip nested groups entirely (Faster)
            if self.patterns.linkIndex > y
               y = self.patterns.linkIndex
            else
               lvl += 1
            end
         elsif self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = ')'
            if lvl = 0
               break                                                               ! End of group, no '|' found
            else
               lvl -= 1
            end
         elsif self.patterns.tokenType = 'O'
            if lvl = 0
               ! Found next alternation at same level!
               ! Restore x record
               get(self.patterns, x)
               self.patterns.nextAltIndex = y
               put(self.patterns)
               break
            end
         end

         y += 1
       end
       ! Restore x record loop continues
       get(self.patterns, x)
    end
  end

  !-----------------------------------------------------------------------------
  ! PASS 4: the capturing groups inside each group and lookaround
  !-----------------------------------------------------------------------------
  ! tryMatch saves the captures of the groups inside a lookaround or a repeated group, from the first
  ! token inside that has a group number to the last one that has. They are kept on the opening token,
  ! so tryMatch does not have to read the tokens inside to find them. The groups have their final
  ! numbers here, and the tokens their final places.
  !-----------------------------------------------------------------------------
  y   = 0                                                                          ! the group number of the nearest token after x that has one,
  lvl = 0                                                                          ! and where that token is
  loop x = records(self.patterns) to 1 by -1
    get(self.patterns, x)
    if (self.patterns.tokenType = 'Q' or self.patterns.tokenType = 'G') and self.patterns.linkIndex > x and lvl and lvl < self.patterns.linkIndex
      self.patterns.capFirst = y
      put(self.patterns)
    end
    if self.patterns.groupID then y = self.patterns.groupID ; lvl = x.
  end
  y   = 0                                                                          ! the same for the nearest token before x
  lvl = 0
  loop x = 1 to records(self.patterns)
    get(self.patterns, x)
    maxPos  = self.patterns.groupID                                                ! (maxPos is free after pass 1)
    openTok = self.patterns.linkIndex
    if self.patterns.tokenType = 'G' and openTok and openTok < x and lvl > openTok
      get(self.patterns, openTok)                                                  ! a closing bracket: the token that opens it
      self.patterns.capLast = y
      put(self.patterns)
    end
    if maxPos then y = maxPos ; lvl = x.
  end

  !-----------------------------------------------------------------------------
  ! PASS 5: the first token of each alternative knows the | that ends it
  !-----------------------------------------------------------------------------
  ! When a token fails, tryMatch goes on to the next alternative only from the FIRST token of an
  ! alternative (see getBranchAlt). altNext holds for every token what getBranchAlt answers for it:
  ! the next | of its level when the token is the first of the pattern or stands straight after an
  ! opening bracket, a lookaround opener or a | , and 0 for every other token (0 is what a new token
  ! holds). tryMatch reads it with the token and so need not ask.
  !-----------------------------------------------------------------------------
  y = self.getNextAlt(1, records(self.patterns))                                   ! for the first token: the first | outside every group
  loop x = 1 to records(self.patterns)
    get(self.patterns, x)
    if y
      self.patterns.altNext = y
      put(self.patterns)
    end
    y = 0                                                                          ! for the token after this one
    if self.patterns.tokenType = 'Q' or self.patterns.tokenType = 'O' or           |
       (self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '(')
      y = self.patterns.nextAltIndex
    end
  end

!===============================================================================
! VitRegex.getNextAlt - Find Next Alternation at Same Level
!===============================================================================
! Finds the next | (alternation) token at the same nesting level.
! Used to skip to the next alternative when one branch fails.
!
! OPTIMISATION:
! 1. Checks if the PREVIOUS token has a calculated nextAltIndex.
! 2. Else scans forward skipping nested groups using linkIndex.
!
! Returns: Position of next | at same level, or 0 if none found
!===============================================================================
vitRegex.getNextAlt Procedure(long pStart, long pEnd)
!===============================================================================
x   long,auto
  code
  !-----------------------------------------------------------------------------
  ! OPTIMISATION: Use Pre-calculated Jump
  !-----------------------------------------------------------------------------
  ! TryMatch is typically called where pStart is the first token of a branch.
  ! Therefore, pStart-1 should be the Opening Bracket '(' or the previous '|' or 'Q'.
  ! We calculated nextAltIndex for these tokens in LinkPatterns (Pass 3).
  !-----------------------------------------------------------------------------
  if pStart > 1
    get(self.patterns, pStart - 1)
    if ~errorcode() and self.patterns.nextAltIndex > 0
       ! Ensure the jump is within our current scope
       if self.patterns.nextAltIndex <= pEnd
          return self.patterns.nextAltIndex
       end
    end
  end

  !-----------------------------------------------------------------------------
  ! FALLBACK: Linear Scan
  !-----------------------------------------------------------------------------
  ! If we are in the middle of a branch or optimisation wasn't possible
  !-----------------------------------------------------------------------------
  x = pStart

  loop while x <= pEnd
    get(self.patterns, x)

    if self.patterns.tokenType = 'O'
      return x
    elsif (self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '(') |
       or self.patterns.tokenType = 'Q'
      ! Skip entire group/assertion if we're not already inside it
      if self.patterns.linkIndex > x and self.patterns.linkIndex <= pEnd
        x = self.patterns.linkIndex
      end
    elsif self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = ')'
      return 0                          ! we hit unmatched closing bracket ? left current group scope
    end

    x += 1
  end
  return 0                              ! No alternation found

!===============================================================================
! VitRegex.getBranchAlt - The next alternative, for the matcher
!===============================================================================
! What tryMatch asks when the token at pStart has failed (or what follows it has).
!
! Only the FIRST token of an alternative may go on to the next alternative, because
! the next alternative has to be tried at the text position where this one began.
! A token further along is at a later text position: when it fails it answers "no",
! the failure travels back to the first token of its alternative, and that token
! tries the next alternative from the right place.
!   end\s+if|if on 'endif': when \s+ fails, 'if' must be tried at 1, not at 4.
! The first token of an alternative is the one after a | or after an opening bracket
! (or the first token of the pattern).
!
! Returns: Position of the next | of this level, or 0 if there is none or if the
!          token at pStart is not the first of its alternative
!===============================================================================
vitRegex.getBranchAlt Procedure(long pStart, long pEnd)
!===============================================================================
  code
  if pStart > 1
    get(self.patterns, pStart - 1)
    if errorcode() then return 0.
    if self.patterns.tokenType <> 'O' and self.patterns.tokenType <> 'Q' and |
       ~(self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '(')
      return 0
    end
    ! linkPatterns worked out the next | of this level for that token, so when it has none there is none to look for
    if self.patterns.nextAltIndex = 0 then return 0.
    if self.patterns.nextAltIndex <= pEnd then return self.patterns.nextAltIndex.
  elsif ~self.hasTopAlternation
    return 0                                                                 ! the first token of the pattern, and no | outside the groups
  end
  return self.getNextAlt(pStart, pEnd)

!===============================================================================
! VitRegex.analyseRequiredToken - Scan for Required Token Optimisation
!===============================================================================
! Scans the pattern for a literal that MUST exist for the pattern to match.
! If found, Match() will scan for this token before attempting recursive match.
! This prevents "Catastrophic Backtracking" on non-matching strings.
! Note that required tokens are stored in the lines queue of self.requiredToken.
!
! LIMITATIONS:
!   - Cannot use literals inside Alternations (unless in all branches - complex and not done yet)
!   - Cannot use literals inside Negative assertions
!   - Cannot use literals inside Optional groups
!===============================================================================
vitRegex.analyseRequiredToken Procedure()
x                long,auto
z                long,auto
skipTo           long(0)
linkIdx          long,auto
tokenCount       long(0)
prefixCharCount  long,auto
currentNoCase    bool(false) ! Track case sensitivity for the accumulation
  code
  self.requiredToken.free(true)

  ! With an alternation at the top level no text is required by every alternative. (This is checked first:
  ! the walk below stops after 10 tokens, and may never reach the |.)
  if self.scanForAlternation(1) then return.

  ! Skip tokens that are part of the literal prefix
  ! We must advance prefixCharCount until it accounts for all literalPrefix._dataEnd
  ! characters, cycling past each token that contributes to the prefix.
  ! For group tokens we sum the literals inside them to count their contribution.
  ! For literal tokens we count directly.
  ! We stop (break) as soon as prefixCharCount >= literalPrefix._dataEnd.

  prefixCharCount = 0
  if self.literalPrefix._dataEnd > 0
    loop x = self.prefixAt to records(self.patterns)
      get(self.patterns, x)
      case val(self.patterns.tokenType)

      of 76                                       ! 'L' - literal
        if self.patterns.quantMin = 0 then break.
        prefixCharCount += self.patterns.quantMin * self.patterns.value._DataEnd
        if prefixCharCount < self.literalPrefix._dataEnd
          skipTo = x
          cycle                                   ! need more chars - keep going
        end
        skipTo = x                                ! this token completes the prefix
        break

      of 71                                       ! 'G' - group opening bracket
        if self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '('
          if self.patterns.linkIndex > x
            linkIdx = self.patterns.linkIndex     ! save BEFORE inner loop changes self.patterns
            ! Sum mandatory literals inside the group to count its prefix contribution
            loop z = x + 1 to linkIdx - 1
              get(self.patterns, z)
              if self.patterns.tokenType = 'L' and self.patterns.quantMin >= 1
                prefixCharCount += self.patterns.quantMin * self.patterns.value._DataEnd
              end
            end
            skipTo = linkIdx                      ! skip up to and including closing )
            if prefixCharCount >= self.literalPrefix._dataEnd then break.
            x = linkIdx                           ! advance outer loop past the closing )
            cycle                                 ! x becomes linkIdx+1 after cycle
          end
        end
        break                                     ! closing ) or unrecognised - stop

      else
        break                                     ! any other token type - stop
      end
    end
  end

  loop x = skipTo + 1 to records(self.patterns)
    ! Stop if we have collected the maximum allowed tokens - we stop currently at 10 tokens (adequate for all practical patterns)
    if tokenCount >= maximum(self.requiredTokenNoCase,1) then break.

    ! Skip contents of optional/negative blocks
    if x <= skipTo then cycle.                    ! do not remove!!! Note: skipTo is updated inside the loop and the check
                                                  !                  suppresses tokens that fall inside blocks that were skipped.

    get(self.patterns, x)

    ! Alternation (|) kills global requirement analysis
    if self.patterns.tokenType = 'O'
      self.requiredToken.free(true)               ! true clears lines queue
      return
    end

    ! Assertions (Q)
    case val(self.patterns.tokenType)
    of 81                                         ! 'Q'
      ! An assertion consumes nothing: what it looks at may overlap the text matched before or after it,
      ! so its contents cannot be required "in order". Skip the contents of every assertion.
      if self.patterns.linkIndex > x then skipTo = self.patterns.linkIndex.
      cycle

    of 71                                         ! 'G'     ! Groups (G)
      ! Opening bracket
      if self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '('
        linkIdx = self.patterns.linkIndex
        ! *** Save nextAltIndex NOW before self.patterns is moved to closing bracket.
        ! nextAltIndex on the opening ( was pre-calculated by linkPatterns Pass 3 so
        ! it is the position of the first | directly inside this group (at the group's
        ! own top level), or 0 if no such | exists. This gives us an O(1) pre-screen
        ! that replaces the O(n) scanForAlternation call below.
        z = self.patterns.nextAltIndex
        if linkIdx > x
          get(self.patterns, linkIdx)             ! Get closing bracket

          ! Check min occurrences
          if self.patterns.quantMin = 0
            ! Optional group - skip it. The literals before it and after it are not next to each other.
            do flushRun
            skipTo = linkIdx
            cycle
          end

          ! Mandatory group containing alternation: we cannot extract required
          ! literals from inside it (different branches have different literals).
          ! Flush any current accumulation and skip the entire group so the
          ! analysis can continue looking for literals AFTER the group.
          ! Use pre-calculated nextAltIndex (saved in z) instead of scanForAlternation.
          if z > 0                                ! alternation exists inside group (O(1) check)
            do flushRun
            skipTo = linkIdx
            cycle
          end
          ! Group is mandatory and non-alternating, process contents
          ! Restore current record (Opening bracket)
          get(self.patterns, x)
        end
      end
    end

    ! Accumulate consecutive literals. A run is only text that must appear as one piece: it ends at
    ! anything that is not a literal, at an optional literal (x? x*) and after a literal that may
    ! repeat (x+ x{2,5}), because more of it may stand between this literal and the next.
    if self.patterns.tokenType = 'L' and self.patterns.quantMin >= 1

      ! if case sensitivity changes mid-accumulation, flush first!
      if self.requiredToken._dataEnd > 0 and self.patterns.noCase <> currentNoCase then do flushRun.

      currentNoCase = self.patterns.noCase

      ! Append quantMin times to handle quantified literals
      loop self.patterns.quantMin times
        self.requiredToken.append(self.patterns.value)
      end

      if self.patterns.quantMax <> self.patterns.quantMin then do flushRun.
    else
      ! Non-literal token, or an optional literal - flush accumulated literals if any
      do flushRun
    end
  end

  ! Flush any remaining accumulated literals at the end
  do flushRun

flushRun  routine                                       ! the run of literals collected so far becomes one required token
  if self.requiredToken._dataEnd > 0
    if tokenCount < maximum(self.requiredTokenNoCase,1) ! (once the table is full a further run is simply not used)
      self.requiredToken.addLine(st:end, self.requiredToken.getValuePtr())
      tokenCount += 1
      self.requiredTokenNoCase[tokenCount] = currentNoCase
    end
    self.requiredToken._dataEnd = 0                     ! Clear for next accumulation
  end

!===============================================================================
! VitRegex.analyseLiteralPrefix - Extract Literal Prefix for Optimisation
!===============================================================================
! Analyses the compiled pattern to extract a required literal prefix.
! If found, the Match method can use string search to jump to candidates instead
! of trying to match at every position. This can save a lot of time/effort.
!
! HANDLES:
!   - Simple literals: abc -> "abc"
!   - Quantified literals: a{3}bc -> "aaabc", a{2,5}bc -> "aa"
!   - Grouped literals: (ab)+c -> "ab", (ab){3}c -> "abababc"
!   - Mixed: (ab)+cd -> "ab"
!
! LIMITATIONS:
!   - Cannot optimise if first token is optional (a*bc won't use "bc")
!   - Cannot optimise character classes yet ([abc]def)
!   - Cannot optimise alternations ((cat|dog)fish)
!   - Anchored patterns (^abc) don't use prefix search
!
! \b, \B, ^ in multiline mode, \K and lookarounds before the literals take no
! character, so the text that follows them still stands where the match starts:
! \bERROR\b -> "ERROR", (?m)^Subject: -> "Subject: ". prefixAt is the token the
! prefix starts with.
!===============================================================================
vitRegex.analyseLiteralPrefix Procedure() ! see if we can optimise by searching first for a prefix
!===============================================================================
x           long,auto
z           long,auto
closingPos  long,auto
startPos    long,auto
groupReps   long,auto
tmpPrefix   &StringTheory                 ! probably safer than using self.stTmp
  code

  self.literalPrefix._dataEnd = 0                                                    ! self.literalPrefix.free()
  self.prefixAt = 1
  if records(self.patterns) = 0 then return.

  get(self.patterns, 1)
  ! Check for anchor at start
  if (self.patterns.tokenType = 'N' and ~self.patterns.tokenMultiLine) or            | ^
     self.patterns.tokenType = 'P'                                     or            | \A
     self.patterns.tokenType = 'F'                                                   ! \G
    return                                                                           ! Anchored patterns can't use prefix search optimisation
  end

  loop                                                                               ! past the tokens that take no character
    if self.patterns.tokenType = 'Q'                                                 ! a lookaround: past its contents
      if self.patterns.linkIndex <= self.prefixAt then break.
      self.prefixAt = self.patterns.linkIndex
    elsif self.patterns.tokenType = 'N'                                              ! ^ in multiline mode
      if ~self.patterns.tokenMultiLine then break.
    elsif self.patterns.tokenType <> 'B' and self.patterns.tokenType <> 'V' and self.patterns.tokenType <> 'K'
      break
    end
    self.prefixAt += 1
    get(self.patterns, self.prefixAt)
    if errorcode() then return.
  end

  self.literalPrefixNoCase = self.patterns.noCase

  !-----------------------------------------------------------------------------
  ! PHASE 1: Process First Token (Group or Literal)
  !-----------------------------------------------------------------------------
  case val(self.patterns.tokenType)
  of 71                                                                              ! 'G'
    if self.patterns.value._DataEnd <> 1 or self.patterns.value.valuePtr[1] <> '('
      return
    end

    !---------------------------------------------------------------------------
    ! First token is a GROUP: (pattern)quantifier
    !---------------------------------------------------------------------------
    closingPos = self.patterns.linkIndex

    if closingPos = 0 or closingPos > records(self.patterns)
      return                                                                         ! Invalid group structure
    end

    ! check in case there is alternations which cannot be optimised
    get(self.patterns, closingPos+1)
    if ~errorcode() and self.patterns.tokenType = 'O' then return.                   ! alternation

    ! Get quantifiers from closing bracket
    get(self.patterns, closingPos)
    if self.patterns.isLazy and self.patterns.quantMax <> self.patterns.quantMin
      return                                                                         ! Don't use prefix optimisation for lazy-quantified groups
    end
    if self.patterns.quantMin < 1
      return                                                                         ! Group is optional - can't use as prefix
    end

    groupReps = self.patterns.quantMin

    ! Extract literals from inside group (tokens between brackets)
    tmpPrefix &= self.getStFromPool()

    loop x = self.prefixAt + 1 to closingPos - 1
      get(self.patterns, x)

      ! Group must contain only simple non-quantified literals
      if self.patterns.tokenType <> 'L'                             or               | ! Group contains non-literal (alternation, nested group, etc.)
         self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 or               | ! Group contains quantified literal - too complex
         self.patterns.noCase <> self.literalPrefixNoCase                            ! Case mode changes inside group
        tmpPrefix &= self.returnStToPool(tmpPrefix)
        return
      end

      tmpPrefix.append(self.patterns.value)
    end

    ! Repeat group content groupReps times
    ! Example: (ab){3} -> append "ab" 3 times = "ababab"
    loop groupReps times
      self.literalPrefix.append(tmpPrefix)
    end

    tmpPrefix &= self.returnStToPool(tmpPrefix)

    ! Check if we can continue past this group
    get(self.patterns, closingPos)
    if self.patterns.quantMax <> self.patterns.quantMin
      ! Can't include tokens after group in prefix, but must check for alternations
      if self.scanForAlternation(closingPos + 1)
        self.literalPrefix._dataEnd = 0
      elsif self.literalPrefixNoCase
        vrLowerSt(self.literalPrefix)
      end
      return
    end
    startPos = closingPos + 1

  of 76                                                                              ! 'L'
    !---------------------------------------------------------------------------
    ! First token is a LITERAL: literal quantifier
    !---------------------------------------------------------------------------
    if self.patterns.quantMin < 1
      return                                                                         ! First literal is optional - can't use as prefix
    end

    if self.patterns.isLazy and self.patterns.quantMax <> self.patterns.quantMin
      return                                                                         ! Don't use prefix optimisation for lazy quantifiers
    end

    ! Add literal repeated quantMin times
    ! Example: a{3} -> add "aaa"
    loop self.patterns.quantMin times
      self.literalPrefix.append(self.patterns.value)
    end

    if self.patterns.quantMax <> self.patterns.quantMin
      if self.scanForAlternation(self.prefixAt + 1)
        self.literalPrefix._dataEnd = 0
      elsif self.literalPrefixNoCase
        vrLowerSt(self.literalPrefix)
      end
      return
    end

    startPos = self.prefixAt + 1

  else
    ! First token is not a literal or simple group
    return                                                                           ! Can't optimise (character class, assertion, etc.)
  end

  !-----------------------------------------------------------------------------
  ! PHASE 2: Continue with Subsequent Literals
  !-----------------------------------------------------------------------------
  ! Add any additional consecutive required literals after the first token.
  ! Handles both bare literals AND mandatory non-alternating groups containing
  ! only simple literals - e.g. (A) (B) can now yield prefix "A B" not just "A ".
  !-----------------------------------------------------------------------------
  loop x = startPos to records(self.patterns)
    get(self.patterns, x)

    if self.patterns.tokenType = 'O'                                                 ! alternation found
      self.literalPrefix._dataEnd = 0                                                ! Clear and exit immediately
      return
    end

    !---------------------------------------------------------------------------
    ! LITERAL TOKEN
    !---------------------------------------------------------------------------
    if self.patterns.tokenType = 'L'
      if self.patterns.quantMin < 1 then break.                                      ! optional - stop
      if self.patterns.noCase <> self.literalPrefixNoCase then break.                ! case mode change - stop

      ! Add this literal repeated quantMin times
      loop self.patterns.quantMin times
        self.literalPrefix.append(self.patterns.value)
      end

      ! If variable quantification, stop here (prefix is still valid up to this point)
      if self.patterns.quantMax <> self.patterns.quantMin then break.

      cycle                                                                          ! continue to next token

    !---------------------------------------------------------------------------
    ! GROUP TOKEN - mirror Phase 1 group handling
    !---------------------------------------------------------------------------
    elsif self.patterns.tokenType = 'G' and                                          |
          self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '('

      closingPos = self.patterns.linkIndex
      if closingPos = 0 or closingPos > records(self.patterns) then break.

      ! Check for alternation inside group - cannot optimise
      if self.scanForAlternation(x + 1, closingPos - 1) then break.

      ! Get quantifiers from closing bracket
      get(self.patterns, closingPos)
      if self.patterns.quantMin < 1 then break.                                      ! optional group - stop
      if self.patterns.isLazy and self.patterns.quantMax <> self.patterns.quantMin then break.

      groupReps = self.patterns.quantMin

      ! Extract literals from inside group - must all be simple non-quantified literals
      tmpPrefix &= self.getStFromPool()

      loop z = x + 1 to closingPos - 1
        get(self.patterns, z)
        if self.patterns.tokenType <> 'L'                             or             |
           self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 or             |
           self.patterns.noCase <> self.literalPrefixNoCase
          tmpPrefix &= self.returnStToPool(tmpPrefix)
          break
        end
        tmpPrefix.append(self.patterns.value)
      end

      if tmpPrefix &= null then break.                                               ! group contents were too complex

      ! Append group content groupReps times
      loop groupReps times
        self.literalPrefix.append(tmpPrefix)
      end

      tmpPrefix &= self.returnStToPool(tmpPrefix)

      ! If variable quantification, stop after this group
      get(self.patterns, closingPos)
      if self.patterns.quantMax <> self.patterns.quantMin then break.

      ! Skip x past closing bracket - loop increment will move to closingPos+1
      x = closingPos
      cycle

    !---------------------------------------------------------------------------
    ! Closing bracket ')' - reached if a group was entered without the G( arm
    ! (should not normally happen, but stop cleanly if it does)
    !---------------------------------------------------------------------------
    elsif self.patterns.tokenType = 'G' and                                          |
          self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = ')'
      break

    else
      break                                                                          ! Any other token type - stop
    end
  end

  ! Check the rest of the pattern for any top-level alternations
  if self.scanForAlternation(x)
    self.literalPrefix._dataEnd = 0                                                  ! cannot optimise
  elsif self.literalPrefix._dataEnd > 0
    if self.literalPrefixNoCase then vrLowerSt(self.literalPrefix).                  ! we use lower case on both needle and haystack
  end

!===============================================================================
! VitRegex.analyseLiteralSuffix - Extract Required Literal Suffix
!===============================================================================
! Walks BACKWARDS through the compiled pattern to find a required literal
! string at the end of any match.
!
! NOTE: not used in multiline mode, as $ matches line endings and not just the end of string
!       not used where non-anchored as these are caught by required tokens
!
! ALGORITHM:
!   1. Skip trailing $ and zero-width tokens (^, \b, \B)
!   2. Collect consecutive required literals (quantMin >= 1) from the end
!   3. Walk into mandatory non-alternating groups containing only simple literals
!   4. Stop at anything optional, non-literal, or too complex
!
! EXAMPLES:
!   \d+ERROR$         -> suffix = 'ERROR'      (bare literal, end-anchored)
!   \d+(ERROR)$       -> suffix = 'ERROR'      (mandatory literal-only group)
!   \d+(foo)(bar)$    -> suffix = 'foobar'     (two adjacent literal groups)
!   \d+(foo){3}$      -> suffix = 'foofoofoo'  (quantified literal group)
!   \d+(foo){2,3}$    -> suffix = 'foofoo'     (uses quantMin, stops there)
!   \d+a{3}bc$        -> suffix = 'aaabc'      (quantified bare literal)
!   \d+[A-Z]+$        -> suffix = ''           (char class - can't determine)
!   \d+(\w+)(foo)$    -> suffix = 'foo'        (complex group stops backward walk)
!
!===============================================================================
vitRegex.analyseLiteralSuffix Procedure()
!===============================================================================
x             long,auto
y             long,auto           ! inner loop variable for group contents
z             long,auto           ! token value used for Zero width bitmap ops
openPos       long,auto           ! position of matching opening bracket
groupReps     long,auto           ! mandatory repetitions of current group
canContinue   bool,auto           ! false if variable quantifier: stop after this group
groupNoCase   bool,auto           ! noCase flag established from group content
noCase        bool(false)
tmpSuffix     &StringTheory       ! temp buffer for accumulated group literal content
reps          long,auto           ! the repetitions of a literal or group put into the suffix
maxSuffixLen  equate(4096)        ! the end of the text is compared with the suffix: its last 4096 characters do that as well as more
  code

  self.literalSuffix._dataEnd = 0                    ! free()

  if records(self.patterns) = 0 then return.

  ! get last pattern to make sure it is end anchored
  get(self.patterns, records(self.patterns))
  if self.patterns.tokenType <> 'E' then return.     ! not $ - not end anchored

  ! In multiline mode $ matches line endings not just absolute end, so there is no suffix to check.
  ! (It is the mode of the $ itself that counts.)
  if self.patterns.tokenMultiLine then return.

  ! With an alternation at the top level only the LAST alternative ends with this $:
  ! a|bc$ also matches a text that ends with 'a'. No suffix can be required.
  if self.scanForAlternation(1) then return.

  !-----------------------------------------------------------------------------
  ! Walk BACKWARDS through pattern tokens
  !-----------------------------------------------------------------------------
  loop x = records(self.patterns)-1 to 1 by -1
    get(self.patterns, x)

    z = val(self.patterns.tokenType)

    if band(val(zeroWidthTokenBitmap[bshift(z, -3) + 1]), bshift(1, band(z, 7)))
      cycle                                                        ! ZERO-WIDTH TOKENS: skip over these
    end

    case z
    !---------------------------------------------------------------------------
    ! LITERAL TOKEN: accumulate directly
    !---------------------------------------------------------------------------
    of 76                                                          ! 'L'
      if self.patterns.quantMin = 0 then break.                    ! optional - stop here

      if self.literalSuffix._dataEnd = 0                           ! first content: establish overall noCase
        noCase = self.patterns.noCase
      else
        if noCase <> self.patterns.noCase then break.              ! case mode change - stop
      end

      if self.patterns.value._dataEnd
        if self.patterns.quantMin = 1
          self.literalSuffix.prepend(self.patterns.value.valuePtr[1 : self.patterns.value._dataEnd])
        else
          ! The repeated text is built once and put in front once (one prepend for each repetition took
          ! a time that grew with the square of the count). It is no longer than the suffix can use.
          reps = self.patterns.quantMin
          if reps > maxSuffixLen / self.patterns.value._dataEnd + 1 then reps = maxSuffixLen / self.patterns.value._dataEnd + 1.
          tmpSuffix &= self.getStFromPool()
          tmpSuffix.setValue(self.patterns.value)
          tmpSuffix.setAll(reps * self.patterns.value._dataEnd)
          self.literalSuffix.prepend(tmpSuffix)
          tmpSuffix &= self.returnStToPool(tmpSuffix)
        end
      end
      if self.literalSuffix._dataEnd >= maxSuffixLen
        self.literalSuffix.RemoveFromPosition(1,self.literalSuffix._dataEnd - maxSuffixLen) ! long enough: keep its last part, and look no further left
        break
      end
      ! A literal that may repeat (l+ in hel+o$): the suffix is right up to here, but more of this
      ! literal may stand before it, so what is to its left is not next to it.
      if self.patterns.quantMax <> self.patterns.quantMin then break.
      cycle

    !---------------------------------------------------------------------------
    ! GROUP CLOSING BRACKET: look inside if mandatory and literal-only
    ! Mirrors analyseLiteralPrefix Phase 2 group logic, in reverse
    !---------------------------------------------------------------------------
    of 71                                                          ! 'G'
      if self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = ')'

        ! Quantifiers live on the closing bracket - save them BEFORE
        ! the inner loop moves self.patterns to another record
        if self.patterns.quantMin < 1 then break.                  ! optional group - stop
        groupReps   = self.patterns.quantMin

        if self.patterns.quantMax = self.patterns.quantMin
          canContinue = true
        else
          canContinue = false
        end

        ! linkIndex on ')' points back to the matching '('
        openPos = self.patterns.linkIndex
        if openPos < 1 or openPos >= x then break.                 ! safety - malformed pattern

        ! A lookaround's contents are not text the match ends with ((?<<!;)$ means the opposite)
        get(self.patterns, openPos)
        if self.patterns.tokenType = 'Q' then break.

        ! Cannot extract a reliable suffix from an alternating group
        ! e.g. (foo|bar)$ - last chars could be 'foo' or 'bar'
        if self.scanForAlternation(openPos + 1, x - 1) then break.

        !-----------------------------------------------------------------------
        ! Walk group contents FORWARDS collecting only simple non-quantified literals
        ! (we prepend the whole collected string afterwards to maintain order)
        !-----------------------------------------------------------------------
        tmpSuffix &= self.getStFromPool()

        loop y = openPos + 1 to x - 1
          get(self.patterns, y)

          ! Only accept simple literals with no quantification
          if self.patterns.tokenType <> 'L' or                     |
             self.patterns.quantMin  <> 1   or                     |
             self.patterns.quantMax  <> 1
            tmpSuffix &= self.returnStToPool(tmpSuffix)            ! too complex - signal failure
            break
          end

          ! Track noCase from the first literal inside this group;
          ! subsequent literals inside the same group must match it
          if y = openPos + 1                                       ! first token: establish group noCase
            groupNoCase = self.patterns.noCase
          elsif self.patterns.noCase <> groupNoCase
            tmpSuffix &= self.returnStToPool(tmpSuffix)            ! case mode changes inside group - stop
            break
          end

          tmpSuffix.append(self.patterns.value)
        end

        if tmpSuffix &= null then break.                           ! inner walk failed - stop entire backward scan

        if ~tmpSuffix._dataEnd                                     ! group was empty - nothing to contribute
          tmpSuffix &= self.returnStToPool(tmpSuffix)
          break
        end

        ! Check noCase consistency with whatever suffix content we already have
        if self.literalSuffix._dataEnd = 0
          noCase = groupNoCase                                     ! first content: establish overall noCase from group
        elsif noCase <> groupNoCase
          tmpSuffix &= self.returnStToPool(tmpSuffix)
          break                                                    ! case mode change vs earlier suffix - stop
        end

        ! Put the group content in front groupReps times (e.g. (foo){3} -> "foofoofoo"), built once and
        ! put in front once, and no longer than the suffix can use
        reps = groupReps
        if reps > maxSuffixLen / tmpSuffix._dataEnd + 1 then reps = maxSuffixLen / tmpSuffix._dataEnd + 1.
        if reps > 1 then tmpSuffix.setAll(reps * tmpSuffix._dataEnd).
        self.literalSuffix.prepend(tmpSuffix)

        tmpSuffix &= self.returnStToPool(tmpSuffix)

        if self.literalSuffix._dataEnd >= maxSuffixLen
          self.literalSuffix.RemoveFromPosition(1,self.literalSuffix._dataEnd - maxSuffixLen) ! long enough: keep its last part, and look no further left
          break
        end

        ! Variable quantifier: suffix is still valid but we cannot extend further left.
        ! e.g. (foo)+ - suffix "foo" is correct but we don't know what comes before.
        if ~canContinue then break.

        ! Skip the outer loop past the opening bracket
        ! (loop step of -1 will move to openPos-1 on the next iteration)
        x = openPos
        cycle

      end
      break                                                        ! opening '(' or any other G variant - stop

    else
      break                                                        ! non-literal, non-group token - stop collecting
    end
  end

  self.literalSuffixNoCase = noCase
  if noCase then vrLowerSt(self.literalSuffix).

!===============================================================================
! VitRegex.backrefIndex - the group a backreference stands for
!===============================================================================
! RETURNS the place in matchGroups of the group that the backreference in the current patterns record means.
! It is called while a search runs, so it reads the captures where tryMatch keeps them (see capAddr in the .inc).
! Several groups may share one name, as in (?:(?<q>")|(?<q>'))\w+\k<q> : then \k<q> means the first of them that
! took part in the match. When none did it is the first one, which matches the empty string.
!===============================================================================
vitRegex.backrefIndex Procedure() !, long
!===============================================================================
groupNo long,auto
x       long,auto
s       long,auto
  code
  groupNo = self.patterns.closeGroupID ! the number in the token's value, kept as a number by linkPatterns
  if self.patterns.oneWay = 3          ! a name that several groups share
    loop x = groupNo to records(self.groupNames)
      if self.groupNames.getLine(x) <> self.groupNames.getLine(groupNo) then cycle.
      if x >= self.capCount then cycle.
      peek(self.capAddr + bshift(x, 3), s)
      if s > 0 then return x + 1.
    end
  end
  return groupNo + 1

!===============================================================================
! VitRegex.isOneWayRepeat - can every repetition of a group match in one way only?
!===============================================================================
! True when the contents of the group from pOpen to pClose hold no \R and no backreference, an alternation only
! where no two alternatives can start with the same character, as in (?:[^"\\]|\\.)* , and no token whose count
! may vary, but for these, which can stop in one place only:
!   - a possessive token of one character, as in (?:[^"\\]++|\\.)* : it takes all it can and gives nothing back
!   - a token of one character when the next character the group must read can never be one of its own, as
!     \w+ before the comma in (?:\w+,)+ : it has to stop at the first character that is not its own
!   - a group that is itself of this kind, when what must follow it cannot start with a character that one more
!     repetition of it can start with, as (?:a|b)+ before the comma in (?:(?:a|b)+,)+
! Then each repetition can match in one way only, and matching the group one repetition at a time gives the same
! answer as trying every way. When it is false, matching it that way can miss a match.
! The answer is kept on the opening bracket. The patterns queue is left on the record it was on.
!===============================================================================
vitRegex.isOneWayRepeat Procedure(long pOpen, long pClose) !, bool
!===============================================================================
x           long,auto
y           long,auto
wasOn       long,auto
link        long,auto
assertEnd   long                                           ! the end of the lookaround x is in
branchStart bool(true)                                     ! x is the first token of an alternative
alternation bool(false)
startsOk    bool(true)                                     ! every alternative so far starts with a set of characters no other one has
oneWay      bool(true)
allSet      string(32),auto
allLongs    long,dim(8),over(allSet)
branchSet   string(32),auto
branchLongs long,dim(8),over(branchSet)
nextSet     string(32),auto
nextLongs   long,dim(8),over(nextSet)
  code
  wasOn = pointer(self.patterns)
  get(self.patterns, pOpen)
  if self.patterns.oneWay
    oneWay = choose(self.patterns.oneWay = 1)
    if wasOn then get(self.patterns, wasOn).
    return oneWay
  end

  clear(allSet, -1)
  loop x = pOpen + 1 to pClose - 1
    get(self.patterns, x)
    if branchStart and val(self.patterns.tokenType) <> 79
      branchStart = false
      clear(branchSet, -1)
      if ~self.startChars(x, pClose - 1, branchSet)
        startsOk = false                                ! an alternative that starts with an anchor, a lookaround and the like
      else
        loop y = 1 to 8
          if band(allLongs[y], branchLongs[y]) then startsOk = false.
          allLongs[y] = bor(allLongs[y], branchLongs[y])
        end
      end
      get(self.patterns, x)
    end
    if self.patterns.quantMin <> self.patterns.quantMax
      ! A count that may vary: only a token of one character, outside a lookaround, that can stop in one place only
      clear(branchSet, -1)
      if x < assertEnd or val(self.patterns.tokenType) = 85 or ~self.mergeTokenFirstChars(branchSet) then oneWay = false ; break.
      if ~self.patterns.isAtomic                        ! (a possessive token takes all it can and gives nothing back)
        ! It stops in one place only when the character after its run, which the group must read next, is
        ! never one of its own: with a smaller count that character would be one of its own, which the next
        ! token cannot read, and a larger count would have to take a character that is not its own
        clear(nextSet, -1)
        get(self.patterns, x + 1)
        if x + 1 = pClose or val(self.patterns.tokenType) = 79
          ! It is the last token of the group or of an alternative: what reads the character after its run is the
          ! next repetition or what follows the group. When each of them must read a character first, and none of
          ! those can be one of its own, a smaller count leads nowhere, as above. Greedy only: matched by itself,
          ! a repetition ends where its last token first stops, and a lazy one stops at its least count
          get(self.patterns, x)
          if self.patterns.isLazy then oneWay = false ; break.
          ! (What follows may also be $, \Z or \z, when the token reads neither CR nor LF: after a smaller count
          !  the next character is one of its own, and those match only at the end of the text or before a line end)
          y = 0
          if pClose < records(self.patterns)
            get(self.patterns, pClose + 1)
            y = val(self.patterns.tokenType)
          end
          ! (these take no quantifier: 0 and \z* do not compile. Should they ever, one that may be absent must not be taken here,
          !  nor where analyseLeadRun looks at the end of the text)
          if y = 69 or y = 84 or y = 74
            if band(val(branchSet[2]), 36) then oneWay = false ; break.
          elsif ~self.startChars(pClose + 1, records(self.patterns), nextSet)
            oneWay = false
            break
          end
          y = pOpen + 1
          loop                                          ! the repetition can start as any of its alternatives can
            if ~self.startChars(y, pClose - 1, nextSet) then oneWay = false ; break.
            loop while y < pClose
              get(self.patterns, y)
              case val(self.patterns.tokenType)
              of 79
                break
              of 71 orof 81
                if self.patterns.linkIndex > y then y = self.patterns.linkIndex.
              end
              y += 1
            end
            if y >= pClose then break.
            y += 1
          end
          if ~oneWay then break.
        elsif ~self.startChars(x + 1, pClose - 1, nextSet)
          oneWay = false
          break
        end
        loop y = 1 to 8
          if band(branchLongs[y], nextLongs[y]) then oneWay = false.
        end
        if ~oneWay then break.
        get(self.patterns, x)
      end
    end
    case val(self.patterns.tokenType)
    of 79                                    ! 'O' an alternation
      alternation = true
      if branchStart then startsOk = false.  ! an empty alternative
      if ~startsOk or x < assertEnd then oneWay = false ; break.
      branchStart = true
      cycle
    of 85 orof 82                            ! 'U' \R (one or two characters), 'R' a backreference
      oneWay = false
      break
    of 81                                    ! 'Q' a lookaround: its contents are looked at as well
      if self.patterns.linkIndex > assertEnd then assertEnd = self.patterns.linkIndex.
    of 71                                    ! 'G' a group inside: asked by itself, then passed over
      if self.patterns.value._dataEnd = 1 and self.patterns.value.valuePtr[1] = '(' and self.patterns.linkIndex > x
        link = self.patterns.linkIndex
        if self.isOneWayRepeat(x, link)
          get(self.patterns, link)
          if self.patterns.quantMin <> self.patterns.quantMax
            ! A count that may vary, as (?:a|b)+ before the comma in (?:(?:a|b)+,)+ . Each repetition of the group
            ! inside must read a character first, and so must what follows it in the outer group. When the two sets
            ! share no character the next character settles whether there is one repetition more: after a smaller
            ! count it is one that a repetition starts with, and what follows cannot read it
            clear(branchSet, -1)
            clear(nextSet, -1)
            if x < assertEnd or ~self.repeatStarts(x, link, branchSet) or ~self.startChars(link + 1, pClose - 1, nextSet) then oneWay = false ; break.
            loop y = 1 to 8
              if band(branchLongs[y], nextLongs[y]) then oneWay = false.
            end
            if ~oneWay then break.
          end
          x = link
          cycle
        end
        ! Not by itself: its last token may need what follows the group to stop it. A group that is there exactly
        ! once and has no alternatives is the same as its contents without the brackets: they are looked at here
        get(self.patterns, x)
        if x < assertEnd or self.patterns.isAtomic or self.scanForAlternation(x + 1, link - 1) then oneWay = false ; break.
        get(self.patterns, link)
        if self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 then oneWay = false ; break.
      end
    end
  end
  if alternation and (branchStart or ~startsOk) then oneWay = false.

  get(self.patterns, pOpen)
  self.patterns.oneWay = choose(~oneWay, 2, 1)
  put(self.patterns)
  if wasOn then get(self.patterns, wasOn).
  return oneWay

!===============================================================================
! VitRegex.startChars - the characters that the tokens from pFrom on can start with
!===============================================================================
! ORs into pSet (a 32-byte bitmap) the set of the first character that the tokens from pFrom on read, and
! returns true, only when they MUST read a character before pTo is passed or an alternative ends, and that
! character is always read by a token of one character or by a group that starts with one. Tokens and groups
! that may be absent are passed, their sets added. Anything else on the way (an anchor, a lookaround, a
! backreference, the end of an alternative) gives false: the set is not known.
! pFrom may lie inside a group: its closing bracket is passed only when the group is there exactly once and
! has no alternatives, so that what follows the bracket follows the contents.
! The patterns queue is NOT left on the record it was on.
!===============================================================================
vitRegex.startChars Procedure(long pFrom, long pTo, *string pSet) !, bool
!===============================================================================
x      long,auto
y      long,auto
link   long,auto
  code
  x = pFrom
  loop
    if x > pTo then return false.
    get(self.patterns, x)
    if val(self.patterns.tokenType) = 71 and self.patterns.value._dataEnd = 1
      link = self.patterns.linkIndex
      if self.patterns.value.valuePtr[1] = ')'
        if self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 or link < 1 or link > x then return false.
        get(self.patterns, link)
        if val(self.patterns.tokenType) <> 71 or self.patterns.isAtomic then return false. ! the end of a lookaround or of an atomic group
        if self.scanForAlternation(link + 1, x - 1) then return false.
        x += 1
        cycle
      end
      if self.patterns.value.valuePtr[1] <> '(' or link <= x then return false.
      y = x + 1
      loop                      ! the group can start as any of its alternatives can
        if ~self.startChars(y, link - 1, pSet) then return false.
        loop while y < link     ! on to its next alternative
          get(self.patterns, y)
          case val(self.patterns.tokenType)
          of 79
            break
          of 71 orof 81         ! (a group or lookaround inside is passed over)
            if self.patterns.linkIndex > y then y = self.patterns.linkIndex.
          end
          y += 1
        end
        if y >= link then break.
        y += 1
      end
      get(self.patterns, link)
      if self.patterns.quantMin >= 1 then return true.
      x = link + 1
      cycle
    end
    if ~self.mergeTokenFirstChars(pSet) then return false.
    if self.patterns.quantMin >= 1 then return true.
    x += 1
  end

!===============================================================================
! VitRegex.repeatStarts - the characters that one repetition of a group can start with
!===============================================================================
! ORs into pSet the first characters of every alternative of the group from pOpen to pClose. True only when every
! alternative must read a character first, and the set of those is known (see startChars).
! The patterns queue is NOT left on the record it was on.
!===============================================================================
vitRegex.repeatStarts Procedure(long pOpen, long pClose, *string pSet) !, bool
!===============================================================================
y      long,auto
  code
  y = pOpen + 1
  loop
    if ~self.startChars(y, pClose - 1, pSet) then return false.
    loop while y < pClose   ! on to the next alternative
      get(self.patterns, y)
      case val(self.patterns.tokenType)
      of 79
        break
      of 71 orof 81         ! (a group or lookaround inside is passed over)
        if self.patterns.linkIndex > y then y = self.patterns.linkIndex.
      end
      y += 1
    end
    if y >= pClose then return true.
    y += 1
  end

!===============================================================================
vitRegex.scanForAlternation Procedure(long pStartPos, long pEndPos=0) !, bool  returns true/false
!===============================================================================
! Scans from pStartPos to pEndPos looking for top-level alternations.
! Returns true if alternation found, false otherwise.
! Properly skips nested groups and assertions using linkIndex.
! pEndPos=0 (default) means scan to end of patterns.
!===============================================================================
x      long,auto
  code
  if pEndPos < 1
    pEndPos = records(self.patterns)
  elsif pEndPos > records(self.patterns)
    self.lastError.setValue('[VitRegex.scanForAlternation] requested pEndPos of ' & pEndPos & ' is higher than max ' & records(self.patterns))
    self.lastError.trace()
    pEndPos = records(self.patterns)
  end

  loop x = pStartPos to pEndPos
    get(self.patterns, x)
    if self.patterns.tokenType = 'O'    ! O = Alternation
      return true                       ! Found alternation
    elsif (self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '(') |
       or self.patterns.tokenType = 'Q' ! Assertions (lookahead/lookbehind) are zero-width - skip to closing bracket
      if self.patterns.linkIndex > x
        x = self.patterns.linkIndex
      end
    end
  end
  return false                          ! No alternation found

!===============================================================================
! VitRegex.analyseLeadRun - which places can findPos pass over after a failed attempt?
!===============================================================================
! 1. The run. When the pattern starts with a single-character token repeated without limit, as \w+\d or .*X,
! and an attempt that starts on a character of that token fails, no later character of the same run can start
! a match: a match from the later place would also be one from the earlier place, with the token taking the
! characters between them as well. findPos then goes on after the run.
!
! The token may stand in groups, as (\w+)\d or (?<name>[a-z]+)= or (?:\w+\.)+\d, and after optional
! single-character tokens that share no character with it, as \s*\w+\d or "?\w+ : on a character of the run
! those can only match nothing, so the token is the first to take a character from either place. Each token
! found this way gets a number, and leadRunMap gives every character the number of its token (0 = none). Two
! such tokens never share a character, so a run is a stretch of characters with the same number.
!
! \R counts as such a token when it must match at least once: it takes CR LF as one, so an attempt that starts
! on the LF of a pair goes on at the same places as the attempt that started on its CR. Not \R* : matching nothing
! it would leave the rest of the pattern between a CR and its LF, a place the earlier attempt never tried.
!
! The walk stops, and nothing further is noted,
!   - at an anchor, \b, \K or a lookaround: it may fail at the earlier place and hold at the later one
!   - at a group with a | at its own level: another alternative may match from the later place
!   - at a group that may be left out, as (\w+-)*b : without it the match starts at the later place only
!   - at an atomic or possessive group: what it takes depends on where it began
!   - at a capturing group when the pattern holds a backreference: the group begins where the attempt
!     began, so its text is not the same from the two places, as (\w+)-\1 on xab-ab shows
!   - after a token that must match at least once
!
! 2. The repetition. When the pattern starts with a group repeated without limit, as (?:ab)+\d or
! (?:[a-z]+ )+\d, and an attempt fails, the place where one repetition from there ends cannot start a match
! either: a match from that place would also be one from the earlier place, with one repetition more. For a
! group that holds only single characters and literals findPos finds that place itself (leadSkip), by taking
! as many characters as each token allows; leadRepMask says which of those tokens (bit 0 = the first) can
! take a character. Not for a group that may be left out, an atomic or possessive group, a | in the group, \R,
! or a capturing group with a backreference in the pattern, for the reasons above.
!
! 3. A | at the top level, as \w+\d|! or "[^"]*"|\w+= . The attempt that failed has tried every alternative, so
! a later place can be passed over when each alternative, taken by itself, cannot match there. That is so when
! the two places lie in one run of that alternative (1. above), or when the character at the later place is
! one the alternative cannot start with: its first token that must match, and the optional ones before it,
! take other characters only. (Anchors, \b and lookarounds before that token take no character, so they do
! not change what the first character can be; but no run is noted after one of them. \z, \Z and $ end the walk: where
! a character stands that is not a CR or LF they fail, so the alternative cannot start there.) An alternative that
! may match without taking a character, or whose first characters cannot be told, can start anywhere outside
! its own runs. leadRunMap then gives the same number to two characters only when EVERY alternative treats
! them alike - the same run, or no start at all - and 0 to a character on which some alternative may start
! without a run. The repetition (2.) is not used with a | at the top level.
!
! 4. Fixed text before the run, as a\w+\d or ab\w*! , when the repeated token can take every character of that
! text. findPos tries such a pattern only where the text stands (it is the literal prefix). When the attempt at
! such a place fails, no later place of the stretch that the repeated token could take from there on - the fixed
! text itself included - can start a match: a match from the later place has the fixed text there and the token's
! characters after it, and all of those the token would have taken from the earlier place as well, to go on at the
! same place with the same rest. leadRunAfterText says that the run of leadRunMap is of this kind: it holds only
! after an attempt at a place where the fixed text stands.
!===============================================================================
vitRegex.analyseLeadRun Procedure()
!===============================================================================
x          long,auto
y          long,auto
z          long,auto
n          long,auto
charVal    long,auto
classNo    long(0)                                         ! the number of the last token noted
hasBackref bool(false)
seenSet    string(32),auto                                 ! the characters of the tokens passed so far
seenLongs  long,dim(8),over(seenSet)
tokenSet   string(32),auto                                 ! the characters of the token looked at
tokenLongs long,dim(8),over(tokenSet)
top        bool,auto                                       ! the pattern has a | at the top level
known      bool,auto                                       ! seenSet holds every character this alternative can start with
frozen     bool,auto                                       ! an anchor or the like was passed: no run is noted after it
altStart   long(1)                                         ! the first token of the alternative looked at
key        long,auto
altMap     string(256),auto                                ! leadRunMap of one alternative
inRun      string(256),auto                                ! chr(1) for a character that stands in a run of some alternative
keys       long,dim(256),auto                              ! the pairs (number so far, number in this alternative) met
  code
  self.hasLeadRun = false
  self.leadRunAfterText = false
  self.leadRepTokens = 0
  if records(self.patterns) = 0 then return.
  top = self.scanForAlternation(1)
  loop x = 1 to records(self.patterns)
    get(self.patterns, x)
    if self.patterns.tokenType = 'R' then hasBackref = true ; break.
  end
  self.noBackref = choose(~hasBackref)                                                   ! (tryMatch may then note failures: see knownFail)

  ! 2. a group repeated without limit at the start
  get(self.patterns, 1)
  z = self.patterns.linkIndex
  if top then z = 0.                                                                     ! not with a | at the top level
  if self.patterns.tokenType = 'G' and self.patterns.value._dataEnd = 1 and self.patterns.value.valuePtr[1] = '(' and z > 2 and ~self.patterns.isAtomic and ~(self.patterns.groupID and hasBackref)
    get(self.patterns, z)
    if self.patterns.quantMax = -1 and self.patterns.quantMin >= 1 and ~self.patterns.isAtomic
      clear(self.leadRepMask, -1)
      n = 0
      loop x = 2 to z - 1
        get(self.patterns, x)
        if self.patterns.tokenType = 'L'
          if self.patterns.value._dataEnd > 1 and (self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1) then n = 0 ; break.
          loop y = 1 to self.patterns.value._dataEnd                                     ! one entry for each character of a literal
            if n = 8 then break.
            n += 1
            charVal = val(self.patterns.value.valuePtr[y])
            self.leadRepMask[charVal + 1] = chr(bor(val(self.leadRepMask[charVal + 1]), bshift(1, n - 1)))
            if self.patterns.noCase                                                      ! every character of its case set
              loop charVal = 0 to 255
                if val(foldLower[charVal + 1]) = val(foldLower[val(self.patterns.value.valuePtr[y]) + 1])
                  self.leadRepMask[charVal + 1] = chr(bor(val(self.leadRepMask[charVal + 1]), bshift(1, n - 1)))
                end
              end
            end
            self.leadRepMin[n] = self.patterns.quantMin
            self.leadRepMax[n] = self.patterns.quantMax
          end
          if y <= self.patterns.value._dataEnd then n = 0 ; break.                       ! more than eight entries
          cycle
        end
        clear(tokenSet, -1)
        if n = 8 or self.patterns.tokenType = 'U' or ~self.mergeTokenFirstChars(tokenSet) then n = 0 ; break.
        n += 1
        loop charVal = 0 to 255
          if band(val(tokenSet[bshift(charVal, -3) + 1]), bshift(1, band(charVal, 7)))
            self.leadRepMask[charVal + 1] = chr(bor(val(self.leadRepMask[charVal + 1]), bshift(1, n - 1)))
          end
        end
        self.leadRepMin[n] = self.patterns.quantMin
        self.leadRepMax[n] = self.patterns.quantMax
      end
      self.leadRepTokens = n
      if n then self.hasLeadRun = true.
    end
  end

  ! 1. the tokens that can be the first to take a character
  if ~top
    do walk
    if ~classNo and ~self.leadRepTokens then do afterText.
    self.leadRunMap = altMap
    if classNo then self.hasLeadRun = true.
    return
  end

  ! 3. the same for each alternative of the top level, and what they have in common
  self.leadRunMap = all(chr(1), 256)                                                     ! so far every alternative treats every character alike
  clear(inRun, -1)
  loop
    do walk
    n = 0                                                                                ! the pairs met in this alternative
    loop y = 0 to 255
      z = val(self.leadRunMap[y + 1])
      if z = 0 then cycle.                                                               ! an earlier alternative may start here without a run
      charVal = val(altMap[y + 1])
      if charVal
        inRun[y + 1] = chr(1)
      elsif ~known or band(val(seenSet[bshift(y, -3) + 1]), bshift(1, band(y, 7)))       ! this one may start here, and not with a run
        self.leadRunMap[y + 1] = chr(0)
        cycle
      end
      key = z * 256 + charVal
      z = 1
      loop while z <= n and keys[z] <> key
        z += 1
      end
      if z > n
        n = z
        keys[n] = key
      end
      self.leadRunMap[y + 1] = chr(band(z, 255))                                         ! (256 different pairs: the last becomes 0, no run)
    end
    altStart = self.getNextAlt(altStart, records(self.patterns))
    if altStart = 0 then break.
    altStart += 1
  end
  loop y = 1 to 256
    if ~val(inRun[y]) then self.leadRunMap[y] = chr(0).                                  ! no alternative has a run with this character
    if val(self.leadRunMap[y]) then self.hasLeadRun = true.
  end

walk  routine                                                                            ! one alternative, from altStart: its runs into altMap, its first characters into seenSet
  clear(altMap, -1)
  clear(seenSet, -1)
  classNo = 0
  known = false
  frozen = false
  x = altStart - 1
  loop
    x += 1
    get(self.patterns, x)
    if errorcode() then break.
    if top
      if self.patterns.tokenType = 'O' then break.                                       ! the end of this alternative
      z = val(self.patterns.tokenType)
      if z = 84 or z = 74 or (z = 69 and ~self.patterns.tokenMultiLine)                  ! \z, \Z or $ : this alternative matches only at the end of the text,
        if z <> 84 then seenSet[2] = chr(bor(val(seenSet[2]), 36)).                      ! or before a line end (CR, LF) that ends it. On any other character it
        known = true                                                                     ! starts only with an optional token that came before
        break
      end
      if band(val(zeroWidthTokenBitmap[bshift(z, -3) + 1]), bshift(1, band(z, 7)))       ! an anchor, \b and the like: it takes no character
        frozen = true
        cycle
      end
      if z = 81                                                                          ! a lookaround: passed over whole
        if self.patterns.linkIndex <= x then break.
        x = self.patterns.linkIndex
        frozen = true
        cycle
      end
    end
    if self.patterns.tokenType = 'G'
      if self.patterns.value._dataEnd <> 1 then break.
      if self.patterns.value.valuePtr[1] = ')' then cycle.                               ! the end of a group that was entered below
      z = self.patterns.linkIndex
      if self.patterns.value.valuePtr[1] <> '(' or self.patterns.isAtomic or z <= x then break.
      if self.patterns.groupID and hasBackref then break.
      get(self.patterns, z)
      if self.patterns.quantMin < 1 or self.patterns.isAtomic then break.
      if self.scanForAlternation(x + 1, z - 1) then break.
      cycle
    end
    if self.patterns.tokenType = 'L' and self.patterns.value._dataEnd <> 1
      if ~top or self.patterns.quantMin < 1 then break.
      frozen = true                                                                      ! several characters: it starts with its first, and is no run
    end
    clear(tokenSet, -1)
    if ~self.mergeTokenFirstChars(tokenSet) then break.                                  ! an anchor, a lookaround, a backreference and the like
    if ~frozen and self.patterns.quantMax = -1 and classNo < 255 and (self.patterns.tokenType <> 'U' or self.patterns.quantMin > 0)
      z = 0                                                                              ! does it share a character with a token before it?
      loop y = 1 to 8
        if band(seenLongs[y], tokenLongs[y]) then z = 1.
      end
      if z = 0
        classNo += 1
        loop y = 0 to 255
          if band(val(tokenSet[bshift(y, -3) + 1]), bshift(1, band(y, 7))) then altMap[y + 1] = chr(classNo).
        end
      end
    end
    loop y = 1 to 8
      seenLongs[y] = bor(seenLongs[y], tokenLongs[y])
    end
    if self.patterns.quantMin > 0 then known = true ; break.                             ! it must match: no later token can be the first to take a character
  end

afterText  routine                                                                       ! 4.: fixed text, then a single-character token repeated without limit
  clear(seenSet, -1)                                                                     ! the characters of the fixed text
  n = 0                                                                                  ! its length
  x = 0
  loop
    x += 1
    get(self.patterns, x)
    if errorcode() then exit.
    if self.patterns.tokenType <> 'L' or self.patterns.quantMin <> self.patterns.quantMax then break.
    if self.patterns.noCase then exit.
    loop y = 1 to self.patterns.value._dataEnd
      charVal = val(self.patterns.value.valuePtr[y])
      seenSet[bshift(charVal, -3) + 1] = chr(bor(val(seenSet[bshift(charVal, -3) + 1]), bshift(1, band(charVal, 7))))
    end
    n += self.patterns.value._dataEnd * self.patterns.quantMin
  end
  if n = 0 or n > self.literalPrefix._dataEnd or self.literalPrefixNoCase or self.prefixAt <> 1 then exit. ! the prefix search must find all of the fixed text
  if self.patterns.quantMax <> -1 or self.patterns.tokenType = 'U' or self.patterns.noCase then exit.
  if self.patterns.tokenType = 'L' and self.patterns.value._dataEnd <> 1 then exit.
  clear(tokenSet, -1)
  if ~self.mergeTokenFirstChars(tokenSet) then exit.
  loop y = 1 to 8
    if band(seenLongs[y], bxor(tokenLongs[y], -1)) then exit.                            ! a character of the text that the token cannot take
  end
  loop y = 0 to 255
    if band(val(tokenSet[bshift(y, -3) + 1]), bshift(1, band(y, 7))) then altMap[y + 1] = chr(1).
  end
  classNo = 1
  self.leadRunAfterText = true

!===============================================================================
! VitRegex.leadSkip - after a failed attempt at pPos: the places after it that cannot start a match either
!===============================================================================
! Returns the last place of the run that pPos stands in (pPos itself when it stands in none), and notes in
! leadRepPos the place where one repetition of a leading group ends. See analyseLeadRun for the reasons.
! Only to be called when the attempt at pPos failed with no limit met, or when pPos is leadRepPos itself.
!===============================================================================
vitRegex.leadSkip Procedure(*string pText, long pPos) !, long
!===============================================================================
len        long,auto
x          long,auto
y          long,auto
z          long,auto
  code
  len = size(pText)
  if self.leadRepTokens
    y = pPos
    loop x = 1 to self.leadRepTokens               ! one repetition, each token taking all it can
      z = 0
      loop while y <= len and z <> self.leadRepMax[x] and band(val(self.leadRepMask[val(pText[y]) + 1]), bshift(1, x - 1))
        y += 1
        z += 1
      end
      if z < self.leadRepMin[x] then y = 0 ; break.
    end
    ! the nearest such place is kept
    if y > pPos and (self.leadRepPos <= pPos or y < self.leadRepPos) then self.leadRepPos = y.
  end
  if pPos < len
    z = val(self.leadRunMap[val(pText[pPos]) + 1]) ! the token this character belongs to
    loop while z and pPos < len and val(self.leadRunMap[val(pText[pPos + 1]) + 1]) = z
      pPos += 1
    end
  end
  return pPos

!===============================================================================
! VitRegex.analyseBehindText - the fixed text that a lookbehind at the start of the pattern ends with
!===============================================================================
! When the pattern starts with a lookbehind whose contents end with fixed text, as (?<=user=)\w+ or
! (?<=name: )\d+ or (?<=\d\d cm)\w+ , a match can start only right after that text: the lookbehind holds only
! when its contents end exactly at the character before the match, and the last thing they take is that text.
! findPos then searches for the text and tries only the place after it. The text may stand before the place
! where the search starts.
!
! With alternatives in the lookbehind, as (?<=user=|name=) , the text is what all of them end with (here = ).
! Only literals without a quantifier count, all with the same case mode. Not with a | at the top level of the
! pattern: another alternative needs no such text.
!===============================================================================
vitRegex.analyseBehindText Procedure()
!===============================================================================
x          long,auto
y          long,auto
n          long,auto
closeAt    long,auto
altEnd     long,auto
altNoCase  bool,auto
firstAlt   bool(true)
alt        &StringTheory
  code
  self.behindText._dataEnd = 0
  self.behindTextNoCase = false
  get(self.patterns, 1)
  if errorcode() then return.
  if self.patterns.tokenType <> 'Q' or self.patterns.value._dataEnd < 2 then return.
  if self.patterns.value.valuePtr[1] <> '<<' or self.patterns.value.valuePtr[2] <> '=' then return. ! a positive lookbehind only
  closeAt = self.patterns.linkIndex
  if closeAt < 3 or self.scanForAlternation(1) then return.
  get(self.patterns, closeAt)
  if self.patterns.quantMin < 1 then return.
  alt &= self.getStFromPool()
  x = 2                       ! the first token of the alternative looked at
  loop
    altEnd = x                ! on to its last token
    loop while altEnd < closeAt
      get(self.patterns, altEnd)
      if self.patterns.tokenType = 'O' then break.
      if (self.patterns.tokenType = 'G' or self.patterns.tokenType = 'Q') and self.patterns.linkIndex > altEnd then altEnd = self.patterns.linkIndex.
      altEnd += 1
    end
    altEnd -= 1
    altNoCase = false
    y = altEnd                ! back over the literals it ends with
    loop while y >= x
      get(self.patterns, y)
      if self.patterns.tokenType <> 'L' or self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 then break.
      if y = altEnd
        altNoCase = self.patterns.noCase
      elsif self.patterns.noCase <> altNoCase
        break
      end
      y -= 1
    end
    alt._dataEnd = 0
    loop y = y + 1 to altEnd
      get(self.patterns, y)
      alt.append(self.patterns.value)
    end
    if firstAlt
      self.behindText.append(alt)
      self.behindTextNoCase = altNoCase
      firstAlt = false
    else
      n = 0                   ! how much the two end with in common
      if altNoCase = self.behindTextNoCase
        loop while n < alt._dataEnd and n < self.behindText._dataEnd
          if val(alt.valuePtr[alt._dataEnd - n]) <> val(self.behindText.valuePtr[self.behindText._dataEnd - n]) then break.
          n += 1
        end
      end
      if n = 0
        self.behindText._dataEnd = 0
      elsif n < self.behindText._dataEnd
        self.behindText.setValue(alt.valuePtr[alt._dataEnd - n + 1 : alt._dataEnd])
      end
    end
    if self.behindText._dataEnd = 0 or altEnd + 1 >= closeAt then break.
    x = altEnd + 2            ! past the |
  end
  alt &= self.returnStToPool(alt)
  if self.behindText._dataEnd = 0 then self.behindTextNoCase = false.

!===============================================================================
! VitRegex.analyseEndBound - can a match only end at the end of the text?
!===============================================================================
! When every alternative of the top level ends with $ (not in multiline mode), \z or \Z, as (\w+)\s*$ or
! \d{4}$ or yes$|no\z , every match ends at the end of the text, or before the line end that ends the text.
! So a match holds every character from its start to that place, and each of them was taken by a token of
! the pattern. Two things follow, and findPos uses both (see endStart):
!   - a match cannot be longer than the longest text the pattern can take (endMaxLen), so it cannot start
!     more than that before the end: \d{4}$ is tried at the last four places only;
!   - a match cannot hold a character that no token of the pattern takes (endMap), so it cannot start at or
!     before the last such character: (\w+)\s*$ is tried only after the last character that is neither a
!     word character nor white space.
! endMap is made from every token, those inside lookarounds too: it may say "can be taken" too often, never
! too seldom. Not with a backreference: what it takes is text and not a set of characters.
!===============================================================================
vitRegex.analyseEndBound Procedure()
!===============================================================================
x          long,auto
y          long,auto
k          long,auto
c          long,auto
n          long,auto
lenMin     long,auto
lenMax     long,auto
atEnd      bool(false)                                     ! the token before this one is such an anchor
chars      string(32),auto                                 ! the characters that some token can take
charBytes  byte,dim(32),over(chars)
  code
  self.mustEnd = false
  n = records(self.patterns)
  loop x = 1 to n                                                                        ! the top level: what does each alternative end with?
    get(self.patterns, x)
    case val(self.patterns.tokenType)
    of 79                                                                                ! 'O'
      if ~atEnd then return.
      atEnd = false
    of 69                                                                                ! 'E'
      atEnd = choose(~self.patterns.tokenMultiLine and self.patterns.quantMin >= 1)
    of 84 orof 74                                                                        ! 'T' 'J'
      atEnd = choose(self.patterns.quantMin >= 1)
    of 71 orof 81                                                                        ! 'G' 'Q' - a group or lookaround is passed over whole
      if self.patterns.linkIndex > x then x = self.patterns.linkIndex.
      atEnd = false
    else
      atEnd = false
    end
  end
  if ~atEnd then return.

  clear(chars, -1)
  loop x = 1 to n
    get(self.patterns, x)
    case val(self.patterns.tokenType)
    of 82                                                                                ! 'R'
      return
    of 76                                                                                ! 'L' - every character of the literal
      loop y = 1 to self.patterns.value._dataEnd
        k = val(self.patterns.value.valuePtr[y])
        charBytes[bshift(k, -3) + 1] = bor(charBytes[bshift(k, -3) + 1], bshift(1, band(k, 7)))
        if self.patterns.noCase                                                          ! and every character that is taken as equal to it in some comparison
          loop c = 0 to 255
            if val(foldLower[c + 1]) = k or val(foldLower[c + 1]) = val(foldLower[k + 1]) or |
               (c >= 65 and c <= 90 and c + 32 = k) or (c >= 97 and c <= 122 and c - 32 = k)
              charBytes[bshift(c, -3) + 1] = bor(charBytes[bshift(c, -3) + 1], bshift(1, band(c, 7)))
            end
          end
        end
      end
    else
      y = self.mergeTokenFirstChars(chars)        ! (an anchor or a bracket takes no character)
    end
  end
  self.endMapKnown = false
  loop c = 0 to 255
    if band(charBytes[bshift(c, -3) + 1], bshift(1, band(c, 7)))
      self.endMap[c + 1] = chr(1)
    else
      self.endMap[c + 1] = chr(0)
      self.endMapKnown = true
    end
  end
  self.analyseSubPatternLengths(1, n, lenMin, lenMax)
  self.endMaxLen = lenMax
  if self.endMapKnown or lenMax >= 0 then self.mustEnd = true.

!===============================================================================
! VitRegex.endStart - the first place where a match that must end at the end of the text can start
!===============================================================================
! Only when mustEnd: see analyseEndBound. pLen is the length of the text. Without pScan only the longest
! length is used (findPos has a literal to search for, which is faster than looking at each character).
!===============================================================================
vitRegex.endStart Procedure(*string pText, long pStart, long pLen, bool pScan) !, long
!===============================================================================
x          long,auto
endAt      long,auto                                                           ! the first place where the match can end
  code
  endAt = pLen + 1                                                                       ! past the last character,
  if pLen >= 1 and (pText[pLen] = '<13>' or pText[pLen] = '<10>')                        ! or before the line end that ends the text
    endAt = pLen
    if pLen >= 2 and pText[pLen - 1] = '<13>' and pText[pLen] = '<10>' then endAt = pLen - 1.
  end
  if self.endMaxLen >= 0 and endAt - self.endMaxLen > pStart then pStart = endAt - self.endMaxLen.
  if pScan and self.endMapKnown
    loop x = endAt - 1 to pStart by -1
      if ~val(self.endMap[val(pText[x]) + 1]) then return x + 1.                         ! no match holds this character
    end
  end
  return pStart

!===============================================================================
! VitRegex.analyseMinLength - Calculate Minimum Match Length
!===============================================================================
! Calculates the minimum number of characters required for any possible match.
! This allows findPos to skip positions where not enough characters remain.
!
! ALGORITHM:
!   - Literals: count quantMin characters
!   - Character classes/escapes: count quantMin (each matches 1 char)
!   - Groups: recursively analyse contents, multiply by quantMin
!   - Alternations: take MINIMUM of all branches
!   - Zero-width (^, $, \b, assertions): 0 characters
!   - Optional elements (quantMin=0): 0 characters
!
! EXAMPLE:
!   Pattern: \d{3}-\d{4}
!   Min length: 3 + 1 + 4 = 8 characters
!
!   Pattern: (cat|dog)s
!   Min length: min(3,3) + 1 = 4 characters
!
!   Pattern: a*bc
!   Min length: 0 + 1 + 1 = 2 characters
!===============================================================================
vitRegex.analyseMinLength Procedure()
!===============================================================================
subMin         long,auto   ! the shortest length, from analyseSubPatternLengths
subMax         long,auto   ! the longest: not used here, but analyseSubPatternLengths gives both
  code
  self.minMatchLength = 0

  if records(self.patterns) = 0 then return.

  ! The whole pattern is measured as the contents of a group are: the same rules, kept in one place
  self.analyseSubPatternLengths(1, records(self.patterns), subMin, subMax)
  self.minMatchLength = subMin

!===============================================================================
! VitRegex.mergeTokenFirstChars - Token First-Character Bitmap Helper
!===============================================================================
! Reads the current self.patterns record and ORs the set of characters that
! can START a match of that token into pTarget (a 32-byte bitmap).
!
! Returns true  if the token was handled.
! Returns false if the token is too complex to optimise (G, R, Q, etc.) -
!               caller must treat this as "cannot optimise" and return.
!
! IMPORTANT - 'L' (literal) case:
!   Without regard to case, every character that is the same letter as the
!   literal's first character is added (the case set of that character).
!
! NOTE: uses the module-level *Longs overlays (digitLongs, wordCharLongs etc.)
!       for efficient 8-step long operations on the D/W/S/H/I/X/Y/Z tokens.
!===============================================================================
vitRegex.mergeTokenFirstChars Procedure(*string pTarget) !, bool
!===============================================================================
targetBytes  byte,dim(32),over(pTarget)
targetLongs  long,dim(8),over(pTarget)
charVal      long,auto
y            long,auto
bitmapCopy   string(32),auto
bitmapLongs  long,dim(8),over(bitmapCopy)
bitmapBytes  byte,dim(32),over(bitmapCopy)
  code
  case val(self.patterns.tokenType)

  !---------------------------------------------------------------------------
  ! 'L' - Literal (pre-lowercased at compile time for noCase)
  !---------------------------------------------------------------------------
  of 76
    charVal = val(self.patterns.value.valuePtr[1])
    targetBytes[bshift(charVal,-3)+1] =                                                  |
      bor(targetBytes[bshift(charVal,-3)+1], bshift(1, band(charVal,7)))
    if self.patterns.noCase                                                              ! every character of its case set
      charVal = val(foldLower[val(self.patterns.value.valuePtr[1]) + 1])
      loop y = 0 to 255
        if val(foldLower[y + 1]) = charVal
          targetBytes[bshift(y,-3)+1] = bor(targetBytes[bshift(y,-3)+1], bshift(1, band(y,7)))
        end
      end
    end

  !---------------------------------------------------------------------------
  ! 'C' - Character class (bitmap pre-computed at compile time)
  !---------------------------------------------------------------------------
  of 67
    bitmapCopy = self.patterns.bitmap                                                    ! copy queue field to overlaid local
    loop y = 1 to 8
      targetLongs[y] = bor(targetLongs[y], bitmapLongs[y])
    end

  !---------------------------------------------------------------------------
  ! 'D' - \d digits [0-9]
  !---------------------------------------------------------------------------
  of 68
    loop y = 1 to 8
      targetLongs[y] = bor(targetLongs[y], digitLongs[y])
    end

  !---------------------------------------------------------------------------
  ! 'W' - \w word chars [a-zA-Z0-9_]
  !---------------------------------------------------------------------------
  of 87
    loop y = 1 to 8
      targetLongs[y] = bor(targetLongs[y], wordCharLongs[y])
    end

  !---------------------------------------------------------------------------
  ! 'S' - \s whitespace (space, tab, CR, LF)
  !---------------------------------------------------------------------------
  of 83
    loop y = 1 to 8
      targetLongs[y] = bor(targetLongs[y], whitespaceLongs[y])
    end

  !---------------------------------------------------------------------------
  ! 'H' - \h horizontal whitespace (space, tab, NBSP)
  !---------------------------------------------------------------------------
  of 72
    loop y = 1 to 8
      targetLongs[y] = bor(targetLongs[y], hWhitespaceLongs[y])
    end

  !---------------------------------------------------------------------------
  ! 'I' - \v vertical whitespace (LF, VT, FF, CR)
  !---------------------------------------------------------------------------
  of 73
    loop y = 1 to 8
      targetLongs[y] = bor(targetLongs[y], vWhitespaceLongs[y])
    end

  !---------------------------------------------------------------------------
  ! 'X' - \D non-digit
  !---------------------------------------------------------------------------
  of 88
    loop y = 1 to 8
      targetLongs[y] = bor(targetLongs[y], bxor(digitLongs[y], -1))
    end

  !---------------------------------------------------------------------------
  ! 'Y' - \W non-word
  !---------------------------------------------------------------------------
  of 89
    loop y = 1 to 8
      targetLongs[y] = bor(targetLongs[y], bxor(wordCharLongs[y], -1))
    end

  !---------------------------------------------------------------------------
  ! 'Z' - \S non-whitespace
  !---------------------------------------------------------------------------
  of 90
    loop y = 1 to 8
      targetLongs[y] = bor(targetLongs[y], bxor(whitespaceLongs[y], -1))
    end

  !---------------------------------------------------------------------------
  ! 'U' - \R generic line break (LF or CR/CRLF)
  !---------------------------------------------------------------------------
  of 85
    charVal = 10                                                                         ! LF
    targetBytes[bshift(charVal,-3)+1] =                                                  |
      bor(targetBytes[bshift(charVal,-3)+1], bshift(1, band(charVal,7)))
    charVal = 13                                                                         ! CR (also starts CRLF)
    targetBytes[bshift(charVal,-3)+1] =                                                  |
      bor(targetBytes[bshift(charVal,-3)+1], bshift(1, band(charVal,7)))

  !---------------------------------------------------------------------------
  ! 'A' - . any character
  !---------------------------------------------------------------------------
  of 65
    clear(bitmapCopy, 1)                                                                 ! the dot's own set: all bits ...
    if ~self.patterns.tokenDotAll
      loop charVal = 10 to 13 by 3                                                       ! ... but LF and CR (a dot does match VT and FF)
        bitmapBytes[bshift(charVal,-3)+1] =                                              |
          band(bitmapBytes[bshift(charVal,-3)+1], bxor(bshift(1, band(charVal,7)), 255))
      end
    end
    loop y = 1 to 8                                                                      ! OR it in: an optional token before the dot may have set LF or CR
      targetLongs[y] = bor(targetLongs[y], bitmapLongs[y])
    end

  else
    return false                                                                         ! G, R, Q, etc. - too complex
  end

  return true

!===============================================================================
! VitRegex.analyseNextTokens - What follows each token
!===============================================================================
! Notes on every token what the token after it is, so that tryMatch knows it
! without fetching that token:
!   nextPlain    - it is a single token without a quantifier that takes text
!                  (a literal, a class, \d and the like, the dot, \R)
!   nextSetKnown - the next character of the text is known to be read by such
!                  tokens only, and one of them is not optional, so a character
!                  must be taken at once, and
!   nextSet      - holds every character that can be. The set may hold
!                  a character too many, never one too few.
! For the set the walk goes on from the token after this one until it comes to
! a single token that is not optional, as the = in \w+\s*= , (\w+)= and
! \w+(=\d) . It passes only what the matcher passes without a choice of its own,
! at the same place of the text and in one step each:
!   - a single token that may be absent (its characters go into the set: with
!     another character it takes nothing and only hands on to the token after it)
!   - the closing bracket of a group that is there once, or is optional, and is
!     neither lazy nor atomic: it notes what the group took, goes on, and puts
!     the note back when what follows fails (tryMatch, Strategy 1)
!   - the opening bracket of a group that is there once, is neither lazy nor
!     atomic and has no | at its own level: when its first token fails there is
!     no other alternative and no way round the group
! Anything else ends the walk with nothing known: a | , a lookaround, an anchor,
! a backreference, a group that repeats or may be absent. nextSetKnown is the
! number of tokens from this one to the token that is not optional (1 = it is
! the very next one, 8 at most): the steps the matcher would take to reach it.
!===============================================================================
vitRegex.analyseNextTokens Procedure()
!===============================================================================
x          long,auto
y          long,auto
k          long,auto
nxt        long,auto
atEnd      byte,auto
plain      byte,auto
known      byte,auto
chars      string(32),auto
charBytes  byte,dim(32),over(chars)
  code
  loop x = 1 to records(self.patterns) - 1
    atEnd = 0
    get(self.patterns, x)
    if self.patterns.tokenType = 'R' and self.endFollows(x) then atEnd = 1.
    if self.sameTwiceToEnd(x) then atEnd = 2.
    plain = false
    known = 0
    clear(chars, -1)
    loop nxt = x + 1 to x + 8
      if nxt > records(self.patterns) then break.
      get(self.patterns, nxt)
      case val(self.patterns.tokenType)
      of 71                                        ! 'G' a bracket
        if self.patterns.value._dataEnd <> 1 then break.
        k = self.patterns.linkIndex
        case val(self.patterns.value.valuePtr[1])
        of 41                                      ! ')'
          if self.patterns.quantMax <> 1 or self.patterns.quantMin > 1 or self.patterns.isLazy or self.patterns.isAtomic then break.
          if k < 1 or k >= nxt then break.
          get(self.patterns, k)                    ! its opening bracket: not a lookaround, not atomic
          if val(self.patterns.tokenType) <> 71 or self.patterns.isAtomic then break.
        of 40                                      ! '('
          if self.patterns.isAtomic or k <= nxt then break.
          get(self.patterns, k)                    ! the count is on its closing bracket
          if self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 or self.patterns.isLazy or self.patterns.isAtomic then break.
          if self.scanForAlternation(nxt + 1, k - 1) then break.
        else
          break
        end
      of 76 orof 67 orof 68 orof 87 orof 83 orof 72 orof 73 orof 88 orof 89 orof 90 orof 65 orof 85 ! L C D W S H I X Y Z A U
        if self.patterns.value._dataEnd < 1 then break.
        if ~self.mergeTokenFirstChars(chars) then break.
        if self.patterns.tokenType = 'L' and self.patterns.noCase
          ! Without regard to case a literal is compared in more than one way: every character that any of them
          ! takes as equal to the literal's first one goes into the set
          k = val(self.patterns.value.valuePtr[1])
          loop y = 0 to 255
            if val(foldLower[y + 1]) = k or val(foldLower[y + 1]) = val(foldLower[k + 1]) or |
               (y >= 65 and y <= 90 and y + 32 = k) or (y >= 97 and y <= 122 and y - 32 = k)
              charBytes[bshift(y, -3) + 1] = bor(charBytes[bshift(y, -3) + 1], bshift(1, band(y, 7)))
            end
          end
        end
        if self.patterns.quantMin >= 1             ! this one must take a character: the set is complete
          known = nxt - x
          if nxt = x + 1 and self.patterns.quantMin = 1 and self.patterns.quantMax = 1 and ~self.patterns.isLazy and ~self.patterns.isAtomic
            plain = true
          end
          break
        end
      else
        break
      end
    end
    get(self.patterns, x)
    self.patterns.nextPlain    = plain
    self.patterns.endNext      = atEnd
    self.patterns.nextSetKnown = known
    if known then self.patterns.nextSet = chars.
    put(self.patterns)
  end

!===============================================================================
! VitRegex.sameTwiceToEnd - is this token the X+ of (X+)\1$ ?
!===============================================================================
! True when the token at pPos takes one character at a time, is all that its capturing group holds, and a
! backreference to that group and then the end of the text ($ without (?m), \Z or \z) come straight after the group.
! With n characters taken the match would end 2 * n characters after the start of the group, so the end of the text
! settles n, and tryMatch need not try the others.
!===============================================================================
vitRegex.sameTwiceToEnd Procedure(long pPos) !,bool
!===============================================================================
groupNo  long,auto
  code
  if pPos < 2 or pPos + 3 > records(self.patterns) or ~self.endFollows(pPos + 2) then return false.
  get(self.patterns, pPos)
  if self.patterns.quantMax = 1 or self.patterns.isLazy or self.patterns.isAtomic then return false.
  case val(self.patterns.tokenType)
  of 76                                                                            ! 'L': one character only
    if self.patterns.value._dataEnd <> 1 then return false.
  of 67 orof 68 orof 87 orof 83 orof 72 orof 73 orof 88 orof 89 orof 90 orof 65    ! C D W S H I X Y Z A
    ! one character each
  else
    return false
  end
  get(self.patterns, pPos + 2)                                                     ! the backreference: once, and not to a name that several groups have
  if self.patterns.tokenType <> 'R' or self.patterns.oneWay = 3 then return false.
  if self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 or self.patterns.isLazy or self.patterns.isAtomic then return false.
  groupNo = self.patterns.closeGroupID
  get(self.patterns, pPos + 1)                                                     ! the closing bracket of the group it means, which opens just before the token
  if self.patterns.tokenType <> 'G' or self.patterns.value._dataEnd <> 1 or self.patterns.linkIndex <> pPos - 1 then return false.
  if groupNo < 1 or self.patterns.closeGroupID <> groupNo then return false.
  if self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 or self.patterns.isLazy or self.patterns.isAtomic then return false.
  return true

!===============================================================================
! VitRegex.endFollows - does the end of the text come straight after this token?
!===============================================================================
! True when the token after the one at pPos is $ (without (?m)), \Z or \z.
!===============================================================================
vitRegex.endFollows Procedure(long pPos) !,bool
!===============================================================================
  code
  get(self.patterns, pPos + 1)
  if errorcode() then return false.
  case val(self.patterns.tokenType)
  of 69                                            ! 'E' $
    if ~self.patterns.tokenMultiLine then return true.
  of 74 orof 84                                    ! 'J' \Z, 'T' \z
    return true
  end
  return false

!===============================================================================
! VitRegex.analyseAltLists - lists of alternatives that each begin with a literal
!===============================================================================
! In a list such as error|warning|fatal|info or (?:cat|dog|cow|pig) every alternative begins with a literal that
! is compared once. At one place of the text only the alternatives whose literal begins
! with the character that stands there can match: each of the others fails at its first token, and a first
! token that fails changes nothing. So tryMatch need not try them, and a long list costs no more than a short one.
!   - The first token of each alternative gets altSame: the | before the next alternative of the list whose
!     literal begins with the same character (-1 when there is none).
!   - The first token of the first alternative gets altTab as well: the place in altTabs of a table of 256 longs,
!     for each character the first token of the first alternative that begins with it (0 = none does).
! A list of fewer than three alternatives is left as it is, and so is a list in which one alternative begins
! with something else: a class, a group, a repeated or optional token, or nothing at all.
! Under (?i) a literal is kept as its case keys (see foldLower), and two characters begin the same alternatives when
! they have the same key. A list in which only some alternatives are under (?i) is left as it is, and so is every
! list under (?i) in a code page where _memicmp and the case table do not agree (foldAgrees).
!===============================================================================
vitRegex.analyseAltLists Procedure()
!===============================================================================
x          long,auto
t          long,auto
bar        long,auto
n          long,auto
k          long,auto
folded     bool(false)              ! the list is compared without regard to case
first      long,dim(256),auto       ! for each character the first token of the first alternative that begins with it
firstText  string(1024),over(first)
last       long,dim(256),auto       ! ... and of the last one read so far
lastText   string(1024),over(last)
  code
  loop x = 0 to records(self.patterns) - 1 ! x: the token before a list - none, an opening bracket or the start of a lookaround
    if x
      get(self.patterns, x)
      if self.patterns.tokenType <> 'Q' and ~(self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '(') then cycle.
    end
    ! Does every alternative begin with a literal, and how many are there?
    n = 0
    t = x + 1
    loop
      get(self.patterns, t)
      if errorcode() or self.patterns.tokenType <> 'L' or self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 or |
         self.patterns.isLazy or self.patterns.isAtomic or self.patterns.value._dataEnd < 1
        n = 0                              ! (no token: the last alternative is empty)
        break
      end
      if ~n then folded = self.patterns.noCase.
      if self.patterns.noCase <> folded or (folded and ~foldAgrees)
        n = 0
        break
      end
      n += 1
      bar = self.patterns.altNext          ! the | that ends this alternative
      if ~bar then break.
      t = bar + 1
    end
    if n < 3 then cycle.
    ! The links and the table
    clear(firstText, -1)
    clear(lastText, -1)
    t = x + 1
    loop
      get(self.patterns, t)
      k   = val(self.patterns.value.valuePtr[1]) + 1
      bar = self.patterns.altNext
      self.patterns.altSame = -1           ! until a later alternative begins with the same character
      put(self.patterns)
      if last[k]
        get(self.patterns, last[k])
        self.patterns.altSame = t - 1      ! (the token before the first token of an alternative is its |)
        put(self.patterns)
      else
        first[k] = t
      end
      last[k] = t
      if ~bar then break.
      t = bar + 1
    end
    if folded                              ! every character that has the same case key begins the same alternatives
      loop k = 1 to 256
        t = val(foldLower[k]) + 1
        if t <> k then first[k] = first[t].
      end
    end
    get(self.patterns, x + 1)
    self.patterns.altTab = self.altTabs._dataEnd + 1
    put(self.patterns)
    self.altTabs.append(firstText)
  end

!===============================================================================
! VitRegex.analyseFirstCharSet - Calculate First Character Set
!===============================================================================
! Analyses the pattern to determine which characters can possibly START a match.
! Creates a bitmap of valid first characters for quick position filtering.
!
! We handle both top-level alternations like "cat|dog" and grouped like "(cat|dog)"
!
! ALGORITHM:
!   - Literals: Set bit for that character (and for every other case of it if noCase)
!   - Character classes: Copy the class bitmap
!   - Groups: Analyse first element (handle alternations by merging)
!   - Escape sequences: Set appropriate character ranges
!   - Anchors (^): Skip (zero-width)
!   - Optional elements: accumulate their first chars into the set *and*
!     continue scanning for the next token (mandatory or optional).  Only give
!     up on the optimisation if (a) we hit something too complex to analyse, or
!     (b) we exhaust all tokens without ever finding a mandatory one (meaning the
!     pattern can match empty string, so any position is a valid start).
!   - Top-level alternation: Merge first chars from ALL branches
!
! Token-type bitmap work is delegated to mergeTokenFirstChars() to avoid
! code duplication across the four distinct structural paths.
!
! EXAMPLES of the optional-prefix enhancement:
!   a?b         -> firstCharSet = {a, b}    (was: no optimisation)
!   \w?\d       -> firstCharSet = {\w, \d}  (was: no optimisation)
!   [a-z]?foo   -> firstCharSet = {a-z, f}  (was: no optimisation)
!   a?b?c       -> firstCharSet = {a, b, c} (was: no optimisation)
!   (?:foo)?bar -> firstCharSet = {f, b}    (was: no optimisation)
!   a?b?c?      -> no optimisation (all optional, pattern matches empty string)
!
!===============================================================================
vitRegex.analyseFirstCharSet Procedure()
!===============================================================================
x               long,auto
y               long,auto
z               long,auto
closingPos      long,auto
tmpBitmap       string(32),auto
tmpLongs        long,dim(8),over(tmpBitmap)
mergedBitmap    string(32),auto
mergedLongs     long,dim(8),over(mergedBitmap)
branchStart     long,auto
tokenPos        long,auto
foundChar       bool,auto
groupIsOptional bool,auto ! tracks whether the current group is optional
  code
  clear(self.firstCharSet,-1)
  clear(tmpBitmap,-1)
  self.hasFirstCharSet = false

  if records(self.patterns) = 0 then return.

  !-----------------------------------------------------------------------------
  ! CHECK FOR TOP-LEVEL ALTERNATION: cat|dog|fish
  !-----------------------------------------------------------------------------
  if self.scanForAlternation(1)
    !---------------------------------------------------------------------------
    ! TOP-LEVEL ALTERNATION: Merge first chars from all branches
    !---------------------------------------------------------------------------

    clear(mergedBitmap,-1)
    branchStart = 1

    ! Process each top-level alternation branch
    loop
      !-------------------------------------------------------------------------
      ! Find first MATCHABLE character in this branch.
      ! CHANGED: we no longer give up when the first consuming token is optional.
      ! Instead we OR its first chars into tmpBitmap and keep scanning until we
      ! find a mandatory token (foundChar=true) or exhaust the branch.
      !-------------------------------------------------------------------------
      foundChar = false
      tokenPos  = branchStart
      clear(tmpBitmap,-1)                                                                ! clear accumulator for this branch

      loop while tokenPos <= records(self.patterns)
        get(self.patterns, tokenPos)

        ! Stop if we hit a top-level alternation marker
        if self.patterns.tokenType = 'O'
          break                                                                          ! End of this branch
        end

        z = val(self.patterns.tokenType)
        if band(val(zeroWidthTokenBitmap[bshift(z, -3) + 1]), bshift(1, band(z, 7)))
          tokenPos += 1
          cycle                                                                          ! ZERO-WIDTH TOKENS: skip over these as don't consume characters, so keep looking
        end

        if z = 81                                                                        ! 'Q' - assertion, skip entire body using linkIndex
          if self.patterns.linkIndex > tokenPos
            tokenPos = self.patterns.linkIndex + 1
          else
            tokenPos += 1
          end
          cycle
        end

        !-----------------------------------------------------------------------
        ! CHANGED for vers 1.17: Optional consuming token.
        ! Previously: return immediately (no optimisation).
        ! Now: OR its first chars into tmpBitmap and keep scanning.
        !      foundChar stays false until a MANDATORY token is found.
        ! Note: opening 'G(' always has quantMin=1; optional groups are caught
        !       inside the 'G' handler below via the closing-bracket quantifier.
        !-----------------------------------------------------------------------
        if self.patterns.quantMin = 0
          if ~self.mergeTokenFirstChars(tmpBitmap)
            return                   ! Cannot determine first chars: bail
          end
          tokenPos += 1
          cycle                      ! foundChar stays false - not yet mandatory
        end
        ! --- if we reach here, quantMin >= 1 (mandatory token) ---

        !-----------------------------------------------------------------------
        ! 'G' - GROUP (opening bracket) as first (or next) mandatory token
        !-----------------------------------------------------------------------
        if val(self.patterns.tokenType) = 71 and                                         |
           self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '('

          closingPos = self.patterns.linkIndex
          if closingPos <= tokenPos then return.                                         ! safety check

          ! check closing-bracket quantifier to see if optional
          get(self.patterns, closingPos)
          if self.patterns.quantMin = 0
            groupIsOptional = true                                                       ! true for (...)? or (...)*  etc.
          else
            groupIsOptional = false
          end

          if self.scanForAlternation(tokenPos + 1, closingPos - 1)
            !-------------------------------------------------------------------
            ! ALTERNATING GROUP: e.g. (cat|\d+) as first/next token of branch
            ! Walk each inner branch, OR its first chars into tmpBitmap.
            !-------------------------------------------------------------------
            x = tokenPos + 1                                                             ! first token inside group
            loop                                                                         ! inner branch loop
              loop                                                                       ! advance past zero-width tokens inside branch
                get(self.patterns, x)

                if x >= closingPos or self.patterns.tokenType = 'O' then return.

                z = val(self.patterns.tokenType)

                if band(val(zeroWidthTokenBitmap[bshift(z, -3) + 1]), bshift(1, band(z, 7)))
                  ! zero-width - skip
                  x += 1
                  cycle
                end

                if z = 81                                                                ! Q - assertion, skip body
                  if self.patterns.linkIndex > x
                    x = self.patterns.linkIndex + 1
                  else
                    x += 1
                  end
                  cycle
                end

                if self.patterns.quantMin = 0 then return.                               ! optional inside inner branch: too complex

                ! OR this inner branch's first chars into tmpBitmap
                if ~self.mergeTokenFirstChars(tmpBitmap)
                  return                                                                 ! too complex
                end

                break                                                                    ! done with this inner branch
              end                                                                        ! end inner zero-width loop

              ! Find next inner alternation
              x = self.getNextAlt(x, closingPos)
              if x = 0 or x >= closingPos then break.
              x += 1                                                                     ! skip past | to next inner branch
            end                                                                          ! end inner branch loop

          else
            !-------------------------------------------------------------------
            ! NON-ALTERNATING GROUP: e.g. (\d+) as first/next token of branch
            ! Walk forward past zero-width tokens to find first consuming token.
            !-------------------------------------------------------------------
            x = tokenPos + 1                                                             ! first token inside group
            loop
              get(self.patterns, x)

              if x >= closingPos or self.patterns.tokenType = 'O' then return.

              z = val(self.patterns.tokenType)

              if band(val(zeroWidthTokenBitmap[bshift(z, -3) + 1]), bshift(1, band(z, 7)))
                ! zero-width - skip
                x += 1
                cycle
              end

              if z = 81                                                                  ! Q - assertion, skip body
                if self.patterns.linkIndex > x
                  x = self.patterns.linkIndex + 1
                else
                  x += 1
                end
                cycle
              end

              if self.patterns.quantMin = 0 then return.                                 ! optional first token inside: too complex

              ! OR this token's first chars into tmpBitmap
              if ~self.mergeTokenFirstChars(tmpBitmap)
                return                                                                   ! too complex
              end

              break                                                                      ! done - found first consuming token
            end                                                                          ! end zero-width skip loop
          end                                                                            ! end if scanForAlternation (alternating vs non-alternating group)

          ! CHANGED v117: if the group itself is optional, advance past it and continue
          !               scanning for the mandatory token; otherwise we are done.
          if groupIsOptional
            tokenPos = closingPos + 1                                                    ! skip optional group, outer loop continues
            cycle                                                                        ! foundChar stays false
          else
            foundChar = true
            break                                                                        ! mandatory group found: done with this branch
          end

        !-----------------------------------------------------------------------
        ! All other mandatory consuming tokens - delegate entirely to helper
        !-----------------------------------------------------------------------
        else
          if ~self.mergeTokenFirstChars(tmpBitmap)
            return                                                                       ! Can't optimise
          end
          foundChar = true
          break
        end

      end                                                                                ! end find-first-consuming-token loop

      !-------------------------------------------------------------------------
      ! Validate that we found a MANDATORY first character for this branch.
      ! If foundChar is false, the branch has no mandatory token (can match
      ! empty string), so firstCharSet cannot skip any position.
      !-------------------------------------------------------------------------
      if ~foundChar
        return                                                                           ! Can't optimise if any branch is ambiguous
      end

      !-------------------------------------------------------------------------
      ! Merge this branch's accumulated tmpBitmap into mergedBitmap
      !-------------------------------------------------------------------------
      loop y = 1 to 8
        mergedLongs[y] = bor(mergedLongs[y], tmpLongs[y])
      end
      clear(tmpBitmap,-1)                                                                ! reset for next branch

      !-------------------------------------------------------------------------
      ! Find next top-level alternation
      !-------------------------------------------------------------------------
      x = self.getNextAlt(branchStart, records(self.patterns))
      if x = 0
        break                                                                            ! No more branches - we're done
      end

      branchStart = x + 1                                                                ! Start of next branch (position after the |)
    end                                                                                  ! end outer branch loop

    ! Set the merged bitmap and we're done
    self.firstCharSet = mergedBitmap
    self.hasFirstCharSet = true

    return
  end

  !-----------------------------------------------------------------------------
  ! NO TOP-LEVEL ALTERNATION - Process single branch
  !
  ! CHANGED V117: Restructured from a single first-token check into a tokenPos loop
  ! that accumulates optional-token first-chars and stops on the first mandatory
  ! token.  Behaviour for purely optional patterns (e.g. a?b?c?) is unchanged:
  ! we do not set hasFirstCharSet if no mandatory token is ever reached.
  !
  ! The firstCharSet for a pattern like a?b is now {a, b}: previously it was
  ! unset (the old code returned on the optional 'a' before seeing 'b').
  !
  ! Zero-width tokens (^, $, \b, \B, \K, assertions ...) are stepped over. For a
  ! pattern that starts with \A, \G or a ^ that is not multiline the set is not
  ! used: findPos handles those before the exhaustive search loop.
  !-----------------------------------------------------------------------------
  clear(mergedBitmap,-1)
  foundChar = false
  tokenPos  = 1

  loop while tokenPos <= records(self.patterns)
    get(self.patterns, tokenPos)

    !---------------------------------------------------------------------------
    ! ZERO-WIDTH ANCHORS and ASSERTIONS at any point in the scan: step over them.
    ! They take no character, so the token after them is tried at the same place
    ! of the text. They can only refuse a place, never add one, so the set still
    ! holds every character a match attempt can begin with.
    !---------------------------------------------------------------------------
    z = val(self.patterns.tokenType)
    if band(val(zeroWidthTokenBitmap[bshift(z, -3) + 1]), bshift(1, band(z, 7)))
      tokenPos += 1
      cycle
    end
    if z = 81                                                                            ! 'Q' - assertion, skip entire body
      if self.patterns.linkIndex <= tokenPos then return.                                ! safety check
      tokenPos = self.patterns.linkIndex + 1
      cycle
    end

    !---------------------------------------------------------------------------
    ! 'G' - GROUP (opening bracket)
    ! Note: opening bracket always has quantMin=1; optionality is on the closing bracket.
    !---------------------------------------------------------------------------
    if val(self.patterns.tokenType) = 71                                                 ! 'G'
      if self.patterns.value._DataEnd <> 1 or self.patterns.value.valuePtr[1] <> '(' then return.

      closingPos = self.patterns.linkIndex
      if closingPos <= tokenPos then return.

      ! save optionality flag from closing bracket
      get(self.patterns, closingPos)
      if self.patterns.quantMin = 0
        groupIsOptional = true
      else
        groupIsOptional = false
      end

      ! Check if group contains alternation
      if self.scanForAlternation(tokenPos + 1, closingPos - 1)
        !-----------------------------------------------------------------------
        ! ALTERNATING GROUP: Merge first chars from all inner branches
        !-----------------------------------------------------------------------
        x = tokenPos + 1                                                                 ! Start after opening (
        loop                                                                             ! branch loop - one iteration per alternation branch
          loop                                                                           ! advance past zero-width tokens
            get(self.patterns, x)

            ! Hit alternation marker or closing bracket before finding a consuming
            ! token: this branch has no pinnable first character so abort entirely
            if x >= closingPos or self.patterns.tokenType = 'O' then return.

            z = val(self.patterns.tokenType)

            if band(val(zeroWidthTokenBitmap[bshift(z, -3) + 1]), bshift(1, band(z, 7)))
              ! zero-width - skip
              x += 1
              cycle
            end

            if z = 81                                                                    ! Q - assertion, skip entire body
              if self.patterns.linkIndex > x
                x = self.patterns.linkIndex + 1
              else
                x += 1
              end
              cycle                                                                      ! cycles inner loop
            end

            ! Optional consuming token inside inner branch: too complex
            if self.patterns.quantMin = 0 then return.

            !-------------------------------------------------------------------
            ! OR this branch's first chars into tmpBitmap, then fold into mergedBitmap
            !-------------------------------------------------------------------
            clear(tmpBitmap,-1)
            if ~self.mergeTokenFirstChars(tmpBitmap)
              return                                                                     ! nested group, backreference etc - too complex
            end
            loop y = 1 to 8
              mergedLongs[y] = bor(mergedLongs[y], tmpLongs[y])
            end

            break                                                                        ! first consuming token processed - break inner loop
          end                                                                            ! end inner loop

          ! Successfully processed this branch - find the next alternation
          x = self.getNextAlt(x, closingPos)
          if x = 0 or x >= closingPos then break.
          x += 1                                                                         ! skip past the | to start of next branch
        end                                                                              ! end Branch Loop

      else
        !-----------------------------------------------------------------------
        ! NON-ALTERNATING GROUP: analyse first consuming token inside group.
        ! Walk forward from tokenPos+1 past any zero-width tokens.
        !-----------------------------------------------------------------------
        x = tokenPos + 1                                                                 ! first token inside group (tokenPos is the '(')
        loop while x < closingPos
          get(self.patterns, x)

          z = val(self.patterns.tokenType)

          if band(val(zeroWidthTokenBitmap[bshift(z, -3) + 1]), bshift(1, band(z, 7)))
            x += 1
            cycle                                                                        ! ZERO-WIDTH TOKENS: skip over these
          end

          If z = 81                                                                      ! Q - assertion, skip entire body
            if self.patterns.linkIndex > x
              x = self.patterns.linkIndex + 1
            else
              x += 1
            end
            cycle
          end

          ! Optional first token inside non-alternating group: too complex
          if self.patterns.quantMin = 0 then return.

          ! OR this token's first chars into tmpBitmap then fold into mergedBitmap
          clear(tmpBitmap,-1)
          if ~self.mergeTokenFirstChars(tmpBitmap)
            return                                                                       ! nested group, backreference etc - too complex
          end
          loop y = 1 to 8
            mergedLongs[y] = bor(mergedLongs[y], tmpLongs[y])
          end

          break                                                                          ! only need the first token
        end
        if x >= closingPos                                                               ! nothing inside consumes a character (as in () or (\b)):
          tokenPos = closingPos + 1                                                      ! the group matches empty, so the first character comes after it
          cycle
        end
      end

      ! if this group is optional, advance past it and keep scanning;
      ! if mandatory, we have a complete set and can return.
      if groupIsOptional
        tokenPos = closingPos + 1                                                        ! skip optional group; loop continues
        cycle                                                                            ! foundChar stays false - not yet mandatory
      end

      foundChar = true
      self.firstCharSet = mergedBitmap
      self.hasFirstCharSet = true
      return
    end                                                                                  ! end 'G' group handler

    !---------------------------------------------------------------------------
    ! ALL OTHER TOKENS (L, C, D, W, S, H, I, X, Y, Z, U, A)
    ! Delegate to helper; OR result into mergedBitmap.
    ! Then decide: mandatory ? done; optional ? keep scanning.
    !---------------------------------------------------------------------------
    clear(tmpBitmap,-1)
    if ~self.mergeTokenFirstChars(tmpBitmap)
      return                                                                             ! too complex to analyse
    end
    loop y = 1 to 8
      mergedLongs[y] = bor(mergedLongs[y], tmpLongs[y])
    end

    if self.patterns.quantMin >= 1
      ! Mandatory token: first-char set is complete
      foundChar = true
      self.firstCharSet = mergedBitmap
      self.hasFirstCharSet = true
      return
    end

    ! Optional token - keep scanning for the mandatory anchor
    tokenPos += 1
    ! foundChar remains false until a mandatory token is reached

  end                                                                                    ! end tokenPos loop

  ! We reached end of pattern without finding a mandatory token.
  ! The pattern can match empty string, so every position is a valid start:
  ! do *not& set hasFirstCharSet (leave it false so the optimisation is not used).
  return

!===============================================================================
! VitRegex.firstChars - the characters that a match of tokens pFrom to pTo can begin with
!===============================================================================
! ORs into pSet (a set of 256 bits) every character that a match of the tokens pFrom to pTo can begin with,
! whichever alternative is taken. A group is followed into its contents, to any depth, so ((a|b)c) and
! (?:(?:Mon|Tues)day|Sunday) are known. Anchors, \b, \K and lookarounds take no character and can only refuse
! a place, never add one, so they are stepped over. A token or group that may be absent adds its characters,
! and the walk goes on with what follows it.
! Returns 1 when every alternative must take a character: the set is complete,
!         2 when the tokens can match without taking a character: what follows them counts as well,
!         0 when the set cannot be told (a backreference comes before the first character).
! pLevel counts the groups inside groups: past 200 the answer is 0.
! The patterns queue is NOT left on the record it was on.
!===============================================================================
vitRegex.firstChars Procedure(long pFrom, long pTo, *string pSet, long pLevel) !, long
!===============================================================================
x       long,auto
z       long,auto
link    long,auto
answer  long,auto
takes   bool,auto
  code
  if pLevel > 200 then return 0.
  answer = 1
  x = pFrom
  loop                                                                             ! one alternative at a time
    takes = false
    loop while x <= pTo
      get(self.patterns, x)
      z = val(self.patterns.tokenType)
      if z = 79 then break.                                                        ! 'O': the alternative ends here
      if band(val(zeroWidthTokenBitmap[bshift(z, -3) + 1]), bshift(1, band(z, 7))) ! an anchor, \b and the like
        x += 1
        cycle
      end
      case z
      of 81 orof 71                                                                ! 'Q' a lookaround, 'G' a bracket
        link = self.patterns.linkIndex
        if link <= x or link > pTo then return 0.
        if z = 81
          x = link + 1                                                             ! the lookaround takes no character
          cycle
        end
        if self.patterns.value._dataEnd <> 1 or self.patterns.value.valuePtr[1] <> '(' then return 0.
        z = self.firstChars(x + 1, link - 1, pSet, pLevel + 1)                     ! what the group can begin with
        if z = 0 then return 0.
        get(self.patterns, link)                                                   ! the count is on the closing bracket
        if z = 1 and self.patterns.quantMin >= 1
          takes = true                                                             ! the group is there and takes a character
          break
        end
        x = link + 1                                                               ! the group may be absent or empty: on to what follows it
        cycle
      end
      if ~self.mergeTokenFirstChars(pSet) then return 0.                           ! a backreference: not known
      if self.patterns.quantMin >= 1
        takes = true
        break
      end
      x += 1                                                                       ! the token may be absent: on to the next one
    end
    if ~takes then answer = 2.
    loop while x <= pTo                                                            ! on to the next alternative of this level
      get(self.patterns, x)
      case val(self.patterns.tokenType)
      of 79
        break
      of 71 orof 81                                                                ! (a group or lookaround is passed over)
        if self.patterns.linkIndex > x then x = self.patterns.linkIndex.
      end
      x += 1
    end
    if x > pTo then break.
    x += 1
  end
  return answer

!===============================================================================
! VitRegex.lookbehindCharSet - the characters that the contents of a lookbehind can hold
!===============================================================================
! Tokens pStart to pEnd. A character outside this set cannot be a part of the text
! the lookbehind matches, so tryMatch looks no further back than such a character.
! All 256 characters when there is a backreference (its text is not known here).
!===============================================================================
vitRegex.lookbehindCharSet Procedure(long pStart, long pEnd, *string pTarget)
!===============================================================================
tok  long,auto
y    long,auto
  code
  clear(pTarget, -1)
  tok = pStart
  loop while tok <= pEnd
    get(self.patterns, tok)
    case val(self.patterns.tokenType)
    of   81                                 ! 'Q' - a lookaround takes no characters: past its contents
      tok = self.patterns.linkIndex
    of   71 orof 79                         ! 'G' orof 'O' - ( ) | : the tokens inside follow
    of   78 orof 69 orof 66 orof 86 orof 75 | ! 'N' 'E' 'B' 'V' 'K' - positions take no characters
    orof 80 orof 84 orof 74 orof 70         ! 'P' 'T' 'J' 'F'
    of   76                                 ! 'L' - every character of the literal
      loop y = 1 to self.patterns.value._dataEnd
        vrAddChar(pTarget, val(self.patterns.value.valuePtr[y]), self.patterns.noCase)
      end
    else
      if ~self.mergeTokenFirstChars(pTarget)
        clear(pTarget, 1)
        return
      end
    end
    tok += 1
  end

!===============================================================================
! VitRegex.lookbehindLastSet - the characters that the contents of a lookbehind can end with
!===============================================================================
! Adds to pTarget the characters that tokens pStart to pEnd can end with. Walks from
! the end to the start: a token that can be absent adds its characters, and the one
! before it is looked at as well.
! RETURNS 0 = not known, 1 = known, 2 = the tokens can match an empty text
!===============================================================================
vitRegex.lookbehindLastSet Procedure(long pStart, long pEnd, *string pTarget)
!===============================================================================
tok       long,auto
openTok   long,auto
canSkip   bool,auto
wanted    bool(true)  ! the last character of this alternative is still to be found
canEmpty  bool(false)
  code
  tok = pEnd
  loop while tok >= pStart
    get(self.patterns, tok)
    canSkip = choose(self.patterns.quantMin = 0)
    case val(self.patterns.tokenType)
    of 79                                   ! 'O' - the alternative before this | starts
      if wanted then canEmpty = true.
      wanted = true
    of 71                                   ! 'G' - a ) : the group or lookaround it closes
      openTok = self.patterns.linkIndex
      if openTok < pStart or openTok >= tok then return 0.
      get(self.patterns, openTok)
      if self.patterns.tokenType = 'G' and wanted
        case self.lookbehindLastSet(openTok + 1, tok - 1, pTarget)
        of 0
          return 0
        of 1
          if ~canSkip then wanted = false.
        end
      end
      tok = openTok
    of   78 orof 69 orof 66 orof 86 orof 75 | ! 'N' 'E' 'B' 'V' 'K' - positions take no characters
    orof 80 orof 84 orof 74 orof 70         ! 'P' 'T' 'J' 'F'
    else
      if wanted
        if self.patterns.tokenType = 'L'
          vrAddChar(pTarget, val(self.patterns.value.valuePtr[self.patterns.value._dataEnd]), self.patterns.noCase)
        elsif ~self.mergeTokenFirstChars(pTarget)
          return 0
        end
        if ~canSkip then wanted = false.
      end
    end
    tok -= 1
  end
  return choose(wanted or canEmpty, 2, 1)

!===============================================================================
! VitRegex.lookbehindFirstSet - the characters that the contents of a lookbehind can start with
!===============================================================================
! Adds to pTarget the characters that a text matched by tokens pStart to pEnd can start
! with. Walks from the start to the end: a token that can be absent adds its characters,
! and the one after it is looked at as well. A text that is not empty always starts with
! one of them, also when the tokens can match an empty text.
! RETURNS 0 = not known, 1 = known, 2 = known, and the tokens can match an empty text
!===============================================================================
vitRegex.lookbehindFirstSet Procedure(long pStart, long pEnd, *string pTarget)
!===============================================================================
tok       long,auto
closeTok  long,auto
canSkip   bool,auto
wanted    bool(true)  ! the first character of this alternative is still to be found
canEmpty  bool(false)
  code
  tok = pStart
  loop while tok <= pEnd
    get(self.patterns, tok)
    case val(self.patterns.tokenType)
    of 79                                   ! 'O' - the alternative after this | starts
      if wanted then canEmpty = true.
      wanted = true
    of 81                                   ! 'Q' - a lookaround takes no characters: past its contents
      if self.patterns.linkIndex <= tok or self.patterns.linkIndex > pEnd then return 0.
      tok = self.patterns.linkIndex
    of 71                                   ! 'G' - a ( : the group it opens
      closeTok = self.patterns.linkIndex
      if closeTok <= tok or closeTok > pEnd then return 0.
      if wanted
        get(self.patterns, closeTok)        ! (the quantifier of a group is on its closing bracket)
        canSkip = choose(self.patterns.quantMin = 0)
        case self.lookbehindFirstSet(tok + 1, closeTok - 1, pTarget)
        of 0
          return 0
        of 1
          if ~canSkip then wanted = false.
        end
      end
      tok = closeTok
    of   78 orof 69 orof 66 orof 86 orof 75          | ! 'N' 'E' 'B' 'V' 'K' - positions take no characters
    orof 80 orof 84 orof 74 orof 70                  ! 'P' 'T' 'J' 'F'
    else
      if wanted
        canSkip = choose(self.patterns.quantMin = 0)
        if ~self.mergeTokenFirstChars(pTarget) then return 0.
        if ~canSkip then wanted = false.
      end
    end
    tok += 1
  end
  return choose(wanted or canEmpty, 2, 1)

!===============================================================================
! VitRegex.lookbehindFirstCount - the first token of a lookbehind needs only its least count
!===============================================================================
! For the lookbehind that opens at token pOpen and closes at pClose. When the contents, or one of their
! alternatives, begin with a token of one character whose count may vary (\w+ in (?<=\w+=), .* in (?<=.*:)),
! that token is given its least count and no more: (?<=\w+=) becomes (?<=\w=), and (?<=.*:) becomes (?<=:).
! The answer is the same. tryMatch tries the starts of a lookbehind from the nearest one back. Say the contents
! match from a start s with k characters in that token, k above the least count m. Then they also match from
! s + k - m with m characters in it: the token reads the last m of the same characters and everything after it
! reads what it read. That start is nearer, so it was tried first, and it is among the starts that are tried:
! every character from there on is one the contents hold, the one there is one they start with, and the match
! is not shorter than the shortest. So the first start that matches only matches with the least count, the
! other counts tried there fail and leave nothing behind, and what is found, with its captures, is what is
! found without them. What the tokens after it can match does not depend on where the start was, except
! through a backreference, so a lookbehind that holds one is left alone. Opening brackets of groups that are
! there exactly once may stand before the token. A possessive token is left alone: it never gives back.
! A group at the start whose count may vary is treated in the same way, with its repetitions in the place of
! the characters: the nearer start is where the last m repetitions began. (..)+ becomes (..), (..){2,} becomes
! (..){2}, and (..)* becomes (..)? as the matcher has no group that is there no times (in the same way (..)*?
! becomes (..)??): at the first start that matches, that one repetition fails and the group is left out.
! This needs a repetition that reads at least one character: an empty one does not move the start, so a group
! whose contents can match nothing is left alone.
! The patterns queue is NOT left on the record it was on.
!===============================================================================
vitRegex.lookbehindFirstCount Procedure(long pOpen, long pClose)
!===============================================================================
x      long,auto
y      long,auto
link   long,auto
shut   long,auto
least  long,auto
most   long,auto
  code
  loop x = pOpen + 1 to pClose - 1
    get(self.patterns, x)
    if val(self.patterns.tokenType) = 82 then return.                               ! 'R' a backreference
  end
  get(self.patterns, pOpen)
  x = pOpen
  loop                                                                              ! x: the lookbehind's opening token, then each | of its own level
    link = self.patterns.nextAltIndex
    y = x + 1
    loop while y < pClose                                                           ! past the opening brackets of groups that are there exactly once
      get(self.patterns, y)
      if val(self.patterns.tokenType) <> 71 or self.patterns.value._dataEnd <> 1 then break.
      if self.patterns.value.valuePtr[1] <> '(' or self.patterns.isAtomic or self.patterns.linkIndex <= y then y = pClose ; break.
      shut = self.patterns.linkIndex                                                ! (a field of the queue as the second argument would be a read by key)
      get(self.patterns, shut)
      if self.patterns.isAtomic then y = pClose ; break.
      if self.patterns.quantMin <> self.patterns.quantMax                           ! a group that may repeat: the same holds for its repetitions,
        self.analyseSubPatternLengths(y + 1, shut - 1, least, most)                 ! when one repetition cannot be empty
        get(self.patterns, shut)
        if least < 1 then y = pClose ; break.
        self.patterns.quantMax = choose(self.patterns.quantMin = 0, 1, self.patterns.quantMin)
        if self.patterns.quantMin > 0 then self.patterns.isLazy = false.            ! (one that may be left out stays lazy: "none" is still tried first)
        put(self.patterns)
      end
      if self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 or self.patterns.isLazy then y = pClose ; break.
      y += 1
    end
    if y < pClose
      get(self.patterns, y)
      case val(self.patterns.tokenType)
      of 76 orof 67 orof 68 orof 87 orof 83 orof 72 orof 73 orof 88 orof 89 orof 90 orof 65 ! a token of one character (a literal: when it is one character long)
        if self.patterns.quantMin <> self.patterns.quantMax and ~self.patterns.isAtomic and |
           (val(self.patterns.tokenType) <> 76 or self.patterns.value._dataEnd = 1)
          self.patterns.quantMax = self.patterns.quantMin
          self.patterns.isLazy   = false
          put(self.patterns)
        end
      end
    end
    if link <= x or link >= pClose then break.
    x = link
    get(self.patterns, x)
  end

!===============================================================================
! VitRegex.lookbehindSets - the table of the three character sets of a lookbehind
!===============================================================================
! For the lookbehind that opens at token pOpen and closes at pClose. One byte for each
! of the 256 characters is added to lbSets, and the place is kept on the opening token:
!   1 = the contents can hold the character    (every character when that is not known)
!   2 = the contents can start with it         (the same)
!   4 = the contents can end with it           (the same, and when the contents can be empty)
!   8, 16, 32, 64, 128 = it can be their 2nd, 3rd, 4th, 5th, 6th last character. These are known when the
!       contents end with tokens that each read one character a fixed number of times, as == in (?<=\w+==):
!       every match ends with them, so its last characters are theirs. One more byte after the 256 says up
!       to which of them the sets are known (0 when none is, else 2 to 6).
! A last byte says where the contents can start: 1 = at the first character of the text only (every alternative of
!       their own level begins with ^ outside multiline mode or with \A), 2 = there or after a line break only (each
!       begins with one of those or with a multiline ^), 0 = anywhere.
! tryMatch reads the table in lbSets directly, so it needs no read of the pattern queue.
!===============================================================================
vitRegex.lookbehindSets Procedure(long pOpen, long pClose)
!===============================================================================
holdSet   string(32),auto
firstSet  string(32),auto
lastSet   string(32),auto
tailSet   string(32),auto
tblPos    long,auto
bitVal    long,auto
x         long,auto
y         long,auto
tok       long,auto
tail      long,auto ! how many of the last characters are known so far
n         long,auto
  code
  self.lookbehindCharSet(pOpen + 1, pClose - 1, holdSet)
  clear(firstSet, -1)
  if ~self.lookbehindFirstSet(pOpen + 1, pClose - 1, firstSet) then clear(firstSet, 1).
  clear(lastSet, -1)
  if self.lookbehindLastSet(pOpen + 1, pClose - 1, lastSet) <> 1 then clear(lastSet, 1).
  tblPos = self.lbSets._dataEnd
  self.lbSets.setLength(tblPos + 258)
  loop x = 0 to 255
    bitVal = bshift(1, band(x, 7))
    y = 0
    if band(val(holdSet[bshift(x, -3) + 1]), bitVal)  then y += 1.
    if band(val(firstSet[bshift(x, -3) + 1]), bitVal) then y += 2.
    if band(val(lastSet[bshift(x, -3) + 1]), bitVal)  then y += 4.
    self.lbSets.valuePtr[tblPos + x + 1] = chr(y + 248)                                ! (the five others: any character, until known)
  end
  ! The tokens at the end, last first, while each reads one character a fixed number of times
  tail = 0
  get(self.patterns, pOpen)
  tok = choose(self.patterns.nextAltIndex = 0, pClose - 1, pOpen)                      ! (with alternatives the last characters are not those of one token)
  loop while tok > pOpen and tail < 6
    get(self.patterns, tok)
    if self.patterns.quantMin <> self.patterns.quantMax or self.patterns.quantMin < 1 then break.
    case val(self.patterns.tokenType)
    of 67 orof 68 orof 87 orof 83 orof 72 orof 73 orof 88 orof 89 orof 90 orof 65
      n = 1
    of 76                                                                              ! a literal: its characters, last first
      n = self.patterns.value._dataEnd
      if n < 1 then break.
    else
      break
    end
    loop y = 1 to n * self.patterns.quantMin
      if tail >= 6 then break.
      tail += 1
      if tail = 1 then cycle.                                                          ! (the last character has its set already)
      clear(tailSet, -1)
      if val(self.patterns.tokenType) = 76
        x = val(self.patterns.value.valuePtr[n - (y - 1) % n])
        if self.patterns.noCase                                                        ! (the literal is kept in lower case: every character that folds to it)
          loop bitVal = 0 to 255
            if val(foldLower[bitVal + 1]) = val(foldLower[x + 1]) then tailSet[bshift(bitVal, -3) + 1] = chr(bor(val(tailSet[bshift(bitVal, -3) + 1]), bshift(1, band(bitVal, 7)))).
          end
        else
          tailSet[bshift(x, -3) + 1] = chr(bor(val(tailSet[bshift(x, -3) + 1]), bshift(1, band(x, 7))))
        end
      elsif ~self.mergeTokenFirstChars(tailSet)
        clear(tailSet, 1)
      end
      loop x = 0 to 255
        if ~band(val(tailSet[bshift(x, -3) + 1]), bshift(1, band(x, 7)))
          self.lbSets.valuePtr[tblPos + x + 1] = chr(band(val(self.lbSets.valuePtr[tblPos + x + 1]), 255 - bshift(4, tail - 1)))
        end
      end
    end
    tok -= 1
  end
  self.lbSets.valuePtr[tblPos + 257] = chr(choose(tail < 2, 0, tail))
  ! Where the contents can start: the first token of every alternative of their own level
  n = 1
  get(self.patterns, pOpen)
  tok = pOpen
  loop                                                                                 ! tok: the opening token, then each | of its own level
    x = self.patterns.nextAltIndex
    if tok + 1 >= pClose then n = 0 ; break.                                           ! an empty alternative starts anywhere
    get(self.patterns, tok + 1)
    if self.patterns.quantMin < 1 then n = 0 ; break.
    case val(self.patterns.tokenType)
    of 80                                                                              ! 'P' \A - at the first character only
    of 78                                                                              ! 'N' ^ - the same, or in multiline mode after a line break too
      if self.patterns.tokenMultiLine then n = 2.
    else
      n = 0
      break
    end
    if x <= tok or x >= pClose then break.
    tok = x
    get(self.patterns, tok)
  end
  self.lbSets.valuePtr[tblPos + 258] = chr(n)
  get(self.patterns, pOpen)
  self.patterns.setsAt = tblPos + 1
  put(self.patterns)

vitRegex.analyseSubPatternLengths Procedure(long pStart, long pEnd, *long pMin, *long pMax)
curIdx      long,auto
branchMin   long(0)
branchMax   long(0)
finalMin    long(-1) ! Sentinel: -1 means "not yet set by any branch".
                     ! Safe because the early-return on pStart > pEnd guarantees
                     ! the main loop runs at least once, so finalMin is always
                     ! written by the "final pass" block before being assigned to pMin.
                     ! The only path where finalMin stays -1 is the pStart > pEnd
                     ! early-return, which sets pMin = 0 directly and never reaches
                     ! the final pass.
finalMax    long(0)
nodeMin     long,auto
nodeMax     long,auto
subMin      long,auto
subMax      long,auto
closingIdx  long,auto
  code
  pMin = 0
  pMax = 0
  if pStart > pEnd then return.
  curIdx = pStart
  loop while curIdx <= pEnd
    get(self.patterns, curIdx)

    ! Handle Alternation
    if self.patterns.tokenType = 'O'
      if finalMin = -1 or branchMin < finalMin
        finalMin = branchMin
      end
      if branchMax = -1 or finalMax = -1
        finalMax = -1
      elsif branchMax > finalMax
        finalMax = branchMax
      end
      branchMin = 0
      branchMax = 0
      curIdx += 1
      cycle
    end

    nodeMin = 0
    nodeMax = 0

    case val(self.patterns.tokenType)
    of 71                                              ! '(' - Open Group
      ! Save closing bracket position BEFORE recursive call changes queue position
      closingIdx = self.patterns.linkIndex             ! Position of matching ')'

      ! Recursively analyse the group's contents (tokens between the brackets)
      self.analyseSubPatternLengths(curIdx + 1, closingIdx - 1, subMin, subMax)

      ! Read quantifiers from the CLOSING bracket
      ! note: quantifiers live on the closing bracket, *not* the opening bracket.
      ! The opening bracket always has default quantMin=1, quantMax=1.
      get(self.patterns, closingIdx)

      ! Apply the group's quantifier to the contents' length
      nodeMin = vrAddLen(0, subMin, self.patterns.quantMin)
      if self.patterns.quantMax = -1 or subMax = -1
        nodeMax = -1
      else
        nodeMax = vrAddLen(0, subMax, self.patterns.quantMax)
      end
      curIdx = closingIdx                                  ! Jump past to the closing ')'

    of 81                                                  ! 'Q' - Assertion (Lookaround)
      ! Assertions themselves are zero-width
      nodeMin = 0
      nodeMax = 0
      curIdx = self.patterns.linkIndex

    of 76                                                  ! 'L' - Literal
      nodeMin = vrAddLen(0, self.patterns.quantMin, self.patterns.value._dataEnd)
      if self.patterns.quantMax = -1
        nodeMax = -1
      else
        nodeMax = vrAddLen(0, self.patterns.quantMax, self.patterns.value._dataEnd)
      end

    of 67                                                  ! 'C' - Character Class / Wildcard
      nodeMin = self.patterns.quantMin
      nodeMax = self.patterns.quantMax

    of 65 orof 68 orof 87 orof 83 orof 72 orof 73 orof                              |  ! A . orof D \d orof W \w orof S \s orof H \h orof I \v
       88 orof 89 orof 90 orof 85                                                   ! X \D orof Y \W orof Z \S orof U \R
      ! Each of these escape sequences matches exactly 1 character (except \R which can be 1 or 2)
      nodeMin = self.patterns.quantMin
      if self.patterns.quantMax = -1
        nodeMax = -1
      else
        nodeMax = choose(self.patterns.tokenType = 'U', self.patterns.quantMax * 2, self.patterns.quantMax)
      end

    of 82                                                                           ! 'R' - Backreference
      ! Its length is that of the text the group captured, not known until the match runs: any length
      nodeMin = 0
      nodeMax = -1

    ! Anchors (N=^, E=$, B=\b, V=\B, K=\K, P=\A, T=\z, J=\Z, F=\G) are zero-width - handled by else
    else
      nodeMin = 0
      nodeMax = 0
    end

    ! Accumulate this node into the current branch
    branchMin = vrAddLen(branchMin, 1, nodeMin)
    if branchMax = -1 or nodeMax = -1 or vrAddLen(branchMax, 1, nodeMax) = vrMaxLen ! (longer than any text: no limit)
      branchMax = -1
    else
      branchMax = vrAddLen(branchMax, 1, nodeMax)
    end

    curIdx += 1
  end

  ! Final pass for the last (or only) branch.
  ! At this point finalMin is guaranteed to be written (no longer -1) because:
  !   - The early-return above handles pStart > pEnd (sets pMin=0 and returns).
  !   - For all other inputs the loop runs at least once, accumulating into
  !     branchMin/branchMax, and this block then folds them into finalMin/finalMax.
  ! If the pattern contained alternation(s), finalMin was already updated each time
  ! an 'O' token was encountered; this final pass handles the last branch after the
  ! last '|' (or the only branch when there is no alternation at all).
  if finalMin = -1 or branchMin < finalMin
    finalMin = branchMin
  end
  if branchMax = -1 or finalMax = -1
    finalMax = -1
  elsif branchMax > finalMax
    finalMax = branchMax
  end

  pMin = finalMin
  pMax = finalMax

!===============================================================================
! VitRegex.findPos (overloads)
!===============================================================================
! These compile the pattern (if needed) and then delegate to findPos(*string)
!===============================================================================
vitRegex.findPos  Procedure(StringTheory pSt, string pRegex, long pStart=1)
  code
  if ~self.compileRegex(pRegex) then return 0.
  if pSt &= null then vrNullText(self, 'findPos') ; return 0.
  return self.findPos(pSt.getValuePtr(), pStart)

vitRegex.findPos  Procedure(StringTheory pSt, *string pRegex, long pStart=1)
  code
  if ~self.compileRegex(pRegex) then return 0.
  if pSt &= null then vrNullText(self, 'findPos') ; return 0.
  return self.findPos(pSt.getValuePtr(), pStart)

vitRegex.findPos  Procedure(StringTheory pSt, StringTheory pRegex, long pStart=1)
  code
  if ~self.compileRegex(pRegex) then return 0.
  if pSt &= null then vrNullText(self, 'findPos') ; return 0.
  return self.findPos(pSt.getValuePtr(), pStart)

vitRegex.findPos Procedure(string pText, string pRegex, long pStart=1)
  code
  if ~self.compileRegex(pRegex) then return 0.
  if self.passedText &= null then self.passedText &= self.getStFromPool().
  self.passedText.setValue(pText) ! make persistent copy as may need for backreferences
  return self.findPos(self.passedText.getValuePtr(), pStart)

vitRegex.findPos  Procedure(StringTheory pSt, long pStart=1) ! uses existing compiled regex
  code
  if pSt &= null then vrNullText(self, 'findPos') ; return 0.
  return self.findPos(pSt.getValuePtr(), pStart)

vitRegex.findPos Procedure(string pText, long pStart=1)
  code
  if self.passedText &= null then self.passedText &= self.getStFromPool().
  self.passedText.setValue(pText) ! make persistent copy as may need for backreferences
  return self.findPos(self.passedText.getValuePtr(), pStart)

!===============================================================================
! VitRegex.findPos - Main Match Entry Point
!===============================================================================
! Searches for the pattern in pText starting at position pStart.
! RETURNS the position (1-based) where match was found, or 0 if no match.
!
! OPTIMISATIONS:
! Uses numerous optimisations evaluated/recorded when regex was compiled.
! These can provide a massive speedup on large texts.
!===============================================================================
vitRegex.findPos Procedure(*string pText, long pStart=1)
!===============================================================================
x              long,auto
y              long,auto
z              long,auto
searchPos      long,auto
maxStartPos    long,auto
len            long,auto
result         long(0)       ! initialise to (0) so we do not auto
matchStart     long,auto
sufLen         long,auto     ! suffix length
suffix         &string
lowerText      &StringTheory
tokenPlace     long,dim(10)  ! where each required token was found in this call (0 = not looked for yet) - as many as requiredTokenNoCase
fallbacks      long,auto     ! limitFallbacks when an attempt began: a higher count after it means the attempt met a limit
firstTry       long,auto     ! the first place that is tried
behindLen      long,auto     ! the length of the fixed text that stands before every match (0 = none)
  code

  ! Reset all match positions (but keep group structure) - before any return, so that after a search
  ! that finds nothing getGroup never answers from an earlier search
  self.initialiseMatchGroups()
  self.recursionExceeded = false                                                         ! the two limit flags speak of the last search, a refused one included
  self.flowStepsExceeded = false
  self.searchTimedOut    = false
  if self.maxSearchTime > 0 and ~self.keepWarning then self.searchStart = vrTickCount() ; self.timeSteps = 0. ! (one time for all the searches of a matchAll, split or replace)
  if ~self.keepWarning and self.lastError._dataEnd then vrDropSearchMsg(self.lastError). ! the message of an earlier search goes, except between the searches of one matchAll, split or replace

  if ~self.compilerRetCode                                                               ! the last compile failed, or nothing is compiled: there is no pattern to search with
    if ~self.lastError._dataEnd                                                          ! (after a failed compile its own message stays: it says what is wrong)
      self.lastError.setValue('[VitRegex.findPos] no pattern is compiled: compileRegex was not called, or it failed')
      self.lastError.trace()
    end
    return 0
  end

  if pStart < 1
    self.lastError.setValue('[VitRegex.findPos] called with a start position below 1. You need to explicitly set start position (usually to 1) to avoid calling wrong overload.')
    self.lastError.trace()
    return 0
  end

  self.kAnchorPos = 0                                                                  ! Reset \K anchor for this search
  self.leadRepPos = 0                                                                  ! no place is known yet where a leading repeated group cannot start
  self.flowSteps = 0                                                                   ! repetitions closed by Strategy 4 at the place being tried
  self.flowMemoStamp += 1                                                              ! what an earlier search noted (see knownFail) does not hold for this one
  self.flowMemoFrom = self.limitFallbacks
  self.matchSteps = 0                                                                  ! steps made at the place being tried
  self.nestedFallbacks = 0
  if ~self.keepWarning then self.limitWarned = 0.
  self.keepWarning = false
  self.possessiveOpen = 0
  self.slowSearch = false
  self.capTop = 0                                                                      ! the captures saved by Strategy 2 in this search
  self.lookbehindPatEnd = 0                                                            ! not inside a lookbehind
  self.lookbehindEnd    = 0
  self.gAnchorPos = pStart                                                             ! Set \G anchor: match must start at pStart (updated by matchAll)

  ! Validate input
  ! Changed to allow the engine to process empty strings (where address might be 0)
  if address(pText)
    if pStart = 1 or (not self.matchedText &= pText) then self.reqdTok1Pos = 0.        ! reset required tok 1 position
    self.matchedText &= pText                                                          ! Store reference to text (needed for backreferences)
    len = size(pText)
    if (not self.passedText &= null) and address(self.matchedText) <> address(self.passedText.valuePtr)
      self.passedText &= self.returnStToPool(self.passedText)                          ! temp copy of text from an earlier search is no longer required
    end
  else
    self.matchedText &= null                                                           ! needed to *definitely* set size to zero
    self.reqdTok1Pos = 0                                                               ! reset required tok 1 position
    len = 0
  end

  if pStart > len + 1 then return 0.                                                   ! nothing can match past the place after the last character

  !-----------------------------------------------------------------------------
  ! OPTIMISATION: MINIMUM LENGTH CHECK
  !-----------------------------------------------------------------------------
  ! If text isn't long enough to possibly match, fail immediately
  !-----------------------------------------------------------------------------
  if self.minMatchLength > 0 and pStart + self.minMatchLength - 1 > len
    return 0
  end

  ! If matchAll pre-built a lowerText, use it directly without owning it.
  ! Otherwise lowerText stays null, and those searches use vrFindNoCase on pText itself.
  lowerText       &= self.lowerText                                                      ! alias - may be null

  !-----------------------------------------------------------------------------
  ! FAST PATH: PURE LITERAL PATTERN
  !-----------------------------------------------------------------------------
  ! If pattern is just a simple literal, skip ALL optimisation checks
  ! and TryMatch - just do direct string search
  !-----------------------------------------------------------------------------

  if self.isPureLiteral

    if self.literalPrefixNoCase
      ! Case-insensitive search
      if lowerText &= null                                                               ! (matchAll lowers the text once for its whole loop)
        x = vrFindNoCase(pText, pStart, self.literalPrefix.getValuePtr())
      else
        x = lowerText.findChars(self.literalPrefix.getValuePtr(), pStart)
      end
    else
      ! Case-sensitive search
      x = self.stTmp.findChars(self.literalPrefix.getValuePtr(), pStart, , pText)
    end

    if x > 0
      ! Found it - record match positions
      get(self.matchGroups, 1)
      self.matchGroups.startPos = x
      self.matchGroups.endPos   = x + self.literalPrefix._dataEnd - 1
      put(self.matchGroups)

      ! Clean up before returning
      return x
    else
      ! Clean up before returning
      return 0
    end
  end

  !-----------------------------------------------------------------------------
  ! OPTIMISATION: LITERAL SUFFIX CHECK
  !-----------------------------------------------------------------------------
  ! Verify the text ends with the required literal suffix.
  !
  ! match MUST end at position len, so text must end with the suffix
  ! this is one O(1) comparison, no TryMatch needed if it fails
  !-----------------------------------------------------------------------------
  if self.literalSuffix._dataEnd

    suffix &= self.literalSuffix.getValuePtr()                                         ! make a convenient shorthand ptr
    sufLen = self.literalSuffix._dataEnd

    ! $ matches at the end of the text and also before a line end that ends the text, so the suffix
    ! may end at len, or 1 back when the last character is CR or LF, or 2 back when the text ends CRLF.
    z = 0                                                                              ! how far back the suffix may end
    if len >= 1 and (pText[len] = '<13>' or pText[len] = '<10>')
      z = 1
      if len >= 2 and pText[len-1] = '<13>' and pText[len] = '<10>' then z = 2.
    end
    y = false                                                                          ! true when the suffix is found at one of those places
    loop x = 0 to z
      searchPos = len - x                                                              ! the suffix would end here
      if searchPos < pStart + sufLen - 1 then break.                                   ! too short to hold the suffix from our start position
      if self.literalSuffixNoCase
        ! instant memory compare - note suffix has already been lowered
        if vrFoldCmp(address(pText) + searchPos - sufLen, address(suffix), sufLen) = 0
          y = true
          break
        end
      elsif vrMemCmp(address(pText) + searchPos - sufLen, address(suffix), sufLen) = 0
        y = true
        break
      end
    end
    if ~y
      return 0
    end

  end

  !-----------------------------------------------------------------------------
  ! OPTIMISATION: ANCHOR CHECK (^)
  !-----------------------------------------------------------------------------
  ! If pattern is anchored to start and not multiline, we only check pStart=1
  ! This prevents scanning 1MB of text for a pattern that can only be at char 1.
  !-----------------------------------------------------------------------------
  get(self.patterns, 1)
  if errorcode()
    ! The pattern holds no tokens ((?i) or a{0} alone): it matches the empty text at pStart, as in PCRE
    get(self.matchGroups, 1)
    if errorcode() then return 0.
    self.matchGroups.startPos = pStart
    self.matchGroups.endPos   = pStart - 1
    put(self.matchGroups)
    return pStart
  end

  if self.patterns.tokenType = 'N' and ~self.patterns.tokenMultiLine and ~self.hasTopAlternation
    ! Anchored pattern can *only* match at position 1
    ! note: that ^ always matches at position 1 of the text, *not* at the search
    !       start position.  IOW the pStart parameter tells VitRegex where to
    !       begin searching, but it doesn't change where anchors match.
    ! also note that in multiline mode ((?m)), the behaviour changes and ^ can
    ! then match at the start of each line.
    ! so summarising:
    !    In normal    mode: ^ only matches at position 1 (absolute)
    !    In multiline mode: ^ matches at position 1 *and* after any \n
    if pStart <> 1 then return 0.
    self.matchAttemptStart = 1

    ! a match reached while the depth limit stood is not trusted
    if self.TryMatch(pText, 1, 1) and ~self.recursionExceeded
      matchStart = choose(self.kAnchorPos > 0, self.kAnchorPos, 1)
      get(self.matchGroups, 1)
      self.matchGroups.startPos = matchStart
      put(self.matchGroups)
      return matchStart
    end
    self.initialiseMatchGroups()                                                         ! a failed attempt leaves no captures behind
    return 0
  end

  !-----------------------------------------------------------------------------
  ! OPTIMISATION: \A ABSOLUTE START ANCHOR
  !-----------------------------------------------------------------------------
  ! \A always anchors to position 1 regardless of multiline mode.
  ! If pStart <> 1 the match is impossible; no need to scan anything.
  !-----------------------------------------------------------------------------
  if self.patterns.tokenType = 'P' and ~self.hasTopAlternation
    if pStart <> 1 then return 0.
    self.matchAttemptStart = 1
    ! a match reached while the depth limit stood is not trusted
    if self.TryMatch(pText, 1, 1) and ~self.recursionExceeded
      matchStart = choose(self.kAnchorPos > 0, self.kAnchorPos, 1)
      get(self.matchGroups, 1)
      self.matchGroups.startPos = matchStart
      put(self.matchGroups)
      return matchStart
    end
    self.initialiseMatchGroups()                                                         ! a failed attempt leaves no captures behind
    return 0
  end

  !-----------------------------------------------------------------------------
  ! OPTIMISATION: \G CONTIGUOUS ANCHOR
  !-----------------------------------------------------------------------------
  ! \G only ever matches at gAnchorPos (= pStart for this call).
  ! No need to scan the rest of the text.
  !-----------------------------------------------------------------------------
  if self.patterns.tokenType = 'F' and ~self.hasTopAlternation
    self.matchAttemptStart = self.gAnchorPos
    ! a match reached while the depth limit stood is not trusted
    if self.TryMatch(pText, self.gAnchorPos, 1) and ~self.recursionExceeded
      matchStart = choose(self.kAnchorPos > 0, self.kAnchorPos, self.gAnchorPos)
      get(self.matchGroups, 1)
      self.matchGroups.startPos = matchStart
      put(self.matchGroups)
      return matchStart
    end
    self.initialiseMatchGroups()                                                         ! a failed attempt leaves no captures behind
    return 0
  end

  ! A pattern that can only end at the end of the text is not tried where a match would be too long: see analyseEndBound
  firstTry = pStart
  if self.mustEnd and self.literalPrefix._dataEnd then firstTry = self.endStart(pText, pStart, len, false).

  !-----------------------------------------------------------------------------
  ! OPTIMISATION: LITERAL PREFIX FAST-FORWARD
  !-----------------------------------------------------------------------------
  ! If pattern starts with required literals, use string search to skip to
  ! candidate match positions. Only tries matching where prefix is found.
  !
  ! Example: Pattern "ERROR:\d+" on 1MB log file with 100 errors
  !   - Without optimisation: 1,000,000 match attempts
  !   - With optimisation: 100 match attempts (1000x faster!)
  !-----------------------------------------------------------------------------
  if self.literalPrefix._dataEnd

    searchPos = firstTry

    loop
      !-------------------------------------------------------------------------
      ! Find next occurrence of prefix using st.findChars
      !-------------------------------------------------------------------------
      if self.literalPrefixNoCase
        ! use lowercased both strings
        if lowerText &= null
          x = vrFindNoCase(pText, searchPos, self.literalPrefix.getValuePtr())
        else
          x = lowerText.findChars(self.literalPrefix.getValuePtr(), searchPos)
        end
      else
        ! Case sensitive: direct search on pText
        x = self.stTmp.findChars(self.literalPrefix.getValuePtr(), searchPos,, pText)
      end

      ! No more occurrences of prefix found - no match possible
      if x = 0 then break.
      if x = self.leadRepPos                                                             ! a place already known not to match: see analyseLeadRun
        searchPos = self.leadSkip(pText, x) + 1
        if searchPos > len then break.
        cycle
      end

      !-------------------------------------------------------------------------
      ! *** Check required tokens appear after this prefix position ***
      ! Must appear after x (the prefix start), so start scanning from
      ! x + prefix length to avoid false matches overlapping the prefix.
      !-------------------------------------------------------------------------
      z = x + self.literalPrefix._dataEnd                                                ! start scanning after the prefix
      if self.requiredToken.records() and self.ReqdTok1Pos < z
        loop y = 1 to self.requiredToken.records()
          ! The place kept for a token is the first one at or after the end of the token before it, and z only
          ! moves forward. So a kept place that is not behind z is still the first one from z, and the places
          ! of the tokens after it, which were found from it, hold as well: there is nothing to look for again.
          if tokenPlace[y] >= z then break.
          self.requiredToken.setValueFromLine(y)
          if self.requiredTokenNoCase[y]
            if lowerText &= null
              z = vrFindNoCase(pText, z, self.requiredToken.getValuePtr())
            else
              z = lowerText.findChars(self.requiredToken.getValuePtr(), z)
            end
          else
            z = self.stTmp.findChars(self.requiredToken.getValuePtr(), z, , pText)
          end
          if z = 0
            ! This required token is not present after the prefix - so no point
            ! calling tryMatch here, and no further prefix position can work
            ! either since required tokens must follow in order.
            self.ReqdTok1Pos = 0                                                       ! reset pos of 1st required token as not all required tokens found
            return 0
          end
          tokenPlace[y] = z
          if y = 1 then self.ReqdTok1Pos = z.                                          ! optimisation: store pos of 1st required token to save subsequent searching
                                                                                       ! for required tokens if they have already been found further down the haystack.
          z += self.requiredToken._dataEnd
        end
      end

      !-------------------------------------------------------------------------
      ! Try full pattern match at this candidate position
      !-------------------------------------------------------------------------
      self.kAnchorPos = 0                                                              ! Reset \K for each attempt
      ! the repetitions are counted at each place, until one place has passed maxFlowSteps
      if self.flowSteps <= self.maxFlowSteps then self.flowSteps = 0.
      self.matchSteps = 0
      self.nestedFallbacks = 0
      fallbacks = self.limitFallbacks
      self.flowMemoFrom = fallbacks
      self.matchAttemptStart = x
      if self.maxSearchTime > 0 and self.timeIsUp() then break.
      ! a match reached while the depth limit stood is not trusted
      ! (this call may use what the attempts before it noted: see knownFail)
      self.memoValid = true
      if self.tryMatch(pText, x, 1) and ~self.recursionExceeded
        matchStart = choose(self.kAnchorPos > 0, self.kAnchorPos, x)
        get(self.matchGroups, 1)
        self.matchGroups.startPos = matchStart
        put(self.matchGroups)

        result = matchStart
        break
      end

      if self.recursionExceeded then break.                                              ! do not keep searching if exceeded recursion limit

      ! No match at this position - try next occurrence of prefix, after the run of the repeated first token
      ! that x stands in: no later character of that run can start a match (see analyseLeadRun)
      if self.limitFallbacks <> fallbacks                                                ! this attempt met a limit and went on: its "no" is not certain, so nothing is
        self.possessiveOpen = 0                                                          ! passed over, and the next attempt starts as a new search does
        self.capTop = 0
        self.lookbehindPatEnd = 0
        self.lookbehindEnd = 0
        self.initialiseMatchGroups()
      elsif self.hasLeadRun and ~self.flowStepsExceeded
        x = self.leadSkip(pText, x)
      end
      searchPos = x + 1
      if searchPos > len then break.
    end

    if ~result then self.initialiseMatchGroups().                                        ! a failed search leaves no captures behind
    return result
  end

  !-----------------------------------------------------------------------------
  ! OPTIMISATION: REQUIRED TOKEN CHECK
  !-----------------------------------------------------------------------------
  if self.requiredToken.records() and self.ReqdTok1Pos < pStart

    searchPos = pStart

    loop x = 1 to self.requiredToken.records()
      self.requiredToken.setValueFromLine(x)

      if self.requiredTokenNoCase[x]
        ! Case-insensitive search
        if lowerText &= null
          searchPos = vrFindNoCase(pText, searchPos, self.requiredToken.getValuePtr())
        else
          searchPos = lowerText.findChars(self.requiredToken.getValuePtr(), searchPos)
        end
      else
        ! Case-sensitive search directly on pText
        searchPos = self.stTmp.findChars(self.requiredToken.getValuePtr(), searchPos, , pText)
      end

      if searchPos = 0
        ! Token not found! Abort match.
        self.ReqdTok1Pos = 0                      ! reset pos of 1st required token as not all required tokens found
        return 0
      end
      if x = 1 then self.ReqdTok1Pos = searchPos. ! optimisation: store pos of 1st required token to save subsequent searching
                                                  ! for required tokens if they have already been found further down the haystack.
      ! Prepare for next token: must appear AFTER this one
      searchPos += self.requiredToken._dataEnd
    end
  end

  !-----------------------------------------------------------------------------
  ! FALLBACK: STANDARD EXHAUSTIVE SEARCH
  !-----------------------------------------------------------------------------
  ! Used when literal prefix optimisation is not available:
  !   - Pattern doesn't start with required literals
  !   - First token is optional (a*bc) or non-literal ([abc]def)
  !-----------------------------------------------------------------------------

  if self.minMatchLength
    maxStartPos = len - self.minMatchLength + 1
  else
    maxStartPos = len + 1                                                                ! allow one extra for zero-length matches
                                                                                         ! (patterns like a* or ^$ can match at position len + 1)
  end

  ! A pattern that can only end at the end of the text is not tried where a match would be too long,
  ! or would hold a character that no token takes: see analyseEndBound
  if self.mustEnd then firstTry = self.endStart(pText, pStart, len, true).
  behindLen = self.behindText._dataEnd

  loop x = firstTry to maxStartPos
    if x = self.leadRepPos then x = self.leadSkip(pText, x) ; cycle.                     ! a place already known not to match: see analyseLeadRun
    !---------------------------------------------------------------------------
    ! OPTIMISATION: FIXED TEXT BEFORE THE MATCH
    ! The pattern starts with a lookbehind that ends with fixed text: only a place
    ! right after that text is tried (see analyseBehindText). The text is looked
    ! for from as far back as it could end before x, also before pStart.
    !---------------------------------------------------------------------------
    if behindLen
      y = x - behindLen
      if y < 1 then y = 1.
      if ~self.behindTextNoCase
        y = self.stTmp.findChars(self.behindText.getValuePtr(), y, , pText)
      elsif lowerText &= null
        y = vrFindNoCase(pText, y, self.behindText.getValuePtr())
      else
        y = lowerText.findChars(self.behindText.getValuePtr(), y)
      end
      if y = 0 then break.
      x = y + behindLen
      if x > maxStartPos then break.
    end
    !---------------------------------------------------------------------------
    ! Skip positions where first character can't possibly match
    ! OPTIMISATION: FIRST CHARACTER SET CHECK
    !---------------------------------------------------------------------------
    if self.hasFirstCharSet and x <= len
      z = val(pText[x])                                                                  ! Cache the character value
      if ~band(val(self.firstCharSet[bshift(z, -3) + 1]), bshift(1, band(z, 7)))
        cycle                                                                            ! This character can't start a match
      end
    end

    self.kAnchorPos = 0                                                                  ! Reset \K for each attempt
    ! the repetitions are counted at each place, until one place has passed maxFlowSteps
    if self.flowSteps <= self.maxFlowSteps then self.flowSteps = 0.
    self.matchSteps = 0
    self.nestedFallbacks = 0
    fallbacks = self.limitFallbacks
    self.flowMemoFrom = fallbacks
    self.matchAttemptStart = x
    if self.maxSearchTime > 0 and self.timeIsUp() then break.
    ! a match reached while the depth limit stood is not trusted
    ! (this call may use what the attempts before it noted: see knownFail)
    self.memoValid = true
    if self.TryMatch(pText, x, 1) and ~self.recursionExceeded
      ! Match found! Record the starting position
      matchStart = choose(self.kAnchorPos > 0, self.kAnchorPos, x)
      get(self.matchGroups, 1)
      self.matchGroups.startPos = matchStart
      put(self.matchGroups)

      return matchStart                                                                  ! Return position where match was found
    end
    if self.recursionExceeded then break.                                                ! do not keep searching if exceeded recursion limit

    ! The first token repeats without limit: from here it could reach every place it can reach from a later
    ! character of the same run, so those cannot match either. (Not when this attempt met a limit: then "no" is not
    ! certain. A limit that an earlier attempt met, in this search or in an earlier one of the same matchAll, split
    ! or replace, says nothing about this one.)
    if self.limitFallbacks <> fallbacks                                                  ! this attempt met a limit and went on: nothing is passed over, and
      self.possessiveOpen = 0                                                            ! the next attempt starts as a new search does
      self.capTop = 0
      self.lookbehindPatEnd = 0
      self.lookbehindEnd = 0
      self.initialiseMatchGroups()
    elsif self.hasLeadRun and ~self.leadRunAfterText and ~self.flowStepsExceeded
      x = self.leadSkip(pText, x)
    end
  end

  self.initialiseMatchGroups()                                                           ! a failed search leaves no captures behind
  return 0                                                                               ! No match found

!===============================================================================
! VitRegex.matchPositions (overloads)
!===============================================================================
! These compile the pattern (if needed) and then delegate to MatchPosition(*string)
!===============================================================================
vitRegex.matchPositions  Procedure(StringTheory pSt, string pRegex, *long pStart, *long pEnd)
  code
  if ~self.compileRegex(pRegex)
    pStart = 0
    pEnd = 0
    return ''
  end
  if pSt &= null
    vrNullText(self, 'findPos')
    pStart = 0
    pEnd = 0
    return ''
  end
  return self.matchPositions(pSt.getValuePtr(), pStart, pEnd)

vitRegex.matchPositions  Procedure(StringTheory pSt, *string pRegex, *long pStart, *long pEnd)
  code
  if ~self.compileRegex(pRegex)
    pStart = 0
    pEnd = 0
    return ''
  end
  if pSt &= null
    vrNullText(self, 'findPos')
    pStart = 0
    pEnd = 0
    return ''
  end
  return self.matchPositions(pSt.getValuePtr(), pStart, pEnd)

vitRegex.matchPositions  Procedure(StringTheory pSt, StringTheory pRegex, *long pStart, *long pEnd)
  code
  if ~self.compileRegex(pRegex)
    pStart = 0
    pEnd = 0
    return ''
  end
  if pSt &= null
    vrNullText(self, 'findPos')
    pStart = 0
    pEnd = 0
    return ''
  end
  return self.matchPositions(pSt.getValuePtr(), pStart, pEnd)

vitRegex.matchPositions  Procedure(StringTheory pSt, *long pStart, *long pEnd)
  code
  if pSt &= null
    vrNullText(self, 'findPos')
    pStart = 0
    pEnd = 0
    return ''
  end
  return self.matchPositions(pSt.getValuePtr(), pStart, pEnd)

vitRegex.matchPositions Procedure(string pText, *long pStart, *long pEnd)
  code
  if self.passedText &= null then self.passedText &= self.getStFromPool().
  self.passedText.setValue(pText) ! make persistent copy: getGroup reads it after we return
  return self.matchPositions(self.passedText.getValuePtr(), pStart, pEnd)

!===============================================================================
! VitRegex.matchPositions - Get Match with Positions
!===============================================================================
! Searches for the pattern in pText.
! RETURNS the matched text as a string.
! Sets pStart and pEnd to the match positions.
! If no match found, returns '' and sets pStart=0, pEnd=0.
!
! PARAMETERS:
!   pText - Text to search
!   pStart - IN: Starting position to search from (remember to set this!)
!            OUT: Position where match was found (0 if no match)
!   pEnd - OUT: End position of match (inclusive, 0 if no match)
!
! RETURNS: Matched text, or '' if no match found
!
! EXAMPLE:
!    stText.setValue('Log entry: ERROR:123 occurred at line 456.')
!
!    startPos = 1  ! Search from position 1
!    matched = regex.matchPositions(stText, 'ERROR:\d+', startPos, endPos)
!
!    ! Result:
!    ! matched = 'ERROR:123'
!    ! startPos = 12
!    ! endPos = 20
!
!    ! next we want to search for the line number of the error
!
!    startPos = endPos + 1   ! we set startPos after earlier endPos
!    matched = regex.matchPositions(stText, '\d+', startPos, endPos)
!
!    ! Result:
!    ! matched = '456'
!    ! startPos = 39
!    ! endPos = 41

!===============================================================================
vitRegex.matchPositions Procedure(*string pText, *long pStart, *long pEnd)
!===============================================================================
  code

  ! Save the starting search position (default to 1 if not set)
  if pStart < 1 then pStart = 1.

  ! Use existing findPos method to find the pattern
  ! (a match of no length can be found one place past the last character, and in an empty text at 1)
  if ~self.findPos(pText, pStart)
    ! No match found
    pStart = 0
    pEnd = 0
    return ''
  end

  ! Match found - get the positions from matchGroups[1] (Group 0)
  get(self.matchGroups, 1)
  if errorcode()
    ! Should never happen, but handle gracefully
    pStart = 0
    pEnd = 0
    return ''
  end

  ! Set output parameters
  pStart = self.matchGroups.startPos
  pEnd = self.matchGroups.endPos

  ! Return the matched text
  if pStart > 0 and pEnd >= pStart and pEnd <= size(pText)
    return pText[pStart : pEnd]
  else
    return ''
  end

!===============================================================================
! VitRegex.match  (overloads)
!===============================================================================
! These compile the pattern (if needed) and then delegate to Match(*string)
!===============================================================================
vitRegex.match   Procedure(StringTheory pSt, string pRegex, long pStart) !,string
  code
  if ~self.compileRegex(pRegex) then return ''.
  if pSt &= null then vrNullText(self, 'match') ; return ''.
  return self.match(pSt.getValuePtr(), pStart)

vitRegex.match   Procedure(StringTheory pSt, *string pRegex, long pStart) !,string
  code
  if ~self.compileRegex(pRegex) then return ''.
  if pSt &= null then vrNullText(self, 'match') ; return ''.
  return self.match(pSt.getValuePtr(), pStart)

vitRegex.match   Procedure(StringTheory pSt, StringTheory pRegex, long pStart)
  code
  if ~self.compileRegex(pRegex) then return ''.
  if pSt &= null then vrNullText(self, 'match') ; return ''.
  return self.match(pSt.getValuePtr(), pStart)

vitRegex.match   Procedure(StringTheory pSt, long pStart=1) ! use precompiled regex
  code
  if pSt &= null then vrNullText(self, 'match') ; return ''.
  return self.match(pSt.getValuePtr(), pStart)

vitRegex.match   Procedure(string pText, string pRegex, long pStart=1) !,string
  code
  if ~self.compileRegex(pRegex) then return ''.
  if self.passedText &= null then self.passedText &= self.getStFromPool().
  self.passedText.setValue(pText) ! make persistent copy: getGroup reads it after we return
  return self.match(self.passedText.getValuePtr(), pStart)

vitRegex.match   Procedure(string pText, long pStart=1) ! use precompiled regex
  code
  if self.passedText &= null then self.passedText &= self.getStFromPool().
  self.passedText.setValue(pText) ! make persistent copy: getGroup reads it after we return
  return self.match(self.passedText.getValuePtr(), pStart)

!===============================================================================
! VitRegex.match  - Get Matched text - Searches for the pattern in pText.
!===============================================================================
!
! PARAMETERS:
!   pText - Text to search
!   pStart - Starting position to search from
!
! RETURNS: Matched text, or '' if no match found
!
! EXAMPLE:
!    stText.setValue('Log entry: ERROR:123 occurred at line 456.')
!    startPos = 1
!    matched = regex.match (stText, 'ERROR:\d+', startPos) ! Returns: 'ERROR:123'
!===============================================================================
vitRegex.match  Procedure(*string pText, long pStart=1)
!===============================================================================
  code

  if ~vrSearchOk(self, pStart, 'match') then return ''.       ! no pattern, or a start below 1: lastError says which

  ! Use existing findPos method to find the pattern
  if ~self.findPos(pText, pStart) then return ''.             ! No match found

  ! Match found - get the positions from matchGroups[1] (Group 0)
  get(self.matchGroups, 1)
  if errorcode() then return ''.                              ! Should never happen, but handle gracefully

  ! Return the matched text
  if self.matchGroups.startPos > 0                        and |
     self.matchGroups.endPos >= self.matchGroups.startPos and |
     self.matchGroups.endPos <= size(pText)
    return pText[self.matchGroups.startPos : self.matchGroups.endPos]
  else
    return ''
  end

!===============================================================================
! VitRegex.matchAll (overloads)
!===============================================================================
! MatchAll results are stored in pText's lines queue hence you MUST pass
! text as a StringTheory object.
! Returns the number of matches.
! There are two variations - MatchAll and MatchAllRegex
! MatchAll uses the existing compiled regex whereas MatchAllRegex passes
! the regex as the second parameter which will be compiled (if necessary).
! Note the optional group parameter can be a number or a name. If this is not
! specified then it defaults to the whole match (group 0).
! Ultimately all these overloads call the "real" matchAll with:
!       (pText, pStart, pPositions, pGroup)
!
!===============================================================================
vitRegex.matchAll              Procedure(StringTheory pText) !,long,proc
  code
  return self.matchAll(pText, 1,false,'')

vitRegex.matchAll              Procedure(StringTheory pText, long pStart) !,long,proc
  code
  return self.matchAll(pText, pStart,false,'')

vitRegex.matchAll              Procedure(StringTheory pText, long pStart=1, bool pPositions) !,long,proc
  code
  return self.matchAll(pText, pStart,pPositions,'')

! matchAll versions specifying the regex - these will compile the regex (if necessary) first
vitRegex.matchAllRegex         Procedure(StringTheory pText, StringTheory pRegex) !,long,proc
  code
  if ~self.compileRegex(pRegex)
    if not pText &= null then pText.freeLines().
    return 0
  end
  return self.matchAll(pText, 1,false,'')

vitRegex.matchAllRegex         Procedure(StringTheory pText, StringTheory pRegex, long pStart) !,long,proc
  code
  if ~self.compileRegex(pRegex)
    if not pText &= null then pText.freeLines().
    return 0
  end
  return self.matchAll(pText, pStart,false,'')

vitRegex.matchAllRegex         Procedure(StringTheory pText, StringTheory pRegex, long pStart=1, bool pPositions) !,long,proc
  code
  if ~self.compileRegex(pRegex)
    if not pText &= null then pText.freeLines().
    return 0
  end
  return self.matchAll(pText, pStart,pPositions,'')

vitRegex.matchAllRegex         Procedure(StringTheory pText, StringTheory pRegex, long pStart=1, bool pPositions=false, string pGroup) !,long,proc
  code
  if ~self.compileRegex(pRegex)
    if not pText &= null then pText.freeLines().
    return 0
  end
  return self.matchAll(pText, pStart,pPositions,pGroup)

vitRegex.matchAllRegex         Procedure(StringTheory pText, string pRegex) !,long,proc
  code
  if ~self.compileRegex(pRegex)
    if not pText &= null then pText.freeLines().
    return 0
  end
  return self.matchAll(pText,1,false,'')

vitRegex.matchAllRegex         Procedure(StringTheory pText, string pRegex, long pStart) !,long,proc
  code
  if ~self.compileRegex(pRegex)
    if not pText &= null then pText.freeLines().
    return 0
  end
  return self.matchAll(pText,pStart,false,'')

vitRegex.matchAllRegex         Procedure(StringTheory pText, string pRegex, long pStart=1, bool pPositions) !,long,proc
  code
  if ~self.compileRegex(pRegex)
    if not pText &= null then pText.freeLines().
    return 0
  end
  return self.matchAll(pText,pStart,pPositions,'')

vitRegex.matchAllRegex         Procedure(StringTheory pText, string pRegex, long pStart=1, bool pPositions=false, string pGroup) !,long,proc
  code
  if ~self.compileRegex(pRegex)
    if not pText &= null then pText.freeLines().
    return 0
  end
  return self.matchAll(pText,pStart,pPositions,pGroup)

vitRegex.matchAllRegex         Procedure(StringTheory pText, *string pRegex) !,long,proc
  code
  if ~self.compileRegex(pRegex)
    if not pText &= null then pText.freeLines().
    return 0
  end
  return self.matchAll(pText,1,false,'')

vitRegex.matchAllRegex         Procedure(StringTheory pText, *string pRegex, long pStart) !,long,proc
  code
  if ~self.compileRegex(pRegex)
    if not pText &= null then pText.freeLines().
    return 0
  end
  return self.matchAll(pText,pStart,false,'')

vitRegex.matchAllRegex         Procedure(StringTheory pText, *string pRegex, long pStart=1, bool pPositions) !,long,proc
  code
  if ~self.compileRegex(pRegex)
    if not pText &= null then pText.freeLines().
    return 0
  end
  return self.matchAll(pText,pStart,pPositions,'')

vitRegex.matchAllRegex         Procedure(StringTheory pText, *string pRegex, long pStart=1, bool pPositions=false, string pGroup) !,long,proc
  code
  if ~self.compileRegex(pRegex)
    if not pText &= null then pText.freeLines().
    return 0
  end
  return self.matchAll(pText,pStart,pPositions,pGroup)

!===============================================================================
! VitRegex.matchAll - Find All Matches
!===============================================================================
! Finds ALL non-overlapping matches of the pattern in pText.
! Results are stored in pText's lines queue.
!
! PARAMETERS:
!   pText - Text to search (results stored here in lines queue)
!   pStart - Starting position
!   pPositions - false = store matched text, true = store position pairs
!   pGroupNumber - 0 = full matches, N = only group N captures
!
! RETURNS:
!   Number of matches found (or number of position pairs if pPositions=true)
!
! QUEUE INDEXING NOTE:
!   pGroupNumber is 0-based (0=full match, 1=first group)
!   But internally we add 1 for matchGroups queue access
!   Because matchGroups[1] = Group 0, matchGroups[2] = Group 1, etc.
!===============================================================================
vitRegex.matchAll  Procedure(StringTheory pText, long pStart=1, bool pPositions=false, string pGroup) !,long,proc
!===============================================================================
x                long,auto
advanceTo        long,auto
groupNumber      long,auto
txt              &string     ! convenient pointer to pText value
lowerTextBuilt   bool,auto   ! true if we built self.lowerText for the loop
kEmpty           long        ! the place of the last match, when that was an empty one (0 = it took text)
depthHit         bool(false) ! a search of this call reached the depth limit
flowHit          bool(false) ! a search of this call passed maxFlowSteps
searched         bool(false) ! a search was made in this call
y                long,auto
namedGroup       bool(false) ! pGroup is a name, which several groups may share
  code
  if pText &= null then vrNullText(self, 'matchAll') ; return 0.
  ! Clear any previous results
  pText.freeLines()

  if ~vrSearchOk(self, pStart, 'matchAll') then return 0.                               ! no pattern, or a start below 1: lastError says which

  groupNumber = 0                                                                       ! group 0 = full match
  if pGroup
    groupNumber = self.getGroupIndex(pGroup)                                            ! a name comes first, as in getNamedGroup: it may start with a digit
    if groupNumber
      namedGroup = true
    elsif numeric(pGroup)
      pGroup = left(pGroup)
      loop y = 1 to len(clip(pGroup)) - 1
        if pGroup[y] <> '0' then break.                                                 ! leading zeros do not count, as in getNamedGroup
      end
      x = len(clip(pGroup))
      loop while x and pGroup[x] >= '0' and pGroup[x] <= '9'
        x -= 1
      end                                                                               ! x is 0 when there are digits only: 1.9 and +2 are not group numbers
      groupNumber = -1
      if ~x and len(clip(pGroup)) - y < 9 then groupNumber = pGroup.                    ! no more than 9 digits, so that the number fits a LONG
    else
      groupNumber = -1                                                                  ! no group has this name
    end
    if groupNumber < 0 or groupNumber > self.groupCounter
      self.lastError.setValue('[VitRegex.matchAll] the pattern has no group with the name or number ' & clip(left(pGroup)))
      self.lastError.trace()
      return 0
    end
  end
! groupNumber passed in is 0-based, but matchGroups is 1-based
  groupNumber += 1                                                                      ! Convert group number to queue (matchGroups) index

  txt &= pText.getValuePtr()                                                            ! pointer to pText value

  ! Pre-build lowercased text for noCase optimisations so findPos can reuse
  ! it across all iterations without rebuilding it each call.
  if self.lowerTextNeeded
    self.lowerText &= self.getStFromPool()
    self.lowerText.setValue(pText)
    vrLowerSt(self.lowerText)
    lowerTextBuilt = true
  else
    lowerTextBuilt = false
  end

  !-----------------------------------------------------------------------------
  ! FIND ALL NON-OVERLAPPING MATCHES
  !-----------------------------------------------------------------------------
  loop x = pStart to pText._DataEnd + 1                                          ! note: need + 1 due to zero width matches eg word boundary \b can match at +1

    self.keepWarning = searched                                                  ! (from the second search on: a limit message of the first stays)
    x = self.findPos(txt, x)
    searched = true
    if self.recursionExceeded then depthHit = true.
    if self.flowStepsExceeded then flowHit = true.
    if ~x then break.                                                            ! No more matches found

    ! Match found at position x
    get(self.matchGroups, 1)                                                     ! Get Group 0 (full match)
    if errorcode()
      self.lastError.setValue('[VitRegex.matchAll] no match groups found. Error: ' & errorcode())
      self.lastError.trace()
      break
    end

    advanceTo = self.matchGroups.endPos
    ! the same empty match again, after a \K step back: not taken twice, on from the next place. The same for an empty
    ! match between a CR and its LF after one before the CR (but not when the CR itself was taken, before a \K)
    if advanceTo < x and (x = kEmpty or (x = kEmpty + 1 and vrCrLfAt(pText, kEmpty) and (self.kAnchorPos < 1 or self.matchAttemptStart = x))) then cycle.
    kEmpty = choose(advanceTo < x, x, 0)

    ! Extract the requested group (or full match)
    if groupNumber > 1
      ! User wants a specific group, not the full match
      get(self.matchGroups, groupNumber)
      if ~errorcode() and namedGroup and self.matchGroups.startPos = 0
        ! A name several groups share, and the first of them took no part: use a later one that did
        loop y = groupNumber to records(self.groupNames)                         ! (group y is at place y + 1 in matchGroups)
          if self.groupNames.getLine(y) <> pGroup then cycle.
          get(self.matchGroups, y + 1)
          if ~errorcode() and self.matchGroups.startPos > 0 then break.
        end
        if y > records(self.groupNames) then get(self.matchGroups, groupNumber). ! none took part: the first, as before
      end
      if errorcode()
      else
        if pPositions
          pText.addLine(self.matchGroups.startPos)
          pText.addLine(self.matchGroups.endPos)
        else
          ! Store matched text
          if self.matchGroups.startPos = 0 and self.matchGroups.endPos = 0
            ! Group was optional and did not participate in the match
            pText.addLine('')
          elsif self.matchGroups.endPos < self.matchGroups.startPos
            ! Zero-width match - add empty string
            pText.addLine('')
          elsif self.matchGroups.startPos > 0 and self.matchGroups.endPos <= pText._dataEnd
            pText.addLine(st:end, pText.valuePtr[self.matchGroups.startPos : self.matchGroups.endPos])
          else
            ! Invalid range - shouldn't happen
            self.lastError.setValue('[VitRegex.matchAll] invalid character range for group from ' & |
                 self.matchGroups.startPos & ' to ' & self.matchGroups.endPos)
            self.lastError.trace()
            pText.addLine('')                                                    ! Add empty string as safe fallback
          end
        end
      end

      ! Check for zero-width before advancing
      if advanceTo >= x
        x = advanceTo
      else
        ! Zero-width match - advance by 1 to avoid infinite loop
        ! ...unless text was matched BEFORE a \K (foo\K): the next search starts right here, at the \K
        if self.kAnchorPos > 0 and self.matchAttemptStart < x then x -= 1.
      end

    elsif advanceTo >= x
      ! Store full match (Group 0)
      if pPositions
        pText.addLine(x)
        pText.addLine(advanceTo)
      else
        pText.addLine(st:end, pText.valuePtr[x : advanceTo])
      end
      x = advanceTo
    else
      ! Zero-width match - we automatically advance by 1 to avoid infinite loop
      ! Store the zero-width match position
      if pPositions
        pText.addLine(x)
        pText.addLine(x - 1)                                                     ! Zero-width: end < start indicates zero-width (so start - 1)
      else
        pText.addLine('')                                                        ! Zero-width: empty string
      end
      ! ...unless text was matched BEFORE a \K (foo\K): the next search starts right here, at the \K
      if self.kAnchorPos > 0 and self.matchAttemptStart < x then x -= 1.
    end
  end                                                                            !loop

  ! what every search of this call met, not only the last
  self.recursionExceeded = depthHit
  self.flowStepsExceeded = flowHit

  ! Return lowerText to pool if we built it
  if lowerTextBuilt
    self.lowerText &= self.returnStToPool(self.lowerText)
  end

  ! Return count
  if pPositions
    return pText.records() / 2                                                   ! Each match = 2 records (start, end)
  else
    return pText.records()
  end

!===============================================================================
! VitRegex.split (overloads)
!===============================================================================
vitRegex.split Procedure(StringTheory pText, string pRegex, long pStart)
  code
  if ~self.compileRegex(pRegex)
    if not pText &= null then pText.freeLines().
    return 0
  end
  return self.split(pText, pStart)

vitRegex.split Procedure(StringTheory pText, *string pRegex, long pStart)
  code
  if ~self.compileRegex(pRegex)
    if not pText &= null then pText.freeLines().
    return 0
  end
  return self.split(pText, pStart)

vitRegex.split Procedure(StringTheory pText, StringTheory pRegex, long pStart=1)
  code
  if ~self.compileRegex(pRegex)
    if not pText &= null then pText.freeLines().
    return 0
  end
  return self.split(pText, pStart)

!===============================================================================
! VitRegex.split - Split Text on Pattern Matches
!===============================================================================
! Splits pText on regex pattern matches, returning text BETWEEN matches.
! Results are stored in pText's lines queue.
!
! PARAMETERS:
!   pText - Text to split (results stored here in lines queue)
!   pStart - Starting position (default 1)
!
! RETURNS:
!   Number of parts found (number of lines in queue)
!
! EXPECTED BEHAVIOUR:
!   - Empty strings are included if matches are adjacent or at boundaries
!   - If no match found, returns entire text as single line
!   - Match at start: first line is empty string
!   - Match at end: last line is empty string
!   - Zero-width matches: splits correctly with character after match going into next part
!
! EXAMPLES:
!   "a,b,c" split on ","    -> ["a", "b", "c"]
!   ",b,c" split on ","     -> ["", "b", "c"]
!   "a,b," split on ","     -> ["a", "b", ""]
!   "a,,c" split on ","     -> ["a", "", "c"]
!   "abc" split on ","      -> ["abc"]
!   "abc" split on "(?=.)" -> ["", "a", "b", "c"]  (zero-width lookahead)
!===============================================================================
vitRegex.split Procedure(StringTheory pText, long pStart=1)
!===============================================================================
x               long,auto
currentPos      long,auto
matchStart      long,auto
matchEnd        long,auto
txt             &string         ! convenient pointer to pText value
lit             &string         ! convenient pointer to pure literal we split on
lowerTextBuilt  bool,auto
kEmpty          long            ! the place of the last match, when that was an empty one (0 = it took text)
depthHit        bool(false)     ! a search of this call reached the depth limit
flowHit         bool(false)     ! a search of this call passed maxFlowSteps
searched        bool(false)     ! a search was made in this call
  code
  if pText &= null then vrNullText(self, 'split') ; return 0.
  pText.freeLines()                                              ! Clear any previous results etc
  if ~vrSearchOk(self, pStart, 'split') then return 0.           ! no pattern, or a start below 1: lastError says which

  if pText._dataEnd < pStart                                     ! for start position beyond end of text (including blank data), we give one empty line
    pText.addLine('')
    return 1
  end

  txt &= pText.getValuePtr()

  if self.isPureLiteral and ~self.literalPrefixNoCase
    lit &= self.literalPrefix.getValuePtr()                      ! pointer to pure literal
    if pStart = 1
      ! At position 1 we can use the faster built-in st.split directly
      pText.split(lit)
      return pText.records()
    end

    ! pStart > 1: st.split does not support a start position so use a manual
    ! findChars loop instead.  Logic mirrors the general split loop below but
    ! avoids the overhead of findPos / tryMatch for every candidate position.
    currentPos = pStart
    loop
      x = pText.findChars(lit, currentPos)
      if ~x then break.                  ! No more occurrences

      ! Add text before this match
      if x > currentPos
        pText.addLine(st:end, pText.valuePtr[currentPos : x - 1])
      else
        pText.addLine('')                ! Match at current position
      end

      currentPos = x + self.literalPrefix._dataEnd
    end

    ! Add remaining text after last match
    if currentPos <= pText._DataEnd
      pText.addLine(st:end, pText.valuePtr[currentPos : pText._DataEnd])
    elsif pText.records() > 0
      pText.addLine('')                  ! Last match was at very end
    else
      ! No matches found - return text from pStart as single line
      pText.addLine(st:end, pText.valuePtr[pStart : pText._DataEnd])
    end

    return pText.records()
  end

  currentPos = pStart
  if self.lowerTextNeeded
    self.lowerText &= self.getStFromPool()
    self.lowerText.setValue(pText)
    vrLowerSt(self.lowerText)
    lowerTextBuilt = true
  else
    lowerTextBuilt = false
  end

  if self.isPureLiteral and lowerTextBuilt   ! can we search in lowered text?
    lit &= self.literalPrefix.getValuePtr()  ! pointer to pure literal - will already be lowered
    currentPos = pStart
    loop
      x = self.lowerText.findChars(lit, currentPos)
      if ~x then break.                      ! No more occurrences

      ! Add text before this match
      if x > currentPos
        pText.addLine(st:end, pText.valuePtr[currentPos : x - 1])
      else
        pText.addLine('')                    ! Match at current position
      end

      currentPos = x + self.literalPrefix._dataEnd
    end

    ! Add remaining text after last match
    if currentPos <= pText._DataEnd
      pText.addLine(st:end, pText.valuePtr[currentPos : pText._DataEnd])
    elsif pText.records() > 0
      pText.addLine('')                      ! Last match was at very end
    else
      ! No matches found - return text from pStart as single line
      pText.addLine(st:end, pText.valuePtr[pStart : pText._DataEnd])
    end

    if lowerTextBuilt
      self.lowerText &= self.returnStToPool(self.lowerText)
    end

    return pText.records()
  end

  !-----------------------------------------------------------------------------
  ! FIND ALL MATCHES AND EXTRACT TEXT BETWEEN THEM
  !-----------------------------------------------------------------------------

  loop x = currentPos to pText._DataEnd + 1

    self.keepWarning = searched                       ! (from the second search on: a limit message of the first stays)
    x = self.findPos(txt, x)
    searched = true
    if self.recursionExceeded then depthHit = true.
    if self.flowStepsExceeded then flowHit = true.
    if ~x then break.                                 ! No more matches found

    ! Match found at position x
    get(self.matchGroups, 1)                          ! Get Group 0 (full match)
    if errorcode()
      self.lastError.setValue('[VitRegex.split] no match groups found. Error: ' & errorcode())
      self.lastError.trace()
      break
    end

    matchStart = x
    matchEnd = self.matchGroups.endPos
    ! the same empty match again, after a \K step back: not taken twice, on from the next place. The same for an empty
    ! match between a CR and its LF after one before the CR (but not when the CR itself was taken, before a \K)
    if matchEnd < matchStart and (matchStart = kEmpty or (matchStart = kEmpty + 1 and vrCrLfAt(pText, kEmpty) and (self.kAnchorPos < 1 or self.matchAttemptStart = matchStart))) then cycle.
    kEmpty = choose(matchEnd < matchStart, matchStart, 0)

    !-------------------------------------------------------------------------
    ! ADD TEXT BEFORE THIS MATCH
    !-------------------------------------------------------------------------
    if matchStart > currentPos
      ! There's text between current position and match start
      pText.addLine(st:end, pText.valuePtr[currentPos : matchStart - 1])
    elsif matchStart = currentPos
      ! Match at current position - add empty string
      pText.addLine('')
    end

    !-------------------------------------------------------------------------
    ! ADVANCE POSITION
    !-------------------------------------------------------------------------
    if matchEnd < matchStart
      ! Zero-width match - character at match position goes into next part
      x = matchStart                                            ! Loop will increment to matchStart+1
      ! ...unless text was matched BEFORE a \K (o\K): the next search starts right here, at the \K
      if self.kAnchorPos > 0 and self.matchAttemptStart < matchStart then x = matchStart - 1.
      currentPos = matchStart                                   ! Character at this position goes into next part
    else
      ! Normal match - continue after match end
      x = matchEnd
      currentPos = matchEnd + 1
    end
  end

  ! what every search of this call met, not only the last
  self.recursionExceeded = depthHit
  self.flowStepsExceeded = flowHit

  !-----------------------------------------------------------------------------
  ! ADD REMAINING TEXT AFTER LAST MATCH
  !-----------------------------------------------------------------------------
  if currentPos <= pText._DataEnd
    ! There's text after the last match
    pText.addLine(st:end, pText.valuePtr[currentPos : pText._DataEnd])
  elsif currentPos = pText._DataEnd + 1 and pText.records() > 0
    ! Last match was at the very end - add empty string
    pText.addLine('')
  else
    ! No matches found
    if pStart <= pText._DataEnd
      ! Return entire text as single line
      pText.addLine(st:end, pText.valuePtr[pStart : pText._DataEnd])
    else
      ! Empty string - return single empty line
      pText.addLine('')
    end
  end

  if lowerTextBuilt
    self.lowerText &= self.returnStToPool(self.lowerText)
  end

  return pText.records()

!===============================================================================
! VitRegex.replace (overloads)
!===============================================================================
vitRegex.replace Procedure(StringTheory pText, string pRegex, string pReplacement, long pStart)
  code
  if ~self.compileRegex(pRegex) then return 0.
  return self.replace(pText, pReplacement, pStart)

vitRegex.replace Procedure(StringTheory pText, *string pRegex, string pReplacement, long pStart)
  code
  if ~self.compileRegex(pRegex) then return 0.
  return self.replace(pText, pReplacement, pStart)

vitRegex.replace Procedure(StringTheory pText, StringTheory pRegex, string pReplacement, long pStart=1)
  code
  if ~self.compileRegex(pRegex) then return 0.
  return self.replace(pText, pReplacement, pStart)

!===============================================================================
! VitRegex.replace - Replace All Matches
!===============================================================================
! Replaces all occurrences of the pattern with the replacement string.
! Replacement string can contain:
!   $0 or $& = full match
!   $1-$n = captured groups (can be large number eg $123 or whatever)
!   ${name} = named groups
!   $$ = literal $ character
!
! OPTIMISATION:
!   This method pre-compiles the replacement template into a binary format
!   stored in stTemplate. This prevents re-parsing the '$' tokens for every
!   single match found, which significantly speeds up large replacement jobs.
!
! RETURNS the number of replacements made.
!===============================================================================
vitRegex.replace Procedure(StringTheory pText, string pReplacement, long pStart=1) !, long, proc  ! uses precompiled regex
!===============================================================================
x               long,auto
matchPos        long,auto
count           long(0)                                                            ! not auto!
i               long,auto
j               long,auto
grpIdx          long,auto
nameEnd         long,auto
litStart        long,auto
isTag           bool,auto
tagType         long,auto                                                          ! 1=Group($0..9+), 2=Named(${{)
len             long,auto
sVal            string(4),over(len)
firstMatch      bool,auto
kEmpty          long                                                               ! the place of the last match, when that was an empty one (0 = it took text)
lowerTextBuilt  bool,auto
stOut           &StringTheory
stTemplate      &StringTheory
c               string(1),auto
b               byte,over(c)
depthHit        bool(false)                                                        ! a search of this call reached the depth limit
flowHit         bool(false)                                                        ! a search of this call passed maxFlowSteps
gzippedWas      long,auto                                                          ! the settings of pText
base64Was       long,auto
encodingWas     long,auto
endianWas       long,auto
codePageWas     long,auto
  code
  if pText &= null then vrNullText(self, 'findPos') ; return 0.
  if self.lowerTextNeeded
    self.lowerText &= self.getStFromPool()
    self.lowerText.setValue(pText)
    vrLowerSt(self.lowerText)
    lowerTextBuilt = true
  else
    lowerTextBuilt = false
  end

  matchPos = self.findPos(pText, pStart)
  if self.recursionExceeded then depthHit = true.
  if self.flowStepsExceeded then flowHit = true.
  if ~matchPos
    if lowerTextBuilt then self.lowerText &= self.returnStToPool(self.lowerText).
    return 0                                                               ! bail early if no match at all
  end

  !-----------------------------------------------------------------------------
  ! PRE-COMPILE REPLACEMENT TEMPLATE
  !-----------------------------------------------------------------------------
  ! Format: Type (1 byte) + Length/Index + Data
  ! Types:
  !   'L' : Literal string -> L + 4-byte Length + Content
  !   'G' : Group Index    -> G + 4-byte Index
  !   'N' : Named Group    -> N + 4-byte Length + NameContent
  !-----------------------------------------------------------------------------
  stTemplate &= self.getStFromPool()
  stOut      &= self.getStFromPool()

  litStart = 1

  i = 1
  loop while i <= size(pReplacement)
    c = pReplacement[i]
    isTag = false
    tagType = 0

    if c = '$' and i < size(pReplacement)
      !-------------------------------------------------------------------------
      ! CHECK FOR $$ (LITERAL DOLLAR SIGN)
      !-------------------------------------------------------------------------
      if pReplacement[i+1] = '$'
        ! $$ = literal $
        ! Flush any pending literal block first
        if i > litStart
          len = i - litStart
          stTemplate.append('L' & sval & pReplacement[litStart : i-1])
        end

        ! Append literal $ as a literal block
        len = 1
        stTemplate.append('L' & sval & '$')
        i += 2                                                             ! Skip both $ characters
        litStart = i
        cycle
      end

      !-------------------------------------------------------------------------
      ! Check what kind of tag it is
      !-------------------------------------------------------------------------
      case val(pReplacement[i+1])
      of 38                                                                ! '&'
        isTag = true
        tagType = 1
        grpIdx = 0
        j = i + 2

      of 48 to 57                                                          ! '0' to '9'
        isTag = true
        tagType = 1
        grpIdx = 0
        j = i + 1
        loop while j <= size(pReplacement)
          if val(pReplacement[j]) >= 48 and val(pReplacement[j]) <= 57
            if grpIdx < 100000000                                          ! stop growing before a LONG can wrap: no group has so high a number
              grpIdx = grpIdx * 10 + (val(pReplacement[j]) - 48)
            end
            j += 1
          else
            break
          end
        end

      of 123                                                               ! '{{' in ${{name}
        ! Check for ${{name} - Find closing }
        nameEnd = i + 2
        loop while nameEnd <= size(pReplacement)
          case val(pReplacement[nameEnd])
          of 0 to 32 orof 36 orof 92 orof 123 orof 125                     ! a blank, $ \ {{ } : not part of a name
            break
          end
          nameEnd += 1
        end
        ! ${{} and ${{a b} are not tags and stay as text
        if nameEnd > i + 2 and nameEnd <= size(pReplacement) and pReplacement[nameEnd] = '}'
          nameEnd -= 1
          isTag = true
          tagType = 2
        end
      end                                                                  ! case
    end

    if isTag
      ! Flush any pending literal block before this tag
      if i > litStart
        len = i - litStart
        stTemplate.append('L' & sval & pReplacement[litStart : i-1])
      end

      ! Append the Tag itself
      if tagType = 1
        ! Group Index ($0-$9+ or $&) encoded as 4-byte long via sVal overlay
        len = grpIdx
        stTemplate.append('G' & sval)
        i = j
      else
        ! Named Group ${{name}  where name = pReplacement[i+2 : nameEnd]
        len = nameEnd - (i+2) + 1
        stTemplate.append('N' & sval & pReplacement[i+2 : nameEnd])
        i = nameEnd + 2
      end

      ! Reset literal start to position after tag
      litStart = i
    else
      ! Not a tag, continue scanning to build larger literal block
      i += 1
    end                                                                    !if
  end                                                                      !loop

  ! Flush any remaining literal block at the end
  if i > litStart
    len = i - litStart
    stTemplate.append('L' & sval & pReplacement[litStart : i-1])
  end

  !-----------------------------------------------------------------------------
  ! EXECUTE REPLACEMENT
  !-----------------------------------------------------------------------------
  if pStart > 1 then stOut.append(pText.valuePtr[1 : pStart - 1]).         ! the text before pStart is kept as it is
  x = pStart
  firstMatch = true                                                        ! note: first match already found above
  self.textHeld = true                                                     ! getNamedGroup need not ask whether the text is still there
  loop while x <= pText._dataend + 1
    if firstMatch
      firstMatch = false                                                   ! use pre-found first match - matchPos and matchGroups already set
    else
      ! Find next match
      self.keepWarning = true                                              ! a limit message of an earlier search of this call stays
      matchPos = self.findPos(pText, x)
      if self.recursionExceeded then depthHit = true.
      if self.flowStepsExceeded then flowHit = true.
      if ~matchPos then break.                                             ! No more matches
    end

    ! the same empty match again, after a \K step back: not taken twice, on from the next place. The same for an empty
    ! match between a CR and its LF after one before the CR (but not when the CR itself was taken, before a \K)
    if matchPos = kEmpty or (matchPos = kEmpty + 1 and vrCrLfAt(pText, kEmpty) and (self.kAnchorPos < 1 or self.matchAttemptStart = matchPos))
      get(self.matchGroups, 1)
      if self.matchGroups.endPos < matchPos
        if matchPos <= pText._dataend then stOut.append(pText.valuePtr[x : matchPos]).
        x = matchPos + 1
        cycle
      end
    end

    count += 1

    ! Copy text before the match
    if matchPos > x
      stOut.append(pText.valuePtr[x : matchPos - 1])
    end

    ! Process compiled template
    i = 1
    loop while i <= stTemplate._dataEnd
      c = stTemplate.valuePtr[i]
      i += 1
      case b                                                               ! val(c)
      of 76                                                                ! 'L' ! Literal
        ! Read 4-byte length (long value)
        sval = stTemplate.valuePtr[i : i+3]                                ! get len
        i += 4
        ! Read content - remember sval is 4 char string OVER len (long)
        stOut.append(stTemplate.valuePtr[i : i+len-1])
        i += len

      of 71                                                                ! 'G' ! Group Index
        ! Read 4-byte length to get group index
        sval = stTemplate.valuePtr[i : i+3]
        grpIdx = len + 1                                                   ! Convert 0-based group to 1-based queue index
        i += 4

        if grpIdx <= records(self.matchGroups)
          get(self.matchGroups, grpIdx)
          if self.matchGroups.startPos > 0                        and      |
             self.matchGroups.endPos <= size(self.matchedText)    and      |
             self.matchGroups.endPos >= self.matchGroups.startPos          !  zero-width matches (end < start)
            stOut.append(self.matchedText[self.matchGroups.startPos : self.matchGroups.endPos])
          end
        end

      of 78                                                                ! 'N' ! Named Group
        ! Read 4-byte length
        sval = stTemplate.valuePtr[i : i+3]
        i += 4
        ! Read name and lookup
        stOut.append(self.getNamedGroup(stTemplate.valuePtr[i : i+Len-1]))
        i += len
      end                                                                  !case
    end                                                                    !loop

    ! Get match end position
    get(self.matchGroups, 1)

    ! Handle zero-width matches
    if self.matchGroups.endPos < matchPos
      if self.kAnchorPos > 0 and self.matchAttemptStart < matchPos
        ! Text was matched BEFORE a \K (foo\K): go on from the \K, there is no character to step over
        x = matchPos
      else
        ! Zero-width match - include the character at matchPos
        if matchPos <= pText._dataend
          stOut.append(pText.valuePtr[matchPos])
        end
        x = matchPos + 1
      end
      kEmpty = matchPos
    else
      ! Normal match - continue after match end
      x = self.matchGroups.endPos + 1
      kEmpty = 0
    end
  end                                                                      !loop

  self.textHeld = false
  ! what every search of this call met, not only the last
  self.recursionExceeded = depthHit
  self.flowStepsExceeded = flowHit

  stTemplate &= self.returnStToPool(stTemplate)

  ! Append any remaining text
  if x and x <= pText._dataend
    stOut.append(pText.valuePtr[x : pText._dataend])
  end

  ! Replace original text with result
  self.matchedText &= null                                                 ! the text the groups point into is about to be replaced
  self.initialiseMatchGroups()
  gzippedWas  = pText.gzipped                                              ! _stealValue takes the settings of stOut too: the caller's own are kept
  base64Was   = pText.base64
  encodingWas = pText.encoding
  endianWas   = pText.endian
  codePageWas = pText.codePage
  pText._stealValue(stOut)
  pText.gzipped  = gzippedWas
  pText.base64   = base64Was
  pText.encoding = encodingWas
  pText.endian   = endianWas
  pText.codePage = codePageWas
  stOut &= self.returnStToPool(stOut)

  if lowerTextBuilt
    self.lowerText &= self.returnStToPool(self.lowerText)
  end

  return count

!===============================================================================
! VitRegex.tryMatch - Core Recursive Matching Engine
!===============================================================================
! This is the heart of the regex engine. Uses recursive backtracking to
! try all possible match paths until it finds a match or exhausts all options.
!
! ALGORITHM OVERVIEW:
! 1. Check if we've reached the end of pattern (success!)
! 2. Get current pattern token
! 3. Handle special token types:
!    - 'Q' = Zero-width assertions (lookahead/lookbehind)
!    - 'G' = Groups (opening/closing parentheses)
!    - 'R' = Backreferences
!    - 'O' = Alternation
! 4. Handle quantifiers (greedy, lazy, possessive)
! 5. Handle simple matches (literals, character classes, anchors)
! 6. On failure, try alternation if available
!
! PARAMETERS:
!   pText      - The text being matched
!   textPos    - Current position in text (1-based)
!   patternPos - Current position in pattern tokens (1-based)
!   patternEnd - Last pattern position to consider (0 = use all)
!
! RETURNS:
!   true if match succeeds from this position
!   false if no match possible
!
! NOTE: This function is RECURSIVE. Each call may spawn multiple
! recursive calls for quantifiers, alternation, and nested groups.
!
!===============================================================================
vitRegex.tryMatch  Procedure(*string pText, long textPos, long patternPos=1, long patternEnd=0, long depth=0, long startMatchIdx=0, long textEnd=0) !, bool
!===============================================================================
len                long,auto
matchCount         long                       ! not auto
chainFails         long,auto                  ! Strategy 2: see greedyPhase
scanPos            long,auto
nextAlt            long,auto
bracketPos         long,auto
thisGroupID        long,auto
refIdx             long,auto
refLen             long,auto
lookbackPos        long,auto
qMin               long,auto
qMax               long,auto
oldStart           long,auto
oldEnd             long,auto
foundStackEntry    long,auto
oldKAnchorPos      long,auto
! Strategy 2: the first and the last capturing group inside the group,
!   the place in capArray below its saved captures, and how many longs
!   one set of them takes (the opening-bracket arm uses none of the
!   four locals they lie over)
capFirst           long,over(refIdx)
capLast            long,over(refLen)
capBase            long,over(lookbackPos)
capW               long,over(foundStackEntry)
lazyMax            long,over(oldKAnchorPos)   ! Strategy 2: the maximum of a lazy group
nextPos            long,auto
checkPos           long,auto
x                  long,auto
z                  long,auto
assertionType      string(3),auto
c                  string(1),auto
b                  byte,over(c)
cChar              string(1),auto
bChar              byte,over(cChar)
!----------------
flags              byte(0)                    ! packed booleans - see tM_* equates in inc file
! flags byte replaces the following six bools so 24 bytes reduced to 1
!matched            bool,auto
!qIsLazy            bool,auto
!qIsAtomic          bool,auto
!retVal             bool,auto
!assertionOk        bool,auto
!isAtomicGroup      bool,auto
!----------------
  code

  ! A program that calls tryMatch by itself may give another text each time: what an earlier call noted does not hold then
  if depth = 0
    if ~self.memoValid
      self.flowMemoStamp += 1
      self.flowMemoFrom = self.limitFallbacks
    end
    self.memoValid = false
    self.callAt = 0
  end

startAgain                                                                              ! tryNextAlt comes back here, with patternPos on the next alternative
  ! A limit was met: every call ends at once, until a repeated group that can be matched another way forgets it
  ! (see limitFallback) or findPos gives no match. Nothing found while it stands could be trusted.
  if self.recursionExceeded then return false.

  ! Guard against deep recursion - could be either innocent or malicious
  ! Note: user (programmer) can alter max depth allowed if desired
  if depth > self.maxRecursionDepth
    self.recursionExceeded = true
    self.lastError.setValue('[VitRegex.tryMatch] Pattern too complex - recursion limit exceeded')
    self.lastError.trace()
    return false
  end

  ! Guard against a search that takes too long at one place: the depth limit bounds how deep it goes, not how
  ! much work it does, and a pattern such as (?:a|ab?){30}c can try a thousand million ways
  self.matchSteps += 1
  if self.matchSteps > self.maxMatchSteps
    self.recursionExceeded = true                                                       ! findPos gives no match and stops searching
    self.lastError.setValue('[VitRegex.tryMatch] maxMatchSteps passed at one place: the search was stopped, and a match may have been missed')
    return false
  end

  ! The limit over the whole call, when the program has set one: the clock is read once in 256 steps
  if self.maxSearchTime > 0
    self.timeSteps += 1
    if ~band(self.timeSteps, 255) and self.timeIsUp() then return false.
  end

  len = size(pText)
  if textEnd > 0 and textEnd < len then len = textEnd.                                  ! constrain for lookbehind sub-match
  if self.lookbehindPatEnd and self.lookbehindEnd < len then len = self.lookbehindEnd.  ! inside a lookbehind the text stops where the lookbehind stands
  if patternEnd = 0 then patternEnd = records(self.patterns).

  !-----------------------------------------------------------------------------
  ! BASE case: Pattern completely matched
  !-----------------------------------------------------------------------------
  if patternPos > patternEnd
    !---------------------------------------------------------------------------
    ! THE END OF A RECURSION: the group that a (?1) called has matched (see the M arm)
    !---------------------------------------------------------------------------
    ! The innermost call that is open waits for the end of its group, and this is it. (The contents of a lookaround and of
    ! an atomic or repeated group matched by itself have an end of their own, which is never that of a group they stand
    ! in. Only X{n,}+ is matched up to its closing bracket, which may be the last token of the called group: while
    ! that is done possessiveOpen is set.) The call is taken off, the captures are again what they were
    ! before it, and the pattern goes on after the call. When that fails the call is open again, with the captures it
    ! had, and the answer "no" goes back INTO the called group, which then tries its other ways.
    !---------------------------------------------------------------------------
    if self.callAt and ~self.possessiveOpen
      if self.capArray.get(self.callAt + 5) = patternEnd
        z       = self.callAt                                                           ! the call
        capBase = self.capTop
        x       = self.capCount * 3                                                     ! the captures, and where the groups that are open began
        self.capArray.set(capBase + x, 0)                                               ! (room first: the memory may move)
        vrMemCpy(address(self.capArray.intArraySt.valuePtr) + bshift(capBase, 2), self.capAddr, bshift(x, 2))
        vrMemCpy(self.capAddr, address(self.capArray.intArraySt.valuePtr) + bshift(z + 6, 2), bshift(x, 2))
        self.capTop         = capBase + x
        self.callAt         = self.capArray.get(z)
        self.possessiveOpen = self.capArray.get(z + 6)
        if self.tryMatch(pText, textPos, self.capArray.get(z + 3) + 1, self.capArray.get(z + 4), depth+1, startMatchIdx + matchCount) then return true.
        self.possessiveOpen = 0
        self.callAt         = z
        self.capTop         = capBase
        vrMemCpy(self.capAddr, address(self.capArray.intArraySt.valuePtr) + bshift(capBase, 2), bshift(x, 2))
        return false
      end
    end

    ! The contents of a lookbehind must end exactly where the lookbehind stands
    if self.lookbehindPatEnd and patternEnd = self.lookbehindPatEnd and textPos - 1 <> self.lookbehindEnd then return false.
    ! Success! Record the end position of the full match
    x = textPos - 1
    poke(self.capAddr + 4, x)                                                           ! Group 0
    ! The captures are kept in memory while the search runs (two longs a group, the start of group n at
    ! capAddr + 8 * n, its end 4 further on). At the end of the WHOLE pattern they go into matchGroups. Nothing
    ! changes a capture after that: this "yes" is handed up by every call that waits, as its own answer.
    ! (The end of a part - the contents of a lookaround, one repetition of a group - stops before lastToken;
    ! only a possessive counted group that ends the pattern comes here early, and then once more at the end.)
    if patternEnd = self.lastToken then self.storeMatchGroups().
    return true
  end

  ! Get current pattern token
  get(self.patterns, patternPos)
  c = self.patterns.tokenType
  if ~band(flags, tM_chained) then nextAlt = self.patterns.altNext.                     ! where to go on if this token fails (kept from the first token while single tokens are matched one after another)
  ! A list of alternatives that each begin with a literal, as cat|dog|cow (see analyseAltLists). Only an alternative
  ! whose literal begins with the character that stands here can match: each of the others would fail at this, its
  ! first token, and change nothing. So from the first alternative the search goes straight to the first one that
  ! begins with this character (when there is none, every alternative has failed), and when this one fails later
  ! it goes on to the next one that begins with the same character. (x and z are free here.)
  if self.patterns.altSame and ~band(flags, tM_chained) and textPos > 0 and textPos <= len
    z = val(pText[textPos])
    if self.patterns.altTab
      peek(address(self.altTabs.valuePtr) + self.patterns.altTab - 1 + bshift(z, 2), x)
      if x = 0 or x > patternEnd then return false.
      if x <> patternPos
        patternPos = x
        get(self.patterns, patternPos)
      end
    end
    if z = val(self.patterns.value.valuePtr[1]) or (self.patterns.noCase and foldLower[z + 1] = self.patterns.value.valuePtr[1])
      nextAlt = self.patterns.altSame
      if nextAlt < 0 then nextAlt = 0.
    end
  end

  !-----------------------------------------------------------------------------
  ! HANDLE SPECIAL TOKEN TYPES
  !-----------------------------------------------------------------------------
  ! (a backreference with a quantifier is matched by the quantifier section below, not by the R arm)
  case choose(b = 82 and (self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 or self.patterns.isLazy or self.patterns.isAtomic), 0, b)
  !-----------------------------------------------------------------------------
  ! 'Q' - ZERO-WIDTH ASSERTIONS (Lookahead ?= / Lookbehind ?<=)
  !-----------------------------------------------------------------------------
  ! These don't consume characters - they just check if a pattern matches
  ! (or doesn't match) at the current position or behind it.
  !
  ! Types:
  !    '=' = Positive lookahead (?=...)
  !    '!' = Negative lookahead (?!...)
  !    '<=' = Positive lookbehind (?<=...)
  !    '<!' = Negative lookbehind (?<!...)      note: remember to "double up" < in strings to '<<'
  !-----------------------------------------------------------------------------
  of 81                                                                                 ! 'Q'

    ! The test of a condition, (?(1)a|b): it has no contents (see newForms in compileRegex). setsAt is the number of the group
    if self.patterns.value.valuePtr[1] = '?'
      bracketPos = self.patterns.linkIndex
      x = self.patterns.setsAt
      z = 0
      case val(self.patterns.value.valuePtr[2])
      of 78                                                                             ! 'N': has the group matched?
        if x < self.capCount then peek(self.capAddr + bshift(x, 3), z).
        if ~z and self.patterns.value.valuePtr[3] <> '#'                                ! by name: another group of that name counts too
          loop x = x + 1 to self.groupNames.records()
            if self.groupNames.getLine(x) = self.patterns.value.valuePtr[3 : self.patterns.value._dataEnd] then peek(self.capAddr + bshift(x, 3), z).
            if z then break.
          end
        end
      of 82                                                                             ! 'R': are we in a recursion, of that group?
        if self.callAt then z = choose(~x or self.capArray.get(self.callAt + 1) = x).
      end                                                                               ! ('F' never)
      if z
        if self.tryMatch(pText, textPos, bracketPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
      end
      goto tryNextAlt
    end

    assertionType = choose(self.patterns.value._dataEnd=0,'',self.patterns.value.valuePtr[1 : self.patterns.value._dataEnd])
    bracketPos    = self.patterns.linkIndex
    oldKAnchorPos = self.kAnchorPos                                                     ! a \K inside an assertion does not move the reported start
    oldStart      = self.lookbehindPatEnd                                               ! the lookbehind we may already be inside (oldStart, oldEnd: free here)
    oldEnd        = self.lookbehindEnd
    flags = band(flags, bxor(tM_assertionOk, 0FFh))                                     ! assertionOk = false
    ! The captures of the capturing groups inside the assertion are saved first: a negative assertion keeps
    ! none, and a positive one keeps them only while what follows it matches. checkPos keeps their place,
    ! as capBase lies over lookbackPos, which the lookbehind below uses.
    do capFind                                                                          ! (it leaves the assertion's token read: the lookbehind reads its lengths)
    checkPos = self.capTop                                                              ! (kept also when there is no group inside: what the contents save is given back below)
    if capFirst
      capBase = self.capTop
      do capSave
      checkPos = capBase
    end

    !---------------------------------------------------------------------------
    ! LOOKAHEAD: (?=...) and (?!...)
    !---------------------------------------------------------------------------
    case assertionType
    of '='
      self.lookbehindPatEnd = 0                                                         ! a lookahead looks forward freely, even inside a lookbehind
      if self.tryMatch(pText, textPos, patternPos+1, bracketPos-1, depth+1, startMatchIdx + matchCount) then flags = bor(flags, tM_assertionOk).
    of '!'
      self.lookbehindPatEnd = 0                                                         ! (as above)
      scanPos = self.limitFallbacks                                                     ! (scanPos is free here: only Strategy 2 uses it)
      if ~self.tryMatch(pText, textPos, patternPos+1, bracketPos-1, depth+1, startMatchIdx + matchCount)
        if self.limitFallbacks = scanPos and ~self.recursionExceeded
          flags = bor(flags, tM_assertionOk)
        else
          do untrustedNo                                                                ! the contents met a limit: their "no" may be wrong
        end
      end

    !---------------------------------------------------------------------------
    ! LOOKBEHIND: (?<=...) and (?<!...)
    !---------------------------------------------------------------------------
    of '<<=' orof '<<!'
      x = self.patterns.minLen
      z = choose(self.patterns.maxLen = -1, textPos - 1, self.patterns.maxLen)

      ! The contents must END exactly at textPos - 1. That limit is kept in the object, so that EVERY
      ! token of the contents sees a text that stops there (a greedy token cannot run past it) and so
      ! that the end of the contents is only accepted at the limit (see the BASE case): a way of
      ! matching that ends short is given up and the next way is tried.
      self.lookbehindPatEnd = bracketPos - 1
      self.lookbehindEnd    = textPos - 1
      nextPos = self.patterns.setsAt                                                    ! the table of its character sets (nextPos is free here)

      ! The character before this place must be one that the contents can end with: if not, no start needs a try
      if x and textPos > 1
        if ~band(val(self.lbSets.valuePtr[nextPos + val(pText[textPos - 1])]), 4) then z = x - 1. ! (the loop below makes no pass)
        ! The same for the characters before it, as far as the contents end with characters that are known
        ! (qMin, qMax are free here: the place counted back, and its bit in the table)
        qMax = 4
        loop qMin = 2 to val(self.lbSets.valuePtr[nextPos + 256])
          if qMin >= textPos or z < x then break.
          qMax += qMax
          if ~band(val(self.lbSets.valuePtr[nextPos + val(pText[textPos - qMin])]), qMax) then z = x - 1.
        end
      end

      qMax = val(self.lbSets.valuePtr[nextPos + 257])                                   ! 1, 2: the contents begin with ^ or \A (qMax is free from here on)
      scanPos = self.limitFallbacks                                                     ! (as for (?! above)
      loop lookbackPos = textPos - x to textPos - z by -1
        if lookbackPos < 1
          break
        end

        ! A character that the contents cannot hold: a start here, or before it, cannot match.
        ! A character that they can hold but cannot start with: a start here cannot match, because the first
        ! character the contents take is the one at their start. It is passed over and the next start is
        ! tried, so the starts that are tried keep their order and each gives what it gave.
        if z > x and lookbackPos < textPos
          cChar = self.lbSets.valuePtr[nextPos + val(pText[lookbackPos])]               ! (cChar is free here)
          if ~band(bChar, 1) then break.
          if ~band(bChar, 2) then cycle.
        end

        ! The contents begin with ^ or \A. At a start where that cannot hold the call would fail at its first
        ! token, in every alternative, and leave nothing behind: it is not made. (1 = they hold at the first
        ! character only; 2 = a multiline ^ is among them, which also holds after a line break and nowhere else.)
        if qMax and lookbackPos > 1
          if qMax = 1 then cycle.
          if pText[lookbackPos - 1] <> '<13>' and pText[lookbackPos - 1] <> '<10>' then cycle.
        end

        if self.tryMatch(pText, lookbackPos, patternPos+1, bracketPos-1, depth+1, startMatchIdx + matchCount)
          peek(self.capAddr + 4, qMin)                                                  ! where the contents ended: the end of Group 0 (qMin is free here)

          ! CRITICAL CHECK: The match must end EXACTLY at the current position (textPos - 1)
          ! If it ends earlier or later, it's not a valid lookbehind for *this* position.
          if qMin = textPos - 1
            flags = bor(flags, tM_assertionOk)                                          ! assertionOk = true
            break
          else
          end
        end
        if self.recursionExceeded then break.                                           ! a limit was met: every further call would end at once
      end

      if assertionType = '<<!'
        if ~band(flags, tM_assertionOk) and (self.limitFallbacks <> scanPos or self.recursionExceeded)
          do untrustedNo                                                                ! (as for (?! above)
        else
          flags = bxor(flags, tM_assertionOk)                                           ! toggle assertionOk (invert for negative lookbehind)
        end
      end
    else
    end

    self.kAnchorPos       = oldKAnchorPos
    self.lookbehindPatEnd = oldStart
    self.lookbehindEnd    = oldEnd
    ! The contents are done with, whatever they answered: what they saved is given back, so that an assertion
    ! tried at many places of a long text does not take more memory at each of them. Only the set saved above
    ! stays, when there is one.
    self.capTop = checkPos
    if capFirst then self.capTop += capW.
    if capFirst and (assertionType[1] = '!' or assertionType[2] = '!')                  ! a negative assertion keeps no capture
      capBase = checkPos
      z = 0
      do capPut
    end

    !---------------------------------------------------------------------------
    ! PROGRESSION
    !---------------------------------------------------------------------------
    if band(flags, tM_assertionOk)                                                      ! if assertionOk
      if self.tryMatch(pText, textPos, bracketPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
    end
    if capFirst                                                                         ! the captures inside as they were before the assertion
      capBase = checkPos
      z = 0
      do capPut
    end
    self.capTop = checkPos
    ! The assertion was not satisfied, or what follows it failed: the next alternative
    ! (there is one only if the assertion is the first token of this alternative)
    goto tryNextAlt

  !-----------------------------------------------------------------------------
  ! 'M' - RECURSION: the group setsAt is matched here, (?1) (?&name), or the whole pattern, (?R)
  !-----------------------------------------------------------------------------
  ! Its contents, the tokens capFirst to capLast, are matched with their last token as the end. The BASE case above goes on after the call when that
  ! end is reached. What the group captures inside the call does not stay. The call is kept in capArray from callAt on:
  !   +0 the call it was made in, +1 the group, +2 the place in the text, +3 this token, +4 the end of the pattern
  !   here, +5 the last token of the group, +6 possessiveOpen (X{n,}+ around the call does not concern the
  !   inside of it), then all the captures and the places where the open groups began (three longs a group), and last the
  !   number of calls of this group that are open at this place of the text and count together, this one included,
  !   then whether this call stands inside a lookaround or an atomic part of the group around it, and whether one of the
  !   calls that count together does
  !-----------------------------------------------------------------------------
  of 77                                                                                 ! 'M'
    x          = self.patterns.setsAt
    bracketPos = self.patterns.capFirst
    nextPos    = self.patterns.capLast
    ! The same group called again and again at the same place, inside itself, as in (a|(?1)b) after the a has failed. Each of
    ! these calls, when its group has matched, must take text before the one around it can end in another way. So more
    ! of them than there are characters left give nothing that fewer do not give: this way fails, and the search goes on.
    ! In a lookaround or an atomic part, as in ((?!(?1))|x), such an endless chain has no answer: the search stops with a message.
    ! (A call stands in one when it is not matched up to the end of the group that was called last: qMin. qMax: one of the chain does.)
    ! (With a backreference or a condition on a group in the pattern a call can go another way than the one around it, as other
    ! groups have matched by then: then only the calls that began with the same captures count. A chain of calls that all
    ! differ ends at maxRecursionDepth or maxMatchSteps, with their message. Only the nearest 64 calls are compared, or a long
    ! chain would take very long. One further back is not counted: the chain is then only stopped later, never too soon.)
    z        = self.callAt
    refLen   = self.capCount * 3
    checkPos = 1
    refIdx   = false
    qMin     = false
    if z
      if self.possessiveOpen or patternEnd <> self.capArray.get(z + 5) then qMin = true.
    end
    qMax    = qMin
    scanPos = 0
    loop while z
      if self.capArray.get(z + 2) <> textPos then break.
      if self.plainSearch = 2
        scanPos += 1
        if scanPos > 64 then break.
      end
      if self.capArray.get(z + 1) = x
        refIdx = true
        if self.plainSearch < 2 or vrMemCmp(address(self.capArray.intArraySt.valuePtr) + bshift(z + 8, 2), self.capAddr + 8, bshift(self.capCount - 1, 3)) = 0
          if self.capArray.get(z + 9 + refLen) then qMax = true.
          checkPos = self.capArray.get(z + 7 + refLen) + 1                              ! (Group 0 is left out of the comparison: its place is used for other things)
          break
        end
      end
      if self.capArray.get(z + 8 + refLen) then qMax = true.
      self.matchSteps += 1
      z = self.capArray.get(z)
    end
    if checkPos = 1 then qMax = false.                                                  ! (the first of a chain: where the whole chain stands does not matter)
    if checkPos > 1 and checkPos > size(pText) - textPos + self.capCount + 3
      if ~qMax then goto tryNextAlt.
      self.recursionExceeded = true
      self.matchSteps        = self.maxMatchSteps + 1                                   ! (a repeated group around this does not go on, see limitFallback)
      self.lastError.setValue('[VitRegex.tryMatch] Endless recursion: a group calls itself at the same place inside a lookaround or an atomic part: the search was stopped')
      return false
    end
    if refIdx
      self.matchSteps += 200                                                            ! (two such calls in one group can go on in very many ways: maxMatchSteps comes sooner)
    end
    capBase = self.capTop
    self.capArray.set(capBase + 10 + refLen, qMax)                                      ! (the last one first: room for all of it)
    self.capArray.set(capBase + 9 + refLen, qMin)
    self.capArray.set(capBase + 8 + refLen, checkPos)
    self.capArray.set(capBase + 1, self.callAt)
    self.capArray.set(capBase + 2, x)
    self.capArray.set(capBase + 3, textPos)
    self.capArray.set(capBase + 4, patternPos)
    self.capArray.set(capBase + 5, patternEnd)
    self.capArray.set(capBase + 6, nextPos)
    self.capArray.set(capBase + 7, self.possessiveOpen)
    vrMemCpy(address(self.capArray.intArraySt.valuePtr) + bshift(capBase + 7, 2), self.capAddr, bshift(refLen, 2))
    self.capTop         = capBase + 10 + refLen
    self.callAt         = capBase + 1
    self.possessiveOpen = 0
    scanPos = self.stackTop
    if self.tryMatch(pText, textPos, bracketPos, nextPos, depth+1, startMatchIdx + matchCount) then return true.
    self.stackTop       = scanPos
    self.callAt         = self.capArray.get(capBase + 1)
    self.possessiveOpen = self.capArray.get(capBase + 7)
    vrMemCpy(self.capAddr, address(self.capArray.intArraySt.valuePtr) + bshift(capBase + 7, 2), bshift(refLen, 2))
    self.capTop         = capBase
    goto tryNextAlt

  !-----------------------------------------------------------------------------
  ! 'G' - GROUP HANDLING (Opening or Closing Parenthesis)
  !-----------------------------------------------------------------------------
  ! Groups can have quantifiers: (pattern){n,m}
  ! quantifiers are stored on the CLOSING bracket token
  !-----------------------------------------------------------------------------
  of 71                                                                                 ! 'G'
    if self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '('
      !-------------------------------------------------------------------------
      ! OPENING BRACKET: (
      !-------------------------------------------------------------------------
      thisGroupID = self.patterns.groupID
      flags = band(flags, bxor(tM_isAtomicGroup, 0FFh))                                 ! clear isAtomicGroup
      if self.patterns.isAtomic then flags = bor(flags, tM_isAtomicGroup).

      ! Use pre-calculated link index
      bracketPos  = self.patterns.linkIndex

      ! Get quantifiers from the CLOSING bracket
      get(self.patterns, bracketPos)
      qMin = self.patterns.quantMin
      qMax = self.patterns.quantMax
      flags = band(flags, bxor(bor(tM_qIsAtomic, tM_qIsLazy), 0FFh))                    ! clear qIsAtomic and qIsLazy
      if self.patterns.isAtomic then flags = bor(flags, tM_qIsAtomic).
      if self.patterns.isLazy   then flags = bor(flags, tM_qIsLazy).

      !-------------------------------------------------------------------------
      ! A POSSESSIVE COUNTED GROUP X{n,m}+ (n > 1) is (?>X{n,m}): the repetitions may backtrack into each other
      ! until the count is met, and only the finished match is kept. Strategy 2 below matches each repetition by
      ! itself, which is right for (?>X){n,m} but misses (?:a|ab){2}+c on abac. So the first n are matched here as X{n},
      ! up to the closing bracket, and the first way found is kept. Once the count is met a repetition that fails only
      ! ends the group, so the others are added one by one, with no depth used. The rest of the pattern follows with
      ! no way back into the group. (With n = 0 or 1 Strategy 2 gives the same result.)
      !-------------------------------------------------------------------------
      if band(flags, tM_qIsAtomic) and ~band(flags, tM_isAtomicGroup) and qMin > 1
        if self.possessiveOpen = patternPos
          flags = band(flags, bxor(tM_qIsAtomic, 0FFh))                                 ! (called from below: match it as X{n})
          qMax  = qMin
        else
          oldStart = 0
          oldEnd   = 0
          if thisGroupID > 0 and thisGroupID < self.capCount
            peek(self.capAddr + bshift(thisGroupID, 3), oldStart)
            peek(self.capAddr + bshift(thisGroupID, 3) + 4, oldEnd)
          end
          matchCount = 0
          do capFind
          capBase = self.capTop
          do capSave                                                                    ! the captures inside and the \K start, as they are now
          scanPos = self.possessiveOpen                                                 ! (scanPos and nextPos are free here)
          self.possessiveOpen = patternPos
          nextPos = 0
          self.lastRepStart = 0
          nextAlt = self.lookbehindPatEnd                                               ! (nextAlt is free here)
          if nextAlt then self.lookbehindPatEnd = -1.                                   ! the end of this group is not the end of the lookbehind it may stand in
          if self.tryMatch(pText, textPos, patternPos, bracketPos, depth+1, startMatchIdx)
            peek(self.capAddr + 4, nextPos)                                             ! where the group ended
            nextPos += 1
            if self.lastRepStart = nextPos then qMax = qMin.                            ! the n-th repetition matched nothing: that ends the group, as it ends X{n,m}
          end
          self.possessiveOpen = scanPos
          if nextPos and qMax <> qMin and ~self.recursionExceeded
            ! The repetitions past the count: checkPos counts them, and the state after the latest is saved as number 1
            checkPos   = qMin
            matchCount = 1
            do capSave
            loop while qMax = -1 or checkPos < qMax
              scanPos = nextPos
              if ~self.tryMatch(pText, scanPos, patternPos+1, bracketPos-1, depth+1, startMatchIdx) then break.
              peek(self.capAddr + 4, nextPos)
              nextPos  += 1
              checkPos += 1
              if thisGroupID > 0 and thisGroupID < self.capCount
                poke(self.capAddr + bshift(thisGroupID, 3), scanPos)
                x = nextPos - 1
                poke(self.capAddr + bshift(thisGroupID, 3) + 4, x)
              end
              do capSave
              if nextPos = scanPos then break.                                          ! it matched nothing: more of them would change nothing
            end
            z = 1
            do capPut                                                                   ! what the repetition that failed captured goes
            matchCount = 0
          end
          self.lookbehindPatEnd = nextAlt
          if nextPos and ~self.recursionExceeded
            if self.tryMatch(pText, nextPos, bracketPos+1, patternEnd, depth+1, startMatchIdx) then return true.
          end
          z = 0
          do capPut                                                                     ! nothing is left behind by the attempt that failed
          self.capTop = capBase
          do restoreCapture
          get(self.patterns, patternPos)
          nextAlt = self.patterns.altNext                                               ! (nextAlt was used for something else above)
          goto tryNextAlt
        end
      end

      !-------------------------------------------------------------------------
      ! STRATEGY 1: Flow-Through Recursion (Simple and Optional Groups)
      !-------------------------------------------------------------------------
      ! Used for:
      !   qMin=1, qMax=1  - required group, no quantifier
      !   qMin=0, qMax=1  - optional group (?), greedy
      !
      ! not used for lazy optional (??), atomic, or multi-repetition groups.
      !
      ! Strategy 2 (iterative) pre-computes group endpoints in isolation,
      ! which prevents inner quantifiers (e.g. \s* inside (?:,\s*)?) from
      ! backtracking when the outer context demands it.  Strategy 1 passes
      ! patternEnd through the group so inner and outer backtracking are
      ! handled together in a single recursive call.
      !-------------------------------------------------------------------------
      if qMin <= 1 and qMax = 1 and ~band(flags, tM_atomicOrLazy)                       ! ~qIsAtomic and ~isAtomicGroup and ~qIsLazy
        ! The closing bracket must know where the group began, to record what it captured: the memory at openAddr holds that
        ! place for each capturing group. What stood there is kept in nextPos (free in this strategy) and put
        ! back when the call returns, whatever it answers. So while the contents of a group are being matched,
        ! or matched again in another way after what follows failed, that memory holds the place of the opening
        ! bracket that waits for them: every later opening of the same group (in another repetition of a group
        ! around it) has returned by then and has put the earlier place back. A group that captures nothing
        ! needs no place at all. No entry goes on the group stack.
        if thisGroupID > 0 and thisGroupID < self.capCount
          peek(self.openAddr + bshift(thisGroupID, 2), nextPos)
          poke(self.openAddr + bshift(thisGroupID, 2), textPos)
        end

        ! Jump into group content (skip opening bracket)
        flags = band(flags, bxor(tM_retVal, 0FFh))                  ! retVal = false
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then flags = bor(flags, tM_retVal).

        if thisGroupID > 0 and thisGroupID < self.capCount then poke(self.openAddr + bshift(thisGroupID, 2), nextPos).

        if band(flags, tM_retVal) then return true.                 ! if retVal

        if qMin = 0
          ! Optional group: group matched but rest of pattern failed.
          ! Now try skipping the group entirely (zero repetitions). The group keeps what it
          ! held before: a repetition of a group around this one may have set it, and that
          ! repetition still stands - (?:(a)?b)+ on 'abb' gives group 1 'a', as in PCRE2.
          oldStart = 0
          oldEnd   = 0
          if thisGroupID > 0 and thisGroupID < self.capCount
            peek(self.capAddr + bshift(thisGroupID, 3), oldStart)
            peek(self.capAddr + bshift(thisGroupID, 3) + 4, oldEnd)
          end
          do skipGroup
          do restoreCapture
          ! Both attempts failed - check outer alternation before giving up
          goto tryNextAlt
        end

        ! For qMin=qMax=1: check alternation and return immediately.
        ! Do *NOT* fall through to Strategy 2 - its greedy phase redundantly
        ! retries the group content, causing O(2^N) calls with N nested groups.
        !
        ! The next alternative is tried only when this group is the first token of its
        ! alternative: nextAlt, read with the opening bracket, is then the '|' that ends it.
        !   e.g. group 5 (..) inside group 4 ((..)|(.)): the '|' between (..) and (.)
        !   e.g. ^a(bc+|b[eh])g|.h$ : the group is not the first token of its alternative,
        !        so the outer '|' is left to the token 'a', which is.
        goto tryNextAlt

      elsif qMin > 1 and qMax = qMin and ~band(flags, tM_atomicOrLazy)                  ! ~qIsAtomic and ~isAtomicGroup and ~qIsLazy
        !-----------------------------------------------------------------------
        ! STRATEGY 3: Flow-Through Recursion for {n} (n>1)
        !-----------------------------------------------------------------------
        ! Used for an exact count {n}, n > 1 ({n,} and {n,m} are Strategy 4)
        !
        ! Strategy 2 matches each iteration in isolation, preventing inner
        ! alternations from backtracking across iteration boundaries.
        ! e.g. ((..)|(.)){2} on 'aa': Strategy 2 greedily picks (..) for
        ! iteration 1, consuming both chars, leaving nothing for iteration 2.
        ! e.g. X(.?){8,}Y on X1234567Y: Strategy 2 greedily consumes Y inside
        !      the group, leaving nothing for the literal Y continuation.
        ! Strategy 3 uses flow-through recursion (like Strategy 1) with a
        ! count of the repetitions still needed on the group stack so the closing bracket
        ! loops back for the required iterations, then tries the continuation.
        ! Every repetition costs recursion depth: if the depth limit is reached,
        ! the group is matched iteratively instead (Strategy 2), as Strategy 4 does.
        !-----------------------------------------------------------------------
        self.pushGroup(thisGroupID, textPos, patternPos, qMin, 0, false)

        oldStart = 0                                                                    ! the group's capture, for limitFallback
        oldEnd   = 0
        if thisGroupID > 0 and thisGroupID < self.capCount
          peek(self.capAddr + bshift(thisGroupID, 3), oldStart)
          peek(self.capAddr + bshift(thisGroupID, 3) + 4, oldEnd)
        end

        ! Jump into first iteration content
        flags = band(flags, bxor(tM_retVal, 0FFh))                                      ! retVal = false
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then flags = bor(flags, tM_retVal).

        if band(flags, tM_retVal) then return true.                                     ! (its closing bracket has taken the entry off; in a recursion the one below may be of the same group)

        ! Pop stack (cleanup)
        if self.stackTop > 0
          nextPos = self.stackAddr + self.stackTop * 24                                 ! the top entry (nextPos, x and z are free here)
          peek(nextPos, x)                                                              ! its group
          peek(nextPos + 8, z)                                                          ! its opening bracket
          if x = thisGroupID and z = patternPos then self.stackTop -= 1.
        end

        if ~self.recursionExceeded
          ! The next alternative (there is one only if this group is the first token of its alternative)
          goto tryNextAlt
        end
        ! The depth limit was reached: forget that, and match the group iteratively instead. When every repetition can
        ! match in one way only that gives the same answer; otherwise a match may be missed (see untrustedNo)
        do limitFallback
      end

      !-------------------------------------------------------------------------
      ! STRATEGY 2: Iterative Match for Quantified/Atomic Groups
      !-------------------------------------------------------------------------
      ! For groups with QUANTIFIERS (a+), (a*), (a{2,5}), etc.
      ! This implements greedy matching with backtracking
      !
      ! ALGORITHM:
      ! 1. GREEDY PHASE: Match the group as many times as possible
      ! 2. BACKTRACKING PHASE: Try each match count from max down to min
      ! 3. For each count, update group capture and try rest of pattern
      ! 4. If possessive, don't backtrack (stop after first try)
      !-------------------------------------------------------------------------
      matchCount = 0

      ! Remember this group's capture: when every attempt below fails it is put back, so that a
      ! repetition that was given up leaves nothing behind in the group
      oldStart = 0
      oldEnd   = 0
      if thisGroupID > 0 and thisGroupID < self.capCount
        peek(self.capAddr + bshift(thisGroupID, 3), oldStart)
        peek(self.capAddr + bshift(thisGroupID, 3) + 4, oldEnd)
      end

      !-------------------------------------------------------------------------
      ! STRATEGY 4: Flow-Through Recursion for a repeated group
      !-------------------------------------------------------------------------
      ! Used for (..)* (..)+ (..){0,n} (..){1,n} (..){n,} (..){n,m} and every lazy group, when neither the
      ! group nor its quantifier is atomic / possessive.
      !
      ! The iterative match below takes the FIRST way each repetition can match and never looks at
      ! that repetition again: (a|ab)*c could not match 'abc' (the first repetition takes 'a', the
      ! 'ab' way is never tried). Here the group is entered as Strategy 1 and 3 enter it: each
      ! repetition runs on into the closing bracket, and the closing bracket decides between another
      ! repetition and the rest of the pattern. When the rest fails, the failure travels back INTO
      ! the repetition, which then tries its other ways.
      !
      ! Every repetition costs recursion depth. If the depth limit is reached, the iterative match is
      ! used instead (as in version 1.18), so a long run of repetitions still matches.
      !
      ! Trying every way can also take very long: (a+)+$ on thirty a's and an x has a thousand million
      ! ways to fail. So the repetitions closed at one place of the text are counted (flowSteps), and
      ! past maxFlowSteps this strategy stands aside in the same way, for the rest of that search.
      !-------------------------------------------------------------------------
      ! A greedy group of which every repetition can match in one way only (see isOneWayRepeat) has no other ways to
      ! try: the iterative match gives the same answer, uses no depth for the repetitions and does the work once.
      ! (A lazy group stays here: the iterative match would first read every repetition there is.)
      ! (an exact {n} that reached the depth limit in Strategy 3 goes straight to the iterative match)
      if ~band(flags, bor(tM_qIsAtomic, tM_isAtomicGroup)) and ~self.recursionExceeded and self.flowSteps <= self.maxFlowSteps and |
         ~(qMin > 1 and qMax = qMin and ~band(flags, tM_atomicOrLazy))                                                         and |
         (band(flags, tM_qIsLazy) or ~self.isOneWayRepeat(patternPos, bracketPos))

        ! Lazy and allowed to be absent: the rest of the pattern is tried first, without the group
        if band(flags, tM_qIsLazy) and qMin = 0
          do skipGroup
          do restoreCapture
        end

        if ~self.recursionExceeded
          ! The first repetition
          self.pushGroup(thisGroupID, textPos, patternPos, 0, 0, true)

          if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.

          ! Pop the entry if the closing bracket did not
          if self.stackTop > 0
            nextPos = self.stackAddr + self.stackTop * 24                               ! the top entry (nextPos, x and z are free here)
            peek(nextPos + 20, x)                                                       ! matched by flow-through?
            peek(nextPos + 8, z)                                                        ! its opening bracket
            if x and z = patternPos then self.stackTop -= 1.
          end

          ! Greedy and allowed to be absent: last of all, the rest of the pattern without the group
          if ~band(flags, tM_qIsLazy) and qMin = 0 and ~self.recursionExceeded
            do skipGroup
          end
          do restoreCapture
        end

        if ~self.recursionExceeded
          ! Every way was tried
          goto tryNextAlt
        end

        ! The depth limit was reached: forget that, and match the group iteratively instead. When every repetition can
        ! match in one way only that gives the same answer; otherwise a match may be missed (see untrustedNo)
        do limitFallback
      elsif self.flowSteps > self.maxFlowSteps and ~band(flags, bor(tM_qIsAtomic, tM_isAtomicGroup)) and qMax <> qMin
        ! Past maxFlowSteps: matched one repetition at a time from the start. A "no" may be wrong then, as after a fallback
        if ~self.isOneWayRepeat(patternPos, bracketPos) then self.limitFallbacks += 1.
      end

      !-------------------------------------------------------------------------
      ! PHASE 1: GREEDY CONSUMPTION
      !-------------------------------------------------------------------------
      ! Match the group as many times as possible (up to qMax)
      !-------------------------------------------------------------------------
      ! The captures of the capturing groups inside the group, and where a \K has put the start of the match,
      ! are saved before the first repetition and after each, so that a repetition given up, or an attempt
      ! that fails, gives back what it captured and leaves the start where it was
      do capFind
      capBase = self.capTop
      ! A lazy group in a pattern with a call of a group: another repetition is made only when what follows has failed without it (it could
      ! call itself without an end)
      if self.plainSearch and band(flags, tM_qIsLazy)
        lazyMax = qMax
        qMax    = qMin
      end
      do greedyPhase

      !-------------------------------------------------------------------------
      ! PHASE 2: BACKTRACKING
      !-------------------------------------------------------------------------
      ! Try each match count from maximum down to minimum
      ! This implements greedy matching (prefer more matches)
      !-------------------------------------------------------------------------
      if chainFails = 2 and band(flags, tM_qIsAtomic)                                   ! possessive: its one end is known to fail
      elsif band(flags, tM_qIsLazy)                                                     ! if qIsLazy
         loop z = qMin to matchCount                                                    ! Lazy: try fewest first, work up
           do capPut                                                                    ! the state as after z repetitions
           ! Determine text position for this match count
           if z = 0
             checkPos = textPos                                                         ! No matches - stay at start
           else
             checkPos = self.posArray.get(startMatchIdx + z)
           end

           !-----------------------------------------------------------------------
           ! UPDATE GROUP CAPTURE
           !-----------------------------------------------------------------------
           ! Record what this group captured with this match count
           ! Note: We must set the groupId explicitly to prevent corruption
           !-----------------------------------------------------------------------
           if thisGroupID > 0 and thisGroupID < self.capCount
             if z > 0
               ! Group matched - set start and end positions
               if z = 1
                 x = textPos
               else
                 x = self.posArray.get(startMatchIdx + z - 1)
               end
               poke(self.capAddr + bshift(thisGroupID, 3), x)
               x = checkPos - 1
               poke(self.capAddr + bshift(thisGroupID, 3) + 4, x)
             else
               ! The group took no part in this repetition: it keeps what it captured before
               poke(self.capAddr + bshift(thisGroupID, 3), oldStart)
               poke(self.capAddr + bshift(thisGroupID, 3) + 4, oldEnd)
             end
           end

          ! Try to match rest of pattern after this group
          if self.tryMatch(pText, checkPos, bracketPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.

          ! Possessive QUANTIFIER - no backtracking allowed
          if band(flags, tM_qIsAtomic) or self.recursionExceeded then break.            ! (nor after a limit was met: every call would end at once)
          if self.plainSearch and z = matchCount and (lazyMax = -1 or z < lazyMax)
            if z = 1
              scanPos = textPos
            elsif z
              scanPos = self.posArray.get(startMatchIdx + z - 1)
            end
            if z and scanPos = checkPos then break.                                     ! the latest matched nothing: more of them would change nothing
            do capPut
            scanPos = checkPos
            qMax    = z + 1
            do greedyReps                                                               ! (when it matches, matchCount and with it the end of this loop go up by one)
          end
        end
      else
        ! not lazy (greedy)
        if self.possessiveOpen = patternPos and matchCount > 1                          ! the first n of a possessive X{n,m}+, matched one by one after a limit:
          self.lastRepStart = self.posArray.get(startMatchIdx + matchCount - 1)         ! where the n-th began
        end
        loop z = matchCount to qMin by -1                                               ! Greedy: try most first, work down
          do capPut                                                                     ! the state as after z repetitions
          if z = 0
            checkPos = textPos
          else
            checkPos = self.posArray.get(startMatchIdx + z)
          end
          if thisGroupID > 0 and thisGroupID < self.capCount
            if z > 0
              if z = 1
                x = textPos
              else
                x = self.posArray.get(startMatchIdx + z - 1)
              end
              poke(self.capAddr + bshift(thisGroupID, 3), x)
              x = checkPos - 1
              poke(self.capAddr + bshift(thisGroupID, 3) + 4, x)
            else
              poke(self.capAddr + bshift(thisGroupID, 3), oldStart)                     ! took no part: keeps what it captured before
              poke(self.capAddr + bshift(thisGroupID, 3) + 4, oldEnd)
            end
          end
          if self.tryMatch(pText, checkPos, bracketPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
          if band(flags, tM_qIsAtomic) or self.recursionExceeded then break.            ! if qIsAtomic, or a limit was met: every call would end at once
        end
      end

      ! Every end was tried and failed: note them for the starts that follow (the nearest last, so that they stay)
      if chainFails and ~self.recursionExceeded and matchCount > 0
        self.chainStamp = self.flowMemoStamp
        x = qMin
        if x < 1 then x = 1.
        if matchCount > 256                                                             ! many: some of the far ones too
          loop z = matchCount to x by -(bshift(matchCount, -9) + 1)
            if ~self.knownFail(bracketPos, self.posArray.get(startMatchIdx + z), patternEnd, -2, true) then break.
          end
        end
        z = matchCount
        if z > x + 255 then z = x + 255.
        loop z = z to x by -1
          if ~self.knownFail(bracketPos, self.posArray.get(startMatchIdx + z), patternEnd, -1, true) then break.
        end
      end

      ! All attempts failed - try alternation
      ! The next alternative is tried when this group is the first token of its alternative,
      ! whether the group never met its minimum or met it and what follows failed:
      !    e.g. ((z)+|a)* on 'zabcde' - inner (z)+ fails at textPos=2, must try '|a'.
      !    e.g. (?>a+?)b|aaaaab on 'aaaaab' - atomic group matches 1 'a', 'b' fails,
      !    matchCount=1 >= qMin=1 but we still need to try '|aaaaab' at pos=1.
      z = 0
      do capPut                                                                         ! the groups inside and the \K start as they were before the group
      self.capTop = capBase
      do restoreCapture                                                                 ! nothing is left behind by the attempts that failed
      goto tryNextAlt

    elsif self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = ')'
      !-------------------------------------------------------------------------
      ! CLOSING BRACKET: )
      !-------------------------------------------------------------------------
      ! This is reached when using Strategy 1 (flow-through recursion)
      ! We need to record the group capture and continue
      !-------------------------------------------------------------------------

      !-------------------------------------------------------------------------
      ! STRATEGY 1: the group matched once, or the optional group, is complete
      !-------------------------------------------------------------------------
      ! Only Strategy 1 comes to a closing bracket with this quantifier (an atomic or possessive group is
      ! matched up to the token before its closing bracket, and a lazy one has its mark here). Its opening
      ! bracket waits in a call above this one and has left at openAddr where the group began.
      !-------------------------------------------------------------------------
      if self.patterns.quantMax = 1 and self.patterns.quantMin <= 1 and ~self.patterns.isLazy and ~self.patterns.isAtomic
        thisGroupID = self.patterns.closeGroupID
        if thisGroupID <= 0 or thisGroupID >= self.capCount
          ! The group captures nothing: there is nothing to record here and nothing to put back if what
          ! follows fails, so the rest of the pattern is matched in this call. It counts as one more level
          ! of depth, as a call would, so that maxRecursionDepth acts at the same place.
          patternPos += 1
          depth      += 1
          textEnd     = 0
          goto startAgain
        end
        z = self.capAddr + bshift(thisGroupID, 3)                                       ! where the group's capture is kept (z and x are free here)
        peek(z, oldStart)                                                               ! saved for the way back
        peek(z + 4, oldEnd)
        peek(self.openAddr + bshift(thisGroupID, 2), x)                                 ! where the group began
        poke(z, x)
        x = textPos - 1
        poke(z + 4, x)
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
        do restoreCapture                                                               ! what follows failed: the group holds what it held before
        return false
      end

      if self.stackTop > 0
        nextPos = self.stackAddr + self.stackTop * 24                                   ! the top entry of the group stack (nextPos is free at a closing bracket)
        peek(nextPos, thisGroupID)

        ! Store stack values for potential restore on backtrack
        peek(nextPos + 4, z)
        peek(nextPos + 8, foundStackEntry)

        peek(nextPos + 20, x)                                                           ! matched by flow-through?
        if x
          !---------------------------------------------------------------------
          ! STRATEGY 4: one more repetition of a repeated group is complete
          !---------------------------------------------------------------------
          ! z = where this repetition began, foundStackEntry = the opening bracket.
          ! Greedy: another repetition is tried first, then the rest of the pattern.
          ! Lazy:   the rest of the pattern first, then another repetition.
          ! If both fail, everything is put back as it was and the answer is "no": the repetition
          ! that led here then tries another way of matching.
          !---------------------------------------------------------------------
          if self.recursionExceeded then return false.                                  ! on the way back from the depth limit (nothing was changed here yet)
          self.flowSteps += 1
          if self.flowSteps > self.maxFlowSteps                                         ! too many ways tried at this place: stand aside,
            self.recursionExceeded = true                                               ! exactly as when the depth limit is reached
            self.flowStepsExceeded = true
            return false
          end

          peek(nextPos + 16, checkPos)
          checkPos += 1                                                                 ! repetitions complete, this one included
          get(self.patterns, patternPos)                                                ! the quantifier is on this closing bracket
          qMin = self.patterns.quantMin
          qMax = self.patterns.quantMax
          scanPos = choose(~self.patterns.isLazy, 1, 2)                                 ! tried first: 1 = another repetition, 2 = the rest of the pattern

          ! The same place, reached again with the same work left to do, fails again: see knownFail. (Only after a
          ! number of repetitions: a search that ends sooner gains nothing by it.)
          if self.flowSteps > 64 and ~textEnd
            if self.knownFail(patternPos, textPos, patternEnd, choose(qMax = -1 and checkPos > qMin, qMin, checkPos), false) then return false.
          end

          oldStart = 0
          oldEnd   = 0
          if thisGroupID > 0 and thisGroupID < self.capCount
            nextPos = self.capAddr + bshift(thisGroupID, 3)
            peek(nextPos, oldStart)                                                     ! saved for the way back
            peek(nextPos + 4, oldEnd)
            poke(nextPos, z)                                                            ! the group holds its latest repetition
            x = textPos - 1
            poke(nextPos + 4, x)
          end

          self.stackTop -= 1                                                            ! pop: this repetition is closed

          loop x = 1 to 2
            if scanPos = 1
              ! Another repetition - unless the maximum is reached, or this repetition matched nothing
              ! and the minimum is met (more repetitions of nothing would change nothing)
              if (qMax = -1 or checkPos < qMax) and ~(textPos = z and checkPos >= qMin)
                self.pushGroup(thisGroupID, textPos, foundStackEntry, 0, checkPos, true)

                if self.tryMatch(pText, textPos, foundStackEntry+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.

                if self.stackTop > 0                                                    ! pop the entry if the closing bracket did not (refIdx, refLen and lookbackPos are free here)
                  nextPos = self.stackAddr + self.stackTop * 24
                  peek(nextPos + 20, refIdx)
                  peek(nextPos + 8, refLen)
                  peek(nextPos + 16, lookbackPos)
                  if refIdx and refLen = foundStackEntry and lookbackPos = checkPos then self.stackTop -= 1.
                end
              end
            elsif checkPos >= qMin
              ! The rest of the pattern
              if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
            end
            if self.recursionExceeded then break.
            scanPos = 3 - scanPos
          end

          ! Noted only when both ways were really tried (not after a repetition of nothing) and no limit was met
          if self.flowSteps > 64 and ~textEnd and ~self.recursionExceeded and (textPos <> z or checkPos < qMin)
            self.knownFail(patternPos, textPos, patternEnd, choose(qMax = -1 and checkPos > qMin, qMin, checkPos), true)
          end

          ! Both failed: put the capture and the stack entry back as they were
          do restoreCapture
          self.pushGroup(thisGroupID, z, foundStackEntry, 0, checkPos - 1, true)
          return false
        end

        !-----------------------------------------------------------------------
        ! SAVE AND UPDATE GROUP CAPTURE
        !-----------------------------------------------------------------------
        if thisGroupID > 0 and thisGroupID < self.capCount
          x = self.capAddr + bshift(thisGroupID, 3)
          ! Save old values for backtracking
          peek(x, oldStart)
          peek(x + 4, oldEnd)

          ! Record new capture
          poke(x, z)
          checkPos = textPos - 1
          poke(x + 4, checkPos)
        end

        ! Pop the stack (group successfully matched)
        peek(nextPos + 12, refLen)                                                      ! (refLen is not used by a closing bracket: it keeps this entry's count to put back below)
        self.stackTop -= 1

        !-----------------------------------------------------------------------
        ! Strategy 3: Exact repetition {n} - loop back for next iteration
        !-----------------------------------------------------------------------
        ! If remainingIters > 1, this was not the last iteration.  Push a new
        ! stack entry with remainingIters decremented and recurse into the
        ! group content again (foundStackEntry = opening bracket patternPos).
        ! On failure the backtrack below restores state and returns false,
        ! which causes the caller (previous closing bracket or opening bracket)
        ! to try an inner alternation - exactly as Strategy 1 does for {1}.
        !-----------------------------------------------------------------------
        if refLen > 1
          ! checkPos = itersLeft (reuse local; z already holds startTextPos from above)
          checkPos = refLen
          self.pushGroup(thisGroupID, textPos, foundStackEntry, checkPos - 1, 0, false)

          flags = band(flags, bxor(tM_retVal, 0FFh))                                    ! retVal = false
          if self.tryMatch(pText, textPos, foundStackEntry+1, patternEnd, depth+1, startMatchIdx + matchCount) then flags = bor(flags, tM_retVal).

          if band(flags, tM_retVal) then return true.                                   ! (see Strategy 3 at the opening bracket)

          ! Pop stack after the iteration attempt
          if self.stackTop > 0
            nextPos = self.stackAddr + self.stackTop * 24                               ! the top entry (x and lookbackPos are free here)
            peek(nextPos, x)
            peek(nextPos + 8, lookbackPos)
            if x = thisGroupID and lookbackPos = foundStackEntry then self.stackTop -= 1.
          end


          ! Next iteration failed - restore capture and return false so the
          ! caller (previous closing bracket) can try inner alternation.
          do restoreCapture
          ! Restore stack entry (z = startTextPos, foundStackEntry = openBracket pos)
          self.pushGroup(thisGroupID, z, foundStackEntry, checkPos, 0, false)           ! original remaining count
          return false
        end

        ! Last required iteration complete. Reload self.patterns at the closing bracket - recursive calls
        ! have changed it.
        get(self.patterns, patternPos)

        if self.possessiveOpen = foundStackEntry then self.lastRepStart = z.            ! the first n of a possessive X{n,m}+ end here: where the n-th began

        ! Exact repetition {n}: try continuation directly
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount)
          return true                                                                   ! Success!
        end

        !-----------------------------------------------------------------------
        ! BACKTRACKING: Restore state after failure
        !-----------------------------------------------------------------------
        ! Restore stack entry
        self.pushGroup(thisGroupID, z, foundStackEntry, refLen, 0, false)

        ! Restore match group entry
        do restoreCapture

        return false                                                                    ! Failed
      end

      ! Stack mismatch or empty - just continue
      return self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount)
    end

  !-----------------------------------------------------------------------------
  ! 'R' - BACKREFERENCES (\1 through \9)
  !-----------------------------------------------------------------------------
  ! Matches the same text that was captured by a previous group
  ! Example: (abc)\1 matches "abcabc"
  !
  ! QUEUE INDEXING:
  !    \1 references Group 1, which is at matchGroups[2]
  !    \2 references Group 2, which is at matchGroups[3]
  !    etc.
  !-----------------------------------------------------------------------------
  of 82                                                                                 ! 'R'

    ! Group N is stored at place N+1: refIdx is that place, oldStart and oldEnd are what the group holds
    do capRef

    if refIdx <= self.capCount

      ! Check if the referenced group actually matched. A capture is checked against the whole text, not len:
      ! inside a lookbehind len stops where the lookbehind stands, and a lookahead before it may have captured
      ! text past that place, as in a(?=(b))(?<=\1)b.
      if oldStart < 1 or oldEnd > size(pText) or oldEnd < oldStart
        refLen = 0                                                                      ! Group didn't match - backreference matches empty string
      else
        reflen = oldEnd - oldStart + 1
      end

      if refLen = 0
        ! Empty backreference - just continue
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
      else
        ! Compare current text with the captured group text
        ! Must match exactly what the group captured
        ! When the end of the text must come straight after it, as in (\w+)\1$, that is looked at first: it costs
        ! nothing, and the compare can be long
        if textPos + refLen - 1 <= len and                                              |
           (~self.patterns.endNext or textEnd or patternPos >= patternEnd or self.isEndOrFinalBreak(pText, textPos + refLen, size(pText)))
          flags = band(flags, bxor(tM_matched, 0FFh))                                   ! matched = false

          if self.patterns.noCase
            ! Case-insensitive memory compare
            if vrFoldCmp(address(pText) + textPos - 1,                                  |
                         address(self.matchedText) + oldStart - 1,                      |
                         refLen) = 0
              flags = bor(flags, tM_matched)                                            ! matched = true
            end
          else
            ! Case-sensitive memory compare
            if vrMemCmp(address(pText) + textPos - 1,                                   |
                        address(self.matchedText) + oldStart - 1,                       |
                        refLen) = 0
              flags = bor(flags, tM_matched)                                            ! matched = true
            end
          end
          ! If matched, try to continue with rest of pattern
          if band(flags, tM_matched)                                                    ! if matched
            if self.tryMatch(pText, textPos+refLen, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
          end
        end
      end
    end

    ! Backreference failed - try alternation
    goto tryNextAlt

  !-----------------------------------------------------------------------------
  ! 'O' - ALTERNATION (|)
  !-----------------------------------------------------------------------------
  ! Matches left side OR right side
  ! Example: cat|dog matches either "cat" or "dog"
  !
  ! When we encounter |, we've already tried the left side (and it failed)
  ! So we skip to the end of this alternation level and continue
  ! Note: Use pre-calculated linkIndex to jump to end
  !-----------------------------------------------------------------------------
  of 79                                                                                 ! 'O'
    ! Use pre-calculated link to end of alternation level
    bracketPos = self.patterns.linkIndex
    if self.tryMatch(pText, textPos, bracketPos, patternEnd, depth+1, startMatchIdx + matchCount) then return true.

    ! An EMPTY alternative - this | comes straight after an opening bracket, a lookaround opener or another | -
    ! has no token of its own to go on to the next alternative when the rest of the pattern fails: go on here
    if patternPos > 1
      get(self.patterns, patternPos - 1)
      if self.patterns.tokenType <> 'O' and self.patterns.tokenType <> 'Q' and          |
         ~(self.patterns.tokenType = 'G' and self.patterns.value._DataEnd = 1 and self.patterns.value.valuePtr[1] = '(')
        return false
      end
    end
    return self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount)
  end

  !-----------------------------------------------------------------------------
  ! COMPLEX QUANTIFIERS (Greedy, Lazy, Possessive)
  !-----------------------------------------------------------------------------
  ! If this token has non-standard QUANTIFIERS, handle them specially
  !
  ! GREEDY QUANTIFIERS (default):
  !    * = 0 or more (match as many as possible, backtrack if needed)
  !    + = 1 or more
  !    ? = 0 or 1
  !    {n,m} = between n and m
  !
  ! LAZY QUANTIFIERS:
  !    *? = match as few as possible
  !    +? = match as few as possible
  !    ?? = prefer 0 over 1
  !    {n,m}? = prefer n over m
  !
  ! POSSESSIVE QUANTIFIERS (no backtracking):
  !    *+ = match as many as possible, don't give back
  !    ++ = match as many as possible, don't give back
  !    ?+ = match if possible, don't give back
  !    {n,m}+ = match as many as possible, don't give back
  !-----------------------------------------------------------------------------
  if self.patterns.quantMin <> 1 or self.patterns.quantMax <> 1 or self.patterns.isLazy or self.patterns.isAtomic
    qMin = self.patterns.quantMin
    qMax = self.patterns.quantMax
    flags = band(flags, bxor(bor(tM_qIsAtomic, tM_qIsLazy), 0FFh))                      ! clear qIsAtomic and qIsLazy
    if self.patterns.isAtomic then flags = bor(flags, tM_qIsAtomic).
    if self.patterns.isLazy   then flags = bor(flags, tM_qIsLazy).

    ! A backreference to an empty capture, or to a group that took no part, matches empty any number of times
    ! (also at the end of the text, where the loops below stop before they look at it)
    if b = 82
      do capRef
      if refIdx > self.capCount then goto tryNextAlt.                                   ! no such group: never matches, even with ? or *
      if refIdx <= self.capCount
        if oldStart < 1 or oldEnd < oldStart
          if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
          goto tryNextAlt
        end
      end
    end

    !---------------------------------------------------------------------------
    ! Pre-compute the continuation boundary and nextAlt.
    ! If the next | at this level has linkIndex > patternEnd it is a top-level
    ! alternation boundary - the continuation must not cross it into the right
    ! branch.  e.g. .*a|b: backtracking .* must not try |b as continuation.
    ! If linkIndex <= patternEnd the | is intra-group (e.g. (a+|b)c) and must
    ! *not* be restricted - crossing it leads to ) which closes the group correctly.
    !---------------------------------------------------------------------------
    ! (The continuation is no longer cut short at the | : a token inside an alternative cannot go on
    !  to the next alternative by itself any more - see getNextAlt - so nothing has to be hidden from it.)

    !---------------------------------------------------------------------------
    ! LAZY MATCHING: Match as few as possible
    !---------------------------------------------------------------------------
    if band(flags, tM_qIsLazy)                                                          ! if qIsLazy
      matchCount = 0
      scanPos = textPos                                                                 ! Separate scanning position (like greedy does)

      loop
        ! Try to match rest of pattern with current match count
        if matchCount >= qMin
          ! Calculate where the rest pattern should start (like greedy does)
          case val(c)
          of 76                                                                         ! 'L'
            z = self.patterns.value._dataEnd
            if z < 1 then z = 1.
            checkPos = textPos + (matchCount * z)
          of 82                                                                         ! 'R'
            ! Backreference case
            do capRef
            if oldStart < 1
              refLen = 0
            else
              refLen = oldEnd - oldStart + 1
            end
            if refLen < 0 then refLen = 0.
            checkPos = textPos + (matchCount * refLen)
          of 85                                                                         ! 'U'
            ! \R is variable length (1 or 2 chars).
            ! scanPos has been advanced by the actual byte size of every consumed
            ! \R match (step 2 does scanPos += z each time), so it already equals
            ! textPos + sum(sizes of first matchCount matches).  No re-walk needed.
            checkPos = scanPos
          else
            checkPos = textPos + matchCount
          end

          ! (the same look at what follows as in the back-off loop of the greedy match below)
          if self.patterns.nextSetKnown and (checkPos > len or ~band(val(self.patterns.nextSet[bshift(val(pText[checkPos]), -3) + 1]), bshift(1, band(val(pText[checkPos]), 7)))) and |
             patternPos + self.patterns.nextSetKnown <= patternEnd and depth + self.patterns.nextSetKnown <= self.maxRecursionDepth                                               and |
             self.matchSteps + self.patterns.nextSetKnown <= self.maxMatchSteps and ~self.recursionExceeded
            self.matchSteps += self.patterns.nextSetKnown
            if self.maxSearchTime > 0                                                   ! (this loop can go on for the whole text without a call)
              self.timeSteps += 1
              if ~band(self.timeSteps, 255) and self.timeIsUp() then break.
            end
          elsif self.tryMatch(pText, checkPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount)
            return true                                                                 ! Success with minimal matches
          else
            get(self.patterns, patternPos)                                              ! restore queue buffer
          end
        end

        ! Can't match rest - try matching one more of this token
        if (qMax <> -1 and matchCount >= qMax) or scanPos > len or self.recursionExceeded then break. ! (a limit was met: every call would end at once)

        ! Inline CheckChar (optimisations for common cases)
        cChar = pText[scanPos]                                                          ! this has bChar over it

        !note:  decided to inline most common cases to save call to checkChar
        case b                                                                          ! val(c)      note: not bchar/val(cChar) !!
        of 76                                                                           ! 'L' !literal
          ! Optimised string Check
          if self.patterns.value._dataEnd = 1                                           ! single char
            if self.patterns.noCase                                                     !  Text is lowered by the case table, Pattern is ALREADY lower from Compile
              if val(foldLower[bChar + 1]) <> val(self.patterns.value.valuePtr[1]) then break.
            else
              if cChar <> self.patterns.value.valuePtr[1]
                break
              end
            end
          else
            ! multichar literal
            z = scanPos + self.patterns.value._dataEnd - 1                              ! endPos
            if z > len then break.
            if self.patterns.noCase
              if vrFoldCmp(address(self.patterns.value.valuePtr), address(pText)+scanPos-1,self.patterns.value._dataEnd)
               ! note memicmp returns 0 for match so non-zero means buffers differ
                break
              end
            elsif vrMemCmp(address(self.patterns.value.valuePtr), address(pText)+scanPos-1,self.patterns.value._dataEnd)
              ! note memcmp returns 0 for match so non-zero means buffers differ
              break
            end
          end
          scanPos += self.patterns.value._dataEnd
          matchCount += 1

        of 65                                                                           ! 'A' - ANY CHARACTER (.)
          if ~self.patterns.tokenDotAll                                                 ! not dotAll so matches everything except newLines (dotAll matches everything)
            case bChar
            of 13 orof 10
              break
            end
          end
          scanPos += 1
          matchCount += 1

        of 85                                                                           ! 'U' - \R (Generic line break)
          z = self.checkLineBreak(pText, scanPos, len)
          if z > 0
            scanPos += z
            matchCount += 1
          else
            break
          end

        of 68                                                                           ! 'D' \d = [0-9] digits
          case bChar
          of 48 to 57
            scanPos += 1
            matchCount += 1
          else
            break
          end

        of 87                                                                           ! 'W' \w = [a-zA-Z0-9_]
          case bChar
          of 97 to 122 orof 65 to 90 orof 48 to 57 orof 95
            scanPos += 1
            matchCount += 1
          else
            break
          end

        of 83                                                                           ! 'S' \s = space, tab, CR, LF
          case bChar
          of 32 orof 9 orof 13 orof 10
            scanPos += 1
            matchCount += 1
          else
            break
          end

        of 72                                                                           ! 'H' \h  Horizontal Whitespace ie. space, tab, or non-breaking space
          case bChar
          of 32 orof 9 orof 160
            scanPos += 1
            matchCount += 1
          else
            break
          end

        of 73                                                                           ! 'I' \v = LF, VT, FF, CR
          case bChar
          of 10 to 13
            scanPos += 1
            matchCount += 1
          else
            break
          end

        of 88                                                                           ! 'X' \D = not digit
          case bChar
          of 48 to 57
            break
          else
            scanPos += 1
            matchCount += 1
          end

        of 89                                                                           ! 'Y' \W = not word char
          case bChar
          of 97 to 122 orof 65 to 90 orof 48 to 57 orof 95
            break
          else
            scanPos += 1
            matchCount += 1
          end

        of 90                                                                           ! 'Z' \S = not whitespace
          case bChar
          of 32 orof 9 orof 13 orof 10                                                  ! space,tab,CR,LF
            break
          else
            scanPos += 1
            matchCount += 1
          end

        of 67                                                                           ! 'C' - CHARACTER CLASS ([...]) using bitmap lookup constructed at regex compile time
          z = bChar
          if band(val(self.patterns.bitMap[bshift(z, -3) + 1]), bshift(1, band(z, 7)))
            scanPos += 1
            matchCount += 1
          else
            break
          end

        of 82                                                                           ! 'R' - Backreference (LAZY version)
          do capRef
          if refIdx > self.capCount
            break
          end

          if oldStart < 1
            refLen = 0
          else
            refLen = oldEnd - oldStart + 1
          end

          if refLen < 1
            ! An empty capture matches empty every time: count the least number needed and stop
            if matchCount < qMin then matchCount = qMin ; cycle.
            break
          end

          if scanPos + refLen - 1 > len then break.

          if self.patterns.noCase
            if vrFoldCmp(address(self.matchedText)+oldStart-1, address(pText)+scanPos-1,refLen)
             ! note memicmp returns 0 for match so non-zero means buffers differ
              break
            end
          elsif vrMemCmp(address(self.matchedText)+oldStart-1, address(pText)+scanPos-1,refLen)
            ! note memcmp returns 0 for match so non-zero means buffers differ
            break
          end

          scanPos += refLen
          matchCount += 1

        else                                                                            ! Fall back to using checkChar
          if self.checkChar(pText[scanPos], c, self.patterns.value, self.patterns.noCase, self.patterns.tokenDotAll)
            scanPos += 1
            matchCount += 1
          else
            break
          end
        end                                                                             ! end case

      end                                                                               ! end loop

    !---------------------------------------------------------------------------
    ! GREEDY MATCHING: Match as many as possible, then backtrack
    !---------------------------------------------------------------------------
    else
      matchCount = 0
      scanPos = textPos                                                                 ! NB. textPos is the starting anchor point for the current attempt,
                                                                                        !     while scanPos is a moving cursor used here during "Greedy" matching loops.
                                                                                        !     If a greedy match fails later in the pattern and we need to backtrack, we
                                                                                        !     must know exactly where we started, so it is important that textPos
                                                                                        !     remains constant during the loop.

      ! Consume as many matches as possible
      loop
        if qMax <> -1 and matchCount >= qMax then break.
        if scanPos > len then break.

        ! OPTIMISATION: Inline CheckChar (greedy version)
        cChar = pText[scanPos]                                                          ! bChar overlay

        case b                                                                          ! tokenType, not character value
        of 76                                                                           ! 'L' - Literal
          if self.patterns.value._dataEnd = 1
            if self.patterns.noCase
              if val(foldLower[bChar + 1]) <> val(self.patterns.value.valuePtr[1]) then break.
            else
              if cChar <> self.patterns.value.valuePtr[1] then break.
            end
          else
            ! multichar literal
            z = scanPos + self.patterns.value._dataEnd - 1                              ! endPos
            if z > len then break.
            if self.patterns.noCase
              if vrFoldCmp(address(self.patterns.value.valuePtr), address(pText)+scanPos-1,self.patterns.value._dataEnd)
               ! note memicmp returns 0 for match so non-zero means buffers differ
                break
              end
            elsif vrMemCmp(address(self.patterns.value.valuePtr), address(pText)+scanPos-1,self.patterns.value._dataEnd)
              ! note memcmp returns 0 for match so non-zero means buffers differ
              break
            end
          end
          scanPos += self.patterns.value._dataEnd
          matchCount += 1

        of 65                                                                           ! 'A' - Any character
          if ~self.patterns.tokenDotAll
            case bChar
            of 13 orof 10
              break
            end
          end
          scanPos += 1
          matchCount += 1

        of 68                                                                           ! 'D' - \d
          case bChar
          of 48 to 57
            scanPos += 1
            matchCount += 1
          else
            break
          end

        of 85                                                                           ! 'U' - \R (Generic line break)
          z = self.checkLineBreak(pText, scanPos, len)
          if z > 0
            scanPos += z
            matchCount += 1
            self.posArray.set(startMatchIdx + matchCount, scanPos)                      ! store cumulative position after this match
          else
            break
          end

        of 87                                                                           ! 'W' - \w
          case bChar
          of 97 to 122 orof 65 to 90 orof 48 to 57 orof 95
            scanPos += 1
            matchCount += 1
          else
            break
          end

        of 83                                                                           ! 'S' - \s
          case bChar
          of 32 orof 9 orof 13 orof 10
            scanPos += 1
            matchCount += 1
          else
            break
          end

        of 72                                                                           ! 'H' - \h
          case bChar
          of 32 orof 9 orof 160
            scanPos += 1
            matchCount += 1
          else
            break
          end

        of 73                                                                           ! 'I' - \v
          case bChar
          of 10 to 13
            scanPos += 1
            matchCount += 1
          else
            break
          end

        of 88                                                                           ! 'X' - \D (non-digit)
          case bChar
          of 48 to 57
            break
          else
            scanPos += 1
            matchCount += 1
          end

        of 89                                                                           ! 'Y' - \W (non-word)
          case bChar
          of 97 to 122 orof 65 to 90 orof 48 to 57 orof 95
            break
          else
            scanPos += 1
            matchCount += 1
          end

        of 90                                                                           ! 'Z' - \S (non-whitespace)
          case bChar
          of 32 orof 9 orof 13 orof 10
            break
          else
            scanPos += 1
            matchCount += 1
          end

        of 67                                                                           ! 'C' - Character class
          z = bChar
          if band(val(self.patterns.bitmap[bshift(z, -3) + 1]), bshift(1, band(z, 7)))
            scanPos += 1
            matchCount += 1
          else
            break
          end

        of 82                                                                           ! 'R' - Backreference
          do capRef
          if refIdx > self.capCount
            break                                                                       ! Invalid reference
          end

          ! Calculate captured group length
          if oldStart < 1
            refLen = 0
          else
            refLen = oldEnd - oldStart + 1
          end

          ! Handle empty backreference
          if refLen < 1
            ! An empty capture matches empty every time: count it once (or the least number needed), then stop -
            ! otherwise we would loop for ever without advancing position
            matchCount = choose(qMin > 1, qMin, 1)
            break
          end

          ! Check if enough text remains
          if scanPos + refLen - 1 > len then break.

          ! Compare captured text with current position using memcmp
          if self.patterns.noCase
            if vrFoldCmp(address(self.matchedText) + oldStart - 1,                      |
                         address(pText) + scanPos - 1,                                  |
                         refLen)
              ! note memicmp returns 0 for match so non-zero means buffers differ
              break
            end
          else
            if vrMemCmp(address(self.matchedText) + oldStart - 1,                       |
                        address(pText) + scanPos - 1,                                   |
                        refLen)
              ! note memcmp returns 0 for match so non-zero means buffers differ
              break
            end
          end

          scanPos += refLen
          matchCount += 1

        else                                                                            ! Fallback for other token types
          if self.checkChar(pText[scanPos], c, self.patterns.value, self.patterns.noCase, self.patterns.tokenDotAll)
            scanPos += 1
            matchCount += 1
          else
            break
          end
        end
      end

      if self.patterns.endNext = 2 and ~textEnd and ~self.lookbehindPatEnd and patternPos + 3 <= patternEnd
        z = bshift(size(pText) - textPos + 1, -1)                                       ! (X+)\1$: with more the copy would pass the end of the text (see sameTwiceToEnd)
        if matchCount > z then matchCount = z.
      end
      if matchCount > 10000 and self.maxSearchTime > 0 and self.timeIsUp() then goto tryNextAlt. ! (a long run costs time by itself)
      ! Try each match count from max down to min (backtracking)
      loop while matchCount >= qMin
        ! Calculate correct check position based on Token Type and Count
        case val(c)
        of 76                                                                           ! 'L'
          z = self.patterns.value._dataEnd
          if z < 1 then z = 1.
          checkPos = textPos + (matchCount * z)
        of 82                                                                           ! 'R'
          ! note: Backreferences consume refLen characters per match, not 1 character!
          do capRef
          if oldStart < 1
            refLen = 0
          else
            refLen = oldEnd - oldStart + 1
          end
          if refLen < 0 then refLen = 0.
          checkPos = textPos + (matchCount * refLen)
        of 85                                                                           ! 'U'
          ! \R is variable length (1 or 2 chars)
          ! Use stored positions from greedy phase - O(1) lookup instead of O(n) re-walk
          if matchCount = 0
            checkPos = textPos
          else
            checkPos = self.posArray.get(startMatchIdx + matchCount)
          end
        else
          checkPos = textPos + matchCount
        end

        ! Recursive Call
        ! When the token after this one is a single one that must take a character at once (nextSetKnown) and the
        ! character here is not one it can begin with, or the text has ended, the call below would only come back
        ! with "no": that token fails at its first look, and as it is not the first token of an alternative there
        ! is nothing else for it to try. So the call is left out. It still counts as a step, and where the call
        ! would meet a limit it is made, so the limits act exactly as with the call.
        ! That token may stand further on, as the = in \w+\s*= and in (\w+)= : behind single tokens that may be
        ! absent and behind brackets that the matcher passes without a choice of its own (see analyseNextTokens).
        ! With a character that none of them can take each only hands on to the next, and all that they note on
        ! the way is put back when the last one fails, so nothing is lost with the call. nextSetKnown is the
        ! number of tokens up to that token: each of them would be one step and one level deeper.
        ! In (\w+)\1$ the group and its copy must fill the text to its end, so only a count that does so is tried (see
        ! sameTwiceToEnd): with any other the backreference or the $ would only say "no".
        if self.patterns.endNext = 2 and ~textEnd and ~self.lookbehindPatEnd and patternPos + 3 <= patternEnd and |
           ~self.isEndOrFinalBreak(pText, textPos + 2 * matchCount, size(pText))
          if textPos + 2 * matchCount < size(pText) - 1 then break.                     ! no smaller count can reach the end either
        elsif self.patterns.nextSetKnown and (checkPos > len or ~band(val(self.patterns.nextSet[bshift(val(pText[checkPos]), -3) + 1]), bshift(1, band(val(pText[checkPos]), 7)))) and |
           patternPos + self.patterns.nextSetKnown <= patternEnd and depth + self.patterns.nextSetKnown <= self.maxRecursionDepth                                                  and |
           self.matchSteps + self.patterns.nextSetKnown <= self.maxMatchSteps and ~self.recursionExceeded
          self.matchSteps += self.patterns.nextSetKnown
          if self.maxSearchTime > 0                                                     ! (this loop can go on for the whole text without a call)
            self.timeSteps += 1
            if ~band(self.timeSteps, 255) and self.timeIsUp() then break.
          end
        elsif self.tryMatch(pText, checkPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount)
          return true
        elsif self.recursionExceeded                                                    ! a limit was met: every further call would end at once
          break
        else
          get(self.patterns, patternPos)                                                ! this token again: the call has moved the queue's buffer
        end

        if band(flags, tM_qIsAtomic) then break.                                        ! if qIsAtomic
        matchCount -= 1
      end
    end

    ! Quantified match failed - try alternation
    if matchCount < 0 then matchCount = 0.                                              ! the back-off loop above ends at qMin - 1, which is -1 for * and ?
    goto tryNextAlt
  end

  !-----------------------------------------------------------------------------
  ! SIMPLE MATCHES & ANCHORS
  !-----------------------------------------------------------------------------
  ! Handle tokens that match exactly once (quantMin=1, quantMax=1)
  !-----------------------------------------------------------------------------
  case b                                                                                ! val(c)
  !-----------------------------------------------------------------------------
  ! 'N' - START OF LINE ANCHOR (^)
  !-----------------------------------------------------------------------------
  of 78                                                                                 ! 'N' (Start of string/line ^)
    if self.patterns.tokenMultiLine
      do realTextLen                                                                    ! (inside a lookbehind len stops where the lookbehind stands)
      ! In multiline mode, ^ matches after any line end, but not between <13> and <10>, and not after a line end
      ! that ends the text (as in PCRE and Perl)
      if textPos = 1                                               or                   |
         (textPos > 1 and textPos <= len                           and                  |
          (pText[textPos-1] = '<13>' or pText[textPos-1] = '<10>') and                  |
           (pText[textPos-1] <> '<13>' or pText[textPos] <> '<10>'))
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
      end
    else
      ! Normal mode: ^ only matches at string start
      if textPos = 1
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
      end
    end

  !-----------------------------------------------------------------------------
  ! 'E' - END OF LINE ANCHOR ($)
  !-----------------------------------------------------------------------------
  of 69                                                                                 ! 'E' (End of string/line $)
    do realTextLen                                                                      ! (inside a lookbehind len stops where the lookbehind stands)
    if self.patterns.tokenMultiLine
      ! $ matches before any newline, but not between <13> and <10>
      if textPos > len                                         or                       |
         ((pText[textPos] = '<13>' or pText[textPos] = '<10>') and                      |
          (textPos = 1 or pText[textPos-1] <> '<13>' or pText[textPos] <> '<10>'))
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
      end
    else
      ! Normal mode: $ matches at the end of the text, and also just before a line end that ends
      ! the text (LF, CR or CRLF) - the same places as \Z
      ! (the test is in a method of its own: every local of tryMatch costs stack at every level of recursion)
      if self.isEndOrFinalBreak(pText, textPos, len)
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
      end
    end

  !-----------------------------------------------------------------------------
  ! 'B' - WORD BOUNDARY (\b)
  !-----------------------------------------------------------------------------
  ! Matches the position between a word character and a non-word character
  !-----------------------------------------------------------------------------
  of 66                                                                                 ! 'B'
    do realTextLen                                                                      ! (inside a lookbehind len stops where the lookbehind stands)
    if textPos = 1
      ! At string start - boundary if first char is word char
      if len >= 1 and self.isWordChar(pText[1])
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
      end
    elsif textPos > len
      ! At string end - boundary if last char is word char
      ! len is guaranteed >= 1 here because textPos > len and textPos > 1
      if self.isWordChar(pText[len])
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
      end
    else
      ! In middle - boundary if word char status changes
      if choose(band(val(wordCharBitmap[bshift(val(pText[textPos]), -3) + 1]), bshift(1, band(val(pText[textPos]), 7)))) <> | ! (the test of isWordChar for each side, written out here: this is the place that is asked most)
         choose(band(val(wordCharBitmap[bshift(val(pText[textPos-1]), -3) + 1]), bshift(1, band(val(pText[textPos-1]), 7))))
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
      end
    end

  !-----------------------------------------------------------------------------
  ! 'V' - NON-WORD BOUNDARY (\B)
  !-----------------------------------------------------------------------------
  ! Matches positions where word boundary does not exist
  !-----------------------------------------------------------------------------
  of 86                                                                                 ! 'V'
    do realTextLen                                                                      ! (inside a lookbehind len stops where the lookbehind stands)
    if textPos = 1
      if len < 1
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
      elsif not self.isWordChar(pText[1])
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
      end
    elsif textPos > len
      if not self.isWordChar(pText[len])
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
      end
    else
      if choose(band(val(wordCharBitmap[bshift(val(pText[textPos]), -3) + 1]), bshift(1, band(val(pText[textPos]), 7)))) = | ! (the test of isWordChar for each side, written out here: this is the place that is asked most)
         choose(band(val(wordCharBitmap[bshift(val(pText[textPos-1]), -3) + 1]), bshift(1, band(val(pText[textPos-1]), 7))))
        if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
      end
    end

  !-----------------------------------------------------------------------------
  ! 'K' - RESET MATCH START (\K)
  !-----------------------------------------------------------------------------
  ! Zero-width. Records current position as the new reported match start.
  ! Text matched before \K is used for matching but excluded from the result.
  ! Example: 'foo\Kbar' on 'foobar' returns 'bar' starting at position 4
  !
  ! IMPORTANT: We save and restore kAnchorPos on failure so that if this
  ! branch backtracks, a sibling branch that succeeds WITHOUT \K does not
  ! inherit a stale anchor position from the failed branch.
  ! Example: 'foo\Kbaz|foobar' on 'foobar' - the \K branch fails, the
  ! foobar branch succeeds; without restore, kAnchorPos would wrongly be 4.
  !-----------------------------------------------------------------------------
  of 75                                                                                 ! 'K'
    oldKAnchorPos   = self.kAnchorPos                                                   ! save in case this branch backtracks
    self.kAnchorPos = textPos
    if self.TryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
    self.kAnchorPos = oldKAnchorPos                                                     ! restore on backtrack - do not leave stale anchor

  !-----------------------------------------------------------------------------
  ! 'P' - ABSOLUTE START ANCHOR (\A)
  !-----------------------------------------------------------------------------
  ! Hard-wired to position 1. Ignores (?m) multiline mode entirely.
  ! If textPos is not 1 this anchor never matches - period.
  ! If findPos was called with pStart > 1 it already returned 0 from the
  ! fast-path above, so textPos will only be 1 here.
  !-----------------------------------------------------------------------------
  of 80                                                                                 ! 'P'
    if textPos = 1
      if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
    end

  !-----------------------------------------------------------------------------
  ! 'T' - ABSOLUTE end ANCHOR (\z)
  !-----------------------------------------------------------------------------
  ! Matches ONLY at the absolute end of the string (textPos > len).
  ! No exceptions: a trailing newline does not satisfy \z.
  ! Ignores (?m) multiline mode.
  !-----------------------------------------------------------------------------
  of 84                                                                                 ! 'T'
    do realTextLen                                                                      ! (inside a lookbehind len stops where the lookbehind stands)
    if textPos > len
      if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
    end

  !-----------------------------------------------------------------------------
  ! 'J' - end OR BEFORE FINAL NEWLINE (\Z)
  !-----------------------------------------------------------------------------
  ! Like \z but forgives a single trailing newline (LF or CRLF) at the very
  ! end of the string.  Only that one terminal sequence is forgiven; any
  ! internal newline does not satisfy \Z.
  !
  ! The same places as $ without (?m): see isEndOrFinalBreak.
  !-----------------------------------------------------------------------------
  of 74                                                                                 ! 'J'
    do realTextLen                                                                      ! (inside a lookbehind len stops where the lookbehind stands)
    if self.isEndOrFinalBreak(pText, textPos, len)
      if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
    end

  !-----------------------------------------------------------------------------
  ! 'F' - CONTIGUOUS / PREVIOUS MATCH end ANCHOR (\G)
  !-----------------------------------------------------------------------------
  ! Anchors to gAnchorPos - the position where the current findPos search
  ! started (which equals the end of the previous match in a matchAll loop).
  ! If textPos does not equal gAnchorPos the match fails immediately,
  ! preventing the engine from skipping over non-matching text.
  !-----------------------------------------------------------------------------
  of 70                                                                                 ! 'F'
    if textPos = self.gAnchorPos
      if self.tryMatch(pText, textPos, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
    end

  !-----------------------------------------------------------------------------
  ! 'U' - GENERIC LINE break (\R)
  !-----------------------------------------------------------------------------
  ! Matches any line break sequence: \r\n (2 chars), \n (1 char), \r (1 char)
  !-----------------------------------------------------------------------------
  of 85                                                                                 ! 'U'
    z = self.checkLineBreak(pText, textPos, len)
    if z > 0
      goto plainMatched
    end

  of 76                                                                                 ! 'L' literal
    if textPos > 0
      z = self.patterns.value._dataEnd
      if z < 1                                                                          ! should never happen - just being safe
        self.lastError.setValue('[VitRegex.tryMatch] Unexpected empty pattern value')
        self.lastError.trace()
        return false
      end

      if textPos + z - 1 <= len
        if self.patterns.noCase
          if vrFoldCmp(address(self.patterns.value.valuePtr), address(pText)+textPos-1, z) = 0
            goto plainMatched
          end
        else
          if vrMemCmp(address(self.patterns.value.valuePtr), address(pText)+textPos-1, z) = 0
            goto plainMatched
          end
        end
      end
    end

  !-----------------------------------------------------------------------------
  ! A CLASS, \d \w \s \h \v \D \W \S OR THE DOT: one character
  !-----------------------------------------------------------------------------
  ! The same tests as in the loops of the quantifiers above and in checkChar
  !-----------------------------------------------------------------------------
  of 67                                                                                 ! 'C' - Character class
    if textPos > 0 and textPos <= len
      z = val(pText[textPos])
      if band(val(self.patterns.bitmap[bshift(z, -3) + 1]), bshift(1, band(z, 7))) then goto plainOne.
    end

  of 68                                                                                 ! 'D' - \d
    if textPos > 0 and textPos <= len
      case val(pText[textPos])
      of 48 to 57
        goto plainOne
      end
    end

  of 87                                                                                 ! 'W' - \w
    if textPos > 0 and textPos <= len
      case val(pText[textPos])
      of 97 to 122 orof 65 to 90 orof 48 to 57 orof 95
        goto plainOne
      end
    end

  of 65                                                                                 ! 'A' - Any character
    if textPos > 0 and textPos <= len
      if self.patterns.tokenDotAll then goto plainOne.
      case val(pText[textPos])
      of 13 orof 10
        goto tryNextAlt
      end
      goto plainOne
    end

  of 83                                                                                 ! 'S' - \s
    if textPos > 0 and textPos <= len
      case val(pText[textPos])
      of 32 orof 9 orof 13 orof 10
        goto plainOne
      end
    end

  of 72                                                                                 ! 'H' - \h
    if textPos > 0 and textPos <= len
      case val(pText[textPos])
      of 32 orof 9 orof 160
        goto plainOne
      end
    end

  of 73                                                                                 ! 'I' - \v
    if textPos > 0 and textPos <= len
      case val(pText[textPos])
      of 10 to 13
        goto plainOne
      end
    end

  of 88                                                                                 ! 'X' - \D (non-digit)
    if textPos > 0 and textPos <= len
      case val(pText[textPos])
      of 48 to 57
        goto tryNextAlt
      end
      goto plainOne
    end

  of 89                                                                                 ! 'Y' - \W (non-word)
    if textPos > 0 and textPos <= len
      case val(pText[textPos])
      of 97 to 122 orof 65 to 90 orof 48 to 57 orof 95
        goto tryNextAlt
      end
      goto plainOne
    end

  of 90                                                                                 ! 'Z' - \S (non-whitespace)
    if textPos > 0 and textPos <= len
      case val(pText[textPos])
      of 32 orof 9 orof 13 orof 10
        goto tryNextAlt
      end
      goto plainOne
    end
  else
    ! fallback to checkChar character matching for character classes, escape sequences, etc.
    if textPos > 0 and textPos <= len
      if self.checkChar(pText[textPos], c, self.patterns.value, self.patterns.noCase, self.patterns.tokenDotAll)
        if self.tryMatch(pText, textPos + 1, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.
      end
    end
  end

  goto tryNextAlt

  !-----------------------------------------------------------------------------
  ! A SINGLE TOKEN HAS MATCHED: the token after it
  !-----------------------------------------------------------------------------
  ! When the token after this one is also a single token without a quantifier that takes text (nextPlain), it is
  ! matched in this call and not in a call of its own: \d\d\d\d-\d\d takes two calls, not eight. The answer is the
  ! same, because such a token is never the first of an alternative, so when it or what follows it fails there is
  ! nothing to put back and nothing else to try at its place: the "no" only travels back to the token this call
  ! began with. That token's place is kept at the first step (scanPos and checkPos are free: only single tokens
  ! are matched between here and the next call), and tryNextAlt goes back to it before it looks for the next
  ! alternative. Each step counts one deeper and one step more, as the call would, and where the call would meet
  ! a limit the call is made, so the limits act at the same token as with a call for every token.
plainOne                                                                                ! the token took one character
  z = 1
plainMatched                                                                            ! the token took z characters
  if self.patterns.nextPlain and patternPos < patternEnd and depth < self.maxRecursionDepth and self.matchSteps < self.maxMatchSteps and ~textEnd
    if ~band(flags, tM_chained)
      flags    = bor(flags, tM_chained)
      scanPos  = textPos
      checkPos = patternPos
    end
    textPos    += z
    patternPos += 1
    depth      += 1
    goto startAgain
  end
  if self.tryMatch(pText, textPos + z, patternPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.

  ! All match attempts failed - try alternation if available
tryNextAlt                                                                              ! the end of every failure: go on to the next alternative, if this token may
  if band(flags, tM_chained)                                                            ! single tokens were matched one after another: back to the one this call began with
    depth     -= (patternPos - checkPos)
    patternPos = checkPos
    textPos    = scanPos
  end
  if nextAlt > patternEnd then nextAlt = 0.                                             ! nextAlt: the | that ends this token's alternative, read with the token (0 unless it is the first of its alternative)
  if ~nextAlt then return false.
  ! Start again rather than call tryMatch one level deeper: a list of any number of alternatives then takes one level
  patternPos = nextAlt + 1
  startMatchIdx += matchCount
  matchCount = 0
  flags = 0
  goto startAgain

!-------------------------------------------------------------------------------
! Routines of tryMatch (they use its local data)
!-------------------------------------------------------------------------------
realTextLen  routine                                  ! the anchors look at the real end of the text: inside a lookbehind len is cut back
  if self.lookbehindPatEnd                            ! to where the lookbehind stands (for the tokens that consume), but \b $ \z \Z
    len = size(pText)                                 ! must see the character that really follows
    if textEnd > 0 and textEnd < len then len = textEnd.
  end

untrustedNo  routine                                  ! the contents of a negative lookaround met the depth or flow limit and gave "no":
  if self.recursionExceeded then exit.                ! (the limit itself still stands, and lastError says which)
  self.recursionExceeded = true                       ! that "no" may be wrong, so the search gives no match, as at the depth limit
  self.lastError.setValue('[VitRegex.tryMatch] The contents of a negative lookahead or lookbehind reached maxRecursionDepth or maxFlowSteps, so their "no match" cannot be trusted: the search gives no match')
  self.lastError.trace()

limitFallback  routine                                           ! the depth or flow limit was reached inside a repeated group (Strategies 3 and 4)
  if self.matchSteps > self.maxMatchSteps or self.searchTimedOut ! maxMatchSteps or maxSearchTime was passed: the search is stopping, and lastError says so
    do restoreCapture
    return false
  end
  ! Many counted groups may be open at once, each inside a repetition of the same outer group, as in (?:(?:\d\.){3};)+
  ! If each of them tried the rest again the work would double with every one. So after a few of them the outer
  ! group is left to do it: one repetition at a time it needs little depth.
  ! An outer group with an exact count {n} is taken as well. When its repetitions can match in one way only the answer
  ! is the same, so it takes over as early as a repeated group does. Otherwise it could miss a match that the groups
  ! inside still find, so they go on by themselves until the search has used a hundredth of maxMatchSteps at one place.
  ! From then on, for the rest of the search, it takes over early too: every later place would use as many steps again.
  self.nestedFallbacks += 1
  if self.nestedFallbacks > 8
    loop x = self.stackTop to 1 by -1                  ! (nextPos, z, checkPos and scanPos are free here)
      nextPos = self.stackAddr + x * 24
      peek(nextPos + 8, z)                             ! the opening bracket of the entry
      if z >= patternPos and ~self.callAt then cycle.  ! (in a recursion every entry on the stack is a group around this one, wherever it stands in the pattern)
      peek(nextPos + 20, checkPos)                     ! matched by flow-through?
      peek(nextPos + 12, scanPos)                      ! the repetitions an exact count still needs
      if ~checkPos and ~scanPos then cycle.            ! a group matched once has no other way to match
      get(self.patterns, z)
      if self.patterns.linkIndex > bracketPos or self.callAt
        if ~checkPos
          if self.matchSteps > self.maxMatchSteps / 100 then self.slowSearch = true.
          if ~self.slowSearch and ~self.isOneWayRepeat(z, self.patterns.linkIndex) then cycle.
        end
        do restoreCapture
        return false                                   ! (recursionExceeded still stands: the outer group sees it)
      end
    end
  end
  self.recursionExceeded = false                       ! forget the limit: this group is now matched one repetition at a time
  if ~self.isOneWayRepeat(patternPos, bracketPos)
    self.limitFallbacks += 1                           ! (a negative lookaround checks this: see untrustedNo)
    if ~self.limitWarned then self.limitWarned = 1.
  end
  if self.flowStepsExceeded then self.limitWarned = 2.
  ! lastError holds the message of the limit just met. It goes when the answer is the same in any case, but a
  ! warning that an earlier group of this search left stays.
  case self.limitWarned
  of 0
    self.lastError._dataEnd = 0
  of 1
    self.lastError.setValue('[VitRegex.tryMatch] maxRecursionDepth reached in a repeated group: it was matched one repetition at a time, so a match may have been missed or a later one found instead')
  else
    self.lastError.setValue('[VitRegex.tryMatch] maxFlowSteps passed at one place: from there repeated groups are matched one repetition at a time, and a match may have been missed')
  end

greedyPhase  routine                                  ! Strategy 2, phase 1: the group as many times as possible, each repetition by itself
  scanPos = textPos
  matchCount = 0
  chainFails = 0                                      ! 1 = failures of this group may be noted (see knownFail), 2 = an end known to fail was reached
  if qMax = -1 and ~band(flags, tM_qIsLazy) and patternEnd = self.lastToken and self.noBackref then chainFails = 1.
  do capSave                                          ! the state before the first repetition
  do greedyReps

greedyReps  routine                                   ! ... the repetitions, from scanPos on, until there are qMax of them or one fails
  loop
    ! Check if we've hit the maximum
    if qMax <> -1 and matchCount >= qMax then break.

    ! Try to match the group content in isolation
    if self.tryMatch(pText, scanPos, patternPos+1, bracketPos-1, depth+1, startMatchIdx + matchCount)
      peek(self.capAddr + 4, nextPos)                 ! Get where this group match ended
      nextPos += 1
      ! Store this match position
      matchCount += 1
      self.posArray.set(startMatchIdx + matchCount, nextPos)
      ! The group's own capture is this repetition, so that a backreference to it in the next one sees it
      ! (phase 2 and restoreCapture set it again afterwards)
      if thisGroupID > 0 and thisGroupID < self.capCount
        poke(self.capAddr + bshift(thisGroupID, 3), scanPos)
        x = nextPos - 1
        poke(self.capAddr + bshift(thisGroupID, 3) + 4, x)
      end
      do capSave                                      ! and after each

      ! Zero-width infinite loop guard - prevent infinite looping when a group
      ! matches zero characters (e.g. (a*)+ on 'x' where a* always matches empty).
      !
      ! We break only once matchCount >= qMin, because:
      !   - We need at least qMin iterations to satisfy the quantifier minimum.
      !   - Additional zero-width matches beyond qMin all land at the same position
      !     and produce no new backtrack candidate, so they are pointless.
      ! Examples:
      !   (a*)+   on 'x': qMin=1, breaks after 1st zero-width (matchCount=1 >= 1)
      !   (a*){2} on 'x': qMin=2, allows 1st (matchCount=1 < 2), breaks on 2nd
      !   (a*)*   on 'x': qMin=0, breaks after 1st zero-width (matchCount=1 >= 0)
      if nextPos = scanPos and matchCount >= qMin then break.

      ! From this end on every number of repetitions is known to fail: only those before it are left to try
      if chainFails and self.chainStamp = self.flowMemoStamp
        if self.knownFail(bracketPos, nextPos, patternEnd, -1, false) or self.knownFail(bracketPos, nextPos, patternEnd, -2, false)
          chainFails = 2
          matchCount -= 1
          break
        end
      end

      scanPos = nextPos
    else
      break                                           ! Can't match any more
    end
  end

restoreCapture  routine                               ! the group's capture as it was when this call began with the group
  if thisGroupID > 0 and thisGroupID < self.capCount
    poke(self.capAddr + bshift(thisGroupID, 3), oldStart)
    poke(self.capAddr + bshift(thisGroupID, 3) + 4, oldEnd)
  end

capRef  routine                  ! the group a backreference stands for: refIdx = its place (the group number + 1), oldStart and oldEnd = what
  refIdx   = self.backrefIndex() ! it holds now (0 and 0 when there is no such group). oldStart and oldEnd are free where a token is matched.
  oldStart = 0
  oldEnd   = 0
  if refIdx >= 1 and refIdx <= self.capCount
    peek(self.capAddr + bshift(refIdx - 1, 3), oldStart)
    peek(self.capAddr + bshift(refIdx - 1, 3) + 4, oldEnd)
  end

skipGroup  routine               ! the rest of the pattern, with the group left out
  if self.tryMatch(pText, textPos, bracketPos+1, patternEnd, depth+1, startMatchIdx + matchCount) then return true.

capFind  routine                                      ! the capturing groups inside the group or assertion (numbered one after another),
  get(self.patterns, patternPos)                      ! and capW, the longs one saved set takes: where \K put the start, two a group.
  capFirst = self.patterns.capFirst                   ! The first and the last are kept on the opening token (see linkPatterns),
  capLast  = self.patterns.capLast                    ! which is left as the token read
  capW = 1
  if capFirst then capW += (capLast - capFirst + 1) * 2.

capSave  routine                                                      ! where \K put the start and the captures of the groups inside, as they stand after matchCount repetitions
  if capFirst                                                         ! (the captures of the groups inside lie one after another in memory: one copy takes them all)
    self.capArray.set(capBase + (matchCount + 1) * capW, 0)           ! room for the whole set - the array may move, so its address is taken after this
    x = capLast
    if x >= self.capCount then x = self.capCount - 1.
    if x >= capFirst then vrMemCpy(address(self.capArray.intArraySt.valuePtr) + bshift(capBase + matchCount * capW + 1, 2), self.capAddr + bshift(capFirst, 3), bshift(x - capFirst + 1, 3)).
  end
  self.capArray.set(capBase + matchCount * capW + 1, self.kAnchorPos)
  self.capTop = capBase + (matchCount + 1) * capW                     ! a call made from here saves above them

capPut  routine                                                       ! the same put back as they stood after z repetitions (a set that capSave has saved)
  self.kAnchorPos = self.capArray.get(capBase + z * capW + 1)
  if capFirst
    x = capLast
    if x >= self.capCount then x = self.capCount - 1.
    if x >= capFirst then vrMemCpy(self.capAddr + bshift(capFirst, 3), address(self.capArray.intArraySt.valuePtr) + bshift(capBase + z * capW + 1, 2), bshift(x - capFirst + 1, 3)).
  end

!===============================================================================
! VitRegex.timeIsUp - has this call taken longer than maxSearchTime?
!===============================================================================
! Asked only when maxSearchTime is above 0: at each place that is tried, once in 256 steps of tryMatch, and after a long
! run of one token. When the
! time is up the search stops as it does when maxMatchSteps is passed.
!===============================================================================
vitRegex.timeIsUp Procedure() !,bool
!===============================================================================
passed  long,auto
  code
  passed = vrTickCount() - self.searchStart ! thousandths of a second: not clock(), which starts again at midnight and can be set
  if passed / 10 < self.maxSearchTime then return false.
  self.searchTimedOut    = true
  self.recursionExceeded = true             ! findPos gives no match and stops searching
  self.lastError.setValue('[VitRegex.findPos] maxSearchTime passed: the search was stopped, and a match may have been missed')
  self.lastError.trace()
  return true

!===============================================================================
! VitRegex.traceCut - the text for a trace line of the debug version
!===============================================================================
! RETURNS the text, or its first traceMaxChars characters when traceMaxChars is above 0.
!===============================================================================
vitRegex.traceCut Procedure(*string pText)  !,string
!===============================================================================
  code
  if size(pText) < 1 then return ''.
  if self.traceMaxChars > 0 and size(pText) > self.traceMaxChars then return pText[1 : self.traceMaxChars].
  return pText

!===============================================================================
! VitRegex.traceEnd - the last place of a matched text to show in a trace line: traceMaxChars characters at most
!===============================================================================
vitRegex.traceEnd Procedure(long pFrom, long pTo) !,long
!===============================================================================
  code
  if self.traceMaxChars > 0 and pTo - pFrom >= self.traceMaxChars then return pFrom + self.traceMaxChars - 1.
  return pTo

!===============================================================================
! VitRegex.isEndOrFinalBreak - is this the end of the text, or just before a line end that ends it?
!===============================================================================
! The places where $ (without (?m)) and \Z match:
!   1. past the last character
!   2. on a CR or LF that is the last character (but not on the LF of a CRLF)
!   3. on the CR of a CRLF that ends the text
!===============================================================================
vitRegex.isEndOrFinalBreak Procedure(*string pText, long pPos, long pLen) !,bool
!===============================================================================
  code
  if pPos > pLen then return true.
  if pPos = pLen and pText[pLen] = '<13>' then return true.
  if pPos = pLen and pText[pLen] = '<10>' and ~(pLen > 1 and pText[pLen-1] = '<13>') then return true. ! (not between the CR and LF of a CRLF)
  if pPos = pLen - 1 and pLen > 1 and pText[pLen-1] = '<13>' and pText[pLen] = '<10>' then return true.
  return false

!===============================================================================
! VitRegex.checkChar - Test if Character Matches Token
!===============================================================================
! Tests whether a character matches a specific token type.
! Handles case sensitivity, character classes, and escape sequences.
!
! TOKEN TYPES HANDLED:
!   'L' = Literal character
!   'A' = Any character (.) - respects dotAll mode
!   'D' = Digit (\d)
!   'W' = Word character (\w)
!   'S' = Whitespace (\s)
!   'H' = Horizontal whitespace (\h)
!   'I' = Vertical whitespace (\v)
!   'X' = Non-digit (\D)
!   'Y' = Non-word (\W)
!   'Z' = Non-whitespace (\S)
!   'C' = Character class ([...])
!
!===============================================================================
vitRegex.checkChar Procedure(string pChar, string pTokenType, *StringTheory pTokenValue, bool pNoCase, bool pDotAll) !,BOOL
!===============================================================================
x           long,auto
bChar       &byte
bTok        &byte
  code
  ! Validate input
  if size(pChar) <> 1 or size(pTokenType) <> 1 or ~pTokenType or ~pTokenValue._dataEnd then return false.
  bChar &= (address(pChar))
  bTok &= (address(pTokenValue.valuePtr))
  case val(pTokenType)
  !-----------------------------------------------------------------------------
  ! 'L' - LITERAL CHARACTER
  !-----------------------------------------------------------------------------
  of 76                                               ! 'L'
    if pNoCase
      return choose(val(foldLower[bChar + 1]) = bTok) ! note: bTok is already lower case
    else
      return choose(bChar = bTok)
    end

  !-----------------------------------------------------------------------------
  ! 'A' - ANY CHARACTER (.)
  !-----------------------------------------------------------------------------
  ! In normal mode: matches anything except newlines
  ! In dotAll mode (?s): matches everything including newlines
  !-----------------------------------------------------------------------------
  of 65                                               ! 'A'
    if pDotAll
      return true                                     ! Matches everything
    else
      case bChar
        of 13 orof 10                                 ! CR or LF
        return false
      else
        return true
      end
    end

  !-----------------------------------------------------------------------------
  ! ESCAPE SEQUENCES
  !-----------------------------------------------------------------------------
  of 68                                               ! 'D' \d = [0-9] digits
    case bChar
    of 48 to 57
      return true
    else
      return false
    end

  of 87                                               ! 'W' \w = [a-zA-Z0-9_]
    case bChar
    of 97 to 122 orof 65 to 90 orof 48 to 57 orof 95
      return true
    else
      return false
    end

  of 83                                               ! 'S' \s = space, tab, CR, LF
    case bChar
    of 32 orof 9 orof 13 orof 10
       return true
    else
       return false
    end

  of 72                                               ! 'H' \h = space, tab, NBSP
                                                      ! inlined test for Horizontal Whitespace ie. space, tab, or non-breaking space
    case bChar
    of 32 orof 9 orof 160
       return true
    else
       return false
    end

  of 73                                               ! 'I' \v = LF, VT, FF, CR
    case bChar
    of 10 to 13
       return true
    else
       return false
    end

  of 88                                               ! 'X' \D = not digit
    case bChar
    of 48 to 57
      return false
    else
      return true
    end

  of 89                                               ! 'Y' \W = not word char
    case bChar
    of 97 to 122 orof 65 to 90 orof 48 to 57 orof 95
       return false
    else
       return true
    end

  of 90                                               ! 'Z' \S = not whitespace
    case bChar
    of 32 orof 9 orof 13 orof 10                      ! space,tab,CR,LF
       return false
    else
       return true
    end

  !-----------------------------------------------------------------------------
  ! 'C' - CHARACTER CLASS ([...])
  !-----------------------------------------------------------------------------
  ! Syntax:
  !   [abc] = matches a, b, or c
  !   [^abc] = matches anything except a, b, or c (negated)
  !   [a-z] = matches any character from a to z (range)
  !   [a-zA-Z0-9] = multiple ranges
  !-----------------------------------------------------------------------------
  of 67                                               ! 'C'
    ! O(1) Bitmap Lookup
    ! We ignore pTokenValue here because the work was done at compile time.
    ! We also ignore pNoCase here because we included the case variations into the bitmap directly.

    x = bChar

    ! Check the specific bit
    ! Byte Index = (x / 8) + 1  -> bshift(x, -3) + 1
    ! Bit Mask   = 1 << (x % 8) -> bshift(1, BAND(x, 7))

    if band(val(self.patterns.bitmap[bshift(x, -3) + 1]), bshift(1, band(x, 7)))
      return true
    else
      return false
    end
  end

  return false

!===============================================================================
! CHARACTER CLASSIFICATION METHODS
!===============================================================================
! These implement the various character class tests
!===============================================================================

!===============================================================================
! VitRegex.isWordChar - Test for Word Character
!===============================================================================
! RETURNS true if character is a-z, A-Z, 0-9, or _
! Used by \w escape sequence and \b word boundary
!===============================================================================
vitRegex.isWordChar Procedure(string pChar)
b &byte
!wordCharBitmap string('<0,0,0,0,0,0,255,3,254,255,255,135,254,255,255,7,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0>'),static
! the above 32 byte (256 bit) bitmap gives one bit per character 0-255
! breakdown:
!  <0,0,0,0,0,0>        ! Bytes 1-6:    ASCII 0-47    (no word chars)
!  <255,3>              ! Bytes 7-8:    ASCII 48-63   ('0'-'7' then '8'-'9')
!  <254,255,255,135>    ! Bytes 9-12:   ASCII 64-95   ('A'-'Z' and '_')
!  <254,255,255,7>      ! Bytes 13-16:  ASCII 96-127  ('a'-'z')
!  <0,...etc (all 0)    ! Bytes 17-24:  ASCII 128-255 (no word chars)
  code
  if size(pChar) < 1 then return false.
  b &= (address(pChar))
  ! optimised code using bitmap
  return choose(band(val(wordCharBitmap[bshift(b, -3) + 1]), bshift(1, band(b, 7))))

!===============================================================================
! VitRegex.isVerticalWhitespace - Test for Vertical Whitespace
!===============================================================================
! RETURNS true if character is LF, VT, FF, or CR
! Used by \v escape sequence and dotAll mode
!===============================================================================
vitRegex.isVerticalWhitespace Procedure(string pChar)
b &byte
  code
  if size(pChar) < 1 then return false.
  b &= (address(pChar))
  case b
  of 10 to 13   ! LF, VT, FF, CR
    return true
  end
  return false

!===============================================================================
! VitRegex.checkLineBreak - Check for Generic Line Break (\R)
!===============================================================================
! Checks if current position matches a line break sequence.
!
! Matches (in order of preference):
!   \r\n (CRLF - Windows) -> 2 characters
!   \n (LF - Unix) -> 1 character
!   \r (CR - old Mac) -> 1 character
!
! RETURNS:
!   2 if matched \r\n (CRLF)
!   1 if matched \n (LF) or \r (CR)
!   0 if no line break at this position
!===============================================================================
vitRegex.checkLineBreak Procedure(*string pText, long pPos, long pLen) !,long
!===============================================================================
  code
  if pPos > pLen then return 0.

  case val(pText[pPos])
  of 13                                                                ! \r (CR)
    if pPos < size(pText) and pText[pPos+1] = '<10>'                   ! \r\n
      return choose(pPos < pLen, 2, 0)                                 ! (0: a lookbehind that ends between the two: they are one line break, not split)
    else
      return 1
    end
  of 10                                                                ! \n (LF)
    return 1
  end

  return 0                                                             ! No line break

!===============================================================================
! GROUP ACCESS METHODS
!===============================================================================

!===============================================================================
! VitRegex.getGroupIndex (overload)
!===============================================================================
vitRegex.getGroupIndex Procedure(string pName)
!===============================================================================
  code
  return self.getGroupIndex(pName)

!===============================================================================
! VitRegex.getGroupIndex - Look Up Group Number by Name
!===============================================================================
! Searches groupNames for the specified name and RETURNS the group number.
!
! INDEXING:
!   groupNames[1] = name for Group 1
!   groupNames[2] = name for Group 2
!   etc.
!
! RETURNS: Group number (1-based), or 0 if not found
!===============================================================================
vitRegex.getGroupIndex Procedure(*string pName)
!===============================================================================
x long,auto
  code

  if ~pName then return 0. ! no name (a group without one has a blank line in groupNames)

  ! Scan the groupNames to find which ID belongs to this name
  loop x = 1 to records(self.groupNames)
    if self.groupNames.getLine(x) = pName
      return x             ! Return the group number (which equals the line number)
    end
  end

  return 0                 ! Not found

!===============================================================================
! VitRegex.getGroup - Get Captured Text by Group Number
!===============================================================================
! RETURNS the text captured by the specified group.
!
! INDEXING:
!   pIndex = 0 -> Get from matchGroups[1] (Group 0 = full match)
!   pIndex = 1 -> Get from matchGroups[2] (Group 1)
!   pIndex = N -> Get from matchGroups[N+1] (Group N)
!
! RETURNS: Captured text, or '' if group didn't match or is invalid
!===============================================================================
vitRegex.getGroup Procedure(long pIndex)
  code
  ! Note: group index is 0-based so we add 1 to get correct queue position
  ! The first entry (index 0 and queue entry 1) is the COMPLETE match
  pIndex += 1

  ! Validate index
  if pIndex < 1 or pIndex > records(self.matchGroups) then return ''.

  get(self.matchGroups, pIndex)

  ! Check if group actually matched
  if errorcode() or self.matchGroups.startPos < 1                           |
                 or self.matchGroups.endPos < self.matchGroups.startPos     |
                 or self.matchGroups.endPos > size(self.matchedText)
    return ''                                                               ! Group didn't match or is invalid
  elsif ~self.textThere(self.matchGroups.startPos, self.matchGroups.endPos)
    return ''                                                               ! the text was freed after the search
  else
    return self.matchedText[self.matchGroups.startPos : self.matchGroups.endPos]
  end

!===============================================================================
! VitRegex.textThere - can these places of the text searched last still be read?
!===============================================================================
! The groups are kept as places in the text, not as copies. When the program frees or disposes a long text after the
! search, its memory goes back to Windows, and reading it would end the program with an access violation. So Windows is
! asked to read it first: that fails without ending the program, and takes no longer in a long text than in a short one.
! (The memory of a short text stays with the program: then other characters may stand there.)
! RETURNS false, with a message in lastError, when the text is gone.
!===============================================================================
vitRegex.textThere Procedure(long pFrom, long pTo) !,bool
!===============================================================================
place   ulong,auto
last    ulong,auto
one     byte,auto                                  ! the character read
  code
  if self.textHeld then return true.                              ! replace asks, in the middle of its work: the text cannot have gone
  if pFrom > 0 and pTo >= pFrom and pTo <= size(self.matchedText)
    place = address(self.matchedText) + pFrom - 1
    last  = address(self.matchedText) + pTo - 1
    loop                                                          ! one character in each page of memory (4096 bytes), and the last one
      if ~vrReadMemory(-1, place, address(one), 1, 0) then break. ! (-1 = this program)
      if place = last then return true.
      place += 4096
      if place > last then place = last.
    end
  end
  self.lastError.setValue('[VitRegex.getGroup] the text that was searched is no longer there: it was freed or changed after the search. Read the groups before that')
  self.lastError.trace()
  return false

!===============================================================================
! VitRegex.getNamedGroup (overloads)
!===============================================================================
vitRegex.getNamedGroup  Procedure(string pName)
  code
  return self.getNamedGroup(pName)

vitRegex.getNamedGroup  Procedure(StringTheory pName)
  code
  if pName &= null then return ''.
  return self.getNamedGroup(pName.getValuePtr())

!===============================================================================
! VitRegex.getNamedGroup - Get Captured Text by Group Name
!===============================================================================
! RETURNS the text captured by a named group.
!
! NOTE: In alternation, multiple groups with the same name can exist.
! This RETURNS the first of them that took part in the match (its text may be empty).
!
! RETURNS: Captured text, or '' if group didn't match or doesn't exist
!===============================================================================
vitRegex.getNamedGroup Procedure(*string pName)
!===============================================================================
x     long,auto
y     long,auto
named bool(false) ! a group has this name
  code
  if ~pName then return ''.                                                        ! no name (the unnamed groups have blank lines in groupNames)

  ! Loop all groupNames looking for every group that shares this name
  loop x = 1 to records(self.groupNames)
    if self.groupNames.getLine(x) <> pName then cycle.

    ! Found a group with this name - check if it participated in the match
    named = true
    loop y = 1 to records(self.matchGroups)
      get(self.matchGroups, y)
      if self.matchGroups.groupId <> x then cycle.
      if self.matchGroups.startPos < 1 then cycle.                                 ! Didn't participate
      if self.matchGroups.endPos < self.matchGroups.startPos then return ''.       ! Zero-width (valid empty string)
      if ~self.textThere(self.matchGroups.startPos, self.matchGroups.endPos) then return ''. ! the text was freed after the search
      return self.matchedText[self.matchGroups.startPos : self.matchGroups.endPos] ! Return the captured text
    end
  end

  if named then return ''.                                                         ! the name is there, and none of its groups took part

  ! some regex engines allow ${1} for group 1: a name of digits only is a group number, and ${0} the whole match,
  ! as $0 is. No more than 9 digits, so that the number fits a LONG (a longer one is no group).
  y = len(clip(pName))
  loop x = 1 to y - 1
    if pName[x] <> '0' then break.                                                 ! leading zeros do not count
  end
  if y - x < 9
    loop x = 1 to y
      if val(pName[x]) < 48 or val(pName[x]) > 57 then break.                      ! not a digit (1.5, +1 and the like are no group number)
    end
    if x > y
      x = pName
      return self.getGroup(x)                                                      ! treat "name" as group number
    end
  end
  return ''

!===============================================================================
! VitRegex.debugInfo - Generate Debug Output
!===============================================================================
! Creates a detailed dump of the compiled pattern and match groups.
! Useful for debugging pattern compilation and match results.
!
! Parameters:
!   pSt - StringTheory to store the debug output
!   pTrace - If true, send output to trace log
!   pLog - If true, save output to file
!   pFileName - Optional start of the filename: the date and time come after it (default: 'RegexDebug')
!               With a drive (C:\logs\rx) or a server (\\server\logs\rx) it is used as it is, else it is
!               taken from the current folder
!===============================================================================
vitRegex.debugInfo Procedure(StringTheory pSt, bool pTrace=true, bool pLog=true, <string pFileName>)
!===============================================================================
x       long,auto
qMax    string(10),auto
  code
  if pSt &= null then return.
  pSt.setValue('Compiled Regex: ' & self.compiledPattern.getValue() & '<13,10>')
  if ~self.compiledPattern._dataEnd then pSt.append('No pattern is compiled: compileRegex was not called, or it failed<13,10>').
  pSt.append('lastError: ' & self.lastError.getValue() & '<13,10>')
  pSt.append('recursionExceeded: ' & choose(~self.recursionExceeded, 'No', 'Yes') & '   flowStepsExceeded: ' & choose(~self.flowStepsExceeded, 'No', 'Yes') & |
              '   searchTimedOut: ' & choose(~self.searchTimedOut, 'No', 'Yes') & '<13,10,13,10>')

  pSt.append('Idx     Type    GrpID    Value             Name              Quant         Lazy  Atomic  Modes<13,10>')
  pSt.append(all('-', 94) & '<13,10>')

  ! Dump all pattern tokens
  loop x = 1 to records(self.patterns)
    get(self.patterns, x)

    ! Format quantMax (-1 = infinite)
    if self.patterns.quantMax = -1
      qMax = 'inf'
    else
      qMax = self.patterns.quantMax
    end

    pSt.append(self.pad(x, 5) & ' | '                       &                      |
               self.pad(self.patterns.tokenType, 5) & ' | ' &                      |
               self.pad(self.patterns.groupID, 6) & ' | '   &                      |
               self.pad(self.patterns.value, 15) & ' | ')

    ! Show group name if this is a group
    if ~self.patterns.groupID
      pSt.append(all(' ',15))
    else
      ! Use groupID directly to look up name (groupNames[N] = name for Group N)
      pSt.append(self.pad(self.groupNames.getLine(self.patterns.groupID), 15))
    end

    pSt.append(' | ' & self.pad(self.patterns.quantMin & ',' & qMax, 12) & ' | ' & |
               choose(~self.patterns.isLazy,  'No ','Yes') & ' | '               & |
               choose(~self.patterns.isAtomic, 'No ', 'Yes') & '  | '            & |
               choose(~self.patterns.noCase, '', 'i') & choose(~self.patterns.tokenDotAll, '', 's') & choose(~self.patterns.tokenMultiLine, '', 'm') & '<13,10>')
  end

  ! Dump match groups info
  pSt.append('<13,10>---------------------<13,10>'                                                      & |
      self.groupCounter & ' Matched groups so expect ' & self.groupCounter+1 & ' queue entries.<13,10>' & |
      'Actual queue entries = ' & records(self.matchGroups)                                             & |
             '<13,10>---------------------<13,10>')

  ! Show all group names
  loop x = 1 to self.groupNames.records()
    pSt.append('name for groupId ' & x & ' ' & self.groupNames.getLine(x) & '<13,10>')
  end
  self.groupNames.join('|')
  pSt.append('combined names: ' & self.groupNames.getValue() & '<13,10,13,10>')
  self.groupNames._DataEnd = 0                                                     ! note we only use the lines queue for group names not the value so we clear the value
                                                                                   ! here to avoid any possible concern or confusion by a Claude/Gemini code review.

  ! Show all match group values
  ! Remember: matchGroups[1] = Group 0, matchGroups[2] = Group 1, etc.
  loop x = 1 to self.groupCounter + 1
    get(self.matchGroups,x)
    if errorcode()
      pSt.append('Error! match group ' & x-1 & ' not found<13,10>')
      cycle
    end

    ! Show group name
    if x = 1 or ~self.groupNames.getLine(self.matchGroups.groupID)
      if x = 1
        pSt.append('group 0 is the full match string and has no name')
      else
        pSt.append('group ' & x-1 & ' has no name')
      end
    else
      pSt.append('group ' & x-1 & ' name = ' & self.groupNames.getLine(self.matchGroups.groupID))
    end

    ! Show captured value
    pSt.append(' from pos ' & self.matchGroups.startPos & ' to ' & self.matchGroups.endPos & ' value = [' &                                                                     |
          choose(self.matchGroups.startPos > 0 and self.matchGroups.endPos >= self.matchGroups.startPos and self.textThere(self.matchGroups.startPos, self.matchGroups.endPos), |
          sub(self.matchedText, self.matchGroups.startPos, self.matchGroups.endPos - self.matchGroups.startPos + 1),'') & ']<13,10>')
  end

  ! Output to trace if requested
  if pTrace
    self.stTmp.setValue(pSt)
    self.stTmp.split('<13,10>')
    loop x = 1 to self.stTmp.records()
      get(self.stTmp.lines,x)
      self.lastError.trace(self.stTmp.lines.line)                                  ! note: do *not* use stTmp.trace as it will be removed from non-tracing version
    end
  end

  ! Save to file if requested
  if pLog
    if omitted(pFileName) or ~pFileName
      pSt.saveFile('.\RegexDebug ' & self.timeStamp() & '.txt')
    else
      pSt.saveFile(choose(pSt.findByte(58,,, pFileName) or sub(left(pFileName), 1, 2) = '\\', '', '.\') & clip(left(pFileName)) & self.timeStamp() & '.txt') ! <colon>
    end
  end

!===============================================================================
! UTILITY METHODS
!===============================================================================

!===============================================================================
! VitRegex.pad (+overloads)
!===============================================================================
! Pads text to a specified length with spaces
! does not truncate clipped text if longer
!===============================================================================
vitRegex.pad Procedure(StringTheory pSt, long pLen)
  code
  if pSt &= null then return all(' ',pLen).
  return self.pad(pSt.getValuePtr(),pLen)

vitRegex.pad Procedure(string pText, long pLen)
  code
  return self.pad(pText,pLen)

vitRegex.pad Procedure(*string pText, long pLen)
clipLen long,auto
  code
  if ~address(pText) or ~pText then return all(' ',pLen).
  clipLen = len(clip(pText))
  if clipLen >= pLen then return pText[1 : clipLen].
  return pText[1 : clipLen] & all(' ', pLen - clipLen)

!===============================================================================
! VitRegex.timeStamp - Generate Timestamp string
!===============================================================================
! RETURNS formatted timestamp for debug file naming
!===============================================================================
vitRegex.timeStamp Procedure()
lClock long,auto
  code
  lClock = clock()
  return ' on ' & format(today(),@d12) & ' at ' & format(lClock,@T05) & format(lClock%100,@N02)

!===============================================================================
! OBJECT POOL METHODS
!===============================================================================
! These manage the StringTheory object pool for memory efficiency
!===============================================================================

!===============================================================================
! VitRegex.getStFromPool - Get StringTheory from Pool
!===============================================================================
! RETURNS a StringTheory object from the pool, or creates a new one if empty.
! This avoids constant allocation/deallocation during compilation.
!===============================================================================
vitRegex.getStFromPool Procedure()
st  &StringTheory
  code
  if records(self.stPool) < 1
    ! Pool empty - allocate new object
    st &= new StringTheory
  else
    ! Reuse object from pool
    get(self.stPool, records(self.stPool))
    st &= self.stPool.st
    delete(self.stPool)
  end
  return st

!===============================================================================
! VitRegex.returnStToPool - Return StringTheory to Pool
!===============================================================================
! RETURNS a StringTheory object to the pool for reuse.
! The object is not disposed - it's kept for future use. Only a large buffer (it held a whole text) is given back:
! otherwise, pattern after pattern, one object of the pool after another would grow to the size of the text.
!===============================================================================
vitRegex.returnStToPool  Procedure(StringTheory pSt)
  code
  if not pSt &= null
    pSt._dataEnd = 0 ! effectively st.free()
    pSt.freeLines()
    if size(pSt.valuePtr) > 65536 then pSt.free(false, true).
    self.stPool.st &= pSt
    add(self.stPool)
  end
  return null

!===============================================================================
!===============================================================================
! VitDynaLong array methods
!===============================================================================
!===============================================================================
! VitDynaLong.construct - Constructor
!===============================================================================
!===============================================================================
vitDynaLong.construct Procedure()
!===============================================================================
  code
! nothing to do here... will only be initialised on first use

!===============================================================================
! VitDynaLong.destruct - Destructor
!===============================================================================
! Cleans up all allocated memory.
!===============================================================================
vitDynaLong.destruct Procedure()
!===============================================================================
  code
  dispose(self.intArraySt)

!===============================================================================
! VitDynaLong.set - sets long at given index position
!                 - expands array if necessary
!===============================================================================
vitDynaLong.set Procedure(long pIdx,long pValue)
!===============================================================================
oldLen   long,auto
newLongs long,auto
  code
  if pIdx < 1 then return.
  if self.intArraySt &= null
    self.intArraySt &= new(StringTheory)                                                 ! allocate ST object first time
    self.intArraySt.setLength(choose(pIdx < 65, 256, bShift(pIdx,2)),true)               ! initially set up for minimum 64 longs
    vrMemSet(address(self.intArraySt.valueptr),0,self.intArraySt._dataEnd)               ! clear to low values
  end
  if pIdx > bShift(self.intArraySt._dataEnd,-2)                                          ! divide len by 4 to give max number of longs
    ! expand the array in one go: room for pIdx longs and at least twice as many as now (so that a list filled one
    ! place at a time is copied only a few times), rounded up to the next 1k (256 longs)
    oldLen = self.intArraySt._dataEnd
    newLongs = bshift(oldLen, -1)                                                        ! twice the longs it holds now (bytes / 4 * 2)
    if newLongs < pIdx then newLongs = pIdx.
    self.intArraySt.setLength(bshift(bshift(newLongs + 255,-8),10),true)                 ! blocks of 256 longs needed, times 1024 bytes
    vrMemSet(address(self.intArraySt.valueptr)+oldLen,0,self.intArraySt._dataEnd-oldLen) ! clear to low values
  end
  poke(address(self.intArraySt.valuePtr)+bshift(pIdx-1,2), pValue)

!===============================================================================
! VitDynaLong.get - gets long at given index position
!===============================================================================
vitDynaLong.get Procedure(long pIdx)                                                     !,long
!===============================================================================
ret  long                                                                                ! not auto
  code
  if (not self.intArraySt &= null) and pIdx > 0 and pIdx <= bshift(self.intArraySt._dataEnd,-2) ! valid position requested?
    peek(address(self.intArraySt.valuePtr)+bshift(pIdx-1,2), ret)
  end
  return ret
!===============================================================================