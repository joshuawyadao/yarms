# Plan

Check the missing fullscreen control on the latest Yarms source and give iPad users a reliable way to expand the same TikTok player.

## Scope
- In: iPad mini playback, rotation, exit, playback continuity, simulator evidence and available TestFlight build information.
- Out: Uploads, signing changes, video downloads, provider changes and unrelated workout features.

## Action items
- [ ] Compare available build records with the merged source and run the existing live probe on iPad mini.
- [ ] Reproduce missing fullscreen access with a failing UI check using the isolated player.
- [ ] Provide an accessible iPad control to expand and restore the existing player, keeping playback and workout state intact.
- [ ] Verify portrait, landscape, rotation, playback controls and exit using deterministic UI tests and the opt-in live TikTok sample.
- [ ] Update User-Guide, Design-and-Assets, Architecture and Testing with controls, coverage and device limits.
- [ ] Run both available iPad mini destinations, ./scripts/verify-repository.sh, python3 scripts/test-ios.py and python3 scripts/release-ios.py check.
- [ ] Record results and remaining physical iPad and TestFlight checks before pushing the feature branch.

## Open questions
- None
