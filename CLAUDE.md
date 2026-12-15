# ats-plugin-marketplace

A self-hosting Claude Code plugin marketplace for ATS (Administrative
Technology Services) at HUIT, maintained by the AAIS team (a team within ATS
that supports all of ATS). Repo: `harvard-huit/ats-plugin-marketplace`
(github.com, **public** by decision on 2026-09-25, see the visibility item
under open questions). Marketplace name: `ats-plugin-marketplace`. It sits
one level below the HUIT-wide `harvard-huit/huit-plugin-marketplace`; see
"Relationship to huit-plugin-marketplace" below. It holds seven plugins: `huit-github`, which gives
people a working GitHub integration **without creating or storing a Personal
Access Token**, `huit-aws`, which logs people into HUIT AWS accounts via
HarvardKey (see "huit-aws plugin" below), `quiz`, multiple-choice
comprehension checks on the current session or a repo's gotchas (see "quiz
plugin" below), `huit-apigee`, pull/push/status for Apigee X proxy
bundles (see "huit-apigee plugin" below), `huit-maestro`, the Maestro
Utility MCP server over OAuth (see "huit-maestro plugin" below), and
`huit-servicenow-dev`, the dev tier of HUIT's hosted ServiceNow MCP server,
temporary until prod lands in the org marketplace (see "huit-servicenow-dev
plugin" below), and `reviewers`, code review from several perspectives at
once, each a rubric file plus a read-only agent, over a diff
(`/reviewers:review`) or a whole repo (`/reviewers:audit`) (see
"reviewers plugin" below). Onboarding is two slash commands per plugin.

Status (2026-09-19): restructured to `plugins/<name>/`, both plugins validate
and install locally. The GHES path is verified end to end. Nothing is committed
or published yet.
Status (2026-09-20): the github.com path no longer uses the hosted server's
own OAuth (`/mcp` login fails, see decision 2). It now reuses `gh`'s token via
a `headersHelper` script; `huit-github` bumped to 0.3.0.
Status (2026-09-25): renamed from `huit-claude-plugins` to `huit-agent-plugins`
(repo, marketplace name, local checkout) before anyone else installs it, so
the name is vendor-neutral. Versions bumped to 0.3.1 / 0.1.1 for the new
`repository` URL. Still not announced to the org.
Status (2026-09-25, later): added the `quiz` plugin (0.1.0) with `session`
(moved from JaZahn's personal `session-quiz` skill) and a new `project` skill.
Committed as 197a9d9 and pushed to `main` 2026-09-26; the personal
`session-quiz` was deleted the same day. Two copies exist on JaZahn's
machine: the marketplace install in `~/.claude/plugins/cache/` (the one that
loaded on 2026-09-26) and `quiz@synced` from claude.ai plugin sync. They
carry the same version; if they ever diverge, the cache copy is the one
`/plugin update` refreshes.
Status (2026-09-26): `huit-aws` 0.2.0. The `aws-login` skill now defaults to
`aws login` into the `default` profile (person picks any role in the console)
and refreshes saved profiles that share the session; `login_all` is the
"all" path only. Committed as 0952f0b.
Status (2026-09-28): a `huit-slack` plugin was designed and its Slack app
**rejected** by the Harvard Slack Grid admins. Not built. See "huit-slack
(rejected)" below and issue #2.
Status (2026-09-29): added the `huit-apigee` plugin (0.1.0) from issue #5
with `pull`, `push`, `status` skills, eight scripts, and two references.
`trace` and `kvm` deferred. Scripts tested live read-only against
`ats-snow-proxy` (fetch, dirty-tree refusal, validate-only import, status,
hosts, smoke); no revision was created and nothing was deployed. Committed as
417d832 on `dev`, merged to `main` via PR #6 and released the same day
(tag v1.0.3). The five proxy repos are not migrated yet, and the plugin has
not yet been installed from the marketplace on any machine.
Status (2026-09-30): renamed from `huit-agent-plugins` to
`ats-plugin-marketplace` (repo, marketplace name, local checkout, project
memory dir) to align with the org-level `huit-plugin-marketplace` and scope
this one to ATS. Plugin versions bumped (0.3.2 / 0.2.1 / 0.1.1 / 0.1.1) for
the new `repository` URL. Still not announced to the org.
Status (2026-09-30, later): claude.ai marketplace sync **skipped**
`huit-github` because it shipped a top-level `bin/` directory (see the
convention below). Both wrapper scripts moved to `scripts/`; `huit-github`
bumped to 0.3.3.
Status (2026-10-06): added the `huit-maestro` plugin (0.1.0) from issue #4:
one `.mcp.json` entry pointing at the prod Maestro Utility MCP endpoint and a
`maestro-setup` skill. No scripts, no hooks. Uncommitted; the verification
gate in issue #4 (a real `/mcp` authenticate plus `list_plans` from the
installed plugin) is still open.
Status (2026-10-04): `huit-apigee` 0.1.2 adds the "gcloud login on networks
that filter YouTube" gotcha (Google Workspace sign-in needs
`accounts.youtube.com`; the Harvard VPN's dynamic tunnel exclusion sends it
out the local network), a trigger phrase on the `status` skill so a reported
`gcloud auth login` failure loads it, and a heads-up at every "no login" step.
Status (2026-10-13): added the `huit-servicenow-dev` plugin (0.1.0) from
issue #12: one `.mcp.json` entry (`service-now`) pointing at the dev snow-mcp
endpoint and a `servicenow-setup` skill. Same shape as `huit-maestro`.
Endpoint probed live (401 + RFC 9728 metadata, DCR, scope `table_read`).
Pushed to `origin/dev` as 6817f10 the same day; installed and authenticated
on JaZahn's machine by 2026-10-31; no PR or release yet.

