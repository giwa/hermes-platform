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
