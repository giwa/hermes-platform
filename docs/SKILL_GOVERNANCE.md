# Skill Governance

## Layers

- `core`: company-standard skills, read-only for Hermes, human PR required.
- `team`: team-standard skills, read-only for Hermes, team-owner review required.
- `learned`: Hermes-written skills, read-write, PR automation enabled.

## Validation

Run:

```bash
mise run validate-skills
```

The validator checks required frontmatter, duplicate IDs, layer/path mismatch,
high-risk reviewers, catalog path existence, and catalog coverage.

## Promotion

1. Review the learned skill PR.
2. Reject any secret, personal data, or unverifiable instruction.
3. Move reusable knowledge from `skills/learned` to `skills/team` or
   `skills/core`.
4. Update `skills/catalog/catalog.yaml`.
5. Run `mise run validate-skills`.
6. Open a human-authored PR for promotion.

## Promotion Helper

Promote a reviewed learned skill to team:

```bash
scripts/promote-skill.sh skills/learned/examples/local-debugging.md team engineering/local-debugging.md
```

After promotion, update `skills/catalog/catalog.yaml` and run:

```bash
mise run validate-skills
```