Status (2026-11-19): `quiz` 0.2.0 records missed questions locally and
retakes them (issue #14); new `review` skill. See "quiz plugin" below.
Committed as a299081, merged to `main` via PR #15 and released as v1.1.1
the same day; claude.ai sync picked up 0.2.0 within ten minutes of the
release.
Status (2026-12-14): added the `reviewers` plugin (0.1.0) from issue #16:
three perspective rubrics with one read-only agent each, a `verify` agent,
and the `/reviewers:review` orchestrator skill. See "reviewers plugin"
below. Committed as 5033b51, merged to `main` via PR #17 and released as
v1.2.0 the same day.
Status (2026-12-15): compared `reviewers` with another HUIT team's
`hapi-pr-prereview`; comparison in `docs/reviewers-vs-hapi-pr-prereview.md`,
checklist in issue #21, larger items #18, #19, #20. See "Relationship to
`hapi-pr-prereview`" under the reviewers plugin.
Status (2026-12-15, later): `reviewers` 0.2.0 from issues #18 and #22:
agents take a target (a diff or a set of files), a `scanners` perspective
over `scripts/scan.sh` (ShellCheck, Semgrep), and a second skill,
`/reviewers:audit`, for code as it stands. Both skills run headless from
the working tree. Uncommitted, not released. See "Targets, scanners, and
audit (0.2.0)" under the reviewers plugin.

@.claude/memory/INDEX.md

## Relationship to huit-plugin-marketplace

`harvard-huit/huit-plugin-marketplace` (github.com, **private** as of
2026-09-30, owned by someone else in the org) is the HUIT-wide marketplace.
On 2026-09-30 it held only two `example-*` entries, a README, a CLAUDE.md,
and `servers/*/server.yaml` sources. Its design differs from this repo: it
is a data store for MCP-server plugins serving both Claude Code and Codex,
with generation and PRs produced by a separate submission MCP server
(`harvard-huit/huit-plugin-marketplace-submit`) rather than by editing the
repo directly. Its README calls it "exploration".

Plan (JaZahn, 2026-09-30):

1. **Done:** rename this repo to `ats-plugin-marketplace` and scope it to
   ATS, so the two names read as a hierarchy rather than as competitors.
2. **Later:** migrate plugins that make sense HUIT-wide into
   `huit-plugin-marketplace` and keep ATS-specific ones here. That might end
   up being everything; decide when the org one is real. What "ATS-specific"
   means is not settled yet. Watch for the submission-server workflow and
   the Codex `plugin.json` requirements noted under decision 1 before
   proposing a migration.

When a plugin moves, leave a pointer in this README and bump nothing here;
users re-install from the other marketplace.

## Why this exists

- The org has not approved the GitHub connector in claude.ai. That is a Claude
  admin setting for claude.ai; Claude Code's MCP config is separate and local.
  Adding GitHub's MCP server here does OAuth directly against GitHub, not through
  Anthropic. Be transparent with the admins about this rather than treating it as
  a workaround. Ask before publishing to the org.
- Current practice is PAT-based (`GITHUB_PAT`, `GITHUB_HUIT_PAT` in
  `~/.claude/.credentials.env`). PATs are long-lived, over-scoped, and each person
  has to make and guard their own. Goal is zero PATs for plugin users.

## Two GitHubs, two auth paths

| Host | Org | Hosted MCP server (token from `gh` via `headersHelper`) | `gh` device-flow login | Local MCP binary |
|---|---|---|---|---|
| github.com | `harvard-huit` (SAML SSO) | yes, primary path | yes | not needed |
| github.huit.harvard.edu (GHES 3.19) | `HUIT` | **no** (GHES has no remote hosting) | yes, verified 2026-09-19 | yes, via `GITHUB_HOST` |

Some repos are live on GHES while the github.com copy is a stale mirror. Check
`pushed_at` on both before assuming which is canonical. Cross-instance `#N`
references do not auto-link.

## Design decisions (made 2026-09-19)

1. **One repo is both the plugins and the marketplace.** `.claude-plugin/marketplace.json`
   at the root lists each plugin with `"source": "./plugins/<name>"`. Users run
   `/plugin marketplace add harvard-huit/ats-plugin-marketplace` then
   `/plugin install <name>@ats-plugin-marketplace`. Naming history: started as
   `huit-github-plugin`; renamed 2026-09-19 to `huit-claude-plugins` so the
   marketplace can grow beyond GitHub (the same day `huit-github` moved from
   the repo root to `plugins/huit-github/`, version 0.1.0 to 0.2.0, when
   `huit-aws` was added); renamed 2026-09-25 to `huit-agent-plugins` to drop
   the vendor name; renamed 2026-09-30 to `ats-plugin-marketplace` to sit
   under the org-level `huit-plugin-marketplace` (see "Relationship to
   huit-plugin-marketplace"). GitHub redirects the old repo URLs, but the
   marketplace *name* does not redirect: a `known_marketplaces.json` entry
   for `huit-agent-plugins` keeps working via the URL redirect yet shows the
   old name, and the claude.ai account-level marketplace entry must be
   re-pointed by hand. The marketplace name is baked into every user's
   install command and local registration, so **do not rename again** once
   anyone else has added it.
   **Codex / Agent Plugins (checked 2026-09-25):** OpenAI's Codex reads the
   same `skills/<name>/SKILL.md` layout and accepts
   `.claude-plugin/marketplace.json` as a legacy fallback, so a Codex port of
   this repo is plausible but not "just an extra directory". Codex wants a
   root `plugin.json` in the vendor-neutral Agent Plugins schema
   (agent-plugins.org; steering committee is Amazon, Cursor, Microsoft,
   OpenAI, Vercel, not Anthropic) and a root `mcp.json`. It has no
   `headersHelper` and no `${CLAUDE_PLUGIN_ROOT}`, and declares hooks under
   an `extensions.com.openai` namespace. The GHES-style stdio wrapper that
   reads the token from `gh` is the pattern that would port; keep it.
2. **github.com path is GitHub's hosted MCP server over HTTP, authenticated
   with `gh`'s token through a `headersHelper`.** Declared in plugin-root
   `.mcp.json` as `{"type": "http", "url": "https://api.githubcopilot.com/mcp/",
   "headersHelper": "${CLAUDE_PLUGIN_ROOT}/scripts/github-mcp-headers.sh"}`. The
   helper prints `{"Authorization":"Bearer <gh auth token>"}`; Claude Code runs
   it on every connection and again after a 401/403. `${CLAUDE_PLUGIN_ROOT}` is
   documented as expanded in `url`, `headers`, and `headersHelper`.
   **The server's own OAuth does not work from Claude Code** (hit 2026-09-20):
   GitHub's authorization server has no Dynamic Client Registration, so
   choosing `github` in `/mcp` fails with "Incompatible auth server: does not
   support dynamic client registration". Claude Code's alternative is a
   pre-registered `oauth.clientId` plus a client secret, which would mean an
   OAuth app registration and a secret to distribute; the `gh` token needs
   neither. Verified 2026-09-20 that the hosted server answers `initialize`
   with 200 given a `gh`-stored token and 401 without one. Caveat: the token
   in this machine's keyring for github.com is a classic PAT (`ghp_`, pasted
   in at some point), so acceptance of a device-flow `gho_` token is expected
   but not yet observed. No org-owner approval of an OAuth app is needed on
   this path; SAML authorization of the `gh` token (`gh auth refresh`) is the
   only per-person step.
3. **GHES path is the local `github-mcp-server` binary behind a wrapper script.**
   `scripts/github-mcp-ghes.sh` sets `GITHUB_HOST=https://github.huit.harvard.edu`,
   pulls the token from `gh auth token --hostname github.huit.harvard.edu`, and
   execs `github-mcp-server stdio`. The binary is on Homebrew (`github-mcp-server`,
   1.12.x at time of writing) and Docker. No PAT: the token comes from `gh`'s
   OAuth device-flow login.
4. **A `github-setup` skill does the bootstrap.** It checks for `gh` and the MCP
   binary, offers the install commands (brew on Mac, apt/dnf otherwise), runs
   `gh auth login --hostname <host> --web` for whichever host the person needs.
   No `/mcp` login on either host; both servers read the `gh` token. A skill
   cannot install anything itself; it instructs Claude, and the user approves
   each command.
5. **A `SessionStart` hook nudges, never blocks.** `hooks/hooks.json` runs a
   script that checks `gh auth status` for both hosts and prints a one-line hint
   if either is missing. It must exit 0 quickly and be silent when all is well.
6. **Permissions are NOT shipped in the plugin.** Plugin-root `settings.json`
   only supports `agent` and `subagentStatusLine`; permission keys are rejected.
   So the plugin cannot pre-allow `Bash(gh *)`. Instead the setup skill offers to
   add a narrow read-only allowlist to the user's `~/.claude/settings.json`
   (e.g. `Bash(gh pr view *)`, `Bash(gh pr list *)`, `Bash(gh issue view *)`,
   `Bash(gh issue list *)`, `Bash(gh repo view *)`, `Bash(gh api *)` read-only).
   Writes should keep prompting. Never allow bare `Bash(gh *)`.
7. **`gh` is the fallback when MCP tools are unavailable.** Skill guidance should
   prefer MCP tools when the server is connected and fall back to `gh` otherwise,
   so the plugin still works for someone who only did the `gh` login.

## Layout

```
ats-plugin-marketplace/
├── .claude-plugin/
│   └── marketplace.json      # name: ats-plugin-marketplace, plugins: huit-github, huit-aws, quiz, huit-apigee, huit-maestro, huit-servicenow-dev
├── plugins/
│   ├── huit-github/
│   │   ├── .claude-plugin/plugin.json   # name, version, description, author, repository
│   │   ├── .mcp.json                    # github (hosted http, headersHelper) + github-huit (wrapper script)
│   │   ├── scripts/github-mcp-headers.sh # gh auth token -> {"Authorization":"Bearer ..."} for the hosted server
│   │   ├── scripts/github-mcp-ghes.sh    # GITHUB_HOST + gh auth token -> github-mcp-server stdio
│   │   ├── hooks/hooks.json             # SessionStart -> scripts/check-gh-auth.sh
│   │   ├── scripts/check-gh-auth.sh
│   │   └── skills/github-setup/SKILL.md # install gh / MCP binary, device-flow login per host, /mcp, allowlist
│   ├── huit-aws/
│   │   ├── .claude-plugin/plugin.json
│   │   └── skills/aws-login/SKILL.md    # aws-login login_all or aws login attach; see design below
│   ├── quiz/
│   │   ├── .claude-plugin/plugin.json
│   │   ├── references/quiz-format.md    # shared: writing questions, asking, grading, missed list
│   │   ├── skills/session/SKILL.md      # /quiz:session, the default "quiz me"
│   │   ├── skills/project/SKILL.md      # /quiz:project, gotchas of the repo
│   │   └── skills/review/SKILL.md       # /quiz:review, retake the missed list four at a time
│   ├── huit-apigee/
│   │   ├── .claude-plugin/plugin.json
│   │   ├── scripts/                     # lib, fetch, import, deploy, smoke, status, hosts, lint-bundle
│   │   ├── references/config.md         # .apigee.json / .apigee-state.json, verified HUIT org+host table
│   │   ├── references/apigee-gotchas.md # consolidated Apigee knowledge from five proxy repos
│   │   └── skills/{pull,push,status}/SKILL.md
│   ├── huit-maestro/
│   │   ├── .claude-plugin/plugin.json
│   │   ├── .mcp.json                    # maestro: http, prod Maestro Utility /maestro-util/mcp, OAuth via /mcp
│   │   └── skills/maestro-setup/SKILL.md # /mcp walkthrough, duplicate-server check, troubleshooting
│   ├── huit-servicenow-dev/
│   │   ├── .claude-plugin/plugin.json
│   │   ├── .mcp.json                    # service-now: http, dev snow-mcp /mcp (VPN-only), OAuth via /mcp
│   │   └── skills/servicenow-setup/SKILL.md # VPN check, duplicate check (service-now, snow), /mcp, troubleshooting
│   └── reviewers/
│       ├── .claude-plugin/plugin.json
│       ├── references/findings-format.md       # finding schema, severities, merge rules, three renderings
│       ├── references/target.md                # what an agent is handed: `diff` or `files`, one labelled block
│       ├── references/perspectives/{correctness,security,tests,scanners}.md  # one rubric per perspective
│       ├── agents/{correctness,security,tests,scanners}.md  # thin read-only agents; each reads its rubric, the format, the target
│       ├── agents/verify.md             # adversarial check of one finding; verdict confirmed/plausible/rejected
│       ├── scripts/scan.sh              # ShellCheck + Semgrep; `diff` (introduced hits only) or `files`; JSON out
│       ├── scripts/scope.sh             # text files in a scope with line counts (audit planning; scan.sh files mode)
│       ├── skills/review/SKILL.md       # /reviewers:review: build the diff target, fan out, merge, verify, render
│       └── skills/audit/SKILL.md        # /reviewers:audit: scope, scan first, parts, fan out, merge, verify, render
├── docs/
│   └── reviewers-vs-hapi-pr-prereview.md  # living comparison with the other HUIT review effort; update when either side changes
├── README.md                 # user-facing: install, updates, one section per plugin
├── CLAUDE.md                 # this file
└── .claude/memory/INDEX.md   # committed project memory (portable across machines)
```

Inside each plugin, only `plugin.json` lives in `.claude-plugin/`; everything
else is at that plugin's root. Use `"${CLAUDE_PLUGIN_ROOT}"/scripts/... ` (quoted)
in hook commands and `.mcp.json` so paths resolve after install. Skill `name`
in frontmatter is the invocation name (`/<plugin>:<skill>`); keep it stable.

## Open questions to settle first

- [x] **Does `gh auth login --hostname github.huit.harvard.edu --web` work?**
      Yes (verified 2026-09-19, gh 2.96.0): `gh api --hostname
      github.huit.harvard.edu user` returns the login, and `GH_HOST=... gh
      release download` works. The `Authorization: Bearer` 401 applies only to
      classic PATs, not to OAuth tokens from device-flow login. GHES shows
      3.19 in its API docs URL now, not 3.17.
- [x] **Does the local `github-mcp-server` work against that GHES with the `gh` token?**
      Yes (verified 2026-09-19, binary 1.12.2): the wrapper started with
      `host=https://github.huit.harvard.edu`, and `get_me` plus
      `search_repositories` succeeded over stdio using the `gh` OAuth token.
- [ ] **Does the hosted server need a Copilot license or org policy?** Nothing
      documented says so. It answered JaZahn's `gh`-stored token on 2026-09-20;
      still confirm with an account that has no Copilot seat.
- [x] **Who authorizes the OAuth app for `harvard-huit` SAML?** Moot as of
      2026-09-20: the hosted server's OAuth flow is unusable from Claude Code
      (no DCR), and the `gh`-token path uses GitHub CLI's own OAuth app, which
      the org already accepts wherever `gh` works against it.
- [ ] **Does a device-flow `gho_` token work with the hosted server?** Expected
      yes; verify by running `gh auth login --hostname github.com --web` on a
      machine whose keyring holds a PAT, then checking `/mcp` shows `github`
      connected.
- [x] **Where does the marketplace repo live, and at what visibility?** github.com
      `harvard-huit/ats-plugin-marketplace` (was `huit-agent-plugins` until
      2026-09-30), **public** (decided 2026-09-25 by
      JaZahn). Internal was the original intent, but it would force a
      SAML-authorized github.com login before `/plugin marketplace add`, and
      the goal is that anyone can install regardless of `harvard-huit` org
      access. Basis: a scan of every tracked file and the full commit history
      found no tokens, keys, or account IDs; the org permits member-created
      public repos; write access is unchanged by visibility. Known
      disclosures accepted as non-secret: the GHES hostname (public DNS), the
      Okta embed link (useless without HarvardKey; mention it to HUIT
      security), the `admints-dev` example alias and the
      `*-standard-saml-poweruser-iam-role` naming pattern. Follow-ups: add a
      license (public with no license is all-rights-reserved), tell the
      admins before announcing, consider branch protection on `main`, and
      optionally swap `admints-dev` for a generic placeholder in user-facing
      files.
- [x] **Does the local server's OAuth device-code fallback work for GHES?**
      Only with an OAuth App or GitHub App registered on the GHES instance and its
      client ID passed via `GITHUB_OAUTH_CLIENT_ID`; the baked-in app is github.com
      only. That is an admin ask we do not need, so the wrapper keeps using `gh`.

## huit-aws plugin

Log into HUIT AWS accounts from Claude Code. Wraps two tools rather than
replacing either: the HUIT `aws-login` binary (SAML via HarvardKey + Okta Verify
push; canonical repo `HUIT/aws-login-saml-cli` on GHES, github.com mirror
`harvard-huit/aws-login-saml-cli`) and the native `aws login` command (AWS CLI
2.32.0+). Skill first, hook second. The skill lives at
`plugins/huit-aws/skills/aws-login/SKILL.md` and is invoked as
`/huit-aws:aws-login <account>`. It was drafted as a personal skill on
2026-09-19 and moved here the same day; the personal copy was deleted so there
is one source of truth.

### Facts established 2026-09-19 (do not re-derive)

- **`aws sso login` does not apply.** HUIT federates SAML straight to IAM roles
  (`*-standard-saml-poweruser-iam-role`); there is no IAM Identity Center.
- **IAM SAML federation is IdP-initiated only.** AWS's sign-in page cannot
  redirect to Okta, so `aws login`'s "sign in to new session" button lands on the
  IAM-user page and is a dead end for us. There is no config key that accepts an
  IdP URL. `login_session` is an identity ARN
  (`arn:aws:sts::<acct>:assumed-role/<role>@<region>/<user>`), not a location.
- **The working `aws login` flow is: console session first, then attach.** Open
  the Okta embed link, finish HarvardKey and pick the role, then run
  `aws login --profile <alias>` and select the existing session in the browser.
  Confirmed working for one role; the role therefore already carries the
  `SignInLocalDevelopmentAccess` policy that `aws login` requires.
- **Okta embed link is per-app, not per-user**, so one URL serves everyone in
  HUIT with the AWS console app:
  `https://login.harvard.edu/home/harvard_awsconsole_1/0oa1u9wgsl3Ca8aIO1d8/aln1u9wlto0AtKDqe1d8`.
  Keep it as one named constant in the skill.
- **Trade-off between the two tools.** `aws-login login_all` gets every mapped
  profile from a single Okta push (best for multi-account). `aws login` needs
  one console login per role but refreshes credentials every 15 minutes for the
  life of the console session, bounded by the role's max session duration (best
  for a long single-role session). Console multi-session allows up to five role
  sessions in one browser, so several `aws login --profile` attachments are
  possible without logging out.
