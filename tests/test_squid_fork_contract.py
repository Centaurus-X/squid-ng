from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[1]
SQUID_ROOT = PROJECT_ROOT / "squid-fork" / "squid"


def read_text(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def test_squid_fork_contains_transit_module_sources() -> None:
    makefile = read_text(SQUID_ROOT / "src" / "Makefile.am")

    assert "squidng/Transit.cc" in makefile
    assert "squidng/Transit.h" in makefile


def test_squid_614_release_patch_is_recorded() -> None:
    patch = read_text(PROJECT_ROOT / "squid-fork" / "patches" / "squid-ng-squid-6.14.patch")

    assert "src/FwdState.cc" in patch
    assert "src/anyp/Uri.cc" in patch
    assert "src/squidng/Transit.cc" in patch
    assert "src/Makefile.am" in patch
    assert "squid-ng sends bumped HTTP cleartext to its transit peer" in patch
    assert "SquidNg::ApplyTransitRequestHeaderPolicy(hdr);" in patch
    assert "QueryChars()" in patch


def test_squid_fork_marks_encryptor_peer_as_transit_peer() -> None:
    transit_source = read_text(SQUID_ROOT / "src" / "squidng" / "Transit.cc")
    transit_header = read_text(SQUID_ROOT / "src" / "squidng" / "Transit.h")

    assert 'TransitPeerName = "squid-ng-encrypt"' in transit_source
    assert "bool IsTransitPeer(const CachePeer *peer)" in transit_header
    assert "std::strcmp(peer->name, TransitPeerName) == 0" in transit_source


def test_squid_fork_forces_absolute_form_for_transit_peer_only() -> None:
    http_source = read_text(SQUID_ROOT / "src" / "http.cc")

    assert '#include "squidng/Transit.h"' in http_source
    assert "request->flags.sslBumped && !squidNgTransit" in http_source
    assert "const bool squidNgTransit = SquidNg::IsTransitPeer(peer);" in http_source
    assert "flags.toOrigin && !squidNgTransit" in http_source
    assert "request->effectiveRequestUri()" in http_source
    assert "request->url.originForm()" in http_source


def test_squid_fork_does_not_tunnel_or_encrypt_to_transit_peer() -> None:
    fwd_source = read_text(SQUID_ROOT / "src" / "FwdState.cc")

    assert '#include "squidng/Transit.h"' in fwd_source
    assert "const bool squidNgTransit = SquidNg::IsTransitPeer(peer);" in fwd_source
    assert "!squidNgTransit && // squid-ng sends bumped HTTP cleartext" in fwd_source
    assert "const bool squidNgTransit = SquidNg::IsTransitPeer(p);" in fwd_source
    assert "request->flags.sslBumped && !squidNgTransit" in fwd_source
    assert "const bool needsBump = !squidNgTransit" in fwd_source


def test_squid_fork_applies_cleartext_transit_header_policy() -> None:
    http_source = read_text(SQUID_ROOT / "src" / "http.cc")
    transit_source = read_text(SQUID_ROOT / "src" / "squidng" / "Transit.cc")

    assert "SquidNg::ApplyTransitRequestHeaderPolicy(hdr);" in http_source
    assert "Http::HdrType::ACCEPT_ENCODING" in transit_source
    assert 'header.putStr(Http::HdrType::ACCEPT_ENCODING, "identity")' in transit_source
    assert "Http::HdrType::CONNECTION" in transit_source
    assert 'header.putStr(Http::HdrType::CONNECTION, "close")' in transit_source
    assert "Http::HdrType::UPGRADE" in transit_source


def test_squid_fork_rejects_unsafe_transit_body_framing() -> None:
    http_source = read_text(SQUID_ROOT / "src" / "http.cc")

    assert "squidNgTransit && request->body_pipe != nullptr" in http_source
    assert "request->content_length < 0" in http_source
    assert "rejects request body without known Content-Length" in http_source
    assert "flags.keepalive = false" in http_source


def test_squid_fork_rejects_upgrade_before_transit_forwarding() -> None:
    http_source = read_text(SQUID_ROOT / "src" / "http.cc")

    assert "squidNgTransit && request->header.has(Http::HdrType::UPGRADE)" in http_source
    assert "rejects Upgrade/WebSocket request" in http_source


def test_squid_fork_documents_chunked_gap_without_corrupting_body() -> None:
    transit_source = read_text(SQUID_ROOT / "src" / "squidng" / "Transit.cc")

    assert "Transfer-Encoding wird hier" in transit_source
    assert "nicht per Header-only-Policy entfernt" in transit_source
    assert "tatsaechlich dechunked" in transit_source


def test_squid_fork_preserves_query_delimiter_in_origin_form() -> None:
    uri_source = read_text(SQUID_ROOT / "src" / "anyp" / "Uri.cc")

    assert "QueryChars()" in uri_source
    assert 'CharacterSet("query", "/?:@-._~%!$&' in uri_source
    assert "const auto queryDelimiter = path().find('?');" in uri_source
    assert "queryDelimiter == SBuf::npos" in uri_source
    assert 'absolutePath_.append("?", 1);' in uri_source
    assert "Encode(path().substr(queryDelimiter + 1), QueryChars())" in uri_source
