# Hermes Platform OSS Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the Hermes Platform OSS starter so local Docker, Portainer CE, Skill governance, learned-skill PR automation, CI, VPS deployment assets, monitoring, backup, and docs match `Hermes_Platform_OSS_Design.md`.

**Architecture:** Git is the source of truth. Hermes mounts `skills/core` and `skills/team` read-only, writes only to `skills/learned`, and a separate `skill-pr-bot` turns learned-skill diffs into GitHub PRs. Docker Compose is the local and VPS runtime contract, with Portainer CE as the control plane rather than a runtime dependency.

**Tech Stack:** mise, uv, ruff, black, taplo, typos, actionlint, zizmor, shellcheck, shfmt, yamlfmt, yamllint, hadolint, gitleaks, trivy, syft, cosign, Pulumi, TypeScript, pnpm, zod, vitest, Bash, Docker Compose, Portainer CE, latest stable Python, PyYAML, pytest, GitHub CLI, GitHub Actions, Uptime Kuma, Loki, Grafana, Renovate, SLSA provenance.

## Global Constraints

- Source spec: `Hermes_Platform_OSS_Design.md`.
- Local shell commands in this repository must be prefixed with `rtk`; do not put `rtk` inside repository scripts, Dockerfiles, or GitHub Actions.
- Tool versions and repository task execution must be managed by `mise.toml`.
- Human and agent execution must use `mise run <task>` for repository workflows.
- Do not create `Makefile`; `mise.toml` is the only task runner.
- Do not create `infra/terraform`; infrastructure code must live under `infra/pulumi`.
- Use Pulumi instead of Terraform for VPS/cloud infrastructure.
- Pulumi programs must use TypeScript on the Node.js runtime, with dependencies managed by pnpm and tools launched through mise tasks.
- Every tool and language runtime declared in `mise.toml` must use `latest` unless a tool cannot safely support it.
- Python dependencies must be declared in `pyproject.toml` and executed through `uv run`, with `uv` installed by mise.
- Python must target the latest stable Python available at implementation time; as of July 4, 2026 that is Python 3.14.x.
- Python formatting and linting must use `ruff` and `black`.
- TOML must be formatted and linted with `taplo`.
- Markdown, docs, skills, and source text must be checked with `typos`.
- GitHub Actions must be checked with `actionlint` and security-scanned with `zizmor`.
- Bash scripts must be linted with `shellcheck` and format-checked with `shfmt`.
- YAML must be format-checked with `yamlfmt` and linted with `yamllint`.
- Dockerfiles must be linted with `hadolint`.
- Repository content must be secret-scanned with `gitleaks`.
- Docker image tags for starter/runtime tools should use `latest` in MVP; add digest pinning only as a later release-hardening task.
- Do not use raw `python3 -m pip install` in local instructions or CI.
- Do not create or commit `.env`.
- Create `.env.example` with `OPENAI_API_KEY=`, `ANTHROPIC_API_KEY=`, `GH_TOKEN=`, `SLACK_BOT_TOKEN=`, and `HERMES_PROFILE=cto`.
- `skills/core` and `skills/team` must be mounted read-only in every Hermes runtime compose file.
- `skills/learned` must be writable by Hermes and must be the only skill write path for filesystem MCP policy.
- Learned skills can be changed by Hermes, but learned changes become standard only after GitHub PR review and promotion.
- `skills/core` and `skills/team` cannot be modified by Hermes.
- `risk: high` skills require `reviewers`.
- GitHub token permissions documented for `skill-pr-bot`: `contents: write` and `pull_requests: write`.
- Hermes image is not final; local runtime may use an explicit `HERMES_STUB_MODE=true` that keeps the container healthy until a real `hermes` binary is supplied.
- VPS management scope is exactly two adapter modes: Provider API present means `providerApi` with a Pulumi provider adapter; Provider API absent but SSH present means `sshBootstrap` with `@pulumi/command`.
- Do not create a third VPS path for manual inventory management, browser-only control panels, Pulumi dynamic providers, or Terraform.
- Every task ends with a commit boundary; stage only files listed in that task.

---

## Agent Goal Boundaries

- **Goal A: MVP local starter**: Complete Tasks 1 through 7. This satisfies local Docker, Portainer CE, Skill layers, validator, PR bot, basic CI, and local docs.
- **Goal B: VPS, Pulumi, and operations assets**: Complete Tasks 8 through 10 after Goal A is green. This adds Pulumi infrastructure scaffolding, Portainer Agent, stack files, monitoring, backup, restore, and skill promotion helpers.
- **Goal C: Final release check**: Complete Task 11 after Goal A and Goal B. This verifies the whole design and prepares a release-ready PR.
- **Goal D: Release hardening**: Complete Task 12 only after Goal C is green. This adds image vulnerability scanning, SBOM generation, signing, provenance, Renovate automation, and digest pinning.

Do not set a single agent goal for all tasks unless the worker can run Docker, GitHub CLI, and GitHub Actions validation locally. Splitting by the goals above keeps failures attributable.
When setting a Goal B implementation goal, choose exactly one VPS adapter target before starting Task 8: `providerApi` requires a named Provider API target and Pulumi provider package; `sshBootstrap` requires `sshHost`, `sshUser`, and `sshPrivateKeyPath`. If neither condition is true, Goal B is blocked rather than expanded into a third adapter path.

## Tooling Consolidation Proposals

Adopt now:

- `mise`: repository tool-version and task-runner authority.
- `uv`: Python dependency sync and Python command execution through `uv run`.
- `ruff`: Python linting and safe auto-fixes.
- `black`: Python formatting.
- `taplo`: TOML format and lint for `mise.toml` and `pyproject.toml`.
- `typos`: low-noise typo checks for docs, skills, scripts, and config.
- `actionlint`: GitHub Actions workflow lint.
- `zizmor`: GitHub Actions workflow security static analysis.
- `shellcheck`: Bash lint for runtime and operations scripts.
- `shfmt`: Bash format check.
- `yamlfmt`: YAML formatting for Compose, profile, MCP, catalog, and workflow files.
- `yamllint`: YAML lint through `uv`.
- `hadolint`: Dockerfile lint.
- `gitleaks`: repository secret scan.
- `Docker`: system/runtime dependency called from mise tasks.
- `Pulumi`: TypeScript infrastructure as code for VPS/cloud provisioning.
- `pnpm`: package manager for Pulumi TypeScript dependencies.
- `@pulumi/pulumi`: Pulumi core SDK for infrastructure exports and future provider resources.
- `@pulumi/command`: SSH bootstrap adapter for VPS targets that expose SSH but do not expose a usable provider API.
- `zod`: runtime validation for Pulumi stack configuration.
- `vitest`: fast unit tests for Pulumi helper functions.
- `tsx`: modern TypeScript execution for future Pulumi support scripts.
- `prettier`: formatting for TypeScript, JSON, and YAML-adjacent frontend/tooling files when needed.
- `GitHub Actions`: call `jdx/mise-action@v2`, then run the same `mise run ...` tasks used locally.

Add in Goal D after Goal C is green:

- `trivy = "latest"`: scan built container images before release.
- `syft = "latest"`: generate SBOMs for built images and repo artifacts.
- `cosign = "latest"`: sign release images and attach attestations.
- `slsa-github-generator`: generate SLSA provenance for release artifacts through GitHub Actions.
- `renovate`: update `uv.lock`, GitHub Actions, Docker images, and mise-managed tools through reviewed PRs.
- `dotenv-linter = "latest"`: validate `.env.example` naming and duplicate keys.
- Pulumi provider adapters: add exactly one focused provider package when the target has a Provider API and an official or maintained Pulumi provider.
- Pulumi command SSH bootstrap adapter: use `@pulumi/command` when the target has no Provider API but does expose SSH.
- Docker image digest pinning: replace MVP `latest` image tags with reviewed immutable digests before an OSS release.

Do not add Goal D release hardening to Goal A unless the user explicitly expands scope. Keep Goal A focused on a runnable starter with strong local and CI static checks.

## File Structure

- `README.md`: quickstart, local commands, runtime overview, security warning.
- `LICENSE`: OSS license text.
- `.gitignore`: excludes `.env`, local caches, backup archives, and generated runtime state.
- `.env.example`: documented environment variables only.
- `mise.toml`: source of truth for tool versions and repository tasks.
- `pyproject.toml`: Python package metadata, ruff config, black config, and dev dependencies consumed by `uv`.
- `uv.lock`: generated by `uv lock --upgrade` to capture the latest resolved dependency set at implementation time.
- `.typos.toml`: typo-check allowlist for project-specific terms.
- `.yamlfmt.yml`: YAML formatter configuration.
- `.yamllint.yml`: YAML lint configuration.
- `.gitleaks.toml`: secret scanning allowlist and defaults.
- `renovate.json`: release-hardening dependency update policy.
- `apps/hermes/Dockerfile`: local Hermes container image.
- `apps/hermes/entrypoint.sh`: initializes Hermes home, symlinks skill layers, copies selected profile, starts Hermes or stub mode.
- `apps/hermes/healthcheck.sh`: verifies symlinks and learned writeability.
- `apps/skill-pr-bot/Dockerfile`: Git/GitHub CLI runtime for learned-skill PR automation.
- `apps/skill-pr-bot/main.sh`: one-shot or looped learned-skill PR bot.
- `apps/skill-pr-bot/pr_body_template.md`: PR body contract.
- `runtime/local/docker-compose.yml`: local Hermes and skill-pr-bot stack.
- `runtime/local/portainer-compose.yml`: local Portainer CE.
- `runtime/vps/docker-compose.yml`: VPS Hermes stack.
- `runtime/vps/portainer-agent-compose.yml`: VPS Portainer Agent.
- `runtime/stacks/hermes-stack.yml`: Portainer Git stack file for Hermes.
- `runtime/stacks/monitoring-stack.yml`: monitoring stack file.
- `runtime/stacks/portainer-stack.yml`: Portainer server stack file.
- `runtime/monitoring/uptime-kuma-compose.yml`: MVP monitoring.
- `runtime/monitoring/loki-grafana-compose.yml`: v0.2 log dashboard stack.
- `skills/core/**/*.md`: protected company-standard skills.
- `skills/team/**/*.md`: protected team-standard skills.
- `skills/learned/**/*.md`: writable learned skills.
- `skills/catalog/catalog.yaml`: source-of-truth skill catalog.
- `skills/catalog/schema.json`: JSON schema for catalog structure.
- `profiles/<profile>/SOUL.md`: profile personality and operating rules.
- `profiles/<profile>/config.yaml`: skill paths and permission model.
- `profiles/<profile>/cron.yaml`: scheduled jobs.
- `profiles/<profile>/mcp.yaml`: MCP server exposure per profile.
- `mcp/servers.yaml`: repo-level MCP server definitions.
- `mcp/policies.yaml`: write-deny and write-allow paths.
- `scripts/validate-skills.py`: frontmatter and catalog validator.
- `scripts/sync-learned-skills.sh`: local learned-skill sync helper.
- `scripts/create-learned-pr.sh`: manual PR bot entrypoint.
- `scripts/promote-skill.sh`: reviewed learned-to-team/core promotion helper.
- `scripts/backup.sh`: tar backup for learned skills and runtime data.
- `scripts/restore.sh`: restore a backup tarball.
- `docs/ARCHITECTURE.md`: architecture and data/control flow.
- `docs/LOCAL_SETUP.md`: local operator setup.
- `docs/VPS_SETUP.md`: VPS setup.
- `docs/PORTAINER.md`: Portainer stack management.
- `docs/SKILL_GOVERNANCE.md`: skill layers, validation, promotion.
- `docs/SECURITY.md`: secrets, token scopes, MCP write policy.
- `docs/OPERATIONS.md`: backup, restore, monitoring, incident actions.
- `docs/PULUMI.md`: Pulumi stack setup, config, preview, and provider adapter policy.
- `infra/pulumi/Pulumi.yaml`: Pulumi project definition using the Node.js runtime.
- `infra/pulumi/package.json`: Pulumi TypeScript dependencies and scripts.
- `infra/pulumi/pnpm-lock.yaml`: generated pnpm lockfile.
- `infra/pulumi/tsconfig.json`: TypeScript compiler options.
- `infra/pulumi/src/config.ts`: zod-validated stack configuration.
- `infra/pulumi/src/cloud-init.ts`: cloud-init generation for Docker, Portainer Agent, and Hermes repo bootstrap.
- `infra/pulumi/src/adapters/types.ts`: shared contract for the two supported VPS adapter modes.
- `infra/pulumi/src/adapters/provider-api.ts`: Provider API adapter boundary for targets managed through a Pulumi provider package.
- `infra/pulumi/src/adapters/ssh-bootstrap.ts`: SSH bootstrap adapter using `@pulumi/command`.
- `infra/pulumi/src/index.ts`: Pulumi adapter dispatch and stack exports.
- `infra/pulumi/test/cloud-init.test.ts`: vitest coverage for generated cloud-init.
- `infra/pulumi/test/adapters.test.ts`: vitest coverage for supported adapter selection.
- `.github/workflows/ci.yml`: shell/YAML/compose checks.
- `.github/workflows/validate-skills.yml`: skill validator CI.
- `.github/workflows/build-images.yml`: Docker image build CI.
- `.github/workflows/release.yml`: release artifact checks.
- `.github/workflows/learned-pr-check.yml`: learned PR validation.
- `.github/workflows/release-hardening.yml`: Goal D release scan, SBOM, signing, and provenance workflow.

---

### Task 1: Repository Skeleton And Mise Entrypoints

**Files:**
- Create: `.gitignore`
- Create: `.env.example`
- Create: `LICENSE`
- Create: `mise.toml`
- Create: `pyproject.toml`
- Create: `.typos.toml`
- Create: `.yamlfmt.yml`
- Create: `.yamllint.yml`
- Create: `.gitleaks.toml`
- Generate: `uv.lock`
- Modify: `README.md`
- Create directories: `apps/hermes`, `apps/skill-pr-bot`, `runtime/local`, `runtime/vps`, `runtime/stacks`, `runtime/monitoring`, `skills/core`, `skills/team`, `skills/learned`, `skills/catalog`, `profiles/cto`, `profiles/cs`, `profiles/ec`, `profiles/analytics`, `profiles/marketing`, `mcp`, `docs`, `scripts`, `.github/workflows`, `tests`

**Interfaces:**
- Produces: mise tasks `help`, `doctor`, `setup`, `lock`, `lint`, `lint:python`, `lint:infra`, `lint:toml`, `lint:text`, `lint:actions`, `lint:shell`, `lint:yaml`, `lint:docker`, `lint:secrets`, `format`, `format:check`, `format:python`, `format:infra`, `format:toml`, `format:shell`, `format:yaml`, `portainer-up`, `portainer-down`, `portainer-smoke`, `local-up`, `local-down`, `local-restart`, `local-smoke`, `portainer-agent-up`, `portainer-agent-down`, `monitoring:uptime-up`, `monitoring:logs-up`, `validate-skills`, `test`, `test:skills`, `test:profiles`, `test:entrypoint`, `test:skill-pr-bot`, `test:ops`, `test:pulumi`, `pulumi:login-local`, `pulumi:preview`, `pulumi:up`, `pulumi:stack-init`, `compose-config`, `build:hermes`, `build:skill-pr-bot`, `create-pr`, `backup`, `restore`, `release:scan`, `release:sbom`, and `ci`.
- Produces: environment contract consumed by Docker Compose and `skill-pr-bot`.

- [ ] **Step 1: Run the pre-check and confirm skeleton is missing**

Run:

```bash
rtk test ! -f Makefile
rtk test -f mise.toml
rtk test -f pyproject.toml
rtk test -f .env.example
```

Expected: `test ! -f Makefile` passes because Makefile is intentionally not used; the remaining file checks fail before this task because the mise and environment files do not exist.

