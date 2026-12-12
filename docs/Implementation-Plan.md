# Plan

Check the missing fullscreen control on the latest Yarms source and give iPad users a reliable way to expand the same TikTok player.

## Scope
- In: iPad mini playback, rotation, exit, playback continuity, simulator evidence and available TestFlight build information.
- Out: Uploads, signing changes, video downloads, provider changes and unrelated workout features.

## Action items
- [x] Compare available build records with the merged source and run the existing live probe on iPad mini.
- [x] Reproduce missing fullscreen access with a failing UI check using the isolated player.
- [x] Provide an accessible iPad control to expand and restore the existing player, keeping playback and workout state intact.
- [x] Verify portrait, landscape, rotation, playback controls and exit using deterministic UI tests and the opt-in live TikTok sample.
- [x] Update User-Guide, Design-and-Assets, Architecture and Testing with controls, coverage and device limits.
- [x] Run both available iPad mini destinations, ./scripts/verify-repository.sh, python3 scripts/test-ios.py and python3 scripts/release-ios.py check.
- [x] Record results and remaining physical iPad and TestFlight checks before pushing the feature branch.

## Verification notes
- Merged source `f2b13ea` had no native fullscreen action. The iPad mini 26.5 fixture reached playback and failed at the missing button. The 27.0 live sample offered a link to TikTok.
- The new iPad mini test passed on 26.5 and 27.0. A separate local H.264 clip continued playing across expansion, rotation and exit on both versions. Pause survived a second round trip.
- The live TikTok checks expanded and restored the prompt but skipped playback on both runtimes. See [Testing](Testing.md#ipad-mini-and-live-fullscreen-checks).
- Repository verification passed all 56 host tests. The full iPhone scheme passed 137 tests with six skips and zero failures. The unsigned Release check passed.
- App Store Connect required sign-in. The installed TestFlight build and the physical device remain unverified.

## Open questions
- None
