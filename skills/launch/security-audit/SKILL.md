---
name: security-audit
description: Audit an app or service you own for avoidable security exposure. Checks secrets, access control, authentication, sessions and tokens, injection and XSS, CSRF and CORS, security headers, TLS, data protection, security misconfiguration, libraries, gems and software supply chain, CI/CD and cloud credentials, API and webhook abuse, file uploads, error handling, logging and alerting, AI/LLM features, AI skills/plugins/MCP servers that must run locally, and mobile client hardening. Use before a launch or security review, after adding auth or payments, or when asked for a "security check-up", "security audit", or "is this secure".
---

# Security audit

Take an app from "it works" to "the obvious ways in are closed". Audit 19 areas, fix the mechanical ones, rotate what leaked, and hand back a risk-ranked report with evidence.

This is a defensive engineering check-up, not a penetration test, not a compliance certification, and not a guarantee. It reviews code, configuration, and deployed behavior you are authorized to inspect. It does not prove the absence of vulnerabilities.

For a code-level hunt for defects (attack paths through the source, independently re-checked, or a PR diff review against a baseline), use `cloudflare-security-audit` if it is installed (see `setup-companions`). Run this check-up first; that one goes deeper and costs far more. A long list of findings is not a list of ways in: to learn which ones an attacker can actually use, hand them to `raptor`, which tests exploitability in a sandbox and drafts a patch for review. For an attacker's methodology per surface (IDOR, JWT, OAuth, SSRF, uploads, business logic), load `claude-red`'s web, API and auth skills. Both are companions too, and both stay inside the scope rules below.

Reviewed against OWASP Top 10:2025, OWASP ASVS 5.0 (May 2025), and the OWASP Top 10 for LLM Applications 2025 in December 2026. Re-check the standards if this is read much later; the categories and the platform defaults move.

## Scope and authorization

- Audit only code, systems, and data you own or have written permission to test. Do not run intrusive scans, fuzzing, or exploit payloads against production or third-party hosts.
- Prefer reading the repo and deployed responses over attacking the live system. Header checks and authenticated manual flows are enough for most findings.
- Do not exfiltrate data, bypass access controls to prove a point, or run destructive tests. If a finding needs a live exploit to confirm, describe the risk and mark the confidence, not the exploit steps.
- If you find a live secret, do not paste it into the report or chat. Record the location, the tool, and a fingerprint, then rotate first. Assume it is compromised; deleting the line or rewriting history does not undo exposure.
- Stay defensive. Do not write payloads, bypass recipes, or attack tooling. Describe the fix, not the weapon.
- Do not call the app "secure", "compliant", "certified", or "hardened". Report PASS, PARTIAL, FAIL, or N/A with evidence and severity.

## Ground rules

- Fix what is mechanical and low-risk: headers, cookie flags, debug flags, unused endpoints, dependency pins, log redaction, CI permissions. Ask before changing the auth model, session format, database schema, key management, billing, WAF, or public API contracts.
- Any AI skill, plugin, or MCP server recommended during the audit must pass check 18 before use: files reviewed, local-only by default, no project data sent out. If it needs the network, state exactly what and get approval.
- Never add a dependency, WAF, or SaaS scanner the user did not ask for. Detect what exists and recommend; do not silently install.
- Do not weaken a control to make a test pass, and do not delete a failing test. A security test that is wrong is still a signal.
- Work in small, reviewable changes. Do not reformat unrelated files.
- Evidence is `file:line`, a command output, a response header, or a config path. "Looks fine" is not evidence.
- Use severity: Critical (no-auth exploit or live secret), High (cross-tenant or admin access, injection with impact), Medium (needs chaining or user interaction), Low (defense in depth).

## Step 1 - Map the attack surface

