---
name: game-foundations
description: Equip a 3D game with proven open-source subsystems instead of hand-rolled ones, using Jolt for physics, Terrain3D for landscapes, Effekseer for particles, Voxel Tools for destructible worlds and Recast for NPC navigation. Use when a coding agent starts a 3D game, or when physics, terrain, particles, digging or pathfinding are being written from scratch.
---

# Game Foundations

A coding agent asked for a 3D game will happily write a physics solver, a heightmap renderer, a particle system, a voxel mesher and a pathfinding grid: five multi-month projects, each with a battle-tested open-source replacement. This skill maps those five subsystems to proven repositories, then checks that the project actually uses them and has not kept a second, hand-rolled copy. These repositories supply subsystems, not art, design, levels or a game.

## Ground rules

- One subsystem, one library. Use the named project for its job; do not maintain a "temporary" custom implementation next to it.
- Terrain3D and Voxel Tools target Godot. On another engine, use that engine's documented equivalent and mark the check N/A with a reason; never force a Godot addon into Unity, Unreal or a custom engine.
- Pin a release or commit, vendor the source, and make the agent read the repository README at that revision. A model recalling an API from training is not a source.
- These are code libraries, not content. They supply no models, textures, animation, audio, level design, netcode or save system.
- Five adjacent categories are out of scope: textures, character animation, faster 3D models, procedural terrain and a custom engine. `[GAP: no repository is specified for these categories]` Do not fill them with guesses.
- Licenses differ per repository. Vendor the license file and review it before shipping; an open repository is not automatically a permissive one.
- This is a foundations pass, not a feel pass. Once physics and effects are wired, run `impact-feedback` for hit feedback instead of extending this skill.

## Step 1 - Map the game

1. Record the engine and version, then list which of the five subsystems the game needs: rigid-body physics, terrain, particles/effects, destructible voxels, NPC navigation, crowd movement.
2. Decide engine fit before downloading anything. Terrain3D and Voxel Tools are Godot projects; Jolt, Effekseer and Recast have bindings for several engines.
3. Inventory existing code. Any custom solver, heightmap, particle emitter, voxel mesher or A* grid is a deletion candidate, not a base to extend.
4. Choose the pinned revision for each repository you will use and write it down next to the project's dependency file.

## Step 2 - The 8 checks

| # | Check | Passing looks like | Common failure |
|---|-------|--------------------|----------------|
| 1 | Physics is Jolt | Jolt is vendored or the engine's Jolt backend is enabled; a box stack and a character on stairs behave without tunneling or jitter | Hand-rolled AABB physics kept "for the prototype"; two physics worlds running at once |
| 2 | Terrain is Terrain3D (Godot) | Terrain3D is installed at a pinned version; a heightmap can be sculpted, painted and walked, with collision matching the visible surface | Custom mesh terrain with no LOD or collision; Terrain3D present but never used by the main scene |
| 3 | Effects are Effekseer | At least one compiled Effekseer effect plays in-engine, preloaded and pooled rather than allocated per hit | Sprite-sheet explosions standing in for a particle system; an effect that plays once and leaks its runtime instance |
| 4 | Destruction is Voxel Tools (Godot) | The world is a voxel volume: digging leaves a hole or tunnel, and blocks load and unload as the player moves | CSG or mesh swapping sold as "destructible terrain"; a voxel terrain with no streaming, so the world is one fixed volume |
| 5 | Navigation is Recast | A navmesh is baked from level geometry; agents path around walls, and a crowd separates instead of overlapping | Hand-rolled A* grid or waypoint graph; navmesh baked once and never rebaked after level edits |
| 6 | The agent read the source | The integration code matches the pinned repository's documented API and sample scene; the agent can point to the file and step it followed | Calls to functions that do not exist in the pinned version; an integration written from memory of a different release |
| 7 | One implementation per subsystem | A search of the tree finds exactly one physics, terrain, particle, voxel and navigation implementation | Legacy and new systems coexisting, with gameplay split across both |
| 8 | Engine fit is recorded | Each library's engine support is written down, and every N/A names the substitute used | Terrain3D or Voxel Tools forced onto a non-Godot engine; a substitute chosen with no note |

