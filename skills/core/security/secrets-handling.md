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
