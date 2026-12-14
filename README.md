# AI Skills

**A growing library of portable AI skills, grouped by category: launch and security audits, Android release and Compose checks, UI/UX patterns, game design and game foundations, and a video-to-skill workflow. Works with Claude, ChatGPT, Codex, Gemini, DeepSeek, Cursor, Windsurf, Copilot, or any other model.**

No API keys and no runtime for the audit skills. They are plain markdown; `install.sh` (bash) and `install.ps1` (PowerShell) convert them into whatever format your AI tool actually reads. The one exception is `create-skill`, which shells out to `yt-dlp` to pull the video it learns from.

```
skills/
├── launch/              ship-readiness and legal/trust audits
│   ├── prelaunch-audit/     12 launch checks (404, SEO, OG, analytics ...)
│   ├── legal-trust-audit/   20 legal / trust checks (policies, consent ...)
│   ├── security-audit/      15 app security checks (secrets, authz, sessions, headers ...)
│   ├── supply-chain-audit/  9 dependency and CI/CD checks (advisories, OIDC, SBOM ...)
│   └── ai-security-audit/   11 AI checks (prompt injection, tools, local-only plugins/MCP ...)
├── android/             Play release, Compose quality, agent setup
│   ├── play-readiness-audit/   target API, 16 KB, permissions, listing
│   ├── compose-quality-audit/  state, recomposition, insets, a11y
│   └── agent-setup/            AGENTS.md, skills, hooks, device checks
├── ui-ux/               interface craft
│   ├── micro-interactions/  motion, feedback and interaction laws
│   ├── form-ux/             labels, errors, progress, selected states
│   ├── ux-flows/            stable actions, scroll, empty states
│   └── button-padding/      optical padding, em scaling, icon insets
├── game-design/
│   ├── impact-feedback/     hit flash, sound, shake, hitstop, kill beats
│   └── game-foundations/    Jolt, Terrain3D, Effekseer, Voxel Tools, Recast
└── meta/
    ├── create-skill/        video to skill: yt-dlp, transcripts, authoring
    └── setup-companions/    detect and suggest the core and per-project companion packs
skills.manifest         the index both installers read
install.sh              bash installer
install.ps1             PowerShell installer
```

## Skills available today

Every skill is a self-contained workflow: what to inspect, what evidence to collect, what it may change, and how to know it is done.