## Step 3 - Implement

Vendor first, wire second, delete third.

| Subsystem | Repository | Wire it as |
|-----------|------------|------------|
| Physics | `jrouwe/JoltPhysics` | The engine's Jolt binding or the C++ library at a pinned tag; one backend, no fallback solver |
| Terrain | `TokisanGames/Terrain3D` | Godot addon/GDExtension installed the way its pinned release documents; one terrain node owning heightmap, texture and collision |
| Particles | `effekseer/Effekseer` | Runtime plus effects authored in the Effekseer editor; ship the compiled effect files, not the editor project |
| Voxels | `Zylann/godot_voxel` | Installed as the pinned release documents (module or extension build: check, do not assume); one voxel terrain per streamed world |
| Navigation | `recastnavigation/recastnavigation` | Recast to bake the navmesh, Detour to query it, DetourCrowd for crowds; rebake on level change |

Rules that keep the swap honest:

- **Vendor under one root** (`third_party/`, `addons/`, or the engine's module path) and pin a tag or commit. Record the pin in the repository, not in chat.
- **Read the pinned README and sample scene before writing integration code.** Have the agent quote the install step it followed; that is check 6's evidence.
- **Wire one subsystem per change**, with a minimal scene that fails visibly if the subsystem is absent: 200 falling boxes, a sculpted hill walked end to end, one effect fired 50 times, a dug tunnel reloaded, a 20-agent crowd crossing a doorway.
- **Delete the hand-rolled path in the same change.** Leaving it behind creates the split-brain failure in check 7.
- **Keep content out of the swap.** Do not let a foundations task grow into modeling, rigging, texturing or level design; those are separate jobs.
- **Never copy an integration snippet from an unrelated engine.** Binding APIs differ; the pinned repository's own sample is the only reference.

## Step 4 - Verify

- Physics: drop a stack of boxes and walk a character up stairs; no tunneling, no permanent jitter, and the fixed timestep is set deliberately.
- Terrain: sculpt a hill, paint it, walk to the edge; collision matches the rendered surface and LOD changes do not open holes.
- Effects: play the effect 50 times in a row and inspect the profiler; no first-play hitch and no leaked instances.
- Voxels: dig a tunnel, save, reload, walk back in; chunks stream both ways and the tunnel persists.
- Navigation: bake the navmesh, spawn 20 agents, order them through a doorway; they path around geometry and do not stack in one spot. Move a wall, rebake, repeat.
- Repositories: `git submodule status` or the vendored tree shows the pinned revisions; a clean checkout builds without network access.
- Duplicates: search the tree for a second physics, terrain, particle, voxel or navigation implementation; there must be exactly one of each.
- Agent provenance: open the integration file and the pinned README side by side; every call exists in that revision.

## Output

```
## Game foundations - <project> - <date>

Engine   <engine + version>
Repos    Jolt <ref>, Terrain3D <ref>, Effekseer <ref>, Voxel Tools <ref>, Recast <ref>

| # | Check | Status | Evidence | Fix |
|---|-------|--------|----------|-----|
| 1 | Jolt physics | PASS | third_party/JoltPhysics @ <sha>; box stack stable | - |
| 2 | Terrain3D | PARTIAL | addon installed, main scene still renders a MeshInstance | swap terrain in main.tscn |
...

### Fixed in this pass
- ...

### Gaps
- [ ] Out-of-scope categories: textures, character animation, faster 3D models, procedural terrain, custom engine
- [ ] License review for each vendored repository
- [ ] Engine bindings not covered here (non-Godot targets)
```

## Definition of done

Each of the five named subsystems is provided by its pinned repository, or by a documented engine-native equivalent with the reason recorded, and no hand-rolled duplicate remains. A clean checkout builds offline, the five smoke scenes pass, and every integration call traces to the repository revision it was read from. The five out-of-scope categories stay listed as gaps, and no content or design work was smuggled into the foundations pass.
