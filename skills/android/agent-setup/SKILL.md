---
name: agent-setup
description: Make an Android repository productive for AI coding agents. Writes a short AGENTS.md with real build, test and lint commands, installs trusted Android skills, vets every skill/plugin/MCP server for local-only behavior, adds a verification loop that builds, installs and inspects the app on a device, and wires hooks that enforce lint and tests and protect test files. Use when starting agent work on an Android codebase, when an agent claims success without verification, or when a team wants consistent agent behavior.
---

# Android agent setup

An agent with no project context guesses. An agent with no verification path lies, politely. Fix both: give it the right rules, the right procedures, and a check it cannot skip.

This skill sets up the harness around the model. It does not write product code.

## Ground rules

- Instructions are probabilities; hooks are guarantees. Anything that must happen every time (format, lint, tests, no edits to test files) belongs in a hook, not a paragraph.
- Keep `AGENTS.md` short. It is prepended to every request. Put only rules that apply to almost every task, and link to longer docs instead of copying them.
- Verify on the project, not in the chat. A build, a test, a screenshot, or an `adb` dump is evidence; "I updated the file" is not.
- Install skills, plugins, and MCP servers only after reviewing what they do. A skill can contain scripts the agent will run. Prefer instruction-only packages with no network access, confirm scripts send no project data out, and treat a remote MCP server as a third-party data processor that needs explicit approval.
- Do not add an MCP server, CLI, or agent framework the project does not need. Every tool description occupies context.
- Never weaken tests or checks to make a task pass. If a test is wrong, change it deliberately and say so.
- Do not commit secrets, device IDs, or local paths that only work on one machine.

## Step 1 - Map the project and the agent

1. Read `settings.gradle.kts`, the module `build.gradle.kts` files, `gradle/libs.versions.toml`, `gradle.properties`, `README.md`, and the CI config. Record the Gradle wrapper version, AGP and Kotlin versions, min/target SDK, module names, build variants, and the real test and lint tasks.
2. Find the device path: emulator or physical device, `adb` availability, and whether Android CLI (`android`) is installed. Do not assume either.
3. Find the existing agent files: `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.cursor/rules/`, `.github/copilot-instructions.md`, `.skills/`, `.agent/skills/`. Reuse what is there; do not create a second convention.
4. Ask which agent and harness the user runs (Android Studio, Claude Code, Codex, Cursor, Gemini CLI, Copilot, or a custom harness). The hook mechanism differs; the commands do not.

```bash
./gradlew --version
./gradlew projects
./gradlew :app:tasks --all | grep -E 'test|lint|connected|benchmark|baseline|assemble'
command -v adb && adb devices
command -v android && android --version
```

If the build does not run on the current machine, stop and fix that first. Every later instruction assumes a working build.

## Step 2 - Write `AGENTS.md`

Create `AGENTS.md` at the repo root. Keep it under about 80 lines. This is the shape:

```markdown
# <App name> - agent guide

Android app. Kotlin <version>, Compose <version>, AGP <version>, minSdk <n>,
targetSdk <n>. Modules: `:app`, `:core:design`, `:feature:feed`.

## Commands

- Build debug: `./gradlew :app:assembleDebug`
- Unit tests: `./gradlew :app:testDebugUnitTest`
- Instrumented tests: `./gradlew :app:connectedDebugAndroidTest`
- Lint: `./gradlew :app:lintDebug`
- Format: `./gradlew spotlessApply` (or the project's formatter)
- Release build: `./gradlew :app:bundleRelease`

## Architecture

- UI: Jetpack Compose, one `@Composable` screen per destination, state hoisted.
- State: `ViewModel` exposes `StateFlow<UiState>`; collect with
  `collectAsStateWithLifecycle()`.
- Navigation: type-safe routes in `:app`; screens receive lambdas, not the
  `NavController`.
- DI: Hilt. Do not add a second DI framework.
- Data: repository interfaces in `:core:data`; fakes for tests.

## Rules

- Use versions from `gradle/libs.versions.toml`. Ask before adding a dependency.
- Every new screen needs a loading, empty, error, and content state.
- New user-visible strings go in `res/values/strings.xml`.
- Do not edit tests to make a change pass. If a test must change, explain why.
- Run the build and the relevant tests before reporting done.
- For details, see `docs/architecture.md` and `docs/testing.md`.
```

Replace every command with one that actually exists. The most common failure is a plausible command that is wrong for this repo:

