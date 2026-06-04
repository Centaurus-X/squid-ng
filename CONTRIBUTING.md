
Contributing to squid-ng

Thank you for your interest in contributing to squid-ng.

This repository contains a Squid 6.14 based fork plus deployment tooling for a two-proxy TLS inspection lab architecture.

Contributions should preserve the core architecture:

Client -> Proxy1 / Decryptor -> IDS/IPS -> Proxy2 / Encryptor -> Origin

The IDS/IPS must remain the only verdict and blocking point.

Contribution principles
Keep the architecture explicit.
Preserve the two-proxy decryptor/encryptor design.
Do not move malware verdict logic into squid-ng.
Keep Docker deployment reproducible.
Keep generated secrets out of Git.
Document network and security changes.
Prefer small, reviewable changes.
Development workflow

Create a branch:

git checkout -b feature/my-change

Run the static checks:

python -m pytest -q
bash -n release/scripts/*.sh
bash -n release/network/*.sh
bash -n release/docker/*.sh
cp release/config/squid-ng.env.example .env
docker compose -f compose.yml config

Commit with a clear message:

git add .
git commit -m "Describe the change"

Open a pull request against main.

Code and configuration rules
Squid fork changes

Changes under squid-fork/squid/ should be minimal and traceable.

If behavior changes, update:

docs/SQUID_FORK.md
docs/DIAGNOSIS.md
squid-fork/patches/squid-ng-squid-6.14.patch
tests/
Release tooling

Changes under release/ must preserve:

reproducible Docker builds,
runtime layout separation,
external configuration through .env,
no generated private keys in Git,
clear Linux deployment steps.
Documentation

All public repository documentation must be written in English.

Documentation should explicitly mention when a script is advisory only.

For example, firewall rule plan scripts print recommendations and do not configure pfSense or OPNsense directly.

Security requirements

Never commit:

MITM CA private keys,
generated certificates with private keys,
credentials,
API tokens,
packet captures with confidential traffic,
customer data,
production topology secrets.

The public MITM CA certificate may be exported for clients, but the CA private key must remain protected.

Pull request checklist

Before opening a pull request, verify:

[ ] The change preserves the IDS/IPS as the only verdict point.
[ ] The change does not commit generated secrets.
[ ] The Docker Compose configuration validates.
[ ] Shell scripts pass syntax checks.
[ ] Repository tests pass.
[ ] Documentation is updated.
[ ] Public text is in English.
Reporting vulnerabilities

Do not report vulnerabilities through public GitHub issues.

Follow SECURITY.md.