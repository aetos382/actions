# actions

aetos382 のリポジトリで共通して使う GitHub Actions の action と再利用可能ワークフローです。

## action

| action | 内容 |
| --- | --- |
| [ci-passed](ci-passed/README.md) | ほかのジョブの結果を 1 つのチェックにまとめる集約ジョブの検査 |
| [dotnet-test](dotnet-test/README.md) | .NET のソリューションのビルドとテスト、結果とカバレッジの表示、binlog の保存 |
| [verify-actions-lock](verify-actions-lock/README.md) | ワークフローの `uses` と gh-actions-lock のロックファイルが対応していることの検査 |

## 再利用可能ワークフロー

### dev-container-features

Dev Container Features のリポジトリの CI です。次のジョブを実行します。

- `validate`：`devcontainer-feature.json` を検証します。
- `shellcheck`：`git ls-files '*.sh'` のスクリプトを ShellCheck で検査します。
- `readme`：各 Feature の `README.md` を生成し直し、コミットされたものと違えば失敗します。
- `features`：入力を確かめ、テストする Feature を並べます。
- `test`：Feature ごとに、自動生成のテスト、シナリオ、negative テストを実行します。`test/_global/scenarios.json` があれば、グローバルのシナリオも実行します。

テストの書き方とファイルの置き場所は、[dev-container-feature-development](https://github.com/aetos382/agent-plugins) プラグインの `feature-testing` スキルに従います。

```yaml
permissions:
  contents: read

jobs:
  features:
    uses: aetos382/actions/.github/workflows/dev-container-features.yaml@v1
    with:
      devcontainer-cli-version: "0.93.0"
      base-images: |
        debian:13
        ubuntu:24.04
      runners: |
        amd64: ubuntu-24.04
        arm64: ubuntu-24.04-arm

  ci-passed:
    if: always()
    needs: [features]
    runs-on: ubuntu-latest
    permissions:
      contents: read
    steps:
      - uses: aetos382/actions/ci-passed@v1
        with:
          needs: ${{ toJSON(needs) }}
```

- 集約ジョブ `ci-passed` は、呼ぶ側のワークフローに置きます。`ci-passed` の action は、再利用可能ワークフローの中では使えないためです。
- `.github/workflows/dev-container-feature-test.yaml` は、このワークフローが中で呼ぶものです。ほかのリポジトリから直接呼ばないでください。

| 入力 | 必須 | 説明 |
| --- | --- | --- |
| `devcontainer-cli-version` | はい | テストの実行と README の生成に使う devcontainer CLI のバージョンです。`X.Y.Z` の形で書きます。 |
| `base-images` | はい | どの Feature もテストするベース イメージです。1 行に 1 つ書きます。 |
| `runners` | はい | リポジトリが対応するアーキテクチャーと、そのランナーのラベルです。1 行に 1 つ、`<アーキテクチャー>: <ランナーのラベル>` の形で書きます。 |

各 Feature をテストするアーキテクチャーは、`runners` に書いたものから選び、`test/<id>/architectures.json` に JSON の配列で書きます。このファイルが無い Feature のテストは失敗します。

シナリオ（`test/<id>/scenarios.json` と `test/_global/scenarios.json`）のイメージは、`base-images` のどれかと、digest まで含めて同じ書き方にします。`image` で指定しても、`build.dockerfile` の Dockerfile の `FROM` で指定しても構いません。一覧に無いイメージを使うシナリオ、`ARG` で `FROM` のイメージを決めるシナリオ、イメージを指定しないシナリオがあると、テストは失敗します。
