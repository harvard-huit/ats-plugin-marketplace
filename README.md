# ats-plugin-marketplace

Claude Code plugins for ATS (Administrative Technology Services) at Harvard
University IT, maintained by the AAIS team. This repo is both the marketplace
and the plugins.

This is the **ATS-level** marketplace. HUIT has an org-wide one,
[`harvard-huit/huit-plugin-marketplace`](https://github.com/harvard-huit/huit-plugin-marketplace),
which is where plugins useful across all of HUIT should end up. Plugins here
will move there as it matures; anything ATS-specific stays here. Until a
plugin has moved, install it from here.

| Plugin | What it does | Entry point |
|---|---|---|
| `huit-github` | GitHub access for both of our GitHubs **without a Personal Access Token** | `/huit-github:github-setup` |
| `huit-aws` | Log into HUIT AWS accounts with HarvardKey, from inside Claude Code | `/huit-aws:aws-login [account]` |
| `quiz` | Multiple-choice comprehension checks on the current session or on the repo's gotchas; wrong answers come back until you get them right | `/quiz:session`, `/quiz:project`, `/quiz:review` |
| `huit-apigee` | Pull, push, and inspect Apigee X proxy bundles on the HUIT gateway without clobbering edits or the wrong org | `/huit-apigee:pull`, `/huit-apigee:push`, `/huit-apigee:status` |
| `huit-maestro` | Ask Claude about the Maestro scheduler (job status, why a job is waiting or failed, run history, PagerDuty linkage) with a HarvardKey login and no token | `/huit-maestro:maestro-setup`, then `/mcp` |
| `huit-servicenow-dev` | Ask Claude about ServiceNow records (incidents, changes, requests, CMDB, people, knowledge) as yourself, read-only, **dev tier** against `harvardtest`; VPN required, no token | `/huit-servicenow-dev:servicenow-setup`, then `/mcp` |
| `reviewers` | Code review from several perspectives at once (correctness, security, tests, and ShellCheck and Semgrep when installed), each finding verified before it is reported; a diff, branch, or PR with `review`, a whole repo or directory with `audit` | `/reviewers:review [PR or branch] [perspectives]`, `/reviewers:audit [paths]` |

## Install

This repo is public on github.com, so no GitHub login is needed to add it.
Inside Claude Code:

```
/plugin marketplace add harvard-huit/ats-plugin-marketplace
/plugin install huit-github@ats-plugin-marketplace
/plugin install huit-aws@ats-plugin-marketplace
/plugin install quiz@ats-plugin-marketplace
/plugin install huit-apigee@ats-plugin-marketplace
/plugin install huit-maestro@ats-plugin-marketplace
/plugin install huit-servicenow-dev@ats-plugin-marketplace
/plugin install reviewers@ats-plugin-marketplace
```

Install whichever you need. You approve every command a skill proposes.

## Updates

Claude Code checks marketplaces for updates shortly after a session starts and
tells you to run `/reload-plugins` when something changed, but only if
auto-update is enabled for this marketplace. It is off by default for
non-Anthropic marketplaces: open `/plugin`, find `ats-plugin-marketplace`, and turn
auto-update on. To update by hand:

```
/plugin marketplace update ats-plugin-marketplace
/plugin update huit-github@ats-plugin-marketplace
/plugin update huit-aws@ats-plugin-marketplace
/plugin update quiz@ats-plugin-marketplace
/plugin update huit-apigee@ats-plugin-marketplace
/plugin update huit-maestro@ats-plugin-marketplace
/plugin update huit-servicenow-dev@ats-plugin-marketplace
/reload-plugins
```

## huit-github

Connects Claude to GitHub with OAuth logins you complete in your browser. No
PAT is created or stored.

| Host | Org | How it works |
|---|---|---|
| github.com | `harvard-huit` | GitHub's hosted MCP server, sent the token from `gh auth login` on each connection |
| github.huit.harvard.edu (GHES) | `HUIT` | GitHub's `github-mcp-server` binary run locally, using the token from `gh auth login` |

Run `/huit-github:github-setup` and follow along. It checks what you already
have, installs `gh` (and `github-mcp-server` if you need GHES), and runs
`gh auth login --web` for the host(s) you need. That login is the whole
authentication step; there is no separate `/mcp` login. Restart Claude Code
after a new login so the MCP servers pick it up.

You get MCP tools for issues, pull requests, repos, code search, and Actions on
whichever host(s) you connected (`github` for github.com, `github-huit` for
GHES), with `gh` as a fallback. A one-line nudge at session start tells you if
`gh` is missing a login; it never blocks. The skill can also offer a narrow
read-only `gh` allowlist for your `~/.claude/settings.json`; nothing is added
without your yes.

Requirements: `gh`. For GHES only, `github-mcp-server` on your PATH
(`brew install github-mcp-server` where Homebrew has a bottle for your OS,
otherwise the release binary from `github/github-mcp-server` in `~/.local/bin`;
the skill walks through both).

Admin notes: no admin action is required. Both servers use the token GitHub
CLI's own OAuth app issued at `gh auth login`, which `harvard-huit` already
accepts. This is separate from the GitHub connector setting in claude.ai.
Claude Code's MCP configuration is local to the machine and authenticates
directly against GitHub, not through Anthropic.

### Why `gh auth login` and not an MCP login

You might expect to authenticate in `/mcp`, the way other remote MCP servers
work. That was the first design, and it fails on both hosts for different
reasons.

- **github.com.** Choosing `github` in `/mcp` fails with "Incompatible auth
  server: does not support dynamic client registration". Claude Code's MCP
  OAuth flow registers itself as a client on the fly, and GitHub's
  authorization server does not implement that (Dynamic Client Registration).
  Claude Code's only other option is a pre-registered OAuth app: a client ID
  plus a client secret. That would mean an app to register, an org owner to
  approve it for `harvard-huit` SAML, and a secret to hand to every user,
  which is the kind of shared credential this plugin exists to avoid.
- **GHES.** There is no hosted MCP server for github.huit.harvard.edu at all,
  so the plugin runs `github-mcp-server` locally. That binary can do its own
  device-code login, but only with the OAuth app baked into it, which is
  registered on github.com. Using it against GHES would need an OAuth app
  registered on the GHES instance by an admin.

GitHub CLI already solves both problems: `gh auth login --web` uses GitHub's
own OAuth app, which both hosts accept, issues a short-lived OAuth token
rather than a PAT, and stores it in your keyring. So the plugin reads that
token and passes it along: a `headersHelper` script puts it in the
`Authorization` header for the hosted server, and a wrapper script hands it
to the local binary for GHES. One browser login per host covers both the MCP
tools and the `gh` fallback, and nothing is stored that you did not already
have.

Troubleshooting: if a server shows failed in `/mcp`, run its script by hand to
see why. Find the install path with `claude plugin list --json`
(`installPath`), then `<installPath>/scripts/github-mcp-ghes.sh </dev/null` for
GHES, or `<installPath>/scripts/github-mcp-headers.sh | sed -E 's/Bearer .*/Bearer <redacted>/'`
for github.com (keep the `sed`; the raw output is your token). Usual causes:
no `gh` login for that host, or the GHES binary not on PATH. A 403 mentioning
SAML on github.com means `gh auth refresh --hostname github.com` and
authorizing the token for `harvard-huit`. If `GH_TOKEN` or `GITHUB_TOKEN` is
exported in your shell, `gh` (and therefore both servers) uses that instead of
the keyring login.

## huit-aws

Gets you working AWS CLI credentials for HUIT accounts. HUIT federates
HarvardKey (Okta) straight to IAM roles, so there is no IAM Identity Center and
`aws sso login` does not apply. The skill wraps two tools:

| Tool | Best for | You do | Credentials last |
|---|---|---|---|
| `aws login` (AWS CLI 2.32+), the default | your `default` profile, or one named profile | log into the console in your browser, pick a role, then click once | refreshed every 15 minutes while the console session lives |
| HUIT `aws-login` CLI | every mapped account at once | approve one Okta Verify push | fixed, default 4 hours |

Say "log me into AWS" or run `/huit-aws:aws-login` and the skill opens the
HarvardKey console link, waits for you to pick an account and role, then
attaches `aws login` to that session as your `default` profile. Any saved
profile that points at the same console session is refreshed at the same
time, because `aws login` caches by session, not by profile name. Name a
profile (`/huit-aws:aws-login admints-dev`) to attach under that name
instead, or say "all" for the one-push `aws-login login_all` path. An `aws`
command failing with `ExpiredToken` also triggers it. Every blocking step is
announced before it runs, and it finishes with `aws sts get-caller-identity`.

Profile naming: `aws-login` aliases end in `-login` (`admints-dev-login`);
plain account names (`admints-dev`) and `default` belong to `aws login`.
Static keys in `~/.aws/credentials` win over an `aws login` session under the
same name and make `aws login` refuse that profile, so the skill never runs
`aws-login login <alias>` or `aws-login switch`, both of which write static
keys into `[default]`. If you already have such a `[default]`, the skill asks
you to remove it once.

Requirements: AWS CLI 2.32 or newer for `aws login`; the HUIT `aws-login`
binary (releases on github.huit.harvard.edu, `HUIT/aws-login-saml-cli`) for
the one-push path. The skill can download it for you once `gh` is logged into
GHES. Okta Verify push must be enrolled. `aws-login configure_keyring` once,
in your own terminal, lets the skill run logins without a password prompt.

The skill never reads your credentials files and never prints keys.

## quiz

Three or four multiple-choice questions, answered in Claude Code's select UI,
graded in a sentence each. The point is not the score; it is finding out what
you did not know while it is still cheap to look.

| Skill | Asks about | Say |
|---|---|---|
| `/quiz:session` | what happened in this session: changes you approved without reading, decisions Claude made for you, security-relevant edits, loose ends | "quiz me", "did I miss anything" |
| `/quiz:project` | the gotchas of the repo you are in: rules in `CLAUDE.md`, decisions reversed in git history, setup traps, "do not" comments | "quiz me on this repo", "what should I know before I touch this" |
| `/quiz:review` | only the questions you got wrong before in this project, four at a time, until each is answered right once | "review quiz", "quiz me on what I missed" |

A bare "quiz me" means the session quiz, unless the session was too small to
have anything in it or was spent learning the project rather than changing it;
then you get the project quiz. Claude also offers the session quiz on its own
after a significant change lands. An argument narrows either quiz, e.g.
`/quiz:session security` or `/quiz:project setup`.

**Missed questions come back.** Every wrong answer is written to
`.claude/quiz-missed.local.md` under the project root, as a standalone fact
with a pointer to the evidence. The file is per checkout, never committed
(the plugin adds it to `.git/info/exclude`), and yours to edit or delete.
The next session or project quiz asks three fresh questions and retakes the
oldest open miss as the fourth; a right answer clears it for good. When more
than five are open, the quiz says so once and points at `/quiz:review`.

That file is the only thing any quiz writes. The project quiz reads files and
git history; in a large repo it uses a read-only subagent for the scan.

## huit-apigee

Replaces the `apigee-pull` / `apigee-push` command files that several proxy
repos carried in drifting copies. Three skills, all driven by small shell
scripts you approve one at a time; the Apigee Management API is called with
`gcloud auth print-access-token`, so the only requirement is a `gcloud` login.

| Skill | Does | Say |
|---|---|---|
| `/huit-apigee:pull [proxy] [rev]` | downloads a revision into `<dir>/apiproxy/`, saves the API product next to it, normalizes line endings, records the revision, lists KVMs / shared flows / target servers the proxy depends on | "pull the bundle", "get the latest revision" |
| `/huit-apigee:push [proxy] [env]` | drift check, pre-push hook, lint, server-side validate, diff against the deployed revision, confirm for stage/prod, import, deploy, wait for READY, smoke test through the gateway, rollback offer | "deploy to dev", "push to apigee", "ship it" |
| `/huit-apigee:status [proxy]` | deployed revision per environment across the nonprod, preprod, and prod orgs; gateway hostnames per environment | "what revision is live", "which org is stage in" |

What it refuses to do: overwrite a bundle directory with uncommitted or
untracked changes (commit, stash, or an explicit `--force`), take the org
from gcloud's active project silently (the environment picks the org:
nonprod for dev/test/sand, preprod for stage, prod for prod), zip anything but
`apiproxy/`, or deploy to stage or prod without showing the diff and asking.

