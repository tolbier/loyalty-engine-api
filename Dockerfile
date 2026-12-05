# Builds the release of docs/DEPLOYMENT.md. The versions match .tool-versions.
ARG ELIXIR_VERSION=1.20.5
ARG OTP_VERSION=29.1.2
ARG DEBIAN_VERSION=trixie-20261123-slim

ARG BUILDER_IMAGE="hexpm/elixir:${ELIXIR_VERSION}-erlang-${OTP_VERSION}-debian-${DEBIAN_VERSION}"
ARG RUNNER_IMAGE="debian:${DEBIAN_VERSION}"

FROM ${BUILDER_IMAGE} AS builder

RUN apt-get update \
  && apt-get install -y --no-install-recommends build-essential git \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app

RUN mix local.hex --force && mix local.rebar --force

ENV MIX_ENV="prod"

# Dependencies first, so they are cached while only the code changes.
COPY mix.exs mix.lock ./
COPY apps/loyalty_engine/mix.exs apps/loyalty_engine/
COPY apps/loyalty_engine_api/mix.exs apps/loyalty_engine_api/
RUN mix deps.get --only $MIX_ENV

COPY config/config.exs config/prod.exs config/
RUN mix deps.compile

COPY apps apps
RUN mix compile

# Runtime configuration is read when the release starts.
COPY config/runtime.exs config/
RUN mix release

FROM ${RUNNER_IMAGE}

RUN apt-get update \
  && apt-get install -y --no-install-recommends libstdc++6 openssl libncurses6 locales ca-certificates libsctp1 \
  && rm -rf /var/lib/apt/lists/* \
  && sed -i '/en_US.UTF-8/s/^# //g' /etc/locale.gen \
  && locale-gen

ENV LANG=en_US.UTF-8 LANGUAGE=en_US:en LC_ALL=en_US.UTF-8 MIX_ENV="prod"

WORKDIR /app
RUN chown nobody /app

COPY --from=builder --chown=nobody:root /app/_build/prod/rel/loyalty_engine_api ./

USER nobody

CMD ["/app/bin/loyalty_engine_api", "start"]
