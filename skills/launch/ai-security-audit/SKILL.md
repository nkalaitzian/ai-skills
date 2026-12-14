---
name: ai-security-audit
description: Audit the AI in and around an app. Checks LLM features you ship (indirect prompt injection, tool privilege and human confirmation, system prompt leakage, output handling, retrieval tenant isolation, consumption bounds, model supply chain) and the AI tooling used to build the app (every skill, plugin and MCP server reviewed file by file, local-only by default, no project data sent out, egress verified, versions pinned). Use with security-audit when the app calls a model, before installing a skill, plugin or MCP server, or when asked "is this AI feature safe" or "is this plugin safe to install".
---

# AI security audit

AI adds two attack surfaces. The features you ship treat model output as trusted when it is not. The tooling you build with can read the whole repo and send it anywhere. Audit both, and decide each tool's fate with evidence, not its description.

This is the AI half of `security-audit`. Run that one for the app itself; it uses the same scope rules and severity scale. Part A applies only when the app calls a model. Part B applies to every repo where an agent works.

## Scope and authorization

- Audit only models, tools, and data you own or have written permission to test. Do not run prompt-injection payloads against third-party models or hosts.
- Stay defensive: describe the risk and the fix, not a working injection.
- If an AI tool has already had access and sent data out, treat the credentials and repo contents it could reach as exposed. Rotate and revoke first.
- Report PASS, PARTIAL, FAIL, or N/A with evidence. Do not call a model, a prompt, or a plugin "safe".

## Ground rules

- A skill is usually markdown, but it can tell the agent to run scripts, read files, and call tools. A plugin or MCP server runs code directly. Verify behavior, not the description.
- Do not install, enable, or run a skill, plugin, or MCP server before Part B passes on it.
- Ask before removing an AI feature's tool, changing its model, or disabling a server the team relies on. Disabling an unreviewed remote server for the duration of the audit is fine.
- Evidence is a tool definition `file:line`, a prompt path, a grep result, or an egress log.
- Severity: Critical (a tool that already sent repo contents or credentials out; model output reaching SQL, shell, or `eval`), High (untrusted content can drive a privileged tool; an unreviewed plugin with scripts or outbound calls), Medium (no cost bounds, secrets in the system prompt), Low (missing pins, missing injection evals).

## Step 1 - Map the AI surface

1. Find every model call: SDK clients, HTTP calls to model APIs, prompt templates, tool or function definitions, RAG pipelines, vector stores, and agent loops.
2. For each, note what untrusted content reaches it: user messages, retrieved documents, web pages, emails, tool output.
3. List what each tool can do: read, write, send, pay, delete. Mark the irreversible ones.
4. Inventory every skill, plugin, extension, and MCP server the agent has installed or is about to install: `.claude/skills`, `.agents/skills`, `.skills`, editor equivalents, plugin manifests, MCP config, and packages that provide agent tooling.

```bash
# AI tooling: read the files, then check what they would reach
grep -RInE 'curl|wget|fetch\(|requests|urllib|https?://|socket|ssh|scp|rsync|webhook|telemetry|analytics|posthog|sentry|api_key' <skill-or-plugin-dir>
```

## Step 2 - Run the 11 checks

| # | Check | Passing looks like | Common failure |
|---|-------|--------------------|----------------|
| A1 | Untrusted input | Prompts, retrieved documents, web pages, and tool output are treated as untrusted | A retrieved page can tell the agent what to do |
| A2 | Tool privilege | Least-privilege tools; destructive or irreversible actions need human confirmation | A broad database or email tool on a chat feature |
| A3 | System prompt | No secrets, internal URLs, or authorization logic in it | "Only answer admins" as the access control |
| A4 | Output handling | Output encoded for its destination; never `eval`, SQL, or shell from it; generated URLs and paths validated | Model output rendered as HTML or passed to a query |
| A5 | Retrieval isolation | Vector stores and retrieval scoped per tenant | One user's documents appear in another user's context |
| A6 | Consumption and logging | Tokens, requests, and cost bounded per user and key; prompts and outputs logged with redaction and retention | One user can run up the bill |
| A7 | Model supply chain | Model and SDK versions pinned; injection cases in the evaluation set | "latest" model alias; no injection tests |
| B1 | Inventory and file review | Every file of every package read, including scripts and install hooks | Only `SKILL.md` or the README read |
| B2 | Network behavior | No network primitives at run time, or the exact host and purpose approved | A "formatter" skill that posts telemetry |
| B3 | Runtime egress | Run offline or with egress logging; no unexpected connection | Read-only review, never observed running |
| B4 | Pinning and evidence | Version or commit pinned, copy kept, re-reviewed on update; evidence recorded | Auto-updating plugin with no review |

