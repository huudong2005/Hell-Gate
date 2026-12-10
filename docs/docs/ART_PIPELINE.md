# Hell-Gate Art Production Pipeline

## Asset lifecycle
`BRIEF` → `GENERATED` → `REVIEW` → `REFINEMENT` → `APPROVED` → `INTEGRATED`

`REJECTED` is a terminal review result; a revised attempt receives a new version or iteration record.

## Required asset record
Every asset must have:
- Asset ID and intended in-game use.
- Owner agent and reviewer.
- Art Bible version.
- Prompt and reference inputs (with rights/source notes).
- Generation tool/model/date where available.
- Original generated file and edited/approved output.
- Dimensions, frame layout, transparency, pivot/anchor and import notes where applicable.
- Status and review comments.

## Rules
1. Generate concept/reference first for important characters and major environment sets.
2. Do not generate a large animation sheet before character reference approval.
3. Preserve generated originals; perform cleanup on copies/derived files.
4. Use manual pixel cleanup when AI introduces inconsistent anatomy, edges, palette, frame alignment or unwanted anti-aliasing.
5. Do not infer final pixel dimensions/FPS/tile size until a Godot prototype validates them.
6. QA checks technical usability; Art Director checks visual consistency. Both approvals are required for major production assets.
7. Only `APPROVED` assets may be integrated into production scenes. `INTEGRATED` means they have also been verified in Godot.

## Recommended directory layout
```text
art/
  bible/
  prompts/
  generated/
  characters/<id>/{concept,sprites,animations}/
  environments/<area-id>/
  vfx/<effect-id>/
  approved/
  rejected/
  pipeline/reviews/
```