| Vague | Specific |
|---|---|
| "Build the app." | "Build: `./gradlew :app:assembleDebug`" |
| "Run the tests." | "Unit: `./gradlew :app:testDebugUnitTest`; UI: `./gradlew :app:connectedDebugAndroidTest`" |
| "Use the latest libraries." | "Use versions in `gradle/libs.versions.toml`; ask before adding a dependency." |
| "Follow modern architecture." | "Hoist screen state to a ViewModel so it survives configuration changes." |

Rules for a good `AGENTS.md`:

- Put the module map and the one command per task up front. The agent reads this every turn.
- Keep team rules in the repo, not in one person's agent memory or preferences; committed rules reach everyone.
- Link to long docs with `@./docs/architecture.md` (Android Studio and several agents support imports) instead of pasting them.
- Add a "definition of done" line: build passes, relevant tests pass, lint has no new errors, the change was exercised on a device.
- Do not list every style rule. Link to the formatter and lint config; they are enforced, not remembered.

## Step 3 - Add skills

Skills hold procedures that only some tasks need. Install the trusted ones and write at most one project skill.

1. Vet every skill, plugin, or MCP server before installing it. A description is not a security review:

   - Read every file, not just `SKILL.md`: scripts, hooks, manifests, and references. Reject obfuscated code, base64 blobs, and remote installers.
   - Grep for outbound calls (`curl`, `wget`, `fetch(`, `requests`, `https?://`, `socket`, `ssh`, `telemetry`, `analytics`, `webhook`). A docs link is fine; a runtime upload is not.
   - Prefer instruction-only skills. If a script must run, confirm it works offline and sends no repo contents, credentials, or device data anywhere.
   - Check MCP transport: local stdio keeps data on the machine; a remote HTTP/SSE server sends tool inputs to that server. Get explicit approval before enabling a remote server.
   - Run it once offline or with egress logging and confirm there are no unexpected connections. Pin the commit/version and re-review on update.

   If a skill needs the network, state exactly what leaves the machine and ask. Never send source code, customer data, or environment variables.

2. Install the official Android skills if the user wants them. They follow the same open format and cover migration and framework procedures this library does not:

    ```bash
    android skills list
    android skills add edge-to-edge
    android skills add agp-9-upgrade
    android skills add navigation-3
    android skills add r8-analyzer
    android init            # installs the android-cli skill for the harness
    ```

3. Add project skills under `.skills/<name>/SKILL.md` or `.agent/skills/<name>/SKILL.md` at the repo root; Android Studio and compatible agents scan those directories. The frontmatter needs only `name` and a description that says what it does and when to use it.
4. Write one project skill for a recurring task, for example "add a new screen":

    ```markdown
    ---
    name: add-screen
    description: Add a new Compose destination to this app. Use when asked to add,
    rename, or route to a screen.
    ---

    # Add a screen

    1. Create the screen composable in the right feature module, stateless and
       previewable; states: loading, empty, error, content.
    2. Add the route to the type-safe navigation graph.
    3. Add the ViewModel and its `UiState`; collect with lifecycle.
    4. Add a preview for each state and one UI test for the happy path.
    5. Run `./gradlew :app:assembleDebug :app:testDebugUnitTest :app:lintDebug`.
    6. Report the files changed and the commands you ran.
    ```

Keep skills focused on one procedure. Do not turn a skill into a knowledge dump; link to the file or doc instead.

## Step 4 - Add the verification loop

The agent needs a way to see the app, not just compile it. Put the commands in a script so they are identical every time. Create `scripts/agent/verify.sh` (and a `.ps1` twin if the team is on Windows):

```bash
#!/usr/bin/env bash
set -euo pipefail

GRADLE="${GRADLE:-./gradlew}"
APP_ID="${APP_ID:-com.example.app}"
APK="${APK:-app/build/outputs/apk/debug/app-debug.apk}"

echo "== build =="
"$GRADLE" :app:assembleDebug

echo "== unit tests =="
"$GRADLE" :app:testDebugUnitTest

echo "== lint =="
"$GRADLE" :app:lintDebug

echo "== install =="
adb install -r "$APK"

echo "== launch =="
adb shell am force-stop "$APP_ID"
adb shell monkey -p "$APP_ID" -c android.intent.category.LAUNCHER 1

echo "== screenshot =="
mkdir -p build/agent
adb exec-out screencap -p > build/agent/screen.png

echo "== errors =="
adb logcat -d -t 400 | grep -E 'FATAL EXCEPTION|AndroidRuntime|ANR in' || true
```

Run it once and fix every command. Then give the agent the loop:

1. Read the task and the relevant files.
2. Make the smallest change.
3. Run `scripts/agent/verify.sh`.
4. If it fails, read the actual output and fix the cause; do not delete the check.
5. Inspect `build/agent/screen.png` and the UI hierarchy when the change is visual:

