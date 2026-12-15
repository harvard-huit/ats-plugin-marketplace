# Perspective: scanners

What do the static scanners say about this target, and which of their hits
would the author act on? This perspective does not read code looking for
defects. It runs the scanners that are installed, through one script, and
turns their hits into findings in the shared format. A scanner covers
breadth cheaply and has no judgment; this perspective supplies the
judgment and nothing else.

## How the scan runs

One script does all of it: `scripts/scan.sh` in this plugin. The caller
gives its path. Run it once, from the target's `Root`, and work from the
JSON it prints. Never run a scanner directly, and never run anything in
the target.

| Target | Command |
|---|---|
| `diff` | `scan.sh diff --root <Root> --base <Base> --head <Head>` |
| `files` | `scan.sh files --root <Root> [--ignore <glob>]... -- <Paths>` |

What the script already takes care of, so the answer does not have to:

- **ShellCheck** on every sh, bash, dash, or ksh script, found by
  extension or by `#!` line, at `-S info` (SC2086, unquoted expansion, is
  info level) with SC1091 excluded and the repo's own `.shellcheckrc`
  ignored.
- **Semgrep** with the `p/security-audit` and `p/owasp-top-ten` packs on
  every text file, and `r/bash` on the shell scripts by explicit list.
  Rule packs come from the Semgrep registry over the network, with metrics
  off; no code leaves the machine.
- For a `diff` target, both sides are exported to a temporary directory
  and scanned, and only **introduced** hits are printed: a hit on a line
  the diff added (`"introduced": "added-line"`), or a hit whose rule,
  file, and line text occur more often than on the base
  (`"introduced": "new-hit"`, a line the diff did not touch that a change
  elsewhere made wrong). `preexisting` is the count that was left out. A
  renamed file introduces nothing by being renamed.
- The source text of a flagged line is never in the output, and the
  message of a secret-detection rule is withheld.

The output: `scanners` (per scanner: `ran`, `missing`, `nothing-to-scan`,
`partial`, or `failed`, with version and file count; Semgrep also lists
`unparsed` files, which it skipped whole), `counts` (total and per rule),
`hits` (`scanner`, `rule`, `level`, `file`, `line`, `message`), and
`truncated` when a `files` scan had more hits than it printed.

## From a hit to a finding

A hit is a candidate. `Read` the flagged line and enough around it to say
what value or state makes it matter, then keep it or drop it.

1. **Keep** a hit when you can write its scenario: the variable that can
   be empty or hold a space or a glob, the input that reaches the flagged
   call, the path that makes the unchecked `cd` fail. Set `rule` to the
   hit's rule and put the scenario in your own words; the scanner's
   message is not a scenario.
2. **Drop** a hit when the surrounding code already rules the scenario
   out (the variable is a literal set two lines up, the value is
   validated first, the flagged subprocess call takes a constant), or
   when it is about style. Drop silently; say how many in `coverage`.
3. **Fold** the same rule on the same line from two scanners into one
   finding (ShellCheck SC2086 and Semgrep's unquoted-expansion rule name
   the same defect).
4. For a `files` target, **group** one rule repeated in one file into a
   single finding at the first line that has a scenario, with the count
   and the other lines in the summary or scenario. A repo with forty
   unquoted variables gets a finding per file that matters, not forty.

## Severity guide

- `blocking`: the hit is destructive or exploitable as written. An
  unquoted or possibly-empty expansion in an `rm -rf`, a `mv`, or a path
  that is deleted or overwritten (SC2086 with SC2115); untrusted input in
  a shell string, an `eval`, a query, or a deserializer; a hardcoded
  credential; TLS verification switched off.
- `should-fix`: a real bug class with a narrower trigger. An unquoted
  expansion of a path or of input in an ordinary command, a `cd` with no
  failure check before a relative-path action (SC2164), `local x=$(...)`
  or `export x=$(...)` hiding a failed command under `set -e` (SC2155),
  a variable read that is never assigned (SC2154), a risky call a
  Semgrep rule flags on input that is only sometimes controlled.
- `question`: the hit is real only if something outside the target is
  true, and the author can say whether it is.

The scanner's own level is a hint, never the severity: SC2086 is `info`
to ShellCheck and `blocking` in front of `rm -rf`.

## Not a finding here

- A hit with no scenario. The bar is the same as for every perspective.
- Style and portability notes with no behavior behind them (SC2006
  backticks, SC2034 unused variable, SC2016 where the single quotes are
  meant, as in an `awk` or `jq` program).
- For a `diff` target, anything the script counted as `preexisting`. The
  script has already left those out; do not go looking for them. One
  `out_of_scope` line is right when the count is large.
- A defect you noticed while reading around a hit that no scanner
  flagged. That belongs to the correctness or security perspective; do
  not report it here.
- A scanner that is not installed. That is coverage, below.

## Coverage

Always send `coverage`, copied from the script's `scanners` object: each
scanner's status and version, the files Semgrep could not parse, how many
hits were dropped as having no scenario, and `truncated` if it is not
zero. When both scanners are `missing`, the answer is an empty `findings`
list with that coverage and one `out_of_scope` line: "No scanner is
installed (shellcheck, semgrep); nothing was scanned." When `status` is
`failed` or `partial`, say which scanner and carry on with the other.
`reviewed.files` is the larger of the two scanners' file counts.

## How to work

Run the script. Read its `counts` before its `hits`: a rule with dozens
of hits is one decision made once, then applied. Take the hits file by
file so one `Read` covers several. Stop when every hit is kept, dropped,
or folded; do not read files that have no hits.