- **Both tools block on out-of-band action** (push approval or browser click).
  The skill must say so and not treat a long-running command as a hang.
- **`aws-login` surface (v2.0.x).** Subcommands: `login [alias]`, `login_all`,
  `list`, `list-role-map`, `switch <alias>`, `assume <alias>`,
  `configure_keyring`. Flags: `-version`, `-show-config` (prints the loaded
  config as JSON, creates an empty config file if none), `-h`, `-v`, `-t`,
  `-keyring=false`, `-d` (prints credentials, never use). **Bare `aws-login` is
  `login`**, which prompts for a password and a role picker. Config path is
  `~/Library/Application Support/huit_aws/config.json` on macOS and
  `~/.config/huit_aws/config.json` on Linux. Releases: 2.0.3 (2025-06, what is
  installed here), 2.0.4 (2026-05-19, latest stable), 2.1.0-beta1 (2026-06,
  adds browser `-passkey` login; prerelease). Local checkout at
  `~/workshop/aws-login-saml-cli` is at the 2025-06-09 commit.
- **Interactive prompts cannot be answered from Claude's Bash tool.** The
  `Enter Password:` prompt (no keyring), `login` without an alias (role picker),
  and `aws login --remote` (paste a code) all need the person's own terminal.
  With `configure_keyring` done, `login_all` needs only the push approval and
  runs fine from Claude.
- **Credential precedence gotcha (verified in bundled botocore, awscli 2.36.49).**
  Profile providers run in this order: web-identity, sso, shared-credentials-file,
  login, custom-process, config-file. So a `[<alias>]` stanza that `aws-login`
  wrote in `~/.aws/credentials` beats `login_session` for the same profile name in
  `~/.aws/config`, and once those static keys expire the profile fails with
  `ExpiredToken` even though the `aws login` session is healthy.
- **`aws login` auto-refresh confirmed 2026-09-19.** With
  `AWS_SHARED_CREDENTIALS_FILE=/dev/null` the `default` profile (where the test
  `login_session` landed, because `aws login` was run without `--profile`)
  resolved via the login provider and the cache expiry advanced by 15 minutes.
