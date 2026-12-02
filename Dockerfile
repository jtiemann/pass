# syntax=docker/dockerfile:1
ARG ELIXIR_IMAGE=elixir:1.18.3-otp-27-slim
FROM node:22-bookworm-slim AS node

FROM ${ELIXIR_IMAGE} AS build
RUN apt-get update && apt-get install -y --no-install-recommends build-essential git ca-certificates \
    && rm -rf /var/lib/apt/lists/*
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm
WORKDIR /app
ENV MIX_ENV=prod
RUN mix local.hex --force && mix local.rebar --force
COPY mix.exs mix.lock ./
COPY config config
RUN mix deps.get --only prod && mix deps.compile
COPY assets/package.json assets/package-lock.json assets/
RUN npm ci --prefix assets --ignore-scripts
COPY assets assets
COPY lib lib
COPY priv priv
RUN mix compile --warnings-as-errors && mix assets.deploy && mix release

FROM build AS test
ENV MIX_ENV=test
RUN mix deps.get && mix deps.compile
COPY test test
COPY .formatter.exs .formatter.exs
CMD ["mix", "precommit"]

FROM debian:bookworm-slim AS runtime
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl libstdc++6 openssl libncurses6 \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid 10001 pass && useradd --uid 10001 --gid pass --home-dir /app pass
WORKDIR /app
ENV LANG=C.UTF-8 PHX_SERVER=true PORT=4000 HOME=/app ERL_CRASH_DUMP=/tmp/erl_crash.dump
COPY --from=build --chown=pass:pass /app/_build/prod/rel/pass ./
COPY --chown=pass:pass docker/entrypoint.sh /app/entrypoint.sh
RUN chmod 755 /app/entrypoint.sh
USER pass:pass
EXPOSE 4000
HEALTHCHECK --interval=10s --timeout=5s --start-period=30s --retries=12 \
    CMD curl --fail --silent --output /dev/null http://127.0.0.1:4000/health || exit 1
ENTRYPOINT ["/app/entrypoint.sh"]
CMD ["server"]
