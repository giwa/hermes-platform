# Hermes Platform OSS 設計書

Version: 0.1.0  
Target: Coding Agent 実装用  
Scope: Local Docker / VPS / Portainer CE / Pulumi IaC / Hermes / Skill 自動改善 / GitHub PR 運用

---

## 1. 目的

Hermes Platform は、Hermes Agent を企業内で安全かつ継続的に運用するための OSS スターター基盤である。

目的は以下。

1. Hermes をローカル・VPS・複数サーバーで同じ構成で動かす。
2. Portainer CE を使い、Docker Compose Stack と複数 Docker Host を管理する。
3. Hermes の self-improving skill を活かしつつ、標準 Skill は Git 管理で保護する。
4. Hermes が更新した learned skill を自動で GitHub PR 化する。
5. Profile / Skill / MCP / Cron / Config を mono repo で管理する。
6. 将来的に企業向け AI Agent Platform として拡張できる構造にする。

---

## 2. 基本思想

```text
Git is source of truth.
Hermes can learn, but Git decides what becomes standard.
```

- Hermes は `skills/learned` を自由に更新できる。
- `skills/core` と `skills/team` は Git 管理された標準 Skill として read-only 配布する。
- learned の変更は自動 PR にする。
- 人間レビュー後に team/core へ昇格する。
- Portainer は Docker Stack の管理・再起動・ログ確認・複数ホスト管理に使う。

---

## 3. 全体アーキテクチャ

```text
GitHub mono repo
  |
  | push / PR / release
  v
Portainer CE
  |
  | stack deploy / webhook redeploy
  v
Docker Host
  |
  +-- hermes container
  +-- skill-pr-bot container
  +-- gateway container optional
  +-- monitoring optional
  |
  +-- skills/core    read-only
  +-- skills/team    read-only
  +-- skills/learned read-write
```

複数 VPS の場合。

```text
                 GitHub
                   |
             Portainer CE
                   |
       +-----------+-----------+
       |                       |
  Hermes VPS A             Hermes VPS B
       |                       |
  Hermes CTO              Hermes CS
  Hermes EC               Hermes Analytics
```

---

## 4. リポジトリ構成

```text
hermes-platform/
├── README.md
├── LICENSE
├── .env.example
├── mise.toml
├── pyproject.toml
├── uv.lock
├── apps/
│   ├── hermes/
│   │   ├── Dockerfile
│   │   ├── entrypoint.sh
│   │   └── healthcheck.sh
│   ├── skill-pr-bot/
│   │   ├── Dockerfile
│   │   ├── main.sh
│   │   └── pr_body_template.md
│   ├── gateway/
│   └── monitoring/
├── runtime/
│   ├── local/
│   │   ├── docker-compose.yml
│   │   └── portainer-compose.yml
│   ├── vps/
│   │   ├── docker-compose.yml
│   │   └── portainer-agent-compose.yml
│   └── stacks/
│       ├── hermes-stack.yml
│       ├── monitoring-stack.yml
│       └── portainer-stack.yml
├── skills/
│   ├── core/
│   ├── team/
│   ├── learned/
│   └── catalog/
│       ├── catalog.yaml
│       └── schema.json
├── profiles/
│   ├── cto/
│   │   ├── SOUL.md
│   │   ├── config.yaml
│   │   ├── cron.yaml
│   │   └── mcp.yaml
│   ├── cs/
│   ├── ec/
│   ├── analytics/
│   └── marketing/
├── mcp/
│   ├── servers.yaml
│   └── policies.yaml
├── docs/
│   ├── ARCHITECTURE.md
│   ├── LOCAL_SETUP.md
│   ├── VPS_SETUP.md
│   ├── PORTAINER.md
│   ├── PULUMI.md
│   ├── SKILL_GOVERNANCE.md
│   ├── SECURITY.md
│   └── OPERATIONS.md
├── scripts/
│   ├── bootstrap-local.sh
│   ├── bootstrap-vps.sh
│   ├── sync-learned-skills.sh
│   ├── create-learned-pr.sh
│   ├── promote-skill.sh
│   ├── backup.sh
│   └── restore.sh
├── infra/
│   └── pulumi/
│       ├── Pulumi.yaml
│       ├── package.json
│       ├── tsconfig.json
│       ├── src/
│       │   ├── config.ts
│       │   ├── cloud-init.ts
│       │   ├── index.ts
│       │   └── adapters/
│       │       ├── types.ts
│       │       ├── provider-api.ts
│       │       └── ssh-bootstrap.ts
│       └── test/
│           ├── cloud-init.test.ts
│           └── adapters.test.ts
└── .github/
    └── workflows/
        ├── ci.yml
        ├── validate-skills.yml
        ├── build-images.yml
        ├── release.yml
        └── learned-pr-check.yml
```

