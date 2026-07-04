# Hermes Platform

Hermes Platform is an OSS starter for running Hermes Agents with Git-managed
profiles, skills, MCP policies, local Docker, Portainer CE, Pulumi VPS assets,
and learned-skill pull-request automation.

## Quickstart

1. Copy `.env.example` to `.env` locally and fill secrets outside Git.
2. Install tools and dependencies:

   ```bash
   mise run setup
   ```

3. Start Portainer CE:

   ```bash
   mise run portainer-up
   ```

4. Start the local Hermes stack:

   ```bash
   mise run local-up
   ```

5. Validate skills:

   ```bash
   mise run validate-skills
   ```

For operations, VPS onboarding, backup, recovery, firewall, and deletion
procedures, read [docs/OPERATOR_MANUAL.md](docs/OPERATOR_MANUAL.md).

## Skill Layers

- `skills/core`: company-standard skills, mounted read-only.
- `skills/team`: team-standard skills, mounted read-only.
- `skills/learned`: Hermes-written learned skills, mounted read-write.

Learned changes are proposed through GitHub PRs. Humans review before promoting
them to `team` or `core`.

## Main Commands

```bash
mise run help
mise run portainer-up
mise run local-up
mise run local-down
mise run local-restart
mise run lint
mise run format:check
mise run validate-skills
mise run test
mise run test:pulumi
mise run pulumi:preview
mise run compose-config
```

## Security

Never commit `.env`, API keys, personal data, or secrets inside skills,
profiles, or `SOUL.md`. Filesystem write access is limited to learned skills.
