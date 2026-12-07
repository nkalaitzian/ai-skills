---
name: micro-interactions
description: Audit and improve micro-interactions and motion in a web UI: confirmation pulses, shared-element expansion, icon crossfades, rubber-band edges, masked reveals, focus staging, animation frequency, and Fitts, Hick and Doherty's laws. Use when an interface feels static, janky, over-animated or hard to aim, or before shipping a polished product.
---

# Micro-interactions and motion

Make an interface feel responsive and intentional without turning it into an animation showcase. Motion is a feedback channel: it should explain what changed, where it came from, and what to do next. If an animation only decorates, cut it.

## Ground rules

- Every animation must communicate one of: state changed, object moved, relationship between screens, or work in progress.
- Respect `prefers-reduced-motion: reduce`. Never make motion the only signal that something happened.
- Animate `transform`, `opacity` and `filter`; avoid animating `width`, `height`, `top`, `left` and other layout properties.
- Keep feedback fast: 80-120 ms for a tap or toggle, 150-250 ms for a transition, 250-400 ms for an overlay or page change.
- Do not add an animation library or rewrite a working interaction without asking. Prefer CSS and the platform.
- Test with a 4x CPU throttle, keyboard only, and a screen reader. A transition that hides focus or delays input is a bug.

## Step 1 - Inventory the interactive surfaces

List every place the UI gives feedback or changes state: buttons and forms, toggles, copy/share, save, tabs, filters, menus, modals, page and route changes, lists, drag surfaces, and scroll edges. For each, note the trigger, the current motion, and what the user is supposed to learn from it.

## Step 2 - The 10 checks

| # | Check | Passing looks like | Common failure |
|---|-------|--------------------|----------------|
| 1 | Pulse to confirm | A quick scale or opacity pulse on the saved element confirms success in place | A toast for every save, or no visible confirmation at all |
| 2 | Expand the same element | The card or row grows into the detail view, keeping position and identity | A hard cut to a disconnected screen with no spatial relationship |
| 3 | Crossfade icons with blur | Icon states crossfade with a slight scale and blur instead of popping | Icon swaps abruptly, or two icons overlap without fading |
| 4 | Rubber-band past the edge | Dragging past a boundary meets resistance and springs back | Hard stop with no feedback, or scroll hijacking |
| 5 | Reveal with masks | Content is revealed through a mask or clip path with direction | Plain opacity fade for everything, so hierarchy is lost |
| 6 | Stage the focus | The active dialog or task is highlighted while the background recedes | Modal competes with a fully bright, interactive background |
| 7 | Frequency of use | Frequently used interactions are instant; rare ones can be expressive | The same 300 ms animation on every menu open and toggle |
| 8 | Fitts's law | Targets are large and close; hit areas extend beyond the visual bounds | Tiny icon-only buttons, far-apart related controls |
| 9 | Hick's law | Choices are grouped, ordered and progressively disclosed | A flat menu with 15 equal options |
| 10 | Doherty threshold | Feedback starts immediately and the interface responds in under ~400 ms | A frozen screen while a request runs, then a jump |

## Step 3 - Implement

### 1. Pulse to confirm

```css
@keyframes confirm-pulse {
  0%   { transform: scale(1); }
  40%  { transform: scale(1.04); }
  100% { transform: scale(1); }
}

.is-confirmed {
  animation: confirm-pulse 220ms cubic-bezier(.2, .8, .2, 1);
}

@media (prefers-reduced-motion: reduce) {
  .is-confirmed { animation: none; }
}
```

Add `.is-confirmed` on success and remove it on `animationend`. Keep the button disabled until the request settles; the pulse is confirmation, not a substitute for error handling.

### 2. Expand the same element

Use the View Transitions API for same-document transitions, with a unique `view-transition-name` on the shared element:

```css
.card[data-id="42"] { view-transition-name: card-42; }
```

```js
const go = () => { location.href = '/items/42'; };
if (document.startViewTransition) {
  document.startViewTransition(() => { /* update DOM or navigate */ });
} else {
  go();
}
```

When the platform or framework cannot share elements, use a FLIP (First, Last, Invert, Play) transition or the framework's layout animation. Avoid animating the whole page; move the one object that the user is following. Ensure the destination exists before animating and that focus moves to a sensible place.

### 3. Crossfade icons with blur

```css
.icon-stack { position: relative; display: inline-grid; place-items: center; }
.icon-stack > * { grid-area: 1 / 1; transition: opacity 140ms ease, transform 140ms ease, filter 140ms ease; }
.icon-stack [data-state="off"] { opacity: 0; transform: scale(.9); filter: blur(4px); }
.icon-stack[data-active="on"] [data-state="on"] { opacity: 1; transform: scale(1); filter: blur(0); }
.icon-stack[data-active="on"] [data-state="off"] { opacity: 0; transform: scale(.9); filter: blur(4px); }
```

