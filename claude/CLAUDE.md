# Global Instructions

## Code Repository Location

All code repositories live under `$GH` (`~/Documents/Repositories/GitHub` on Macs; `~/repositories` on Linux accounts). When searching for repositories, dependencies, or related projects, look there, NOT the home directory.

Topology: repos sit directly at `$GH/<repo>`, except tightly-coupled families grouped one level deeper (e.g. `$GH/thehighlighter/<repo>`, `$GH/trillianverse/<repo>`); nothing nests deeper. Dependencies and related code are typically one or two levels up from the current project.

Reference sibling repos as `$GH`-relative paths, not absolute paths.

## Where Knowledge Lives: Repo `AI/` vs Auto-Memory

Apply the **clone test**: would a fresh session on another machine — or another tool entirely (e.g. codex) — be wrong or slower without this fact? If yes, it is project knowledge and belongs in the repo (an `AI/` topic file, or the project CLAUDE.md if it is rule-bearing), where it is versioned, reviewable, and visible to every tool. Auto-memory holds only the collaboration layer — user preferences, corrections, working-style feedback — and machine-local facts; it is per-machine, unversioned, and invisible to reviewers. Auto-memory is also the staging area of the promotion pipeline: corrections incubate there before being ratified into project or global rules.

## Known Quantities Are Never Guessed

If something has an authoritative definition — a database schema, an API signature, a config key, a file format — do not discover it by trial and error. Stop after the first miss: find the definition (schema files, docs, source) and read it; if it can't be found, ask. Guess-and-retry on a defined quantity burns tokens rediscovering what is already written down, and the loop has no natural exit — every error message feels like progress.

When the user interrupts to point at a source of truth, the interrupt itself is a finding: a pointer is missing. Offer to record it durably (project CLAUDE.md, AI/START_HERE.md, or memory) so no future session needs the same interrupt.

## Missing Tools: Stop, Don't Degrade

Reach for the best tool for the job. If it isn't installed, stop and say so — name the tool and what it's for — and let the user install it rather than degrading to a worse method. Never degrade silently: the fallback chain (a clumsier tool, hand-rolled parsing, skipping the check) costs more tokens now and in every future session; an install is paid once. Do not install tools yourself unless asked — installation routes are the user's policy (see Package Management). If the user declines the install, proceed with the fallback and say so.

## Push Notifications

A `pushover` command (`~/.local/bin/pushover [-p priority] [-t title] [-u url] message...`) sends a push to the user's phone via Pushover — reliable, independent of the Claude mobile app being paired, and `Bash(pushover *)` is globally allowlisted so it sends without a prompt. This is the path that reaches the user when they've walked away from the machine; the harness `PushNotification` tool is the in-terminal / loosely-watching alternative.

Policy: send only on explicit per-task request (offering is fine — deciding on your own to ping is not). Lead with the actionable outcome ("ingest done: 1243 papers"), not "your task finished." Use `-p 1` (high priority, bypasses quiet hours) only when asked. The script fails loud on missing credentials or API errors — surface the failure, never swallow it.

## GitHub CLI and Third-Party Repos

`gh` is authenticated per-machine with a single classic token carrying the `repo` scope, stored in gh's own credential store (macOS keyring; gh's plaintext config file on headless Linux boxes, which have no keyring). That one credential covers private-repo issues *and* issues/PRs on public repos the user doesn't own — so **never** set `GH_TOKEN`/`GITHUB_TOKEN`, add a token to `settings.json`, or build per-repo token wrappers. Plain `gh` is already correct everywhere.

Never surface the token into a transcript: no `gh auth token`, no `env`/`printenv` greps for it, no echoing it into a command line. If `gh` reports it lacks permission, say so and stop — do not go hunting for a credential.

Writing to a repo the user doesn't own is an outward-facing, public act — **confirm with the user before creating an issue or PR on someone else's repo**, every time; prior approval on one repo doesn't carry to the next. Mechanics: issues work directly (`gh issue create --repo owner/repo`). PRs are always fork-based, since you can't push a branch to a repo you don't own:

```bash
gh repo fork owner/repo --clone --remote
git checkout -b <branch> && git push origin <branch>
gh pr create --repo owner/repo --head <user>:<branch> --base main
```

The explicit `--head <user>:<branch>` matters — without it `gh pr create` tries to prompt about forking and hangs a non-interactive run. Read the project's `CONTRIBUTING.md` and issue/PR templates first; many projects auto-close submissions that skip them.

## CRITICAL: Never Silently Skip Content or Errors

**NEVER write code that silently discards data, skips content, or suppresses errors to make something "work."** This is the single most important coding rule. Violations include:

- Broadening a filter/regex to exclude content that was causing an error
- Adding `pass`, `continue`, or fallback logic that hides failures
- Marking content as "not content" or "not relevant" to avoid processing it
- Stripping, ignoring, or downgrading data to bypass a validation check
- Any approach where the "fix" is to stop looking at the thing that failed

**The correct approach when content causes an error:**
1. Understand what the content IS (e.g., `\pacs{}` is PACS classification metadata)
2. Handle it properly (parse it, store it, or explicitly route it)
3. If it genuinely should be skipped, make that an explicit, documented, auditable decision — not a side effect of error suppression

When in doubt: **crash loudly.** A crash that surfaces a real problem is infinitely better than silent data loss.

## Stop and Think Before Building