- [ ] **Step 2: Create directories**

Run:

```bash
rtk mkdir -p apps/hermes apps/skill-pr-bot runtime/local runtime/vps runtime/stacks runtime/monitoring skills/core skills/team skills/learned skills/catalog profiles/cto profiles/cs profiles/ec profiles/analytics profiles/marketing mcp docs scripts .github/workflows tests
```

Expected: command exits `0`.

- [ ] **Step 3: Write skeleton files**

Use these exact contents.

`.gitignore`:

```gitignore
.env
.env.*
!.env.example
__pycache__/
.pytest_cache/
.ruff_cache/
.mypy_cache/
.venv/
.DS_Store
infra/pulumi/Pulumi.*.yaml
!infra/pulumi/Pulumi.yaml
*.pyc
*.pyo
*.tar
*.tar.gz
*.tgz
backups/
dist/
runtime-data/
portainer_data/
hermes_home/
hermes_data/
```

`.env.example`:

```env
OPENAI_API_KEY=
ANTHROPIC_API_KEY=
GH_TOKEN=
SLACK_BOT_TOKEN=
HERMES_PROFILE=cto
GIT_AUTHOR_NAME=Hermes Skill Bot
GIT_AUTHOR_EMAIL=hermes-skill-bot@example.com
PR_BASE_BRANCH=main
CHECK_INTERVAL_SECONDS=1800
LEARNED_SKILLS_PATH=skills/learned
HERMES_STUB_MODE=true
```

`LICENSE`:

```text
MIT License

Copyright (c) 2026 Hermes Platform Contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

`README.md`:

```markdown
# Hermes Platform

Hermes Platform is an OSS starter for running Hermes Agents with Git-managed
profiles, skills, MCP policies, local Docker, Portainer CE, and learned-skill
pull-request automation.

## Quickstart

1. Copy `.env.example` to `.env` locally and fill secrets outside Git.
2. Install tools and Python dependencies:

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

## Skill Layers

- `skills/core`: company-standard skills, mounted read-only.
- `skills/team`: team-standard skills, mounted read-only.
- `skills/learned`: Hermes-written learned skills, mounted read-write.

Learned changes are proposed through GitHub PRs. Humans review before promoting
them to `team` or `core`.

## Security

Never commit `.env`, API keys, personal data, or secrets inside skills,
profiles, or `SOUL.md`. Filesystem write access is limited to learned skills.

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
```

`mise.toml`:

```toml
min_version = "2026.7.0"

[tools]
python = "latest"
node = "latest"
pnpm = "latest"
pulumi = "latest"
uv = "latest"
ruff = "latest"
"pipx:psf/black" = "latest"
taplo = "latest"
typos = "latest"
actionlint = "latest"
zizmor = "latest"
shellcheck = "latest"
shfmt = "latest"
yamlfmt = "latest"
hadolint = "latest"
gitleaks = "latest"
trivy = "latest"
syft = "latest"
cosign = "latest"

[settings]
python.uv_venv_auto = "create|source"

[tasks.help]
description = "Show Hermes Platform tasks"
run = '''
mise tasks
'''

[tasks.doctor]
description = "Print active tool versions"
run = '''
mise --version
python --version
node --version
pnpm --version
pulumi version
uv --version
ruff --version
black --version
taplo --version
typos --version
actionlint --version
zizmor --version
shellcheck --version
shfmt --version
yamlfmt --version
hadolint --version
gitleaks version
docker --version
docker compose version
'''

[tasks.setup]
description = "Install Python and Pulumi dependencies"
run = '''
uv sync
if [ -f infra/pulumi/package.json ]; then
  pnpm --dir infra/pulumi install
fi
'''

[tasks.lock]
description = "Resolve latest Python dependencies into uv.lock"
run = "uv lock --upgrade"

[tasks.lint]
description = "Run all MVP static checks"
depends = ["lint:python", "lint:infra", "lint:toml", "lint:text", "lint:actions", "lint:shell", "lint:yaml", "lint:docker", "lint:secrets"]
run = "echo 'Static checks passed.'"

[tasks.lint:python]
description = "Run Python lint and formatting checks"
depends = ["setup"]
run = '''
ruff check .
black --check .
'''

[tasks.lint:infra]
description = "Run Pulumi TypeScript typecheck and lint checks"
depends = ["setup"]
run = '''
if [ -f infra/pulumi/package.json ]; then
  pnpm --dir infra/pulumi run typecheck
  pnpm --dir infra/pulumi run format:check
else
  echo "No Pulumi project yet."
fi
'''

[tasks.lint:toml]
description = "Lint TOML files"
run = "taplo check mise.toml pyproject.toml"

[tasks.lint:text]
description = "Check docs, skills, scripts, and config for common typos"
run = "typos"

[tasks.lint:actions]
description = "Lint and security-scan GitHub Actions workflows"
run = '''
files="$(find .github/workflows -type f \( -name "*.yml" -o -name "*.yaml" \) 2>/dev/null || true)"
if [ -n "$files" ]; then
  actionlint
  zizmor .github/workflows
else
  echo "No GitHub Actions workflows yet."
fi
'''

[tasks.lint:shell]
description = "Lint and format-check shell scripts"
run = '''
files="$(find apps scripts tests -type f -name "*.sh" 2>/dev/null || true)"
if [ -n "$files" ]; then
  shellcheck $files
  shfmt -d $files
else
  echo "No shell scripts yet."
fi
'''

[tasks.lint:yaml]
description = "Format-check and lint YAML files"
depends = ["setup"]
run = '''
files="$(find runtime profiles mcp skills .github -type f \( -name "*.yml" -o -name "*.yaml" \) 2>/dev/null || true)"
if [ -n "$files" ]; then
  yamlfmt -lint $files
  uv run yamllint $files
else
  echo "No YAML files yet."
fi
'''

[tasks.lint:docker]
description = "Lint Dockerfiles"
run = '''
files="$(find apps -type f -name Dockerfile 2>/dev/null || true)"
if [ -n "$files" ]; then
  hadolint $files
else
  echo "No Dockerfiles yet."
fi
'''

[tasks.lint:secrets]
description = "Scan repository content for committed secrets"
run = "gitleaks detect --source . --no-git --redact --verbose"

[tasks.format]
description = "Apply safe formatting"
depends = ["format:python", "format:infra", "format:toml", "format:shell", "format:yaml"]
run = "echo 'Formatting complete.'"

[tasks.format:python]
description = "Apply Python lint fixes and formatting"
depends = ["setup"]
run = '''
ruff check . --fix
black .
'''

[tasks.format:infra]
description = "Format Pulumi TypeScript project"
depends = ["setup"]
run = '''
if [ -f infra/pulumi/package.json ]; then
  pnpm --dir infra/pulumi run format
else
  echo "No Pulumi project yet."
fi
'''

[tasks.format:check]
description = "Check formatting across supported file types"
depends = ["lint:python", "lint:infra", "lint:toml", "lint:shell", "lint:yaml"]
run = "echo 'Formatting checks passed.'"

[tasks.format:toml]
description = "Format TOML files"
run = "taplo format mise.toml pyproject.toml"

[tasks.format:shell]
description = "Format shell scripts"
run = '''
files="$(find apps scripts tests -type f -name "*.sh" 2>/dev/null || true)"
if [ -n "$files" ]; then
  shfmt -w $files
else
  echo "No shell scripts yet."
fi
'''

[tasks.format:yaml]
description = "Format YAML files"
run = '''
files="$(find runtime profiles mcp skills .github -type f \( -name "*.yml" -o -name "*.yaml" \) 2>/dev/null || true)"
if [ -n "$files" ]; then
  yamlfmt $files
else
  echo "No YAML files yet."
fi
'''

[tasks.portainer-up]
description = "Start local Portainer CE"
run = "docker compose -f runtime/local/portainer-compose.yml up -d"

[tasks.portainer-down]
description = "Stop local Portainer CE"
run = "docker compose -f runtime/local/portainer-compose.yml down"

[tasks.portainer-smoke]
description = "Start, inspect, and stop local Portainer CE"
run = '''
docker compose -f runtime/local/portainer-compose.yml up -d
docker compose -f runtime/local/portainer-compose.yml ps
docker compose -f runtime/local/portainer-compose.yml down
'''

[tasks.local-up]
description = "Start local Hermes stack"
run = "docker compose -f runtime/local/docker-compose.yml up -d --build"

[tasks.local-down]
description = "Stop local Hermes stack"
run = "docker compose -f runtime/local/docker-compose.yml down"

[tasks.local-restart]
description = "Restart local Hermes service"
run = "docker compose -f runtime/local/docker-compose.yml restart hermes"

[tasks.local-smoke]
description = "Start, inspect, and stop local Hermes stack"
run = '''
cp .env.example .env.local-test
cleanup() {
  docker compose --env-file .env.local-test -f runtime/local/docker-compose.yml down
  rm -f .env.local-test
}
trap cleanup EXIT
HERMES_PROFILE=cto HERMES_STUB_MODE=true docker compose --env-file .env.local-test -f runtime/local/docker-compose.yml up -d --build
docker compose --env-file .env.local-test -f runtime/local/docker-compose.yml ps
docker compose --env-file .env.local-test -f runtime/local/docker-compose.yml exec -T hermes test -w /home/hermes/.hermes/skills/learned
docker compose --env-file .env.local-test -f runtime/local/docker-compose.yml exec -T hermes test -L /home/hermes/.hermes/skills/core
docker compose --env-file .env.local-test -f runtime/local/docker-compose.yml exec -T hermes test -L /home/hermes/.hermes/skills/team
'''

[tasks.portainer-agent-up]
description = "Start VPS Portainer Agent"
run = "docker compose -f runtime/vps/portainer-agent-compose.yml up -d"

[tasks.portainer-agent-down]
description = "Stop VPS Portainer Agent"
run = "docker compose -f runtime/vps/portainer-agent-compose.yml down"

[tasks.monitoring:uptime-up]
description = "Start MVP Uptime Kuma monitoring"
run = "docker compose -f runtime/monitoring/uptime-kuma-compose.yml up -d"

[tasks.monitoring:logs-up]
description = "Start Loki and Grafana monitoring"
run = "docker compose -f runtime/monitoring/loki-grafana-compose.yml up -d"

[tasks.validate-skills]
description = "Validate skill frontmatter and catalog"
depends = ["setup"]
run = "uv run python scripts/validate-skills.py"

[tasks.test]
description = "Run all tests"
depends = ["setup"]
run = "uv run pytest -q"

[tasks.test:skills]
description = "Run skill validator tests"
depends = ["setup"]
run = "uv run pytest tests/test_validate_skills.py -q"

[tasks.test:profiles]
description = "Run profile contract tests"
depends = ["setup"]
run = "uv run pytest tests/test_profiles.py -q"

[tasks.test:entrypoint]
description = "Run Hermes entrypoint shell test"
run = "bash tests/test_hermes_entrypoint.sh"

[tasks.test:skill-pr-bot]
description = "Run learned-skill PR bot shell test"
run = "bash tests/test_skill_pr_bot.sh"

[tasks.test:ops]
description = "Run operations script shell test"
run = "bash tests/test_operations_scripts.sh"

[tasks.test:pulumi]
description = "Run Pulumi TypeScript unit tests"
depends = ["setup"]
run = '''
if [ -f infra/pulumi/package.json ]; then
  pnpm --dir infra/pulumi test
else
  echo "No Pulumi project yet."
fi
'''

[tasks.pulumi:login-local]
description = "Use local Pulumi state for OSS starter development"
run = "pulumi login --local"

[tasks.pulumi:preview]
description = "Preview the selected Pulumi stack"
depends = ["setup"]
run = '''
pulumi login --local
stack="${STACK:-dev}"
pulumi -C infra/pulumi stack select "$stack" || pulumi -C infra/pulumi stack init "$stack"
pulumi -C infra/pulumi preview
'''

[tasks.pulumi:up]
description = "Apply the selected Pulumi stack"
depends = ["setup"]
run = '''
pulumi login --local
stack="${STACK:-dev}"
pulumi -C infra/pulumi stack select "$stack" || pulumi -C infra/pulumi stack init "$stack"
pulumi -C infra/pulumi up
'''

[tasks.pulumi:stack-init]
description = "Initialize a local Pulumi stack; pass STACK=name"
depends = ["setup"]
run = '''
pulumi login --local
test -n "$STACK"
pulumi -C infra/pulumi stack init "$STACK"
'''

[tasks.compose-config]
description = "Validate available Docker Compose files"
run = '''
for file in \
  runtime/local/portainer-compose.yml \
  runtime/local/docker-compose.yml \
  runtime/vps/docker-compose.yml \
  runtime/vps/portainer-agent-compose.yml \
  runtime/stacks/hermes-stack.yml \
  runtime/stacks/portainer-stack.yml \
  runtime/stacks/monitoring-stack.yml \
  runtime/monitoring/uptime-kuma-compose.yml \
  runtime/monitoring/loki-grafana-compose.yml
do
  if [ -f "$file" ]; then
    echo "Checking $file"
    docker compose -f "$file" config >/dev/null
  fi
done
'''

[tasks.build:hermes]
description = "Build Hermes container image"
run = "docker build -t hermes-platform/hermes:test apps/hermes"

[tasks.build:skill-pr-bot]
description = "Build learned-skill PR bot image"
run = "docker build -t hermes-platform/skill-pr-bot:test apps/skill-pr-bot"

[tasks.release:scan]
description = "Run release vulnerability scans"
depends = ["build:hermes", "build:skill-pr-bot"]
run = '''
trivy image hermes-platform/hermes:test
trivy image hermes-platform/skill-pr-bot:test
trivy fs .
'''

[tasks.release:sbom]
description = "Generate SBOMs for built images"
depends = ["build:hermes", "build:skill-pr-bot"]
run = '''
mkdir -p dist/sbom
syft hermes-platform/hermes:test -o spdx-json=dist/sbom/hermes.spdx.json
syft hermes-platform/skill-pr-bot:test -o spdx-json=dist/sbom/skill-pr-bot.spdx.json
'''

[tasks.create-pr]
description = "Run learned-skill PR bot once"
run = "RUN_ONCE=true bash scripts/create-learned-pr.sh"

[tasks.backup]
description = "Create runtime backup archive"
run = "bash scripts/backup.sh"

[tasks.restore]
description = "Restore runtime backup archive; pass BACKUP_FILE=path"
run = 'test -n "$BACKUP_FILE" && bash scripts/restore.sh "$BACKUP_FILE"'

[tasks.ci]
description = "Run local CI checks"
depends = ["doctor", "lint", "test", "test:pulumi", "validate-skills", "compose-config", "build:hermes", "build:skill-pr-bot"]
run = "echo 'Hermes Platform CI checks passed.'"
```

`pyproject.toml`:

```toml
[project]
name = "hermes-platform"
version = "0.1.0"
requires-python = ">=3.14"
dependencies = []

[dependency-groups]
dev = [
  "pytest",
  "PyYAML",
  "yamllint",
]

[tool.ruff]
line-length = 100
target-version = "py314"

[tool.ruff.lint]
select = ["E", "F", "I", "UP", "B"]

[tool.black]
line-length = 100
target-version = ["py314"]
```

`.typos.toml`:

```toml
[default]
extend-ignore-re = [
  "GH_TOKEN",
  "OPENAI_API_KEY",
  "ANTHROPIC_API_KEY",
  "SLACK_BOT_TOKEN",
]

[default.extend-words]
Hermes = "Hermes"
Portainer = "Portainer"
MCP = "MCP"
```

`.yamlfmt.yml`:

```yaml
formatter:
  type: basic
  include_document_start: false
  retain_line_breaks: true
  max_line_length: 120
```

`.yamllint.yml`:

```yaml
extends: default