- **`gh release download` from GHES works** now that `gh` holds a GHES OAuth
  login, so the skill can offer the `aws-login` install without curl or a PAT.

### Facts established 2026-09-26 (from awscli 2.36.49 and aws-login source, do not re-derive)

- **`aws login` caches by session, not profile.** The cache file is
  `~/.aws/login/cache/<sha256(login_session ARN)>.json`
  (`botocore.utils.generate_login_cache_key`). Every profile whose
  `login_session` equals the same ARN reads the same cache, so one attach
  refreshes all of them. The ARN is stable per person, role, and region.
- **`aws login` refuses a profile with static keys**, error `Profile 'X' is
  already configured with Access Key credentials`. The check reads
  `session.full_config`, which merges `~/.aws/credentials` into the profile
  map, so an `aws-login` stanza under the same name blocks it.
- **`aws login` writes `[default]` in `~/.aws/config`** when the profile is
  `default` (`[profile X]` otherwise), plus `region` only if it had to prompt.
  It honors `AWS_PROFILE` when `--profile` is absent, so the skill always
  passes `--profile`.
- **Overwriting an existing `login_session` prompts `(y/n)` on stdin.** From
  Claude's Bash tool that is EOF and a traceback; `printf 'y\n' | aws login
  --profile X` answers it. The prompt is skipped when the ARN is unchanged.
- **`aws logout --profile X`** deletes only the cache file for X's session
  (which other profiles may share); it does not remove `login_session` from
  the config, so it does not avoid the prompt above.
- **`aws-login` and `default`:** `login <alias>` and `switch <alias>` write
  static keys into `[default]` in `~/.aws/credentials` (`commands.go`
  `SaveAwsCredentials` with a default credential, and `switchRoles`).
  `login_all` passes `nil` and writes only the mapped aliases. So the skill
  runs `login_all` but never `login <alias>` or `switch`. The empty
  `[DEFAULT]` (uppercase) seen in some credentials files is a leftover of the
  ini library's special section; harmless.
- `aws configure get login_session --profile X` reads the key without opening
  the config file by hand (exit 1 when absent); `aws configure list-profiles`
  lists names from both files.

### Skill design (`skills/aws-login/SKILL.md`)

- Two branches, chosen by the request (changed 2026-09-26 by JaZahn; before
  that, no alias meant `login_all`):
  - **Default, `aws login` (branch B):** no profile named means target
    `default`; the person picks any account and role on the Okta role
    chooser. A named profile means `--profile <name>`. Flow: check the target
    for static keys and an existing `login_session`, `open <okta-url>` (Mac)
    or print the URL (Linux), end the turn, then on their go-ahead run
    `aws login --profile <target>` (piping `y` if a session is being
    replaced), verify with STS, then compare the new `login_session` against
    every profile from `aws configure list-profiles`: same ARN means already
    refreshed (say so, verify); a plain-name profile for the same account
    with a different or no session gets an offered `aws login --profile
    <name>` (one click, same console session); a `<name>-login` static alias
    cannot be refreshed this way, offer branch A. On a host without a browser
    (Cloud9) use `aws login --remote`.
  - **Branch A, `aws-login login_all`:** "all", "everything", several
    aliases, or `aws-login` asked for by name; also the fallback when `aws
    login` is unavailable.
- Always finish with `aws sts get-caller-identity --profile <alias>`.
- Read aliases from `aws-login list-role-map`; never hardcode a person's
  aliases or account IDs in the plugin.
- Never run `aws-login switch` or `aws-login login <alias>`: both write static
  keys to `[default]`, which shadows and then blocks the `aws login` default
  session (see the 2026-09-26 facts). A `[default]` with static keys is the
  one edit the skill asks the person to make.
- **Profile naming convention (decided 2026-09-19 by JaZahn):** `aws-login`
  aliases in `profile_map` end in `-login` (`admints-dev-login`), and `aws
  login` sessions use the plain account name (`admints-dev`). This avoids the
  precedence gotcha above. The skill checks for a static stanza under the plain
  name before attaching and, if one exists, offers to rename the aliases in the
  config rather than attaching under a colliding name.
- `aws-login` on macOS reads only `~/Library/Application Support/huit_aws/config.json`.
  `~/.huit_aws/config` (1.x) and `~/.config/huit_aws/config.json` may linger
  from older installs and are ignored there; the skill says so. The timeout
  key is `default_timeout_secs`; `default_timeout_sec` is silently ignored.
- The skill never edits `~/.aws/config` or `~/.aws/credentials` and never reads
  the credentials file or `~/.aws/login/cache/`; validity is checked with STS.

### To do

- [x] Draft the skill (2026-09-19), move `huit-github` to `plugins/huit-github/`
      and add `plugins/huit-aws/` (same day; `huit-github` bumped to 0.2.0).
- [ ] Use the skill against real logins for a while before publishing. Still
      unverified: whether `aws login --profile <new-name>` creates a
      `[profile ...]` stanza in `~/.aws/config` for a name that does not exist
      yet, and whether it writes `region`.
- [x] Next `aws-login login_all` should write `*-login` stanzas only; confirmed
      from source 2026-09-26: `login_all` writes only mapped aliases. The
      `[default]` static stanza comes from `login <alias>` or `switch`.
- [ ] Exercise the new default flow end to end: remove the static `[default]`
      from `~/.aws/credentials`, run `aws login --profile default` with a
      different role than the one currently in `default` (the `printf 'y\n'`
      path), and confirm `admints-<x>` reports "same session (refreshed)".
- [ ] Test the single-alias branch on Cloud9: no `open`, must fall back to the
      printed URL and `aws login --remote`.
- [ ] Confirm `SignInLocalDevelopmentAccess` is on every standard SAML role, not
      just the one tested. If not, that is a HUIT cloud team ask; document who.
- [ ] Decide whether the credential check is a `SessionStart` nudge (matches
      `huit-github`) or a `PreToolUse` hook on `Bash` commands starting with
      `aws ` that fails fast with "run /aws-login" when credentials are expired.
      The PreToolUse form saves a wasted turn but is the first blocking hook in
      the marketplace; keep it silent when credentials are valid either way.
- [ ] Test the install story drafted in the skill on a clean machine:
      `GH_HOST=github.huit.harvard.edu gh release download -R HUIT/aws-login-saml-cli`
      with the `{Darwin,Linux}-{arm64,x86_64}` asset pattern, Gatekeeper
      `xattr` step, `~/bin` on PATH, then config.json from `aws-login list`.
- [x] Probe for installed vs configured: `aws-login -version` and
      `aws-login -show-config` (empty `profile_map` means not configured).

## quiz plugin

Comprehension checks, decided 2026-09-25. The plugin boundary is the *quiz*
axis, not the *session* axis: a session quiz and a project quiz share the
question style, the ask mechanics, and the grading (one file,
`references/quiz-format.md`, referenced from both skills via
`${CLAUDE_PLUGIN_ROOT}`, which Claude Code substitutes in plugin skill
content), and the same person wants both. The cost-report skills
(`session-token-report`, `weekly-cost-report`) share only a data source with
the quiz, so they stay personal; a separate plugin if anyone asks. Plugin
name `quiz` was chosen for the invocation (`/quiz:session`, `/quiz:project`);
"tools" was rejected as a catch-all that invites dumping.

- **Disambiguation rule (JaZahn, 2026-09-25):** a bare "quiz me" means
  `session`, unless the session is so small nothing was really done, or the
  session was specifically about the project (exploring or learning it rather
  than changing it); then `project`. Both descriptions carry the rule, because
  the description is all Claude sees when choosing a skill. Each skill body
  also says when to hand off to the other.
- `session` is the former personal `~/.claude/skills/session-quiz` verbatim,
  minus the format section (now shared). `spin-down` (personal, not in the
  marketplace: it encodes JaZahn's memory routing) invokes `quiz:session`
  first and falls back to `session-quiz`, then to inline questions.
- `project` reads only. In a large repo it delegates the wide scans to an
  Explore subagent. It ranks candidates by cost-of-being-wrong: security,
  conventions with no guardrail, reversed decisions, setup traps.
- [x] Installed from the pushed commit 2026-09-26; `/quiz:session` and
  `/quiz:project` both appear after `/reload-plugins`; personal
  `session-quiz` deleted. Gotcha: the desktop app's "check for updates"
  refreshes the marketplace clone but not the plugin picker, see
  `.claude/memory/marketplace-update-vs-plugin-list.md`.
- [x] Verified 2026-09-26 on the first `/quiz:session` run from the installed
  copy: `${CLAUDE_PLUGIN_ROOT}` was substituted to the cache path and
  `references/quiz-format.md` read fine. Consequence: a quiz skill zipped on
  its own for claude.ai upload loses its format; upload the plugin, not a
  skill.
- **Missed questions come back (JaZahn, 2026-11-19, issue #14, 0.2.0).**
  Every wrong answer is recorded in `.claude/quiz-missed.local.md` under the
  project root (git root, or cwd outside git), as a standalone fact with an
  evidence pointer that exists in the project (never "the tool result
  above"). Per checkout, never committed: the quiz appends the path to
  `.git/info/exclude` (`--git-common-dir`, so worktrees share it) and never
  touches a tracked `.gitignore`. Not `CLAUDE.local.md`, which is loaded
  into context every turn. Retake: when an `[open]` entry exists, the next
  session or project quiz writes at most 3 fresh questions and puts the
  oldest open miss in slot 4 (reworded), so one `AskUserQuestion` call
  (max 4 questions) still carries the whole quiz; right once means
  `[cleared <date>]` for good, wrong again bumps `misses`. Entries whose
  evidence no longer holds are marked `[stale]`, not asked. A quiz with
  nothing fresh still asks the retake alone. `review` (third skill) asks
  only from the list, four per round; the grading of any quiz ends with a
  one-line nudge toward it when more than 5 entries are open (threshold is
  one number in the format file). The nudge covers "after spin-down" too,
  since `spin-down` runs `quiz:session`. All of this lives in
  `quiz-format.md`; the skills only reference it. The file is the one
  thing any quiz writes.

## huit-slack (rejected, not built)

Full design record is issue #2 on this repo; do not re-derive it. The short
version, so nobody retries the same route:

- Slack's hosted MCP server (`https://mcp.slack.com/mcp`) is "bring your own
  app": any Marketplace or internal Slack app with the Model Context Protocol
  toggle on and PKCE enabled works as the OAuth client, no server code and no
  client secret. Claude Code config is `{"type":"http","url":...,"oauth":
  {"clientId":..., "callbackPort":...}}`. A `huit-slack` plugin would be that
  one file.
