# Plan

Repair both signing references so contributors reach the current iPhone and iPad installation steps.

## Scope
- In: Links from the Release and TestFlight guides to the Development guide.
- Out: App behavior, provisioning, Xcode project files, CI configuration and release activity.

## Action items
- [ ] Confirm both broken fragments and the unique installation heading in docs/Development.md.
- [ ] Correct the link destination in docs/Release.md and docs/TestFlight.md.
- [ ] Preserve the existing implementation record and keep the final diff to the two links.
- [ ] Check all tracked Markdown for broken relative links and simple fragments. Confirm the old target is absent.
- [ ] Run ./scripts/verify-repository.sh and preview checks against the current main commit.
- [ ] Inspect the final diff for unrelated edits. No test source changes are needed for a Markdown-only fix.

## Open questions
- None
