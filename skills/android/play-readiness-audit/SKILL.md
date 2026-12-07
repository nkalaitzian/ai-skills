---
name: play-readiness-audit
description: Audit an Android app before submitting it to Google Play. Checks target API level and behavior changes, 16 KB native library support, signing and app bundle, dangerous permissions and foreground services, data safety and account deletion, edge-to-edge and predictive back, large-screen adaptivity, billing and ads policy, baseline profiles, store listing, testing tracks and the pre-launch report, then fixes the mechanical gaps. Use before a Play release, after a target SDK bump, or when asked to "ship to Play", "play store ready", or "release check".
---

# Play readiness audit

Take an Android app from "debug build works on my phone" to "safe to submit to Google Play". Audit the 15 release-critical items, fix the mechanical ones, and hand back a short risk-ranked report.

This is an engineering checklist, not legal advice and not a guarantee of approval. Play policy is enforced by Google and changes; verify current rules in Play Console before submitting.

## Ground rules

- The repo, the built release artifact, and Play Console are three different sources of truth. Read the build first, verify against the artifact, and ask for Play Console state (policy status, data safety form, testing track) when it is not in the repo.
- Fix what is mechanical: `targetSdk`, `versionCode`, manifest permissions, insets, signing config, store metadata files. Ask before changing the application ID, signing keys, prices, billing, ad networks, or legal text.
- Never invent a data collection claim, privacy policy, content rating answer, or testers. Write `[PLACEHOLDER: ...]` and list it as a human decision.
- Never call the app "compliant", "approved", or "policy-safe". Report PASS, PARTIAL, FAIL, or N/A with evidence.
- Do not remove a permission, SDK, or feature just to make a check pass unless the user agrees; flag the cost.
- Work in small, reviewable changes. Do not reformat unrelated files.

## Step 1 - Map the app and the release

1. Read `settings.gradle.kts`, the app module's `build.gradle.kts`, `gradle/libs.versions.toml`, `gradle.properties`, `AndroidManifest.xml`, `proguard-rules.pro`, and the CI config. Record AGP, Kotlin, Compose, `compileSdk`, `targetSdk`, `minSdk`, `applicationId`, `versionCode`, `versionName`, and build flavors.
2. Identify the release path: bundle or APK, signing config, Play App Signing, and whether R8/minify is on for release.
3. Inventory the risky surface: native code (`.so` files, NDK, Unity/Unreal), dangerous permissions, foreground services and their types, deep links, in-app billing, ads, accounts, push, location, Bluetooth, local network, health data.
4. Find the test story: unit tests, Compose UI tests, screenshot tests, baseline profile module, Macrobenchmark, pre-launch report access.
5. Build the artifact the audit will inspect:

```bash
./gradlew :app:bundleRelease
# or, for APK-only projects:
./gradlew :app:assembleRelease
```

If the release build is broken, that is finding #1. Stop and report it before judging anything else.

## Step 2 - Run the 15 checks

