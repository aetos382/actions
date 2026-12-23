#!/usr/bin/env bash
# verify-actions-lock action の本体。リポジトリの直下で、action.yml から呼ばれる。
# GH_TOKEN に、GitHub API を読めるトークンを渡す。
set -euo pipefail

# Renovate は constraints.ghActionsLock のバージョンで actions.lock を作り直すので、同じバージョンで
# 検証する。
if ! version="$(jq -er '.constraints.ghActionsLock | strings' renovate.json)"; then
  echo "::error::Could not read constraints.ghActionsLock from renovate.json."
  exit 1
fi

gh extension install github/gh-actions-lock --pin "${version}"

if ! gh actions-lock --verify --fail-on-warning --no-interactive; then
  echo "::error::gh actions-lock reported problems. If the lockfile is out of date, run \"gh actions-lock\" and commit the result."
  exit 1
fi