- An internal app with the read-and-post user scopes was submitted and
  **rejected 2026-09-28** on two independent Harvard Slack Grid rules: AI
  assistants, connectors, and bots (Claude, ChatGPT) are not approved at all,
  and the history scopes (`channels:history`, `groups:history`,
  `mpim:history`, `im:history`) are not approved for any app. Dropping DM
  scopes would not have helped. The internal-app route got the same reviewers
  and the same blanket policy as the Marketplace connector.
- The policy is under review with ISDP holding the green light, aimed at the
  *official* ChatGPT and Claude connectors. If that lands, the answer is
  Anthropic's official `slack` plugin, not a custom app; add a README pointer
  and close #2. Revive the custom design only if AI connectors are approved
  but the official one is still refused.
- Never name the Slack admin in this repo or its issues; the repo is public.

## huit-apigee plugin

Designed in issue #5 (github.com `harvard-huit/ats-plugin-marketplace`), which
lists what the old `~/.claude/commands/apigee-{pull,push}.md` and the
`aais-maestro-api/.claude/commands/` copies got wrong. First draft built
2026-09-29: `pull`, `push`, `status` skills over REST scripts (curl plus
`gcloud auth print-access-token`); apigeecli is not required. `trace` and
`kvm` are designed in the issue but not built. Consumers to migrate after it
ships: `ats-snow-proxy`, `aais-splunk-api`, `aais-idphoto-api`,
`aais-maestro-api`, `person-api-proxy` (add `.apigee.json`, delete the
command copies, move the Apigee gotcha sections out of their CLAUDE.md files
and point at `references/apigee-gotchas.md`).

### Facts established 2026-09-29 (verified live, do not re-derive)

- **Org per env, from the env groups API:** `apigee-x-nonprod-406719` hosts
  dev, test, sand, train, archive; `apigee-x-preprod` hosts stage;
  `apigee-x-prod-406719` hosts prod. `ats-snow-proxy/CLAUDE.md` saying
  nonprod hosts stage is wrong.
