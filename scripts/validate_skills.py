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
    if not text.startswith("---\n"):
        return None, [f"{path}: missing frontmatter opening delimiter"]
    end = text.find("\n---\n", 4)
    if end == -1:
        return None, [f"{path}: missing frontmatter closing delimiter"]
    try:
        data = yaml.safe_load(text[4:end]) or {}
    except yaml.YAMLError as exc:
        return None, [f"{path}: invalid YAML frontmatter: {exc}"]
    if not isinstance(data, dict):
        return None, [f"{path}: frontmatter must be a mapping"]
    return data, []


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
            errors.append(
                f"{relative_path}: frontmatter key {key} must be {expected_type.__name__}"
            )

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
        errors.append(
            f"{relative_path}: path under skills/{expected_layer} "
            f"must declare layer {expected_layer}"
        )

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
        if not (root / entry_path).exists():
            errors.append(f"skills/catalog/catalog.yaml: catalog path does not exist: {entry_path}")
        expected_layer = expected_layer_for_path(entry_path)
        if expected_layer is not None and entry_layer != expected_layer:
            errors.append(
                f"skills/catalog/catalog.yaml: {entry_id} " f"path requires layer {expected_layer}"
            )

    for skill_id in sorted(skill_ids - seen_catalog_ids):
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
