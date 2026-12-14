#!/bin/zsh
set -eu
cd "$(dirname "$0")"
mkdir -p .build
swiftc -O -whole-module-optimization -D CHECK -module-cache-path .build/modules Sources/*.swift Tests/*.swift -o .build/Checks
.build/Checks "$@"
