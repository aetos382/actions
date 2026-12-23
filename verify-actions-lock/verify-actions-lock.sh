#!/usr/bin/env bash
# verify-actions-lock action の本体。リポジトリの直下で、action.yml から、次の環境変数を渡して呼ばれる。
# - EXCLUDE：検査しないワークフローのパス（1 行に 1 つ）
# - GH_TOKEN：GitHub API を読むためのトークン
set -euo pipefail

# Renovate は constraints.ghActionsLock のバージョンで actions.lock を作り直すので、同じバージョンで
# 検証する。
if ! version="$(jq -er '.constraints.ghActionsLock | strings' renovate.json)"; then
  echo "::error::Could not read constraints.ghActionsLock from renovate.json."
  exit 1
fi

declare -A excluded=()
while IFS= read -r path; do
  [ -n "${path}" ] || continue
  # 書き間違いか、消したワークフローの消し忘れなので止める。
  if [ ! -f "${path}" ]; then
    echo "::error::${path} in exclude does not exist."
    exit 1
  fi
  excluded["${path}"]=1
done <<<"${EXCLUDE}"

# gh actions-lock には除外のオプションが無いので、検査するワークフローを引数で渡す。
shopt -s nullglob
workflows=()
for path in .github/workflows/*.yml .github/workflows/*.yaml; do
  [ -z "${excluded["${path}"]:-}" ] || continue
  workflows+=("${path}")
done
# 引数が無いと、gh actions-lock は除外したものも含めてすべて検査する。
if [ "${#workflows[@]}" -eq 0 ]; then
  echo "::error::There is no workflow to verify."
  exit 1
fi

gh extension install github/gh-actions-lock --pin "${version}"

if ! gh actions-lock --verify --fail-on-warning --no-interactive "${workflows[@]}"; then
  echo "::error::gh actions-lock reported problems. If the lockfile is out of date, run \"gh actions-lock\" and commit the result."
  exit 1
fi