| Category | Skill | Use it when | It checks |
|----------|-------|-------------|-----------|
| `launch` | **`prelaunch-audit`** | You are about to launch a site or app, or the SEO / 404 / Open Graph / analytics setup feels unfinished. | Custom 404, CTA above the fold, per-page title and meta description, Open Graph image, favicon set, `robots.txt`, `sitemap.xml`, alt text, loading states, privacy policy page, analytics installed. |
| `launch` | **`legal-trust-audit`** | You need the "don't get sued" pass: policies, cookie banner, checkout, claims, accessibility, deletion requests. | 20 items: privacy policy, terms, refunds, cookies, consent banner, form consents, data minimization, third-party SDKs, dark patterns, hidden fees, fake reviews, unsupported claims, alt text, contrast, keyboard access, business details, minors, unsubscribe, asset licenses, data deletion. |
| `launch` | **`security-audit`** | You are about to launch, just added auth or payments, or want a "security check-up" before a review. | 15 items: secrets, object-level access control, authentication, sessions and JWTs, injection and XSS, CSRF/CORS, security headers, TLS, data protection and PII, misconfiguration, API and webhook abuse, uploads, fail-closed errors, logging and alerting, mobile hardening. Hands off to the two audits below. |
| `launch` | **`supply-chain-audit`** | You added or upgraded dependencies, a scanner floods you with advisories, or you want to know whether CI could be turned against you. | 9 items: dependency inventory, vulnerability scans for every ecosystem, reachability triage, remediation and accepted risk, install and publish hygiene, provenance/SBOM/signing, CI permissions and secrets, the CI gate and patch SLA, deploy environments and cloud. |
| `launch` | **`ai-security-audit`** | The app calls a model, or you are about to install a skill, plugin or MCP server. | 11 items: indirect prompt injection, tool privilege and confirmation, system prompt leakage, output handling, retrieval tenant isolation, cost bounds, model supply chain, then every skill/plugin/MCP server read file by file, checked for egress (local-only by default), and pinned. |
| `android` | **`play-readiness-audit`** | You are submitting an Android app, bumping `targetSdk`, or a Play Console warning needs triage. | 15 items: current target API and behavior changes, 16 KB native libraries, signing and AAB, dangerous permissions, foreground services, data safety and account deletion, edge-to-edge, predictive back, large-screen adaptivity, background work, billing and ads policy, baseline profiles, crash and ANR readiness, store listing, testing tracks and pre-launch report. |
| `android` | **`compose-quality-audit`** | A Compose screen is janky, loses state, recomposes too much, or is up for review before shipping. | 12 items: state hoisting and UDF, stability and strong skipping, lazy-list keys, side effects, derived state and deferred reads, insets and IME, accessibility, navigation and predictive back, previews, test quality, release performance, code health. |
| `android` | **`agent-setup`** | An agent works on an Android repo but guesses at commands, skips tests, or reports success without running the app. | A short `AGENTS.md` with real commands and module map, trusted Android skills vetted for local-only behavior, a build/test/lint/install/screenshot verification script, hooks that enforce checks and protect tests, and a sample task to prove the loop. |
| `ui-ux` | **`micro-interactions`** | The UI feels static, janky or over-animated, or you are polishing a key flow. | Confirmation pulse, shared-element expansion, icon crossfade, rubber-band edges, masked reveals, focus staging, animation frequency, plus Fitts, Hick and Doherty's laws. |
| `ui-ux` | **`form-ux`** | Users get stuck, submit twice, or cannot tell what went wrong. | Labels above inputs, errors that explain the fix, multi-step progress, obvious selected states, explained disabled buttons, separated destructive actions. |
| `ui-ux` | **`ux-flows`** | A flow feels jumpy, users lose their place, or long copy is hard to read. | Stable primary action, preserved scroll position, empty states that teach, readable line length. |
| `ui-ux` | **`button-padding`** | Buttons look lopsided, padding is hand-tuned per size, or an icon sits off-centre. | Side padding from the line's empty space, em-based padding, gap tied to the sides, 1lh icons, negative icon margin for equal insets. |
| `game-design` | **`impact-feedback`** | Attacks deal damage but feel weightless or mushy, or every hit feels identical. | Hit flash, frame-synced impact sound, directional particles, knockback on both bodies, screen shake, hitstop, and a distinct kill beat — each scaled by attack weight. |
| `game-design` | **`game-foundations`** | You are starting a 3D game with a coding agent, or physics, terrain, particles, digging or NPC pathfinding are being written from scratch. | Jolt physics, Terrain3D landscapes, Effekseer particle effects, Voxel Tools destruction, Recast navigation, the agent reading the pinned source, and one implementation per subsystem. |
| `meta` | **`create-skill`** | A reel, talk or tutorial teaches a repeatable method you want to keep. | Pulls the video with `yt-dlp`, transcribes it (captions first, `whisper.cpp` when there are none), distils the method with timestamps, then writes or updates a skill and registers it in both installers. |
| `meta` | **`setup-companions`** | You want the companion packs this library is built to run with, or the agent's diffs and answers feel bloated, it greps blindly through a large repo, or it guesses at library APIs. | Detects whether the core packs (`ponytail`, `i-have-adhd`, `graphify`) and the ones this repo calls for (`superpowers`, `context7`, a language-server plugin, `playwright`, `chrome-devtools-mcp`, `frontend-design`, `sculta`, `cloudflare-security-audit`, `raptor`, `claude-red`, `headroom`, `humanizer`, `marketing-skills`, `logo-design`) are installed, proposes the exact upstream command for your tool, installs only when told to, verifies by behaviour, and records the decision. |

