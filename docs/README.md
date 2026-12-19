# Yarms documentation

[Back to the project](../README.md)

Start with the guide for your task. These pages describe the checked-in app; milestone records describe what was verified at the time of each change.

## Use and install

| Guide | What you will find |
| --- | --- |
| [User guide](User-Guide.md) | Saving, folders, search, playback, notes, deletion, backups, and everyday troubleshooting |
| [Sharing from TikTok](Shortcut-Sharing.md) | Enabling Save to yarms, the pending-link handoff, and optional Shortcut compatibility |
| [Development and setup](Development.md) | Prerequisites, simulator builds, signing, installation, and project regeneration |
| [Release builds and archives](Release.md) | Automated Release checks, versioned archives, signing boundaries, and retained evidence |
| [Private TestFlight release](TestFlight.md) | Paid-team signing, archive upload, beta review, private invitations, and build expiry |
| [Privacy policy](../PRIVACY.md) | Public user-facing policy, also bundled for offline reading in the app |
| [Upgrade from an earlier build](Storage-Migration.md) | Export-before-upgrade steps for the former App Group library |

## Understand and maintain

Use the [maintenance guide](../AGENTS.md) to choose the right reference and [preview the checks](Testing.md#preview-pull-request-checks) for a committed change.

| Guide | What you will find |
| --- | --- |
| [Implementation catch-up](Project-Catchup.md) | Visual learning reference, save/player walkthroughs, design tradeoffs, engineering concepts, Apple procedures, dated baseline and running update log |
| [Repository map](Repository-Map.md) | Source responsibilities, target membership, configuration, and where to make common changes |
| [Architecture](Architecture.md) | Capture and playback diagrams, module boundaries, failure behavior, and terminology |
| [Data and privacy](Data-and-Privacy.md) | Storage locations, schema fields, backup validation and merge rules, network boundaries |
| [Design and assets](Design-and-Assets.md) | App icon, semantic colors, layout/accessibility rules, and documentation graphics |
| [Design language](Design-Language.md) | Adopted cool-pink direction, UI tokens, shared components, copy, and decision rules |
| [Testing and verification](Testing.md) | Test coverage, runnable commands, CI jobs, device checklist, and known limitations |
| [Contributing](../CONTRIBUTING.md) | Branch workflow, review expectations, and keeping docs current |
| [Security policy](../SECURITY.md) | Private vulnerability reporting and supported version |

See [efficiency implementation](Efficiency.md) for resource-saving changes, validation and growth follow-ups.

## Plans and history

- [MVP roadmap](MVP-Roadmap.md): original product scope and delivered follow-ups.
- [MVP progress](MVP-Progress.md): merged PRs and historical review evidence. A past “pending” entry is a point-in-time log, not a current blocker.
- [Implementation plan](Implementation-Plan.md): the active task's checklist; previous plans remain in Git history.
- [Code of Conduct](../CODE_OF_CONDUCT.md) and [license](../LICENSE): community and reuse terms.

## Keep this useful

Update the canonical guide when behavior changes, and link to it from other pages. Keep the README short, put setup commands in Development/Testing, and place schema rules in Data and Privacy. Add new files to the repository map and new guides to this index. Diagrams have adjacent prose so the same information is available in plain Markdown readers.
