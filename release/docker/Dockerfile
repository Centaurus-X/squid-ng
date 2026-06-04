FROM ubuntu:24.04 AS build

RUN apt-get update && apt-get install -y \
    build-essential ca-certificates curl file pkg-config perl m4 \
    autoconf automake libtool bison flex python3 \
    libssl-dev libcap-dev libxml2-dev libcppunit-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
COPY . /src
RUN PREFIX=/opt/squid-ng BUILD_DIR=/tmp/squid-ng-build /src/release/scripts/build-squid-ng.sh

FROM ubuntu:24.04 AS runtime

RUN apt-get update && apt-get install -y \
    bash ca-certificates openssl iproute2 tini libcap2 libxml2 libstdc++6 \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --system squidng \
    && useradd --system --no-create-home --gid squidng --shell /usr/sbin/nologin squidng

COPY --from=build /opt/squid-ng /opt/squid-ng
COPY release/docker/entrypoint.sh /usr/local/bin/squid-ng-entrypoint
COPY release/scripts/create-mitm-ca.sh /usr/local/lib/squid-ng/create-mitm-ca.sh
RUN chmod +x /usr/local/bin/squid-ng-entrypoint /usr/local/lib/squid-ng/create-mitm-ca.sh \
    && mkdir -p /etc/squid-ng /var/lib/squid-ng /var/log/squid-ng /var/run \
    && chown -R squidng:squidng /etc/squid-ng /var/lib/squid-ng /var/log/squid-ng

EXPOSE 3128 18081
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/squid-ng-entrypoint"]
CMD ["run"]
