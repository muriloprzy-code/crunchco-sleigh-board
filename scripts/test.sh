#!/usr/bin/env bash
# Run every Sleigh Board %UnitTest inside the running container.
# Exit code is 0 when all tests pass, non-zero otherwise.
#   ./scripts/test.sh            (stack started with `docker compose up -d --build`)
set -euo pipefail
cd "$(dirname "$0")/.."

# Keep Git Bash on Windows from rewriting container paths.
export MSYS_NO_PATHCONV=1

docker compose exec -T iris iris session IRIS -U SC <<'EOF'
do $system.OBJ.Load("/home/irisowner/app/tests/CrunchCo/TestRunner.cls", "ck-d")
do ##class(CrunchCo.TestRunner).RunAndExit("/home/irisowner/app/tests/")
EOF