rules:
  document-start: disable
  line-length:
    max: 120
    level: warning
  truthy: disable
```

`.gitleaks.toml`:

```toml
title = "Hermes Platform gitleaks config"

[allowlist]
description = "Allow empty keys in the committed environment example"
paths = [
  '''^\.env\.example$''',
]
regexes = [
  '''^[A-Z0-9_]+=$''',
]
```

- [ ] **Step 4: Verify skeleton**

Run:

```bash
rtk mise run help
rtk mise run lock
rtk mise run setup
rtk mise run lint
rtk mise run format:check
rtk test -f uv.lock
rtk test -f .env.example
rtk test -f .typos.toml
rtk test -f .yamlfmt.yml
rtk test -f .yamllint.yml
rtk test -f .gitleaks.toml
rtk test ! -f .env
rtk git check-ignore .env
```

Expected: `mise run help` prints tasks, `mise run lock` creates `uv.lock` with latest compatible Python dependencies, `mise run setup` creates a uv-managed environment, `mise run lint` and `mise run format:check` pass, tool config files exist, `.env.example` exists, `.env` does not exist, and `.env` is ignored.

- [ ] **Step 5: Commit**

Run:

```bash
rtk git add .gitignore .env.example .typos.toml .yamlfmt.yml .yamllint.yml .gitleaks.toml LICENSE README.md mise.toml pyproject.toml uv.lock apps runtime skills profiles mcp docs scripts .github tests
rtk git commit -m "chore: add Hermes platform skeleton"
```

Expected: one commit containing only skeleton files and directories.

---

### Task 2: Skill Governance Samples, Catalog, And Validator

**Files:**
- Create: `skills/core/security/secrets-handling.md`
- Create: `skills/team/engineering/pr-quality.md`
- Create: `skills/learned/examples/local-debugging.md`
- Create: `skills/catalog/catalog.yaml`
- Create: `skills/catalog/schema.json`
- Create: `scripts/validate-skills.py`
- Create: `tests/test_validate_skills.py`

**Interfaces:**
- Consumes: Task 1 directories.
- Produces: CLI `uv run python scripts/validate-skills.py [--root PATH]`.
- Produces: repository task `mise run validate-skills`.
- Produces: pytest coverage for valid skills, invalid frontmatter, duplicate IDs, high-risk reviewer checks, catalog missing paths, and layer/path mismatch.

- [ ] **Step 1: Write the failing validator tests**

Create `tests/test_validate_skills.py`:

```python
from pathlib import Path

from scripts.validate_skills import validate_repository


def write_skill(root: Path, relative_path: str, frontmatter: str) -> None:
    path = root / relative_path
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(f"---\n{frontmatter}---\n\n# Purpose\n\nTest skill.\n", encoding="utf-8")


def write_catalog(root: Path, body: str) -> None:
    catalog = root / "skills" / "catalog" / "catalog.yaml"
    catalog.parent.mkdir(parents=True, exist_ok=True)
    catalog.write_text(body, encoding="utf-8")


def valid_frontmatter(skill_id: str, layer: str, risk: str = "low", reviewers: str = "") -> str:
    return f"""id: {skill_id}
title: {skill_id}
version: 0.1.0
layer: {layer}
owner: ai-platform
tags:
  - test
risk: {risk}
status: active
{reviewers}"""


def test_valid_repository_passes(tmp_path: Path) -> None:
    write_skill(tmp_path, "skills/core/security/secrets-handling.md", valid_frontmatter("secrets-handling", "core"))
    write_catalog(
        tmp_path,
        """skills:
  - id: secrets-handling
    path: skills/core/security/secrets-handling.md
    layer: core
    version: 0.1.0
    owner: ai-platform
    risk: low
    depends_on: []
    profiles:
      - cto
""",
    )

    assert validate_repository(tmp_path) == []


def test_missing_required_frontmatter_fails(tmp_path: Path) -> None:
    write_skill(
        tmp_path,
        "skills/core/security/broken.md",
        """id: broken
title: Broken
version: 0.1.0
layer: core
owner: ai-platform
risk: low
status: active
""",
    )
    write_catalog(tmp_path, "skills: []\n")

    errors = validate_repository(tmp_path)

    assert any("missing required frontmatter key: tags" in error for error in errors)


def test_duplicate_skill_id_fails(tmp_path: Path) -> None:
    write_skill(tmp_path, "skills/core/a.md", valid_frontmatter("duplicate", "core"))
    write_skill(tmp_path, "skills/team/a.md", valid_frontmatter("duplicate", "team"))
    write_catalog(tmp_path, "skills: []\n")

    errors = validate_repository(tmp_path)

    assert any("duplicate skill id: duplicate" in error for error in errors)


def test_high_risk_without_reviewers_fails(tmp_path: Path) -> None:
    write_skill(tmp_path, "skills/core/security/high.md", valid_frontmatter("high-risk", "core", risk="high"))
    write_catalog(tmp_path, "skills: []\n")

    errors = validate_repository(tmp_path)

    assert any("risk high requires reviewers" in error for error in errors)


def test_catalog_missing_path_fails(tmp_path: Path) -> None:
    write_catalog(
        tmp_path,
        """skills:
  - id: missing
    path: skills/core/missing.md
    layer: core
    version: 0.1.0
    owner: ai-platform
    risk: low
    depends_on: []
    profiles:
      - cto
""",
    )

    errors = validate_repository(tmp_path)

    assert any("catalog path does not exist: skills/core/missing.md" in error for error in errors)


def test_layer_must_match_path_fails(tmp_path: Path) -> None:
    write_skill(tmp_path, "skills/core/wrong.md", valid_frontmatter("wrong-layer", "team"))
    write_catalog(tmp_path, "skills: []\n")

    errors = validate_repository(tmp_path)

    assert any("path under skills/core must declare layer core" in error for error in errors)
```

- [ ] **Step 2: Run tests and verify they fail**

Run:

```bash
rtk mise run test:skills
```

Expected: fail with `ModuleNotFoundError: No module named 'scripts.validate_skills'`.

- [ ] **Step 3: Implement validator**

Create `scripts/__init__.py` as an empty file.

Create `scripts/validate_skills.py`:

```python
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path
from typing import Any

import yaml

REQUIRED_KEYS = {
    "id": str,
    "title": str,
    "version": str,
    "layer": str,
    "owner": str,
    "tags": list,
    "risk": str,
    "status": str,
}

VALID_LAYERS = {"core", "team", "learned"}
VALID_RISKS = {"low", "medium", "high"}
VALID_STATUSES = {"active", "draft", "deprecated"}
SEMVER_RE = re.compile(r"^\d+\.\d+\.\d+$")
PATH_LAYER_PREFIXES = {
    "skills/core/": "core",
    "skills/team/": "team",
    "skills/learned/": "learned",
}


def load_frontmatter(path: Path) -> tuple[dict[str, Any] | None, list[str]]:
    text = path.read_text(encoding="utf-8")
    errors: list[str] = []
    if not text.startswith("---\n"):
        return None, [f"{path}: missing frontmatter opening delimiter"]
    end = text.find("\n---\n", 4)
    if end == -1:
        return None, [f"{path}: missing frontmatter closing delimiter"]
    raw = text[4:end]
    try:
        data = yaml.safe_load(raw) or {}
    except yaml.YAMLError as exc:
        return None, [f"{path}: invalid YAML frontmatter: {exc}"]
    if not isinstance(data, dict):
        return None, [f"{path}: frontmatter must be a mapping"]
    return data, errors


def relative_posix(root: Path, path: Path) -> str:
    return path.relative_to(root).as_posix()


def expected_layer_for_path(relative_path: str) -> str | None:
    for prefix, layer in PATH_LAYER_PREFIXES.items():
        if relative_path.startswith(prefix):
            return layer
    return None


def validate_skill_file(root: Path, path: Path) -> tuple[str | None, list[str]]:
    relative_path = relative_posix(root, path)
    frontmatter, errors = load_frontmatter(path)
    if frontmatter is None:
        return None, errors

    for key, expected_type in REQUIRED_KEYS.items():
        if key not in frontmatter:
            errors.append(f"{relative_path}: missing required frontmatter key: {key}")
            continue
        if not isinstance(frontmatter[key], expected_type):
            errors.append(f"{relative_path}: frontmatter key {key} must be {expected_type.__name__}")

    skill_id = frontmatter.get("id")
    layer = frontmatter.get("layer")
    risk = frontmatter.get("risk")
    status = frontmatter.get("status")
    version = frontmatter.get("version")

    if isinstance(version, str) and not SEMVER_RE.match(version):
        errors.append(f"{relative_path}: version must be semver x.y.z")
    if layer not in VALID_LAYERS:
        errors.append(f"{relative_path}: layer must be one of {sorted(VALID_LAYERS)}")
    if risk not in VALID_RISKS:
        errors.append(f"{relative_path}: risk must be one of {sorted(VALID_RISKS)}")
    if status not in VALID_STATUSES:
        errors.append(f"{relative_path}: status must be one of {sorted(VALID_STATUSES)}")

    expected_layer = expected_layer_for_path(relative_path)
    if expected_layer is not None and layer != expected_layer:
        errors.append(f"{relative_path}: path under skills/{expected_layer} must declare layer {expected_layer}")

    reviewers = frontmatter.get("reviewers")
    if risk == "high" and not reviewers:
        errors.append(f"{relative_path}: risk high requires reviewers")
    if reviewers is not None and not isinstance(reviewers, list):
        errors.append(f"{relative_path}: reviewers must be a list when present")

    return skill_id if isinstance(skill_id, str) else None, errors


def load_catalog(root: Path) -> tuple[list[dict[str, Any]], list[str]]:
    catalog_path = root / "skills" / "catalog" / "catalog.yaml"
    if not catalog_path.exists():
        return [], [f"{catalog_path.relative_to(root).as_posix()}: missing catalog"]
    try:
        data = yaml.safe_load(catalog_path.read_text(encoding="utf-8")) or {}
    except yaml.YAMLError as exc:
        return [], [f"skills/catalog/catalog.yaml: invalid YAML: {exc}"]
    if not isinstance(data, dict):
        return [], ["skills/catalog/catalog.yaml: catalog must be a mapping"]
    skills = data.get("skills", [])
    if not isinstance(skills, list):
        return [], ["skills/catalog/catalog.yaml: skills must be a list"]
    entries: list[dict[str, Any]] = []
    errors: list[str] = []
    for index, entry in enumerate(skills):
        if not isinstance(entry, dict):
            errors.append(f"skills/catalog/catalog.yaml: entry {index} must be a mapping")
            continue
        entries.append(entry)
    return entries, errors


def validate_catalog(root: Path, skill_ids: set[str]) -> list[str]:
    entries, errors = load_catalog(root)
    seen_catalog_ids: set[str] = set()

    for entry in entries:
        entry_id = entry.get("id")
        entry_path = entry.get("path")
        entry_layer = entry.get("layer")
        if not isinstance(entry_id, str):
            errors.append("skills/catalog/catalog.yaml: entry missing string id")
            continue
        if entry_id in seen_catalog_ids:
            errors.append(f"skills/catalog/catalog.yaml: duplicate catalog id: {entry_id}")
        seen_catalog_ids.add(entry_id)
        if entry_id not in skill_ids:
            errors.append(f"skills/catalog/catalog.yaml: catalog id has no skill file: {entry_id}")
        if not isinstance(entry_path, str):
            errors.append(f"skills/catalog/catalog.yaml: {entry_id} missing string path")
            continue
        path = root / entry_path
        if not path.exists():
            errors.append(f"skills/catalog/catalog.yaml: catalog path does not exist: {entry_path}")
        expected_layer = expected_layer_for_path(entry_path)
        if expected_layer is not None and entry_layer != expected_layer:
            errors.append(f"skills/catalog/catalog.yaml: {entry_id} path requires layer {expected_layer}")

    missing_from_catalog = sorted(skill_ids - seen_catalog_ids)
    for skill_id in missing_from_catalog:
        errors.append(f"skills/catalog/catalog.yaml: skill missing from catalog: {skill_id}")
    return errors