1. Read `package.json` / `pyproject.toml` / `Gemfile` / `go.mod` / `pom.xml`, the lockfiles, the framework config, the route table, the auth middleware, the database schema, the deployment config, and the CI workflows. Identify the stack, runtime, database, auth provider, hosting, CDN, and secret store.
2. List entry points: public routes, authenticated routes, admin routes, APIs, GraphQL, webhooks, WebSockets, uploads, auth callbacks, password reset, invite links, mobile deep links, and any LLM or tool-calling endpoint.
3. Draw the trust boundaries: browser to server, mobile to server, service to service, server to third party, and model to tools/data. Every boundary needs authentication, authorization, validation, and output encoding.
4. Classify the data: PII, credentials, payment, health, tokens, and internal documents. Note where each is stored, logged, backed up, sent to analytics, or sent to a model.
5. Inventory existing controls: WAF, SAST/DAST, dependency updates, secret scanning, logging, alerts, backups, incident contact. Do not duplicate what already works.
6. Find the written security documents. An app built fast, or by AI, can look finished with none of these decided. Each must exist before real users arrive; if one is missing, record it as a finding and draft it from what the code actually does:
   - **Security rules** - how user input is handled and where secrets live (never in code).
   - **Login rules** - who can sign in, how long a session lasts, and what each role can see.
   - **Data rules** - which client data is kept, how it is processed, and when it is deleted; the answer differs by country, so name the jurisdictions.
   - **Threat map** - where someone could break in, written before real users and followed by an authorized penetration test.
   - **Launch checklist** - evidence that each rule above was built, not just written.
7. Collect the facts the checks need:

```bash
# Secrets (run on your own repo; --redact hides values)
gitleaks git --redact
# or: gitleaks detect --source . --redact
trufflehog filesystem . --only-verified

# Libraries and gems (use the ones for this project)
npm audit --omit=dev              # or: pnpm audit --prod / yarn npm audit
pip-audit -r requirements.txt     # or: pip-audit
bundle audit check --update       # Ruby gems (bundler-audit)
composer audit                    # PHP
cargo audit                       # Rust
govulncheck ./...                 # Go
dotnet list package --vulnerable --include-transitive
./gradlew dependencyCheckAnalyze  # Java/Kotlin, OWASP Dependency-Check plugin
osv-scanner scan source -r .      # multi-ecosystem, reads lockfiles

# Deployed headers and TLS
curl -sI https://app.example.com
curl -sI https://app.example.com | grep -iE 'strict-transport|content-security|x-frame|x-content-type|referrer|permissions|cross-origin'
```

7. Read the framework's security defaults. Many findings are a default that was never enabled or a middleware registered after the route.

## Step 2 - Run the 19 checks

| # | Check | Passing looks like | Where it usually lives |
|---|-------|--------------------|------------------------|
| 1 | Secrets and credentials | No secret in code, history, build output, client bundle, or CI logs; secrets come from a manager; keys are scoped and rotatable | `.env*`, config, `git log`, CI, mobile assets |
| 2 | Access control | Every object read or write checks the caller's ownership or role server-side; admin routes are gated; SSRF egress is restricted | route handlers, services, policies, middleware |
| 3 | Authentication | Passwords use Argon2id, bcrypt, or scrypt; length rules and a breached-password check on signup, change, and reset; MFA or passkeys available; no user enumeration; reset and invite tokens are single-use | auth handlers, user model, email flows |
| 4 | Sessions and tokens | Web session tokens live in `HttpOnly` cookies, not `localStorage`; cookies are `Secure`, `SameSite`, ideally `__Host-`; JWTs validate algorithm, signature, expiry, audience, and issuer; logout invalidates | session middleware, JWT verify, refresh flow |
| 5 | Input and injection | Queries are parameterized; output is encoded by context; HTML is sanitized; deserialization and file paths are allowlisted | ORM and raw SQL, templates, DOM sinks, parsers |
| 6 | CSRF, CORS, cross-origin | State-changing cookie requests are CSRF-protected; CORS allows exact origins; WebSocket and `postMessage` validate origin | middleware, server config, socket handlers |
| 7 | Security headers | CSP with nonces and Trusted Types, HSTS, `nosniff`, `frame-ancestors`, Referrer-Policy, Permissions-Policy, COOP/CORP, SRI | server, CDN, edge config, meta tags |
| 8 | TLS and transport | TLS 1.2+ (prefer 1.3), valid certificates, HTTPS everywhere, no mixed content, no certificate validation disabled | load balancer, ingress, mobile network config |
| 9 | Data protection and PII | Sensitive data encrypted at rest, minimized, not in logs or URLs, backups encrypted, retention and deletion defined | storage, KMS, logging, analytics, backups |
| 10 | Misconfiguration and exposed surface | Debug off, no default credentials, no stack traces, admin and storage not public, DB not internet-facing, least-privilege IAM | env config, cloud console, containers, manifests |
| 11 | Libraries, gems, and supply chain | No known vulnerable direct or transitive dependency in the shipping lockfile; install scripts controlled; provenance and SBOM | lockfiles, `Gemfile.lock`, `package-lock.json`, CI |
| 12 | CI/CD and cloud credentials | Short-lived OIDC, least-privilege tokens, protected environments, no secrets to fork PRs, signed artifacts | workflows, IAM roles, deploy keys |
| 13 | API authorization and abuse | Object-level authorization, mass-assignment allowlist, rate limits, scoped API keys, signed webhooks with replay protection | API handlers, gateway, webhook receiver |
| 14 | Uploads and object storage | Type and size validated, random names, private buckets, short-lived signed URLs, no execution, malware scan | upload handlers, storage policy, CDN |
| 15 | Error handling and fail-closed | Generic errors, no stack traces, timeouts, deny by default, safe redirects, no secrets in errors | global handlers, middleware, redirects |
| 16 | Logging, alerting, and incident readiness | Auth and admin events logged without secrets or PII; alerts on spikes; runbook and contact exist | logging pipeline, SIEM, alert rules |
| 17 | AI and LLM features (if present) | Untrusted input and retrieved content cannot drive privileged tools; outputs are validated; prompts hold no secrets; usage is bounded | model calls, tool definitions, RAG, prompts |
| 18 | AI skills, plugins, and MCP servers | Every suggested skill, plugin, or server is reviewed, runs locally, and sends no project data out; network needs are explicit and approved | skill dirs, plugin manifests, MCP config, agent settings |
| 19 | Client-side and mobile (if present) | Tokens in Keystore or Keychain, no secrets in the bundle, exported components closed, WebView locked down, cleartext disabled, backups exclude sensitive data | mobile manifest, storage, WebView, deep links |

