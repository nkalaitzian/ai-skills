---
name: compose-quality-audit
description: Audit Jetpack Compose UI code for state hoisting and unidirectional data flow, stability and skippability, lazy-list keys, side effects and lifecycle, deferred state reads, insets and edge-to-edge, accessibility, navigation and back handling, previews and screenshot tests, test quality, and release performance. Use when a Compose screen is janky, state gets lost, the UI recomposes too much, Compose code is being reviewed, or before shipping a Compose feature.
---

# Compose quality audit

Make a Compose UI correct, cheap to recompose, accessible, and testable. Audit 12 areas, fix the mechanical ones, and verify with compiler output, benchmarks, and tests instead of intuition.

## Ground rules

- Measure before optimizing. Recomposition counts alone are not a bug: a composable that is not recomposed often, or only calls skippable children, does not need work.
- Do not mass-annotate `@Immutable` or `@Stable`, and do not replace every `List` with `ImmutableList`. Under strong skipping mode those annotations can make comparisons more expensive, especially in lazy layouts.
- Preserve behavior. A refactor that changes semantics, focus order, or back behavior is a feature change, not an audit fix.
- Follow the project's existing conventions and versions. Do not add a library, DI framework, or test framework without asking.
- Evidence is `file:line`, a compiler metric, a benchmark result, or a test run. "Feels smoother" is not evidence.
- Keep changes small and reviewable. Do not reformat unrelated files.

## Step 1 - Map the UI

1. Read `gradle/libs.versions.toml`, the app and feature `build.gradle.kts`, and the Compose compiler configuration. Record Kotlin, Compose BOM, compiler plugin, Navigation, lifecycle, and test versions.
2. Identify the screens and their state owners: `ViewModel`, `remember`, `rememberSaveable`, repository flows, navigation arguments, and any state held in a singleton.
3. Inventory the composables that matter: screens with lists, forms, scrolling, images, animation, dialogs and bottom sheets, and anything with a custom `Layout` or `Canvas`.
4. Find the verification tools that already exist: unit tests, Compose UI tests, screenshot tests (Paparazzi, Roborazzi, or Compose Preview Screenshot Testing), Macrobenchmark, and baseline profiles.

```bash
./gradlew :app:dependencies --configuration releaseRuntimeClasspath | grep -E 'compose|lifecycle'
./gradlew :app:tasks --all | grep -E 'test|lint|benchmark|baseline|screenshot'
```

## Step 2 - Run the 12 checks

| # | Check | Passing looks like | Common failure |
|---|-------|--------------------|----------------|
| 1 | State hoisting and UDF | Screens receive immutable state and emit events; the ViewModel owns business state; no `Context` in the ViewModel | Composables mutate repository state directly, or a screen reads three different sources |
| 2 | Stability and skippability | Unstable parameters do not cause per-frame recomposition; compiler metrics match the intent | New model instances allocated on every emission, or blanket `@Immutable` on collection models |
| 3 | Lazy-list identity | Every `items` call has a stable `key` and a meaningful `contentType` | Index keys, no keys, keys that change when data refreshes |
| 4 | Side effects and lifecycle | Effects are keyed correctly, cleaned up, and do not run during composition | `LaunchedEffect(Unit)` around a value that changes, work in the composable body |
| 5 | Derived state and deferred reads | Expensive derivations are remembered; frame-rate state is read in layout or draw | `derivedStateOf` missing, or scroll/animation state read in composition |
| 6 | Insets and IME | Content respects status, navigation, cutout, and keyboard insets | Hard-coded padding, keyboard covers a field, list under the navigation bar |
| 7 | Accessibility | 48dp targets, meaningful descriptions, headings, roles, and state announced | Icon-only buttons with no label, color-only error state, tiny targets |
| 8 | Navigation and back | Type-safe routes, one back stack owner, predictive back works, deep links land correctly | Navigation called from composition, back handled in two places, lost arguments |
| 9 | Previews | Loading, empty, error, content, dark, RTL, and font-scale previews exist and compile | One happy-path preview, or previews that fail to build |
| 10 | Test quality | Semantics-based UI tests, fakes at the boundary, screenshot tests for key states | Tests assert implementation details, sleep instead of `waitUntil`, no tests at all |
| 11 | Release performance | R8 on, baseline profile, startup and scroll measured, images sampled | Debug-only checks, huge bitmaps, allocations in item composition |
| 12 | Code health | Lint, formatter, no unused state, no wildcard imports, versions centralized | Suppressed lint, `mutableStateOf` for a mutable model, duplicate design-system components |

