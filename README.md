# VitTransform - 3.0.0

**A safe, format-preserving code transformer for [Clarion](https://www.softvelocity.com/) source code.**

The project lives at <https://github.com/Geoff-Robinson/VitTransform> - releases, source, and
where to raise an issue.

You give VitTransform a list of rules (or switch on one of its built-in transforms), point it at your
`.clw`/`.inc` files, and it rewrites them - fixing patterns, flagging dead code, or tidying layout -
**without disturbing anything you didn't ask it to change.** Your comments, blank lines and indentation
are kept as you wrote them, with two exceptions: trailing comments are lined up into a column
(`--nogroup=cosmetic-aligncomments` turns that off), and where a line looks like a mistake a comment
line saying so is added above it (see [Possible bugs are pointed out](#6-possible-bugs-are-pointed-out)).

Its guiding rule is *when in doubt, do nothing*: if it can't prove a change is safe, it leaves the code
alone. It never deletes code it merely suspects of being dead - it comments it out, with a note saying
why.

Two programs ship together:

- **VitTransform.exe** - the command-line tool: transforms files, writes reports.
- **VitStyle.exe** - a visual companion: tick the transforms you want, watch a live
  before|after preview, and save your choices as a named profile the command line can replay.

Two rule files ship with it. **`vitrules.txt`** is the main one and does everything, layout included.
**`cosmetic.txt`** is a cut-down alternative that does layout *only* - see [The shipped rule files](#the-shipped-rule-files)
for which to use.

## Contents

**Getting started**
- [A note from the author](#a-note-from-the-author) - seven years of it, and why
- [Another note from the author - VitTransform Version 2](#another-note-from-the-author---vittransform-version-2)
- [Yet another note from the author - VitTransform Version 3](#yet-another-note-from-the-author---vittransform-version-3)
- [Install](#install)
- [Quick start](#quick-start) - running in one minute
- [FAQ](#appendix-f-faq) - the impatient reader's section. It lives at the back as Appendix F,
  but start there if you would rather have answers than an explanation
- [A few terms, in plain English](#a-few-terms-in-plain-english)

**Using it**
- [What it can do](#what-it-can-do)
- [Template exports (.txa)](#template-exports-txa---what-runs-and-what-is-refused)
- [Generated code with its .txa](#generated-code-with-its-txa---fix-only-your-embeds) - check the whole program,
  change only the code you wrote
- [`.clw` and `.inc` - what differs](#clw-and-inc---what-differs)
- [Choosing what runs: groups, choices, styles](#choosing-what-runs-groups-choices-styles)
- [`THOROUGH` - when the rules themselves need include expansion](#thorough---when-the-rules-themselves-need-include-expansion)
- [The shipped rule files](#the-shipped-rule-files)
- [VitStyle - the visual chooser and live preview](#vitstyle---the-visual-chooser-and-live-preview)

**Writing your own rules**
- [Writing rules](#writing-rules)
- [Your own rules, step by step](#your-own-rules-step-by-step) - where the file goes and how to switch it on

**Appendices - the reference material**
- [Appendix A: Command line](#appendix-a-command-line)
- [Appendix B: Every switch](#appendix-b-every-switch)
- [Appendix C: Built-in transforms](#appendix-c-built-in-transforms)
- [Appendix D: Rule file reference](#appendix-d-rule-file-reference)
- [Appendix E: Reading the comments in the source](#appendix-e-reading-the-comments-in-the-source) - only if you are changing VitTransform itself
- [Appendix F: FAQ](#appendix-f-faq) - the same FAQ linked above, kept here so the appendices are complete
- [Appendix G: Version history](#appendix-g-version-history) - what each release added, newest first

[License](#license)

---
## A note from the author

It's probably not too often that a product takes seven years of work before its first
release - but this is the case with VitTransform.

In fact its genesis can be traced many years earlier. I recall - probably around the turn of
the century - working on an app that had lots of instances of `left(clip(myString))` when
of course the coder actually meant `clip(left(myString))`. I started searching the generated
code and then going into the IDE to fix them, but it was laborious. So, I ended up exporting
the app to TXA and then writing a simple search and replace before importing the TXA into a
new version of the app.

Sometime later, I would look at code and then manually make changes - and the same changes
came up frequently. I thought "Wouldn't it be better to automate this?" and so started writing
code to make existing Clarion code more efficient. Some changes were almost trivial while
others were harder. I could look with my eyes at a variable and the code that used it and know
almost straight away if it should have AUTO on it - but getting code to examine all branches to
guarantee a variable is always written before it is read turns out to be harder than you might
think!

I had started transforming Clarion code directly on the `.clw` until in 2019 I decided that
splitting the code into tokens would make transformations easier, hence, VitTokenize was born.
This is the basis on which VitTransform works: things are split into tokens, these are
transformed, and then they are all put back together again at the end.

I worked on VitTransform off and on in my spare time - sometimes there would be a concentrated
burst for a few months and then a break while other things in life took precedence.

Initially when using VitTokenize, all my transformations were "hard coded" in Clarion code - so
I wondered "Wouldn't it be better if the rules, the transformations, were all just data in a
simple ASCII file". And so an "engine" was needed to parse the rules and implement them against
the selected code. This, of course, meant you could implement new rules without writing Clarion
code - you just needed to write the new rule. And this opened up the product so that *anybody*
could implement their own transformations - things I had not thought about.

That, in a nutshell, is how VitTransform came about. In the last few months I have used AI to
add new features and search for and fix bugs etc. I started with Gemini but ended up deciding
Claude was the better choice (for me at least - YMMV). Using AI can certainly make one more
productive - at the cost of the code often being sprinkled with AI artifacts and code that is
"not the way I would have done it!". But life is full of compromises.

VitTransform ships with standard rules that you can either use "as is", adapt, or write your
own. This README should give you all the details you need no matter how deeply you wish to use
it.

I should add that not all transformations alter the code structure; some are purely cosmetic.
Everyone has their own preferences on how many characters you should indent - or whether
keywords should be UPPER or lower or Capitalised - or a mix, IF and OR upper and the rest
capitalised. Or whether you prefer END or dot/period. And should you have one-liners? And so
on - VitTransform allows you to easily reformat code to make it feel comfortable and look
better to *your* eyes. At the other end of the spectrum, many transformations are about making
the code more efficient, with a particular emphasis on StringTheory use.

Finally, a separate exe VitStyle allows you to experiment with rule selection (or writing your
own rules) and applying them to a selected `.clw` file (or an `.inc`, or a snippet you paste)
with a before/after display so you can instantly see what changes are made.

The product is released under the permissive MIT License. You can use the binary exes provided
or compile the Clarion source yourself - the code uses CapeSoft's StringTheory extensively so
you need to have a licence for ST if you want to build it yourself (but hopefully you already
have that!)

Anyway, as I said, this product has been the result of years of work - I hope you find it
useful.

cheers

**Geoff Robinson**<br>
vitessegr AT gmail DOT com<br>
August 2026

---

## Another note from the author - VitTransform Version 2

I mentioned with the release of version one of VitTransform (VT1) that it had been seven years in the making.  Now here we are only a few MONTHS later with VT2.  That, of course, can in significant part be attributed to the changes we are going through with AI.

It would be more accurate to say "Claude wrote the version 2 changes at my direction" rather than "I coded them myself".  It is a change many/most programmers are currently going through.

Anyway you presumably already know what VT does - so the better question here might be "what does VT2 do above and beyond VT1".  And the simple answer would be "more of the same".  It has got bigger and better - more transformation rules and builtins and various fixes for bugs or obscure "gotchas".

Bruce at CapeSoft kindly incorporated my recent changes to StringTheory that allowed me to include more VT transformations so make sure you get the latest ST version (3.90 or above).

And there are numerous new switches - they are all documented in this readme.  For example the alignment of comments turns out to be way more complex than you would imagine so I have exposed all the internal choices as switches so you can do it your own way if you have a preferred "house style".  Remember that the companion program VitStyle allows you to instantly see the changes different settings make with a before/after comparison and when you get it "just right" you can save that as a profile for future VT runs.

### VitTransform 1.0 and 2.0 by the numbers

|                     | 1.0 | 2.0 |
|---------------------|----:|----:|
| Rules               | 449 | 522 |
| Built-in transforms |  26 |  60 |
| Groups              |  35 |  67 |

A rule is a pattern and what to transform it to.<br>
A built-in transform is a change the tool makes with code of its own, because a pattern cannot see enough - it has to read a whole procedure, or prove something first.<br>
A group is a set of rules and builtins switched on or off together.

#### Lines of source

Perhaps another metric to indicate the expansion from V1 to V2 is lines of code.  Of course LOC is long discredited as an indicator as I could, for example, replace numerous lines of Clarion code with one or two calls to ST and that would *decrease* the line count.  But still it gives you the idea that VT2 is a little over double the size of VT1 and the largest class - VitEngine - has roughly tripled in size.

VT has 8 classes so 16 files (inc and clw) and then the two programs VitTransform and VitStyle so 18 files in total.

Total line counts of the 18 source files follow:<br>
"Lines of code" here leaves out blank and comment lines.

|                | 1.0.3  | 2.0.0  |
|----------------|-------:|-------:|
| Lines          | 34,315 | 71,539 |
| Lines of code  | 24,794 | 54,286 |

`VitEngine.clw`, the largest class:

|                | 1.0.3  | 2.0.0  |
|----------------|-------:|-------:|
| Lines          | 14,990 | 42,519 |
| Lines of code  | 10,809 | 33,084 |

Anyway suffice to say that VT2 is a substantial update to VitTransform - it now does a lot more than VT1 (Appendix G covers much of this under "What an ordinary run now does for you").  It is particularly good with code bases that have extensive use of StringTheory, but is still useful with older-style Clarion code.  Before release it was run over its own source and two other large Clarion code bases. The transformed programs were rebuilt and their results checked against the originals'.  Having said that, I still always recommend you diff the output and do your own testing before adopting the updated code.

Anyway, as I said with the original release - I hope you find it useful.

cheers again

**Geoff Robinson**<br>
vitessegr AT gmail DOT com<br>
November 2026

---

## Yet another note from the author - VitTransform Version 3

Version three of VitTransform adds a lot of new functionality in addition to the usual optimisations and fixes.

Many years ago Ray Creighton had a Clarion cross-reference utility called App-Ref. It has not been available for ages, but people sometimes still ask about it. Ray and I live nearly two thousand kilometres apart, so we only caught up every couple of years at Clarion conferences. Ray set up Sable Software in 1989 after returning to Australia from Zimbabwe, and he ran a bulletin board which, in the dial-up days before the internet, relayed Clarion messages to and from abroad. He also helped form the Clarion Users Group in Queensland in 1991 and was later a Team TopSpeed member. Anyway, in a nod to Ray, this version of VitTransform includes extensive cross-reference functionality: text lists, CSV you can export, call-graph diagrams, clickable HTML pages, and clickable links in the editor that is now part of VitStyle.

The new editor is built on Scintilla (https://scintilla.org/) by Neil Hodgson. Some Clarion users will know it from Devuna's class viewer and the KSS source-searching utility. Claude built VitStyle's editor on Devuna's open-source (MIT) classes, which include work by Randy Rogers and Roberto Artigas, and it uses Scintilla's Clarion lexer by Ron Schofield - thanks to all of them.

Back in 2013 at a DevCon in Orlando, Florida I demonstrated a utility I had developed to detect copies of code, based on n-grams (https://en.wikipedia.org/wiki/N-gram). Copies occur where someone copies and pastes code within an app (or between apps) rather than having a common method, procedure or routine. I went to great lengths in 2013 to standardise code statements for comparison, so it didn't matter if things were split over multiple lines, or had UPPER or lower case keywords and so on. Whitespace, and ; versus THEN, were all standardised, and that is the basis of the new copy detection in VitTransform (--copies). In some ways it goes further than my 2013 utility: with --copies=names it also finds copies where the names were changed, and it points out where a change/fix has been made but is missing on one or more copies.

For years other languages have had code-checking tools - think of Lint in C. I did a survey of what was available in other languages like C, Go and Rust (with AI assistance) and looked at things like C compiler warnings, Rust's Clippy and Go's vet: implicit variables (Fortran's implicit none), an untested file write, a number too big for its variable and much, much more. I built in as much as I could. The checks never change your code - they add a comment above the line in question. There is a balancing act involved here as too many false positives are a bit like the boy who cried wolf - real errors could be hidden in a sea of false errors. Yet at the same time you don't want to miss reporting real errors. Again adopted from other tools, if you decide a reported error is actually fine you add `! #ok` to the end of the line and it won't be reported on future runs. `--baseline=` lets you report only the findings that are new since an earlier run, `--fail-on=bug` can stop a build, and `--sarif` hands the findings to GitHub, Azure DevOps or Visual Studio.

There are 74 such tests for possible errors so I won't go through them all now - you can find them later in this documentation but I will give two examples as a taste:

- A common error is a subscript out of bounds - often "off by one".

- You do a NEW at the start of a procedure or routine and the matching DISPOSE at the end, and later someone (possibly future you) adds a RETURN or an EXIT midway, leaving a memory leak.

Both of these are detected and reported.

Two more things I will mention - a screen picture that is not the size of its field - say an ENTRY whose picture cuts the value short, a list column, an @n, @d or @t picture - is pointed out (some of these checks are off unless you turn them on). And with --txa= VitTransform checks a whole application's generated code and puts the fixes back into the .txa (i.e. in the embeds only - so the code the templates generate is never changed). This means we can now make round-trip corrections to apps via their txa.

There are lots more speed-ups too - both to your code as well as in the tool itself which has been ruthlessly optimised so a run takes about half the time it did, despite doing much more. 

Six new hints point out your slow code, and a busy procedure's StringTheory objects can come from a pool (! #pool) - this was based on code I originally developed for speed in the VitRegex regex engine (which, incidentally, is used in the Regex searching in the editor).

There are also new ways to look at your code: --compare shows what changed between two versions of a program, --metrics the size and complexity of each procedure, --unused things that nothing calls, --files every line that opens, reads or writes each FILE, --doc each procedure's header as Markdown, and --rename= renames a variable or procedure everywhere it means the same thing. VitStyle's editor has find and replace, find in all the files, go to a procedure, and marks in the margin for what the checks found, and you can take proposed changes one at a time. Both programs can go on the Clarion IDE's Tools menu - see Appendix A.1 for details.

There's a lot more, but that gives you a taste - the release notes list everything that's new.

### VitTransform 1.0 and 2.0 and 3.0 by the numbers

|                     | 1.0 | 2.0 | 3.0 |
|---------------------|----:|----:|----:|
| Rules               | 449 | 522 | 528 |
| Built-in transforms |  26 |  60 | 143 |
| Groups              |  35 |  67 | 151 |

A rule is a pattern and what to transform it to.<br>
A built-in transform is a change the tool makes with code of its own, because a pattern cannot see enough - it has to read a whole procedure, or prove something first.<br>
A group is a set of rules and builtins switched on or off together.

#### Lines of source

VT3 has 11 classes so 22 files (inc and clw) and then the two programs VitTransform and VitStyle so 24 files in total - one class more for the editor in VitStyle, one for the StringTheory pool, and one that holds the engine's built-ins. VitRegex, the regular expression class VitStyle searches with, is a project of its own and is not counted.

Total line counts of the source files follow:<br>
"Lines of code" here leaves out blank and comment lines.

|                | 1.0.3  | 2.0.1  | 3.0.0   |
|----------------|-------:|-------:|--------:|
| Source files   |     18 |     18 |      24 |
| Lines          | 34,315 | 74,296 | 149,021 |
| Lines of code  | 24,794 | 56,425 | 114,439 |

`VitEngine`, the largest class (in 3.0.0 `VitEngine.clw` and `VitEngine2.clw` together):

|                | 1.0.3  | 2.0.1  | 3.0.0  |
|----------------|-------:|-------:|-------:|
| Lines          | 14,990 | 44,290 | 92,275 |
| Lines of code  | 10,809 | 34,442 | 75,062 |

As with version two, Claude did most of the actual coding and this version has gone through even more testing than earlier versions, and adds a new style of testing: a program is generated by Claude, run as it is, transformed, and run again. Each procedure writes what it computed to a result file and if the two result files differ, or the output no longer compiles, or the tool crashes or hangs, that is a bug: it gets fixed, and becomes a regression test so it cannot come back in future versions. Claude has written hundreds of these test programs. Despite all this I still always recommend you diff the output and do your own testing before adopting the updated code.

On earlier versions I have said "I hope you find it useful". With V3, if I were your QA manager I would be saying something like "I really think you owe it to your customers and yourself to try the new 'lint-style' options that add a comment line above any line that looks like a mistake."

OK I am not your QA manager but I said it anyway <g>

cheers again

**Geoff Robinson**<br>
vitessegr AT gmail DOT com<br>
December 2026

---


## Install

**If you just want to use VitTransform, you do not have to build anything.** Two ready-made
programs come with it - `VitTransform.exe` and `VitStyle.exe`. They are on the
[releases page](https://github.com/Geoff-Robinson/VitTransform/releases).

The easy way is to download `VitTransform-3.0.0.zip` from that page and unzip it into a folder of
your own. It holds eight files:

| | |
|---|---|
| `VitTransform.exe` | the command-line tool |
| `VitStyle.exe` | the visual chooser |
| `vitrules.txt` | the main rule file |
| `cosmetic.txt` | the rule file that does layout only |
| `SciLexer.dll` | the editor VitStyle can put in its *Before* pane |
| `Scintilla_Licence.txt` | the licences of that editor |
| `README.md` | this page |
| `LICENSE` | the licence of VitTransform itself |

The same eight files are on the page one by one, if you would rather take them that way. The
`README.md` in the zip is this page without its pictures: they show when you read it on the
repository page. Keep
`SciLexer.dll` and `Scintilla_Licence.txt` in the same folder as `VitStyle.exe`. VitStyle runs
without `SciLexer.dll` too: it then has no editor, and the *Before* pane is a list of the lines.

Use the `SciLexer.dll` from that page. It is the 32-bit one, Scintilla 3.0.1, and it is the one
VitStyle was tested with. A `SciLexer.dll` that came with another program will usually not load.

If you wish to use the ready-made programs then skip the rest of this section and go directly to
the [Quick start](#quick-start) below.

The rest of this section is for building the tools from the provided source. Two things are not in
the source. StringTheory, from CapeSoft, is needed to build either program. `SciLexer.dll` is needed
only for VitStyle's editor. It must be the 32-bit one from the [releases page](https://github.com/Geoff-Robinson/VitTransform/releases)
(Scintilla 3.0.1) - a `SciLexer.dll` from another program will usually not load. Put it beside the
`VitStyle.exe` you build. Everything else is in the source, including `VitRegex`, a regular-expression
class, and the Clarion classes for the editor.

There are **two solutions**, one per program. Build both in **Clarion** (I happen to use Clarion
11.13505 but any recent release should be fine), Release configuration:

| | |
|---|---|
| `VitTransform.sln` | the command-line tool, `VitTransform.exe` |
| `VitStyle.sln` | the visual chooser, `VitStyle.exe` |

Both projects set `<Model>Lib</Model>`, which links the Clarion runtime INTO each exe. That
is deliberate: neither exe needs `ClaRUN.dll` beside it. Linking the runtime in costs about
700 KB per exe. `VitTransform.exe` is **self-contained**. `VitStyle.exe` has one file beside it,
`SciLexer.dll`, and needs it only for its editor.

`VitStyle.sln` also compiles `VitRegex.clw`, `VitSci.clw` and `VitSciUtil.c`. All three are with the
source, so there is nothing to add to the project.

As mentioned, **building either exe needs [StringTheory](https://www.capesoft.com/accessories/StringTheorySP.htm) 3.90 or later**, from CapeSoft.
VitTransform uses it extensively throughout its own code - it is a great tool and I
wouldn't code without it - so it is required to compile. I am probably biased, having contributed
to ST, but I think it is well worth buying if you don't already have it.

**Your own code and StringTheory.** Use StringTheory 3.90 or later if you can. Two of the changes
VitTransform makes to StringTheory code give the same answer as the code they replace only from
**StringTheory 3.90**: a search that walks the lines backwards with `inLine()`, and a comparison written
as `equals()` with `st:clip`. On an older version the changed code still compiles, but it can give a
different answer. VitTransform assumes 3.90 or later. If your code is built with an older StringTheory,
say which one, written as `StringTheory:Version` writes it: `--stversion=3.84`. Those two changes are
then not made, and the report says so.

**A class of your own built on StringTheory.** VitTransform treats StringTheory's methods that only read - such
as `getLine()`, `inString()` and `findChar()` - as calls that change nothing, so a change may call one fewer
times, or at another point in the code. It does this on any object declared as `StringTheory`, a parameter or a
reference too, and these can hold an object of a class of yours derived from StringTheory. If your class overrides
one of those methods so that it does something more - counts the calls, writes a log, changes the value - the
changed code can behave differently from yours. Keep such overrides free of side effects, or check the procedures
that use your class after a run.

---

## Quick start

> **Keep a backup, and test what comes out before you ship it.** This is ordinary good practice
> rather than a warning about VitTransform - the same thing you would do before any bulk edit. The
> tool is built to leave your code alone when it isn't sure, it writes to a separate output
> directory unless you explicitly tell it not to, and `--dry-run` shows you everything first. None
> of that is a substitute for your own source control and your own testing. Read the report, diff
> the output, build it, run your tests.

Three commands. Only the first leaves your code alone completely - and none of the three touches
your originals.

```
VitTransform vitrules.txt src\*.clw --dry-run
```
**See what would change.** Writes only the report, and a copy of the rule file as the tool read it - none of your code. It is often a good idea to start here
on a codebase you haven't run it over before.

```
VitTransform vitrules.txt src\*.clw out
```
**Do it for real, into `out\`.** Your originals are untouched; the transformed copies go in `out\`.
Diff them before you trust anything.

Besides the changes, a run adds a comment line above any line that looks like a mistake - a possible
bug. Your code under it is not changed. See [Possible bugs are pointed out](#6-possible-bugs-are-pointed-out).

```
VitTransform cosmetic.txt src\*.clw out
```
**Layout only** - it never changes what your code *does*. But "layout" is more than spacing, and
this command does all of it, because `cosmetic.txt`'s default style is `tidy`: it lines up trailing
comments and `CASE` labels, breaks over-long lines at a sensible point, strips trailing whitespace,
**and also upper-cases keywords, re-indents to two spaces, and splits `a = 1 ; b = 2` onto separate
lines.** That is a bigger diff than you may be expecting on a first run. `--style=` picks a
different set, and `--nogroup=` turns any single one off - see [The shipped rule files](#the-shipped-rule-files).

Every run writes a report next to the rule file, and beside it the rule file as the tool read it,
`<rulefile> on <stamp>.ir.txt`. Every change in the report is logged as
`rule <id> line <n>: <before> ==> <after>`, and the header records exactly which groups and styles
were active - so any run can be reproduced later. The line `<n>` is the line in the file you gave, before
anything was changed.

Every file it writes starts with a line saying what produced it:

```
! Processed by VitTransform <version> (build <n>) on <yyyymmdd> at <hhmmss> using vitrules.txt --cmtwrap=225 (style optimised)
```

After `using` come the rule file and every switch as you typed them, then the style the run
applied. It is always one line. A file VitTransform has written before keeps its earlier lines
and gets this run's above them, so the top of the file is the record of the runs that changed
it. An include whose first line is `!ABCIncludeFile` keeps that line first, because the IDE looks
for it there. A `.txa` gets no such line. `--nobanner` leaves it out.

Prefer buttons to switches? Run `VitStyle vitrules.txt`. It opens with sample code already in the
preview, so you can tick a transform and watch what it does straight away - see
[the first five minutes](#the-first-five-minutes). Nothing there touches your files.

> **Overwriting your originals.** With no output directory VitTransform would overwrite the files in
> place, so it refuses unless you pass `--in-place` - and even then it writes a timestamped `.bak`
> first, and will not overwrite anything if that backup cannot be written. An output directory that
> is really the source directory is refused for the same reason.

---

## A few terms, in plain English

A few words are used all through this file. Here is what each means:

- **Rule file** - a plain-text file of find-and-replace rules, one to a line: `pattern ==> replacement`.
- **Built-in** - a change the tool makes with code of its own, where a pattern cannot see enough: it has to
  read a whole procedure first. In a rule file it is one line, `BUILTIN <name>`.
- **Token / tokenize** - before doing anything, VitTransform splits your source into its smallest pieces
  (words, symbols, punctuation, and the whitespace/comments between them). Working on tokens instead of raw
  text is how it understands structure while leaving the formatting around them alone.
- **Pass / fixpoint** - VitTransform applies your rules to the whole file, top to bottom - that's one *pass*.
  Because one change can expose another, it repeats passes until a full pass changes nothing. That
  "nothing-left-to-do" state is called a **fixpoint**. (It stops there, and there's a safety cap on the
  number of passes.)
- **Receiver** - the thing before the dot in `object.method()`. In `myString.trim()`, the receiver is
  `myString`.
- **`_DataEnd` / `valuePtr`** - two fields inside every StringTheory object, which some of the faster
  spellings read directly instead of calling a method. `valuePtr` is the text the object holds and
  `_DataEnd` is how many characters of it are in use. So `st._DataEnd` is the value's length, and
  `st.valuePtr[1 : st._DataEnd]` is the whole value, read in place with no copy made.
- **Type-safe / symbol table** - VitTransform reads your variable declarations to build a *symbol table*
  (a map of "which name is what type"). A rule tagged for `StringTheory` then fires **only** on a
  StringTheory receiver and is refused on, say, a `CSTRING`. That's what "type-safe" means: the tool checks
  the type before rewriting.
- **Group / choice / style / profile** - the selection system (its own section below). A **group** is a
  named bundle of rules you can switch on or off. A **choice** is a set of groups where only one can be on
  at a time (like radio buttons). A **style** is a named combination of groups shipped in the rule file.
  A **profile** is your own saved combination (VitStyle writes these for you).
- **Format-preserving** - your layout survives a run. Indentation, blank lines and the text of your
  comments are never touched. There are six deliberate exceptions. Five are small layout tidy-ups, all
  listed under *Tidy up layout* below: trailing whitespace goes, over-long lines are split, and trailing
  comments, `CASE` labels and declaration types are lined up. The sixth is a new comment line above a
  line that looks like a mistake (*Possible bugs are pointed out*, below). The five tidy-ups run on their own, and they run whether or
  not a rule changed the file - which is what makes a layout-only run worth doing. All but the first can
  be turned off: `--width=0` stops line splitting, and `--nogroup=cosmetic-aligncomments` stops the three
  alignments. Trailing spaces always go. The larger reformatting transforms - re-indenting, keyword case,
  block terminators - are all opt-in, and even then only the specific thing you asked for changes.

---

## What it can do

### 1. Rewrite patterns you describe (rule files)

Write rules like `myString.setValue(myString.getValue() & x) ==> myString.append(x)` and VitTransform
applies them everywhere they safely match. A rule can be limited to one kind of object (a **typed** rule
only fires when the thing before the dot is, say, a StringTheory), given a condition it must meet (a
`WHERE` clause), or told to fire only once in a file (`ONCE`). See [Writing rules](#writing-rules) below.

### 2. Find code that does nothing, and comment it out

These add a `!` in front of the suspect lines and log why, so nothing is lost and you stay in control:

- **UnusedVars** - variable declarations that are never used.
- **DeadTrim** - a `trim()`, `clip()` or bare `setLeft()` or `setRight()` that cannot find anything to strip, because the value is a line of a split on a single space.
- **UnusedRoutines** - `ROUTINE`s that nothing ever `DO`es.
- **UnreachableCode** - statements that can never run (e.g. code after an unconditional `RETURN`).
- **UnusedAssignments** - values written to a variable that are never read before being overwritten.
- **CheckDeleteInLoop** - a `deleteLine` inside a forward loop over the same lines, which skips the line
  after each deletion. A loop that leaves straight after the deletion (`BREAK`, `RETURN`, `EXIT`), or that
  steps its counter back (`i -= 1`), skips nothing and is not reported. A loop with a label,
  `Outer loop i = 1 to st.records()`, is checked the same way. This one reports and changes
  nothing: the loop is yours to fix. In `optimised`
  and `extreme`; add `--group=analysis` to get it in `plain` or `readable`.
- **AutoCheck** - checks whether a local variable's `,AUTO` attribute is safe, and adds or removes it
  accordingly. **Expect your loop counters to gain it:** a counted `LOOP i = 1 TO n` assigns `i` on
  entry, before the first limit test and even when the body never runs, so the tool can be sure the
  commonest local in Clarion is safe, and it gets `,AUTO`. A variable assigned only *inside* that
  body does not - the body may run zero times.
  It errs on the side of caution: it only *adds* `,AUTO` when it can be sure the variable is always
  set before it is read.

### 3. Move and reshape code

These move or reshape your code rather than commenting on it. Each is on by default, except
QueueScanGet and the four after EmptyFromEnd, which you turn on with their `--group=` switch; the others
can be declined with their `--nogroup=` switch. All are named in
[Appendix C](#appendix-c-built-in-transforms):

- **HoistCommonBranchCode** - if both branches of an `IF`/`ELSE` end (or begin) with the same statement,
  it moves that shared statement out of the branches. The statement is moved exactly as you wrote it,
  not retyped.
- **IfChainToCase** - a chain of `IF`/`ELSIF` tests on one value becomes a `CASE`, so the value is looked
  at once instead of once per branch. An `IF` that tests one range of numbers, `if x >= 48 and x <= 57`, becomes
  `case x` / `of 48 to 57`, and `if s[i] >= '0' and s[i] <= '9'`, one character, becomes `case val(s[i])` /
  `of 48 to 57`. A one-line `IF` is taken too when the `CASE` is worth its lines.
  A comment on an `IF` or `ELSIF` line goes on the `of` line made from it - or on the `else` line when
  the test is negated, since that is the code the comment describes.
- **MergeAdjacentCase** - a `CASE` followed by another test of the same value takes that test in as an
  arm, when the tool can show the second test could never have seen a different value.
- **MergeSameTest** - an `IF` that asks the same question as
  the `IF` before it joins it, when nothing in between can change the answer.
- **QueueScanGet** - off unless you ask for it with `--group=queue-scan-get`. A `LOOP` that reads a `QUEUE`
  from the top to find one row becomes a keyed `GET`, which finds it at once:

        loop i = 1 to records(CustQ)            if records(CustQ)
          get(CustQ, i)                           CustQ.Id = wantId
          if CustQ.Id = wantId then break.        get(CustQ, CustQ.Id)
        end                                       if errorcode()
                                                    i = records(CustQ) + 1
                                                    get(CustQ, records(CustQ))
                                                  else
                                                    i = pointer(CustQ)
                                                  end
                                                else
                                                  i = 1
                                                end

  **Turn it on only where the keyed `GET` finds the same row as the loop:** where each value of the field is
  held by one row only (an id, a code), or where the queue is sorted by that field - first, and ascending -
  whenever it is searched. When several rows hold the value and the queue is in another order, the keyed `GET`
  finds one of them, but not always the first - often the last - and your program goes on with a different row.

  Everything then ends as the loop leaves it: `i` on the row found, or one past the last; the record read;
  `ERRORCODE()`. Only that shape, with no comment on its lines, and a value that keeps itself when stored in the field: a variable
  of exactly the field's type, a whole number for a `LONG` field, or a text that fits a `STRING` field. A
  value that changes as the loop runs is left alone: the loop's own counter, a field of the same queue under
  another name (its prefix, `cus:Id`), or a variable declared `OVER` such a field or inside a `GROUP` declared `OVER` one.
  A field declared `ANY` is left alone too: storing the value in it would change the row the record last held. So is
  a loop whose counter is a `BYTE`, `SHORT` or `USHORT`: with more rows than it can count, the counter wraps and the
  loop as written never ends.
- **CountOnce** - inside a `LOOP` over a `QUEUE`, a second `LOOP` over the whole queue that only counts the rows
  holding one value is replaced by one keyed `GET` of a count made once, just before the outer loop. The count is
  a small `QUEUE` the tool declares in the procedure; your queue is never re-ordered, and the inner loop's
  counter, the record read and `ERRORCODE()` end as it leaves them. Only when nothing in the outer loop can change
  the queue - no `ADD`, `PUT`, `DELETE`, `FREE`, `SORT`, `DO`, `INCLUDE`, `NEW` (it runs the class's constructor) or call,
  with or without brackets (a name with no brackets that the tool cannot find declared as a variable is taken to be a
  call; a method of your own class is a call even when it is named like one of Clarion's own, such as `Get`) - when the value
  counted does not change as the inner loop runs (its counter, the count, a field of the same queue under another
  name, or a variable declared `OVER` such a field or inside a `GROUP` declared `OVER` one), when the count is not
  itself a field of that queue (each `GET` reads it back), and when neither loop stands directly in an `EXECUTE`: there every statement is one of the
  choices, and the lines the tool adds would change which one runs. A field declared `ANY` is left alone: the count
  queue's key would be an `ANY` too, and each value stored in it would change the row added before. So is an inner
  loop whose counter is a `BYTE`, `SHORT` or `USHORT`: with more rows than it can count, that loop as written never
  ends.
- **EmptyFromEnd** - a `LOOP` that empties a `QUEUE` from the front, `get(Q, 1)` then `delete(Q)`, takes its rows from
  the end instead, `get(Q, records(Q))` - deleting the last row moves no other, so a long queue empties many times
  faster. It is done only where the order the rows are taken in cannot show; for any other such loop,
  `--group=lint-empty-from-front` writes a hint instead. Both of these must hold:
  - Inside the loop there is nothing but `CLEAR` of the row's fields, or `DISPOSE` of a field that refers to
    plain data (`&STRING`, `&LONG`, `&QUEUE` ..., or a `QUEUE` or `GROUP` that the file declares under a name of
    its own) or to a StringTheory. An object of any other class is left alone, because its own code runs as it
    is disposed. So is a StringTheory when the file - or a file it includes, when those are read, or, for a
    `MEMBER` module, its program module and, when the included files are read, the files that program module
    includes - calls `.Stream()` or makes a class from StringTheory: an object of such a class runs its own code
    as it is disposed through a StringTheory reference. When none of those shows one, the other files of the run and the modules the program's `MAP` names are
    read for one as well - for a loop in the program's own file just as for one in a `MEMBER` module -
    with the modules named in a file that `MAP` `INCLUDE`s, but not a file of the run that
    belongs to another program: one whose `MEMBER` names another program, or another program's own file.
    A class in an included file that cannot be found is not seen.
  - Nothing after the loop reads the record it leaves: a `CLEAR(Q)` follows; or the queue is the procedure's
    own, not `STATIC` and not `THREAD`, and a `RETURN` with no value or the end of the procedure follows.
- **GuardRoutineDo** - off unless you ask for it with `--group=guard-routine-do`. A routine's `DATA` is built at
  every `DO`, even when the routine's first line leaves at once. Where a routine with `DATA` begins with
  `if X then exit.`, or is one `loop while C` ... `end`, a `DO` of it asks that question first:

        do FillList                  ->      if records(SrcQ) then do FillList.
        ...
      FillList routine
        data
      buf   StringTheory
        code
        if ~records(SrcQ) then exit.

  Only where the test means the same at the `DO`: its names are not declared in the routine's `DATA` or in the
  `DATA` of a routine the `DO` is in, and it calls nothing but Clarion's own readers (`len`, `clip`, `records` and
  the like) or StringTheory's. Only a routine whose `DATA` declares a StringTheory object or a `QUEUE`, which take
  time to build and destroy - plain variables cost next to nothing; and no object of a class of your own, whose
  constructor could run code.
- **HoistPureCall** - off unless you ask for it with `--group=hoist-pure-call`. `upper(V)` or `lower(V)`, worked
  out again on every pass of a loop that does not change `V`, is worked out once, before the loop:

        loop i = 1 to records(CustQ)                VtUp1 = upper(wanted)
          get(CustQ, i)                      ->     loop i = 1 to records(CustQ)
          if upper(CustQ.Name) = upper(wanted)        get(CustQ, i)
            break                                     if upper(CustQ.Name) = VtUp1
          end                                           break
        end                                           end
                                                    end

  `VtUp1` is declared in the procedure as a `STRING` of `wanted`'s size, so it holds exactly what `upper()` gives.
  Only for a `STRING` the procedure declares for itself, not `STATIC` and not `THREAD`, which the loop only
  reads: no `DO`, `ACCEPT` or `GOTO` in the loop, no label in it that a `GOTO` jumps to,
  `V` not handed to any call there but Clarion's readers - on the
  `LOOP` line too, whose limit or count is worked out after the new line - and
  nothing in the file taking it with `&=` or `ADDRESS()`. Nothing else may be able to change `V` behind the
  loop's back either: anywhere in the procedure, `V` handed to a method of an object, or to a procedure that
  takes it by address and whose code is not in the file, leaves the loop as it is - that object or procedure
  could keep hold of `V` and fill it later. A StringTheory is fine: it copies what it is given. A loop that is
  one of the choices of an `EXECUTE` is left as it is too, because the new line would become a choice of its
  own. A call that is itself handed to a procedure, `Take(upper(wanted))`, is replaced only when `Take` is known to
  take a value. If it may take a `*STRING`, it could change `VtUp1`, so the call stays.
- **WordListGuard** - off unless you ask for it with `--group=word-list-guard`. A search of a fixed list of words
  gets a length test in front of it, so a word longer than any in the list is turned away at once:

        if instring(' ' & upper(w) & ' ', Words, 1, 1)
     -> if (len(clip(w)) <= 11 or instring(' ', w, 1, 1)) and instring(' ' & upper(w) & ' ', Words, 1, 1)

  11 is the longest word of `Words`, a `STRING` declared with the list as its value, which nothing in the file
  changes and whose `ADDRESS()` nothing takes.
  Only where the search is a whole test of an `IF`, `ELSIF`, `WHILE`, `UNTIL`, `AND` or `OR`, and only
  where the word looked for is a variable or a field. A function called without brackets is left alone: the
  new test would call it again.
- **SwapForCopy** - off unless you ask for it with `--group=swap-for-copy`. A queue filled row by row from a
  second queue that is then emptied takes the second one's place, and no row is copied:

        free(QA)                              if records(QB)
        loop j = 1 to records(QB)               VtSwp1 &= QA
          get(QB, j)                    ->      QA &= QB
          QA = QB                               QB &= VtSwp1
          add(QA)                               get(QA, records(QA))
        end                                     QB = QA
        free(QB)                              else
                                                free(QA)
                                              end
                                              j = records(QA) + 1
                                              free(QB)

  Only for two references to queues of one type that the procedure declares, and that nothing else holds: each
  is used only with `NEW`, the queue statements (`FREE`, `ADD`, `GET`, `RECORDS` ...) and record copies - in the
  procedure and in the methods of a class the procedure declares. The seven lines are left as they are where
  they are choices of an `EXECUTE`, where a comment or an `OMIT` block stands between them,
  and where `j` is a `BYTE`, `SHORT` or `USHORT`: with more rows than it can
  count, `j` wraps and the loop as written never ends.
- **InlineSingleUse** - a variable that only carries a value to the next line is removed and the value
  is used where it was read, when nothing else could see it and its type held the value exactly.
- **KnownRanges** - a test your own code has already settled, such as a second check that a position
  found by `instring` is inside the string, is removed, and the report names the line that settled it.

### 4. Clean up common Clarion idioms

Small, well-tested cleanups, each firing only where the result is provably the same: `x = x + 1` becomes
`x += 1`; a first `+=` on a fresh local becomes `=`; `if len(clip(s)) > 0` becomes `if s`; two string
literals side by side become one; doubled brackets go; `CASE` statements and the arguments of `replace()`,
`remove()` and `split()` take one standard form; a one-character test is spelled as the character or, in
the `optimised` style, as its byte value. **StringTheory code** gets the most: a copy that is only read is
dropped, a copy made only to be split becomes the original split in place, a loop that walks the value
byte by byte becomes one call, a value cut at its first separator becomes one `split`, a `trim` or `clip`
that has nothing to strip is commented out, and more - every one is listed with its group in
[Appendix C.2](#c2-idiom-cleanups).

### 5. Tidy up layout (opt-in cosmetic formatting)

Each of these is **opt-in** - if you don't ask for it, your formatting is untouched. Turn one on by adding a
`BUILTIN <name>` line to your rule file.

> Five layout tidy-ups are **not** in this list, because they are not opt-in: removing trailing spaces
> and tabs from line ends, splitting over-long lines, aligning trailing comments and continuations,
> aligning `CASE` labels, and aligning the type column of a run of declarations. They run on their own,
> after every rule has finished, and they run **whether or not any rule changed the file** - so a
> layout-only run does useful work on code the rules have nothing to say about.
> Trailing-whitespace removal always happens, `--only=` or not, and line splitting is controlled by `--width=`.
> The other three are one group between them: `--nogroup=cosmetic-aligncomments` turns off
> comment/continuation alignment, `CASE` label alignment and declaration-type alignment together.
> When no rule changes a file, its report names each tidy-up that changed it, on a line of its own, with
> the number of places - for example `wide lines split, in 2 place(s)` or `comments lined up, in 5 place(s)`.
> When removing trailing spaces is the only change, the line says so:
> `the only change is trailing blanks removed, in 18 place(s)`.

- **KeywordCase** - make keyword capitalisation consistent. Three styles: `STYLE('lower')`,
  `STYLE('upper')` and `STYLE('capitalise')`, which puts the first letter in upper case and the rest in
  lower. (`'capitalize'`, `'title'`, `'camel'` and `'pascal'` are accepted spellings of the third.) The bare
  form `BUILTIN KeywordCase, UPPER` works too. To give some keywords a different case from the rest,
  add a list on the same line: `UPPER('IF OR AND ELSE CASE OF OROF')` keeps those seven upper whatever
  the style, and `LOWER(...)` and `CAPITALISE(...)` lists work the same way. On the command line,
  `--kwupper=IF,OR,AND` does the same without editing a rule file.
  It changes four things: keywords, data types, calls to Clarion's own functions, and declaration
  attributes. It never touches your own names.

  ```
  ! before                                      ! after  (STYLE('lower'))
  MyProc  PROCEDURE()                           MyProc  procedure()
  Total     LONG,AUTO                           Total     long,auto
    CODE                                          code
    IF NOT Total AND OrCount = 2                  if not Total and OrCount = 2
      Total = LEN(CLIP(MyText))                     Total = len(clip(MyText))
    END                                           end
  ```

  Note what stayed as you wrote it: `MyProc`, `Total`, `OrCount`, `MyText`. Clarion doesn't care about
  the case of a name, but you do, so the tool leaves names alone.

  The function list covers what people actually write - `CLIP LEN SUB UPPER LOWER LEFT RIGHT FORMAT
  DEFORMAT INSTRING VAL CHR ABS TODAY CLOCK RECORDS POINTER SIZE OMITTED` and about eighty more. A name
  only counts as a function call when a `(` follows it, so a variable of your own called `Size` is
  untouched - and if you have written your own procedure named `Clip`, that is yours and is left alone
  too.
- **SplitStatements** - put `a = 1 ; b = 2 ; c = 3` onto three separate lines. A `;` with nothing
  after it is simply **removed** - it separates the statement from an empty one - and a `|` that
  continues a line next to a split becomes a `!` comment, which is how Clarion was already treating
  it, so anything you wrote after the bar stays where you wrote it. A line that opens or closes a
  block is left alone, and so is the last line of a `COMPILE` or `OMIT` block - the line its end
  marker is written on, in a string too - since a statement split off it would land after the block.
- **ExpandOneLiners** - turn an inline `if C then S. else T.` into a normal multi-line block:

  ```
  ! before                                ! after
  if Name = '' then Name = 'unknown'.     if Name = ''
                                            Name = 'unknown'
                                          end
  ```

  The last line of a `COMPILE` or `OMIT` block is left as it is: the new `end` would stand after the block.

- **BlockEndStyle** - change the way a block is closed, between a `.` and the word `END`
  (`STYLE('end')` or `'period'`; `'dot'` is accepted as an alias of `'period'`).
  Works on a terminator standing on its own line *and* on one sharing a line with code,
  so `if x then y.` and `if x then y END` convert both ways.

  It will not touch a line carrying **two or more** terminators - a stacked `. .` closing
  several blocks at once is left exactly as written. Expanding one correctly would mean
  counting how many blocks the run closes, and a wrong count reshapes your block structure
  without failing loudly, so the tool declines rather than guesses. A dot in a method call, a
  decimal point and an `End` label in column 1 are never touched.
- **Reindent** - re-indent executable code consistently. Options:
  - `WIDTH(n)` - spaces per nesting level (default 2).
  - `CASEOF('flush'|'indent')` - whether `OF`/`OROF`/`ELSE` inside a `CASE` line up with the `CASE`
    (flush, the default) or sit one level under it (indent).
  - `CODECOL(n)` - *(optional)* also move the whole body of the procedure so that it starts at column
    `n`, measured from its `CODE` statement. Without it, Reindent fixes the nesting but leaves each
    procedure's existing starting column as it is. That starting column belongs to the procedure: a
    `ROUTINE` uses its procedure's, and the next `PROCEDURE` starts again from its own `CODE`, so a
    data section is left exactly as you wrote it. The inside of a declared structure - a `QUEUE`,
    `GROUP`, `WINDOW`, `REPORT` and the rest - is never re-indented, wherever it appears.

  Reindent never moves a column-1 label, so declarations and data structures are always left alone.

Example - Reindent with `WIDTH(2)`:

```
! before                            ! after
  if Err                             if Err
        Msg = 'save failed'            Msg = 'save failed'
   if Retries < MaxRetries             if Retries < MaxRetries
  Retries += 1                           Retries += 1
      end                              end
  end                                end
```

### 6. Possible bugs are pointed out

While it reads your code, VitTransform also looks for lines that are legal Clarion and are very likely not
what was meant. When it finds one it adds a comment line above it. Nothing else is changed.

    q &= new MyQueue
    if ~records(src)
      ! #Possible leak: dispose(q) - q is NEWed above, and this RETURN leaves without disposing it
      return 0
    end

Things to know:

- **The comments start with `! #Possible bug:`, `! #Possible leak:`, `! #Note:` or `! #Hint:`.** Search your output
  for `#Possible`, `#Note:` and `#Hint:` to find them all. The report lists each one with its line number.
- **Your code is not changed.** Only the comment line is added. Read it, look at the line under it, and decide.
- **It speaks only when it is fairly sure.** Where your code may be right for a reason the file does not
  show, nothing is said. So a file with no comments is not proof that it has no bugs.
- **Running the tool again adds nothing.** A comment that is already there is not written twice.
- **Once you have dealt with one, delete the comment.** If you leave the comment and the code as they are,
  they stay as they are.
- **Or mark it as seen with `! #ok`.** Put `! #ok` on the line above the code, or at the end of the code's own
  line, and no check writes a comment there - the report counts how many it left out. `! #ok lint-padded-string`
  quietens only that check, and a list works too: `! #ok lint-padded-string, lint-literal`. Anything after the
  mark that is not a check's name is your own note: `! #ok - the padding is wanted here`.
- **A build script can stop on them.** `--fail-on=bug` ends the run with ERRORLEVEL 2 when a check found a possible
  bug or a possible leak, and `--fail-on=note` when any check found something. A comment an earlier run
  wrote counts too, while the check still finds what it says, so a run over code that carries them still fails.
  Nothing is written or counted inside a `COMPILE` or `OMIT` block, with one exception: an `IF` that `AlwaysTrueTest`
  comments out inside a `COMPILE` block, or an `OMIT` block that has a condition, is counted. ERRORLEVEL 1 still means the run itself failed.
- **An old application can start clean.** `--baseline=found.txt` writes every finding of the run to that file the
  first time, and on every later run leaves those findings out, so only new ones are written. A finding is known by
  its file, its check and its words, not its line, so lines added above it do not make it new. A baseline file
  that is there but cannot be read - another program has it open, say - stops the run before any file is
  changed, and the message says why. If you write a rule file of your own and use a baseline, put the possible-bug checks in
  groups marked `FINAL`, as the shipped rule file does: `GROUP my-checks, FINAL`. Otherwise their findings may be counted wrongly.
- **Code-scanning tools can read them.** `--sarif` writes every finding as a SARIF file beside the report, named as the report is and ending `.sarif` - the
  format GitHub code scanning, Azure DevOps and Visual Studio read. Each finding names the file written and
  the line its comment stands above there (the file read, when nothing is written).
- **The numbers can be kept, run after run.** `--history=counts.csv` adds this run's numbers to the end of that
  file, so a team can watch them fall: the files read and changed, the changes, the possible bugs, possible leaks,
  notes and hints found, the findings marked `! #ok` and those the baseline left out, and then how many each check
  found. Each number is a line of its own - the date and time of the run, the files it was given, what is counted,
  and how many - so a spreadsheet can sort, filter and chart them:

      date,time,files,what,count
      2026-12-01,14:30:25,"src\*.clw",files read,12
      2026-12-01,14:30:25,"src\*.clw",files changed,3
      2026-12-01,14:30:25,"src\*.clw",changes,7
      2026-12-01,14:30:25,"src\*.clw",possible bugs,4
      2026-12-01,14:30:25,"src\*.clw",possible leaks,1
      2026-12-01,14:30:25,"src\*.clw",notes,2
      2026-12-01,14:30:25,"src\*.clw",hints,0
      2026-12-01,14:30:25,"src\*.clw",marked #ok,1
      2026-12-01,14:30:25,"src\*.clw",in the baseline,0
      2026-12-01,14:30:25,"src\*.clw",lint-leak,1
      2026-12-01,14:30:25,"src\*.clw",lint-left-in,2
      2026-12-01,14:30:25,"src\*.clw",lint-padded-string,3
      2026-12-01,14:30:25,"src\*.clw",lint-picture-width,1

  The first run begins the file with the line of column names, and so does a run that finds the file there but
  empty. Every later run adds its lines at the end and
  leaves the lines already there as they are. The first nine are written on every run, with 0 where nothing was
  found; a check that found nothing has no line. The date and time are the ones in the report's name, so each
  group of lines can be matched to its report. A run that failed adds nothing. The comments a check finds again,
  written by an earlier run, are counted too, so the numbers fall only when the code is fixed or marked.

  For a spreadsheet that wants one row a run, use `--history-wide=counts.csv` instead. It writes the same
  numbers as one line for each run, with a column for each:

      date,time,files,files read,files changed,changes,possible bugs,possible leaks,notes,hints,marked #ok,in the baseline,lint-leak,lint-left-in,lint-padded-string,lint-picture-width
      2026-12-01,14:30:25,"src\*.clw",12,3,7,4,1,2,0,1,0,1,2,3,1
      2026-12-02,09:12:40,"src\*.clw",12,1,2,1,0,1,0,1,0,0,1,0,1

  When a check finds something for the first time, it gets a column at the end, and the lines already in the
  file get 0 in it. Nothing else in them changes. Keep the two forms in separate files: a file written by one is
  not written to by the other.
- **Some can be fixed for you.** `--fix=lint-padded-string` writes `clip(name)` where the padding is joined, and
  `len(clip(name))` where its `LEN` is tested; `--fix=lint-picture-width` gives an `@s` picture its field's size (or `@s255`, the widest
  there is, for a longer field), instead of the comment. These two are the
  checks with one certain fix; a `! #ok` stops a fix as it stops a comment, and so does a finding the
  `--baseline=` file holds. If a check you name in `--fix=` is turned off in the run,
  nothing is fixed for it, and the report says so.
- **This happens on an ordinary run**, in every style, `--style=plain` included. There are 74 checks. 53 are
  on unless you turn them off; 21 are off unless you ask for them.
- **Each check has a name, and `--nogroup=<name>` turns it off.** Several names can go in one switch:
  `--nogroup=lint-padded-string,lint-uncalled-proc`. The names, with an example of each, are in the
  *Standalone groups* table under [What the StringTheory rule file offers](#what-the-stringtheory-rule-file-offers),
  and the full description of each is in [Appendix C.4](#c4-possible-bug-checks).
- **No comment is written inside a `COMPILE` block or an `OMIT` block that has a condition.** Such a block
  ends at a piece of text, and an added comment could hold that text. The one exception is an `IF` whose test is always true or never true:
  `AlwaysTrueTest` comments it out inside such a block too, and it counts for `--fail-on=bug`. When the last line of a procedure's code is
  inside such a block, a comment about the end of the code goes straight after the line that ends the block.
- **One check marks the code itself.** An `IF` on `clip()` of a number is always true. The `IF` is commented out and
  the code it ran is kept - see `AlwaysTrueTest` in [Appendix C.2](#c2-idiom-cleanups). Each `IF` marked this way counts
  as one possible bug for `--fail-on=bug`, `--sarif`, `--baseline=` and `--history=`, where its name is
  `alwaystruetest`. A `! #ok` or a baseline stops it being counted, but the `IF` is still commented out.

### 7. A StringTheory pool for a busy procedure


A StringTheory declared inside a procedure is built every time the procedure is called, and taken down
every time it returns - whether or not the procedure uses it. In a procedure that is called a few
thousand times that does not matter. In one that is called a million times it can be most of what the
procedure costs.

A pool fixes that. The procedure borrows an object that is already built, uses it, and gives it back.
Borrowing is much cheaper than building.

**You say which procedures.** VitTransform reads one file at a time and cannot tell which procedures are
called most. Mark a busy one with the comment `! #pool` on its `PROCEDURE` line:

```
MatchHere PROCEDURE(LONG pIx)              ! #pool
seg   StringTheory
tmp   StringTheory
  code
  if bad then return 0.
  ...
  return n
```

Run with `--group=st-pool` and it becomes:

```
MatchHere PROCEDURE(LONG pIx)              ! #pool
seg   &StringTheory
tmp   &StringTheory
  code
  seg &= stPool.Get()
  tmp &= stPool.Get()
  if bad then stPool.Put(seg) ; stPool.Put(tmp) ; return 0.
  ...
  stPool.Put(seg)
  stPool.Put(tmp)
  return n
```

The lines that use `seg` and `tmp` do not change.

**Your program must include the pool.** Two files ship with VitTransform: `VitStPool.inc` and
`VitStPool.clw`. Add `INCLUDE('VitStPool.inc'),ONCE` after your `INCLUDE('StringTheory.inc'),ONCE`, and
make sure `VitStPool.clw` is where your project finds its source files. `stPool` is declared in
`VitStPool.inc`; you do not declare it. Each thread has its own pool, so two threads never share an
object. An object that goes back to the pool is put in the state of a new one - empty, with no lines
and no settings left from its last use.

**Not sure which procedures to mark?** Run with `--group=lint-pool-hint`. A procedure that declares
StringTheory locals and is called inside a `LOOP` in the same file gets a comment above it:

```
! #Hint: MatchHere builds 2 StringTheory objects on every call, and is called in a loop on line 2310 - see --group=st-pool
MatchHere PROCEDURE(LONG pIx)
```

It is a place to look, no more. A loop that runs three times is still a loop.

**When the procedure is left alone.** The change is made to the whole procedure or not at all. It is
not made, and the report says which of these is the reason, when:

- a `RETURN` gives back a value read from one of the locals, such as `return seg.getValue()` - the
  object would be back in the pool before the value is read. Store the value in a variable first, and
  return the variable;
- a local is passed whole to another procedure or to a method, such as `Fill(seg)` - that code might
  keep hold of the object;
- the address of a local is taken, or another reference is set to it with `&=`;
- a local is `STATIC` or `THREAD`, has any other attribute, or is declared in a routine's `DATA`;
- the procedure has a `GOTO`, or a `RETURN` that is one of the choices of an `EXECUTE`;
- a routine with a `RETURN` in it declares a variable with the same name as one of the locals;
- the procedure declares a class of its own, or has an `INCLUDE` in its code;
- a `COMPILE` or `OMIT` block that depends on a condition is round the declaration, the `CODE` line, a
  `RETURN`, or the last line of the code;
- `ADDRESS()` of the procedure is taken somewhere in the file.

An `EXIT` in a routine is fine: it leaves the routine, not the procedure.

A StringTheory of a class of your own that is built on StringTheory is not changed; the pool holds
plain StringTheory objects only.

---

### 8. A cross-reference: where each name is declared and used

`--xref` writes, for every file it runs, where each variable, field, procedure, method and routine is declared and
every line that uses it. Your code is not changed. The cross-reference goes in a file beside the report, named as the
report is, ending `.xref.txt`:

    === Cross-reference: Invoice.clw ===

    CUS:Name          STRING(40)          field, PRE(CUS)                 declared  Invoice.clw:12
        PrintInvoice         120 r    131 r
        EditCustomer         210 u    244 w    251 r

    Total             PROCEDURE(LONG),LONG in the MAP                      declared  Invoice.clw:30
        PrintInvoice         140 c    188 c

    --- declared and never used ---
    Spare             STRING(20)          local of EditCustomer           declared  Invoice.clw:205

The uses are listed under the procedure, method or routine they are in. The letter after each line number says how
the name is used there. The letter `a` is given where the file itself declares the procedure that is called; an
argument of any other call is `r`:

| letter | meaning | example |
|---|---|---|
| `w` | a value is stored in it | `n = 5`, `n += 1`, `clear(n)` |
| `r` | it is read | `if n > 3`, `x = n` |
| `a` | it is handed to a procedure that takes it by address, so the call may change it | `Fill(n)`, where the file declares `Fill PROCEDURE(*LONG pN)` |
| `&` | a reference is set | `p &= n` |
| `c` | it is called | `Total()`, `do Recalc` |
| `u` | it is the `USE` of a control | `ENTRY(@s20),USE(n)` |

A name means what the compiler takes it to mean at that line: a local variable with the same name as a global is
listed on its own, with its own uses. A name written through its group, `Cust.Name`, counts as a use of the group
and of the field.

A field is listed under the name you write it with. When its structure has a prefix (`PRE`), that is the prefix,
a colon and the field: `CUS:Name`. When it has no prefix, it is the structure, a dot and the field, declared at
the field's own line:

    Customers.CustName STRING(40)          field of Customers              declared  Invoice.clw:9
        PrintInvoice         120 w    131 r

- Two structures may each have a field of the same name. Each is listed on its own: `Customers.CustName` and
  `Suppliers.CustName`.
- The data of a class is listed the same way, under the class: `self.Total` in a method of `Invoice`, and
  `Inv.Total` for a variable `Inv` of that class, are both uses of `Invoice.Total`.
- A group inside a structure gives a longer name: `Customers.Addr.City`. A use of it is also a use of
  `Customers.Addr` and of `Customers`.
- A queue or group used through another name - a reference, or a variable declared with the structure as its
  type - is a use of the field of the structure that declares it.
- A field of a structure declared in a file your code `INCLUDE`s, or in the program module of a `MEMBER` module,
  is listed with that file's name after `declared`, as every other name of that file is.

A field whose structure has a prefix is listed under the prefix only. In a `MEMBER` module, a field of a
structure declared in a file that the program module `INCLUDE`s has no entry of its own: a use of it is listed
under its structure.

A name declared in a file your code `INCLUDE`s is listed too. After `declared` it has that file's name and the
line in that file: `declared  Globals.inc:12`. An INCLUDEd file that sits beside your source is always found. One
kept in another folder is found when the run reads the INCLUDEs: it does when it finds an installed Clarion, and
`--nothorough` turns that off. Names declared in Clarion's own library files - the files in the `libsrc` and
`accessory` folders of the Clarion install - are left out. When your project is kept inside the Clarion folder,
the files in the folder of your source, and in the folders under it, are still yours.
In a `MEMBER` module the same goes for a name declared in a file its program module INCLUDEs.

A file `INCLUDE`d inside a `COMPILE` or `OMIT` block is in some builds and not in others, so the names it declares
are not listed, and neither is a use of a name of your file that it could hide.
Two `INCLUDE`d files of one name in two folders cannot be told apart by the line they give, so the names they
declare are not listed either, and the explorer does not show the procedures written in them. One file
`INCLUDE`d more than once - a section at a time, or in several procedures - is one file, and its names are
listed. When a file with your file's own name is `INCLUDE`d from another folder, no name from any `INCLUDE`d
file is listed for your file.

Run over several files, the cross-reference ends with one more section, *all files*: each name that more than one
file uses - a global of the program module and its uses in every `MEMBER` module - listed once, with the file of
each use.

In a `MEMBER` module, a `FILE`, `QUEUE` or `GROUP` of the program module that the module uses is listed, and so is
a call of a procedure that only the program module's `MAP` declares. Each has the program module's name and line
after `declared`.

- `--xref=vars` lists only the variables and fields; `--xref=procs` only the procedures and routines. Both words
  together list everything, as `--xref` alone does.
- `--xref=csv` writes the same thing as rows for a spreadsheet, ending `.xref.csv`: one row for each use, and one for a name
  nothing uses with its last three fields empty. A row holds the file, the name, what it is, its type, where it is declared, the procedure it is used in, the line and the letter.
  The words go together with commas: `--xref=csv,vars`.

`--metrics` writes, beside the report, how big and how tangled each procedure is, the most tangled first:

    === Complexity: Invoice.clw ===

    procedure                       lines   paths   depth  routines
    PrintInvoice                      240      31       6         4
    EditCustomer                       96      12       4         1

`paths` is the number of separate ways through the code: one, and one more for every `IF`, `ELSIF`, `OF`, `OROF`,
`LOOP`, `AND`, `OR`, `XOR` and `CHOOSE`. A procedure with more than about 20 is hard to test whole, and worth
splitting. `depth` is how deeply its blocks nest at the deepest point. `--metrics=csv` writes the rows for a
spreadsheet.

`--calls` writes what each procedure calls, and what calls it:

    === Calls: Invoice.clw ===

    EditCustomer
        calls      Total
    PrintInvoice
        calls      Fill, Recalc (in PrintInvoice) (routine), Total

    Fill
        called by  PrintInvoice
    Recalc (in PrintInvoice)
        called by  PrintInvoice
    Total
        called by  EditCustomer, PrintInvoice

A routine is named with the procedure it is in, `Recalc (in PrintInvoice)`, so two procedures that each have a
routine of the same name are shown apart, each with its own calls.

A method is named with its class, `Invoice.Print`, as a caller and as what is called. A call is listed under the
class the object is declared as - `SELF` in a method of `Invoice`, `inv` declared `Invoice` - or, when that class
has no method of the name, under the class above it that declares one; `PARENT.Print` is the class above. A
`VIRTUAL` method may run a derived class's own instead: the list shows the one the code names. The cross-reference
lists the methods the same way, each one this file writes at its `PROCEDURE` line, and one of a class declared in
a file your code `INCLUDE`s at the line of its `CLASS` in that file. A call on something whose class cannot be
told, and a method of a class of Clarion's own library files, are left out. In a `MEMBER` module, so is a call of a
procedure that only the program module's `MAP` declares: the lists are made from the file's own `MAP` and its own
procedures.

A class can have two methods of one name with different parameters, `Put PROCEDURE(STRING)` and `Put PROCEDURE(LONG)`. They are
listed as one name, with the line of each under it, `(written at)`, and every call of the name. Which of the two a call runs is
not told. With `--xref=csv` the lines are in the column that says where the name is declared: `a method of this file, written at
lines 25, 33`. On the pages of `--xref=html` each of the two has its own lines, paths and depth, and both show what calls the
name. When two procedures each declare a class of the same name, each class's methods are listed on their own.

`--calls=dot` writes the same as a Graphviz file (`.calls.dot`), a description of a diagram: one arrow from each
procedure to what it calls, dashed when it is a `DO` of a routine.

    digraph "Invoice.clw" {
      "EditCustomer" -> "Total";
      "PrintInvoice" -> "Fill";
      "PrintInvoice" -> "Recalc (in PrintInvoice)" [style=dashed];
      "PrintInvoice" -> "Total";
    }

To see it as a picture, use Graphviz (free, from graphviz.org): `dot -Tsvg "file.calls.dot" -o calls.svg`, then
open `calls.svg` in a browser. Or paste the file into any online Graphviz viewer, which draws it at once.

The file above, drawn by Graphviz:

![The call graph of Invoice.clw: EditCustomer and PrintInvoice both call Total; PrintInvoice also calls Fill, and does the routine Recalc, shown dashed](images/calls-graph.png)

`--files` writes, beside the report, every place your code touches each `FILE`: where it is opened and closed,
read and written, and where the fields of its record are read and set. Each line gives the source file, the line
number, the statement and the procedure it is in:

    === What touches each file ===

    Customer           declared  Main.clw:12
      opened or closed
        Main.clw            36  OPEN                     (program)
      read
        Browse.clw          21  SET                      ListCustomers - through the view CustView
      written
        Update.clw          10  ADD                      AddCustomer
      fields read
        Update.clw          14  CUS:Id                   AddCustomer (routine Tally)
      fields written
        Update.clw           8  CUS:Id                   AddCustomer

What is listed:

- A statement whose first value is the file, one of its keys, or a `VIEW` of it: `OPEN`, `CLOSE`, `GET`, `NEXT`,
  `SET`, `ADD`, `PUT`, `DELETE` and the others. A statement on a `VIEW` is listed under each file the view reads,
  with the view's name.
- A field of the file's record written with the file's prefix, such as `CUS:Name`: written when the line stores
  into it or `CLEAR`s it, read otherwise. A field handed to a procedure counts as read.
- The file's ABC object, `Access:Customer` or `Relate:Customer`, with the method asked for: `Insert` and `Update`
  count as written, `Fetch` and `Next` as read, `Open` and `Close` as opened or closed.
- Any other line that names the file, under other statements: a property, such as `Customer{PROP:SQL}`, or the
  file handed to a procedure or a method, such as `LoadAll(Customer)`.

A variable or a parameter of a procedure that has the same name as the file is not the file, so its lines are not
listed.

A `FILE` declared in a file that your file, or its program module, `INCLUDE`s is found too - but not one in a
file that file `INCLUDE`s in turn.
A `MEMBER` module's uses of the files its program module declares are listed too. Name every file of the program
in one run (`*.clw`) to see every place. A `FILE` that your files declare and nothing touches is listed at the end.
`--files=csv` writes the same as rows for a spreadsheet, ending `.files.csv`.

`--unused` writes, beside the report, the procedures and methods nothing calls, the routines nothing `DO`es, and
the global data nothing uses:

    === Unused code: 3 files ===

    Procedures nothing calls
        Orders.clw          21  OldTotal

    Routines nothing DOes
        Orders.clw          16  Recalc (in PrintInvoice)

    Global data nothing uses
        Main.clw            17  LastInvoice

It reads every file of the run together, so name them all: `VitTransform vitrules.txt *.clw out --unused`.

It would rather leave something out than list a procedure that is in use, so a procedure counts as used when its
name appears anywhere in the code: called, started with `START`, handed to another procedure, inside `ADDRESS()`,
written alone in a string as in `CALL('Lib.dll', 'Name')`, or inside an `OMIT` or `COMPILE` block. A procedure
whose prototype has `NAME`, `EXPORT`, `C` or `PASCAL`, a method that is `VIRTUAL` or `DERIVED`, and any name in the
program's export list (`Main.exp` beside `Main.clw`) count as called from outside. A method is listed only when
its `CLASS` is declared in a file of the run and has no parent class. A global with a prefix counts as used when
any of its fields is. A `GROUP`, `QUEUE` or `FILE` with no prefix is not listed: its fields can be used by their
own names alone. An object is not listed when its class has a `CONSTRUCT` or a `DESTRUCT`, or a parent class, or is not
declared in a file of the run: declaring the object runs them, which may be the very reason it is there.

Procedures, methods and global data are listed only when the run holds the whole program: the `PROGRAM` file and
every `.clw` file its `MAP` names in a `MODULE`, in the `MAP` itself or in a file the `MAP` `INCLUDE`s, and every
class module a `CLASS` names - `Tally CLASS,TYPE,MODULE('Tally.clw')`, in the file or in a file it `INCLUDE`s - whose
`MEMBER` line names the program. `MODULE('Reports')`, with no extension, means `Reports.clw` when that file is
there; when it is not, it is a library. A library's class module, whose `MEMBER` names no program, does not count. When one
is missing, or a file `INCLUDE`s code inside a
procedure, the list says so and gives only the routines and each `MEMBER` module's own data. A procedure that only
an unused procedure calls is not listed; run again after you remove the first.

`--xref=html` writes the cross-reference as pages you can click through, in a folder `explorer` beside the report.
Open `explorer\index.html` in any browser: it lists the files, the procedures, methods and routines, and the global data,
with a box that narrows the lists as you type. The procedures, methods and routines are in a table with their lines,
paths and depth, counted as `--metrics` counts them, and with what each one calls and what calls it, each a link to
that code; click **paths** at the top of the table to put the most tangled first. Each file has a page of its own:
the code as written, coloured, with line numbers, and under it the same figures and calls for each procedure of the
file. Every name on it is a link to the line that declares it - in that file, in a file it
`INCLUDE`s, or, when the run includes it, in the program module. With `--xref=html,vars` or `--xref=html,procs`,
a name the word leaves out that a file it `INCLUDE`s declares is plain text. In `Customers.CustName`, where `Customers` has no
prefix, `Customers.` is a link to the structure and `CustName` a link to the field's own line. Each declaration's name is a link to the list of
its uses at the end of the page, and each use there is a link to its line. A file your code `INCLUDE`s gets a page
of its own too, with the names declared there and where the run uses them, and with the procedures, methods and
routines whose code is in it - in the table too, with what each calls and what calls it; Clarion's own library files get no
page. When files of the run `INCLUDE` two different files of one name, from two folders, each gets its page: the
second one's page has a number after its name, `Defs.inc-2.html`. The same for a file you `INCLUDE` that has the
name of a file of the run but is in another folder: the run's file keeps its page, and the `INCLUDE`d file's page
has the number. The numbers follow the order the files are read, so such a page's name can change when files are
added to the run. The index, the title of each page and the
table name each with the folder it was read from: `Defs.inc in common\` and `Defs.inc in .\` in the index,
`common\Defs.inc:12` in the table. `.\` is the folder of the files of the run, `..\` the folder above it, and a
file from anywhere else is named by its last folders, as many as tell it apart: `...\lib\`. A file whose name
no other file of the run has is named alone. Every line has an address of its own, `Invoice.clw.html#L120`, to send to someone. The list **Tabs**
at the top of each page of code sets how many columns wide a tab is shown: 2, 3, 4 or 8. Pick the width your Clarion editor uses,
and code indented with tabs lines up as it does there. Your browser remembers the choice for the next page; if it does not keep such
things for pages opened from a folder, the choice holds for the page you are on. `--xref-tabs=4` makes the pages start with 4; without
it they start with 8. A width you picked yourself on a page comes before the one the run gave. The pages need nothing
but a browser - no Clarion, no internet. Each run replaces the pages the last run wrote there, and leaves
anything else in the folder alone. The file `explorer.files.txt` in the folder is the tool's own list of the pages
it wrote: leave it there. A run that is refused, or that reads no file, leaves the pages as they were. The text
cross-reference is written too. The index lists the files of one run,
so name them all at once - `*.clw` - for an index that covers every file; a name used only in other files of the
run says "not used in this file".

`--doc` writes a Markdown file beside the report: for every procedure, method and routine, its header line as it is
written, the comment lines straight above it, and where it is. It is a reference to the code that opens anywhere.

`--copies` writes every run of 10 or more statements that appears twice or more, in one file or across the files
of the run. A statement is one instruction - `x = 1`, `if a > b`, `end` - and most lines hold one. The statements
are compared, not the lines: blank lines, comments, spacing and the case of the words are set aside, and the same
statements laid out over other lines are still a copy - `if x then y.` on one line is the same as `if x`, `y` and
`end` on three. Text in quotes, and the text a picture shows - the `kr` of `@N~kr ~10.2` - is compared letter for
letter. A copy with a statement or two changed, added or
removed in the middle - or one line, such as `if errorcode() then return.` - is listed as one copy, with the lines
that differ named. When such a copy is in three places or more and one place is not like the others there, that
place is named: it may be the place a fix was not made. `--copies=<n>` sets the shortest run reported, 3
statements or more.

    12 statements, 2 times:
        Invoice.clw:120-133 (PrintInvoice)
        Credit.clw:88-99 (PrintCredit)

`--copies=names` lists, as well, the copies in which names were changed. `--copies=suggest` writes, under each
copy, the procedure it could become and the call each place would make - a suggestion in the report, never a
change to your code. `--copies-of=<file>,<from>,<to>` lists where else the statements of those lines of a file
appear. All of them are shown in the question *Can it find code that has been copied and pasted?* near the end of
this page.

Each file is named as it was given on the command line, with its folder.

`--compare=<folder>` shows what changed since an older version of your program. Name the folder that holds the
old version. For each file of the run, the file of the same name in that folder is read too, and a file ending
`.compare.txt` beside the report lists each procedure, method and routine that was added, removed or changed:

    === What changed: the files of this run against the files of the same name in C:\Backup\MyApp\ ===

    Invoice.clw
        CHANGED   PrintInvoice: 1 statement changed, 2 added - lines 131, 140-141; old line 128
        CHANGED   PrintInvoice, routine Recalc: 1 statement removed - old line 210
        RENAMED?  CalcTax -> ComputeTax: the same statements - lines 300-322
        ADDED     EditNotes - lines 330-361
        REMOVED   OldTotal - old lines 240-262
        unchanged: 14

    Notes.clw
        ADDED     the whole file: it is not in the old folder

The output folder may be named too, to compare with what the last run wrote there: each file is compared
before the new one is written.

The statements are compared, as `--copies` compares them, so a procedure that was only laid out again is not
listed: other indents, lines wrapped at other places, comments, capital letters, `END` written as `.`, or
`if x then y.` written over three lines. Text in quotes, and the text a picture shows - the `pm` of `@P<#:##pmP` -
is compared letter for letter. A `CHANGED` line says how
many statements were changed, added and removed, then the lines that differ in the new file and in the old one.
`unchanged` counts the procedures, methods and routines whose statements are the same.

Procedures are matched by their names. One that was renamed and not otherwise changed is listed once, as
`RENAMED?`, with both names; renamed and changed, it is listed as one removed and one added. A routine is named with
its procedure. The `MAP` and the data outside the procedures are listed as `(outside any procedure)`, and a
program's own code as `(program)`. A file of the old folder that matches the run's file names (`*.clw`, say) but
has no file of its name in the run is listed as removed, so name all the files of the program at once.

Each file is compared as it was read, before any rule changes it, and the old folder is only read. Inside a long
procedure that changed nearly everywhere - more than a million pairs of statements left to match, such as 1,000
against 1,000, once the statements alike at its start and its end are set aside - the statements are not matched
one by one: all of them, from the first that differs to the last, are counted as different, and the line says so.

`--rename=CUS:Name,CUS:FullName` renames one variable or field - its declaration, and every use the compiler
takes to mean that declaration - and nothing else: a local variable of the same name, a word in a string or in a
comment, a field of another structure, a label in the code with the same name - a `LOOP`'s too - with the `GOTO`,
`BREAK` or `CYCLE` that names it, and an attribute such as `NAME('log.txt')` keep theirs. A parameter is renamed on
its `PROCEDURE` line and in the code; its label in a prototype, in the `MAP` or the `CLASS`, stays as it is, as that
label names nothing. The name of a type - an `EQUATE` such as `HND EQUATE(LONG)`, or a declaration with `TYPE` - is
renamed where it stands as a type too: `CloseIt PROCEDURE(HND h)`, `Ticks PROCEDURE(),HND` and `*HND`. A name that
is also a word of Clarion's structures, such as `Tab`, `Header` or `Window`, is renamed like any other name; the
`TAB` or `HEADER` that opens a structure is not touched. A field with a prefix
is renamed in all its spellings: `CUS:Name`, `Cust.Name`, and `Lines[2].Name` for a field of an array. Any dotted
name it begins or runs through is renamed too: `Rec.A`, `Cust.Addr.City`. When a control of a window or a report has
`USE(Total)`, its field equate `?Total` is renamed with the variable. A prefix is a name of its own: when a
structure declared `Glo LIKE(GloType),PRE(Glo)` is renamed, `Glo:Count` stays as it is. The label of a structure
written as a block - a `GROUP`, `QUEUE`, `FILE`, `CLASS` or `WINDOW` with its fields below it and an `END` - is not
renamed, and the report says so. A field keeps its prefix:
`--rename=CUS:Name,FullName` gives `CUS:FullName`. Give the field with its prefix, `CUS:Name`: `--rename=Cust.Name,...`
is read as a method `Name` of a class `Cust`, and the report then says how to give the field.

A field is not renamed when another structure is declared with the same fields and a prefix of its own, as in
`Copy LIKE(Cust),PRE(CPY)`: `CPY:Name` is then a second name for the field, and it would keep the old one. The
report names that structure.

A rename is made in full or not at all. Nothing is changed, and the report says why and on which line, when:

- the new name is a keyword of Clarion, such as `END` or `LOOP`, or a word that may only label a structure, such
  as `RECORD`, when what you rename is not one; or, for a variable written with no prefix, the name of a data
  type, such as `LONG`. A field's new label may be a data type's name, because a field is written with its
  prefix: `INV:Date`;
- the new name already means something where the old one is used: a variable, a parameter, a variable or a
  procedure of the program module, a procedure of Clarion's that the code calls, a name that a file you `INCLUDE`
  declares or uses, or the `?` label of a control;
- it cannot be told whether a dotted name is the field - `Obj.Name`, when what `Obj` is cannot be read from
  the file;
- it cannot be told which control a `?` label in the code belongs to;
- the program links the variable by its name, and a new name would not link: it is declared with `DLL` or
  `EXPORT` and no `NAME()`, or the export list (`.exp`) that has the name of a file of the run names it (`$TOTAL`
  for `Total`) - other programs find it by that name; or it is declared `EXTERNAL` with no `NAME()`, and no file
  of the run declares it without `EXTERNAL` - the module that does would keep the old name. Run over all the
  modules at once, `*.clw`, and an `EXTERNAL` variable is renamed with the module that declares it. With `NAME()`,
  the variable links by the name given there, and a new label changes nothing for the linker. On a `FILE`,
  `NAME()` is the name of the file on disk, so it does not count;
- the name is a field of a structure declared `BINDABLE` - a `GROUP`, `QUEUE`, `FILE` or `CLASS`, or a structure
  that holds it - and has no `NAME()` on its own line: its label, prefix and all, is its name in a filter or an
  expression text when the program runs (`BIND`, `EVALUATE`, a `VIEW`'s `FILTER`), and a text is never changed.
  With `NAME()` on its line, that is its name when the program runs, and the field is renamed;
- a file you `INCLUDE` uses the name: an `INCLUDE`d file is not changed, so the name would be kept there. The
  same when a file `INCLUDE`d in code where the name can be used could not be read. An `INCLUDE`d file is read
  from the folder of the file that `INCLUDE`s it - `INCLUDE('inc\Body.inc')` from the folder `inc` beside it,
  whatever folder you run the tool from - or from the drive or folder its name starts with. A file that it
  `INCLUDE`s in turn is read the same way, from the folder of the file that `INCLUDE`s it. A file the compiler
  would find only through the redirection file is not read here, so it counts as one that could not be read. Only
  that one file counts - another file of the same name in another folder does not. When the run reads the
  includes and one of them is not found, a file `INCLUDE`d where the name can be used is read again from where the run
  found it, and the files it `INCLUDE`s as above: one of them may be the one that was not found.

A variable the program module declares in its global data can be used by every module, so it is renamed in every
file of the run or in none: when one module cannot take the new name - it declares a variable of that name where it
uses the old one, say, or a file it `INCLUDE`s declares one - no file is changed, and the report names the module
and the line. Run it over the program module and all its modules at once, `*.clw`. When the program module, or a
module its `MAP` names, is not one of the files of the run, nothing is renamed, and the report names the file that
is missing. A class module that sits beside the program, as in `Tally CLASS,MODULE('Tally.clw')`, is one of its
modules too. So is one a `CLASS` names in a file the program `INCLUDE`s, when the module is in the same folder
as that file; and `MODULE('Tally')`, with no extension, names `Tally.clw`. A class module that begins
`MEMBER()` or `MEMBER` alone, with no program named, sees nothing of the program's data, and counts only when its
code uses the old name; a comment, or a longer name that holds it, does not count. StringTheory's and Clarion's
own class modules begin that way. When the file that names the class is found through the redirection file, a
library's file, its class module counts only when its `MEMBER` line names a program. Nothing is renamed either when a
`MAP` `INCLUDE`s a file that is not found - beside the program, or, when the run reads includes, through the
redirection file - or a
file that `INCLUDE`s another one: it may name more modules, and the report names that file.

The rest of the run works on the renamed code. When a module uses a variable that the program module declares, the
checks of the same run find that variable under its new name, as they would without `--rename=`: the picture of a
control that shows it, say, is still checked against the size of the variable.

A text in quotes is never changed. When a text of the file holds the old name as a whole word - `BIND('Total', Total)`,
`EVALUATE('Total > 5')` - the report names it, with its line: `line 12: 'Total' inside a text is not renamed - check it by hand`.
Your program may look the name up in that text when it runs, so change it there yourself if it does.

`--rename=` renames a procedure, a routine or a method too:

- **A procedure**, `--rename=PrintInv,PrintInvoice`: its prototype in the `MAP` (in a `MODULE` there too), its
  `PROCEDURE` line, and every call - with brackets or without, `START(PrintInv)`, and the procedure handed on as a
  value, as in `address(PrintInv)`. Any module of the program can call it, so it is renamed in every file of the
  run or in none: run it over the program module and all its modules at once, `*.clw`.
  A call written on its first parameter, `st.PrintInv(5)` for `PrintInv(st, 5)`, is renamed too. When the tool cannot
  tell whether such a name is the procedure or a method of the object, nothing is renamed and the report says where.
- **A routine**, `--rename=Totals,AddTotals`: its `ROUTINE` line and every `DO Totals` in its procedure.
- **A method**, named with its class, `--rename=Invoice.Print,PrintAll`: its prototype in the `CLASS`, its
  `Invoice.Print PROCEDURE` line, and every `SELF.Print`, `PARENT.Print` and `obj.Print` where `obj` is an `Invoice`
  or of a class derived from it. A method of the same name of another class keeps its name. In a `MEMBER` module,
  `obj` may be an object the program module declares in its data. If the module, or the procedure, `INCLUDE`s a
  file in its data, that file could declare an `obj` of its own, so what `obj` is cannot be told there.

For these, nothing is renamed in any file, and the report says why, when:

- the new name is a word of Clarion's own - a keyword, a data type, or a procedure Clarion has, such as `MESSAGE` -
  or already means something where the old name is used: a variable, a field, a procedure, a routine or a label -
  for a routine, a label anywhere in the code of its procedure, which the routine cannot share a name with;
- the old name is a procedure and a routine as well, or a variable too, or, for a procedure, the label of something
  else in the data - a `DETAIL` band of a `REPORT` that `PRINT` names, for example;
- a procedure has `NAME`, `EXPORT`, `DLL` or `TYPE` on its prototype, or is in the export list (`.exp`) that has the
  name of a file of the run: other code finds it by its name;
- a method's class is declared with `EXPORT`, `DLL` or `EXTERNAL`: other programs call its methods by their names;
- a method has `NAME` on its prototype in the `CLASS`: other code finds it by that name;
- a procedure's name is the whole of a text, as in `CALL('PrintInv')`: a text is never changed;
- the procedure's `PROCEDURE` line or its prototype is not in the files of the run, or its `PROCEDURE` line is there
  twice; or a `MAP` `INCLUDE`s a file that holds its prototype, or a file that is not found - beside it, or, when
  the run reads includes, through the redirection file;
- the procedure has two prototypes with different parameters: it is an overloaded procedure, and which one is
  meant cannot be told;
- another module may use the procedure or the method - the procedure's prototype is not `PRIVATE`, nor in a
  procedure's own `MAP`, or the method's class is declared in the program module's data - and the run does not hold
  the program module and every module its `MAP`s name. `MODULE('Reports')`, with no extension, names `Reports.clw`
  when that file is beside the file that holds the `MAP`;
- a file of the run `INCLUDE`s a file in its code, which may use the name. An `INCLUDE` in the data is read, for a
  procedure, from beside the file - `INCLUDE('inc\Defs.inc')` from the folder `inc` beside it, whatever folder you
  run the tool from: the name is refused when that file uses the old name or declares the new one,
  or when it `INCLUDE`s a `.clw` file. A file that it `INCLUDE`s in turn is read the same way. When the run reads
  includes, a file that is not beside it is looked for where the compiler looks, through the redirection file; a
  file found that way is a library's, such as Clarion's own headers, and refuses the name only when it declares the
  new one - a method of a `CLASS` or `INTERFACE` in it does not count, as a method is called on an object, never by
  its name alone; a variable, an `EQUATE`, a structure, a field or a procedure in a `MAP` does.
  A file `INCLUDE`d in the data of a module, outside its procedures, that is found nowhere refuses the name
  too, as it may declare the new one: the report names the file - give its folder in the redirection file
  (`--red=`), or put it beside the file that `INCLUDE`s it. A `.clw` file that is not found is refused too, as it may hold
  code. Clarion's own files of names, such as `EQUATES.CLW` and `KEYCODES.CLW`, are passed over. For a method, a `.clw` file
  in the data is read the same way: the name is refused when the method's name is written in it, when it `INCLUDE`s
  a `.clw` file, or when it is not found beside the file and is not one of Clarion's own files of names. For a
  routine, a `.clw` file in the data of its procedure refuses;
- a file of the run cannot be read: it may use the name, which would then keep the old name there;
- there is a routine of the name in two procedures;
- the method is `VIRTUAL` or `DERIVED`, or written twice, or its class is not declared in the files of the run; or a
  class it is derived from, or one derived from it, has a member of either name; or a method of that name is called
  on an object, or through `SELF` or `PARENT`, whose class cannot be told or is not declared in the files of the
  run - a class from an `INCLUDE`d file or a library may be derived from it, and its calls would keep the old name.

The report says where, or why nothing was renamed: the name is not declared in this file (nor, for a `MEMBER`
module, in its program module), or is the label of a structure written as a block; the new name gives a field another prefix; the new name already means something where
the old one is used
(a variable, a structure, a field of the same structure, a procedure or a routine); the name is declared in several
procedures and which one is meant cannot be told; or a use of it may mean a declaration in an `INCLUDE`d file that
was not read. In a program of several modules, run it over every module at once: each module that uses a global
of the program module is renamed with it. In a `MEMBER` module, a name the program module declares in its data
means that global: a procedure's own variable of the same name, and its uses, keep their name. A file a module
`INCLUDE`s is not changed: a use of the name in one keeps
the old name, and the report says so.

With `--generated`, nothing is renamed in any file when the name is used on a line the templates wrote - a
procedure's prototype in the generated `MAP`, for example. The report names the file and the line. Such a name
belongs to the application: rename it there, in the IDE, and generate the code again. Without `--txa=`, every
line of a `--generated` run counts as the templates' code, the code in your embeds too, so nothing can be
renamed; the report then says to give the `.txa` with `--txa=`.

## Template exports (`.txa`) - what runs, and what is refused

VitTransform will transform a `.txa` (a Clarion template export) as well as a `.clw`. It is
recognised by the extension; you do not have to say anything.

```
VitTransform vitrules.txt MyApp.txa out
```

**Only the source you embedded is touched.** A `.txa` is mostly template data - the procedure
list, prompts, window definitions, the `NAME` / `FROM` / `PRIORITY` lines. None of that is
Clarion, so none of it is transformed, and the file comes back with its structure byte-for-byte
as it was. Your code lives in the `[SOURCE]` blocks, and that is the only place anything changes.
The `[SOURCE]` and `[END]` lines, and the `PROPERTY:BEGIN` / `PROPERTY:END` / `PRIORITY` directives inside a
block, are kept out of the way of every rule and every layout tidy-up - even when a block of your code is
left open across one of them - and come back exactly where they were, in column 1.

### What the analyses do differently on a `.txa`

**A template export does not contain the code the template generates**, so a check that
relies on seeing every use of something is only seeing half the story: a variable used
only by generated code looks unused, a routine called only from generated code looks
unused, and a read in generated code is invisible to the check that decides whether
`,AUTO` is safe. Rather than giving up on the whole file, each check does as much as it
honestly can:

| | on a `.txa` |
|---|---|
| `UnusedVars`, `UnusedAssignments`, `AutoCheck` | **Restricted** to a procedure or routine contained **wholly inside one embed**, where every possible reference really is visible. In practice that mostly means routines - a template procedure's code is spread across embeds with generated code between them. Anything spanning embed points is left alone, and the report counts what was withheld and why. |
| `UnusedRoutines` | **Annotates, never removes.** "No `DO` found" is not proof here, so an apparently-unused routine gets a `! possibly not used - ...` comment above its header for you to check - added once, not per pass. |
| `ShadowedName`, `UncalledProc` | **Not run.** Both need to see every declaration and every call, and the template's generated code is not in the file. |
| `UnreachableCode` | **Stops at the edge of an embed.** A `RETURN` only makes the code after it unreachable *within its own embed*: generated code between two embed points can bring the flow back without this file showing it, so the search for unreachable code never crosses from one embed to the next. |

The report says so rather than quietly finding less:

```
BUILTIN UnusedVars: RESTRICTED on a .txa to procedures/routines wholly inside one
embed - the template's generated code is not in this file, so anything spanning
embed points cannot be decided here. Run on the generated .clw for full coverage.
```

**For full coverage, run the analyses on the generated `.clw`**, where the whole
procedure is visible. Everything else - the rule files, the idiom cleanups, the layout
tidy-ups - runs normally. To have the whole program checked and the changes still made in your `.txa`, give it
both: see [Generated code with its `.txa`](#generated-code-with-its-txa---fix-only-your-embeds).

The other possible-bug checks run on a `.txa` as they do on a `.clw`. They see only the code you embedded,
so read each comment with that in mind: the generated code may do what the comment says is missing.

**The pictures of your windows and reports.** A procedure's window and its Data pad are template data in a
`.txa`, not code, but `PictureWidth`, `PictureDisplay` and `PictureSign` read them anyway. They look at a control
whose `USE` names a variable declared in the same export: in the procedure's Data pad (a variable, or a field of a
`GROUP` or `QUEUE` there), or in the program's global data. They find:

- a text picture (`@s`) that is not the size of its variable;
- a number picture (`@n`) on a `DECIMAL` that shows fewer digits or decimal places than the variable holds, or
  takes more than it can keep, or has no sign;
- a date or time picture (`@d`, `@t`) on a text variable too short to keep the date or the time, which the
  control stores as a number.

A name the procedure also declares outside its Data pad - in its embedded code, such as a local of its data
embed, or as one of its parameters - is not mixed up with a global of the same name: its size is not known from
the export, so its controls are left alone. The fields of a `GROUP` or `QUEUE` declared with `TYPE`, and the
members of a `CLASS`, are not variables of the procedure, so a `USE` of such a name is read as the global it is.

A comment cannot be written into a window, so what is found is listed in the report, under the file, with the
line of the control in the `.txa`:

```
MyApp.txa: 1 finding(s) about the pictures of its windows and reports, listed here - a comment cannot be written into a window or a report of a .txa:
    line 128: ! #Possible bug: ENTRY(@s20) takes 20 characters, and LOC:Name holds 40 - a longer value is not shown whole, and is cut to 20 when it is edited
```

With `--fix=lint-picture-width` a text picture is put right in the `.txa` instead - `ENTRY(@s20)` becomes
`ENTRY(@s40)` - and the rest of the control is kept as it was. A number, date or time picture is only listed.
These findings count for `--fail-on=` and are written by `--sarif` with the line of the control, and
`--baseline=` holds them as it holds any other: one the baseline holds is not listed, and not fixed.
Fields of the dictionary are not checked this way, because a `.txa` does not hold the dictionary; nor are the
columns of a list. For those, give the generated `.clw` files as well: see
[Generated code with its `.txa`](#generated-code-with-its-txa---fix-only-your-embeds).

### Why it needs pre-processing at all

In a `.txa` your embedded code starts in **column 1**, and in Clarion column 1 is where a label
goes. Read as it stands, every line of your code would look like a label. So the tool prepares
the file before it reads it and restores it afterwards: code inside `CODE` embeds is shifted one
column to the right (in an embed whose name does not say what it holds, such as `%AfterFileOpen`, only the lines
that cannot be a declaration are: an assignment, a call with brackets, or a statement such as `IF` or `RETURN`),
a `PROCEDURE` header is added for each procedure so that its declarations
and its code belong together, `WHEN` lines that continue over several rows are joined into one,
and everything that is template data is set aside. Each of those steps leaves a marker saying
how to undo it, and they are undone in reverse order at the end - so a run that changes nothing
gives you your file back exactly as it was.

### The rest of the limits, in one place

- **Only `[SOURCE]` blocks are treated as Clarion.** Rules can only fire there. Everything
  outside one - the procedure list, prompts, window definitions, `NAME` / `FROM` / `PRIORITY`,
  and everything about the application and its templates that comes before the first `[DATA]` -
  is set aside during the run and put back exactly as it was. The one change made outside a
  `[SOURCE]` block is the picture of a window or report control, with `--fix=lint-picture-width`.
- **The checks are limited**, as described above - full coverage needs the generated `.clw`.
- **The reports `--xref`, `--calls`, `--metrics`, `--doc`, `--copies`, `--files` and `--unused` skip a `.txa`.** A template export does not
  hold the whole program. Run them on the generated `.clw`.
- **Declarations stay in column 1.** In a DATA embed, column-1 text really is a label and is left exactly where
  it is. So is a name alone on its line in an embed whose name does not say that it holds code: a call written
  without brackets, such as `Refresh`, is read as a label there. Write `Refresh()` to have it read as a call.
- **A `.txa` that holds a control character is checked but not written.** While the tool works on
  a `.txa`, it marks some of its lines with control characters, the character codes 0 to 8. A
  template export does not hold these, so in practice this does not happen. If a file
  does, it is read and checked, and its findings are listed, but nothing is written, and the report
  says why. Accented letters, in any Windows code page, are not affected: they are written as they were.
- A `.txa` is recognised **by its extension alone**. Rename a template export to `.clw` and it
  will be parsed as Clarion source, which it is not.

---

## Generated code with its `.txa` - fix only your embeds

If your program is made from an application (an `.app`) and a dictionary, the templates write most of its `.clw`
source every time you generate. A change made in that code is lost the next time you generate. The code you typed
into embeds is yours: it is kept in the application, and a change to it lasts.

Give VitTransform the generated `.clw` files and a `.txa` export of the same application, and it does both halves
of the job. It reads the whole program in the `.clw` files, so every check sees all of it. And it writes the
changes to your own code into the `.txa`, which you import back into the application.

**What you need**

1. **Embed comments.** In the application, open **Global Properties**, press **Actions**, and on the **General** tab
   tick **Generate EMBED comments**; then generate the application. The generated code then has a comment line
   where each embed that holds your code starts and ends, and that is how VitTransform tells your code from the
   templates' code.
2. **A `.txa` exported after that generate** (**Application -> Export Application To Text**), so that the `.txa` and
   the `.clw` files match. Do not edit the generated `.clw` files by hand in between: the checks read them as they
   are, and a line changed there is replaced the next time the application is generated.

   To work on only some of the procedures, use **Application -> Selective Export** and choose them. Still give
   VitTransform all the generated `.clw` files, so that the checks see the whole program.

**Run it**

```
VitTransform vitrules.txt C:\Apps\MyApp\*.clw out --txa=C:\Apps\MyApp\MyApp.txa
```

Give the folder the application generates into, as one pattern such as `C:\Apps\MyApp\*.clw`; a `.clw` in it with
no embed comments - a file you wrote by hand, say - is read and checked and not changed. `out\MyApp.txa` is your export with the changes made to your code;
everything else in it is exactly as it was. The `.clw` files are not written. Import `out\MyApp.txa` into the
application (**Application -> Import Txa**), generate, export again and run once more: this time there should be nothing
more to change in your code, and when nothing in your code changes no `.txa` is written at all. The output folder cannot be the folder
the `.txa` is in - the run refuses, so that your export is never written over unasked. With `--in-place` instead of an output folder, the `.txa` itself is written over, and a copy of it as it
was is kept first as a `.bak`. With `--dry-run` nothing is written, and the report says how many changes the
`.txa` would get.

**When you import it**

Clarion imports every procedure that is in the `.txa`; you cannot pick some of them at this point. Export and import
work the same way with the ABC and the Clarion (legacy) templates.

Clarion does not merge. If the application already has a procedure of the same name, it shows a **Procedure name
clash** window with three buttons:

| Button | What it does |
|---|---|
| **Replace All** | The procedures in the `.txa` take the place of the ones in the application. **This is the one you want here.** |
| **Auto Rename** | Keeps your old procedures and gives the imported ones new names, so you end up with two of each. |
| **Prompt** | Asks you for another name for each one. |

**Auto Rename** is the button already selected, so pressing Enter picks that one.

**Replace All** also replaces anything you changed in those procedures after the export. So export, run VitTransform
and import again before you do any more work in the application, and keep a copy of the `.app` file first.

**What is changed**

- **The code in your embeds** gets every rule, check and layout tidy-up of the style you chose, as any `.clw`
  does. Because the whole program is in front of it, the checks that are limited on a `.txa` on its own (see
  [What the analyses do differently on a `.txa`](#what-the-analyses-do-differently-on-a-txa)) run in full.
- **A change that goes across two of your embeds** - an `IF` opened in one embed and closed in another, with the
  templates' code between them - is written into both, or into neither.
- **A variable declared in a procedure's Data pad** can get a new size (a `STRING`, `CSTRING` or `PSTRING`), and
  can have `,AUTO` added or taken off. A new size goes into the variable's picture and its default controls in the
  `.txa` too, so a control you place on a window later gets the new size as well. Any other change to such a line
  is not made.
- **The picture of a window or report control**, with `--fix=lint-picture-width`: a control whose picture is not
  the size of its field gets the right picture in the `.txa`'s window or report. The rest of the control is kept
  exactly as the window designer wrote it. Without the switch, what the check found is listed in the report.

**What is not changed**

- **The templates' code.** It is read and checked, and never changed. A change that would touch even one line of
  it is not made, and the report says so. What a check finds there is listed in the report under the file, and is
  not written into any file: a comment there would be gone the next time you generate. These findings do not count
  for `--fail-on=`, are not in the `--sarif` file, and `! #ok` and `--baseline=` do not hide them.
- **Code templates**, such as one that calls a procedure or does a lookup: their code is written from the
  template's prompts, so it is the templates' code too.
- **A call of a procedure that you placed in an embed** from the list of procedures, not typed as source. The code you
  wrote before it and after it gets every change, and the call stays where it is between them.
- **A field of the dictionary.** It is not in the `.txa`. A check that finds its size wrong says so in the report;
  change it in the dictionary.
- **A `.clw` with no embed comments in it** - a module with no embeds of yours - is all the templates' code: it is
  read and checked, and nothing in it changes.
- **A block of your code that is in none of the `.clw` files named** is left as it is, and the report counts it.
- **The code of a control you deleted.** Clarion keeps the code you wrote for a button or another control after you
  delete it from the window: it is still in the `.txa`, but it is never generated. It is left as it is, and the report
  names it.

**When it stops**

- **No file of the run has embed comments.** The run is refused, the report says how to turn them on, and nothing
  is changed.
- **A `.clw` that was not generated from this `.txa`** - an older export, a `.clw` generated from another state of
  the application, or one changed by hand. VitTransform finds it when a block of your code in the `.txa` is not in
  the `.clw` exactly as it is there, and the report names the block. Nothing is written, not even the `.txa`:
  generate and export again, and run once more.
- **Your code cannot be told from the templates' code for sure** - for example the same block of yours twice in one
  embed point, among lines the templates wrote that read the same. Nothing of that file is written, and the report
  says which block; the files are not at fault, so generating again does not change it.
- **The changes of one file cannot all be put back into the `.txa`** - for example a line of yours whose indent
  was changed so that it can no longer be matched to the block it came from, or a line added where two of your
  embeds follow each other with no line of the templates between them - a comment a check writes above the first
  line of the second - as which of the two it belongs to cannot be told. None of that file's changes is
  written, and the report says why; the changes of the other files are written. The exception is a run that
  renames a variable of the program module with `--rename=`: it is renamed in every file or in none, so the
  `.txa` is then not written at all. Run again without `--rename=` to get the other changes.

In each of these cases the run ends with ERRORLEVEL 1, so a batch file can see that the run is not complete.

**Without the `.txa`**

`--generated` on its own reads and checks the `.clw` files, and changes nothing: without the `.txa` it cannot tell
your code from the templates' code, so every line counts as generated and what the checks find is listed in the
report. To have your embeds fixed, give the `.txa` with `--txa=`.

---

## `.clw` and `.inc` - what differs

Name either and it is transformed; there is nothing to switch on. But two things behave
differently on an `.inc`, and both come from the same fact: **an include file is only part of a
program.** The rest is in the files that include it.

**An `.inc` that only declares things turns `UnusedVars` off, and the report says so.** A file of
equates, or any `.inc` with no `CODE` statement in it, never uses what it declares - the uses are
in the programs that include it, and this run cannot see them. Looked at on its own, *every*
declaration in it seems unused, and the check would comment out the whole file. It notices this
and skips the file instead:

```
BUILTIN UnusedVars: no CODE statement in file (include fragment) - skipped
```

It is the same problem as the `.txa` case above: a check that assumes it can see every use.
`UnusedRoutines` protects itself the same way: a routine that belongs to no `PROCEDURE` in the
file is the tail end of a procedure in another file, and every `DO` that calls it is there too, so
such routines are kept and the report says so once. `UnreachableCode`, the rules and the layout
tidy-ups are unaffected and run normally.

**A rule that checks a type needs to see the declaration.** A rule written on `st.method(...)`,
where `st` must be a `StringTheory`, fires only when the tool can be sure of what `st` is. The
common miss is an object reached **through a class field declared in a `.inc`** -
`myObj.buffer.trim()`, where `buffer &StringTheory` is declared in the class's header file.
When Clarion is installed, the tool finds it and reads the `INCLUDE`d files on its own, so that type is
known. Where Clarion is not installed, or a header cannot be found, the type stays unknown and the rule does
nothing rather than guess - so the change quietly does not happen. Three ways round it, in order of preference:

| | |
|---|---|
| `--thorough` | reads the `INCLUDE`d files, and a header that cannot be found is an error: the run exits 1 and says which - so you know the type was found properly. The right answer. |
| `--root=<dir>` | the same, when you would rather name the Clarion install than have it found |
| `ASSUME st* StringTheory` | a rule-file line saying "identifiers named like this are that type". Useful when the declaration is somewhere the tool cannot reach at all. A `CLASS`, `QUEUE` or `GROUP` declared in the file, or in an INCLUDEd file the tool reads, keeps its own type, whatever its name |

`--loose` also makes more rules fire, but it does so by switching the type check off rather than
by working the types out, so it is the blunt option: it will also match things the check was there
to keep out.

---

## Choosing what runs: groups, choices, styles

A rule file can offer *alternatives* - for example, some teams want blank tests spelled
`if ~s` (compact) and others want `if s = ''` (explicit). The selection system lets one
rule file serve both, and lets you pick per run.

### In the rule file

```
! -- an on/off group: these rules run only when the group is selected --
GROUP mystricter, OFF                   ! OFF = opt-in, unselected by default
if st.instring('a') = 0   ==>  if st.containsChar('a') = false
ENDGROUP

! -- a CHOICE: two groups, only one can be on --
GROUP blank-asis, CHOICE(blank-test), DEFAULT
ENDGROUP
GROUP blank-collapse, CHOICE(blank-test)
if s = ''   ==>  if ~s
ENDGROUP
GROUP blank-explicit, CHOICE(blank-test), REVERSE(blank-collapse)
ENDGROUP

! -- styles: named combinations, shipped with the file --
STYLE optimised = blank-collapse
STYLE quiet     = blank-asis
STYLE readable  = blank-explicit
```

Reading that:

- `GROUP name ... ENDGROUP` wraps rules into a switchable bundle. Rules outside any
  group are always on. A style whose list begins with `-*` turns them off, and every group
  with them, and then runs only the groups it names - that is how `lint` is written.
- `OFF` makes a group opt-in (unselected unless you ask for it).
- `CHOICE(name)` puts groups in one choice - selecting one deselects the others,
  like radio buttons. `DEFAULT` marks the file's default pick for that choice.
- `REVERSE(other-group)` **builds the opposite of another group's rules for you**. `blank-explicit` above contains the reversed rules of `blank-collapse`
  (`if ~s ==> if s = ''`) without anyone writing them by hand - so the two spellings can never
  drift apart.
  A rule whose opposite cannot be written as a rule gets no twin: the report warns `REVERSE: rule <id> is not
  reversible, skipped` and says why. Write that one by hand in the reversed group; the rest are still built for you.
- `FINAL` makes a group wait. Its rules run once, after every other rule has finished, and nothing
  runs after them except the lining-up of comments.
- `NEEDST(3.90)` marks a group whose rules need that StringTheory version or later. When
  `--stversion=` names an older one, the group is not run, even when it is asked for by name,
  and the report lists it as held back. Write the version as `StringTheory:Version` writes it.
- `STYLE name = group, group, ...` ships a named combination. Members are always
  **names, never line numbers**, and a `-name` member means "explicitly off".

**When to use `FINAL`.** Some rules write a compact form that the other rules do not recognise. Run
alongside them, a later rule could meet that form and undo good work. Mark such a group `FINAL`. A
`FINAL` rule runs once only, so one `FINAL` rule cannot build on another.

### On the command line

| Switch | Effect |
|---|---|
| `--style=<name>` | Apply a shipped STYLE (or a loaded profile) by name. Overrides the rule file's `DEFAULTSTYLE`, if it has one. |
| `--stylefile=<file>` | Load a profile file (`STYLE`, `LASTUSED` and `SETTINGS` lines) - e.g. the one VitStyle saves; VitStyle writes the `STYLE` and `LASTUSED` lines, and a `SETTINGS` line when you saved with alignment settings changed in its Align panel; you can also add one by hand. A `SETTINGS <style> <key>=<value>...` line sets alignment options for that style; a command-line switch always wins over the profile. |
| `--group=<name>` | Select a group (on top of the style/defaults). **Repeat the switch for several groups.** |
| `--nogroup=<name>` | Deselect a group. Repeatable, same as above. If `--group=` and `--nogroup=` name the same group, the group is off, and the report says so. |
| `--stversion=<n>` | The StringTheory version your code is built with, if it is older than 3.90 - for example `--stversion=3.84`. The groups that need 3.90 are not run, even when asked for by name, and `inLine()` is never written to search backwards. Without it, 3.90 or later is assumed. |
| `--ignoremarks` | **Use with care.** Tells the tool to stop protecting a StringTheory's encoding marks, so more code is changed. Wrong for code that uses `base64Encode()`, `gzip()`, `toUnicode()` and the like - read [The `--ignoremarks` switch](#the---ignoremarks-switch) first. Off unless you ask for it. |
| `--batch` | **Unattended.** Never open a modal box; anything that would have been one is appended to `vt-batch.log` instead - not suppressed, since each is something you must see (a rule file refused to load, output that is not on disk). The log is written in the folder you run VitTransform from; if that folder cannot be written, it is written in your output folder instead, and if that fails too, in your Windows temp folder. Also makes `--thorough` take the newest Clarion rather than asking. Required by unattended build scripts, which have nobody to click OK |
| `--dumptokens` | **For fault-finding.** Writes the file as the tool read it, and what it found wrong in its block structure - see [Switches for fault-finding](#switches-for-fault-finding). |
| `--acdiag` | **For fault-finding.** Writes a log saying why each comment was left in the column it is in. Use it when a comment sits where you did not expect, and send the log with your report - see [Switches for fault-finding](#switches-for-fault-finding). |

> **Comma lists work.** `--group=a,b` and `--group=a --group=b` are equivalent, and comma
> lists are equally fine inside STYLE lines and profile files.
>
> **A path containing a space must be QUOTED** - `VitTransform vitrules.txt "C:\My Source\a.clw" out`.
> The command line splits on spaces, so an unquoted path arrives as two arguments. Quoted
> positionals work everywhere a path is accepted.

A `SETTINGS` line in a profile file names a style declared before it, and then any of the
alignment switches, written without the `--`:

```
SETTINGS mystyle cmtgap=2 cmtlimit=100 cmtop=bar
```

The words allowed are `cmtgap`, `cmtlimit`, `cmtslack`, `cmtoutlier`, `decloutlier`, `cmtwrap`,
`cmtsplit`, `cmtreach`, `cmtinner`, `cmtrun`, `width`, `cmtfloor`, `contindent`, `cmtkeep`,
`cmtop`, `cmtend`, `cmtcont`, `cmtbar` and `ignoremarks` (`on` or `off`; read the warning on `--ignoremarks` in the table above before
you set it), with the same values as the switches in
[Appendix B](#appendix-b-every-switch). An unknown word, or a value missing after the `=`, stops the run.

No switches = the file's defaults. Every report starts by listing **which groups ended up on
and why**, so a run can always be repeated exactly.

```
VitTransform vitrules.txt src\*.clw out --style=readable
VitTransform vitrules.txt src\*.clw out --style=optimised --group=and-or-brackets
VitTransform vitrules.txt src\*.clw out --stylefile=VitStyle.profiles.txt --style=mystyle
```

### The `--ignoremarks` switch

**Use with care.** A StringTheory remembers more than its text. When you call `base64Encode()`, `toUnicode()` or
`gzip()` on it, or give it another object's value, it keeps a mark saying so, and its `encoding`, `base64` and
`gzipped` properties say what state the text is in. Several clean-ups leave your code alone when they cannot be
sure those marks survive the change. For example: a copy made with `tmp.setValue(st.getValue())` takes the text
but **not** the marks, so dropping the copy and reading `st` instead could change what `tmp.base64Encode()` does
next. This switch tells the tool to **stop guarding those marks**, so more code is changed.

Give it ONLY if your code never:

- calls `base64Encode()`, `base64Decode()`, `gzip()`, `toUnicode()`, `toAnsi()`, `setEncodingFromBOM()` or
  `loadFile()` (which reads the character set from the start of the file)
- reads the `encoding`, `base64`, `gzipped`, `base64NoWrap` or `EndOfLastLine` properties
- calls a method whose answer depends on them, such as `chars()`, `equals()` or `clip()`
- reads `lastError`, `winErrorCode` or `eof` from a copy of another StringTheory
- gives one StringTheory another one's value expecting the marks to come with it

If it does any of those, the switch can make the tool produce code that encodes a value twice, or reads a mark
that is no longer set, and nothing in the report will catch it. It also lets `st.setValue('')` become
`st.free()`, and `st.setValue(st.getLine(n))` become `st.setValueFromLine(n)`, on any StringTheory - without it,
only on a local that nothing in the procedure marks. Every report of a run that has it says so, on its own line:
`[selection] marks: IGNORED`. Off unless you ask for it. A profile can carry it as `ignoremarks=on` (see
[Choosing what runs](#choosing-what-runs-groups-choices-styles)).

### Switches for fault-finding

**`--dumptokens`** - A diagnostic for people working on VitTransform itself. Writes the file as the tool sees it
after reading its includes to `<file>.tokens.txt` - named after the **transformed file** (with a wildcard
source, the last file transformed) - and reports three things it found in that file's block structure: a block
opened **inside brackets**, where nothing can open one; a block **opened and never closed**; and a **close that
closes nothing**. Needs the included files read - an ordinary run reads them when it finds Clarion; otherwise
add `--thorough` or `--root=<dir>`.

**`--acdiag`** - Explains why comment alignment left each comment where it is. After the columns have settled,
every comment that ends up in a different column from the one above it is reported with the numbers behind the
decision, and two marks: `FROZEN` (an anchored comment sets the column) and `OUT-OF-WINDOW` (the nearest comment
above it is more than `--cmtrun` lines up - a measurement of how far the look-back could see, not a reason the
comment stayed; a gap on its own ends no run). Writes to a `Log on <date> at <time>.txt` in the current folder.
Use it when a comment sits where you did not expect - a line reporting a non-zero adjustment that the output
does not show has been *decided* but not *applied*, which is a different bug from one that was never decided at
all.

### What the StringTheory rule file offers

> The groups, choices and styles below all live in `vitrules.txt`.

**A run with no `--style=` gets `optimised`.** The rule file carries a file-level line

```
DEFAULTSTYLE optimised
```

which names the style a run with no `--style=` gets. The report says where it came from, so
two runs of the same command line can never differ without saying so:

```
[selection] style: optimised (file default - DEFAULTSTYLE)
```

It is a **default, not a starting point that other styles add to**: it applies only when you
give no `--style=`. An explicit `--style=` **replaces** it - the style you ask for is the
style you get, and anything the default style would have switched on that your style does not
mention is left as the file sets it. A choice your style does not mention falls back to the
member marked `DEFAULT`, and `--group=` and `--nogroup=` are applied on top of whichever style
is in force. Remove the `DEFAULTSTYLE` line and every choice falls back to its `DEFAULT` member
instead, and the report reads `style: (file defaults)` - which is exactly how a rule file with
no `DEFAULTSTYLE` line behaves.

`DEFAULTSTYLE` is refused in a `--userrules=` file, like `STYLE` and `LASTUSED`. A user
file is *added to* the shipped one, so a `DEFAULTSTYLE` there could quietly change every
choice in a rule file it does not own.

**Choices** - exactly one member of each is ever on:

| Choice | Members (default first) | Effect of the non-default member |
|---|---|---|
| `choose-test` | `choose-collapse` / `choose-explicit` | `choose(a = b, true, false)` -> `choose(a = b)`, or restore the long form |
| `fastcompare` | `fastcompare-on` / `fastcompare-off` | `fastcompare-on` compares a StringTheory's text where it lies, with no copy made: `st.getValue() = w` becomes `choose(st._DataEnd < 1, '', st.valuePtr[1 : st._DataEnd]) = w`. The other side of the comparison can be anything, and `upper()` or `lower()` around the call is kept. `fastcompare-off` leaves the call as written. Every shipped style picks `fastcompare-off`; a style of your own that does not name this choice gets `fastcompare-on`. `--group=fastcompare-on` turns it on |
| `blank-test` | `blank-asis` (default) / `blank-collapse` / `blank-explicit` | leave blank tests as written; or `if s = ''` -> `if ~s`; or the other way |
| `zero-test` | `zero-asis` (default) / `zero-collapse` / `zero-explicit` | leave zero tests as written; or `if n = 0` -> `if ~n`; or the other way |
| `delete-mode` | `delete-remove` / `delete-comment` | a `DELETE` rule removes the statement, or comments it out with the reason beside it |
| `reindent` | *(none)* / `cosmetic-reindent-2` / `-3` / `-4` | selects `BUILTIN Reindent` and its indent width. No default - reindenting is off unless you pick one |
| `findchar-form` | `st-findchar-keep` / `st-findbyte` / `st-findchar` | which spelling a single-character search uses. The default member is **empty** - neither spelling is touched. `st-findbyte` (in `optimised`) converts to the byte methods, `st.findChar('=')` -> `st.findByte(61) ! '='`; `st-findchar` (in `readable`) converts back |
| `getvalue-form` | `st-getvalue-asis` / `st-getvalue-slice` / `st-getvalue-slice-all` | how a StringTheory's value is read. `st-getvalue-asis` (in `plain`, `optimised` and `readable`) leaves `getValue()` as written. `st-getvalue-slice` changes it in a `RETURN` only: `return choose(st._DataEnd < 1, '', st.valuePtr[1 : st._DataEnd])` - the text read where it lies, with no call, and `''` when it is empty. In a procedure that returns `*STRING` it writes an `IF` instead, because a `choose()` would not compile there. `st-getvalue-slice-all` (in `extreme`) changes it everywhere - assignments, arguments, joined strings, comparisons - and makes many lines longer. `--nogroup=st-getvalue-slice-all` leaves it out of an `extreme` run; add `--group=st-getvalue-slice` for the `RETURN` form only. Nothing changes it back |

**Standalone groups** - independent on/off switches. This is all of them. Many have a longer
description, with examples, in the table under [What `vitrules.txt` gives you](#what-vitrulestxt-gives-you);
the possible-bug checks (the groups whose names start `lint-`) have theirs in
[Appendix C.4](#c4-possible-bug-checks). In the Default column, **ON** means on in every style; *optimised* means on in a run with no `--style=`
(which is `optimised`) and in `extreme`, and off in `plain` and `readable`; off means off unless you
ask for it. The `lint` style is the one exception to all three: it turns on
every `lint-` group and turns off every other group.
The groups whose names start `lint-` are the possible-bug checks. Each adds one comment line above the
line it is about and changes no code; `--nogroup=<name>` turns off one that is ON, and `--group=<name>`
turns on one that is off.

| Group | Default | What it does |
|---|---|---|
| `lenclip-collapse` | **ON** | `if len(clip(s)) > 0` -> `if s` (and the `= 0` / `<> 0` spellings, in `if`/`elsif`/`and`/`or`/`while`/`until`) |
| `known-ranges` | **ON** | remove a test that cannot fail, using what an earlier line established |
| `if-chain-to-case` | **ON** | an `IF`/`ELSIF` chain testing one expression becomes a `CASE` |
| `dead-cleanup` | **ON** | comment out a store nothing reads, and a statement nothing can reach |
| `unused-routines` | **ON** | comment out a routine no `DO` can reach |
| `inline-singleuse` | **ON** | retire a temporary that only carries a value to the very next line. **One of the two passes that MOVE code** (the other is the hoist, `deadcode`) |
| `byte-loop-to-call` | **ON** | `ByteLoopToCall` - a byte-by-byte loop over the value that counts a character, or stops at the first one, becomes one call: `n += st.count('x')`, `if st.containsChar('x') then found = 1.` or, with `pos = 0` on its own line before the loop, `pos = st.findChar('x')`. Only when the loop holds that one test on one character, and the index is used nowhere else |
| `line-search-to-inline` | **ON** | `LineSearchToInLine` - a loop that looks through the lines for a value becomes one call: `if st.getLine(i) = x then found = 1 ; break.` over every line becomes `if st.inLine(x,,,,,st:wholeLine) then found = 1.` Only when the loop does nothing else, the value sought is a literal, a `getValue()` or a string variable, and the line number is not used. A loop that wants the LAST match becomes a search backwards, `pos = st.inLine(x, -1, st.records(), 1,, true)`, which needs StringTheory 3.90; with an older `--stversion=` that loop is left alone |
| `change-before-split` | **ON** | `ChangeBeforeSplit` - a change made to every line of a split in a loop (`upper`, `lower`, or a `replace` of two literals), whether the loop loads-changes-stores or writes it on one line as `setLine(i, upper(getLine(i)))`, is made once to the whole value, before the split, and the loop goes. Only when the loop is exactly load, change and store over every line, nothing reads the value after the loop before writing it, and the loop is sure to follow the split |
| `drop-value-copy` | **ON** | `DropValueCopy` - a StringTheory that only ever holds a copy of another one's value, and only reads it (a *scratch*, as this table calls such a working copy), is dropped: the copy line goes and its reads read the other object. Only when the scratch is only read afterwards, nothing changes the other object in between, neither is handed whole to a call, the copy is sure to run before every read, the scratch is a local not used before the copy, and the copy line has no comment |
| `take-over-value` | **ON** | `TakeOverValue` - a StringTheory loaded with a copy of another one's value, where that other one is never mentioned again, takes it over: the copy line goes and every later mention of the scratch names the source, whatever it does with it. Only when the source is a local of the procedure never mentioned after the copy, the scratch is a local not mentioned before it, the copy runs at most once and before every later mention, and the copy line has no comment |
| `cut-to-split` | **ON** | `CutToSplit` - a value cut at its first separator into a head and a tail, `p = x.findByte(32)` with the two slices, is a split: `x.split(' ')`, the head `x.getLine(1)`, the tail `x.getLines(2, 0, ' ')`, and the test of `p` a test of `x.records()`. Only when every use of `p` is one of those, `x` is a local whose own lines are in use nowhere, and its value does not change between the cut and the last read |
| `split-in-place` | **ON** | `SplitInPlace` - a scratch copied from a local only to be split is that local, split in place; where the local's value is read after the lines were loaded into it or the copy's value was freed, `join(separator)` goes in first and gives the value back byte for byte. Only when the scratch never writes its lines and is not handed to a call, the local's own lines are in use nowhere and it is not mentioned while the scratch is in use, the split is plain, and neither is a parameter or a reference |
| `resplit-to-lines` | **ON** | `ResplitToLines` - a joined range of one object's lines, `rest.setValue(full.getLines(2, 0, ' '))`, split again on the same separator, is those lines: the copy folds into the object, `full.deleteLine(1)` where the copy was and `full` everywhere `rest` was. A `trim()`, `clip()` or bare `setLeft()` or `setRight()` of the copy between the two only changes empty pieces at the ends, so it may stand there, and it moves to after the join - but only when every loop over the lines skips an empty piece first, and only as part of a fold that goes through |
| `merge-adjacent-case` | **ON** | `MergeAdjacentCase` - two tests of one expression, one after the other, become one `CASE`: after a `CASE` with no `ELSE`, a second `CASE` on the same expression or an `IF` on it joins as arms, when every arm of the first jumps out or shares no value with the second and leaves the expression alone. |
| `merge-same-test` | **ON** | `MergeSameTest` - a second `IF` with the same test as the `IF` before it joins it: its statements go to the end of the first one's halves. Plain assignments may stand between the two. |
| `queue-scan-get` | off | `QueueScanGet` - a `LOOP` that reads a `QUEUE` from the top to find one row becomes a keyed `GET`, `i`, the record and `ERRORCODE()` ending as the loop leaves them. Turn it on only where each value of the field is held by one row, or the queue is sorted by that field (first, ascending) when it is searched: otherwise the `GET` may find another row holding the value. `--group=queue-scan-get` turns it on |
| `count-once` | **ON** | `CountOnce` - a `QUEUE` counted again for every row of a loop over it is counted once, before the loop, into a queue the tool declares. |
| `empty-from-end` | **ON** | `EmptyFromEnd` - a `QUEUE` emptied from the front, where the order cannot show, is emptied from the end. |
| `guard-routine-do` | off | `GuardRoutineDo` - a `DO` of a routine with `DATA` that would leave at once asks the routine's first question first: `if C then do R.` |
| `hoist-pure-call` | off | `HoistPureCall` - `upper(V)` or `lower(V)` of a `STRING` a loop does not change is worked out once, before the loop. |
| `word-list-guard` | off | `WordListGuard` - a search of a fixed list of words gets a length test in front of it. |
| `swap-for-copy` | off | `SwapForCopy` - a queue filled row by row from a second one that is then emptied takes its place: the two references change places. |
| `trim-at-split` | **ON** | `TrimAtSplit` - when every line read from a split is trimmed as it is loaded, the split trims them (`st:clip`, `st:left`) and the trims go. |
| `merge-disjoint-locals` | **ON** | `MergeDisjointLocals` - two StringTheory locals never in use at once, one only inside an `IF` that returns and one only after it, become one. |
| `clip-absorb` | **ON** | absorb a redundant `clip()` into the call's own flag - `st.setValue(clip(s))` -> `st.setValue(s,st:clip)`, letting the method do the trimming. **One-way: no style puts it back**, because `st.setValue(s, st:clip)` reads as plainly as the `clip()` did and saves the call. Only a variable declared `STRING`, `CSTRING` or `PSTRING` converts |
| `merge-guards` | **ON** | `MergeGuardChain` - one-line `IF`s that follow each other and set the same thing become one `IF`. Three `if p.containsByte(...) then f = 1.` lines on the same object become `if p.containsA('\/.') then f = 1.`; other chains become one `IF` joined by `OR`, one condition to a line, each keeping its comment |
| `cosmetic-aligncomments` | **ON** | comments beside code are lined up in one column, and so are `CASE` labels and the types of declarations - `--nogroup=` it to keep your columns exactly as written |
| `deadcode` | **ON** | `HoistCommonBranchCode` - lifts a statement out of both halves of an `IF` |
| `analysis` | *optimised* | `TrailingSpaces`, which inserts a `clip()` and removes the code that no longer needs it, and `CheckDeleteInLoop`, which only reports |
| `st-instring` | off | `instring(...)` becomes a StringTheory call on an object the procedure already has - off in every style, as which of the two is faster depends on where the match falls |
| `st-instring-onechar` | *optimised* | a one-character `instring(...)` over a STRING variable becomes `findByte` on an object the procedure already has - in `optimised` and `extreme`, as `findByte` is several times faster there |
| `st-instring-literal` | off | the same, for a string literal to search - off in every style, as `instring()` is the faster of the two there |
| `st-equals` | *optimised* | `st.getValue() = st2.getValue()` becomes `st.equals(st2, st:clip)` - one comparison, no copy of either value. A side read straight from the buffer, `choose(st._DataEnd < 1, '', st.valuePtr[1 : st._DataEnd])`, is compared the same way. Needs StringTheory 3.90 |
| `byte-notes` | *optimised* | a `findByte` or `containsByte` call written with a number gets a comment saying which character the number is: `p = st.findByte(46)` becomes `p = st.findByte(46) ! <dot>`. Only when no comment on the line names the character already, so a second run adds nothing. Only the comment is added; no code changes. A comment line straight above the call that names the character counts too |
| `lint-leak` | **ON** | An object made with `NEW` that is not disposed on every way out. Above the `RETURN` that leaves it behind - or after the last line, when there is no `DISPOSE` at all: `! #Possible leak: dispose(q) - q is NEWed above, and this RETURN leaves without disposing it`. Nothing is said where the object may have been handed on |
| `lint-use-after-dispose` | **ON** | A reference used straight after its own `DISPOSE`, which leaves it NULL. Above the line that uses it: `! #Possible bug: q is used here after dispose(q) - a disposed reference is NULL`. Nothing is said once the code may have gone another way - a `RETURN`, a `DO`, the end of the block the `DISPOSE` is in |
| `st-pool` | off | the StringTheory locals of a procedure you mark are borrowed from a pool instead of being built on every call. Put the comment `! #pool` on the `PROCEDURE` line; each `x StringTheory` the procedure declares becomes `x &StringTheory`, `x &= stPool.Get()` goes after `CODE`, and `stPool.Put(x)` goes in front of every `RETURN` and at the end of the code. Your program must include `VitStPool.inc` and `VitStPool.clw`, which ship with VitTransform. A procedure the change might alter is left as it is, and the report says why. See *A StringTheory pool for a busy procedure* below. `--group=st-pool` turns it on |
| `lint-pool-hint` | off | A procedure that declares StringTheory locals and is called inside a `LOOP` in the same file, which may be worth marking `#pool` (see [A StringTheory pool for a busy procedure](#7-a-stringtheory-pool-for-a-busy-procedure)). Above its `PROCEDURE` line: `! #Hint: MatchHere builds 2 StringTheory objects on every call, and is called in a loop on line 2310 - see --group=st-pool`. Off unless asked for |
| `lint-empty-from-front` | off | A `LOOP` that empties a `QUEUE` from the front where the order of its rows would show - a hint that taking them from the end is faster, if the order does not matter. |
| `lint-add-sort` | off | A `QUEUE` sorted again after every `ADD` inside a `LOOP` - a hint that one `SORT` after the loop does the same work once. |
| `lint-display-in-loop` | **ON** | `display()` with no control named, inside a `LOOP` - a hint that it redraws the whole window on every pass. |
| `lint-concat-in-loop` | **ON** | Text built up in a long `STRING` inside a `LOOP`, `x = clip(x) & ...` - a hint that every pass copies all of it, and that text past the `STRING`'s size is lost. |
| `lint-file-read-whole` | **ON** | A file read from its first record to its last to keep the records of one value, when a `KEY` of the file begins with that field - a hint naming the key. |
| `lint-routine-data-built` | **ON** | A StringTheory or a `QUEUE` declared in a routine's `DATA`, where the routine is done inside a `LOOP` - a hint that it is built again at every `DO`. |
| `lint-open-in-loop` | **ON** | A file opened and closed again on every pass of a `LOOP` - a hint to open it once before the loop. |
| `lint-prop-in-loop-test` | **ON** | A property such as `?List{PROP:Items}` read in the test of `loop while` or `loop until` - a hint to read it once before the loop. |
| `lint-rowleak` | **ON** | A queue freed while its rows still hold something. `FREE(q)` and `DELETE(q)` give back the rows but not what they point at, so rows that hold a `NEW`ed reference or an `ANY` value leak. Above each `FREE` or `DELETE`, showing the line that would put it right: `! #Possible leak: dispose(q.txt) for each row first - q.txt is NEWed above, and nothing here disposes it before this FREE` |
| `lint-errorcode` | **ON** | `ERROR()` or `ERRORCODE()` read too late. Inside `if errorcode()`, once a line such as `close(Log)` has run, `error()` tells of the `CLOSE`, not of the statement that failed. Above the line that reads it: `! #Possible bug: ERROR() read too late - the CLOSE above has set the error state again since it was tested`. To put it right, save the value in a variable first |
| `lint-pairs` | **ON** | Something opened and not closed on a way out: `LOGOUT` with no `COMMIT` or `ROLLBACK`, `SETCURSOR(x)` with no `SETCURSOR()`, `LOCK` with no `UNLOCK`, `OPEN` or `SHARE` with no `CLOSE`. Above the `RETURN` that leaves early: `! #Possible bug: rollback - the LOGOUT above is still open, and this RETURN leaves without COMMIT or ROLLBACK` |
| `lint-uncalled-proc` | **ON** | A procedure declared in a `MAP` that nothing in the file calls, where no other file can call it either. Above its line in the `MAP`: `! #Note: OldTotal is not called anywhere in this file - check whether it is still needed` |
| `lint-shadowed-name` | **ON** | A local variable with the same name as something declared outside the procedure, or as a field of the method's own class. The compiler uses the local every time and says nothing. Above its declaration: `! #Possible bug: count is also declared outside the procedures of this file - this procedure uses its own` |
| `lint-left-in` | off | `STOP`, `MESSAGE` used as a statement, and lines that start with `?`, listed so they can be looked over before a release. Above each: `! #Note: STOP is called here - check that it is meant to stay in`. It is a list, not a judgement: a `MESSAGE` is often meant |
| `lint-routine-returns` | off | A `RETURN` inside a `ROUTINE`. It ends the whole procedure, so the code after the `DO` never runs; `EXIT` leaves only the routine. Above it: `! #Note: this RETURN is inside a ROUTINE - it leaves the whole procedure, not only the routine` |
| `lint-execute-range` | **ON** | An `EXECUTE` with no `ELSE` whose number can be seen to go out of range, so that nothing runs: `execute n % 3`, which is 0 for every multiple of 3, or the counter of a loop that starts at 0. Above the `EXECUTE`: `! #Possible bug: EXECUTE is given a remainder, which is 0 for every exact multiple - nothing runs for 0, and there is no ELSE` |
| `lint-padded-string` | **ON** | A fixed STRING used with its padding. `name STRING(20)` always holds 20 characters, so `name & '.txt'` puts spaces in front of `.txt`, and the test `if len(name)` is always true. Above the line: `! #Possible bug: name is joined with its padding - name is a fixed STRING, so its trailing spaces go in front of the text that follows. CLIP it first` |
| `lint-picture-width` | **ON** | An `ENTRY`, `COMBO` or `SPIN` whose picture is not the size of its field - a string picture, a number picture on a `DECIMAL`, or a date or time picture on a field of characters: `ENTRY(@s20)` on a field that holds 40 cuts a longer value when it is edited. Above the control: `! #Possible bug: ENTRY(@s20) takes 20 characters, and Name holds 40 - ...` |
| `lint-picture-display` | off | A `STRING`, a `READONLY` entry, or a column of a `LIST`, whose picture is shorter than its field, so the value is shown cut off, or as `#####`, or rounded. Often meant. Above the control: `! #Note: STRING(@s20) shows 20 characters of Note, which holds 200` |
| `lint-picture-sign` | off | An `@n` picture with no sign, on a control or in a `LIST` column, on a `DECIMAL` or `PDECIMAL` field, which shows a negative value without its minus. Many amounts are never negative. Above the control: `! #Note: ENTRY(@n9.2) has no sign, and Amount can be negative - a negative value is shown without its minus` |
| `lint-implicit` | **ON** | An implicit variable (a name ending in `#`, `$` or `"`) that a procedure only reads or only sets - usually a mistyped name. Above its first use: `! #Possible bug: Totl# is read but never set here - it is not declared, so it is a new LONG that is always 0: a mistyped name?` |
| `lint-implicit-all` | off | Every implicit variable, at its first use in each procedure: `! #Note: i# is not declared - Clarion makes a new LONG for it here` |
| `lint-untested-write` | **ON** | `ADD`, `PUT`, `DELETE`, `OPEN` and the other file statements with no `ERRORCODE()` test after them. Above it: `! #Possible bug: add(Customer) is not tested - if it fails, the record is not added, and nothing says so` |
| `lint-string-zero` | off | A string compared with the number 0, which a blank or any text with no digits equals. Above it: `! #Possible bug: Code is a STRING compared with the number 0 - ...` |
| `lint-unused-param` | off | A procedure parameter nothing in the procedure uses. Above the procedure: `! #Note: pCopies is never used in PrintInvoice` |
| `lint-smaller-scope` | off | A global that one procedure uses, or a local that one routine uses. Above its declaration: `! #Note: Total is used only in PrintInvoice - it could be a local of PrintInvoice, STATIC to keep its value between calls` |
| `lint-auto-read` | off | An `,AUTO` variable that may be read before it is set, pointed out instead of fixed - on in `--style=lint`. Above the declaration: `! #Possible bug: total is AUTO and may be read before it is set - ...` |
| `lint-thread-global` | **ON** | Global or module data without `,THREAD` stored into by a procedure started with `START()`. Above the line: `! #Possible bug: Counter is global and not THREAD, and PrintInvoice is started on a thread of its own - every thread shares it` |
| `lint-local-file-unopened` | **ON** | A `FILE` declared in a procedure and used there with no `OPEN`. Above the first use: `! #Possible bug: Tmp is declared in this procedure and never opened here - every read and write of it fails` |
| `lint-number-range` | **ON** | A number a `BYTE`, `SHORT`, `USHORT`, `LONG`, `SIGNED` or `ULONG` cannot hold, stored in it, compared with it, or counted to by a `LOOP`. Above it: `! #Possible bug: b is a BYTE, which holds 0 to 255, so b = 300 stores 44` |
| `lint-file-left-open` | off | A file a procedure opens and never closes. Above the `OPEN`: `! #Note: Customer is opened here and not closed in this procedure` |
| `lint-real-to-integer` | **ON** | A fraction stored in a whole-number variable, as in `tax = amount * 0.15` with `tax` a `LONG`. The fraction is cut off, not rounded: 2.99 is stored as 2. Above the line: `! #Possible bug: tax takes a result that can have a fraction - tax is a LONG, so the fraction is cut off, not rounded. ROUND or INT says which is meant`. A plain division such as `n = total / count` is not reported |
| `lint-string-flag` | **ON** | Two tests that do not ask what they seem to. `if done`, where `done` is a STRING that holds `'0'` or `'1'`, is true for both. `if count = ''`, where `count` is a number, is true whenever `count` is 0. Above the line: `! #Possible bug: done is a STRING used as true or false - a STRING is true whenever it is not blank, so it is true when it holds the text 0 as well` |
| `lint-untested-null` | off | A reference used with no `NULL` test, in a procedure that tests the same reference for `NULL` somewhere else. Above the first such line: `! #Note: self.log is used here with no NULL test, and this procedure tests it for NULL elsewhere`. Off, because a procedure often knows more than its lines show |
| `lint-untested-get` | off | A queue field read after a `GET` that was never tested with `ERRORCODE()`. When the `GET` finds no row, the field belongs to another row. Above the line that reads it: `! #Note: q.name is read after a GET with no errorcode() test - when the GET fails, this is not the row asked for`. Off, because much code leaves the test out where the row is known to be there |
| `lint-loop-never-changes` | **ON** | A loop whose test nothing in the loop can change, as in `loop while n < 10` with no line that changes `n` and no `BREAK`. It runs for ever or not at all. Above the line the test is on: `! #Possible bug: nothing in this loop changes n, so its test gives the same answer on every pass` |
| `lint-loop-limit` | **ON** | A `LOOP` that changes the variable it counts up to. In `loop i = 1 to last`, `last` is read again before every pass, so a `last -= 1` inside the loop makes it stop early. Above the line that changes it: `! #Possible bug: last is the limit of the LOOP this line is in - the limit is read again on every pass, so changing it changes where the loop stops` |
| `lint-not-compare` | off | `NOT` or `~` straight in front of a comparison with `=`. `if not a = b` means `if not (a = b)`. The line is right as it stands; the note is for a reader who takes the `NOT` as belonging to `a` alone. Above the line: `! #Note: not a = ... compares first and then reverses the answer, so it is true when the two differ - a <> ... says the same plainly`. Off, because the line it notes is correct |
| `lint-ref-assign` | **ON** | `=` where a reference needs `&=`, and `&=` on a variable that is not a reference. For a reference `q`, `q = NULL` does not clear it and `if q = NULL` does not test it. Above the line: `! #Possible bug: q = NULL does not clear the reference - q &= NULL does` |
| `lint-unchecked-position` | **ON** | A position used with no test that the search found anything. After `p = instring(',', s, 1, 1)`, `s[1 : p - 1]` is wrong when there is no comma and `p` is 0. Above the line that uses it: `! #Possible bug: p is used as a position here with no test that instring found anything - it is 0 when nothing is found` |
| `lint-choose-number` | **ON** | A two-value `CHOOSE` picked by a number. Given a number, `CHOOSE` picks by position, so `choose(instring(',', s, 1, 1), 'has a comma', 'has none')` answers `'has none'` for a comma at position 5. Above the line: `! #Possible bug: CHOOSE picks by number here - 1 gives the first value, any other number the last. Compare it with 0 if yes or no was meant` |
| `lint-routine-data` | **ON** | A `ROUTINE`'s own variable tested before the routine sets it. A routine's `DATA` starts afresh on every `DO`, so in `if done then exit.` followed by `done = 1` the routine never leaves early. Above the test: `! #Possible bug: done is declared in this ROUTINE and starts afresh on every DO - it always holds its first value here` |
| `lint-block-end-marker` | **ON** | An `OMIT` or `COMPILE` block that ends on its own first line. A block ends at the first line that holds its end marker, and in `omit('***')  ! the old way, down to the ***` that is the `OMIT` line itself, so nothing below it is left out. Above it: `! #Possible bug: this OMIT ends on its own line, where its end marker is written again - the lines below are not left out` |
| `lint-dead-case-value` | **ON** | A `CASE` value that can never be chosen. Only the first `OF` that matches runs, so a second `of 1`, or an `of 5` after `of 1 to 10`, never runs. Above the later `OF`: `! #Possible bug: 1 can never be chosen here - an earlier OF of this CASE already takes it` |
| `lint-repeated-test` | **ON** | The same test written twice: `if n = 1 ... elsif n = 1`, where the second branch never runs, or `if a = 1 or b = 2 or a = 1`. Above the line: `! #Possible bug: this test is the same as an earlier one in this IF, so this branch never runs` |
| `lint-same-branches` | **ON** | An `IF` whose two halves hold the same code, so the test makes no difference to what runs. Above the `IF`: `! #Possible bug: both halves of this IF hold the same code - was one meant to differ?` |
| `lint-delete-in-loop` | **ON** | A `DELETE` inside a loop that counts up through the same queue. Deleting row `i` moves the next row into its place, and the loop goes on to `i + 1`, so that row is never looked at. Above the `DELETE`: `! #Possible bug: delete(q) in a loop counting up through q skips the row after each one deleted - count down (to 1 by -1)` |
| `lint-literal` | **ON** | A character code or a repeat count left unfinished inside quotes: `'line<13,10'` with the `>` left out, or `'*{20'`. Above the statement: `! #Possible bug: a single < before a digit inside the quotes is not a character code - close it with >, or write < twice to mean the character`. `'<br />'`, `'a < b'` and `'{name}'` are ordinary text and are left alone |
| `lint-self-compare` | **ON** | A variable compared with itself or assigned to itself: `if n = n` is always true, and `total = total` does nothing. Above the line: `! #Possible bug: n is compared with itself - the answer is always the same` |
| `lint-number-text` | **ON** | A number compared with a text that has letters and no digits, as in `if Status = 'Active'` with `Status` a `BYTE`. The compare is numeric and such a text counts as 0, so the test is true only when `Status` is 0. Above the line: `! #Possible bug: Status is a BYTE compared with the text 'Active' - the compare is numeric, and a text with no digits counts as 0, so this tests Status = 0` |
| `lint-text-too-long` | **ON** | A `STRING`, `CSTRING` or `PSTRING` compared with a text longer than it can hold: a `STRING(2)` is never equal to `'ABC'`. Above the line: `! #Possible bug: Grade holds 2 characters and is compared with 'ABC', which has 3 - the two are never equal, so this is never true` |
| `lint-unknown-control` | off | An `OF` in a `CASE` on `FIELD()`, `ACCEPTED()`, `SELECTED()` or `FOCUS()` that names a control the procedure's window does not have - often a mistyped name. Above the `OF`: `! #Possible bug: ?Savee is not a control of Window, the window this procedure declares - a mistyped name, or a control of another window?`. Off, because a window may handle the buttons of a frame's toolbar on purpose |
| `lint-get-key-unset` | off | A `GET` of a queue by one of its fields straight after a `GET`, `ADD` or `PUT` of the same queue, with no line between to put the value to look for into the field. Above the `GET`: `! #Possible bug: CustQ.Id is not set between the GET above and this GET - ...`. Off, because finding the first row with the same value is sometimes meant |
| `lint-close-parameter` | off | A procedure that closes a `FILE`, or empties or disposes a `QUEUE`, that it was given as a parameter, so the caller's file or rows are gone too. Above the line: `! #Note: pFile is the caller's file - this CLOSE closes it for the caller too, and this procedure does not open it`. Off, because closing what it is given is sometimes a procedure's job |
| `lint-instring-order` | **ON** | An `INSTRING` whose first argument is longer than the second can hold, so it never finds anything - most often the two have changed places: `instring(Name, 'abc', 1, 1)` with `Name` a `STRING(20)`. Above the line: `! #Possible bug: instring looks for its first argument inside its second - Name holds 20 characters and 'abc' only 3, so this is always 0. Were the two meant the other way round?` |
| `lint-instring-step` | **ON** | An `INSTRING` with its step left out, looking for two characters or more. With no step it moves along by the length of what it looks for, so `instring('ab', Line)` looks only at positions 1, 3, 5 and so on. Above the line: `! #Possible bug: instring with no step moves along by the length of 'ab', 2 characters at a time: it finds 'ab' only where it starts at position 1, 3, 5 and so on, and answers the number of the step that found it, not the position - instring('ab', Line, 1, 1) looks at every position and answers the position` |
| `lint-omitted-param` | **ON** | A parameter written between `<` and `>`, a number passed by address such as `<*LONG pCount>`, or an object - used with no `OMITTED()` test anywhere in the procedure. When the caller leaves it out there is nothing behind it. Above its first use: `! #Possible bug: pCount can be left out by the caller, and nothing in Report tests omitted(pCount) - a number passed by address, or an object, that is left out has nothing behind it, and using it stops the program` |
| `lint-ref-compare` | **ON** | `=` where a reference needs `&=`, in the places `lint-ref-assign` does not read: a reference that is a field, `if self.Lines = NULL`, and a test `if a = b` between two references to objects. Above the line: `! #Possible bug: self.Lines = NULL does not test the reference - self.Lines &= NULL does` |
| `lint-bare-constant` | **ON** | A constant standing alone in a test, as in `if Code = 'A' or 'B'`. A comparison is worked out before `OR`, so the `'B'` is tested by itself, and a text that is not blank is always true. Above the line: `! #Possible bug: 'B' stands alone after OR - a text that is not blank is always true, so this whole test is always true. Write the comparison again: Code = 'B'` |
| `lint-endless-loop` | **ON** | A plain `LOOP` - no `WHILE`, `UNTIL`, `TIMES` or count - that nothing inside it can leave: no `BREAK`, `RETURN`, `EXIT` or `GOTO`, and nothing that may end the program. Most often the `if errorcode() then break.` after a `NEXT` is missing. Above the `LOOP`: `! #Possible bug: nothing leaves this LOOP - it has no BREAK, RETURN or GOTO, so once it starts it never ends` |
| `lint-zero-divisor` | **ON** | A division by a value the code shows to be 0: the counter of `loop i = 0 to ...` on the first pass, or a name inside `if n = 0`. Above the line: `! #Possible bug: i is 0 on the first pass of this loop, and this line divides by it - Clarion gives 0 for it with no error, a REAL gives infinity, and % of whole numbers stops the program` |
| `lint-whole-product` | off | A product of whole-number variables stored in a `REAL` or a `DECIMAL`: `Total = Qty * Price` is worked out as a `LONG` first, so a product past 2,147,483,647 comes out wrong. Above the line: `! #Hint: Qty * Price is worked out as a LONG before it is stored in Total, so a product past 2,147,483,647 comes out wrong although Total could hold it - Total = Qty, then Total = Total * Price, works it out in Total's own type`. Off, because most such products are small |
| `lint-format-width` | off | `FORMAT()` of a `DECIMAL` with a number picture too narrow for it, so a larger value comes out as a row of # signs, or rounded. Above the line: `! #Note: format(Amount, @n6.2) shows 3 digits before the point, and Amount holds 7 - a larger value comes out as a row of # signs`. Off, because a short picture is often meant |
| `lint-unbound-ref` | **ON** | A reference a procedure declares and uses, with no `&=` anywhere in the procedure, so it is still NULL. Above its first use: `! #Possible bug: Lines is a reference, and nothing in LoadLines points it at anything - it is NULL here. Point it at something first, with Lines &= ...` |
| `lint-no-return-value` | **ON** | A procedure that returns a value, whose code can come to its end without a `RETURN` of one. Above the last line: `! #Possible bug: Total returns a value, and its code can reach the end after this line without a RETURN - the compiler does not say so, and the caller gets whatever was left over, which differs between builds` |
| `lint-index-range` | **ON** | A subscript that can be seen to run past the end of its array or string, or before its start: `Totals[13]` with `Totals` declared `DIM(12)`, or `loop i = 1 to 13` over it. Above the line: `! #Possible bug: Totals[13] is past the end of Totals - it is declared DIM(12)` |
| `lint-next-no-set` | **ON** | A file the procedure opens and then reads with `NEXT` or `PREVIOUS`, when nothing in the procedure says where to read from: no `SET` or `RESET` of the file or of one of its keys. Above the first read: `! #Possible bug: next(Orders) has no SET before it - this procedure opens Orders and nothing in it says where to read from, so NEXT finds no record and posts error 33 - unless Orders was open already: then the OPEN fails with error 52 and NEXT reads on from where it was. Write SET(Orders) or a SET of one of its keys first` |
| `lint-clock-midnight` | **ON** | A time worked out as one reading of `CLOCK()` less another, in a procedure that makes no allowance for midnight, when `CLOCK()` starts again. Above the line: `! #Possible bug: clock() - start is below 0 when midnight comes between the two readings - CLOCK() counts hundredths of a second from midnight and starts again each day. Add 8640000 when the difference is below 0` |
| `lint-real-equal` | **ON** | An `SREAL` or a `BFLOAT4` tested with `=` or `<>` against a number with a fraction that binary holds only nearly, such as 0.1. Above the line: `! #Possible bug: Rate = 0.1 tests an SREAL for an exact fraction - it keeps about seven digits, and 0.1 is compared as a REAL, so the two differ even where 0.1 was stored in it. Compare round(Rate, 0.1) = 0.1 instead` |
| `lint-loop-counter` | **ON** | A counted `LOOP` inside another `LOOP` that counts with the same name: when the inner loop ends, the counter is past its limit, and the outer loop goes on from there. Above the inner `LOOP`: `! #Possible bug: i already counts the LOOP around this one - when this LOOP ends, i is past its own limit, and the outer loop goes on from there` |
| `lint-pairs-more` | **ON** | Three more pairs, read as `lint-pairs` reads its four: `PUSHBIND` with no `POPBIND`, `SETTARGET(x)` with no `SETTARGET()`, `HOLD` with no `RELEASE`, on a way out. Above the `RETURN` that leaves early: `! #Possible bug: popbind - the PUSHBIND above is still in force, and this RETURN leaves without POPBIND` |
| `general-compound-assign` | *optimised* | `tot = tot + 1` -> `tot += 1`, for all six operating assignments |
| `and-or-brackets` | off | where one condition mixes AND with OR or XOR, each AND run is bracketed - `a = 1 or (b = 2 and c = 3)` - the order Clarion already uses, shown for a reader |
| `casevalue` | *optimised* | the `val()` spelling of a `CASE` - faster, and harder to read; anywhere else, `val('A')` becomes `65` with the character kept as a comment |
| `cosmetic-rejoin` | off | join a wrapped statement back onto one line when it now fits |
| `cosmetic-splitstatements` | off | `a = 1 ; b = 2` is split onto two lines, one statement to a line |
| `cosmetic-expandoneliners` | off | a one-line `if c then s.` is written out as a three-line `IF` block |
| `dead-value-write` | *optimised* | `DeadValueWrite` - a value written to a StringTheory that nothing reads before the next write is dropped: `st.setValue('')` or `st.free()` straight before another `st.setValue(...)`, `free()` or `join(...)`. In `optimised` and `extreme`; off on its own because a clearing write before a build is sometimes there for the reader |
| `dead-lines-write` | *optimised* | `DeadLinesWrite` - a split whose lines nothing reads before the next split or `freeLines` is dropped: `st.split(a)` straight before another `st.split(b)` or `st.freeLines()`, with nothing reading the lines between. In `optimised` and `extreme`, off in `plain` |
| `loop-blank-records` | *optimised* | four small steps that tidy a loop over the lines of a split, in `optimised` and `extreme`: the backwards walk that skips blank lines at the end of the split becomes one `clip('<32,10>')` before it, so the blank lines are never made; a `clip` that every read of the lines applies moves onto the split, and the reads give theirs up; and a scratch object that only ever holds one line is dropped, the object being read holding the line itself; and a comparison of two such lines tests their lengths before their bytes. Each step refuses, and says why, unless it can see the change is safe - see [Appendix C.2](#c2-idiom-cleanups) |
| `repair-notes` | off | a note VitTransform wrote onto the end of your comment with no `!` of its own gets one. The `replace all <x> with <y>` and `remove all <x>` notes can sit after a comment with one space and no `!`, reading as more words of the comment; this puts `  ! ` in front of each, so it stands as a comment of its own. Comment text only, and the one group that edits a comment at all - text the tool itself wrote |
| `deadchoose` | off | `DeadGuard` and `DeadLeft` - they tidy what `st-getvalue-slice-all` writes, and are of use only with it. `--style=extreme` turns both on |

**Cosmetic choices** - pick at most one from each. Nothing is selected unless you ask, with one
exception: `contop` has a default member, and that member leaves every operator where it is.

| Choice | Members |
|---|---|
| `keywordcase` | `cosmetic-keywordcase-lower`, `cosmetic-keywordcase-upper`, `cosmetic-keywordcase-title` - first letter upper, the rest lower; you can also write it `-capitalise` or `-capitalize`, and the report shows `-title` |
| `reindent` | `cosmetic-reindent-2`, `cosmetic-reindent-3`, `cosmetic-reindent-4` |
| `blockend` | `cosmetic-blockend-end`, `cosmetic-blockend-dot` |
| `contop` | `contop-keep` (the default - nothing moves), `contop-end`, `contop-front`, `contop-front-flush` |

`cosmetic.txt` has the first three of these choices - `keywordcase`, `reindent` and `blockend` - with
the same group names, so a choice you make in one file names the same group in the other.
`contop`, and `cosmetic-rejoin`, are in `vitrules.txt` only.

`contop` decides where the operator sits when a long condition is carried on to the next line
with a bar. `contop-end` puts it at the end of the first line, `contop-front` at the start of the
second, and both mean the same thing to the compiler:

```
--group=contop-end       if ~p1 or |        --group=contop-front    if ~p1 |
                            ln[1 : 4]                                  or ln[1 : 4]

--group=contop-front-flush              if ~p1 |
                                        or ln[1 : 4]
```

`contop-front-flush` is `contop-front` with the operator lined up under the word that opens
the statement instead of sitting in from it. It sets that column on every wrapped operator,
including ones already at the start of a line, so the result does not depend on how the file
was written. Note that it REPLACES the indent your continuation lines had: if you later switch
to `contop-end`, the operator moves back but the old indent is not restored.

The tool breaks its own over-wide lines the same way, so a file comes out the same way
throughout. An operator is left where it is when moving it would change what the code says or
which line a comment belongs to - a comment between the operator and the bar, a bar inside a
string, and a bar in column one, which marks a commented-out row rather than a continuation.

**Shipped styles:**

Six ship. The first five are `vitrules.txt`'s and `optimised` is what a run of it with no
`--style=` gets; `tidy` belongs to `cosmetic.txt` and is what a run of *that* with none gets.

| Style | In | Selects |
|---|---|---|
| `plain` | `vitrules.txt` | The quiet style. `blank-asis`, `zero-asis`, `choose-collapse`, `lenclip-collapse`, `fastcompare-off`, `st-findchar-keep`, `st-getvalue-asis` - the cleanups that remove redundancy from what you wrote, and none of the optional changes of spelling. The changes that are always on still happen, and so do the possible-bug comments |
| `optimised` | `vitrules.txt` | **The default.** `blank-asis`, `zero-asis`, `fastcompare-off`, `choose-collapse`, `lenclip-collapse`, `st-findbyte`, `st-getvalue-asis`, `analysis`, `casevalue`, `st-instring-onechar`, `general-compound-assign`, `loop-blank-records`, `dead-value-write`, `dead-lines-write`, `st-equals`, `byte-notes` - the cleanups, plus the faster spellings that read as easily as what they replace |
| `readable` | `vitrules.txt` | `blank-explicit`, `zero-explicit`, `fastcompare-off`, `choose-explicit`, `lenclip-collapse`, `st-findchar`, `st-getvalue-asis` |
| `extreme` | `vitrules.txt` | **Nearly everything that changes what the code does**, and nothing that changes its layout. `optimised`'s list, plus `st-getvalue-slice-all` and `deadchoose`, and the short spellings of two tests: `if s = ''` becomes `if ~s`, and `if n <> 0` becomes `if n`. Much the biggest diff the tool produces: `--dry-run` and read it first. Spelled out below the table. |
| `lint` | `vitrules.txt` | **Checks only.** Every possible-bug check is on, the ones that are off in the other styles included, and everything that changes code is off. Your code comes out as you wrote it, with a comment line above each place a check has something to say. The layout is left alone too: no comment is moved, no long line is split, and spaces at the ends of lines stay. |
| `tidy` | `cosmetic.txt` | `cosmetic-aligncomments`, `cosmetic-keywordcase-upper`, `cosmetic-reindent-2`, `cosmetic-splitstatements` - this is why a plain `cosmetic.txt` run upper-cases keywords and re-indents |

**`extreme`, spelled out.** It is `optimised`'s list with these changes: `st-getvalue-slice-all`,
which reads a StringTheory's buffer directly wherever `getValue()` is read; `deadchoose`
(`DeadGuard` and `DeadLeft`), which clears up after that slice; and the short spellings of two tests:
`blank-collapse` writes `if s = ''` as `if ~s`, and `zero-collapse` writes `if n <> 0` as `if n`. `analysis` and
`general-compound-assign` are part of `optimised`, so both styles run them, and `plain` and `readable` do not.

**The `deadcode` group moves code.** Unused routines, unreachable statements and dead stores are
commented out by every run, `plain` included: each leaves the text where it is with a note saying why,
and the report lists them all. One part of the group is different, and it runs in every style: when
both halves of an `IF` start or end with the same statement, that statement is moved outside the `IF`
and the second copy is removed (called the hoist below). It is not commented out, it is gone. No style
sets your keyword case or your indent width.

Expect a diff that is harder to review than `optimised`'s, because the hoist moves and removes
rather than respelling, so `--dry-run` and a diff really are not optional here.

A note on the byte conversion, because it is easy to get wrong by hand: a **boolean**
test keeps a boolean method. `if s.findChar('<10>')` becomes `if s.containsByte(10)`,
never `findByte` - only a genuine **position** use becomes `findByte`. The two are
not interchangeable: `containsByte` returns true/false, `findByte` returns a
position.

Neither style picks a keyword case or an indent width, or reindents - that layout stays your
business unless you ask for it. Comment alignment, on in every style, is the one layout tidy-up
they run.

#### What `optimised` turns on

`optimised` is the cleanups and the faster spellings listed under
[What `vitrules.txt` gives you](#what-vitrulestxt-gives-you). Among the faster spellings are
`st-findbyte`, which turns `st.findChar('=')` into `st.findByte(61) ! '='`; `analysis`, the check
that reads furthest into your code and removes work rather than respelling it - for example a
`clipLength()` that no longer needs to ask becomes `_DataEnd`; and `loop-blank-records`, four
small steps that tidy a loop over the lines of a split. What it holds back is the one rewrite
that makes a line much longer: `st-getvalue-slice-all`, which reads a StringTheory's buffer
directly wherever `getValue()` is read - a return, an assignment, an argument, either side of a
comparison - and that is `--style=extreme`'s. A chain of `IF`s that test the same thing becomes
one `CASE`, and a test the tool can prove will never fail is removed, on every ordinary run.
`--style=plain` is the cleanups alone, and `--style=readable` is the one that goes the other way.

## `THOROUGH` - when the rules themselves need include expansion

A rule file can ask for the included files to be read by carrying this line on its own:

```
THOROUGH
```

It does what `--thorough` does, **on behalf of the rule file**. Neither shipped file has it - a
run of either already reads the included files whenever a Clarion install can be found (see the
last row of the table below). Add it to a rule file of your own whose rules only work when they
can see the declarations in `.inc` files: a rule that only fires on a StringTheory cannot tell
what is one when the class is declared in an `.inc` file. The command line can still say no,
with `--nothorough`.

**It asks; the command line decides.** In order:

| | |
|---|---|
| `--nothorough` | the explicit **no**, and it beats everything - including an explicit `--root=` |
| `--thorough` / `--root=<dir>` | the command line decides |
| `THOROUGH` in the rule file | travels with the rules that need it |
| *(nothing)* | the included files are read if a Clarion install can be found, and a header that cannot be found is a note in the report, not an error. With no Clarion installed, the file is read on its own |

The report says which of those applied. For example, with the `THOROUGH` line at line 17 of
the rule file:

```
[THOROUGH: requested by the rule file, line 17 - --nothorough turns it off]
[--nothorough: include expansion OFF for this run - the rule file asked for it at line 17]
```

**It fails loudly.** If it asks and no Clarion installation can be found, the run stops, and
the message names the `THOROUGH` line. As with `--thorough`, a header that cannot be found is
an error, and the run exits 1.

`THOROUGH` is refused in a `--userrules=` file, like `DEFAULTSTYLE`, `STYLE` and `LASTUSED`:
a user file is *appended* to the shipped one, and it must not reach out and change how the
whole run reads your source tree.

---

## The shipped rule files

Two files ship, and they are **not** two separate sets of rules - the second is a narrower view of
the same ones.

| | |
|---|---|
| **`vitrules.txt`** | The main rule file. Everything: the StringTheory and general rewrites, the analyses, **and all the layout builtins**. |
| **`cosmetic.txt`** | Layout only. **No rewrite rules at all** - it cannot change what your code does. |

**Most layout builtins are in both files.** The difference is what is switched on and what choices you
are offered:

| | in `vitrules.txt` | in `cosmetic.txt` |
|---|---|---|
| `AlignComments` | on | on |
| `KeywordCase` | off, lower/upper/capitalise (`title` is the same), plus an exception list for some keywords | **on (upper)**, lower/upper/capitalise, plus the exception list |
| `Reindent` | off, widths 2/3/4 | **on (2)**, widths 2/3/4 |
| `SplitStatements` | off | **on** |
| `ExpandOneLiners` | off | off |
| `BlockEndStyle` | off, `end`/`dot` | off, `end`/`dot` |
| `ContOp` | `keep` (moves nothing); `end`/`front`/`front-flush` | not in this file |
| `RejoinWrapped` | off | not in this file |

So `cosmetic.txt` is for when you want your layout tidied and nothing else touched - it is safe to
run on code you are not ready to have rewritten. Use `vitrules.txt` for everything else; if you want
its layout builtins on as well, switch them on with `--group=`.

> **Five layout tidy-ups run whichever of the two you use**: trailing whitespace removal, over-long
> line splitting, comment/continuation alignment, `CASE` label alignment and declaration-type
> alignment. Trailing-space removal always runs, and line splitting unless `--width=0`; the other three come with the
> `BUILTIN AlignComments` line, which both shipped files carry. See [Appendix C.3](#c3-layout).

### What `vitrules.txt` gives you

A run with no switches gets the default style, `optimised`. It does three kinds of thing.

The **cleanups** take the shorter form wherever that only removes something redundant you wrote:

- a one-character test spelled as the character: `val(s[i]) = 10` -> `s[i] = '<10>'`
- `setValue(sub(...))` -> `Crop`, and `setValue(valuePtr[x : _DataEnd])` -> `removeFromPosition(1, x-1)`
- a first `+=` on a local that starts at zero -> `=`, with the local made `,auto`
- a value wrapped on both sides - a `prepend` and an `append`, or `setValue(a & st.getValue() & b)` -> one
  `Enclose`
- `st.setValue('')` with an append of a literal or a STRING variable straight after -> one `setValue` of that
  text: `st.setValue('')` then `st.append('abc')` becomes `st.setValue('abc')`. So does an append of a line of
  another object, `st.append(other.getLine(i))` with `i` a number or a plain name, where `other` and `st` are two
  objects of their own, not a reference or a parameter: that line reads `other` alone. A `setValue('')` on its own is
  left as written: `free()` would empty the value too, but it would keep the base64 and encoding markings that
  `setValue()` clears
- the respellings of `setValue()` as a call that works in place - `Crop`, `removeFromPosition`, `adjustLength`,
  `setBefore`, `setAfter`, `setBetween`, `append`, `prepend`, `Enclose`, `upper()`, `lower()` - only on a StringTheory
  that is the procedure's own plain local, and that nothing in the procedure marks, streams or hands on.
  `setValue()` clears the base64 and encoding markings and these calls do not, and on an object streamed to a
  file they change what reaches it. So on a parameter, a `STATIC`, a reference, or an object given
  `base64Encode()`, `toUnicode()`, `Stream()` or another object's value, or handed to a procedure, the line
  is left as written. `st.setValue(x & st.getValue())` and `st.setValue(st.getValue() & x)` are left as written,
  too, when `x` is on its own the text an object holds - `st.valuePtr[4 : 6]`, `st.value` or
  `st.getValuePtr()`: `prepend()` and `append()` take that text by address and read it after they have moved
  it, so they would give other text. The same holds for the older spelling `st.appendA(x)`, which is otherwise
  written `st.append(x)`
- a redundant `clip()` absorbed into the call's own flag, or dropped from a comparison
- `st.setValue(x, st:noClip)` -> `st.setValue(x)`, as `st:noClip` is what `setValue()` does anyway, and the older
  spelling `st.assign(x)` -> `st.setValue(x)`. Both are left as written when `x` may be a `USTRING` - declared
  so, or declared where the tool cannot see it. This is for the Clarion versions whose `USTRING` makes a
  one-argument `setValue()` take the variable by address, as UTF-16 text, and mark the object so, where with two
  arguments, and in `assign()`, it takes the plain text
- `if clip(s)` -> `if s`, on a variable the tool can see is declared STRING, CSTRING or PSTRING. A bare
  string in a condition is already the non-blank test; the check on the type matters because on a number
  the two spellings mean different things. On a number, `if clip(n)` is always true - a number never
  turns into blank text - so it is marked as a possible bug instead: the `IF`, its `ELSE` side and its `END`
  are commented out with `! #Possible bug - always true:`, and the code it always ran is kept. `if clip(n) <> ''` is
  always true too, and `if clip(n) = ''` never true: then the test and the code it guards are commented out
  with `! #Possible bug - never true:`, and the `ELSE` code is kept
- `if st.isAll('0123456789')` -> `if st._DataEnd and st.isAllDigits()`, only where the call is a condition: on
  an empty value `isAllDigits()` alone answers true, where `isAll()` answers false. Assigned, returned or
  compared, it is left as written
- the two or three statements that change a value's line endings -> one `lineEndings()` call
- an object set to its own value upper- or lower-cased -> `st.upper()` or `st.lower()`, done in place; with
  `st:clip` the clip comes first: `st.clip()` on a line of its own, then `st.upper()` on the next. The value
  keeps its encoding marking, where `setValue()` would have marked it plain ANSI text
- `instring`/`findChars` -> `findChar`/`containsChar`, with the text to search carried over when the call
  names one; and an `instring` over a StringTheory's own buffer, `st.valuePtr[1 : st._DataEnd]`, -> `st.findChars()`,
  the slice's end the search's end - from another first byte only where it is tested for found or not
- `cat` -> `Append`; adjacent literals combined; doubled brackets removed
- **UnusedVars** and **AutoCheck**

The **faster spellings** replace a call, or a loop, with the one that does the same work and reads as easily:

- a single-character search by byte value (`st-findbyte`)
- a single-character `CASE` on `val()` (`casevalue`)
- a one-character `instring` over a STRING variable, done as `findByte` by a StringTheory the procedure already has (`st-instring-onechar`)
- `tot = tot + 1` -> `tot += 1` (`general-compound-assign`)
- a loop over the lines of a split tidied (`loop-blank-records`)
- a value nothing reads before the next write dropped (`dead-value-write`), and a split whose lines nothing
  reads before the next split dropped (`dead-lines-write`)
- two StringTheorys compared with `equals()` rather than through two copies of their text (`st-equals`)
- a character written as a number named in a comment: `st.findByte(46) ! <dot>` (`byte-notes`)
- the `analysis` group, which removes work the code does twice

The **possible-bug comments** change no code. A comment line is added above a line that looks like a
mistake: an object that is never disposed, a variable compared with itself, a loop whose test nothing can
change, and 27 more. They are added in every style. See
[Possible bugs are pointed out](#6-possible-bugs-are-pointed-out).

It also runs **`MergeGuardChain`** (the `merge-guards` group, on by default): consecutive single-line
`IF`s that set the same thing become one guard.
The StringTheory rules only touch objects the tool can see are
StringTheory; when Clarion is installed, the included files are read too, so it also sees the declarations there.

| Turn it on with | What you get |
|---|---|
| *(nothing)* | The default style, `optimised`: the cleanups, the faster spellings and the possible-bug comments listed above. |
| `--style=plain` | The quiet style: the cleanups in the row above, the possible-bug comments, and none of the optional changes of spelling - no `findByte`, no `val()` `CASE`, no `+=`, no `analysis`, no loop tidy, no dropped write. The changes that are always on still happen - `st.sub(5, st._DataEnd)` still becomes `st.slice(5)`. |
| `--style=readable` | The conservative alternative - the longer, more explicit form rather than the compact one. |
| `--style=extreme` | Nearly every group that changes what the code does, layout excepted (a few are only ever on when you name them with `--group=`): `optimised`, plus `st-getvalue-slice-all` (a StringTheory's text read straight from its buffer wherever `getValue()` is read) and `deadchoose`, and the short spellings of a blank or zero test - `if s = ''` becomes `if ~s`, and `if n <> 0` becomes `if n`. Like every style, it also comments dead code out and moves a statement repeated in both halves of an `IF` out of it. Much the biggest diff the tool produces; `--dry-run` and read it. |
| `--style=lint` | Only the possible-bug checks. Nothing in your code is rewritten: each finding is a comment line above the code it is about - `! #Possible bug: ...`, `! #Possible leak: ...` or `! #Note: ...` - and a row in the report. The layout is left alone too: no comment is moved, no long line is split, and spaces at the ends of lines stay. Add `--dry-run` to get the report alone, with no file written. |
| `--group=casevalue` | The `val()` spelling of a `CASE`: `case ch` \/ `of 'a'` becomes `case val(ch)` \/ `of 97 ! 'a'`. Faster - an integer compare rather than a string one - and harder to read, so it is in `optimised` and `extreme` and not in `plain`. It also writes `val(chr(x))` as `x` - only where `x` is a number from 0 to 255 or a `BYTE`: `chr()` keeps one byte, so `val(chr(300))` is 44. Anywhere else in the file, `val()` of one quoted character becomes that character's number, with the character kept as a comment: `n = val('A')` becomes `n = 65 ! 65='A'`. A bare digit becomes its character code, with no comment: `val(5)` becomes `53`. |
| `--group=st-instring` | `instring(needle, hay, 1)` becomes `st.findChars(needle,,, hay)` and `instring(needle, hay, 1, start)` becomes `st.findChars(needle, start,, hay)`, using a StringTheory object that is already in scope. The object's own contents are untouched: it only lends its method. If there is no such object, nothing changes - the tool never declares one for this. The haystack must be a STRING variable and the step must be 1; a start of 1 is left out, as it is the default. A string literal to search is left alone - see `--group=st-instring-literal`. Off in every style: `findChars` costs a little more per call than `instring()`, and makes up for it only on a search of two or more characters that runs past about a hundred bytes before it stops, so a one-character search, or one that finds its match early, is faster as `instring()`. Turn it on where your searches are long. A one-character search is `--group=st-instring-onechar`'s, which is on in `optimised` and `extreme`. |
| `--group=st-instring-onechar` | A one-character search of a STRING variable - `instring('.', nm, 1, 1)`, or a needle that is a `STRING(1)` or one character `s[i]` - becomes `st.findByte(46,,, nm)`, or `st.findByte(val(c),,, nm)`, on a StringTheory object already in scope; a start is carried over. In `optimised` and `extreme`, not `plain`. `findByte` is several times faster than `instring()` when the match comes early or the text is short, and no slower on a long search. A longer needle, a literal to search and an expression to search are left as they are. |
| `--group=st-instring-literal` | The same for a string literal to search: `if instring(c, '<<>~=', 1, 1)` becomes `if st.findChars(c,,, '<<>~=')`. The answer is the same, but on a text as short as a literal `instring()` is the faster of the two, so it is off in every style - turn it on only if you prefer the StringTheory spelling. Needs StringTheory 3.84 or later. |
| `--group=st-equals` | Two StringTheorys compared through `getValue()` are compared with `equals()`: `if st.getValue() = st2.getValue()` becomes `if st.equals(st2, st:clip)`, and `<>` becomes `~st.equals(st2, st:clip)`. The answer is the same - `st:clip` makes `equals()` ignore trailing spaces, as `=` does - and neither value is copied. It changes a comparison only where it stands on its own, so `'x' & st.getValue() = st2.getValue()` is left alone - the rule says so with `EXPRSTART` and `EXPREND`. A side read straight from the buffer, `choose(st._DataEnd < 1, '', st.valuePtr[1 : st._DataEnd])`, is taken the same way, with the same limits (`DirectReadEquals`). `equals()` answers 1 or 0, so a `choose()` round it with nothing else inside goes: `x = choose(st.getValue() = st2.getValue())` becomes `x = st.equals(st2, st:clip)`. In `optimised` and `extreme`, not `plain`. Needs StringTheory 3.90 - before it, `equals()` ignored `st:clip` and the answer could change - so `--stversion=` with an older version leaves it out. |
| `--group=byte-notes` | `ByteNotes` - a `findByte` or `containsByte` call written with a number gets a comment naming the character: `st.findByte(46) ! <dot>`. On in `optimised` and `extreme`. |
| `--nogroup=lint-leak` | turns off `PossibleLeak`, the comment above a `RETURN` that leaves an object the procedure `NEW`ed without disposing it. On by default in every style. |
| `--nogroup=lint-use-after-dispose` | turns off `UseAfterDispose`, the comment above a line that uses a reference straight after its `DISPOSE`. On by default in every style. |
| `--nogroup=lint-rowleak` | turns off `PossibleRowLeak`, the comment above a `FREE` or a `DELETE` of a queue whose rows still hold objects the procedure `NEW`ed, or `ANY` values it stored. On by default in every style. |
| `--nogroup=lint-errorcode` | turns off `ErrorReadLate`, the comment above a line that reads `ERROR()` or `ERRORCODE()` after another statement has set the error state again. On by default in every style. |
| `--nogroup=lint-pairs` | turns off `PossibleOpenPair`, the comment above a `RETURN` that leaves a `LOGOUT`, a `SETCURSOR`, a `LOCK` or an `OPEN` without its closing line. On by default in every style. |
| `--nogroup=lint-uncalled-proc` | turns off `UncalledProc`, the comment above a procedure in a `MAP` that nothing in the file calls. On by default in every style. |
| `--nogroup=lint-shadowed-name` | turns off `ShadowedName`, the comment above a local variable that has the name of a variable of the file, or of a field of `SELF`. On by default in every style. |
| `--nogroup=lint-execute-range` | turns off `ExecuteRange`, the comment above an `EXECUTE` with no `ELSE` whose number can be seen to go out of range. On by default in every style. |
| `--nogroup=lint-padded-string` | turns off `PaddedString`, the comment above a line that joins a fixed STRING to a file extension or the rest of a path without `CLIP`, or uses `LEN` of one as a test. On by default in every style. |
| `--nogroup=lint-picture-width` | turns off `PictureWidth`, the comment above an `ENTRY`, `COMBO` or `SPIN` whose picture is not the size of its field. On by default in every style. |
| `--group=lint-picture-display` | turns on `PictureDisplay`, the note above a `STRING`, a `READONLY` entry or a `LIST` whose picture is shorter than its field. Off in every style but `lint`. |
| `--group=lint-picture-sign` | turns on `PictureSign`, the note above a control or a `LIST` whose number picture has no sign, on a field that can be negative. Off in every style but `lint`. |
| `--nogroup=lint-implicit` | turns off `ImplicitVars`, the comment above the first use of an implicit variable a procedure only reads or only sets. On by default in every style. |
| `--group=lint-implicit-all` | turns on `ImplicitVarsAll`, the note above the first use of every implicit variable. Off in every style but `lint`. |
| `--nogroup=lint-untested-write` | turns off `UntestedWrite`, the comment above a file statement with no `ERRORCODE()` test after it. On by default in every style. |
| `--group=lint-string-zero` | turns on `StringZero`, the comment above a string compared with the number 0. Off in every style but `lint`. |
| `--group=lint-unused-param` | turns on `UnusedParam`, the note above a procedure with a parameter it never uses. Off in every style but `lint`. |
| `--group=lint-smaller-scope` | turns on `SmallerScope`, the note above a variable that one procedure, or one routine, uses alone. Off in every style but `lint`. |
| `--group=lint-auto-read` | turns on the lint form of `AutoCheck`, the comment above an `,AUTO` variable that may be read before it is set. Off in every style but `lint`. |
| `--nogroup=lint-thread-global` | turns off `ThreadGlobal`, the comment above a store into shared data in a procedure started with `START()`. On by default in every style. |
| `--nogroup=lint-local-file-unopened` | turns off `LocalFileUnopened`, the comment above the first use of a procedure's own file that it never opens. On by default in every style. |
| `--nogroup=lint-number-range` | turns off `NumberRange`, the comment above a number its variable cannot hold. On by default in every style. |
| `--group=lint-file-left-open` | turns on `FileLeftOpen`, the note above an `OPEN` with no `CLOSE` in the same procedure. Off in every style but `lint`. |
| `--nogroup=lint-real-to-integer` | turns off `RealToInteger`, the comment above a line that gives a whole-number variable a multiplication or a division by a number with a fraction. On by default in every style. |
| `--nogroup=lint-string-flag` | turns off `StringAsFlag`, the comment above a test of a STRING that holds `'0'` or `'1'`, or of a number against `''`. On by default in every style. |
| `--nogroup=lint-loop-never-changes` | turns off `LoopNeverChanges`, the comment above a loop whose test nothing in the loop can change. On by default in every style. |
| `--nogroup=lint-loop-limit` | turns off `LoopLimitChanged`, the comment above a line inside a `LOOP` that changes the variable the loop counts up to. On by default in every style. |
| `--group=lint-not-compare` | turns on `NotCompare`, the note above a line that writes `NOT` or `~` straight in front of a comparison with `=`. Off by default in every style. |
| `--nogroup=lint-ref-assign` | turns off `RefAssign`, the comment above a line that uses `=` where a reference needs `&=`, or `&=` on a variable that is not a reference. On by default in every style. |
| `--nogroup=lint-unchecked-position` | turns off `UncheckedPosition`, the comment above a line that uses the answer of a search as a position when nothing has tested that the search found anything. On by default in every style. |
| `--nogroup=lint-choose-number` | turns off `ChooseByNumber`, the comment above a two-value `CHOOSE` whose first argument is a position, an error code or a count. On by default in every style. |
| `--nogroup=lint-routine-data` | turns off `RoutineDataLasts`, the comment above a test of a `ROUTINE`'s own variable that the routine has not set yet. On by default in every style. |
| `--nogroup=lint-block-end-marker` | turns off `BlockEndMarker`, the comment above an `OMIT` or `COMPILE` whose end marker is written again on its own line. On by default in every style. |
| `--nogroup=lint-dead-case-value` | turns off `DeadCaseValue`, the comment above an `OF` whose value an earlier `OF` of the same `CASE` already takes. On by default in every style. |
| `--nogroup=lint-repeated-test` | turns off `RepeatedTest`, the comment above an `ELSIF` that repeats an earlier test of its `IF`, or above a condition that holds the same test twice. On by default in every style. |
| `--nogroup=lint-same-branches` | turns off `SameBranches`, the comment above an `IF` whose two halves hold the same code. On by default in every style. |
| `--nogroup=lint-delete-in-loop` | turns off `DeleteInLoop`, the comment above a `DELETE` in a loop that counts up through the same queue. On by default in every style. |
| `--nogroup=lint-literal` | turns off `LitLoneMark`, the comment above a string that holds an unfinished character code or repeat count. On by default in every style. |
| `--nogroup=lint-self-compare` | turns off `SelfCompare`, the comment above a line that compares a variable with itself or assigns it to itself. On by default in every style. |
| `--nogroup=lint-number-text` | turns off `NumberText`, the comment above a number compared with a text that has no digits. On by default in every style. |
| `--group=lint-left-in` | turns on `LeftInDebug`, the note above each line that calls `STOP` or `MESSAGE`, above each debug line, and above a line that begins with a `?` and a tab, which runs in every build. Off in every style but `lint`. |
| `--group=lint-routine-returns` | turns on `RoutineReturns`, the note above a `RETURN` that stands inside a `ROUTINE`. Off in every style but `lint`. |
| `--group=lint-untested-null` | turns on `UntestedNull`, the note above a line that uses a reference with no `NULL` test, in a procedure that tests the same reference for `NULL` elsewhere. Off in every style but `lint`. |
| `--group=lint-untested-get` | turns on `UntestedGet`, the note above a line that reads a queue field after a `GET`, with no `ERRORCODE()` test between the two. Off in every style but `lint`. |
| `--group=st-pool` | turns on `PoolLocals`: in a procedure marked `! #pool` on its `PROCEDURE` line, each StringTheory local is borrowed from `stPool` after `CODE` and given back before every `RETURN`. The program must include `VitStPool.inc` and `VitStPool.clw`. Off in every style. |
| `--group=lint-pool-hint` | turns on `PoolHint`, the comment above a procedure that declares StringTheory locals and is called in a loop. Off in every style but `lint`. |
| `--group=lint-empty-from-front` | turns on `EmptyFromFrontHint`, the hint above a `LOOP` that empties a `QUEUE` from the front where the order of its rows would show. Off by default. |
| `--group=lint-add-sort` | turns on `AddSortHint`, the hint above an `ADD` inside a `LOOP` that is followed by a `SORT` of the same `QUEUE`. Off by default. |
| `--nogroup=lint-display-in-loop` | turns off `DisplayInLoop`, the hint above a `display()` that names no control, inside a `LOOP`. On by default in every style. |
| `--nogroup=lint-concat-in-loop` | turns off `ConcatInLoop`, the hint above `x = clip(x) & ...` inside a `LOOP`, when `x` is a `STRING` of 256 characters or more. On by default in every style. |
| `--nogroup=lint-file-read-whole` | turns off `FileReadWhole`, the hint above a `LOOP` that reads a whole file to keep the records of one value, when a `KEY` begins with that field. On by default in every style. |
| `--nogroup=lint-routine-data-built` | turns off `RoutineDataHint`, the hint above a StringTheory or `QUEUE` in the `DATA` of a routine that is done inside a `LOOP`. On by default in every style. |
| `--nogroup=lint-open-in-loop` | turns off `OpenCloseInLoop`, the hint above an `OPEN` when the same `LOOP` also closes the file it opens. On by default in every style. |
| `--nogroup=lint-prop-in-loop-test` | turns off `PropInLoopTest`, the hint above a `loop while` or `loop until` whose test reads a property. On by default in every style. |
| `--nogroup=lint-text-too-long` | turns off `TextTooLong`, the comment above a `STRING` compared with a text longer than it holds. On by default in every style. |
| `--group=lint-unknown-control` | turns on `UnknownControl`, the comment above an `OF` that names a control the procedure's window does not have. Off in every style but `lint`. |
| `--group=lint-get-key-unset` | turns on `GetKeyUnset`, the comment above a `GET` by a field that was not set since the row in the buffer was read. Off in every style but `lint`. |
| `--group=lint-close-parameter` | turns on `CloseParameter`, the note above a `CLOSE`, `FREE` or `DISPOSE` of a file or a queue the procedure was given. Off in every style but `lint`. |
| `--nogroup=lint-instring-order` | turns off `InstringOrder`, the comment above an `INSTRING` whose first argument is longer than its second can hold. On by default in every style. |
| `--nogroup=lint-instring-step` | turns off `InstringStep`, the comment above an `INSTRING` with no step that looks for two characters or more. On by default in every style. |
| `--nogroup=lint-omitted-param` | turns off `OmittedUnchecked`, the comment above the first use of a parameter that may be left out, passed by address, with no `OMITTED()` test. On by default in every style. |
| `--nogroup=lint-ref-compare` | turns off `RefCompare`, the comment above `self.q = NULL`, where a field that is a reference needs `&=`, and above a test `a = b` between two references. On by default in every style. |
| `--nogroup=lint-bare-constant` | turns off `BareConstantTest`, the comment above a test with a constant standing alone after `OR` or `AND`, as in `x = 'A' or 'B'`. On by default in every style. |
| `--nogroup=lint-endless-loop` | turns off `EndlessLoop`, the comment above a plain `LOOP` that nothing inside it can leave. On by default in every style. |
| `--nogroup=lint-zero-divisor` | turns off `ZeroDivisor`, the comment above a division by a value the code shows to be 0. On by default in every style. |
| `--group=lint-whole-product` | turns on `WholeProduct`, the hint above a product of whole-number variables stored in a `REAL` or a `DECIMAL`. Off in every style but `lint`. |
| `--group=lint-format-width` | turns on `FormatWidth`, the note above `FORMAT()` of a `DECIMAL` with a number picture too narrow for it. Off in every style but `lint`. |
| `--nogroup=lint-unbound-ref` | turns off `UnboundRef`, the comment above the first use of a reference the procedure never points at anything. On by default in every style. |
| `--nogroup=lint-no-return-value` | turns off `NoReturnValue`, the comment where a procedure that returns a value can reach the end of its code without one. On by default in every style. |
| `--nogroup=lint-index-range` | turns off `IndexRange`, the comment above a subscript that can be seen to run past the end of its array or string. On by default in every style. |
| `--nogroup=lint-next-no-set` | turns off `NextNoSet`, the comment above a `NEXT` or `PREVIOUS` of a file the procedure has just opened, with nothing that sets where to read from. On by default in every style. |
| `--nogroup=lint-clock-midnight` | turns off `ClockMidnight`, the comment above a time taken from `CLOCK()` less another, with no allowance for midnight. On by default in every style. |
| `--nogroup=lint-real-equal` | turns off `RealEquals`, the comment above an `SREAL` tested with `=` or `<>` against a fraction it holds only nearly. On by default in every style. |
| `--nogroup=lint-loop-counter` | turns off `LoopCounterSet`, the comment above an inner `LOOP` that counts with the counter of the `LOOP` around it. On by default in every style. |
| `--nogroup=lint-pairs-more` | turns off `PossibleOpenPairMore`, the comment above a `RETURN` that leaves a `PUSHBIND`, a `SETTARGET` or a `HOLD` without its closing line. On by default in every style. |
| `--group=and-or-brackets` | Where one level of a condition mixes `AND` with `OR` or `XOR`, each run joined by `AND` is bracketed: `if a = 1 or b = 2 and c = 3` becomes `if a = 1 or (b = 2 and c = 3)`. Clarion already works out `AND` before `OR` and `XOR`, so the code does exactly what it did; the brackets are for whoever reads it next. Off in every style. |
| `--group=analysis` | The deeper analysis: `TrailingSpaces` and `CheckDeleteInLoop`. In `optimised` (the default) and `extreme`; not in `plain` or `readable`, because `TrailingSpaces` adds a `clip()` line of its own. `KnownRanges` and `IfChainToCase` are **on by default** - each only ever makes a change it can show is safe from the code it has read. |
| `--nogroup=known-ranges` | Leave `KnownRanges` out of a run. |
| `--nogroup=if-chain-to-case` | Leave `IfChainToCase` out of a run - your `IF`/`ELSIF` chains stay as you wrote them. |
| `--nogroup=unused-routines` | `UnusedRoutines` is **on by default**, in a group of its own. It comments out whole routines on one assumption - that every `DO` that calls them is in the file - and keeps a routine, saying so in the report, where the file shows it cannot be sure (a routine no `PROCEDURE` owns, a procedure that `INCLUDE`s a file after its `CODE`; on a `.txa` it only annotates). A routine it wrongly commented out fails the next build on its `DO`, so a mistake is loud, never hidden. `--nogroup=unused-routines` leaves it out. |
| `--nogroup=deadcode` | `HoistCommonBranchCode` is **on by default**. It MOVES a statement common to both halves of an `IF` out past the `END` and drops the duplicate - a move, not a comment-out, like the other transforms listed under *Restructure code* in section 3. Where the move leaves both halves empty, the `IF` itself is commented out - never deleted - and only when its test simply reads a value. |
| `--nogroup=byte-loop-to-call` | `ByteLoopToCall` - a byte-by-byte loop over the value becomes one call. **On by default**; this leaves it out. |
| `--nogroup=line-search-to-inline` | `LineSearchToInLine` - a loop that searches the lines for a value becomes one `inLine()` call. **On by default**; this leaves it out. |
| `--nogroup=change-before-split` | `ChangeBeforeSplit` - a change made to every line of a split in a loop is made once to the value, before the split. **On by default**; this leaves it out. |
| `--nogroup=drop-value-copy` | `DropValueCopy` - a StringTheory that only ever holds a copy of another one's value, and only reads it, is dropped and its reads read the other object. **On by default**; this leaves it out. |
| `--nogroup=take-over-value` | `TakeOverValue` - a StringTheory loaded with a copy of another one's value, where that other one is never mentioned again, takes it over: the copy line goes and the scratch's later mentions name the source. **On by default**; this leaves it out. |
| `--nogroup=cut-to-split` | `CutToSplit` - a value cut at its first separator into a head and a tail is a split: line 1 and the lines after it. **On by default**; this leaves it out. |
| `--nogroup=split-in-place` | `SplitInPlace` - a scratch copied from a local only to be split is that local split in place, joined back before the local is read again. **On by default**; this leaves it out. |
| `--nogroup=resplit-to-lines` | `ResplitToLines` - a joined range of lines split again on the same separator is those lines, and the copy folds into the object. **On by default**; this leaves it out. |
| `--nogroup=merge-adjacent-case` | `MergeAdjacentCase` - two tests of one expression, one after the other, become one `CASE`. **On by default**; this leaves it out. |
| `--nogroup=merge-same-test` | `MergeSameTest` - a second `IF` with the same test joins the first. **On by default**; this leaves it out. |
| `--group=queue-scan-get` | `QueueScanGet` - a `QUEUE` searched from the top for one row becomes a keyed `GET`. **Off by default**; turn it on only where each value of the field is held by one row, or the queue is sorted by that field. |
| `--nogroup=count-once` | `CountOnce` - a count of a queue inside a loop over it, made once. **On by default**; this leaves it out. |
| `--nogroup=empty-from-end` | `EmptyFromEnd` - a queue emptied from the front, emptied from the end. **On by default**; this leaves it out. |
| `--group=guard-routine-do` | `GuardRoutineDo` - a `DO` of a routine that would do nothing asks the routine's question first. **Off by default**. |
| `--group=hoist-pure-call` | `HoistPureCall` - `upper()` or `lower()` of an unchanged `STRING` worked out once, before the loop. **Off by default**. |
| `--group=word-list-guard` | `WordListGuard` - a length test in front of a search of a fixed list of words. **Off by default**. |
| `--group=swap-for-copy` | `SwapForCopy` - two queue references change places instead of a copy of every row. **Off by default**. |
| `--nogroup=trim-at-split` | `TrimAtSplit` - the trim on every line read from a split moves onto the split. **On by default**; this leaves it out. |
| `--nogroup=merge-disjoint-locals` | `MergeDisjointLocals` - two StringTheory locals never in use at once become one. **On by default**; this leaves it out. |
| `--nogroup=inline-singleuse` | `InlineSingleUse` - retire a temporary that only carries a value to the next line. With it, `HoistNeutralTest`: a test against a literal with no letters (`if u = '.' then return 1.`) moves above the `upper()` or `lower()` it does not need, so a temporary that is read by that test and by one other statement becomes a case it can handle. The test moves only when nothing can read the temporary on the way out: a local with a `RETURN`, a routine's own local with an `EXIT`, or a temporary that only the next line reads. **On by default, and it MOVES your code** rather than respelling it, as the hoist (`deadcode`) does - so if you would rather nothing moved, decline both: `--nogroup=inline-singleuse --nogroup=deadcode`. |
| `--nogroup=dead-cleanup` | `UnreachableCode` and `UnusedAssignments` are **on by default** - a store nothing reads and a statement nothing can reach. Both only **comment out**, with a note saying why, and neither moves anything. Switch them off with `--nogroup=dead-cleanup`. |
| `--group=general-compound-assign` | `tot = tot + 1` -> `tot += 1`, for all six of Clarion's operating assignments: `+=` `-=` `*=` `/=` `^=` `%=`. In `optimised` and `extreme`, not `plain`: a house-style choice, not a correctness fix. Both sides have to be a single name or constant and the statement has to end there, so `tot = tot * 2 + 1` is left alone - a compound assignment brackets its whole right-hand side, so folding that one would turn `(tot*2)+1` into `tot*3`. There is no rule for `&`, and there cannot be: in Clarion `&=` is reference assignment, so `s = s & 'x'` folded that way would repoint `s` rather than add to it. |
| `--group=dead-value-write` | `DeadValueWrite` - a value written to a StringTheory that nothing reads before the next write is dropped. In `optimised` (the default) and `extreme`, not `plain`. |
| `--group=dead-lines-write` | `DeadLinesWrite` - a split whose lines nothing reads before the next split or `freeLines` is dropped. In `optimised` (the default) and `extreme`, not `plain`. |
| `--group=loop-blank-records` | The four steps that tidy a loop over the lines of a split - `LoopBlankRecords`, `ClipAtSplit`, `DropLineBuffer` and `ClippedCompare` in [Appendix C.2](#c2-idiom-cleanups) - on their own. In `optimised` and `extreme`, not `plain`. |
| `--group=repair-notes` | `RepairNotes` - a note VitTransform wrote onto the end of your comment with no `!` of its own gets one. Off by default; it edits comment text, the only group that does, and only text the tool itself wrote. |
| `--group=st-getvalue-slice-all` | Every `st.getValue()` becomes the direct slice, not just the ones in a `return` or a comparison - except in front of a call, in the same expression, that may change `st`. In `extreme` only. Expect a lot of changes and wider lines; outside a comparison it saves the call, not the copy. `--nogroup=st-getvalue-slice-all` leaves it out of an `extreme` run. |
| `--nogroup=cosmetic-aligncomments` | Leave trailing comments, `CASE` labels and declaration types where you put them. |
| `--group=cosmetic-rejoin` | `RejoinWrapped` - a statement you wrapped over two lines that now fits on one is joined back up. Off by default, because it rewrites a wrap you chose. It joins only when the result fits the same width the splitter breaks at, so the two cannot fight each other, and it does not join a pair whose first line carries a comment, or words written after its `\|`, nor one whose second line begins with the debug mark `?`. A comment on the second line stays, at the end of the joined line. |

It is plain text - open it, read the comments, delete or `SKIP` any rule you don't want. First run
on a new codebase: use an `<outdir>` (or `--dry-run`) and diff before trusting.

> **A note on rule ids and names.** A rule's id - the number in reports - is its **line
> number in the rule file**. Add a comment or a blank line and every id below it moves. Quote
> the rule file's version along with the id when reporting anything.
>
> `--only=` and `--skip=` take **either an id or a rule's name**. A name is written on the
> rule as `NAME(x)`, it is optional, and it does **not** move when the file is edited - so it
> is the one to use in a `.bat` you intend to keep. Most rules have no name; those are still
> selected by id in the usual way.
>
> **A `BUILTIN` needs no name - its own name is one.** `--only=UnreachableCode` works as it
> stands. The exception is a builtin listed more than once with different settings, like
> `Reindent`: there the name picks out several lines, so the tool refuses rather than guess,
> tells you which lines they are, and asks for an id or a `NAME(x)` on the one you meant.
>
> Two things stop a wrong selection going unnoticed: VitTransform **refuses** an id or name
> that matches no rule rather than silently doing nothing, and every run **prints the rule it
> resolved to**, so an id that has drifted onto a different rule shows itself immediately.

---

## VitStyle - the visual chooser and live preview

### The first five minutes

Start it from the folder holding your rule file:

```
VitStyle vitrules.txt
```

**It opens ready to use** - a small piece of sample code is already loaded, so the *Before* pane
shows it and *After (live)* shows what the current selection does to it. You can start clicking
straight away and watch the right-hand side change.

**Need a reminder? Press `Help`**, beside `Apply` at the top left, or press **F1**. It explains in a few words what the
buttons do, how to edit your code, and every key.

![The VitStyle window as it opens, with the sample code loaded](images/vitstyle-main.png)

A good order for a first look:

1. **Pick a style** from the `Style:` droplist at the top left and press **`Apply`**. The *After*
   pane redraws. This is the quickest way to see the difference between `plain`, `optimised`,
   `readable` and `extreme`.

   ![The Style list, open](images/vitstyle-style-list.png)
2. **Turn individual transforms on and off** in the left-hand list - double-click a row, or select it
   and press **`Toggle`**. The preview redraws on every click, so you can see exactly what each one
   does to real code before you commit to it.
3. **Read what a transform does** in the *About the highlighted group* panel below the list - the
   description comes from the rule file itself, so it always matches the rules you actually have.

   ![A group highlighted in the list, with its description in the panel below](images/vitstyle-groups.png)
4. **Find the changes.** Every changed line is marked `>`. The *Changes* list at the bottom right
   names each rule that fired; click a row and both panes jump to that line. A line that was only
   lined up, wrapped or trimmed has a `layout` row of its own. Built-in transforms and `layout` rows have
   no rule number of their own and show 0, so `Sort: rule#` lists them first, in line order. The count
   above the *After* pane is the number of rows in the list. `< Prev` and `Next >`
   step through them, `Sort: rule#` / `Sort: line#` orders the list by rule or by line, and
   `Chg colour...` changes the highlight if it is hard to read.

   **To see only the real changes, tick `Hide layout changes`**, under the buttons on the left. A line that was only lined
   up, re-indented, trimmed, or split over more lines loses its mark and its row in the *Changes* list, and the count above
   the *After* pane says how many lines are hidden. A line with any other change keeps its mark, and so does a comment a check
   writes. The *After* pane still shows the code exactly as VitTransform writes it: the tick changes what is marked, not
   what is done. VitStyle remembers it for the next time.

   ![A row in the Changes list clicked: both panes show that line](images/vitstyle-changes.png)

   ![The Chg colour... window](images/vitstyle-colour.png)

   **Names**, at the left of that row, puts a list of every name in the file shown in the *Changes* list's
   place: each variable, field, procedure and routine, where it is declared, and the lines that use it - the
   same as `--xref` writes. A field is listed as `CUS:Name` when its structure has a prefix, and as
   `Customers.CustName` when it has none. Type in the box above it and only the names holding that text are listed. Double-click
   a row and both panes go to that line. The button, now *Changes*, brings the change list back.

   ![The Names list: each name, where it is declared, and the lines that use it](images/vitstyle-names.png)

5. **Try it on your own code.** `Open file...` (top right) loads one of your `.clw` or `.inc` files
   into the preview; `Paste...` takes a snippet you type or paste in, of up to 16,383 characters (save a longer
   piece in a file and use `Open file...`); and `Demo` puts the sample code back.
   Everything above works the same way on it.

   ![Paste... with a few lines of code typed in](images/vitstyle-paste.png)

   ![One of your own files opened; its comments were lined up, so each moved line has a layout row](images/vitstyle-file.png)
6. **Keep the combination** with **`Save...`** (under the list). It asks for a name, writes the
   combination under that name into `VitStyle.profiles.txt` beside the exe, and *shows you the command line that reproduces it* so you
   can use the same selection in a batch run.

   ![Save... asks for a name](images/vitstyle-save-name.png)

   ![The message after saving, with the command line for a batch run](images/vitstyle-saved.png)

**Nothing in this window changes your source unless you edit it in the *Before* pane and press Ctrl+S**
(below). The preview transforms a copy for display only. Apart from that, the only files VitStyle writes are its
own three, all beside the exe: `VitStyle.profiles.txt` when you save a profile, `VitStyle.rules.txt` when you save
from the Workbench, and `VitStyle.ui.txt` remembering your changed-line colour, the `Hide layout changes` tick and where the
second window was.

### Reading and editing your code in the *Before* pane

The *Before* pane opens as a list of the lines, which you can read and click. With `SciLexer.dll` beside
`VitStyle.exe` there is an **Edit source** button above the pane. Press it and the pane is an editor:

![The Before pane as an editor: the code coloured, and the After pane beside it](images/vitstyle-edit.png)

- **The code is coloured**: keywords and types blue, text in quotes green, numbers purple, comments grey. The
  lines the rules would change have the same two background colours as in the list, and a dot of that colour in
  a narrow column just left of the code.
- **Ctrl+click a name** - a variable, a field, a procedure, a routine - and the cursor goes to the line that
  declares it, and the *After* pane goes with it. A field of a structure that has a prefix can be clicked in
  either spelling: the `Name` of `Cust.Name` and `CUS:Name` both go to the line of the field itself. A field of a
  structure with no prefix, and the data of a class, can be clicked too: in `Customers.CustName`, a click on
  `CustName` goes to the line of the field and a click on `Customers` to the structure. **Alt+Left** goes back to where you
  clicked; **Alt+Right** goes forward again. When the name is declared in another file, that file opens in a
  second window (below).
- **Type in it.** Half a second after you stop typing, the preview runs again on what you typed, so the *After*
  pane always shows what the rules make of the code as it now is.
- **Take the changes one at a time.** Pick a change in the **Changes** list and press **Apply this** at the
  left of the buttons above the list - or press **Alt+Y**, or hold **Ctrl** and double-click the row. That one
  change is made to your code in the editor, and nothing else, and one **Ctrl+Z** takes it back. The preview
  runs again, and the change leaves the list because your code now has it. The next change in the list is then
  picked, ready for the next press. Some changes cannot be taken on their own; VitStyle then says why and leaves
  your code as it is:
  - a *layout* row, which lines up or tidies many lines together;
  - a change that only happens after another change - take that one first;
  - two changes on the same lines;
  - lines that are tidied whatever you choose - spaces at the end of a line taken off, or a long line split.

  **Apply this** is there only while the **Changes** list is the list under the panes. While the **Names** list,
  the lines found by Ctrl+Shift+F or the list of Ctrl+K is in its place, bring the **Changes** list back first.

  As with typing, the file on disk does not change until you press Ctrl+S.

- **Ctrl+S saves** the file you opened. The first save keeps the file as it was when you opened it, as
  `name.clw.bak` beside it. If another program has changed the file on disk since you opened or last saved it,
  VitStyle asks before it writes over those changes. If you close the window, open another file, or press
  `Demo` or `Paste...` while there are changes that are not saved, VitStyle asks whether to save them.

  ![The question when another program has changed the file on disk](images/vitstyle-changed-on-disk.png)

- **Text from `Demo` or `Paste...` has no file to save to.** If you have typed into it, VitStyle asks
  **Discard the changes?** before anything would drop what you typed.

  ![Discard the changes? - asked for text that has no file](images/vitstyle-discard.png)

- **Ctrl+F finds text.** A row opens under the editor with a box to type in. It starts with the text you had
  selected, or the word the cursor was in. Press **Enter** or **F3** for the next place the text occurs, and
  **Shift+F3** for the one before; after the last one the search goes on from the top. Tick **Match case** to
  tell `Total` from `total`, and **Whole word** to find `Tot` only where it stands alone, not inside `Total`.
  A word is the whole of a name: its letters, digits, `_` and the `:` of a prefix, so with **Whole word** `Name`
  is found in `Name = 1` but not in `CUS:Name = 1`.
  **Esc** closes the row and puts you back in the code.

  ![The find row under the editor, with a match selected](images/vitstyle-find.png)

- **Ctrl+H finds and replaces.** The row gains a **Replace** box. **Replace** changes the match that is
  selected and goes on to the next one; **Replace all** changes every match at once, and one Ctrl+Z undoes them
  all. The preview follows, as it does when you type, and the file on disk does not change until you press
  Ctrl+S.
- **Tick Regex to look for a pattern** instead of plain text: `Cust(Name|Code)` finds `CustName` and
  `CustCode`, `\d+` finds a number, and in the **Replace** box `$1` stands for what the first pair of brackets
  matched. The patterns are those of VitRegex, the regular-expression class that comes with VitTransform.
  **Whole word** works with a pattern too, in the same way: no letter, digit, `_` or `:` may stand just before
  or just after the match. A pattern that
  cannot be read is reported in the row, with **Whole word** ticked or not.

  ![Find and replace with Regex ticked: a pattern in the Find box, a group in the Replace box](images/vitstyle-replace.png)

- **What you type in the two boxes is used exactly.** A space at the end counts: `Tot ` with its space is found
  only where a space follows, and a **Replace** box holding one space puts a space in.

- **Ctrl+G goes to a procedure.** A small window lists the procedures, methods and routines in your code, each
  with the line it starts on. It opens on the one the cursor is in. Type part of a name and the list shrinks to
  the names that hold it, capitals or not. **Enter**, **Go** or a double-click takes the cursor to the first line
  of the one you picked, and **Alt+Left** brings you back. **Esc** closes the window. Ctrl+G works without the
  editor too: then the *Before* list moves to that line.

- **Ctrl+Shift+F finds text in all the files.** It looks for the text in the find row - with **Match case**,
  **Whole word** and **Regex** as you have ticked them - in your file, in every file it INCLUDEs, and in the files
  those INCLUDE. In a MEMBER module it also looks in the program file and the files that one INCLUDEs, once the
  preview has read the program file for its checks. Each line found is listed in the place of the **Changes**
  list, with its file, its line number and the line itself. Double-click a line, or press **Enter** on it: a line
  in your file takes the cursor there (**Alt+Left** brings you back), and a line in another file opens that file
  in the second window. **Esc** in the list brings the **Changes** list back. The list also goes when Ctrl+K
  shows its list in the same place, and when other code is put in the editor with `Open file...`, `Demo` or
  `Paste...`.

  Your own file is searched as it is in the editor, with the changes you have not saved; the other files as they
  are saved on disk. An INCLUDEd file is searched when it is in the same folder as your file, or as the file that
  INCLUDEs it, so Clarion's own library files are not searched; the find row says how many INCLUDEd files were not
  found. Nothing is replaced in any file. With **Regex** ticked, a pattern that matches no characters at all at
  many places, such as `x*`, is given up in a file after 2,000 of them, as F3 gives it up, and the find row says in
  how many files that happened.

- **Marks in the margin show what the checks found.** When the preview adds a comment about a possible bug above
  a line, that line gets a red dot in the margin column just right of the line numbers. A line that gets only a
  note or a hint has a blue square. Rest the mouse on a mark, or click it, to read the comment. A click in that
  column selects the line as well, as a click on its number does; Shift and a click selects down to it. The
  column next to the code holds the dots of the changed lines, so a change and a check never share a column. The
  marks are made again each time the preview runs, and they never change your text.
- **Ctrl+K shows where else the lines you selected appear.** In place of the list of changes, the list under the
  panes shows every other place in the file where the same statements are, however they are laid out, with their
  lines and the procedure they are in. A double-click on a row takes you there. With nothing selected, Ctrl+K looks
  for the line the cursor is on. **Esc**, or the **Changes** button, brings the list of changes back, and so does
  opening another file, pasting a snippet or loading the demo. Only one of
  these lists shows at a time: Ctrl+Shift+F puts its lines found in the place of this one.

You can also name a file to open when VitStyle starts: `VitStyle vitrules.txt Invoice.clw`.

While you edit, a **Wide** button beside it gives the editor more room. Press it once and the editor takes the
*After* pane's room as well. Press it again (it now reads **Full width**) and the editor takes the whole window,
the left column out of sight too. Press it once more (**Normal**) and everything is back.

![Wide: the editor takes the After pane's room](images/vitstyle-edit-wide.png)

![Full width: the editor takes the whole window](images/vitstyle-edit-full.png)

**Stop editing** brings the list back. If you have changes that are not saved, VitStyle asks first: **Yes** saves
them, **No** opens the file again as it is on disk, **Cancel** stays in the editor.

**A name declared in another file** - for a module of a program, a name its program file declares - opens that
file in a second window beside VitStyle, at the line that declares it. The window is for reading only: you
cannot change the file in it. Ctrl+click works in it too, and **Alt+Left** and **Alt+Right** take you back and
forward through everything it has shown, each view as you left it. Every such jump uses the same window, and
VitStyle remembers where you put it. A double-click on such a name in the **Names** list opens it as well. What
you are editing, and its preview, do not change. **Ctrl+F** finds text in this window too, in the same way.

![A Ctrl+click on a name another file declares: that file opens in a second window, at the line that declares it](images/vitstyle-viewer.png)

Without `SciLexer.dll` there is no **Edit source** button and no second window, and the *Before* and *After*
panes stay lists. Ctrl+G still goes to a procedure in the *Before* list.

A file that holds a NUL byte - a character of value 0, which a source file does not normally have - is not
opened in the editor, because the editor could keep only the part before that character. VitStyle says so, and
the list shows the whole file.

The editor is Scintilla (scintilla.org), used through classes made from the Clarion classes Devuna published under the MIT
License - with thanks to Devuna, and to those whose work their classes carry: Randy Rogers, who wrote them,
Roberto Artigas, for the Scintilla definitions they are built on, and Ron Schofield, for the Clarion lexer. Both
licences are in `Scintilla_Licence.txt`.

#### The *After* pane while you edit

When you press **Edit source**, the *After* pane changes too: it shows the code the rules would write, coloured
the same way as the editor, and you can read it but not change it. **Stop editing** puts both panes back as lists.

- **Every line is shown whole.** A long line is not cut short, and there is no `>` at the start of a changed
  line. Instead, each changed line has the background colour of its change, the same colour as the lines it came
  from in the editor, and a dot of that colour beside the code.
- **The two panes keep together.** Move the cursor in the editor and the *After* pane moves to the matching
  line, on the same row of the screen, so you can read the two side by side. Click a line in the *After* pane, or
  move through it with the arrow keys, and the editor goes to the line it came from. The line the cursor is on is
  shaded grey in the *After* pane, even when you are typing in the editor.
- **Scrolling keeps them together too.** Scroll one pane with the mouse wheel or the scroll bar and the other
  scrolls to the matching lines. The two panes do not have the same number of lines - the rules add and remove
  lines - so the other pane moves by the lines that match, not by the same count.
- **The checks' marks are there as well**: a red dot beside a comment about a possible bug, a blue square beside
  a note or a hint, on the comment lines themselves. The comment is right there to read.
- **Select and copy.** Select text with the mouse or with Shift and the arrow keys, or press **Ctrl+A**, and
  **Ctrl+C** copies it - the transformed code, ready to paste somewhere else.
- **Ctrl+F finds text in the *After* pane** with the same find row as the editor; **F3** and **Shift+F3** go to the
  next and the previous place, and **Esc** closes the row. Nothing can be replaced there, so **Ctrl+H** shows
  the row without its **Replace** box.
- **Ctrl+click a name** in the *After* pane and the editor goes to the line that declares it, as a Ctrl+click in
  the editor does. **Alt+Left** and **Alt+Right** go back and forward, as in the editor.
- **Ctrl+S saves nothing from the *After* pane.** The window's title says so. Your file is saved by Ctrl+S in the
  editor; to keep what the rules would write, run VitTransform on the file.
- **Ctrl+G** and **Ctrl+Shift+F** work from the *After* pane as they do from the editor.
- **Wide** works here as it does with the list: the editor takes the *After* pane's room, then the whole window, then everything
  comes back.

### The window itself

`VitStyle [rulefile]` opens a window with two halves:

**Left - the chooser.** Every group and choice in the rule file, with its current state, a
description taken from the comments above each GROUP line, and, below it, the selection in effect - the same
table the report starts with. Double-click (or Toggle) to flip a group; pick a shipped style from the
droplist.

**The shape of the bracket tells you what a click will do**, and the two are not interchangeable:

| marker | meaning | what clicking it does |
|---|---|---|
| `[X]` / `[ ]` | an **independent** group - a check box | turns just that group on or off |
| `(o)` / `( )` | one member of a **choice** - a radio button | turns that one on **and its siblings off** |

A choice is a decision the rule file says can only be made one way at a time: how a blank
test is spelt, whether `getValue()` becomes a slice, and so on. Turning one member on necessarily
turns the others off, so a `( )` click changes something you did not click. An `[ ]` never does.

The eleven choices are `blank-test`, `blockend`, `choose-test`, `contop`, `delete-mode`,
`fastcompare`, `findchar-form`, `getvalue-form`, `keywordcase`, `reindent` and `zero-test`.
Every other group is independent - a check box - for example `analysis`, `deadcode` and
`lenclip-collapse`. The full list, with what each does, is the *Standalone groups* table under
[What the StringTheory rule file offers](#what-the-stringtheory-rule-file-offers). Of the
`cosmetic-` groups, `cosmetic-aligncomments`, `cosmetic-splitstatements`,
`cosmetic-expandoneliners` and `cosmetic-rejoin` are check boxes; the keyword-case, indent and
block-end ones are radio buttons.

VitStyle uses the same code as the command line, so the rules and settings you pick do the
same thing. One difference: the preview reads only the file you opened, never the files it
`INCLUDE`s, so a rule that needs a type declared in an `.inc` file does not fire in the preview,
though it does in a batch run that reads the included files. The note beside the `Paste...` button says which kind of preview you
are looking at.

**Right - the live preview.** A before|after view of real code (a built-in demo, any
`.clw`/`.inc` you open, or a pasted snippet), transformed again on every click by the
same code. Changed lines are marked `>`; clicking a line in either pane scrolls the
other pane to its counterpart (the tool records exactly which source line became which
output line, so this stays right when lines are split, merged or expanded). A Changes
list at the bottom names every rule that fired with its source line, and has a `layout` row for
each line that was only lined up, wrapped or trimmed - click one and both panes jump there. Code is shown in a fixed-width font, so what lines up in
your file lines up on screen. A line wider than its pane scrolls sideways with the bar under its
column; a line longer than 253 characters ends in `...`, to say it was cut to fit.

**Save...** writes your current selection as a named STYLE line to
`VitStyle.profiles.txt` (next to the exe), a SETTINGS line when you have changed any alignment setting in the Align panel, plus a LASTUSED marker so VitStyle reopens
where you left off. The save dialog shows the exact command line to replay it in
batch:

```
VitTransform <rules> <src> <out> --stylefile=VitStyle.profiles.txt --style=<yourname>
```

The profile file is plain text and safe to hand-edit. If you take out the profile that is
selected while VitStyle is open, the next save from the Workbench selects `(file defaults)` instead. The
Style box shows it, and the window's title says so. If you give a profile the name of a shipped
style (`optimised`, say), VitStyle asks first. The profile then takes that style's place - in the
Style list, where it is marked `(profile, hides shipped)`, and in any batch run given your profiles
file.

![VitStyle asks before a profile takes the name of a shipped style](images/vitstyle-shipped-name.png)

![A saved profile in the Style list](images/vitstyle-style-list-profile.png)

**Align...** opens the Alignment settings panel: the comment gap, limit, slack and outliers, the
wrap and split widths, the reach and run, the code width (with a **Never split** box beside it, the same as `--width=0`), and six choices made by clicking a
button - which lines set the column (**Floor**), where the `AND`/`OR` sits (**Operator**), how an
`END` row counts (**End row**), what an indented comment line means (**Continuation**), and whether
the bar or the comment lines up (**Bar + comment**), and whether comments you have already lined up
are left as they are (**Keep lined up**) - each prefilled from the current run. OK applies
them to the live preview at once. They are the same settings as the `--cmt...` switches and
`--width=`, all but `--cmtinner=` and `--contindent=`, which the panel does not have; so what you see
in the preview is what a batch run with those switches would do.

![The Alignment settings window](images/vitstyle-align.png)

**Bench...** opens the rule workbench, an editor window for **your own rules**, kept in `VitStyle.rules.txt`
next to the exe. VitStyle loads that file at startup if it is there, and a mistake in it does
not stop it: a file with an error gives a warning and is skipped, the workbench still opens,
and you can fix it in place rather than being locked out by your own typo.

![The warning when your rules file has a mistake in it](images/vitstyle-bad-rules.png)

Pick one of your rules from the droplist to edit it, or type a new one. A rule is
`pattern ==> replacement` followed by the optional `WHERE` / `NOTE(...)` / `SKIP` / `ONCE`
parts described under [Writing rules](#writing-rules). Press **Ctrl+A** in the rule text to select all of it; what you type or
paste next takes its place.

![The rule list in the workbench, with one of your rules in it](images/vitstyle-bench-picker.png)

The `Group:` box names the group the rule is saved into - `my-rules` unless you type another
name. VitStyle switches that group on for the rest of the session, so you see the rule work in
the preview. In a batch run your groups arrive switched off, so add `--group=my-rules` (or your
own group's name) to the command line; the message after **Save** shows the whole command. That
command carries every group you switched on or off and every Align setting you changed since you
picked the style, so running it gives what the preview shows. The file it writes has one more line, at the top: a comment saying
what made it. Add `--nobanner` to the command to leave that line out. A group you switched on or off stays
so after **Save** even when you have changed `VitStyle.rules.txt` in another editor meanwhile; a group you
deleted there is gone from the list, and from the command.

| Button | |
|---|---|
| **Lint** | Checks the file you are about to write - shipped rules, your existing ones and the draft, all together. **Zero errors is the condition for saving**, so a rule file that would not load cannot be written in the first place. |
| **Test** | Runs the draft against whatever is in the live preview and shows exactly which lines it fires on, before and after, on top of your current selection. You see what a rule does before you keep it. |
| **Save** | Writes `VitStyle.rules.txt` and refreshes the main window. If the file cannot be written in full - a full disk, say - it is left as it was. |

![The workbench after Test: the line the rule fires on, before and after](images/vitstyle-bench-test.png)

![The workbench after Lint: no errors, so the rule can be saved](images/vitstyle-bench-lint.png)

![The message after Save, with the command line for a batch run](images/vitstyle-bench-saved.png)

**A GROUP you declare in your own file arrives switched OFF**, so wrapping your rules in one
means they can never quietly change a run - you turn it on in the chooser, or with `--group=`,
exactly like a shipped group. (A rule *not* inside a group is ungrouped, and ungrouped rules
always run. See [Your own rules, step by step](#your-own-rules-step-by-step).) Groups from your
file are marked `(user)` in the group list and in the resolved-selection table, so a report always says where a rule
came from.

For batch runs the same file goes in with `--userrules=<file>`, appended after the shipped
rule file. It is **off unless you ask for it**, so a run without it is exactly the same as a
run on a machine that has no user rules at all. Your rule ids are offset by 500000 - rule
`500096` in a report is line 96 of your file - so they can never collide with shipped ids in
a log.

---

## Writing rules

Rules live in a plain-text file, **one rule per line**, as `pattern ==> replacement`. A rule's id is its
line number. A `METAVARS` block at the top declares your placeholders - the names that stand for "any
expression here", "any StringTheory here" and so on. Any other word in a pattern is text the source must
contain. Plain words match **whatever their case** (`getvalue` matches `GetValue`); a **quoted** literal
(`'abc'`) must match exactly. The replacement is written the way the rule spells it, and whatever a
placeholder matched is copied from your source exactly as you wrote it.

**Operators with more than one spelling match each other.** Clarion documents `<=` and `=<` (and `~>`)
as the same operator, likewise `>=`, `=>` and `~<`, and `<>` with `~=`. A rule written one way matches
source written any of them, so you do not have to write the rule three times. The two-word forms
`NOT =`, `NOT <` and `NOT >` are matched the same way: a rule written `<>` also finds `NOT =`.

A **metavar** (short for metavariable) is a named placeholder: it matches any code of a given kind, and if
you use the same name twice it must match the *same* code both times - compared the way Clarion compares
that kind of thing, so with `w` declared `EXPR`, `foo(w, w)` accepts `foo(Name, NAME)` (the case of a name does not matter in
Clarion) but **not** `foo('Yes','YES')`, because the text inside quotes is what it is.

**A procedure of your own called `Val`.** A program may have a procedure of its own called `Val`, and then
`val(x)` calls that procedure, not Clarion's. So a rule with `val(` in its pattern or in its replacement - the
name alone, not a method such as `Lookup.Val(` - is not used on such a program, and the report says so once for
each file. Such a rule is not used either when a file the program `INCLUDE`s cannot be found: that file may hold
a procedure called `Val`. `StringTheory.inc` and Clarion's own headers, such as the ABC library's `AB*.INC` files and
`EQUATES.CLW`, do not count; a file named like `AB*.INC` with a digit in its name, such as `ABACUS001.INC`, is a
generated module's include and does count.

The same holds for any other function of Clarion's that your program has a procedure of its own of - a program
may have its own `Sub(LONG, LONG)`, and `sub(7, 2)` then calls it: a rule that calls `sub(` is not used on that
program, and the report says so once for each file.

### A first rule, end to end

```
METAVARS
st              StringTheory    ! typed: only fires when the receiver is a StringTheory
w               EXPR            ! any single balanced expression

st.setValue(st.getValue() & w)  ==>  st.append(w)
```

What it does to your code:

```
! before                                      ! after
buf.setValue(buf.getValue() & name)           buf.append(name)
log.setValue(log.getValue() & ' at ' & tm)    log.append(' at ' & tm)
line.setValue(other.getValue() & x)           (no change - receivers differ: line vs other)
cs.setValue(cs.getValue() & x)                (no change if cs is a CSTRING - wrong type)
```

Note the last two: `st` used twice means *the same variable* both times, and the
type check refuses anything the tool cannot see is a StringTheory.

**Your spacing is kept.** When a rule changes part of a line, the rest of the line keeps the spacing you
wrote, and only the part that changes is spaced the way the rule spells it. Both of these come from the
same rule:

```
! before                                      ! after
p = st.findChars(c, 1,, hay)                  p = st.findChar(c, 1,, hay)
p = st.findChars(c,1,,hay)                    p = st.findChar(c,1,,hay)
```

Two things are spaced by the rule instead. A rule whose only change is the spacing - `zz+1 ==> zz + 1` -
writes its own spacing, since that is what it is for. And where your code runs two things together that
the rule writes apart, the rule's space is used, so `qq-1` under `qq-1 ==> qq minus 1` becomes
`qq minus 1`, never `qqminus 1`.

### Your own rules, step by step

The section above shows how to *write* a rule. This is where you put it and how you run it.

**1. Put it in a file.** Any name will do. A complete, working one is this short:

```
GROUP my-rename-rule
st.oldLog(w)  ==>  st.newLog(w)
ENDGROUP
```

That is the whole file. **No `METAVARS` block** - and that is not laziness, it is required:

> ### The first thing that goes wrong
> Your file is **added to** `vitrules.txt`, not loaded instead of it, so the shipped
> metavars are **already declared** and you must not declare them again. `vitrules.txt`
> already gives you `st st2` (StringTheory), `w w1 w2 w3 w4 w5` (EXPR), `lit`, `nm`, `a`, `c`, `v`
> and more - see its `METAVARS` block, or run `VitTransform vitrules.txt` on its own: it writes an `.ir.txt` beside the rule file that lists every one. (`--summary` prints the run box, which gives the metavar COUNT, not the names.)
>
> Re-declaring one is a hard error and the run stops before it changes anything:
>
> ```
> line 500003 ERROR duplicate metavar declaration: st
> ```
>
> Only add a `METAVARS` block for a **new** name of your own. Everything already declared is
> yours to use for free.

**2. Decide whether it should run immediately.**

- **Inside a `GROUP`, it arrives switched OFF.** Nothing happens until you ask for it by name.
  This is the safer habit and the one to use for anything you mean to keep.
- **On its own, with no `GROUP`, it runs straight away** - an ungrouped rule is always active.
  Fine for a one-off; surprising if you were not expecting it.

**3. Run it.** Your file is loaded *after* the shipped rule file, so it adds to `vitrules.txt`
rather than replacing it:

```
VitTransform vitrules.txt src\*.clw out --userrules=myrules.txt --group=my-rename-rule
```

Drop the `--group=` if you did not wrap it in one. Add `--dry-run` first if you want to see the
report before anything is written.

Leave `--userrules=` off and the run is exactly what it would be on a machine that has no
rules of yours at all - so a shared build never behaves differently because of a file sitting on
your disk.

**4. Or let VitStyle do it.** Name the file `VitStyle.rules.txt` and put it next to the exe;
VitStyle loads it at startup and the **Bench...** button edits it, lints it and shows you
what it fires on before you save. See
[VitStyle](#vitstyle---the-visual-chooser-and-live-preview).

**5. Find it in the report.** Your rule ids are offset by **500000**, so the id is 500000 plus
the line number in *your* file. The rule above sits on line 2, and the report reads:

```
rule 500002 line 7: buf . oldLog ( name ) ==> buf.newLog(name)
```

`line 7` is the line in the **source file** it changed. Shipped rules keep their own numbers, so
yours can never be confused with them.

**What a user rule file may not contain:** `STYLE`, `DEFAULTSTYLE`, `THOROUGH` and `LASTUSED` are refused -
those decide what a *plain* run does, and that is the shipped rule file's job, not an add-on's.
Everything else in [Appendix D](#appendix-d-rule-file-reference) is available to you.

### More worked examples

This is a rule file of its own, run in place of `vitrules.txt`:
`VitTransform examples.txt src\*.clw out`. To add these rules to `vitrules.txt` with
`--userrules=` instead, leave out the `TYPESET` line and the whole `METAVARS` block, and write
`nm` wherever these rules have `n`: `vitrules.txt` already declares `st`, `st2`, `w`, `w1` and
`lit` the same way, and `nm` as any numeric type.

```
TYPESET NUM = BYTE + SHORT + USHORT + LONG + ULONG + DECIMAL + PDECIMAL + REAL + SREAL

METAVARS
st st2          StringTheory
w w1            EXPR
lit             LITERAL         ! a quoted string literal
n               NUM             ! any numeric type - the TYPESET line above says which

! 1. A guard: only fire when the matched literal is not blank once trailing spaces go
st.append(clip(lit))  ==>  st.append(trimr(lit))  WHERE lit <> ''

!    before:  st.append(clip('abc  '))        after:  st.append('abc')
!    before:  st.append(clip('   '))          after:  (unchanged - guard refused)

! 2. Two statements collapsed into one (the ; matches a statement boundary)
st.prepend(w) ; st.append(w1)  ==>  st.Enclose(w,w1)

!    before:  s.prepend('<<')                 after:  s.Enclose('<<','>')
!             s.append('>')

! 3. Delete a do-nothing statement outright (indent + trailing comment survive)
st.crop()  ==>  DELETE

! 4. Leave a breadcrumb in the code where you changed it
n = n + 1  ==>  n += 1   NOTE('modernised by rules')

!    before:  tot = tot + 1                   after:  tot += 1  ! modernised by rules
```

---

# Appendix A: Command line

```
VitTransform <rulefile>
      Check the rule file for mistakes and write out its parsed form
      -> <rulefile> on <yyyymmdd> at <hhmmssth>.ir.txt

VitTransform <rulefile> <source> [outdir] [switches]
      Transform mode. <source> may use wildcards (e.g. src\*.clw).
      A wildcard leaves out hidden and system files, and the report names
      them. To have such a file read, give its own name.
      Give an <outdir> to write transformed copies there.
      With no <outdir> VitTransform would overwrite the originals, so it
      refuses unless you pass --in-place (see below). --dry-run is exempt:
      it writes no code, so it needs no <outdir> and no --in-place.
      A run report is written to <rulefile> on <yyyymmdd> at <hhmmssth>.report.txt

      Every report, test result and IR dump carries the run's date-time stamp (th =
      hundredths) in its name, computed once per run - so repeated runs keep separate
      ones instead of overwriting each other. Open the NEWEST one. The transformed files
      keep their own names unless you ask for --outsuffix= or --outstamp (B.1).

      Only three arguments are positional - <rulefile> <source> [outdir].
      A fourth is refused rather than ignored, because it is a PATH WITH A
      SPACE in it that was not quoted. QUOTE any path containing a space:

          VitTransform vitrules.txt "C:\My Source\a.clw" out

      Quoted positionals work. Unquoted, C:\My Source\a.clw
      arrives as two arguments and the run is refused - which is the good
      case; give one fewer argument and it would instead try to read
      "C:\My" and write into "Source\a.clw".
      A switch VitTransform does not recognise also stops the run before
      anything is read or written. A near miss such as --dry-runn would
      otherwise make a DIFFERENT run from the one asked for.

      --batch is read BEFORE any of this, in a pass of its own, so a refusal
      raised while the command line is still being parsed is written to
      vt-batch.log rather than opening a modal box on an unattended run.
      Write it anywhere on the line; last is fine.

      EXITS 1 if a source you asked for could not be read. The summary line
      of the report says NOT LOADED: n. A script that runs it over many
      files must not be told all is well when nothing was read. An empty
      file is not an error: it is skipped, and the report names it.

VitTransform <testfile>
      Run a file of test cases, to check that your rules do what you expect
      -> <testfile> on <yyyymmdd> at <hhmmssth>.result.txt
```

> **Safety:** VitTransform never overwrites your originals by accident. If you
> omit `<outdir>` it stops and reminds you to either give an output directory or
> pass `--in-place`. An `<outdir>` that is really the **source directory itself** -
> spelled `.`, relative, or absolute - is refused the same way: writing there would
> overwrite the originals, and the `<outdir>` path keeps no `.bak`. The exception is a run with
> `--outsuffix=` or `--outstamp`, whose copies take a different name and so go in beside them. Only files that
> actually change are ever written. However the path of a source is written - with `/` or `\`, with `..` in it, or
> with only a drive letter - its copy goes into `<outdir>` under the file's own name. With an `<outdir>` a file is
> never written over the source it was made from: that file is skipped, and the report has an error line for it.
> The other files of the run are still written, and the run ends with exit code 1.

> **Exit code:** a clean run exits **0**. Anything a calling script must see exits
> **1** - a refused switch or rule file, rule-file errors, a save that failed, a wildcard
> that matched no files, a test case that failed, or, when you asked for the included files to
> be read (`--thorough`, `--root=`, or a `THOROUGH` line in the rule file), an included file
> that could not be found (the tool then knows only part of your program, so rules that check
> types may have missed places), or, with `--generated` or `--txa=`, a file that was refused or a `.txa` written
> without the changes of one of the files - so a batch file can test `ERRORLEVEL` instead of reading the
> report. In an ordinary run a missing header is only a note in the report.
> A run that worked exits **2** when a check found something and you asked for that: with `--fail-on=bug`, a
> `#Possible bug:`, a `#Possible leak:` or an `IF` marked `#Possible bug - always true:` or `never true:`; with `--fail-on=note`, any check's comment. A finding whose comment
> is already in the file from an earlier run counts too. Without the switch no run exits 2. A run that failed
> exits 1 whatever the checks found.

> **Line endings:** output is always **CRLF**. A file VitTransform does not change is not
> rewritten at all, so it keeps whatever it had; a file it *does* change comes back CRLF even
> if it arrived LF-only. Nothing is lost by that: a file with LF-only line endings is not valid
> Clarion source, so giving it back with CRLF endings is more useful than faithfully reproducing
> something the compiler would reject.

Example - apply rules from `myrules.txt` to every `.clw` in `src\`, writing results to `out\`:

```
VitTransform myrules.txt src\*.clw out
```

**A file of test cases.** A file whose first line - not counting blank lines and lines that
start with `!` or `|` - starts with `=== case` is read as a set of test cases, not as a rule
file. Each case is a few rules, a piece of code, and what that code should become:

```
=== case drop-the-default-start
--- rules
METAVARS
st              StringTheory
w               EXPR
st.findChar(w, 1)   ==>  st.findChar(w)
--- input
st    StringTheory
p     LONG
  code
  p = st.findChar('=', 1)
--- output
st    StringTheory
p     LONG
  code
  p = st.findChar('=')
```

A case uses only the rules in its own `--- rules` block, not `vitrules.txt`. Each rule is tried
once, in order, on the `--- input` code - built-in transforms do not run - and the result is
compared, line by line, with the `--- output` block; spaces at the end of a line do not count.
A case may also have a `--- select` block, whose lines `style <name>`, `group <name>` and
`nogroup <name>` choose what runs, as the switches do; a `--- userrules` block, loaded on top of its
`--- rules` block the way `--userrules=` is loaded on top of `vitrules.txt`; and a line `--- width <n>`, the line
width for that case. The next `=== case` line starts the next case.

The results go beside the test file: `PASS <name>` or `FAIL <name>` for each case - a failure
shows the expected and the actual code - and a last line with the totals,
`cases: 9  pass: 9  fail: 0`. The run exits **1** if any case fails.

## A.1 Running it from the Clarion IDE

You can run the possible-bug checks on the file you are editing without leaving the Clarion IDE. You add a small
batch file to the IDE's **Tools** menu once; after that, one click checks the file and opens the report in
Notepad. Your file is not changed: what the run writes goes to a folder of its own in your Windows temp folder.

**1. Make the batch file.** Save these lines as `vt-ide.bat` in your VitTransform folder, and change the `VT=`
line to the folder VitTransform is in.

```bat
@echo off
rem vt-ide.bat - the possible-bug checks on one file, and the report in Notepad
rem Use: vt-ide.bat "C:\MyApp\Invoice.clw"
setlocal
set "VT=C:\Tools\VitTransform"
set "WORK=%TEMP%\vt-ide"
if not exist "%WORK%\out" md "%WORK%\out"
cd /d "%WORK%"
del /q "vitrules.txt on *" vt-batch.log >nul 2>&1
del /q "%WORK%\out\*" >nul 2>&1
copy /y "%VT%\vitrules.txt" vitrules.txt >nul
"%VT%\VitTransform.exe" --batch --style=lint vitrules.txt "%~1" out
for %%r in ("vitrules.txt on *.report.txt") do start "" notepad "%%~r"
if exist vt-batch.log start "" notepad vt-batch.log
```

It copies `vitrules.txt` into that temp folder because the report is written beside the rule file, and so
the folder holds only the last run's report. `--style=lint` runs the possible-bug checks and changes nothing
else. If the run could not start - a file that is not there, say - `vt-batch.log` says why, and opens beside the report.

**2. Add it to the Tools menu.** In the IDE choose **Tools > Options**, then **Tools > External Tools** in the
list on the left, and press **Add**. Fill in:

| Box | What to type |
|---|---|
| Title | `VitTransform - check this file` |
| Command | `C:\Tools\VitTransform\vt-ide.bat` |
| Arguments | `"${ItemPath}"` |
| Working directory | `${ItemDir}` |

Press **OK**. The new line is now on the **Tools** menu. `${ItemPath}` is the IDE's name for the full path of the
file you are editing, and `${ItemDir}` for its folder; the **>** button beside each box lists the other names
the IDE offers.

**3. Use it.** Save the file you are editing first - the check reads the file as it is on disk - then choose
**Tools > VitTransform - check this file**. The report opens with each finding and the line number in your file.
A copy of the file with each finding written as a comment above its line is in `%TEMP%\vt-ide\out`.

**4. VitStyle too, if you like.** Go back to **External Tools**, press **Add** again, and fill in:

| Box | What to type |
|---|---|
| Title | `VitStyle - open this file` |
| Command | `C:\Tools\VitTransform\VitStyle.exe` |
| Arguments | `"C:\Tools\VitTransform\vitrules.txt" "${ItemPath}"` |
| Working directory | `${ItemDir}` |

The **Arguments** box holds two things on one line, with a space between them: the rule file, then the file you are
editing. Type both, with the quotes.

Press **OK**. **Tools > VitStyle - open this file** opens VitStyle with the file you are editing, and you can try the
rules on it there.

---

# Appendix B: Every switch

A switch name can be typed in any case: `--BATCH` and `--batch` are the same switch. What comes after the `=`
keeps its case.

The switches that name the output files are in [B.1](#b1-naming-the-output-files), and those that read the included
files - `--thorough`, `--nothorough`, `--root=`, `--red=`, `--define=` and `--config=` - in
[B.3](#b3-thorough-mode-cross-file-type-resolution).

A switch that takes one value, such as `--width=`, can be given more than once: the last one given is used, and
the report says so. The switches that build a list - `--group=`, `--nogroup=`, `--define=`, `--xref=`, `--fix=` and
the keyword lists such as `--kwupper=` - keep every value instead.

| Switch | Effect |
|---|---|
| `--summary` | Show the end-of-run message box. **Off by default**, so a batch of runs goes straight through without anyone clicking OK - every number in that box is in the report file anyway. The box still opens when the run fails - a save that failed, a source that was never read, or an include that was not found when you asked for the included files to be read (`--thorough`, `--root=` or a `THOROUGH` line). In a `.bat`, add `--batch` and those go to `vt-batch.log` instead. |
| `--dry-run` | Analyse and write the report (and the rule file's parsed form, the `.ir.txt`), but write no code. |
| `--xref` | Write a cross-reference beside the report: where each variable, field, procedure and routine is declared, and every line that uses it. See [A cross-reference](#8-a-cross-reference-where-each-name-is-declared-and-used). |
| `--xref=csv,html,vars,procs` | The cross-reference as rows for a spreadsheet (`csv`), as linked pages in a folder `explorer` (`html`), or of the variables and fields only (`vars`) or the procedures and routines only (`procs`). Give one word or several, with commas between; `vars` and `procs` together list everything. |
| `--xref-tabs=2` | The tab width the pages of `--xref=html` start with: `2`, `3`, `4` or `8`. Without it, `8`. The **Tabs** list on each page changes it. |
| `--metrics` | Write, beside the report, each procedure's lines, paths (how many ways through it), deepest nesting and routines, the most tangled first. `--metrics=csv` writes the rows for a spreadsheet. |
| `--calls` | Write, beside the report, what each procedure calls and what calls it. `--calls=dot` writes it as a Graphviz graph. |
| `--files` | Write, beside the report, every place each `FILE` is opened, closed, read and written, and where its fields are read and set, with the line and the procedure. `--files=csv` writes the rows for a spreadsheet. |
| `--unused` | Write, beside the report, the procedures and methods nothing calls, the routines nothing `DO`es, and the global data nothing uses. Name every file of the program in the run. |
| `--fail-on=bug` | End the run with ERRORLEVEL 2 when a check found a possible bug or a possible leak; `--fail-on=note` when any check found something. A finding whose comment is already in the file counts too. |
| `--baseline=<file>` | Write every finding to the file the first time; on later runs, leave out the findings it holds, so only new ones are written. |
| `--sarif` | Write every finding as a SARIF file beside the report, for code-scanning tools. |
| `--history=<file>` | Add this run's numbers to the end of a CSV file, one line each: the files read and changed, the changes, the findings of each kind and of each check, with the date and time. The first run begins the file with a line of column names; the lines already in it are never changed. See [Possible bugs are pointed out](#6-possible-bugs-are-pointed-out). |
| `--history-wide=<file>` | The same numbers as `--history=`, as one line for each run with a column for each count and each check. A check found for the first time gets a column at the end, and the lines already in the file get 0 in it. See [Possible bugs are pointed out](#6-possible-bugs-are-pointed-out). |
| `--fix=lint-padded-string,lint-picture-width` | Write the fix instead of the comment, for the checks that have one certain fix. |
| `--doc` | Write a Markdown reference beside the report: each procedure's header line and the comment above it. |
| `--copies` | Write every run of 10 or more statements that appears twice or more, however it is laid out, and each copy with a statement or two - or one line - different in the middle, naming the place that is not like the others. `--copies=<n>` sets the shortest run, 3 or more; `--copies=names` lists the copies with other names as well; `--copies=suggest` writes under each copy the procedure it could become. The words go together with commas: `--copies=names,suggest,6`. |
| `--copies-of=<file>,<from>,<to>` | Write where else the statements of lines `<from>` to `<to>` of a file of the run appear, in the `.copies.txt` beside the report. |
| `--compare=<folder>` | Write, beside the report, what changed since the version of the files in that folder: each procedure, method and routine added, removed, renamed or changed, with the lines that differ. A change of layout, comments or capital letters alone is not a change. The folder is only read. |
| `--rename=old,new` | Rename one variable, field, procedure, routine or method (`Class.Method,NewName`), its declaration and every use that means it, and nothing else. |
| `--generated` | The `.clw` files were generated from an application with its embed comments on. On its own it reads and checks them and changes nothing - every line counts as generated, and what the checks find goes into the report. With `--txa=` the code in your embeds is changed through the `.txa`. A file with no embed comments is all generated: read, checked, not changed. See [Generated code with its `.txa`](#generated-code-with-its-txa---fix-only-your-embeds). |
| `--txa=<file>` | The `.txa` the `.clw` files were generated from (it implies `--generated`): each block of embed code in it is found in the `.clw`, and what changes there is written back into it. The `.txa` goes to `<outdir>`, and the `.clw` files are not written. A `.clw` that does not hold the `.txa`'s embed code as it is there is refused. See [Generated code with its `.txa`](#generated-code-with-its-txa---fix-only-your-embeds). |
| `--nobanner` | Leave out the `! Processed by VitTransform ...` line that every output file otherwise starts with. |
| `--in-place` | Overwrite the source files (only needed when you give no `<outdir>`). Before overwriting a changed file, its original is saved alongside as a timestamped `.bak` (e.g. `Foo on 20260714 at 14302547.clw.bak`), so nothing is ever lost. If the backup can't be written, that file is left untouched. Give either `--in-place` or an `<outdir>`, not both: together they name two places for the result, and the run is refused. |
| `--verbose` | Detailed per-rule, per-file logging. |
| `--timing` | Extra report lines per file saying where the run spent its time. First a summary: the rule scans, the built-in passes, and the bookkeeping inside them (the rebuilds of the word index, the line renumbers, the symbol-table rebuilds, the full re-lexes), each in seconds with a count. Then one line per built-in transform that ran, slowest first, and the ten slowest rules, each with its seconds, how many times it ran and how many changes it made. For finding out what is slow; it changes nothing in the output. |
| `--postcheck` | A self-check for people working on VitTransform itself. It makes the run slower and never changes the output; it adds one line to the report with the result. Leave it off. |
| `--dispatch=<word>` | How the rules walk a file. `classic` (the **default**): each rule walks the whole file in its turn, every pass. `grouped`: rules that look for the same word walk the file together, and a rule is not walked again until the file has changed. The result is the same either way, byte for byte; `grouped` saves some of the time a large file spends in rule scans. |
| `--colseq=<word>` | The order your program compares text in. `standard` (the **default**): the plain order of the character codes, which is what a Clarion program uses unless it says otherwise. `custom`: your program sets its own order, with `CLACOLSEQ` in its `.ENV` file or with `LOCALE()`. In such an order two different characters can count as the same, and `'A' to 'Z'` can take in the small letters too. So with `custom` a `CASE` on one character is left as it is: `of 'A'` does not become `of 65`, and `of 'A' to 'Z'` does not become `of 65 to 90`. The report names each `CASE` it left. Use `custom` only if your program changes the order. |
| `--loose` | Skip the type check - apply rules that normally need a known type to any object. For comparison or diagnosis only. |
| `--only=<name-or-id>` | Run only one rule, given either its `NAME(x)` if it has one or its id. A rule's id is its **line number in the rule file**, so open the file at that line to see which rule you are naming. **Prefer the name in anything you save**, because ids move when lines are added above them and a name does not. Whichever you give, the run prints the rule it resolved to, so a stale id shows itself instead of quietly selecting a different rule. The other rules and built-ins are left out too. Two layout tidy-ups still run, as on every run: trailing spaces and tabs are removed from the ends of lines, and over-long lines are split unless you add `--width=0`. Comments, `CASE` labels and declaration types are lined up by the `AlignComments` line of the rule file, so they are lined up only with `--only=AlignComments`. A `BUILTIN` line's id is also its line number, so `--only=<its line>` runs just that builtin - that is how you try one analysis on its own. |
| `--skip=<name-or-id>` | Skip one rule. Takes a name or an id, exactly as above. Do not name the rule `--only=` names: together they would run nothing, and the run is refused. |
| `--passes=<n>` | Cap the number of passes (see *Pass / fixpoint* in [A few terms](#a-few-terms-in-plain-english) above). **Default 20.** |
| `--receiver=<mode>` | What to do when a built-in cannot identify a receiver: `assume` rewrites it as a StringTheory, `check` refuses it when another use of the same object is a method or a field StringTheory does not have (**default**), `strict` refuses it unless the tool can be sure what it is. See [D.4](#d4---receiver---when-the-tool-cannot-tell-what-an-object-is). |
| `--width=<n>` | The longest line to allow before VitTransform splits it. **Default 240.** Use `--width=120` to set your own, or **`--width=0` to switch line splitting off completely**. Minimum 40. It splits code only. Where a comment sits is `--cmtlimit`'s business, and a long comment is `--cmtwrap`'s. |
| `--cmtgap=<n>` | How many spaces to leave between a line of code and the comment that follows it. **Default 1**, and it must be at least 1. |
| `--cmtlimit=<n>` | **How far right the comment column may go.** In each block (one PROCEDURE, ROUTINE or CODE line to the next) the comments share one column, set by the widest line that still ends before this number. A line whose code runs past it keeps its comment at its own end, so it never pushes the others out. **90 if not given**, and 0 also means 90. |
| `--cmtslack=<n>` | Only matters in a block where every line runs past the limit: the column is then set by the widest line within `n` of the narrowest. **60 if not given**, and 0 also means 60. You will probably never need it. |
| `--cmtoutlier=<n>` | **Stops one very wide line dragging a whole block's comments out to meet it.** A line whose code ends more than `n` past the middle of its block keeps its comment at its own end, and the other lines keep the column they had. Measured against the *middle* rather than the next line down, so two wide lines cannot shield each other. **Off unless you give it a number**, and 0 turns it off. Try 20. |
| `--decloutlier=<n>` | The same idea for a run of declarations, where what lines up is the TYPE column and what is measured is the NAME. A label more than `n` past the middle name of its block keeps the gap you wrote it with, instead of pushing every type out to clear it. A name is a different measure from a line of code, so it has its own number. **Off unless you give it a number**, and 0 turns it off. Try 20. |
| `--cmtbar=<word>` | **On a line that carries BOTH a continuation bar and a comment, which of the two lines up with the column.** `bar` (the default) puts the `\|` in the column and the comment after it. `comment` puts the `!` in the column and the `\|` in front of it, so a lone comment and a commented bar start in the same place. A run of bars moves together: the whole run steps back by its widest gap, so bars that carry a comment and bars that do not stay in one column. With `bar`, when several lines of one wrapped statement have a comment after the bar, those comments line up with each other, as close to the bars as the closest of them already is - but never closer than the comment gap. |
| `--cmtwrap=<n>` | **No line with a trailing comment is left wider than `n`.** A long comment is split onto continuation rows in the same column, two characters further in, in pieces of about the same length, the first a little longer. Short pieces are joined back together. A row that is a bullet, a number, a `name = value` item or a blank `!` is left alone. Running it twice changes nothing. Off until you give it a number; try 225. The comment on a debug line (a `?` in column 1) is left as it is. |
| `--cmtsplit=<n>` | **Like `--cmtwrap=`, except it only ever cuts.** A comment that would make its line wider than `n` is split onto continuation rows, and short rows are left exactly as they were written instead of being joined back together. Use it when you want long comments brought under control but your own line breaks kept. The comment on a debug line (a `?` in column 1) is left as it is. Give this or `--cmtwrap=`, not both. |
| `--cmtreach=<n>` | **How much a line with no comment of its own may widen the shared column.** The comments in a block line up together; a line that carries no comment still has a say if its code ends within `n` characters of that column, so one slightly longer line among them nudges the comments right rather than being ignored. Code that ends further out than that is left out of the reckoning and keeps its own length. The same number decides when a wrapped line that has no `AND` or `OR` of its own joins the others. **Default 3.** |
| `--contindent=bracket\|indent` | **Where a line the tool breaks picks up again.** `bracket` (the default): under the first argument, one past the bracket the break happened inside, so wrapped arguments line up with each other. `indent`: the line's own indent plus two. The bracket choice is made once for the whole statement: every continuation goes under the bracket when they all fit there, each line as long as it can be, and when one of them would not fit - an argument wider than the room under the bracket, or a bracket that opens far to the right - the whole statement uses the indent instead, so a statement never comes back with its continuations in two columns. Lines you wrapped yourself are not touched either way: the tool joins the continuations you already placed. |
| `--cmtinner=<n>` | **How far the column may move right to clear a line with no comment that sits BETWEEN two commented lines.** 12 by default. Those lines are inside the column the comments share, so a column that lands left of one of them is a stagger rather than alignment. `--cmtreach` still governs a line at the edge of the group, and stays at 3. Set `--cmtinner=0` to leave the middle lines out of it. |
| `--cmtkeep=off\|aligned` | **Whether comments that already line up are left alone.** `aligned` (the default): a group of neighbouring comments that is ALREADY in one column, and whose column still leaves room for every line of code under it, is left exactly as you wrote it - so the tool only tidies comments that are actually ragged. `off`: every comment is put where the code says, whether or not it was tidy to begin with. A group is comments close to one another - the same nearness `--cmtrun` sets - so a tidy block is kept even when another block further down the same procedure is ragged. It takes two or more comments to count as lined up, and a group holding a `\|` continuation is not covered, since those follow the bars. |
| `--cmtfloor=near\|commented\|all` | **Whether lines that have no comment help decide where the comment column goes.** `near` (the default): only a line sitting directly beside a commented one, and then only within `--cmtreach`. `commented`: never - only lines that actually carry a comment count. `all`: every line in the block counts, so the column clears the widest code there is. The last line of a wrapped statement always counts, whichever you pick. |
| `--cmtop=code\|bar` | **Where the `AND`, `OR` or `&` at the end of a wrapped line sits.** `code` (the default): they line up with each other, two spaces past the widest piece of code in the group, making a column of their own. `bar`: each one ends one space before its `\|`, so they line up against the bars instead. |
| `--cmtend=take\|count` | **Whether a comment on an `END` helps decide the column.** `take` (the default): the comment moves to the column the other lines settled on, but the short `END` line itself does not drag that column left. `count`: it counts like any other line - and because `END` lines are short, that can pull a block's comments in a long way. |
| `--cmtcont=indent\|none` | **What an indented comment line means.** When a line is nothing but a comment and its text is indented after the `!`, `indent` (the default) reads it as more of the comment above, so the two stay together. `none` reads it as a comment in its own right. |
| `--cmtrun=<n>` | **How far up the file a group of comments looks for a column to come back to.** When a group of comments starts, the tool looks up to `n` lines above it for comments whose column it should rejoin; anything further up is not looked at. The same distance decides when comments that already line up count as one group for `--cmtkeep=aligned`: a gap of more than `n` lines starts a new group. It does not split a procedure's comments apart - the comments from one `PROCEDURE`, `ROUTINE` or `CODE` line to the next are aligned together however far apart they are. `--cmtrun=0` means no looking back at all. **Default 10.** |
| `--kwupper=A,B,C` | With a keyword-case group on: the keywords listed here stay UPPER whatever the style, for the shop that capitalises keywords but wants `IF`, `OR`, `AND`, `ELSE`, `CASE`, `OF` and `OROF` to stand out. `--kwlower=` and `--kwcapitalise=` (or `--kwcapitalize=`, or `--kwtitle=`) do the same for the other two cases. Repeat the switch as often as you like, and separate the words with commas. Spaces work too, but only inside quotation marks - `--kwupper="IF, OR, AND"` - because the command line itself is split on spaces, so an unquoted word after a comma arrives as an argument of its own. |
| `--userrules=<file>` | Load your own extra rule file on top of `vitrules.txt`. Its **groups** arrive **off** - select them with `--group=` - so loading a file can never change a run on its own. An **ungrouped** line in that file (a plain rule, or a `BUILTIN`) is active immediately. Your file **inherits** the shipped file's metavars and typesets, so do not redeclare them - a `METAVARS` block naming `st` again is an error, not an override. Ids in a user file are offset by 500000, so `--only=` on one of your own rules takes `500000 + <its line number>`. |
| `--style=` `--stylefile=` `--group=` `--nogroup=` | Selection - see [Choosing what runs](#choosing-what-runs-groups-choices-styles) above. |
| `--stversion=<n>` | The StringTheory version your code is built with, when it is older than 3.90 - see [Install](#install). |
| `--batch` | **Unattended mode.** No modal boxes - anything that would have been one is appended to `vt-batch.log` instead - and `--thorough` takes the newest Clarion rather than asking. Full description in the table under *Choosing what runs* above. |
| `--dumptokens` | **For fault-finding.** Writes the file as the tool read it, with its includes, to `<file>.tokens.txt`, and reports any block it found opened but not closed, closed but never opened, or opened inside brackets. Needs the included files read - an ordinary run reads them when it finds Clarion; otherwise add `--thorough` or `--root=<dir>`. See [Switches for fault-finding](#switches-for-fault-finding). |
| `--acdiag` | **For fault-finding.** Writes a log saying why each comment was left in the column it is in. See [Switches for fault-finding](#switches-for-fault-finding). |
| `--ignoremarks` | **Use with care.** Stops the tool guarding a StringTheory's base64 and encoding markings, so more code is changed. Read the full warning under *Choosing what runs* above before you use it. |

## B.1 Naming the output files

By default the output keeps the source's name (`src\Foo.clw` -> `out\Foo.clw`). To keep several runs side by
side, insert a suffix before the extension:

| Switch | Effect |
|---|---|
| `--outsuffix=<text>` | Insert `<text>` before the extension, e.g. `--outsuffix=Width2` -> `FooWidth2.clw`. When the copies go into the same folder as the originals, a copy must not take the name of a file already there: if `Order.clw` would be written as an existing `OrderOld.clw`, the run stops before writing anything and names each clash. |
| `--outstamp` | Append ` on yyyymmdd at hhmmssth` (date + time to hundredths), e.g. `Foo on 20260714 at 14302547.clw`. |

They combine, and the timestamp is computed once per run so every file in a batch shares it.

## B.2 Overloaded methods

Clarion lets a class declare the same method name more than once, and the forms often
differ in what they return - one builds and returns a value, another fills something you
pass in:

```clarion
GetTok   Procedure(LONG pTokNumber),STRING,proc,virtual
GetTok   Procedure(LONG pTokNumber, StringTheory pStrBefore, StringTheory pTok),virtual
```

What a method returns depends on **which form** was called, not on the name alone, so
VitTransform works out which form a call uses from the **number of arguments** it passes.
`GetTok(n)` passes one argument and only the first form can take it, so its result is a
`STRING`; `GetTok(n, a, b)` passes three and returns nothing. Defaults and `<omittable>`
parameters are counted properly - a form declared `(LONG pStart=1, LONG pEnd=0, <STRING pFormat>)`
accepts anywhere from **zero to three** arguments.

Where the count alone cannot decide - two forms that both accept it and disagree about what
they return - the **types of the arguments** decide. The parameter types of every prototype
are recorded position by position, and each argument whose type the tool can work out is
tested against its own position:

```clarion
JoinToks Procedure(LONG pStart=1, LONG pEnd=0, <STRING pFormat>),STRING     ! 0 to 3 args
JoinToks Procedure(StringTheory st, LONG pStart=1, LONG pEnd=0, <STRING>)   ! 1 to 4 args
```

Both accept three arguments, so `JoinToks(st, 1, 0)` is settled by `st` being a
StringTheory - it selects the second form, which returns nothing. `JoinToks(1, 5)` selects
the first, which returns a `STRING`. The test is not limited to the first position: a call
that is undecided at argument one can be settled by any later argument whose type the tool
knows.

VitTransform rules a form out **only when it is sure**: from an argument whose type it has
worked out, or from a literal, which cannot be an object. An argument it cannot type - a name
it could not find, or an expression like `a + b` - rules nothing out, and the call stays
undecided. A name the tool could not find might be the object, and ruling that form out on a
guess could pick the form that returns a string and rewrite a call that never returns one.

When nothing settles it, the call's type stays unknown and rules that need it do not fire on
it. A missed rewrite is a small cost; a wrong one changes your code.

## B.3 Thorough mode (cross-file type resolution)

By default, when a Clarion install can be found, VitTransform reads the **included headers** as well as the file
it is transforming, so a receiver whose type is declared in one (e.g. `self.buffer`, where `buffer &StringTheory`
lives in a `.inc`) is known too. The report's first lines say so:

```
[includes read: Clarion11 (C:) found at C:\Clarion11 - --nothorough turns this off]
[include expansion ON  root=C:\Clarion11  red=Clarion110.red  version=110  config=Release]
```

A header it cannot find is noted in the report and the run carries on. A header that the data `INCLUDE`s may
declare a procedure of the same name as one of yours, which a call may reach, so where such a header cannot be
found, the tool does not rely on what your procedure does with what it is handed when it changes code around a
call of it.
With no Clarion installed, the tool works
from the declarations in the file alone. The switches below make the reading strict, point it somewhere else, or
turn it off:

| Switch | Effect |
|---|---|
| `--thorough` | Turn on thorough mode and **find your Clarion install automatically** - first from the Windows uninstall registry, then by probing `<drive>:\Clarion*` (covers installs copied over from a backup, which never registered). One install found: used silently. Several: you pick from a dialog (so unattended batch runs should use `--root` instead). A header it cannot find is then an error, and the run exits 1. |
| `--nothorough` | The explicit **no**. Turns include expansion off for this run, and beats both a `THOROUGH` directive in the rule file and an explicit `--root=` - it is the escape hatch, so nothing outranks it. With the includes not read, a file whose data or `MAP` `INCLUDE`s a file of your own - in a `MEMBER` module, the program module's too - may give the program a procedure of its own named `Val`, `Size` or `Chr`, so those three are not taken for Clarion's own there, and the changes that rely on what Clarion's would do are not made. Such a file may also hold a second prototype of one of your procedures, so changes that rely on there being only one are not made either. A generated module's own `MAP` file, such as `MyApp001.inc`, is a file of your own. `StringTheory.inc` and Clarion's own headers do not count: the ABC library's files whose names start with `AB` and end in `.inc`, `EQUATES.CLW`, `KEYCODES.CLW`, `ERRORS.CLW`, `PROPERTY.CLW`, `PRNPROP.CLW`, `TPLEQU.CLW`, `RESDEF.CLW`, `WINEQU.CLW`, `CWUTIL.INC`, `CWSYNCHC.INC` and `CWSYNCHM.INC`, in whatever folder the `INCLUDE` names. |
| `--root=<dir>` | Your Clarion install directory (e.g. `c:\Clarion11`). Providing this also turns on thorough mode, and always overrides `--thorough` discovery. |
| `--red=<file>` | The `.red` redirection file. Default: the newest `Clarion*.red` in the working directory, otherwise the newest in `<root>\bin` (its normal home). Newest means the highest version number in the name, so `Clarion120.red` is picked before `Clarion90.red`. The report header names the file used and the version it gives. A redirection file may chain to another with `{include %REDDIR%\other.red}`, as Clarion's own do: `%REDDIR%` is the directory of the file being read. A file in the chain that cannot be opened is reported. A file that is there but empty simply has no entries, and is not reported; nor is an empty include file. |
| `--define=<flags>` | Extra Clarion project flags for the `OMIT`/`COMPILE` reading done when the included files are read, comma-separated, each `NAME` or `NAME=value` (repeats add). A value is a number, or `on` for 1 or `off` for 0. `true` counts as 0, as it does in the compiler. Any other word is read as the name of an equate and counts as 0 when there is none, and the report says so. You can also copy the flags from a project file, where semicolons separate them; put the whole switch in quotes then: `"--define=_A_=>0;_B_=>1"`. The version flags `_C110_`, `_C60_` and the like are already seeded from the `.red` file's version, cumulatively; `_CWVER_` is the version as one number, 11000 for Clarion 11; `_WIDTH32_` is 1 from Clarion 6 on, which builds 32-bit only. Use this for the ones a `.red` cannot tell, such as `_Unicode_` or `_ABCDllMode_`, which read as 0 without it. A flag named here wins over one the tool sets, so `--define=_WIDTH32_=0` turns that one off. |
| `--config=<name>` | Build configuration macro (default `Release`). |

```
VitTransform myrules.txt src\MyClass.clw out --thorough
VitTransform myrules.txt src\MyClass.clw out --root=c:\Clarion11
```

**It does more than identify objects.** Reading the included files also fills in the list of which
names are classes, and two more things depend on that:

- **Picking between overloads.** Where several methods share a name, VitTransform chooses by argument
  count and then by the type of each argument it can work out. One of those tests is *a numeric or
  quoted literal cannot be a class instance*, which needs to know whether a parameter's declared type
  **is** a class. Without the included files that list holds only the classes declared in the file
  itself, so that test cannot rule anything out and a call that could have been decided is left alone.
- **Return types.** What a method returns comes from the same list, so a rule that needs "this call
  returns a STRING" is more often satisfied.

So reading the included files does not only identify *more objects*; it also lets rules fire on
calls that would otherwise be left alone. If a rule you expected to fire did not, look at the
report's first lines: if the included files were not read, `--root=<dir>` points the tool at your
Clarion, and `--thorough` makes a header it cannot find an error.

When it reads the included files, the tool also sets Clarion's own project flags, so `OMIT` and `COMPILE` regions come out
the way the compiler builds them. The version flags come from the `.red` file: `Clarion110.red` sets `_C110_`
and every earlier `_Cnn_` to 1, and leaves `_C111_` at 0, since 11.1 is later than 11.0. Anything you name on
`--define=` is set as well, and wins over a flag the tool sets. `_WIDTH32_` is 1, as Clarion 6 and later build
32-bit only. A flag a `.red` cannot know, such as `_Unicode_` or `_ABCDllMode_`, reads as 0 unless you
`--define=` it. The report header shows the version, for example `red=Clarion110.red  version=110`.
A project `.red` with no number in its name takes the version of the Clarion `.red` it chains to.
When no Clarion `.red` file is found, the version is taken from the name of the folder `--root=` gives -
`C:\Clarion10` is version 10 - and the report says so.
The included files are read as that one build: what an `OMIT` or `COMPILE` region leaves out of it is not read,
and a flag that neither the tool nor `--define=` sets counts as 0.
A condition may compare with `=`, `<>`, `<`, `>`, `<=` or `>=`, as the compiler does - `COMPILE('***', Ver >= 2)` -
and two numbers compare as numbers, anything else as text. A number may be written in hex, `10h`, or be an equate
that is a sum of numbers.
A condition that is only a name is on when its value is 1, as in the compiler: `COMPILE('***', Ver)` is off when
`Ver` is 2. To test for 2, write `Ver = 2`.
A condition may name an equate whose value is another name - `Demo EQUATE(False)` - and it is read
through that name, and through the next if that is a name too. `TRUE` reads 1; `FALSE`, and a name
nothing defines, read 0. A TAB in a condition counts as a space, an end marker that starts or ends
with a space ends its region where the compiler ends it, and an `INCLUDE`, `OMIT` or `COMPILE`
written after a `;` is read as a directive. Two quotes together in an end marker stand for one, as
they do in any literal: `OMIT('It''s over')` ends at the first line that holds `It's over`.

> **One limit worth knowing:** your **included** declarations are read once, at the
> start of each file, and decisions about types for the rest of that file use that picture. A rule set
> that *rewrites declarations in an include* - retypes a field, renames a class or a prototype -
> therefore doesn't mix with reading the included files in a single run: later rules would still see the old
> types. The supported shape is two runs - the declaration pass first, then everything else
> against the updated files.

---

# Appendix C: Built-in transforms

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
| `Reindent` | Re-indents block structure. A column-1 label is never moved, and neither is a column-1 `?` - the debug-only statement marker. | `WIDTH(n)` - spaces per level (default 2). `CASEOF('flush'\|'indent')` - whether `OF` sits level with its `CASE` or one step in (default flush). `CODECOL(n)` - also re-base each procedure body to column `n`, anchored on `CODE`; without it the existing base indent is kept (see [Tidy up layout](#5-tidy-up-layout-opt-in-cosmetic-formatting) above). |
| `KeywordCase` | Makes keyword case consistent. | `STYLE('lower'\|'upper'\|'capitalise')`, default lower; `UPPER('IF OR AND')`, `LOWER(...)`, `CAPITALISE(...)` exception lists. |
| `BlockEndStyle` | Makes the way blocks are closed consistent, whether the closing `END` or dot stands on its own line or shares one with code - `if x then y.` and `if x then y END` convert both ways. A line with two or more terminators (a stacked `. .`) is left alone; see the note above. | `STYLE('end'\|'period')` - spell `END` out, or use `.` (default `end`; `'dot'` is an alias of `'period'`). |
| `SplitStatements` | One statement per line - splits `;`-joined statements. A trailing `;` is removed rather than split; a `\|` continuation beside a split becomes a `!` comment, keeping its text. On a debug-only line (a `?` in column 1 with a blank after it) each statement gets its own `?`, so a release build still runs none of them. A `?` with a tab after it is a label: the statement split off its line goes after a blank and the same gap, with no `?`. | - |
| `ExpandOneLiners` | `if c then s.` -> the three-line block form. | - |
| `ContOp` | Where the `AND`, `OR` or `&` sits when a condition is carried on to the next line with a `\|`: at the end of the first line, or at the start of the second. Nothing is added or removed - the operator changes sides of the break, and the two spellings mean the same thing to the compiler. An operator is left where it is when a comment sits between it and the bar, when the bar is in column 1 (a commented-out row, not a continuation), or when the operator is inside brackets. The shipped rule files list it four times, once per member of the `contop` choice, so `--group=contop-front` and the others pick the setting - see *Cosmetic choices* under [Choosing what runs](#choosing-what-runs-groups-choices-styles). | `STYLE('keep'\|'end'\|'front'\|'flush')` - `keep` (the default) moves nothing; `end` puts the operator at the end of the first line; `front` at the start of the second; `flush` the same, lined up under the word that opens the statement. |
| `RejoinWrapped` | A statement you wrapped over two lines with a `\|` that would now fit on one is joined back onto one line. It joins only when the result fits the width line splitting breaks at (`--width=`), so the two cannot undo each other. It does not join a pair whose first line carries a comment, or words written after its `\|`, nor one whose second line begins with the debug mark `?`; a comment on the second line stays, at the end of the joined line. A statement wrapped over three or more lines is joined one pair at a time, wherever two lines next to each other fit on one. Off by default: it is the group `cosmetic-rejoin`, and `--group=cosmetic-rejoin` turns it on. | - |
| `AlignComments` | Aligns trailing comments into a column. Runs once at the end, after every rule has finished. **Unlike the rest of this table it is ON by default** - it belongs to the group `cosmetic-aligncomments`, so `--nogroup=cosmetic-aligncomments` turns it off. The switches whose names start `--cmt` tune it, and `--decloutlier=` tunes the declaration alignment that runs with it; all of them are in the switch table in [Appendix B](#appendix-b-every-switch). | - |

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
report: see [What the analyses do differently on a `.txa`](#what-the-analyses-do-differently-on-a-txa).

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
[A StringTheory pool for a busy procedure](#7-a-stringtheory-pool-for-a-busy-procedure).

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

---

# Appendix D: Rule file reference

## D.1 Metavar types

A METAVARS line is **space-separated**: one or more names, then the type as the last word (no commas or
colons). Types are `EXPR` (any single balanced expression), `ARGS` (the contents of an argument list -
zero or more comma-separated arguments), `LITERAL` (a quoted string literal), `CONST` (an integer
literal or something that folds to one), `ANYVAR` (any single identifier, no type check), a Clarion
scalar type (`STRING`, `LONG`, ...), a class name like `StringTheory`, or a **TYPESET** name (below).

**Type sets** - declare a named class of types with `TYPESET`, then use the set name as a metavar type
so one rule covers the whole class:

```
TYPESET INT = BYTE + LONG + ULONG + SHORT + USHORT + INT64 + UINT64 + SIGNED + UNSIGNED
TYPESET NUM = INT + DECIMAL + PDECIMAL + REAL + SREAL + BFLOAT4 + BFLOAT8
TYPESET STR = STRING + CSTRING + PSTRING

METAVARS
n    NUM                        ! matches one identifier declared as ANY numeric type

n = 0  ==>  clear(n)
```

A member may be a simple type keyword or an **earlier set** (`NUM` includes everything in `INT`) - a set
that names another set takes in all of its members, and a set must be declared before it is used. A set
only ever matches a name whose declaration the tool can see: an undeclared name is still refused, like
any other typed placeholder. An unknown word in a set is kept, with a warning in case it is a typo, so
future Clarion types can be added freely.

Two ordering and length rules, both **errors** rather than silent surprises: a metavar
(or ASSUME) name or type longer than **50 characters** is refused, never truncated; and a
metavar must be declared **above** the first rule that uses it - names are looked up in file
order, so a use above its `METAVARS` line would load as a literal, and the loader says so
instead of letting the rule quietly never match.

## D.2 Rule options

Options trail the replacement, in any order:

| Option | Meaning |
|---|---|
| `WHERE <cond>` | The rule fires only if the condition holds (guards below). Several conditions can be ANDed: `WHERE len(lit) = 1 and lit <> ''`. |
| `NOTE('text')` | Appends `! text` as a trailing comment **on the rewritten source line** - an in-code annotation, not just a log entry. A line that already carries a comment keeps it, and the note follows as a second `! text`. Several notes on one line read in the order of the code they belong to. The text may name a metavar, so `NOTE(lit)` writes out whatever `lit` matched, and segments join with `&`: `NOTE('was ' & lit)`. Wrap a metavar in `charname()` to print an unprintable character by name - `NOTE(charname(lit))` writes `! <line feed>` rather than `! '<10>'`, and a character with no special name still prints itself. If the rewritten line ends in a `\|` continuation the note goes after the bar, where Clarion already ignores it. |
| `EXPRSTART` | Refuse the match unless it **starts its own operand** - that is, nothing just in front of it binds to it. Use it, with `EXPREND`, on a rule that replaces a whole comparison. In `if 'x' & st.getValue() = st2.getValue()` the `&` binds more tightly than `=`, so the comparison is really `('x' & st.getValue()) = st2.getValue()` - not the `st.getValue() = st2.getValue()` the pattern sees - and rewriting it would change your program without any error. `EXPRSTART` refuses the match when the thing in front is `& + - * / ^ %`, or another comparison operator (`= <> < > <= >=`) - Clarion does not allow two comparisons in a row, so such a match is not one comparison of its own. After `IF`, `AND`, `OR`, `NOT` or `~`, `RETURN`, a bracket, a comma or at the start of a line, the match stands - `NOT` and `~` are worked out after a comparison, so `~a = b` means `~(a = b)`. |
| `EXPREND` | Refuse the match unless it **is the whole of its operand** - that is, the next thing is not `& + - * / ^ %`. Use it on any rule whose pattern could match the first part of a longer expression: without it, `... = UPPER(clip(w)) & '_X'` would match the `UPPER(clip(w))` part and drop a `clip()` that was doing real work on the concatenation. |
| `INPARENS` | Refuse the match unless it **starts inside a bracket that is still open** in its own statement. What that tells you: an `=` inside brackets is always a COMPARISON, never an assignment - the left side of an assignment closes every bracket it opens before its `=`, so anything inside brackets is an argument, a subscript or a bracketed condition, and Clarion has no way to assign there. It is what lets `w1 = clip(w)` be dropped inside `choose(...)` while the same text as a whole statement is left alone. Pairs naturally with `EXPREND`. |
| `NOTBOOL` | Refuse the match where it stands as a true/false value or is compared: the whole condition of an `IF`, `ELSIF`, `LOOP WHILE` or `UNTIL`, beside `NOT`, `~`, `AND`, `OR` or `XOR`, the first argument of `assert()`, any argument of `choose()`, the value a `CASE` tests or an `OF` gives, the upper end of an `OF ... TO` range, or either side of any compare. It also refuses the match as the whole value stored or returned where the type is kept as given: assigned to an `ANY`, to an untyped `?` parameter, or to a target whose type the tool cannot find (a property, or a variable whose declaration it cannot see), and returned from a procedure that returns `?` or whose prototype it cannot read. And it refuses an argument whose type can change the answer: an argument of a method, of a procedure with more than one prototype or with an untyped `?` parameter in that place, or of a procedure whose prototypes the tool cannot see: the `MAP` takes them from an `INCLUDE` it did not read (with `--nothorough`, or when the file cannot be found), or an `INCLUDE` in the file's data, outside its `MAP`, cannot be found (that file may hold a `MAP` of its own), or the file is a `MEMBER` module, or has no `PROGRAM` or `MEMBER` statement because another file includes it, and the procedure may be declared in a `MAP` the tool does not read. A call to a procedure of the Clarion runtime, such as `message()` or `putini()`, is still rewritten, as long as it has a number of arguments the runtime's own procedure takes. An argument that comes after a property with an index, such as `0{PROP:Width, 1}`, or after an array parameter in the prototype, such as `*LONG[,]`, is matched to its own parameter. Use it on a rule that keeps a value's text but changes its type: `clip(n)` of a number is never blank, so `if clip(n)` is always true while `if n` is a test for zero. And `clip(n) = s` compares text, while `n = s` compares numbers. |
| `ONCE` | Fire at most once **per file**: the first place in the file that can be changed. A place the rule cannot change - for example a statement it would comment out that shares its line with another - is passed over, and the next place is tried. |
| `SKIP` | Disable the rule but keep it in the file. |
| `NAME(x)` | Give the rule a name, so `--only=` and `--skip=` can take the name instead of the id. **Optional** - most rules have none, and a rule without a name is still selected by its id in the usual way. Worth adding to any rule you expect to name in a `.bat`, because an id is a line number and moves when lines are added above it, while a name does not. Names use the same characters as a group name (letters, digits, `_`, `:`, `-`) and must be unique across the rule file - the tool refuses to load one that is used twice, since a name that meant two rules could not select either. Works on a `BUILTIN` line too, where it is written as a parameter: `BUILTIN Reindent, WIDTH(2), NAME(indent-2)`. |

Two **replacement keywords** stand in place of the whole replacement:

| Keyword | Meaning |
|---|---|
| `DELETE` | Delete the matched statement. The leading indent and any trailing comment survive. |
| `COMMENT` | Comment the statement out instead of deleting it, keeping the original text and appending the reason: `! st.crop()  ! crop() with no arguments is a no-op - removed`. Pair it with `NOTE('...')` to give that reason; without one you get `removed by rule <id>`. |

A file-level `NEEDBUILD <n>` line declares the minimum engine build a rule file needs. The
build number is printed at the top of every report, and each shipped rule file carries the
one it needs. An engine older than that refuses to load the file, and says which build it
needs, rather than misread a newer feature. Put it above the rules that need it.

A file-level `DEFAULTSTYLE <name>` line names the style a run with no `--style=` gets -
see [What the StringTheory rule file offers](#what-the-stringtheory-rule-file-offers) above. Shipped rule files only; not valid in
a `--userrules=` file.

**A rule pattern cannot begin with a dotted metavar.** `st._DataEnd` and `st.valuePtr`
are read as single words, so a pattern in which `st` only ever appears with a dot after it
gives the tool nothing to match `st` itself against, and the rule file is refused:

```
ERROR dotted metavar st._DataEnd needs st bound earlier in the pattern
```

`return st.getValue()` is fine because the tool splits a word before a `(`, so `st` stands on
its own there. This is why the `getvalue-form` choice has no member that converts back: the
rule for it cannot be written, not merely has not been.

**Brackets must match up on each side of a rule.** Every `(` and `[` in the pattern needs its own `)`
or `]` in the pattern, and the same goes for the replacement. A pattern that stops inside a call would
match a piece of code that is not a whole expression, and an option word inside an open bracket is not
read as an option - it would be written into your code - so a rule like that is refused when the file
loads, with a message saying which side is wrong.

**A rule has one `==>`.** A line with a second one outside quotes, such as `a ==> b ==> c`, is refused when the
file loads: the second arrow would be written into your code. A `==>` inside quotes is text, as any other.

**A replacement cannot end with one of the option words.** `WHERE`, `NOTE`, `ONCE`, `SKIP`,
`EXPRSTART`, `EXPREND`, `INPARENS`, `NOTBOOL` and `NAME` are ordinary names, and they are read as options wherever they
appear outside brackets - so a replacement whose last word is one of them, such as `x = skip`,
would have the `skip` taken as the SKIP option and the replacement would be cut short to `x =`. A word written
straight after a `?`, such as the field equate `?Skip`, is part of that name and is not read as an option. An
operator in front of the word shows it was meant as a value, and the rule file is refused
instead:

```
ERROR rule option SKIP sits where an OPERAND belongs - the replacement would silently
truncate to "x =". The option words are read as options wherever they appear at bracket
depth 0, so rename the identifier: ...
```

Rename the variable, and the rule says what it looks like it says.

The same goes for a word operator: a replacement that would end in `AND`, `OR`, `XOR` or `NOT` once the
option word is read as an option is refused too. A rule whose pattern ends in the same word is the
exception - it rewrites the start of a longer condition and leaves the rest as it was:
`if st.findChar(lit) and ==> if st.containsByte(val(lit)) and NOTE(charname(lit))`.

A replacement that ends on `THEN` once the option word is read is refused as well: `THEN` must be followed by a
statement, so the rule would write an `IF` with nothing in it. Here too a rule whose pattern ends on `THEN` is the
exception - it rewrites the head of an `IF`, and the statement after the `THEN` stays where it was:
`if st.findChar(lit) then ==> if st.containsByte(val(lit)) then NOTE(charname(lit))`.

A `|` continues a long rule onto the next line.
`ASSUME <name-pattern> <Type>` gives a fallback type for names your declarations don't cover - handy for
naming conventions, e.g. `ASSUME st* StringTheory` treats any name starting with `st` as a StringTheory
when nothing else says otherwise. Such a guess is checked against the code: when the file uses the object
with a method or a field StringTheory does not have - `store.Push(x)` or `store.Depth` - it is not taken for a StringTheory,
and its lines stay as they are. An object used only with names StringTheory has too is taken for one. `--receiver=assume` turns this check off.

**Replacement helpers** (evaluated when the rule fires):

| Helper | Meaning |
|---|---|
| `trimr(lit)` | The matched literal with its trailing spaces removed: if `lit` matched `'abc  '`, `trimr(lit)` writes `'abc'`. Trailing spaces go however they are written - as `<32>`, as the last codes of a group, or with a repeat count: `'ab<32>'` becomes `'ab'`, and `'x<9,32>'` becomes `'x<9>'`. The rest keeps its spelling. **Replacement only** - it edits the literal's real bytes, which matter at runtime. In a `WHERE` you never need it: the guard compare already ignores trailing spaces. |
| `fold(expr)` | Works the arithmetic out in advance: if `w` matched `5`, `fold(w-1)` writes `4`; if it cannot be fully worked out, the expression is written as it is. Only numbers are worked out. A call - `day(today())`, `clock()`, `clip('ab ')` - a quoted literal and a `&` join are written as they stand, never replaced by a value the tool worked out; numbers inside a call's brackets still fold, so `f(2 + 3)` is written `f(5)`. Numbers are added only when they are terms of the same sum, a minus straight after `*`, `/`, `%` or `^` stays with its number, a `%` is not worked out when a `*`, `/` or `%` stands on its left, and a `0` is dropped only where the value stays the same: `n * -1 + 5 - 1` becomes `n * -1 + 4`. |
| `len(lit)` | The literal's character count, written as a number: `'ab'` -> `2`. It understands the `<13>` escape form, so `'<13>'` is 1. |
| `val(lit)` | The byte value of a **one-character** literal: `'='` -> `61`, `'<9>'` -> `9`, `''''` -> `39`. Anything longer keeps the `val(...)` spelling, which is valid Clarion meaning the same thing. |
| `chr(nn)` | The inverse: the literal **source text** for a byte value, `61` -> `'='`, `9` -> `'<9>'`. Note this writes a literal into your source; it does not emit a runtime `chr()` call. |

**WHERE guards:**

| Guard | Meaning |
|---|---|
| `WHERE <mv> = 'x'` / `<> 'x'` | Compare the matched text (case-insensitive unless quoted as a literal). The compare is Clarion's own, so **trailing spaces are ignored** - `= 'x'` also matches `'x  '`, and an all-space literal equals `''` (which is exactly what makes `WHERE lit <> ''` a blank guard). Use `len()` when exactness matters. `fold()` works here too. |
| `WHERE <mv> <> <mv2>` / `= <mv2>` | Compare what two names of the rule matched, as text, ignoring case. `st.append(st2.getValue(),,w)  ==>  st.append(st2,w)  WHERE st2 <> st` leaves the line alone when both names matched the same name. Both names must stand in the pattern, or the rule file is refused when it loads. Two different names can still be one object - a reference to it, a parameter, a field of a queue, or `list[i]` and `list[j]` - and this compare cannot tell that; `isOwnObject` below can. |
| `WHERE len(lit) = 1` | Logical character count of a matched **literal** - `'<13>'` counts as 1, `''''` as 1, `'<13,10>'` as 2. **`len()` only knows the length of a literal.** Against a binding that is not one - a variable, or any expression - there is no length to measure, so `len(x) = 1` cannot pass and `len(x) <> 1` passes for everything. Guard on a LITERAL metavar if you mean to test a length. |
| `WHERE isConst(w)` / `isLiteral(w)` / `isVar(w)` | The match works out to a whole number / is a single quoted literal / is one name whose declaration the tool can see. `isConst` refuses a negative number written as such, so it also means "a constant that is certainly not negative". A call, such as `day(today())`, is not a constant: its value is not known until the program runs. |
| `WHERE isPure(w)` | The match contains no `(` and no `{` **anywhere**. Read that literally: it refuses `y + (3 * z)`, which calls nothing, purely because of the grouping brackets. If what you need is "safe to evaluate twice", `isCallFree` is the test you want; `isPure` is the blunter one. A procedure called by its name alone, with no brackets, is refused too, and so is any name the tool cannot see is data. It sees the declarations in the file itself, not those in an included file, so a name declared only in an included file is refused as well. So is a name declared inside a `COMPILE` or `OMIT` block that the line itself is not in, and a name used in a procedure whose data section includes a file: in some build the name may be a procedure. A parameter passed by value is refused too when its type is a name declared in no file the run read - `Run PROCEDURE(IdxFn pFn)` with `IdxFn` declared in the program module - because a procedure can be passed that way, and `pFn` alone then calls it. A parameter written with no type on the procedure's own line - `Run PROCEDURE(pIn, pFn)` - is refused the same way when its prototype gives it such a type, or is in a file the run did not read. A StringTheory's own `_DataEnd` and `valuePtr` are data whether its include was read or not |
| `WHERE isCallFree(w)` | The match **calls nothing**, so a replacement may evaluate it a different number of times than the pattern did. Grouping brackets are fine - `y + (3 * z)` passes, `f(x)` and `self.M(x)` do not. Nor does a procedure called by its name alone, with no brackets. A `(` counts as a call when a name comes right before it; one after an operator, after a comma, or at the start of the match is grouping. `{` is refused as well, because a property expression may itself be a method call on an OLE or OCX control and nothing in the syntax says which it is. A name the tool cannot see is data is refused as `isPure` refuses it |
| `WHERE isSimple(w)` | The match has no `AND`, `OR`, `XOR`, `NOT` or `~` outside brackets, so its comparison operator is the top of the condition - the check that makes it safe to turn a test around. |
| `WHERE noConcat(w)` | The match has no `&` outside brackets. `&` joins strings and binds more loosely than `+`, `-`, `*` and `/`, so a match holding one, written next to one of those, would be read with another grouping: `a & b - 1` means `a & (b - 1)`. The shipped rules that write the match beside `+` or `-`, or inside `fold()`, use it. |
| `WHERE isWhole(w)` | Every part of the match is a whole number: whole-number literals, and names declared `BYTE`, `SHORT`, `USHORT`, `LONG`, `ULONG`, `INT64`, `UINT64`, `SIGNED` or `UNSIGNED` (or written with a `#` on the end and not declared), joined with `+`, `-`, `*` and `%`, with brackets that group or index. A division, `^`, a number with a decimal point, a quoted literal, a call, a property, or a name of another type or one the tool cannot find the declaration of, fails it. The shipped rules that split a length or a position into two parts use it: a whole-number parameter drops a fraction once for the whole sum, and each part would drop it on its own - with `n = 5`, a `LONG` parameter given `10 - n / 2` receives 7, but given the two parts `10` and `0 - n / 2` it receives 10 and -2, which make 8. |
| `WHERE isBoolExpr(w)` | The exact opposite of `isSimple`: the match **does** have a top-level `AND`/`OR`/`XOR`/`NOT`/`~`, so the match is a *logical* expression and its value is already 1 or 0. Those four bind more loosely than any comparison, so one that is not inside brackets is the top of the expression. Use it where a rewrite is only right on a condition - `choose(a or b, 1, 0)` -> `choose(a or b)` is safe, while the same collapse on a plain value or a sum would hit the *other* form of `CHOOSE`, which picks from a list by number. |
| `WHERE isCaseNeutral(w)` | `upper(match) = lower(match)` - true only when the match holds no letter, so neither case fold can change it. A quoted literal counts by the characters it stands for, so `'<97>'` is the letter `a` and does not pass. A character from 127 up never passes, typed or written as a code: a program's `CLACASE` setting can make any of them a letter. Used to hoist a repeated fold out of a concatenation: `upper(a) & '::' & upper(b)` -> `upper(a & '::' & b)` is safe because `'::'` cannot change when it comes inside the `upper()`. |
| `WHERE isSpaceless(w)` | The match holds no space character anywhere. A quoted literal counts by the characters it stands for, so a single space `' '` does not pass, and neither does a space written as its code, `'<32>'`, or repeated, `' {3}'`. Used where a `clip()` is dropped from the text a search looks in: `instring(lit, clip(w), 1, 1)` -> `instring(lit, w, 1, 1)`. A `clip()` only ever removes trailing spaces, and a search text with no space in it could never have matched inside them, so the answer is the same without the copy. |
| `WHERE isByte(c)` | The match is one integer literal from 0 to 255 - a byte value, so `chr(c)` in the replacement can spell it as a character literal: `'A'` for 65, `'<10>'` for 10, `''''` for 39. |
| `WHERE isOneChar(w)` | The match is certainly one character wide, in one of three ways. **One character picked out:** `s[i]`, with one index and never a range, of a string declared without `DIM` - a variable, or a field such as `Q.name[i]` or `self.q.name[i]`, either of which may also be a reference to a string. **A variable declared `STRING(1)`, or a field of a structure with `PRE()` declared `STRING(1)`** - one character whatever is written to the structure. **A `STRING`, `CSTRING` or `PSTRING` variable that an earlier test shows to be one character long:** `len(x) = 1`, or, for a `STRING` only, `size(x) = 1` (the size of a `CSTRING` or a `PSTRING` counts one byte more than it can hold). When your program has a procedure of its own named `Len` or `Size` - in this file, or in the `MAP` of the program module of a `MEMBER` module - that test calls it and shows nothing, and a call of it in between counts as a call. The test may stand in the same statement joined by `AND`, as the header of the block the statement is in, or as a jump above it in the same branch of the code (`if len(x) <> 1 then cycle.`) - never in the other half of an `IF`, an earlier `CASE` arm or another `EXECUTE` arm. A line that begins with `ELSIF`, `ELSE` or `OF` runs only when the test of its own `IF`, or the arms above it, did not hold, so that test proves nothing there. Nothing in between may change the variable: no assignment, no call that is handed it, no `DO`, and, when the line is inside a loop and the test is outside it, nothing later in the loop either. The condition of a `LOOP WHILE` or `LOOP UNTIL` is read again after every pass, so nothing in the whole loop may change it. The test is taken for a variable only: a reference such as a `&STRING`, and a field of a `GROUP`, `QUEUE` or `RECORD`, are refused (for a reference, see `isNonNull`; a field declared `STRING(1)` needs no test). Used by the `val(x) = n` rules, because `val()` reads the first character only and `x = 'A'` compares the whole string - the two agree only for one character. |
| `WHERE isNonNull(w)` | The match certainly has a first character, so `x[1]` reads what `val(x)` reads. A `STRING` variable always does - Clarion has no empty string - so it qualifies as it stands. A `CSTRING` qualifies only when the byte the rule's `isByte()` names is neither 0 nor 32: an empty `CSTRING` gives `val()` a blank, 32, while its first byte is its end, 0, so for those two bytes the two tests give different answers; a rule with no `isByte()` does not take a `CSTRING`. A `PSTRING` never qualifies: one that has been emptied still holds its old first character. A reference to a `STRING` or a `CSTRING`, and a field reached through a dot such as `Q.name` (which may be a reference), qualify only when a null test is proved, the same three ways `isOneChar` accepts a length test: `not x &= NULL` in the statement or as the block header, or `if x &= NULL then cycle.` above it in the same branch of the code, with nothing in between that could change the reference. A `CSTRING` reached that way must pass the byte rule as well. Used by the `val(x) = n` rules for their first-character form, `x[1] = 'A'`. |
| `WHERE returnsRef(w)` | The match is inside a procedure or method whose prototype says it returns `*STRING`, a reference to a string. A `RETURN` there must give back a variable or `NULL`, so it cannot use the `choose(...)` form that a procedure returning a value can. Looked up from the prototype in the same file; a `RETURN` inside a `ROUTINE` belongs to the procedure around it. |
| `WHERE returnsValue(w)` | The match is inside a procedure whose prototype the tool has read and that does not return a reference: it returns a value or nothing at all. A procedure prototyped in another file - a MEMBER module's procedures are usually prototyped in the PROGRAM's MAP - does not pass, since one that returns `*STRING` cannot take what such a rule writes. A procedure that returns some other reference, such as `*LONG`, passes neither test, so a rule guarded by either one leaves its code alone. |
| `WHERE isNotNumber(w)` | The match is not a number: not a number written out, and not one name declared as a number. Used on the rules that drop a `clip()` from a compare: `clip()` of a number is text such as `'0'`, never blank, so comparing it with text is not the same as comparing the number. Anything that is not one plain name passes. |
| `WHERE isPlain(st)` | The match is a StringTheory that is a plain local of the code around it: declared in column 1 of that procedure or method, and not a parameter, a reference, `STATIC` or `THREAD`. No method of a class the procedure declares names it, nothing is `INCLUDE`d there, and nothing in the procedure gives it `base64Encode()`, `toUnicode()` or another call that sets its markings, calls `Stream()` on it, takes a reference on it, hands it whole to a procedure, hands its text to a procedure that takes it by address, as in `Keep(st.valuePtr)`, and may keep a reference to it (one whose code is in the same file and only reads or fills the text is fine), or gives it another object's value with `setValue`, `append` or `prepend` (a call that gives back a StringTheory counts as another object). With `--ignoremarks` the markings, and a value given from another object, are not asked about; the rest still holds. The shipped rules that respell `setValue()` as a call that works in place use it: `setValue()` clears an object's base64 and encoding markings, those calls do not, and on a streamed object they change what reaches the file. |
| `WHERE marksSafe(st)` | The same as `isPlain(st)`, except that with `--ignoremarks` (or `ignoremarks=on` in a profile) it holds for any StringTheory, local or not. It is for a change whose only difference from the original is the object's base64 and encoding markings. The shipped rules `st.setValue('')` to `st.free()` and `st.setValue(st.getLine(n))` to `st.setValueFromLine(n)` use it. |
| `WHERE isOwnObject(st)` | The match is one name that holds an object of its own, so no other name in the code can be the same object. It is declared in column 1 as the object itself: not a reference (`&StringTheory`), not `ANY`, not a parameter, not a field of a queue, a group or a class (so not `SELF.st` or `Q.st`), not `EXTERNAL`, and with no `OVER` or `DIM`. A local, a global, and a `STATIC` or `THREAD` object all qualify; a name whose declaration the tool cannot read does not. Two names that both qualify and are written differently are two objects. The shipped rules that turn `st.append(st2.getValue(),, sep)` into `st.append(st2, sep)` ask it of both names, beside `st2 <> st`: when the two are one object, `st.append(st2, sep)` gives wrong text. So a line that appends through a reference, a parameter or a field is left as written. |
| `WHERE isNotRef(w)` | The match is not, on its own, a name that may point at text held somewhere else: not a reference (`&STRING`), not `ANY`, not a parameter passed by address (`*STRING`), and not a name whose declaration the tool cannot see - nor an element or a slice of one. `append()` takes such a name by address and, when it needs more room, frees the object's own text before it copies from the name; if the name points into that text, it copies from freed memory. `appendA()` takes a copy. So the shipped rule that turns `st.appendA(w)` into `st.append(w)` asks it. A variable, a parameter passed by value, a field, a call, a literal and an expression pass. When the match is a list of arguments, only the first is looked at. |
| `WHERE noOwnCall(w)` | The match calls no method of an object that another name of the same rule matched. Written as `st.setValue(st.getValue() & st.replace('a', 'b'))`, the line reads the value first and the call changes it afterwards; as `st.append(st.replace('a', 'b'))` the call runs first and `append()` reads the changed value. So the shipped rules that turn `st.setValue(st.getValue() & w)` into `st.append(w)`, and `st.setValue(w & st.getValue() & w1)` into `st.enclose(w, w1)`, ask it of what follows `st.getValue()`. A call of another object's method, of a procedure or of a runtime function passes. |
| `WHERE noLaterCall(st)` | No call that comes after the match, in the same expression, may change the object `st`. `st.getValue()` takes a copy of the text at once, but `st.valuePtr[1 : st._DataEnd]` is read only after the calls that follow it. So in `x = st.getValue() & Grow(st)`, where `Grow` changes `st`, the two give different text. The shipped rules that write the slice in place of `st.getValue()` ask this, and leave such a line as written. Clarion's own functions, and StringTheory methods that only read, pass. |
| `WHERE isNotBuffer(w)` | The match is not, on its own, the text a StringTheory object holds: not `x.valuePtr`, `x.value` or `x.getValuePtr()`, whole or a slice of it, alone or in brackets. `prepend()` and `append()` take such a value by address, and they move the object's text, or copy it to a larger place and free the old one, before they have read all of the value - so the shipped rules that turn `st.setValue(w & st.getValue())` into `st.prepend(w)`, `st.setValue(st.getValue() & w)` into `st.append(w)` and `st.appendA(w)` into `st.append(w)` ask it of `w`. A value worked out from the text, such as `st.valuePtr[1 : 3] & '-'` or `clip(st.valuePtr[1 : 3])`, passes: it is a copy. When the match is a list of arguments, only the first is looked at. |
| `WHERE isNotUstring(w)` | The match is not, on its own, something that may be a `USTRING`: not a name, a field, an element or a slice declared `USTRING` or `ANY`, not one whose declaration the tool cannot see, and not StringTheory's `toUstring()`, which hands one back - any other call gives a value. It is for the Clarion versions whose `USTRING` makes StringTheory's one-argument `setValue()` take the variable by address, as UTF-16 text, and mark the object UTF-16, where with two arguments, and in `assign()`, it takes the plain text - so the shipped rules that turn `st.setValue(w, st:noClip)` and `st.assign(w)` into `st.setValue(w)` ask it. Literals and expressions such as `x & y` pass. When the match is a list of arguments, only the first is looked at. |

**Multi-statement patterns:** a `;` *inside a pattern* matches a statement boundary (so
`st.prepend(w) ; st.append(w1) ==> st.Enclose(w,w1)` collapses a two-statement pair), and a *trailing* `;`
asserts "end of statement" without consuming it. In a replacement, `;` separates statements. When the match
covered two statements, or stood alone on its line, each replacement statement is written on its own line,
indented like the first, and a trailing comment stays on the first of them. A match that shares its line with
anything else, such as a one-line `IF` around it or a statement after it, keeps its line. A dot that ends a
pattern, or ends the statement before the `;`, is the block terminator, as in `v = upper(w) ; if v = lit then cycle.`,
and matches only a terminator dot in your code. Every other dot in a pattern is member access, as in `st.append(w)`.
A statement that is one arm of an `EXECUTE` is picked by its position, so a rule that would change how many
statements stand there - a `DELETE`, a `COMMENT`, a pattern of two statements, or a replacement of two - leaves
it alone, and the report says so.

A column-1 label in front of a statement - the target of a `GOTO`, as in `Again  st.crop()` - is not part of it.
The statement is matched like any other, and the label stays where it is: a `DELETE` leaves the label on a line
of its own, a `COMMENT` puts the commented statement after it, and a statement moved to a line of its own is
indented to where the first one begins, never into column 1, where it would be a label.

The debug mark, a `?` in column 1 with a blank after it, is not part of the statement either, and stays where it is.
A `DELETE` or a `COMMENT` of the first statement on such a line is not made, because the mark would be left alone
there, and the report says so.

## D.3 A few things worth knowing

- **Every spelling of a comparison matches every other.** Clarion has several ways to write the
  same comparison - `<>`, `~=` and `NOT =` all mean "not equal"; `<=`, `=<`, `~>` and `NOT >` all mean
  "not greater"; `>=`, `=>`, `~<` and `NOT <` all mean "not less" - and the two halves may have spaces
  between them, as in `< >` or `~ =`. A rule written with any one of them matches code written with
  any other, and where a rule does not change a line, the line keeps the spelling you gave it.
- **`&StringTheory` counts as `StringTheory`, and so does a class of your own built on StringTheory that only
  adds methods**, such as `MySt CLASS(StringTheory)` with a `Show` of its own. If the class, or a class it is built
  on, has its own version of any StringTheory method, its objects are left as written, by the rules and by the
  built-in transforms alike: StringTheory's methods call one another, so a replaced one can change what the others
  do. The tool must see the class's declaration and the ones it is built on, in your file or in an included header
  it reads (B.3); a class it cannot see is left alone. `CSTRING` is not `STRING`.
  One exception: a built-in that makes one object stand in for another - `TakeOverValue`, `DropLineBuffer` and
  `MergeDisjointLocals` - needs the two declared as the same type. An object of your own class is never renamed onto a
  plain `StringTheory`, nor a plain one onto it, and the report says which two types stopped it.
- **A BARE `SELF` receiver is excluded from typed rules.** A rule on `st.method(...)` will not fire
  on `self.method(...)` - deliberate caution, since what `SELF` is depends on where the code sits,
  and the tool cannot always be sure. If a rule seems to "miss" those calls, that is why.
- **A receiver reached THROUGH `SELF` is a different case, and it can fire.** `self.buffer.method(...)`
  is not a bare `SELF`: the tool works out what `buffer` was declared as and, if that resolves to
  the metavar's type, the rule fires normally. Only the head of the chain is `SELF`, and resolving
  it is what the class the rule sits in is for. When the declaration lives in an include, reading the included
  files is what makes it resolvable - see [B.3](#b3-thorough-mode-cross-file-type-resolution). If it resolves to nothing, the match
  is skipped, exactly as the next bullet describes.
- **An object the tool cannot identify is left alone, not guessed at - IN A RULE.** If the object
  a typed rule needs cannot be found among the declarations, the match is skipped (use `ASSUME`,
  `--thorough`, or `--loose` to widen).
- **Two procedures may declare the same local, and the tool works out which one you mean.** If
  `PA` and `PB` each declare their own `Line` queue - one holding text, the other numbers - a rule
  on `Line.value` is answered separately in each, from what the code *at that spot* can see: the
  routine first, then the procedure around it, then the file's own module-level declarations. If
  none of those declares the name, there is no single answer and your code is left alone. The
  nearest declaration wins even when a rule cannot use it - a `QUEUE`, `GROUP` or `CLASS` written in
  the procedure, or a parameter written without a type or as an array: it hides any declaration of
  that name further out, as it does for the compiler, so a rule that needs another type leaves the
  code alone. A name declared differently in the two arms of an `OMIT` and a `COMPILE` has no single
  answer either. A method of a class declared inside a procedure sees that procedure's data.
- **That last step is the one place VitTransform assumes your source would compile.** Falling back
  to a declaration at the top of the module because nothing nearer declares the name is only right
  in a program that compiles. It is allowed because it can only make the tool *identify* something
  it would otherwise have left alone - never identify it as something else - so on a fragment, a
  half-written file or a file mid-edit the step finds nothing and the code is left alone. Nothing
  else it decides is assumed: the rest is read straight off the source in front of it.
- **`OMIT` and `COMPILE` blocks are read as the compiler reads them.** The code in an `OMIT` block with no
  condition is never changed. A `COMPILE` block, or an `OMIT` with a condition, may be left out of a build, so a
  change outside such a block never relies on a line inside it; a change whose lines, and everything they rely on,
  are all inside one such block, or in a block inside it, is still made. Moving a per-line change in front of a
  split also needs the split and its loop in the same block, as its own section says. A variable declared
  differently in the two arms has no single type, and is left alone
  wherever its type matters. A variable declared only inside such a block, over one of the same name outside it, is
  left alone by the built-in clean-ups that move, merge or remove code; the rules, and the built-ins that only ask
  its type, leave alone a use the block does not hold when a build without the block would see another type there,
  or no declaration.
  An `OMIT` or `COMPILE` line whose own comment, after its closing `)`, holds the terminator ends the block on that
  line: `OMIT('**end**')  ! runs to **end**` omits nothing. The terminator is not looked for inside a `COMPILE` or
  `OMIT` condition. A terminator on a row of a statement carried on with `|` ends the block on that row, and a line
  inside an `OMIT` block that ends in `|` does not carry on into the first line after the block. The files the tool
  reads through `INCLUDE` are read the same way.
  A block can stand inside another one. In a build that compiles them, a line holding the terminator of the outer
  block ends it and every block inside it. In a build that leaves a block out, only that block's own terminator ends
  it, and an `OMIT` or `COMPILE` line inside it starts nothing. Where these give different answers, the tool cannot
  know which builds you make, so it takes the careful one: the code after such a line, up to the inner block's own
  terminator, counts as code that some build may leave out. In the files it reads through `INCLUDE` it works out
  each condition, and ends each block as the compiler does.
- **A debug line that is part of a block stops the clean-ups that follow the order of the code, in its procedure.** A line whose first character
  is a `?` standing alone is compiled only in a debug build. Most debug lines are a statement of their own -
  `? assert(n > 0)`, or `? if n < 0 then stop('negative').` - and they change nothing here. A debug line carried on
  with `|` onto a second line that begins with its own `?` is still one statement. But a debug line can also
  be part of a block: `? else`, `? elsif`, `? of`, `? orof`, `? end`, `? until`, a `? .` that closes a block, a `? if`,
  `? loop`, `? case`, `? execute`, `? begin` or `? accept` that is closed on a later line, a `? return`, `? exit`,
  `? break`, `? cycle` or `? goto` that is not inside a one-line `IF`, or a `? include`, `? compile` or `? omit` - a
  file or a block only a debug build reads, which may hold any line. A debug build and a
  release build then run different statements, and nothing about the order they run in is true of both. In a
  procedure with such a line, its routines included, everything that depends on that order does nothing:
  `AutoCheck`, `KnownRanges`, `InlineSingleUse`, `UnreachableCode`, `UnusedAssignments`, `HoistCommonBranchCode`,
  `CheckCaseStatements`, the pool of StringTheory locals (`st-pool`),
  the clean-ups that merge or reshape `IF`, `CASE` and `LOOP` blocks, the StringTheory clean-ups that follow a
  value from one line to another, and the possible-bug checks that read more than one statement. The report has
  one line for each such procedure, with the number of the debug line. Your own rules, the layout tools, and the
  checks that read a single statement or a single declaration run there as they do anywhere else.
- **A `?` with a tab after it is a label, not the debug mark.** Only a `?` in column 1 with a blank after it, as in
  `? assert(n > 0)`, makes a debug line. With a tab after it, the compiler reads the `?` as a label, and the
  statement after it runs in every build - a second such line in the same procedure does not compile, since the
  label is then there twice. VitTransform reads the line the same way: as ordinary code with a label in front.
- **The BUILT-IN transforms find their work by METHOD NAME**, not through a typed metavar.
  `CheckReplaces`, `CheckRemoves`, `CheckSplits`, `CheckInLine` and `CheckCat` look for
  `.replace(`, `.remove(`, `.cat(` and so on, and `MergeGuardChain` looks for `.containsByte(` and
  `.containsChar(` when it joins those tests into one `containsA`. If your own class has a method of the same name,
  they can point at it. **`--receiver=` decides what happens then** - see below.
- **A method of your own named like a Clarion function is your own code.** `Lookup.Val('x')`,
  `StrUtil.Clip(y)` or `Util.Instring(...)` is never treated as Clarion's `val()`, `clip()` or
  `instring()`. A method named like one of StringTheory's readers - `GetLine`, `GetValue`, `Length` -
  counts as a plain read only on a StringTheory object: on an object of your own it may change
  something, so the transforms that move or merge code leave it where it is.
- **A comment inside a wrapped statement that a transform puts on one line moves to the end of that
  line.** Where there is no line end to move it to, the statement is left as written, and the report
  says why.
- **A comment inside a match is protected.** A comment sitting inside the matched text is carried
  through the rewrite on its own row when every comment comes through exactly once. When it would not -
  because it sits on a word the rule itself rewrites, or in a part the replacement drops or repeats - the
  parts of the line the rule does not change keep their comments; if a comment sits in the part that is
  rebuilt, it has nowhere to go, so the match is skipped and logged (the report's `comment-skip` count).
- **A `width-skip` is not a skipped rewrite.** Despite the name, the conversion *did* happen. It counts a
  rewrite whose result would not fit the width limit with the original line continuations carried into it,
  so the replacement was written on one line and left long - the line splitter breaks it up afterwards.
  Taking the wide line is the better trade: a long line that gets tidied afterwards beats a conversion that
  never happened. So a report reading `4 width-skip(s)` means four rewrites were applied the flat way, not
  four that were declined.
- **If a file will not settle, the report says so.** VitTransform re-runs the rules until a pass changes
  nothing. If it hits the `--passes=` cap first it writes
  `WARNING <file> did not converge after <n> passes` and gives you the state it had reached. That almost
  always means two rules are undoing each other - the log shows which lines keep moving.
- **Your capitalisation survives a rewrite.** A word a rule spells out, which your source also spells, is
  written back the way *you* wrote it: a rule that removes a `clip()` from `UPPER(CLIP(x))` gives you back
  `UPPER(x)`, not `upper(x)`. A word the rule *introduces* - a renamed method, an equate - is not in your
  source, so it appears as the rule spells it, which is how a rename to a canonical spelling still works.
  Restyling keywords is `KeywordCase`'s job, and it is opt-in.
- **Built-in transforms** (the analyses and the formatting tools above) are switched on with a
  `BUILTIN <Name>` line in the rule file, e.g. `BUILTIN Reindent, WIDTH(2), CASEOF('indent')`.

## D.4 `--receiver=` - when the tool cannot tell what an object is

**Short version: leave it alone.** The default is the safe-and-useful setting. This section is
here for the day it refuses something you expected it to convert.

Six built-in transforms find StringTheory calls by the **method name**: the five `Check...`
cleanups (`CheckReplaces`, `CheckRemoves`, `CheckSplits`, `CheckInLine` and `CheckCat`), and `MergeGuardChain` when it joins `containsByte` and `containsChar` tests into
one `containsA`:

```clarion
st.replace('a','')      ->   st.removeByte(97)      ! remove all 'a'
st.cat('xyz')           ->   st.Append('xyz')
```

To do that safely they need to know that `st` really is a StringTheory. Usually they can: it is
declared in the file, and the answer is yes or no. Sometimes they cannot - the object is
`self.something`, or it is declared in an include that was not read, or the procedure's data
`INCLUDE`s a file, which may declare an object of the same name as the one declared further out -
and in a large application that can be a good share of these calls.

`--receiver=` is what happens in that case:

| mode | an object the tool cannot identify is... |
|---|---|
| `assume` | **rewritten as a StringTheory.** Fastest, most rewrites, and wrong if it was not one. |
| `check` | **checked before rewriting.** DEFAULT. |
| `strict` | **left alone** unless the tool can prove what it is. |

**What `check` does.** It looks at every other use of that same object. For an object
declared in the procedure, or reached through `self`, that means the uses in the same procedure;
for one declared outside the file - a global, say - or one whose declaration cannot be told, it
means every use in the file. If it sees a
method or a field StringTheory does not have, it concludes the object is something else and leaves it
alone:

```clarion
ssc.FromFile('x.txt')    ! StringTheory has no FromFile - so ssc is not one
ssc.replace('a','')      ! ... and this is left alone
```

A name with no brackets counts in the same way when the object is written as one plain name: `stack.Depth` shows that
`stack` is not a StringTheory.

A procedure of your own may be called the same way. When `MyProc` is declared as `MyProc PROCEDURE(StringTheory pSt, LONG pLong)`,
Clarion reads `st.MyProc(5)` as `MyProc(st, 5)`. Such a call says nothing against `st`. Nor does `st.MyProc` with no brackets, which is a call too. When a file that may
declare such a procedure was not read, a name with no brackets says nothing either way. The tool finds the declaration in the
`MAP` of the file, in the `MAP` of its program module, and in a file one of them `INCLUDE`s when that file is read.

The same check is made for an object that an `ASSUME` line of the rule file takes for a StringTheory, with `check` and with
`strict`. StringTheory's own properties, such as `st.valuePtr`, say nothing against an object.

This matters for more than the byte forms. Another class can have a method of the same name with
different overloads, so even dropping an argument that StringTheory treats as a default can call
something else:

```clarion
regex.CompileRegex(pattern)              ! in one procedure: StringTheory has no CompileRegex
regex.Replace(st, pattern, newText, 1)   ! in another: left as written - without the 1 it would
                                         ! call a different Replace
```

It catches many of the objects that are not StringTheorys, but it cannot catch them all: a
class whose methods are *all* also StringTheory methods looks exactly like one from the
outside.

**`check` only leaves an object alone when it has actually seen a method or a field StringTheory does
not have.** The list it checks against is StringTheory's own, so a method it does not recognise -
including one from a newer StringTheory than the list knows, or one your own class adds on top
of StringTheory - reads as a reason to leave that object alone. If a conversion you expected did
not happen, that is the first thing to look at.

**When to use `strict`.** If you have your own string-like classes and you want certainty rather
than a good guess. Pair it with `--thorough`, so that the included files must be read and most objects become
identifiable - `strict` on its own will refuse a great deal, because it refuses everything it
cannot prove.

```
VitTransform vitrules.txt src\*.clw out --receiver=strict --thorough
```

**When to use `assume`.** If you know no other object type in the run has method names that clash
with StringTheory's. That is the condition that actually matters, because these transforms match
on the METHOD NAME: a class of your own with its own `replace` or `cat` is what `assume` will
rewrite by StringTheory's prototype. It skips the identification question entirely, so it is the
fastest setting and the one that converts the most.

---

# Appendix E: Reading the comments in the source

You only need this appendix if you are reading or changing VitTransform's own code.

## How the source is laid out

Each class has one job, and its header says which. In the order a file passes through them:

| | |
|---|---|
| `VitRules` | reads the rule file: metavars, rules, groups, choices, styles, and the resolver that decides what is switched on |
| `VitMatch` | finds where a rule matches, binds its metavars and evaluates `WHERE` guards |
| `VitRewrite` | puts the replacement into the stream of tokens |
| `VitSymbols` | the symbol and type registry the typed rules ask about |
| `VitEngine` | drives it: read the file, build the symbol table, run the rules and builtins until nothing changes, write the output |
| `VitEngine2` | the builtins themselves, one method each. It is a `VitEngine` with the builtins added, and it is the class the two programs declare |

`vitTransform.clw` is the command-line program over the top of all six, and `VitStyle.clw` is
the visual one. Three more classes sit underneath: `vitTokenize` (the tokenizer and the
token-stream primitives everything splices through), `Preprocessor` (`INCLUDE` expansion - the
reading of the included files), and `vitTimer` (elapsed-time measurement - the `seconds` figure
in every report line).

One more class ships for your own programs: `VitStPool`, in `VitStPool.inc` and `VitStPool.clw`.
It is the pool of StringTheory objects that a procedure marked `#pool` borrows from when you run
`--group=st-pool`. Add the two files to your project when you use that group.

Two more parts are in the source because VitStyle is built with them. `VitRegex`, in `VitRegex.inc`
and `VitRegex.clw`, is a regular-expression class. `VitSci.inc` and `VitSci.clw` are made from the
Clarion classes for the Scintilla editor that Devuna published, changed for VitStyle - each says at the
top what was changed - and `VitSciUtil.c` is Devuna's file as it is. All three keep Devuna's notice and
layout.

The comments in the source are the design record: they say **why** a thing is the way it is.

One label appears in the comments and is worth knowing:

| Label | What it marks |
|---|---|
| `S1`, `S2` ... in `VitEngine2.clw` | the stages of the `KnownRanges` walk, named after the routines that run them (`KrTryS1`, `KrTryS2` and so on). A comment saying "S3 runs only when S2 changed nothing" names those routines |

Every transform report opens with the version and build number of the program that wrote it -
`VitTransform <version> (build <n>)` is the shape of it - and nothing else. That tells you which copy of
VitTransform produced the report in front of you, which is worth knowing if you have more than one
to hand.

Three conventions worth knowing before you edit anything:

- **An apostrophe inside a Clarion literal ends it.** Double it. The compile error this causes
  lands far from the apostrophe.
- **Source is CRLF and ASCII only.** A scripted edit that eats line ends welds a comment onto the
  code line below; compare the line count before and after.
- **One storage location has several spellings.** It has a section of its own, below.

## One storage, several spellings

**If you are adding a builtin, read this before you compare a name to anything.**

A transform that moves, merges or removes a statement has to answer one question: *does this
statement touch the same storage as that one?* The tempting way to answer it is to compare the
names. In Clarion that is wrong, because the same bytes can be written several ways:

| written | also written | why |
|---|---|---|
| `grp` | `grp.x` | a GROUP appears in an expression as a string over its members, so writing the group writes the member |
| `q.g` | `q:g` | a colon may replace a period for any structure except CLASS and named reference variables (LRM, *Field Qualification*) |
| `pq:field` | `pq.field` | the `PRE` attribute - a *different* mechanism from the one above, sharing the same character |
| `grp:x.m` | `grp.x.m` | the two separators mix freely in one name |
| a name | its `OVER` alias | two labels, one address - and see below, because this one is different |

The tokenizer merges a qualified name into a **single token**, so `grp` and `grp.x` are not
"one token that contains another" - they are two unequal strings. A whole-token compare for
`grp` therefore never matches `grp.x`, and a guard written to stop a dangerous rewrite silently
lets it through.

**What it looks like when it goes wrong.** Nothing warns, and a write ends up on the wrong side
of a read:

```clarion
if grp.x = 2                 grp = 1          ! hoisted ABOVE the condition
  grp = 1        becomes     if grp.x = 2
  f = 1                        f = 1
else                         else
  grp = 1                      f = 2
  f = 2                      end
end
```

With `grp.x = 2` on entry the original takes the THEN arm and the rewritten code takes the ELSE
arm. Nothing warns; the file still compiles.

**The fix, every time, is to compare ROOTS.** `VitEngine.NameRoot` does it: upper-case the name
and cut it at whichever of `.` or `:` comes **first**. Cutting at the dot alone is not
enough: `grp:x.m` would root at `GRP:X`, which is not the storage.

Comparing roots over-refuses: two genuinely independent members of one structure (`pq:a` against
`pq:b`) will read as a clash and the rewrite will be declined.

**`OVER` is the one you cannot see coming.** Every other spelling above resembles the name it
shares storage with, so a root cut finds it. An `OVER` alias does not:

```clarion
p    LONG
sh   SHORT,OVER(p)      ! two labels, one address - `sh` and `p` share no letters
```

Writing `sh` writes `p`. No amount of comparing the two names will tell you that, because the
relationship is in a third place - the declaration. The only way to answer it is to ask the
symbol table, which is what `VitEngine.HasSiblingOver` does: walk the other declarations in the
same scope and see whether any is `OVER` this one. Checking whether the variable is itself an
alias is a different question.

**Not every name compare is a storage question.** The engine deliberately has two different
cuts, and they are not interchangeable:

- Over an **arbitrary** name - a hoist guard, a usage credit - the cut must take whichever of
  `.` or `:` comes first, because any spelling can turn up.
- Over a **receiver already proved** to be a bare local StringTheory or a bare scalar, a
  dot-only cut is correct: no colon spelling of that storage exists, so the wider cut would
  only add refusals. `KrSplitRoot`, `TsSplitRoot`, `SmSplitRoot` and `DgLastDot` are all in
  this second family, on purpose.

So the question to ask is not "does this compare names" but "what has this already proved
about the thing it is comparing".

**If you are auditing for this**, the tells are `instring('.'`, `findByte(46)`, `findByte(58)`,
any `upper()` compare of two token strings, and any check that reads a declaration's own
attributes without looking at its neighbours. Ask of each one whether it is deciding a
*spelling* question or a *storage* question. If it is storage, it wants `NameRoot` on both
sides - and, if a write is at stake, `NameShared`, which asks `HasSiblingOver` and every other way a second name
can arise (a reference, a field of a structure, a parameter passed by address).

---

# Appendix F: FAQ

Quick answers, each with a pointer to the section that tells the whole story. It sits at the
back with the other reference material, but it is linked from the top of the Contents as well,
because for most people it is the fastest way in - real questions, answered in the order they
tend to come up.

**I read that a version of VitTransform has so many rules, so many built-in transforms, and so
many groups - this one has 524, 125 and 133. What do those three numbers count?**

They count the three kinds of thing in the rule file (`vitrules.txt`), which is the whole of what
a run does.

- **A rule** is one line of the rule file: a pattern, an arrow, and what to write instead -
  `st.setValue(st.getValue() & w, st:clip)  ==>  st.append(w); st.clip()`. The tool looks for the
  pattern everywhere in your code and writes the replacement where it finds it. A rule can carry
  a condition (`WHERE ...`) and a note, but it is still one pattern and one replacement. 524 of
  those ship today.
- **A built-in transform** is a change the tool makes with code of its own rather than a
  pattern, because a pattern cannot see enough: it has to read a whole procedure, follow a
  variable from where it is set to where it is read, or prove something first. `DropValueCopy`,
  which removes a StringTheory that only ever held a copy of another one, is a built-in; so is
  `InlineSingleUse`, and the comment aligner. A built-in appears in the rule file as one line,
  `BUILTIN <name>`, so it can be switched like a rule; the work is in the program. 143 ship today.
- **A group** is a named set of rules and built-ins that are switched on or off together -
  `--group=<name>` and `--nogroup=<name>` on the command line, and a style (`plain`, `optimised`,
  `extreme`) is a choice of groups. Most rules and built-ins belong to a group, and the rule file
  says for each group whether it is on by default; a rule outside any group always runs. 151 groups
  today.

The three numbers grow with each release because new shapes get added; a number going up does
not change what a rule or a built-in you already use does. To see the list for the version you
have, run `VitTransform vitrules.txt` with no source files: it writes an `.ir.txt` beside the rule
file that names every rule, built-in and group and says which are on. See
[The shipped rule files](#the-shipped-rule-files) for how the file is organised and [What it can do](#what-it-can-do)
for the built-ins one by one.

**I like my keywords - IF THEN ELSE END LOOP - in uppercase, but this code has them
lowercase. How do I fix that?**

```
VitTransform cosmetic.txt src\*.clw out
```

`cosmetic.txt`'s default style (`tidy`) upper-cases keywords - and also re-indents to
2 spaces and puts `;`-joined statements on their own lines, because that is its idea of
tidy. If you want the keywords fixed and your layout otherwise left as it is:

```
VitTransform cosmetic.txt src\*.clw out --nogroup=cosmetic-reindent-2 --nogroup=cosmetic-splitstatements --nogroup=cosmetic-aligncomments
```

Blanks at the ends of lines are still removed - that happens on every run.

Your own names - `MyProc`, `Total` - are never touched; only keywords, data types,
Clarion's functions and declaration attributes change case. (The same groups exist in
`vitrules.txt`, so `--group=cosmetic-keywordcase-upper` fixes keywords in the same run
that modernises the code.) See [Tidy up layout](#5-tidy-up-layout-opt-in-cosmetic-formatting).

**And if I want lowercase, or capitalised?**

Pick that member of the choice instead:

```
--group=cosmetic-keywordcase-lower       if x then y.
--group=cosmetic-keywordcase-capitalise  If x Then y.       (-capitalize and -title name the same group)
```

The three are a *choice* - selecting one deselects the others, so two can never fight.
Capitalise means the first letter upper and the rest lower; `title`, `capitalize`, `camel` and
`pascal` are accepted spellings of the same thing.

**I capitalise keywords, but I want IF, OR, AND, ELSE, CASE, OF and OROF to stay upper so they
stand out. Can I?**

Yes. An **exception list** gives the keywords in it one case and everything else the style.
On the command line, with a keyword-case group on:

```
VitTransform vitrules.txt src\*.clw out --group=cosmetic-keywordcase-capitalise --kwupper=IF,OR,AND,ELSE,CASE,OF,OROF --batch
```

`--kwupper=` lists the keywords that stay UPPER whatever the style. `--kwlower=` and
`--kwcapitalise=` (or `--kwcapitalize=`, or `--kwtitle=`) do the same for the other two cases. The switch
can be repeated, the words are separated by commas, and their own case does not matter. Spaces between
them work only inside quotation marks - `--kwupper="IF, OR"` - because the command line is split on spaces.

In a rule file - your own `--userrules=` file, or a copy of `vitrules.txt` - the same list goes
on the builtin line, which is the form for a house style you want kept in one place:

```
BUILTIN KeywordCase, STYLE('capitalise'), UPPER('IF OR AND ELSE CASE OF OROF')
```

with `LOWER('...')` and `CAPITALISE('...')` lists likewise. A keyword in a list takes the
list's case; every other keyword takes the style. If both the file and the command line name
lists, the command line's words join the file's. Your own names are never in play - only
keywords, data types, Clarion's functions and declaration attributes are recased at all.

**I like some of my keywords UPPERCASE, some Capitalised and others lowercase. How do I say which ones go which way?**

Pick the case most of your keywords should have. That is the group you turn on. Then list the
exceptions, one list for each other case:

```
VitTransform vitrules.txt src\*.clw out --group=cosmetic-keywordcase-lower --kwupper=IF,OR,AND,ELSE --kwcapitalise=Procedure,Routine,Code --batch
```

That run makes every keyword lowercase, except that IF, OR, AND and ELSE come out UPPERCASE and
Procedure, Routine and Code come out Capitalised. There are three lists, `--kwupper=`,
`--kwlower=` and `--kwcapitalise=`, and you use whichever ones you need. Put the words in any
case you like, separated by commas - or by spaces inside quotation marks, as in
`--kwupper="IF, OR"`. A keyword that is in no list gets the case of the group you picked.

If you would rather keep this in a file than type it every time, the same lists go on the
`BUILTIN KeywordCase` line of your own rules file:

```
BUILTIN KeywordCase, STYLE('lower'), UPPER('IF OR AND ELSE'), CAPITALISE('Procedure Routine Code')
```

**Title case is confusing - it sounds like Mr, Mrs and so on. Can I call it capitalise instead?**

Yes. What the tool does is put the first letter in upper case and the rest in lower case, and
`capitalise` is the word for that, so it is the word to use:

```
--group=cosmetic-keywordcase-capitalise
```

and in a rules file `STYLE('capitalise')`. `capitalise`, `capitalize` and `title` are three
spellings of one thing: the shipped rule files use `title`, so the report shows
`cosmetic-keywordcase-title`, and `--group=cosmetic-keywordcase-capitalise` names the same group.

**In my country we spell things like capitalize and optimize with a z, not an s. Is that OK?**

Yes. Both spellings are accepted wherever either word appears: `--style=optimize` or
`--style=optimized` for the `optimised` style, and `capitalize` for `capitalise` in the group
name (`--group=cosmetic-keywordcase-capitalize`), the style word (`STYLE('capitalize')`) and
the exception list switch (`--kwcapitalize=`). Those are the only two words in the tool with an
s-or-z spelling. The name after the `=` can be in any case, `--style=Optimized` is fine; the
switch name can be typed in any case too, as every switch name can.

**This code has 2-character indents and I want 4. What do I run?**

```
VitTransform cosmetic.txt src\*.clw out --group=cosmetic-reindent-4 --nogroup=cosmetic-keywordcase-upper --nogroup=cosmetic-splitstatements
```

The two `--nogroup=` switches stop `cosmetic.txt`'s default style, `tidy`, from also changing
keyword case and splitting `;` lines. Selecting `-4` deselects the default `-2` (the same
choice). Reindent never moves a column-1 label, so declarations and data structures stay exactly
where they are - its own changes are to executable nesting only. `tidy` also lines up
end-of-line comments; add `--nogroup=cosmetic-aligncomments` to leave those as they are too.

**And 3 characters? Or something else?**

`--group=cosmetic-reindent-3`. The shipped widths are 2, 3 and 4; for any other, edit
the rule file's `BUILTIN Reindent, WIDTH(2)` line to the width you want - it is plain
text. `CODECOL(n)` on the same line also re-bases each procedure body to column `n`.

**What are my options for lining up / indenting CASE statements?**

Two separate things:

- **Where `OF` sits.** The default is *flush* - `OF` level with its `CASE`. For one
  step in, add `CASEOF('indent')` to the `BUILTIN Reindent` line:
  `BUILTIN Reindent, WIDTH(2), CASEOF('indent')`.
- **Label columns.** `OF`/`OROF` labels near each other are lined up in columns
  automatically (it is part of comment alignment, on by default). It only touches runs
  that contain an `OROF`, never widens a block by more than 20 characters, leaves a
  line whose cells do not match its neighbours' (two labels among ranges, say) spaced
  as you wrote it, and `--nogroup=cosmetic-aligncomments` switches it off. Arms
  written `of 1; x = 1` are a table too: the statements after the `;` are lined up,
  and the `;` itself keeps whatever gap you gave it - `of 1;` and `of 1 ;` both stay
  exactly as written.

**I use StringTheory a lot - what gives me the fastest code?**

A run with no switches already makes the changes that buy speed and stay readable: searches by
byte value (`st.findChar('=')` -> `st.findByte(61) ! '='`) and the `analysis` pass that removes
repeated work - as well as the cleanups that cost nothing in readability, including absorbing a
redundant `clip()` into the call's own flag. Three steps further:

```
VitTransform vitrules.txt src\*.clw out --style=extreme
VitTransform vitrules.txt src\*.clw out --group=fastcompare-on
VitTransform vitrules.txt src\*.clw out --thorough
```

- `--style=extreme` - the buffer read everywhere, and the short spellings of blank and zero tests.
- `--group=fastcompare-on` - the buffer read in comparisons only, on top of the default.
- `--thorough` - the `INCLUDE`d files must be read, and one that cannot be found is an error, so every
  rule can tell what an object is. A plain run reads them too when it finds your Clarion install.

`--style=extreme` is nearly every group that changes what your code does: `optimised`, plus
`st-getvalue-slice-all`, which reads a StringTheory's text straight from its buffer wherever
`getValue()` is used, plus `deadchoose` - the pair that tidies up after that slice, retiring the
emitted `choose()` guard where an earlier guard already made it decidable, and the `left()` left
with nothing to strip. Two things to know before you reach for it. Its hoist **deletes a duplicated
statement** rather than marking it - that is `deadcode`, which every style runs - and `extreme` gives
much the biggest diff the tool produces, so `--dry-run` and actually reading it is not optional here.
It leaves layout alone, whichever style you pick, and `--thorough` combines with any of them.
A few groups are in no style, `extreme` included, and run only when you name them with `--group=`:
`queue-scan-get`, `guard-routine-do`, `hoist-pure-call`, `word-list-guard`, `swap-for-copy`, `st-pool`,
`st-instring` and `st-instring-literal`.

**Some of that optimised ST code looks cryptic to me. How do I get more readable code,
even if it runs a little slower?**

If you did not ask for it, you will not get it! Life is full of compromises and often if you want faster,
optimised code, you might end up sacrificing some clarity. The default style, `optimised`, keeps to
the faster spellings that read as easily as what they replace, `findByte(61) ! '='` for
`findChar('=')` among them. **The one rewrite that makes a line much longer** - a `getValue()` comparison
turned into `choose(st._DataEnd < 1, ...)` - runs only when you ask for it with `--style=extreme` or
`--group=fastcompare-on`, so on a normal run there is no "lessening of clarity" of that kind.

So the answer depends on where the code came from.

**You ran `--style=extreme` and want it back:** drop the switch and re-run over the
**original** source. A default run leaves that code as it stands rather than putting it back, so
re-running over the *output* will not undo anything.

**You want as little changed as possible:** `--style=plain` is the quiet style - the cleanups that
remove something redundant, and none of the optional changes of spelling. The changes that are always on still
happen.

**You want nothing changed, only to be told what to look at:** `--style=lint` runs the possible-bug
checks and nothing else. Each finding is a comment line above the code it is about, and a row in the
report. Read them, put right what is wrong, and delete the comments you have dealt with - a comment
that is still there is not written a second time.

```
VitTransform vitrules.txt src\*.clw out --style=lint
VitTransform vitrules.txt src\*.clw out --style=lint --dry-run
```

The second line writes no file: the findings are in the report alone.

**You want the longer, plainer form, further than the default goes:**

```
VitTransform vitrules.txt src\*.clw out --style=readable
```

That is what `readable` is for: the longer, more explicit form - `if s = ''` rather than
`if ~s`, `findChar('=')` rather than `findByte(61)`. Run it over already-optimised code
and the ones that have an opposite convert back (the opposite is built from the same rule, so
the two directions cannot drift apart - that holds for the pairs built with REVERSE, though an
opposite written by hand, like `st-findchar`, can still drift); a compact form with no safe
opposite - the slice, the direct buffer compare - is left alone rather than guessed at.

**I want `extreme`, but not the long `choose(...)` form of `st.getValue()`. How do I get
everything `extreme` does except that?**

That one is the **`getvalue-form`** choice, and there are three answers in ascending permanence:

```
VitTransform vitrules.txt src\*.clw out --style=extreme --nogroup=st-getvalue-slice-all
VitTransform vitrules.txt src\*.clw out --style=readable
```

- **Just this run, just that transformation:** `--style=extreme --nogroup=st-getvalue-slice-all`.
  Every `getValue()` stays as you wrote it, returns included, and everything else `extreme`
  does - `findByte(61)`, the analysis passes, `+=`, the dead-code tidy-ups - carries on as
  normal. To keep the slice in a `return` and nowhere else, add `--group=st-getvalue-slice`.
- **Just this run, the longer form everywhere:** `--style=readable`. Wider than you asked for:
  it also restores `findChar('=')`, and `if s = ''` over `if ~s`. Use it when the whole compact
  look is what you object to, not one rule.
- **Permanently, no switch:** edit the **one** `DEFAULTSTYLE` line near the end of
  `vitrules.txt` - it ships as `DEFAULTSTYLE optimised`, and `DEFAULTSTYLE readable` makes every
  switch-free run readable from then on. To keep asking for `extreme` but have the slice
  **only in a `return`**, change the word `st-getvalue-slice-all` to `st-getvalue-slice` on the
  `STYLE extreme` line instead; for no slice at all, change it to `st-getvalue-asis`.

**One trap worth knowing, because it looks like it should work and does not:** moving the
`DEFAULT` marker between the members of a choice - on this one `GROUP st-getvalue-asis` carries
it - changes nothing while a `DEFAULTSTYLE` line names a style that pins that choice. A style is
applied **over** each choice's `DEFAULT` marker, so the style wins and the marker is ignored.
Change the style, not the marker.

Whichever permanent edit you choose, put it in **your own copy** of the rule file and pass that
copy's name - see the next-but-one question. And if you would rather not edit anything, the
other durable answer is a one-line `.bat` holding the command with its switches, which is worth
having anyway so that everyone building the app transforms it the same way.

**I noticed VitTransform was changing my `instring` calls to StringTheory equivalents like
`findChar`, `findChars` or `findByte`. I prefer plain Clarion `instring` calls unless I am actually
searching in a StringTheory object. How do I turn this off?**

Leave out one group, `st-instring-onechar`:

```
VitTransform vitrules.txt src\*.clw out --nogroup=st-instring-onechar
```

That group is the one that turns a search of an ordinary string into a StringTheory call. It is
part of the default style, `optimised`, and of `extreme`. It acts on a one-character `instring`
that searches a STRING variable, where a StringTheory object is already declared - in the
procedure, or at module level:

```
p = instring('.', nm, 1, 1)          ! nm is a plain STRING
```

A run with no switches makes that `p = st.findByte(46,,, nm) ! <dot>`. With
`--nogroup=st-instring-onechar` it stays exactly as you wrote it. `--style=plain` leaves it alone
too, but that also leaves out every other respelling the default makes.

A search that really is in a StringTheory object is a different rule, and it carries on either
way: `instring('.', st.getValue(), 1, 1)` and `st.instring('.')` both become `st.findByte(46)`,
the same search done by the object itself.

Two related groups make the same kind of change - `st-instring` for a search of any length and
`st-instring-literal` for a string literal to search - but they are off in every style, so they
only act if you ask for them with `--group=`.

To make it permanent, keep the switch in a one-line `.bat`, or take the word `st-instring-onechar`
off the `STYLE optimised` line in your own copy of `vitrules.txt`. The next two questions say how
to keep changes like that when a new release comes out.

**Why does `st.setValue('')` sometimes stay as it is, when `st.free()` would do the same job? And
when should I use `--ignoremarks`?**

`st.setValue('')` and `st.free()` both empty the object, and `free()` is a little quicker. There is
one difference. A StringTheory remembers whether its text is base64-encoded and which character set
it is in - its `base64` and `encoding` properties. `setValue('')` resets those to plain ANSI text;
`free()` leaves them as they were. So if the object was base64-encoded earlier and is used again,
after `free()` it is still marked as base64, and a later `base64Encode()` of new text would do
nothing.

So the tool makes the change only where it can see that this cannot matter: the object is a local
of the procedure, and nothing in the procedure encodes it, converts its character set, or gives it
another object's value. Anywhere else - a parameter, a `STATIC` or `THREAD` object, one handed to
another procedure - the markings could have been set where the tool cannot see, so the line is left
alone. `st.setValue(st.getLine(n))` becoming `st.setValueFromLine(n)` follows the same rule, because
on an empty line `setValueFromLine()` empties the object with `free()`.

**`--ignoremarks` tells the tool that your code does not rely on those markings.** With it:

- both changes above are made on every StringTheory;
- the rules that turn a `setValue()` of the object's own text into a call that works in place -
  `st.setValue(st.getValue() & x)` becoming `st.append(x)`, a `setValue()` of part of the text
  becoming `crop()`, `setLength()`, `setBefore()`, `setAfter()` or `setBetween()`, and the ones that
  write `enclose()`, `prepend()`, `upper()` and `lower()` - are also made where the procedure
  encodes or converts the object, or gives it another object's value. They still need a local object;
- the clean-ups that drop a copy or a scratch object - `DropValueCopy`, `TakeOverValue`,
  `SplitInPlace`, `ResplitToLines`, `DeadTrim`, `DeadValueWrite` and `KnownRanges` - no longer leave
  your code alone just because a copy would not carry the markings;
- `DeadLinesWrite` no longer keeps a split because of the `EndOfLastLine` it sets;
- `TrailingSpaces` no longer leaves your code alone where the object could hold UTF-16 text.

Use it when your code never calls `base64Encode()`, `base64Decode()`, `gzip()`, `toUnicode()`,
`toAnsi()`, `setEncodingFromBOM()` or `loadFile()`, never gives it a `USTRING`, never reads the `encoding`, `base64`, `gzipped`,
`base64NoWrap` or `EndOfLastLine` properties, never calls a method whose answer depends on them,
such as `chars()`, `equals()` or `clip()`, and never reads `lastError`, `winErrorCode` or `eof`
from a copy of another StringTheory. If it does any of those, leave it off: the tool could
then write code that encodes a value twice, or reads a marking that is no longer set. Every report
of a run with the switch says so on its own line. The full warning is on `--ignoremarks` in
[Choosing what runs](#choosing-what-runs-groups-choices-styles); `ignoremarks=on` in a profile does the same.

**I don't like one particular transformation (or a few of them) but want all the
others. How do I exclude some - for this run, or permanently?**

- **This run, one rule:** find its id in the report (a rule's id is its line number in
  the rule file) and pass `--skip=<id>`. One rule per run. If the rule has a `NAME(x)` -
  open the file at that line to see - use `--skip=<name>` instead in anything you save,
  since a name does not move when the rule file is edited.
- **This run, a whole group:** `--nogroup=<name>` - the report's selection table lists
  every group that was on.
- **Permanently:** the rule file is plain text. Add ` SKIP` to the end of the rule's
  line (it stays in the file, disabled), or delete the line. For a builtin, comment out
  its `BUILTIN` line. Keep your changes in a copy, or better in a `--userrules=` file,
  so a new release of the shipped file does not overwrite them.

**If I make a lot of changes to `vitrules.txt`, will the next release wipe them? Is there
anything better than keeping a backup and merging by hand?**

Yes - and the answer is mostly *don't edit the shipped file at all*. `vitrules.txt` is the
one file a new version is certain to replace, and there is a purpose-built place for each
kind of change you might want:

| What you want to keep | Where it belongs | What an upgrade does to it |
|---|---|---|
| Rules of your own | a `--userrules=<file>` file - loaded **on top of** `vitrules.txt`, not instead of it | nothing, it is your file |
| A saved on/off selection | a profile: **Save...** in VitStyle writes `VitStyle.profiles.txt`, replayed with `--stylefile=... --style=<yourname>` | nothing, it is your file |
| A switch you always pass | a `.bat` holding the whole command line | nothing, it is your file |
| Disabling a shipped rule for one run | `--skip=<id>` / `--nogroup=<name>` on the command line | nothing to lose |

Your user rules file **inherits** the shipped metavars and typesets, so you write rules the
same way you would in `vitrules.txt`. Groups you declare in it arrive **off** - select them
with `--group=` - so having the file on disk can never change a run on its own. `STYLE`,
`DEFAULTSTYLE`, `THOROUGH` and `LASTUSED` are refused there, deliberately: a user file is *appended* to the
shipped one, and a `DEFAULTSTYLE` in it could silently re-select every choice in a file it does
not own. That is the only thing you cannot move out, which is why the previous question tells
you to make that one edit in a **copy**.

Two things genuinely do need the shipped file edited: disabling a *shipped* rule permanently
(` SKIP` on its line), and changing `DEFAULTSTYLE`. If you are doing either, do this:

1. Work in a copy - `myrules.txt` - and pass that name. `<rulefile>` is just the first
   argument, so nothing requires the shipped name.
2. Keep the **pristine** shipped file you started from beside it, e.g. `vitrules-orig.txt`.
3. On upgrade, diff **orig against new** - not yours against theirs. That diff is small and is
   what the release notes describe, and you apply it to your copy. It is the difference between
   reading a handful of changed lines and re-reading the whole file.

One caution while you are in there: **a rule's id is its line number**, so inserting or
deleting lines renumbers every rule below the edit. Any `--skip=`/`--only=` id in your `.bat`
files, or written in your notes, is about the file it was read from - re-check them after an
edit. Better still, use a **name**: give the rule a `NAME(x)` and name that instead, because a
name does not move. `--nogroup=<name>` is the same idea where a group already exists. And if
you do keep using ids, the run prints the rule each one landed on, so a drifted id is
visible rather than silent.

**I saw something about Groups, Styles and Choices - explain them simply?**

- A **group** is a named bundle of rules with an on/off switch: `--group=x` on,
  `--nogroup=x` off.
- A **choice** is a set of groups where at most one can be on - radio buttons. Picking
  one un-picks the rest, which is why you never say "and turn the old width off".
- A **style** is a named combination of picks that ships in the rule file:
  `--style=readable`. A **profile** is the same thing saved by you - VitStyle writes
  it, and `--stylefile=` loads it.

The full story, including how the report proves what was on: *Choosing what runs*.

**Where do I look if I want to write my own rules?**

Start at [Writing rules](#writing-rules) - one worked rule, end to end - then
[Your own rules, step by step](#your-own-rules-step-by-step) for where your file goes
and how to switch it on. [Appendix D](#appendix-d-rule-file-reference) is the
reference. The easiest road is VitStyle's **Bench...** button: type the rule, **Lint**
checks it, **Test** shows exactly what it fires on - all before you save anything.

**How do I check for and comment out unused code - routines nothing `DO`es, unreachable
statements, dead assignments and the like?**

```
VitTransform vitrules.txt src\*.clw out --dry-run
```

You do not need a switch: every run does it. Read the report, then run it again without
`--dry-run` when you are happy. Four analyses are on by default, and **every one of them comments
code out with a `!` rather than deleting it**, so nothing is lost and a diff shows you exactly what
it believes:

- **UnusedRoutines** (group `unused-routines`) - a `ROUTINE` that nothing ever `DO`es. It rests on
  one assumption, that every `DO` that calls a routine is in the file, and where the file shows it
  cannot be sure it keeps the routine and says so in the report. If it is ever wrong, the next build
  fails on the `DO`, so a mistake is loud. `--nogroup=unused-routines` leaves it out.
- **UnreachableCode** and **UnusedAssignments** (group `dead-cleanup`) - statements that can never
  run, such as code after an unconditional `RETURN`, and a value written to a variable and then
  overwritten before anything reads it (a "dead store"). `--nogroup=dead-cleanup` leaves them out.
- **UnusedVars** - a declaration nothing references, marked with `! #Removed as not used:`.

`HoistCommonBranchCode` (group `deadcode`) is not a dead-code check at all, although it is on
in every style - see the next question.

Two cautions. These are the most opinionated things in the file, so read the report rather than
accepting the diff blind. And on a `.txa` template export they are deliberately restricted,
because the code the template generates is not in the file you are looking at: `UnusedRoutines`
only annotates, `UnreachableCode` stops at an embed boundary, and the checks that need to see a
whole procedure run only where the procedure sits entirely inside one embed. See [Find code that does
nothing, and comment it out](#2-find-code-that-does-nothing-and-comment-it-out) and
[Template exports (`.txa`)](#template-exports-txa---what-runs-and-what-is-refused).

**My program is made from an application. If VitTransform changes the generated `.clw` files, are the changes not
lost the next time I generate?**

They would be, so do not keep them there. Generate with embed comments on, export the application to a `.txa`, and
run on the `.clw` files with the export named:

```
VitTransform vitrules.txt C:\Apps\MyApp\*.clw out --txa=C:\Apps\MyApp\MyApp.txa
```

Every check reads the whole program, and the changes to the code you wrote in embeds go into `out\MyApp.txa`.
Import it, and the next generate puts them into the `.clw` files. The templates' code is never changed; what the
checks find there is listed in the report. See
[Generated code with its `.txa`](#generated-code-with-its-txa---fix-only-your-embeds).

**VitTransform refused my `.clw` files and `.txa`. What do I do?**

The report says which of three things it is. If no file has embed comments, open the application's
**Global Properties**, press **Actions**, tick **Generate EMBED comments** on the **General** tab, and generate
again. If a `.clw` was not generated from the `.txa` - the export is older than the generate, or a `.clw` was
changed by hand - generate, export again straight after, and run once more. If your code cannot be told from the
templates' code for sure - the same block of yours twice in one embed point, say - the files are not at fault and
generating again does not change it; the report names the block. In each case nothing of that file was written. See
[Generated code with its `.txa`](#generated-code-with-its-txa---fix-only-your-embeds).

**How do I make the `.txa`, and how do I put the changes back?**

In the Clarion IDE, with the application open, choose **Application -> Export Application To Text**: that writes the
`.txa`. Do it straight after you generate, with embed comments on, so that the `.txa` and the `.clw` files match.
Run VitTransform, then choose **Application -> Import Txa**, pick `out\MyApp.txa`, and generate. Keep a copy of the
`.app` before you import, as before any import.

**Do I have to name every `.clw` file? What if I leave one out?**

Give the pattern of the folder the application generates into, such as `C:\Apps\MyApp\*.clw`. A run reads one file
or one pattern, so the `.clw` files must all be in that folder. A block of your code in a file that is not in the
run is left as it is, and the report counts it; and the checks see only the files that are in the run.

**My application also has source files I wrote by hand. What happens to them?**

A `.clw` you wrote yourself has no embed comments, so in a run with `--txa=` it is read and checked with the rest,
and nothing in it is changed. To have it changed, run VitTransform on that file on its own, without `--txa=` or
`--generated`:

```
VitTransform vitrules.txt C:\Apps\MyApp\MyClass.clw out
```

Do not run that way on a file the application generates: a change made there is lost the next time you generate.

**Will it change my dictionary, my template prompts or my windows?**

The dictionary is not read or written. A check that finds the size of a dictionary field wrong says so in the
report; change it in the dictionary. Everything in the `.txa` that is not your code - the procedure list, the
template prompts, the windows and reports - comes back exactly as it was, and the code a code template writes is not
changed. Two things outside your embeds can change: a `STRING`, `CSTRING` or `PSTRING` of a procedure's Data pad
can get a new size, and a variable there can have `,AUTO` added or taken off; and with `--fix=lint-picture-width` a window or report control can get the right
picture. See [Generated code with its `.txa`](#generated-code-with-its-txa---fix-only-your-embeds).

**Do I have to keep embed comments on?**

Yes, for every run with `--txa=` or `--generated`: they are how VitTransform tells your code from the templates'
code. They are comment lines in the generated `.clw` files and change nothing in the program that is built.

**I ran it and there is no `out\MyApp.txa`. Why?**

Nothing in your code needed changing, so there was nothing to write; the report says so. That is what you should see
on the run after you have imported the changes. The `.txa` is not written either with `--dry-run`, when the run is
refused (the report says why), or when the output folder is the folder that holds the `.txa` - give another folder,
or `--in-place`, which keeps a `.bak` of the `.txa` first.

**Can I see what it changed before I import it?**

Compare `out\MyApp.txa` with your export in any file-compare program. Everything but the changes is the same, byte
for byte, so the lines that differ are the changes and nothing else. `--dry-run` first gives the number of changes
without writing anything.

**Can I try it on my application in VitStyle first?**

VitStyle does not open a `.txa`. You can open a generated `.clw` there to see what the rules make of it, but a
change you save in it is in generated code and is lost the next time you generate. To change your own code, run
VitTransform with `--txa=`.

**What if I generate again, or work on the application, before I import?**

Generating again does no harm: the `.clw` files are written from the application, and `out\MyApp.txa` is not
touched. Work you do on the application after the export is not in `out\MyApp.txa`, which holds the application as
it was when you exported it, with the changes made to your code. So export, run and import one after the other; if
you have worked on the application in between, generate, export again and run again before you import.

**What is hoisting common branch code, and how do I turn it off?**

It is on in every style. To leave it out of a run:

```
VitTransform vitrules.txt src\*.clw out --nogroup=deadcode
```

It takes a statement that is identical at the end of **both** branches of an `IF ... ELSE ...
END` and moves it out to after the `END`, where it runs either way:

```
! before                            ! after
if Ok                               if Ok
  Total += 1                          Total += 1
  Close(File)                       else
else                                  Log('failed')
  Log('failed')                     end
  Close(File)                       Close(File)
end
```

It is an opinionated tidy-up: the two copies become one, moved exactly as written and
re-indented.

It refuses far more than it accepts, on purpose - a wrong *move* corrupts code silently, where
a wrong comment-out is merely visible. It wants a clean `IF / ELSE / END` (never an `ELSIF`,
never a one-liner), and the two statements must be a single line each, identical word for
word, and sitting immediately against the `ELSE` and the `END`. Comments on the two lines must
**match**: a hoist keeps one copy and drops the other, so two different comments would lose
one - but when both say the same thing the dropped copy is redundant, and the survivor travels
with the hoisted line. The match is on the words, not the layout, so the column, tabs, and
runs of spaces are all free to differ. A comment on one side only still refuses. Both ends are
handled: the trailing form shown above is tried first because it is unconditionally safe, and
the leading form (common code at the *start* of both branches) is tried after it.

If you expected a hoist and did not get one, **check whether the comments on those two lines
differ**, and whether one side has one at all - it is much the commonest reason after `ELSIF`,
and the report says what it declined.


**I upgraded and the tool is doing MORE than it used to. What changed?**

New versions add transforms and sometimes move one into the default set. Every
release lists exactly what moved, and every default can be switched off on its
own - see [Appendix G: Version history](#appendix-g-version-history).

**Something has commented out one of my assignments. Is it right?**

Probably, but check it and tell us if not. `UnusedAssignments` comments out a
store whose value nothing reads before it is overwritten or the procedure ends.
It never deletes: the line stays, prefixed with `! #Unused assignment (never
read):`, so putting it back is a matter of removing the prefix.

Lines inside an `EXECUTE` are left alone. An `EXECUTE` runs one of the
statements between it and its `END`, chosen by the value it is given, so those
statements are alternatives rather than a sequence: none of them overwrites the
one above it.

It can only see the procedure it is looking at, which is why it refuses to run at
all on a file with no `CODE` section and on module-level data, and on a template export
looks only inside a procedure or routine that sits wholly within one embed - in each of those the code that would read the variable may not be in front
of it. If you find a case it got wrong inside an ordinary procedure, that is a
bug worth reporting.

Switch the whole thing off with `--nogroup=dead-cleanup`.

**Can I get rid of a temporary variable that only exists to carry a value one line?**

Yes - `InlineSingleUse` does it, and it runs by default (`--nogroup=inline-singleuse` leaves it out):

```
key = upper(word)     ==>     case upper(word)
case key
```

**It MOVES your code**, so it is worth knowing what it insists on before it touches
anything. In short: the variable is a local whose type holds the value exactly, it is
read on the very next statement and nothing else can still see the value stored, the
expression does not mention it, and the expression calls nothing that could do anything.
The full conditions are in Appendix C. It also refuses to move a field into a `GET`,
`ADD`, `PUT` or `SORT`, where it could be read as a key rather than a value, and refuses
to move anything into a `LOOP` header.

If any one of those cannot be shown, it leaves your code exactly as it is.
Leaving code alone is always safe.

**Will it break my code?**

Its guiding rule is refusal: if it cannot prove a change is safe, it does nothing, and
the report says what it declined and why. The analyses comment code out - they never
delete it. Rules that check a type do nothing on an object they cannot identify. And your originals are
untouched unless you explicitly pass `--in-place`, which writes a timestamped `.bak`
first. Even so: `--dry-run`, then an `<outdir>`, then diff, before you trust any tool
with your source - including this one.

**How do I see what it would do before it touches anything?**

`--dry-run`. None of your code is written; the report lists every change it *would* make as
`rule <id> line <n>: <before> ==> <after>`.

**I ran it and almost nothing changed. Why?**

Usually the type check: rules that need a StringTheory do nothing when its declaration cannot
be seen. Declarations in `.inc` files are read when a Clarion install is found - the report's
first lines say whether one was. If none was, give the tool your Clarion folder with `--root=`
and watch the number climb. If it is still quiet, check the report's selection table: the
group you expected may simply be off.

**You do not have to guess, either.** When a typed rule refuses because it could not
resolve what it was looking at, the report says so once per file, and names them:

```
MyThing.clw: 963 typed match(es) refused on 20 receiver(s) - declaration not visible:
SELF.PPDEFINES, SELF.PROJDIR, SELF.ERRTEXT and 17 more - if any of these are declared
in an INCLUDE, try --thorough
```

The end of that line says which case you are in. `try --thorough` means the included files were not
read: give the tool your Clarion with `--root=<dir>`. The other ending means they were, and these names are declared
nowhere the tool can reach - an `ASSUME` line in the rule file is the way to type them. If the line is absent,
reading the included files has nothing to add on that file.

**How is `--thorough` different from `--style=extreme`? Can I use both, or do they conflict?**

They are different things and combine freely - `--style=extreme --thorough` is a normal thing
to type.

* **`--style=` decides WHAT gets rewritten** - which groups of rules are switched on. It is a
  policy choice, and it is the same policy on any machine.
* **Reading the included files decides HOW MUCH THE TOOL KNOWS** - a run reads your
  `INCLUDE`d files when it finds your Clarion install, and `--thorough` insists on it, so the
  tool can see classes that are declared in `.inc` files. It changes no policy at all; it
  lets the rules you already chose apply in more places.

The practical difference: `extreme` makes the tool try more *kinds* of change; reading the
included files makes the changes it already tries succeed in more *places*.

**Is there any reason not to use `--thorough` all the time?**

You may not need it. When Clarion is installed, an ordinary run already reads the files your
code `INCLUDE`s. `--thorough` adds two things: a header it cannot find is an error, and the run
exits 1 (an ordinary run notes it in the report and carries on); and with more than one Clarion
installed, it asks which to use. Use it when you want to be sure every type was found. Leave it
off on a machine with no Clarion: there it has nothing to read, and the run stops with an error.

One thing to know either way: **declarations are read once, at the start of each file.** A rule
set that *rewrites declarations* - retypes a field, renames a class - does not mix with reading
the included files in a single run, because later rules would still be looking at the old
picture. Run the declaration pass first, then everything else.

**Can I default `--thorough` ON so I never have to type it?**

An ordinary run already reads the included files whenever it can find Clarion. What
`--thorough` adds - a header that cannot be found is an error - you can make the default by
putting a bare `THOROUGH` line in the rule file:

```
THOROUGH
```

It goes in `vitrules.txt` itself, or in your own copy of it - a `--userrules=` file may not
carry it. A new release replaces `vitrules.txt`, so work in a copy and pass the copy's name, as
the question *will the next release wipe them?* above explains. The other answer that survives
an upgrade is a `.bat` holding the whole command line with `--thorough` on it.

That is the right place for it when the *rules* need the included files: a rule file full of
rules that only fire on a StringTheory cannot tell what is one when the classes live in `.inc`
files. See *`THOROUGH` - when the rules themselves need include expansion* for the precedence
rules; the short version is that it asks and the command line decides, with `--nothorough` as
the explicit no.

If you would rather leave the rule file alone, `--root=<dir>` turns thorough mode on as a
side effect and also settles *which* Clarion is read - useful when more than one is installed.

**Where did the report go?**

Next to the rule file, named `<rulefile> on <yyyymmdd> at <hhmmssth>.report.txt`.
Repeated runs keep separate reports, so open the newest. Beside it is the rule file as the tool read
it, `<rulefile> on <stamp>.ir.txt`, one per run as well. So the rule file must be in a folder you may write to.
If it is not, your source files are still changed, but there is no report: the tool says which file it could not
save, and the exit code is **1**. Copy the rule file to a folder of your own and run it from there. While a run is going, a file named
`VitTransform on <stamp>.progress.txt` says which file it is on; it is removed when the run ends, and left behind when a run stops part way.

**Can I keep my comment columns exactly as I wrote them?**

`--nogroup=cosmetic-aligncomments` turns off comment, `CASE`-label and declaration-type
alignment together, and `--width=0` turns off line splitting. Trailing-space removal
still happens - it can itself be the only change a run makes.

**Does it need Clarion installed to run?**

No, and there is no runtime DLL to keep beside them either: both exes link the Clarion
runtime IN (`<Model>Lib</Model>` in each project), so a single .exe on its own is enough -
copy it anywhere and run it. When Clarion *is* installed, a run finds it and reads the files
your code `INCLUDE`s, so it knows the types declared there; without Clarion it works from the
file alone. `--nothorough` stops it looking. (BUILDING the two exes needs Clarion and
StringTheory - see *Install*.)

**Can I run it from a build script?**

Yes: add `--batch` so nothing ever opens a modal box (messages go to `vt-batch.log`),
and test `ERRORLEVEL` - 0 is a clean run, 1 is a run that failed or was refused. With `--fail-on=bug`, 2 is a
run that worked and found a possible bug or leak; with `--fail-on=note`, one in which any check found something.

**Can I run it from inside the Clarion IDE?**

Yes. Add a small batch file to the IDE's **Tools** menu, and one click runs the possible-bug checks on the file
you are editing and opens the report in Notepad. Your file is not changed. The batch file and the steps are in
[Running it from the Clarion IDE](#a1-running-it-from-the-clarion-ide). VitStyle can go on the same menu.

**Can I see the number of findings fall over time?**

Yes. Add `--history=counts.csv` to the run you make every day or at every build. Each run adds its numbers to the
end of that file - the changes, the possible bugs, leaks, notes and hints, and how many each check found, with the
date and time - and a spreadsheet can chart them. For one row a run instead, use `--history-wide=counts.csv`. See
[Possible bugs are pointed out](#6-possible-bugs-are-pointed-out).

**I am confused by all the settings for comment alignment. Can you explain them clearly?**

You do not need to set anything.

The tool puts the comments in each block of code into one column. A block is everything from one
`PROCEDURE`, `ROUTINE` or `CODE` line to the next, so a whole `.inc` file is one block. A line
whose code is very long keeps its comment at the end of its own line, so it does not push
everyone else's comments out to the right. That is the whole idea. A debug line - one with a `?` in column 1 and a blank
after it - does not count. The comments of the other lines go where they would go if the debug lines were not in the file, and debug
lines that follow each other are lined up among themselves. So you can take the debug lines out of a source and the other comments
stay where they are.

The settings are numbers. You can leave them alone.

- `--cmtlimit=<n>` is how far right the comment column may go. It is 90. A line whose code runs
  past 90 keeps its comment at its own end.
- `--cmtgap=<n>` is how many spaces to leave between the code and the `!`. It is 1. Many people
  like 2.
- `--cmtslack=<n>` only matters in a block where every line runs past 90. It is 60. You will
  probably never need it.
- `--cmtoutlier=<n>` stops one very wide line pulling everyone else's comments out to meet it.
  It is off until you give it a number; try 20. Then a line whose code ends more than 20 past the
  middle of its block keeps its comment at its own end and the rest stay where they are.
- `--decloutlier=<n>` is the same idea for declarations, where it is the TYPE column that lines
  up and the NAME that is measured. It is off until you give it a number; try 20. Then one very
  long name no longer pushes every type in the block out to clear it.
- `--cmtbar=<word>` decides what happens on a line that has a continuation bar AND a comment on
  it. By default the bar goes in the column. `--cmtbar=comment` puts the comment there instead
  and the bar just in front of it, so a comment on such a line starts where every other comment in
  the block starts. Either way, when several lines of one wrapped statement have a comment after
  the bar, those comments line up with each other.

Long comments are a separate setting. `--cmtwrap=<n>` splits a comment that would make its line
longer than `n` onto as many lines as it needs, at the same column, in pieces of about the same
length.
It also joins short pieces back together. It is off until you give it a number. Try 225.

So: just run it. If long comments run off the screen, add `--cmtwrap=225`. If a file
still looks wrong, run it again with `--acdiag`, which writes out why each comment went where
it did.

**I read that I can get a cross-reference - as text, as a spreadsheet, as pages I can click, and by clicking in
VitStyle. I am confused by all the options. Which do I use, and what do I type?**

They are four ways of looking at the same thing: for each variable, field, procedure and routine, where it is
declared and every line that uses it. None of them changes your code. Pick by how you want to read it.

| You want | Type | You get |
|---|---|---|
| A list to read or search in an editor | `--xref` | a text file beside the report, ending `.xref.txt` |
| Rows to sort and filter in a spreadsheet | `--xref=csv` | a file beside the report, ending `.xref.csv` |
| Pages to click through in a browser | `--xref=html` | a folder `explorer` beside the report; open `explorer\index.html` |
| To click on a name while you look at the code | nothing - use VitStyle | the **Names** list, and Ctrl+click in the editor |

A whole command line looks like this:

    VitTransform vitrules.txt Invoice.clw out --xref

For a program of several files, name them all at once, so that a global is listed with its uses in every file:

    VitTransform vitrules.txt src\*.clw out --xref=html

Two more words narrow the list: `--xref=vars` gives only the variables and fields, `--xref=procs` only the
procedures and routines. A word joins another with a comma: `--xref=csv,vars` is a spreadsheet of the variables.

In VitStyle there is nothing to switch on. Open your file with `Open file...` and press **Names**: every name in
the file is listed with where it is declared and where it is used; type in the box to narrow the list, and
double-click a row to go to that line. With `SciLexer.dll` beside `VitStyle.exe` you can also press **Edit
source** and Ctrl+click any name in the code to go to its declaration.

If you are not sure, start with `--xref=html` for a whole program and the **Names** list for one file. See
[A cross-reference](#8-a-cross-reference-where-each-name-is-declared-and-used) for what each line of the list
means.

**I saw a mention of call graphs with the cross-reference. How do I see one?**

A call graph says, for each procedure, what it calls and what calls it. Add `--calls` to a run:

    VitTransform vitrules.txt *.clw out --calls

Beside the report there is now a file ending `.calls.txt`. Open it in any editor. Each procedure has two lines
under it: `calls`, the procedures, methods and routines it uses, and `called by`, the ones that use it. A method is
named with its class, `Invoice.Print`. A procedure with no
`called by` line is one nothing in those files calls.

To see it as a picture, with an arrow from each procedure to what it calls, ask for the Graphviz form:

    VitTransform vitrules.txt *.clw out --calls=dot

That writes a file ending `.calls.dot`. Graphviz (free, from graphviz.org) turns it into a picture:
`dot -Tsvg "name.calls.dot" -o calls.svg`, then open `calls.svg` in a browser. If you would rather install
nothing, paste the contents of the `.dot` file into any online Graphviz viewer and it draws the picture at once.

Name all the files of a program in one run (`*.clw`), so that a call from one module to another is in the graph.
Nothing in your code is changed by `--calls`. See
[A cross-reference](#8-a-cross-reference-where-each-name-is-declared-and-used) for an example of the list.

**Which procedures does nothing call?**

Add `--unused` to a run over every file of the program:

    VitTransform vitrules.txt *.clw out --unused

Beside the report there is now a file ending `.unused.txt`. It lists the procedures and methods nothing calls, the
routines nothing `DO`es, and the global data nothing uses, each with its file and line. Check each one before you
delete it: a procedure that another program calls, or that is called by a name put together while the program
runs, looks unused here. Nothing in your code is changed by `--unused`.

If a file of the program is not in the run, the list says which one, and leaves out the procedures and the global
data, because that file may use them.

**Where is this file written?**

Add `--files` to a run over every file of the program:

    VitTransform vitrules.txt *.clw out --files

Beside the report there is now a file ending `.files.txt`. Under each `FILE` it lists every line that opens,
closes, reads or writes it, and every line that reads or sets one of its fields, with the procedure each line is
in. To see what writes to `Customer`, look under `Customer` at `written` and `fields written`. `--files=csv` gives
the same as rows for a spreadsheet, to sort and filter. Nothing in your code is changed by `--files`.

**Can it find code that has been copied and pasted?**

Yes. Add `--copies` to a run over the files you want compared:

    VitTransform vitrules.txt *.clw out --copies

Beside the report there is now a file ending `.copies.txt`. It lists every run of 10 or more statements that
appears twice or more, in one file or in different files, with where each copy is:

    12 statements, 2 times:
        Invoice.clw:120-133 (PrintInvoice)
        Credit.clw:88-99 (PrintCredit)

Open the two places side by side and decide whether they should become one procedure.

A statement is one instruction of your code: `x = 1`, `if a > b`, `end`. Most lines hold one. The statements are
compared, however they are laid out on their lines:

- blank lines, comments, spacing and capital letters do not count;
- a statement carried on to the next line with `|` is one statement, wherever it was split;
- `a = 1 ; b = 2` on one line is the same as `a = 1` and `b = 2` on two;
- `if x then y.` on one line is the same as `if x`, `y` and `end` on three - `END` and the `.` that ends a block
  are the same.

Text in quotes is compared letter for letter: `message('Total')` and `message('TOTAL')` are not a copy. So is the
text a picture shows: `@N~kr ~10.2` and `@N~KR ~10.2` are not a copy, while `@n10.2` and `@N10.2` are.

A copy with a statement or two changed, added or removed in the middle is still listed as one copy, with the lines
that differ under each place. So is a copy with one line different, such as `if errorcode() then return.`, which
holds three statements. Under the copy, the report says what each place holds there:

    14 statements, 2 times, 1 different:
        Invoice.clw:210-223 (TotalInvoice), different: line 217
        Credit.clw:150-163 (TotalCredit), different: line 157
      The two places differ here: Invoice.clw line 217 (TotalInvoice) holds `t = t + x`; Credit.clw line 157 (TotalCredit) holds `t = t - x`.

**A copy with one fix missing.** When a copy is in three places or more and, where they differ, one place holds
something else while all the others agree, that place is named:

    16 statements, 3 times, 3 different:
        Order.clw:40-53 (SaveOrder), different: line 47
        Quote.clw:22-35 (SaveQuote), different: line 29
        Credit.clw:61-73 (SaveCredit)
      Not like the other 2: Credit.clw (SaveCredit) holds nothing after line 66; the others hold `if errorcode() then return.`, as Order.clw line 47 (SaveOrder) does.

This is often the place where a fix was made in the other copies and not in this one. It can also be the one place
that is right, so look at all of them before you change any.

**Copies with other names.** Add `--copies=names` to list, as well, the code that is the same but for its names -
of variables, fields and procedures - its numbers and its text in quotes. Such a copy is listed only when each name
was changed the same way everywhere in it: `Cust` is `Supp` all through, not only in some places. They are listed
in a section of their own, with the names that differ:

    13 statements, 2 times:
        Invoice.clw:300-312 (SaveCustomer)
        Supplier.clw:40-52 (SaveSupplier)  SaveCustomer -> SaveSupplier, CUS:Name -> SUP:Name

**The copies of one piece of code.** Name its file and its first and last line:

    VitTransform vitrules.txt *.clw out --copies-of=Invoice.clw,120,131

The `.copies.txt` file then lists every other place in the files of the run where the same statements are, in
any layout; with `--copies=names` too, the places where they are with other names. In VitStyle, select the lines in
the editor and press **Ctrl+K**: the list under the panes shows every other place in the file where they are, and a
double-click on a row goes there.

**The procedure a copy could become.** Add `--copies=suggest` and each copy is followed by the procedure it could
become, and the call each place would make in its place:

    11 statements, 2 times:
        Order.clw:31-41 (SaveOrder)
        Quote.clw:48-58 (SaveQuote)
      Suggestion, to check by hand before you use it - this copy as a procedure of its own:
    NewProc1 PROCEDURE(*LONG pCount)
      CODE
      pCount += 1
      Total = Total + pCount
      ...
      Each place would call it, in place of the lines named:
        Order.clw:31-41 (SaveOrder)  NewProc1(count)
        Quote.clw:48-58 (SaveQuote)  NewProc1(count)

A variable that the procedure around the copy declares - in any of the places - becomes a parameter, and so does
each name that is different in the places. So does a variable that a `MEMBER` module declares for itself, when the
places are in two files or more. A name written with a dot, such as `Grp.Tot`, counts as declared where `Grp` is.
Each variable is taken by address, with `*` and its type, so whatever the new
procedure does to it is done to the caller's own variable. With `--copies=names` too, the copies with other names
get a procedure as well, and a number or a text in quotes that differs between the places becomes a parameter,
taken by value. A whole number is passed as a `LONG`; when one of the places has a number with a decimal point, or
one too large for a `LONG`, it is passed as a `REAL`.
When a copy starts at the start of a procedure, the data it declares goes into the new procedure
and the code after `CODE` is the copy. `NewProc1` and the parameter names are only there to be replaced by names
of your own.

No procedure is written, and the report says why in one line, when the code would not do the same in a procedure
of its own: when the copy holds a `RETURN`, a `DO` of a routine, a `GOTO` or a label, an `EXIT`, or a `CYCLE` or
`BREAK` for a loop that begins outside it; when it holds an `OMIT` or a `COMPILE`, whose block it may hold only
part of; when it uses an implicit variable - a name ending in `#`, `$` or `"` - as a procedure of its own would get
a new one of that name; when it uses `SELF` or `PARENT`; when it uses `OMITTED`, as a procedure of its own is
always passed every parameter, so the answer could change; when it starts or ends inside an `IF`, a
`LOOP` or a `CASE`, or part way through a line; when the places call different procedures; when one place has a number where another has a text in
quotes; when the places are not alike all through;
when the places declare their data differently; or when a variable that would be a
parameter is an array, is a reference the copy points with `&=`, or is not of a plain type such as `LONG` or
`STRING`, the same in every place - a `QUEUE`, a `GROUP` or a `CLASS`, for example.

`--copies=6` lists runs of 6 statements or more; the smallest it takes is 3, and small numbers give long lists.
`--copies=names,6` does both, and `--copies=names,suggest,6` all three. Code a template generated is full of copies
by design, so the list is most useful over the code you wrote by hand. Nothing in your code is changed by
`--copies` or `--copies-of=`.

**What changed between two versions of my program?**

Keep the old version in a folder of its own - a backup, or a copy taken from your version control - and name that
folder with `--compare=`:

    VitTransform vitrules.txt *.clw out --compare=C:\Backup\MyApp

Beside the report there is now a file ending `.compare.txt`. For each file it lists the procedures, methods and
routines that were added, removed or changed, and for a changed one how many statements changed and on which
lines:

    Invoice.clw
        CHANGED   PrintInvoice: 1 statement changed, 2 added - lines 131, 140-141; old line 128
        ADDED     EditNotes - lines 330-361
        REMOVED   OldTotal - old lines 240-262
        unchanged: 14

A procedure you only laid out again is not listed. New indents, lines wrapped at other places, comments, capital
letters, and `if x then y.` written over three lines are not changes, so the list shows the code that really
changed and nothing else - a good check before a release.

A procedure you renamed, and did not otherwise change, is listed as `RENAMED?` with its old and new name. A file
that is in only one of the two folders is listed as a whole file added or removed, and a file of the run that is
empty, or cannot be read, as not compared. The old folder is only read,
and `--compare=` changes nothing in your code. More about the list is in
[A cross-reference](#8-a-cross-reference-where-each-name-is-declared-and-used), with the other reports.

**When I use the editor in VitStyle, what are the keys for moving around?**

Press **Edit source** first (it is there when `SciLexer.dll` is beside `VitStyle.exe`). Then:

| To do this | Do this |
|---|---|
| Go to where a name is declared | hold Ctrl and click the name |
| Go back to where you were | Alt+Left |
| Go forward again | Alt+Right |
| Go to a procedure, method or routine | Ctrl+G, type part of its name, then Enter |
| Save the file | Ctrl+S |
| Find text | Ctrl+F, type it, then Enter or F3 for the next place and Shift+F3 for the one before |
| Find text and replace it | Ctrl+H |
| Find text in your file and the files it includes | Ctrl+Shift+F |
| Close the find row | Esc |
| Read what a mark in the margin says | rest the mouse on it, or click it |
| See where else the lines you selected appear | Ctrl+K, then Esc to have the list of changes back |
| Give the editor more room | **Wide** (Alt+W), and again for the whole window |
| Go back to the list | **Stop editing** (Alt+E) |

The usual editing keys work as in any editor: Ctrl+Z undoes, Ctrl+Y does again, Ctrl+Home and Ctrl+End go to the
top and the bottom, Ctrl+Left and Ctrl+Right move a word at a time.

When the name you Ctrl+click is declared in another file, that file opens in a second window, for reading only.
The same keys work there: Ctrl+click goes to a declaration, and Alt+Left and Alt+Right go back and forward through
everything that window has shown, and Ctrl+F finds text. Close it when you are done; your own file has not moved.

The lists move you too. A click on a row of the **Changes** list takes both panes to that change, and **Prev**
and **Next** (Alt+N) step through the changes. **Names** (Alt+M) shows the list of names in its place; the same
button, which then reads **Changes** (Alt+H), brings the changes back. A double-click on a row of the **Names** list goes to that name, and a double-click on a line that Ctrl+Shift+F
found goes to that line. A click
on a line of the *After* pane takes the editor to the line it came from.

---

# Appendix G: Version history

What each release added or moved, newest first. A default that moved can always be
switched off on its own, and the switch is named beside it.

## 3.0.0

New checks for possible bugs, new reports about the code, and more code converted. The switches, the styles
and the rule files work as in 2.0.1, with two differences you see on your first run:

- **Possible bugs are pointed out**, with a comment line above the line - fifty-three checks on a default run, every
  style included. Your code is not changed. `--nogroup=<name>` turns each check off; the checks are listed in
  [Possible bugs are pointed out](#6-possible-bugs-are-pointed-out).
- **A character written as a number is named**: `findByte(46)` gets `! <dot>` at the end of its line.
  `--nogroup=byte-notes` turns it off.

Also new: an `IF` that tests one range of numbers, or one character, becomes a `CASE`; a `QUEUE` searched from the top
for one row becomes a keyed `GET`, one counted again for every row of a loop over it is counted once, and one emptied
from the front is emptied from the end; the picture checks on number pictures; `! #ok`, `--baseline=`, `--sarif`,
`--fix=`, `--fail-on=`, `--history=` and `--history-wide=`; the reports `--xref`, `--metrics`, `--calls`, `--doc`,
`--copies`, `--copies-of=`, `--compare=`, `--files` and `--unused`; `--rename=`; `--txa=` and `--generated`, which
check an application's generated code and write the changes to your embeds into its `.txa`; and in VitStyle the editor
with find and replace, the Names view, the Copies list (Ctrl+K), Go to (Ctrl+G), find in all files (Ctrl+Shift+F), the
marks in the margin, the *After* pane as a coloured view that keeps in step with the editor, and Apply this (Alt+Y).

3.0.0 has 528 rules and 143 built-in transforms, arranged in 151 groups.

## 2.0.1

Minor fixes. Nothing you have to change: the switches, the styles and the rule files work as
in 2.0.0.

- **Changes that made code that did not compile are fixed:** a method of another object that
  has the name of a copy or of a variable (`Counter.buf()`) is no longer renamed, nor taken for
  a read of the variable; and `fold()` in a rule no longer works out a call or a piece of text,
  which wrote `len(clip('ab '))` as `len(ab)`.
- **More of your code is left as you wrote it** in a few rare cases where a change could have
  made it behave differently: a variable that may also be changed under another name, one
  declared `OVER` another among them, a variable of a `GROUP` type, and a local handed by
  address to a procedure that may keep a reference to it; a StringTheory copy whose `lastError`
  or `winErrorCode`
  is read later, or that a loop reads in one branch while its source changes in another; an
  object handed to a procedure of yours that may set its base64 flag or encoding, or make it
  UTF-16; and a `clip()` around a number wherever its type changes the answer - a truth value,
  any compare, a `CASE` value, an `ANY` or `?` target, or a call whose prototype the tool
  cannot see.
- **`COMPILE` and conditional `OMIT` blocks:** a build may leave one out, so a change outside
  such a block no longer relies on a line inside it. A change wholly inside one block, or in a
  block inside it, is still made.
- **An `OMIT` or `COMPILE` block ends where the compiler ends it:** on the directive line
  itself when its own comment holds the terminator, also in an `INCLUDE`d file, and on a row
  of a statement carried on with `|`. The terminator is not looked for in the condition.
- **Adding `,AUTO`** no longer takes a `RETURN` that closes an inner `IF` or `LOOP` for the
  end of the outer branch, nor a field of a `GROUP`, a variable of a `GROUP` type or declared
  `LIKE` one, or a reference as the test that proves a variable was set; and a `+=` first write
  does not make a local `AUTO` when its declaration carries an attribute on a second row.
- **The code an `IF` marked `! #Possible bug` always ran** is left exactly as written, so the
  `IF` can be put back.
- **A value that only carries to the next line** is now also moved into a call such as
  `message()` or `putini()`, which takes it by value, in a `PROGRAM` file.
- **Rule files:** a new guard, `isWhole()`, which the rules that split a length or a position
  into two parts now use; `fold()` and `isConst()` work out numbers only, never a call or a
  piece of text;
  `?Skip` at the end of a replacement is a name, not the `SKIP` option.
- **VitStyle:** Apply on the style already in force puts its alignment settings back, Save...
  no longer refuses a profiles file another VitStyle window created, a changed line is
  listed and counted once, a refused change is not listed, and every built-in's changes are.

2.0.1 has 522 rules and 60 built-in transforms, arranged in 67 groups.

## 2.0.0

### You can choose where AND and OR sit on a long line

Clarion carries a line on to the next one with a `|` at the end. The `AND` or `OR`
joining the two halves can sit at the end of the first line or at the start of the
second. Both mean exactly the same thing, so it is only a question of which you
prefer to read:

```
--group=contop-end        --group=contop-front      --group=contop-front-flush

if length > 80 and |      if length > 80 |          if length > 80 |
   width > 20                and width > 20         and width > 20
```

Do nothing and nothing moves - the default leaves every `AND` and `OR` where you put
it. If you do pick one, the tool also breaks its own long lines that way, so the
whole file comes out looking the same.

### You can adjust how end-of-line comments line up

Comments at the end of a line are lined up into a column. You can change how that
column is picked: how far right it is allowed to go, how big a gap to leave in front
of the `!`, and several finer points. The settings are `--cmtlimit=`, `--cmtgap=`,
`--cmtslack=`, `--cmtoutlier=`, `--decloutlier=`, `--cmtbar=`, `--cmtreach=`,
`--cmtfloor=`, `--cmtinner=`, `--cmtop=`, `--cmtend=`, `--cmtkeep=`, `--cmtcont=`,
`--cmtrun=`, `--cmtwrap=` and `--cmtsplit=`, and each is explained in
[Appendix B](#appendix-b-every-switch).

Leave them all out and the tool uses its own settings, which suit most code.

### Other new switches

- `--kwupper=`, `--kwlower=` and `--kwcapitalise=` - keywords that keep their own case, whatever
  the keyword-case style.
- `--contindent=` - where a line the tool breaks carries on.
- `--colseq=custom` - for a program that sets its own text order.
- `--dispatch=grouped` - a faster way to run the rules, with the same result.
- `--define=` - project flags for reading `OMIT` and `COMPILE` in the included files.
- `--ignoremarks` - lets more clean-ups run, for code that does not rely on a StringTheory's
  encoding markings. Read its warning first.

Each is explained in [Appendix B](#appendix-b-every-switch).

### What an ordinary run now does for you

An ordinary run is `VitTransform vitrules.txt src\*.clw out` with no `--style=`. It now uses the
`optimised` style, which makes the safe tidy-ups and the faster spellings that read as easily as
what they replace. `--style=plain` is the quiet style: the tidy-ups and the changes that are always on, and none of
the optional changes of spelling. Everything below can be switched off on its own, and the switch is named beside it.

**It reads the files your code `INCLUDE`s, when it can find Clarion.** So a rule that needs a
type declared in an `.inc` file now works without `--thorough`. The report's first lines say
which Clarion was found, and a header it cannot find is a note in the report, not an error.
Leave it out with `--nothorough`.

**Comments are lined up.** The comments at the ends of the lines in a block share one column,
so a block reads as a column of code and a column of notes. Leave it out with
`--nogroup=cosmetic-aligncomments`; every finer choice is a switch of its own (see
[Appendix B](#appendix-b-every-switch)), and a `SETTINGS <style> <key>=<value> ...` line in a
profile file records your choices for a style.

**Every output file starts with a line saying what produced it** - the version, the rule file,
the switches and the style. `--nobanner` leaves it out.

**Dead code is commented out, never deleted.** A routine nothing calls and a variable nothing
uses join the value nothing reads and the statement nothing can reach, each commented out with a
note saying why. Leave the routines alone with `--nogroup=unused-routines`.

**A variable that only carries a value to the next line is removed** and the value is used
where it was read:

```
key = upper(word)            case upper(word)
case key
```

The same for a StringTheory used the same way. It happens only when the tool can show that
nothing else could ever see the value it removes, and that the variable's type held the value
exactly, so nothing the store cut, rounded or padded is passed on whole. Leave it out with
`--nogroup=inline-singleuse`.

**A one-line IF that tests one value against several joins the CASE rule below** when the CASE
is worth its extra lines: the value is a call, or there are three or more values.

**Two tests of one value, one after the other, become one CASE.** After a `CASE`, an `IF` on the
same value joins it as another arm - and so does a second `CASE` on it. It happens only when the
second test could never have seen a different value: every arm of the first leaves with a
`RETURN`, `EXIT`, `CYCLE` or `BREAK`, or the two tests share no value and the arm does not touch
the variable. Leave it out with `--nogroup=merge-adjacent-case`.

**Small spellings.** `x = x + 1` becomes `x += 1`, and the same for the other five operators. A
`+=` that is the first thing written to a fresh local becomes `=`, and the local is marked
`,auto`. `upper(x) = '12'` loses the `upper()`, since a literal with no letters does not need it.

**StringTheory code takes its shorter form**, each pattern only where the tool can prove the
result is the same: a one-character search becomes a byte search; a loop that walks the value
byte by byte becomes one call; a copy that is only read is dropped and its reads read the
original; a copy made only to be split becomes the original, split in place; a value cut at its
first separator with `findByte` and two slices becomes one `split`; a `trim` or `clip` of a piece
that cannot hold a space is commented out as unnecessary; two clipped lines are compared by
length first. [Appendix C.2](#c2-idiom-cleanups) lists every one with its group, and each refusal
in the report says why.

**A test that cannot fail is removed.** If you look for a character and then check you
found it, the tool knows from that point on that the position is a real one - so a
later test of the same thing cannot fail, and it goes:

```
p = st.findChar('=')                       p = st.findChar('=')
if ~p then break.                          if ~p then break.
if p - 1 < st._DataEnd then message(p).    message(p)
```

The test went: once `p` is known to be a real position, `p - 1` is always below the length.

It only does this when it can follow your own code and prove it, and the report names
the line that convinced it. Leave it out with `--nogroup=known-ranges`.

**A chain of IFs testing one thing becomes a CASE.**

```
if x = 'a' or x = 'b'         case x
  DoThing()                   of 'a' orof 'b'
elsif x = 'c'                   DoThing()
  DoOther()                   of 'c'
end                             DoOther()
                              end
```

Shorter to read, and `x` is looked at once instead of once per branch. It refuses
whenever it cannot be sure `x` is safe to look at only once - if `x` is a function
call, for instance, calling it once instead of three times could change what happens.
Leave it out with `--nogroup=if-chain-to-case`.

**A value you set and never use is commented out, not deleted.** Your line stays
exactly where it is, with a note saying why:

```
count = 0                     ! #Unused assignment (never read): count = 0
count = Records(Q)            count = Records(Q)
```

Nothing is thrown away, so you can read it, agree or disagree, and put it back.
Leave it out with `--nogroup=dead-cleanup`.

**A statement both halves of an `IF` end with is moved out past it.** If the same line ends
both arms, it runs either way, so it can sit after the `END` instead of twice inside:

```
if ok                         if ok
  DoThing()                     DoThing()
  CloseFile()                 else
else                            DoOther()
  DoOther()                   end
  CloseFile()                 CloseFile()
end
```

This one MOVES your code rather than annotating it, as `InlineSingleUse` does, so if you would
rather nothing moved, leave out both: `--nogroup=deadcode --nogroup=inline-singleuse`.

**If moving the line empties both halves, the `IF` is commented out rather than deleted.** Two
identical halves usually mean the `ELSE` was meant to do something else, and the emptied `IF` is
the last sign of it - so it is left where you can see it:

```
if IsReady                    ! both arms empty -   if IsReady
  Count += 1                  !  else
else                          !  end
  Count += 1                  Count += 1
end
```

There is one case where the `IF` is left in: when its test might *do* something. A commented-out
test never runs, and in Clarion a call to a method with no parameters looks exactly like reading
a variable - `if IsReady` could be either. So the tool comments the `IF` out only when it can
see from the declarations that the test is one plain variable and nothing more. If it cannot
tell, the shared line is still moved out, but the `IF` and the `ELSE` are left standing with
nothing between them, and the report says why. Here `LinkIsUp` is not declared as a variable in
the file, so it may be a procedure:

```
if LinkIsUp                   if LinkIsUp
  Count += 1                  else
else                          end
  Count += 1                  Count += 1
end
```

The empty `IF` still runs its test, so if `LinkIsUp` was a call, it is still called. Whether
the two branches were meant to differ is then yours to decide.

**If moving the line empties only the `ELSE`, the `ELSE` goes**, and the `IF` keeps the half that
still does something - unless a comment sits on, above or under the `ELSE` line, which keeps it:

```
if pA > 0                     if pA > 0
  Out(pA)                      Out(pA)
  Out(9)                      end
else                          Out(9)
  Out(9)
end
```

### StringTheory 3.90

Two changes are new because StringTheory 3.90 makes them safe:

- Two StringTheorys compared through `getValue()`, or read straight from the buffer, are compared with
  `equals()`: `if a.getValue() = b.getValue()` becomes `if a.equals(b, st:clip)`, with no copy of either value.
- A loop that looks for the LAST line matching a value becomes one `inLine()` call that searches
  backwards, `pos = st.inLine(x, -1, st.records(), 1,, true)`.

Both give the same answer as the code they replace only from 3.90, so 3.90 or later is assumed. If
your code is built with an older StringTheory, run with `--stversion=` and your version - for example
`--stversion=3.84` - and neither change is made.

### A new rule option: `EXPRSTART`

For anyone writing their own rules. A rule that replaces a whole comparison has to be sure the
comparison really is the one it sees. Clarion works out `&` before `=`, so in

```
if 'x' & a.getValue() = b.getValue()
```

the comparison is `('x' & a.getValue()) = b.getValue()`, not `a.getValue() = b.getValue()`. `EXPREND`
already refused a match with an `&` after it; `EXPRSTART` does the same for the left side, and refuses
a match with `&`, an arithmetic operator or another comparison just in front of it. With
both, one rule covers a comparison wherever it stands on its own. See [Rule options](#d2-rule-options).

Also new for rule writers: the `NOTBOOL` option (see [Rule options](#d2-rule-options)), and
`NEEDST(3.90)` on a `GROUP`, for rules that need that StringTheory version or later (see
[In the rule file](#in-the-rule-file)).

### One thing to know about `case ch`

An ordinary run is the `optimised` style, so `case ch` / `of 'a'` comes back as `case val(ch)` /
`of 97 ! 'a'`, which runs a little faster and keeps the character in a comment. If you would
rather it were left alone, run `--style=plain`, which makes the safe tidy-ups only.

### Smaller fixes

- **An `INCLUDE` line that starts with a tab is now read.** Before, a tab in front of
  `INCLUDE`, `OMIT`, `COMPILE` or `SECTION` meant the line was quietly not treated as
  that instruction at all, so an included file was never opened.
- **A redirection entry pointing one folder up now finds it.** An entry like
  `..\shared` could end up looking in the project folder instead of the one above it -
  and if a file of the same name happened to be there, that was the file it read.
- **`val()` on an array is left alone.** With `Months STRING(10),DIM(12)`,
  `Months[i]` is a whole ten-character element rather than a single character, so
  reading it as one character gave a different answer from the one you wrote.
- **An American spelling you declared can be selected.** A style you wrote as
  `optimized` can now be chosen by that spelling.

2.0.0 has 522 rules and 60 built-in transforms, arranged in 67 groups.

## 1.0.3, 1.0.2 and 1.0.1

No new transforms and no new switches in any of the three. All three ship the same
449 rules and 26 transforms that 1.0.0 did; what changed was corrections to rules
and to the documentation. 1.0.1 followed 1.0.0 by a day.

## 1.0.0 - 30 August 2026

The first public release: 449 rules and 26 built-in transforms, arranged in 35
groups.

Full notes for every release are on the
[releases page](https://github.com/Geoff-Robinson/VitTransform/releases).

## License

Released under the MIT License - free to use, modify and redistribute, including
commercially, provided the copyright notice is kept. See [LICENSE](LICENSE).

Copyright (c) 2019-2026 Geoffrey C. Robinson.

VitTransform needs [StringTheory](https://www.capesoft.com/accessories/StringTheorySP.htm) to build.
StringTheory is a separate CapeSoft product with its own licence and is not covered by this one.

Two parts of VitStyle's editor are other people's work, under their own licences: `SciLexer.dll` is
Scintilla, and `VitSci.inc`, `VitSci.clw` and `VitSciUtil.c` are made from Devuna's Clarion classes for
it: the first two changed for VitStyle, the third as Devuna wrote it. Both licences are in
`Scintilla_Licence.txt`.