| # | Check | Passing looks like | Where it usually lives |
|---|-------|--------------------|------------------------|
| 1 | Target API level | `targetSdk` meets the current Play requirement and the behavior changes for that level are handled | `app/build.gradle.kts`, `libs.versions.toml` |
| 2 | 16 KB page size | Every shared library in the release artifact is 16 KB aligned; Play Console shows no compatibility warning | `lib/*/*.so`, AGP and NDK versions, `packaging` block |
| 3 | Signing and artifact | AAB builds, uses the upload key, Play App Signing is enabled, `versionCode` increased, release is minified and not debuggable | signing config, `bundleRelease` output, Play Console |
| 4 | Dangerous permissions | Each runtime permission maps to a visible feature, with a rationale and a denial path; no broad media or location permission where a scoped API exists | `AndroidManifest.xml`, permission request code, `aapt2 dump permissions` |
| 5 | Foreground services | Every FGS declares the correct type and permission, starts only while allowed, and shows a useful notification | manifest, `startForeground()` calls, `ServiceCompat` |
| 6 | Data safety and deletion | The Data safety form matches all SDKs and collection, the privacy policy URL works, and account creation has a deletion path (in-app and web link) | Play Console, privacy policy, account screens, SDK list |
| 7 | Edge-to-edge | Content draws behind system bars and respects status, navigation, cutout, and IME insets; no opt-out attribute on a current target | `enableEdgeToEdge()`, `Scaffold`, `WindowInsets`, themes |
| 8 | Predictive back | Back works with the back gesture and system animation; no reliance on the deprecated `onBackPressed()` path | `BackHandler`, Navigation component, `enableOnBackInvokedCallback` |
| 9 | Large screens and adaptivity | No fixed orientation or aspect-ratio assumptions on `sw600dp`; layouts survive resizing, split screen, foldables, and rotation with state preserved | manifest `screenOrientation`, layouts, `rememberSaveable`, window size classes |
| 10 | Background work and notifications | Work is scheduled with WorkManager or a typed FGS; notification channels exist; POST_NOTIFICATIONS is requested with context; exact alarms are justified | WorkManager, AlarmManager, notification code, manifest |
| 11 | Billing, ads, and monetization policy | If present, billing uses the current Play Billing Library, digital goods are not sold outside Play, ads follow the ads policy, and the ads declaration matches reality | billing dependency and code, ad SDKs, store listing |
| 12 | Performance floor | Baseline profile ships, R8 full mode is on, startup is measured, and the app does not jank on a low-end device | `baseline-prof.txt`, Macrobenchmark, Play vitals |
| 13 | Crash and ANR readiness | Crash reporting is installed with deobfuscation uploads, ANRs are triaged, and `ApplicationExitInfo` is used for field kills | Crashlytics or Play vitals, mapping upload, `ApplicationExitInfo` |
| 14 | Store listing and declarations | Title, short and full description, icon, feature graphic, screenshots for declared form factors, content rating, target audience, ads, news, and data safety declarations are complete and honest | Play Console store listing, `fastlane/metadata`, `store/` |
| 15 | Testing tracks and rollout | Internal and closed testing are done, the pre-launch report is reviewed (robustness, accessibility, performance), and rollout is staged | Play Console testing tracks, pre-launch report, rollout settings |

For each item, record evidence: `file:line` for code, command output for artifacts, or the Play Console screen and status. "Looks fine" is not evidence.

### 1. Target API level

