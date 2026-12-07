---
name: legal-trust-audit
description: Audit a website or web app against 20 launch legal, privacy, consumer-protection, and trust items so it does not ship with avoidable exposure (policies, cookie consent, form consents, data minimization, third-party SDKs, dark patterns, hidden fees, fake reviews, unsupported claims, accessibility, business details, age consent, email unsubscribe, asset licensing, data deletion). Use before launch, when asked "what do I need legally", "am I compliant", "review my policies", or to harden checkout, signup, and marketing pages. Not legal advice.
---

# Legal & Trust Audit

Audit the product the way a cautious reviewer would: what does it collect, what does it promise, what does it charge, and can a user leave cleanly? Fix the mechanical gaps, draft the missing pieces with placeholders, and flag what a lawyer must review.

> **Not legal advice.** This skill produces an engineering and content checklist, not a legal opinion. Jurisdiction, entity type, and the actual data flows change the answer. Any policy text produced here is a draft with placeholders and must be reviewed by a qualified lawyer before launch. Never describe the product as "compliant", "certified", or "GDPR/CCPA-compliant" because of this audit.

## Ground rules

- Read the product first: routes, forms, `package.json`, checkout flow, network requests, and any CMS content. Then verify against the live site when a URL is available.
- Never invent a legal entity, address, registration number, email, or jurisdiction. Write `[PLACEHOLDER: legal entity name]` and list it.
- Ask before publishing legal pages, changing prices, deleting user data, or editing marketing claims. Draft, then let the owner approve.
- Do not promise compliance. Report gaps as "risk" and "needs legal review".
- Accessibility findings should be fixed in code where possible; policy findings are drafts for review.
- Keep user data you inspect in place. Do not export, copy, or upload real user records.

## Step 1 - Map the exposure

1. List every place data enters: forms, signup, checkout, newsletter, contact, uploads, chat widgets, support widgets.
2. List every place data leaves: analytics, ads, error tracking, email providers, payment processors, CRMs, AI APIs, hosting logs.
3. Read `package.json` / `requirements.txt` / theme scripts for third-party SDKs, and check the browser network tab or page source for tags that are not in the repo.
4. Read the pricing page, checkout, and marketing copy for claims, fees, urgency, and review content.
5. Check the footer: legal links, business identity, contact route, unsubscribe.
6. Identify the likely jurisdiction(s) from the business details, currency, and target market. State the assumption.

## Step 2 - The 20 checks

### Policies and consent

| # | Check | Passing looks like | How to check |
|---|-------|--------------------|--------------|
| 1 | Privacy policy | A real page describing categories of data, purposes, processors, retention, user rights, contact, and effective date; linked in the footer and at signup | Open the page; compare against the data map from Step 1 |
| 2 | Terms of service | Acceptable use, accounts, payments, cancellation, liability limits, termination, governing law, contact; linked in the footer and checkout | Read it; flag missing sections, not wording |
| 3 | Refund policy | Clear window, conditions, how to request, processing time, and how it matches what checkout says | Compare policy with checkout copy and the payment provider settings |
| 4 | Cookie policy | Lists cookie categories, names, purposes, durations, and how to withdraw consent | Match against actual cookies set on first load |
| 5 | Cookie consent banner | Non-essential cookies blocked until consent; accept and reject equally prominent; granular choices; withdrawal path; no pre-ticked boxes | Load the site with a clean profile and inspect cookies before interacting |
| 6 | Form consents | Each purpose has its own unticked checkbox; marketing consent separate from terms; privacy link next to the field; consent recorded | Submit each form and inspect what is stored |

### Data handling

