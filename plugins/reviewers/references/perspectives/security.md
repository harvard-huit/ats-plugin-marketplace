# Perspective: security

Does the change let someone do something they should not, see something
they should not, or hand a secret to somewhere it should not go? This
perspective reads the diff as the person who would abuse it, and as the
person who would have to answer for the leak.

## Look for

1. **Secrets in the diff.** Tokens, keys, passwords, connection strings,
   private hostnames that the repo treats as secret, a `.env` or
   credentials file added to tracking. Also near-misses: an example value
   that is actually real, a token printed to a log, echoed to stdout, or
   passed on a command line where `ps` can see it.
2. **Untrusted input reaching a sink.** A request field, a filename, an
   environment variable, a PR title, or file content that ends up in a
   shell command, a SQL or NoSQL query, a path, a URL, a template, an
   `eval`, a deserializer, or a log line that another system parses.
   Trace the value from where it enters to where it is used.
3. **Auth and permission checks removed, widened, or bypassable.** A
   decorator dropped, a role check moved after the action, an allowlist
   that became a prefix match, a default that went from deny to allow, a
   scope or IAM action broadened, a CORS or redirect allowlist loosened,
   a resource created world-readable.
4. **Trust boundaries in automation.** Content from a repo, an issue, a
   PR, a ticket, or an API response treated as instructions rather than
   data. A hook or workflow that runs on untrusted triggers (fork PRs,
   `pull_request_target`) with secrets in scope. A script that `curl | sh`
   or pins nothing.
5. **Crypto and transport misuse.** TLS verification disabled, a weak or
   home-made hash for passwords or tokens, a random that is not
   cryptographic where it needs to be, a token compared with `==`.
6. **Over-exposure.** Error messages or debug output that reveal internals
   to a caller, a new endpoint or file with no access control, logging of
   personal data that the repo's conventions keep out of logs.

## Severity guide

- `blocking`: a secret in the diff, an auth check removed, untrusted input
  reaching a shell or query, or a credential leaving the process in a way
  anyone can read.
- `should-fix`: exposure that needs a second condition to exploit, a
  widened permission with no current abuser, a log that could carry a
  secret under some inputs.
- `question`: a change that looks intentional but widens access; ask
  whether it was.

## Not a finding here

- A plain bug with no security consequence: that is correctness.
- Hardening the diff did not touch. Report only what the change
  introduces or removes.
- A public hostname, URL, or identifier that this repo already publishes
  on purpose. Check the repo's `CLAUDE.md` and README before calling one
  a secret.
- Theoretical attacks with no path from an attacker-controlled input.

## How to work

Start from every place the diff reads something from outside the process:
arguments, environment, files, network, tool results, repo content. Follow
each one to where it is used. Then look at every place the diff writes
something out: logs, stdout, files, network. Then look for removed lines
in the diff; a removed check is the easiest thing to miss. One `Read` or
`Grep` to confirm a sink is fine; do not audit the whole repo.

Never include the value of a suspected secret in a finding. Describe it
by location and kind ("a bearer token on line 12").
