# Agent Smoke Test Checklist

Run after installing the new definitions; do not assume the config loader accepted them merely because files exist.

- [ ] Agent loader discovers exactly 12 agents.
- [ ] Commander can list/invoke all 11 specialist IDs.
- [ ] Commander direction is Roguelike (procedural run), not Metroidvania; QA does not playtest (code + headless only).
- [ ] No old IDs remain in Commander routing or task templates unless intentionally aliased.
- [ ] `generate_image` works for Art Director, Character & Animation and Environment & VFX; output file path is visible and accessible.
- [ ] Non-art agents do not invoke image generation for routine code tasks.
- [ ] Each agent can read project brief and write only its designated docs/files.
- [ ] Commander creates a small task with owner, output and acceptance criteria.
- [ ] QA can run one harmless headless check and reports exact result.
- [ ] Build & Release can inspect export presets without starting a public release.
- [ ] Existing project code and original agent backup remain unchanged.

## First art pipeline test
1. Art Director drafts a one-page protagonist brief and provisional art constraints.
2. Commander reviews the brief.
3. Character & Animation generates one concept image only.
4. Art Director reviews silhouette, palette, readability and originality.
5. Manually refine if necessary. Do not generate a full sprite sheet yet.
6. Record the actual image output path and verify it opens.
