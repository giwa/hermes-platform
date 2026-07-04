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
        config = yaml.safe_load(
            (Path("profiles") / profile / "config.yaml").read_text(encoding="utf-8")
        )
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
