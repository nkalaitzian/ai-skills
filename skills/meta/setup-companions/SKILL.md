---
name: setup-companions
description: Set up the companion packs this library is designed to run with. Core, for every repo - ponytail (write only the code a task needs), i-have-adhd (answer action-first, no preamble) and graphify (query a knowledge graph of the codebase instead of grepping). Recommended, picked by what the repo is - superpowers (plan, test, verify), context7 (current library docs), a language-server plugin, playwright, chrome-devtools-mcp and frontend-design for a web UI, sculta for 3D assets in a game, Cloudflare's security-audit for a deep code-level vulnerability hunt, Raptor to test which findings are really exploitable and draft patches, claude-red's web, API and auth skills so the agent attacks your own app like a red team, headroom to compress logs and tool output before they reach the model, humanizer to strip AI tells from prose, marketing-skills for copy, SEO, CRO and email on a product site, and logo-design for a logo, app icon and brand kit. Detects what is installed, proposes the exact upstream command for the current tool, installs only when told to, and verifies by behaviour. Use when starting in a new repo, when answers or diffs feel bloated, when the agent greps blindly or guesses at library APIs, or when the user asks to set up companions.
---

# Setup Companions

Three third-party packs are core: they change how the agent works in any repo. `ponytail` (DietrichGebert) enforces least-code discipline: read the flow first, then stop at the first rung of the ladder that holds. `i-have-adhd` (ayghri) enforces answer shape: lead with the action, number the steps, never open with "Great question". `graphify` (Graphify-Labs) gives the agent context: it parses the repo into a knowledge graph (`graphify-out/`) and the agent runs `graphify query`, `path` and `explain` against it instead of reading files one by one.

A second tier is recommended per project. Each was picked from the most-starred Claude Code skills and plugins on GitHub (December 2026) because it does one job the core does not. Those marked with an upstream other than `claude-plugins-official` install from their own repo; the rest are in Anthropic's official marketplace, `anthropics/claude-plugins-official`:

| Companion | Upstream | Propose when | What it adds |
|-----------|----------|--------------|--------------|
| `superpowers` | `obra/superpowers` | The repo gets real feature work | Brainstorm, written plan, test-first, systematic debugging, verify before done |
| `context7` | `upstash/context7` | A dependency manifest exists (`package.json`, `pyproject.toml`, `Cargo.toml`, `go.mod`, `build.gradle*`, ...) | Current, version-matched library docs instead of the model's memory |
| `<lang>-lsp` | `anthropics/claude-plugins-official` | One per main language: `typescript-lsp`, `pyright-lsp`, `rust-analyzer-lsp`, `gopls-lsp`, `kotlin-lsp`, `jdtls-lsp`, `csharp-lsp`, `clangd-lsp` | Real diagnostics, go-to-definition and references after each edit |
| `playwright` | `microsoft/playwright-mcp` | The repo serves a web UI | Drives a real browser, so UI changes are checked, not assumed |
| `chrome-devtools-mcp` | `ChromeDevTools/chrome-devtools-mcp` | The repo serves a web UI and page speed, console errors or network calls matter | Performance traces with Core Web Vitals, console messages, network requests, CPU and network throttling in a live Chrome. Playwright checks that the UI works; this finds why it is slow or failing. Both can be installed together |
| `frontend-design` | `anthropics/claude-plugins-official` | The repo serves a web UI | Visual direction for new screens; this library's `ui-ux` skills cover flows, forms and motion |
| `sculta` | `wrong-nebula/sculta`, npm `sculta-3d` (an MCP server, not a plugin) | A game or 3D project: an engine project file (`project.godot`, `ProjectSettings/`, `*.uproject`, a `bevy` or `three` dependency) or this library's `game-design` skills in use | Agent-driven 3D modeling with no Blender: a short pipe language to `.glb`/`.obj`/`.stl`, zero-GPU 4-view PNG previews, and manifold and lint checks. Good for props, blockout and placeholder meshes. GPL-3.0: use the tool, never bundle its npm/WASM library into a shipped game (the meshes it exports are yours) |
| `cloudflare-security-audit` | `cloudflare/security-audit-skill` (not a plugin; a copied skill) | The repo is a service, API or library that handles auth, money or user data, and a release or a deep review is near | Code-level vulnerability hunt: parallel reviewers per file unit, an independent second check of every finding, PR diff review against a baseline. This library's `security-audit` is the configuration and launch check-up; this one reads the code for defects. A full audit costs roughly 1-2.5 h and $17-51 for a medium repo, so say so before proposing it |
| `raptor` | `gadievron/raptor`, tag `v3.1.0` (not a plugin; its own checkout, run in its Docker image) | A scanner or `cloudflare-security-audit` returned findings and you need to know which an attacker can actually use; or the repo parses untrusted input in C/C++ or ships a binary | Filters scanner false positives, validates exploitability (reachable, preconditions met, no mitigation in the way), writes PoCs and candidate patches for review and never applies them. Needs Docker. Runs are capped by `--max-cost-usd` (`/agentic` defaults to $10); say so before proposing it |
| `claude-red` | `SnailSploit/Claude-Red` (not a plugin; copied skills) | The user owns a web app or API with login, payments or user data and wants a red-team pass before launch | Attacker methodology per surface: `offensive-idor`, `-sqli`, `-xss`, `-ssrf`, `-file-upload`, `-business-logic`, `-race-condition`, `-jwt`, `-oauth`, `-api-security`, `offensive-reporting`. Copy only the `web`, `api`, `auth` and `utility` categories; the rest (EDR evasion, C2, phishing, lateral movement) is out of scope for auditing your own app |
| `headroom` | `headroomlabs-ai/headroom`, PyPI `headroom-ai` (a local proxy, not a plugin) | Sessions regularly pull in large logs, JSON tool output, lockfiles or search results, and token spend or limits are a complaint | Compresses tool output, logs and files locally before they reach the model, reversibly; upstream measures about 20% fewer input tokens for coding agents and 60-95% on JSON. Little gain on short prose prompts. Its anonymous telemetry beacon is on by default: set `HEADROOM_TELEMETRY=off` |
| `humanizer` | `blader/humanizer` | The repo ships prose people read: docs, a blog, landing copy, release notes, a README that sells | Rewrites text against 26 patterns of AI writing taken from Wikipedia's "Signs of AI writing" guide, keeping the meaning and matching the writer's voice |
| `marketing-skills` | `coreyhaines31/marketingskills` | The repo is a product or marketing site: pricing or landing pages, signup flow, email templates | 50+ skills for CRO, copywriting, SEO, ads, email and launch. This library's `prelaunch-audit` still owns the launch checklist; these write the copy and campaigns around it |
| `logo-design` | `kaankiziltug/logo-design-skill` | The product has no real logo or icon yet: a placeholder or missing `favicon.ico`, `icon.png`, `ic_launcher`, `AppIcon.appiconset`, or the user asks for a logo or brand kit | Brief, 3 SVG concepts and a stop for you to pick one, then tests (16 px, one-colour, reversed, shelf test), lockups, favicon and app-icon exports and brand guidelines. Its tools need Python 3. MIT, but the 1,400+ reference logos it ships are other companies' trademarks: study only, never put them in the product |

Considered and left out, so a re-run does not reopen them: `mattpocock/skills` and `addyosmani/agent-skills` duplicate superpowers' workflow (install one methodology, never two); `claude-mem` duplicates Claude Code's own memory and runs a background worker; `affaan-m/ECC` bundles hundreds of skills that overlap everything above; `planning-with-files` is covered by superpowers' plans; `serena` is covered by graphify plus an LSP plugin; `claude-hud` is cosmetic; `OmniRoute` (`cheaper-inference/OmniRoute`) keeps a session alive past a usage limit by rerouting it to other providers, which sends the repo's code to third parties with their own data terms, rewrites `~/.claude/settings.json`, and spoofs TLS fingerprints to get past provider blocks. If the user names it, run `ai-security-audit` Part B on it first. Propose any of these only if the user names it.

None is part of this library and none is vendored here. They are installed from upstream, at their canonical source, and this skill prepares that install: detect, propose, verify, record.

## Ground rules