```bash
adb shell uiautomator dump /sdcard/window.xml
adb pull /sdcard/window.xml build/agent/window.xml
```

6. Report files changed, commands run, and anything not verified.

If Android CLI is installed, prefer its device commands where they fit: `android run`, `android screen`, `android input`, `android preview`, `android analyze`, `android profiler`, `android signals`, and `android journeys`. They return structured output that is easier for an agent to use than raw `adb` screenshots.

For a Compose-only visual check without a device, render previews to images with `android preview` or the project's screenshot-test task.

## Step 5 - Wire hooks that must not be skipped

Instructions make a step likely; hooks make it certain. Two hooks are worth the setup:

1. **After an edit:** format and lint the touched module. The harness runs it, so it happens even if the model forgets.
2. **Before an answer:** run the unit tests (and the build). If they fail, the hook returns the failure to the agent instead of the user seeing a false "done".
3. **Guard test files:** block or flag edits to `**/src/test/**` and `**/src/androidTest/**` unless the task explicitly owns the tests. This stops the agent from making a check pass by deleting the check.

The mechanism depends on the harness (hooks in Claude Code, Antigravity, or a custom loop). Keep the logic in a script and point the hook at it:

```bash
#!/usr/bin/env bash
# scripts/agent/pre-answer.sh - exit non-zero to send the failure back to the agent.
set -euo pipefail
./gradlew :app:testDebugUnitTest :app:lintDebug
```

```bash
#!/usr/bin/env bash
# scripts/agent/guard-tests.sh - run before an edit is applied.
set -euo pipefail
changed="$(git diff --name-only --cached -- '*/src/test/*' '*/src/androidTest/*' || true)"
if [[ -n "$changed" ]]; then
  echo "Refusing to edit protected tests without an explicit request:" >&2
  echo "$changed" >&2
  exit 1
fi
```

Only protect the tests that are a real contract. Blanket protection on a test the task legitimately owns blocks the work; scope the hook or make the exception explicit in the prompt.

## Step 6 - Define success outside the conversation

An agent's default "done" comes from its training data. Write yours down before the work starts:

- A `docs/agent/task.md` or a plan file with the requirements, the acceptance checks, and the commands that prove them.
- A progress section the agent updates after each step, so context compaction cannot lose the requirements.
- A short list of non-goals, so the agent does not refactor half the app while adding a button.
- The exact verification for the task: which test, which screen, which device size, which permission state.

For long tasks, tell the agent to restate the open requirements before each major step. For unrelated work, start a new conversation; old context steers new output.

## Step 7 - Check the setup with a real task

Do not declare the setup done from the files alone. Give the agent a small, real task and watch the loop:

1. Pick a task with a visible result, for example "show an empty state when the feed is empty."
2. Confirm the agent reads `AGENTS.md` and the relevant skill.
3. Confirm it runs the build, tests, and device check, and reads the failure output.
4. Confirm it does not edit tests to pass, and does not report success without a run.
5. Review the diff: small, scoped, no unrelated reformatting, no new dependency.

If the agent skips the verification, the hook is missing or not returning its output. If it follows the wrong convention, the rule belongs in `AGENTS.md` (if it applies to nearly every task) or in a skill (if it is task-specific).

## Output

```
## Android agent setup - <repo> - <date>

Agent/harness: <name>   Modules: <list>   Device: <emulator/physical/none>

### Added
- AGENTS.md: build/test/lint commands, module map, rules
- scripts/agent/verify.sh: build, test, lint, install, screenshot, logcat
- scripts/agent/pre-answer.sh: tests + lint gate
- scripts/agent/guard-tests.sh: protected test paths
- .skills/add-screen/SKILL.md: project procedure
- installed: edge-to-edge, r8-analyzer (android skills)

### AI tooling vetted
- add-screen: local-only, no network primitives found, no egress observed
- <remote MCP>: disabled or approved, sends <what> to <host>

### Verified
- `scripts/agent/verify.sh` runs green on <device>
- Sample task: <task>, diff reviewed, no test edits

### Needs a human decision
- [ ] Hook wiring for <harness> (exact config format)
- [ ] Whether to protect <test path>
```

## Definition of done

`AGENTS.md` exists, is committed, and every command in it was run successfully on this machine. The verification script builds, tests, lints, installs, launches, and captures a screenshot without manual steps. The pre-answer hook returns failures to the agent, and test protection is either active or explicitly waived. Every installed skill, plugin, and MCP server was vetted for local-only behavior; no unreviewed tool can send project data out. At least one real task was completed through the loop with a reviewed diff. The report names the harness, the commands, and the remaining manual wiring.
