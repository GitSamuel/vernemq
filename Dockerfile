FROM erlang:26.2-slim AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential git libsnappy-dev libssl-dev cmake ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
COPY . .
RUN make rel


FROM debian:bookworm-slim

RUN apt-get update && apt-get -y install --no-install-recommends \
        bash procps openssl iproute2 curl jq libsnappy1v5 net-tools nano ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && addgroup --gid 10000 vernemq \
    && adduser --uid 10000 --system --ingroup vernemq --home /vernemq \
        --disabled-password vernemq

WORKDIR /vernemq

ENV DOCKER_VERNEMQ_KUBERNETES_LABEL_SELECTOR="app=vernemq" \
    DOCKER_VERNEMQ_LOG__CONSOLE=console \
    PATH="/vernemq/bin:$PATH"

COPY --from=builder --chown=10000:10000 /src/_build/default/rel/vernemq /vernemq
COPY --chown=10000:10000 docker/bin/vernemq.sh      /usr/sbin/start_vernemq
COPY --chown=10000:10000 docker/bin/join_cluster.sh /usr/sbin/join_cluster
COPY --chown=10000:10000 docker/files/vm.args       /vernemq/etc/vm.args

RUN ln -s /vernemq/etc /etc/vernemq \
 && ln -s /vernemq/data /var/lib/vernemq \
 && ln -s /vernemq/log  /var/log/vernemq

EXPOSE 1883 8883 8080 44053 4369 8888 \
       9100 9101 9102 9103 9104 9105 9106 9107 9108 9109

VOLUME ["/vernemq/log", "/vernemq/data", "/vernemq/etc"]
HEALTHCHECK CMD vernemq ping | grep -q pong
USER vernemq
CMD ["start_vernemq"]
