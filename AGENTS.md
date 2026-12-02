# Project workflow

[MASTER_SPEC.md](MASTER_SPEC.md) is the sole authoritative specification. Read [PROGRESS.md](PROGRESS.md) and resume the highest-priority unfinished acceptance gate. Preserve user work and keep the build playable once it exists.

Keep simulation separate from presentation and data. Test state transitions with known outcomes, use only visible information in policy decisions, record verification in [VALIDATION.md](VALIDATION.md), and get an independent review of substantial changes. Use one or two bounded workers when they can make useful progress. Keep original or licensed assets and record their provenance. Checkpoint verified changes locally in Git.
