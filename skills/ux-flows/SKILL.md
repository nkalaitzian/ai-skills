---
name: ux-flows
description: Audit end-to-end UX flow details: keep the primary action in the same place across steps, preserve scroll position on back navigation, turn empty states into teaching moments, and keep long-form line length readable. Use when a flow feels jumpy, users lose their place, a page feels empty, or text is hard to scan on desktop.
---

# UX flows

A flow is more than its screens. It is the continuity between them: where the main action sits, where the user returns, what an empty screen says, and whether the copy is comfortable to read. Audit the seams, not just the pages.

## Ground rules

- The primary action stays predictable. Users should not hunt for Continue on every step.
- Back should return people where they were, not to the top of a list.
- Empty is a state to design, not an error message.
- Readability is part of usability: measure text by characters per line, not by how much fits.
- Verify on a 360px viewport and a 1440px desktop. A flow that only works on one is not done.

## Step 1 - Walk the flow end to end

Map the steps from entry to completion and back: onboarding, signup, checkout, create/edit, search and filter, detail and return, empty and error states. For each step, note the primary action, its position, what happens on Back, and what the screen shows when there is no data.

## Step 2 - The 4 checks

| # | Check | Passing looks like | Common failure |
|---|-------|--------------------|----------------|
| 1 | Main button same spot | Continue stays in the same place and order across steps | The CTA moves from the middle to the bottom right between steps |
| 2 | Preserve scroll position | Back from a detail returns to the same list position and filters | Back jumps to the top of a long list |
| 3 | Empty states teach | The state explains what belongs here, why it is empty, and how to start | "No results." with no next step |
| 4 | Readable line length | Body text is 45-75 characters per line, comfortably spaced | Full-width paragraphs stretched across a 1440px screen |

## Step 3 - Implement

### 1. Keep the main button in one spot

Pick a convention and hold it across the flow:

- Desktop: primary action bottom-right of the form or step, secondary Back to its left.
- Mobile: a sticky bottom bar for the primary action, with safe-area padding and room for the keyboard.
- Keep the button's size, label pattern and order stable. "Continue", "Continue", "Place order" is fine; jumping from center to corner is not.

```css
.step-actions {
  position: sticky;
  bottom: 0;
  display: flex;
  justify-content: flex-end;
  gap: 12px;
  padding: 12px 16px calc(12px + env(safe-area-inset-bottom));
  background: var(--surface);
  border-top: 1px solid var(--border);
}
```

Test with the mobile keyboard open. If the CTA is hidden behind the keyboard, the user cannot finish. Do not make the primary action a floating icon that moves with scroll.

### 2. Preserve scroll position

The browser restores scroll on Back by default in many cases, but not when a SPA re-renders the list or when the route resets. Store the position and restore it deliberately:

```js
// list page
addEventListener('pagehide', () => {
  sessionStorage.setItem('list-scroll-y', String(scrollY));
});

// return to the list
addEventListener('pageshow', () => {
  const y = Number(sessionStorage.getItem('list-scroll-y') || 0);
  if (y > 0) requestAnimationFrame(() => scrollTo(0, y));
});
```

For client-side routing, save scroll per history entry and restore on `popstate`, not on every navigation. Keep filters, search terms and sort order in the URL so the list comes back as the user left it. Add a visible "Back to results" action and do not auto-scroll to top on a Back navigation.

### 3. Empty states teach

An empty state answers three questions: what would be here, why it is not, and what to do next.

```html
<section class="empty">
  <h2>No saved projects yet</h2>
  <p>Projects you create or save will appear here.</p>
  <a class="button" href="/projects/new">Create your first project</a>
  <p class="muted">Or start from a <a href="/templates">template</a>.</p>
</section>
```

Cover the distinct cases instead of reusing one generic message:

- **No data yet:** explain the feature and offer the first action.
- **No results:** echo the query, offer a clear filter, and show two or three suggestions.
- **Error:** say what failed and give a retry, not an empty-looking page.
- **Loading:** use a skeleton or progress, not the empty state.

Do not use empty states for upselling at the expense of the next step. The action that creates the first item should be the most prominent thing on the screen.

### 4. Keep line length readable

Aim for 45-75 characters per line. On wide screens, constrain the text column rather than letting paragraphs run edge to edge:

```css
.prose {
  max-width: 65ch;
  line-height: 1.6;
  font-size: 1rem;      /* never below 16px for body copy */
  text-align: left;     /* not justified */
}

.prose p + p { margin-top: 1em; }
```

Check headings, legal pages, help articles, onboarding copy, chat transcripts and form hints, not just blog posts. Long lines make the eye lose its place; short lines make reading choppy. Left-align text, avoid justified copy, and keep the measure comfortable when the viewport grows.

## Step 4 - Verify

- Step through the whole flow at 360px and 1440px with the keyboard.
- Go forward, press Back, and confirm the list position and filters survive.
- Trigger every empty state: no data, no search results, error, loading.
- Measure the text column at 1440px; if it spans the full width, it is too long.
- Confirm the primary action does not move between steps and is reachable with the mobile keyboard open.

## Output

```
## UX flow audit - <flow> - <date>

| # | Check | Status | Evidence | Fix |
|---|-------|--------|----------|-----|
| 1 | Main button same spot | FAIL | Continue centers on step 1, bottom-right on step 2 | use the sticky step-actions bar |
| 2 | Preserve scroll position | FAIL | Back resets to top of 80-item list | store scrollY per history entry |
...

### Fixed in this pass
- ...

### Needs a human decision
- [ ] Which step gets the first primary action
- [ ] Whether filters belong in the URL
```

## Definition of done

All 4 checks are PASS, N/A with a reason, or an accepted gap. Forward and Back preserve context. Empty, loading and error states are distinct. Long-form copy is measured on desktop, not assumed from mobile.