For each item, record evidence and confidence. If the app is a static site with no auth, mark the auth checks N/A with a reason rather than inventing findings.

### 1. Secrets and credentials

- Scan the working tree and full history. A secret in an old commit is still live if it was never rotated.
- Check client bundles and mobile assets for embedded keys. A key shipped in an app is public; treat it as a hint, not a secret.
- Check CI logs, build artifacts, Docker layers, and error trackers for tokens.
- Prefer a secret manager and short-lived credentials. For local development, `.env` stays out of git and is documented in `.env.example` with placeholders.
- If a secret leaked: rotate or revoke it first, then remove it from history with the team's agreed process, then add scanning and push protection so it cannot recur.

### 2. Access control

- Authorization belongs on the server, per object, on every request. Do not trust a hidden field, a client-side role, or an ID from the request body.
- Derive tenant and user identity from the authenticated session, not from `userId` in the payload. A user must not be able to read another tenant's record by changing an ID.
- Deny by default. Add explicit policies for admin, staff, support, and machine accounts; do not let a missing role fall through to allow.
- Gate admin surfaces twice: authenticate, then authorize, then log the action. Hiding the route is not a control.
- Server-side request forgery is an access-control problem: allowlist outbound destinations, block link-local and metadata addresses, and do not fetch arbitrary user-supplied URLs from the server.
- Add negative tests: user A cannot read user B's object, a non-admin cannot call admin endpoints, and a deleted user cannot act.

### 3. Authentication

- Password storage: Argon2id with sensible memory and time cost, or bcrypt/scrypt with a current work factor. Never SHA-256 or MD5 alone, never a custom scheme.
- Password rules: enforce them on the server, not only in the form. Require at least 8 characters (15 when the password is the only factor), allow at least 64, and reject passwords found in breach corpora (for example the k-anonymity Pwned Passwords range API) on signup, change, and reset. Skip composition rules and forced periodic rotation.
- Offer passkeys or MFA, especially for admin and high-value accounts. Do not make SMS the only second factor.
- Return the same response and timing for unknown accounts and wrong passwords. Do not reveal whether an email exists.
- Rate-limit login, registration, password reset, and OTP verification by account and by IP. Use exponential backoff, not a permanent lockout that enables denial of service.
- Reset and invite tokens: high entropy, single use, short expiry, invalidated on password change or logout everywhere.
- Verify email before granting sensitive capabilities, and re-authenticate before changing email, password, MFA, or payout details.
- Do not use security questions, and do not log credentials or OTPs.

### 4. Sessions and tokens

