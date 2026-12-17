#!/bin/bash

TAG=jwgrenning/wingman-build-rust
HOST_WORKDIR=${PWD}
WORKDIR=/home

if [[ $# -eq 0 ]]; then
  docker run \
    --rm \
    --name wingman-build-rust \
    --volume "${HOST_WORKDIR}":"${WORKDIR}" \
    --workdir "${WORKDIR}" \
    -it "$TAG" \
    /bin/bash
  exit $?
fi

SCRIPT=$1
shift

# An absolute path inside the mounted directory becomes the path the
# container sees. Anything else is used as given, relative to that directory.
if [[ "$SCRIPT" = "$HOST_WORKDIR/"* ]]; then
  SCRIPT="${SCRIPT#"$HOST_WORKDIR"/}"
fi

docker run \
  --rm \
  --name wingman-build-rust \
  --volume "${HOST_WORKDIR}":"${WORKDIR}" \
  --workdir "${WORKDIR}" \
  "$TAG" \
  bash "$SCRIPT" "$@"
