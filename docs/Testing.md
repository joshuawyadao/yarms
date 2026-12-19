# Test Yarms

The shared **Yarms** scheme includes `YarmsTests` and `YarmsUITests`. Run from the repository root on a Mac with Xcode and an available iPhone simulator. Find a destination with `xcrun simctl list devices available`; substitute its name or ID below. The simulator suite uses invented TikTok-shaped links and controlled network responses for deterministic checks. External TikTok, Share Sheet, signing, and Files behavior also need [device checks](#signed-iphone-checks).

The isolated privacy UI regression opens the bundled policy before saving any workout, checks network/backup disclosure text, and dismisses to a usable library. Release host regressions exercise both bundles' missing/malformed/drifted manifests, missing/stale policy and Boolean encryption metadata. The real Release checker verifies built resources; the simulator does not establish TestFlight signing or live TikTok behavior. See [TestFlight](TestFlight.md) for those acceptance checks.

## Deterministic UI and efficiency checks

Routine UI tests pass both a valid `-YarmsUITestStoreID` UUID and `-YarmsUITestFixtures`. The Debug app returns local metadata results and local player HTML with external resources denied by CSP. Native VoiceOver navigation/focus assertions stay intact; these tests validate app behavior against a fixed player, while live TikTok player-tree compatibility remains a separate device check. Neither flag enables fixtures in Release or without a valid isolated store.

For data/network-only feedback, `python3 scripts/test-ios.py --suite unit` runs the app XCTest target without UI journeys; full CI still includes both.

Storage regressions verify one read/one write for 100 pending links, persistence before acknowledgement, acknowledgement retry, revisioned snapshots, late enrichment and note preservation. Retry tests use fixed dates/HTTP fixtures for backoff, partial outcomes, attempt caps and Retry-After. Queue and timer regressions prevent a fully populated pending workout from masking a later incomplete retry and verify that activation re-selects a deadline recorded while inactive. Short-link regressions retain a timeout or server failure across successful/rejected oEmbed requests and honor the later delay from either endpoint. The opt-in restore benchmark also covers aliases with distinct notes. See [efficiency implementation](Efficiency.md) for scope and current validation.

CI now runs fast repository checks before macOS. PRs limited to the documentation paths below receive both required checks without macOS jobs. Source, build, asset and unrecognized changes, pushes to main and manual runs include iOS tests and an unsigned Release build. The redundant generic Debug build is removed. Compact reports are retained 14 days; full logs/results are retained on failure or explicit manual request for seven days. Local pruning previews candidates by default and protects failures/archives; see [Development](Development.md).

## Preview pull request checks

Maintainers · Reviewed December 18, 2026

From a trusted checkout, compare the full current base commit ID with the proposed head. Omit the second argument to use the current commit.

```sh
python3 -B scripts/preview-checks.py "$BASE_SHA" "$HEAD_SHA"
```

The [preview](../scripts/preview-checks.py) uses the [CI classifier](../scripts/ci-scope.py) and prints JSON describing expected work. It runs no tests. Both commits must be available locally, the base must be an ancestor of the head, and the checked-out workflow and classifier must match that head. If they differ, verify the intended revisions before relying on a preview. A true `working_copy_excluded` flag means there are uncommitted changes outside the comparison.

| PR changes | Repository Verify | iOS tests and Release build | Required results |
| --- | --- | --- | --- |
| Only `docs/*.md` including nested guides, root `README.md` or `CONTRIBUTING.md` | Run | Skip | CI Verify and Release Verify must both pass |
| Anything else, including `AGENTS.md`, a mixed change or an empty diff | Run | Run | CI Verify and Release Verify must both pass |

Both required checks finish even when the workflow intentionally skips platform jobs. This keeps the same merge requirements for every PR while avoiding two unnecessary builds for eligible guides. A missing required check or unexpected skip needs investigation. Confirm the actual jobs on the PR before merging.

## Local and CI-matching commands

Run the maintained automation from the repository root:

```sh
./scripts/verify-repository.sh
python3 scripts/test-ios.py --suite unit
python3 scripts/test-ios.py
python3 scripts/test-ios.py --suite feedback --appearance dark
python3 scripts/test-ios.py --suite sharing
python3 scripts/release-ios.py check
```

Start with `verify-repository.sh` for fast host checks, then use `--suite unit` or `--suite sharing` for focused simulator feedback while editing. Before proposing a source change for merge, run the full `test-ios.py` scheme and the unsigned Release `release-ios.py check` command; CI runs both for source changes and reports their separate **CI Verify** and **Release Verify** gates. Focused suites are additional local feedback and do not replace those gates. Pull requests limited to the documentation paths above receive terminal gate statuses after repository verification, without a simulator or Release build. Signed iPhone behavior, native TikTok sharing, and distribution readiness remain the manual checks in [Signed iPhone checks](#signed-iphone-checks) and [TestFlight](TestFlight.md).

The [runner](../scripts/test-ios.py) creates a disposable iPhone simulator on the latest available iOS runtime (iOS 18 or newer). Each run owns its simulator, temporary test libraries and build directory. It shuts down and deletes that simulator and removes its build directory on success, failure, timeout or a handled interruption. It never selects a physical phone or reuses an existing simulator. An uncatchable process termination can prevent cleanup; use the simulator ID in the run report with `xcrun simctl shutdown ID` and `xcrun simctl delete ID` to finish cleanup.

For iOS 27 or newer, suites containing the native VoiceOver regression start the active Xcode's Device Hub in the background when available. The report records this frontend setup; Device Hub remains open for shared use after the disposable simulator is deleted. This is an observed workaround for speech/navigation startup failures in the installed Xcode 27: the native regression passed after Device Hub opened, including on a subsequent fresh device with no frontend selection. Older SDK/runtime capability guards still apply.

`full` runs the shared scheme; `unit` runs only the app XCTest target without UI automation. `feedback` runs the six notes/save/completion/VoiceOver regressions, including reduced motion and maximum text. `sharing` runs capture and library tests, including synthetic replay of enriched short links and known aliases; it checks preserved workout identity, source, notes and folder assignments after reopening the store. These checks use the real file inbox and import code with injected test storage. They do not exercise the shared Keychain entitlement, live redirect resolution or TikTok's Share/More selection. The earlier signed-phone captured-source replay remains separate local evidence.

Use `--runtime` and `--device-type` with installed CoreSimulator identifiers to pin a compatible pair, and `--timeout-seconds` to bound the test process. `--help` lists all options. A fresh ignored `.build/test-runs/` directory retains `report.json`, `summary.json`, `xcodebuild.log` and `Tests.xcresult`; the command prints its location before testing. Missing/empty results, test failures and cleanup errors all produce a nonzero exit status. Open the result bundle in Xcode to inspect failures and synthetic screenshots. The [host tests](../scripts/tests/test_test_ios.py) cover selection and failure cleanup without requiring Xcode and run as part of repository verification.

The CLI defers termination signals through owned cleanup and final report/console emission, then consumes a pending signal before returning. An interrupt during that phase retains a failed terminal report and exit status, preserving earlier test errors and counts. On October 12, real SIGINT/SIGTERM regressions exercised report writing, a prior XCTest failure and final printing; all 28 runner and 50 total host tests passed. These host regressions do not replace real simulator execution of the suite.

Routine runs omit Xcode's optional verbose diagnostic collection with `-collect-test-diagnostics never`, while retaining XCTest attachments and results. An October 8 full run passed every test, then waited on a child `simctl diagnose` during result finalization; stopping only that verified collector allowed Xcode to finish successfully. When investigating a platform failure that needs a sysdiagnose, use a direct Xcode run with `-collect-test-diagnostics on-failure` and keep that broader diagnostic evidence local.

The [CI workflow](../.github/workflows/ci.yml) runs repository verification on Ubuntu and invokes the same full runner on macOS with serial ad-hoc-signed tests when required by the change scope. Test compilation covers Debug; the independent Release build runs `python3 scripts/release-ios.py check`. The stable **CI Verify** and **Release Verify** gates aggregate those results; see [Release](Release.md) for artifact and signing checks. Compact reports remain available for 14 days, with detailed failure or requested evidence for seven days. A passing simulator suite does not certify physical speech, motion comfort, playback/audio quality or native third-party sharing.

On October 8, 2026, the maintained command completed the full dark-mode scheme on a fresh iPhone 18 Pro / iOS 27 simulator without intervention: 96 passed and two expected skips (signed-device Keychain and the opt-in benchmark), including all 13 UI flows and native VoiceOver. Xcode exited successfully, the owned simulator was deleted and DerivedData was removed. Repository verification and all 25 runner host tests passed; the focused synthetic sharing suite passed all 26 tests. The runner gives appearance setup up to 120 seconds because a fresh hosted-CI simulator exceeded the earlier 30-second allowance before tests started.

The maximum-text completion test taps a safely visible portion of an oversized library row and verifies detail navigation before checking Finish. This addresses an iOS 26.2 CI recording where XCTest's computed row tap landed beside the home indicator and the app remained in the library. The revised focused test passed on a fresh iPhone 17 Pro / iOS 26.5 simulator with successful cleanup; the Finish/tray, complete celebration copy, Done and contrast assertions remain active.

On October 12, CI's local WebKit page fixture exceeded its five-second setup wait while the simulator GPU process took 26.75 seconds to launch. The setup now allows a bounded 45 seconds and throws before JavaScript assertions if navigation has not completed. Playback-state and command assertions retain their existing deadlines; there are no retries or new skips. All eleven PlayerBridge tests and both completion UI tests subsequently passed on a fresh iPhone 17 Pro / iOS 26.5 simulator, with successful simulator/build-directory cleanup.

For direct Xcode use, choose an installed simulator:

```sh
./scripts/verify-repository.sh
xcodebuild -project Yarms.xcodeproj -scheme Yarms \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
xcodebuild -project Yarms.xcodeproj -scheme Yarms \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- test
```

Replace `iPhone 17 Pro` with an installed simulator. The direct command uses the same serial testing and ad-hoc signing mode as CI. If a test fails, run it again with `-resultBundlePath /tmp/YarmsTests.xcresult` using a fresh path, then inspect it in Xcode or with `xcrun xcresulttool`. Direct commands leave the selected simulator in place; the maintained runner handles ownership and cleanup automatically.

To run one XCTest class, add `'-only-testing:YarmsTests/LibraryTests'` or `'-only-testing:YarmsUITests/YarmsUITests'` before `test`. The Xcode Test navigator is another way to run a selected case. When editing a feature, run its focused class and then the full scheme before proposing a merge.

## iPad mini and live fullscreen checks

Select an installed iPad mini simulator and run `testIPadLibraryAndPlayerFitBothOrientations` from the Xcode Test navigator, or run the case from the CLI. This case uses an isolated synthetic workout and checks portrait and landscape reachability for Paste, the video viewport, and the playback tray.

```sh
xcodebuild -project Yarms.xcodeproj -scheme Yarms \
  -destination 'platform=iOS Simulator,id=IPAD_MINI_SIMULATOR_ID' \
  -parallel-testing-enabled NO -collect-test-diagnostics never \
  -only-testing:YarmsUITests/YarmsUITests/testIPadLibraryAndPlayerFitBothOrientations \
  CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- test
```

For the live probe, export `TEST_RUNNER_YARMS_RUN_LIVE_FULLSCREEN=1` and select `testLiveTikTokFullscreenProbeOnIPad` in the command. It uses TikTok’s documented public sample and captures the player before playback, during playback, and after pausing. Inspect screenshots and the WebKit accessibility attachments for the bottom-right fullscreen control. A successful XCTest run indicates that the probe captured its stages. Verify the actual fullscreen transition from the evidence. If the sample cannot start, the probe reports playback availability as inconclusive.

On November 23, 2026, the deterministic layout test passed on the iPad mini (A17 Pro) simulator running iPadOS 27.0. Paste, history navigation, the saved workout, the video viewport, and the playback tray were reachable across portrait and landscape. The live sample played and paused in landscape on the iPad mini (A17 Pro) simulator running iPadOS 27.0. The embed exposed Play and Pause, but omitted a tappable fullscreen control before playback, while playing, and after pausing. This result describes the tested sample, orientation, and simulator.

On a physical iPad mini, repeat the check in portrait and landscape before starting the video, while it plays, and after pausing. Confirm whether fullscreen opens and whether dismissing it returns to the same workout. The simulator and the physical device can expose different TikTok controls.

## What the tests cover

| Test file | Main coverage |
| --- | --- |
| [FoundationTests.swift](../YarmsTests/FoundationTests.swift) | TikTok URL parsing, local file inbox, damaged inbox files, and isolated UI test container selection. |
| [ShortcutCaptureTests.swift](../YarmsTests/ShortcutCaptureTests.swift) | Shared-text capture, invalid text, deduplication across file and share inboxes, and enriched-source/alias replay preserving identity, notes and folders after reload. |
| [KeychainInboxTests.swift](../YarmsTests/KeychainInboxTests.swift) | Real shared-Keychain save, load, and removal on a signed iPhone; intentionally skips on simulators. |
| [LibraryTests.swift](../YarmsTests/LibraryTests.swift) | Inbox import and crash recovery, search, metadata enrichment, short-link coalescing, notes, folders, name preservation, repeat history, deletion, and library-version compatibility. |
| [MetadataTests.swift](../YarmsTests/MetadataTests.swift) | oEmbed parsing, short-link resolution, failed requests, and redirect host restrictions through controlled URL loading. |
| [PlayerBridgeTests.swift](../YarmsTests/PlayerBridgeTests.swift) | Player-event parsing, origin/frame validation, WebKit command gating and state transitions, duration, error, and seek boundaries. |
| [WorkoutEnrichmentQueueTests.swift](../YarmsTests/WorkoutEnrichmentQueueTests.swift) | Bounded metadata concurrency and selection of incomplete workouts. |
| [BackupTests.swift](../YarmsTests/BackupTests.swift) | Backup round trips, legacy and folder-aware versions, validation, restore merging and idempotence, aliases, notes, and large-library behavior. |
| [BackupImportSecurityTests.swift](../YarmsTests/BackupImportSecurityTests.swift) | Discarding untrusted thumbnail/resolution/alias claims and rejecting conflicting aliases. |
| [BackupExportSizeTests.swift](../YarmsTests/BackupExportSizeTests.swift) | Export from a valid library larger than the import limit. |
| [BackupScalingBenchmarkTests.swift](../YarmsTests/BackupScalingBenchmarkTests.swift) | Opt-in restore scaling for 1,000 versus 4,000 aliases of one video. |
| [YarmsUITests.swift](../YarmsUITests/YarmsUITests.swift) | Fourteen UI flows: explicit metadata retry, Paste and search, workout layout and notes editing/save/persistence feedback, backup menu/export, folders, accessibility-size folder picker and Paste access, deletion confirmation, new/duplicate/invalid paste feedback in normal and reduced motion, explicit completion-modal presentation/dismissal in ordinary and maximum-text reduced-motion configurations, and native VoiceOver modal navigation/focus restoration on iOS 27. Includes focused feedback contrast audits, full completion-copy bounds, and native swipe dismissal. |

In Debug builds, each UI test starts with a distinct `-YarmsUITestStoreID` UUID, selecting a temporary library and file inbox. That mode does not read the normal Keychain queue; an invalid ID fails closed rather than selecting the normal library. This keeps UI tests separate from an installed personal library. Release builds ignore the test-storage argument and use normal storage; a standalone Swift compiler regression checks both modes, and the Release checker rejects test-control markers in either production executable. The simulated link is not a live TikTok post, so the UI suite does not prove production playback or metadata availability.

## Motion verification

The confirmation regressions check a successful new paste, an existing-video paste without duplication, an invalid paste clearing prior success feedback, and relaunch without celebrating existing records. The notes flow checks successful-save feedback, clearing on edit, resaving, and persistence. The large-text flow also checks a visible paste result and that its complete wrapped frame can scroll onto the screen. Existing folder, deletion, and large-text flows remain coverage for control reachability and state changes.

`-YarmsUITestReduceMotion` enables the app’s shared reduced-motion policy only in a debug build with `-YarmsUITestStoreID`. It does not change the simulator’s system preferences. This keeps UI tests deterministic; it is not proof of system-setting integration or animation comfort. The app normally reads the native Reduce Motion environment, and the internal preview/test override cannot disable an enabled system preference.

Use the interactive **Save confirmation · action and Reduce Motion** preview to compare save, duplicate, clearing, and rapid repeated actions. On a device, toggle the actual accessibility setting and check that custom scaling, bloom, count transitions, and fades disappear while static feedback remains. Check normal/dark appearance and large text; confirm the bloom stays behind its checkmark, confirmation text remains readable, and controls do not shift. Scroll away/back and background/foreground the app without a new share: neither should replay a celebration. Verify that typing, playback time updates, and ordinary result-list changes stay steady. Confirm a failed persistence operation never claims success; simulator invalid-input coverage alone does not prove every filesystem failure path.

The October 1, 2026 motion change passed the full suite on iPhone 17e / iOS 26.5: 91 passed and two expected skips. After refining empty confirmation spacing at accessibility sizes, three focused dark-mode checks (large text, reduced motion, and notes) and a strengthened light-mode full-message visibility check passed. Simulator screenshots were inspected for light/dark confirmation styling, notes, and large-text wrapping. The existing keyboard/frame diagnostic described below also appeared in these passing notes runs.

## Workout-completion verification

The completion UI tests use an isolated synthetic workout and assert that the modal is absent before Finish workout, shows the exact “Good Job BUNS!” headline when requested, dismisses with Done, and can be opened again. The ordinary-size case checks that unsaved note text survives the modal; the reduced-motion case uses maximum accessibility text and verifies that the title and dismiss action remain reachable. Inspect attached screenshots and the component previews for smiling-heart layout and wrapping.

Done dismissal uses a bounded five-second wait for the sheet to disappear, matching the existing swipe/VoiceOver checks. Hosted run 40402742467 checked the maximum-text sheet just 0.02s after the tap completed and failed the immediate existence assertion; it passed 115 other tests. The wait retains the requirement to dismiss and keeps the subsequent workout/draft assertions. It adds no repeat tap, retry, skip or production behavior change.

The October 1, 2026 completion change passed the generic simulator build, both focused completion tests in light mode, and the full suite in dark mode on iPhone 17e / iOS 26.5: 93 passed and two expected skips. Ordinary and maximum-text modal screenshots were inspected in both appearances. The tests scroll Finish completely above the fixed playback tray before tapping; a partially visible button can report `isHittable` while its center is covered by that tray. The existing keyboard/frame diagnostic below appeared again in the passing notes and draft-preservation tests.

On a signed phone, check that the entrance/sparkles run once per presentation, the heart loops gently while the foreground sheet is open, backgrounding/dismissal pauses it, actual Reduce Motion makes the art static, the modal can be dismissed immediately by button or swipe, and a playing embedded video pauses when Finish workout is tapped. Dismissal must not resume playback. Test unavailable video and external TikTok use; ending a clip, saving notes, and returning to the app must not trigger completion. Simulator UI tests do not prove live TikTok playback or animation comfort.

The October 12 loop update passed both completion UI regressions, including background/foreground with the sheet retained and Done still reachable, note-draft preservation, reopening, native swipe dismissal, maximum text, and reduced-motion contrast/layout assertions. Both synthetic screenshots were inspected and retained the complete copy and Done button. The heart alone loops; the text, sparkles and button remain stationary. The user liked the earlier one-shot animation on the phone and requested this loop, so that feedback does not establish physical comfort with the new loop.

## Accessible feedback regressions

The UI suite audits contrast for new/duplicate paste and notes-save confirmation text, and for the visible completion modal. The save-screen audit is deliberately limited to the expected result text/identifier; unrelated screen elements are outside that regression, while a contrast issue without an identifiable element still fails. The modal contrast audit has no issue filter. These checks are not a whole-app accessibility certification.

The completion regressions also check native swipe dismissal and require the maximum-text headline and supporting message to fit fully above Done. Apple's broader audit reported possible clipping for these labels, although inspected maximum-text screenshots showed the complete copy. Keep the physical-device Dynamic Type check; do not dismiss future clipping warnings without inspecting the actual layout.

Spoken results are posted through `AccessibilityNotification.Announcement` with `.low` priority from successful save-result handlers, independently of motion settings. With VoiceOver on a signed phone, verify new paste, duplicate paste, shared-link import, and notes-save announcements after current speech finishes, with focus staying put. Failed/invalid saves, relaunching an existing library, scrolling, and repeated unchanged notes saves must not announce success. The save-feedback UI tests verify visible results and action paths; they do not verify VoiceOver's announcement queue.

On Xcode 27 / iOS 27, `testVoiceOverCompletionRestoresFocusToFinish` enables native VoiceOver, checks the spoken headline → message → Done order inside the modal, and checks that dismissal returns spoken focus to Finish workout. It restores the initial VoiceOver setting and skips on older SDKs/runtimes. On October 2, 2026, the regression failed before the fix because dismissal left focus on the navigation Back button even after a five-second wait. A VoiceOver-scoped accessibility focus binding restored Finish workout in the passing simulator run. This automated speech/navigation result does not replace physical-device listening or comfort checks.

An October 12 focused attempt with the new loop failed before opening completion: native automation reported `AXVoiceOverAutomationErrorDomain Code=3`, unable to send `moveForward` while navigating the workout page. Device Hub had been launched in the background. This attempt does not establish a completion-focus regression or a passing focus check; its disposable simulator was removed without cleanup errors. The test and its speech/focus assertions remain unchanged.

Use XCTest teardown for device-setting restoration: a fatal XCTest assertion can bypass a Swift `defer` in the test method. Keep ordinary tap-based tests on a simulator with VoiceOver off. The large-text picker test also scrolls its full frame clear of navigation and search before tapping; on iOS 27, the bottom search field can cover its center even while XCTest reports `isHittable`.

The October 2, 2026 follow-up passed repository verification, generic simulator and signed iPhone builds, and the complete iOS 27 simulator suite: 94 passed and two expected skips (signed-device Keychain and the opt-in benchmark), including all 13 UI tests. The final run used one active UI suite with VoiceOver initially off and restored it to off afterward. Earlier diagnostic failures from leftover VoiceOver and the covered picker tap were resolved in the test harness; a reduced-motion Paste failure did not recur in focused, ordered, and final full runs. The signed build was prepared but not installed during this follow-up because the phone was locked; native accessibility settings, Share Sheet delivery, and the other physical-device gaps remain open.

The October 1, 2026 accessibility feedback fixes passed repository checks, a generic simulator build, all five focused feedback tests in ordinary light appearance, and the full suite in dark appearance with Increase Contrast enabled on iPhone 17e / iOS 26.5: 93 passed and two expected skips. The scoped save-result and unfiltered completion-modal contrast audits passed, including maximum-text reduced motion. Updated light/dark screenshots were inspected; the previously documented notes keyboard/frame warning still appeared in passing tests. Simulator appearance and contrast settings were restored afterward.

## Opt-in checks

The restore benchmark skips in ordinary runs and CI. Run it after changing backup validation or restore merging:

```sh
TEST_RUNNER_YARMS_RUN_BACKUP_BENCHMARK=1 xcodebuild \
  -project Yarms.xcodeproj -scheme Yarms \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  '-only-testing:YarmsTests/BackupScalingBenchmarkTests' \
  CODE_SIGNING_ALLOWED=NO test
```

The test runner must receive `YARMS_RUN_BACKUP_BENCHMARK=1`; the `TEST_RUNNER_` prefix passes it into that process. The benchmark builds the archives before timing, takes five samples at each size, and checks that the larger median is less than ten times the smaller median. Substitute an available simulator.

`KeychainInboxTests` intentionally skips on simulator because it verifies the entitlement on a signed physical device. With both app and extension signed for the same team, select the connected iPhone as the Xcode destination and run that class from the Test navigator, or use:

```sh
xcodebuild -project Yarms.xcodeproj -scheme Yarms \
  -destination 'platform=iOS,id=YOUR_DEVICE_ID' \
  '-only-testing:YarmsTests/KeychainInboxTests' test
```

Find the device ID in Xcode or `xcrun xctrace list devices`. Signing and any device trust or developer-mode setup must succeed before the test can exercise Keychain. A simulator pass with this test skipped is not evidence of the signed entitlement working.

## Signed iPhone checks

Use an invented test link where possible, and use a real publicly available post only for behavior that needs TikTok. Check the following before release:

1. From TikTok's Share Sheet, choose **Save to yarms** while Yarms is closed. Launch Yarms and confirm the link appears once. Repeat with Safari and with invalid shared text; the invalid input should report failure.
2. Save canonical and short TikTok links. Check metadata and thumbnails when the network provides them, inline playback and its play/pause/seek/replay controls, and the **Open in TikTok** fallback for an unavailable post.
3. Write notes, close and reopen the app, and confirm persistence. Create, rename, and delete folders; move and delete a workout. Confirm current folder counts, Unfiled behavior after deleting a folder, and deletion confirmation.
4. Export a backup through Files, restore it on another installation or clean library, and check folders, links, notes, and duplicate handling. Backup files contain personal notes; keep test data synthetic and handle real exports privately.
5. Inspect light, dark, and increased-contrast appearances; large text; long titles and folder names; missing metadata; keyboard focus; scrolling; and VoiceOver labels and actions on the library and workout screens. At accessibility text sizes and with long or many folder names, check the folder picker and confirm Paste remains reachable after a search with no matches.

### Physical smoke evidence

On October 1, 2026, the signed iPhone 18 Pro Max / iOS 27.0 run passed the Keychain save/load/remove test and three focused UI flows: notes editing/save/relaunch, completion with unsaved-draft preservation and button/swipe dismissal, and maximum-text completion using the app's Reduce Motion override. The scoped notes contrast and completion contrast audits passed; screenshots showed readable copy and reachable Done controls. The personal library matched its pre-test bytes afterward.

The device UI runner could not write `UIPasteboard.general` while backgrounded. A temporary test copy supplied an invented fixed link through `devicectl device pasteboard copy` after each app launch, retaining the app code and UI assertions. The ordinary simulator clipboard fixture is not a reliable physical-device setup. The phone also locked during setup; a run waiting for unlock is not a completed test. Temporary test runners were removed afterward to release a free-profile app slot.

Those initial passes did not establish native Reduce Motion integration, VoiceOver speech/navigation, live TikTok playback, extension-to-app sharing, or a completed Files backup round trip. Track those as separate checks; the signed Keychain unit test alone does not exercise the Share extension.

### Native accessibility device evidence

On October 2, 2026, the signed iPhone 18 Pro Max / iOS 27.0 passed both targeted native accessibility tests with the actual system Reduce Motion setting enabled. A temporary diagnostic recorder confirmed that UIKit, SwiftUI, and the app's effective motion policy all reported the native setting. The earlier normal-motion save flow recorded all three as disabled. Neither run used the app's Reduce Motion test override.

Native VoiceOver navigation checked the completion headline → supporting message → Done order, then verified that dismissal returned focus to Finish workout. In both motion settings, iOS delivered successful announcement-completion notifications for “Saved for your next move.”, “Already in your library.”, and “Saved on this iPhone”. Notes focus stayed on Save notes, and saving unchanged notes again produced no additional completion notification during the observation window. These are device/API observations; human listening quality and visual motion comfort remain separate checks.

The temporary tests used isolated synthetic libraries and waited for a host clipboard-readiness file before Paste. The initial expired test-runner profile was renewed through Xcode; a code-signature check alone does not establish that a provisioning profile is unexpired. A controller interruption allowed one save flow to finish but prevented the following modal fixture from being supplied in time; that incomplete run was recovered and cleaned up. The subsequent uninterrupted reduced-motion run passed both tests. After each attempt, the clean app was installed over the diagnostic copy, the test runner was removed, and the original appearance and VoiceOver settings were verified restored. No personal-library copy or fresh byte comparison was performed during this follow-up.

### Files round-trip evidence

On October 2, 2026, a temporary UI harness on iPhone 17e / iOS 26.5 exported a uniquely named synthetic JSON backup through the native **On My iPhone** picker. It selected that exact file from **Recents** and restored into a different `-YarmsUITestStoreID` library. The test confirmed one added workout, the restored folder and its count, and the exact note text. Importing the same file again reported zero added workouts and retained one row and one folder. A separate check dismissed the restore confirmation through its native popover-dismiss region and verified that the destination stayed empty. The exact synthetic exports were removed afterward. These checks passed through the actual Files picker and backup confirmation UI, rather than calling the store directly. They do not establish physical-device Files-provider behavior.

Later that day, the corresponding signed iPhone 18 Pro Max / iOS 27.0 test passed through the real local Files provider. Before export, it required both the active local-storage root and its On My iPhone navigation title, preventing a sidebar label from being mistaken for the selected destination. It exported one synthetic workout with a folder and notes, relaunched into a different empty test library, cancelled restore without adding a workout, restored successfully with exact notes and folder count, and imported again with zero additions. The clean app and original settings were restored.

On October 3, 2026, automated cleanup of the exact synthetic export `yarms-backup-0A9F75DA.json` passed on the phone in 12.509 seconds. Native Files selection mode required no existing selection, selected only the exact file, verified that it was the sole selected item, and invoked the unique Delete control. Reopening Recents confirmed that the file was absent. This resolved the earlier import-picker and long-press synchronization failures. The run restored the clean app and original settings, removed the runner, and reported no cleanup errors. No manual deletion is needed.

### Live-player simulator evidence

On October 2, 2026, a disposable iPhone 17e / iOS 26.5 simulator played TikTok's official public sample `6718335390845095173` in an isolated library. The embed needed a tap on its own Play button before emitting `onPlayerReady`; disabled native controls before that gesture were not evidence of a failed player. Actual player time advanced from 0:02 to 0:03. Finish workout sent pause at about 6.3 seconds, and TikTok acknowledged paused state (`onStateChange: 2`). After Done, the app showed Play and held 0:06 for four seconds. The original host HTML/event ordering was used; only diagnostic logging was added in the disposable copy. The temporary simulator was deleted afterward. Playback, audio, and comfort on the physical phone remain separate checks.

### Live-player device evidence

On October 2, 2026, the signed iPhone 18 Pro Max / iOS 27.0 played the same public sample in an isolated test library. Time advanced from 0:02 to 0:03, the control showed Pause at 0:05 immediately before Finish, and Done left the control showing Play with time held at 0:06 throughout the four-second observation window. The targeted test passed. A separate physical-device test forced an unavailable-player state only inside an isolated test store and verified the fallback explanation, reachable Open in TikTok action, and disabled embedded Play control. That deterministic fallback check does not prove TikTok's delivery of a network error or an external TikTok app launch. Both runs restored the clean app and original settings. Human audio and motion-comfort feedback remains unconfirmed.

### Share Sheet simulator evidence

On October 2, 2026, a dedicated temporary harness passed on a fresh iPhone 17e / iOS 26.5 simulator. It invoked the actual Share extension through the native Share Sheet. An invalid non-TikTok URL first produced the marked extension's error alert and left its queue empty. Sharing one invented TikTok link as a URL then imported one workout; sharing the same link as plain text retained one workout. Each valid capture logged one queued link in the extension, and the normally relaunched app showed zero queued links after import. The synthetic library contained exactly one workout. The simulator was deleted afterward.

The disposable copy forced every app launch into one temporary library, used a fresh matching Keychain service in the app and extension, rejected other captures, and kept the production parsing/import path enabled. These safeguards and diagnostic controls are outside the repository. The test waited for extension completion before relaunching the host; terminating the host immediately after selection had interrupted an earlier capture attempt. The successful run proves the URL/text provider, extension, import, acknowledgement, and duplicate flow on that simulator. It does not prove signed-device Keychain access or the provider payloads emitted by Safari and TikTok, because the test's own app supplied the ShareLink. Inspect the physical Share Sheet before interacting; the simulator test's measured activity coordinates are not portable to the phone.

### Share Sheet physical-device evidence

The corresponding signed iPhone 18 Pro Max / iOS 27.0 test passed later on October 2, 2026. It required the marked extension's exact invalid-input title and message before submitting any valid link. A synthetic TikTok URL then imported one workout through the real extension and Keychain inbox; sharing the same link as plain text retained one workout. The app reported an empty queue after both imports. The 59.742-second run completed with no failures, restored the clean app and original accessibility settings, and removed the temporary runner. This establishes physical-device rejection, URL/text delivery, acknowledgement, and deduplication with the test host's ShareLink providers. Safari and TikTok provider payloads require separate coverage; follow-up automation is recorded below.

The user explicitly approved Share Sheet screenshot capture and inspection after an earlier approval denial. That evidence showed Yarms outside the initially visible horizontal app row, then showed that an accessibility cell tap had left the sheet open. The passing temporary harness used a bounded row swipe, required exactly one Yarms activity, checked its live frame against the observed app row, and tapped within that frame using screen coordinates. It retained the marked invalid-input gate before valid captures. The failed attempts were test-control failures; no application change was needed. No broader screenshot capture or fresh personal-library copy was authorized or performed.

### Safari provider and library integrity

On October 3, 2026, the signed iPhone 18 Pro Max / iOS 27.0 passed the Safari provider test in 125.659 seconds. After proving the marked extension with invalid input, Safari shared the fixed synthetic TikTok URL through its own native Share Sheet. Relaunching the isolated app imported one workout and cleared the queue. Sharing that URL again retained one workout and an empty queue. This extends the earlier test-host result to Safari's actual provider payload.

The temporary harness verified the complete fixture URL before sharing. Physical inspection of known accessibility controls distinguished the address field's `URL` identifier from its `Address` label and identified the keyboard's `go` control. Submitting only that verified fixture exited address editing; Page Menu then exposed Share. Earlier selector failures were test-control issues, and no production application change was needed. A disposable iOS 27 simulator had inconsistent Safari startup and did not validate this correction; it was removed. A separate 9.830-second cleanup check verified the exact synthetic URL, opened the known Tabs control's menu, and invoked its unique Close This Tab action. The test tab was closed; the clean app and settings were restored afterward.

The provider harnesses audit the normal on-device `Library.json` without writing it: decode with the app's record types, check supported schema, unique record IDs and valid folder references, and compare a SHA-256 digest before and after each isolated test. The Safari sharing pass and the completed provider attempts all validated the library at launch and confirmed the identical digest on a fresh teardown launch. Only validation results and the digest were exposed; no personal library contents were copied. This establishes current readability and preservation during these runs, not historical identity without a matching baseline. The clean app and original settings were restored, and each runner was removed without cleanup errors. Automatic screenshot attachments were discarded; explicit capture remains limited to the approved Share Sheet scope.

### Remaining TikTok provider check

Two physical attempts on October 3 launched the installed TikTok app with the public sample URL, but its native provider flow remains unverified. The first attempt exposed no exact Share control. A retry added a loading wait and narrow sharing-control queries; those queries timed out in TikTok before a valid share occurred. Both attempts passed the marked invalid-input gate and the on-device library audit, then restored the clean app and settings. These results establish an automation limitation, not an application defect or successful TikTok provider delivery.

The original temporary TikTok harness permits only the public sample's concrete video ID. Its gate rejects a shortened link even though the production parser supports short links; that limitation was not reached in the October 3 attempts and must not be reported as an application defect. When checking installation, `devicectl device info apps` needs `--include-default-apps` to include App Store apps; the default inventory lists developer apps only. A short manual TikTok share/re-share check remains, along with the previously noted human listening and animation-comfort judgments.

On October 6, 2026, a temporary assisted harness built successfully. It retains the isolated library/inbox, marked invalid-input gate, concrete public-sample guard, and fresh before/after normal-library audit. After opening the sample in TikTok, it waits for an explicit per-pass completion signal from the user before checking first import and duplicate acknowledgement. Native Share/More/Yarms taps are the manual boundary; the harness avoids the TikTok accessibility queries that previously timed out. Initial execution stopped before device changes because of a transient connection failure, followed by a locked-device preflight. Physical assisted sharing remains pending.

Two later unlocked attempts on October 6 timed out while enabling XCTest automation mode before any test case started. Both restored the clean app and settings and removed the runner without cleanup errors. These initialization failures provide no new application behavior evidence. A temporary direct-launch fallback now emits a nonce-gated aggregate report after the real isolated library refresh/import path. The host copies only that fixed diagnostic report; it checks the sample count, unexpected-record count, queue acknowledgement, store isolation, and on-device normal-library digest. It requires the marked extension rejection before valid sharing and explicit completion of each manual native TikTok share.

The signed direct-launch build passed. An initial launch-command argument error was corrected by separating app arguments with `--`; that attempt restored the clean app and settings. The subsequent physical run passed its fresh baseline: the actual isolated load/import path completed, the workout and expected-sample counts were zero, no unexpected records were present, the queue was readable and empty, and the normal-library audit was valid. It then waited 180 seconds for confirmation of the marked invalid-input alert and timed out without that confirmation. No valid provider share or duplicate check ran, no Share Sheet screenshot was captured, and no final digest comparison was established. The controller restored the clean app, removed the runner, verified unchanged appearance/VoiceOver settings, and recorded no cleanup errors. Native TikTok delivery remains unverified; the direct report and explicit manual-completion boundary are ready for a later assisted run.

On October 7, another direct run passed the same fresh baseline, but its five-minute marked-alert response window expired before confirmation. It restored the normal app and settings with no cleanup errors. The later report that the diagnostic button was absent arrived after that restoration. The temporary harness now places a short Start share test control in the first library row and permits a bounded 15-minute response window per stage, with the user prompted immediately after setup.

Rebuilding exposed 27 missing tracked files in the temporary source folder, including the project and isolation guards. The parent reconstructed the diagnostic from current public repository inputs and surviving diagnostic Swift files, explicitly restored the forced temporary library, validation-only Keychain service, strict concrete-sample save guards, and marked alert, and regenerated source membership. A read-only Apple contract review confirmed those safeguards and aggregate report path. The signed app build passed, and a fresh physical launch again confirmed an empty isolated library, readable empty queue, and valid normal-library audit. The reconstructed source, host controller, derived build, and verified signed rollback live in ignored `.build/device-validation`; they are local diagnostics and are not committed. Only `-ValidationRunNonce` is used for direct app launches; the legacy URL/text diagnostic launch flags refer to a different fixture and must not be used in this run. Native TikTok sharing remains pending until the marked gate and both actual shares complete. No production behavior changed, so the completed full suite was not repeated.

A later October 7 run passed the native marked invalid-input gate. The user left the alert open, and a fresh capture within the approved Share Sheet/extension scope verified the exact marker and rejection message. A fresh app launch then confirmed zero workouts, an empty queue, and the same valid normal-library digest. After TikTok opened the fixed sample, the user's actual Share/More/yarms action produced the marked generic save-failure alert. That failure was not acknowledged as a successful share. A separate fresh nonce report confirmed that no synthetic workout or queue entry remained and that the normal-library digest was unchanged. The controller was stopped gracefully and restored the clean app and original settings with no cleanup errors.

The generic alert does not distinguish the strict diagnostic guard rejecting a shortened link, rejecting another concrete video, or a Keychain save error. Temporary R2 classification now reports only those categories or a numeric Keychain status; it exposes no URL, video ID, provider text, or raw error. The strict sample and storage guards are unchanged. The signed R2 build passed, and a read-only Apple review confirmed provider/save/completion ordering and the limited error output. A new `TV-A5929559-R2` alert marker must be observed before another native share, so a cached older extension cannot be mistaken for the classifier. Classification remains pending; no production failure or successful TikTok provider import has been established.

The subsequent R2 attempt passed that fresh marked invalid-input gate. The actual native TikTok share then produced “Validation blocked a shortened TikTok link. No link was saved.” in the marked extension alert. This establishes that TikTok supplied a link accepted by the parser without a concrete video ID and the temporary sample guard rejected it before the Keychain write. It does not establish a production save defect. A fresh failure report confirmed zero workouts, a readable empty queue, and the unchanged valid normal-library digest. The controller restored the clean app and original settings, removed the runner, and recorded no cleanup errors. Native TikTok import and duplicate acknowledgement remain unchecked.

The temporary R3 verifier follows at most five HEAD requests, with a six-second timeout per request and automatic redirects declined. It validates the whole initial URL and every redirect as HTTPS on an exact TikTok host allowlist, rejects credentials, ports, embedded URLs and mismatched decoded video identity, and requires the public sample's exact ID before producing a permit bound to the original link. The extension saves that original link unchanged through its validation-only Keychain service; normal import, metadata resolution and duplicate coalescing still run. The report is refreshed after enrichment is applied, and the host waits at most 120 seconds for one canonical sample, no unexpected records, an empty queue and the unchanged normal-library digest. A transient second record during duplicate enrichment cannot pass the final assertions. The R3 alert marker must be observed before native sharing. No provider URL, metadata or personal record is exported, and the diagnostic sources and tests remain ignored.

All six focused R3 verifier tests passed on a disposable iPhone 17e / iOS 27.0 simulator: canonical identity without network access, proof bound to the original short link, unsafe redirect rejection before another request, forged decoded URL/ID rejection, unresolved/network failure without a permit, and five-request/cycle limits. The simulator was removed afterward. The signed app/extension build passed, and both the candidate and clean rollback signatures and authorized-device profiles were verified. Read-only Apple review first identified the embedded-URL redirect gap; the whole-URL check and corresponding regressions fixed it, and the follow-up review found no blocker. The host controller's syntax and repository checks passed. These preparation checks do not prove native TikTok import or duplicate acknowledgement; a new physical R3 attempt remains required.

Two physical R3 attempts followed on October 7. The first passed the empty isolated baseline, then its marked-alert response window expired before confirmation. The second passed the fresh R3 invalid-input gate; approved alert inspection verified the exact marker and parser rejection, and a new report confirmed zero workouts, a readable empty queue and the same valid normal-library digest. It opened the sample in TikTok, but the native-share response window expired without explicit save completion, so no import or duplicate stage ran. Both restored the clean app and original settings, removed the runner and recorded no cleanup errors. These bounded response timeouts are not successful provider shares or product failures.

On October 8, signing preflight found that the local candidate and rollback app/extension profiles had expired overnight. No test build was installed during that preflight. The configured team's profiles must be renewed and both unchanged app variants rebuilt; verify signatures, bundle/team/Keychain identities, authorized-device inclusion and future expiry before another physical attempt. The existing verifier and full production test results remain applicable because no application or test source changes are planned for this renewal.

Both signed rebuilds subsequently passed. The app and extension profiles now expire on October 15, 2026. Strict signature verification, the authorized phone's inclusion, original bundle/team identities and identical shared Keychain group passed for the candidate and clean rollback. A verified copy replaced the local rollback; the expired bundle remains ignored as a checkpoint. Repository checks also passed. No application, harness or test source changed, so the prior full production suite and six focused verifier tests were not repeated. The next assisted attempt must still establish its fresh baseline and marked invalid gate before either native TikTok share can be acknowledged.

The renewed October 8 physical attempt passed its fresh empty baseline and marked R3 invalid-input gate. After the user completed the actual native TikTok Share/More/yarms action, a fresh nonce launch through the normal import path reported exactly one canonical sample workout, no unexpected records and a readable empty queue. The normal-library audit matched the baseline. This establishes the first native TikTok provider capture and import. It does not establish that title/creator metadata was fetched, playback quality or a second native provider selection. The duplicate-share response window later expired after the user asked to automate the check; the controller restored the clean app and original settings and recorded no cleanup errors. No second native share was acknowledged.

At the user's request, a separate temporary automated replay now reads the original captured source link only from that one exact-sample isolated workout and keeps the URL on-device. It independently checks the fixed store and validation-only Keychain service, verifies the original link with the existing fixture verifier, then proves an empty readable queue before save and one matching source after save. Only then does it invoke the actual library refresh/import callback. Its nonce-bound aggregate proof requires the same workout identity and source, one canonical sample, no unexpected records, an empty queue and the same valid normal-library audit. The host also requires the earlier native run's empty baseline, invalid-input rejection and successful first import as provenance. It rejects stale proof and performs another fresh launch to verify persistence. This replay covers the original captured payload's duplicate handling; it does not exercise TikTok's second Share/More selection or deduplication of a newly generated different short-link alias.

All thirteen focused diagnostic tests passed on a disposable iPhone 17e / iOS 27.0 simulator: the six existing fixture-verifier tests and seven replay tests for isolation/source/queue preconditions, failed verification, exact enqueue/import ordering, source or identity replacement, import failure, changed audit and uncleared queue. The signed replay build, candidate/rollback signature and profile checks, host syntax checks and read-only Apple/privacy review passed. Review also prompted explicit prior empty-baseline and invalid-rejection assertions in the host. The simulator was removed. Diagnostic source, test, build and report files remain ignored; production app source did not change, so the already completed full production suite was not repeated.

The automated replay then passed on the signed iPhone 18 Pro Max / iOS 27.0 without further Share Sheet taps. Fresh captured-baseline, captured-source-replay and persistence stages passed. The proof recorded queue counts 0 → 1 → 0, successful actual save/import, original source and workout identity preserved, and final total/canonical counts of one. The normal-library digest matched both the native first-import evidence and every replay audit. The controller restored the clean app and unchanged original settings, removed the runner and recorded no cleanup errors. A second native TikTok menu selection remains unverified; human listening, playback/audio quality and motion-comfort judgments retain their previously documented limits.

On October 12, the assisted native check ran on the signed iPhone 18 Pro Max / iOS 27.0.1. An initial attempt found the earlier temporary library already contained its one sample and failed the required empty baseline; it restored the clean app and settings without cleanup errors. A fresh UUID library and matching validation-only Keychain service were then used instead of resetting old data. The diagnostic guard rejects symlinks at the temporary parent, container, library and inbox paths, and the aggregate report additionally requires zero folders. Signatures and authorized-device profiles for both candidate and rollback were verified, with expiry on October 15.

That fresh run passed its empty workout/folder/queue baseline. The user confirmed the exact `TV-A5929559-R3` invalid-input title and parser-rejection message; a new nonce report then confirmed no saved record or queue entry and an unchanged normal-library audit. The user completed two actual TikTok Share → More → yarms selections. Fresh reports after each import showed exactly one canonical sample workout, no unexpected records or folders, an empty readable queue and the same valid normal-library digest. This establishes native duplicate-provider delivery, beyond the earlier on-device captured-source replay. No Share Sheet screenshot or provider payload was exported.

The user liked the existing completion animation and requested a gentle loop; they explicitly declined the human VoiceOver check. In the isolated deterministic unavailable-player state, they confirmed the fallback explanation, disabled embedded controls, reachable Open in TikTok action and successful launch of TikTok. This proves fallback presentation and external-app reachability, not live delivery of a TikTok network error. The final reply arrived after the controller's 15-minute response window expired, so its report remains `incomplete` and no post-observation aggregate audit ran. The earlier first/duplicate import proofs remain valid. Cleanup restored the clean app and original appearance/VoiceOver settings, removed the runner and recorded no errors. Human VoiceOver listening and physical comfort with the newly added loop are not claimed.

### Notes keyboard warning diagnosis

The `Invalid frame dimension (negative or non-finite).` diagnostic occurs when the Notes keyboard first appears. It was seen on iOS 26.5 and 27.0 before the motion changes; physical notes and completion tests still passed. On October 2, 2026, a temporary focused UI harness checked keyboard appearance, typing, and fresh app launches, and counted this exact warning separately from XCTest success.

| Controlled experiment | Result |
| --- | --- |
| Full workout screen, two editor-focus runs on iOS 26.5 | UI assertions passed; one frame warning |
| Same screen with only the keyboard toolbar removed | UI assertions passed; no frame warning |
| Native `NavigationStack` + `TextEditor` + keyboard toolbar, without Yarms layout or WebKit | Typing and Done dismissal passed; one frame warning |
| Minimal screen with the toolbar spacer removed | Same warning |
| Minimal screen with one `ToolbarItem` instead of `ToolbarItemGroup`, iOS 26.5 and 27.0 | Typing and Done dismissal passed; same warning on both runtimes |

This isolates a native SwiftUI keyboard-toolbar trigger without the app's player sizing, notes container, safe-area tray, or animation code. It does not establish Apple's internal cause, and no speculative player-frame fix was applied. Keep the accessible keyboard Done action. A future visible keyboard/layout regression must still be investigated even if its console warning has the same text.

The minimal view used for the final experiment is equivalent to:

```swift
struct KeyboardDiagnosticScreen: View {
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            TextEditor(text: $text)
                .focused($focused)
                .toolbar {
                    ToolbarItem(placement: .keyboard) {
                        Button("Done") { focused = false }
                    }
                }
        }
    }
}
```

Use a disposable app/test copy for this diagnostic; do not replace the production screen. Focus the editor, assert that the keyboard appears, type and verify text, tap Done, and assert keyboard dismissal. A clean diagnostic requires both successful UI assertions and zero matching runtime warnings; simply suppressing or ignoring the warning is not a fix.

## TestFlight preparation verification — November 9, 2026

Xcode 27.2 passed the unsigned Release simulator gate and an unsigned device archive for version 1.0.0/build 2, including the bundled policy, both privacy manifests and Boolean encryption metadata. All 56 repository host checks passed (23 Release tests). A full iOS 26.5 run passed 119 tests with four expected skips and one failure: the new privacy test had not launched its configured isolated app. Adding the missing launch preserved every assertion; the corrected focused test passed on a fresh iPhone 17 Pro/iOS 26.5, its policy screenshot was visually inspected, and cleanup succeeded. Final full-suite CI results are recorded on the preparation PR.

Two earlier iOS 27 attempts stopped during CoreSimulator setup before XCTest (catalog access, then a device returning to Shutdown); no application failure is inferred. The second attempt cleaned up its owned simulator, and the first left no owned device. No paid-team signing, Apple upload or TestFlight-device verification is claimed by these unsigned checks.
