#!/bin/zsh
set -eu
cd "$(dirname "$0")"
./build.sh
open "$PWD/WindWorks.app"
