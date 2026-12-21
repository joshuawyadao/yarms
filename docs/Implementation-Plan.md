# Plan

Make the existing yarms checks and maintenance guidance easy to reproduce from a fresh checkout.

## Scope
- In: Contributor and agent guidance, a local verification entry point, change-specific check selection, regression coverage and maintenance decisions.
- Out: Product behavior, signing, data, deployment, release permissions, CI exemptions and unrelated working copies.

## Action items
- [x] Compare required checks with the workflow, scope classifier, existing guides and repository test command.
- [x] Provide a concise agent guide and connect the existing architecture, design, status, recovery and review instructions.
- [x] Add a repeatable way to preview a change's verification scope. Keep the existing conservative fallback and both required checks.
- [x] Exercise documentation, implementation, malformed and missing inputs with temporary data. Check links and run the repository verifier.
- [x] Check repository and Release behavior. Keep the final simulator and hosted results with the PR so each can be matched to the candidate revision.

Local verification covered 63 host tests, including seven preview cases, and 124 local links in the affected guides. The unsigned Release check passed on the unchanged application sources. Device behavior, signing and publishing are outside this change.

The [previous implementation record](https://github.com/joshuawyadao/yarms/blob/f2b13eaca18311587bf4dc5d00b9c404dc37583b/docs/Implementation-Plan.md) retains the product changes, test history and device follow-up.

## Open questions
- None.