---

## 5. Skill レイヤ設計

### 5.1 core

会社標準 Skill。

対象例。

- セキュリティルール
- GitHub 操作
- Slack 投稿ルール
- Shopify 操作ルール
- BigQuery クエリルール
- インシデント対応
- 秘密情報取り扱い
- PR 作成ルール

制約。

- Hermes から直接変更不可。
- 本番では read-only mount。
- 変更は人間 PR のみ。
- 重大な Skill は CODEOWNERS 必須。

### 5.2 team

チーム共通 Skill。

対象例。

- CS 問い合わせ対応
- EC 商品登録
- マーケティング施策
- Analytics 分析手順
- Engineering 開発手順

制約。

- 原則 read-only。
- チームオーナーのレビューで変更。
- learned から昇格可能。

### 5.3 learned

Hermes 自動改善 Skill。

対象例。

- 実行中に学んだ手順
- よく使う調査パターン
- エラー回避策
- チーム別の作業メモ
- 改善候補

制約。

- Hermes から read-write。
- 自動 PR の対象。
- 直接 core/team へ反映しない。
- review 後に昇格する。

---

## 6. Skill ファイル仕様

Skill は Markdown を基本とする。

```markdown
---
id: slack-message-quality
title: Slack Message Quality
version: 0.1.0
layer: core
owner: ai-platform
reviewers:
  - engineering
tags:
  - slack
  - communication
risk: medium
status: active
created_at: 2026-07-03
updated_at: 2026-07-03
---

# Purpose

Slack 投稿の品質を安定させる。

# When to use

- Slack へ投稿する前
- インシデント共有文を書くとき

# Procedure

1. 結論を先に書く。
2. 背景を書く。
3. 次アクションを書く。
4. 期限と担当者を書く。

# Do not

- 未確認情報を断定しない。
- 秘密情報を含めない。
```

必須 frontmatter。

```yaml
id: string
title: string
version: semver
layer: core | team | learned
owner: string
tags: string[]
risk: low | medium | high
status: active | draft | deprecated
```

---

## 7. Skill Catalog

`skills/catalog/catalog.yaml`

```yaml
skills:
  - id: slack-message-quality
    path: skills/core/slack/message-quality.md
    layer: core
    version: 0.1.0
    owner: ai-platform
    risk: medium
    depends_on: []
    profiles:
      - cto
      - cs
      - marketing
```

Validator 要件。

- catalog に存在しない Skill を検出できる。
- path が存在しない catalog entry を検出できる。
- id 重複を検出できる。
- risk high の Skill に owner/reviewer がない場合は CI failure。

---

## 8. Profile 設計

Profile は Hermes の人格・目的・権限・使用 Skill を定義する。

```text
profiles/
├── cto/
│   ├── SOUL.md
│   ├── config.yaml
│   ├── cron.yaml
│   └── mcp.yaml
```

`profiles/cto/SOUL.md`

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

`profiles/cto/config.yaml`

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

`profiles/cto/cron.yaml`

```yaml
jobs:
  - name: learned-skill-pr
    schedule: "*/30 * * * *"
    command: "/usr/local/bin/create-learned-pr.sh"
```

`profiles/cto/mcp.yaml`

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

---

## 9. Docker 設計

`runtime/local/docker-compose.yml`