Optional `.apigee.json` at the repo root pins the proxy name and bundle
directory (needed when a repo has more than one `apiproxy/`), overrides orgs
and hosts, adds a pre-push command (spec regeneration), smoke routes with
expected status codes, and a post-deploy command. Header values in smoke
routes are `$VAR` references, read from your shell and never printed. Schema:
`plugins/huit-apigee/references/config.md`. The pull skill writes a gitignored
`.apigee-state.json` that the push skill uses to warn when someone else
imported since your last pull.

The plugin also ships `references/apigee-gotchas.md`: the condition-parser
quirks, path-rewrite rules, TargetEndpoint boundary, BasicAuthentication
`AssignTo` trap, and the one import endpoint that works, collected from five
HUIT proxy repos. The push skill reads it whenever an import or deploy fails.
Debug sessions (`trace`) and KVM editing (`kvm`) are planned, not shipped.

Requirements: `gcloud` (logged in; `gcloud auth login --no-launch-browser` on
Cloud9), `curl`, `python3`, `zip`/`unzip`. No apigeecli needed; it remains a
fine alternative for CI (`apigeecli apis create bundle --ovr --wait`).

## huit-maestro

Connects Claude to the Maestro Utility MCP server, which answers questions
about HUIT's Maestro scheduler (IBM Workload Automation) from its own data:
which jobstreams exist in a plan and their status, why a job is waiting or
what failed, recent runs of a job, who submitted an ad-hoc job, the PagerDuty
alert and ServiceNow ticket for a failed run, and the scheduler's engine-side
log of a run from Splunk. Everything is read-only; nothing here can submit,
cancel, or rerun a job.