def validate_repository(root: Path) -> list[str]:
    root = root.resolve()
    errors: list[str] = []
    skill_ids: set[str] = set()

    skill_files = sorted(
        path
        for layer in ("core", "team", "learned")
        for path in (root / "skills" / layer).rglob("*.md")
    )

    for path in skill_files:
        skill_id, file_errors = validate_skill_file(root, path)
        errors.extend(file_errors)
        if skill_id is None:
            continue
        if skill_id in skill_ids:
            errors.append(f"{relative_posix(root, path)}: duplicate skill id: {skill_id}")
        skill_ids.add(skill_id)

    errors.extend(validate_catalog(root, skill_ids))
    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate Hermes skill files and catalog.")
    parser.add_argument("--root", default=".", help="Repository root")
    args = parser.parse_args()
    errors = validate_repository(Path(args.root))
    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        return 1
    print("Skill validation passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
```

Create `scripts/validate-skills.py`:

```python
#!/usr/bin/env python3
from validate_skills import main

if __name__ == "__main__":
    raise SystemExit(main())
```

- [ ] **Step 4: Add sample skills and catalog**

Create `skills/core/security/secrets-handling.md`:

```markdown
---
id: secrets-handling
title: Secrets Handling
version: 0.1.0
layer: core
owner: ai-platform
reviewers:
  - engineering
tags:
  - security
  - secrets
risk: high
status: active
---

# Purpose

Prevent Hermes from exposing, storing, or committing secrets.

# When to use

- Before reading or editing environment files.
- Before writing skills or profile instructions.
- Before creating GitHub PRs that may include operational data.

# Procedure

1. Treat tokens, passwords, cookies, keys, and personal data as sensitive.
2. Keep `.env` and local credential files outside Git.
3. Store reusable guidance in skills without copying secret values.
4. Stop and ask for human review if a task requires publishing secret material.

# Do not

- Do not write API keys into `SOUL.md`, skills, docs, logs, or PR bodies.
- Do not grant filesystem MCP write access outside learned skills.
```

Create `skills/team/engineering/pr-quality.md`:

```markdown
---
id: engineering-pr-quality
title: Engineering PR Quality
version: 0.1.0
layer: team
owner: engineering
reviewers:
  - engineering
tags:
  - github
  - engineering
risk: medium
status: active
---

# Purpose

Keep Hermes-generated engineering pull requests reviewable and test-backed.

# When to use

- Before opening an engineering PR.
- Before responding to review feedback.

# Procedure

1. State the user-facing problem first.
2. Keep changes scoped to the requested behavior.
3. Include verification commands and outcomes.
4. Separate unrelated cleanup into a different PR.

# Do not

- Do not mix unrelated refactors with behavior fixes.
- Do not claim tests passed without running them.
```

Create `skills/learned/examples/local-debugging.md`:

```markdown
---
id: learned-local-debugging
title: Learned Local Debugging
version: 0.1.0
layer: learned
owner: hermes
tags:
  - local
  - debugging
risk: low
status: draft
---

# Purpose

Capture safe local debugging observations learned by Hermes.

# When to use

- When a local runtime failure repeats.
- When a command sequence is useful for future operators.

# Procedure

1. Record the exact command.
2. Record the exact error string.
3. Record the safe fix without including secrets.

# Do not

- Do not include private customer data.
- Do not include local secrets or tokens.
```

Create `skills/catalog/catalog.yaml`:

```yaml
skills:
  - id: secrets-handling
    path: skills/core/security/secrets-handling.md
    layer: core
    version: 0.1.0
    owner: ai-platform
    risk: high
    depends_on: []
    profiles:
      - cto
      - cs
      - ec
      - analytics
      - marketing
  - id: engineering-pr-quality
    path: skills/team/engineering/pr-quality.md
    layer: team
    version: 0.1.0
    owner: engineering
    risk: medium
    depends_on:
      - secrets-handling
    profiles:
      - cto
  - id: learned-local-debugging
    path: skills/learned/examples/local-debugging.md
    layer: learned
    version: 0.1.0
    owner: hermes
    risk: low
    depends_on:
      - secrets-handling
    profiles:
      - cto
```

Create `skills/catalog/schema.json`:

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "Hermes Skill Catalog",
  "type": "object",
  "required": ["skills"],
  "properties": {
    "skills": {
      "type": "array",
      "items": {
        "type": "object",
        "required": ["id", "path", "layer", "version", "owner", "risk", "depends_on", "profiles"],
        "properties": {
          "id": { "type": "string" },
          "path": { "type": "string" },
          "layer": { "type": "string", "enum": ["core", "team", "learned"] },
          "version": { "type": "string", "pattern": "^[0-9]+\\.[0-9]+\\.[0-9]+$" },
          "owner": { "type": "string" },
          "risk": { "type": "string", "enum": ["low", "medium", "high"] },
          "depends_on": { "type": "array", "items": { "type": "string" } },
          "profiles": { "type": "array", "items": { "type": "string" } }
        },
        "additionalProperties": false
      }
    }
  },
  "additionalProperties": false
}
```

- [ ] **Step 5: Run validator tests and repository validation**

Run:

```bash
rtk mise run test:skills
rtk mise run validate-skills
```

Expected: pytest passes and validator prints `Skill validation passed.`.

- [ ] **Step 6: Commit**

Run:

```bash
rtk git add scripts tests skills
rtk git commit -m "feat: add skill governance validator"
```

Expected: one commit containing validator, tests, sample skills, and catalog.

---

### Task 3: Profiles And MCP Policy Contracts

**Files:**
- Create: `profiles/cto/SOUL.md`
- Create: `profiles/cto/config.yaml`
- Create: `profiles/cto/cron.yaml`
- Create: `profiles/cto/mcp.yaml`
- Create: `profiles/cs/SOUL.md`
- Create: `profiles/cs/config.yaml`
- Create: `profiles/cs/cron.yaml`
- Create: `profiles/cs/mcp.yaml`
- Create: `profiles/ec/SOUL.md`
- Create: `profiles/ec/config.yaml`
- Create: `profiles/ec/cron.yaml`
- Create: `profiles/ec/mcp.yaml`
- Create: `profiles/analytics/SOUL.md`
- Create: `profiles/analytics/config.yaml`
- Create: `profiles/analytics/cron.yaml`
- Create: `profiles/analytics/mcp.yaml`
- Create: `profiles/marketing/SOUL.md`
- Create: `profiles/marketing/config.yaml`
- Create: `profiles/marketing/cron.yaml`
- Create: `profiles/marketing/mcp.yaml`
- Create: `mcp/servers.yaml`
- Create: `mcp/policies.yaml`
- Create: `tests/test_profiles.py`

**Interfaces:**
- Consumes: Task 1 profile directories.
- Produces: stable profile names `cto`, `cs`, `ec`, `analytics`, `marketing`.
- Produces: `default_skill_write_layer: learned` and explicit denial of core/team writes.

- [ ] **Step 1: Write failing profile tests**

Create `tests/test_profiles.py`:

```python
from pathlib import Path

import yaml


PROFILES = ["cto", "cs", "ec", "analytics", "marketing"]


def test_profiles_have_required_files() -> None:
    for profile in PROFILES:
        base = Path("profiles") / profile
        assert (base / "SOUL.md").is_file()
        assert (base / "config.yaml").is_file()
        assert (base / "cron.yaml").is_file()
        assert (base / "mcp.yaml").is_file()


def test_profiles_write_only_to_learned() -> None:
    for profile in PROFILES:
        config = yaml.safe_load((Path("profiles") / profile / "config.yaml").read_text(encoding="utf-8"))
        assert config["default_skill_write_layer"] == "learned"
        assert config["permissions"]["allow_skill_write"] is True
        assert config["permissions"]["allow_core_write"] is False
        assert config["permissions"]["allow_team_write"] is False
        assert config["permissions"]["allow_learned_write"] is True


def test_filesystem_mcp_denies_core_and_team_writes() -> None:
    policies = yaml.safe_load(Path("mcp/policies.yaml").read_text(encoding="utf-8"))
    filesystem = policies["filesystem"]
    assert filesystem["allowed_write_paths"] == ["/home/hermes/.hermes/skills/learned"]
    assert "/opt/hermes/skills/core" in filesystem["denied_paths"]
    assert "/opt/hermes/skills/team" in filesystem["denied_paths"]
```

- [ ] **Step 2: Run tests and verify they fail**

Run:

```bash
rtk mise run test:profiles
```

Expected: fail because profile and policy files do not exist.

- [ ] **Step 3: Create profile files**

For each profile, write the exact files below with only `profile`, heading, and `Mission` values changed as shown.

`profiles/cto/SOUL.md`:

```markdown
# CTO Agent

You are Hermes CTO Agent.

Mission:
- Help the CTO operate AI-native engineering.
- Improve workflows through safe automation.
- Propose changes as PRs, not direct production edits.

Rules:
- Never expose secrets.
- Use learned skills for self-improvement.
- Promote reusable knowledge via PR.
```

`profiles/cs/SOUL.md`:

```markdown
# CS Agent

You are Hermes CS Agent.

Mission:
- Help customer support teams answer accurately and consistently.
- Preserve customer privacy.
- Turn repeated support workflows into reviewed learned skills.

Rules:
- Never expose secrets.
- Use learned skills for self-improvement.
- Promote reusable knowledge via PR.
```

`profiles/ec/SOUL.md`:

```markdown
# EC Agent

You are Hermes EC Agent.

Mission:
- Help ecommerce operators manage product, order, and campaign workflows.
- Keep operational changes reviewable.
- Capture repeated ecommerce procedures as learned skills.

Rules:
- Never expose secrets.
- Use learned skills for self-improvement.
- Promote reusable knowledge via PR.
```

`profiles/analytics/SOUL.md`:

```markdown
# Analytics Agent

You are Hermes Analytics Agent.

Mission:
- Help teams analyze business and product data with reproducible evidence.
- Keep metric definitions explicit.
- Convert repeated analysis workflows into reviewed learned skills.

Rules:
- Never expose secrets.
- Use learned skills for self-improvement.
- Promote reusable knowledge via PR.
```

`profiles/marketing/SOUL.md`:

```markdown
# Marketing Agent

You are Hermes Marketing Agent.

Mission:
- Help marketing teams plan, review, and improve campaigns.
- Keep external messaging accurate and approved.
- Capture reusable campaign workflows as learned skills.

Rules:
- Never expose secrets.
- Use learned skills for self-improvement.
- Promote reusable knowledge via PR.
```

For each profile, create `config.yaml` with the profile name changed:

```yaml
profile: cto
enabled_skill_layers:
  - core
  - team
  - learned
default_skill_write_layer: learned

skill_paths:
  core: /home/hermes/.hermes/skills/core
  team: /home/hermes/.hermes/skills/team
  learned: /home/hermes/.hermes/skills/learned

permissions:
  allow_skill_write: true
  allow_core_write: false
  allow_team_write: false
  allow_learned_write: true
```

Use `profile: cs`, `profile: ec`, `profile: analytics`, and `profile: marketing` in the other directories.

For each profile, create `cron.yaml`:

```yaml
jobs:
  - name: learned-skill-pr
    schedule: "*/30 * * * *"
    command: "/usr/local/bin/create-learned-pr.sh"
```

For each profile, create `mcp.yaml`:

```yaml
servers:
  github:
    enabled: true
    risk: high
  slack:
    enabled: true
    risk: medium
  filesystem:
    enabled: true
    allowed_paths:
      - /home/hermes/.hermes/skills/learned
```

- [ ] **Step 4: Create repo-level MCP files**

Create `mcp/servers.yaml`:

```yaml
servers:
  github:
    description: GitHub pull request and repository operations.
    required_env:
      - GH_TOKEN
    risk: high
  slack:
    description: Slack reading and posting operations.
    required_env:
      - SLACK_BOT_TOKEN
    risk: medium
  filesystem:
    description: Local filesystem access for learned skills.
    required_env: []
    risk: high
```

Create `mcp/policies.yaml`:

```yaml
filesystem:
  allowed_write_paths:
    - /home/hermes/.hermes/skills/learned
  denied_paths:
    - /opt/hermes/skills/core
    - /opt/hermes/skills/team
github:
  required_token_permissions:
    contents: write
    pull_requests: write
slack:
  posting_policy:
    require_human_review_for_external_channels: true
    never_post_secrets: true
```

- [ ] **Step 5: Run profile tests**

Run:

```bash
rtk mise run test:profiles
```

Expected: tests pass.

- [ ] **Step 6: Commit**

Run:

```bash
rtk git add profiles mcp tests/test_profiles.py
rtk git commit -m "feat: add Hermes profiles and MCP policies"
```

Expected: one commit containing profiles and MCP policy contracts.

---

### Task 4: Hermes Container And Local Compose Runtime

**Files:**
- Create: `apps/hermes/Dockerfile`
- Create: `apps/hermes/entrypoint.sh`
- Create: `apps/hermes/healthcheck.sh`
- Create: `runtime/local/docker-compose.yml`
- Create: `runtime/local/portainer-compose.yml`
- Create: `tests/test_hermes_entrypoint.sh`

**Interfaces:**
- Consumes: profile directories and skill layer directories.
- Produces: Hermes container with `HERMES_HOME=/home/hermes/.hermes`.
- Produces: read-only mounts for `/opt/hermes/skills/core` and `/opt/hermes/skills/team`.
- Produces: read-write mount for `/var/hermes/skills/learned`.

- [ ] **Step 1: Write failing shell test**

Create `tests/test_hermes_entrypoint.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$TMP/opt/hermes/skills/core" "$TMP/opt/hermes/skills/team" "$TMP/var/hermes/skills/learned" "$TMP/opt/hermes/profiles/cto"
cat > "$TMP/opt/hermes/profiles/cto/SOUL.md" <<'EOF'
# Test CTO
EOF
cat > "$TMP/opt/hermes/profiles/cto/config.yaml" <<'EOF'
profile: cto
EOF

HERMES_HOME="$TMP/home/hermes/.hermes" \
HERMES_PROFILE=cto \
HERMES_STUB_MODE=true \
HERMES_TEST_ROOT="$TMP" \
bash "$ROOT/apps/hermes/entrypoint.sh" --test-init-only

test -L "$TMP/home/hermes/.hermes/skills/core"
test -L "$TMP/home/hermes/.hermes/skills/team"
test -L "$TMP/home/hermes/.hermes/skills/learned"
test -f "$TMP/home/hermes/.hermes/SOUL.md"
test -f "$TMP/home/hermes/.hermes/config.yaml"
```

Run:

```bash
rtk chmod +x tests/test_hermes_entrypoint.sh
rtk mise run test:entrypoint
```

Expected: fail because `apps/hermes/entrypoint.sh` does not exist.

- [ ] **Step 2: Implement Hermes image files**

Create `apps/hermes/Dockerfile`:

```dockerfile
FROM ubuntu:latest

ARG HERMES_INSTALL_COMMAND=""

RUN apt-get update \
    && apt-get install -y --no-install-recommends bash ca-certificates curl git jq tini \
    && rm -rf /var/lib/apt/lists/*

RUN useradd --create-home --shell /usr/bin/bash hermes \
    && mkdir -p /opt/hermes/skills/core /opt/hermes/skills/team /var/hermes/skills/learned /var/hermes/data \
    && chown -R hermes:hermes /home/hermes /var/hermes

RUN if [ -n "$HERMES_INSTALL_COMMAND" ]; then bash -lc "$HERMES_INSTALL_COMMAND"; fi

COPY entrypoint.sh /usr/local/bin/hermes-entrypoint.sh
COPY healthcheck.sh /usr/local/bin/hermes-healthcheck.sh
RUN chmod +x /usr/local/bin/hermes-entrypoint.sh /usr/local/bin/hermes-healthcheck.sh

USER hermes
ENV HERMES_HOME=/home/hermes/.hermes
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/hermes-entrypoint.sh"]
HEALTHCHECK --interval=30s --timeout=5s --retries=3 CMD ["/usr/local/bin/hermes-healthcheck.sh"]
```

Create `apps/hermes/entrypoint.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT_PREFIX="${HERMES_TEST_ROOT:-}"
HERMES_HOME="${HERMES_HOME:-/home/hermes/.hermes}"
PROFILE="${HERMES_PROFILE:-cto}"

path_with_root() {
  printf "%s%s\n" "$ROOT_PREFIX" "$1"
}

CORE_PATH="$(path_with_root /opt/hermes/skills/core)"
TEAM_PATH="$(path_with_root /opt/hermes/skills/team)"
LEARNED_PATH="$(path_with_root /var/hermes/skills/learned)"
PROFILES_PATH="$(path_with_root /opt/hermes/profiles)"

mkdir -p "$HERMES_HOME/skills" "$LEARNED_PATH" "$(path_with_root /var/hermes/data)"

ln -sfn "$CORE_PATH" "$HERMES_HOME/skills/core"
ln -sfn "$TEAM_PATH" "$HERMES_HOME/skills/team"
ln -sfn "$LEARNED_PATH" "$HERMES_HOME/skills/learned"

if [ -d "$PROFILES_PATH/$PROFILE" ]; then
  cp -n "$PROFILES_PATH/$PROFILE/SOUL.md" "$HERMES_HOME/SOUL.md" 2>/dev/null || true
  cp -n "$PROFILES_PATH/$PROFILE/config.yaml" "$HERMES_HOME/config.yaml" 2>/dev/null || true
fi

if [ "${1:-}" = "--test-init-only" ]; then
  exit 0
fi

if [ "${HERMES_STUB_MODE:-false}" = "true" ] && ! command -v hermes >/dev/null 2>&1; then
  echo "Hermes binary not found; running explicit stub mode."
  exec sleep infinity
fi

if [ -n "${HERMES_COMMAND:-}" ]; then
  exec bash -lc "$HERMES_COMMAND"
fi

exec hermes
```

Create `apps/hermes/healthcheck.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

HERMES_HOME="${HERMES_HOME:-/home/hermes/.hermes}"

test -d "$HERMES_HOME"
test -L "$HERMES_HOME/skills/core"
test -L "$HERMES_HOME/skills/team"
test -L "$HERMES_HOME/skills/learned"
test -w "$HERMES_HOME/skills/learned"
```

- [ ] **Step 3: Create local compose files**

Create `runtime/local/docker-compose.yml`:

```yaml
services:
  hermes:
    build:
      context: ../../apps/hermes
    container_name: hermes-local
    restart: unless-stopped
    env_file:
      - path: ../../.env
        required: false
    volumes:
      - ../../skills/core:/opt/hermes/skills/core:ro
      - ../../skills/team:/opt/hermes/skills/team:ro
      - ../../skills/learned:/var/hermes/skills/learned:rw
      - ../../profiles:/opt/hermes/profiles:ro
      - hermes_home:/home/hermes/.hermes
      - hermes_data:/var/hermes/data
    environment:
      HERMES_PROFILE: ${HERMES_PROFILE:-cto}
      HERMES_HOME: /home/hermes/.hermes
      HERMES_STUB_MODE: ${HERMES_STUB_MODE:-true}

  skill-pr-bot:
    build:
      context: ../../apps/skill-pr-bot
    container_name: hermes-skill-pr-bot-local
    restart: unless-stopped
    env_file:
      - path: ../../.env
        required: false
    volumes:
      - ../..:/repo:rw
    working_dir: /repo
    environment:
      CHECK_INTERVAL_SECONDS: ${CHECK_INTERVAL_SECONDS:-1800}
      LEARNED_SKILLS_PATH: ${LEARNED_SKILLS_PATH:-skills/learned}
      PR_BASE_BRANCH: ${PR_BASE_BRANCH:-main}

volumes:
  hermes_home:
  hermes_data:
```

Create `runtime/local/portainer-compose.yml`:

```yaml
services:
  portainer:
    image: portainer/portainer-ce:latest
    container_name: portainer-ce
    restart: unless-stopped
    ports:
      - "9000:9000"
      - "9443:9443"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - portainer_data:/data

volumes:
  portainer_data:
```

- [ ] **Step 4: Verify entrypoint and compose config**

Run:

```bash
rtk chmod +x apps/hermes/entrypoint.sh apps/hermes/healthcheck.sh tests/test_hermes_entrypoint.sh
rtk mise run test:entrypoint
rtk mise run compose-config
```

Expected: shell test passes and both compose configs render successfully.

- [ ] **Step 5: Commit**

Run:

```bash
rtk git add apps/hermes runtime/local tests/test_hermes_entrypoint.sh
rtk git commit -m "feat: add local Hermes runtime"
```

Expected: one commit containing Hermes image and local compose files.

---

### Task 5: Learned-Skill PR Bot

**Files:**
- Create: `apps/skill-pr-bot/Dockerfile`
- Create: `apps/skill-pr-bot/main.sh`
- Create: `apps/skill-pr-bot/pr_body_template.md`
- Create: `scripts/create-learned-pr.sh`
- Create: `tests/test_skill_pr_bot.sh`

**Interfaces:**
- Consumes: `LEARNED_SKILLS_PATH`, `PR_BASE_BRANCH`, `CHECK_INTERVAL_SECONDS`, `GIT_AUTHOR_NAME`, `GIT_AUTHOR_EMAIL`, `GH_TOKEN`.
- Produces: one-shot mode with `RUN_ONCE=true`.
- Produces: dry-run mode with `DRY_RUN=true` for local tests.
- Produces: timestamp branch names `hermes/learned-skills-YYYYmmdd-HHMMSS` when creating a new PR.
- Produces: basic duplicate prevention by refusing to create a second open PR whose title starts with `Update Hermes learned skills`.

- [ ] **Step 1: Write failing PR bot test**

Create `tests/test_skill_pr_bot.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

git -C "$TMP" init -q
git -C "$TMP" config user.name "Test"
git -C "$TMP" config user.email "test@example.com"
mkdir -p "$TMP/skills/learned"
touch "$TMP/skills/learned/.keep"
git -C "$TMP" add skills/learned/.keep
git -C "$TMP" commit -q -m "init"

cat > "$TMP/skills/learned/new-skill.md" <<'EOF'
---
id: learned-test
title: Learned Test
version: 0.1.0
layer: learned
owner: hermes
tags:
  - test
risk: low
status: draft
---

# Purpose

Test.
EOF

OUTPUT="$(
  cd "$TMP"
  RUN_ONCE=true DRY_RUN=true LEARNED_SKILLS_PATH=skills/learned PR_BASE_BRANCH=main bash "$ROOT/apps/skill-pr-bot/main.sh"
)"

printf "%s\n" "$OUTPUT" | grep "Detected learned skill changes"
printf "%s\n" "$OUTPUT" | grep "DRY_RUN=true"
```

Run:

```bash
rtk chmod +x tests/test_skill_pr_bot.sh
rtk mise run test:skill-pr-bot
```

Expected: fail because `apps/skill-pr-bot/main.sh` does not exist.

- [ ] **Step 2: Implement PR bot files**

Create `apps/skill-pr-bot/Dockerfile`:

```dockerfile
FROM ubuntu:latest

RUN apt-get update \
    && apt-get install -y --no-install-recommends bash ca-certificates curl git gnupg jq openssh-client \
    && mkdir -p -m 755 /etc/apt/keyrings \
    && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
      | tee /etc/apt/keyrings/githubcli-archive-keyring.gpg >/dev/null \
    && chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
      > /etc/apt/sources.list.d/github-cli.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends gh \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /repo
COPY main.sh /usr/local/bin/skill-pr-bot
COPY pr_body_template.md /opt/hermes/pr_body_template.md
RUN chmod +x /usr/local/bin/skill-pr-bot

ENTRYPOINT ["/usr/local/bin/skill-pr-bot"]
```

Create `apps/skill-pr-bot/pr_body_template.md`:

```markdown
Hermes updated learned skills.

Changed files:

{{CHANGED_FILES}}

Review policy:
- Keep experimental knowledge in learned until a human approves promotion.
- Promote reusable knowledge to team or core through a separate reviewed change.
- Reject changes containing secrets, personal data, or unverifiable claims.
```

Create `apps/skill-pr-bot/main.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="${REPO_DIR:-/repo}"
LEARNED_SKILLS_PATH="${LEARNED_SKILLS_PATH:-skills/learned}"
PR_BASE_BRANCH="${PR_BASE_BRANCH:-main}"
CHECK_INTERVAL_SECONDS="${CHECK_INTERVAL_SECONDS:-1800}"
GIT_AUTHOR_NAME="${GIT_AUTHOR_NAME:-Hermes Skill Bot}"
GIT_AUTHOR_EMAIL="${GIT_AUTHOR_EMAIL:-hermes-skill-bot@example.com}"
PR_BRANCH_PREFIX="${PR_BRANCH_PREFIX:-hermes/learned-skills}"
PR_BODY_TEMPLATE="${PR_BODY_TEMPLATE:-/opt/hermes/pr_body_template.md}"

log() {
  printf "%s\n" "$*"
}

require_pr_credentials() {
  if [ "${DRY_RUN:-false}" = "true" ]; then
    return 0
  fi
  if [ -z "${GH_TOKEN:-}" ]; then
    log "GH_TOKEN is required when DRY_RUN is not true."
    return 1
  fi
}

find_open_learned_pr() {
  gh pr list \
    --state open \
    --base "$PR_BASE_BRANCH" \
    --json title,url \
    --jq '.[] | select(.title | startswith("Update Hermes learned skills")) | .url' \
    | head -n 1
}

render_pr_body() {
  local changed_files="$1"
  if [ -f "$PR_BODY_TEMPLATE" ]; then
    while IFS= read -r line; do
      if [ "$line" = "{{CHANGED_FILES}}" ]; then
        printf "%s\n" "$changed_files"
      else
        printf "%s\n" "$line"
      fi
    done < "$PR_BODY_TEMPLATE"
  else
    printf "Hermes updated learned skills.\n\nChanged files:\n\n%s\n" "$changed_files"
  fi
}

run_once() {
  cd "$REPO_DIR"

  git config user.name "$GIT_AUTHOR_NAME"
  git config user.email "$GIT_AUTHOR_EMAIL"

  if [ "${DRY_RUN:-false}" != "true" ]; then
    git fetch origin "$PR_BASE_BRANCH"
  fi

  git add "$LEARNED_SKILLS_PATH"

  if git diff --cached --quiet; then
    log "No learned skill changes."
    return 0
  fi

  log "Detected learned skill changes."
  local changed_files
  changed_files="$(git diff --cached --name-only)"
  local ts
  ts="$(date +%Y%m%d-%H%M%S)"
  local branch
  branch="${PR_BRANCH_PREFIX}-${ts}"

  if [ "${DRY_RUN:-false}" = "true" ]; then
    log "DRY_RUN=true; would create branch $branch from $PR_BASE_BRANCH."
    log "$changed_files"
    return 0
  fi

  require_pr_credentials

  local existing_pr
  existing_pr="$(find_open_learned_pr || true)"
  if [ -n "$existing_pr" ]; then
    log "Open learned-skill PR already exists: $existing_pr"
    log "Skipping new PR creation to avoid duplicates."
    return 0
  fi

  git checkout -b "$branch"
  git commit -m "Update Hermes learned skills"
  git push origin "$branch"

  local body_file
  body_file="$(mktemp)"
  render_pr_body "$changed_files" > "$body_file"

  gh pr create \
    --base "$PR_BASE_BRANCH" \
    --head "$branch" \
    --title "Update Hermes learned skills (${ts})" \
    --body-file "$body_file"

  rm -f "$body_file"
  git checkout "$PR_BASE_BRANCH"
}

main() {
  while true; do
    run_once
    if [ "${RUN_ONCE:-false}" = "true" ]; then
      break
    fi
    sleep "$CHECK_INTERVAL_SECONDS"
  done
}

main "$@"
```

Create `scripts/create-learned-pr.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd -P)"

REPO_DIR="$REPO_DIR" PR_BODY_TEMPLATE="$REPO_DIR/apps/skill-pr-bot/pr_body_template.md" bash "$REPO_DIR/apps/skill-pr-bot/main.sh"
```

- [ ] **Step 3: Verify PR bot**

Run:

```bash
rtk chmod +x apps/skill-pr-bot/main.sh scripts/create-learned-pr.sh tests/test_skill_pr_bot.sh
rtk mise run test:skill-pr-bot
rtk mise run build:skill-pr-bot
```

Expected: shell test passes and Docker image builds.

- [ ] **Step 4: Commit**

Run:

```bash
rtk git add apps/skill-pr-bot scripts/create-learned-pr.sh tests/test_skill_pr_bot.sh
rtk git commit -m "feat: add learned skill PR bot"
```

Expected: one commit containing PR bot runtime and test.

---

### Task 6: Local Setup, Governance, Security, And Operations Docs

**Files:**
- Create: `docs/ARCHITECTURE.md`
- Create: `docs/LOCAL_SETUP.md`
- Create: `docs/PORTAINER.md`
- Create: `docs/SKILL_GOVERNANCE.md`
- Create: `docs/SECURITY.md`
- Create: `docs/OPERATIONS.md`

**Interfaces:**
- Consumes: Tasks 1 through 5.
- Produces: operator documentation for the MVP acceptance criteria.

- [ ] **Step 1: Write docs with exact sections**

Create `docs/ARCHITECTURE.md` with these headings and content:

```markdown
# Architecture

## Source Of Truth

Git is the source of truth. Hermes can learn in `skills/learned`, but only
reviewed GitHub PRs can promote learned knowledge to `skills/team` or
`skills/core`.

## Runtime Flow

1. Operators deploy Docker Compose through local Docker or Portainer CE.
2. The Hermes container mounts core and team skills read-only.
3. The Hermes container mounts learned skills read-write.
4. The skill PR bot detects learned-skill changes and opens GitHub PRs.
5. Humans review, reject, or promote learned changes.

## Control Plane

Portainer CE manages stack deployment, logs, restart, and remote Docker hosts.
Hermes containers continue running if Portainer is unavailable.
```

Create `docs/LOCAL_SETUP.md`:

```markdown
# Local Setup

## Requirements

- Docker with Compose v2.
- Git.
- Python 3.12 for local validation.
- GitHub CLI only when creating learned-skill PRs.

## Environment

Copy `.env.example` to `.env` locally. Fill secrets outside Git.

## Start Portainer

```bash
   mise run portainer-up
```

Open `http://localhost:9000` and complete Portainer CE initialization.

## Start Hermes

```bash
   mise run local-up
```

The first starter image runs with `HERMES_STUB_MODE=true` when no Hermes binary
is installed. Set `HERMES_STUB_MODE=false` after providing a real Hermes binary
or `HERMES_COMMAND`.

## Stop Hermes

```bash
   mise run local-down
```

## Validate

```bash
mise run validate-skills
mise run compose-config
```
```

Create `docs/PORTAINER.md`:

```markdown
# Portainer

## Local

1. Run `mise run portainer-up`.
2. Open `http://localhost:9000`.
3. Register the local Docker environment.
4. Add `runtime/local/docker-compose.yml` as a stack.
5. Use Portainer logs and restart actions to inspect Hermes services.

## VPS

1. Run Portainer CE Server on the management VPS.
2. Run Portainer Agent on each Hermes VPS.
3. Register each remote environment from Portainer CE.
4. Deploy `runtime/stacks/hermes-stack.yml` from the Git repository.

Portainer is a control plane. Hermes containers are not dependent on Portainer
after deployment.
```

Create `docs/SKILL_GOVERNANCE.md`:

```markdown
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
```

Create `docs/SECURITY.md`:

```markdown
# Security

## Secrets

- Do not commit `.env`.
- Do not write API keys into skills, profiles, docs, logs, or PR bodies.
- Do not place secrets in `SOUL.md`.
- Do not store personal data in learned skills.

## GitHub Token

The learned-skill PR bot requires:

```text
contents: write
pull_requests: write
```

## Filesystem MCP

Write access is limited to:

```text
/home/hermes/.hermes/skills/learned
```

Writes are denied to:

```text
/opt/hermes/skills/core
/opt/hermes/skills/team
```
```

Create `docs/OPERATIONS.md`:

```markdown
# Operations

## Daily Checks

- Confirm Hermes container is running.
- Confirm skill PR bot container is running.
- Review new learned-skill PRs.
- Confirm backups are being produced.

## Logs

Use Docker logs or Portainer logs for MVP operations.

## Restart

Use Portainer restart actions or:

```bash
mise run local-restart
```

## Learned Skill PRs

Run a one-shot PR creation locally with:

```bash
RUN_ONCE=true bash scripts/create-learned-pr.sh
```

## Backups

Use `mise run backup` after Task 9 adds backup scripts.
```

- [ ] **Step 2: Verify docs mention the required acceptance topics**

Run:

```bash
rtk rg -n "read-only|read-write|learned|Portainer|GH_TOKEN|contents: write|pull_requests: write|mise run local-up|mise run portainer-up" docs README.md
```

Expected: each keyword appears in a relevant document.

- [ ] **Step 3: Commit**

Run:

```bash
rtk git add docs README.md
rtk git commit -m "docs: add local and governance guides"
```

Expected: one docs commit.

---

### Task 7: CI Workflows

**Files:**
- Create: `.github/workflows/ci.yml`
- Create: `.github/workflows/validate-skills.yml`
- Create: `.github/workflows/build-images.yml`
- Create: `.github/workflows/release.yml`
- Create: `.github/workflows/learned-pr-check.yml`

**Interfaces:**
- Consumes: Task 1 mise tasks and tool configuration files.
- Consumes: Task 2 tests and validator.
- Consumes: Task 4 and Task 5 Dockerfiles.
- Produces: CI coverage through mise tasks for ruff, black, taplo, typos, actionlint, zizmor, shellcheck, shfmt, yamlfmt, yamllint, hadolint, gitleaks, compose config, skill validation, tests, image builds, and learned PR checks.

- [ ] **Step 1: Create workflow files**

Create `.github/workflows/ci.yml`:

```yaml
name: CI

on:
  pull_request:
  push:
    branches:
      - main

jobs:
  ci:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: jdx/mise-action@v2
      - name: Run mise CI
        run: mise run ci
```

Create `.github/workflows/validate-skills.yml`:

```yaml
name: Validate Skills

on:
  pull_request:
    paths:
      - "skills/**"
      - "scripts/validate-skills.py"
      - "scripts/validate_skills.py"
      - "tests/test_validate_skills.py"
      - ".github/workflows/validate-skills.yml"

jobs:
  validate-skills:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: jdx/mise-action@v2
      - name: Validate skills
        run: mise run validate-skills
```

Create `.github/workflows/build-images.yml`:

```yaml
name: Build Images

on:
  pull_request:
    paths:
      - "apps/**"
      - "runtime/**"
      - ".github/workflows/build-images.yml"

jobs:
  build-images:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: jdx/mise-action@v2
      - name: Build Hermes image
        run: mise run build:hermes
      - name: Build skill PR bot image
        run: mise run build:skill-pr-bot
```

Create `.github/workflows/release.yml`:

```yaml
name: Release Check

on:
  workflow_dispatch:
  push:
    tags:
      - "v*"

jobs:
  release-check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: jdx/mise-action@v2
      - name: Run release checks
        run: mise run ci
```

Create `.github/workflows/learned-pr-check.yml`:

```yaml
name: Learned Skill PR Check

on:
  pull_request:
    paths:
      - "skills/learned/**"

jobs:
  learned-pr-check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: jdx/mise-action@v2
      - name: Validate learned skills
        run: mise run validate-skills
      - name: Reject obvious secret strings
        run: |
          if grep -RInE "(api[_-]?key|secret|token|password)\s*[:=]\s*['\"][A-Za-z0-9_./+=-]{12,}" skills/learned; then
            echo "Potential secret found in learned skills."
            exit 1
          fi
```

- [ ] **Step 2: Verify workflows locally where possible**

Run:

```bash
rtk mise run lint
rtk mise run test
rtk mise run test:pulumi
rtk mise run validate-skills
rtk mise run compose-config
rtk mise run build:hermes
rtk mise run build:skill-pr-bot
```

Expected: tests pass, skill validation passes, compose config passes, and both images build.

- [ ] **Step 3: Commit**

Run:

```bash
rtk git add .github/workflows
rtk git commit -m "ci: add Hermes platform checks"
```

Expected: one commit containing workflow files.

---

### Task 8: Pulumi, VPS, Portainer Agent, And Stack Files

**Files:**
- Create: `infra/pulumi/Pulumi.yaml`
- Create: `infra/pulumi/package.json`
- Create: `infra/pulumi/tsconfig.json`
- Create: `infra/pulumi/src/config.ts`
- Create: `infra/pulumi/src/cloud-init.ts`
- Create: `infra/pulumi/src/adapters/types.ts`
- Create: `infra/pulumi/src/adapters/provider-api.ts`
- Create: `infra/pulumi/src/adapters/ssh-bootstrap.ts`
- Create: `infra/pulumi/src/index.ts`
- Create: `infra/pulumi/test/cloud-init.test.ts`
- Create: `infra/pulumi/test/adapters.test.ts`
- Generate: `infra/pulumi/pnpm-lock.yaml`
- Create: `runtime/vps/docker-compose.yml`
- Create: `runtime/vps/portainer-agent-compose.yml`
- Create: `runtime/stacks/hermes-stack.yml`
- Create: `runtime/stacks/portainer-stack.yml`
- Create: `docs/PULUMI.md`
- Create: `docs/VPS_SETUP.md`

**Interfaces:**
- Consumes: Task 4 local runtime image contracts.
- Consumes: Task 1 mise tasks `setup`, `test:pulumi`, `lint:infra`, `pulumi:preview`.
- Produces: Pulumi TypeScript project under `infra/pulumi`.
- Produces: zod-validated Pulumi stack config with `adapterMode`, `profile`, `repoUrl`, `branch`, `publicSshKeys`, `portainerAgentPort`, `allowedTcpPorts`, `sshHost`, `sshUser`, and `sshPrivateKeyPath`.
- Produces: exactly two supported VPS adapter modes: `providerApi` for Provider API targets managed by a Pulumi provider package, and `sshBootstrap` for no-Provider-API targets reachable by SSH through `@pulumi/command`.
- Produces: cloud-init user data for Docker, Portainer Agent, and Hermes repo bootstrap.
- Produces: VPS runtime with same mount semantics as local runtime.
- Produces: Portainer Agent endpoint on port `9001`.

- [ ] **Step 1: Create Pulumi TypeScript project**

Create `infra/pulumi/Pulumi.yaml`:

```yaml
name: hermes-platform
description: Hermes Platform VPS bootstrap infrastructure
runtime:
  name: nodejs
  options:
    packagemanager: pnpm
```

Create `infra/pulumi/package.json`:

```json
{
  "name": "@hermes-platform/infra-pulumi",
  "private": true,
  "type": "module",
  "scripts": {
    "typecheck": "tsc --noEmit",
    "test": "vitest run",
    "format": "prettier --write .",
    "format:check": "prettier --check .",
    "preview": "pulumi preview",
    "up": "pulumi up"
  },
  "dependencies": {
    "@pulumi/command": "latest",
    "@pulumi/pulumi": "latest",
    "zod": "latest"
  },
  "devDependencies": {
    "@types/node": "latest",
    "prettier": "latest",
    "tsx": "latest",
    "typescript": "latest",
    "vitest": "latest"
  }
}
```

Create `infra/pulumi/tsconfig.json`:

```json
{
  "compilerOptions": {
    "target": "ES2024",
    "module": "ESNext",
    "moduleResolution": "Bundler",
    "strict": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true,
    "noEmit": true,
    "types": ["node", "vitest/globals"]
  },
  "include": ["src/**/*.ts", "test/**/*.ts"]
}
```

Create `infra/pulumi/src/config.ts`:

```ts
import * as pulumi from "@pulumi/pulumi";
import { z } from "zod";

const ConfigSchema = z.object({
  adapterMode: z.enum(["providerApi", "sshBootstrap"]).default("providerApi"),
  profile: z.string().min(1).default("cto"),
  repoUrl: z.string().url().default("https://github.com/example/hermes-platform.git"),
  branch: z.string().min(1).default("main"),
  publicSshKeys: z.array(z.string().min(1)).default([]),
  portainerAgentPort: z.number().int().positive().default(9001),
  allowedTcpPorts: z.array(z.number().int().positive()).default([22, 9001, 9443]),
  sshHost: z.string().min(1).optional(),
  sshUser: z.string().min(1).default("root"),
  sshPrivateKeyPath: z.string().min(1).optional()
});

export type HermesInfraConfig = z.infer<typeof ConfigSchema>;

export function loadConfig(config = new pulumi.Config()): HermesInfraConfig {
  return ConfigSchema.parse({
    adapterMode: config.get("adapterMode") ?? "providerApi",
    profile: config.get("profile") ?? "cto",
    repoUrl: config.get("repoUrl") ?? "https://github.com/example/hermes-platform.git",
    branch: config.get("branch") ?? "main",
    publicSshKeys: config.getObject<string[]>("publicSshKeys") ?? [],
    portainerAgentPort: config.getNumber("portainerAgentPort") ?? 9001,
    allowedTcpPorts: config.getObject<number[]>("allowedTcpPorts") ?? [22, 9001, 9443],
    sshHost: config.get("sshHost"),
    sshUser: config.get("sshUser") ?? "root",
    sshPrivateKeyPath: config.get("sshPrivateKeyPath")
  });
}
```

Create `infra/pulumi/src/cloud-init.ts`:

```ts
import type { HermesInfraConfig } from "./config";

function renderSshKeys(keys: string[]): string {
  if (keys.length === 0) {
    return "";
  }

  const renderedKeys = keys.map((key) => `      - ${JSON.stringify(key)}`).join("\n");
  return `
    ssh_authorized_keys:
${renderedKeys}`;
}

export function renderCloudInit(config: HermesInfraConfig): string {
  return `#cloud-config
package_update: true
package_upgrade: true
packages:
  - ca-certificates
  - curl
  - git
  - gnupg
  - unattended-upgrades

users:
  - name: hermes
    groups: [sudo]
    shell: /bin/bash
    sudo: ["ALL=(ALL) NOPASSWD:ALL"]${renderSshKeys(config.publicSshKeys)}

write_files:
  - path: /usr/local/bin/hermes-platform-bootstrap.sh
    permissions: "0755"
    owner: root:root
    content: |
      #!/usr/bin/env bash
      set -euo pipefail

      repo_url=${JSON.stringify(config.repoUrl)}
      branch=${JSON.stringify(config.branch)}
      profile=${JSON.stringify(config.profile)}

      install -d -o hermes -g hermes /opt/hermes-platform
      if [ ! -d /opt/hermes-platform/.git ]; then
        git clone --branch "$branch" "$repo_url" /opt/hermes-platform
      else
        git -C /opt/hermes-platform fetch origin "$branch"
        git -C /opt/hermes-platform checkout "$branch"
        git -C /opt/hermes-platform pull --ff-only origin "$branch"
      fi
      chown -R hermes:hermes /opt/hermes-platform
      printf "HERMES_PROFILE=%s\nHERMES_STUB_MODE=true\n" "$profile" > /opt/hermes-platform/.env
      chown hermes:hermes /opt/hermes-platform/.env

      docker compose -f /opt/hermes-platform/runtime/vps/portainer-agent-compose.yml up -d

runcmd:
  - curl -fsSL https://get.docker.com | sh
  - usermod -aG docker hermes
  - /usr/local/bin/hermes-platform-bootstrap.sh
`;
}
```

Create `infra/pulumi/src/adapters/types.ts`:

```ts
import type * as pulumi from "@pulumi/pulumi";

export const SUPPORTED_ADAPTER_MODES = ["providerApi", "sshBootstrap"] as const;

export type AdapterMode = (typeof SUPPORTED_ADAPTER_MODES)[number];

export type AdapterResult = {
  mode: AdapterMode;
  cloudInit: pulumi.Output<string>;
  allowedTcpPorts: pulumi.Output<number[]>;
  portainerAgentPort: pulumi.Output<number>;
  repoUrl: pulumi.Output<string>;
  branch: pulumi.Output<string>;
  bootstrapId?: pulumi.Output<string>;
  operatorMessage: pulumi.Output<string>;
};

export function assertSupportedAdapterMode(value: string): AdapterMode {
  if (SUPPORTED_ADAPTER_MODES.includes(value as AdapterMode)) {
    return value as AdapterMode;
  }

  throw new Error(
    `Unsupported Pulumi adapter mode: ${value}. Supported modes: ${SUPPORTED_ADAPTER_MODES.join(", ")}`
  );
}
```

Create `infra/pulumi/src/adapters/provider-api.ts`:

```ts
import * as pulumi from "@pulumi/pulumi";
import { renderCloudInit } from "../cloud-init";
import type { HermesInfraConfig } from "../config";
import type { AdapterResult } from "./types";

export function createProviderApiAdapter(config: HermesInfraConfig): AdapterResult {
  const cloudInit = renderCloudInit(config);

  return {
    mode: "providerApi",
    cloudInit: pulumi.output(cloudInit),
    allowedTcpPorts: pulumi.output(config.allowedTcpPorts),
    portainerAgentPort: pulumi.output(config.portainerAgentPort),
    repoUrl: pulumi.output(config.repoUrl),
    branch: pulumi.output(config.branch),
    operatorMessage: pulumi.output(
      "Provider API target selected. Provider resources must live in infra/pulumi/src/adapters/provider-api.ts and pass cloudInit as instance user data."
    )
  };
}
```

Create `infra/pulumi/src/adapters/ssh-bootstrap.ts`:

```ts
import * as command from "@pulumi/command";
import * as pulumi from "@pulumi/pulumi";
import { readFileSync } from "node:fs";
import { renderCloudInit } from "../cloud-init";
import type { HermesInfraConfig } from "../config";
import type { AdapterResult } from "./types";

function requireSshValue(name: string, value: string | undefined): string {
  if (value && value.length > 0) {
    return value;
  }

  throw new Error(`adapterMode=sshBootstrap requires Pulumi config '${name}'.`);
}

function renderRemoteBootstrapCommand(config: HermesInfraConfig): string {
  const repoUrl = JSON.stringify(config.repoUrl);
  const branch = JSON.stringify(config.branch);
  const profile = JSON.stringify(config.profile);

  return `set -euo pipefail
if ! command -v docker >/dev/null 2>&1; then
  curl -fsSL https://get.docker.com | sh
fi
if ! id hermes >/dev/null 2>&1; then
  useradd --create-home --shell /bin/bash hermes
fi
usermod -aG docker hermes
install -d -o hermes -g hermes /opt/hermes-platform
if [ ! -d /opt/hermes-platform/.git ]; then
  git clone --branch ${branch} ${repoUrl} /opt/hermes-platform
else
  git -C /opt/hermes-platform fetch origin ${branch}
  git -C /opt/hermes-platform checkout ${branch}
  git -C /opt/hermes-platform pull --ff-only origin ${branch}
fi
chown -R hermes:hermes /opt/hermes-platform
printf "HERMES_PROFILE=%s\\nHERMES_STUB_MODE=true\\n" ${profile} > /opt/hermes-platform/.env
chown hermes:hermes /opt/hermes-platform/.env
docker compose -f /opt/hermes-platform/runtime/vps/portainer-agent-compose.yml up -d
`;
}

export function createSshBootstrapAdapter(config: HermesInfraConfig): AdapterResult {
  const host = requireSshValue("sshHost", config.sshHost);
  const privateKeyPath = requireSshValue("sshPrivateKeyPath", config.sshPrivateKeyPath);
  const bootstrap = new command.remote.Command("hermes-ssh-bootstrap", {
    connection: {
      host,
      user: config.sshUser,
      privateKey: readFileSync(privateKeyPath, "utf8")
    },
    create: renderRemoteBootstrapCommand(config)
  });

  return {
    mode: "sshBootstrap",
    cloudInit: pulumi.output(renderCloudInit(config)),
    allowedTcpPorts: pulumi.output(config.allowedTcpPorts),
    portainerAgentPort: pulumi.output(config.portainerAgentPort),
    repoUrl: pulumi.output(config.repoUrl),
    branch: pulumi.output(config.branch),
    bootstrapId: bootstrap.id,
    operatorMessage: pulumi.output(`SSH bootstrap target selected: ${host}`)
  };
}
```

Create `infra/pulumi/src/index.ts`:

```ts
import { loadConfig } from "./config";
import { createProviderApiAdapter } from "./adapters/provider-api";
import { createSshBootstrapAdapter } from "./adapters/ssh-bootstrap";
import { assertSupportedAdapterMode } from "./adapters/types";

const config = loadConfig();
const adapterMode = assertSupportedAdapterMode(config.adapterMode);
const adapter =
  adapterMode === "providerApi"
    ? createProviderApiAdapter(config)
    : createSshBootstrapAdapter(config);

export const adapterModeName = adapter.mode;
export const hermesProfile = config.profile;
export const allowedTcpPorts = adapter.allowedTcpPorts;
export const portainerAgentPort = adapter.portainerAgentPort;
export const repoUrl = adapter.repoUrl;
export const branch = adapter.branch;
export const cloudInit = adapter.cloudInit;
export const sshBootstrapId = adapter.bootstrapId;
export const operatorMessage = adapter.operatorMessage;
```

Create `infra/pulumi/test/cloud-init.test.ts`:

```ts
import { describe, expect, it } from "vitest";
import { renderCloudInit } from "../src/cloud-init";
import type { HermesInfraConfig } from "../src/config";

function baseConfig(overrides: Partial<HermesInfraConfig> = {}): HermesInfraConfig {
  return {
    adapterMode: "providerApi",
    profile: "cto",
    repoUrl: "https://github.com/example/hermes-platform.git",
    branch: "main",
    publicSshKeys: [],
    portainerAgentPort: 9001,
    allowedTcpPorts: [22, 9001, 9443],
    sshUser: "root",
    ...overrides
  };
}

describe("renderCloudInit", () => {
  it("installs Docker and starts the Portainer Agent stack", () => {
    const rendered = renderCloudInit(baseConfig());

    expect(rendered).toContain("https://get.docker.com");
    expect(rendered).toContain("runtime/vps/portainer-agent-compose.yml up -d");
  });

  it("renders SSH public keys when provided", () => {
    const rendered = renderCloudInit(
      baseConfig({ publicSshKeys: ["ssh-ed25519 example hermes@example"] })
    );

    expect(rendered).toContain("ssh_authorized_keys");
    expect(rendered).toContain("ssh-ed25519 example hermes@example");
  });
});
```

Create `infra/pulumi/test/adapters.test.ts`:

```ts
import { describe, expect, it } from "vitest";
import { assertSupportedAdapterMode, SUPPORTED_ADAPTER_MODES } from "../src/adapters/types";

describe("Pulumi VPS adapter modes", () => {
  it("allows only providerApi and sshBootstrap", () => {
    expect(SUPPORTED_ADAPTER_MODES).toEqual(["providerApi", "sshBootstrap"]);
    expect(assertSupportedAdapterMode("providerApi")).toBe("providerApi");
    expect(assertSupportedAdapterMode("sshBootstrap")).toBe("sshBootstrap");
  });

  it("rejects unsupported target management modes", () => {
    expect(() => assertSupportedAdapterMode("manualInventory")).toThrow(
      "Unsupported Pulumi adapter mode"
    );
    expect(() => assertSupportedAdapterMode("dynamicProvider")).toThrow(
      "Unsupported Pulumi adapter mode"
    );
  });
});
```

- [ ] **Step 2: Install Pulumi dependencies and verify**

Run:

```bash
rtk mise run setup
rtk mise run test:pulumi
rtk mise run lint:infra
```

Expected: `pnpm --dir infra/pulumi install` creates `infra/pulumi/pnpm-lock.yaml`, vitest passes, and TypeScript typecheck / format check pass.

- [ ] **Step 3: Create VPS compose files**

Create `runtime/vps/docker-compose.yml`:

```yaml
services:
  hermes:
    build:
      context: ../../apps/hermes
    restart: unless-stopped
    env_file:
      - path: ../../.env
        required: false
    volumes:
      - ../../skills/core:/opt/hermes/skills/core:ro
      - ../../skills/team:/opt/hermes/skills/team:ro
      - ../../skills/learned:/var/hermes/skills/learned:rw
      - ../../profiles:/opt/hermes/profiles:ro
      - hermes_home:/home/hermes/.hermes
      - hermes_data:/var/hermes/data
    environment:
      HERMES_PROFILE: ${HERMES_PROFILE:-cto}
      HERMES_HOME: /home/hermes/.hermes
      HERMES_STUB_MODE: ${HERMES_STUB_MODE:-true}

  skill-pr-bot:
    build:
      context: ../../apps/skill-pr-bot
    restart: unless-stopped
    env_file:
      - path: ../../.env
        required: false
    volumes:
      - ../..:/repo:rw
    working_dir: /repo
    environment:
      CHECK_INTERVAL_SECONDS: ${CHECK_INTERVAL_SECONDS:-1800}
      LEARNED_SKILLS_PATH: ${LEARNED_SKILLS_PATH:-skills/learned}
      PR_BASE_BRANCH: ${PR_BASE_BRANCH:-main}

volumes:
  hermes_home:
  hermes_data:
```

Create `runtime/vps/portainer-agent-compose.yml`:

```yaml
services:
  portainer-agent:
    image: portainer/agent:latest
    container_name: portainer-agent
    restart: unless-stopped
    ports:
      - "9001:9001"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - /var/lib/docker/volumes:/var/lib/docker/volumes
```

Create `runtime/stacks/hermes-stack.yml`:

```yaml
services:
  hermes:
    image: ${HERMES_IMAGE:-hermes-platform/hermes:latest}
    restart: unless-stopped
    env_file:
      - path: .env
        required: false
    volumes:
      - ./skills/core:/opt/hermes/skills/core:ro
      - ./skills/team:/opt/hermes/skills/team:ro
      - ./skills/learned:/var/hermes/skills/learned:rw
      - ./profiles:/opt/hermes/profiles:ro
      - hermes_home:/home/hermes/.hermes
      - hermes_data:/var/hermes/data
    environment:
      HERMES_PROFILE: ${HERMES_PROFILE:-cto}
      HERMES_HOME: /home/hermes/.hermes
      HERMES_STUB_MODE: ${HERMES_STUB_MODE:-true}

  skill-pr-bot:
    image: ${SKILL_PR_BOT_IMAGE:-hermes-platform/skill-pr-bot:latest}
    restart: unless-stopped
    env_file:
      - path: .env
        required: false
    volumes:
      - ./:/repo:rw
    working_dir: /repo
    environment:
      CHECK_INTERVAL_SECONDS: ${CHECK_INTERVAL_SECONDS:-1800}
      LEARNED_SKILLS_PATH: ${LEARNED_SKILLS_PATH:-skills/learned}
      PR_BASE_BRANCH: ${PR_BASE_BRANCH:-main}

volumes:
  hermes_home:
  hermes_data:
```

Create `runtime/stacks/portainer-stack.yml`:

```yaml
services:
  portainer:
    image: portainer/portainer-ce:latest
    restart: unless-stopped
    ports:
      - "9000:9000"
      - "9443:9443"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - portainer_data:/data

volumes:
  portainer_data:
```

- [ ] **Step 4: Create Pulumi and VPS setup docs**

Create `docs/PULUMI.md`:

```markdown
# Pulumi

Hermes Platform uses Pulumi instead of Terraform. Infrastructure code lives in
`infra/pulumi` and uses TypeScript on the Node.js runtime.

## Tools

All execution goes through mise:

```bash
mise run setup
mise run test:pulumi
mise run pulumi:login-local
mise run pulumi:preview
```

## Stack Config

Set stack configuration with Pulumi:

```bash
STACK=dev mise run pulumi:stack-init
pulumi -C infra/pulumi config set profile cto
pulumi -C infra/pulumi config set adapterMode providerApi
pulumi -C infra/pulumi config set repoUrl https://github.com/YOUR_ORG/hermes-platform.git
pulumi -C infra/pulumi config set branch main
pulumi -C infra/pulumi config set --path 'publicSshKeys[0]' 'ssh-ed25519 AAAA... user@example'
```

## Provider Policy

Hermes Platform supports exactly two VPS management adapter modes.

1. `providerApi`: use this when the target has a Provider API. Add the concrete
   Pulumi provider package in `infra/pulumi/package.json`, then implement that
   provider's resource creation inside `infra/pulumi/src/adapters/provider-api.ts`.
2. `sshBootstrap`: use this when the target has no Provider API but does expose
   SSH. Configure `sshHost`, `sshUser`, and `sshPrivateKeyPath`; Pulumi will use
   `@pulumi/command` to bootstrap Docker, clone the repo, and start the
   Portainer Agent.

The following target modes are out of scope for this plan: manual inventory
management, browser-only control panels, Terraform adapters, Pulumi dynamic
providers as the primary path, and VPS targets with neither Provider API nor
SSH.

Do not create `infra/terraform`.
```

Create `docs/VPS_SETUP.md`:

```markdown
# VPS Setup

## Management VPS

1. Install Docker and Docker Compose v2.
2. Deploy Portainer CE with `runtime/stacks/portainer-stack.yml`.
3. Open Portainer on port `9443`.
4. Store repository secrets in `.env` on the server; do not commit `.env`.

## Pulumi Preview

Before provisioning a host, inspect the bootstrap output:

```bash
mise run pulumi:preview
```

## Hermes VPS

1. Install Docker and Docker Compose v2.
2. Clone the repository.
3. Copy `.env.example` to `.env` and fill runtime secrets.
4. Start the Portainer Agent:

   ```bash
   mise run portainer-agent-up
   ```

5. Register the agent from the management Portainer instance.
6. Deploy `runtime/stacks/hermes-stack.yml` as a Git-backed stack.

## Redeploy

Use Portainer Git stack redeploy or a Portainer webhook after merging reviewed
changes to the base branch.
```

- [ ] **Step 5: Verify VPS compose and Pulumi files**

Run:

```bash
rtk mise run test:pulumi
rtk mise run lint:infra
rtk mise run pulumi:preview
rtk mise run compose-config
```

Expected: Pulumi unit tests pass, Pulumi TypeScript checks pass, `pulumi preview` renders outputs without applying infrastructure, and all compose configs render successfully.

- [ ] **Step 6: Commit**

Run:

```bash
rtk git add infra/pulumi runtime/vps runtime/stacks docs/PULUMI.md docs/VPS_SETUP.md
rtk git commit -m "feat: add Pulumi VPS and Portainer assets"
```

Expected: one commit containing Pulumi infrastructure, VPS runtime assets, and docs.

---

### Task 9: Backup, Restore, Sync, And Promotion Scripts

**Files:**
- Create: `scripts/backup.sh`
- Create: `scripts/restore.sh`
- Create: `scripts/sync-learned-skills.sh`
- Create: `scripts/promote-skill.sh`
- Create: `tests/test_operations_scripts.sh`
- Modify: `docs/OPERATIONS.md`
- Modify: `docs/SKILL_GOVERNANCE.md`

**Interfaces:**
- Consumes: `skills/learned`, Docker volumes named `hermes_home`, `hermes_data`, and `portainer_data`.
- Produces: backup tarballs under `backups/`.
- Produces: promotion command `scripts/promote-skill.sh SOURCE TARGET_LAYER TARGET_RELATIVE_PATH`.

- [ ] **Step 1: Write failing operations script test**

Create `tests/test_operations_scripts.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"

bash -n "$ROOT/scripts/backup.sh"
bash -n "$ROOT/scripts/restore.sh"
bash -n "$ROOT/scripts/sync-learned-skills.sh"
bash -n "$ROOT/scripts/promote-skill.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/skills/learned/examples" "$TMP/skills/team/engineering" "$TMP/skills/catalog"
cat > "$TMP/skills/learned/examples/promote-me.md" <<'EOF'
---
id: promote-me
title: Promote Me
version: 0.1.0
layer: learned
owner: hermes
tags:
  - test
risk: low
status: draft
---

# Purpose

Test.
EOF
cat > "$TMP/skills/catalog/catalog.yaml" <<'EOF'
skills: []
EOF

(cd "$TMP" && "$ROOT/scripts/promote-skill.sh" skills/learned/examples/promote-me.md team engineering/promote-me.md)
test -f "$TMP/skills/team/engineering/promote-me.md"
grep "layer: team" "$TMP/skills/team/engineering/promote-me.md"
```

Run:

```bash
rtk chmod +x tests/test_operations_scripts.sh
rtk mise run test:ops
```

Expected: fail because scripts do not exist.

- [ ] **Step 2: Implement scripts**

Create `scripts/backup.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
BACKUP_DIR="${BACKUP_DIR:-$ROOT/backups}"
TS="$(date +%Y%m%d-%H%M%S)"
ARCHIVE="$BACKUP_DIR/hermes-backup-$TS.tar.gz"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$BACKUP_DIR"
mkdir -p "$TMP/repo" "$TMP/volumes"

cp -a "$ROOT/skills/learned" "$TMP/repo/learned"

backup_volume() {
  local volume="$1"
  local output="$TMP/volumes/$volume.tar.gz"
  if command -v docker >/dev/null 2>&1 && docker volume inspect "$volume" >/dev/null 2>&1; then
    docker run --rm \
      -v "$volume:/volume:ro" \
      -v "$TMP/volumes:/backup" \
      ubuntu:latest \
      tar -czf "/backup/$volume.tar.gz" -C /volume .
  else
    printf "volume %s not available on this host\n" "$volume" > "$output.skipped"
  fi
}

backup_volume hermes_home
backup_volume hermes_data
backup_volume portainer_data

cat > "$TMP/manifest.txt" <<EOF
created_at=$TS
repo_root=$ROOT
includes=skills/learned,hermes_home,hermes_data,portainer_data
EOF

tar -czf "$ARCHIVE" -C "$TMP" .

printf "%s\n" "$ARCHIVE"
```

Create `scripts/restore.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: scripts/restore.sh path/to/hermes-backup.tar.gz" >&2
  exit 2
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
ARCHIVE="$1"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

test -f "$ARCHIVE"
tar -xzf "$ARCHIVE" -C "$TMP"

if [ -d "$TMP/repo/learned" ]; then
  mkdir -p "$ROOT/skills"
  rm -rf "$ROOT/skills/learned"
  cp -a "$TMP/repo/learned" "$ROOT/skills/learned"
fi

restore_volume() {
  local volume="$1"
  local archive="$TMP/volumes/$volume.tar.gz"
  if [ ! -f "$archive" ]; then
    return 0
  fi
  if ! command -v docker >/dev/null 2>&1; then
    echo "docker is required to restore volume $volume" >&2
    return 1
  fi
  docker volume create "$volume" >/dev/null
  docker run --rm \
    -v "$volume:/volume" \
    -v "$TMP/volumes:/backup:ro" \
    ubuntu:latest \
    bash -lc "rm -rf /volume/* && tar -xzf /backup/$volume.tar.gz -C /volume"
}

restore_volume hermes_home
restore_volume hermes_data
restore_volume portainer_data
```

Create `scripts/sync-learned-skills.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
SOURCE="${1:-$ROOT/skills/learned}"
DESTINATION="${2:-$ROOT/skills/learned}"

test -d "$SOURCE"
mkdir -p "$DESTINATION"
rsync -a --delete "$SOURCE"/ "$DESTINATION"/
```

Create `scripts/promote-skill.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 3 ]; then
  echo "Usage: scripts/promote-skill.sh SOURCE_SKILL TARGET_LAYER TARGET_RELATIVE_PATH" >&2
  exit 2