```yaml
services:
  hermes:
    build:
      context: ../../apps/hermes
    container_name: hermes-local
    restart: unless-stopped
    env_file:
      - ../../.env
    volumes:
      - ../../skills/core:/opt/hermes/skills/core:ro
      - ../../skills/team:/opt/hermes/skills/team:ro
      - ../../skills/learned:/var/hermes/skills/learned:rw
      - ../../profiles:/opt/hermes/profiles:ro
      - hermes_home:/home/hermes/.hermes
      - hermes_data:/var/hermes/data
    environment:
      HERMES_PROFILE: cto
      HERMES_HOME: /home/hermes/.hermes

  skill-pr-bot:
    build:
      context: ../../apps/skill-pr-bot
    container_name: hermes-skill-pr-bot-local
    restart: unless-stopped
    env_file:
      - ../../.env
    volumes:
      - ../..:/repo:rw
    working_dir: /repo
    environment:
      CHECK_INTERVAL_SECONDS: 1800
      LEARNED_SKILLS_PATH: /repo/skills/learned
      PR_BASE_BRANCH: main

volumes:
  hermes_home:
  hermes_data:
```

`runtime/local/portainer-compose.yml`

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

---

## 10. Hermes entrypoint

`apps/hermes/entrypoint.sh`

責務。

1. Hermes home を初期化する。
2. `skills/core`, `skills/team`, `skills/learned` の symlink を作成する。
3. profile を読み込む。
4. Hermes を起動する。

```bash
#!/usr/bin/env bash
set -euo pipefail

HERMES_HOME="${HERMES_HOME:-/home/hermes/.hermes}"

mkdir -p "$HERMES_HOME/skills"
mkdir -p /var/hermes/skills/learned

ln -sfn /opt/hermes/skills/core "$HERMES_HOME/skills/core"
ln -sfn /opt/hermes/skills/team "$HERMES_HOME/skills/team"
ln -sfn /var/hermes/skills/learned "$HERMES_HOME/skills/learned"

PROFILE="${HERMES_PROFILE:-cto}"

if [ -d "/opt/hermes/profiles/$PROFILE" ]; then
  cp -n "/opt/hermes/profiles/$PROFILE/SOUL.md" "$HERMES_HOME/SOUL.md" || true
  cp -n "/opt/hermes/profiles/$PROFILE/config.yaml" "$HERMES_HOME/config.yaml" || true
fi

exec hermes
```

受け入れ条件。

- `core` と `team` は read-only mount。
- `learned` は Hermes から書き込み可能。
- container restart 後も learned は消えない。
- profile を変更して起動できる。

---

## 11. skill-pr-bot 設計

目的は Hermes が更新した `skills/learned` の差分を検知し、GitHub PR を作成すること。

処理フロー。

```text
loop
  |
  +-- git status確認
  |
  +-- 差分なし -> sleep
  |
  +-- 差分あり
        |
        +-- branch作成
        +-- git add skills/learned
        +-- commit
        +-- push
        +-- gh pr create
        +-- PR URLをログ出力
        +-- sleep
```

環境変数。

```env
GH_TOKEN=
GIT_AUTHOR_NAME=Hermes Skill Bot
GIT_AUTHOR_EMAIL=hermes-skill-bot@example.com
PR_BASE_BRANCH=main
CHECK_INTERVAL_SECONDS=1800
LEARNED_SKILLS_PATH=skills/learned
```

`apps/skill-pr-bot/main.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail

cd /repo

git config user.name "${GIT_AUTHOR_NAME:-Hermes Skill Bot}"
git config user.email "${GIT_AUTHOR_EMAIL:-hermes-skill-bot@example.com}"

while true; do
  git fetch origin

  git add "${LEARNED_SKILLS_PATH:-skills/learned}"

  if git diff --cached --quiet; then
    echo "No learned skill changes."
    sleep "${CHECK_INTERVAL_SECONDS:-1800}"
    continue
  fi

  TS=$(date +%Y%m%d-%H%M%S)
  BRANCH="hermes/learned-skills-${TS}"

  git checkout -b "$BRANCH"

  CHANGED_FILES=$(git diff --cached --name-only)

  git commit -m "Update Hermes learned skills"

  git push origin "$BRANCH"

  gh pr create     --base "${PR_BASE_BRANCH:-main}"     --head "$BRANCH"     --title "Update Hermes learned skills (${TS})"     --body "Hermes updated learned skills.

Changed files:

${CHANGED_FILES}

Review policy:
- Keep experimental knowledge in learned.
- Promote reusable knowledge to team/core through review."

  git checkout "${PR_BASE_BRANCH:-main}"
  sleep "${CHECK_INTERVAL_SECONDS:-1800}"
done
```

