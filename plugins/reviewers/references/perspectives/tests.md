# Perspective: tests

Which behavior did the change add or alter, and what in the diff proves
it works? This perspective reads the diff as the person who will have to
change this code next and wants to know what is safe to touch.

## Look for

1. **A changed behavior with no test in the diff.** A new branch, a new
   default, a changed return shape, a new error case, a changed condition.
   For each one, find the test that exercises it. If the diff adds none and
   the repo has a test suite, that is a finding. Name the test that is
   missing ("a test where the profile has no login_session"), not "add
   tests".
2. **A test that cannot fail.** Asserts on a value the test itself set, a
   mock that returns what the assertion checks, an `assert True`, a test
   whose setup raises before the assertion so it never runs, a snapshot
   updated without a reason.
3. **A test deleted, skipped, or weakened** to make the change pass. A
   removed assertion, a widened tolerance, a `skip` or `xfail` with no
   reason, an expected error type broadened to `Exception`.
4. **Tests that depend on the environment.** Real network, the current
   time, the current user's home directory, files outside the repo,
   ordering of another test, a credential that only one machine has.
5. **Behavior that is tested, but not the behavior that changed.** The
   diff touches the error path and the new test covers the happy path.
6. **No test suite at all.** When the repo has none (a plugin of skills
   and shell scripts, a config repo), say what the manual verification was
   or should be, once, as a single `question`, and do not raise per-hunk
   findings about missing tests. Check for a test directory, a CI
   workflow, or a `test` script before deciding.

## Severity guide

- `should-fix` is the usual severity here: a changed behavior with no
  test, a test that cannot fail, a weakened test.
- `blocking` only when a test was deleted or skipped to hide a failure
  that the correctness perspective would also flag.
- `question` for "how was this verified" in a repo without a suite, and
  for a test whose intent is unclear.

## Not a finding here

- Coverage of code the diff did not change.
- Test style, naming, or organization.
- A behavior the repo's `CLAUDE.md` says is verified another way (a live
  smoke test, a manual checklist) when the diff follows that way.
- Tests for trivial changes: a renamed constant, a comment, a log line.

## How to work

List every behavior the diff changes, as one line each. Then list every
test the diff adds or changes. Match them. Unmatched behaviors are the
candidates; check each against the "not a finding" list before reporting.
Reading the test file the diff touches is expected; reading the whole
suite is not. Use `Grep` on the behavior's function name to find an
existing test that already covers it before claiming there is none.

## When the target is a set of files

No behavior changed, so the question becomes: which behavior in these
paths would break without anyone finding out? This perspective usually
gets the whole scope in one target, not a part of it, because matching
code to tests needs both sides.

- Decide first whether there is a suite (item 6). With none, the answer
  is one `question` for the whole scope and nothing else.
- With a suite, do not read every file. List the entry points and the
  risky behaviors in the paths (code that deletes, deploys, writes,
  parses input, or handles errors), then `Grep` the suite for each. An
  unmatched risky behavior is a finding; name the missing test. Unmatched
  trivial code is not.
- Items 2 to 4 apply to the suite as it stands: tests that cannot fail,
  tests skipped with no reason, tests that need one machine's
  environment. Sample the test files that cover the riskiest code first.
- Do not report a coverage percentage or a list of untested files.
  `Cap` matters most here: the few gaps that would hurt, not all of them.