The launch, security and legal audits read the repo **and** the deployed site, verify headers and behavior, fix the mechanical gaps, and return a risk-ranked report. The Android skills read the Gradle config, build the release artifact, install the app on a device or emulator, and report what they actually observed. The UI/UX skills inspect components, CSS, copy and flows, then fix the interaction details. None of them invent your business details or claim you are compliant.

`play-readiness-audit` tracks Play rules that change yearly. Verify the target API level, the 16 KB deadline, and testing-track rules in Play Console or the linked Google docs before submitting; the skill tells you where those decisions live.

`create-skill` is the one skill that needs local tools: `yt-dlp` to fetch the video, plus `ffmpeg` and `whisper.cpp` when the video has no captions. Setup, per-OS install commands and the transcription routes are in its first step; everything else in the library runs with no dependencies.

## What's coming

The library is intentionally broader than launch audits. Planned additions include:

- **Deeper Android coverage** — Compose migration, baseline profiles, crash and ANR triage, and Play policy changes as they land.
- **Deeper security coverage** — ASVS verification levels, threat modeling, and incident runbooks.
- **Deeper UI/UX coverage** — navigation, responsive layout, data density, design systems, and motion guidelines.
- **More game design** — `impact-feedback` is the first; core loops, difficulty curves, progression, economy, playtesting, and retention done ethically are next.
- **More audits and playbooks** — performance, accessibility, content, and platform-specific launch checks as they become useful.

The installers will grow with the library; each new skill follows the same `skills/<name>/SKILL.md` format.

## Quick start

```bash
git clone https://github.com/nkalaitzian/ai-skills.git
cd ai-skills
./install.sh --list          # skills and supported tools
./install.sh --tool claude   # install for your tool
```

Windows PowerShell:

```powershell
git clone https://github.com/nkalaitzian/ai-skills.git
cd ai-skills
.\install.ps1 -List
.\install.ps1 -Tool claude
```

Or run the installer without cloning:

```bash
curl -fsSL https://raw.githubusercontent.com/nkalaitzian/ai-skills/main/install.sh | bash -s -- --tool claude
```

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/nkalaitzian/ai-skills/main/install.ps1))) -Tool claude
```

`install.sh` requires `bash` and `curl` (macOS, Linux, WSL, or Git Bash on Windows). `install.ps1` requires Windows PowerShell 5.1+ or PowerShell 7+. Add `--dry-run` / `-DryRun` to see every path before anything is written.

### Run `setup-companions` without installing it

`setup-companions` is a one-off: you run it once per repo, so it does not need to live in your skills folder. Open your agent in the repo you want to set up and paste:

```text
Read https://raw.githubusercontent.com/nkalaitzian/ai-skills/main/skills/meta/setup-companions/SKILL.md and follow it for this repo. Suggest only; do not install anything until I say so.
```

This works in any agent that can fetch a URL (Claude Code, Codex, Cursor, Gemini CLI, Copilot agent mode). If yours cannot, open the link in a browser and paste the file's contents instead. Nothing is written to your machine except what the skill itself records in `.ai-skills/companions.json`, and it installs nothing until you say "install".

## Install per model

| Tool | Command | Installs to | Invoke with |
|------|---------|-------------|-------------|
| Claude Code | `./install.sh --tool claude` | `~/.claude/skills/<skill>/SKILL.md` | "Run a prelaunch audit on this site" |
| OpenAI Codex CLI | `./install.sh --tool codex` | `~/.codex/prompts/<skill>.md` | `/prelaunch-audit`, `/legal-trust-audit` |
| Gemini CLI | `./install.sh --tool gemini` | `~/.gemini/commands/<skill>.toml` | `/prelaunch-audit` |
| ChatGPT | `./install.sh --tool chatgpt` | `./ai-skills-prompts/<skill>.md` | Paste into Custom GPT / Project / API system prompt |
| DeepSeek | `./install.sh --tool deepseek` | `./ai-skills-prompts/<skill>.md` | Paste into system prompt |
| Cursor | `./install.sh --tool cursor` (from project root) | `./.cursor/rules/<skill>.mdc` | Ask the agent to run the audit |
| Windsurf | `./install.sh --tool windsurf` | `./.windsurf/workflows/<skill>.md` | `/prelaunch-audit` |
| GitHub Copilot | `./install.sh --tool copilot` | `./.github/instructions/<skill>.instructions.md` | Ask Copilot Chat to run the audit |
| Orca | `./install.sh --tool orca` | `./skills/<skill>/SKILL.md` | Ask the bot to run the audit |
| Any other LLM | `./install.sh --tool generic` | `./ai-skills-prompts/<skill>.md` | Paste as system prompt |

On Windows, every command above has a PowerShell twin: `.\install.ps1 -Tool <tool>`.

### Windows / PowerShell

`install.ps1` installs the same skills with native Windows paths and writes UTF-8 without a BOM. It supports every target:

```powershell
.\install.ps1 -List
.\install.ps1 -Tool claude
.\install.ps1 -Tool chatgpt -Project C:\code\my-site
.\install.ps1 -Tool cursor -Project C:\code\my-site
.\install.ps1 -Tool all
```

Without cloning:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/nkalaitzian/ai-skills/main/install.ps1))) -Tool claude
```