- **Hosts:** `go.<env>.apis.huit.harvard.edu` for dev, test, sand, stage.
  Prod has both `go.apis.huit.harvard.edu` and `go.prod.apis.huit.harvard.edu`
  attached, so both documented forms work. `test` has its own host (the old
  command mapped it to stage's). `train` and `archive` share dev's group.
  Every group also has bare `<env>.apis...` and `apigee-x.<env>.apis...`
  names; the scripts prefer `go.*`. Table lives in `references/config.md`.
- `action=validate` on `POST /apis?action=validate&name=X` with the multipart
  zip works on nonprod and creates no revision (response has no `revision`).
- Lint findings on the real bundles: `validate-spec` and `Quota-1` are
  declared but never stepped in snow, splunk, maestro; snow's default flow
  uses `MatchesPath "/"`; maestro's `am-set-path-api` and person-api's
  `am-post` use `<Set><Path>`. Parenthesized `!=` conditions deploy fine in
  splunk and person-api, so the "`!=` fails deploy" gotcha from maestro
  applies to unparenthesized `!=` combined with and/or, and to `NotLike`; the
  lint warns only on those.
- macOS `/usr/bin/env bash` is 3.2: the scripts avoid associative arrays and
  `mapfile`, and guard empty-array expansions with `${arr[@]+"${arr[@]}"}`.
- The token never touches stdout or `ps`: `lib.sh` writes it to a mode-600
  temp file that curl reads with `-H @file`, removed on exit.
- `unzip -l` prints the archive path in its header, so content checks must
  use `unzip -Z1` (a `grep '\.zip$'` on `-l` output matched the archive
  itself).
- `gcloud auth print-access-token` failed once at the start of the session
  and worked minutes later without a re-login; treat a single failure as
  transient before telling the person to log in again.

### Design

- **Config:** `.apigee.json` at the consumer repo root (`proxy`, `bundleDir`,
  `envs.<env>.{org,host,confirm,note}`, `prePush`, `smoke[]`, `postDeploy`);
  `.apigee-state.json` written by pull, gitignored, read by push's drift
  check. Resolution: flag > config > HUIT default table > gcloud project
  (with a warning). Schema in `references/config.md`.
- **Scripts** (`scripts/`, bash 3.2 compatible, `set -euo pipefail`,
  human summary on stderr, JSON on stdout, `--help` everywhere): `lib.sh`,
  `fetch.sh` (refuses on a dirty or non-git bundle dir; `--force` to
  override; `--product` writes the product JSON *outside* the bundle;
  `--lf`), `import.sh` (zips only `apiproxy/`, excludes `.DS_Store`, dies if
  a product JSON or zip is inside; `--validate`), `deploy.sh` (prints
  `previousRevision` and the rollback command before deploying; exit 6 on
  ERROR, 7 on timeout), `smoke.sh` (routes from config, `$VAR` headers
  expanded and never printed, host from `hosts.sh`), `status.sh`, `hosts.sh`,
  `lint-bundle.sh` (errors for what fails import; warnings for drift and the
  gotcha patterns).
- **Skills** call one script per step so each network action is one approval.
  `push` order: resolve, drift check, prePush, lint, validate, diff against
  the deployed revision, confirm (stage/prod or org mismatch), import,
  deploy, smoke, postDeploy, report. No archive-zip step.
- Proxy name comes from the `<APIProxy name>` manifest, never the directory.
  More than one `apiproxy/` (idphoto) is refused until `bundleDir` pins it.

### To do

- [ ] Commit and push, then install from the marketplace and run
      `/huit-apigee:status` and `/huit-apigee:pull` from an installed copy.
- [ ] First real `push` to dev (ats-snow-proxy is the candidate once its
      spec rewrite is committed): exercise import, deploy, `previousRevision`,
      smoke, and the rollback offer. Not done in this pass by decision.
- [ ] Migrate the five repos; delete `~/.claude/commands/apigee-*.md` and
      `aais-maestro-api/.claude/commands/apigee-*.md`.
- [ ] `trace` skill (debug sessions: `?timeout=180`, no `count`) and `kvm`
      skill (names only, values never echoed); then fix snow's misnamed
      `apikey` KVM entry.
- [ ] Decide whether `push` should offer a read-only `settings.json`
      allowlist (`status.sh`, `hosts.sh`, `lint-bundle.sh`); never
      `gcloud auth print-access-token`.

## huit-maestro plugin

Designed in issue #4 (2026-09-29), built 2026-10-06. Wraps the MCP server
that the Maestro Utility app (`harvard-huit/aais-maestro-util`, internal
repo) serves at `/maestro-util/mcp`. That app is its own OAuth 2.1
authorization server in front of HarvardKey, with dynamic client
registration, so Claude Code's standard `/mcp` authenticate flow works. The
plugin is therefore the thinnest one here: `.mcp.json` with one `http`
server named `maestro`, plus the `maestro-setup` skill. No `headersHelper`,
no wrapper, no hook. Contrast decision 2 above, where GitHub's lack of DCR
forced the `gh`-token workaround.

- **URL is production:** `https://aais-services-def.ats.cloud.huit.harvard.edu/maestro-util/mcp`.
  Both prod and dev (`aais-services-def.dev.ats.cloud...`) answered an
  unauthenticated `initialize` with 401 plus a `WWW-Authenticate` header
  carrying `resource_metadata`, and the prod RFC 9728 document lists the
  authorization server and the single `maestro:read` scope (checked
  2026-10-06). The `maestro-util.dev.aais.huit.harvard.edu` vanity host in
  the Maestro repo's `docs/mcp-client-setup.md` is not routed; that doc
  still needs fixing (issue #4 to-do).
- **The skill does not describe the tools.** The server returns
  `instructions` on `initialize` and each tool carries its own description;
  a copy here would drift. The skill covers `/mcp`, the hand-added-duplicate
  check (`claude mcp get maestro`), the role error, token lifetimes (1h
  access, 30d refresh), the per-token limit (60 calls/min), the Splunk
  not-configured case, and three usage rules worth repeating: read-only, job
  numbers recycle, `get_job_log` is engine-side only.
- **Audience:** only people in the maestro admins or app-users HarvardKey
  groups. Everyone else can register a client but gets "a maestro role is
  required" at consent.
- **Disclosure:** the prod endpoint URL is public in this repo. Same class as
  the GHES hostname and the Okta link: the ALB is public, bearer auth guards
  every call, open registration grants nothing without a HarvardKey login by
  a role holder. Before announcing: rate-limit `/oauth/register/` and
  `/oauth/token/` in the Maestro app (not done there as of 2026-09-19) and
  mention the endpoint to HUIT security with the Okta link.
- **Verification gate (open):** one clean `/mcp` authenticate plus a
  `list_plans` call from the *installed* plugin, by someone other than
  JaZahn. The Maestro repo's notes say the deployed endpoint had not been
  exercised from a real Claude Code client as of 2026-09-19. JaZahn's
  machine has a hand-added user-scope `maestro` entry at the prod URL; it
  must be removed after installing the plugin (the skill's step 1), and the
  `mcp__maestro__*` allowlist in `aais-maestro-util/.claude/settings.local.json`
  may need the plugin's tool-name form once that is observed.

### To do

- [ ] Verification gate above, then commit, release (claude.ai sync follows
      the latest release tag, see project memory), and install from the
      marketplace.
- [ ] Fix the dev-vanity-host URL in `aais-maestro-util/docs/mcp-client-setup.md`
      and point it at this plugin as the preferred Claude Code path.
- [x] Record the observed plugin tool-name form here once seen in a session.
      Seen 2026-10-06 on JaZahn's machine: `mcp__plugin_huit-maestro_maestro__<tool>`
      (e.g. `mcp__plugin_huit-maestro_maestro__list_plans`), so a settings
      allowlist for the plugin's server is `mcp__plugin_huit-maestro_maestro__*`,
      not `mcp__maestro__*`. `list_plans` returned the live plan, 159 days of
      history, and nine future days. This counts toward the gate above but
      does not close it (same person). The hand-added user-scope `maestro`
      entry was confirmed gone on 2026-10-31 (`claude mcp get maestro` finds
      nothing; only `plugin:huit-maestro:maestro` remains, Connected).
      Released in v1.1.0 via PR #11.
- [ ] Later, if asked: a `maestro-lookup` skill with query patterns. Not
      before people have used the bare tools for a while. Note that a
      skill is also the only way to give `list_plans` a slash command
      short of adding MCP prompts to the server; see
      `.claude/memory/mcp-authorize-paths-for-plugin-servers.md`.
- [ ] `/mcp` authenticate on `plugin:huit-maestro:maestro` succeeded on
      JaZahn's Mac by 2026-10-31 (client not recorded). If anyone in the VS
      Code extension reports no Authenticate action for a `plugin:*` server,
      first check the session postdates the install, then consider the
      skill-registered design (`claude mcp add` + `claude mcp login`) in
      that same memory; `claude mcp login` cannot target a plugin-shipped
      server.

## huit-servicenow-dev plugin

From issue #12 (JaZahn, 2026-10-13): "add the service-now mcp", dev tier
only, explicitly temporary. The production server is meant to be published
in `harvard-huit/huit-plugin-marketplace`, at which point this plugin is
retired with a README pointer. Built 2026-10-13 in the `huit-maestro` shape:
`.mcp.json` with one `http` server plus a setup skill, no scripts, no hooks.

- **Server:** snow-mcp, repo `harvard-huit/hcdo-ia-snow-mcp` (github.com,
  internal, owned outside AAIS). A shared remote MCP server for ServiceNow
  that presents a spec-compliant OAuth surface (discovery, DCR, PKCE) and
  proxies the authorization-code flow to the ServiceNow instance's own
  `/oauth_auth.do` and `/oauth_token.do`, so each person logs in as
  themselves through HarvardKey SSO and every call carries their ACLs.
  Per-user ServiceNow tokens are stored encrypted server-side (DynamoDB).
  Infra is in the sibling repo `hcdo-ia-mcp-hosting-tf-aws`.
- **URLs:** dev `https://snow.mcp.dev.cloud.huit.harvard.edu/mcp` (live,
  read-only, against `harvardtest.service-now.com`); prod
  `https://snow.mcp.cloud.huit.harvard.edu/mcp` (not serving as of the
  server README; blocked on a ServiceNow client secret and an instance
  decision). Both hostnames resolve to private `10.38.x` addresses and need
  the HUIT cloudadmin VPN, including for the browser redirect. Verified
  2026-10-13 from a VPN-connected machine: `/health` returns
  `{"status":"ok"}`, unauthenticated `initialize` returns 401 with
  `WWW-Authenticate: Bearer resource_metadata=".../.well-known/oauth-protected-resource/mcp"`,
  that RFC 9728 document names the authorization server (the same host) and
  the single scope `table_read`, and `/.well-known/oauth-authorization-server`
  advertises `registration_endpoint`, S256 PKCE, and `none` as a token auth
  method. So Claude Code's standard `/mcp` authenticate works, as with
  Maestro. The path-less `/.well-known/oauth-protected-resource` is 404;
  only the `/mcp`-suffixed form exists.
- **Names:** the MCP server key is `service-now`, matching the `claude mcp
  add` command in issue #12. The server's own docs use `snow`, so the skill's
  duplicate check looks for both. The plugin name is `huit-servicenow-dev`,
  not `huit-servicenow`, on purpose: Claude Code loads one plugin per
  manifest name and an installed-from-marketplace copy beats a claude.ai
  synced one regardless of version (see
  `.claude/memory/local-install-shadows-synced-plugin.md`), so a dev plugin
  named like the future prod one would silently shadow it. Plugin tool names
  will therefore be `mcp__plugin_huit-servicenow-dev_service-now__<tool>`;
  not yet observed.
- **The skill does not list the tools.** Same reasoning as Maestro: each
  tool carries its own description. It names only `whoami`,
  `connection_info`, `query_records`, `describe_table` as the verification
  and orientation set (from the server's `docs/connect.md`). Tool counts in
  the server docs disagree (README says 45 read-only tools served; connect.md
  says 23), so the skill states no number.
- **What the skill does cover:** the VPN precondition first (`curl .../health`,
  a hang means VPN not server), the dev-tier caveat (test data from
  `harvardtest`), the duplicate check, `/mcp`, the troubleshooting table from
  the server's `docs/connect.md` (redirect_uri mismatch is a server-owner
  fix; 403 everywhere is ACLs or the `snc_platform_rest_api_access` role;
  a signing-key rotation logs everyone out), token lifetimes (~30 min
  access, ~100 day refresh), and the read-only rule.
- **Disclosure:** the dev hostname is in this public repo. Lower risk than
  the Maestro endpoint: it is private DNS reachable only on the VPN, and
  bearer auth plus the person's own ServiceNow login guard every call.
- **Where it stands (2026-10-31):** committed as 9af8f4b, merged with
  `origin/dev` (the only conflict was two status lines added at the same
  spot in this file) as 6817f10 and pushed to `origin/dev` on 2026-10-13.
  No PR to `main` and no release yet, so claude.ai sync does not have it.
  Installed on JaZahn's machine from the `dev`-pinned marketplace
  registration; `claude mcp list` reports `plugin:huit-servicenow-dev:service-now`
  as Connected, so a `/mcp` authenticate has succeeded there. A `whoami`
  call and the plugin tool-name prefix have not yet been observed inside a
  session. `claude plugin validate` passes for all thirteen targets.

### To do

- [x] Install from the local marketplace and `/mcp` authenticate
      `service-now` (done on JaZahn's machine by 2026-10-31).
- [ ] Call `whoami` from a session and confirm it returns JaZahn's own user;
      record the observed tool-name prefix here (expected
      `mcp__plugin_huit-servicenow-dev_service-now__<tool>`).
- [ ] PR `dev` to `main`, then release (claude.ai sync follows the latest
      release tag, see project memory). `dev` is two commits ahead of
      `main` as of 2026-10-31.
- [ ] Watch `huit-plugin-marketplace` for the prod ServiceNow plugin. When
      it lands, remove `huit-servicenow-dev` from `marketplace.json` and
      leave a pointer in the README (per "Relationship to
      huit-plugin-marketplace"); close #12.
- [ ] Tell the snow-mcp maintainers this plugin exists, so their
      `docs/connect.md` can point Claude Code users at it instead of
      `claude mcp add`, and so a `service-now`/`snow` name is settled before
      prod ships.

## reviewers plugin

From issue #16 (JaZahn, 2026-12-14): code review from several perspectives,
built so the same rubrics can run in a session, from a git hook, and on a
pull request without three copies. The design conversation that preceded
it is summarized in the issue. Built 2026-12-14.

- **The perspective is the unit, and it is a file.** Each perspective is
  one rubric in `references/perspectives/<name>.md` (what to look for, a
  severity guide, an explicit "not a finding" list, how to work) plus one
  thin agent in `agents/<name>.md` whose body says little more than "read
  your rubric and the findings format, review the diff you are given,
  answer in the format". The same single-source pattern as `quiz`'s
  `quiz-format.md`. Adding a perspective is two files and no skill change.
- **One schema for every consumer.** `references/findings-format.md`
  defines the finding (perspective, severity, file, line, summary,
  scenario, fix, evidence), the three severities (`blocking`,
  `should-fix`, `question`), the merge rules, and three renderings
  (terminal, `--json`, `--post` as one GitHub review with `event:
  COMMENT`, never a verdict). Agents end with one fenced JSON block; the
  skill parses, merges, and renders. The desktop app's typed-findings
  tool is host-driven and not callable from a plugin skill, so the plugin
  carries its own schema.
- **Verify pass.** `agents/verify.md` is handed one finding and tries to
  knock it down: `confirmed` keeps it, `plausible` lowers it to
  `question`, `rejected` drops it silently. Mirrors the official
  `code-review` plugin's validate step. `--no-verify` skips it; above 12
  findings only `blocking` and `should-fix` are verified.
- **Agents are `tools: Read, Grep, Glob, Bash` and `model: inherit`.**
  Bash is needed so an agent can run the diff command itself instead of
  receiving the diff inline; the body restricts it to `git diff/show/log`
  and `gh pr diff/view` by instruction, since the agent `tools` field
  takes bare tool names only (no `Bash(git diff *)` patterns, per the
  docs check on 2026-12-14). `${CLAUDE_PLUGIN_ROOT}` resolves in agent
  bodies per the plugin reference ("skill, command, and agent content");
  each agent also carries a `find ~/.claude/plugins` fallback in case it
  does not, and the skill passes the expanded paths in its prompt anyway.
- **The skill owns the diff.** One diff command per target (nothing =
  `git diff $(git merge-base origin/<default> HEAD)`, `staged` = `git diff
  --cached`, branch, PR number via `gh pr diff`, or the Actions event
  file), passed verbatim to every agent so all perspectives see the same
  bytes. The skill never pastes the rubric or its expectations into the
  agent prompt.
- **Relationship to `pr-assistant`** (JaZahn's personal marketplace,
  `jazahn/my-plugin-marketplace`): that plugin owns PR *delivery* (the
  workflow file, two auth modes, credential rotation, dedup on re-push)
  and today calls the built-in `/code-review`. The intended next step is
  its prompt becoming `/reviewers:review --post`, or its review skill
  calling the perspectives. If the team is the audience, both plugins
  belong here and the workflow template's `plugin_marketplaces` line
  changes with them. Not done.
- **Name:** `reviewers`, so the invocations read `/reviewers:review` and
  `@reviewers:security`. Not `code-review`, which is the built-in skill
  and the official plugin.
- **Relationship to `hapi-pr-prereview`** (github.com
  `harvard-huit/hapi-pr-prereview`, private, another HUIT team): the
  same idea built a month earlier as two symlinked skills with local
  scanners (Trivy, Semgrep, ShellCheck, Wiz CLI), an org-wide contract
  reviewer, three-lens gated verification, and a release check on the
  built image. Compared 2026-12-15; the comparison and what we are
  adopting live in `docs/reviewers-vs-hapi-pr-prereview.md` (update it
  when either side changes) and issue #21 (checklist; larger items #18
  scanners, #19 contract, #20 verify lenses). Keep that doc and those
  issues free of account IDs, hostnames, and names from the private
  repo. See `.claude/memory/hapi-pr-prereview-sibling-effort.md` for
  when to check back with them.

### Targets, scanners, and audit (0.2.0)

From issues #18 and #22 (JaZahn, 2026-12-15): "agents should be handed a
target", scanners in the same change, and "audit should do a scan first".

- **A target is a labelled block, defined once** in
  `references/target.md`: `Target: diff` (`Command`, `Base`, `Head`,
  `Intent`) or `Target: files` (`Root`, `Paths`, `Ignore`, `Focus`,
  `Known`, `Cap`). The skills build one and pass it verbatim; agents read
  the kind first because it changes scope (pre-existing problems are out
  for a diff and in for a file set). Each rubric has a "When the target is
  a set of files" section rather than a forked copy. `Base` is always the
  merge base; `Head` may be `INDEX` or `WORKTREE`.
- **The scanning is a script, not agent instructions.** Issue #18 planned
  an agent that ran `git archive`, the scanners, and `jq` by instruction.
  Built instead as `scripts/scan.sh`, so the flags, the export, the
  introduced-hit rule, and the stripping of matched text are identical on
  every run and testable without a model. The `scanners` agent runs the
  script once and only decides which hits have a scenario. Needs `jq`.
- **Introduced-hit rule (diff mode).** Only changed files are exported,
  each side into a temp dir with `git show` (base content under the
  head's file name, so a rename introduces nothing). A hit is introduced
  when its line is one the diff added, or when its key (scanner, rule,
  file, line text without whitespace) occurs more often among the
  non-added head hits than on the base. Consequence, accepted: a modified
  line that already had the hit is reported again, because the author
  touched it. The line text is used for the key inside temp files only
  and never printed.
- **Scanner facts verified 2026-12-15** (ShellCheck 0.12.0, Semgrep
  1.189.0, both from Homebrew on JaZahn's Mac): `shellcheck -f json1`
  prints `{"comments":[...]}` and accepts `--norc` and `--`; `semgrep
  scan --json --quiet --metrics=off --disable-version-check --config
  <pack> -- <files>` works with explicit file lists, and `r/bash` with
  `--scan-unknown-extensions` catches extensionless scripts. A whole-repo
  scan of this marketplace (63 files) takes about 7 seconds. The script
  ignores a `.shellcheckrc` in the code under review on purpose.
- **`scanners` is on by default in both skills**, but the skill checks
  `command -v shellcheck semgrep` first and does not launch the agent
  when neither exists: an agent costs a dollar or two to learn nothing is
  installed. Trivy and Wiz CLI are not included (open in #18: a Wiz login
  is not something this marketplace asks of people).
- **Audit shape.** `scope.sh` lists the text files; `scanners` runs
  alone first and its findings ride into later targets as `Known`; the
  scope is split into parts of about 1,500 lines or 25 files along the
  directory tree; `correctness` and `security` run per part, `tests` once
  over the whole scope (it matches code to the suite, so it needs both
  sides), and with more than one part a `Focus: cross-cutting` agent for
  each of correctness and security. More than six agents means one
  question before launching (`--yes` skips it; non-interactive without
  `--yes` prints the plan and stops). Only `blocking` and `should-fix`
  are verified. No `--post`.
- **Observed cost (2026-12-15, headless, `--strict-mcp-config`).**
  `/reviewers:review staged scanners` on a one-file diff with a planted
  `rm -rf $dir/*`: one `blocking` finding tagged `SC2086`, the older
  SC2086 in the same file left out, $2.01 (one agent plus one verifier).
  `/reviewers:audit plugins/huit-github` (7 files, 371 lines, one part):
  scanners clean, 7 `should-fix` and 1 `question` from the model
  perspectives, $7.58 against an $8 cap, which ran out after three of
  the seven verifications. Plan on $1.50 to $2 per agent including
  verifiers; an audit's price is set by its findings as much as its size.
- **Headless allowlist for these skills** adds, to the list in the first
  to-do below, `Bash(git rev-parse *)`, `Bash(git merge-base *)`,
  `Bash(command -v *)`, `Bash(<abs>/scripts/scan.sh *)`, and
  `Bash(<abs>/scripts/scope.sh *)`.
- **The huit-github audit findings are real and unfixed**: the
  `HUIT_GHES_HOST` override steers both the token lookup and the host it
  is sent to; the setup skill's checksum check passes when `shasum`
  prints nothing; the offered allowlist includes `gh auth status`, which
  covers `--show-token`; fine-grained PATs (`github_pat_`) are not
  detected. Three were confirmed by the verifier, the rest unverified.
  Not yet filed as an issue.

### To do

- [ ] Commit 0.2.0, PR `dev` to `main`, release; then close #18 and #22.
- [ ] File or fix the `huit-github` findings from the first audit run
      (listed above).
- [ ] Run `/reviewers:audit` on a scope with more than one part
      (`plugins/huit-apigee` is about the right size) to exercise the
      plan question, the `Known` hand-off with real scanner findings, and
      the cross-cutting pass. Not done: the first run was a single part.
- [ ] `scan.sh` on Linux (GNU `xargs`, `awk`, `mktemp`), and on a PR
      target whose head commit has to be fetched first.
- [x] Run `/reviewers:review 15` (the quiz 0.2.0 PR, 960 diff lines, 14
      files) with all three perspectives. Done 2026-12-14 headless from the
      working tree: `claude -p --plugin-dir plugins/reviewers
      --strict-mcp-config --permission-mode dontAsk --allowedTools
      "Read,Grep,Glob,Agent,Bash(git diff *),Bash(gh pr diff *),Bash(gh pr
      view *),Bash(gh repo view *),..." --max-turns 80 --max-budget-usd 15
      "/reviewers:review 15"`. The agents launched as
      `reviewers:correctness`, `reviewers:security`, `reviewers:tests`, then
      `reviewers:verify` once per finding; `${CLAUDE_PLUGIN_ROOT}` expanded
      in the agent bodies (each Read its rubric at the real path); every
      agent returned a parsable block; the merged terminal report came out
      in the format file's shape (0 blocking, 2 should-fix, 3 question, all
      verified). Two of the findings are real follow-ups for `quiz`: the
      `git check-ignore` guard in `quiz-format.md` resolves against the cwd
      while the file is created at the repo root (duplicate exclude lines
      from a subdirectory; fix is `git -C "$root"`), and nothing forbids
      recording a credential value in a missed-list entry. **Cost:** $9.87
      with verify on. A first attempt with `--max-budget-usd 4` died in 41
      seconds: without `--strict-mcp-config` the top-level context was 87k
      tokens (every MCP server's tool list from JaZahn's session) and each
      subagent inherited a 38k base, so the budget went to cache writes.
      For a hook or CI, always pass `--strict-mcp-config`; `--bare` would
      be cleaner but breaks the login (see below). Not yet installed from
      the marketplace on any machine: the registration here is pinned to
      the `dev` ref, so that needs the commit pushed first.
- [ ] Headless path: `claude -p --plugin-dir plugins/reviewers --agent
      reviewers:security --json-schema ... --max-turns N --max-budget-usd X`
      on a staged diff, as the basis of a pre-push hook script and an
      `install-hook` skill (mirrors `pr-assistant:install`). Gate only on
      `blocking`; the hook exits 0 with a one-line note when the person has
      no Claude login. **Do not pass `--bare`:** on Claude Code 2.1.267 it
      answers "Not logged in · Please run /login" even though `claude auth
      status` shows a claude.ai login; it expects an API key in the
      environment. The same command without `--bare` works (seen
      2026-12-14), at the cost of loading the person's hooks and plugins.
- [ ] Repo-local perspectives: let the skill also launch a generic
      reviewer for each `.claude/review-perspectives/*.md` in the repo
      under review. Biggest reuse win (Apigee gotchas, Django conventions)
      and the reason the rubric is a file.
- [ ] Point `pr-assistant`'s workflow prompt at `/reviewers:review --post`
      and decide which marketplace both live in.
- [ ] A small eval corpus: a few diffs with planted bugs, run when a
      rubric changes, so a wording edit does not quietly lose a finding.
- [ ] Per-perspective `model`: `tests` could run on sonnet; decide after
      a few real runs.

## Conventions

- Lint scripts before every commit: `shellcheck --norc -S info
  plugins/*/scripts/*.sh`. The two `reviewers` scripts are clean; the
  older plugins have eight known hits (six SC2034, one each of SC2207
  and SC2337) that an audit run should judge, not a blanket fix.
- Validate before every commit. Each `claude plugin validate <dir>` call checks
  one thing: the marketplace manifest for `.`, a plugin manifest for a plugin
  dir, and skill frontmatter for a `skills` dir. So run all fifteen:
  `claude plugin validate .`, then `... plugins/<name>` and
  `... plugins/<name>/skills` for each of `huit-github`, `huit-aws`, `quiz`,
  `huit-apigee`, `huit-maestro`, `huit-servicenow-dev`, `reviewers`.
  Note the `skills` check does not read `agents/`; a bad agent frontmatter
  shows up only when the plugin is loaded.
- Test locally with `/plugin marketplace add ~/workshop/ats-plugin-marketplace` then
  `/plugin install <name>@ats-plugin-marketplace` (or the same via `claude plugin ...`
  on the CLI). Installs copy to `~/.claude/plugins/cache/ats-plugin-marketplace/<name>/<version>/`;
  `claude plugin list --json` shows `installPath`. The cache is a copy, not a
  link: after editing anything, `claude plugin uninstall` then `install` again
  (or bump the version). `.mcp.json` and hooks are read at install time; skills
  at session start. A local-path install copies gitignored files too, so nothing
  sensitive may sit in this tree.
- **Bump `version` in the plugin's `plugin.json` on every published change.**
  That field is the update signal: Claude Code refreshes marketplaces in the
  background after session start (when auto-update is enabled for the
  marketplace, which is off by default for non-Anthropic marketplaces) and
  prompts `/reload-plugins` when a version changed. Without a bump users keep
  the cached copy. Manual path: `/plugin marketplace update ats-plugin-marketplace`
  then `/plugin update <name>@ats-plugin-marketplace`. Admins can set
  `autoUpdate: true` on the marketplace entry in managed settings. No custom
  update-check hook; the built-in mechanism covers it.
- Scripts must be executable in git (`chmod +x`, and check `git ls-files -s`
  shows mode 100755); the installer preserves modes, it does not add them.
- **No top-level `bin/` in any plugin.** claude.ai-hosted plugin sync
  (checked 2026-09-30) skips a plugin that ships `bin/` because those files
  are added to PATH on the CLI but not shown on the admin approval surface.
  Put helper executables in `scripts/` and reference them from `.mcp.json`,
  `hooks.json`, or skills via `${CLAUDE_PLUGIN_ROOT}/scripts/...`. The
  skipped plugin stays at its last synced version until fixed.
- Do not put a `.mcp.json` at the repo root. Claude Code reads a root
  `.mcp.json` as a *project* MCP config whenever this repo is the working
  directory, and `${CLAUDE_PLUGIN_ROOT}` is not expanded there, so a phantom
  `github-huit` failed with ENOENT in every session opened here until the
  plugin moved under `plugins/`.
- `brew install github-mcp-server` has no bottle on macOS versions Homebrew
  no longer supports (Tier 3, e.g. macOS 14) and exits without installing.
  The setup skill's fallback is the release tarball via
  `gh release download -R github/github-mcp-server` into `~/.local/bin`,
  checksum-verified. Tested 2026-09-19.
- Hook and wrapper scripts: `#!/usr/bin/env bash`, `set -euo pipefail`, no
  Mac-only paths (this will run on Linux too). Never print tokens.
- **Testing token-emitting scripts from Claude's Bash tool.** Always redact:
  pipe `scripts/github-mcp-headers.sh` through
  `sed -E 's/Bearer [A-Za-z0-9_]+/Bearer <redacted>/'` and `gh auth token`
  through `cut -c1-4`. Pointing `gh` at an empty `GH_CONFIG_DIR` is **not** a
  no-login simulation: `gh` still finds the keyring entry and also honors
  `GH_TOKEN`/`GITHUB_TOKEN`. A 2026-09-20 attempt at exactly that printed a
  live PAT into a transcript. Simulate "no login" with `PATH` that lacks `gh`,
  or by unsetting the env vars and using a throwaway `GH_CONFIG_DIR` **and**
  `GH_TOKEN=` only if you have first confirmed there is no keyring entry.
- Never put a token, hostname-specific secret, or a person's login in this repo.
- Memory routing: durable, portable, project-scoped facts go in
  `.claude/memory/` here (this repo is git-tracked). Machine-specific facts stay
  in `~/.claude` memory.
- `~/workshop/claude-plugins/` is an empty shell created the same morning, now
  superseded by this repo (which is the multi-plugin marketplace). Safe to delete.

## References

- Plugin reference: https://code.claude.com/docs/en/plugins-reference.md
- Marketplaces: https://code.claude.com/docs/en/plugin-marketplaces.md
- Managed MCP / managed settings (if admins later want to push this org-wide):
  https://code.claude.com/docs/en/managed-mcp.md
- GitHub MCP server (remote OAuth, local binary, `GITHUB_HOST`): https://github.com/github/github-mcp-server
- `gh auth login`: https://cli.github.com/manual/gh_auth_login
- HUIT GHES gotchas live in `~/.claude/memory/huit-github-enterprise-api.md`
