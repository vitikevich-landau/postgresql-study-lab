ARG POSTGRES_VERSION=16.2
FROM postgres:${POSTGRES_VERSION}-bookworm AS base

FROM base AS build
# pg_wait_sampling v1.1.11, pinned by release commit and archive SHA256.
ADD --checksum=sha256:20538b1543f2004b4bafd43ed8e1de3a50de1aea395fbe81dc9748dc80b982a7 https://codeload.github.com/postgrespro/pg_wait_sampling/tar.gz/7e3a5fc937393596c0a51c5881dd63d7208408d1 /tmp/pg_wait_sampling.tar.gz

# PGDG moves development packages for older PostgreSQL releases to this archive.
RUN set -eux; \
    rm -f /etc/apt/sources.list.d/pgdg.list; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates gcc libc6-dev make; \
    printf '%s\n' 'deb [signed-by=/usr/local/share/keyrings/postgres.gpg.asc] https://apt-archive.postgresql.org/pub/repos/apt bookworm-pgdg-archive main' > /etc/apt/sources.list.d/pgdg-archive.list; \
    apt-get update; \
    cd /tmp; \
    apt-get download "postgresql-server-dev-${PG_MAJOR}=${PG_VERSION}"; \
    dpkg-deb --extract postgresql-server-dev-*.deb /; \
    mkdir /tmp/pg_wait_sampling; \
    tar -xzf /tmp/pg_wait_sampling.tar.gz --strip-components=1 -C /tmp/pg_wait_sampling; \
    cd /tmp/pg_wait_sampling; \
    make USE_PGXS=1 with_llvm=no PG_CONFIG="/usr/lib/postgresql/${PG_MAJOR}/bin/pg_config"; \
    make USE_PGXS=1 with_llvm=no PG_CONFIG="/usr/lib/postgresql/${PG_MAJOR}/bin/pg_config" DESTDIR=/stage install

FROM base AS runtime
COPY --from=build /stage/ /