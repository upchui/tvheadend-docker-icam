#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

# without these variables the latest upstream commits are built
IMAGE="${IMAGE:-thealhu/tvheadend-aarch64}"
TVHEADEND_COMMIT="${TVHEADEND_COMMIT:-$(git ls-remote https://github.com/tvheadend/tvheadend.git refs/heads/master | cut -f1)}"
LSIO_COMMIT="${LSIO_COMMIT:-master}"
VERSION="${VERSION:-local}"
# what the image was built from, the GitHub workflow compares it to find changes
SOURCES="${SOURCES:-}"

rm -rf docker-tvheadend
git clone https://github.com/linuxserver/docker-tvheadend.git
git -C docker-tvheadend checkout -q "$LSIO_COMMIT"
mkdir docker-tvheadend/patches/argtable
mkdir docker-tvheadend/patches/libdvbcsa
mkdir docker-tvheadend/patches/tvheadend
mv docker-tvheadend/patches/config.guess docker-tvheadend/patches/argtable/
mv docker-tvheadend/patches/config.sub docker-tvheadend/patches/argtable/
cp files/libdvbcsa.patch docker-tvheadend/patches/libdvbcsa/
cp files/tvheadend43.patch docker-tvheadend/patches/tvheadend/
cp files/10-adduser docker-tvheadend/
cp files/Dockerfile docker-tvheadend/Dockerfile
cp files/metric_heartbeat.sh docker-tvheadend/metric_heartbeat.sh
cd docker-tvheadend/
docker build --platform linux/arm64 \
  --build-arg TVHEADEND_COMMIT="$TVHEADEND_COMMIT" \
  --build-arg VERSION="$VERSION" \
  --build-arg BUILD_DATE="$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --label "thealhu.sources=$SOURCES" \
  -t "$IMAGE" --network host --pull --no-cache .
