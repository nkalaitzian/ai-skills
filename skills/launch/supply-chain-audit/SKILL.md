---
name: supply-chain-audit
description: Audit the code you ship but did not write, and the pipeline that ships it. Checks the dependency inventory, vulnerability scans across every ecosystem, advisory triage, remediation and accepted risk, install and publish hygiene, provenance, SBOM and signed artifacts, CI workflow permissions and secrets, the CI gate and patch SLA, and deploy environments and cloud credentials. Use with security-audit before a launch, after adding or upgrading dependencies, when a scanner floods you with advisories, or when asked "are our dependencies safe" or "is our CI secure".
---

# Supply-chain audit

Most of the code in an app came from someone else, and the pipeline that builds it holds the keys to production. Audit both: what actually ships, which advisories are reachable, and whether CI could be turned against you. Hand back a triaged list, not a scanner dump.

This is the dependency and pipeline half of `security-audit`. Run that one for the app itself; it uses the same scope rules and severity scale.

## Scope and authorization

- Audit only repositories, pipelines, and cloud accounts you own or have written permission to inspect.
- Scanners may send package names and versions to a registry or advisory API, and some download an advisory database. Prefer an offline or local database, and disclose the outbound query. Never send source code or private package contents.
- If you find a live credential in CI logs, variables, or artifacts, do not paste it. Record the location and a fingerprint, and rotate first.
- Report PASS, PARTIAL, FAIL, or N/A with evidence. Do not call the supply chain "secure".

## Ground rules

- Fix what is mechanical: lockfile pins, targeted upgrades with passing tests, CI `permissions:` blocks, action SHA pins, masked variables. Ask before changing the release process, signing keys, cloud IAM, or a major version.
- Never run `npm audit fix --force` or an unbounded `bundle update` during a security pass; they jump major versions and break the build. Prefer targeted upgrades reviewed by the team.
- Never add a scanner, SaaS, or dependency the user did not ask for. Detect what exists and recommend.
- Evidence is a lockfile entry, an advisory ID, a workflow `file:line`, or a command output.
- Severity: Critical (live credential, or reachable exploited RCE in a runtime dependency), High (reachable high or critical advisory, secrets exposed to fork PRs, long-lived cloud keys in CI), Medium (unreachable advisory with no fix plan, unpinned actions), Low (SBOM, provenance, SLA gaps).

## Step 1 - Map what ships and how

1. List every ecosystem in the repo and its manifest and lockfile: `Gemfile`/`Gemfile.lock`, `package.json` and its lockfile, `requirements.txt`/`poetry.lock`, `go.mod`/`go.sum`, `pom.xml`/`gradle.lockfile`, `Cargo.lock`, `composer.lock`.
2. Note what ships: runtime dependencies, dev dependencies that run in CI or land in build artifacts, container base images, and OS packages.
3. Read every CI workflow, deploy script, and infrastructure-as-code directory. Note which cloud accounts and environments each one can reach, and with what credential.
4. Run the scans for the ecosystems present:

```bash
npm audit --omit=dev              # or: pnpm audit --prod / yarn npm audit
pip-audit -r requirements.txt     # or: pip-audit
bundle audit check --update       # Ruby gems (bundler-audit)
composer audit                    # PHP
cargo audit                       # Rust
govulncheck ./...                 # Go
dotnet list package --vulnerable --include-transitive
./gradlew dependencyCheckAnalyze  # Java/Kotlin, OWASP Dependency-Check plugin
osv-scanner scan source -r .      # multi-ecosystem, reads lockfiles

# CI: unpinned actions and broad permissions
grep -RnE 'uses: [^@]+@(v?[0-9]+|main|master)$' .github/workflows
grep -RnE 'permissions: *write-all|pull_request_target' .github/workflows
```

## Step 2 - Run the 9 checks

