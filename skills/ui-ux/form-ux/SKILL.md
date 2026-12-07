---
name: form-ux
description: Audit forms and input flows: labels above inputs, errors that explain the fix, multi-step progress, obvious selected states, explained disabled buttons, and safely separated destructive actions. Use when building or reviewing signup, checkout, settings, onboarding, or any form where users get stuck, submit twice, or cannot tell what went wrong.
---

# Form UX

Forms are where intent turns into data. Most form pain is not visual: it is a missing label, an error that scolds without helping, a button that moves, or a destructive action sitting next to Save. Audit the flow, fix the mechanics, and keep every field justified.

## Ground rules

- Every field must have a visible label, a reason to exist, and a clear error path.
- Never use a placeholder as the only label. Placeholders are examples; they vanish on input.
- Validate at the right moment: on blur for a field, on submit for the form. Do not flash errors while someone is still typing their first character.
- Preserve what the user typed. Never clear a form on validation failure.
- Mobile: inputs at least 16px to avoid browser zoom, correct `type` and `inputmode`, and a submit path that does not require pinching.
- Ask before changing what data is collected, prices, or legal consent copy.

## Step 1 - Walk the form as a user

1. Inventory every form and its fields: signup, login, checkout, contact, settings, onboarding, search, filters.
2. Submit each one empty, with invalid data, with valid data, and twice in a row.
3. Test on a 360px viewport, keyboard only, and with a screen reader.
4. Note where the user has to guess: what is required, what went wrong, what happens next, or whether the action is reversible.

## Step 2 - The 6 checks

| # | Check | Passing looks like | Common failure |
|---|-------|--------------------|----------------|
| 1 | Labels above inputs | A persistent visible label above every field; placeholder is an example | Placeholder-only fields, labels inside the border that disappear |
| 2 | Errors explain the fix | The message says what is wrong and how to fix it, next to the field | "Invalid input", "Error", or a toast that disappears |
| 3 | Progress in multi-step flows | "Step 2 of 3" plus a progress bar, stable step names and a back path | Endless next-next-next with no sense of length |
| 4 | Selected states obvious | Border, check and background all change; not color alone | A barely different tint that users cannot confirm |
| 5 | Disabled buttons explained | The reason and the fix are visible and programmatically linked | A grey button with no explanation |
| 6 | Destructive actions separated | Delete is visually and spatially apart from Save, with confirm or undo | Delete next to Save, same weight and color |

## Step 3 - Implement

### 1. Labels above inputs

```html
<div class="field">
  <label for="email">Email</label>
  <input id="email" name="email" type="email" autocomplete="email"
         placeholder="name@example.com" aria-describedby="email-hint">
  <p id="email-hint" class="hint">We only use this for order updates.</p>
</div>
```

- Mark optional fields as optional; if most fields are optional, mark the required ones instead.
- Use `autocomplete`, `inputmode`, and the right `type` so mobile keyboards and password managers help.
- A hint belongs under the label or field, never as the only explanation inside the input.

### 2. Errors explain the fix

```html
<label for="email">Email</label>
<input id="email" type="email" aria-invalid="true" aria-describedby="email-error">
<p id="email-error" role="alert">Enter an email like name@example.com.</p>
```

Rules:

- State the field, the problem, and the repair in one sentence. "Enter a date after today" beats "Invalid date".
- Put the message next to the field and move focus to the first invalid field on submit.
- Keep the entered value and the rest of the form intact.
- Use `role="alert"` for submit-time errors; for inline hints use `aria-live="polite"` so screen readers do not interrupt every keystroke.
- For long forms, add an error summary at the top that links to each field.

### 3. Progress in multi-step flows

```html
<p id="step-label">Step 2 of 3: Payment</p>
<progress value="2" max="3" aria-labelledby="step-label">2 of 3</progress>
```

- Name the steps, not just the number. Users need to know what is left.
- Keep Back available and preserve entered data when moving between steps.
- Do not invent urgency ("Only 2 minutes left") unless it is true.
- Keep the primary button in the same place across steps; see `ux-flows`.

### 4. Selected states obvious

For native radios and checkboxes, style the whole control and keep the native input in the accessibility tree. For custom cards:

```html
<label class="plan">
  <input type="radio" name="plan" value="two-weeks" checked>
  <span class="plan-body">Every 2 weeks</span>
</label>
```

```css
.plan:has(input:checked) {
  border: 2px solid #111;
  background: #f5f5f5;
}
.plan:has(input:checked)::after { content: "✓"; }
```

Always combine color with a border, check, icon, or weight change. Verify selected, hover, focus and disabled are visually distinct, and that the state is exposed through the native control or `aria-checked`/`aria-selected`.

### 5. Disabled buttons explained

Prefer keeping the button enabled and validating on submit when the reason is fixable. If it must be disabled:

```html
<button type="submit" disabled aria-describedby="submit-why">Continue</button>
<p id="submit-why">Accept the terms to continue.</p>
```

- Say what is missing and where to fix it, not just "Complete all fields".
- If the button is a submit-in-progress state, use `aria-busy` and a progress label, not a permanently dead button.
- If you use `aria-disabled="true"` instead of `disabled`, the control stays focusable and can announce the reason.
- Do not rely on reduced opacity alone to communicate the state; the explanation must remain readable.

### 6. Destructive actions separated

- Put Delete away from Save, ideally in a separate "Danger zone" or overflow menu.
- Use a confirmation that names the object: "Delete 'Spring launch'? This cannot be undone."
- Offer Undo for reversible deletions instead of a confirmation dialog.
- Style destructive actions with a clear danger treatment, but do not make them the most prominent button on the page.
- Keep the primary action and the destructive action from sharing a hit area or a keyboard tab stop.

## Step 4 - Verify

- Submit empty, invalid, valid, and double-submit. The form never loses data or submits twice.
- Tab through the form: every field, hint, error and action is reachable and announced.
- Zoom to 200% and test at 360px wide.
- Check that errors are announced once, not on every keystroke.
- Confirm the selected state survives a page reload or a back navigation when it should.

## Output

```
## Form UX audit - <form> - <date>

| # | Check | Status | Evidence | Fix |
|---|-------|--------|----------|-----|
| 1 | Labels above inputs | FAIL | promo code uses placeholder only | add visible label |
| 2 | Errors explain the fix | PARTIAL | "Invalid email" | rewrite + link via aria-describedby |
...

### Fixed in this pass
- ...

### Needs a human decision
- [ ] Which fields are genuinely required
- [ ] Refund/cancellation wording in checkout
```

## Definition of done

All 6 checks are PASS, N/A with a reason, or an accepted gap. The form works with keyboard, screen reader and mobile zoom. No error message blames the user without saying how to fix it. No destructive action sits next to the primary action.