The plugin is one MCP server declaration and a setup skill. Install it, then
type `/mcp`, pick `maestro`, and choose **Authenticate**: a browser tab opens
on the Maestro Utility sign-in page, you sign in with HarvardKey, click
**Allow** on the consent page, and the tab sends you back. That is the whole
login. There is no client ID, secret, or API key: the server registers Claude
Code as a client on the fly, and the token it issues is yours alone (one hour,
renewed silently for up to 30 days). You can see and revoke every client
holding a token for you under **Connected apps** on the Maestro Utility home
page.

Run `/huit-maestro:maestro-setup` if anything is unclear or the server shows
as needing authentication; it checks for a hand-added duplicate of the server,
walks through `/mcp`, and knows the common failures.

Who it is for: people in the Maestro admins or app-users HarvardKey groups.
Anyone else can complete the sign-in but gets "a maestro role is required" at
the consent step; access is requested the same way as for the Maestro Utility
web app.

If you added `maestro` yourself earlier with `claude mcp add`, remove that
entry after installing the plugin (`claude mcp remove maestro -s user`), or
you will have two copies of every tool. The plugin points at production;
other tiers expose the same path on their own host and can be added by hand
under another name.

Admin notes: the Maestro Utility application is the OAuth authorization
server, in front of HarvardKey. Claude Code's MCP configuration is local to
the machine and authenticates directly against that application, not through
Anthropic. Every tool call is logged server-side with the user and the client
that made it, and rate-limited per token.