- **Suggest by default.** Print the exact command and stop. Run an installer only when the user has said to install — "install them", "force it", "yes, do it". Setting up never implies consent to execute third-party code.
- **Canonical sources only.** `DietrichGebert/ponytail` on GitHub or `@dietrichgebert/ponytail` on npm; `ayghri/i-have-adhd` on GitHub; `Graphify-Labs/graphify` on GitHub and `graphifyy` (double-y) on PyPI. Ponytail's own README warns about copies that ship `.exe` or `.dll` files — it never does. Graphify's README warns that other `graphify*` packages on PyPI are not affiliated — `pip install graphify` is the wrong package. The recommended plugins install from `claude-plugins-official` only, the Cloudflare skill from `cloudflare/security-audit-skill` only, headroom from PyPI `headroom-ai` (not `headroom`) only, humanizer from `blader/humanizer` only, marketing-skills from `coreyhaines31/marketingskills` only, logo-design from `kaankiziltug/logo-design-skill` only, Raptor from `gadievron/raptor` at a release tag with its README's pinned image digest only, claude-red from `SnailSploit/Claude-Red` only, and sculta from npm `sculta-3d` (whose `repository` must be `wrong-nebula/sculta`) only; a same-named plugin from another marketplace is a different package. If a source string differs, refuse and say why.
- **Never pipe a URL into a shell.** Run the documented command, or hand the user the snippet. No `curl | bash`, no unreviewed install script.
- **Precedence, stated once here.** The companions govern voice, code minimalism, process and how context is gathered. Where superpowers and ponytail pull apart, ponytail decides how much code to write and superpowers decides whether to plan and test first. This library's skills govern the shape of their deliverable — a 20-item audit table is not a "list of 20" to be capped at five, and a missing 404 page is not code to cut. An explicit instruction inside a skill beats a general style rule.
- **Unknown is an answer.** If the tool exposes no registry and the filesystem is ambiguous, report unknown rather than assuming installed.
- **Recommend by signal, not by list.** Propose a recommended companion only when its "Propose when" column matches this repo, and name the file that matched. A Python CLI gets no `playwright`.
- **No nagging.** A declined companion is recorded as declined and not raised again unless the user asks.

## Step 1 - Detect

Read `.ai-skills/companions.json` first if it exists. Then ask the tool, then look at the filesystem, in that order.

| Companion | Canonical source | Signals |
|-----------|------------------|---------|
| `ponytail` | `DietrichGebert/ponytail`, npm `@dietrichgebert/ponytail` | Tool registry entry; `~/.claude/skills/ponytail/`; plugin marketplace cache; a ponytail section in `AGENTS.md` / `CLAUDE.md` |
| `i-have-adhd` | `ayghri/i-have-adhd` | Tool registry entry; `~/.claude/skills/i-have-adhd/`; the ten rules pasted into an instructions file; always-on flag `$CLAUDE_CONFIG_DIR/.i-have-adhd-always` (default `~/.claude`) |
| `graphify` | `Graphify-Labs/graphify`, PyPI `graphifyy` | `graphify --version` on PATH; `uv tool list` / `pipx list` showing `graphifyy`; `~/.claude/skills/graphify/` or `.claude/skills/graphify/`; a `graphify-out/` folder in the repo |
| recommended plugins | `claude-plugins-official` | `claude plugin list` entry `<name>@claude-plugins-official`; for `<lang>-lsp`, also the language-server binary on PATH |
| `sculta` | npm `sculta-3d` | `claude mcp list` shows `sculta` |
| `cloudflare-security-audit` | `cloudflare/security-audit-skill` | `~/.claude/skills/cloudflare-security-audit/SKILL.md` with `name: cloudflare-security-audit`; the clone at `~/src/security-audit-skill` |
| `raptor` | `gadievron/raptor` | The checkout at `~/src/raptor` (`git -C ~/src/raptor describe --tags`); `docker image ls danielcuthbert/raptor` |
| `claude-red` | `SnailSploit/Claude-Red` | `~/.claude/skills/offensive-*/SKILL.md`; the clone at `~/src/claude-red` |
| `headroom` | PyPI `headroom-ai` | `headroom --version`; `uv tool list` showing `headroom-ai` |
| `humanizer`, `marketing-skills`, `logo-design` | their own marketplaces | `claude plugin list` entry `humanizer@humanizer`, `marketing-skills@marketingskills` or `logo-design@logo-design-skill` |

