FROM debian:bookworm-slim AS toolchain

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl zstd \
    && rm -rf /var/lib/apt/lists/*
COPY lean-toolchain /tmp/lean-toolchain
RUN version="$(cut -d: -f2 /tmp/lean-toolchain)" \
    && curl --fail --location --retry 3 --output /tmp/lean.tar.zst \
        "https://github.com/leanprover/lean4/releases/download/${version}/lean-${version#v}-linux.tar.zst" \
    && mkdir /opt/lean \
    && tar --zstd --extract --file=/tmp/lean.tar.zst --strip-components=1 --directory=/opt/lean

FROM debian:bookworm-slim
COPY --from=toolchain /opt/lean /opt/lean
ENV PATH="/opt/lean/bin:${PATH}"
WORKDIR /proof
CMD ["lake", "build"]