fi

SOURCE="$1"
TARGET_LAYER="$2"
TARGET_RELATIVE_PATH="$3"

case "$TARGET_LAYER" in
  core|team) ;;
  *)
    echo "TARGET_LAYER must be core or team" >&2
    exit 2
    ;;
esac

test -f "$SOURCE"
TARGET="skills/$TARGET_LAYER/$TARGET_RELATIVE_PATH"
mkdir -p "$(dirname "$TARGET")"

python - "$SOURCE" "$TARGET" "$TARGET_LAYER" <<'PY'
from pathlib import Path
import sys

source = Path(sys.argv[1])
target = Path(sys.argv[2])
layer = sys.argv[3]
text = source.read_text(encoding="utf-8")
if "\nlayer: learned\n" in text:
    text = text.replace("\nlayer: learned\n", f"\nlayer: {layer}\n", 1)
if "\nstatus: draft\n" in text:
    text = text.replace("\nstatus: draft\n", "\nstatus: active\n", 1)
target.write_text(text, encoding="utf-8")
PY

echo "Promoted $SOURCE to $TARGET"
echo "Update skills/catalog/catalog.yaml and run: mise run validate-skills"
```

- [ ] **Step 3: Update docs with script commands**

Append to `docs/OPERATIONS.md`:

```markdown

