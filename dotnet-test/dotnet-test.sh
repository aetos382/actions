#!/usr/bin/env bash
# dotnet-test action の本体。action.yml から、build か test を引数にして呼ばれる。
# - EXTRA_ARGS：dotnet コマンドに足す引数（1 行に 1 つ）
# RUNNER_TEMP はランナーが設定する。
set -euo pipefail

# 空白を含む引数を渡せるように、行で区切る。空の行は無視する。
args=()
while IFS= read -r line; do
  [ -n "${line}" ] || continue
  args+=("${line}")
done <<<"${EXTRA_ARGS}"

case "$1" in
  build)
    dotnet build --configuration Release "-bl:${RUNNER_TEMP}/dotnet-test/build.binlog" "${args[@]}"
    ;;
  test)
    dotnet test --no-build --configuration Release --coverage --report-gh "${args[@]}"
    ;;
  *)
    echo "::error::Unknown command: $1"
    exit 1
    ;;
esac