MVP では branch 名に timestamp を付ける。  
v0.2 では open PR が存在する場合、同じ PR に追加 commit する。

---

## 12. CI 設計

### ci.yml

対象。

- Shell script lint
- YAML parse
- Docker Compose config check
- Markdown lint optional

### validate-skills.yml

処理。

1. `skills/**/*.md` を走査。
2. frontmatter を parse。
3. 必須項目確認。
4. id 重複確認。
5. layer と path 整合性確認。
6. `risk: high` の場合 reviewer 必須。
7. catalog との整合性確認。

受け入れ条件。

- 不正 frontmatter で CI failure。
- duplicate id で CI failure。
- `skills/core` の layer が `core` でない場合 CI failure。
- `skills/learned` は `status: draft` を許可。

---

## 13. Portainer 運用設計

### local

1. `runtime/local/portainer-compose.yml` を起動。
2. `http://localhost:9000` で初期設定。
3. Local Docker environment を登録。
4. `runtime/local/docker-compose.yml` を Stack として登録。

### VPS

1. Management VPS に Portainer CE Server。
2. 各 Hermes VPS に Portainer Agent。
3. Portainer Server から remote environment として登録。
4. Git repo stack または Webhook で redeploy。

### Pulumi VPS adapter policy

VPS 管理対象は次の2種類だけに絞る。

1. Provider API あり: Pulumi provider adapter を使う。
   - `infra/pulumi/src/adapters/provider-api.ts` に対象 provider の resource 作成を集約する。
   - cloud-init user data で Docker、repo clone、Portainer Agent 起動を渡す。
2. Provider API なし、SSH あり: Pulumi command SSH bootstrap adapter を使う。
   - `@pulumi/command` の remote command で Docker、repo clone、Portainer Agent 起動を行う。
   - `sshHost`、`sshUser`、`sshPrivateKeyPath` を Pulumi stack config で渡す。

対象外。

- Provider API なし、SSH なしの VPS。
- browser-only 管理画面だけの VPS。
- Terraform adapter。
- Pulumi dynamic provider を主経路にする実装。
- 手動 inventory 管理を IaC として扱う実装。

Portainer が落ちても Hermes container は動き続ける。  
Portainer は control plane であり runtime dependency ではない。

---

## 14. Security 設計

禁止事項。

- `.env` を Git commit しない。
- Skill に API key を書かない。
- SOUL.md に秘密情報を書かない。
- learned skill に個人情報・秘密情報を書かない。

`.env.example`

```env
OPENAI_API_KEY=
ANTHROPIC_API_KEY=
GH_TOKEN=
SLACK_BOT_TOKEN=
HERMES_PROFILE=cto
```

GitHub token 必要権限。

```text
contents: write
pull_requests: write
```

filesystem MCP を使う場合、書き込み許可は learned のみに限定。

```yaml
filesystem:
  allowed_write_paths:
    - /home/hermes/.hermes/skills/learned
  denied_paths:
    - /opt/hermes/skills/core
    - /opt/hermes/skills/team
```

---

## 15. Monitoring 設計

MVP。

- Docker logs
- Portainer logs
- Uptime Kuma

v0.2。

- Loki
- Prometheus
- Grafana dashboard

監視対象。

- Hermes container up/down
- skill-pr-bot up/down
- PR bot last successful run
- learned skill PR count
- restart count
- disk usage
- memory usage
- API error rate optional

---

## 16. Backup 設計

バックアップ対象。

```text
skills/learned
hermes_home
hermes_data
portainer_data
```

バックアップ方針。

- Git に入るもの: repo 管理。
- Git に入らないもの: daily tar backup。
- learned は Git PR 化されるため二重保護。

---