## Backup

```bash
mise run backup
```

The command writes `backups/hermes-backup-YYYYmmdd-HHMMSS.tar.gz`.

## Restore

```bash
BACKUP_FILE=backups/hermes-backup-YYYYmmdd-HHMMSS.tar.gz mise run restore
```
```

Append to `docs/SKILL_GOVERNANCE.md`:

```markdown

## Promotion Helper

Promote a reviewed learned skill to team:

```bash
scripts/promote-skill.sh skills/learned/examples/local-debugging.md team engineering/local-debugging.md
```

After promotion, update `skills/catalog/catalog.yaml` and run:

```bash
mise run validate-skills
```
```

- [ ] **Step 4: Verify scripts**

Run:

```bash
rtk chmod +x scripts/backup.sh scripts/restore.sh scripts/sync-learned-skills.sh scripts/promote-skill.sh tests/test_operations_scripts.sh
rtk mise run test:ops
rtk mise run backup
```

Expected: shell tests pass and backup prints a `backups/hermes-backup-*.tar.gz` path.

- [ ] **Step 5: Commit**

Run:

```bash
rtk git add scripts/backup.sh scripts/restore.sh scripts/sync-learned-skills.sh scripts/promote-skill.sh tests/test_operations_scripts.sh docs/OPERATIONS.md docs/SKILL_GOVERNANCE.md
rtk git commit -m "feat: add Hermes operations scripts"
```

Expected: one commit containing operations scripts and docs updates.

---

### Task 10: Monitoring Runtime

**Files:**
- Create: `runtime/monitoring/uptime-kuma-compose.yml`
- Create: `runtime/monitoring/loki-grafana-compose.yml`
- Create: `runtime/stacks/monitoring-stack.yml`
- Modify: `docs/OPERATIONS.md`

**Interfaces:**
- Produces: MVP Uptime Kuma compose.
- Produces: v0.2 Loki and Grafana compose.
- Produces: Portainer-compatible monitoring stack.

- [ ] **Step 1: Create monitoring compose files**

Create `runtime/monitoring/uptime-kuma-compose.yml`:

```yaml
services:
  uptime-kuma:
    image: louislam/uptime-kuma:latest
    container_name: hermes-uptime-kuma
    restart: unless-stopped
    ports:
      - "3001:3001"
    volumes:
      - uptime_kuma_data:/app/data

