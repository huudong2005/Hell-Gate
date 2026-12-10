# AI Agent Workflow

## Ownership
- Commander: task owner assignment, scope, acceptance.
- Architecture: technical design and migration recommendations.
- Game Design: mechanics/world specs.
- Gameplay: player/combat/enemy/boss implementation.
- Game Systems: persistence/progression/inventory/checkpoints.
- Game UI: in-game UI scenes and UX.
- Art Director: Art Bible, visual review, prompt standards.
- Character & Animation: character/enemy/boss visual assets and animation sheets.
- Environment & VFX: tilesets, backgrounds, props and effects.
- QA: independent verification and bug reports (code + headless only, no playtesting).
- Copywriter: story bible, dialogue, item descriptions, in-game text (Vietnamese).
- Build & Release: Windows packaging after QA approval.

## Task contract
Every delegated task must include: purpose, context, inputs, allowed files, outputs, acceptance criteria, dependencies, owner and test instructions.

## Concurrency rules
1. One writer per file at a time.
2. Parallelize only tasks with disjoint file ownership.
3. Commander coordinates; specialist agents do not spawn additional agents.
4. Do not run broad refactors and feature implementation concurrently.
5. Keep generated art separate from approved production art.

## Review gates
- Design gate: spec approved before implementation.
- Art gate: concept/reference approved before sprite-sheet batch generation.
- Asset gate: QA and Art Director approve before production integration.
- Code gate: tests and QA report before release packaging.

## Agent report format
- Summary
- Files read
- Files created/modified
- Commands/tests run and exact results
- Assumptions and `[CẦN XÁC MINH]` items
- Risks/blockers
- Handoff request
