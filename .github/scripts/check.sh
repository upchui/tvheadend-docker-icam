#!/usr/bin/env bash
# Compares the current sources with the ones the published images were built from
# (image label thealhu.sources) and writes the needed builds to $GITHUB_OUTPUT.
set -euo pipefail

head_of() {
  local sha
  sha=$(git ls-remote "https://github.com/$1.git" refs/heads/master | cut -f1)
  [ -n "$sha" ] || { echo "::error::No master branch found in $1" >&2; return 1; }
  echo "$sha"
}

published_sources() {
  docker buildx imagetools inspect "$IMAGE:$1" --format '{{json .Image}}' |
    jq -r '[.. | objects | .Labels? // empty | ."thealhu.sources" // empty] | first // ""'
}

tvheadend=$(head_of tvheadend/tvheadend)
lsio=$(head_of linuxserver/docker-tvheadend)

builds='[]'
while read -r dir runner prefix; do
  sources="tvheadend=$tvheadend docker-tvheadend=$lsio files=$(git rev-parse "HEAD:$dir")"
  published=$(published_sources "${prefix}latest")
  echo "$dir: current   $sources"
  echo "$dir: published ${published:-unknown}"
  if [ "$FORCE" = true ] || [ "$sources" != "$published" ]; then
    builds=$(jq -c --arg dir "$dir" --arg runner "$runner" --arg prefix "$prefix" --arg sources "$sources" \
      '. + [{dir: $dir, runner: $runner, prefix: $prefix, sources: $sources}]' <<< "$builds")
  fi
done <<'LIST'
x64 ubuntu-latest
aarch64 ubuntu-24.04-arm aarch64-
LIST

# continue the v2.7.x numbering of the tags on Docker Hub
version=$(curl -fsS --retry 5 "https://hub.docker.com/v2/repositories/$IMAGE/tags?page_size=100&ordering=last_updated" |
  jq -er '[.results[].name | capture("^(aarch64-)?v2\\.7\\.(?<n>[0-9]+)$").n | tonumber] | max // error("no v2.7.x tag found") | "v2.7.\(. + 1)"')

{
  echo "builds=$builds"
  echo "version=$version"
  echo "tvheadend=$tvheadend"
  echo "lsio=$lsio"
} | tee -a "$GITHUB_OUTPUT"
