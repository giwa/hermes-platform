from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]


def load_yaml(path: str) -> dict:
    with (ROOT / path).open() as fp:
        return yaml.safe_load(fp)


def test_runtime_volumes_use_stable_names() -> None:
    files = [
        "runtime/local/docker-compose.yml",
        "runtime/local/portainer-compose.yml",
        "runtime/monitoring/loki-grafana-compose.yml",
        "runtime/monitoring/uptime-kuma-compose.yml",
        "runtime/stacks/hermes-stack.yml",
        "runtime/stacks/portainer-stack.yml",
        "runtime/stacks/monitoring-stack.yml",
    ]
    expected = {
        "hermes_home",
        "hermes_data",
        "portainer_data",
        "grafana_data",
        "uptime_kuma_data",
    }

    seen = set()
    for file_name in files:
        compose = load_yaml(file_name)
        for volume_name, volume_config in compose.get("volumes", {}).items():
            if volume_name in expected:
                seen.add(volume_name)
                assert volume_config == {"name": volume_name}

    assert expected <= seen


def test_backup_script_includes_restic_and_monitoring_volumes() -> None:
    backup_script = (ROOT / "scripts/backup.sh").read_text()

    assert "RESTIC_REPOSITORY" in backup_script
    assert "RESTIC_PASSWORD" in backup_script
    assert "restic backup" in backup_script
    assert "backup_volume grafana_data" in backup_script
    assert "backup_volume uptime_kuma_data" in backup_script


def test_restore_script_restores_monitoring_volumes() -> None:
    restore_script = (ROOT / "scripts/restore.sh").read_text()

    assert "restore_volume grafana_data" in restore_script
    assert "restore_volume uptime_kuma_data" in restore_script


def test_systemd_backup_units_exist() -> None:
    service = ROOT / "ops/systemd/hermes-backup.service"
    timer = ROOT / "ops/systemd/hermes-backup.timer"

    assert service.exists()
    assert timer.exists()

    assert "mise run backup" in service.read_text()
    assert "OnCalendar=" in timer.read_text()


def test_recovery_commands_cover_restic_restore_and_stack_start() -> None:
    restore_latest = ROOT / "scripts/restore-latest-from-restic.sh"
    disaster_recover = ROOT / "scripts/disaster-recover.sh"
    mise_toml = (ROOT / "mise.toml").read_text()

    assert restore_latest.exists()
    assert disaster_recover.exists()

    restore_latest_text = restore_latest.read_text()
    assert "restic restore latest" in restore_latest_text
    assert "RESTIC_REPOSITORY" in restore_latest_text

    disaster_recover_text = disaster_recover.read_text()
    assert "git clone" in disaster_recover_text
    assert "restore-latest-from-restic.sh" in disaster_recover_text
    assert "scripts/restore.sh" in disaster_recover_text
    assert "docker compose" in disaster_recover_text
    assert "portainer-agent-compose.yml" in disaster_recover_text
    assert "loki-grafana-compose.yml" in disaster_recover_text
    assert "uptime-kuma-compose.yml" in disaster_recover_text

    assert '[tasks."restore:latest"]' in mise_toml
    assert '[tasks."recover:vps"]' in mise_toml
    assert '[tasks."server:add"]' in mise_toml
    assert '[tasks."server:delete"]' in mise_toml