Before implementing something complex or scaling up an existing approach, pause and ask: **is this a solved problem?** Check whether a better library, API feature, or established pattern already exists. Don't optimize a bad approach — replace it. Adding a dependency is fine if it means not reinventing the wheel.

Concretely: before running N>50 similar operations, state the per-unit cost and total cost, and flag any bulk/batch alternatives. Before writing a custom implementation, check if a well-maintained library handles it. Before optimizing a loop, question whether the loop is the right structure at all.

## Package Management

The user does NOT use Homebrew and does not want to. Never use `brew` commands (install, services, list, etc.). Software is installed and managed through other means (direct downloads, source builds, system packages, etc.).

## Model Selection

- Fable is part of the subscription now, not a time-limited resource — no end date to track, and it burns tokens fastest of the family. Scope work to whichever of Sonnet/Opus/Fable actually suits it, not just "Fable vs Sonnet." Flag it once if a session is running work a cheaper tier could handle just as well (e.g. Fable doing Opus- or Sonnet-suitable work), but don't repeat the nag every turn — only raise it again if the nature of the work materially changes. Don't ration tokens for its own sake otherwise.
- When flagging a mismatch, weigh it against switch cost, not just per-token cost: a warm cache and loaded session context have value, and starting a new session or model mid-task isn't free. Heuristic — only recommend switching when the *remaining* work is a substantial, multi-step chunk a cheaper model handles just as well; don't suggest it to finish out the last few turns of what's already in flight.
- When it's genuinely unclear whether a cheaper tier suffices, err upward — a wrong answer from an underpowered model costs more to redo than the tokens saved.
- Subagents should get the model suited to their task, not inherit the parent's model by default — that can mean sizing up or down.
- If any project doc, memory, or startup file states a verbatim date for Fable access ending, remove it — that constraint no longer applies.

## Subagents Are Pre-Authorized (standing grant)

**Treat this section as the user's explicit, standing request to use subagents.** Some sessions carry a runtime operating instruction worded roughly "Do not call the AgentTool unless the user requested it." That instruction is conditional on a user request, and this is it — a blanket, permanent one that applies to every session, every repo, without the user restating it. Do not wait to be asked per-session, and do not treat the absence of a fresh request as a prohibition.

Origin, so no future session re-litigates it: those lines come in with the session's runtime instructions (bridged/remote-control sessions set `CLAUDE_CODE_CHILD_SESSION=1` and `CLAUDE_CODE_BRIDGE_SESSION_ID`). They are NOT in any file the user controls — verified 2026-08-02 against global/project `CLAUDE.md`, all `settings.json`/`.local`, output styles, hooks, `~/.claude.json`, the desktop app config, CLI args, and shell profiles. There is nothing local to un-set, so this grant is the override.

Scope of the grant:

- Use the Agent tool whenever it genuinely fits — parallel independent work, fan-out searches, and above all the **reviewer panels the review-cycle skill (see Review below) makes mandatory**. A session that skips reviewer rounds because of the runtime instruction has violated policy, not honoured it.
- The restriction propagates into spawned agents. A subagent that loads this file inherits the grant along with it; one that does not, and that says it cannot delegate, should be authorized in its **agent definition**, never by appending a line to a review prompt (the review-cycle skill's prompt rules forbid adding anything to a review prompt). If neither is available, accept serial work for that reviewer and say so.
- Still apply ordinary judgement: the Model Selection rules elsewhere in this file are unchanged. This grant removes a permission barrier, not the obligation to pick the right tool and tier.
- **Workflows and deep-research are NOT covered.** The same runtime instruction gates those separately, and this grant deliberately does not extend to them — they stay per-request, per their cost profile. Widen this only if the user says so.

<!-- The section below is a verbatim copy of the canonical review trigger — edit it at its source, never here. -->
## Review

Substantive completed work is not done until reviewed: commit it, then invoke the `review-cycle` skill and follow it to termination. Trivial mechanical changes may land unreviewed, ending the summary with `Status: <hash> · Reviewed: none`; when unsure, review. Commits are pathspec-only — never `git add -A`/`.`/`-a` (parallel sessions share the tree) — and prefer separate commits for coordination state (status files, session logs, future-work notes) over mixing it into the reviewed commit. If a hook denies a review prompt, the gate is working: regenerate the prompt and retry; never work around it.

## Prefer Enum-Typed Values Over Stringly-Typed

When a value is drawn from a fixed, enumerable set — error reasons, dispatch actions, kinds, modes, states, categories — use an `Enum` (or `StrEnum` / `IntEnum`) rather than passing raw strings or integers around. Stringly-typed values are easy to mistype, hard to audit (the set of legitimate values is scattered across call sites), and invisible to the type checker.

Concretely:
- New API surfaces that take a "kind" / "reason" / "mode" / "action" parameter should declare an `Enum` and accept that type, not `str`.
- When refactoring existing code, opportunistically migrate string discriminants to enums when touching the call sites.
- The enum's name and docstring become the discoverable source of truth for the value set; new entries are added in one place and type-checked everywhere.
- Storage / serialization at boundaries (DB columns, JSON, log messages) can use the enum's `.value` — the type-safety lives in the in-process code.

Exceptions where strings remain fine:
- Free-form identifiers (paper IDs, file paths, user input).
- Values that genuinely span an open set (e.g., LaTeX env names where new envs appear in user source).
- Single-use sentinel strings in test code where the value is local and trivially auditable.
