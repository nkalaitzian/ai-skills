---
name: setup-companions
description: Set up the two companion behavior packs this library is designed to run with: ponytail, which makes the agent write only the code a task needs, and i-have-adhd, which makes it answer action-first without preamble. Detects what is already installed, proposes the exact upstream command for the current tool, installs only when told to, and verifies by behaviour. Use when starting in a new repo, when answers or diffs feel bloated, or when the user asks to set up companions.
---

# Setup Companions

Two third-party packs change how the agent behaves on every turn. `ponytail` (DietrichGebert) enforces least-code discipline: read the flow first, then stop at the first rung of the ladder that holds. `i-have-adhd` (ayghri) enforces answer shape: lead with the action, number the steps, never open with "Great question".

Neither is part of this library and neither is vendored here. They are installed from upstream, at their canonical source, and this skill prepares that install: detect, propose, verify, record.

## Ground rules

- **Suggest by default.** Print the exact command and stop. Run an installer only when the user has said to install — "install them", "force it", "yes, do it". Setting up never implies consent to execute third-party code.
- **Canonical sources only.** `DietrichGebert/ponytail` on GitHub or `@dietrichgebert/ponytail` on npm; `ayghri/i-have-adhd` on GitHub. Ponytail's own README warns about copies that ship `.exe` or `.dll` files — it never does. If a source string differs, refuse and say why.
- **Never pipe a URL into a shell.** Run the documented command, or hand the user the snippet. No `curl | bash`, no unreviewed install script.
- **Precedence, stated once here.** The companions govern voice and code minimalism. This library's skills govern the shape of their deliverable — a 20-item audit table is not a "list of 20" to be capped at five, and a missing 404 page is not code to cut. An explicit instruction inside a skill beats a general style rule.
- **Unknown is an answer.** If the tool exposes no registry and the filesystem is ambiguous, report unknown rather than assuming installed.
- **No nagging.** A declined companion is recorded as declined and not raised again unless the user asks.

## Step 1 - Detect

Read `.ai-skills/companions.json` first if it exists. Then ask the tool, then look at the filesystem, in that order.

| Companion | Canonical source | Signals |
|-----------|------------------|---------|
| `ponytail` | `DietrichGebert/ponytail`, npm `@dietrichgebert/ponytail` | Tool registry entry; `~/.claude/skills/ponytail/`; plugin marketplace cache; a ponytail section in `AGENTS.md` / `CLAUDE.md` |
| `i-have-adhd` | `ayghri/i-have-adhd` | Tool registry entry; `~/.claude/skills/i-have-adhd/`; the ten rules pasted into an instructions file |

Registry first, when the tool has one: `/plugin` in Claude Code, `claude plugin list`, `codex plugin list`, or the tool's own equivalent. A directory on disk proves the files exist, not that the pack is active — say which signal you used.

## Step 2 - Report and stop

Show one table, then the commands, then wait:

| Companion | State | Signal | Action |
|-----------|-------|--------|--------|
| `ponytail` | missing / installed / unknown | registry \| path \| marker | install \| keep \| ask |
| `i-have-adhd` | missing / installed / unknown | ... | ... |

Commands for the tool in use, quoted exactly as upstream documents them:

```
# Claude Code
/plugin marketplace add DietrichGebert/ponytail
/plugin install ponytail@ponytail

/plugin marketplace add ayghri/i-have-adhd
/plugin install i-have-adhd@i-have-adhd
```

```
# Codex
codex plugin marketplace add DietrichGebert/ponytail
codex plugin add ponytail@ponytail
```

Other agents (Cursor, Windsurf, Copilot, Gemini, Cline): there is no shared plugin path. The reliable option is the prompt file — copy ponytail's `AGENTS.md`, or its `skills/ponytail/SKILL.md`, or `skills/i-have-adhd/SKILL.md`, into the project's rules or instructions file. Read each repo's `INSTALL.md` before improvising a path.

Stop here unless the user has already said to install.

## Step 3 - Install, only when told

Run the commands above in the user's tool. Three things not to skip:

- **Codex needs a trust step.** After adding ponytail, open `/hooks` in Codex, trust its two lifecycle hooks, then start a new thread. Hooks that are not trusted do not run, and the pack looks installed but is inert.
- **No CLI path?** Hand over the marketplace snippet instead of inventing a command. A UI paste is a fine outcome.
- **Report what ran and what it printed.** If a command fails, stop and show the error rather than retrying variants.

## Step 4 - Verify by behaviour

An installed directory is not a working companion.

- `ponytail`: run `/ponytail` with no argument. It should report the current level (`lite`, `full`, `ultra`, `off`). Then ask for a small change and confirm the answer reuses what the repo already has instead of adding a dependency.
- `i-have-adhd`: ask a normal coding question. The response should lead with an action, number any multi-step work, and open without filler. If the format is unchanged, the pack is installed but not active — say so.

If verification fails, report `installed, not verified` with the signal, never `done`.

## Step 5 - Record

Write or update `.ai-skills/companions.json` so a re-run is idempotent:

```json
{
  "ponytail": { "state": "installed", "source": "DietrichGebert/ponytail", "signal": "plugin list", "verified": true, "at": "2026-01-15" },
  "i-have-adhd": { "state": "declined", "source": "ayghri/i-have-adhd", "at": "2026-01-15" }
}
```

States: `installed`, `declined`, `unknown`. Keep the file in the repo so a team shares the decision.

## Output

```
## Companions - <repo or workspace> - <date>

| Companion | State | Signal | Action taken |
|-----------|-------|--------|--------------|
| ponytail | installed | plugin list | ran /plugin install ponytail@ponytail |
| i-have-adhd | declined | asked | none |

### Verified
- ponytail reports level `full`; a sample change reused the repo's Input component
- i-have-adhd: not verified (format unchanged after install)

### Needs a human decision
- [ ] Trust ponytail's hooks in Codex /hooks, then start a new thread
```

## Definition of done

Each companion is installed and verified by behaviour, declined and recorded, or reported unknown with the reason — no third from guessing. No unreviewed script was piped into a shell, and every source string matched the canonical repo. The tracker file exists and a re-run against it changes nothing.