- Keep web session and refresh tokens out of `localStorage` and `sessionStorage`: any XSS can read them. Hold them in an `HttpOnly` cookie, or keep the access token in memory and the refresh token in an `HttpOnly` cookie.
- Cookies: `HttpOnly`, `Secure`, `SameSite=Lax` or `Strict`; use the `__Host-` prefix for first-party session cookies. Use `SameSite=None; Secure; Partitioned` only when a third-party embed genuinely requires it.
- Rotate the session ID on login and privilege change. Invalidate server-side on logout, password change, and account disable.
- JWT: allowlist the algorithm, verify the signature with the right key, validate `exp`, `nbf`, `aud`, `iss`, and `sub`, and reject `alg: none`. Keep access tokens short-lived; rotate refresh tokens and detect reuse.
- Do not put secrets or PII in the token payload; it is signed, not encrypted. Do not accept tokens from query strings; they leak into logs and referrers.
- For mobile, store tokens in Keystore or Keychain, not SharedPreferences or UserDefaults. Do not cache them in WebView storage.
- On logout, send `Clear-Site-Data: "cookies", "storage", "cache"` where supported.

### 5. Input and injection

- Parameterize every query. String concatenation into SQL, NoSQL filters, LDAP, or shell commands is the finding, even if the input looks safe.
- Validate on the server with an allowlist: type, length, range, format, and allowed values. Client validation is UX, not security.
- Encode output by context: HTML, attribute, URL, JavaScript, CSS, and SQL each need the right encoder. Use the framework's auto-escaping; do not concatenate HTML.
- Sanitize user HTML with a maintained sanitizer (DOMPurify, the Sanitizer API). Avoid `innerHTML`, `outerHTML`, `document.write`, `eval`, string `setTimeout`, and `script.src` with untrusted input.
- Deserialization: avoid native object deserialization of untrusted data; use allowlisted schemas and reject unknown fields.
- File paths: canonicalize and confirm the result stays under the intended root. Do not pass user input to `open`, `readFile`, or archive extraction without bounds.
- Commands: avoid the shell; if unavoidable, pass an argument array and allowlist the executable and arguments.
- Reject unexpected content types and oversized bodies; set request body limits at the edge.

### 6. CSRF, CORS, and cross-origin transports

- Cookie-authenticated state changes need CSRF protection: `SameSite` plus a synchronizer token or double-submit token, and an `Origin` check on sensitive endpoints.
- CORS is a browser permission, not server authorization. Allow exact origins, not `*` with credentials. Do not reflect any origin. Reject unknown origins before auth.
- WebSockets do not use CORS. Validate the `Origin` header during the handshake and authenticate the session before accepting messages.
- `postMessage`: verify `event.origin` against an allowlist and specify an explicit target origin when sending secrets.
- Fetch Metadata (`Sec-Fetch-Site`, `Sec-Fetch-Mode`, `Sec-Fetch-Dest`) is useful defense in depth, but validate it in addition to authorization, not instead of it.

### 7. Security headers

Start in report-only mode on a live site, then enforce. The baseline:

```text
Content-Security-Policy: script-src 'nonce-{RANDOM}' 'strict-dynamic' 'report-sample'; object-src 'none'; base-uri 'none'; frame-ancestors 'none'; require-trusted-types-for 'script'
Strict-Transport-Security: max-age=31536000; includeSubDomains; preload
X-Content-Type-Options: nosniff
Referrer-Policy: strict-origin-when-cross-origin
Permissions-Policy: camera=(), geolocation=(), microphone=()
Cross-Origin-Opener-Policy: same-origin-allow-popups
Cross-Origin-Resource-Policy: same-origin
```

- Use a per-request nonce for server-rendered pages; use hashes for static HTML. Avoid `'unsafe-inline'` and domain allowlists as the primary script control.
- `frame-ancestors 'none'` plus `X-Frame-Options: DENY` when the app is never framed. Omit `X-Frame-Options` if you need a cross-origin allowlist.
- Add `Subresource Integrity` for versioned third-party scripts and styles.
- HSTS `preload` is hard to undo; roll out with a short `max-age` first if the domain is not ready.
- Check headers on the actual deployed host, including CDN and error pages. A header in the repo that the edge strips is not present.

### 8. TLS and transport