For each item, record the file and line, plus the fix. If the project is small, mark checks N/A with a reason rather than inventing findings.

### 1. State hoisting and unidirectional data flow

A screen should look like this: one immutable state object in, one event callback out.

```kotlin
data class FeedUiState(
    val isLoading: Boolean = false,
    val items: List<FeedItem> = emptyList(),
    val error: String? = null,
)

sealed interface FeedEvent {
    data object Retry : FeedEvent
    data class Open(val id: String) : FeedEvent
}

@Composable
fun FeedRoute(viewModel: FeedViewModel, onOpen: (String) -> Unit) {
    val state by viewModel.uiState.collectAsStateWithLifecycle()
    FeedScreen(state = state, onEvent = { event ->
        when (event) {
            FeedEvent.Retry -> viewModel.retry()
            is FeedEvent.Open -> onOpen(event.id)
        }
    })
}
```

- Keep `FeedScreen` stateless and previewable. Hoist `remember` state only for UI-only concerns (expanded, scroll, text field draft) and use `rememberSaveable` when it must survive rotation or process death.
- Collect flows with `collectAsStateWithLifecycle()`, not `collectAsState()`, so collection stops when the UI is not visible.
- Do not pass `Context`, `NavController`, or a repository into a leaf composable. Pass data and lambdas.
- For screens that need a one-off effect (snackbar, navigation), expose an event channel or a state flag that the UI consumes once, not a `SharedFlow` collected in two places.

### 2. Stability and skippability

Since Kotlin 2.0.20, strong skipping is on by default: unstable parameters are compared by instance equality (`===`), stable parameters by structural equality. The practical rules:

- A flat `data class` of `val` primitives and `String` in a Compose module is inferred stable. Do not annotate it.
- `List`, `Set`, and `Map` are unstable interfaces. Under strong skipping the same instance still skips via `===`; do not wrap them in `ImmutableList` or annotate them unless benchmarks show a win. Element-by-element `equals()` on large collections can cost more than recomposing.
- If a data source allocates a new small model with identical values on every emission, either preserve the instance (cache it in the ViewModel or with `remember`) or, for small flat classes, add `@Immutable`. Verify with the compiler.
- Classes from non-Compose modules are treated as unstable. For small flat models you can enable the Compose compiler on the data module, wrap them in a UI model, or add a stability configuration file. Do not do all three.

Measure with the Compose compiler reports:

```kotlin
composeCompiler {
    reportsDestination = layout.buildDirectory.dir("compose_compiler")
    metricsDestination = layout.buildDirectory.dir("compose_compiler")
}
```

