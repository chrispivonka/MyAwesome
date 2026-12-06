#!/usr/bin/env bash
# CI checks, run by the shared pipeline (custom-checks): SST's generated types first, then lint,
# type check and build, with a placeholder DATABASE_URL (nothing connects to it).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
export DATABASE_URL=postgresql://user:pass@localhost:5432/db NEXT_TELEMETRY_DISABLED=1

bunx sst install
bun run lint
bunx tsc --noEmit
bun run build