- Require TLS 1.2 or higher; prefer 1.3. Disable weak ciphers and obsolete protocols.
- Certificates must be valid, current, and match the host. Renewal must be automated.
- Redirect HTTP to HTTPS at the edge and send HSTS. No mixed content on any page.
- Encrypt service-to-service and database traffic too; "internal" is not a trust boundary.
- Never disable certificate validation in production code (`trustAllCerts`, `InsecureSkipVerify`, `setHostnameVerifier` returning true). If pinning is used, ship a backup pin and a rotation plan.
- Mobile: use a network security config that blocks cleartext, and scope any exceptions to debug builds.

### 9. Data protection and PII

- Classify data and store only what the product needs. Delete or aggregate the rest.
- Encrypt sensitive fields and backups at rest with a managed key service; rotate keys and restrict who can use them.
- Do not put tokens, passwords, PII, or full request bodies in logs, traces, analytics, crash reports, URLs, or error messages. Redact at the logger, not only at the dashboard.
- Set retention and deletion for logs, backups, analytics, and model inputs. Test that deletion actually removes the data and its backups.
- Be careful with third parties: every analytics, crash, support, and AI SDK is a data flow. Check what it collects and whether it is disclosed.
- For accounts, provide an in-app and a web path to delete the account and its data.

### 10. Misconfiguration and exposed surface

- Debug mode and verbose errors off in production. No stack traces, SQL errors, or framework banners to users.
- No default or shared credentials. Rotate bootstrap admin passwords and require MFA for admin.
- Storage: buckets private by default, no public ACLs, no directory listing. Database and cache not reachable from the internet; security groups scoped.
- IAM: no wildcard actions or resources; separate roles per service; no long-lived root keys.
- Containers: non-root user, read-only filesystem where possible, no privileged mode, minimal base image, no secrets in image layers.
- Disable unused routes, feature flags, sample apps, and admin consoles. Every exposed port is an entry point.
- Check the metadata service path from server-side fetches (SSRF) and block it.

### 11. Libraries, gems, and supply chain

Audit the dependency graph that actually ships, not just the manifest.

- Read the manifest and lockfile for every ecosystem in the repo: `Gemfile`/`Gemfile.lock`, `package.json` and its lockfile, `requirements.txt`/`poetry.lock`, `go.mod`/`go.sum`, `pom.xml`/`gradle.lockfile`, `Cargo.lock`, `composer.lock`.
- Run the ecosystem's vulnerability audit and an OSV/SCA scan (commands below). Include direct and transitive dependencies, dev dependencies that run in CI or ship in build artifacts, container base images, and OS packages.
- Advisory scanners may contact a registry or advisory API with package names and versions, and some download an advisory database. Prefer an offline or local database where available, and disclose the outbound query. They do not need source code; never send private package contents.
- Triage each advisory instead of dumping the scanner output: is the vulnerable function reachable, is the package runtime or build-only, is there a fixed version, is it exploited in the wild (EPSS/KEV)? Do not suppress a reachable runtime finding because it is transitive.
- Remediate by upgrading, overriding the transitive version, replacing the library, or patching. Update the lockfile, run the tests, and commit the lockfile change.
- If no fix exists, record the accepted risk with an owner, a date, and a compensating control. Do not leave it as an unowned scanner warning.
- Add the scan to CI and fail on new high/critical findings, with a documented exception path. Set a patch SLA and remove end-of-life runtimes and base images.
- Keep the supply-chain basics: committed lockfile, controlled install scripts, delayed brand-new versions, 2FA or trusted publishing, provenance/attestations, SBOM, CI actions pinned to a full SHA, and scoped internal package names.
- Do not run `npm audit fix --force` or an unbounded `bundle update` during a security pass; it can jump major versions and break the build. Prefer targeted upgrades reviewed by the team.

### 12. CI/CD and cloud credentials

- Use short-lived OIDC federation from CI to the cloud, not long-lived access keys.
- Give each workflow the minimum permissions (`contents: read`, explicit `id-token: write` only where needed).
- Protect production environments with required reviewers and branch restrictions.
- Do not expose secrets to pull requests from forks. Do not print secrets; mask them and avoid `set -x` around credential handling.
- Sign release artifacts and verify signatures before deploy. Record what was deployed and by whom.
- Scan infrastructure as code for public buckets, open security groups, and wildcard IAM.
- Separate production and non-production accounts/projects, and keep audit logs enabled.

### 13. API authorization and abuse resistance

