# Security Policy

## Supported versions

This project is currently a laboratory / research release. Security fixes are expected to target the latest public release only.

| Version | Supported |
| ------- | --------- |
| latest | Yes |
| older releases | No guarantee |

---

## Reporting a vulnerability

Do not open a public GitHub issue for vulnerabilities.

Report security-sensitive findings privately to the repository owner or maintainer. Include:

- affected commit or release,
- affected component,
- reproduction steps,
- expected impact,
- logs or packet-flow evidence where safe,
- suggested mitigation if available.

Do not include private keys, credentials, production packet captures or confidential customer data.

---

## Security model

`squid-ng` is a TLS interception lab system. It performs controlled decryption and re-encryption so that an external inline IDS/IPS can inspect HTTP payloads.

The IDS/IPS is the only verdict and blocking point.

```text
squid-ng exposes traffic for inspection.
The IDS/IPS decides PASS or DROP.
```

`squid-ng` does not classify malware and does not generate a malware block page. When the IDS/IPS drops a flow, the client typically sees a timeout or connection failure.

---

## MITM CA handling

The MITM CA is highly sensitive.

Rules:

- Never commit the CA private key.
- Never distribute the CA private key to clients.
- Export only the public CA certificate for client trust stores.
- Rotate the CA if the private key may have been exposed.
- Use a dedicated CA per lab or environment.
- Do not reuse a lab CA in production.

The public client certificate export command is:

```bash
docker cp squid-ng-decryptor:/etc/squid-ng/ca/mitm-ca.crt ./squid-ng-mitm-ca.crt
```

Only `mitm-ca.crt` should be imported into clients.

---

## Deployment warnings

Before any real-world deployment, review:

- legal requirements,
- user notification requirements,
- data-protection requirements,
- certificate governance,
- bypass policy,
- logging policy,
- retention policy,
- acceptable-use policy.

TLS interception can expose sensitive data. Treat logs and packet captures as confidential.

---

## Network security expectations

A secure lab design should ensure:

- clients use Proxy1 as their explicit proxy,
- direct Internet bypass is blocked when strict inspection is required,
- UDP/443 is blocked or QUIC/HTTP3 is disabled during tests,
- Proxy1-to-Proxy2 transit crosses the IDS/IPS path,
- the IDS/IPS interface is configured inline,
- IDS/IPS rules are tested with harmless validation payloads,
- firewall rules prevent unintended lateral access.

---

## Out of scope

This project does not provide:

- legal approval for TLS interception,
- enterprise policy management,
- endpoint trust deployment,
- production certificate lifecycle management,
- SIEM integration,
- guaranteed detection accuracy.

---

## Responsible use

Use this project only in environments where you are authorized to intercept, inspect and test traffic.
