from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[1]


def read_text(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def test_repository_has_github_release_documents() -> None:
    required = [
        "LICENSE",
        "CONTRIBUTING.md",
        "SECURITY.md",
        "CHANGELOG.md",
        "README.md",
        "compose.yml",
        ".github/workflows/ci.yml",
    ]

    for relative in required:
        assert (PROJECT_ROOT / relative).exists(), relative


def test_license_matches_squid_copying() -> None:
    assert read_text(PROJECT_ROOT / "LICENSE") == read_text(PROJECT_ROOT / "squid-fork" / "squid" / "COPYING")
    assert "GNU GENERAL PUBLIC LICENSE" in read_text(PROJECT_ROOT / "LICENSE")
    assert "Version 2, June 1991" in read_text(PROJECT_ROOT / "LICENSE")


def test_readme_documents_verdict_and_timeout_model() -> None:
    readme = read_text(PROJECT_ROOT / "README.md")

    assert "The IDS/IPS is the only verdict and blocking point" in readme
    assert "timeout" in readme
    assert "does not decide whether a payload is malicious" in readme
    assert "MITM" in readme
    assert "Docker" in readme
    assert "Limitations" in readme


def test_docker_runtime_release_files_exist() -> None:
    files = [
        "release/docker/Dockerfile",
        "release/docker/entrypoint.sh",
        "release/config/squid-ng.env.example",
        "release/network/apply-docker-macvlan.sh",
        "release/network/apply-container-routes.sh",
        "release/network/print-pfsense-rules.sh",
    ]

    for relative in files:
        path = PROJECT_ROOT / relative
        assert path.exists(), relative
        assert path.stat().st_size > 0, relative


def test_docker_entrypoint_generates_role_configs_from_environment() -> None:
    entrypoint = read_text(PROJECT_ROOT / "release" / "docker" / "entrypoint.sh")

    assert "SQUIDNG_ROLE" in entrypoint
    assert "write_decryptor_config" in entrypoint
    assert "write_encryptor_config" in entrypoint
    assert "name=squid-ng-encrypt" in entrypoint
    assert "ip route replace" in entrypoint
    assert "SQUIDNG_TRANSIT_SUBNET" in entrypoint


def test_network_env_contains_required_topology_values() -> None:
    env_file = read_text(PROJECT_ROOT / "release" / "config" / "squid-ng.env.example")

    for token in [
        "SQUIDNG_P1_PARENT_IF",
        "SQUIDNG_P1_IP=192.168.0.236",
        "SQUIDNG_P1_PORT=3128",
        "SQUIDNG_P2_PARENT_IF",
        "SQUIDNG_P2_IP=192.168.1.236",
        "SQUIDNG_P2_PORT=18081",
        "SQUIDNG_APPLY_ROUTES=1",
    ]:
        assert token in env_file


def test_documentation_assets_are_packaged() -> None:
    assets = [
        "docs/assets/architecture-main.png",
        "docs/assets/pfsense-snort-alerts.png",
        "docs/assets/pfsense-snort-interfaces.png",
        "docs/assets/pfsense-snort-lan0-interface-settings.png",
        "docs/assets/pfsense-snort-lan0-categories.png",
        "docs/assets/pfsense-snort-pass-list-edit.png",
        "docs/assets/pfsense-snort-sid-management.png",
    ]

    for relative in assets:
        path = PROJECT_ROOT / relative
        assert path.exists(), relative
        assert path.stat().st_size > 0, relative


def test_line_ending_normalizer_preserves_embedded_carriage_return_bytes() -> None:
    normalizer = read_text(PROJECT_ROOT / "release" / "scripts" / "normalize-text-line-endings.sh")

    assert "data.replace(b'\\r\\n', b'\\n')" in normalizer
    assert ".replace(b'\\r', b'\\n')" not in normalizer


def test_upstream_smb_auth_helper_keeps_crlf_auth_result_check() -> None:
    helper = PROJECT_ROOT / "squid-fork" / "squid" / "src" / "auth" / "basic" / "SMB" / "basic_smb_auth.sh"
    data = helper.read_bytes()

    assert b'"allow\r" ] || exit 1' in data
    assert b'"allow\n" ] || exit 1' not in data


def test_local_mitm_ca_exports_are_ignored() -> None:
    gitignore = read_text(PROJECT_ROOT / ".gitignore")

    assert "/squid-ng-mitm-ca.crt" in gitignore
    assert "/mitm-ca.key" in gitignore
    assert "*.pem" in gitignore
