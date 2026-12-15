#!/bin/bash
TAG=jwgrenning/wingman-build-rust
if [[ "$1" != "" ]]; then
	TAG=$TAG-$1
fi
echo Building $TAG

cd "$(dirname "$0")"

time docker build -f Dockerfile-wingman-build-rust \
		--tag $TAG \
		. 2>&1 | tee docker-build.log
echo "Now you can:"
echo docker push ${TAG}
