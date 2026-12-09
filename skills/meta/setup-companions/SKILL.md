---
name: setup-companions
description: Set up the three companion packs this library is designed to run with: ponytail, which makes the agent write only the code a task needs, i-have-adhd, which makes it answer action-first without preamble, and graphify, which maps the codebase into a knowledge graph the agent queries instead of grepping. Detects what is already installed, proposes the exact upstream command for the current tool, installs only when told to, and verifies by behaviour. Use when starting in a new repo, when answers or diffs feel bloated, when the agent greps blindly through a large repo, or when the user asks to set up companions.
---

# Setup Companions

Three third-party packs change how the agent works. `ponytail` (DietrichGebert) enforces least-code discipline: read the flow first, then stop at the first rung of the ladder that holds. `i-have-adhd` (ayghri) enforces answer shape: lead with the action, number the steps, never open with "Great question". `graphify` (Graphify-Labs) gives the agent context: it parses the repo into a knowledge graph (`graphify-out/`) and the agent runs `graphify query`, `path` and `explain` against it instead of reading files one by one.

None is part of this library and none is vendored here. They are installed from upstream, at their canonical source, and this skill prepares that install: detect, propose, verify, record.

## Ground rules

- **Suggest by default.** Print the exact command and stop. Run an installer only when the user has said to install — "install them", "force it", "yes, do it". Setting up never implies consent to execute third-party code.
- **Canonical sources only.** `DietrichGebert/ponytail` on GitHub or `@dietrichgebert/ponytail` on npm; `ayghri/i-have-adhd` on GitHub; `Graphify-Labs/graphify` on GitHub and `graphifyy` (double-y) on PyPI. Ponytail's own README warns about copies that ship `.exe` or `.dll` files — it never does. Graphify's README warns that other `graphify*` packages on PyPI are not affiliated — `pip install graphify` is the wrong package. If a source string differs, refuse and say why.
- **Never pipe a URL into a shell.** Run the documented command, or hand the user the snippet. No `curl | bash`, no unreviewed install script.
- **Precedence, stated once here.** The companions govern voice, code minimalism and how context is gathered. This library's skills govern the shape of their deliverable — a 20-item audit table is not a "list of 20" to be capped at five, and a missing 404 page is not code to cut. An explicit instruction inside a skill beats a general style rule.
- **Unknown is an answer.** If the tool exposes no registry and the filesystem is ambiguous, report unknown rather than assuming installed.
- **No nagging.** A declined companion is recorded as declined and not raised again unless the user asks.

## Step 1 - Detect

Read `.ai-skills/companions.json` first if it exists. Then ask the tool, then look at the filesystem, in that order.

| Companion | Canonical source | Signals |
|-----------|------------------|---------|
| `ponytail` | `DietrichGebert/ponytail`, npm `@dietrichgebert/ponytail` | Tool registry entry; `~/.claude/skills/ponytail/`; plugin marketplace cache; a ponytail section in `AGENTS.md` / `CLAUDE.md` |
| `i-have-adhd` | `ayghri/i-have-adhd` | Tool registry entry; `~/.claude/skills/i-have-adhd/`; the ten rules pasted into an instructions file; always-on flag `$CLAUDE_CONFIG_DIR/.i-have-adhd-always` (default `~/.claude`) |
| `graphify` | `Graphify-Labs/graphify`, PyPI `graphifyy` | `graphify --version` on PATH; `uv tool list` / `pipx list` showing `graphifyy`; `~/.claude/skills/graphify/` or `.claude/skills/graphify/`; a `graphify-out/` folder in the repo |

Registry first, when the tool has one: `/plugin` in Claude Code, `claude plugin list`, `codex plugin list`, or the tool's own equivalent. Graphify is not a plugin: it is a Python CLI that writes a skill into the tool, so check the CLI and the skill folder separately — the CLI on PATH without the skill means `graphify install` was never run. A directory on disk proves the files exist, not that the pack is active — say which signal you used.

## Step 2 - Report and stop

Show one table, then the commands, then wait:

| Companion | State | Signal | Action |
|-----------|-------|--------|--------|
| `ponytail` | missing / installed / unknown | registry \| path \| marker | install \| keep \| ask |
| `i-have-adhd` | missing / installed / unknown | ... | ... |
| `graphify` | missing / installed / unknown | ... | ... |

Commands for the tool in use, quoted exactly as upstream documents them:

```
# Claude Code
/plugin marketplace add DietrichGebert/ponytail
/plugin install ponytail@ponytail

/plugin marketplace add ayghri/i-have-adhd
/plugin install i-have-adhd@i-have-adhd

# graphify (shell, not slash commands; needs Python 3.11.5-3.14 and uv or pipx)
uv tool install graphifyy      # or: pipx install graphifyy
graphify install               # registers the /graphify skill (Claude Code is the default)
```

