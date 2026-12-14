# Project memory index

Portable, project-scoped facts. Imported by CLAUDE.md. One line per memory.

- [GHES OAuth needs own app](ghes-oauth-needs-own-app.md) — github-mcp-server's built-in OAuth is github.com only; GHES would need an app registered on the instance, so the wrapper uses `gh`'s token
- [SessionStart hook output](session-start-hook-output.md) — plain stdout goes to Claude only; `systemMessage` JSON reaches the user; use `gh auth token` not `gh auth status` for a no-network check
- [Marketplace update vs plugin list](marketplace-update-vs-plugin-list.md) — desktop "check for updates" pulls the clone at `~/.claude/plugins/marketplaces/<name>` but the picker is stale until `/reload-plugins`; check the clone's `git log` before re-adding the marketplace
- [Harvard Slack Grid blocks AI apps](harvard-slack-grid-blocks-ai-apps.md) — internal app to `mcp.slack.com` rejected 2026-09-28: AI connectors banned Grid-wide and all `*:history` scopes unapproved; wait for the ISDP policy review, then use the official `slack` plugin, not a custom app (issue #2)
- [Redact token scripts when testing](redact-token-scripts-when-testing.md) — always pipe `gh auth token` / the headers helper through sed or `cut -c1-4`; empty `GH_CONFIG_DIR` is not a no-login test (leaked a PAT 2026-09-20)
- [claude.ai sync follows release tag](claude-ai-sync-follows-release-tag.md) — account-level sync reads the latest GitHub release, not `main` (791851f = v1.0.3 while main was ahead; v1.1.1 reached a Mac within ten minutes on 2026-11-19); synced files have 1980 mtimes and `manifest.json` names `staleDirs`; sync rejects any plugin with a top-level `bin/`
- [Local install shadows synced plugin](local-install-shadows-synced-plugin.md) — one plugin per manifest name; `claude plugin install` from the `dev`-pinned marketplace beats the claude.ai-synced copy regardless of version, so uninstall the dev copy when the test is over
- [Headless plugin-dir testing](headless-plugin-dir-testing.md) — test uncommitted skills/agents with `claude -p --plugin-dir plugins/<name> --strict-mcp-config`; never `--bare` (drops the claude.ai login); without strict MCP config the session's MCP tool lists cost 87k tokens per context and ate a $4 budget in 41s (2026-12-14)
- [MCP authorize paths for plugin servers](mcp-authorize-paths-for-plugin-servers.md) — `claude mcp login` works for hand-added servers (needs a TTY) but cannot see `plugin:*` servers; only in-session `/mcp` authorizes those; no token seeding; MCP tools are not slash commands (use a skill or server-side prompts)