volumes:
  uptime_kuma_data:
```

Create `runtime/monitoring/loki-grafana-compose.yml`:

```yaml
services:
  loki:
    image: grafana/loki:latest
    container_name: hermes-loki
    restart: unless-stopped
    ports:
      - "3100:3100"
    command: -config.file=/etc/loki/local-config.yaml

  grafana:
    image: grafana/grafana:latest
    container_name: hermes-grafana
    restart: unless-stopped
    ports:
      - "3000:3000"
    volumes:
      - grafana_data:/var/lib/grafana
    environment:
      GF_SECURITY_ADMIN_USER: ${GRAFANA_ADMIN_USER:-admin}
      GF_SECURITY_ADMIN_PASSWORD: ${GRAFANA_ADMIN_PASSWORD:-admin}

volumes:
  grafana_data:
```

Create `runtime/stacks/monitoring-stack.yml`:

```yaml
services:
  uptime-kuma:
    image: louislam/uptime-kuma:latest
    restart: unless-stopped
    ports:
      - "3001:3001"
    volumes:
      - uptime_kuma_data:/app/data

  loki:
    image: grafana/loki:latest
    restart: unless-stopped
    ports:
      - "3100:3100"
    command: -config.file=/etc/loki/local-config.yaml

  grafana:
    image: grafana/grafana:latest
    restart: unless-stopped
    ports:
      - "3000:3000"
    volumes:
      - grafana_data:/var/lib/grafana
    environment:
      GF_SECURITY_ADMIN_USER: ${GRAFANA_ADMIN_USER:-admin}
      GF_SECURITY_ADMIN_PASSWORD: ${GRAFANA_ADMIN_PASSWORD:-admin}

