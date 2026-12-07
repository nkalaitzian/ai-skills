---
name: impact-feedback
description: Make combat hits feel like they land: hit flash, frame-synced impact sound, directional particles, knockback, screen shake, hitstop and a distinct kill beat, scaled by attack weight. Use when attacks work mechanically but feel weightless, mushy or identical, or when a prototype needs juice before a playtest.
---

# Impact Feedback

A hit that deals damage but does not *feel* like damage is a spreadsheet event. The five channels below are cheap, independent, and stack: each one adds a read, and skipping any of them flattens the whole exchange. This skill audits a combat hit, fixes the missing channels, and tunes them so light and heavy attacks are distinguishable at a glance.

The five core checks come from a 30-second reel by Egor (`@vasilev.yegor`, "How to make a punch juicy"); timestamps below point back to it. Frame counts are starting points to tune, not laws.

## Ground rules

- One hit must be readable in a single frame at 60fps. If the player cannot tell it connected without a health bar, the impact is missing.
- Tune in frames, not milliseconds. Decide what a light hit looks like in frame counts, then multiply for heavy.
- Never stack every channel at maximum on every attack. Feedback is a signal: identical feedback for every hit reads as noise.
- Shake, flash and freeze are accessibility hazards. Ship a toggle for shake, keep flashing under three per second, and never gate information behind them.
- Sensitivity: the channels are additive. Raise one at a time, retest, keep the smallest amount that reads.

## Step 1 - Map the hits

1. List every attack in the game and classify it: light, heavy, projectile, area, finisher.
2. For one light and one heavy attack, record a 60fps capture and step through it frame by frame.
3. Note which channels fire, on which frame, and for how long. Most "weightless" attacks are missing two or three channels entirely, not mistuned.
4. Play the same capture muted. Any hit that stops reading is leaning on audio alone.

## Step 2 - The 7 checks

| # | Check | Passing looks like | Common failure |
|---|-------|--------------------|----------------|
| 1 | Hit flash | Target flashes near-white for 2-3 frames on the contact frame, then returns to its normal tint (video 0:05) | No flash; a flash that lasts a quarter second and reads as a status effect; a color that blends into the sprite |
| 2 | Frame-synced impact sound | A sharp, short sound starts on the exact frame of contact (video 0:08) | Sound scheduled from the animation event a frame or two late; a long tail that smears the next hit; one sound shared by every attack |
| 3 | Directional particles | A burst travels along the hit vector, with a small spread, and dies within ~0.3s (video 0:12) | Particles spraying uniformly in all directions; a slow plume that reads as smoke; nothing spawned at the contact point |
| 4 | Knockback, both bodies | Target is pushed along the hit vector; the attacker recoils a fraction of that (video 0:16) | Target slides like it is on ice; attacker rooted and inert; knockback so large it breaks collision or level walls |
| 5 | Screen shake | A small decaying camera shake on impact, optionally scaled by weight (video 0:20) | No shake at all; a large shake that makes text and UI unreadable; shake on every tick of a damage-over-time effect |
| 6 | Hitstop | The game freezes for a few frames on contact, then resumes, with input still queued (video 0:24) | No freeze, so the hit passes through; a freeze long enough to feel like lag; inputs dropped during the stop |
| 7 | Kill beat | The killing blow reads differently: a pop, a burst, a death animation distinct from the normal hit (video 0:25) | Enemy silently disappears or crumples with the same feedback as a regular hit |

## Step 3 - Implement

A single entry point keeps the channels in sync. Everything below is a default to tune:

```
on_hit(attacker, target, contact, hit_dir, weight):   # weight 1 = light, 2 = heavy
    flash(target, frames: 2 + weight)                 # 3-4 frames for heavy
    play(sfx.impact[weight], frame: now)              # same frame as the damage event
    burst(origin: contact, dir: hit_dir,
          count: 8 + 4 * weight, spread_deg: 20, life: 0.3)
    impulse(target,  dir:  hit_dir, force: 1.0 * weight)
    impulse(attacker, dir: -hit_dir, force: 0.25 * weight)
    shake(trauma: 0.15 * weight)                      # decaying, capped
    hitstop(frames: 2 * weight)                       # freeze simulation, not input
```

Rules that keep it sharp:

- **Flash** is a tint swap on the sprite or material, not a white overlay on the whole screen. Restore the previous tint from one place, so overlapping hits do not leave the enemy stuck white.
- **Sound** belongs to the contact frame, not the animation clip start. If your engine fires events from the animation, place the event on the frame the hitbox connects, and preload the clip so the first play has no latency.
- **Particles** need the hit normal, not just the contact point. Spawn slightly ahead of the surface and give the burst a cone along the hit direction; a wide sphere reads as an explosion.
- **Knockback** on the attacker is what sells weight. A small reverse impulse and a tiny recoil pose cost nothing and make the swing feel physical.
- **Shake** should decay and be capped. Drive it from one global trauma value that other systems add to (explosions, damage taken), and let the settings menu disable it without changing anything else.
- **Hitstop** slows the simulation for both bodies, never the input buffer. Freeze time, not the queue: a player who presses attack during a 4-frame stop must still get the buffered swing.
- **Kill beat** is a separate event. Layering the death pop on top of the normal hit channels makes kills feel like the payoff they are.

## Step 4 - Verify

- Capture a light and a heavy hit at 60fps and step the frames: the flash is 2-3 and 4-5 frames respectively, the sound starts on the contact frame, particles exist on frame 1.
- Watch the capture muted. Both hits still read as hits.
- Watch it at 25% speed. No channel arrives a frame late, and nothing lingers past 0.4s.
- Mash attack during hitstop: no input is lost and the animation does not stutter on resume.
- Toggle screen shake off: the hit still reads, and no gameplay information is lost.
- Hit a target next to a wall and at the level edge: knockback does not clip it through geometry or push it out of bounds.
- Kill an enemy: the death beat is visibly different from a normal hit.

## Output

```
## Impact feedback - <game or scene> - <date>

| # | Check | Status | Evidence | Fix |
|---|-------|--------|----------|-----|
| 1 | Hit flash | FAIL | no tint change on contact | 3-frame white tint, restore from one place |
| 2 | Impact sound | PARTIAL | sfx starts 3 frames late | move event to contact frame |
...

### Fixed in this pass
- ...

### Needs a human decision
- [ ] Shake intensity ceiling and accessibility toggle placement
- [ ] Whether heavy attacks share a sound with light ones
```

## Definition of done

Light and heavy hits are visually distinct frame by frame, all seven channels fire on the contact frame, sound lands on the same frame as the flash, and every channel still reads with audio muted and shake disabled. Nothing lingers long enough to smear the next hit, no input is dropped during hitstop, and the killing blow is its own beat.
