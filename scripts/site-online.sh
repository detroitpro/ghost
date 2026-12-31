#!/usr/bin/env bash
# Puts site/ online: heyghost.app, on Cloudflare Pages (docs/site.md). Needs npx, and CLOUDFLARE_API_TOKEN and
# CLOUDFLARE_ACCOUNT_ID of someone who may. With PREVIEW=1 it goes to an address of its own instead.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -r site/. "$work/"
# The page tells people to hand this to their coding agent.
cp docs/agent-setup.md "$work/agents.md"
branch=main
[[ -z ${PREVIEW:-} ]] || branch=preview
export WRANGLER_SEND_METRICS=false
npx --yes wrangler@4 pages deploy "$work" --project-name heyghost-app --branch "$branch" --commit-dirty=true
