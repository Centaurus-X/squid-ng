# squid-ng

**squid-ng** is a Squid 6.14 based proxy fork for laboratory TLS inspection with an external inline IDS/IPS verdict point.

The project implements a **two-proxy chain**:

```text
Client / Browser
  -> Proxy1 / Decryptor
  -> IDS/IPS firewall path
  -> Proxy2 / Encryptor
  -> Internet / Origin server
```

Proxy1 terminates browser TLS by using a local MITM CA and forwards the resulting HTTP/1.1 cleartext transit stream toward Proxy2.

The cleartext transit path is routed through an inline IDS/IPS component such as pfSense/Snort, OPNsense/Suricata or a comparable inspection firewall.

Proxy2 receives the allowed cleartext transit and re-encrypts traffic to the real origin server.

The important design rule is simple:

> squid-ng exposes traffic for inspection.
> **The IDS/IPS is the only verdict and blocking point.**

squid-ng itself does not decide whether a payload is malicious.

When the IDS/IPS drops a flow, the client side sees a timeout or connection failure. This is intentional and keeps the security decision inside the dedicated inspection system.

## Project status

This repository is a laboratory and research fork. It is intended for controlled test environments, pre-production validation and security architecture experiments.

> **Warning**
> Do not deploy TLS interception in production without legal approval, user notification, data-protection review, certificate governance and a documented bypass policy.

## Architecture

![squid-ng two-proxy architecture](docs/assets/architecture-main.png)

```text
[ Browser / Client ]
        |
        | Explicit HTTP/HTTPS proxy
        | Browser proxy target: Proxy1:3128
        v
[ Proxy1 / Decryptor ]
        |
        | HTTP/1.1 cleartext transit
        | Routed through the IDS/IPS firewall path
        v
[ IDS/IPS ]
        |
        | PASS or DROP
        v
[ Proxy2 / Encryptor ]
        |
        | TLS to real origin
        v
[ Internet / Origin ]
```

### Data path: client to origin

1. The browser uses Proxy1 as an explicit proxy.
2. Proxy1 performs controlled TLS bumping with the local squid-ng MITM CA.
3. Proxy1 forwards the decrypted HTTP/1.1 transit stream toward Proxy2.
4. The transit stream must pass through the IDS/IPS.
5. If the IDS/IPS allows the flow, Proxy2 re-encrypts traffic to the origin server.
6. If the IDS/IPS drops the flow, the browser does not receive the object.

### Data path: origin to client

1. The origin response arrives at Proxy2 over TLS.
2. Proxy2 exposes the response as HTTP/1.1 cleartext transit.
3. The IDS/IPS inspects the response body.
4. If a rule matches, the IDS/IPS drops the flow.
5. If no rule matches, Proxy1 re-encrypts the response to the browser using the local MITM CA.

## Repository layout

```text
.
â”œâ”€â”€ .github/
â”‚   â”œâ”€â”€ workflows/ci.yml
â”‚   â”œâ”€â”€ ISSUE_TEMPLATE/
â”‚   â””â”€â”€ pull_request_template.md
â”œâ”€â”€ docs/
â”‚   â”œâ”€â”€ DEPLOYMENT_DOCKER.md
â”‚   â”œâ”€â”€ DIAGNOSIS.md
â”‚   â”œâ”€â”€ PFSENSE_SNORT_INLINE_IPS.md
â”‚   â”œâ”€â”€ SECURITY_MODEL.md
â”‚   â””â”€â”€ assets/
â”œâ”€â”€ release/
â”‚   â”œâ”€â”€ config/squid-ng.env.example
â”‚   â”œâ”€â”€ docker/{Dockerfile,entrypoint.sh}
â”‚   â”œâ”€â”€ network/{apply-docker-macvlan.sh,apply-container-routes.sh,print-pfsense-rules.sh}
â”‚   â”œâ”€â”€ scripts/{build-squid-ng.sh,create-mitm-ca.sh,install-runtime-layout.sh,verify-squid-ng-config.sh}
â”‚   â””â”€â”€ suricata/
â”œâ”€â”€ specs/
â”œâ”€â”€ squid-fork/
â”‚   â”œâ”€â”€ patches/squid-ng-squid-6.14.patch
â”‚   â””â”€â”€ squid/
â”œâ”€â”€ tests/
â”œâ”€â”€ compose.yml
â”œâ”€â”€ CONTRIBUTING.md
â”œâ”€â”€ COPYING
â”œâ”€â”€ LICENSE
â””â”€â”€ SECURITY.md
```

## Components

### Proxy1 / Decryptor

Proxy1 is the browser-facing explicit proxy (`Client browser -> Proxy1:3128`). Responsibilities:

- accept explicit proxy traffic from clients,
- perform controlled TLS bumping with a local MITM CA,
- expose HTTP/1.1 cleartext transit,
- forward the transit stream toward Proxy2 through the IDS/IPS path.

### IDS/IPS firewall

The IDS/IPS is an external component and is not part of the squid-ng source tree. Responsibilities:

- inspect the cleartext transit path,
- evaluate Snort or Suricata rules,
- pass clean traffic, drop malicious traffic,
- remain the only verdict point.

### Proxy2 / Encryptor

Proxy2 receives the allowed cleartext transit and opens the real TLS connection to the origin server (`Proxy1 transit -> IDS/IPS -> Proxy2:18081 -> Internet`). Responsibilities:

- accept cleartext transit from Proxy1,
- re-encrypt traffic toward the origin,
- return responses through the same inspection path.