Registry first, when the tool has one: `/plugin` in Claude Code, `claude plugin list`, `codex plugin list`, or the tool's own equivalent. Graphify is not a plugin: it is a Python CLI that writes a skill into the tool, so check the CLI and the skill folder separately — the CLI on PATH without the skill means `graphify install` was never run. Then scan the repo root for the recommended tier's signals: manifests, main languages by file count, a dev server script or `index.html`. A directory on disk proves the files exist, not that the pack is active — say which signal you used.

## Step 2 - Report and stop

Show one table, then the commands, then wait:

| Companion | State | Signal | Action |
|-----------|-------|--------|--------|
| `ponytail` | missing / installed / unknown | registry \| path \| marker | install \| keep \| ask |
| `i-have-adhd` | missing / installed / unknown | ... | ... |
| `graphify` | missing / installed / unknown | ... | ... |
| `superpowers` | missing / installed / not proposed | ... | ... |
| one row per other recommended companion whose signal matched | ... | ... | ... |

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

# recommended tier, official marketplace (built in; if missing: /plugin marketplace add anthropics/claude-plugins-official)
/plugin install superpowers@claude-plugins-official
/plugin install context7@claude-plugins-official
/plugin install typescript-lsp@claude-plugins-official   # swap for the repo's language
/plugin install playwright@claude-plugins-official       # web UI only
/plugin install chrome-devtools-mcp@claude-plugins-official  # web UI, speed or runtime errors
/plugin install frontend-design@claude-plugins-official  # web UI only

# recommended tier, own marketplaces (humanizer needs Claude Code 2.1.142+)
/plugin marketplace add blader/humanizer
/plugin install humanizer@humanizer
/plugin marketplace add coreyhaines31/marketingskills
/plugin install marketing-skills@marketingskills
/plugin marketplace add kaankiziltug/logo-design-skill
/plugin install logo-design@logo-design-skill

# headroom (shell; needs uv). `headroom wrap claude` starts Claude Code through the local proxy
uv tool install --python 3.13 "headroom-ai[all]"

# sculta (shell; needs Node 18+). Pinned: the project is weeks old and moves fast.
# Check the latest with `npm view sculta-3d version repository.url` and bump the pin deliberately.
claude mcp add sculta -- npx -y -p sculta-3d@0.4.6 sculta-mcp
# optional, project scope: its agent skill, so the model knows the pipe language without a tool call
#   download https://raw.githubusercontent.com/wrong-nebula/sculta/main/SKILL.md to .claude/skills/sculta/SKILL.md, read it, then keep it

# cloudflare-security-audit (shell; needs git and Node 18+). Do NOT use upstream's copy line:
# it targets ~/.claude/skills/security-audit and would delete this library's skill of the same name.
git clone https://github.com/cloudflare/security-audit-skill.git ~/src/security-audit-skill
cp -rL ~/src/security-audit-skill/skills/security-audit ~/.claude/skills/cloudflare-security-audit
# then change the `name:` line in ~/.claude/skills/cloudflare-security-audit/SKILL.md to: name: cloudflare-security-audit

# raptor (shell; needs git and Docker). Not installed into your agent: it runs its own Claude Code
# session inside the container. Tag and image digest pinned from its README; bump deliberately.
git clone --branch v3.1.0 https://github.com/gadievron/raptor.git ~/src/raptor
docker pull docker.io/danielcuthbert/raptor:latest@sha256:cb8367ffab35e8616da2e9464ebbd3abbf497ed19ee4839cd3ed279ac23cf98b
# run from ~/src/raptor, target mounted read-only, then type `raptor` inside
docker run -it -v "$PWD:/workspaces/raptor" -v "/path/to/your-app:/workspaces/target:ro" \
  docker.io/danielcuthbert/raptor:latest@sha256:cb8367ffab35e8616da2e9464ebbd3abbf497ed19ee4839cd3ed279ac23cf98b

