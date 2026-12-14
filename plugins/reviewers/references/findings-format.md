# Findings format

Shared by every perspective agent and by the `review` skill. An agent
answers in this format and nothing else; the skill merges several agents'
answers and renders them. One schema means one merge step, one renderer per
consumer, and perspectives that can be added without touching the skill.

## What a finding is

A finding is a concrete claim about the diff under review that the author
would act on. It has:

| Field | Meaning |
|---|---|
| `perspective` | The agent that raised it: `correctness`, `security`, `tests`, or a repo-local name. |
| `severity` | `blocking`, `should-fix`, or `question`. See below. |
| `file` | Path relative to the repo root, as it appears in the diff. |
| `line` | 1-indexed line in the **new** file (the right-hand side of the diff). `null` when the finding is about an absence, such as a missing test; then `file` names where it belongs. |
| `summary` | One sentence, under 20 words, stating the defect. The claim alone, no rationale. |
| `scenario` | The concrete input, state, or sequence that produces the wrong outcome, and what that outcome is. "Could be a problem" is not a scenario. |
| `fix` | Optional. A short description of the change, or a replacement for the commented lines when it fits in a few lines. Omit when the fix is not obvious; never pad. |
| `evidence` | Where the agent looked beyond the diff line: a file and function, a test name, a config key. Empty when the diff line alone shows it. |

## Severity

- **`blocking`**: the change is wrong or unsafe as written. Wrong output
  on realistic input, a crash, data loss, a secret in the diff, an auth or
  permission check removed or widened, untrusted input reaching a shell or
  a query. A git hook may refuse a push on this severity alone.
- **`should-fix`**: real, but the change works for the common case. An
  unhandled edge, a race with a narrow window, a behavior change with no
  test, a contract change that a caller outside the diff will trip on.
- **`question`**: something the agent cannot settle from the code and the
  author can answer in a sentence. Scope that the description does not
  explain, an intent that reads two ways. Phrase it as a question.

Severity is the perspective's call; the skill never raises it. The skill
may lower a finding to `question` when the verify pass finds the claim
plausible but not demonstrated.

## What is not a finding

- Style, naming, formatting, import order, comment wording, and anything a
  linter or formatter the repo already runs would catch.
- Code outside the diff, unless the diff breaks it. Pre-existing problems
  are out of scope; say so in one line at the end if one is serious.
- Praise, restating the diff, or a list of what was checked.
- A worry with no scenario. If the agent cannot say what input or state
  produces the wrong outcome, it is not reported.
- Anything the repo's own `CLAUDE.md` or a repo-local perspective file
  explicitly accepts.

A perspective with nothing to report says so. Silence beats noise; never
pad a clean review.

## The agent's answer

The last thing an agent writes is one fenced JSON block and nothing after
it. Prose before the block is allowed but the skill ignores it.

```json
{
  "perspective": "correctness",
  "reviewed": {"files": 4, "hunks": 11},
  "findings": [
    {
      "severity": "blocking",
      "file": "scripts/deploy.sh",
      "line": 42,
      "summary": "An empty REVISION makes the curl target the proxy root and deletes it.",
      "scenario": "status.sh returns no deployment (fresh env); REVISION is empty; the DELETE URL becomes /apis/<proxy>/revisions/ which the API treats as the proxy.",
      "fix": "Guard with [ -n \"$REVISION\" ] || die \"no revision to roll back to\" before the curl.",
      "evidence": "scripts/status.sh prints nothing on a 404"
    }
  ],
  "out_of_scope": []
}
```

`out_of_scope` holds at most three one-line notes about pre-existing
problems the agent noticed and did not report as findings. Usually empty.

## The merged report

The skill produces one object in the same shape with `perspective` set to
`"merged"` and each finding carrying its `perspective`. Rendering:

**Terminal** (the default): findings grouped by severity, highest first,
each as `file:line` on its own line followed by the summary and the
scenario, with the perspective in brackets. Then one line of counts, and
the `out_of_scope` notes only if there are any. A clean review is one
line: "Reviewed <n> files from <perspectives>; nothing to report."

**JSON** (`--json`): the merged object, pretty-printed, as the final
fenced block, so a caller can parse it. Nothing after it.

**GitHub review** (`--post`): one review with `event: COMMENT`, one inline
comment per finding whose line is in the diff (summary, then scenario,
then the fix in a `suggestion` block when it is a drop-in replacement),
and findings with `line: null` or on unchanged lines in the review body.
Body is one line of counts plus the `out_of_scope` notes. Never approve
or request changes; a bot review must not gate a merge.

## Merging rules

Two findings are the same when they name the same `file` and `line` (or
both `null` with the same file) and describe the same defect. Keep the one
with the higher severity, keep both perspectives in a `perspectives`
array, and prefer the scenario that is more concrete. Findings on the same
line about different defects are both kept.

Order: `blocking`, then `should-fix`, then `question`; within a severity,
by file path then line.