| # | Check | Passing looks like | How to check |
|---|-------|--------------------|--------------|
| 7 | No unnecessary data | Every collected field has a stated purpose; no "phone" on a newsletter form; no data collected "for later" | Compare fields with the product's actual needs |
| 8 | Third-party SDK audit | Each SDK is known, documented in the privacy policy, loaded after consent where required, and has an owner | Page source, network requests, package manifest, tag manager |
| 9 | No dark patterns | No fake countdowns, confirmshaming, hidden unsubscribe, roach motel cancellation, or pre-checked add-ons | Walk signup, checkout, cancellation, and account deletion as a user |
| 10 | No hidden fees | Total price including taxes and fees shown before payment; no surprise shipping or service charge at the last step | Run a checkout to the payment step and compare with the advertised price |
| 11 | No fake reviews | Reviews are real, verifiable, and not incentivized without disclosure; no invented testimonials or logos | Ask for the source of each review; remove anything unverifiable |
| 12 | No unsupported claims | "Fastest", "secure", "certified", "guaranteed", "#1", and health/financial claims are substantiated or removed | List every superlative and claim; demand evidence or soften |
| 13 | Accessibility: alt text | Informative images described, decorative images `alt=""`, icons with accessible names | Inspect images and icon buttons |
| 14 | Color contrast | Body text >= 4.5:1, large text >= 3:1, focus indicators visible, no color-only meaning | Check tokens and key components; run an automated scan as a first pass |
| 15 | Keyboard navigation | Every interactive element reachable and operable by keyboard, visible focus, logical order, no traps, skip link | Tab through signup, checkout, modal, and menu |
| 16 | Business details | Legal entity, address or registered office, contact email, and registration details where required, on the site and in checkout | Check footer, contact page, and checkout |
| 17 | Age consent for kids' data | Age gate or attestation where the product could attract minors; parental consent path; no behavioral ads to minors | Check signup and marketing targeting |
| 18 | Email unsubscribe | Every marketing email has a working one-click unsubscribe, honored promptly; transactional email is separated | Send a test email and click unsubscribe |
| 19 | License for fonts and images | Every font, icon, photo, and illustration has a documented license compatible with commercial use | Check `package.json`, asset folders, and stock-account receipts |
| 20 | Data deletion request | A documented way to request access, correction, and deletion; identity verification; downstream processors covered; response within the legal window | Look for a privacy request route and a runbook |

## Step 3 - Fix and draft

1. **Fix in code now:** contrast tokens, alt text, keyboard traps, pre-checked boxes, consent gating for non-essential scripts, unsubscribe links, visible total price, removing fake urgency.
2. **Draft with placeholders:** privacy policy, terms, refund policy, cookie policy, deletion runbook. Use the business's real facts only; where a fact is unknown, insert `[PLACEHOLDER: ...]`.
3. **Remove or soften:** unverifiable superlatives, invented reviews, hidden fees, forced consent, and any "compliant" badge not backed by an audit.
4. **Escalate:** anything involving children, health, finance, biometrics, international transfers, or regulated industries needs a lawyer, not a template.

### Drafting rules for policy stubs

- Match the policy to the actual data map: name the categories, the purpose, the processors, and the retention period.
- Include: who is responsible, what is collected, why, legal basis where relevant, sharing, retention, rights, cookies, children, changes, contact.
- Do not copy a policy from another company. Do not promise rights the product cannot deliver (for example, deletion if data is in immutable backups).
- Put a visible `DRAFT - pending legal review` marker at the top of every generated page until a human removes it.

## Output

```
## Legal & trust audit - <site> - <date>

Assumed jurisdiction: <...>   Entity: <known / placeholder>

| # | Check | Status | Risk | Evidence | Fix / owner |
|---|-------|--------|------|----------|-------------|
| 5 | Cookie banner | FAIL | High | analytics sets _ga before consent | gate scripts behind consent |
...

### Fixed in this pass
- ...

### Drafts created (need legal review)
- privacy-policy.md - placeholders: entity, address, contact, retention

### Launch blockers
1. ...

### Accepted risks
- ... (owner decision, date)
```

Rank by risk, not by checklist order: exposed personal data, payment/surprise fees, minors, health or financial claims, and missing cancellation paths first.

## Definition of done

Every one of the 20 items is PASS, N/A with a reason, or an accepted risk with an owner and date. Policies exist as reviewed drafts with all placeholders listed. Mechanical accessibility and consent fixes are implemented and verified. The report never claims legal compliance.
