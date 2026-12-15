###############################################################################
# YutoriAo
###############################################################################
# A small, immutable workstation image: Universal Blue base-main, niri and
# Noctalia. Renovate keeps the image digests below up to date.
#
# Build stages:
#   1. brew - Homebrew integration files from Universal Blue
#   2. ctx  - Build scripts and custom files, mounted during the build
#   3. main - base-main with one RUN for each build script
###############################################################################

FROM ghcr.io/ublue-os/brew:latest@sha256:76e03a8e391b7a333fa9a857ba930e9b8d95c674418db3d09888ce972382db88 AS brew

FROM scratch AS ctx
COPY build /build
COPY custom /custom
COPY cosign.pub /cosign.pub
COPY --from=brew /system_files /oci/brew

# The Fedora major version is pinned on purpose. A Fedora upgrade is a deliberate change.
FROM ghcr.io/ublue-os/base-main:45@sha256:e7b80277353fe74b101d8adc8d6ef273494081f544f60c4828b71829f3448d7e

# Image identity. The defaults let local builds work without build arguments.
ARG IMAGE_NAME="yutoriao"
ARG IMAGE_VENDOR="tepene"
ARG UBLUE_IMAGE_TAG="stable"
ARG BASE_IMAGE_NAME="base-main"
ARG VERSION=""

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build/00-image-info.sh

# Keep downloaded packages in the cache mount and skip weak dependencies for the
# whole build. 90-cleanup.sh resets both options. The copy breaks the hard link
# to the file in the base image layer.
RUN cp /etc/dnf/dnf.conf /etc/dnf/dnf.conf.tmp \
    && mv /etc/dnf/dnf.conf.tmp /etc/dnf/dnf.conf \
    && dnf5 config-manager setopt keepcache=1 install_weak_deps=0

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build/10-overlay.sh

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build/20-desktop.sh

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache/libdnf5 \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build/25-dev.sh

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build/30-workarounds.sh

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    /ctx/build/40-signature-policy.sh

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build/90-cleanup.sh

# OCI labels. They come late, so that a label change does not rebuild the layers above.
ARG IMAGE_DESC="A small, immutable workstation image with niri and Noctalia."
ARG IMAGE_CREATED=""
ARG IMAGE_KEYWORDS="yutoriao,niri,noctalia,bootc,ublue,universal-blue"
ARG IMAGE_REF="main"
ARG SHA_HEAD_SHORT=""

LABEL org.opencontainers.image.title="${IMAGE_NAME}" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.revision="${SHA_HEAD_SHORT}" \
      org.opencontainers.image.description="${IMAGE_DESC}" \
      org.opencontainers.image.source="https://github.com/${IMAGE_VENDOR}/${IMAGE_NAME}/blob/${IMAGE_REF}/Containerfile" \
      org.opencontainers.image.url="https://github.com/${IMAGE_VENDOR}/${IMAGE_NAME}" \
      org.opencontainers.image.vendor="${IMAGE_VENDOR}" \
      org.opencontainers.image.created="${IMAGE_CREATED}" \
      io.artifacthub.package.readme-url="https://raw.githubusercontent.com/${IMAGE_VENDOR}/${IMAGE_NAME}/refs/heads/main/README.md" \
      io.artifacthub.package.keywords="${IMAGE_KEYWORDS}" \
      io.artifacthub.package.license="Apache-2.0" \
      io.artifacthub.package.deprecated="false" \
      containers.bootc="1"

CMD ["/sbin/init"]

RUN bootc container lint --fatal-warnings