| # | Check | Passing looks like | Common failure |
|---|-------|--------------------|----------------|
| 1 | Inventory | Every ecosystem has a committed lockfile; base images and OS packages are listed | Lockfile in `.gitignore`; a second ecosystem nobody scans |
| 2 | Vulnerability scan | Ecosystem audit plus OSV ran on the shipping lockfile, direct and transitive | Only the manifest scanned; dev tools that ship are skipped |
| 3 | Triage | Each advisory has reachable or not, runtime or build, fixed version, EPSS/KEV | Scanner output pasted as the finding list |
| 4 | Remediation and accepted risk | Fixed versions in the lockfile, tests pass; the rest has an owner, a date, and a compensating control | Unowned warnings; a transitive runtime finding suppressed |
| 5 | Install and publish hygiene | Install scripts controlled, brand-new versions delayed, 2FA or trusted publishing, scoped internal names | Postinstall scripts run freely; internal names claimable on the public registry |
| 6 | Provenance, SBOM, signing | Provenance or attestations, an SBOM per release, signed artifacts verified before deploy | Nobody can say what was deployed, or by whom |
| 7 | CI permissions and secrets | Short-lived OIDC to the cloud, minimum `permissions:`, no secrets to fork PRs, actions pinned to a full SHA | Long-lived access keys; `write-all`; `pull_request_target` checking out PR code |
| 8 | CI gate and patch SLA | Scan in CI fails on new high or critical with a documented exception path; patch SLA set; no end-of-life runtimes | Scan runs but never fails the build |
| 9 | Deploy environments and cloud | Protected environments with required reviewers; IaC scanned; production and non-production separated; audit logs on | One account for everything; anyone can deploy to production |

## Step 3 - Implement

### Scanning and triage (1-4)

- Audit the graph that actually ships, not the manifest. Include dev dependencies only where they run in CI or end up in an artifact.
- Triage each advisory: is the vulnerable function reachable, is the package runtime or build-only, is there a fixed version, is it exploited in the wild (EPSS/KEV)? Do not suppress a reachable runtime finding because it is transitive.
- Remediate by upgrading, overriding the transitive version, replacing the library, or patching. Update the lockfile, run the tests, and commit the lockfile change.
- If no fix exists, record the accepted risk with an owner, a date, and a compensating control.

### Hygiene and provenance (5-6)

- Keep the basics: committed lockfile, controlled install scripts, a delay before adopting brand-new versions, 2FA or trusted publishing on packages you publish, and scoped internal package names so nobody can register them publicly.
- Generate an SBOM per release and publish provenance or attestations where the registry supports it.
- Sign release artifacts, verify the signature before deploy, and record what was deployed and by whom.

### Pipeline and cloud (7-9)

- Use short-lived OIDC federation from CI to the cloud, not long-lived access keys.
- Give each workflow the minimum permissions (`contents: read`, explicit `id-token: write` only where needed). Pin third-party actions to a full commit SHA.
- Do not expose secrets to pull requests from forks. Do not print secrets; mask them and avoid `set -x` around credential handling.
- Add the scan to CI and fail on new high or critical findings, with a documented exception path. Set a patch SLA and remove end-of-life runtimes and base images.
- Protect production environments with required reviewers and branch restrictions. Scan infrastructure as code for public buckets, open security groups, and wildcard IAM. Separate production and non-production accounts, and keep audit logs enabled.

## Step 4 - Verify

- Re-run the ecosystem audit after upgrades; confirm the shipping lockfile contains the fixed versions and the tests pass.
- Confirm every remaining finding, transitive ones included, is fixed, mitigated, or accepted with an owner and a date.
- Re-run the CI greps: no unpinned third-party action, no `write-all`, no secret reachable from a fork PR.
- Confirm the CI scan fails on a known-bad version in a throwaway branch, then delete the branch.
- Confirm a rotated CI credential no longer works, not just that it was removed.

## Output

```
## Supply-chain audit - <app> - <date>

Ecosystems: <npm, bundler, ...>   Scanners: <names, offline or online>
Pipelines: <CI provider, deploy targets>

| # | Check | Status | Severity | Evidence | Fix |
|---|-------|--------|----------|----------|-----|
| 3 | Triage | FAIL | High | Gemfile.lock: rack 2.x, GHSA-..., reachable via middleware | upgrade to 3.x, run tests |
| 7 | CI permissions | FAIL | High | deploy.yml:4 uses AWS_ACCESS_KEY_ID | switch to OIDC role |
...

### Advisories
| Package | Version | Advisory | Reachable | Fix | Decision |
|---|---|---|---|---|---|

### Fixed in this pass
- ...

### Needs a human decision
- [ ] ...
```

## Definition of done

All 9 checks are PASS, N/A with a reason, or an accepted risk with an owner and a date. The audit ran against the shipping lockfile of every ecosystem, and every reachable high or critical finding is fixed or accepted. CI uses short-lived credentials with minimum permissions, pins third-party actions, and fails the build on new high or critical advisories. Production deploys need a reviewer. The report lists every upgrade, every rotation, and every decision still owed.