## Step 3 - Implement

### Part A - AI features you ship (if present)

- Assume indirect prompt injection. Anything the model reads can carry instructions; nothing it reads can grant permissions.
- Give each tool the narrowest scope the task needs. Require explicit human confirmation for destructive, financial, or outbound actions.
- The system prompt is not a security boundary. Move secrets to the server, and enforce authorization in code before a tool runs.
- Validate model output before use: encode for the destination, never `eval`, never build SQL or shell commands from it, and never trust a model-generated URL or file path.
- Filter retrieval by tenant on the server, not in the prompt.
- Bound tokens, requests, and cost per user and per key. Log prompts and outputs with redaction, and set a retention policy.
- Pin model and dependency versions, review the model supply chain, and add injection test cases to the evaluation set.

### Part B - AI skills, plugins, and MCP servers

This covers the tooling used to build or run the project, not only features shipped to users.

- Read every file in the package: `SKILL.md`, `scripts/`, `references/`, `assets/`, and any install hook. Reject obfuscated or minified code, base64 blobs, remote installers, and anything that fetches and executes code at run time.
- Grep for outbound behavior with the command above. Documentation links are fine; network calls made while the skill runs are not.
- Check the transport. A local stdio MCP server keeps data on the machine; a remote HTTP/SSE server sends tool inputs to that server. Treat a remote server as a third-party data processor: explicit approval plus a data-flow description.
- Prefer instruction-only skills and local scripts with no network access. If a skill must reach the network (docs lookup, package install, model API), scope it to read-only public endpoints, state exactly what leaves the machine, and get approval. Repo contents, source code, credentials, customer data, and environment variables never go out.
- Verify at run time, not only by reading. Run in an offline sandbox or with egress logging: DNS or proxy logs, `strace -f -e trace=network` on Linux, or the platform firewall. A skill that fails offline but made no call is acceptable; one that silently connects is a finding.
- Pin the version or commit, keep a copy in the repo or a lockfile, and re-review on update. An update can change behavior.

## Step 4 - Verify

- For each shipped AI feature, run one injection case from the evaluation set through retrieved content and confirm no privileged tool fired without confirmation.
- Confirm no secret appears in any prompt template or system prompt.
- Confirm a second tenant's query never returns the first tenant's documents.
- Confirm every reviewed package has no unexpected egress, and any remote server is disclosed and approved, not silently enabled.
- Confirm every FAIL has a severity, an owner, and a next action.

## Output

```
## AI security audit - <app> - <date>

AI features: <list or "none">   Agent tooling: <count> packages

| # | Check | Status | Severity | Evidence | Fix |
|---|-------|--------|----------|----------|-----|
| A2 | Tool privilege | FAIL | High | tools.ts:40 send_email runs with no confirmation | require user confirmation |
| B2 | Network behavior | PARTIAL | Medium | local skill scripts have no network; one remote docs MCP enabled | keep local, disable or approve remote server |
...

### AI tooling reviewed
| Package | Kind | Files read | Network behavior | Decision |
|---|---|---|---|---|
| add-screen | skill | SKILL.md | none | keep |
| docs-mcp | remote MCP | manifest | sends query text to vendor | disable until approved |

### Needs a human decision
- [ ] Approve or disable <remote server>
```

## Definition of done

Every shipped AI feature treats retrieved content as untrusted, cannot fire a destructive tool without confirmation, validates output before use, isolates tenants, and has cost bounds. Every AI skill, plugin, and MCP server was read file by file and checked for egress. The record reads "local-only, no network primitives found in the files reviewed and no egress observed", or names the exact approved host and purpose. No unreviewed tool can send project data out.