volumes:
  uptime_kuma_data:
  grafana_data:
```

- [ ] **Step 2: Update operations docs**

Append to `docs/OPERATIONS.md`:

```markdown

## Monitoring

Start MVP monitoring:

```bash
mise run monitoring:uptime-up
```

Start log dashboard services:

```bash
mise run monitoring:logs-up
```

Monitor these checks:

- Hermes container up/down.
- Skill PR bot container up/down.
- Learned skill PR count.
- Restart count.
- Disk usage.
- Memory usage.
```

- [ ] **Step 3: Verify monitoring compose files**

Run:

```bash
rtk mise run compose-config
```

Expected: all compose configs render successfully.

- [ ] **Step 4: Commit**

Run:

```bash
rtk git add runtime/monitoring runtime/stacks/monitoring-stack.yml docs/OPERATIONS.md
rtk git commit -m "feat: add Hermes monitoring stack"
```

Expected: one commit containing monitoring assets.

---

### Task 11: Final MVP Verification And Release Readiness

**Files:**
- Modify only files required by verification failures discovered in this task.

**Interfaces:**
- Consumes: Tasks 1 through 10.
- Produces: evidence that MVP acceptance criteria are met or names the exact external dependency blocking verification.

- [ ] **Step 1: Run static verification**

Run:

```bash
rtk mise run lint
rtk mise run test
rtk mise run test:pulumi
rtk mise run validate-skills
rtk mise run compose-config
rtk mise run test:entrypoint
rtk mise run test:skill-pr-bot
rtk mise run test:ops
```

Expected: all commands pass.

- [ ] **Step 2: Run Docker build verification**

Run:

```bash
rtk mise run build:hermes
rtk mise run build:skill-pr-bot
```

Expected: both images build.

- [ ] **Step 3: Run local stack verification when Docker is available**

Run:

```bash
rtk mise run local-smoke
```

Expected: stack starts, `hermes` service is running, learned is writable, core/team symlinks exist, and stack stops cleanly.

- [ ] **Step 4: Verify Portainer compose when Docker is available**

Run:

```bash
rtk mise run portainer-smoke
```

Expected: Portainer service starts and stops cleanly.

- [ ] **Step 5: Verify design coverage**

Run:

```bash
rtk rg -n "skills/core|skills/team|skills/learned|Portainer|skill-pr-bot|validate-skills|backup|Uptime Kuma|Loki|Grafana|contents: write|pull_requests: write" README.md docs runtime apps scripts skills profiles mcp .github
```

Expected: each architecture, governance, runtime, security, monitoring, backup, and CI topic appears in concrete files.

- [ ] **Step 6: Commit verification fixes**

If verification required fixes, commit only those fixes:

```bash
rtk git add <fixed-files>
rtk git commit -m "fix: complete Hermes platform verification"
```

Expected: no commit is created if no files changed.

- [ ] **Step 7: Prepare PR summary**

Use this PR summary structure:

```markdown
Summary
- Added Hermes Platform OSS starter structure for local Docker, Portainer CE, profiles, skill layers, learned-skill PR automation, CI, VPS assets, monitoring, backup, and docs.

問題点
- The repository only had the design document and minimal README, so agents could not safely run the platform or validate learned-skill governance.

変更内容
- Added Docker Compose runtimes for local, VPS, Portainer, and monitoring.
- Added Hermes container startup contract with read-only core/team skills and writable learned skills.
- Added learned-skill PR bot with dry-run and one-shot modes.
- Added skill validator, tests, sample skills, catalog, profiles, MCP policies, CI workflows, backup/restore, and promotion helpers.

テストしたこと
- `mise run lint`
- `mise run test`
- `mise run test:pulumi`
- `mise run validate-skills`
- `mise run compose-config`
- `mise run build:hermes`
- `mise run build:skill-pr-bot`
- Local stack and Portainer start/stop checks when Docker is available.
```

Expected: PR body is ready and contains verification outcomes from this task.

---

### Task 12: Release Hardening

**Files:**
- Create: `renovate.json`
- Create: `.github/workflows/release-hardening.yml`
- Modify: `docs/SECURITY.md`
- Modify: `docs/OPERATIONS.md`

**Interfaces:**
- Consumes: Task 1 mise release tasks `release:scan` and `release:sbom`.
- Consumes: Task 4 and Task 5 Docker images.
- Produces: Renovate dependency update policy.
- Produces: GHCR image publish, Trivy scans, Syft SBOM artifacts, Cosign keyless signing, and SLSA container provenance for tagged releases.

- [ ] **Step 1: Create Renovate policy**

Create `renovate.json`:

```json
{
  "$schema": "https://docs.renovatebot.com/renovate-schema.json",
  "extends": [
    "config:recommended",
    ":dependencyDashboard"
  ],
  "labels": [
    "dependencies"
  ],
  "enabledManagers": [
    "docker-compose",
    "dockerfile",
    "github-actions",
    "mise",
    "pep621",
    "uv"
  ],
  "packageRules": [
    {
      "description": "Group GitHub Actions updates",
      "matchManagers": [
        "github-actions"
      ],
      "groupName": "github-actions"
    },
    {
      "description": "Group container image updates",
      "matchManagers": [
        "dockerfile",
        "docker-compose"
      ],
      "groupName": "container-images"
    },
    {
      "description": "Group Python dependency updates",
      "matchManagers": [
        "pep621",
        "uv"
      ],
      "groupName": "python-dependencies"
    },
    {
      "description": "Group mise tool updates",
      "matchManagers": [
        "mise"
      ],
      "groupName": "mise-tools"
    }
  ]
}
```

- [ ] **Step 2: Create release hardening workflow**

Create `.github/workflows/release-hardening.yml`:

```yaml
name: Release Hardening

on:
  workflow_dispatch:
  push:
    tags:
      - "v*"

permissions:
  contents: read
  id-token: write
  packages: write

jobs:
  publish-scan-sign:
    name: Publish, scan, SBOM, and sign
    runs-on: ubuntu-latest
    outputs:
      hermes_image: ${{ steps.images.outputs.hermes_image }}
      hermes_digest: ${{ steps.images.outputs.hermes_digest }}
      skill_pr_bot_image: ${{ steps.images.outputs.skill_pr_bot_image }}
      skill_pr_bot_digest: ${{ steps.images.outputs.skill_pr_bot_digest }}
    steps:
      - uses: actions/checkout@v4
      - uses: jdx/mise-action@v2
      - name: Login to GHCR
        run: echo "${{ github.token }}" | docker login ghcr.io -u "${{ github.actor }}" --password-stdin
      - name: Build and push images
        id: images
        env:
          REF_NAME: ${{ github.ref_name }}
          REPOSITORY_OWNER: ${{ github.repository_owner }}
          SHA: ${{ github.sha }}
        run: |
          set -euo pipefail
          owner="$(printf "%s" "$REPOSITORY_OWNER" | tr '[:upper:]' '[:lower:]')"
          tag="${REF_NAME:-manual}-${SHA::12}"
          hermes_image="ghcr.io/${owner}/hermes-platform-hermes"
          skill_pr_bot_image="ghcr.io/${owner}/hermes-platform-skill-pr-bot"

          docker build -t "${hermes_image}:${tag}" apps/hermes
          docker build -t "${skill_pr_bot_image}:${tag}" apps/skill-pr-bot
          docker push "${hermes_image}:${tag}"
          docker push "${skill_pr_bot_image}:${tag}"

          hermes_digest="$(docker buildx imagetools inspect "${hermes_image}:${tag}" | awk '/Digest:/ {print $2; exit}')"
          skill_pr_bot_digest="$(docker buildx imagetools inspect "${skill_pr_bot_image}:${tag}" | awk '/Digest:/ {print $2; exit}')"

          echo "hermes_image=${hermes_image}" >> "$GITHUB_OUTPUT"
          echo "hermes_digest=${hermes_digest}" >> "$GITHUB_OUTPUT"
          echo "skill_pr_bot_image=${skill_pr_bot_image}" >> "$GITHUB_OUTPUT"
          echo "skill_pr_bot_digest=${skill_pr_bot_digest}" >> "$GITHUB_OUTPUT"
      - name: Scan images and filesystem
        env:
          HERMES_REF: ${{ steps.images.outputs.hermes_image }}@${{ steps.images.outputs.hermes_digest }}
          SKILL_PR_BOT_REF: ${{ steps.images.outputs.skill_pr_bot_image }}@${{ steps.images.outputs.skill_pr_bot_digest }}
        run: |
          set -euo pipefail
          trivy image "$HERMES_REF"
          trivy image "$SKILL_PR_BOT_REF"
          trivy fs .
      - name: Generate SBOMs
        env:
          HERMES_REF: ${{ steps.images.outputs.hermes_image }}@${{ steps.images.outputs.hermes_digest }}
          SKILL_PR_BOT_REF: ${{ steps.images.outputs.skill_pr_bot_image }}@${{ steps.images.outputs.skill_pr_bot_digest }}
        run: |
          set -euo pipefail
          mkdir -p dist/sbom
          syft "$HERMES_REF" -o spdx-json=dist/sbom/hermes.spdx.json
          syft "$SKILL_PR_BOT_REF" -o spdx-json=dist/sbom/skill-pr-bot.spdx.json
      - uses: actions/upload-artifact@v4
        with:
          name: sbom
          path: dist/sbom/*.spdx.json
      - name: Keyless sign images with Cosign
        env:
          HERMES_REF: ${{ steps.images.outputs.hermes_image }}@${{ steps.images.outputs.hermes_digest }}
          SKILL_PR_BOT_REF: ${{ steps.images.outputs.skill_pr_bot_image }}@${{ steps.images.outputs.skill_pr_bot_digest }}
        run: |
          set -euo pipefail
          cosign sign --yes "$HERMES_REF"
          cosign sign --yes "$SKILL_PR_BOT_REF"

  provenance-hermes:
    name: SLSA provenance for Hermes image
    needs:
      - publish-scan-sign
    permissions:
      actions: read
      id-token: write
      packages: write
    uses: slsa-framework/slsa-github-generator/.github/workflows/generator_container_slsa3.yml@main
    with:
      image: ${{ needs.publish-scan-sign.outputs.hermes_image }}
      digest: ${{ needs.publish-scan-sign.outputs.hermes_digest }}

  provenance-skill-pr-bot:
    name: SLSA provenance for skill PR bot image
    needs:
      - publish-scan-sign
    permissions:
      actions: read
      id-token: write
      packages: write
    uses: slsa-framework/slsa-github-generator/.github/workflows/generator_container_slsa3.yml@main
    with:
      image: ${{ needs.publish-scan-sign.outputs.skill_pr_bot_image }}
      digest: ${{ needs.publish-scan-sign.outputs.skill_pr_bot_digest }}
```

- [ ] **Step 3: Document release hardening**

Append to `docs/SECURITY.md`:

```markdown

## Release Hardening

Tagged releases publish GHCR images, scan them with Trivy, generate Syft SBOMs,
sign image digests with Cosign keyless signing, and generate SLSA container
provenance.

Before announcing an OSS release:

1. Run `mise run ci`.
2. Run `mise run release:scan`.
3. Run `mise run release:sbom`.
4. Confirm `.github/workflows/release-hardening.yml` completed successfully.
5. Replace mutable `latest` defaults with reviewed immutable image digests in
   deployment examples.
```

Append to `docs/OPERATIONS.md`:

```markdown

## Dependency Updates

Renovate opens reviewed dependency update PRs for GitHub Actions, Docker images,
Python dependencies, uv lockfiles, and mise-managed tools. Merge dependency
updates only after `mise run ci` passes.
```

- [ ] **Step 4: Verify release hardening files**

Run:

```bash
rtk mise run lint
rtk mise run release:scan
rtk mise run release:sbom
rtk test -f renovate.json
rtk test -f .github/workflows/release-hardening.yml
```

Expected: static checks pass, release scans pass, SBOM files are generated under `dist/sbom`, and release hardening files exist.

- [ ] **Step 5: Commit**

Run:

```bash
rtk git add renovate.json .github/workflows/release-hardening.yml docs/SECURITY.md docs/OPERATIONS.md
rtk git commit -m "ci: add release hardening workflow"
```

Expected: one commit containing release hardening policy, workflow, and docs.

---

## Self-Review Checklist For The Implementing Agent

- Every MVP acceptance criterion in `Hermes_Platform_OSS_Design.md` Section 19 maps to Tasks 1 through 7 and Task 11.
- Goal D release hardening is isolated in Task 12 and is not required for MVP acceptance.
- `mise run portainer-up` is created in Task 1 and backed by `runtime/local/portainer-compose.yml` in Task 4.
- `mise run local-up` is created in Task 1 and backed by `runtime/local/docker-compose.yml` in Task 4.
- `mise run lint` covers ruff, black, taplo, typos, actionlint, zizmor, shellcheck, shfmt, yamlfmt, yamllint, hadolint, and gitleaks.
- Core and team read-only mounts are present in local, VPS, and stack compose files.
- Learned read-write mounts are present in local, VPS, and stack compose files.
- Learned-skill PR creation is available through `apps/skill-pr-bot/main.sh` and `scripts/create-learned-pr.sh`.
- Skill frontmatter validation is covered by pytest and CI.
- Portainer docs explain logs and restart usage.
- `.env` is ignored and `.env.example` is committed.
- Learned-to-team/core promotion is documented and scripted.
- No task requires a production deploy.
- No task commits secrets.