## huit-servicenow-dev

Connects Claude to HUIT's hosted ServiceNow MCP server (snow-mcp), **dev
tier**. It answers questions about ServiceNow records from the `harvardtest`
instance: incidents, changes, requests and RITMs, catalog items, CMDB CIs,
people and groups, knowledge articles, approvals, attachments, record history,
and any table your account can see, using the same encoded-query syntax as a
UI list filter. Everything is read-only; the hosted server removes every
create, update, and delete tool. Every call runs as you, under your own
ServiceNow ACLs, so you see exactly what you would see in a list view.

This plugin is temporary. It exists so people can try the dev server now;
when the production server is published it will be in the org-level
[`harvard-huit/huit-plugin-marketplace`](https://github.com/harvard-huit/huit-plugin-marketplace),
and this plugin will be retired with a pointer here. Its name carries `-dev`
so it can never shadow that one.

**You must be on the HUIT cloudadmin VPN**, for the whole login and for every
call. The hostname resolves to private addresses, and the OAuth redirect is
followed by your browser. A quick check:

```
curl https://snow.mcp.dev.cloud.huit.harvard.edu/health
```

`{"status":"ok"}` means you are connected; a hang means VPN, not server.

The plugin is one MCP server declaration and a setup skill. Install it, then
type `/mcp`, pick `service-now`, and choose **Authenticate**: a browser tab
opens on the ServiceNow sign-in page (through HarvardKey SSO), you allow the
consent page, and the tab sends you back. There is no client ID, secret, or
API key: the server registers Claude Code as a client on the fly and proxies
the login to ServiceNow itself, so it never sees your password. The
ServiceNow token is refreshed silently for about 100 days, after which `/mcp`
asks you to sign in again.

Run `/huit-servicenow-dev:servicenow-setup` if anything is unclear or the
server shows as needing authentication; it checks the VPN, looks for a
hand-added duplicate of the server, walks through `/mcp`, and knows the
common failures. Verify with the `whoami` tool: it must return **your**
ServiceNow user, not a service account.

If you added the server yourself earlier with `claude mcp add` (as
`service-now` or `snow`), remove that entry after installing the plugin, or
you will have two copies of every tool.

Admin notes: the snow-mcp server (`harvard-huit/hcdo-ia-snow-mcp`, internal
repo) presents a standard MCP OAuth surface and proxies the authorization-code
flow to the ServiceNow instance's own OAuth endpoints. Claude Code's MCP
configuration is local to the machine and authenticates directly against that
server, not through Anthropic. Per-user ServiceNow tokens are stored encrypted
server-side; the hosted deployment runs read-only and ServiceNow ACLs apply
on top.

## reviewers

A code review from several points of view at once, each run by its own
read-only agent with its own rubric, then merged into one report ordered by
severity. Nothing is changed, posted, or run unless you ask.

```
/reviewers:review                      current branch against the default branch, all perspectives
/reviewers:review 15                   pull request 15
/reviewers:review staged security      only the staged changes, only the security perspective
/reviewers:review 15 --post            one GitHub review on PR 15, inline comments, never a verdict
/reviewers:review --json               the merged findings as JSON, for scripts
/reviewers:review staged scanners      only what ShellCheck and Semgrep say the staged changes introduce

/reviewers:audit                       the whole repo as it stands: scan, then every perspective
/reviewers:audit plugins/huit-apigee   one directory
/reviewers:audit --scan-only           the scanners and nothing else (cheap)
/reviewers:audit src security --ignore 'src/generated/*'
```

| Perspective | Asks |
|---|---|
| `correctness` | Does the code do what it claims for every input it will see? Wrong results, unhandled cases, bad error paths, ordering, contract drift. |
| `security` | Does it let someone do or see what they should not? Secrets, untrusted input reaching a shell or query, checks removed, widened, or missing, trust mistakes in automation. |
| `tests` | What proves the behavior works? Changed or risky behavior with no test, tests that cannot fail, tests weakened to pass. |
| `scanners` | What do the static scanners say, and which hits matter? Runs ShellCheck and Semgrep when they are installed; on a diff, reports only what the change introduces. |

**`review` is for a change, `audit` is for code as it stands.** `review`
hands every perspective the same diff. `audit` has no diff, and a
repository does not fit in one agent's attention, so it works
differently: it runs the scanners first and gives their findings to the
other perspectives as leads; it splits the scope into parts of about
1,500 lines and runs correctness and security on each part; it runs the
tests perspective once across the scope and, when there is more than one
part, a cross-cutting pass for what no single part shows (a contract two
modules disagree on, a credential path that spans files). It tells you
how many agents that is and asks before a run of more than six. Only
`blocking` and `should-fix` findings are verified in an audit. Expect
roughly one to two dollars per agent with verification on: a first run on
a 370-line plugin (four agents plus verifiers) cost about $7.50.

**Scanners are optional.** With neither installed, both skills say so in
one line and the other perspectives run unchanged. To get them:
`brew install shellcheck semgrep` (or your package manager's equivalent;
`jq` is also needed). ShellCheck runs on every shell script, including
extensionless ones found by their `#!` line. Semgrep runs the
`p/security-audit` and `p/owasp-top-ten` rule packs on every text file
and `r/bash` on the shell scripts; it downloads those packs from the
Semgrep registry, with metrics off, and no code leaves your machine. Set
`REVIEWERS_SEMGREP_CONFIG` to a space-separated list to use other packs.
The source text of a flagged line and the message of a secret-detection
rule are stripped before any agent sees the output.

Every finding names the concrete input or state that produces the wrong
outcome; a worry with no scenario is not reported. Each finding is then
checked by a separate verifier agent that tries to knock it down, and only
survivors are shown. Severities are `blocking` (wrong or unsafe as
written), `should-fix` (real, but the common case works), and `question`
(something only the author can settle). Style, formatting, and anything a
linter would catch are never findings.

The rubrics are plain Markdown files in the plugin
(`references/perspectives/`), so a perspective can be tightened without
touching the skill, and the same files are meant to drive a git pre-push
hook and a pull-request workflow later. You can also ask one perspective
directly, as `@reviewers:security`, with a diff command, a PR number, or
a directory or list of files.

Requirements: `git`; `gh` logged in for PR targets and `--post`; for the
`scanners` perspective, `jq` and at least one of `shellcheck`, `semgrep`.

Another HUIT team maintains a similar pre-PR review skill set
(`harvard-huit/hapi-pr-prereview`, private). What the two do differently
and what this plugin is adopting from it is kept in
[docs/reviewers-vs-hapi-pr-prereview.md](docs/reviewers-vs-hapi-pr-prereview.md),
tracked in issue #21.

## Layout

```
.claude-plugin/marketplace.json          the marketplace (seven plugins)
plugins/huit-github/
  .claude-plugin/plugin.json             manifest
  .mcp.json                              github (hosted, headersHelper) + github-huit (wrapper)
  scripts/github-mcp-headers.sh          gh token -> Authorization header for the hosted server
  scripts/github-mcp-ghes.sh             GITHUB_HOST + gh token -> github-mcp-server stdio
  hooks/hooks.json                       SessionStart -> scripts/check-gh-auth.sh
  scripts/check-gh-auth.sh               login nudge, silent when all is well
  skills/github-setup/SKILL.md           the bootstrap walkthrough
plugins/huit-aws/
  .claude-plugin/plugin.json             manifest
  skills/aws-login/SKILL.md              the login walkthrough
plugins/quiz/
  .claude-plugin/plugin.json             manifest
  references/quiz-format.md              question style, asking, grading, the missed list (shared by all three skills)
  skills/session/SKILL.md                what happened in this session
  skills/project/SKILL.md                gotchas of the repo you are in
  skills/review/SKILL.md                 retake what you missed, four at a time
plugins/huit-apigee/
  .claude-plugin/plugin.json             manifest
  scripts/lib.sh                         token file, .apigee.json reader, proxy/org/bundle resolution
  scripts/fetch.sh                       download a revision; refuses to clobber uncommitted edits
  scripts/import.sh                      zip apiproxy/ only, import or --validate
  scripts/deploy.sh                      record previous revision, deploy, poll to READY
  scripts/smoke.sh                       routes from .apigee.json through the gateway host
  scripts/status.sh, hosts.sh            read-only: deployments per org, env-group hostnames
  scripts/lint-bundle.sh                 manifest vs disk, unstepped policies, known-gotcha patterns
  references/config.md                   .apigee.json / .apigee-state.json schema and HUIT defaults
  references/apigee-gotchas.md           the consolidated Apigee knowledge
  skills/pull, push, status/SKILL.md
plugins/huit-maestro/
  .claude-plugin/plugin.json             manifest
  .mcp.json                              maestro (hosted, OAuth with dynamic client registration)
  skills/maestro-setup/SKILL.md          the /mcp walkthrough and troubleshooting
plugins/huit-servicenow-dev/
  .claude-plugin/plugin.json             manifest
  .mcp.json                              service-now (hosted dev snow-mcp, OAuth with dynamic client registration)
  skills/servicenow-setup/SKILL.md       VPN check, /mcp walkthrough, troubleshooting
plugins/reviewers/
  .claude-plugin/plugin.json             manifest
  references/findings-format.md          the finding schema, severities, merge rules, renderings (shared)
  references/target.md                   what an agent is handed: a diff, or a set of files (shared)
  references/perspectives/*.md           one rubric per perspective: correctness, security, tests, scanners
  agents/correctness.md, security.md, tests.md, scanners.md   one read-only agent per rubric
  agents/verify.md                       tries to knock down each finding before it is reported
  scripts/scan.sh                        ShellCheck and Semgrep over a diff (introduced hits only) or a set of files
  scripts/scope.sh                       the text files in a scope with line counts, for planning an audit
  skills/review/SKILL.md                 a change: build the diff target, fan out, merge, verify, render
  skills/audit/SKILL.md                  code as it stands: scan first, split into parts, fan out, merge, verify, render
```

Validate before committing:

```
claude plugin validate .
claude plugin validate plugins/huit-github
claude plugin validate plugins/huit-github/skills
claude plugin validate plugins/huit-aws
claude plugin validate plugins/huit-aws/skills
claude plugin validate plugins/quiz
claude plugin validate plugins/quiz/skills
claude plugin validate plugins/huit-apigee
claude plugin validate plugins/huit-apigee/skills
claude plugin validate plugins/huit-maestro
claude plugin validate plugins/huit-maestro/skills
claude plugin validate plugins/huit-servicenow-dev
claude plugin validate plugins/huit-servicenow-dev/skills
claude plugin validate plugins/reviewers
claude plugin validate plugins/reviewers/skills
```

Bump the plugin's `version` on every change you publish; that field is what
tells installed copies an update exists.
