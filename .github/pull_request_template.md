## Summary

Describe the change and the reason for it.

## Type of change

- [ ] Documentation only
- [ ] Build / release tooling
- [ ] Docker / deployment
- [ ] Network configuration
- [ ] squid-ng source change
- [ ] Security hardening
- [ ] Test update

## Checklist

- [ ] The change preserves the two-proxy decryptor/encryptor architecture.
- [ ] The IDS/IPS remains the only verdict and blocking point.
- [ ] No private keys, CA private keys, credentials or generated runtime secrets are committed.
- [ ] README and related documentation are updated when behavior changes.
- [ ] Repository contract tests pass.
- [ ] Shell scripts pass `bash -n`.
- [ ] Docker Compose config validates.

## Test evidence

Paste relevant commands and results.

```text
python -m pytest -q
bash -n release/scripts/*.sh release/network/*.sh release/docker/*.sh
docker compose -f compose.yml config
```