Then read `*-composables.txt` and `*-classes.txt` (or the module's `build/compose_compiler` output). A composable marked `restartable skippable` with only stable parameters is the target. A composable that is not skippable is only a problem if it recomposes often and does expensive work.

### 3. Lazy-list identity

```kotlin
LazyColumn {
    items(
        items = state.items,
        key = { it.id },
        contentType = { it.type },
    ) { item ->
        FeedRow(item)
    }
}
```

- The key must be stable across refreshes and unique. Never use the index when the list can reorder, insert, or delete.
- `contentType` lets Compose reuse item compositions across heterogeneous lists; use it when rows have different layouts.
- Do not create a new `List` or new item instances on every recomposition. Transform once in the ViewModel or `remember`.
- If a list is nested in a scrollable column, do not put a `LazyColumn` without a bounded height; use one scrolling container.
- Use `LazyListState` hoisted when the screen needs to react to scroll (for example, collapsing a toolbar), and read it in a lambda where possible.

### 4. Side effects and lifecycle

- `LaunchedEffect(key)` restarts when `key` changes. Use the values the effect actually depends on, not just `Unit` if it captures changing state.
- Use `rememberUpdatedState` for a callback captured by a long-lived effect:

```kotlin
@Composable
fun Timer(onTick: () -> Unit) {
    val currentOnTick by rememberUpdatedState(onTick)
    LaunchedEffect(Unit) {
        while (true) {
            delay(1_000)
            currentOnTick()
        }
    }
}
```

- Clean up listeners, callbacks, and coroutines with `DisposableEffect(Unit) { onDispose { ... } }`.
- Never launch work, read disk, or mutate state directly in a composable body. Use an effect or the ViewModel.
- Use `rememberSaveable` for UI state that must survive process death; use `remember` for caches that can be recreated.
- `derivedStateOf` belongs in `remember` when deriving from `State`; it is not needed for a plain calculation on an immutable parameter.

### 5. Derived state and deferred reads

Keep high-frequency state out of composition:

```kotlin
// Bad: recomposes the whole list on every scroll pixel.
val offset = listState.firstVisibleItemScrollOffset
Spacer(Modifier.height(offset.dp))

// Good: read in layout.
Spacer(Modifier.offset { IntOffset(0, listState.firstVisibleItemScrollOffset) })

// Good: read in draw.
Box(Modifier.drawBehind { drawRect(color, size = Size(size.width, scrollState.value.toFloat())) })
```

- Use `derivedStateOf` for a value that depends on another `State` and changes less often than its source (for example, "show the button" from scroll offset).
- Prefer lambda-based modifiers (`offset { }`, `graphicsLayer { }`, `drawBehind { }`) for values that change per frame.
- Do not read `animate*AsState` or scroll state in the top-level composable body if only a child needs it.
- Avoid `Modifier.composed` in hot paths; it adds composition overhead and can inhibit skipping.

### 6. Insets and IME

- Call `enableEdgeToEdge()` in the activity and let `Scaffold` or explicit `WindowInsets` handle the rest.
- Use `Modifier.safeDrawingPadding()` for full-screen content, `WindowInsets.safeDrawing` for granular padding, and `imePadding()` plus `WindowInsets.ime` for keyboards. Do not hard-code status-bar height.
- In a `Scaffold`, pass the right `contentWindowInsets`; do not double-apply insets by both padding the scaffold and the child.
- Test with gesture and three-button navigation, a cutout, and the keyboard open. A form field must remain visible above the IME.
- If a bottom bar and the IME compete, consume the insets in one place with `consumeWindowInsets`.

### 7. Accessibility

- Every icon-only control needs a `contentDescription` or a visible label. Decorative images and icons use `contentDescription = null`.
- Minimum touch target is 48x48dp. Extend the hit area with `Modifier.minimumInteractiveComponentSize()` or padding, not just a larger icon.
- Use `Modifier.semantics { heading() }` for section headings and the correct `Role` for toggles, tabs, and buttons.
- Announce state changes with `stateDescription` or a live region when the visual state changes without focus moving.
- Do not use color alone for errors, selection, or status. Add text, an icon, or a shape.
- Test with TalkBack, font scale at 200%, and RTL. Reading order should match visual order.

### 8. Navigation and back

- Prefer type-safe routes (`@Serializable` destinations) over string routes with hand-built arguments.
- Trigger navigation from an event or effect, never directly from composition. A click lambda is fine; a bare `navController.navigate()` in the body is not.
- Let one component own the back stack. Do not mix `BackHandler`, `onBackPressed`, and Navigation's own handling.
- Predictive back: verify the gesture on a target-36 build, not only the back button. Dialogs and bottom sheets should close before the screen.
- Deep links must work on a cold start and restore the expected back stack, not drop the user on a blank screen.
- Hoist the `NavController` at the app level; screens receive lambdas.

### 9. Previews

- Add previews for loading, empty, error, and content states, plus dark theme, RTL, and a large font scale.
- Use `@PreviewParameter` with a `PreviewParameterProvider` when a screen has many states, rather than ten near-duplicate functions.
- Previews must compile in CI (`./gradlew :app:compileDebugKotlin` or the screenshot task). A broken preview is a broken build for the next developer.
- For screenshot testing, pick one tool already in the project (Paparazzi, Roborazzi, or Compose Preview Screenshot Testing) and cover the stable states, not animations.

### 10. Test quality

- Prefer semantics-based UI tests (`onNodeWithText`, `onNodeWithContentDescription`, `onNodeWithTag` for otherwise unaddressable nodes) over implementation lookups.
- Use `createComposeRule()` for composables and `createAndroidComposeRule()` when the activity matters.
- Replace sleeps with `waitUntil` and idling resources.
- Fake at the boundary (repository, clock, dispatcher), not the ViewModel's internals.
- Test the states users see: empty, loading, error, content, permission denied, and process-death restore.
- Assert behavior, not recomposition counts, unless the count is the feature.

### 11. Release performance

- Build release with R8 and test that build, not only debug. Debug Compose is much slower.
- Ship a baseline profile generated from real journeys; include startup and the main list scroll.
- Measure with Macrobenchmark: cold startup, scroll jank, and a representative interaction. Compare before and after, on a low-end device or emulator profile.
- Downsample images to the display size; never decode a full-resolution bitmap for a 48dp avatar.
- Avoid allocating lambdas, formatters, or lists inside item composables; hoist them.
- Watch for `Modifier.animateContentSize` and large blurs in scrolling lists.

### 12. Code health

- Run `./gradlew :app:lintDebug` (or `lintRelease`) and address new Compose-related warnings.
- Use the project's formatter (ktlint, spotless, detekt) with the existing config; do not reformat unrelated code.
- Remove unused `mutableStateOf`, unused parameters, and dead composables.
- Use the version catalog; do not hard-code Compose versions in module files.
- Keep design-system components in one module. A screen-local button that duplicates the theme is a future inconsistency.
- Avoid wildcard imports in Kotlin; they hide which Compose API is used.

## Step 3 - Fix in this order

1. **Correctness:** lost state, wrong effect keys, duplicate back handling, navigation from composition, keyboard covering a field.
2. **User-visible quality:** touch targets, missing labels, color-only state, list identity bugs, edge-to-edge clipping.
3. **Cost:** unstable parameters that allocate per frame, missing keys, reads in composition, oversized images, missing baseline profile.
4. **Hygiene:** previews, tests, lint, unused code.

Make one commit per group where practical, with a message naming the check. If a fix needs a product decision (new loading state, navigation restructure), write it as an open question.

## Step 4 - Verify

- Re-run lint and the unit and UI tests.
- Re-generate Compose compiler reports and compare the composables you touched. Do not chase every `unstable`; confirm the hot ones changed.
- Run a Macrobenchmark or at least a release-build scroll on a low-end device before and after.
- Walk the screen with TalkBack, 200% font scale, RTL, dark theme, rotation, and process death.
- Confirm the keyboard does not cover the primary field and the back gesture behaves.
- Confirm previews and screenshot tests still compile and pass.

## Output

```
## Compose quality audit - <screen or module> - <date>

Compose BOM <version>, Kotlin <version>, strong skipping: <on/off>

| # | Check | Status | Evidence | Fix |
|---|-------|--------|----------|-----|
| 1 | State hoisting | PARTIAL | FeedScreen.kt:88 mutates repository | move to ViewModel event |
| 3 | Lazy-list identity | FAIL | FeedScreen.kt:142 items without key | key = { it.id } |
...

### Fixed in this pass
- FeedScreen.kt: items key and contentType
- FeedViewModel.kt: uiState is StateFlow, collected with lifecycle

### Needs a human decision
- [ ] Whether to adopt type-safe navigation now
- [ ] Screenshot test tool: Paparazzi or Roborazzi

### Remaining work, prioritized
1. ...
```

## Definition of done

All 12 checks are PASS, N/A with a reason, or an accepted gap. The screen keeps its state across rotation and process death, has stable list identity, handles insets and the keyboard, is usable with TalkBack and large fonts, and has at least one test per user-visible state. Hot composables are verified with compiler output or a benchmark, and previews build. The report lists every change and the decisions the user still owes.