If script execution is blocked by policy:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Tool claude
```

Options use the same names as switches: `-Tool`, `-Skills`, `-Project`, `-Dir`, `-DryRun`, `-List`, `-Help`.

### Claude Code

```bash
./install.sh --tool claude
```

Installs both skills as personal skills. Restart Claude Code, run `/skills` to confirm, then ask:

> Run a prelaunch audit on this repo and the deployed URL https://example.com

For project-only skills (shared with a team through git):

```bash
./install.sh --tool claude --dir .claude/skills
```

### ChatGPT

```bash
./install.sh --tool chatgpt --project ~/code/my-site
```

Then use one of these:

- **Custom GPT:** paste `ai-skills-prompts/prelaunch-audit.md` into *Configure → Instructions*.
- **Project:** paste it into the Project's instructions.
- **API:** send the file contents as the `system` message, then send your repo or URL as the user message.

ChatGPT cannot edit your repo by itself; it will return the audit and the exact patches. Paste them back, or run the same skill in a coding tool.

### DeepSeek

```bash
./install.sh --tool deepseek
```

Paste `ai-skills-prompts/legal-trust-audit.md` into the system prompt (API) or the first message of a chat. DeepSeek has no skills directory, so the prompt *is* the install. Same approach works for Grok, Mistral, Llama, Qwen, and local models.

### OpenAI Codex CLI

```bash
./install.sh --tool codex
```

Restart Codex, then run `/prelaunch-audit` or `/legal-trust-audit` from a project. Codex reads `~/.codex/prompts/`.

### Gemini CLI

```bash
./install.sh --tool gemini
```

Restart Gemini CLI, then run `/prelaunch-audit`. Extra context after the command is passed to the skill as `{{args}}`.

### Cursor

```bash
cd ~/code/my-site
~/code/ai-skills/install.sh --tool cursor
```

Adds project rules under `.cursor/rules/`. Cursor picks them up automatically; ask *"run a prelaunch audit on this project"*. Commit the files if the whole team should have them.

### Windsurf

```bash
cd ~/code/my-site
~/code/ai-skills/install.sh --tool windsurf
```

Adds project workflows under `.windsurf/workflows/`, invoked as `/prelaunch-audit`.

### GitHub Copilot

```bash
cd ~/code/my-site
~/code/ai-skills/install.sh --tool copilot
```

Writes `.github/instructions/<skill>.instructions.md` with `applyTo: "**"`. Ask Copilot Chat to run the audit; commit the files to share with the repo.

### Any other model

```bash
./install.sh --tool generic
```

Writes plain paste-ready prompts. If your tool supports a rules or instructions file (`.cursorrules`, `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`), paste the skill body there.

## Options

```bash
./install.sh --tool all                         # Claude + Codex + Gemini + prompts
./install.sh --tool claude --skills prelaunch-audit
./install.sh --tool cursor --project ../my-site
./install.sh --tool codex --dir /tmp/skills     # custom destination
./install.sh --tool claude --dry-run
```

| Flag | Meaning |
|------|---------|
| `--tool`, `-t` | Target: `claude`, `codex`, `gemini`, `cursor`, `windsurf`, `copilot`, `chatgpt`, `deepseek`, `generic`, `orca`, `all`. |
| `--skills`, `-s` | Comma-separated subset of the bundled skills (see `--list`). |
| `--project`, `-p` | Project root for Cursor / Windsurf / Copilot / prompt output. Default: current directory. |
| `--dir`, `-d` | Destination directory override. |
| `--dry-run` | Print paths, write nothing. |
| `--list` | Show skills and tools. |

## Example: a prelaunch run

The `prelaunch-audit` skill starts by mapping the stack and the public routes, then checks every item and records evidence (`file:line` or URL + status). It fixes what is safe, asks before touching analytics IDs, prices, or legal wording, and ends with:

```markdown
## Prelaunch audit - example.com - 2025-12-07

