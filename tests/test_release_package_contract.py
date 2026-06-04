from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[1]


def read_text(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def test_release_build_script_uses_required_squid_tls_flags() -> None:
    script = read_text(PROJECT_ROOT / "release" / "scripts" / "build-squid-ng.sh")

    assert "--with-openssl" in script
    assert "--enable-ssl-crtd" in script
    assert "--disable-strict-error-checking" in script
    assert 'make -j"$jobs"' in script


def test_release_decryptor_config_matches_requested_topology() -> None:
    config = read_text(PROJECT_ROOT / "release" / "config" / "decryptor-192.168.0.236.conf")

    assert "http_port 192.168.0.236:3128 ssl-bump" in config
    assert "cache_peer 192.168.1.236 parent 18081 0" in config
    assert "name=squid-ng-encrypt" in config
    assert "never_direct allow all" in config
    assert "ssl_bump bump all" in config


def test_release_encryptor_config_matches_requested_topology() -> None:
    config = read_text(PROJECT_ROOT / "release" / "config" / "encryptor-192.168.1.236.conf")

    assert "http_port 192.168.1.236:18081" in config
    assert "acl decryptor_peer src 192.168.0.236" in config
    assert "http_access deny CONNECT all" in config
    assert "tcp_outgoing_address 192.168.1.236" in config


def test_release_quickstart_documents_firefox_setup() -> None:
    quickstart = read_text(PROJECT_ROOT / "release" / "README.md")

    assert "Firefox" in quickstart
    assert "HTTP-Proxy: 192.168.0.236" in quickstart
    assert "Port: 3128" in quickstart
    assert "/etc/squid-ng/ca/mitm-ca.crt" in quickstart


def test_release_suricata_profile_contains_response_body_marker() -> None:
    rules = read_text(PROJECT_ROOT / "release" / "suricata" / "local.rules")

    assert "file_data" in rules
    assert "EICAR-STANDARD-ANTIVIRUS-TEST-FILE" in rules
    assert "sid:9901004" in rules
