#!/usr/bin/env bash
# Starts the servers in an image that has the Pharo tests, runs the checks, and stops the image.
#
#     ./with-pharo.sh path/to/pharo path/to/Pharo.image
#
# Run `npm ci` first.

set -euo pipefail
vm=$1
image=$2
cd "$(dirname "${BASH_SOURCE[0]}")"
export PHARO_SERVER=127.0.0.1:8080 PHARO_EXAMPLE=127.0.0.1:8081

# Job control gives Pharo a process group of its own, so that the end also reaches
# the machine behind a script that starts it.
set -m
"$vm" "$image" --no-default-preferences eval --no-quit \
  "CwScenarioServer startOn: 8080. CwExample startOn: 8081" &
pharo=$!
set +m
trap 'kill -- "-$pharo" 2>/dev/null || true' EXIT

for address in "$PHARO_SERVER/vectors" "$PHARO_EXAMPLE/page"; do
  curl --silent --show-error --fail --output /dev/null \
    --retry 60 --retry-delay 1 --retry-all-errors --max-time 90 "http://$address"
done

npm run check
