# Docker Build und Runtime

Dieses Verzeichnis enthält zwei Docker-Pfade:

```text
Dockerfile        Multi-Stage-Build plus Runtime-Image für Deployment
Dockerfile.build  reine Build-Umgebung zum Prüfen des Squid-Fork-Builds
entrypoint.sh     Runtime-Entrypoint für decryptor/encryptor Rollen
```

## Empfohlener Build

Aus dem Repository-Wurzelverzeichnis:

```bash
cp release/config/squid-ng.env.example .env
sudo APPLY=1 release/network/apply-docker-macvlan.sh .env
docker compose build --no-cache
docker compose up -d
```

## Nur Build-Container

```bash
docker build -f release/docker/Dockerfile.build -t squid-ng-squid-fork:build .
docker run --rm squid-ng-squid-fork:build
```

## Runtime-Rollen

Der Multi-Stage-Dockerfile erzeugt ein Image. Die Rolle wird über `SQUIDNG_ROLE` gewählt:

```text
SQUIDNG_ROLE=decryptor
SQUIDNG_ROLE=encryptor
```

Der Entrypoint generiert `/etc/squid-ng/<role>/squid.conf` aus Environment-Werten, setzt optionale Container-Routen und startet Squid im Vordergrund.

## Wichtige Netzwerkgrenze

Für echte IDS/IPS-Sichtbarkeit müssen die Container so verschaltet sein, dass der TCP-Transit `decryptor -> encryptor` durch die Firewall läuft. Docker-Bridge allein ist dafür in der Regel nicht ausreichend. Der mitgelieferte Compose-Pfad erwartet externe macvlan-Netze.
