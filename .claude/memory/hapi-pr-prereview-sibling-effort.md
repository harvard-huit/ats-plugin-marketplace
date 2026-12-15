---
name: hapi-pr-prereview-sibling-effort
description: Another HUIT team's Claude Code review skills (harvard-huit/hapi-pr-prereview, private) overlap with the reviewers plugin; comparison doc and issue #21 exist; check back with them when their rubric lands, they package as a plugin, or we ship scanners/contract perspectives
metadata:
  type: project
---

`harvard-huit/hapi-pr-prereview` (github.com, private, owners in its
CODEOWNERS) is a pre-PR adversarial review skill set built by another
HUIT team, first tested 2026-11-12. It does several things `reviewers`
does not: local scanners diffed between merge base and HEAD, an org-wide
contract reviewer via `gh search code`, three-lens gated verification
with a visible rejection appendix, a precommit snapshot through a
throwaway index, and a container-image release check. We do things it
does not: rubric-as-file with tool-restricted agents, a prompt-injection
Trust section, `--post` with dedup, marketplace packaging.

Compared 2026-12-15. The comparison is `docs/reviewers-vs-hapi-pr-prereview.md`
(linked from the README and CLAUDE.md), the checklist is #21 "reviewers:
what to adopt from hapi-pr-prereview (comparison and checklist)", and the
larger items are #18 "scanners perspective", #19 "contract perspective",
#20 "verify by three lenses". No contact with that team has been made
yet; the check-in is a checklist item on #21.

**Why:** two teams in one org are building the same tool. Their README
says Phase 2 is "package as a plugin", and their scanner and contract
steps map onto perspectives here, so the efforts could converge in one
marketplace (see #9). Nobody will remember to look unless something
prompts it.

**How to apply:** when `reviewers` gains a perspective or the verify
pass changes, re-read the doc's "When to re-compare" list and update the
"Last compared" row. When a session touches `huit-plugin-marketplace` or
#9, check whether a plugin from that team has appeared there. Before
proposing a merge of the two efforts, check in with the owners first
(the checklist item on #21). Keep anything written about the private
repo process-level: no account IDs, hostnames, or people, because this
repo is public. Related: [[headless-plugin-dir-testing]].