- Enforce object-level authorization on every read and write, not just at the route level. Test with two accounts and two tenants.
- Mass assignment: allowlist writable fields. Do not spread the request body into the model.
- Rate-limit by user, IP, and API key, with stricter limits on auth, search, export, and expensive AI endpoints. Return `429` with `Retry-After`.
- API keys: scope to the minimum, hash at rest, show once, support rotation and revocation, and never put them in URLs.
- Webhooks: verify an HMAC signature over the raw body, check a timestamp, reject old timestamps, and keep a replay cache. Do not trust the payload before verification.
- GraphQL: limit query depth and complexity, disable introspection in production, and authorize each field or resolver.
- Return consistent errors and do not leak whether a resource exists to an unauthorized caller.

### 14. Uploads and object storage

- Validate type by magic bytes, not just the extension or `Content-Type`; enforce a size limit; allowlist formats.
- Store with a random name outside the web root or in a private bucket. Do not let the client choose the path.
- Serve user content with `Content-Disposition: attachment` and `X-Content-Type-Options: nosniff`, or from a separate domain with a restrictive CSP. Never execute uploaded files.
- Use short-lived signed URLs for private objects; do not make buckets public to "fix" broken images.
- Re-encode images, scan for malware, and reject SVG or sanitize it strictly.
- Canonicalize paths and reject traversal after URL decoding.

### 15. Error handling and fail-closed behavior

- Return generic errors to clients: no stack traces, SQL, file paths, or internal IDs. Log the detail server-side with a correlation ID.
- Authentication and authorization failures must fail closed. A timeout or an exception must not default to allow.
- Set timeouts on outbound calls, use circuit breakers, and bound retries. A hung dependency is an availability and security issue.
- Redirects: allowlist destinations or use relative paths. Do not redirect to a user-supplied absolute URL after login.
- Do not swallow exceptions in a global handler in a way that hides a denied check. Test the failure path, not only the happy path.
- Distinguish 401 from 403 consistently, and avoid revealing object existence to unauthorized users.

### 16. Logging, monitoring, and incident readiness

- Log authentication successes and failures, authorization denials, admin actions, key and permission changes, exports, and deletions.
- Never log passwords, tokens, session IDs, full card numbers, or unnecessary PII. Redact at the source.
- Centralize logs, make them tamper-resistant, and set retention. Alert on spikes in auth failures, 403s, error rates, and unusual exports.
- Have a runbook: who is called, how to revoke keys, how to disable a user, how to roll back a deploy, and how to notify affected users if required.
- Test the alert path once. An alert nobody receives is not a control.

### 17. AI and LLM features (if present)

- Treat prompts, retrieved documents, web pages, and tool output as untrusted input. Indirect prompt injection is the default assumption.
- Tools run with least privilege. No broad database, filesystem, email, or payment tool unless the task needs it. Destructive or irreversible actions require explicit human confirmation.
- The system prompt is not a security boundary. Do not put secrets, internal URLs, or authorization logic in it.
- Validate model output before using it: encode for the destination, never `eval`, never build SQL or shell commands from it, and never trust a model-generated URL or file path.
- Isolate tenants in vector stores and retrieval; do not let one user's documents enter another user's context.
- Bound tokens, requests, and cost per user and per key. Log prompts and outputs with redaction, and keep a retention policy.
- Pin model and dependency versions, review model supply chain, and add injection test cases to the evaluation set.

### 18. AI skills, plugins, and MCP servers

This covers the AI tooling used to build or run the project, not only the AI features shipped to users. A skill is usually markdown, but it can instruct the agent to execute scripts, read files, and call tools. A plugin or MCP server can run code directly. Verify behavior, not the description.

