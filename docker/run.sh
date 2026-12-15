#!/bin/bash

TAG=jwgrenning/wingman-build-rust
if [[ "$1" != "" ]]; then
  TAG=$TAG-$1
fi

HOST_WORKDIR=${PWD}
WORKDIR=/home
COMMAND=${2:-/bin/bash}

docker run \
  --rm \
  --name wingman-build-rust \
  --volume "${HOST_WORKDIR}":"${WORKDIR}" \
  --workdir "${WORKDIR}" \
  -it $TAG \
  $COMMAND
