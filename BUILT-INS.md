# Appendix C: Built-in transforms

This page is Appendix C of the [VitTransform README](README.md).

- [C.1 Analysis](#c1-analysis---the-deep-reads-and-what-each-is-allowed-to-remove) - finds what a pattern cannot, such as a variable that is never used
- [C.2 Idiom cleanups](#c2-idiom-cleanups) - writes a piece of code in a better way
- [C.3 Layout](#c3-layout) - indents, columns, line lengths
- [C.4 Possible-bug checks](#c4-possible-bug-checks) - points out a line that looks like a mistake

Some jobs can't be expressed as a pattern - "is this variable read before it is written?"
needs an analysis, not a rewrite. Those ship as **builtins**, switched on by naming them in
the rule file. Parameters follow the name, comma-separated. A builtin can live inside a
`GROUP` like any rule, which is how the cosmetic suite is kept opt-in.

If a rule file names a builtin the tool does not have - a typo such as `BUILTIN Reindnet` - the
run stops before any file is read. Nothing is changed, and the message names the line and lists
every builtin there is. This holds inside a group that is switched off too.

A builtin looks inside every procedure, method and routine, and in a PROGRAM's own `CODE`, the
part before its first procedure. A program-level object is treated as the main code's own only
when no other code can reach it, since it lives for the whole program. No procedure in the file may
mention it. The file must INCLUDE nothing and have no `MODULE`: either can bring in code from another
of the program's source files, and that code can read program-level data. And the object must not be
declared `EXTERNAL`, `DLL` or `EXPORT`, or sit inside a structure that is. In practice that means a
program of one file.

A class declared inside a procedure - the ABC `ThisWindow` is one - has methods that share the procedure's
data, so before a clean-up changes a local it also looks in those methods. A method asks this only when it
declares a class of its own or INCLUDEs a file. So in a file that holds one class's methods, another method's
local of the same name is another variable, and does not hold a clean-up back.

```
BUILTIN UnusedVars, PREFIX('! #Removed as not used: '), EXCLUDE(procname pn)
BUILTIN AutoCheck, NOTE('no AUTO: may be read before it is set')
BUILTIN Reindent, WIDTH(4), CASEOF('indent')
```

## C.1 Analysis - the deep reads, and what each is allowed to remove

**Your code is only ever commented out, never deleted** - that is the rule for the four that
judge whether something is used at all (`UnusedVars`, `UnusedRoutines`, `UnreachableCode`,
`UnusedAssignments`), and every line they touch keeps its text behind a marker you can grep
back. The rest of the table is the other kind: they remove code that **can be shown to do
nothing** - a test that cannot fail, a `clip()` with nothing to strip, a `left()` with nothing
to its left - and those do go. Each writes its reasoning into the report, which is the thing to
read before you accept one.

| Builtin | What it does | Parameters |
|---|---|---|
| `UnusedVars` | Comments out declarations nothing references. A procedure that INCLUDEs code after its `CODE` keeps all its declarations - the included code may be what uses them. So does a procedure that declares a class of its own with an `INCLUDE` in one of the class's methods. A procedure with a `SECTION` line in it keeps its declarations as well, and so does a module the ones below a `SECTION` line in its own data: another file may include those lines and use them. An object of a class other than StringTheory is kept too: its `CONSTRUCT` and `DESTRUCT` run whether or not its name is used again, and they may be why it is there. | `PREFIX('text')` - the comment marker written in front of the line. `EXCLUDE(a b c)` - names never to touch. |
| `UnusedRoutines` | Comments out `ROUTINE`s that no `DO` ever reaches, whole body included. One removal can lead to another: a routine only called from a removed routine goes on the next pass. A routine is kept, with a line in the report, when a `COMPILE` or `OMIT` block begins or ends part-way through it: a build that leaves the block out has some of its lines as part of other code. Kept the same way where the file cannot show every `DO`: a routine no `PROCEDURE` in the file owns (part of a file that is included elsewhere), a routine whose procedure `INCLUDE`s a file after its `CODE`, and a routine with a `SECTION` line inside it, or above it in its procedure - another file may include those lines. A routine with a `PRAGMA` line in it is kept too: the compiler acts on that line whether or not the routine is used. On a `.txa` it only annotates. | `PREFIX`, `EXCLUDE` as above. |
| `UnreachableCode` | Comments out statements that can never run - anything after an unconditional `RETURN`/`EXIT`/`BREAK`/`CYCLE`/`GOTO`, up to the next place other code can reach again, such as a label, the next `ELSE`, `OF` or `END` of the structure it is in, or a `ROUTINE`. A label inside a block in that dead code keeps the block's opening line and its `END` in use only when a `GOTO` in the same code names it - above the label or below it, since a `GOTO` further down can jump back up - or when the same code has an `INCLUDE` line, since the included file may hold such a `GOTO`. Such a label that no `GOTO` names cannot be reached, and is commented out with the rest. An `INCLUDE` line or a `SECTION` line is never commented out, and the lines after it are kept: the included file may hold a label or a `ROUTINE`, and the lines of a section run wherever another file includes them. A `PRAGMA` line is never commented out either: the compiler acts on it wherever it stands. | `PREFIX('text')` - the comment marker written in front of the line. |
| `UnusedAssignments` | Comments out dead stores: assignments to a local that is written but never read. A local read where the code does not name it is never one: shown by a window or report control's `USE()`, named in a file's `NAME()`, read through a reference (`r &= v`), handed to `BIND` or `ADDRESS()`, handed by address to a procedure or method that may keep a reference to it (a later call can then read it there), or used in code the procedure INCLUDEs. Nothing is commented out in a procedure with a `SECTION` line in it, since another file may include those lines. The value stored must be a plain read too - `Ticket = NextTicketNo` calls a procedure, and stays. A value that only `SIZE(x)`, or `LEN(x)` of a `STRING`, looks at is not read: both give the size `x` was declared with. Feeds `UnusedVars` - once the writes are gone the declaration is unused too. A name reached over a `\|` line continuation is a *comparison*, not a store (`IF a = 1 AND \|` / `x = 5`), and is never counted as a write. A line inside an `EXECUTE` is left alone: an `EXECUTE` runs one of the statements between it and its `END`, picked by the value it is given, so the statements are alternatives - none of them overwrites the one above it, and taking one away would change which line each value runs. | `PREFIX('text')` - the comment marker written in front of the line. |
| `AutoCheck` | Adds `,AUTO` to locals it can **prove** are written before every read, and removes it from ones that are read first. `,AUTO` means the variable is not set to zero when the procedure starts, so adding it wrongly is a real bug - the check refuses whenever it cannot be sure. It never adds `,AUTO` to a local that something can read without the code naming it - a control's `USE()`, which `DISPLAY` reads, a reference, `BIND`, or an INCLUDEd file. A starting value written in the declaration, such as `LONG(0)`, goes when `,AUTO` is added - the variable is set before it is read, so that value is never used - and a note on the line says what it was. `SIZE(x)` gives the size `x` was declared with and does not look at what `x` holds, so it counts as neither reading nor setting `x` - also on the right of `x`'s own assignment, as the end of `x`'s own `LOOP`, and beside `x` in a call. `LEN(x)` of a `STRING` is the length it was declared with, and counts the same way; `LEN()` of a `CSTRING` or a `PSTRING` is the length of what it holds, so it reads it, and so does `LEN(CLIP(x))`. A string declared with a literal, `STRING('abc')`, is left alone: the literal sets its length too. A line that starts with a `?` in column 1 runs only in a debug build, so a variable set there does not count as set for the lines after it. An `ELSE` or `ELSIF` on such a line is there only in a debug build too, so an `IF` that has one is not taken to set the variable in every branch. A branch that ends by returning from the procedure never reaches the code after its `IF`, so it counts as having assigned the local there. A local handed to a parameter that takes it by address, such as `*LONG`, is judged by what the called procedure or method does with it first. When its code is in the file, that code decides: if it may read the value before setting it, the call counts as a read; if it sets it first on every path, the call counts as setting the local - but only where the call is always made - on a line of its own, as `x = Fill(n)`, or at the start of an `IF` test, as `if Fill(n)`, `if ~Fill(n)` or `if not Fill(n)`, which is made before any branch of the `IF` (not after `AND` or `OR`, and not in an `ELSIF` test) - and the local is not passed to it twice; otherwise the call settles nothing. A procedure that calls itself and hands the variable on to itself in the same place is judged as a whole: if it sets the variable first however deep the calls go, the call sets it. In a `MEMBER` module the same name may also be declared in the program's `MAP` with other parameter types, and the call may then run that other procedure - so there the code in the file decides only when the program module is read, its `MAP` `INCLUDE`s no file, every file its data `INCLUDE`s was read and found, apart from `StringTheory.inc` and Clarion's own headers (any other such file may hold a `MAP` of its own), and the name is declared once in all, in the file's own `MAP` or in the program's - as it is when the program's `MAP` declares the module's procedures under `MODULE('ThisFile.clw')`; otherwise the call counts as a read. When the code is not in the file - a library, StringTheory, another source file - the call counts as a read, unless the procedure is one known only to fill that argument: see *`AutoCheck` and calls that fill an argument* below. | `SAFE` - removals only, never add (the zero-risk direction). `NOTE('text')` - the comment left on a removal. `WHY` - explain every declaration that did *not* get `,AUTO`, one line each. `FILLS(Name(2) Class.Method(1))` - your own procedures and methods that fill an argument without reading it first, with the argument positions. |
| `KnownRanges` | Removes a test, or a `choose()`, that cannot go the other way, by following where a local's value came from. After `p = st.findChar('=')` and `if ~p then break.`, `p` must be between 1 and `_DataEnd`, so `if p - 1 < st._DataEnd then ...` can never fail and the test goes. With the same knowledge it rewrites several string-building shapes into the one call that does the same work - the list is under *What `KnownRanges` rewrites* below. When it stops trusting what it knows is listed under *`KnownRanges`, in detail* below. | `PURE(a b c)` - extra call names to treat as side-effect free. |
| `DeadGuard` | Removes a test **this tool wrote** when an earlier one shows it cannot fire. The slice rewrite writes `choose(st._DataEnd < 1, '', st.valuePtr[1 : st._DataEnd])`, and the test matters in general - `valuePtr` cannot be read on an empty StringTheory - but not in a procedure that has already returned when the string is empty: `if st._DataEnd < 1 then return.` a few lines above settles it, so only the slice is left. The tool walks back up the code to check, and gives up at any call that could change the object; passing the object **bare** to anything at all counts as a change, and so does a reference pointed at it anywhere in the procedure, which could change it under another name. In group `deadchoose` (off, `FINAL`) | - |
| `DeadLeft` | Drops a `left()` that can be shown to have nothing to strip: the object was trimmed above it - by `Trim()`, or by a `setLeft()` whose flags can be **seen** to include `st:spaces` - and the read starts at a literal `1`, so there is no leading space to remove. A store into the object's text in between, also through a reference to it, keeps the `left()`. `left(st.sub(1, p - 1))` -> `st.sub(1, p - 1)`. `Trim('*')` strips something else and proves nothing; a read starting at `2` proves nothing about character 2. The read must be the whole argument: in `left(st.sub(1, p - 1) & rest)` the read can be empty, and then `left()` strips `rest`. Runs after `DeadGuard` in the same group, and takes the `left()` that `DeadGuard`'s work uncovers | - |
| `TrailingSpaces` | Where nothing below a point can see **or create** a trailing space, inserts one `clip()` and then removes the code that asked about them - `clipLength()` becomes `_DataEnd`, a redundant `clip()` around `getValue()` goes. A `clipLength()` handed on its own to a call that may take it by address - a `*LONG`, or a procedure declared both with a `LONG` and with a `*LONG` there, where a variable picks the `*LONG` one - stays as it is. It inserts no `clip()` on an object the procedure may make UTF-16 - by `toUnicode()`, by a `setValue()` from another object (unless that is a plain local the procedure never marks), or by handing it to a call that may - since StringTheory's `clip()` works differently on UTF-16 text; the procedure's ROUTINEs and the methods of a class it declares are read for this too, and `--ignoremarks` lifts it. It logs insertions separately from rewrites. It can also use a fact established in **another procedure in the same file** (see procedure summaries below), and names that procedure in the log line. A routine with data of its own is judged like a procedure: its StringTheory exists only for that call. A comment written above the statement that gets the `clip()` stays above both lines. `setValue(x, st:clip)` counts as clipping only when `x` is text: given a call that returns a StringTheory object, setValue copies the object as it is. `removeByte(32)` counts only as a statement of its own: the number it returns includes the trailing blanks a clip above it would take first. | - |
| `CheckDeleteInLoop` | Reports, and changes nothing: a `st.deleteLine(i)` inside a forward loop over the same lines skips the line after each deletion, because the lines above the cursor close up. The report names the line so you can walk the loop backwards or count the deletion. Nothing is reported when `BREAK`, `RETURN` or `EXIT` follows the deletion, or when the loop changes its own counter, as `i -= 1` does, or when the line is put back in its place straight after, `st.insertLine(i, ...)` in the same block. A loop with a label, `Outer loop i = 1 to st.records()`, is checked the same way. When the deletion is inside a second loop within the first, a plain `BREAK` after it leaves only that second loop, so it is still reported; `BREAK Outer` leaves both. Group `analysis`. | - |

**Where the checks deliberately stand back.** Each of these judges a file by what that file
can see, so they step back wherever that is not enough: a file with no `CODE` statement is
part of a file included elsewhere, and its uses are in the *including* programs, so
`UnusedVars` skips it entirely; data declared at the top of a module is private only in a
`MEMBER` module, so in a `PROGRAM` (where globals are visible to every module) it is left
alone, as is anything declared `EXPORT`, `EXTERNAL` or `DLL`; and `,AUTO` is never added to
module-level data, which is not on the stack. The report says how many declarations were
left alone and why.

#### `KnownRanges`, in detail

A fact is dropped as soon as anything could change its variable or string without naming it:

- a write through a reference to it;
- a call made after the local was handed by address to a procedure or method that may keep a reference to it;
- a method of a class the procedure declares;
- a write into one character of a string (`x[5] = 'z'`);
- a call on the object that holds a string (`self.Shrink()` ends what was known about `self.buf`), also one
  with no brackets (`st.Trim` ends what was known about the length of `st`);
- a call of one of Clarion's functions, such as `abs(p)`, when the program has a procedure of its own with that name, or
  may have one: when a file `INCLUDE`d in the `MAP` or in the data was not found, or was not read because of
  `--nothorough`. `StringTheory.inc` and Clarion's own headers do not count;
- any other call that may change things;
- a procedure called by its name alone, when the string is a member of `SELF` (`Refresh()` may empty
  `self.buf` too);
- another call of the procedure, when the string is `STATIC`;
- a call whose name is also a Clarion word, such as `st.join(',')` or `obj.Option(p)`;
- a routine called with `DO`, or a counted loop on the variable (`loop p = 1 to 9`), in one branch of an
  `IF`, `CASE` or `EXECUTE`: the other branches still know the fact, but below the `END` it is gone;
- an `ELSIF` whose condition may change the variable or the string: the branches below it no longer know the fact.

It also knows nothing, and leaves the code as it is, in these cases:

- A string reached through another object - `hold.buf` - is followed only when that object is `SELF` or
  the procedure's own local, and nothing on the way to the string is a reference.
- A `choose()` decided by a fact must be a real condition: `choose(p, 'first', 'second')` with a number
  picks by position, and stays.
- A `choose()` between a text and a number stays: Clarion gives a number then - `choose(p >= 0, '007', n)` is 7 -
  and the text written alone would be kept as text. It also stays when the tool cannot tell which of the two a
  value is.
- A position read in place is not handed to a procedure of your own that has the name of a Clarion string function -
  a `Left` that takes its string by address would write into the string.
- A counted loop's counter has no range when the body writes the counter, changes the string that bounds
  it, or calls a routine - the next pass runs the lines above that change with the changed values.
- Only a `LONG`-sized local holds a position or a length: a `SHORT` holding 40,000 is negative.
- A position found by `findByte`, `findChar` or `findChars` given a text of its own to search - the fourth
  argument, `st.findByte(61, 1,, s)` - is a place in that text, not in `st`: it is known only to be 0 or more.
- A statement written on the same line as its `ELSE` (`else x = choose(p >= 0, 1, 2)`) is left as it is.

#### What `KnownRanges` rewrites

Every rewrite here needs a position the tool has followed back to its source and found to be
inside the string. Where it cannot show that, the line is left as written.

- `sub(q, x - q + 1)` becomes `slice(q, x)` when both positions are known to be 1 or more.
- A **span copied around a gap** is removed - see *Removing a span* below.
- `st.setValue(st.sub(1, w) & X & st.slice(w + 1))` becomes `st.insert(w + 1, X)` when `w` is known
  to be inside the string and `X` is not a part of `st`'s own buffer - `st.valuePtr[a : b]` or
  `st.getValuePtr()` - which `insert` would move before it copies it.
- `st.setValue(st.sub(1, w) & X)` becomes `st.setLength(w)` followed by `st.append(X)` on the next
  line, and `st.setValue(X & st.slice(w + 1))` becomes `st.RemoveFromPosition(1, w)` followed by
  `st.prepend(X)`, when `w` is known to be inside the string and `X` does not read `st`.
- The gap-removal shape with something kept in the gap, `st.setValue(st.sub(1, p - 1) & X & st.slice(q))`,
  becomes `st.RemoveFromPosition(p, q - p)` followed by `st.insert(p, X)`, under the same condition as
  gap removal.
- None of these `setValue` rewrites is made when the object is given `Stream()` - each `setValue` then writes
  the old value to the file - nor when it is a member such as `self.buf` that a line anywhere in the file
  streams or gives an encoding or a base64 mark, by that name or through the object's own, `Wr.buf`, nor when the `setValue` has a second argument such as
  `st:clip`, which clips the whole value.
- One character is read in place - `st.valuePtr[q]` for `st.sub(q, 1)` or `st.slice(q, q)` - and so is
  a run of characters, `st.valuePtr[q : x]` for `st.slice(q, x)`, when the positions are known to be
  inside the string and the result is not passed whole to a call that could take it by reference.
  Clarion's own string functions take a copy, and StringTheory's methods of the same names only read
  what they are given, so `st2.Instring(st.sub(p, 1))` is read in place; a method of that name on any
  other object may write what it is given, so `Util.Instring(st.sub(p, 1))` is left as written.
- A length taken as `len(clip(x))` is remembered, so a later `instring(lit, clip(x), 1, 1)` reads
  `x[1 : v]` in place of the `clip()` once `v` is known to be 1 or more (an `if ~v then return.` above
  does that), and no call earlier on the line could change `x` or `v` first. A slice costs no copy, and a slice
  whose end could come before its start is never written.
- One character of a plain `STRING` is read in place inside a loop over it: in
  `loop i = 1 to len(clip(name))` - or `to len(name)`, `to size(name)`, or the same loop counting down to 1 -
  `sub(name, i, 1)` becomes `name[i]`. A `STRING` keeps its size, so `i` never passes its end. The loop must
  not change `i` itself or call a routine. A `CSTRING` or `PSTRING`, whose length changes with what it
  holds, is left as written, and so is a read passed whole to a call that could take it by reference.

How it works a position out:

- A condition may add a constant to the tracked value (`w + 1 < 0`), compare it with its object's
  `_DataEnd`, or test it against zero once it is known to be 1 or more. Comparisons joined by `AND`
  alone, or by `OR` alone, are decided together.
- Inside `loop i = 1 to st._DataEnd` the counter is known to be inside the string, so the in-place
  reads apply to it too.
- A routine with data of its own is checked for those locals.

What happens to the line:

- A test that can never fire is removed with its line, unless a comment would go with it.
- A `|` continuation inside a rewritten statement is joined back up when the result fits the width
  limit. A comment on it is carried to the end of the line and joined with the line's own comment, in
  the order they were written.

#### Removing a span

Rebuilding a string around a gap allocates memory four times and copies four times:

```clarion
st.SetValue(st.sub(1, p - 1) & st.slice(q))       ! keep 1..p-1, keep q..end
st.RemoveFromPosition(p, q - p)                  ! the same thing, one move
```

Either piece may be written `sub(...)`, `slice(...)` or `valuePtr[a : b]`, on a plain
object or a dotted one - all nine combinations are recognised.

The condition is `q >= p`, and it comes from the search itself: `FindByte(ch, pStart)` looks
from `pStart` onwards, so a non-zero result is at or after it. Without that fact the rewrite
would be a **different program** - when `q` is less than `p` the original repeats characters
while `RemoveFromPosition` does nothing - so a line of the right shape whose condition cannot
be established is refused, and the report says which test failed:

```
BUILTIN KnownRanges line NN: span-removal REFUSED on st.setValue(...) - nothing says Q >= P
```

The only length it accepts for the first part is `w - 1`.

#### Procedure summaries

`KnownRanges` and `TrailingSpaces` look at one procedure at a time, so a fact established
inside a helper procedure would be lost where it is called. To keep it, the tool makes one
pass over the file first and records, for each procedure, a single fact about what it
returns - "never negative", "at least 1 and within the string", or "the string it hands back
has no trailing spaces". A call to it can then use that fact.

The same pass records, for each procedure, which of its parameters the body only reads. It also records which
parameters taken by address the body keeps no reference to. A local handed to any other parameter declared with `*`
or `&` may be changed later by a call that does not name it, so the clean-ups stop relying on what they knew about
it. A call whose prototype is not in the file is judged by what the file shows. A copy or a line buffer
that the tool would otherwise leave alone because its source is "handed whole to a call, which could change it"
goes when that call is to a procedure of the same file that only reads the parameter - `DropValueCopy`, `DeadTrim`
and `DropLineBuffer` ask. A parameter counts as written by an assignment of any kind, a subscript write, a method
that is not a plain reader, or by being passed on to another call that is not a plain reader. For a method the
prototype must be visible - inside the file, or in an included file that was read - and not `VIRTUAL`. The pass
also records whether such a body reads a StringTheory parameter's encoding or base64 flag while it reads it,
and `DropLineBuffer` asks that too.

StringTheory's own `append`, given an object whole - `log.append(st)` - only copies it and keeps nothing, so it is no
obstacle either. `setValue` given an object - `out.setValue(st)` - copies its encoding and code page as well, so it is
no obstacle where the question is whether a call could keep hold of the object, but it still is for `DropLineBuffer`
and `DropValueCopy`, which put another object in its place. Both hold only when the object they are called on is a
plain StringTheory declared in the procedure - not a parameter or a reference, which could be a class of your own
built on StringTheory, not `STATIC` or `THREAD`, and not the object itself.

Such a fact is deliberately hard to earn, because a wrong one is a silent bug in the caller.
It is only recorded when every `RETURN` in the body agrees, and the body's last statement is a
`RETURN` with a value - a body whose only `RETURN` with a value sits inside an `IF` compiles
without complaint, and a caller then receives whatever happens to be left over; a name that
appears twice in the file (two forms of one method) counts as unknown, since a call cannot
tell which one it reached; a method counts only when called as `SELF.Method()`, its
prototype is visible and it is **not** `VIRTUAL` - a virtual call may end up in a derived
class this file never sees; and any `DO` of a routine, or any mention of the string that could hand out a
reference to it - the bare name, `valuePtr`, or `getValuePtr()` even before the spaces are removed - means the
procedure is not taken to return a value with no trailing spaces.
A call to `len()`, `size()`, `records()` or `instring()` is taken to be Clarion's built-in, unless the
file declares a procedure of that name - its body, or a prototype in a `MAP`. Then the call may be yours,
and nothing is taken from it. For `size()` the same holds when a file the program `INCLUDE`s was not read
(`--nothorough`) or cannot be found, since it may declare a `Size` of your own - `StringTheory.inc` and
Clarion's own headers do not count.

#### The one thing to know about `setLength`

StringTheory's `SetLength` **grows as well as shortens, filling the new space with
spaces** - so `st.setLength(n)` where `n` is more than the current length puts trailing
spaces *into* the string. `TrailingSpaces` therefore does not look past any `setLength`
except the one form where your own test shows it can only shrink:

```clarion
if p - 1 < st._DataEnd then st.setLength(p - 1).
```

That test is exactly the kind `KnownRanges` removes as one that cannot fail, which would
leave `TrailingSpaces` without the evidence it needs from the second pass onward. So
`TrailingSpaces` remembers each test it has accepted (for that file, procedure, object and
argument) and keeps trusting it on later passes, so the two do not interfere and the order
you list them in does not change the result.

`TrailingSpaces` and `CheckDeleteInLoop` live in the `analysis` group in `vitrules.txt`, `KnownRanges` in
`known-ranges` and `IfChainToCase` in `if-chain-to-case`. The last two are on in every style, and
`analysis` is on in `optimised` (a run with no `--style=`) and `extreme`. `--group=analysis` adds the
first two to `plain` or `readable`, and `--nogroup=analysis`, `--nogroup=known-ranges` or
`--nogroup=if-chain-to-case` leaves one out.

## C.2 Idiom cleanups

Two things hold throughout this table. A cleanup that changes a StringTheory object's lines or value,
or removes such a change, leaves the object alone when the code can reach it another way: a reference
taken on it or on its buffer (`r &= st`, `r &= st.valuePtr`), a procedure it is handed to that may
keep hold of it, or, where its value is what changes, a `Stream()` that writes it to a file. And no
change is made that would add, remove or join a statement that is one arm of an `EXECUTE`, since the
arms are picked by position. Each refusal names the line in the report.

`DeadValueWrite`, `DeadLinesWrite`, `DropValueCopy`, `TakeOverValue` and `ResplitToLines` also leave a line as it is
when a `|` carries it on to the next line.

| Builtin | What it does |
|---|---|
| `IncludeBrackets` | An `INCLUDE` written without brackets is written with them: `INCLUDE 'KeyCodes.CLW'` -> `INCLUDE('KeyCodes.CLW')`. Both forms compile; with brackets, `ONCE` or a section name can be added after the file name. Only the plain one-name form is changed; a line with a second argument after a comma is left as written. |
| `CombineAdjacentLiterals` | `'abc' & '123'` -> `'abc123'`. Not in the brackets of an `INCLUDE`, `OMIT`, `COMPILE` or `SECTION`: there the compiler reads only the first literal, so joining them would name a different file. A `MEMBER`, `MODULE` or `PRAGMA` line is left as it is too. Nor when joining would make a character code or a repeat count out of plain text: `'<6' & '5>'` is four characters, and `'<65>'` is the one character `A`. Nor when the joined literal would be longer than the 1023 characters the compiler takes in one literal, or would hold the end marker of the `COMPILE` or `OMIT` block it stands in. |
| `RemoveDoubledBrackets` | `((expr))` -> `(expr)`. Not `Take((A))`, one variable in brackets handed to a call: the inner brackets make `A` a value, and without them the call could take another prototype - one that takes `A` by address. Only where the call has one prototype that takes values, or is one of Clarion's own that takes values, does one pair go. |
| `CheckCaseStatements` | Single-character `CASE` values -> `val()` integers. The `CASE` must be on something that is certainly one character: a quoted character, a variable declared `STRING(1)` without `DIM` (the declaration the name means where the `CASE` stands: a local of that name declared in a file the procedure's data includes, or a structure of that name, leaves the `CASE` as it is), one character picked from a string (`s[i]`, a string parameter included, but not an element of an array parameter), one character picked from a string field reached through a dot (`q.name[i]`, `self.q.name[i]` - the field a string or a reference to one, with no `DIM` on it or on a structure it sits in), or one character of a StringTheory's buffer (`st.valuePtr[i]`). Any of these may be wrapped in `upper()` or `lower()`: `case upper(s[i])` converts too, unless your program has a procedure of its own with that name. Each converted arm keeps the characters as a comment: `of 40 orof 91 ! '(' orof '['`. Anywhere else in the file, `val('A')` becomes `65` with `! 65='A'` after it, and a bare digit becomes its character code: `val(5)` becomes `53`. A range of characters, `of 'A' to 'Z'`, becomes `of 65 to 90`. A digit without quotes is read as the character it is, as Clarion reads it in such a `CASE`: `of 0` becomes `of 48`. If your program sets its own order for comparing text, run with `--colseq=custom`: in such an order `of 'a'` can be true for `'A'` too, where `of 97` never is, so every `CASE` on one character is then left as it is. Nothing is changed in a program that has a procedure of its own called `Val`, because `val()` there calls that procedure. |
| `CheckCat` | StringTheory `cat` -> `Append`, including literal-length truncation |
| `CheckReplaces` | `replace`/`replaceByte` argument cleanup |
| `CheckRemoves` | `remove`/`removeByte` argument cleanup |
| `CheckSplits` | the true/false arguments `st.split()` takes by position become the named flags - `st:clip` (5th) and `st:left` (6th) - and a trailing default value is deleted rather than named. Also takes clip/left off again when the split is on a SPACE with no quote arguments, where they are redundant |
| `DeadTrim` | A `trim()`, `clip()` or bare `setLeft()` or `setRight()` of a value that has just been loaded with one line of a split on a single space - `kv.setValue(toks.getLine(i))` or `toks.setValueFromLine(i)`, then `kv.trim()` on the next line - is commented out with `! #Removed as unnecessary: ` in front, because a piece between two spaces cannot hold a space and a no-argument trim or clip strips spaces only. `PREFIX(text)` changes the marker. A split on anything else is left alone without a word. The other splits it reads, and the cases it refuses, are under *`DeadTrim`, in detail* below. |
| `CheckInLine` | the same for `st.inline()`: `st:noCase` (5th), `st:wholeLine` (6th), `st:anywhere`/`st:begins`/`st:ends` (7th - it is three-valued, not a boolean) and `st:clip`/`st:noClip` (8th) |
| `HoistNeutralTest` | `u = upper(x)` followed by `if u = '.' then return 1.` becomes `if x = '.' then return 1.` followed by `u = upper(x)`: a literal with no letters reads the same before `upper()` or `lower()` as after it. On the path that leaves, `u` is no longer set, so the move is made only when nothing can read it there: `u` is a local of the procedure (not a parameter, `STATIC` or `THREAD`) and the test leaves by `RETURN`; or `u` is the routine's own local and the test leaves by `EXIT` or `RETURN`; or nothing but the next line reads `u`. A literal spelled with codes counts by what it stands for: `'<65>'` is `'A'` and is left alone. `u` must be a `STRING` at least as wide as the value it folds, and that width must be known: a narrower one keeps only the first characters, so testing it is not testing the whole value - and a `STRING` parameter can be any length. A number compares numerically. Each of these is left alone. So is a test with an `ELSE` or a second statement on its line, one whose `RETURN` gives back a value that reads `u`, and a `u` declared `OVER` another variable; and a line carried on from the one above with a `\|` is part of that statement, never the store. Group `inline-singleuse`. |
| `AlwaysTrueTest` | An `IF` whose whole condition is `clip()` or `left()` of a number is always true - a number never turns into blank text - so it is marked as a possible bug: the `IF` line, its `ELSE` or `ELSIF` side and its `END` are commented out with `! #Possible bug - always true:`, and the code it always ran stays as it was, so your program does exactly what it did. A one-line `IF` keeps its statements on a line of their own. The same goes for `if clip(n) <> ''`, also always true. `if clip(n) = ''` is never true: the `IF` line, the code it guards, the `ELSE` line and the `END` are commented out with `! #Possible bug - never true:`, and the `ELSE` code, which always runs, stays. That one is left as it is, and said, when it has an `ELSIF`, which would have to become the `IF`, or a label in the code that never runs, which a `GOTO` may jump to, or code after its `ELSE` on the same line (`else b = 2`), which always runs. Either form is left as it is when the side it would comment out holds a label, or an `INCLUDE`, `SECTION` or `PRAGMA` line. Left as it is, and said in the report, inside an `EXECUTE` arm, where removing the `IF` would change which arm is which. Left as it is, and said, when a `COMPILE` or `OMIT` block holds the `IF` line or its `END` and not both. Left as it is too in a program that has a procedure of its own named `Clip` or `Left`: that procedure is the one the line calls. Each `IF` it marks counts as one possible bug for `--fail-on=bug`, `--sarif` and `--baseline=`. |
| `PoolLocals` | Changes the StringTheory locals of a procedure you mark so that they come from a pool. The mark is the comment `! #pool` on the `PROCEDURE` line, in capitals or not. Each `x StringTheory` the procedure declares becomes `x &StringTheory`; a line `x &= stPool.Get()` for each goes straight after `CODE`; and `stPool.Put(x)` for each goes in front of every `RETURN`, and after the last line of the code when that line is not a `RETURN`. On a one-line `if c then return 0.` they go in front of the `RETURN` on that line. Every other line of the procedure stays as written. A second run changes nothing. **It leaves the whole procedure alone, and the report says why, when the change might alter what the code does** - the cases are listed under *A StringTheory pool for a busy procedure* below. Group `st-pool`, off unless asked for. |
| `HoistCommonBranchCode` | Statements common to the **end** of both `IF` branches move out after the `END`, and statements common to the **start** move out before the `IF` - one per pass, so several in a row are moved one at a time. Comments on the two lines must **match** (compared as words, so the column may differ); a comment on one side only refuses. A test that reads a reference, or a field declared as one, a target a reference is taken to, or a target that is not a local of the procedure while the test reads a parameter, refuses: the moved line could change what the test reads under another name. An `OMIT` block sitting directly in front of either copy refuses the hoist too - it would go with the copy; a block in front of the `END` or the `IF` stays where it is. An `INCLUDE` line common to both ends moves only when its file is found beside your source and what it brings in is whole statements - every block it opens it also closes; with `,ONCE` on the line or on an `INCLUDE` inside the file, or the word `COMPILE` or `OMIT` in the file, it stays - a name that only holds those letters, such as `OmitCount`, does not keep it there. An `ELSE` the move leaves with nothing in it goes too, unless a comment sits on, above or under it |
| `MergeGuardChain` | Consecutive single-line `IF`s that set the **same thing** become one test. When every condition asks whether the same receiver holds **one character**, they collapse into a single `st.containsA('\/.')`; otherwise they become one `OR`-joined test with a condition to a line, so each keeps the comment written beside it. Merging is refused unless the assignment is identical in all of them and every condition is safe to stop at early - N separate `IF`s test all N conditions, and one merged test stops at the first true one, so a condition that does anything besides answer would make a different program. Whether a call is safe that way comes from the same list `IfChainToCase` uses, which `PURE(...)` extends |
| `IfChainToCase` | An `IF`/`ELSIF` chain of equality tests on **one repeated expression** becomes a `CASE`, so the expression is evaluated once instead of once per arm: `if lower(w.getValue()) = 'fold' or ... = 'trimr'` -> `case lower(w.getValue())` / `of 'fold' orof 'trimr'`. Bodies, a trailing `ELSE` and the terminator are untouched - only the heads are rewritten. More shapes it takes - a range, a negated test, a one-line `IF` - and the cases it refuses are under *`IfChainToCase`, in detail* below. **On by default** - it makes the code clearer as well as faster, which is what a plain run is for. Parameter: `PURE(a b c)` - extra call names to treat as having no side effects. |
| `MergeAdjacentCase` | Two tests of one expression, one after the other, become one `CASE`: after a `CASE` with no `ELSE`, a second `CASE` on the same expression, or an `IF` on it, joins it as more arms. `case E` / `of '~' orof 'NOT'` / `return true` / `end` / `if E = '(' and k > 0` / ... / `end` becomes `case E` / `of '~' orof 'NOT'` / `return true` / `of '('` / `if k > 0` / ... / `end` / `end`. The shapes it joins, and the cases it leaves alone, are under *`MergeAdjacentCase`, in detail* below. **On by default**; `--nogroup=merge-adjacent-case` leaves it out. |
| `MergeSameTest` | A second `IF` with the same test as the `IF` before it joins it. |
| `QueueScanGet` | A `LOOP` that reads a `QUEUE` from the top to find one row becomes a keyed `GET(Q, Q.field)`; `i`, the record and `ERRORCODE()` end as the loop leaves them. Off by default (`--group=queue-scan-get`): use it only where each value of the field is held by one row, or the queue is sorted by that field. |
| `CountOnce` | Inside a `LOOP` over a `QUEUE`, a loop over the whole queue that only counts the rows holding one value becomes one keyed `GET` of a count made once, before the outer loop. |
| `EmptyFromEnd` | A `LOOP` that empties a `QUEUE` from the front takes its rows from the end, where the order cannot show and nothing reads the record it leaves. |
| `GuardRoutineDo` | `do R` becomes `if C then do R.` where R has `DATA` and begins with `if ~C then exit.` or is one `loop while C`. Off by default (`--group=guard-routine-do`). |
| `HoistPureCall` | `upper(V)` or `lower(V)` of a `STRING` local a `LOOP` does not change is worked out once, into a new local, before the loop. Off by default (`--group=hoist-pure-call`). |
| `WordListGuard` | `instring(' ' & X & ' ', L, 1, 1)` on a fixed list of words gets `(len(clip(X)) <= n or instring(' ', X, 1, 1)) and` in front. Off by default (`--group=word-list-guard`). |
| `SwapForCopy` | A queue filled row by row from another that is then emptied: the two references change places. Off by default (`--group=swap-for-copy`). |
| `EmptyFromFrontHint` | The same loop where the order would show gets a `#Hint:` instead. |
| `AddSortHint` | An `ADD` inside a `LOOP` followed by a `SORT` of the same `QUEUE` gets a `#Hint:`. |
| `DisplayInLoop` | A `display()` that names no control, inside a `LOOP`, gets a `#Hint:`. |
| `ConcatInLoop` | `x = clip(x) & ...` inside a `LOOP`, `x` a `STRING` of 256 characters or more, gets a `#Hint:`. |
| `FileReadWhole` | A `LOOP` that reads a whole file to keep the records of one value gets a `#Hint:` naming the `KEY` that begins with that field. |
| `RoutineDataHint` | A StringTheory or `QUEUE` in the `DATA` of a routine done inside a `LOOP` gets a `#Hint:`. |
| `OpenCloseInLoop` | An `OPEN` and a `CLOSE` of the same file inside one `LOOP` get a `#Hint:` above the `OPEN`. |
| `PropInLoopTest` | A property read in the test of `loop while` or `loop until` gets a `#Hint:` above the `LOOP`. |
| `InlineSingleUse` | A local that exists only to carry a value to the very next line is removed, and its expression moves to where it is read: `wU = upper(x)` / `case wU` becomes `case upper(x)`. The StringTheory spelling folds the same way: `head.setValue(upper(x))` then `case head.getValue()` becomes `case upper(x)`, and `head` goes. **It MOVES code rather than respelling it**, so it converts only when it can show four things, listed under *`InlineSingleUse`, in detail* below. Anything it cannot show, it leaves alone. On by default; `--nogroup=inline-singleuse` leaves it out. A variable passed whole to a call is moved only into a parameter the prototype takes by value, or into a known function: with `*STRING`, the call would change the original. In a `MEMBER` module, a second prototype of the procedure in the program's `MAP` counts too: the call binds whichever prototype its arguments fit, so the variable stays when that one takes it by address. A procedure of the Clarion runtime, such as `message()` or `putini()`, counts when every one of its prototypes with that many arguments takes that argument by value, your program has no procedure of that name, and the file is a `PROGRAM` file - in a `MEMBER` module, or a file another one includes, the program's own `MAP`, which the tool does not read, may declare a procedure of that name that takes the argument by address. The code an `IF` marked as a possible bug always runs is left as written, and so is a value read right beside it, so the `IF` can be put back as it was. A slice of it passed to a call is judged the same way. A store whose value is read in an `EXECUTE` arm stays, and a field is never moved into a `GET`, `ADD`, `PUT` or `SORT`, where it could be read as a key rather than a value. A value of more than one name is not moved in front of a property - `fld{PROP:Text}` after `fld = first + ix` stays, since the brace would take only `ix`. |
| `LoopBlankRecords` | A loop that walks backwards from the end of a split's lines to skip the blank ones - `loop while n > 0` / `line.setValue(st.getLine(n), st:clip)` / `if line._DataEnd then break.` / `n -= 1` - becomes a single `st.clip('<32,10>')` before the split, so the blank lines are never made, and the split clips. The read line may also load the object itself - `st.setValueFromLine(n)` with `st.clip()` on the next line, or without it when the split already clips. It refuses, and says which condition failed, in the cases listed under *`LoopBlankRecords`, in detail* below. A split on a debug line - a `?` alone in column 1 - is left as it is, since only a debug build runs it. Group `loop-blank-records`. |
| `ClipAtSplit` | When every read of a split's lines clips - `line.setValue(st.getLine(n), st:clip)`, or `st.setValueFromLine(n)` with `st.clip()` on the next line, throughout - the clip moves onto the split, `st.split('<10>',,,,st:clip)`, and the reads give theirs up: the `st:clip` goes from the first form, the clip line from the second. Only the read's own `st:clip` goes: one inside the line number, as in `st.getLine(Pick(n, st:clip))`, belongs to that call and stays. A line that only reads the object's value, such as `st._DataEnd` or `st.length()` after a load, is no reason to refuse. Each read must be exactly that line and nothing else: a read of more than the line, or another object's read beside it, refuses. A split inside a routine refuses: the code that runs after the `do` may read the lines. The object must be the procedure's own: a parameter, a global, a member of a class or a reference is left as it is, since the clipped lines stay in the object, where other code may read them later. So is an object that a method of a class the procedure declares uses: such a method shares the procedure's data. The split counts as clipping already only when `st:clip` is its own fifth argument - in `split(',', '"', '"', st:clip)` it removes quotes. A split that shares its line with other statements is treated as under `LoopBlankRecords`. A split on a debug line - a `?` alone in column 1 - is left as it is, since only a debug build runs it. The object loading its own lines, `st.setValueFromLine(n)` then `st.clip()`, is left alone when the object can set its encoding or base64 flag and a line reads them: with the clip on the split a line of spaces is stored empty, and loading it keeps them, where loading the spaces cleared them. Group `loop-blank-records`. |
| `ChooseClip` | The clips at the end of every arm of a `choose()` come off when the result is stored into a plain `STRING`, which pads with blanks anyway: `s = choose(c, clip(a), clip(b))` becomes `s = choose(c, a, b)`. Never on the condition, never on a clip with text after it, never into a `CSTRING`. Always on. |
| `FirstAddIsSet` | A local declared without `AUTO` starts at zero, so a `+=` that is its first write is an `=`, and the local can be `,auto`: `n += st.count(x)` becomes `n = st.count(x)` with `n long,auto`. Only when nothing mentions the local before that line, and the line is in no loop, no routine and after no label, and the local is not a field of a `QUEUE` or `GROUP` (a `GET` or an assignment of the structure sets it), and the local is declared once, with its type and nothing after it - no `STATIC`, `THREAD`, `OVER` or other attribute, on that row or on a row it carries on to with a continuation bar - and neither the declaration nor the line sits in a `COMPILE` or `OMIT` block the other is not in, and the line does not read the local itself (`n += n + 1` reads the zero, which `AUTO` would take away); each refusal says which. The long form is changed the same way: `n = n + st.count(x)`, as its first write, becomes `n = st.count(x)`. But `n = n + a + b` keeps its form when `n` is a `REAL`, an `SREAL` or any type other than `BYTE`, `SHORT`, `USHORT` or `LONG`, and a `+` or `-` follows: written that way the sum is worked out in `n`'s type from the start, while `a + b` on its own is a sum of `LONG`s, which can overflow. Always on. |
| `DropLineBuffer` | A scratch object that only ever holds one line of another object - `line.setValue(src.getLine(x))` - is dropped: `src.setValueFromLine(x)` loads the line into the object itself, and every other use of the scratch reads the object. The scratch may read and change its value, but not read past its end. A load that clips keeps its clip. It refuses, and names the call and its line, in the cases listed under *`DropLineBuffer`, in detail* below. Group `loop-blank-records`. |
| `RepairNotes` | A note VitTransform wrote onto the end of a comment with no `!` of its own gets one: ` replace all <`, ` replace all '`, ` remove all <` and ` remove all '` inside a comment, with anything but a `!` in front of them, get `  ! ` put in front. Comment text only; a second run finds nothing. Group `repair-notes`, off unless asked for. |
| `ByteNotes` | A character written as a number is named in a comment. `p = st.findByte(46)` becomes `p = st.findByte(46) ! <dot>`, and `if st.containsByte(33, p)` gets `! '!'`. It takes a `findByte` or `containsByte` call on an object whose first argument is a number from 0 to 255 and nothing else - not a variable, a `val()` call or a sum. The comment is the one VitTransform writes when it turns `findChar('.')` into `findByte(46)`: the name of the character where it has one (`<dot>`, `<comma>`, `<colon>`, `<semi-colon>`, `<space>`, `<tab>`, `<line feed>`, `<carriage return>`, `<single quote>`, `<double quote>`, `<null>`), the character in quotes where it prints, and its number in quotes (`'<250>'`) where it does not. A line whose comment already has that text is left alone, and so is a line with that text in a comment line straight above it; a line with a comment about something else gets a second comment after it. Two calls on a line get two comments. A line inside a `COMPILE` block, or an `OMIT` block with a condition, gets no comment. No code changes. |
| The possible-bug checks | 74 built-ins that add a comment above a line that looks like a mistake and change no code. They are described one by one in [C.4](#c4-possible-bug-checks). |
| `ClippedCompare` | A comparison of two StringTheory values that are both clipped lines of a split - `a.getValue() <> b.getValue()`, in either that spelling or the direct-read one - becomes a length test first and a byte compare only when the lengths agree: `a._DataEnd <> b._DataEnd or (a._DataEnd and a.valuePtr[1 : a._DataEnd] <> b.valuePtr[1 : b._DataEnd])`, and the same for `=`. When it can be sure both values are clipped, and the cases it refuses, are under *`ClippedCompare`, in detail* below. Group `loop-blank-records`. |
| `DirectReadEquals` | A comparison of two StringTheory values with either side read straight from the buffer - `choose(a._DataEnd < 1, '', a.valuePtr[1 : a._DataEnd])` - against another such read or a `getValue()` becomes `a.equals(b, st:clip)`, as the `getValue()` spelling does, and `<>` or `~=` becomes `~a.equals(b, st:clip)`. The answer is the same from StringTheory 3.90 on. It is left alone when either object is not a StringTheory, when the comparison is written across lines, when an operator in front of it or after it makes it part of a bigger expression, and, for `<>`, when another comparison follows it. Each refusal names the line. Group `st-equals`. |
| `DeadValueWrite` | A value written to a StringTheory that nothing reads before it is written again - `st.setValue('')`, `st.setValue(x)` or `st.setValue(other.getValue())`, or `st.free()`, straight before another `st.setValue(...)`, `st.free()` or `st.join(...)` - is a line that does nothing, and it goes. A comment on the dead line stays, on a line of its own. When it can be sure nothing reads the value, and the cases it refuses, are under *`DeadValueWrite`, in detail* below. Group `dead-value-write`, in `optimised` (the default) and `extreme`. |
| `DeadLinesWrite` | A `st.split(...)` whose lines nothing reads before the next `st.split(...)` or `st.freeLines()` did work nothing used, so the split line is dropped. The same limits as `DeadValueWrite`'s hold for the object and for what lies between. The next line to mention the object must be that second split or `freeLines`; a read of the lines first - `records()`, `getLine()`, `join()`, `sort()`, anything that touches the queue - means the split was used and it is left alone. A comment on the dead split's line stays, on a line of its own. A line inside an `EXECUTE` is left alone for the same reason as its sibling's: only one of the two splits ever runs. A split also sets the object's `EndOfLastLine`, so the first split stays when a later line of the procedure reads it - and it always stays for a parameter, a reference, an object your code can reach under another name, or a `STATIC` or `THREAD` object, whose `EndOfLastLine` the calling code, code in another source file, or the next call may read. With `--ignoremarks` neither is asked. The sibling of `DeadValueWrite` for the lines queue. |
| `ByteLoopToCall` | A loop over every byte of the value - `loop i = 1 to st._DataEnd` (or `st.length()`) holding one `if st.valuePtr[i] = 'x' then ...` - becomes the StringTheory call that reads the same bytes: `n += 1` is `n += st.count('x')`; `found = 1 ; break` is `if st.containsChar('x') then found = 1.`; and `pos = i ; break`, with `pos = 0` on the line before, is `pos = st.findChar('x')`. Written as `val(st.valuePtr[i]) = 9` the calls are `count(chr(9))`, `containsByte(9)` and `findByte(9)`. The IF may be one line or a block, with or without `THEN`. It refuses, and says why, when the literal is more than one character, when the loop holds anything else, when the index is used after the loop, when the position form lacks `pos = 0` as a statement of its own on the line before - the second line of a condition carried on with `\|` is a test, not a store - or when the IF, or a line of its block, is carried on to the next line with `\|`. The loop's comments stay above the call, on lines of their own. Group `byte-loop-to-call`, on by default. A byte value past 255 is left alone: `val(st.valuePtr[i]) = 300` is never true, and a search for it could be. The loop index must not be read anywhere else, a labelled line included, nor be a `BYTE`, `SHORT` or `USHORT`: past its range it starts again from 0, so the loop never ends where the call would answer. In a program that has a procedure of its own called `Val`, the `val()` spelling is left alone and the run says why: `val()` there calls that procedure. |
| `LineSearchToInLine` | A loop over every line that tests one line for equality with a value and stops at the first match - `loop i = 1 to st.records()` holding `if st.getLine(i) = x then found = 1 ; break.` - becomes `if st.inLine(x,,,,,st:wholeLine) then found = 1.`, and with `pos = 0` on the line before, `pos = i` becomes `pos = st.inLine(x,,,,,st:wholeLine)`. StringTheory's `inLine` with the whole-line argument compares clipped lines exactly as Clarion's `=` does, so the answer is the same. More shapes it takes, and the cases it refuses, are under *`LineSearchToInLine`, in detail* below. Group `line-search-to-inline`, on by default. |
| `ChangeBeforeSplit` | A loop that loads each line of a split into the value, changes it and stores it back - `st.setValueFromLine(i)`, `st.upper()`, `st.setLineFromValue(i)` over `loop i = 1 to st.records()`, or the compact `st.setLine(i, upper(st.getLine(i)))` - becomes the same change made once to the whole value, just before the split; the loop goes and `UnusedVars` sweeps the index. Only `upper()`, `lower()` and a two-argument `replace` of literals qualify. Comments on the loop's own lines stay where the loop was, on lines of their own. Which changes and separators it takes, and the cases it refuses, are under *`ChangeBeforeSplit`, in detail* below. Group `change-before-split`, on by default. |
| `DropValueCopy` | A StringTheory that only ever holds a copy of another one's value - `tmp.setValue(st.getValue())`, `tmp.setValue(st.getValuePtr())` or `tmp.setValue(st)` - and only reads it afterwards is dropped: the copy line goes and every later read of `tmp` reads `st`. `UnusedVars` then sweeps the declaration. The source may be a `STRING`, `CSTRING` or `PSTRING` variable or parameter as well as an object: the scratch's length then reads as `len(src)` and its slices as `src[a : b]`. It refuses, and says why, in the cases listed under *`DropValueCopy`, in detail* below. Group `drop-value-copy`, on by default. |
| `TakeOverValue` | A StringTheory loaded with a copy of another one's value - `tmp.setValue(st.getValue())`, `tmp.setValue(st.getValuePtr())` or `tmp.setValue(st)` - where `st` is never mentioned again takes it over: the copy line goes and every later mention of `tmp` names `st`, whatever `tmp` does with the value. The mirror of `DropValueCopy`. It refuses, and says why, when `st` is used again after the copy, is a parameter, a reference or `STATIC` or `THREAD` (its value lasts to the next call), or is not this procedure's local; when `tmp` is a parameter, a reference or is mentioned before the copy; when `tmp`'s buffer is read in a way that may reach past the end of its value - `tmp.valuePtr` with no subscript (the whole buffer) or through a subscript, or `tmp.getValuePtr(a, b)` given an end - and `st` was not set just once before the copy, by one `setValue` outside any loop, IF or routine (only then is `st`'s buffer exactly its value, as `tmp`'s is; past the value a buffer holds what older values left there). A subscript or an end of `tmp._DataEnd` or `tmp.length()` stays inside the value and does not refuse. A store that may lengthen the value - `tmp._DataEnd = n` or `tmp._DataEnd += n` - takes in those bytes too, and refuses the same way; when the copy is `st.getValue()` or `st.getValuePtr()` - which leaves `st`'s encoding, base64 and gzip settings behind - and `st` may have had them set before the copy (by a method such as `toUnicode`, `base64Encode` or `gzip`, by a `setValue` from another object, or by being handed whole to a call), and `tmp` is then used by a method that reads them (`toAnsi`, `toUnicode`, `equals`, `clip`, `base64Decode`, `gunzip` and the like) or is handed whole to a call; when `tmp`'s `lastError` or `winErrorCode` is read (whichever form the copy takes), or `tmp` is handed whole to a call that could read them - a procedure of yours that does more with it than read its value, or one the tool cannot see into (a fresh `tmp` has them blank, and `st` may not); when the copy could run more than once (in a routine, inside a LOOP or ACCEPT, or below a label); when a later mention could run without the copy (the copy inside an IF the mention is outside of, or in another branch, routine or EXECUTE arm). A copy made with `tmp.setValue(st)` is kept when `tmp` encodes, or reads `EndOfLastLine`, and `st` has `base64NoWrap`, `base64UrlSafe` or a split of its own; when `tmp` reads `bytes` or `eof` and `st` was loaded with `loadFile`; when `tmp` uses `toAnsi` or `normalize` and `st` has its `Normalize` setting changed; when `st` is streamed, or has its `UseBuffer`, `CleanBuffer` or `logErrors` setting changed - set by its own line, by a call it is handed to whole that may set them (a procedure of yours that only reads the object does not count), or in a routine `DO`ne before the copy: a copy of the object does not carry them. A comment on the copy line stays where the line was, on a line of its own. `UnusedVars` then sweeps `tmp`. |
| `CutToSplit` | Cutting a value at its first separator into a head and a tail - `p = x.findByte(32)` (or `findChar('c')`), the test `if ~p then return.` (or `exit`, `cycle`, `break`) on the very next line, then `x.valuePtr[1 : p - 1]` and `x.valuePtr[p + 1 : x._DataEnd]` (or `x.slice(p + 1)` for the tail) - is a split: `x.split(' ')`, `if x.records() < 2` (or `>= 2` for a positive test), `x.getLine(1)` and `x.getLines(2, 0, ' ')`. The same bytes: the split cuts at every separator, line 1 is the text before the first, and the lines after it joined by the separator, empty pieces kept, are the text after it. Where the reads may sit, and the cases it refuses, are under *`CutToSplit`, in detail* below. Group `cut-to-split`. |
| `SplitInPlace` | A scratch copied from a local only to be split - `tmp.setValue(st)` (or `st.getValue()`, `st.getValuePtr()`) straight before `tmp.split(sep)` - is that local, split in place: the copy line goes and every later mention of `tmp` names `st`. Where `st`'s value is read after the lines were loaded into it, or after `tmp.free()` emptied it (or `free(false)` or `free(0)`, which keep the lines too), `st.join(sep)` goes in front of that read, after the structure holding `tmp`'s last use, and gives the value back byte for byte - a plain split leaves the value alone, and a join with the same separator rebuilds it from unchanged lines. It refuses, and says why, when `tmp` writes its lines or loads a file - `_SetValuePointer`, and `_StealValue` unless it takes another StringTheory object's value, count too: they free the lines or leave the value in memory another name points at - reads or sets its `lastError` or `winErrorCode` (a fresh `tmp` has them blank, and `st` may not), is handed whole to a call, is assigned by reference, is a parameter or a reference, or is mentioned before the copy; when `tmp`'s buffer is read in a way that may reach past the end of its value - `tmp.valuePtr` with no subscript or through a subscript, or `tmp.getValuePtr(a, b)` given an end - and `st` was not set just once before the copy, by one `setValue` outside any loop, IF or routine (past the value `st`'s buffer may hold an older value's end; a subscript or an end of `tmp._DataEnd` or `tmp.length()` stays inside the value); when `tmp` changes its value and `st`'s buffer is read in such a way after the copy (after the change it is the buffer `tmp` wrote); when `st`'s `lastError` or `winErrorCode` is read after the copy (a failure of `tmp`'s would show there); when `st`'s base64 flag or encoding is read after `tmp`'s last use and `tmp` can set them (`toAnsi`, `loadFile`, `_StealValue` of another object and the like), or changes its value while a line may set `st`'s (after the change a new value would clear them); when `tmp` is `STATIC` or `THREAD` and something between the copy and its last use, or later in a loop around that use, may come back into the procedure - a call of a procedure or method of your own, or a `DO`; when `tmp` is `STATIC` or `THREAD` and a statement inside which your own code may run with no call of it written stands there - a file statement on a `FILE` or `VIEW` (`bytes()` and `clear()` of one too), a property of one read or set (`Fil{PROP:Name}`), `null()` or `setnull()` of one of its fields, `assert()`, `yield()`, `display()` or `message()`; when `st` is a parameter or a reference, has lines of its own in use anywhere, or is mentioned between the copy and `tmp`'s last use; when `tmp` encodes or decodes base64, or reads its `EndOfLastLine`, `bytes` or `eof`, and `st` has `base64NoWrap`, `base64UrlSafe` or one of those set before the copy - on a line of its own, by a call it is handed to whole that may set it, or in a routine `DO`ne there: a copy of the object does not carry them; when `st`'s `EndOfLastLine` is read after `tmp`'s last use (the split sets it, and the join does not give it back), or `st`'s `base64NoWrap`, `base64UrlSafe`, `bytes` or `eof` is read there and `tmp` sets one of them (`base64Encode()` sets `base64UrlSafe`) - after the change they are `st`'s; when the split is not plain (a quote, clip or left argument); when the copy could run twice or a use could run without it. A comment on the copy line stays, on a line of its own. `TakeOverValue` runs first and takes the case where `st` is never mentioned again. Group `split-in-place`. |
| `ResplitToLines` | A joined range of one object's lines - `rest.setValue(full.getLines(2, 0, sep))`, from any line to the end - split again on the same separator, `rest.split(sep)`, is those lines: the copy line becomes `full.deleteLine(1)`, once for every line before the range (nothing, for a range from line 1), the split line goes, and every later mention of `rest` names `full`. Exact, from the library: a split and a join with one separator undo each other, empty pieces included. It refuses, and says why, in the cases listed under *`ResplitToLines`, in detail* below. Group `resplit-to-lines`. |
| `TrimAtSplit` | When every line read from a split is trimmed the moment it is loaded - `la.setValue(a.getLine(i))` then `la.trim()` on the next line, for every reader - the split trims them instead: `a.split('<10>',,,,st:clip,st:left)`. Readers that all `clip()` ask for `st:clip` alone; readers that disagree leave the split as it is. `DeadTrim` then comments the trims out, since a line the split already stripped has nothing left to strip. The object must be the procedure's own: a parameter, a global, a member of a class or a reference is left as it is, since the trimmed lines stay in the object, where other code may read them later. So is an object that a method of a class the procedure declares uses: such a method shares the procedure's data. Group `trim-at-split`. The object as its own line buffer, `a.setValueFromLine(i)` then `a.trim()`, counts as such a load. It is left alone when the object can set its encoding or base64 flag and a line reads them: a line of spaces the split trims is stored empty, and loading it keeps them, where loading the spaces cleared them. A read of the object's own value in between - its length, a slice, a search - does not stand in the way, since the flags change only its lines. Each load must be exactly `la.setValue(a.getLine(i))`, alone on its line: `fld.setValue(sub(a.getLine(i), 6, 10))` reads fixed columns, which a trimmed line no longer has where they were. A split inside a routine refuses: the code that runs after the `do` may read the lines. A split that shares its line with other statements is treated as under `LoopBlankRecords`. A split on a debug line - a `?` alone in column 1 - is left as it is, since only a debug build runs it. |
| `MergeDisjointLocals` | Two StringTheory locals that can never be in use at once become one. An `IF` at the procedure's own level whose last statement is `RETURN` cuts the procedure in two; a local mentioned only inside it and another mentioned only after it never meet, and a StringTheory starts empty either way. The one declared first keeps its name, the other's mentions take it, and its declaration is commented out `! #Merged into rep: res  StringTheory`. A mention before the `IF` or in its condition (which runs whichever way the test goes), in a routine, on both sides or beside `&=`, an `IF` with an `ELSE`, and a `STATIC` or `THREAD` local (which keeps its value from one call to the next), leave both as they are. Group `merge-disjoint-locals`. |
| `InstringToST` | The free function `instring(needle, hay, 1[, start])` on a StringTheory the procedure already has: `st.findChars(needle,,, hay)`, or `st.findChars(needle, start,, hay)` when a start is given. Refuses, and says so in the report, when no StringTheory instance is visible, when the step is not the literal 1, or when the haystack is not one STRING (it is passed by reference). A STRING or `&STRING` variable counts, and so does a field reached through a dotted name, such as `Q.tok` or `self.tk.tokens.strBefore`, when the tool can see its declaration; a slice, an expression, a literal or a CSTRING does not. A start of 1 is left out, as it is the default. Group `st-instring`, off in every style. |
| `InstringLitToST` | The same for a call whose text to search is one string literal, which StringTheory 3.84 and later take by value: `if instring(c, '<<>~=', 1, 1)` becomes `if st.findChars(c,,, '<<>~=')`. Every other call is `InstringToST`'s. The answer is the same, but `instring()` is the faster of the two on a text this short, so the group is off in every style. With `--stversion=` older than 3.84 it refuses and says why. Group `st-instring-literal`. |
| `InstringOneCharToST` | `InstringToST` for a one-character search only: the needle is a one-character literal, a `STRING(1)`, or one character `s[i]` of a string declared without `DIM`, and the text to search is a STRING variable. The rules then take the `findChars` it writes on to `findChar` and, in `optimised`, `findByte`. An omittable StringTheory parameter (`<StringTheory p>` or `<*StringTheory p>`) is never the object it borrows: the caller may leave it out. A call it does not take is not reported - it runs by default. Group `st-instring-onechar`, in `optimised` and `extreme`. |
| `InstringSliceToST` | `instring()` over a StringTheory's own buffer read as a slice becomes that object's own search: `instring('.', st.valuePtr[1 : st._DataEnd], 1, 1)` becomes `st.findChars('.')`, and `[1 : n]` becomes `st.findChars('.',, n)`, the slice's end the search's end. For one character the rules then take it on to `findChar` and, in `optimised`, `findByte` - `st.findByte(46)`. From any other first byte `instring()` counts the position from the slice and `findChars()` from the value, so there it converts only where the call is the whole condition, or is compared with 0, and says why it was left otherwise. If the slice runs past the end of the value - `n` larger than `st._DataEnd` - the old code also searched the leftover bytes beyond the value; the new code searches only the value. Always on. |
| `BracketAndOr` | Where one level of a condition - after `IF`, `ELSIF`, `WHILE` or `UNTIL`, or inside one pair of brackets - mixes `AND` with `OR` or `XOR`, each run joined by `AND` is bracketed. `NOT` and `~` stay inside the run they start, as they bind tighter than `AND`. Runs once at the end, after `MergeGuardChain`, so it also brackets the conditions that one writes. Group `and-or-brackets`, off. |

#### `DeadTrim`, in detail

A split that carries `st:clip` and `st:left` makes the trims of its lines unnecessary the same way;
`st:clip` alone makes a `clip()` or a bare `setRight()` unnecessary, and `st:left` alone a bare
`setLeft()`.

It refuses, and each refusal says which condition failed, unless:

- that split is the only split of the object;
- it runs before the load on every path to it;
- it keeps its quotes - a split that removes them can leave a space at either end of a line;
- nothing else writes its lines;
- the object is not handed whole to a call. A call the object is handed to after the split is no
  obstacle when the callee only reads its parameter (see *Procedure summaries* above), nor is a copy made with
  another StringTheory's `setValue`, and a call before the split never was.
- the object that was split is the procedure's own local, not a parameter - the caller may have other names for
  it, and any of them can write its lines - and it is a StringTheory.

It also leaves the trim where it is:

- on a line inside an `EXECUTE`, and the report says so: an `EXECUTE` runs one of the statements
  between it and its `END`, picked by the value it is given, so the load above is an alternative to
  the strip rather than the line it strips;
- when the load is more than the whole line - such as `kv.setValue(left(toks.getLine(i), 20))`, which
  pads;
- when the load is inside a one-line `IF`, which does not always run.

#### `IfChainToCase`, in detail

More shapes it takes:

- An arm may be a range, `(c >= 'A' and c <= 'Z')`, which becomes `of 'A' to 'Z'`. One range on its own is
  enough: `if val(s[i]) >= 48 and val(s[i]) <= 57` becomes `case val(s[i])` / `of 48 to 57`. So is one range on one
  character: `if s[i] >= '0' and s[i] <= '9'` becomes `case val(s[i])` / `of 48 to 57`, when `casevalue` is on (it is
  off in the styles `plain` and `readable`) and `--colseq=custom` is not given. One range on longer text stays an
  `IF`, and so does a one-line `IF` on one range.
- A condition written `~( ... )` or `not ( ... )` becomes a `CASE` whose `OF` list has no body and whose
  `ELSE` is the `IF`'s body, so `if ~((c >= 'A' and c <= 'Z') or c = '_')` / `return 0` / `end` becomes
  `case c` / `of 'A' to 'Z' orof '_'` / `else` / `return 0` / `end`.
- A test written `x < '0' or x > '9'` is the same thing and becomes `case x` / `of '0' to '9'` / `else` -
  even with a single `OF`, because in `optimised` the `CASE` then compares integers: `case val(x)` /
  `of 48 to 57`. Not from a one-line `IF`, and not with the bounds the other way round.
- A one-line `IF` - `if val(c) = 32 or val(c) = 9 then cycle.` - is written in block form as part of the
  conversion, its body on a line of its own and its `.` becoming `end`, but only when the `CASE` pays
  for its three extra lines: the expression is a call, or there are three or more values. A bare name
  against two values stays a one-liner, as does a one-liner with two statements, an `ELSE`, or a
  `~( ... )` head.
- A comment on the `IF` line, or on an `ELSIF` line, goes at the end of the `of` line made from it:
  `if a = 1 or a = 2 ! the quick ones` becomes `case a` / `of 1 orof 2 ! the quick ones`. When the test
  is negated it goes on the `else` line instead, beside the code it describes: `of 32 to 126` /
  `else ! not printable`.

It refuses, and the `IF` stays as it is, when:

- the expression is not one the tool can see has no side effects, since it now runs once where it ran
  N times. A call counts as pure only on the objects it is known for: a method of another class with
  the same name - a `GetLine` that reads the next line - is called on every test, so the chain is left
  alone;
- an arm does not qualify - that refuses the whole `IF`;
- a number is tested against an expression that is not shown to be a number: `IF` compares a string
  with a number numerically (`'01' = 1` is true) and `CASE` compares them as text, so `case code` /
  `of 1` would not match it;
- one of the lines whose comment moves carries two comments, the comment is inside a one-line `IF`'s
  body, or the comment is half of a comment carried on over two lines (its text indented after the
  `!`) and the `CASE` would come between the halves.

#### `MergeAdjacentCase`, in detail

After a `CASE` with no `ELSE`, the very next statement joins it when it is:

- a second `CASE` on the same expression - its arms join the first;
- an `IF` on it, `if E = c`, or an `or` list of them - the head becomes an `of` line and the `IF`'s own
  `end` closes the `CASE`;
- `if E = c and R` - an `of c` line is written in front, the `IF` keeps `R` alone two spaces in, and an
  `end` is written after it.

Block and one-line `IF`s both. It is the same program because the second test only ever ran after the
first `CASE`'s `end`: an arm whose last statement is `RETURN`, `EXIT`, `CYCLE` or `BREAK` never got
there, and an arm that falls through must share no value with the second test (constants only, compared
as Clarion compares them) and never mention the expression's variables. The expression must be one
`IfChainToCase` would take, since it now runs once where it ran twice.

Both are left as they are when:

- either has an `ELSE`, or there is an `ELSIF`;
- a line that goes carries a comment;
- a fall-through arm holds a value it cannot compare;
- the `CASE` is an arm of an `EXECUTE` - joining the next arm into it would renumber the arms below;
- its selector is a `GROUP`, `QUEUE` or record, or may have another name an arm could write it through: an `OVER`,
  a reference, a field of a structure, a parameter passed by address, or a local handed by address to a call that
  may keep it;
- its selector is the `USE` variable of a control - `update()`, `change()` or an `ACCEPT` loop in an arm stores
  into it with no line naming it;
- it has a label inside it - a `GOTO` could reach an arm with any value;
- its selector is a `STATIC` or `THREAD` variable and an arm calls a procedure - a call that comes back into
  this procedure could store it;
- an arm's statements before an `OROF` line write the selector - control falls into the `OROF`'s
  statements.

#### `MergeSameTest`, in detail

On by default; `--nogroup=merge-same-test` leaves it out. Two `IF`s that ask the same question become one:

    if i <> 100                               if i <> 100
      num = i                                   num = i
    else                                      fund = i
      txt = 'GRAND TOTALS'                  else
    end                                       txt = 'GRAND TOTALS'
    desc = upper(txt)                         fund = 0
    if i <> 100 then fund = i else fund = 0.  end
                                              desc = upper(txt)

The first `IF` must be written over several lines. The second may be on one line, unless it holds a block such as a `LOOP`. When the first has no
`ELSE` and the second has one, the first gets it.

The two may stand one straight after the other, or have plain assignments between them, such as
`desc = upper(txt)` above. The lines between must not use a variable the second `IF` sets, nor set one it uses.

Both are left as they are when:

- something in the first `IF`, or between the two, could change what the test reads: it is assigned to, handed to a
  procedure, may be changed by a `ROUTINE`, or has another name through `OVER` or a reference;
- the test calls something that may answer differently the second time, such as `random()` or `errorcode()`, or reads a property;
- the test reads a variable from outside the procedure, and a procedure of the program is called in the first `IF`;
- there is an `ELSIF`, or a half of the first `IF` ends in `RETURN`, `EXIT`, `CYCLE` or `BREAK`;
- a comment would be lost, or stands alone just above the second `IF`;
- there is a label, a `GOTO`, a debug line, an `INCLUDE`, or a `COMPILE` or `OMIT` block in them;
- they are arms of an `EXECUTE`.

In most of these cases the report gives the line and the reason. It says nothing when one of the two has an `ELSIF`, or when a line that is not a plain assignment stands between them.

#### `InlineSingleUse`, in detail

It converts only when it can show four things.

1. **The variable holds the value exactly.** It is a plain local or a StringTheory local whose declared
   type holds the value without change: a `STRING(8)` from an `upper()` of another `STRING(8)`, a
   `LONG` from `len()`, a StringTheory from any string. Never a `STRING(8)` from a value of unknown
   width, a `LONG` from a division or a `BYTE` from a `LONG`, since the store cut, rounded or narrowed
   what the fold would pass whole - nor a `REAL` from a division or a decimal constant, which Clarion works
   out as a decimal value and the store rounds. A whole number stored in a `REAL` or an `SREAL`, or a `BYTE`,
   `USHORT` or `LONG` stored in a `ULONG`, keeps its value but changes how the next line calculates: with the
   variable, `r = v * 100000` is worked out as a `REAL`, or exactly for a `ULONG`; with the whole number in its
   place it is worked out as a `LONG`, which goes wrong past 2,147,483,647. So such a variable is folded only
   into a comparison with a number, or into a `+`, `-`, `*` or `/` whose other side is a variable of its own
   type. When a procedure of your own may be what runs - `st.Length(5)` with `Length PROCEDURE(StringTheory pSt, LONG pN)`
   in the `MAP` - the type is not known, and the variable stays. Neither may a method of a class the procedure declares
   read the variable: those methods share the procedure's local data.
2. **The value is read on the very next statement, and nothing else could still see it.** Another
   load-and-read pair of the same variable elsewhere is fine, but a conditional write, even a one-line
   `if c then v = 1.`, or a write that reads itself, `v = v + 1`, is not a fresh load. It is read once -
   unless the expression calls nothing at all: then it may be read once more, in that statement or below
   it inside the structure that statement opens, and the expression is written at both reads, provided
   nothing between the store and that read writes the variable or anything the expression reads - a `do`
   or a call to anything but a known function counts as such a write, and so does a loop that opens between
   them, which runs the lines below the read again first - and the expression is not a bare number or
   literal, whose name is what it means. An expression that calls something, even a call whose answer never
   changes, is read exactly once, wherever the second read sits, since written twice it would run twice. A
   store inside a loop also reaches the code after the loop, through a `BREAK` or when the loop ends, so a
   read there counts - even when the variable was set again above the loop: that earlier write runs before
   the store, not after it.
3. **The expression calls nothing that could do anything** - or, when it does call something, the next
   statement is a `CASE`, `IF`, `EXECUTE` or `RETURN` header or an assignment of the read, looks at that
   value before anything else and calls nothing else, so the call still runs exactly once and first.
   A procedure called by its name alone, with no brackets - `s[Tick]` - is a call too.
4. **No call in the next statement could change what the expression reads.** A call in a statement
   runs before the other values in it are read, wherever it is written: in `x = Bump() * 100 + g`, and
   in `x = g + Bump() * 100` too, `g` is read after `Bump()` has run. So `v = g` followed by
   `x = Bump() * 100 + v` keeps its `v`, which holds `g` from before the call. The copy goes only when
   every value the expression reads is a plain local of the procedure that the statement does not
   mention, so no call can reach it - or when the only calls are known functions, or the call the value
   is handed to.

Also:

- A `head.upper()` or `head.lower()` on the line between a StringTheory store and its read rides into
  the expression as `upper(x)`.
- The copy stays when the variable it reads may have a second name the code does not show: a parameter
  passed by address (`*LONG p`) when the procedure has another one, or uses a global, a reference or an `ANY`
  (which `a &= g` points at a global) - a caller may pass the same variable to both; a global that a
  reference set elsewhere in the file points at (`r &= g`); a global, when the procedure stores a value through a
  reference or an `ANY`, as another file of your program may have pointed it at that global;
  a field of a group declared with `PRE()`, written by its own name, while the group is used whole or
  through another name; a local handed by address, earlier, to a procedure or method that may keep a reference to
  it; or a variable declared `OVER` another one, which shares its memory.
- Written where an operator neighbours it, a compound expression is bracketed: `inner - (z - 1)`.
- A comment on the store line stays, on a line of its own where the store was. So does one after a `|`
  that carries the store over two lines, unless the `|` is inside the expression: that comment moves
  with the expression, once.
- It leaves alone a store or a read right beside, or inside, an `IF` commented out as `! #Possible bug`:
  the code that `IF` always ran stays as you wrote it, so the `IF` can be put back.
- It never touches a line inside an `EXECUTE`. An `EXECUTE` runs one of the statements between it and
  its `END`, picked by the value it is given, so the statement below the store never sees the store at
  all, and taking a line away would change which line each value runs.

#### `LoopBlankRecords`, in detail

The separator decides what is written: a line feed, or any other one byte, gives the one-line clip; a
longer separator such as `'<13,10>'` gives a short loop that strips whole separators off the end.

It refuses, and says which condition failed, unless:

- the split's separator is a string literal, and not a longer one with a space in it, such as `', '` -
  the clip would eat the space;
- with a longer separator, the procedure cannot make the object UTF-16 or base64 - the strip loop's `clip()`
  then works by the object's encoding, where the loop it replaces clips bytes;
- the split does not remove quotes - a quoted blank field is blank to the loop but not to the clip;
- the split runs on every way to the loop, not in one branch of an `IF`;
- the loop is not inside a `ROUTINE` - the code that runs after the `DO` could count or read the records;
- the object is the procedure's own local - not a parameter, a global, a member of a class, a reference
  or a `STATIC`, whose clipped value other code would read later, nor one that a method of a class the
  procedure declares uses (such a method shares the procedure's data), nor a line buffer such a method
  uses;
- nothing touches the string between the split and the loop;
- no read of the string's value comes before a write that is certain to run first;
- nothing after the loop counts or reads its records as a whole (`records()`, `getLines`, `join`,
  `inLine`, `sort`) or hands the object whole to a call before a new value and a new split - the
  trailing blank records are gone;
- the line buffer is not read afterwards;
- every later read of a line clips;
- the test is the plain one and the step is one.

Each line must be exactly that shape: a test such as `if line._DataEnd = 0` walks the other way, and a
count such as `n = st.records() - 1` would come out one lower. The count must be a statement of its own on the
line above the loop: written as the second row of a condition carried on by `|`, `n = st.records()` is a test,
and the loop is left alone.

A split that shares its line with other statements joined by `;` is first put on lines of its own, and
changed on the next pass; a split whose arguments run on over a `|` is changed at its own brackets; a
split inside a one-line `IF` is left alone, since it may not run.

#### `DropLineBuffer`, in detail

The load must be the line and nothing else: `line.setValue(src.getLine(x))`, or the same with `, st:clip`.
A scratch set to an expression that holds a line - `line.setValue('[' & src.getLine(x) & ']')`, or
`line.setValue(clip(src.getLine(x)))` - is not this shape, and is left as written.

What the scratch may and may not do:

- It may read and change its value, including setting it from itself, `line.setValue(upper(line.getValue()))`,
  or to anything else, `line.setValue('?')`. Only a load of another line starts a new scratch use.
- It may not read past the end of its value, or make its value longer by setting `_DataEnd`. Past its value
  the scratch's buffer holds what its own earlier values left there; after the change it is the object's
  buffer, which holds the rest of the object's text there. So `line.valuePtr[1 : 8]` or `line.valuePtr[i]`, which
  may reach past a short line, `line.valuePtr` with no subscript, and `line._DataEnd = n` or `line._DataEnd += n`
  keep the scratch. A read that ends at `line._DataEnd` is fine, and so is `line._DataEnd = 0`. So is a read
  the `IF` or `ELSIF` in front of it keeps inside the value, with the test first and the read straight after
  its `AND` or `OR`: `if line._DataEnd > 7 and line.valuePtr[1 : 8] = '=== case'`, the same with `>=`,
  `if line._DataEnd and line.valuePtr[1] = '#'`, and `if line._DataEnd = 0 or line.valuePtr[1] = '#'`. And so is a
  read inside `loop i = 1 to line._DataEnd` that ends at `i` - `line.valuePtr[i]`, `line.valuePtr[1 : i]` - when
  the loop starts after the load, `i` is a plain local the loop alone sets, and inside the loop the scratch is only
  read (or its `_DataEnd` lowered): the loop reads `line._DataEnd` again on every pass.
- It may not write its own lines - a split, a sort, `addLine`, `setLine`, `insertLine`, `setLineFromValue`,
  `deleteLine`, `removeLines`, `freeLines`, `free(true)`, `start`, `_SetValuePointer`, `_StealValue` of a string,
  `filter`,
  `wrapText`, `setValue`, `append` or
  `prepend` with `st:lines`, `swap` or the `lines` property - be handed whole to a call, or be assigned by
  reference, because after the change those would reach the lines the loop is reading. The one exception is
  the object's own `src.setLine(x, line)`, the store that closes a load, change and store, which becomes
  `src.setLineFromValue(x)`.
- It may not be a parameter or a reference, and both names must be StringTheory objects.
- It may be `STATIC` or `THREAD` only when nothing between the load and its last read, or later in a loop around
  that read, calls a procedure or method of your own - with brackets or without - or does a routine with `DO`.
  Such an object is shared by every call of the procedure, so the call could come back in and load another line
  into it. The runtime's own functions, such as `len()`, and a StringTheory's own methods are no obstacle.
  Nor may anything between run your own code where no call of it is written: a file statement - `add()`,
  `set()`, `next()`, `bytes()`, `clear()` and the rest - on a `FILE` or `VIEW`, which may have a callback registered
  with `CALLBACK`, and so may reading or setting a property of one (`Fil{PROP:Name}`) and `null()` or `setnull()`
  of one of its fields; `assert()`, whose hook may be yours; and `yield()`, `display()`, `message()` and the other
  statements that hand on window messages to a window procedure your program may have put in place. A file
  statement on a `QUEUE`, and `status()`, are no obstacle.
- It may not read or set its `lastError` or `winErrorCode`. A fresh scratch has them blank; after the change they
  are the object's, which an earlier failed `loadFile`, `saveFile` or conversion may have set. Nor may the object's
  own be read after the change - by `lastError` or `winErrorCode`, or by a procedure the object is handed to that
  may read them: a failure of the scratch's would show there.
- Where a line from the load on reads the object's base64 flag or encoding, the scratch may not set its own
  (`toAnsi`, `loadFile`, `_StealValue` of another object and the like), and no line may set the object's: after
  the change each load gives the object a new value, which clears them.
- Where the scratch can set its own base64 flag or encoding and reads it again, it is kept: a blank line's load
  keeps the flag the line before set, where the scratch's own load cleared it. So it is where the object's flag
  or encoding can be set and the scratch reads one: after the change a blank line's load keeps the object's.
  The scratch reads one too when it is handed to a procedure of the same file that only reads it, but reads its
  flag or encoding as it does. A procedure that reads neither takes it.
  `setEncodingFromBOM()` reads the encoding too: on a value with no byte order mark it answers the one the
  object already has.
- Neither may be used by a method of a class the procedure declares: such a method shares the procedure's
  data, and could read the object's value after the change, or find the scratch never loaded.
- A call the scratch is passed to is no obstacle when the callee is a procedure of the same file that
  only reads that parameter (see *Procedure summaries* above).

What the object may be:

- Never a parameter: the caller may have given it `Stream()`, and then its file would receive each line the
  change loads into it.
- Never a reference: its value belongs to the object it points at, which the procedure does not own.
- Otherwise a local, whose value is not read afterwards unless a `join` rebuilds it, and which loads no other line
  into itself before the scratch's last read. A `STATIC` or `THREAD`
  local keeps its value to the next call, so it is refused.
- Either way, the object's value is not read or handed whole to a call anywhere the drop would change what it
  holds: after the load on the same line, above the load inside the same loop (the loop's next pass runs those
  lines after the load), in a loop also on the load's own line, in front of the load or inside its line number
  (`src.records()` is fine there), or after it with no `join` in between. When the load is in a routine, the lines
  that run after its `DO` count as lines after the load, and a routine that may run more than once - a `DO` in a
  loop, two `DO`s, or a `DO` in another routine - counts as a loop. A `join` counts only when it is sure to run - at
  the procedure's top level, not inside an `IF` - and only after the scratch's last read: before it, the join
  would change what the scratch reads. When the reads after it rely on such a `join`, a `GOTO` anywhere
  from the top of the loop around the load to the `join` refuses: it could jump past the `join`.

A load that clips - `line.setValue(src.getLine(x), st:clip)`, the load's own `, st:clip` and not another statement's
on the same line - keeps its clip. When every split of the object already clips (by its own fifth argument,
`split(x,,,,st:clip)`, with `st:clip` alone there - `split(x,,,,w * st:clip)` may not clip), and nothing else
writes its lines, the lines sit clipped in the queue and the read's
`st:clip` simply goes; otherwise the object is clipped after the load, `src.setValueFromLine(x) ; src.clip()`.

The load must be sure to have run before every read of the scratch. Each of these refuses:

- a load inside an `IF` with the read after its `END`, or inside a one-line `IF` on its own line;
- a read in another branch of the structure holding the load;
- a read in a different routine, or a label between the load and the read;
- the load as one arm of an `EXECUTE`;
- the load inside a `COMPILE` block, or an `OMIT` with a condition, that a read is not in - a build may leave the
  load out and still run the read;
- a routine called between the load and a read - a routine shares the locals and could change the object;
- a read of the scratch before the load, its own line number included -
  `line.setValue(src.getLine(line.length() + 1))`;
- a read of the scratch above the load inside the same loop, unless another load of the scratch above that read,
  in the loop, is sure to run before it on every pass - one inside an `IF` or a `CASE` is not;
- a read of the scratch after a later load of it that may not run - inside an `IF` or a loop - since that read can
  still see this load's line.

Each refusal names the call and its line.

#### `ClippedCompare`, in detail

Clarion's own compare ignores trailing spaces and the length test does not, so it converts only when it
can see that neither value can have one: each was loaded by `setValueFromLine` from a split that clips,
by `setValueFromLine` followed on its line by the object's own `clip()`, or by a
`setValue(x.getLine(n), st:clip)`, in the same loop, with nothing changing it between the load and the
compare, and the compare is the whole condition.

It is left alone too when:

- a reference is taken on either object or on part of one (`r &= a.valuePtr`);
- either is itself a reference set to another object (`a &= other`);
- a label lies between a load and the compare - a `GOTO` to it reaches the compare without the load;
- a value's `valuePtr` or `_DataEnd` is handed to a procedure that may change it between the load and
  the compare;
- either object is handed to a procedure that may keep hold of it;
- either value is a member of an object, such as `self.buf`, or is read from the lines of one without
  `st:clip` - code elsewhere, such as another method of the class, can change it.

Each refusal says which of those failed.

While the rule group `st-equals` runs - it does in `optimised` and `extreme` with StringTheory 3.90 -
this leaves both spellings to it: that group writes the compare as `a.equals(b, st:clip)`, which
compares the clipped values exactly. With an older `--stversion=`, with `--nogroup=st-equals`, or with a
rule file that has no such group, this rewrites both spellings.

#### `DeadValueWrite`, in detail

It drops a write only when the second write is the very next mention of the object, in the same block,
with no routine called and no `break`, `cycle` or `goto` between, and the second write is on one line -
a continued one may read the object past the bar.

It refuses, and the report says why, when:

- the second write reads the object;
- code out of sight may have given the object `Stream()`: a parameter (the caller may have), one a
  reference points at, one handed whole to a call, or one a method of a local class uses. Each value
  written to a streamed object goes to its file, so none is dead, and nothing in the procedure can tell
  whether an object is streamed;
- the line is inside an `EXECUTE`: an `EXECUTE` runs one of the statements between it and its `END`,
  picked by the value it is given, so the two writes are alternatives and neither overwrites the other;
- the object's buffer is read after the second write in a way that may reach past the end of its value -
  `st.valuePtr` with no subscript, `size(st.valuePtr)`, `st.value`, or a subscript that may go past
  `_DataEnd`. The first write decided how big the buffer is, and a shorter second value leaves the rest of
  the first one there. For a `STATIC` or `THREAD` object such a read anywhere in the procedure counts: the
  next call reads the buffer this one left.

A `STATIC` or `THREAD` object is shared by every call of the procedure, so nothing at all may come
between its two writes, and the second write may call only something that reads just what it is handed -
a runtime function such as `clip()`, or a reader such as `getValue()` on a StringTheory the procedure
declares itself - and may name no other object that could be the same one, such as a StringTheory
parameter (a call from inside the procedure may pass that object in) or a reference. Another local of
the procedure, `STATIC` or not, is another object.

A read between the two, `free(true)` (which frees the lines as well) and `free()` before `append()` are
not dead writes, and are left alone without a word.

#### `LineSearchToInLine`, in detail

More shapes it takes:

- `upper()` on both sides becomes the no-case call.
- The IF may be one line or a block, with or without a `break`, and the loop may walk backwards
  (`loop i = st.records() to 1 by -1`): the flag form is the same call either way, and the position
  form converts where its answer is the first match.
- Where it answers with the last match (a forward loop that keeps going, or a backwards one that
  breaks) it becomes a backwards search, `pos = st.inLine(x, -1, st.records(), 1,, true)`.
  StringTheory 3.90 is the first version whose `inLine` walks backwards, so with `--stversion=` older
  than that it refuses and says why.
- The loop's comments stay above the call, on lines of their own.

The value searched for must be a literal, a `getValue()`, or a declared `STRING`, `CSTRING` or
`PSTRING` variable: a line compared with a number compares numerically, where `inLine()` compares
text, and a name nothing declares may be a call the loop made once per line.

It refuses, and says why, when:

- the loop holds anything else;
- the value is a call - evaluated once instead of per line, it might differ;
- the index is used after the loop;
- the index is a `BYTE`, `SHORT` or `USHORT` - past its range it starts again from 0, so the loop never ends
  where `inLine()` would answer;
- the position form lacks `pos = 0` as a statement of its own on the line before - the second line of a
  condition carried on with `|` is a test, not a store;
- the IF, or a line of its block, is carried on to the next line with `|`.

#### `ChangeBeforeSplit`, in detail

Only `upper()`, `lower()` and a two-argument `replace` of literals that share no character with the
separator qualify, so no match can reach across a line; a `replace` needs a split with no options. A
case change moves only when the separator has no letters, and neither has a quote character the split
is given, which must be written as a literal: after `upper()`, a split on `' and '` finds nothing to
split on.

It refuses, and says why, when:

- the loop body holds anything else;
- a `replace` puts nothing in the needle's place - with a separator of two characters or more the text either
  side of the needle would close up, and could close up into a separator; with any separator a value that is
  nothing but the needle would be emptied, and a split of an empty value makes no lines, where the loop left
  one empty line;
- the object's value is read after the loop before it is written again - the loop left the last line
  there; this leaves the whole text;
- a line that can run after the loop may read the object's buffer past the end of its value, as
  `st.valuePtr[1 : 20]` may - other characters would stand there;
- the change is a `replace`, and a line that can run after the loop reads the object's `EndOfLastLine`, or hands the
  whole object to a procedure that may read it - the split would find its last line at another place. With
  `--ignoremarks` this is not asked;
- the loop's `END` is carried on to the next line by a `|`;
- the object is a parameter - the caller may have given it `Stream()`, and the change would give its
  file a value the object never held;
- a `STATIC` or `THREAD` object is never written afterwards;
- the object is `STATIC` or `THREAD` and a call stands between the split and the next line that writes its
  value - a call that comes back into the procedure would read it. So does a statement inside which your own
  code may run with no call of it written: `assert()`, `accept`, a bare `yield` or `display`, a property of a
  `FILE` or `VIEW` (`Fil{PROP:Name}`). Clarion's own string and number functions,
  `len()`, `clip()`, `upper()`, `sub()` and the like, run none of your code and do not count, unless your program
  has a procedure of its own with that name, or may have one in an included file the tool did not read;
- the index is used elsewhere;
- the index is a `BYTE`, `SHORT` or `USHORT` - past its range it starts again from 0, so the loop never ends;
- the index has a second name that can read what the loop left in it: a field of a structure, an `OVER`, a
  reference, or a parameter passed by address;
- the split and its loop are not in the same `COMPILE` block, or `OMIT` with a condition: one of them is inside
  such a block and the other is not, or they are in different ones;
- the split is an `EXECUTE` arm;
- a `do` comes between the split and the loop - a routine could read the lines;
- the split is inside a routine - the code after the `do` may read the value;
- the split is inside an outer loop that does not set the object afresh before it - its next pass
  would split the changed text, where the original split the last line.
- the value is read in another branch (an `ELSE`, another `OF`) of a structure that holds the loop and stands
  inside a loop around the split - that loop's next pass runs the branch on the value the loop left.
- a `GOTO` below the split jumps back to a label between the loop around it and the split, and the object is not
  set afresh after that label - the lines from the label would run again on the changed text.
- a line before the split can set the object's encoding or base64 flag and a line after the loop reads it: each
  load in the loop leaves the object ANSI and not base64, and the change made once would keep the flag. A routine
  `DO`ne before the split counts as a line before it.
- the object is `STATIC` or `THREAD`, a line after the split can set its encoding or base64 flag, and a line
  after the loop reads it: the next call starts with the flag that line set, which each load in the loop clears.

#### `DropValueCopy`, in detail

It refuses, and says why, when:

- `tmp` is changed after the copy, reads its lines, or is handed whole to a call;
- `st` changes, or a routine is called, before `tmp`'s last read - or, when `st` is a parameter, another object
  parameter changes, since the caller may have passed the same object twice - and when that read is inside a loop that opens
  after the copy, anywhere in the rest of the loop, which runs again before the read. When `st` is a string the
  caller passes by address, a store into a string the procedure does not own may change it, and so may a store
  into a reference or an `ANY` of its own: after `a &= gName`, `a = 'x'` writes `gName`, which the caller may
  have passed;
- `tmp` was copied with `getValue()` or `getValuePtr()` and is compared with `equals()` - which may compare by
  the encoding, and such a copy does not carry `st`'s encoding - and `st` may have one set: `st` is a parameter, a
  reference, or `STATIC` or `THREAD`, or something that can run before the comparison sets it (a method such as
  `toUnicode`, `base64Encode` or `gzip`, a `setValue` from another object, or `st` handed whole to a call). Code
  that can run before the comparison is code above the copy, code in a routine, the rest of a loop around the
  copy, and any code at all when the procedure has a `GOTO`. When none of that is true, `st` is plain, just as
  `tmp` was, and the copy goes;
- `tmp` is a parameter, a reference, or is used before the copy;
- `st` is handed whole to a call before the copy - `Keep(st)`, `obj.Bind(st)`, `address(st)` - or, when `st` is a
  string, a part of it is - `Keep(st[1 : 3])` - and the call may keep a reference to it, through which a later call
  changes `st` without naming it. A call that takes it by value, or only copies or reads it (`other.append(st)`,
  `len(st)`), keeps none;
- `tmp.getValue` or `tmp.getValuePtr` is called with no brackets, and `st` is a string or the copy is upper- or
  lower-cased on the next line;
- `st` is a field of a `QUEUE`, `GROUP` or record: a `GET` or an assignment of the whole structure changes it
  without naming it;
- `tmp.valuePtr` is read with no subscript, which is the whole buffer, and `tmp` is upper- or lower-cased, or `st`
  is an object that was not set just once before the copy, by one `setValue` outside any loop, IF or routine, or `st`
  is a `CSTRING` or `PSTRING` and `tmp` is `STATIC` or `THREAD` or the copy may be made more than once a call, or `st`
  is a `STRING` parameter and `tmp` is `STATIC` or `THREAD`, since each call may pass a string of another length. An
  object's first buffer is exactly as long as its value; later ones can be longer and hold the end of an older value;
- `tmp`'s buffer is read in a way that may reach past the end of its value - `tmp.valuePtr` through a subscript, or
  `tmp.getValuePtr(a, b)` given an end - and `tmp` is `STATIC` or `THREAD`, or the copy may be made more than once a
  call (in a routine, inside a LOOP or ACCEPT, or below a label). Past the value `tmp`'s buffer then holds what an
  earlier value left there, and `st`'s holds its own. A subscript or an end of `tmp._DataEnd` or `tmp.length()`
  stays inside the value and does not refuse. When `st` is a `STRING`, only a parameter copied into a `STATIC` or
  `THREAD` `tmp` is refused here: a `STRING` variable is the same length every time;
- `st` is a string that shares its storage with another variable through `OVER`, or is the `USE` variable of a
  control, which stores what the user types: either way it changes without being named;
- `st` is a string, and `tmp._DataEnd` is handed to `address()` or to a place a prototype takes by address -
  a `*LONG` parameter - whether or not the call writes it: after the change `len(st)` would stand there, which
  is no variable, and the file would not compile;
- `st` is a `CSTRING` or `PSTRING`, and `tmp.valuePtr` or `tmp.getValue()` is handed on its own to a place that
  may take a `STRING` by address - a `*STRING` parameter, or a call whose prototype the tool cannot read: after the
  change `st` would stand there, which is not a `STRING`. Inside a longer argument -
  `other.append('[' & tmp.valuePtr & ']')` - the call is handed the value the expression makes, and the copy goes;
- a read could run without the copy - the copy inside an `IF` the read is outside of, or in another
  branch, routine or `EXECUTE` arm.

Two things do not refuse:

- A call the source is handed to between the copy and the read, when the callee is a procedure of the
  same file that only reads that parameter (see *Procedure summaries* above).
- A touch of the source inside a body of an `IF` or `CASE` that opens after the copy - the source handed
  to a call, a routine called - when only the heads of that structure read the copy, since a body runs
  after every head it can reach and before none - and no `LOOP` or `ACCEPT` that the copy is outside of holds
  the structure, which would run it again.

Also:

- A copy that is upper- or lower-cased on the next line, `u.setValue(s)` / `u.upper()`, and then read
  only as a value or a length, folds the same way with each value read under `upper()`:
  `u.valuePtr[1 : 6]` becomes `upper(s.valuePtr[1 : 6])`, `u._DataEnd` reads `s._DataEnd`, and both
  lines go.
- A comment on the copy line, or on the fold line, stays where the line was, on a line of its own.

#### `CutToSplit`, in detail

Every read must come after the test, in the same block: with no separator found the tail read is the
whole value, and the split's lines after the first are nothing. The test may also be a block: `if ~p`
(or `if p = 0`) whose last statement is a `return`, `exit`, `cycle` or `break`, with every read after
its `end`; or `if p` (or `if p > 0`, `if p <> 0`) with every read inside it.

It refuses, and says why, when:

- `p` is used in any other way (arithmetic, a second write, a call);
- `p` is a field of a structure, or has another name (an `OVER`, a reference): a store under that name changes it
  unseen;
- `p` is the `USE` variable of a control: `UPDATE()` and the like store into it with no line naming it;
- `x` is a parameter, a reference, or has lines of its own in use anywhere in the procedure;
- a loop around the cut frees or rewrites `x`'s lines above it - `start()`, `loadFile()`, `free(true)`,
  `filter()`, `wrapText()`, or a `setValue` given `st:lines`: a test of `p` after that, with no cut between,
  would find no lines where `p` kept its place;
- `x` changes between the cut and the last read - a store through `x.valuePtr` or `x._DataEnd` counts,
  and so does handing the buffer to a procedure that may write it;
- the separator is the quote character;
- a label lies between the test and a read, and a `GOTO` above the test jumps to it: it would arrive there without
  the cut. So does a `GOTO` after the block the test guards, which would arrive there with nothing found. That one is
  allowed when the test leaves with `RETURN` or `EXIT` and the cut is not itself inside an `IF`, a loop or another
  block;
- the test right after the cut goes on over a `|` with `and`, `or` or a comparison: it may then not leave when the
  separator is missing;
- `p` is declared with a starting value, such as `LONG(1)`, and a test of it may run when the cut has not: in a
  routine, or after the block;
- the cut, or the `return` of the test, is inside a `COMPILE` or `OMIT` block and a line that uses `p` is not: a build
  that leaves the block out would run that line without it.

A test block with an `else` is refused. A head read with `slice()` or `sub()` is not converted - with
the separator first, `p - 1` is 0, and an end of 0 there means to the end.

#### `ResplitToLines`, in detail

- The library deletes one line at a time, so the copy line becomes one `full.deleteLine(1)` for every
  line before the range, never a numbered range.
- A `trim()`, `clip()` or bare `setLeft()` or `setRight()` of the copy between the two - bare when the
  separator is the space, or a trim or clip with the separator as its alphabet - only ever changes empty
  pieces at the ends, so it may stand there. It is written again after the join, where it gives the
  stored value back, but only when every loop over the lines loads its own line - `rest.setValueFromLine(i)`
  with the loop's counter, and nothing else on that line - and skips an empty one as its first two acts, no line is read by number elsewhere, the value is not read between the split and the
  loop, and any join uses the separator. A trim is never moved on its own. The loop's counter may not share its
  storage with another variable (`OVER`) or have another name, which could read the count the trim changed.
- A comment on a line that goes stays, on a line of its own.

It refuses, and says why, when:

- the range does not run to the end;
- `full`'s lines are read after the copy, or `full` is mentioned at all after the split;
- `rest` is used before the split, writes its lines or leaves its value in memory another name points at
  (`_SetValuePointer`, and `_StealValue` unless it takes another StringTheory object's value), uses its `lastError`
  or `winErrorCode` (blank on a fresh copy, the object's after the change), or is handed whole to a call;
- `rest` is `STATIC` or `THREAD`, and a call of a procedure or method of your own, or a `DO`, stands
  between the copy and the last use of `rest`, or later in a loop around that use. Such an object is
  shared by every call of the procedure, so the call could come back in and fill it with other lines. A file
  statement on a `FILE` or `VIEW`, `assert()`, `yield()`, `display()` and `message()` count as such a call: your
  own code can run inside them;
- the split is not plain, or is on another separator;
- the trim strips something other than the separator;
- a reader of the lines does not skip empty pieces first;
- the skip of an empty piece depends on a second test, as in `if ~keep and ~rest._DataEnd then cycle.`;
- there is a trim between the copy and its split, and a loop over the lines stops before the last line or
  steps by more than one (`to rest.records() - 1`, `by 2`) - the trim changes how many lines there are;
- the value of `rest` is read where it would not be `full`'s: between the split and the first loop
  over the lines, after the loops with no join before it, or in a loop that does not load a line
  first. After the split, `rest` holds the lines joined, while `full` keeps its own value. A range
  from line 1 with no trim is the exception: all the lines, joined, are `full`'s own value;
- either is a parameter or a reference;
- `full` has `base64NoWrap` or `base64UrlSafe` set and `rest` encodes, or `rest` reads its `EndOfLastLine`, `bytes`
  or `eof` - a fresh copy starts with their defaults;
- a later line asks `rest` something whose answer depends on its encoding or base64 flag - `toAnsi()`,
  `toUnicode()`, `base64Encode()`, `equals()`, `chars()`, `clip()` and the like, or a `clip()` trim that would
  move - and `full` may have those set: `loadFile` sets the encoding from a byte order mark, `setValue` of
  another object copies its flags. A copy made from text starts with neither, while `full` keeps its own.

## C.3 Layout

The builtins in the table below are opt-in - add a `BUILTIN <name>` line to switch one on.
`AlignComments` is the exception: it is on by default.

**These five run after every rule has finished, including on a file no rule changed** - which is
why a layout-only run (`cosmetic.txt`) does useful work even on code the rules have nothing to say
about. Two of them are not builtins at all: trailing whitespace removal, which always happens, and
line splitting, which is controlled by `--width=`. The other three come with the `BUILTIN AlignComments` line
that both shipped rule files carry inside `GROUP cosmetic-aligncomments` - so they are on by default,
`--nogroup=cosmetic-aligncomments` turns all three off together, and a rule file of your own that
omits that line does not get them:

| | What it does |
|---|---|
| **Trailing whitespace** | Spaces and tabs removed from the end of every line. |
| **Line splitting** | A line longer than the limit (default 240, see `--width=`) is broken at a sensible point: after a comma that is not inside brackets, before an `&`, `AND` or `OR` that is not inside brackets, or after the opening bracket. Long string literals are split too - `'first half ' & \|` then `'second half'` - including an escape group such as `'<0,1,2,3>'`, which splits at one of its commas into `'<0,1>'` and `'<2,3>'`. Where there is nowhere sensible to break, the line is left long rather than guessed at. The literal of an `INCLUDE`, `OMIT`, `COMPILE` or `SECTION` is never cut, also when the directive is written after a `;`: Clarion would read only its first piece. When the line being broken already has continuations of its own, the new piece lands on **their** column rather than opening one of its own, so a statement you had lined up by hand stays lined up. |
| **Comment and continuation alignment** | Trailing `!` comments and trailing `\|` continuations share one column within a block. A block runs from one PROCEDURE, ROUTINE or CODE line to the next, so a whole `.inc` file is one block. The column is set by the widest line in the block that still ends before `--cmtlimit` (90), one space past its code (`--cmtgap`). A line whose code runs past the limit keeps its comment at its own end, so one long line never pushes the others out. A line with no comment counts too if it is directly above or below a commented line and at most three characters wider than the column, so a comment never sits level with a slightly longer neighbour. The column is worked out from the code each time, never nudged from where it was: a second run changes nothing, and reindenting and back returns every comment to where it started. A whole-line comment directly under a trailing comment, in the comment field, is that comment continued and lands in the same column; one whose text is indented after the `!` continues the comment above it wherever its `!` sits. A continued line with nothing after its `\|` has no comment to continue, so a comment line under it stays where it was typed. A comment at the left margin never moves. An `end ! text` row takes the column but does not set it. A `\|` after a trailing `&`, `AND` or `OR` moves with that operator, and the operators of a wrapped statement line up two past the widest line that carries one. |
| **Comment wrapping** | With `--cmtwrap=<n>`: a trailing comment whose line would pass `n` is split onto continuation rows in the same column, two characters further in, in pieces of about the same length; short pieces are joined back together. A row that is a bullet, a number, a `name = value` item or a blank `!` is never joined. Running it again changes nothing. Off unless you ask for it. |
| **CASE label alignment** | `OF` and `OROF` labels close together line up in columns, one space after the longest entry in each. **Each column ends at the next arm keyword** (`OF`, `OROF`, `ELSE`, `;`), so an arm holding an expression - `of self.Match(TK:Operator, ':')` - lines up as one unit and keeps its own spelling; only whole arms move. If lining a block up would widen it by more than 20 characters, or push a block that currently fits past the width limit, it is left exactly as you wrote it. A run with no `OROF` in it is never touched. **Where the labels are spread over several lines joined by a bar, the rows are given the FIRST row's indent** so the columns can line up from a common start - the first row is never moved, so what you wrote sets where the block sits and only the rows under it follow. This is the one place alignment changes where a line starts rather than only the spacing within it. |
| **Declaration type alignment** | Straightens a run of column-1 declarations whose types **don't** line up, putting the type one space past the longest label. **A run that already lines up is left exactly as you wrote it**, whatever column you chose - see below. Only declarations count: a `PROCEDURE`, `CLASS` or `QUEUE` line ends the run. |

None of these ever change the text of a comment - only where the line ends and where the marker sits.

**"Already lined up" means left alone.** Declaration alignment only straightens a run that is actually
crooked. If your types already start in the same column, that was a decision and the tool has nothing to
say about it:

```
! ragged - so it is straightened          ! already level - so nothing happens
count LONG                                count   LONG
totalValue LONG                           total   LONG
n LONG                                    n       LONG

! becomes:                                ! stays exactly as it was, wider
count      LONG                           ! gutter and all
totalValue LONG
n          LONG
```

The second block is untouched even though the gutter is wider than the tool would have chosen. The
alignment only ever closes a run that is RAGGED; it does not impose a column of its own on one that is
already level. Picking a column and imposing it would turn `i long` / `n long` into `i  long` / `n  long`.

Between them, comment/continuation alignment, `CASE` label alignment and declaration type alignment are
the single group `cosmetic-aligncomments`: `--nogroup=cosmetic-aligncomments` turns off all three.

| Builtin | What it does | Parameters |
|---|---|---|
| `Reindent` | Re-indents block structure. A column-1 label is never moved, and neither is a column-1 `?` - the debug-only statement marker. | `WIDTH(n)` - spaces per level (default 2). `CASEOF('flush'\|'indent')` - whether `OF` sits level with its `CASE` or one step in (default flush). `CODECOL(n)` - also re-base each procedure body to column `n`, anchored on `CODE`; without it the existing base indent is kept (see [Tidy up layout](README.md#5-tidy-up-layout-opt-in-cosmetic-formatting) above). |
| `KeywordCase` | Makes keyword case consistent. | `STYLE('lower'\|'upper'\|'capitalise')`, default lower; `UPPER('IF OR AND')`, `LOWER(...)`, `CAPITALISE(...)` exception lists. |
| `BlockEndStyle` | Makes the way blocks are closed consistent, whether the closing `END` or dot stands on its own line or shares one with code - `if x then y.` and `if x then y END` convert both ways. A line with two or more terminators (a stacked `. .`) is left alone; see the note above. | `STYLE('end'\|'period')` - spell `END` out, or use `.` (default `end`; `'dot'` is an alias of `'period'`). |
| `SplitStatements` | One statement per line - splits `;`-joined statements. A trailing `;` is removed rather than split; a `\|` continuation beside a split becomes a `!` comment, keeping its text. On a debug-only line (a `?` in column 1 with a blank after it) each statement gets its own `?`, so a release build still runs none of them. A `?` with a tab after it is a label: the statement split off its line goes after a blank and the same gap, with no `?`. | - |
| `ExpandOneLiners` | `if c then s.` -> the three-line block form. | - |
| `ContOp` | Where the `AND`, `OR` or `&` sits when a condition is carried on to the next line with a `\|`: at the end of the first line, or at the start of the second. Nothing is added or removed - the operator changes sides of the break, and the two spellings mean the same thing to the compiler. An operator is left where it is when a comment sits between it and the bar, when the bar is in column 1 (a commented-out row, not a continuation), or when the operator is inside brackets. The shipped rule files list it four times, once per member of the `contop` choice, so `--group=contop-front` and the others pick the setting - see *Cosmetic choices* under [Choosing what runs](README.md#choosing-what-runs-groups-choices-styles). | `STYLE('keep'\|'end'\|'front'\|'flush')` - `keep` (the default) moves nothing; `end` puts the operator at the end of the first line; `front` at the start of the second; `flush` the same, lined up under the word that opens the statement. |
| `RejoinWrapped` | A statement you wrapped over two lines with a `\|` that would now fit on one is joined back onto one line. It joins only when the result fits the width line splitting breaks at (`--width=`), so the two cannot undo each other. It does not join a pair whose first line carries a comment, or words written after its `\|`, nor one whose second line begins with the debug mark `?`; a comment on the second line stays, at the end of the joined line. A statement wrapped over three or more lines is joined one pair at a time, wherever two lines next to each other fit on one. Off by default: it is the group `cosmetic-rejoin`, and `--group=cosmetic-rejoin` turns it on. | - |
| `AlignComments` | Aligns trailing comments into a column. Runs once at the end, after every rule has finished. **Unlike the rest of this table it is ON by default** - it belongs to the group `cosmetic-aligncomments`, so `--nogroup=cosmetic-aligncomments` turns it off. The switches whose names start `--cmt` tune it, and `--decloutlier=` tunes the declaration alignment that runs with it; all of them are in the switch table in [Appendix B](README.md#appendix-b-every-switch). | - |

> Unknown parameter words are accepted and ignored, so an old rule file never fails to
> load on that account. The shipped `BUILTIN AutoCheck, ADD, REMOVE` line is an example -
> add and remove are simply the default behaviour, spelled out for the reader.

## C.4 Possible-bug checks

Each of these adds one comment line above the line it is about. No code is changed - except by `--fix=`, for
the two checks that have one certain fix (`PaddedString` and `PictureWidth`, below) - and running the tool
again adds nothing. Each is a group of its own: `--nogroup=<group>` turns it off, and for the twenty-one that are
off, `--group=<group>` turns it on. No comment is written inside a `COMPILE` block or an `OMIT` block that
has a condition; a comment about the end of a procedure's code whose last line is inside one goes after the line that ends the block. In each example below, the comment line is the one line the tool adds.

These checks read the code of every procedure and method. Most read their routines too, and some also read a program's own code:
the lines between the `CODE` of a `PROGRAM` and its first procedure, with the routines there. Data declared by the program can be used by every
procedure, so there a check says nothing when another procedure or another file may have changed what it is about.

#### `PossibleLeak` - an object that is not disposed on every way out

A procedure gives one of its own references an object with `NEW`, and there is a way out of the procedure
that does not `DISPOSE` it. The comment shows the line that would put it right.

    q &= new MyQueue
    if ~records(src)
      ! #Possible leak: dispose(q) - q is NEWed above, and this RETURN leaves without disposing it
      return 0
    end
    dispose(q)

**Reported**

- **Never disposed:** there is no `DISPOSE(q)` anywhere. Every `RETURN` after the `NEW` gets the comment.
  So does the end of the procedure's code, after its last line - unless the code cannot run that far,
  because it has a `RETURN` outside every `IF` and `LOOP`, or because it ends with an `IF` or `CASE` that
  has an `ELSE` and a `RETURN` inside it, or with a plain `LOOP` that has no `BREAK`.
- **Disposed, but not on every way out:** the `NEW` is at the top level of the code and a `DISPOSE(q)`
  follows at the top level. A `RETURN` between the two gets the comment, unless a `DISPOSE(q)` comes first
  in the same block as that `RETURN`.

A `DO` of a routine that holds `DISPOSE(q)` counts as the dispose, and so does a `DO` of a routine that
itself `DO`es such a routine.

- **A `RETURN` in a routine:** a `RETURN` in a routine leaves the whole procedure, not only the routine. So
  when a `DO` between the `NEW` and the `DISPOSE` runs a routine that has a `RETURN` - or runs a routine that
  `DO`es one that has - that `RETURN` gets the comment, unless a `DISPOSE(q)` comes first in the same block of
  that routine. An `EXIT` is fine: it goes back to the line after the `DO`, and the `DISPOSE` still runs.

      q &= new NameQ
      do LoadNames
      dispose(q)
      ...
    LoadNames ROUTINE
      ! #Possible leak: dispose(q) - q is NEWed in the procedure, and this RETURN in a routine leaves the procedure without disposing it
      if ~records(src) then return.

A routine with a `DATA` section of its own is checked the same way. That data is made afresh each time the
routine runs, so an object given with `NEW` to a reference declared there is lost when the routine is left
without its `DISPOSE`. The routine's `EXIT` and `RETURN` are its ways out, and the end of the routine is its end:

    LoadNames ROUTINE
      DATA
    q   &NameQ
      CODE
      q &= new NameQ
      if ~records(src)
        ! #Possible leak: dispose(q) - q is NEWed above, and this EXIT leaves without disposing it
        exit
      end
      dispose(q)

**The comments**

    ! #Possible leak: dispose(q) - q is NEWed above, and this RETURN leaves without disposing it
    ! #Possible leak: dispose(q) - q is NEWed above, and the procedure ends without disposing it
    ! #Possible leak: dispose(q) - q is NEWed above, and this EXIT leaves without disposing it
    ! #Possible leak: dispose(q) - q is NEWed above, and the routine ends without disposing it
    ! #Possible leak: dispose(q) - q is NEWed in the procedure, and this RETURN in a routine leaves the procedure without disposing it

**Not reported**

- a reference that is a parameter, or is declared `STATIC` or `THREAD`
- an object that may have been handed on, because the procedure may then not be its owner: `y &= q`,
  `return q`, `q` passed to a procedure or a method, or `q &= ` anything in a routine. Using `q` in a routine -
  `q.name`, `records(q)`, `add(q)` - does not hand it on. Passing it to one of the
  language's own procedures, such as `RECORDS`, `FREE`, `GET` or `ADD`, does not count as handing it on,
  unless your program has a procedure of its own of that name - in this file, or in the `MAP` of the program
  module of a `MEMBER` module or a file that `MAP` `INCLUDE`s - which is the one called. When the includes are
  read and a file this file or the program module `INCLUDE`s is not found, `SIZE` and `VAL` may be yours, and count the same
- a `NEW` inside an `IF` or a `LOOP`, and a reference given more than one `NEW`, when the procedure disposes it
  somewhere
- a `RETURN` where the reference holds no object: inside `if q &= NULL`, or after the `ELSE` of `if ~(q &= NULL)`. The
  same holds when the only `NEW` is in one part of an `IF` or `CASE` and the `RETURN` is in a later part, unless a loop
  goes round them
- a procedure with a `GOTO`
- an object created in one method and disposed in another

Group `lint-leak`, on. `--nogroup=lint-leak` turns it off.

#### `UseAfterDispose` - a reference used straight after its `DISPOSE`

`DISPOSE(q)` leaves `q` NULL, so a line after it that uses `q` reads through nothing. The check follows a
reference the procedure declares, from its `DISPOSE` down the block that `DISPOSE` is in, and puts the
comment above the first line that uses it.

    dispose(q)
    ! #Possible bug: q is used here after dispose(q) - a disposed reference is NULL
    n = records(q)

**Not reported**

- `q &= ` anything as a statement, which makes `q` name something again
- a test of `q` against NULL, and a second `DISPOSE(q)`, which does nothing
- a line after the block the `DISPOSE` is in has closed: a `DISPOSE` inside an `IF` says nothing about the
  code after the `IF`
- a line after a `RETURN`, `EXIT`, `BREAK`, `CYCLE` or `GOTO` in that block, after a `DO` or an `INCLUDE` line, or
  after a label
- a reference that is also used in a method of a class declared inside the procedure: such a method can be
  called from anywhere and may give the reference a new object
- in a program's own code: a use after a call of one of your procedures, or in the same statement as one, since any
  procedure can give the program's reference a new object

Group `lint-use-after-dispose`, on. `--nogroup=lint-use-after-dispose` turns it off.

#### `PossibleRowLeak` - a queue freed while its rows still hold something

`FREE(q)` and `DELETE(q)` give back the rows of a queue. They do not give back what the rows point at.
When a procedure fills its own queue with `NEW` objects or with `ANY` values, and nothing in the procedure
releases them, every `FREE(q)` and `DELETE(q)` after that gets a comment showing the line that would put it
right.

    q.txt &= new string(10)
    add(q)
    ! #Possible leak: dispose(q.txt) for each row first - q.txt is NEWed above, and nothing here disposes it before this FREE
    free(q)

**Reported**, for a queue the procedure declares for itself, written as `q QUEUE` with nothing after the
word:

- **A reference field** (`txt &STRING`): the code has `q.txt &= NEW ...` and an `ADD(q)` or `PUT(q)` after
  it, and there is no `DISPOSE(q.txt)` anywhere in the procedure. A field written with a colon, `q:txt`, is the
  same field.
- **An `ANY` field** (`a ANY`): the code gives it a value (`q.a = ...`) and stores the row, and never clears
  that field with the row fetched - `q.a &= NULL` or `CLEAR(q.a)` after a `GET(q ...)`. A `CLEAR(q)` of the
  whole row does not count: it releases nothing the `ANY` holds.

In a program's own code, a queue the program declares is looked at the same way, when nothing else in the file uses it.

**The comments**

    ! #Possible leak: dispose(q.txt) for each row first - q.txt is NEWed above, and nothing here disposes it before this FREE
    ! #Possible leak: q.a &= NULL for each row first - q.a is an ANY given a value above, and nothing here clears it before this FREE

**Not reported**

- a queue declared with `PRE`, built on another type, or declared `STATIC` or `THREAD`
- a queue reached through `SELF`, a parameter or a reference, and a queue with a `GROUP` inside it
- a field given something that is not a `NEW` object (`q.txt &= pS`)
- a field that is copied out (`s &= q.txt`, `return q.txt`) or passed to a procedure or a method
- a queue that is itself passed on, assigned or copied, or used in a routine in any way but
  `DISPOSE(q.txt)`
- a `DELETE(q)` in a procedure that adds more rows than it creates objects: a row added a second time and
  then deleted is moved, not lost
- a procedure with a `GOTO`
- in a program's own code: a `FREE(q)` or `DELETE(q)` with nothing but tidying up after it, since Windows takes
  everything back when the program ends; and a program with an `INCLUDE` line, or with a `MODULE` that is not a
  `.dll` or a `.lib`, since code in another file may release what the rows hold

Group `lint-rowleak`, on. `--nogroup=lint-rowleak` turns it off.

#### `ErrorReadLate` - `ERROR()` or `ERRORCODE()` read too late

Every statement that can post an error sets the error state as it runs. So `ERRORCODE()` and `ERROR()`
tell of the last such statement, which may not be the one you have in mind. To put it right, save the
value first (`err = errorcode()`) and use the saved copy.

    open(Log)
    if errorcode()
      close(Log)
      ! #Possible bug: ERROR() read too late - the CLOSE above has set the error state again since it was tested
      message('Cannot open the log: ' & error())
    end

**Reported**

- **Where it looks:** inside the block of an `IF` whose whole condition is `errorcode()`, `error()`,
  `errorcode() <> 0` or `errorcode() = 5` (any number but 0) - the code that runs because an error was
  posted. A program's own code is read as well.
- **What it reports:** a statement straight in that block that sets the error state again, followed in the
  block by `ERRORCODE()`, `ERROR()`, `ERRORFILE()` or `FILEERRORCODE()`. The comment goes above the line
  that reads it.
- **The statements that set the error state again:** `ADD`, `APPEND`, `PUT`, `DELETE`, `GET`, `NEXT`,
  `PREVIOUS`, `REGET`, `RESET`, `COPY`, `RENAME`, `REMOVE`, `EMPTY`, `PACK`, `BUILD`, `LOCK`, `SORT`,
  `FREE`, `SETPATH`, `RUN`, `LOGOUT`, `HOLD`, `UNLOCK`, `FLUSH`, `STREAM`, `SEND`, `COMMIT`, `ROLLBACK`, a
  store into a property of a file (`Cust{PROP:SQL} = '...'`), and `OPEN`, `SHARE`, `CLOSE` or `CREATE` of a
  file or a `VIEW`.

**Not reported**

- a read that is itself a test - in the condition of an `IF`, `ELSIF`, `CASE`, `LOOP`, `WHILE`, `UNTIL` or
  `ASSERT`. `rollback` then `if errorcode()` is a test of the `ROLLBACK`, and correct
- the very next statement, when it keeps the value and does nothing else with it: `add(Cust)` then
  `rc = errorcode()`, or `return errorcode()`. That keeps the result of the `ADD`, which is what such a
  line is for. After a statement that tidies up - `CLOSE`, `ROLLBACK`, `COMMIT`, `UNLOCK`, `FLUSH` or `FREE` - such a line is
  still reported, because the code wanted there is nearly always the earlier one
- a line that keeps the code straight after a `DO`, or after a call of one of your procedures, as in `do SaveIt` then
  `rc = errorcode()`: it keeps the result of that call
- a read that comes before the statement
- a statement inside an inner `IF`, `CASE` or `LOOP`, which may not have run
- a read inside an inner block, after a statement of that block that sets the error state: it tells of that statement
- a block that uses `PUSHERRORS` or `POPERRORS`, or holds a `GOTO` or a label
- `if ~errorcode()`, `if errorcode() = 0` and the `ELSE` side, where no error is being handled
- a test with a second half, such as `if errorcode() or force`
- a method, or one of the program's own procedures, with the same name as one of the statements - its code
  here, or only its prototype in a `MAP`, its code in another module
- `OPEN` or `CLOSE` of a window or a report the procedure declares
- `OPEN` or `CLOSE` of a window or a report that a file the module `INCLUDE`s declares, when the included files
  are read
- `OPEN` or `CLOSE` of a name the file does not declare, when the module or the program's main module
  `INCLUDE`s a file that is not read: the name may be a window declared there. A name the program's main
  module declares a `FILE` is reported all the same
- `OPEN` or `CLOSE` of a window or a report the program's main module declares, or of a variable there
  that refers to one, such as `Splash &WINDOW`. A variable that refers to a file, `&FILE`, is reported
- `OPEN` or `CLOSE` of a name the program's main module declares only inside a `COMPILE` or `OMIT` block: it
  may be a window or a report
- `OPEN` or `CLOSE` of a name the file does not declare, when the program's main module that the file names
  is not found: the name cannot be looked up, and it may be a window
- a procedure with an `INCLUDE` in its code
- a file with a procedure of its own called `ERRORCODE`, `ERROR`, `ERRORFILE` or `FILEERRORCODE`

Group `lint-errorcode`, on. `--nogroup=lint-errorcode` turns it off.

#### `PossibleOpenPair` - something opened and not closed on a way out

A procedure opens something, closes it further down, and has a `RETURN` between the two that leaves it
open. The comment begins with the line that would put it right.

    logout(1, Cust)
    add(Cust)
    if errorcode()
      ! #Possible bug: rollback - the LOGOUT above is still open, and this RETURN leaves without COMMIT or ROLLBACK
      return 0
    end
    commit

**The four pairs**

- `LOGOUT(...)` is closed by `COMMIT` or `ROLLBACK`
- `SETCURSOR(something)` is closed by `SETCURSOR()`, or by `SETCURSOR` with no brackets
- `LOCK(file)` is closed by `UNLOCK(file)` or `CLOSE(file)`
- `OPEN(file)` or `SHARE(file)` is closed by `CLOSE(file)`

**Reported:** the opening line stands at the top level of the procedure's code - inside no `IF`, `CASE`,
`LOOP`, `EXECUTE` or `ACCEPT`, so it always runs - its closing line stands at the top level further down,
and a `RETURN` between the two leaves with nothing closing it first. The comment goes above that `RETURN`
and begins `rollback`, `setcursor()`, `unlock(Cust)` or `close(Cust)`.

In a program's own code only `LOGOUT` is reported. A `RETURN` there ends the program, and Clarion then closes every
file and window.

**Not reported**

- a `RETURN` with the closing line written before it, in the same block or in a block around it
  (`rollback` then `return`). It must be in the same part of that block: a `CLOSE` written above an `ELSE`,
  `ELSIF`, `OF` or `OROF` does not run on the way to a `RETURN` below it, so that `RETURN` is still reported
- a `RETURN` that answers the failure of the opening line itself: the line straight after `LOGOUT`, `LOCK`
  or `OPEN` is `if errorcode() then return.`, and there is nothing to close. The same holds when that line
  is `case errorcode()`, and when the code is saved first and the saved copy is tested, as in
  `rc = errorcode()` followed by `if rc then return.` A `RETURN` after the `ELSE` or an `ELSIF` of
  `if errorcode()`, or of `if rc`, runs when the opening line worked, and is reported. The test answers only for the
  line it follows: when a `LOGOUT` is still open and the `OPEN` after it fails, the `RETURN` is reported for the
  `LOGOUT`
- a `RETURN` with anything before it that could have closed the pair out of sight: a `DO`, a method, a
  procedure of the program, or a name the file does not declare as data. `BIND` and `UNBIND` close
  nothing and do not count
- a pair with no closing line at the top level - a procedure that opens a file and leaves it open on
  purpose
- a pair opened twice, or opened inside a condition
- a window, a report or a view the procedure declares: a `RETURN` closes those by itself
- a file that is a parameter or a reference
- a `RETURN` in a routine
- a procedure with a `GOTO`, with a class of its own, or with an `INCLUDE` in its code
- a program with a procedure of its own named like the opening or the closing line - `Open`, `Close`,
  `Logout`, `Commit` and so on - which is then the one called

Group `lint-pairs`, on. `--nogroup=lint-pairs` turns it off.

#### `UncalledProc` - a procedure that is declared and never called

A note, not a bug. It reads the prototypes that no other file can reach - those in the `MAP` of a
procedure, and those marked `PRIVATE` - and looks for each name in the rest of the file. When the name
stands nowhere else, the prototype gets a note above it.

    Totals  procedure
              map
                ! #Note: OldTotal is not called anywhere in this file - check whether it is still needed
                OldTotal(long pCount),long
              end

**The comments**

    ! #Note: OldTotal is not called anywhere in this file - check whether it is still needed
    ! #Note: OldTotal is not written or called anywhere in this file - check whether it is still needed

The second is written when the file has no `OldTotal PROCEDURE` either.

**What counts as a use:** the name anywhere else in the file - a call, the name passed to another
procedure, `ADDRESS(OldTotal)`, or the name in a string such as `BIND('OldTotal', ...)`. A call
written on the first parameter, `st.OldTotal(5)` or `st.OldTotal`, counts too. A procedure that
only calls itself counts as used.

**Not reported**

- any other prototype in the `MAP` of a `PROGRAM` or of a `MEMBER` module. Another source file may declare
  the same procedure and call it, and a program built as a DLL offers its procedures to other programs
  through an export list that is not in the source file
- a prototype inside a `MODULE`, whose procedures belong to another file or a library
- a name with two prototypes
- a prototype with `NAME`, `EXPORT`, `DLL` or `TYPE`
- a file that has an `INCLUDE` of a `.clw` file, or any `INCLUDE` after its first `CODE` statement, since
  the calls may be in the included file

Group `lint-uncalled-proc`, on. `--nogroup=lint-uncalled-proc` turns it off.

#### `ShadowedName` - a local variable with the name of something else

A procedure declares a local variable whose name is already taken by something outside it. The compiler
uses the local every time and says nothing, so code written with the other one in mind runs and gives the
wrong answer. The comment goes above the local's declaration.

    count   long

    Tally   procedure
    ! #Possible bug: count is also declared outside the procedures of this file - this procedure uses its own
    count     long
      code
      count += 1

**Reported**

- **The name is the file's too:** a procedure or a method declares a local with the name of a variable, an
  equate or a structure that the same file declares outside every procedure, and the code of the procedure
  uses the name. Inside that procedure the name always means the local.
- **The name is a field of `SELF`:** a method declares a local with the name of a field of its own class,
  never writes `SELF.name`, and uses the local one way only - it is read and never given a value, or given
  a value and never read. A local that is both set and read is doing a job of its own and is left alone.

**The comments**

    ! #Possible bug: count is also declared outside the procedures of this file - this procedure uses its own
    ! #Possible bug: total is never given a value in this method - SELF.total may have been meant
    ! #Possible bug: total is set and never read in this method - SELF.total may have been meant

**Not reported**

- a parameter, a local the code never names, and the data of a routine
- a class whose declaration was not read
- for a field of `SELF` only: a local that is passed to a call, which may fill it; a local of which only a
  part is used (`name.x`, `name[i]`); a local whose declaration gives it a value, as `LONG(5)`, `STRING('abc')`
  and `STRING(kName)` do, where `kName` is an `EQUATE` of a text or is not declared in this file; a reference; a local
  with `STATIC`, `THREAD`, `OVER` or `DIM`; a local that a window or report of the method shows or fills
  (`USE(name)`); a local that another local is declared `OVER`; and a local that a reference is pointed at
  (`r &= name`), since the value can then arrive through the reference

Group `lint-shadowed-name`, on. `--nogroup=lint-shadowed-name` turns it off.

#### `LeftInDebug` - `STOP`, `MESSAGE` and debug lines

A list of what is often left in by accident after a debugging session, so it can be looked over before a
release. It is a list, not a judgement: a `MESSAGE` is often meant.

    ! #Note: STOP is called here - check that it is meant to stay in
    stop('got here')

**Reported**

- **`STOP`:** a statement that begins with `STOP`, with or without brackets.
- **`MESSAGE`:** a statement that begins with `MESSAGE(...)` - a box shown and its answer not used. It
  gets the same note, with `MESSAGE` in it.
- **A debug line:** a line whose first character is a `?` standing alone, such as `? assert(n > 0)`. It
  runs in debug builds only. A `?` further in, as in `  ?{PROP:Text} = 'A'`, is the control that has the
  focus: that line runs in every build and gets no note.
- **A `?` with a tab after it:** a `?` in column 1 with a tab after it, not a blank, is a label to the
  compiler, so the line runs in every build - which is seldom what was meant. It gets a note of its own, and
  a `STOP` or `MESSAGE` on the line gets its note as well. A `?` with nothing after it, a tab or not, gets none.

Each line gets one note, but a line that begins with a `?` and a tab can get two. A debug line gets the
debug note whatever it calls, and a line with several calls gets the note of the first. The code of every
procedure and method, their routines, and a program's main code are read.

**The comments**

    ! #Note: STOP is called here - check that it is meant to stay in
    ! #Note: a debug line - the ? in column 1 means it runs in debug builds only
    ! #Note: a ? with a TAB after it is a label - this line runs in every build; the debug mark is a ? with a blank after it

**Not reported**

- a `MESSAGE` whose answer is used, as in `if message(...) = button:yes`
- a method called `Stop` or `Message`, such as `log.Message(...)`
- the words inside a string, and a longer name such as `stopNow`
- anything in a file that has a procedure of its own called `STOP` or `MESSAGE`

Group `lint-left-in`, off. `--group=lint-left-in` turns it on.

#### `RoutineReturns` - a `RETURN` inside a `ROUTINE`

A routine is left with `EXIT`. A `RETURN` there ends the whole procedure the routine belongs to, and
whatever follows the `DO` is skipped. That is sometimes meant and often a surprise.

    Tidy  routine
      if ~records(q)
        ! #Note: this RETURN is inside a ROUTINE - it leaves the whole procedure, not only the routine
        return
      end

Every routine of a procedure, a method or a program's own code is read. In a routine of a program's own code `RETURN`
ends the program, and the note says so: `it ends the program, not only the routine`. A statement gets one note however many `RETURN`s it
holds (`if n then return 1 else return 0.`), and a statement written over several lines gets it above its
first line.

**Not reported**

- a `RETURN` in the procedure's own code, and an `EXIT`
- the word inside a string, and a longer name such as `returnCode`

Group `lint-routine-returns`, off. `--group=lint-routine-returns` turns it on.

#### `ExecuteRange` - an `EXECUTE` that runs nothing

`EXECUTE n` runs its first statement when `n` is 1, its second when `n` is 2, and so on. When `n` is 0,
negative, or past the last statement, the `ELSE` runs - and with no `ELSE`, nothing runs and nothing says
so. The check looks at an `EXECUTE` with no `ELSE`, in two shapes where a number out of range can be seen.

    ! #Possible bug: EXECUTE is given a remainder, which is 0 for every exact multiple - nothing runs for 0, and there is no ELSE
    execute n % 3
      do First
      do Second
      do Third
    end

**Reported**

- **A remainder:** the number is `a % b` and nothing else. A remainder is 0 whenever `a` is an exact
  multiple of `b`, and nothing runs for 0. It also stops one short of `b`, so an `EXECUTE` with `b`
  statements never runs its last one. `a % b + 1` counts from 1.
- **A loop counter:** the number is the counter of the `LOOP` the `EXECUTE` stands directly in, written
  with whole numbers at both ends - `loop i = 0 to 3`, `loop i = 1 to 5` - and those ends reach below 1 or
  past the last statement. The counter has to be a whole-number variable of the procedure, and nothing
  between the `LOOP` and the `EXECUTE` may name it, leave the loop, or be an `INCLUDE` line, whose code
  is not read. When only the top end is out of range, nothing in the loop may store into the counter,
  hand it to a call, or leave the loop early with `BREAK`, `RETURN`, `EXIT`, `GOTO` or `DO`, and the
  loop may hold no `INCLUDE` line.

**The comments**

    ! #Possible bug: EXECUTE is given a remainder, which is 0 for every exact multiple - nothing runs for 0, and there is no ELSE
    ! #Possible bug: EXECUTE i has no ELSE, and its LOOP counts i from 0 to 3 - nothing runs for a value outside 1 to 3

**Not reported**

- any other number - a plain variable, a sum, or a call such as `POPUP` or `CHOICE`, where doing nothing
  for 0 is what is wanted
- an `EXECUTE` with an `ELSE`
- an `EXECUTE` written on a single line, or one whose statements hold a `;`, a label, a `?` line or a
  `COMPILE` or `OMIT`, where the statements cannot be counted for sure
- a `LOOP` with `BY`, or with a name as an end
- an `EXECUTE` inside an `IF` or another block in the loop

Group `lint-execute-range`, on. `--nogroup=lint-execute-range` turns it off.

#### `PaddedString` - a fixed STRING used with its padding

A variable declared `name STRING(20)` always holds 20 characters. A shorter text is padded with spaces.
Two uses of such a variable are reported: joining it into a file name or a path, and using its `LEN` as a
test.

    ! #Possible bug: name is joined with its padding - name is a fixed STRING, so its trailing spaces go in front of the text that follows. CLIP it first
    file = name & '.txt'

**Reported**, for a variable the file declares as `name STRING(n)` with `n` written as a number of 2 or
more:

- **Joined into a file name or a path:** the name is followed by `&` and a text in quotes that begins with
  a point and a letter, as in `file = name & '.txt'`, or with a backslash, as in
  `'C:\' & dir & '\' & file`. The spaces land in the middle of the file name or the path. Write
  `clip(name) & '.txt'`.
- **`LEN` used as a test:** `if len(name)`, `if ~len(name)`, `len(name) = 0`, `len(name) > 0`. `LEN`
  answers 20 whatever the text is, so the test never changes. Write `len(clip(name))`, or simply
  `if name`.

The comment goes above the statement - above its first line when it runs over several - and one comment
of each kind is left for one line.

**The comments**

    ! #Possible bug: name is joined with its padding - name is a fixed STRING, so its trailing spaces go in front of the text that follows. CLIP it first
    ! #Possible bug: LEN of name is always 20, so this test always goes the same way - name is a fixed STRING, padded with spaces. CLIP it first for the length of its text

**Not reported**

- a join with any other text, as in `name & ' ' & city`, `hh & ':' & mm` or `code & '00'`, where the
  STRING may be full or a column is being laid out
- a name at the end of the join, where the padding falls at the end
- a `STRING(1)`, a slice such as `name[1 : 3]`, an array, a `CSTRING`, a `PSTRING`, a `&STRING`, and a
  StringTheory
- `len(name)` used as a number, as in `s[2 : len(s)]` or `loop i = 1 to len(s)`, which mean the declared
  size and work
- a parameter, whose size is the caller's; a field of a group or a queue; and a size written as a name,
  `STRING(MaxLen)`

`--fix=lint-padded-string` writes the fix instead of the comment: `clip(name) & '.txt'`, and `len(clip(name))`.

Group `lint-padded-string`, on. `--nogroup=lint-padded-string` turns it off.

#### `PictureWidth` - a control whose picture is not the size of its field

A field is often made longer - in the dictionary or in its declaration - and a window that edits it is
missed. An `ENTRY`, `COMBO` or `SPIN` whose picture is not the size of the field in its `USE` is
reported.

    ! #Possible bug: ENTRY(@s20) takes 20 characters, and CUS:Name holds 40 - a longer value is not shown whole, and is cut to 20 when it is edited
    ENTRY(@s20),AT(60,20,80,10),USE(CUS:Name)

**Reported**, for a control that begins with `ENTRY`, `COMBO` or `SPIN`, has a string picture `@sN`, and
whose `USE` names a variable or a field the file declares as `STRING(n)`, `CSTRING(n)` or `PSTRING(n)` - by
its own name, with its prefix (`CUS:Name`), or through its group (`Cust.Name`, `Rec.Addr.City`):

- **The picture is shorter than the field.** A longer value cannot be seen whole, and once it is edited it
  is saved cut short.
- **The picture is longer than the field.** What is typed past the end of the field is lost.

A `STRING(n)` holds `n` characters; a `CSTRING(n)` and a `PSTRING(n)` hold `n - 1`, so `ENTRY(@s20)` on a
`CSTRING(21)` fits. The comment goes above the control - above its first line when it runs over several.

A control uses the variable that is declared above its window. When a procedure declares a variable below the
window under a name that is also declared outside the procedure - in the module or in the program - the control
uses that outer variable, and that is the one whose size is read.

**Number pictures.** An `@n` picture on a field declared `DECIMAL(p,s)` or `PDECIMAL(p,s)` is read too. Such a
field holds `p - s` digits before the point and `s` after it, so `DECIMAL(7,2)` holds 5 and 2. The picture's size
counts every character it shows: `@n8.2` shows 5 digits before the point (8, less 3 for the point and two places).
A minus sign takes one more (`@n-9.2` also shows 5), and a sign in brackets two (`@n(10.2)`). The grouping commas
need no room: they are left out when the number does not fit with them.

- **Fewer digits before the point than the field holds.** A larger value is shown as `#####`.
- **More digits before the point than the field keeps.** A larger value can be typed, and it is saved with its first
  digits lost. A `DECIMAL` keeps `p` rounded up to an odd number of digits, so `DECIMAL(2,2)` keeps one digit
  before the point and `@n4.2` fits it, and `DECIMAL(4,2)` keeps three. A picture with room for the grouping commas as well - one more digit for every three, as the dictionary gives one, so `@n-10.2` on a `DECIMAL(7,2)` - is not reported.
- **Fewer decimal places.** The value is shown rounded, and saved rounded once it is edited.
- **More decimal places.** What is typed past the field's places is rounded off when it is saved.

Other number types - `LONG`, `SHORT`, `REAL` and the rest - declare no length, so their pictures are left alone.

**Date and time pictures.** Clarion keeps a date as a number - a count of days, five digits for any date from
1828 to 2074 - and a time as a number too: hundredths of a second since midnight, up to seven digits. An
`ENTRY`, `COMBO` or `SPIN` with an `@d` or `@t` picture puts that number into the field in its `USE`. When the
field is a `STRING(n)`, `CSTRING(n)` or `PSTRING(n)` that holds fewer than 5 characters for a date, or fewer
than 7 for a time, the number is cut short, and a different date or time comes back from it.

    ! #Possible bug: ENTRY(@d2) keeps a date as a number of 5 digits, and Due holds 4 - the number is cut short, and another date is read back
    ENTRY(@d2),AT(60,44,80,10),USE(Due)

A `LONG`, a `DATE` or a `TIME` field holds the number whole and is never reported.

In a program made of several modules, a window usually sits in a `MEMBER('MyApp')` module while the files and
global variables are declared in the program's main module. A field the module does not declare is then looked
for in `MyApp.clw`, in the same folder. Each report says which file was read, or that it was not found - then the
fields it declares are not checked. A variable the module declares itself is always the one used.

**In a template export (`.txa`)** the windows and the Data pads are read too, and what is found is listed in the
report: see [What the analyses do differently on a `.txa`](README.md#what-the-analyses-do-differently-on-a-txa).

**The comments**

    ! #Possible bug: ENTRY(@s20) takes 20 characters, and Name holds 40 - a longer value is not shown whole, and is cut to 20 when it is edited
    ! #Possible bug: ENTRY(@s30) takes 30 characters, and City holds 20 - what is typed past 20 is lost
    ! #Possible bug: ENTRY(@n7.2) shows 4 digits before the point, and Amount holds 5 - a larger value is shown as #####
    ! #Possible bug: ENTRY(@n8.1) shows 1 decimal place, and Amount holds 2 - the value is shown rounded, and is saved rounded when it is edited
    ! #Possible bug: ENTRY(@d2) keeps a date as a number of 5 digits, and Due holds 4 - the number is cut short, and another date is read back
    ! #Possible bug: ENTRY(@t4) keeps a time as a number of up to 7 digits, and Start holds 6 - the number is cut short, and another time is read back

**Not reported**

- a control with `READONLY`, a `STRING` and a `LIST` - they only show the field (see `PictureDisplay` below)
- a picture that is not `@s`, `@n`, `@d` or `@t` - `@p`, `@k`, `@e` - and an `@n` with a currency sign or
  a grouping mark of its own in it
- an `@n` on a field that is not a `DECIMAL` or a `PDECIMAL`
- a `USE` of a field equate only (`USE(?Name)`), or of an element of an array
- a field neither the file nor the program's main module declares; a field declared `LIKE` another; a size
  written as a name
- `@s255` on a longer field: 255 is the widest string picture Clarion compiles, so nothing wider can be
  written

`--fix=lint-picture-width` writes the fix instead of the comment: the `@s` picture takes the field's size
(`@s255` for a longer field).

Group `lint-picture-width`, on. `--nogroup=lint-picture-width` turns it off.

#### `PictureDisplay` - a control that shows less of its field than it holds

A `STRING` on a window or a report, or a `READONLY` entry, whose picture is shorter than the field in its
`USE`, shows the value cut off - a string cut short, or a number shown as `#####` or rounded. That is often meant - a narrow column that shows the start of
a long note - so this one is off unless you ask for it.

    ! #Note: STRING(@s20) shows 20 characters of Note, which holds 200
    STRING(@s20),AT(4,88),USE(Note)

Read the same way as `PictureWidth`. A picture longer than the field is not reported: it shows the whole
value.

**List columns.** A `LIST` - and a `COMBO` with a list - shows the fields of the queue named in its `FROM`,
one column for each picture in its `FORMAT`. A column whose picture is shorter than the queue field it shows
gets the same note, above the list:

    ! #Note: LIST column @s20 shows 20 characters of Name, which holds 40
    LIST,AT(4,4,200,80),USE(?List),FROM(NameQ),FORMAT('80L(2)|M~Name~@s20@60R(2)|M~Amount~@n-10.2@')

The columns take the fields of the queue in order. In the queue, a column with colours (`*`) is followed by
four colour fields, and a column with an icon (`I` or `J`), a tree level (`T`), a style (`Y`) or a tip (`P`)
by one more field for each; a field number (`#3#`) goes to that field. A queue field declared `LIKE` another
field has that field's size - also when the other field is declared in the program's main module. A list whose
`FROM` names one field of a queue - `FROM(Q:Name)` or `FROM(NameQ.Name)` - shows that field alone, and its first
column is read against it.

A list gets no note at all when it cannot be told for certain which field each column shows:

- its `FORMAT` is not text in quotes - pieces joined with `&` are read, a name or a call is not
- its `FORMAT` holds a default tip (`Q`), or anything else the Clarion Language Reference does not describe
- its `FROM` is not a `QUEUE` declared in the same file or, in a `MEMBER` module, in the program module; or it
  names one field of a queue that is not declared in the same file; or the queue is built on another one
  (`QUEUE(Other)`)
- its `FROM` queue is declared twice, in the two halves of a `COMPILE` and an `OMIT`: which one is built is not known
- it has more columns than the queue has fields
- it is in a `REPORT` and has colours, an icon, a tree level, a style or a tip

A column is also left alone when, in the queue, its field comes after a `GROUP`, an array or a reference.

The list is read as the window declares it. A program that changes it while it runs - `PROP:Format`, `PROP:From`,
or a column's icon or colours set with `PROPLIST:` - may show other fields than the note names.

Group `lint-picture-display`, **off**. `--group=lint-picture-display` turns it on.

#### `PictureSign` - a number shown with no sign

An `@n` picture with no `-` and no brackets shows a negative number without its minus: -1234.50 is shown as
`1,234.50`. On a `DECIMAL` or `PDECIMAL` field, which can hold a negative value, that is noted. Many amounts are
never negative, so this one is off unless you ask for it.

    ! #Note: ENTRY(@n9.2) has no sign, and Amount can be negative - a negative value is shown without its minus
    ENTRY(@n9.2),AT(60,20,80,10),USE(Amount)

Read the same way as `PictureWidth`, on an `ENTRY`, `COMBO`, `SPIN` or `STRING`, and in the columns of a `LIST`
(see `PictureDisplay` above for how a list is read). In a `.txa` the windows are read too, as for `PictureWidth`.

Group `lint-picture-sign`, **off**. `--group=lint-picture-sign` turns it on.

#### `ImplicitVars` - an implicit variable that is only read, or only set

A name that ends in `#`, `$` or `"` is a variable Clarion makes where it is first used: `#` a `LONG`, `$` a `REAL`,
`"` a `STRING(32)`. It cannot be declared, so a mistyped one is simply a new variable, and the compiler says
nothing. A mistyped name shows up in how it is used: the procedure reads it and never sets it, so it is always 0
or blank, or sets it and never reads it.

    ! #Possible bug: Totl# is read but never set here - it is not declared, so it is a new LONG that is always 0: a mistyped name?
    if Totl# > 100

A procedure, its routines and the methods of a class it declares share their implicit variables, so they are
counted together. A name passed to a
procedure counts as both read and set, since the procedure may set it. An implicit variable that is set and read,
such as the counter in `loop i# = 1 to 10`, is not reported. Nor is a name that only takes the answer of a call,
`rc# = Store(1)`, which is there so that a function can be called as a statement. Nor is one used in the program's or the module's own data, such as
the `USE` of a global window: it is the whole program's, set in one procedure and read in another. Nothing is said
about a procedure whose code `INCLUDE`s a file, which may set or read the variable where it cannot be seen.

Group `lint-implicit`, on. `--nogroup=lint-implicit` turns it off.

#### `ImplicitVarsAll` - every implicit variable

For code that is to have none: every implicit variable gets a note where it is first used in each procedure.

    ! #Note: i# is not declared - Clarion makes a new LONG for it here

Group `lint-implicit-all`, **off**. `--group=lint-implicit-all` turns it on.

#### `UntestedWrite` - a file statement whose failure is never tested

`ADD`, `PUT`, `DELETE`, `APPEND`, `OPEN`, `CREATE`, `COPY`, `RENAME`, `REMOVE` and `LOCK` say that they failed
only through `ERRORCODE()`: a duplicate key, a full disk, a file another program holds. Code that does not ask
carries on as if it worked.

    ! #Possible bug: add(Customer) is not tested - if it fails, the record is not added, and nothing says so
    add(Customer)

**Reported:** one of those statements on a `FILE` - declared in the file, or in the program's main module - when
the next statement does not read `ERRORCODE()`, `ERROR()`, `ERRORFILE()`, `FILEERRORCODE()` or `FILEERROR()`. A call
on the next line to a procedure or `ROUTINE` of the program that reads one of them counts as the test, and so
does a call to a procedure whose code is in another file, whose test cannot be seen. A method counts when its
code is in the same source file and reads one of them, `Errs.Failed('Customer')`, and when its code is not in the
file at all, `GlobalErrors.ThrowFile('Customer')` - but not a method of a StringTheory object, which never reads
the error of a file. The method that counts is the one the object's own class has, or takes from its parent, not one
of the same name in another class. A `DO` of a `ROUTINE` that is not in the file counts too: it is in an `INCLUDE`d
file, where its test cannot be seen. When the code of the procedure, method or `ROUTINE` called is in the file and
reads none of them, what it does first counts: a call there that is a test, as above, or an `INCLUDE` line, up to four calls
deep. There a call of code that is not in the file does not count. Such a call counts in a
condition too: `if Failed() then`, or `until Failed()` closing a loop. When the
statement is the last in an `IF` or `CASE` arm, the test may come after the `END`: one test there
reads the error of whichever arm ran. An `EXECUTE` runs one of its statements, so for each of them the test
may come after the `END` of the `EXECUTE`. When the statement is the last in a `LOOP`, a test after the loop does
not count, since it reads only the last pass. What counts there is a test on the loop's own line, such as
`loop until errorcode()`, or, in a `LOOP` written as that word alone, a test that is the loop's first statement
(`if errorcode() then break.`). When `BREAK` comes straight after the statement, the test may be the first
statement after the loop. When `CYCLE` comes straight after it, the test may be on the loop's own line, or be the
loop's first statement.

**Not reported:** `ADD` and `PUT` on a `QUEUE`; a method of the same name, such as `Access:Customer.Insert()`.
Nor is a statement that is the last in its `ROUTINE` or its procedure, or has a `RETURN` or an `EXIT` straight
after it: the test may stand after the `DO` or the call, in code the tool does not follow from here. The last
statement of the program's own code is still reported. Nor is a statement with an `INCLUDE` line straight after
it: the test may be in the included file. A debug line - one that begins with a `?` in column 1, which
only a debug build has - between the statement and its test is passed over. A test on a debug line does
not count: a release build does not have that line, so the statement is not tested there, and it is reported
unless an ordinary line after it makes the test as well. Only a statement that is itself on a debug line can
have its test on one. A `LOOP` closed by `UNTIL` or
`WHILE` is read like one closed by `END`: a test on the closing line counts, and so does a test that begins the
loop. On its last pass such a loop ends at that line, so a test that begins the loop counts only when the
statement after the loop is a test too.

Group `lint-untested-write`, on. `--nogroup=lint-untested-write` turns it off.

#### `StringZero` - a string compared with the number 0

When one side of a comparison is a number, Clarion compares as numbers, and text with no digits counts as 0. So
`if Code = 0`, with `Code` a `STRING`, is true for a blank `Code` - and for `'ABC'` as well.

    ! #Possible bug: Code is a STRING compared with the number 0 - the compare is numeric, so a blank, or any text with no digits such as 'ABC', equals 0
    if Code = 0

Write `if Code = '0'` to test for the text, or `if ~Code` to test for a blank.

**Reported:** a variable or field declared `STRING`, `CSTRING` or `PSTRING` compared with `0` by `=`, `<>`, `<`,
`>`, `<=` or `>=`. **Not reported:** a store (`Code = 0`), a piece of the string (`Code[1] = 0`), a call
(`val(Code) = 0`), a string that is part of a sum (`Code + n = 0`), a string joined to another
(`Code & Suffix = 0`), a compare with a property of the window (`Code = 0{PROP:Text}`), or a compare with any other
number. A string used as a true/false flag is `StringAsFlag`'s.
Nor a `STRING` declared with a number picture, such as `Amount STRING(@n10.2)`: it holds the text of a number, and
`if Amount = 0` is the numeric test it looks like.

Code that has just checked a string holds only digits compares it with 0 on purpose, so this one is off.

Group `lint-string-zero`, **off**. `--group=lint-string-zero` turns it on.

#### `UnusedParam` - a parameter the procedure never uses

    ! #Note: pCopies is never used in PrintInvoice
    PrintInvoice PROCEDURE(LONG pId, BYTE pCopies)

Often a feature left half done. Often meant too: a procedure passed to something else as a callback takes
parameters it does not need. A method is not read, since the class it overrides sets its parameters. A name used
as the start of a dotted name, `pRec.Name`, is a use. Nor is a procedure that declares a class of its own: the
class's methods can read the procedure's parameters. Nor is a procedure that `INCLUDE`s a file: the included
lines can use them.

Group `lint-unused-param`, **off**. `--group=lint-unused-param` turns it on.

#### `SmallerScope` - a variable that could be declared where it is used

    ! #Note: Total is used only in PrintInvoice - it could be a local of PrintInvoice, STATIC to keep its value between calls
    Total     LONG

    ! #Note: i is used only in the routine AddLine - it could be declared in the DATA of AddLine
    i         LONG

A global - in the data of the program, or of a module - that one procedure or method uses, and nothing else does.
A `STATIC` local keeps its value from one call to the next, as the global does, so the note says `STATIC` (for a
`THREAD` global, `STATIC,THREAD`). An `EQUATE` holds no value, so it gets no note. Nor does a global that the export
list beside the program names (`Main.exp` beside `Main.clw`): other programs use it.

The program's data is used in its other modules too, so they are read, from the program's folder: each module a
`MAP` names - `MODULE('Sales.clw')`, or `MODULE('Sales')`, which means `Sales.clw` - each module that the `MAP` of
one of those names, and each module that a `CLASS` names with `MODULE`, where its methods are written. A file
that the data `INCLUDE`s from the program's folder - `Tally.inc`, or `inc\Tally.inc` from the folder `inc` in
it, wherever you run the tool from - is read for its `CLASS`es too, and for the names it uses: a global that a
`FILE`, a `LIKE` or a window in it names gets no note. So is a file that it `INCLUDE`s. One from another folder is
taken to be a library's. A `MODULE` with no extension and no such file is a library, and is passed over.

Nothing is said about a global when a module named with `.clw` is not found, when the program's `MAP` `INCLUDE`s
a file, or when the file `INCLUDE`s a `.clw` file or a file in its code - in a `MEMBER` module, about its own
data the same. A run over one `MEMBER` module says nothing about the program's data, which is not in it.

A local of a procedure that one of its routines uses, and nothing else in the procedure does. A routine's `DATA`
starts again on every `DO`, so the note is written only when the routine gives the variable a value before anything
reads it: its first mention in the routine is `i = ...`, from a value that does not read `i`, outside any `IF`,
`LOOP` or `CASE`, in a routine with no `GOTO`. Nor is a note written when the routine can be started again while it
runs - a `DO` of it inside itself, or inside a routine it `DO`es: each of those runs would have its own copy of a
variable in the routine's `DATA`, where they all share the procedure's.
Only a variable of a plain type, such as `LONG` or `STRING(20)`, with
no starting value and none of `STATIC`, `THREAD`, `OVER` and `DIM`; not handed whole to a procedure of yours or to
a method, which may keep its address - even one named like a procedure of Clarion's, such as `w.Set(total)` - nor
to `BIND`, `ADDRESS()` or `&=`; not an `ANY` the routine points at another variable with `a &= x`, since on the
next `DO` its first `a = 5` writes `x`, where an `ANY` in the routine's `DATA` would hold the 5 itself; in a
procedure that `INCLUDE`s no file and declares no
class of its own.

Only a note: nothing is moved. A variable is often where it is on purpose, so this one is off.

Group `lint-smaller-scope`, **off**. `--group=lint-smaller-scope` turns it on.

#### `AutoCheck` and calls that fill an argument

When a local that has not been set yet is passed to a procedure that takes it by address (`*LONG`, `*STRING`
and so on), `AutoCheck` has to know whether that procedure reads the value first. It looks at the procedure's
code when that is in the same file. When it is not - a procedure in a library, a method of StringTheory, a
procedure in another source file - `AutoCheck` cannot see what happens, so it takes the careful view: the call
may read the variable, `,AUTO` is taken off, and the variable starts at zero.

Some procedures only ever fill such an argument: they set it and never look at what was there before. For
these a call does not count as a read:

| Procedure or method | Arguments it fills |
|---|---|
| `GETFONT` | 2 to 6 |
| `NOTIFICATION` | 1 to 3 |
| `DRAGID`, `DROPID` | 1 and 2 |
| `GETREG` | 4 |
| StringTheory's `Utf8To16`, `Utf16To8`, `AnsiToUtf16`, `Utf16ToAnsi`, `Utf8ToAnsi`, `AnsiToUtf8`, `apiUtf8ToAnsi`, `apiAnsiToUtf8`, `Utf16ToUtf8Char`, `LongDivision` and `FromBytes` | 2 |
| StringTheory's `GetBytes` | 1 |
| StringFormat's `Week` | 2 to 4 |
| StringDeformat's `DeformatDateWorker` | 3 to 5 |

The StringTheory entries come from the code of StringTheory 3.90. `FindBetween`, `FindMatch` and `FindWord` are
not on the list: they read the start position you pass before they change it. A procedure of your own with the
same name as one of the Clarion procedures above is not covered.

A call on the list settles nothing either way: the declaration stays as you wrote it. That holds for a procedure
of yours that calls one of them, too - it is not counted as setting the argument afterwards.

To add your own, name them on the `AutoCheck` line with `FILLS(...)`. Each entry is a procedure's name, or a
class and a method joined by a dot, followed by the positions of the arguments it fills, counted from 1, in
brackets, apart by commas - write each position, as in `GetMyPos(2, 3, 4)`. Case does not matter:

```
BUILTIN AutoCheck, NOTE('no AUTO: may be read before it is set'), FILLS(GetMyPos(2, 3) MyFile.ReadLen(1))
```

If the text in `FILLS(...)` is not in this form, the run stops before any file is read, and the message names
the line. Two positions must have a comma between them: `GetMyPos(2 3)` stops the run.

Add a name only when every procedure of that name fills that argument without reading it first. When the
procedure's code is in the file being changed, its code decides and the list is not used. A method is matched
by the class that declares it, so a class derived from that one is covered too. A method marked `VIRTUAL` can be
replaced by a class derived from its own, so its code in the file is not necessarily the code that runs: unless
the list names it, such a call counts as a read. A derived class whose own version of a listed method is in a
file the run does not read is still covered by the list - list a method only when that holds for its versions too.

#### `AutoCheck, LINT` - an `,AUTO` variable that may be read before it is set

On an ordinary run `AutoCheck` takes `,AUTO` off such a variable, so that it starts at zero again. The `lint`
style changes no code, so there it is pointed out instead:

    ! #Possible bug: total is AUTO and may be read before it is set - it then starts with whatever was in memory. Without ,AUTO it starts at zero
    total  LONG,AUTO

Group `lint-auto-read`, **off**, and on in `--style=lint`.

#### `ThreadGlobal` - shared data written by a procedure started on its own thread

Data declared at program or module level without `,THREAD` is one copy for the whole program. A procedure
started with `START()` runs on a thread of its own, so two copies of it running at once - two windows open
together - each store into the same variable, and each reads the other's value.

    ! #Possible bug: Counter is global and not THREAD, and PrintInvoice is started on a thread of its own - every thread shares it
    Counter += 1

**Reported:** in a procedure that a `START()` in the same file names, the first store into each such variable
(`=`, `+=` and the rest, or `CLEAR`), and the first use of a `FILE` declared without `,THREAD`, whose record is
shared the same way. The declaration may be in the file or in the program's main module. Add `,THREAD` to the
declaration to give each thread its own copy. A field of a `FILE`, `GROUP` or `QUEUE` declared `,THREAD` is the thread's own,
and is not reported.

Group `lint-thread-global`, on. `--nogroup=lint-thread-global` turns it off.

#### `LocalFileUnopened` - a procedure's own file used without being opened

A `FILE` declared in a procedure's own data belongs to that procedure. Used there with no `OPEN` of it, every
read and write fails.

    ! #Possible bug: Tmp is declared in this procedure and never opened here - every read and write of it fails
    set(Tmp)

In a procedure, any other file is not reported: the procedure that calls this one, a template's
`Relate:Customer.Open()`, or the main program may have opened it. Nor is the procedure's own file when it is handed
to another procedure, which may open it, when a reference is pointed at it (`f &= Tmp`), through which it may
be opened, or when the procedure declares a class, whose methods may open it.

A file declared by a `PROGRAM` is reported when the program's own code uses it and nothing can have opened it: the program is
one source file, with no `INCLUDE` and no `MODULE`, and no procedure names the file.

    ! #Possible bug: Tmp is declared in this program and never opened - every read and write of it fails

Group `lint-local-file-unopened`, on. `--nogroup=lint-local-file-unopened` turns it off.

#### `NumberRange` - a number too big for its variable

A `BYTE` holds 0 to 255, a `SHORT` -32768 to 32767, a `USHORT` 0 to 65535, a `LONG` and a `SIGNED` about plus
or minus 2147 million, and a `ULONG` 0 to about 4294 million. A number outside that is stored wrapped round,
and a test against one may never be true:

    ! #Possible bug: b is a BYTE, which holds 0 to 255, so b = 300 stores 44
    b = 300

- **Stored:** `b = 300` stores 44; `b = -1` stores 255.
- **Compared:** `if b > 255` and `if b < 0` are never true.
- **An `UNSIGNED`** gets no comment: `u = 4294967295`, `if u > 2147483647` and `loop u = 1 to 5000000000` are
  left as they are.
- **Counted to:** `loop b = 1 to 300` never ends - the counter goes back to 0 after 255 and never gets past the
  limit. `loop b = 1 to 255` is not reported: it runs 255 times and ends, and `b` is 0 after it.

Only a number written as digits is read; a sum or an `EQUATE` is not. The variable must be the whole side of the test:
`if b + c > 255` can be true, and is not reported.

Group `lint-number-range`, on. `--nogroup=lint-number-range` turns it off.

#### `FileLeftOpen` - a file opened and never closed

    ! #Note: Customer is opened here and not closed in this procedure
    open(Customer)

A procedure that opens a file and has no `CLOSE` of it leaves it open, with its lock and its buffers, after it
returns. A main program often opens its files for the whole run on purpose, so this one is off.

In a program's own code a `CLOSE` in any procedure of the same source file counts, and the note reads:

    ! #Note: Customer is opened here and nothing in this source file closes it - unless another source file does, it stays open until the program ends

Group `lint-file-left-open`, **off**. `--group=lint-file-left-open` turns it on.

#### `RealToInteger` - a fraction stored in a whole-number variable

A `BYTE`, `SHORT`, `USHORT`, `LONG` or `ULONG` holds whole numbers only. Given 2.99 it stores 2: the
fraction is cut off, not rounded. Write `round(amount * 0.15, 1)` to round, or `int(amount * 0.15)` to
show that cutting off is meant; either way no comment is written.

    ! #Possible bug: tax takes a result that can have a fraction - tax is a LONG, so the fraction is cut off, not rounded. ROUND or INT says which is meant
    tax = amount * 0.15

**Reported:** a whole statement `name = ...` where `name` is one of those types and the right side is a
multiplication or a division - with no `+`, `-` or `&` outside brackets - that holds exactly one number
written out, and that number has a fraction: `amount * 0.15`, `1.5 * qty`, `(a + b) * 0.25`, or a division
by a number of 1 or more such as `total / 2.5`. The comment goes above the statement - above its first
line when it runs over several - and one comment is left for one line.

**Not reported**

- a plain division such as `n = total / count` or `mid = (lo + hi) / 2`, where cutting the fraction off
  is nearly always what is wanted
- a multiplication by 0.5, as in `mid = (lo + hi) * 0.5`, which is the same halving
- a right side inside `ROUND`, `INT` or any other call
- `x * 0.5 + 0.5`, which rounds by hand
- `* 2.0`, which has no fraction; a division by a number below 1 (`/ 0.5` doubles); a second number
  written out beside the first (`* 2.5 * 2`); a power
- `+=` and the like
- a field, an element of an array or a reference on the left, and a `REAL` or a `DECIMAL` on the left

Group `lint-real-to-integer`, on. `--nogroup=lint-real-to-integer` turns it off.

#### `StringAsFlag` - a test that does not ask what it seems to

Two tests, both read from the condition of an `IF`, `ELSIF`, `WHILE` or `UNTIL`, outside brackets. One
treats a STRING as true or false; the other compares a number with a blank text.

    done = '0'
    ! #Possible bug: done is a STRING used as true or false - a STRING is true whenever it is not blank, so it is true when it holds the text 0 as well
    if done

**Reported**

- **A STRING as true or false:** a name that is a whole test by itself - `if done`, `if ~done`,
  `if ready and done` - when the name is a `STRING(n)` the procedure declares for itself, and the procedure
  stores nothing in it but `'0'` and `'1'`, each as a whole statement and each at least once. A STRING is
  true whenever it is not blank, so the test is true for both. Compare it instead: `if done = '1'`.
- **A number and a blank text:** a name that is one whole side of `=`, `<>` or `~=` with `''` on the
  other, when the name is a `BYTE`, `SHORT`, `USHORT`, `LONG`, `ULONG`, `SIGNED` or `UNSIGNED`. The two are
  compared as numbers and the blank text counts as 0, so `count = ''` is true whenever `count` is 0. With
  `NOT` or `~` in front, as in `if ~count = ''`, the answer is the other way round and the comment says
  `is not 0`.

The comment goes above the statement - above its first line when it runs over several.

**The comments**

    ! #Possible bug: done is a STRING used as true or false - a STRING is true whenever it is not blank, so it is true when it holds the text 0 as well
    ! #Possible bug: count is a number compared with a blank text - the two are compared as numbers, so the test is true whenever count is 0

**Not reported**

- a STRING that is given anything else as well - another text, a value from a call - since it may hold a
  text, and a test for a blank one is what it looks like
- a STRING that is never given `'0'`, or never `'1'`
- a STRING handed to a call or used inside brackets
- a STRING of a procedure that has an `INCLUDE` line in it: the lines of that file are not read here, and may
  give it anything
- a parameter, a `CSTRING`, a `PSTRING`, a reference, a field, an array, or a variable declared outside
  the procedure
- `count = ''` as a statement, which stores 0
- a number compared with any other text, and a `REAL` or a `DECIMAL`
- anything inside brackets

Group `lint-string-flag`, on. `--nogroup=lint-string-flag` turns it off.

#### `UntestedNull` - a reference used with no `NULL` test

A procedure tests a reference for `NULL` in one place and uses it without a test in another. It is off
because a procedure often knows more than its lines show.

    if ~self.log &= NULL then self.log.Flush().
    ! #Note: self.log is used here with no NULL test, and this procedure tests it for NULL elsewhere
    self.log.Close()

**Reported**

- **The reference** is a name the procedure declares or is handed, or a member of one - `self.log`,
  `pNode.next` - that the procedure compares with `NULL` in a test, `x &= NULL`.
- **A use** is a member of it: `x.name` or `x.Method(...)`. The first use that no test covers gets the
  note above its line. One note for one reference in one procedure.
- **A use is covered**, down to the end of the block it stands in, by an `IF` whose test holds
  `x &= NULL` (whichever way the test goes, since the lines under it may leave or give `x` an object) and
  by a statement `x &= ` something. Inside `if ~x &= NULL ... end` every use is covered. After its `END` a
  use is not covered any more - unless the `IF` has an `ELSE`, or its lines hold a `BREAK`, `CYCLE` or
  `GOTO`. A use that stands above the first test is not covered either.
- **In a program's own code**, the references the program declares are read too. Any procedure can give such a reference
  an object or take it away, so there nothing more is reported once a procedure or a method has been called. A call
  inside `if ~x &= NULL` does not count for `x`.

**Not reported**

- anything more about a reference after a `DO`, a label, the reference handed whole to a call, or a test
  of it outside an `IF` line
- for a member such as `self.log`, anything after a call through `self`
- a use above the first test when `x &= ` stands between the two
- a use in a routine
- a reference the whole module shares, outside a program's own code
- a procedure that declares a class of its own or has an `INCLUDE` in its code

Group `lint-untested-null`, off. `--group=lint-untested-null` turns it on.

#### `UntestedGet` - a queue field read after a `GET` that was never tested

When a `GET` finds no row, the queue's fields still hold another row. Reading a field without testing
`ERRORCODE()` first then reads the wrong row. It is off because much code leaves the test out where the
row is known to be there.

    get(q, n)
    ! #Note: q.name is read after a GET with no errorcode() test - when the GET fails, this is not the row asked for
    title = q.name

**Reported:** a statement `get(q, ...)` - by row number or by key - where `q` is declared as a queue: a
`QUEUE` in the file, a parameter or a reference of a queue type, or a queue inside an object such as
`self.items`. From there the lines are followed down to the end of the block the `GET` is in. The first
line that reads a field of the queue - `q.name`, or `pre:name` when the queue is declared in the file with
`PRE(pre)` - gets the note. `q.count += 1` reads the field; a plain store, `q.name = 'x'`, does not. One
note for one `GET`.

**Not reported**

- a read after `ERRORCODE()` or `ERROR()` has been named, or after a call of a procedure, method or routine of
  the program whose code reads one of them, as in `if ~GetOk() then return.` or `CheckGet` on a line of its own -
  and after a call of a procedure
  whose code is in another file, whose test cannot be seen
- a queue the procedure has counted above the `GET` with `RECORDS(q)` or `POINTER(q)`, as in
  `loop i = 1 to records(q)`
- a `GET` that itself asks for `RECORDS`, `POINTER` or `CHOICE`
- a queue that is named again before the read, as in `put(q)` or a second `GET`
- a read after a `DO`, an `INCLUDE`, a label, or a `RETURN`, `EXIT`, `BREAK`, `CYCLE` or `GOTO` in the block the `GET`
  is in, and a read after that block closes or an `ELSE` of it begins
- a `GET` on a file, and a method such as `x.Get(...)`

Group `lint-untested-get`, off. `--group=lint-untested-get` turns it on.

#### `PoolHint` - a procedure that may be worth marking `#pool`

Group `lint-pool-hint`, **off**. `--group=lint-pool-hint` turns it on.

A StringTheory a procedure declares is built on every call. When such a procedure is called inside a loop, it may
be worth marking `! #pool`, so its objects are borrowed instead - see
[A StringTheory pool for a busy procedure](README.md#7-a-stringtheory-pool-for-a-busy-procedure).

    ! #Hint: MatchHere builds 2 StringTheory objects on every call, and is called in a loop on line 2310 - see --group=st-pool
    MatchHere PROCEDURE(LONG pIx)

**Pointed out**

- a procedure that declares StringTheory locals and is called inside a `LOOP` in the same file. The comment says
  how many objects it builds on every call and the line of the call, as the file is written out.

**Not pointed out**

- a name that two procedures or methods in the file share, since the call could be to either

#### `EmptyFromFrontHint` - a queue emptied from the front, where the order would show

Group `lint-empty-from-front`, **off**. `--group=lint-empty-from-front` turns it on.

Deleting the first row of a `QUEUE` moves every row after it; deleting the last moves none. A loop that empties a
queue from the front is made to take its rows from the end on its own, where that cannot show (see
`EmptyFromEnd`). Where it could - the loop writes each row out, adds them up, calls a procedure, disposes an
object of a class, or the record it leaves is read after it - this hint says so, for you to decide:

    ! #Hint: this LOOP empties OrderQ from the front - every DELETE moves the rows after it. If the order the rows are dealt with does not matter, get(OrderQ, records(OrderQ)) takes them from the end, much faster
    loop
      get(OrderQ, 1)
      if errorcode() then break.
      ...
      delete(OrderQ)
    end

#### `AddSortHint` - a queue sorted again after every ADD in a loop

Group `lint-add-sort`, **off**. `--group=lint-add-sort` turns it on.

A `SORT` puts every row of a queue in order. Done after every `ADD` in a loop, it sorts the whole queue again for
each row added. When nothing in the loop reads the queue in its sorted order, one `SORT` after the loop gives the
same rows in the same order of keys, for the cost of one. The hint says so, for you to decide:

    loop i = 1 to records(OrderQ)
      ...
      ! #Hint: NameQ is sorted again after every ADD in this LOOP - one SORT after the loop does the same work once, if nothing in it reads the order. Rows with equal keys may then come out in another order
      add(NameQ)
      sort(NameQ, NameQ.Name)
    end

Rows whose keys are equal can come out of one `SORT` in another order than they would from a `SORT` after each
`ADD`, because `SORT` does not keep such rows in the order they had. If that matters, keep the `SORT` where it is.

**Pointed out**

- `add(Q)` with no key, inside a `LOOP` (or inside an `IF` or `CASE` in one), with `sort(Q, ...)` of the same queue
  on the next line

**Not pointed out**

- an `ADD` with a key, `add(Q, Q.Name)`, which puts the row in its place without a `SORT`
- a `SORT` of another queue

#### `DisplayInLoop` - `display()` inside a loop

Group `lint-display-in-loop`, on. `--nogroup=lint-display-in-loop` turns it off.

`display()` with no control named redraws every control of the window. Inside a loop it does that on every pass,
which can take longer than the work the loop does. The hint says so, for you to decide:

    loop i = 1 to records(q)
      get(q, i)
      ?Progress{PROP:Progress} = i
      ! #Hint: display() redraws every control of the window on every pass of this loop - display(?Control) redraws only the controls named, or call display() once after the loop
      display()
    end

**Pointed out**

- `display` or `display()` as a statement of its own inside a `LOOP`, or inside an `IF`, `CASE` or `EXECUTE` in
  one - once for each loop, above the first

**Not pointed out**

- a `DISPLAY` that names a control, `display(?Progress)`
- a `DISPLAY` inside an `ACCEPT` loop within the loop: `ACCEPT` waits for the user between its passes
- `x.display()`, a method
- a loop written on one line
- a file with a procedure of its own named `Display`
- a statement on the way out of the loop: one followed by `BREAK` or `RETURN`, or in a loop closed by `UNTIL 1`
  that is only gone round again by `CYCLE` - it runs once, not on every pass
- a `DISPLAY` inside an `IF`, `ELSIF` or `CASE` whose test uses `%` - `if ~(i % 100) then display().` - or below
  `if i % 100 then cycle.`, which redraws only now and then

#### `ConcatInLoop` - text built up in a long `STRING` inside a loop

Group `lint-concat-in-loop`, on. `--nogroup=lint-concat-in-loop` turns it off.

`list = clip(list) & piece` copies the whole of `list` on every pass, so a loop that builds a long text this way
gets slower with the square of its length. And once the text is longer than the `STRING`, the rest is cut off
with no error. A StringTheory object and its `append()` do neither. The hint says so, for you to decide:

    loop i = 1 to records(LineQ)
      get(LineQ, i)
      ! #Hint: list is built up inside this loop - every pass copies all of it again, and past 1000 characters the rest is cut off with no error; a StringTheory and its append() do neither
      list = clip(list) & LineQ.Text & ','
    end

**Pointed out**

- `x = clip(x) & ...` as a statement of its own inside a `LOOP`, or inside an `IF`, `CASE` or `EXECUTE` in one,
  when `x` is a `STRING` declared with 256 characters or more

**Not pointed out**

- a shorter `STRING`, which costs little
- a `CSTRING` or a `PSTRING`, a reference, a field of a structure, or an array
- `x = x & ...` with no `clip()`: on a `STRING` that adds nothing at all, and `lint-padded-string` reports it
- a loop with an `INCLUDE` line in it: the lines of that file are not read here, and may set `x` afresh
- a statement inside an `ACCEPT` loop within the loop
- a statement on the way out of the loop: one followed by `BREAK` or `RETURN`, or in a loop closed by `UNTIL 1`
  that is only gone round again by `CYCLE` - it runs once, not on every pass
- a `STRING` the loop sets afresh on every pass, so that nothing is carried from one pass to the next: a
  statement of the loop itself, `x = folder` or `clear(x)`, before the `x = clip(x) & ...` - or after it, when
  no `CYCLE` between the two can skip it, as below
- a `STRING` that something else in the loop may set afresh before the `x = clip(x) & ...` - or after it, when
  no `CYCLE` between the two can skip it: a routine the loop
  does that stores `x` whole (a routine that does another routine is not read, and counts), or a procedure `x`
  is passed to that may change it. A `CYCLE` in another branch of the `IF` or `CASE` that holds the
  `x = clip(x) & ...` cannot skip it, nor can one that names a loop inside this loop, as `cycle Inner` does
- a `STRING` declared outside the procedure - module or global data - in a loop that does a routine or calls
  anything other than Clarion's own procedures: any of them may set it afresh
- a `STRING` of a procedure that declares a class, when a method of that class names it: the method works on
  the procedure's own data, and may set it afresh
- a `STRING` of the procedure declared `STATIC` or `THREAD`, in a loop that calls anything other than Clarion's
  own procedures, or does a routine that does: there is one such `STRING` for every call of the procedure, and
  a call that comes back into it may set it afresh

#### `FileReadWhole` - a whole file read to keep a few records

Group `lint-file-read-whole`, on. `--nogroup=lint-file-read-whole` turns it off.

A loop that reads every record of a file to keep only those where one field holds one value reads the whole
file, however few records it keeps. When a `KEY` of the file begins with that field, reading through the key
reads only those records. They then come in the key's order, not the file's, so the code is not changed. The
hint names the key, for you to decide:

    set(Orders)
    ! #Hint: Orders is read from its first record to its last to keep those where ORD:CustId = wantId - ORD:CustKey begins with ORD:CustId: put wantId in ORD:CustId, SET(ORD:CustKey, ORD:CustKey) and BREAK when ORD:CustId <> wantId, to read only those records (in key order)
    loop
      next(Orders)
      if errorcode() then break.
      if ORD:CustId <> wantId then cycle.
      total += ORD:Amount
    end

When the key has more fields after that one, `SET` would start from whatever they hold, so the hint says to clear
the record first: `CLEAR(ORD:Record, -1)` when those fields are in ascending order, `CLEAR(ORD:Record, 1)` when
they are in descending order. A key of one field is named before a key of more.

**Pointed out**, when all of this is so:

- `set(F)`, or `set()` of a key of `F`, right before a `loop` with nothing after it on its line
- the loop's first line is `next(F)`, its second `if errorcode() then break.`, and its third
  `if PRE:Field <> value then cycle.` (or `value <> PRE:Field`), where the value names no field of `F` - by its
  prefix, `PRE:Other`, or by the file's label, `F.Other`, `F:Other` or `F.Record.Other`
- the `FILE` is declared in the same source file, or in the `PROGRAM` module when the file is a `MEMBER` module,
  with a `KEY` that begins with that field

**Not pointed out**

- a file with no key that begins with the field: the code may be right as it is
- a value that is a call which may answer differently for each record: a procedure or a method of your program,
  `RANDOM()` or `CLOCK()`. `TODAY()`, and functions such as `CLIP()` and `ABS()`, are fine
- a test with `AND`, `OR` or `NOT` in it
- a key whose other fields are in ascending and descending order both
- an `INDEX`: it holds the records as they were at the last `BUILD`, not those added since
- a key with `OPT`, which leaves out the records where every field of the key is zero or blank - unless the
  value in the test is a number other than zero, or a text in quotes that is not blank and does not read as
  zero. For a number field the text must itself be a number: `'7'` serves, `'0'` and `'abc'` do not
- a key with `NOCASE` on a text field: it keeps `SMITH` and `Smith` together in no fixed order, while the test
  in your code tells them apart. On a number field `NOCASE` changes nothing, and the key is named
- a text field tested against a number: `if PRT:Code <> 42`, or against a variable that is a number. Clarion
  then compares the two as numbers, so `'42'`, `'042'` and `' 42'` all pass the test, while the key keeps them
  as text, in three different places - reading through the key would miss some of them. For a text field
  the key is named only when the value is a text in quotes, or one variable declared `STRING`, `CSTRING` or
  `PSTRING`
- a value the loop may change, since the advice reads the records of one value only: the loop stores into it,
  `CLEAR`s it or hands it to a procedure that may change it - by its own name, by the name of the `GROUP` that holds
  it, or by the group's prefix (`wp:id` for `want.id`); for a value that is a reference or an `ANY`, a store into
  anything it may point at - all but a plain local of the procedure that no `&=` and no `ADDRESS()` names, so after
  `want &= gWant` a `gWant += 1` in the loop counts; a variable declared `OVER` it, or one it is declared `OVER`,
  anywhere in the file; the loop holds a `DO`; or the value is not the
  procedure's own variable, or is a field, a reference or an `ANY` (which `a &= g` points at a global), and the
  loop calls a procedure of the program or a method. For a field,
  also a `GET`, `NEXT`, `PREVIOUS`, `FETCH`, `REGET` or `CLEAR` in the loop, other than the loop's own `next(F)`.
  A number or a text in quotes never changes

#### `RoutineDataHint` - a StringTheory or queue in a routine's data, in a loop

Group `lint-routine-data-built`, on. `--nogroup=lint-routine-data-built` turns it off.

What a routine declares in its `DATA` is built at every `DO` of it, and destroyed when the routine ends. For a
StringTheory or a `QUEUE` that is real work, and when the routine is done inside a loop, it is done on every pass.
Declared in the procedure's data instead, it is built once for each call of the procedure. It then keeps its value
from one `DO` to the next, so that is the same only where the routine sets it (a `QUEUE`: frees it) before it reads
it. The hint says so, for you to decide:

    CountWords routine
      data
    ! #Hint: words is built and destroyed at every DO of CountWords, which is done inside a loop - in the procedure's data it is built once per call, if CountWords sets it before reading it
    words   StringTheory
      code

**Pointed out**

- `name StringTheory` or a `QUEUE` in a routine's `DATA`, when a `DO` of the routine stands inside a `LOOP` of its
  procedure

**Not pointed out**

- a reference, `&StringTheory`; one declared `LIKE`, `STATIC` or `THREAD`; a `QUEUE,TYPE`
- a class of your own built on StringTheory
- a routine done only outside a loop, or only inside an `ACCEPT` loop
- a `DO` on the way out of every loop it is in: followed by `BREAK` or `RETURN` - it runs once. A `BREAK` inside an
  `ACCEPT` leaves the `ACCEPT` only: when a `LOOP` holds that `ACCEPT`, the `DO` before the `BREAK` is still done on
  every pass of the `LOOP`, and it is pointed out

#### `OpenCloseInLoop` - a file opened and closed on every pass of a loop

Group `lint-open-in-loop`, on. `--nogroup=lint-open-in-loop` turns it off.

Opening a file finds it, checks it and sets it up; closing it undoes all of that. Done on every pass of a loop, it
can take far longer than the work the loop does. The hint says so, for you to decide - the `OPEN`'s error
handling and its sharing mode belong where they are, so the code is not changed:

    loop i = 1 to records(OrderQ)
      get(OrderQ, i)
      ! #Hint: Orders is opened and closed on every pass of this loop - open it once before the loop and close it after, if nothing in the loop needs it closed
      open(Orders)
      ...
      close(Orders)
    end

**Pointed out**

- `open(x)` and `close(x)` of the same `x`, each a statement of its own, both inside one `LOOP` or inside an `IF`,
  `CASE` or `EXECUTE` in it - once for each `x` in a loop, above its first `OPEN`
- `x` is a `FILE` declared in the same source file, in a file it includes when the includes are read, or in the
  `PROGRAM` module when the file is a `MEMBER` module

**Not pointed out**

- an `OPEN` with no `CLOSE` of the same thing in the loop, or the other way round
- `x.Open()`, a method
- a loop with an `INCLUDE` line in it: the lines of that file are not read here
- an `OPEN` inside an `ACCEPT` loop within the loop
- a loop that holds an `ACCEPT`: a window opened and closed for the user, not a file
- a `CLOSE` on the way out of the loop, as in a loop that tries an `OPEN` again only when it fails
- a `WINDOW`, a `REPORT` or a `VIEW`: opening a window in a loop is how a dialog is shown, and each `CLOSE` of
  a report ends one print job
- a file that may be another file on each pass: a `FILE` parameter, or a `FILE` with `NAME(variable)` or
  `OWNER(variable)` when the loop names that variable, does a routine, or calls a procedure of your own
- a file the loop passes to a procedure, sets a property of, or sends to `CREATE`, `COPY`, `RENAME` or
  `REMOVE`, which need it closed

#### `PropInLoopTest` - a property read in a loop's test

Group `lint-prop-in-loop-test`, on. `--nogroup=lint-prop-in-loop-test` turns it off.

The limit of `loop i = 1 to ?List{PROP:Items}` is worked out once, but the test of `loop while` or `loop until`
is worked out again on every pass - and reading a property asks the window for it each time. The hint says so:

    ! #Hint: ?List{PROP:Items} is asked of the window on every pass of this loop's test - read it into a variable before the loop, if nothing in the loop changes it
    loop while j <= ?List{PROP:Items}
      j += 1
    end

**Pointed out**

- `x{PROP:...}` in the test written on the `LOOP` line, `loop while ...` or `loop until ...` - the first one

**Not pointed out**, as the window may change inside the loop:

- a loop that sets a property, `?List{PROP:Selected} = j`, or changes one, `0{PROP:Height} += 14` (or `-=`, `*=`,
  `/=`, `^=`, `%=`)
- a loop that holds `ADD`, `PUT`, `DELETE`, `FREE`, `SORT`, `SELECT`, `DISPLAY`, `POST`, `SETTARGET`, `CHANGE`,
  `UPDATE`, `DO`, `ACCEPT`, `DESTROY`, `CREATE`, `HIDE`, `UNHIDE`, `ENABLE`, `DISABLE`, `SETPOSITION`, `OPEN` or `CLOSE`
- a loop that calls a method, or a procedure that is not one of Clarion's own readers such as `len()` or `clip()`
- a loop that holds a name which may be a procedure or a method called with no brackets, `AddOneRow` or
  `Stepper.Step` - any name that is not known to be a variable or a field counts
- a loop with an `INCLUDE` line in it: the lines of that file are not read here
- a loop that names what the property is read from, `NV += 1` for `NV{PROP:Feq}`: each pass may ask about
  another control
- a loop that names anything else the read depends on: `i += 1` for `?Sheet{PROP:Child, i}`, or for
  `(?First + i){PROP:Hide}` - each pass asks for another thing
- a property read from a field of a queue or a file, `CtlQ.Feq{PROP:Hide}` or `CQ:Feq{PROP:Hide}`, in a loop
  that names that queue or file, as `get(CtlQ, i)` does: each pass may read another control. A field written
  with a prefix is weighed only when its queue or file is declared in the same source file
- a property read from the result of a procedure, `GetCtl(n){PROP:Hide}`, or with a call inside it to a
  procedure that is not one of Clarion's own readers

#### `LoopNeverChanges` - a loop whose test nothing in the loop can change

Group `lint-loop-never-changes`, on. `--nogroup=lint-loop-never-changes` turns it off.

A loop whose test nothing inside it can change gives the same answer on every pass: it runs for ever, or not
at all. The check reads `loop while <test>` and `loop until <test>` closed by `END`, and a plain `loop`
closed by `while <test>` or `until <test>`.

    ! #Possible bug: nothing in this loop changes n, so its test gives the same answer on every pass
    loop while n < 10
      total += 1
    end

**Reported**, when all of this is so:

- the test holds at least one variable;
- every name in the test is a variable the procedure or routine declares for itself - a number or a string,
  not a parameter, a reference, a field, an array, or one declared `STATIC`, `THREAD` or `OVER` - or is `TRUE`,
  `FALSE` or an `EQUATE` of a whole number. In a program's own code the variables may be those the program declares;
- the test holds no call and no subscript;
- the loop holds no `BREAK`, `RETURN`, `EXIT`, `GOTO`, `DO` or `HALT`, and no line that stores into one of
  those variables (`n = 1`, `n += 1`, `n[1] = 'x'`, or a loop inside that counts with it).

The comment goes above the line the test is on - the `LOOP` line, or the `UNTIL` or `WHILE` line at the foot.

**The comments**

    ! #Possible bug: nothing in this loop changes n, so its test gives the same answer on every pass

With two variables it names both: `changes n or lim`.

**Not reported**

- a variable named inside the brackets of a call anywhere in the procedure, or after `&=`: something else may
  then hold its address and change it
- a procedure that declares a class of its own, whose methods share its variables
- a procedure with an `INCLUDE` in its code
- in a program's own code: a loop that calls one of your procedures, or that holds a line such as `YIELD` or
  `DISPLAY`, which lets other code run
- in a program's own code: a variable declared `EXTERNAL`, or named inside the brackets of a call anywhere in the file
- in a program's own code: any loop, when the file `START`s a thread, uses `RESUME`, `CALLBACK` or `ADDRESS`, or has
  an `INCLUDE` line or a `MODULE` that is not a `.dll` or a `.lib`
- a test of constants alone, such as `loop while true`, which is meant to run until something else stops it

#### `LoopLimitChanged` - a `LOOP` that changes the number it counts up to

Group `lint-loop-limit`, on. `--nogroup=lint-loop-limit` turns it off.

Clarion reads the limit of `loop i = 1 to last` again before every pass, so a loop whose body changes `last`
does not run the number of times `last` held when it started.

    loop i = 1 to last
      ! #Possible bug: last is the limit of the LOOP this line is in - the limit is read again on every pass, so changing it changes where the loop stops
      last -= 1
    end

**Reported**

- In a `LOOP counter = start TO limit`, with or without `BY`, where the limit is one name and nothing else and
  that name is a whole number the procedure declares or is handed: the first line in the body that begins
  `limit =`, `limit +=`, `limit -=`, `limit *=` or `limit /=`. The comment goes above that line, once for the
  loop, and the report gives the line of the `LOOP` as well.
- Where one loop stands inside another, a change belongs to the innermost loop that counts up to that name.
- In a program's own code, the limit is a variable the program declares.

**The comments**

    ! #Possible bug: last is the limit of the LOOP this line is in - the limit is read again on every pass, so changing it changes where the loop stops

**Not reported**

- a limit that is a number, a call such as `records(q)`, a sum such as `last - 1`, or a field
- a limit declared outside the procedure, unless the loop is in a program's own code
- a change followed straight away by `BREAK`, `RETURN`, `EXIT` or `HALT`, which shows the loop is being left on purpose
- a body that sets the counter as well, as code that deletes rows while it counts does
- a change made in a routine the body calls

#### `NotCompare` - `NOT` straight in front of a comparison

Group `lint-not-compare`, **off**. `--group=lint-not-compare` turns it on.

Clarion works out a comparison before it applies `NOT`, so `not a = b` is `not (a = b)`: it is true when `a`
and `b` differ, exactly as `a <> b` is. Nothing is wrong with such a line - which is why the check is off.
The note is for a reader who might take the `NOT` as belonging to `a` alone.

    ! #Note: not a = ... compares first and then reverses the answer, so it is true when the two differ - a <> ... says the same plainly
    if not a = b then x = 1.

**Noted**

- a `NOT` or `~` that comes right after `IF`, `ELSIF`, `WHILE`, `UNTIL`, `AND`, `OR` or `XOR`, followed by one
  name - or one name with its brackets, as in `len(s)` or `a[i]` - and then `=`. So `if not a = b`, `if ~a = b`,
  `if x > 0 and not a = b` and `loop while not len(s) = 0` each get one.

The note goes above the line, or above the first line of a condition written over several.

**The comments**

    ! #Note: not a = ... compares first and then reverses the answer, so it is true when the two differ - a <> ... says the same plainly

**Not noted**

- `not (a = b)`, where the brackets show it already
- `~found` or `not ready`, which compare nothing
- `not q &= NULL`, the usual test of a reference
- any other comparison, such as `not a > b`
- a `NOT` that comes right after an opening bracket, as in `if (not a = b)` or `choose(not a = b, 1, 2)`
- more than one name before the `=`, as in `not a + 1 = b`

#### `RefAssign` - `=` and `&=` used one for the other

Group `lint-ref-assign`, on. `--nogroup=lint-ref-assign` turns it off.

A reference is a name declared with `&`, such as `q &MyQueue` or `s &STRING`. `q &= NULL` clears it,
`q &= other` makes it point at something, and `if q &= NULL` tests whether it is set. A plain `=` does none of
these: it works on whatever the reference points at.

    ! #Possible bug: q = NULL does not clear the reference - q &= NULL does
    q = NULL

**Reported**

- **For a name the file declares as a reference:** the line `q = NULL`; and a test `q = NULL`, `q <> NULL` or
  `q ~= NULL` in an `IF`, `ELSIF`, `WHILE` or `UNTIL`.
- **For two references:** the line `a = b` when both point at objects of a class, or both at queues.
- **For a plain variable:** the line `n &= ...` when `n` is declared in the code as a `BYTE`, `LONG`, `STRING`
  or another simple type.

The comment goes above the line.

**The comments**

    ! #Possible bug: q = NULL does not clear the reference - q &= NULL does
    ! #Possible bug: q = NULL does not test the reference - q &= NULL does
    ! #Possible bug: a = b copies what b holds and leaves a pointing where it did - a &= b makes it the same object
    ! #Possible bug: n &= is written for a reference, and n is not declared as one - a plain = assigns a value

**Not reported**

- `s = t` between two references to a `STRING`, a number or a `GROUP` - the ordinary way to copy the value
- `q1 = q2` between two queues when `ADD(q1)`, `PUT(q1)` or a `GET` of `q1` by key, such as `get(q1, q1.id)`,
  follows in the procedure, which copies a row on purpose. When the copy is in a `ROUTINE` or inside a `LOOP`,
  such a line anywhere in the procedure's code counts: `do CopyRow` then `add(q1)`, or an `ADD` at the top of
  the loop, runs after the copy
- `q1 = q2` between two queues when the `ADD` may be somewhere else: `q1` is passed to one of your own
  procedures or methods after the copy, or `q1` is declared outside the procedure - module or global data -
  and one of your own procedures or methods is called after the copy. The same when a method of a class the
  procedure declares names `q1`: such a method works on the procedure's own data. `DISPOSE(q1)`, `BIND(q1)`,
  `BIND`, `UNBIND`, `PUSHBIND` and `POPBIND` are Clarion's own, and do not count as such a call
- `q1 = q2` straight after two queue references have changed places and the last row was read - the four
  lines `t &= q2`, `q2 &= q1`, `q1 &= t` and `get(q2, records(q2))` - which copies that row on purpose
- a field such as `self.q`, which `RefCompare` reads, or a parameter
- a name the file does not declare, or declares twice
- `&=` inside a test

#### `UncheckedPosition` - a position that may be 0

Group `lint-unchecked-position`, on. `--nogroup=lint-unchecked-position` turns it off.

`INSTRING`, `STRPOS` and the StringTheory searches `findChar`, `findChars`, `findByte` and `instring` all
answer 0 when they find nothing. Used as a place in a string straight away, that 0 is outside the string, or
makes a slice start at 0 or end before it starts.

    p = instring(',', s, 1, 1)
    ! #Possible bug: p is used as a position here with no test that instring found anything - it is 0 when nothing is found
    name = s[1 : p - 1]

**Reported**

- It starts at a line that stores such an answer and nothing else - `p = instring(',', s, 1, 1)` or
  `p = st.findChar(',')` - where `p` is a whole number the procedure declares or is handed. In a program's own code
  it is one the program declares.
- It then reads the lines that follow, one after the other, and comments the first that uses `p` as a place
  in a string: `s[p]`, `s[p : n]`, `s[n : p]`, `s[n : p - 1]`, or `sub(s, p, n)`. The report gives the line of
  the search as well.

**The comments**

    ! #Possible bug: p is used as a position here with no test that instring found anything - it is 0 when nothing is found

**Not reported**

- once anything stands between that could be a test of `p` or another way through the code: an `IF`, `CASE`,
  `LOOP` or `EXECUTE`, an `ELSE` or an `END`, `BREAK`, `CYCLE`, `EXIT`, `GOTO`, a `DO`, an `INCLUDE` line, a label,
  or a line that names `p` in any other way, such as `p += 1` or `Check(p)`
- `p = instring(...) + 1`
- an `INSTRING` whose text to search ends with the text it looks for, joined on with `&`, as in
  `instring(',', clip(s) & ',', 1, 1)`, and that looks one character at a time from the start - a step of 1, or
  none when it looks for one character, and a start of 1 or none: it always finds that text, so `p` is never 0
- a search whose line above holds the same search, as in `if instring(...)` followed by `p = instring(...)`
- a search tested, with the same arguments, by an `IF`, a `CASE` or a `LOOP` further up in the procedure
- in a procedure: a `p` declared outside it
- in a program's own code: a use after a call of one of your procedures or a line such as `MESSAGE` or `DISPLAY`, or in
  the same statement as one, since other code can then test `p` or change it
- a search that is a method of a class that is not StringTheory
- a line that only uses `s[p + 1 : n]`, which starts at 1 when nothing was found

#### `ChooseByNumber` - a two-value `CHOOSE` picked by a number

Group `lint-choose-number`, on. `--nogroup=lint-choose-number` turns it off.

`CHOOSE` has two forms. With a condition - `choose(n > 0, 'yes', 'no')` - it gives the first value when the
condition is true and the second when it is not. With a number it picks by position: 1 gives the first value,
2 the second, and any other number - 0 too - the last. With two values the two forms agree only while the
number is 0 or 1.

    ! #Possible bug: CHOOSE picks by number here - 1 gives the first value, any other number the last. Compare it with 0 if yes or no was meant
    msg = choose(instring(',', s, 1, 1), 'has a comma', 'has none')

To put it right, write the comparison: `choose(instring(',', s, 1, 1) > 0, ...)`.

**Reported**, when the `CHOOSE` has exactly two values and its first argument is the whole of one call:

- `INSTRING`, `STRPOS`, `ERRORCODE` or `FILEERRORCODE` - a comma found at position 5, or error 30, picks the
  last value;
- `BAND` with an even whole number, as in `choose(band(bits, 4), 'on', 'off')`, which answers 0 or 4 and never
  1, so it is `'off'` every time;
- `RECORDS`, `LEN`, `SIZE` or `POINTER` when the two values are `TRUE` and `FALSE` or `1` and `0`, where three
  rows answer as none does.

One comment is left for one statement, however many such `CHOOSE`s it holds.

**The comments**

    ! #Possible bug: CHOOSE picks by number here - 1 gives the first value, any other number the last. Compare it with 0 if yes or no was meant

**Not reported**

- a plain variable, as in `choose(flag, 'Yes', 'No')`: the file does not show whether it only ever holds 0 or
  1, so a variable that holds a position is not caught
- a first argument that is a comparison or uses `NOT`, `AND` or `OR`, or arithmetic
- one value, or three and more
- a count between any other two values, as in `choose(records(q), 'row', 'rows')`, which is right as it stands
- an `INSTRING` that looks in a text written out in the call, as in `choose(instring(c, 'YN', 1, 1), 'Yes', 'No')`,
  where the position is what is wanted
- an `INSTRING` that looks in one `STRING` declared with its value, as `Codes STRING('AE')`, when every other
  use of it only reads it - the same fixed list, written once
- an `INSTRING` that steps by a whole number above 1, as `instring(c, 'ADDEDT', 3, 1)`: it answers 1 for a
  match in the first three letters and 2 for the next three, which is what `CHOOSE` picks by
- `BAND` with an odd number or a name
- a method, or a call to a procedure of the file's own with that name

#### `RoutineDataLasts` - a `ROUTINE`'s own variable expected to keep its value

Group `lint-routine-data`, on. `--nogroup=lint-routine-data` turns it off.

A routine's `DATA` is made afresh on every `DO`: a number starts at 0 and a string blank. Only the procedure's
data lasts. The usual case is a flag meant to make the routine do its work once, which never works, because
`done` is 0 at the `IF` every time.

    Load routine
      data
    done  byte
      code
      ! #Possible bug: done is declared in this ROUTINE and starts afresh on every DO - it always holds its first value here
      if done then exit.
      done = 1

To put it right, declare the variable in the procedure.

**Reported**

- a plain number or string declared in the routine's `DATA` with no starting value, whose first mention in the
  routine's code is in the condition of an `IF`, `ELSIF` or `CASE`, and which the routine stores into lower
  down (`done = 1`, `n += 1`). The comment goes above the test - above its first line when it runs over several.

**The comments**

    ! #Possible bug: done is declared in this ROUTINE and starts afresh on every DO - it always holds its first value here

**Not reported**

- a routine that sets the variable before it tests it
- a first mention inside a `LOOP` or `ACCEPT`, where the value does last from one pass to the next
- a variable first handed to a procedure, which may fill it, or never stored into by the routine
- a counter that is only added to (`n += 1` as the first mention)
- a variable with a starting value, or `AUTO`, `STATIC`, `THREAD`, `DIM` or `OVER`; a reference, a `GROUP` or a
  `QUEUE`; the procedure's own variables
- a routine that holds a `GOTO`, a label or an `INCLUDE`

#### `BlockEndMarker` - an `OMIT` or `COMPILE` block that is empty by accident

Group `lint-block-end-marker`, on. `--nogroup=lint-block-end-marker` turns it off.

The compiler ends such a block at the first line that holds the end marker - the text in quotes - and it
starts looking on the directive's own line, straight after the closing bracket. So when the comment on that
line repeats the marker, the block ends on that very line, and the compiler gives no warning. For an `OMIT`
nothing below it is left out; for a `COMPILE` the lines below are compiled in every build.

    ! #Possible bug: this OMIT ends on its own line, where its end marker is written again - the lines below are not left out
    omit('***')  ! the old way, down to the ***

To put it right, take the marker out of that comment.

**Reported**

- a directive that begins its line or follows a `;`, with or without a condition, whose own line repeats its
  end marker after the closing bracket: `omit('***')  ! the old way, down to the ***`,
  `compile('**dbg**', _Debug_)  ! to **dbg**`. The comment goes above the directive.

**The comments**

    ! #Possible bug: this OMIT ends on its own line, where its end marker is written again - the lines below are not left out
    ! #Possible bug: this COMPILE ends on its own line, where its end marker is written again - the lines below are compiled in every build

**Not reported**

- a block that ends on a later line - its marker alone on a line, in a comment, or after a line of code
- code between the closing bracket and the marker, as in `compile('**', _Debug_) ; n = 1 ! **`: that code is in
  the block, and the line is written that way on purpose
- a marker only spelled in the condition, as in `compile('End', EndIt = 1)`
- a method named `Omit` or `Compile`
- a directive written inside a comment, or inside a block that is itself left out
- a closing bracket on a later line
- a directive inside a `COMPILE` block
- a block whose end marker is missing altogether

A comment above an `OMIT` that stands straight after another block, in the lines that block leaves out, cannot be
quietened with `! #ok`.

#### `DeadCaseValue` - a `CASE` value that can never be chosen

Group `lint-dead-case-value`, on. `--nogroup=lint-dead-case-value` turns it off.

A `CASE` runs the first `OF` that matches and no other, so a value that an earlier `OF` already takes never
reaches a later one.

    case n
    of 1 to 10
      x = 1
    ! #Possible bug: 5 can never be chosen here - it is inside the range of an earlier OF of this CASE
    of 5
      x = 2
    end

**Reported**

- **The same value in an earlier OF:** the same whole number (`of 1` ... `of 1`); the same quoted constant,
  compared by the characters it stands for, so `'A'` and `'<65>'` are the same, and spaces at the end do not
  count; or the same name written alone (`of Red` ... `of Red`, `of ?Ok` ... `of ?Ok`).
- **A value inside an earlier range:** a whole number, or a whole range, inside an earlier range of whole
  numbers (`of 1 to 10` ... `of 5`, or ... `of 3 to 4`); or one character inside an earlier range of characters
  (`of 'a' to 'z'` ... `of 'm'`) when the `CASE` is on a string and all three characters are digits, all are
  small letters or all are capital letters.

The comment goes above the later `OF` and names the value. An `OF` with several values gets one comment for
each value that can never be chosen; its other values still work. The report gives the line of the earlier `OF`.

**The comments**

    ! #Possible bug: 1 can never be chosen here - an earlier OF of this CASE already takes it
    ! #Possible bug: 5 can never be chosen here - it is inside the range of an earlier OF of this CASE

**Not reported**

- a number against a quoted constant (`of 1` ... `of '1'`)
- a value that is worked out, has a sign or a decimal point, or holds a call
- a name that is not declared as data in the file and has no colon in it - it may be a procedure called
  without brackets
- a name with a colon that nothing declares, when a file INCLUDEd in a `MAP` or in the data was not found, or the
  program module was not found, or - when the includes are read - a file the program module `INCLUDE`s was not
  found, or - when the includes are not read - a `MAP` of the file or of its program module `INCLUDE`s a file - it
  may be a procedure too
- a name with a colon that a `MAP` declares in a file the program module `INCLUDE`s, when the includes are read -
  it is a procedure
- a range that an earlier `OF` only partly covers
- a range of characters when `--colseq=custom` is given; a range of numbers unless the `CASE` is surely on a number - a name, an element or a slice of a number type, or a function that returns a number. A `CASE` on text compares as text, so `'5'` is not inside `1 to 10`
- the same value twice in one `OF`, or in two different `CASE`s
- a `CASE` with a `GOTO` or a label inside it

#### `RepeatedTest` - the same test written twice

Group `lint-repeated-test`, on. `--nogroup=lint-repeated-test` turns it off.

A test written twice, where the second one can never matter.

    if n = 1
      x = 1
    ! #Possible bug: this test is the same as an earlier one in this IF, so this branch never runs
    elsif n = 1
      x = 2
    end

**Reported**

- **In one IF:** an `ELSIF` whose test is written the same as the `IF`'s own test, or as an earlier
  `ELSIF`'s of the same `IF`. The first of the two always wins, so the later branch never runs. The `IF` must be
  written over several lines, with each `ELSIF` first on its line. The comment goes above that `ELSIF`.
- **In one condition:** the condition of an `IF`, `ELSIF`, `WHILE` or `UNTIL` holds the same test twice, joined
  by `OR` - or twice joined by `AND` - as in `if a = 1 or b = 2 or a = 1`. The comment goes above the statement,
  above its first line when it runs over several, and names the test. A test written three times is pointed
  out once.

"Written the same" means word for word: capitals in a name make no difference, a quoted constant must match
exactly, and `1 = a` is not counted as `a = 1`. The report gives the line of the earlier test.

**The comments**

    ! #Possible bug: this test is the same as an earlier one in this IF, so this branch never runs
    ! #Possible bug: a = 1 is tested twice in this condition

**Not reported**

- a test that holds a call that may answer differently each time (`Next() = 1` twice)
- a name that is not declared as data in the file - it may be a procedure called without brackets
- a test between the two that holds such a call
- a condition joined by `XOR`, or a repeat inside brackets or inside one side of an `OR` (`a and a or b`)
- two separate `IF`s with the same test

#### `LitLoneMark` - a character code or a repeat count left unfinished inside quotes

Group `lint-literal`, on. `--nogroup=lint-literal` turns it off.

Inside quotes a `<` starts a character code, as in `'<13,10>'`, and a `{` starts a repeat count, as in
`'*{20}'`. When one has a digit straight after it and what follows is not a whole code or count - the closing
`>` or `}` is missing, or something that is not a number stands between - the statement gets a comment.

    ! #Possible bug: a single < before a digit inside the quotes is not a character code - close it with >, or write < twice to mean the character
    s = 'line<13,10'

**Reported**

- a `<` or `{` inside quotes with a digit straight after it, not followed by a whole list of codes or a whole
  count. One comment for one statement.

**The comments**

    ! #Possible bug: a single < before a digit inside the quotes is not a character code - close it with >, or write < twice to mean the character
    ! #Possible bug: a single { before a digit inside the quotes is not a repeat count - close it with }, or write { twice to mean the character

**Not reported** - correct, or ordinary text

- a `<` or `{` with no digit after it (`'<br />'`, `'a < b'`, `'{name}'`)
- the character written twice (`'<<13'`)
- a whole list of codes, in decimal or ending in `h`, `b` or `o` (`'<13,10>'`, `'<0Dh,0Ah>'`); a whole count
  (`'*{20}'`)
- strings in comments, and inside a `COMPILE` or `OMIT` block

#### `SameBranches` - an `IF` whose two halves hold the same code

Group `lint-same-branches`, on. `--nogroup=lint-same-branches` turns it off.

Whatever the test says, the same lines run, so one half was probably meant to differ.

    ! #Possible bug: both halves of this IF hold the same code - was one meant to differ?
    if a
      x = 1
    else
      x = 1
    end

**Reported**

- a plain two-way `IF` - one `ELSE`, no `ELSIF` - written as a block, with the `ELSE` on a line of its own and
  the `END` at the start of a line, or all on one line: `if a then x = 1 else x = 1.` The two halves must match
  line for line: names in any case, string constants exactly. Comments do not count, so the same code under two
  different comments is pointed out.

Where `HoistCommonBranchCode` has already moved every line of both halves to below the `END`, it leaves the
comment above the `IF` itself, worded `held the same code`; turning `lint-same-branches` off turns that off too.

**The comments**

    ! #Possible bug: both halves of this IF hold the same code - was one meant to differ?

**Not reported**

- two empty halves, or the same lines in another order
- halves that differ by a blank line or a line holding only a comment
- an `IF` that is one of the choices of an `EXECUTE`
- a block `IF` with a statement on the `IF` line after `THEN`
- an `IF` inside a `COMPILE` or conditional `OMIT` block

#### `DeleteInLoop` - a `DELETE` that makes a loop skip rows

Group `lint-delete-in-loop`, on. `--nogroup=lint-delete-in-loop` turns it off.

In `loop i = 1 to records(q)` with `get(q, i)` and then `delete(q)`, deleting row `i` moves the next row into its
place, and the loop goes on to `i + 1` without looking at it. It only shows when two rows next to each other are
both deleted. Counting down - `loop i = records(q) to 1 by -1` - is the usual way to put it right.

    loop i = 1 to records(q)
      get(q, i)
      if q.gone
        ! #Possible bug: delete(q) in a loop counting up through q skips the row after each one deleted - count down (to 1 by -1)
        delete(q)
      end
    end

**Reported**, when all of this is there:

- the loop line ends `to records(q)` with no `BY`, and `q` is declared as a queue;
- `get(q, i)` by the loop's own counter stands in the loop itself, not inside an `IF`, before the `DELETE`;
- the `DELETE` is in the loop itself or in an `IF` or `CASE` in it.

The comment goes above the line the `DELETE` is on.

**The comments**

    ! #Possible bug: delete(q) in a loop counting up through q skips the row after each one deleted - count down (to 1 by -1)

**Not reported** - where the code may already allow for it, or the row deleted may not be row `i`

- a `BREAK`, `RETURN` or `EXIT` after the `DELETE` in the same block
- a store into the counter anywhere in the loop, such as `i -= 1`, or in a routine the loop calls with `DO`
- the counter passed to a procedure that takes it by address (`*LONG`), or to a method, or to a procedure
  declared in another source file: it may change the counter
- a counter that is not a plain variable of the procedure itself - module or global data, or a parameter -
  in a loop that calls anything other than Clarion's own procedures: any of them may change it
- a `DO` of a routine that itself `DO`es another, or that holds an `INCLUDE` line
- an `INCLUDE` line in the loop: the code it brings in is not read, and may change the counter or the row
- another `GET` on the queue between the two
- a `DELETE` inside a second loop inside this one; a `GOTO` or a label in the loop
- a method, `x.Delete(...)`; a `FILE`; a name whose declaration is not in view
- a file that has a procedure of its own named `DELETE`, `GET` or `RECORDS`

#### `SelfCompare` - a variable compared with itself, or assigned to itself

Group `lint-self-compare`, on. `--nogroup=lint-self-compare` turns it off.

    ! #Possible bug: n is compared with itself - the answer is always the same
    if n = n then x = 1.

**Reported**

- **Assigned to itself:** a whole statement `x = x`, where both sides are written the same - a name, a field
  (`g.n = g.n`) or an element (`a[i] = a[i]`); capitals make no difference.
- **Compared with itself:** in the condition of an `IF`, `ELSIF`, `WHILE` or `UNTIL`, the two sides of one
  comparison are written the same, as in `if a > 0 and b <> b`. A side ends at the next comparison, `AND`, `OR`,
  `XOR`, `NOT`, bracket or comma.

The comment goes above the statement - above its first line when it runs over several. The report says whether
the test is always true or never true.

**The comments**

    ! #Possible bug: n is compared with itself - the answer is always the same
    ! #Possible bug: total is assigned to itself - the line does nothing

**Not reported**

- `x += x` and `x = x + 1`, which do something; `n = n + 1` and `a = b and b = a`
- a side that holds a call or a property (`Next() = Next()` may differ each time)
- a name that is not declared as data in the file - it may be a procedure called without brackets
- a comparison inside the brackets of a call such as `CHOOSE`
- a `REAL`, `SREAL`, `BFLOAT4` or `BFLOAT8` compared with itself
- a side that does not begin with a name (`1 = 1`)

#### `NumberText` - a number compared with a text that has no digits

When one side of a comparison is a number, Clarion compares as numbers, and a text with no digits counts as 0. So
`if Status = 'Active'`, with `Status` a `BYTE`, is true when `Status` is 0 - whatever the text was meant to stand for.

    ! #Possible bug: Status is a BYTE compared with the text 'Active' - the compare is numeric, and a text with no digits counts as 0, so this tests Status = 0
    if Status = 'Active'

Compare the number with the number the text stands for, or compare a `STRING` field with the text.

**Reported:** `=`, `<>` or `~=` between a variable or field declared `BYTE`, `SHORT`, `USHORT`, `LONG`, `ULONG`,
`SIGNED`, `UNSIGNED`, `REAL`, `SREAL`, `DECIMAL` or `PDECIMAL` and a text in quotes that holds a letter and no
digit, either way round. The declaration may be in the file, or in the program's main module.

**Not reported:** a store (`Status = 'Active'` as a line of its own); a text with a digit in it; a blank text (a
number compared with `''` is `StringAsFlag`'s); a text that is a number in hexadecimal, such as `'FFh'`; a sum, a
joined text, a call, an element of an array, a field written with a dot; a comparison with `NOT` in front.

Group `lint-number-text`, on. `--nogroup=lint-number-text` turns it off.

#### `TextTooLong` - a string compared with a text too long for it

Two texts are compared with the shorter one padded with spaces. A `STRING(2)` holds two characters, so it is
never equal to `'ABC'`: `=` is never true, and `<>` is always true.

    ! #Possible bug: Grade holds 2 characters and is compared with 'ABC', which has 3 - the two are never equal, so this is never true
    if Grade = 'ABC'

**Reported:** `=`, `<>` or `~=` between a variable or field declared in the file as `STRING(n)`, `CSTRING(n)` or
`PSTRING(n)` and a text in quotes with more than spaces past what it holds. A `CSTRING(n)` and a `PSTRING(n)`
hold one character fewer than n.

**Not reported:** a text that fits, or that has only spaces past the size; a store; a piece of the string
(`Grade[1]`); a joined text; a string whose size is written as a name, one declared `LIKE` another, or an array;
a program that sets its own collating sequence (`--colseq=custom`).

Group `lint-text-too-long`, **on**. `--nogroup=lint-text-too-long` turns it off.

#### `UnknownControl` - an `OF` for a control the window does not have

`FIELD()`, `ACCEPTED()`, `SELECTED()` and `FOCUS()` answer with a control of the window the `ACCEPT` loop is
reading. An `OF` that names a control this window does not have is never chosen - or it is chosen for another
control that happens to have the same number.

    case field()
    ! #Possible bug: ?Savee is not a control of Window, the window this procedure declares - a mistyped name, or a control of another window?
    of ?Savee

**Reported:** in a procedure that declares one `WINDOW` or `APPLICATION` in its own data, an `OF` or `OROF` with
one control name alone, in a `CASE` on `FIELD()`, `ACCEPTED()`, `SELECTED()` or `FOCUS()` in its code or its
routines, when no `USE` of the window gives a control that name. `USE(?Save)` gives `?Save`, `USE(CUS:Name)`
gives `?CUS:Name`, `USE(Rec.City)` gives `?Rec:City` and `USE(Total[2])` gives `?Total_2`; a name in the third
place of a `USE`, as in `USE(ok,,?MyOk)`, names its control too. A program's own code is read the same way, with the
one window the program declares, and the comment then says `the window this program declares`.

**Not reported:** a procedure with more than one window, or with a reference to a window; one that `INCLUDE`s a
file, or calls `CREATE`; a window with a `USE` that is not one of those forms; a name that another window in the
file gives a control, since the procedure may open that window as well; a name the program declares itself, or
that an `INCLUDE`d file may; a range, `of ?A to ?B`; the code of a class's methods. In a program's own code, nothing is said when the file
calls `CREATE` anywhere, or has an `INCLUDE` line or a `MODULE` that is not a `.dll` or a `.lib`.

The same event, or the same control, in two `OF`s of one `CASE` is `DeadCaseValue`'s.

A frame's toolbar sends the events of its buttons to the MDI window in front, under the frame's names, and that
window may handle them on purpose - so this one is off.

Group `lint-unknown-control`, **off**. `--group=lint-unknown-control` turns it on.

#### `GetKeyUnset` - a `GET` by a field that was not set first

`get(Q, Q.Id)` finds the first row whose `Id` holds what the buffer's `Id` holds. Straight after another `GET`,
an `ADD` or a `PUT`, the buffer holds that row - after a `GET` that failed, the row it held before - so the `GET`
finds it again, or an earlier row with the same value.

    get(CustQ, 1)
    ! #Possible bug: CustQ.Id is not set between the GET above and this GET - this GET looks for the value the buffer already holds, so it finds that row again, or an earlier one with the same value
    get(CustQ, CustQ.Id)

Put the value to look for into the field first: `CustQ.Id = wantId`.

**Reported:** a `GET` that begins its line, by one field of a `QUEUE` or several, each written as the queue's
name, a dot and the field, with or without a sign, when the line before it - blank lines and comment lines apart -
is one `GET`, `ADD` or `PUT` of the same queue and nothing else.

**Not reported:** any other line between the two; a label in front of the `GET`; a line carried on with `|`; two
statements on the line before; two arms of an `EXECUTE`, which runs only one of them; a field written with the
queue's prefix, `CQ:Id`, which may be a variable that holds a row number; a `GET` by a number.

Finding the first row with the same value as the row in hand is sometimes what is meant, so this one is off.

Group `lint-get-key-unset`, **off**. `--group=lint-get-key-unset` turns it on.

#### `CloseParameter` - the caller's file closed, or its queue emptied

A `FILE` or a `QUEUE` passed to a procedure is the caller's own. A `CLOSE`, `FREE` or `DISPOSE` of it inside the
procedure closes, empties or frees the caller's, and the caller carries on with it after the call.

    ! #Note: pFile is the caller's file - this CLOSE closes it for the caller too, and this procedure does not open it
    close(pFile)
    ! #Note: pList is the caller's queue - this FREE empties it for the caller too, and nothing is added to it here
    free(pList)
    ! #Note: pList is the caller's queue - this DISPOSE frees it under the caller, who may still use it
    dispose(pList)

**Reported:** a parameter declared `FILE`, `QUEUE`, or a `QUEUE` type the file declares, with or without `*` or
`&`, given to `CLOSE`, `FREE` or `DISPOSE` as a statement in the procedure's code or its routines.

**Not reported:** a file the procedure also `OPEN`s, `SHARE`s or `CREATE`s; a queue it `ADD`s or `APPEND`s to, or
gives another value with `&=`; a parameter it hands to another procedure; a procedure whose name holds `CLOSE`,
`FREE`, `DISPOSE`, `EMPTY`, `CLEAR`, `RESET` or `KILL`; a procedure that `INCLUDE`s a file, or declares a `CLASS`
of its own, whose methods can use its parameters; a method.

A procedure whose job is to close or empty what it is given does it on purpose, so this one is off.

Group `lint-close-parameter`, **off**. `--group=lint-close-parameter` turns it on.

#### `IndexRange` - a subscript past the end of its array or string

An array declared `DIM(12)` has the elements 1 to 12, and a `STRING(20)` or a `CSTRING(20)` the positions 1 to 20
(a `PSTRING(20)` 0 to 19: position 0 is its length, which takes one of the 20 places). A subscript outside that range reads, or overwrites, whatever
lies next to it in memory - the next field of a `GROUP` or a queue, or another variable. A program built without
index checking, the usual release build, does this without a word, even for `Totals[13]` written as a number;
only a build with index checking on refuses the number, or stops when the program gets there.

    Totals   LONG,DIM(12)
      ...
      ! #Possible bug: Totals[13] is past the end of Totals - it is declared DIM(12)
      Totals[13] = 0

      loop i = 1 to 13
        ! #Possible bug: Totals[i] is past the end of Totals on the last pass - this LOOP takes i to 13, and Totals is declared DIM(12)
        Totals[i] = 0
      end

**Reported**

- **A number:** a subscript written as a number, or a sum of numbers, outside the declared size: `Totals[13]`,
  `Totals[0]`, `Name[21]` on a `STRING(20)`, the end of a slice such as `Name[5 : 25]`, or `Grid[1, 4]` on an
  array declared `DIM(2,3)`.
- **A slice that ends before it starts,** such as `Name[5 : 3]`. No build stops it, and what it reads is not
  empty.
- **A loop counter:** the subscript is the counter of the `LOOP` the line stands directly in, alone or plus or
  minus a number, and the loop's ends are numbers, `SIZE(x)`, `LEN(x)` of a `STRING`, or `MAXIMUM(x, n)`, plus or
  minus numbers. The first pass is reported when nothing earlier in the loop can skip the line or change the
  counter. The last pass is reported only when nothing in the loop can end it early - `BREAK`, `RETURN`, `EXIT`,
  `GOTO`, a `DO`, an `UNTIL` or `WHILE` at its end - or change the counter. `SIZE()` of an array is its size in
  bytes, so `loop i = 1 to size(Totals)` over a `LONG,DIM(12)` runs to 48.
- **The counter after its loop:** the line comes straight after the `END` of the counter's `LOOP`, and the loop
  has no `BREAK`. A loop that runs to its end leaves its counter one step past the last value: `i` is 13 after
  `loop i = 1 to 12`.

**The comments**

    ! #Possible bug: Totals[13] is past the end of Totals - it is declared DIM(12)
    ! #Possible bug: Totals[i] is before the start of Totals on the first pass - this LOOP starts i at 0, and Totals is declared DIM(12)
    ! #Possible bug: Totals[i] is past the end of Totals - i is 13 after the LOOP above has run to its end, and Totals is declared DIM(12)

**Not reported**

- a subscript that is any other variable, a call, or a product
- a line inside an `IF`, a `CASE` or another `LOOP` within the loop, or after `THEN` or `ELSE`; and a line where
  `AND`, `OR`, `XOR` or `CHOOSE` comes before the subscript, which may then not be read
- an array or a string whose size is written as a name, such as `DIM(MaxItems)`; one declared twice, `LIKE`
  another, as a reference, `OVER` another variable or with another variable `OVER` it, as a parameter, or inside
  a structure that has a `DIM`
- `DIM(1)`, which is often the start of a block of memory longer than declared
- a field reached through a dot, such as `Grp.Totals[13]`
- `ADDRESS(Totals[13])`, which reads nothing
- a loop whose counter is not a whole-number variable of the procedure, or has another name through `&=` or
  `ADDRESS`
- a loop with a `COMPILE` or `OMIT` block, an `INCLUDE` or a label in it
- the end of a loop that calls `SIZE`, `LEN` or `MAXIMUM` in a file that has a procedure of its own with that name,
  or may have one in an included file the tool did not read or could not find (Clarion's own headers and
  `StringTheory.inc` declare none)

Group `lint-index-range`, on. `--nogroup=lint-index-range` turns it off.

#### `InstringOrder` - an `INSTRING` that can never find anything

Group `lint-instring-order`, on. `--nogroup=lint-instring-order` turns it off.

`INSTRING` looks for its **first** argument inside its **second**. A `STRING(20)` used as it is always holds 20
characters - its trailing spaces with it - so it is never found inside a shorter text, and the answer is always 0.
Most often the two arguments have changed places.

    ! #Possible bug: instring looks for its first argument inside its second - Name holds 20 characters and 'abc' only 3, so this is always 0. Were the two meant the other way round?
    if instring(Name, 'abc', 1, 1)

**Reported:** an `INSTRING` whose first argument is a text in quotes, or a name declared `STRING(n)`, and whose
second is a text in quotes, or a name declared `STRING(n)`, `CSTRING(n)` or `PSTRING(n)`, when the first is
longer than the most the second can hold.

**Not reported:** `instring(c, 'aeiou', 1, 1)`, which asks whether `c` is one of the letters, when `c` may be one
character; `CLIP()` of a name, a `CSTRING` or a reference as the first argument, whose length changes; a slice, a
call or a sum as either argument; a size written as a name; a name declared twice; `x.instring()`, a method.

#### `InstringStep` - an `INSTRING` with its step left out

Group `lint-instring-step`, on. `--nogroup=lint-instring-step` turns it off.

With its step left out, `INSTRING` moves along by the length of what it looks for. That is right for a table of
entries of one width, such as `'JANFEBMAR...'`, and wrong for an ordinary search, which then looks at only some of
the places the text could be. And what it answers is the number of the step that found it, not the position: with
a step of 1 the two are the same.

    ! #Possible bug: instring with no step moves along by the length of 'ab', 2 characters at a time: it finds 'ab' only where it starts at position 1, 3, 5 and so on, and answers the number of the step that found it, not the position - instring('ab', Line, 1, 1) looks at every position and answers the position
    p = instring('ab', Line)

**Reported:** `INSTRING` with two arguments, the first a text in quotes of two characters or more, and the second a
name that is not declared with a value of its own.

**Not reported:** a text in quotes as the text searched, or a name declared with a value, such as
`Months STRING('JANFEBMARAPRMAYJUNJULAUGSEPOCTNOVDEC')` - a table, searched by the width of its entries on purpose;
a name as the first argument, such as `instring(Mon, MonthStr)`, which is how a table is looked up;
a call that can never find anything, which `InstringOrder` reports; `x.instring()`, a method.

#### `OmittedUnchecked` - a parameter that may be left out, used without a test

Group `lint-omitted-param`, on. `--nogroup=lint-omitted-param` turns it off.

A parameter written between `<` and `>` may be left out by the caller. One passed by value is then given a blank or
a 0. A number passed by address - `*LONG`, `*REAL` and the like - or an object
has nothing behind it, and using it stops the program, so the procedure has to test `omitted()` first.

    Report  PROCEDURE(STRING pTitle, <*LONG pCount>)
      CODE
      ! #Possible bug: pCount can be left out by the caller, and nothing in Report tests omitted(pCount) - a number passed by address, or an object, that is left out has nothing behind it, and using it stops the program
      pCount += 1

**Reported:** the first use of such a parameter - in the code or a routine - when no `omitted()` test of it stands
anywhere in the procedure. The `<` and `>` are read from the `PROCEDURE` line, or, when it does not write them, from
the procedure's one prototype in a `MAP` of the same file.

**Not reported:** a parameter tested with `&=` anywhere in the procedure, such as `if pC &= NULL`; a parameter
passed by value; a `*STRING`, which reads as blank when it is left out, and a
`QUEUE`, `FILE` or `GROUP`; a procedure with an `omitted()` or `address()` test of the parameter
anywhere, or `omitted()` of a number; the parameter handed whole to a procedure or a method of the program's own,
which may take it as one that can be left out too; a method whose `PROCEDURE` line does not write the `<` and `>`;
a procedure with a class of its own, or an `INCLUDE` in its code.

#### `RefCompare` - `=` where `&=` was meant, on a field or between two references

Group `lint-ref-compare`, on. `--nogroup=lint-ref-compare` turns it off.

The places `RefAssign` leaves alone: a reference that is a field of a class or a structure, and two references
compared in a test. A plain `=` works on what a reference points at; `&=` tests or sets the reference itself.

    ! #Possible bug: self.Lines = NULL does not test the reference - self.Lines &= NULL does
    if self.Lines = NULL then self.Lines &= NEW LineQ.

**Reported:** a field written with its owner, such as `self.Lines` or `Cust.Orders`, that its class or structure
declares with `&`, followed by `= NULL`, `<> NULL` or `~= NULL` in a test, or `= NULL` as a line of its own; and a test
`a = b` or `a <> b` where both are references to objects of a class. Two queue references compared that way compare
their rows, which may be meant, and are not reported.

**Not reported:** a field that cannot be told for sure - declared twice, through `LIKE`, or in a structure whose
declaration is not in the text read; a plain name, which `RefAssign` reads; `&=` itself.

#### `BareConstantTest` - a constant standing alone in a test

Group `lint-bare-constant`, on. `--nogroup=lint-bare-constant` turns it off.

A comparison is worked out before `AND` and `OR`, so `Code = 'A' or 'B'` means `(Code = 'A') or 'B'`. The `'B'` is
tested by itself: a text that is not blank, or a number that is not 0, is true, so the whole test is always true.

    ! #Possible bug: 'B' stands alone after OR - a text that is not blank is always true, so this whole test is always true. Write the comparison again: Code = 'B'
    if Code = 'A' or 'B'

**Reported:** in the test of an `IF`, an `ELSIF`, a `loop while` or a `loop until`, a text in quotes or a number
standing right after `OR` or `AND`, with nothing after it but `THEN`, `OR`, `AND`, a closing bracket or the end of the
test - or standing first, followed by `OR` or `AND`. After `OR` a true constant makes the test always true and a
false one adds nothing; after `AND` a false constant makes it always false and a true one adds nothing. Inside brackets,
or in a test that mixes `AND` and `OR`, the comment says "this part of the test" instead of "this whole test".

**Not reported:** a test that is one constant and nothing else, such as `if 0` or `loop while 1`, and a number first in
a test, such as `if 0 and Ready` or `if 1 or Debugging` - a switch written on purpose; a bracket that follows `=` or
another operator, as in `Code = ('A' or 'B')`; a name, even one that
stands for a constant; a constant inside the brackets of a call, such as `inlist(Code, 'A', 'B')`; a constant followed
by anything else, as in `or 2 = n`; a negative number; `XOR`. A text of digits, such as `'0'`, is a text: true
unless it is blank.

#### `EndlessLoop` - a `LOOP` with no way out

Group `lint-endless-loop`, on. `--nogroup=lint-endless-loop` turns it off.

A `LOOP` with no `WHILE`, `UNTIL`, `TIMES` or count runs until something inside it leaves. When nothing can, it never
ends. Most often the line that would leave is missing, such as `if errorcode() then break.` after a `NEXT`.

    ! #Possible bug: nothing leaves this LOOP - it has no BREAK, RETURN or GOTO, so once it starts it never ends
    loop
      next(Orders)
      Total += ORD:Amount
    end

**Reported:** a `LOOP` with nothing after it on its line, closed by `END` or a dot, whose lines - and the blocks
inside them - hold no `BREAK`, `RETURN`, `EXIT` or `GOTO`.

**Not reported:** a loop whose lines hold `HALT`, `STOP` or `ASSERT`; a `DO`, whose routine may `RETURN`; an
`INCLUDE`; an `ACCEPT`; a call of a procedure or a method of the program's own, which may end the program; `SLEEP`
or `YIELD`, which a loop meant to run until the program ends uses to wait; a loop in, or holding, a `COMPILE` or
`OMIT` block.

#### `ZeroDivisor` - a division by a value that is 0

Group `lint-zero-divisor`, on. `--nogroup=lint-zero-divisor` turns it off.

    loop i = 0 to 9
      ! #Possible bug: i is 0 on the first pass of this loop, and this line divides by it - Clarion gives 0 for it with no error, a REAL gives infinity, and % of whole numbers stops the program
      Share = Total / i
    end

    if Count = 0
      ! #Possible bug: Count is 0 here, after the test above, and this line divides by it - Clarion gives 0 for it with no error, a REAL gives infinity, and % of whole numbers stops the program
      Average = Total / Count
    end

**Reported:** `/` or `%` followed by one name, when that name is
- the counter of `loop i = 0 to ...`, counting up, in a line of the loop's own - not inside an `IF` or another block
  in it - with no `CYCLE`, `BREAK`, `RETURN`, `GOTO`, `DO` or change of the counter above it in the loop; or
- a number the procedure declares for itself - or, in a program's own code, one the program declares - in a line that runs when `if n = 0`, `if ~n` or `if not n` is true -
  not inside a block there - with nothing above it there that changes it or calls a procedure of the program's own.

**Not reported:** after `if n = 0`, anything after an `ACCEPT` or an `UPDATE`, where a window control may set `n`; an `n`
that a control `USE`s, that another declaration lies `OVER`, whose `ADDRESS()` is taken or that a reference is pointed
at; `if ~n` for a `REAL` or a `DECIMAL`; a line that holds `CHOOSE`, which works out only the value it picks; a division inside the test of an
`IF` or a `LOOP`; a divisor of more than one name; a parameter, a reference or a field as the name; in a procedure, a
variable the program declares. In a program's own code, nothing is said of a division when, between the test `if n = 0` and it, there is a line such as `MESSAGE` or
`YIELD`, which lets other code run, or when the file has an `INCLUDE` line or a `MODULE` that is not a `.dll` or a `.lib`.

#### `WholeProduct` - a product worked out as a `LONG` before it is stored

Group `lint-whole-product`, **off**. `--group=lint-whole-product` turns it on.

Clarion works out `Qty * Price` in the type of its two numbers, and only then stores the answer. A `REAL` or a
`DECIMAL` on the left does not make the product larger, so with two `LONG`s a product past 2,147,483,647 comes out
wrong.

    ! #Hint: Qty * Price is worked out as a LONG before it is stored in Total, so a product past 2,147,483,647 comes out wrong although Total could hold it - Total = Qty, then Total = Total * Price, works it out in Total's own type
    Total = Qty * Price

**Reported:** a line `t = a * b`, or a longer row of `*`, where `t` is a `REAL`, `SREAL`, `DECIMAL` or `PDECIMAL`,
every factor is a name declared `BYTE`, `SHORT`, `USHORT`, `LONG` or `SIGNED` or a whole number written out - at
least two of them names - and the largest product those types allow is past 2,147,483,647.

**Not reported:** anything but `*` on the right; a `ULONG`, a `REAL` or a `DECIMAL` among the factors; two `SHORT`s,
or any pair whose product always fits; a whole-number variable on the left.

Most such products are small, so this is a hint, and off.

#### `FormatWidth` - `FORMAT()` with a picture too narrow for a `DECIMAL`

Group `lint-format-width`, **off**. `--group=lint-format-width` turns it on.

A `DECIMAL(p,s)` holds `p - s` digits before its point and `s` after it. A number picture with fewer shows a larger
value as a row of # signs, or the value rounded. The same as `PictureDisplay` says of a window control, for `FORMAT()` in code.

    ! #Note: format(Amount, @n6.2) shows 3 digits before the point, and Amount holds 7 - a larger value comes out as a row of # signs
    Line = format(Amount, @n6.2)

**Reported:** `format(x, @n...)` where `x` is declared `DECIMAL(p,s)` or `PDECIMAL(p,s)` with numbers, and the picture
shows fewer digits before the point, or fewer places, than `x` holds.

**Not reported:** any other type - a `LONG` holding a day of the month is rightly shown with `@n02`; a picture with a
grouping mark, a currency or anything else not read; `x.format()`, a method.

A short picture is often meant, so this is a note, and off.

#### `UnboundRef` - a reference used and never pointed at anything

Group `lint-unbound-ref`, on. `--nogroup=lint-unbound-ref` turns it off.

A reference starts as NULL, and stays so until `&=` points it at something. Using it before that - a field, a
method, a row, its value - uses nothing.

    LoadLines  PROCEDURE()
    Lines        &LineQ
      CODE
      ! #Possible bug: Lines is a reference, and nothing in LoadLines points it at anything - it is NULL here. Point it at something first, with Lines &= ...
      free(Lines)

**Reported:** a reference declared in the data of a procedure or a method, outside any `GROUP`, `QUEUE` or `CLASS`,
when nothing in the procedure - its routines included - writes `&=` after its name. The comment goes above its first
use. A reference declared by a program and used in its own code is reported when nothing in the file points it at anything.

**Not reported:** a parameter; a field of a structure; a reference declared `STATIC` or `THREAD`, which keeps what an
earlier call pointed it at; one declared twice, `EXTERNAL`, `OVER` or with `DIM`; a reference handed whole to a procedure or a
method of the program's own, or named in another declaration, `CLEAR()` or `ADDRESS()`; a procedure with a class of its own, or an `INCLUDE` in
its code. `DISPOSE()` of it is not a use. Nor a program's reference when the file has an `INCLUDE` line, or a `MODULE` that is not a `.dll`
or a `.lib`: code in another file may point it at something.

#### `NoReturnValue` - a procedure that can end without its value

Group `lint-no-return-value`, on. `--nogroup=lint-no-return-value` turns it off.

The compiler says nothing when the code of a procedure that returns a value can reach its end without a `RETURN`
of one. What the caller then gets is whatever was left over - one number in a Release build, another in a Debug
build - and a procedure that returns a `STRING` stops the program.

    Total   PROCEDURE(LONG pFrom),LONG
      CODE
      if pFrom > 0
        return pFrom * 2
      end
      ! #Possible bug: Total returns a value, and its code can reach the end after this line without a RETURN - the compiler does not say so, and the caller gets whatever was left over, which differs between builds
      Count += 1

**Reported:** a procedure or a method whose one prototype returns a value, when the last line of its code - before
its first `ROUTINE` - is not a `RETURN`, but an assignment or a call: once it has run, the code reaches its end.

**Not reported:** a last line that is a block - an `IF`, a `CASE`, a `LOOP`, an `EXECUTE` - which may return on every way
through it; a `GOTO`, a `DO`, `HALT` or `STOP`; a last line that never runs because a `RETURN` stands just above it, or
an `IF` or a `CASE` with an `ELSE`, every branch of which ends in a `RETURN` or a `GOTO`; a
procedure with more than one prototype, or none in the file; code that holds an `INCLUDE` or a `COMPILE` or `OMIT` block.

#### `NextNoSet` - `NEXT` with no `SET` after the file is opened

Group `lint-next-no-set`, on. `--nogroup=lint-next-no-set` turns it off.

A file that has just been opened has no place to read from. `NEXT` and `PREVIOUS` read on from where a `SET` or a
`RESET` put them; without one they find no record and post error 33, Record Not Available, so a loop that reads the
file ends at once.

    open(Orders)
    loop
      ! #Possible bug: next(Orders) has no SET before it - this procedure opens Orders and nothing in it says where to read from, so NEXT finds no record and posts error 33 - unless Orders was open already: then the OPEN fails with error 52 and NEXT reads on from where it was. Write SET(Orders) or a SET of one of its keys first
      next(Orders)
      if errorcode() then break.
    end

**Reported:** `NEXT(f)` or `PREVIOUS(f)`, `f` a `FILE`, in a procedure that opens `f` with `OPEN` or `SHARE` earlier in
its own code - not in a routine, and not inside an `IF`, a `LOOP` or another block. Once for each file in a procedure. A program's own code
is read as well, but not a read below a `START`: the new thread may set where to read from.

**Not reported:** when a `SET` or a `RESET` anywhere in the procedure, its routines included, names the file, a key
written with the file's prefix, or something that may be one of its keys - a key with no prefix, a `VIEW`, a name the
tool cannot read; when the procedure gives the file a `SELECT` with `Orders{PROP:SQL} = '...'` or
`Orders{PROP:SQLRowSet} = '...'` - `NEXT` then reads its rows, and a `SET` would throw them away; when a procedure or
a method of the program's own is called between the `OPEN` and the read,
or an object is made there with `NEW` - its `Construct` method may set where to read from; a `VIEW` read with
`NEXT`; code that holds an `INCLUDE` or a `COMPILE` or `OMIT` block; a program with a procedure of its own named
`Open`, `Share`, `Set`, `Reset`, `Next` or `Previous` - the one that name then calls.

#### `ClockMidnight` - a time from `CLOCK()` that goes wrong at midnight

Group `lint-clock-midnight`, on. `--nogroup=lint-clock-midnight` turns it off.

`CLOCK()` gives the time of day in hundredths of a second, counted from midnight, and starts again each day. A
reading taken before midnight, taken from one made after it, comes out below 0: a progress line shows a wrong time,
and a loop that waits until the difference is large enough waits until the same time the next day.

    start = clock()
    do LongJob
    ! #Possible bug: clock() - start is below 0 when midnight comes between the two readings - CLOCK() counts hundredths of a second from midnight and starts again each day. Add 8640000 when the difference is below 0
    taken = clock() - start

**Reported:** `clock() - name`, and `a - b` where `a` and `b` are variables the procedure stores nothing in but
`clock()`. A program's own code is read as well.

**Not reported:** a procedure, its routines included, that holds the number 8640000 or 8640001 - the hundredths in a
day - or a product of whole numbers that comes to one of them, such as `24 * 60 * 60 * 100`, or a name that is an
`EQUATE` of one of them, such as `TicksPerDay EQUATE(8640000)`, or that calls `TODAY()`: any of these may be the
allowance. A name whose declaration the run cannot see - one declared in an included file, or in a file the run does
not read - may also be such an `EQUATE`, so nothing is reported when the procedure adds it, takes it away or uses it
with `%`, or stores it whole in a variable that can hold a day's hundredths (a `LONG`, not a `BYTE`) or gives it to
one as its first value. `TRUE` and `FALSE` do not count. In a `MEMBER` module such a name is looked up in its program
module first: an `EQUATE` there of another number, or a variable, is reported as usual. An `EQUATE` whose value is
not one whole number, such as a member of an `ITEMIZE`, counts as a name whose declaration the run cannot see. Also
not reported: a number taken from `clock()`; an `EQUATE` taken from `clock()`; a name declared with a day's hundredths
as its first value, as in `Day LONG(8640000)`, when the procedure uses it; a procedure that tests which of the two readings
is the later one, as in `if clock() >= start and clock() - start < 5`; in a program's own code, a variable that a
procedure in the file stores anything but `clock()` in; a name with a bracket
or a dot after it; a program with a procedure of its own named `Clock` (a method named `Clock` does not count: it is
called on its object, never by its name alone).

#### `RealEquals` - an `SREAL` tested for an exact fraction

Group `lint-real-equal`, on. `--nogroup=lint-real-equal` turns it off.

An `SREAL` keeps a number in binary to about seven digits. It holds 0.5 or 0.25 exactly, but 0.1 only nearly, and
the number in the test is compared as a `REAL`, to about fifteen digits - so `Rate = 0.1` is false even straight after
`Rate = 0.1`. `ROUND()` to the places written gives a `DECIMAL`, which compares exactly.

    Rate = 0.1
    ! #Possible bug: Rate = 0.1 tests an SREAL for an exact fraction - it keeps about seven digits, and 0.1 is compared as a REAL, so the two differ even where 0.1 was stored in it. Compare round(Rate, 0.1) = 0.1 instead
    if Rate = 0.1

**Reported:** `name = number` or `name <> number` in a test, where the name is an `SREAL` or a `BFLOAT4` and the
number has a fraction of one to nine places that binary cannot hold exactly. A program's own code is read as well.

**Not reported:** a `REAL` or a `BFLOAT8`, which compares equal to a number such as 0.3 even when it was worked out
by adding 0.1 three times; a fraction binary holds exactly, such as 0.5, 0.25 or 0.125; a whole number; a `DECIMAL`;
a name or a number with an operator, a bracket or a dot next to it; a store - an assignment, the start of a `LOOP`
(`loop s = 0.1 to 1.0 by 0.1`), a store on a debug line (`? s = 0.3`) - and a default value on a `PROCEDURE` line.

#### `LoopCounterSet` - a `LOOP` inside another with the same counter

Group `lint-loop-counter`, on. `--nogroup=lint-loop-counter` turns it off.

The counter of `loop i = 1 to n` is `i` itself. An inner `LOOP` that counts with the same name leaves it one past its
own limit, and the outer loop adds one to that and goes on from there - most often it stops after one pass, and the
rows after the first are never read.

    loop i = 1 to records(Files)
      get(Files, i)
      ! #Possible bug: i already counts the LOOP around this one - when this LOOP ends, i is past its own limit, and the outer loop goes on from there
      loop i = 1 to records(Fields)

**Reported:** `loop counter = start to limit`, with or without `BY`, inside a `LOOP` that counts with the same name.
Once for the outer loop. A program's own code is read as well.

**Not reported:** an inner loop that starts from the counter itself, `loop c = c to n`, which goes on from where the
outer one is on purpose; an inner loop followed straight away by `BREAK`, `RETURN`, `EXIT` or `HALT`, so the outer loop never
counts on; an inner loop followed straight away by a store that puts the counter back from a value that does not
name it - `keep = i` before the inner loop, `i = keep` after it. A value stored in a counter inside its own loop is
not reported: code does that to skip on or go back.
#### `PossibleOpenPairMore` - a `PUSHBIND`, a `SETTARGET` or a `HOLD` left in force

Group `lint-pairs-more`, on. `--nogroup=lint-pairs-more` turns it off.

Three more pairs, read in the same way as `PossibleOpenPair` reads its four: a procedure that opens one and closes it
further down, and a `RETURN` between that leaves first. The caller is left with this procedure's names bound, with
`TARGET` on another window or report, or with a record held that other users cannot change.

    pushbind()
    bind('Total', Total)
    if Total > 100
      ! #Possible bug: popbind - the PUSHBIND above is still in force, and this RETURN leaves without POPBIND
      return
    end
    popbind()

| Opened by | Closed by |
|---|---|
| `PUSHBIND` | `POPBIND` |
| `SETTARGET(x)` | `SETTARGET()`, or `SETTARGET` alone |
| `HOLD(file)` | `RELEASE(file)`, `PUT(file)`, `DELETE(file)` or `CLOSE(file)` |

**Reported and not reported** as for `PossibleOpenPair`, with two differences: after `HOLD`, the test of
`ERRORCODE()` that answers its failure is the one straight after the `GET`, `NEXT`, `PREVIOUS` or `REGET` that follows
it; and a `SETTARGET` of a window or a report the procedure declares is not reported, since its `RETURN` closes it.
A program's own code is not read: a `RETURN` there ends the program, so nothing is left in force.