- Inventory every skill, plugin, extension, and MCP server the agent has installed or is about to install: skill directories (`.claude/skills`, `.agents/skills`, `.skills`, editor equivalents), plugin manifests, MCP config, and package dependencies that provide agent tooling.
- Read every file in the package, including `SKILL.md`, `scripts/`, `references/`, `assets/`, and any install hook. Reject obfuscated or minified code, base64 blobs, remote installers, and anything that fetches and executes code at run time.
- Grep for outbound behavior: `curl`, `wget`, `fetch(`, `requests`, `urllib`, `http://`, `https://`, `socket`, `ssh`, `scp`, `rsync`, `webhook`, `telemetry`, `analytics`, `posthog`, `sentry`, `token`, `api_key`. Documentation links are fine; network calls made while the skill runs are not.
- Check the transport. A local stdio MCP server keeps data on the machine; a remote HTTP/SSE MCP server sends tool inputs to that server. Treat a remote server as a third-party data processor and require explicit approval plus a data-flow description.
- Prefer instruction-only skills and local scripts with no network access. If a skill must reach the network (docs lookup, package install, model API), scope it to read-only public endpoints, state exactly what leaves the machine, and get approval. Repo contents, source code, credentials, customer data, and environment variables never go out.
- Verify at run time, not only by reading. Run in an offline sandbox or with egress logging and confirm there are no unexpected connections. Use DNS/proxy logs, `strace -f -e trace=network` on Linux, or the platform firewall. A skill that fails offline but made no call is acceptable; one that silently connects is a finding.
- Pin the version or commit, keep a copy in the repo or a lockfile, and re-review on update. Skills are static and an update can change behavior.
- Record the evidence: "local-only, no network primitives found in the files reviewed and no egress observed", with the files and method, or the exact host and purpose that was approved.

### 19. Client-side and mobile (if present)

- No secrets in the app bundle. An API key in a mobile app or frontend bundle is public; restrict it by package, origin, or platform, or move the call server-side.
- Tokens in Keystore (Android) or Keychain (iOS), not plain preferences. Do not log them; exclude sensitive screens from screenshots where appropriate.
- Android: `android:exported="false"` unless a component is intentionally public; validate deep link and intent data; disable JavaScript in `WebView` unless required; do not expose `addJavascriptInterface` to untrusted content; block cleartext in the network security config; exclude sensitive data from backups; consider `filterTouchesWhenObscured` for tapjacking.
- iOS: enable App Transport Security, keep Keychain items accessible only when unlocked, and validate URL schemes and universal links.
- Treat Play Integrity or App Attest as a risk signal, not the only authentication factor.
- Certificate pinning needs a backup pin and a rotation plan; a pin without one becomes an outage.

## How this maps to standards

Use the checks as a practical surface, and the standards for depth:

- OWASP Top 10:2025: A01 Broken Access Control (2, 13), A02 Security Misconfiguration (10, 12), A03 Software Supply Chain Failures (11, 12, 18), A04 Cryptographic Failures (8, 9), A05 Injection (5), A06 Insecure Design (2, 3, 13), A07 Authentication Failures (3, 4), A08 Software or Data Integrity Failures (11, 12, 14, 18), A09 Security Logging and Alerting Failures (16), A10 Mishandling of Exceptional Conditions (15).
- OWASP ASVS 5.0 (May 2025) when the user needs a verifiable requirement level (L1/L2/L3) rather than a checklist.
- OWASP Top 10 for LLM Applications 2025 for AI features: prompt injection, sensitive information disclosure, supply chain, data and model poisoning, improper output handling, excessive agency, system prompt leakage, vector and embedding weaknesses, misinformation, unbounded consumption.

## Step 3 - Fix in this order

1. **Critical:** a live secret (rotate first), missing object-level authorization, auth bypass, injection with data impact, public sensitive bucket, admin exposed without auth.
2. **High:** cross-tenant access, weak password storage, session fixation, disabled certificate validation, webhook without signature, RCE-adjacent deserialization, debug mode in production, an AI skill/plugin/MCP server with unreviewed scripts or outbound calls.
3. **Medium:** missing CSRF on state changes, permissive CORS with credentials, headers missing while XSS is possible, no rate limits, verbose errors, upload validation gaps, vulnerable libraries and gems without a reachable exploit path.
4. **Low and defense in depth:** HSTS without preload, Referrer-Policy, COOP, log retention, SBOM, alert tuning.

Make one commit per group where practical, with a message naming the check. Rotate secrets before touching code. If an AI tool has already had access and sent data out, treat credentials and repo contents as exposed and rotate/revoke first. When a fix needs a decision (session format, key management, WAF vendor, API contract, remote MCP use), write it as an open question.

### Quick commands