## 17. mise task entrypoints

Makefile は作らない。ツール管理と実行は `mise.toml` に集約する。

```toml
[tasks.portainer-up]
run = "docker compose -f runtime/local/portainer-compose.yml up -d"

[tasks.local-up]
run = "docker compose -f runtime/local/docker-compose.yml up -d --build"

[tasks.local-down]
run = "docker compose -f runtime/local/docker-compose.yml down"

[tasks.validate-skills]
run = "uv run python scripts/validate-skills.py"

[tasks.create-pr]
run = "bash scripts/create-learned-pr.sh"
```

---

## 18. 初期実装タスク

### Phase 0: Repository skeleton

- [ ] ディレクトリ作成
- [ ] README
- [ ] LICENSE
- [ ] .env.example
- [ ] mise.toml
- [ ] pyproject.toml
- [ ] uv.lock

### Phase 1: Local runtime

- [ ] Portainer compose
- [ ] Hermes compose
- [ ] Hermes Dockerfile
- [ ] entrypoint.sh
- [ ] local setup doc

### Phase 2: Skill governance

- [ ] skills/core/team/learned
- [ ] sample skills
- [ ] skill frontmatter schema
- [ ] catalog.yaml
- [ ] validate-skills.py

### Phase 3: Skill PR Bot

- [ ] skill-pr-bot Dockerfile
- [ ] main.sh
- [ ] PR body template
- [ ] duplicate PR prevention basic
- [ ] GitHub token docs

### Phase 4: CI

- [ ] validate-skills.yml
- [ ] docker compose config check
- [ ] build-images.yml

### Phase 5: VPS / Portainer

- [ ] portainer agent compose
- [ ] VPS setup doc
- [ ] stack webhook doc
- [ ] backup script

### Phase 6: Monitoring

- [ ] uptime kuma compose
- [ ] loki compose
- [ ] grafana dashboard placeholder

---

## 19. Acceptance Criteria

MVP 完了条件。

1. `mise run portainer-up` で Portainer CE が起動する。
2. `mise run local-up` で Hermes stack が起動する。
3. `skills/core` と `skills/team` は container 内で read-only。
4. `skills/learned` は container 内で read-write。
5. `skills/learned` に変更を加えると skill-pr-bot が PR を作成できる。
6. `validate-skills.py` が frontmatter 不備を検出できる。
7. Portainer UI から Hermes stack の logs / restart ができる。
8. README に local setup 手順がある。
9. `.env` が Git 管理されない。
10. learned から team/core への昇格手順が docs にある。

---

## 20. Coding Agent への実装指示

Coding Agent は以下の順番で実装すること。

1. repository skeleton を作る。
2. `runtime/local/portainer-compose.yml` を作る。
3. `runtime/local/docker-compose.yml` を作る。
4. `apps/hermes/Dockerfile` と `entrypoint.sh` を作る。
5. `apps/skill-pr-bot/Dockerfile` と `main.sh` を作る。
6. sample skill を 3つ作る。
7. `scripts/validate-skills.py` を作る。
8. GitHub Actions を作る。
9. README と docs を更新する。
10. `mise run portainer-up` と `mise run local-up` が通る状態にする。

実装時の注意。

- Hermes image が確定していない場合は Dockerfile で installer を呼ぶ暫定実装にする。
- `.env.example` は作るが `.env` は作らない。
- secret は絶対に repository に含めない。
- learned skill の PR は最初は手動実行でもよい。
- ただし最終的には container 常駐 loop にする。
- core/team は必ず read-only mount にする。

---

## 21. Roadmap

### v0.1

- Local Docker
- Portainer CE
- Skill 3層
- Learned PR Bot
- Basic CI

### v0.2

- VPS deployment
- Portainer Agent
- Monitoring
- Backup
- PR duplicate prevention

### v0.3

- Skill Catalog UI
- Skill promotion CLI
- Auto reviewer
- Risk scoring

### v0.4

- Multi Hermes profile manager
- Profile distribution support
- MCP policy manager

### v1.0

- OSS ready
- Docs complete
- Security model complete
- Upgrade path documented
- Example company deployment included
