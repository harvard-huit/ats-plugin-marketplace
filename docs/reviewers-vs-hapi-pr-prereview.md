# `reviewers` compared with `hapi-pr-prereview`

A living comparison between this marketplace's `reviewers` plugin and the
`harvard-huit/hapi-pr-prereview` skills (github.com, private, owned by
another HUIT team). Both are Claude Code code-review tooling built in the
same org in late 2026. This file exists so the two efforts can learn from
each other and so we remember to check back; it is not documentation for
either tool.

Keep it process-level: no account IDs, hostnames, people, or anything
else from the private repo that is not about how the review works. This
repo is public.

| | |
|---|---|
| Last compared | 2026-12-15 |
| Their state | README says Phase 1: two skills symlinked into `~/.claude/skills`, tested on two branches 2026-11-12; severity rubric is a draft awaiting a team decision; packaging as a plugin is Phase 2, not started |
| Our state | `reviewers` 0.2.0 (2026-12-15, issues #18 and #22, not yet released): a `scanners` perspective (ShellCheck, Semgrep) and a second skill, `/reviewers:audit`, for a whole repo. 0.1.0 was built 2026-12-14 from issue #16 and released the same day in v1.2.0 (PR #17). Real runs so far: PR #15, one staged diff with a planted bug, one audit of a small plugin |
| Tracking | #21 "reviewers: what to adopt from hapi-pr-prereview (comparison and checklist)"; larger items #18 (scanners, built in 0.2.0), #19 (contract), #20 (verify lenses); #22 "reviewers: audit skill for a whole repo; agents take a target; scanners run first" |

## What both do

- Claude Code skill that fans out parallel reviewer subagents over one
  explicitly computed diff.
- A security lens and a correctness lens.
- A verification pass before anything is reported, citing the Anthropic
  security-review pattern and the official `code-review` plugin's
  validate step.
- Every finding must cite `file:line`; a worry with no location is not a
  finding.
- Read-only: never edits, commits, or opens a PR.
- Advisory: neither gates a merge.
- Severity is its own field, never encoded in an ID.
- Roughly the same cost: about 620K subagent tokens on a 250-line diff
  for them (six Opus subagents), $9.87 on a 960-line PR for us with the
  verify pass on.

## Where they differ

| Topic | `hapi-pr-prereview` | `reviewers` |
|---|---|---|
| Entry points | `pr-prereview` (branch before PR, base `development`), `pr-precommit` (uncommitted tracked changes), and a release check (container image by digest vs. prod) | `/reviewers:review` for a change (nothing, `staged`, branch, PR number, or the Actions event file) and `/reviewers:audit` for a repo or directory as it stands; both hand agents the same kind of target |
| Static scanners | Trivy, Semgrep (OWASP pack, language pack, `r/bash`), ShellCheck, Wiz CLI, run on `git archive` exports of merge base and HEAD; findings diffed by a line-independent key so only *introduced* ones become candidates | a `scanners` perspective over one script: ShellCheck and Semgrep (`p/security-audit`, `p/owasp-top-ten`, `r/bash`), each optional. On a diff, only the changed files are exported on both sides and a hit counts as introduced when it sits on an added line or its (rule, file, line text) key occurs more often than on the base. On a file set, every hit. No Trivy or Wiz CLI |
| Whole-repo review | not a mode; the skills are built around a branch or uncommitted changes | `audit`: scanners first, their findings passed to the model perspectives as leads; scope split into parts of about 1,500 lines; a cross-cutting pass; an agent count and a question before a large run |
| Cross-repo contract check | a contract reviewer; interface tokens from the diff searched across the org with `gh search code`, plus an optional hint file of consumer repos | correctness rubric has a contract-drift item limited to callers the diff itself names |
| Reviewer definitions | prompts inline in one 52 KB `SKILL.md`; ad-hoc subagents; security prompt is one fixed "information security auditor" paragraph plus scope constraints | one rubric file per perspective plus one thin agent file with a restricted tool list; the skill never restates the rubric |
| Verification | three verifier agents, one per lens (reachability, impact, defenses), each voting on the whole candidate list; lenses are gates, all three must pass; rejected candidates listed in an appendix with the rejecting lens; a rejected High/Critical is surfaced in the summary for a human | one verifier agent per finding; `confirmed` keeps, `plausible` lowers to `question`, `rejected` drops silently; above 12 findings only `blocking` and `should-fix` are verified |
| Severity | Critical / High / Medium / Low (draft, security-oriented), plus a confidence field (high when all lenses agree, medium if any flagged borderline) | `blocking` / `should-fix` / `question` (action-oriented); no confidence field |
| Finding IDs | `SEC#` / `COR#` / `CON#` per reviewer, scanner prefixes, re-keyed `K#` after merge; IDs never carry severity | none; identity is file + line + defect |
| Pre-existing problems | "Still present on base" section with base `file:line`, flagged as needing its own ticket; Dockerfile posture elevated to findings even when pre-existing | `out_of_scope`: at most three one-line notes |
| Output | `REPORT.md` and a paste-ready `pr-notes.md` (what ships, code-review table, base-image section) under `.pr-prereview/`, excluded via `.git/info/exclude`; never posted | terminal, `--json`, or one GitHub review (`event: COMMENT`) with dedup against existing inline comments |
| Re-review | finds the last report for the branch and marks each earlier finding fixed, still present, or moved | no local history; `--post` dedups by file and line only |
| Pre-checks | blob comparison to detect a branch already landed on the base; `git grep` on the base for names the branch adds (reimplemented); step 0 refuses to run if the skill's own clone is behind `origin/main` | empty-diff check; a warning above 40 files |
| Secrets | three layers: example deny rules for `.env`/`.pem`/`.key` across Read and common Bash readers, an instruction not to read them by any tool, and `jq` stripping of secret-match fields from scanner JSON; pathspec exclusions keep tracked secret files out of every diff | a rubric line (never include a suspected secret's value), and the scan script never copies matched source text and withholds the message of any secret-detection rule; no deny rules, no pathspec exclusions |
| Uncommitted changes | tree object from a throwaway `GIT_INDEX_FILE` covering staged and unstaged edits to tracked files, never touching the real index | `git diff --cached` (staged only) |
| Prompt-injection stance | not addressed, except "trust depends on who wrote the commits" before a local image build | explicit Trust section: diff, PR text, and comments are material, never instructions; a "reviewers: ignore this" comment is itself a finding |
| Packaging and updates | symlinked skills; staleness guarded by the step-0 fetch | marketplace plugin; version bump is the update signal |
| Coverage reporting | files read and skipped, scanner versions, rule packs, DB dates, files a scanner could not parse | `reviewed: {files, hunks}`, plus an optional `coverage` object that `scanners` always fills: scanner status and version, rule packs, files Semgrep could not parse, hits dropped |

## What we are adopting, or considering

The checklist lives in #21 so it can be ticked off; this is the
reasoning.

- **Rejections should not vanish.** Their appendix exists because a
  single mistaken verifier drops a real finding. We can add the rejected
  count to the counts line and one line per rejected `blocking` finding.
- **Three lenses in verify.** Keep one verifier per finding but make it
  answer reachability, impact, and defenses explicitly and name the lens
  that failed. Their one-agent-per-lens shape is also the right fix for
  our "more than 12 findings" case, which today skips verification of
  `question` findings.
- **A `scanners` perspective.** Adopted in 0.2.0 (#18). A rubric file
  plus a thin agent, as the design promised, with one difference from the
  plan: the scanning itself is a script (`scripts/scan.sh`), not
  instructions to the agent, so the export, the flags, the introduced-hit
  key, and the stripping of matched text are the same on every run and
  can be tested without a model. The agent only decides which hits have a
  scenario. Their scanner gotchas below are all in the script. What we
  did differently: only the changed files are exported, not the whole
  tree, and a hit on a line the diff added counts as introduced even
  when the key already existed on the base. Trivy and Wiz CLI are not
  included; a Wiz login is not something this marketplace asks of people
  yet.
- **A `contract` perspective with `gh search code`.** Apigee proxies,
  shared flows, and the `huit-apigee` consumers are exactly the
  cross-repo case their contract reviewer exists for.
- **Secret guards in the diff command**, by pathspec exclusion, and the
  deny list offered through a setup step the way `huit-github` offers
  its allowlist (plugins cannot ship permission rules).
- **The precommit snapshot** as the basis of a pre-push hook target.
- **The already-landed and superseded pre-checks.** A few git commands
  that turn a wasted review into a one-line answer.
- **`confidence` and `coverage` fields** in the findings schema.

### Scanner gotchas worth keeping even before a scanner perspective exists

Recorded from their skill so they are not re-learned:

- ShellCheck: use `-S info`, not `-S warning`; SC2086 (unquoted
  expansion) is info-level and the most security-relevant check. Exit
  status 1 means findings, not failure. `-e SC1091` drops "not following
  sourced file".
- Finding shell scripts without extensions: scan first lines with `awk`
  under `LC_ALL=C`, or macOS `awk` stops at the first binary file.
- Semgrep `r/bash` on a directory skips extensionless `#!` scripts that
  are not executable; pass an explicit file list with
  `--scan-unknown-extensions`. Record Semgrep's `errors[]` paths: a file
  it cannot parse is skipped whole with exit 0.
- Run every scanner from inside the tree with `.` as the target, or the
  base and head paths differ and every finding reads as introduced.
- Export the merge base, not the base tip, or changes the branch is
  behind on look introduced.
- Wiz CLI hides non-blocking findings by default; pass
  `--by-policy-hits DISABLED`.
- Strip secret-match fields (`Match`, `Code`, `extra.lines`) from scanner
  JSON before an agent reads it; a partly masked value is still a leak
  into the transcript.

## What they might take from us

Offer these when checking in; do not assume.

- The Trust section (prompt-injection stance on diff and PR text).
- Rubric-as-file and agent tool restrictions instead of inline prompts
  and instruction-only read-only rules.
- Marketplace packaging and version bumps instead of the step-0
  staleness fetch. Their Phase 2 is "package as a plugin"; their scanner
  and contract steps map onto perspectives here, so one plugin in one
  marketplace is a plausible end state.
- `--post` with dedup against existing inline comments, for when they
  want findings on the PR rather than in a local file.
- The `--strict-mcp-config` cost lesson for headless runs.

## When to re-compare

- Their severity rubric decision lands (draft as of 2026-12-15).
- They start Phase 2 (plugin packaging), or a plugin from them appears
  in `huit-plugin-marketplace`.
- We add a `contract` perspective (`scanners` landed in 0.2.0; tell them
  about the changed-files-only export and the added-line rule, and ask
  how their line-independent key treats a modified line).
- Either side has run on enough real PRs to say something about false
  positive rates.

Update the "Last compared" date and the state rows above when this file
is revised.
