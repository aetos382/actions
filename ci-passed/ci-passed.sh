#!/usr/bin/env bash
# ci-passed action の本体。action.yml から、次の環境変数を渡して呼ばれる。
# - NEEDS：呼ぶジョブの toJSON(needs)
# - ALLOW_SKIPPED：skipped を認めるジョブの ID（空白か改行で区切る）
# - GH_TOKEN：ワークフローのファイルを読むためのトークン
# GITHUB_JOB、GITHUB_REPOSITORY、GITHUB_WORKFLOW_REF、GITHUB_WORKFLOW_SHA はランナーが設定する。
#
# 問題はすべて ::error:: で報告してから失敗する。1 つ目で止めると、直して実行し直すまで残りが分からないため。
set -euo pipefail

status=0

# --- 入力の確認 ---

if ! jq -e 'type == "object"' <<<"${NEEDS}" >/dev/null 2>&1; then
  # 呼ぶ側に書く式をそのまま示すので、展開させない。
  # shellcheck disable=SC2016
  echo '::error::The needs input is not a JSON object. Pass ${{ toJSON(needs) }}.'
  exit 1
fi

# 空白と改行のどちらで区切っても受け付ける。read -d '' は入力の終わりで 1 を返すので || true で受ける。
# 単語分割で読むので、ジョブ ID に glob の文字があっても展開されない。
allowed=()
read -r -d '' -a allowed <<<"${ALLOW_SKIPPED}" || true
allowed_json="$(jq -nc '$ARGS.positional' --args ${allowed[@]+"${allowed[@]}"})"

# needs にないジョブ ID は、書き間違いか、needs から消したジョブの消し忘れなので止める。
unknown="$(jq -r --argjson allowed "${allowed_json}" \
  '. as $needs | $allowed[] | select(. as $job | $needs | has($job) | not)' <<<"${NEEDS}")"
while IFS= read -r job; do
  [ -n "${job}" ] || continue
  echo "::error::Job ${job} in allow-skipped is not listed under needs of ${GITHUB_JOB}."
  status=1
done <<<"${unknown}"

# --- 結果の確認 ---
# if: always() で動くので、ほかのジョブの failure、cancelled、skipped はどれもここで拒む。
# skipped だけは、allow-skipped に書いたジョブに限って認める。

jq -r 'to_entries[] | "\(.key): \(.value.result)"' <<<"${NEEDS}"
failed="$(jq -r --argjson allowed "${allowed_json}" '
  to_entries[]
  | select(.value.result != "success")
  | select(.value.result != "skipped" or (.key | IN($allowed[]) | not))
  | "::error::Job \(.key) ended with \(.value.result)."
' <<<"${NEEDS}")"
if [ -n "${failed}" ]; then
  printf '%s\n' "${failed}"
  status=1
fi

# --- 構造の確認 ---
# needs に入れ忘れたジョブは、失敗してもこのチェックを通ってしまい、ほかに気付く手段がない。
# そこで、この実行のワークフローのファイルを読み、自分以外のジョブがすべて needs にあるか確かめる。

if ! command -v yq >/dev/null 2>&1; then
  echo '::error::yq is not available on this runner. Use a GitHub-hosted Ubuntu runner, which has yq preinstalled.'
  exit 1
fi

# GITHUB_WORKFLOW_REF は <owner>/<repo>/<path>@<ref> なので、ファイル名によらずパスが分かる。
workflow_path="${GITHUB_WORKFLOW_REF#"${GITHUB_REPOSITORY}/"}"
if [ "${workflow_path}" = "${GITHUB_WORKFLOW_REF}" ]; then
  echo "::error::GITHUB_WORKFLOW_REF (${GITHUB_WORKFLOW_REF}) does not start with ${GITHUB_REPOSITORY}/."
  exit 1
fi
workflow_path="${workflow_path%%@*}"

# checkout せずに、この実行のコミット（GITHUB_WORKFLOW_SHA）のファイルだけを API で読む。
if ! workflow="$(gh api -H 'Accept: application/vnd.github.raw+json' \
  "repos/${GITHUB_REPOSITORY}/contents/${workflow_path}?ref=${GITHUB_WORKFLOW_SHA}")"; then
  echo "::error::Failed to read ${workflow_path} at ${GITHUB_WORKFLOW_SHA}. Give the job contents: read permission."
  exit 1
fi

if ! jobs="$(yq -r '.jobs | keys | .[]' - <<<"${workflow}")"; then
  echo "::error file=${workflow_path}::Failed to read the jobs of ${workflow_path}."
  exit 1
fi

# 再利用可能ワークフローの中で使うと、GITHUB_WORKFLOW_REF は呼び出し元のワークフローを指すので、
# 自分のジョブが見つからない。その場合は検査できないので止める。
if ! grep -qxF -- "${GITHUB_JOB}" <<<"${jobs}"; then
  echo "::error file=${workflow_path}::Job ${GITHUB_JOB} is not found in ${workflow_path}. Use this action in a job of the workflow that triggered the run, not in a reusable workflow."
  exit 1
fi

checked=0
missing=0
while IFS= read -r job; do
  [ "${job}" != "${GITHUB_JOB}" ] || continue
  checked=$((checked + 1))
  if ! jq -e --arg job "${job}" 'has($job)' <<<"${NEEDS}" >/dev/null; then
    echo "::error file=${workflow_path}::Job ${job} is not listed under needs of ${GITHUB_JOB}."
    missing=1
  fi
done <<<"${jobs}"

# 成功したときも、構造の確認をしたことがログで分かるように出す。
if [ "${missing}" -eq 0 ]; then
  echo "All ${checked} other jobs in ${workflow_path} are listed under needs of ${GITHUB_JOB}."
else
  status=1
fi

exit "${status}"