```bash
# Secret scan (your repo only)
gitleaks git --redact
trufflehog filesystem . --only-verified

# Libraries and gems (use the ones for this project)
npm audit --omit=dev
pip-audit -r requirements.txt
bundle audit check --update
osv-scanner scan source -r .

# AI tooling: read the files, then check what they would reach
grep -RInE 'curl|wget|fetch\(|requests|https?://|socket|telemetry|posthog|sentry' <skill-or-plugin-dir>

# Deployed headers and TLS
curl -sI https://app.example.com
curl -sI https://app.example.com | grep -iE 'content-security|strict-transport|x-frame|x-content-type|referrer|permissions|cross-origin'
openssl s_client -connect app.example.com:443 -servername app.example.com < /dev/null 2>/dev/null | openssl x509 -noout -dates

# Authorization spot check (two accounts, one object)
# Log in as user A, request user B's object, expect 403/404, not 200.
```

## Step 4 - Verify before reporting

- Re-run the secret scan on the working tree and history after any removal; confirm the credential was rotated, not just deleted.
- Re-check deployed headers on the real host and on an error page.
- Test the negative authorization cases with two accounts and two tenants.
- Confirm no new secret, debug flag, or permissive CORS rule appeared in the diff.
- Re-run the library/gem audit after upgrades; confirm the shipping lockfile contains the fixed versions and the tests still pass. Confirm every remaining finding (including transitive ones) is fixed, mitigated, or accepted with an owner and a date.
- Confirm every AI skill, plugin, and MCP server reviewed has no unexpected egress; any remote server is disclosed and approved, not silently enabled.
- Confirm every FAIL has a severity, an owner, and a next action.

## Output

Return a compact report in this shape:

```
## Security audit - <app> - <date>

Scope: <repo + deployed URL or "repo only">   Standards: OWASP Top 10:2025, ASVS 5.0
Authorization: <owner request or written permission>

| # | Check | Status | Severity | Evidence | Fix |
|---|-------|--------|----------|----------|-----|
| 1 | Secrets | FAIL | Critical | .env:12 contains a live Stripe key (redacted) | rotate, remove, add push protection |
| 2 | Access control | FAIL | High | orders.ts:88 loads by id without owner check | scope by session tenant |
| 11 | Libraries/gems | FAIL | High | Gemfile.lock: rack 2.x, advisory GHSA-... | upgrade to 3.x, run tests |
| 18 | AI skills/plugins | PARTIAL | Medium | local skill scripts have no network; one remote docs MCP enabled | keep local, disable or approve remote server |
...

### Security documents
Security rules <present|missing>  Login rules <..>  Data rules <..>  Threat map <.., pentest date>  Launch checklist <..>

### AI tooling reviewed
| Package | Kind | Files read | Network behavior | Decision |
|---|---|---|---|---|
| add-screen | skill | SKILL.md | none | keep |
| docs-mcp | remote MCP | manifest | sends query text to vendor | disable until approved |

### Secrets found (redacted)
- <type> at <file:line or CI job>, fingerprint <last 4 or hash>. Rotate first; history cleanup second.

### Fixed in this pass
- Added CSP report-only, HSTS, nosniff, Referrer-Policy
- Set session cookie to __Host- with HttpOnly, Secure, SameSite=Lax
- Removed debug stack traces from the production error handler

### Needs a human decision
- [ ] Rotate the leaked key and confirm the old one is revoked
- [ ] Choose a secret manager for production
- [ ] Accept or fix the medium CORS finding on the public API

### Remaining work, prioritized
1. ...
```

## References

- OWASP Top 10:2025 - https://owasp.org/Top10/2025/
- OWASP ASVS 5.0 - https://asvs.dev/
- OWASP Top 10 for LLM Applications - https://genai.owasp.org/llm-top-10/
- Chrome modern web security guidance (headers, CSP, cookies, CORS) - https://developer.chrome.com/docs/modern-web-guidance/guides/security/
- Android security best practices - https://developer.android.com/privacy-and-security/security-tips

## Definition of done

All 19 checks are PASS, N/A with a reason, or an accepted risk with an owner and a date. No live secret remains unrotated. Object-level authorization has a negative test. Deployed headers and TLS are verified on the real host. The five security documents exist, and the launch checklist points to evidence for each rule. The library and gem audit ran against the shipping lockfile, and every reachable high or critical finding is fixed or accepted. Every AI skill, plugin, and MCP server was reviewed for local-only behavior, and no unreviewed tool can send project data out. Authentication, session, upload, and webhook paths use the controls above or document why not. The report lists every change, every rotation, every decision the user still owes, and every finding left open with its severity.
