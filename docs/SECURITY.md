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
