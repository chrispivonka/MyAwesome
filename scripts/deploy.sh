#!/usr/bin/env bash
# Deploys to the SST `production` stage; run by the shared pipeline (the `script` deployment in
# pipeline.yml) with AWS credentials and the app's secrets in the environment.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
: "${DATABASE_URL:?}" "${OAUTH_CLIENT_ID:?}" "${OAUTH_CLIENT_SECRET:?}" "${AUTH_SECRET:?}" "${ANTHROPIC_API_KEY:?}"
export NEXT_TELEMETRY_DISABLED=1

bunx sst secret set DatabaseUrl "$DATABASE_URL" --stage production
bunx sst secret set GithubClientId "$OAUTH_CLIENT_ID" --stage production
bunx sst secret set GithubClientSecret "$OAUTH_CLIENT_SECRET" --stage production
bunx sst secret set AuthSecret "$AUTH_SECRET" --stage production
bunx sst secret set AnthropicApiKey "$ANTHROPIC_API_KEY" --stage production
bunx sst deploy --stage production
