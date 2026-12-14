---
name: button-padding
description: Audit and fix button padding with CSS math: side padding that matches the visible top space (top padding plus half the line's empty space), padding in em so every size scales, gap tied to the side padding, 1lh square icons, and a negative icon margin so the icon sits an equal distance from the top and side. Use when buttons look lopsided, padding was hand-tuned per size, an icon sits off-centre, or an agent generated button CSS with fixed px padding.
---

# Button padding

A button looks balanced when the space you *see* around the label is equal, not when the padding numbers are equal. The line box adds empty space above and below the letters, so `8px 16px` padding reads as roughly 14 on top and 16 on the sides. Hand-nudging the numbers fixes one size and breaks the next. Derive the padding from the font instead, and every size and icon combination stays balanced.

## Ground rules

- Fix the formula, not the pixels. A value tuned by eye at one font size is wrong at every other size.
- Keep the button's existing tokens (colour, radius, border, font). Only the spacing changes.
- Measure the visible space around the glyphs (cap height), not the CSS padding value.
- Ask before changing a design-system button used by other teams: the new spacing shifts every instance by a few pixels.
- `lh` and `cap` are recent CSS units. Check the project's browser targets before relying on them. [GAP: the method does not cover fallbacks for browsers without `lh`/`cap`; see Step 3 for one option to confirm.]

## Step 1 - Map the buttons

List every button variant: sizes (sm/md/lg), text-only, icon + text, text + trailing icon, and any icon-only button. For each, record the font size, line height, padding, gap and icon size, and where they are defined (`file:line`). Note which values are hard-coded px per size; those are the candidates.

## Step 2 - The 5 checks

| # | Check | Passing looks like | Common failure |
|---|-------|--------------------|----------------|
| 1 | Sides match the visible top | Side padding = top padding + half of (line height - cap height); visible top and side space are equal | `8px 16px`: the text actually has 14 on top and 16 on the sides |
| 2 | Padding scales with the text | Top padding in `em` (e.g. `0.5em`); one rule serves every size | Separate px padding per size, re-dragged by hand each time the text grows (20 on top vs 14 on the sides at 32px) |
| 3 | Gap follows the sides | `gap` uses the same side-padding variable | A fixed `gap: 8px` that is too tight on large buttons and too loose on small |
| 4 | Icon is one line tall | Icon `height: 1lh; aspect-ratio: 1` | A fixed 24x24 icon that overflows small buttons and looks tiny on large ones |
| 5 | Icon inset is equal on top and side | Icon gets `margin-inline: calc(var(--py) - var(--px))`, so it sits `--py` from the top and the side | Icon sits 8 from the top but 14 from the side; nudged 6px by hand, then breaks at the next text size (12 vs 15) |

## Step 3 - Implement

### 1-3. One rule for every text button

```css
button {
  --py: 0.5em;                                     /* top/bottom padding, scales with font-size */
  --px: calc(var(--py) + (1lh - 1cap) / 2);        /* add half the line's empty space */
  padding: var(--py) var(--px);
  gap: var(--px);
}
```

Why each line:

- `1lh - 1cap` is the empty space the line box adds above and below the capital letters. Half of it sits above the text, so the visible top space is `--py + (1lh - 1cap) / 2`. Setting `--px` to the same value makes the visible top and side space equal.
- `0.5em` replaces a fixed `8px` at a 16px font. Size variants now only change `font-size`; the padding follows.
- `gap` uses `--px` so the space between icon and label grows with the button.

Size variants become font-size only:

```css
.button-sm { font-size: 0.875rem; }
.button-lg { font-size: 1.25rem; }
```

Delete per-size `padding` and `gap` overrides once the rule above is in place. If a size still looks wrong, change its `line-height`, not its padding.

### 4-5. Icons that stay centred at every size

```css
button .icon {
  height: 1lh;
  aspect-ratio: 1;
  margin-inline: calc(var(--py) - var(--px));      /* negative: pulls the icon out to --py from the edge */
}
```

- `height: 1lh` makes the icon exactly one line tall, so its top edge sits `--py` from the button top.
- `--px` is larger than `--py`, so the margin is negative. On the outer side, `--px` plus the negative margin leaves `--py`: the icon is the same distance from the top and from the side.
- The icon must be a direct flex child of the button for `gap` and the margin to apply.

[GAP: the method shows a leading icon with text only. Icon-only buttons and trailing icons are not covered; for a trailing icon the same `margin-inline` applies and should be verified visually.]

### Browser fallback (unverified)

[GAP: not covered by the method.] One option to test: give a fixed estimate first and let supporting browsers override it.

```css
button {
  --py: 0.5em;
  --px: calc(var(--py) + 0.2em);                   /* rough half-leading estimate; tune per font */
}
@supports (width: 1lh) and (width: 1cap) {
  button { --px: calc(var(--py) + (1lh - 1cap) / 2); }
}
```

## Step 4 - Verify

- Open each variant in DevTools with the layout overlay. Measure the visible space from the button edge to the top of the capital letters and to the first glyph on the left; they should match within 1px.
- Change the font size of one button (e.g. 16px to 32px) without touching padding. The top and side space should still match.
- Swap the font family. The formula should still hold because it reads the font's own cap height.
- For icon buttons, measure the icon's distance to the top and to the outer side; they should both equal `--py`.
- Grep for leftover hard-coded spacing: `rg "padding:\s*\d+px|gap:\s*\d+px" <button styles>`.
- Screenshot sm/md/lg with and without an icon, side by side, before and after.

## Output

```
## Button padding audit - <component> - <date>

| # | Check | Status | Evidence | Fix |
|---|-------|--------|----------|-----|
| 1 | Sides match the visible top | FAIL | button.css:12 padding: 8px 16px -> visible 14 top / 16 side | --px: calc(var(--py) + (1lh - 1cap) / 2) |
| 2 | Padding scales with the text | FAIL | 3 per-size padding overrides, button.css:30-44 | --py: 0.5em, delete overrides |
| 3 | Gap follows the sides | ... | ... | ... |
| 4 | Icon is one line tall | ... | ... | ... |
| 5 | Icon inset equal top and side | ... | ... | ... |

### Measurements (before -> after)
| Variant | Top | Side | Icon top | Icon side |
|---------|-----|------|----------|-----------|
| md text | 14 -> 14 | 16 -> 14 | - | - |

### Needs a human decision
- [ ] Browser targets without lh/cap support
- [ ] Icon-only and trailing-icon variants
```

## Definition of done

All 5 checks are PASS, N/A with a reason, or an accepted gap. Size variants differ only by font size and line height, with no per-size padding or gap. The visible top and side space match within 1px at every size, with and without an icon, and the measurements are recorded before and after.