## Security model

squid-ng performs controlled decryption and re-encryption. This is TLS interception and must be treated as a high-trust security function.

- The MITM CA private key must never be committed.
- The MITM CA private key must never be copied to clients.
- The client receives only the public CA certificate.
- Generated runtime secrets must stay outside Git.
- The IDS/IPS must be inline for the cleartext transit path.
- Direct client bypass to the Internet should be blocked if the lab requires strict inspection.
- QUIC/HTTP3 should usually be blocked or disabled in the browser during tests because UDP/443 can bypass an HTTP proxy.

The browser will trust intercepted TLS traffic only after the generated public CA certificate has been imported into the client trust store.

## Linux / Docker deployment

The recommended deployment path is Docker Compose on a Linux host.

### Requirements

```bash
docker --version
docker compose version
ip link show
```

You need Docker Engine, the Docker Compose plugin, root privileges for macvlan creation, a network design where Proxy1 and Proxy2 are routed through the IDS/IPS path, and a browser/client configured to use Proxy1 as explicit proxy.

### Prepare configuration

```bash
cp release/config/squid-ng.env.example .env
nano .env
```

Review the relevant variables:

```ini
SQUIDNG_P1_IP=192.168.0.236
SQUIDNG_P2_IP=192.168.1.236
SQUIDNG_P1_PROXY_PORT=3128
SQUIDNG_P2_TRANSIT_PORT=18081
SQUIDNG_LAN_PARENT_IFACE=eth0
SQUIDNG_TRANSIT_PARENT_IFACE=eth0
```

### Create Docker macvlan networks

```bash
sudo APPLY=1 release/network/apply-docker-macvlan.sh .env
```

### Build the images and start the proxy chain

```bash
docker compose build --no-cache
docker compose up -d
docker compose ps
docker compose logs --tail=100 squid-ng-decryptor
docker compose logs --tail=100 squid-ng-encryptor
```

### Export the public MITM CA certificate

After the first successful container start, export the **public** CA certificate:

```bash
docker cp squid-ng-decryptor:/etc/squid-ng/ca/mitm-ca.crt ./squid-ng-mitm-ca.crt
```

Only this public certificate is imported into clients. **Do not export or distribute the private key.**

### Configure the browser

```text
HTTP proxy:  Proxy1 IP
Port:        3128
Use this proxy for HTTPS: enabled
```

Import `squid-ng-mitm-ca.crt` into the client trust store. For strict testing, disable or block QUIC/HTTP3 because UDP/443 can bypass an explicit HTTP proxy.

## IDS/IPS setup (pfSense + Snort)

The screenshots below show a reference inline IPS configuration. The helper `release/network/print-pfsense-rules.sh .env` prints a read-only rule plan and does **not** modify pfSense or OPNsense.

**Interface assignment**

![pfSense Snort interfaces](docs/assets/pfsense-snort-interfaces.png)

**LAN interface settings (inline IPS / blocking)**

![pfSense Snort LAN interface settings](docs/assets/pfsense-snort-lan0-interface-settings.png)

**Rule categories**

![pfSense Snort LAN categories](docs/assets/pfsense-snort-lan0-categories.png)

**SID management**

![pfSense Snort SID management](docs/assets/pfsense-snort-sid-management.png)

**Pass list**

![pfSense Snort pass list edit](docs/assets/pfsense-snort-pass-list-edit.png)

**Alerts / verdicts**

![pfSense Snort alerts](docs/assets/pfsense-snort-alerts.png)

Typical rule intent:

```text
PASS  Client subnet -> Proxy1:3128
PASS  Proxy1 -> Proxy2:18081 through IDS/IPS path
PASS  Proxy2 -> Internet:80,443
BLOCK Client subnet -> UDP/443 if QUIC bypass must be prevented
OPTIONAL BLOCK Client subnet -> direct TCP/80,443 if all web access must use the proxy
```

## Validation

```bash
python -m pytest -q
bash -n release/scripts/*.sh
bash -n release/network/*.sh
bash -n release/docker/*.sh
cp release/config/squid-ng.env.example .env
docker compose -f compose.yml config
curl -x http://192.168.0.236:3128 -I http://example.org/
```

EICAR-style tests should be performed only in an isolated lab and only with IDS/IPS rules that are intentionally configured for validation.

## Limitations

- This is a laboratory fork and not a turnkey enterprise proxy appliance.
- The architecture focuses on HTTP/1.1 transit; HTTP/2 and HTTP/3 are not the primary target of this release.
- QUIC/HTTP3 can bypass explicit HTTP proxy inspection if not blocked.
- Certificate pinning and applications with custom trust stores may fail.
- The IDS/IPS must be truly inline for the cleartext transit path. If the path bypasses the firewall, payloads are not inspected.
- squid-ng intentionally does not produce a malware block page. IDS/IPS drops result in timeouts or connection failures.

## Documentation

- `docs/DEPLOYMENT_DOCKER.md`
- `docs/DIAGNOSIS.md`
- `docs/PFSENSE_SNORT_INLINE_IPS.md`
- `docs/SECURITY_MODEL.md`
- `docs/SQUID_FORK.md`
- `docs/TEST_PLAN.md`

## License

This project follows the Squid license model. See `LICENSE`, `COPYING` and `squid-fork/squid/COPYING`.

## Contributing

See `CONTRIBUTING.md`.

## Security

See `SECURITY.md`. Do not disclose vulnerabilities publicly, and do not open public issues containing private keys, credentials, packet captures with confidential data or exploitable security details.