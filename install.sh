#!/usr/bin/env bash
# New machine: link the configs, then install the software they expect.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
./link.sh
./packages.sh