```
# Codex
codex plugin marketplace add DietrichGebert/ponytail
codex plugin add ponytail@ponytail

uv tool install graphifyy
graphify install --platform codex   # invoke as $graphify, not /graphify
```

Other agents (Cursor, Windsurf, Copilot, Gemini, Cline): there is no shared plugin path. The reliable option is the prompt file — copy ponytail's `AGENTS.md`, or its `skills/ponytail/SKILL.md`, or `skills/i-have-adhd/SKILL.md`, into the project's rules or instructions file. Graphify has its own installer per platform (`graphify cursor install`, `graphify install --platform gemini`, ...); take the command from its README's platform table. Read each repo's `INSTALL.md` before improvising a path.

Optional, ask before doing either:

- **i-have-adhd always-on.** Off by default; the plugin only loads its rules on `/i-have-adhd`. To load them every session, create an empty `.i-have-adhd-always` file in the Claude config dir (`$CLAUDE_CONFIG_DIR`, default `~/.claude`). Each Claude profile has its own config dir and its own plugin list — a flag in a profile without the plugin does nothing.
- **graphify query-first hook.** `graphify claude install` in a project adds a hook that nudges the agent to query the graph before grepping or reading files. It writes into the repo, so it is a per-project decision.

Stop here unless the user has already said to install.

## Step 3 - Install, only when told

Run the commands above in the user's tool. Things not to skip:

- **Codex needs a trust step.** After adding ponytail, open `/hooks` in Codex, trust its two lifecycle hooks, then start a new thread. Hooks that are not trusted do not run, and the pack looks installed but is inert.
- **Graphify needs a supported Python.** uv picks its newest Python, which can be past graphify's range (3.11.5-3.14); tree-sitter then has no prebuilt wheel and the install fails asking for a C++ compiler. Pin it: `uv tool install --python 3.14 graphifyy`.
- **Graphify needs PATH and a second step.** If `graphify` is not found after `uv tool install`, run `uv tool update-shell` and open a new shell. Installing the CLI alone does nothing for the agent; `graphify install` is what registers the skill. Codex also needs `multi_agent = true` under `[features]` in `~/.codex/config.toml`. If Python or uv is missing, stop and report it rather than installing a toolchain unasked.
- **No CLI path?** Hand over the marketplace snippet instead of inventing a command. A UI paste is a fine outcome.
- **Report what ran and what it printed.** If a command fails, stop and show the error rather than retrying variants.

## Step 4 - Verify by behaviour

An installed directory is not a working companion.

- `ponytail`: run `/ponytail` with no argument. It should report the current level (`lite`, `full`, `ultra`, `off`). Then ask for a small change and confirm the answer reuses what the repo already has instead of adding a dependency.
- `i-have-adhd`: ask a normal coding question. The response should lead with an action, number any multi-step work, and open without filler. If the format is unchanged, the pack is installed but not active — say so.
- `graphify`: `graphify --version` prints a version, and `/graphify` (`$graphify` in Codex) is listed as a skill in a new session. Building a graph (`/graphify .`) is the user's call — it writes `graphify-out/` into the repo and the docs/media pass spends model tokens — so verify the skill is present, not by running it.

If verification fails, report `installed, not verified` with the signal, never `done`.

## Step 5 - Record

Write or update `.ai-skills/companions.json` so a re-run is idempotent:

```json
{
  "ponytail": { "state": "installed", "source": "DietrichGebert/ponytail", "signal": "plugin list", "verified": true, "at": "2026-01-15" },
  "i-have-adhd": { "state": "installed", "source": "ayghri/i-have-adhd", "always_on": true, "verified": false, "at": "2026-01-15" },
  "graphify": { "state": "declined", "source": "Graphify-Labs/graphify", "at": "2026-01-15" }
}
```

States: `installed`, `declined`, `unknown`. Commit the file so a team shares the decision, or gitignore `.ai-skills/` when the installs are personal (user-scope plugins, per-machine profiles).

## Output

```
## Companions - <repo or workspace> - <date>

| Companion | State | Signal | Action taken |
|-----------|-------|--------|--------------|
| ponytail | installed | plugin list | ran /plugin install ponytail@ponytail |
| i-have-adhd | declined | asked | none |
| graphify | installed | graphify --version | ran uv tool install graphifyy; graphify install |

### Verified
- ponytail reports level `full`; a sample change reused the repo's Input component
- i-have-adhd: not verified (format unchanged after install)
- graphify on PATH; /graphify listed as a skill

### Needs a human decision
- [ ] Trust ponytail's hooks in Codex /hooks, then start a new thread
```

## Definition of done

Each companion is installed and verified by behaviour, declined and recorded, or reported unknown with the reason — no third from guessing. No unreviewed script was piped into a shell, and every source string matched the canonical repo. The tracker file exists and a re-run against it changes nothing.
