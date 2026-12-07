---
name: prelaunch-audit
description: Finalize a website or web app before it ships. Audits the 12 launch-critical items (custom 404, CTA above the fold, per-page title and meta description, Open Graph image, favicon set, robots.txt, sitemap.xml, image alt text, loading states, privacy policy page, analytics) and fixes what is safe to fix. Use before launching, when asked to "finalize" or "launch-check" a site, or for production-readiness, SEO, Open Graph, favicon or analytics requests.
---

# Prelaunch Audit

Take a site from "works on my machine" to "safe to put in front of users". Audit 12 launch-critical items, fix the mechanical ones directly, and hand back a short report with a prioritized fix list.

## Ground rules

- The repo and the deployed site are both sources of truth. Read the code first, then verify against a live URL when one is given.
- Fix what is mechanical: missing tags, alt text, sitemap, robots, 404 page, loading states. Ask before changing analytics IDs, prices, marketing claims, or legal copy.
- Never invent a business name, domain, analytics ID, or legal entity. Write `[PLACEHOLDER: ...]` and list it in the report.
- Never add a tracker, pixel, or analytics package the user did not ask for. Detect what exists and recommend; do not silently install.
- Report honestly as PASS, PARTIAL, FAIL, or N/A. An N/A needs a one-line reason.
- Work in small, reviewable changes. Do not reformat unrelated files.

## Step 1 - Understand the site

1. Identify the stack: framework, router, build tool, and host. Check `package.json`, `next.config.*`, `astro.config.*`, `vite.config.*`, `index.html`, `wp-config.php`, or a Shopify theme.
2. Inventory the public routes from the router, file-based routes, sitemap, and nav links. Note which pages are dynamic and which are static.
3. Find the deploy target (Vercel, Netlify, Cloudflare Pages, GitHub Pages, shared host) so each fix lands in the right layer.
4. If a live URL is available, fetch `/robots.txt`, `/sitemap.xml`, `/favicon.ico`, a deliberately unknown URL (for the 404), and the home page HTML. Compare what is served with what the repo would generate.

## Step 2 - Run the 12 checks

| # | Check | Passing looks like | Where it usually lives |
|---|-------|--------------------|------------------------|
| 1 | Custom 404 page | Unknown URL returns HTTP 404 and a branded page with a link home, not the host default | `app/not-found.tsx`, `pages/404.tsx`, `404.html`, host error settings |
| 2 | CTA above the fold | Primary action is visible without scrolling at 360x640 and 1440x900 | Hero component, above-the-fold layout |
| 3 | Title per page | Unique, specific, <= 60 characters, brand at the end | Metadata API, `<title>`, CMS template |
| 4 | Meta description per page | Unique, 120-160 characters, benefit-led, not keyword soup | Metadata API, CMS template |
| 5 | Open Graph image | 1200x630, absolute URL, reachable, no clipped text; `twitter:card` set too | Static `og.png` or a dynamic OG route |
| 6 | Favicon set | `favicon.ico` plus 32/192/512 PNGs, `apple-touch-icon`, `site.webmanifest`, linked in `<head>` | `public/` or `static/`, `<head>` |
| 7 | robots.txt | Served at `/robots.txt`, allows public content, disallows private areas, references the sitemap | Static file or route handler |
| 8 | sitemap.xml | Every public URL, absolute, returns 200, listed in robots.txt | Generator plugin or static route |
| 9 | Alt text on every image | Informative images described; decorative images use `alt=""`; no "image of" filler | Every `<img>`, `next/image`, CSS background with meaning |
| 10 | Loading states | Buttons disable and show progress while submitting; data views have skeletons or spinners; no layout shift; first paint is fast | Form components, data fetching, `Suspense`, image sizing |
| 11 | Privacy policy page | Reachable, linked in the footer, accurately describes what the site collects | Footer link plus a real page |
| 12 | Analytics installed | Exactly one intended tag, firing, consent-aware where required, no duplicate pixels | Host integration, tag manager, script tag |

For each item, record evidence: `file:line` for code, URL plus status for live checks. "Looks fine" is not evidence.

## Step 3 - Fix, in this order

1. **Blockers:** no 404, no title or description, broken OG image, sitemap listing 404s, no privacy page, duplicate analytics.
2. **High impact:** above-the-fold CTA, missing alt text, missing loading states, favicon, robots.
3. **Polish:** OG image art direction, description wording, keyboard-focus and layout-shift cleanup.

Make one commit per group where practical, with a message naming the checklist item. If a fix needs a decision (analytics vendor, legal wording, brand name), write it as an open question instead of guessing.

### Framework quick notes

- **Next.js (App Router):** use the `metadata` export or `generateMetadata` for title, description, canonical, and `openGraph.images`; add `app/not-found.tsx`, `app/robots.ts`, `app/sitemap.ts`, and `app/opengraph-image.tsx`. Verify with a production build, not just dev.
- **Vite/React SPA:** static `index.html` gives every route the same title; add a head manager plus per-route metadata, and make sure the host rewrites unknown routes to the SPA only where that is intended (otherwise the 404 is swallowed).
- **Astro:** `src/pages/404.astro`, per-page frontmatter, `@astrojs/sitemap`; use `public/` for robots and favicons.
- **WordPress:** SEO plugin for titles/descriptions/sitemap, theme `404.php`, favicon in Site Identity, and one analytics plugin (not three).
- **Static HTML:** hand-check every page; generate `sitemap.xml` from the file list and keep `robots.txt` beside it at the site root.

## Step 4 - Verify before reporting

- Build or run the site and request the changed routes.
- Confirm the 404 actually returns a 404 status, not a 200.
- Confirm OG and favicon URLs are absolute and return 200.
- Re-read the sitemap: no redirects, no private pages, no duplicates.
- Re-check that no analytics tag was duplicated.

## Output

Return a compact report in this shape, then the concrete next actions:

```
## Prelaunch audit - <site> - <date>

Stack: <framework + host>   Live URL: <url or "not provided">

| # | Check | Status | Evidence | Fix |
|---|-------|--------|----------|-----|
| 1 | Custom 404 | FAIL | host default page on /nope | add app/not-found.tsx |
...

### Fixed in this pass
- <what changed, file:line>

### Needs a human decision
- [ ] Analytics vendor / ID
- [ ] Legal review of privacy policy

### Remaining work, prioritized
1. ...
```

Keep the table to one line per item. Put long explanations below it. Close with the exact commands the user should run to verify.

## Definition of done

All 12 items are PASS, N/A with a reason, or explicitly accepted by the user as a known gap. The report names every remaining gap and who owns it. No placeholder is left without being listed.
