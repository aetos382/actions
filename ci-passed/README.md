# ci-passed

ワークフローのほかのジョブの結果を 1 つのチェックにまとめる集約ジョブで使う action です。ブランチの ruleset では、この集約ジョブだけを必須チェックにします。

## 使い方

```yaml
jobs:
  ci-passed:
    if: always()
    needs: [build, deploy]
    runs-on: ubuntu-latest
    permissions:
      contents: read
    steps:
      - uses: aetos382/actions/ci-passed@v1
        with:
          needs: ${{ toJSON(needs) }}
          allow-skipped: deploy
```

- `if: always()` を付けます。付けないと、`needs` のジョブが失敗したときに集約ジョブが skipped になり、skipped の必須チェックは通った扱いになります。
- `permissions` に `contents: read` を付けます。action がワークフローのファイルを API で読むためです。checkout は要りません。
- GitHub ホステッドの Ubuntu ランナーで動かします。`gh`、`jq`、`yq` を使います。
- ワークフローのジョブに直接書きます。再利用可能ワークフローの中では使えません。

## 入力

| 名前 | 必須 | 説明 |
| --- | --- | --- |
| `needs` | はい | `${{ toJSON(needs) }}` を渡します。 |
| `allow-skipped` | いいえ | skipped で終わっても成功として扱うジョブの ID です。空白か改行で区切ります。 |

## 確かめること

次のどれかに当てはまると失敗します。当てはまるものはすべて報告してから失敗します。

- `needs` の入力が JSON のオブジェクトではない。
- `allow-skipped` に、`needs` にないジョブの ID がある。
- `needs` のジョブの結果が success ではない。ただし、`allow-skipped` に書いたジョブの skipped は成功として扱います。failure と cancelled は、`allow-skipped` に書いても成功として扱いません。
- ワークフローのファイルに、この action を使うジョブ自身を除いて、`needs` にないジョブがある。ジョブ自身の ID は `github.job` で分かるので、ジョブ ID は `ci-passed` でなくてもかまいません。
- ワークフローのファイルを読めない。または、そのファイルに、この action を使うジョブが見つからない。

ワークフローのファイルは、この実行のコミット（`GITHUB_WORKFLOW_SHA`）の版を読みます。
