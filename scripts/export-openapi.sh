#!/usr/bin/env bash
# Regenerate docs/openapi.yaml from the running app: the same document CrunchCo.REST.DocsBase serves at
# /crunchco/api/v1/openapi.json, written as YAML. The test CrunchCo.Test.Docs checks that the file is current.
#   ./scripts/export-openapi.sh            (stack started with `docker compose up -d --build`)
set -euo pipefail
cd "$(dirname "$0")/.."

# Keep Git Bash on Windows from rewriting container paths.
export MSYS_NO_PATHCONV=1

docker compose exec -T iris iris session IRIS -U SC <<'EOF'
set yaml = ##class(CrunchCo.REST.OpenAPI).ToYAML(##class(CrunchCo.REST.OpenAPI).Build("CrunchCo.Batch.API", "/crunchco/api/v1"))
set file = ##class(%Stream.FileCharacter).%New()
set file.TranslateTable = "UTF8"
do file.LinkToFile("/tmp/openapi.yaml")
do file.Write(yaml)
do file.%Save()
halt
EOF
docker compose exec -T iris cat /tmp/openapi.yaml > docs/openapi.yaml
echo "docs/openapi.yaml updated"
