# MyAwesome

[![Pipeline](https://github.com/chrispivonka/MyAwesome/actions/workflows/pipeline.yml/badge.svg?branch=main)](https://github.com/chrispivonka/MyAwesome/actions/workflows/pipeline.yml)
[![Release](https://img.shields.io/github/v/release/chrispivonka/MyAwesome?sort=semver)](https://github.com/chrispivonka/MyAwesome/releases/latest)
[![Daily sync](https://github.com/chrispivonka/MyAwesome/actions/workflows/daily-sync.yml/badge.svg)](https://github.com/chrispivonka/MyAwesome/actions/workflows/daily-sync.yml)
[![Last commit](https://img.shields.io/github/last-commit/chrispivonka/MyAwesome/main)](https://github.com/chrispivonka/MyAwesome/commits/main)
[![Open PRs](https://img.shields.io/github/issues-pr/chrispivonka/MyAwesome)](https://github.com/chrispivonka/MyAwesome/pulls)
[![License: MIT](https://img.shields.io/github/license/chrispivonka/MyAwesome)](LICENSE)

[![Next.js](https://img.shields.io/github/package-json/dependency-version/chrispivonka/MyAwesome/next?logo=nextdotjs&label=next)](https://nextjs.org)
[![React](https://img.shields.io/github/package-json/dependency-version/chrispivonka/MyAwesome/react?logo=react&label=react)](https://react.dev)
[![Drizzle](https://img.shields.io/github/package-json/dependency-version/chrispivonka/MyAwesome/drizzle-orm?label=drizzle-orm)](https://orm.drizzle.team)
[![Bun](https://img.shields.io/badge/package%20manager-bun-f9f1e1?logo=bun&logoColor=black)](https://bun.sh)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-pgvector-4169E1?logo=postgresql&logoColor=white)](https://github.com/pgvector/pgvector)
[![Claude](https://img.shields.io/badge/Claude-Haiku%204.5-D97757?logo=anthropic&logoColor=white)](https://www.anthropic.com/claude)
[![AWS](https://img.shields.io/badge/hosted%20on-AWS%20via%20SST-232f3e?logo=amazonwebservices)](https://sst.dev)
[![Dependabot](https://img.shields.io/badge/dependabot-enabled-025e8c?logo=dependabot)](.github/dependabot.yml)
[![Conventional Commits](https://img.shields.io/badge/Conventional%20Commits-1.0.0-fe5196?logo=conventionalcommits&logoColor=white)](https://www.conventionalcommits.org)

An AI-powered curator that turns GitHub's awesome-lists and new tech releases into a personal
discovery feed. It finds "awesome-\*" lists, parses their contents, builds a profile from the repos
you've starred, and ranks the items that are actually relevant to you with local embeddings and
Claude Haiku. The feed filters to what's new today, this week, this month, this year or all time,
so it stays worth checking back on. It's designed to run for about $0 a month (see [Cost](#cost)).

| Site | What it is | Access |
| --- | --- | --- |
| The app (CloudFront URL from `sst deploy`) | Your feed at `/dashboard` | GitHub sign-in |

## Contents

- [Architecture](#architecture)
- [Repository layout](#repository-layout)
- [Getting started](#getting-started)
- [Scripts](#scripts)
- [Testing](#testing)
- [CI/CD and releases](#cicd-and-releases)
- [Infrastructure](#infrastructure)
- [Cost](#cost)
- [Contributing](#contributing)
- [License](#license)

## Architecture

```mermaid
flowchart LR
  subgraph jobs[GitHub Actions jobs]
    discover[Discover<br/>weekly] --> ingest[Ingest READMEs<br/>daily]
    ingest --> embed[Embed locally<br/>Transformers.js]
    embed --> rank[Rank<br/>Claude Haiku, Batch API]
  end
  jobs --> db[(Postgres + pgvector<br/>on Neon)]
  user([You]) --> cf[CloudFront]
  cf --> lambda[Next.js on Lambda<br/>OpenNext via SST]
  lambda --> db
  lambda <--> gh[GitHub OAuth + API]
```

- **App:** Next.js 16 with React 19, Tailwind CSS 4 and shadcn/ui; Auth.js with GitHub OAuth;
  Octokit reads your stars.
- **Data:** Postgres with pgvector, through Drizzle ORM. Production uses Neon; local development
  uses the `pgvector/pgvector` container in `docker-compose.yml`.
- **Pipeline jobs:** `discover` finds lists, `ingest` parses them into items and diffs for new
  entries, `embed` vectorizes items locally for free, and `rank` pre-filters about 150 candidates
  per user with pgvector, then scores them with Claude Haiku 4.5 over the Batch API.
- **Hosting:** AWS Lambda behind CloudFront with static assets on S3, from `sst.config.ts`.

## Repository layout

```
src/
  app/               Next.js App Router pages and API routes (dashboard, auth callback...)
  components/        UI built on shadcn/ui
  lib/
    db/              Drizzle schema and client (postgres.js)
    ai/              Ranking helpers
scripts/
  discover.ts        Find awesome-list repos
  ingest.ts          Parse each list's README into items
  embed.ts           Embed items locally
  rank.ts            Build each user's shortlist and score it with Claude
  ci.sh              CI checks: SST types, lint, type check, the OpenNext build
  deploy.sh          The SST deploy the pipeline runs on every release
drizzle/             Generated SQL migrations
sst.config.ts        AWS infrastructure (Lambda, CloudFront, S3, secrets)
docker-compose.yml   Local Postgres with pgvector
```

## Getting started

### Prerequisites

| Tool | Version | Pinned in |
| --- | --- | --- |
| [Bun](https://bun.sh) | 1.4 | `bun.lock` (install the current release) |
| [Node.js](https://nodejs.org) | 26 | used by Next.js and the OpenNext build |
| [Docker](https://www.docker.com) | any recent | local Postgres |

### Run it locally

1. Start Postgres with pgvector:
   ```sh
   docker compose up -d
   ```
2. Copy `.env.example` to `.env.local` and fill in:
   - `DATABASE_URL`: the Compose default works as is,
     `postgresql://myawesome:myawesome@localhost:5432/myawesome`.
   - `GITHUB_CLIENT_ID` and `GITHUB_CLIENT_SECRET`: an OAuth App from
     <https://github.com/settings/developers> with the callback
     `http://localhost:3000/api/auth/callback/github`.
   - `AUTH_SECRET`: any random string (`openssl rand -base64 33`).
   - `ANTHROPIC_API_KEY`: only needed for `bun run rank`.
3. Install and push the schema:
   ```sh
   bun install
   bun run db:push
   ```
4. Get some data (no API key needed for these):
   ```sh
   bun run discover
   bun run ingest
   bun run embed
   ```
5. Start the app with `bun run dev`, sign in with GitHub, then run `bun run rank` to build your
   recommendations.

## Scripts

| Command | What it does |
| --- | --- |
| `bun run dev` | Start the Next.js dev server |
| `bun run build` | Production build |
| `bun run lint` | ESLint (including the React Compiler purity checks) |
| `bun run discover` | Find awesome-list repos (from `sindresorhus/awesome` and a GitHub topic search) |
| `bun run ingest` | Parse each tracked list's README into items, diffing for new entries |
| `bun run embed` | Embed any items without a vector, fully locally |
| `bun run rank` | Shortlist per user with pgvector, then score with Claude Haiku 4.5 over the Batch API |
| `bun run db:push` / `db:generate` / `db:migrate` / `db:studio` | Drizzle schema management |

## Testing

There's no test suite yet. CI's `scripts/ci.sh` generates SST's types, then runs ESLint, `tsc` and
the same OpenNext build `sst deploy` uses, so an update that breaks only the Lambda bundle fails on
its pull request.

## CI/CD and releases

CI and deploys come from the shared
[`chrispivonka/github-actions`](https://github.com/chrispivonka/github-actions) pipeline
(`.github/workflows/pipeline.yml`), which detects the languages in the repo and runs the matching
checks.

| Event | What happens |
| --- | --- |
| Pull request | PR title check, secret and vulnerability scans, workflow lint, then `scripts/ci.sh` |
| Merge to `main` | CI, then a release; `feat`, `fix`, `perf`, `refactor`, `revert` or breaking changes also deploy to production |
| Manual run | Redeploy a release tag to production (rollback) |
| Mondays 06:00 UTC | `discover.yml` runs `bun run discover` |
| Daily 07:00 UTC | `daily-sync.yml` runs `ingest`, `embed` and `rank` |

- **There are no preview environments.** Merging to `main` is what goes live.
- The two scheduled jobs use the shared `run-task.yml`; a failing scheduled run is tracked in one
  issue until it passes. Both can be run by hand from the Actions tab.
- PR titles must follow [Conventional Commits](https://www.conventionalcommits.org); the title
  decides whether a merge deploys.
- Dependabot opens weekly updates for bun packages and GitHub Actions. Updates, majors included,
  merge themselves once the pipeline passes (`merge-when-green.yml`). TypeScript 7 is skipped until
  typescript-eslint supports it.

## Infrastructure

The production deploy (`scripts/deploy.sh`) sets the SST secrets (`DatabaseUrl`, `GithubClientId`,
`GithubClientSecret`, `AuthSecret`, `AnthropicApiKey`) from the repository's secrets and runs
`sst deploy --stage production`. SST builds the app with OpenNext (pinned in `sst.config.ts`) and
deploys a Lambda function behind CloudFront with static assets on S3.

- **No stored AWS keys.** The pipeline signs in with GitHub's OIDC provider and assumes
  `AWS_DEPLOY_ROLE_ARN`, a role that trusts only this repository's `production` environment and is
  scoped to this app's resources (Lambda, S3 and IAM names starting `myawesome-`, CloudFront, and SSM
  parameters under `/sst/*`). If a deploy fails with `AccessDenied` for one action, add that action
  rather than widening the policy.
- **Secrets** (`DATABASE_URL`, `OAUTH_CLIENT_ID`, `OAUTH_CLIENT_SECRET`, `AUTH_SECRET`,
  `ANTHROPIC_API_KEY`) are repository secrets. GitHub reserves the `GITHUB_` prefix, hence
  `OAUTH_CLIENT_*`; the deploy maps them to the `GithubClient*` SST secrets, which SST stores
  encrypted in SSM.
- **The production stage is protected:** `removal: "retain"` and `protect: true` in
  `sst.config.ts` stop a stray `sst remove` from deleting it.
- **The database** is Neon's free tier with the `vector` extension; run `bun run db:migrate`
  against it after a schema change.
- **First deploy:** the GitHub OAuth App's callback needs the CloudFront URL, so deploy once with
  placeholder OAuth values, create the OAuth App with homepage `https://<cloudfront-url>` and
  callback `https://<cloudfront-url>/api/auth/callback/github`, update the two secrets, and deploy
  again.

## Cost

Neon's free tier, GitHub Actions cron and local embeddings cost nothing. Lambda's free tier (1M
requests and 400,000 GB-seconds a month) doesn't expire, and CloudFront and S3 at this traffic
stay well under a dollar a month. The one real cost is the Haiku ranking pass, kept small on
purpose: pgvector pre-filters to about 150 candidates before any model call, it runs through the
50%-off Batch API, and the shared instructions are prompt-cached. Expect a few cents a month;
lower `RANK_SHORTLIST_SIZE` or the ranking cadence to spend less.

## Contributing

This is a personal project, but issues and suggestions are welcome. Branch from `main`, keep pull
request titles in Conventional Commit form, and make sure `scripts/ci.sh` passes.

## License

[MIT](LICENSE)
