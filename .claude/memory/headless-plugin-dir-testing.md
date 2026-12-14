---
name: headless-plugin-dir-testing
description: Test an uncommitted plugin's skills and agents with `claude -p --plugin-dir plugins/<name> --strict-mcp-config`; never `--bare` (it drops the claude.ai login); without `--strict-mcp-config` every subagent inherits the session's MCP tool lists and the budget goes to cache writes
metadata:
  type: project
---

Verified 2026-12-14 on Claude Code 2.1.267 while building `reviewers`
(issue #16). The marketplace registration on a dev machine is usually
pinned to the `dev` ref, so working-tree edits never reach an installed
copy; `--plugin-dir` loads the plugin straight from the checkout, and a
skill invocation in the prompt (`"/reviewers:review 15"`) runs it. Plugin
agents launch under `<plugin>:<agent>` and `${CLAUDE_PLUGIN_ROOT}` expands
in their bodies.

Two flags decide whether the run works at all:

- **`--bare` breaks the login.** It answers "Not logged in · Please run
  /login" even though `claude auth status` shows a claude.ai login; it
  expects an API key in the environment. Leave it off.
- **`--strict-mcp-config` keeps the base context small.** Without it the
  headless session loads every MCP server from the person's settings
  (claude.ai connectors, plugin servers), which put 87k tokens in the
  top-level context and 38k in each subagent's; a run with
  `--max-budget-usd 4` died in 41 seconds on cache writes before any
  agent finished. With it, the same review of a 960-line PR completed for
  about $10 with the verify pass on.

Useful companions: `--permission-mode dontAsk` with an explicit
`--allowedTools` list of read-only patterns (`Bash(git diff *)`, `Bash(gh
pr diff *)`, ...), `--max-turns`, `--max-budget-usd`, and `--output-format
stream-json --verbose` into a file so the subagent launches
(`"subagent_type":"<plugin>:<agent>"`) and the paths they read can be
grepped afterwards.

**Why:** the alternative is committing and pushing to `dev` for every
iteration, and the first failed run looked like a plugin bug when it was
only the budget.

**How to apply:** any time a plugin here gains a skill or agent, exercise
it this way before the commit; for a future git hook or CI runner, bake
`--strict-mcp-config` into the command. Related: [[local-install-shadows-synced-plugin]].