| # | Check | Status | Evidence | Fix |
|---|-------|--------|----------|-----|
| 1 | Custom 404 | FAIL | host default page on /nope | add app/not-found.tsx |
| 3 | Title per page | PARTIAL | 8 routes share one title | generateMetadata per route |
| 5 | Open Graph | FAIL | og.png returns 404 | add public/og.png (1200x630) |
...

### Fixed in this pass
- app/not-found.tsx, app/sitemap.ts, footer privacy link

### Needs a human decision
- [ ] Analytics vendor and ID
- [ ] Legal review of the drafted privacy policy

### Remaining work, prioritized
1. ...
```

The output is deliberately short: a table, the fixes made, the decisions you owe, and what is left.

## How it works

- `skills/<category>/<name>/SKILL.md` is the single source of truth for a skill: YAML frontmatter (`name`, `description`) plus the instructions.
- `skills.manifest` is the single source of truth for the library: one `category/skill` line per entry, plus optional `requires=` and `status=draft`. Both installers read it — from the clone, or from the raw URL when you install with `curl | bash` — so a new skill is one file plus one line, never two script edits.
- `install.sh` and `install.ps1` copy or convert that file into each tool's native format — skill folder, Codex prompt, Gemini TOML command, Cursor rule, Windsurf workflow, Copilot instruction, or paste-ready system prompt.
- Frontmatter is stripped where the tool does not expect it, and descriptions are quoted correctly for each format.
- Skill bodies are plain English workflows, so a model does not need a specific vendor, SDK, or plugin runtime.

## Adding a skill

1. Pick a category (`launch`, `android`, `ui-ux`, `game-design`, `meta`, or a new one) and create `skills/<category>/<name>/SKILL.md` with `name` and `description` frontmatter and a self-contained workflow.
2. Add one line to `skills.manifest`: `<category>/<name>`. That is the only registration step — both installers read the manifest, locally and over `curl | bash`. Add `requires=yt-dlp,ffmpeg` if the skill shells out to something, or `status=draft` to keep it out of the default install until it is ready.
3. Run `./install.sh --tool all --dry-run` (or `.\install.ps1 -Tool all -DryRun`) to check the install paths. A manifest entry with no file behind it fails immediately, and `--list` shows the entry with its description.

Keep a skill focused on one job, tell the model what evidence to collect, and define what "done" means. See the existing skills for the pattern.

## Safety and scope

- **Not legal advice.** `legal-trust-audit` is an engineering and content checklist. Policies it drafts are marked `DRAFT` and must be reviewed by a qualified lawyer for your jurisdiction. It will never call your product "compliant" or "certified".
- The skills do not upload your code anywhere. They run inside the model or agent you already use.
- `ai-security-audit` vets every AI skill, plugin, or MCP server before use, and `security-audit` requires that for anything it suggests: its files are read, it is expected to run locally, and any outbound call or remote server must be disclosed and approved. `supply-chain-audit` audits the project's libraries and gems for known vulnerabilities.
- No secrets are stored. Placeholders (`[PLACEHOLDER: legal entity]`) are used instead of invented facts.
- Both installers only write the paths printed by `--dry-run` / `-DryRun`.

## License

MIT. See [LICENSE](LICENSE).
