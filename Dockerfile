# syntax=docker/dockerfile:1

# Download the upstream release binary for the target architecture (checksum verified).
FROM --platform=$BUILDPLATFORM alpine:3.25 AS fetch
ARG CLIPROXY_RELEASE
ARG TARGETARCH
RUN apk add --no-cache curl jq
RUN set -eu; \
  if [ -z "${CLIPROXY_RELEASE:-}" ]; then \
    CLIPROXY_RELEASE=$(curl -fsS https://api.github.com/repos/vayungodara/cliproxy-rs/releases/latest | jq -r .tag_name); \
  fi; \
  case "$TARGETARCH" in \
    amd64) TRIPLE=x86_64-unknown-linux-gnu ;; \
    arm64) TRIPLE=aarch64-unknown-linux-gnu ;; \
    *) echo "unsupported arch: $TARGETARCH"; exit 1 ;; \
  esac; \
  NAME="cliproxy-${CLIPROXY_RELEASE#v}-${TRIPLE}"; \
  URL="https://github.com/vayungodara/cliproxy-rs/releases/download/${CLIPROXY_RELEASE}"; \
  mkdir /tmp/cliproxy && cd /tmp/cliproxy; \
  curl -fsSLO "${URL}/${NAME}.tar.gz"; \
  curl -fsSLO "${URL}/SHA256SUMS"; \
  grep " ${NAME}.tar.gz$" SHA256SUMS | sha256sum -c -; \
  tar xf "${NAME}.tar.gz"; \
  install -D -m 0755 "${NAME}/cliproxy" /out/cliproxy

# glibc base: native plugins are Go c-shared libraries built for glibc, which musl cannot dlopen.
FROM ghcr.io/leonardoiz/ct-base-debian:0.1
COPY --from=fetch /out/cliproxy /usr/local/bin/cliproxy
COPY root/ /
RUN ["ct-init", "check"]
EXPOSE 8317
VOLUME /data
