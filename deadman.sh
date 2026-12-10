#!/usr/bin/env bash
set -eu

kubectl -n monitoring exec -it deployment/deadman -- \
  python3 /etc/deadman/deadman "$@" /etc/deadman/deadman.conf
