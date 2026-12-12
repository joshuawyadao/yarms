# Plan

Check the missing fullscreen control on the latest Yarms source and give iPad users a reliable way to expand the same TikTok player.

## Scope
- In: iPad mini playback, rotation, exit, playback continuity, simulator evidence and available TestFlight build information.
- Out: Uploads, signing changes, video downloads, provider changes and unrelated workout features.

## Action items
- [x] Compare available build records with the merged source and run the existing live probe on iPad mini.
- [x] Reproduce missing fullscreen access with a failing UI check using the isolated player.
- [x] Provide an accessible iPad control to expand and restore the existing player, keeping playback and workout state intact.
- [ ] Verify portrait, landscape, rotation, playback controls and exit using deterministic UI tests and the opt-in live TikTok sample.
- [ ] Update User-Guide, Design-and-Assets, Architecture and Testing with controls, coverage and device limits.
- [ ] Run both available iPad mini destinations, ./scripts/verify-repository.sh, python3 scripts/test-ios.py and python3 scripts/release-ios.py check.
- [ ] Record results and remaining physical iPad and TestFlight checks before pushing the feature branch.

## Verification notes
- Merged source `f2b13ea` had no native fullscreen action. The iPad mini 26.5 fixture reached playback and failed at the missing button. The 27.0 live sample offered a link to TikTok.
- The new iPad mini test passed on 26.5 and 27.0. The strengthened 26.5 test also checked the document's own play and pause indicators.
- App Store Connect required sign-in. The installed TestFlight build and the physical device remain unverified.

## Open questions
- None
