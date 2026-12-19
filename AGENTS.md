# Working on yarms

Maintainers · Reviewed December 18, 2026

Start with the [README](README.md) and [contributor guide](CONTRIBUTING.md). Check the worktree, branch, local changes and intended base and head before editing. Leave signing edits, generated files and work in other checkouts alone.

## Find the right context

| Question | Start here |
| --- | --- |
| What works today? | [User guide](docs/User-Guide.md), [progress](docs/MVP-Progress.md) and [testing limitations](docs/Testing.md) |
| Where does a change belong? | [Repository map](docs/Repository-Map.md), [architecture](docs/Architecture.md) and [design language](docs/Design-Language.md) |
| Why was a choice made? | [Implementation walkthroughs](docs/Project-Catchup.md) and the current behavior in the linked guides |
| What could affect users' data? | [Privacy and storage](docs/Data-and-Privacy.md), [sharing](docs/Shortcut-Sharing.md) and [upgrades](docs/Storage-Migration.md) |

## Change and verify

- Keep each change focused on a feature branch. Use synthetic inputs. Never include real workouts, private links, backups, tokens, profiles, device logs or machine-specific paths.
- When delegating, identify the exact revision, owned files and acceptance checks. Reconcile evidence against that revision. A later change may require fresh verification.
- Start with `./scripts/verify-repository.sh`. Use the [check preview](docs/Testing.md#preview-pull-request-checks) to see which additional checks a committed change needs. Add regression coverage when fixing a bug. Keep affected guides current in the same PR.
- For consequential changes, record the decision, rationale, user impact, verification and recovery path in the relevant guide. For storage changes, test upgrade and restore with invented records. Reverting code alone may leave changed data behind.
- Require independent review, resolved blocking feedback, **CI Verify**, **Release Verify** and applicable device evidence before merging. Keep main release-ready. A maintainer decides when to merge. Signing, distribution and [TestFlight](docs/TestFlight.md) are separate actions.
