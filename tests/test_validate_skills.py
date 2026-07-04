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
    write_skill(
        tmp_path,
        "skills/core/security/secrets-handling.md",
        valid_frontmatter("secrets-handling", "core"),
    )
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
    write_skill(
        tmp_path,
        "skills/core/security/high.md",
        valid_frontmatter("high-risk", "core", risk="high"),
    )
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