Play requires new apps and updates to target a recent API level, and the requirement is raised every year. Check the current value in [Google Play target API requirements](https://developer.android.com/google/play/requirements/target-sdk) rather than trusting memory; the page also lists any extension window. As of December 2026 the requirement is API 36 (Android 16), and API 37 (Android 17) is the next step.

Do not just bump the number. Read the behavior changes for the level you are moving to and check the app against them:

- **Android 16 (API 36):** edge-to-edge opt-out removed; predictive back on by default and `onBackPressed()` not called; orientation, resizability, and aspect-ratio restrictions ignored on `sw600dp`; elegant text height attribute ignored; fixed-rate scheduling runs at most one missed execution; safer intents opt-in; health permissions replace `BODY_SENSORS`; local network access opt-in.
- **Android 17 (API 37):** large-screen orientation/resizability opt-out gone; `ACCESS_LOCAL_NETWORK` runtime permission mandatory; background audio needs a while-in-use FGS or exact alarm; `static final` fields cannot be modified by reflection; lock-free `MessageQueue`; per-app memory limits; ECH on by default; certificate transparency on by default; native libraries loaded with `System.load()` must be read-only; standard-SMS OTPs are delayed three hours; AppWidget `RemoteViews` bitmap memory is capped; per-app keystore key limits.

Bump `targetSdk`, then build, install, and test the flows the changes touch: back, rotation, split screen, media access, local network, audio, widgets, contacts.

### 2. 16 KB page size

Apps with native code must be 16 KB compatible. Java/Kotlin-only apps are fine but should still be tested. Google Play blocks non-compliant updates; the enforcement date has moved before, so check Play Console's policy status. At the time of writing the update block starts February 1, 2027.

Check the release artifact:

```bash
# 1. Find native libraries.
unzip -l app-release.apk | grep '\.so$'

# 2. Check zip alignment of the bundle (expect PAGE_ALIGNMENT_16K).
bundletool dump config --bundle=app-release.aab | grep -i alignment

# 3. Check ELF LOAD alignment (expect 2**14, not 2**13 or lower).
llvm-objdump -p lib/arm64-v8a/libfoo.so | grep LOAD

# 4. Check the APK itself (expect "Verification successful").
zipalign -c -P 16 -v 4 app-release.apk

# 5. Confirm the device really is a 16 KB environment.
adb shell getconf PAGE_SIZE   # expect 16384
```

Fix by upgrading AGP to 8.5.1+ and NDK to r28+ (both align by default), rebuilding prebuilt `.so` files, and updating any SDK that ships old native libraries. Also remove hard-coded `PAGE_SIZE` assumptions in native code; use `getpagesize()` or `sysconf(_SC_PAGESIZE)`.

### 3. Signing and artifact

- Build an AAB, not an APK, for Play. Validate it with `bundletool validate --bundle=app-release.aab`.
- Confirm `versionCode` is strictly greater than the last uploaded build and `versionName` is human-meaningful.
- Confirm the release variant has `isMinifyEnabled = true`, `isDebuggable = false`, and a real signing config; a debug-signed release is a blocker.
- Do not commit keystores, passwords, or `keystore.properties`. Check `.gitignore` and the diff.
- Prefer Play App Signing so a lost upload key can be reset.

### 4. Dangerous permissions

Every dangerous permission needs a user-visible feature behind it, a rationale, and a graceful denial path. Audit the manifest and the actual request sites:

```bash
aapt2 dump permissions app-release.apk
# or, for a bundle:
bundletool dump manifest --bundle=app-release.aab
```

Common failures:

- Broad media permissions (`READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`) when the Photo Picker or `PickVisualMedia` would do. Android 14+ has selected-photos access; Android 16 pre-selects app-owned photos in the picker.
- `ACCESS_FINE_LOCATION` without `ACCESS_COARSE_LOCATION`, or background location without a core feature that needs it.
- `POST_NOTIFICATIONS` requested on first launch with no explanation.
- `SCHEDULE_EXACT_ALARM` used for convenience instead of a user-facing alarm.
- Health data using `BODY_SENSORS` on Android 16+ instead of the granular `android.permissions.health` permission; mobile apps must also declare a privacy-policy activity.
- Local network access assumed implicitly; Android 17 requires `ACCESS_LOCAL_NETWORK` and a denial path.
- Unused permissions left from removed features.

Fix by deleting unused declarations, switching to scoped APIs, and adding rationale plus a fallback. Do not add a permission because a library's manifest merged it in; check merged manifests with `./gradlew :app:processReleaseManifest` and the `merged_manifests` output.

### 5. Foreground services

For apps targeting Android 14+, every foreground service must declare a type and the matching permission. Check that:

- Each service has `android:foregroundServiceType` and the required `FOREGROUND_SERVICE_*` permission.
- The service starts only from an allowed state (visible activity, exact alarm, high-priority FCM, and similar).
- The notification is informative, on a proper channel, and not a placeholder.
- Android 17 background-audio rules are met: while-in-use capability or exact-alarm plus `USAGE_ALARM`.

A missing type throws at runtime on modern Android. Test the actual path, not just the manifest.

### 6. Data safety and deletion

The Data safety form is a declaration, so it must match the code:

- Enumerate every SDK that collects or shares data (analytics, crash, ads, attribution, push, payments) and the data types involved.
- Confirm the form says "collected" and "shared" accurately, including whether data is encrypted in transit and whether users can request deletion.
- Confirm the privacy policy URL is public, current, and reachable.
- If users can create an account, provide in-app deletion and a web deletion link; this is a Play policy requirement, not a nice-to-have.
- Confirm no SDK collects data before consent where consent is required.

You cannot verify Play Console from the repo. Mark the check PARTIAL until the user confirms the form.

### 7. Edge-to-edge

Apps targeting Android 35+ draw edge-to-edge, and targeting 36 removes the opt-out on Android 16+ devices. Check:

- The activity calls `enableEdgeToEdge()` (or the theme is configured equivalently).
- `Scaffold` or explicit `WindowInsets` handles status bar, navigation bar, cutout, and IME. Pay attention to lists that scroll under the navigation bar and to the keyboard covering a text field.
- No hard-coded status-bar or navigation-bar heights.
- Icons and text on top of imagery stay legible in light and dark themes and at the system bar contrast settings.
- The `windowOptOutEdgeToEdgeEnforcement` attribute is not used; it is deprecated and disabled on Android 16.

Test with gesture navigation, three-button navigation, a display cutout, and the keyboard open.

### 8. Predictive back

Apps targeting Android 36 that run on Android 16+ devices get predictive back animations by default, and `onBackPressed()` is not called. Check:

- No custom code depends on `onBackPressed()` or `KEYCODE_BACK` alone. Use `OnBackPressedDispatcher`, `BackHandler`, or the Navigation component.
- The manifest does not set `android:enableOnBackInvokedCallback="false"` except as a documented temporary opt-out.
- Back from a dialog, bottom sheet, search, and nested navigation behaves correctly with the back gesture, not just the button.
- The predictive animation does not reveal a half-built screen; state is ready before the gesture completes.

### 9. Large screens and adaptivity

For target 36 on `sw600dp` displays, orientation, resizability, and aspect-ratio restrictions are ignored; target 37 removes the opt-out. Check:

- No `screenOrientation` lock, `resizeableActivity="false"`, or min/max aspect ratio carrying real behavior. If one exists, verify the layout works without it.
- The app resizes to split screen, desktop windowing, and foldable postures without clipped content or off-screen controls.
- Rotation and process death preserve input and scroll position (`rememberSaveable`, `SavedStateHandle`, `ViewModel`).
- Layouts use window size classes rather than device type, and there is a plan for list-detail or supporting pane on wide windows.
- Touch targets and text remain usable at 200% font scale and on a tablet.

Test on a tablet emulator, in split screen, and with the device rotated.

### 10. Background work and notifications

- Periodic work uses WorkManager with constraints, not a background service or a raw thread.
- Foreground service types and start restrictions are respected; expedited work is used where allowed.
- Notification channels exist with sensible importance, and the user can turn them off without breaking the app.
- `POST_NOTIFICATIONS` is requested in context, and the app still works when denied.
- Exact alarms have a user-facing reason and a fallback to inexact alarms.

### 11. Billing, ads, and monetization policy

If the app sells digital goods, uses ads, or targets families:

- Play Billing Library is current, purchases are acknowledged, and the app handles pending and cancelled purchases.
- Digital goods are not sold through an external payment link or a "donate" button that bypasses Play billing.
- The ads declaration matches reality, ad SDKs are disclosed in Data safety, and ads are not deceptive or disruptive.
- Content rating, target audience, and families policy answers match the actual content.
- Subscription terms are visible, with price, renewal, and cancellation.

If none of this exists, mark N/A with a reason.

### 12. Performance floor

- A baseline profile ships in the release (check `assets/dexopt/baseline.prof` in the APK) and is generated from real user journeys, not one screen.
- R8 full mode is enabled for release; check `android.enableR8.fullMode=true` and the mapping file.
- Startup and scroll are measured with Macrobenchmark or Play vitals on a low-end reference device, not only on a flagship.
- Large images are downsampled; lists do not allocate in `onBindViewHolder` or composition.

### 13. Crash and ANR readiness

- Crash reporting is installed in release with the mapping file uploaded, or Play vitals is actively watched.
- ANRs are grouped and triaged, not just counted. Look for main-thread I/O, lock contention, and slow `BroadcastReceiver` work.
- `ApplicationExitInfo` is logged for field kills, including Android 17's `REASON_MEMORY_LIMITER` path.
- No crash is hidden by a global `try/catch` that swallows the failure.

### 14. Store listing and declarations

Check completeness and honesty, not marketing quality:

- App name, short description (80 characters), full description, icon (512x512), feature graphic (1024x500), and 2-8 screenshots per declared form factor.
- Screenshots show the real app, are not misleading, and include tablet/foldable assets if those devices are supported.
- Content rating questionnaire, target audience, ads declaration, news declaration, and Data safety are all submitted.
- The privacy policy is linked in the listing and in the app.
- If the app is a game or has in-app purchases, the listing reflects that.

### 15. Testing tracks and rollout

- Internal testing was used first, then closed testing with real testers.
- If this is a new personal developer account (created on or after November 13, 2023), Play requires closed testing with at least 12 testers opted in continuously for 14 days before production access. Plan for it; it is not skippable.
- The pre-launch report was reviewed for crashes, ANRs, accessibility (TalkBack, contrast, touch targets), and performance on low-end devices.
- Rollout is staged (for example 5% -> 20% -> 50% -> 100%) with a rollback plan and crash-rate thresholds.

## Step 3 - Fix, in this order

1. **Blockers:** broken release build, target API below the Play requirement, unaligned native libraries, debug signing, missing FGS type, a permission that will cause rejection, account creation without deletion, false Data safety claims.
2. **High impact:** edge-to-edge and IME insets, predictive back, fixed orientation on large screens, crash/ANR blind spots, missing baseline profile, missing store assets.
3. **Polish:** permission rationale copy, screenshot quality, notification wording, staged rollout plan.

Make one commit per group where practical, with a message naming the checklist item. If a fix needs a decision (data safety wording, content rating, pricing, testers), write it as an open question instead of guessing.

### Quick commands

```bash
# Build and inspect
./gradlew :app:bundleRelease
./gradlew :app:lintRelease
bundletool validate --bundle=app/build/outputs/bundle/release/app-release.aab
bundletool dump manifest --bundle=app/build/outputs/bundle/release/app-release.aab
aapt2 dump permissions app/build/outputs/apk/release/app-release.apk

# Test on a device
./gradlew :app:connectedDebugAndroidTest
adb install -r app/build/outputs/apk/release/app-release.apk
adb shell am start -n com.example.app/.MainActivity
adb logcat -d | grep -E 'FATAL|ANR|AndroidRuntime'

# Performance
./gradlew :app:generateBaselineProfile
./gradlew :macrobenchmark:connectedBenchmarkAndroidTest
```

## Step 4 - Verify before reporting

- Rebuild the release after fixes and re-run the artifact checks (16 KB, permissions, signing, minify).
- Install the release build on a device or emulator and walk the changed flows: back gesture, rotation, split screen, keyboard, permission denial, notification, purchase, account deletion.
- Confirm the app launches with the system bars overlaying content correctly and no clipped buttons.
- Confirm no new permission, SDK, or data collection appeared in the diff.
- Confirm every FAIL has an owner and a next action.

## Output

Return a compact report in this shape, then the concrete next actions:

```
## Play readiness audit - <app> (<applicationId>) - <date>

Target: compileSdk <n>, targetSdk <n>, minSdk <n>   Artifact: <aab path>
Play requirement checked on <date>: API <n>

| # | Check | Status | Evidence | Fix |
|---|-------|--------|----------|-----|
| 1 | Target API level | FAIL | targetSdk 34, Play requires 36 | bump and handle Android 16 changes |
| 2 | 16 KB page size | FAIL | lib/arm64-v8a/libfoo.so LOAD align 2**13 | upgrade NDK r28, rebuild |
...

### Fixed in this pass
- app/build.gradle.kts targetSdk 36
- AndroidManifest.xml removed READ_MEDIA_IMAGES, switched to PickVisualMedia

### Needs a human decision
- [ ] Data safety answers (SDK list in docs/data-safety-draft.md)
- [ ] Content rating questionnaire
- [ ] Closed testing: 12 testers for 14 days

### Remaining work, prioritized
1. ...
```

## Definition of done

All 15 checks are PASS, N/A with a reason, or an accepted gap with an owner. The release artifact builds, is signed, meets the current target API level, and passes the 16 KB, permission, and lint checks. A device run covers back, rotation, split screen, IME, permission denial, and the primary purchase or core flow. The report lists every change and every decision the user still owes.
