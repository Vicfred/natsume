#!/bin/bash
set -eu
cd -- "$(dirname -- "$0")"
bash scripts/av1.sh
bash scripts/x265.sh --12bit
