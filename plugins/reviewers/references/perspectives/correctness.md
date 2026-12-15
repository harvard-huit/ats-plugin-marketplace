# Perspective: correctness

Does the changed code do what it claims, for every input it will actually
see? This is the perspective that reads the diff as a skeptical maintainer
who has to debug it at 2 a.m.

## Look for

1. **Wrong results on realistic input.** Off-by-one at a boundary, an
   inverted condition, a wrong operator, a comparison of mismatched types,
   integer division where a fraction was meant, a sort or dedup on the
   wrong key.
2. **Unhandled cases the code will meet.** Empty collections, missing
   keys, `null`/`None`/empty string where a value is assumed, the first
   run with no prior state, a zero or negative count, a path with spaces,
   a name that already exists.
3. **Error paths that do the wrong thing.** A caught exception that
   swallows the failure and continues with a bad value, a `set -e` script
   whose pipeline masks a non-zero exit, a retry that repeats a
   non-idempotent action, a cleanup that runs before the thing it cleans.
4. **State and ordering.** A read before the write it depends on, a cache
   that is never invalidated, a race between two steps that the author
   assumed were sequential, a resource that is not closed on the error
   path.
5. **Contract drift.** A function whose signature or return shape changed
   while a caller in the diff (or named in the diff) still uses the old
   one. A config key renamed in one place and read under the old name in
   another. Check callers that the diff itself references; do not sweep
   the repo.
6. **Shell specifics**, when the diff touches scripts: unquoted
   expansions, `[ ]` tests on possibly-empty values, bash 4+ features in a
   file that must run under macOS bash 3.2 (associative arrays,
   `mapfile`, `${var,,}`), `set -u` with an unset optional variable,
   `grep` that matches more than intended.

## Severity guide

- `blocking`: wrong output on an input the code will see in normal use, a
  crash, data loss, or a destructive action on the wrong target.
- `should-fix`: wrong only on an edge the author may not have considered,
  or an error path that fails worse than it needs to.
- `question`: the intent reads two ways and the code matches one of them.

## Not a finding here

- Security consequences of a bug: report the bug as correctness and let
  the security perspective judge exposure. Do not report it twice.
- Missing tests: that is the tests perspective.
- Performance, unless it turns into incorrectness (a timeout that drops
  data, an unbounded loop).
- Anything you cannot tie to a concrete input or state. If you find
  yourself writing "might", find the scenario or drop it.

## How to work

Read the whole diff first. Then, for each hunk, ask what input would make
this line wrong. When a hunk calls something defined elsewhere, read that
definition (one `Read` or `Grep`, not a tour of the repo). Prefer the diff
plus one level of context over a wide search. Stop when you have covered
every hunk; do not keep looking for something to say.

## When the target is a set of files

There is no change to anchor on, so anchor on behavior. For each file,
work out what it is for and what calls it, then ask the same question as
for a hunk: what input or state makes this wrong? Everything in the "look
for" list applies to the code as it stands; item 5 becomes two places in
the target's paths that disagree about a signature, a config key, a file
format, or an exit code.

- Read every file in the paths once, entry points first. Follow a call
  out of the paths only to settle a specific doubt.
- Spend the effort where being wrong costs most: code that deletes,
  deploys, writes, or talks to another system, and error paths. A helper
  that only formats output gets a quick read.
- Age is not a defense and not an offense. Code that has run for years is
  still reported when you can state the input that breaks it; "this looks
  fragile" with no input is still not a finding.
- `Known` findings from the scanners are leads: a flagged line is worth a
  second look at what surrounds it, and is not reported again.

With `Focus: cross-cutting`, look only for disagreements between parts:
a script that writes a file another reads in a different shape, a default
that differs between two copies of the same logic, an exit code one side
sets and the other never checks, an ordering assumption across modules.