The button needs a stable accessible name (`aria-label` or visible text); the swapping SVG is decorative (`aria-hidden="true"`). Do not rely on the icon alone to announce the new state.

### 4. Rubber-band past the edge

Let native scroll handle scrolling: `overscroll-behavior-y: contain` prevents scroll chaining. For a custom drag, damp the movement and spring back:

```js
function onDrag(deltaY) {
  const damped = deltaY * 0.35;        // resistance
  el.style.transform = `translateY(${damped}px)`;
}
function onRelease() {
  el.style.transition = 'transform 260ms cubic-bezier(.2, .8, .2, 1)';
  el.style.transform = 'translateY(0)';
}
```

Never block the user's scroll to demonstrate the effect. The spring is a boundary cue, not a gate.

### 5. Reveal with masks

```css
.reveal {
  clip-path: inset(0 0 100% 0);
  transition: clip-path 320ms cubic-bezier(.2, .8, .2, 1);
}
.reveal.is-visible { clip-path: inset(0 0 0 0); }
```

Use the direction of the content or the gesture to choose the reveal edge. Keep it under ~400 ms and avoid revealing text the user needs before it is readable.

### 6. Stage the focus

Open a dialog with a backdrop and make the rest of the app inert:

```html
<dialog open>
  <h2>Rename project</h2>
  ...
</dialog>
```

```js
appRoot.inert = true;   // background is not focusable or clickable
dialog.showModal();
```

Dim with a translucent overlay rather than blurring text into unreadability. Keep focus inside the dialog, restore it to the trigger on close, and allow Escape.

### 7. Frequency of use

| How often | Examples | Motion budget |
|-----------|----------|---------------|
| Many times a day | Typing, toggles, tab switches, list selection | None to ~100 ms |
| Daily | Menus, filters, save, navigation | 120-180 ms |
| Occasional | Onboarding, success, empty-to-full | 200-400 ms |
| Rare, high-emotion | Purchase complete, level up | Up to ~500 ms, still skippable |

Audit your most repeated interactions first. The more often someone sees it, the less it should animate.

### 8. Fitts's law

Make targets big and close. Minimum 44x44 CSS px for touch (24x24 is the accessibility floor in WCAG 2.5.8), and extend the hit area beyond the icon:

```css
.icon-button { position: relative; }
.icon-button::after { content: ""; position: absolute; inset: -10px; }
```

Put related actions near each other, use screen edges and corners where they help, and avoid destructive controls next to frequent ones.

### 9. Hick's law

Reduce visible choices and make the common one obvious. Group long menus, add a default, and use progressive disclosure:

```html
<button aria-expanded="false" aria-controls="more-actions">More actions</button>
<div id="more-actions" hidden>...</div>
```

If a decision genuinely needs many options, add search or categories instead of shrinking the type to fit.

### 10. Doherty threshold

Keep the loop under ~400 ms. Start feedback on pointer-down, show a skeleton for anything expected to take more than ~300 ms, and never freeze the whole screen:

```js
button.disabled = true;
button.setAttribute('aria-busy', 'true');
try {
  await save();
  button.classList.add('is-confirmed');
} finally {
  button.disabled = false;
  button.removeAttribute('aria-busy');
}
```

For long operations, show progress with a real value when possible, keep the cancel path, and allow the rest of the interface to stay responsive. Optimistic UI needs a visible rollback path when the request fails.

## Step 4 - Verify

- Toggle reduced motion and confirm every state is still understandable.
- Tab through each interaction: focus is visible, not trapped, and not lost after a transition.
- Throttle the CPU and confirm there is no jank or long input delay.
- Check that no animation hides an error, delays a submit, or loops indefinitely.
- Confirm the success state is announced, not only animated.

## Output

```
## Micro-interactions audit - <surface> - <date>

| # | Check | Status | Evidence | Fix |
|---|-------|--------|----------|-----|
| 1 | Pulse to confirm | FAIL | save resets with no feedback | add 220ms confirm pulse + aria-live message |
...

### Fixed in this pass
- ...

### Motion inventory
| Interaction | Trigger | Current | Target |
|---|---|---|---|
| Save button | click | none | 220ms pulse |

### Needs a human decision
- [ ] Whether to adopt the View Transitions API
```

## Definition of done

All 10 checks are PASS, N/A with a reason, or an accepted gap. Reduced motion, keyboard focus and screen-reader announcements are verified. The report lists every animation added or removed and why.
