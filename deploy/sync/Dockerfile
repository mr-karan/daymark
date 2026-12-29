FROM ubuntu:24.04 AS build
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    ca-certificates curl git unzip clang-19 lld-19 binutils libc6-dev \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /work
COPY scripts scripts
RUN bash scripts/install-toolchain.sh && bash scripts/bootstrap.sh
COPY workspace.blood .
COPY src src
COPY src_store src_store
COPY src_sync src_sync
COPY cmd cmd
RUN bash scripts/store.sh build daymark_sync_cmd.main --release -o /work/daymark-sync

FROM ubuntu:24.04
RUN install -d -o 10001 -g 10001 -m 700 /data
COPY --from=build /work/daymark-sync /usr/local/bin/daymark-sync
USER 10001:10001
EXPOSE 8787
ENTRYPOINT ["daymark-sync"]
CMD ["serve", "--data", "/data", "--bind", "0.0.0.0:8787"]