# claude-red (shell; needs git). Do NOT use upstream's install.sh or clone into ~/.claude/skills:
# both nest skills two folders deep, where Claude Code does not find them, and bring all 23 categories.
git clone https://github.com/SnailSploit/claude-red.git ~/src/claude-red
for d in ~/src/claude-red/Skills/{web,api,auth,utility}/*/; do cp -r "$d" ~/.claude/skills/; done
```

```
# Codex
codex plugin marketplace add DietrichGebert/ponytail
codex plugin add ponytail@ponytail

uv tool install graphifyy
graphify install --platform codex   # invoke as $graphify, not /graphify
```

Other agents (Cursor, Windsurf, Copilot, Gemini, Cline): there is no shared plugin path. The reliable option is the prompt file — copy ponytail's `AGENTS.md`, or its `skills/ponytail/SKILL.md`, or `skills/i-have-adhd/SKILL.md`, into the project's rules or instructions file. Graphify has its own installer per platform (`graphify cursor install`, `graphify install --platform gemini`, ...); take the command from its README's platform table. For the recommended tier outside Claude Code, take the command from each upstream README (superpowers covers Codex, Cursor and Gemini; context7 has `npx ctx7 setup`). Read each repo's `INSTALL.md` before improvising a path.

Optional, ask before doing either:

- **i-have-adhd always-on.** Off by default; the plugin only loads its rules on `/i-have-adhd`. To load them every session, create an empty `.i-have-adhd-always` file in the Claude config dir (`$CLAUDE_CONFIG_DIR`, default `~/.claude`). Each Claude profile has its own config dir and its own plugin list — a flag in a profile without the plugin does nothing.
- **graphify query-first hook.** `graphify claude install` in a project adds a hook that nudges the agent to query the graph before grepping or reading files. It writes into the repo, so it is a per-project decision.

Stop here unless the user has already said to install.

## Step 3 - Install, only when told

Run the commands above in the user's tool. Things not to skip:

- **Codex needs a trust step.** After adding ponytail, open `/hooks` in Codex, trust its two lifecycle hooks, then start a new thread. Hooks that are not trusted do not run, and the pack looks installed but is inert.
- **Graphify needs a supported Python.** uv picks its newest Python, which can be past graphify's range (3.11.5-3.14); tree-sitter then has no prebuilt wheel and the install fails asking for a C++ compiler. Pin it: `uv tool install --python 3.14 graphifyy`.
- **Graphify needs PATH and a second step.** If `graphify` is not found after `uv tool install`, run `uv tool update-shell` and open a new shell. Installing the CLI alone does nothing for the agent; `graphify install` is what registers the skill. Codex also needs `multi_agent = true` under `[features]` in `~/.codex/config.toml`. If Python or uv is missing, stop and report it rather than installing a toolchain unasked.
- **LSP plugins need the server binary.** `typescript-lsp` without `typescript-language-server` on PATH does nothing. Each plugin's README under `claude-plugins-official/plugins/<name>/` names the binary and its install command; propose it alongside, and stop if the toolchain (npm, go, rustup, dotnet) is missing.
- **context7 works keyless at a low rate limit.** A free key from context7.com raises it; creating the key is the user's job, never yours.
- **cloudflare-security-audit is a copy, not a link.** Upstream says to copy with links resolved, so a skill that changes mid-audit does not mix versions. To update: `git -C ~/src/security-audit-skill pull`, copy again into the same renamed folder, re-apply the `name:` change. Before copying, check `~/.claude/skills/cloudflare-security-audit/` holds only the previous copy.
- **raptor reads hostile code; keep it in the box.** Run it only through the Docker image, not a manual install on the host, and mount the target read-only. Its PoCs run inside its sandbox against the local checkout, never against a deployed or third-party host. Patches land in the run directory for a human to review. To update: check out the new release tag and take the new image digest from its README.
- **claude-red is markdown; read it anyway.** Skim each copied `SKILL.md` for instructions to run scripts or fetch URLs before the first session, as `ai-security-audit` Part B requires. Use it only against systems the user owns or has written permission to test. To update: `git -C ~/src/claude-red pull` and copy again.
- **No CLI path?** Hand over the marketplace snippet instead of inventing a command. A UI paste is a fine outcome.
- **Report what ran and what it printed.** If a command fails, stop and show the error rather than retrying variants.

## Step 4 - Verify by behaviour

An installed directory is not a working companion.

- `ponytail`: run `/ponytail` with no argument. It should report the current level (`lite`, `full`, `ultra`, `off`). Then ask for a small change and confirm the answer reuses what the repo already has instead of adding a dependency.
- `i-have-adhd`: ask a normal coding question. The response should lead with an action, number any multi-step work, and open without filler. If the format is unchanged, the pack is installed but not active — say so.
- `graphify`: `graphify --version` prints a version, and `/graphify` (`$graphify` in Codex) is listed as a skill in a new session. Building a graph (`/graphify .`) is the user's call — it writes `graphify-out/` into the repo and the docs/media pass spends model tokens — so verify the skill is present, not by running it.
- `superpowers`: a new session lists its skills (`brainstorming`, `writing-plans`, `test-driven-development`, ...); asking for a feature starts with questions or a plan, not code.
- `context7`: ask how to do something in one of this repo's dependencies; the answer comes from a Context7 lookup for that library.
- `<lang>-lsp`: make a scratch edit with a type error and confirm the diagnostic appears; revert it.
- `playwright`: its browser tools are listed, and opening the dev server URL returns a page snapshot.
- `chrome-devtools-mcp`: its tools are listed (`performance_start_trace`, `list_console_messages`, ...), and a trace of the dev server URL returns LCP and CLS values. It needs Chrome installed; if none is found, report it rather than installing a browser.
- `sculta`: `npx -y -p sculta-3d@0.4.6 sculta --version` prints a version, and a new session lists its four MCP tools (`eval`, `inspect`, `tx`, `export`). Ask for a small prop, such as a crate with bevelled edges, and confirm a `.glb` plus a 4-view `.png` are written.
- `cloudflare-security-audit`: a new session lists both `security-audit` (this library) and `cloudflare-security-audit`. If only one is listed, the name was not changed or the copy overwrote the library's folder; stop and report which. Running an audit is the user's call, since it starts many agents and costs money.
- `raptor`: inside the container, `raptor` starts a session and `/scan /workspaces/target` (mechanical, no LLM spend) writes a report to the run directory. An LLM run (`/agentic /workspaces/target --max-cost-usd 5`) is the user's call.
- `headroom`: `headroom doctor` passes; a session started with `headroom wrap claude` shows savings in `headroom perf` after it reads a large log.
- `humanizer`, `marketing-skills`: a new session lists `humanizer` and `copywriting`; humanizing a paragraph with "game-changer" and "It's not just X, it's Y" removes both and keeps the facts.
- `logo-design`: a new session lists `logo-design`; asking for a logo for a named app returns brief questions or stated assumptions, then 3 SVG concepts, and stops before building the kit.
- `claude-red`: a new session lists `offensive-idor` and `offensive-jwt`, and no skill from another category. Asking how an attacker would read another user's record loads `offensive-idor`.

If verification fails, report `installed, not verified` with the signal, never `done`.

## Step 5 - Record

Write or update `.ai-skills/companions.json` so a re-run is idempotent:

```json
{
  "ponytail": { "state": "installed", "source": "DietrichGebert/ponytail", "signal": "plugin list", "verified": true, "at": "2026-01-15" },
  "i-have-adhd": { "state": "installed", "source": "ayghri/i-have-adhd", "always_on": true, "verified": false, "at": "2026-01-15" },
  "typescript-lsp": { "state": "installed", "source": "typescript-lsp@claude-plugins-official", "signal": "package.json, 212 .ts files", "verified": true, "at": "2026-01-15" }
}
```

States: `installed`, `declined`, `unknown`. A recommended companion whose signal did not match gets no entry, so a later re-run can propose it once the repo grows a web UI or a new language. Commit the file so a team shares the decision, or gitignore `.ai-skills/` when the installs are personal (user-scope plugins, per-machine profiles).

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

Each core companion, and each recommended one whose signal matched, is installed and verified by behaviour, declined and recorded, or reported unknown with the reason — no third from guessing. No unreviewed script was piped into a shell, and every source string matched the canonical repo. The tracker file exists and a re-run against it changes nothing.
